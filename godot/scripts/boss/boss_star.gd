extends RefCounted
# The Starreader's boss relics (version 141), each bending a rule of the Orrery and growing over the run.
#   Sleepless Firmament: Constellations keep their progress between turns, and a new sky rises once all three
#     are finished. Every finish strikes all enemies, harder for each Constellation finished this run.
#   Penumbra Wheel: an Eclipse every turn instead of once a fight. Eclipsed cards hit harder and Eclipsed
#     Skills give Block, more for each Eclipse this run.
#   Wanderer's Armillary: any face-up card can be played at no extra cost, but the hand draws 2 fewer.
#     Cards from the Orrery hit harder and Orrery Skills give Block, more for each Orrery card played this run.
#   Perpetual Gyre: the Orrery plays its top card for free at the end of each turn, one more card for every
#     12 turns it has turned this run.
# Each hook is called by scripts/boss_relics.gd for every fight; a relic acts only while its rule is held.
# Per-fight bookkeeping lives in state.bossStar. Nothing here rolls dice, so replays stay exact.

const Characters = preload("res://scripts/characters.gd")

const FIRMAMENT := "boss_star_firmament"
const PENUMBRA := "boss_star_penumbra"
const ARMILLARY := "boss_star_armillary"
const GYRE := "boss_star_gyre"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [FIRMAMENT, PENUMBRA, ARMILLARY, GYRE]

# Sleepless Firmament: damage to all enemies per finished Constellation is BASE + growth / STEP.
const FIRMAMENT_BASE := 4
const FIRMAMENT_STEP := 3
const FIRMAMENT_BOONS := ["dawn_block", "dawn_area", "dawn_draw"]
# Penumbra Wheel: Eclipsed hits and Skills get BASE + growth / STEP.
const PENUMBRA_BASE := 2
const PENUMBRA_STEP := 2
const ECLIPSE_CARDS := 3
# Wanderer's Armillary: the hand draws this many fewer; Orrery cards gain 1 per STEP growth.
const ARMILLARY_FEWER := 2
const ARMILLARY_STEP := 5
# Perpetual Gyre: plays 1 + growth / STEP cards at the end of each turn, never more than LIMIT.
const GYRE_STEP := 12
const GYRE_LIMIT := 8

static func relics() -> Dictionary:
	return {
		"sleeplessFirmament": {"name": "Sleepless Firmament",
			"description": "Constellations keep their progress between turns, and when all three are finished three new ones rise while the old boons stay. Each finish deals 4 damage to all enemies, plus 1 for every 3 Constellations finished this run.",
			"rule": FIRMAMENT, "character": Characters.STARREADER},
		"penumbraWheel": {"name": "Penumbra Wheel",
			"description": "You may Eclipse once every turn instead of once per fight. Eclipsed cards deal 2 more damage per hit and Eclipsed Skills give 2 Block, plus 1 for every 2 Eclipses this run.",
			"rule": PENUMBRA, "character": Characters.STARREADER},
		"wanderersArmillary": {"name": "Wanderer's Armillary",
			"description": "You may play any of the Orrery's three cards at no extra cost, but you draw 2 fewer cards each turn. Orrery cards deal 1 more damage per hit, and Orrery Skills give 1 Block, for every 5 cards played from the Orrery this run.",
			"rule": ARMILLARY, "character": Characters.STARREADER},
		"perpetualGyre": {"name": "Perpetual Gyre",
			"description": "At the end of your turn the Orrery plays its top card for free, aimed at the weakest enemy. It plays 1 more card each turn for every 12 turns it has turned this run.",
			"rule": GYRE, "character": Characters.STARREADER},
	}

# --- Helpers (copied from boss_relics.gd, which preloads this file) ------------------------------

static func _held(state: Dictionary, rule: String) -> String:
	return state.get("rules", {}).get(rule, "")

static func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

static func _grow(rules, state: Dictionary, id: String, amount := 1) -> void:
	if id.is_empty() or amount <= 0:
		return
	if not state.has("bossGrowth"):
		state["bossGrowth"] = {}
	state.bossGrowth[id] = _growth(state, id) + amount
	rules._log(state, "boss_growth", {"id": id, "amount": amount, "total": state.bossGrowth[id]})

static func _mine(state: Dictionary) -> Dictionary:
	if not state.has("bossStar"):
		state["bossStar"] = {"seen_finished": 0, "seen_eclipsed": 0, "eclipse_left": 0, "eclipsing": false,
			"progress": {}, "banked": {}}
	return state.bossStar

static func _alive(state: Dictionary) -> bool:
	return state.result == null and state.player.hp > 0 and state.enemies.any(func(enemy): return enemy.hp > 0)

# What each relic's payoff gives right now.
static func firmament_blast(state: Dictionary, id: String) -> int:
	return FIRMAMENT_BASE + _growth(state, id) / FIRMAMENT_STEP

static func penumbra_bonus(state: Dictionary, id: String) -> int:
	return PENUMBRA_BASE + _growth(state, id) / PENUMBRA_STEP

static func armillary_bonus(state: Dictionary, id: String) -> int:
	return _growth(state, id) / ARMILLARY_STEP

static func gyre_plays(state: Dictionary, id: String) -> int:
	return mini(GYRE_LIMIT, 1 + _growth(state, id) / GYRE_STEP)

# --- Hooks ---------------------------------------------------------------------------------------

static func fight_start(_rules, state: Dictionary) -> void:
	if not state.has("orrery"):
		return
	var mine := _mine(state)
	mine.seen_finished = int(state.orrery.finished)
	mine.seen_eclipsed = int(state.orrery.eclipsed)
	if not _held(state, ARMILLARY).is_empty():
		state.orrery.far_sight = int(state.orrery.far_sight) + 1

# Runs after the Orrery's turn reset and before the turn's draw and Energy.
static func turn_start(rules, state: Dictionary) -> void:
	if not state.has("orrery"):
		return
	var orrery: Dictionary = state.orrery
	var mine := _mine(state)
	var firmament := _held(state, FIRMAMENT)
	if not firmament.is_empty():
		for star in orrery.stars:
			if not star.done and mine.progress.has(star.name):
				star.progress = mini(int(mine.progress[star.name]), star.pattern.size() - 1)
		_firmament_dawn(rules, state, firmament)
	var penumbra := _held(state, PENUMBRA)
	if not penumbra.is_empty() and int(orrery.eclipses) < 1:
		orrery.eclipses = 1
		rules._log(state, "relic", {"id": penumbra})
	if not _held(state, ARMILLARY).is_empty():
		orrery.free_reach_turn = state.turn
		state["lull"] = int(state.get("lull", 0)) + ARMILLARY_FEWER

static func card_played(rules, state: Dictionary, card: Dictionary) -> void:
	if not state.has("orrery"):
		return
	var orrery: Dictionary = state.orrery
	var mine := _mine(state)
	_firmament_catch_up(rules, state)
	var penumbra := _held(state, PENUMBRA)
	if not penumbra.is_empty():
		if int(orrery.eclipsed) > int(mine.seen_eclipsed):
			# The Eclipse began just before its first card: every card it plays is empowered.
			_grow(rules, state, penumbra, int(orrery.eclipsed) - int(mine.seen_eclipsed))
			mine.seen_eclipsed = int(orrery.eclipsed)
			mine.eclipse_left = ECLIPSE_CARDS
			rules._log(state, "relic", {"id": penumbra})
		mine.eclipsing = int(mine.eclipse_left) > 0 and bool(orrery.from)
		if mine.eclipsing:
			mine.eclipse_left -= 1
			if card.type == "skill":
				rules._gain_block(state, state.player, penumbra_bonus(state, penumbra))
	var armillary := _held(state, ARMILLARY)
	if not armillary.is_empty() and bool(orrery.from):
		_grow(rules, state, armillary)
		var bonus := armillary_bonus(state, armillary)
		if card.type == "skill" and bonus > 0:
			rules._gain_block(state, state.player, bonus)

static func hit_bonus(_rules, state: Dictionary) -> int:
	if not state.has("orrery") or not bool(state.orrery.from):
		return 0
	var bonus := 0
	var penumbra := _held(state, PENUMBRA)
	if not penumbra.is_empty() and _mine(state).eclipsing:
		bonus += penumbra_bonus(state, penumbra)
	var armillary := _held(state, ARMILLARY)
	if not armillary.is_empty():
		bonus += armillary_bonus(state, armillary)
	return bonus

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(_rules, _state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	pass

# Runs at the end of the hero's turn, before enemies act. The Gyre plays first, so its cards can finish
# a Constellation before the Firmament keeps this turn's progress.
static func turn_end(rules, state: Dictionary) -> void:
	if not state.has("orrery"):
		return
	var mine := _mine(state)
	mine.eclipse_left = 0
	_gyre_turn(rules, state)
	_firmament_catch_up(rules, state)
	if not _held(state, FIRMAMENT).is_empty():
		mine.progress = {}
		for star in state.orrery.stars:
			if not star.done and int(star.progress) > 0:
				mine.progress[star.name] = int(star.progress)
	mine.eclipse_left = 0
	mine.eclipsing = false

# --- Sleepless Firmament -------------------------------------------------------------------------

# Answers every Constellation finished since the last look, then raises a new sky if all three are done.
static func _firmament_catch_up(rules, state: Dictionary) -> void:
	var mine := _mine(state)
	var finished := int(state.orrery.finished)
	var fresh := finished - int(mine.seen_finished)
	mine.seen_finished = finished
	var id := _held(state, FIRMAMENT)
	if id.is_empty() or fresh <= 0:
		return
	for _star in range(fresh):
		_grow(rules, state, id)
		if _alive(state):
			rules._log(state, "relic", {"id": id})
			rules._hit_all(state, firmament_blast(state, id))
			rules._settle(state)
	var stars: Array = state.orrery.stars
	if state.result == null and not stars.is_empty() and stars.all(func(star): return star.done):
		_new_sky(rules, state, id)

# The finished three set and the other three rise. Strength and Dexterity boons are already given;
# turn-start boons are banked and the Crown's free reach joins the Orrery's own free reaches.
static func _new_sky(rules, state: Dictionary, id: String) -> void:
	var orrery: Dictionary = state.orrery
	var banked: Dictionary = _mine(state).banked
	var scale: int = rules._orrery_star_scale(state)
	var setting := []
	for star in orrery.stars:
		setting.append(star.name)
		if star.boon in FIRMAMENT_BOONS:
			banked[star.boon] = int(banked.get(star.boon, 0)) + int(star.amount)
		elif star.boon == "crown":
			orrery.astrolabe = int(orrery.astrolabe) + int(star.amount) * scale
	var rising := []
	for star in rules.ORRERY_STARS:
		if not star.name in setting and rising.size() < orrery.stars.size():
			var copy: Dictionary = star.duplicate(true)
			copy["progress"] = 0
			copy["done"] = false
			rising.append(copy)
	orrery.stars = rising
	rules._log(state, "relic", {"id": id})

# Banked turn-start boons from set skies, doubled by Zodiac like the Orrery's own.
static func _firmament_dawn(rules, state: Dictionary, id: String) -> void:
	var banked: Dictionary = _mine(state).banked
	if banked.is_empty() or state.player.hp <= 0:
		return
	var scale: int = rules._orrery_star_scale(state)
	rules._log(state, "relic", {"id": id})
	if int(banked.get("dawn_draw", 0)) > 0:
		rules._draw(state, int(banked.dawn_draw) * scale)
	if int(banked.get("dawn_block", 0)) > 0:
		rules._gain_block(state, state.player, int(banked.dawn_block) * scale)
	if int(banked.get("dawn_area", 0)) > 0 and _alive(state):
		rules._hit_all(state, int(banked.dawn_area) * scale)
		rules._settle(state)

# --- Perpetual Gyre ------------------------------------------------------------------------------

static func _gyre_turn(rules, state: Dictionary) -> void:
	var id := _held(state, GYRE)
	if id.is_empty() or not _alive(state):
		return
	var played := 0
	for _turn in range(gyre_plays(state, id)):
		if not _alive(state):
			break
		var shown: Array = rules.orrery_shown(state)
		if shown.is_empty() or not rules._orrery_playable(shown[0]):
			break
		# The top Orrery card is the last card of the draw pile.
		var instance: Dictionary = state.piles.draw.pop_back()
		instance["free"] = true
		var aim: Variant = null
		if rules._needs_target(rules._card_of(instance).effects, state.get("lastCardType", "")):
			aim = _weakest(state)
		rules._log(state, "relic", {"id": id})
		rules._orrery_play(state, instance, aim)
		rules._settle(state)
		played += 1
	if played > 0:
		_grow(rules, state, id)

# The living enemy with the least HP, the first on a tie.
static func _weakest(state: Dictionary) -> int:
	var weakest := -1
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		if enemy.hp > 0 and (weakest < 0 or enemy.hp < state.enemies[weakest].hp):
			weakest = index
	return weakest
