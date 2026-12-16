extends SceneTree

# Checks the Starreader's boss relics (version 141) in real fights: Sleepless Firmament, Penumbra Wheel,
# Wanderer's Armillary and Perpetual Gyre. Each changes a rule of the Orrery, grows a run-long counter
# from play, and is stronger when the fight starts with more growth. Also checks the boss passage offers
# them only to the Starreader and that growth carries out of a fight into the run.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const OrreryCards = preload("res://scripts/orrery_cards.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Star = preload("res://scripts/boss/boss_star.gd")
const Run = preload("res://scripts/act_run.gd")

const IDS := ["sleeplessFirmament", "penumbraWheel", "wanderersArmillary", "perpetualGyre"]

var failures := 0
var passes := 0

func _check(name: String, ok: bool) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + name)
		print("FAIL: " + name)

func _fight(rules: Rules, relics: Array, growth := {}) -> Dictionary:
	var options := {"seed": 7, "encounter": "rookery", "deck": OrreryCards.starting_deck(),
		"relics": relics, "potions": [], "hp": 60, "maxHp": 61, "character": Characters.STARREADER}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	var state: Dictionary = rules.start(options)
	for enemy in state.enemies:
		enemy.hp = 300
		enemy.maxHp = 300
		enemy.block = 0
	return state

# Sets the Constellations to these, by name, in this order.
func _stars(state: Dictionary, names: Array) -> void:
	state.orrery.stars = []
	for name in names:
		for star in Rules.ORRERY_STARS:
			if star.name == name:
				var copy: Dictionary = star.duplicate(true)
				copy["progress"] = 0
				copy["done"] = false
				state.orrery.stars.append(copy)

# Sets the Orrery to show these cards, top first, over plain Veils.
func _show(rules: Rules, state: Dictionary, ids: Array, below := 4) -> Array:
	state.piles.draw.clear()
	for _index in range(below):
		state.piles.draw.append(rules._add_card(state, "orrVeil"))
	var shown := []
	for id in ids:
		shown.append(rules._add_card(state, id))
	for index in range(shown.size() - 1, -1, -1):
		state.piles.draw.append(shown[index])
	return shown

func _hand_play(rules: Rules, state: Dictionary, card_id: String, target: Variant = 0) -> bool:
	var instance: Dictionary = rules._add_card(state, card_id)
	state.piles.hand.append(instance)
	state.energy = 9
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _enemy_hp(state: Dictionary) -> int:
	var total := 0
	for enemy in state.enemies:
		total += int(enemy.hp)
	return total

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _relic_flashes(state: Dictionary, id: String, from: int) -> int:
	return state.events.slice(from).filter(func(event): return event.kind == "relic" and event.get("id") == id).size()

# Ends the turn with the enemies unable to hurt: they lose their moves' sting for the check.
func _end_turn(rules: Rules, state: Dictionary) -> bool:
	state.player.hp = 60
	return rules.dispatch(state, {"type": "end"}).ok and state.result == null

func _initialize() -> void:
	var rules := Rules.new()
	_check("content validates: " + str(rules.validation_error), rules.validation_error.is_empty())
	_setup_checks(rules)
	_firmament_checks(rules)
	_penumbra_checks(rules)
	_armillary_checks(rules)
	_gyre_checks(rules)
	_run_checks()
	print("test_boss_star: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _setup_checks(rules: Rules) -> void:
	var relics := Content.relics()
	var rule_names := []
	for id in IDS:
		var relic: Dictionary = relics.get(id, {})
		_check(id + " is a Starreader boss relic", relic.get("boss", false) and relic.get("character") == Characters.STARREADER
			and relic.get("trigger") == "rule" and relic.get("effects") == [])
		_check(id + " has a short description that says how it grows",
			str(relic.get("description", "")).contains("this run") and str(relic.description).split(". ").size() <= 2)
		_check(id + "'s rule is listed", relic.get("rule") in Star.RULES and relic.rule in BossRelics.RULES and relic.rule.begins_with("boss_"))
		rule_names.append(relic.get("rule"))
	_check("each rule is used once", Star.RULES.size() == 4 and rule_names.size() == 4
		and rule_names.all(func(rule): return BossRelics.RULES.count(rule) == 1))
	var state := _fight(rules, IDS)
	for id in IDS:
		_check(id + " is wired as a rule in the fight", rules._rule_relic(state, relics[id].rule) == id)
	_check("a fight with boss relics carries growth", state.get("bossRelics", false) and state.has("bossGrowth"))

# --- Sleepless Firmament -------------------------------------------------------------------------

func _firmament_checks(rules: Rules) -> void:
	const ID := "sleeplessFirmament"
	# Progress is kept from one turn to the next; without the relic it fades.
	for held in [true, false]:
		var state := _fight(rules, [ID] if held else [])
		_stars(state, ["The Archer", "The Tortoise", "The Lantern"])
		_hand_play(rules, state, "orrStarshot")
		_hand_play(rules, state, "orrStarshot")
		_check("two attacks trace two steps of the Archer", state.orrery.stars[0].progress == 2)
		_end_turn(rules, state)
		if held:
			_check("Sleepless Firmament keeps the Archer's progress into the next turn: %d" % state.orrery.stars[0].progress,
				state.orrery.stars[0].progress == 2 and state.orrery.stars[1].progress == 0)
			var before := _enemy_hp(state)
			var mark: int = state.events.size()
			_hand_play(rules, state, "orrVeil")
			_check("a Skill next turn finishes the Archer", state.orrery.stars[0].done and state.player.status.strength == 2)
			_check("the finish is not answered until the next look", _growth(state, ID) == 0)
			_hand_play(rules, state, "orrVeil")
			_check("the next card answers the finish: growth 1", _growth(state, ID) == 1 and _relic_flashes(state, ID, mark) == 1)
			_check("the finish strikes every enemy for 4: %d" % (before - _enemy_hp(state)), before - _enemy_hp(state) == 4 * state.enemies.size())
		else:
			_check("without the relic the progress fades", state.orrery.stars[0].progress == 0)

	# More growth makes each finish strike harder, and a turn's end answers a finish too.
	var grown := _fight(rules, [ID], {ID: 30})
	_stars(grown, ["The Archer", "The Tortoise", "The Lantern"])
	_hand_play(rules, grown, "orrStarshot")
	_hand_play(rules, grown, "orrStarshot")
	var before := _enemy_hp(grown)
	_hand_play(rules, grown, "orrVeil")
	_check("Star at 31 growth blasts for 14", Star.firmament_blast(grown, ID) == 4 + 31 / 3)
	rules.dispatch(grown, {"type": "end"})
	_check("the turn's end answers the last finish: growth 31", _growth(grown, ID) == 31)
	_check("grown finish strikes each enemy for 14", before - _enemy_hp(grown) >= 14 * grown.enemies.size()
		and grown.events.any(func(event): return event.kind == "damage" and event.get("amount", 0) == 14))

	# With all three finished, the other three rise; turn-start boons stay banked.
	var sky := _fight(rules, [ID])
	_stars(sky, ["The Archer", "The Lantern", "The Crown"])
	for star in sky.orrery.stars:
		rules._orrery_finish(sky, star)
	var astrolabe: int = sky.orrery.astrolabe
	_hand_play(rules, sky, "orrVeil")
	var names: Array = sky.orrery.stars.map(func(star): return star.name)
	_check("a new sky rises: %s" % str(names), names.size() == 3 and not "The Archer" in names and not "The Lantern" in names
		and not "The Crown" in names and sky.orrery.stars.all(func(star): return not star.done))
	_check("the card that raised the sky already traces it", sky.orrery.stars.all(func(star): return star.progress == (1 if star.pattern[0] == "skill" else 0)))
	_check("three finishes grow it by 3", _growth(sky, ID) == 3)
	_check("the Crown's free reach stays", sky.orrery.astrolabe == astrolabe + 1)
	_check("the Archer's Strength stays", sky.player.status.strength == 2)
	_end_turn(rules, sky)
	_check("the Lantern's turn-start Block stays banked: %d Block" % sky.player.block, sky.player.block >= 6
		and sky.events.any(func(event): return event.kind == "block" and event.amount == 6))
	var fresh: Dictionary = sky.orrery.stars[0]
	for step in fresh.pattern:
		_hand_play(rules, sky, "orrStarshot" if step == "attack" else "orrVeil")
	_check("a risen Constellation finishes: " + fresh.name, fresh.done)

	# Without the relic, nothing rises.
	var plain := _fight(rules, [])
	_stars(plain, ["The Archer", "The Lantern", "The Crown"])
	for star in plain.orrery.stars:
		rules._orrery_finish(plain, star)
	_hand_play(rules, plain, "orrVeil")
	_check("without the relic the sky stays set", plain.orrery.stars.all(func(star): return star.done))

# --- Penumbra Wheel ------------------------------------------------------------------------------

func _penumbra_checks(rules: Rules) -> void:
	const ID := "penumbraWheel"
	for held in [true, false]:
		var state := _fight(rules, [ID] if held else [])
		_show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"])
		var before := _enemy_hp(state)
		var block: int = state.player.block
		var mark: int = state.events.size()
		_check("the Eclipse is accepted", rules.dispatch(state, {"type": "eclipse", "target": 0}).ok)
		var dealt := before - _enemy_hp(state)
		if held:
			_check("Eclipsed Starshots deal 6 + 2 each: %d" % dealt, dealt == 16)
			_check("the Eclipsed Veil gives 5 + 2 Block", state.player.block - block == 7)
			_check("the Eclipse grows the wheel", _growth(state, ID) == 1 and _relic_flashes(state, ID, mark) == 1)
		else:
			_check("a plain Eclipse deals 12", dealt == 12)
		_check("the Eclipse is spent this turn", state.orrery.eclipses == 0)
		var after_eclipse := _enemy_hp(state)
		_hand_play(rules, state, "orrStarshot")
		_check("a card from hand is not empowered", after_eclipse - _enemy_hp(state) == 6)
		_end_turn(rules, state)
		_check(("the wheel returns the Eclipse next turn" if held else "no Eclipse returns without the wheel"),
			state.orrery.eclipses == (1 if held else 0))
		if held:
			_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"])
			_check("a second Eclipse in the same fight is accepted", rules.dispatch(state, {"type": "eclipse"}).ok
				and _growth(state, ID) == 2)
	# Growth from earlier fights makes every Eclipsed card hit far harder.
	var grown := _fight(rules, [ID], {ID: 20})
	_show(rules, grown, ["orrStarshot", "orrStarshot", "orrVeil"])
	var before := _enemy_hp(grown)
	var block: int = grown.player.block
	rules.dispatch(grown, {"type": "eclipse", "target": 0})
	_check("at 21 growth the bonus is 12", Star.penumbra_bonus(grown, ID) == 12)
	_check("grown Eclipsed Starshots deal 18 each: %d" % (before - _enemy_hp(grown)), before - _enemy_hp(grown) == 36)
	_check("grown Eclipsed Veil gives 17 Block", grown.player.block - block == 17)
	# A plain Orrery play is no Eclipse.
	var reach := _fight(rules, [ID], {ID: 20})
	var shown := _show(rules, reach, ["orrStarshot", "orrVeil", "orrVeil"])
	reach.energy = 3
	before = _enemy_hp(reach)
	rules.dispatch(reach, {"type": "orrery", "uid": shown[0].uid, "target": 0})
	_check("a plain Orrery play gets no Eclipse bonus", before - _enemy_hp(reach) == 6 and _growth(reach, ID) == 20)

# --- Wanderer's Armillary ------------------------------------------------------------------------

func _armillary_checks(rules: Rules) -> void:
	const ID := "wanderersArmillary"
	var state := _fight(rules, [ID])
	var plain := _fight(rules, [])
	_check("the hand draws 2 fewer: %d against %d" % [state.piles.hand.size(), plain.piles.hand.size()],
		state.piles.hand.size() == plain.piles.hand.size() - 2)
	var shown := _show(rules, state, ["orrVeil", "orrVeil", "orrStarshot"])
	_check("every Orrery card is reachable and costs no extra", rules.view(state).orrery.cards.all(func(card): return card.reachable and card.extra == 0))
	state.energy = 3
	var before := _enemy_hp(state)
	_check("the third Orrery card can be played for its own cost", rules.dispatch(state, {"type": "orrery", "uid": shown[2].uid, "target": 0}).ok
		and state.energy == 2)
	_check("no bonus at 1 growth", before - _enemy_hp(state) == 6 and _growth(state, ID) == 1)
	rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid})
	_check("every Orrery card grows it", _growth(state, ID) == 2 and state.energy == 1)
	var plain_shown := _show(rules, plain, ["orrVeil", "orrVeil", "orrStarshot"])
	plain.energy = 3
	_check("without it only the top card can be played", not rules.dispatch(plain, {"type": "orrery", "uid": plain_shown[2].uid, "target": 0}).ok)
	_end_turn(rules, state)
	_check("the next turn draws 2 fewer too", state.piles.hand.size() == 3)

	var grown := _fight(rules, [ID], {ID: 49})
	shown = _show(rules, grown, ["orrStarshot", "orrVeil", "orrVeil"])
	grown.energy = 3
	before = _enemy_hp(grown)
	rules.dispatch(grown, {"type": "orrery", "uid": shown[0].uid, "target": 0})
	_check("at 50 growth an Orrery Starshot deals 6 + 10: %d" % (before - _enemy_hp(grown)), before - _enemy_hp(grown) == 16)
	var block: int = grown.player.block
	rules.dispatch(grown, {"type": "orrery", "uid": shown[1].uid})
	_check("an Orrery Veil gives 5 + 10 Block", grown.player.block - block == 15)
	before = _enemy_hp(grown)
	_hand_play(rules, grown, "orrStarshot")
	_check("a card from hand gets no bonus", before - _enemy_hp(grown) == 6)

# --- Perpetual Gyre ------------------------------------------------------------------------------

func _gyre_checks(rules: Rules) -> void:
	const ID := "perpetualGyre"
	var state := _fight(rules, [ID])
	_show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"])
	state.enemies[0].hp = 250
	var weakest := 0
	for index in range(state.enemies.size()):
		if state.enemies[index].hp < state.enemies[weakest].hp:
			weakest = index
	var before: int = state.enemies[weakest].hp
	var mark: int = state.events.size()
	_end_turn(rules, state)
	var played: Array = state.events.slice(mark).filter(func(event): return event.kind == "play")
	_check("the Gyre plays the top Orrery card at the turn's end", played.size() == 1 and played[0].card == "Starshot")
	_check("aimed at the weakest enemy", state.enemies[weakest].hp <= before - 6)
	_check("the Gyre grows each turn it turns", _growth(state, ID) == 1)

	var plain := _fight(rules, [])
	_show(rules, plain, ["orrStarshot", "orrVeil", "orrVeil"])
	mark = plain.events.size()
	_end_turn(rules, plain)
	_check("without the Gyre no card plays itself", not plain.events.slice(mark).any(func(event): return event.kind == "play"))

	var grown := _fight(rules, [ID], {ID: 24})
	_check("at 24 growth it plays 3 cards", Star.gyre_plays(grown, ID) == 3)
	_show(rules, grown, ["orrVeil", "orrVeil", "orrStarshot"])
	mark = grown.events.size()
	_end_turn(rules, grown)
	played = grown.events.slice(mark).filter(func(event): return event.kind == "play")
	_check("the grown Gyre plays three: %s" % str(played.map(func(event): return event.card)),
		played.map(func(event): return event.card) == ["Veil", "Veil", "Starshot"])
	_check("it grew by one for the turn", _growth(grown, ID) == 25)
	_check("its play limit holds", Star.gyre_plays(_fight(rules, [ID], {ID: 999}), ID) == Star.GYRE_LIMIT)

	# The Gyre's card can finish a Constellation, and the Firmament answers it before enemies act.
	var both := _fight(rules, [ID, "sleeplessFirmament"])
	_stars(both, ["The Archer", "The Tortoise", "The Lantern"])
	_hand_play(rules, both, "orrStarshot")
	_hand_play(rules, both, "orrStarshot")
	_show(rules, both, ["orrVeil", "orrVeil", "orrVeil"])
	_end_turn(rules, both)
	_check("the Gyre's Veil finishes the Archer at the turn's end", both.orrery.stars[0].done and both.player.status.strength == 2)
	_check("the Firmament answers that finish at once", _growth(both, "sleeplessFirmament") == 1)

# --- The run -------------------------------------------------------------------------------------

# Walks a run straight into its act's boss room.
func _boss_room(run: RefCounted) -> bool:
	for floor in run.state.map:
		for node in floor:
			if node.kind != "boss":
				continue
			var room: Dictionary = run._rooms[node.id]
			if room.floor > 0:
				var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
				run.state.current = parents[0].id
				run.state.visited = [parents[0].id]
			return run.enter(node.id).ok
	return false

func _run_checks() -> void:
	var relics := Content.relics()
	var offered := {}
	var clean := true
	for seed in range(12):
		var run := Run.new(seed, [], 3, 0, Characters.LATEST_VERSION, Characters.STARREADER)
		if not _boss_room(run):
			clean = false
			continue
		var fight: Dictionary = Rules.new().start(run.combat_options())
		fight.result = "victory"
		if not run.finish_combat(fight).ok or run.state.phase != "boss_reward" or not run.state.offers.has("boss"):
			clean = false
			continue
		var own: Array = run.state.offers.boss.filter(func(id): return relics[id].has("character"))
		clean = clean and own.size() == BossRelics.OWN_OFFERS and own.all(func(id): return id in IDS)
		for id in own:
			offered[id] = true
	_check("the Starreader's boss passages offer two of these relics", clean)
	_check("all four turn up over a few runs: %s" % str(offered.keys()), offered.size() == 4)

	var other := Run.new(3, [], 3, 0, Characters.LATEST_VERSION, Characters.BELLKEEPER)
	var reached := _boss_room(other)
	var won: Dictionary = Rules.new().start(other.combat_options())
	won.result = "victory"
	other.finish_combat(won)
	_check("other heroes are not offered them", reached and not other.state.get("offers", {}).get("boss", []).any(func(id): return id in IDS))

	# Taking one, then growing it in a fight, carries the growth into the run and the next fight.
	var run := Run.new(5, [], 3, 0, Characters.LATEST_VERSION, Characters.STARREADER)
	_boss_room(run)
	var boss: Dictionary = Rules.new().start(run.combat_options())
	boss.result = "victory"
	run.finish_combat(boss)
	run.state.offers.boss = ["perpetualGyre"] + run.state.offers.boss.filter(func(id): return id != "perpetualGyre")
	_check("the Gyre can be taken", run.choose_boss_reward("boss0").ok and "perpetualGyre" in run.state.relics)
	_check("the usual reward still follows", run.state.phase == "boss_reward" and run.choose_boss_reward("cache").ok
		and run.advance_act().ok)
	var rules := Rules.new()
	var found := false
	while run.state.phase == "route" and not found:
		var room: String = run.legal_rooms()[0]
		run.enter(room)
		if run.state.phase == "combat":
			found = true
		else:
			run.state.phase = "route"
	var fight: Dictionary = rules.start(run.combat_options())
	_check("the next fight holds the Gyre", found and rules._rule_relic(fight, "boss_star_gyre") == "perpetualGyre")
	var turns := 0
	while fight.result == null and turns < 2:
		fight.player.hp = fight.player.maxHp
		rules.dispatch(fight, {"type": "end"})
		turns += 1
	var grown: int = _growth(fight, "perpetualGyre")
	_check("the fight grew the Gyre: %d" % grown, grown >= 1)
	fight.result = "victory"
	fight.player.hp = run.state.hp
	_check("the run keeps the growth", run.finish_combat(fight).ok and int(run.state.get("bossGrowth", {}).get("perpetualGyre", 0)) == grown)
