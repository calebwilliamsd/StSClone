extends RefCounted
# Damage boss relics (version 141). Every boss relic works for every hero; each bends how damage moves
# through a fight and reads a run-long counter (state.bossGrowth[id]) that only climbs.
#   Forked Prism: each Attack hit also strikes every other enemy for a share of it; a lone enemy takes the share
#     on top. Forked strikes grow the share, with no limit.
#   Lingering Peal: damage past a kill carries on to the next enemy, and past the fight's last kill into the next
#     fight's first enemy. Overkill carried makes it carry more.
#   Pact of Doubling: all damage is doubled, dealt and taken. Each fight won trims what you take back to normal,
#     then makes what you deal grow past double.
#   Gorging Banner: HP your Attacks take from enemies heals you, and healing past full becomes Block. HP drunk
#     makes each Attack hit give Block too.
# combat_rules._damage calls damage_scale (through boss_relics.gd) before any damage lands.
# The helpers below repeat boss_relics.gd's small ones, since that script preloads this one.

const Characters = preload("res://scripts/characters.gd")

const FORKED_PRISM := "boss_forked_prism"
const LINGERING_PEAL := "boss_lingering_peal"
const PACT_OF_DOUBLING := "boss_pact_of_doubling"
const GORGING_BANNER := "boss_gorging_banner"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [FORKED_PRISM, LINGERING_PEAL, PACT_OF_DOUBLING, GORGING_BANNER]

# Forked Prism: the fork starts at half the hit and rises 10 points per 30 forked strikes, without a cap.
const PRISM_SHARE := 50
const PRISM_STEP := 10
const PRISM_STRIKES_PER_STEP := 30
# Lingering Peal: overkill carries in full, plus 25% per 40 overkill carried.
const PEAL_STEP := 25
const PEAL_OVERKILL_PER_STEP := 40
# Pact of Doubling: both sides deal double. Each win takes 10 points off what you take, down to normal;
# wins past that add 10 points to what you deal.
const PACT_DOUBLE := 200
const PACT_STEP := 10
const PACT_WINS_TO_NORMAL := 10
# Gorging Banner: each Attack hit gives 1 Block per 50 HP drunk.
const BANNER_HP_PER_BLOCK := 50

static func relics() -> Dictionary:
	return {
		"forkedPrism": {"name": "Forked Prism", "rule": FORKED_PRISM,
			"description": "Each Attack hit also strikes every other enemy for half its damage, or adds that half to the hit when the enemy stands alone. Every 30 forked strikes raise the share by 10%, with no limit."},
		"lingeringPeal": {"name": "Lingering Peal", "rule": LINGERING_PEAL,
			"description": "Damage past what kills an enemy carries on to the next enemy, and past the last kill into the first enemy of your next fight. Every 40 overkill carried makes it carry 25% more."},
		"pactOfDoubling": {"name": "Pact of Doubling", "rule": PACT_OF_DOUBLING,
			"description": "All damage in a fight is doubled, to enemies and to you. Each fight won takes 10% off the damage you take until it is normal, then adds 10% to the damage you deal."},
		"gorgingBanner": {"name": "Gorging Banner", "rule": GORGING_BANNER,
			"description": "HP your Attacks take from enemies heals you, and healing past full HP becomes Block. Every 50 HP drunk this way makes each Attack hit give 1 more Block."},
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

static func _remember(state: Dictionary, id: String, value: Variant) -> void:
	if not state.has("bossMemory"):
		state["bossMemory"] = {}
	state.bossMemory[id] = value

# Damage this group's relics make themselves (forks, carried overkill, the banked peal) is not doubled or
# forked again: it was worked out from damage that already was.
static func _derived_damage(rules, state: Dictionary, enemy: Dictionary, amount: int, index: int) -> void:
	state["bossDerived"] = int(state.get("bossDerived", 0)) + 1
	rules._damage(state, enemy, amount, index, false, state.player.name)
	state.bossDerived = int(state.bossDerived) - 1

# ---- Payoffs, read from the counters ----

static func prism_share(state: Dictionary, id: String) -> int:
	return PRISM_SHARE + PRISM_STEP * (_growth(state, id) / PRISM_STRIKES_PER_STEP)

static func peal_percent(state: Dictionary, id: String) -> int:
	return 100 + PEAL_STEP * (_growth(state, id) / PEAL_OVERKILL_PER_STEP)

# What the hero's damage and the damage the hero takes are multiplied by, in percent.
static func pact_dealt(state: Dictionary, id: String) -> int:
	return PACT_DOUBLE + PACT_STEP * maxi(0, _growth(state, id) - PACT_WINS_TO_NORMAL)

static func pact_taken(state: Dictionary, id: String) -> int:
	return maxi(100, PACT_DOUBLE - PACT_STEP * _growth(state, id))

static func banner_block(state: Dictionary, id: String) -> int:
	return _growth(state, id) / BANNER_HP_PER_BLOCK

# ---- Hooks ----

static func fight_start(_rules, _state: Dictionary) -> void:
	pass

# Lingering Peal: on the fight's first turn, the overkill banked last fight lands on the first enemy.
static func turn_start(rules, state: Dictionary) -> void:
	var peal := _held(state, LINGERING_PEAL)
	if peal.is_empty() or int(state.turn) != 1 or state.result != null:
		return
	var banked := int(state.get("bossMemory", {}).get(peal, 0))
	if banked <= 0:
		return
	# The bank is kept at 0 rather than dropped, so the run still saves the emptied bank.
	_remember(state, peal, 0)
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		if enemy.hp > 0:
			rules._log(state, "relic", {"id": peal})
			_derived_damage(rules, state, enemy, banked, index)
			return

static func after_draw(_rules, _state: Dictionary) -> void:
	pass

static func card_played(_rules, _state: Dictionary, _card: Dictionary) -> void:
	pass

static func card_resolved(_rules, _state: Dictionary, _card: Dictionary, _instance: Dictionary) -> void:
	pass

# Called once for each hero Attack hit, just before it lands: marks the next damage as that hit.
static func hit_bonus(_rules, state: Dictionary) -> int:
	if not _held(state, FORKED_PRISM).is_empty() or not _held(state, GORGING_BANNER).is_empty():
		state["bossAttackHit"] = true
	return 0

# Before any damage lands. Returns the damage to deal.
static func damage_scale(rules, state: Dictionary, defender: Dictionary, amount: int, target_index: int,
		bypass_block: bool, source: String, burning: String) -> int:
	var attack: bool = state.get("bossAttackHit", false)
	state.erase("bossAttackHit")
	if amount <= 0 or int(defender.hp) <= 0 or not state.has("player"):
		return amount
	var hero: Dictionary = state.player
	var to_hero := is_same(defender, hero)
	var from_hero: bool = target_index >= 0 and source == hero.name
	if int(state.get("bossDerived", 0)) == 0:
		var pact := _held(state, PACT_OF_DOUBLING)
		if not pact.is_empty() and (to_hero or target_index >= 0):
			var percent := pact_taken(state, pact) if to_hero else pact_dealt(state, pact)
			amount = amount * percent / 100
		if attack and from_hero:
			amount = _fork(rules, state, amount, target_index)
			if not _held(state, GORGING_BANNER).is_empty():
				state["bossLeech"] = target_index
	# Lingering Peal: note how far past the kill this damage reaches, for enemy_died.
	var peal := _held(state, LINGERING_PEAL)
	if not peal.is_empty() and target_index >= 0 and (source == hero.name or not burning.is_empty()):
		var excess := _overkill(defender, amount, bypass_block)
		if not state.has("bossOverkill"):
			state["bossOverkill"] = {}
		if excess > 0:
			state.bossOverkill[target_index] = excess
		else:
			state.bossOverkill.erase(target_index)
	return amount

static func enemy_hit(rules, state: Dictionary, _enemy: Dictionary, index: int, loss: int) -> void:
	if int(state.get("bossLeech", -1)) == index:
		state.erase("bossLeech")
		_gorge(rules, state, loss)
	var fork: Dictionary = state.get("bossFork", {})
	if not fork.is_empty() and int(fork.index) == index:
		state.erase("bossFork")
		var prism := _held(state, FORKED_PRISM)
		rules._log(state, "relic", {"id": prism})
		var struck := 0
		for other_index in range(state.enemies.size()):
			var other: Dictionary = state.enemies[other_index]
			if other_index != index and other.hp > 0 and state.player.hp > 0:
				_derived_damage(rules, state, other, int(fork.amount), other_index)
				struck += 1
		_grow(rules, state, prism, struck)

static func enemy_died(rules, state: Dictionary, _enemy: Dictionary, index: int) -> void:
	var pact := _held(state, PACT_OF_DOUBLING)
	if not pact.is_empty() and not state.get("bossPactWon", false) and state.player.hp > 0 \
			and state.enemies.all(func(foe): return foe.hp <= 0):
		# The last enemy fell: the fight is won.
		state["bossPactWon"] = true
		_grow(rules, state, pact)
	_carry_overkill(rules, state, index)

static func player_hit(_rules, _state: Dictionary, _loss: int, _absorbed: int, _source: String) -> void:
	pass

static func turn_end(_rules, state: Dictionary) -> void:
	state.erase("bossOverkill")

# ---- The rules themselves ----

# Forked Prism: sets up the fork for every other living enemy, or adds it to a hit on a lone enemy.
static func _fork(rules, state: Dictionary, amount: int, target_index: int) -> int:
	var prism := _held(state, FORKED_PRISM)
	if prism.is_empty():
		return amount
	var share := amount * prism_share(state, prism) / 100
	if share <= 0:
		return amount
	var alone := true
	for other_index in range(state.enemies.size()):
		if other_index != target_index and state.enemies[other_index].hp > 0:
			alone = false
	if alone:
		rules._log(state, "relic", {"id": prism})
		_grow(rules, state, prism)
		return amount + share
	state["bossFork"] = {"index": target_index, "amount": share}
	return amount

# The damage that would be left over if this blow kills the enemy, after Shell, Glaze and Block, or 0.
static func _overkill(enemy: Dictionary, amount: int, bypass_block: bool) -> int:
	var landing := amount
	if not bypass_block and enemy.has("shell") and landing > int(enemy.shell):
		landing = int(enemy.shell)
	if not bypass_block and enemy.has("glaze") and int(enemy.glaze.layers) > 0:
		landing -= mini(landing, int(enemy.glaze.absorb))
	if not bypass_block:
		landing -= mini(landing, int(enemy.block))
	return maxi(0, landing - int(enemy.hp))

# Lingering Peal: the overkill from this kill goes on to the next living enemy, or into the bank for next fight.
static func _carry_overkill(rules, state: Dictionary, index: int) -> void:
	var peal := _held(state, LINGERING_PEAL)
	if peal.is_empty() or not state.has("bossOverkill"):
		return
	var excess := int(state.bossOverkill.get(index, 0))
	state.bossOverkill.erase(index)
	if excess <= 0 or state.player.hp <= 0:
		return
	var carried := excess * peal_percent(state, peal) / 100
	_grow(rules, state, peal, excess)
	rules._log(state, "relic", {"id": peal})
	var count: int = state.enemies.size()
	for step in range(1, count):
		var next := (index + step) % count
		var enemy: Dictionary = state.enemies[next]
		if enemy.hp > 0:
			_derived_damage(rules, state, enemy, carried, next)
			return
	var banked := int(state.get("bossMemory", {}).get(peal, 0)) + carried
	_remember(state, peal, banked)
	rules._log(state, "boss_bank", {"id": peal, "amount": carried, "total": banked})

# Gorging Banner: the HP an Attack hit took heals the hero; what full HP cannot hold, and the banner's own
# Block per hit, become Block.
static func _gorge(rules, state: Dictionary, loss: int) -> void:
	var banner := _held(state, GORGING_BANNER)
	var hero: Dictionary = state.player
	if banner.is_empty() or hero.hp <= 0:
		return
	var per_hit := banner_block(state, banner)
	if loss <= 0 and per_hit <= 0:
		return
	rules._log(state, "relic", {"id": banner})
	var healed := mini(loss, int(hero.maxHp) - int(hero.hp))
	if healed > 0:
		hero.hp += healed
		rules._log(state, "heal", {"actor": hero.name, "amount": healed})
	if loss - healed + per_hit > 0:
		rules._gain_block(state, hero, loss - healed + per_hit)
	_grow(rules, state, banner, loss)
