extends RefCounted
# Boss relics (version 141). After each act's boss but the last, the passage offers three. Every boss relic
# works for every hero. Each breaks a rule of the game and grows as the run goes on.
# Growth is a counter per relic kept in the run (state.bossGrowth), carried into every fight and
# brought back when the fight ends, so a boss relic picked in act 1 is far stronger by act 3.

const Characters = preload("res://scripts/characters.gd")
const TimeGroup = preload("res://scripts/boss/boss_time.gd")
const DamageGroup = preload("res://scripts/boss/boss_damage.gd")
const EngineGroup = preload("res://scripts/boss/boss_engine.gd")
const ControlGroup = preload("res://scripts/boss/boss_control.gd")
const VERSION := Characters.BOSS_RELICS_VERSION
const MODULES := [TimeGroup, DamageGroup, EngineGroup, ControlGroup]
# Every boss relic's rule name, for the fight's list of rule relics.
const RULES := TimeGroup.RULES + DamageGroup.RULES + EngineGroup.RULES + ControlGroup.RULES
# How many boss relics each passage offers.
const OFFERS := 3

# Every boss relic, marked so ordinary relic rewards and shops never offer them.
static func relics() -> Dictionary:
	var result := {}
	for module in MODULES:
		var group: Dictionary = module.relics()
		for id in group:
			var relic: Dictionary = group[id].duplicate(true)
			relic["boss"] = true
			relic["introduced_in"] = VERSION
			relic["trigger"] = "rule"
			if not relic.has("effects"):
				relic["effects"] = []
			result[id] = relic
	return result

# The id of the owned boss relic with this rule, or "".
static func held_id(state: Dictionary, rule: String) -> String:
	return state.get("rules", {}).get(rule, "")

# Run-long notes a relic keeps for itself, carried between fights like growth. Any plain data.
static func memory(state: Dictionary, id: String) -> Variant:
	return state.get("bossMemory", {}).get(id)

static func remember(state: Dictionary, id: String, value: Variant) -> void:
	if not state.has("bossMemory"):
		state["bossMemory"] = {}
	state.bossMemory[id] = value

# Gold won during this fight, added to the run's gold when the fight ends.
static func earn_gold(rules, state: Dictionary, id: String, amount: int) -> void:
	if amount <= 0:
		return
	state["bossGold"] = int(state.get("bossGold", 0)) + amount
	rules._log(state, "boss_gold", {"id": id, "amount": amount})

static func growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

# Adds to a relic's run-long counter and logs it, so the fight's log and the relic's counter show the climb.
static func grow(rules, state: Dictionary, id: String, amount := 1) -> void:
	if id.is_empty() or amount <= 0:
		return
	if not state.has("bossGrowth"):
		state["bossGrowth"] = {}
	state.bossGrowth[id] = growth(state, id) + amount
	rules._log(state, "boss_growth", {"id": id, "amount": amount, "total": state.bossGrowth[id]})

static func active(state: Dictionary) -> bool:
	return state.get("bossRelics", false)

static func fight_start(rules, state: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.fight_start(rules, state)

static func turn_start(rules, state: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.turn_start(rules, state)

static func after_draw(rules, state: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.after_draw(rules, state)

static func card_resolved(rules, state: Dictionary, card: Dictionary, instance: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.card_resolved(rules, state, card, instance)

static func player_hit(rules, state: Dictionary, loss: int, absorbed: int, source: String) -> void:
	if active(state):
		for module in MODULES:
			module.player_hit(rules, state, loss, absorbed, source)

static func card_played(rules, state: Dictionary, card: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.card_played(rules, state, card)

static func hit_bonus(rules, state: Dictionary) -> int:
	var bonus := 0
	if active(state):
		for module in MODULES:
			bonus += int(module.hit_bonus(rules, state))
	return bonus

static func enemy_hit(rules, state: Dictionary, enemy: Dictionary, index: int, loss: int) -> void:
	if active(state):
		for module in MODULES:
			module.enemy_hit(rules, state, enemy, index, loss)

static func enemy_died(rules, state: Dictionary, enemy: Dictionary, index: int) -> void:
	if active(state):
		for module in MODULES:
			module.enemy_died(rules, state, enemy, index)

# Damage group: a hook at the top of combat_rules._damage, so a boss relic can change damage before it lands.
static func damage_scale(rules, state: Dictionary, defender: Dictionary, amount: int, target_index: int,
		bypass_block: bool, source: String, burning: String) -> int:
	if not active(state):
		return amount
	return DamageGroup.damage_scale(rules, state, defender, amount, target_index, bypass_block, source, burning)

static func turn_end(rules, state: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.turn_end(rules, state)

# The passage's offer: three boss relics the hero does not already own.
static func offer(relic_data: Dictionary, _character: String, owned: Array, roll: Callable) -> Array:
	var pool := []
	for id in relic_data:
		if relic_data[id].get("boss", false) and not id in owned:
			pool.append(id)
	pool.sort()
	var picks := []
	for _pick in range(OFFERS):
		if pool.is_empty():
			break
		picks.append(pool.pop_at(int(roll.call()) % pool.size()))
	return picks

# ---- Time group (boss_time.gd) ----

# Time group: Stolen Hour. Called by the end of the hero's turn once the hand is put away, before enemies act.
# True means the enemies are skipped and the hero takes another turn at once.
static func steals_turn(rules, state: Dictionary) -> bool:
	return active(state) and TimeGroup.steals_turn(rules, state)

# Time group: Merging Forge. How many more times a played card resolves.
static func extra_repeats(rules, state: Dictionary, instance: Dictionary, card: Dictionary) -> int:
	return TimeGroup.extra_repeats(rules, state, instance, card) if active(state) else 0
