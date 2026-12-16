extends RefCounted
# The Mothbinder's boss relics (version 141), each built on the Chrysalis. Each hook is called by
# scripts/boss_relics.gd for every fight; each checks that its relic's rule is held before acting.
#
# Wraps, hatches and Nets happen inside commands that call no hook, so the relics read them from the
# fight's log: a scan of the events since the last look runs at the start of every hook and counts each
# wrap, hatch and Net once. Preview copies start with an empty log, so a stored position past the end of
# the log starts the scan over from the first event.

const Characters = preload("res://scripts/characters.gd")

const CRADLE := "boss_thousandfold_cradle"
const NIGHTJAR := "boss_nightjar_veil"
const PUPA := "boss_fevered_pupa"
const SPINNERET := "boss_spinneret_heart"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [CRADLE, NIGHTJAR, PUPA, SPINNERET]

const STOLEN_DREAM := "stolenDream"
# Thousandfold Cradle: copies each turn, and one more for every this much growth.
const CRADLE_COPIES := 1
const CRADLE_STEP := 10
# Nightjar Veil: the biggest attack it Nets at growth 0, and how much each Stolen Dream swells per turn.
const NIGHTJAR_CAP := 6
const NIGHTJAR_SWELL := 2
const NIGHTJAR_SWELL_STEP := 8
# Fevered Pupa: Ghosts kept each fight, and one more for every this much growth.
const PUPA_KEEP := 1
const PUPA_STEP := 4
# Spinneret Heart: damage per hit for each wrapped card, and one more for every this much growth.
const SPINNERET_STEP := 10

# State keys this module keeps in the fight.
const SEEN := "bossMothSeen"
const HATCHED := "bossMothHatched"
const SPUN := "bossMothSpun"

static func relics() -> Dictionary:
	return {
		"thousandfoldCradle": {"name": "Thousandfold Cradle",
			"description": "At the end of your turn, the first card that hatched this turn (plus one more per 10 growth) leaves a copy of itself, same form, in your discard pile. Grows 1 for each card that hatches.",
			"rule": CRADLE, "character": Characters.MOTHBINDER},
		"nightjarVeil": {"name": "Nightjar Veil",
			"description": "At the start of your turn, wrapped Stolen Dreams swell by 2 damage (plus 1 per 8 growth), then the biggest enemy attack of up to 6 plus growth damage is Netted. Grows 1 for each enemy attack you Net.",
			"rule": NIGHTJAR, "character": Characters.MOTHBINDER},
		"feveredPupa": {"name": "Fevered Pupa",
			"description": "Wrapped cards age twice each turn, and one Ghost each fight (plus one per 4 growth) returns to your discard pile instead of exhausting. Grows 1 for each Ghost that hatches.",
			"rule": PUPA, "character": Characters.MOTHBINDER},
		"spinneretHeart": {"name": "Spinneret Heart",
			"description": "Your first Attack or Skill each turn wraps itself after it resolves, and each wrapped card adds 1 damage (plus 1 per 10 growth) to every hit you deal. Grows 1 for each card wrapped.",
			"rule": SPINNERET, "character": Characters.MOTHBINDER},
	}

# ---- Helpers (copied from scripts/boss_relics.gd, which preloads this file) ----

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

static func _any_held(state: Dictionary) -> bool:
	return state.has("chrysalis") and RULES.any(func(rule): return not _held(state, rule).is_empty())

# Counts the wraps, hatches and Nets logged since the last look.
static func _scan(rules, state: Dictionary) -> void:
	if not _any_held(state):
		return
	var events: Array = state.events
	var start := int(state.get(SEEN, 0))
	if start > events.size():
		start = 0
	var stop := events.size()
	var cradle := _held(state, CRADLE)
	var nightjar := _held(state, NIGHTJAR)
	var pupa := _held(state, PUPA)
	var spinneret := _held(state, SPINNERET)
	for index in range(start, stop):
		var event: Dictionary = events[index]
		match event.kind:
			"chrysalis_hatch":
				if not cradle.is_empty():
					if not state.has(HATCHED):
						state[HATCHED] = []
					state[HATCHED].append(event.uid)
					_grow(rules, state, cradle)
				if not pupa.is_empty() and event.get("form", "") == "ghost":
					var before := _growth(state, pupa) / PUPA_STEP
					_grow(rules, state, pupa)
					# Each step of growth inside the fight keeps one more Ghost at once.
					state.chrysalis.ghost_keep = int(state.chrysalis.ghost_keep) + _growth(state, pupa) / PUPA_STEP - before
			"chrysalis_wrap":
				_grow(rules, state, spinneret)
			"chrysalis_net":
				_grow(rules, state, nightjar)
	# The growth events logged above are read again next time and ignored.
	state[SEEN] = stop

# ---- Hooks ----

static func fight_start(_rules, state: Dictionary) -> void:
	if not state.has("chrysalis"):
		return
	state[SEEN] = state.events.size()
	var pupa := _held(state, PUPA)
	if not pupa.is_empty():
		state.chrysalis.ghost_keep = int(state.chrysalis.ghost_keep) + PUPA_KEEP + _growth(state, pupa) / PUPA_STEP

# Runs before the Chrysalis ages for the turn, so the Pupa's extra age and the Veil's Net come first.
static func turn_start(rules, state: Dictionary) -> void:
	if not state.has("chrysalis"):
		return
	_scan(rules, state)
	if state.get("muffled", false) or state.player.hp <= 0 or state.result != null:
		return
	var chrysalis: Dictionary = state.chrysalis
	var pupa := _held(state, PUPA)
	if not pupa.is_empty() and not chrysalis.slots.is_empty():
		rules._log(state, "relic", {"id": pupa})
		for slot in chrysalis.slots:
			slot.age += 1
		rules._log(state, "chrysalis_age", {"actor": state.player.name, "amount": 1})
	var nightjar := _held(state, NIGHTJAR)
	if not nightjar.is_empty():
		_nightjar(rules, state, nightjar)

static func _nightjar(rules, state: Dictionary, id: String) -> void:
	var chrysalis: Dictionary = state.chrysalis
	var growth := _growth(state, id)
	var swell := NIGHTJAR_SWELL + growth / NIGHTJAR_SWELL_STEP
	var swelled := false
	for slot in chrysalis.slots:
		if slot.instance.card == STOLEN_DREAM:
			slot.instance["dream"] = int(slot.instance.get("dream", 0)) + swell
			swelled = true
	if swelled:
		rules._log(state, "relic", {"id": id})
	if chrysalis.slots.size() >= rules.chrysalis_size(state):
		return
	var cap := NIGHTJAR_CAP + growth
	var best := -1
	var best_damage := -1
	for foe in range(state.enemies.size()):
		var damage: int = rules.net_damage(state, foe)
		if damage >= 0 and damage <= cap and damage > best_damage:
			best = foe
			best_damage = damage
	if best >= 0 and rules._net(state, best, cap):
		rules._log(state, "relic", {"id": id})

static func card_played(rules, state: Dictionary, card: Dictionary) -> void:
	if not state.has("chrysalis"):
		return
	_scan(rules, state)
	var spinneret := _held(state, SPINNERET)
	if spinneret.is_empty() or int(state.get(SPUN, -1)) == int(state.turn):
		return
	var chrysalis: Dictionary = state.chrysalis
	if not card.type in ["attack", "skill"] or card.get("exhaust", false) \
			or chrysalis.slots.size() >= rules.chrysalis_size(state):
		return
	# The card wraps itself once it resolves, as a card that wraps itself does.
	state[SPUN] = int(state.turn)
	chrysalis.wrapping_self = true
	rules._log(state, "relic", {"id": spinneret})

static func hit_bonus(_rules, state: Dictionary) -> int:
	var spinneret := _held(state, SPINNERET)
	if spinneret.is_empty() or not state.has("chrysalis"):
		return 0
	return state.chrysalis.slots.size() * (1 + _growth(state, spinneret) / SPINNERET_STEP)

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

# A fight can end on a kill in the middle of a turn, so the wraps and hatches before it still count.
static func enemy_died(rules, state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	if state.has("chrysalis"):
		_scan(rules, state)

static func turn_end(rules, state: Dictionary) -> void:
	if not state.has("chrysalis"):
		return
	_scan(rules, state)
	var cradle := _held(state, CRADLE)
	var hatched: Array = state.get(HATCHED, [])
	state.erase(HATCHED)
	if cradle.is_empty() or hatched.is_empty() or state.player.hp <= 0 or state.result != null:
		return
	var copies := CRADLE_COPIES + _growth(state, cradle) / CRADLE_STEP
	for uid in hatched:
		if copies <= 0:
			break
		var original := _find(state, uid)
		if original.is_empty():
			continue
		copies -= 1
		var copy: Dictionary = rules._add_card(state, original.card, original.upgraded)
		for key in ["form", "dream"]:
			if original.has(key):
				copy[key] = original[key]
		state.piles.discard.append(copy)
		rules._log(state, "relic", {"id": cradle})

# The card with this uid in any pile, or {} once it has left the fight.
static func _find(state: Dictionary, uid: Variant) -> Dictionary:
	for pile in ["hand", "discard", "draw", "exhaust"]:
		for instance in state.piles[pile]:
			if instance.uid == uid:
				return instance
	return {}
