extends RefCounted

const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")

var cards := Content.cards()
# A synergy drafter takes cards that share a plan with the deck it already has.
var synergy := false

func route(visible: Dictionary, legal: Array, preferred_kind := "") -> String:
	var preference := {"event": 8.0, "elite": 26.0}
	var scores := {}
	for floor_index in range(visible.map.size() - 1, -1, -1):
		for room in visible.map[floor_index]:
			var score := _room_value(room.kind, visible)
			if room.kind == preferred_kind:
				score += preference.get(preferred_kind, 0.0)
			if not room.next.is_empty():
				var onward := -INF
				for destination in room.next:
					onward = maxf(onward, scores[destination])
				score += onward * 0.68
			scores[room.id] = score
	var best: String = legal[0]
	for id in legal:
		if scores[id] > scores[best]:
			best = id
	return best

# The long climb of version 142 has five lanes and fifteen rooms an act, so there is time to take risks and recover.
func _climb_room_value(kind: String, visible: Dictionary) -> float:
	var health := float(visible.hp) / maxf(1.0, visible.maxHp)
	match kind:
		"fight":
			return 5.0 if visible.deck.size() < 24 else 3.0
		"elite":
			return 9.0 if health >= 0.7 else (3.0 if health >= 0.5 else -10.0)
		"rest":
			return 4.0 + 8.0 * (1.0 - health)
		"event":
			return 4.0
		"shop":
			return 8.0 if visible.gold >= 150 else (4.0 if visible.gold >= 80 else 0.0)
	return 0.0

func _room_value(kind: String, visible: Dictionary) -> float:
	if visible.map.size() > 8:
		return _climb_room_value(kind, visible)
	var health: int = visible.hp
	match kind:
		"fight":
			return (6.0 if visible.deck.size() < 15 else 2.0) - (5.0 if health <= 32 else 0.0) - visible.act
		"elite":
			return 9.0 if health >= 54 and visible.relics.size() < 3 and visible.deck.size() >= 12 else -12.0
		"event":
			return 5.0 if visible.gold >= 15 and visible.maxHp - health >= 6 else 1.5
		"shop":
			if visible.gold >= 110 and visible.relics.size() < 3:
				return 9.0
			return 4.0 if visible.gold >= 45 else -2.0
	return 0.0

func _value(card: Dictionary, effects: Array, visible: Dictionary) -> float:
	var retention := 0.6 if card.get("retain", false) else 0.0
	# An exhausted card feeds the Bell a Peal, about a third of a ring.
	var pealing := 2.0 if card.get("bell", false) and card.get("exhaust", false) else 0.0
	return _effect_value(effects, visible) + retention + pealing - card.cost * 1.9

func _effect_value(effects: Array, visible: Dictionary) -> float:
	var defensive := 0.69 if visible.hp <= 40 else 0.53
	var score := 0.0
	for effect in effects:
		var amount: int = effect.get("amount", 0)
		match effect.kind:
			"follow": score += _effect_value(effect.effects, visible) * (0.85 if effect.after == "any" else 0.64)
			"breach_bonus": score += _effect_value(effect.effects, visible) * 0.27
			"exhaust_basic":
				var basics: Array = Characters.profile(visible.character).starter_basics
				var count: int = visible.deck.filter(func(entry):
					return (entry if entry is String else entry.card) in basics).size()
				score += minf(1.85, count * 0.48)
			"exhaust_strength":
				var sources: int = visible.deck.filter(func(entry):
					var id: String = entry if entry is String else entry.card
					var definition: Dictionary = cards[id]
					return definition.get("exhaust", false) or definition.effects.any(
						func(source): return source.kind == "create" and source.card == "copperSplinter")).size()
				score += amount * minf(6.0, 1.0 + sources * 1.25)
			"omen": score += _effect_value(effect.effects, visible) * (minf(0.72, 0.5 + 0.04 * _unseal_cards(visible.deck)) if effect.has("dawns") else 0.78)
			"hasten": score += minf(3.0, 0.6 + _far_cards(visible.deck) * 0.6)
			"far_guard": score += amount * minf(2.8, 0.3 + _far_cards(visible.deck) * 0.7)
			"far_strength": score += minf(9.0, 1.5 + _far_cards(visible.deck) * 2.2) * (0.7 + 0.3 * amount)
			"unseal": score += 1.85
			"unseal_latest": score += minf(2.25, _omen_cards(visible.deck) * 0.64)
			"rechart": score += 1.0
			"bell": score += _bell_value(effect, visible, defensive)
			"crucible": score += _crucible_value(effect, visible, defensive)
			"orrery": score += _orrery_value(effect, visible, defensive)
			"chrysalis": score += _chrysalis_value(effect, visible, defensive)
			"attack_exhaust": score += (amount + minf(effect.limit, effect.bonus * (1.0 + _exhaust_sources(visible.deck) * 0.8))) * 0.56
			"attack_motes": score += (amount + minf(effect.limit, effect.bonus * _mote_sources(visible.deck) * 0.8)) * 0.56 + 2.0
			"area_motes": score += amount + minf(effect.limit, effect.bonus * _mote_sources(visible.deck) * 0.8)
			"block_motes": score += (amount + minf(effect.limit, effect.bonus * _mote_sources(visible.deck) * 0.8)) * defensive + 2.0
			"attack_shards": score += (amount + minf(effect.limit, effect.bonus * _shard_sources(visible.deck) * 0.9)) * 0.56 + 2.0
			"area_shards": score += amount + minf(effect.limit, effect.bonus * _shard_sources(visible.deck) * 0.9)
			"block_shards": score += (amount + minf(effect.limit, effect.bonus * _shard_sources(visible.deck) * 0.9)) * defensive + 2.0
			"turn_shard": score += amount * (4.2 + minf(3.0, _shard_payoffs(visible.deck) * 0.8))
			"on_shard": score += 0.5 + _effect_value(effect.effects, visible) * minf(4.0, 0.6 * _shard_sources(visible.deck))
			"recast": score += amount * minf(5.0, 0.8 + _exhaust_sources(visible.deck) * 0.45)
			"attack_vuln": score += (amount + minf(effect.limit, effect.bonus * minf(3.0, 0.6 + _vulnerable_sources(visible.deck) * 0.35))) * effect.get("hits", 1) * 0.56
			"on_splinter": score += 0.5 + _effect_value(effect.effects, visible) * minf(5.0, 0.5 * _kind_cards(visible.deck, ["create"]) + 0.3 * _exhaust_sources(visible.deck))
			"wax": score += amount * minf(3.0, 0.4 + _omen_cards(visible.deck) * 0.18)
			"turn_wax": score += amount * minf(7.0, 1.0 + _omen_cards(visible.deck) * 0.45)
			"burn": score -= 1.0
			"attack_burnt": score += (amount + minf(effect.limit, effect.bonus * minf(2.0, _omen_cards(visible.deck) * 0.22))) * 0.56
			"area_burnt": score += amount + minf(effect.limit, effect.bonus * minf(3.0, _omen_cards(visible.deck) * 0.22))
			"block_burnt": score += (amount + minf(effect.limit, effect.bonus * minf(2.0, _omen_cards(visible.deck) * 0.22))) * defensive
			"on_burn": score += 0.5 + _effect_value(effect.effects, visible) * minf(4.0, 0.4 * _kind_cards(visible.deck, ["burn"]) + 0.1 * _omen_cards(visible.deck))
			"kept_heat": score += minf(5.0, 0.9 * _set_cards(visible.deck)) * 4.0 / amount
			"heat_cap": score += amount * minf(2.0, 0.3 * _heat_spenders(visible.deck) + 0.2 * _kind_cards(visible.deck, ["attack_heat", "block_heat", "area_vent", "brim"]))
			"turn_mote": score += amount * (4.2 + minf(3.0, _mote_payoffs(visible.deck) * 0.8))
			"mote_blast": score += amount * minf(4.0, 1.3 + _mote_sources(visible.deck) * 0.5)
			"attack_heavy": score += (amount + effect.bonus * minf(3.0, _strength_sources(visible.deck) * 1.1)) * 0.56
			"smelt": score += amount * minf(2.0, _splinter_sources(visible.deck) * 0.5) * defensive
			"turn_splinter": score += amount * 5.2
			"splinter_power": score += amount * minf(3.0, 0.5 + _splinter_sources(visible.deck) * 0.7)
			"break_guard": score += amount * 0.8
			"attack_omens": score += (amount + minf(effect.limit, effect.bonus * _omen_cards(visible.deck) * 0.28)) * 0.56
			"area_omens": score += amount + minf(effect.limit, effect.bonus * _omen_cards(visible.deck) * 0.28)
			"echo_omen": score += minf(3.2, _omen_cards(visible.deck) * 0.6)
			"unseal_all": score += minf(4.0, _omen_cards(visible.deck) * 0.75)
			"unseal_blast": score += amount * (0.4 + minf(1.6, _unseal_cards(visible.deck) * 0.5))
			"dawn_echo": score += minf(8.0, _omen_cards(visible.deck) * 1.4)
			"attack": score += amount * effect.get("hits", 1) * 0.56
			"attack_guard": score += (amount + effect.bonus * 0.47) * 0.56
			"attack_poison": score += (amount + effect.bonus * 0.45) * 0.56
			"attack_own_block": score += (amount + effect.bonus * 0.45) * 0.56
			"attack_empty_draw":
				var deck_size: int = visible.deck.size() + 1
				var empty_chance := clampf(10.0 / deck_size - 0.1, 0.2, 0.85)
				score += (amount + effect.bonus * empty_chance) * 0.56
			"area": score += amount * effect.get("hits", 1)
			"area_energy": score += amount + minf(1.0, effect.limit) * (effect.bonus - 1.9)
			"area_status":
				var value: float = {"weak": 2.2, "vulnerable": 1.9, "scorch": 1.5, "poison": 1.9}.get(effect.status, 0.0)
				score += amount * value
			"copy_poison": score += minf(amount, 8) * 0.62
			"x": score += _effect_value(effect.effects, visible) * (2.6 + amount) - 2.6 * 1.9
			"extra_turn": score += 14.0
			"cling": score -= 6.0
			"pattern": score += _effect_value(effect.effects, visible) * clampf(0.3 + 0.05 * _kind_cards(visible.deck, ["pattern"]), 0.3, 0.7)
			"pupate": score += (2.6 if amount == 1 else 2.1) + minf(2.5, _kind_cards(visible.deck, ["on_emerge", "attack_emerged"]) * 0.8)
			"attack_plays": score += (amount + effect.bonus * 1.5) * 0.56
			"block_plays": score += (amount + effect.bonus * 1.5) * defensive
			"attack_patterns": score += (amount + effect.bonus * minf(3.0, 0.35 * _kind_cards(visible.deck, ["pattern"]))) * 0.56
			"block_patterns": score += (amount + effect.bonus * minf(3.0, 0.35 * _kind_cards(visible.deck, ["pattern"]))) * defensive
			"attack_emerged": score += (amount + effect.bonus * minf(3.0, 0.6 * _kind_cards(visible.deck, ["pupate"]))) * 0.56
			"attack_rot": score += (amount + effect.bonus * minf(10.0, 1.3 * _poison_cards(visible.deck))) * 0.56
			"on_pattern": score += 0.5 + _effect_value(effect.effects, visible) * minf(4.0, 0.45 * _kind_cards(visible.deck, ["pattern"]))
			"on_emerge": score += 0.5 + _effect_value(effect.effects, visible) * minf(4.0, 0.7 * _kind_cards(visible.deck, ["pupate"]))
			"spore_count": score += 1.0 + minf(5.0, 0.3 * minf(_poison_cards(visible.deck), _kind_cards(visible.deck, ["pattern"])) * 2.0)
			"blast": score += amount
			"attack_thread": score += (amount + effect.bonus * _typical_follows(visible.deck)) * 0.56
			"block_thread": score += (amount + effect.bonus * _typical_follows(visible.deck)) * defensive
			"attack_thread_hits": score += amount * (1.0 + minf(effect.limit, _typical_follows(visible.deck))) * 0.56
			"burst_poison": score += amount * minf(3.0, _poison_cards(visible.deck) * 0.6) * 0.5
			"thread_reward": score += 2.2 + 3.4 * _typical_follows(visible.deck) / amount
			"turn_poison": score += amount * 4.2
			"bend": score += {"skip_move": 4.5, "skip_all": 7.0, "keep_hand": 2.2, "replay_turn": 7.5, "play_block": 1.6 * amount,
				"spread_poison": 1.6 * amount + 2.0, "transfer_debuffs": 3.4 * amount, "sap": 1.6 * amount, "steal_strength": 2.6 * amount,
				"heal_lost": 0.5 * amount}.get(effect.effect.kind, 2.5)
			"mirror": score += amount * 4.0
			"turncoat": score += 3.2
			"intent_hit": score += (amount + 7.0) * 0.56
			"intent_block": score += (amount + minf(float(effect.get("limit", 12)), 9.0)) * defensive
			"loan": score += amount * 0.9
			"cast_top": score += amount * 3.6
			"rewind": score += amount * 0.6
			"hatch": score += 1.2 + minf(3.0, _kind_cards(visible.deck, ["pupate"]) * 0.7)
			"metamorph": score += amount * {"common": 0.8, "uncommon": 1.8, "rare": 3.0}.get(effect.rarity, 1.0)
			"rot_lock": score += 2.0 + minf(9.0, _poison_cards(visible.deck) * 1.2)
			"thread_carry": score += 1.0 + minf(3.0, _typical_follows(visible.deck) * 1.0)
			"block_poison": score += (amount + minf(effect.limit, _poison_cards(visible.deck) * 1.6)) * defensive
			"invert_block": score += 1.4
			"twin_next": score += amount * 3.0
			"refract": score += amount * 3.0
			"fate": score += 2.5
			"swap_block": score += 2.0
			"strip_block": score += amount * (0.45 if visible.act == 0 else 0.25)
			"block": score += amount * defensive
			"block_exhaust": score += (amount + 3) * defensive
			"block_deep_draw":
				var typical_draw_pile := floori(visible.deck.size() / 2.0)
				score += (amount + Rules.draw_pile_bonus(effect, typical_draw_pile)) * defensive
			"attack_held": score += (amount + minf(effect.limit, effect.bonus * 0.9)) * 0.56
			"area_held": score += (amount + minf(effect.limit, effect.bonus * 0.9)) * 0.75
			"block_held": score += (amount + minf(effect.limit, effect.bonus * 0.9)) * defensive
			"wind": score += amount * minf(2.0, _held_cards(visible.deck) * 0.65)
			"turn_wind": score += minf(7.0, 1.2 + _held_cards(visible.deck) * 1.7)
			"held_guard": score += amount * minf(1.3, _retain_cards(visible.deck) * 0.3)
			"fulfilled": score += _effect_value(effect.effects, visible) * clampf(0.15 + 0.08 * _omen_cards(visible.deck), 0.15, 0.6)
			"attack_fulfilled": score += (amount + minf(effect.limit, effect.bonus * _omen_cards(visible.deck) * 0.24)) * 0.56
			"omen_ward": score += amount * minf(2.6, 0.4 + _omen_cards(visible.deck) * 0.4)
			"cracked": score += _effect_value(effect.effects, visible) * clampf(0.2 + 0.16 * _vulnerable_cards(visible.deck), 0.2, 0.8)
			"attack_fault": score += (amount + effect.bonus * clampf(0.2 + 0.16 * _vulnerable_cards(visible.deck), 0.2, 0.8)) * 0.56
			"double_vulnerable": score += minf(3.5, 0.2 + 0.8 * _vulnerable_cards(visible.deck))
			"fault_guard": score += amount * (0.2 + minf(1.2, _vulnerable_cards(visible.deck) * 0.25))
			"vulnerable_hold": score += 7.0
			"dimmed": score += _effect_value(effect.effects, visible) * clampf(0.3 + 0.16 * _weak_cards(visible.deck), 0.3, 0.85)
			"weak_guard": score += amount * (0.3 + minf(1.2, _weak_cards(visible.deck) * 0.22))
			"attack_drain": score += amount * (0.56 + 0.75 * defensive)
			"alight": score += _effect_value(effect.effects, visible) * clampf(0.25 + 0.2 * _scorch_cards(visible.deck), 0.25, 0.85)
			"attack_scorch": score += (amount + effect.bonus * minf(4.5, 1.0 + 0.8 * _scorch_cards(visible.deck))) * 0.56
			"scorch_hold": score += minf(9.0, 1.0 + 1.6 * _scorch_cards(visible.deck))
			"set_block": score += amount * 0.3
			"turn_set": score += amount * 0.62
			"kept": score += _effect_value(effect.effects, visible) * clampf(0.2 + 0.2 * _set_cards(visible.deck), 0.2, 0.85)
			"kept_blast": score += amount * minf(1.4, 0.2 + 0.35 * _set_cards(visible.deck))
			"attack_shatter": score += (amount + minf(effect.limit, 6.0)) * 0.56 - 2.0
			"peal": score += _effect_value(effect.effects, visible) * clampf(1.1 - 0.2 * effect.amount + 0.03 * _cheap_cards(visible.deck), 0.15, 0.9)
			"fester": score += _effect_value(effect.effects, visible) * clampf(0.55 - 0.05 * effect.amount + 0.06 * _poison_cards(visible.deck), 0.1, 0.6)
			"annealed": score += _effect_value(effect.effects, visible) * clampf(0.6 - 0.03 * effect.amount + 0.02 * _block_cards(visible.deck), 0.15, 0.65)
			"aligned": score += _effect_value(effect.effects, visible) * clampf(0.5 - 0.12 * effect.amount + 0.05 * _omen_cards(visible.deck), 0.1, 0.6)
			"brim": score += _effect_value(effect.effects, visible) * clampf(0.5 - 0.08 * effect.amount + 0.03 * _heat_makers(visible.deck) - 0.05 * _heat_spenders(visible.deck), 0.1, 0.5)
			"cold": score += _effect_value(effect.effects, visible) * clampf(0.2 + 0.12 * _heat_spenders(visible.deck), 0.2, 0.65)
			"attack_heat": score += (amount + maxf(1.6, 4.0 - 0.42 * _heat_spenders(visible.deck))) * 0.56
			"area_vent": score += amount + 2.6 * (effect.bonus - 0.6)
			"double_heat": score += 2.4
			"temper_guard": score += amount * (0.35 + minf(1.1, _temper_cards(visible.deck) * 0.22))
			"temper_blast": score += amount * (0.6 + minf(2.2, _temper_cards(visible.deck) * 0.5))
			"block_heat":
				var stored_heat := maxf(1.6, 4.0 - 0.42 * _heat_spenders(visible.deck))
				score += (amount + stored_heat) * defensive
			"block_omens":
				var projected := minf(effect.limit, effect.bonus * _omen_cards(visible.deck) * 0.28)
				score += (amount + projected) * defensive
			"omen_guard":
				score += amount * minf(1.4, _omen_cards(visible.deck) * 0.35)
			"retain_guard", "exhaust_guard":
				var count := 0
				for entry in visible.deck:
					var id: String = entry if entry is String else entry.card
					var card: Dictionary = cards[id]
					var ethereal: bool = card.get("ethereal", false)
					if effect.kind == "exhaust_guard":
						count += int(card.get("exhaust", false) or ethereal)
					else:
						count += int(card.get("retain", false) and not ethereal)
				var expected_bonus := minf(effect.limit, 0.5 * effect.bonus * count)
				score += (amount + expected_bonus) * 1.25
			"follow_guard":
				var follow_cards: int = visible.deck.filter(func(entry):
					var id: String = entry if entry is String else entry.card
					return cards[id].effects.any(func(part): return part.kind == "follow")).size()
				score += amount * (0.65 + minf(0.85, follow_cards / 6.0))
			"return_discard":
				var matching: int = visible.deck.filter(func(entry):
					var id: String = entry if entry is String else entry.card
					return cards[id].type == effect.card_type and not cards[id].get("exhaust", false)).size()
				score += minf(3.1, 0.6 * matching)
			"heal": score += amount * 0.9
			"create": score += amount * (1.72 + (minf(1.6, _mote_payoffs(visible.deck) * 0.4) if effect.card == Rules.MOTE else 0.0)
				+ (minf(1.6, _shard_payoffs(visible.deck) * 0.4) if effect.card == Rules.SHARD else 0.0))
			"energy": score += amount * 2.8
			"draw": score += amount * 1.05
			"heat": score += amount * 1.1
			"opening_heat": score += minf(6.5, amount * (2.8 + 0.42 * _heat_spenders(visible.deck)))
			"temper": score += _effect_value(effect.effects, visible) * 0.72 - amount * 0.6
			"quench":
				score += mini(amount, 2) * (Characters.QUENCH_BLOCK_PER_HEAT * defensive - 0.4)
				if effect.has("draw_at"):
					score += 1.05 * minf(1.0, 1.4 / effect.draw_at)
			"selfLoss": score -= amount * 0.85
			"status":
				var multiplier: float = {"poison": 1.55, "scorch": 1.2, "weak": 1.6, "vulnerable": 1.2,
					"strength": 2.4, "dexterity": 2.8}.get(effect.status, 0.0)
				score += amount * multiplier
	return score

func _heat_makers(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind in ["heat", "double_heat", "opening_heat"])).size()

func _heat_spenders(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind in ["temper", "quench", "area_vent"])).size()

# Measured with the combat policy: a starter-based deck lands about 0.9 Follows each turn, and fewer before a given card.
func _typical_follows(deck: Array) -> float:
	var followers: int = deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind == "follow")).size()
	return minf(1.2, 1.5 * followers / maxf(10.0, deck.size()))

# Free cards and Copper Splinter makers help reach a Pealing count.
func _cheap_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].cost == 0 or cards[id].effects.any(func(effect):
			return effect.get("card", "") == "copperSplinter" or effect.kind == "turn_splinter")).size()

func _poison_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect):
			return effect.get("status", "") == "poison" or effect.kind == "turn_poison" or effect.get("card", "") == "mothMote" or (effect.kind in ["follow", "fester", "dimmed"]
				and effect.effects.any(func(inner): return inner.get("status", "") == "poison")))).size()

func _mote_sources(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(
		func(effect): return (effect.kind == "turn_mote" or effect.get("card", "") == Rules.MOTE
			or (effect.kind in ["follow", "dimmed", "fester"] and effect.effects.any(func(inner): return inner.get("card", "") == Rules.MOTE))))).size()

func _mote_payoffs(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(
		func(effect): return effect.kind in ["attack_motes", "area_motes", "block_motes", "mote_blast"])).size()

func _shard_sources(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(
		func(effect): return (effect.kind == "turn_shard" or effect.get("card", "") == Rules.SHARD
			or (effect.get("effects") is Array and effect.effects.any(func(inner): return inner.get("card", "") == Rules.SHARD))))).size()

func _shard_payoffs(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return Rules.uses_kinds(cards[id], ["attack_shards", "area_shards", "block_shards", "on_shard"])).size()

func _scorch_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return _applies_status(cards[id].effects, "scorch")).size()

func _vulnerable_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return _applies_status(cards[id].effects, "vulnerable")).size()

func _weak_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return _applies_status(cards[id].effects, "weak")).size()

func _applies_status(effects: Array, status: String) -> bool:
	for effect in effects:
		if (effect.get("status", "") == status and effect.get("target", "enemy") == "enemy") \
				or (effect.has("effects") and _applies_status(effect.effects, status)):
			return true
	return false

func _temper_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind == "temper")).size()

func _card_ids(deck: Array) -> Array:
	return deck.map(func(entry): return entry if entry is String else entry.card)

func _splinter_sources(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return id == Rules.SPLINTER or cards[id].effects.any(
		func(effect): return effect.kind == "turn_splinter" or effect.get("card", "") == Rules.SPLINTER)).size()

func _exhaust_sources(deck: Array) -> int:
	return _splinter_sources(deck) + _card_ids(deck).filter(func(id): return cards[id].get("exhaust", false)).size()

func _strength_sources(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(
		func(effect): return effect.kind == "exhaust_strength" or (effect.get("status", "") == "strength" and effect.target == "self"))).size()

func _unseal_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind in ["unseal", "unseal_latest", "unseal_all"])).size()

func _set_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return Rules.sets_block(cards[id].effects)).size()

func _held_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(func(effect): return effect.kind in Rules.HELD_EFFECTS)).size()

func _retain_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].get("retain", false)).size()

func _far_cards(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].effects.any(
		func(effect): return effect.kind == "omen" and effect.has("dawns"))).size()

func _block_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind in ["block", "block_heat"])).size()

func _omen_cards(deck: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return cards[id].effects.any(func(effect): return effect.kind == "omen")).size()

func _bell_cards(deck: Array, plan: String) -> int:
	return _card_ids(deck).filter(func(id): return plan in _bell_plans(cards[id])).size()

func _bell_value(effect: Dictionary, visible: Dictionary, defensive: float) -> float:
	var amount: int = effect.amount
	match effect.op:
		"peal":
			return effect.tones.reduce(func(total, tone): return total + (1.6 if tone == "gold" else 1.2), 0.0)
		"missing":
			return 1.8 * amount
		"ring":
			return 1.5
		"tune":
			return 1.6
		"mod":
			var brass := _bell_cards(visible.deck, "brass")
			var silver := _bell_cards(visible.deck, "silver")
			var composer := _bell_cards(visible.deck, "composer")
			match effect.mod:
				"brass": return 3.0 + minf(4.0, brass * 0.45)
				"echo": return amount * 0.4
				"sanctuary": return 2.0 + minf(4.0, silver * 0.5)
				"silent": return amount * (0.4 + minf(0.6, silver * 0.08))
				"vesper": return 2.5 + minf(3.0, silver * 0.35)
				"crescendo": return 1.5 + minf(5.0, composer * 0.8)
				"hymn": return 2.0 + minf(4.0, composer * 0.6)
				"consecrate": return 2.5 + minf(4.0, silver * 0.5)
				"double": return 3.0
			return 1.0
		"if_tone":
			return _effect_value(effect.effects, visible) * 0.5
		"if_tones":
			return _effect_value(effect.effects, visible) * 0.55
		"attack_peals":
			return (amount + effect.bonus * 1.3) * 0.56
		"block_peals":
			return (amount + effect.bonus * 1.3) * defensive
		"draw_tones":
			return 1.05 * 1.5 * amount
		"exhaust_top":
			return 0.8 * amount
		"exhaust_hand":
			return amount * 0.6 + minf(3.0, _bell_cards(visible.deck, "brass") * 0.3)
	return 0.0

# Which of the Bell's three themes a card serves: brass hits, silver Block, or composing chords.
func _bell_plans(card: Dictionary) -> Array:
	if not card.get("bell", false):
		return []
	var found := []
	if card.get("exhaust", false):
		found.append("brass" if card.type == "attack" else "silver")
	for effect in card.effects:
		if effect.kind != "bell":
			continue
		match effect.op:
			"mod":
				var plan: String = {"brass": "brass", "echo": "silver", "sanctuary": "silver", "silent": "silver",
					"vesper": "silver", "consecrate": "silver"}.get(effect.mod, "composer")
				if plan not in found:
					found.append(plan)
			"attack_peals", "exhaust_hand", "exhaust_top":
				if "brass" not in found:
					found.append("brass")
			"block_peals", "if_tone":
				if "silver" not in found:
					found.append("silver")
			_:
				if "composer" not in found:
					found.append("composer")
	return found

func card_value(id: String, visible: Dictionary) -> float:
	var card: Dictionary = cards[id]
	var copies := 0
	for entry in visible.deck:
		var entry_id: String = entry if entry is String else entry.card
		copies += int(entry_id == id)
	var value := _value(card, card.effects, visible) - maxf(0, copies - 1) * 1.0
	if synergy:
		value += _fit(card, visible.deck)
	return value

const PLAN_KINDS := {
	"order": ["pattern", "attack_patterns", "block_patterns", "on_pattern", "attack_plays", "block_plays", "spore_count"],
	"poison": ["copy_poison", "turn_poison", "attack_rot", "spore_count"],
	"molt": ["pupate", "attack_emerged", "on_emerge"],
	"inferno": ["attack_heat", "block_heat", "heat_cap", "double_heat", "area_vent", "brim", "temper_blast", "opening_heat"],
	"shards": ["attack_shards", "area_shards", "block_shards", "on_shard", "turn_shard"],
	"scrap": ["recast", "on_splinter", "attack_exhaust", "exhaust_strength", "splinter_power"],
	"fault": ["attack_vuln", "attack_fault", "double_vulnerable", "fault_guard", "cracked"],
	"clockwork": ["wax", "turn_wax"],
	"pyre": ["burn", "attack_burnt", "area_burnt", "block_burnt", "on_burn"],
	"anneal": ["set_block", "turn_set", "kept", "kept_blast", "annealed", "kept_heat"],
}

# Which plans a card serves, read from its effects.
func _plans(card: Dictionary) -> Array:
	var found := []
	for plan in PLAN_KINDS:
		if Rules.uses_kinds(card, PLAN_KINDS[plan]):
			found.append(plan)
	if "poison" not in found and _applies_status(card.effects, "poison"):
		found.append("poison")
	# Every Omen feeds Wax and Burn.
	if card.effects.any(func(effect): return effect.kind == "omen"):
		for plan in ["clockwork", "pyre"]:
			if plan not in found:
				found.append(plan)
	if "shards" not in found and JSON.stringify(card.effects).contains(Rules.SHARD):
		found.append("shards")
	for plan in _bell_plans(card):
		found.append("bell_" + plan)
	for plan in _crucible_plans(card):
		found.append("glass_" + plan)
	for plan in _orrery_plans(card):
		found.append("orrery_" + plan)
	for plan in _chrysalis_plans(card):
		found.append("chrysalis_" + plan)
	return found

# A synergy drafter adds value for each deck card that shares a plan, and a little for opening a second plan.
func _fit(card: Dictionary, deck: Array) -> float:
	var plans := _plans(card)
	var counts := {}
	for entry in deck:
		var id: String = entry if entry is String else entry.card
		for plan in _plans(cards[id]):
			counts[plan] = counts.get(plan, 0) + 1
	if plans.is_empty():
		return 0.0
	var best := 0.0
	for plan in plans:
		best = maxf(best, 0.0 if counts.get(plan, 0) < 2 else minf(5.0, counts.get(plan, 0) * 0.5))
	return best + 0.3 * (plans.size() - 1)

func _vulnerable_sources(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return _applies_status(cards[id].effects, "vulnerable")).size()

func _kind_cards(deck: Array, kinds: Array) -> int:
	return deck.filter(func(entry):
		var id: String = entry if entry is String else entry.card
		return Rules.uses_kinds(cards[id], kinds)).size()

func reward(visible: Dictionary, offers: Array) -> String:
	var best := "skip"
	var threshold: float = 2.1 + maxf(0, visible.deck.size() - 13) * 0.14
	for id in offers:
		var score := card_value(id, visible)
		if score > threshold:
			best = id
			threshold = score
	return best

func upgrade(visible: Dictionary, indices: Array) -> int:
	var best_index := -1
	var best_value := -INF
	for index in indices:
		var gain := _upgrade_gain(visible, index)
		if gain > best_value:
			best_index = index
			best_value = gain
	return best_index

func _upgrade_gain(visible: Dictionary, index: int) -> float:
	var entry: Variant = visible.deck[index]
	var card: Dictionary = cards[entry if entry is String else entry.card]
	var upgraded := card.duplicate()
	upgraded.merge(card.upgrade, true)
	return _value(upgraded, upgraded.effects, visible) - _value(card, card.effects, visible)

func event_choice(visible: Dictionary, offers: Dictionary) -> Dictionary:
	var best := {"id": "leave", "index": -1}
	var best_score := 0.4
	for choice in offers.choices:
		if not choice.available:
			continue
		var score := 0.0
		var index := -1
		match choice.id:
			"sift":
				var lowest := INF
				for candidate in choice.indices:
					var entry: Variant = visible.deck[candidate]
					var id: String = entry if entry is String else entry.card
					var value := -6.0 if cards[id].get("unplayable", false) else card_value(id, visible)
					if entry is Dictionary and entry.get("upgraded", false):
						value += _upgrade_gain(visible, candidate)
					if value < lowest:
						lowest = value
						index = candidate
				score = 2.8 - lowest * 0.65 - (1.3 if visible.gold < 110 else 0.0)
			"salvage":
				var reaches_relic: bool = visible.gold < 110 and visible.gold + choice.reward.gold >= 110
				score = 0.1 * (visible.deck.size() - 10) + (2.4 if reaches_relic else 0.0) - 1.0
				if visible.deck.has(choice.reward.card):
					score -= 1.3
			"reforge":
				index = upgrade(visible, choice.indices)
				score = _upgrade_gain(visible, index) * 1.32 - choice.cost.hp * (0.63 if visible.hp < 38 else 0.18)
			"quench":
				score = choice.reward.heal * (0.53 if visible.hp <= 42 else 0.25) - choice.cost.gold * 0.075
			"unseal":
				var relic_value := _guild_relic_value(choice.reward.relic, visible)
				var hp_loss := maxi(0, visible.hp - (visible.maxHp - choice.cost.max_hp))
				score = (4.8 if relic_value == INF else relic_value) - hp_loss * 0.38 \
					- (2.8 if visible.maxHp > 53 else 4.4)
			"buy_potion":
				score = potion_value(choice.reward.potion, visible) - choice.cost.gold * 0.12
			"buy":
				var relic_value := _guild_relic_value(choice.reward.relic, visible)
				var coin_value := 0.06 if visible.gold - choice.cost.gold >= 55 else 0.082
				score = (5.4 if relic_value == INF else relic_value) - choice.cost.gold * coin_value
			"sell":
				var lowest := INF
				for candidate in choice.indices:
					var value := _event_card_value(visible.deck[candidate], visible)
					if value < lowest:
						lowest = value
						index = candidate
				var coin_value := 0.16 if visible.gold < 65 else 0.10
				score = choice.reward.gold * coin_value + maxf(0, visible.deck.size() - 14) * 0.16 - lowest * 0.88 \
					+ choice.reward.heal * (0.58 if visible.hp <= 42 else 0.28)
			"cool":
				var lowest := INF
				for candidate in choice.indices:
					var value := potion_value(visible.potions[candidate], visible)
					if value < lowest:
						lowest = value
						index = candidate
				score = choice.reward.heal * (0.75 if visible.hp < 36 else 0.46) - lowest
			"bank":
				var hp_value := 0.18 if visible.hp > visible.maxHp * 0.72 else 0.61
				score = choice.reward.max_hp * 0.72 - choice.cost.hp * hp_value
			"soak":
				score = choice.reward.heal * (0.73 if visible.hp <= 42 else 0.38) - choice.cost.gold * 0.12
			"copy":
				var highest := -INF
				for candidate in choice.indices:
					var value := _event_card_value(visible.deck[candidate], visible)
					if value > highest:
						highest = value
						index = candidate
				var hp_value := 0.2 if visible.hp >= 43 else 0.57
				score = highest - choice.cost.hp * hp_value - 2.3 - maxf(0, visible.deck.size() - 14) * 0.15
			"stamp":
				var value := _event_card_value(choice.reward, visible)
				var coin_value := 0.063 if visible.gold >= 100 else 0.092
				score = value - choice.cost.gold * coin_value - 2.0 - maxf(0, visible.deck.size() - 14) * 0.15
			"leave": pass
			_:
				var judged := _event_terms(choice, visible)
				score = judged.score
				index = judged.index
		if score > best_score:
			best = {"id": choice.id, "index": index}
			best_score = score
	return best

# In the last region gold is only worth keeping while the visible map still leads to a merchant or another event.
func _gold_matters(visible: Dictionary) -> bool:
	if visible.act < 2 or visible.get("current", "") == "":
		return true
	var rooms := {}
	for floor in visible.map:
		for room in floor:
			rooms[room.id] = room
	var ahead: Array = rooms[visible.current].next.duplicate()
	while not ahead.is_empty():
		var room: Dictionary = rooms[ahead.pop_back()]
		if room.kind in ["shop", "event"]:
			return true
		ahead.append_array(room.next)
	return false

# Values an event choice from its printed costs and rewards.
func _event_terms(choice: Dictionary, visible: Dictionary) -> Dictionary:
	var cost: Dictionary = choice.cost
	var reward: Dictionary = choice.reward
	var hurt: bool = visible.hp <= visible.maxHp * 0.62
	var score := 0.0
	if _gold_matters(visible):
		score = reward.get("gold", 0) * (0.1 if visible.gold < 110 else 0.06) - cost.get("gold", 0) * (0.063 if visible.gold >= 100 else 0.088)
	score += reward.get("heal", 0) * (0.55 if hurt else 0.28) + reward.get("max_hp", 0) * 0.6
	score -= cost.get("hp", 0) * (0.57 if hurt else 0.24) + cost.get("max_hp", 0) * 0.55
	if reward.get("relic") != null:
		var relic_value := _guild_relic_value(reward.relic, visible)
		score += 5.4 if relic_value == INF else relic_value
	if reward.get("potion") != null:
		score += potion_value(reward.potion, visible)
	if reward.get("card") != null and cards[reward.card].get("unplayable", false):
		score -= 6.0
	elif reward.get("card") != null:
		score += _event_card_value(reward, visible) - 2.0 - maxf(0, visible.deck.size() - 14) * 0.15
	if reward.has("curse"):
		score -= 4.0
	if reward.has("upgrade_random"):
		var gains: Array = range(visible.deck.size()).filter(func(slot):
			var entry: Variant = visible.deck[slot]
			return entry is String and cards[entry].has("upgrade")).map(func(slot): return _upgrade_gain(visible, slot))
		var total: float = gains.reduce(func(sum, gain): return sum + gain, 0.0)
		score += total / maxi(1, gains.size()) * mini(reward.upgrade_random, gains.size()) * 1.32
	var index := -1
	match choice.selection:
		"upgrade":
			index = upgrade(visible, choice.indices)
			score += _upgrade_gain(visible, index) * 1.32
		"copy":
			index = _event_pick(choice.indices, func(slot): return -_event_card_value(visible.deck[slot], visible))
			score += _event_card_value(visible.deck[index], visible) - 2.3 - maxf(0, visible.deck.size() - 14) * 0.15
		"sell":
			index = _event_pick(choice.indices, func(slot): return _event_card_value(visible.deck[slot], visible))
			score += maxf(0, visible.deck.size() - 14) * 0.16 - _event_card_value(visible.deck[index], visible) * 0.88
		"remove", "transform":
			index = _event_pick(choice.indices, func(slot): return _event_removal_value(visible.deck[slot], visible))
			var lowest := _event_removal_value(visible.deck[index], visible)
			score += 2.8 - lowest * 0.65 if choice.selection == "remove" \
				else (_typical_card_value(reward.get("upgraded", false), visible) - lowest) * 0.8
		"potion":
			index = _event_pick(choice.indices, func(slot): return potion_value(visible.potions[slot], visible))
			score -= potion_value(visible.potions[index], visible)
		"relic":
			index = _event_pick(choice.indices, func(slot): return minf(5.4, _guild_relic_value(visible.relics[slot], visible)))
			score -= minf(5.4, _guild_relic_value(visible.relics[index], visible)) + 0.4
	return {"score": score, "index": index}

func _event_pick(slots: Array, value: Callable) -> int:
	var best := -1
	var lowest := INF
	for slot in slots:
		var found: float = value.call(slot)
		if found < lowest:
			lowest = found
			best = slot
	return best

func _event_removal_value(entry: Variant, visible: Dictionary) -> float:
	var id: String = entry if entry is String else entry.card
	return -6.0 if cards[id].get("unplayable", false) else _event_card_value(entry, visible)

# The average card a character can draft stands in for a change whose result is hidden.
func _typical_card_value(upgraded: bool, visible: Dictionary) -> float:
	var total := 0.0
	var count := 0
	for id in cards:
		if cards[id].get("character", "bellkeeper") == visible.character and cards[id].type in ["attack", "skill", "power"] \
				and not cards[id].get("combat_only", false):
			total += _event_card_value({"card": id, "upgraded": upgraded and cards[id].has("upgrade")}, visible)
			count += 1
	return total / maxi(1, count)

func _event_card_value(entry: Variant, visible: Dictionary) -> float:
	var id: String = entry if entry is String else entry.card
	var value := card_value(id, visible)
	if entry is Dictionary and entry.get("upgraded", false):
		var original: Dictionary = cards[id]
		var upgraded := original.merged(original.upgrade, true)
		value += _value(upgraded, upgraded.effects, visible) - _value(original, original.effects, visible)
	return value

# The best of the relics an elite or strongbox offers.
func relic_pick(offered: Array, visible: Dictionary) -> String:
	var best: String = offered[0]
	for id in offered:
		if _guild_relic_value(id, visible) > _guild_relic_value(best, visible):
			best = id
	return best

# A rare card from a beaten boss, or "" for none.
func boss_card(offered: Array, visible: Dictionary) -> String:
	var pick := reward(visible, offered)
	return "" if pick == "skip" else pick

# The gift at the gate: health first, then a relic or a rare card.
func gift(offered: Array, _visible: Dictionary) -> String:
	for id in ["keepsake", "rare", "vigor", "pruning", "purse", "whetstone", "belt"]:
		if offered.any(func(entry): return entry.id == id):
			return id
	return offered[0].id

func _guild_relic_value(id: String, visible: Dictionary) -> float:
	match id:
		"engraversLens":
			var upgraded: bool = visible.deck.any(func(entry): return entry is Dictionary and entry.get("upgraded", false))
			return 4.8 if upgraded else 2.0
		"nightGlass":
			var retained: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(5.1, retained * 1.6 + (2.3 if retained > 0 else 0.0))
		"wickCoil":
			return 4.6 if visible.potions.any(func(potion): return potion != null) else 2.5
		"fractureGauge", "routStandard":
			return 4.0
		"thirdBell":
			return 5.1
		"leadSounding":
			return 5.0
		"tarnishedPin":
			return 4.6
		"tallyWheel":
			return 4.4
		"breachWedge":
			return 3.6
		"emberBead":
			var powers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].type == "power").size()
			return minf(5.2, 1.5 + powers * 1.8)
		"corkFloat":
			return 4.0 if visible.potions.any(func(potion): return potion != null) else 2.6
		"ropewalkKnot":
			return 4.3
		"sextonsCoin":
			return 4.5 if visible.hp < visible.maxHp - 10 else 3.6
		"fourthChime":
			return 4.2
		"brassThimble":
			return 5.0
		"sootLantern":
			return 4.6
		"mendedBellrope":
			return 4.0 if visible.hp < visible.maxHp - 8 else 3.0
		"gaffersGlove":
			return 4.2
		"tinderPouch":
			return 4.8
		"fogHorn":
			return 3.8
		"cinderTongs":
			return 3.4
		"tatteredPennant":
			return 3.6
		"pilgrimsCandle":
			return 4.0
		"saltedLedger":
			return 4.8
		"keelPlank":
			return 4.0
		"gallowsChalk":
			return 3.8
		"chimeworkSpring":
			var powers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].type == "power").size()
			return minf(4.6, 1.4 + powers * 1.6)
		"rivetPouch":
			return 4.4
		"ashCirclet":
			return 4.0
		"lanternWick":
			var retains: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(4.2, 1.4 + retains * 1.2)
		"harborBell":
			return 3.6
		"tallowSeal":
			return 4.2
		"mooringHook":
			return 3.9 if visible.potions.any(func(potion): return potion != null) else 2.6
		"tideQuill":
			var upgrades: int = visible.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()
			return minf(4.0, 1.4 + upgrades * 0.8)
		"slateCharm":
			return 4.0
		"wickTrimmer":
			var exhausts: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("exhaust", false)).size()
			return minf(4.0, 1.6 + exhausts * 1.0)
		"lampOil":
			return 3.8
		"lamplightersPole":
			return 4.2
		"oilcloth":
			return 4.0
		"soapstone":
			return 4.4
		"chainLink":
			return 4.0
		"mapPin":
			return 3.8
		"tallyStick":
			return 4.4
		"brineJar":
			return 4.0
		"surveyorsRope":
			return 3.8
		"driftGlass":
			return 4.1 if visible.potions.any(func(potion): return potion != null) else 2.8
		"sternLamp":
			return 4.0
		"ropeLadder":
			var powers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].type == "power").size()
			return minf(4.0, 1.4 + powers * 1.4)
		"riverStone":
			return 3.8
		"ferrymansLantern":
			var retains: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(4.0, 1.4 + retains * 1.2)
		"eelskin":
			var upgrades: int = visible.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()
			return minf(4.4, 1.6 + upgrades * 0.9)
		"lockKeeper":
			return 4.2
		"oarlock":
			return 4.2
		"cinderAnvil":
			var exhausts: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("exhaust", false)).size()
			return minf(4.2, 1.6 + exhausts * 1.0)
		"hymnBook":
			return 4.4
		"tollRope":
			return 4.4
		"barnacle":
			return 3.8
		"weirStone":
			return 4.0
		"raggedBanner":
			return 3.8
		"bankedEmber":
			return 3.8
		"breakwaterBell", "harborLog", "unbowedCrest", "answeringHammer", "openedGuard", "seasonedPlanks":
			# Flat values: every deck starts with enough Block to stop a light enemy turn.
			return {"breakwaterBell": 3.9, "harborLog": 4.0, "unbowedCrest": 3.9, "answeringHammer": 4.0,
				"openedGuard": 3.9, "seasonedPlanks": 3.8}[id]
		"beadAbacus": return 4.0
		"waterClock": return 4.1
		"strikersCount", "knottedCord", "ashPips", "scoredTablet":
			# Worth more the larger the share of the deck it counts.
			var counted := 0
			for entry in visible.deck:
				var card: Dictionary = cards[entry if entry is String else entry.card]
				match id:
					"strikersCount": counted += int(card.type == "attack")
					"knottedCord": counted += int(card.type == "skill")
					"ashPips": counted += int(card.get("exhaust", false))
					"scoredTablet": counted += int(entry is Dictionary and entry.get("upgraded", false))
			return 3.2 + 1.8 * counted / maxf(1.0, visible.deck.size())
		"crackedTongue", "furnaceRoll", "cinderApron", "slowKiln", "annealingFork", "crucibleLid", "silkBobbin", "wingDust", "twinSpool", "starChart", "foldedAlmanac", "secondSight":
			# Built around the character's own mechanic, so every deck of that character uses them.
			return {"crackedTongue": 4.2, "furnaceRoll": 4.0, "cinderApron": 4.2, "slowKiln": 4.6, "annealingFork": 4.2,
				"crucibleLid": 4.0, "silkBobbin": 4.4, "wingDust": 4.3, "twinSpool": 4.2, "starChart": 4.4,
				"foldedAlmanac": 4.2, "secondSight": 4.0}[id]
		"stoutThread": return 4.8
		"sealedPurse": return 3.2
		"grindersGift": return 4.9
		"deepSash": return 4.0 - visible.act * 0.4
		"crateOfVials": return 2.4 + 1.1 * mini(2, visible.potions.count(null))
		"warmLadle": return 2.0 + mini(24, visible.maxHp - visible.hp) * 0.13
		"tollPurse", "roadsideCairn", "beddingRoll", "whetstoneKit", "pilgrimsFlask", "bountyLedger":
			# These pay out over the rooms still ahead, so they fade as the campaign runs down.
			return {"tollPurse": 4.0, "roadsideCairn": 3.8, "beddingRoll": 4.1, "whetstoneKit": 4.0,
				"pilgrimsFlask": 4.6, "bountyLedger": 4.0}[id] - visible.act * 0.6
		"liningPocket", "secondBellows", "openPalm", "emptyScabbard", "lastEmber", "quietTithe":
			# Cheap cards reach a fourth play sooner.
			var cheap := 0
			for entry in visible.deck:
				var cost = cards[entry if entry is String else entry.card].cost
				cheap += int(cost is int and cost <= 0)
			return {"liningPocket": 3.9, "secondBellows": 4.0, "openPalm": 3.7, "emptyScabbard": 3.9,
				"lastEmber": 4.0, "quietTithe": 3.4}[id] + minf(cheap * 0.12, 0.6)
		"hushWeight", "dampingCloth", "rivalsMark", "steadyHand", "challengeCoin", "mendersThread":
			# Elites and bosses that scale make these count most in the fights that matter.
			return {"hushWeight": 3.9, "dampingCloth": 3.9, "rivalsMark": 4.1, "steadyHand": 3.7,
				"challengeCoin": 4.2, "mendersThread": 3.6}[id]
		"saltWard", "thornCollar", "leadLining", "spiteThorn", "bitterRoot", "gallStone":
			# Most fights include a debuffing enemy sooner or later.
			return {"saltWard": 3.8, "thornCollar": 4.3, "leadLining": 3.6, "spiteThorn": 3.8,
				"bitterRoot": 3.5, "gallStone": 3.8}[id]
		"lastCandle", "splintedShield", "bloodOath", "hollowBell", "rustedNail", "tarCloak":
			# Insurance for long or close fights; worth a little more once the campaign has drawn blood.
			var brink_base: float = {"lastCandle": 3.8, "splintedShield": 3.6, "bloodOath": 3.8,
				"hollowBell": 3.6, "rustedNail": 3.6, "tarCloak": 3.6}[id]
			return brink_base + (0.3 if visible.hp * 2 <= visible.maxHp else 0.0)
		"deckhandsGlove", "turnstone", "millwheel", "spindle", "siltSieve", "loomShuttle":
			# A first reshuffle comes sooner in a thin deck.
			var base: float = {"deckhandsGlove": 4.0, "turnstone": 4.2, "millwheel": 3.8, "spindle": 4.0,
				"siltSieve": 3.8, "loomShuttle": 3.4}[id]
			return base + clampf((18 - visible.deck.size()) * 0.05, -0.6, 0.4)
		"misersPurse":
			return 3.8
		"slackTide":
			return 3.6
		"grudgeKnot":
			return 4.0
		"bruiseSalve":
			return 3.8
		"shellPlate":
			return 3.8
		"hearthBrick":
			var powers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].type == "power").size()
			return minf(3.6, 1.2 + powers * 1.2)
		"patienceStone":
			var retains: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(4.0, 1.4 + retains * 1.2)
		"watchGlass":
			return 4.0
		"salveCork":
			return 3.6 if visible.potions.any(func(potion): return potion != null) else 2.4
		"burnisher":
			var upgrades: int = visible.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()
			return minf(4.2, 1.6 + upgrades * 0.9)
		"salvageHook":
			var upgrades: int = visible.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()
			return minf(4.2, 1.6 + upgrades * 0.9)
		# The Kindred relics (version 127), each built on its character's own plan.
		"echoClapper", "splinterQuiver", "tollingHammer", "shardstormLens", "overheatedCore", "mirrorKiln", \
				"silkLoom", "carrionBloom", "chrysalisPin", "candleStub", "tallowCrown", "eclipseGlass":
			return {"echoClapper": 4.2, "splinterQuiver": 4.4, "tollingHammer": 4.3, "shardstormLens": 4.5,
				"overheatedCore": 4.2, "mirrorKiln": 4.2, "silkLoom": 4.3, "carrionBloom": 4.2, "chrysalisPin": 4.3,
				"candleStub": 4.4, "tallowCrown": 4.3, "eclipseGlass": 4.2}[id]
		# The Wayside relics (version 126).
		"pruningKnife", "twinMold", "sappersRing", "overchargeCoil", "crowbar":
			return 4.6
		"peddlersScale", "smithsApron", "trophyHook", "tinkersBundle", "notchedBelt", "victorsMantle", "fourthWatchQuilt", \
				"spiteLens", "stoicMask", "ashPillow":
			return 4.1
		"merchantsSatchel", "storytellersCoin", "bandolierOfSpoils", "heirloomThread", "reaversHook", "breakersWhet", \
				"alchemistsWhet", "pinfeatherCharm":
			return 3.7
		"steadyDrip":
			var drippers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].effects.any(func(effect):
					return effect.get("status", "") == "poison" or effect.get("key", "") == "poison")).size()
			return minf(4.6, 1.6 + drippers * 0.7)
		# The Lantern relics (version 125).
		"secondShadow", "whetstoneRing", "morningWhetstone", "magpieHook", "dinnerGong", "spinningTop":
			return 4.6
		"crackedLoupe", "glassKnuckles", "quiltedVest", "smithsTongs", "secondHelping", "siestaBell", "pyreClock", \
				"lullChime", "doubledSeal", "countingSheep", "stunningWeight", "ironwoodSplint":
			return 4.1
		"spitefulNeedle", "breakersDue", "unbrokenSeal", "pallCloth", "gildedStencil", "scribesBead", "siegeLedger", \
				"giltEcho", "saversQuilt", "quickwaterCharm", "temperingOil", "sootStencil":
			return 3.7
		"poppyStopper":
			return 4.0 if visible.potions.any(func(potion): return potion != null) else 3.0
		"spillway", "emberHeart":
			return 3.0
		"numbingNet":
			var poisoners: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].effects.any(func(effect):
					return effect.get("status", "") == "poison" or effect.get("key", "") == "poison")).size()
			return minf(4.4, 1.8 + poisoners * 0.6)
		"cinderWhet":
			var exhausting: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("exhaust", false)).size()
			return minf(4.4, 2.0 + exhausting * 0.6)
		"steepingJar":
			var retains: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(4.2, 1.4 + retains * 0.9)
		# The Ballast relics (version 124).
		"ballastKeel", "mourningVeil", "nightcap", "morningCoin", "changelingBead", "envyGauge":
			return 4.6
		"undertowCharm", "grievanceLedger", "shufflersGlove", "latePost", "tracingPaper", "tideTable", "cascadeGear", \
				"coiledSpring", "laurelPin", "signetMold":
			return 4.1
		"tarnishedHalo", "countingLantern", "graveLantern", "braceBell", "turnkey", "spiteNail", "masonsChisel", \
				"rampartHorn", "thornbackShell", "riffleCard", "twinEngraving", "ashCenser":
			return 3.7
		"hourglassStopper":
			return 4.0 if visible.potions.any(func(potion): return potion != null) else 3.0
		"fulcrumWeight":
			return 3.2
		"cinderPollen":
			var burners: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].effects.any(func(effect):
					return effect.get("status", "") in ["poison", "scorch"] or effect.get("key", "") in ["poison", "scorch"])).size()
			return minf(4.4, 2.0 + burners * 0.6)
		"kilnMouth", "patientSpool", "emberLocket":
			var exhausting: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("exhaust", false)).size()
			return minf(4.4, 2.0 + exhausting * 0.6)
		"waxStamp", "heldBreath":
			var keys: int = visible.deck.filter(func(entry):
				var card: Dictionary = cards[entry if entry is String else entry.card]
				return card.type == "power" or card.get("retain", false)).size()
			return minf(4.2, 1.6 + keys * 0.9)
		# The clockwork relics (version 123).
		"shepherdsCrook", "resonanceFork", "plumbLine", "slowFuse", "stoppedClock":
			return 4.8
		"twiceBrewedCork":
			return 4.6 if visible.potions.any(func(potion): return potion != null) else 3.4
		"invertedPrism":
			var costly: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].effects.any(func(effect): return effect.kind == "selfLoss")).size()
			return minf(4.6, 1.8 + costly * 1.2)
		"grudgeMirror", "weathervane", "gildedPendulum", "tickMetronome", "glassLung":
			return 4.4
		"borrowedHour", "mirrorShard", "promissoryNote", "kinshipKnot", "quicksilverThimble", "dogEaredCalendar":
			return 4.2
		"overflowValve", "amberLocket", "lullabyBox", "mendingHourglass", "leechClasp", "turncoatMask", "pryBar", \
				"capturedSquall", "encoreRibbon", "risingSpur", "gleanersNeedle", "twoFacedCoin", "pickpocketsGlove":
			return 3.9
		"flintKiss":
			var powers: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].type == "power").size()
			return minf(4.0, 1.4 + powers * 1.2)
		"pressedFlower":
			var retains: int = visible.deck.filter(func(entry):
				return cards[entry if entry is String else entry.card].get("retain", false)).size()
			return minf(4.0, 1.4 + retains * 1.2)
		"lyePouch":
			return 3.2
	return INF

# Which boss relic to take. The plain bot takes the first one offered.
func boss_relic_pick(_choices: Array) -> int:
	return 0

# Healthy runs take the bargain; hurt ones recover first. Only the visible offer and HP matter.
func boss_reward(visible: Dictionary, offers: Dictionary) -> String:
	if offers.has("bargain") and visible.hp * 10 >= visible.maxHp * 6:
		match offers.bargain:
			"glassHeart":
				if visible.maxHp >= 54:
					return "bargain"
			"hungryGrindstone":
				if visible.gold <= 120:
					return "bargain"
			"twinnedSoul":
				if visible.maxHp >= 56:
					return "bargain"
			"hermitsLantern":
				if visible.gold <= 140:
					return "bargain"
			_:
				return "bargain"
	return "heal" if offers.heal >= 8 else "cache"

func potion_value(id: String, visible: Dictionary) -> float:
	match id:
		"emberTonic": return 5.1 if visible.hp < visible.maxHp - 12 else 3.5
		"wardglass": return 4.5 if visible.hp <= 36 else 3.7
		"sparkVial": return 4.6
		"cinderSalts": return 4.9 if visible.act < 2 else 4.1
		"brassleafCordial": return 4.3
		"glassrootTonic": return 4.2 if visible.act >= 1 else 3.6
		"hushExtract": return 4.7 if visible.hp <= 36 else 3.9
		"seambreakSolvent": return 4.2 if visible.act != 1 else 3.5
		"verdigrisOil": return 4.1
		"smokeVial": return 4.6 if visible.hp <= 36 else 4.0
		"tarnishDraught": return 4.3
		"ironwoodSap": return 4.4
		"quickwickOil": return 4.0
		"brineFlask": return 4.6 if visible.hp <= 36 else 3.8
		"scorchPowder": return 4.5 if visible.act < 2 else 4.0
		"thunderJar": return 4.6 if visible.act < 2 else 4.1
		"copperTincture": return 4.2
		"dawnmilk": return 5.2 if visible.hp < visible.maxHp - 14 else 3.8
		"leechSalve": return 4.0
		"rustBloom": return 4.2
		"ironrootTea": return 4.6
		"rattlingBomb": return 5.0 if visible.act < 2 else 4.4
		"shellwax": return 4.6 if visible.hp <= 36 else 4.0
		"quietInk": return 4.4
		"bitterNettle": return 4.3
		"hearthsalt": return 4.6 if visible.hp < visible.maxHp - 8 else 4.0
		"cracklewine": return 4.2
		"pewterDraught": return 4.7 if visible.hp <= 36 else 3.9
		"emberwine": return 4.5
		"bellowsTonic": return 4.3
		"glassflyVenom": return 4.1
		"ashenPhial": return 4.1
		"wardensBalm": return 5.0 if visible.hp < visible.maxHp - 12 else 3.8
		"brokenSeal": return 4.1 if visible.act != 1 else 3.6
		"fogInk": return 4.0
		"bottledYesterday": return 4.6
		"echoDraught": return 4.4
		"shatterglassTonic": return 3.8
		"lullabySyrup": return 5.0 if visible.hp <= 36 else 4.5
		"leechLacquer": return 4.3
		"hourglassSand": return 4.6 if visible.hp <= 36 else 4.0
		"ladderTonic": return 4.4
		"turnaboutTonic": return 3.7
		"tradeWinds": return 3.4
		"mimicWine": return 4.4
		"rotBloom": return 3.6
		"plumbShot": return 4.9 if visible.act < 2 else 4.4
		"kindlingJar": return 4.5
		"creditBrandy": return 4.3
		"quicksilver": return 4.6
		"amberSyrup": return 4.0
		"lyeWash": return 3.6
		"bellSalts": return 4.6 if visible.act < 2 else 4.2
		"encoreTea": return 4.5 if visible.hp <= 36 else 3.9
		"bloodTithe": return 4.2
		"glassblowersBreath": return 4.3
		"copperFilings": return 4.2
		"bottledStorm": return 4.6
		"lostAndFound": return 3.9
		"spiteDraught": return 4.3
		"secondWind": return 5.0 if visible.hp <= 36 else 4.4
		"rhythmOil": return 4.3
		"kinshipSalts": return 4.3
		"spareHand": return 4.3
		"doublingDram": return 4.0
		"pactOfAsh": return 4.2
		"patienceTea": return 4.3
		"breakerOil": return 3.9
		"smellingSalts": return 4.5
		"slowBalm": return 4.4 if visible.hp <= 36 else 4.0
	return 0.0

func shop(visible: Dictionary, offers: Dictionary) -> Dictionary:
	if offers.get("transactions_left", 1) == 0:
		return {}
	var relic: Variant = offers.get("relic")
	var relic_index := -1
	for index in range(offers.get("relics", []).size()):
		var ware: Variant = offers.relics[index]
		if ware != null and visible.gold >= ware.price \
				and (relic == null or _guild_relic_value(ware.id, visible) > _guild_relic_value(relic.id, visible)):
			relic = ware
			relic_index = index
	var relic_value := _guild_relic_value(relic.id, visible) if relic != null and visible.gold >= relic.price else -INF
	if relic_value == INF:
		return {"action": "buy_relic", "index": relic_index}
	if visible.hp <= 36 and null in visible.potions:
		for index in range(offers.potions.size()):
			var potion: Variant = offers.potions[index]
			if potion != null and potion.id != "sparkVial" and visible.gold >= potion.price:
				return {"action": "buy_potion", "index": index}
	var best_index := -1
	var best_value := 3.5
	for index in range(offers.cards.size()):
		var offer: Variant = offers.cards[index]
		if offer == null or visible.gold < offer.price:
			continue
		var value: float = card_value(offer.id, visible) - (offer.price - 45) * 0.025
		if value > best_value:
			best_index = index
			best_value = value
	if relic_value >= best_value:
		return {"action": "buy_relic", "index": relic_index}
	if null in visible.potions:
		var potion_index := -1
		var potion_score := best_value
		for index in range(offers.potions.size()):
			var potion: Variant = offers.potions[index]
			if potion == null or potion.id in ["emberTonic", "wardglass", "sparkVial"] or visible.gold < potion.price:
				continue
			var value: float = potion_value(potion.id, visible) - (potion.price - 35) * 0.025
			if value > potion_score:
				potion_score = value
				potion_index = index
		if potion_index >= 0:
			return {"action": "buy_potion", "index": potion_index}
	if best_index >= 0:
		return {"action": "buy_card", "index": best_index}
	if visible.deck.size() >= 12 and visible.gold >= offers.remove_cost:
		var basic_attack: String = Characters.profile(visible.character).starter_basics[0]
		for index in offers.removable_indices:
			var entry: Variant = visible.deck[index]
			if entry is String and entry == basic_attack:
				return {"action": "remove", "index": index}
	return {}

# --- The Glasswright's Crucible --------------------------------------------------------------------
func _crucible_cards(deck: Array, plan: String) -> int:
	return _card_ids(deck).filter(func(id): return plan in _crucible_plans(cards[id])).size()

func _crucible_value(effect: Dictionary, visible: Dictionary, defensive: float) -> float:
	var amount: int = effect.amount
	var melt := _crucible_cards(visible.deck, "melt")
	var stain := _crucible_cards(visible.deck, "stain")
	var master := _crucible_cards(visible.deck, "master")
	# The chance the furnace holds a given tint when the card is played.
	var tinted := minf(0.7, 0.3 + stain * 0.05)
	match effect.op:
		"heat":
			# Heat is worth most when the deck's spenders want more than it makes.
			var flow := _heat_flow(visible.deck)
			return amount * (0.3 + 1.4 * clampf(flow.y / maxf(1.0, flow.x), 0.0, 1.0))
		"attack":
			var bonus: float = effect.get("bonus", 0) * tinted if effect.has("tint") else 0.0
			var fused: float = (int(effect.fused) - amount) * minf(0.5, 0.2 + master * 0.04) if effect.has("fused") else 0.0
			return (amount + bonus + fused) * effect.get("hits", 1) * 0.56
		"block":
			var bonus: float = effect.get("bonus", 0) * tinted if effect.has("tint") else 0.0
			var fused: float = (int(effect.fused) - amount) * minf(0.5, 0.2 + master * 0.04) if effect.has("fused") else 0.0
			return (amount + bonus + fused) * defensive
		"if_fused":
			return _effect_value(effect.effects, visible) * minf(0.5, 0.2 + master * 0.04)
		"if_tint":
			return _effect_value(effect.effects, visible) * tinted
		"cool":
			# Every basic adds Heat, but spenders share it.
			var flow := _heat_flow(visible.deck)
			return _effect_value(effect.effects, visible) * clampf(flow.x / (flow.y + amount), 0.2, 0.95) - 0.2
		"fuse_free":
			return 1.3
		"fuse_more":
			return 1.6 + minf(2.0, master * 0.3)
		"mod":
			match effect.mod:
				"tempered": return 4.0 + minf(3.0, master * 0.45)
				"deep": return 4.5 + minf(3.0, stain * 0.45)
				"oculus": return 6.0 + minf(4.0, stain * 0.6)
				"magnum": return 5.0 + minf(4.0, master * 0.6)
				# Venting needs Heat that the deck does not spend first.
				"annealed": return 1.5 + minf(5.0, _crucible_stokers(visible.deck) * 0.9)
				"heart": return 1.5 + minf(4.0, _crucible_stokers(visible.deck) * 0.7)
				"glow": return 1.5 + minf(4.0, _crucible_stokers(visible.deck) * 0.7)
				"coals": return amount * (2.0 + minf(1.0, melt * 0.12))
			return 1.0
		"attack_fuses":
			return (amount + effect.bonus * (1.0 + minf(1.5, master * 0.25))) * 0.56
		"attack_tints":
			return (amount + effect.bonus * (0.9 + minf(1.5, stain * 0.15))) * 0.56
		"area_seen":
			return amount + effect.bonus * (1.0 + minf(1.5, stain * 0.2))
		"turn_tint":
			return 1.0 + minf(2.0, stain * 0.3)
		"block_heat":
			return (amount + effect.get("bonus", 1) * _stored_heat(visible.deck)) * defensive
		"attack_heat":
			return (amount + effect.bonus * _stored_heat(visible.deck)) * 0.56
		"fuse_hand":
			return 3.0 + minf(3.0, master * 0.4)
	return 0.0

# The Heat a deck makes and spends per pass through it, as (made, spent).
func _heat_flow(deck: Array) -> Vector2:
	var flow := Vector2(2.0, 0.0)
	for id in _card_ids(deck):
		for effect in cards[id].effects:
			if effect.kind != "crucible":
				continue
			match effect.op:
				"heat": flow.x += effect.amount
				"mod": flow.x += 4.0 * int(effect.mod == "coals") * effect.amount
				"cool": flow.y += effect.amount
				"block_heat", "attack_heat": flow.y += 4.0
	return flow

# The Heat a Heat-emptying card typically finds.
func _stored_heat(deck: Array) -> float:
	var flow := _heat_flow(deck)
	return clampf(5.0 * flow.x / (flow.y + 5.0), 1.5, 7.0)

# Drafted cards that add Heat.
func _crucible_stokers(deck: Array) -> int:
	return _card_ids(deck).filter(func(id): return cards[id].get("rarity") != "basic" \
		and cards[id].effects.any(func(effect): return effect.kind == "crucible" and (effect.op == "heat" or effect.get("mod") == "coals"))).size()

# Which of the Crucible's three themes a card serves: big fused cards, the furnace's tint, or Heat.
func _crucible_plans(card: Dictionary) -> Array:
	if not card.get("crucible", false) or card.get("rarity") == "basic":
		return []
	var found := []
	for effect in card.effects:
		if effect.kind != "crucible":
			continue
		var plans := []
		if effect.op in ["fuse_more", "fuse_hand"]:
			# More Fuses mean more fused cards and more tints.
			plans = ["master", "stain"]
		elif effect.has("fused") or effect.op in ["if_fused", "fuse_free", "attack_fuses"]:
			plans = ["master"]
		elif effect.has("tint") or effect.op in ["attack_tints", "area_seen", "turn_tint"]:
			plans = ["stain"]
		elif effect.op in ["heat", "block_heat", "attack_heat"]:
			# A small Heat spend fits any deck, since every basic adds Heat; stoking and emptying it is a plan.
			plans = ["melt"]
		elif effect.op == "mod":
			plans = [{"tempered": "master", "magnum": "master", "deep": "stain", "oculus": "stain"}.get(effect.mod, "melt")]
		for plan in plans:
			if plan not in found:
				found.append(plan)
	return found
# --- The Starreader's Orrery (version 136) -------------------------------------------------------

const ORRERY_PLAN_OPS := {
	"eclipse": ["align", "eclipse_more"],
	"navigator": ["steady", "return_top", "sink", "take", "free_reorder", "free_reach"],
	"astrologer": ["wild", "seek", "finish"],
}
const ORRERY_PLAN_WHEN := {"shown_cost": "eclipse", "matched": "eclipse", "eclipsed": "eclipse", "from_orrery": "navigator",
	"starred": "astrologer"}
const ORRERY_PLAN_MODS := {"umbra": "eclipse", "total": "eclipse", "black_sun": "eclipse", "astrolabe": "navigator",
	"far_sight": "navigator", "atlas": "astrologer", "zodiac": "astrologer"}

# Which of the Orrery's three themes a card serves: matching costs, playing from the Orrery, or Constellations.
func _orrery_plans(card: Dictionary) -> Array:
	if not card.get("orrery", false):
		return []
	var found := []
	for effect in card.effects:
		if effect.kind != "orrery":
			continue
		var plan := ""
		for named in ORRERY_PLAN_OPS:
			if effect.op in ORRERY_PLAN_OPS[named]:
				plan = named
		if effect.has("when"):
			plan = ORRERY_PLAN_WHEN.get(effect.when, plan)
		if effect.op == "attack_per":
			plan = "eclipse" if effect.per == "match" else "astrologer"
		if effect.op == "mod":
			plan = ORRERY_PLAN_MODS.get(effect.mod, plan)
		if not plan.is_empty() and plan not in found:
			found.append(plan)
	return found

func _orrery_cards(deck: Array, plan: String) -> int:
	return _card_ids(deck).filter(func(id): return plan in _orrery_plans(cards[id])).size()

# The chance that three cards from the deck share a cost, and how many of three match the first.
func _cost_spread(deck: Array) -> Dictionary:
	var counts := {}
	var ids := _card_ids(deck)
	for id in ids:
		counts[int(cards[id].cost)] = counts.get(int(cards[id].cost), 0) + 1
	var total := maxf(1.0, ids.size())
	var all_three := 0.0
	var pairs := 0.0
	for cost in counts:
		var share: float = counts[cost] / total
		all_three += share * share * share
		pairs += share * share
	return {"matched": all_three, "matches": 1.0 + 2.0 * pairs}

func _orrery_chance(when: String, visible: Dictionary) -> float:
	match when:
		"shown_cost":
			return 0.85
		"matched":
			return clampf(_cost_spread(visible.deck).matched, 0.1, 0.9)
		"eclipsed":
			return 0.6 + minf(0.25, _orrery_cards(visible.deck, "eclipse") * 0.05)
		"from_orrery":
			return minf(0.75, 0.2 + _orrery_cards(visible.deck, "navigator") * 0.08)
		"starred":
			return 0.65 + minf(0.25, _orrery_cards(visible.deck, "astrologer") * 0.05)
	return 0.0

func _orrery_value(effect: Dictionary, visible: Dictionary, defensive: float) -> float:
	var amount: int = effect.amount
	var eclipse := _orrery_cards(visible.deck, "eclipse")
	var navigator := _orrery_cards(visible.deck, "navigator")
	var astrologer := _orrery_cards(visible.deck, "astrologer")
	match effect.op:
		"attack", "block", "area":
			var expected: float = amount + effect.get("bonus", 0) * _orrery_chance(effect.get("when", ""), visible)
			var rate: float = {"attack": 0.56 * effect.get("hits", 1), "block": defensive, "area": 1.0}[effect.op]
			return expected * rate
		"attack_per":
			if effect.per == "match":
				return amount * _cost_spread(visible.deck).matches * 0.56
			return (amount + effect.bonus * 1.3) * 0.56
		"if":
			return _effect_value(effect.effects, visible) * _orrery_chance(effect.when, visible)
		"steady":
			return 0.8
		"return_top":
			return 2.0
		"wild":
			return 1.0 + minf(1.5, astrologer * 0.25)
		"take":
			return 1.05 * amount + (1.2 * amount if effect.get("free", false) else 0.0)
		"sink":
			return 0.2
		"free_reorder":
			return 0.3 + minf(1.0, navigator * 0.15)
		"free_reach":
			return 1.0 + minf(2.0, navigator * 0.3)
		"align":
			return 1.5 + minf(3.0, eclipse * 0.4)
		"eclipse_more":
			return 3.5 + minf(2.0, eclipse * 0.3)
		"seek":
			return 1.0 + minf(1.5, astrologer * 0.25)
		"finish":
			return 3.0 + minf(2.0, astrologer * 0.3)
		"mod":
			match effect.mod:
				"umbra": return amount * (0.3 + _cost_spread(visible.deck).matched)
				"astrolabe": return 2.5 + minf(3.0, navigator * 0.5)
				"atlas": return amount * (0.8 + minf(1.5, astrologer * 0.2))
				"total": return 4.0 + minf(4.0, eclipse * 0.6)
				"black_sun": return amount * (0.3 + minf(0.4, eclipse * 0.06))
				"far_sight": return 2.0 + minf(4.0, navigator * 0.5)
				"zodiac": return 3.0 + minf(4.0, astrologer * 0.6)
			return 1.0
	return 0.0
func _chrysalis_cards(deck: Array, plan: String) -> int:
	return _card_ids(deck).filter(func(id): return plan in _chrysalis_plans(cards[id])).size()

func _chrysalis_value(effect: Dictionary, visible: Dictionary, defensive: float) -> float:
	var amount: int = effect.amount
	match effect.op:
		"silk":
			return 1.6 * amount
		"wrap_self":
			return 1.8
		"head_start":
			return 0.8
		"age":
			return 1.2 * amount
		"hatch_oldest":
			return 1.6 + minf(2.0, _chrysalis_cards(visible.deck, "swarm") * 0.3)
		"hatch_all":
			return 3.0 + minf(4.0, _chrysalis_cards(visible.deck, "sleep") * 0.5)
		"block_wrapped":
			return (amount + effect.bonus * 1.4) * defensive
		"attack_wrapped":
			return (amount + effect.bonus * 1.4) * 0.56
		"attack_hatched":
			return (amount + effect.bonus * (2.0 + minf(4.0, _chrysalis_cards(visible.deck, "swarm") * 0.5))) * 0.56
		"if_hatched":
			return _effect_value(effect.effects, visible) * (0.35 + minf(0.4, _chrysalis_cards(visible.deck, "swarm") * 0.08))
		"if_stolen":
			return _effect_value(effect.effects, visible) * minf(0.7, 0.1 + _chrysalis_cards(visible.deck, "dream") * 0.12)
		"if_intent":
			return _effect_value(effect.effects, visible) * 0.6
		"net":
			return minf(float(amount), 12.0) * 0.45 + 1.0
		"dream":
			return 3.0
		"mod":
			var swarm := _chrysalis_cards(visible.deck, "swarm")
			var sleep := _chrysalis_cards(visible.deck, "sleep")
			var dream := _chrysalis_cards(visible.deck, "dream")
			match effect.mod:
				"restless": return 1.5 + amount * 0.8 + minf(3.0, swarm * 0.4)
				"swarm": return amount * (0.8 + minf(1.2, swarm * 0.25))
				"deep_sleep": return amount * (1.2 + minf(1.2, sleep * 0.25))
				"ghost_keep": return 1.0 + minf(2.0, sleep * 0.3)
				"feast": return 1.0 + minf(4.0, dream * 0.7)
				"long_night": return 1.5 + minf(5.0, sleep * 0.6)
				"puppeteer": return 2.5 + minf(4.0, dream * 0.6)
				"silkmother": return 4.0 + minf(3.0, (swarm + sleep) * 0.25)
				"eater": return 0.5 + minf(5.0, dream * 0.8)
			return 1.0
	return 0.0

# Which of the Chrysalis themes a card serves: Swarm hatches often, Deep Sleep waits, Dream Thief Nets.
func _chrysalis_plans(card: Dictionary) -> Array:
	if not card.get("chrysalis", false):
		return []
	var found := []
	for effect in card.effects:
		if effect.kind != "chrysalis":
			continue
		var plan := ""
		match effect.op:
			"wrap_self", "hatch_oldest", "attack_hatched", "if_hatched", "silk":
				plan = "swarm"
			"age", "block_wrapped", "attack_wrapped", "hatch_all", "head_start":
				plan = "sleep"
			"net", "if_intent", "if_stolen", "dream":
				plan = "dream"
			"mod":
				plan = {"restless": "swarm", "swarm": "swarm", "silkmother": "swarm", "deep_sleep": "sleep", "ghost_keep": "sleep",
					"long_night": "sleep"}.get(effect.mod, "dream")
		if not plan.is_empty() and plan not in found:
			found.append(plan)
	return found
