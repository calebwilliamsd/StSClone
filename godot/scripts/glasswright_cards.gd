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

# Glass Shards are 0-cost attacks that exhaust, so the Exhaust pile counts the ones played this fight.
static func _shards(amount: int) -> Dictionary:
	return {"kind": "create", "card": "glassShard", "amount": amount}

static func _per_shard(kind: String, amount: int, bonus: int, limit: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus, "limit": limit}

static func _on_shard(effects: Array) -> Dictionary:
	return {"kind": "on_shard", "amount": 1, "effects": effects}

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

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
		"glassShard": {
			"name": "Glass Shard", "plural": "Glass Shards", "type": "attack", "rarity": "common", "cost": 0,
			"exhaust": true, "combat_only": true, "introduced_in": Characters.GLASS_FURNACE_VERSION,
			"effects": [_hit(4)]
		},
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
		"glassStokeSleeve": _card("Stoke Sleeve", "skill", "common", 0,
			[_effect("heat", 2), _twin(1)],
			_up([_effect("heat", 3), _twin(1)]), {"exhaust": true}),
		"glassFurnaceJet": {
			"name": "Furnace Jet", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 4), _temper(3, [_effect("area", 6)])],
			"upgrade": {"effects": [_effect("area", 5), _temper(3, [_effect("area", 8)])]}
		},
		"glassBrightSeam": _card("Bright Seam", "skill", "uncommon", 1,
			[_shards(2), _refract(2)],
			_up([_shards(3), _refract(3)])),
		"glassQuenchSeal": _card("Quench Seal", "skill", "common", 1,
			[_effect("block", 7), _temper(2, [_mirror(1)])],
			_up([_effect("block", 10), _temper(2, [_mirror(1)])])),
		"glassColdSpare": _card("Cold Spare", "skill", "uncommon", 0,
			[_effect("block", 3), _cold([_bend("draw_to", 5, "Draw up to 5 cards")])],
			_up([_effect("block", 5), _cold([_bend("draw_to", 6, "Draw up to 6 cards")])]), {"retain": true}),
		"glassAnneal": {
			"name": "Thermal Mass", "type": "power", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("block", 5), _effect("kept_heat", 4)],
			"upgrade": {"effects": [_effect("block", 7), _effect("kept_heat", 3)]}
		},
		"glassPolish": _card("Polish the Bevel", "skill", "common", 1,
			[_effect("draw", 2), _bend("clone_last", 1, "Copy last card into deck")],
			_up([_effect("draw", 3), _bend("clone_last", 1, "Copy last card into deck")])),
		"glassRefractory": {
			"name": "Refractory Shell", "type": "power", "rarity": "rare", "cost": 1,
			"effects": [_effect("heat_cap", 3), _effect("heat", 2)],
			"upgrade": {"effects": [_effect("heat_cap", 3), _effect("heat", 4)]}
		},
		"glassKilnFan": {
			"name": "Kiln Fan", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(2, 2), _effect("heat", 2)],
			"upgrade": {"effects": [_hit(3, 2), _effect("heat", 2)]}
		},
		"glassSlagbloom": _card("Slagbloom", "attack", "rare", 2,
			[_hit(6, 2), _temper(3, [_twin(1)])],
			_up([_hit(8, 2), _temper(3, [_twin(1)])])),
		"glassQuickGlaze": {
			"name": "Laminate", "type": "power", "rarity": "uncommon", "cost": 1,
			"effects": [_on_shard([_effect("block", 2)])],
			"upgrade": {"effects": [_on_shard([_effect("block", 3)])]}
		},
		"glassThermalBond": _card("Thermal Bond", "skill", "common", 0,
			[_effect("selfLoss", 3), _effect("double_heat", 1)],
			_up([_effect("selfLoss", 2), _effect("double_heat", 1)])),
		"glassTemperedRim": _card("Cut the Rim", "attack", "uncommon", 0,
			[_hit(4), _temper(2, [_effect("energy", 1)])],
			_up([_hit(6), _temper(2, [_effect("energy", 1)])]), {"exhaust": true}),
		"glassDeadlight": {
			"name": "Deadlight Lens", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_per_shard("area_shards", 4, 1, 8)],
			"upgrade": {"effects": [_per_shard("area_shards", 6, 2, 12)]}
		},
		"glassUndercut": _card("Undercut", "skill", "common", 1,
			[_bend("steal_block", 1, "Steal the most Block a foe has"), _shards(1)],
			_up([_bend("steal_block", 1, "Steal the most Block a foe has"), _shards(2)]), {"introduced_in": 8}),
		"glassFilament": {
			"name": "Glass Filament", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": 8,
			"effects": [_per_shard("attack_shards", 5, 2, 12)],
			"upgrade": {"effects": [_per_shard("attack_shards", 7, 3, 15)]}
		},
		"glassAfterglow": _card("Afterglow", "skill", "common", 1,
			[_effect("block", 7), _kept([_bend("double_block", 1, "Double your Block")])],
			_up([_effect("block", 10), _kept([_bend("double_block", 1, "Double your Block")])]), {"introduced_in": 8}),
		"glassUmbrella": _card("Glass Umbrella", "skill", "uncommon", 1,
			[_per_shard("block_shards", 6, 2, 14), _mirror(1)],
			_up([_per_shard("block_shards", 8, 2, 16), _mirror(1)]), {"introduced_in": 8}),
		"glassRivetLens": _card("Rivet Lens", "attack", "uncommon", 1,
			[_hit(8), _brim(3, [_cast(1)])],
			_up([_hit(11), _brim(3, [_cast(1)])]), {"introduced_in": 8}),
		"glassSetMold": _card("Set the Mold", "power", "rare", 1,
			[_on_shard([_refract(1)])],
			_up([_on_shard([_refract(1)])], {"cost": 0}), {"introduced_in": 8}),
		"glassFlueDraft": _card("Flue Draft", "skill", "common", 1,
			[_intent_block(0, 12), _shards(1)],
			_up([_intent_block(0, 16), _shards(1)]), {"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION}),
		"glassCinderEtch": {
			"name": "Cinder Etch", "type": "attack", "rarity": "common", "cost": 0,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"exhaust": true, "effects": [_hit(4), _shards(1)],
			"upgrade": {"effects": [_hit(6), _shards(1)]}
		},
		"glassBasin": {
			"name": "Quench Basin", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION,
			"effects": [_effect("block", 6), _effect("quench", 3)],
			"upgrade": {"effects": [_effect("block", 8), _effect("quench", 4)]}
		},
		"glassPrismEdge": _card("Prism Edge", "attack", "uncommon", 1,
			[_hit(7), _refract(1)],
			_up([_hit(10), _refract(1)]), {"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION}),
		"glassThroughdraft": _card("Throughdraft", "skill", "uncommon", 1,
			[_effect("heat", 2), _temper(3, [_effect("energy", 1), _effect("draw", 2)])],
			_up([_effect("heat", 3), _temper(3, [_effect("energy", 1), _effect("draw", 2)])]), {"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION, "retain": true, "exhaust": true}),
		"glassSunFurnace": _card("Sun Furnace", "power", "rare", 1,
			[_effect("turn_shard", 1)],
			_up([_effect("turn_shard", 1)], {"cost": 0}), {"introduced_in": Characters.GLASSWRIGHT_REWARDS_VERSION}),
		"glassHeatSink": {
			"name": "Heat Sink", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block_heat", 6)],
			"upgrade": {"effects": [_effect("block_heat", 9)]}
		},
		"glassWaterline": _card("Waterline", "skill", "uncommon", 1,
			[_effect("heat", 1), _bend("temper_hand", 1, "Upgrade every card in hand")],
			_up([_effect("heat", 2), _bend("temper_hand", 1, "Upgrade every card in hand")]), {"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION, "exhaust": true}),
		"glassKilnReserve": _card("Kiln Reserve", "power", "rare", 1,
			[_bend("copy_costliest", 1, "Free copy of your priciest card"), _effect("opening_heat", 1)],
			_up([_bend("copy_costliest", 1, "Free copy of your priciest card"), _effect("opening_heat", 2)]), {"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION}),
		"glassRunningBead": _card("Running Bead", "attack", "common", 1,
			[_hit(5), _temper(2, [_twin(1)])],
			_up([_hit(8), _temper(2, [_twin(1)])]), {"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION}),
		"glassBellowsPin": {
			"name": "Bellows Pin", "type": "skill", "rarity": "common", "cost": 0, "retain": true, "exhaust": true,
			"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("heat", 1)],
			"upgrade": {"effects": [_effect("block", 5), _effect("heat", 2)]}
		},
		"glassPrismQuake": _card("Prism Quake", "attack", "uncommon", 2,
			[_effect("area", 7), _temper(3, [_bend("block_burst", 1, "Your Block hits all foes")])],
			_up([_effect("area", 10), _temper(3, [_bend("block_burst", 1, "Your Block hits all foes")])]), {"introduced_in": Characters.KILN_RESERVE_REWARDS_VERSION}),
		"glassColdChisel": _card("Cold Chisel", "attack", "common", 1,
			[_hit(7), _cold([_bend("crack_block", 4, "Deal 4 + its Block, removing it")])],
			_up([_hit(10), _cold([_bend("crack_block", 6, "Deal 6 + its Block, removing it")])]), {"introduced_in": Characters.COLDFIRE_REWARDS_VERSION}),
		"glassColdStart": _card("Cold Start", "skill", "common", 1,
			[_effect("block", 8), _cold([_mirror(1)])],
			_up([_effect("block", 11), _cold([_mirror(1)])]), {"introduced_in": Characters.COLDFIRE_REWARDS_VERSION}),
		"glassRadiantShard": {
			"name": "Molten Gob", "type": "attack", "rarity": "common", "cost": 1,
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
		"glassFrostedScreen": _card("Frosted Screen", "skill", "uncommon", 1,
			[_effect("block", 6), _cold([_mirror(2)])],
			_up([_effect("block", 9), _cold([_mirror(2)])]), {"introduced_in": Characters.COLDFIRE_REWARDS_VERSION}),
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
		"glassCracklingEdge": _card("Crackling Edge", "attack", "uncommon", 1,
			[_hit(7), _alight([_cast(1)])],
			_up([_hit(10), _alight([_cast(1)])]), {"introduced_in": Characters.EMBERWORK_REWARDS_VERSION}),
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
		"glassSlowChar": _card("Slow Char", "skill", "uncommon", 1,
			[_status("enemy", "scorch", 4), _temper(3, [_bend("skip_move", 1, "It skips a move")])],
			_up([_status("enemy", "scorch", 6), _temper(3, [_bend("skip_move", 1, "It skips a move")])]), {"introduced_in": Characters.EMBERWORK_REWARDS_VERSION}),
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
			"effects": [_shards(2), _per_shard("area_shards", 7, 2, 16)],
			"upgrade": {"effects": [_shards(2), _per_shard("area_shards", 10, 2, 20)]}
		},
		"glassLeadEdge": _card("Leaded Edge", "attack", "common", 1,
			[_hit(8), _swap_block()],
			_up([_hit(11), _swap_block()]), {"introduced_in": Characters.LEADWORK_REWARDS_VERSION}),
		"glassThickPane": {
			"name": "Thick Pane", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("set_block", 6)],
			"upgrade": {"effects": [_effect("block", 10), _effect("set_block", 9)]}
		},
		"glassShatter": _card("Shatter the Pane", "attack", "common", 1,
			[_bend("crack_block", 5, "Deal 5 + its Block, removing it"), _effect("heat", 1)],
			_up([_bend("crack_block", 8, "Deal 8 + its Block, removing it"), _effect("heat", 1)]), {"introduced_in": Characters.LEADWORK_REWARDS_VERSION}),
		"glassDoublePane": _card("Double Pane", "skill", "uncommon", 1,
			[_effect("block", 6), _bend("double_block", 1, "Double your Block")],
			_up([_effect("block", 9), _bend("double_block", 1, "Double your Block")]), {"introduced_in": Characters.LEADWORK_REWARDS_VERSION}),
		"glassClearView": _card("Clear View", "skill", "uncommon", 0,
			[_effect("draw", 1), _kept([_twin(1)])],
			_up([_effect("draw", 2), _kept([_twin(1)])]), {"introduced_in": Characters.LEADWORK_REWARDS_VERSION, "exhaust": true}),
		"glassLeadLine": {
			"name": "Lead Line", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LEADWORK_REWARDS_VERSION,
			"effects": [_effect("block", 5), _effect("turn_set", 6)],
			"upgrade": {"effects": [_effect("block", 7), _effect("turn_set", 9)]}
		},
		"glassGreatPane": _card("Great Pane", "skill", "rare", 2,
			[_effect("block", 12), _mirror(3)],
			_up([_effect("block", 16), _mirror(3)]), {"introduced_in": Characters.LEADWORK_REWARDS_VERSION}),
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
		"glassGatheringRod": _card("Gathering Rod", "skill", "common", 1,
			[_effect("block", 6), _brim(3, [_mirror(1)])],
			_up([_effect("block", 9), _brim(3, [_mirror(1)])]), {"introduced_in": Characters.BRIMWORK_REWARDS_VERSION}),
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
		"glassCrownGlass": _card("Crown Glass", "attack", "rare", 2,
			[_hit(18), _brim(5, [_bend("echo_last", 1, "Your last card resolves again")])],
			_up([_hit(24), _brim(5, [_bend("echo_last", 1, "Your last card resolves again")])]), {"introduced_in": Characters.BRIMWORK_REWARDS_VERSION}),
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
		"glassStressCrack": _card("Stress Crack", "attack", "uncommon", 1,
			[_effect("area", 5), _annealed(8, [_bend("block_burst", 1, "Your Block hits all foes")])],
			_up([_effect("area", 7), _annealed(8, [_bend("block_burst", 1, "Your Block hits all foes")])]), {"introduced_in": Characters.ANNEALING_REWARDS_VERSION}),
		"glassAnnealingOven": _card("Annealing Oven", "skill", "uncommon", 1,
			[_effect("block", 9), _annealed(12, [_effect("energy", 1)])],
			_up([_effect("block", 12), _annealed(12, [_effect("energy", 1)])]), {"introduced_in": Characters.ANNEALING_REWARDS_VERSION}),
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
