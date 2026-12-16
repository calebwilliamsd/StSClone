extends SceneTree

# Checks the shared refit relics of version 138, group b: Ash Pollen, Numbing Balm, Drip Clock and Jeweler's Loupe,
# each in a real fight: it fires when it should, stays quiet when it should not, and keeps its per-turn limit.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Refit = preload("res://scripts/refit_relics.gd")

const DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]
const SWEEP_DECK := ["cathedralSweep", "cathedralSweep", "cathedralSweep", "cathedralSweep", "cathedralSweep",
	"tollTwice", "tollTwice", "tollTwice", "tollTwice", "tollTwice"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, deck := DECK, enemy_hp := 300) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
		enemy.block = 0
		enemy.status.strength = 0
		enemy.status.weak = 0
	state.player.hp = 999
	state.player.maxHp = 999
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _play_first(rules: Rules, state: Dictionary, card_id: String) -> bool:
	for instance in state.piles.hand:
		if instance.card == card_id:
			var aim: Variant = null
			if rules._needs_target(rules._card_of(instance).effects, ""):
				aim = _living(state)
			return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok
	return false

func _end(rules: Rules, state: Dictionary) -> void:
	rules.dispatch(state, {"type": "end"})

func _relic_events(state: Dictionary, id: String, first := 0) -> int:
	return state.events.slice(first).filter(func(event): return event.kind == "relic" and event.id == id).size()

# Each player hit on an enemy since `first`, as the damage it dealt before Block.
func _player_hits(state: Dictionary, first: int) -> Array:
	return state.events.slice(first).filter(func(event):
		return event.kind == "damage" and event.source == state.player.name and int(event.target) >= 0 \
			and not event.has("status")).map(func(event): return int(event.amount) + int(event.absorbed))

func _reset_foes(state: Dictionary) -> void:
	for enemy in state.enemies:
		enemy.block = 0

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	for id in ["ashPollen", "numbingBalm", "dripClock", "jewelersLoupe"]:
		_check(relics.has(id) and relics[id].get("introduced_in", 0) == Refit.REFIT_VERSION, "%s is a refit relic" % id)
		_check(not relics[id].has("character"), "%s is shared" % id)

	_ash_pollen(rules)
	_numbing_balm(rules)
	_drip_clock(rules)
	_jewelers_loupe(rules)

	print("test_refit_shared_b: %d passed, %d failed" % [passes, failures])
	quit(failures)

func _ash_pollen(rules: Rules) -> void:
	# Nothing exhausted: Ash Pollen stays quiet.
	var state := _fight(rules, ["ashPollen"])
	var first: int = state.events.size()
	_end(rules, state)
	_check(_relic_events(state, "ashPollen", first) == 0, "Ash Pollen stays quiet with an empty exhaust pile")
	_check(_player_hits(state, first).is_empty(), "Ash Pollen deals nothing with an empty exhaust pile")

	# Two exhausted cards: 2 damage to every enemy.
	state = _fight(rules, ["ashPollen"])
	for _copy in range(2):
		state.piles.exhaust.append(state.piles.draw.pop_back())
	first = state.events.size()
	_end(rules, state)
	var hits := _player_hits(state, first)
	_check(_relic_events(state, "ashPollen", first) == 1, "Ash Pollen flashes once at the end of the turn")
	_check(hits.size() == state.enemies.size() and hits.all(func(amount): return amount == 2),
		"Ash Pollen hits every enemy for 2 with 2 exhausted cards (got %s)" % str(hits))

	# Six exhausted cards: capped at 4.
	state = _fight(rules, ["ashPollen"])
	for _copy in range(6):
		state.piles.exhaust.append(state.piles.draw.pop_back())
	first = state.events.size()
	_end(rules, state)
	hits = _player_hits(state, first)
	_check(hits.size() == state.enemies.size() and hits.all(func(amount): return amount == 4),
		"Ash Pollen stops at 4 damage with 6 exhausted cards (got %s)" % str(hits))

	# It fires again on every turn's end.
	_reset_foes(state)
	first = state.events.size()
	_end(rules, state)
	_check(_relic_events(state, "ashPollen", first) == 1, "Ash Pollen fires again the next turn")

	# Without the relic nothing happens.
	state = _fight(rules, [])
	for _copy in range(6):
		state.piles.exhaust.append(state.piles.draw.pop_back())
	first = state.events.size()
	_end(rules, state)
	_check(_player_hits(state, first).is_empty(), "no end-of-turn damage without Ash Pollen")

func _numbing_balm(rules: Rules) -> void:
	var state := _fight(rules, ["numbingBalm"])
	var foe: Dictionary = state.enemies[0]
	var hp_before: int = state.player.hp
	rules._strike(state, foe, [-1], 10)
	_check(hp_before - state.player.hp == 7, "Numbing Balm cuts the first 10 hit to 7")
	_check(_relic_events(state, "numbingBalm") == 1, "Numbing Balm flashes on the hit it cuts")
	hp_before = state.player.hp
	rules._strike(state, foe, [-1], 10)
	_check(hp_before - state.player.hp == 10, "Numbing Balm leaves the second hit of the turn alone")
	_check(_relic_events(state, "numbingBalm") == 1, "Numbing Balm flashes only once a turn")

	# A new turn brings a new cut; a multi-hit attack is cut on its first hit only.
	state.turn += 1
	hp_before = state.player.hp
	rules._strike(state, foe, [-1], 5, 3)
	_check(hp_before - state.player.hp == 2 + 5 + 5, "Numbing Balm cuts only the first hit of a 5x3 attack")

	# It cuts 3 from the damage dealt, after Vulnerable, and Block takes what is left.
	state.turn += 1
	state.player.status.vulnerable = 1
	state.player.block = 5
	hp_before = state.player.hp
	rules._strike(state, foe, [-1], 10)
	_check(state.player.block == 0 and hp_before - state.player.hp == 15 - 3 - 5,
		"Numbing Balm cuts a Vulnerable 15 hit to 12, Block taking 5")
	state.player.status.vulnerable = 0

	# A hit smaller than the cut deals nothing.
	state.turn += 1
	hp_before = state.player.hp
	rules._strike(state, foe, [-1], 2)
	_check(state.player.hp == hp_before, "Numbing Balm turns a 2 hit into nothing")

	# Without the relic the hit lands in full.
	state = _fight(rules, [])
	hp_before = state.player.hp
	rules._strike(state, state.enemies[0], [-1], 10)
	_check(hp_before - state.player.hp == 10, "a 10 hit lands in full without Numbing Balm")

	# In the real enemy phase, it cuts one hit per round.
	state = _fight(rules, ["numbingBalm"])
	var first: int = state.events.size()
	_end(rules, state)
	var hits: Array = state.events.slice(first).filter(func(event):
		return event.kind == "damage" and int(event.target) == -1 and event.source != "" and not event.has("status"))
	_check(_relic_events(state, "numbingBalm", first) == mini(1, hits.size()),
		"Numbing Balm fires once during the enemy turn when any enemy attacks (hits %d)" % hits.size())
	first = state.events.size()
	_end(rules, state)
	hits = state.events.slice(first).filter(func(event):
		return event.kind == "damage" and int(event.target) == -1 and event.source != "" and not event.has("status"))
	_check(_relic_events(state, "numbingBalm", first) == mini(1, hits.size()), "Numbing Balm fires again the next round")

func _drip_clock(rules: Rules) -> void:
	var state := _fight(rules, ["dripClock"])
	_check(_relic_events(state, "dripClock") == 1, "Drip Clock flashes on turn 1")
	var gained := _clock_block(state, 0)
	_check(gained == 1, "Drip Clock gives 1 Block on turn 1 (got %d)" % gained)
	var amounts := [1]
	for _turn in range(7):
		var first: int = state.events.size()
		_end(rules, state)
		if state.result != null:
			break
		_check(_relic_events(state, "dripClock", first) == 1, "Drip Clock flashes once on turn %d" % state.turn)
		amounts.append(_clock_block(state, first))
	_check(amounts == [1, 2, 3, 4, 5, 6, 6, 6], "Drip Clock gives the turn number, up to 6 (got %s)" % str(amounts))

	state = _fight(rules, [])
	_check(int(state.player.block) == 0, "no turn-start Block without Drip Clock")

# The Block that follows Drip Clock's flash since `first`.
func _clock_block(state: Dictionary, first: int) -> int:
	var events: Array = state.events.slice(first)
	for index in range(events.size() - 1):
		if events[index].kind == "relic" and events[index].id == "dripClock" and events[index + 1].kind == "block":
			return int(events[index + 1].amount)
	return -1

func _jewelers_loupe(rules: Rules) -> void:
	var state := _fight(rules, ["jewelersLoupe"])
	state.energy = 10
	_check(_play_first(rules, state, "closeShutters"), "a Skill plays first")
	_check(_relic_events(state, "jewelersLoupe") == 0, "Jeweler's Loupe ignores a Skill")
	var first: int = state.events.size()
	_check(_play_first(rules, state, "bellHammer"), "the first Attack plays")
	var hits := _player_hits(state, first)
	_check(hits == [11], "Jeweler's Loupe turns the first Bell Hammer's 7 into 11 (got %s)" % str(hits))
	_check(_relic_events(state, "jewelersLoupe", first) == 1, "Jeweler's Loupe flashes on the first Attack")
	_reset_foes(state)
	first = state.events.size()
	_check(_play_first(rules, state, "bellHammer"), "a second Bell Hammer plays")
	hits = _player_hits(state, first)
	_check(hits == [7], "the second Attack of the turn deals its usual 7 (got %s)" % str(hits))
	_check(_relic_events(state, "jewelersLoupe", first) == 0, "Jeweler's Loupe works once a turn")
	_end(rules, state)
	_reset_foes(state)
	state.energy = 10
	first = state.events.size()
	_check(_play_first(rules, state, "bellHammer"), "a Bell Hammer plays the next turn")
	hits = _player_hits(state, first)
	_check(hits == [11], "Jeweler's Loupe works again the next turn (got %s)" % str(hits))

	# A multi-hit Attack gains the 4 on its first hit only; an area Attack on every enemy of its first hit.
	state = _fight(rules, ["jewelersLoupe"], SWEEP_DECK)
	state.energy = 10
	var sweep := -1
	var toll := -1
	_check(state.enemies.filter(func(enemy): return enemy.hp > 0).size() >= 2, "the sweep test has two enemies")
	for instance in state.piles.hand + state.piles.draw + state.piles.discard:
		if instance.card == "cathedralSweep" and sweep < 0:
			sweep = instance.uid
		if instance.card == "tollTwice" and toll < 0:
			toll = instance.uid
	_force_into_hand(state, sweep)
	first = state.events.size()
	rules.dispatch(state, {"type": "play", "uid": sweep, "target": null})
	hits = _player_hits(state, first)
	_check(hits.size() == state.enemies.size() and hits.all(func(amount): return amount == 9),
		"Cathedral Sweep hits every enemy for 9 with Jeweler's Loupe (got %s)" % str(hits))
	state = _fight(rules, ["jewelersLoupe"], SWEEP_DECK)
	state.energy = 10
	_force_into_hand(state, toll)
	first = state.events.size()
	rules.dispatch(state, {"type": "play", "uid": toll, "target": _living(state)})
	hits = _player_hits(state, first)
	_check(hits == [8, 4], "Toll Twice hits for 8 then 4 with Jeweler's Loupe (got %s)" % str(hits))

	# Without the relic, Bell Hammer deals 7.
	state = _fight(rules, [])
	first = state.events.size()
	_play_first(rules, state, "bellHammer")
	hits = _player_hits(state, first)
	_check(hits == [7], "Bell Hammer deals 7 without Jeweler's Loupe (got %s)" % str(hits))

# Moves the card with this uid into the hand from wherever it sits.
func _force_into_hand(state: Dictionary, uid: int) -> void:
	for pile in ["hand", "draw", "discard"]:
		for index in range(state.piles[pile].size()):
			if state.piles[pile][index].uid == uid:
				var instance: Dictionary = state.piles[pile].pop_at(index)
				state.piles.hand.append(instance)
				return
