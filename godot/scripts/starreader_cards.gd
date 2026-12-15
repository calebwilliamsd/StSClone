extends RefCounted

# Omens trade part of a card's impact for the start of the next turn. A
# targeted Omen keeps its original target, so finishing that enemy early can
# waste its queued hit or debuff. Unseal offers a deliberate way to act sooner.
const Characters = preload("res://scripts/characters.gd")

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _hit(amount: int, hits: int = 1) -> Dictionary:
	var effect := _effect("attack", amount)
	if hits > 1:
		effect["hits"] = hits
	return effect

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func _omen(effects: Array) -> Dictionary:
	return {"kind": "omen", "effects": effects}

# A Far Omen waits for the second dawn after it is set.
static func _far(effects: Array) -> Dictionary:
	return {"kind": "omen", "dawns": 2, "effects": effects}

# Fulfilled effects need at least one Omen to have resolved this turn, at dawn or by Unseal.
static func _fulfilled(effects: Array) -> Dictionary:
	return {"kind": "fulfilled", "effects": effects}

# Aligned effects need at least that many Omens waiting when they resolve, counting Omens this card set first.
static func _aligned(count: int, effects: Array) -> Dictionary:
	return {"kind": "aligned", "amount": count, "effects": effects}

# Wax raises the damage and Block of every waiting Omen, this card's own included.
static func _wax(amount: int) -> Dictionary:
	return {"kind": "wax", "amount": amount}

# Burn removes Omens from the front without resolving them. A Far Omen counts as two.
static func _burn(amount: int) -> Dictionary:
	return {"kind": "burn", "amount": amount}

static func _burnt(kind: String, amount: int, bonus: int, limit: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus, "limit": limit}

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func _fate(amount: int) -> Dictionary:
	return {"kind": "fate", "amount": amount}

static func _refract(amount: int) -> Dictionary:
	return {"kind": "refract", "amount": amount}

# Rule-bending effects (version 128 onward).
static func _with(tag: Dictionary, extra: Dictionary) -> Dictionary:
	return tag.merged(extra)

static func _bend(kind: String, amount: int, text: String, extra := {}) -> Dictionary:
	var inner := {"kind": kind, "amount": amount}
	inner.merge(extra)
	return {"kind": "bend", "amount": amount, "effect": inner, "text": text}

static func _mirror(amount: int) -> Dictionary:
	return {"kind": "mirror", "amount": amount}

static func _turncoat() -> Dictionary:
	return {"kind": "turncoat", "amount": 1}

static func _intent_hit(amount: int, limit := 0) -> Dictionary:
	var effect := {"kind": "intent_hit", "amount": amount}
	if limit > 0:
		effect["limit"] = limit
	return effect

static func _intent_block(amount: int, limit := 0) -> Dictionary:
	var effect := {"kind": "intent_block", "amount": amount}
	if limit > 0:
		effect["limit"] = limit
	return effect

static func _loan(amount: int) -> Dictionary:
	return {"kind": "loan", "amount": amount}

static func _cast(amount: int) -> Dictionary:
	return {"kind": "cast_top", "amount": amount}

static func _rewind(amount: int) -> Dictionary:
	return {"kind": "rewind", "amount": amount}

static func _hatch() -> Dictionary:
	return {"kind": "hatch", "amount": 1}

static func _metamorph(amount: int, rarity: String) -> Dictionary:
	return {"kind": "metamorph", "amount": amount, "rarity": rarity}

static func _invert() -> Dictionary:
	return {"kind": "invert_block", "amount": 1}

static func _twin(amount: int) -> Dictionary:
	return {"kind": "twin_next", "amount": amount}

static func _swap_block() -> Dictionary:
	return {"kind": "swap_block", "amount": 1}

static func _rot_guard(amount: int, limit: int) -> Dictionary:
	return {"kind": "block_poison", "amount": amount, "limit": limit}

static func cards() -> Dictionary:
	return {
		"starStrike": {
			"name": "Star Cut", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(6)],
			"upgrade": {"effects": [_hit(9)]}
		},
		"starWard": {
			"name": "Quiet Ward", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5)],
			"upgrade": {"effects": [_effect("block", 8)]}
		},
		"starRise": {
			"name": "Dawn Needle", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(5), _omen([_hit(6)])],
			"upgrade": {"effects": [_hit(6), _omen([_hit(8)])]}
		},
		"starShelter": {
			"name": "Shelter Star", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 4), _omen([_effect("block", 6)])],
			"upgrade": {"effects": [_effect("block", 6), _omen([_effect("block", 8)])]}
		},
		"starBreak": _card("Cull the Halo", "attack", "common", 1,
			[_bend("crack_block", 6, "Deal 6 + its Block, removing it")],
			_up([_bend("crack_block", 9, "Deal 9 + its Block, removing it")])),
		"starRing": {
			"name": "Ringfall", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 3), _omen([_effect("area", 5)])],
			"upgrade": {"effects": [_effect("area", 4), _omen([_effect("area", 6)])]}
		},
		"starAster": _card("Overwind", "skill", "rare", 1,
			[_twin(2), _wax(4)],
			_up([_twin(2), _wax(6)]), {"exhaust": true}),
		"starShatter": _card("Shatter Dawn", "skill", "uncommon", 1,
			[_fate(12), _effect("unseal", 1)],
			_up([_fate(18), _effect("unseal", 1)])),
		"starMatch": _card("Mirror Match", "skill", "uncommon", 1,
			[_mirror(2), _effect("unseal", 1)],
			_up([_mirror(3), _effect("unseal", 1)])),
		"starTideClock": _card("Tide Clock", "skill", "rare", 1,
			[_loan(3), _omen([_effect("energy", 2)])],
			_up([_loan(4), _omen([_effect("energy", 2)])])),
		"starBlue": _card("Blue Hour", "skill", "uncommon", 1,
			[_bend("skip_move", 1, "It skips a move"), _omen([_status("enemy", "weak", 2)])],
			_up([_bend("skip_move", 1, "It skips a move"), _omen([_status("enemy", "weak", 2)])], {"cost": 0}), {"exhaust": true}),
		"starLevee": _card("Starlit Levee", "skill", "uncommon", 1,
			[_effect("block", 4), _omen([_mirror(2)])],
			_up([_effect("block", 7), _omen([_mirror(2)])]), {"retain": true}),
		"starLattice": {
			"name": "Moon Lattice", "type": "power", "rarity": "rare", "cost": 1,
			"effects": [_effect("block", 4), _omen([_status("self", "dexterity", 1)])],
			"upgrade": {"effects": [_effect("block", 6), _omen([_status("self", "dexterity", 2)])]}
		},
		"starDew": {
			"name": "Ember Almanac", "type": "power", "rarity": "uncommon", "cost": 1,
			"effects": [{"kind": "on_burn", "amount": 1, "effects": [_wax(2)]}],
			"upgrade": {"effects": [{"kind": "on_burn", "amount": 1, "effects": [_wax(3)]}]}
		},
		"starWash": {
			"name": "Moonwash", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(5), _omen([_hit(5)]), _wax(2)],
			"upgrade": {"effects": [_hit(7), _omen([_hit(6)]), _wax(2)]}
		},
		"starSplit": {
			"name": "Kindle the Chart", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_burn(1), _burnt("attack_burnt", 7, 7, 14)],
			"upgrade": {"effects": [_burn(1), _burnt("attack_burnt", 8, 8, 16)]}
		},
		"starNorthPin": _card("North Pin", "attack", "uncommon", 0,
			[_fate(8), _hit(3)],
			_up([_fate(12), _hit(4)]), {"exhaust": true}),
		"starEclipse": {
			"name": "Burn the Chart", "type": "attack", "rarity": "rare", "cost": 2,
			"effects": [_burn(20), _burnt("area_burnt", 6, 6, 120)],
			"upgrade": {"effects": [_burn(20), _burnt("area_burnt", 9, 7, 140)]}
		},
		"starCrownward": {
			"name": "Crownward", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION,
			"effects": [_effect("block", 6), _omen([_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 8), _omen([_effect("energy", 1)])]}
		},
		"starVesper": _card("Escapement", "attack", "uncommon", 1,
			[_hit(7), _omen([_twin(1)])],
			_up([_hit(10), _omen([_twin(1)])]), {"introduced_in": Characters.MERIDIAN_REWARDS_VERSION}),
		"starHour": {
			"name": "Hold the Hour", "type": "skill", "rarity": "uncommon", "cost": 0,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION, "retain": true, "exhaust": true,
			"effects": [_effect("block", 4), _effect("unseal", 1)],
			"upgrade": {"effects": [_effect("block", 6), _effect("unseal", 1)]}
		},
		"starMeridian": {
			"name": "Clockwork Heaven", "type": "power", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION,
			"effects": [_effect("turn_wax", 3)],
			"upgrade": {"cost": 1, "effects": [_effect("turn_wax", 3)]}
		},
		"starSignal": {
			"name": "Brass Pinion", "type": "attack", "rarity": "common", "cost": 0, "exhaust": true,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_hit(3), _wax(3)],
			"upgrade": {"effects": [_hit(4), _wax(4)]}
		},
		"starCounterglow": {
			"name": "Counterglow", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("unseal", 1)],
			"upgrade": {"effects": [_effect("block", 8), _effect("unseal", 1)]}
		},
		"starSurveyor": _card("Surveyor's Cut", "attack", "common", 1,
			[_intent_hit(3, 12), _omen([_effect("block", 4)])],
			_up([_intent_hit(5, 15), _omen([_effect("block", 6)])]), {"introduced_in": Characters.STARREADER_REWARDS_VERSION}),
		"starDuskScreen": {
			"name": "Winding Key", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 6), _wax(3)],
			"upgrade": {"effects": [_effect("block", 8), _wax(4)]}
		},
		"starRechart": {
			"name": "Rechart", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 3), _effect("rechart", 1)],
			"upgrade": {"effects": [_effect("block", 5), _effect("rechart", 1)]}
		},
		"starBorrowedNoon": _card("Borrowed Noon", "skill", "uncommon", 1,
			[_bend("copy_costliest", 1, "Free copy of your priciest card"), _effect("draw", 1)],
			_up([_bend("copy_costliest", 1, "Free copy of your priciest card"), _effect("draw", 1)], {"cost": 0}), {"introduced_in": Characters.STARREADER_REWARDS_VERSION, "exhaust": true}),
		"starFallingArc": _card("Falling Arc", "attack", "uncommon", 1,
			[_effect("area", 4), _omen([_refract(1)])],
			_up([_effect("area", 6), _omen([_refract(1)])]), {"introduced_in": Characters.STARREADER_REWARDS_VERSION}),
		"starOvertake": _card("Overtake Dawn", "attack", "rare", 2,
			[_fate(20), _hit(12)],
			_up([_fate(28), _hit(15)]), {"introduced_in": Characters.STARREADER_REWARDS_VERSION}),
		"starVigilMantle": {
			"name": "Vigil Mantle", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [{"kind": "block_omens", "amount": 5, "bonus": 2, "limit": 6}],
			"upgrade": {"effects": [{"kind": "block_omens", "amount": 8, "bonus": 2, "limit": 6}]}
		},
		"starParallaxEdge": _card("Parallax Edge", "attack", "common", 1,
			[_hit(5), _omen([_cast(1)])],
			_up([_hit(8), _omen([_cast(1)])]), {"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION}),
		"starPaleWick": {
			"name": "Pale Wick", "type": "skill", "rarity": "common", "cost": 0, "retain": true, "exhaust": true,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_effect("block", 3), _omen([_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 5), _omen([_effect("energy", 1)])]}
		},
		"starFarSeal": {
			"name": "Long Fuse", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_far([_effect("area", 12)]), _wax(2)],
			"upgrade": {"effects": [_far([_effect("area", 13)]), _wax(3)]}
		},
		"starEclipticSweep": {
			"name": "Wildfire Map", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_burn(2), _burnt("area_burnt", 5, 6, 24)],
			"upgrade": {"effects": [_burn(2), _burnt("area_burnt", 6, 6, 24)]}
		},
		"starAstralVigil": {
			"name": "Astral Vigil", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("omen_guard", 4)],
			"upgrade": {"effects": [_effect("block", 6), _effect("omen_guard", 5)]}
		},
		"starPlumbLine": {
			"name": "Plumb Line", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [{"kind": "attack_omens", "amount": 6, "bonus": 3, "limit": 9}],
			"upgrade": {"effects": [{"kind": "attack_omens", "amount": 8, "bonus": 4, "limit": 12}]}
		},
		"starLongComet": _card("Long Comet", "attack", "common", 1,
			[_hit(3), _omen([_intent_hit(6, 18)])],
			_up([_hit(4), _omen([_intent_hit(8, 22)])]), {"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION}),
		"starNightLedger": {
			"name": "Night Ledger", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("block", 6), _omen([_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 9), _omen([_effect("draw", 2)])]}
		},
		"starTwinDawn": _card("Twin Dawn", "skill", "uncommon", 1,
			[_effect("echo_omen", 1), _twin(1)],
			_up([_effect("echo_omen", 1), _twin(1)], {"cost": 0}), {"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION, "exhaust": true}),
		"starBrokenSeal": {
			"name": "Broken Seal", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("unseal", 1), _effect("unseal_blast", 4)],
			"upgrade": {"effects": [_effect("unseal", 1), _effect("unseal_blast", 6)]}
		},
		"starOpenSky": {
			"name": "Open the Sky", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("block", 8), _effect("unseal_all", 1)],
			"upgrade": {"effects": [_effect("block", 12), _effect("unseal_all", 1)]}
		},
		"starConstellation": {
			"name": "Full Constellation", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [{"kind": "area_omens", "amount": 8, "bonus": 4, "limit": 12}],
			"upgrade": {"effects": [{"kind": "area_omens", "amount": 11, "bonus": 5, "limit": 15}]}
		},
		"starSecondDawn": {
			"name": "Second Dawn", "type": "power", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("dawn_echo", 1)],
			"upgrade": {"cost": 1, "effects": [_effect("dawn_echo", 1)]}
		},
		"starMorningEdge": _card("Morning Edge", "attack", "common", 1,
			[_hit(7), _fulfilled([_twin(1)])],
			_up([_hit(10), _fulfilled([_twin(1)])]), {"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION}),
		"starKeptPromise": _card("Kept Promise", "skill", "common", 1,
			[_effect("block", 8), _fulfilled([_cast(1)])],
			_up([_effect("block", 11), _fulfilled([_cast(1)])]), {"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION}),
		"starHush": {
			"name": "Ash Ward", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_burn(1), _burnt("block_burnt", 7, 7, 14)],
			"upgrade": {"effects": [_burn(1), _burnt("block_burnt", 8, 8, 16)]}
		},
		"starReckoning": {
			"name": "Star Reckoning", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [{"kind": "attack_fulfilled", "amount": 6, "bonus": 4, "limit": 12}],
			"upgrade": {"effects": [{"kind": "attack_fulfilled", "amount": 8, "bonus": 5, "limit": 15}]}
		},
		"starDawnkeeper": {
			"name": "Dawnkeeper", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("block", 2), _effect("omen_ward", 2)],
			"upgrade": {"effects": [_effect("block", 3), _effect("omen_ward", 3)]}
		},
		"starAnsweredCall": {
			"name": "Answered Call", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("block", 3), _fulfilled([_effect("energy", 1), _effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 6), _fulfilled([_effect("energy", 1), _effect("draw", 1)])]}
		},
		"starConjunction": {
			"name": "Pyre of Stars", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [{"kind": "on_burn", "amount": 1, "effects": [_effect("blast", 5)]}],
			"upgrade": {"effects": [{"kind": "on_burn", "amount": 1, "effects": [_effect("blast", 7)]}]}
		},
		"starFateKept": {
			"name": "Fate Kept", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("block", 8), _fulfilled([_status("self", "strength", 2)])],
			"upgrade": {"effects": [_effect("block", 12), _fulfilled([_status("self", "strength", 2)])]}
		},
		"starFarArrow": {
			"name": "Far Arrow", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_hit(3), _far([_hit(14)])],
			"upgrade": {"effects": [_hit(4), _far([_hit(18)])]}
		},
		"starDeepWard": {
			"name": "Deep Ward", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 3), _far([_effect("block", 12)])],
			"upgrade": {"effects": [_effect("block", 4), _far([_effect("block", 16)])]}
		},
		"starHasten": {
			"name": "Hasten Dawn", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("draw", 1), _effect("hasten", 1)],
			"upgrade": {"effects": [_effect("block", 10), _effect("draw", 1), _effect("hasten", 1)]}
		},
		"starNightMap": {
			"name": "Night Map", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_far([_effect("energy", 2), _effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 4), _far([_effect("energy", 2), _effect("draw", 2)])]}
		},
		"starDistantStorm": {
			"name": "Distant Storm", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_effect("area", 3), _far([_effect("area", 12)])],
			"upgrade": {"effects": [_effect("area", 4), _far([_effect("area", 16)])]}
		},
		"starLongNight": {
			"name": "The Long Night", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("far_guard", 5)],
			"upgrade": {"effects": [_effect("block", 8), _effect("far_guard", 7)]}
		},
		"starGreatYear": {
			"name": "Great Year", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_hit(7), _far([_hit(30)])],
			"upgrade": {"effects": [_hit(9), _far([_hit(40)])]}
		},
		"starPolestar": {
			"name": "Polestar", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.LONG_NIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("far_strength", 1)],
			"upgrade": {"effects": [_effect("block", 7), _effect("far_strength", 2)]}
		},
		"starSextant": _card("Sextant Cut", "attack", "common", 1,
			[_aligned(1, [_fate(8)]), _hit(7)],
			_up([_aligned(1, [_fate(12)]), _hit(9)]), {"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION}),
		"starOrrery": _card("Orrery Ward", "skill", "common", 1,
			[_effect("block", 7), _aligned(1, [_mirror(1)])],
			_up([_effect("block", 9), _aligned(1, [_mirror(1)])]), {"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION}),
		"starLantern": {
			"name": "Hung Lantern", "type": "skill", "rarity": "common", "cost": 0,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_effect("draw", 1), _omen([_effect("block", 5)])],
			"upgrade": {"effects": [_effect("draw", 1), _omen([_effect("block", 8)])]}
		},
		"starTransit": {
			"name": "Transit", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_hit(5), _omen([_hit(5)]), _aligned(2, [_effect("draw", 2)])],
			"upgrade": {"effects": [_hit(7), _omen([_hit(7)]), _aligned(2, [_effect("draw", 2)])]}
		},
		"starStarwheel": _card("Starwheel", "attack", "uncommon", 1,
			[_effect("area", 4), _aligned(2, [_refract(2)])],
			_up([_effect("area", 6), _aligned(2, [_refract(2)])]), {"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION}),
		"starAzimuth": {
			"name": "Azimuth", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_effect("block", 8), _aligned(1, [{"kind": "area_status", "status": "weak", "amount": 1}])],
			"upgrade": {"effects": [_effect("block", 11), _aligned(1, [{"kind": "area_status", "status": "weak", "amount": 1}])]}
		},
		"starGrandCross": _card("Grand Cross", "attack", "rare", 2,
			[_aligned(2, [_fate(30)]), _hit(16)],
			_up([_aligned(2, [_fate(40)]), _hit(20)]), {"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION}),
		"starZenith": {
			"name": "Zenith", "type": "skill", "rarity": "rare", "cost": 0, "exhaust": true,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_omen([_effect("energy", 1)]), _aligned(2, [_effect("energy", 2)])],
			"upgrade": {"effects": [_omen([_effect("energy", 2)]), _aligned(2, [_effect("energy", 2)])]}
		},
		"starLowStar": {
			"name": "Low Star", "type": "attack", "rarity": "common", "cost": 0,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_hit(3), _fulfilled([_hit(4)])],
			"upgrade": {"effects": [_hit(5), _fulfilled([_hit(5)])]}
		},
		"starHarborLamp": {
			"name": "Harbor Lamp", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("block", 6), _aligned(2, [_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 9), _aligned(2, [_effect("energy", 1)])]}
		},
		"starSlowMeteor": {
			"name": "Slow Meteor", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_hit(5), _far([_effect("area", 8)])],
			"upgrade": {"effects": [_hit(7), _far([_effect("area", 11)])]}
		},
		"starLamplighter": _card("Lamplighter", "skill", "uncommon", 1,
			[_effect("block", 6), _fulfilled([_bend("draw_to", 5, "Draw up to 5 cards")])],
			_up([_effect("block", 8), _fulfilled([_bend("draw_to", 6, "Draw up to 6 cards")])]), {"introduced_in": Characters.LODESTAR_REWARDS_VERSION}),
		"starNightTally": {
			"name": "Night Tally", "type": "skill", "rarity": "uncommon", "cost": 0,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("block", 3), _far([_effect("energy", 1)]), _aligned(2, [_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 6), _far([_effect("energy", 1)]), _aligned(2, [_effect("draw", 2)])]}
		},
		"starDaybreakVolley": _card("Daybreak Volley", "attack", "rare", 2,
			[_effect("area", 9), _fulfilled([_bend("skip_all", 1, "Every foe skips a move")])],
			_up([_effect("area", 12), _fulfilled([_bend("skip_all", 1, "Every foe skips a move")])]), {"introduced_in": Characters.LODESTAR_REWARDS_VERSION, "exhaust": true}),
		"starSkyUnbound": {
			"name": "Sky Unbound", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("unseal_all", 1), _fulfilled([_effect("energy", 1), _effect("draw", 2)])],
			"upgrade": {"cost": 0, "effects": [_effect("unseal_all", 1), _fulfilled([_effect("energy", 1), _effect("draw", 2)])]}
		}
	}

static func starting_deck(ringfall_starter := true) -> Array:
	return [
		"starStrike", "starStrike", "starStrike", "starRing" if ringfall_starter else "starStrike",
		"starWard", "starWard", "starWard", "starWard",
		"starRise", "starShelter"
	]

static func deck_presets() -> Dictionary:
	return {
		"daybreak": [
			"starStrike", "starStrike", "starWard", "starWard", "starRise", "starShelter",
			"starBreak", "starRing", "starAster", "starShatter", "starTideClock",
			"starNorthPin", "starEclipse"
		],
		"stillwater": [
			"starStrike", "starWard", "starWard", "starRise", "starShelter", "starMatch",
			"starBlue", "starLevee", "starLattice", "starDew", "starWash", "starSplit", "starAster"
		],
		"meridian": [
			"starStrike", "starWard", "starRise", "starShelter", "starCrownward", "starCrownward",
			"starVesper", "starVesper", "starHour", "starHour", "starMeridian", "starAster", "starNorthPin"
		],
		"skyturn": [
			"starSignal", "starCounterglow", "starSurveyor", "starDuskScreen", "starRechart", "starBorrowedNoon",
			"starFallingArc", "starOvertake", "starRise", "starShelter", "starMeridian", "starEclipse", "starHour"
		],
		"astralvigil": [
			"starVigilMantle", "starParallaxEdge", "starPaleWick", "starFarSeal", "starEclipticSweep", "starAstralVigil",
			"starRing", "starHour", "starSurveyor", "starCrownward", "starRise", "starShelter", "starVesper", "starEclipse"
		],
		"opensky": [
			"starPlumbLine", "starLongComet", "starNightLedger", "starTwinDawn", "starBrokenSeal", "starOpenSky",
			"starConstellation", "starSecondDawn", "starRise", "starShelter", "starCrownward", "starCounterglow", "starHour", "starSurveyor"
		],
		"keptstars": [
			"starMorningEdge", "starKeptPromise", "starHush", "starReckoning", "starDawnkeeper", "starAnsweredCall",
			"starConjunction", "starFateKept", "starRise", "starShelter", "starRing", "starCounterglow", "starShatter", "starSurveyor"
		],
		"longnight": [
			"starFarArrow", "starDeepWard", "starHasten", "starNightMap", "starDistantStorm", "starLongNight",
			"starGreatYear", "starPolestar", "starRise", "starShelter", "starHour", "starCounterglow", "starShatter", "starPlumbLine"
		],
		"alignment": [
			"starSextant", "starOrrery", "starLantern", "starTransit", "starStarwheel", "starAzimuth",
			"starGrandCross", "starZenith", "starRise", "starShelter", "starRing", "starSurveyor", "starVesper", "starCounterglow"
		],
		"lodestar": [
			"starLowStar", "starHarborLamp", "starSlowMeteor", "starLamplighter", "starNightTally", "starDaybreakVolley",
			"starSkyUnbound", "starRise", "starShelter", "starLantern", "starSextant", "starCounterglow", "starMorningEdge", "starHour"
		]
	}
