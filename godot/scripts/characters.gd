extends RefCounted

const BELLKEEPER := "bellkeeper"
const GLASSWRIGHT := "glasswright"
const IDS := [BELLKEEPER, GLASSWRIGHT]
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
	}
}

static func valid(id: Variant) -> bool:
	return id is String and PROFILES.has(id)

static func profile(id: String) -> Dictionary:
	return PROFILES[id]
