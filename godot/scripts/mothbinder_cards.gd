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
			[_invert(), _hit(7)],
			_up([_invert(), _hit(10)])),
		"mothCutLacing": _card("Cut Lacing", "skill", "common", 0,
			[_effect("strip_block", 6), _follow("attack", [_twin(1)])],
			_up([_effect("strip_block", 9), _follow("attack", [_twin(1)])])),
		"mothSlipstitch": _card("Slipstitch", "skill", "common", 0,
			[_loan(2), _effect("energy", 1)],
			_up([_loan(3), _effect("energy", 1)]), {"exhaust": true}),
		"mothTack": _card("Tack Stitch", "attack", "common", 0,
			[_hit(4), _pattern(ss, [_cast(1)])],
			_up([_hit(6), _pattern(ss, [_cast(1)])]), r26),
		"mothCrossweave": _card("Crossweave", "skill", "common", 1,
			[_intent_block(2, 8)],
			_up([_intent_block(4, 11)]), r26),
		"mothAwl": _card("Awl Thrust", "attack", "common", 1,
			[_hit(5), _pattern(a_s, [_turncoat()])],
			_up([_hit(7), _pattern(a_s, [_turncoat()])]), r26),
		"mothDarningLunge": _card("Darning Lunge", "attack", "common", 1,
			[_hit(5), _pattern(ss, [_intent_hit(10)])],
			_up([_hit(6), _pattern(ss, [_intent_hit(14)])]), silk),
		"mothGossamerGuard": _card("Gossamer Guard", "skill", "common", 1,
			[_effect("block", 5), _pattern(aa, [_intent_block(0, 15)])],
			_up([_effect("block", 7), _pattern(aa, [_intent_block(0, 20)])]), silk),
		"mothLongStitch": _card("Long Stitch", "attack", "common", 1,
			[_scale("attack_patterns", 5, 10)],
			_up([_scale("attack_patterns", 7, 13)]), long),
		"mothLooseThread": _card("Loose Thread", "attack", "common", 0,
			[_hit(4), _rewind(1)],
			_up([_hit(6), _rewind(2)]), long),
		"mothGatheredSilk": _card("Gathered Silk", "skill", "uncommon", 1,
			[_effect("block", 6), _bend("keep_hand", 1, "Your hand stays this turn")],
			_up([_effect("block", 9), _bend("keep_hand", 1, "Your hand stays this turn")]), long),
		"mothNest": _card("Silk Nest", "skill", "uncommon", 1,
			[_effect("block", 4), _bend("play_block", 2, "Cards this turn: +2 Block")],
			_up([_effect("block", 6), _bend("play_block", 3, "Cards this turn: +3 Block")])),
		"mothRavel": _card("Ravel", "skill", "uncommon", 1,
			[_pupate(1), _pattern(sa, [_hatch()])],
			_up([_effect("draw", 1), _pupate(1), _pattern(sa, [_hatch()])]), {"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION}),
		"mothFanlash": _card("Fan Lash", "attack", "uncommon", 1,
			[_effect("area", 4), _pattern(ss, [_cast(2)])],
			_up([_effect("area", 6), _pattern(ss, [_cast(2)])]), r26),
		"mothSilkenRhythm": _card("Silken Rhythm", "power", "uncommon", 1,
			[_effect("thread_carry", 1), _effect("draw", 1)],
			_up([_effect("thread_carry", 1), _effect("draw", 1)], {"cost": 0}), silk),
		"mothWeaversCount": _card("Weaver's Count", "power", "uncommon", 1,
			[_on("on_pattern", [_effect("draw", 1)])], _up([_on("on_pattern", [_effect("draw", 1)])], {"cost": 0}), long),
		"mothHammerKnot": _card("Hammer Knot", "attack", "rare", 2,
			[_hit(14), _pattern(a_s, [_bend("skip_move", 1, "It skips a move")])],
			_up([_hit(19), _pattern(a_s, [_bend("skip_move", 1, "It skips a move")])])),
		"mothTension": _card("Draw Taut", "power", "rare", 1,
			[_on("on_pattern", [_effect("energy", 1)])], _up([_on("on_pattern", [_effect("energy", 1)])], {"cost": 0})),
		"mothUnspool": _card("Unspool", "skill", "rare", 2,
			[_bend("replay_turn", 1, "Last turn's cards return to hand, free")],
			_up([_bend("replay_turn", 1, "Last turn's cards return to hand, free")], {"cost": 1}), _with(long, {"exhaust": true})),
		# Plague: Poison, Spread and Dust Motes.
		"mothDarkVeil": _card("Sable Veil", "skill", "common", 1,
			[_effect("block", 6), _status("enemy", "weak", 1), _bend("sap", 1, "All foes lose 1 Strength")],
			_up([_effect("block", 9), _status("enemy", "weak", 1), _bend("sap", 1, "All foes lose 1 Strength")])),
		"mothDustfall": _card("Dustfall", "skill", "common", 1,
			[_invert(), _status("enemy", "poison", 4)],
			_up([_invert(), _status("enemy", "poison", 6)]), r26),
		"mothBriarPiercer": _card("Briar Piercer", "attack", "common", 1,
			[_hit(4), _cast(1)],
			_up([_hit(7), _cast(1)]), r26),
		"mothDuskCut": _card("Dusk Cut", "attack", "common", 1,
			[_hit(7), _bend("steal_strength", 1, "Steal 1 Strength")],
			_up([_hit(10), _bend("steal_strength", 1, "Steal 1 Strength")]), dusk),
		"mothMuffledStep": _card("Muffled Step", "skill", "common", 1,
			[_effect("block", 5), _dimmed([_intent_block(0, 10)])],
			_up([_effect("block", 7), _dimmed([_intent_block(0, 14)])]), dusk),
		"mothPowderedNeedle": _card("Powdered Needle", "attack", "common", 1,
			[_hit(5), _twin(1)],
			_up([_hit(8), _twin(1)]), dust),
		"mothDustShawl": _card("Dust Shawl", "skill", "common", 1,
			[_mirror(1), _motes(1)],
			_up([_mirror(1), _motes(2)]), dust),
		"mothRisingCloud": _card("Rising Cloud", "attack", "common", 1,
			[_per_mote("attack_motes", 7, 2, 10)],
			_up([_per_mote("attack_motes", 9, 3, 15)]), dust),
		"mothBlightBarb": _card("Blight Barb", "attack", "common", 1,
			[_invert(), _hit(4), _status("enemy", "poison", 2)],
			_up([_invert(), _hit(6), _status("enemy", "poison", 3)]), rot),
		"mothSporeQuilt": _card("Spore Quilt", "skill", "common", 1,
			[_rot_guard(4, 8)],
			_up([_rot_guard(6, 12)]), rot),
		"mothPuffball": _card("Puffball", "skill", "common", 0,
			[_area_status("poison", 2), _loan(1)],
			_up([_area_status("poison", 3), _loan(1)]), {"introduced_in": Characters.ROTSILK_REWARDS_VERSION}),
		"mothPollen": _card("Pollen Needle", "attack", "uncommon", 1,
			[_hit(6), _follow("skill", [_bend("spread_poison", 1, "Copy its Poison to all")])],
			_up([_hit(9), _follow("skill", [_bend("spread_poison", 2, "2 Poison, copy it to all")])])),
		"mothSporefall": _card("Sporefall", "skill", "uncommon", 1,
			[_area_status("poison", 2), _twin(1)],
			_up([_area_status("poison", 3), _twin(1)]), r26),
		"mothSporeRelay": _card("Spore Relay", "skill", "uncommon", 1,
			[_status("enemy", "poison", 3), _bend("transfer_debuffs", 1, "Move your debuffs to it")],
			_up([_status("enemy", "poison", 5), _bend("transfer_debuffs", 2, "Move your debuffs to it")]), silk),
		"mothHatching": _card("Hatching", "attack", "uncommon", 1,
			[_hit(6), _hatch()],
			_up([_hit(9), _hatch()]), long),
		"mothThickDust": _card("Thick Dust", "skill", "uncommon", 1,
			[_effect("block", 6), _mirror(1)],
			_up([_effect("block", 9), _mirror(1)]), dust),
		"mothWingbeat": _card("Wingbeat", "skill", "uncommon", 0,
			[_motes(2), _twin(1)],
			_up([_motes(3), _twin(1)]), {"introduced_in": Characters.DUSTWING_REWARDS_VERSION}),
		"mothSmotheringDust": _card("Smothering Dust", "skill", "uncommon", 1,
			[_area_status("poison", 2), _bend("sap", 2, "Foes lose 2 Strength")],
			_up([_area_status("poison", 3), _bend("sap", 3, "Foes lose 3 Strength")]), dusk),
		"mothRotLure": _card("Rot Lure", "skill", "uncommon", 1,
			[_status("enemy", "poison", 4), _fester(10, [_bend("skip_move", 1, "It skips a move")])],
			_up([_status("enemy", "poison", 6), _fester(10, [_bend("skip_move", 1, "It skips a move")])]), rot),
		"mothMildewShroud": _card("Mildew Shroud", "skill", "uncommon", 1,
			[_status("enemy", "poison", 3), _mirror(1)],
			_up([_status("enemy", "poison", 5), _mirror(1)]), rot),
		"mothCreepingRot": _card("Creeping Rot", "attack", "uncommon", 1,
			[_effect("area", 4), _area_status("poison", 2)],
			_up([_effect("area", 6), _area_status("poison", 3)]), rot),
		"mothHungryBrood": _card("Undying Rot", "power", "rare", 2,
			[_effect("rot_lock", 1)],
			_up([_effect("rot_lock", 1)], {"cost": 1}), long),
		"mothEclipseWings": _card("Eclipse Wings", "skill", "rare", 2,
			[_effect("block", 12), _mirror(2)],
			_up([_effect("block", 16), _mirror(2)]), {"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION}),
		"mothDrainLamp": _card("Drain the Lamp", "attack", "rare", 2,
			[_effect("attack_drain", 13), _bend("steal_strength", 1, "Steal 1 Strength")],
			_up([_effect("attack_drain", 17), _bend("steal_strength", 2, "Steal 2 Strength")]), dusk),
		"mothGreatFlight": _card("Great Flight", "attack", "rare", 2,
			[_per_mote("area_motes", 10, 2, 14)],
			_up([_per_mote("area_motes", 13, 3, 18)]), dust),
		"mothGlitteringDust": _card("Glittering Dust", "power", "rare", 1,
			[_effect("mote_blast", 4)], _up([_effect("mote_blast", 6)]), dust),
		"mothBloomburst": _card("Rot Bloom", "attack", "rare", 2,
			[_invert(), _scale("attack_rot", 5, 1)],
			_up([_invert(), _scale("attack_rot", 9, 1)]), rot),
		"mothDeepRot": _card("Deep Rot", "skill", "rare", 1,
			[_bend("spread_poison", 5, "5 Poison, then copy it onto all foes")],
			_up([_bend("spread_poison", 8, "8 Poison, then copy it onto all foes")]), {"introduced_in": Characters.ROTSILK_REWARDS_VERSION}),
		# Molting: Pupate a card now, and it returns upgraded and free.
		"mothSnapThread": _card("Snap Thread", "attack", "common", 0,
			[_hit(3), _pupate(1)],
			_up([_hit(5), _pupate(1)])),
		"mothSoftLanding": _card("Soft Landing", "skill", "common", 1,
			[_effect("block", 5), _pupate(1), _loan(1)],
			_up([_effect("block", 7), _pupate(1), _loan(1)]), {"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION}),
		"mothFlicker": _card("Flicker", "skill", "common", 0,
			[_pupate(1), _cast(1)],
			_up([_pupate(1), _cast(1), _effect("draw", 1)]), _with({"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION}, {"exhaust": true})),
		"mothPupalShell": _card("Pupal Shell", "skill", "common", 1,
			[_effect("block", 5), _hatch()],
			_up([_effect("block", 8), _hatch()]), ecl),
		"mothGauzeJab": _card("Gauze Jab", "attack", "common", 1,
			[_scale("attack_emerged", 6, 3)],
			_up([_scale("attack_emerged", 8, 4)]), ecl),
		"mothFoilWings": _card("Foil Wings", "skill", "uncommon", 2,
			[_effect("block", 9), _mirror(1), _pupate(1)],
			_up([_effect("block", 12), _mirror(1), _pupate(1)]), r26),
		"mothBalm": _card("Moth Balm", "skill", "uncommon", 1,
			[_effect("block", 5), _bend("heal_lost", 4, "Heal last round's damage (max 4)")],
			_up([_effect("block", 8), _bend("heal_lost", 6, "Heal last round's damage (max 6)")])),
		"mothMolting": _card("Shed Skin", "skill", "uncommon", 1,
			[_metamorph(1, "uncommon"), _pupate()],
			_up([_metamorph(1, "uncommon"), _pupate()], {"cost": 0}), ecl),
		"mothLastCocoon": _card("Last Cocoon", "skill", "rare", 2,
			[_effect("block", 10), _bend("keep_hand", 1, "Your hand stays this turn"), _pupate(1)],
			_up([_effect("block", 14), _bend("keep_hand", 1, "Your hand stays this turn"), _pupate(1)]), {"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION}),
		"mothWideLoom": _card("Endless Molt", "power", "rare", 1,
			[_on("on_emerge", [_effect("draw", 2), _effect("energy", 1)])],
			_up([_on("on_emerge", [_effect("draw", 2), _effect("energy", 1)])], {"cost": 0}), r26),
		"mothImago": _card("Imago", "attack", "rare", 2,
			[_hatch(), _scale("attack_emerged", 7, 4)],
			_up([_hatch(), _scale("attack_emerged", 9, 5)]), ecl),
		"mothFinalMolt": _card("Final Molt", "skill", "rare", 1,
			[_metamorph(2, "rare")],
			_up([_metamorph(3, "rare")]), _with({"introduced_in": Characters.ECLOSION_REWARDS_VERSION}, {"exhaust": true})),
		# Bridges between the three.
		"mothNightDust": _card("Night Dust", "skill", "common", 1,
			[_area_status("poison", 2), _pattern(aa, [_area_status("poison", 4)])],
			_up([_area_status("poison", 3), _pattern(aa, [_area_status("poison", 5)])])),
		"mothAshVeil": _card("Ash Veil", "skill", "common", 1,
			[_effect("block", 6), _pattern(aa, [_spread(14)])],
			_up([_effect("block", 9), _pattern(aa, [_spread(14)])]), ecl),
		"mothLampSnuffer": _card("Lamp Snuffer", "attack", "common", 1,
			[_hit(6), _follow("skill", [_pupate(1), _effect("draw", 1)])],
			_up([_hit(8), _follow("skill", [_pupate(1), _effect("draw", 1)])]), dusk),
		"mothWidowcut": _card("Widowcut", "attack", "uncommon", 1,
			[_hit(6), _pattern(sa, [_spread(14)])],
			_up([_hit(9), _pattern(sa, [_spread(14)])]), silk),
		"mothSwarm": _card("Shake the Wings", "skill", "uncommon", 1,
			[_motes(2), _cast(1)],
			_up([_motes(3), _cast(1)]), long),
		"mothSealedHem": _card("Threadbare", "skill", "uncommon", 1,
			[_effect("block", 6), _loan(2)],
			_up([_effect("block", 9), _loan(2)]), r26),
		"mothDrift": _card("Drift of Wings", "skill", "uncommon", 1,
			[_pupate(), _follow("attack", [_area_status("poison", 3)])],
			_up([_pupate(), _follow("attack", [_area_status("poison", 4)])])),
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
