extends RefCounted

const Characters = preload("res://scripts/characters.gd")

# Heat can be saved across turns. Temper effects trade that shared stockpile
# for immediate advantages, so drawing two spenders creates a real choice.
static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _hit(amount: int, hits: int = 1) -> Dictionary:
	var effect := _effect("attack", amount)
	if hits > 1:
		effect["hits"] = hits
	return effect

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func _temper(heat: int, effects: Array) -> Dictionary:
	return {"kind": "temper", "amount": heat, "effects": effects}

static func _cold(effects: Array) -> Dictionary:
	return {"kind": "cold", "effects": effects}

# Alight effects need at least one living enemy with Scorch when they resolve.
static func _alight(effects: Array) -> Dictionary:
	return {"kind": "alight", "effects": effects}

# Brimming effects need at least that much held Heat and spend none of it.
static func _brim(heat: int, effects: Array) -> Dictionary:
	return {"kind": "brim", "amount": heat, "effects": effects}

# Annealed effects need at least that much Block held when they resolve, counting Block this card gave first.
static func _annealed(block: int, effects: Array) -> Dictionary:
	return {"kind": "annealed", "amount": block, "effects": effects}

# Kept effects need Block that Set carried over from last turn.
static func _kept(effects: Array) -> Dictionary:
	return {"kind": "kept", "effects": effects}

static func cards() -> Dictionary:
	return {
		"glassScore": {
			"name": "Score the Pane", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(6), _effect("heat", 1)],
			"upgrade": {"effects": [_hit(9), _effect("heat", 1)]}
		},
		"glassApron": {
			"name": "Silica Apron", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5), _effect("heat", 1)],
			"upgrade": {"effects": [_effect("block", 8), _effect("heat", 1)]}
		},
		"glassKilnTap": {
			"name": "Kiln Tap", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(5), _temper(2, [_hit(5)])],
			"upgrade": {"effects": [_hit(6), _temper(2, [_hit(7)])]}
		},
		"glassBafflePlate": {
			"name": "Baffle Plate", "type": "skill", "rarity": "common", "cost": 1,
			"retain": true, "effects": [_effect("block", 4), _temper(2, [_effect("block", 6)])],
			"upgrade": {"effects": [_effect("block", 6), _temper(2, [_effect("block", 6)])]}
		},
		"glassStokeSleeve": {
			"name": "Stoke Sleeve", "type": "skill", "rarity": "common", "cost": 0,
			"exhaust": true, "effects": [_effect("heat", 2), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("heat", 3), _effect("draw", 1)]}
		},
		"glassFurnaceJet": {
			"name": "Furnace Jet", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 4), _temper(3, [_effect("area", 6)])],
			"upgrade": {"effects": [_effect("area", 5), _temper(3, [_effect("area", 8)])]}
		},
		"glassBrightSeam": {
			"name": "Bright Seam", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_hit(4), _temper(2, [_status("enemy", "vulnerable", 2), _hit(3)])],
			"upgrade": {"effects": [_hit(6), _temper(2, [_status("enemy", "vulnerable", 3), _hit(3)])]}
		},
		"glassQuenchSeal": {
			"name": "Quench Seal", "type": "skill", "rarity": "common", "cost": 1,
			"exhaust": true, "effects": [_effect("block", 8), _effect("heat", 2)],
			"upgrade": {"effects": [_effect("block", 11), _effect("heat", 2)]}
		},
		"glassColdSpare": {
			"name": "Cold Spare", "type": "skill", "rarity": "uncommon", "cost": 0,
			"retain": true, "effects": [_effect("block", 2), _temper(2, [_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 3), _temper(2, [_effect("draw", 2)])]}
		},
		"glassAnneal": {
			"name": "Anneal the Edge", "type": "power", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("heat", 1), _temper(3, [_status("self", "strength", 3)])],
			"upgrade": {"effects": [_effect("heat", 2), _temper(3, [_status("self", "strength", 3)])]}
		},
		"glassPolish": {
			"name": "Polish the Bevel", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("draw", 2), _effect("heat", 1)],
			"upgrade": {"effects": [_effect("draw", 3), _effect("heat", 1)]}
		},
		"glassRefractory": {
			"name": "Refractory Shell", "type": "power", "rarity": "rare", "cost": 2,
			"effects": [_effect("block", 11), _temper(4, [_status("self", "dexterity", 3)])],
			"upgrade": {"effects": [_effect("block", 13), _temper(3, [_status("self", "dexterity", 3)])]}
		},
		"glassKilnFan": {
			"name": "Kiln Fan", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(2, 2), _effect("heat", 2)],
			"upgrade": {"effects": [_hit(3, 2), _effect("heat", 2)]}
		},
		"glassSlagbloom": {
			"name": "Slagbloom", "type": "attack", "rarity": "rare", "cost": 2,
			"effects": [_hit(5, 2), _temper(4, [_hit(7, 2)])],
			"upgrade": {"effects": [_hit(6, 2), _temper(4, [_hit(9, 2)])]}
		},
		"glassQuickGlaze": {
			"name": "Quick Glaze", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_status("enemy", "weak", 1), _effect("block", 6), _temper(2, [_effect("draw", 1)])],
			"upgrade": {"effects": [_status("enemy", "weak", 2), _effect("block", 8),
				_temper(2, [_effect("draw", 1)])]}
		},
		"glassThermalBond": {
			"name": "Thermal Bond", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("selfLoss", 3), _effect("heat", 3), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("selfLoss", 2), _effect("heat", 3), _effect("draw", 1)]}
		},
		"glassTemperedRim": {
			"name": "Cut the Rim", "type": "attack", "rarity": "uncommon", "cost": 0,
			"exhaust": true, "effects": [_hit(3), _temper(3, [_effect("energy", 1), _effect("draw", 1)])],
			"upgrade": {"effects": [_hit(5), _temper(2, [_effect("energy", 1), _effect("draw", 1)])]}
		},
		"glassDeadlight": {
			"name": "Deadlight Lens", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_hit(7), _temper(2, [_status("enemy", "poison", 4)])],
			"upgrade": {"effects": [_hit(8), _temper(2, [_status("enemy", "poison", 5)])]}
		},
		"glassUndercut": {
			"name": "Undercut", "type": "skill", "rarity": "common", "cost": 1, "introduced_in": 8,
			"effects": [_effect("strip_block", 7), _temper(2, [_effect("strip_block", 7)])],
			"upgrade": {"effects": [_effect("strip_block", 9), _temper(2, [_effect("strip_block", 8)])]}
		},
		"glassFilament": {
			"name": "Filament", "type": "attack", "rarity": "common", "cost": 1, "introduced_in": 8,
			"effects": [_hit(4), _effect("draw", 1), _temper(2, [_effect("block", 6)])],
			"upgrade": {"effects": [_hit(6), _effect("draw", 1), _temper(2, [_effect("block", 7)])]}
		},
		"glassAfterglow": {
			"name": "Afterglow", "type": "skill", "rarity": "common", "cost": 1, "introduced_in": 8,
			"exhaust": true, "effects": [_effect("block", 8), _temper(2, [_effect("heal", 3)])],
			"upgrade": {"effects": [_effect("block", 10), _temper(2, [_effect("heal", 4)])]}
		},
		"glassUmbrella": {
			"name": "Glass Umbrella", "type": "skill", "rarity": "uncommon", "cost": 1, "introduced_in": 8,
			"effects": [_effect("block", 6), _temper(2, [_effect("area", 4)])],
			"upgrade": {"effects": [_effect("block", 8), _temper(2, [_effect("area", 5)])]}
		},
		"glassRivetLens": {
			"name": "Rivet Lens", "type": "attack", "rarity": "uncommon", "cost": 1, "introduced_in": 8,
			"effects": [_effect("selfLoss", 2), _hit(7), _effect("heat", 2)],
			"upgrade": {"effects": [_effect("selfLoss", 1), _hit(9), _effect("heat", 2)]}
		},
		"glassSetMold": {
			"name": "Set the Mold", "type": "power", "rarity": "rare", "cost": 1, "introduced_in": 8,
			"effects": [_effect("heat", 2), _temper(4, [_status("self", "strength", 2),
				_status("self", "dexterity", 2)])],
			"upgrade": {"effects": [_effect("heat", 3), _temper(4, [_status("self", "strength", 2),
				_status("self", "dexterity", 2)])]}
		},
		"glassFlueDraft": {
			"name": "Flue Draft", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("heat", 1), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("block", 8), _effect("heat", 1), _effect("draw", 1)]}
		},
		"glassCinderEtch": {
			"name": "Cinder Etch", "type": "attack", "rarity": "common", "cost": 0, "exhaust": true,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_hit(4), _effect("heat", 1)],
			"upgrade": {"effects": [_hit(6), _effect("heat", 2)]}
		},
		"glassBasin": {
			"name": "Quench Basin", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("quench", 3)],
			"upgrade": {"effects": [_effect("block", 8), _effect("quench", 4)]}
		},
		"glassPrismEdge": {
			"name": "Prism Edge", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_hit(8), _temper(2, [_status("self", "strength", 2)])],
			"upgrade": {"effects": [_hit(11), _temper(2, [_status("self", "strength", 2)])]}
		},
		"glassThroughdraft": {
			"name": "Throughdraft", "type": "skill", "rarity": "uncommon", "cost": 1, "retain": true, "exhaust": true,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 3), _effect("heat", 2), _temper(3, [_effect("energy", 1), _effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 5), _effect("heat", 2), _temper(2, [_effect("energy", 1), _effect("draw", 2)])]}
		},
		"glassSunFurnace": {
			"name": "Sun Furnace", "type": "attack", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_hit(7), _temper(3, [_status("enemy", "scorch", 4)])],
			"upgrade": {"effects": [_hit(10), _temper(3, [_status("enemy", "scorch", 5)])]}
		},
		"glassHeatSink": {
			"name": "Heat Sink", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block_heat", 6)],
			"upgrade": {"effects": [_effect("block_heat", 9)]}
		},
		"glassWaterline": {
			"name": "Waterline", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block", 5), {"kind": "quench", "amount": 3, "draw_at": 2}],
			"upgrade": {"effects": [_effect("block", 8), {"kind": "quench", "amount": 3, "draw_at": 2}]}
		},
		"glassKilnReserve": {
			"name": "Kiln Reserve", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("opening_heat", 1)],
			"upgrade": {"effects": [_effect("block", 4), _effect("opening_heat", 2)]}
		},
		"glassRunningBead": {
			"name": "Running Bead", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_hit(5), _effect("heat", 1), _temper(2, [_hit(3), _effect("draw", 1)])],
			"upgrade": {"effects": [_hit(7), _effect("heat", 1), _temper(2, [_hit(4), _effect("draw", 1)])]}
		},
		"glassBellowsPin": {
			"name": "Bellows Pin", "type": "skill", "rarity": "common", "cost": 0, "retain": true, "exhaust": true,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("heat", 1)],
			"upgrade": {"effects": [_effect("block", 5), _effect("heat", 2)]}
		},
		"glassPrismQuake": {
			"name": "Prism Quake", "type": "attack", "rarity": "uncommon", "cost": 2,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("area", 5), _temper(3, [
				{"kind": "area_status", "status": "vulnerable", "amount": 1}, _effect("area", 7)])],
			"upgrade": {"effects": [_effect("area", 7), _temper(3, [
				{"kind": "area_status", "status": "vulnerable", "amount": 2}, _effect("area", 8)])]}
		},
		"glassColdChisel": {
			"name": "Cold Chisel", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_hit(8), _cold([_hit(6)])],
			"upgrade": {"effects": [_hit(10), _cold([_hit(8)])]}
		},
		"glassColdStart": {
			"name": "Cold Start", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_effect("block", 9), _cold([_effect("heat", 2)])],
			"upgrade": {"effects": [_effect("block", 12), _cold([_effect("heat", 3)])]}
		},
		"glassRadiantShard": {
			"name": "Radiant Shard", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_effect("attack_heat", 8)],
			"upgrade": {"effects": [_effect("attack_heat", 11)]}
		},
		"glassCoolingRack": {
			"name": "Cooling Rack", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_effect("temper_guard", 5)],
			"upgrade": {"effects": [_effect("temper_guard", 8)]}
		},
		"glassRekindle": {
			"name": "Rekindle", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_effect("double_heat", 1), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("heat", 1), _effect("double_heat", 1), _effect("draw", 1)]}
		},
		"glassFrostedScreen": {
			"name": "Frosted Screen", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [{"kind": "area_status", "status": "weak", "amount": 1}, _effect("block", 5), _cold([_effect("block", 4)])],
			"upgrade": {"effects": [{"kind": "area_status", "status": "weak", "amount": 1}, _effect("block", 7), _cold([_effect("block", 5)])]}
		},
		"glassFlashover": {
			"name": "Flashover", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [{"kind": "area_vent", "amount": 8, "bonus": 3}],
			"upgrade": {"effects": [{"kind": "area_vent", "amount": 12, "bonus": 3}]}
		},
		"glassSparkShower": {
			"name": "Shower of Sparks", "type": "power", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.COLDFIRE_REWARDS_VERSION,
			"effects": [_effect("temper_blast", 5)],
			"upgrade": {"effects": [_effect("temper_blast", 7)]}
		},
		"glassEmberFlick": {
			"name": "Ember Flick", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_hit(5), _status("enemy", "scorch", 2)],
			"upgrade": {"effects": [_hit(8), _status("enemy", "scorch", 2)]}
		},
		"glassCracklingEdge": {
			"name": "Crackling Edge", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_alight([_effect("draw", 1)]), _hit(8)],
			"upgrade": {"effects": [_alight([_effect("draw", 1)]), _hit(11)]}
		},
		"glassKilnMitts": {
			"name": "Kiln Mitts", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _alight([_effect("heat", 2)])],
			"upgrade": {"effects": [_effect("block", 10), _alight([_effect("heat", 2)])]}
		},
		"glassSootVeil": {
			"name": "Soot Veil", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 6), {"kind": "area_status", "status": "scorch", "amount": 2}],
			"upgrade": {"effects": [_effect("block", 9), {"kind": "area_status", "status": "scorch", "amount": 2}]}
		},
		"glassSlowChar": {
			"name": "Slow Char", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_effect("block", 4), _status("enemy", "scorch", 3), _temper(2, [_status("enemy", "scorch", 2)])],
			"upgrade": {"effects": [_effect("block", 6), _status("enemy", "scorch", 4), _temper(2, [_status("enemy", "scorch", 2)])]}
		},
		"glassDrawFlame": {
			"name": "Draw the Flame", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [{"kind": "attack_scorch", "amount": 6, "bonus": 2}],
			"upgrade": {"effects": [{"kind": "attack_scorch", "amount": 8, "bonus": 3}]}
		},
		"glassEverlit": {
			"name": "Everlit Kiln", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [{"kind": "area_status", "status": "scorch", "amount": 2}, _effect("scorch_hold", 1)],
			"upgrade": {"effects": [{"kind": "area_status", "status": "scorch", "amount": 4}, _effect("scorch_hold", 1)]}
		},
		"glassBlowback": {
			"name": "Blowback", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.EMBERWORK_REWARDS_VERSION,
			"effects": [_effect("area", 9), {"kind": "area_status", "status": "scorch", "amount": 2}, _temper(3, [{"kind": "area_status", "status": "scorch", "amount": 3}])],
			"upgrade": {"effects": [_effect("area", 12), {"kind": "area_status", "status": "scorch", "amount": 2}, _temper(3, [{"kind": "area_status", "status": "scorch", "amount": 3}])]}
		},
		"glassLeadEdge": {
			"name": "Leaded Edge", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_hit(8), _effect("set_block", 6)],
			"upgrade": {"effects": [_hit(11), _effect("set_block", 8)]}
		},
		"glassThickPane": {
			"name": "Thick Pane", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("set_block", 6)],
			"upgrade": {"effects": [_effect("block", 10), _effect("set_block", 9)]}
		},
		"glassShatter": {
			"name": "Shatter the Pane", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [{"kind": "attack_shatter", "amount": 7, "limit": 14}],
			"upgrade": {"effects": [{"kind": "attack_shatter", "amount": 9, "limit": 22}]}
		},
		"glassDoublePane": {
			"name": "Double Pane", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 6), _temper(2, [_effect("block", 5), _effect("set_block", 8)])],
			"upgrade": {"effects": [_effect("block", 8), _temper(2, [_effect("block", 6), _effect("set_block", 12)])]}
		},
		"glassClearView": {
			"name": "Clear View", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("draw", 1), _kept([_effect("heat", 2), _effect("draw", 1)])],
			"upgrade": {"effects": [_effect("draw", 2), _kept([_effect("heat", 2), _effect("draw", 1)])]}
		},
		"glassLeadLine": {
			"name": "Lead Line", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("turn_set", 6)],
			"upgrade": {"effects": [_effect("block", 7), _effect("turn_set", 9)]}
		},
		"glassGreatPane": {
			"name": "Great Pane", "type": "skill", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 15), _effect("set_block", 15)],
			"upgrade": {"effects": [_effect("block", 20), _effect("set_block", 20)]}
		},
		"glassRoseWindow": {
			"name": "Rose Window", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("kept_blast", 8)],
			"upgrade": {"effects": [_effect("kept_blast", 12)]}
		},
		"glassMoltenLip": {
			"name": "Molten Lip", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_hit(6), _effect("heat", 1), _brim(3, [_hit(5)])],
			"upgrade": {"effects": [_hit(9), _effect("heat", 1), _brim(3, [_hit(7)])]}
		},
		"glassGatheringRod": {
			"name": "Gathering Rod", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("heat", 1), _brim(3, [_effect("block", 5)])],
			"upgrade": {"effects": [_effect("block", 9), _effect("heat", 1), _brim(3, [_effect("block", 6)])]}
		},
		"glassHotPunty": {
			"name": "Hot Punty", "type": "attack", "rarity": "common", "cost": 0,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_hit(4), _brim(2, [_effect("draw", 1)])],
			"upgrade": {"effects": [_hit(6), _brim(2, [_effect("draw", 1)])]}
		},
		"glassBankedCoals": {
			"name": "Banked Coals", "type": "skill", "rarity": "uncommon", "cost": 0, "retain": true,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_effect("heat", 1), _brim(3, [_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("heat", 2), _brim(3, [_effect("energy", 1)])]}
		},
		"glassOverflow": {
			"name": "Overflow", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_effect("area", 6), _brim(3, [_effect("area", 5)])],
			"upgrade": {"effects": [_effect("area", 8), _brim(3, [_effect("area", 6)])]}
		},
		"glassCrucibleWall": {
			"name": "Crucible Wall", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_effect("block", 9), _brim(3, [_effect("set_block", 6)])],
			"upgrade": {"effects": [_effect("block", 12), _brim(3, [_effect("set_block", 8)])]}
		},
		"glassCrownGlass": {
			"name": "Crown Glass", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_hit(16), _brim(4, [_hit(12)])],
			"upgrade": {"effects": [_hit(20), _brim(4, [_hit(16)])]}
		},
		"glassFullGather": {
			"name": "Full Gather", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.BRIMWORK_REWARDS_VERSION,
			"effects": [_effect("double_heat", 1), _brim(6, [_effect("energy", 2), _effect("draw", 1)])],
			"upgrade": {"cost": 0, "effects": [_effect("double_heat", 1), _brim(6, [_effect("energy", 2), _effect("draw", 1)])]}
		},
		"glassBulwarkLens": {
			"name": "Bulwark Lens", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_effect("block", 8), _annealed(10, [_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 9), _annealed(10, [_effect("draw", 2)])]}
		},
		"glassHotSlab": {
			"name": "Hot Slab", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_hit(7), _effect("heat", 1), _annealed(6, [_hit(5)])],
			"upgrade": {"effects": [_hit(9), _effect("heat", 1), _annealed(6, [_hit(7)])]}
		},
		"glassMarver": {
			"name": "Marver", "type": "skill", "rarity": "common", "cost": 0,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_effect("block", 4), _annealed(8, [_effect("heat", 2)])],
			"upgrade": {"effects": [_effect("block", 6), _annealed(8, [_effect("heat", 2)])]}
		},
		"glassStressCrack": {
			"name": "Stress Crack", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_effect("area", 5), _annealed(8, [_effect("area", 5)])],
			"upgrade": {"effects": [_effect("area", 7), _annealed(8, [_effect("area", 6)])]}
		},
		"glassAnnealingOven": {
			"name": "Annealing Oven", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_effect("block", 9), _effect("heat", 1), _annealed(12, [_effect("energy", 1)])],
			"upgrade": {"effects": [_effect("block", 11), _effect("heat", 1), _annealed(12, [_effect("energy", 1), _effect("draw", 1)])]}
		},
		"glassLehr": {
			"name": "Lehr", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_hit(16), _annealed(12, [_hit(16)])],
			"upgrade": {"effects": [_hit(20), _annealed(12, [_hit(20)])]}
		},
		"glassToughenedPane": {
			"name": "Toughened Pane", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.ANNEALING_REWARDS_VERSION,
			"effects": [_effect("block", 12), _annealed(16, [_effect("energy", 2), _effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 15), _annealed(16, [_effect("energy", 2), _effect("draw", 3)])]}
		}
	}

static func starting_deck() -> Array:
	return [
		"glassScore", "glassScore", "glassScore", "glassScore",
		"glassApron", "glassApron", "glassApron", "glassApron",
		"glassKilnTap", "glassBafflePlate"
	]

static func deck_presets() -> Dictionary:
	return {
		"heatshield": [
			"glassScore", "glassScore", "glassApron", "glassApron", "glassBafflePlate",
			"glassColdSpare", "glassQuickGlaze", "glassPolish", "glassQuenchSeal",
			"glassRefractory", "glassDeadlight", "glassKilnTap", "glassThermalBond"
		],
		"flashforge": [
			"glassScore", "glassScore", "glassApron", "glassApron", "glassKilnTap",
			"glassStokeSleeve", "glassFurnaceJet", "glassBrightSeam", "glassKilnFan",
			"glassSlagbloom", "glassAnneal", "glassTemperedRim", "glassQuenchSeal"
		],
		"forgework": [
			"glassScore", "glassScore", "glassApron", "glassApron", "glassUndercut",
			"glassFilament", "glassAfterglow", "glassUmbrella", "glassRivetLens", "glassSetMold",
			"glassStokeSleeve", "glassKilnTap", "glassBafflePlate"
		],
		"crucible": [
			"glassFlueDraft", "glassCinderEtch", "glassBasin", "glassPrismEdge", "glassThroughdraft", "glassSunFurnace",
			"glassScore", "glassApron", "glassStokeSleeve", "glassUndercut", "glassSetMold", "glassFilament", "glassFurnaceJet"
		],
		"kilnreserve": [
			"glassHeatSink", "glassWaterline", "glassKilnReserve", "glassRunningBead", "glassBellowsPin", "glassPrismQuake",
			"glassScore", "glassApron", "glassKilnTap", "glassUndercut", "glassBafflePlate", "glassSunFurnace",
			"glassStokeSleeve", "glassPrismEdge"
		],
		"coldfire": [
			"glassColdChisel", "glassColdStart", "glassRadiantShard", "glassCoolingRack", "glassRekindle", "glassFrostedScreen",
			"glassFlashover", "glassSparkShower", "glassScore", "glassApron", "glassKilnTap", "glassBafflePlate",
			"glassStokeSleeve", "glassFurnaceJet"
		],
		"emberwork": [
			"glassEmberFlick", "glassCracklingEdge", "glassKilnMitts", "glassSootVeil", "glassSlowChar", "glassDrawFlame",
			"glassEverlit", "glassBlowback", "glassScore", "glassApron", "glassKilnTap", "glassBafflePlate",
			"glassStokeSleeve", "glassPolish"
		],
		"leadwork": [
			"glassLeadEdge", "glassThickPane", "glassShatter", "glassDoublePane", "glassClearView", "glassLeadLine",
			"glassGreatPane", "glassRoseWindow", "glassScore", "glassApron", "glassKilnTap", "glassBafflePlate",
			"glassStokeSleeve", "glassFlueDraft"
		],
		"brimwork": [
			"glassMoltenLip", "glassGatheringRod", "glassHotPunty", "glassBankedCoals", "glassOverflow", "glassCrucibleWall",
			"glassCrownGlass", "glassFullGather", "glassScore", "glassApron", "glassKilnTap", "glassBafflePlate",
			"glassStokeSleeve", "glassQuenchSeal"
		],
		"annealing": [
			"glassBulwarkLens", "glassHotSlab", "glassMarver", "glassStressCrack", "glassAnnealingOven", "glassLehr",
			"glassToughenedPane", "glassCrucibleWall", "glassScore", "glassApron", "glassKilnTap", "glassBafflePlate", "glassQuenchSeal"
		]
	}
