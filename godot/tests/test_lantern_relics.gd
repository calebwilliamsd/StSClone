extends SceneTree

# Checks the Lantern relics (version 125): the retired pool, every new relic in a real fight, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Lantern = preload("res://scripts/lantern_relics.gd")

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

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	var fresh := Lantern.relics()
	_check(fresh.size() == 36, "36 Lantern relics")
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 0) == Characters.LANTERN_RELICS_VERSION)
	_check(retired.size() == 36, "36 relics from versions 80 to 85 retired (got %d)" % retired.size())
	for id in retired:
		var since: int = relics[id].get("introduced_in", 0)
		_check(not relics[id].has("character") and since >= 80 and since <= Lantern.RETIRED_THROUGH, "only versions 80 to 85 retire: " + id)
	var names := {}
	for id in relics:
		names[relics[id].name] = names.get(relics[id].name, 0) + 1
	_check(names.keys().all(func(name): return names[name] == 1), "every relic name is unique")
	_check(relics.size() == 256, "the relic list holds every version's relics (got %d)" % relics.size())
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]:
		var run := Run.new(42, [], 3, 0, Characters.LANTERN_RELICS_VERSION, character)
		var pool: Array = run._available_relics()
		_check(not pool.any(func(id): return relics[id].get("retired_in", 9999) <= Characters.LANTERN_RELICS_VERSION), "version 125 runs offer no retired relic: " + character)
		_check(fresh.keys().all(func(id): return pool.has(id)), "new runs offer every Lantern relic: " + character)
		_check(pool.has("borrowedHour") and pool.has("ballastKeel"), "new runs keep the Clockwork and Ballast relics: " + character)
	var old_run := Run.new(42, [], 3, 0, Characters.BALLAST_RELICS_VERSION, Characters.BELLKEEPER)
	var old_pool: Array = old_run._available_relics()
	_check(retired.all(func(id): return old_pool.has(id)), "version 124 runs keep the relics from versions 80 to 85")
	_check(not old_pool.has("spillway"), "older runs never see Lantern relics")

	# Every new relic lasts six turns of a real fight, with a potion drunk on turn 2.
	for id in fresh:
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

	# Spillway: healing past full becomes Block.
	var state := _fight(rules, ["spillway"])
	state.player.hp = 60
	rules._card_effect(state, {"kind": "heal", "amount": 9}, -1)
	_check(state.player.hp == 64 and state.player.block == 5, "Spillway turns 5 extra healing into Block (got %d)" % state.player.block)

	# Ember Heart: healing burns the enemy with the most HP.
	state = _fight(rules, ["emberHeart"])
	state.enemies[0].hp = 150
	rules._card_effect(state, {"kind": "heal", "amount": 6}, -1)
	_check(state.player.hp == 56, "Ember Heart still heals")
	_check(state.enemies.size() < 2 or state.enemies[1].hp == 194, "Ember Heart burns the heaviest enemy for 6")

	# Quickwater Charm: your debuffs wear off twice as fast.
	state = _fight(rules, ["quickwaterCharm"])
	var plain := _fight(rules, [])
	for side in [state, plain]:
		side.player.status.weak = 3
	_end(rules, state)
	_end(rules, plain)
	_check(state.player.status.weak == maxi(0, plain.player.status.weak - 1), "Quickwater Charm takes Weak off twice as fast")
	state = _fight(rules, ["quickwaterCharm"])
	state.player.status.poison = 4
	rules._tick_damage_over_time(state, state.player, -1)
	_check(state.player.hp == 46 and state.player.status.poison == 2, "Quickwater Charm takes 2 Poison off a tick")

	# Steeping Jar: a held attack hits 3 harder for each turn it waited.
	state = _fight(rules, ["steepingJar"])
	var foe := _living(state)
	for instance in state.piles.hand:
		if instance.card == "bellHammer":
			instance["held"] = 2
			break
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].hp == 200 - 13, "Steeping Jar adds 6 after two turns held (got %d)" % (200 - state.enemies[foe].hp))
	_check(not state.has("steep"), "Steeping Jar clears after the card")

	# Spinning Top: playing the last card in hand draws 2.
	state = _fight(rules, ["spinningTop"])
	while state.piles.hand.size() > 1:
		state.piles.discard.append(state.piles.hand.pop_back())
	var last: Dictionary = state.piles.hand[0]
	_play_first(rules, state, last.card)
	_check(state.piles.hand.size() == 2 and state.top == 1, "Spinning Top draws 2 when the hand empties")
	_end(rules, state)
	_check(state.top == 0, "Spinning Top resets each turn")

	# Dinner Gong: one damage to every enemy for each card played.
	state = _fight(rules, ["dinnerGong"])
	state.energy = 10
	_play_first(rules, state, "closeShutters")
	_play_first(rules, state, "closeShutters")
	_check(state.gong == 2, "Dinner Gong counts two cards")
	var gong_first: int = state.events.size()
	_end(rules, state)
	var rung: Array = state.events.slice(gong_first).filter(func(event): return event.kind == "damage" and event.source == state.player.name)
	_check(rung.size() == state.enemies.size() and rung.all(func(event): return event.amount + event.absorbed == 2), "Dinner Gong hits every enemy for 2")

	# Second Shadow: the first killing blow leaves you at 1 HP with 15 Block.
	state = _fight(rules, ["secondShadow"])
	rules._damage(state, state.player, 100, -1, false, "")
	_check(state.player.hp == 1 and state.player.block == 15, "Second Shadow saves you once")
	rules._damage(state, state.player, 100, -1, false, "")
	_check(state.player.hp == 0, "Second Shadow works only once")

	# Cracked Loupe: Vulnerable takes 75% more.
	state = _fight(rules, ["crackedLoupe"])
	foe = _living(state)
	state.enemies[foe].status.vulnerable = 1
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].hp == 200 - 11, "Cracked Loupe turns 7 into 11 (got %d)" % (200 - state.enemies[foe].hp))

	# Numbing Net: poisoned enemies hit 2 softer.
	state = _fight(rules, ["numbingNet"])
	var hp_before: int = state.player.hp
	state.enemies[0].status.poison = 3
	state.enemies[0].status.strength = 0
	state.enemies[0].status.weak = 0
	rules._strike(state, state.enemies[0], [-1], 10)
	_check(hp_before - state.player.hp == 8, "Numbing Net cuts a 10 hit to 8")

	# Glass Knuckles: +2 on your hits, +1 on theirs.
	state = _fight(rules, ["glassKnuckles"])
	foe = _living(state)
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].hp == 200 - 9, "Glass Knuckles makes Bell Hammer deal 9")
	hp_before = state.player.hp
	state.enemies[0].status.strength = 0
	state.enemies[0].status.weak = 0
	rules._strike(state, state.enemies[0], [-1], 10)
	_check(hp_before - state.player.hp == 11, "Glass Knuckles makes a 10 hit deal 11")

	# Morning Whetstone and Whetstone Ring upgrade the hand.
	state = _fight(rules, ["morningWhetstone"])
	_check(state.piles.hand.all(func(instance): return instance.upgraded), "Morning Whetstone upgrades the opening hand")
	state = _fight(rules, ["whetstoneRing"])
	_check(not state.piles.hand.any(func(instance): return instance.upgraded), "Whetstone Ring waits for turn 2")
	_end(rules, state)
	_check(state.piles.hand.all(func(instance): return instance.upgraded), "Whetstone Ring upgrades the hand on turn 2")

	# Magpie Hook takes all Block from the enemy that holds the most.
	state = _fight(rules, ["magpieHook"])
	state.enemies[0].block = 9
	rules._apply_alchemy(state, {"kind": "steal_block", "amount": 1}, "magpieHook", -1)
	_check(state.enemies[0].block == 0 and state.player.block == 9, "Magpie Hook takes 9 Block")

	# Quilted Vest: 1 Block for each card in hand.
	state = _fight(rules, ["quiltedVest"])
	var cards_held: int = state.piles.hand.size()
	_check(state.player.block == cards_held, "Quilted Vest gives %d Block at the start of the turn" % cards_held)
	rules._apply_alchemy(state, {"kind": "hand_guard", "amount": 1}, "quiltedVest", -1)
	_check(state.player.block == 2 * cards_held, "Quilted Vest gives Block for each card in hand")

	# A retired relic still works in an older save's fight.
	state = _fight(rules, [retired[0]])
	_end(rules, state)
	_check(state.result != null or state.turn == 2, "retired relics still work in old fights")

	print("lantern relics: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
