extends RefCounted

# Version 123 retires the oldest shared relics (introduced through version 73) from new runs and adds
# relics that bend a rule of the fight instead of adding a plain number. Older runs keep their relics.
const Characters = preload("res://scripts/characters.gd")
const CLOCKWORK_VERSION := Characters.CLOCKWORK_RELICS_VERSION
# Shared relics introduced at or before this version leave new runs at CLOCKWORK_VERSION.
const RETIRED_THROUGH := 73

static func _relic(name: String, description: String, trigger: String, effects: Array, extra := {}) -> Dictionary:
	var relic := {"name": name, "description": description, "introduced_in": CLOCKWORK_VERSION,
		"trigger": trigger, "effects": effects}
	relic.merge(extra)
	return relic

# A rule relic changes how the fight works. Its effect lives in combat_rules, keyed by "rule".
static func _rule(name: String, description: String, rule: String) -> Dictionary:
	return {"name": name, "description": description, "introduced_in": CLOCKWORK_VERSION,
		"trigger": "rule", "rule": rule, "effects": []}

static func _next_turn(effects: Array, turns := 1) -> Dictionary:
	var effect := {"kind": "next_turn", "amount": 1, "effects": effects}
	if turns > 1:
		effect["turns"] = turns
	return effect

static func relics() -> Dictionary:
	return {
		"borrowedHour": _rule("Borrowed Hour",
			"Energy you leave unspent at the end of your turn comes back doubled two turns later, up to 6.",
			"borrowed_hour"),
		"twiceBrewedCork": _rule("Twice-Brewed Cork",
			"The first potion you drink each fight works twice.", "twice_brewed"),
		"invertedPrism": _rule("Inverted Prism",
			"Whenever your own cards or potions make you lose HP, gain twice that much Block.", "inverted_prism"),
		"shepherdsCrook": _rule("Shepherd's Crook",
			"When your damage kills an enemy, the damage left over hits the enemy with the least HP.", "shepherds_crook"),
		"resonanceFork": _rule("Resonance Fork",
			"The 5th card you play each turn resolves a second time.", "resonance_fork"),
		"grudgeMirror": _rule("Grudge Mirror",
			"When an enemy's attack makes you lose HP, deal that much damage back to it.", "grudge_mirror"),
		"overflowValve": _rule("Overflow Valve",
			"At the end of your turn, deal damage to every enemy equal to your Block above 10, up to 12.", "overflow_valve"),
		"glassLung": _rule("Glass Lung",
			"At the end of your turn, gain 2 Block for each card still in your hand.", "glass_lung"),
		"gildedPendulum": _relic("Gilded Pendulum",
			"On odd turns, draw 1 more card. On even turns, gain 5 Block.",
			"each_turn", [{"kind": "pendulum", "amount": 1, "block": 5}]),
		"stoppedClock": _relic("Stopped Clock",
			"On turn 4, every enemy sleeps through its next move.",
			"turn_four", [{"kind": "skip_all", "amount": 1}]),
		"mirrorShard": _relic("Mirror Shard",
			"At the start of each fight, copy the costliest card in your hand. The copy costs 0 and is exhausted.",
			"combat_start", [{"kind": "copy_costliest", "amount": 1}]),
		"quicksilverThimble": _relic("Quicksilver Thimble",
			"On turn 2, cards in your hand cost 1 less that turn.",
			"turn_two", [{"kind": "cost_cut", "amount": 1}]),
		"amberLocket": _relic("Amber Locket",
			"On turn 3, keep your whole hand at the end of the turn.",
			"turn_three", [{"kind": "keep_hand", "amount": 1}]),
		"tickMetronome": _relic("Tick Metronome",
			"Gain 1 Block each time you play a card.",
			"each_turn", [{"kind": "play_block", "amount": 1}]),
		"slowFuse": _relic("Slow Fuse",
			"At the start of each fight, light a fuse: deal 4 damage to every enemy at the start of each of your next 5 turns.",
			"combat_start", [_next_turn([{"kind": "blast", "amount": 4}], 5)]),
		"weathervane": _relic("Weathervane",
			"At the start of your turn, gain 3 Block for each enemy that intends to attack.",
			"each_turn", [{"kind": "guard_attackers", "amount": 3}]),
		"turncoatMask": _relic("Turncoat Mask",
			"The first time you are debuffed each fight, give the enemy with the most HP 1 Weak and 1 Vulnerable, then move all your debuffs onto it.",
			"first_debuffed", [{"kind": "transfer_debuffs", "amount": 1}]),
		"lullabyBox": _relic("Lullaby Box",
			"The first time you fall to half HP each fight, the enemy with the most HP sleeps through its next move.",
			"first_bloodied", [{"kind": "skip_move", "amount": 1}]),
		"kinshipKnot": _relic("Kinship Knot",
			"On turn 2, gain 1 Energy for each different card type in your hand.",
			"turn_two", [{"kind": "per_type_energy", "amount": 1}]),
		"leechClasp": _relic("Leech Clasp",
			"The first time an enemy gains Strength each fight, take 2 Strength from the enemy with the most HP.",
			"first_enemy_strength", [{"kind": "steal_strength", "amount": 2}]),
		"mendingHourglass": _relic("Mending Hourglass",
			"The first time you fall to half HP each fight, heal the HP you lost since the start of your last turn, at least 5 and up to 15.",
			"first_bloodied", [{"kind": "heal_lost", "amount": 15, "least": 5}]),
		"capturedSquall": _relic("Captured Squall",
			"After your first potion each fight, deal 10 damage to every enemy at the start of your next turn.",
			"first_potion", [_next_turn([{"kind": "blast", "amount": 10}])]),
		"encoreRibbon": _relic("Encore Ribbon",
			"Every 7th card you play resolves a second time.",
			"tally", [{"kind": "echo_last", "amount": 1}], {"counts": "card", "every": 7}),
		"plumbLine": _relic("Plumb Line",
			"At the start of your turn, deal 4 damage to the enemy with the most HP.",
			"each_turn", [{"kind": "heavy_hits", "amount": 4, "hits": 1}]),
		"promissoryNote": _relic("Promissory Note",
			"At the start of each fight, gain 2 Energy. Next turn, start with 1 less Energy.",
			"combat_start", [{"kind": "energy", "amount": 2}, _next_turn([{"kind": "drain", "amount": 1}])]),
		"dogEaredCalendar": _relic("Dog-Eared Calendar",
			"On turn 3, every card you played last turn returns to your hand. They cost 0 that turn.",
			"turn_three", [{"kind": "replay_turn", "amount": 1}]),
		"lyePouch": _relic("Lye Pouch",
			"At the start of each fight, exhaust every Status and Curse in your piles and gain 3 Block for each.",
			"combat_start", [{"kind": "lye_wash", "amount": 3}]),
		"flintKiss": _relic("Flint Kiss",
			"After you play your first Power each fight, gain 2 Energy at the start of your next turn.",
			"first_played_power", [_next_turn([{"kind": "energy", "amount": 2}])]),
		"risingSpur": _relic("Rising Spur",
			"The first time enemies hit only your Block in a round, gain 1 Strength plus 1 for each turn so far, up to 4.",
			"first_clean_round", [{"kind": "strength_per_turn", "amount": 4}]),
		"pressedFlower": _relic("Pressed Flower",
			"After you play your first Retain card each fight, keep your whole hand at the end of that turn.",
			"first_played_retain", [{"kind": "keep_hand", "amount": 1}]),
		"gleanersNeedle": _relic("Gleaner's Needle",
			"After your first kill each fight, heal 2 HP plus 1 for each card you have played this fight, up to 10.",
			"first_kill", [{"kind": "encore_heal", "amount": 10, "least": 2}]),
		"twoFacedCoin": _relic("Two-Faced Coin",
			"On turn 2, heal 8 if you are at half HP or less. Otherwise gain 8 Block.",
			"turn_two", [{"kind": "second_wind", "amount": 8, "block": 8}]),
		"pryBar": _relic("Pry Bar",
			"After you play your first Attack each fight, remove all Block from the enemy with the most HP, then deal 4 damage plus the Block removed to it.",
			"first_played_attack", [{"kind": "crack_block", "amount": 4}]),
		"pickpocketsGlove": _relic("Pickpocket's Glove",
			"After your first kill each fight, draw cards until you hold 6.",
			"first_kill", [{"kind": "draw_to", "amount": 6}]),
	}
