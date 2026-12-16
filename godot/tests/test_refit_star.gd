extends SceneTree

# Checks the Starreader's refit relics (version 138) on the Orrery: Dawn Astrolabe, Smoked Glass,
# Lodestar Lamp and Brass Gimbal, in real fights, with their once-per-fight limits.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const OrreryCards = preload("res://scripts/orrery_cards.gd")

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": OrreryCards.starting_deck(),
		"relics": relics, "potions": [], "hp": 50, "maxHp": 61, "character": Characters.STARREADER})
	for enemy in state.enemies:
		enemy.hp = 200
		enemy.maxHp = 200
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

# Sets the Orrery to show these cards, top first, over the given number of plain cards below them.
func _show(rules: Rules, state: Dictionary, ids: Array, below := 0) -> Array:
	state.piles.draw.clear()
	for _index in range(below):
		state.piles.draw.append(rules._add_card(state, "orrVeil"))
	var shown := []
	for id in ids:
		shown.append(rules._add_card(state, id))
	for index in range(shown.size() - 1, -1, -1):
		state.piles.draw.append(shown[index])
	return shown

func _relic_events(state: Dictionary, id: String, from: int) -> int:
	return state.events.slice(from).filter(func(event): return event.kind == "relic" and event.get("id") == id).size()

func _give_and_play(rules: Rules, state: Dictionary, card_id: String) -> bool:
	var instance: Dictionary = rules._add_card(state, card_id)
	state.piles.hand.append(instance)
	state.energy = 9
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_setup_checks(rules)
	_astrolabe_checks(rules)
	_smoked_glass_checks(rules)
	_lamp_checks(rules)
	_gimbal_checks(rules)
	print("test_refit_star: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _setup_checks(rules: Rules) -> void:
	var relics := Content.relics()
	for id in ["dawnAstrolabe", "smokedGlass", "lodestarLamp", "brassGimbal"]:
		_check(relics.has(id) and relics[id].get("character") == Characters.STARREADER, id + " is a Starreader relic")
	_check(relics.dawnAstrolabe.get("starter_only", false), "Dawn Astrolabe is a starter relic")
	_check(Characters.starting_relics(Characters.STARREADER, Characters.RELIC_REFIT_VERSION) == ["dawnAstrolabe"],
		"new Starreader runs start with Dawn Astrolabe")
	_check(Characters.starting_relics(Characters.STARREADER, Characters.RELIC_REFIT_VERSION - 1) == ["dawnCompass"],
		"older Starreader runs keep Dawn Compass")
	var state := _fight(rules, ["dawnAstrolabe", "smokedGlass", "lodestarLamp", "brassGimbal"])
	for rule in ["dawn_astrolabe", "smoked_glass", "lodestar_lamp", "brass_gimbal"]:
		_check(not rules._rule_relic(state, rule).is_empty(), rule + " is wired as a rule in the fight")

func _astrolabe_checks(rules: Rules) -> void:
	# Playing from hand does nothing; the first Orrery play refunds 1 Energy once per fight.
	var state := _fight(rules, ["dawnAstrolabe"])
	_give_and_play(rules, state, "orrVeil")
	_check(state.energy == 8 and not state.relicUsed.dawnAstrolabe, "a card from hand does not spend Dawn Astrolabe")
	var shown := _show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"], 3)
	state.energy = 3
	var mark: int = state.events.size()
	var result: Dictionary = rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(result.ok and state.energy == 2, "Starshot from the Orrery costs 2 and refunds 1: %d left" % state.energy)
	_check(state.relicUsed.dawnAstrolabe and _relic_events(state, "dawnAstrolabe", mark) == 1, "Dawn Astrolabe flashes and is spent")
	_check(rules.view(state).relics.any(func(relic): return relic.id == "dawnAstrolabe" and relic.used), "the view shows it spent")
	state.energy = 2
	result = rules.dispatch(state, {"type": "orrery", "uid": shown[1].uid})
	_check(result.ok and state.energy == 0, "a second Orrery play gets no refund")
	rules.dispatch(state, {"type": "end"})
	if state.result == null:
		_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"], 3)
		state.energy = 3
		rules.dispatch(state, {"type": "orrery", "uid": Rules.orrery_shown(state)[0].uid})
		_check(state.energy == 1, "no refund on a later turn of the same fight")

	# An Eclipse plays cards from the Orrery too: the refund comes once.
	state = _fight(rules, ["dawnAstrolabe"])
	_show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"], 3)
	state.energy = 0
	mark = state.events.size()
	result = rules.dispatch(state, {"type": "eclipse", "target": _living(state)})
	_check(result.ok and state.energy == 1 and _relic_events(state, "dawnAstrolabe", mark) == 1,
		"an Eclipse refunds 1 Energy once: %d" % state.energy)

	# Without the relic nothing is refunded.
	state = _fight(rules, [])
	shown = _show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"], 3)
	state.energy = 3
	rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(state.energy == 1, "no refund without Dawn Astrolabe")

func _smoked_glass_checks(rules: Rules) -> void:
	var state := _fight(rules, ["smokedGlass"])
	state.piles.hand.clear()
	_show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"], 5)
	var mark: int = state.events.size()
	var result: Dictionary = rules.dispatch(state, {"type": "eclipse", "target": _living(state)})
	_check(result.ok and state.piles.hand.size() == 2 and _relic_events(state, "smokedGlass", mark) == 1,
		"Smoked Glass draws 2 after an Eclipse: %d in hand" % state.piles.hand.size())
	_check(state.events.slice(mark).any(func(event): return event.kind == "draw" and event.get("source") == "smokedGlass" and event.amount == 2),
		"the draw is logged as Smoked Glass's")

	# Plain Orrery plays and reorders do not trigger it.
	state = _fight(rules, ["smokedGlass"])
	var shown := _show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"], 5)
	var hand: int = state.piles.hand.size()
	state.energy = 9
	mark = state.events.size()
	rules.dispatch(state, {"type": "reorder", "order": [shown[1].uid, shown[0].uid, shown[2].uid]})
	rules.dispatch(state, {"type": "orrery", "uid": shown[1].uid})
	_check(state.piles.hand.size() == hand and _relic_events(state, "smokedGlass", mark) == 0,
		"Smoked Glass ignores plays from the Orrery and reorders")

	# A second Eclipse (from Totality) draws again; without the relic an Eclipse draws nothing.
	state = _fight(rules, ["smokedGlass"])
	_give_and_play(rules, state, "orrTotality")
	state.piles.hand.clear()
	_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"], 3)
	rules.dispatch(state, {"type": "eclipse"})
	_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"], 3)
	state.piles.hand.clear()
	rules.dispatch(state, {"type": "eclipse"})
	_check(state.piles.hand.size() == 2, "every Eclipse draws 2")
	state = _fight(rules, [])
	state.piles.hand.clear()
	_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"], 3)
	rules.dispatch(state, {"type": "eclipse"})
	_check(state.piles.hand.is_empty(), "no draw after an Eclipse without Smoked Glass")

func _starry(rules: Rules, relics: Array, names: Array) -> Dictionary:
	var state := _fight(rules, relics)
	state.piles.hand.clear()
	state.orrery.stars = []
	for star in Rules.ORRERY_STARS:
		if star.name in names:
			var copy: Dictionary = star.duplicate(true)
			copy["progress"] = 0
			copy["done"] = false
			state.orrery.stars.append(copy)
	return state

func _lamp_checks(rules: Rules) -> void:
	# The Archer: Attack, Attack, Skill. Veil gives 5 Block, the finished Constellation 6 more.
	var state := _starry(rules, ["lodestarLamp"], ["The Archer"])
	var mark: int = state.events.size()
	_give_and_play(rules, state, "orrStarshot")
	_give_and_play(rules, state, "orrStarshot")
	_check(state.player.block == 0 and _relic_events(state, "lodestarLamp", mark) == 0, "no Block before a Constellation is finished")
	_give_and_play(rules, state, "orrVeil")
	_check(state.orrery.finished == 1 and state.player.block == 5 + 6 and _relic_events(state, "lodestarLamp", mark) == 1,
		"Lodestar Lamp gives 6 Block on a finished Constellation: %d" % state.player.block)
	_give_and_play(rules, state, "orrVeil")
	_check(state.player.block == 16, "a finished Constellation does not pay again")

	# Two Constellations finished in one fight give 6 Block each; without the relic none.
	state = _starry(rules, ["lodestarLamp"], ["The Archer", "The Tortoise"])
	for card in ["orrStarshot", "orrStarshot", "orrVeil"]:
		_give_and_play(rules, state, card)
	var block: int = state.player.block
	state.player.block = 0
	for card in ["orrVeil", "orrVeil", "orrStarshot"]:
		_give_and_play(rules, state, card)
	_check(block == 11 and state.orrery.finished == 2 and state.player.block == 10 + 6,
		"each Constellation pays 6 Block: %d then %d" % [block, state.player.block])
	state = _starry(rules, [], ["The Archer"])
	for card in ["orrStarshot", "orrStarshot", "orrVeil"]:
		_give_and_play(rules, state, card)
	_check(state.orrery.finished == 1 and state.player.block == 5, "no extra Block without Lodestar Lamp")

func _gimbal_checks(rules: Rules) -> void:
	var state := _fight(rules, ["brassGimbal"])
	state.piles.hand.clear()
	var shown := _show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"], 3)
	state.energy = 3
	var mark: int = state.events.size()
	var result: Dictionary = rules.dispatch(state, {"type": "reorder", "order": [shown[2].uid, shown[0].uid, shown[1].uid]})
	_check(result.ok and state.energy == 2 and state.piles.hand.size() == 1 and state.piles.hand[0].uid == shown[2].uid,
		"Brass Gimbal draws the new top card after a reorder")
	_check(_relic_events(state, "brassGimbal", mark) == 1, "Brass Gimbal flashes")
	_check(Rules.orrery_shown(state).map(func(item): return item.uid).slice(0, 2) == [shown[0].uid, shown[1].uid],
		"the rest of the chosen order stays on top")
	_check(not rules.dispatch(state, {"type": "reorder", "order": Rules.orrery_shown(state).map(func(item): return item.uid)}).ok
		and state.piles.hand.size() == 1, "the once-a-turn reorder limit still holds")

	# A free reorder from a card draws too; plays from the Orrery do not.
	state = _fight(rules, ["brassGimbal"])
	_give_and_play(rules, state, "orrStargazer") if Content.cards().has("orrStargazer") else null
	state = _fight(rules, ["brassGimbal"])
	state.orrery.free_reorders = 1
	state.piles.hand.clear()
	shown = _show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"], 3)
	state.energy = 1
	result = rules.dispatch(state, {"type": "reorder", "order": [shown[1].uid, shown[0].uid, shown[2].uid]})
	_check(result.ok and state.energy == 1 and state.piles.hand.size() == 1, "a free reorder also draws 1")
	state = _fight(rules, ["brassGimbal"])
	state.piles.hand.clear()
	shown = _show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"], 3)
	state.energy = 3
	mark = state.events.size()
	rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(state.piles.hand.is_empty() and _relic_events(state, "brassGimbal", mark) == 0, "Brass Gimbal ignores plays")
	state = _fight(rules, [])
	state.piles.hand.clear()
	shown = _show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"], 3)
	state.energy = 3
	rules.dispatch(state, {"type": "reorder", "order": [shown[1].uid, shown[0].uid, shown[2].uid]})
	_check(state.piles.hand.is_empty(), "no draw after a reorder without Brass Gimbal")
