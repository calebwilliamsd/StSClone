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
		"starBreak": {
			"name": "Cull the Halo", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [{"kind": "attack_guard", "amount": 5, "bonus": 4},
				_omen([_effect("strip_block", 5)])],
			"upgrade": {"effects": [{"kind": "attack_guard", "amount": 6, "bonus": 5},
				_omen([_effect("strip_block", 7)])]}
		},
		"starRing": {
			"name": "Ringfall", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 3), _omen([_effect("area", 5)])],
			"upgrade": {"effects": [_effect("area", 4), _omen([_effect("area", 6)])]}
		},
		"starAster": {
			"name": "Aster Hammer", "type": "attack", "rarity": "rare", "cost": 2,
			"effects": [_hit(9), _omen([_hit(6, 2)])],
			"upgrade": {"effects": [_hit(11), _omen([_hit(7, 2)])]}
		},
		"starShatter": {
			"name": "Shatter Dawn", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_hit(5), _effect("unseal", 1)],
			"upgrade": {"effects": [_hit(7), _effect("unseal", 1)]}
		},
		"starMatch": {
			"name": "Mirror Match", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("block", 2), _effect("draw", 1), _effect("unseal", 1)],
			"upgrade": {"effects": [_effect("block", 2), _effect("draw", 2), _effect("unseal", 1)]}
		},
		"starTideClock": {
			"name": "Tide Clock", "type": "skill", "rarity": "rare", "cost": 1,
			"effects": [_effect("draw", 1), _omen([_effect("energy", 1), _effect("draw", 1)])],
			"upgrade": {"effects": [_effect("draw", 2), _omen([_effect("energy", 1), _effect("draw", 1)])]}
		},
		"starBlue": {
			"name": "Blue Hour", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_status("enemy", "weak", 1), _omen([_status("enemy", "weak", 2)])],
			"upgrade": {"effects": [_status("enemy", "weak", 2), _omen([_status("enemy", "weak", 2)])]}
		},
		"starLevee": {
			"name": "Starlit Levee", "type": "skill", "rarity": "uncommon", "cost": 1, "retain": true,
			"effects": [_effect("block", 2), _omen([_effect("block", 10)])],
			"upgrade": {"effects": [_effect("block", 3), _omen([_effect("block", 12)])]}
		},
		"starLattice": {
			"name": "Moon Lattice", "type": "power", "rarity": "rare", "cost": 1,
			"effects": [_effect("block", 4), _omen([_status("self", "dexterity", 1)])],
			"upgrade": {"effects": [_effect("block", 6), _omen([_status("self", "dexterity", 2)])]}
		},
		"starDew": {
			"name": "Catch Dew", "type": "skill", "rarity": "uncommon", "cost": 1, "exhaust": true,
			"effects": [_effect("block", 6), _omen([_effect("heal", 3)])],
			"upgrade": {"effects": [_effect("block", 8), _omen([_effect("heal", 4)])]}
		},
		"starWash": {
			"name": "Moonwash", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(4), _omen([_status("enemy", "weak", 2)])],
			"upgrade": {"effects": [_hit(6), _omen([_status("enemy", "weak", 3)])]}
		},
		"starSplit": {
			"name": "Split Horizon", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("strip_block", 6), _omen([_effect("area", 5)])],
			"upgrade": {"effects": [_effect("strip_block", 9), _omen([_effect("area", 6)])]}
		},
		"starNorthPin": {
			"name": "North Pin", "type": "attack", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"effects": [_hit(3), _omen([_status("enemy", "vulnerable", 2)])],
			"upgrade": {"effects": [_hit(4), _omen([_status("enemy", "vulnerable", 3)])]}
		},
		"starEclipse": {
			"name": "Eclipse Hook", "type": "attack", "rarity": "rare", "cost": 1,
			"effects": [_hit(2), _omen([{"kind": "attack_guard", "amount": 6, "bonus": 8}])],
			"upgrade": {"effects": [_hit(3), _omen([{"kind": "attack_guard", "amount": 8, "bonus": 10}])]}
		},
		"starCrownward": {
			"name": "Crownward", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION,
			"effects": [_effect("block", 6), _omen([_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 8), _omen([_effect("energy", 1)])]}
		},
		"starVesper": {
			"name": "Vesper Edge", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION,
			"effects": [_hit(4), _omen([_status("enemy", "weak", 1), _effect("block", 5)])],
			"upgrade": {"effects": [_hit(6), _omen([_status("enemy", "weak", 1), _effect("block", 7)])]}
		},
		"starHour": {
			"name": "Hold the Hour", "type": "skill", "rarity": "uncommon", "cost": 0,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION, "retain": true, "exhaust": true,
			"effects": [_effect("block", 4), _effect("unseal", 1)],
			"upgrade": {"effects": [_effect("block", 6), _effect("unseal", 1)]}
		},
		"starMeridian": {
			"name": "True Meridian", "type": "power", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.MERIDIAN_REWARDS_VERSION,
			"effects": [_effect("block", 3), _status("self", "strength", 1), _omen([_status("self", "strength", 2)])],
			"upgrade": {"effects": [_effect("block", 5), _status("self", "strength", 1), _omen([_status("self", "strength", 3)])]}
		},
		"starSignal": {
			"name": "Dawn Signal", "type": "attack", "rarity": "common", "cost": 0, "exhaust": true,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_hit(3), _omen([_effect("block", 3)])],
			"upgrade": {"effects": [_hit(4), _omen([_effect("block", 5)])]}
		},
		"starCounterglow": {
			"name": "Counterglow", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("unseal", 1)],
			"upgrade": {"effects": [_effect("block", 8), _effect("unseal", 1)]}
		},
		"starSurveyor": {
			"name": "Surveyor's Cut", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_hit(7), _omen([_status("enemy", "vulnerable", 1), _effect("block", 3)])],
			"upgrade": {"effects": [_hit(9), _omen([_status("enemy", "vulnerable", 1), _effect("block", 5)])]}
		},
		"starDuskScreen": {
			"name": "Dusk Screen", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 7), _omen([_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 9), _omen([_effect("draw", 1)])]}
		},
		"starRechart": {
			"name": "Rechart", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 3), _effect("rechart", 1)],
			"upgrade": {"effects": [_effect("block", 5), _effect("rechart", 1)]}
		},
		"starBorrowedNoon": {
			"name": "Borrowed Noon", "type": "skill", "rarity": "uncommon", "cost": 1, "exhaust": true,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("block", 4), _omen([_effect("energy", 2)])],
			"upgrade": {"effects": [_effect("block", 6), _omen([_effect("energy", 2)])]}
		},
		"starFallingArc": {
			"name": "Falling Arc", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("area", 4), _omen([_status("enemy", "weak", 1), _effect("block", 3)])],
			"upgrade": {"effects": [_effect("area", 6), _omen([_status("enemy", "weak", 2), _effect("block", 4)])]}
		},
		"starOvertake": {
			"name": "Overtake Dawn", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.STARREADER_REWARDS_VERSION,
			"effects": [_effect("unseal", 1), _hit(12)],
			"upgrade": {"effects": [_effect("unseal", 1), _hit(16)]}
		},
		"starVigilMantle": {
			"name": "Vigil Mantle", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [{"kind": "block_omens", "amount": 5, "bonus": 2, "limit": 6}],
			"upgrade": {"effects": [{"kind": "block_omens", "amount": 8, "bonus": 2, "limit": 6}]}
		},
		"starParallaxEdge": {
			"name": "Parallax Edge", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_hit(5), _omen([_status("enemy", "vulnerable", 1), _hit(4)])],
			"upgrade": {"effects": [_hit(7), _omen([_status("enemy", "vulnerable", 1), _hit(6)])]}
		},
		"starPaleWick": {
			"name": "Pale Wick", "type": "skill", "rarity": "common", "cost": 0, "retain": true, "exhaust": true,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_effect("block", 3), _omen([_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 5), _omen([_effect("energy", 1)])]}
		},
		"starFarSeal": {
			"name": "Far Seal", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("unseal_latest", 1)],
			"upgrade": {"effects": [_effect("block", 9), _effect("unseal_latest", 1)]}
		},
		"starEclipticSweep": {
			"name": "Ecliptic Sweep", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ASTRAL_VIGIL_REWARDS_VERSION,
			"effects": [_effect("area", 4), _omen([{"kind": "area_status", "status": "weak", "amount": 1}])],
			"upgrade": {"effects": [_effect("area", 6), _omen([{"kind": "area_status", "status": "weak", "amount": 1}])]}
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
		"starLongComet": {
			"name": "Long Comet", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_hit(3), _omen([_hit(10)])],
			"upgrade": {"effects": [_hit(4), _omen([_hit(12)])]}
		},
		"starNightLedger": {
			"name": "Night Ledger", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("block", 6), _omen([_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 9), _omen([_effect("draw", 2)])]}
		},
		"starTwinDawn": {
			"name": "Twin Dawn", "type": "skill", "rarity": "uncommon", "cost": 1, "exhaust": true,
			"introduced_in": Characters.OPEN_SKY_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("echo_omen", 1)],
			"upgrade": {"cost": 0, "effects": [_effect("block", 5), _effect("echo_omen", 1)]}
		},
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
		"starMorningEdge": {
			"name": "Morning Edge", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_hit(7), _fulfilled([_effect("block", 4)])],
			"upgrade": {"effects": [_hit(9), _fulfilled([_effect("block", 6)])]}
		},
		"starKeptPromise": {
			"name": "Kept Promise", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("block", 8), _fulfilled([_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 11), _fulfilled([_effect("draw", 1)])]}
		},
		"starHush": {
			"name": "Hush Before Dawn", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("block", 7), _omen([{"kind": "area_status", "status": "weak", "amount": 1}])],
			"upgrade": {"effects": [_effect("block", 10), _omen([{"kind": "area_status", "status": "weak", "amount": 1}])]}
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
			"name": "Great Conjunction", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.KEPT_STARS_REWARDS_VERSION,
			"effects": [_effect("area", 7), _omen([_effect("area", 13)])],
			"upgrade": {"effects": [_effect("area", 9), _omen([_effect("area", 17)])]}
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
		"starSextant": {
			"name": "Sextant Cut", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_hit(7), _aligned(1, [_hit(4)])],
			"upgrade": {"effects": [_hit(9), _aligned(1, [_hit(6)])]}
		},
		"starOrrery": {
			"name": "Orrery Ward", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_effect("block", 7), _aligned(1, [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 9), _aligned(1, [_effect("block", 6)])]}
		},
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
		"starStarwheel": {
			"name": "Starwheel", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_effect("area", 4), _aligned(2, [_effect("area", 6)])],
			"upgrade": {"effects": [_effect("area", 6), _aligned(2, [_effect("area", 7)])]}
		},
		"starAzimuth": {
			"name": "Azimuth", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_effect("block", 8), _aligned(1, [{"kind": "area_status", "status": "weak", "amount": 1}])],
			"upgrade": {"effects": [_effect("block", 11), _aligned(1, [{"kind": "area_status", "status": "weak", "amount": 1}])]}
		},
		"starGrandCross": {
			"name": "Grand Cross", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.ALIGNMENT_REWARDS_VERSION,
			"effects": [_hit(15), _aligned(3, [_hit(15)])],
			"upgrade": {"effects": [_hit(19), _aligned(3, [_hit(18)])]}
		},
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
		"starLamplighter": {
			"name": "Lamplighter", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("block", 5), _fulfilled([_effect("block", 5)]), _aligned(1, [_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 7), _fulfilled([_effect("block", 7)]), _aligned(1, [_effect("draw", 1)])]}
		},
		"starNightTally": {
			"name": "Night Tally", "type": "skill", "rarity": "uncommon", "cost": 0,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("block", 3), _far([_effect("energy", 1)]), _aligned(2, [_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 6), _far([_effect("energy", 1)]), _aligned(2, [_effect("draw", 2)])]}
		},
		"starDaybreakVolley": {
			"name": "Daybreak Volley", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.LODESTAR_REWARDS_VERSION,
			"effects": [_effect("area", 9), _fulfilled([_effect("area", 9)])],
			"upgrade": {"effects": [_effect("area", 12), _fulfilled([_effect("area", 11)])]}
		},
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
