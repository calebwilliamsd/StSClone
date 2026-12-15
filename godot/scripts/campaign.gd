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
const TIDEGLASS_PATROL := "tideglass_patrol"
const TIDEGLASS_PATROL_NAME := "Tideglass Patrol"
const TIDEGLASS_CRAWLER_NAME := "Tideglass Crawler"
const SILT_LANTERN_NAME := "Silt Lantern"
const LOCKWARDEN := "lockwarden"
const LOCKWARDEN_NAME := "The Lockwarden"
const LOCKWARDEN_SEALS := [48, 24]
const CASTING_CREW := "casting_crew"
const CASTING_CREW_NAME := "Casting Crew"
const SLAG_DRIVER_NAME := "Slag Driver"
const DRAFT_SKIMMER_NAME := "Draft Skimmer"
const BELFRY_WATCHMAN := "belfry_watchman"
const BELFRY_WATCHMAN_NAME := "Belfry Watchman"
const KILN_COLOSSUS := "kiln_colossus"
const KILN_COLOSSUS_NAME := "Kiln Colossus"
const DROWNED_ANCHORITE := "drowned_anchorite"
const DROWNED_ANCHORITE_NAME := "Drowned Anchorite"
const SILENT_VERGER := "silent_verger"
const SILENT_VERGER_NAME := "Silent Verger"
const REFLUX_SMELTER := "reflux_smelter"
const REFLUX_SMELTER_NAME := "Reflux Smelter"
const BARNACLE_HULK := "barnacle_hulk"
const BARNACLE_HULK_NAME := "Barnacle Hulk"
const TOWER_CLOCK := "tower_clock"
const TOWER_CLOCK_NAME := "Tower Clock"
const BELFRY_CLOCK_NAME := "Belfry Clock"
const BELLOWS_TWINS := "bellows_twins"
const BELLOWS_TWINS_NAME := "Bellows Twins"
const EMBER_BELLOWS_NAME := "Ember Bellows"
const ASH_BELLOWS_NAME := "Ash Bellows"
const WRECK_CREW := "wreck_crew"
const WRECK_CREW_NAME := "Wreck Crew"
const DROWNED_DECKHAND_NAME := "Drowned Deckhand"
const DROWNED_BOSUN_NAME := "Drowned Bosun"
const WRECK_CAPTAIN_NAME := "Wreck Captain"
const DIRGE_MOURNERS := "dirge_mourners"
const DIRGE_MOURNERS_NAME := "Dirge Mourners"
const HOLLOW_MOURNER_NAME := "Hollow Mourner"
const VEILED_MOURNER_NAME := "Veiled Mourner"
const ASHEN_MOURNER_NAME := "Ashen Mourner"
const EMBER_HUSKS := "ember_husks"
const EMBER_HUSKS_NAME := "Ember Husks"
const EMBER_HUSK_NAME := "Ember Husk"
const CINDER_HUSK_NAME := "Cinder Husk"
const KILN_TENDER_NAME := "Kiln Tender"
const REEF_SHELLBACKS := "reef_shellbacks"
const REEF_SHELLBACKS_NAME := "Reef Shellbacks"
const SHELLBACK_NAME := "Shellback"
const REEF_DARTER_NAME := "Reef Darter"
const LANTERN_WAKE := "lantern_wake"
const LANTERN_WAKE_NAME := "Lantern Wake"
const LULL_LANTERN_NAME := "Lull Lantern"
const PALL_BEARER_NAME := "Pall Bearer"
const SLAG_HOUNDS := "slag_hounds"
const SLAG_HOUNDS_NAME := "Slag Hounds"
const ASH_HOUND_NAME := "Ash Hound"
const CINDER_HOUND_NAME := "Cinder Hound"
const CLINKER_HOUND_NAME := "Clinker Hound"
const MIMIC_POOL := "mimic_pool"
const MIMIC_POOL_NAME := "Mimic Pool"
const BRINE_MIMIC_NAME := "Brine Mimic"
const KELP_LURKER_NAME := "Kelp Lurker"
const VESPER_THIEVES := "vesper_thieves"
const VESPER_THIEVES_NAME := "Vesper Thieves"
const CANDLE_PILFERER_NAME := "Candle Pilferer"
const CLAPPER_BRUTE_NAME := "Clapper Brute"
const KILN_SAPPERS := "kiln_sappers"
const KILN_SAPPERS_NAME := "Kiln Sappers"
const KILN_SAPPER_NAME := "Kiln Sapper"
const SLAG_BOMB_NAME := "Slag Bomb"
const BRINE_LEECHES := "brine_leeches"
const BRINE_LEECHES_NAME := "Brine Leeches"
const BRINE_LEECH_NAME := "Brine Leech"
const WRACK_DRUDGE_NAME := "Wrack Drudge"
const HUSH_ABBESS := "hush_abbess"
const HUSH_ABBESS_NAME := "The Hush Abbess"
const KNELL_ECHOES := "knell_echoes"
const KNELL_ECHOES_NAME := "Knell Echoes"
const ROPE_TOLLER_NAME := "Rope Toller"
const ECHO_SHADE_NAME := "Echo Shade"
const SLAGWRIGHT := "slagwright"
const SLAGWRIGHT_NAME := "The Slagwright"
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
const OATH_EXPANSION_VERSION := 22
const OATH_PASSAGE_VERSION := 23
const OATH_BARGAIN_VERSION := 24
const OATH_FINAL_VERSION := 25
const TIDEGLASS_PATROL_VERSION := 40
const TIDEWORKS_EVENTS_VERSION := 41
const LOCKWARDEN_VERSION := 42
const KILNWARD_EVENTS_VERSION := 43
const BELFRY_EVENTS_VERSION := 105
# Five more events each in the Tideworks and Kilnward.
const REGIONAL_EVENTS_VERSION := 111
# Four more events in each region.
const MORE_EVENTS_VERSION := 115
# The last eleven events, completing the fifty.
const LAST_EVENTS_VERSION := 116
const CASTING_CREW_VERSION := 44
const SLAGWRIGHT_VERSION := 45
const KNELL_ECHOES_VERSION := 46
const HUSH_ABBESS_VERSION := 47
const BRINE_LEECHES_VERSION := 48
const KILN_SAPPERS_VERSION := 49
const VESPER_THIEVES_VERSION := 50
const MIMIC_POOL_VERSION := 51
const SLAG_HOUNDS_VERSION := 52
const LANTERN_WAKE_VERSION := 53
const REEF_SHELLBACKS_VERSION := 54
const EMBER_HUSKS_VERSION := 55
const DIRGE_MOURNERS_VERSION := 56
const WRECK_CREW_VERSION := 57
const BELLOWS_TWINS_VERSION := 58
const TOWER_CLOCK_VERSION := 59
const BARNACLE_HULK_VERSION := 60
const REFLUX_SMELTER_VERSION := 61
const SILENT_VERGER_VERSION := 62
const DROWNED_ANCHORITE_VERSION := 63
const KILN_COLOSSUS_VERSION := 64
const BELFRY_WATCHMAN_VERSION := 65
const EMPTY_PURSE := 3
const ALARM_BELLS := 7
const HEAVY_DRAW := 11
const RISING_TOLL := 15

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
	{"name": "Pilgrim", "text": "Standard campaign."},
	{"name": "Dry lantern", "text": "Rest restores 4 less HP.", "rules": {"rest_penalty": 4}},
	{"name": "Honed edges", "text": "Enemy attacks deal 1 more damage per hit.", "rules": {"attack_bonus": 1}},
	{"name": "Empty purse", "text": "Begin with 24 less gold.", "rules": {"gold_penalty": 24}},
	{"name": "Short belt", "text": "Begin with two potion slots.", "since": OATH_EXPANSION_VERSION,
		"rules": {"potion_slots": 2}},
	{"name": "Thin offerings", "text": "Normal fights offer two cards. Elites offer three.", "since": OATH_EXPANSION_VERSION,
		"rules": {"fight_reward_cards": 2}},
	{"name": "Costly removal", "text": "Merchants charge 15 more gold for each card removal.", "since": OATH_EXPANSION_VERSION,
		"rules": {"removal_surcharge": 15}},
	{"name": "Alarm bells", "text": "Elites and bosses open with 6 Block, including the Underworks.", "since": OATH_EXPANSION_VERSION,
		"rules": {"elite_boss_block": 6}},
	{"name": "Fading passage", "text": "The first two boss rewards heal up to 19 HP instead of 24.", "since": OATH_PASSAGE_VERSION,
		"rules": {"passage_heal_penalty": 5}},
	{"name": "Watchful elites", "text": "Start elite fights with 1 Weak.", "since": OATH_PASSAGE_VERSION,
		"rules": {"elite_opening_weak": 1}},
	{"name": "Fewer draughts", "text": "Normal fight potion drops fall from 35% to 25%.", "since": OATH_PASSAGE_VERSION,
		"rules": {"normal_potion_penalty": 10}},
	{"name": "Heavy draw", "text": "Draw 4 cards on turn one of boss fights, including the Underworks.", "since": OATH_PASSAGE_VERSION,
		"rules": {"boss_opening_hand": 4}},
	{"name": "Narrow bargain", "text": "Make one purchase or removal per merchant visit.", "since": OATH_BARGAIN_VERSION,
		"rules": {"shop_transactions": 1}},
	{"name": "Frayed refuge", "text": "Upgrading at a rest site costs 4 HP.", "since": OATH_BARGAIN_VERSION,
		"rules": {"rest_upgrade_cost": 4}},
	{"name": "Spent supplies", "text": "Use one potion per boss fight, including the Underworks.", "since": OATH_BARGAIN_VERSION,
		"rules": {"boss_potion_limit": 1}},
	{"name": "Rising toll", "text": "Boss encounter enemies gain 2 Strength at the start of turn 4.", "since": OATH_BARGAIN_VERSION,
		"rules": {"boss_turn_four_strength": 2}},
	{"name": "Dwindling wages", "text": "The event bargain pays 30 gold for 6 HP.", "since": OATH_FINAL_VERSION,
		"rules": {"event_gold_penalty": 10}},
	{"name": "Hollow cache", "text": "The Tideworks strongbox holds 25 gold instead of a relic.", "since": OATH_FINAL_VERSION,
		"rules": {"tideworks_relic_to_gold": true}},
	{"name": "Flaked start", "text": "One card in each elite opening hand is a Rust Flake.", "since": OATH_FINAL_VERSION,
		"rules": {"elite_opening_rust": true}},
	{"name": "Final measure", "text": "In boss fights, enemies gain 4 Block after your fourth card each turn.", "since": OATH_FINAL_VERSION,
		"rules": {"boss_fourth_card_block": 4}}
]
const DEFAULT_OATH_RULES := {
	"rest_penalty": 0, "attack_bonus": 0, "gold_penalty": 0, "potion_slots": 3,
	"fight_reward_cards": 3, "removal_surcharge": 0, "elite_boss_block": 0,
	"passage_heal_penalty": 0, "elite_opening_weak": 0, "normal_potion_penalty": 0,
	"boss_opening_hand": 0, "shop_transactions": 0, "rest_upgrade_cost": 0,
	"boss_potion_limit": 0, "boss_turn_four_strength": 0,
	"event_gold_penalty": 0, "tideworks_relic_to_gold": false, "elite_opening_rust": false,
	"boss_fourth_card_block": 0
}

static func act(index: int) -> Dictionary:
	return ACTS[index]

static func oath(index: int) -> Dictionary:
	return OATHS[index]

static func oath_count(version: int) -> int:
	for index in range(OATHS.size()):
		if OATHS[index].get("since", 0) > version:
			return index
	return OATHS.size()

static func oath_description(index: int) -> String:
	if index == 0:
		return OATHS[0].text
	var lines: Array[String] = []
	for level in range(1, index + 1):
		lines.append(OATHS[level].text)
	return "\n".join(lines)

static func oath_rules(index: int) -> Dictionary:
	var rules := DEFAULT_OATH_RULES.duplicate()
	for level in range(1, index + 1):
		rules.merge(OATHS[level].rules, true)
	return rules
