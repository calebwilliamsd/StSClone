extends RefCounted

const Characters = preload("res://scripts/characters.gd")

static func cards() -> Dictionary:
	var definitions := {
		"neutralWaypostLantern": {
			"name": "Waypost Lantern", "type": "skill", "cost": 1, "rarity": "common",
			"effects": [_effect("block", 6), _afflict("weak", 1)],
			"upgrade": {"effects": [_effect("block", 8), _afflict("weak", 1)]}
		},
		"neutralTrailRations": {
			"name": "Trail Rations", "type": "skill", "cost": 1, "rarity": "common", "exhaust": true,
			"effects": [_effect("block", 5), _effect("heal", 2)],
			"upgrade": {"effects": [_effect("block", 7), _effect("heal", 3)]}
		},
		"neutralRidgeLine": {
			"name": "Ridge Line", "type": "attack", "cost": 1, "rarity": "common",
			"effects": [_effect("area", 5), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("area", 7), _effect("draw", 1)]}
		},
		"neutralBulwarkLash": {
			"name": "Bulwark Lash", "type": "attack", "cost": 1, "rarity": "uncommon",
			"effects": [{"kind": "attack_own_block", "amount": 8, "bonus": 6}],
			"upgrade": {"effects": [{"kind": "attack_own_block", "amount": 10, "bonus": 8}]}
		},
		"neutralTravelingForge": {
			"name": "Traveling Forge", "type": "skill", "cost": 1, "rarity": "uncommon",
			"retain": true, "exhaust": true,
			"effects": [_effect("block", 7), _effect("energy", 1)],
			"upgrade": {"effects": [_effect("block", 10), _effect("energy", 1)]}
		},
		"neutralSignalFire": {
			"name": "Signal Fire", "type": "attack", "cost": 2, "rarity": "rare",
			"effects": [_effect("area", 10), _afflict("vulnerable", 2)],
			"upgrade": {"effects": [_effect("area", 13), _afflict("vulnerable", 3)]}
		}
	}
	for card: Dictionary in definitions.values():
		card["character"] = Characters.NEUTRAL
		card["introduced_in"] = Characters.NEUTRAL_REWARDS_VERSION
	return definitions

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _afflict(status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": "enemy", "status": status, "amount": amount}
