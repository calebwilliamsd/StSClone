extends SceneTree

# Checks the Wayside relics (version 126): the retired pool, every new relic in a real fight, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Wayside = preload("res://scripts/wayside_relics.gd")

const DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, potions := [], deck := DECK, enemy_hp := 200) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": relics,
		"potions": potions, "hp": 50, "maxHp": 64})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _play_first(rules: Rules, state: Dictionary, card_id: String, target := -2) -> bool:
	for instance in state.piles.hand:
		if instance.card == card_id:
			var card: Dictionary = rules._card_of(instance)
			var aim: Variant = null
			if rules._needs_target(card.effects, ""):
				aim = _living(state) if target == -2 else target
			return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok
	return false

func _end(rules: Rules, state: Dictionary) -> void:
	rules.dispatch(state, {"type": "end"})

func _relic_events(state: Dictionary, id: String) -> int:
	return state.events.filter(func(event): return event.kind == "relic" and event.id == id).size()

func _enter(kind: String, relics: Array, hp := 30) -> RefCounted:
	for seed in range(32):
		var run := Run.new(seed, [], 3, 0)
		run.state.hp = hp
		run.state.gold = 100
		run.state.relics = relics.duplicate()
		for floor in run.state.map:
			for node in floor:
				if node.kind != kind:
					continue
				var room: Dictionary = run._rooms[node.id]
				if room.floor > 0:
					var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
					run.state.current = parents[0].id
					run.state.visited = [parents[0].id]
				if run.enter(node.id).ok:
					return run
	return null

func _basics(run: RefCounted) -> int:
	var basics: Array = Characters.profile(run.character_id()).starter_basics
	return run.state.deck.filter(func(entry): return run._card_id(entry) in basics).size()

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	var fresh := Wayside.relics()
	_check(fresh.size() == 24, "24 Wayside relics")
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 0) == Characters.WAYSIDE_RELICS_VERSION)
	_check(retired.size() == 24, "24 relics from versions 86 to 89 retired (got %d)" % retired.size())
	for id in retired:
		var since: int = relics[id].get("introduced_in", 0)
		_check(not relics[id].has("character") and since >= 86 and since <= Wayside.RETIRED_THROUGH, "only versions 86 to 89 retire: " + id)
	var names := {}
	for id in relics:
		names[relics[id].name] = names.get(relics[id].name, 0) + 1
	_check(names.keys().all(func(name): return names[name] == 1), "every relic name is unique")
	_check(relics.size() == 335, "the relic list holds every version's relics (got %d)" % relics.size())
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]:
		var run := Run.new(42, [], 3, 0, Characters.WAYSIDE_RELICS_VERSION, character)
		var pool: Array = run._available_relics()
		_check(not pool.any(func(id): return relics[id].get("retired_in", 9999) <= Characters.WAYSIDE_RELICS_VERSION), "version 126 runs offer no retired relic: " + character)
		_check(fresh.keys().all(func(id): return pool.has(id)), "new runs offer every Wayside relic: " + character)
		_check(pool.has("spillway") and pool.has("ballastKeel"), "new runs keep the earlier new relics: " + character)
	var old_run := Run.new(42, [], 3, 0, Characters.LANTERN_RELICS_VERSION, Characters.BELLKEEPER)
	var old_pool: Array = old_run._available_relics()
	_check(retired.all(func(id): return old_pool.has(id)), "version 125 runs keep the relics from versions 86 to 89")
	_check(not old_pool.has("pruningKnife"), "older runs never see Wayside relics")

	# Every new fight relic lasts six turns of a real fight, with a potion drunk on turn 2.
	for id in fresh:
		if fresh[id].trigger in Content.CAMPAIGN_RELIC_TRIGGERS:
			continue
		var state := _fight(rules, [id], ["kindlingJar"])
		for turn in range(6):
			if state.result != null:
				break
			_play_first(rules, state, "bellHammer")
			_play_first(rules, state, "closeShutters")
			if turn == 1 and state.potions[0] != null:
				rules.dispatch(state, {"type": "potion", "slot": 0})
			_end(rules, state)
		_check(state.result != null or state.turn == 7, "fight runs with " + id)
		_check(not state.resolving and state.actionQueue.is_empty(), "queue settles with " + id)

	# Pruning Knife removes 3 starting basics; Twin Mold copies 2 other cards.
	var shop := _enter("shop", [])
	var basics_before := _basics(shop)
	var size_before: int = shop.state.deck.size()
	shop._gain_relic("pruningKnife")
	_check(_basics(shop) == basics_before - 3 and shop.state.deck.size() == size_before - 3, "Pruning Knife removes 3 basics")
	_check(shop.state.relicNotes[-1].kind == "remove_basic" and shop.state.relicNotes[-1].names.size() == 3, "Pruning Knife names them")
	shop = _enter("shop", [])
	shop.state.deck.append("bellHammer")
	var others: int = shop.state.deck.size() - _basics(shop)
	if others > 0:
		size_before = shop.state.deck.size()
		basics_before = _basics(shop)
		shop._gain_relic("twinMold")
		_check(shop.state.deck.size() == size_before + 2 and _basics(shop) == basics_before, "Twin Mold copies 2 cards that are not basics")
	var tiny := _enter("shop", [])
	tiny.state.deck = tiny.state.deck.slice(0, 5)
	tiny._gain_relic("pruningKnife")
	_check(tiny.state.deck.size() == 5, "Pruning Knife never shrinks the deck below 5")

	# Campaign triggers can now grow maximum HP, upgrade and fill potions.
	var event := _enter("event", ["storytellersCoin"])
	var quiet := _enter("event", [])
	_check(event != null and event.state.maxHp == quiet.state.maxHp + 3, "Storyteller's Coin adds 3 maximum HP on reaching an event")
	var market := _enter("shop", ["peddlersScale", "merchantsSatchel"])
	_check(market.state.deck.any(func(entry): return entry is Dictionary and entry.get("upgraded", false)), "Peddler's Scale upgrades a card on reaching a merchant")
	_check(market.state.potions.count(null) <= maxi(0, market.state.potions.size() - 2), "Merchant's Satchel fills empty potion slots")
	var heir := _enter("shop", [])
	var slots: int = heir.state.potions.size()
	heir._gain_relic("heirloomThread")
	_check(heir.state.potions.size() == slots + 1 and heir.state.potions.any(func(potion): return potion != null), "Heirloom Thread adds a slot and fills one")

	# Steady Drip: enemy Poison holds on even turns.
	var state := _fight(rules, ["steadyDrip"])
	var foe := _living(state)
	state.turn = 2
	state.enemies[foe].status.poison = 5
	rules._tick_damage_over_time(state, state.enemies[foe], foe)
	_check(state.enemies[foe].status.poison == 5 and state.enemies[foe].hp == 195, "Steady Drip keeps Poison on an even turn")
	state.turn = 3
	rules._tick_damage_over_time(state, state.enemies[foe], foe)
	_check(state.enemies[foe].status.poison == 4, "Steady Drip lets Poison fall on an odd turn")

	# Sapper's Ring: hits count double against Block.
	state = _fight(rules, ["sappersRing"])
	foe = _living(state)
	state.enemies[foe].block = 10
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].block == 0 and state.enemies[foe].hp == 198, "Sapper's Ring: 7 against 10 Block leaves 2 damage (got %d)" % (200 - state.enemies[foe].hp))

	# Pinfeather Charm: a 0-cost card gives 2 Block.
	state = _fight(rules, ["pinfeatherCharm"])
	state.piles.hand[0]["free"] = true
	var first_card: String = state.piles.hand[0].card
	var block_before: int = state.player.block
	var free_uid: int = state.piles.hand[0].uid
	var aim: Variant = _living(state) if rules._needs_target(rules._card_of(state.piles.hand[0]).effects, "") else null
	rules.dispatch(state, {"type": "play", "uid": free_uid, "target": aim})
	_check(state.player.block >= block_before + 2, "Pinfeather Charm gives 2 Block for a free %s" % first_card)

	# Overcharge Coil: unspent Energy hits the enemy with the most HP.
	state = _fight(rules, ["overchargeCoil"])
	state.enemies[0].hp = 150
	var coil_first: int = state.events.size()
	_end(rules, state)
	_check(state.events.slice(coil_first).any(func(event): return event.kind == "damage" and event.amount + event.absorbed == 4 * Rules.START_ENERGY), "Overcharge Coil turns %d Energy into damage" % Rules.START_ENERGY)

	# Stoic Mask: hits deal 2 less while you have no Block.
	state = _fight(rules, ["stoicMask"])
	var hp_before: int = state.player.hp
	state.enemies[0].status.strength = 0
	state.enemies[0].status.weak = 0
	rules._strike(state, state.enemies[0], [-1], 10)
	_check(hp_before - state.player.hp == 8, "Stoic Mask cuts a 10 hit to 8")
	state.player.block = 5
	hp_before = state.player.hp
	rules._strike(state, state.enemies[0], [-1], 10)
	_check(hp_before - state.player.hp == 5, "Stoic Mask does nothing while you have Block")

	# Spite Lens: Weak you gain spreads to every enemy.
	state = _fight(rules, ["spiteLens"])
	rules._give_status(state, state.player, "weak", 2)
	_check(state.enemies.all(func(enemy): return enemy.status.weak == 2), "Spite Lens gives every enemy 2 Weak")

	# Crowbar: the first Attack takes the most Block.
	state = _fight(rules, ["crowbar"])
	foe = _living(state)
	var other := 1 - foe if state.enemies.size() > 1 else foe
	state.enemies[other].block = 30
	_play_first(rules, state, "bellHammer", foe)
	_check(state.player.block >= 30 - (7 if other == foe else 0) or state.enemies[other].block == 0, "Crowbar takes the Block")

	# A retired relic still works in an older save's fight.
	state = _fight(rules, ["breakwaterBell"])
	_end(rules, state)
	_check(state.result != null or state.turn == 2, "retired relics still work in old fights")

	print("wayside relics: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
