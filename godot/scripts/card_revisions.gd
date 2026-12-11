extends RefCounted

const CURRENT := 0x7fffffff

# Saved runs replay every fight, so a run must keep the card values it started with.
# Each entry holds the values that cards had before that campaign version. To change a released card,
# edit its definition and add the old fields here. Newest entries come first.
const EARLIER := [
	{"version": 100, "cards": {
			"shearPin": {"effects": [{"kind":"strip_block","amount":4},{"kind":"attack","amount":7}],
				"upgrade": {"effects":[{"kind":"strip_block","amount":6},{"kind":"attack","amount":10}]}},
			"patchedHull": {"effects": [{"kind":"block","amount":6},{"kind":"create","card":"copperSplinter","amount":1}],
				"upgrade": {"effects":[{"kind":"block","amount":9},{"kind":"create","card":"copperSplinter","amount":1}]}},
			"meltDown": {"effects": [{"kind":"block","amount":5},{"kind":"smelt","amount":4}],
				"upgrade": {"effects":[{"kind":"block","amount":7},{"kind":"smelt","amount":5}]}},
			"deepToll": {"effects": [{"kind":"attack_heavy","amount":14,"bonus":3}],
				"upgrade": {"effects":[{"kind":"attack_heavy","amount":17,"bonus":5}]}},
			"glassColdChisel": {"effects": [{"kind":"attack","amount":7},{"kind":"cold","effects":[{"kind":"attack","amount":5}]}],
				"upgrade": {"effects":[{"kind":"attack","amount":9},{"kind":"cold","effects":[{"kind":"attack","amount":7}]}]}},
			"glassColdStart": {"effects": [{"kind":"block","amount":6},{"kind":"cold","effects":[{"kind":"heat","amount":2}]}],
				"upgrade": {"effects":[{"kind":"block","amount":8},{"kind":"cold","effects":[{"kind":"heat","amount":3}]}]}},
			"glassRadiantShard": {"effects": [{"kind":"attack_heat","amount":6}],
				"upgrade": {"effects":[{"kind":"attack_heat","amount":9}]}},
			"glassCoolingRack": {"effects": [{"kind":"temper_guard","amount":4}],
				"upgrade": {"effects":[{"kind":"temper_guard","amount":6}]}},
			"glassFlashover": {"effects": [{"kind":"area_vent","amount":5,"bonus":3}],
				"upgrade": {"effects":[{"kind":"area_vent","amount":8,"bonus":3}]}},
			"glassSparkShower": {"effects": [{"kind":"temper_blast","amount":4}],
				"upgrade": {"effects":[{"kind":"temper_blast","amount":6}]}},
	}}
]

static func apply(cards: Dictionary, version: int, history: Array = EARLIER) -> Dictionary:
	for revision in history:
		if version >= revision.version:
			break
		for id in revision.cards:
			cards[id].merge(revision.cards[id].duplicate(true), true)
	return cards
