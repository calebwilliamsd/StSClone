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
		},
		"neutralAnchorPin": {
			"name": "Anchor Pin", "type": "attack", "cost": 1, "rarity": "common", "retain": true,
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("attack", 8)],
			"upgrade": {"effects": [_effect("attack", 11)]}
		},
		"neutralCouriersFold": {
			"name": "Courier's Fold", "type": "skill", "cost": 1, "rarity": "common", "retain": true,
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("block", 7), _effect("draw", 2)]}
		},
		"neutralPassageWedge": {
			"name": "Passage Wedge", "type": "skill", "cost": 0, "rarity": "common", "exhaust": true,
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("strip_block", 8), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("strip_block", 11), _effect("draw", 1)]}
		},
		"neutralCrossingToll": {
			"name": "Crossing Toll", "type": "attack", "cost": 1, "rarity": "uncommon",
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("block_exhaust", 3), _effect("attack", 5)],
			"upgrade": {"effects": [_effect("block_exhaust", 4), _effect("attack", 7)]}
		},
		"neutralCoalMark": {
			"name": "Coal Mark", "type": "attack", "cost": 1, "rarity": "uncommon",
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("attack", 6), _afflict("scorch", 2)],
			"upgrade": {"effects": [_effect("attack", 9), _afflict("scorch", 3)]}
		},
		"neutralCampBeacon": {
			"name": "Camp Beacon", "type": "power", "cost": 1, "rarity": "rare",
			"introduced_in": Characters.LAMPLIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 3), _retain_guard(2)],
			"upgrade": {"effects": [_effect("block", 5), _retain_guard(3)]}
		},
		"neutralCloudbrace": {
			"name": "Cloudbrace", "type": "skill", "cost": 1, "rarity": "common",
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [_effect("block", 5), _afflict_all("weak", 1)],
			"upgrade": {"effects": [_effect("block", 7), _afflict_all("weak", 1)]}
		},
		"neutralSplinterArc": {
			"name": "Splinter Arc", "type": "attack", "cost": 1, "rarity": "common",
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [{"kind": "area", "amount": 3, "hits": 2}],
			"upgrade": {"effects": [{"kind": "area", "amount": 4, "hits": 2}]}
		},
		"neutralFuseCoil": {
			"name": "Fuse Coil", "type": "skill", "cost": 1, "rarity": "common", "retain": true, "exhaust": true,
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [_effect("energy", 2)],
			"upgrade": {"effects": [_effect("energy", 2), _effect("draw", 1)]}
		},
		"neutralForkedGust": {
			"name": "Forked Gust", "type": "attack", "cost": 1, "rarity": "uncommon",
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [_effect("area", 4), _effect("attack", 5)],
			"upgrade": {"effects": [_effect("area", 6), _effect("attack", 6)]}
		},
		"neutralStormmark": {
			"name": "Stormmark", "type": "skill", "cost": 1, "rarity": "uncommon", "exhaust": true,
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [_afflict_all("vulnerable", 1), _effect("draw", 1)],
			"upgrade": {"effects": [_afflict_all("vulnerable", 2), _effect("draw", 1)]}
		},
		"neutralSparksplitter": {
			"name": "Sparksplitter", "type": "attack", "cost": 1, "rarity": "rare",
			"introduced_in": Characters.STORMBREAK_REWARDS_VERSION,
			"effects": [{"kind": "area_energy", "amount": 6, "bonus": 4, "limit": 2}],
			"upgrade": {"effects": [{"kind": "area_energy", "amount": 8, "bonus": 4, "limit": 2}]}
		},
		"neutralInkknife": {
			"name": "Inkknife", "type": "attack", "cost": 1, "rarity": "common",
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("attack", 8), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("attack", 10), _effect("draw", 2)]}
		},
		"neutralBriarScreen": {
			"name": "Briar Screen", "type": "skill", "cost": 1, "rarity": "common",
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 7), _afflict("vulnerable", 1)],
			"upgrade": {"effects": [_effect("block", 10), _afflict("vulnerable", 1)]}
		},
		"neutralHookline": {
			"name": "Hookline", "type": "skill", "cost": 1, "rarity": "common",
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 5), _return_card("attack")],
			"upgrade": {"effects": [_effect("block", 7), _return_card("attack")]}
		},
		"neutralRepriseStrike": {
			"name": "Reprise Strike", "type": "attack", "cost": 1, "rarity": "uncommon",
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("attack", 6), _return_card("skill")],
			"upgrade": {"effects": [_effect("attack", 9), _return_card("skill")]}
		},
		"neutralShelterRoll": {
			"name": "Shelter Roll", "type": "skill", "cost": 1, "rarity": "uncommon", "exhaust": true,
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("draw", 2)],
			"upgrade": {"effects": [_effect("block", 10), _effect("draw", 2)]}
		},
		"neutralNightwatchStandard": {
			"name": "Nightwatch Standard", "type": "power", "cost": 1, "rarity": "rare",
			"introduced_in": Characters.SECOND_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 5), {"kind": "exhaust_guard", "amount": 1, "bonus": 1, "limit": 6}],
			"upgrade": {"effects": [_effect("block", 7), {"kind": "exhaust_guard", "amount": 2, "bonus": 1, "limit": 6}]}
		},
		"neutralLastLight": {
			"name": "Last Light", "type": "attack", "cost": 1, "rarity": "uncommon", "retain": true,
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [{"kind": "attack_empty_draw", "amount": 7, "bonus": 6}],
			"upgrade": {"effects": [{"kind": "attack_empty_draw", "amount": 10, "bonus": 6}]}
		},
		"neutralPackframe": {
			"name": "Packframe", "type": "skill", "cost": 1, "rarity": "common",
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [{"kind": "block_deep_draw", "amount": 5, "step": 2, "limit": 6}, _effect("draw", 1)],
			"upgrade": {"effects": [{"kind": "block_deep_draw", "amount": 8, "step": 2, "limit": 6}, _effect("draw", 1)]}
		},
		"neutralWaystone": {
			"name": "Waystone", "type": "power", "cost": 1, "rarity": "rare",
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 4), _boon("dexterity"), _boon("strength")],
			"upgrade": {"effects": [_effect("block", 7), _boon("dexterity"), _boon("strength")]}
		},
		"neutralFallowWard": {
			"name": "Fallow Ward", "type": "skill", "cost": 1, "rarity": "common",
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 6), _afflict("poison", 2)],
			"upgrade": {"effects": [_effect("block", 8), _afflict("poison", 3)]}
		},
		"neutralRivetBurst": {
			"name": "Rivet Burst", "type": "attack", "cost": 1, "rarity": "uncommon",
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [_effect("strip_block", 6), _effect("attack", 7)],
			"upgrade": {"effects": [_effect("strip_block", 9), _effect("attack", 10)]}
		},
		"neutralPilgrimsFlask": {
			"name": "Pilgrim's Flask", "type": "skill", "cost": 0, "rarity": "common", "exhaust": true,
			"introduced_in": Characters.LAST_LIGHT_REWARDS_VERSION,
			"effects": [_effect("heal", 3)],
			"upgrade": {"effects": [_effect("heal", 5)]}
		}
	}
	for card: Dictionary in definitions.values():
		card["character"] = Characters.NEUTRAL
		card["introduced_in"] = card.get("introduced_in", Characters.NEUTRAL_REWARDS_VERSION)
	return definitions

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _afflict(status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": "enemy", "status": status, "amount": amount}

static func _boon(status: String) -> Dictionary:
	return {"kind": "status", "target": "self", "status": status, "amount": 1}

static func _afflict_all(status: String, amount: int) -> Dictionary:
	return {"kind": "area_status", "status": status, "amount": amount}

static func _retain_guard(amount: int) -> Dictionary:
	return {"kind": "retain_guard", "amount": amount, "bonus": 2, "limit": 6}

static func _return_card(card_type: String) -> Dictionary:
	return {"kind": "return_discard", "amount": 1, "card_type": card_type}
