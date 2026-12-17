extends RefCounted

# Cards added with the long climb (version 142): cards that spend all your Energy, one that takes another turn,
# and curses that each hurt in their own way.
#
# An X card has "x": true. Its cost is whatever Energy is left when it is played, and its "x" effect runs the
# inner effects once for each Energy spent, plus the effect's amount. A curse's "cling" effect acts while the
# card sits in hand: "hp" and "weak" at the end of your turn, "thorn" whenever you play an Attack.
const Characters = preload("res://scripts/characters.gd")
const BellTower = preload("res://scripts/bell_tower_cards.gd")
const Crucible = preload("res://scripts/crucible_cards.gd")
const Chrysalis = preload("res://scripts/chrysalis_cards.gd")

const VERSION := Characters.LONG_CLIMB_VERSION
const COLD_EMBER := "coldEmber"
const CREEPING_DOUBT := "creepingDoubt"
const OWED_TOLL := "owedToll"
const THUMB_SPLINTER := "thumbSplinter"
const CURSES := [COLD_EMBER, CREEPING_DOUBT, OWED_TOLL, THUMB_SPLINTER]

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _x(effects: Array, extra := 0) -> Dictionary:
	return {"kind": "x", "amount": extra, "effects": effects}

static func _card(name: String, type: String, rarity: String, effects: Array, upgrade: Array, extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": 0, "x": true, "effects": effects,
		"upgrade": {"effects": upgrade}, "introduced_in": VERSION}
	card.merge(extra, true)
	return card

static func _curse(name: String, effects: Array, extra := {"unplayable": true}) -> Dictionary:
	var card := {"name": name, "type": "curse", "cost": 0, "character": Characters.NEUTRAL, "introduced_in": VERSION,
		"effects": effects}
	card.merge(extra, true)
	return card

static func _cling(harm: String, amount: int) -> Dictionary:
	return {"kind": "cling", "amount": amount, "harm": harm}

static func cards() -> Dictionary:
	var neutral := {"character": Characters.NEUTRAL}
	return {
		"neutralEmptyThePurse": _card("All In", "attack", "uncommon", [_x([_effect("attack", 8)])],
			[_x([_effect("attack", 11)])], neutral),
		"neutralOpenSluices": _card("Open the Sluices", "attack", "uncommon", [_x([_effect("area", 6)])],
			[_x([_effect("area", 8)])], neutral),
		"neutralEveryPlank": _card("Every Last Plank", "skill", "uncommon", [_x([_effect("block", 7)])],
			[_x([_effect("block", 10)])], neutral),
		"neutralLongDusk": _card("The Long Dusk", "skill", "rare", [_effect("extra_turn", 1)], [_effect("extra_turn", 1)],
			{"character": Characters.NEUTRAL, "cost": 3, "x": false, "exhaust": true,
				"upgrade": {"cost": 2, "effects": [_effect("extra_turn", 1)]}}),
		"ringAllNight": _card("Ring All Night", "skill", "rare",
			[_x([BellTower._peal(["brass"]), BellTower._peal(["silver"])])],
			[_x([BellTower._peal(["brass"]), BellTower._peal(["silver"])], 1)], {"bell": true}),
		"openEveryDamper": _card("Open Every Damper", "attack", "rare",
			[_x([_effect("attack", 7), Crucible._heat(2)])], [_x([_effect("attack", 10), Crucible._heat(2)])],
			{"character": Characters.GLASSWRIGHT, "crucible": true}),
		"spinUntilDawn": _card("Spin Until Dawn", "skill", "rare",
			[_x([_effect("block", 6), Chrysalis._silk(1)])], [_x([_effect("block", 6), Chrysalis._silk(1)], 1)],
			{"character": Characters.MOTHBINDER, "chrysalis": true}),
		"countTheStars": _card("Count the Stars", "skill", "rare", [_x([_effect("block", 5), _effect("draw", 1)])],
			[_x([_effect("block", 5), _effect("draw", 1)], 1)], {"character": Characters.STARREADER, "orrery": true}),
		COLD_EMBER: _curse("Cold Ember", [_cling("hp", 2)]),
		CREEPING_DOUBT: _curse("Creeping Doubt", [_cling("weak", 1)]),
		THUMB_SPLINTER: _curse("Splinter in the Thumb", [_cling("thorn", 1)]),
		OWED_TOLL: _curse("Owed Toll", [_effect("draw", 1)], {"cost": 1, "exhaust": true}),
	}
