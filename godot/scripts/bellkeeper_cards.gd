extends RefCounted

# Bellkeeper rewards. The demo decks let the combat lab exercise these cards
# before there is a reward screen.
static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _splinters(amount: int) -> Dictionary:
	return {"kind": "create", "card": "copperSplinter", "amount": amount}

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func cards() -> Dictionary:
	return {
		"wedgeStrike": {
			"name": "Wedge Strike", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [{"kind": "attack_guard", "amount": 5, "bonus": 8}],
			"upgrade": {"effects": [{"kind": "attack_guard", "amount": 7, "bonus": 10}]}
		},
		"forkedClapper": {
			"name": "Forked Clapper", "type": "attack", "rarity": "uncommon", "cost": 2,
			"effects": [{"kind": "attack", "amount": 3, "hits": 4}],
			"upgrade": {"effects": [{"kind": "attack", "amount": 3, "hits": 5}]}
		},
		"ringTheFault": {
			"name": "Ring the Fault", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_status("enemy", "vulnerable", 1), _effect("attack", 4)],
			"upgrade": {"effects": [_status("enemy", "vulnerable", 2), _effect("attack", 5)]}
		},
		"hangingWeight": {
			"name": "Hanging Weight", "type": "attack", "rarity": "common", "cost": 2,
			"retain": true, "effects": [_effect("attack", 15)],
			"upgrade": {"effects": [_effect("attack", 19)]}
		},
		"backwash": {
			"name": "Backwash", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 4), _status("enemy", "poison", 3)],
			"upgrade": {"effects": [_effect("area", 5), _status("enemy", "poison", 5)]}
		},
		"moltenGasket": {
			"name": "Molten Gasket", "type": "skill", "rarity": "common", "cost": 1,
			"exhaust": true, "effects": [_effect("block", 8), _splinters(1)],
			"upgrade": {"effects": [_effect("block", 11), _splinters(1)]}
		},
		"castoffMantle": {
			"name": "Castoff Mantle", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("block_exhaust", 3)],
			"upgrade": {"effects": [_effect("block_exhaust", 5)]}
		},
		"sootFilter": {
			"name": "Soot Filter", "type": "skill", "rarity": "common", "cost": 1,
			"exhaust": true, "effects": [_effect("draw", 3)],
			"upgrade": {"effects": [_effect("draw", 4)]}
		},
		"rushwork": {
			"name": "Rushwork", "type": "skill", "rarity": "uncommon", "cost": 0,
			"exhaust": true, "effects": [_effect("selfLoss", 3), _effect("draw", 1), _splinters(2)],
			"upgrade": {"effects": [_effect("selfLoss", 2), _effect("draw", 1), _splinters(2)]}
		},
		"ratchetStep": {
			"name": "Ratchet Step", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_effect("attack", 5), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("attack", 7), _effect("draw", 1)]}
		},
		"rivercoat": {
			"name": "Rivercoat", "type": "power", "rarity": "rare", "cost": 2,
			"effects": [_status("self", "dexterity", 2), _effect("block", 4)],
			"upgrade": {"effects": [_status("self", "dexterity", 3), _effect("block", 4)]}
		},
		"bankTheEmbers": {
			"name": "Bank the Embers", "type": "skill", "rarity": "uncommon", "cost": 1,
			"retain": true, "effects": [_effect("block", 5), _effect("energy", 1)],
			"upgrade": {"effects": [_effect("block", 7), _effect("energy", 1)]}
		},
		"verdigrisPoultice": {
			"name": "Verdigris Poultice", "type": "skill", "rarity": "uncommon", "cost": 1,
			"exhaust": true, "effects": [_effect("heal", 3), _effect("block", 3)],
			"upgrade": {"effects": [_effect("heal", 5), _effect("block", 3)]}
		},
		"quietTheRoom": {
			"name": "Quiet the Room", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_status("enemy", "weak", 2), _effect("block", 4)],
			"upgrade": {"effects": [_status("enemy", "weak", 2), _effect("block", 6)]}
		},
		"crownTheClapper": {
			"name": "Crown the Clapper", "type": "power", "rarity": "rare", "cost": 2,
			"effects": [_effect("selfLoss", 4), _status("self", "strength", 3)],
			"upgrade": {"effects": [_effect("selfLoss", 4), _status("self", "strength", 4)]}
		},
		"latchkey": {
			"name": "Latchkey", "type": "attack", "rarity": "common", "cost": 0,
			"retain": true, "exhaust": true,
			"effects": [{"kind": "attack", "amount": 2, "hits": 2}],
			"upgrade": {"effects": [{"kind": "attack", "amount": 3, "hits": 2}]}
		}
	}

static func deck_presets() -> Dictionary:
	return {
		"pressure": [
			"bellHammer", "closeShutters", "closeShutters", "hookAndBrace", "wedgeStrike",
			"forkedClapper", "ringTheFault", "hangingWeight", "rushwork", "ratchetStep",
			"crownTheClapper", "latchkey", "verdigrisPoultice"
		],
		"bulwark": [
			"bellHammer", "closeShutters", "hookAndBrace", "tearTheClapper", "wedgeStrike",
			"backwash", "moltenGasket", "castoffMantle", "sootFilter", "rivercoat",
			"bankTheEmbers", "quietTheRoom", "hangingWeight"
		]
	}
