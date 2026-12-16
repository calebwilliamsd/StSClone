extends RefCounted
# The Bellkeeper's boss relics (version 141). Each bends a rule of the Bell and keeps a run-long counter
# (state.bossGrowth[id]) that only climbs, so a relic taken after the first boss rules the third act.
#   Tithe Clapper  - every ring this turn strikes all enemies again at the end of the turn. Grows per ring.
#   Sounding Board - cards that don't exhaust feed the Bell too, a few each turn. Grows per chord.
#   Passing Bell   - each enemy that falls puts a full chord in the Bell, and brass hits harder. Grows per kill.
#   Founder's Mold - each turn opens by returning exhausted cards, free. Grows per card it returns.
# Rings and chords are read from the Bell's own counters. Hooks that run in the middle of a hit (enemy_died)
# only count or add Peals, never deal damage; the Bell rings with those Peals once the hit settles.

const Characters = preload("res://scripts/characters.gd")
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := ["boss_tithe_clapper", "boss_sounding_board", "boss_passing_bell", "boss_founders_mold"]

const TITHE_BASE := 3
const BOARD_BASE := 2
const BOARD_CHORDS_PER_CARD := 3
const KNELL_KILLS_PER_BRASS := 2
const MOLD_BASE := 1
const MOLD_RETURNS_PER_CARD := 8
# Mirrors CombatRules.HAND_LIMIT and CombatRules.SPLINTER: the fight engine preloads this file, so it cannot preload it back.
const HAND_LIMIT := 10
const SPLINTER := "copperSplinter"

static func relics() -> Dictionary:
	return {
		"titheClapper": {"name": "Tithe Clapper", "character": Characters.BELLKEEPER, "rule": "boss_tithe_clapper",
			"description": "At the end of your turn, every enemy takes 3 damage plus the Tithe once for each time the Bell rang that turn. The Tithe grows by 1 every time the Bell rings, for the rest of the run."},
		"soundingBoard": {"name": "Sounding Board", "character": Characters.BELLKEEPER, "rule": "boss_sounding_board",
			"description": "Each turn, the first 2 cards you play that don't exhaust also add their Peal to the Bell. Every 3 chords the Bell rings this run let one more card do so."},
		"passingBell": {"name": "Passing Bell", "character": Characters.BELLKEEPER, "rule": "boss_passing_bell",
			"description": "When an enemy falls, add a brass, a silver and a gold Peal to the Bell. Brass Peals deal 1 more damage for every 2 enemies slain this run."},
		"foundersMold": {"name": "Founder's Mold", "character": Characters.BELLKEEPER, "rule": "boss_founders_mold",
			"description": "At the start of each turn, your newest exhausted card returns to your hand and costs 0 that turn. Every 8 cards it returns this run let it return one more each turn."},
	}

# --- Helpers (boss_relics.gd preloads this file, so its three helpers are copied here) ---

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

# This group's marks for the fight, kept apart from the rest of the fight state.
static func _marks(state: Dictionary) -> Dictionary:
	if not state.has("bossBell"):
		state["bossBell"] = {}
	return state.bossBell

static func _fighting(state: Dictionary) -> bool:
	return state.result == null and state.player.hp > 0 and state.enemies.any(func(enemy): return enemy.hp > 0)

# What each relic pays at its current growth. Tests and the policy may read these.
static func tithe_damage(state: Dictionary, id: String) -> int:
	return TITHE_BASE + _growth(state, id)

static func board_limit(state: Dictionary, id: String) -> int:
	return BOARD_BASE + _growth(state, id) / BOARD_CHORDS_PER_CARD

static func knell_brass(state: Dictionary, id: String) -> int:
	return _growth(state, id) / KNELL_KILLS_PER_BRASS

static func mold_returns(state: Dictionary, id: String) -> int:
	return MOLD_BASE + _growth(state, id) / MOLD_RETURNS_PER_CARD

# Counts the Bell's rings and chords since the last look into the relics that grow from them.
static func _tally(rules, state: Dictionary) -> void:
	if not state.has("bell"):
		return
	var marks := _marks(state)
	var tithe := _held(state, "boss_tithe_clapper")
	if not tithe.is_empty():
		_grow(rules, state, tithe, int(state.bell.rings) - int(marks.get("titheSeen", 0)))
		marks["titheSeen"] = int(state.bell.rings)
	var board := _held(state, "boss_sounding_board")
	if not board.is_empty():
		_grow(rules, state, board, int(state.bell.chords) - int(marks.get("boardChords", 0)))
		marks["boardChords"] = int(state.bell.chords)

# Passing Bell keeps the Bell's brass bonus in step with its kills.
static func _sync_knell(rules, state: Dictionary) -> void:
	var knell := _held(state, "boss_passing_bell")
	if knell.is_empty() or not state.has("bell"):
		return
	var marks := _marks(state)
	var bonus := knell_brass(state, knell)
	var added := bonus - int(marks.get("knellBrass", 0))
	if added > 0:
		state.bell.brass = int(state.bell.brass) + added
		marks["knellBrass"] = bonus
		rules._log(state, "bell_mod", {"actor": state.player.name, "mod": "brass", "amount": state.bell.brass})

# --- Hooks ---

static func fight_start(rules, state: Dictionary) -> void:
	if not state.has("bell"):
		return
	var marks := _marks(state)
	marks["titheSeen"] = int(state.bell.rings)
	marks["titheTurn"] = int(state.bell.rings)
	marks["boardChords"] = int(state.bell.chords)
	marks["boardUsed"] = 0
	marks["knellBrass"] = 0
	_sync_knell(rules, state)

static func turn_start(rules, state: Dictionary) -> void:
	if state.has("bell"):
		_marks(state)["boardUsed"] = 0
	_founders_mold(rules, state)

static func card_played(rules, state: Dictionary, card: Dictionary) -> void:
	_tally(rules, state)
	_sounding_board(rules, state, card)

static func hit_bonus(_rules, _state: Dictionary) -> int:
	return 0

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(rules, state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	# Counting here keeps the rings of a fight's last turn, which has no turn end.
	_tally(rules, state)
	_passing_bell(rules, state)

static func turn_end(rules, state: Dictionary) -> void:
	_tally(rules, state)
	_tithe_clapper(rules, state)

# --- Tithe Clapper: each ring this turn strikes every enemy again at the end of the turn ---

static func _tithe_clapper(rules, state: Dictionary) -> void:
	var tithe := _held(state, "boss_tithe_clapper")
	if tithe.is_empty() or not state.has("bell"):
		return
	var marks := _marks(state)
	var rings := int(state.bell.rings) - int(marks.get("titheTurn", 0))
	marks["titheTurn"] = int(state.bell.rings)
	if rings <= 0 or not _fighting(state):
		return
	rules._log(state, "relic", {"id": tithe})
	for _ring in range(rings):
		if not _fighting(state):
			break
		rules._hit_all(state, tithe_damage(state, tithe))

# --- Sounding Board: cards that don't exhaust feed the Bell too ---

static func _sounding_board(rules, state: Dictionary, card: Dictionary) -> void:
	var board := _held(state, "boss_sounding_board")
	if board.is_empty() or not state.has("bell") or card.get("exhaust", false):
		return
	var tone: String = rules.peal_tone(str(card.get("type", "")))
	var marks := _marks(state)
	if tone.is_empty() or int(marks.get("boardUsed", 0)) >= board_limit(state, board):
		return
	marks["boardUsed"] = int(marks.get("boardUsed", 0)) + 1
	rules._log(state, "relic", {"id": board})
	# The Peal lands now; the Bell rings with it once the card has resolved.
	rules._add_peal(state, tone, rules.relic_definitions[board].name)

# --- Passing Bell: each enemy that falls puts a full chord in the Bell ---

static func _passing_bell(rules, state: Dictionary) -> void:
	var knell := _held(state, "boss_passing_bell")
	if knell.is_empty() or not state.has("bell") or state.player.hp <= 0:
		return
	_grow(rules, state, knell)
	_sync_knell(rules, state)
	rules._log(state, "relic", {"id": knell})
	for tone in ["brass", "silver", "gold"]:
		rules._add_peal(state, tone, rules.relic_definitions[knell].name)

# --- Founder's Mold: exhausted cards come back, free, at the start of each turn ---

static func _founders_mold(rules, state: Dictionary) -> void:
	var mold := _held(state, "boss_founders_mold")
	if mold.is_empty() or not _fighting(state):
		return
	var returned := 0
	for _step in range(mold_returns(state, mold)):
		if state.piles.hand.size() >= HAND_LIMIT:
			break
		var found := -1
		for index in range(state.piles.exhaust.size() - 1, -1, -1):
			var waiting: Dictionary = state.piles.exhaust[index]
			var definition: Dictionary = rules.definitions[waiting.card]
			if not definition.get("combat_only", false) and waiting.card != SPLINTER \
					and not definition.get("unplayable", false) and not definition.get("type") in ["status", "curse"]:
				found = index
				break
		if found < 0:
			break
		if returned == 0:
			rules._log(state, "relic", {"id": mold})
		var instance: Dictionary = state.piles.exhaust.pop_at(found)
		instance.erase("pealed")
		instance["free"] = true
		state.piles.hand.append(instance)
		state["recast"] = int(state.get("recast", 0)) + 1
		rules._log(state, "recast", {"actor": state.player.name, "card": rules._card_of(instance).name, "uid": instance.uid})
		returned += 1
	_grow(rules, state, mold, returned)
