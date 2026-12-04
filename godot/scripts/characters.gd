extends RefCounted

const BELLKEEPER := "bellkeeper"
const GLASSWRIGHT := "glasswright"
const MOTHBINDER := "mothbinder"
const MOTHBINDER_VERSION := 10
const IDS := [BELLKEEPER, GLASSWRIGHT, MOTHBINDER]
const HEAT_LIMIT := 6
const PROFILES := {
	BELLKEEPER: {
		"name": "The Bellkeeper", "label": "Bellkeeper", "max_hp": 64, "relics": [],
		"starter_basics": ["bellHammer", "closeShutters"],
		"description": "Break enemy guards and turn exhausted cards into momentum."
	},
	GLASSWRIGHT: {
		"name": "The Glasswright", "label": "Glasswright", "max_hp": 60, "relics": ["bankedCrucible"],
		"starter_basics": ["glassScore", "glassApron"],
		"description": "Build up to 6 Heat. Temper cards spend Heat for stronger effects."
	},
	MOTHBINDER: {
		"name": "The Mothbinder", "label": "Mothbinder", "max_hp": 62, "relics": ["spindleCharm"],
		"starter_basics": ["mothNick", "mothGuard"], "introduced_in": MOTHBINDER_VERSION,
		"description": "Sequence attacks and skills. Follow effects reward the immediately preceding card this turn."
	}
}

static func valid(id: Variant) -> bool:
	return id is String and PROFILES.has(id)

static func profile(id: String) -> Dictionary:
	return PROFILES[id]

static func available_in(id: Variant, version: int) -> bool:
	return valid(id) and PROFILES[id].get("introduced_in", 0) <= version
