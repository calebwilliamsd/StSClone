class_name ActRun
extends RefCounted

# Campaign state and economy. The journal records only accepted decisions.
# Room transitions: route -> room phase -> room_done -> route. Combat routes
# through reward after victory, with an optional trial after the third boss.
const ActMap = preload("res://scripts/act_map.gd")
const Content = preload("res://scripts/game_content.gd")
const Campaign = preload("res://scripts/campaign.gd")
const CampaignEvents = preload("res://scripts/campaign_events.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const LongClimb = preload("res://scripts/long_climb.gd")
const LEGACY_VERSION := 4
const ECONOMY_VERSION := 5
const TRIAL_VERSION := 6
const CHARACTER_VERSION := 7
const FORGEWORK_VERSION := 8
const SIPHON_RESERVE_VERSION := 9
const TIDEWORKS_STARTER_VERSION := 11
const RINGFALL_STARTER_VERSION := 13
const BELFRY_DUET_VERSION := 15
const TIDEWORKS_BOSS_POOL_VERSION := Campaign.TIDEWORKS_BOSS_POOL_VERSION
const KILNWARD_BOSS_POOL_VERSION := Campaign.KILNWARD_BOSS_POOL_VERSION
const VERSION := Characters.LATEST_VERSION
# From version 132 every enemy has more HP and hits harder, tuned so the synergy test bot wins about 10% of Final measure runs.
const ENEMY_HP_PERCENT := 130
const ENEMY_ATTACK_EXTRA := 1
# From version 133 toughness rises act by act, so the first boss is no longer a wall and the last act is the hardest.
const ACT_ENEMY_HP_PERCENT := [100, 130, 200]
const ACT_ENEMY_ATTACK_EXTRA := [0, 1, 4]
# Version 140 enemies, which also carry traits, are tougher again in every act.
const TRAIT_ENEMY_HP_PERCENT := [135, 190, 255]
const TRAIT_ENEMY_ATTACK_EXTRA := [2, 3, 6]
# Version 141 boss relics make the second and third acts far easier, so those acts are tougher again. The relics
# differ in strength from hero to hero, so each hero's later acts are tuned to about the same Pilgrim win rate.
const BOSS_RELIC_ENEMY_HP_PERCENT := {
	"bellkeeper": [135, 290, 480], "glasswright": [135, 350, 600],
	"mothbinder": [135, 250, 450], "starreader": [135, 380, 600],
}
const BOSS_RELIC_ENEMY_ATTACK_EXTRA := {
	"bellkeeper": [2, 3, 6], "glasswright": [2, 3, 10],
	"mothbinder": [2, 4, 9], "starreader": [2, 6, 9],
}
const UINT32_MASK := 0xffffffff
const START_GOLD := 99
const REMOVE_COST := 45
const REMOVE_COST_STEP := 10
const SHOP_RELIC_COST := 110
const ENCOUNTER_SALT := 0xc2b2ae35
const BOSS_SALT := 0x106ba703
const SHUFFLE_SALT := 0x27d4eb2f
const PICKUP_SALT := 0x5a7c00
const BARGAIN_SALT := 0x6e41d9b3
const OWN_RELIC_WEIGHT := 4
const POTION_DROP_SALT := 0x5841da7b
const POTION_TYPE_SALT := 0xb624fe79
const TRIAL_SHUFFLE_SALT := 0xe88961cb
const EVENT_SALT := 0x45e1cf39
const EVENT_RELIC_SALT := 0xad31ba91
const EVENT_POTION_SALT := 0x7432b105
const EVENT_CARD_SALT := 0x1d27fc49
const ELITE_SALT := 0x219e74b5
const CASTING_CREW_SALT := 0x58be17a3
const KNELL_ECHOES_SALT := 0x3c9d51e7
const BRINE_LEECHES_SALT := 0x5be0a713
const KILN_SAPPERS_SALT := 0x2f81c94d
const VESPER_THIEVES_SALT := 0x74d2b0c3
const MIMIC_POOL_SALT := 0x1ab37e95
const SLAG_HOUNDS_SALT := 0x5c0e9a27
const LANTERN_WAKE_SALT := 0x3e71d0b5
const REEF_SHELLBACKS_SALT := 0x6d29f4a1
const EMBER_HUSKS_SALT := 0x48b3c62f
const DIRGE_MOURNERS_SALT := 0x2a9e5d73
const WRECK_CREW_SALT := 0x6c1f83b5
const BELLOWS_TWINS_SALT := 0x3d84e1a9
const TOWER_CLOCK_SALT := 0x51c7a2e3
const BARNACLE_HULK_SALT := 0x7e2b49d1
const REFLUX_SMELTER_SALT := 0x1a6fd357
const SILENT_VERGER_SALT := 0x5c93e0b7
const DROWNED_ANCHORITE_SALT := 0x2d84b6f1
const FIGHT_POOL_SALT := 0x4e17ac5d
const SALE_SALT := 0x3b60d1f7
const GIFT_SALT := 0x71c3e92b
const KILN_COLOSSUS_SALT := 0x6be1a2c5
const BELFRY_WATCHMAN_SALT := 0x39d7f40b

var state: Dictionary
var journal: Array[Dictionary] = []
var initial_deck: Array
var _rooms: Dictionary = {}
var _cards: Dictionary
var _relics: Dictionary
var _potions: Dictionary
var _oath_rules: Dictionary

func _init(seed: int, deck: Array = [], act_count: int = 3, difficulty: int = 0,
		version: int = VERSION, character: String = Characters.BELLKEEPER) -> void:
	_cards = Content.cards(version)
	_relics = Content.relics()
	_potions = Content.potions()
	_oath_rules = Campaign.oath_rules(difficulty)
	if version < CHARACTER_VERSION or not Characters.available_in(character, version):
		character = Characters.BELLKEEPER
	var profile := Characters.profile(character)
	var belt := []
	belt.resize(_oath_rules.potion_slots)
	initial_deck = (Content.starting_deck(character, version >= TIDEWORKS_STARTER_VERSION,
		version >= RINGFALL_STARTER_VERSION, version) \
		if deck.is_empty() else deck).duplicate(true)
	state = {
		"version": version, "seed": seed, "rng": (seed ^ 0x6a09e667) & UINT32_MASK,
		"act": 0, "actCount": act_count, "difficulty": difficulty,
		"hp": Characters.starting_max_hp(character, version), "maxHp": Characters.starting_max_hp(character, version),
		"deck": initial_deck.duplicate(true), "gold": START_GOLD - _oath_rules.gold_penalty,
		"relics": Characters.starting_relics(character, version), "potions": belt, "offers": {},
		"result": null, "roomsCleared": 0
	}
	if version >= ECONOMY_VERSION:
		state["removals"] = 0
	if version >= TRIAL_VERSION:
		state["trial_result"] = null
	if version >= CHARACTER_VERSION:
		state["character"] = character
	_open_act()
	if long_climb():
		state["rareChance"] = LongClimb.RARE_START
		state["gifts"] = LongClimb.gifts(self, _gift_roll)

# Whether this run uses the long acts and bigger rewards of version 142.
func long_climb() -> bool:
	return state.version >= Characters.LONG_CLIMB_VERSION

func _gift_roll(step: int) -> int:
	return _mix(int(state.seed) ^ GIFT_SALT ^ (step * 0x9e3779b9))

func character_id() -> String:
	return state.get("character", Characters.BELLKEEPER)

func _open_act() -> void:
	var map_seed: int = state.seed ^ Campaign.act(state.act).map_salt
	var map: Array = LongClimb.generate(map_seed) if long_climb() else ActMap.generate(map_seed, state.version >= ECONOMY_VERSION)
	_rooms.clear()
	for floor in range(map.size()):
		for room in map[floor]:
			_rooms[room.id] = room.duplicate(true)
			_rooms[room.id]["floor"] = floor
	state.merge({
		"map": map, "current": "", "visited": [], "phase": "route", "roomKind": "",
		"encounter": "", "combatSeed": 0, "offers": {}
	}, true)
	if long_climb():
		state["seenFights"] = []

func _record(kind: String, args: Array = []) -> Dictionary:
	journal.append({"kind": kind, "args": args})
	return _ok()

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
	var act_salt: int = Campaign.act(state.act).map_salt
	return _mix(int(state["seed"]) ^ act_salt ^ floor_tag ^ lane_tag ^ salt)

func _mix(value: int) -> int:
	var key := value & UINT32_MASK
	key = ((key ^ (key >> 16)) * 0x45d9f3b) & UINT32_MASK
	key = ((key ^ (key >> 16)) * 0x45d9f3b) & UINT32_MASK
	return key ^ (key >> 16)

func _selected_boss() -> Dictionary:
	var available: Array = Campaign.act(state.act).bosses.filter(
		func(boss): return boss.get("since", 0) <= state.version)
	var boss_room: Dictionary = _rooms[state.map.back()[0].id]
	return available[_room_roll(boss_room, BOSS_SALT) % available.size()]

func boss_encounter() -> String:
	return _selected_boss().id

func boss_name() -> String:
	return _selected_boss().name

func boss_hint() -> String:
	return _selected_boss().get("hint", "")

func _encounter(room: Dictionary) -> String:
	var region := Campaign.act(state.act)
	if long_climb() and room.kind != "boss":
		return _fresh_encounter(room)
	match room["kind"]:
		"boss":
			return boss_encounter()
		"elite":
			if state.act == 0 and state.version >= Campaign.DROWNED_ANCHORITE_VERSION and _room_roll(room, DROWNED_ANCHORITE_SALT) % 5 == 0:
				return Campaign.DROWNED_ANCHORITE
			if state.act == 0 and state.version >= Campaign.BARNACLE_HULK_VERSION and _room_roll(room, BARNACLE_HULK_SALT) % 4 == 0:
				return Campaign.BARNACLE_HULK
			if state.act == 0 and state.version >= Campaign.WRECK_CREW_VERSION and _room_roll(room, WRECK_CREW_SALT) % 3 == 0:
				return Campaign.WRECK_CREW
			if state.act == 0 and state.version >= Campaign.LOCKWARDEN_VERSION and _room_roll(room, ELITE_SALT) % 2 == 0:
				return Campaign.LOCKWARDEN
			if state.act == 1 and state.version >= Campaign.KILN_COLOSSUS_VERSION and _room_roll(room, KILN_COLOSSUS_SALT) % 5 == 0:
				return Campaign.KILN_COLOSSUS
			if state.act == 1 and state.version >= Campaign.REFLUX_SMELTER_VERSION and _room_roll(room, REFLUX_SMELTER_SALT) % 4 == 0:
				return Campaign.REFLUX_SMELTER
			if state.act == 1 and state.version >= Campaign.BELLOWS_TWINS_VERSION and _room_roll(room, BELLOWS_TWINS_SALT) % 3 == 0:
				return Campaign.BELLOWS_TWINS
			if state.act == 1 and state.version >= Campaign.SLAGWRIGHT_VERSION and _room_roll(room, ELITE_SALT) % 2 == 0:
				return Campaign.SLAGWRIGHT
			if state.act == 2 and state.version >= Campaign.BELFRY_WATCHMAN_VERSION and _room_roll(room, BELFRY_WATCHMAN_SALT) % 5 == 0:
				return Campaign.BELFRY_WATCHMAN
			if state.act == 2 and state.version >= Campaign.SILENT_VERGER_VERSION and _room_roll(room, SILENT_VERGER_SALT) % 4 == 0:
				return Campaign.SILENT_VERGER
			if state.act == 2 and state.version >= Campaign.TOWER_CLOCK_VERSION and _room_roll(room, TOWER_CLOCK_SALT) % 3 == 0:
				return Campaign.TOWER_CLOCK
			if state.act == 2 and state.version >= Campaign.HUSH_ABBESS_VERSION and _room_roll(room, ELITE_SALT) % 2 == 0:
				return Campaign.HUSH_ABBESS
			return region.elite
	var late: bool = room.floor >= 5
	var roll := _room_roll(room, ENCOUNTER_SALT)
	if state.version >= Campaign.DIRGE_MOURNERS_VERSION and state.act == 2 and room.kind == "fight" \
			and room.floor in [1, 2] and _room_roll(room, DIRGE_MOURNERS_SALT) % 3 == 0:
		return Campaign.DIRGE_MOURNERS
	if state.version >= Campaign.EMBER_HUSKS_VERSION and state.act == 1 and room.kind == "fight" and late \
			and _room_roll(room, EMBER_HUSKS_SALT) % 3 == 0:
		return Campaign.EMBER_HUSKS
	if state.version >= Campaign.REEF_SHELLBACKS_VERSION and state.act == 0 and room.kind == "fight" and late \
			and _room_roll(room, REEF_SHELLBACKS_SALT) % 3 == 0:
		return Campaign.REEF_SHELLBACKS
	if state.version >= Campaign.LANTERN_WAKE_VERSION and state.act == 2 and room.kind == "fight" and late \
			and _room_roll(room, LANTERN_WAKE_SALT) % 3 == 0:
		return Campaign.LANTERN_WAKE
	if state.version >= Campaign.MIMIC_POOL_VERSION and state.act == 0 and room.kind == "fight" \
			and room.floor in [0, 3] and _room_roll(room, MIMIC_POOL_SALT) % 3 == 0:
		return Campaign.MIMIC_POOL
	if state.version >= Campaign.VESPER_THIEVES_VERSION and state.act == 2 and room.kind == "fight" \
			and room.floor in [0, 2] and _room_roll(room, VESPER_THIEVES_SALT) % 3 == 0:
		return Campaign.VESPER_THIEVES
	if state.version >= Campaign.SLAG_HOUNDS_VERSION and state.act == 1 and room.kind == "fight" \
			and room.floor in [0, 3] and _room_roll(room, SLAG_HOUNDS_SALT) % 3 == 0:
		return Campaign.SLAG_HOUNDS
	if state.version >= Campaign.KILN_SAPPERS_VERSION and state.act == 1 and room.kind == "fight" \
			and room.floor in [1, 2] and _room_roll(room, KILN_SAPPERS_SALT) % 3 == 0:
		return Campaign.KILN_SAPPERS
	if state.version >= Campaign.BRINE_LEECHES_VERSION and state.act == 0 and room.kind == "fight" \
			and room.floor in [1, 2] and _room_roll(room, BRINE_LEECHES_SALT) % 3 == 0:
		return Campaign.BRINE_LEECHES
	if state.version >= Campaign.TIDEGLASS_PATROL_VERSION and state.act == 0 and room.kind == "fight" \
			and room.floor in [3, 5] and (roll >> 12) % 4 == 0:
		return Campaign.TIDEGLASS_PATROL
	if state.version >= Campaign.CASTING_CREW_VERSION and state.act == 1 and room.kind == "fight" \
			and room.floor in [3, 5] and _room_roll(room, CASTING_CREW_SALT) % 3 == 0:
		return Campaign.CASTING_CREW
	if state.version >= Campaign.KNELL_ECHOES_VERSION and state.act == 2 and room.kind == "fight" \
			and room.floor in [1, 3] and _room_roll(room, KNELL_ECHOES_SALT) % 3 == 0:
		return Campaign.KNELL_ECHOES
	if state.version >= BELFRY_DUET_VERSION and state.act == 2 and late and roll % 3 == 0:
		return Campaign.DUET_ENCOUNTER
	var choices: Array = region.late if late else region.opening
	return choices[roll % choices.size()]

# A fight or elite this act has not shown yet. Only once its whole pool has been met can one come back.
func _fresh_encounter(room: Dictionary) -> String:
	var act: int = clampi(state.act, 0, 2)
	var pool: Array = LongClimb.ELITES[act]
	if room.kind == "fight":
		var fought: int = state.seenFights.filter(func(id): return id not in LongClimb.ELITES[act]).size()
		pool = LongClimb.GENTLE[act] if fought < LongClimb.GENTLE_FIGHTS else LongClimb.FIERCE[act]
		if fought >= LongClimb.GENTLE_FIGHTS and pool.all(func(id): return id in state.seenFights):
			pool = LongClimb.GENTLE[act] + LongClimb.FIERCE[act]
	var fresh := pool.filter(func(id): return id not in state.seenFights)
	if fresh.is_empty():
		fresh = pool.filter(func(id): return id != state.seenFights.back())
	return fresh[_room_roll(room, FIGHT_POOL_SALT) % fresh.size()]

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
	return _draftable_cards(character_id())

func _draftable_cards(owner: String) -> Array:
	var pool := []
	var basics: Array = [] if owner == Characters.NEUTRAL else Characters.profile(owner).starter_basics
	for id in _cards:
		var card: Dictionary = _cards[id]
		if ["attack", "skill", "power"].has(card["type"]) and id != "copperSplinter" and not card.get("combat_only", false) \
				and card.get("introduced_in", 0) <= state.version and state.version < card.get("retired_in", 1 << 30) \
				and card.get("character", Characters.BELLKEEPER) == owner:
			if state.version >= ECONOMY_VERSION and id in basics:
				continue
			pool.append(id)
	pool.sort()
	return pool

# Bargains never join the ordinary pool, because elites and strongboxes hand their relic over without a choice.
func _bargain_offer() -> Variant:
	var pool := []
	for id in _relics:
		if _relics[id].get("bargain", false) and _relics[id].introduced_in <= state.version and not state.relics.has(id) \
				and state.version < _relics[id].get("retired_in", 1 << 30):
			pool.append(id)
	if pool.is_empty():
		return null
	pool.sort()
	return pool[_room_roll(_rooms[state.current], BARGAIN_SALT) % pool.size()]

func _available_relics() -> Array:
	var pool := []
	var character := character_id()
	for id in _relics:
		if not state["relics"].has(id) and not _relics[id].get("starter_only", false) \
				and not _relics[id].get("bargain", false) and not _relics[id].get("boss", false) \
				and _relics[id].get("introduced_in", 0) <= state.version \
				and state.version < _relics[id].get("retired_in", 1 << 30) \
				and _relics[id].get("character", character) == character:
			pool.append(id)
	pool.sort()
	return pool

# Reward cards of the long climb. The chance of a rare card climbs with every common one offered, some cards are
# for any hero, and cards found in later acts may come upgraded.
func _climb_cards(elite: bool) -> Dictionary:
	var own := _reward_pool()
	var neutral := _draftable_cards(Characters.NEUTRAL)
	var offers := []
	var upgraded := []
	for index in range(3):
		var any_hero: bool = index == 2 and (elite or (_random() >> 8) % 100 < LongClimb.NEUTRAL_CHANCE)
		var candidates: Array = (neutral if any_hero else own).filter(func(id): return id not in offers)
		var roll := (_random() >> 8) % 100
		var rare: int = 7 + int(state.rareChance) + (9 if elite else 0)
		var rarity := "rare" if roll < rare else ("uncommon" if roll < rare + 35 else "common")
		var matching := candidates.filter(func(id): return _cards[id].get("rarity", "common") == rarity)
		var pool: Array = matching if not matching.is_empty() else candidates
		var id: String = pool[(_random() >> 8) % pool.size()]
		var found: String = _cards[id].get("rarity", "common")
		if found == "rare":
			state.rareChance = LongClimb.RARE_START
		elif found == "common":
			state.rareChance += LongClimb.RARE_STEP
		offers.append(id)
		if (_random() >> 8) % 100 < LongClimb.UPGRADED_CHANCE[clampi(state.act, 0, 2)] and _cards[id].has("upgrade"):
			upgraded.append(id)
	if not elite:
		# Roll all three so an oath that hides the third does not shift later rewards.
		offers = offers.slice(0, _oath_rules.fight_reward_cards)
	return {"cards": offers, "upgraded": upgraded.filter(func(id): return id in offers)}

# Three different rare cards from the hero's own pool, for beating a boss.
func _boss_cards() -> Array:
	return _pick_distinct(_reward_pool().filter(func(id): return _cards[id].get("rarity", "common") == "rare"), LongClimb.BOSS_CARDS)

# Different relics to choose between, weighted toward the hero's own as every relic offer is.
func _relic_choices(count: int) -> Array:
	var picks := []
	var wanted := mini(count, _available_relics().size())
	for _try in range(40):
		if picks.size() >= wanted:
			break
		var id: String = _relic_offer()
		if id not in picks:
			picks.append(id)
	return picks

func _climb_shop(room: Dictionary) -> Dictionary:
	var stock := []
	var picked := []
	var sale := _room_roll(room, SALE_SALT) % (LongClimb.SHOP_OWN_CARDS + 1)
	for index in range(LongClimb.SHOP_OWN_CARDS + 1):
		var source := _draftable_cards(Characters.NEUTRAL) if index == LongClimb.SHOP_OWN_CARDS else _reward_pool()
		var candidates := source.filter(func(id): return id not in picked)
		var roll := (_random() >> 8) % 100
		var rarity := "rare" if roll < 12 else ("uncommon" if roll < 50 else "common")
		var matching := candidates.filter(func(id): return _cards[id].get("rarity", "common") == rarity)
		var pool: Array = matching if not matching.is_empty() else candidates
		var id: String = pool[(_random() >> 8) % pool.size()]
		picked.append(id)
		var offer := {"id": id, "price": {"rare": 110, "uncommon": 70}.get(_cards[id].get("rarity", "common"), 48)}
		if index == sale:
			offer.price = offer.price / 2
			offer["sale"] = true
		stock.append(offer)
	var potions := _potion_pool()
	var bottles := []
	for index in range(mini(LongClimb.SHOP_POTIONS, potions.size())):
		var bottle: String = potions.pop_at(_room_roll(room, POTION_TYPE_SALT + index) % potions.size())
		bottles.append({"id": bottle, "price": _potions[bottle].price})
	var wares := []
	for id in _relic_choices(LongClimb.SHOP_RELIC_PRICES.size()):
		wares.append({"id": id, "price": LongClimb.SHOP_RELIC_PRICES[wares.size()]})
	var offers := {"cards": stock, "potions": bottles, "relics": wares, "relic": null, "removable_indices": _removable_indices(),
		"remove_cost": REMOVE_COST + _oath_rules.removal_surcharge + state.removals * REMOVE_COST_STEP}
	if _oath_rules.shop_transactions > 0:
		offers["transactions_left"] = _oath_rules.shop_transactions
	return offers

func _reward_cards(elite: bool) -> Array:
	var available := _reward_pool()
	if state.version == LEGACY_VERSION:
		return _pick_distinct(available, 3)
	var offers := []
	var neutral := _draftable_cards(Characters.NEUTRAL) if elite and state.version >= Characters.NEUTRAL_REWARDS_VERSION else []
	var rare_cutoff := 15 if elite else 7
	var uncommon_cutoff := 50 if elite else 37
	for index in range(mini(3, available.size())):
		var candidates := neutral if index == 2 and not neutral.is_empty() else available
		var roll := (_random() >> 8) % 100
		var rarity := "rare" if roll < rare_cutoff else ("uncommon" if roll < uncommon_cutoff else "common")
		var matching := candidates.filter(func(id): return _cards[id].get("rarity", "common") == rarity)
		var pool := matching if not matching.is_empty() else candidates
		var id: String = pool[(_random() >> 8) % pool.size()]
		offers.append(id)
		candidates.erase(id)
	# Roll all three positions so hiding the third offer does not shift future rewards.
	return offers if elite else offers.slice(0, _oath_rules.fight_reward_cards)

func _potion_pool() -> Array:
	var pool := _potions.keys().filter(func(id): return _potions[id].get("introduced_in", 0) <= state.version and state.version < _potions[id].get("retired_in", 1 << 30))
	pool.sort()
	return pool

func _potion_drop(room: Dictionary) -> Variant:
	var chance: int = 55 if room.kind == "elite" else 35 - _oath_rules.normal_potion_penalty
	if _room_roll(room, POTION_DROP_SALT) % 100 >= chance:
		return null
	var potions := _potion_pool()
	return potions[_room_roll(room, POTION_TYPE_SALT) % potions.size()]

func _shop_offers(room: Dictionary) -> Dictionary:
	if long_climb():
		return _climb_shop(room)
	var offers := {"cards": _shop_cards(), "removable_indices": _removable_indices()}
	if state.version == LEGACY_VERSION:
		offers["potions"] = [{"id": "sparkVial", "price": 40}]
		offers["remove_cost"] = REMOVE_COST
		return offers
	var pool := _potion_pool()
	var offset := _room_roll(room, POTION_TYPE_SALT) % pool.size()
	var stock := []
	for index in range(mini(2, pool.size())):
		var id: String = pool[(offset + index) % pool.size()]
		stock.append({"id": id, "price": _potions[id].price})
	var relic: Variant = _relic_offer()
	offers["relic"] = {"id": relic, "price": SHOP_RELIC_COST} if relic != null else null
	offers["potions"] = stock
	offers["remove_cost"] = REMOVE_COST + _oath_rules.removal_surcharge + state.removals * REMOVE_COST_STEP
	if _oath_rules.shop_transactions > 0:
		offers["transactions_left"] = _oath_rules.shop_transactions
	return offers

# Campaign relics fire every time. Notes explain the latest gains and clear on entering a room.
func _campaign_relics(trigger: String) -> void:
	for id in state.relics:
		if _relics[id].trigger != trigger:
			continue
		for effect in _relics[id].effects:
			var amount: int = effect.amount
			match effect.kind:
				"heal":
					amount = mini(amount, state.maxHp - state.hp)
					state.hp += amount
				"gold":
					state.gold += amount
				"max_hp":
					state.maxHp += amount
					state.hp += amount
				_:
					_pickup_random(id, effect.kind, amount)
					continue
			_note_relic(id, effect.kind, amount)

func _gain_relic(id: String) -> void:
	state.relics.append(id)
	if _relics[id].trigger == "pickup":
		_resolve_pickup(id)
	var cost: Dictionary = _relics[id].get("cost", {})
	if cost.has("max_hp"):
		var lost := mini(cost.max_hp, state.maxHp - 1)
		state.maxHp -= lost
		state.hp = mini(state.hp, state.maxHp)
		_append_note({"id": id, "kind": "lost_max_hp", "amount": lost})
	if cost.has("all_gold"):
		_append_note({"id": id, "kind": "lost_gold", "amount": state.gold})
		state.gold = 0

func _resolve_pickup(id: String) -> void:
	for effect in _relics[id].effects:
		var amount: int = effect.amount
		match effect.kind:
			"gold":
				state.gold += amount
			"heal":
				amount = mini(amount, state.maxHp - state.hp)
				state.hp += amount
			"max_hp":
				state.maxHp += amount
				state.hp += amount
			"potion_slot":
				for _slot in range(amount):
					state.potions.append(null)
			"upgrade", "potion", "remove_basic", "duplicate":
				_pickup_random(id, effect.kind, amount)
				continue
		_note_relic(id, effect.kind, amount)
	# Say so when a pickup found nothing to heal, fill or upgrade.
	if not state.get("relicNotes", []).any(func(note): return note.get("id", "") == id):
		_append_note({"id": id, "kind": "none", "amount": 0})

# Random pickups roll from the room's seed, so they never shift the campaign's reward rolls.
func _pickup_random(id: String, kind: String, count: int) -> void:
	var names: Array[String] = []
	for step in range(count):
		# A gift taken before the first room has no room to roll from.
		var roll := _gift_roll(PICKUP_SALT + step) if state.current == "" else _room_roll(_rooms[state.current], PICKUP_SALT + step)
		if kind in ["remove_basic", "duplicate"]:
			# Pruning removes a starting basic; copying picks any card that is not one.
			var basics: Array = Characters.profile(character_id()).starter_basics
			var picks := []
			for index in range(state.deck.size()):
				if (_card_id(state.deck[index]) in basics) == (kind == "remove_basic"):
					picks.append(index)
			if picks.is_empty() or (kind == "remove_basic" and state.deck.size() <= 5):
				break
			var picked: int = picks[roll % picks.size()]
			var entry: Variant = state.deck[picked]
			names.append(_cards[_card_id(entry)].name + ("+" if _upgraded(entry) else ""))
			if kind == "remove_basic":
				state.deck.remove_at(picked)
			else:
				state.deck.append(entry.duplicate() if entry is Dictionary else entry)
		elif kind == "upgrade":
			var open := _upgradable_indices()
			if open.is_empty():
				break
			var index: int = open[roll % open.size()]
			var card := _card_id(state.deck[index])
			state.deck[index] = {"card": card, "upgraded": true}
			names.append(_cards[card].name)
		else:
			var slot: int = state.potions.find(null)
			if slot < 0:
				break
			var pool := _potion_pool()
			var potion: String = pool[roll % pool.size()]
			state.potions[slot] = potion
			names.append(_potions[potion].name)
	_note_relic(id, kind, names.size(), names)

func _note_relic(id: String, kind: String, amount: int, names: Array[String] = []) -> void:
	if amount <= 0:
		return
	var note := {"id": id, "kind": kind, "amount": amount}
	if not names.is_empty():
		note["names"] = names
	_append_note(note)
	if not state.has("relicGains"):
		state["relicGains"] = {}
	state.relicGains[id] = state.relicGains.get(id, 0) + 1

func _append_note(note: Dictionary) -> void:
	if not state.has("relicNotes"):
		state["relicNotes"] = []
	state.relicNotes.append(note)

func _relic_offer() -> Variant:
	var pool := _available_relics()
	if state.version >= Content.VOCATION_RELICS_VERSION:
		# A character's own relics are three among well over a hundred, so each is drawn four times as often.
		for id in pool.duplicate():
			if _relics[id].has("character"):
				for _copy in range(OWN_RELIC_WEIGHT - 1):
					pool.append(id)
	if pool.is_empty():
		return null
	return pool[_random() % pool.size()]

func _shop_cards() -> Array:
	var offers := []
	var neutral := _draftable_cards(Characters.NEUTRAL) if state.version >= Characters.NEUTRAL_REWARDS_VERSION else []
	var stock := _pick_distinct(_reward_pool(), 3 if neutral.is_empty() else 2)
	stock.append_array(_pick_distinct(neutral, 1))
	for id in stock:
		var rarity: String = _cards[id].get("rarity", "common")
		var price := 90 if rarity == "rare" else (65 if rarity == "uncommon" else 45)
		offers.append({"id": id, "price": price})
	return offers

func _removable_indices() -> Array:
	if state.version >= ECONOMY_VERSION:
		return range(state.deck.size()) if state.deck.size() > 1 else []
	var counts := {}
	for entry in state["deck"]:
		var id := _card_id(entry)
		counts[id] = counts.get(id, 0) + 1
	var indices := []
	for index in range(state["deck"].size()):
		if counts[_card_id(state["deck"][index])] > 1:
			indices.append(index)
	return indices

func _upgradable_indices() -> Array:
	var indices := []
	for index in range(state.deck.size()):
		var entry: Variant = state.deck[index]
		if not _upgraded(entry) and _cards[_card_id(entry)].has("upgrade"):
			indices.append(index)
	return indices

# The event definition this room opens, or nothing in regions without their own events at this version.
func _roll_event(room: Dictionary) -> Dictionary:
	var pool: Array = []
	if state.act == 0 and state.version >= Campaign.TIDEWORKS_EVENTS_VERSION:
		pool = CampaignEvents.TIDEWORKS
	elif state.act == 1 and state.version >= Campaign.KILNWARD_EVENTS_VERSION:
		pool = CampaignEvents.KILNWARD
	elif state.act == 2 and state.version >= Campaign.BELFRY_EVENTS_VERSION:
		pool = CampaignEvents.BELFRY
	if pool.is_empty():
		return {}
	var rotation := pool.filter(func(entry): return entry.since <= state.version)
	# A run sees every event in a region once before any comes back.
	var unseen := rotation.filter(func(entry): return entry.id not in state.get("seenEvents", []))
	if not unseen.is_empty():
		rotation = unseen
	return rotation[_room_roll(room, EVENT_SALT) % rotation.size()]

func _event_offers(room: Dictionary) -> Dictionary:
	var event := _roll_event(room)
	if event.has("choices"):
		var offers := {"event_id": event.id, "title": event.title, "description": event.description, "choices": []}
		var choices: Array = event.choices.duplicate(true)
		choices.append({"id": "leave", "label": "Leave"})
		for choice in choices:
			choice.cost = choice.get("cost", {})
			choice.reward = choice.get("reward", {})
			choice.selection = choice.get("selection", "")
			if choice.reward.has("heal"):
				# A maximum HP cost lowers the ceiling before the heal lands.
				var ceiling: int = state.maxHp - choice.cost.get("max_hp", 0)
				choice.reward.heal = mini(choice.reward.heal, maxi(0, ceiling - mini(state.hp, ceiling)))
			if choice.reward.has("relic"):
				var relics := _available_relics()
				if not relics.is_empty():
					choice.reward.relic = relics[_room_roll(room, EVENT_RELIC_SALT) % relics.size()]
			if choice.reward.has("potion"):
				var stock := _potion_pool()
				choice.reward.potion = stock[_room_roll(room, EVENT_POTION_SALT) % stock.size()]
			if choice.has("card_pool"):
				var cards: Array = choice.card_pool
				choice.reward.card = cards[_room_roll(room, EVENT_CARD_SALT) % cards.size()]
				choice.erase("card_pool")
			choice.detail = _event_choice_detail(choice)
			offers.choices.append(choice)
		_refresh_event_choices(offers)
		return offers
	return {
		"gold": {"hp_cost": 6, "gold_gain": 40 - _oath_rules.event_gold_penalty, "available": state.hp > 6},
		"heal": {"gold_cost": 15, "hp_gain": 8, "available": state.gold >= 15 and state.hp < state.maxHp},
		"leave": true
	}

func _event_choice_detail(choice: Dictionary) -> String:
	var cost: Dictionary = choice.cost
	var reward: Dictionary = choice.reward
	var details: Array[String] = []
	if cost.has("gold"):
		details.append("Pay %d gold." % cost.gold)
	if cost.has("hp"):
		details.append("Lose %d HP." % cost.hp)
	if cost.has("max_hp"):
		details.append("Lose %d maximum HP." % cost.max_hp)
		var remaining_max: int = state.maxHp - cost.max_hp
		var after_hp: int = state.hp - cost.get("hp", 0)
		if remaining_max > 0 and after_hp > remaining_max:
			details.append("Current HP falls to %d." % remaining_max)
	match choice.selection:
		"remove": details.append("Remove a card.")
		"upgrade": details.append("Upgrade a card.")
		"sell": details.append("Remove one upgraded card.")
		"copy": details.append("Add a copy of the chosen card.")
		"potion": details.append("Spend one held potion.")
		"relic": details.append("Give up one relic.")
		"transform": details.append("Turn a card into a random %scard for your character." % ("upgraded " if reward.get("upgraded", false) else ""))
	if reward.has("gold"):
		details.append("Gain %d gold." % reward.gold)
	if reward.has("card"):
		var card: Dictionary = _cards[reward.card]
		var suffix := (", an Unplayable Curse" if card.get("unplayable", false) else ", a Curse") if card.type == "curse" else ("+" if reward.get("upgraded", false) else "")
		details.append("Add %s%s." % [card.name, suffix])
	if reward.has("curse"):
		details.append("Add %s, a Curse." % _cards[reward.curse].name)
	if reward.has("heal") and (reward.heal > 0 or _only_heals(choice)):
		details.append("Recover %d HP." % reward.heal if reward.heal > 0 else "Health is full.")
	if reward.has("upgrade_random"):
		# With fewer cards left to upgrade, say how many will really change.
		var upgrades := mini(reward.upgrade_random, maxi(1, _upgradable_indices().size()))
		details.append("Upgrade %d random card%s." % [upgrades, "" if upgrades == 1 else "s"])
	if reward.has("max_hp"):
		details.append("Gain %d maximum HP." % reward.max_hp)
	if reward.has("relic"):
		if reward.relic == null:
			return "No unowned relic remains."
		details.append("Take %s." % _relics[reward.relic].name)
	if reward.has("potion"):
		details.append("Take %s." % _potions[reward.potion].name)
	return " ".join(details)

# Changing a card is worth doing at full health, so its healing is only a bonus.
func _only_heals(choice: Dictionary) -> bool:
	return choice.reward.size() == 1 and choice.reward.has("heal") and choice.selection not in ["transform", "remove"]

func _event_rejection(choice: Dictionary) -> String:
	var cost: Dictionary = choice.cost
	var reward: Dictionary = choice.reward
	if state.gold < cost.get("gold", 0):
		return "Not enough gold."
	if cost.has("hp") and state.hp <= cost.hp:
		return "This choice requires more than %d HP." % cost.hp
	if cost.has("max_hp") and state.maxHp <= cost.max_hp:
		return "This choice requires more than %d maximum HP." % cost.max_hp
	if choice.selection != "" and choice.indices.is_empty():
		match choice.selection:
			"remove": return "No card can be removed here."
			"upgrade": return "No card can be upgraded here."
			"sell": return "No upgraded card can be sold."
			"copy": return "No card can be copied here."
			"potion": return "No potion to spend."
			"relic": return "No relic can be left here."
			"transform": return "No card can be changed here."
	if reward.has("upgrade_random") and _upgradable_indices().is_empty():
		return "No card can be upgraded here."
	if reward.get("heal", -1) == 0 and _only_heals(choice):
		return "Already at full health."
	if reward.has("relic") and reward.relic == null:
		return "No unowned relic remains."
	if reward.has("potion") and null not in state.potions:
		return "Potion slots are full."
	return ""

func _refresh_event_choices(offers: Dictionary) -> void:
	for choice in offers.choices:
		choice.indices = _event_selection_indices(choice.selection)
		choice.reason = _event_rejection(choice)
		choice.available = choice.reason.is_empty()
		choice.can_free_belt = choice.reward.has("potion") and null not in state.potions \
			and state.gold >= choice.cost.get("gold", 0) and state.hp > choice.cost.get("hp", 0) \
			and state.maxHp > choice.cost.get("max_hp", 0)

func _event_selection_indices(selection: String) -> Array:
	match selection:
		"remove": return _removable_indices()
		"upgrade": return _upgradable_indices()
		"sell": return _removable_indices().filter(func(index): return _upgraded(state.deck[index]))
		"copy": return range(state.deck.size()).filter(
			func(index): return _cards[_card_id(state.deck[index])].type not in ["curse", "status"])
		"potion": return range(state.potions.size()).filter(func(index): return state.potions[index] != null)
		"transform": return range(state.deck.size())
		# Relics that already paid out, or already took their price, cannot be handed back.
		"relic": return range(state.relics.size()).filter(func(index): return _relics[state.relics[index]].trigger != "pickup" \
			and not _relics[state.relics[index]].get("bargain", false))
	return []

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
	state.erase("relicNotes")
	# A gift left at the gate is gone once the climb begins.
	state.erase("gifts")
	match room["kind"]:
		"fight", "elite", "boss":
			state["phase"] = "combat"
			state["encounter"] = _encounter(room)
			state["combatSeed"] = _room_roll(room, SHUFFLE_SALT)
			if long_climb():
				state.seenFights.append(state.encounter)
		"rest":
			state["phase"] = "rest"
			var upgradable := _upgradable_indices()
			var recovery: int = (ceili(state.maxHp * LongClimb.REST_PERCENT / 100.0) if long_climb() else 14) - _oath_rules.rest_penalty
			for id in state.relics:
				recovery = maxi(0, recovery - _relics[id].get("cost", {}).get("rest_heal", 0))
			state["offers"] = {"heal": mini(recovery, state["maxHp"] - state["hp"]),
				"upgradable": upgradable}
			var missing: int = state.maxHp - state.hp - state.offers.heal
			for id in state.relics:
				if _relics[id].trigger == "rest_heal" and missing > 0:
					var bonus := mini(_relics[id].effects[0].amount, missing)
					missing -= bonus
					state.offers.heal += bonus
					state.offers["relic_heal"] = {"id": id, "amount": bonus}
			if _oath_rules.rest_upgrade_cost > 0:
				state.offers["upgrade_cost"] = _oath_rules.rest_upgrade_cost
				if state.hp <= state.offers.upgrade_cost:
					upgradable.clear()
		"event":
			state["phase"] = "event"
			_campaign_relics("enter_event")
			state["offers"] = _event_offers(room)
			if state.version >= Campaign.BELFRY_EVENTS_VERSION:
				var seen: Array = state.get("seenEvents", [])
				seen.append(_roll_event(room).id)
				state["seenEvents"] = seen
		"shop":
			state["phase"] = "shop"
			_campaign_relics("enter_shop")
			state["offers"] = _shop_offers(room)
		"treasure":
			state["phase"] = "treasure"
			if long_climb():
				var sealed_away: bool = _oath_rules.tideworks_relic_to_gold and state.act == 0
				state["offers"] = {"relics": [] if sealed_away else _relic_choices(LongClimb.RELIC_CHOICES),
					"relic": null, "gold_if_no_relic": LongClimb.STRONGBOX_GOLD}
				return _record("enter", [room_id])
			var relic: Variant = _relic_offer()
			if _oath_rules.tideworks_relic_to_gold and state.act == 0:
				relic = null
			state["offers"] = {"relic": relic, "gold_if_no_relic": 25}
		_:
			return _fail("Unsupported room kind.")
	return _record("enter", [room_id])

func combat_options() -> Dictionary:
	if state["phase"] != "combat":
		return {}
	var options := {
		"seed": state["combatSeed"], "encounter": state["encounter"],
		"deck": state["deck"].duplicate(true), "hp": state["hp"],
		"maxHp": state["maxHp"], "relics": state["relics"].duplicate(true),
		"potions": state["potions"].duplicate(true),
		"enemyAttackBonus": _oath_rules.attack_bonus
	}
	if state.version >= Characters.TOUGH_ENEMIES_VERSION:
		var hp_percent := ENEMY_HP_PERCENT
		var attack_extra := ENEMY_ATTACK_EXTRA
		if state.version >= Characters.ACT_CURVE_VERSION:
			var act_index: int = clampi(int(state.act), 0, ACT_ENEMY_HP_PERCENT.size() - 1)
			hp_percent = ACT_ENEMY_HP_PERCENT[act_index]
			attack_extra = ACT_ENEMY_ATTACK_EXTRA[act_index]
		if state.version >= Characters.ENEMY_TRAITS_VERSION:
			var trait_index: int = clampi(int(state.act), 0, TRAIT_ENEMY_HP_PERCENT.size() - 1)
			hp_percent = TRAIT_ENEMY_HP_PERCENT[trait_index]
			attack_extra = TRAIT_ENEMY_ATTACK_EXTRA[trait_index]
			options["enemyTraits"] = true
			if state.version >= BossRelics.VERSION:
				hp_percent = BOSS_RELIC_ENEMY_HP_PERCENT[character_id()][trait_index]
				attack_extra = BOSS_RELIC_ENEMY_ATTACK_EXTRA[character_id()][trait_index]
			if long_climb():
				var height: int = _rooms[state.current].floor
				hp_percent = LongClimb.toughness(LongClimb.ENEMY_HP, character_id(), state.act, height)
				attack_extra = LongClimb.toughness(LongClimb.ENEMY_ATTACK, character_id(), state.act, height)
				options["keepLastCards"] = true
		options["enemyHpPercent"] = hp_percent
		options["enemyAttackBonus"] = mini(LongClimb.ATTACK_LIMIT, int(_oath_rules.attack_bonus) + attack_extra)
	if _oath_rules.elite_boss_block > 0 and state.roomKind in ["elite", "boss", "trial"]:
		options["enemyStartBlock"] = _oath_rules.elite_boss_block
	if _oath_rules.elite_opening_weak > 0 and state.roomKind == "elite":
		options["playerStartWeak"] = _oath_rules.elite_opening_weak
	if _oath_rules.elite_opening_rust and state.roomKind == "elite":
		options["openingRustFlake"] = true
	if state.roomKind in ["boss", "trial"]:
		if _oath_rules.boss_opening_hand > 0:
			options["openingHandSize"] = _oath_rules.boss_opening_hand
		if _oath_rules.boss_potion_limit > 0:
			options["potionLimit"] = _oath_rules.boss_potion_limit
		if _oath_rules.boss_turn_four_strength > 0:
			options["turnFourEnemyStrength"] = _oath_rules.boss_turn_four_strength
		if _oath_rules.boss_fourth_card_block > 0:
			options["bossFourthCardBlock"] = _oath_rules.boss_fourth_card_block
	if character_id() != Characters.BELLKEEPER:
		options["character"] = character_id()
	if state.has("bossGrowth"):
		options["bossGrowth"] = state.bossGrowth.duplicate()
	if state.relics.any(func(id): return _relics[id].get("boss", false)):
		options["bossMemory"] = state.get("bossMemory", {}).duplicate(true)
		options["gold"] = state.gold
	if state.version >= SIPHON_RESERVE_VERSION and state.encounter == "hollow_crown":
		options["reserveSiphonEnergy"] = true
	return options

func finish_combat(combat_state: Dictionary) -> Dictionary:
	if state["phase"] != "combat":
		return _fail("No active combat.")
	if combat_state.get("seed") != state["combatSeed"] \
			or combat_state.get("encounter") != state["encounter"] \
			or combat_state.get("character", Characters.BELLKEEPER) != character_id() \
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
	_keep_boss_growth(combat_state.get("bossGrowth", {}))
	if combat_state.get("bossMemory") is Dictionary and not combat_state.bossMemory.is_empty():
		state["bossMemory"] = combat_state.bossMemory.duplicate(true)
	if _natural(combat_state.get("bossGold", 0)):
		state.gold += int(combat_state.get("bossGold", 0))
	var accepted := _record("finish_combat", [combat_state.get("commands", []).duplicate(true)])
	if state.roomKind == "trial":
		state.trial_result = "victory" if combat_state.result == "victory" and state.hp > 0 else "defeat"
		state.roomsCleared += int(state.trial_result == "victory")
		_win_campaign()
		return accepted
	if combat_state["result"] == "defeat" or state["hp"] == 0:
		state["phase"] = "dead"
		state["result"] = "defeat"
		return accepted
	state["roomsCleared"] += 1
	_campaign_relics("win_fight")
	if state.roomKind == "elite":
		_campaign_relics("win_elite")
	if state["roomKind"] == "boss":
		if state.act + 1 == state.actCount:
			if state.version >= TRIAL_VERSION and state.actCount == Campaign.ACTS.size():
				state.phase = "trial_gate"
				state.offers = {"heal": mini(Campaign.TRIAL_RECOVERY, state.maxHp - state.hp)}
			else:
				_win_campaign()
		else:
			state.gold += LongClimb.BOSS_GOLD if long_climb() else 35
			if state.version >= Characters.ACT_HEAL_VERSION:
				# From version 139 the hero walks into each new act at full HP, so the passage's heal has nothing left to give.
				state.hp = state.maxHp
			var recovery: int = 24 - _oath_rules.passage_heal_penalty
			state["offers"] = {"relic": _relic_offer(), "heal": mini(recovery, state.maxHp - state.hp)}
			var bargain: Variant = _bargain_offer()
			if bargain != null:
				state.offers["bargain"] = bargain
			if state.version >= BossRelics.VERSION:
				var boss_relics := BossRelics.offer(_relics, character_id(), state.relics, _random)
				if not boss_relics.is_empty():
					state.offers["boss"] = boss_relics
			if long_climb():
				state.offers["cards"] = _boss_cards()
			state["phase"] = "boss_reward"
		return accepted
	var elite: bool = state.roomKind == "elite"
	var gain: int = (25 + _random() % 11) if elite else (12 + _random() % 7)
	state["gold"] += gain
	var relic: Variant = null
	if long_climb():
		state["offers"] = _climb_cards(elite)
		state.offers.merge({"gold_gained": gain, "relic_gained": null, "potion": _potion_drop(_rooms[state.current])})
		if elite:
			state.offers["relics"] = _relic_choices(LongClimb.RELIC_CHOICES)
		state["phase"] = "reward"
		return accepted
	if elite:
		relic = _relic_offer()
		if relic != null:
			_gain_relic(relic)
	state["offers"] = {
		"cards": _reward_cards(elite),
		"gold_gained": gain, "relic_gained": relic
	}
	if state.version >= ECONOMY_VERSION:
		state.offers["potion"] = _potion_drop(_rooms[state.current])
	state["phase"] = "reward"
	return accepted

func _win_campaign() -> void:
	state.phase = "victory"
	state.result = "victory"
	state.offers = {}

func choose_trial(enter: bool) -> Dictionary:
	if state.phase != "trial_gate":
		return _fail("The Underworks are unavailable.")
	if enter:
		state.hp += state.offers.heal
		state.combatSeed = _room_roll(_rooms[state.current], TRIAL_SHUFFLE_SALT)
		state.roomKind = "trial"
		state.encounter = Campaign.TRIAL_ENCOUNTER
		state.phase = "combat"
		state.offers = {}
	else:
		_win_campaign()
	return _record("trial", [enter])

# Takes one of the gifts offered before the first room of a run.
func choose_gift(id: String) -> Dictionary:
	if state.phase != "route" or not state.has("gifts"):
		return _fail("No gift is offered.")
	for gift in state.gifts:
		if gift.id != id:
			continue
		var lost: int = mini(gift.get("lose_max_hp", 0), state.maxHp - 1)
		state.maxHp += gift.get("max_hp", 0) - lost
		state.hp = clampi(state.hp + gift.get("max_hp", 0), 1, state.maxHp)
		if gift.has("lose_gold"):
			state.gold = 0
		state.gold += gift.get("gold", 0)
		if gift.has("lose_relic"):
			state.relics.erase(gift.lose_relic)
		for kind in {"upgrades": "upgrade", "remove_basics": "remove_basic", "potions": "potion"}:
			if gift.has(kind):
				_pickup_random("gift", {"upgrades": "upgrade", "remove_basics": "remove_basic", "potions": "potion"}[kind], gift[kind])
		if gift.has("card"):
			state.deck.append({"card": gift.card, "upgraded": true} if gift.get("upgraded", false) else gift.card)
		if gift.has("relic"):
			_gain_relic(gift.relic)
		state.erase("gifts")
		# A gift is not a relic: its notes read like an event's, and it has no count of its own.
		for note in state.get("relicNotes", []):
			if note.get("id", "") == "gift":
				note.erase("id")
				note["event"] = true
		if state.has("relicGains"):
			state.relicGains.erase("gift")
		return _record("gift", [id])
	return _fail("That gift is not offered.")

# Picks one of the relics an elite or a strongbox offers. The others stay behind.
func choose_relic(id: String) -> Dictionary:
	if state.phase not in ["reward", "treasure"] or id not in state.offers.get("relics", []):
		return _fail("That relic is not offered here.")
	_gain_relic(id)
	state.offers.relics = []
	if state.phase == "treasure":
		_room_done()
	return _record("relic", [id])

func choose_boss_reward(choice: String) -> Dictionary:
	if state.phase != "boss_reward":
		return _fail("No passage reward is open.")
	if state.offers.has("boss") and _boss_pick(choice) == "":
		return _fail("Choose a boss relic first")
	if not state.offers.has("boss") and state.offers.has("cards"):
		# The boss's rare cards come after its relic and before the passage reward. "card:" alone takes none.
		if not choice.begins_with("card:"):
			return _fail("Choose a card or leave them first.")
		var picked := choice.trim_prefix("card:")
		if picked != "" and picked not in state.offers.cards:
			return _fail("Card is not in this reward.")
		if picked != "":
			state.deck.append(picked)
		state.offers.erase("cards")
		return _record("boss_reward", [choice])
	if choice == "cache" or (choice == "heal" and state.offers.heal > 0) \
			or (choice == "bargain" and state.offers.has("bargain")) or _boss_pick(choice) != "":
		state.erase("relicNotes")
	# The boss relic comes first and on its own; the usual reward is still chosen after it.
	if _boss_pick(choice) != "":
		_gain_relic(_boss_pick(choice))
		state.offers.erase("boss")
		return _record("boss_reward", [choice])
	match choice:
		"heal":
			if state.offers.heal == 0:
				return _fail("Already at full health.")
			state.hp += state.offers.heal
		"cache":
			if state.offers.relic == null:
				state.gold += 35
			else:
				_gain_relic(state.offers.relic)
		"bargain":
			if not state.offers.has("bargain"):
				return _fail("No bargain is offered here.")
			_gain_relic(state.offers.bargain)
		_:
			return _fail("Unknown passage reward.")
	state.offers = {}
	state.phase = "act_break"
	return _record("boss_reward", [choice])

# "boss0", "boss1" or "boss2" names one of the passage's boss relics; anything else names none.
func _boss_pick(choice: String) -> String:
	var picks: Array = state.get("offers", {}).get("boss", [])
	if not choice.begins_with("boss") or not choice.substr(4).is_valid_int():
		return ""
	var index := choice.substr(4).to_int()
	return str(picks[index]) if index >= 0 and index < picks.size() else ""

# Takes the growth a fight added to the boss relics held. Counters only ever climb.
func _keep_boss_growth(growth: Variant) -> void:
	if not growth is Dictionary:
		return
	for id in growth:
		if id is String and state.relics.has(id) and _relics.get(id, {}).get("boss", false) and _natural(growth[id]):
			if not state.has("bossGrowth"):
				state["bossGrowth"] = {}
			state.bossGrowth[id] = maxi(int(state.bossGrowth.get(id, 0)), int(growth[id]))

func advance_act() -> Dictionary:
	if state.phase != "act_break" or state.act + 1 >= state.actCount:
		return _fail("The next act is unavailable.")
	state.act += 1
	_open_act()
	return _record("advance_act")

func _room_done() -> void:
	state["phase"] = "room_done"
	state["offers"] = {}
	state["roomsCleared"] += 1

func choose_reward(card_id: String) -> Dictionary:
	if state["phase"] != "reward":
		return _fail("No card reward is open.")
	if card_id != "skip" and not state["offers"]["cards"].has(card_id):
		return _fail("Card is not in this reward.")
	if card_id != "skip":
		state["deck"].append({"card": card_id, "upgraded": true} if card_id in state.offers.get("upgraded", []) else card_id)
		if state.version >= ECONOMY_VERSION:
			state.offers.cards.clear()
			return _record("reward", [card_id])
	# Combat rooms were counted at finish_combat.
	state["phase"] = "route" if state.version >= ECONOMY_VERSION else "room_done"
	state["offers"] = {}
	return _record("reward", [card_id])

func claim_reward_potion() -> Dictionary:
	if state.phase != "reward" or state.offers.get("potion") == null:
		return _fail("No potion is available here.")
	var slot: int = state.potions.find(null)
	if slot < 0:
		return _fail("Potion slots are full.")
	state.potions[slot] = state.offers.potion
	state.offers.potion = null
	return _record("reward_potion")

func discard_potion(slot: int) -> Dictionary:
	if state.version < ECONOMY_VERSION or state.phase == "combat" or state.result != null \
			or slot < 0 or slot >= state.potions.size() or state.potions[slot] == null:
		return _fail("No potion can be discarded from that slot now.")
	state.potions[slot] = null
	if state.phase == "event" and state.offers.has("choices"):
		_refresh_event_choices(state.offers)
	return _record("discard_potion", [slot])

func choose_rest(action: String, card_index: int = -1) -> Dictionary:
	if state["phase"] != "rest":
		return _fail("No rest site is open.")
	match action:
		"heal":
			if state["offers"]["heal"] <= 0:
				return _fail("Already at full health.")
			state["hp"] += state["offers"]["heal"]
			if state.offers.has("relic_heal"):
				_note_relic(state.offers.relic_heal.id, "heal", state.offers.relic_heal.amount)
		"upgrade":
			var cost: int = state.offers.get("upgrade_cost", 0)
			if state.hp <= cost:
				return _fail("Upgrading requires more than %d HP." % cost)
			if not state["offers"]["upgradable"].has(card_index):
				return _fail("Card cannot be upgraded here.")
			var id := _card_id(state["deck"][card_index])
			state["deck"][card_index] = {"card": id, "upgraded": true}
			state.hp -= cost
			_campaign_relics("rest_upgrade")
		"leave":
			# Only when there is nothing to heal and nothing to upgrade, so the room can never trap a run.
			if state.offers.heal > 0 or not state.offers.upgradable.is_empty():
				return _fail("Rest or upgrade a card first.")
		_:
			return _fail("Unknown rest choice.")
	_room_done()
	return _record("rest", [action, card_index])

func choose_event(action: String, selection_index := -1) -> Dictionary:
	if state["phase"] != "event":
		return _fail("No event is open.")
	if state.offers.has("choices"):
		return _choose_regional_event(action, selection_index)
	if selection_index != -1:
		return _fail("This event choice takes no card.")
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
	_room_done()
	return _record("event", [action])

func _choose_regional_event(action: String, selection_index: int) -> Dictionary:
	for choice in state.offers.choices:
		if choice.id != action:
			continue
		var reason := _event_rejection(choice)
		if not reason.is_empty():
			return _fail(reason)
		if choice.selection == "" and selection_index != -1:
			return _fail("This event choice takes no selection.")
		if choice.selection != "" and not _event_selection_indices(choice.selection).has(selection_index):
			return _fail("Choose an eligible potion." if choice.selection == "potion" else "Choose an eligible card.")
		var cost: Dictionary = choice.cost
		var reward: Dictionary = choice.reward
		state.gold += reward.get("gold", 0) - cost.get("gold", 0)
		state.maxHp += reward.get("max_hp", 0) - cost.get("max_hp", 0)
		state.hp = mini(state.maxHp, state.hp - cost.get("hp", 0) + reward.get("heal", 0))
		match choice.selection:
			"remove", "sell": state.deck.remove_at(selection_index)
			"upgrade": state.deck[selection_index] = {"card": _card_id(state.deck[selection_index]), "upgraded": true}
			"copy":
				var entry: Variant = state.deck[selection_index]
				state.deck.append(entry.duplicate(true) if entry is Dictionary else entry)
			"potion": state.potions[selection_index] = null
			"relic": state.relics.remove_at(selection_index)
			"transform": _transform_card(selection_index, reward.get("upgraded", false))
		if reward.has("upgrade_random"):
			_event_upgrades(reward.upgrade_random)
		if reward.has("card"):
			state.deck.append({"card": reward.card, "upgraded": true} if reward.get("upgraded", false) else reward.card)
		if reward.has("curse"):
			state.deck.append(reward.curse)
		if reward.has("relic"):
			_gain_relic(reward.relic)
		if reward.has("potion"):
			state.potions[state.potions.find(null)] = reward.potion
		_room_done()
		return _record("event", [action, selection_index] if selection_index >= 0 else [action])
	return _fail("Unknown event choice.")

# Event rolls come from the room's seed, so they never shift the campaign's reward rolls.
func _transform_card(index: int, upgraded: bool) -> void:
	var old_id := _card_id(state.deck[index])
	var pool := _reward_pool().filter(func(id): return id != old_id)
	var new_id: String = pool[_room_roll(_rooms[state.current], EVENT_CARD_SALT) % pool.size()]
	var name: String = _cards[old_id].name + ("+" if _upgraded(state.deck[index]) else "")
	state.deck[index] = {"card": new_id, "upgraded": true} if upgraded else new_id
	_append_note({"event": true, "kind": "transform", "names": [name, _cards[new_id].name + ("+" if upgraded else "")]})

func _event_upgrades(count: int) -> void:
	var names: Array[String] = []
	for step in range(count):
		var open := _upgradable_indices()
		if open.is_empty():
			break
		var index: int = open[_room_roll(_rooms[state.current], EVENT_CARD_SALT + step) % open.size()]
		names.append(_cards[_card_id(state.deck[index])].name)
		state.deck[index] = {"card": _card_id(state.deck[index]), "upgraded": true}
	_append_note({"event": true, "kind": "upgrade", "names": names})

func shop_action(action: String, index: int = -1) -> Dictionary:
	if state["phase"] != "shop":
		return _fail("No shop is open.")
	if action == "leave":
		_room_done()
		return _record("shop", [action, index])
	if state.offers.get("transactions_left", 1) == 0:
		return _fail("You already made a bargain at this merchant.")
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
		"buy_relic" when state.offers.has("relics"):
			var wares: Array = state.offers.relics
			if index < 0 or index >= wares.size() or wares[index] == null or state.relics.has(wares[index].id):
				return _fail("Relic is unavailable.")
			if state.gold < wares[index].price:
				return _fail("Not enough gold.")
			state.gold -= wares[index].price
			_gain_relic(wares[index].id)
			wares[index] = null
			# A relic may change the deck, so the cards open to removal are counted again unless one was removed.
			if not state.offers.removable_indices.is_empty():
				state.offers.removable_indices = _removable_indices()
		"buy_relic":
			var offer: Variant = state.offers.get("relic")
			if offer == null or state.relics.has(offer.id):
				return _fail("Relic is unavailable.")
			if state.gold < offer.price:
				return _fail("Not enough gold.")
			state.gold -= offer.price
			_gain_relic(offer.id)
			state.offers.relic = null
		"remove":
			if not state["offers"]["removable_indices"].has(index):
				return _fail("Card removal is unavailable for that card.")
			if state["gold"] < state["offers"]["remove_cost"]:
				return _fail("Not enough gold.")
			state["gold"] -= state["offers"]["remove_cost"]
			state["deck"].remove_at(index)
			if state.version >= ECONOMY_VERSION:
				state.removals += 1
				state.offers.removable_indices.clear()
			else:
				state.offers.removable_indices = _removable_indices()
		_:
			return _fail("Unknown shop action.")
	if state.offers.has("transactions_left"):
		state.offers.transactions_left -= 1
	return _record("shop", [action, index])

func claim_treasure() -> Dictionary:
	if state["phase"] != "treasure":
		return _fail("No treasure is open.")
	var relic: Variant = state["offers"]["relic"]
	if relic == null:
		state["gold"] += state["offers"]["gold_if_no_relic"]
	else:
		_gain_relic(relic)
	_room_done()
	return _record("treasure")

func continue_route() -> Dictionary:
	if state["phase"] != "room_done":
		return _fail("Room is not complete.")
	state["phase"] = "route"
	return _record("continue")
