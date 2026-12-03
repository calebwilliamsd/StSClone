class_name ActRun
extends RefCounted

# One-act persistent run model. Map, combat and UI remain separate.
# Room transitions: route -> room phase -> room_done -> route. Combat routes
# through reward after victory; boss victory and combat defeat are terminal.
const ActMap = preload("res://scripts/act_map.gd")
const Content = preload("res://scripts/game_content.gd")
const UINT32_MASK := 0xffffffff
const START_HP := 64
const START_GOLD := 99
const POTION_SLOTS := 3
const REMOVE_COST := 45
const OPENING_FIGHTS := ["corroded", "rookery"]
const LATE_FIGHTS := ["corroded", "rookery", "bell_escort"]
const ENCOUNTER_SALT := 0xc2b2ae35
const SHUFFLE_SALT := 0x27d4eb2f

var state: Dictionary
var _rooms: Dictionary = {}
var _cards: Dictionary
var _relics: Dictionary
var _potions: Dictionary

func _init(seed: int, deck: Array = []) -> void:
	_cards = Content.cards()
	_relics = Content.relics()
	_potions = Content.potions()
	var map: Array = ActMap.generate(seed)
	for floor in range(map.size()):
		for room in map[floor]:
			_rooms[room["id"]] = room.duplicate(true)
			_rooms[room["id"]]["floor"] = floor
	var starting_deck: Array = Content.starting_deck() if deck.is_empty() else deck
	state = {
		"version": 2, "seed": seed, "rng": (seed ^ 0x6a09e667) & UINT32_MASK,
		"map": map.duplicate(true), "current": "", "visited": [], "phase": "route",
		"roomKind": "", "hp": START_HP, "maxHp": START_HP,
		"deck": starting_deck.duplicate(true), "gold": START_GOLD,
		"relics": [], "potions": [null, null, null], "offers": {},
		"encounter": "", "combatSeed": 0, "result": null,
		"roomsCleared": 0
	}

func _ok() -> Dictionary:
	return {"ok": true}

func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}

func _natural(value: Variant) -> bool:
	return typeof(value) == TYPE_INT and value >= 0

func _random() -> int:
	state["rng"] = (1664525 * int(state["rng"]) + 1013904223) & UINT32_MASK
	return state["rng"]

func _room_roll(room: Dictionary, salt: int) -> int:
	# Combat identity and shuffle are properties of this room, independent of
	# which reward offers were rolled along the path to it.
	var floor_tag: int = (room["floor"] + 1) * 0x9e3779b9
	var lane_tag: int = (room["lane"] + 1) * 0x85ebca77
	var key := (int(state["seed"]) ^ floor_tag ^ lane_tag ^ salt) & UINT32_MASK
	key = ((key ^ (key >> 16)) * 0x45d9f3b) & UINT32_MASK
	key = ((key ^ (key >> 16)) * 0x45d9f3b) & UINT32_MASK
	return key ^ (key >> 16)

func _encounter(room: Dictionary) -> String:
	match room["kind"]:
		"boss":
			return "carillon"
		"elite":
			return "sexton"
	var choices := LATE_FIGHTS if room["floor"] >= 5 else OPENING_FIGHTS
	return choices[_room_roll(room, ENCOUNTER_SALT) % choices.size()]

func _pick_distinct(pool: Array, count: int) -> Array:
	var remaining: Array = pool.duplicate()
	var picks := []
	for _index in range(mini(count, remaining.size())):
		var position: int = _random() % remaining.size()
		picks.append(remaining.pop_at(position))
	return picks

func _card_id(entry: Variant) -> String:
	return entry if typeof(entry) == TYPE_STRING else str(entry.get("card", ""))

func _upgraded(entry: Variant) -> bool:
	return typeof(entry) == TYPE_DICTIONARY and entry.get("upgraded", false)

func _reward_pool() -> Array:
	var pool := []
	for id in _cards:
		var card: Dictionary = _cards[id]
		if ["attack", "skill", "power"].has(card["type"]) and id != "copperSplinter":
			pool.append(id)
	pool.sort()
	return pool

func _available_relics() -> Array:
	var pool := []
	for id in _relics:
		if not state["relics"].has(id):
			pool.append(id)
	pool.sort()
	return pool

func _relic_offer() -> Variant:
	var pool := _available_relics()
	if pool.is_empty():
		return null
	return pool[_random() % pool.size()]

func _shop_cards() -> Array:
	var offers := []
	for id in _pick_distinct(_reward_pool(), 3):
		var rarity: String = _cards[id].get("rarity", "common")
		var price := 90 if rarity == "rare" else (65 if rarity == "uncommon" else 45)
		offers.append({"id": id, "price": price})
	return offers

func _removable_indices() -> Array:
	var counts := {}
	for entry in state["deck"]:
		var id := _card_id(entry)
		counts[id] = counts.get(id, 0) + 1
	var indices := []
	for index in range(state["deck"].size()):
		if counts[_card_id(state["deck"][index])] > 1:
			indices.append(index)
	return indices

func legal_rooms() -> Array:
	if state["phase"] != "route":
		return []
	if state["current"] == "":
		var starts := []
		if state["map"].is_empty():
			return starts
		for room in state["map"][0]:
			starts.append(room["id"])
		return starts
	return _rooms[state["current"]]["next"].duplicate()

func enter(room_id: String) -> Dictionary:
	if not legal_rooms().has(room_id) or not _rooms.has(room_id):
		return _fail("Room is not on the current route.")
	var room: Dictionary = _rooms[room_id]
	state["current"] = room_id
	state["visited"].append(room_id)
	state["roomKind"] = room["kind"]
	state["offers"] = {}
	match room["kind"]:
		"fight", "elite", "boss":
			state["phase"] = "combat"
			state["encounter"] = _encounter(room)
			state["combatSeed"] = _room_roll(room, SHUFFLE_SALT)
		"rest":
			state["phase"] = "rest"
			var upgradable := []
			for index in range(state["deck"].size()):
				var entry: Variant = state["deck"][index]
				if not _upgraded(entry) and _cards[_card_id(entry)].has("upgrade"):
					upgradable.append(index)
			state["offers"] = {"heal": mini(18, state["maxHp"] - state["hp"]),
				"upgradable": upgradable}
		"event":
			state["phase"] = "event"
			state["offers"] = {
				"gold": {"hp_cost": 6, "gold_gain": 40, "available": state["hp"] > 6},
				"heal": {"gold_cost": 15, "hp_gain": 8,
					"available": state["gold"] >= 15 and state["hp"] < state["maxHp"]},
				"leave": true
			}
		"shop":
			state["phase"] = "shop"
			state["offers"] = {
				"cards": _shop_cards(),
				"potions": [{"id": "sparkVial", "price": 40}],
				"remove_cost": REMOVE_COST,
				"removable_indices": _removable_indices()
			}
		"treasure":
			state["phase"] = "treasure"
			state["offers"] = {"relic": _relic_offer(), "gold_if_no_relic": 25}
		_:
			return _fail("Unsupported room kind.")
	return _ok()

func combat_options() -> Dictionary:
	if state["phase"] != "combat":
		return {}
	return {
		"seed": state["combatSeed"], "encounter": state["encounter"],
		"deck": state["deck"].duplicate(true), "hp": state["hp"],
		"maxHp": state["maxHp"], "relics": state["relics"].duplicate(true),
		"potions": state["potions"].duplicate(true)
	}

func finish_combat(combat_state: Dictionary) -> Dictionary:
	if state["phase"] != "combat":
		return _fail("No active combat.")
	if combat_state.get("seed") != state["combatSeed"] \
			or combat_state.get("encounter") != state["encounter"] \
			or not ["victory", "defeat"].has(combat_state.get("result")) \
			or typeof(combat_state.get("player")) != TYPE_DICTIONARY \
			or not _natural(combat_state["player"].get("hp")) \
			or combat_state["player"]["hp"] > state["maxHp"] \
			or combat_state["player"].get("maxHp") != state["maxHp"] \
			or typeof(combat_state.get("potions")) != TYPE_ARRAY \
			or combat_state["potions"].size() != state["potions"].size():
		return _fail("Combat result does not match this run.")
	for index in range(state["potions"].size()):
		var previous: Variant = state["potions"][index]
		var held: Variant = combat_state["potions"][index]
		if held != null and held != previous:
			return _fail("Combat potion slots are invalid.")
	state["hp"] = combat_state["player"]["hp"]
	state["potions"] = combat_state["potions"].duplicate(true)
	if combat_state["result"] == "defeat" or state["hp"] == 0:
		state["phase"] = "dead"
		state["result"] = "defeat"
		return _ok()
	state["roomsCleared"] += 1
	if state["roomKind"] == "boss":
		state["phase"] = "victory"
		state["result"] = "victory"
		return _ok()
	var gain: int = (25 + _random() % 11) if state["roomKind"] == "elite" else (12 + _random() % 7)
	state["gold"] += gain
	var relic: Variant = null
	if state["roomKind"] == "elite":
		relic = _relic_offer()
		if relic != null:
			state["relics"].append(relic)
	state["offers"] = {
		"cards": _pick_distinct(_reward_pool(), 3),
		"gold_gained": gain, "relic_gained": relic
	}
	state["phase"] = "reward"
	return _ok()

func _room_done() -> Dictionary:
	state["phase"] = "room_done"
	state["offers"] = {}
	state["roomsCleared"] += 1
	return _ok()

func choose_reward(card_id: String) -> Dictionary:
	if state["phase"] != "reward":
		return _fail("No card reward is open.")
	if card_id != "skip" and not state["offers"]["cards"].has(card_id):
		return _fail("Card is not in this reward.")
	if card_id != "skip":
		state["deck"].append(card_id)
	# Combat rooms were counted at finish_combat.
	state["phase"] = "room_done"
	state["offers"] = {}
	return _ok()

func choose_rest(action: String, card_index: int = -1) -> Dictionary:
	if state["phase"] != "rest":
		return _fail("No rest site is open.")
	match action:
		"heal":
			if state["offers"]["heal"] <= 0:
				return _fail("Already at full health.")
			state["hp"] += state["offers"]["heal"]
		"upgrade":
			if not state["offers"]["upgradable"].has(card_index):
				return _fail("Card cannot be upgraded here.")
			var id := _card_id(state["deck"][card_index])
			state["deck"][card_index] = {"card": id, "upgraded": true}
		_:
			return _fail("Unknown rest choice.")
	return _room_done()

func choose_event(action: String) -> Dictionary:
	if state["phase"] != "event":
		return _fail("No event is open.")
	match action:
		"gold":
			if not state["offers"]["gold"]["available"]:
				return _fail("Not enough health for this bargain.")
			state["hp"] -= state["offers"]["gold"]["hp_cost"]
			state["gold"] += state["offers"]["gold"]["gold_gain"]
		"heal":
			if not state["offers"]["heal"]["available"]:
				return _fail("Cannot buy healing here.")
			state["gold"] -= state["offers"]["heal"]["gold_cost"]
			state["hp"] = mini(state["maxHp"], state["hp"] + state["offers"]["heal"]["hp_gain"])
		"leave":
			pass
		_:
			return _fail("Unknown event choice.")
	return _room_done()

func shop_action(action: String, index: int = -1) -> Dictionary:
	if state["phase"] != "shop":
		return _fail("No shop is open.")
	if action == "leave":
		return _room_done()
	match action:
		"buy_card":
			var offers: Array = state["offers"]["cards"]
			if index < 0 or index >= offers.size() or offers[index] == null:
				return _fail("Card is unavailable.")
			var offer: Dictionary = offers[index]
			if state["gold"] < offer["price"]:
				return _fail("Not enough gold.")
			state["gold"] -= offer["price"]
			state["deck"].append(offer["id"])
			offers[index] = null
		"buy_potion":
			var offers: Array = state["offers"]["potions"]
			if index < 0 or index >= offers.size() or offers[index] == null:
				return _fail("Potion is unavailable.")
			var slot: int = state["potions"].find(null)
			if slot < 0:
				return _fail("Potion slots are full.")
			var offer: Dictionary = offers[index]
			if state["gold"] < offer["price"]:
				return _fail("Not enough gold.")
			state["gold"] -= offer["price"]
			state["potions"][slot] = offer["id"]
			offers[index] = null
		"remove":
			if not state["offers"]["removable_indices"].has(index):
				return _fail("Card has no removable duplicate.")
			if state["gold"] < state["offers"]["remove_cost"]:
				return _fail("Not enough gold.")
			state["gold"] -= state["offers"]["remove_cost"]
			state["deck"].remove_at(index)
			state["offers"]["removable_indices"] = _removable_indices()
		_:
			return _fail("Unknown shop action.")
	return _ok()

func claim_treasure() -> Dictionary:
	if state["phase"] != "treasure":
		return _fail("No treasure is open.")
	var relic: Variant = state["offers"]["relic"]
	if relic == null:
		state["gold"] += state["offers"]["gold_if_no_relic"]
	else:
		state["relics"].append(relic)
	return _room_done()

func continue_route() -> Dictionary:
	if state["phase"] != "room_done":
		return _fail("Room is not complete.")
	state["phase"] = "route"
	return _ok()
