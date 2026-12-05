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
		]
	}
