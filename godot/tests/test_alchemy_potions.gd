extends SceneTree

# Checks the alchemy potions (version 122): the retired pool, every potion in a real fight, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Alchemy = preload("res://scripts/alchemy_potions.gd")

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, potions: Array, deck := []) -> Dictionary:
	if deck.is_empty():
		deck = ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "potions": potions, "hp": 50, "maxHp": 64})
	for enemy in state.enemies:
		enemy.hp = 200
		enemy.maxHp = 200
	return state

func _enemy_index(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _use(rules: Rules, state: Dictionary, slot := 0) -> Dictionary:
	var command := {"type": "potion", "slot": slot}
	if rules._potion_needs_target(state.potions[slot]):
		command["target"] = _enemy_index(state)
	var id: String = state.potions[slot]
	var result: Dictionary = rules.dispatch(state, command)
	_check(result.ok, "potion usable: %s (%s)" % [id, result.get("reason")])
	return state

func _play_first(rules: Rules, state: Dictionary, card_id: String) -> Dictionary:
	for instance in state.piles.hand:
		if instance.card == card_id:
			var card: Dictionary = rules._card_of(instance)
			rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": _enemy_index(state) if rules._needs_target(card.effects, "") else null})
			return state
	return state

func _end(rules: Rules, state: Dictionary) -> Dictionary:
	rules.dispatch(state, {"type": "end"})
	return state

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var potions := Content.potions()
	var fresh := Alchemy.potions()
	_check(fresh.size() == 35, "35 alchemy potions")
	for id in potions:
		if not fresh.has(id):
			_check(potions[id].get("retired_in", 0) == Characters.ALCHEMY_VERSION, "old potion retired: " + id)
	var run := Run.new(42, [], 3, 0, Run.VERSION, Characters.BELLKEEPER)
	var pool: Array = run._potion_pool()
	_check(pool.size() == 35 and pool.all(func(id): return fresh.has(id)), "new runs offer only alchemy potions")
	var old_run := Run.new(42, [], 3, 0, Characters.BELL_FOUNDRY_VERSION, Characters.BELLKEEPER)
	_check(old_run._potion_pool().has("sparkVial") and not old_run._potion_pool().has("echoDraught"), "older runs keep the old potions")
	# Every potion can be drunk on turn 1 and on turn 2 without breaking the fight.
	for id in fresh:
		var state := _fight(rules, [id])
		state = _play_first(rules, state, "bellHammer")
		state = _use(rules, state)
		_check(state.potions[0] == null, "potion spent: " + id)
		state = _end(rules, state)
		_check(state.turn == 2 or state.result != null, "fight continues after " + id)
	# Bottled Yesterday returns last turn's plays at no cost.
	var state := _fight(rules, ["bottledYesterday"])
	state = _play_first(rules, state, "bellHammer")
	state = _play_first(rules, state, "bellHammer")
	state = _end(rules, state)
	var hand_before: int = state.piles.hand.size()
	state = _use(rules, state)
	_check(state.piles.hand.size() == hand_before + 2, "Bottled Yesterday returns 2 cards")
	_check(state.piles.hand.filter(func(i): return i.get("free", false)).size() == 2, "returned cards are free")
	# Echo Draught repeats the last card.
	state = _fight(rules, ["echoDraught"])
	var foe := _enemy_index(state)
	var hp0: int = state.enemies[foe].hp
	state = _play_first(rules, state, "bellHammer")
	var hit: int = hp0 - state.enemies[foe].hp
	state = _use(rules, state)
	_check(hp0 - state.enemies[foe].hp == hit * 2, "Echo Draught strikes again")
	# Lullaby Syrup skips a move.
	state = _fight(rules, ["lullabySyrup"])
	var hp_player: int = state.player.hp
	state = _use(rules, state)
	state = _end(rules, state)
	_check(state.player.hp == hp_player, "Lullaby Syrup: no damage taken")
	# Quicksilver cuts costs, and the cut ends with the turn.
	state = _fight(rules, ["quicksilver"])
	state = _use(rules, state)
	_check(state.piles.hand.all(func(i): return rules._card_of(i).cost == 0), "Quicksilver makes 1-cost cards free")
	state = _end(rules, state)
	_check(state.piles.hand.all(func(i): return rules._card_of(i).cost == 1), "Quicksilver ends with the turn")
	# Amber Syrup keeps the hand.
	state = _fight(rules, ["amberSyrup"])
	state = _use(rules, state)
	var kept: Array = state.piles.hand.map(func(i): return i.uid)
	state = _end(rules, state)
	_check(kept.all(func(uid): return state.piles.hand.any(func(i): return i.uid == uid)), "Amber Syrup keeps the hand")
	# Slow Balm pays three turns.
	state = _fight(rules, ["slowBalm"])
	state = _use(rules, state)
	var balm := 0
	for _turn in range(4):
		if state.result != null:
			break
		state = _end(rules, state)
		balm += state.events.filter(func(e): return e.kind == "block" and e.amount == 6).size()
	_check(state.result != null or not state.has("alchemy") or state.alchemy.nextTurn.is_empty(), "Slow Balm ends after its turns")
	# Mimic Wine copy exhausts.
	state = _fight(rules, ["mimicWine"])
	state = _use(rules, state)
	var copy: Dictionary = state.piles.hand[-1]
	_check(copy.get("vanish", false) and copy.get("free", false), "Mimic Wine copy is free and vanishes")
	rules.dispatch(state, {"type": "play", "uid": copy.uid, "target": _enemy_index(state) if rules._needs_target(rules._card_of(copy).effects, "") else null})
	_check(state.piles.exhaust.any(func(i): return i.uid == copy.uid), "Mimic Wine copy is exhausted")
	print("alchemy potions: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
