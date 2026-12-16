extends RefCounted
# The Glasswright's boss relics (version 141), built around the Crucible. Each one changes how the
# furnace works for the whole fight and grows a run-long counter (state.bossGrowth[id]):
#   Runaway Kiln   - every card you play adds 1 Heat; each vent adds a blast that grows with every vent.
#   Gaffer's Bench - you may Fuse every turn, the first Fuse each turn free; fused cards grow with every Fuse.
#   Cinder Edge    - your hits deal extra damage equal to your Heat; ending turns hot raises that share.
#   Chancel Glass  - the furnace takes a missing tint each turn; full-furnace turns deepen every tint bonus.
# Each hook checks that the relic's rule is held before acting.

const Characters = preload("res://scripts/characters.gd")

const RUNAWAY_KILN := "boss_runaway_kiln"
const GAFFERS_BENCH := "boss_gaffers_bench"
const CINDER_EDGE := "boss_cinder_edge"
const CHANCEL_GLASS := "boss_chancel_glass"
# The rule name of every boss relic in this file, matching each relic's "rule".
const RULES := [RUNAWAY_KILN, GAFFERS_BENCH, CINDER_EDGE, CHANCEL_GLASS]

# Runaway Kiln: Heat each card adds, and the vent blast per vent counted this run.
const KILN_HEAT := 1
const KILN_BLAST_PER_VENT := 1
# Gaffer's Bench: Fuses this run per point of fused damage and Block.
const BENCH_FUSES_PER_POINT := 2
# Cinder Edge: Heat needed at turn end to grow, and the growth that adds one more Heat's worth (10% each).
const EDGE_HOT_TURN := 5
const EDGE_GROWTH_PER_STEP := 10
# Chancel Glass: full-furnace turns this run per extra step of every tint bonus.
const CHANCEL_TURNS_PER_DEPTH := 5
const TINT_ORDER := ["red", "blue", "gold"]

static func relics() -> Dictionary:
	return {
		"runawayKiln": {"name": "Runaway Kiln", "rule": RUNAWAY_KILN, "character": Characters.GLASSWRIGHT,
			"description": "Every card you play adds 1 Heat to the Crucible. Each time it vents, it also deals 1 damage to all enemies for every vent this run."},
		"gaffersBench": {"name": "Gaffer's Bench", "rule": GAFFERS_BENCH, "character": Characters.GLASSWRIGHT,
			"description": "You can Fuse every turn, and your first Fuse each turn is free. For every 2 Fuses this run, fused cards deal 1 more damage per hit and give 1 Block when played."},
		"cinderEdge": {"name": "Cinder Edge", "rule": CINDER_EDGE, "character": Characters.GLASSWRIGHT,
			"description": "Your hits deal extra damage equal to your Heat. Each turn you end with 5 or more Heat adds 10% to that bonus for the rest of the run."},
		"chancelGlass": {"name": "Chancel Glass", "rule": CHANCEL_GLASS, "character": Characters.GLASSWRIGHT,
			"description": "Each turn the furnace takes the first tint it lacks: red, blue, then gold. Every 5 turns this run that start with all three tints raise every tint bonus by its base amount."},
	}

# --- Helpers (boss_relics.gd preloads this file, so its helpers are copied here) ---

static func _held(state: Dictionary, rule: String) -> String:
	return str(state.get("rules", {}).get(rule, ""))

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
	return RULES.any(func(rule): return not _held(state, rule).is_empty())

# This fight's notes for the Glasswright's boss relics: vents and Fuses already counted, blast damage
# owed, whether the card being played is fused, and how much tint depth Chancel Glass has added.
static func _notes(state: Dictionary) -> Dictionary:
	if not state.has("bossGlass"):
		var crucible: Dictionary = state.get("crucible", {})
		state["bossGlass"] = {"vents": int(crucible.get("vents", 0)), "fused": int(crucible.get("fused", 0)),
			"owed": 0, "fusedPlay": false, "depth": 0}
	return state.bossGlass

# Counts vents and Fuses made since last checked. Runaway Kiln grows per vent and owes its blast;
# Gaffer's Bench grows per Fuse.
static func _count(rules, state: Dictionary) -> void:
	if not state.has("crucible"):
		return
	var notes := _notes(state)
	var crucible: Dictionary = state.crucible
	var kiln := _held(state, RUNAWAY_KILN)
	while int(crucible.vents) > int(notes.vents):
		notes.vents = int(notes.vents) + 1
		if not kiln.is_empty():
			_grow(rules, state, kiln)
			notes.owed = int(notes.owed) + KILN_BLAST_PER_VENT * _growth(state, kiln)
	if int(crucible.fused) > int(notes.fused):
		_grow(rules, state, _held(state, GAFFERS_BENCH), int(crucible.fused) - int(notes.fused))
		notes.fused = int(crucible.fused)

# Runaway Kiln's blast lands right after the vent. Mid-resolution it joins the action queue, so it never
# strikes inside another hit's damage step; outside resolution it lands at once.
static func _pay_blast(rules, state: Dictionary) -> void:
	var notes := _notes(state)
	var owed := int(notes.owed)
	var kiln := _held(state, RUNAWAY_KILN)
	if owed <= 0 or kiln.is_empty():
		return
	notes.owed = 0
	if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
		return
	rules._log(state, "relic", {"id": kiln})
	if state.get("resolving", false):
		state.actionQueue.append({"type": "item_effect", "source": kiln, "effect": {"kind": "blast", "amount": owed}, "target": -1})
	else:
		rules._hit_all(state, owed)

static func _bench_bonus(state: Dictionary) -> int:
	var bench := _held(state, GAFFERS_BENCH)
	return 0 if bench.is_empty() else _growth(state, bench) / BENCH_FUSES_PER_POINT

# Chancel Glass keeps the furnace's depth in step with its counter, even as it grows mid-fight.
static func _deepen(rules, state: Dictionary) -> void:
	var chancel := _held(state, CHANCEL_GLASS)
	if chancel.is_empty() or not state.has("crucible"):
		return
	var notes := _notes(state)
	var depth := _growth(state, chancel) / CHANCEL_TURNS_PER_DEPTH
	if depth > int(notes.depth):
		state.crucible.deep = int(state.crucible.deep) + depth - int(notes.depth)
		notes.depth = depth
		rules._log(state, "crucible_mod", {"actor": state.player.name, "mod": "deep", "amount": state.crucible.deep})

# --- Hooks ---

static func fight_start(rules, state: Dictionary) -> void:
	if not _any_held(state):
		return
	_notes(state)
	_deepen(rules, state)

static func turn_start(rules, state: Dictionary) -> void:
	if not _any_held(state):
		return
	_notes(state).fusedPlay = false
	# Ember Bed's Heat at turn start can vent just before this hook.
	_count(rules, state)
	_pay_blast(rules, state)
	if not state.has("crucible") or state.player.hp <= 0:
		return
	var crucible: Dictionary = state.crucible
	if not _held(state, GAFFERS_BENCH).is_empty():
		crucible.fuses = maxi(int(crucible.fuses), 1)
		crucible.free = maxi(int(crucible.free), 1)
	var chancel := _held(state, CHANCEL_GLASS)
	if not chancel.is_empty():
		var missing: Array = TINT_ORDER.filter(func(tint): return not crucible.seen.has(tint))
		if not missing.is_empty():
			rules._log(state, "relic", {"id": chancel})
			rules._set_tint(state, missing[0])
		if rules.crucible_tints(crucible) >= TINT_ORDER.size():
			_grow(rules, state, chancel)
			_deepen(rules, state)

static func card_played(rules, state: Dictionary, card: Dictionary) -> void:
	if not _any_held(state):
		return
	var notes := _notes(state)
	_count(rules, state)
	notes.fusedPlay = bool(card.get("fused", false)) and not _held(state, GAFFERS_BENCH).is_empty()
	var guard := _bench_bonus(state) if notes.fusedPlay else 0
	if guard > 0 and state.player.hp > 0:
		rules._log(state, "relic", {"id": _held(state, GAFFERS_BENCH)})
		rules._gain_block(state, state.player, guard)
	if not _held(state, RUNAWAY_KILN).is_empty() and state.player.has("heat") and state.player.hp > 0:
		rules._gain_heat(state, KILN_HEAT)
		_count(rules, state)
	_pay_blast(rules, state)

# True while a card's effects are the latest thing to happen, so a potion thrown after a fused card
# does not borrow its bonus.
static func _in_card(state: Dictionary) -> bool:
	var events: Array = state.get("events", [])
	for index in range(events.size() - 1, -1, -1):
		var kind: String = events[index].kind
		if kind == "play":
			return true
		if kind in ["potion", "turn"]:
			return false
	return false

static func hit_bonus(_rules, state: Dictionary) -> int:
	if not _any_held(state):
		return 0
	var bonus := 0
	if _notes(state).fusedPlay and _in_card(state):
		bonus += _bench_bonus(state)
	var edge := _held(state, CINDER_EDGE)
	if not edge.is_empty():
		var heat := int(state.player.get("heat", 0))
		bonus += heat + heat * _growth(state, edge) / EDGE_GROWTH_PER_STEP
	return bonus

static func enemy_hit(rules, state: Dictionary, _enemy: Dictionary, _index: int, _loss: int) -> void:
	if not _any_held(state):
		return
	_count(rules, state)
	# Outside resolution this hit is still inside its own damage step, so the blast waits for the next hook.
	if state.get("resolving", false):
		_pay_blast(rules, state)

static func enemy_died(_rules, _state: Dictionary, _enemy: Dictionary, _index: int) -> void:
	pass

static func turn_end(rules, state: Dictionary) -> void:
	if not _any_held(state):
		return
	_notes(state).fusedPlay = false
	_count(rules, state)
	_pay_blast(rules, state)
	var edge := _held(state, CINDER_EDGE)
	if not edge.is_empty() and int(state.player.get("heat", 0)) >= EDGE_HOT_TURN and state.player.hp > 0:
		_grow(rules, state, edge)
