extends RefCounted
# Boss relics (version 141). After each act's boss but the last, the passage offers three: two for the
# hero's own board piece and one shared. Each changes a rule of the fight and grows as the run goes on.
# Growth is a counter per relic kept in the run (state.bossGrowth), carried into every fight and
# brought back when the fight ends, so a boss relic picked in act 1 is far stronger by act 3.

const Characters = preload("res://scripts/characters.gd")
const Shared = preload("res://scripts/boss/boss_shared.gd")
const Bell = preload("res://scripts/boss/boss_bell.gd")
const Glass = preload("res://scripts/boss/boss_glass.gd")
const Moth = preload("res://scripts/boss/boss_moth.gd")
const Star = preload("res://scripts/boss/boss_star.gd")
const VERSION := Characters.BOSS_RELICS_VERSION
const MODULES := [Shared, Bell, Glass, Moth, Star]
# Every boss relic's rule name, for the fight's list of rule relics.
const RULES := Shared.RULES + Bell.RULES + Glass.RULES + Moth.RULES + Star.RULES
# How many of the hero's own boss relics and how many shared ones each passage offers.
const OWN_OFFERS := 2
const SHARED_OFFERS := 1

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

static func turn_end(rules, state: Dictionary) -> void:
	if active(state):
		for module in MODULES:
			module.turn_end(rules, state)

# The passage's offer: two of the hero's own boss relics and one shared, none already owned.
static func offer(relic_data: Dictionary, character: String, owned: Array, roll: Callable) -> Array:
	var own := []
	var shared := []
	for id in relic_data:
		var relic: Dictionary = relic_data[id]
		if not relic.get("boss", false) or id in owned:
			continue
		if relic.get("character", "") == character:
			own.append(id)
		elif not relic.has("character"):
			shared.append(id)
	own.sort()
	shared.sort()
	var picks := []
	for pool_size in [[own, OWN_OFFERS], [shared, SHARED_OFFERS]]:
		var pool: Array = pool_size[0].duplicate()
		for _pick in range(pool_size[1]):
			if pool.is_empty():
				break
			picks.append(pool.pop_at(int(roll.call()) % pool.size()))
	return picks
