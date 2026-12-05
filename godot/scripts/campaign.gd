extends RefCounted

const TRIAL_REGION := "The Underworks"
const TRIAL_ENCOUNTER := "still_engine"
const TRIAL_BOSS := "The Still Engine"
const TRIAL_RECOVERY := 18
const DUET_ENCOUNTER := "hollow_duet"
const DUET_NAME := "The Shrouded Duet"
const SLUICEHEART := "sluiceheart"
const SLUICEHEART_NAME := "The Sluiceheart"

const ACTS := [
	{
		"name": "The Tideworks", "boss": "carillon_trial", "boss_name": "The Drowned Carillon",
		"elite": "sexton", "opening": ["corroded", "rookery"],
		"late": ["corroded", "rookery", "bell_escort"], "map_salt": 0,
		"event": "The ferryman's toll", "merchant": "The rivet stall", "rest": "Lantern shelter"
	},
	{
		"name": "Kilnward", "boss": "furnace_cantor", "boss_name": "Furnace Cantor",
		"elite": "kiln_elite", "opening": ["kiln_sentries", "kiln_choir"],
		"late": ["kiln_choir", "kiln_sentries"], "map_salt": 0x6a3f25d1,
		"event": "The ash collector", "merchant": "The copper exchange", "rest": "A quenching alcove"
	},
	{
		"name": "Mute Belfry", "boss": "hollow_crown", "boss_name": "Hollow Crown",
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
