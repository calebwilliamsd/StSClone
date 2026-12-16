extends Control

signal fight_finished(state: Dictionary)
signal command_accepted(commands: Array)
signal menu_requested

# This screen is a native input and rendering adapter. CombatRules owns every
# gameplay transition; rebuilding these controls cannot consume gameplay RNG.
const CardRevisions = preload("res://scripts/card_revisions.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Music = preload("res://scripts/music_player.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const BattleSounds = preload("res://scripts/battle_sounds.gd")
const Audio = preload("res://scripts/slice/slice_audio.gd")
const Stage = preload("res://scripts/combat_stage.gd")
const CombatCard = preload("res://scripts/combat_card.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const GUILD_RELIC_FEEDBACK := {
	"fractureGauge": "Draw 1 after breaking Block",
	"nightGlass": "+1 Energy from Retain",
	"engraversLens": "+4 Block from an upgrade",
	"wickCoil": "Draw 2 after potion",
	"routStandard": "+1 Energy after a kill",
	"thirdBell": "+1 Strength on turn 3",
	"leadSounding": "+6 Block to open the fight",
	"tarnishedPin": "Every enemy gains 1 Vulnerable",
	"tallyWheel": "Draw 2 more on turn 2",
	"breachWedge": "+5 Block after breaking Block",
	"emberBead": "+1 Strength from a Power",
	"corkFloat": "+6 Block after potion",
	"ropewalkKnot": "Draw 1 after a Skill",
	"sextonsCoin": "Heal 4 after a kill",
	"fourthChime": "+2 Energy on turn 4",
	"brassThimble": "+1 Dexterity to open the fight",
	"sootLantern": "Every enemy gains 1 Weak",
	"mendedBellrope": "Heal 3 on turn 3",
	"gaffersGlove": "+4 Block after an Attack",
	"tinderPouch": "Every enemy gains 2 Scorch",
	"fogHorn": "+10 Block on turn 4",
	"cinderTongs": "Draw 1 after an Exhaust",
	"tatteredPennant": "+8 Block after a kill",
	"pilgrimsCandle": "Draw 2 after a kill",
	"saltedLedger": "Draw 2 to open the fight",
	"keelPlank": "+8 Block on turn 2",
	"gallowsChalk": "+1 Strength after a kill",
	"chimeworkSpring": "+1 Energy from a Power",
	"rivetPouch": "Every enemy gains 1 Vulnerable",
	"ashCirclet": "Every enemy gains 3 Scorch",
	"lanternWick": "Draw 1 after a Retain card",
	"harborBell": "+1 Strength on turn 4",
	"tallowSeal": "+1 Energy after breaking Block",
	"mooringHook": "+1 Strength after potion",
	"tideQuill": "Draw 1 after an upgrade",
	"slateCharm": "Every enemy gains 1 Weak",
	"wickTrimmer": "+6 Block from an Exhaust card",
	"lampOil": "Heal 3 after a Skill",
	"lamplightersPole": "+1 Energy on turn 3",
	"oilcloth": "Draw 2 on turn 4",
	"soapstone": "Every enemy gains 2 Poison",
	"chainLink": "+5 Block, draw 1 after a kill with a foe left",
	"mapPin": "+5 Block after a Skill",
	"tallyStick": "+1 Energy on turn 2",
	"brineJar": "Every enemy gains 3 Poison",
	"surveyorsRope": "Heal 5 after a kill",
	"driftGlass": "+1 Energy after a potion",
	"sternLamp": "+10 Block on turn 3",
	"ropeLadder": "Draw 2 after a Power",
	"riverStone": "Every enemy gains 2 Weak",
	"ferrymansLantern": "+6 Block from a Retain card",
	"eelskin": "+1 Energy from an upgrade",
	"lockKeeper": "+1 Strength after breaking Block",
	"oarlock": "Draw 1 after an Attack",
	"cinderAnvil": "+1 Strength from an Exhaust card",
	"hymnBook": "+1 Energy after a Skill",
	"tollRope": "+1 Energy after an Attack",
	"barnacle": "+8 Block after a kill",
	"weirStone": "Every enemy gains 3 Poison",
	"salvageHook": "+1 Strength from an upgrade",
	"raggedBanner": "+1 Strength after a kill with a foe left",
	"hearthBrick": "Heal 4 after a Power",
	"patienceStone": "+1 Strength from a Retain card",
	"watchGlass": "Draw 2 on turn 3",
	"salveCork": "Heal 5 after a potion",
	"burnisher": "Every enemy gains 1 Vulnerable",
	"bankedEmber": "+8 Block for unspent Energy",
	"misersPurse": "+1 Strength for unspent Energy",
	"slackTide": "Every enemy gains 1 Weak",
	"grudgeKnot": "+1 Strength after a wound",
	"bruiseSalve": "Heal 4 after a wound",
	"shellPlate": "+6 Block after a wound",
	"deckhandsGlove": "Draw 2 on the first reshuffle",
	"turnstone": "+1 Energy on the first reshuffle",
	"millwheel": "+7 Block on the first reshuffle",
	"spindle": "+1 Strength on the first reshuffle",
	"siltSieve": "Every enemy gains 3 Poison",
	"loomShuttle": "Heal 4 on the first reshuffle",
	"lastCandle": "Heal 6 at half HP",
	"splintedShield": "+10 Block at half HP",
	"bloodOath": "+2 Strength at half HP",
	"hollowBell": "Every enemy gains 2 Weak",
	"rustedNail": "Every enemy gains 2 Vulnerable",
	"tarCloak": "+2 Dexterity at half HP",
	"saltWard": "Shed 2 of each debuff",
	"thornCollar": "6 damage to all when debuffed",
	"leadLining": "+1 Dexterity when debuffed",
	"spiteThorn": "+1 Strength when debuffed",
	"bitterRoot": "Heal 5 when debuffed",
	"gallStone": "Every enemy gains 3 Poison",
	"hushWeight": "Enemies lose 2 Strength",
	"dampingCloth": "Every enemy gains 2 Weak",
	"rivalsMark": "+2 Strength when they scale",
	"steadyHand": "+1 Dexterity when they scale",
	"challengeCoin": "5 damage to all when they scale",
	"mendersThread": "Heal 5 when they scale",
	"liningPocket": "Draw 2 on a fourth card",
	"secondBellows": "+1 Energy on a fourth card",
	"openPalm": "+8 Block on a fourth card",
	"emptyScabbard": "+1 Strength on a fourth card",
	"lastEmber": "6 damage to all on a fourth card",
	"quietTithe": "Heal 4 on a fourth card",
	"breakwaterBell": "+1 Energy after a full block",
	"harborLog": "Draw 2 after a full block",
	"unbowedCrest": "+1 Strength after a full block",
	"answeringHammer": "8 damage to all after a full block",
	"openedGuard": "2 Vulnerable to all after a full block",
	"seasonedPlanks": "+1 Dexterity after a full block",
	"strikersCount": "+1 Strength on a fifth Attack",
	"knottedCord": "+1 Dexterity on a fifth Skill",
	"beadAbacus": "+1 Energy on an eighth card",
	"ashPips": "+5 Block on a second Exhaust",
	"scoredTablet": "Draw 1 on a second upgraded card",
	"waterClock": "6 damage to all every third turn",
	"overwoundSpring": "+1 Energy each turn",
	"bottomlessSatchel": "Draw 1 more each turn",
	"glassHeart": "+3 Strength to start the fight",
	"leadenAnchor": "+10 Block and +2 Dexterity",
	"crackedTongue": "4 damage to all on a break",
	"furnaceRoll": "+1 Energy on a third Exhaust",
	"cinderApron": "Block from your Exhaust pile",
	"slowKiln": "+1 Heat each turn",
	"annealingFork": "Draw 1 on a fourth Heat spent",
	"crucibleLid": "+5 Block for banked Heat",
	"silkBobbin": "+1 Energy on a third Follow",
	"wingDust": "2 Poison to all on a second Follow",
	"twinSpool": "Ready to Follow a Skill",
	"starChart": "+3 Block as an Omen resolves",
	"foldedAlmanac": "An Omen is already set",
	"secondSight": "Draw 1 for Unsealing"
}
const GUILD_DECK := [
	"neutralPassageWedge", "neutralFuseCoil", {"card": "neutralCloudbrace", "upgraded": true},
	"neutralBulwarkLash", "neutralSparksplitter", "neutralForkedGust", "neutralWaypostLantern",
	"neutralTravelingForge", "neutralAnchorPin", "neutralRidgeLine", "neutralSplinterArc",
	"neutralStormmark", "neutralTrailRations"
]
const ENCOUNTER_KEYS := ["corroded", "rookery", "sexton", "carillon", "bell_escort",
	"carillon_trial", "furnace_cantor", "hollow_crown", Campaign.TRIAL_ENCOUNTER, Campaign.DUET_ENCOUNTER,
	Campaign.SLUICEHEART, Campaign.KILN_MATRON, Campaign.MOURNING_HARP, Campaign.SALTCOIL, Campaign.DROSS_SAINT,
	Campaign.LAST_WITNESS, "kiln_choir", Campaign.TIDEGLASS_PATROL, Campaign.LOCKWARDEN, Campaign.CASTING_CREW, Campaign.SLAGWRIGHT, Campaign.KNELL_ECHOES, Campaign.HUSH_ABBESS, Campaign.BRINE_LEECHES, Campaign.KILN_SAPPERS, Campaign.VESPER_THIEVES, Campaign.MIMIC_POOL, Campaign.SLAG_HOUNDS, Campaign.LANTERN_WAKE, Campaign.REEF_SHELLBACKS, Campaign.EMBER_HUSKS, Campaign.DIRGE_MOURNERS, Campaign.WRECK_CREW, Campaign.BELLOWS_TWINS, Campaign.TOWER_CLOCK, Campaign.BARNACLE_HULK, Campaign.REFLUX_SMELTER, Campaign.SILENT_VERGER, Campaign.DROWNED_ANCHORITE, Campaign.KILN_COLOSSUS, Campaign.BELFRY_WATCHMAN]
const ENCOUNTER_NAMES := ["Corroded Beadle", "Rookery", "Sexton of Glass", "The Drowned Carillon", "Bell Escort",
	"Carillon · Campaign", "Furnace Cantor", "Hollow Crown", Campaign.TRIAL_BOSS, Campaign.DUET_NAME,
	Campaign.SLUICEHEART_NAME, Campaign.KILN_MATRON_NAME, Campaign.MOURNING_HARP_NAME, Campaign.SALTCOIL_NAME,
	Campaign.DROSS_SAINT_NAME, Campaign.LAST_WITNESS_NAME, "Kiln Choir", Campaign.TIDEGLASS_PATROL_NAME,
	Campaign.LOCKWARDEN_NAME, Campaign.CASTING_CREW_NAME, Campaign.SLAGWRIGHT_NAME, Campaign.KNELL_ECHOES_NAME, Campaign.HUSH_ABBESS_NAME, Campaign.BRINE_LEECHES_NAME, Campaign.KILN_SAPPERS_NAME, Campaign.VESPER_THIEVES_NAME, Campaign.MIMIC_POOL_NAME, Campaign.SLAG_HOUNDS_NAME, Campaign.LANTERN_WAKE_NAME, Campaign.REEF_SHELLBACKS_NAME, Campaign.EMBER_HUSKS_NAME, Campaign.DIRGE_MOURNERS_NAME, Campaign.WRECK_CREW_NAME, Campaign.BELLOWS_TWINS_NAME, Campaign.TOWER_CLOCK_NAME, Campaign.BARNACLE_HULK_NAME, Campaign.REFLUX_SMELTER_NAME, Campaign.SILENT_VERGER_NAME, Campaign.DROWNED_ANCHORITE_NAME, Campaign.KILN_COLOSSUS_NAME, Campaign.BELFRY_WATCHMAN_NAME]
const LAB_DECKS := [
	{"key": "starter", "label": "Starter", "relics": ["copperLatch"]},
	{"key": "pressure", "label": "Guard Break", "relics": ["copperLatch", "spareRatchet"]},
	{"key": "bulwark", "label": "Iron Ward", "relics": ["copperLatch", "kettlePlate"]},
	{"key": "pressure", "label": "Bellkeeper · Apothecary",
		"relics": ["copperLatch", "spareRatchet"],
		"potions": ["seambreakSolvent", "cinderSalts", "hushExtract", "verdigrisOil",
			"glassrootTonic", "brassleafCordial"]},
	{"key": "wayfarer", "label": "Bellkeeper · Wayfarer", "relics": ["copperLatch"]},
	{"key": "lamplight", "label": "Bellkeeper · Lamplight", "relics": ["copperLatch"]},
	{"key": "stormbreak", "label": "Bellkeeper · Stormbreak", "relics": ["copperLatch"]},
	{"key": "secondwatch", "label": "Bellkeeper · Second Watch", "relics": ["copperLatch"]},
	{"key": "lastlight", "label": "Bellkeeper · Last Light", "relics": ["copperLatch"]},
	{"key": "guildrelics", "label": "Bellkeeper · Guild Relics", "deck": GUILD_DECK,
		"relics": ["fractureGauge", "nightGlass", "engraversLens", "wickCoil", "routStandard", "thirdBell"],
		"enemyStartBlock": 6},
	{"key": "pressure", "label": "Bellkeeper · Curio Relics",
		"relics": ["leadSounding", "tarnishedPin", "tallyWheel", "breachWedge", "emberBead", "corkFloat"],
		"potions": ["wardglass"], "enemyStartBlock": 4},
	{"key": "pressure", "label": "Bellkeeper · Chandler Relics",
		"relics": ["ropewalkKnot", "sextonsCoin", "fourthChime", "brassThimble", "sootLantern", "mendedBellrope"]},
	{"key": "pressure", "label": "Bellkeeper · Tinker Relics",
		"relics": ["gaffersGlove", "tinderPouch", "fogHorn", "cinderTongs", "tatteredPennant", "pilgrimsCandle"]},
	{"key": "pressure", "label": "Bellkeeper · Tinctures", "relics": ["copperLatch"],
		"potions": ["smokeVial", "tarnishDraught", "ironwoodSap", "quickwickOil", "brineFlask", "scorchPowder"]},
	{"key": "pressure", "label": "Bellkeeper · Distillates", "relics": ["copperLatch"],
		"potions": ["thunderJar", "copperTincture", "dawnmilk", "leechSalve", "rustBloom", "ironrootTea"]},
	{"key": "pressure", "label": "Bellkeeper · Elixirs", "relics": ["copperLatch"],
		"potions": ["rattlingBomb", "shellwax", "quietInk", "bitterNettle", "hearthsalt", "cracklewine"]},
	{"key": "pressure", "label": "Bellkeeper · Reserve Draughts", "relics": ["copperLatch"],
		"potions": ["pewterDraught", "emberwine", "bellowsTonic", "glassflyVenom", "ashenPhial", "brokenSeal"]},
	{"key": "pressure", "label": "Bellkeeper · Reserve Draughts II", "relics": ["copperLatch"],
		"potions": ["wardensBalm", "fogInk", "emberwine", "brokenSeal", "glassflyVenom", "pewterDraught"]},
	{"key": "pressure", "label": "Bellkeeper · Shipwright Relics", "relics": ["saltedLedger", "keelPlank", "gallowsChalk", "chimeworkSpring", "rivetPouch", "ashCirclet"]},
	{"key": "guildrelics", "label": "Bellkeeper · Harbor Relics", "deck": GUILD_DECK, "relics": ["lanternWick", "harborBell", "tallowSeal", "mooringHook", "tideQuill", "slateCharm"],
		"potions": ["sparkVial"], "enemyStartBlock": 6},
	{"key": "pressure", "label": "Bellkeeper · Lamplighter Relics", "relics": ["wickTrimmer", "lampOil", "lamplightersPole", "oilcloth", "soapstone", "chainLink"]},
	{"key": "guildrelics", "label": "Bellkeeper · Surveyor Relics", "deck": GUILD_DECK, "relics": ["mapPin", "tallyStick", "brineJar", "surveyorsRope", "driftGlass", "sternLamp"],
		"potions": ["sparkVial"], "enemyStartBlock": 6},
	{"key": "guildrelics", "label": "Bellkeeper · Ferry Relics", "deck": GUILD_DECK + ["rivercoat"], "relics": ["ropeLadder", "riverStone", "ferrymansLantern", "eelskin", "lockKeeper", "oarlock"],
		"enemyStartBlock": 6},
	{"key": "pressure", "label": "Bellkeeper · Weir Relics", "relics": ["cinderAnvil", "hymnBook", "tollRope", "barnacle", "weirStone", "salvageHook"],
		"deck": ["bellHammer", "closeShutters", "closeShutters", "hookAndBrace", "wedgeStrike", "forkedClapper",
			"ringTheFault", "hangingWeight", "rushwork", "ratchetStep", "crownTheClapper", "latchkey", "verdigrisPoultice",
			{"card": "bellHammer", "upgraded": true}], "enemyStartBlock": 10},
	{"key": "guildrelics", "label": "Bellkeeper · Watch Relics", "deck": GUILD_DECK + ["rivercoat", {"card": "latchkey", "upgraded": true}],
		"relics": ["raggedBanner", "hearthBrick", "patienceStone", "watchGlass", "salveCork", "burnisher"],
		"potions": ["sparkVial"], "enemyStartBlock": 12},
	{"key": "pressure", "label": "Bellkeeper · Keeper Relics", "relics": ["bankedEmber", "misersPurse", "slackTide", "grudgeKnot", "bruiseSalve", "shellPlate"]},
	{"key": "pressure", "label": "Bellkeeper · Mill Relics", "relics": ["deckhandsGlove", "turnstone", "millwheel", "spindle", "siltSieve", "loomShuttle"]},
	{"key": "pressure", "label": "Bellkeeper · Brink Relics", "relics": ["lastCandle", "splintedShield", "bloodOath", "hollowBell", "rustedNail", "tarCloak"]},
	{"key": "pressure", "label": "Bellkeeper · Ward Relics", "relics": ["saltWard", "thornCollar", "leadLining", "spiteThorn", "bitterRoot", "gallStone"]},
	{"key": "pressure", "label": "Bellkeeper · Rival Relics", "relics": ["hushWeight", "dampingCloth", "rivalsMark", "steadyHand", "challengeCoin", "mendersThread"]},
	{"key": "pressure", "label": "Bellkeeper · Pocket Relics", "relics": ["liningPocket", "secondBellows", "openPalm", "emptyScabbard", "lastEmber", "quietTithe"]},
	{"key": "pressure", "label": "Bellkeeper · Breakwater Relics", "relics": ["breakwaterBell", "harborLog", "unbowedCrest", "answeringHammer", "openedGuard", "seasonedPlanks"]},
	{"key": "pressure", "label": "Bellkeeper · Abacus Relics", "relics": ["strikersCount", "knottedCord", "beadAbacus", "ashPips", "scoredTablet", "waterClock"]},
	{"key": "pressure", "label": "Bellkeeper · Bargain Relics", "relics": ["overwoundSpring", "bottomlessSatchel", "glassHeart", "leadenAnchor"]},
	{"key": "cinderwork", "label": "Bellkeeper · Own Relics", "relics": ["crackedTongue", "furnaceRoll", "cinderApron"], "enemyStartBlock": 6},
	{"key": "cinderwork", "label": "Bellkeeper · Cinderwork", "relics": ["copperLatch"]},
	{"key": "copperwork", "label": "Bellkeeper · Copperwork", "relics": ["copperLatch"], "enemyStartBlock": 6},
	{"key": "longwatch", "label": "Bellkeeper · Long Watch", "relics": ["copperLatch"]},
	{"key": "faultline", "label": "Bellkeeper · Faultline", "relics": ["copperLatch"]},
	{"key": "pealwork", "label": "Bellkeeper · Pealwork", "relics": ["copperLatch"]},
	{"key": "recasting", "label": "Bellkeeper · Recasting", "relics": ["copperLatch"]},
	{"key": "starter", "label": "Glasswright · Starter", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "heatshield", "label": "Glasswright · Heatshield", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible", "kettlePlate"]},
	{"key": "flashforge", "label": "Glasswright · Flashforge", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible", "spareRatchet"]},
	{"key": "forgework", "label": "Glasswright · Forgework", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "crucible", "label": "Glasswright · Crucible", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "kilnreserve", "label": "Glasswright · Kiln Reserve", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "kilnreserve", "label": "Glasswright · Own Relics", "character": Characters.GLASSWRIGHT,
		"relics": ["slowKiln", "annealingFork", "crucibleLid"]},
	{"key": "coldfire", "label": "Glasswright · Coldfire", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "leadwork", "label": "Glasswright · Leadwork", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "emberwork", "label": "Glasswright · Emberwork", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "brimwork", "label": "Glasswright · Brimwork", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "annealing", "label": "Glasswright · Annealing", "character": Characters.GLASSWRIGHT,
		"relics": ["bankedCrucible"]},
	{"key": "starter", "label": "Mothbinder · Starter", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "silksteel", "label": "Mothbinder · Silksteel", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "nightspore", "label": "Mothbinder · Nightspore", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "sporeweave", "label": "Mothbinder · Sporeweave", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "silkenrhythm", "label": "Mothbinder · Silken Rhythm", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "longthread", "label": "Mothbinder · Long Thread", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "duskveil", "label": "Mothbinder · Duskveil", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "dustwing", "label": "Mothbinder · Dustwing", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "rotsilk", "label": "Mothbinder · Rotsilk", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "eclosion", "label": "Mothbinder · Eclosion", "character": Characters.MOTHBINDER,
		"relics": ["spindleCharm"]},
	{"key": "silkenrhythm", "label": "Mothbinder · Own Relics", "character": Characters.MOTHBINDER,
		"relics": ["silkBobbin", "wingDust", "twinSpool"]},
	{"key": "starter", "label": "Starreader · Starter", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "daybreak", "label": "Starreader · Daybreak", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "stillwater", "label": "Starreader · Stillwater", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "meridian", "label": "Starreader · Meridian", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "skyturn", "label": "Starreader · Skyturn", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "astralvigil", "label": "Starreader · Astral Vigil", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "opensky", "label": "Starreader · Open Sky", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "longnight", "label": "Starreader · Long Night", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "keptstars", "label": "Starreader · Kept Stars", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "alignment", "label": "Starreader · Alignment", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "lodestar", "label": "Starreader · Lodestar", "character": Characters.STARREADER,
		"relics": ["dawnCompass"]},
	{"key": "astralvigil", "label": "Starreader · Own Relics", "character": Characters.STARREADER,
		"relics": ["starChart", "foldedAlmanac", "secondSight"]}
]

var rules
var combat: Dictionary = {}
var card_definitions: Dictionary = {}
var card_version := CardRevisions.CURRENT
var selected_uid := -1
var selected_potion_slot := -1
var busy := false
# True while the player uses keys or a controller rather than the mouse, so
# focus follows their choices.
var steering := false

var seed_input: LineEdit
var encounter_picker: OptionButton
var deck_picker: OptionButton
var reduced_motion: CheckButton
var hero_label: Label
var oath_label: Label
var hero_panel: PanelContainer
var hero_hp: ProgressBar
var hero_name: Label
var heat_label: Label
var follow_label: Label
var omen_label: Label
var relic_label: Label
var potion_row: VBoxContainer
var pile_label: Label
var message_label: Label
var enemy_row: HBoxContainer
var hand_row: HBoxContainer
var hand_scroll: ScrollContainer
var event_label: Label
var end_button: Button
var feedback_tween: Tween
var run_encounter: Dictionary = {}
var resumed_combat: Dictionary = {}
var leave_battle: Button
var stage
var stage_pointer: Control
var settings_path: String = Settings.DEFAULT_PATH
var settings_dialog
var audio
var sound_revision := 0

func _ready() -> void:
	get_window().min_size = Vector2i(900, 700)
	Settings.apply_saved(get_window(), settings_path)
	audio = Audio.new()
	add_child(audio)
	card_definitions = GameContent.cards(card_version)
	rules = CombatRules.new(card_definitions)
	_build_interface()
	_start_fight()

func prepare_encounter(options: Dictionary, restored: Dictionary = {}, version := CardRevisions.CURRENT) -> void:
	card_version = version
	run_encounter = options.duplicate(true)
	resumed_combat = restored.duplicate(true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131722"))

func _build_interface() -> void:
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		outer.add_theme_constant_override("margin_" + side, 22 if side in ["left", "right"] else 14)
	add_child(outer)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	outer.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	var title := _label("BELLWROUGHT", 29, Color("#edcf9b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if run_encounter.is_empty():
		var run_button := _button("Play campaign", Color("#594931"), Color("#d2af75"))
		run_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/act_screen.tscn"))
		header.add_child(run_button)
	reduced_motion = CheckButton.new()
	reduced_motion.text = "Reduce motion"
	header.add_child(reduced_motion)
	var settings_button := _button("Settings", Color("#4a5167"), Color("#bcaa88"))
	settings_button.tooltip_text = "Window, interface size, animation speed, motion and volume. F11 switches full screen."
	settings_dialog = SettingsDialog.new(settings_path)
	add_child(settings_dialog)
	settings_dialog.settings_changed.connect(func(changed: Dictionary):
		if reduced_motion.button_pressed != changed.reduced_motion:
			reduced_motion.button_pressed = changed.reduced_motion)
	settings_button.pressed.connect(settings_dialog.open)
	header.add_child(settings_button)
	if not run_encounter.is_empty():
		var menu_button := _button("Menu", Color("#4a5167"), Color("#bcaa88"))
		menu_button.tooltip_text = "Pause, restart the run, or quit. Esc opens it too."
		menu_button.pressed.connect(func(): menu_requested.emit())
		header.add_child(menu_button)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	column.add_child(controls)
	controls.add_child(_label("Seed", 16, Color("#e2d9c8")))
	seed_input = LineEdit.new()
	seed_input.text = "42"
	seed_input.custom_minimum_size = Vector2(105, 42)
	seed_input.add_theme_font_size_override("font_size", 17)
	controls.add_child(seed_input)
	controls.add_child(_label("Encounter", 16, Color("#e2d9c8")))
	encounter_picker = OptionButton.new()
	encounter_picker.custom_minimum_size = Vector2(205, 42)
	for name in ENCOUNTER_NAMES:
		encounter_picker.add_item(name)
	encounter_picker.select(3)
	controls.add_child(encounter_picker)
	controls.add_child(_label("Deck", 16, Color("#e2d9c8")))
	deck_picker = OptionButton.new()
	deck_picker.custom_minimum_size = Vector2(140, 42)
	for preset in LAB_DECKS:
		deck_picker.add_item(preset.label)
	deck_picker.select(2)
	controls.add_child(deck_picker)
	var restart := _button("Restart fight", Color("#4a5167"), Color("#bcaa88"))
	restart.pressed.connect(_start_fight)
	controls.add_child(restart)
	if not run_encounter.is_empty():
		for child in controls.get_children():
			child.hide()
		var encounter_name := "Combat"
		match run_encounter.get("encounter"):
			Campaign.DUET_ENCOUNTER: encounter_name = Campaign.DUET_NAME
			Campaign.SLUICEHEART: encounter_name = Campaign.SLUICEHEART_NAME
			Campaign.KILN_MATRON: encounter_name = Campaign.KILN_MATRON_NAME
			Campaign.MOURNING_HARP: encounter_name = Campaign.MOURNING_HARP_NAME
			Campaign.SALTCOIL: encounter_name = Campaign.SALTCOIL_NAME
			Campaign.DROSS_SAINT: encounter_name = Campaign.DROSS_SAINT_NAME
			Campaign.LAST_WITNESS: encounter_name = Campaign.LAST_WITNESS_NAME
			Campaign.TIDEGLASS_PATROL: encounter_name = Campaign.TIDEGLASS_PATROL_NAME
			Campaign.CASTING_CREW: encounter_name = Campaign.CASTING_CREW_NAME
			Campaign.SLAGWRIGHT: encounter_name = Campaign.SLAGWRIGHT_NAME
			Campaign.KNELL_ECHOES: encounter_name = Campaign.KNELL_ECHOES_NAME
			Campaign.HUSH_ABBESS: encounter_name = Campaign.HUSH_ABBESS_NAME
			Campaign.BRINE_LEECHES: encounter_name = Campaign.BRINE_LEECHES_NAME
			Campaign.KILN_SAPPERS: encounter_name = Campaign.KILN_SAPPERS_NAME
			Campaign.VESPER_THIEVES: encounter_name = Campaign.VESPER_THIEVES_NAME
			Campaign.MIMIC_POOL: encounter_name = Campaign.MIMIC_POOL_NAME
			Campaign.SLAG_HOUNDS: encounter_name = Campaign.SLAG_HOUNDS_NAME
			Campaign.LANTERN_WAKE: encounter_name = Campaign.LANTERN_WAKE_NAME
			Campaign.REEF_SHELLBACKS: encounter_name = Campaign.REEF_SHELLBACKS_NAME
			Campaign.EMBER_HUSKS: encounter_name = Campaign.EMBER_HUSKS_NAME
			Campaign.DIRGE_MOURNERS: encounter_name = Campaign.DIRGE_MOURNERS_NAME
			Campaign.WRECK_CREW: encounter_name = Campaign.WRECK_CREW_NAME
			Campaign.BELLOWS_TWINS: encounter_name = Campaign.BELLOWS_TWINS_NAME
			Campaign.TOWER_CLOCK: encounter_name = Campaign.TOWER_CLOCK_NAME
			Campaign.BARNACLE_HULK: encounter_name = Campaign.BARNACLE_HULK_NAME
			Campaign.REFLUX_SMELTER: encounter_name = Campaign.REFLUX_SMELTER_NAME
			Campaign.SILENT_VERGER: encounter_name = Campaign.SILENT_VERGER_NAME
			Campaign.DROWNED_ANCHORITE: encounter_name = Campaign.DROWNED_ANCHORITE_NAME
			Campaign.KILN_COLOSSUS: encounter_name = Campaign.KILN_COLOSSUS_NAME
			Campaign.BELFRY_WATCHMAN: encounter_name = Campaign.BELFRY_WATCHMAN_NAME
		# A campaign fight needs one row of controls, which leaves more height for the stage.
		title.text = "%s  /  %s" % [run_encounter.get("regionName", "The Tideworks"), encounter_name]
		title.add_theme_font_size_override("font_size", 23)
		title.clip_text = true
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		controls.hide()
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(filler)
	end_button = _button("End turn  [Space]", Color("#89503c"), Color("#e6ad78"))
	end_button.pressed.connect(_end_turn)
	var actions := controls if run_encounter.is_empty() else header
	actions.add_child(end_button)
	leave_battle = _button("Continue", Color("#6d5b37"), Color("#ebc782"))
	leave_battle.pressed.connect(func(): fight_finished.emit(combat))
	leave_battle.hide()
	actions.add_child(leave_battle)

	var arena := HBoxContainer.new()
	arena.add_theme_constant_override("separation", 18)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(arena)
	hero_panel = PanelContainer.new()
	hero_panel.custom_minimum_size = Vector2(239, 220)
	hero_panel.add_theme_stylebox_override("panel", _panel(Color("#1e2431"), Color("#946e4d"), 1))
	arena.add_child(hero_panel)
	var hero_scroll := ScrollContainer.new()
	hero_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hero_panel.add_child(hero_scroll)
	var hero_margin := MarginContainer.new()
	hero_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		hero_margin.add_theme_constant_override("margin_" + side, 16)
	hero_scroll.add_child(hero_margin)
	var hero_stack := VBoxContainer.new()
	hero_stack.add_theme_constant_override("separation", 10)
	hero_margin.add_child(hero_stack)
	hero_name = _label("", 18, Color("#f2cf94"))
	hero_stack.add_child(hero_name)
	hero_hp = _health_bar(Color("#c76f5f"))
	hero_stack.add_child(hero_hp)
	hero_label = _label("", 24, Color("#f4e7d0"))
	hero_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_stack.add_child(hero_label)
	oath_label = _label("", 16, Color("#e4bd8d"))
	oath_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oath_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_stack.add_child(oath_label)
	heat_label = _label("", 21, Color("#91eadf"))
	heat_label.tooltip_text = "Heat carries between turns. Temper spends Heat when you can pay its full cost.\nSet is how much Block you can keep at the start of your next turn."
	heat_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_stack.add_child(heat_label)
	follow_label = _label("", 21, Color("#edc68e"))
	follow_label.tooltip_text = "The last card played this turn. Follow bonuses require the listed type."
	follow_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_stack.add_child(follow_label)
	omen_label = _label("", 19, Color("#c5b8ff"))
	omen_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	omen_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_stack.add_child(omen_label)
	potion_row = VBoxContainer.new()
	potion_row.add_theme_constant_override("separation", 5)
	hero_stack.add_child(potion_row)
	relic_label = _label("", 16, Color("#d0b98c"))
	relic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_label.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_stack.add_child(relic_label)

	var battlefield := VBoxContainer.new()
	battlefield.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battlefield.add_theme_constant_override("separation", 5)
	arena.add_child(battlefield)
	var stage_frame := Control.new()
	stage_frame.custom_minimum_size = Vector2(480, 320)
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.add_child(stage_frame)
	stage = Stage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_frame.add_child(stage)
	stage_pointer = Control.new()
	stage_pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_pointer.mouse_default_cursor_shape = Control.CURSOR_CROSS
	stage_pointer.gui_input.connect(_stage_input)
	stage_pointer.set_drag_forwarding(Callable(), _can_drop_on_stage, _drop_on_stage)
	stage_frame.add_child(stage_pointer)
	reduced_motion.toggled.connect(_motion_changed)
	reduced_motion.toggled.connect(_save_motion)
	if Settings.load_from(settings_path).reduced_motion:
		reduced_motion.button_pressed = true
	enemy_row = HBoxContainer.new()
	enemy_row.custom_minimum_size.y = 108
	enemy_row.add_theme_constant_override("separation", 14)
	battlefield.add_child(enemy_row)

	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", _panel(Color("#191f30", 0.95), Color("#667084"), 1))
	column.add_child(status_panel)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 12)
	status_margin.add_theme_constant_override("margin_right", 12)
	status_margin.add_theme_constant_override("margin_top", 3)
	status_margin.add_theme_constant_override("margin_bottom", 3)
	status_panel.add_child(status_margin)
	var status_column := HBoxContainer.new()
	status_column.add_theme_constant_override("separation", 22)
	status_margin.add_child(status_column)
	pile_label = _label("", 15, Color("#c7cad2"))
	status_column.add_child(pile_label)
	message_label = _label("", 16, Color("#f0ce91"))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_column.add_child(message_label)

	var hand_well := MarginContainer.new()
	hand_well.add_theme_constant_override("margin_top", 5)
	column.add_child(hand_well)
	hand_scroll = ScrollContainer.new()
	hand_scroll.custom_minimum_size = Vector2(0, 174)
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hand_well.add_child(hand_scroll)
	hand_row = HBoxContainer.new()
	hand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(hand_row)

	event_label = _label("", 14, Color("#abb2bf"))
	event_label.custom_minimum_size = Vector2(0, 27)
	event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(event_label)

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _button(value: String, background: Color, border: Color) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#fff1d9"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _panel(background, border, 1))
	button.add_theme_stylebox_override("hover", _panel(background.lightened(0.16), border.lightened(0.2), 2))
	button.add_theme_stylebox_override("pressed", _panel(background.darkened(0.2), border, 2))
	button.add_theme_stylebox_override("disabled", _panel(Color("#2a2e38"), Color("#50535e"), 1))
	return button

func _health_bar(tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size.y = 6
	var trough := _panel(Color("#141820"), Color("#141820"), 0)
	var fill := _panel(tint, tint, 0)
	trough.content_margin_top = 0
	trough.content_margin_bottom = 0
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	meter.add_theme_stylebox_override("background", trough)
	meter.add_theme_stylebox_override("fill", fill)
	return meter

func _save_motion(enabled: bool) -> void:
	var settings := Settings.load_from(settings_path)
	if settings.reduced_motion != enabled:
		settings.reduced_motion = enabled
		Settings.save_to(settings, settings_path)

func _motion_changed(enabled: bool) -> void:
	stage.set_reduced_motion(enabled)
	if enabled:
		if feedback_tween != null and feedback_tween.is_valid():
			feedback_tween.kill()
		hero_panel.modulate = Color.WHITE
	_render()

func _start_fight() -> void:
	if busy:
		return
	selected_uid = -1
	selected_potion_slot = -1
	sound_revision += 1
	audio.start_ambience()
	if run_encounter.is_empty():
		Music.request("fight")
	if not run_encounter.is_empty():
		combat = rules.start(run_encounter) if resumed_combat.is_empty() else resumed_combat
		stage.set_encounter(combat.encounter, combat.enemies, combat.player.hp > 0,
			combat.get("character", Characters.BELLKEEPER))
		message_label.text = "Choose a card to play. Press Escape to cancel targeting."
		_render()
		return
	var seed_text := seed_input.text.strip_edges()
	if not seed_text.is_valid_int() or int(seed_text) < 0 or int(seed_text) > 4294967295:
		message_label.text = "Enter a whole seed between 0 and 4294967295."
		return
	var encounter_id: String = ENCOUNTER_KEYS[encounter_picker.selected]
	var preset: Dictionary = LAB_DECKS[deck_picker.selected]
	var character: String = preset.get("character", Characters.BELLKEEPER)
	var deck: Array = preset.deck if preset.has("deck") else (GameContent.starting_deck(character) \
		if preset.key == "starter" else GameContent.deck_presets()[preset.key])
	var setup := {
		"seed": int(seed_text),
		"encounter": encounter_id,
		"character": character,
		"deck": deck,
		"relics": preset.relics,
		"reserveSiphonEnergy": encounter_id == "hollow_crown",
		"potions": preset.get("potions", ["sparkVial"])
	}
	if preset.has("enemyStartBlock"):
		setup["enemyStartBlock"] = preset.enemyStartBlock
	combat = rules.start(setup)
	stage.set_encounter(combat.encounter, combat.enemies, true, character)
	stage.enter_fight()
	hero_panel.modulate = Color.WHITE
	message_label.text = "Choose a card to play. Press Escape to cancel targeting."
	_render()

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _render() -> void:
	var current: Dictionary = rules.view(combat)
	stage.set_targeting(selected_uid >= 0 or selected_potion_slot >= 0)
	var player: Dictionary = current.player
	hero_name.text = player.name.to_upper()
	hero_hp.max_value = player.maxHp
	hero_hp.value = player.hp
	hero_label.text = "HP  %d / %d\nBLOCK  %d\nENERGY  %d\nTURN  %d%s" % [
		player.hp, player.maxHp, player.block, current.energy, current.turn, _status_text(player.status)
	]
	var potion_budget: int = current.get("potionsRemaining", -1)
	var toll_strength: int = current.get("turnFourEnemyStrength", 0)
	var fourth_card_block: int = current.get("bossFourthCardBlock", 0)
	var cards_played: int = current.get("cardsPlayedThisTurn", 0)
	var oath_lines: Array[String] = []
	if potion_budget >= 0:
		oath_lines.append("POTION USES  %d LEFT" % potion_budget)
	if toll_strength > 0 and current.result == null:
		oath_lines.append("TURN 4  +%d ENEMY STRENGTH" % toll_strength if current.turn < 4 \
			else "TOLL APPLIED  +%d" % toll_strength)
	if fourth_card_block > 0 and current.result == null:
		oath_lines.append("Measure %d/4 · +%d Block" % [cards_played, fourth_card_block] \
			if cards_played < 4 else "Measure done · +%d" % fourth_card_block)
	oath_label.visible = not oath_lines.is_empty()
	oath_label.text = "\n".join(oath_lines)
	oath_label.tooltip_text = "This allowance applies to the current fight. Unused potions stay in your belt." \
		if potion_budget >= 0 else ""
	if toll_strength > 0:
		oath_label.tooltip_text += "\nAt the start of your fourth turn, each living enemy gains %d Strength." % toll_strength
	if fourth_card_block > 0:
		oath_label.tooltip_text += "\nAfter your fourth played card each turn finishes resolving, each living enemy gains %d Block." % fourth_card_block
	heat_label.visible = player.has("heat")
	if heat_label.visible:
		heat_label.text = "HEAT  %d / %d" % [player.heat, current.get("heat_limit", Characters.HEAT_LIMIT)]
		if current.get("set_block", 0) > 0:
			heat_label.text += "\nSET  %d" % current.set_block
		stage.set_hero_heat(player.heat)
	follow_label.visible = current.has("last_card_type")
	if follow_label.visible:
		var previous_type: String = current.last_card_type
		follow_label.text = "FOLLOW  %s" % ("—" if previous_type.is_empty() else previous_type.capitalize())
		if current.follows > 0:
			follow_label.text = "FOLLOW %s ×%s" % [previous_type.capitalize(), "9+" if current.follows > 9 else str(current.follows)]
		# The smaller size keeps a counted label from widening the hero panel.
		follow_label.add_theme_font_size_override("font_size", 18 if current.follows > 0 else 21)
		follow_label.tooltip_text = "The last card type you played this turn. The number counts cards that Followed this turn."
		if previous_type == "wild":
			follow_label.text = follow_label.text.replace("Wild", "Any")
		if current.has("turn_types"):
			var woven: Array = current.turn_types.slice(maxi(0, current.turn_types.size() - 3)).map(
				func(kind): return "Any" if kind == "wild" else str(kind).capitalize())
			if not woven.is_empty():
				follow_label.text += "\n%s" % " → ".join(woven)
			if current.patterns > 0:
				follow_label.text += "  PATTERN ×%d" % current.patterns
			for cocoon in current.cocoons:
				follow_label.text += "\nPUPA  %s (%s)" % [cocoon.name, "next turn" if cocoon.wait <= 1 else "%d turns" % cocoon.wait]
			follow_label.tooltip_text += "\nThe arrows show your last cards this turn for Patterns. A pupa returns upgraded and free."
	_render_omens(current)
	var relics: Array = current.get("relics", [])
	var relic_lines: Array[String] = []
	var relic_details: Array[String] = []
	var relic_prefix := "RELIC  " if relics.size() == 1 else ""
	var spent_relics := 0
	var counting: Array[String] = []
	for relic in relics:
		var note := " (spent)" if relic.used else (" (%s)" % relic.progress if relic.has("progress") else "")
		var name_and_status: String = relic.name + note
		relic_lines.append(relic_prefix + name_and_status)
		relic_details.append("%s — %s" % [name_and_status, relic.description])
		if relic.used:
			spent_relics += 1
		elif relic.has("progress"):
			counting.append(name_and_status)
	# A long list collapses to a summary, but counts in progress stay visible because they guide play.
	relic_label.text = "\n".join(["RELICS  %d  ·  %d spent" % [relics.size(), spent_relics]] + counting.slice(0, 5)) \
		if relics.size() > 6 else "\n".join(relic_lines)
	relic_label.tooltip_text = "\n".join(relic_details)
	relic_label.accessibility_name = relic_label.text + ". " + relic_label.tooltip_text
	_clear(potion_row)
	var potions: Array = current.get("potions", [])
	var expanded_belt := potions.size() > 3
	potion_row.add_theme_constant_override("separation", 3 if expanded_belt else 5)
	for slot in range(potions.size()):
		var potion: Variant = potions[slot]
		if potion == null:
			continue
		var potion_button := _button("Use %s" % potion.name, Color("#66553c"), Color("#d5ae69"))
		potion_button.custom_minimum_size.y = 34
		var budget_spent := potion_budget == 0
		if budget_spent:
			potion_button.text = "Held %s" % potion.name
		elif slot == selected_potion_slot:
			potion_button.text = "Select target"
			potion_button.add_theme_stylebox_override("normal", _panel(Color("#687689"), Color("#ecdbac"), 2))
		if expanded_belt:
			potion_button.custom_minimum_size.y = 29
			potion_button.add_theme_font_size_override("font_size", 14)
			for style_name in ["normal", "hover", "pressed", "disabled"]:
				var style := potion_button.get_theme_stylebox(style_name)
				style.content_margin_top = 3
				style.content_margin_bottom = 3
		potion_button.tooltip_text = potion.name + "\n" + ("No potion uses remain this fight. This potion stays in your belt.\n" \
			if budget_spent else ("Select a living enemy, or press Escape to cancel.\n" \
			if potion.get("target", false) else "")) + potion.description
		potion_button.accessibility_name = potion_button.text + ". " + potion_button.tooltip_text
		potion_button.disabled = current.result != null or budget_spent
		potion_button.pressed.connect(_on_potion_pressed.bind(slot))
		potion_row.add_child(potion_button)
	var counts: Dictionary = current.counts
	pile_label.text = "DRAW  %d    DISCARD  %d    EXHAUST  %d    POWERS  %d" % [
		counts.draw, counts.discard, counts.exhaust, counts.powers
	]
	_clear(enemy_row)
	var enemies: Array = current.enemies
	stage.set_backpressure(enemies[0].intent)
	stage.set_aftertone(enemies[0].intent)
	stage.set_sounding(enemies)
	stage.set_verdict(enemies[0])
	if enemies[0].has("gate_seals"):
		stage.set_lockwarden_seals(enemies[0].gate_seals)
	if combat.encounter == Campaign.LANTERN_WAKE:
		stage.set_lull(enemies[0].intent)
	if combat.encounter == Campaign.MIMIC_POOL:
		stage.set_mimic(enemies[0].intent)
	if combat.encounter == Campaign.VESPER_THIEVES:
		stage.set_pilfer(enemies[0].intent)
	if combat.encounter == Campaign.KILN_SAPPERS:
		stage.set_fuse(enemies[1].intent)
	if combat.encounter == Campaign.BRINE_LEECHES:
		stage.set_leech(enemies[0].intent)
	if combat.encounter == Campaign.HUSH_ABBESS:
		stage.set_requiem(enemies[0].intent)
	if combat.encounter == Campaign.KNELL_ECHOES:
		stage.set_echo(enemies[1].intent)
	if combat.encounter == Campaign.CASTING_CREW:
		stage.set_casting_draft(enemies[1].intent)
	if enemies[0].has("mantle"):
		stage.set_slag_mantle(enemies[0].mantle)
	var selected_instance: Dictionary = {}
	var selected_potion: Dictionary = {}
	if selected_uid >= 0:
		for instance in combat["piles"]["hand"]:
			if instance["uid"] == selected_uid:
				selected_instance = instance
				break
	elif selected_potion_slot >= 0 and selected_potion_slot < potions.size() \
			and potions[selected_potion_slot] != null:
		selected_potion = potions[selected_potion_slot]
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[index]
		var intent_text := _intent_text(enemy.intent, CombatRules.dawn_omens(current), enemy.name)
		if enemy.get("slumber", false):
			intent_text = "Asleep: skips its next move"
		var predicted_damage := 0
		var predicted_block := 0
		var predicted_glaze := 0
		var strips_block := false
		var predicted_shed := 0
		if (not selected_instance.is_empty() or not selected_potion.is_empty()) and enemy.hp > 0:
			var forecast: Array = rules.preview(combat, selected_instance, index) \
				if selected_potion.is_empty() else rules.preview_potion(combat, selected_potion_slot, index)
			for hit in forecast:
				if hit["target"] == index:
					predicted_damage += int(hit["amount"])
					predicted_block += int(hit["absorbed"])
					predicted_glaze += int(hit.get("glazed", 0))
					strips_block = strips_block or hit.kind == "strip_block"
					predicted_shed += int(hit.get("kind", "") == "mantle_shed")
		if not selected_potion.is_empty() and enemy.hp > 0:
			intent_text += "\n" + _potion_target_hint(selected_potion, enemy, predicted_block)
			if predicted_damage > 0 or predicted_glaze > 0:
				intent_text += "  ·  %d HP%s" % [predicted_damage,
					" / %d Glaze" % predicted_glaze if predicted_glaze > 0 else ""]
		elif predicted_damage > 0 or predicted_block > 0 or predicted_glaze > 0 or predicted_shed > 0:
			intent_text += "\nRemove %d Block" % predicted_block if strips_block and predicted_damage == 0 \
				else "\nYour hit  ·  %d HP  /  %d Block" % [predicted_damage, predicted_block]
			if enemy.intent.kind == "charged_attack" and predicted_block == enemy.block and predicted_damage < enemy.hp:
				intent_text += "  ·  Breaks the guard"
			if predicted_glaze > 0:
				intent_text += "  ·  %d absorbed by Glaze" % predicted_glaze
		if enemy.hp > 0 and enemy.intent.kind == "undertow" and predicted_damage < enemy.hp and predicted_block > 0:
			var bonus := mini(enemy.intent.limit, maxi(0, int(enemy.block) - predicted_block))
			if bonus < enemy.intent.bonus:
				intent_text += "  ·  Block bonus → +%d" % bonus
		if enemy.hp > 0 and enemy.intent.kind == "gatefall" and predicted_damage > 0 and predicted_damage < enemy.hp:
			var remaining_hp: int = enemy.intent.gate_hp - predicted_damage
			var remaining_seals: int = enemy.intent.sealed_thresholds.filter(func(seal): return remaining_hp > seal).size()
			if remaining_hp > 0 and remaining_seals < enemy.intent.sealed_thresholds.size():
				intent_text += "  ·  Gatefall → %d" % enemy.intent.damage_by_seals[remaining_seals]
		if predicted_shed > 0:
			intent_text += "  ·  Sheds %d Mantle, +%d Scorch to you" % [predicted_shed, predicted_shed]
			if enemy.intent.kind == "slag_cast" and predicted_damage < enemy.hp:
				intent_text += "  ·  Slag Cast → %d" % enemy.intent.damage_by_mantle[enemy.mantle - predicted_shed]
		var enemy_button := _intent_panel(enemy, intent_text)
		enemy_button.pressed.connect(_on_enemy_pressed.bind(index))
		enemy_row.add_child(enemy_button)
	_render_hand(current)
	end_button.disabled = current.result != null
	leave_battle.visible = not run_encounter.is_empty() and current.result != null
	if current.result != null:
		message_label.text = "VICTORY — the belfry is quiet." if current.result == "victory" else "DEFEAT — the bell has fallen."
	var lines: Array[String] = []
	for event in current.events:
		if event.kind == "play":
			lines.append("Played %s" % event.card)
		elif event.kind == "damage":
			if event.get("shelled", 0) > 0:
				lines.append("Shell turned aside %d" % event.shelled)
			if event.get("glazed", 0) > 0:
				lines.append("Glaze absorbed %d" % event.glazed)
			if event.amount > 0:
				lines.append("%s lost %d HP" % [event.actor, event.amount])
			elif event.absorbed > 0:
				lines.append("%s blocked %d" % [event.actor, event.absorbed])
		elif event.kind == "relic":
			var relic_name: String = rules.relic_definitions[event.id].name
			lines.append("%s  ·  %s" % [relic_name, GUILD_RELIC_FEEDBACK[event.id]] \
				if GUILD_RELIC_FEEDBACK.has(event.id) else "%s triggered" % relic_name)
		elif event.kind == "bargain":
			lines.append("%s  ·  %s" % [rules.relic_definitions[event.id].name, {
				"enemy_strength": "enemies start with %d Strength", "fight_weak": "you start with %d Weak",
				"fight_hp": "you lose %d HP"}[event.cost] % event.amount])
		elif event.kind == "potion":
			var potion_name: String = rules.potion_definitions[event.id].name
			lines.append("Used %s on %s" % [potion_name, current.enemies[event.target].name] \
				if event.has("target") else "Used %s" % potion_name)
		elif event.kind == "guard_break":
			lines.append("Guard shattered. Double Toll interrupted.")
		elif event.kind == "strip_block":
			lines.append("%s lost %d Block" % [event.actor, event.amount])
		elif event.kind == "siphon" and event.amount > 0:
			lines.append("%s drained %d Energy" % [event.actor, event.amount])
		elif event.kind == "ward_link":
			lines.append("%s warded %s for %d Block" % [event.actor, event.recipient, event.amount])
		elif event.kind == "pressure_rise":
			lines.append("Backpressure rose to %d/%d" % [event.charges, event.limit])
		elif event.kind == "refire":
			lines.append("%s fired %d Glaze layers" % [event.actor, event.layers])
		elif event.kind == "spill":
			lines.append("Spill added %d %s to the draw pile" % [event.amount, rules.definitions[event.card].name])
		elif event.kind == "verdict":
			lines.append("Verdict satisfied. The Witness guarded." if event.answered else "The Witness struck with Verdict")
		elif event.kind == "aftertone_strike":
			lines.append("Aftertone counted %d/%d cards" % [event.charges, event.limit])
		elif event.kind == "sounding_strike":
			lines.append("Tide Anchor powered Sounding" if event.linked else "Sounding struck without the Anchor")
		elif event.kind == "undertow_strike":
			lines.append("Undertow  ·  +%d from Block (max +%d)" % [event.bonus, event.limit])
		elif event.kind == "gate_seal_break":
			lines.append("%s shattered" % ("Both gate seals" if event.seals.size() == 2 else "%d HP gate seal" % event.seals[0]))
		elif event.kind == "gatefall_strike":
			lines.append("Gatefall  ·  %d live seals" % event.seals)
		elif event.kind == "sap":
			lines.append("%s lost %d Strength" % [event.actor, event.amount])
		elif event.kind == "cleanse":
			lines.append("%s shed %d %s" % [rules.relic_definitions[event.source].name if rules.relic_definitions.has(event.source) else "You", event.amount, event.key.capitalize()])
		elif event.kind == "mantle_shed":
			lines.append("Mantle shed  ·  +1 Scorch to you  ·  %d left" % event.remaining)
		elif event.kind == "pour_mantle":
			lines.append("Pour Mantle  ·  %d layers" % event.mantle)
		elif event.kind == "slag_cast_strike":
			lines.append("Slag Cast  ·  %d Mantle spent" % event.mantle)
		elif event.kind == "muster" and event.raised != "":
			lines.append("Muster  ·  The %s raises the %s" % [event.actor, event.raised])
		elif event.kind == "vigil":
			lines.append("Vigil  ·  The %s gains %d Strength from %d unspent Energy" % [event.actor, event.amount, event.energy])
		elif event.kind == "molten":
			lines.append("Molten core  ·  The %s gains %d Block and %d Strength" % [event.actor, event.block, event.strength])
		elif event.kind == "moored":
			lines.append("Moorings  ·  The %s holds back %d damage" % [event.actor, event.amount])
		elif event.kind == "censer":
			lines.append("Censer  ·  The %s gains %d Block" % [event.actor, event.amount])
		elif event.kind == "reflux":
			lines.append("Reflux  ·  The %s returns %d %s" % [event.actor, event.amount, str(event.key).capitalize()])
		elif event.kind == "accrete":
			lines.append("Accrete  ·  The %s gains %d Block" % [event.actor, event.amount])
		elif event.kind == "midnight":
			lines.append("Midnight  ·  The %s strikes for %d" % [event.actor, event.amount])
		elif event.kind == "stoke":
			lines.append("Stoke  ·  The %s heals %d" % [event.actor, event.amount])
		elif event.kind == "grief":
			lines.append("Grief  ·  The %s gains %d Strength" % [event.actor, event.amount])
		elif event.kind == "burst":
			lines.append("Burst  ·  The %s bursts for %d" % [event.actor, event.amount])
		elif event.kind == "lulled":
			lines.append("Lulled  ·  You draw %d fewer this turn" % event.amount)
		elif event.kind == "pilfer" and event.amount > 0:
			lines.append("Pilfer  ·  The %s takes %d Block" % [event.actor, event.amount])
		elif event.kind == "detonate":
			lines.append("Detonate  ·  The %s explodes" % event.actor)
		elif event.kind == "leech_heal":
			lines.append("Leech  ·  The %s heals %d HP" % [event.actor, event.amount])
		elif event.kind == "requiem_silenced":
			lines.append("Requiem  ·  Silenced after %d damage" % event.lost)
		elif event.kind == "echo_strike":
			lines.append("Echo  ·  Repeats the %s's toll" % event.source if event.echoing else "Echo  ·  Nothing to repeat")
		elif event.kind == "draft_guard":
			lines.append("Draw Draft  ·  Spent %d Scorch for %d Block each" % [event.spent, event.amount]
				if event.spent > 0 else "Draw Draft  ·  No Scorch to draw")
		elif event.kind == "final_measure":
			lines.append("Final Measure  ·  +%d Block to living enemies" % event.amount)
		elif event.kind == "heal":
			lines.append("%s recovered %d HP" % [event.actor, event.amount])
		elif event.kind == "recoil":
			lines.append("Return Stroke turned back for %d HP" % event.amount)
		elif event.kind == "heat":
			lines.append("Gained %d Heat" % event.amount)
		elif event.kind == "quench":
			lines.append("Quenched %d Heat into Block" % event.amount)
		elif event.kind == "quench_draw":
			lines.append("Quench drew %d card%s" % [event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "banked_heat":
			lines.append("Held Heat  ·  +%d Block" % event.amount)
		elif event.kind == "opening_heat":
			lines.append("%s  ·  +%d Heat before draw" % [event.source, event.amount])
		elif event.kind == "retain_guard":
			lines.append("Retained guard  ·  +%d Block from %d held" % [event.amount, event.retained])
		elif event.kind == "energy_burst":
			lines.append("Spent %d extra Energy  ·  +%d to all" % [event.amount, event.bonus])
		elif event.kind == "return_discard":
			lines.append("Returned %s to hand" % rules.definitions.get(event.card, {}).get("name", event.card))
		elif event.kind == "exhaust_guard":
			lines.append("%s  ·  +%d Block from %d Exhaust" % [event.source, event.amount, event.exhausted])
		elif event.kind == "draw_bonus":
			var payoff := "damage" if event.effect == "attack_empty_draw" else "Block"
			lines.append("Draw pile %d  ·  +%d %s" % [event.remaining, event.amount, payoff])
		elif event.kind == "breach_bonus":
			lines.append("Block breached  ·  +1 Energy, draw 1")
		elif event.kind == "exhaust_basic":
			lines.append("Exhausted %s from discard" % event.card)
		elif event.kind == "exhaust_strength":
			lines.append("%s  ·  +%d Strength from Exhaust" % [event.source, event.amount])
		elif event.kind == "break_guard":
			lines.append("%s  ·  +%d Block after a break" % [event.source, event.amount])
		elif event.kind == "smelt":
			lines.append("Melted %d Copper Splinter%s" % [event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "turn_splinter":
			lines.append("%s  ·  +%d Copper Splinter" % [event.source, event.amount])
		elif event.kind == "poison_copy":
			lines.append("Copied %d Poison from %s to %d foe%s" % [
				event.amount, event.actor, event.recipients, "" if event.recipients == 1 else "s"])
		elif event.kind == "follow_guard":
			lines.append("%s  ·  +%d Block after Follow" % [event.source, event.amount])
		elif event.kind == "queued_guard":
			lines.append("%d queued Omens  ·  +%d Block" % [event.pending, event.amount])
		elif event.kind == "omen_guard":
			lines.append("%s  ·  +%d Block after Omen" % [event.source, event.amount])
		elif event.kind == "temper":
			lines.append("Tempered with %d Heat" % event.amount)
		elif event.kind == "vent":
			lines.append("Vented %d Heat  ·  +%d to all" % [event.amount, event.bonus])
		elif event.kind == "held_guard":
			lines.append("%s  ·  +%d Block for a held card" % [event.source, event.amount])
		elif event.kind == "wind":
			lines.append("%sWound %d card%s by %d" % ["" if event.source.is_empty() else event.source + "  ·  ",
				event.cards, "" if event.cards == 1 else "s", event.amount])
		elif event.kind == "omen_ward":
			lines.append("%s  ·  +%d Block from an Omen" % [event.source, event.amount])
		elif event.kind == "fulfilled":
			lines.append("Fulfilled  ·  %d Omen%s resolved this turn" % [event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "cracked":
			lines.append("Cracked  ·  An enemy is Vulnerable")
		elif event.kind == "fault_guard":
			lines.append("%s  ·  +%d Block after Vulnerable" % [event.source, event.amount])
		elif event.kind == "dimmed":
			lines.append("Dimmed  ·  An enemy is Weak")
		elif event.kind == "drain":
			lines.append("Drained %d HP into Block" % event.amount)
		elif event.kind == "weak_guard":
			lines.append("%s  ·  +%d Block after Weak" % [event.source, event.amount])
		elif event.kind == "alight":
			lines.append("Alight  ·  An enemy has Scorch")
		elif event.kind == "scorch_hold":
			lines.append("Scorch on %s stays at %d" % [event.actor, event.amount])
		elif event.kind == "cold":
			lines.append("Cold  ·  No Heat held")
		elif event.kind == "annealed":
			lines.append("Annealed  ·  %d+ Block held" % event.amount)
		elif event.kind == "aligned":
			lines.append("Aligned  ·  %d+ Omen%s waiting" % [event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "peal":
			lines.append("Pealing  ·  Card %d or later this turn" % event.amount)
		elif event.kind == "fester":
			lines.append("Festering  ·  An enemy has %d+ Poison" % event.amount)
		elif event.kind == "brim":
			lines.append("Brimming  ·  %d+ Heat held" % event.amount)
		elif event.kind == "set_block":
			lines.append("Set %d Block" % event.amount)
		elif event.kind == "kept_block":
			lines.append("Kept %d Block from last turn" % event.amount)
		elif event.kind == "kept":
			lines.append("Kept  ·  Block carried over this turn")
		elif event.kind == "kept_blast":
			lines.append("%s  ·  %d damage to all from kept Block" % [event.source, event.amount])
		elif event.kind == "shatter":
			lines.append("Shattered %d Block" % event.amount)
		elif event.kind == "temper_guard":
			lines.append("%s  ·  +%d Block after Temper" % [event.source, event.amount])
		elif event.kind == "temper_blast":
			lines.append("%s  ·  %d damage to all after Temper" % [event.source, event.amount])
		elif event.kind == "follow":
			lines.append("Follow after %s" % ("any card" if event.after == "any" else str(event.after).capitalize()))
		elif event.kind == "thread_reward":
			lines.append("%s  ·  Follow %d, +1 Energy and draw 1" % [event.source, event.follows])
		elif event.kind == "burst_poison":
			lines.append("Burst %d Poison for %d damage" % [event.stacks, event.amount])
		elif event.kind == "recast":
			lines.append("Recast %s" % event.card)
		elif event.kind == "alchemy":
			lines.append(str(event.text))
		elif event.kind == "wax":
			lines.append("%s  ·  Wax %d on %d Omen%s" % [event.source, event.amount, event.omens, "" if event.omens == 1 else "s"])
		elif event.kind == "omen_burn":
			lines.append("Burned %d Omen%s" % [event.omens, "" if event.omens == 1 else "s"])
		elif event.kind == "turn_shard":
			lines.append("%s  ·  Create %d Glass Shard%s" % [event.source, event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "turn_mote":
			lines.append("%s  ·  Create %d Dust Mote%s" % [event.source, event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "mote_blast":
			lines.append("%s  ·  %d damage to all from a Dust Mote" % [event.source, event.amount])
		elif event.kind == "turn_poison":
			lines.append("%s  ·  %d Poison to all" % [event.source, event.amount])
		elif event.kind == "omen_set":
			lines.append("Omen set")
		elif event.kind == "omen_resolve":
			lines.append("Last queued Omen unsealed" if event.get("latest", false) else (
				"Omen unsealed" if event.unsealed else "Omen released"))
		elif event.kind == "hasten":
			lines.append("%d Far Omen%s will arrive at the next dawn" % [event.amount, "" if event.amount == 1 else "s"])
		elif event.kind == "far_guard":
			lines.append("%s  ·  +%d Block for waiting Omens" % [event.source, event.amount])
		elif event.kind == "far_strength":
			lines.append("%s  ·  +%d Strength from a Far Omen" % [event.source, event.amount])
		elif event.kind == "omen_rechart":
			lines.append("Newest Omen moved to front")
		elif event.kind == "omen_echo":
			lines.append("First Omen copied")
		elif event.kind == "dawn_echo":
			lines.append("%s  ·  Omen repeats" % event.source)
		elif event.kind == "unseal_blast":
			lines.append("%s  ·  %d damage to all after Unseal" % [event.source, event.amount])
		elif event.kind == "status" and event.amount > 0:
			if event.key in ["poison", "weak", "vulnerable", "scorch"]:
				lines.append("Applied %d %s to %s" % [event.amount, str(event.key).capitalize(), event.actor])
			else:
				lines.append("%s gained %d %s" % [event.actor, event.amount, str(event.key).capitalize()])
	event_label.text = "  •  ".join(lines.slice(maxi(0, lines.size() - 4)))

func _potion_target_hint(potion: Dictionary, enemy: Dictionary, removed_block: int) -> String:
	var pieces: Array[String] = []
	for effect in rules.potion_definitions[potion.id].effects:
		match effect.kind:
			"strip_block":
				pieces.append("-%d Block" % removed_block)
			"status":
				if effect.target == "enemy":
					pieces.append("+%d %s" % [effect.amount, str(effect.status).capitalize()])
			"heal":
				pieces.append("you heal %d" % effect.amount)
	if enemy.intent.kind == "charged_attack" and enemy.block > 0 and removed_block >= enemy.block:
		pieces.append("Interrupts guard")
	return "%s → %s" % [potion.name, ", ".join(pieces)]

func _render_omens(current: Dictionary) -> void:
	omen_label.visible = current.has("omens")
	if not omen_label.visible:
		return
	var entries: Array[String] = []
	for index in range(current.omens.size()):
		var omen: Dictionary = current.omens[index]
		var text := effect_text(omen.effects, card_definitions, true).replace("\n", " · ")
		if omen.target >= 0:
			var enemy: Dictionary = current.enemies[omen.target]
			text += " · %s%s" % [enemy.name, " (defeated)" if enemy.hp <= 0 else ""]
		if omen.get("wait", 0) > 0:
			text += " · in 2 dawns"
		entries.append("%d. %s" % [index + 1, text])
	omen_label.text = "OMENS  —" if entries.is_empty() else "OMENS  %d\n%s" % [entries.size(), entries[0]]
	omen_label.tooltip_text = "Omens resolve in listed order at the start of your next turn. Unseal resolves the first Omen now."
	if current.omens.any(func(omen): return omen.get("wait", 0) > 0):
		omen_label.tooltip_text += "\nAn Omen marked 2 dawns stays queued through the next one, behind the others."
	omen_label.tooltip_text += "\nOmens resolved this turn: %d." % current.omens_kept
	if not entries.is_empty():
		omen_label.tooltip_text += "\n\n" + "\n".join(entries)
	omen_label.accessibility_name = omen_label.tooltip_text
	stage.set_hero_omens(entries.size())

func _intent_panel(enemy: Dictionary, intent_text: String) -> Button:
	var imminent: bool = enemy.intent != null and enemy.intent.kind in CombatRules.ATTACK_MOVES \
		and not enemy.intent.get("braced", false) and not enemy.intent.get("answered", false)
	var accent := Color("#dd9a71") if imminent else Color("#aab9cc")
	var border := accent.darkened(0.40)
	var panel := _button("", Color("#232836"), border)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(185, 108)
	panel.disabled = enemy.hp <= 0
	panel.accessibility_name = "%s. %d health. %s" % [enemy.name, enemy.hp, intent_text]
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 14
	stack.offset_right = -14
	stack.offset_top = 6
	stack.offset_bottom = -6
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	var heading_text := "%s   ·   %d/%d HP   ·   %d Block" % [enemy.name, enemy.hp, enemy.maxHp, enemy.block]
	if enemy.get("mantle", 0) > 0:
		heading_text += "   ·   %d Mantle" % enemy.mantle
		panel.tooltip_text = "Each attack hit that leaves the Slagwright standing sheds one Mantle and gives you 1 Scorch. Slag Cast hits harder for each Mantle left."
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("vigil"):
		heading_text += "   ·   Vigil %d" % enemy.vigil
		panel.tooltip_text = "When you end your turn, it gains %d Strength for each Energy you left unspent." % enemy.vigil
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("molten"):
		heading_text += "   ·   Molten core %s" % ("spent" if enemy.molten_spent else "%d/%d" % [enemy.molten, enemy.molten_strength])
		panel.tooltip_text = "When first brought to half HP or less, it gains %d Block and %d Strength." % [enemy.molten, enemy.molten_strength]
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("moorings"):
		heading_text += "   ·   Moorings %d (%d left)" % [enemy.moorings, maxi(0, enemy.moorings - enemy.moored_taken)]
		panel.tooltip_text = "It loses at most %d HP between the start of one of your turns and the next." % enemy.moorings
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("censer"):
		heading_text += "   ·   Censer %d" % enemy.censer
		panel.tooltip_text = "Whenever you play a Skill, it gains %d Block." % enemy.censer
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("reflux"):
		heading_text += "   ·   Reflux %d" % enemy.reflux
		panel.tooltip_text = "Whenever it gains Weak, Vulnerable, Poison or Scorch, you gain up to %d of the same." % enemy.reflux
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("accrete"):
		heading_text += "   ·   Accrete %d" % enemy.accrete
		panel.tooltip_text = "Each hit of yours under %d damage that it survives leaves it %d more Block, even one its Block absorbs." % [enemy.accrete_under, enemy.accrete]
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("clock"):
		heading_text += "   ·   Hour %d/%d" % [enemy.hour, enemy.clock]
		panel.tooltip_text = "Each card you play advances the hour. At %d it strikes Midnight for %d damage at once, then starts over." % [enemy.clock, enemy.midnight]
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("stoke"):
		heading_text += "   ·   Stoke %d%s" % [enemy.stoke, " (struck)" if enemy.struck else ""]
		panel.tooltip_text = "If you deal it no damage this turn, it heals %d at the start of its turn. Damage into Block counts." % enemy.stoke
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("grief"):
		heading_text += "   ·   Grief %d" % enemy.grief
		panel.tooltip_text = "Whenever another enemy dies, it gains %d Strength." % enemy.grief
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("burst"):
		heading_text += "   ·   Bursts %d" % enemy.burst
		panel.tooltip_text = "When it dies it bursts for %d damage against you. Block absorbs the burst; Vulnerable does not increase it." % enemy.burst
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.has("shell"):
		heading_text += "   ·   Shell %d" % enemy.shell
		panel.tooltip_text = "Each direct hit deals at most %d damage to it. Poison and Scorch bypass the Shell." % enemy.shell
		panel.accessibility_name += " " + panel.tooltip_text
	if enemy.get("glaze", {}).get("layers", 0) > 0:
		heading_text += "   ·   %d Glaze" % enemy.glaze.layers
		panel.tooltip_text = ((panel.tooltip_text + " ") if enemy.has("shell") else "") + "Each direct hit uses one Glaze layer, which absorbs up to %d damage. Poison bypasses it." % enemy.glaze.absorb
		panel.accessibility_name += " " + panel.tooltip_text
	var heading := _label(heading_text, 17, Color("#f7e4c9"))
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(heading)
	var meter := _health_bar(accent)
	meter.max_value = enemy.maxHp
	meter.value = enemy.hp
	stack.add_child(meter)
	var statuses := _status_text(enemy.status)
	if enemy.status.scorch > 0 and not rules._power_effects(combat, "scorch_hold").is_empty():
		statuses = statuses.replace("Scorch %d" % enemy.status.scorch, "Scorch %d (held)" % enemy.status.scorch)
	if enemy.status.vulnerable > 0 and not rules._power_effects(combat, "vulnerable_hold").is_empty():
		statuses = statuses.replace("Vulnerable %d" % enemy.status.vulnerable, "Vulnerable %d (held)" % enemy.status.vulnerable)
	var intent := _label(intent_text + statuses, 17, accent)
	intent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(intent)
	var fit_content := func():
		panel.custom_minimum_size.y = maxf(108.0, stack.get_combined_minimum_size().y + 12.0)
	stack.minimum_size_changed.connect(fit_content)
	fit_content.call()
	return panel

func _render_hand(current: Dictionary) -> void:
	var horizontal_offset := hand_scroll.scroll_horizontal
	var previous_focus := hand_row.get_viewport().gui_get_focus_owner()
	var focused_uid: int = previous_focus.get_meta("card_uid", -1) if is_instance_valid(previous_focus) else -1
	_clear(hand_row)
	for card in current.hand:
		var playable: bool = not card.get("unplayable", false) and card.cost <= current.energy and current.result == null
		var button := CombatCard.new()
		var previous_type: String = current.get("last_card_type", "")
		var ready := ""
		if _temper_ready(card.effects, current.player.get("heat", 0)):
			ready = "Temper"
		elif current.player.get("heat", -1) == 0 and card.effects.any(func(effect): return effect.kind == "cold"):
			ready = "Cold"
		elif current.player.has("heat") and _heat_condition_ready(card.effects, int(current.player.heat), "brim"):
			ready = "Brimming"
		elif _poison_condition_ready(card.effects, current.enemies):
			ready = "Festering"
		elif current.has("turn_plays") and card.effects.any(func(effect): return effect.kind == "peal" and int(current.turn_plays) + 1 >= effect.amount):
			ready = "Pealing"
		elif current.has("omens") and _omen_condition_ready(card.effects, current.omens.size()):
			ready = "Aligned"
		elif _block_condition_ready(card.effects, int(current.player.block), int(current.player.status.get("dexterity", 0))):
			ready = "Annealed"
		elif current.get("kept", 0) > 0 and card.effects.any(func(effect): return effect.kind == "kept"):
			ready = "Kept"
		elif CombatRules.any_scorched(current.enemies) and card.effects.any(func(effect): return effect.kind == "alight"):
			ready = "Alight"
		elif CombatRules.any_vulnerable(current.enemies) and card.effects.any(func(effect): return effect.kind == "cracked"):
			ready = "Cracked"
		# These look at their own target, so the tag waits until every target would get the bonus.
		elif card.effects.any(func(effect): return effect.kind == "attack_fault") \
				and current.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.vulnerable > 0):
			ready = "Cracked"
		elif CombatRules.any_weak(current.enemies) and card.effects.any(func(effect): return effect.kind == "dimmed"):
			ready = "Dimmed"
		elif current.get("omens_kept", 0) > 0 and card.effects.any(func(effect): return effect.kind == "fulfilled"):
			ready = "Fulfilled"
		elif card.get("held", 0) > 0 and (card.effects.any(func(effect): return effect.kind in CombatRules.HELD_EFFECTS) or current.has("held_guard")):
			ready = "Held"
		elif card.effects.any(func(effect): return effect.kind == "follow" and CombatRules.follow_ready(effect.after, previous_type)):
			ready = "Follow"
		elif current.has("turn_types") and card.effects.any(func(effect): return effect.kind == "pattern" and CombatRules.pattern_ready(effect.order, current.turn_types)):
			ready = "Pattern"
		elif not current.get("omens", []).is_empty() and card.effects.any(func(effect): return effect.kind in ["unseal", "unseal_latest", "unseal_all"]):
			ready = "Unseal"
		elif not current.get("omens", []).is_empty() and card.effects.any(func(effect): return effect.kind == "echo_omen"):
			ready = "Copy"
		var has_bonus: bool = card.effects.any(func(effect): return effect.kind in ["temper", "follow", "omen", "cold", "alight", "dimmed", "fulfilled", "kept", "cracked", "brim", "fester", "peal", "aligned", "annealed", "pattern"])
		button.configure(card, effect_text(held_effects(card), card_definitions, has_bonus), playable, card.uid == selected_uid,
			reduced_motion.button_pressed, ready)
		button.set_meta("card_uid", card.uid)
		if card.uid != selected_uid:
			button.tooltip_text = _card_tooltip(card)
			if current.get("scorch_hold", false):
				button.tooltip_text = button.tooltip_text.replace("through Block, then falls by 1.", "through Block. Everlit Kiln keeps it from falling.")
			if card.get("return_candidate", "") != "":
				button.tooltip_text = "Can return now: %s\n" % card.return_candidate + button.tooltip_text
			if card.get("exhaust_candidate", "") != "":
				button.tooltip_text = "Can exhaust now: %s\n" % card.exhaust_candidate + button.tooltip_text
			if card.get("exhaust", false) and current.get("exhaust_strength", 0) > 0:
				button.tooltip_text = "Tempered Bearing ready: +%d Strength after play.\n" % [
					current.exhaust_strength] + button.tooltip_text
			if current.get("break_guard", 0) > 0 and card.target and current.enemies.any(func(enemy): return enemy.hp > 0 and enemy.block > 0):
				button.tooltip_text = "Breaker's Rhythm ready: +%d Block if this breaks Block.\n" % [
					current.break_guard] + button.tooltip_text
			if card.get("held", 0) > 0 and current.has("held_guard"):
				button.tooltip_text = "Long Watch ready: +%d Block after play.\n" % current.held_guard + button.tooltip_text
			if current.get("fault_guard", 0) > 0 and _applies_status(card.effects, "vulnerable"):
				button.tooltip_text = "Rubble Wall ready: +%d Block if this applies Vulnerable.\n" % current.fault_guard + button.tooltip_text
			if current.get("weak_guard", 0) > 0 and _applies_status(card.effects, "weak"):
				button.tooltip_text = "Dust Cloak ready: +%d Block if this applies Weak.\n" % current.weak_guard + button.tooltip_text
			if ready == "Follow" and current.get("follow_guard", 0) > 0:
				button.tooltip_text = "Silken Rhythm ready: +%d Block after play.\n" % [
					current.follow_guard] + button.tooltip_text
			if ready == "Temper" and (current.has("temper_guard") or current.has("temper_blast")):
				var answers: Array[String] = []
				if current.has("temper_guard"):
					answers.append("+%d Block" % current.temper_guard)
				for spark in current.get("temper_blast", []):
					answers.append("%d damage to all" % spark)
				button.tooltip_text = "Powers after Temper: %s.\n" % ", ".join(answers) + button.tooltip_text
			if ready == "Unseal" and current.has("omen_ward"):
				button.tooltip_text = "Dawnkeeper: +%d Block for each Omen this resolves.\n" % current.omen_ward + button.tooltip_text
			if ready == "Unseal" and current.has("unseal_blast"):
				var bursts: Array = current.unseal_blast.map(func(hit): return "%d damage to all" % hit)
				button.tooltip_text = "Powers after each Unseal: %s.\n" % ", ".join(bursts) + button.tooltip_text
			if card.card == CombatRules.MOTE and current.has("mote_blast"):
				button.tooltip_text = "Glittering Dust: %s.\n" % ", ".join(current.mote_blast.map(
					func(hit): return "%d damage to all" % hit)) + button.tooltip_text
			for effect in card.effects:
				if effect.kind in ["attack_motes", "area_motes", "block_motes"]:
					button.tooltip_text = "Dust Motes played this fight: %d. Bonus now: +%d %s.\n" % [
						current.motes_played, CombatRules.exhaust_bonus(effect, current.motes_played),
						"Block" if effect.kind == "block_motes" else "damage"] + button.tooltip_text
				if effect.kind == "block_omens":
					var pending: int = current.get("omens", []).size()
					button.tooltip_text = "%d queued Omens: +%d Block now.\n" % [
						pending, mini(effect.limit, effect.bonus * pending)] + button.tooltip_text
				elif effect.kind == "attack_exhaust":
					button.tooltip_text = "Cards in Exhaust: %d. Bonus now: +%d damage.\n" % [
						current.counts.exhaust, CombatRules.exhaust_bonus(effect, current.counts.exhaust)] + button.tooltip_text
				elif effect.kind == "attack_heavy":
					button.tooltip_text = "Your Strength adds %d damage now.\n" % [
						current.player.status.strength * effect.bonus] + button.tooltip_text
				elif effect.kind == "smelt":
					var scraps: int = current.hand.filter(func(other): return other.card == CombatRules.SPLINTER).size()
					button.tooltip_text = "Copper Splinters in hand: %d, for +%d Block.\n" % [
						scraps, scraps * effect.amount] + button.tooltip_text
				elif effect.kind in CombatRules.HELD_EFFECTS:
					var held: int = card.get("held", 0)
					button.tooltip_text = "Turns held: %d. Bonus now: +%d %s.\n" % [held, CombatRules.held_bonus(effect, held),
						"Block" if effect.kind == "block_held" else "damage"] + button.tooltip_text
				elif effect.kind == "attack_fulfilled":
					button.tooltip_text = "Omens resolved this turn: %d. Bonus now: +%d damage.\n" % [
						current.omens_kept, CombatRules.omen_bonus(effect, current.omens_kept)] + button.tooltip_text
				elif effect.kind in ["attack_omens", "area_omens"]:
					var waiting: int = current.get("omens", []).size()
					button.tooltip_text = "Omens waiting: %d. Bonus now: +%d damage.\n" % [
						waiting, CombatRules.omen_bonus(effect, waiting)] + button.tooltip_text
				elif effect.kind == "area_energy":
					var extra: int = mini(effect.limit, maxi(0, current.energy - card.cost))
					button.tooltip_text = "At current Energy: spend %d extra for +%d damage to each enemy.\n" % [
						extra, extra * effect.bonus] + button.tooltip_text
				elif effect.kind == "attack_empty_draw":
					var bonus: int = card.get("draw_bonus", 0)
					button.tooltip_text = "Draw pile now: %d cards, +%d damage.\n" % [
						current.counts.draw, bonus] + button.tooltip_text
				elif effect.kind == "block_deep_draw":
					var bonus: int = card.get("draw_bonus", 0)
					button.tooltip_text = "Draw pile now: %d cards, +%d Block before drawing.\n" % [
						current.counts.draw, bonus] + button.tooltip_text
				elif effect.kind in ["attack_thread", "block_thread"]:
					button.tooltip_text = "Follows this turn: %d. Bonus now: +%d.\n" % [
						current.get("follows", 0), current.get("follows", 0) * effect.bonus] + button.tooltip_text
				elif effect.kind == "attack_thread_hits":
					button.tooltip_text = "Follows this turn: %d. Hits now: %d.\n" % [
						current.get("follows", 0), 1 + mini(effect.limit, current.get("follows", 0))] + button.tooltip_text
				elif effect.kind == "attack_heat":
					button.tooltip_text = "Current Heat adds %d damage and stays available.\n" % [
						current.player.get("heat", 0)] + button.tooltip_text
				elif effect.kind == "area_vent":
					button.tooltip_text = "Now: spend %d Heat for +%d damage to each enemy.\n" % [
						current.player.get("heat", 0), current.player.get("heat", 0) * effect.bonus] + button.tooltip_text
				elif effect.kind == "block_heat":
					button.tooltip_text = "Current Heat adds %d Block and stays available.\n" % [
						current.player.get("heat", 0)] + button.tooltip_text
				elif effect.kind == "quench" and effect.get("draw_at", 0) > 0:
					var spend: int = mini(effect.amount, current.player.get("heat", 0))
					var draw_hint := "Draw needs %d+ Heat spent." % effect.draw_at
					if spend >= effect.draw_at:
						draw_hint = "Draw 1 after Block." if current.counts.draw + current.counts.discard > 0 \
							else "No card available to draw."
					button.tooltip_text = "Now: spend %d Heat, +%d Block.\n%s\n" % [
						spend, spend * Characters.QUENCH_BLOCK_PER_HEAT, draw_hint] + button.tooltip_text
			if not ready.is_empty():
				button.tooltip_text = "%s ready\n" % ready + button.tooltip_text
			if card.get("unplayable", false):
				button.tooltip_text = "Unplayable status or curse.\n" + button.tooltip_text
			elif card.cost > current.energy:
				button.tooltip_text = "Insufficient energy.\n" + button.tooltip_text
		button.pressed.connect(_on_card_pressed.bind(card.uid))
		button.set_drag_forwarding(_drag_card.bind(button, card), Callable(), Callable())
		hand_row.add_child(button)
		if card.uid == focused_uid and playable:
			button.grab_focus()
	hand_scroll.set_deferred("scroll_horizontal", horizontal_offset)

func _applies_status(effects: Array, status: String) -> bool:
	for effect in effects:
		if (effect.get("status", "") == status and effect.get("target", "enemy") == "enemy") \
				or (effect.has("effects") and _applies_status(effect.effects, status)):
			return true
	return false

func _temper_ready(effects: Array, heat: int) -> bool:
	return _heat_condition_ready(effects, heat, "temper")

# Walks earlier Heat gains in the card so the badge matches the moment the rules check.
# The badge cannot know the target, so a targeted Poison is assumed to land on
# the enemy that already has the most. In a one-enemy fight that is exact.
func _poison_condition_ready(effects: Array, enemies: Array) -> bool:
	if not enemies.any(func(enemy): return enemy.hp > 0):
		return false
	var most := CombatRules.most_poison(enemies)
	for effect in effects:
		if effect.get("status", "") == "poison" and effect.kind in ["status", "area_status"] and effect.get("target", "enemy") == "enemy":
			most += int(effect.amount)
		elif effect.kind == "fester" and most >= effect.amount:
			return true
	return false

# Adds Block the card gives before its Annealed check, as the rules do.
func _block_condition_ready(effects: Array, block: int, dexterity: int) -> bool:
	for effect in effects:
		if effect.kind == "block":
			block += maxi(0, int(effect.amount) + dexterity)
		elif effect.kind == "annealed" and block >= effect.amount:
			return true
	return false

# Counts Omens the card sets before its Aligned check, as the rules do.
func _omen_condition_ready(effects: Array, waiting: int) -> bool:
	for effect in effects:
		if effect.kind == "omen":
			waiting += 1
		elif effect.kind == "echo_omen" and waiting > 0:
			waiting += 1
		elif effect.kind in ["unseal", "unseal_latest"]:
			waiting = maxi(0, waiting - 1)
		elif effect.kind == "unseal_all":
			waiting = 0
		elif effect.kind == "aligned" and waiting >= effect.amount:
			return true
	return false

func _heat_condition_ready(effects: Array, heat: int, kind: String) -> bool:
	for effect in effects:
		if effect.kind == "heat":
			heat = mini(Characters.HEAT_LIMIT, heat + int(effect.amount))
		elif effect.kind == "double_heat":
			heat = mini(Characters.HEAT_LIMIT, heat * 2)
		elif effect.kind == kind and heat >= effect.amount:
			return true
	return false

func _intent_text(intent: Variant, omens: Array, actor_name := "") -> String:
	if intent == null:
		return "Defeated"
	if intent.kind == "muster":
		if intent.raises != "":
			return "Muster  ·  Raises the %s at full HP and gains %d Block." % [intent.raises, intent.amount]
		return "Muster  ·  Gains %d Block. Any crewman who falls first will be raised." % intent.amount
	if intent.kind == "lull":
		return "Lull  ·  You draw %d fewer %s next turn." % [intent.amount, "card" if int(intent.amount) == 1 else "cards"]
	if intent.kind == "pack":
		var others: String = "1 other Hound" if int(intent.pack) == 1 else "%d other Hounds" % int(intent.pack)
		return "Pack Bite  ·  %d damage with %s standing. Alone it would deal %d." % [intent.amount, others, intent.lone_amount]
	if intent.has("mimic"):
		var now: String = {"attack": "%d damage" % intent.amount, "block": "gain %d Block" % intent.amount,
			"strength": "gain %d Strength" % intent.amount, "weak": "apply %d Weak" % intent.amount}[intent.kind]
		var copied: String = "your last %s" % str(intent.mimic).capitalize() if intent.mimic != "" else "nothing yet"
		return "Mimic  ·  Copying %s: %s. It copies the last card you play this turn: Attack %d damage, Skill %d Block, Power %d Strength, none %d Weak." % [
			copied, now, intent.mimic_attack, intent.mimic_block, intent.mimic_strength, intent.mimic_weak]
	if actor_name == Campaign.LOCKWARDEN_NAME:
		if intent.kind == "block":
			return "Close the Gate  ·  Gain %d Block." % intent.amount
		if intent.kind == "attack":
			return "Double Ram  ·  %d × %d damage." % [intent.amount, intent.hits]
	match intent.kind:
		"brace":
			return "Brace  ·  Gain %d Block. Double Toll follows next turn." % intent.amount
		"charged_attack":
			return "Double Toll  ·  %d × %d damage. Break its Block to interrupt." % [intent.amount, intent.get("hits", 1)]
		"backpressure":
			return "Backpressure  ·  %d damage. Attack cards add %d base damage (%d/%d)." % [
				intent.amount, intent.step, intent.charges, intent.limit]
		"aftertone":
			return "Aftertone  ·  %d damage. Cards left in hand add %d base damage each (%d/%d)." % [
				intent.amount, intent.step, intent.charges, intent.limit]
		"sounding":
			if intent.linked:
				return "Sounding  ·  %d damage. Destroy %s to reduce it to %d." % [
					intent.amount, intent.anchor_name, intent.unlinked_amount]
			return "Sounding  ·  %d damage. The anchor link is broken." % intent.amount
		"undertow":
			return "Undertow  ·  %d damage\n%d without Block  ·  +%d base from Block (max %d)" % [
				intent.amount, intent.base_damage, intent.bonus, intent.limit]
		"pour_mantle":
			return "Pour Mantle  ·  Gain %d Block and %d Mantle.\nEach hit you land sheds 1 and burns you for 1 Scorch." % [intent.amount, intent.mantle]
		"slag_cast":
			if intent.mantle == 0:
				return "Slag Cast  ·  %d damage. No Mantle remains." % intent.amount
			return "Slag Cast  ·  %d damage. Each shed Mantle removes %d.\n%d with no Mantle." % [
				intent.amount, intent.amount - intent.damage_by_mantle[intent.mantle - 1], intent.damage_by_mantle[0]]
		"pilfer":
			if intent.taken > 0:
				return "Pilfer  ·  Takes %d of your Block before the others strike, and keeps it as its own Block." % intent.taken
			return "Pilfer  ·  Takes up to %d of your Block before the others strike (none now)." % intent.amount
		"fuse":
			# The blast lands in the enemy phase after the player's next turn when one tick remains.
			var when: String = "next turn" if intent.amount == 1 else "in %d turns" % intent.amount
			return "Fuse  ·  Explodes %s for %d damage, destroying itself. Defeat it first to stop the blast." % [
				when, intent.blast]
		"detonate":
			return "Detonate  ·  %d damage. The blast destroys the bomb." % intent.amount
		"leech":
			if intent.heal > 0:
				return "Leech  ·  %d damage. Heals %d HP from damage that gets through your Block." % [intent.amount, intent.heal]
			return "Leech  ·  %d damage. Heals by damage that gets through your Block (none now)." % intent.amount
		"requiem":
			if intent.silenced:
				return "Requiem  ·  Silenced. It will not strike this turn."
			return "Requiem  ·  %d damage. Deal %d damage to her this turn to silence it (%d/%d)." % [
				intent.amount, intent.silence, intent.lost, intent.silence]
		"echo":
			if intent.echoing:
				return "Echo  ·  %d damage. Repeats one hit of the %s's attack.
Defeat the %s first and it strikes for %d." % [
					intent.amount, intent.source_name, intent.source_name, intent.fallback]
			return "Echo  ·  %d damage. Nothing to repeat this turn." % intent.amount
		"hot_rivet":
			return "Hot Rivet  ·  %d damage. Scorch equals HP lost (max %d).\n%d Scorch at current Block." % [
				intent.amount, intent.cap, intent.scorch]
		"draft_guard":
			if intent.spent == 0:
				return "Draw Draft  ·  No Scorch to draw."
			var receiver := "each" if intent.recipients.size() > 1 else "itself"
			return "Draw Draft  ·  Spend %d of your Scorch.\nGive %d Block to %s." % [intent.spent, intent.amount, receiver]
		"gatefall":
			if intent.gate_hp == 0:
				return "Gatefall  ·  Damage over time defeats the Lockwarden before it strikes."
			if intent.sealed_thresholds.is_empty():
				return "Gatefall  ·  %d damage. It strikes without either seal." % intent.amount
			var next_seal: int = intent.sealed_thresholds[0]
			var weaker_hit: int = intent.damage_by_seals[intent.sealed_thresholds.size() - 1]
			return "Gatefall  ·  %d damage. Bring it to %d HP to cut the strike to %d." % [intent.amount, next_seal, weaker_hit]
		"return_stroke":
			if intent.braced:
				return "Return Stroke  ·  Braced. Engine recoils for %d HP." % intent.recoil
			return "Return Stroke  ·  %d damage. Reach %d Block to send %d damage back." % [
				intent.amount, intent.threshold, intent.recoil]
		"recover":
			return "Interrupted  ·  No attack this turn"
		"sear":
			return "Scorch %d  ·  Lose HP at turn start, then Scorch falls by 1." % intent.amount
		"ward_ally":
			var ward_name := "Fen Ward" if actor_name == Campaign.SILT_LANTERN_NAME else "Thread Ward"
			if intent.has("recipient"):
				return "%s  ·  Give %s %d Block." % [ward_name, intent.recipient, intent.amount]
			return "%s  ·  Gain %d Block." % [ward_name, intent.amount]
		"refire":
			return "Refire  ·  Set %d Glaze layers. Each absorbs up to %d from one hit." % [intent.amount, intent.absorb]
		"spill":
			return "Spill  ·  Put %d %s on top of your draw pile." % [intent.amount, intent.card_name]
		"verdict":
			if intent.answered:
				return "Verdict satisfied  ·  The Witness gains %d Block." % intent.guard
			var missing := "an Attack and a Skill"
			match intent.evidence:
				1: missing = "a Skill"
				2: missing = "an Attack"
			return "Verdict  ·  %d damage. Play %s to make the Witness guard for %d Block." % [
				intent.amount, missing, intent.guard]
		"siphon":
			if intent.has("reserve"):
				var omen_energy := 0
				for omen in omens:
					for effect in omen.effects:
						if effect.kind == "energy":
							omen_energy += int(effect.amount)
				if omen_energy > 0:
					return "Siphon  ·  Next turn %d Energy (+%d from Omens). Keep 1 unspent to reduce the drain." % [
						int(intent.next_energy) + omen_energy, omen_energy]
				return "Siphon  ·  Start next turn with %d Energy. Keep 1 unspent to reduce the drain." % intent.next_energy
			return "Siphon  ·  Start next turn with %d less Energy." % mini(CombatRules.MAX_SIPHON, intent.amount)
	var value := "%s  ·  %d" % [str(intent.kind).capitalize(), intent.amount]
	if intent.has("hits"):
		value += " × %d" % intent.hits
	return value

func _animate_feedback(events: Array) -> void:
	if feedback_tween != null and feedback_tween.is_valid():
		feedback_tween.kill()
	hero_panel.modulate = Color.WHITE
	if reduced_motion.button_pressed:
		return
	var tints := {}
	for event in events:
		var panel: Control
		var tint := Color("#ffc0ab")
		if event.kind == "damage":
			panel = hero_panel if event.target == -1 else enemy_row.get_child(event.target)
			if event.amount == 0:
				tint = Color("#b3d9f5")
		elif event.kind == "guard_break":
			panel = enemy_row.get_child(event.target)
			tint = Color("#ffffff") * 1.25
			tint.a = 1.0
		elif event.kind == "siphon" and event.amount > 0:
			panel = hero_panel
			tint = Color("#d9aeff")
		elif event.kind == "quench" and event.amount > 0:
			panel = hero_panel
			tint = Color("#9ce7df")
		elif event.kind == "quench_draw" and event.amount > 0:
			panel = hero_panel
			tint = Color("#b9e8f0")
		elif event.kind == "banked_heat" and event.amount > 0:
			panel = hero_panel
			tint = Color("#f1bd94")
		elif event.kind == "opening_heat" and event.amount > 0:
			panel = hero_panel
			tint = Color("#eab98c")
		elif event.kind == "temper_guard" and event.amount > 0:
			panel = hero_panel
			tint = Color("#9ce7df")
		elif event.kind == "vent":
			panel = hero_panel
			tint = Color("#f1bd94")
		elif event.kind == "follow_guard" and event.amount > 0:
			panel = hero_panel
			tint = Color("#c6b2e5")
		elif event.kind in ["queued_guard", "omen_guard", "break_guard", "weak_guard", "omen_ward", "held_guard", "far_guard", "fault_guard"] and event.amount > 0:
			panel = hero_panel
			tint = Color("#bfc1ee")
		elif event.kind == "omen_resolve" and event.get("latest", false):
			panel = hero_panel
			tint = Color("#e0c8f0")
		elif event.kind == "poison_copy" and event.amount > 0:
			for index in range(mini(enemy_row.get_child_count(), combat.enemies.size())):
				if index != event.target and combat.enemies[index].hp > 0:
					tints[enemy_row.get_child(index)] = Color("#b8dda7")
			continue
		elif event.kind == "retain_guard" and event.amount > 0:
			panel = hero_panel
			tint = Color("#ebd894")
		elif event.kind == "energy_burst" and event.amount > 0:
			panel = hero_panel
			tint = Color("#aad7f4")
		elif event.kind == "undertow_strike":
			panel = enemy_row.get_child(0)
			tint = Color("#e9c18a") if event.bonus > 0 else Color("#8ddbe7")
		elif event.kind == "return_discard" or (event.kind == "exhaust_guard" and event.amount > 0):
			panel = hero_panel
			tint = Color("#e4c7f4")
		elif event.kind == "draw_bonus" and event.amount > 0:
			panel = hero_panel
			tint = Color("#f4d9a2")
		elif event.kind == "relic" and GUILD_RELIC_FEEDBACK.has(event.id):
			panel = hero_panel
			tint = Color("#d6d9a6") if event.id in ["routStandard", "thirdBell"] else Color("#b7d9eb")
		elif event.kind in ["breach_bonus", "exhaust_basic", "exhaust_strength"]:
			panel = hero_panel
			tint = Color("#f0c99d")
		else:
			continue
		tints[panel] = tint
	if tints.is_empty():
		return
	feedback_tween = create_tween().set_parallel()
	for panel in tints:
		panel.modulate = tints[panel]
		feedback_tween.tween_property(panel, "modulate", Color.WHITE, 0.22)

func _status_text(statuses: Dictionary) -> String:
	var parts: Array[String] = []
	for key in statuses:
		var amount: int = statuses[key]
		if amount != 0:
			parts.append("%s %d" % [str(key).capitalize(), amount])
	return "\n" + ", ".join(parts) if not parts.is_empty() else ""

func _effect_text(effects: Array) -> String:
	return effect_text(effects, card_definitions)

static func effect_text(effects: Array, definitions: Dictionary, compact := false) -> String:
	var parts: Array[String] = []
	for effect in effects:
		var kind: String = effect.kind
		var amount: int = effect.get("amount", 0)
		match kind:
			"attack":
				var hits: int = effect.get("hits", 1)
				parts.append("Deal %d damage" % amount if hits == 1 else "Deal %d × %d" % [amount, hits])
			"attack_guard":
				parts.append("Deal %d. +%d vs Block" % [amount, effect.bonus])
			"attack_poison":
				parts.append("Deal %d damage\n+1 per Poison%s (max %d)" % [
					amount, "" if compact else " on target", effect.bonus])
			"attack_own_block":
				parts.append("Deal %d damage\n+1 per 2 of your Block (max +%d)" % [amount, effect.bonus])
			"attack_empty_draw":
				parts.append("Deal %d damage\n+%d if draw pile empty" % [amount, effect.bonus])
			"copy_poison":
				parts.append("Spread up to %d Poison" % amount)
			"pattern":
				var woven := effect_text(effect.effects, definitions, compact)
				var order := " → ".join(effect.order.map(func(kind): return "Any" if kind == "any" else str(kind).capitalize()))
				parts.append(("Pattern %s: %s" if compact else "Pattern %s:\n%s") % [order, woven.replace("\n", " · ") if compact else woven])
			"pupate":
				var when := "1 turn" if amount == 1 else "%d turns" % amount
				var repeated := "Pupate (%s)" % when
				if not parts.is_empty() and parts[-1].ends_with("(%s)" % when) and parts[-1].begins_with("Pupate"):
					var count := 2 if parts[-1] == repeated else int(parts[-1].get_slice(" ", 1)) + 1
					parts[-1] = "Pupate %d cards (%s)" % [count, when]
				else:
					parts.append(repeated)
			"attack_plays":
				parts.append("Deal %d damage\n+%d per other card played this turn" % [amount, effect.bonus])
			"block_plays":
				parts.append("Gain %d Block\n+%d per other card played this turn" % [amount, effect.bonus])
			"attack_patterns":
				parts.append("Deal %d damage\n+%d per Pattern this turn" % [amount, effect.bonus])
			"block_patterns":
				parts.append("Gain %d Block\n+%d per Pattern this turn" % [amount, effect.bonus])
			"attack_emerged":
				parts.append("Deal %d damage\n+%d per card emerged this fight" % [amount, effect.bonus])
			"attack_rot":
				parts.append("Deal %d damage\n+%s" % [amount, "the target's Poison" if effect.bonus == 1 else "%d per Poison on target" % effect.bonus])
			"on_pattern":
				parts.append("When you complete a Pattern:\n%s" % effect_text(effect.effects, definitions, compact).replace("\n", ", "))
			"wax":
				parts.append("Wax %d" % amount)
			"recast":
				parts.append("Recast" if amount == 1 else "Recast %d" % amount)
			"attack_vuln":
				parts.append("Deal %d%s\n+%d per Vulnerable (max +%d)" % [amount, " × %d" % effect.hits if effect.get("hits", 1) > 1 else " damage", effect.bonus, effect.limit])
			"on_splinter":
				parts.append("Each Splinter:\n%s" % effect_text(effect.effects, definitions, compact).replace("\n", ", "))
			"burn":
				parts.append("Burn all Omens" if amount >= 20 else "Burn %d Omen%s" % [amount, "" if amount == 1 else "s"])
			"attack_burnt":
				parts.append("Deal %d damage\n+%d per Omen burned" % [amount, effect.bonus])
			"area_burnt":
				parts.append("Deal %d to all\n+%d per Omen burned" % [amount, effect.bonus])
			"block_burnt":
				parts.append("Gain %d Block\n+%d per Omen burned" % [amount, effect.bonus])
			"turn_wax":
				parts.append("End of each turn:\nWax %d" % amount)
			"on_burn":
				parts.append("Whenever you burn an Omen:\n%s" % effect_text(effect.effects, definitions, compact).replace("\n", ", "))
			"on_shard":
				parts.append("When you play a Glass Shard:\n%s" % effect_text(effect.effects, definitions, compact).replace("\n", ", "))
			"attack_shards":
				parts.append("Deal %d damage\n+%d per Shard played (max +%d)" % [amount, effect.bonus, effect.limit])
			"area_shards":
				parts.append("Deal %d to all\n+%d per Shard played (max +%d)" % [amount, effect.bonus, effect.limit])
			"block_shards":
				parts.append("Gain %d Block\n+%d per Shard played (max +%d)" % [amount, effect.bonus, effect.limit])
			"turn_shard":
				parts.append("Each later turn:\nCreate %d Glass Shard%s" % [amount, "" if amount == 1 else "s"])
			"kept_heat":
				parts.append("Each turn: +1 Heat\nper %d Block kept" % amount)
			"heat_cap":
				parts.append("Heat cap +%d" % amount)
			"on_emerge":
				parts.append("When a Pupated card returns:\n%s" % effect_text(effect.effects, definitions, compact).replace("\n", ", "))
			"spore_count":
				parts.append("Cards that apply Poison\ncount as any type")
			"blast":
				parts.append("Deal %d to all" % amount)
			"breach_bonus":
				parts.append("If this card breaks Block:\n%s" % effect_text(effect.effects, definitions, true).replace("\n", " · "))
			"area":
				var hits: int = effect.get("hits", 1)
				parts.append("Deal %d to all" % amount if hits == 1 else "Deal %d × %d to all" % [amount, hits])
			"area_energy":
				parts.append("Deal %d to all\nSpend up to %d extra Energy\n+%d per extra Energy" % [
					amount, effect.limit, effect.bonus])
			"area_status":
				parts.append("Apply %d %s to all" % [amount, str(effect.status).capitalize()])
			"block":
				parts.append("Gain %d Block" % amount)
			"attack_thread":
				parts.append("Deal %d damage\n+%d per Follow this turn" % [amount, effect.bonus])
			"block_thread":
				parts.append("Gain %d Block\n+%d per Follow this turn" % [amount, effect.bonus])
			"attack_thread_hits":
				parts.append("Deal %d damage\nHits again per Follow this turn (max %d)" % [amount, effect.limit])
			"burst_poison":
				parts.append("Remove all Poison:\n%d damage per stack" % amount)
			"thread_reward":
				parts.append("Follow %d each turn:\nGain 1 Energy, Draw 1" % amount)
			"turn_poison":
				parts.append("Each later turn:\n%d Poison to all" % amount)
			"attack_heat":
				parts.append("Deal %d damage\n+1 per held Heat" % amount)
			"area_vent":
				parts.append("Spend all Heat\nDeal %d to all\n+%d per Heat spent" % [amount, effect.bonus])
			"double_heat":
				parts.append("Double your Heat")
			"cold":
				var chill := effect_text(effect.effects, definitions, compact)
				parts.append("Cold (no Heat): %s" % chill.replace("\n", ", "))
			"annealed":
				var pane := effect_text(effect.effects, definitions, compact)
				parts.append("Annealed %d: %s" % [amount, pane.replace("\n", ", ")])
			"aligned":
				var sky := effect_text(effect.effects, definitions, compact)
				parts.append("Aligned %d: %s" % [amount, sky.replace("\n", ", ")])
			"peal":
				var ring := effect_text(effect.effects, definitions, compact)
				parts.append("Pealing (card %d+): %s" % [amount, ring.replace("\n", ", ")])
			"fester":
				var rot := effect_text(effect.effects, definitions, compact)
				parts.append("Festering (%d+ Poison): %s" % [amount, rot.replace("\n", ", ")])
			"brim":
				var full := effect_text(effect.effects, definitions, compact)
				parts.append("Brimming (%d+ Heat): %s" % [amount, full.replace("\n", ", ")])
			"fulfilled":
				var kept := effect_text(effect.effects, definitions, compact)
				parts.append("Fulfilled: %s" % kept.replace("\n", ", "))
			"attack_fulfilled":
				parts.append("Deal %d damage\n+%d per Omen resolved this turn (max +%d)" % [amount, effect.bonus, effect.limit])
			"attack_held":
				parts.append("Deal %d damage\n%s" % [amount + CombatRules.held_bonus(effect, effect.get("held", 0)), _held_note(effect)])
			"block_held":
				parts.append("Gain %d Block\n%s" % [amount + CombatRules.held_bonus(effect, effect.get("held", 0)), _held_note(effect)])
			"area_held":
				parts.append("Deal %d to all\n%s" % [amount + CombatRules.held_bonus(effect, effect.get("held", 0)), _held_note(effect)])
			"wind":
				parts.append("Wind %d" % amount)
			"held_guard":
				parts.append("First held card each turn:\n+%d Block" % amount)
			"turn_wind":
				parts.append("Start of turn:\nWind %d" % amount)
			"omen_ward":
				parts.append("Whenever an Omen resolves:\n+%d Block" % amount)
			"cracked":
				parts.append("Cracked: %s" % effect_text(effect.effects, definitions, true).replace("\n", ", "))
			"attack_fault":
				parts.append("Deal %d damage\n+%d if it is Vulnerable" % [amount, effect.bonus])
			"double_vulnerable":
				parts.append("Double Vulnerable")
			"fault_guard":
				parts.append("Once a turn, after you apply Vulnerable:\n+%d Block" % amount)
			"vulnerable_hold":
				parts.append("Enemy Vulnerable no longer fades")
			"dimmed":
				var gloom := effect_text(effect.effects, definitions, compact)
				parts.append("Dimmed (a foe is Weak): %s" % gloom.replace("\n", ", "))
			"weak_guard":
				parts.append("Once a turn, after you apply Weak:\n+%d Block" % amount)
			"attack_drain":
				parts.append("Deal %d damage\nGain Block equal to HP lost" % amount)
			"alight":
				var blaze := effect_text(effect.effects, definitions, compact)
				parts.append("Alight (a foe has Scorch): %s" % blaze.replace("\n", ", "))
			"attack_scorch":
				parts.append("Deal %d damage\n+%d per Scorch on the target" % [amount, effect.bonus])
			"set_block":
				parts.append("Set %d" % amount)
			"turn_set":
				parts.append("Every turn: Set %d" % amount)
			"kept":
				var clear := effect_text(effect.effects, definitions, compact)
				parts.append("Kept Block: %s" % clear.replace("\n", ", "))
			"kept_blast":
				parts.append("When Set keeps Block:\nDeal that much to all\n(max %d)" % amount)
			"attack_shatter":
				parts.append("Lose up to %d Block\nDeal %d damage\n+1 per Block lost" % [effect.limit, amount])
			"scorch_hold":
				parts.append("Enemy Scorch no longer fades")
			"temper_guard":
				parts.append("Once a turn, after you Temper:\nGain %d Block" % amount)
			"temper_blast":
				parts.append("Whenever you Temper:\nDeal %d to all" % amount)
			"block_heat":
				parts.append("Gain %d Block\n+1 per held Heat" % amount)
			"attack_exhaust":
				parts.append("Deal %d damage\n+%d per Exhausted card (max +%d)" % [amount, effect.bonus, effect.limit])
			"attack_heavy":
				parts.append("Deal %d damage\nStrength counts %d times" % [amount, effect.bonus])
			"smelt":
				parts.append("Exhaust Splinters in hand\n+%d Block for each" % amount)
			"attack_motes":
				parts.append("Deal %d damage\n+%d per Mote played (max +%d)" % [amount, effect.bonus, effect.limit])
			"area_motes":
				parts.append("Deal %d to all\n+%d per Mote played (max +%d)" % [amount, effect.bonus, effect.limit])
			"block_motes":
				parts.append("Gain %d Block\n+%d per Mote played (max +%d)" % [amount, effect.bonus, effect.limit])
			"turn_mote":
				parts.append("Each later turn:\nCreate %d Dust Mote%s" % [amount, "" if amount == 1 else "s"])
			"mote_blast":
				parts.append("When you play a Mote:\n%d damage to all" % amount)
			"turn_splinter":
				parts.append("Each later turn:\nCreate %d Copper Splinter%s" % [amount, "" if amount == 1 else "s"])
			"splinter_power":
				parts.append("Copper Splinters deal %d more" % amount)
			"break_guard":
				parts.append("First break each turn:\n+%d Block" % amount)
			"attack_omens":
				parts.append("Deal %d damage\n+%d per Omen (max +%d)" % [amount, effect.bonus, effect.limit])
			"area_omens":
				parts.append("Deal %d to all\n+%d per Omen (max +%d)" % [amount, effect.bonus, effect.limit])
			"echo_omen":
				parts.append("Copy front Omen to back")
			"unseal_all":
				parts.append("Unseal every Omen")
			"unseal_blast":
				parts.append("For each Omen you Unseal:\nDeal %d to all" % amount)
			"dawn_echo":
				parts.append("First natural Omen each turn happens twice")
			"block_omens":
				parts.append("Gain %d Block\n+%d per Omen (max +%d)" % [amount, effect.bonus, effect.limit])
			"block_exhaust":
				parts.append("%d Block +1 per Exhaust" % amount)
			"block_deep_draw":
				parts.append("Gain %d Block\n+1 per %d in draw (max +%d)" % [amount, effect.step, effect.limit])
			"exhaust_basic":
				parts.append("Exhaust newest Basic\nin discard")
			"exhaust_strength":
				parts.append("First played Exhaust each turn:\nGain %d Strength" % amount)
			"strip_block":
				parts.append("Remove %d Block" % amount)
			"draw":
				parts.append("Draw %d" % amount)
			"energy":
				parts.append("Gain %d Energy" % amount)
			"status":
				var verb := "Gain" if effect.target == "self" else "Apply"
				var status := "%d %s" % [amount, str(effect.status).capitalize()]
				parts.append(status if compact and effect.target == "enemy" else "%s %s" % [verb, status])
			"create":
				var created: Dictionary = definitions.get(effect.card, {})
				parts.append("Create %d %s" % [amount, created.get("plural", created.get("name", effect.card)) if amount != 1 else created.get("name", effect.card)])
			"selfLoss":
				parts.append("Lose %d HP" % amount)
			"heal":
				parts.append("Recover %d HP" % amount)
			"heat":
				parts.append("Gain %d Heat" % amount)
			"opening_heat":
				parts.append("Later turns: +%d Heat\nbefore draw" % amount)
			"temper":
				var bonus := effect_text(effect.effects, definitions, compact)
				if compact and effect.effects.size() > 1:
					bonus = bonus.replace("Gain ", "+")
					if effect.effects.any(func(item): return item.kind == "area_status"):
						bonus = bonus.replace("Apply ", "")
					else:
						bonus = bonus.replace("\n", " · ")
					parts.append("Temper %d\n%s" % [amount, bonus])
				else:
					parts.append("Temper %d · %s" % [amount, bonus.replace("\n", ", ")])
			"quench":
				if effect.get("draw_at", 0) > 0:
					parts.append("Quench up to %d Heat\n+%d Block/Heat\nDraw 1 at %d+ spent" % [
						amount, Characters.QUENCH_BLOCK_PER_HEAT, effect.draw_at])
				else:
					parts.append("Spend up to %d Heat\n+%d Block per Heat" % [amount, Characters.QUENCH_BLOCK_PER_HEAT])
			"follow":
				var bonus := effect_text(effect.effects, definitions, compact)
				if compact and effect.effects.size() > 1:
					bonus = bonus.replace("Gain ", "+").replace("\n", " · ")
				parts.append("Follow %s\n%s" % ["any card" if effect.after == "any" else str(effect.after).capitalize(), bonus])
			"omen":
				var bonus := effect_text(effect.effects, definitions, compact)
				parts.append("%s\n%s" % ["Far Omen" if effect.has("dawns") else "Omen", (bonus.replace("\n", " · ") if compact else bonus)])
			"hasten":
				parts.append("Far Omens arrive next dawn")
			"far_guard":
				parts.append("Each dawn:\n+%d Block per Omen still waiting" % amount)
			"far_strength":
				parts.append("When a Far Omen resolves:\nGain %d Strength" % amount)
			"unseal":
				parts.append("Unseal front Omen")
			"unseal_latest":
				parts.append("Unseal last Omen")
			"rechart":
				parts.append("Newest Omen → front" if compact else "Move newest Omen to front")
			"retain_guard":
				parts.append("Turn start: %d Block\n+%d per Retained (max +%d)" % [amount, effect.bonus, effect.limit])
			"return_discard":
				parts.append("Return latest discarded %s" % str(effect.card_type).capitalize())
			"exhaust_guard":
				parts.append("Turn start: %d Block\n+%d per Exhaust (max +%d)" % [
					amount, effect.bonus, effect.limit])
			"follow_guard":
				parts.append("First Follow each turn:\nGain %d Block" % amount)
			"omen_guard":
				parts.append("First natural Omen each turn\nGain %d Block" % amount)
			"bend":
				parts.append(str(effect.text))
			"mirror":
				parts.append("Next hit on you bounces" if amount == 1 else "Next %d hits on you bounce" % amount)
			"turncoat":
				parts.append("It hits its ally")
			"intent_hit":
				parts.append("Deal %d + its intent%s" % [amount, " (max %d)" % effect.limit if effect.has("limit") else ""])
			"intent_block":
				parts.append(("Block = incoming%s" if amount == 0 else ("Gain %d Block + incoming damage" % amount) + "%s") % [" (max %d)" % effect.limit if effect.has("limit") else ""])
			"loan":
				parts.append("Draw %d now, -%d next turn" % [amount, amount])
			"cast_top":
				parts.append("Autoplay your top card" if amount == 1 else "Autoplay your top %d cards" % amount)
			"rewind":
				parts.append("Last discard back on top" if amount == 1 else "Last %d discards back on top" % amount)
			"hatch":
				parts.append("Pupated cards hatch now")
			"metamorph":
				parts.append("Morph last %s to random %s" % ["card" if amount == 1 else "%d cards" % amount, effect.rarity])
			"rot_lock":
				parts.append("Enemy Poison no longer wears down")
			"thread_carry":
				parts.append("Follow remembers last turn")
			"block_poison":
				parts.append("Gain %d Block\n+1 per enemy Poison (max +%d)" % [amount, effect.limit])
			"invert_block":
				parts.append("Its Block becomes Poison")
			"refract":
				parts.append("Next Attack hits all foes" if amount == 1 else "Next %d Attacks hit all foes" % amount)
			"twin_next":
				parts.append("Next card plays twice" if amount == 1 else "Next %d cards play twice" % amount)
			"swap_block":
				parts.append("Swap Block with it")
			"fate":
				parts.append("Fate: echo its HP loss (max %d)" % amount)
	return "\n".join(parts)

# A held card shows what it is worth now. Other cards keep their printed effects.
static func held_effects(card: Dictionary) -> Array:
	if card.get("held", 0) <= 0:
		return card.effects
	return card.effects.map(func(effect):
		return effect.merged({"held": card.held}) if effect.kind in CombatRules.HELD_EFFECTS else effect)

static func _held_note(effect: Dictionary) -> String:
	var held: int = effect.get("held", 0)
	if held <= 0:
		return "+%d per turn held (max +%d)" % [effect.bonus, effect.limit]
	var bonus := CombatRules.held_bonus(effect, held)
	return "Held %d: +%d%s" % [held, bonus, " (full)" if bonus == effect.limit else " of %d" % effect.limit]

func _card_tooltip(card: Dictionary) -> String:
	var detail := _effect_text(card.effects)
	if card.get("character", "") == Characters.NEUTRAL:
		detail = "Neutral card: Any character can play this.\n" + detail
	if card.effects.any(func(effect): return effect.kind == "follow" and effect.after != "any"):
		detail += "\nFollow: The previous card you played this turn must be the listed type."
	if card.effects.any(func(effect): return effect.kind == "follow" and effect.after == "any"):
		detail += "\nFollow any card: Works after any card you played this turn."
	if CombatRules.uses_kinds(card, ["pattern"]):
		detail += "\nPattern: The last cards you played before this one, oldest first, must match the listed types. Last turn's cards count."
	if CombatRules.uses_kinds(card, ["pupate"]):
		detail += "\nPupate: Set aside the top card of your discard pile. It returns to your hand upgraded, and costs 0 that turn."
	if CombatRules.uses_kinds(card, ["copy_poison"]):
		detail += "\nSpread: Each other living enemy gains that much of the target's Poison. The target keeps its Poison."
	if card.effects.any(func(effect): return effect.kind == "spore_count"):
		detail += "\nA card that applies Poison counts as an Attack, a Skill or a Power for the next Follow and for Patterns."
	if card.effects.any(func(effect): return effect.kind in ["attack_thread", "block_thread", "attack_thread_hits"]):
		detail += "\nCounts cards that Followed earlier this turn. This card does not count itself."
	if card.effects.any(func(effect): return effect.kind == "burst_poison"):
		detail += "\nRemoves the Poison and deals the damage at once. Block and Shell reduce it, and Strength does not change it."
	if card.effects.any(func(effect): return effect.kind == "thread_reward"):
		detail += "\nWhile active, the numbered card that Follows each turn gives the reward once."
	if card.effects.any(func(effect): return effect.kind == "turn_poison"):
		detail += "\nAt the start of each later turn, before drawing."
	if card.effects.any(func(effect): return effect.kind in ["attack_motes", "area_motes", "block_motes"]):
		detail += "\nCounts every Dust Mote you have played this fight."
	if card.effects.any(func(effect): return effect.kind == "turn_mote"):
		detail += "\nAt the start of each later turn, before drawing."
	if card.effects.any(func(effect): return effect.kind == "mote_blast"):
		detail += "\nWorks for every Dust Mote, wherever it came from. Strength does not change the damage."
	if JSON.stringify(card.effects).contains("\"wax\"") or card.effects.any(func(effect): return effect.kind == "turn_wax"):
		detail += "\nWax: every waiting Omen deals and blocks that much more."
	if card.effects.any(func(effect): return effect.kind == "recast"):
		detail += "\nRecast: return the newest exhausted card to your hand. It costs 0 this turn. Copper Splinters stay exhausted."
	if card.effects.any(func(effect): return effect.kind == "burn"):
		detail += "\nBurn: remove Omens from the front without resolving them. A Far Omen counts as two."
	if card.effects.any(func(effect): return effect.kind in ["attack_shards", "area_shards", "block_shards"]):
		detail += "\nCounts every Glass Shard you have played this fight."
	if JSON.stringify(card.effects).contains("glassShard") or card.effects.any(func(effect): return effect.kind == "turn_shard"):
		detail += "\nGlass Shard: 0-cost Attack. Deal 4 damage, Exhaust."
	if card.effects.any(func(effect): return effect.kind == "kept_heat"):
		detail += "\nAt the start of each turn, after Set keeps your Block. Only Block that Set keeps counts."
	if card.effects.any(func(effect): return effect.kind == "heat_cap"):
		detail += "\nRaises the most Heat you can hold for the rest of the fight. Copies add up to +6."
	if card.effects.any(func(effect): return effect.kind == "create" and effect.card == "mothMote"):
		detail += "\nDust Mote: 0-cost Skill. Gain 2 Block, apply 1 Poison, Exhaust."
	if card.effects.any(func(effect): return effect.kind == "follow_guard"):
		detail += "\nWhile active, gain this Block after your first Follow each turn.\nDexterity applies to the Block."
	if card.effects.any(func(effect): return effect.kind == "omen" and effect.has("dawns")):
		detail += "\nA Far Omen resolves at the start of the turn after next. Unseal can resolve it sooner."
		if card.target:
			detail += "
Its targeted effects require the chosen enemy to survive."
	if card.effects.any(func(effect): return effect.kind == "hasten"):
		detail += "\nAffects every Far Omen already queued. They resolve at the start of your next turn."
	if card.effects.any(func(effect): return effect.kind == "far_guard"):
		detail += "\nCounts the Omens left after the others resolve. Dexterity applies once per copy of this Power."
	if card.effects.any(func(effect): return effect.kind == "far_strength"):
		detail += "\nWorks at dawn and with Unseal. Repeats from Second Dawn do not count."
	if card.effects.any(func(effect): return effect.kind == "omen" and not effect.has("dawns")):
		detail += "\nAn Omen resolves at the start of your next turn. Its targeted effects require the chosen enemy to survive."
	if card.effects.any(func(effect): return effect.kind == "unseal"):
		detail += "\nUnseal resolves your first queued Omen now."
	if card.effects.any(func(effect): return effect.kind == "unseal_all"):
		detail += "\nResolves every queued Omen now, from front to back."
	if card.effects.any(func(effect): return effect.kind == "echo_omen"):
		detail += "\nThe copy keeps the same target and waits at the back of the queue."
	if card.effects.any(func(effect): return effect.kind in ["attack_omens", "area_omens"]):
		detail += "\nCounts Omens waiting when played. They stay queued. Strength adds to each hit."
	if card.effects.any(func(effect): return effect.kind == "unseal_blast"):
		detail += "\nStarts with the next Omen you Unseal after playing this. Strength does not change the damage."
	if card.effects.any(func(effect): return effect.kind == "dawn_echo"):
		detail += "\nOnly an Omen released at dawn repeats. Each copy of this Power adds one more repeat.\nThe repeat is spent even if its target has died, and it does not trigger relics again."
	if card.effects.any(func(effect): return effect.kind == "unseal_latest"):
		detail += "\nResolve the Omen at the back of the queue.\nRechart can change which Omen that is."
	if card.effects.any(func(effect): return effect.kind == "block_omens"):
		detail += "\nCount queued Omens when played. They stay queued.\nDexterity applies once to this Block gain."
	if card.effects.any(func(effect): return effect.kind == "omen_guard"):
		detail += "\nOnly an Omen released at dawn grants this Block.\nDexterity applies once per copy of this Power."
	if card.effects.any(func(effect): return effect.kind == "rechart"):
		detail += "\nRechart changes order only when two or more Omens are queued. The front Omen resolves or Unseals first, but at dawn a waiting Far Omen lets the others go ahead."
	if card.effects.any(func(effect): return effect.kind == "quench"):
		detail += "\nQuench spends available Heat up to its cap.\nEach spent Heat gives 2 Block; Dexterity applies once."
	if card.effects.any(func(effect): return effect.kind == "quench" and effect.get("draw_at", 0) > 0):
		detail += "\nAt the listed Heat threshold, draw 1 after the Block gain.\nAn empty draw and discard pile yields no card."
	if CombatRules.sets_block(card.effects):
		detail += "\nSet: You keep up to that much Block at the start of your next turn. Set amounts add together."
	if card.effects.any(func(effect): return effect.kind == "kept"):
		detail += "\nKept Block: This happens only if Set carried some Block into this turn."
	if card.effects.any(func(effect): return effect.kind == "kept_blast"):
		detail += "\nHappens at the start of your turn, after Set keeps Block. Strength does not change the damage."
	if card.effects.any(func(effect): return effect.kind == "attack_shatter"):
		detail += "\nYou lose only the Block it uses. With no Block, it deals its base damage."
	if card.effects.any(func(effect): return effect.kind == "cold"):
		detail += "\nCold: This happens only if you have no Heat at that point."
	if card.effects.any(func(effect): return effect.kind == "annealed"):
		detail += "\nAnnealed: This happens only if you hold at least that much Block at that point, counting Block this card has already given. Set Block waiting for next turn does not count. It spends no Block."
	if card.effects.any(func(effect): return effect.kind == "aligned"):
		detail += "\nAligned: This happens only if at least that many Omens are waiting at that point, counting any this card has already set. Far Omens count; Omens released by Unseal do not."
	if card.effects.any(func(effect): return effect.kind == "peal"):
		detail += "\nPealing: This happens only if this is at least the card of that number you have played this turn, counting this one. Potions do not count."
	if card.effects.any(func(effect): return effect.kind == "fester"):
		detail += "\nFestering: This happens only if any living enemy has at least that much Poison at that point, counting Poison this card has already added. The bonus still goes to the enemy you chose."
	if card.effects.any(func(effect): return effect.kind == "brim"):
		detail += "\nBrimming: This happens only if you hold at least that much Heat at that point. It spends no Heat."
	if card.effects.any(func(effect): return effect.kind in CombatRules.HELD_EFFECTS):
		detail += "\nHeld: Each turn end that this card stays in your hand counts once. Playing it starts the count again."
	if card.effects.any(func(effect): return effect.kind == "wind"):
		detail += "\nWind: Retain cards in your hand count as held for that many more turns."
	if card.effects.any(func(effect): return effect.kind == "turn_wind"):
		detail += "\nWind: Retain cards you kept in hand count as held for that many more turns. This happens before you draw."
	if card.effects.any(func(effect): return effect.kind == "held_guard"):
		detail += "\nTriggers once a turn, after you play a card that you held for at least one turn. Dexterity applies."
	if card.effects.any(func(effect): return effect.kind == "fulfilled"):
		detail += "\nFulfilled: This happens only if an Omen has resolved this turn, at dawn or by Unseal."
	if card.effects.any(func(effect): return effect.kind == "attack_fulfilled"):
		detail += "\nCounts Omens resolved at dawn and by Unseal. Repeats from Second Dawn do not count. Strength adds once."
	if card.effects.any(func(effect): return effect.kind == "omen_ward"):
		detail += "\nCounts every Omen, at dawn or by Unseal. Repeats from Second Dawn do not count. Dexterity applies each time."
	if card.effects.any(func(effect): return effect.kind == "cracked"):
		detail += "\nCracked: This happens only if a living enemy is Vulnerable at that point."
	if card.effects.any(func(effect): return effect.kind == "attack_fault"):
		detail += "\nLooks only at the enemy you hit. The bonus is added before Vulnerable raises the hit by half."
	if card.effects.any(func(effect): return effect.kind == "double_vulnerable"):
		detail += "\nDoubles all the Vulnerable on the target, including what this card just applied."
	if card.effects.any(func(effect): return effect.kind == "fault_guard"):
		detail += "\nTriggers after the first card each turn that applies Vulnerable to an enemy. It starts with the next card. Dexterity applies."
	if card.effects.any(func(effect): return effect.kind == "vulnerable_hold"):
		detail += "\nWhile active, Vulnerable on enemies does not fall at the end of their turn. Extra copies change nothing. Yours still fades."
	if card.effects.any(func(effect): return effect.kind == "dimmed"):
		detail += "\nDimmed: This happens only if a living enemy is Weak at that point."
	if card.effects.any(func(effect): return effect.kind == "weak_guard"):
		detail += "\nTriggers after the first card each turn that applies Weak to an enemy. It starts with the next card. Dexterity applies."
	if card.effects.any(func(effect): return effect.kind == "attack_drain"):
		detail += "\nDamage stopped by the target's Block gives nothing. Dexterity does not change the Block you gain."
	if card.effects.any(func(effect): return effect.kind == "alight"):
		detail += "\nAlight: This happens only if a living enemy has Scorch at that point."
	if card.effects.any(func(effect): return effect.kind == "attack_scorch"):
		detail += "\nCounts the target's Scorch and leaves it in place."
	if card.effects.any(func(effect): return effect.kind == "scorch_hold"):
		detail += "\nWhile active, Scorch on enemies still burns each turn but does not fall by 1. Extra copies change nothing. Your own Scorch still fades."
	if _applies_status(card.effects, "scorch") and not card.effects.any(func(effect): return effect.kind == "scorch_hold"):
		detail += "\nScorch deals its value at the start of the enemy's turn, through Block, then falls by 1."
	if card.effects.any(func(effect): return effect.kind == "attack_heat"):
		detail += "\nAdds your current Heat to damage without spending it."
	if card.effects.any(func(effect): return effect.kind == "area_vent"):
		detail += "\nSpending Heat this way is not a Temper."
	if card.effects.any(func(effect): return effect.kind == "double_heat"):
		detail += "\nHeat cannot exceed the cap of %d." % Characters.HEAT_LIMIT
	if card.effects.any(func(effect): return effect.kind == "temper_guard"):
		detail += "\nWhile active, gain this Block once each turn, after a card Tempers.\nDexterity applies to the Block."
	if card.effects.any(func(effect): return effect.kind == "temper_blast"):
		detail += "\nWhile active, each card that Tempers deals this damage once.\nStrength does not change it."
	if card.effects.any(func(effect): return effect.kind == "block_heat"):
		detail += "\nAdds your current Heat to Block without spending it.\nDexterity applies normally."
	if card.effects.any(func(effect): return effect.kind == "opening_heat"):
		detail += "\nEach later turn, gain the listed Heat before drawing.\nHeat cannot exceed the cap."
	if card.effects.any(func(effect): return effect.kind == "attack_own_block"):
		detail += "\nThe damage bonus checks your current Block without spending it."
	if card.effects.any(func(effect): return effect.kind == "retain_guard"):
		detail += "\nAt the start of each of your turns, before drawing, gain the listed Block plus the bonus for each Retained card still in hand. The bonus has the listed cap."
	if card.effects.any(func(effect): return effect.kind == "return_discard"):
		detail += "\nReturn the newest matching card in your discard pile to hand. It keeps its upgrade and can be played again."
	if card.effects.any(func(effect): return effect.kind == "exhaust_guard"):
		detail += "\nAt the start of each later turn, before drawing, gain the listed Block plus the bonus for cards in your Exhaust pile. The bonus has the listed cap."
	if card.effects.any(func(effect): return effect.kind == "attack_empty_draw"):
		detail += "\nChecks the draw pile when this attack resolves. Gain the damage bonus only if it is empty."
	if card.effects.any(func(effect): return effect.kind == "block_deep_draw"):
		detail += "\nGain the bonus Block before drawing, even if the draw reshuffles your discard pile."
	if card.effects.any(func(effect): return effect.kind == "breach_bonus"):
		detail += "\nThe bonus follows the hit if it removes the target's last Block."
	if card.effects.any(func(effect): return effect.kind == "exhaust_basic"):
		detail += "\nBasics are Bell Hammer and Close Shutters.\nUpgraded copies count."
	if card.effects.any(func(effect): return effect.kind == "attack_exhaust"):
		detail += "\nCounts every card in your Exhaust pile when played."
	if card.effects.any(func(effect): return effect.kind == "smelt"):
		detail += "\nDexterity does not change the Block from Splinters. They are not played, so they do not trigger Powers or relics that need a played card."
	if card.effects.any(func(effect): return effect.kind == "turn_splinter"):
		detail += "\nAt the start of each later turn, before drawing."
	if card.effects.any(func(effect): return effect.kind == "splinter_power"):
		detail += "\nAffects every Copper Splinter you play, wherever it came from."
	if card.effects.any(func(effect): return effect.kind == "break_guard"):
		detail += "\nTriggers when a card you play leaves an enemy that had Block with none. It starts with the next card."
	if card.effects.any(func(effect): return effect.kind == "exhaust_strength"):
		detail += "\nWhile active, grants Strength after that card moves to Exhaust."
	if card.effects.any(func(effect): return effect.kind == "area_energy"):
		detail += "\nAfter the card's cost, spend up to the listed extra Energy. Each spent Energy adds the listed damage to every living enemy. No target choice."
	if card.effects.any(func(effect): return effect.kind == "area_status"):
		detail += "\nApplies this status to every living enemy without choosing a target."
	if card.get("character", "") == Characters.NEUTRAL \
			and card.effects.any(func(effect): return effect.kind == "area") \
			and card.effects.any(func(effect): return effect.kind == "status" and effect.target == "enemy"):
		detail += "\nDamage hits all enemies; choose one enemy for the status effect."
	for keyword in ["exhaust", "retain", "ethereal"]:
		if card.get(keyword, false):
			detail += "\n" + {
				"exhaust": "Exhaust: Remove this card from the cycle after play.",
				"retain": "Retain: Keep this card in hand at turn end.",
				"ethereal": "Ethereal: Exhaust this card if it is in hand at turn end."
			}[keyword]
	if card.has("upgrade") and not card.upgraded:
		detail += "\n\nUpgrade · %d Energy\n%s" % [
			card.upgrade.get("cost", card.cost), _effect_text(card.upgrade.effects)]
	return detail

func _on_card_pressed(uid: int) -> void:
	if busy or combat.is_empty():
		return
	selected_potion_slot = -1
	var current: Dictionary = rules.view(combat)
	for item in current.hand:
		if item.uid == uid:
			if item.target:
				selected_uid = uid
				message_label.text = "Choose a living enemy for %s. Escape cancels." % item.name
				if item.effects.any(func(effect): return effect.kind == "omen"):
					message_label.text += " Omen effects resolve %s." % ("in 2 turns" if item.effects.any(
						func(effect): return effect.has("dawns")) else "next turn")
				if not current.get("omens", []).is_empty() and item.effects.any(func(effect): return effect.kind == "unseal"):
					var omen_target: int = current.omens[0].target
					if omen_target >= 0 and current.enemies[omen_target].hp > 0:
						message_label.text += " Unseal keeps the Omen on %s." % current.enemies[omen_target].name
				_render()
				if steering:
					_focus_target()
			else:
				_commit({"type": "play", "uid": uid})
			return

func _on_enemy_pressed(index: int) -> void:
	if busy:
		return
	if selected_potion_slot >= 0:
		_commit({"type": "potion", "slot": selected_potion_slot, "target": index})
	elif selected_uid >= 0:
		_commit({"type": "play", "uid": selected_uid, "target": index})

func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var target: int = stage.pick_enemy(event.position)
		if target >= 0 and (selected_uid >= 0 or selected_potion_slot >= 0):
			_on_enemy_pressed(target)
			stage_pointer.accept_event()

func _drag_card(_point: Vector2, button: Button, card: Dictionary) -> Variant:
	if busy or button.disabled:
		return null
	var preview := PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_theme_stylebox_override("panel", _panel(Color("#383750"), Color("#efcf90"), 2))
	preview.add_child(_label(card.name, 16, Color("#fff1d9")))
	button.set_drag_preview(preview)
	stage.set_targeting(card.target)
	return {"uid": card.uid, "needs_target": card.target}

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_instance_valid(stage):
		stage.set_targeting(selected_uid >= 0 or selected_potion_slot >= 0)

func _can_drop_on_stage(point: Vector2, data: Variant) -> bool:
	if busy or not data is Dictionary or not data.has("uid") or not data.has("needs_target"):
		return false
	var target: int = stage.pick_enemy(point)
	return rules.rejection(combat, {"type": "play", "uid": data.uid, "target": target}) == null

func _drop_on_stage(point: Vector2, data: Variant) -> void:
	if _can_drop_on_stage(point, data):
		_commit({"type": "play", "uid": data.uid, "target": stage.pick_enemy(point)})

func _end_turn() -> void:
	if busy or combat.is_empty():
		return
	selected_uid = -1
	selected_potion_slot = -1
	_commit({"type": "end"})

func _on_potion_pressed(slot: int) -> void:
	if busy or combat.is_empty():
		return
	var potions: Array = rules.view(combat).get("potions", [])
	if slot >= 0 and slot < potions.size() and potions[slot] != null and potions[slot].get("target", false):
		selected_uid = -1
		selected_potion_slot = -1 if selected_potion_slot == slot else slot
		message_label.text = ("Choose a living enemy for %s. Escape cancels." % potions[slot].name \
			if selected_potion_slot >= 0 else "Potion targeting cancelled.")
		_render()
		if steering and selected_potion_slot >= 0:
			_focus_target()
		return
	selected_uid = -1
	selected_potion_slot = -1
	_commit({"type": "potion", "slot": slot})

func _commit(command: Dictionary) -> void:
	busy = true
	var event_start: int = combat.events.size()
	var previous_glaze: int = combat.enemies[0].get("glaze", {}).get("layers", 0)
	var result: Dictionary = rules.dispatch(combat, command)
	selected_uid = -1
	selected_potion_slot = -1
	busy = false
	if result.ok:
		message_label.text = "Choose a card to play. Press Escape to cancel targeting."
	else:
		message_label.text = result.reason
	_render()
	if steering and get_viewport() != null and get_viewport().gui_get_focus_owner() == null:
		_focus_hand()
	if result.ok:
		var recent: Array = combat.events.slice(event_start)
		_animate_feedback(recent)
		_play_sounds(command, recent)
		stage.present(command, recent, previous_glaze)
		command_accepted.emit(combat.commands)

func _play_sounds(command: Dictionary, events: Array) -> void:
	var revision := sound_revision
	for cue in BattleSounds.cues(command, events, combat.player.name):
		if cue.at <= 0.0:
			audio.play(cue.sound)
		else:
			get_tree().create_timer(cue.at).timeout.connect(func():
				if revision == sound_revision and is_inside_tree():
					audio.play(cue.sound))
	if combat.result != null:
		get_tree().create_timer(0.7).timeout.connect(func():
			if is_inside_tree():
				audio.play("victory" if combat.result == "victory" else "defeat", 0.0))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		steering = false
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.pressed or event.is_echo() \
			or Controls.capturing:
		return
	steering = true
	if event.is_action_pressed("fullscreen"):
		Settings.set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN, get_window(), settings_path)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cancel") and (selected_uid >= 0 or selected_potion_slot >= 0):
		selected_uid = -1
		selected_potion_slot = -1
		message_label.text = "Choose a card to play."
		_render()
		_focus_hand()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("end_turn") and not (event is InputEventKey and (event.alt_pressed
			or event.ctrl_pressed or event.meta_pressed)) and not seed_input.has_focus() \
			and not encounter_picker.has_focus() and not encounter_picker.get_popup().visible \
			and not deck_picker.has_focus() and not deck_picker.get_popup().visible \
			and not reduced_motion.has_focus():
		_end_turn()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("confirm") and not event.is_action_pressed("ui_accept") and _press_focused():
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and get_viewport().gui_get_focus_owner() == null \
			and (event.is_action_pressed("confirm") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		# A controller has no pointer, so its first press wakes focus in the hand.
		if _focus_hand():
			get_viewport().set_input_as_handled()

# A rebound Confirm presses the focused card, enemy or button. The default
# keys and A already do that through the interface's own accept action.
func _press_focused() -> bool:
	var owner := get_viewport().gui_get_focus_owner()
	if not owner is Button or owner is OptionButton or owner.disabled or owner.toggle_mode or not is_ancestor_of(owner):
		return false
	owner.pressed.emit()
	return true

# Puts focus on the first playable card, or the first card, or End turn.
func _focus_hand() -> bool:
	if not is_inside_tree() or not is_instance_valid(hand_row):
		return false
	var fallback: Control = null
	for child in hand_row.get_children():
		if child is Button and not child.is_queued_for_deletion():
			if not child.disabled:
				child.grab_focus()
				return true
			if fallback == null:
				fallback = child
	if fallback == null and is_instance_valid(end_button) and not end_button.disabled:
		fallback = end_button
	if fallback != null:
		fallback.grab_focus()
		return true
	return false

# After a card that needs a target is chosen with keys or a controller, focus
# moves to the first living enemy so left and right pick between targets.
func _focus_target() -> void:
	if not is_inside_tree() or not is_instance_valid(enemy_row):
		return
	var enemies: Array = combat.get("enemies", [])
	for index in range(mini(enemies.size(), enemy_row.get_child_count())):
		var panel := enemy_row.get_child(index)
		if enemies[index].hp > 0 and panel is Button and not panel.is_queued_for_deletion():
			panel.grab_focus()
			return
