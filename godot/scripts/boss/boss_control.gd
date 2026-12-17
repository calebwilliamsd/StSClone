extends RefCounted
# Control boss relics (version 141): four relics any hero can take after an act's boss. Each takes the fight
# out of the enemies' hands and reads a run-long counter (state.bossGrowth[id]) that only climbs, so a relic
# taken after the first boss is far stronger by the last act.
#   Puppet Strings: the enemy that means to hit hardest strikes the enemy with the most HP instead. Strings add puppets.
#   Soul Exchange: a hit that drops you to a quarter HP trades HP percentages with the healthiest enemy. Souls add trades.
#   Doom Clock: every few turns every enemy dies, or loses half its HP in a boss fight. Winds make it strike sooner.
#   Thief's Gauntlet: each enemy that dies leaves its intent in your hand as a free card. Trophies make them stronger.
# The helpers below repeat boss_relics.gd's small ones, since that script preloads this one.

const Characters = preload("res://scripts/characters.gd")
const Campaign = preload("res://scripts/campaign.gd")

const PUPPET_STRINGS := "boss_puppet_strings"
const SOUL_EXCHANGE := "boss_soul_exchange"
const DOOM_CLOCK := "boss_doom_clock"
const THIEFS_GAUNTLET := "boss_thiefs_gauntlet"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [PUPPET_STRINGS, SOUL_EXCHANGE, DOOM_CLOCK, THIEFS_GAUNTLET]

# Puppet Strings: one puppet each turn, plus one for every this many Strings.
const STRINGS_PER_PUPPET := 10
# Soul Exchange: one trade per fight, plus one for every this many Souls.
const SOULS_PER_TRADE := 3
# Doom Clock strikes every Nth turn. N starts here, drops by 1 per this many Winds, and stops at the floor.
const DOOM_START := 7
const WINDS_PER_STEP := 10
const DOOM_FLOOR := 3
# Thief's Gauntlet: stolen cards are a quarter stronger for every this many Trophies.
const TROPHIES_PER_STEP := 5
const TROPHY_PERCENT := 25
# A stolen card's own definition rides on its card instance ("bossCard"). Its "card" is a fight-only base,
# so the engine's pile checks (upgrades, exhaust, fight-only) read sensible values.
const STOLEN_BASE := "dross"
const HAND_LIMIT := 10
# Enemy statuses a stolen debuff can spread, and enemy moves that give the hero a status of another name.
const SPREADABLE := ["weak", "vulnerable", "poison", "scorch"]
const MOVE_STATUS := {"sear": "scorch"}
const GUARD_MOVES := ["block", "brace", "pour_mantle", "ward_ally", "muster", "pilfer"]

static func relics() -> Dictionary:
	return {
		"puppetStrings": {"name": "Puppet Strings", "rule": PUPPET_STRINGS,
			"description": "Each turn, the enemy that means to hit hardest is your puppet: its attacks strike the enemy with the most HP instead of you, or itself if alone. Each puppeted attack adds a String, and every 10 Strings puppet one more enemy each turn."},
		"soulExchange": {"name": "Soul Exchange", "rule": SOUL_EXCHANGE,
			"description": "Once per fight, when a hit leaves you at 25% HP or less, even a killing blow, you and the healthiest enemy trade HP percentages. Each trade adds a Soul, and every 3 Souls give one more trade per fight."},
		"doomClock": {"name": "Doom Clock", "rule": DOOM_CLOCK,
			"description": "At the end of every 7th turn of a fight the clock strikes: every enemy dies, or in a boss fight loses half its HP. Each turn you end adds a Wind, and every 10 Winds make it strike a turn sooner, down to every 3rd turn."},
		"thiefsGauntlet": {"name": "Thief's Gauntlet", "rule": THIEFS_GAUNTLET,
			"description": "When an enemy dies, its intent becomes a free card in your hand that does it for you: attacks and debuffs hit every enemy, Block and Strength are yours. Each theft adds a Trophy, and every 5 Trophies make stolen cards 25% stronger."},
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

# Flashes the relic and puts a line in the fight's log.
static func _note(rules, state: Dictionary, id: String, text: String) -> void:
	rules._log(state, "relic", {"id": id})
	rules._alchemy_note(state, id, text)

# ---- Payoffs, read from the counters ----

static func puppet_count(state: Dictionary, id: String) -> int:
	return 1 + _growth(state, id) / STRINGS_PER_PUPPET

static func soul_trades(state: Dictionary, id: String) -> int:
	return 1 + _growth(state, id) / SOULS_PER_TRADE

static func doom_period(state: Dictionary, id: String) -> int:
	return maxi(DOOM_FLOOR, DOOM_START - _growth(state, id) / WINDS_PER_STEP)

static func theft_percent(state: Dictionary, id: String) -> int:
	return 100 + TROPHY_PERCENT * (_growth(state, id) / TROPHIES_PER_STEP)

# Every act's boss fights and the Underworks.
static func boss_encounters() -> Array:
	var ids := [Campaign.TRIAL_ENCOUNTER]
	for act in Campaign.ACTS:
		for boss in act.bosses:
			ids.append(boss.id)
	return ids

static func is_boss_fight(state: Dictionary) -> bool:
	return str(state.get("encounter", "")) in boss_encounters()

# ---- Hooks ----

static func fight_start(_rules, state: Dictionary) -> void:
	if not _held(state, SOUL_EXCHANGE).is_empty():
		state["soulTrades"] = 0
	var clock := _held(state, DOOM_CLOCK)
	if not clock.is_empty():
		# The turn the clock strikes next. Winds gained mid-fight shorten the wait after that strike.
		state["doomTurn"] = doom_period(state, clock)

static func turn_start(_rules, _state: Dictionary) -> void:
	pass

# After the draw, so the puppet is chosen from the intents the hero sees.
static func after_draw(rules, state: Dictionary) -> void:
	if state.result != null:
		return
	_pull_strings(rules, state)
	var clock := _held(state, DOOM_CLOCK)
	if not clock.is_empty() and state.has("doomTurn"):
		var at: int = int(state.doomTurn)
		rules._alchemy_note(state, clock, "The Doom Clock strikes at the end of this turn" if at <= int(state.turn) \
			else "The Doom Clock strikes at the end of turn %d (%d turns left)" % [at, at - int(state.turn) + 1])

static func card_played(_rules, _state: Dictionary, _card: Dictionary) -> void:
	pass

static func card_resolved(_rules, _state: Dictionary, _card: Dictionary, _instance: Dictionary) -> void:
	pass

static func hit_bonus(_rules, _state: Dictionary) -> int:
	return 0

static func enemy_hit(_rules, _state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	pass

static func enemy_died(rules, state: Dictionary, enemy: Dictionary, index: int) -> void:
	_steal(rules, state, enemy, index)

static func player_hit(rules, state: Dictionary, loss: int, _absorbed: int, _source: String) -> void:
	if loss > 0:
		_soul_exchange(rules, state)

static func turn_end(rules, state: Dictionary) -> void:
	if state.result != null or state.player.hp <= 0:
		return
	_doom_clock(rules, state)
	# Puppets that fell this turn are replaced, then every puppet about to attack adds a String.
	_pull_strings(rules, state, true)

# ---- The rules themselves ----

# Puppet Strings: the living enemies that mean to hit hardest turn their attacks on the enemy with the most HP.
# The engine's Turncoat does the redirecting, and clears it when the hero's next turn starts.
static func _pull_strings(rules, state: Dictionary, ending := false) -> void:
	var strings := _held(state, PUPPET_STRINGS)
	if strings.is_empty():
		return
	var puppets: Array = state.get("puppets", []).filter(func(index): return state.enemies[index].hp > 0) if ending else []
	while puppets.size() < puppet_count(state, strings):
		var pick := -1
		var heaviest := 0
		for index in range(state.enemies.size()):
			var foe: Dictionary = state.enemies[index]
			if foe.hp <= 0 or foe.get("turncoat", false) or index in puppets:
				continue
			var hit: int = rules.intended_damage(state, index)
			if hit > heaviest:
				heaviest = hit
				pick = index
		if pick < 0:
			break
		puppets.append(pick)
		state.enemies[pick]["turncoat"] = true
		_note(rules, state, strings, "%s is your puppet this turn" % state.enemies[pick].name)
	state["puppets"] = puppets
	if ending:
		_grow(rules, state, strings, puppets.filter(func(index): return rules.intended_damage(state, index) > 0).size())

# Soul Exchange: a hit that leaves the hero at a quarter HP or less trades HP shares with the healthiest enemy.
static func _soul_exchange(rules, state: Dictionary) -> void:
	var soul := _held(state, SOUL_EXCHANGE)
	if soul.is_empty() or state.result != null or not state.has("soulTrades"):
		return
	var player: Dictionary = state.player
	var top := int(player.maxHp)
	if int(player.hp) * 4 > top or int(state.soulTrades) >= soul_trades(state, soul):
		return
	var healthiest := -1
	for index in range(state.enemies.size()):
		var foe: Dictionary = state.enemies[index]
		if foe.hp <= 0:
			continue
		if healthiest < 0 or int(foe.hp) * int(state.enemies[healthiest].maxHp) > int(state.enemies[healthiest].hp) * int(foe.maxHp):
			healthiest = index
	if healthiest < 0:
		return
	var target: Dictionary = state.enemies[healthiest]
	# Only a trade that helps: the enemy must be healthier, by share, than the hero is now.
	if int(target.hp) * top <= int(player.hp) * int(target.maxHp):
		return
	state.soulTrades = int(state.soulTrades) + 1
	var hero_hp: int = clampi((top * int(target.hp)) / int(target.maxHp), 1, top)
	var foe_hp: int = (int(target.maxHp) * int(player.hp)) / top
	_note(rules, state, soul, "You and %s trade HP" % target.name)
	player.hp = hero_hp
	_grow(rules, state, soul)
	rules._damage(state, target, int(target.hp) - foe_hp, healthiest, true, player.name)

# Doom Clock: on its turn every enemy falls, or in a boss fight every enemy loses half its HP. Every turn winds it.
static func _doom_clock(rules, state: Dictionary) -> void:
	var clock := _held(state, DOOM_CLOCK)
	if clock.is_empty() or not state.has("doomTurn"):
		return
	if int(state.turn) >= int(state.doomTurn):
		var boss := is_boss_fight(state)
		_note(rules, state, clock, "The Doom Clock strikes" + (": every enemy loses half its HP" if boss else ""))
		for index in range(state.enemies.size()):
			var foe: Dictionary = state.enemies[index]
			if foe.hp <= 0 or state.player.hp <= 0:
				continue
			rules._damage(state, foe, int(foe.hp) / 2 if boss else int(foe.hp), index, true, state.player.name)
		state.doomTurn = int(state.turn) + doom_period(state, clock)
	_grow(rules, state, clock)

# Thief's Gauntlet: the fallen enemy's intent becomes a free, fight-only card for the hero.
static func _steal(rules, state: Dictionary, enemy: Dictionary, index: int) -> void:
	var gauntlet := _held(state, THIEFS_GAUNTLET)
	if gauntlet.is_empty() or state.player.hp <= 0:
		return
	var card := stolen_card(rules, state, enemy, index, theft_percent(state, gauntlet))
	_grow(rules, state, gauntlet)
	var item: Dictionary = rules._add_card(state, STOLEN_BASE)
	item["bossCard"] = card
	var pile: Array = state.piles.hand if state.piles.hand.size() < HAND_LIMIT else state.piles.discard
	pile.append(item)
	_note(rules, state, gauntlet, "Stole %s from %s" % [card.name, enemy.name])

static func _scaled(amount: int, percent: int) -> int:
	return maxi(1, (amount * percent + 99) / 100)

# The card a fallen enemy's intent becomes, at the given strength in percent.
static func stolen_card(rules, state: Dictionary, enemy: Dictionary, index: int, percent: int) -> Dictionary:
	var move: Dictionary = rules._enemy_move(state, index)
	var kind := str(move.get("kind", ""))
	var amount := int(move.get("amount", 0))
	var status := str(MOVE_STATUS.get(kind, kind))
	var title := "Stolen Breath"
	var type := "skill"
	var effects := []
	if kind in rules.ATTACK_MOVES and amount + int(enemy.status.strength) > 0:
		title = "Stolen Blow"
		type = "attack"
		var hit := {"kind": "area", "amount": _scaled(amount + int(enemy.status.strength), percent)}
		if int(move.get("hits", 1)) > 1:
			hit["hits"] = int(move.hits)
		effects = [hit]
	elif kind in GUARD_MOVES and amount > 0:
		title = "Stolen Guard"
		effects = [{"kind": "block", "amount": _scaled(amount, percent)}]
	elif kind == "strength" and amount > 0:
		title = "Stolen Fury"
		effects = [{"kind": "status", "target": "self", "status": "strength", "amount": _scaled(amount, percent)}]
	elif status in SPREADABLE and amount > 0:
		title = "Stolen Hex"
		effects = [{"kind": "area_status", "status": status, "amount": _scaled(amount, percent)}]
	elif kind == "siphon" and amount > 0:
		title = "Stolen Spark"
		effects = [{"kind": "energy", "amount": _scaled(amount, percent)}]
	else:
		# A move with nothing to copy (a lull, a fuse, a recovery) becomes a fresh draw.
		effects = [{"kind": "draw", "amount": _scaled(maxi(2, amount), percent)}]
	return {"name": title, "type": type, "rarity": "common", "cost": 0, "exhaust": true, "combat_only": true,
		"unfusable": true, "character": Characters.NEUTRAL, "stolen_from": str(enemy.name), "effects": effects}
