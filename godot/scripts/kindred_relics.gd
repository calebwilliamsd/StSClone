extends RefCounted

# Version 127 retires the bargains (version 90) and the character relics (version 91) and adds the Kindred relics:
# three rule relics for each character, built on its own plans, and six new bargains. Older runs keep their relics.
const Characters = preload("res://scripts/characters.gd")
const KINDRED_VERSION := Characters.KINDRED_RELICS_VERSION
const RETIRED_THROUGH := 91

static func _relic(name: String, description: String, trigger: String, effects: Array, extra := {}) -> Dictionary:
	var relic := {"name": name, "description": description, "introduced_in": KINDRED_VERSION,
		"trigger": trigger, "effects": effects}
	relic.merge(extra)
	return relic

static func _rule(name: String, description: String, rule: String) -> Dictionary:
	return {"name": name, "description": description, "introduced_in": KINDRED_VERSION,
		"trigger": "rule", "rule": rule, "effects": []}

static func _tally(name: String, description: String, counts: String, every: int, effects: Array) -> Dictionary:
	return _relic(name, description, "tally", effects, {"counts": counts, "every": every})

static func _kin(name: String, description: String, rule: String, character: String) -> Dictionary:
	var relic := _rule(name, description, rule)
	relic["character"] = character
	return relic

static func _bargain(relic: Dictionary, cost: Dictionary) -> Dictionary:
	relic["bargain"] = true
	relic["cost"] = cost
	return relic

static func relics() -> Dictionary:
	return {
		"echoClapper": _kin("Echo Clapper",
			"Cards you Recast come back upgraded for the rest of the fight.", "echo_clapper", Characters.BELLKEEPER),
		"splinterQuiver": _kin("Splinter Quiver",
			"Whenever an enemy dies, add 2 Copper Splinters to your hand.", "splinter_quiver", Characters.BELLKEEPER),
		"tollingHammer": _kin("Tolling Hammer",
			"Whenever you apply Vulnerable to an enemy, apply 1 more.", "tolling_hammer", Characters.BELLKEEPER),
		"shardstormLens": _kin("Shardstorm Lens",
			"Whenever you play a Glass Shard, deal 2 damage to every enemy.", "shard_lens", Characters.GLASSWRIGHT),
		"overheatedCore": _kin("Overheated Core",
			"Heat you would gain past your limit deals 3 damage per Heat to the enemy with the most HP.", "overheat_core", Characters.GLASSWRIGHT),
		"mirrorKiln": _kin("Mirror Kiln",
			"Whenever a Glass Shard is exhausted, gain 1 Heat.", "mirror_kiln", Characters.GLASSWRIGHT),
		"silkLoom": _kin("Silk Loom",
			"Whenever you complete a Pattern, Pupate the top card of your discard pile for 1 turn.", "silk_loom", Characters.MOTHBINDER),
		"carrionBloom": _kin("Carrion Bloom",
			"When a poisoned enemy dies, every other enemy gains its Poison.", "rot_bloom", Characters.MOTHBINDER),
		"chrysalisPin": _kin("Chrysalis Pin",
			"Whenever a card emerges from Pupate, draw 1 card.", "chrysalis_pin", Characters.MOTHBINDER),
		"candleStub": _kin("Candle Stub",
			"Whenever you Burn Omens, gain 3 Block for each Omen burnt.", "candle_stub", Characters.STARREADER),
		"tallowCrown": _kin("Tallow Crown",
			"Whenever you set an Omen, Wax every waiting Omen by 1.", "tallow_crown", Characters.STARREADER),
		"eclipseGlass": _kin("Eclipse Glass",
			"When your last waiting Omen resolves, it resolves twice.", "eclipse_glass", Characters.STARREADER),
		"redLedger": _bargain(_rule("Red Ledger",
			"Your attack hits deal half again as much damage. Cost: start each fight with 2 Weak.", "red_ledger"),
			{"fight_weak": 2}),
		"twinnedSoul": _bargain(_rule("Twinned Soul",
			"The first card you play each turn resolves a second time. Cost: lose 12 maximum HP when you take this.", "twinned_soul"),
			{"max_hp": 12}),
		"debtCollector": _bargain(_rule("Debt Collector",
			"Whenever an enemy dies, gain 1 Energy and draw 2 cards. Cost: resting heals 8 less HP.", "debt_collector"),
			{"rest_heal": 8}),
		"gluttonsSpoon": _bargain(_relic("Glutton's Spoon",
			"When you take this, add copies of 3 random cards in your deck that are not starting Strikes or Defends. Cost: resting heals 10 less HP.",
			"pickup", [{"kind": "duplicate", "amount": 3}]), {"rest_heal": 10}),
		"hermitsLantern": _bargain(_relic("Hermit's Lantern",
			"When you take this, remove 5 random starting Strike or Defend cards from your deck. Cost: lose all your gold.",
			"pickup", [{"kind": "remove_basic", "amount": 5}]), {"all_gold": 1}),
		"sleeplessEye": _bargain(_relic("Sleepless Eye",
			"At the start of your turn, gain 2 Block for each card in your hand. Cost: every enemy starts each fight with 2 Strength.",
			"each_turn", [{"kind": "hand_guard", "amount": 2}]), {"enemy_strength": 2}),
	}
