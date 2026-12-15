extends RefCounted

# Version 126 retires the shared relics from versions 86 to 89 and adds the Wayside relics: twelve that act between
# fights, often on the deck itself, six rule relics and six that act on a first event. Older runs keep their relics.
const Characters = preload("res://scripts/characters.gd")
const WAYSIDE_VERSION := Characters.WAYSIDE_RELICS_VERSION
const RETIRED_THROUGH := 89

static func _relic(name: String, description: String, trigger: String, effects: Array, extra := {}) -> Dictionary:
	var relic := {"name": name, "description": description, "introduced_in": WAYSIDE_VERSION,
		"trigger": trigger, "effects": effects}
	relic.merge(extra)
	return relic

static func _rule(name: String, description: String, rule: String) -> Dictionary:
	return {"name": name, "description": description, "introduced_in": WAYSIDE_VERSION,
		"trigger": "rule", "rule": rule, "effects": []}

static func _tally(name: String, description: String, counts: String, every: int, effects: Array) -> Dictionary:
	return _relic(name, description, "tally", effects, {"counts": counts, "every": every})

static func relics() -> Dictionary:
	return {
		"peddlersScale": _relic("Peddler's Scale",
			"Whenever you reach a merchant, upgrade a random card in your deck.",
			"enter_shop", [{"kind": "upgrade", "amount": 1}]),
		"merchantsSatchel": _relic("Merchant's Satchel",
			"Whenever you reach a merchant, fill up to 2 empty potion slots with random potions.",
			"enter_shop", [{"kind": "potion", "amount": 2}]),
		"storytellersCoin": _relic("Storyteller's Coin",
			"Whenever you reach an event, gain 3 maximum HP.",
			"enter_event", [{"kind": "max_hp", "amount": 3}]),
		"ashPillow": _relic("Ash Pillow",
			"Whenever you rest to recover, also remove a random starting Strike or Defend card from your deck.",
			"rest_heal", [{"kind": "remove_basic", "amount": 1}]),
		"smithsApron": _relic("Smith's Apron",
			"Whenever you upgrade a card at a rest site, also upgrade a random card in your deck.",
			"rest_upgrade", [{"kind": "upgrade", "amount": 1}]),
		"notchedBelt": _relic("Notched Belt",
			"Whenever you win a fight, gain 1 maximum HP.",
			"win_fight", [{"kind": "max_hp", "amount": 1}]),
		"trophyHook": _relic("Trophy Hook",
			"Whenever you defeat an elite encounter, add a copy of a random card in your deck that is not a starting Strike or Defend.",
			"win_elite", [{"kind": "duplicate", "amount": 1}]),
		"bandolierOfSpoils": _relic("Bandolier of Spoils",
			"Whenever you defeat an elite encounter, fill an empty potion slot with a random potion.",
			"win_elite", [{"kind": "potion", "amount": 1}]),
		"twinMold": _relic("Twin Mold",
			"When you take this, add copies of 2 random cards in your deck that are not starting Strikes or Defends.",
			"pickup", [{"kind": "duplicate", "amount": 2}]),
		"pruningKnife": _relic("Pruning Knife",
			"When you take this, remove 3 random starting Strike or Defend cards from your deck.",
			"pickup", [{"kind": "remove_basic", "amount": 3}]),
		"heirloomThread": _relic("Heirloom Thread",
			"When you take this, gain 1 potion slot and fill an empty slot with a random potion.",
			"pickup", [{"kind": "potion_slot", "amount": 1}, {"kind": "potion", "amount": 1}]),
		"tinkersBundle": _relic("Tinker's Bundle",
			"When you take this, upgrade 2 random cards in your deck and heal 10 HP.",
			"pickup", [{"kind": "upgrade", "amount": 2}, {"kind": "heal", "amount": 10}]),
		"steadyDrip": _rule("Steady Drip",
			"Enemy Poison only wears down on odd turns.", "steady_drip"),
		"sappersRing": _rule("Sapper's Ring",
			"Your attack hits count double against enemy Block.", "sappers_ring"),
		"pinfeatherCharm": _rule("Pinfeather Charm",
			"Whenever you play a card that costs 0, gain 2 Block.", "pinfeather"),
		"overchargeCoil": _rule("Overcharge Coil",
			"At the end of your turn, deal 4 damage to the enemy with the most HP for each unspent Energy.", "overcharge_coil"),
		"stoicMask": _rule("Stoic Mask",
			"While you have no Block, enemy attack hits deal 2 less damage to you.", "stoic_mask"),
		"spiteLens": _rule("Spite Lens",
			"Whenever you gain Weak or Vulnerable, every enemy gains the same.", "spite_lens"),
		"victorsMantle": _relic("Victor's Mantle",
			"After your first kill each fight, gain 2 Block for each card in your hand.",
			"first_kill", [{"kind": "hand_guard", "amount": 2}]),
		"alchemistsWhet": _relic("Alchemist's Whet",
			"After your first potion each fight, upgrade every card in your hand for the rest of the fight.",
			"first_potion", [{"kind": "temper_hand", "amount": 1}]),
		"crowbar": _relic("Crowbar",
			"After your first Attack each fight, take all Block from the enemy holding the most Block.",
			"first_played_attack", [{"kind": "steal_block", "amount": 1}]),
		"reaversHook": _relic("Reaver's Hook",
			"The first time an enemy gains Strength each fight, take all Block from the enemy holding the most Block.",
			"first_enemy_strength", [{"kind": "steal_block", "amount": 1}]),
		"fourthWatchQuilt": _relic("Fourth Watch Quilt",
			"On turn 4, gain 3 Block for each card in your hand.",
			"turn_four", [{"kind": "hand_guard", "amount": 3}]),
		"breakersWhet": _tally("Breaker's Whet",
			"Every 3rd time you break an enemy's Block in a fight, upgrade every card in your hand for the rest of the fight.",
			"break", 3, [{"kind": "temper_hand", "amount": 1}]),
	}
