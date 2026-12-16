extends RefCounted
# Shared boss relics (version 141): four relics any hero can take after an act's boss. Each changes a rule
# of the fight and reads a run-long counter (state.bossGrowth[id]) that only climbs, so a relic taken after
# the first boss is far stronger by the last act.
#   Trophy Chain: at the end of your turn, enemies at or below its line are cut down. Each fall adds a link.
#   Rising Psalter: cards played earlier in a turn make later Attack hits that turn harder. Long turns add Verses.
#   Scar Mantle: at the start of your turn, the HP you lost since your last one strikes every enemy. HP lost adds Scars.
#   Stilled Pendulum: every few turns of a fight, every enemy sleeps through its move. Turns you end add Swings.
# The helpers below repeat boss_relics.gd's three small ones, since that script preloads this one.

const Characters = preload("res://scripts/characters.gd")

const TROPHY_CHAIN := "boss_trophy_chain"
const RISING_PSALTER := "boss_rising_psalter"
const SCAR_MANTLE := "boss_scar_mantle"
const STILLED_PENDULUM := "boss_stilled_pendulum"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [TROPHY_CHAIN, RISING_PSALTER, SCAR_MANTLE, STILLED_PENDULUM]

# Trophy Chain cuts down enemies with this much HP or less, plus 1 per link.
const CHAIN_LINE := 4
# Rising Psalter: each card after this many in one turn adds a Verse; every so many Verses add 1 per card.
const PSALTER_FREE_CARDS := 3
const PSALTER_VERSES_PER_STEP := 20
# Scar Mantle strikes once, and once more for every this many Scars.
const SCARS_PER_STRIKE := 20
# Stilled Pendulum: every Nth turn sleeps. N starts here, drops by 1 per this many Swings, and stops at the floor.
const PENDULUM_START := 4
const PENDULUM_SWINGS_PER_STEP := 40
const PENDULUM_FLOOR := 2

static func relics() -> Dictionary:
	return {
		"trophyChain": {"name": "Trophy Chain", "rule": TROPHY_CHAIN,
			"description": "At the end of your turn, every enemy with 4 HP or less, plus 1 per link, is cut down. Each enemy that falls adds a link for the rest of the run."},
		"risingPsalter": {"name": "Rising Psalter", "rule": RISING_PSALTER,
			"description": "Your Attack hits deal 1 more damage for each card you played earlier this turn, plus 1 more per card for every 20 Verses. Each card you play after your third in a turn adds a Verse."},
		"scarMantle": {"name": "Scar Mantle", "rule": SCAR_MANTLE,
			"description": "At the start of your turn, every enemy takes the HP you lost since your last turn began, once plus once more for every 20 Scars. Each HP you lose adds a Scar."},
		"stilledPendulum": {"name": "Stilled Pendulum", "rule": STILLED_PENDULUM,
			"description": "On every 4th turn of a fight, every enemy sleeps through its move, and every 40 Swings make it one turn sooner, down to every 2nd turn. Each turn you end adds a Swing."},
	}

# ---- Helpers (the same as boss_relics.gd's) ----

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

# ---- Payoffs, read from the counters ----

static func chain_line(state: Dictionary, id: String) -> int:
	return CHAIN_LINE + _growth(state, id)

static func psalter_step(state: Dictionary, id: String) -> int:
	return 1 + _growth(state, id) / PSALTER_VERSES_PER_STEP

static func scar_strikes(state: Dictionary, id: String) -> int:
	return 1 + _growth(state, id) / SCARS_PER_STRIKE

static func pendulum_period(state: Dictionary, id: String) -> int:
	return maxi(PENDULUM_FLOOR, PENDULUM_START - _growth(state, id) / PENDULUM_SWINGS_PER_STEP)

# ---- Hooks ----

static func fight_start(_rules, state: Dictionary) -> void:
	if not _held(state, RISING_PSALTER).is_empty():
		state["psalterPlays"] = 0
	if not _held(state, SCAR_MANTLE).is_empty():
		# The HP at the last mark, and HP lost during the hero's own turn, kept for the next strike.
		state["scarMark"] = int(state.player.hp)
		state["scarLost"] = 0

static func turn_start(rules, state: Dictionary) -> void:
	if state.has("psalterPlays"):
		state.psalterPlays = 0
	_scar_mantle(rules, state)
	_stilled_pendulum(rules, state)

static func card_played(rules, state: Dictionary, _card: Dictionary) -> void:
	var psalter := _held(state, RISING_PSALTER)
	if psalter.is_empty():
		return
	state.psalterPlays = int(state.get("psalterPlays", 0)) + 1
	if state.psalterPlays > PSALTER_FREE_CARDS:
		_grow(rules, state, psalter)

# Rising Psalter: the card resolving now counts every card played before it this turn.
static func hit_bonus(_rules, state: Dictionary) -> int:
	var psalter := _held(state, RISING_PSALTER)
	if psalter.is_empty():
		return 0
	return maxi(0, int(state.get("psalterPlays", 0)) - 1) * psalter_step(state, psalter)

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(rules, state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	var chain := _held(state, TROPHY_CHAIN)
	if not chain.is_empty():
		_grow(rules, state, chain)

static func turn_end(rules, state: Dictionary) -> void:
	_trophy_chain(rules, state)
	var pendulum := _held(state, STILLED_PENDULUM)
	if not pendulum.is_empty():
		_grow(rules, state, pendulum)
	if state.has("scarMark"):
		# HP lost during the hero's own turn waits for the next turn's strike.
		state.scarLost = int(state.scarLost) + maxi(0, int(state.scarMark) - int(state.player.hp))
		state.scarMark = int(state.player.hp)

# ---- The rules themselves ----

# Trophy Chain: every enemy at or below the line loses the rest of its HP before the enemies act.
static func _trophy_chain(rules, state: Dictionary) -> void:
	var chain := _held(state, TROPHY_CHAIN)
	if chain.is_empty() or state.result != null or state.player.hp <= 0:
		return
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		# The line is read again for each enemy, so a fall lengthens the chain for the next one.
		if enemy.hp > 0 and int(enemy.hp) <= chain_line(state, chain) and state.player.hp > 0:
			rules._log(state, "relic", {"id": chain})
			rules._damage(state, enemy, int(enemy.hp), index, true, state.player.name)

# Scar Mantle: the HP lost since the last turn began comes back at every enemy, and each HP lost is a Scar.
static func _scar_mantle(rules, state: Dictionary) -> void:
	var mantle := _held(state, SCAR_MANTLE)
	if mantle.is_empty() or not state.has("scarMark"):
		return
	var lost: int = int(state.scarLost) + maxi(0, int(state.scarMark) - int(state.player.hp))
	state.scarLost = 0
	state.scarMark = int(state.player.hp)
	if lost <= 0 or state.player.hp <= 0 or state.result != null:
		return
	_grow(rules, state, mantle, lost)
	rules._log(state, "relic", {"id": mantle})
	rules._hit_all(state, lost * scar_strikes(state, mantle))

# Stilled Pendulum: on every Nth turn each living enemy sleeps through the move it shows.
static func _stilled_pendulum(rules, state: Dictionary) -> void:
	var pendulum := _held(state, STILLED_PENDULUM)
	if pendulum.is_empty() or state.result != null or int(state.turn) % pendulum_period(state, pendulum) != 0:
		return
	rules._log(state, "relic", {"id": pendulum})
	for enemy in state.enemies:
		if enemy.hp > 0:
			enemy["slumber"] = true
			enemy["slumber_by"] = pendulum
