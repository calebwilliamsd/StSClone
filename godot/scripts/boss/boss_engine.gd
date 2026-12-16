extends RefCounted
# Boss relics for the engine group: Gilded Fist, Blood Price, Second Skin and Shackle Mark.
# Every boss relic works for every hero. Each hook is called by scripts/boss_relics.gd in every
# fight where the hero holds any boss relic; check that the relic's rule is held (state.rules[rule])
# before acting.
# Three of them bend rules the hooks cannot reach, so combat_rules.gd calls this file directly
# (through BossRelics.EngineGroup): Blood Price in rejection() and view() (blood_cost), Second Skin
# in _keep_set_block() (kept_block), and Shackle Mark in _gain_block() and _give_status() (enemy_gain).

const Characters = preload("res://scripts/characters.gd")

const GILDED := "boss_gilded_fist"
const BLOOD := "boss_blood_price"
const SKIN := "boss_second_skin"
const SHACKLE := "boss_shackle_mark"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [GILDED, BLOOD, SKIN, SHACKLE]

# Gilded Fist: a kill pays a quarter of the enemy's max HP as gold, 5% more of it per 100 gold
# the Fist has earned; each hit deals 1 more per 40 gold held.
const GILDED_SHARE := 25
const GILDED_SHARE_STEP := 5
const GILDED_GROWTH_STEP := 100
const GILDED_GOLD_PER_DAMAGE := 40
# Blood Price: 3 HP per missing Energy, 1 less per 20 HP paid, never below 1.
const BLOOD_PRICE := 3
const BLOOD_GROWTH_STEP := 20
const BLOOD_FLOOR := 1
# Second Skin: Block above 10 bursts at the start of the turn, each point dealing 1 damage to every
# enemy plus 1 more for every 20 Block burst this run.
const SKIN_LIMIT := 10
const SKIN_GROWTH_STEP := 20
# Shackle Mark: every 15 Block or Strength taken starts each fight with 1 Strength.
const SHACKLE_GROWTH_STEP := 15

static func relics() -> Dictionary:
	return {
		"gildedFist": {
			"name": "Gilded Fist", "rule": GILDED,
			"description": "Your hits deal 1 more damage for every 40 gold you hold, and each enemy you kill pays a quarter of its max HP in gold. Every 100 gold the Fist earns makes kills pay 5% more of their max HP.",
		},
		"bloodPrice": {
			"name": "Blood Price", "rule": BLOOD,
			"description": "You can play a card without enough Energy by paying 3 HP for each Energy you lack. Every 20 HP you pay this way lowers the price by 1, down to 1 HP.",
		},
		"secondSkin": {
			"name": "Second Skin", "rule": SKIN,
			"description": "Your Block never fades, and at the start of your turn all Block above 10 bursts out, each point dealing 1 damage to every enemy. Every 20 Block burst adds 1 more damage per point.",
		},
		"shackleMark": {
			"name": "Shackle Mark", "rule": SHACKLE,
			"description": "Enemies cannot gain Block or Strength: you gain it instead. Every 15 Block or Strength you take makes you start each fight with 1 more Strength.",
		},
	}

static func _held(state: Dictionary, rule: String) -> String:
	return state.get("rules", {}).get(rule, "")

static func growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

static func _grow(rules, state: Dictionary, id: String, amount: int) -> void:
	if id.is_empty() or amount <= 0:
		return
	if not state.has("bossGrowth"):
		state["bossGrowth"] = {}
	state.bossGrowth[id] = growth(state, id) + amount
	rules._log(state, "boss_growth", {"id": id, "amount": amount, "total": state.bossGrowth[id]})

# ---- Gilded Fist ----

# The share of an enemy's max HP, in percent, that a kill pays.
static func gilded_share(state: Dictionary, id: String) -> int:
	return GILDED_SHARE + GILDED_SHARE_STEP * (growth(state, id) / GILDED_GROWTH_STEP)

# The run's gold when the fight began plus the gold won in it so far.
static func gold_held(state: Dictionary) -> int:
	return int(state.get("runGold", 0)) + int(state.get("bossGold", 0))

# ---- Blood Price ----

static func blood_rate(state: Dictionary, id: String) -> int:
	return maxi(BLOOD_FLOOR, BLOOD_PRICE - growth(state, id) / BLOOD_GROWTH_STEP)

# The HP a card of this cost takes on top of the Energy there is: 0 when the Energy is enough,
# -1 when Blood Price is not held or the price would take the hero's last HP.
static func blood_cost(state: Dictionary, cost: int) -> int:
	var missing: int = cost - int(state.get("energy", 0))
	if missing <= 0:
		return 0
	var id := _held(state, BLOOD)
	if id.is_empty():
		return -1
	var price := missing * blood_rate(state, id)
	return price if price < int(state.player.hp) else -1

# ---- Second Skin ----

# Block kept through the turn change, added to what Set keeps: all of it with Second Skin, and
# otherwise the Block Shackle Mark took from enemies since the hero's last turn (it would fade at once).
static func kept_block(state: Dictionary) -> int:
	var taken := int(state.get("shackleKept", 0))
	state.erase("shackleKept")
	return int(state.player.block) if not _held(state, SKIN).is_empty() else taken

# Damage each burst point deals to every enemy.
static func skin_strength(state: Dictionary, id: String) -> int:
	return 1 + growth(state, id) / SKIN_GROWTH_STEP

# ---- Shackle Mark ----

# What an enemy keeps of Block or Strength it would gain; Shackle Mark hands it all to the hero.
static func enemy_gain(rules, state: Dictionary, key: String, amount: int) -> int:
	var id := _held(state, SHACKLE)
	if id.is_empty() or amount <= 0 or int(state.player.hp) <= 0:
		return amount
	_steal(rules, state, id, key, amount)
	return 0

static func _steal(rules, state: Dictionary, id: String, key: String, amount: int) -> void:
	rules._log(state, "relic", {"id": id})
	if key == "block":
		rules._gain_block(state, state.player, amount)
		if state.get("enemyPhase", false) or int(state.turn) == 0:
			# Taken in the enemies' turn or before the first: it lasts into the hero's turn.
			state["shackleKept"] = int(state.get("shackleKept", 0)) + amount
	else:
		rules._give_status(state, state.player, "strength", amount)
	_grow(rules, state, id, amount)

# ---- Hooks ----

static func fight_start(rules, state: Dictionary) -> void:
	var shackle := _held(state, SHACKLE)
	if shackle.is_empty():
		return
	# Opening Block and Strength (later acts, bargains) are set before the hooks run; take them now.
	for enemy in state.enemies:
		if enemy.hp <= 0:
			continue
		if int(enemy.block) > 0:
			var block := int(enemy.block)
			enemy.block = 0
			_steal(rules, state, shackle, "block", block)
		if int(enemy.status.strength) > 0:
			var strength := int(enemy.status.strength)
			enemy.status.strength = 0
			_steal(rules, state, shackle, "strength", strength)
	var opening := growth(state, shackle) / SHACKLE_GROWTH_STEP
	if opening > 0:
		rules._log(state, "relic", {"id": shackle})
		rules._give_status(state, state.player, "strength", opening)

# Second Skin: the Block that outlasted the enemies' turn bursts above the limit, before the draw.
static func turn_start(rules, state: Dictionary) -> void:
	var id := _held(state, SKIN)
	if id.is_empty() or state.result != null:
		return
	var burst: int = int(state.player.block) - SKIN_LIMIT
	if burst <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
		return
	state.player.block = SKIN_LIMIT
	var damage := burst * skin_strength(state, id)
	rules._log(state, "relic", {"id": id})
	_grow(rules, state, id, burst)
	rules._hit_all(state, damage)

static func after_draw(_rules, _state: Dictionary) -> void:
	pass

# The card's cost is already taken, so Energy below 0 is what the hero lacked: pay it in HP.
static func card_played(rules, state: Dictionary, _card: Dictionary) -> void:
	var id := _held(state, BLOOD)
	if id.is_empty() or int(state.energy) >= 0:
		return
	var missing: int = -int(state.energy)
	state.energy = 0
	var price := missing * blood_rate(state, id)
	var before: int = state.player.hp
	rules._log(state, "relic", {"id": id})
	rules._damage(state, state.player, price, -1, true)
	_grow(rules, state, id, before - int(state.player.hp))

static func card_resolved(_rules, _state: Dictionary, _card: Dictionary, _instance: Dictionary) -> void:
	pass

static func hit_bonus(_rules, state: Dictionary) -> int:
	if _held(state, GILDED).is_empty():
		return 0
	return gold_held(state) / GILDED_GOLD_PER_DAMAGE

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(rules, state: Dictionary, enemy: Dictionary, _index: int) -> void:
	var id := _held(state, GILDED)
	if id.is_empty():
		return
	var gold: int = int(enemy.maxHp) * gilded_share(state, id) / 100
	if gold <= 0:
		return
	rules._log(state, "relic", {"id": id})
	state["bossGold"] = int(state.get("bossGold", 0)) + gold
	rules._log(state, "boss_gold", {"id": id, "amount": gold})
	_grow(rules, state, id, gold)

static func player_hit(_rules, _state: Dictionary, _loss: int, _absorbed: int, _source: String) -> void:
	pass

static func turn_end(_rules, _state: Dictionary) -> void:
	pass
