extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
# How much a Far Omen is worth in the queue beside an Omen that arrives at the next dawn.
const FAR_VALUE := 0.7
const DIRECT_ATTACKS := ["attack", "charged_attack", "backpressure", "aftertone", "sounding", "undertow", "gatefall", "hot_rivet", "slag_cast", "echo", "requiem", "leech", "detonate", "pack"]

# A one-action policy for combat probes. It reads only CombatRules.view output.
# CombatRules.preview requires the full state (including hidden draw order and
# RNG), so this policy estimates card effects from visible card definitions.
static func choose(visible: Dictionary) -> Dictionary:
	if visible.get("result") != null:
		return {}
	var enemies: Array = visible.get("enemies", [])
	var living: Array[int] = []
	for index in range(enemies.size()):
		if enemies[index].hp > 0:
			living.append(index)
	if living.is_empty():
		return {}
	if visible.get("potionsRemaining", 1) > 0:
		var brew := _apothecary_action(visible, living)
		if not brew.is_empty():
			return brew
	# A free Fuse happens at once; a paid one waits for Energy the turn would otherwise leave unspent.
	var fuse := _crucible_fuse(visible, false)
	if not fuse.is_empty():
		return fuse
	var hatch := _hatch_choice(visible)
	if not hatch.is_empty():
		return hatch
	var spindle := _spindle_wrap(visible)
	if not spindle.is_empty():
		return spindle

	var best := -1000000.0
	var action := {}
	var can_reserve := enemies.any(func(enemy): return enemy.intent != null and enemy.intent.has("reserve"))
	var hand: Array = visible.get("hand", [])
	# Unspent-Energy relics reward ending a turn with Energy left; spending the last point forfeits them.
	var bank_value := 0.0
	if _relic_ready(visible, "bankedEmber"):
		bank_value += 2.5
	if _relic_ready(visible, "misersPurse"):
		bank_value += 3.0
	if _relic_ready(visible, "slackTide"):
		bank_value += 1.5
	for card in hand:
		if card.get("unplayable", false) or card.cost > visible.energy or (card.get("x", false) and int(card.get("times", 0)) <= 0):
			continue
		var setup := 0.0
		if visible.has("last_card_type") and card.type != visible.last_card_type:
			for next in hand:
				if next.uid != card.uid and not next.get("unplayable", false) \
						and next.cost <= visible.energy - card.cost and next.effects.any(
							func(effect): return effect.kind == "follow" and Rules.follow_ready(effect.after, card.type)):
					setup = 3.0
					break
		if visible.has("turn_types"):
			setup += _pattern_order(card, hand, visible)
		setup += _peal_order(card, hand, visible) + _align_order(card, hand, visible) + _anneal_order(card, hand, visible) \
			+ _dim_order(card, hand, visible) + _fulfil_order(card, hand, visible) + _star_order(card, hand, visible)
		var targets: Array = living if card.get("target", false) else [-1]
		for target in targets:
			var score := _card_score(card, target, visible) + setup + _fault_setup(card, target, visible, living)
			if can_reserve and visible.energy > 0 and card.cost == visible.energy:
				score -= 7.0
			if bank_value > 0.0 and visible.energy > 0 and card.cost == visible.energy:
				score -= bank_value
			if score > best:
				best = score
				action = {"type": "play", "uid": card.uid}
				if target >= 0:
					action["target"] = target
	var orrery_choice := _orrery_choice(visible, living, best)
	if not orrery_choice.is_empty():
		best = orrery_choice.score
		action = orrery_choice.action
	if best > 0.4:
		return action
	var late_fuse := _crucible_fuse(visible, true)
	if not late_fuse.is_empty():
		return late_fuse
	var wrap := _wrap_choice(visible)
	if not wrap.is_empty():
		return wrap
	if visible.get("potionsRemaining", 1) == 0:
		return {"type": "end"}
	var closing := _closing_brew(visible, living)
	if not closing.is_empty():
		return closing

	var incoming := _incoming(enemies, int(visible.player.block))
	var player: Dictionary = visible.player
	var gap := maxi(0, incoming - int(player.block))
	for slot in range(visible.get("potions", []).size()):
		var potion: Variant = visible.potions[slot]
		if potion == null:
			continue
		match potion.id:
			"wardglass":
				if gap >= 7 or (gap > 0 and gap >= player.hp) \
						or _recoil(enemies, player.block + 10) > _recoil(enemies, player.block):
					return {"type": "potion", "slot": slot}
			"emberTonic":
				var missing: int = player.maxHp - player.hp
				if missing >= 8 and (player.hp <= player.maxHp - 14 or null not in visible.potions):
					return {"type": "potion", "slot": slot}
			"sparkVial":
				if can_reserve and visible.energy > 0:
					continue
				var cards_waiting := false
				for card in visible.hand:
					if not card.get("unplayable", false) and card.cost > visible.energy:
						cards_waiting = true
				if cards_waiting or (visible.energy <= 1 and visible.hand.size() < 10
						and visible.counts.draw + visible.counts.discard > 0):
					return {"type": "potion", "slot": slot}
	return {"type": "end"}

static func _apothecary_action(visible: Dictionary, living: Array[int]) -> Dictionary:
	var potions: Array = visible.potions
	if not potions.any(func(potion): return potion != null and potion.id not in ["sparkVial", "wardglass", "emberTonic"]):
		return {}
	var total_hp := 0
	for index in living:
		total_hp += int(visible.enemies[index].hp)
	var player: Dictionary = visible.player
	var gap := maxi(0, _incoming(visible.enemies, player.block) - player.block)
	var attacks: bool = visible.hand.any(func(card): return card.type == "attack" and card.cost <= visible.energy)
	# A full belt of alchemy potions spends more freely, so new finds are not wasted.
	var best := 4.0 if null not in potions and visible.has("alchemy") else 6.0
	var action := {}
	for slot in range(potions.size()):
		var potion: Variant = potions[slot]
		if potion == null:
			continue
		var score := 0.0
		var target := -1
		var brewed := _alchemy_score(potion.id, visible, living, gap, total_hp, attacks)
		if not brewed.is_empty():
			score = brewed.score
			target = brewed.get("target", -1)
		match potion.id:
			"brassleafCordial":
				if visible.energy >= 1 and visible.hand.size() <= 7 and visible.counts.draw + visible.counts.discard > 0:
					score = minf(10.0, total_hp * 0.19) + (1.5 if visible.hand.size() < 4 else 0.0)
			"glassrootTonic":
				if visible.turn <= 3 and gap > 0 and visible.hand.any(func(card): return card.cost <= visible.energy \
						and card.effects.any(func(effect): return effect.kind.begins_with("block"))):
					score = minf(11.0, total_hp * 0.22)
			"cinderSalts":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					var glaze: Dictionary = enemy.get("glaze", {})
					var damage := maxi(0, mini(7, int(enemy.get("shell", 7))) - (int(glaze.absorb) if glaze.get("layers", 0) > 0 else 0))
					var dealt := maxi(0, damage - int(enemy.block))
					score += mini(int(enemy.hp), dealt) * 0.63
					if dealt >= enemy.hp:
						score += 12.0
					elif enemy.intent.kind == "charged_attack" and damage >= enemy.block:
						score += 10.0
					elif enemy.intent.kind == "undertow":
						score += enemy.intent.amount - _undertow_at_block(enemy.intent, maxi(0, enemy.block - damage))
					elif enemy.intent.kind == "gatefall":
						score += enemy.intent.amount - _gatefall_at_health(enemy.intent, enemy.intent.gate_hp - dealt)
			"smokeVial":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					if _direct_attack(enemy.intent) and enemy.status.weak == 0 and not enemy.has("reflux"):
						score += ceili(enemy.intent.amount * 0.25) * int(enemy.intent.get("hits", 1)) * (1.0 if gap > 0 else 0.4)
						score += 1.6 if enemy.hp >= 16 else 0.0
				if gap >= player.hp and score > 0.0:
					score += 6.0
			"tarnishDraught":
				if attacks:
					for index in living:
						var enemy: Dictionary = visible.enemies[index]
						if enemy.status.vulnerable == 0 and enemy.hp >= 14 and not enemy.has("reflux"):
							score += 2.6 + mini(int(enemy.hp), 60) * 0.07
			"ironwoodSap":
				if visible.turn <= 3:
					score = minf(10.0, total_hp * 0.13)
			"quickwickOil":
				if visible.energy >= 1 and visible.hand.size() <= 6 and visible.counts.draw + visible.counts.discard > 0:
					score = minf(8.0, 3.0 + total_hp * 0.08) + (1.5 if visible.hand.size() < 4 else 0.0)
			"brineFlask":
				var missing: int = player.maxHp - player.hp
				score = mini(gap, 6) * 1.1 + mini(missing, 4) * 0.7
				if gap >= player.hp:
					score += 10.0
			"scorchPowder":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					if not enemy.has("reflux"):
						score += mini(int(enemy.hp), 10 + int(enemy.status.scorch) * 4) * 0.45 + (2.5 if enemy.hp >= 30 else 0.0)
			"thunderJar":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					var glaze: Dictionary = enemy.get("glaze", {})
					var landed := maxi(0, mini(5, int(enemy.get("shell", 5))) - (int(glaze.absorb) if glaze.get("layers", 0) > 0 else 0))
					var dealt := maxi(0, landed - int(enemy.block))
					score += mini(int(enemy.hp), dealt) * 0.63 + (12.0 if dealt >= enemy.hp else 0.0)
					if _direct_attack(enemy.intent) and enemy.status.weak == 0 and not enemy.has("reflux"):
						score += 1.2
			"copperTincture":
				if visible.hand.any(func(card): return not card.get("unplayable", false) and card.cost == visible.energy + 1):
					score = 6.4 + mini(gap, 5) * 0.4
			"dawnmilk":
				var missing: int = player.maxHp - player.hp
				if missing >= 14:
					score = 6.5 + (1.5 if missing >= 22 else 0.0)
				if gap >= player.hp and missing > 0:
					score = 13.0
			"rattlingBomb":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					var glaze: Dictionary = enemy.get("glaze", {})
					var landed := maxi(0, mini(10, int(enemy.get("shell", 10))) - (int(glaze.absorb) if glaze.get("layers", 0) > 0 else 0))
					var dealt := maxi(0, landed - int(enemy.block))
					score += mini(int(enemy.hp), dealt) * 0.63 + (12.0 if dealt >= enemy.hp else 0.0)
			"shellwax":
				if gap > 0:
					score = mini(gap, 8) * 0.9 + (2.5 if visible.turn <= 2 else 0.0)
					if gap >= player.hp:
						score += 10.0
			"quietInk":
				if visible.energy <= 1 and visible.hand.size() <= 6 and visible.counts.draw + visible.counts.discard > 0:
					score = minf(8.0, 3.5 + total_hp * 0.07)
			"hearthsalt":
				if visible.turn <= 3:
					score = minf(player.maxHp - player.hp, 6) * 0.5 + minf(total_hp * 0.06, 4.5)
			"cracklewine":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					if enemy.hp >= 14 and not enemy.has("reflux"):
						if _direct_attack(enemy.intent) and enemy.status.weak == 0:
							score += 1.4
						if attacks and enemy.status.vulnerable == 0:
							score += 2.0 + mini(int(enemy.hp), 60) * 0.05
			"pewterDraught":
				score = mini(gap, 14) * 0.65 + (10.0 if gap >= player.hp else 0.0)
			"emberwine":
				if visible.energy <= 1 and visible.hand.filter(func(card): return not card.get("unplayable", false) \
						and card.cost >= 1).size() >= 2:
					score = 6.4 + minf(total_hp * 0.03, 2.0)
			"bellowsTonic":
				if visible.turn <= 3:
					score = minf(total_hp * 0.1, 5.5) + mini(gap, 6) * 0.4
			"ashenPhial":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					if not enemy.has("reflux"):
						score += mini(int(enemy.hp), 3) * 0.45 + (2.5 if enemy.hp >= 30 else 0.0)
						if _direct_attack(enemy.intent) and enemy.status.weak == 0:
							score += 1.0
			"wardensBalm":
				var missing: int = player.maxHp - player.hp
				if missing >= 12:
					score = 6.4 + (1.0 if missing >= 20 else 0.0)
				if gap >= player.hp and missing > 0:
					score = 13.0
			"fogInk":
				if visible.hand.size() <= 6 and visible.counts.draw + visible.counts.discard > 0 and gap > 0:
					score = 5.0 + mini(gap, 4) * 0.5
			"ironrootTea":
				if visible.turn <= 3:
					score = minf(11.0, total_hp * 0.15)
			"seambreakSolvent", "hushExtract", "verdigrisOil", "leechSalve", "rustBloom", "bitterNettle",\
					"glassflyVenom", "brokenSeal":
				for index in living:
					var enemy: Dictionary = visible.enemies[index]
					var intent: Dictionary = enemy.intent
					var value := 0.0
					match potion.id:
						"seambreakSolvent":
							if intent.kind == "charged_attack" and enemy.block <= 12:
								value = 8.5 + intent.amount * intent.get("hits", 1) * 0.3
							elif attacks:
								value = mini(int(enemy.block), 12) * 0.5 + (2.7 if enemy.hp >= 14 and enemy.status.vulnerable == 0 else 0.0)
							if intent.kind == "undertow":
								value += (intent.amount - _undertow_at_block(intent, maxi(0, enemy.block - 12))) * 1.3
						"hushExtract":
							if _direct_attack(intent) and enemy.status.weak == 0 and gap > 0:
								var prevented := ceili(intent.amount * 0.25) * int(intent.get("hits", 1))
								value = mini(gap, prevented) + (4.0 if gap >= player.hp else (2.7 if enemy.hp >= 16 else 0.0))
						"leechSalve":
							if enemy.hp >= 16 and (enemy.hp >= 30 or visible.turn <= 2):
								value = minf(8.0, enemy.hp * 0.16) + mini(player.maxHp - player.hp, 3) * 0.6
						"glassflyVenom":
							if enemy.hp >= 20:
								value = minf(7.0, enemy.hp * 0.14)
								if _direct_attack(intent) and enemy.status.weak == 0 and gap > 0 and not enemy.has("reflux"):
									value += 1.5
						"brokenSeal":
							if intent.kind == "charged_attack" and enemy.block <= 20 and enemy.block > 0:
								value = 9.0 + intent.amount * intent.get("hits", 1) * 0.3
							elif attacks and enemy.block >= 12:
								value = mini(int(enemy.block), 20) * 0.45
						"bitterNettle":
							if enemy.hp >= 25:
								value = minf(9.0, (enemy.hp - enemy.status.poison) * 0.2)
						"rustBloom":
							if attacks and enemy.hp >= 20 and enemy.status.vulnerable == 0 and not enemy.has("reflux"):
								value = 3.0 + mini(int(enemy.hp), 60) * 0.08
						"verdigrisOil":
							if enemy.hp >= 16 and (enemy.hp >= 30 or enemy.block > 0 or visible.turn <= 2):
								value = minf(9.0, (enemy.hp - enemy.status.poison) * 0.24 + enemy.block * 0.12)
							if intent.kind == "gatefall":
								value += intent.amount - _gatefall_at_health(intent, intent.gate_hp - 6)
					if value > score:
						score = value
						target = index
		if score > best:
			best = score
			action = {"type": "potion", "slot": slot}
			if target >= 0:
				action["target"] = target
	return action

# Pealing bonuses count cards played this turn, so a card whose bonus is not yet met waits
# behind other affordable cards, and a card that brings a waiting bonus within reach goes first.
# How many of a Pattern's steps the latest card types already match, from its first step.
static func _pattern_progress(order: Array, played: Array) -> int:
	for count in range(mini(order.size(), played.size()), 0, -1):
		if Rules.pattern_ready(order.slice(0, count), played):
			return count
	return 0

static func _pattern_orders(card: Dictionary) -> Array:
	return card.effects.filter(func(effect): return effect.kind == "pattern").map(func(effect): return effect.order)

# Build toward a Pattern in hand, and hold a Pattern card while its Pattern can still be completed this turn.
static func _pattern_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	var played: Array = visible.turn_types
	var woven: Array = played + [card.type]
	var score := 0.0
	for next in hand:
		if next.uid == card.uid or next.get("unplayable", false) or next.cost > visible.energy - card.cost:
			continue
		for order in _pattern_orders(next):
			var before := _pattern_progress(order, played)
			var after := _pattern_progress(order, woven)
			if after == order.size():
				score = maxf(score, 3.5)
			elif after > before:
				score = maxf(score, 1.8 * after)
	for order in _pattern_orders(card):
		if Rules.pattern_ready(order, played):
			continue
		var spare: int = visible.energy - card.cost
		var helpers := hand.filter(func(other): return other.uid != card.uid and not other.get("unplayable", false) \
			and other.cost <= spare)
		if helpers.size() >= order.size() - _pattern_progress(order, played) and spare >= 0 \
				and helpers.any(func(other): return _pattern_progress(order, played + [other.type]) > _pattern_progress(order, played)):
			score -= 3.0
	return score

static func _peal_threshold(card: Dictionary) -> int:
	for effect in card.effects:
		if effect.kind == "peal":
			return int(effect.amount)
	return 0


static func _peal_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	var plays := int(visible.get("turn_plays", -1))
	if plays < 0:
		return 0.0
	var energy := int(visible.energy)
	var own := _peal_threshold(card)
	var filler_costs: Array[int] = []
	var unlocks := 0.0
	for other in hand:
		if other.uid == card.uid or other.get("unplayable", false):
			continue
		var need := _peal_threshold(other)
		if need > plays + 1 and other.cost <= energy - card.cost:
			unlocks = maxf(unlocks, 2.5 if need <= plays + 2 else 1.0)
		if need == 0:
			filler_costs.append(int(other.cost))
	if own > plays + 1:
		# Wait only if enough of the cheapest other cards fit beside this one in the Energy left.
		var wanted := own - plays - 1
		if filler_costs.size() < wanted:
			return 0.0
		filler_costs.sort()
		var spent: int = int(card.cost)
		for index in range(wanted):
			spent += filler_costs[index]
		return -4.0 if spent <= energy else 0.0
	return unlocks


# Aligned bonuses count waiting Omens, so a card whose bonus is not yet met waits while
# affordable Omen cards are in hand, and an Omen card that brings one within reach goes first.
static func _align_threshold(card: Dictionary) -> int:
	for effect in card.effects:
		if effect.kind == "aligned":
			return int(effect.amount)
	return 0


static func _sets_omens(card: Dictionary) -> int:
	return card.effects.filter(func(effect): return effect.kind == "omen").size()


static func _align_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	if not visible.has("omens"):
		return 0.0
	var waiting: int = visible.omens.size()
	var energy := int(visible.energy)
	var own := _align_threshold(card)
	var gives := _sets_omens(card)
	var setter_costs: Array[int] = []
	var unlocks := 0.0
	for other in hand:
		if other.uid == card.uid or other.get("unplayable", false):
			continue
		var need := _align_threshold(other)
		var other_gives := _sets_omens(other)
		if gives > 0 and need > waiting + other_gives and need <= waiting + gives + other_gives \
				and other.cost <= energy - card.cost:
			unlocks = maxf(unlocks, 2.5)
		for _omen in range(other_gives):
			setter_costs.append(int(other.cost))
	if own > waiting + gives:
		# Wait only if enough of the cheapest Omen cards fit beside this one in the Energy left.
		var wanted: int = own - waiting - gives
		if setter_costs.size() < wanted:
			return 0.0
		setter_costs.sort()
		var spent: int = int(card.cost)
		var counted := 0
		var index := 0
		while counted < wanted:
			spent += setter_costs[index]
			index += 1
			counted += 1
		return -4.0 if spent <= energy else 0.0
	return unlocks


static func _anneal_threshold(card: Dictionary) -> int:
	for effect in card.effects:
		if effect.kind == "annealed":
			return int(effect.amount)
	return 0


# Block a card gives from plain Block effects listed before its Annealed check.
static func _plain_block(card: Dictionary, dexterity: int, heat := 0) -> int:
	var total := 0
	for effect in card.effects:
		if effect.kind == "annealed":
			break
		if effect.kind == "block":
			total += maxi(0, int(effect.amount) + dexterity)
		elif effect.kind == "block_heat":
			total += maxi(0, int(effect.amount) + heat + dexterity)
	return total


static func _gives_weak(card: Dictionary) -> bool:
	return card.effects.any(func(effect): return effect.get("status", "") == "weak" and effect.kind in ["status", "area_status"] \
		and (effect.kind == "area_status" or effect.get("target", "") == "enemy"))

static func _has_dimmed(card: Dictionary) -> bool:
	return card.effects.any(func(effect): return effect.kind == "dimmed")

# Plays a plain Weak card before a Dimmed card when no enemy is Weak yet.
static func _dim_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	if Rules.any_weak(visible.enemies):
		return 0.0
	var energy := int(visible.energy)
	var gives := _gives_weak(card)
	var waits := _has_dimmed(card) and not gives
	var best := 0.0
	for other in hand:
		if other.uid == card.uid or other.get("unplayable", false) or other.cost > energy - card.cost:
			continue
		if gives and _has_dimmed(other):
			best = maxf(best, 2.5)
		if waits and _gives_weak(other) and not _has_dimmed(other):
			best = minf(best, -3.0)
	return best

static func _unseals(card: Dictionary) -> bool:
	return card.effects.any(func(effect): return effect.kind in ["unseal", "unseal_latest", "unseal_all"])

static func _has_fulfilled(card: Dictionary) -> bool:
	return card.effects.any(func(effect): return effect.kind in ["fulfilled", "attack_fulfilled"])

# With Omens waiting and none resolved yet, Unseal before Fulfilled cards, but not before an Aligned card it would turn off.
static func _fulfil_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	if not visible.has("omens") or visible.omens.is_empty() or int(visible.get("omens_kept", 0)) > 0:
		return 0.0
	var energy := int(visible.energy)
	var waiting: int = visible.omens.size()
	var opens := _unseals(card)
	var waits := _has_fulfilled(card) and not opens
	var lift := 0.0
	var hold := 0.0
	for other in hand:
		if other.uid == card.uid or other.get("unplayable", false) or other.cost > energy - card.cost:
			continue
		if opens and _has_fulfilled(other) and not _unseals(other):
			lift = 2.5
		if waits and _unseals(other):
			hold = -3.0
		var need := _align_threshold(other)
		if opens and need > 0 and need <= waiting + _sets_omens(other):
			hold = minf(hold, -2.0)
	return lift + hold

static func _anneal_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	var held := int(visible.player.block)
	var dexterity := int(visible.player.status.get("dexterity", 0))
	var energy := int(visible.energy)
	var own := _anneal_threshold(card)
	var heat := int(visible.player.get("heat", 0))
	var gives := _plain_block(card, dexterity, heat)
	var sources: Array = []
	var unlocks := 0.0
	for other in hand:
		if other.uid == card.uid or other.get("unplayable", false):
			continue
		var other_gives := _plain_block(other, dexterity, heat)
		var need := _anneal_threshold(other)
		if gives > 0 and need > held + other_gives and need <= held + gives + other_gives \
				and other.cost <= energy - card.cost:
			unlocks = maxf(unlocks, 2.5)
		if other_gives > 0:
			sources.append([int(other.cost), other_gives])
	if own > held + gives:
		# Wait only if Block cards that fit beside this one in the Energy left can reach the mark.
		sources.sort_custom(func(a, b): return a[1] * (b[0] + 1) > b[1] * (a[0] + 1))
		var budget: int = energy - int(card.cost)
		var reach := held + gives
		for source in sources:
			if source[0] <= budget:
				budget -= source[0]
				reach += source[1]
				if reach >= own:
					return -4.0
		return 0.0
	return unlocks


static func _incoming(enemies: Array, current_block: int) -> int:
	var total := 0
	var remaining_block := current_block
	for enemy in enemies:
		if enemy.hp <= 0 or enemy.intent == null or enemy.get("slumber", false):
			continue
		if _direct_attack(enemy.intent):
			var amount := int(enemy.intent.amount) * int(enemy.intent.get("hits", 1))
			if enemy.intent.kind == "echo" and enemy.intent.echoing 					and enemies.any(func(other): return other.name == enemy.intent.source_name and other.hp <= 0):
				amount = int(enemy.intent.fallback)
			total += amount
			remaining_block = maxi(0, remaining_block - amount)
		elif enemy.intent.kind == "return_stroke" and remaining_block < int(enemy.intent.threshold):
			var amount := int(enemy.intent.amount)
			total += amount
			remaining_block = maxi(0, remaining_block - amount)
		elif enemy.intent.kind == "pilfer":
			# Stolen Block no longer stops later attacks, so count it as incoming.
			var stolen := mini(int(enemy.intent.amount), remaining_block)
			total += stolen
			remaining_block -= stolen
	return total

static func _recoil(enemies: Array, current_block: int) -> int:
	var total := 0
	var remaining_block := current_block
	for enemy in enemies:
		if enemy.hp <= 0 or enemy.intent == null:
			continue
		if _direct_attack(enemy.intent):
			remaining_block = maxi(0, remaining_block
				- int(enemy.intent.amount) * int(enemy.intent.get("hits", 1)))
		elif enemy.intent.kind == "return_stroke":
			if remaining_block >= int(enemy.intent.threshold):
				total += mini(int(enemy.hp), int(enemy.intent.recoil))
			else:
				remaining_block = maxi(0, remaining_block - int(enemy.intent.amount))
	return total

static func _direct_attack(intent: Dictionary) -> bool:
	return (intent.kind in DIRECT_ATTACKS and (intent.kind != "gatefall" or intent.gate_hp > 0)
			and (intent.kind != "requiem" or not intent.silenced)) \
		or (intent.kind == "verdict" and not intent.answered)

static func _undertow_at_block(intent: Dictionary, block: int) -> int:
	var bonus := mini(block, intent.limit)
	if bonus >= intent.bonus:
		return intent.amount
	# Estimate intermediate Weak and Vulnerable rounding from the visible endpoints.
	return intent.base_damage + roundi(float(intent.amount - intent.base_damage) * bonus / intent.bonus)

static func _gatefall_at_health(intent: Dictionary, health: int) -> int:
	if health <= 0:
		return 0
	var seals: int = intent.sealed_thresholds.filter(func(threshold): return health > threshold).size()
	return intent.damage_by_seals[seals]

static func _relic_ready(visible: Dictionary, id: String) -> bool:
	return visible.relics.any(func(relic): return relic.id == id and not relic.used)

# What applying Vulnerable now adds to the best payoff card that can still be played after this one.
static func _fault_setup(card: Dictionary, target: int, visible: Dictionary, living: Array) -> float:
	var faults := _applies_vulnerable(card)
	var braces: bool = card.effects.any(func(effect): return effect.kind == "fault_guard")
	if not faults and not braces:
		return 0.0
	var everyone: bool = card.effects.any(func(effect): return effect.kind == "area_status" and effect.status == "vulnerable")
	var opened := visible.duplicate(true)
	for index in living:
		if faults and (everyone or index == target):
			opened.enemies[index].status.vulnerable = maxi(1, opened.enemies[index].status.vulnerable)
	var best := 0.0
	for next in visible.get("hand", []):
		if next.uid == card.uid or next.get("unplayable", false) or next.cost > visible.energy - card.cost:
			continue
		if braces and _applies_vulnerable(next):
			best = maxf(best, 3.0)
		if not faults or not next.effects.any(func(effect): return effect.kind in ["attack_fault", "cracked"]):
			continue
		var before := -INF
		var after := -INF
		for aim in living if next.get("target", false) else [-1]:
			before = maxf(before, _card_score(next, aim, visible))
			after = maxf(after, _card_score(next, aim, opened))
		best = maxf(best, after - before)
	return best

static func _applies_vulnerable(card: Dictionary) -> bool:
	return card.effects.any(func(effect): return effect.kind in ["status", "area_status"] and effect.status == "vulnerable" \
		and effect.get("target", "enemy") == "enemy")

static func _card_score(card: Dictionary, target: int, visible: Dictionary) -> float:
	var enemies: Array = visible.enemies.duplicate(true)
	var player: Dictionary = visible.player
	var initial_incoming := _incoming(enemies, int(player.block))
	var initial_recoil := _recoil(enemies, int(player.block))
	var raises_pressure := false
	if card.type == "attack":
		for enemy in enemies:
			if enemy.intent != null and enemy.intent.kind == "backpressure" and enemy.intent.next_amount > enemy.intent.amount:
				enemy.intent.amount = enemy.intent.next_amount
				raises_pressure = true
	var score := 0.0
	var block_gain := 0
	var set_gain := 0
	var triggered_follow := false
	var triggered_temper := false
	var weakened := false
	var faulted := false
	var omens_kept: int = visible.get("omens_kept", 0)
	var remaining_energy: int = visible.energy - card.cost
	var hand_space := maxi(0, 10 - visible.hand.size() + 1)
	var adds_to_hand := false
	var draw_available: int = visible.counts.draw + visible.counts.discard
	var exhaust_count: int = visible.counts.exhaust
	var steps: Array = card.effects.map(func(effect): return {"effect": effect, "target": target})
	var omens: Array = visible.get("omens", []).duplicate()
	var compass := _relic_ready(visible, "dawnCompass")
	var cursor := 0
	var heat: int = player.get("heat", 0)
	var omens_waiting: int = visible.get("omens", []).size()
	var burnt_now := 0
	var scorch_taken: int = player.status.get("scorch", 0)
	# The Bell: an exhausted card adds its Peal after its own effects, and three Peals ring.
	var bell: Dictionary = visible.get("bell", {}).duplicate(true)
	if not bell.is_empty() and card.get("exhaust", false):
		steps.append({"effect": {"kind": "bell_tone", "tone": Rules.peal_tone(card.type), "amount": 1}, "target": target})
	# The Crucible: tints add to plain damage and Block, and Heat that reaches 10 vents.
	var crucible: Dictionary = _crucible_prepare(steps, visible)
	# The Chrysalis: a Ghost resolves its effects again.
	var chrysalis: Dictionary = visible.get("chrysalis", {}).duplicate(true)
	if card.get("form", "") == "ghost" and card.type != "power":
		for _repeat in range(2 if int(chrysalis.get("long_night", 0)) > 0 else 1):
			steps.append_array(card.effects.map(func(effect): return {"effect": effect, "target": target}))
	while cursor < steps.size():
		var step: Dictionary = steps[cursor]
		var effect: Dictionary = step.effect
		var effect_target: int = step.target
		cursor += 1
		var amount: int = effect.get("amount", 0)
		match effect.kind:
			"chrysalis":
				score += _chrysalis_step(effect, effect_target, chrysalis, card, visible, enemies, steps, cursor)
			"bell", "bell_tone":
				score += _bell_step(effect, effect_target, bell, card, visible, steps, cursor)
			"crucible":
				score += _crucible_step(effect, effect_target, crucible, card, visible, steps, cursor)
			"orrery":
				score += _orrery_step(effect, effect_target, card, visible, steps, cursor)
			"breach_bonus":
				if visible.enemies[effect_target].block > 0 and enemies[effect_target].block == 0:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"follow":
				if Rules.follow_ready(effect.after, visible.get("last_card_type", "")):
					triggered_follow = true
					if _relic_ready(visible, "spindleCharm"):
						score += 2.8
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"omen":
				omens_waiting += 1
				var far: bool = effect.has("dawns")
				score += _omen_value(effect.effects, effect_target, enemies, player) * (FAR_VALUE if far else 1.0) + float(visible.get("omen_ward", 0)) * 0.6
				if far:
					score += float(visible.get("far_strength", 0)) * 2.0 + float(visible.get("far_guard", 0)) * 0.8
				if compass:
					score += 2.8
					compass = false
				omens.append({"effects": effect.effects, "target": effect_target}.merged({"wait": 1, "far": true} if far else {}))
			"unseal", "unseal_latest":
				if not omens.is_empty():
					var released: Dictionary = omens.pop_back() if effect.kind == "unseal_latest" else omens.pop_front()
					# A Far Omen is worth less in the queue, so releasing it early gains more.
					score -= _omen_value(released.effects, released.target, enemies, player) * (0.72 if released.get("wait", 0) == 0 else 0.72 * FAR_VALUE)
					if released.get("far", false):
						score += float(visible.get("far_strength", 0)) * 1.3
					omens_kept += 1
					block_gain += int(visible.get("omen_ward", 0))
					if effect.kind == "unseal" and omens.is_empty():
						# Releasing the only Omen early also gives up its repeats at dawn.
						score -= _omen_value(released.effects, released.target, enemies, player) * int(visible.get("dawn_echo", 0))
					if omens.is_empty():
						score -= float(visible.get("dawn_guard", 0)) * 0.5
					var sparks: Array = visible.get("unseal_blast", []).map(func(hit): return {"kind": "unseal_spark", "amount": hit})
					_insert_effects(steps, cursor, released.effects + sparks, released.target)
			"unseal_spark":
				score += _spark(enemies, amount)
			"wax":
				for pending in omens:
					score += amount * pending.effects.filter(func(bonus): return bonus.kind in ["attack", "area", "block"]).size() * (0.75 if pending.get("wait", 0) > 0 else 0.9)
			"recast":
				score += 3.0 * mini(amount, visible.counts.get("exhaust", 0))
			"burn":
				burnt_now = 0
				for _index in range(mini(amount, omens.size())):
					var burned: Dictionary = omens.pop_front()
					score -= _omen_value(burned.effects, burned.target, enemies, player) * 0.6
					burnt_now += 2 if burned.get("far", false) else 1
			"unseal_all":
				_insert_effects(steps, cursor, omens.map(func(_omen): return {"kind": "unseal", "amount": 1}), -1)
			"hasten":
				for pending in omens:
					if pending.get("wait", 0) > 0:
						score += _omen_value(pending.effects, pending.target, enemies, player) * (1.0 - FAR_VALUE)
			"far_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (mini(3, omens.filter(func(pending): return pending.get("wait", 0) > 0).size()) + (1.5 if longer_fight else 0.0)) * 0.8
			"far_strength":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (mini(3, omens.filter(func(pending): return pending.get("far", false)).size()) * 1.6 + (5.0 if longer_fight else 0.5))
			"echo_omen":
				if not omens.is_empty():
					score += _omen_value(omens[0].effects, omens[0].target, enemies, player)
					omens.append(omens[0])
			"unseal_blast":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * enemies.filter(func(enemy): return enemy.hp > 0).size() * (1.2 if longer_fight else 0.3)
			"dawn_echo":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += 10.0 if longer_fight else 1.5
			"rechart":
				if omens.size() >= 2:
					omens.push_front(omens.pop_back())
					if visible.hand.any(func(other): return other.uid != card.uid and other.cost <= visible.energy - card.cost \
							and other.effects.any(func(pending): return pending.kind == "unseal")):
						score += 0.7
			"heat":
				var gain := mini(amount, Characters.HEAT_LIMIT - heat)
				heat += gain
				score += gain * 1.35
			"opening_heat":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (4.4 if longer_fight else 0.85)
			"thread_reward":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += (7.5 - amount * 1.3) * (1.0 if longer_fight else 0.25)
			"turn_poison":
				for enemy in enemies:
					score += minf(enemy.hp, 30) * 0.12 * amount if enemy.hp > 0 else 0.0
					if enemy.hp > 0 and enemy.get("reflux", 0) > 0:
						score -= 6.0 * mini(amount, int(enemy.reflux))
			"burst_poison":
				var host: Dictionary = enemies[effect_target]
				if host.hp > 0 and host.status.poison > 0:
					var stacks: int = host.status.poison
					var hit: int = stacks * amount
					if host.get("glaze", {}).get("layers", 0) > 0:
						hit -= mini(hit, host.glaze.absorb)
						host.glaze.layers -= 1
					if host.has("shell"):
						hit = mini(hit, int(host.shell))
					var guarded: bool = host.block > 0 and host.intent != null and host.intent.kind == "charged_attack"
					var absorbed := mini(host.block, hit)
					var dealt := mini(host.hp, hit - absorbed)
					host.block -= absorbed
					host.hp -= dealt
					host.status.poison = 0
					# The Poison would have dealt much of this damage over the next few turns.
					score += dealt + absorbed * 0.12 - minf(host.hp, stacks * 1.5) + (5.0 if host.hp == 0 else 0.0)
					if host.hp > 0 and guarded and host.block == 0:
						host.intent = {"kind": "recover", "amount": 0}
			"double_heat":
				var gain := mini(heat, Characters.HEAT_LIMIT - heat)
				heat += gain
				score += gain * 1.35
			"block_held":
				var kept: int = card.get("held", 0)
				block_gain += maxi(0, amount + Rules.held_bonus(effect, kept) + int(player.status.dexterity))
				score -= mini(effect.bonus, effect.limit - Rules.held_bonus(effect, kept)) * 1.4
			"wind":
				for other in visible.hand:
					if other.uid != card.uid and other.get("retain", false):
						score += _winding(other, amount) * 0.45
			"turn_wind":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var growing: int = visible.hand.filter(func(other): return _winding(other, 1) > 0.0).size()
				score += (4.0 + growing * 3.0) * (1.0 if longer_fight else 0.2)
			"held_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var keepers: int = visible.hand.filter(func(other): return other.get("retain", false)).size()
				score += maxi(0, amount + int(player.status.dexterity)) * ((0.8 + 0.3 * mini(3, keepers)) if longer_fight else 0.2)
			"fulfilled":
				if omens_kept > 0:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"omen_ward":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var waiting := mini(3, omens.size()) + (2.5 if longer_fight else 0.0)
				score += maxi(0, amount + int(player.status.dexterity)) * waiting * 0.8
			"cracked":
				if Rules.any_vulnerable(enemies):
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"double_vulnerable":
				var split: Dictionary = enemies[effect_target]
				if split.hp > 0 and split.status.vulnerable > 0:
					if not visible.get("vulnerable_hold", false):
						score += mini(4, int(split.status.vulnerable)) * 1.6
					split.status.vulnerable *= 2
					faulted = true
			"fault_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += maxi(0, amount + int(player.status.dexterity)) * (1.4 if longer_fight else 0.3)
			"vulnerable_hold":
				if not visible.get("vulnerable_hold", false):
					for enemy in enemies:
						if enemy.hp > 0:
							score += minf(enemy.hp, 40.0) * 0.28
			"dimmed":
				if Rules.any_weak(enemies):
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"weak_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += maxi(0, amount + int(player.status.dexterity)) * (1.7 if longer_fight else 0.3)
			"alight":
				if Rules.any_scorched(enemies):
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"scorch_hold":
				if not visible.get("scorch_hold", false):
					for enemy in enemies:
						if enemy.hp > 0:
							score += minf(enemy.hp, 3.0 + enemy.status.scorch * 4.0) * 0.45
			"set_block":
				set_gain += amount
			"turn_set":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				set_gain += amount
				score += amount * (0.9 if longer_fight else 0.1)
			"kept":
				if visible.get("kept", 0) > 0:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"kept_blast":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += (2.0 + minf(amount, int(visible.get("set_block", 0))) * 1.2) * (1.0 if longer_fight else 0.2)
			"cold":
				if heat == 0:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"x":
				# Each Energy spent is one more pass, and what else it could have paid for is the price.
				for _time in range(int(card.get("times", 0))):
					_insert_effects(steps, cursor, effect.effects, effect_target)
				score -= maxi(0, int(visible.energy) - int(card.cost)) * 1.6
			"extra_turn":
				# The next hand is worth about a turn, and nothing lands in between.
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += 24.0 if longer_fight else 9.0
			"pattern":
				if Rules.pattern_ready(effect.order, visible.get("turn_types", [])):
					_insert_effects(steps, cursor, effect.effects, effect_target)
					for reward in visible.get("pattern_rewards", []):
						_insert_effects(steps, cursor, reward, -1)
			"pupate":
				# The returning card is upgraded and free, so it is worth about a card and an Energy later.
				if visible.counts.discard > 0:
					score += 3.2 if amount == 1 else 2.6
			"on_pattern", "on_emerge", "spore_count", "on_shard", "kept_heat", "heat_cap", "turn_wax", "on_burn", "on_splinter":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += 6.0 if longer_fight else 0.5
			"blast":
				for enemy in enemies:
					if enemy.hp > 0:
						var dealt := mini(enemy.hp, maxi(0, amount - enemy.block))
						enemy.hp -= dealt
						score += dealt
			"peal":
				if int(visible.get("turn_plays", 0)) + 1 >= amount:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"fester":
				if Rules.most_poison(enemies) >= amount:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"annealed":
				if int(player.block) + block_gain >= amount:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"aligned":
				if omens_waiting >= amount:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"brim":
				if heat >= amount:
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"temper_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += maxi(0, amount + int(player.status.dexterity)) * (1.3 if longer_fight else 0.4)
			"temper_blast":
				var living: int = enemies.filter(func(enemy): return enemy.hp > 0).size()
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * living * (2.4 if longer_fight else 0.6)
			"temper":
				if heat >= amount:
					triggered_temper = true
					heat -= amount
					score -= amount * 0.7
					_insert_effects(steps, cursor, effect.effects, effect_target)
			"quench":
				var spent := mini(amount, heat)
				if spent > 0:
					heat -= spent
					block_gain += maxi(0, spent * Characters.QUENCH_BLOCK_PER_HEAT + int(player.status.dexterity))
					score -= spent * 0.7
					var draw_at: int = effect.get("draw_at", 0)
					if draw_at > 0 and spent >= draw_at:
						_insert_effects(steps, cursor, [{"kind": "draw", "amount": 1}], effect_target)
			"strip_block":
				var enemy: Dictionary = enemies[effect_target]
				if enemy.hp <= 0:
					continue
				var removed := mini(amount, int(enemy.block))
				enemy.block -= removed
				var charged: bool = enemy.intent != null and enemy.intent.kind == "charged_attack"
				score += removed * (0.43 if charged else 0.23)
				if removed > 0 and enemy.block == 0 and charged:
					enemy.intent = {"kind": "recover", "amount": 0}
			"attack", "attack_guard", "attack_poison", "attack_own_block", "attack_empty_draw", "area", "area_energy", "attack_heat", "area_vent", "attack_thread", "attack_thread_hits", "attack_omens", "area_omens", "attack_exhaust", "attack_heavy", "attack_scorch", "attack_drain", "attack_fulfilled", "attack_held", "area_held", "attack_shatter", "attack_motes", "area_motes", "attack_shards", "area_shards", "attack_burnt", "area_burnt", "attack_vuln", "attack_fault", "attack_plays", "attack_patterns", "attack_emerged", "attack_rot":
				if effect.kind == "attack_plays":
					amount += int(effect.bonus) * int(visible.get("turn_plays", 0))
				if effect.kind == "attack_patterns":
					amount += int(effect.bonus) * int(visible.get("patterns", 0))
				if effect.kind == "attack_emerged":
					amount += int(effect.bonus) * int(visible.get("emerged", 0))
				if effect.kind in ["attack_motes", "area_motes"]:
					amount += Rules.exhaust_bonus(effect, int(visible.get("motes_played", 0)))
					score -= _motes_waiting(visible, effect) * 3.0
				if effect.kind == "attack_vuln" and effect_target >= 0:
					amount += Rules.exhaust_bonus(effect, int(enemies[effect_target].status.get("vulnerable", 0)))
				if effect.kind in ["attack_burnt", "area_burnt"]:
					amount += Rules.exhaust_bonus(effect, burnt_now)
				if effect.kind in ["attack_shards", "area_shards"]:
					amount += Rules.exhaust_bonus(effect, int(visible.get("shards_played", 0)))
					score -= _shards_waiting(visible, effect) * 3.0
				amount += Rules.draw_pile_bonus(effect, visible.counts.draw)
				if effect.kind == "attack_heat":
					amount += heat
				if effect.kind == "attack_shatter":
					var lost := mini(effect.limit, int(player.block) + block_gain)
					amount += lost
					block_gain -= lost
				if effect.kind == "attack_exhaust":
					amount += Rules.exhaust_bonus(effect, exhaust_count)
				if effect.kind == "attack_heavy":
					amount = Rules.heavy_damage(effect, int(player.status.strength))
				if effect.kind in ["attack_omens", "area_omens"]:
					amount += Rules.omen_bonus(effect, omens.size())
				if effect.kind in ["attack_held", "area_held"]:
					var earned := Rules.held_bonus(effect, card.get("held", 0))
					amount += earned
					# Playing it now gives up the growth from holding it longer.
					score -= mini(effect.bonus, effect.limit - earned) * 1.6
				if effect.kind == "attack_fulfilled":
					amount += Rules.omen_bonus(effect, omens_kept)
				if effect.kind == "attack_thread":
					amount += int(effect.bonus) * int(visible.get("follows", 0))
				if effect.kind == "area_vent":
					amount += heat * int(effect.bonus)
					score -= heat * 0.7
					heat = 0
				if effect.kind == "area_energy":
					var spent := mini(remaining_energy, effect.limit)
					remaining_energy -= spent
					amount += spent * int(effect.bonus)
					score -= spent * 1.6
					if spent > 0 and remaining_energy == 0 and enemies.any(
							func(enemy): return enemy.intent != null and enemy.intent.has("reserve")):
						score -= 7.0
				var targets: Array = range(enemies.size()) if effect.kind in ["area", "area_energy", "area_vent", "area_omens", "area_held", "area_motes", "area_shards", "area_burnt"] else [effect_target]
				var strikes: int = effect.get("hits", 1)
				if effect.kind == "attack_thread_hits":
					strikes = 1 + mini(effect.limit, int(visible.get("follows", 0)))
				for hit in range(strikes):
					for index in targets:
						var enemy: Dictionary = enemies[index]
						if enemy.hp <= 0:
							continue
						var had_guard: bool = enemy.block > 0 and enemy.intent != null \
							and enemy.intent.kind == "charged_attack"
						var bonus: int = effect.get("bonus", 0) if effect.kind == "attack_guard" and enemy.block > 0 else 0
						if effect.kind == "attack_poison":
							bonus = mini(effect.bonus, enemy.status.poison)
						if effect.kind == "attack_rot":
							bonus = int(effect.bonus) * int(enemy.status.poison)
						if effect.kind == "attack_fault":
							bonus = int(effect.bonus) if enemy.status.vulnerable > 0 else 0
						if effect.kind == "attack_scorch":
							bonus = int(effect.bonus) * int(enemy.status.scorch)
						if effect.kind == "attack_own_block":
							bonus = mini(effect.bonus, floori((player.block + block_gain) / 2.0))
						var damage := _attack_damage(amount + bonus, player.status, enemy.status)
						if enemy.has("shell"):
							damage = mini(damage, int(enemy.shell))
						if damage > 0 and enemy.get("glaze", {}).get("layers", 0) > 0:
							damage -= mini(damage, enemy.glaze.absorb)
							enemy.glaze.layers -= 1
							if enemy.intent == null or enemy.intent.kind != "refire":
								score += 2.4
						var absorbed := mini(enemy.block, damage)
						var dealt := mini(enemy.hp, damage - absorbed)
						enemy.block -= absorbed
						enemy.hp -= dealt
						score += dealt + absorbed * 0.12
						if effect.kind == "attack_drain":
							block_gain += dealt
						if damage > 0 and enemy.hp > 0 and enemy.get("mantle", 0) > 0:
							# Each new Scorch stack ticks once for every stack beneath it.
							enemy.mantle -= 1
							scorch_taken += 1
							score -= scorch_taken * 1.1
						if enemy.hp == 0:
							score += 5.0
						elif had_guard and enemy.block == 0:
							enemy.intent = {"kind": "recover", "amount": 0}
			"block", "block_exhaust", "block_deep_draw":
				block_gain += maxi(0, amount + int(player.status.dexterity)
					+ (exhaust_count if effect.kind == "block_exhaust" else 0)
					+ Rules.draw_pile_bonus(effect, visible.counts.draw))
			"block_thread":
				block_gain += maxi(0, amount + int(effect.bonus) * int(visible.get("follows", 0)) + int(player.status.dexterity))
			"block_plays":
				block_gain += maxi(0, amount + int(effect.bonus) * int(visible.get("turn_plays", 0)) + int(player.status.dexterity))
			"block_patterns":
				block_gain += maxi(0, amount + int(effect.bonus) * int(visible.get("patterns", 0)) + int(player.status.dexterity))
			"block_motes":
				block_gain += maxi(0, amount + Rules.exhaust_bonus(effect, int(visible.get("motes_played", 0))) + int(player.status.dexterity))
				score -= _motes_waiting(visible, effect) * 3.0
			"block_burnt":
				block_gain += maxi(0, amount + Rules.exhaust_bonus(effect, burnt_now) + int(player.status.dexterity))
			"block_shards":
				block_gain += maxi(0, amount + Rules.exhaust_bonus(effect, int(visible.get("shards_played", 0))) + int(player.status.dexterity))
				score -= _shards_waiting(visible, effect) * 3.0
			"turn_mote", "turn_shard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (7.0 if longer_fight else 1.0)
			"mote_blast":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var ready_motes: int = visible.hand.filter(func(other): return other.card == Rules.MOTE).size()
				score += amount * enemies.filter(func(enemy): return enemy.hp > 0).size() * (ready_motes + (2.0 if longer_fight else 0.2))
			"block_heat":
				block_gain += maxi(0, amount + heat + int(player.status.dexterity))
			"block_omens":
				block_gain += maxi(0, amount + mini(effect.limit, effect.bonus * omens.size()) + int(player.status.dexterity))
			"smelt":
				# Each Splinter was free damage this turn or a later one.
				for other in visible.hand:
					if other.card == Rules.SPLINTER:
						block_gain += amount
						exhaust_count += 1
						score -= maxf(0.0, (other.effects[0].amount + int(player.status.strength)) * 0.87)
			"turn_splinter":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (7.5 if longer_fight else 1.0)
			"splinter_power":
				var scraps: int = visible.hand.filter(func(other): return other.card == Rules.SPLINTER).size()
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += amount * (scraps + (2.5 if longer_fight else 0.2))
			"break_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += maxi(0, amount + int(player.status.dexterity)) * (0.9 if longer_fight else 0.2)
			"exhaust_strength":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var has_exhaust: bool = visible.hand.any(func(other): return other.get("exhaust", false) and other.cost <= remaining_energy)
				score += amount * ((4.2 if longer_fight else 0.8) + (2.2 if has_exhaust else 0.0))
			"exhaust_basic":
				if not card.get("exhaust_candidate", "").is_empty():
					draw_available -= 1
					exhaust_count += 1
					score += 0.9 if draw_available >= 4 else 0.2
			"retain_guard", "exhaust_guard":
				var projected_count: int = visible.counts.exhaust
				if effect.kind == "retain_guard":
					projected_count = visible.hand.filter(func(other): return other.uid != card.uid \
						and other.get("retain", false) and not other.get("ethereal", false)).size()
				var guard := maxi(0, amount + mini(effect.limit, effect.bonus * projected_count) + player.status.dexterity)
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				score += guard * (1.55 if longer_fight else 0.55)
			"follow_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var guard := maxi(0, amount + int(player.status.dexterity))
				score += guard * (1.55 if longer_fight else 0.45)
			"omen_guard":
				var longer_fight := enemies.any(func(enemy): return enemy.hp > 22)
				var guard := maxi(0, amount + int(player.status.dexterity))
				score += guard * (1.55 if longer_fight else 0.35)
			"return_discard":
				if hand_space > 0 and not card.get("return_candidate", "").is_empty():
					hand_space -= 1
					adds_to_hand = true
					score += 2.7
			"intent_hit":
				var aimed: Dictionary = enemies[effect_target]
				var intended := 0
				if aimed.intent != null and _direct_attack(aimed.intent) and not aimed.get("slumber", false):
					intended = int(aimed.intent.amount) * int(aimed.intent.get("hits", 1))
				if effect.has("limit"):
					intended = mini(intended, int(effect.limit))
				_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount + intended}], effect_target)
			"intent_block":
				var intended := _incoming(enemies, 0)
				if effect.has("limit"):
					intended = mini(intended, int(effect.limit))
				block_gain += amount + intended
			"block_poison":
				var rot := 0
				for enemy in enemies:
					if enemy.hp > 0:
						rot += int(enemy.status.get("poison", 0))
				block_gain += amount + mini(rot, int(effect.limit))
			"invert_block":
				var shell: int = enemies[effect_target].block
				if shell > 0:
					_insert_effects(steps, cursor, [{"kind": "strip_block", "amount": shell},
						{"kind": "status", "target": "enemy", "status": "poison", "amount": shell}], effect_target)
			"mirror":
				for _bounce in range(amount):
					var heaviest := -1
					for index in range(enemies.size()):
						var enemy: Dictionary = enemies[index]
						if enemy.hp > 0 and enemy.intent != null and _direct_attack(enemy.intent) and not enemy.get("slumber", false) \
								and (heaviest < 0 or int(enemy.intent.amount) > int(enemies[heaviest].intent.amount)):
							heaviest = index
					if heaviest < 0:
						break
					var bounced: Dictionary = enemies[heaviest]
					score += _hit_value(bounced, int(bounced.intent.amount))
					if int(bounced.intent.get("hits", 1)) > 1:
						bounced.intent.hits = int(bounced.intent.hits) - 1
					else:
						bounced["slumber"] = true
			"turncoat":
				var turned: Dictionary = enemies[effect_target]
				if enemies.filter(func(enemy): return enemy.hp > 0).size() > 1 and turned.intent != null \
						and _direct_attack(turned.intent) and not turned.get("slumber", false):
					score += int(turned.intent.amount) * int(turned.intent.get("hits", 1)) * 0.8
					turned["slumber"] = true
			"loan":
				var lent := mini(amount, mini(hand_space, draw_available))
				adds_to_hand = adds_to_hand or lent > 0
				score += lent * 2.0 - amount * 1.2
			"cast_top":
				if visible.counts.draw > 0:
					score += mini(amount, visible.counts.draw) * 5.0
			"rewind":
				score += mini(amount, visible.counts.discard) * 0.8
			"hatch":
				var pods = visible.get("cocoons", [])
				score += 2.0 + float(pods.size() if pods is Array else int(pods)) * 4.0
			"metamorph":
				score += mini(amount, visible.hand.size() - 1) * {"common": 1.5, "uncommon": 3.0, "rare": 5.0}.get(effect.rarity, 2.0)
			"rot_lock":
				var rot := 0
				for enemy in enemies:
					if enemy.hp > 0:
						rot += int(enemy.status.get("poison", 0))
				score += 4.0 + rot * 0.8
			"thread_carry":
				score += 3.0
			"twin_next":
				score += amount * (4.0 if remaining_energy > 0 and visible.hand.size() > 1 else 0.5)
			"refract":
				var others := 0
				for enemy in enemies:
					others += int(enemy.hp > 0)
				var attacks_left: int = visible.hand.filter(func(item): return item.get("type", "") == "attack").size()
				score += amount * (others - 1) * (3.0 if remaining_energy > 0 and attacks_left > 0 else 0.3)
			"fate":
				if enemies[effect_target].hp > 0:
					score += mini(amount, 14) * (1.1 if remaining_energy > 0 else 0.6)
			"swap_block":
				var theirs: int = enemies[effect_target].block
				block_gain += theirs - int(player.block)
				enemies[effect_target].block = int(player.block)
			"bend":
				var inner: Dictionary = effect.effect
				match inner.kind:
					"skip_move":
						var sleeper: Dictionary = enemies[effect_target]
						if sleeper.hp > 0 and not sleeper.get("slumber", false):
							sleeper["slumber"] = true
							score += 2.0
					"skip_all":
						for enemy in enemies:
							enemy["slumber"] = true
						score += 3.0
					"keep_hand":
						score += 2.0 + maxi(0, visible.hand.size() - 2) * 0.6
					"replay_turn":
						score += 9.0
					"play_block":
						score += inner.amount * 1.6
					"spread_poison":
						var spread: int = enemies[effect_target].status.get("poison", 0) + int(inner.amount)
						score += inner.amount * 1.4 + spread * maxi(0, enemies.filter(func(enemy): return enemy.hp > 0).size() - 1) * 0.9
					"transfer_debuffs":
						score += inner.amount * 3.6 + (int(player.status.get("poison", 0)) + int(player.status.get("weak", 0))) * 1.0
					"sap", "steal_strength":
						score += inner.amount * 2.4
					"heal_lost":
						score += mini(int(inner.amount), player.maxHp - player.hp) * 0.9
					"double_block":
						block_gain += int(player.block)
					"steal_block":
						var richest := 0
						for enemy in enemies:
							richest = maxi(richest, int(enemy.block))
						block_gain += richest
					_:
						score += 3.0
			"heal":
				score += mini(amount, player.maxHp - player.hp) * 1.15
			"selfLoss":
				if player.hp <= amount:
					return -1000000.0
				score -= amount * 1.5
			"energy":
				remaining_energy += amount
				score += amount * (3.0 if visible.energy <= card.cost else 1.8)
			"draw":
				var drawn := mini(amount, mini(hand_space, draw_available))
				adds_to_hand = adds_to_hand or drawn > 0
				score += drawn * 2.0
			"create":
				adds_to_hand = adds_to_hand or mini(amount, hand_space) > 0
				score += mini(amount, hand_space) * 2.5
			"copy_poison":
				var source: Dictionary = enemies[effect_target]
				if source.hp > 0:
					var copied := mini(amount, source.status.poison)
					for index in range(enemies.size()):
						var enemy: Dictionary = enemies[index]
						if index != effect_target and enemy.hp > 0:
							enemy.status.poison += copied
							score += mini(enemy.hp, copied * 2) * 0.75
			"status", "area_status":
				if effect.get("target") == "self":
					match effect.status:
						"strength": score += amount * 3.3
						"dexterity": score += amount * 2.8
				else:
					var targets: Array = range(enemies.size()) if effect.kind == "area_status" else [effect_target]
					for index in targets:
						var enemy: Dictionary = enemies[index]
						if enemy.hp <= 0:
							continue
						match effect.status:
							"poison": score += mini(enemy.hp, amount * 2) * 0.75
							"scorch":
								# New stacks also keep the older ones burning for longer.
								var burn: float = amount * (2.0 + 0.5 * mini(4, enemy.status.scorch) + (1.0 if visible.get("scorch_hold", false) else 0.0))
								score += minf(enemy.hp, burn) * 0.75
							"weak":
								if enemy.status.weak == 0 and enemy.intent != null \
										and (_direct_attack(enemy.intent) or enemy.intent.kind == "return_stroke"):
									enemy.intent.amount = int(floor(enemy.intent.amount * 0.75))
								score += amount * 1.5
							"vulnerable":
								# A stack that cannot fade is all an enemy needs.
								if not visible.get("vulnerable_hold", false) or enemy.status.vulnerable == 0:
									score += amount * 2.1
						weakened = weakened or effect.status == "weak"
						faulted = faulted or effect.status == "vulnerable"
						enemy.status[effect.status] = int(enemy.status.get(effect.status, 0)) + amount
	if card.card == Rules.MOTE:
		for spark in visible.get("mote_blast", []):
			score += _spark(enemies, spark)
	if faulted:
		block_gain += int(visible.get("fault_guard", 0))
	if weakened:
		block_gain += int(visible.get("weak_guard", 0))
	if card.get("held", 0) > 0:
		block_gain += int(visible.get("held_guard", 0))
	if visible.get("break_guard", 0) > 0:
		for index in range(enemies.size()):
			if visible.enemies[index].hp > 0 and visible.enemies[index].block > 0 and enemies[index].block == 0:
				block_gain += int(visible.break_guard)
				break
	if triggered_temper:
		block_gain += int(visible.get("temper_guard", 0))
		for spark in visible.get("temper_blast", []):
			score += _spark(enemies, spark)
	if triggered_follow:
		# Building the chain is worth more while a card or Power in reach counts it.
		if visible.hand.any(func(other): return other.uid != card.uid and other.cost <= remaining_energy and other.effects.any(
				func(effect): return effect.kind in ["attack_thread", "block_thread", "attack_thread_hits"])):
			score += 2.0
		for needed in visible.get("thread_rewards", []):
			score += 5.0 if needed == int(visible.follows) + 1 else 0.8
			adds_to_hand = adds_to_hand or (needed == int(visible.follows) + 1 and hand_space > 0 and draw_available > 0)
		block_gain += int(visible.get("follow_guard", 0))
	if card.upgraded and _relic_ready(visible, "engraversLens"):
		block_gain += 4
	if card.get("retain", false) and _relic_ready(visible, "nightGlass"):
		score += 2.8
	if card.type == "power" and _relic_ready(visible, "emberBead"):
		score += 2.4
	if card.type == "skill" and _relic_ready(visible, "ropewalkKnot") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 1.2
	if card.type == "attack" and _relic_ready(visible, "gaffersGlove"):
		score += 1.0
	if card.get("retain", false) and _relic_ready(visible, "lanternWick") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 1.0
	if card.get("upgraded", false) and _relic_ready(visible, "tideQuill") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 1.0
	if _relic_ready(visible, "tallowSeal"):
		for index in range(enemies.size()):
			if visible.enemies[index].block > 0 and enemies[index].block == 0:
				score += 1.8
				break
	if card.get("retain", false) and _relic_ready(visible, "patienceStone"):
		score += 0.8
	if card.get("upgraded", false) and _relic_ready(visible, "burnisher"):
		score += 1.0
	if card.type == "skill" and _relic_ready(visible, "hymnBook"):
		score += 1.2
	if card.type == "attack" and _relic_ready(visible, "tollRope"):
		score += 1.2
	if card.get("exhaust", false) and _relic_ready(visible, "cinderAnvil"):
		score += 0.8
	if card.get("upgraded", false) and _relic_ready(visible, "salvageHook"):
		score += 0.8
	if card.type == "attack" and _relic_ready(visible, "oarlock") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 0.8
	if card.get("upgraded", false) and _relic_ready(visible, "eelskin"):
		score += 1.2
	if card.type == "power" and _relic_ready(visible, "ropeLadder") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 1.2
	if _relic_ready(visible, "lockKeeper"):
		for index in range(enemies.size()):
			if visible.enemies[index].block > 0 and enemies[index].block == 0:
				score += 1.2
				break
	if card.get("retain", false) and _relic_ready(visible, "ferrymansLantern"):
		score += 0.6
	if card.type == "attack" and _relic_ready(visible, "rivetPouch"):
		score += 1.2
	if card.type == "power" and _relic_ready(visible, "chimeworkSpring"):
		score += 1.8
	if card.get("exhaust", false) and _relic_ready(visible, "wickTrimmer"):
		score += 0.8
	if card.type == "skill" and _relic_ready(visible, "mapPin"):
		score += 0.6
	if card.type == "skill" and _relic_ready(visible, "lampOil") and visible.player.hp < visible.player.maxHp:
		score += 0.6
	if card.get("exhaust", false) and _relic_ready(visible, "cinderTongs") and hand_space > 0 and draw_available > 0:
		adds_to_hand = true
		score += 1.0
	for index in range(enemies.size() if _relic_ready(visible, "pilgrimsCandle") and hand_space > 0 and draw_available > 0 else 0):
		if visible.enemies[index].hp > 0 and enemies[index].hp <= 0:
			adds_to_hand = true
			score += 1.4
			break
	for index in range(enemies.size() if _relic_ready(visible, "sextonsCoin") and visible.player.hp < visible.player.maxHp else 0):
		if visible.enemies[index].hp > 0 and enemies[index].hp <= 0:
			score += 0.8
			break
	if _relic_ready(visible, "fractureGauge") and hand_space > 0 and draw_available > 0:
		for index in range(enemies.size()):
			if visible.enemies[index].block > 0 and enemies[index].block == 0:
				adds_to_hand = true
				score += 2.0
				break
	if _relic_ready(visible, "routStandard") and enemies.any(func(enemy): return enemy.hp > 0):
		for index in range(enemies.size()):
			if visible.enemies[index].hp > 0 and enemies[index].hp == 0:
				score += 2.8
				break
	if not adds_to_hand:
		for index in range(enemies.size()):
			var enemy: Dictionary = enemies[index]
			if enemy.hp <= 0 or enemy.intent == null or enemy.intent.kind != "aftertone":
				continue
			var original: Dictionary = visible.enemies[index].intent
			var next_amount: int = original.next_amount
			if enemy.status.weak > 0 and visible.enemies[index].status.weak == 0:
				next_amount = floori(next_amount * 0.75)
			enemy.intent.amount = next_amount
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[index]
		if enemy.hp <= 0 or enemy.intent == null:
			continue
		var original: Dictionary = visible.enemies[index]
		if enemy.intent.kind == "undertow" and enemy.block != original.block:
			var revised := _undertow_at_block(original.intent, enemy.block)
			if enemy.status.weak > 0 and original.status.weak == 0:
				revised = floori(revised * 0.75)
			enemy.intent.amount = revised
		elif enemy.intent.kind == "requiem" and not enemy.intent.silenced \
				and original.hp - enemy.hp + int(original.intent.lost) >= int(original.intent.silence):
			enemy.intent.silenced = true
		elif enemy.intent.kind == "requiem" and not enemy.intent.silenced and original.hp > enemy.hp:
			# Partial progress keeps later cards this turn able to silence it.
			score += float(original.hp - enemy.hp) / float(original.intent.silence) * float(enemy.intent.amount) * 0.45
		elif enemy.intent.kind == "gatefall":
			enemy.intent.gate_hp = maxi(0, enemy.hp - enemy.status.poison - enemy.status.get("scorch", 0))
			var revised := _gatefall_at_health(original.intent, enemy.intent.gate_hp)
			if enemy.status.weak > 0 and original.status.weak == 0:
				revised = floori(revised * 0.75)
			enemy.intent.amount = revised
		elif enemy.intent.kind == "slag_cast" and enemy.mantle != original.mantle:
			var revised: int = original.intent.damage_by_mantle[enemy.mantle]
			if enemy.status.weak > 0 and original.status.weak == 0:
				revised = floori(revised * 0.75)
			enemy.intent.amount = revised
		elif enemy.intent.kind == "sounding" and enemy.intent.linked and enemies[enemy.intent.anchor].hp <= 0:
			var revised: int = enemy.intent.unlinked_amount
			if enemy.status.weak > 0 and original.status.weak == 0:
				revised = floori(revised * 0.75)
			enemy.intent.amount = revised
	var evidence: int = CombatRules.VERDICT_EVIDENCE.get(card.type, 0)
	if evidence != 0:
		for enemy in enemies:
			var intent: Variant = enemy.intent
			if enemy.hp <= 0 or intent == null or intent.kind != "verdict" or (intent.evidence & evidence) != 0:
				continue
			var missing: int = CombatRules.FULL_VERDICT_EVIDENCE ^ (intent.evidence | evidence)
			if missing == 0:
				intent.answered = true
				score -= minf(intent.amount, int(player.block) + block_gain) * 1.2 + intent.guard * 0.24
			elif visible.hand.any(func(next):
					return CombatRules.VERDICT_EVIDENCE.get(next.type, 0) == missing \
						and next.cost <= visible.energy - card.cost and not next.get("unplayable", false)):
				score += 1.8
	for index in range(enemies.size()):
		var lit: Variant = visible.enemies[index].intent
		if lit != null and lit.kind == "fuse" and visible.enemies[index].hp > 0 and enemies[index].hp <= 0:
			# Defusing early is worth more as the blast gets closer.
			score += float(lit.blast) / float(lit.amount) * 0.7
	# Each kill makes every surviving Mourner's attack hit harder by its Grief.
	var mourned := 0
	for index in range(enemies.size()):
		if visible.enemies[index].hp > 0 and enemies[index].hp <= 0:
			mourned += 1
	if mourned > 0:
		for index in range(enemies.size()):
			var grieving: Variant = enemies[index].intent
			if enemies[index].hp > 0 and enemies[index].has("grief") and grieving != null and grieving.kind in DIRECT_ATTACKS:
				grieving.amount += mourned * int(enemies[index].grief)
	# Energy spent now cannot feed a Watchman's Vigil at the end of the turn.
	for index in range(enemies.size()):
		if visible.enemies[index].has("vigil") and enemies[index].hp > 0 and card.cost > 0:
			score += float(visible.enemies[index].vigil) * card.cost * 0.8
	# Cracking a Colossus to half HP without killing it floods it with Block and Strength.
	for index in range(enemies.size()):
		var colossus: Dictionary = visible.enemies[index]
		if colossus.has("molten") and not colossus.molten_spent and colossus.hp > 0 and int(colossus.hp) * 2 > int(colossus.maxHp) \
				and enemies[index].hp > 0 and int(enemies[index].hp) * 2 <= int(colossus.maxHp):
			score -= float(colossus.molten) * 0.3 + float(colossus.molten_strength) * 1.2
	# Damage past an Anchorite's Moorings this turn is lost, so it is not worth counting.
	for index in range(enemies.size()):
		var anchorite: Dictionary = visible.enemies[index]
		if anchorite.has("moorings") and anchorite.hp > 0:
			var slack: int = maxi(0, int(anchorite.moorings) - int(anchorite.moored_taken))
			var drop: int = int(anchorite.hp) - maxi(0, int(enemies[index].hp))
			if drop > slack:
				score -= float(drop - slack) * 0.9
				enemies[index].hp = int(anchorite.hp) - slack
	# A Skill makes every living Censer gain Block.
	if card.type == "skill":
		for index in range(enemies.size()):
			if visible.enemies[index].has("censer") and enemies[index].hp > 0:
				score -= float(visible.enemies[index].censer) * 0.5
	# A debuff landing on a Refluxing Smelter comes partly back to the player.
	for index in range(enemies.size()):
		var smelter: Dictionary = visible.enemies[index]
		if smelter.has("reflux") and smelter.hp > 0:
			for key in ["weak", "vulnerable", "poison", "scorch"]:
				var added: int = int(enemies[index].status[key]) - int(smelter.status[key])
				if added > 0:
					score -= float(mini(int(smelter.reflux), added)) * {"weak": 1.6, "vulnerable": 2.2, "poison": 1.2, "scorch": 1.2}[key]
	# A weak hit on an Accreting Hulk leaves it more Block; judge by what this card took off it.
	for index in range(enemies.size()):
		var hulk: Dictionary = visible.enemies[index]
		if hulk.has("accrete") and hulk.hp > 0 and enemies[index].hp > 0:
			var dealt: int = int(hulk.hp) - int(enemies[index].hp) + maxi(0, int(hulk.block) - int(enemies[index].block))
			var hits: int = 1
			for effect in card.effects:
				if str(effect.kind).begins_with("attack") or effect.kind in ["area", "area_energy", "area_vent", "area_omens", "area_held", "area_motes", "area_shards", "area_burnt"]:
					hits = maxi(hits, int(effect.get("hits", 1)))
			if dealt > 0 and float(dealt) / hits < float(hulk.accrete_under):
				score -= float(hulk.accrete) * 0.6 * hits
	# Midnight comes on the twelfth card whatever is played, so it cannot be avoided by
	# ending the turn; at the last hour, Block that lands before the strike is worth more.
	for index in range(enemies.size()):
		var clock: Dictionary = visible.enemies[index]
		if clock.has("clock") and clock.hp > 0 and enemies[index].hp > 0 and int(clock.hour) + 1 >= int(clock.clock):
			score += float(mini(int(clock.midnight), int(player.block) + block_gain) - mini(int(clock.midnight), int(player.block))) * 0.5
	# Damaging a Bellows this turn stops its Stoke heal; stripping Block alone does not.
	var damaging: bool = card.effects.any(func(effect): return str(effect.kind).begins_with("attack") or effect.kind in ["area", "area_energy", "area_vent", "area_omens", "area_held", "area_motes", "area_shards", "area_burnt"])
	for index in range(enemies.size() if damaging else 0):
		var bellows: Dictionary = visible.enemies[index]
		if bellows.has("stoke") and not bellows.struck and bellows.hp > 0 and enemies[index].hp > 0 \
				and (enemies[index].hp < bellows.hp or enemies[index].block < bellows.block):
			score += float(mini(int(bellows.stoke), int(bellows.maxHp - enemies[index].hp))) * 0.6
	# A Captain about to Muster raises the first fallen crewman, so one fresh kill is undone.
	if enemies.any(func(enemy): return enemy.hp > 0 and enemy.intent != null and enemy.intent.kind == "muster"):
		for index in range(enemies.size()):
			if visible.enemies[index].hp > 0 and enemies[index].hp <= 0 and visible.enemies.slice(0, index).all(func(enemy): return enemy.hp > 0):
				score -= float(visible.enemies[index].maxHp) * 0.15
				break
	# A Husk killed by this card bursts against the player's Block.
	var burst_guard := int(player.block) + block_gain
	var burst_taken := 0
	for index in range(enemies.size()):
		var husk: Dictionary = visible.enemies[index]
		if husk.has("burst") and husk.hp > 0 and enemies[index].hp <= 0:
			var through := maxi(0, int(husk.burst) - burst_guard)
			burst_guard = maxi(0, burst_guard - int(husk.burst))
			burst_taken += through
			score -= through * 1.3
			if burst_taken >= player.hp:
				score -= 1000.0
	# A Hound killed by this card shrinks the rest of the pack's bites.
	# Every enemy in a Pack fight is a Hound; one already doomed by Poison or Scorch is out of the forecast.
	var fallen := 0
	if visible.enemies.any(func(enemy): return enemy.intent != null and enemy.intent.kind == "pack"):
		for index in range(enemies.size()):
			var before: Dictionary = visible.enemies[index]
			if before.hp > 0 and enemies[index].hp <= 0 and before.hp - before.status.poison - before.status.scorch > 0:
				fallen += 1
	if fallen > 0:
		for index in range(enemies.size()):
			var biting: Variant = enemies[index].intent
			if biting != null and biting.kind == "pack" and enemies[index].hp > 0:
				var pack_left := maxi(0, int(biting.pack) - fallen)
				biting.amount = biting.lone_amount + roundi(float(biting.amount - biting.lone_amount) * pack_left / maxf(1.0, biting.pack))
	for index in range(enemies.size()):
		var copying: Variant = enemies[index].intent
		if copying == null or not copying.has("mimic") or enemies[index].hp <= 0:
			continue
		# Playing this card sets what the Mimic copies; only an Attack makes it strike.
		if card.type == "attack":
			copying.kind = "attack"
			copying.amount = copying.mimic_attack
		else:
			copying.kind = "block"
			copying.amount = 0
	var after_incoming := _incoming(enemies, int(player.block) + block_gain)
	var after_recoil := _recoil(enemies, int(player.block) + block_gain)
	score += maxi(0, initial_incoming - after_incoming) * 1.2
	score += _kept_value(visible, after_incoming, int(player.block) + block_gain, int(visible.get("set_block", 0)) + set_gain) \
		- _kept_value(visible, initial_incoming, int(player.block), int(visible.get("set_block", 0)))
	if block_gain < 0:
		score -= maxi(0, mini(after_incoming, int(player.block)) - maxi(0, int(player.block) + block_gain)) * 1.25
	score += maxi(0, after_recoil - initial_recoil) * 0.8
	# Lost Block was already charged above.
	score += mini(maxi(0, block_gain), maxi(0, after_incoming - int(player.block))) * 1.25
	for index in range(enemies.size()):
		var prior: Variant = visible.enemies[index].intent
		if prior == null or prior.kind != "hot_rivet":
			continue
		var attacker: Dictionary = enemies[index]
		var scorch := mini(prior.cap, maxi(0, int(attacker.intent.amount) - int(player.block) - block_gain)) \
			if attacker.hp > 0 and attacker.intent != null else 0
		score += maxi(0, prior.scorch - scorch) * 1.2
	if raises_pressure:
		var prior_gap := maxi(0, initial_incoming - int(player.block))
		var resulting_gap := maxi(0, after_incoming - int(player.block) - block_gain)
		score -= maxi(0, resulting_gap - prior_gap) * 1.6
	if card.card == "dross" and visible.counts.draw < 5:
		score += 2.4
	if card.get("exhaust", false):
		score += float(visible.get("exhaust_strength", 0)) * 2.3
	# Cost is an opportunity cost; zero-cost setup can precede stronger plays.
	score -= card.cost * 1.6
	return score

# What Block left after the enemies act is worth when Set keeps it for the next turn.
# Steady value of a Bell power for the rest of a fight.
const BELL_MOD_VALUES := {"brass": 6.5, "echo": 0.6, "sanctuary": 6.0, "silent": 1.3, "vesper": 5.0, "crescendo": 7.0,
	"hymn": 7.0, "consecrate": 8.0, "double": 5.5}

# Scores one Bell step and queues what the Bell would ring as ordinary steps, so damage, Block and
# draws are counted the same way as the card's own. Peals that do not ring yet still count for a little.
static func _bell_step(effect: Dictionary, target: int, bell: Dictionary, card: Dictionary, visible: Dictionary,
		steps: Array, cursor: int) -> float:
	if bell.is_empty():
		match effect.get("op", ""):
			"attack_peals":
				_insert_effects(steps, cursor, [{"kind": "attack", "amount": effect.amount}], target)
			"block_peals":
				_insert_effects(steps, cursor, [{"kind": "block", "amount": effect.amount}], target)
		return 0.0
	var score := 0.0
	var added := []
	match effect.kind:
		"bell_tone":
			if not str(effect.tone).is_empty():
				added.append(effect.tone)
		"bell":
			match effect.op:
				"peal":
					added.append_array(effect.tones)
				"missing":
					for _step in range(effect.amount):
						added.append(Rules.missing_tone(bell.peals + added))
				"ring":
					if bell.peals.size() >= effect.amount:
						score += _bell_ring(bell, target, steps, cursor)
				"tune":
					var peals: Array = bell.peals
					for index in range(peals.size() - 1, -1, -1):
						if peals.count(peals[index]) > 1:
							peals[index] = Rules.missing_tone(peals)
							score += 2.5
							break
				"mod":
					var fight_left: int = visible.enemies.reduce(func(total, enemy): return total + maxi(0, int(enemy.hp)), 0)
					var value: float = BELL_MOD_VALUES.get(effect.mod, 2.0) * effect.amount
					if effect.mod in ["echo"]:
						value *= 4.0 * maxf(1.0, float(bell.peals.count("silver")))
					score += value * (1.0 if fight_left > 40 else 0.4)
					bell[effect.mod] = int(bell.get(effect.mod, 0)) + effect.amount
				"if_tone":
					if bell.peals.has(effect.tone):
						_insert_effects(steps, cursor, effect.effects, target)
				"if_tones":
					var tones := []
					for tone in bell.peals:
						if not tones.has(tone):
							tones.append(tone)
					if tones.size() >= effect.amount:
						_insert_effects(steps, cursor, effect.effects, target)
				"attack_peals":
					_insert_effects(steps, cursor, [{"kind": "attack", "amount": effect.amount + int(effect.bonus) * bell.peals.size()}], target)
				"block_peals":
					_insert_effects(steps, cursor, [{"kind": "block", "amount": effect.amount + int(effect.bonus) * bell.peals.size()}], target)
				"draw_tones":
					var tones := []
					for tone in bell.peals:
						if not tones.has(tone):
							tones.append(tone)
					_insert_effects(steps, cursor, [{"kind": "draw", "amount": effect.amount * tones.size()}], target)
				"exhaust_top":
					score += 1.2 * effect.amount
				"exhaust_hand":
					var others: Array = visible.hand.filter(func(other): return other.uid != card.uid)
					var attacks := others.filter(func(other): return other.type == "attack").size()
					for other in others:
						added.append(Rules.peal_tone(other.type))
						if other.type != "attack" and not other.get("unplayable", false):
							score -= 3.5
					added = added.filter(func(tone): return not str(tone).is_empty())
					if attacks > 0:
						var alive: int = visible.enemies.filter(func(enemy): return enemy.hp > 0).size()
						score += attacks * effect.amount * alive * 0.9
	for tone in added:
		bell.peals.append(tone)
		score += 1.1
		if bell.peals.size() >= Rules.BELL_RING_SIZE:
			score += _bell_ring(bell, target, steps, cursor)
	return score

static func _bell_ring(bell: Dictionary, target: int, steps: Array, cursor: int) -> float:
	var tones: Array = bell.peals.slice(0, Rules.BELL_RING_SIZE)
	bell.peals = bell.peals.slice(tones.size())
	var pay := Rules.bell_payout(bell, tones)
	var rings := 2 if int(bell.get("double", 0)) > 0 else 1
	var queued := []
	for _ring in range(rings):
		if pay.damage + pay.echo > 0:
			queued.append({"kind": "area", "amount": pay.damage + pay.echo})
		if pay.block > 0:
			queued.append({"kind": "block", "amount": pay.block})
		if pay.draw > 0:
			queued.append({"kind": "draw", "amount": pay.draw})
		if pay.energy > 0:
			queued.append({"kind": "energy", "amount": pay.energy})
	bell.double = 0
	bell.echo = 0
	_insert_effects(steps, cursor, queued, target)
	# Each Peal used up was already counted as progress.
	return -1.1 * tones.size() + (2.0 if pay.chord else 0.0)

static func _kept_value(visible: Dictionary, incoming: int, block: int, held_over: int) -> float:
	var kept := mini(maxi(0, block - incoming), held_over)
	var value := kept * 0.75
	for pane in visible.get("kept_blast", []):
		value += Rules.kept_damage(pane, kept) * 0.9 * visible.enemies.filter(func(enemy): return enemy.hp > 0).size()
	return value

# Power damage to every enemy. Strength does not change it; Glaze, Shell and Block do.
static func _spark(enemies: Array, amount: int) -> float:
	var score := 0.0
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		var hit := amount
		if enemy.has("shell"):
			hit = mini(hit, int(enemy.shell))
		if enemy.get("glaze", {}).get("layers", 0) > 0:
			hit -= mini(hit, enemy.glaze.absorb)
			enemy.glaze.layers -= 1
		var guarded: bool = enemy.block > 0 and enemy.intent != null and enemy.intent.kind == "charged_attack"
		var absorbed := mini(enemy.block, hit)
		var dealt := mini(enemy.hp, hit - absorbed)
		enemy.block -= absorbed
		enemy.hp -= dealt
		score += dealt + absorbed * 0.12 + (5.0 if enemy.hp == 0 else 0.0)
		if enemy.hp > 0 and guarded and enemy.block == 0:
			enemy.intent = {"kind": "recover", "amount": 0}
	return score

# Free Motes still in hand would raise this card if played first.
static func _motes_waiting(visible: Dictionary, effect: Dictionary) -> int:
	var played: int = visible.get("motes_played", 0)
	var waiting: int = visible.hand.filter(func(other): return other.card == Rules.MOTE).size()
	return Rules.exhaust_bonus(effect, played + waiting) - Rules.exhaust_bonus(effect, played)

static func _shards_waiting(visible: Dictionary, effect: Dictionary) -> int:
	var played: int = visible.get("shards_played", 0)
	var waiting: int = visible.hand.filter(func(other): return other.card == Rules.SHARD).size()
	return Rules.exhaust_bonus(effect, played + waiting) - Rules.exhaust_bonus(effect, played)

static func _insert_effects(steps: Array, start: int, effects: Array, target: int) -> void:
	for index in range(effects.size()):
		steps.insert(start + index, {"effect": effects[index], "target": target})

# How much a held card in view would grow from this many extra turns.
static func _winding(card: Dictionary, turns: int) -> float:
	var growth := 0.0
	for effect in card.effects:
		if effect.kind in Rules.HELD_EFFECTS:
			growth += Rules.held_bonus(effect, card.get("held", 0) + turns) - Rules.held_bonus(effect, card.get("held", 0))
	return growth

static func _omen_value(effects: Array, target: int, enemies: Array, player: Dictionary) -> float:
	var score := 0.0
	var enemy: Dictionary = enemies[target] if target >= 0 else {}
	var living := not enemy.is_empty() and int(enemy.hp) > 0
	var brace: bool = living and enemy.intent != null and enemy.intent.kind == "brace"
	for effect in effects:
		var amount: int = effect.amount
		match effect.kind:
			"attack", "attack_guard", "strip_block":
				if not living:
					continue
				var guarding: bool = enemy.intent != null and enemy.intent.kind in ["brace", "block"]
				var guard: int = enemy.intent.amount if guarding else 0
				guard += _linked_block(enemies, enemy.name)
				var raw: int = amount + (effect.get("bonus", 0) if guard > 0 else 0)
				var hits := int(effect.get("hits", 1))
				var damage := mini(_attack_damage(raw, player.status, enemy.status), int(enemy.get("shell", 9999)))
				var impact := damage * hits - _scheduled_glaze(enemy, damage, hits)
				if effect.kind == "strip_block":
					impact = mini(guard, amount)
				score += mini(int(enemy.hp), maxi(0, impact - guard)) * 0.78 + mini(guard, impact) * 0.48
				if brace and impact >= guard:
					score += 9.0
			"area":
				for unit in enemies:
					if unit.hp > 0:
						var damage := mini(_attack_damage(amount, player.status, unit.status), int(unit.get("shell", 9999)))
						damage -= _scheduled_glaze(unit, damage, 1)
						var absorbed := mini(damage, _linked_block(enemies, unit.name))
						score += mini(int(unit.hp), damage - absorbed) * 0.72 + absorbed * 0.48
			"block": score += (amount + int(player.status.dexterity)) * 0.68
			"heal": score += mini(amount, player.maxHp - player.hp) * 0.9
			"draw": score += amount * 1.4
			"energy": score += amount * 2.6
			"status":
				if effect.target == "self" or living:
					score += amount * float({"strength": 3.1, "dexterity": 2.7, "weak": 2.4 if brace else 1.5,
						"vulnerable": 2.2, "poison": 1.4}.get(effect.status, 0.0))
			"area_status":
				var status_value: float = {"weak": 1.5, "vulnerable": 2.2, "poison": 1.4}.get(effect.status, 0.0)
				score += amount * status_value * enemies.filter(func(unit): return unit.hp > 0).size()
	return score

static func _scheduled_glaze(enemy: Dictionary, damage: int, hits: int) -> int:
	if enemy.intent != null and enemy.intent.kind == "refire":
		return mini(damage, enemy.intent.absorb) * mini(hits, enemy.intent.amount)
	var glaze: Dictionary = enemy.get("glaze", {})
	return mini(damage, glaze.get("absorb", 0)) * mini(hits, glaze.get("layers", 0))

static func _linked_block(enemies: Array, recipient: String) -> int:
	var total := 0
	for ally in enemies:
		if ally.hp > int(ally.status.poison) + int(ally.status.scorch) and ally.intent != null \
				and ally.intent.kind == "ward_ally" and ally.intent.get("recipient", "") == recipient:
			total += int(ally.intent.amount)
	return total

static func _attack_damage(amount: int, attacker_status: Dictionary, defender_status: Dictionary) -> int:
	var base := maxi(0, amount + int(attacker_status.strength))
	var weak := 3 if attacker_status.weak > 0 else 4
	var vulnerable := 3 if defender_status.vulnerable > 0 else 2
	return (base * weak * vulnerable) / 8

# What a hit of this size is worth against one enemy now.
static func _hit_value(enemy: Dictionary, amount: int) -> float:
	var dealt := maxi(0, amount - int(enemy.block))
	return mini(int(enemy.hp), dealt) * 0.63 + (12.0 if dealt >= enemy.hp else 0.0)

static func _cards_waiting(visible: Dictionary, extra: int) -> bool:
	return visible.hand.any(func(card): return not card.get("unplayable", false) \
		and card.cost > visible.energy and card.cost <= visible.energy + extra)

# Scores for the alchemy potions (version 122). Potions that pay best at the end of a turn are in _closing_brew.
static func _alchemy_score(id: String, visible: Dictionary, living: Array[int], gap: int, total_hp: int, attacks: bool) -> Dictionary:
	var player: Dictionary = visible.player
	var record: Dictionary = visible.get("alchemy", {})
	var missing: int = player.maxHp - player.hp
	var hand: Array = visible.hand
	var playable: Array = hand.filter(func(card): return not card.get("unplayable", false) and card.cost <= visible.energy)
	var fresh_turn: bool = visible.energy >= 3
	match id:
		"bottledYesterday":
			var back: int = mini(record.get("returnable", 0), 10 - hand.size())
			return {"score": back * 2.6 if back >= 2 else 0.0}
		"lullabySyrup":
			var best := {"score": 0.0}
			for index in living:
				var intent: Variant = visible.enemies[index].intent
				if intent != null and _direct_attack(intent):
					var amount := int(intent.amount) * int(intent.get("hits", 1))
					var score := mini(gap, amount) * 0.9 + amount * 0.25 + (10.0 if gap >= player.hp else 0.0)
					if amount >= 8 and score > best.score:
						best = {"score": score, "target": index}
			return best
		"leechLacquer":
			var best := {"score": 0.0}
			for index in living:
				var enemy: Dictionary = visible.enemies[index]
				if enemy.hp >= 25 and visible.turn <= 3:
					var score := 4.5 + (2.0 if enemy.intent != null and _direct_attack(enemy.intent) else 0.0) + int(enemy.intent.get("hits", 1) if enemy.intent != null else 1) * 0.5
					if score > best.score:
						best = {"score": score, "target": index}
			return best
		"hourglassSand":
			var healed := mini(mini(20, maxi(6, int(record.get("hp_lost", 0)))), missing)
			return {"score": healed * 0.62 + (10.0 if gap >= player.hp and healed > 0 else 0.0) if healed >= 9 or gap >= player.hp else 0.0}
		"ladderTonic":
			return {"score": mini(6, int(visible.turn) + 1) * 1.6 if attacks and total_hp >= 30 else 0.0}
		"turnaboutTonic":
			var status: Dictionary = player.status
			var value: float = (1.8 if status.weak > 0 else 0.0) + (1.8 if status.vulnerable > 0 else 0.0) + (status.poison + status.scorch) * 0.8
			var target := -1
			for index in living:
				if target < 0 or visible.enemies[index].hp > visible.enemies[target].hp:
					target = index
			return {"score": value + 4.0 if total_hp >= 30 and attacks else value + 2.0, "target": target}
		"mimicWine":
			var cost := 0
			for card in hand:
				if not card.get("unplayable", false):
					cost = maxi(cost, int(card.cost))
			return {"score": cost * 3.0 + 1.5 if cost >= 1 and hand.size() < 10 else 0.0}
		"rotBloom":
			var best := {"score": 0.0}
			for index in living:
				var poison: int = visible.enemies[index].status.poison + 6
				var score := minf(poison * 1.5, visible.enemies[index].hp * 0.5) * 0.63 + poison * (living.size() - 1) * 0.55
				if visible.enemies[index].hp >= 20 and score > best.score:
					best = {"score": score, "target": index}
			return best
		"plumbShot":
			return {"score": minf(20.0, total_hp) * 0.5 if total_hp >= 30 else 0.0}
		"kindlingJar":
			return {"score": 6.4 if _cards_waiting(visible, 1) or (fresh_turn and visible.turn <= 2) else 0.0}
		"creditBrandy":
			return {"score": 6.6 if player.hp > 15 and _cards_waiting(visible, 3) else 0.0}
		"bloodTithe":
			return {"score": 6.5 if player.hp > 20 and (_cards_waiting(visible, 2) or hand.size() <= 4) else 0.0}
		"quicksilver":
			var paid: int = hand.filter(func(card): return not card.get("unplayable", false) and card.cost >= 1).size()
			return {"score": paid * 2.0 if fresh_turn and paid >= 3 else 0.0}
		"lyeWash":
			var junk: int = hand.filter(func(card): return card.type in ["status", "curse"]).size()
			return {"score": 5.0 + junk * 2.0 if junk >= 1 or (hand.size() <= 5 and visible.energy >= 2) else 0.0}
		"bellSalts":
			var score := 0.0
			for index in living:
				score += _hit_value(visible.enemies[index], 2 * hand.size())
			return {"score": score if hand.size() >= 5 else 0.0}
		"encoreTea":
			var healed := mini(mini(20, 6 + int(record.get("plays", 0))), missing)
			return {"score": healed * 0.62 if healed >= 10 else (12.0 if gap >= player.hp and healed > 0 else 0.0)}
		"glassblowersBreath", "copperFilings":
			return {"score": 6.5 if fresh_turn and hand.size() <= 6 and total_hp >= 25 else 0.0}
		"tradeWinds":
			var stuck: int = hand.filter(func(card): return card.get("unplayable", false) or card.cost > visible.energy).size()
			return {"score": 4.0 + stuck * 1.5 if stuck >= 2 and hand.size() >= 4 else 0.0}
		"bottledStorm":
			var score := 0.0
			for index in living:
				score += mini(18, int(visible.enemies[index].hp)) * 0.4
			return {"score": score if visible.turn <= 4 else 0.0}
		"lostAndFound":
			return {"score": 6.5 if visible.counts.get("exhaust", 0) >= 2 and hand.size() <= 8 else 0.0}
		"spiteDraught":
			var best := {"score": 0.0}
			var spite := mini(30, missing)
			for index in living:
				var score := _hit_value(visible.enemies[index], spite)
				if spite >= 15 and score > best.score:
					best = {"score": score, "target": index}
			return best
		"secondWind":
			if player.hp * 2 <= player.maxHp:
				return {"score": 13.0 if gap >= player.hp else 9.3}
			return {"score": mini(gap, 12) * 0.8 + (10.0 if gap >= player.hp else 0.0) if gap >= 8 else 0.0}
		"rhythmOil":
			return {"score": minf(gap, 3.0 * playable.size()) * 0.9 + 2.0 if fresh_turn and playable.size() >= 3 and gap > 0 else 0.0}
		"kinshipSalts":
			var types := {}
			for card in hand:
				types[card.type] = true
			return {"score": 6.5 if types.size() >= 2 and _cards_waiting(visible, types.size()) else 0.0}
		"spareHand":
			return {"score": 6.5 if hand.size() <= 4 and visible.energy >= 2 else 0.0}
		"patienceTea", "slowBalm":
			return {"score": 6.5 if visible.turn <= 2 and total_hp >= 40 else 0.0}
		"breakerOil":
			var best := {"score": 0.0}
			for index in living:
				var enemy: Dictionary = visible.enemies[index]
				var score: float = _hit_value(enemy, 8 + 2 * int(enemy.block)) + int(enemy.block) * 0.4
				if score > best.score:
					best = {"score": score, "target": index}
			return best
		"smellingSalts":
			var attackers := 0
			for index in living:
				if visible.enemies[index].intent != null and _direct_attack(visible.enemies[index].intent):
					attackers += 1
			return {"score": attackers * (2.5 + mini(gap, 5) * 0.6) + (1.5 if _cards_waiting(visible, attackers) else 0.0) if attackers >= 1 else 0.0}
	return {}

# Potions that pay best once the turn's cards are played.
static func _closing_brew(visible: Dictionary, living: Array[int]) -> Dictionary:
	var player: Dictionary = visible.player
	var record: Dictionary = visible.get("alchemy", {})
	var gap := maxi(0, _incoming(visible.enemies, player.block) - player.block)
	var leftover: int = visible.hand.size()
	# In real danger, any defensive potion is better kept in the fight than in the belt.
	var danger: bool = gap > 0 and (gap >= player.hp or gap * 3 >= player.hp)
	for slot in range(visible.get("potions", []).size()):
		var potion: Variant = visible.potions[slot]
		if potion == null:
			continue
		match potion.id:
			"echoDraught":
				var echo: Dictionary = record.get("echo", {})
				if not echo.is_empty() and echo.type != "power" and (echo.type == "attack" or gap > 0):
					return {"type": "potion", "slot": slot}
			"shatterglassTonic":
				var score := 0.0
				for index in living:
					score += _hit_value(visible.enemies[index], int(player.block))
				if score >= 6.0:
					return {"type": "potion", "slot": slot}
			"doublingDram":
				if player.block >= 4 and gap > 0:
					return {"type": "potion", "slot": slot}
			"amberSyrup":
				if gap >= 4 or visible.hand.filter(func(card): return not card.get("unplayable", false) and card.cost > 0).size() >= 3:
					return {"type": "potion", "slot": slot}
			"pactOfAsh":
				var score := 0.0
				for index in living:
					score += _hit_value(visible.enemies[index], 6 * leftover)
				if leftover >= 2 and score >= 6.0:
					return {"type": "potion", "slot": slot}
			"secondWind", "smellingSalts", "lullabySyrup", "hourglassSand", "encoreTea":
				if danger:
					var action := {"type": "potion", "slot": slot}
					if potion.get("target", false):
						var strongest := living[0]
						for index in living:
							var intent: Variant = visible.enemies[index].intent
							if intent != null and _direct_attack(intent) and int(intent.amount) * int(intent.get("hits", 1)) > 0:
								strongest = index
						action["target"] = strongest
					return action
			"tradeWinds":
				if leftover >= 4 and visible.hand.any(func(card): return not card.get("unplayable", false) and card.cost > 0 and card.cost <= leftover / 2):
					return {"type": "potion", "slot": slot}
	return {}

# --- The Glasswright's Crucible --------------------------------------------------------------------
# Steady value of a Crucible power for the rest of a fight.
const CRUCIBLE_MOD_VALUES := {"tempered": 4.0, "deep": 4.0, "oculus": 9.0, "magnum": 3.5, "annealed": 7.0, "heart": 5.0,
	"glow": 5.0, "coals": 2.2}

static func _fight_left(visible: Dictionary) -> float:
	var total: int = visible.enemies.reduce(func(sum, enemy): return sum + maxi(0, int(enemy.hp)), 0)
	return clampf(total / 18.0, 0.5, 6.0)

# Copies the Crucible for this card's estimate and adds the furnace's tint to plain damage and Block.
static func _crucible_prepare(steps: Array, visible: Dictionary) -> Dictionary:
	if not visible.has("crucible"):
		return {}
	var crucible: Dictionary = visible.crucible.duplicate(true)
	crucible["heat_now"] = int(visible.player.get("heat", 0))
	_tint_steps(steps, 0, crucible)
	return crucible

static func _tint_steps(steps: Array, start: int, crucible: Dictionary) -> void:
	for index in range(start, steps.size()):
		var effect: Dictionary = steps[index].effect
		var bonus := Rules.crucible_tint_bonus(crucible, effect.kind)
		if bonus > 0:
			effect = effect.duplicate(true)
			effect.amount = int(effect.amount) + bonus
			steps[index] = {"effect": effect, "target": steps[index].target}

static func _insert_tinted(steps: Array, cursor: int, effects: Array, target: int, crucible: Dictionary) -> void:
	_insert_effects(steps, cursor, effects, target)
	var tinted := steps.slice(cursor, cursor + effects.size())
	_tint_steps(tinted, 0, crucible)
	for index in range(tinted.size()):
		steps[cursor + index] = tinted[index]

# What one point of Heat is worth as progress toward a vent.
static func _heat_value(crucible: Dictionary, visible: Dictionary) -> float:
	var alive: int = visible.enemies.filter(func(enemy): return enemy.hp > 0).size()
	var annealed: bool = int(crucible.get("annealed", 0)) > 0
	var vent: float = Rules.CRUCIBLE_VENT_DAMAGE * alive * (2.0 if annealed else 1.0) - (0.0 if annealed else 4.0) \
		+ int(crucible.get("glow", 0)) * 6.0
	return clampf(vent / Rules.CRUCIBLE_HEAT_LIMIT * 0.6, 0.15, 2.5)

static func _crucible_step(effect: Dictionary, target: int, crucible: Dictionary, card: Dictionary, visible: Dictionary,
		steps: Array, cursor: int) -> float:
	var amount: int = effect.amount
	if crucible.is_empty():
		if effect.op in ["attack", "attack_fuses", "attack_tints", "attack_heat"]:
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount}], target)
		elif effect.op in ["block", "block_heat"]:
			_insert_effects(steps, cursor, [{"kind": "block", "amount": amount}], target)
		return 0.0
	var red := Rules.crucible_tint_bonus(crucible, "attack")
	var blue := Rules.crucible_tint_bonus(crucible, "block")
	var heat: int = crucible.heat_now
	var per_heat := _heat_value(crucible, visible)
	var longer := 1.0 if _fight_left(visible) > 2.0 else 0.35
	match effect.op:
		"heat":
			var before := heat
			heat = mini(Rules.CRUCIBLE_HEAT_LIMIT, heat + amount)
			if heat >= Rules.CRUCIBLE_HEAT_LIMIT:
				var annealed: bool = int(crucible.annealed) > 0
				var vent := [{"kind": "area", "amount": Rules.CRUCIBLE_VENT_DAMAGE * (2 if annealed else 1)}]
				if not annealed:
					vent.append({"kind": "crucible", "op": "vent_burn", "amount": Rules.CRUCIBLE_VENT_SELF})
				for _glow in range(int(crucible.glow)):
					vent.append({"kind": "block", "amount": Rules.CRUCIBLE_GLOW_BLOCK})
					vent.append({"kind": "draw", "amount": 1})
				_insert_effects(steps, cursor, vent, target)
				heat = mini(int(crucible.heart), Rules.CRUCIBLE_HEAT_LIMIT - 1)
			crucible.heat_now = heat
			return (heat - before) * per_heat
		"attack":
			var bonus: int = int(effect.get("bonus", 0)) if effect.has("tint") and Rules.crucible_has_tint(crucible, effect.tint) else 0
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount + bonus + red, "hits": effect.get("hits", 1)}], target)
		"block":
			var bonus: int = int(effect.get("bonus", 0)) if effect.has("tint") and Rules.crucible_has_tint(crucible, effect.tint) else 0
			_insert_effects(steps, cursor, [{"kind": "block", "amount": amount + bonus + blue}], target)
		"if_tint":
			if Rules.crucible_has_tint(crucible, effect.tint):
				_insert_tinted(steps, cursor, effect.effects, target, crucible)
		"cool":
			if heat >= amount:
				crucible.heat_now = heat - amount
				_insert_tinted(steps, cursor, effect.effects, target, crucible)
				return -amount * per_heat
			return -1.5
		"fuse_free":
			crucible.free = int(crucible.free) + amount
			return 1.8 if int(crucible.fuses) > 0 else 0.3
		"fuse_more":
			crucible.fuses = int(crucible.fuses) + amount
			return 3.5 * longer * amount
		"mod":
			var value: float = CRUCIBLE_MOD_VALUES.get(effect.mod, 2.0) * (amount if effect.mod in ["coals"] else 1)
			if effect.mod == "deep" and Rules.crucible_tints(crucible) == 0:
				value *= 0.5
			if effect.mod == "tempered" and int(crucible.fuses) == 0:
				value *= 0.15
			if effect.mod == "annealed" or effect.mod == "glow":
				value *= 1.0 + 0.4 * visible.enemies.filter(func(enemy): return enemy.hp > 0).size()
			crucible[effect.mod] = int(crucible.get(effect.mod, 0)) + amount
			return value * (1.0 if _fight_left(visible) > 2.5 else 0.3)
		"attack_fuses":
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount + int(effect.bonus) * int(crucible.fused) + red}], target)
		"attack_tints":
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount + int(effect.bonus) * Rules.crucible_tints(crucible) + red}], target)
		"area_seen":
			_insert_effects(steps, cursor, [{"kind": "area", "amount": amount + int(effect.bonus) * Rules.crucible_tints(crucible) + red}], target)
		"turn_tint":
			var missing: Array = Rules.TINTS.filter(func(tint): return not Rules.crucible_has_tint(crucible, tint))
			if missing.is_empty():
				return 0.0
			crucible.seen = crucible.seen + [missing[0]]
			crucible.tint = missing[0]
			return minf(_tint_value(missing[0], crucible, visible), 8.0)
		"block_heat":
			_insert_effects(steps, cursor, [{"kind": "block", "amount": amount + int(effect.get("bonus", 1)) * heat + blue}], target)
			crucible.heat_now = 0
			return -heat * per_heat
		"attack_heat":
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": amount + int(effect.bonus) * heat + red}], target)
			crucible.heat_now = 0
			return -heat * per_heat
		"vent_burn":
			if int(visible.player.hp) + int(visible.player.block) <= amount:
				return -1000.0
			return -amount * (0.5 if int(visible.player.block) >= amount else 1.2)
		"fuse_hand":
			var others: Array = visible.hand.filter(func(other): return other.uid != card.uid and Rules.can_fuse(other))
			if others.size() < 2:
				return -4.0
			var total: int = others.reduce(func(sum, other): return sum + int(other.cost), 0) - amount
			var spare: int = visible.energy - card.cost
			return 2.0 + others.size() * 1.5 + (3.0 if total <= spare else -1.0)
	return 0.0

# What a furnace tint is worth per turn of the fight left.
static func _tint_value(tint: String, crucible: Dictionary, visible: Dictionary) -> float:
	if tint.is_empty():
		return 0.0
	var scale := 1.0 + int(crucible.get("deep", 0))
	var per_turn: float = {"red": 3.0, "blue": 2.0, "gold": 2.6}.get(tint, 0.0) * scale
	var panes := 0
	for other in visible.hand:
		for effect in other.effects:
			if effect.kind == "crucible" and effect.get("tint", "") == tint:
				panes += 1
	return per_turn * _fight_left(visible) + panes * 2.5

static func _fused_gain(card: Dictionary) -> float:
	var gain := 0.0
	for effect in card.effects:
		if effect.kind != "crucible":
			continue
		if effect.has("fused"):
			gain += (int(effect.fused) - int(effect.amount)) * (0.68 if effect.op == "block" else 1.0)
		elif effect.op == "if_fused":
			gain += 1.5
	return gain

static func _fuse_kind(card: Dictionary) -> String:
	if card.has("fused") and card.get("tint", "") != "":
		return {"red": "attack", "blue": "skill"}.get(card.tint, "mixed")
	return str(card.type)

# Fuses the best pair in hand when the tint and the fused card are worth the Energy for the rest of the fight.
static func _crucible_fuse(visible: Dictionary, ending: bool) -> Dictionary:
	var crucible: Dictionary = visible.get("crucible", {})
	if crucible.is_empty() or int(crucible.fuses) <= 0 or visible.energy < int(crucible.fuse_cost):
		return {}
	# A paid Fuse waits for spare Energy at the end of a turn.
	if not ending and int(crucible.fuse_cost) > 0:
		return {}
	var candidates: Array = visible.hand.filter(func(card): return Rules.can_fuse(card))
	if candidates.size() < 2:
		return {}
	var left := _fight_left(visible)
	var spare: int = visible.energy - int(crucible.fuse_cost)
	var best := 2.5 if int(crucible.fuses) == 1 else 1.0
	var action := {}
	for i in range(candidates.size()):
		for j in range(i + 1, candidates.size()):
			var first: Dictionary = candidates[i]
			var second: Dictionary = candidates[j]
			var tint := Rules.fuse_tint([_fuse_kind(first), _fuse_kind(second)])
			var score := 0.0
			if not Rules.crucible_has_tint(crucible, tint):
				score += _tint_value(tint, crucible, visible)
			score += (_fused_gain(first) + _fused_gain(second)) * minf(2.0, 0.6 + left * 0.3)
			var cost: int = int(first.cost) + int(second.cost)
			# Tempered Hand: Strength for the rest of the fight.
			score += int(crucible.get("tempered", 0)) * 1.2 * left
			# Energy left at the end of a turn is otherwise lost.
			score -= 0.0 if ending else int(crucible.fuse_cost) * 3.0
			if cost > 3:
				score -= 12.0
			elif cost > spare and not ending:
				# Neither half can be played this turn.
				score -= 3.0 + 1.5 * (cost - spare)
			# A fused card is played less often once the fight is nearly over.
			score -= 2.0 if left < 1.5 else 0.0
			if score > best:
				best = score
				action = {"type": "fuse", "uids": [first.uid, second.uid]}
	return action
# --- The Starreader's Orrery (version 136) -------------------------------------------------------

# Roughly how many more turns this fight lasts, read from the enemies' remaining HP.
static func _fight_turns(visible: Dictionary) -> float:
	var left: int = visible.enemies.reduce(func(total, enemy): return total + maxi(0, int(enemy.hp)), 0)
	return clampf(left / 28.0, 0.4, 4.0)

static func _star_value(star: Dictionary, visible: Dictionary) -> float:
	var orrery: Dictionary = visible.get("orrery", {})
	var turns := _fight_turns(visible)
	var alive: int = visible.enemies.filter(func(enemy): return enemy.hp > 0).size()
	var value: float = {"strength": 1.6, "dexterity": 1.4, "dawn_block": 0.35 * star.amount, "dawn_area": 0.3 * star.amount * alive,
		"dawn_draw": 1.6, "crown": 0.9}.get(star.boon, 1.0) * turns
	return minf(9.0, value * (2.0 if int(orrery.get("zodiac", 0)) > 0 else 1.0))

# Playing a card that advances a Constellation, which the rest of the hand can finish this turn, comes first.
static func _star_order(card: Dictionary, hand: Array, visible: Dictionary) -> float:
	var orrery: Dictionary = visible.get("orrery", {})
	if orrery.is_empty():
		return 0.0
	var wild := _orrery_op(card, "wild")
	var score := 0.0
	for star in orrery.stars:
		if star.done or not (wild or star.pattern[star.progress] == card.type):
			continue
		var rest: Array = star.pattern.slice(int(star.progress) + 1)
		if rest.is_empty():
			score += _star_value(star, visible)
			continue
		var spare: int = visible.energy - card.cost
		var used := [card.uid]
		var feasible := true
		for step in rest:
			var pick := {}
			for other in hand:
				if other.uid in used or other.get("unplayable", false) or not (other.type == step or _orrery_op(other, "wild")):
					continue
				if pick.is_empty() or other.cost < pick.cost:
					pick = other
			if pick.is_empty() or pick.cost > spare:
				feasible = false
				break
			spare -= int(pick.cost)
			used.append(pick.uid)
		if feasible:
			score += _star_value(star, visible) * 0.55
	return score

static func _orrery_op(card: Dictionary, op: String) -> bool:
	return card.get("effects", []).any(func(effect): return effect.get("kind") == "orrery" and effect.get("op") == op)

static func _orrery_holds(effect: Dictionary, card: Dictionary, orrery: Dictionary) -> bool:
	if orrery.is_empty():
		return false
	match effect.get("when", ""):
		"shown_cost":
			return orrery.cards.any(func(other): return other.uid != card.uid and int(other.cost) == int(effect.cost))
		"matched":
			return orrery.matched
		"eclipsed":
			return int(orrery.eclipsed) > 0
		"from_orrery":
			return card.get("from_orrery", false)
		"starred":
			return int(orrery.finished) > 0
	return false

const ORRERY_MOD_VALUES := {"umbra": 0.9, "astrolabe": 4.0, "atlas": 1.3, "total": 7.0, "black_sun": 0.7, "far_sight": 3.0, "zodiac": 3.0}

# Scores one Orrery step, queueing plain attacks, Block and draws in its place where it can.
static func _orrery_step(effect: Dictionary, target: int, card: Dictionary, visible: Dictionary, steps: Array, cursor: int) -> float:
	var orrery: Dictionary = visible.get("orrery", {})
	var amount: int = effect.amount
	match effect.op:
		"attack", "block", "area":
			var plain := {"kind": effect.op, "amount": amount + (int(effect.get("bonus", 0)) if _orrery_holds(effect, card, orrery) else 0)}
			if effect.has("hits"):
				plain["hits"] = effect.hits
			_insert_effects(steps, cursor, [plain], target)
		"attack_per":
			var total := amount
			if effect.per == "stars":
				total = amount + int(effect.bonus) * int(orrery.get("finished", 0))
			elif not orrery.is_empty():
				var shown: Array = orrery.cards.filter(func(other): return other.uid != card.uid)
				if card.get("from_orrery", false):
					shown = [card] + shown
				var matching: int = shown.size() if orrery.get("aligned_turn", -1) == visible.get("turn", 0) \
					else shown.filter(func(other): return not shown.is_empty() and int(other.cost) == int(shown[0].cost)).size()
				total = amount * matching
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": total}], target)
		"if":
			if _orrery_holds(effect, card, orrery):
				_insert_effects(steps, cursor, effect.effects, target)
		"take":
			_insert_effects(steps, cursor, [{"kind": "draw", "amount": amount}], target)
			if effect.get("free", false) and not orrery.is_empty():
				var saved := 0
				for index in range(mini(amount, orrery.cards.size())):
					saved += int(orrery.cards[index].cost)
				return saved * 1.8
		"sink":
			return 0.3
		"free_reorder":
			return 0.4
		"free_reach":
			return 1.5 if visible.energy - card.cost >= 1 and not orrery.get("cards", []).is_empty() else 0.3
		"align":
			if not orrery.is_empty() and int(orrery.eclipses) > 0 and not orrery.matched and orrery.cards.size() >= 3:
				return 6.0
			return 0.2
		"eclipse_more":
			return 7.0 if orrery.get("matched", false) else 3.0
		"seek":
			return 1.2
		"finish":
			var nearest := {}
			for star in orrery.get("stars", []):
				if not star.done and (nearest.is_empty() or int(star.progress) > int(nearest.progress)):
					nearest = star
			return _star_value(nearest, visible) if not nearest.is_empty() else 0.0
		"mod":
			var value: float = ORRERY_MOD_VALUES.get(effect.mod, 1.0)
			if effect.mod in ["umbra", "black_sun", "atlas"]:
				value *= amount
			if effect.mod == "zodiac":
				value += 2.0 * int(orrery.get("finished", 0))
			if effect.mod in ["far_sight", "zodiac"] and int(orrery.get(effect.mod, 0)) > 0:
				value = 0.0
			return value * (1.0 if _fight_turns(visible) > 1.5 else 0.4)
	return 0.0

# Eclipse, a play from the Orrery, or a reorder that brings a better card to the top.
static func _orrery_choice(visible: Dictionary, living: Array[int], best: float) -> Dictionary:
	var orrery: Dictionary = visible.get("orrery", {})
	if orrery.is_empty() or orrery.cards.is_empty():
		return {}
	var choice := {}
	var top_score := best
	# Dawn Astrolabe (version 138) refunds 1 Energy for the fight's first Orrery play, Eclipse included.
	var astrolabe := 2.8 if _relic_ready(visible, "dawnAstrolabe") else 0.0
	if orrery.eclipse_ready:
		var aimed: bool = orrery.cards.any(func(card): return card.target)
		for target in (living if aimed else [-1]):
			var total := 2.0 + astrolabe
			for card in orrery.cards:
				var free: Dictionary = card.duplicate(true)
				free.cost = 0
				free["from_orrery"] = true
				total += _card_score(free, target if card.target else -1, visible) + _star_order(free, visible.hand, visible)
			if total > 3.0 and total > top_score:
				top_score = total
				choice = {"score": total, "action": {"type": "eclipse", "target": target if target >= 0 else null}}
	var reach_scores := []
	for card in orrery.cards:
		var paid: int = int(card.cost) + int(card.extra)
		var reached: Dictionary = card.duplicate(true)
		reached.cost = paid
		reached["from_orrery"] = true
		var card_best := -1000000.0
		var aim := -1
		if not card.get("unplayable", false) and card.type in ["attack", "skill", "power"]:
			for target in (living if card.target else [-1]):
				var score := _card_score(reached, target, visible) + _star_order(reached, visible.hand, visible) - 0.3 + astrolabe
				if score > card_best:
					card_best = score
					aim = target
		reach_scores.append(card_best)
		if card.reachable and paid <= visible.energy and card_best > top_score:
			top_score = card_best
			var action := {"type": "orrery", "uid": card.uid}
			if aim >= 0:
				action["target"] = aim
			choice = {"score": card_best, "action": action}
	var reorder_cost: int = orrery.reorder_cost
	if reorder_cost >= 0 and int(orrery.get("far_sight", 0)) == 0:
		for index in range(1, orrery.cards.size()):
			var card: Dictionary = orrery.cards[index]
			if int(card.cost) + int(card.extra) + reorder_cost > visible.energy:
				continue
			var gain: float = reach_scores[index] - reorder_cost * 1.6
			if gain > top_score and gain > 0.8 and gain > reach_scores[0] + 0.5:
				top_score = gain
				var order := [card.uid]
				for other in orrery.cards:
					if other.uid != card.uid:
						order.append(other.uid)
				choice = {"score": gain, "action": {"type": "reorder", "order": order}}
	return choice
# --- The Chrysalis ---------------------------------------------------------------------------------
# Steady value of a Chrysalis power for the rest of a fight.
const CHRYSALIS_MOD_VALUES := {"restless": 3.0, "swarm": 2.2, "deep_sleep": 2.0, "ghost_keep": 2.5, "feast": 4.0,
	"long_night": 5.0, "puppeteer": 0.9, "silkmother": 6.0, "eater": 4.0}

static func _wrappable(card: Dictionary) -> bool:
	return card.type in ["attack", "skill"] and not card.get("unplayable", false)

# Scores one Chrysalis step. Damage and Block it makes are queued as ordinary steps.
static func _chrysalis_step(effect: Dictionary, target: int, chrysalis: Dictionary, card: Dictionary, visible: Dictionary,
		enemies: Array, steps: Array, cursor: int) -> float:
	var slots: Array = chrysalis.get("slots", [])
	match effect.op:
		"dream":
			var doubled: int = effect.amount * (2 if int(chrysalis.get("eater", 0)) > 0 else 1)
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": doubled}], target)
		"block_wrapped":
			_insert_effects(steps, cursor, [{"kind": "block", "amount": effect.amount + int(effect.bonus) * slots.size()}], target)
		"attack_wrapped":
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": effect.amount + int(effect.bonus) * slots.size()}], target)
		"attack_hatched":
			_insert_effects(steps, cursor, [{"kind": "attack", "amount": effect.amount + int(effect.bonus) * int(chrysalis.get("hatched", 0))}], target)
		"if_hatched":
			if int(chrysalis.get("hatched_turn", 0)) > 0:
				_insert_effects(steps, cursor, effect.effects, target)
		"if_stolen":
			if chrysalis.get("stolen_turn", false):
				_insert_effects(steps, cursor, effect.effects, target)
		"if_intent":
			var aimed: Dictionary = enemies[target]
			if aimed.hp > 0 and aimed.intent != null and _direct_attack(aimed.intent) and not aimed.get("slumber", false):
				_insert_effects(steps, cursor, effect.effects, target)
	if chrysalis.is_empty():
		return 0.0
	var free: int = int(chrysalis.get("size", Rules.CHRYSALIS_SLOTS)) - slots.size()
	var alive: int = enemies.filter(func(enemy): return enemy.hp > 0).size()
	var on_hatch: float = float(chrysalis.get("swarm", 0)) * alive * 0.9 \
		+ (2.0 if int(chrysalis.get("restless", 0)) > 0 and not chrysalis.get("restless_used", false) else 0.0)
	match effect.op:
		"silk":
			var others: int = visible.hand.filter(func(other): return other.uid != card.uid and _wrappable(other)).size()
			return effect.amount * (1.8 if free > 0 and others > 0 else 0.6)
		"wrap_self":
			if free > 0:
				slots.append({"age": 0})
				return 2.0
		"head_start":
			return 0.8
		"age":
			return 1.4 * slots.size() * effect.amount
		"hatch_oldest":
			if not slots.is_empty():
				slots.pop_front()
				return 2.5 + on_hatch
		"hatch_all":
			var count := slots.size()
			slots.clear()
			return count * (4.0 + on_hatch)
		"net":
			var aimed: Dictionary = enemies[target]
			if free <= 0 or aimed.hp <= 0 or aimed.intent == null or not _direct_attack(aimed.intent) or aimed.get("slumber", false):
				return 0.0
			var stolen := int(aimed.intent.amount) * int(aimed.intent.get("hits", 1))
			if stolen > effect.amount:
				return 0.0
			aimed["slumber"] = true
			slots.append({"age": 0})
			return 1.0 + stolen * 0.45
		"mod":
			var fight_left: int = visible.enemies.reduce(func(total, enemy): return total + maxi(0, int(enemy.hp)), 0)
			var value: float = CHRYSALIS_MOD_VALUES.get(effect.mod, 2.0) * effect.amount
			if int(chrysalis.get(effect.mod, 0)) > 0 and effect.mod in ["feast", "long_night", "eater", "puppeteer"]:
				value = 0.0
			return value * (1.0 if fight_left > 40 else 0.4)
	return 0.0

# Hatch at the start of the turn: Heavy and Ghost cards always, Quick ones when hatching pays now.
static func _hatch_choice(visible: Dictionary) -> Dictionary:
	var chrysalis: Dictionary = visible.get("chrysalis", {})
	if chrysalis.is_empty() or visible.hand.size() >= 10:
		return {}
	var slots: Array = chrysalis.slots
	var spare: int = int(visible.energy) - visible.hand.filter(func(card): return not card.get("unplayable", false)) \
		.reduce(func(total, card): return total + int(card.cost), 0)
	var eager: bool = int(chrysalis.swarm) > 0 or (int(chrysalis.restless) > 0 and not chrysalis.restless_used) \
		or spare > 0 or (slots.size() >= int(chrysalis.get("size", Rules.CHRYSALIS_SLOTS)) and int(chrysalis.silk) > 0)
	for index in range(slots.size()):
		var slot: Dictionary = slots[index]
		if int(slot.age) < 1:
			continue
		if slot.form in ["heavy", "ghost"] and int(chrysalis.long_night) == 0:
			return {"type": "hatch", "slot": index}
		if slot.form == "ghost":
			return {"type": "hatch", "slot": index}
		if slot.form == "heavy" and int(chrysalis.long_night) > 0 and slot.card != Rules.STOLEN_DREAM:
			continue
		if slot.form == "heavy" or slot.card == Rules.STOLEN_DREAM or eager or int(slot.cost) >= 2:
			return {"type": "hatch", "slot": index}
	return {}

# Moth Spindle gives back 1 Energy for the first wrap of a fight, so while it is ready and Silk pays for the wrap,
# wrap before playing: the Energy it returns is spent this turn instead of after the last card.
static func _spindle_wrap(visible: Dictionary) -> Dictionary:
	var chrysalis: Dictionary = visible.get("chrysalis", {})
	if chrysalis.is_empty() or int(chrysalis.get("silk", 0)) <= 0 or not _relic_ready(visible, "mothSpindle"):
		return {}
	return _wrap_choice(visible)

# Before ending the turn, wrap the strongest card left in hand while a wrap is ready.
static func _wrap_choice(visible: Dictionary) -> Dictionary:
	var chrysalis: Dictionary = visible.get("chrysalis", {})
	if chrysalis.is_empty() or not chrysalis.get("can_wrap", false):
		return {}
	var best := 0.5
	var chosen := -1
	for card in visible.hand:
		if not _wrappable(card) or card.get("form", "") == "ghost" \
				or (card.get("form", "") == "heavy" and int(chrysalis.long_night) == 0):
			continue
		var value := float(card.cost) * 1.5 + (0.0 if card.get("form", "") == "quick" else 1.0)
		for effect in card.effects:
			if effect.kind in ["attack", "area", "block"]:
				value += float(effect.amount) * effect.get("hits", 1) * (0.5 if effect.kind == "area" else 0.25)
			elif effect.kind == "chrysalis" and effect.op in ["attack_wrapped", "block_wrapped", "attack_hatched", "dream"]:
				value += float(effect.amount) * 0.3
		if value > best:
			best = value
			chosen = card.uid
	return {} if chosen < 0 else {"type": "wrap", "uid": chosen}
