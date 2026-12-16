extends SceneTree

# Checks the clockwork relics (version 123): the retired pool, every new relic in a real fight, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Clockwork = preload("res://scripts/clockwork_relics.gd")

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
	var fresh := Clockwork.relics()
	_check(fresh.size() == 34, "34 clockwork relics")
	# Later batches retire more relics; this batch owns the ones retired at its own version.
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 0) == Characters.CLOCKWORK_RELICS_VERSION)
	_check(retired.size() == 33, "33 old shared relics retired (got %d)" % retired.size())
	for id in retired:
		_check(relics[id].retired_in == Characters.CLOCKWORK_RELICS_VERSION and not relics[id].has("character") \
			and relics[id].get("introduced_in", 0) <= Clockwork.RETIRED_THROUGH, "only old shared relics retire: " + id)
	for id in fresh:
		# The version 138 refit retires a few clockwork relics; apart from that mark they match.
		var held: Dictionary = relics.get(id, fresh[id]).duplicate()
		if held.get("retired_in", 0) == Characters.RELIC_REFIT_VERSION:
			held.erase("retired_in")
		_check(held == fresh[id], "no id clash: " + id)
	var names := {}
	for id in relics:
		names[relics[id].name] = names.get(relics[id].name, 0) + 1
	_check(names.keys().all(func(name): return names[name] == 1), "every relic name is unique")
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]:
		var run := Run.new(42, [], 3, 0, Characters.CLOCKWORK_RELICS_VERSION, character)
		var pool: Array = run._available_relics()
		_check(not pool.any(func(id): return retired.has(id)), "new runs offer no retired relic: " + character)
		_check(fresh.keys().all(func(id): return pool.has(id)), "new runs offer every clockwork relic: " + character)
	var old_run := Run.new(42, [], 3, 0, Characters.ALCHEMY_VERSION, Characters.BELLKEEPER)
	var old_pool: Array = old_run._available_relics()
	_check(retired.all(func(id): return old_pool.has(id) or relics[id].get("starter_only", false)), "older runs keep the old relics")
	_check(not old_pool.has("borrowedHour"), "older runs never see clockwork relics")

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

	# Borrowed Hour: 3 unspent Energy on turn 1 returns as 6 on turn 3.
	var state := _fight(rules, ["borrowedHour"])
	_end(rules, state)
	_check(state.energy == Rules.START_ENERGY, "Borrowed Hour pays nothing on turn 2")
	_end(rules, state)
	_check(state.turn == 3 and state.energy == Rules.START_ENERGY + 6, "Borrowed Hour returns 6 Energy on turn 3 (got %d)" % state.energy)

	# Twice-Brewed Cork: the first potion works twice, the second once.
	state = _fight(rules, ["twiceBrewedCork"], ["doublingDram", "doublingDram"])
	rules.dispatch(state, {"type": "potion", "slot": 0})
	_check(state.player.block == 24, "Twice-Brewed Cork doubles Doubling Dram twice (got %d)" % state.player.block)
	var block_before: int = state.player.block
	rules.dispatch(state, {"type": "potion", "slot": 1})
	_check(state.player.block == (block_before + 4) * 2, "the second potion works once")

	# Inverted Prism: Blood Tithe's 6 HP becomes 12 Block.
	state = _fight(rules, ["invertedPrism"], ["bloodTithe"])
	rules.dispatch(state, {"type": "potion", "slot": 0})
	_check(state.player.hp == 44 and state.player.block == 12, "Inverted Prism turns 6 HP lost into 12 Block")

	# Shepherd's Crook: overkill carries to the enemy with the least HP.
	state = _fight(rules, ["shepherdsCrook"])
	if state.enemies.size() >= 2:
		state.enemies[0].hp = 1
		state.enemies[1].hp = 150
		_play_first(rules, state, "bellHammer", 0)
		_check(state.enemies[0].hp == 0 and state.enemies[1].hp < 150, "Shepherd's Crook carries the overkill")
		_check(_relic_events(state, "shepherdsCrook") == 1, "Shepherd's Crook logs once")

	# Resonance Fork: the 5th card of a turn resolves again.
	state = _fight(rules, ["resonanceFork"], [], ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"])
	state.energy = 10
	var foe := _living(state)
	var hits := []
	for play in range(5):
		var before: int = state.enemies[foe].hp
		_play_first(rules, state, "bellHammer", foe)
		hits.append(before - state.enemies[foe].hp)
	_check(hits[4] == hits[3] * 2, "Resonance Fork doubles the 5th card (%s)" % str(hits))
	_end(rules, state)
	_check(state.forkPlays == 0, "Resonance Fork counts again each turn")

	# Grudge Mirror: HP lost to an attack hits that attacker back.
	state = _fight(rules, ["grudgeMirror"])
	for _turn in range(3):
		if state.result != null:
			break
		var hp_before: int = state.player.hp
		var enemy_hp: Array = state.enemies.map(func(enemy): return enemy.hp)
		_end(rules, state)
		var lost := hp_before - int(state.player.hp)
		if lost > 0:
			var dealt := 0
			for index in range(state.enemies.size()):
				dealt += enemy_hp[index] - state.enemies[index].hp
			_check(dealt >= lost - 6 and _relic_events(state, "grudgeMirror") > 0, "Grudge Mirror strikes back")
			break
	_check(state.grudge == -1, "Grudge Mirror forgets the attacker after its turn")

	# Overflow Valve: Block above 10 hits every enemy, up to 12.
	state = _fight(rules, ["overflowValve"])
	state.player.block = 30
	for enemy in state.enemies:
		enemy.block = 0
	_end(rules, state)
	_check(state.enemies.all(func(enemy): return enemy.hp == 188), "Overflow Valve deals 12 to every enemy")

	# Glass Lung: 2 Block per card left in hand.
	state = _fight(rules, ["glassLung"])
	var held: int = state.piles.hand.size()
	_end(rules, state)
	_check(state.events.any(func(event): return event.kind == "block" and event.amount == held * 2), "Glass Lung guards %d" % (held * 2))

	# Gilded Pendulum: draw 1 on odd turns, 5 Block on even turns.
	var plain := _fight(rules, [])
	state = _fight(rules, ["gildedPendulum"])
	_check(state.piles.hand.size() == plain.piles.hand.size() + 1, "Gilded Pendulum draws on turn 1")
	_end(rules, state)
	_check(state.events.any(func(event): return event.kind == "block" and event.amount == 5), "Gilded Pendulum guards on turn 2")

	# Stopped Clock: every enemy sleeps on turn 4.
	state = _fight(rules, ["stoppedClock"])
	for _turn in range(3):
		_end(rules, state)
	_check(state.turn == 4 and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.get("slumber", false)), "Stopped Clock puts every enemy to sleep")
	var hp_turn4: int = state.player.hp
	_end(rules, state)
	_check(state.player.hp >= hp_turn4 - 6, "sleeping enemies do not attack")

	# Mirror Shard: a free, vanishing copy at the start of the fight.
	state = _fight(rules, ["mirrorShard"])
	var copy: Dictionary = state.piles.hand[-1]
	_check(copy.get("free", false) and copy.get("vanish", false), "Mirror Shard copy is free and vanishes")

	# Pry Bar aims at the enemy with the most HP and strips its Block.
	state = _fight(rules, ["pryBar"])
	if state.enemies.size() >= 2:
		state.enemies[1].hp = 250
		state.enemies[1].block = 9
		_play_first(rules, state, "bellHammer", 0)
		_check(state.enemies[1].block == 0 and state.enemies[1].hp == 250 - 13, "Pry Bar cracks the heaviest enemy")

	# Promissory Note: 2 Energy now, 1 less next turn.
	state = _fight(rules, ["promissoryNote"])
	_check(state.energy == Rules.START_ENERGY + 2, "Promissory Note lends 2 Energy")
	_end(rules, state)
	_check(state.energy == Rules.START_ENERGY - 1, "Promissory Note takes 1 back")

	# A retired relic still works in an older save's fight.
	state = _fight(rules, [retired[0]])
	_end(rules, state)
	_check(state.result != null or state.turn == 2, "retired relics still work in old fights")

	print("clockwork relics: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
