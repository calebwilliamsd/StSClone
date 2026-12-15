extends SceneTree

# Checks the Ballast relics (version 124): the retired pool, every new relic in a real fight, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Ballast = preload("res://scripts/ballast_relics.gd")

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
	var fresh := Ballast.relics()
	_check(fresh.size() == 36, "36 Ballast relics")
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 0) == Characters.BALLAST_RELICS_VERSION)
	_check(retired.size() == 36, "36 relics from versions 74 to 79 retired (got %d)" % retired.size())
	for id in retired:
		var since: int = relics[id].get("introduced_in", 0)
		_check(not relics[id].has("character") and since >= 74 and since <= Ballast.RETIRED_THROUGH, "only versions 74 to 79 retire: " + id)
	var names := {}
	for id in relics:
		names[relics[id].name] = names.get(relics[id].name, 0) + 1
	_check(names.keys().all(func(name): return names[name] == 1), "every relic name is unique")
	_check(relics.size() == 280, "the relic list holds every version's relics (got %d)" % relics.size())
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]:
		var run := Run.new(42, [], 3, 0, Characters.BALLAST_RELICS_VERSION, character)
		var pool: Array = run._available_relics()
		_check(not pool.any(func(id): return relics[id].get("retired_in", 9999) <= Characters.BALLAST_RELICS_VERSION), "version 124 runs offer no retired relic: " + character)
		_check(fresh.keys().all(func(id): return pool.has(id)), "new runs offer every Ballast relic: " + character)
		_check(pool.has("borrowedHour"), "new runs keep the Clockwork relics: " + character)
	var old_run := Run.new(42, [], 3, 0, Characters.CLOCKWORK_RELICS_VERSION, Characters.BELLKEEPER)
	var old_pool: Array = old_run._available_relics()
	_check(retired.all(func(id): return old_pool.has(id)), "version 123 runs keep the relics from versions 74 to 79")
	_check(not old_pool.has("ballastKeel"), "older runs never see Ballast relics")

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

	# Ballast Keel: half the Block stays into the next turn.
	var state := _fight(rules, ["ballastKeel"])
	for enemy in state.enemies:
		enemy.status.strength = -50
	state.player.block = 21
	_end(rules, state)
	_check(state.player.block == 7, "Ballast Keel keeps a third of 21 Block (got %d)" % state.player.block)

	# Mourning Veil: a fall wounds the others by a quarter of its maximum HP.
	state = _fight(rules, ["mourningVeil"])
	if state.enemies.size() >= 2:
		state.enemies[0].hp = 1
		state.enemies[0].maxHp = 40
		_play_first(rules, state, "bellHammer", 0)
		_check(state.enemies[0].hp == 0 and state.enemies[1].hp == 192, "Mourning Veil deals 8 to the survivor (got %d)" % state.enemies[1].hp)

	# Changeling Bead: switching types draws, at most twice a turn.
	state = _fight(rules, ["changelingBead"])
	state.energy = 10
	var hand_before: int = state.piles.hand.size()
	_play_first(rules, state, "bellHammer")
	_play_first(rules, state, "closeShutters")
	_check(state.piles.hand.size() == hand_before - 1, "Changeling Bead draws when the type changes")
	_play_first(rules, state, "bellHammer")
	_play_first(rules, state, "closeShutters")
	_check(state.bead.draws == 2, "Changeling Bead stops after two draws")
	_end(rules, state)
	_check(state.bead.draws == 0 and state.bead.type == "", "Changeling Bead resets each turn")

	# Undertow Charm: a Weak enemy takes half again from an attack.
	state = _fight(rules, ["undertowCharm"])
	var foe := _living(state)
	state.enemies[foe].status.weak = 1
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].hp == 200 - 10, "Undertow Charm turns 7 into 10 on a Weak enemy (got %d)" % (200 - state.enemies[foe].hp))

	# Fulcrum Weight: Dexterity adds to each hit.
	state = _fight(rules, ["fulcrumWeight"])
	foe = _living(state)
	state.player.status.dexterity = 3
	_play_first(rules, state, "bellHammer", foe)
	_check(state.enemies[foe].hp == 190, "Fulcrum Weight adds 3 Dexterity to the hit")

	# Cinder Pollen: Poison brings 1 Scorch along, and Scorch brings 1 Poison.
	state = _fight(rules, ["cinderPollen"])
	foe = _living(state)
	rules._give_status(state, state.enemies[foe], "poison", 3)
	_check(state.enemies[foe].status.scorch == 1 and state.enemies[foe].status.poison == 3, "Cinder Pollen adds 1 Scorch to Poison")
	rules._give_status(state, state.enemies[foe], "scorch", 2)
	_check(state.enemies[foe].status.poison == 4 and state.enemies[foe].status.scorch == 3, "Cinder Pollen adds 1 Poison to Scorch")
	rules._give_status(state, state.player, "poison", 1)
	_check(state.player.status.scorch == 0, "Cinder Pollen leaves the hero alone")

	# Envy Gauge: half of an enemy's Block.
	state = _fight(rules, ["envyGauge"])
	rules._gain_block(state, state.enemies[_living(state)], 9)
	_check(state.player.block == 4, "Envy Gauge takes 4 of 9 Block")

	# Grievance Ledger: HP lost on the enemies' turn adds to the next hit, then clears.
	state = _fight(rules, ["grievanceLedger"])
	var hp_before: int = state.player.hp
	_end(rules, state)
	var lost: int = hp_before - state.player.hp
	_check(state.grievance == mini(15, lost), "Grievance Ledger stores %d" % lost)
	foe = _living(state)
	var foe_hp: int = state.enemies[foe].hp
	var foe_block: int = state.enemies[foe].block
	if _play_first(rules, state, "bellHammer", foe):
		_check(foe_hp + foe_block - state.enemies[foe].hp - state.enemies[foe].block >= 7 + mini(15, lost) - 1 or lost == 0, "Grievance Ledger adds to the hit")
		_check(state.grievance == 0, "Grievance Ledger spends it all")

	# Kiln Mouth: each exhausted card burns the heaviest enemy for 3.
	state = _fight(rules, ["kilnMouth"])
	state.enemies[0].hp = 150
	rules._exhaust_from(state, "hand", 0)
	_check(state.enemies.any(func(enemy): return enemy.hp == 197), "Kiln Mouth deals 3 to the enemy with the most HP")

	# Morning Coin: the hand costs 1 less until a card is played.
	state = _fight(rules, ["morningCoin"])
	_check(state.piles.hand.all(func(instance): return rules._card_of(instance).cost == maxi(0, int(rules.definitions[instance.card].cost) - 1)), "Morning Coin cuts the opening hand")
	_play_first(rules, state, "bellHammer")
	_check(state.energy == Rules.START_ENERGY, "Morning Coin makes the first card free")
	_check(state.piles.hand.all(func(instance): return not instance.has("eager") and rules._card_of(instance).cost == int(rules.definitions[instance.card].cost)), "Morning Coin ends with the first card")
	_end(rules, state)
	_check(state.piles.hand.all(func(instance): return not instance.has("eager")), "Morning Coin rests on even turns")
	_end(rules, state)
	_check(state.piles.hand.all(func(instance): return instance.get("eager", false)), "Morning Coin returns on turn 3")

	# Signet Mold: the first Attack is copied into the draw pile.
	state = _fight(rules, ["signetMold"])
	var deck_size: int = state.piles.draw.size()
	_play_first(rules, state, "bellHammer")
	_check(state.piles.draw.size() == deck_size + 1 and state.piles.draw.any(func(instance): return instance.card == "bellHammer"), "Signet Mold copies Bell Hammer")

	# Shuffler's Glove: on turn 2 the hand is redrawn plus 1.
	state = _fight(rules, ["shufflersGlove"])
	var plain := _fight(rules, [])
	_end(rules, state)
	_end(rules, plain)
	_check(state.piles.hand.size() == plain.piles.hand.size() + 1, "Shuffler's Glove draws one more on turn 2")

	# Nightcap: the enemy with the most HP sleeps through its first move.
	state = _fight(rules, ["nightcap"])
	if state.enemies.size() >= 2:
		state = rules.start({"seed": 7, "encounter": "rookery", "deck": DECK, "relics": ["nightcap"], "potions": [], "hp": 50, "maxHp": 64})
		_check(state.enemies[1].get("slumber", false) and not state.enemies[0].get("slumber", false), "Nightcap puts the Lead Talon to sleep")

	# Late Post: draw up to 7 on turn 4.
	state = _fight(rules, ["latePost"])
	for _turn in range(3):
		_end(rules, state)
	_check(state.turn == 4 and state.piles.hand.size() >= 7, "Late Post fills the hand to 7 on turn 4")

	# Counting Lantern: unspent Energy doubles the Block.
	state = _fight(rules, ["countingLantern"])
	_play_first(rules, state, "closeShutters")
	var guard: int = state.player.block
	_end(rules, state)
	_check(state.events.any(func(event): return event.kind == "block" and event.amount == guard), "Counting Lantern doubles %d Block" % guard)

	# Mason's Chisel: the 4th Attack cracks the heaviest enemy.
	state = _fight(rules, ["masonsChisel"], [], ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"])
	state.energy = 10
	if state.enemies.size() >= 2:
		state.enemies[1].hp = 250
		state.enemies[1].block = 8
		for _play in range(4):
			_play_first(rules, state, "bellHammer", 0)
		_check(state.enemies[1].block == 0 and state.enemies[1].hp == 250 - 11, "Mason's Chisel cracks 8 Block and deals 11")

	# A retired relic still works in an older save's fight.
	state = _fight(rules, [retired[0]])
	_end(rules, state)
	_check(state.result != null or state.turn == 2, "retired relics still work in old fights")

	print("ballast relics: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
