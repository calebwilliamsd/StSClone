extends RefCounted

# The Glasswright's Crucible cards (content version 135 onward).
#
# The Crucible sits beside the Glasswright from the first turn. Once per fight you may pay 1 Energy to
# Fuse two Attacks or Skills in your hand into one card that costs their sum and does both. The fused
# card lasts the fight, and the Fuse tints the furnace: two Attacks make it red (Attacks deal 2 more),
# two Skills make it blue (Block effects give 2 more) and a mixed pair makes it gold (draw 1 more each
# turn). Cards that say so add Heat. At 10 Heat the Crucible vents: 8 damage to every enemy and 3 to you.
#
# The pool has three overlapping themes. Masterpiece builds big fused cards, Stained Glass plays to the
# furnace's tint, and Meltdown stokes Heat to vent or to spend. Most cards cost 0 or 1.

const Characters = preload("res://scripts/characters.gd")

const VERSION := Characters.GLASS_CRUCIBLE_VERSION

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _cru(op: String, amount: int, text: String, extra := {}) -> Dictionary:
	var effect := {"kind": "crucible", "op": op, "amount": amount, "text": text}
	effect.merge(extra)
	return effect

static func _heat(amount: int) -> Dictionary:
	return _cru("heat", amount, "+%d Heat" % amount)

# Damage or Block that grows when the card is part of a fused card.
static func _fused_hit(amount: int, fused: int) -> Dictionary:
	return _cru("attack", amount, "Deal %d damage\nFused: %d instead" % [amount, fused],
		{"fused": fused, "fused_text": "Deal %d damage" % fused})

static func _fused_guard(amount: int, fused: int) -> Dictionary:
	return _cru("block", amount, "Gain %d Block\nFused: %d instead" % [amount, fused],
		{"fused": fused, "fused_text": "Gain %d Block" % fused})

# Damage or Block with a bonus while the furnace holds a tint.
static func _tint_hit(amount: int, tint: String, bonus: int) -> Dictionary:
	return _cru("attack", amount, "Deal %d damage\n+%d if the furnace is %s" % [amount, bonus, tint], {"tint": tint, "bonus": bonus})

static func _tint_guard(amount: int, tint: String, bonus: int) -> Dictionary:
	return _cru("block", amount, "Gain %d Block\n+%d if the furnace is %s" % [amount, bonus, tint], {"tint": tint, "bonus": bonus})

static func _mod(mod: String, amount: int, text: String) -> Dictionary:
	return _cru("mod", amount, text, {"mod": mod})

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade,
		"introduced_in": VERSION, "crucible": true, "character": Characters.GLASSWRIGHT}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func starting_deck() -> Array:
	return [
		"blowpipe", "blowpipe", "blowpipe", "blowpipe",
		"glaze", "glaze", "glaze", "glaze",
		"gatherBatch", "emberGlass"
	]

static func cards() -> Dictionary:
	var second_fuse := _cru("fuse_more", 1, "Fuse once more this fight")
	var hot_join := _cru("if_heat", 5, "At 5+ Heat: Fuse once more this fight, and your next Fuse costs 0",
		{"effects": [_cru("fuse_more", 1, "Fuse once more this fight"), _cru("fuse_free", 1, "Your next Fuse costs 0")]})
	return {
		# Basics.
		"blowpipe": _card("Blowpipe", "attack", "basic", 1, [_effect("attack", 6), _heat(1)], _up([_effect("attack", 9), _heat(1)])),
		"glaze": _card("Glaze", "skill", "basic", 1, [_effect("block", 5), _heat(1)], _up([_effect("block", 8), _heat(1)])),

		# Masterpiece commons: fuel for the Fuse.
		"gatherBatch": _card("Gather Batch", "skill", "common", 1,
			[_effect("draw", 2), _cru("fuse_free", 1, "Your next Fuse costs 0")],
			_up([_effect("draw", 3), _cru("fuse_free", 1, "Your next Fuse costs 0")])),
		"roughCast": _card("Rough Cast", "attack", "common", 1, [_fused_hit(7, 11)], _up([_fused_hit(10, 15)])),
		"culletWall": _card("Cullet Wall", "skill", "common", 1, [_fused_guard(6, 10)], _up([_fused_guard(9, 14)])),
		"pontilTap": _card("Pontil Tap", "attack", "common", 0,
			[_effect("attack", 4), _cru("if_fused", 1, "Fused: draw 1", {"effects": [_effect("draw", 1)]})],
			_up([_effect("attack", 6), _cru("if_fused", 1, "Fused: draw 1", {"effects": [_effect("draw", 1)]})])),

		# Stained Glass commons: play to the furnace's tint.
		"redPane": _card("Red Pane", "attack", "common", 1, [_tint_hit(7, "red", 3)], _up([_tint_hit(9, "red", 4)])),
		"bluePane": _card("Blue Pane", "skill", "common", 1, [_tint_guard(6, "blue", 3)], _up([_tint_guard(8, "blue", 4)])),
		"giltPane": _card("Gilt Pane", "skill", "common", 0,
			[_effect("draw", 1), _cru("if_tint", 1, "Gold furnace: draw 1 more", {"tint": "gold", "effects": [_effect("draw", 1)]})],
			_up([_effect("block", 3), _effect("draw", 1),
				_cru("if_tint", 1, "Gold furnace: draw 1 more", {"tint": "gold", "effects": [_effect("draw", 1)]})])),

		# Meltdown commons: stoke the Crucible.
		"bellows": _card("Bellows", "skill", "common", 0, [_heat(2), _effect("draw", 1)], _up([_heat(3), _effect("draw", 1)])),
		"flux": _card("Flux", "skill", "common", 1, [_effect("block", 6), _heat(2)], _up([_effect("block", 9), _heat(2)])),
		"kilnSpark": _card("Kiln Spark", "attack", "common", 1, [_effect("area", 4), _heat(2)], _up([_effect("area", 6), _heat(2)])),
		# A bridge between red tints and Heat.
		"emberGlass": _card("Ember Glass", "attack", "common", 1, [_tint_hit(6, "red", 4), _heat(2)],
			_up([_tint_hit(8, "red", 4), _heat(2)])),

		# Uncommons: the synergy layer. Masterpiece.
		"glassHammer": _card("Glass Hammer", "attack", "uncommon", 2, [_fused_hit(9, 18)], _up([_fused_hit(12, 24)])),
		"secondFiring": _card("Second Firing", "skill", "uncommon", 1, [second_fuse, _effect("draw", 1)],
			_up([second_fuse, _effect("draw", 1)], {"cost": 0}), {"exhaust": true}),
		"makersMark": _card("Maker's Mark", "attack", "uncommon", 1,
			[_cru("attack_fuses", 5, "Deal 5 damage\n+4 per Fuse this fight", {"bonus": 4})],
			_up([_cru("attack_fuses", 7, "Deal 7 damage\n+5 per Fuse this fight", {"bonus": 5})])),
		"lehr": _card("Lehr", "power", "uncommon", 1, [_mod("lehr", 1, "Fused cards cost 1 less")],
			_up([_mod("lehr", 1, "Fused cards cost 1 less")], {"cost": 0})),

		# Stained Glass.
		"leadline": _card("Leadline", "skill", "uncommon", 0,
			[_cru("turn_tint", 1, "Turn the furnace's tint: red to blue to gold to red"), _effect("draw", 1)],
			_up([_cru("turn_tint", 1, "Turn the furnace's tint: red to blue to gold to red"), _effect("draw", 2)]),
			{"exhaust": true}),
		"prismCut": _card("Prism Cut", "attack", "uncommon", 1,
			[_cru("attack_tints", 6, "Deal 6 damage\n+3 per tint in the furnace", {"bonus": 3})],
			_up([_cru("attack_tints", 8, "Deal 8 damage\n+4 per tint in the furnace", {"bonus": 4})])),
		"deepStain": _card("Deep Stain", "power", "uncommon", 1, [_mod("deep", 1, "Tint bonuses are doubled")],
			_up([_mod("deep", 1, "Tint bonuses are doubled")], {"cost": 0})),

		# Meltdown.
		"heatSink": _card("Heat Sink", "skill", "uncommon", 1, [_cru("block_heat", 3, "Gain Block equal to your Heat +3\nLose all Heat")],
			_up([_cru("block_heat", 6, "Gain Block equal to your Heat +6\nLose all Heat")])),
		"thermalShock": _card("Thermal Shock", "attack", "uncommon", 1,
			[_cru("attack_heat", 0, "Deal 2 damage per Heat\nLose all Heat", {"bonus": 2})],
			_up([_cru("attack_heat", 4, "Deal 4 damage\n+2 per Heat\nLose all Heat", {"bonus": 2})])),
		"bankedCoals": _card("Banked Coals", "power", "uncommon", 1, [_mod("coals", 2, "Turn start: +2 Heat")],
			_up([_mod("coals", 3, "Turn start: +3 Heat")])),
		"lingeringGlow": _card("Lingering Glow", "power", "uncommon", 1,
			[_mod("glow", 1, "When the Crucible vents, gain 6 Block and draw 1")],
			_up([_mod("glow", 1, "When the Crucible vents, gain 6 Block and draw 1")], {"cost": 0})),
		"coolingBath": _card("Cooling Bath", "skill", "uncommon", 0,
			[_cru("cool", 3, "Spend 3 Heat: gain 1 Energy and draw 1", {"effects": [_effect("energy", 1), _effect("draw", 1)]})],
			_up([_cru("cool", 3, "Spend 3 Heat: gain 1 Energy and draw 2", {"effects": [_effect("energy", 1), _effect("draw", 2)]})])),
		# A bridge between Heat and the Fuse.
		"hotJoin": _card("Hot Join", "skill", "uncommon", 1, [_heat(2), hot_join], _up([_heat(2), hot_join], {"cost": 0}),
			{"exhaust": true}),

		# Rares: unusual, and one copy is plenty.
		"magnumOpus": _card("Magnum Opus", "power", "rare", 2,
			[second_fuse, _mod("magnum", 1, "The first fused card you play each turn returns to your hand")],
			_up([second_fuse, _mod("magnum", 1, "The first fused card you play each turn returns to your hand")], {"cost": 1})),
		"millefiori": _card("Millefiori", "skill", "rare", 1,
			[_cru("fuse_hand", 2, "Fuse every Attack and Skill in your hand into one card that costs 2 less")],
			_up([_cru("fuse_hand", 2, "Fuse every Attack and Skill in your hand into one card that costs 2 less")], {"cost": 0}),
			{"exhaust": true}),
		"roseWindow": _card("Rose Window", "power", "rare", 2, [_mod("rose", 1, "The furnace holds all three tints")],
			_up([_mod("rose", 1, "The furnace holds all three tints")], {"cost": 1})),
		"kaleidoscope": _card("Kaleidoscope", "attack", "rare", 1,
			[_cru("area_seen", 3, "Deal 3 damage to all enemies\n+4 per tint the furnace has held this fight", {"bonus": 4})],
			_up([_cru("area_seen", 5, "Deal 5 damage to all enemies\n+5 per tint the furnace has held this fight", {"bonus": 5})])),
		"annealedSkin": _card("Annealed Skin", "power", "rare", 2,
			[_mod("annealed", 1, "Venting no longer hurts you and deals double")],
			_up([_mod("annealed", 1, "Venting no longer hurts you and deals double")], {"cost": 1})),
		"furnaceHeart": _card("Furnace Heart", "power", "rare", 1, [_mod("heart", 5, "After the Crucible vents, it keeps 5 Heat")],
			_up([_mod("heart", 5, "After the Crucible vents, it keeps 5 Heat")], {"cost": 0})),
	}
