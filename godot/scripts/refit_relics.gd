extends RefCounted

# Version 138 replaces 21 relics that did little or nothing once the four characters were rebuilt around their board
# pieces (the Bell, the Crucible, the Orrery and the Chrysalis). Character relics now work on those pieces, and the
# shared relics no longer lean on Retain, Poison, Scorch, Vulnerable, Weak or Dexterity. Older runs keep their relics.
const Characters = preload("res://scripts/characters.gd")
const REFIT_VERSION := Characters.RELIC_REFIT_VERSION

# Each retired relic and the relic that takes its place from version 138 on.
const REPLACES := {
	"spindleCharm": "mothSpindle", "dawnCompass": "dawnAstrolabe",
	"echoClapper": "chordClapper", "tollingHammer": "belfryRope",
	"mirrorKiln": "annealingTongs", "shardstormLens": "prismFlue",
	"chrysalisPin": "cocoonPin", "silkLoom": "broadLoom", "carrionBloom": "nightBloom",
	"eclipseGlass": "smokedGlass", "candleStub": "lodestarLamp", "tallowCrown": "brassGimbal",
	"pressedFlower": "pressedViolet", "heldBreath": "caughtBreath", "steepingJar": "tampingRod",
	"undertowCharm": "riptideCharm", "fulcrumWeight": "balanceBeam", "cinderPollen": "ashPollen",
	"numbingNet": "numbingBalm", "steadyDrip": "dripClock", "crackedLoupe": "jewelersLoupe",
}

# The rule names the fight checks for, one per relic built as a rule relic.
const RULES := ["moth_spindle", "dawn_astrolabe", "chord_clapper", "belfry_rope", "annealing_tongs", "prism_flue",
	"cocoon_pin", "broad_loom", "night_bloom", "smoked_glass", "lodestar_lamp", "brass_gimbal", "pressed_violet",
	"caught_breath", "tamping_rod", "riptide", "balance_beam", "ash_pollen", "numbing_balm", "drip_clock",
	"jewelers_loupe"]

static func _rule(name: String, description: String, rule: String, extra := {}) -> Dictionary:
	var relic := {"name": name, "description": description, "introduced_in": REFIT_VERSION,
		"trigger": "rule", "rule": rule, "effects": []}
	relic.merge(extra)
	return relic

static func _kin(name: String, description: String, rule: String, character: String, extra := {}) -> Dictionary:
	extra["character"] = character
	return _rule(name, description, rule, extra)

static func _starter(name: String, description: String, rule: String, character: String) -> Dictionary:
	return _kin(name, description, rule, character, {"starter_only": true})

static func relics() -> Dictionary:
	var result := {}
	result.merge(_bell())
	result.merge(_glass())
	result.merge(_moth())
	result.merge(_star())
	result.merge(_shared_a())
	result.merge(_shared_b())
	return result

# ---- Bellkeeper ----

static func _bell() -> Dictionary:
	return {
		"chordClapper": _kin("Chord Clapper",
			"The first time the bell rings each fight, it rings as a chord.", "chord_clapper", Characters.BELLKEEPER),
		"belfryRope": _kin("Belfry Rope",
			"Start each fight with a silver Peal in the bell.", "belfry_rope", Characters.BELLKEEPER),
	}

# ---- Glasswright ----

static func _glass() -> Dictionary:
	return {
		"annealingTongs": _kin("Annealing Tongs",
			"Your first fused card each fight costs 1 less.", "annealing_tongs", Characters.GLASSWRIGHT),
		"prismFlue": _kin("Prism Flue",
			"When the Crucible vents, it deals 3 more damage to every enemy for each tint it holds.", "prism_flue",
			Characters.GLASSWRIGHT),
	}

# ---- Mothbinder ----

static func _moth() -> Dictionary:
	return {
		"mothSpindle": _starter("Moth Spindle",
			"The first time you wrap a card each fight, gain 1 Energy.", "moth_spindle", Characters.MOTHBINDER),
		"cocoonPin": _kin("Cocoon Pin",
			"Whenever a card hatches, gain 3 Block.", "cocoon_pin", Characters.MOTHBINDER),
		"broadLoom": _kin("Broad Loom",
			"The Chrysalis holds 4 cards instead of 3.", "broad_loom", Characters.MOTHBINDER),
		"nightBloom": _kin("Night Bloom",
			"At the start of your turn, if every Chrysalis slot is full, gain 1 Energy.", "night_bloom",
			Characters.MOTHBINDER),
	}

# ---- Starreader ----

static func _star() -> Dictionary:
	return {
		"dawnAstrolabe": _starter("Dawn Astrolabe",
			"The first time you play a card from the Orrery each fight, gain 1 Energy.", "dawn_astrolabe",
			Characters.STARREADER),
		"smokedGlass": _kin("Smoked Glass",
			"After you Eclipse, draw 2 cards.", "smoked_glass", Characters.STARREADER),
		"lodestarLamp": _kin("Lodestar Lamp",
			"Whenever you finish a Constellation, gain 6 Block.", "lodestar_lamp", Characters.STARREADER),
		"brassGimbal": _kin("Brass Gimbal",
			"Whenever you reorder the Orrery, draw 1 card.", "brass_gimbal", Characters.STARREADER),
	}

# ---- Shared relics, first half ----

static func _shared_a() -> Dictionary:
	return {
		"pressedViolet": _rule("Pressed Violet",
			"The first time you end a turn with 3 or more cards in hand each fight, keep your whole hand.",
			"pressed_violet"),
		"caughtBreath": _rule("Caught Breath",
			"The first time you end a turn with 3 or more cards in hand each fight, deal 2 damage to every enemy for each card in your hand.",
			"caught_breath"),
		"tampingRod": _rule("Tamping Rod",
			"Each Attack that costs 2 or more deals 4 more damage with its first hit.", "tamping_rod"),
		"riptideCharm": _rule("Riptide Charm",
			"Your attack hits deal 2 more damage to enemies that intend to attack.", "riptide"),
		"balanceBeam": _rule("Balance Beam",
			"After you play a Skill, your next Attack this turn deals 3 more damage with its first hit. This does not stack.",
			"balance_beam"),
	}

# ---- Shared relics, second half ----

static func _shared_b() -> Dictionary:
	return {
		"ashPollen": _rule("Ash Pollen",
			"At the end of your turn, deal 1 damage to every enemy for each card in your exhaust pile, up to 4.",
			"ash_pollen"),
		"numbingBalm": _rule("Numbing Balm",
			"The first enemy attack hit on you each turn deals 3 less damage.", "numbing_balm"),
		"dripClock": _rule("Drip Clock",
			"At the start of your turn, gain Block equal to the turn number, up to 6.", "drip_clock"),
		"jewelersLoupe": _rule("Jeweler's Loupe",
			"The first Attack you play each turn deals 4 more damage with its first hit.", "jewelers_loupe"),
	}
