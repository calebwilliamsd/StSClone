extends RefCounted

const Characters = preload("res://scripts/characters.gd")

# Follow asks for one immediately preceding card of the listed type. Every
# conditional still leaves a base action, so the player can break the pattern
# to block, change targets, or save Energy.
static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _hit(amount: int, hits: int = 1) -> Dictionary:
	var effect := _effect("attack", amount)
	if hits > 1:
		effect["hits"] = hits
	return effect

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func _follow(after: String, effects: Array) -> Dictionary:
	return {"kind": "follow", "after": after, "effects": effects}

# Dimmed effects need at least one living Weak enemy when they resolve.
static func _dimmed(effects: Array) -> Dictionary:
	return {"kind": "dimmed", "effects": effects}

static func _motes(amount: int) -> Dictionary:
	return {"kind": "create", "card": "mothMote", "amount": amount}

# Grows with the Dust Motes played so far in the fight.
static func _per_mote(kind: String, amount: int, bonus: int, limit: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus, "limit": limit}

# Festering effects need one living enemy with at least this much Poison.
static func _fester(poison: int, effects: Array) -> Dictionary:
	return {"kind": "fester", "amount": poison, "effects": effects}

static func _area_status(status: String, amount: int) -> Dictionary:
	return {"kind": "area_status", "status": status, "amount": amount}

static func _pattern(order: Array, effects: Array) -> Dictionary:
	return {"kind": "pattern", "order": order, "effects": effects}

# Pupate sets the top card of the discard pile aside. It returns upgraded and free after this many turns.
static func _pupate(turns := 2) -> Dictionary:
	return {"kind": "pupate", "amount": turns}

# Spread gives every other living enemy up to this much of the target's Poison.
static func _spread(amount: int) -> Dictionary:
	return {"kind": "copy_poison", "amount": amount}

static func _scale(kind: String, amount: int, bonus: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus}

static func _on(kind: String, effects: Array) -> Dictionary:
	return {"kind": kind, "amount": 1, "effects": effects}

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func cards() -> Dictionary:
	var r26 := {"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION}
	var silk := {"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION}
	var long := {"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION}
	var dusk := {"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION}
	var dust := {"introduced_in": Characters.DUSTWING_REWARDS_VERSION}
	var rot := {"introduced_in": Characters.ROTSILK_REWARDS_VERSION}
	var ecl := {"introduced_in": Characters.ECLOSION_REWARDS_VERSION}
	var aa := ["attack", "attack"]
	var a_s := ["attack", "skill"]
	var sa := ["skill", "attack"]
	var ss := ["skill", "skill"]
	return {
		"mothNick": {
			"name": "Nick", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(6)],
			"upgrade": {"effects": [_hit(9)]}
		},
		"mothGuard": {
			"name": "Fold the Wings", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5)],
			"upgrade": {"effects": [_effect("block", 8)]}
		},
		"mothStitch": {
			"name": "Serrated Stitch", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(5), _follow("skill", [_hit(6)])],
			"upgrade": {"effects": [_hit(6), _follow("skill", [_hit(8)])]}
		},
		"mothScreen": {
			"name": "Silk Screen", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5), _follow("attack", [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 7), _follow("attack", [_effect("block", 5)])]}
		},
		"mothPinwheel": {
			"name": "Pinwheel", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 4), _follow("attack", [_effect("area", 4)])],
			"upgrade": {"effects": [_effect("area", 5), _follow("attack", [_effect("area", 6)])]}
		},
		"mothMote": {
			"name": "Dust Mote", "plural": "Dust Motes", "type": "skill", "rarity": "common", "cost": 0, "exhaust": true, "combat_only": true,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_effect("block", 2), _status("enemy", "poison", 1)]
		},
		# Patterns: the order of this turn's cards.
		"mothSeamRipper": _card("Seam Ripper", "attack", "common", 1,
			[{"kind": "attack_guard", "amount": 9, "bonus": 5}], _up([{"kind": "attack_guard", "amount": 11, "bonus": 7}])),
		"mothCutLacing": _card("Cut Lacing", "skill", "common", 0,
			[_effect("strip_block", 6), _follow("attack", [_effect("draw", 1)])],
			_up([_effect("strip_block", 9), _follow("attack", [_effect("draw", 1)])])),
		"mothSlipstitch": _card("Slipstitch", "skill", "common", 0,
			[_effect("block", 2), _pattern(a_s, [_effect("draw", 2)])],
			_up([_effect("block", 4), _pattern(a_s, [_effect("draw", 2)])]), {"exhaust": true}),
		"mothTack": _card("Tack Stitch", "attack", "common", 0,
			[_scale("attack_plays", 2, 2)], _up([_scale("attack_plays", 3, 3)]), r26),
		"mothCrossweave": _card("Crossweave", "skill", "common", 1,
			[_effect("block", 5), _pattern(sa, [_effect("draw", 2)])],
			_up([_effect("block", 6), _pattern(sa, [_effect("draw", 2)])]), r26),
		"mothAwl": _card("Awl Thrust", "attack", "common", 1,
			[_hit(5), _pattern(a_s, [_status("enemy", "vulnerable", 2)])],
			_up([_hit(7), _pattern(a_s, [_status("enemy", "vulnerable", 2)])]), r26),
		"mothDarningLunge": _card("Darning Lunge", "attack", "common", 1,
			[_hit(5), _pattern(ss, [_hit(16)])], _up([_hit(6), _pattern(ss, [_hit(22)])]), silk),
		"mothGossamerGuard": _card("Gossamer Guard", "skill", "common", 1,
			[_effect("block", 5), _pattern(aa, [_area_status("weak", 1)])],
			_up([_effect("block", 6), _pattern(aa, [_area_status("weak", 1)])]), silk),
		"mothLongStitch": _card("Long Stitch", "attack", "common", 1,
			[_scale("attack_patterns", 4, 10)], _up([_scale("attack_patterns", 5, 13)]), long),
		"mothLooseThread": _card("Loose Thread", "attack", "common", 0,
			[_hit(3), _pattern(["any", "any"], [_effect("draw", 1)])],
			_up([_hit(4), _pattern(["any", "any"], [_effect("draw", 1)])]), long),
		"mothGatheredSilk": _card("Gathered Silk", "skill", "uncommon", 1,
			[_scale("block_patterns", 4, 10)], _up([_scale("block_patterns", 5, 13)]), long),
		"mothNest": _card("Silk Nest", "skill", "uncommon", 1,
			[_scale("block_plays", 4, 2)], _up([_scale("block_plays", 5, 3)]), {"retain": true}),
		"mothRavel": _card("Ravel", "skill", "uncommon", 1,
			[_effect("block", 4), _pattern(sa, [_effect("energy", 1), _pupate(1)])],
			_up([_effect("block", 5), _pattern(sa, [_effect("energy", 1), _pupate(1)])]),
			{"retain": true, "introduced_in": Characters.MOTHBINDER_REWARDS_VERSION}),
		"mothFanlash": _card("Fan Lash", "attack", "uncommon", 1,
			[_effect("area", 4), _pattern(ss, [_effect("area", 14)])],
			_up([_effect("area", 5), _pattern(ss, [_effect("area", 19)])]), r26),
		"mothSilkenRhythm": _card("Silken Rhythm", "power", "uncommon", 1,
			[_on("on_pattern", [_effect("block", 3)])], _up([_on("on_pattern", [_effect("block", 4)])]), silk),
		"mothWeaversCount": _card("Weaver's Count", "power", "uncommon", 1,
			[_on("on_pattern", [_effect("draw", 1)])], _up([_on("on_pattern", [_effect("draw", 1)])], {"cost": 0}), long),
		"mothHammerKnot": _card("Hammer Knot", "attack", "rare", 2,
			[_hit(9), _pattern(a_s, [_hit(32)])], _up([_hit(12), _pattern(a_s, [_hit(38)])])),
		"mothTension": _card("Draw Taut", "power", "rare", 1,
			[_on("on_pattern", [_effect("energy", 1)])], _up([_on("on_pattern", [_effect("energy", 1)])], {"cost": 0})),
		"mothUnspool": _card("Unspool", "attack", "rare", 1,
			[_scale("attack_patterns", 4, 16)], _up([_scale("attack_patterns", 5, 22)]), long),
		# Plague: Poison, Spread and Dust Motes.
		"mothDarkVeil": _card("Sable Veil", "skill", "common", 1,
			[_effect("block", 6), _status("enemy", "weak", 1)], _up([_effect("block", 8), _status("enemy", "weak", 1)])),
		"mothDustfall": _card("Dustfall", "skill", "common", 1,
			[_status("enemy", "poison", 4), _follow("attack", [_spread(5)])],
			_up([_status("enemy", "poison", 5), _follow("attack", [_spread(7)])]), r26),
		"mothBriarPiercer": _card("Briar Piercer", "attack", "common", 1,
			[{"kind": "attack_poison", "amount": 6, "bonus": 9}], _up([{"kind": "attack_poison", "amount": 8, "bonus": 12}]), r26),
		"mothDuskCut": _card("Dusk Cut", "attack", "common", 1,
			[_hit(5), _status("enemy", "weak", 1)], _up([_hit(8), _status("enemy", "weak", 1)]), dusk),
		"mothMuffledStep": _card("Muffled Step", "skill", "common", 1,
			[_effect("block", 5), _dimmed([_effect("block", 2)])], _up([_effect("block", 7), _dimmed([_effect("block", 3)])]), dusk),
		"mothPowderedNeedle": _card("Powdered Needle", "attack", "common", 1,
			[_hit(5), _motes(1)], _up([_hit(7), _motes(1)]), dust),
		"mothDustShawl": _card("Dust Shawl", "skill", "common", 1,
			[_effect("block", 4), _motes(1)], _up([_effect("block", 6), _motes(1)]), dust),
		"mothRisingCloud": _card("Rising Cloud", "attack", "common", 1,
			[_per_mote("attack_motes", 7, 2, 10)], _up([_per_mote("attack_motes", 9, 2, 14)]), dust),
		"mothBlightBarb": _card("Blight Barb", "attack", "common", 1,
			[_hit(4), _status("enemy", "poison", 2)], _up([_hit(5), _status("enemy", "poison", 3)]), rot),
		"mothSporeQuilt": _card("Spore Quilt", "skill", "common", 1,
			[_effect("block", 5), _fester(5, [_effect("block", 3)])], _up([_effect("block", 6), _fester(5, [_effect("block", 4)])]), rot),
		"mothPuffball": _card("Puffball", "skill", "common", 0,
			[_area_status("poison", 2)], _up([_area_status("poison", 2)]), {"exhaust": true, "introduced_in": Characters.ROTSILK_REWARDS_VERSION}),
		"mothPollen": _card("Pollen Needle", "attack", "uncommon", 1,
			[_hit(4), _status("enemy", "poison", 3), _follow("skill", [_spread(4)])],
			_up([_hit(4), _status("enemy", "poison", 4), _follow("skill", [_spread(6)])])),
		"mothSporefall": _card("Sporefall", "skill", "uncommon", 1,
			[_area_status("poison", 2), _fester(6, [_effect("draw", 2)])], _up([_area_status("poison", 3), _fester(6, [_effect("draw", 2)])]), r26),
		"mothSporeRelay": _card("Spore Relay", "skill", "uncommon", 1,
			[_status("enemy", "poison", 3), _spread(4)], _up([_status("enemy", "poison", 4), _spread(6)]), silk),
		"mothHatching": _card("Hatching", "attack", "uncommon", 1,
			[_hit(4), _effect("burst_poison", 2)], _up([_hit(5), _effect("burst_poison", 3)]), long),
		"mothThickDust": _card("Thick Dust", "skill", "uncommon", 1,
			[_per_mote("block_motes", 6, 2, 8)], _up([_per_mote("block_motes", 8, 2, 10)]), dust),
		"mothWingbeat": _card("Wingbeat", "skill", "uncommon", 0,
			[_motes(2)], _up([_motes(3)]), {"exhaust": true, "introduced_in": Characters.DUSTWING_REWARDS_VERSION}),
		"mothSmotheringDust": _card("Smothering Dust", "skill", "uncommon", 1,
			[_area_status("weak", 1), _area_status("poison", 2)],
			_up([_area_status("weak", 1), _area_status("poison", 3)]), dusk),
		"mothRotLure": _card("Rot Lure", "skill", "uncommon", 1,
			[_status("enemy", "poison", 4), _fester(8, [_effect("energy", 1)])],
			_up([_status("enemy", "poison", 5), _fester(8, [_effect("energy", 1)])]), rot),
		"mothMildewShroud": _card("Mildew Shroud", "skill", "uncommon", 1,
			[_effect("block", 5), _fester(4, [_area_status("weak", 1)])], _up([_effect("block", 8), _fester(4, [_area_status("weak", 1)])]), rot),
		"mothCreepingRot": _card("Creeping Rot", "attack", "uncommon", 1,
			[_effect("area", 4), _area_status("poison", 2)], _up([_effect("area", 5), _area_status("poison", 2)]), rot),
		"mothHungryBrood": _card("Hungry Brood", "power", "rare", 2,
			[_effect("turn_poison", 3)], _up([_effect("turn_poison", 3)], {"cost": 1}), long),
		"mothEclipseWings": _card("Eclipse Wings", "skill", "rare", 2,
			[_effect("block", 10), _area_status("weak", 2)], _up([_effect("block", 13), _area_status("weak", 3)]),
			{"exhaust": true, "introduced_in": Characters.DUSKVEIL_REWARDS_VERSION}),
		"mothDrainLamp": _card("Drain the Lamp", "attack", "rare", 2,
			[_effect("attack_drain", 13)], _up([_effect("attack_drain", 17)]), dusk),
		"mothGreatFlight": _card("Great Flight", "attack", "rare", 2,
			[_per_mote("area_motes", 10, 2, 12)], _up([_per_mote("area_motes", 13, 2, 16)]), dust),
		"mothGlitteringDust": _card("Glittering Dust", "power", "rare", 1,
			[_motes(1), _effect("mote_blast", 3)], _up([_motes(1), _effect("mote_blast", 5)]), dust),
		"mothBloomburst": _card("Rot Bloom", "attack", "rare", 2,
			[_scale("attack_rot", 5, 1)], _up([_scale("attack_rot", 9, 1)]), rot),
		"mothDeepRot": _card("Deep Rot", "skill", "rare", 1,
			[_status("enemy", "poison", 4), _spread(20)], _up([_status("enemy", "poison", 6), _spread(20)]),
			{"exhaust": true, "introduced_in": Characters.ROTSILK_REWARDS_VERSION}),
		# Molting: Pupate a card now, and it returns upgraded and free.
		"mothSnapThread": _card("Snap Thread", "attack", "common", 0,
			[_hit(3), _pupate()], _up([_hit(5), _pupate()]), {"exhaust": true}),
		"mothSoftLanding": _card("Soft Landing", "skill", "common", 1,
			[_effect("block", 4), _pupate(1)], _up([_effect("block", 5), _pupate(1)]),
			{"retain": true, "introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION}),
		"mothFlicker": _card("Flicker", "skill", "common", 0,
			[_pupate(), _effect("draw", 1)], _up([_pupate(), _effect("draw", 2)]),
			{"exhaust": true, "introduced_in": Characters.DUSKVEIL_REWARDS_VERSION}),
		"mothPupalShell": _card("Pupal Shell", "skill", "common", 1,
			[_effect("block", 5), _pupate()], _up([_effect("block", 7), _pupate()]), ecl),
		"mothGauzeJab": _card("Gauze Jab", "attack", "common", 1,
			[_scale("attack_emerged", 5, 2), _status("enemy", "poison", 2)],
			_up([_scale("attack_emerged", 6, 3), _status("enemy", "poison", 2)]), ecl),
		"mothFoilWings": _card("Foil Wings", "skill", "uncommon", 2,
			[_effect("block", 9), _pupate()], _up([_effect("block", 12), _pupate()]), r26),
		"mothBalm": _card("Moth Balm", "skill", "uncommon", 1,
			[_effect("block", 4), _effect("heal", 3), _pupate()], _up([_effect("block", 5), _effect("heal", 4), _pupate()]),
			{"exhaust": true}),
		"mothMolting": _card("Shed Skin", "skill", "uncommon", 1,
			[_pupate(), _effect("draw", 2)], _up([_pupate(), _effect("draw", 2)], {"cost": 0}), ecl),
		"mothLastCocoon": _card("Last Cocoon", "skill", "rare", 2,
			[_effect("block", 9), _pupate(1)], _up([_effect("block", 12), _pupate(1)]),
			{"retain": true, "exhaust": true, "introduced_in": Characters.MOTHBINDER_REWARDS_VERSION}),
		"mothWideLoom": _card("Endless Molt", "power", "rare", 1,
			[_on("on_emerge", [_effect("draw", 2), _effect("energy", 1)])],
			_up([_on("on_emerge", [_effect("draw", 2), _effect("energy", 1)])], {"cost": 0}), r26),
		"mothImago": _card("Imago", "attack", "rare", 2,
			[_scale("attack_emerged", 7, 4)], _up([_scale("attack_emerged", 9, 5)]), ecl),
		"mothFinalMolt": _card("Final Molt", "skill", "rare", 1,
			[_pupate(), _pupate(), _pupate()], _up([_pupate(), _pupate(), _pupate()], {"cost": 0}),
			{"exhaust": true, "introduced_in": Characters.ECLOSION_REWARDS_VERSION}),
		# Bridges between the three.
		"mothNightDust": _card("Night Dust", "skill", "common", 1,
			[_area_status("poison", 2), _pattern(aa, [_area_status("poison", 4)])],
			_up([_area_status("poison", 3), _pattern(aa, [_area_status("poison", 5)])])),
		"mothAshVeil": _card("Ash Veil", "skill", "common", 1,
			[_effect("block", 4), _pattern(aa, [_spread(14)])], _up([_effect("block", 5), _pattern(aa, [_spread(19)])]), ecl),
		"mothLampSnuffer": _card("Lamp Snuffer", "attack", "common", 1,
			[_hit(5), _follow("skill", [_pupate()])], _up([_hit(7), _follow("skill", [_pupate()])]), dusk),
		"mothWidowcut": _card("Widowcut", "attack", "uncommon", 1,
			[_hit(4), _status("enemy", "poison", 2), _pattern(sa, [_spread(14)])],
			_up([_hit(5), _status("enemy", "poison", 2), _pattern(sa, [_spread(19)])]), silk),
		"mothSwarm": _card("Shake the Wings", "skill", "uncommon", 1,
			[_effect("block", 4), _motes(2)], _up([_effect("block", 4), _motes(3)]), long),
		"mothSealedHem": _card("Threadbare", "skill", "uncommon", 1,
			[_effect("block", 4), _pattern(aa, [_pupate(1)])], _up([_effect("block", 5), _pattern(aa, [_pupate(1)])]), r26),
		"mothDrift": _card("Drift of Wings", "skill", "uncommon", 1,
			[_effect("block", 5), _pupate(), _follow("attack", [_area_status("poison", 2)])],
			_up([_effect("block", 6), _pupate(), _follow("attack", [_area_status("poison", 2)])])),
		"mothWitherLash": _card("Wither Lash", "attack", "uncommon", 1,
			[_effect("area", 3), _area_status("poison", 2), _pupate()],
			_up([_effect("area", 4), _area_status("poison", 2), _pupate()]), ecl),
		"mothDustCloak": _card("Spore Count", "power", "uncommon", 1,
			[_effect("spore_count", 1)], _up([_effect("spore_count", 1)], {"cost": 0}), dusk),
		"mothNursery": _card("Silk Husk", "power", "uncommon", 1,
			[_on("on_emerge", [_area_status("poison", 2)])], _up([_on("on_emerge", [_area_status("poison", 4)])]), dust),
		"mothLantern": _card("Loom of Hours", "power", "rare", 1,
			[_on("on_pattern", [_area_status("poison", 2)])], _up([_on("on_pattern", [_area_status("poison", 3)])])),
	}

static func starting_deck(tideworks_starter := true) -> Array:
	return [
		"mothNick", "mothNick", "mothNick", "mothPinwheel" if tideworks_starter else "mothNick",
		"mothGuard", "mothGuard", "mothGuard", "mothScreen" if tideworks_starter else "mothGuard",
		"mothStitch", "mothScreen"
	]

static func deck_presets() -> Dictionary:
	return {
		"silksteel": [
			"mothNick", "mothNick", "mothGuard", "mothGuard", "mothStitch",
			"mothScreen", "mothSeamRipper", "mothCutLacing", "mothSnapThread",
			"mothHammerKnot", "mothPinwheel", "mothSlipstitch", "mothTension"
		],
		"nightspore": [
			"mothNick", "mothGuard", "mothGuard", "mothStitch", "mothScreen",
			"mothNightDust", "mothPollen", "mothNest", "mothDarkVeil", "mothLantern",
			"mothDrift", "mothBalm", "mothSeamRipper"
		],
		"sporeweave": [
			"mothTack", "mothDustfall", "mothCrossweave", "mothAwl", "mothFoilWings", "mothBriarPiercer",
			"mothSporefall", "mothRavel", "mothFanlash", "mothSealedHem", "mothWideLoom", "mothLastCocoon",
			"mothStitch", "mothScreen", "mothPollen"
		],
		"silkenrhythm": [
			"mothDarningLunge", "mothGossamerGuard", "mothSporeRelay", "mothSoftLanding", "mothWidowcut", "mothSilkenRhythm",
			"mothDustfall", "mothTack", "mothStitch", "mothScreen", "mothBriarPiercer", "mothFanlash", "mothCrossweave", "mothPinwheel"
		],
		"longthread": [
			"mothLongStitch", "mothGatheredSilk", "mothLooseThread", "mothHatching", "mothSwarm", "mothWeaversCount",
			"mothUnspool", "mothHungryBrood", "mothStitch", "mothScreen", "mothTack", "mothPinwheel", "mothDustfall", "mothCrossweave"
		],
		"duskveil": [
			"mothDuskCut", "mothMuffledStep", "mothLampSnuffer", "mothSmotheringDust", "mothDustCloak", "mothFlicker",
			"mothEclipseWings", "mothDrainLamp", "mothNick", "mothScreen", "mothStitch", "mothGossamerGuard", "mothDarkVeil", "mothPinwheel"
		],
		"dustwing": [
			"mothPowderedNeedle", "mothDustShawl", "mothRisingCloud", "mothThickDust", "mothWingbeat", "mothNursery",
			"mothGreatFlight", "mothGlitteringDust", "mothSwarm", "mothStitch", "mothScreen", "mothTack", "mothPinwheel", "mothBriarPiercer"
		],
		"rotsilk": [
			"mothBlightBarb", "mothSporeQuilt", "mothPuffball", "mothRotLure", "mothMildewShroud", "mothCreepingRot",
			"mothBloomburst", "mothDeepRot", "mothPollen", "mothNightDust", "mothStitch", "mothScreen", "mothTack", "mothPinwheel"
		],
		"eclosion": [
			"mothGauzeJab", "mothAshVeil", "mothPupalShell", "mothWitherLash", "mothMolting", "mothImago", "mothFinalMolt",
			"mothNick", "mothGuard", "mothStitch", "mothScreen", "mothPinwheel", "mothTack", "mothPollen"
		]
	}
