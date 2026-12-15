extends RefCounted

const Characters = preload("res://scripts/characters.gd")

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _splinters(amount: int) -> Dictionary:
	return {"kind": "create", "card": "copperSplinter", "amount": amount}

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func _breach_payoff() -> Dictionary:
	return {"kind": "breach_bonus", "amount": 1, "effects": [_effect("energy", 1), _effect("draw", 1)]}

# The bonus needs a Vulnerable target. Vulnerable then raises the whole hit as usual.
static func _fault(amount: int, bonus: int) -> Dictionary:
	return {"kind": "attack_fault", "amount": amount, "bonus": bonus}

# Cracked effects need at least one living Vulnerable enemy when they resolve.
static func _cracked(effects: Array) -> Dictionary:
	return {"kind": "cracked", "effects": effects}

# Held effects grow for each turn their card has stayed in hand, up to a limit. Only Retain cards can be held.
static func _held(kind: String, amount: int, bonus: int, limit: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus, "limit": limit}

# Pealing effects need this card to be at least the Nth card played this turn, counting itself.
static func _peal(count: int, effects: Array) -> Dictionary:
	return {"kind": "peal", "amount": count, "effects": effects}

static func _twice(amount: int) -> Dictionary:
	return {"kind": "attack", "amount": amount, "hits": 2}

# Recast returns the newest exhausted card to hand, free this turn.
static func _recast(amount: int) -> Dictionary:
	return {"kind": "recast", "amount": amount}

static func _per_vulnerable(amount: int, bonus: int, limit: int, hits := 1) -> Dictionary:
	var effect := {"kind": "attack_vuln", "amount": amount, "bonus": bonus, "limit": limit}
	if hits > 1:
		effect["hits"] = hits
	return effect

static func _on_splinter(effects: Array) -> Dictionary:
	return {"kind": "on_splinter", "amount": 1, "effects": effects}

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
			"effects": [_status("enemy", "vulnerable", 1), _per_vulnerable(2, 2, 6, 2)],
			"upgrade": {"effects": [_status("enemy", "vulnerable", 1), _per_vulnerable(3, 2, 8, 2)]}
		},
		"hangingWeight": {
			"name": "Hanging Weight", "type": "attack", "rarity": "common", "cost": 2,
			"retain": true, "effects": [_effect("attack", 15)],
			"upgrade": {"effects": [_effect("attack", 19)]}
		},
		"backwash": {
			"name": "Copper Mail", "type": "power", "rarity": "uncommon", "cost": 1,
			"effects": [_splinters(1), _on_splinter([_effect("block", 2)])],
			"upgrade": {"effects": [_splinters(2), _on_splinter([_effect("block", 2)])]}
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
			"name": "Singing Copper", "type": "power", "rarity": "rare", "cost": 2,
			"effects": [_splinters(2), _on_splinter([_status("enemy", "vulnerable", 1)])],
			"upgrade": {"cost": 1, "effects": [_splinters(3), _on_splinter([_status("enemy", "vulnerable", 1)])]}
		},
		"bankTheEmbers": {
			"name": "Bank the Embers", "type": "skill", "rarity": "uncommon", "cost": 1,
			"retain": true, "effects": [_effect("block", 5), _effect("energy", 1)],
			"upgrade": {"effects": [_effect("block", 7), _effect("energy", 1)]}
		},
		"verdigrisPoultice": {
			"name": "Lost Wax Casting", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("block", 3), _recast(2)],
			"upgrade": {"cost": 0, "effects": [_effect("block", 3), _recast(2)]}
		},
		"quietTheRoom": {
			"name": "Salvage Run", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 4), _recast(1)],
			"upgrade": {"effects": [_effect("block", 6), _recast(1)]}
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
		},
		"breachPlate": {
			"name": "Breach Plate", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"effects": [_effect("strip_block", 7), _effect("block", 5)],
			"upgrade": {"effects": [_effect("strip_block", 9), _effect("block", 8)]}
		},
		"bellowsRam": {
			"name": "Bellows Ram", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"effects": [_effect("attack", 8), _breach_payoff()],
			"upgrade": {"effects": [_effect("attack", 11), _breach_payoff()]}
		},
		"ashLedger": {
			"name": "Ash Ledger", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("exhaust_basic", 1), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("block", 8), _effect("exhaust_basic", 1), _effect("draw", 1)]}
		},
		"temperedBearing": {
			"name": "Tempered Bearing", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("exhaust_strength", 1)],
			"upgrade": {"effects": [_effect("block", 7), _effect("exhaust_strength", 1)]}
		},
		"cinderMaul": {
			"name": "Cinder Maul", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"effects": [_effect("block_exhaust", 3), {"kind": "attack_own_block", "amount": 5, "bonus": 5}],
			"upgrade": {"effects": [_effect("block_exhaust", 4), {"kind": "attack_own_block", "amount": 7, "bonus": 6}]}
		},
		"spareCasting": {
			"name": "Spare Casting", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.CINDERWORK_REWARDS_VERSION,
			"retain": true, "exhaust": true,
			"effects": [_effect("block", 4), _splinters(2)],
			"upgrade": {"effects": [_effect("block", 6), _splinters(2)]}
		},
		"shearPin": {
			"name": "Shear Pin", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("strip_block", 5), _effect("attack", 8)],
			"upgrade": {"effects": [_effect("strip_block", 7), _effect("attack", 11)]}
		},
		"patchedHull": {
			"name": "Patched Hull", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _splinters(1)],
			"upgrade": {"effects": [_effect("block", 10), _splinters(1)]}
		},
		"scrapHammer": {
			"name": "Scrap Hammer", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [{"kind": "attack_exhaust", "amount": 7, "bonus": 1, "limit": 10}],
			"upgrade": {"effects": [{"kind": "attack_exhaust", "amount": 9, "bonus": 1, "limit": 14}]}
		},
		"filingsHopper": {
			"name": "Filings Hopper", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("turn_splinter", 1)],
			"upgrade": {"cost": 0, "effects": [_effect("turn_splinter", 1)]}
		},
		"breakersRhythm": {
			"name": "Breaker's Rhythm", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("break_guard", 5)],
			"upgrade": {"effects": [_effect("block", 5), _effect("break_guard", 8)]}
		},
		"meltDown": {
			"name": "Melt Down", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("smelt", 4)],
			"upgrade": {"effects": [_effect("block", 9), _effect("smelt", 5)]}
		},
		"deepToll": {
			"name": "Deep Toll", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [{"kind": "attack_heavy", "amount": 18, "bonus": 3}],
			"upgrade": {"effects": [{"kind": "attack_heavy", "amount": 22, "bonus": 5}]}
		},
		"honedCopper": {
			"name": "Honed Copper", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.COPPERWORK_REWARDS_VERSION,
			"effects": [_effect("splinter_power", 2), _splinters(2)],
			"upgrade": {"effects": [_effect("splinter_power", 3), _splinters(2)]}
		},
		"swungBell": {
			"name": "Swung Bell", "type": "attack", "rarity": "common", "cost": 1, "retain": true,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_held("attack_held", 7, 4, 12)],
			"upgrade": {"effects": [_held("attack_held", 9, 5, 15)]}
		},
		"bracedBeam": {
			"name": "Braced Beam", "type": "skill", "rarity": "common", "cost": 1, "retain": true,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_held("block_held", 6, 3, 9)],
			"upgrade": {"effects": [_held("block_held", 8, 4, 12)]}
		},
		"checkTheRopes": {
			"name": "Check the Ropes", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 8), _effect("wind", 1)],
			"upgrade": {"effects": [_effect("block", 11), _effect("wind", 1)]}
		},
		"windTheWorks": {
			"name": "Wind the Works", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_effect("draw", 2), _effect("wind", 1)],
			"upgrade": {"effects": [_effect("draw", 2), _effect("wind", 3)]}
		},
		"longWatch": {
			"name": "Long Watch", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 3), _effect("held_guard", 6)],
			"upgrade": {"effects": [_effect("block", 4), _effect("held_guard", 9)]}
		},
		"fullPeal": {
			"name": "Full Peal", "type": "attack", "rarity": "uncommon", "cost": 1, "retain": true,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_held("area_held", 5, 3, 9)],
			"upgrade": {"effects": [_held("area_held", 7, 4, 12)]}
		},
		"greatBell": {
			"name": "Great Bell", "type": "attack", "rarity": "rare", "cost": 2, "retain": true,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_held("attack_held", 15, 8, 24)],
			"upgrade": {"effects": [_held("attack_held", 19, 10, 30)]}
		},
		"clockworkHeart": {
			"name": "Clockwork Heart", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.LONG_WATCH_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("turn_wind", 1)],
			"upgrade": {"effects": [_effect("block", 9), _effect("turn_wind", 1)]}
		},
		"hairlineTap": {
			"name": "Hairline Tap", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_effect("attack", 6), _status("enemy", "vulnerable", 1)],
			"upgrade": {"effects": [_effect("attack", 8), _status("enemy", "vulnerable", 2)]}
		},
		"splitTheSeam": {
			"name": "Split the Seam", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_per_vulnerable(5, 2, 10)],
			"upgrade": {"effects": [_per_vulnerable(8, 3, 14)]}
		},
		"shoreUp": {
			"name": "Shore Up", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_effect("block", 8), _cracked([_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 10), _cracked([_effect("block", 6)])]}
		},
		"widenTheFault": {
			"name": "Widen the Fault", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_status("enemy", "vulnerable", 1), _effect("double_vulnerable", 1), _effect("draw", 1)],
			"upgrade": {"effects": [_status("enemy", "vulnerable", 1), _effect("double_vulnerable", 1), _effect("draw", 2)]}
		},
		"groundShock": {
			"name": "Ground Shock", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_effect("area", 7), {"kind": "area_status", "status": "vulnerable", "amount": 1}],
			"upgrade": {"effects": [_effect("area", 10), {"kind": "area_status", "status": "vulnerable", "amount": 1}]}
		},
		"rubbleWall": {
			"name": "Rubble Wall", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("fault_guard", 5)],
			"upgrade": {"effects": [_effect("block", 8), _effect("fault_guard", 7)]}
		},
		"bringItDown": {
			"name": "Bring It Down", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_per_vulnerable(9, 4, 21)],
			"upgrade": {"effects": [_per_vulnerable(12, 5, 27)]}
		},
		"endlessTremor": {
			"name": "Endless Tremor", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}, _effect("vulnerable_hold", 1)],
			"upgrade": {"effects": [_effect("block", 6), {"kind": "area_status", "status": "vulnerable", "amount": 1}, _effect("vulnerable_hold", 1)]}
		},
		"changeRinger": {
			"name": "Change Ringer", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("attack", 7), _peal(2, [_effect("attack", 4)])],
			"upgrade": {"effects": [_effect("attack", 9), _peal(2, [_effect("attack", 6)])]}
		},
		"ropeSally": {
			"name": "Rope Sally", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _peal(2, [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 9), _peal(2, [_effect("block", 6)])]}
		},
		"tenorStrike": {
			"name": "Tenor Strike", "type": "attack", "rarity": "common", "cost": 0,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("attack", 4), _peal(3, [_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("attack", 6), _peal(3, [_effect("draw", 1)])]}
		},
		"callChange": {
			"name": "Call Change", "type": "skill", "rarity": "uncommon", "cost": 0,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_splinters(1), _peal(3, [_effect("energy", 1)])],
			"upgrade": {"effects": [_splinters(2), _peal(3, [_effect("energy", 1)])]}
		},
		"roundOfBells": {
			"name": "Round of Bells", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_twice(3), _peal(3, [_twice(3)])],
			"upgrade": {"effects": [_twice(4), _peal(3, [_twice(4)])]}
		},
		"plainHunt": {
			"name": "Plain Hunt", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("block", 8), _peal(2, [{"kind": "area_status", "status": "vulnerable", "amount": 1}])],
			"upgrade": {"effects": [_effect("block", 11), _peal(2, [{"kind": "area_status", "status": "vulnerable", "amount": 1}])]}
		},
		"grandsire": {
			"name": "Grandsire", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("attack", 20), _peal(4, [_effect("attack", 12)])],
			"upgrade": {"effects": [_effect("attack", 25), _peal(4, [_effect("attack", 14)])]}
		},
		"quarterPeal": {
			"name": "Quarter Peal", "type": "skill", "rarity": "rare", "cost": 0, "exhaust": true,
			"introduced_in": Characters.PEALWORK_REWARDS_VERSION,
			"effects": [_effect("draw", 2), _peal(4, [_effect("energy", 2)])],
			"upgrade": {"effects": [_effect("draw", 3), _peal(4, [_effect("energy", 2)])]}
		},
		"mutedClapper": {
			"name": "Muted Clapper", "type": "skill", "rarity": "common", "cost": 0, "retain": true,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_held("block_held", 3, 2, 6), _cracked([_effect("draw", 1)])],
			"upgrade": {"effects": [_held("block_held", 5, 2, 8), _cracked([_effect("draw", 1)])]}
		},
		"openingRound": {
			"name": "Opening Round", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_effect("attack", 7), _peal(2, [_splinters(1)])],
			"upgrade": {"effects": [_effect("attack", 10), _peal(2, [_splinters(1)])]}
		},
		"swarfShield": {
			"name": "Swarf Shield", "type": "skill", "rarity": "common", "cost": 0,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_effect("block", 2), _cracked([_splinters(1)])],
			"upgrade": {"effects": [_effect("block", 4), _cracked([_splinters(1)])]}
		},
		"shatterToll": {
			"name": "Shatter Toll", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_effect("area", 5), _cracked([_effect("area", 3)])],
			"upgrade": {"effects": [_effect("area", 7), _cracked([_effect("area", 4)])]}
		},
		"rewindTheFrame": {
			"name": "Rewind the Frame", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("wind", 1), _cracked([_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 8), _effect("wind", 2), _cracked([_effect("draw", 1)])]}
		},
		"foundersBell": {
			"name": "Founder's Bell", "type": "attack", "rarity": "rare", "cost": 2, "retain": true,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_held("attack_held", 12, 6, 24), _cracked([_effect("draw", 1)])],
			"upgrade": {"effects": [_held("attack_held", 15, 7, 28), _cracked([_effect("draw", 2)])]}
		},
		"lastChange": {
			"name": "Last Change", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}, _splinters(2)],
			"upgrade": {"cost": 0, "effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}, _splinters(2)]}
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
		],
		"cinderwork": [
			"breachPlate", "bellowsRam", "ashLedger", "temperedBearing", "cinderMaul", "spareCasting", "wedgeStrike",
			"closeShutters", "hangingWeight", "sootFilter", "castoffMantle", "tearTheClapper", "quietTheRoom", "bellHammer"
		],
		"copperwork": [
			"shearPin", "patchedHull", "scrapHammer", "filingsHopper", "breakersRhythm", "meltDown", "deepToll", "honedCopper",
			"tearTheClapper", "spareCasting", "crownTheClapper", "closeShutters", "bellHammer", "wedgeStrike"
		],
		"longwatch": [
			"swungBell", "bracedBeam", "checkTheRopes", "windTheWorks", "longWatch", "fullPeal", "greatBell", "clockworkHeart",
			"closeShutters", "hookAndBrace", "bellHammer", "quietTheRoom", "hangingWeight", "bankTheEmbers"
		],
		"faultline": [
			"hairlineTap", "splitTheSeam", "shoreUp", "widenTheFault", "groundShock", "rubbleWall", "bringItDown", "endlessTremor",
			"ringTheFault", "closeShutters", "hookAndBrace", "bellHammer", "quietTheRoom", "forkedClapper"
		],
		"pealwork": [
			"changeRinger", "ropeSally", "tenorStrike", "callChange", "roundOfBells", "plainHunt", "grandsire", "quarterPeal",
			"tearTheClapper", "spareCasting", "closeShutters", "bellHammer", "wedgeStrike", "hookAndBrace"
		],
		"recasting": [
			"mutedClapper", "openingRound", "swarfShield", "shatterToll", "rewindTheFrame", "foundersBell", "lastChange",
			"ringTheFault", "closeShutters", "hookAndBrace", "bellHammer", "tearTheClapper", "spareCasting", "wedgeStrike"
		]
	}
