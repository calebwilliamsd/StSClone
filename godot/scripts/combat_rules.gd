class_name CombatRules
extends RefCounted

# Authoritative combat simulation, independent of nodes, input and rendering.
# Timing contract for implemented actions:
# - A play spends energy and logs first. Its finite effect list is copied to a FIFO
#   queue, resolved in card order, then the card moves to its destination. Victory
#   is checked after the card moves; lethal self-loss drops queued later effects.
# - End turn moves hand cards, then enemies act left to right. Each enemy clears
#   Block, takes Poison, checks for a terminal result, resolves one queued move,
#   ticks durations, advances intent, and checks the result again.
# - A dispatch drains the queue synchronously before another command is legal.
# - After a played card moves to Exhaust, the first-exhaust relic resolves
#   before active Exhaust powers. A potion consumes its slot, logs use, then
#   queues its listed effects in order. Both finish before another command.
# No arbitrary action cap is imposed on separate player-controlled commands.
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const RefitRelics = preload("res://scripts/refit_relics.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const EnemyTraits = preload("res://scripts/enemy_traits.gd")
const HAND_LIMIT := 10
const START_ENERGY := 3
const MAX_SIPHON := 2
const TURN_DRAW := 5
const SPLINTER := "copperSplinter"
const MOTE := "mothMote"
const SHARD := "glassShard"
const UINT32_MASK := 0xffffffff
const DURATION_STATUSES := ["weak", "vulnerable"]
const ATTACK_MOVES := ["attack", "charged_attack", "return_stroke", "backpressure", "aftertone", "sounding", "verdict", "undertow", "gatefall", "hot_rivet", "slag_cast", "echo", "requiem", "leech", "detonate", "pack"]
const VERDICT_EVIDENCE := {"attack": 1, "skill": 2}
const FULL_VERDICT_EVIDENCE := 3
const CARD_EFFECTS := ["bell", "crucible", "orrery", "chrysalis", "attack", "attack_guard", "attack_poison", "attack_own_block", "area", "block", "block_exhaust", "strip_block",
	"draw", "energy", "selfLoss", "heal", "status", "create", "heat", "temper", "quench", "follow", "omen", "unseal", "rechart",
	"retain_guard", "area_energy", "area_status", "return_discard", "exhaust_guard", "attack_empty_draw", "block_deep_draw",
	"breach_bonus", "exhaust_basic", "exhaust_strength", "block_heat", "opening_heat", "copy_poison", "follow_guard",
	"block_omens", "unseal_latest", "omen_guard", "cold", "attack_heat", "area_vent", "double_heat", "temper_guard", "temper_blast",
	"attack_thread", "block_thread", "attack_thread_hits", "burst_poison", "thread_reward", "turn_poison",
	"attack_omens", "area_omens", "echo_omen", "unseal_all", "unseal_blast", "dawn_echo",
	"attack_exhaust", "attack_heavy", "smelt", "turn_splinter", "splinter_power", "break_guard",
	"alight", "attack_scorch", "scorch_hold", "dimmed", "weak_guard", "attack_drain",
	"fulfilled", "attack_fulfilled", "omen_ward",
	"attack_held", "block_held", "area_held", "wind", "held_guard", "turn_wind",
	"set_block", "turn_set", "kept", "kept_blast", "attack_shatter",
	"attack_motes", "area_motes", "block_motes", "turn_mote", "mote_blast",
	"hasten", "far_guard", "far_strength",
	"attack_fault", "cracked", "double_vulnerable", "fault_guard", "vulnerable_hold",
	"brim", "fester", "peal", "aligned", "annealed",
	"pattern", "pupate", "attack_plays", "block_plays", "attack_patterns", "block_patterns", "attack_emerged", "attack_rot",
	"on_pattern", "on_emerge", "spore_count", "x", "extra_turn", "cling",
	"attack_shards", "area_shards", "block_shards", "turn_shard", "on_shard", "kept_heat", "heat_cap",
	"wax", "burn", "attack_burnt", "area_burnt", "block_burnt", "turn_wax", "on_burn",
	"recast", "attack_vuln", "on_splinter",
	"bend", "refract", "mirror", "turncoat", "intent_hit", "intent_block", "loan", "cast_top", "rewind", "hatch", "metamorph",
	"rot_lock", "thread_carry", "block_poison", "invert_block", "twin_next", "swap_block", "fate"]
# Rule-bending kinds (version 128 onward). A card may run any potion or relic effect through "bend", with its own text.
const BEND_KINDS := ["replay_turn", "echo_last", "block_burst", "skip_move", "steal_strength", "heal_lost",
	"strength_per_turn", "transfer_debuffs", "discard_energy", "copy_costliest", "spread_poison", "cost_cut",
	"keep_hand", "lye_wash", "per_hand", "encore_heal", "lose_hp", "recast", "missing_hp_hit", "play_block",
	"per_type_energy", "draw_to", "double_block", "ash_pact", "crack_block", "skip_all", "guard_attackers",
	"clone_last", "redraw", "temper_hand", "hand_guard", "steal_block", "next_turn", "heavy_hits", "drain",
	"per_attacker", "second_wind", "sap", "cleanse", "exhaust_pile_block"]
const BEND_TARGET_KINDS := ["skip_move", "steal_strength", "transfer_debuffs", "spread_poison", "missing_hp_hit", "crack_block"]
const METAMORPH_LIMIT := 3
# Card kinds of the Mothbinder rework. A fight tracks Patterns and Pupated cards only when its deck uses one.
const BROOD_EFFECTS := ["pattern", "pupate", "attack_patterns", "block_patterns", "attack_emerged", "on_pattern", "on_emerge", "spore_count",
	"hatch", "thread_carry"]
const PLAY_COUNT_EFFECTS := ["attack_plays", "block_plays"]
# Effects that a Power may repeat when a Pattern completes, a Pupated card returns or a Glass Shard is played. None needs a target.
const TRIGGERED_EFFECTS := ["energy", "draw", "block", "blast", "area_status", "heal", "heat", "wax", "status", "refract"]
# Heat Cap powers raise the Heat limit up to this much in all.
const HEAT_CAP_LIMIT := 6
const PATTERN_TYPES := ["attack", "skill", "power", "any"]
const PUPATE_LIMIT := 3
# Festering asks for at least this much Poison on one living enemy.
const FESTER_LIMIT := 20
# Pealing asks for this card to be at least the Nth card played this turn.
const PEAL_LIMIT := 10
const ALIGN_LIMIT := 6
const ANNEAL_LIMIT := 40
const HELD_EFFECTS := ["attack_held", "block_held", "area_held"]
# The alchemy potions (version 122) bend a rule of the fight instead of adding a plain number.
const ALCHEMY_KINDS := ["replay_turn", "echo_last", "block_burst", "skip_move", "steal_strength", "heal_lost",
	"strength_per_turn", "transfer_debuffs", "discard_energy", "copy_costliest", "spread_poison", "cost_cut",
	"keep_hand", "lye_wash", "per_hand", "encore_heal", "lose_hp", "recast", "missing_hp_hit", "play_block",
	"per_type_energy", "draw_to", "double_block", "ash_pact", "crack_block"]
const ALCHEMY_TARGET_KINDS := ["skip_move", "steal_strength", "transfer_debuffs", "spread_poison", "missing_hp_hit", "crack_block"]
const NEXT_TURN_KINDS := ["energy", "draw", "block", "blast", "drain", "lose_hp"]
# Only fights that hold a potion with one of these kinds keep the alchemy record, so older fights keep their exact state.
const ALCHEMY_STATE_KINDS := ["replay_turn", "echo_last", "keep_hand", "play_block", "next_turn", "encore_heal", "heal_lost",
	"clone_last"]
# The clockwork relics (version 123) may use the alchemy kinds plus these of their own.
const RELIC_ONLY_KINDS := ["skip_all", "guard_attackers", "pendulum", "clone_last", "redraw", "temper_hand", "hand_guard",
	"steal_block"]
# Kinds that give cards or Energy or change the hand. A trigger that can land outside your own turn may not use them.
const HAND_KINDS := ["draw", "energy", "draw_to", "discard_energy", "per_type_energy", "per_attacker", "replay_turn",
	"echo_last", "copy_costliest", "cost_cut", "keep_hand", "recast", "create", "pendulum", "redraw", "temper_hand"]
# Rule relics change how the fight works instead of resolving effects on a trigger.
const RULE_RELICS := ["borrowed_hour", "twice_brewed", "inverted_prism", "shepherds_crook", "resonance_fork",
	"grudge_mirror", "overflow_valve", "glass_lung", "ballast_keel", "mourning_veil", "changeling_bead", "undertow",
	"fulcrum", "cinder_pollen", "envy_gauge", "grievance", "kiln_mouth", "morning_coin", "spillway", "quickwater",
	"steeping_jar", "spinning_top", "dinner_gong", "second_shadow", "cracked_loupe", "numbing_net", "ember_heart",
	"glass_knuckles", "steady_drip", "sappers_ring", "pinfeather", "overcharge_coil", "stoic_mask", "spite_lens",
	"echo_clapper", "splinter_quiver", "tolling_hammer", "shard_lens", "overheat_core", "mirror_kiln", "silk_loom", "rot_bloom",
	"chrysalis_pin", "candle_stub", "tallow_crown", "eclipse_glass", "red_ledger", "twinned_soul", "debt_collector"] \
	+ RefitRelics.RULES + BossRelics.RULES
const GRIEVANCE_LIMIT := 15
const CHANGELING_DRAWS := 2
const KILN_MOUTH_DAMAGE := 3
const STEEPING_BONUS := 3
const SPINNING_DRAW := 2
const SPINNING_LIMIT := 2
const SHADOW_GUARD := 15
const NUMBING_CUT := 2
const KNUCKLE_BONUS := 2
const PINFEATHER_GUARD := 2
const OVERCHARGE_DAMAGE := 4
const STOIC_CUT := 2
const SHARD_LENS_DAMAGE := 2
const OVERHEAT_DAMAGE := 3
const CANDLE_GUARD := 3
const BORROWED_LIMIT := 6
const OVERFLOW_FLOOR := 10
const OVERFLOW_LIMIT := 12
const RESONANCE_CARD := 5
const OPENING_GUARD_EFFECTS := ["retain_guard", "exhaust_guard"]
const PASSIVE_POWER_EFFECTS := ["on_pattern", "on_emerge", "spore_count", "on_shard", "kept_heat", "heat_cap", "turn_shard", "turn_wax", "on_burn", "on_splinter", "retain_guard", "exhaust_guard", "exhaust_strength", "opening_heat", "follow_guard", "omen_guard",
	"temper_guard", "temper_blast", "thread_reward", "turn_poison", "unseal_blast", "dawn_echo",
	"turn_splinter", "splinter_power", "break_guard", "scorch_hold", "weak_guard", "omen_ward", "held_guard", "turn_wind",
	"turn_set", "kept_blast", "turn_mote", "mote_blast", "far_guard", "far_strength",
	"fault_guard", "vulnerable_hold", "rot_lock", "thread_carry"]
const TURN_POWER_FIELDS := {"exhaust_strength": "exhaustStrengthTurn", "follow_guard": "followGuardTurn", "omen_guard": "omenGuardTurn",
	"temper_guard": "temperGuardTurn", "dawn_echo": "dawnEchoTurn", "break_guard": "breakGuardTurn",
	"weak_guard": "weakGuardTurn", "fault_guard": "faultGuardTurn", "held_guard": "heldGuardTurn"}
const OMEN_EFFECTS := ["attack", "attack_guard", "area", "strip_block", "block", "draw", "energy", "status", "area_status", "heal",
	"mirror", "twin_next", "refract", "cast_top", "intent_hit", "fate"]

var definitions: Dictionary
var fights: Dictionary
var relic_definitions: Dictionary
var potion_definitions: Dictionary
var validation_error := ""

func _init(card_definitions: Dictionary = {}, encounters: Dictionary = {},
		relic_data: Dictionary = {}, potion_data: Dictionary = {}) -> void:
	definitions = (Content.cards() if card_definitions.is_empty() else card_definitions).duplicate(true)
	fights = (Content.encounters() if encounters.is_empty() else encounters).duplicate(true)
	relic_definitions = (Content.relics() if relic_data.is_empty() else relic_data).duplicate(true)
	potion_definitions = (Content.potions() if potion_data.is_empty() else potion_data).duplicate(true)
	validation_error = validate_content()

# Cinder Pollen gives a second status from inside _give_status; this stops it answering itself.
var _pollinating := false
var _spiting := false

func _natural(value: Variant) -> bool:
	return typeof(value) == TYPE_INT and value >= 0

func _valid_relic_cost(cost: Variant, bargain: bool) -> bool:
	# Every bargain states a cost, and nothing else has one.
	return cost is Dictionary and bargain == not cost.is_empty() and cost.keys().all(func(kind):
		return kind in Content.RELIC_COSTS and _natural(cost[kind]) and cost[kind] > 0)

func _valid_campaign_effects(effects: Variant, trigger: String) -> bool:
	if not effects is Array or effects.is_empty():
		return false
	var kinds: Array = Content.PICKUP_EFFECTS if trigger == "pickup" else Content.CAMPAIGN_EFFECTS
	for effect in effects:
		if not effect is Dictionary or effect.get("kind") not in kinds \
				or not _natural(effect.get("amount")) or effect.amount == 0:
			return false
	return true

func _valid_item_effects(effects: Variant, potion := false, relic := false) -> bool:
	if typeof(effects) != TYPE_ARRAY or effects.is_empty():
		return false
	for effect in effects:
		if not effect is Dictionary or not _natural(effect.get("amount")) or effect.amount == 0:
			return false
		if effect.get("kind") in ["energy", "draw", "block", "heal", "heat", "strength", "blast", "cleanse", "sap"]:
			continue
		if not potion and effect.get("kind") == "exhaust_pile_block":
			if not _natural(effect.get("limit")) or effect.limit == 0:
				return false
			continue
		if not potion and effect.get("kind") == "prime_follow":
			if effect.get("card_type") not in ["attack", "skill"]:
				return false
			continue
		if not potion and effect.get("kind") == "set_omen":
			var statuses: Array = _actor("", 1).status.keys()
			if not _valid_card_effect({"kind": "omen", "effects": effect.get("effects")}, statuses) \
					or _needs_target(effect.effects, ""):
				return false
			continue
		if effect.get("kind") == "area_status":
			if not _actor("", 1).status.has(effect.get("status")):
				return false
			continue
		if not potion and effect.get("kind") == "status":
			if effect.get("target") != "self" or not _actor("", 1).status.has(effect.get("status")):
				return false
			continue
		if not potion and (not relic or effect.get("kind") == "strip_block"):
			return false
		if effect.get("kind") in RELIC_ONLY_KINDS:
			if not relic or (effect.kind == "pendulum" and (not _natural(effect.get("block")) or effect.block == 0)):
				return false
			continue
		if effect.get("kind") in ["blast", "strip_block"] or effect.get("kind") in ALCHEMY_KINDS:
			continue
		if effect.get("kind") == "next_turn":
			if (effect.has("turns") and (not _natural(effect.turns) or effect.turns == 0)) \
					or not _valid_item_effects(effect.get("effects"), true) \
					or not effect.effects.all(func(delayed): return delayed.kind in NEXT_TURN_KINDS):
				return false
			continue
		if effect.get("kind") == "drain":
			continue
		if effect.get("kind") == "create":
			if not definitions.has(effect.get("card")) or _uses_peal(definitions[effect.card]):
				return false
			continue
		if effect.get("kind") == "heavy_hits":
			if not _natural(effect.get("hits")) or effect.hits == 0:
				return false
			continue
		if effect.get("kind") in ["second_wind", "per_attacker"]:
			if not _natural(effect.get("block")) or effect.block == 0:
				return false
			continue
		if relic or effect.get("kind") != "status" or effect.get("target") not in ["self", "enemy"] \
				or not _actor("", 1).status.has(effect.get("status")):
			return false
	return true

func _potion_needs_target(id: String) -> bool:
	return potion_definitions[id].effects.any(func(effect):
		return effect.kind == "strip_block" or effect.kind in ALCHEMY_TARGET_KINDS or (effect.kind == "status" and effect.target == "enemy"))

func _valid_card_effect(effect: Variant, status_names: Array, allow_conditional := true) -> bool:
	if not effect is Dictionary or effect.get("kind") not in CARD_EFFECTS \
			or (effect.has("hits") and (not _natural(effect.hits) or effect.hits == 0)):
		return false
	if effect.kind in ["on_pattern", "on_emerge", "on_shard", "on_burn", "on_splinter"]:
		return allow_conditional and effect.get("amount") == 1 and effect.get("effects") is Array and not effect.effects.is_empty() \
			and effect.effects.all(func(bonus): return bonus is Dictionary and bonus.get("kind") in TRIGGERED_EFFECTS \
				and (_natural(bonus.get("amount")) and bonus.amount > 0 if bonus.kind == "blast" else _valid_card_effect(bonus, status_names, false)))
	if effect.kind in ["temper", "follow", "omen", "cold", "alight", "dimmed", "fulfilled", "kept", "cracked", "brim", "fester", "peal", "aligned", "annealed", "pattern"]:
		if not allow_conditional or not effect.get("effects") is Array or effect.effects.is_empty():
			return false
		if effect.kind == "pattern" and (not effect.get("order") is Array or effect.order.size() < 2 or effect.order.size() > 3 \
				or not effect.order.all(func(kind): return kind in PATTERN_TYPES)):
			return false
		if effect.kind in ["temper", "brim"] and (not _natural(effect.get("amount")) or effect.amount == 0 \
				or effect.amount > Characters.HEAT_LIMIT):
			return false
		if effect.kind == "fester" and (not _natural(effect.get("amount")) or effect.amount == 0 or effect.amount > FESTER_LIMIT):
			return false
		if effect.kind == "peal" and (not _natural(effect.get("amount")) or effect.amount < 2 or effect.amount > PEAL_LIMIT):
			return false
		if effect.kind == "aligned" and (not _natural(effect.get("amount")) or effect.amount == 0 or effect.amount > ALIGN_LIMIT):
			return false
		if effect.kind == "annealed" and (not _natural(effect.get("amount")) or effect.amount == 0 or effect.amount > ANNEAL_LIMIT):
			return false
		if effect.kind == "follow" and effect.get("after") not in ["attack", "skill", "any"]:
			return false
		if effect.kind == "omen":
			if effect.get("dawns", 2) != 2:
				return false
			return effect.effects.all(func(bonus):
				return _valid_card_effect(bonus, status_names, false) and bonus.kind in OMEN_EFFECTS)
		return effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
	if not _natural(effect.get("amount")):
		return false
	match effect.kind:
		"x":
			return allow_conditional and effect.amount <= 3 and effect.get("effects") is Array and not effect.effects.is_empty() \
				and effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
		"extra_turn":
			return effect.amount == 1
		"cling":
			return effect.amount > 0 and effect.get("harm") in ["hp", "weak", "thorn"]
		"bell":
			return _valid_bell_effect(effect, status_names, allow_conditional)
		"crucible":
			return _valid_crucible_effect(effect, status_names, allow_conditional)
		"orrery":
			return _valid_orrery_effect(effect, status_names, allow_conditional)
		"chrysalis":
			return _valid_chrysalis_effect(effect, status_names, allow_conditional)
		"status":
			return effect.get("status") in status_names and effect.get("target") in ["self", "enemy"]
		"area_status":
			return effect.get("status") in status_names and effect.amount > 0
		"area_energy":
			return effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 0 \
				and _natural(effect.get("limit")) and effect.limit > 0
		"create":
			# A fight only counts plays when its starting deck holds a Pealing card, so none can be created.
			return definitions.has(effect.get("card")) and not _uses_peal(definitions[effect.card])
		"attack_guard", "attack_poison", "attack_own_block":
			return _natural(effect.get("bonus"))
		"attack_empty_draw":
			return effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 0
		"block_deep_draw":
			return effect.amount > 0 and _natural(effect.get("step")) and effect.step > 0 \
				and _natural(effect.get("limit")) and effect.limit > 0
		"heat", "strip_block", "block_heat", "copy_poison", "attack_heat":
			return effect.amount > 0
		"double_heat":
			return effect.amount == 1
		"burst_poison", "smelt", "attack_drain", "set_block":
			return effect.amount > 0
		"pupate":
			return effect.amount > 0 and effect.amount <= PUPATE_LIMIT
		"attack_plays", "block_plays", "attack_patterns", "block_patterns", "attack_emerged", "attack_rot":
			return _natural(effect.get("bonus")) and effect.bonus > 0
		"spore_count":
			return allow_conditional and effect.amount == 1
		"attack_heavy":
			return effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 1
		"attack_thread", "block_thread", "attack_scorch", "attack_fault":
			return effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 0
		"attack_thread_hits", "attack_shatter":
			return effect.amount > 0 and _natural(effect.get("limit")) and effect.limit > 0
		"area_vent":
			return allow_conditional and effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 0
		"opening_heat":
			return allow_conditional and effect.amount > 0 and effect.amount <= Characters.HEAT_LIMIT
		"quench":
			var draw_at: Variant = effect.get("draw_at", 0)
			return effect.amount > 0 and effect.amount <= Characters.HEAT_LIMIT and _natural(draw_at) \
				and draw_at <= effect.amount and (not effect.has("draw_at") or draw_at > 0)
		"return_discard":
			return effect.amount == 1 and effect.get("card_type") in ["attack", "skill"]
		"breach_bonus":
			return allow_conditional and effect.amount == 1 and effect.get("effects") is Array and not effect.effects.is_empty() \
				and effect.effects.all(func(bonus):
					return _valid_card_effect(bonus, status_names, false) and bonus.kind in ["energy", "draw"] and bonus.amount > 0)
		"exhaust_basic":
			return effect.amount == 1
		"exhaust_strength", "follow_guard", "omen_guard", "temper_guard", "temper_blast", "thread_reward", "turn_poison", "unseal_blast", \
				"turn_splinter", "splinter_power", "break_guard", "weak_guard", "omen_ward", "wind", "held_guard", "turn_wind", \
				"turn_set", "kept_blast", "turn_mote", "mote_blast", "far_guard", "far_strength", "fault_guard", "turn_shard", "turn_wax":
			return allow_conditional and effect.amount > 0
		"wax":
			return effect.amount > 0 and effect.amount <= 20
		"burn", "recast":
			return allow_conditional and effect.amount > 0 and effect.amount <= 20
		"kept_heat":
			return allow_conditional and effect.amount > 0 and effect.amount <= 20
		"heat_cap":
			return allow_conditional and effect.amount > 0 and effect.amount <= HEAT_CAP_LIMIT
		"retain_guard", "exhaust_guard", "block_omens", "attack_omens", "area_omens", "attack_exhaust", "attack_fulfilled", \
				"attack_held", "block_held", "area_held", "attack_motes", "area_motes", "block_motes", \
				"attack_shards", "area_shards", "block_shards", "attack_burnt", "area_burnt", "block_burnt", "attack_vuln":
			return allow_conditional and effect.amount > 0 and _natural(effect.get("bonus")) and effect.bonus > 0 \
				and _natural(effect.get("limit")) and effect.limit >= effect.bonus
		"unseal", "unseal_latest", "unseal_all", "echo_omen", "hasten", "rechart", "dawn_echo", "scorch_hold", "vulnerable_hold", "double_vulnerable":
			return allow_conditional and effect.amount == 1
		"bend":
			var inner: Variant = effect.get("effect")
			return inner is Dictionary and inner.get("kind") in BEND_KINDS and str(effect.get("text", "")).length() > 0 \
				and (_valid_item_effects([inner], false, true) or inner.kind in ["next_turn", "drain", "per_attacker", "second_wind", "heavy_hits"])
		"mirror", "loan", "cast_top", "rewind", "twin_next", "refract":
			return effect.amount > 0 and effect.amount <= 5
		"turncoat", "hatch", "invert_block", "swap_block":
			return effect.amount == 1
		"fate":
			return effect.amount > 0 and effect.amount <= 60
		"rot_lock", "thread_carry":
			return allow_conditional and effect.amount == 1
		"intent_hit", "intent_block":
			return not effect.has("limit") or (_natural(effect.limit) and effect.limit > 0)
		"block_poison":
			return _natural(effect.get("limit")) and effect.limit > 0
		"metamorph":
			return effect.amount > 0 and effect.amount <= METAMORPH_LIMIT and effect.get("rarity") in ["common", "uncommon", "rare"]
	return true

func validate_content() -> String:
	var status_names: Array = _actor("", 1)["status"].keys()
	for id in definitions:
		var card: Variant = definitions[id]
		if typeof(card) != TYPE_DICTIONARY or str(card.get("name", "")).is_empty() \
				or not _natural(card.get("cost")) \
				or not ["attack", "skill", "power", "status", "curse"].has(card.get("type")) \
				or typeof(card.get("effects")) != TYPE_ARRAY \
				or (card.has("character") and card.character != Characters.NEUTRAL and not Characters.valid(card.character)) \
				or not _natural(card.get("introduced_in", 0)):
			return "Invalid card: " + str(id)
		if card.has("upgrade"):
			if typeof(card["upgrade"]) != TYPE_DICTIONARY \
					or typeof(card["upgrade"].get("effects")) != TYPE_ARRAY \
					or (card["upgrade"].has("cost") and not _natural(card["upgrade"]["cost"])):
				return "Invalid upgrade: " + str(id)
		var effects: Array = card["effects"].duplicate()
		if card.has("upgrade"):
			effects.append_array(card["upgrade"]["effects"])
		for effect in effects:
			if not _valid_card_effect(effect, status_names) or (effect.kind in PASSIVE_POWER_EFFECTS and card.type != "power"):
				return "Invalid card effect: " + str(id)
	for id in fights:
		var enemies: Variant = fights[id]
		if typeof(enemies) != TYPE_ARRAY or enemies.is_empty():
			return "Empty encounter: " + str(id)
		for enemy_index in range(enemies.size()):
			var enemy: Variant = enemies[enemy_index]
			if typeof(enemy) != TYPE_DICTIONARY or str(enemy.get("name", "")).is_empty() \
					or not _natural(enemy.get("hp")) or enemy["hp"] == 0 \
					or typeof(enemy.get("moves")) != TYPE_ARRAY or enemy["moves"].is_empty():
				return "Invalid enemy: " + str(id)
			if enemy.has("vigil") and (not _natural(enemy.vigil) or enemy.vigil == 0):
				return "A vigil requires positive Strength: " + str(id)
			if enemy.has("molten") and (not _natural(enemy.molten) or enemy.molten == 0
					or not _natural(enemy.get("molten_strength"))):
				return "A molten core requires positive Block and a Strength amount: " + str(id)
			if enemy.has("moorings") and (not _natural(enemy.moorings) or enemy.moorings < 4):
				return "Moorings require a limit of at least 4: " + str(id)
			if enemy.has("censer") and (not _natural(enemy.censer) or enemy.censer == 0):
				return "A censer requires positive Block: " + str(id)
			if enemy.has("reflux") and (not _natural(enemy.reflux) or enemy.reflux == 0):
				return "Reflux requires a positive value: " + str(id)
			if enemy.has("accrete") and (not _natural(enemy.accrete) or enemy.accrete == 0
					or not _natural(enemy.get("accrete_under")) or enemy.accrete_under < 2):
				return "Accrete requires positive Block and a threshold of at least 2: " + str(id)
			if enemy.has("clock") and (not _natural(enemy.clock) or enemy.clock == 0
					or not _natural(enemy.get("midnight")) or enemy.midnight == 0):
				return "A clock requires a positive hour limit and Midnight damage: " + str(id)
			if enemy.has("stoke") and (not _natural(enemy.stoke) or enemy.stoke == 0):
				return "Stoke requires a positive heal value: " + str(id)
			if enemy.has("grief") and (not _natural(enemy.grief) or enemy.grief == 0):
				return "Grief requires a positive Strength value: " + str(id)
			if enemy.has("burst") and (not _natural(enemy.burst) or enemy.burst == 0):
				return "Burst requires a positive damage value: " + str(id)
			if enemy.has("shell") and (not _natural(enemy.shell) or enemy.shell == 0):
				return "Shell requires a positive damage cap: " + str(id)
			if enemy.has("gate_seals"):
				var seals: Variant = enemy.gate_seals
				if not (seals is Array and seals.size() == 2 and seals.all(_natural)) \
						or not (enemy.hp > seals[0] and seals[0] > seals[1] and seals[1] > 0):
					return "Gatefall requires two descending HP thresholds: " + str(id)
			var moves: Array = enemy["moves"]
			for index in range(moves.size()):
				var move: Variant = moves[index]
				if typeof(move) != TYPE_DICTIONARY \
						or not ["attack", "block", "strength", "weak", "vulnerable",
							"brace", "charged_attack", "sear", "siphon", "return_stroke", "ward_ally",
							"backpressure", "refire", "aftertone", "sounding", "spill", "verdict", "undertow", "gatefall",
							"hot_rivet", "draft_guard", "pour_mantle", "slag_cast", "echo", "requiem", "leech", "fuse", "detonate", "pilfer", "mimic", "pack", "lull", "muster"].has(move.get("kind")) \
						or not _natural(move.get("amount")) \
						or (move.has("hits") and (not _natural(move["hits"]) or move["hits"] == 0)):
					return "Invalid enemy move: " + str(id)
				if move["kind"] == "brace" and (move["amount"] == 0 or index + 1 >= moves.size()
						or not moves[index + 1] is Dictionary or moves[index + 1].get("kind") != "charged_attack"):
					return "Brace must lead into a charged attack: " + str(id)
				if move["kind"] == "charged_attack" and (index == 0 or moves[index - 1]["kind"] != "brace"):
					return "Charged attack requires a brace: " + str(id)
				if move["kind"] == "return_stroke" and (not _natural(move.get("threshold"))
						or move.threshold == 0 or not _natural(move.get("recoil")) or move.recoil == 0):
					return "Return Stroke requires positive bracing and recoil: " + str(id)
				if move["kind"] == "ward_ally" and move["amount"] == 0:
					return "Ward requires positive Block: " + str(id)
				if move["kind"] in ["backpressure", "aftertone"] and (not _natural(move.get("step")) or move.step == 0
						or not _natural(move.get("limit")) or move.limit == 0 or move.has("hits")):
					return "%s requires a positive step and limit and one hit: %s" % [move.kind, id]
				if move["kind"] == "refire" and (move.amount == 0 or not _natural(move.get("absorb")) or move.absorb == 0):
					return "Refire requires positive Glaze layers and absorption: " + str(id)
				if move.kind == "sounding" and (not _natural(move.get("surge")) or move.surge == 0
						or not _natural(move.get("anchor")) or move.anchor >= enemies.size()
						or move.anchor == enemy_index or move.has("hits")):
					return "Sounding requires another enemy and a positive surge on one hit: " + str(id)
				if move.kind == "lull" and move.amount == 0:
					return "Lull requires a positive card count: " + str(id)
				if move.kind == "pack" and (move.amount == 0 or not _natural(move.get("step")) or move.step == 0):
					return "Pack requires positive damage and step values: " + str(id)
				if move.kind == "mimic" and not ["attack", "block", "strength", "weak"].all(func(key): return _natural(move.get(key)) and move[key] > 0):
					return "Mimic requires positive attack, block, strength and weak values: " + str(id)
				if move.kind == "fuse" and (move.amount == 0 or not _natural(move.get("blast")) or move.blast == 0):
					return "Fuse requires positive turns and blast damage: " + str(id)
				if move.kind == "requiem" and (move.amount == 0 or not _natural(move.get("silence"))
						or move.silence == 0 or move.has("hits")):
					return "Requiem requires positive damage and a silence threshold on one hit: " + str(id)
				if move.kind == "echo" and (move.amount == 0 or not _natural(move.get("source"))
						or move.source >= enemy_index or move.has("hits")):
					return "Echo requires an earlier enemy to copy and a positive fallback on one hit: " + str(id)
				if move.kind == "undertow" and (move.amount == 0 or not _natural(move.get("limit"))
						or move.limit == 0 or move.has("hits")):
					return "Undertow requires a positive attack and Block limit on one hit: " + str(id)
				if move.kind == "gatefall" and (not enemy.has("gate_seals") or move.amount == 0
						or not _natural(move.get("per_seal")) or move.per_seal == 0 or move.has("hits")):
					return "Gatefall requires seals and a positive bonus on one hit: " + str(id)
				if move.kind == "pour_mantle" and (not _natural(move.get("mantle")) or move.mantle == 0 or move.has("hits")):
					return "Pour Mantle requires a positive Mantle: " + str(id)
				if move.kind == "slag_cast" and (move.amount == 0 or not _natural(move.get("per_mantle"))
						or move.per_mantle == 0 or move.has("hits")
						or not moves.any(func(other): return typeof(other) == TYPE_DICTIONARY and other.get("kind") == "pour_mantle")):
					return "Slag Cast requires Pour Mantle and a positive bonus on one hit: " + str(id)
				if move.kind in ["hot_rivet", "draft_guard"] and (move.amount == 0 or not _natural(move.get("cap"))
						or move.cap == 0 or move.has("hits")):
					return "%s requires a positive amount and Scorch cap: %s" % [move.kind, id]
				if move.kind == "spill" and (move.amount == 0 or not definitions.has(move.get("card"))
						or definitions[move.card].type != "status" or not definitions[move.card].get("combat_only", false)):
					return "Spill requires a positive number of combat-only status cards: " + str(id)
				if move.kind == "verdict" and (move.amount == 0 or not _natural(move.get("guard"))
						or move.guard == 0 or move.has("hits")):
					return "Verdict requires a positive hit and a positive Block alternative: " + str(id)
	for id in relic_definitions:
		var relic: Variant = relic_definitions[id]
		if typeof(relic) != TYPE_DICTIONARY or str(relic.get("name", "")).is_empty() \
				or str(relic.get("description", "")).is_empty() \
				or relic.get("trigger") not in Content.CAMPAIGN_RELIC_TRIGGERS + ["first_played_exhaust", "first_played_power", "combat_start",
					"first_follow", "first_omen", "first_upgraded_card", "first_block_break", "first_played_retain",
					"first_partial_kill", "turn_two", "turn_three", "first_potion", "first_played_skill",
					"first_kill", "turn_four", "first_played_attack", "turn_end_energy", "first_enemy_wound", "first_reshuffle", "first_bloodied", "first_debuffed", "first_enemy_strength", "fourth_card_turn", "first_clean_round", "tally", "each_turn", "turn_end_heat", "rule"] \
				or (relic.trigger == "turn_end_heat" and (not _natural(relic.get("at_least")) or relic.at_least < 1)) \
				or not _valid_relic_cost(relic.get("cost", {}), relic.get("bargain", false)) \
				or (relic.trigger == "tally" and (relic.get("counts") not in Content.TALLY_COUNTS
					or not _natural(relic.get("every")) or relic.every < 1)) \
				or (relic.has("once_per_turn") and (relic.trigger != "tally" or typeof(relic.once_per_turn) != TYPE_BOOL)) \
				or (relic.get("trigger") in ["turn_end_energy", "turn_end_heat", "first_enemy_wound", "first_bloodied", "first_debuffed", "first_enemy_strength"] and typeof(relic.get("effects")) == TYPE_ARRAY
					and relic.effects.any(func(effect): return effect is Dictionary and effect.get("kind") in HAND_KINDS)) \
				or (relic.trigger == "rule" and (relic.get("rule") not in RULE_RELICS or relic.get("effects") != [])) \
				or (relic.has("character") and not Characters.valid(relic.character)) \
				or (relic.has("introduced_in") and not _natural(relic.introduced_in)) \
				or not (_valid_campaign_effects(relic.get("effects"), relic.trigger) if relic.trigger in Content.CAMPAIGN_RELIC_TRIGGERS
					else relic.trigger == "rule" or _valid_item_effects(relic.get("effects"), false, true)):
			return "Invalid relic: " + str(id)
	for id in potion_definitions:
		var potion: Variant = potion_definitions[id]
		if typeof(potion) != TYPE_DICTIONARY or str(potion.get("name", "")).is_empty() \
				or str(potion.get("description", "")).is_empty() \
				or (potion.has("introduced_in") and not _natural(potion.introduced_in)) \
				or (potion.has("retired_in") and not _natural(potion.retired_in)) \
				or (potion.has("price") and (not _natural(potion.price) or potion.price == 0)) \
				or not _valid_item_effects(potion.get("effects"), true):
			return "Invalid potion: " + str(id)
	return ""

func _actor(actor_name: String, hp: int) -> Dictionary:
	return {
		"name": actor_name, "hp": hp, "maxHp": hp, "block": 0, "move": 0,
		"status": {"strength": 0, "dexterity": 0, "weak": 0, "vulnerable": 0,
			"poison": 0, "scorch": 0}
	}

# Mulberry32's 32-bit multiply without relying on signed 64-bit overflow.
func _mul32(a: int, b: int) -> int:
	var low := (a & 0xffff) * (b & 0xffff)
	var cross := (a >> 16) * (b & 0xffff) + (a & 0xffff) * (b >> 16)
	return (low + (cross << 16)) & UINT32_MASK

func _shuffle(cards: Array, rng: Dictionary) -> void:
	for index in range(cards.size() - 1, 0, -1):
		rng["shuffle"] = (int(rng["shuffle"]) + 0x6d2b79f5) & UINT32_MASK
		var sample: int = rng["shuffle"]
		sample = _mul32(sample ^ (sample >> 15), sample | 1)
		sample = (sample ^ ((sample + _mul32(sample ^ (sample >> 7), sample | 61)) & UINT32_MASK)) & UINT32_MASK
		var unit := float((sample ^ (sample >> 14)) & UINT32_MASK) / 4294967296.0
		var other := int(floor(unit * float(index + 1)))
		var temp: Variant = cards[index]
		cards[index] = cards[other]
		cards[other] = temp

func _attack_value(amount: int, attacker: Dictionary, defender: Dictionary) -> int:
	var base: int = maxi(0, amount + int(attacker["status"]["strength"]))
	var weak := 3 if int(attacker["status"]["weak"]) > 0 else 4
	var vulnerable := 3 if int(defender["status"]["vulnerable"]) > 0 else 2
	return (base * weak * vulnerable) / 8

func _card_of(instance: Dictionary) -> Dictionary:
	if instance.has("form") or instance.has("dream"):
		return _hatched_card(instance)
	if instance.has("bossCard"):
		# Boss relics (control group): a fight-only card that carries its own definition.
		return instance.bossCard
	var base: Dictionary = definitions[instance["card"]]
	if instance.get("free", false):
		var free_card: Dictionary = _card_of(instance.merged({"free": false}, true))
		free_card = free_card.duplicate(true)
		free_card["cost"] = 0
		return free_card
	if instance.get("cut", 0) > 0:
		var cut_card: Dictionary = _card_of(instance.merged({"cut": 0}, true)).duplicate(true)
		cut_card["cost"] = maxi(0, int(cut_card.cost) - int(instance.cut))
		return cut_card
	if instance.has("fused"):
		return _crucible_fused_card(instance)
	if not instance["upgraded"]:
		return base
	var card: Dictionary = base.duplicate(true)
	for key in base["upgrade"]:
		card[key] = base["upgrade"][key].duplicate(true) if base["upgrade"][key] is Array or base["upgrade"][key] is Dictionary else base["upgrade"][key]
	card["name"] = str(base["name"]) + "+"
	return card

# Honed Copper makes every Splinter hit harder while the Power is in play.
func _played_card(state: Dictionary, instance: Dictionary) -> Dictionary:
	var card := _card_of(instance)
	if instance.card != SPLINTER:
		return card
	var honed := 0
	for power in _power_effects(state, "splinter_power"):
		honed += power.amount
	if honed > 0:
		card = card.duplicate(true)
		card.effects[0].amount += honed
	return card

func _needs_target(effects: Array, previous_type: String) -> bool:
	for effect in effects:
		if effect.kind in ["attack", "attack_guard", "attack_poison", "attack_own_block", "attack_empty_draw", "attack_heat", "attack_thread", "attack_thread_hits", "burst_poison", "attack_omens", "attack_exhaust", "attack_heavy", "attack_scorch", "attack_drain", "attack_fulfilled", "attack_held", "attack_shatter", "attack_motes", "attack_shards", "attack_burnt", "attack_vuln", "attack_fault", "double_vulnerable",
				"attack_plays", "attack_patterns", "attack_emerged", "attack_rot",
				"strip_block", "breach_bonus", "copy_poison", "intent_hit", "turncoat", "invert_block", "swap_block", "fate"] \
				or effect.get("target") == "enemy" or (effect.kind == "bend" and effect.effect.kind in BEND_TARGET_KINDS) \
				or (effect.kind == "bell" and effect.op == "attack_peals") or (effect.kind == "orrery" and _orrery_targets(effect, previous_type)):
			return true
		if effect.kind == "bell" and effect.op in ["if_tone", "if_tones"] and _needs_target(effect.effects, previous_type):
			return true
		if effect.kind == "x" and _needs_target(effect.effects, previous_type):
			return true
		if effect.kind == "crucible" and _crucible_needs_target(effect, previous_type):
			return true
		if effect.kind == "chrysalis" and _chrysalis_needs_target(effect, previous_type):
			return true
		var conditional: bool = effect.kind in ["temper", "omen", "cold", "alight", "dimmed", "fulfilled", "kept", "cracked", "brim", "fester", "peal", "aligned", "annealed", "pattern"] or (effect.kind == "follow" and follow_ready(effect.after, previous_type))
		if conditional and _needs_target(effect.effects, previous_type):
			return true
	return false

# A wild card (Spore Count) stands in for any type.
static func follow_ready(after: String, previous_type: String) -> bool:
	return not previous_type.is_empty() if after == "any" or previous_type == "wild" else after == previous_type

# Patterns compare the cards played just before this one this turn, oldest first.
static func pattern_ready(order: Array, played: Array) -> bool:
	if played.size() < order.size():
		return false
	var tail := played.slice(played.size() - order.size())
	for index in range(order.size()):
		if order[index] != "any" and tail[index] != "wild" and tail[index] != order[index]:
			return false
	return true

func _add_card(state: Dictionary, card_id: String, upgraded: bool = false) -> Dictionary:
	var item := {"card": card_id, "upgraded": upgraded, "uid": state["nextUid"]}
	state["nextUid"] += 1
	return item

func _draw(state: Dictionary, count: int) -> void:
	var hand: Array = state["piles"]["hand"]
	var draw: Array = state["piles"]["draw"]
	var discard: Array = state["piles"]["discard"]
	for _step in range(count):
		if hand.size() >= HAND_LIMIT:
			break
		if draw.is_empty():
			if discard.is_empty():
				break
			draw.append_array(discard)
			discard.clear()
			_shuffle(draw, state["rng"])
			if _relic_waiting(state, "first_reshuffle"):
				# Resolved once the current draw finishes, so a draw inside a card never nests the queue.
				state["reshufflePending"] = true
		hand.append(draw.pop_back())

# The id of the owned relic with this rule, or "" when none is owned.
func _rule_relic(state: Dictionary, rule: String) -> String:
	return state.get("rules", {}).get(rule, "")

func _relic_waiting(state: Dictionary, trigger: String) -> bool:
	return state.relics.any(func(id): return not state.relicUsed[id] and relic_definitions[id].trigger == trigger)

func _flush_relic_triggers(state: Dictionary) -> void:
	if state["resolving"]:
		return
	if state.get("reshufflePending", false):
		state.erase("reshufflePending")
		_trigger_relics(state, "first_reshuffle")
		_settle_after_relics(state)
	# During enemy turns these triggers wait until that enemy's turn is over.
	if not state.get("enemyPhase", false):
		_flush_deferred(state)

func _flush_deferred(state: Dictionary) -> void:
	for pending in [["bloodiedPending", "first_bloodied"], ["debuffPending", "first_debuffed"],
			["enemyStrengthPending", "first_enemy_strength"]]:
		if state.result == null and state.get(pending[0], false):
			state.erase(pending[0])
			_trigger_relics(state, pending[1])
			_settle_after_relics(state)

# Thorn Collar's blast can end the fight between enemy turns or before the hero's turn begins.
func _settle_after_relics(state: Dictionary) -> void:
	if state.result == null:
		_settle(state)

func _log(state: Dictionary, kind: String, detail: Dictionary) -> void:
	var event := {"kind": kind}
	event.merge(detail)
	state["events"].append(event)

func _damage(state: Dictionary, defender: Dictionary, amount: int, target_index: int,
		bypass_block := false, source := "", burning := "") -> void:
	# Damage group boss relics may change the amount before it lands.
	amount = BossRelics.damage_scale(self, state, defender, amount, target_index, bypass_block, source, burning)
	if int(defender["hp"]) <= 0 or amount <= 0:
		return
	if target_index >= 0 and defender.has("stoke") and source == state.player.name:
		# Any damage from the player during their turn, even into Block, keeps a Bellows from stoking.
		defender.struck = true
	var accreting: bool = target_index >= 0 and not bypass_block and defender.has("accrete") \
		and source == state.player.name and amount < int(defender.accrete_under)
	var shelled := 0
	if not bypass_block and defender.has("shell") and amount > defender.shell:
		# A Shell caps each direct hit; Poison and Scorch bypass it.
		shelled = amount - int(defender.shell)
		amount = int(defender.shell)
	var glazed := 0
	if not bypass_block and defender.has("glaze") and defender.glaze.layers > 0:
		glazed = mini(amount, defender.glaze.absorb)
		amount -= glazed
		defender.glaze.layers -= 1
	var absorbed: int = 0 if bypass_block else mini(int(defender["block"]), amount)
	var loss: int = mini(int(defender["hp"]), amount - absorbed)
	var moored := 0
	if target_index >= 0 and defender.has("moorings"):
		# Moorings cap the HP it can lose between the start of one player turn and the next.
		moored = maxi(0, loss - maxi(0, int(defender.moorings) - int(defender.moored_taken)))
		loss -= moored
		defender.moored_taken += loss
	var shadowed := false
	if loss > 0 and loss >= int(defender.hp) and is_same(defender, state.player) and state.get("shadow", false):
		# Second Shadow: the first blow that would kill you leaves you standing at 1 HP.
		loss = int(defender.hp) - 1
		state.shadow = false
		shadowed = true
	defender["block"] -= absorbed
	defender["hp"] -= loss
	if loss > 0 and defender.has("fated") and burning != "fate":
		defender.fated = int(defender.fated) + loss
	if loss > 0 and is_same(defender, state.player) and defender.hp > 0 and defender.hp * 2 <= int(defender.maxHp) \
			and _relic_waiting(state, "first_bloodied"):
		# Resolved after the current queue drains, like a reshuffle.
		state["bloodiedPending"] = true
	var hit := {
		"actor": defender["name"], "target": target_index, "amount": loss,
		"absorbed": absorbed, "source": source}
	if not burning.is_empty():
		hit["status"] = burning
	if glazed > 0:
		hit["glazed"] = glazed
	if shelled > 0:
		hit["shelled"] = shelled
	if moored > 0:
		hit["moored"] = moored
	_log(state, "damage", hit)
	if target_index >= 0 and defender.has("traits") and source == state.player.name:
		EnemyTraits.enemy_hit(self, state, defender, loss, absorbed, burning)
	if target_index >= 0 and source == state.player.name:
		BossRelics.enemy_hit(self, state, defender, target_index, loss)
	if is_same(defender, state.player):
		BossRelics.player_hit(self, state, loss, absorbed, source if burning.is_empty() else burning)
	if shadowed:
		_log(state, "relic", {"id": state.rules.second_shadow})
		_gain_block(state, defender, SHADOW_GUARD)
	if loss > 0 and is_same(defender, state.player) and state.get("grudge", -1) >= 0:
		# Grudge Mirror: the acting enemy's own attack comes back at it.
		var attacker: Dictionary = state.enemies[state.grudge]
		if attacker.hp > 0 and source == attacker.name:
			_log(state, "relic", {"id": state.rules.grudge_mirror})
			_damage(state, attacker, loss, int(state.grudge), false, state.player.name)
	if moored > 0:
		_log(state, "moored", {"actor": defender.name, "target": target_index, "amount": moored})
	if loss > 0 and defender.has("gate_seals"):
		var hp_before: int = defender.hp + loss
		var broken: Array = defender.gate_seals.filter(func(seal): return defender.hp <= seal and hp_before > seal)
		if not broken.is_empty():
			_log(state, "gate_seal_break", {"actor": defender.name, "target": target_index, "seals": broken})
	if loss > 0 and defender.has("molten") and not defender.molten_spent and defender.hp > 0 \
			and defender.hp * 2 <= int(defender.maxHp):
		# Cracked to half, the Colossus's molten core floods its shell once: Block and Strength.
		defender.molten_spent = true
		_log(state, "molten", {"actor": defender.name, "target": target_index,
			"block": defender.molten, "strength": defender.molten_strength})
		_gain_block(state, defender, int(defender.molten))
		_give_status(state, defender, "strength", int(defender.molten_strength))
	if accreting and defender.hp > 0:
		# A weak hit leaves more barnacles behind: the Hulk gains Block after it lands.
		_log(state, "accrete", {"actor": defender.name, "target": target_index, "amount": defender.accrete})
		_gain_block(state, defender, int(defender.accrete))
	if defender["hp"] == 0:
		_log(state, "death", {"actor": defender["name"]})
		if target_index >= 0:
			BossRelics.enemy_died(self, state, defender, target_index)
			# Each surviving Mourner gains Strength when another enemy falls.
			for ally in state.enemies:
				if ally != defender and ally.hp > 0 and ally.has("grief"):
					_log(state, "grief", {"actor": ally.name, "fallen": defender.name, "amount": ally.grief})
					_give_status(state, ally, "strength", int(ally.grief))
		if target_index >= 0 and defender.has("burst"):
			# A dying Husk bursts against the player; Block absorbs it.
			_log(state, "burst", {"actor": defender.name, "target": target_index, "amount": defender.burst})
			_damage(state, state.player, int(defender.burst), -1, false, "")
		var excess: int = amount - absorbed - loss - moored
		var crook := _rule_relic(state, "shepherds_crook")
		if target_index >= 0 and excess > 0 and not crook.is_empty() and source == state.player.name and state.player.hp > 0:
			# Shepherd's Crook: damage past the kill carries to the enemy with the least HP.
			var weakest := -1
			for index in range(state.enemies.size()):
				if state.enemies[index].hp > 0 and (weakest < 0 or state.enemies[index].hp < state.enemies[weakest].hp):
					weakest = index
			if weakest >= 0:
				_log(state, "relic", {"id": crook})
				_damage(state, state.enemies[weakest], excess, weakest, false, state.player.name)
		if target_index >= 0 and state.player.hp > 0 and state.has("rules"):
			_on_enemy_fall(state, defender)
		var veil := _rule_relic(state, "mourning_veil")
		if target_index >= 0 and not veil.is_empty() and state.player.hp > 0 and int(defender.maxHp) >= 5:
			# Mourning Veil: each fall wounds the rest by a fifth of the fallen enemy's maximum HP.
			_log(state, "relic", {"id": veil})
			for index in range(state.enemies.size()):
				var other: Dictionary = state.enemies[index]
				if other.hp > 0 and not is_same(other, defender):
					_damage(state, other, int(defender.maxHp) / 5, index, false, state.player.name)

func _settle(state: Dictionary) -> void:
	if state.has("bell") and not state.bell.ringing and state.result == null:
		_toll_bell(state)
	if state["player"]["hp"] == 0:
		state["result"] = "defeat"
		return
	for enemy in state["enemies"]:
		if enemy["hp"] > 0:
			return
	state["result"] = "victory"

# Refit shared relics: Ash Pollen's cap, Numbing Balm's cut, Drip Clock's cap and Jeweler's Loupe's bonus.
const ASH_POLLEN_LIMIT := 4
const BALM_CUT := 3
const DRIP_CLOCK_LIMIT := 6
const LOUPE_BONUS := 4

func _strike(state: Dictionary, source: Dictionary, target_indices: Array, amount: int, hits: int = 1) -> void:
	if state.get("refracting", false) and is_same(source, state.player) and target_indices.size() == 1 and int(target_indices[0]) >= 0:
		# Refract: the attack being played splits across every enemy.
		target_indices = range(state.enemies.size())
	var loupe := 0
	if state.get("loupe", false) and is_same(source, state.player):
		# Jeweler's Loupe: the first hit of the turn's first Attack lands on every enemy it strikes 4 harder.
		state.loupe = false
		loupe = LOUPE_BONUS
		_log(state, "relic", {"id": state.rules.jewelers_loupe})
	for _hit in range(hits):
		if source["hp"] == 0:
			break
		for index in target_indices:
			# A Husk's burst can kill the player partway through an area attack.
			if source["hp"] == 0:
				break
			var target: Dictionary = state["player"] if index == -1 else state["enemies"][index]
			if target["hp"] > 0:
				var base := amount
				if index >= 0 and is_same(source, state.player) and state.has("rules"):
					base += _hero_hit_bonus(state) + (loupe if _hit == 0 else 0)
					base += _riptide_bonus(state, index)
				elif index == -1 and not is_same(source, state.player) and state.has("rules"):
					base = maxi(0, base + _foe_hit_change(state, source))
				if index == -1 and not is_same(source, state.player) and _bent_strike(state, source, base):
					continue
				var dealt := _attack_value(base, source, target)
				if index == -1 and not is_same(source, state.player) and state.has("rules"):
					dealt = _numbing_balm(state, dealt)
				if index >= 0 and is_same(source, state.player) and int(target.block) > 0 \
						and not _rule_relic(state, "sappers_ring").is_empty():
					# Sapper's Ring: your hits count double against Block.
					dealt += mini(dealt, int(target.block) / 2)
				if index >= 0 and is_same(source, state.player) and int(target.status.vulnerable) > 0 \
						and not _rule_relic(state, "cracked_loupe").is_empty():
					# Cracked Loupe: Vulnerable takes three quarters more instead of half more.
					dealt = (dealt * 7) / 6
				if index >= 0 and is_same(source, state.player) and not _rule_relic(state, "undertow").is_empty() \
						and int(target.status.weak) > 0 and int(target.status.vulnerable) == 0:
					# Undertow Charm: a Weak enemy takes the Vulnerable share of the hit.
					dealt = (dealt * 3) / 2
				if index >= 0 and is_same(source, state.player) and state.has("rules") and state.rules.has("red_ledger"):
					# Red Ledger: every hit you land is half again as hard.
					dealt = (dealt * 3) / 2
				_hit_with_block(state, target, dealt, index, source["name"])
				if dealt > 0 and index >= 0 and is_same(source, state.player) and target.hp > 0 and target.get("mantle", 0) > 0:
					_shed_mantle(state, target, index)

# Numbing Balm: the first enemy attack hit on you each turn deals 3 less damage, after Strength, Weak and Vulnerable.
func _numbing_balm(state: Dictionary, dealt: int) -> int:
	var balm := _rule_relic(state, "numbing_balm")
	if balm.is_empty() or int(state.get("balmTurn", -1)) == int(state.turn):
		return dealt
	state["balmTurn"] = int(state.turn)
	_log(state, "relic", {"id": balm})
	return maxi(0, dealt - BALM_CUT)

# Mirror sends a hit back at its attacker; a Turncoat enemy's hits land on another enemy instead.
func _bent_strike(state: Dictionary, source: Dictionary, base: int) -> bool:
	var source_index := -1
	for foe_index in range(state.enemies.size()):
		if is_same(state.enemies[foe_index], source):
			source_index = foe_index
	if source_index < 0:
		return false
	if int(state.get("mirror", 0)) > 0:
		state.mirror -= 1
		_log(state, "mirrored", {"actor": source.name, "target": source_index})
		_hit_with_block(state, source, _attack_value(base, source, source), source_index, state.player.name)
		return true
	if source.get("turncoat", false):
		var victim := source_index
		for foe_index in range(state.enemies.size()):
			var other: Dictionary = state.enemies[foe_index]
			if foe_index != source_index and other.hp > 0 and (victim == source_index or other.hp > state.enemies[victim].hp):
				victim = foe_index
		_log(state, "turncoat_strike", {"actor": source.name, "target": victim})
		_hit_with_block(state, state.enemies[victim], _attack_value(base, source, state.enemies[victim]), victim, source.name)
		return true
	return false

# Fulcrum Weight adds Dexterity to each hit; Grievance Ledger spends its stored HP on the next one.
func _hero_hit_bonus(state: Dictionary) -> int:
	var bonus := BossRelics.hit_bonus(self, state)
	if not _rule_relic(state, "fulcrum").is_empty():
		bonus += int(state.player.status.dexterity)
	if int(state.get("grievance", 0)) > 0:
		_log(state, "relic", {"id": state.rules.grievance})
		bonus += int(state.grievance)
		state.grievance = 0
	if int(state.get("steep", 0)) > 0:
		bonus += int(state.steep)
	if state.rules.has("glass_knuckles"):
		bonus += KNUCKLE_BONUS
	if int(state.get("firstHit", 0)) > 0:
		# Tamping Rod and Balance Beam land on the first hit of the Attack being played.
		bonus += int(state.firstHit)
		state.firstHit = 0
	return bonus

const TAMPING_COST := 2
const TAMPING_BONUS := 4
const BEAM_BONUS := 3
const RIPTIDE_BONUS := 2
const FULL_HAND := 3
const CAUGHT_BREATH_DAMAGE := 2

# Riptide Charm: each of your hits lands harder on an enemy that means to attack.
func _riptide_bonus(state: Dictionary, index: int) -> int:
	var charm := _rule_relic(state, "riptide")
	if charm.is_empty() or not _intends_attack(state, index):
		return 0
	_log(state, "relic", {"id": charm})
	return RIPTIDE_BONUS

# Tamping Rod adds to an Attack costing 2 or more; Balance Beam spends a Skill's setup on the next Attack.
func _prime_first_hit(state: Dictionary, card: Dictionary) -> void:
	var bonus := 0
	var rod := _rule_relic(state, "tamping_rod")
	if not rod.is_empty() and int(card.cost) >= TAMPING_COST:
		_log(state, "relic", {"id": rod})
		bonus += TAMPING_BONUS
	if state.get("beam", false):
		state.beam = false
		_log(state, "relic", {"id": state.rules.balance_beam})
		bonus += BEAM_BONUS
	if bonus > 0:
		state["firstHit"] = bonus

# Pressed Violet and Caught Breath answer the first turn each fight that ends with 3 or more cards in hand.
# Returns true when Pressed Violet keeps the hand.
func _full_hand_relics(state: Dictionary) -> bool:
	if state.result != null or state.piles.hand.size() < FULL_HAND:
		return false
	var breath := _rule_relic(state, "caught_breath")
	if not breath.is_empty() and not state.relicUsed[breath]:
		state.relicUsed[breath] = true
		_log(state, "relic", {"id": breath})
		_hit_all(state, CAUGHT_BREATH_DAMAGE * state.piles.hand.size())
		_settle(state)
	var violet := _rule_relic(state, "pressed_violet")
	if violet.is_empty() or state.relicUsed[violet]:
		return false
	state.relicUsed[violet] = true
	_log(state, "relic", {"id": violet})
	return true

# Kindred relics that act when an enemy falls.
func _on_enemy_fall(state: Dictionary, fallen: Dictionary) -> void:
	var quiver := _rule_relic(state, "splinter_quiver")
	if not quiver.is_empty():
		# Splinter Quiver: each fall leaves 2 Copper Splinters in your hand.
		_log(state, "relic", {"id": quiver})
		for _copy in range(2):
			if state.piles.hand.size() < HAND_LIMIT:
				state.piles.hand.append(_add_card(state, SPLINTER))
	var bloom := _rule_relic(state, "rot_bloom")
	if not bloom.is_empty() and int(fallen.status.poison) > 0:
		# Rot Bloom: the fallen enemy's Poison spreads to the rest.
		_log(state, "relic", {"id": bloom})
		for enemy in state.enemies:
			if enemy.hp > 0 and not is_same(enemy, fallen):
				_give_status(state, enemy, "poison", int(fallen.status.poison))
	var collector := _rule_relic(state, "debt_collector")
	if not collector.is_empty():
		_log(state, "relic", {"id": collector})
		_queue_item_effects(state, [{"kind": "energy", "amount": 1}, {"kind": "draw", "amount": 2}], collector)

# Glass Knuckles makes enemy hits land harder; Numbing Net blunts poisoned attackers.
func _foe_hit_change(state: Dictionary, source: Dictionary) -> int:
	var change := 0
	if state.rules.has("glass_knuckles"):
		change += 1
	if state.rules.has("numbing_net") and int(source.status.poison) > 0:
		change -= NUMBING_CUT
	if state.rules.has("stoic_mask") and int(state.player.block) == 0:
		change -= STOIC_CUT
	return change

# Each damaging player attack hit that leaves a Mantled enemy standing strips one
# layer and burns the attacker with 1 Scorch. Lethal hits shed nothing.
func _shed_mantle(state: Dictionary, enemy: Dictionary, index: int) -> void:
	enemy.mantle -= 1
	_log(state, "mantle_shed", {"actor": enemy.name, "target": index, "remaining": enemy.mantle})
	_give_status(state, state.player, "scorch", 1)

func _hit_with_block(state: Dictionary, target: Dictionary, damage: int, index: int, source: String) -> void:
	var had_guard: bool = index >= 0 and target.block > 0 and _enemy_move(state, index).kind == "charged_attack"
	_damage(state, target, damage, index, false, source)
	if had_guard:
		_resolve_guard_break(state, index, target)

func _resolve_guard_break(state: Dictionary, index: int, enemy: Dictionary) -> void:
	if enemy.block == 0 and enemy.hp > 0:
		_log(state, "guard_break", {"actor": enemy.name, "target": index})

func _strip_block(state: Dictionary, index: int, amount: int) -> void:
	var enemy: Dictionary = state.enemies[index]
	if enemy.hp <= 0 or enemy.block == 0:
		return
	var had_guard: bool = _enemy_move(state, index).kind == "charged_attack"
	var removed := mini(amount, int(enemy.block))
	enemy.block -= removed
	_log(state, "strip_block", {"actor": enemy.name, "target": index, "amount": removed})
	if had_guard:
		_resolve_guard_break(state, index, enemy)

func _gain_block(state: Dictionary, target: Dictionary, amount: int) -> void:
	if state.has("bossRelics") and amount > 0 and not is_same(target, state.player):
		# Shackle Mark (boss engine group): the hero takes Block an enemy would gain.
		amount = BossRelics.EngineGroup.enemy_gain(self, state, "block", amount)
		if amount <= 0:
			return
	target["block"] += amount
	_log(state, "block", {"actor": target["name"], "amount": amount})
	if amount >= 2 and not is_same(target, state.player) and state.player.hp > 0:
		var gauge := _rule_relic(state, "envy_gauge")
		if not gauge.is_empty():
			_log(state, "relic", {"id": gauge})
			_gain_block(state, state.player, amount / 2)

const REFLUX_KEYS := ["weak", "vulnerable", "poison", "scorch"]

func _give_status(state: Dictionary, target: Dictionary, key: String, amount: int) -> void:
	if target["hp"] == 0:
		return
	if state.has("bossRelics") and key == "strength" and amount > 0 and not is_same(target, state.player):
		# Shackle Mark (boss engine group): the hero takes Strength an enemy would gain.
		amount = BossRelics.EngineGroup.enemy_gain(self, state, "strength", amount)
		if amount <= 0:
			return
	if key == "vulnerable" and amount > 0 and not is_same(target, state.player) and state.has("rules") and state.rules.has("tolling_hammer"):
		# Tolling Hammer: Vulnerable you apply lasts a turn longer.
		amount += 1
	target["status"][key] += amount
	_log(state, "status", {"actor": target["name"], "key": key, "amount": amount})
	if amount > 0 and key in REFLUX_KEYS and is_same(target, state.player) and _relic_waiting(state, "first_debuffed"):
		# Resolved after the current queue drains, or after the debuffing enemy's turn.
		state["debuffPending"] = true
	if amount > 0 and key == "strength" and not is_same(target, state.player) and _relic_waiting(state, "first_enemy_strength"):
		state["enemyStrengthPending"] = true
	if amount > 0 and key in ["weak", "vulnerable"] and is_same(target, state.player) and not _spiting:
		var lens := _rule_relic(state, "spite_lens")
		if not lens.is_empty():
			# Spite Lens: Weak or Vulnerable you gain lands on every enemy too.
			_spiting = true
			_log(state, "relic", {"id": lens})
			for enemy in state.enemies:
				if enemy.hp > 0:
					_give_status(state, enemy, key, amount)
			_spiting = false
	if amount > 0 and key in ["poison", "scorch"] and not is_same(target, state.player) and not _pollinating:
		var pollen := _rule_relic(state, "cinder_pollen")
		if not pollen.is_empty():
			_pollinating = true
			_log(state, "relic", {"id": pollen})
			_give_status(state, target, "scorch" if key == "poison" else "poison", 1)
			_pollinating = false
	if target.has("reflux") and amount > 0 and key in REFLUX_KEYS and state.player.hp > 0:
		# The Smelter throws part of each debuff straight back at the player.
		var returned := mini(int(target.reflux), amount)
		_log(state, "reflux", {"actor": target.name, "key": key, "amount": returned})
		_give_status(state, state.player, key, returned)

func _copy_poison(state: Dictionary, source_index: int, limit: int) -> void:
	var source: Dictionary = state.enemies[source_index]
	var amount := mini(limit, source.status.poison)
	if source.hp <= 0 or amount == 0:
		return
	var recipients: Array[Dictionary] = []
	for index in range(state.enemies.size()):
		if index != source_index and state.enemies[index].hp > 0:
			recipients.append(state.enemies[index])
	if recipients.is_empty():
		return
	_log(state, "poison_copy", {"actor": source.name, "target": source_index, "amount": amount, "recipients": recipients.size()})
	for enemy in recipients:
		_give_status(state, enemy, "poison", amount)

# Pupate sets the top card of the discard pile aside. It comes back upgraded and free for that turn.
func _pupate(state: Dictionary, turns: int) -> void:
	if not state.has("cocoons") or state.piles.discard.is_empty():
		return
	var instance: Dictionary = state.piles.discard.pop_back()
	state.cocoons.append({"instance": instance, "wait": turns})
	_log(state, "pupate", {"actor": state.player.name, "card": _card_of(instance).name, "uid": instance.uid, "turns": turns})

func _emerge_cocoons(state: Dictionary) -> void:
	if state.get("cocoons", []).is_empty():
		return
	var waiting := []
	var emerging := []
	for cocoon in state.cocoons:
		cocoon.wait -= 1
		(emerging if cocoon.wait <= 0 else waiting).append(cocoon)
	state.cocoons = waiting
	for cocoon in emerging:
		var instance: Dictionary = cocoon.instance
		instance["upgraded"] = instance.upgraded or definitions[instance.card].has("upgrade")
		instance["free"] = true
		var pile: Array = state.piles.hand if state.piles.hand.size() < HAND_LIMIT else state.piles.discard
		pile.append(instance)
		state.emerged = int(state.get("emerged", 0)) + 1
		_log(state, "emerge", {"actor": state.player.name, "card": _card_of(instance).name, "uid": instance.uid})
		if not _rule_relic(state, "chrysalis_pin").is_empty():
			_log(state, "relic", {"id": state.rules.chrysalis_pin})
			_draw(state, 1)
		for power in _power_triggers(state, "on_emerge"):
			if state.player.hp > 0:
				_queue_item_effects(state, power.effects, power.source)

# Powers that repeat a list of effects, one entry per copy in play.
func _power_triggers(state: Dictionary, kind: String) -> Array:
	var found := []
	for instance in state.piles.powers:
		var card := _card_of(instance)
		for effect in card.effects:
			if effect.kind == kind:
				found.append({"source": card.name, "effects": effect.effects})
	return found

static func uses_kinds(definition: Dictionary, kinds: Array) -> bool:
	var effects: Array = definition.get("effects", []) + definition.get("upgrade", {}).get("effects", [])
	return _effects_use(effects, kinds)

static func _effects_use(effects: Array, kinds: Array) -> bool:
	for effect in effects:
		if effect is Dictionary and (effect.get("kind") in kinds or (effect.get("effects") is Array and _effects_use(effect.effects, kinds))):
			return true
	return false

func _tick_damage_over_time(state: Dictionary, target: Dictionary, target_index: int) -> void:
	for key in ["poison", "scorch"]:
		var amount: int = target["status"][key]
		if amount > 0:
			_damage(state, target, amount, target_index, true, "", key)
			if key == "scorch" and target_index >= 0 and target.hp > 0 and not _power_effects(state, "scorch_hold").is_empty():
				_log(state, "scorch_hold", {"actor": target.name, "target": target_index, "amount": amount})
			elif key == "poison" and target_index >= 0 and target.hp > 0 and not _power_effects(state, "rot_lock").is_empty():
				# Rot Lock: enemy Poison never wears down.
				pass
			elif key == "poison" and target_index >= 0 and int(state.turn) % 2 == 0 and target.hp > 0 \
					and not _rule_relic(state, "steady_drip").is_empty():
				# Steady Drip: enemy Poison only wears down on odd turns.
				_log(state, "relic", {"id": state.rules.steady_drip})
			else:
				target["status"][key] -= 1
				if target_index < 0 and target["status"][key] > 0 and state.has("rules") and state.rules.has("quickwater"):
					target["status"][key] -= 1

static func any_weak(enemies: Array) -> bool:
	return enemies.any(func(enemy): return enemy.hp > 0 and enemy.status.weak > 0)

static func any_vulnerable(enemies: Array) -> bool:
	return enemies.any(func(enemy): return enemy.hp > 0 and enemy.status.vulnerable > 0)

static func _uses_peal(definition: Dictionary) -> bool:
	var effects: Array = definition.get("effects", []) + definition.get("upgrade", {}).get("effects", [])
	return effects.any(func(effect): return effect is Dictionary and effect.get("kind") == "peal")

# The most Poison on any living enemy, for Festering checks.
static func most_poison(enemies: Array) -> int:
	var most := 0
	for enemy in enemies:
		if enemy.hp > 0:
			most = maxi(most, int(enemy.status.poison))
	return most

static func any_scorched(enemies: Array) -> bool:
	return enemies.any(func(enemy): return enemy.hp > 0 and enemy.status.scorch > 0)

func _tick_duration(target: Dictionary, hold_vulnerable := false) -> void:
	for key in DURATION_STATUSES:
		if key == "vulnerable" and hold_vulnerable:
			continue
		if target["status"][key] > 0:
			target["status"][key] -= 1

func _start_player(state: Dictionary, draw_count := TURN_DRAW, retained_count := 0) -> void:
	state["turn"] += 1
	if state.has("alchemy"):
		state.alchemy.lastTurn = state.alchemy.played
		state.alchemy.played = []
		state.alchemy.lastPlay = {}
		state.alchemy.playBlock = 0
	_keep_set_block(state)
	if state.has("traitPlays"):
		EnemyTraits.turn_start(self, state)
	if state.has("bell") and not state.get("muffled", false):
		_bell_turn_start(state)
	if state.has("crucible"):
		_crucible_turn_start(state)
	if state.has("orrery"):
		_orrery_turn_reset(state)
	BossRelics.turn_start(self, state)
	if state.has("mirror"):
		state.mirror = 0
	if state.has("twinNext"):
		state.twinNext = 0
	if state.has("refractNext"):
		state.refractNext = 0
	for foe in state.enemies:
		if foe.has("turncoat"):
			foe.erase("turncoat")
	if state.has("lastCardType"):
		# Thread Memory keeps the last card's type, so a Follow can answer last turn's card.
		if _power_effects(state, "thread_carry").is_empty():
			state["lastCardType"] = ""
		state["follows"] = 0
	if state.has("turnTypes"):
		# A Pattern reads your latest cards across turns, so the end of one turn can set up the next.
		state.patterns = 0
	if state.has("omensKept"):
		state.omensKept = 0
	if state.has("mimicType"):
		state.mimicType = ""
	if state.has("turnAttacks"):
		state.turnAttacks = 0
	if state.has("verdictEvidence"):
		state.verdictEvidence = 0
	if state.has("cardsPlayedThisTurn"):
		state.cardsPlayedThisTurn = 0
	if state.has("turnCards"):
		state.turnCards = 0
	if state.has("turnPlays"):
		state.turnPlays = 0
	if state.has("forkPlays"):
		state.forkPlays = 0
	_tick_damage_over_time(state, state["player"], -1)
	_settle(state)
	_flush_relic_triggers(state)
	if state["result"] != null:
		return
	state["energy"] = START_ENERGY - state["drainedEnergy"]
	state["drainedEnergy"] = 0
	if state.has("borrowed"):
		var repaid := 0
		var waiting := []
		for entry in state.borrowed:
			if int(entry.turn) == int(state.turn):
				repaid += int(entry.amount)
			else:
				waiting.append(entry)
		state.borrowed = waiting
		if repaid > 0:
			_log(state, "relic", {"id": state.rules.borrowed_hour})
			state.energy += repaid
			_log(state, "energy", {"source": state.rules.borrowed_hour, "amount": repaid})
	for enemy in state.enemies:
		if enemy.has("requiem_mark"):
			enemy.requiem_mark = enemy.hp
		if enemy.has("stoke"):
			enemy.struck = false
		if enemy.has("moorings"):
			enemy.moored_taken = 0
	if state.get("kept", 0) > 0 and _trigger_kept_blast(state):
		_settle(state)
		_flush_relic_triggers(state)
		if state.result != null:
			return
	_apply_opening_powers(state, retained_count)
	if state.get("lull", 0) > 0:
		var lulled := mini(int(state.lull), draw_count - 1)
		state.lull = 0
		if lulled > 0:
			draw_count -= lulled
			_log(state, "lulled", {"amount": lulled})
	_draw(state, draw_count)
	if state.has("orrery") and not state.get("muffled", false):
		_orrery_dawn(state)
	_emerge_cocoons(state)
	if state.has("chrysalis"):
		_chrysalis_turn_start(state)
	BossRelics.after_draw(self, state)
	_log(state, "turn", {"turn": state["turn"]})
	if state.has("bead"):
		state.bead = {"type": "", "draws": 0}
	if state.has("top"):
		state.top = 0
	if state.has("twin"):
		state.twin = false
	if state.has("gong"):
		state.gong = 0
	if state.has("beam"):
		state.beam = false
	var coin := _rule_relic(state, "morning_coin")
	if not coin.is_empty() and not state.piles.hand.is_empty() and int(state.turn) % 2 == 1:
		# Morning Coin: on odd turns the opening hand is cheaper until the first card of the turn is played.
		_log(state, "relic", {"id": coin})
		for instance in state.piles.hand:
			instance["cut"] = int(instance.get("cut", 0)) + 1
			instance["eager"] = true
	_flush_relic_triggers(state)
	var clock := _rule_relic(state, "drip_clock")
	if not clock.is_empty():
		# Drip Clock: Block equal to the turn number, up to 6.
		_log(state, "relic", {"id": clock})
		_gain_block(state, state.player, mini(DRIP_CLOCK_LIMIT, int(state.turn)))
	for id in state.relics:
		if relic_definitions[id].trigger == "each_turn":
			if relic_definitions[id].effects.all(func(effect): return _pays_nothing(state, effect)):
				continue
			_log(state, "relic", {"id": id})
			_queue_item_effects(state, relic_definitions[id].effects, id)
	if state["turn"] == 2:
		_trigger_relics(state, "turn_two")
	if state["turn"] == 3:
		_trigger_relics(state, "turn_three")
	if state["turn"] == 4:
		_trigger_relics(state, "turn_four")
	if state.get("cleanRoundPending", false):
		state.erase("cleanRoundPending")
		_trigger_relics(state, "first_clean_round")
		_settle_after_relics(state)
	_count_tally(state, "turn")
	_settle_after_relics(state)
	if state.result != null:
		return
	if state.has("alchemy") and not state.alchemy.nextTurn.is_empty():
		var due: Array = state.alchemy.nextTurn
		state.alchemy.nextTurn = []
		for entry in due:
			if entry.turns > 1:
				state.alchemy.nextTurn.append({"source": entry.source, "effects": entry.effects, "turns": entry.turns - 1})
			_queue_item_effects(state, entry.effects, entry.source)
		_settle(state)
		if state.result != null:
			return
	var rising_strength: int = state.get("turnFourEnemyStrength", 0)
	if state.turn == 4 and rising_strength > 0:
		for enemy in state.enemies:
			_give_status(state, enemy, "strength", rising_strength)
	if not state.get("omens", []).is_empty():
		for _omen in range(_ready_omens_first(state)):
			state.actionQueue.append({"type": "resolve_omen"})
		var first_omen: int = state.events.size()
		_drain_action_queue(state)
		_count_tally(state, "omen", _events_since(state, first_omen, "omen_resolve").size())
		if state.result == null and not state.omens.is_empty():
			_trigger_far_guard(state)
	_resolve_fate(state)

# Fated enemies lose again, at dawn after any Omens, the HP they lost since they were marked, up to the cap.
func _resolve_fate(state: Dictionary) -> void:
	if state.result != null:
		return
	var struck := false
	for index in range(state.enemies.size()):
		var foe: Dictionary = state.enemies[index]
		if not foe.has("fated"):
			continue
		var owed: int = mini(int(foe.fated), int(foe.fate_cap))
		foe.erase("fated")
		foe.erase("fate_cap")
		if owed > 0 and foe.hp > 0:
			_log(state, "fate", {"actor": foe.name, "target": index, "amount": owed})
			_damage(state, foe, owed, index, true, state.player.name, "fate")
			struck = true
	if struck:
		_settle(state)
		_flush_relic_triggers(state)

# Far Omens on their first dawn move behind the others and stay queued. Returns how many are ready.
func _ready_omens_first(state: Dictionary) -> int:
	var waiting: Array = state.omens.filter(func(omen): return omen.get("wait", 0) > 0)
	if waiting.is_empty():
		return state.omens.size()
	var ready: Array = state.omens.filter(func(omen): return omen.get("wait", 0) == 0)
	for omen in waiting:
		omen.erase("wait")
	state.omens = ready + waiting
	return ready.size()

# Every copy answers each Omen still waiting after dawn. Dexterity applies once per copy.
func _trigger_far_guard(state: Dictionary) -> void:
	for power in _power_effects(state, "far_guard"):
		var amount := maxi(0, power.amount * state.omens.size() + int(state.player.status.dexterity))
		_log(state, "far_guard", {"actor": state.player.name, "source": power.source, "amount": amount})
		_gain_block(state, state.player, amount)

func _apply_opening_powers(state: Dictionary, retained_count: int) -> void:
	var player: Dictionary = state.player
	var exhaust_count: int = state.piles.exhaust.size()
	for instance in state.piles.powers:
		var card := _card_of(instance)
		for effect in card.effects:
			if effect.kind == "opening_heat":
				_gain_heat(state, effect.amount, card.name)
				continue
			if effect.kind == "turn_poison":
				_log(state, "turn_poison", {"actor": player.name, "source": card.name, "amount": effect.amount})
				for enemy in state.enemies:
					if enemy.hp > 0:
						_give_status(state, enemy, "poison", effect.amount)
				continue
			if effect.kind == "turn_wind":
				_wind(state, effect.amount, card.name)
				continue
			if effect.kind == "turn_splinter":
				_log(state, "turn_splinter", {"actor": player.name, "source": card.name, "amount": effect.amount})
				_card_effect(state, {"kind": "create", "card": SPLINTER, "amount": effect.amount}, -1)
				continue
			if effect.kind == "turn_shard":
				_log(state, "turn_shard", {"actor": player.name, "source": card.name, "amount": effect.amount})
				_card_effect(state, {"kind": "create", "card": SHARD, "amount": effect.amount}, -1)
				continue
			if effect.kind == "turn_mote":
				_log(state, "turn_mote", {"actor": player.name, "source": card.name, "amount": effect.amount})
				_card_effect(state, {"kind": "create", "card": MOTE, "amount": effect.amount}, -1)
				continue
			if effect.kind not in OPENING_GUARD_EFFECTS:
				continue
			var by_retain: bool = effect.kind == "retain_guard"
			var count := retained_count if by_retain else exhaust_count
			var bonus := mini(effect.limit, effect.bonus * count)
			var amount := maxi(0, effect.amount + bonus + player.status.dexterity)
			var event := {"actor": player.name, "source": card.name, "amount": amount}
			event["retained" if by_retain else "exhausted"] = count
			_log(state, effect.kind, event)
			_gain_block(state, player, amount)

# Heat Cap powers raise the limit on held Heat for the rest of the fight.
func heat_limit(state: Dictionary) -> int:
	if state.has("crucible"):
		return CRUCIBLE_HEAT_LIMIT
	var raised := 0
	for power in _power_effects(state, "heat_cap"):
		raised += power.amount
	return Characters.HEAT_LIMIT + mini(HEAT_CAP_LIMIT, raised)

func _gain_heat(state: Dictionary, amount: int, power_name := "") -> void:
	var player: Dictionary = state.player
	if not player.has("heat"):
		return
	if state.has("crucible"):
		return _crucible_gain_heat(state, amount, power_name)
	var gained := mini(amount, heat_limit(state) - int(player.heat))
	var core := _rule_relic(state, "overheat_core")
	var vented := _heaviest_enemy(state) if amount > maxi(0, gained) and not core.is_empty() and player.hp > 0 else -1
	if vented >= 0:
		# Overheated Core: Heat past the cap scalds the enemy with the most HP.
		_log(state, "relic", {"id": core})
		_damage(state, state.enemies[vented], OVERHEAT_DAMAGE * (amount - maxi(0, gained)), vented, false, player.name)
	if gained > 0:
		player.heat += gained
		var event := {"actor": player.name, "amount": gained}
		if not power_name.is_empty():
			event["source"] = power_name
		_log(state, "heat" if power_name.is_empty() else "opening_heat", event)

func _return_from_discard(state: Dictionary, card_type: String) -> void:
	var hand: Array = state.piles.hand
	if hand.size() >= HAND_LIMIT:
		return
	var discard: Array = state.piles.discard
	var index := _last_discard_index(discard, card_type)
	if index >= 0:
		var returned: Dictionary = discard.pop_at(index)
		hand.append(returned)
		_log(state, "return_discard", {"actor": state.player.name, "card": _card_of(returned).name, "uid": returned.uid})

func _last_discard_index(discard: Array, card_type: String) -> int:
	for index in range(discard.size() - 1, -1, -1):
		if _card_of(discard[index]).type == card_type:
			return index
	return -1

func _last_basic_discard_index(state: Dictionary) -> int:
	var basics: Array = Characters.profile(state.get("character", Characters.BELLKEEPER)).starter_basics
	var discard: Array = state.piles.discard
	for index in range(discard.size() - 1, -1, -1):
		if discard[index].card in basics:
			return index
	return -1

func _ready_turn_powers(state: Dictionary, kind: String, turn_offset := 0) -> Array:
	var ready := []
	var turn_field: String = TURN_POWER_FIELDS.get(kind, "")
	for instance in state.piles.powers:
		if not turn_field.is_empty() and instance.get(turn_field, 0) == state.turn + turn_offset:
			continue
		var card := _card_of(instance)
		var amount := 0
		for effect in card.effects:
			if effect.kind == kind:
				amount += int(effect.amount)
		if amount > 0:
			ready.append({"instance": instance, "source": card.name, "amount": amount})
	return ready

func _feed_kiln(state: Dictionary, count := 1) -> void:
	var kiln := _rule_relic(state, "kiln_mouth")
	if kiln.is_empty() or state.player.hp <= 0:
		return
	for _card in range(count):
		var heaviest := _heaviest_enemy(state)
		if heaviest < 0:
			return
		_log(state, "relic", {"id": kiln})
		_damage(state, state.enemies[heaviest], KILN_MOUTH_DAMAGE, heaviest, false, state.player.name)

func _trigger_exhaust_strength(state: Dictionary) -> void:
	_feed_kiln(state)
	if state.player.hp <= 0:
		return
	for power in _ready_turn_powers(state, "exhaust_strength"):
		power.instance[TURN_POWER_FIELDS.exhaust_strength] = state.turn
		_log(state, "exhaust_strength", {"actor": state.player.name, "source": power.source, "amount": power.amount})
		_give_status(state, state.player, "strength", power.amount)

func _trigger_guard_powers(state: Dictionary, kind: String) -> void:
	if state.player.hp <= 0:
		return
	for power in _ready_turn_powers(state, kind):
		power.instance[TURN_POWER_FIELDS[kind]] = state.turn
		var amount := maxi(0, power.amount + state.player.status.dexterity)
		_log(state, kind, {"actor": state.player.name, "source": power.source, "amount": amount})
		_gain_block(state, state.player, amount)

func _trigger_thread_rewards(state: Dictionary) -> void:
	for power in _power_effects(state, "thread_reward"):
		if power.amount != state.follows or state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			continue
		_log(state, "thread_reward", {"actor": state.player.name, "source": power.source, "follows": power.amount})
		_queue_item_effects(state, [{"kind": "energy", "amount": 1}, {"kind": "draw", "amount": 1}], power.source)

# Lists each played Power's effect on its own, because thresholds and per-copy events must not be summed.
func _power_effects(state: Dictionary, kind: String) -> Array:
	var found := []
	for instance in state.piles.powers:
		var card := _card_of(instance)
		for effect in card.effects:
			if effect.kind == kind:
				found.append({"source": card.name, "amount": int(effect.amount)})
	return found

# Every copy answers every card that Tempers, so this is not limited to once each turn.
func _trigger_temper_blast(state: Dictionary) -> void:
	for power in _ready_turn_powers(state, "temper_blast"):
		if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			return
		_log(state, "temper_blast", {"actor": state.player.name, "source": power.source, "amount": power.amount})
		for index in range(state.enemies.size()):
			if state.enemies[index].hp > 0 and state.player.hp > 0:
				_hit_with_block(state, state.enemies[index], power.amount, index, state.player.name)

func _trigger_mote_blast(state: Dictionary) -> void:
	for power in _power_effects(state, "mote_blast"):
		if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			return
		_log(state, "mote_blast", {"actor": state.player.name, "source": power.source, "amount": power.amount})
		for index in range(state.enemies.size()):
			if state.enemies[index].hp > 0 and state.player.hp > 0:
				_hit_with_block(state, state.enemies[index], power.amount, index, state.player.name)

# Set lets that much Block last into the next turn. Set from cards is used up by the turn change.
func _keep_set_block(state: Dictionary) -> void:
	var held_over: int = state.get("setBlock", 0)
	for power in _power_effects(state, "turn_set"):
		held_over += power.amount
	var keel := _rule_relic(state, "ballast_keel")
	if not keel.is_empty() and int(state.player.block) >= 3:
		_log(state, "relic", {"id": keel})
		held_over += int(state.player.block) / 3
	if state.has("bossRelics"):
		# Second Skin (boss engine group) keeps all Block.
		held_over += BossRelics.EngineGroup.kept_block(state)
	var kept := mini(int(state.player.block), held_over)
	state.player.block = kept
	state.erase("setBlock")
	state.erase("kept")
	if kept > 0:
		state["kept"] = kept
		_log(state, "kept_block", {"actor": state.player.name, "amount": kept})
		for power in _power_effects(state, "kept_heat"):
			_gain_heat(state, kept / int(power.amount), power.source)

static func sets_block(effects: Array) -> bool:
	return effects.any(func(effect): return effect.kind in ["set_block", "turn_set"] \
		or (effect.get("effects") is Array and sets_block(effect.effects)))

static func kept_damage(amount: int, kept: int) -> int:
	return mini(amount, kept)

func _trigger_kept_blast(state: Dictionary) -> bool:
	var fired := false
	for power in _power_effects(state, "kept_blast"):
		if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			break
		fired = true
		var damage := kept_damage(power.amount, state.kept)
		_log(state, "kept_blast", {"actor": state.player.name, "source": power.source, "amount": damage})
		for index in range(state.enemies.size()):
			if state.enemies[index].hp > 0 and state.player.hp > 0:
				_hit_with_block(state, state.enemies[index], damage, index, state.player.name)
	return fired

# The Omens that will resolve at dawn, with the front one repeated for each Second Dawn in play.
static func dawn_omens(visible: Dictionary) -> Array:
	var waiting: Array = visible.get("omens", []).filter(func(omen): return omen.get("wait", 0) == 0)
	if not waiting.is_empty():
		for _echo in range(visible.get("dawn_echo", 0)):
			waiting.push_front(waiting[0])
	return waiting

# A Dust Mote always exhausts when played, so the Exhaust pile counts the ones played this fight.
static func motes_played(exhaust: Array) -> int:
	return exhaust.filter(func(item): return item.card == MOTE).size()

# A Glass Shard always exhausts when played, so the Exhaust pile counts the ones played this fight.
static func shards_played(exhaust: Array) -> int:
	return exhaust.filter(func(item): return item.card == SHARD).size()

static func exhaust_bonus(effect: Dictionary, exhausted: int) -> int:
	return mini(effect.limit, effect.bonus * exhausted)

# Strength is added once by every hit, so only the extra copies are added here.
static func heavy_damage(effect: Dictionary, strength: int) -> int:
	return effect.amount + strength * (effect.bonus - 1)

static func held_bonus(effect: Dictionary, held: int) -> int:
	return mini(effect.limit, effect.bonus * held)

# Winding counts as extra turns for every Retain card in hand.
func _wind(state: Dictionary, amount: int, source: String) -> void:
	var wound := 0
	for instance in state.piles.hand:
		var card := _card_of(instance)
		if card.get("retain", false) and not card.get("ethereal", false):
			instance["held"] = instance.get("held", 0) + amount
			wound += 1
	if wound > 0:
		_log(state, "wind", {"actor": state.player.name, "source": source, "amount": amount, "cards": wound})

static func omen_bonus(effect: Dictionary, pending: int) -> int:
	return mini(effect.limit, effect.bonus * pending)

# Every copy answers every Omen, whether it resolves at dawn or is Unsealed. Repeats do not count.
func _trigger_omen_wards(state: Dictionary) -> void:
	for power in _power_effects(state, "omen_ward"):
		if state.player.hp <= 0:
			return
		var amount := maxi(0, power.amount + state.player.status.dexterity)
		_log(state, "omen_ward", {"actor": state.player.name, "source": power.source, "amount": amount})
		_gain_block(state, state.player, amount)

# Every copy answers every Omen that is Unsealed, after that Omen's own effects.
func _trigger_unseal_blast(state: Dictionary) -> void:
	for power in _power_effects(state, "unseal_blast"):
		if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			return
		_log(state, "unseal_blast", {"actor": state.player.name, "source": power.source, "amount": power.amount})
		for index in range(state.enemies.size()):
			if state.enemies[index].hp > 0 and state.player.hp > 0:
				_hit_with_block(state, state.enemies[index], power.amount, index, state.player.name)

static func draw_pile_bonus(effect: Dictionary, remaining: int) -> int:
	match effect.kind:
		"attack_empty_draw":
			return effect.bonus if remaining == 0 else 0
		"block_deep_draw":
			@warning_ignore("integer_division")
			return mini(effect.limit, remaining / int(effect.step))
	return 0

func _card_effect(state: Dictionary, effect: Dictionary, enemy_index: int, block_before_play := 0) -> void:
	var player: Dictionary = state["player"]
	var amount: int = effect.get("amount", 0)
	if effect.kind in ["attack_empty_draw", "block_deep_draw"]:
		var remaining: int = state.piles.draw.size()
		var bonus := draw_pile_bonus(effect, remaining)
		if bonus > 0:
			amount += bonus
			_log(state, "draw_bonus", {"actor": player.name, "amount": bonus, "remaining": remaining, "effect": effect.kind})
	if state.has("crucible"):
		amount += crucible_tint_bonus(state.crucible, effect.kind)
	match effect["kind"]:
		"x":
			# A card played for free from outside the hand carries its own count. Otherwise it is the last X paid.
			for _time in range(int(effect.get("times", state.get("x", 0))) + amount):
				var aim := enemy_index
				if aim >= 0 and state.enemies[aim].hp <= 0 and _needs_target(effect.effects, ""):
					aim = _first_living(state)
					if aim < 0:
						break
				_apply_card_bonuses(state, effect.effects, aim)
		"extra_turn":
			state["extraTurn"] = true
			_log(state, "extra_turn", {"actor": player.name})
		"bell":
			_bell_effect(state, effect, enemy_index)
		"crucible":
			_crucible_effect(state, effect, enemy_index)
		"orrery":
			_orrery_effect(state, effect, enemy_index)
		"chrysalis":
			_chrysalis_effect(state, effect, enemy_index)
		"attack", "attack_empty_draw":
			_strike(state, player, [enemy_index], amount, effect.get("hits", 1))
		"attack_guard":
			var bonus: int = effect["bonus"] if state["enemies"][enemy_index]["block"] > 0 else 0
			_strike(state, player, [enemy_index], amount + bonus, effect.get("hits", 1))
		"attack_poison":
			var bonus := mini(effect.bonus, state.enemies[enemy_index].status.poison)
			_strike(state, player, [enemy_index], amount + bonus, effect.get("hits", 1))
		"attack_own_block":
			var bonus := mini(effect.bonus, floori(player.block / 2.0))
			_strike(state, player, [enemy_index], amount + bonus, effect.get("hits", 1))
		"attack_thread":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(state.get("follows", 0)))
		"attack_plays":
			# The card being played already counts as one of this turn's plays.
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * maxi(0, int(state.get("turnPlays", 1)) - 1), effect.get("hits", 1))
		"block_plays":
			_gain_block(state, player, maxi(0, amount + int(effect.bonus) * maxi(0, int(state.get("turnPlays", 1)) - 1) + int(player.status.dexterity)))
		"attack_patterns":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(state.get("patterns", 0)), effect.get("hits", 1))
		"block_patterns":
			_gain_block(state, player, maxi(0, amount + int(effect.bonus) * int(state.get("patterns", 0)) + int(player.status.dexterity)))
		"attack_emerged":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(state.get("emerged", 0)), effect.get("hits", 1))
		"attack_rot":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(state.enemies[enemy_index].status.poison), effect.get("hits", 1))
		"pupate":
			_pupate(state, amount)
		"pattern":
			if pattern_ready(effect.order, state.get("turnTypes", [])):
				state.patterns = int(state.get("patterns", 0)) + 1
				state.patternsFight = int(state.get("patternsFight", 0)) + 1
				_log(state, "pattern", {"actor": player.name, "order": effect.order})
				if not _rule_relic(state, "silk_loom").is_empty() and not state.piles.discard.is_empty():
					# Silk Loom: each Pattern wraps the top of your discard pile for a turn.
					_log(state, "relic", {"id": state.rules.silk_loom})
					_pupate(state, 1)
				_apply_card_bonuses(state, effect.effects, enemy_index)
				for power in _power_triggers(state, "on_pattern"):
					for bonus in power.effects:
						state.actionQueue.append({"type": "item_effect", "source": power.source, "effect": bonus.duplicate(true), "target": -1})
		"attack_thread_hits":
			_strike(state, player, [enemy_index], amount, 1 + mini(effect.limit, int(state.get("follows", 0))))
		"block_thread":
			_gain_block(state, player, maxi(0, amount + int(effect.bonus) * int(state.get("follows", 0)) + int(player.status.dexterity)))
		"burst_poison":
			var host: Dictionary = state.enemies[enemy_index]
			var stacks: int = host.status.poison
			if host.hp > 0 and stacks > 0:
				host.status.poison = 0
				_log(state, "burst_poison", {"actor": player.name, "target": enemy_index, "stacks": stacks, "amount": stacks * amount})
				_hit_with_block(state, host, stacks * amount, enemy_index, player.name)
		"attack_shatter":
			var lost := mini(effect.limit, int(player.block))
			player.block -= lost
			if lost > 0:
				_log(state, "shatter", {"actor": player.name, "amount": lost})
			_strike(state, player, [enemy_index], amount + lost)
		"set_block":
			state["setBlock"] = int(state.get("setBlock", 0)) + amount
			_log(state, "set_block", {"actor": player.name, "amount": amount})
		"kept":
			if state.get("kept", 0) > 0:
				_log(state, "kept", {"actor": player.name})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"attack_heat":
			_strike(state, player, [enemy_index], amount + int(player.get("heat", 0)))
		"attack_drain":
			var prey: Dictionary = state.enemies[enemy_index]
			var hp_before: int = prey.hp
			_strike(state, player, [enemy_index], amount)
			var drained: int = hp_before - prey.hp
			if drained > 0 and player.hp > 0:
				_log(state, "drain", {"actor": player.name, "target": enemy_index, "amount": drained})
				_gain_block(state, player, drained)
		"attack_fault":
			_strike(state, player, [enemy_index], amount + (int(effect.bonus) if state.enemies[enemy_index].status.vulnerable > 0 else 0))
		"bend":
			_apply_item_effect(state, effect.effect, "card", enemy_index)
		"mirror":
			state["mirror"] = int(state.get("mirror", 0)) + amount
			_log(state, "mirror", {"actor": player.name, "amount": state.mirror})
		"turncoat":
			var turned: Dictionary = state.enemies[enemy_index]
			if turned.hp > 0:
				turned["turncoat"] = true
				_log(state, "turncoat", {"actor": turned.name, "target": enemy_index})
		"intent_hit":
			_strike(state, player, [enemy_index], amount + intended_damage(state, enemy_index, int(effect.get("limit", 0))))
		"intent_block":
			var incoming := 0
			for foe_index in range(state.enemies.size()):
				incoming += intended_damage(state, foe_index)
			if effect.has("limit"):
				incoming = mini(incoming, int(effect.limit))
			_gain_block(state, player, amount + incoming)
		"loan":
			_draw(state, amount)
			state["lull"] = int(state.get("lull", 0)) + amount
			_log(state, "loan", {"actor": player.name, "amount": amount})
		"cast_top":
			for _cast in range(amount):
				if state.piles.draw.is_empty() or player.hp <= 0 or not state.enemies.any(func(foe): return foe.hp > 0):
					break
				_cast_free(state, state.piles.draw.pop_back(), enemy_index)
		"rewind":
			var rewound := 0
			for _step in range(amount):
				if state.piles.discard.is_empty():
					break
				state.piles.draw.append(state.piles.discard.pop_back())
				rewound += 1
			_log(state, "rewind", {"actor": player.name, "amount": rewound})
		"hatch":
			for cocoon in state.get("cocoons", []):
				cocoon.wait = 1
			_emerge_cocoons(state)
		"metamorph":
			_metamorph(state, amount, str(effect.rarity))
		"block_poison":
			var rot := 0
			for foe in state.enemies:
				if foe.hp > 0:
					rot += int(foe.status.poison)
			_gain_block(state, player, amount + mini(rot, int(effect.limit)))
		"invert_block":
			var shelled: Dictionary = state.enemies[enemy_index]
			var shell: int = shelled.block
			if shelled.hp > 0 and shell > 0:
				_strip_block(state, enemy_index, shell)
				_give_status(state, shelled, "poison", shell)
		"refract":
			state["refractNext"] = int(state.get("refractNext", 0)) + amount
			_log(state, "refract", {"actor": player.name, "amount": state.refractNext})
		"twin_next":
			state["twinNext"] = int(state.get("twinNext", 0)) + amount
			_log(state, "twin_next", {"actor": player.name, "amount": state.twinNext})
		"fate":
			var doomed: Dictionary = state.enemies[enemy_index]
			if doomed.hp > 0:
				doomed["fated"] = int(doomed.get("fated", 0))
				doomed["fate_cap"] = int(doomed.get("fate_cap", 0)) + amount
				_log(state, "fated", {"actor": doomed.name, "target": enemy_index, "amount": doomed.fate_cap})
		"swap_block":
			var other: Dictionary = state.enemies[enemy_index]
			if other.hp > 0:
				var mine: int = player.block
				var theirs: int = other.block
				player.block = theirs
				other.block = mine
				_log(state, "swap_block", {"actor": player.name, "target": enemy_index, "mine": theirs, "theirs": mine})
		"double_vulnerable":
			var split: Dictionary = state.enemies[enemy_index]
			if split.hp > 0 and split.status.vulnerable > 0:
				_give_status(state, split, "vulnerable", split.status.vulnerable)
		"attack_scorch":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(state.enemies[enemy_index].status.scorch))
		"attack_exhaust":
			_strike(state, player, [enemy_index], amount + exhaust_bonus(effect, state.piles.exhaust.size()))
		"attack_motes":
			_strike(state, player, [enemy_index], amount + exhaust_bonus(effect, motes_played(state.piles.exhaust)))
		"area_motes":
			_strike(state, player, range(state.enemies.size()), amount + exhaust_bonus(effect, motes_played(state.piles.exhaust)))
		"block_motes":
			_gain_block(state, player, maxi(0, amount + exhaust_bonus(effect, motes_played(state.piles.exhaust)) + int(player.status.dexterity)))
		"wax":
			_wax_omens(state, amount, player.name)
		"recast":
			_recast(state, amount)
		"attack_vuln":
			var stacks: int = state.enemies[enemy_index].status.vulnerable
			_strike(state, player, [enemy_index], amount + exhaust_bonus(effect, stacks), effect.get("hits", 1))
		"burn":
			_burn_omens(state, amount)
		"attack_burnt":
			_strike(state, player, [enemy_index], amount + exhaust_bonus(effect, int(state.get("burnt", 0))), effect.get("hits", 1))
		"area_burnt":
			_strike(state, player, range(state.enemies.size()), amount + exhaust_bonus(effect, int(state.get("burnt", 0))))
		"block_burnt":
			_gain_block(state, player, maxi(0, amount + exhaust_bonus(effect, int(state.get("burnt", 0))) + int(player.status.dexterity)))
		"attack_shards":
			_strike(state, player, [enemy_index], amount + exhaust_bonus(effect, shards_played(state.piles.exhaust)), effect.get("hits", 1))
		"area_shards":
			_strike(state, player, range(state.enemies.size()), amount + exhaust_bonus(effect, shards_played(state.piles.exhaust)))
		"block_shards":
			_gain_block(state, player, maxi(0, amount + exhaust_bonus(effect, shards_played(state.piles.exhaust)) + int(player.status.dexterity)))
		"attack_heavy":
			_strike(state, player, [enemy_index], heavy_damage(effect, player.status.strength))
		"smelt":
			var hand: Array = state.piles.hand
			var scraps := hand.filter(func(item): return item.card == SPLINTER)
			if not scraps.is_empty():
				state.piles.hand = hand.filter(func(item): return item.card != SPLINTER)
				state.piles.exhaust.append_array(scraps)
				_log(state, "smelt", {"actor": player.name, "amount": scraps.size()})
				_feed_kiln(state, scraps.size())
				_gain_block(state, player, scraps.size() * amount)
		"attack_omens":
			_strike(state, player, [enemy_index], amount + omen_bonus(effect, state.get("omens", []).size()))
		"attack_held":
			_strike(state, player, [enemy_index], amount + held_bonus(effect, effect.get("held", 0)))
		"block_held":
			_gain_block(state, player, maxi(0, amount + held_bonus(effect, effect.get("held", 0)) + int(player.status.dexterity)))
		"wind":
			_wind(state, amount, "")
		"attack_fulfilled":
			_strike(state, player, [enemy_index], amount + omen_bonus(effect, state.get("omensKept", 0)))
		"area", "area_energy", "area_vent", "area_omens", "area_held":
			if effect.kind == "area_held":
				amount += held_bonus(effect, effect.get("held", 0))
			if effect.kind == "area_omens":
				amount += omen_bonus(effect, state.get("omens", []).size())
			if effect.kind == "area_vent" and player.get("heat", 0) > 0:
				var vented: int = player.heat
				player.heat = 0
				amount += vented * int(effect.bonus)
				_log(state, "vent", {"actor": player.name, "amount": vented, "bonus": vented * int(effect.bonus)})
			if effect.kind == "area_energy":
				var spent := mini(state.energy, effect.limit)
				if spent > 0:
					state.energy -= spent
					var bonus: int = spent * effect.bonus
					amount += bonus
					_log(state, "energy_burst", {"actor": player.name, "amount": spent, "bonus": bonus})
			var targets := []
			for index in range(state["enemies"].size()):
				targets.append(index)
			_strike(state, player, targets, amount, effect.get("hits", 1))
		"block", "block_deep_draw", "block_heat":
			if effect.kind == "block_heat":
				var bonus: int = player.get("heat", 0)
				amount += bonus
				if bonus > 0:
					_log(state, "banked_heat", {"actor": player.name, "amount": bonus})
			_gain_block(state, player, maxi(0, amount + int(player["status"]["dexterity"])))
		"block_exhaust":
			var exhausted: int = state["piles"]["exhaust"].size()
			_gain_block(state, player, maxi(0, amount + exhausted + int(player["status"]["dexterity"])))
		"block_omens":
			var pending: int = state.get("omens", []).size()
			var bonus := mini(effect.limit, effect.bonus * pending)
			if bonus > 0:
				_log(state, "queued_guard", {"actor": player.name, "amount": bonus, "pending": pending})
			_gain_block(state, player, maxi(0, amount + bonus + int(player.status.dexterity)))
		"strip_block":
			_strip_block(state, enemy_index, amount)
		"breach_bonus":
			if block_before_play > 0 and state.enemies[enemy_index].block == 0:
				_log(state, "breach_bonus", {"actor": player.name, "target": enemy_index})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"draw":
			_draw(state, amount)
		"return_discard":
			_return_from_discard(state, effect.card_type)
		"exhaust_basic":
			var index := _last_basic_discard_index(state)
			if index >= 0:
				var exhausted: Dictionary = state.piles.discard.pop_at(index)
				state.piles.exhaust.append(exhausted)
				_log(state, "exhaust_basic", {"actor": player.name, "card": _card_of(exhausted).name, "uid": exhausted.uid})
				_feed_kiln(state)
		"energy":
			state["energy"] += amount
		"selfLoss":
			var hp_before: int = player.hp
			_damage(state, player, amount, -1, true)
			var prism := _rule_relic(state, "inverted_prism")
			if not prism.is_empty() and player.hp > 0 and player.hp < hp_before:
				_log(state, "relic", {"id": prism})
				_gain_block(state, player, 2 * (hp_before - int(player.hp)))
		"heal":
			var restored := mini(amount, int(player["maxHp"]) - int(player["hp"]))
			player["hp"] += restored
			if restored > 0:
				_log(state, "heal", {"actor": player["name"], "amount": restored})
			var spillway := _rule_relic(state, "spillway")
			if not spillway.is_empty() and amount > restored and player.hp > 0:
				_log(state, "relic", {"id": spillway})
				_gain_block(state, player, amount - restored)
			var ember := _rule_relic(state, "ember_heart")
			var burned := _heaviest_enemy(state) if restored > 0 and not ember.is_empty() else -1
			if burned >= 0:
				_log(state, "relic", {"id": ember})
				_damage(state, state.enemies[burned], restored, burned, false, player.name)
		"heat":
			_gain_heat(state, amount)
		"double_heat":
			_gain_heat(state, int(player.get("heat", 0)))
		"fulfilled":
			if state.get("omensKept", 0) > 0:
				_log(state, "fulfilled", {"actor": player.name, "amount": state.omensKept})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"dimmed":
			if any_weak(state.enemies):
				_log(state, "dimmed", {"actor": player.name})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"cracked":
			if any_vulnerable(state.enemies):
				_log(state, "cracked", {"actor": player.name})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"alight":
			if any_scorched(state.enemies):
				_log(state, "alight", {"actor": player.name})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"peal":
			# The card being played already counts as one of this turn's plays.
			if int(state.get("turnPlays", 0)) >= amount:
				_log(state, "peal", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"annealed":
			# Reads the Block you hold at that point, including Block this card has already given.
			if int(player.block) >= amount:
				_log(state, "annealed", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"aligned":
			# Counts Omens waiting in the queue, including any this card has already set.
			if state.get("omens", []).size() >= amount:
				_log(state, "aligned", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"fester":
			if most_poison(state.enemies) >= amount:
				_log(state, "fester", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"brim":
			# Brimming checks held Heat without spending it, unlike Temper.
			if int(player.get("heat", 0)) >= amount:
				_log(state, "brim", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"cold":
			if player.get("heat", 0) == 0:
				_log(state, "cold", {"actor": player.name})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"temper":
			if player.get("heat", 0) >= amount:
				player.heat -= amount
				_log(state, "temper", {"actor": player.name, "amount": amount})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"quench":
			var spent := mini(amount, player.get("heat", 0))
			if spent > 0:
				player.heat -= spent
				_log(state, "quench", {"actor": player.name, "amount": spent})
				_gain_block(state, player, maxi(0, spent * Characters.QUENCH_BLOCK_PER_HEAT + player.status.dexterity))
				var draw_at: int = effect.get("draw_at", 0)
				if draw_at > 0 and spent >= draw_at:
					var before: int = state.piles.hand.size()
					_draw(state, 1)
					_log(state, "quench_draw", {"actor": player.name, "amount": state.piles.hand.size() - before})
		"follow":
			if follow_ready(effect.after, state.get("lastCardType", "")):
				_log(state, "follow", {"actor": player.name, "after": effect.after})
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"omen":
			if state.has("omens"):
				var target := enemy_index if _needs_target(effect.effects, "") else -1
				var pending := {"target": target, "effects": effect.effects.duplicate(true)}
				if effect.has("dawns"):
					pending["far"] = true
					pending["wait"] = int(effect.dawns) - 1
				state.omens.append(pending)
				_log(state, "omen_set", {"actor": player.name, "target": target})
				_tallow(state)
		"hasten":
			var hurried := 0
			for pending in state.get("omens", []):
				hurried += int(pending.erase("wait"))
			if hurried > 0:
				_log(state, "hasten", {"actor": player.name, "amount": hurried})
		"echo_omen":
			if not state.get("omens", []).is_empty():
				state.omens.append(state.omens[0].duplicate(true))
				_log(state, "omen_echo", {"actor": player.name, "target": state.omens[0].target})
		"unseal_all":
			for _omen in range(state.get("omens", []).size()):
				if player.hp > 0:
					_resolve_omen(state, true)
		"unseal", "unseal_latest":
			_resolve_omen(state, true, effect.kind == "unseal_latest")
		"rechart":
			if state.get("omens", []).size() >= 2:
				state.omens.push_front(state.omens.pop_back())
				_log(state, "omen_rechart", {"target": state.omens[0].target})
		"status":
			var target: Dictionary = player if effect["target"] == "self" else state["enemies"][enemy_index]
			_give_status(state, target, effect["status"], amount)
		"area_status":
			for target in state.enemies:
				_give_status(state, target, effect.status, amount)
		"copy_poison":
			_copy_poison(state, enemy_index, amount)
		"create":
			for _index in range(amount):
				var pile: Array = state["piles"]["hand"] if state["piles"]["hand"].size() < HAND_LIMIT else state["piles"]["discard"]
				pile.append(_add_card(state, effect["card"]))

func _apply_card_bonuses(state: Dictionary, effects: Array, target: int) -> void:
	for bonus in effects:
		if state.player.hp == 0:
			break
		_card_effect(state, bonus, target)

# Curses that act while they sit in hand.
func _clinging(state: Dictionary, harms: Array) -> void:
	for instance in state.piles.hand.duplicate():
		for effect in _card_of(instance).effects:
			if effect.kind != "cling" or effect.harm not in harms or state.player.hp <= 0:
				continue
			_log(state, "cling", {"card": _card_of(instance).name, "harm": effect.harm, "amount": effect.amount})
			if effect.harm == "weak":
				_card_effect(state, {"kind": "status", "target": "self", "status": "weak", "amount": effect.amount}, -1)
			else:
				_card_effect(state, {"kind": "selfLoss", "amount": effect.amount}, -1)
				if state.player.hp <= 0 and state.result == null:
					state["result"] = "defeat"

# Recast returns the newest exhausted cards to hand, free this turn. Copper Splinters and other made cards stay gone.
func _recast(state: Dictionary, amount: int) -> void:
	for _index in range(amount):
		if state.piles.hand.size() >= HAND_LIMIT:
			return
		var found := -1
		for index in range(state.piles.exhaust.size() - 1, -1, -1):
			if not definitions[state.piles.exhaust[index].card].get("combat_only", false) and state.piles.exhaust[index].card != SPLINTER:
				found = index
				break
		if found < 0:
			return
		var instance: Dictionary = state.piles.exhaust.pop_at(found)
		instance.erase("pealed")
		instance["free"] = true
		if not _rule_relic(state, "echo_clapper").is_empty() and definitions[instance.card].has("upgrade"):
			# Echo Clapper: a Recast card comes back upgraded for the rest of the fight.
			instance["upgraded"] = true
		state.piles.hand.append(instance)
		state["recast"] = int(state.get("recast", 0)) + 1
		_log(state, "recast", {"actor": state.player.name, "card": _card_of(instance).name, "uid": instance.uid})

# Wax raises the damage and Block of every waiting Omen.
const WAX_KINDS := ["attack", "area", "block"]

func _wax_omens(state: Dictionary, amount: int, source: String) -> void:
	if state.get("omens", []).is_empty() or amount <= 0:
		return
	for pending in state.omens:
		pending["wax"] = int(pending.get("wax", 0)) + amount
		for effect in pending.effects:
			if effect.kind in WAX_KINDS:
				effect.amount = int(effect.amount) + amount
	_log(state, "wax", {"actor": state.player.name, "source": source, "amount": amount, "omens": state.omens.size()})

# Tallow Crown: setting an Omen waxes every waiting Omen by 1.
func _tallow(state: Dictionary) -> void:
	var crown := _rule_relic(state, "tallow_crown")
	if not crown.is_empty():
		_wax_omens(state, 1, crown)

# Burning removes Omens from the front without resolving them. A Far Omen counts twice.
func _burn_omens(state: Dictionary, limit: int) -> void:
	var burnt := 0
	var removed := 0
	while removed < limit and not state.get("omens", []).is_empty():
		var pending: Dictionary = state.omens.pop_front()
		removed += 1
		burnt += 2 if pending.get("far", false) else 1
	state["burnt"] = burnt
	if removed == 0:
		return
	state["burntFight"] = int(state.get("burntFight", 0)) + burnt
	_log(state, "omen_burn", {"actor": state.player.name, "amount": burnt, "omens": removed})
	var candle := _rule_relic(state, "candle_stub")
	if not candle.is_empty() and state.player.hp > 0:
		_log(state, "relic", {"id": candle})
		_gain_block(state, state.player, CANDLE_GUARD * burnt)
	for power in _power_triggers(state, "on_burn"):
		for _omen in range(removed):
			for bonus in power.effects:
				state.actionQueue.append({"type": "item_effect", "source": power.source, "effect": bonus.duplicate(true), "target": -1})

func _resolve_omen(state: Dictionary, unsealed := false, latest := false) -> void:
	if state.get("omens", []).is_empty():
		return
	var pending: Dictionary = state.omens.pop_back() if latest else state.omens.pop_front()
	var event := {"actor": state.player.name, "target": pending.target, "unsealed": unsealed}
	if latest:
		event["latest"] = true
	_log(state, "omen_resolve", event)
	state.omensKept += 1
	_apply_card_bonuses(state, pending.effects, pending.target)
	var eclipse := _rule_relic(state, "eclipse_glass")
	if not eclipse.is_empty() and state.omens.is_empty() and state.player.hp > 0 and state.enemies.any(func(enemy): return enemy.hp > 0):
		# Eclipse Glass: your last waiting Omen resolves twice.
		_log(state, "relic", {"id": eclipse})
		_apply_card_bonuses(state, pending.effects, pending.target)
	_trigger_omen_wards(state)
	if pending.get("far", false) and state.player.hp > 0:
		for power in _power_effects(state, "far_strength"):
			_log(state, "far_strength", {"actor": state.player.name, "source": power.source, "amount": power.amount})
			_give_status(state, state.player, "strength", power.amount)
	if unsealed:
		_trigger_unseal_blast(state)
		return
	for power in _ready_turn_powers(state, "dawn_echo"):
		if state.player.hp <= 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
			break
		power.instance[TURN_POWER_FIELDS.dawn_echo] = state.turn
		_log(state, "dawn_echo", {"actor": state.player.name, "source": power.source, "target": pending.target})
		_apply_card_bonuses(state, pending.effects, pending.target)
	_trigger_guard_powers(state, "omen_guard")

func _apply_enemy_move(state: Dictionary, index: int, move: Dictionary) -> void:
	var enemy: Dictionary = state["enemies"][index]
	match move["kind"]:
		"attack", "charged_attack", "backpressure", "aftertone", "sounding", "undertow", "gatefall":
			if move.kind == "backpressure":
				_log(state, "backpressure_strike", {"actor": enemy.name, "charges": move.charges})
			elif move.kind == "aftertone":
				_log(state, "aftertone_strike", {"actor": enemy.name, "charges": move.charges, "limit": move.limit})
			elif move.kind == "sounding":
				_log(state, "sounding_strike", {"actor": enemy.name, "anchor": move.anchor, "linked": move.linked})
			elif move.kind == "undertow":
				_log(state, "undertow_strike", {"actor": enemy.name, "bonus": move.bonus, "limit": move.limit})
			elif move.kind == "gatefall":
				_log(state, "gatefall_strike", {"actor": enemy.name, "seals": move.sealed_thresholds.size()})
			_strike(state, enemy, [-1], move["amount"], move.get("hits", 1))
		"pour_mantle":
			enemy.mantle = move.mantle
			_log(state, "pour_mantle", {"actor": enemy.name, "mantle": move.mantle})
			_gain_block(state, enemy, move.amount)
		"slag_cast":
			_log(state, "slag_cast_strike", {"actor": enemy.name, "mantle": move.mantle})
			_strike(state, enemy, [-1], move.amount)
			enemy.mantle = 0
		"requiem":
			if move.silenced:
				_log(state, "requiem_silenced", {"actor": enemy.name, "lost": move.lost, "silence": move.silence})
			else:
				_log(state, "requiem_strike", {"actor": enemy.name, "lost": move.lost, "silence": move.silence})
				_strike(state, enemy, [-1], move.amount)
		"echo":
			_log(state, "echo_strike", {"actor": enemy.name, "echoing": move.echoing,
				"source": state.enemies[move.source].name})
			_strike(state, enemy, [-1], move.amount)
		"muster":
			# Raises the first fallen crewman at full HP, then braces.
			var raised := _muster_target(state, index)
			if raised >= 0:
				var crewman: Dictionary = state.enemies[raised]
				crewman.hp = crewman.maxHp
				crewman.block = 0
				for key in crewman.status:
					crewman.status[key] = 0
				_log(state, "muster", {"actor": enemy.name, "raised": crewman.name, "target": raised, "hp": crewman.hp})
			else:
				_log(state, "muster", {"actor": enemy.name, "raised": "", "target": -1, "hp": 0})
			_gain_block(state, enemy, move.amount)
		"lull":
			# The player draws fewer cards at the start of their next turn.
			state.lull += int(move.amount)
			_log(state, "lull", {"actor": enemy.name, "amount": move.amount})
		"pack":
			_log(state, "pack_strike", {"actor": enemy.name, "pack": move.pack})
			_strike(state, enemy, [-1], move.amount)
		"pilfer":
			# Takes the player's Block before later enemies strike and keeps it as its own.
			var taken := mini(int(move.amount), int(state.player.block))
			state.player.block -= taken
			_log(state, "pilfer", {"actor": enemy.name, "amount": taken})
			if taken > 0:
				_gain_block(state, enemy, taken)
		"fuse":
			_log(state, "fuse", {"actor": enemy.name, "turns": move.amount})
		"detonate":
			_log(state, "detonate", {"actor": enemy.name})
			_strike(state, enemy, [-1], move.amount)
			# The blast destroys the bomb whether or not the player survives.
			if enemy.hp > 0:
				enemy.block = 0
				enemy.hp = 0
				_log(state, "death", {"actor": enemy.name})
		"leech":
			var player_before: int = state.player.hp
			var room: int = enemy.maxHp - enemy.hp
			_log(state, "leech_strike", {"actor": enemy.name})
			_strike(state, enemy, [-1], move.amount)
			var drained := mini(room, player_before - state.player.hp)
			if drained > 0 and enemy.hp > 0 and state.player.hp > 0:
				enemy.hp += drained
				_log(state, "leech_heal", {"actor": enemy.name, "amount": drained})
		"hot_rivet":
			var hp_before: int = state.player.hp
			_log(state, "hot_rivet_strike", {"actor": enemy.name, "cap": move.cap})
			_strike(state, enemy, [-1], move.amount)
			var scorch := mini(move.cap, hp_before - state.player.hp)
			if scorch > 0:
				_give_status(state, state.player, "scorch", scorch)
		"draft_guard":
			var spent := mini(move.cap, state.player.status.scorch)
			var block: int = spent * move.amount
			var allies := _draft_recipients(state.enemies, index) if block > 0 else []
			state.player.status.scorch -= spent
			_log(state, "draft_guard", {"actor": enemy.name, "spent": spent, "amount": block,
				"recipients": allies.map(func(ally): return ally.name)})
			for ally in allies:
				_gain_block(state, ally, block)
		"return_stroke":
			if state.player.block >= move.threshold:
				_log(state, "recoil", {"actor": enemy.name, "target": index, "amount": mini(enemy.hp, move.recoil)})
				_damage(state, enemy, move.recoil, index, true, enemy.name)
			else:
				_strike(state, enemy, [-1], move.amount)
		"verdict":
			_log(state, "verdict", {"actor": enemy.name, "evidence": move.evidence, "answered": move.answered})
			if move.answered:
				_gain_block(state, enemy, move.guard)
			else:
				_strike(state, enemy, [-1], move.amount)
		"block", "brace":
			_gain_block(state, enemy, move["amount"])
		"refire":
			enemy["glaze"] = {"layers": move.amount, "absorb": move.absorb}
			_log(state, "refire", {"actor": enemy.name, "layers": move.amount})
		"spill":
			for _card in range(move.amount):
				state.piles.draw.append(_add_card(state, move.card))
			_log(state, "spill", {"actor": enemy.name, "card": move.card, "amount": move.amount})
		"ward_ally":
			var index_of_recipient := _ward_recipient(state.enemies, index)
			var recipient: Dictionary = state.enemies[index_of_recipient]
			_gain_block(state, recipient, move.amount)
			if index_of_recipient != index:
				_log(state, "ward_link", {"actor": enemy.name, "recipient": recipient.name, "amount": move.amount})
		"recover":
			_log(state, "recover", {"actor": enemy["name"]})
		"strength":
			_give_status(state, enemy, "strength", move["amount"])
		"sear":
			_give_status(state, state["player"], "scorch", move["amount"])
		"siphon":
			state["drainedEnergy"] = maxi(state["drainedEnergy"], _siphon_amount(state, move))
			_log(state, "siphon", {"actor": enemy["name"], "amount": state["drainedEnergy"]})
		_:
			_give_status(state, state["player"], move["kind"], move["amount"])

# The lowest-index fallen ally. A preview also counts allies acting earlier that
# Poison or Scorch will kill before the mustering enemy's turn.
func _muster_target(state: Dictionary, caster: int, preview := false) -> int:
	for other in range(state.enemies.size()):
		if other == caster:
			continue
		var ally: Dictionary = state.enemies[other]
		if ally.hp <= 0 or (preview and other < caster and ally.hp - ally.status.poison - ally.status.scorch <= 0):
			return other
	return -1

func _ward_recipient(enemies: Array, caster: int, preview := false) -> int:
	# Earlier actors have already cleared their Block for this enemy phase.
	for index in range(caster):
		var ally: Dictionary = enemies[index]
		var incoming: int = ally.status.poison + ally.status.scorch if preview else 0
		if ally.hp > incoming:
			return index
	return caster

func _draft_recipients(enemies: Array, caster: int, preview := false) -> Array:
	var recipients := []
	for index in enemies.size():
		var ally: Dictionary = enemies[index]
		var upcoming: int = ally.status.poison + ally.status.scorch if preview and index <= caster else 0
		if ally.hp > upcoming:
			recipients.append(ally)
	return recipients

func _siphon_amount(state: Dictionary, move: Dictionary) -> int:
	var amount := mini(MAX_SIPHON, move.amount)
	if state.get("reserveSiphonEnergy", false) and state.energy > 0:
		return maxi(0, amount - 1)
	return amount

# The damage an enemy means to deal this turn, before your Block, for intent cards.
func intended_damage(state: Dictionary, index: int, limit := 0) -> int:
	var foe: Dictionary = state.enemies[index]
	if foe.hp <= 0 or foe.get("slumber", false):
		return 0
	var move := _enemy_move(state, index)
	if move.kind not in ATTACK_MOVES:
		return 0
	var total: int = maxi(0, int(move.get("amount", 0)) + int(foe.status.strength)) * int(move.get("hits", 1))
	return mini(total, limit) if limit > 0 else total

# Plays a card from outside the hand for free: its effects resolve now, then it goes where a play would send it.
func _cast_free(state: Dictionary, instance: Dictionary, enemy_index: int) -> void:
	var card := _played_card(state, instance)
	if card.get("unplayable", false) or card.type in ["status", "curse"]:
		state.piles.discard.append(instance)
		return
	if card.type == "power":
		# A power cannot resolve out of turn order, so it goes to your hand and costs 0.
		instance["free"] = true
		(state.piles.hand if state.piles.hand.size() < HAND_LIMIT else state.piles.discard).append(instance)
		return
	var aim := enemy_index
	if aim < 0 or aim >= state.enemies.size() or state.enemies[aim].hp <= 0:
		aim = _first_living(state)
	_log(state, "cast", {"actor": state.player.name, "card": card.name, "uid": instance.uid})
	for card_effect in card.effects:
		if card_effect.kind in PASSIVE_POWER_EFFECTS:
			continue
		var action := {"type": "card_effect", "effect": card_effect.duplicate(true), "target": aim}
		if card_effect.kind == "x":
			action.effect["times"] = int(state.energy)
		if card_effect.kind in HELD_EFFECTS:
			action.effect["held"] = 0
		if card_effect.kind == "breach_bonus":
			action["block_before_play"] = state.enemies[aim].block if aim >= 0 else 0
		state.actionQueue.append(action)
	state.piles["exhaust" if card.get("exhaust", false) or instance.get("vanish", false) else "discard"].append(instance)

# Metamorph turns cards from the right end of your hand into random upgraded cards of your own of one rarity, for this fight.
func _metamorph(state: Dictionary, amount: int, rarity: String) -> void:
	var owner: String = state.get("character", "")
	var pool := []
	for id in definitions:
		var card: Dictionary = definitions[id]
		var mine: bool = card.get("character", "") == owner if not owner.is_empty() else not card.has("character")
		if mine and card.get("rarity", "") == rarity and card.type in ["attack", "skill", "power"] \
				and not card.get("combat_only", false) and not uses_kinds(card, ["metamorph"]) \
				and card.get("chrysalis", false) == state.has("chrysalis"):
			pool.append(id)
	pool.sort()
	if pool.is_empty():
		return
	var hand: Array = state.piles.hand
	for step in range(mini(amount, hand.size())):
		var index := hand.size() - 1 - step
		var old: Dictionary = hand[index]
		var chosen: String = pool[_roll(state, pool.size())]
		var shaped := _add_card(state, chosen, not definitions[chosen].get("upgrade", {}).is_empty())
		shaped["vanish"] = true
		hand[index] = shaped
		_log(state, "metamorph", {"actor": state.player.name, "from": _card_of(old).name, "card": _card_of(shaped).name, "uid": shaped.uid})

# A whole number below count, from the fight's own seed.
func _roll(state: Dictionary, count: int) -> int:
	var rng: Dictionary = state.rng
	rng["shuffle"] = (int(rng["shuffle"]) + 0x6d2b79f5) & UINT32_MASK
	var sample: int = rng["shuffle"]
	sample = _mul32(sample ^ (sample >> 15), sample | 1)
	sample = (sample ^ ((sample + _mul32(sample ^ (sample >> 7), sample | 61)) & UINT32_MASK)) & UINT32_MASK
	var unit := float((sample ^ (sample >> 14)) & UINT32_MASK) / 4294967296.0
	return mini(count - 1, int(floor(unit * float(count))))

func _apply_item_effect(state: Dictionary, effect: Dictionary, source: String, target: int) -> void:
	match effect["kind"]:
		"energy":
			state["energy"] += effect["amount"]
			_log(state, "energy", {"source": source, "amount": effect["amount"]})
		"draw":
			var before: int = state["piles"]["hand"].size()
			_draw(state, effect["amount"])
			_log(state, "draw", {"source": source, "amount": state["piles"]["hand"].size() - before})
		"block":
			_gain_block(state, state["player"], effect["amount"])
		"strength":
			_give_status(state, state["player"], "strength", effect["amount"])
		"heal", "heat", "status", "strip_block", "area_status", "refract":
			_card_effect(state, effect, target)
		"exhaust_pile_block":
			_gain_block(state, state.player, mini(effect.limit, effect.amount * state.piles.exhaust.size()))
		"prime_follow":
			# Only before the first card of a turn; a real play always replaces it.
			if state.get("lastCardType", "none") == "":
				state.lastCardType = effect.card_type
		"set_omen":
			if state.has("omens"):
				state.omens.append({"target": -1, "effects": effect.effects.duplicate(true)})
				_log(state, "omen_set", {"actor": state.player.name, "target": -1})
				_tallow(state)
		"sap":
			for enemy in state.enemies:
				var sapped := mini(int(effect.amount), maxi(0, int(enemy.status.strength)))
				if enemy.hp > 0 and sapped > 0:
					enemy.status.strength -= sapped
					_log(state, "sap", {"source": source, "actor": enemy.name, "amount": sapped})
		"cleanse":
			for key in REFLUX_KEYS:
				var removed := mini(int(effect.amount), int(state.player.status[key]))
				if removed > 0:
					state.player.status[key] -= removed
					_log(state, "cleanse", {"source": source, "key": key, "amount": removed})
		"wax":
			_wax_omens(state, int(effect.amount), source)
		"blast":
			for index in range(state.enemies.size()):
				var enemy: Dictionary = state.enemies[index]
				if enemy.hp > 0 and state.player.hp > 0:
					_hit_with_block(state, enemy, effect.amount, index, state.player.name)
		_:
			_apply_alchemy(state, effect, source, target)

func _alchemy_note(state: Dictionary, source: String, text: String) -> void:
	_log(state, "alchemy", {"source": source, "text": text})

func _hit_all(state: Dictionary, amount: int) -> void:
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		if enemy.hp > 0 and state.player.hp > 0 and amount > 0:
			_hit_with_block(state, enemy, amount, index, state.player.name)

# Magpie Hook takes from the enemy holding the most Block.
func _richest_block(state: Dictionary) -> int:
	var richest := -1
	for index in range(state.enemies.size()):
		var enemy: Dictionary = state.enemies[index]
		if enemy.hp > 0 and enemy.block > 0 and (richest < 0 or enemy.block > state.enemies[richest].block):
			richest = index
	return richest

func _heaviest_enemy(state: Dictionary) -> int:
	var heaviest := -1
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0 and (heaviest < 0 or state.enemies[index].hp > state.enemies[heaviest].hp):
			heaviest = index
	return heaviest

func _first_living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _exhaust_from(state: Dictionary, pile: String, index: int) -> void:
	var instance: Dictionary = state.piles[pile].pop_at(index)
	state.piles.exhaust.append(instance)
	_log(state, "move", {"uid": instance.uid, "to": "exhaust"})
	_trigger_exhaust_strength(state)

# HP the player lost since the start of their previous turn, read from the fight's own events.
func _recent_hp_lost(state: Dictionary) -> int:
	var turns := []
	for index in range(state.events.size()):
		if state.events[index].kind == "turn":
			turns.append(index)
	var first: int = 0 if turns.size() < 2 else turns[-2]
	var lost := 0
	for event in state.events.slice(first):
		if event.kind == "damage" and event.get("target", 0) == -1:
			lost += int(event.amount)
	return lost

func _apply_alchemy(state: Dictionary, effect: Dictionary, source: String, target: int) -> void:
	var player: Dictionary = state.player
	var hand: Array = state.piles.hand
	var amount: int = effect.amount
	if target < 0 and effect.kind in ALCHEMY_TARGET_KINDS:
		# A relic picks no target: it aims at the enemy with the most HP.
		target = _heaviest_enemy(state)
	var foe: Dictionary = state.enemies[target] if target >= 0 and target < state.enemies.size() else {}
	match effect.kind:
		"replay_turn":
			if not state.has("alchemy"):
				return
			var returned := 0
			for uid in state.alchemy.lastTurn:
				if hand.size() >= HAND_LIMIT:
					break
				for index in range(state.piles.discard.size()):
					if state.piles.discard[index].uid == uid:
						var instance: Dictionary = state.piles.discard.pop_at(index)
						instance["free"] = true
						hand.append(instance)
						returned += 1
						break
			_alchemy_note(state, source, "%d card%s from last turn return" % [returned, "" if returned == 1 else "s"])
		"echo_last":
			if not state.has("alchemy") or state.alchemy.lastPlay.is_empty():
				return
			var last: Dictionary = state.alchemy.lastPlay
			var card := _played_card(state, {"card": last.card, "upgraded": last.upgraded, "uid": -1})
			if card.type == "power":
				return
			var aim: int = int(last.target)
			if _needs_target(card.effects, "") and (aim < 0 or state.enemies[aim].hp <= 0):
				aim = _first_living(state)
				if aim < 0:
					return
			_alchemy_note(state, source, "%s resolves again" % card.name)
			for card_effect in card.effects:
				if card_effect.kind in PASSIVE_POWER_EFFECTS:
					continue
				var action := {"type": "card_effect", "effect": card_effect.duplicate(true), "target": aim}
				if card_effect.kind in HELD_EFFECTS:
					action.effect["held"] = 0
				if card_effect.kind == "breach_bonus":
					action["block_before_play"] = state.enemies[aim].block if aim >= 0 else 0
				state.actionQueue.append(action)
		"block_burst":
			var burst: int = player.block
			_alchemy_note(state, source, "%d Block bursts outward" % burst)
			_hit_all(state, burst)
		"skip_move":
			if not foe.is_empty() and foe.hp > 0:
				foe["slumber"] = true
				foe["slumber_by"] = source
				_alchemy_note(state, source, "%s falls asleep" % foe.name)
		"steal_strength":
			if not foe.is_empty() and foe.hp > 0:
				_give_status(state, foe, "strength", -amount)
				_give_status(state, player, "strength", amount)
		"heal_lost":
			_card_effect(state, {"kind": "heal", "amount": mini(amount, maxi(int(effect.get("least", 0)), _recent_hp_lost(state)))}, -1)
		"strength_per_turn":
			_give_status(state, player, "strength", mini(amount, int(state.turn) + 1))
		"transfer_debuffs":
			if foe.is_empty() or foe.hp <= 0:
				return
			_give_status(state, foe, "weak", amount)
			_give_status(state, foe, "vulnerable", amount)
			for key in REFLUX_KEYS:
				var stacks: int = player.status[key]
				if stacks > 0:
					player.status[key] = 0
					_log(state, "cleanse", {"source": source, "key": key, "amount": stacks})
					_give_status(state, foe, key, stacks)
		"discard_energy":
			var dropped: int = hand.size()
			state.piles.discard.append_array(hand)
			hand.clear()
			_draw(state, dropped)
			state.energy += dropped / amount
			_alchemy_note(state, source, "Discarded %d for %d Energy" % [dropped, dropped / amount])
		"copy_costliest":
			if hand.is_empty() or hand.size() >= HAND_LIMIT:
				return
			var best: Dictionary = hand[0]
			for instance in hand:
				if int(_card_of(instance).cost) > int(_card_of(best).cost):
					best = instance
			var copy := _add_card(state, best.card, best.upgraded)
			copy["free"] = true
			copy["vanish"] = true
			hand.append(copy)
			_alchemy_note(state, source, "Copied %s" % _card_of(best).name)
		"spread_poison":
			if foe.is_empty() or foe.hp <= 0:
				return
			_give_status(state, foe, "poison", amount)
			var stacks: int = foe.status.poison
			for other in state.enemies:
				if not is_same(other, foe) and other.hp > 0 and stacks > 0:
					_give_status(state, other, "poison", stacks)
		"heavy_hits":
			for _hit in range(int(effect.hits)):
				var heaviest := -1
				for index in range(state.enemies.size()):
					if state.enemies[index].hp > 0 and (heaviest < 0 or state.enemies[index].hp > state.enemies[heaviest].hp):
						heaviest = index
				if heaviest < 0 or player.hp <= 0:
					return
				_hit_with_block(state, state.enemies[heaviest], amount, heaviest, player.name)
		"cost_cut":
			for instance in hand:
				instance["cut"] = int(instance.get("cut", 0)) + amount
			_alchemy_note(state, source, "Cards in hand cost %d less" % amount)
		"keep_hand":
			if state.has("alchemy"):
				state.alchemy.keepHand = true
				_alchemy_note(state, source, "Your hand stays this turn")
		"lye_wash":
			var washed := 0
			for pile in ["hand", "draw", "discard"]:
				for index in range(state.piles[pile].size() - 1, -1, -1):
					if _card_of(state.piles[pile][index]).type in ["status", "curse"]:
						_exhaust_from(state, pile, index)
						washed += 1
			if washed > 0:
				_gain_block(state, player, amount * washed)
		"per_hand":
			_hit_all(state, amount * hand.size())
		"encore_heal":
			var plays: int = state.events.filter(func(event): return event.kind == "play").size()
			_card_effect(state, {"kind": "heal", "amount": mini(amount, int(effect.get("least", 0)) + plays)}, -1)
		"lose_hp":
			_card_effect(state, {"kind": "selfLoss", "amount": amount}, -1)
		"drain":
			var drained := mini(amount, int(state.energy))
			state.energy -= drained
			_alchemy_note(state, source, "%d less Energy this turn" % drained)
		"create", "recast":
			_card_effect(state, effect, -1)
		"missing_hp_hit":
			if not foe.is_empty() and foe.hp > 0:
				_hit_with_block(state, foe, mini(amount, int(player.maxHp) - int(player.hp)), target, player.name)
		"second_wind":
			if int(player.hp) * 2 <= int(player.maxHp):
				_card_effect(state, {"kind": "heal", "amount": amount}, -1)
			else:
				_gain_block(state, player, int(effect.block))
		"play_block":
			if state.has("alchemy"):
				state.alchemy.playBlock += amount
				_alchemy_note(state, source, "+%d Block per card played this turn" % state.alchemy.playBlock)
		"per_type_energy":
			var types := {}
			for instance in hand:
				types[_card_of(instance).type] = true
			state.energy += amount * types.size()
			_log(state, "energy", {"source": source, "amount": amount * types.size()})
		"draw_to":
			if hand.size() < amount:
				_draw(state, amount - hand.size())
		"double_block":
			if player.block > 0:
				_gain_block(state, player, int(player.block))
		"ash_pact":
			var burned: int = hand.size()
			if state.get("keepLastCards", false):
				# From version 142 a relic that burns the hand leaves enough cards to keep fighting with.
				burned = clampi(hand.size() + state.piles.draw.size() + state.piles.discard.size() - int(effect.get("keep", 0)), 0, burned)
			for index in range(hand.size() - 1, hand.size() - 1 - burned, -1):
				_exhaust_from(state, "hand", index)
			_hit_all(state, amount * burned)
		"crack_block":
			if foe.is_empty() or foe.hp <= 0:
				return
			var shell: int = foe.block
			_strip_block(state, target, shell)
			_hit_with_block(state, foe, amount + shell, target, player.name)
		"per_attacker":
			var attackers := 0
			for index in range(state.enemies.size()):
				if state.enemies[index].hp > 0 and _enemy_move(state, index).kind in ATTACK_MOVES:
					attackers += 1
			if attackers > 0:
				state.energy += amount * attackers
				_log(state, "energy", {"source": source, "amount": amount * attackers})
				_gain_block(state, player, int(effect.block) * attackers)
		"skip_all":
			for enemy in state.enemies:
				if enemy.hp > 0:
					enemy["slumber"] = true
					enemy["slumber_by"] = source
			_alchemy_note(state, source, "Every enemy falls asleep")
		"guard_attackers":
			var attacking := 0
			for index in range(state.enemies.size()):
				if state.enemies[index].hp > 0 and _enemy_move(state, index).kind in ATTACK_MOVES:
					attacking += 1
			if attacking > 0:
				_gain_block(state, player, amount * attacking)
		"clone_last":
			if not state.has("alchemy") or state.alchemy.lastPlay.is_empty():
				return
			var model: Dictionary = state.alchemy.lastPlay
			for _copy in range(amount):
				state.piles.draw.append(_add_card(state, model.card, model.upgraded))
			_shuffle(state.piles.draw, state.rng)
			_alchemy_note(state, source, "A copy of %s joins your draw pile" % _card_of({"card": model.card, "upgraded": model.upgraded}).name)
		"temper_hand":
			var tempered := 0
			for instance in hand:
				if not instance.upgraded and not definitions[instance.card].get("upgrade", {}).is_empty():
					instance.upgraded = true
					tempered += 1
			_alchemy_note(state, source, "Upgraded %d cards" % tempered)
		"hand_guard":
			if not hand.is_empty():
				_gain_block(state, player, amount * hand.size())
		"steal_block":
			var vault := _richest_block(state)
			if vault >= 0:
				var taken: int = state.enemies[vault].block
				_strip_block(state, vault, taken)
				_gain_block(state, player, taken)
		"redraw":
			var count: int = hand.size()
			for instance in hand:
				instance.erase("free")
				instance.erase("cut")
				instance.erase("eager")
				state.piles.discard.append(instance)
			hand.clear()
			_alchemy_note(state, source, "Discarded %d and drew again" % count)
			_draw(state, count + amount)
		"pendulum":
			if int(state.turn) % 2 == 1:
				var before: int = hand.size()
				_draw(state, amount)
				_log(state, "draw", {"source": source, "amount": hand.size() - before})
			else:
				_gain_block(state, player, int(effect.block))
		"next_turn":
			if state.has("alchemy"):
				state.alchemy.nextTurn.append({"source": source, "effects": effect.effects.duplicate(true), "turns": int(effect.get("turns", 1))})
				_alchemy_note(state, source, "Waits for your next turn")

func _queue_item_effects(state: Dictionary, effects: Array, source: String, target := -1) -> void:
	for effect in effects:
		state["actionQueue"].append({
			"type": "item_effect", "source": source, "effect": effect.duplicate(true), "target": target
		})
	# An effect set off in the middle of a card, such as by a fall, waits for the queue already running.
	if not state["resolving"]:
		_drain_action_queue(state)

func _drain_action_queue(state: Dictionary) -> void:
	if state["resolving"]:
		push_error("Combat action queue entered recursively")
		return
	state["resolving"] = true
	while not state["actionQueue"].is_empty():
		var action: Dictionary = state["actionQueue"].pop_front()
		match action["type"]:
			"card_effect":
				if state["player"]["hp"] > 0:
					_card_effect(state, action["effect"], action["target"], action.get("block_before_play", 0))
			"enemy_move":
				if state["result"] == null and state["enemies"][action["index"]]["hp"] > 0:
					_apply_enemy_move(state, action["index"], action["move"])
			"item_effect":
				_apply_item_effect(state, action["effect"], action["source"], action["target"])
			"resolve_omen":
				if state.result == null:
					_resolve_omen(state)
					_settle(state)
	state["resolving"] = false
	_flush_relic_triggers(state)

func _trigger_relics(state: Dictionary, trigger: String) -> void:
	for id in state["relics"]:
		# An earlier relic's blast can burst a Husk and kill the hero; later relics must not revive them.
		if state["player"]["hp"] == 0:
			return
		if state["relicUsed"][id] or relic_definitions[id]["trigger"] != trigger:
			continue
		state["relicUsed"][id] = true
		_log(state, "relic", {"id": id})
		_queue_item_effects(state, relic_definitions[id]["effects"], id)

# Tally relics are never spent: each counts for the whole fight and pays at every multiple.
func _count_tally(state: Dictionary, kind: String, amount := 1) -> void:
	for id in state.get("tallies", {}):
		var definition: Dictionary = relic_definitions[id]
		if definition.counts != kind:
			continue
		for _step in range(amount):
			# A decided fight has nothing left to pay for.
			if state.player.hp == 0 or not state.enemies.any(func(enemy): return enemy.hp > 0):
				return
			state.tallies[id] += 1
			if state.tallies[id] % definition.every == 0:
				if definition.get("once_per_turn", false):
					if state.tallyPaidTurn.get(id, 0) == state.turn:
						continue
					state.tallyPaidTurn[id] = state.turn
				_log(state, "relic", {"id": id})
				_queue_item_effects(state, definition.effects, id)

func _pays_nothing(state: Dictionary, effect: Dictionary) -> bool:
	match effect.kind:
		"exhaust_pile_block":
			return state.piles.exhaust.is_empty()
		"heat":
			return state.player.get("heat", 0) >= heat_limit(state)
		"steal_block":
			return _richest_block(state) < 0
		"hand_guard":
			return state.piles.hand.is_empty()
	return false

func _events_since(state: Dictionary, first: int, kind: String) -> Array:
	return state.events.slice(first).filter(func(event): return event.kind == kind)

# Each character's own mechanic leaves events behind, so one play can count more than once.
func _count_vocation(state: Dictionary, played: Array, broke: bool) -> void:
	if not state.has("tallies"):
		return
	if broke:
		_count_tally(state, "break")
	var spent := 0
	for event in played:
		spent += int(event.amount) if event.kind in ["temper", "quench", "vent", "crucible_spend"] else 0
	_count_tally(state, "heat_spent", spent)
	_count_tally(state, "follow", int(played.any(func(event): return event.kind == "follow")))
	var resolved := played.filter(func(event): return event.kind == "omen_resolve").size()
	_count_tally(state, "omen", resolved)
	_count_tally(state, "unseal", resolved)

func _use_potion(state: Dictionary, command: Dictionary) -> void:
	var slot: int = command.slot
	var id: String = state["potions"][slot]
	state["potions"][slot] = null
	if state.has("potionsRemaining"):
		state.potionsRemaining -= 1
	var detail := {"id": id, "slot": slot}
	if command.has("target"):
		detail["target"] = command.target
	_log(state, "potion", detail)
	_queue_item_effects(state, potion_definitions[id]["effects"], id, command.get("target", -1))
	var cork := _rule_relic(state, "twice_brewed")
	if not cork.is_empty() and not state.relicUsed[cork] and state.player.hp > 0:
		state.relicUsed[cork] = true
		_log(state, "relic", {"id": cork})
		_queue_item_effects(state, potion_definitions[id]["effects"], cork, command.get("target", -1))
	_trigger_relics(state, "first_potion")
	_settle(state)

func _play(state: Dictionary, command: Dictionary) -> void:
	var hand: Array = state["piles"]["hand"]
	var index := -1
	for cursor in range(hand.size()):
		if hand[cursor]["uid"] == command["uid"]:
			index = cursor
			break
	var instance: Dictionary = hand.pop_at(index)
	var card := _played_card(state, instance)
	instance.erase("cut")
	if instance.has("eager"):
		instance.erase("eager")
		for waiting in hand:
			if waiting.get("eager", false):
				waiting.erase("eager")
				waiting["cut"] = int(waiting.get("cut", 0)) - 1
				if waiting.cut <= 0:
					waiting.erase("cut")
	var unpaid: bool = instance.get("free", false)
	# A card counts the turns it was held only until it is played.
	var held: int = instance.get("held", 0)
	instance.erase("held")
	instance.erase("free")
	var enemy_index: int = -1 if command["target"] == null else command["target"]
	state["energy"] -= card["cost"]
	if card.get("x", false):
		# X is all the Energy left after the card's own cost. A free card counts it without spending it.
		state["x"] = maxi(0, int(state.energy))
		if not unpaid:
			state.energy = mini(0, int(state.energy))
	_log(state, "play", {"card": card["name"]} if not card.get("x", false) else {"card": card["name"], "x": state.x})
	if card.type == "attack":
		_clinging(state, ["thorn"])
		if state.player.hp <= 0:
			# The splinter was fatal, so the card never lands.
			state.piles.discard.append(instance)
			_settle(state)
			return
	EnemyTraits.card_played(self, state, card)
	BossRelics.card_played(self, state, card)
	if state.has("turnPlays"):
		state.turnPlays += 1
	if state.has("verdictEvidence"):
		state.verdictEvidence |= VERDICT_EVIDENCE.get(card.type, 0)
	if card.type == "attack" and state.has("turnAttacks"):
		state.turnAttacks += 1
		for foe_index in range(state.enemies.size()):
			var enemy: Dictionary = state.enemies[foe_index]
			if enemy.hp > 0:
				var intent := _enemy_move(state, foe_index)
				if intent.kind == "backpressure" and state.turnAttacks <= intent.limit:
					_log(state, "pressure_rise", {"actor": enemy.name, "charges": intent.charges, "limit": intent.limit})
	if card.type == "attack" and state.has("rules") and state.rules.has("jewelers_loupe") \
			and int(state.get("loupeTurn", -1)) != int(state.turn):
		# Jeweler's Loupe arms on the turn's first Attack; its first hit spends it.
		state["loupeTurn"] = int(state.turn)
		state["loupe"] = true
	var first_effect: int = state.events.size()
	if held > 0 and card.type == "attack" and state.has("rules") and state.rules.has("steeping_jar"):
		# Steeping Jar: a Retained attack hits harder for every turn it waited.
		state["steep"] = STEEPING_BONUS * held
		_log(state, "relic", {"id": state.rules.steeping_jar})
	if card.type == "attack" and state.has("rules"):
		_prime_first_hit(state, card)
	var twinned: bool = int(state.get("twinNext", 0)) > 0 and card.type != "power"
	if twinned:
		state.twinNext -= 1
	if int(state.get("refractNext", 0)) > 0 and card.type == "attack":
		state.refractNext -= 1
		state["refracting"] = true
		_log(state, "refracted", {"card": card.name})
	# The resolving card stays outside all piles until queued effects finish.
	for effect in card["effects"]:
		if effect.kind in PASSIVE_POWER_EFFECTS:
			continue
		var action := {"type": "card_effect", "effect": effect.duplicate(true), "target": enemy_index}
		if effect.kind in HELD_EFFECTS:
			action.effect["held"] = held
		if effect.kind == "breach_bonus":
			action["block_before_play"] = state.enemies[enemy_index].block
		state["actionQueue"].append(action)
	_drain_action_queue(state)
	for _echo in range(int(twinned) + _ghost_repeats(state, instance, card) + BossRelics.extra_repeats(self, state, instance, card)):
		if state.player.hp <= 0 or state.result != null:
			break
		_log(state, "twinned", {"card": card.name})
		var aim := enemy_index
		if _needs_target(card.effects, "") and (aim < 0 or state.enemies[aim].hp <= 0):
			aim = _first_living(state)
		if aim >= 0 or not _needs_target(card.effects, ""):
			for effect in card.effects:
				if effect.kind in PASSIVE_POWER_EFFECTS:
					continue
				var again := {"type": "card_effect", "effect": effect.duplicate(true), "target": aim}
				if effect.kind == "breach_bonus":
					again["block_before_play"] = state.enemies[aim].block
				state.actionQueue.append(again)
			_drain_action_queue(state)
	state.erase("steep")
	state.erase("firstHit")
	state.erase("refracting")
	state.erase("loupe")
	var played: Array = state.events.slice(first_effect)
	var broke := _play_removed_last_enemy_block(state, first_effect)
	var weakened := _play_weakened_enemy(state, first_effect)
	var cracked := _play_weakened_enemy(state, first_effect, "vulnerable")
	var destination := "powers" if card["type"] == "power" else ("exhaust" if card.get("exhaust", false) or instance.get("vanish", false) else "discard")
	destination = _chrysalis_destination(state, instance, card, destination)
	if destination != "chrysalis":
		state["piles"][destination].append(instance)
	_log(state, "move", {"uid": instance["uid"], "to": destination})
	if state.has("crucible") and instance.has("fused"):
		_crucible_after_play(state, instance, destination)
	if state.has("orrery"):
		_orrery_after_play(state, card, instance, destination)
	if state.has("alchemy"):
		state.alchemy.played.append(instance.uid)
		state.alchemy.lastPlay = {"card": instance.card, "upgraded": instance.upgraded, "target": enemy_index}
		if state.alchemy.playBlock > 0 and state.player.hp > 0:
			_gain_block(state, state.player, state.alchemy.playBlock)
	if state.has("twin") and not state.twin and state.player.hp > 0 and state.result == null:
		# Twinned Soul: the first card each turn resolves a second time.
		state.twin = true
		_log(state, "relic", {"id": state.rules.twinned_soul})
		_queue_item_effects(state, [{"kind": "echo_last", "amount": 1}], state.rules.twinned_soul)
	if state.has("forkPlays"):
		state.forkPlays += 1
		if state.forkPlays == RESONANCE_CARD and state.player.hp > 0 and state.result == null:
			_log(state, "relic", {"id": state.rules.resonance_fork})
			_queue_item_effects(state, [{"kind": "echo_last", "amount": 1}], state.rules.resonance_fork)
	if state.has("bead") and state.player.hp > 0 and state.result == null:
		var previous: String = state.bead.type
		state.bead.type = card.type
		if not previous.is_empty() and previous != card.type and int(state.bead.draws) < CHANGELING_DRAWS:
			state.bead.draws += 1
			_log(state, "relic", {"id": state.rules.changeling_bead})
			_queue_item_effects(state, [{"kind": "draw", "amount": 1}], state.rules.changeling_bead)
	if state.has("gong"):
		state.gong += 1
	if int(card.cost) == 0 and not card.get("x", false) and state.has("rules") and state.rules.has("pinfeather") and state.player.hp > 0:
		# Pinfeather Charm: every free card leaves 2 Block behind.
		_log(state, "relic", {"id": state.rules.pinfeather})
		_gain_block(state, state.player, PINFEATHER_GUARD)
	if state.has("top") and hand.is_empty() and int(state.top) < SPINNING_LIMIT and state.player.hp > 0 and state.result == null:
		state.top += 1
		_log(state, "relic", {"id": state.rules.spinning_top})
		_queue_item_effects(state, [{"kind": "draw", "amount": SPINNING_DRAW}], state.rules.spinning_top)
	match destination:
		"exhaust":
			_trigger_relics(state, "first_played_exhaust")
			_trigger_exhaust_strength(state)
		"powers":
			_trigger_relics(state, "first_played_power")
	if card.type == "skill":
		if state.has("beam"):
			state.beam = true
		_trigger_relics(state, "first_played_skill")
	elif card.type == "attack":
		_trigger_relics(state, "first_played_attack")
	if state.has("mimicType"):
		state.mimicType = card.type
	if state.has("lastCardType"):
		state["lastCardType"] = card.type
		if state.has("turnTypes"):
			# Spore Count lets a card that applied Poison stand in for any type.
			if not _power_effects(state, "spore_count").is_empty() and state.events.slice(first_effect).any(
					func(event): return event.kind == "status" and event.key == "poison" and event.amount > 0 and event.actor != state.player.name):
				state.lastCardType = "wild"
			state.turnTypes.append(state.lastCardType)
			if state.turnTypes.size() > 3:
				state.turnTypes.pop_front()
		if _play_emitted_event(state, first_effect, "follow"):
			state.follows += 1
			_trigger_relics(state, "first_follow")
			_trigger_guard_powers(state, "follow_guard")
			_trigger_thread_rewards(state)
	elif state.has("omens") and _play_emitted_event(state, first_effect, "omen_set"):
		_trigger_relics(state, "first_omen")
	if _play_emitted_event(state, first_effect, "temper"):
		_trigger_guard_powers(state, "temper_guard")
		_trigger_temper_blast(state)
	if instance.card == MOTE:
		_trigger_mote_blast(state)
	var splinter_powers := _power_triggers(state, "on_splinter") if instance.card == SPLINTER and enemy_index >= 0 else []
	if not splinter_powers.is_empty():
		for power in splinter_powers:
			for bonus in power.effects:
				state.actionQueue.append({"type": "item_effect", "source": power.source, "effect": bonus.duplicate(true), "target": enemy_index})
		_drain_action_queue(state)
	if instance.card == SHARD and state.has("rules") and state.player.hp > 0:
		if state.rules.has("shard_lens"):
			# Shardstorm Lens: each Glass Shard also cuts every enemy.
			_log(state, "relic", {"id": state.rules.shard_lens})
			_hit_all(state, SHARD_LENS_DAMAGE)
		if state.rules.has("mirror_kiln") and destination == "exhaust":
			_log(state, "relic", {"id": state.rules.mirror_kiln})
			_gain_heat(state, 1)
	if instance.card == SHARD:
		for power in _power_triggers(state, "on_shard"):
			for bonus in power.effects:
				state.actionQueue.append({"type": "item_effect", "source": power.source, "effect": bonus.duplicate(true), "target": -1})
		_drain_action_queue(state)
	if broke:
		_trigger_guard_powers(state, "break_guard")
	if cracked:
		_trigger_guard_powers(state, "fault_guard")
	if weakened:
		_trigger_guard_powers(state, "weak_guard")
	if held > 0:
		_trigger_guard_powers(state, "held_guard")
	if instance.upgraded:
		_trigger_relics(state, "first_upgraded_card")
	if card.get("retain", false):
		_trigger_relics(state, "first_played_retain")
	# Checked again here: a break caused by an earlier relic in this play has always counted.
	if _play_removed_last_enemy_block(state, first_effect):
		_trigger_relics(state, "first_block_break")
	if _play_emitted_event(state, first_effect, "death") and state.enemies.any(func(enemy): return enemy.hp > 0):
		_trigger_relics(state, "first_partial_kill")
	if _play_emitted_event(state, first_effect, "death"):
		_trigger_relics(state, "first_kill")
	if state.has("turnCards"):
		state.turnCards += 1
		if state.turnCards == 4:
			_trigger_relics(state, "fourth_card_turn")
	_count_tally(state, card.type)
	if destination == "exhaust":
		_count_tally(state, "exhaust")
	if instance.upgraded:
		_count_tally(state, "upgraded")
	_count_vocation(state, played, broke)
	_count_tally(state, "card")
	_settle(state)
	if state.result == null:
		_advance_clocks(state)
	if state.result == null and card.type == "skill":
		_swing_censers(state)
	if state.has("cardsPlayedThisTurn"):
		state.cardsPlayedThisTurn += 1
		if state.result == null and state.cardsPlayedThisTurn == 4:
			var amount: int = state.bossFourthCardBlock
			_log(state, "final_measure", {"amount": amount})
			for enemy in state.enemies:
				if enemy.hp > 0:
					_gain_block(state, enemy, amount)
	if state.result == null and BossRelics.active(state):
		BossRelics.card_resolved(self, state, card, instance)
		_settle(state)

# Energy left unspent when the player ends the turn feeds every living vigil Strength.
func _keep_vigils(state: Dictionary) -> void:
	var unspent: int = int(state.energy)
	if unspent <= 0:
		return
	for index in range(state.enemies.size()):
		var watchman: Dictionary = state.enemies[index]
		if watchman.hp <= 0 or not watchman.has("vigil"):
			continue
		_log(state, "vigil", {"actor": watchman.name, "target": index, "energy": unspent, "amount": unspent * int(watchman.vigil)})
		_give_status(state, watchman, "strength", unspent * int(watchman.vigil))

# Each Skill the player plays makes every living censer gain its Block.
func _swing_censers(state: Dictionary) -> void:
	for index in range(state.enemies.size()):
		var verger: Dictionary = state.enemies[index]
		if verger.hp <= 0 or not verger.has("censer"):
			continue
		_log(state, "censer", {"actor": verger.name, "target": index, "amount": verger.censer})
		_gain_block(state, verger, int(verger.censer))

# Each card played advances every living clock by one hour. At its limit it strikes
# Midnight at once, through the player's Block, and starts over.
func _advance_clocks(state: Dictionary) -> void:
	for index in range(state.enemies.size()):
		var clock: Dictionary = state.enemies[index]
		if clock.hp <= 0 or not clock.has("clock") or state.result != null:
			continue
		clock.hour += 1
		_log(state, "clock_tick", {"actor": clock.name, "target": index, "hour": clock.hour, "limit": clock.clock})
		if clock.hour >= clock.clock:
			clock.hour = 0
			_log(state, "midnight", {"actor": clock.name, "target": index, "amount": clock.midnight})
			_strike(state, clock, [-1], int(clock.midnight))
			_settle(state)

func _play_emitted_event(state: Dictionary, first_effect: int, event_kind: String) -> bool:
	for event_index in range(first_effect, state.events.size()):
		if state.events[event_index].kind == event_kind:
			return true
	return false

# Relics resolve after the card's own effects, so Weak or Vulnerable from a relic does not count for the card.
func _play_weakened_enemy(state: Dictionary, first_effect: int, key := "weak") -> bool:
	for event_index in range(first_effect, state.events.size()):
		var event: Dictionary = state.events[event_index]
		if event.kind == "relic":
			return false
		if event.kind == "status" and event.key == key and event.amount > 0 and event.actor != state.player.name:
			return true
	return false

func _play_removed_last_enemy_block(state: Dictionary, first_effect: int) -> bool:
	for event_index in range(first_effect, state.events.size()):
		var event: Dictionary = state.events[event_index]
		if ((event.kind == "damage" and event.absorbed > 0)
				or (event.kind == "strip_block" and event.amount > 0)) \
				and event.target >= 0 and state.enemies[event.target].block == 0:
			return true
	return false

func _pack_size(state: Dictionary, index: int) -> int:
	var pack := 0
	for other in range(state.enemies.size()):
		if other != index and state.enemies[other].hp > 0 and fights[state.encounter][other].moves.any(
				func(move): return move.kind == "pack"):
			pack += 1
	return pack

func _enemy_move(state: Dictionary, index: int, hand_size := -1) -> Dictionary:
	var move: Dictionary = fights[state["encounter"]][index]["moves"][state["enemies"][index]["move"]]
	if move.kind == "mimic":
		# Mimic becomes an ordinary move shaped by the last card type played this turn.
		var copied: String = state.get("mimicType", "")
		var shaped := {"kind": "weak", "amount": move.weak, "mimic": copied}
		if copied == "attack":
			shaped = {"kind": "attack", "amount": move.attack + state.enemyAttackBonus, "mimic": copied}
		elif copied == "skill":
			shaped = {"kind": "block", "amount": move.block, "mimic": copied}
		elif copied == "power":
			shaped = {"kind": "strength", "amount": move.strength, "mimic": copied}
		return shaped
	if move.kind == "pack":
		# Bites harder for each other living Hound when this Hound acts.
		var pack := _pack_size(state, index)
		var bite := move.duplicate()
		bite["pack"] = pack
		bite["amount"] = move.amount + state.enemyAttackBonus + pack * move.step
		return bite
	if move["kind"] == "charged_attack" and state["enemies"][index]["block"] == 0:
		return {"kind": "recover", "amount": 0}
	if move.kind == "echo":
		return _echo_move(state, move)
	if move.kind == "requiem":
		# HP lost since the player's turn began; Block-absorbed damage does not count.
		var enemy: Dictionary = state.enemies[index]
		var requiem := move.duplicate()
		requiem["amount"] = move.amount + state.enemyAttackBonus
		requiem["lost"] = maxi(0, int(enemy.requiem_mark) - int(enemy.hp))
		requiem["silenced"] = requiem.lost >= move.silence
		return requiem
	if move.kind in ["backpressure", "aftertone", "sounding", "verdict", "undertow", "gatefall", "slag_cast"] \
			or (state.enemyAttackBonus > 0 and move.kind in ATTACK_MOVES):
		var adjusted := move.duplicate()
		adjusted["amount"] += state["enemyAttackBonus"]
		if move.kind == "backpressure":
			adjusted.charges = mini(state.turnAttacks, move.limit)
			adjusted.amount += adjusted.charges * move.step
		elif move.kind == "aftertone":
			var cards: int = state.piles.hand.size() if hand_size < 0 else hand_size
			adjusted.charges = mini(cards, move.limit)
			adjusted.amount += adjusted.charges * move.step
		elif move.kind == "sounding":
			adjusted.linked = state.enemies[move.anchor].hp > 0
			if adjusted.linked:
				adjusted.amount += move.surge
		elif move.kind == "undertow":
			adjusted.bonus = mini(state.enemies[index].block, move.limit)
			adjusted.amount += adjusted.bonus
		elif move.kind == "gatefall":
			var enemy: Dictionary = state.enemies[index]
			# Poison and Scorch resolve before the strike and bypass Block.
			adjusted.gate_hp = maxi(0, enemy.hp - enemy.status.poison - enemy.status.scorch)
			adjusted.sealed_thresholds = enemy.gate_seals.filter(func(seal): return adjusted.gate_hp > seal)
			adjusted.amount += adjusted.sealed_thresholds.size() * move.per_seal
		elif move.kind == "slag_cast":
			adjusted.mantle = state.enemies[index].mantle
			adjusted.amount += adjusted.mantle * move.per_mantle
		elif move.kind == "verdict":
			adjusted.evidence = state.verdictEvidence
			adjusted.answered = state.verdictEvidence == FULL_VERDICT_EVIDENCE
		return adjusted
	return move

# Echo copies one hit of its source's attack this enemy phase: the move's base
# damage (including the attack oath) plus the source's Strength. Its own
# Strength and Weak and the player's Vulnerable then apply as usual. With no
# attacking source, it strikes for its own amount.
func _echo_move(state: Dictionary, move: Dictionary) -> Dictionary:
	var adjusted := move.duplicate()
	var copied := -1
	if state.get("echoPhase", false):
		copied = state.echoHits[move.source]
	else:
		var source: Dictionary = state.enemies[move.source]
		if source.hp - source.status.poison - source.status.scorch > 0:
			var source_move := _enemy_move(state, move.source)
			if source_move.kind in ATTACK_MOVES and source_move.kind != "echo":
				copied = maxi(0, int(source_move.amount) + int(source.status.strength))
	adjusted["echoing"] = copied >= 0
	adjusted["amount"] = copied if copied >= 0 else move.amount + state.enemyAttackBonus
	return adjusted

func _enemy_turn(state: Dictionary, index: int, hand_size: int) -> void:
	var enemy: Dictionary = state["enemies"][index]
	if enemy["hp"] == 0:
		return
	# Charged attacks and Undertow read the owner's Block before it expires.
	var move := _enemy_move(state, index, hand_size)
	enemy["block"] = 0
	_tick_damage_over_time(state, enemy, index)
	_settle(state)
	if state["result"] != null or enemy["hp"] == 0:
		return
	if enemy.has("traits"):
		EnemyTraits.enemy_turn(self, state, index)
	if enemy.has("stoke") and not enemy.struck and enemy.hp < enemy.maxHp:
		var healed := mini(int(enemy.stoke), int(enemy.maxHp - enemy.hp))
		enemy.hp += healed
		_log(state, "stoke", {"actor": enemy.name, "target": index, "amount": healed})
	var moves: Array = fights[state["encounter"]][index]["moves"]
	if enemy.get("slumber", false):
		# Lullaby Syrup: the enemy sleeps through this move, and its pattern still moves on.
		enemy.erase("slumber")
		_log(state, "alchemy", {"source": enemy.get("slumber_by", "lullabySyrup"), "text": "%s sleeps through its move" % enemy.name})
		enemy.erase("slumber_by")
		_tick_duration(enemy, not _power_effects(state, "vulnerable_hold").is_empty())
		enemy["move"] = (int(enemy["move"]) + 1) % moves.size()
		_settle(state)
		return
	state["actionQueue"].append({"type": "enemy_move", "index": index, "move": move.duplicate(true)})
	if state.has("echoHits") and move.kind in ATTACK_MOVES and move.kind != "echo":
		state.echoHits[index] = maxi(0, int(move.amount) + int(enemy.status.strength))
	if state.has("grudge"):
		state.grudge = index
	_drain_action_queue(state)
	if state.has("grudge"):
		state.grudge = -1
	_tick_duration(enemy, not _power_effects(state, "vulnerable_hold").is_empty())
	enemy["move"] = (int(enemy["move"]) + 1) % moves.size()
	_settle(state)

func _end_turn(state: Dictionary) -> void:
	if state.has("traitPlays"):
		EnemyTraits.turn_end(self, state)
		_settle(state)
	if BossRelics.active(state):
		BossRelics.turn_end(self, state)
		_settle(state)
	var borrowed := _rule_relic(state, "borrowed_hour")
	if not borrowed.is_empty() and state.energy > 0:
		_log(state, "relic", {"id": borrowed})
		state.borrowed.append({"turn": int(state.turn) + 2, "amount": mini(BORROWED_LIMIT, 2 * int(state.energy))})
	if int(state.get("gong", 0)) > 0 and state.result == null:
		# Dinner Gong: one damage to every enemy for each card played this turn.
		_log(state, "relic", {"id": state.rules.dinner_gong})
		_hit_all(state, int(state.gong))
		_settle(state)
	var violet_kept := _full_hand_relics(state)
	var pollen := _rule_relic(state, "ash_pollen")
	if not pollen.is_empty() and not state.piles.exhaust.is_empty() and state.result == null:
		# Ash Pollen: one damage to every enemy for each exhausted card, up to 4.
		_log(state, "relic", {"id": pollen})
		_hit_all(state, mini(ASH_POLLEN_LIMIT, state.piles.exhaust.size()))
		_settle(state)
	var coil := _rule_relic(state, "overcharge_coil")
	var struck := _heaviest_enemy(state) if not coil.is_empty() and state.energy > 0 and state.result == null else -1
	if struck >= 0:
		# Overcharge Coil: each unspent Energy deals 4 damage to the enemy with the most HP.
		_log(state, "relic", {"id": coil})
		_damage(state, state.enemies[struck], OVERCHARGE_DAMAGE * int(state.energy), struck, false, state.player.name)
		_settle(state)
	var valve := _rule_relic(state, "overflow_valve")
	if not valve.is_empty() and int(state.player.block) > OVERFLOW_FLOOR:
		_log(state, "relic", {"id": valve})
		_hit_all(state, mini(OVERFLOW_LIMIT, int(state.player.block) - OVERFLOW_FLOOR))
		_settle(state)
	# Relics that reward unspent Energy resolve before Vigils, discards and enemy turns.
	# Draw and Energy are rejected for these triggers, since both would be lost at once.
	if state["energy"] > 0:
		_trigger_relics(state, "turn_end_energy")
	for id in state.relics:
		if relic_definitions[id].trigger == "turn_end_heat" and state.player.get("heat", 0) >= relic_definitions[id].at_least:
			_log(state, "relic", {"id": id})
			_queue_item_effects(state, relic_definitions[id].effects, id)
	_keep_vigils(state)
	for power in _power_effects(state, "turn_wax"):
		_wax_omens(state, int(power.amount), power.source)
	# Vigil Strength comes from the hero's own end of turn, so its relics resolve before any enemy acts.
	_flush_deferred(state)
	_tick_duration(state["player"])
	if not _rule_relic(state, "quickwater").is_empty():
		_tick_duration(state["player"])
	if state.result == null:
		_clinging(state, ["hp", "weak"])
	# Aftertone counts the visible hand before discard, Retain and Ethereal resolve.
	var hand_size: int = state.piles.hand.size()
	var lung := _rule_relic(state, "glass_lung")
	if not lung.is_empty() and hand_size > 0 and state.result == null:
		_log(state, "relic", {"id": lung})
		_gain_block(state, state.player, 2 * hand_size)
	var retained := []
	var keep_all: bool = violet_kept or (state.has("alchemy") and state.alchemy.keepHand)
	if state.has("alchemy"):
		state.alchemy.keepHand = false
	for instance in state["piles"]["hand"]:
		instance.erase("free")
		instance.erase("cut")
		instance.erase("eager")
		var card := _card_of(instance)
		if card.get("ethereal", false) or instance.get("vanish", false):
			state["piles"]["exhaust"].append(instance)
			_log(state, "move", {"uid": instance["uid"], "to": "exhaust"})
			_feed_kiln(state)
		elif card.get("retain", false) or keep_all:
			instance["held"] = instance.get("held", 0) + 1
			retained.append(instance)
		else:
			state["piles"]["discard"].append(instance)
	state["piles"]["hand"] = retained
	var retained_count := retained.size()
	if state.get("extraTurn", false) and state.result == null:
		# The Long Dusk: another turn before any enemy acts.
		state.erase("extraTurn")
		_start_player(state, TURN_DRAW, retained_count)
		return
	if state.result == null and BossRelics.steals_turn(self, state):
		# Time boss relics (Stolen Hour): the enemies are skipped and the hero takes another turn at once.
		_start_player(state, TURN_DRAW, retained_count)
		return
	if state.has("echoHits"):
		state.echoPhase = true
		state.echoHits = state.enemies.map(func(_enemy): return -1)
	state["enemyPhase"] = true
	var phase_start: int = state.events.size()
	for index in range(state["enemies"].size()):
		if state["result"] != null:
			break
		var hp_before: int = state.player.hp
		_enemy_turn(state, index, hand_size)
		if state.result == null and state.player.hp < hp_before:
			_trigger_relics(state, "first_enemy_wound")
			if state.has("grievance"):
				state.grievance = mini(GRIEVANCE_LIMIT, int(state.grievance) + hp_before - int(state.player.hp))
		_flush_deferred(state)
	state.erase("enemyPhase")
	if state.result == null and _relic_waiting(state, "first_clean_round"):
		# Enemies must have hit Block, and nothing may have reached HP, even if a relic healed it back.
		var hero_hits: Array = state.events.slice(phase_start).filter(func(event): return event.kind == "damage" and event.target == -1)
		if not hero_hits.is_empty() and hero_hits.all(func(event): return event.amount == 0):
			state["cleanRoundPending"] = true
	if state.has("echoHits"):
		state.echoPhase = false
	if state["result"] == null:
		_start_player(state, TURN_DRAW, retained_count)

func setup_error(options: Dictionary) -> String:
	if not validation_error.is_empty():
		return validation_error
	var seed: Variant = options.get("seed")
	var encounter: Variant = options.get("encounter")
	var deck: Variant = options.get("deck")
	var character: Variant = options.get("character", Characters.BELLKEEPER)
	if not Characters.valid(character):
		return "Unknown combat character"
	var hp: Variant = options.get("hp", Characters.profile(character).max_hp)
	var maximum_hp: Variant = options.get("maxHp", hp)
	var attack_bonus: Variant = options.get("enemyAttackBonus", 0)
	if not _natural(seed) or seed > UINT32_MASK or not fights.has(encounter) \
			or not _natural(hp) or hp == 0 or not _natural(maximum_hp) or maximum_hp < hp \
			or typeof(deck) != TYPE_ARRAY or deck.is_empty():
		return "Invalid combat setup"
	if not _natural(attack_bonus) or attack_bonus > 24:
		return "Invalid enemy attack bonus"
	if not _natural(options.get("enemyStartBlock", 0)):
		return "Invalid opening enemy Block"
	var hp_percent: Variant = options.get("enemyHpPercent", 100)
	if not _natural(hp_percent) or hp_percent < 100 or hp_percent > 600:
		return "Invalid enemy HP percent"
	if not _natural(options.get("playerStartWeak", 0)):
		return "Invalid opening player Weak"
	var opening_hand: Variant = options.get("openingHandSize", TURN_DRAW)
	if not _natural(opening_hand) or opening_hand > HAND_LIMIT:
		return "Invalid opening hand size"
	if not _natural(options.get("potionLimit", 0)):
		return "Invalid potion limit"
	if not _natural(options.get("turnFourEnemyStrength", 0)):
		return "Invalid turn four Strength"
	if not _natural(options.get("bossFourthCardBlock", 0)):
		return "Invalid fourth card Block"
	if not options.get("bossMemory", {}) is Dictionary or not _natural(options.get("gold", 0)):
		return "Invalid boss relic memory"
	var growth: Variant = options.get("bossGrowth", {})
	if not growth is Dictionary or growth.keys().any(func(id): return not id is String) \
			or growth.values().any(func(amount): return not _natural(amount)):
		return "Invalid boss relic growth"
	if not options.get("openingRustFlake", false) is bool:
		return "Invalid opening Rust Flake rule"
	if not options.get("keepLastCards", false) is bool:
		return "Invalid last cards rule"
	if not options.get("reserveSiphonEnergy", false) is bool:
		return "Invalid Siphon reserve rule"
	for entry in deck:
		var item: Variant = {"card": entry} if entry is String else entry
		if not item is Dictionary or not definitions.has(item.get("card")) \
				or not Characters.can_use_card(definitions[item.card], character) \
				or definitions[item.card].get("combat_only", false) \
				or not item.get("upgraded", false) is bool \
				or (item.get("upgraded", false) and not definitions[item.card].has("upgrade")):
			return "Invalid card for this character's deck"
	var owned_relics: Variant = options.get("relics", [])
	var held_potions: Variant = options.get("potions", [])
	if typeof(owned_relics) != TYPE_ARRAY or typeof(held_potions) != TYPE_ARRAY:
		return "Invalid combat items"
	var seen := {}
	for id in owned_relics:
		if typeof(id) != TYPE_STRING or not relic_definitions.has(id) or seen.has(id):
			return "Invalid combat relic"
		if relic_definitions[id].get("character", character) != character:
			return "Relic belongs to a different character"
		seen[id] = true
	for id in held_potions:
		if id != null and (typeof(id) != TYPE_STRING or not potion_definitions.has(id)):
			return "Invalid combat potion"
	return ""

func start(options: Dictionary) -> Dictionary:
	var error := setup_error(options)
	if not error.is_empty():
		push_error(error)
		return {}
	var seed: int = options["seed"]
	var encounter: String = options["encounter"]
	var deck: Array = options["deck"]
	var character: String = options.get("character", Characters.BELLKEEPER)
	var profile := Characters.profile(character)
	var hp: int = options.get("hp", profile.max_hp)
	var owned_relics: Array = options.get("relics", [])
	var held_potions: Array = options.get("potions", [])
	var state := {
		"version": 1, "seed": seed, "encounter": encounter,
		"enemyAttackBonus": options.get("enemyAttackBonus", 0), "drainedEnergy": 0,
		"player": _actor(profile.name, hp), "enemies": [],
		"energy": 0, "turn": 0, "nextUid": 1, "result": null,
		"piles": {"draw": [], "hand": [], "discard": [], "exhaust": [], "powers": []},
		"rng": {"shuffle": (seed ^ 0x61797473) & UINT32_MASK},
		"events": [], "commands": [], "actionQueue": [], "resolving": false,
		"relics": owned_relics.duplicate(true), "relicUsed": {},
		"potions": held_potions.duplicate(true)
	}
	state["player"]["maxHp"] = options.get("maxHp", hp)
	if options.has("potionLimit"):
		state["potionsRemaining"] = options.potionLimit
	if options.has("turnFourEnemyStrength"):
		state["turnFourEnemyStrength"] = options.turnFourEnemyStrength
	if options.get("bossFourthCardBlock", 0) > 0:
		state["bossFourthCardBlock"] = options.bossFourthCardBlock
		state["cardsPlayedThisTurn"] = 0
	if options.get("keepLastCards", false):
		state["keepLastCards"] = true
	Content.note_kept_cards(relic_definitions, state.has("keepLastCards"))
	if options.get("reserveSiphonEnergy", false):
		state["reserveSiphonEnergy"] = true
	if character != Characters.BELLKEEPER:
		state["character"] = character
	if character == Characters.GLASSWRIGHT:
		state.player["heat"] = 0
	elif character == Characters.MOTHBINDER:
		state["lastCardType"] = ""
		state["follows"] = 0
	elif character == Characters.STARREADER:
		state["omens"] = []
		state["omensKept"] = 0
	for id in held_potions:
		if id != null and potion_definitions[id].effects.any(func(effect): return effect.kind in ALCHEMY_STATE_KINDS):
			state["alchemy"] = {"played": [], "lastTurn": [], "lastPlay": {}, "playBlock": 0, "keepHand": false, "nextTurn": []}
			break
	for id in owned_relics:
		var owned: Dictionary = relic_definitions[id]
		if owned.trigger == "rule":
			if not state.has("rules"):
				state["rules"] = {}
			state.rules[owned.rule] = id
		if not state.has("alchemy") and (owned.get("rule") in ["resonance_fork", "twinned_soul"] \
				or owned.effects.any(func(effect): return effect.kind in ALCHEMY_STATE_KINDS)):
			state["alchemy"] = {"played": [], "lastTurn": [], "lastPlay": {}, "playBlock": 0, "keepHand": false, "nextTurn": []}
	if state.has("rules"):
		if state.rules.has("borrowed_hour"):
			state["borrowed"] = []
		if state.rules.has("resonance_fork"):
			state["forkPlays"] = 0
		if state.rules.has("grudge_mirror"):
			state["grudge"] = -1
		if state.rules.has("grievance"):
			state["grievance"] = 0
		if state.rules.has("changeling_bead"):
			state["bead"] = {"type": "", "draws": 0}
		if state.rules.has("spinning_top"):
			state["top"] = 0
		if state.rules.has("dinner_gong"):
			state["gong"] = 0
		if state.rules.has("second_shadow"):
			state["shadow"] = true
		if state.rules.has("twinned_soul"):
			state["twin"] = false
		if state.rules.has("balance_beam"):
			state["beam"] = false
	for id in owned_relics:
		state["relicUsed"][id] = false
		if relic_definitions[id].trigger == "fourth_card_turn":
			state["turnCards"] = 0
		elif relic_definitions[id].trigger == "tally":
			if not state.has("tallies"):
				state["tallies"] = {}
			state.tallies[id] = 0
			if relic_definitions[id].get("once_per_turn", false):
				state["tallyPaidTurn"] = {}
	var opening_block: int = options.get("enemyStartBlock", 0)
	var hp_percent: int = options.get("enemyHpPercent", 100)
	for enemy in fights[encounter]:
		# Tougher enemies (version 132) scale every enemy's HP, rounding to the nearest point.
		var actor := _actor(enemy["name"], (int(enemy["hp"]) * hp_percent + 50) / 100)
		if enemy.has("shell"):
			actor["shell"] = enemy.shell
		if enemy.has("burst"):
			actor["burst"] = enemy.burst
		if enemy.has("grief"):
			actor["grief"] = enemy.grief
		if enemy.has("vigil"):
			actor["vigil"] = enemy.vigil
		if enemy.has("molten"):
			actor["molten"] = enemy.molten
			actor["molten_strength"] = enemy.molten_strength
			actor["molten_spent"] = false
		if enemy.has("moorings"):
			actor["moorings"] = enemy.moorings
			actor["moored_taken"] = 0
		if enemy.has("censer"):
			actor["censer"] = enemy.censer
		if enemy.has("reflux"):
			actor["reflux"] = enemy.reflux
		if enemy.has("accrete"):
			actor["accrete"] = enemy.accrete
			actor["accrete_under"] = enemy.accrete_under
		if enemy.has("clock"):
			actor["clock"] = enemy.clock
			actor["midnight"] = enemy.midnight
			actor["hour"] = 0
		if enemy.has("stoke"):
			actor["stoke"] = enemy.stoke
			actor["struck"] = false
		if enemy.has("gate_seals"):
			actor["gate_seals"] = enemy.gate_seals.duplicate()
		if enemy.moves.any(func(move): return move.kind == "pour_mantle"):
			actor["mantle"] = 0
		if options.get("enemyTraits", false):
			var traits := EnemyTraits.for_enemy(encounter, state["enemies"].size())
			if not traits.is_empty():
				# Enemy traits (version 140) are passive rules read by enemy_traits.gd.
				actor["traits"] = traits
				state["traitPlays"] = 0
		state["enemies"].append(actor)
		if opening_block > 0:
			_gain_block(state, actor, opening_block)
		if enemy.moves.any(func(move): return move.kind == "backpressure"):
			state.turnAttacks = 0
		if enemy.moves.any(func(move): return move.kind == "requiem"):
			actor["requiem_mark"] = actor.hp
		if enemy.moves.any(func(move): return move.kind == "lull"):
			state["lull"] = 0
		if enemy.moves.any(func(move): return move.kind == "mimic"):
			state["mimicType"] = ""
		if enemy.moves.any(func(move): return move.kind == "echo"):
			state.echoHits = []
			state.echoPhase = false
		if enemy.moves.any(func(move): return move.kind == "verdict"):
			state.verdictEvidence = 0
	for entry in deck:
		var item: Variant = {"card": entry} if typeof(entry) == TYPE_STRING else entry
		state["piles"]["draw"].append(_add_card(state, item["card"], item.get("upgraded", false)))
		if not state.has("alchemy") and _bends_alchemy(definitions[item.card]):
			state["alchemy"] = {"played": [], "lastTurn": [], "lastPlay": {}, "playBlock": 0, "keepHand": false, "nextTurn": []}
		# Only fights with a Pealing card count plays, so older fights keep their exact state.
		if not state.has("turnPlays") and (_uses_peal(definitions[item["card"]]) or uses_kinds(definitions[item.card], PLAY_COUNT_EFFECTS)):
			state["turnPlays"] = 0
		if state.has("lastCardType") and not state.has("turnTypes") and uses_kinds(definitions[item.card], BROOD_EFFECTS):
			state["turnTypes"] = []
			state["patterns"] = 0
			state["patternsFight"] = 0
			state["cocoons"] = []
			state["emerged"] = 0
	if character == Characters.BELLKEEPER and (options.get("bell", false) \
			or deck.any(func(entry): return definitions[entry if entry is String else entry.card].get("bell", false))):
		state["bell"] = new_bell()
		_belfry_rope(state)
	if character == Characters.GLASSWRIGHT and (options.get("crucible", false) \
			or deck.any(func(entry): return definitions[entry if entry is String else entry.card].get("crucible", false))):
		state["crucible"] = new_crucible()
	if character == Characters.STARREADER and (options.get("orrery", false) \
			or deck.any(func(entry): return definitions[entry if entry is String else entry.card].get("orrery", false))):
		state["orrery"] = new_orrery(seed)
	if character == Characters.MOTHBINDER and (options.get("chrysalis", false) \
			or deck.any(func(entry): return definitions[entry if entry is String else entry.card].get("chrysalis", false))):
		state["chrysalis"] = new_chrysalis()
		# Follow belongs to the older Mothbinder cards, so a Chrysalis fight does not track it.
		state.erase("lastCardType")
		state.erase("follows")
	_shuffle(state["piles"]["draw"], state["rng"])
	if options.get("openingRustFlake", false):
		state.piles.draw.append(_add_card(state, "rustFlake"))
	var opening_weak: int = options.get("playerStartWeak", 0)
	if opening_weak > 0:
		_give_status(state, state.player, "weak", opening_weak)
	_pay_fight_costs(state)
	if owned_relics.any(func(id): return relic_definitions[id].get("boss", false)):
		state["bossRelics"] = true
		state["bossGrowth"] = options.get("bossGrowth", {}).duplicate()
		state["bossMemory"] = options.get("bossMemory", {}).duplicate(true)
		state["runGold"] = int(options.get("gold", 0))
		state["bossGold"] = 0
		BossRelics.fight_start(self, state)
	_start_player(state, options.get("openingHandSize", TURN_DRAW))
	_trigger_relics(state, "combat_start")
	if state.player.hp * 2 <= int(state.player.maxHp):
		_trigger_relics(state, "first_bloodied")
	return state

# A card that bends an alchemy kind (or can turn into one) needs the alchemy record from the first turn.
static func _bends_alchemy(definition: Dictionary) -> bool:
	if uses_kinds(definition, ["metamorph"]):
		return true
	return _effects_bend(definition.get("effects", []) + definition.get("upgrade", {}).get("effects", []))

static func _effects_bend(effects: Array) -> bool:
	for effect in effects:
		if not effect is Dictionary:
			continue
		if effect.get("kind") == "bend" and effect.get("effect") is Dictionary and effect.effect.get("kind") in ALCHEMY_STATE_KINDS:
			return true
		if effect.get("effects") is Array and _effects_bend(effect.effects):
			return true
	return false

# Bargain costs are part of the opening state, so gaining Weak or enemy Strength here triggers no relic.
# HP lost here can still leave the hero at half HP, which the opening check in start() then sees.
func _pay_fight_costs(state: Dictionary) -> void:
	for id in state.relics:
		var cost: Dictionary = relic_definitions[id].get("cost", {})
		if cost.has("enemy_strength"):
			for enemy in state.enemies:
				enemy.status.strength += cost.enemy_strength
			_log(state, "bargain", {"id": id, "cost": "enemy_strength", "amount": cost.enemy_strength})
		if cost.has("fight_weak"):
			state.player.status.weak += cost.fight_weak
			_log(state, "bargain", {"id": id, "cost": "fight_weak", "amount": cost.fight_weak})
		if cost.has("fight_hp"):
			var paid := mini(cost.fight_hp, int(state.player.hp) - 1)
			state.player.hp -= paid
			_log(state, "bargain", {"id": id, "cost": "fight_hp", "amount": paid})

func rejection(state: Dictionary, command: Dictionary) -> Variant:
	if state["resolving"] or not state["actionQueue"].is_empty():
		return "Resolution in progress."
	if state["result"] != null:
		return "Combat is over."
	if command.get("type") == "end":
		return null
	if command.get("type") == "fuse":
		return _fuse_rejection(state, command)
	if command.get("type") == "potion":
		var slot: Variant = command.get("slot")
		if not _natural(slot) or slot >= state["potions"].size() or state["potions"][slot] == null:
			return "Select an occupied potion slot."
		if state.get("potionsRemaining", 1) == 0:
			return "This fight's potion allowance is spent."
		if _potion_needs_target(state.potions[slot]) and not _is_living_target(state, command.get("target")):
			return "Select a living enemy."
		return null
	if command.get("type") in ORRERY_COMMANDS:
		return _orrery_rejection(state, command)
	if command.get("type") in ["wrap", "hatch"]:
		return _chrysalis_rejection(state, command)
	if command.get("type") != "play":
		return "Unknown action."
	var instance: Dictionary = {}
	for item in state["piles"]["hand"]:
		if item["uid"] == command.get("uid"):
			instance = item
			break
	if instance.is_empty():
		return "Card is no longer in hand."
	var card := _card_of(instance)
	if card.get("unplayable", false):
		return "Unplayable."
	if state["energy"] < card["cost"] and (not state.has("bossRelics") or BossRelics.EngineGroup.blood_cost(state, int(card.cost)) <= 0):
		# Blood Price (boss engine group) pays missing Energy in HP.
		return "Insufficient energy."
	if card.get("x", false) and x_times(card, int(state.energy)) <= 0:
		return "Needs at least 1 Energy."
	if _needs_target(card.effects, state.get("lastCardType", "")) and not _is_living_target(state, command.get("target")):
		return "Select a living enemy."
	return null

# How many times an X card would resolve with this much Energy.
static func x_times(card: Dictionary, energy: int) -> int:
	var times := 0
	for effect in card.effects:
		if effect.kind == "x":
			times = maxi(times, maxi(0, energy - int(card.cost)) + int(effect.amount))
	return times

func _is_living_target(state: Dictionary, target: Variant) -> bool:
	return _natural(target) and target < state.enemies.size() and state.enemies[target].hp > 0

func dispatch(state: Dictionary, command: Dictionary) -> Dictionary:
	var reason: Variant = rejection(state, command)
	if reason != null:
		return {"ok": false, "reason": reason}
	var accepted: Dictionary
	match command["type"]:
		"end":
			accepted = {"type": "end"}
		"potion":
			accepted = {"type": "potion", "slot": command["slot"]}
			if _potion_needs_target(state.potions[command.slot]):
				accepted["target"] = command.target
		"fuse":
			accepted = {"type": "fuse", "uids": [command.uids[0], command.uids[1]]}
		"orrery", "reorder", "eclipse":
			accepted = orrery_accepted(command)
		"wrap", "hatch":
			accepted = {"type": command.type, "uid": command.uid} if command.type == "wrap" else {"type": "hatch", "slot": command.slot}
		_:
			accepted = {"type": "play", "uid": command["uid"],
				"target": command.get("target") if _natural(command.get("target")) else null}
	state["commands"].append(accepted)
	match accepted["type"]:
		"end":
			_end_turn(state)
		"potion":
			_use_potion(state, accepted)
		"fuse":
			_fuse(state, accepted.uids)
		"orrery", "reorder", "eclipse":
			_orrery_command(state, accepted)
		"wrap", "hatch":
			_chrysalis_command(state, accepted)
		_:
			_play(state, accepted)
	# Damage outside the queue, such as a Tower Clock striking at Midnight, resolves before the command returns.
	if state.result == null:
		_flush_relic_triggers(state)
	else:
		for key in ["reshufflePending", "bloodiedPending", "debuffPending", "enemyStrengthPending", "cleanRoundPending"]:
			state.erase(key)
	return {"ok": true}

func replay(options: Dictionary, commands: Array) -> Dictionary:
	var state := start(options)
	if state.is_empty():
		return {}
	for command in commands:
		var result := dispatch(state, command)
		if not result["ok"]:
			push_error("Invalid replay: " + str(result["reason"]))
			return {}
	return state

func preview(state: Dictionary, instance: Dictionary, target_index: int = -1) -> Array:
	return _preview_hits(state, {"type": "play", "uid": instance.uid, "target": target_index})

func preview_potion(state: Dictionary, slot: int, target_index: int = -1) -> Array:
	return _preview_hits(state, {"type": "potion", "slot": slot, "target": target_index})

func _preview_hits(state: Dictionary, command: Dictionary) -> Array:
	var copy: Dictionary = state.duplicate(true)
	copy["events"] = []
	copy["commands"] = []
	if not dispatch(copy, command)["ok"]:
		return []
	var hits := []
	for event in copy["events"]:
		if event["kind"] == "damage" and event["target"] >= 0:
			hits.append(event)
		elif event.kind == "strip_block":
			hits.append({"kind": "strip_block", "target": event.target, "amount": 0, "absorbed": event.amount})
		elif event.kind == "mantle_shed":
			hits.append({"kind": "mantle_shed", "target": event.target, "amount": 0, "absorbed": 0})
	return hits

func view(state: Dictionary) -> Dictionary:
	var hand := []
	for instance in state["piles"]["hand"]:
		var card := _played_card(state, instance).duplicate(true)
		card.merge(instance.duplicate(true), true)
		card["target"] = _needs_target(card.effects, state.get("lastCardType", ""))
		if card.get("x", false):
			card["times"] = x_times(card, int(state.energy))
		if state.has("bossRelics") and int(card.cost) > int(state.energy):
			# Blood Price (boss engine group): the HP this card takes for the Energy missing.
			var price := BossRelics.EngineGroup.blood_cost(state, int(card.cost))
			if price > 0:
				card["blood_price"] = price
		for effect in card.effects:
			if effect.kind == "return_discard":
				var index := _last_discard_index(state.piles.discard, effect.card_type)
				card["return_candidate"] = _card_of(state.piles.discard[index]).name if index >= 0 else ""
				break
			elif effect.kind in ["attack_empty_draw", "block_deep_draw"]:
				card["draw_bonus"] = draw_pile_bonus(effect, state.piles.draw.size())
			elif effect.kind == "exhaust_basic":
				var index := _last_basic_discard_index(state)
				card["exhaust_candidate"] = _card_of(state.piles.discard[index]).name if index >= 0 else ""
		hand.append(card)
	var counts := {}
	for pile_name in state["piles"]:
		counts[pile_name] = state["piles"][pile_name].size()
	var relics := []
	for id in state["relics"]:
		var definition: Dictionary = relic_definitions[id]
		relics.append({
			"id": id, "name": definition["name"], "description": definition["description"],
			"used": state["relicUsed"][id]
		})
		if definition["trigger"] == "fourth_card_turn" and not state["relicUsed"][id]:
			relics[-1]["progress"] = "%d/4" % mini(4, state.turnCards)
		elif definition["trigger"] == "tally" and definition.every > 1:
			relics[-1]["progress"] = "%d/%d" % [state.tallies[id] % int(definition.every), definition.every]
		elif definition.get("boss", false):
			# A boss relic shows how far it has grown this run.
			relics[-1]["progress"] = str(int(state.get("bossGrowth", {}).get(id, 0)))
	var potions := []
	for id in state["potions"]:
		if id == null:
			potions.append(null)
		else:
			var definition: Dictionary = potion_definitions[id]
			var potion := {
				"id": id, "name": definition["name"], "description": definition["description"]
			}
			if _potion_needs_target(id):
				potion["target"] = true
			potions.append(potion)
	var enemies := []
	var player_at_enemy_phase: Dictionary = state["player"].duplicate(true)
	_tick_duration(player_at_enemy_phase)
	if not _rule_relic(state, "quickwater").is_empty():
		_tick_duration(player_at_enemy_phase)
	for index in range(state["enemies"].size()):
		var enemy: Dictionary = state["enemies"][index]
		var intent: Variant = null
		if enemy["hp"] > 0 and enemy.has("grief"):
			# Earlier enemies that Poison or Scorch will kill before this Mourner acts add their Grief.
			var mourned := 0
			for other in range(index):
				var ally: Dictionary = state.enemies[other]
				if ally.hp > 0 and ally.hp - ally.status.poison - ally.status.scorch <= 0:
					mourned += 1
			if mourned > 0:
				enemy = enemy.duplicate(true)
				enemy.status.strength += mourned * int(enemy.grief)
		if enemy["hp"] > 0:
			var move := _enemy_move(state, index)
			intent = move.duplicate(true)
			if move["kind"] in ATTACK_MOVES:
				intent["amount"] = _attack_value(move["amount"], enemy, player_at_enemy_phase)
			if move.kind == "return_stroke":
				intent["braced"] = player_at_enemy_phase.block >= move.threshold
			elif move.kind == "backpressure":
				var added: int = move.step if move.charges < move.limit else 0
				intent["next_amount"] = _attack_value(move.amount + added, enemy, player_at_enemy_phase)
			elif move.kind == "aftertone":
				var removed: int = move.step if hand.size() <= move.limit and move.charges > 0 else 0
				intent["next_amount"] = _attack_value(move.amount - removed, enemy, player_at_enemy_phase)
			elif move.kind == "sounding" and move.linked:
				intent["unlinked_amount"] = _attack_value(move.amount - move.surge, enemy, player_at_enemy_phase)
				intent["anchor_name"] = state.enemies[move.anchor].name
			elif move.kind == "undertow":
				intent["base_damage"] = _attack_value(move.amount - move.bonus, enemy, player_at_enemy_phase)
			elif move.kind == "gatefall":
				var base: int = move.amount - move.sealed_thresholds.size() * move.per_seal
				intent["damage_by_seals"] = [0, 1, 2].map(
					func(count): return _attack_value(base + count * move.per_seal, enemy, player_at_enemy_phase))
			elif move.kind == "slag_cast":
				var base: int = move.amount - move.mantle * move.per_mantle
				intent["damage_by_mantle"] = range(move.mantle + 1).map(
					func(layers): return _attack_value(base + layers * move.per_mantle, enemy, player_at_enemy_phase))
			elif move.kind == "echo":
				intent["source_name"] = state.enemies[move.source].name
				intent["fallback"] = _attack_value(fights[state.encounter][index].moves[enemy.move].amount
					+ state.enemyAttackBonus, enemy, player_at_enemy_phase)
			if move.has("mimic"):
				var pattern: Dictionary = fights[state.encounter][index].moves[enemy.move]
				intent["mimic_attack"] = _attack_value(pattern.attack + state.enemyAttackBonus, enemy, player_at_enemy_phase)
				intent["mimic_block"] = pattern.block
				intent["mimic_strength"] = pattern.strength
				intent["mimic_weak"] = pattern.weak
			if move.kind == "pack":
				# Earlier Hounds that Poison or Scorch will kill before this one acts leave the pack.
				var lost := 0
				for other in range(index):
					var ally: Dictionary = state.enemies[other]
					if ally.hp > 0 and ally.hp - ally.status.poison - ally.status.scorch <= 0 \
							and fights[state.encounter][other].moves.any(func(entry): return entry.kind == "pack"):
						lost += 1
				intent["pack"] = move.pack - lost
				intent["amount"] = _attack_value(move.amount - lost * move.step, enemy, player_at_enemy_phase)
				intent["lone_amount"] = _attack_value(move.amount - move.pack * move.step, enemy, player_at_enemy_phase)
			if move.kind == "muster":
				var raised := _muster_target(state, index, true)
				intent["raises"] = state.enemies[raised].name if raised >= 0 else ""
			if move.kind == "pilfer":
				var standing: int = enemy.hp - enemy.status.poison - enemy.status.scorch
				intent["taken"] = mini(int(move.amount), int(player_at_enemy_phase.block)) if standing > 0 else 0
			elif move.kind == "fuse":
				# The blast as it stands now; Weak and Vulnerable are judged when it lands.
				intent["blast"] = move.blast + state.enemyAttackBonus + int(enemy.status.strength)
			elif move.kind == "leech":
				# Heals by the HP the strike would take through the player's Block.
				var loss := maxi(0, int(intent.amount) - int(player_at_enemy_phase.block))
				var after_ticks: int = enemy.hp - enemy.status.poison - enemy.status.scorch
				intent["heal"] = mini(loss, enemy.maxHp - after_ticks) if loss < player_at_enemy_phase.hp and after_ticks > 0 else 0
			elif move.kind == "hot_rivet":
				var hp_loss := maxi(0, int(intent.amount) - int(player_at_enemy_phase.block))
				intent["scorch"] = mini(move.cap, hp_loss) if hp_loss < player_at_enemy_phase.hp else 0
			elif move.kind == "draft_guard":
				var allies := _draft_recipients(state.enemies, index, true)
				intent["spent"] = mini(move.cap, state.player.status.scorch) if enemy in allies else 0
				intent["amount"] = intent.spent * move.amount
				intent["recipients"] = allies.map(func(ally): return ally.name)
			elif move.kind == "spill":
				intent["card_name"] = definitions[move.card].name
			elif move.kind == "siphon" and state.get("reserveSiphonEnergy", false):
				intent["reserve"] = 1
				intent["next_energy"] = START_ENERGY - _siphon_amount(state, move)
				for id in state.relics:
					if relic_definitions[id].trigger == "each_turn":
						for effect in relic_definitions[id].effects:
							intent.next_energy += int(effect.amount) if effect.kind == "energy" else 0
			elif move.kind == "ward_ally":
				var recipient := _ward_recipient(state.enemies, index, true)
				if recipient != index:
					intent["recipient"] = state.enemies[recipient].name
		var shown := {
			"name": enemy["name"], "hp": enemy["hp"], "maxHp": enemy["maxHp"],
			"block": enemy["block"], "status": state.enemies[index].status.duplicate(true), "intent": intent
		}
		if enemy.has("traits"):
			shown["traits"] = enemy.traits.duplicate()
		if enemy.has("glaze"):
			shown["glaze"] = enemy.glaze.duplicate()
		if enemy.has("shell"):
			shown["shell"] = enemy.shell
		if enemy.has("burst"):
			shown["burst"] = enemy.burst
		if enemy.has("grief"):
			shown["grief"] = enemy.grief
		if enemy.has("vigil"):
			shown["vigil"] = enemy.vigil
		if enemy.has("molten"):
			shown["molten"] = enemy.molten
			shown["molten_strength"] = enemy.molten_strength
			shown["molten_spent"] = enemy.molten_spent
		if enemy.has("moorings"):
			shown["moorings"] = enemy.moorings
			shown["moored_taken"] = enemy.moored_taken
		if enemy.has("censer"):
			shown["censer"] = enemy.censer
		if enemy.has("reflux"):
			shown["reflux"] = enemy.reflux
		if enemy.has("accrete"):
			shown["accrete"] = enemy.accrete
			shown["accrete_under"] = enemy.accrete_under
		if enemy.has("clock"):
			shown["clock"] = enemy.clock
			shown["hour"] = enemy.hour
			shown["midnight"] = _attack_value(int(enemy.midnight), enemy, state.player)
		if enemy.has("stoke"):
			shown["stoke"] = enemy.stoke
			shown["struck"] = enemy.struck
		if enemy.has("mantle"):
			shown["mantle"] = enemy.mantle
		if enemy.has("gate_seals"):
			shown["gate_seals"] = enemy.gate_seals.filter(func(seal): return enemy.hp > seal)
		if enemy.get("slumber", false):
			shown["slumber"] = true
		enemies.append(shown)
	var visible := {
		"player": state["player"].duplicate(true), "turn": state["turn"],
		"energy": state["energy"], "result": state["result"], "hand": hand,
		"counts": counts, "relics": relics, "potions": potions, "enemies": enemies,
		"events": state["events"].slice(maxi(0, state["events"].size() - 12)).duplicate(true)
	}
	if state.has("alchemy"):
		var record: Dictionary = state.alchemy
		var echo := {}
		if not record.lastPlay.is_empty():
			var echoed := _played_card(state, {"card": record.lastPlay.card, "upgraded": record.lastPlay.upgraded, "uid": -1})
			echo = {"name": echoed.name, "type": echoed.type, "cost": echoed.cost, "effects": echoed.effects.duplicate(true)}
		var discarded: Array = state.piles.discard.map(func(instance): return instance.uid)
		visible["alchemy"] = {
			"returnable": record.lastTurn.filter(func(uid): return uid in discarded).size(), "echo": echo,
			"play_block": record.playBlock, "keep_hand": record.keepHand, "pending": record.nextTurn.size(),
			"plays": state.events.filter(func(event): return event.kind == "play").size(), "hp_lost": _recent_hp_lost(state)
		}
	var ready_strength := 0
	for power in _ready_turn_powers(state, "exhaust_strength"):
		ready_strength += int(power.amount)
	if ready_strength > 0:
		visible["exhaust_strength"] = ready_strength
	var break_guard := 0
	for power in _ready_turn_powers(state, "break_guard"):
		break_guard += maxi(0, power.amount + state.player.status.dexterity)
	if break_guard > 0:
		visible["break_guard"] = break_guard
	var held_guard := 0
	for power in _ready_turn_powers(state, "held_guard"):
		held_guard += maxi(0, power.amount + state.player.status.dexterity)
	if held_guard > 0:
		visible["held_guard"] = held_guard
	var weak_guard := 0
	for power in _ready_turn_powers(state, "weak_guard"):
		weak_guard += maxi(0, power.amount + state.player.status.dexterity)
	if weak_guard > 0:
		visible["weak_guard"] = weak_guard
	if state.player.has("heat"):
		var temper_block := 0
		for power in _ready_turn_powers(state, "temper_guard"):
			temper_block += maxi(0, power.amount + state.player.status.dexterity)
		if temper_block > 0:
			visible["temper_guard"] = temper_block
		var sparks := []
		for power in _ready_turn_powers(state, "temper_blast"):
			sparks.append(power.amount)
		if not sparks.is_empty():
			visible["temper_blast"] = sparks
	var fault_guard := 0
	for power in _ready_turn_powers(state, "fault_guard"):
		fault_guard += maxi(0, power.amount + state.player.status.dexterity)
	if fault_guard > 0:
		visible["fault_guard"] = fault_guard
	if not _power_effects(state, "vulnerable_hold").is_empty():
		visible["vulnerable_hold"] = true
	if not _power_effects(state, "scorch_hold").is_empty():
		visible["scorch_hold"] = true
	var set_total: int = state.get("setBlock", 0)
	for power in _power_effects(state, "turn_set"):
		set_total += power.amount
	if set_total > 0:
		visible["set_block"] = set_total
	if state.get("kept", 0) > 0:
		visible["kept"] = state.kept
	var panes := _power_effects(state, "kept_blast").map(func(power): return power.amount)
	if not panes.is_empty():
		visible["kept_blast"] = panes
	if state.get("burntFight", 0) > 0:
		visible["burnt"] = state.burntFight
	var shards := shards_played(state.piles.exhaust)
	if shards > 0:
		visible["shards_played"] = shards
	if state.player.has("heat") and heat_limit(state) != Characters.HEAT_LIMIT:
		visible["heat_limit"] = heat_limit(state)
	if state.has("lastCardType"):
		visible["last_card_type"] = state.lastCardType
		visible["follows"] = state.follows
		visible["motes_played"] = motes_played(state.piles.exhaust)
		var dust := _power_effects(state, "mote_blast").map(func(power): return power.amount)
		if not dust.is_empty():
			visible["mote_blast"] = dust
		var rewards := _power_effects(state, "thread_reward").filter(func(power): return power.amount > state.follows)
		if not rewards.is_empty():
			visible["thread_rewards"] = rewards.map(func(power): return power.amount)
		if state.has("turnTypes"):
			visible["turn_types"] = state.turnTypes.duplicate()
			visible["patterns"] = state.patterns
			visible["emerged"] = state.emerged
			visible["cocoons"] = state.cocoons.map(func(cocoon): return {"name": _card_of(cocoon.instance).name, "wait": cocoon.wait})
			visible["spore_count"] = not _power_effects(state, "spore_count").is_empty()
			var pattern_rewards := _power_triggers(state, "on_pattern").map(func(power): return power.effects)
			if not pattern_rewards.is_empty():
				visible["pattern_rewards"] = pattern_rewards
		var ready_guard := 0
		for power in _ready_turn_powers(state, "follow_guard"):
			ready_guard += maxi(0, power.amount + state.player.status.dexterity)
		if ready_guard > 0:
			visible["follow_guard"] = ready_guard
	if state.has("orrery"):
		visible["orrery"] = orrery_view(state)
	if state.has("chrysalis"):
		visible["chrysalis"] = chrysalis_view(state)
	if state.has("bell"):
		visible["bell"] = state.bell.duplicate(true)
		visible["bell"].erase("ringing")
	if state.has("crucible"):
		visible["crucible"] = crucible_view(state)
	if state.has("omens"):
		visible["omens"] = state.omens.duplicate(true)
		visible["omens_kept"] = state.omensKept
		var pole: int = _power_effects(state, "far_strength").reduce(func(total, power): return total + power.amount, 0)
		if pole > 0:
			visible["far_strength"] = pole
		var night: int = _power_effects(state, "far_guard").reduce(func(total, power): return total + power.amount, 0)
		if night > 0:
			visible["far_guard"] = night
		var omen_ward := 0
		for power in _power_effects(state, "omen_ward"):
			omen_ward += maxi(0, power.amount + state.player.status.dexterity)
		if omen_ward > 0:
			visible["omen_ward"] = omen_ward
		var dawn_guard := 0
		for power in _ready_turn_powers(state, "omen_guard", 1):
			dawn_guard += maxi(0, power.amount + state.player.status.dexterity)
		if dawn_guard > 0:
			visible["dawn_guard"] = dawn_guard
		var blasts := _power_effects(state, "unseal_blast")
		if not blasts.is_empty():
			visible["unseal_blast"] = blasts.map(func(power): return power.amount)
		var echoes := _power_effects(state, "dawn_echo").size()
		if echoes > 0:
			visible["dawn_echo"] = echoes
	if state.has("potionsRemaining"):
		visible["potionsRemaining"] = state.potionsRemaining
	if state.has("turnFourEnemyStrength"):
		visible["turnFourEnemyStrength"] = state.turnFourEnemyStrength
	if state.has("bossFourthCardBlock"):
		visible["bossFourthCardBlock"] = state.bossFourthCardBlock
		visible["cardsPlayedThisTurn"] = state.cardsPlayedThisTurn
	if state.has("turnPlays"):
		visible["turn_plays"] = state.turnPlays
	return visible

# --- The Bellkeeper's Bell (version 134) ---------------------------------------------------------
# Every card that reaches the exhaust pile adds a Peal: an Attack adds brass, a Skill silver and a
# Power gold. Statuses and curses add nothing. At three Peals the Bell rings with the oldest three.
const BELL_TONES := ["brass", "silver", "gold"]
const BELL_RING_SIZE := 3
const BELL_BRASS_DAMAGE := 6
const BELL_SILVER_BLOCK := 6
const BELL_GOLD_DRAW := 1
const BELL_MODS := ["brass", "echo", "sanctuary", "silent", "vesper", "crescendo", "hymn", "consecrate", "double"]
const BELL_OPS := ["peal", "missing", "ring", "tune", "mod", "if_tone", "if_tones", "attack_peals", "block_peals",
	"draw_tones", "exhaust_top", "exhaust_hand"]

static func new_bell() -> Dictionary:
	var bell := {"peals": [], "rings": 0, "chords": 0, "ringing": false}
	for mod in BELL_MODS:
		bell[mod] = 0
	return bell

static func peal_tone(card_type: String) -> String:
	match card_type:
		"attack":
			return "brass"
		"skill":
			return "silver"
		"power":
			return "gold"
	return ""

# The tone the Bell lacks, in the order gold, brass, silver. Gold comes first because only
# Powers make it naturally, and silver last because most Composer cards are Skills that exhaust.
static func missing_tone(peals: Array) -> String:
	for tone in ["gold", "brass", "silver"]:
		if not peals.has(tone):
			return tone
	return "gold"

func _valid_bell_effect(effect: Dictionary, status_names: Array, allow_conditional: bool) -> bool:
	var op: Variant = effect.get("op")
	if not op in BELL_OPS or str(effect.get("text", "")).is_empty() or effect.amount > 30:
		return false
	match op:
		"peal":
			return effect.get("tones") is Array and effect.tones.size() == effect.amount and effect.amount > 0 \
				and effect.tones.all(func(tone): return tone in BELL_TONES)
		"missing", "tune", "draw_tones", "exhaust_top":
			return effect.amount > 0 and effect.amount <= 3
		"ring":
			return effect.amount > 0 and effect.amount <= BELL_RING_SIZE
		"mod":
			return effect.get("mod") in BELL_MODS and effect.amount > 0
		"if_tone", "if_tones":
			if not allow_conditional or not effect.get("effects") is Array or effect.effects.is_empty():
				return false
			if op == "if_tone" and not effect.get("tone") in BELL_TONES:
				return false
			if op == "if_tones" and (effect.amount < 1 or effect.amount > 3):
				return false
			return effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
		"attack_peals", "block_peals":
			return _natural(effect.get("bonus"))
		"exhaust_hand":
			return true
	return false

func _bell_effect(state: Dictionary, effect: Dictionary, enemy_index: int) -> void:
	var player: Dictionary = state.player
	var amount: int = effect.amount
	if not state.has("bell") and not effect.op in ["attack_peals", "block_peals", "exhaust_top", "exhaust_hand"]:
		# Only the Bellkeeper has a Bell. Elsewhere Peals, rings and Bell checks do nothing.
		return
	match effect.op:
		"peal":
			_toll_bell(state)
			for tone in effect.tones:
				_add_peal(state, str(tone), "card")
			_ring_while_full(state)
		"missing":
			_toll_bell(state)
			for _step in range(amount):
				_add_peal(state, missing_tone(state.bell.peals), "card")
			_ring_while_full(state)
		"ring":
			_toll_bell(state)
			if state.bell.peals.size() >= amount:
				_ring_bell(state, true)
		"tune":
			_toll_bell(state)
			_tune_bell(state)
		"mod":
			state.bell[effect.mod] = int(state.bell[effect.mod]) + amount
			_log(state, "bell_mod", {"actor": player.name, "mod": effect.mod, "amount": state.bell[effect.mod]})
		"if_tone":
			_toll_bell(state)
			if state.bell.peals.has(effect.tone):
				for bonus in effect.effects:
					_card_effect(state, bonus, enemy_index)
		"if_tones":
			_toll_bell(state)
			if bell_tones(state).size() >= amount:
				for bonus in effect.effects:
					_card_effect(state, bonus, enemy_index)
		"attack_peals":
			_toll_bell(state)
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * state.get("bell", {"peals": []}).peals.size())
		"block_peals":
			_toll_bell(state)
			_gain_block(state, player, maxi(0, amount + int(effect.bonus) * state.get("bell", {"peals": []}).peals.size() \
				+ int(player.status.dexterity)))
		"draw_tones":
			_toll_bell(state)
			_draw(state, amount * bell_tones(state).size())
		"exhaust_top":
			for _step in range(amount):
				if state.piles.draw.is_empty():
					break
				_exhaust_from(state, "draw", state.piles.draw.size() - 1)
				_feed_kiln(state)
		"exhaust_hand":
			var struck := 0
			while not state.piles.hand.is_empty():
				if _card_of(state.piles.hand[-1]).type == "attack":
					struck += 1
				_exhaust_from(state, "hand", state.piles.hand.size() - 1)
				_feed_kiln(state)
			for _hit in range(struck):
				_hit_all(state, amount)

static func bell_tones(state: Dictionary) -> Array:
	var tones := []
	if state.has("bell"):
		for tone in state.bell.peals:
			if not tones.has(tone):
				tones.append(tone)
	return tones

func _add_peal(state: Dictionary, tone: String, source: String) -> void:
	state.bell.peals.append(tone)
	_log(state, "bell_peal", {"actor": state.player.name, "tone": tone, "source": source, "peals": state.bell.peals.duplicate()})

# Counts every card in the exhaust pile that has not pealed yet, then rings while the Bell is full.
func _toll_bell(state: Dictionary) -> void:
	if not state.has("bell") or state.bell.ringing:
		return
	for instance in state.piles.exhaust:
		if instance.get("pealed", false):
			continue
		instance["pealed"] = true
		var tone := peal_tone(_card_of(instance).type)
		if not tone.is_empty():
			_add_peal(state, tone, _card_of(instance).name)
	_ring_while_full(state)

func _ring_while_full(state: Dictionary) -> void:
	while state.bell.peals.size() >= BELL_RING_SIZE and state.result == null and state.player.hp > 0 \
			and state.enemies.any(func(enemy): return enemy.hp > 0):
		_ring_bell(state)

# The Bell's payout for these Peals, before anything is applied. The policy reads it too.
static func bell_payout(bell: Dictionary, tones: Array) -> Dictionary:
	var counts := {"brass": 0, "silver": 0, "gold": 0}
	for tone in tones:
		counts[tone] += 1
	var chord: bool = tones.size() == BELL_RING_SIZE and counts.brass == 1 and counts.silver == 1 and counts.gold == 1
	var scale := 1.0
	if chord:
		scale = 2.0 * pow(1.5, int(bell.chords) * int(bell.crescendo))
	return {
		"chord": chord,
		"damage": roundi(counts.brass * (BELL_BRASS_DAMAGE + int(bell.brass)) * scale),
		"echo": roundi(counts.silver * int(bell.echo) * scale),
		"block": roundi(counts.silver * BELL_SILVER_BLOCK * scale),
		"draw": roundi(counts.gold * BELL_GOLD_DRAW * scale),
		"heal": counts.silver * int(bell.vesper),
		"energy": int(bell.hymn) if chord else 0,
	}

func _ring_bell(state: Dictionary, early := false) -> void:
	var bell: Dictionary = state.bell
	var tones: Array = bell.peals.slice(0, BELL_RING_SIZE)
	bell.peals = bell.peals.slice(tones.size())
	var repeats := 2 if int(bell.double) > 0 else 1
	if repeats > 1:
		bell.double -= 1
	bell.ringing = true
	var paid_tones := _chord_clapper(state, tones)
	for _ring in range(repeats):
		if state.result != null or state.player.hp <= 0:
			break
		var pay := bell_payout(bell, paid_tones)
		bell.rings += 1
		_log(state, "bell_ring", {"actor": state.player.name, "tones": tones, "chord": pay.chord, "early": early,
			"damage": pay.damage + pay.echo, "block": pay.block, "draw": pay.draw})
		if pay.chord:
			bell.chords += 1
		if pay.damage + pay.echo > 0:
			_hit_all(state, pay.damage + pay.echo)
		if pay.block > 0:
			_gain_block(state, state.player, pay.block)
			if int(bell.sanctuary) > 0:
				state["setBlock"] = int(state.get("setBlock", 0)) + pay.block
			if int(bell.consecrate) > 0:
				_hit_all(state, pay.block * int(bell.consecrate) / 2)
		if pay.heal > 0:
			var restored := mini(pay.heal, int(state.player.maxHp) - int(state.player.hp))
			if restored > 0:
				state.player.hp += restored
				_log(state, "heal", {"actor": state.player.name, "amount": restored})
		if pay.energy > 0:
			state.energy += pay.energy
		if pay.draw > 0:
			_draw(state, pay.draw)
	bell.echo = 0
	bell.ringing = false
	_settle(state)

# Chord Clapper (version 138): the Bell's first ring each fight pays as a chord, whatever Peals it holds, and
# counts as a chord for Hymn and Crescendo. A ring doubled by Grand Carillon is one ring, so both halves pay so.
func _chord_clapper(state: Dictionary, tones: Array) -> Array:
	var clapper := _rule_relic(state, "chord_clapper")
	if clapper.is_empty() or state.relicUsed[clapper]:
		return tones
	state.relicUsed[clapper] = true
	if bell_payout(state.bell, tones).chord:
		return tones
	_log(state, "relic", {"id": clapper})
	return BELL_TONES.duplicate()

# Belfry Rope (version 138): each fight opens with a silver Peal already in the Bell.
func _belfry_rope(state: Dictionary) -> void:
	var rope := _rule_relic(state, "belfry_rope")
	if rope.is_empty():
		return
	_log(state, "relic", {"id": rope})
	_add_peal(state, "silver", relic_definitions[rope].name)

# Turns the newest repeated Peal into a tone the Bell lacks.
func _tune_bell(state: Dictionary) -> void:
	var peals: Array = state.bell.peals
	for index in range(peals.size() - 1, -1, -1):
		if peals.count(peals[index]) > 1:
			var tone := missing_tone(peals)
			_log(state, "bell_tune", {"actor": state.player.name, "from": peals[index], "to": tone})
			peals[index] = tone
			return

func _bell_turn_start(state: Dictionary) -> void:
	if int(state.bell.silent) > 0 and state.bell.peals.has("silver"):
		_gain_block(state, state.player, int(state.bell.silent))

# --- The Glasswright's Crucible (version 135) ----------------------------------------------------
# Once per fight the Glasswright may pay 1 Energy to Fuse two Attacks or Skills in hand into one card.
# It costs the sum, does both, and lasts the fight. The Fuse tints the furnace: two Attacks red (Attack
# effects deal 2 more), two Skills blue (Block effects give 2 more), a mixed pair gold (draw 1 more each
# turn). Heat comes only from cards that say so. At 10 it vents: 8 damage to every enemy, 3 to you.
const CRUCIBLE_HEAT_LIMIT := 10
const CRUCIBLE_VENT_DAMAGE := 8
const CRUCIBLE_VENT_SELF := 3
const CRUCIBLE_GLOW_BLOCK := 6
const FUSE_COST := 1
const CRUCIBLE_TEMPER_STRENGTH := 2
const FUSE_PIECE_LIMIT := 8
const TINTS := ["red", "blue", "gold"]
const TINT_DAMAGE := 2
const TINT_BLOCK := 2
const TINT_DRAW := 1
const ANNEALING_TONGS_DISCOUNT := 1
const PRISM_FLUE_DAMAGE := 3
const CRUCIBLE_MODS := ["tempered", "deep", "oculus", "magnum", "annealed", "heart", "glow", "coals"]
const CRUCIBLE_OPS := ["heat", "attack", "block", "if_fused", "if_tint", "cool", "fuse_free", "fuse_more", "mod",
	"attack_fuses", "attack_tints", "area_seen", "turn_tint", "block_heat", "attack_heat", "fuse_hand"]
const CRUCIBLE_TARGET_OPS := ["attack", "attack_fuses", "attack_tints", "attack_heat"]
const CRUCIBLE_BONUS_OPS := ["if_fused", "if_tint", "cool"]

static func new_crucible() -> Dictionary:
	var crucible := {"fuses": 1, "fused": 0, "free": 0, "tint": "", "seen": [], "vents": 0, "returned": false}
	for mod in CRUCIBLE_MODS:
		crucible[mod] = 0
	return crucible

# The furnace keeps every tint it takes until the fight ends; "tint" is only the latest one.
static func crucible_has_tint(crucible: Dictionary, tint: String) -> bool:
	return int(crucible.get("oculus", 0)) > 0 or crucible.get("seen", []).has(tint)

# How many tints the furnace holds (Oculus holds all three).
static func crucible_tints(crucible: Dictionary) -> int:
	return 3 if int(crucible.get("oculus", 0)) > 0 else crucible.get("seen", []).size()

# The furnace's bonus to an ordinary card effect of this kind.
static func crucible_tint_bonus(crucible: Dictionary, kind: String) -> int:
	var scale := 1 + int(crucible.get("deep", 0))
	if kind in ["attack", "area"] and crucible_has_tint(crucible, "red"):
		return TINT_DAMAGE * scale
	if kind == "block" and crucible_has_tint(crucible, "blue"):
		return TINT_BLOCK * scale
	return 0

static func crucible_draw_bonus(crucible: Dictionary) -> int:
	return TINT_DRAW * (1 + int(crucible.get("deep", 0))) if crucible_has_tint(crucible, "gold") else 0

static func fuse_cost(crucible: Dictionary) -> int:
	return 0 if int(crucible.get("free", 0)) > 0 else FUSE_COST

static func can_fuse(card: Dictionary) -> bool:
	return card.get("type") in ["attack", "skill"] and not card.get("unplayable", false) and not card.get("unfusable", false)

# The tint a Fuse of these pieces gives: every piece an Attack is red, every piece a Skill blue, else gold.
static func fuse_tint(kinds: Array) -> String:
	if kinds.all(func(kind): return kind == "attack"):
		return "red"
	if kinds.all(func(kind): return kind == "skill"):
		return "blue"
	return "gold"

func crucible_view(state: Dictionary) -> Dictionary:
	var shown: Dictionary = state.crucible.duplicate(true)
	shown["fuse_cost"] = fuse_cost(state.crucible)
	shown["tints"] = crucible_tints(state.crucible)
	return shown

func _valid_crucible_effect(effect: Dictionary, status_names: Array, allow_conditional: bool) -> bool:
	var op: Variant = effect.get("op")
	if not op in CRUCIBLE_OPS or str(effect.get("text", "")).is_empty() or effect.amount > 40:
		return false
	if effect.has("fused") and (not _natural(effect.fused) or str(effect.get("fused_text", "")).is_empty()):
		return false
	if effect.has("tint") and not effect.tint in TINTS:
		return false
	match op:
		"attack", "block":
			return not effect.has("tint") or _natural(effect.get("bonus"))
		"if_fused", "if_tint", "cool":
			if not allow_conditional or not effect.get("effects") is Array or effect.effects.is_empty():
				return false
			if op == "if_tint" and not effect.has("tint"):
				return false
			return effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
		"mod":
			return effect.get("mod") in CRUCIBLE_MODS and effect.amount > 0
		"attack_fuses", "attack_tints", "area_seen", "attack_heat":
			return _natural(effect.get("bonus"))
		"heat", "fuse_free", "fuse_more", "turn_tint", "fuse_hand":
			return effect.amount > 0
		"block_heat":
			return not effect.has("bonus") or _natural(effect.bonus)
	return false

func _crucible_needs_target(effect: Dictionary, previous_type: String) -> bool:
	if effect.op in CRUCIBLE_TARGET_OPS:
		return true
	return effect.op in CRUCIBLE_BONUS_OPS and _needs_target(effect.effects, previous_type)

# A fused card: its pieces' names, the sum of their costs, and all their effects in order. A piece's
# "Fused" wording takes over here, so a fused Glass Hammer hits for its fused damage.
func _crucible_fused_card(instance: Dictionary) -> Dictionary:
	var names := []
	var cost := 0
	var effects := []
	var exhaust := false
	var spends_all := false
	for piece in instance.fused:
		var upgraded: bool = (bool(piece.get("upgraded", false)) or bool(instance.get("upgraded", false))) \
			and definitions[piece.card].has("upgrade")
		var part := _card_of({"card": piece.card, "upgraded": upgraded, "uid": -1})
		names.append(part.name)
		cost += int(part.cost)
		exhaust = exhaust or part.get("exhaust", false)
		spends_all = spends_all or part.get("x", false)
		for effect in part.effects:
			effects.append_array(_fused_effects(effect))
	var tint := str(instance.get("tint", "gold"))
	var card := {"name": " + ".join(names), "type": "skill" if tint == "blue" else "attack", "rarity": "special",
		"cost": maxi(0, cost - int(instance.get("discount", 0))), "effects": effects, "fused": true, "tint": tint,
		"crucible": true, "character": Characters.GLASSWRIGHT, "introduced_in": Characters.GLASS_CRUCIBLE_VERSION}
	if exhaust:
		card["exhaust"] = true
	if spends_all:
		card["x"] = true
	return card

static func _fused_effects(effect: Dictionary) -> Array:
	if effect.kind != "crucible":
		return [effect.duplicate(true)]
	if effect.op == "if_fused":
		return effect.effects.duplicate(true)
	var copy: Dictionary = effect.duplicate(true)
	if copy.has("fused"):
		copy.amount = copy.fused
		copy.text = copy.fused_text
		copy.erase("fused")
		copy.erase("fused_text")
	return [copy]

func _fuse_pieces(instance: Dictionary) -> Array:
	if not instance.has("fused"):
		return [{"card": instance.card, "upgraded": bool(instance.get("upgraded", false))}]
	return instance.fused.map(func(piece): return {"card": piece.card,
		"upgraded": (bool(piece.get("upgraded", false)) or bool(instance.get("upgraded", false))) and definitions[piece.card].has("upgrade")})

func _piece_kind(instance: Dictionary) -> String:
	if instance.has("fused"):
		return {"red": "attack", "blue": "skill"}.get(instance.get("tint", "gold"), "mixed")
	return str(_card_of(instance).type)

func _hand_index(state: Dictionary, uid: Variant) -> int:
	for index in range(state.piles.hand.size()):
		if state.piles.hand[index].uid == uid:
			return index
	return -1

func _fuse_rejection(state: Dictionary, command: Dictionary) -> Variant:
	if not state.has("crucible"):
		return "Only the Glasswright has a Crucible."
	var uids: Variant = command.get("uids")
	if not uids is Array or uids.size() != 2 or not _natural(uids[0]) or not _natural(uids[1]) or uids[0] == uids[1]:
		return "Choose two different cards to Fuse."
	if int(state.crucible.fuses) <= 0:
		return "No Fuse left this fight."
	if state.energy < fuse_cost(state.crucible):
		return "Insufficient energy."
	var pieces := 0
	for uid in uids:
		var index := _hand_index(state, uid)
		if index < 0:
			return "Card is no longer in hand."
		if not can_fuse(_card_of(state.piles.hand[index])):
			return "Only Attacks and Skills can be fused."
		pieces += _fuse_pieces(state.piles.hand[index]).size()
	if pieces > FUSE_PIECE_LIMIT:
		return "That is too many cards for one piece."
	return null

func _fuse(state: Dictionary, uids: Array) -> void:
	var crucible: Dictionary = state.crucible
	state.energy -= fuse_cost(crucible)
	if int(crucible.free) > 0:
		crucible.free -= 1
	crucible.fuses -= 1
	var hand: Array = state.piles.hand
	var first_index := _hand_index(state, uids[0])
	var first: Dictionary = hand[first_index]
	var second: Dictionary = hand[_hand_index(state, uids[1])]
	hand[first_index] = _make_fused(state, [first, second], 0)
	hand.erase(second)
	_settle(state)

# Melds these instances into one new fused card and tints the furnace.
func _make_fused(state: Dictionary, instances: Array, discount: int) -> Dictionary:
	var pieces := []
	var kinds := []
	for instance in instances:
		pieces.append_array(_fuse_pieces(instance))
		kinds.append(_piece_kind(instance))
	var item := _add_card(state, pieces[0].card)
	item["fused"] = pieces
	item["tint"] = fuse_tint(kinds)
	# Annealing Tongs: the first fused card each fight costs 1 less, and keeps it if fused again.
	var tongs := _rule_relic(state, "annealing_tongs")
	if instances.any(func(instance): return instance.get("tongs", false)):
		item["tongs"] = true
		discount += ANNEALING_TONGS_DISCOUNT
	elif not tongs.is_empty() and not state.relicUsed.get(tongs, true):
		state.relicUsed[tongs] = true
		item["tongs"] = true
		discount += ANNEALING_TONGS_DISCOUNT
		_log(state, "relic", {"id": tongs})
	item["discount"] = discount
	state.crucible.fused += 1
	var made := _card_of(item)
	_log(state, "fuse", {"actor": state.player.name, "name": made.name, "cost": made.cost, "tint": item.tint,
		"uids": instances.map(func(instance): return instance.uid), "uid": item.uid})
	_set_tint(state, item.tint)
	# Tempered Hand: each Fuse gives Strength.
	if int(state.crucible.tempered) > 0:
		_give_status(state, state.player, "strength", CRUCIBLE_TEMPER_STRENGTH * int(state.crucible.tempered))
	return item

func _set_tint(state: Dictionary, tint: String) -> void:
	state.crucible.tint = tint
	if not state.crucible.seen.has(tint):
		state.crucible.seen.append(tint)
	_log(state, "tint", {"actor": state.player.name, "tint": tint})

func _crucible_gain_heat(state: Dictionary, amount: int, power_name := "") -> void:
	var player: Dictionary = state.player
	var gained := clampi(CRUCIBLE_HEAT_LIMIT - int(player.heat), 0, amount)
	if gained > 0:
		player.heat += gained
		var event := {"actor": player.name, "amount": gained}
		if not power_name.is_empty():
			event["source"] = power_name
		_log(state, "heat" if power_name.is_empty() else "opening_heat", event)
	var core := _rule_relic(state, "overheat_core")
	var scalded := _heaviest_enemy(state) if amount > gained and not core.is_empty() and player.hp > 0 else -1
	if scalded >= 0:
		# Overheated Core: Heat past the limit scalds the enemy with the most HP.
		_log(state, "relic", {"id": core})
		_damage(state, state.enemies[scalded], OVERHEAT_DAMAGE * (amount - gained), scalded, false, player.name)
	if int(player.heat) >= CRUCIBLE_HEAT_LIMIT:
		_crucible_vent(state)

# At 10 Heat the Crucible vents into every enemy and scalds the Glasswright.
func _crucible_vent(state: Dictionary) -> void:
	var crucible: Dictionary = state.crucible
	var player: Dictionary = state.player
	var vented: int = player.heat
	player.heat = mini(int(crucible.heart), CRUCIBLE_HEAT_LIMIT - 1)
	crucible.vents += 1
	var annealed: bool = int(crucible.annealed) > 0
	var damage: int = CRUCIBLE_VENT_DAMAGE * (2 if annealed else 1)
	# Prism Flue: each tint the furnace holds adds to the vent.
	var flue := _rule_relic(state, "prism_flue")
	if not flue.is_empty() and crucible_tints(crucible) > 0:
		_log(state, "relic", {"id": flue})
		damage += PRISM_FLUE_DAMAGE * crucible_tints(crucible)
	_log(state, "vent", {"actor": player.name, "amount": vented, "bonus": damage, "crucible": true})
	_hit_all(state, damage)
	if not annealed and player.hp > 0:
		_damage(state, player, CRUCIBLE_VENT_SELF, -1)
	for _glow in range(int(crucible.glow)):
		if player.hp <= 0:
			break
		_gain_block(state, player, CRUCIBLE_GLOW_BLOCK)
		_draw(state, 1)

func _spend_heat(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	state.player.heat -= amount
	_log(state, "crucible_spend", {"actor": state.player.name, "amount": amount})

func _crucible_turn_start(state: Dictionary) -> void:
	var crucible: Dictionary = state.crucible
	crucible.returned = false
	if state.get("muffled", false):
		return
	if int(crucible.coals) > 0:
		_gain_heat(state, int(crucible.coals), "Ember Bed")
	var extra := crucible_draw_bonus(crucible)
	if extra > 0 and state.player.hp > 0:
		_log(state, "tint_draw", {"actor": state.player.name, "amount": extra})
		_draw(state, extra)

# Magnum Opus: the first fused card played each turn comes back to hand.
func _crucible_after_play(state: Dictionary, instance: Dictionary, destination: String) -> void:
	var crucible: Dictionary = state.crucible
	if int(crucible.magnum) <= 0 or crucible.returned or destination != "discard" or state.piles.hand.size() >= HAND_LIMIT:
		return
	var index: int = state.piles.discard.find(instance)
	if index < 0:
		return
	crucible.returned = true
	state.piles.hand.append(state.piles.discard.pop_at(index))
	_log(state, "fuse_return", {"actor": state.player.name, "name": _card_of(instance).name})

func _crucible_effect(state: Dictionary, effect: Dictionary, enemy_index: int) -> void:
	var player: Dictionary = state.player
	var crucible: Dictionary = state.get("crucible", new_crucible())
	var amount: int = effect.amount
	var red := crucible_tint_bonus(crucible, "attack")
	var blue := crucible_tint_bonus(crucible, "block")
	var heat: int = int(player.get("heat", 0))
	match effect.op:
		"heat":
			_gain_heat(state, amount)
		"attack":
			var bonus: int = int(effect.get("bonus", 0)) if effect.has("tint") and crucible_has_tint(crucible, effect.tint) else 0
			_strike(state, player, [enemy_index], amount + bonus + red, effect.get("hits", 1))
		"block":
			var bonus: int = int(effect.get("bonus", 0)) if effect.has("tint") and crucible_has_tint(crucible, effect.tint) else 0
			_gain_block(state, player, maxi(0, amount + bonus + blue + int(player.status.dexterity)))
		"if_tint":
			if crucible_has_tint(crucible, effect.tint):
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"cool":
			if heat >= amount:
				_spend_heat(state, amount)
				_apply_card_bonuses(state, effect.effects, enemy_index)
		"fuse_free":
			crucible.free += amount
		"fuse_more":
			crucible.fuses += amount
		"mod":
			crucible[effect.mod] = int(crucible[effect.mod]) + amount
			_log(state, "crucible_mod", {"actor": player.name, "mod": effect.mod, "amount": crucible[effect.mod]})
			if effect.mod == "oculus":
				for tint in TINTS:
					if not crucible.seen.has(tint):
						crucible.seen.append(tint)
		"attack_fuses":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * int(crucible.fused) + red)
		"attack_tints":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * crucible_tints(crucible) + red)
		"area_seen":
			_strike(state, player, range(state.enemies.size()), amount + int(effect.bonus) * crucible_tints(crucible) + red)
		"turn_tint":
			if state.has("crucible"):
				for _step in range(amount):
					var missing := TINTS.filter(func(tint): return not crucible.seen.has(tint))
					if not missing.is_empty():
						_set_tint(state, missing[0])
		"block_heat":
			_gain_block(state, player, maxi(0, amount + int(effect.get("bonus", 1)) * heat + blue + int(player.status.dexterity)))
			_spend_heat(state, heat)
		"attack_heat":
			_strike(state, player, [enemy_index], amount + int(effect.bonus) * heat + red)
			_spend_heat(state, heat)
		"fuse_hand":
			if state.has("crucible"):
				var melted: Array = state.piles.hand.filter(func(instance): return can_fuse(_card_of(instance)))
				var pieces := 0
				for instance in melted:
					pieces += _fuse_pieces(instance).size()
				if melted.size() >= 2 and pieces <= FUSE_PIECE_LIMIT * 2:
					for instance in melted:
						state.piles.hand.erase(instance)
					state.piles.hand.append(_make_fused(state, melted, amount))
# --- The Starreader's Orrery (version 136) -------------------------------------------------------
# The Orrery shows the top three cards of the draw pile, top first. The top one can be played
# straight from the draw pile for its cost plus 1 Energy. Once per turn, 1 Energy puts the three in
# any order. When all three share a cost, the Starreader may Eclipse once per fight: all three play
# at once for free. Each fight shows three Constellations; playing one's card types in order within
# a turn finishes it, and its boon lasts the rest of the fight.
const ORRERY_SIZE := 3
const ORRERY_REACH_EXTRA := 1
const ORRERY_REORDER_COST := 1
const ORRERY_ECLIPSES := 1
const ORRERY_STARS_SHOWN := 3
const ORRERY_COMMANDS := ["orrery", "reorder", "eclipse"]
const ORRERY_MODS := ["umbra", "astrolabe", "atlas", "total", "black_sun", "far_sight", "zodiac"]
const ORRERY_OPS := ["attack", "block", "area", "attack_per", "if", "steady", "return_top", "wild", "align", "sink",
	"take", "free_reorder", "free_reach", "eclipse_more", "seek", "finish", "mod"]
const ORRERY_CONDITIONS := ["shown_cost", "matched", "eclipsed", "from_orrery", "starred"]
const ORRERY_STARS := [
	{"name": "The Archer", "pattern": ["attack", "attack", "skill"], "boon": "strength", "amount": 2, "text": "+2 Strength"},
	{"name": "The Tortoise", "pattern": ["skill", "skill", "attack"], "boon": "dexterity", "amount": 2, "text": "+2 Dexterity"},
	{"name": "The Lantern", "pattern": ["skill", "attack", "skill"], "boon": "dawn_block", "amount": 6, "text": "Turn start: gain 6 Block"},
	{"name": "The Hound", "pattern": ["attack", "skill", "attack"], "boon": "dawn_area", "amount": 5, "text": "Turn start: deal 5 to all enemies"},
	{"name": "The Loom", "pattern": ["attack", "skill", "skill"], "boon": "dawn_draw", "amount": 1, "text": "Turn start: draw 1 more card"},
	{"name": "The Crown", "pattern": ["skill", "attack", "attack"], "boon": "crown", "amount": 1, "text": "First Orrery card each turn costs no extra"},
]

# The fight's three Constellations come from the seed through their own stream, so the draw order is untouched.
func new_orrery(seed: int) -> Dictionary:
	var order := range(ORRERY_STARS.size())
	_shuffle(order, {"shuffle": (seed ^ 0x2545f491) & UINT32_MASK})
	var stars := []
	for index in order.slice(0, ORRERY_STARS_SHOWN):
		var star: Dictionary = ORRERY_STARS[index].duplicate(true)
		star["progress"] = 0
		star["done"] = false
		stars.append(star)
	var orrery := {"eclipses": ORRERY_ECLIPSES, "eclipsed": 0, "reordered": false, "free_reorders": 0, "reached": 0,
		"free_reach_turn": 0, "aligned_turn": 0, "from": false, "stars": stars, "finished": 0}
	for mod in ORRERY_MODS:
		orrery[mod] = 0
	return orrery

static func orrery_has_op(card: Dictionary, op: String) -> bool:
	return card.get("effects", []).any(func(effect): return effect.get("kind") == "orrery" and effect.get("op") == op)

# The face-up cards, top first.
static func orrery_shown(state: Dictionary) -> Array:
	var draw: Array = state.piles.draw
	var shown := []
	for index in range(mini(ORRERY_SIZE, draw.size())):
		shown.append(draw[draw.size() - 1 - index])
	return shown

func _orrery_playable(instance: Dictionary) -> bool:
	var card := _card_of(instance)
	return not card.get("unplayable", false) and card.type in ["attack", "skill", "power"]

# All three face-up cards can be played and share a cost, or Alignment says they do this turn.
func orrery_matched(state: Dictionary) -> bool:
	var shown := orrery_shown(state)
	if shown.size() < ORRERY_SIZE or not shown.all(func(instance): return _orrery_playable(instance)):
		return false
	if int(state.orrery.aligned_turn) == int(state.turn):
		return true
	var cost := int(_card_of(shown[0]).cost)
	return shown.all(func(instance): return int(_card_of(instance).cost) == cost)

# How many face-up cards cost the same as the top one, counting the top one.
func _orrery_match_count(state: Dictionary) -> int:
	var shown := orrery_shown(state)
	if shown.is_empty():
		return 0
	if state.has("orrery") and int(state.orrery.aligned_turn) == int(state.turn):
		return shown.size()
	var cost := int(_card_of(shown[0]).cost)
	return shown.filter(func(instance): return int(_card_of(instance).cost) == cost).size()

func _orrery_star_scale(state: Dictionary) -> int:
	return 2 if int(state.orrery.zodiac) > 0 else 1

func _orrery_boon_total(state: Dictionary, boon: String) -> int:
	var total := 0
	for star in state.orrery.stars:
		if star.done and star.boon == boon:
			total += int(star.amount)
	return total * _orrery_star_scale(state)

# The Energy a face-up card costs beyond its own cost when played from the Orrery.
func orrery_extra(state: Dictionary, instance: Dictionary) -> int:
	if orrery_has_op(_card_of(instance), "steady") or int(state.orrery.free_reach_turn) == int(state.turn):
		return 0
	var free: int = int(state.orrery.astrolabe) + _orrery_boon_total(state, "crown")
	return 0 if int(state.orrery.reached) < free else ORRERY_REACH_EXTRA

func _orrery_reachable(state: Dictionary, instance: Dictionary) -> bool:
	var shown := orrery_shown(state)
	var position := shown.find(instance)
	return position == 0 or (position > 0 and int(state.orrery.far_sight) > 0)

func _orrery_targets(effect: Dictionary, previous_type: String) -> bool:
	if effect.op in ["attack", "attack_per"]:
		return true
	return effect.op == "if" and _needs_target(effect.effects, previous_type)

func _valid_orrery_effect(effect: Dictionary, status_names: Array, allow_conditional: bool) -> bool:
	var op: Variant = effect.get("op")
	if not op in ORRERY_OPS or str(effect.get("text", "")).is_empty() or effect.amount > 30:
		return false
	match op:
		"attack", "block", "area":
			if effect.has("when") and (not effect.when in ORRERY_CONDITIONS or not _natural(effect.get("bonus"))):
				return false
			return effect.amount > 0 and (effect.get("when") != "shown_cost" or _natural(effect.get("cost")))
		"attack_per":
			return effect.amount > 0 and effect.get("per") in ["match", "stars"] \
				and (effect.per != "stars" or _natural(effect.get("bonus")))
		"if":
			return allow_conditional and effect.get("when") in ORRERY_CONDITIONS and effect.get("effects") is Array \
				and not effect.effects.is_empty() and effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
		"mod":
			return effect.get("mod") in ORRERY_MODS and effect.amount > 0
	return effect.amount > 0 and effect.amount <= ORRERY_SIZE

func _orrery_holds(state: Dictionary, effect: Dictionary) -> bool:
	if not state.has("orrery"):
		return false
	match effect.get("when", ""):
		"shown_cost":
			return orrery_shown(state).any(func(instance): return int(_card_of(instance).cost) == int(effect.cost))
		"matched":
			return orrery_matched(state)
		"eclipsed":
			return int(state.orrery.eclipsed) > 0
		"from_orrery":
			return bool(state.orrery.from)
		"starred":
			return int(state.orrery.finished) > 0
	return false

func _orrery_effect(state: Dictionary, effect: Dictionary, enemy_index: int) -> void:
	var amount: int = effect.amount
	match effect.op:
		"attack", "block", "area":
			var total: int = amount + (int(effect.get("bonus", 0)) if _orrery_holds(state, effect) else 0)
			var plain := {"kind": effect.op, "amount": total}
			if effect.has("hits"):
				plain["hits"] = effect.hits
			_card_effect(state, plain, enemy_index)
			return
		"attack_per":
			var total := amount * _orrery_match_count(state) if effect.per == "match" \
				else amount + int(effect.bonus) * int(state.get("orrery", {"finished": 0}).finished)
			_card_effect(state, {"kind": "attack", "amount": total}, enemy_index)
			return
		"if":
			if _orrery_holds(state, effect):
				for bonus in effect.effects:
					_card_effect(state, bonus, enemy_index)
			return
	if not state.has("orrery"):
		# Only the Starreader of version 136 has an Orrery. Elsewhere these steps do nothing.
		return
	var orrery: Dictionary = state.orrery
	var draw: Array = state.piles.draw
	match effect.op:
		"align":
			orrery.aligned_turn = state.turn
			_log(state, "orrery_align", {"actor": state.player.name})
		"sink":
			if draw.size() > 1:
				var sunk: Dictionary = draw.pop_back()
				draw.push_front(sunk)
				_log(state, "orrery_sink", {"actor": state.player.name, "card": _card_of(sunk).name})
		"take":
			for _step in range(amount):
				if draw.is_empty() or state.piles.hand.size() >= HAND_LIMIT:
					break
				var taken: Dictionary = draw.pop_back()
				if effect.get("free", false):
					taken["free"] = true
				state.piles.hand.append(taken)
				_log(state, "orrery_take", {"actor": state.player.name, "card": _card_of(taken).name})
		"free_reorder":
			orrery.free_reorders += amount
		"free_reach":
			orrery.free_reach_turn = state.turn
		"eclipse_more":
			orrery.eclipses += amount
		"seek":
			var star := _orrery_nearest_star(state)
			if not star.is_empty():
				var step: String = star.pattern[star.progress]
				for index in range(draw.size() - 1, -1, -1):
					var card := _card_of(draw[index])
					if card.type == step or orrery_has_op(card, "wild"):
						draw.append(draw.pop_at(index))
						_log(state, "orrery_seek", {"actor": state.player.name, "card": card.name, "star": star.name})
						break
		"finish":
			var star := _orrery_nearest_star(state)
			if not star.is_empty():
				_orrery_finish(state, star)
		"mod":
			var before := int(orrery[effect.mod])
			orrery[effect.mod] = before + amount
			if effect.mod == "total":
				orrery.eclipses += amount
			if effect.mod == "zodiac" and before == 0:
				# Boons already granted once are granted again; turn-start boons read the doubling as they come.
				for star in orrery.stars:
					if star.done and star.boon in ["strength", "dexterity"]:
						_give_status(state, state.player, star.boon, int(star.amount))
			_log(state, "orrery_mod", {"actor": state.player.name, "mod": effect.mod, "amount": orrery[effect.mod]})

# The unfinished Constellation furthest along, the first shown on a tie.
static func _orrery_nearest_star(state: Dictionary) -> Dictionary:
	var nearest := {}
	for star in state.orrery.stars:
		if not star.done and (nearest.is_empty() or int(star.progress) > int(nearest.progress)):
			nearest = star
	return nearest

func _orrery_finish(state: Dictionary, star: Dictionary) -> void:
	star.done = true
	star.progress = star.pattern.size()
	state.orrery.finished += 1
	_log(state, "orrery_star", {"actor": state.player.name, "name": star.name, "text": star.text})
	var lamp := _rule_relic(state, "lodestar_lamp")
	if not lamp.is_empty() and state.player.hp > 0:
		_log(state, "relic", {"id": lamp})
		_gain_block(state, state.player, 6)
	if star.boon in ["strength", "dexterity"]:
		_give_status(state, state.player, star.boon, int(star.amount) * _orrery_star_scale(state))
	if int(state.orrery.atlas) > 0:
		_draw(state, int(state.orrery.atlas))

func _orrery_after_play(state: Dictionary, card: Dictionary, instance: Dictionary, destination: String) -> void:
	if destination == "discard" and orrery_has_op(card, "return_top") and state.piles.discard.has(instance):
		state.piles.discard.erase(instance)
		state.piles.draw.append(instance)
		_log(state, "orrery_return", {"actor": state.player.name, "card": card.name})
	var wild := orrery_has_op(card, "wild")
	for star in state.orrery.stars:
		if star.done or state.player.hp <= 0:
			continue
		if wild or star.pattern[star.progress] == card.type:
			star.progress += 1
			if star.progress >= star.pattern.size():
				_orrery_finish(state, star)

func _orrery_turn_reset(state: Dictionary) -> void:
	var orrery: Dictionary = state.orrery
	orrery.reordered = false
	orrery.free_reorders = 0
	orrery.reached = 0
	for star in orrery.stars:
		if not star.done:
			star.progress = 0

# Turn-start boons come after the turn's draw, so Umbra reads the Orrery the player sees.
func _orrery_dawn(state: Dictionary) -> void:
	var extra_draw := _orrery_boon_total(state, "dawn_draw")
	if extra_draw > 0:
		_draw(state, extra_draw)
	var block := _orrery_boon_total(state, "dawn_block")
	if int(state.orrery.umbra) > 0 and orrery_matched(state):
		block += int(state.orrery.umbra)
	if block > 0:
		_gain_block(state, state.player, block)
	var area := _orrery_boon_total(state, "dawn_area")
	if area > 0:
		_hit_all(state, area)
		_settle(state)

func _orrery_rejection(state: Dictionary, command: Dictionary) -> Variant:
	if not state.has("orrery"):
		return "There is no Orrery."
	var shown := orrery_shown(state)
	match command.get("type"):
		"orrery":
			var instance: Dictionary = {}
			for item in shown:
				if item.uid == command.get("uid"):
					instance = item
			if instance.is_empty() or not _orrery_reachable(state, instance):
				return "Only the top Orrery card can be played."
			if not _orrery_playable(instance):
				return "Unplayable."
			if state.energy < int(_card_of(instance).cost) + orrery_extra(state, instance):
				return "Insufficient energy."
			if _card_of(instance).get("x", false) and x_times(_card_of(instance), state.energy - orrery_extra(state, instance)) <= 0:
				return "Needs at least 1 Energy."
			if _needs_target(_card_of(instance).effects, state.get("lastCardType", "")) and not _is_living_target(state, command.get("target")):
				return "Select a living enemy."
		"reorder":
			var order: Variant = command.get("order")
			var uids: Array = shown.map(func(item): return item.uid)
			if shown.size() < 2 or not order is Array or order.size() != uids.size() \
					or not uids.all(func(uid): return order.count(uid) == 1):
				return "Reorder needs every Orrery card once."
			if int(state.orrery.free_reorders) == 0:
				if state.orrery.reordered:
					return "The Orrery was already reordered this turn."
				if state.energy < ORRERY_REORDER_COST:
					return "Insufficient energy."
		"eclipse":
			if int(state.orrery.eclipses) <= 0:
				return "No Eclipse left this fight."
			if not orrery_matched(state):
				return "The Orrery's cards must share a cost."
			if shown.any(func(item): return _needs_target(_card_of(item).effects, "")) and not _is_living_target(state, command.get("target")):
				return "Select a living enemy."
	return null

static func orrery_accepted(command: Dictionary) -> Dictionary:
	match command.type:
		"reorder":
			return {"type": "reorder", "order": command.order.duplicate()}
		"orrery":
			return {"type": "orrery", "uid": command.uid, "target": command.get("target") if command.get("target") is int else null}
	return {"type": "eclipse", "target": command.get("target") if command.get("target") is int else null}

func _orrery_command(state: Dictionary, command: Dictionary) -> void:
	var orrery: Dictionary = state.orrery
	var draw: Array = state.piles.draw
	match command.type:
		"reorder":
			var shown := orrery_shown(state)
			for index in range(shown.size()):
				for item in shown:
					if item.uid == command.order[index]:
						draw[draw.size() - 1 - index] = item
			if int(orrery.free_reorders) > 0:
				orrery.free_reorders -= 1
			else:
				orrery.reordered = true
				state.energy -= ORRERY_REORDER_COST
			_log(state, "orrery_reorder", {"actor": state.player.name, "cards": orrery_shown(state).map(func(item): return _card_of(item).name)})
			_star_relic_draw(state, "brass_gimbal", 1)
		"orrery":
			var index := draw.size() - 1
			while draw[index].uid != command.uid:
				index -= 1
			var instance: Dictionary = draw[index]
			var extra := orrery_extra(state, instance)
			if not orrery_has_op(_card_of(instance), "steady") and int(orrery.free_reach_turn) != int(state.turn):
				orrery.reached += 1
			draw.remove_at(index)
			state.energy -= extra
			_log(state, "orrery_play", {"actor": state.player.name, "card": _card_of(instance).name, "extra": extra})
			_orrery_play(state, instance, command.target)
		"eclipse":
			var shown := orrery_shown(state)
			orrery.eclipses -= 1
			orrery.eclipsed += 1
			_log(state, "orrery_eclipse", {"actor": state.player.name, "cards": shown.map(func(item): return _card_of(item).name)})
			for instance in shown:
				if state.result != null or state.player.hp <= 0 or not draw.has(instance):
					continue
				draw.erase(instance)
				if int(orrery.total) > 0 and definitions[instance.card].has("upgrade"):
					instance.upgraded = true
				instance["free"] = true
				var aim: Variant = command.target
				if _needs_target(_card_of(instance).effects, ""):
					if aim == null or not _is_living_target(state, aim):
						aim = _first_living(state)
				else:
					aim = null
				_orrery_play(state, instance, aim)
			if int(orrery.black_sun) > 0 and state.result == null:
				_hit_all(state, int(orrery.black_sun))
				_settle(state)
			_star_relic_draw(state, "smoked_glass", 2)

# Plays a card taken from the Orrery as though it were in hand.
func _orrery_play(state: Dictionary, instance: Dictionary, target: Variant) -> void:
	state.piles.hand.append(instance)
	state.orrery.from = true
	_play(state, {"uid": instance.uid, "target": target})
	state.orrery.from = false
	# Dawn Astrolabe (version 138): the first card played from the Orrery each fight, Eclipse included, refunds 1 Energy.
	var astrolabe := _rule_relic(state, "dawn_astrolabe")
	if not astrolabe.is_empty() and not state.relicUsed[astrolabe] and state.result == null and state.player.hp > 0:
		state.relicUsed[astrolabe] = true
		state.energy += 1
		_log(state, "relic", {"id": astrolabe})
		_log(state, "energy", {"source": astrolabe, "amount": 1})

# Smoked Glass and Brass Gimbal (version 138) draw after an Eclipse or a reorder, every time.
func _star_relic_draw(state: Dictionary, rule: String, amount: int) -> void:
	var id := _rule_relic(state, rule)
	if id.is_empty() or state.result != null or state.player.hp <= 0:
		return
	_log(state, "relic", {"id": id})
	var before: int = state.piles.hand.size()
	_draw(state, amount)
	_log(state, "draw", {"source": id, "amount": state.piles.hand.size() - before})

func orrery_view(state: Dictionary) -> Dictionary:
	var orrery: Dictionary = state.orrery
	var cards := []
	for instance in orrery_shown(state):
		var card := _played_card(state, instance).duplicate(true)
		card.merge(instance.duplicate(true), true)
		card["target"] = _needs_target(card.effects, state.get("lastCardType", ""))
		card["extra"] = orrery_extra(state, instance)
		card["reachable"] = _orrery_reachable(state, instance) and _orrery_playable(instance)
		card["affordable"] = state.energy >= int(card.cost) + int(card.extra) \
			and (not card.get("x", false) or x_times(card, state.energy - int(card.extra)) > 0)
		cards.append(card)
	var seen := orrery.duplicate(true)
	seen.erase("from")
	seen["cards"] = cards
	seen["matched"] = orrery_matched(state)
	seen["eclipse_ready"] = int(orrery.eclipses) > 0 and seen.matched
	seen["reorder_cost"] = 0 if int(orrery.free_reorders) > 0 else (-1 if orrery.reordered or cards.size() < 2 else ORRERY_REORDER_COST)
	return seen
# --- The Mothbinder's Chrysalis (version 137) ----------------------------------------------------
# The Chrysalis holds up to 3 wrapped cards. Once per turn the Mothbinder may pay 1 Energy to wrap an
# Attack or Skill from the hand, and each Silk pays for one more wrap. A wrapped card ages 1 at the
# start of each turn and may be hatched into the hand at any time in the turn: after 1 turn it is
# Quick (costs 1 less), after 2 Heavy (50% more damage and Block), after 3 a Ghost (plays twice,
# then exhausts). A Ghost hatches by itself. Hatched forms last the fight. Nets wrap an enemy's
# attack instead, so it never happens, and it hatches as a Stolen Dream that deals the stolen damage.
const CHRYSALIS_SLOTS := 3
const CHRYSALIS_WRAP_COST := 1
# The Chrysalis begins each fight holding this much Silk.
const CHRYSALIS_START_SILK := 1
const CHRYSALIS_FORMS := ["", "quick", "heavy", "ghost"]
const STOLEN_DREAM := "stolenDream"
const CHRYSALIS_MODS := ["restless", "swarm", "deep_sleep", "ghost_keep", "feast", "long_night", "puppeteer", "silkmother", "eater"]
const CHRYSALIS_OPS := ["silk", "wrap_self", "head_start", "age", "hatch_oldest", "hatch_all", "block_wrapped", "attack_wrapped",
	"attack_hatched", "if_hatched", "if_intent", "if_stolen", "net", "mod", "dream"]
# Kinds whose amount a Heavy card raises by half, rounded up.
const HEAVY_KINDS := ["attack", "area", "block"]
const HEAVY_OPS := ["block_wrapped", "attack_wrapped", "attack_hatched", "dream"]
# Mothbinder relics from version 138: Moth Spindle pays for the first wrap of a fight, Cocoon Pin guards each hatch,
# Broad Loom adds a fourth slot, and Night Bloom pays a full Chrysalis at the start of the turn.
const MOTH_SPINDLE_ENERGY := 1
const COCOON_PIN_GUARD := 3
const BROAD_LOOM_SLOTS := 1
const NIGHT_BLOOM_ENERGY := 1

static func new_chrysalis() -> Dictionary:
	var chrysalis := {"slots": [], "silk": CHRYSALIS_START_SILK, "paid": false, "hatched": 0, "hatched_turn": 0, "stolen_turn": false,
		"head_start": 0, "restless_used": false, "wrapping_self": false}
	for mod in CHRYSALIS_MODS:
		chrysalis[mod] = 0
	return chrysalis

# The form a card hatches into after waiting this many turns.
static func hatch_form(age: int) -> String:
	return CHRYSALIS_FORMS[clampi(age, 1, CHRYSALIS_FORMS.size() - 1)]

static func heavy_amount(amount: int) -> int:
	return (amount * 3 + 1) / 2

static func _heavier(effects: Array) -> Array:
	var raised := []
	for effect in effects:
		var copy: Dictionary = effect.duplicate(true)
		if copy.kind in HEAVY_KINDS or (copy.kind == "chrysalis" and copy.op in HEAVY_OPS):
			copy.amount = heavy_amount(int(copy.amount))
			if copy.has("bonus"):
				copy.bonus = heavy_amount(int(copy.bonus))
		if copy.get("effects") is Array:
			copy.effects = _heavier(copy.effects)
		raised.append(copy)
	return raised

# A card with a hatched form or a stolen dream inside it. The form changes the card for the fight.
func _hatched_card(instance: Dictionary) -> Dictionary:
	var plain := instance.duplicate()
	plain.erase("form")
	plain.erase("dream")
	var card: Dictionary = _card_of(plain).duplicate(true)
	if instance.has("dream"):
		card.effects[0].amount = int(instance.dream)
		card.effects[0].text = "Deal %d damage" % int(instance.dream)
	match instance.get("form", ""):
		"quick":
			card.cost = maxi(0, int(card.cost) - 1)
		"heavy":
			card.effects = _heavier(card.effects)
			if card.has("effects") and instance.has("dream"):
				card.effects[0].text = "Deal %d damage" % int(card.effects[0].amount)
		"ghost":
			card.exhaust = true
	return card

func _valid_chrysalis_effect(effect: Dictionary, status_names: Array, allow_conditional: bool) -> bool:
	var op: Variant = effect.get("op")
	if not op in CHRYSALIS_OPS or str(effect.get("text", "")).is_empty() or effect.amount > 40:
		return false
	match op:
		"silk", "wrap_self", "head_start", "age", "hatch_oldest", "hatch_all", "dream":
			return effect.amount > 0 and effect.amount <= 3 or (op == "dream" and effect.amount > 0)
		"net":
			return effect.amount > 0
		"mod":
			return effect.get("mod") in CHRYSALIS_MODS and effect.amount > 0
		"block_wrapped", "attack_wrapped", "attack_hatched":
			return _natural(effect.get("bonus"))
		"if_hatched", "if_intent", "if_stolen":
			return allow_conditional and effect.get("effects") is Array and not effect.effects.is_empty() \
				and effect.effects.all(func(bonus): return _valid_card_effect(bonus, status_names, false))
	return false

func _chrysalis_needs_target(effect: Dictionary, previous_type: String) -> bool:
	if effect.op in ["attack_wrapped", "attack_hatched", "net", "if_intent", "dream"]:
		return true
	return effect.op in ["if_hatched", "if_stolen"] and _needs_target(effect.effects, previous_type)

func _chrysalis_effect(state: Dictionary, effect: Dictionary, enemy_index: int) -> void:
	var amount: int = effect.amount
	var chrysalis: Dictionary = state.get("chrysalis", new_chrysalis())
	match effect.op:
		"dream":
			# Dream Eater doubles a Stolen Dream; more copies do not stack.
			var doubled: int = amount * (2 if int(chrysalis.eater) > 0 else 1)
			_card_effect(state, {"kind": "attack", "amount": doubled}, enemy_index)
		"block_wrapped":
			_card_effect(state, {"kind": "block", "amount": amount + int(effect.bonus) * chrysalis.slots.size()}, enemy_index)
		"attack_wrapped":
			_card_effect(state, {"kind": "attack", "amount": amount + int(effect.bonus) * chrysalis.slots.size()}, enemy_index)
		"attack_hatched":
			_card_effect(state, {"kind": "attack", "amount": amount + int(effect.bonus) * int(chrysalis.hatched)}, enemy_index)
		"if_hatched", "if_stolen", "if_intent":
			var ready := false
			match effect.op:
				"if_hatched":
					ready = int(chrysalis.hatched_turn) > 0
				"if_stolen":
					ready = chrysalis.stolen_turn
				"if_intent":
					ready = enemy_index >= 0 and _intends_attack(state, enemy_index)
			if ready:
				for bonus in effect.effects:
					_card_effect(state, bonus, enemy_index)
	if not state.has("chrysalis"):
		# Only the Mothbinder has a Chrysalis. Elsewhere wraps, Silk and hatches do nothing.
		return
	match effect.op:
		"silk":
			chrysalis.silk += amount
			_log(state, "chrysalis_silk", {"actor": state.player.name, "amount": amount, "silk": chrysalis.silk})
		"wrap_self":
			chrysalis.wrapping_self = true
		"head_start":
			chrysalis.head_start += amount
		"age":
			for slot in chrysalis.slots:
				slot.age += amount
			if not chrysalis.slots.is_empty():
				_log(state, "chrysalis_age", {"actor": state.player.name, "amount": amount})
		"hatch_oldest":
			if not chrysalis.slots.is_empty():
				_hatch(state, 0, "")
		"hatch_all":
			while not chrysalis.slots.is_empty() and state.result == null:
				_hatch(state, 0, "ghost")
		"net":
			_net(state, enemy_index, amount)
		"mod":
			var stacked: int = int(chrysalis[effect.mod]) + amount
			# Flags do not stack: two copies of these rares are no stronger than one.
			if effect.mod in ["feast", "long_night", "eater"]:
				stacked = 1
			elif effect.mod == "puppeteer":
				stacked = maxi(int(chrysalis.puppeteer), amount)
			chrysalis[effect.mod] = stacked
			_log(state, "chrysalis_mod", {"actor": state.player.name, "mod": effect.mod, "amount": stacked})

func _intends_attack(state: Dictionary, index: int) -> bool:
	var enemy: Dictionary = state.enemies[index]
	return enemy.hp > 0 and not enemy.get("slumber", false) and _enemy_move(state, index).kind in ATTACK_MOVES

# The damage an enemy's attack would deal as its intent shows it, or -1 when it is not attacking.
func net_damage(state: Dictionary, index: int) -> int:
	if index < 0 or index >= state.enemies.size() or not _intends_attack(state, index):
		return -1
	var enemy: Dictionary = state.enemies[index]
	var player: Dictionary = state.player.duplicate(true)
	_tick_duration(player)
	var move := _enemy_move(state, index)
	return _attack_value(int(move.get("amount", 0)), enemy, player) * int(move.get("hits", 1))

# How many cards the Chrysalis holds in this fight: 3, or 4 with Broad Loom.
func chrysalis_size(state: Dictionary) -> int:
	return CHRYSALIS_SLOTS + (BROAD_LOOM_SLOTS if not _rule_relic(state, "broad_loom").is_empty() else 0)

func _net(state: Dictionary, index: int, cap: int) -> bool:
	var chrysalis: Dictionary = state.chrysalis
	var damage := net_damage(state, index)
	if damage < 0 or damage > cap or chrysalis.slots.size() >= chrysalis_size(state):
		return false
	var enemy: Dictionary = state.enemies[index]
	enemy["slumber"] = true
	enemy["slumber_by"] = STOLEN_DREAM
	var dream := _add_card(state, STOLEN_DREAM)
	dream["dream"] = maxi(1, damage)
	_wrap_instance(state, dream)
	_log(state, "chrysalis_net", {"actor": state.player.name, "target": index, "enemy": enemy.name, "amount": damage})
	return true

func _wrap_instance(state: Dictionary, instance: Dictionary) -> void:
	var chrysalis: Dictionary = state.chrysalis
	var age: int = chrysalis.head_start
	chrysalis.head_start = 0
	chrysalis.slots.append({"instance": instance, "age": age})
	_log(state, "chrysalis_wrap", {"actor": state.player.name, "card": _card_of(instance).name, "uid": instance.uid, "age": age})
	# Moth Spindle: the first wrap of the fight, from the hand, a card wrapping itself or a Net, gives back 1 Energy.
	var spindle := _rule_relic(state, "moth_spindle")
	if not spindle.is_empty() and not state.relicUsed.get(spindle, true) and state.player.hp > 0:
		state.relicUsed[spindle] = true
		_log(state, "relic", {"id": spindle})
		state.energy += MOTH_SPINDLE_ENERGY
		_log(state, "energy", {"source": spindle, "amount": MOTH_SPINDLE_ENERGY})

func _hatch(state: Dictionary, slot_index: int, forced: String) -> void:
	var chrysalis: Dictionary = state.chrysalis
	var slot: Dictionary = chrysalis.slots.pop_at(slot_index)
	var instance: Dictionary = slot.instance
	var form := forced if not forced.is_empty() else hatch_form(int(slot.age))
	var stolen: bool = instance.card == STOLEN_DREAM
	if stolen and int(chrysalis.feast) > 0:
		form = "ghost"
	# A card hatched again never loses the better form it already had.
	if CHRYSALIS_FORMS.find(str(instance.get("form", ""))) > CHRYSALIS_FORMS.find(form):
		form = instance.form
	instance["form"] = form
	var pile: Array = state.piles.hand if state.piles.hand.size() < HAND_LIMIT else state.piles.discard
	pile.append(instance)
	chrysalis.hatched += 1
	chrysalis.hatched_turn += 1
	if stolen:
		chrysalis.stolen_turn = true
	_log(state, "chrysalis_hatch", {"actor": state.player.name, "card": _card_of(instance).name, "uid": instance.uid, "form": form})
	var pin := _rule_relic(state, "cocoon_pin")
	if not pin.is_empty() and state.player.hp > 0:
		# Cocoon Pin: every hatch leaves 3 Block behind.
		_log(state, "relic", {"id": pin})
		_gain_block(state, state.player, COCOON_PIN_GUARD)
	if int(chrysalis.restless) > 0 and not chrysalis.restless_used:
		chrysalis.restless_used = true
		_draw(state, int(chrysalis.restless))
	if int(chrysalis.swarm) > 0:
		_hit_all(state, int(chrysalis.swarm))
	_settle(state)

# Whether a card in hand may be wrapped now, or why not.
func _chrysalis_rejection(state: Dictionary, command: Dictionary) -> Variant:
	if not state.has("chrysalis"):
		return "Only the Mothbinder has a Chrysalis."
	var chrysalis: Dictionary = state.chrysalis
	if command.type == "hatch":
		var slot: Variant = command.get("slot")
		if not _natural(slot) or slot >= chrysalis.slots.size():
			return "Choose a wrapped card."
		if int(chrysalis.slots[slot].age) < 1:
			return "A card wrapped this turn cannot hatch yet."
		return null
	var instance: Dictionary = {}
	for item in state.piles.hand:
		if item.uid == command.get("uid"):
			instance = item
	if instance.is_empty():
		return "Card is no longer in hand."
	var card := _card_of(instance)
	if not card.type in ["attack", "skill"] or card.get("unplayable", false):
		return "Only Attacks and Skills can be wrapped."
	if chrysalis.slots.size() >= chrysalis_size(state):
		return "The Chrysalis is full."
	if int(chrysalis.silk) <= 0 and (chrysalis.paid or int(state.energy) < CHRYSALIS_WRAP_COST):
		return "You already wrapped a card this turn." if chrysalis.paid else "Insufficient energy."
	return null

func _chrysalis_command(state: Dictionary, command: Dictionary) -> void:
	var chrysalis: Dictionary = state.chrysalis
	if command.type == "hatch":
		_hatch(state, int(command.slot), "")
		return
	var hand: Array = state.piles.hand
	var index := -1
	for cursor in range(hand.size()):
		if hand[cursor].uid == command.uid:
			index = cursor
	var instance: Dictionary = hand.pop_at(index)
	instance.erase("free")
	instance.erase("cut")
	instance.erase("eager")
	instance.erase("held")
	if int(chrysalis.silk) > 0:
		chrysalis.silk -= 1
	else:
		chrysalis.paid = true
		state.energy -= CHRYSALIS_WRAP_COST
	_wrap_instance(state, instance)
	_settle(state)

# A card that wraps itself goes to the Chrysalis instead of the discard pile when there is room.
# A Ghost after Ghost Silk goes to the discard pile instead of exhausting.
func _chrysalis_destination(state: Dictionary, instance: Dictionary, card: Dictionary, destination: String) -> String:
	if not state.has("chrysalis"):
		return destination
	var chrysalis: Dictionary = state.chrysalis
	var wrapping: bool = chrysalis.wrapping_self
	chrysalis.wrapping_self = false
	if destination == "exhaust" and instance.get("form", "") == "ghost" and int(chrysalis.ghost_keep) > 0 \
			and not definitions[instance.card].get("exhaust", false):
		chrysalis.ghost_keep -= 1
		destination = "discard"
	if wrapping and destination == "discard" and chrysalis.slots.size() < chrysalis_size(state) and state.result == null:
		_wrap_instance(state, instance)
		return "chrysalis"
	return destination

# How many more times a Ghost resolves after its first play.
func _ghost_repeats(state: Dictionary, instance: Dictionary, card: Dictionary) -> int:
	if instance.get("form", "") != "ghost" or card.type == "power":
		return 0
	return 2 if state.has("chrysalis") and int(state.chrysalis.long_night) > 0 else 1

func _chrysalis_turn_start(state: Dictionary) -> void:
	var chrysalis: Dictionary = state.chrysalis
	chrysalis.paid = false
	chrysalis.hatched_turn = 0
	chrysalis.stolen_turn = false
	chrysalis.restless_used = false
	# Night Bloom reads the Chrysalis as the turn begins, before anything ages or hatches.
	var muffled: bool = state.get("muffled", false)
	var bloom := _rule_relic(state, "night_bloom")
	if not muffled and not bloom.is_empty() and chrysalis.slots.size() >= chrysalis_size(state) and state.player.hp > 0:
		_log(state, "relic", {"id": bloom})
		state.energy += NIGHT_BLOOM_ENERGY
		_log(state, "energy", {"source": bloom, "amount": NIGHT_BLOOM_ENERGY})
	if int(chrysalis.silkmother) > 0 and not muffled:
		chrysalis.silk += int(chrysalis.silkmother)
	for slot in chrysalis.slots:
		slot.age += 1
	if int(chrysalis.deep_sleep) > 0 and not chrysalis.slots.is_empty() and not muffled:
		_gain_block(state, state.player, maxi(0, int(chrysalis.deep_sleep) * chrysalis.slots.size()))
	# A Ghost hatches by itself.
	var index := 0
	while index < chrysalis.slots.size() and state.result == null:
		if int(chrysalis.slots[index].age) >= CHRYSALIS_FORMS.size() - 1:
			_hatch(state, index, "")
		else:
			index += 1
	if int(chrysalis.puppeteer) > 0 and state.result == null and not muffled:
		var smallest := -1
		for foe in range(state.enemies.size()):
			var damage := net_damage(state, foe)
			if damage >= 0 and damage <= int(chrysalis.puppeteer) and (smallest < 0 or damage < net_damage(state, smallest)):
				smallest = foe
		if smallest >= 0:
			_net(state, smallest, int(chrysalis.puppeteer))

func chrysalis_view(state: Dictionary) -> Dictionary:
	var chrysalis: Dictionary = state.chrysalis
	var shown := chrysalis.duplicate(true)
	shown.erase("wrapping_self")
	shown.slots = []
	for slot in chrysalis.slots:
		var card := _card_of(slot.instance)
		shown.slots.append({"card": slot.instance.card, "name": card.name, "uid": slot.instance.uid, "age": slot.age,
			"type": card.type, "cost": card.cost, "form": hatch_form(int(slot.age)) if int(slot.age) > 0 else "",
			"dream": int(slot.instance.get("dream", 0)), "upgraded": slot.instance.upgraded})
	shown["size"] = chrysalis_size(state)
	shown["can_wrap"] = chrysalis.slots.size() < shown.size and (int(chrysalis.silk) > 0 \
		or (not chrysalis.paid and int(state.energy) >= CHRYSALIS_WRAP_COST))
	return shown
