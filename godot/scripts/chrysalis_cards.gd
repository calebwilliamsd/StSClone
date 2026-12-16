extends RefCounted

# The Mothbinder's Chrysalis cards (content version 137 onward).
#
# The Chrysalis sits beside the Mothbinder from the first turn and holds up to 3 wrapped cards.
# Once per turn you may pay 1 Energy to wrap a card from your hand, and each Silk lets you wrap
# one more for free. A wrapped card ages 1 at the start of each of your turns, and you may hatch
# it whenever you like during your turn. After 1 turn it hatches Quick (costs 1 less), after 2
# Heavy (50% more damage and Block) and after 3 Ghost (plays twice, then exhausts). A Ghost
# hatches by itself. Hatched forms last the fight.
#
# The pool has three overlapping themes. Swarm hatches often and is paid per hatch, Deep Sleep
# lets cards wait for Heavy and Ghost forms and guards while it waits, and Dream Thief Nets an
# enemy's attack so it never lands and hatches as a card that deals that damage back.
# Most cards cost 0 or 1.

const Characters = preload("res://scripts/characters.gd")

const VERSION := Characters.MOTH_CHRYSALIS_VERSION
const DREAM := "stolenDream"

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _op(op: String, amount: int, text: String, extra := {}) -> Dictionary:
	var effect := {"kind": "chrysalis", "op": op, "amount": amount, "text": text}
	effect.merge(extra)
	return effect

static func _silk(amount: int) -> Dictionary:
	return _op("silk", amount, "Gain %d Silk" % amount)

static func _wrap_self() -> Dictionary:
	return _op("wrap_self", 1, "Wrap this card")

static func _age(amount: int) -> Dictionary:
	return _op("age", amount, "Every wrapped card ages %d" % amount)

static func _net(cap: int) -> Dictionary:
	return _op("net", cap, "Net its attack of %d or less" % cap)

static func _mod(mod: String, amount: int, text: String) -> Dictionary:
	return _op("mod", amount, text, {"mod": mod})

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade,
		"introduced_in": VERSION, "character": Characters.MOTHBINDER, "chrysalis": true}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func starting_deck() -> Array:
	return [
		"wingJab", "wingJab", "wingJab", "flutter",
		"silkGuard", "silkGuard", "silkGuard", "hibernate",
		"spin", "nightmareNet"
	]

static func cards() -> Dictionary:
	var hatched_draw := _op("if_hatched", 1, "If you hatched a card this turn, draw 2", {"effects": [_effect("draw", 2)]})
	return {
		# Basics.
		"wingJab": _card("Wing Jab", "attack", "basic", 1, [_effect("attack", 6)], _up([_effect("attack", 9)])),
		"silkGuard": _card("Silk Guard", "skill", "basic", 1, [_effect("block", 5)], _up([_effect("block", 8)])),

		# Swarm commons: cheap cards that wrap themselves and pay when you hatch.
		"spin": _card("Spin", "skill", "common", 0, [_silk(1), _effect("draw", 1)], _up([_silk(1), _effect("draw", 2)])),
		"flutter": _card("Flutter", "attack", "common", 0, [_effect("attack", 5), _wrap_self()],
			_up([_effect("attack", 7), _wrap_self()])),
		"wingclap": _card("Wingclap", "attack", "common", 1, [_effect("attack", 8), hatched_draw],
			_up([_effect("attack", 11), hatched_draw])),
		"wingScales": _card("Wing Scales", "attack", "common", 1,
			[_effect("area", 4), _op("if_hatched", 1, "If you hatched a card this turn, 5 more to all", {"effects": [_effect("area", 5)]})],
			_up([_effect("area", 6), _op("if_hatched", 1, "If you hatched a card this turn, 5 more to all", {"effects": [_effect("area", 5)]})])),

		# Deep Sleep commons: Block that grows while cards wait, and cards that age the Chrysalis.
		"cocoonShell": _card("Cocoon Shell", "skill", "common", 1,
			[_op("block_wrapped", 5, "Gain 5 Block\n+3 per wrapped card", {"bonus": 3})],
			_up([_op("block_wrapped", 7, "Gain 7 Block\n+5 per wrapped card", {"bonus": 5})])),
		"lullaby": _card("Lullaby", "skill", "common", 1, [_effect("block", 6), _age(1)], _up([_effect("block", 9), _age(1)])),
		"hibernate": _card("Hibernate", "skill", "common", 1, [_effect("block", 8), _wrap_self()],
			_up([_effect("block", 11), _wrap_self()])),
		"silkThread": _card("Silk Thread", "skill", "common", 1,
			[_effect("block", 5), _silk(1), _op("head_start", 1, "The next card you wrap starts 1 turn old")],
			_up([_effect("block", 8), _silk(1), _op("head_start", 1, "The next card you wrap starts 1 turn old")])),

		# Dream Thief commons: read the enemy's intent and steal its attack.
		"nightmareNet": _card("Nightmare Net", "skill", "common", 1, [_effect("block", 3), _net(11)],
			_up([_effect("block", 4), _net(15)])),
		"badDream": _card("Bad Dream", "attack", "common", 1,
			[_effect("attack", 7), _op("if_intent", 1, "If it intends to attack, apply 1 Weak",
				{"effects": [{"kind": "status", "status": "weak", "target": "enemy", "amount": 1}]})],
			_up([_effect("attack", 10), _op("if_intent", 1, "If it intends to attack, apply 1 Weak",
				{"effects": [{"kind": "status", "status": "weak", "target": "enemy", "amount": 1}]})])),
		"slumberDart": _card("Slumber Dart", "attack", "common", 1,
			[_effect("attack", 6), _op("if_intent", 1, "If it intends to attack, gain 5 Block", {"effects": [_effect("block", 5)]})],
			_up([_effect("attack", 8), _op("if_intent", 1, "If it intends to attack, gain 7 Block", {"effects": [_effect("block", 7)]})])),

		# Uncommons: the synergy layer.
		"mothCloud": _card("Moth Cloud", "attack", "uncommon", 1,
			[_op("attack_hatched", 6, "Deal 6 damage\n+4 per card hatched this fight", {"bonus": 4})],
			_up([_op("attack_hatched", 8, "Deal 8 damage\n+5 per card hatched this fight", {"bonus": 5})])),
		"restlessWings": _card("Restless Wings", "power", "uncommon", 0,
			[_mod("restless", 2, "The first card you hatch each turn draws 2")],
			_up([_mod("restless", 3, "The first card you hatch each turn draws 3")])),
		"earlyMolt": _card("Early Molt", "skill", "uncommon", 0, [_op("hatch_oldest", 1, "Your oldest wrapped card hatches now, at least Quick")],
			_up([_op("hatch_oldest", 1, "Your oldest wrapped card hatches now, at least Quick"), _effect("draw", 1)])),
		"paleSwarm": _card("Pale Swarm", "power", "uncommon", 1, [_mod("swarm", 5, "Whenever you hatch a card, deal 5 damage to all enemies")],
			_up([_mod("swarm", 7, "Whenever you hatch a card, deal 7 damage to all enemies")])),
		"deepSleep": _card("Deep Sleep", "power", "uncommon", 1, [_mod("deep_sleep", 3, "Turn start: gain 3 Block per wrapped card")],
			_up([_mod("deep_sleep", 4, "Turn start: gain 4 Block per wrapped card")])),
		"ghostSilk": _card("Ghost Silk", "skill", "uncommon", 1, [_effect("block", 6), _mod("ghost_keep", 1, "Your next Ghost doesn't exhaust")],
			_up([_effect("block", 9), _mod("ghost_keep", 1, "Your next Ghost doesn't exhaust")])),
		"weightOfSleep": _card("Weight of Sleep", "attack", "uncommon", 1,
			[_op("attack_wrapped", 6, "Deal 6 damage\n+5 per wrapped card", {"bonus": 5})],
			_up([_op("attack_wrapped", 8, "Deal 8 damage\n+6 per wrapped card", {"bonus": 6})])),
		"torpor": _card("Torpor", "skill", "uncommon", 1, [_effect("block", 4), _silk(1), _age(1)], _up([_effect("block", 7), _silk(1), _age(1)])),
		"nightTerror": _card("Night Terror", "attack", "uncommon", 1,
			[_effect("attack", 8), _op("if_stolen", 1, "If you hatched a stolen dream this turn, deal 8 more", {"effects": [_effect("attack", 8)]})],
			_up([_effect("attack", 11), _op("if_stolen", 1, "If you hatched a stolen dream this turn, deal 11 more", {"effects": [_effect("attack", 11)]})])),
		"dreamFeast": _card("Dream Feast", "power", "uncommon", 1, [_mod("feast", 1, "Stolen dreams hatch as Ghosts")],
			_up([_mod("feast", 1, "Stolen dreams hatch as Ghosts")], {"cost": 0})),
		"dreamcatcher": _card("Dreamcatcher", "skill", "uncommon", 1, [_net(18)], _up([_net(24)]), {"exhaust": true}),
		"broodSwell": _card("Brood Swell", "skill", "uncommon", 0, [_silk(2), _effect("draw", 1)], _up([_silk(3), _effect("draw", 1)]), {"exhaust": true}),
		"moonmoth": _card("Moonmoth", "attack", "uncommon", 1, [_effect("attack", 9), _wrap_self()],
			_up([_effect("attack", 12), _wrap_self()])),

		# Rares: unusual, and one copy is plenty.
		"longNight": _card("Long Night", "power", "rare", 2, [_mod("long_night", 1, "Ghosts play three times instead of twice")],
			_up([_mod("long_night", 1, "Ghosts play three times instead of twice")], {"cost": 1})),
		"puppeteer": _card("Puppeteer", "power", "rare", 2, [_mod("puppeteer", 7, "Turn start: Net the smallest enemy attack of 7 or less")],
			_up([_mod("puppeteer", 7, "Turn start: Net the smallest enemy attack of 7 or less")], {"cost": 1})),
		"metamorphosis": _card("Metamorphosis", "skill", "rare", 1, [_op("hatch_all", 1, "Every wrapped card hatches now as a Ghost")],
			_up([_op("hatch_all", 1, "Every wrapped card hatches now as a Ghost")], {"cost": 0}), {"exhaust": true}),
		"silkmother": _card("Silkmother", "power", "rare", 1, [_mod("silkmother", 1, "Turn start: gain 1 Silk")],
			_up([_mod("silkmother", 1, "Turn start: gain 1 Silk"), _silk(1)])),
		"atlasWing": _card("Atlas Wing", "attack", "rare", 2, [_effect("attack", 18), _wrap_self()],
			_up([_effect("attack", 24), _wrap_self()])),
		"dreamEater": _card("Dream Eater", "power", "rare", 1, [_mod("eater", 1, "Stolen dreams deal double damage")],
			_up([_mod("eater", 1, "Stolen dreams deal double damage")], {"cost": 0})),

		# Made by a Net during a fight. Its damage is the attack it stole.
		DREAM: {"name": "Stolen Dream", "type": "attack", "rarity": "common", "cost": 1, "combat_only": true, "exhaust": true,
			"introduced_in": VERSION, "character": Characters.MOTHBINDER, "chrysalis": true,
			"effects": [_op("dream", 1, "Deal the stolen damage")], "upgrade": _up([_op("dream", 1, "Deal the stolen damage")])},
	}
