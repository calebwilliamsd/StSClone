extends RefCounted

const TRIAL_REGION := "The Underworks"
const TRIAL_ENCOUNTER := "still_engine"
const TRIAL_BOSS := "The Still Engine"
const TRIAL_RECOVERY := 18
const DUET_ENCOUNTER := "hollow_duet"
const DUET_NAME := "The Shrouded Duet"
const SLUICEHEART := "sluiceheart"
const SLUICEHEART_NAME := "The Sluiceheart"
const KILN_MATRON := "kiln_matron"
const KILN_MATRON_NAME := "The Kiln Matron"
const MOURNING_HARP := "mourning_harp"
const MOURNING_HARP_NAME := "The Mourning Harp"
const SALTCOIL := "saltcoil"
const SALTCOIL_NAME := "The Saltcoil"
const DROSS_SAINT := "dross_saint"
const DROSS_SAINT_NAME := "The Dross Saint"
const LAST_WITNESS := "last_witness"
const LAST_WITNESS_NAME := "The Last Witness"
const TIDEWORKS_BOSS_POOL_VERSION := 16
const KILNWARD_BOSS_POOL_VERSION := 17
const BELFRY_BOSS_POOL_VERSION := 18
const TIDEWORKS_THIRD_BOSS_VERSION := 19
const KILNWARD_THIRD_BOSS_VERSION := 20
const BELFRY_THIRD_BOSS_VERSION := 21

const ACTS := [
	{
		"name": "The Tideworks", "bosses": [
			{"id": "carillon_trial", "name": "The Drowned Carillon"},
			{"id": SLUICEHEART, "name": SLUICEHEART_NAME, "since": TIDEWORKS_BOSS_POOL_VERSION,
				"hint": "During Backpressure, Attack cards strengthen the Sluiceheart’s next strike."},
			{"id": SALTCOIL, "name": SALTCOIL_NAME, "since": TIDEWORKS_THIRD_BOSS_VERSION,
				"hint": "The Tide Anchor strengthens Sounding. Destroy the Anchor to weaken those attacks."}
		],
		"elite": "sexton", "opening": ["corroded", "rookery"],
		"late": ["corroded", "rookery", "bell_escort"], "map_salt": 0,
		"event": "The ferryman's toll", "merchant": "The rivet stall", "rest": "Lantern shelter"
	},
	{
		"name": "Kilnward", "bosses": [
			{"id": "furnace_cantor", "name": "Furnace Cantor"},
			{"id": KILN_MATRON, "name": KILN_MATRON_NAME, "since": KILNWARD_BOSS_POOL_VERSION,
				"hint": "Each hit chips one layer of Glaze. Use small hits to clear the layers before a heavy attack."},
			{"id": DROSS_SAINT, "name": DROSS_SAINT_NAME, "since": KILNWARD_THIRD_BOSS_VERSION,
				"hint": "Spill puts Dross on top of your draw pile. Play it to gain Block and clear it from the fight."}
		],
		"elite": "kiln_elite", "opening": ["kiln_sentries", "kiln_choir"],
		"late": ["kiln_choir", "kiln_sentries"], "map_salt": 0x6a3f25d1,
		"event": "The ash collector", "merchant": "The copper exchange", "rest": "A quenching alcove"
	},
	{
		"name": "Mute Belfry", "bosses": [
			{"id": "hollow_crown", "name": "Hollow Crown"},
			{"id": MOURNING_HARP, "name": MOURNING_HARP_NAME, "since": BELFRY_BOSS_POOL_VERSION,
				"hint": "Aftertone hits harder for each card left in hand when you end the turn."},
			{"id": LAST_WITNESS, "name": LAST_WITNESS_NAME, "since": BELFRY_THIRD_BOSS_VERSION,
				"hint": "During Verdict, play an Attack and a Skill to make the Witness guard instead of striking."}
		],
		"elite": "hollow_elite", "opening": ["hollow_watch", "hollow_procession"],
		"late": ["hollow_procession", "hollow_watch"], "map_salt": 0x31c4a7b9,
		"event": "The last bellrope", "merchant": "The keeper's cache", "rest": "Silent vigil"
	}
]
const OATHS := [
	{"name": "Pilgrim", "text": "Standard campaign.", "rest_penalty": 0, "attack_bonus": 0, "gold_penalty": 0},
	{"name": "Dry lantern", "text": "Rest restores 4 less HP.", "rest_penalty": 4, "attack_bonus": 0, "gold_penalty": 0},
	{"name": "Honed edges", "text": "Rest heals less. Enemy attacks deal 1 more per hit.", "rest_penalty": 4, "attack_bonus": 1, "gold_penalty": 0},
	{"name": "Empty purse", "text": "Rest heals less and enemy attacks hit harder. Begin with 24 less gold.", "rest_penalty": 4, "attack_bonus": 1, "gold_penalty": 24}
]

static func act(index: int) -> Dictionary:
	return ACTS[index]

static func oath(index: int) -> Dictionary:
	return OATHS[index]
