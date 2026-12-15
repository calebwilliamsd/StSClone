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
		"wedgeStrike": {
			"name": "Wedge Strike", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [{"kind": "attack_guard", "amount": 5, "bonus": 8}],
			"upgrade": {"effects": [{"kind": "attack_guard", "amount": 7, "bonus": 10}]}
		},
		"forkedClapper": _card("Forked Clapper", "attack", "uncommon", 2,
			[{"kind": "attack", "amount": 3, "hits": 4}, _peal(3, [_refract(1)])],
			_up([{"kind": "attack", "amount": 3, "hits": 5}, _peal(3, [_refract(1)])])),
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
		"sootFilter": _card("Soot Filter", "skill", "common", 1,
			[_effect("draw", 2), _bend("play_block", 2, "+2 Block per card this turn")],
			_up([_effect("draw", 3), _bend("play_block", 2, "+2 Block per card this turn")]), {"exhaust": true}),
		"rushwork": {
			"name": "Rushwork", "type": "skill", "rarity": "uncommon", "cost": 0,
			"exhaust": true, "effects": [_effect("selfLoss", 3), _effect("draw", 1), _splinters(2)],
			"upgrade": {"effects": [_effect("selfLoss", 2), _effect("draw", 1), _splinters(2)]}
		},
		"ratchetStep": _card("Ratchet Step", "attack", "common", 1,
			[_effect("attack", 5), _cast(1)],
			_up([_effect("attack", 8), _cast(1)])),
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
		"breachPlate": _card("Breach Plate", "skill", "common", 1,
			[_swap_block(), _effect("block", 4)],
			_up([_swap_block(), _effect("block", 7)]), {"introduced_in": Characters.CINDERWORK_REWARDS_VERSION}),
		"bellowsRam": _card("Bellows Ram", "attack", "uncommon", 1,
			[_effect("attack", 8), _bend("steal_strength", 1, "Steal 1 Strength")],
			_up([_effect("attack", 11), _bend("steal_strength", 2, "Steal 2 Strength")]), {"introduced_in": Characters.CINDERWORK_REWARDS_VERSION}),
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
		"cinderMaul": _card("Cinder Maul", "attack", "uncommon", 1,
			[_effect("block", 6), _bend("block_burst", 1, "Your Block hits all foes")],
			_up([_effect("block", 9), _bend("block_burst", 1, "Your Block hits all foes")]), {"introduced_in": Characters.CINDERWORK_REWARDS_VERSION}),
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
		"deepToll": _card("Deep Toll", "attack", "rare", 2,
			[_effect("attack", 14), _turncoat()],
			_up([_effect("attack", 18), _turncoat()]), {"introduced_in": Characters.COPPERWORK_REWARDS_VERSION}),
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
		"hairlineTap": _card("Hairline Tap", "attack", "common", 1,
			[_intent_hit(4, 12), _status("enemy", "vulnerable", 1)],
			_up([_intent_hit(6, 16), _status("enemy", "vulnerable", 2)]), {"introduced_in": Characters.FAULTLINE_REWARDS_VERSION}),
		"splitTheSeam": {
			"name": "Split the Seam", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.FAULTLINE_REWARDS_VERSION,
			"effects": [_per_vulnerable(5, 2, 10)],
			"upgrade": {"effects": [_per_vulnerable(8, 3, 14)]}
		},
		"shoreUp": _card("Shore Up", "skill", "common", 1,
			[_effect("block", 8), _cracked([_mirror(1)])],
			_up([_effect("block", 11), _cracked([_mirror(1)])]), {"introduced_in": Characters.FAULTLINE_REWARDS_VERSION}),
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
		"changeRinger": _card("Change Ringer", "attack", "common", 1,
			[_effect("attack", 7), _peal(2, [_twin(1)])],
			_up([_effect("attack", 10), _peal(2, [_twin(1)])]), {"introduced_in": Characters.PEALWORK_REWARDS_VERSION}),
		"ropeSally": _card("Rope Sally", "skill", "common", 1,
			[_effect("block", 6), _peal(2, [_bend("double_block", 1, "Double your Block")])],
			_up([_effect("block", 9), _peal(2, [_bend("double_block", 1, "Double your Block")])]), {"introduced_in": Characters.PEALWORK_REWARDS_VERSION}),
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
		"plainHunt": _card("Plain Hunt", "skill", "uncommon", 1,
			[_effect("block", 8), _peal(2, [_bend("skip_move", 1, "It skips a move")])],
			_up([_effect("block", 11), _peal(2, [_bend("skip_move", 1, "It skips a move")])]), {"introduced_in": Characters.PEALWORK_REWARDS_VERSION}),
		"grandsire": _card("Grandsire", "attack", "rare", 2,
			[_peal(3, [_fate(30)]), _effect("attack", 20)],
			_up([_peal(3, [_fate(40)]), _effect("attack", 25)]), {"introduced_in": Characters.PEALWORK_REWARDS_VERSION}),
		"quarterPeal": _card("Quarter Peal", "skill", "rare", 0,
			[_effect("draw", 2), _peal(3, [_twin(2)])],
			_up([_effect("draw", 3), _peal(3, [_twin(2)])]), {"introduced_in": Characters.PEALWORK_REWARDS_VERSION, "exhaust": true}),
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
		"rewindTheFrame": _card("Rewind the Frame", "skill", "uncommon", 1,
			[_effect("block", 6), _rewind(2)],
			_up([_effect("block", 9), _rewind(2)]), {"introduced_in": Characters.RECASTING_REWARDS_VERSION}),
		"foundersBell": {
			"name": "Founder's Bell", "type": "attack", "rarity": "rare", "cost": 2, "retain": true,
			"introduced_in": Characters.RECASTING_REWARDS_VERSION,
			"effects": [_held("attack_held", 12, 6, 24), _cracked([_effect("draw", 1)])],
			"upgrade": {"effects": [_held("attack_held", 15, 7, 28), _cracked([_effect("draw", 2)])]}
		},
		"lastChange": _card("Last Change", "skill", "rare", 1,
			[{"kind": "area_status", "status": "vulnerable", "amount": 1}, _bend("skip_all", 1, "Every foe skips a move")],
			_up([{"kind": "area_status", "status": "vulnerable", "amount": 1}, _bend("skip_all", 1, "Every foe skips a move")], {"cost": 0}), {"introduced_in": Characters.RECASTING_REWARDS_VERSION, "exhaust": true})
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
