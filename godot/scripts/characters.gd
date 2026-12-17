extends RefCounted

const BELLKEEPER := "bellkeeper"
const GLASSWRIGHT := "glasswright"
const MOTHBINDER := "mothbinder"
const STARREADER := "starreader"
const NEUTRAL := "neutral"
const MOTHBINDER_VERSION := 10
const STARREADER_VERSION := 12
const MERIDIAN_REWARDS_VERSION := 14
const MOTHBINDER_REWARDS_VERSION := 26
const STARREADER_REWARDS_VERSION := 27
const GLASSWRIGHT_REWARDS_VERSION := 28
const NEUTRAL_REWARDS_VERSION := 29
const LAMPLIGHT_REWARDS_VERSION := 30
const STORMBREAK_REWARDS_VERSION := 31
const SECOND_WATCH_REWARDS_VERSION := 32
const LAST_LIGHT_REWARDS_VERSION := 33
const CINDERWORK_REWARDS_VERSION := 34
const KILN_RESERVE_REWARDS_VERSION := 35
const SILKEN_RHYTHM_REWARDS_VERSION := 36
const ASTRAL_VIGIL_REWARDS_VERSION := 37
const COLDFIRE_REWARDS_VERSION := 92
const LONG_THREAD_REWARDS_VERSION := 93
const OPEN_SKY_REWARDS_VERSION := 94
const COPPERWORK_REWARDS_VERSION := 95
const EMBERWORK_REWARDS_VERSION := 96
const DUSKVEIL_REWARDS_VERSION := 97
const KEPT_STARS_REWARDS_VERSION := 98
const LONG_WATCH_REWARDS_VERSION := 99
const CARD_BALANCE_VERSION := 100
const LEADWORK_REWARDS_VERSION := 101
const DUSTWING_REWARDS_VERSION := 102
const LONG_NIGHT_REWARDS_VERSION := 103
const FAULTLINE_REWARDS_VERSION := 104
const BRIMWORK_REWARDS_VERSION := 106
const ROTSILK_REWARDS_VERSION := 107
const PEALWORK_REWARDS_VERSION := 108
const ALIGNMENT_REWARDS_VERSION := 109
const ANNEALING_REWARDS_VERSION := 110
const RECASTING_REWARDS_VERSION := 112
const ECLOSION_REWARDS_VERSION := 113
const LODESTAR_REWARDS_VERSION := 114
# The Glasswright starts with 6 more maximum HP.
const GLASSWRIGHT_VITALITY_VERSION := 117
const GLASSWRIGHT_VITALITY_HP := 6
# The Mothbinder's cards were rebuilt around Patterns, Poison and Pupate.
const MOTHBINDER_BROOD_VERSION := 118
const GLASS_FURNACE_VERSION := 119
const STAR_CHART_VERSION := 120
const BELL_FOUNDRY_VERSION := 121
# Every potion was replaced by the alchemy set at this version.
const ALCHEMY_VERSION := 122
# The oldest shared relics were replaced by rule-bending relics at this version.
const CLOCKWORK_RELICS_VERSION := 123
# The shared relics from versions 74 to 79 were replaced by the Ballast relics at this version.
const BALLAST_RELICS_VERSION := 124
# The shared relics from versions 80 to 85 were replaced by the Lantern relics at this version.
const LANTERN_RELICS_VERSION := 125
# The shared relics from versions 86 to 89 were replaced by the Wayside relics at this version.
const WAYSIDE_RELICS_VERSION := 126
# The bargains and the character relics from versions 90 and 91 were replaced by the Kindred relics at this version.
const KINDRED_RELICS_VERSION := 127
# Rule-bending card reworks: each character's cards bend a rule of the fight.
const MOTH_BENDING_VERSION := 128
const GLASS_BENDING_VERSION := 129
const STAR_BENDING_VERSION := 130
const BELL_BENDING_VERSION := 131
const TOUGH_ENEMIES_VERSION := 132
const TOUGH_ENEMIES_HP := {MOTHBINDER: -10, STARREADER: 12}
const ACT_CURVE_VERSION := 133
const ACT_CURVE_HP := {MOTHBINDER: -4}
# The Bellkeeper's Bell: exhausted cards add Peals, and three Peals ring for damage, Block or draws.
# The older Bellkeeper cards leave new runs at this version.
const BELL_TOWER_VERSION := 134
# The Glasswright's Crucible: Fuse two cards in hand once per fight, tint the furnace, and vent at 10 Heat.
# The older Glasswright cards leave new runs at this version.
const GLASS_CRUCIBLE_VERSION := 135
# The Starreader's Orrery: the top three cards of the draw pile are face up and can be played or reordered,
# matching costs Eclipse, and each fight shows three Constellations. The older Starreader cards leave new runs.
const STAR_ORRERY_VERSION := 136
# The Mothbinder's Chrysalis: wrap cards for a few turns and they hatch Quick, Heavy or Ghost.
# The older Mothbinder cards leave new runs at this version.
const MOTH_CHRYSALIS_VERSION := 137
# The relic refit: 21 relics that did little with the rebuilt characters are replaced, and two starters change.
const RELIC_REFIT_VERSION := 138
# Beating an act's boss heals the hero to full before the next act.
const ACT_HEAL_VERSION := 139
# Plain fights, elites and bosses gain traits that test deck weaknesses, and enemies grow tougher.
const ENEMY_TRAITS_VERSION := 140
# From version 141, beating an act's boss offers a choice of boss relics that grow over the run.
const BOSS_RELICS_VERSION := 141
# The long climb: acts of fifteen rooms and a boss, a gift before the first room, fights that do not repeat within
# an act, a choice of relics, rare cards from bosses, bigger merchants, and enemies that toughen room by room.
const LONG_CLIMB_VERSION := 142
# The newest content version: new runs, the combat lab and the Library use it.
const LATEST_VERSION := LONG_CLIMB_VERSION
# From the Wax and Burn rework on, the Starreader starts with 4 more maximum HP, since Burn gives up queued Block.
const STAR_CHART_HP := 4
# From the brood rework on, the Mothbinder starts with 6 less maximum HP, since its decks now grow stronger.
const MOTHBINDER_BROOD_HP := -6
const IDS := [BELLKEEPER, GLASSWRIGHT, MOTHBINDER, STARREADER]
const HEAT_LIMIT := 6
const QUENCH_BLOCK_PER_HEAT := 2
const PROFILES := {
	BELLKEEPER: {
		"name": "The Bellkeeper", "label": "Bellkeeper", "max_hp": 64, "relics": [],
		"starter_basics": ["bellHammer", "closeShutters", "clapperStrike", "tollGuard"],
		"description": "Exhaust cards to fill the Bell. Three Peals ring for damage, Block or cards."
	},
	GLASSWRIGHT: {
		"name": "The Glasswright", "label": "Glasswright", "max_hp": 60, "relics": ["bankedCrucible"],
		"starter_basics": ["glassScore", "glassApron", "blowpipe", "glaze"],
		"description": "Fuse two cards into one each fight to tint the furnace. At 10 Heat the Crucible vents."
	},
	MOTHBINDER: {
		"name": "The Mothbinder", "label": "Mothbinder", "max_hp": 62, "relics": ["spindleCharm"],
		"starter_basics": ["mothNick", "mothGuard", "wingJab", "silkGuard"], "introduced_in": MOTHBINDER_VERSION,
		"description": "Wrap cards in the Chrysalis. The longer they wait, the stronger they hatch."
	},
	STARREADER: {
		"name": "The Starreader", "label": "Starreader", "max_hp": 61, "relics": ["dawnCompass"],
		"starter_basics": ["starStrike", "starWard", "orrStarshot", "orrVeil"], "introduced_in": STARREADER_VERSION,
		"description": "Read the Orrery: the top three cards are face up. Match their costs to Eclipse, and trace Constellations."
	}
}

static func valid(id: Variant) -> bool:
	return id is String and PROFILES.has(id)

static func profile(id: String) -> Dictionary:
	return PROFILES[id]

static func starting_max_hp(id: String, version: int) -> int:
	var bonus := GLASSWRIGHT_VITALITY_HP if id == GLASSWRIGHT and version >= GLASSWRIGHT_VITALITY_VERSION else 0
	if id == MOTHBINDER and version >= MOTHBINDER_BROOD_VERSION:
		bonus += MOTHBINDER_BROOD_HP
	if id == STARREADER and version >= STAR_CHART_VERSION:
		bonus += STAR_CHART_HP
	if version >= TOUGH_ENEMIES_VERSION:
		# Version 132 evens the characters out against tougher enemies without weakening any card.
		bonus += TOUGH_ENEMIES_HP.get(id, 0)
	if version >= ACT_CURVE_VERSION:
		# Version 133 trims the Mothbinder again once the first boss is gentler.
		bonus += ACT_CURVE_HP.get(id, 0)
	return PROFILES[id].max_hp + bonus

# Starting relics for a run at this version. The refit swaps the Mothbinder's and the Starreader's starters.
static func starting_relics(id: String, version: int) -> Array:
	var relics: Array = PROFILES[id].relics.duplicate()
	if version >= RELIC_REFIT_VERSION:
		relics = relics.map(func(relic): return {"spindleCharm": "mothSpindle", "dawnCompass": "dawnAstrolabe"}.get(relic, relic))
	return relics

static func available_in(id: Variant, version: int) -> bool:
	return valid(id) and PROFILES[id].get("introduced_in", 0) <= version

static func can_use_card(card: Dictionary, character: String) -> bool:
	var owner: String = card.get("character", BELLKEEPER)
	return owner == character or owner == NEUTRAL
