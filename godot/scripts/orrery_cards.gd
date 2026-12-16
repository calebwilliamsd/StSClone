extends RefCounted

# The Starreader's Orrery cards (content version 136 onward).
#
# The Orrery stands beside the Starreader from the first turn and shows the top three cards of the
# draw pile, top first. You may play the top one straight from the draw pile for its cost plus
# 1 Energy, and once per turn you may pay 1 Energy to put the three in any order. When all three
# share a cost you may Eclipse, once per fight: all three play at once for free.
# Each fight also shows three Constellations, short runs of card types. Play one in order within a
# single turn to finish it, and its boon lasts the rest of the fight.
#
# The pool has three overlapping themes. Eclipse keeps costs even and pays off matching, Navigator
# plays cards from the Orrery and steers its order, and Astrologer finishes Constellations.
# Most cards cost 0 or 1.

const Characters = preload("res://scripts/characters.gd")

const VERSION := Characters.STAR_ORRERY_VERSION

static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _orr(op: String, amount: int, text: String, extra := {}) -> Dictionary:
	var effect := {"kind": "orrery", "op": op, "amount": amount, "text": text}
	effect.merge(extra)
	return effect

# Deals, blocks or hits everything for the amount, plus the bonus while the condition holds.
static func _when(op: String, amount: int, bonus: int, when: String, text: String, extra := {}) -> Dictionary:
	var effect := _orr(op, amount, text, {"bonus": bonus, "when": when})
	effect.merge(extra)
	return effect

static func _if(when: String, effects: Array, text: String) -> Dictionary:
	return _orr("if", 1, text, {"when": when, "effects": effects})

static func _mod(mod: String, amount: int, text: String) -> Dictionary:
	return _orr("mod", amount, text, {"mod": mod})

static func _card(name: String, type: String, rarity: String, cost: int, effects: Array, upgrade: Dictionary,
		extra := {}) -> Dictionary:
	var card := {"name": name, "type": type, "rarity": rarity, "cost": cost, "effects": effects, "upgrade": upgrade,
		"introduced_in": VERSION, "orrery": true}
	card.merge(extra)
	return card

static func _up(effects: Array, extra := {}) -> Dictionary:
	var upgrade := {"effects": effects}
	upgrade.merge(extra)
	return upgrade

static func starting_deck() -> Array:
	return [
		"orrStarshot", "orrStarshot", "orrStarshot", "orrStarshot",
		"orrVeil", "orrVeil", "orrVeil", "orrVeil",
		"orrTwinComet", "orrMoonstep"
	]

static func cards() -> Dictionary:
	var wild := _orr("wild", 1, "Counts as any type for Constellations")
	var steady := _orr("steady", 1, "From the Orrery it costs no extra")
	var homeward := _orr("return_top", 1, "Goes back on top of your draw pile")
	return {
		# Basics.
		"orrStarshot": _card("Starshot", "attack", "basic", 1, [_effect("attack", 6)], _up([_effect("attack", 9)])),
		"orrVeil": _card("Veil", "skill", "basic", 1, [_effect("block", 5)], _up([_effect("block", 8)])),

		# Eclipse commons: even costs and matched Orreries.
		"orrTwinComet": _card("Twin Comet", "attack", "common", 1,
			[_when("attack", 8, 3, "shown_cost", "Deal 8 damage\n+3 if the Orrery shows a 1-cost card", {"cost": 1})],
			_up([_when("attack", 11, 4, "shown_cost", "Deal 11 damage\n+4 if the Orrery shows a 1-cost card", {"cost": 1})])),
		"orrLevelHorizon": _card("Level Horizon", "skill", "common", 1,
			[_when("block", 7, 4, "matched", "Gain 7 Block\n+4 if the Orrery's cards share a cost")],
			_up([_when("block", 10, 5, "matched", "Gain 10 Block\n+5 if the Orrery's cards share a cost")])),
		"orrCorona": _card("Corona", "attack", "common", 1,
			[_when("area", 6, 4, "eclipsed", "Deal 6 to all enemies\n+4 if you Eclipsed this fight")],
			_up([_when("area", 9, 5, "eclipsed", "Deal 9 to all enemies\n+5 if you Eclipsed this fight")])),

		# Navigator commons: cards that like being played from the Orrery, and ones that steer it.
		"orrMoonstep": _card("Moonstep", "skill", "common", 1,
			[_effect("block", 7), _orr("sink", 1, "Send the top Orrery card to the bottom of your draw pile")],
			_up([_effect("block", 10), _orr("sink", 1, "Send the top Orrery card to the bottom of your draw pile")])),
		"orrSextant": _card("Sextant", "skill", "common", 0,
			[_effect("draw", 1), _orr("free_reorder", 1, "Your next reorder this turn is free")],
			_up([_effect("draw", 2), _orr("free_reorder", 1, "Your next reorder this turn is free")])),
		"orrFallingStar": _card("Falling Star", "attack", "common", 2, [_effect("attack", 14), steady],
			_up([_effect("attack", 19), steady])),
		"orrCometTail": _card("Comet Tail", "attack", "common", 1,
			[_effect("attack", 7), _if("from_orrery", [_effect("energy", 1)], "From the Orrery: gain 1 Energy")],
			_up([_effect("attack", 10), _if("from_orrery", [_effect("energy", 1)], "From the Orrery: gain 1 Energy")])),
		"orrStarCompass": _card("Star Compass", "skill", "common", 1,
			[_effect("block", 7), _if("from_orrery", [_effect("draw", 1)], "From the Orrery: draw 1")],
			_up([_effect("block", 10), _if("from_orrery", [_effect("draw", 1)], "From the Orrery: draw 1")])),

		# Astrologer commons: Constellations.
		"orrStarMap": _card("Star Map", "skill", "common", 1, [_effect("block", 6), wild], _up([_effect("block", 9), wild])),
		"orrGuidedShot": _card("Guided Shot", "attack", "common", 1,
			[_when("attack", 8, 5, "starred", "Deal 8 damage\n+5 if you finished a Constellation")],
			_up([_when("attack", 11, 6, "starred", "Deal 11 damage\n+6 if you finished a Constellation")])),
		"orrNightWatch": _card("Night Watch", "skill", "common", 1,
			[_when("block", 7, 4, "starred", "Gain 7 Block\n+4 if you finished a Constellation")],
			_up([_when("block", 10, 5, "starred", "Gain 10 Block\n+5 if you finished a Constellation")])),

		# A plain frontloaded hit.
		"orrMeteorRain": _card("Meteor Rain", "attack", "common", 1, [{"kind": "attack", "amount": 5, "hits": 2}],
			_up([{"kind": "attack", "amount": 7, "hits": 2}])),

		# Uncommons: the synergy layer.
		"orrAlignment": _card("Alignment", "skill", "uncommon", 1,
			[_effect("block", 5), _orr("align", 1, "This turn the Orrery's cards count as sharing a cost")],
			_up([_effect("block", 5), _orr("align", 1, "This turn the Orrery's cards count as sharing a cost")], {"cost": 0})),
		"orrSyzygy": _card("Syzygy", "attack", "uncommon", 1,
			[_orr("attack_per", 6, "Deal 6 damage per Orrery card\nthat costs the same as the top one", {"per": "match"})],
			_up([_orr("attack_per", 8, "Deal 8 damage per Orrery card\nthat costs the same as the top one", {"per": "match"})])),
		"orrTotality": _card("Totality", "skill", "uncommon", 1, [_orr("eclipse_more", 1, "You may Eclipse once more this fight")],
			_up([_orr("eclipse_more", 1, "You may Eclipse once more this fight")], {"cost": 0}), {"exhaust": true}),
		"orrUmbra": _card("Umbra", "power", "uncommon", 1,
			[_mod("umbra", 6, "Turn start: gain 6 Block if the Orrery's cards share a cost")],
			_up([_mod("umbra", 9, "Turn start: gain 9 Block if the Orrery's cards share a cost")])),
		"orrChartedCourse": _card("Charted Course", "skill", "uncommon", 1,
			[_effect("draw", 1), _orr("free_reach", 1, "This turn, Orrery cards cost no extra")],
			_up([_effect("draw", 1), _orr("free_reach", 1, "This turn, Orrery cards cost no extra")], {"cost": 0})),
		"orrAstrolabe": _card("Astrolabe", "power", "uncommon", 1,
			[_mod("astrolabe", 1, "The first Orrery card you play each turn costs no extra")],
			_up([_mod("astrolabe", 2, "The first two Orrery cards you play each turn cost no extra")])),
		"orrMoonpull": _card("Moonpull", "skill", "uncommon", 0,
			[_effect("block", 2), _orr("take", 1, "Put the top Orrery card into your hand")],
			_up([_effect("block", 5), _orr("take", 1, "Put the top Orrery card into your hand")])),
		"orrNightCourier": _card("Night Courier", "skill", "uncommon", 1,
			[_effect("draw", 2), _if("from_orrery", [_effect("energy", 1)], "From the Orrery: gain 1 Energy")],
			_up([_effect("draw", 3), _if("from_orrery", [_effect("energy", 1)], "From the Orrery: gain 1 Energy")])),
		"orrRetrograde": _card("Retrograde", "attack", "uncommon", 1, [_effect("attack", 9), homeward],
			_up([_effect("attack", 12), homeward])),
		"orrAugury": _card("Augury", "attack", "uncommon", 1,
			[_orr("attack_per", 5, "Deal 5 damage\n+6 per Constellation finished", {"per": "stars", "bonus": 6})],
			_up([_orr("attack_per", 7, "Deal 7 damage\n+8 per Constellation finished", {"per": "stars", "bonus": 8})])),
		"orrHoroscope": _card("Horoscope", "skill", "uncommon", 0,
			[_orr("seek", 1, "Put a card for your nearest Constellation's next step on top of your draw pile")],
			_up([_orr("seek", 1, "Put a card for your nearest Constellation's next step on top of your draw pile"),
				_orr("take", 1, "Put the top Orrery card into your hand")])),
		"orrSkyAtlas": _card("Sky Atlas", "power", "uncommon", 0, [_mod("atlas", 2, "Whenever you finish a Constellation, draw 2")],
			_up([_mod("atlas", 3, "Whenever you finish a Constellation, draw 3")])),
		"orrConjunction": _card("Conjunction", "attack", "uncommon", 1, [_effect("area", 6), wild], _up([_effect("area", 9), wild])),

		# Rares: unusual, and one copy is plenty.
		"orrTotalEclipse": _card("Total Eclipse", "power", "rare", 2,
			[_mod("total", 1, "You may Eclipse once more each fight.\nEclipsed cards are upgraded for the fight")],
			_up([_mod("total", 1, "You may Eclipse once more each fight.\nEclipsed cards are upgraded for the fight")], {"cost": 1})),
		"orrBlackSun": _card("Black Sun", "power", "rare", 1, [_mod("black_sun", 12, "Whenever you Eclipse, deal 12 to all enemies")],
			_up([_mod("black_sun", 16, "Whenever you Eclipse, deal 16 to all enemies")])),
		"orrFarSight": _card("Far Sight", "power", "rare", 2, [_mod("far_sight", 1, "You may play any Orrery card, not just the top one")],
			_up([_mod("far_sight", 1, "You may play any Orrery card, not just the top one")], {"cost": 1})),
		"orrDoubleStar": _card("Double Star", "skill", "rare", 1,
			[_orr("take", 2, "Put the top two Orrery cards into your hand. They cost 0 this turn", {"free": true})],
			_up([_orr("take", 2, "Put the top two Orrery cards into your hand. They cost 0 this turn", {"free": true})], {"cost": 0}),
			{"exhaust": true}),
		"orrZodiac": _card("Zodiac", "power", "rare", 2, [_mod("zodiac", 1, "Your Constellation boons are doubled")],
			_up([_mod("zodiac", 1, "Your Constellation boons are doubled")], {"cost": 1})),
		"orrGrandDesign": _card("Grand Design", "skill", "rare", 1, [_orr("finish", 1, "Finish your nearest Constellation")],
			_up([_orr("finish", 1, "Finish your nearest Constellation")], {"cost": 0}), {"exhaust": true}),
	}
