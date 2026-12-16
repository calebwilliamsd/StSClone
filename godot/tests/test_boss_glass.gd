extends SceneTree

# Checks the Glasswright's boss relics (version 141): Runaway Kiln, Gaffer's Bench, Cinder Edge and
# Chancel Glass. Each must change how the Crucible plays, grow its run-long counter from play, and hit
# harder when the fight starts with a larger counter. The act run must offer them to the Glasswright.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Glass = preload("res://scripts/boss/boss_glass.gd")

const IDS := ["runawayKiln", "gaffersBench", "cinderEdge", "chancelGlass"]
const BLOWPIPES := ["blowpipe", "blowpipe", "blowpipe", "blowpipe", "blowpipe",
	"blowpipe", "blowpipe", "blowpipe", "blowpipe", "blowpipe"]
const GLAZES := ["glaze", "glaze", "glaze", "glaze", "glaze", "glaze", "glaze", "glaze", "glaze", "glaze"]

var passes := 0
var failures := 0

func _check(name: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + name)
		print("FAIL: " + name)

func _fight(rules: Rules, relics: Array, growth := {}, deck := BLOWPIPES) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": relics,
		"potions": [], "hp": 60, "maxHp": 66, "character": Characters.GLASSWRIGHT, "bossGrowth": growth})
	_calm(state)
	return state

# Tough, bare enemies so every number can be read straight off their HP.
func _calm(state: Dictionary) -> void:
	for enemy in state.enemies:
		if enemy.hp > 0:
			enemy.hp = 300
			enemy.maxHp = 300
			enemy.block = 0
			for key in enemy.status:
				enemy.status[key] = 0

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _give(rules: Rules, state: Dictionary, card_id: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card_id)
	state.piles.hand.append(instance)
	return instance

func _play(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	state.energy = 9
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _give_and_play(rules: Rules, state: Dictionary, card_id: String) -> bool:
	return _play(rules, state, _give(rules, state, card_id))

# Ends the turn behind a wall of Block, so the enemies' turn cannot decide anything.
func _end_turn(rules: Rules, state: Dictionary) -> bool:
	state.player.block = 999
	var ok: bool = rules.dispatch(state, {"type": "end"}).ok
	_calm(state)
	return ok

func _losses(state: Dictionary) -> Array:
	return state.enemies.map(func(enemy): return 300 - int(enemy.hp))

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _initialize() -> void:
	var rules := Rules.new()
	_check("content validates: " + str(rules.validation_error), rules.validation_error.is_empty())
	_content_checks()
	_kiln_checks(rules)
	_bench_checks(rules)
	_edge_checks(rules)
	_chancel_checks(rules)
	_full_fight_checks(rules)
	_run_checks(rules)
	print("test_boss_glass: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _content_checks() -> void:
	var relics := Content.relics()
	var rules_seen := []
	for id in IDS:
		var relic: Dictionary = relics.get(id, {})
		var boss_relic: bool = relic.get("boss", false) and relic.get("character") == Characters.GLASSWRIGHT \
			and relic.get("trigger") == "rule" and relic.get("effects") == []
		_check(id + " is a Glasswright boss relic", boss_relic)
		_check(id + " has a rule in this group and in the boss list", relic.get("rule", "") in Glass.RULES
			and relic.get("rule", "") in BossRelics.RULES and str(relic.get("rule", "")).begins_with("boss_"))
		var sentences: int = str(relic.get("description", "")).split(". ", false).size()
		_check(id + " has a short description", not str(relic.get("description", "")).is_empty() and sentences <= 2)
		rules_seen.append(relic.get("rule", ""))
	var unique := {}
	for rule in BossRelics.RULES:
		unique[rule] = unique.get(rule, 0) + 1
	_check("boss rule names are unique across the game", unique.values().all(func(count): return count == 1))
	_check("every relic in the group is listed", Glass.RULES.size() == IDS.size() and Glass.relics().size() == IDS.size())
	_check("no boss relic in this group changes max HP", IDS.all(func(id): return not str(relics[id].description).contains("Max HP")))

# --- Runaway Kiln ---------------------------------------------------------------------------------

func _kiln_checks(rules: Rules) -> void:
	var plain := _fight(rules, [], {}, GLAZES)
	var plain_heat: int = plain.player.heat
	_give_and_play(rules, plain, "glaze")
	var kiln := _fight(rules, ["runawayKiln"], {}, GLAZES)
	var kiln_heat: int = kiln.player.heat
	_give_and_play(rules, kiln, "glaze")
	_check("without the Kiln a Glaze adds only its own Heat", plain.player.heat == plain_heat + 1)
	_check("Runaway Kiln: every card played adds 1 more Heat", kiln.player.heat == kiln_heat + 2)

	# A card that pushes Heat to 10 as it is played vents at once, and the blast follows.
	kiln = _fight(rules, ["runawayKiln"], {}, GLAZES)
	kiln.player.heat = 9
	_give_and_play(rules, kiln, "glaze")
	_check("the Kiln's Heat vents the Crucible", int(kiln.crucible.vents) == 1)
	_check("each vent grows Runaway Kiln", _growth(kiln, "runawayKiln") == 1)
	_check("the first vent blasts every enemy for 1 more", _losses(kiln).all(func(loss): return loss == Rules.CRUCIBLE_VENT_DAMAGE + 1))

	# A vent in the middle of a card's effects: the blast joins the queue and still lands.
	var grown := _fight(rules, ["runawayKiln"], {"runawayKiln": 20}, GLAZES)
	grown.player.heat = 8
	_check("a vent mid-card resolves", _give_and_play(rules, grown, "bellows"))
	_check("a grown Kiln counts on from its run total", _growth(grown, "runawayKiln") == 21)
	_check("a grown Kiln blasts for every vent this run", _losses(grown).all(func(loss): return loss == Rules.CRUCIBLE_VENT_DAMAGE + 21))
	_check("the queue is empty after the blast", grown.actionQueue.is_empty() and not grown.resolving)

	# Several vents in one fight keep climbing.
	var climbing := _fight(rules, ["runawayKiln"], {}, GLAZES)
	for _round in range(3):
		climbing.player.heat = 9
		_give_and_play(rules, climbing, "glaze")
	_check("three vents in a fight climb the counter to 3", _growth(climbing, "runawayKiln") == 3)
	var climbed := func(loss): return loss == 3 * Rules.CRUCIBLE_VENT_DAMAGE + 1 + 2 + 3
	_check("the blasts climb with them: 1, 2, then 3", _losses(climbing).all(climbed))
	_check("the vents still scald the Glasswright", climbing.player.hp < 60)

# --- Gaffer's Bench -------------------------------------------------------------------------------

func _hand_pair(state: Dictionary, card_id: String) -> Array:
	var pair := []
	for instance in state.piles.hand:
		if instance.card == card_id and not instance.has("fused") and pair.size() < 2:
			pair.append(instance)
	return pair

func _fuse(rules: Rules, state: Dictionary, card_id: String) -> Dictionary:
	var pair := _hand_pair(state, card_id)
	if pair.size() < 2:
		pair = [_give(rules, state, card_id), _give(rules, state, card_id)]
	return rules.dispatch(state, {"type": "fuse", "uids": [pair[0].uid, pair[1].uid]})

func _fused_in_hand(state: Dictionary) -> Dictionary:
	for instance in state.piles.hand:
		if instance.has("fused"):
			return instance
	return {}

func _bench_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	var plain_energy: int = plain.energy
	_fuse(rules, plain, "blowpipe")
	_check("without the Bench a Fuse costs Energy", plain.energy == plain_energy - Rules.FUSE_COST)
	_end_turn(rules, plain)
	_check("without the Bench there is no second Fuse", int(plain.crucible.fuses) == 0)

	var bench := _fight(rules, ["gaffersBench"])
	var energy: int = bench.energy
	_check("Gaffer's Bench: the first Fuse each turn is free", _fuse(rules, bench, "blowpipe").ok and bench.energy == energy)
	_check("the turn's Fuse is spent", int(bench.crucible.fuses) == 0)
	_end_turn(rules, bench)
	_check("each Fuse grows Gaffer's Bench", _growth(bench, "gaffersBench") == 1)
	_check("the Bench gives a Fuse again next turn, free", int(bench.crucible.fuses) == 1 and rules.fuse_cost(bench.crucible) == 0)
	energy = bench.energy
	_check("a second turn's Fuse goes through for free", _fuse(rules, bench, "blowpipe").ok and bench.energy == energy)
	_give_and_play(rules, bench, "blowpipe")
	_check("the counter climbs to 2", _growth(bench, "gaffersBench") == 2)

	# Fused cards hit harder and give Block by the counter: 1 each per 2 Fuses this run.
	var small := _fight(rules, ["gaffersBench"])
	_fuse(rules, small, "blowpipe")
	var small_block: int = small.player.block
	_play(rules, small, _fused_in_hand(small))
	var big := _fight(rules, ["gaffersBench"], {"gaffersBench": 19})
	_fuse(rules, big, "blowpipe")
	var big_block: int = big.player.block
	_play(rules, big, _fused_in_hand(big))
	_check("a grown Bench counts on from its run total", _growth(big, "gaffersBench") == 20)
	var target := _living(small)
	_check("a fused pair of Blowpipes hits twice with red tint at a fresh Bench", _losses(small)[target] == 2 * (6 + Rules.TINT_DAMAGE))
	_check("at 20 Fuses each fused hit deals 10 more", _losses(big)[target] == _losses(small)[target] + 2 * 10)
	_check("at 20 Fuses the fused card gives 10 Block", big.player.block - big_block == 10 and small.player.block == small_block)
	_give_and_play(rules, big, "blowpipe")
	_check("an ordinary card gets no fused bonus", _losses(big)[target] == _losses(small)[target] + 2 * 10 + 6 + Rules.TINT_DAMAGE)

# --- Cinder Edge ----------------------------------------------------------------------------------

func _edge_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	plain.player.heat = 6
	_give_and_play(rules, plain, "blowpipe")
	var edge := _fight(rules, ["cinderEdge"])
	edge.player.heat = 6
	_give_and_play(rules, edge, "blowpipe")
	var target := _living(edge)
	_check("without Cinder Edge Heat adds nothing to a hit", _losses(plain)[target] == 6)
	_check("Cinder Edge: each hit adds your Heat", _losses(edge)[target] == 6 + 6)

	edge.player.heat = 4
	_end_turn(rules, edge)
	_check("a turn ending under 5 Heat does not grow the Edge", _growth(edge, "cinderEdge") == 0)
	edge.player.heat = 7
	_end_turn(rules, edge)
	_check("a turn ending with 5 or more Heat grows the Edge", _growth(edge, "cinderEdge") == 1)

	var grown := _fight(rules, ["cinderEdge"], {"cinderEdge": 20})
	grown.player.heat = 6
	_give_and_play(rules, grown, "blowpipe")
	_check("at 20 hot turns the Edge adds triple the Heat", _losses(grown)[target] == 6 + 6 * 3)
	var area := _fight(rules, ["cinderEdge"])
	area.player.heat = 5
	_give_and_play(rules, area, "kilnSpark")
	_check("the Edge lands on every enemy an area attack hits", _losses(area).all(func(loss): return loss == 10 + 5))

# --- Chancel Glass --------------------------------------------------------------------------------

func _chancel_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	_check("without Chancel Glass the furnace starts untinted", plain.crucible.seen.is_empty())
	var chancel := _fight(rules, ["chancelGlass"])
	_check("Chancel Glass: the first turn tints the furnace red", chancel.crucible.seen == ["red"])
	_give_and_play(rules, chancel, "blowpipe")
	var target := _living(chancel)
	_check("the red tint adds to attacks from turn one", _losses(chancel)[target] == 6 + Rules.TINT_DAMAGE)
	_end_turn(rules, chancel)
	_check("the second turn adds blue", chancel.crucible.seen == ["red", "blue"] and _growth(chancel, "chancelGlass") == 0)
	_end_turn(rules, chancel)
	_check("the third turn adds gold and grows the counter", chancel.crucible.seen == ["red", "blue", "gold"]
		and _growth(chancel, "chancelGlass") == 1)
	_end_turn(rules, chancel)
	_check("each later turn with all three tints grows it again", _growth(chancel, "chancelGlass") == 2)

	var deep := _fight(rules, ["chancelGlass"], {"chancelGlass": 10})
	_check("10 full-furnace turns deepen the furnace twice", int(deep.crucible.deep) == 2)
	_give_and_play(rules, deep, "blowpipe")
	_check("a deepened red tint triples its bonus", _losses(deep)[target] == 6 + 3 * Rules.TINT_DAMAGE)
	var deepening := _fight(rules, ["chancelGlass"], {"chancelGlass": 14})
	_end_turn(rules, deepening)
	_check("depth holds until the counter reaches the next step", int(deepening.crucible.deep) == 2)
	_end_turn(rules, deepening)
	_check("the counter's next step deepens the furnace mid-fight", _growth(deepening, "chancelGlass") == 15
		and int(deepening.crucible.deep) == 3)
	_check("a deep gold tint draws more each turn", _end_turn(rules, deepening)
		and deepening.piles.hand.size() >= mini(Rules.HAND_LIMIT, 5 + 4))

# --- Whole fights -------------------------------------------------------------------------------

# Plays real fights with all four relics grown large: fuse when free, play what can be paid for, end the turn.
func _full_fight_checks(rules: Rules) -> void:
	for trial in [[3, 0], [11, 0], [29, 0], [3, 30], [29, 30]]:
		var seed: int = trial[0]
		var growth := {}
		for id in IDS:
			growth[id] = trial[1]
		var state: Dictionary = rules.start({"seed": seed, "encounter": "rookery", "deck": Content.starting_deck(Characters.GLASSWRIGHT,
			true, true, Run.VERSION), "relics": IDS.duplicate(), "potions": [], "hp": 60, "maxHp": 60,
			"character": Characters.GLASSWRIGHT, "bossGrowth": growth})
		var replay: Array = []
		for _turn in range(30):
			if state.result != null:
				break
			var pair: Array = state.piles.hand.filter(func(instance): return rules.can_fuse(rules._card_of(instance)))
			if pair.size() >= 2 and rules.fuse_cost(state.crucible) == 0 and int(state.crucible.fuses) > 0:
				var command := {"type": "fuse", "uids": [pair[0].uid, pair[1].uid]}
				if rules.dispatch(state, command).ok:
					replay.append(command)
			var played := true
			while played and state.result == null:
				played = false
				for instance in state.piles.hand:
					var card: Dictionary = rules._card_of(instance)
					if card.type == "power" or card.get("unplayable", false) or int(card.cost) > int(state.energy):
						continue
					var command := {"type": "play", "uid": instance.uid, "target": _living(state) if rules._needs_target(card.effects, "") else null}
					if rules.dispatch(state, command).ok:
						replay.append(command)
						played = true
						break
			if state.result == null:
				replay.append({"type": "end"})
				rules.dispatch(state, {"type": "end"})
		_check("seed %d: a fight with every Glasswright boss relic finishes" % seed, state.result == "victory")
		_check("seed %d: the relics grew during the fight" % seed, IDS.all(func(id): return _growth(state, id) >= trial[1])
			and _growth(state, "gaffersBench") > trial[1])
		_check("seed %d: the action queue is left empty" % seed, state.actionQueue.is_empty() and not state.resolving)
		var again: Dictionary = rules.start({"seed": seed, "encounter": "rookery", "deck": Content.starting_deck(Characters.GLASSWRIGHT,
			true, true, Run.VERSION), "relics": IDS.duplicate(), "potions": [], "hp": 60, "maxHp": 60,
			"character": Characters.GLASSWRIGHT, "bossGrowth": growth})
		for command in replay:
			rules.dispatch(again, command)
		_check("seed %d: the fight replays to the same end" % seed, again.player.hp == state.player.hp
			and again.bossGrowth == state.bossGrowth and again.result == state.result)

# --- The act run ----------------------------------------------------------------------------------

func _path_to_kind(run: RefCounted, kind: String) -> Array:
	var index := {}
	for floor in run.state.map:
		for room in floor:
			index[room.id] = room
	var paths := []
	for room in run.state.map[0]:
		paths.append([room.id])
	while not paths.is_empty():
		var path: Array = paths.pop_front()
		var room: Dictionary = index[path[-1]]
		if room.kind == kind:
			return path
		for next_id in room.next:
			var next_path: Array = path.duplicate()
			next_path.append(next_id)
			paths.append(next_path)
	return []

func _finish_fast(run: RefCounted) -> bool:
	match run.state.phase:
		"combat":
			var options: Dictionary = run.combat_options()
			var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
				"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true)}
			if options.has("character"):
				receipt["character"] = options.character
			if not run.finish_combat(receipt).ok:
				return false
			if run.state.phase == "reward":
				return run.choose_reward("skip").ok
			return true
		"rest":
			if run.state.offers.heal > 0:
				return run.choose_rest("heal").ok
			if run.state.offers.upgradable.is_empty():
				return run.choose_rest("leave").ok
			return run.choose_rest("upgrade", run.state.offers.upgradable[0]).ok
		"event":
			return run.choose_event("leave").ok
		"shop":
			return run.shop_action("leave").ok
		"treasure":
			return run.claim_treasure().ok
	return false

func _reach_boss_reward(run: RefCounted) -> bool:
	for room_id in _path_to_kind(run, "boss"):
		if not run.enter(room_id).ok:
			return false
		if run.state.roomKind == "boss":
			return _finish_fast(run) and run.state.phase == "boss_reward"
		if not _finish_fast(run):
			return false
		if run.state.phase != "route" and not run.continue_route().ok:
			return false
	return false

func _run_checks(rules: Rules) -> void:
	var relics := Content.relics()
	var run := Run.new(42, [], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	_check("a Glasswright run reaches its first boss reward", _reach_boss_reward(run))
	var offered: Array = run.state.offers.get("boss", [])
	var own: Array = offered.filter(func(id): return relics[id].get("character", "") == Characters.GLASSWRIGHT)
	_check("the boss reward offers two Glasswright boss relics", own.size() == BossRelics.OWN_OFFERS
		and own.all(func(id): return id in IDS))
	var fits := func(id): return not relics[id].has("character") or relics[id].character == Characters.GLASSWRIGHT
	_check("the boss reward offers nothing for another hero", offered.all(fits))
	var picked: String = offered[0] if not offered.is_empty() else ""
	_check("picking a boss relic keeps it", run.choose_boss_reward("boss0").ok and run.state.relics.has(picked))

	# The run carries the counter into each fight and keeps what the fight added.
	_check("the passage's usual reward follows the boss relic", run.choose_boss_reward("cache").ok and run.advance_act().ok)
	run.state["bossGrowth"] = {picked: 7}
	var entered := false
	for room_id in run.legal_rooms():
		if not entered and run._rooms[room_id].kind == "fight":
			entered = run.enter(room_id).ok and run.state.phase == "combat"
	_check("the second act opens on a fight", entered)
	var options: Dictionary = run.combat_options()
	_check("the run passes its growth into fights", options.get("bossGrowth", {}).get(picked, -1) == 7)
	var fight: Dictionary = rules.start(options)
	_check("the run's own fight starts with the relic and its growth", fight.get("bossRelics", false)
		and int(fight.get("bossGrowth", {}).get(picked, 0)) == 7 and fight.rules.values().has(picked))
	var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
		"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true),
		"character": Characters.GLASSWRIGHT, "bossGrowth": {picked: 9}}
	_check("the run keeps the growth a fight brings back", run.finish_combat(receipt).ok and run.state.bossGrowth[picked] == 9)

	var bell := Run.new(42, [], 3, 0, Run.VERSION, Characters.BELLKEEPER)
	_check("a Bellkeeper run reaches its first boss reward", _reach_boss_reward(bell))
	var foreign := func(id): return not id in IDS
	_check("the Bellkeeper is never offered a Glasswright boss relic", bell.state.offers.get("boss", []).all(foreign))
