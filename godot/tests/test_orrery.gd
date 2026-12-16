extends SceneTree

# Checks the Starreader's Orrery (version 136): the face-up top three, playing from the Orrery,
# reordering, Eclipse, Constellations, the new card pool and starter deck, the retired older pool,
# and that older runs keep their cards.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const OrreryCards = preload("res://scripts/orrery_cards.gd")
const Lab = preload("res://scripts/combat_lab.gd")

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, deck := OrreryCards.starting_deck(), enemy_hp := 200, character := Characters.STARREADER) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": [],
		"potions": [], "hp": 50, "maxHp": 77, "character": character})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _enemy_hp(state: Dictionary) -> int:
	return state.enemies.reduce(func(total, enemy): return total + int(enemy.hp), 0)

# Puts a fresh copy of the card in hand and plays it, with plenty of Energy.
func _give_and_play(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> bool:
	var instance: Dictionary = rules._add_card(state, card_id, upgraded)
	state.piles.hand.append(instance)
	state.energy = 9
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Sets the Orrery to show these cards, top first, on top of an otherwise empty draw pile.
func _show(rules: Rules, state: Dictionary, ids: Array) -> Array:
	state.piles.draw.clear()
	var shown := []
	for id in ids:
		shown.append(rules._add_card(state, id))
	for index in range(shown.size() - 1, -1, -1):
		state.piles.draw.append(shown[index])
	return shown

# A fight with an empty hand and the given Constellations, all unstarted.
func _starry(rules: Rules, names: Array) -> Dictionary:
	var state := _fight(rules)
	state.piles.hand.clear()
	state.orrery.stars = []
	for star in Rules.ORRERY_STARS:
		if star.name in names:
			var copy: Dictionary = star.duplicate(true)
			copy["progress"] = 0
			copy["done"] = false
			state.orrery.stars.append(copy)
	return state

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_pool_checks()
	_orrery_checks(rules)
	_eclipse_checks(rules)
	_star_checks(rules)
	_card_checks(rules)
	_display_checks(rules)
	_run_checks()
	print("test_orrery: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _pool_checks() -> void:
	var cards := Content.cards()
	var pool := OrreryCards.cards()
	_check(pool.size() >= 30 and pool.size() <= 34, "the Orrery pool has 30 to 34 cards: %d" % pool.size())
	var counts := {"basic": 0, "common": 0, "uncommon": 0, "rare": 0}
	var cheap := 0
	for id in pool:
		var card: Dictionary = cards[id]
		counts[card.rarity] += 1
		cheap += int(int(card.cost) <= 1)
		_check(card.get("introduced_in") == Characters.STAR_ORRERY_VERSION, id + " arrives with the Orrery")
		_check(card.get("character") == Characters.STARREADER, id + " belongs to the Starreader")
		_check(card.get("orrery", false), id + " is an Orrery card")
		_check(not card.has("retired_in"), id + " is not retired")
		_check(card.has("upgrade") and not card.upgrade.effects.is_empty(), id + " has an upgrade")
		_check(int(card.cost) <= 2, id + " costs 2 or less")
	_check(counts == {"basic": 2, "common": 12, "uncommon": 13, "rare": 6}, "rarities are spread: " + str(counts))
	_check(cheap >= pool.size() - 6, "most cards cost 0 or 1: %d" % cheap)
	for id in ["starStrike", "starWard", "starRise", "starShelter"]:
		_check(cards[id].get("retired_in") == Characters.STAR_ORRERY_VERSION, id + " leaves new runs")
	for id in cards:
		if cards[id].get("character") == Characters.BELLKEEPER and cards[id].get("introduced_in", 0) == Characters.BELL_TOWER_VERSION:
			_check(not cards[id].has("retired_in"), "Bellkeeper cards stay")
			break
	_check(Content.starting_deck(Characters.STARREADER, true, true, Characters.STAR_ORRERY_VERSION) == OrreryCards.starting_deck(),
		"the new starter deck")
	_check(Content.starting_deck(Characters.STARREADER, true, true, Characters.STAR_ORRERY_VERSION - 1).has("starStrike"),
		"older starter deck kept")
	_check(Characters.LATEST_VERSION >= Characters.STAR_ORRERY_VERSION and Characters.STAR_ORRERY_VERSION == 136,
		"the Orrery is the latest version")

func _orrery_checks(rules: Rules) -> void:
	var state := _fight(rules)
	_check(state.has("orrery"), "a Starreader with Orrery cards has an Orrery")
	_check(state.has("omens"), "the Starreader still keeps the Omens state for old relics")
	_check(not _fight(rules, ["starStrike", "starWard"]).has("orrery"), "an older deck has no Orrery")
	_check(not _fight(rules, Content.starting_deck(Characters.GLASSWRIGHT), 200, Characters.GLASSWRIGHT).has("orrery"),
		"only the Starreader has an Orrery")
	_check(state.orrery.stars.size() == 3 and state.orrery.eclipses == 1, "three Constellations and one Eclipse")
	var again := _fight(rules)
	_check(again.orrery.stars.map(func(star): return star.name) == state.orrery.stars.map(func(star): return star.name)
		and again.piles.hand.map(func(item): return item.card) == state.piles.hand.map(func(item): return item.card),
		"the same seed gives the same Constellations and draws")

	# The view shows the top three, top first, and hides the bookkeeping flag.
	var seen: Dictionary = rules.view(state)
	var draw: Array = state.piles.draw
	_check(seen.has("orrery") and seen.orrery.cards.size() == 3, "the view shows three Orrery cards")
	_check(seen.orrery.cards[0].uid == draw[-1].uid and seen.orrery.cards[2].uid == draw[-3].uid, "the top card is shown first")
	_check(not seen.orrery.has("from"), "the view hides the Orrery's play flag")
	_check(seen.orrery.cards[0].extra == 1 and seen.orrery.cards[0].reachable and not seen.orrery.cards[1].reachable,
		"only the top card is reachable, for 1 extra Energy")

	# Playing the top card costs its cost plus 1.
	state = _fight(rules)
	var shown := _show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"])
	state.energy = 3
	var before := _enemy_hp(state)
	var result: Dictionary = rules.dispatch(state, {"type": "orrery", "uid": shown[1].uid, "target": _living(state)})
	_check(not result.ok, "only the top card can be played")
	result = rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(result.ok and state.energy == 1, "Starshot from the Orrery costs 2 Energy: %d left" % state.energy)
	_check(before - _enemy_hp(state) == 6, "Starshot from the Orrery deals 6")
	_check(state.piles.discard.any(func(item): return item.uid == shown[0].uid), "the played card is discarded")
	state.energy = 1
	_check(not rules.dispatch(state, {"type": "orrery", "uid": shown[1].uid}).ok, "1 Energy cannot pay for Veil plus 1")

	# Reordering costs 1, once per turn, and needs every shown card once.
	state = _fight(rules)
	shown = _show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"])
	state.energy = 3
	_check(not rules.dispatch(state, {"type": "reorder", "order": [shown[0].uid, shown[0].uid, shown[1].uid]}).ok,
		"a reorder must name each card once")
	result = rules.dispatch(state, {"type": "reorder", "order": [shown[2].uid, shown[0].uid, shown[1].uid]})
	_check(result.ok and state.energy == 2, "a reorder costs 1 Energy")
	_check(Rules.orrery_shown(state).map(func(item): return item.uid) == [shown[2].uid, shown[0].uid, shown[1].uid],
		"the reorder puts the cards in the chosen order")
	_check(not rules.dispatch(state, {"type": "reorder", "order": [shown[0].uid, shown[1].uid, shown[2].uid]}).ok,
		"only one paid reorder each turn")
	rules.dispatch(state, {"type": "end"})
	if state.result == null:
		_check(not state.orrery.reordered and state.orrery.reached == 0, "the reorder and reach counts reset each turn")

	# Falling Star skips the extra Energy from the Orrery.
	state = _fight(rules)
	shown = _show(rules, state, ["orrFallingStar", "orrVeil", "orrVeil"])
	state.energy = 2
	result = rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(result.ok and state.energy == 0, "Falling Star from the Orrery costs only 2")

func _eclipse_checks(rules: Rules) -> void:
	var state := _fight(rules)
	_show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"])
	_check(not rules.orrery_matched(state) and not rules.dispatch(state, {"type": "eclipse", "target": 0}).ok,
		"no Eclipse when costs differ")

	state = _fight(rules)
	_show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"])
	state.energy = 0
	var before := _enemy_hp(state)
	var block: int = state.player.block
	var result: Dictionary = rules.dispatch(state, {"type": "eclipse", "target": _living(state)})
	_check(result.ok, "Eclipse with three 1-cost cards")
	_check(before - _enemy_hp(state) == 12 and state.player.block - block == 5, "Eclipse plays all three for free")
	_check(state.energy == 0 and state.orrery.eclipses == 0 and state.orrery.eclipsed == 1, "Eclipse is free and once per fight")
	_show(rules, state, ["orrVeil", "orrVeil", "orrVeil"])
	_check(not rules.dispatch(state, {"type": "eclipse"}).ok, "a second Eclipse is refused")

	# Alignment makes the Orrery count as matched this turn; Totality gives one more Eclipse.
	state = _fight(rules)
	_show(rules, state, ["orrStarshot", "orrVeil", "orrFallingStar"])
	_give_and_play(rules, state, "orrAlignment")
	_check(rules.orrery_matched(state), "Alignment matches the Orrery this turn")
	state = _fight(rules)
	_give_and_play(rules, state, "orrTotality")
	_check(state.orrery.eclipses == 2, "Totality adds an Eclipse")

	# Total Eclipse adds an Eclipse and plays eclipsed cards upgraded; Black Sun hits everything.
	state = _fight(rules)
	_give_and_play(rules, state, "orrTotalEclipse")
	_give_and_play(rules, state, "orrBlackSun")
	_check(state.orrery.eclipses == 2, "Total Eclipse adds an Eclipse")
	_show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"])
	before = _enemy_hp(state)
	block = state.player.block
	rules.dispatch(state, {"type": "eclipse", "target": _living(state)})
	var living: int = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(state.player.block - block == 16, "upgraded Veils give 8 each")
	_check(before - _enemy_hp(state) == 9 + 12 * living, "upgraded Starshot plus Black Sun: %d" % (before - _enemy_hp(state)))

func _star_checks(rules: Rules) -> void:
	# The Archer: Attack, Attack, Skill in one turn gives 2 Strength.
	var state := _starry(rules, ["The Archer"])
	_give_and_play(rules, state, "orrStarshot")
	_give_and_play(rules, state, "orrStarshot")
	_check(state.orrery.stars[0].progress == 2 and not state.orrery.stars[0].done, "two Attacks advance the Archer")
	_give_and_play(rules, state, "orrVeil")
	_check(state.orrery.stars[0].done and state.orrery.finished == 1, "the Skill finishes the Archer")
	_check(int(state.player.status["strength"]) == 2, "the Archer gives 2 Strength")

	# Progress resets at the end of the turn.
	state = _starry(rules, ["The Archer"])
	_give_and_play(rules, state, "orrStarshot")
	rules.dispatch(state, {"type": "end"})
	if state.result == null:
		_check(state.orrery.stars[0].progress == 0, "an unfinished Constellation starts over next turn")

	# A wild card fills any step, and the Lantern gives Block each turn.
	state = _starry(rules, ["The Lantern"])
	_give_and_play(rules, state, "orrStarMap")
	_give_and_play(rules, state, "orrStarMap")
	_give_and_play(rules, state, "orrStarMap")
	_check(state.orrery.stars[0].done, "Star Map counts as any type")
	state.player.block = 0
	rules._orrery_dawn(state)
	_check(state.player.block == 6, "the Lantern gives 6 Block at turn start: %d" % state.player.block)

	# The Hound hits everything at turn start; the Loom draws one more; the Crown removes the extra once.
	state = _starry(rules, ["The Hound", "The Loom", "The Crown"])
	for star in state.orrery.stars:
		star.done = true
	var before := _enemy_hp(state)
	var hand: int = state.piles.hand.size()
	rules._orrery_dawn(state)
	var living: int = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(before - _enemy_hp(state) == 5 * living, "the Hound deals 5 to each enemy")
	_check(state.piles.hand.size() == hand + 1, "the Loom draws 1")
	var shown := _show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil"])
	_check(rules.orrery_extra(state, shown[0]) == 0, "the Crown: the first Orrery card costs no extra")

	# Grand Design finishes the nearest Constellation; Augury counts them; Zodiac doubles boons.
	state = _starry(rules, ["The Tortoise"])
	_give_and_play(rules, state, "orrZodiac")
	_give_and_play(rules, state, "orrGrandDesign")
	_check(state.orrery.stars[0].done and int(state.player.status["dexterity"]) == 4, "Zodiac doubles the Tortoise")
	before = _enemy_hp(state)
	_give_and_play(rules, state, "orrAugury")
	_check(before - _enemy_hp(state) == 11, "Augury: 5 + 6 per Constellation")

func _card_checks(rules: Rules) -> void:
	# Twin Comet gains 3 while the Orrery shows a 1-cost card.
	var state := _fight(rules)
	_show(rules, state, ["orrFallingStar", "orrVeil", "orrFallingStar"])
	var before := _enemy_hp(state)
	_give_and_play(rules, state, "orrTwinComet")
	_check(before - _enemy_hp(state) == 11, "Twin Comet with a 1-cost card shown: 11")
	_show(rules, state, ["orrFallingStar", "orrSextant", "orrFallingStar"])
	before = _enemy_hp(state)
	_give_and_play(rules, state, "orrTwinComet")
	_check(before - _enemy_hp(state) == 8, "Twin Comet without one: 8")

	# Moonstep sends the top card to the bottom.
	state = _fight(rules)
	var shown := _show(rules, state, ["orrFallingStar", "orrVeil", "orrStarshot"])
	_give_and_play(rules, state, "orrMoonstep")
	_check(state.piles.draw[0].uid == shown[0].uid and state.piles.draw[-1].uid == shown[1].uid, "Moonstep sinks the top card")

	# Comet Tail refunds 1 Energy when played from the Orrery.
	state = _fight(rules)
	shown = _show(rules, state, ["orrCometTail", "orrVeil", "orrVeil"])
	state.energy = 3
	rules.dispatch(state, {"type": "orrery", "uid": shown[0].uid, "target": _living(state)})
	_check(state.energy == 2, "Comet Tail from the Orrery nets 1 Energy spent: %d" % state.energy)

	# Sextant makes the next reorder free; Charted Course removes the extra this turn.
	state = _fight(rules)
	shown = _show(rules, state, ["orrStarshot", "orrStarshot", "orrVeil", "orrVeil"])
	_give_and_play(rules, state, "orrSextant")
	state.energy = 0
	_check(rules.dispatch(state, {"type": "reorder", "order": [shown[2].uid, shown[1].uid, shown[3].uid]}).ok,
		"Sextant draws 1, then its reorder is free")
	state = _fight(rules)
	shown = _show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"])
	_give_and_play(rules, state, "orrChartedCourse")
	_check(rules.orrery_extra(state, shown[0]) == 0, "Charted Course: no extra this turn")

	# Retrograde returns to the top of the draw pile.
	state = _fight(rules)
	_give_and_play(rules, state, "orrRetrograde")
	_check(rules._card_of(state.piles.draw[-1]).name == "Retrograde", "Retrograde returns on top of the draw pile")

	# Far Sight lets any Orrery card be played.
	state = _fight(rules)
	_give_and_play(rules, state, "orrFarSight")
	shown = _show(rules, state, ["orrVeil", "orrVeil", "orrStarshot"])
	state.energy = 3
	_check(rules.dispatch(state, {"type": "orrery", "uid": shown[2].uid, "target": _living(state)}).ok,
		"Far Sight reaches the third card")

	# Umbra gives Block at turn start when matched.
	state = _fight(rules)
	_give_and_play(rules, state, "orrUmbra")
	_show(rules, state, ["orrVeil", "orrVeil", "orrStarshot"])
	state.player.block = 0
	rules._orrery_dawn(state)
	_check(state.player.block == 6, "Umbra: 6 Block when matched")

	# Every card in the pool can be played without errors, plain and upgraded.
	for id in OrreryCards.cards():
		for upgraded in [false, true]:
			state = _fight(rules)
			_check(_give_and_play(rules, state, id, upgraded), "%s%s plays" % [id, "+" if upgraded else ""])

	# Orrery steps do nothing for a hero without an Orrery.
	state = _fight(rules, Content.starting_deck(Characters.GLASSWRIGHT), 200, Characters.GLASSWRIGHT)
	_check(_give_and_play(rules, state, "orrMoonstep"), "an Orrery card plays without an Orrery")

func _display_checks(rules: Rules) -> void:
	var cards := Content.cards()
	for id in OrreryCards.cards():
		var text := Lab.effect_text(cards[id].effects, cards)
		_check(not text.strip_edges().is_empty() and not text.contains("orrery"), id + " has card text: " + text)
	var state := _fight(rules)
	_show(rules, state, ["orrStarshot", "orrVeil", "orrVeil"])
	var line := Lab.orrery_text(rules.view(state).orrery)
	_check(line.begins_with("ORRERY  Starshot (1)") and line.contains("Eclipse ready"), "the side panel shows the Orrery: " + line)
	rules.dispatch(state, {"type": "eclipse", "target": _living(state)})
	var eclipse: Array = state.events.filter(func(event): return event.kind == "orrery_eclipse")
	_check(eclipse.size() == 1 and Lab.orrery_event_text(eclipse[0]) == "Eclipse  ·  Starshot, Veil, Veil", "the log names the Eclipse")

func _run_checks() -> void:
	var run := Run.new(9, [], 3, 0, Characters.STAR_ORRERY_VERSION, Characters.STARREADER)
	_check(run.state.deck.map(func(entry): return entry.card if entry is Dictionary else entry) == OrreryCards.starting_deck(),
		"a new run starts with the Orrery deck")
	var old := Run.new(9, [], 3, 0, Characters.STAR_ORRERY_VERSION - 1, Characters.STARREADER)
	_check(run.state.maxHp == old.state.maxHp, "the Starreader keeps the same HP: %d" % run.state.maxHp)
	var offered: Array = run._draftable_cards(Characters.STARREADER)
	_check(offered.size() >= 28, "rewards draw from the Orrery pool: %d" % offered.size())
	_check(offered.all(func(id): return Content.cards()[id].get("orrery", false)), "rewards offer only Orrery cards")
	var old_offer: Array = old._draftable_cards(Characters.STARREADER)
	_check(not old_offer.is_empty() and not old_offer.any(func(id): return Content.cards()[id].get("orrery", false)),
		"an older run keeps its own pool")
	_check(old.state.deck.any(func(entry): return (entry.card if entry is Dictionary else entry) == "starStrike"),
		"an older run keeps its own starter deck")
