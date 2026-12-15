extends SceneTree

const Scene = preload("res://scenes/combat_lab.tscn")
const Content = preload("res://scripts/game_content.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const TacticalPolicy = preload("res://tests/tactical_policy.gd")
# This is a reproducible sequence of player commands from the Iron Ward boss trial.
const TURNS := [
	["Backwash", "Tear the Clapper", "Hook and Brace", "Copper Splinter", "Copper Splinter", "Copper Splinter"],
	["Quiet the Room", "Rivercoat"],
	["Molten Gasket", "Hanging Weight", "Copper Splinter"],
	["Backwash", "Tear the Clapper", "Soot Filter", "Copper Splinter", "Copper Splinter", "Copper Splinter"],
	["Backwash", "Wedge Strike", "Hook and Brace"],
	["Quiet the Room", "Castoff Mantle", "Tear the Clapper", "Copper Splinter", "Copper Splinter",
		"Copper Splinter", "Spark Vial", "Wedge Strike", "Bell Hammer"],
	["Hanging Weight"]
]

var screen
var instant := false
# Card batches that have a lab deck but no hand-made showcase. "--batch=KEY" plays any of them.
const BATCH_SHOWCASES := {
	"brimwork": {"character": Characters.GLASSWRIGHT, "relics": ["bankedCrucible"], "seed": 1},
	"annealing": {"character": Characters.GLASSWRIGHT, "relics": ["bankedCrucible"], "seed": 1},
	"rotsilk": {"character": Characters.MOTHBINDER, "relics": ["spindleCharm"], "seed": 1},
	"eclosion": {"character": Characters.MOTHBINDER, "relics": ["spindleCharm"], "seed": 1},
	"pealwork": {"character": Characters.BELLKEEPER, "relics": ["copperLatch"], "seed": 1},
	"recasting": {"character": Characters.BELLKEEPER, "relics": ["copperLatch"], "seed": 1},
	"alignment": {"character": Characters.STARREADER, "relics": ["dawnCompass"], "seed": 1},
	"lodestar": {"character": Characters.STARREADER, "relics": ["dawnCompass"], "seed": 1}
}
const BATCH_CARDS_SHOWN := 5
var batch_key := ""
var underworks := false
var glasswright := false
var forgework := false
var crucible := false
var kiln_reserve := false
var wayfarer := false
var lamplight := false
var stormbreak := false
var second_watch := false
var last_light := false
var cinderwork := false
var crown := false
var mothbinder := false
var nightspore := false
var sporeweave := false
var silken_rhythm := false
var tideworks := false
var starreader := false
var stillwater := false
var ringfall := false
var meridian := false
var skyturn := false
var astral_vigil := false
var guild_relics := false
var curio_relics := false
var chandler_relics := false
var tinker_relics := false
var tinctures := false
var distillates := false
var elixirs := false
var reserve_draughts := false
var shipwright_relics := false
var harbor_relics := false
var lamplighter_relics := false
var surveyor_relics := false
var ferry_relics := false
var weir_relics := false
var watch_relics := false
var keeper_relics := false
var mill_relics := false
var brink_relics := false
var ward_relics := false
var rival_relics := false
var pocket_relics := false
var breakwater_relics := false
var abacus_relics := false
var bargain_relics := false
var vocation_character := ""
var coldfire := false
var long_thread := false
var open_sky := false
var copperwork := false
var emberwork := false
var duskveil := false
var keptstars := false
var longwatch := false
var leadwork := false
var dustwing := false
var longnight := false
var faultline := false
var apothecary := false
var tideglass_patrol := false
var lockwarden := false
var casting_crew := false
var knell_echoes := false
var hush_abbess := false
var brine_leeches := false
var kiln_sappers := false
var vesper_thieves := false
var mimic_pool := false
var slag_hounds := false
var lantern_wake := false
var reef_shellbacks := false
var ember_husks := false
var dirge_mourners := false
var wreck_crew := false
var bellows_twins := false
var tower_clock := false
var barnacle_hulk := false
var reflux_smelter := false
var silent_verger := false
var drowned_anchorite := false
var kiln_colossus := false
var belfry_watchman := false
var slagwright := false
var duet := false
var sluiceheart := false
var matron := false
var harp := false
var saltcoil := false
var dross_saint := false
var last_witness := false
var alarm_bells := false
var heavy_draw := false
var rising_toll := false
var final_measure := false
var measure_frames := false
var reduce_motion_showcase := false
var previous_frame_usec := 0
var frame_times: Array[float] = []

func _initialize() -> void:
	instant = "--instant" in OS.get_cmdline_user_args()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--batch="):
			batch_key = argument.trim_prefix("--batch=")
	underworks = "--underworks" in OS.get_cmdline_user_args()
	forgework = "--forgework" in OS.get_cmdline_user_args()
	crucible = "--crucible" in OS.get_cmdline_user_args()
	kiln_reserve = "--kiln-reserve" in OS.get_cmdline_user_args()
	wayfarer = "--wayfarer" in OS.get_cmdline_user_args()
	lamplight = "--lamplight" in OS.get_cmdline_user_args()
	stormbreak = "--stormbreak" in OS.get_cmdline_user_args()
	second_watch = "--second-watch" in OS.get_cmdline_user_args()
	last_light = "--last-light" in OS.get_cmdline_user_args()
	cinderwork = "--cinderwork" in OS.get_cmdline_user_args()
	crown = "--crown" in OS.get_cmdline_user_args()
	nightspore = "--nightspore" in OS.get_cmdline_user_args()
	sporeweave = "--sporeweave" in OS.get_cmdline_user_args()
	silken_rhythm = "--silken-rhythm" in OS.get_cmdline_user_args()
	tideworks = "--tideworks" in OS.get_cmdline_user_args()
	stillwater = "--stillwater" in OS.get_cmdline_user_args()
	ringfall = "--ringfall" in OS.get_cmdline_user_args()
	meridian = "--meridian" in OS.get_cmdline_user_args()
	skyturn = "--skyturn" in OS.get_cmdline_user_args()
	astral_vigil = "--astral-vigil" in OS.get_cmdline_user_args()
	guild_relics = "--guild-relics" in OS.get_cmdline_user_args()
	curio_relics = "--curio-relics" in OS.get_cmdline_user_args()
	chandler_relics = "--chandler-relics" in OS.get_cmdline_user_args()
	tinker_relics = "--tinker-relics" in OS.get_cmdline_user_args()
	tinctures = "--tinctures" in OS.get_cmdline_user_args()
	distillates = "--distillates" in OS.get_cmdline_user_args()
	elixirs = "--elixirs" in OS.get_cmdline_user_args()
	reserve_draughts = "--reserve-draughts" in OS.get_cmdline_user_args()
	shipwright_relics = "--shipwright-relics" in OS.get_cmdline_user_args()
	harbor_relics = "--harbor-relics" in OS.get_cmdline_user_args()
	lamplighter_relics = "--lamplighter-relics" in OS.get_cmdline_user_args()
	surveyor_relics = "--surveyor-relics" in OS.get_cmdline_user_args()
	ferry_relics = "--ferry-relics" in OS.get_cmdline_user_args()
	weir_relics = "--weir-relics" in OS.get_cmdline_user_args()
	watch_relics = "--watch-relics" in OS.get_cmdline_user_args()
	keeper_relics = "--keeper-relics" in OS.get_cmdline_user_args()
	mill_relics = "--mill-relics" in OS.get_cmdline_user_args()
	brink_relics = "--brink-relics" in OS.get_cmdline_user_args()
	ward_relics = "--ward-relics" in OS.get_cmdline_user_args()
	rival_relics = "--rival-relics" in OS.get_cmdline_user_args()
	pocket_relics = "--pocket-relics" in OS.get_cmdline_user_args()
	breakwater_relics = "--breakwater-relics" in OS.get_cmdline_user_args()
	abacus_relics = "--abacus-relics" in OS.get_cmdline_user_args()
	bargain_relics = "--bargain-relics" in OS.get_cmdline_user_args()
	coldfire = "--coldfire" in OS.get_cmdline_user_args()
	long_thread = "--long-thread" in OS.get_cmdline_user_args()
	open_sky = "--open-sky" in OS.get_cmdline_user_args()
	copperwork = "--copperwork" in OS.get_cmdline_user_args()
	emberwork = "--emberwork" in OS.get_cmdline_user_args()
	duskveil = "--duskveil" in OS.get_cmdline_user_args()
	keptstars = "--keptstars" in OS.get_cmdline_user_args()
	longwatch = "--longwatch" in OS.get_cmdline_user_args()
	leadwork = "--leadwork" in OS.get_cmdline_user_args()
	dustwing = "--dustwing" in OS.get_cmdline_user_args()
	longnight = "--longnight" in OS.get_cmdline_user_args()
	faultline = "--faultline" in OS.get_cmdline_user_args()
	for character in Characters.IDS:
		if "--vocation-" + character in OS.get_cmdline_user_args():
			vocation_character = character
	apothecary = "--apothecary" in OS.get_cmdline_user_args()
	tideglass_patrol = "--tideglass-patrol" in OS.get_cmdline_user_args()
	lockwarden = "--lockwarden" in OS.get_cmdline_user_args()
	casting_crew = "--casting-crew" in OS.get_cmdline_user_args()
	knell_echoes = "--knell-echoes" in OS.get_cmdline_user_args()
	hush_abbess = "--hush-abbess" in OS.get_cmdline_user_args()
	brine_leeches = "--brine-leeches" in OS.get_cmdline_user_args()
	kiln_sappers = "--kiln-sappers" in OS.get_cmdline_user_args()
	vesper_thieves = "--vesper-thieves" in OS.get_cmdline_user_args()
	mimic_pool = "--mimic-pool" in OS.get_cmdline_user_args()
	slag_hounds = "--slag-hounds" in OS.get_cmdline_user_args()
	lantern_wake = "--lantern-wake" in OS.get_cmdline_user_args()
	reef_shellbacks = "--reef-shellbacks" in OS.get_cmdline_user_args()
	ember_husks = "--ember-husks" in OS.get_cmdline_user_args()
	dirge_mourners = "--dirge-mourners" in OS.get_cmdline_user_args()
	wreck_crew = "--wreck-crew" in OS.get_cmdline_user_args()
	bellows_twins = "--bellows-twins" in OS.get_cmdline_user_args()
	tower_clock = "--tower-clock" in OS.get_cmdline_user_args()
	barnacle_hulk = "--barnacle-hulk" in OS.get_cmdline_user_args()
	reflux_smelter = "--reflux-smelter" in OS.get_cmdline_user_args()
	silent_verger = "--silent-verger" in OS.get_cmdline_user_args()
	drowned_anchorite = "--drowned-anchorite" in OS.get_cmdline_user_args()
	kiln_colossus = "--kiln-colossus" in OS.get_cmdline_user_args()
	belfry_watchman = "--belfry-watchman" in OS.get_cmdline_user_args()
	slagwright = "--slagwright" in OS.get_cmdline_user_args()
	duet = "--duet" in OS.get_cmdline_user_args()
	sluiceheart = "--sluiceheart" in OS.get_cmdline_user_args()
	matron = "--matron" in OS.get_cmdline_user_args()
	harp = "--harp" in OS.get_cmdline_user_args()
	saltcoil = "--saltcoil" in OS.get_cmdline_user_args()
	dross_saint = "--dross-saint" in OS.get_cmdline_user_args()
	last_witness = "--last-witness" in OS.get_cmdline_user_args()
	alarm_bells = "--alarm-bells" in OS.get_cmdline_user_args()
	heavy_draw = "--heavy-draw" in OS.get_cmdline_user_args()
	rising_toll = "--rising-toll" in OS.get_cmdline_user_args()
	final_measure = "--final-measure" in OS.get_cmdline_user_args()
	starreader = stillwater or ringfall or meridian or skyturn or astral_vigil \
		or "--starreader" in OS.get_cmdline_user_args()
	mothbinder = tideworks or nightspore or sporeweave or silken_rhythm or "--mothbinder" in OS.get_cmdline_user_args()
	glasswright = crown or forgework or crucible or kiln_reserve or "--glasswright" in OS.get_cmdline_user_args()
	measure_frames = "--frame-timing" in OS.get_cmdline_user_args() and not instant
	reduce_motion_showcase = "--reduce-motion" in OS.get_cmdline_user_args()
	call_deferred("_play_showcase")

func _play_showcase() -> void:
	screen = Scene.instantiate()
	var options := {
		"seed": 42, "encounter": "carillon", "deck": Content.deck_presets().bulwark,
		"relics": ["copperLatch", "kettlePlate"], "potions": ["sparkVial"]
	}
	if wayfarer:
		options["seed"] = 44
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().wayfarer
		options["relics"] = ["copperLatch"]
	if lamplight:
		options["seed"] = 3
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().lamplight
		options["relics"] = ["copperLatch"]
	if stormbreak:
		options["seed"] = 942
		options["encounter"] = "kiln_choir"
		options["regionName"] = "Kilnward"
		options["deck"] = Content.deck_presets().stormbreak
		options["relics"] = ["copperLatch"]
	if second_watch:
		options["seed"] = 450
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().secondwatch
		options["relics"] = ["copperLatch"]
	if last_light:
		options["seed"] = 134
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().lastlight
		options["relics"] = ["copperLatch"]
	if cinderwork:
		options["seed"] = 642
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().cinderwork
		options["relics"] = ["copperLatch"]
	if coldfire:
		options = {"seed": 25, "encounter": Campaign.DUET_ENCOUNTER, "hp": 60, "maxHp": 60, "regionName": "The Guild Hall",
			"deck": ["glassCoolingRack", "glassSparkShower", "glassColdChisel", "glassColdStart", "glassStokeSleeve",
				"glassKilnTap", "glassBafflePlate", "glassFlashover", "glassRekindle", "glassFrostedScreen", "glassRadiantShard"], "character": Characters.GLASSWRIGHT, "relics": ["bankedCrucible", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if faultline:
		options = {"seed": 4, "encounter": "mourning_harp", "character": Characters.BELLKEEPER, "hp": 66, "maxHp": 72, "regionName": "Mute Belfry",
			"deck": ["hairlineTap", "splitTheSeam", "shoreUp", "widenTheFault", "groundShock", {"card": "rubbleWall", "upgraded": true},
				"bringItDown", "endlessTremor", "closeShutters"],
			"relics": ["copperLatch", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if longnight:
		options = {"seed": 8, "encounter": "carillon", "character": Characters.STARREADER, "hp": 57, "maxHp": 61, "regionName": "The Guild Hall",
			"deck": ["starFarArrow", "starDeepWard", "starHasten", "starNightMap", "starDistantStorm", "starLongNight",
				"starGreatYear", {"card": "starPolestar", "upgraded": true}, "starCounterglow"],
			"relics": ["dawnCompass", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if dustwing:
		options = {"seed": 2, "encounter": "carillon", "character": Characters.MOTHBINDER, "hp": 58, "maxHp": 62, "regionName": "The Guild Hall",
			"deck": ["mothPowderedNeedle", "mothDustShawl", "mothRisingCloud", "mothThickDust", "mothWingbeat", "mothNursery",
				"mothGreatFlight", {"card": "mothGlitteringDust", "upgraded": true}, "mothNick"],
			"relics": ["spindleCharm", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if leadwork:
		options = {"seed": 8, "encounter": "sexton", "character": Characters.GLASSWRIGHT, "hp": 56, "maxHp": 60, "regionName": "The Guild Hall",
			"deck": ["glassLeadEdge", "glassThickPane", "glassShatter", "glassDoublePane", "glassClearView", "glassLeadLine",
				"glassGreatPane", {"card": "glassRoseWindow", "upgraded": true}, "glassApron"],
			"relics": ["bankedCrucible", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if longwatch:
		options = {"seed": 1, "encounter": "carillon", "hp": 60, "maxHp": 66, "regionName": "The Guild Hall",
			"deck": ["swungBell", "bracedBeam", "checkTheRopes", "windTheWorks", {"card": "longWatch", "upgraded": true}, "fullPeal",
				"greatBell", "clockworkHeart", "closeShutters"],
			"relics": ["copperLatch", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if keptstars:
		options = {"seed": 14, "encounter": "carillon", "hp": 55, "maxHp": 61, "regionName": "The Guild Hall",
			"deck": ["starMorningEdge", "starKeptPromise", "starHush", "starReckoning", {"card": "starDawnkeeper", "upgraded": true},
				"starAnsweredCall", "starConjunction", "starFateKept"],
			"character": Characters.STARREADER, "relics": ["dawnCompass", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if duskveil:
		options = {"seed": 3, "encounter": "sexton", "hp": 56, "maxHp": 62, "regionName": "The Guild Hall",
			"deck": ["mothDuskCut", "mothMuffledStep", "mothLampSnuffer", "mothSmotheringDust", {"card": "mothDustCloak", "upgraded": true}, "mothFlicker",
				"mothEclipseWings", "mothDrainLamp"],
			"character": Characters.MOTHBINDER, "relics": ["spindleCharm", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if emberwork:
		options = {"seed": 3, "encounter": Campaign.DUET_ENCOUNTER, "hp": 56, "maxHp": 60, "regionName": "The Guild Hall",
			"deck": ["glassEmberFlick", "glassCracklingEdge", "glassKilnMitts", "glassSootVeil", "glassSlowChar", "glassDrawFlame",
				{"card": "glassEverlit", "upgraded": true}, "glassBlowback", "glassApron"],
			"character": Characters.GLASSWRIGHT, "relics": ["bankedCrucible", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if copperwork:
		options = {"seed": 1, "encounter": Campaign.DUET_ENCOUNTER, "hp": 60, "maxHp": 70, "regionName": "The Guild Hall",
			"deck": ["filingsHopper", "honedCopper", "breakersRhythm", "shearPin", "patchedHull", "scrapHammer", "meltDown",
				"deepToll", "redSparks"],
			"relics": ["copperLatch", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if open_sky:
		options = {"seed": 5, "encounter": Campaign.DUET_ENCOUNTER, "hp": 60, "maxHp": 64, "regionName": "The Guild Hall",
			"deck": ["starBrokenSeal", {"card": "starSecondDawn", "upgraded": true}, "starPlumbLine", "starLongComet", "starNightLedger", "starTwinDawn",
				"starOpenSky", "starConstellation", "starShelter"],
			"character": Characters.STARREADER, "relics": ["dawnCompass", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if long_thread:
		options = {"seed": 3, "encounter": Campaign.DUET_ENCOUNTER, "hp": 60, "maxHp": 62, "regionName": "The Guild Hall",
			"deck": ["mothWeaversCount", "mothHungryBrood", "mothLongStitch", "mothGatheredSilk", "mothLooseThread", "mothHatching",
				"mothSwarm", "mothUnspool", "mothStitch", "mothScreen", "mothTack"],
			"character": Characters.MOTHBINDER, "relics": ["spindleCharm", "overwoundSpring"]}
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--seed="):
				options.seed = int(argument.trim_prefix("--seed="))
	if vocation_character != "":
		var unsealers := ["starShatter", "starShatter"] if vocation_character == Characters.STARREADER else []
		var relics: Dictionary = Content.relics()
		options = {"seed": 74, "encounter": "bell_escort", "hp": 56, "maxHp": 60, "enemyStartBlock": 6,
			"regionName": "The Guild Hall", "deck": Content.starting_deck(vocation_character) + unsealers, "character": vocation_character,
			"relics": []}
		for id in relics:
			if relics[id].get("introduced_in", 0) == Content.VOCATION_RELICS_VERSION and relics[id].character == vocation_character:
				options.relics.append(id)
	if bargain_relics:
		options = {"seed": 74, "encounter": "rookery", "hp": 70, "maxHp": 80,
			"regionName": "The Pawned Belfry", "deck": Content.deck_presets().pressure,
			"relics": ["overwoundSpring", "bottomlessSatchel", "glassHeart", "leadenAnchor"]}
	if abacus_relics:
		options = {"seed": 77, "encounter": "sexton", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Counting House", "deck": ["bellHammer", {"card": "bellHammer", "upgraded": true}, "closeShutters",
				{"card": "closeShutters", "upgraded": true}, "closeShutters", {"card": "copperSplinter", "upgraded": true},
				{"card": "copperSplinter", "upgraded": true}, "copperSplinter", "copperSplinter", {"card": "closeShutters", "upgraded": true}, "closeShutters"],
			"relics": ["strikersCount", "knottedCord", "beadAbacus", "ashPips", "scoredTablet", "waterClock"]}
	if breakwater_relics:
		options = {"seed": 74, "encounter": "bell_escort", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Breakwater", "deck": Content.deck_presets().pressure + ["closeShutters", "closeShutters"], "relics": ["breakwaterBell", "harborLog", "unbowedCrest", "answeringHammer", "openedGuard", "seasonedPlanks"]}
	if pocket_relics:
		options = {"seed": 74, "encounter": "bell_escort", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Pocket Wharf", "deck": Content.deck_presets().pressure + ["copperSplinter", "copperSplinter"], "relics": ["liningPocket", "secondBellows", "openPalm", "emptyScabbard", "lastEmber", "quietTithe"]}
	if rival_relics:
		options = {"seed": 71, "encounter": "rookery", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Rookery", "deck": Content.deck_presets().pressure, "relics": ["hushWeight", "dampingCloth", "rivalsMark", "steadyHand", "challengeCoin", "mendersThread"]}
	if ward_relics:
		options = {"seed": 68, "encounter": "sexton", "hp": 70, "maxHp": 80,
			"regionName": "The Saltworks", "deck": Content.deck_presets().pressure, "relics": ["saltWard", "thornCollar", "leadLining", "spiteThorn", "bitterRoot", "gallStone"]}
	if brink_relics:
		options = {"seed": 66, "encounter": "bell_escort", "hp": 44, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Brink", "deck": Content.deck_presets().pressure, "relics": ["lastCandle", "splintedShield", "bloodOath", "hollowBell", "rustedNail", "tarCloak"]}
	if mill_relics:
		options = {"seed": 64, "encounter": "bell_escort", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Millrace", "deck": Content.deck_presets().pressure, "relics": ["deckhandsGlove", "turnstone", "millwheel", "spindle", "siltSieve", "loomShuttle"]}
	if keeper_relics:
		options = {"seed": 62, "encounter": "bell_escort", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Keeper's Stair", "deck": Content.deck_presets().pressure, "relics": ["bankedEmber", "misersPurse", "slackTide", "grudgeKnot", "bruiseSalve", "shellPlate"]}
	if watch_relics:
		options = {"seed": 7, "encounter": "kiln_choir", "regionName": "The Night Watch", "hp": 70, "maxHp": 80,
			"deck": screen.GUILD_DECK + ["rivercoat", {"card": "latchkey", "upgraded": true}],
			"relics": ["raggedBanner", "hearthBrick", "patienceStone", "watchGlass", "salveCork", "burnisher"],
			"potions": ["sparkVial"], "enemyStartBlock": 12}
	if weir_relics:
		options = {"seed": 52, "encounter": "bell_escort", "hp": 80, "enemyStartBlock": 10, "regionName": "The Weir Gate",
			"deck": Content.deck_presets().pressure + [{"card": "bellHammer", "upgraded": true}], "relics": ["cinderAnvil", "hymnBook", "tollRope", "barnacle", "weirStone", "salvageHook"]}
	if ferry_relics:
		options = {"seed": 7, "encounter": "carillon", "regionName": "The Ferry Steps", "hp": 80,
			"deck": screen.GUILD_DECK + ["rivercoat"], "relics": ["ropeLadder", "riverStone", "ferrymansLantern", "eelskin", "lockKeeper", "oarlock"], "enemyStartBlock": 6}
	if surveyor_relics:
		options = {"seed": 46, "encounter": "sexton", "regionName": "The Tideworks", "hp": 70, "maxHp": 80,
			"deck": screen.GUILD_DECK, "relics": ["mapPin", "tallyStick", "brineJar", "surveyorsRope", "driftGlass", "sternLamp"],
			"potions": ["sparkVial"], "enemyStartBlock": 6}
	if lamplighter_relics:
		options = {"seed": 50, "encounter": "bell_escort", "hp": 70, "maxHp": 80, "enemyStartBlock": 10,
			"regionName": "The Lamp Stair", "deck": Content.deck_presets().pressure, "relics": ["wickTrimmer", "lampOil", "lamplightersPole", "oilcloth", "soapstone", "chainLink"]}
	if harbor_relics:
		options = {"seed": 46, "encounter": "sexton", "regionName": "The Tideworks", "hp": 80,
			"deck": screen.GUILD_DECK, "relics": ["lanternWick", "harborBell", "tallowSeal", "mooringHook", "tideQuill", "slateCharm"],
			"potions": ["sparkVial"], "enemyStartBlock": 6}
	if shipwright_relics:
		options = {"seed": 40, "encounter": "bell_escort", "hp": 80, "enemyStartBlock": 10, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().pressure + ["rivercoat"], "relics": ["saltedLedger", "keelPlank", "gallowsChalk", "chimeworkSpring", "rivetPouch", "ashCirclet"]}
	if reserve_draughts:
		options = {"seed": 36, "encounter": "carillon_trial", "regionName": "The Tideworks", "hp": 44, "maxHp": 64,
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch"], "enemyStartBlock": 16,
			"potions": ["wardensBalm", "fogInk", "emberwine", "brokenSeal", "glassflyVenom", "pewterDraught"]}
		if "--second-belt" in OS.get_cmdline_user_args():
			options.merge({"seed": 37, "encounter": "kiln_choir", "regionName": "Kilnward", "enemyStartBlock": 4,
				"potions": ["pewterDraught", "emberwine", "bellowsTonic", "glassflyVenom", "ashenPhial", "brokenSeal"]}, true)
	if elixirs:
		options = {"seed": 35, "encounter": "carillon_trial", "regionName": "The Tideworks", "hp": 48, "maxHp": 64,
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch"], "enemyStartBlock": 4,
			"potions": ["rattlingBomb", "shellwax", "quietInk", "bitterNettle", "hearthsalt", "cracklewine"]}
	if distillates:
		options = {"seed": 32, "encounter": "carillon_trial", "regionName": "The Tideworks", "hp": 44, "maxHp": 64,
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch"],
			"potions": ["thunderJar", "copperTincture", "dawnmilk", "leechSalve", "rustBloom", "ironrootTea"]}
	if tinctures:
		options = {"seed": 28, "encounter": "bell_escort", "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch"],
			"potions": ["smokeVial", "tarnishDraught", "ironwoodSap", "quickwickOil", "brineFlask", "scorchPowder"]}
	if tinker_relics:
		options = {"seed": 27, "encounter": "bell_escort", "hp": 80, "enemyStartBlock": 10, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().pressure,
			"relics": ["gaffersGlove", "tinderPouch", "fogHorn", "cinderTongs", "tatteredPennant", "pilgrimsCandle"]}
	if chandler_relics:
		options = {"seed": 23, "encounter": "carillon", "regionName": "The Tideworks",
			"deck": Content.deck_presets().pressure,
			"relics": ["ropewalkKnot", "sextonsCoin", "fourthChime", "brassThimble", "sootLantern", "mendedBellrope"]}
	if curio_relics:
		options = {"seed": 21, "encounter": "sexton", "regionName": "The Tideworks",
			"deck": Content.deck_presets().pressure + ["rivercoat"],
			"relics": ["leadSounding", "tarnishedPin", "tallyWheel", "breachWedge", "emberBead", "corkFloat"],
			"potions": ["wardglass"], "enemyStartBlock": 4}
	if guild_relics:
		options["seed"] = 3
		options["encounter"] = "kiln_choir"
		options["regionName"] = "Kilnward"
		options["deck"] = screen.GUILD_DECK
		options["relics"] = ["fractureGauge", "nightGlass", "engraversLens", "wickCoil",
			"routStandard", "thirdBell"]
		options["potions"] = ["sparkVial"]
		options["enemyStartBlock"] = 6
	if apothecary:
		options["seed"] = 3
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().pressure
		options["relics"] = ["copperLatch", "spareRatchet"]
		options["potions"] = ["seambreakSolvent", "cinderSalts", "hushExtract", "verdigrisOil",
			"glassrootTonic", "brassleafCordial"]
	if tideglass_patrol:
		options["seed"] = 3
		options["encounter"] = Campaign.TIDEGLASS_PATROL
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().pressure
		options["relics"] = ["copperLatch", "spareRatchet"]
		options["potions"] = ["sparkVial"]
	if lockwarden:
		options = {"seed": 3, "encounter": Campaign.LOCKWARDEN, "regionName": "The Tideworks",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if slagwright:
		options = {"seed": 3, "encounter": Campaign.SLAGWRIGHT, "regionName": "Kilnward",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if belfry_watchman:
		options = {"seed": 20, "encounter": Campaign.BELFRY_WATCHMAN, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if kiln_colossus:
		options = {"seed": 18, "encounter": Campaign.KILN_COLOSSUS, "regionName": "The Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if drowned_anchorite:
		options = {"seed": 17, "encounter": Campaign.DROWNED_ANCHORITE, "regionName": "The Tideworks",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if silent_verger:
		options = {"seed": 16, "encounter": Campaign.SILENT_VERGER, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if reflux_smelter:
		options = {"seed": 14, "encounter": Campaign.REFLUX_SMELTER, "regionName": "The Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if barnacle_hulk:
		options = {"seed": 13, "encounter": Campaign.BARNACLE_HULK, "regionName": "The Tideworks",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if tower_clock:
		options = {"seed": 12, "encounter": Campaign.TOWER_CLOCK, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if bellows_twins:
		options = {"seed": 15, "encounter": Campaign.BELLOWS_TWINS, "regionName": "The Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if wreck_crew:
		options = {"seed": 10, "encounter": Campaign.WRECK_CREW, "regionName": "The Tideworks",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if dirge_mourners:
		options = {"seed": 9, "encounter": Campaign.DIRGE_MOURNERS, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if ember_husks:
		options = {"seed": 8, "encounter": Campaign.EMBER_HUSKS, "regionName": "Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if reef_shellbacks:
		options = {"seed": 7, "encounter": Campaign.REEF_SHELLBACKS, "regionName": "The Tideworks",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if lantern_wake:
		options = {"seed": 6, "encounter": Campaign.LANTERN_WAKE, "regionName": "The Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if slag_hounds:
		options = {"seed": 5, "encounter": Campaign.SLAG_HOUNDS, "regionName": "Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if mimic_pool:
		options = {"seed": 3, "encounter": Campaign.MIMIC_POOL, "regionName": "The Tideworks",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if vesper_thieves:
		options = {"seed": 4, "encounter": Campaign.VESPER_THIEVES, "regionName": "Mute Belfry",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if kiln_sappers:
		options = {"seed": 3, "encounter": Campaign.KILN_SAPPERS, "regionName": "Kilnward",
			"deck": Content.deck_presets().bulwark, "relics": ["copperLatch", "spareRatchet"]}
	if brine_leeches:
		options = {"seed": 3, "encounter": Campaign.BRINE_LEECHES, "regionName": "The Tideworks",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if hush_abbess:
		options = {"seed": 3, "encounter": Campaign.HUSH_ABBESS, "regionName": "Mute Belfry",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if knell_echoes:
		options = {"seed": 3, "encounter": Campaign.KNELL_ECHOES, "regionName": "Mute Belfry",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if casting_crew:
		options = {"seed": 3, "encounter": Campaign.CASTING_CREW, "regionName": "Kilnward",
			"deck": Content.deck_presets().pressure, "relics": ["copperLatch", "spareRatchet"]}
	if underworks:
		options["encounter"] = Campaign.TRIAL_ENCOUNTER
		options["regionName"] = Campaign.TRIAL_REGION
		options["potions"] = ["wardglass", "sparkVial", "emberTonic"]
	if glasswright:
		if crucible or kiln_reserve:
			options["seed"] = 3
		options["character"] = Characters.GLASSWRIGHT
		var glass_deck := "kilnreserve" if kiln_reserve else ("crucible" if crucible \
			else ("forgework" if forgework else "flashforge"))
		options["deck"] = Content.deck_presets()[glass_deck]
		options["relics"] = ["bankedCrucible"]
		if not underworks:
			options["encounter"] = "carillon" if kiln_reserve else "carillon_trial"
			options["regionName"] = "The Tideworks"
	if crown:
		options["encounter"] = "hollow_crown"
		options["regionName"] = "Mute Belfry"
		options["enemyAttackBonus"] = 1
		options["reserveSiphonEnergy"] = true
		options["relics"] = ["bankedCrucible", "spareRatchet", "kettlePlate"]
		options["potions"] = ["sparkVial", "wardglass", "emberTonic"]
	if mothbinder:
		if silken_rhythm:
			options["seed"] = 79
		options["encounter"] = "kiln_choir" if silken_rhythm else "carillon_trial"
		options["regionName"] = "Kilnward" if silken_rhythm else "The Tideworks"
		options["character"] = Characters.MOTHBINDER
		options["deck"] = Content.deck_presets().silkenrhythm if silken_rhythm else (
			Content.deck_presets().sporeweave if sporeweave else (Content.deck_presets().nightspore \
			if nightspore else Content.deck_presets().silksteel))
		options["relics"] = ["spindleCharm"]
	if tideworks:
		options["encounter"] = "bell_escort"
		options["deck"] = Content.starting_deck(Characters.MOTHBINDER)
		options["enemyAttackBonus"] = 1
	if starreader:
		options["seed"] = 46 if stillwater else 42
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["character"] = Characters.STARREADER
		options["deck"] = Content.deck_presets().stillwater if stillwater else Content.deck_presets().daybreak
		options["relics"] = ["dawnCompass"]
	if ringfall:
		options["seed"] = 47
		options["encounter"] = "rookery"
		options["deck"] = Content.starting_deck(Characters.STARREADER)
	if meridian:
		options["seed"] = 56
		options["encounter"] = "hollow_crown"
		options["regionName"] = "Mute Belfry"
		options["deck"] = Content.deck_presets().meridian
		options["reserveSiphonEnergy"] = true
	if skyturn:
		options["seed"] = 10
		options["encounter"] = "hollow_crown"
		options["regionName"] = "Mute Belfry"
		options["deck"] = Content.deck_presets().skyturn
		options["reserveSiphonEnergy"] = true
	if astral_vigil:
		options["seed"] = 6810
		options["encounter"] = "carillon_trial"
		options["regionName"] = "The Tideworks"
		options["deck"] = Content.deck_presets().astralvigil
	if duet:
		options["encounter"] = Campaign.DUET_ENCOUNTER
		options["regionName"] = "Mute Belfry"
		options["deck"] = Content.deck_presets().pressure
		options["relics"] = ["copperLatch", "spareRatchet"]
	if sluiceheart:
		options["encounter"] = Campaign.SLUICEHEART
	if matron:
		options["seed"] = 59
		options["encounter"] = Campaign.KILN_MATRON
		options["regionName"] = "Kilnward"
	if harp:
		options["encounter"] = Campaign.MOURNING_HARP
		options["regionName"] = "Mute Belfry"
	if saltcoil:
		options["encounter"] = Campaign.SALTCOIL
		options["regionName"] = "The Tideworks"
	if dross_saint:
		options["encounter"] = Campaign.DROSS_SAINT
		options["regionName"] = "Kilnward"
	if last_witness:
		options["encounter"] = Campaign.LAST_WITNESS
		options["regionName"] = "Mute Belfry"
		options["potions"] = ["sparkVial", "wardglass", "emberTonic"]
	if alarm_bells or heavy_draw or rising_toll or final_measure:
		options["encounter"] = Campaign.SALTCOIL
		options["regionName"] = "The Tideworks"
		var oath_index := Campaign.ALARM_BELLS
		if final_measure:
			oath_index = Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1
		elif rising_toll:
			oath_index = Campaign.oath_count(Campaign.OATH_BARGAIN_VERSION) - 1
		elif heavy_draw:
			oath_index = Campaign.HEAVY_DRAW
		var oath := Campaign.oath_rules(oath_index)
		options["enemyStartBlock"] = oath.elite_boss_block
		options["enemyAttackBonus"] = oath.attack_bonus
		options["potions"] = ["sparkVial", "wardglass"]
		if heavy_draw or rising_toll or final_measure:
			options["openingHandSize"] = oath.boss_opening_hand
		if rising_toll or final_measure:
			options["potionLimit"] = oath.boss_potion_limit
			options["turnFourEnemyStrength"] = oath.boss_turn_four_strength
		if final_measure:
			options["bossFourthCardBlock"] = oath.boss_fourth_card_block
	if batch_key != "":
		if not BATCH_SHOWCASES.has(batch_key):
			push_error("Unknown batch %s. Choose one of %s." % [batch_key, ", ".join(BATCH_SHOWCASES.keys())])
			quit(1)
			return
		options = _batch_options(batch_key)
	screen.prepare_encounter(options)
	root.add_child(screen)
	await process_frame
	if screen.stage == null:
		push_error("3D combat stage failed to initialize.")
		quit(1)
		return
	if reduce_motion_showcase:
		screen.reduced_motion.button_pressed = true
		if not screen.stage.reduced_motion:
			push_error("Reduce motion did not reach the native combat stage.")
			quit(1)
			return
	await _beat(1.15)
	if measure_frames:
		process_frame.connect(_record_frame)
	if batch_key != "":
		if not await _play_batch_showcase(batch_key):
			push_error("The %s showcase played too few of its cards or lost." % batch_key)
			quit(1)
			return
	elif final_measure:
		if not await _play_final_measure_showcase():
			push_error("Final measure showcase missed its fourth-card Block, earlier oaths, or victory.")
			quit(1)
			return
	elif rising_toll:
		if not await _play_rising_toll_showcase():
			push_error("Rising toll showcase missed the potion limit, turn-four Strength, or victory.")
			quit(1)
			return
	elif heavy_draw:
		if not await _play_heavy_draw_showcase():
			push_error("Heavy draw showcase missed the four-card opening, normal second draw, two-slot supplies, opening Block or victory.")
			quit(1)
			return
	elif alarm_bells:
		if not await _play_alarm_bells_showcase():
			push_error("Alarm bells showcase missed opening Block, two-slot supplies or victory.")
			quit(1)
			return
	elif last_witness:
		if not await _play_witness_showcase():
			push_error("Last Witness showcase missed a Verdict outcome or victory.")
			quit(1)
			return
	elif dross_saint:
		if not await _play_dross_saint_showcase():
			push_error("Dross Saint showcase missed Spill, Dross exhaustion or victory.")
			quit(1)
			return
	elif saltcoil:
		if not await _play_saltcoil_showcase():
			push_error("Saltcoil showcase missed a linked strike, broken link or victory.")
			quit(1)
			return
	elif harp:
		if not await _play_harp_showcase():
			push_error("Mourning Harp showcase missed the hand forecast, Aftertone strike or victory.")
			quit(1)
			return
	elif matron:
		if not await _play_matron_showcase():
			push_error("Kiln Matron showcase missed Refire, chipped Glaze or the exposed hit.")
			quit(1)
			return
	elif sluiceheart:
		if not await _play_sluiceheart_showcase():
			push_error("Sluiceheart showcase missed the forecast, guard or Backpressure wave.")
			quit(1)
			return
	elif duet:
		if not await _play_duet_showcase():
			push_error("Duet showcase missed the linked ward or guarded hit.")
			quit(1)
			return
	elif skyturn:
		if not await _play_skyturn_showcase():
			push_error("Skyturn showcase missed Rechart, early Omen release, Siphon forecast, or victory.")
			quit(1)
			return
	elif meridian:
		if not await _play_meridian_showcase():
			push_error("Meridian showcase missed the Energy reserve or defensive Unseal.")
			quit(1)
			return
	elif astral_vigil:
		if not await _play_astral_vigil_showcase():
			push_error("Astral Vigil showcase missed queued Block, newest Unseal, natural guard, or victory.")
			quit(1)
			return
	elif coldfire:
		if not await _play_coldfire_showcase():
			push_error("Coldfire showcase missed an effect or victory.")
			quit(1)
			return
	elif faultline:
		if not await _play_faultline_showcase():
			push_error("Faultline showcase missed an effect or victory.")
			quit(1)
			return
	elif longnight:
		if not await _play_longnight_showcase():
			push_error("Long Night showcase missed an effect or victory.")
			quit(1)
			return
	elif dustwing:
		if not await _play_dustwing_showcase():
			push_error("Dustwing showcase missed an effect or victory.")
			quit(1)
			return
	elif leadwork:
		if not await _play_leadwork_showcase():
			push_error("Leadwork showcase missed an effect or victory.")
			quit(1)
			return
	elif longwatch:
		if not await _play_longwatch_showcase():
			push_error("Long Watch showcase missed an effect or victory.")
			quit(1)
			return
	elif keptstars:
		if not await _play_keptstars_showcase():
			push_error("Kept Stars showcase missed an effect or victory.")
			quit(1)
			return
	elif duskveil:
		if not await _play_duskveil_showcase():
			push_error("Duskveil showcase missed an effect or victory.")
			quit(1)
			return
	elif emberwork:
		if not await _play_emberwork_showcase():
			push_error("Emberwork showcase missed an effect or victory.")
			quit(1)
			return
	elif copperwork:
		if not await _play_copperwork_showcase():
			push_error("Copperwork showcase missed an effect or victory.")
			quit(1)
			return
	elif open_sky:
		if not await _play_open_sky_showcase():
			push_error("Open Sky showcase missed an effect or victory.")
			quit(1)
			return
	elif long_thread:
		if not await _play_long_thread_showcase():
			push_error("Long Thread showcase missed an effect or victory.")
			quit(1)
			return
	elif vocation_character != "":
		if not await _play_vocation_relics_showcase():
			push_error("Character relics showcase missed a relic or victory.")
			quit(1)
			return
	elif bargain_relics:
		if not await _play_bargain_relics_showcase():
			push_error("Bargain relics showcase missed an effect, a cost or victory.")
			quit(1)
			return
	elif abacus_relics:
		if not await _play_abacus_relics_showcase():
			push_error("Abacus relics showcase missed a count or victory.")
			quit(1)
			return
	elif breakwater_relics:
		if not await _play_breakwater_relics_showcase():
			push_error("Breakwater relics showcase missed a fully blocked turn or victory.")
			quit(1)
			return
	elif pocket_relics:
		if not await _play_pocket_relics_showcase():
			push_error("Pocket relics showcase missed the fourth-card trigger or victory.")
			quit(1)
			return
	elif rival_relics:
		if not await _play_rival_relics_showcase():
			push_error("Rival relics showcase missed the enemy-Strength trigger or victory.")
			quit(1)
			return
	elif ward_relics:
		if not await _play_ward_relics_showcase():
			push_error("Ward relics showcase missed the debuff trigger or victory.")
			quit(1)
			return
	elif brink_relics:
		if not await _play_brink_relics_showcase():
			push_error("Brink relics showcase missed the half-HP trigger or victory.")
			quit(1)
			return
	elif mill_relics:
		if not await _play_mill_relics_showcase():
			push_error("Mill relics showcase missed the reshuffle or victory.")
			quit(1)
			return
	elif keeper_relics:
		if not await _play_keeper_relics_showcase():
			push_error("Keeper relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif watch_relics:
		if not await _play_watch_relics_showcase():
			push_error("Watch relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif weir_relics:
		if not await _play_weir_relics_showcase():
			push_error("Weir relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif ferry_relics:
		if not await _play_ferry_relics_showcase():
			push_error("Ferry relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif surveyor_relics:
		if not await _play_surveyor_relics_showcase():
			push_error("Surveyor relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif lamplighter_relics:
		if not await _play_lamplighter_relics_showcase():
			push_error("Lamplighter relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif harbor_relics:
		if not await _play_harbor_relics_showcase():
			push_error("Harbor relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif shipwright_relics:
		if not await _play_shipwright_relics_showcase():
			push_error("Shipwright relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif reserve_draughts:
		if not await _play_reserve_draughts_showcase():
			push_error("Reserve Draughts showcase missed a potion or victory.")
			quit(1)
			return
	elif elixirs:
		if not await _play_elixirs_showcase():
			push_error("Elixirs showcase missed a potion or victory.")
			quit(1)
			return
	elif distillates:
		if not await _play_distillates_showcase():
			push_error("Distillates showcase missed a potion or victory.")
			quit(1)
			return
	elif tinctures:
		if not await _play_tinctures_showcase():
			push_error("Tinctures showcase missed a potion or victory.")
			quit(1)
			return
	elif tinker_relics:
		if not await _play_tinker_relics_showcase():
			push_error("Tinker relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif chandler_relics:
		if not await _play_chandler_relics_showcase():
			push_error("Chandler relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif curio_relics:
		if not await _play_curio_relics_showcase():
			push_error("Curio relics showcase missed a relic trigger or victory.")
			quit(1)
			return
	elif guild_relics:
		if not await _play_guild_relics_showcase():
			push_error("Guild relic showcase missed triggers, native combat effects, or victory.")
			quit(1)
			return
	elif apothecary:
		if not await _play_apothecary_showcase():
			push_error("Apothecary showcase missed target selection, guard interruption, blast, or victory.")
			quit(1)
			return
	elif tideglass_patrol:
		if not await _play_tideglass_patrol_showcase():
			push_error("Tideglass Patrol showcase missed ward, Undertow, or victory.")
			quit(1)
			return
	elif lockwarden:
		if not await _play_lockwarden_showcase():
			push_error("Lockwarden showcase missed targeting, both seals, an unsealed strike, or victory.")
			quit(1)
			return
	elif slagwright:
		if not await _play_slagwright_showcase():
			push_error("Slagwright showcase missed targeting, the Mantle trade, the Cast forecast, or victory.")
			quit(1)
			return
	elif belfry_watchman:
		if not await _play_belfry_watchman_showcase():
			push_error("Belfry Watchman showcase missed the Vigil warning or victory.")
			quit(1)
			return
	elif kiln_colossus:
		if not await _play_kiln_colossus_showcase():
			push_error("Kiln Colossus showcase missed the molten core warning or victory.")
			quit(1)
			return
	elif drowned_anchorite:
		if not await _play_drowned_anchorite_showcase():
			push_error("Drowned Anchorite showcase missed the Moorings warning or victory.")
			quit(1)
			return
	elif silent_verger:
		if not await _play_silent_verger_showcase():
			push_error("Silent Verger showcase missed the Censer warning or victory.")
			quit(1)
			return
	elif reflux_smelter:
		if not await _play_reflux_smelter_showcase():
			push_error("Reflux Smelter showcase missed the Reflux warning or victory.")
			quit(1)
			return
	elif barnacle_hulk:
		if not await _play_barnacle_hulk_showcase():
			push_error("Barnacle Hulk showcase missed the Accrete warning or victory.")
			quit(1)
			return
	elif tower_clock:
		if not await _play_tower_clock_showcase():
			push_error("Tower Clock showcase missed the hour warning or victory.")
			quit(1)
			return
	elif bellows_twins:
		if not await _play_bellows_twins_showcase():
			push_error("Bellows Twins showcase missed the Stoke warning or victory.")
			quit(1)
			return
	elif wreck_crew:
		if not await _play_wreck_crew_showcase():
			push_error("Wreck Crew showcase missed the Muster or victory.")
			quit(1)
			return
	elif dirge_mourners:
		if not await _play_dirge_mourners_showcase():
			push_error("Dirge Mourners showcase missed the Grief warning or victory.")
			quit(1)
			return
	elif ember_husks:
		if not await _play_ember_husks_showcase():
			push_error("Ember Husks showcase missed the Burst warning or victory.")
			quit(1)
			return
	elif reef_shellbacks:
		if not await _play_reef_shellbacks_showcase():
			push_error("Reef Shellbacks showcase missed the Shell or victory.")
			quit(1)
			return
	elif lantern_wake:
		if not await _play_lantern_wake_showcase():
			push_error("Lantern Wake showcase missed the Lull forecast or victory.")
			quit(1)
			return
	elif slag_hounds:
		if not await _play_slag_hounds_showcase():
			push_error("Slag Hounds showcase missed the Pack forecast or victory.")
			quit(1)
			return
	elif mimic_pool:
		if not await _play_mimic_pool_showcase():
			push_error("Mimic Pool showcase missed the Mimic forecast or victory.")
			quit(1)
			return
	elif vesper_thieves:
		if not await _play_vesper_thieves_showcase():
			push_error("Vesper Thieves showcase missed the Pilfer forecast or victory.")
			quit(1)
			return
	elif kiln_sappers:
		if not await _play_kiln_sappers_showcase():
			push_error("Kiln Sappers showcase missed the fuse forecast or victory.")
			quit(1)
			return
	elif brine_leeches:
		if not await _play_brine_leeches_showcase():
			push_error("Brine Leeches showcase missed the forecast, a Leech heal, or victory.")
			quit(1)
			return
	elif hush_abbess:
		if not await _play_hush_abbess_showcase():
			push_error("Hush Abbess showcase missed the forecast, a silenced Requiem, or victory.")
			quit(1)
			return
	elif knell_echoes:
		if not await _play_knell_echoes_showcase():
			push_error("Knell Echoes showcase missed the forecast, a copied Echo, or victory.")
			quit(1)
			return
	elif casting_crew:
		if not await _play_casting_crew_showcase():
			push_error("Casting Crew showcase missed targeting, the Scorch trade, the crew's guard, or victory.")
			quit(1)
			return
	elif ringfall:
		if not await _play_named("Ringfall") or not await _play_named("Shelter Star"):
			push_error("Rookery showcase could not set its attack and defense Omens.")
			quit(1)
			return
		await _beat(0.62)
		if not await _play_tactical_showcase(["omen_set", "omen_resolve", "block"]):
			push_error("Rookery showcase did not finish the Ringfall sequence.")
			quit(1)
			return
	elif starreader:
		var required := ["omen_set", "omen_resolve", "block"] if stillwater else ["omen_set", "omen_resolve", "guard_break"]
		if not await _play_tactical_showcase(required):
			push_error("Starreader showcase missed the Omen sequence.")
			quit(1)
			return
	elif tideworks:
		if not await _play_tactical_showcase(["follow"]) or not screen.combat.events.any(func(event):
				return event.kind == "play" and event.card == "Pinwheel"):
			push_error("Tideworks showcase missed the starter's Follow and Pinwheel.")
			quit(1)
			return
	elif sporeweave:
		if not await _play_sporeweave_showcase():
			push_error("Sporeweave showcase missed Follow, defense, Poison scaling, or victory.")
			quit(1)
			return
	elif silken_rhythm:
		if not await _play_silken_rhythm_showcase():
			push_error("Silken Rhythm showcase missed Poison copy, Follow guard, or victory.")
			quit(1)
			return
	elif mothbinder:
		var exercised := await _play_tactical_showcase(["follow"] if nightspore else ["follow", "guard_break"])
		if nightspore:
			exercised = exercised and screen.combat.events.any(func(event):
				return event.kind == "damage" and event.target >= 0 and event.source.is_empty())
		if not exercised:
			push_error("Mothbinder showcase missed its Follow combat sequence.")
			quit(1)
			return
	elif crown:
		if not await _play_tactical_showcase(["siphon"]) or not [1, 2].all(func(amount):
				return screen.combat.events.any(func(event): return event.kind == "siphon" and event.amount == amount)):
			push_error("Hollow Crown showcase did not exercise both Siphon outcomes.")
			quit(1)
			return
	elif stormbreak:
		if not await _play_stormbreak_showcase():
			push_error("Stormbreak showcase missed all-enemy Vulnerable, Energy burst, or victory.")
			quit(1)
			return
	elif second_watch:
		if not await _play_second_watch_showcase():
			push_error("Second Watch showcase missed discarded-card return, Nightwatch Block, or victory.")
			quit(1)
			return
	elif last_light:
		if not await _play_last_light_showcase():
			push_error("Last Light showcase missed draw-pile payoffs or victory.")
			quit(1)
			return
	elif cinderwork:
		if not await _play_cinderwork_showcase():
			push_error("Cinderwork showcase missed Breach, Exhaust, or victory.")
			quit(1)
			return
	elif lamplight:
		if not await _play_lamplight_showcase():
			push_error("Lamplight showcase missed Camp Beacon, retained opening Block, or victory.")
			quit(1)
			return
	elif wayfarer:
		if not await _play_wayfarer_showcase():
			push_error("Wayfarer showcase missed its neutral guard, counter, target, or victory.")
			quit(1)
			return
	elif crucible:
		if not await _play_crucible_showcase():
			push_error("Crucible showcase missed partial Quench, Heat carry, Temper, or victory.")
			quit(1)
			return
	elif kiln_reserve:
		if not await _play_kiln_reserve_showcase():
			push_error("Kiln Reserve showcase missed banked Heat, Waterline draw, opening Heat, or victory.")
			quit(1)
			return
	elif forgework:
		screen._end_turn()
		await _beat(1.2)
		if not await _play_named("Undercut") \
				or not screen.combat.events.any(func(event): return event.kind == "guard_break"):
			push_error("Forgework showcase did not interrupt Double Toll with Undercut.")
			quit(1)
			return
		await _beat(1.0)
		if not await _play_tactical_showcase(["strip_block", "temper"]):
			push_error("Forgework showcase did not complete the fight.")
			quit(1)
			return
	elif underworks or glasswright:
		var required_event := "temper" if glasswright else "recoil"
		if not await _play_tactical_showcase([required_event]):
			push_error("Showcase did not exercise " + required_event)
			quit(1)
			return
	else:
		for turn in TURNS:
			for card_name in turn:
				if not await _play_named(card_name):
					push_error("Showcase command unavailable: " + card_name)
					quit(1)
					return
				await _beat(0.46)
			if screen.combat.result != null:
				break
			screen._end_turn()
			await _beat(0.72)
	# Wait for the last presentation beat even when player commands run instantly.
	await create_timer(1.5).timeout
	if screen.combat.result != "victory" or not screen.stage.opponents.all(func(actor): return screen.stage.home[actor].dead):
		push_error("Showcase did not reach the boss's defeat animation.")
		quit(1)
		return
	print("3D showcase ended in victory on turn ", screen.combat.turn, " with ", screen.combat.player.hp, " HP.")
	if measure_frames and not frame_times.is_empty():
		_report_frame_timing()
	quit()

func _play_alarm_bells_showcase() -> bool:
	if screen.combat.potions.size() != 2 or not screen.combat.enemies.all(func(enemy): return enemy.block == 6):
		return false
	if not await _play_named("Hook and Brace", 1) or screen.combat.enemies[1].block != 2 \
			or screen.combat.enemies[1].hp != 25:
		return false
	await _beat(0.63)
	if not await _play_named("Hanging Weight", 1) or screen.combat.enemies[1].hp != 12:
		return false
	await _beat(0.65)
	var won := await _play_tactical_showcase(["block", "sounding_strike", "death"])
	return won and screen.combat.result == "victory"

func _play_heavy_draw_showcase() -> bool:
	if screen.stage.opponents[0].name != "Saltcoil" or screen.combat.turn != 1 \
			or screen.combat.piles.hand.size() != 4 or screen.combat.potions.size() != 2 \
			or not screen.combat.enemies.all(func(enemy): return enemy.block == 6):
		return false
	# Let the visible policy play the opening hand, then inspect the next turn
	# before any draw effects or potion use can change its normal five-card deal.
	if not await _play_tactical_showcase([], 2) or screen.combat.piles.hand.size() != 5:
		return false
	await _beat(0.58)
	var won := await _play_tactical_showcase(["block", "sounding_strike", "death"])
	return won and screen.combat.result == "victory"

func _play_rising_toll_showcase() -> bool:
	if screen.stage.opponents[0].name != "Saltcoil" or screen.combat.turn != 1 \
			or screen.combat.piles.hand.size() != 4 or screen.combat.potions.size() != 2 \
			or screen.combat.potionsRemaining != 1 or screen.combat.turnFourEnemyStrength != 2 \
			or not screen.combat.enemies.all(func(enemy): return enemy.block == 6):
		return false
	if not screen.oath_label.visible or not screen.oath_label.text.contains("1 LEFT") \
			or not screen.oath_label.text.contains("TURN 4"):
		return false
	# Consume one potion in front of the player; the other stays visible but
	# unusable for this fight. The rejected second use must leave state intact.
	screen._on_potion_pressed(0)
	await _beat(0.58)
	if screen.combat.potionsRemaining != 0 or screen.combat.potions[0] != null \
			or screen.combat.potions[1] != "wardglass" or screen.potion_row.get_child_count() != 1:
		return false
	var held_button: Button = screen.potion_row.get_child(0)
	if not held_button.disabled or not held_button.text.contains("Held"):
		return false
	var unchanged: Dictionary = screen.combat.duplicate(true)
	if screen.rules.dispatch(screen.combat, {"type": "potion", "slot": 1}).ok \
			or screen.combat != unchanged:
		return false
	if not await _play_tactical_showcase([], 2) or screen.combat.piles.hand.size() != 5:
		return false
	if not await _play_tactical_showcase([], 4):
		return false
	var living: Array = screen.combat.enemies.filter(func(enemy): return enemy.hp > 0)
	var toll_events: Array = screen.combat.events.filter(func(event):
		return event.kind == "status" and event.get("key", "") == "strength" and event.amount == 2)
	if living.is_empty() or toll_events.size() != living.size() \
			or not living.all(func(enemy): return enemy.status.strength == 2) \
			or not screen.oath_label.text.contains("APPLIED") \
			or not screen.event_label.text.contains("Strength"):
		return false
	await _beat(0.64)
	var won := await _play_tactical_showcase(["sounding_strike", "death"])
	return won and screen.combat.result == "victory" and screen.combat.events.filter(func(event):
		return event.kind == "status" and event.get("key", "") == "strength" and event.amount == 2).size() == toll_events.size()

func _play_final_measure_showcase() -> bool:
	if screen.stage.opponents[0].name != "Saltcoil" or screen.combat.turn != 1 \
			or screen.combat.piles.hand.size() != 4 or screen.combat.potions.size() != 2 \
			or screen.combat.potionsRemaining != 1 or screen.combat.turnFourEnemyStrength != 2 \
			or screen.combat.bossFourthCardBlock != 4 or screen.combat.cardsPlayedThisTurn != 0 \
			or not screen.combat.enemies.all(func(enemy): return enemy.block == 6) \
			or not screen.oath_label.text.contains("Measure 0/4"):
		return false
	# Show that the one-use allowance leaves the second potion held in the belt.
	screen._on_potion_pressed(0)
	await _beat(0.52)
	if screen.combat.potionsRemaining != 0 or screen.combat.potions[1] != "wardglass" \
			or screen.potion_row.get_child_count() != 1 or not screen.potion_row.get_child(0).disabled:
		return false
	var saw_second_draw := false
	var saw_fourth_card := false
	var saw_turn_four := false
	var measured_turns := {}
	for _step in range(100):
		if screen.combat.result != null:
			return screen.combat.result == "victory" and saw_second_draw and saw_fourth_card and saw_turn_four
		var visible: Dictionary = screen.rules.view(screen.combat)
		var action: Dictionary = TacticalPolicy.choose(visible)
		var before_turn: int = screen.combat.turn
		var before_cards: int = screen.combat.cardsPlayedThisTurn
		var before_commands: int = screen.combat.commands.size()
		var before_events: int = screen.combat.events.size()
		match action.type:
			"play":
				screen._on_card_pressed(action.uid)
				if action.has("target"):
					await _beat(0.15)
					screen._on_enemy_pressed(action.target)
			"end":
				screen._end_turn()
			_:
				return false
		if screen.combat.commands.size() != before_commands + 1:
			return false
		await _beat(0.92 if action.type == "end" else 0.36)
		var new_events: Array = screen.combat.events.slice(before_events)
		var measures: Array = new_events.filter(func(event): return event.kind == "final_measure")
		if action.type == "play":
			if screen.combat.cardsPlayedThisTurn != before_cards + 1:
				return false
			if before_cards == 3 and screen.combat.result == null:
				if measures.size() != 1 or measured_turns.has(before_turn) \
						or measures[0].amount != 4 or not screen.oath_label.text.contains("Measure done") \
						or not screen.event_label.text.contains("Final Measure"):
					return false
				measured_turns[before_turn] = true
				saw_fourth_card = true
				var living: Array = screen.combat.enemies.filter(func(enemy): return enemy.hp > 0)
				var measure_index: int = new_events.find(measures[0])
				if new_events.size() != measure_index + living.size() + 1:
					return false
				for enemy_index in range(living.size()):
					var block_event: Dictionary = new_events[measure_index + enemy_index + 1]
					if block_event.kind != "block" or block_event.amount != 4 \
							or block_event.actor != living[enemy_index].name or living[enemy_index].block < 4:
						return false
			elif not measures.is_empty():
				return false
		elif not measures.is_empty() or screen.combat.cardsPlayedThisTurn != 0 and screen.combat.result == null:
			return false
		if before_turn == 1 and screen.combat.turn == 2:
			saw_second_draw = screen.combat.piles.hand.size() == 5
			if not saw_second_draw:
				return false
		if before_turn == 3 and screen.combat.turn == 4:
			var living: Array = screen.combat.enemies.filter(func(enemy): return enemy.hp > 0)
			saw_turn_four = not living.is_empty() and living.all(func(enemy): return enemy.status.strength == 2) \
				and screen.oath_label.text.contains("TOLL APPLIED")
			if not saw_turn_four:
				return false
	return false

func _play_silken_rhythm_showcase() -> bool:
	if screen.combat.encounter != "kiln_choir" or screen.combat.enemies.size() != 2 \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "silkenrhythm" \
				and preset.character == Characters.MOTHBINDER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["mothSilkenRhythm", "mothTack", "mothSporeRelay", "mothDarningLunge",
			"mothSoftLanding"].all(func(id): return opening.any(func(card): return card.card == id)):
		return false
	for id in ["mothDarningLunge", "mothGossamerGuard", "mothSporeRelay",
			"mothSoftLanding", "mothWidowcut", "mothSilkenRhythm"]:
		var face: String = screen.effect_text(screen.card_definitions[id].effects,
			screen.card_definitions, id != "mothSilkenRhythm")
		if face.split("\n").size() > 4:
			return false
		for line in face.split("\n"):
			if line.length() > 28:
				return false
	var relay: Dictionary = opening.filter(func(card): return card.card == "mothSporeRelay")[0]
	var rhythm: Dictionary = opening.filter(func(card): return card.card == "mothSilkenRhythm")[0]
	if not screen.effect_text(relay.effects, screen.card_definitions, true).contains("Spread up to 3 Poison") \
			or not screen._card_tooltip(relay).contains("The source keeps its Poison") \
			or not screen.effect_text(rhythm.effects, screen.card_definitions).contains("First Follow each turn"):
		return false
	if not await _play_named("Silken Rhythm") or screen.combat.player.block != 4 \
			or screen.rules.view(screen.combat).get("follow_guard", 0) != 3:
		return false
	await _beat(0.55)
	if not await _play_named("Tack Stitch") or screen.combat.enemies[0].hp <= 0:
		return false
	await _beat(0.54)
	var relay_ready: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "mothSporeRelay")[0]
	if not relay_ready.target or screen.rules.view(screen.combat).get("follow_guard", 0) != 3:
		return false
	var ready_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == relay_ready.uid:
			ready_tip = button.tooltip_text.contains("Silken Rhythm ready: +3 Block after play")
	if not ready_tip:
		return false
	var before_relay: int = screen.combat.events.size()
	if not await _play_named("Spore Relay") or screen.combat.enemies[0].status.poison != 2 \
			or screen.combat.enemies[1].status.poison != 2 \
			or screen.combat.player.block != 11:
		return false
	var relay_events: Array = screen.combat.events.slice(before_relay)
	var copy_index := -1
	var guard_index := -1
	var recipient_status := -1
	var move_index := -1
	var relic_index := -1
	for index in range(relay_events.size()):
		if relay_events[index].kind == "poison_copy":
			copy_index = index
		elif relay_events[index].kind == "follow_guard":
			guard_index = index
		elif relay_events[index].kind == "status" and relay_events[index].actor == screen.combat.enemies[1].name:
			recipient_status = index
		elif relay_events[index].kind == "move" and relay_events[index].uid == relay.uid:
			move_index = index
		elif relay_events[index].kind == "relic" and relay_events[index].id == "spindleCharm":
			relic_index = index
	if copy_index < 0 or recipient_status != copy_index + 1 or move_index < 0 \
			or relic_index <= move_index or guard_index <= relic_index \
			or relay_events[copy_index].target != 0 or relay_events[copy_index].amount != 2 \
			or relay_events[copy_index].recipients != 1 \
			or relay_events[guard_index].source != "Silken Rhythm" \
			or relay_events[guard_index].amount != 3 \
			or not screen.event_label.text.contains("Copied 2 Poison") \
			or not screen.event_label.text.contains("+3 Block after Follow"):
		return false
	await _beat(0.65)
	var before_lunge: int = screen.combat.events.size()
	if not await _play_named("Darning Lunge") \
			or not screen.combat.events.slice(before_lunge).any(func(event): return event.kind == "follow" \
				and event.after == "skill") \
			or screen.combat.events.filter(func(event): return event.kind == "follow_guard").size() != 1 \
			or screen.rules.view(screen.combat).get("follow_guard", 0) != 0:
		return false
	await _beat(0.64)
	screen._end_turn()
	await _beat(1.16)
	var second_hand: Array = screen.rules.view(screen.combat).hand
	if screen.combat.turn != 2 or screen.rules.view(screen.combat).get("follow_guard", 0) != 3 \
			or not second_hand.any(func(card): return card.card == "mothSoftLanding"):
		return false
	var attacks: Array = second_hand.filter(func(card): return card.type == "attack" and card.cost <= screen.combat.energy)
	if attacks.is_empty():
		return false
	if not await _play_named(attacks[0].name) or screen.combat.enemies[0].hp <= 0:
		return false
	await _beat(0.57)
	var before_landing: int = screen.combat.events.size()
	if not await _play_named("Soft Landing"):
		return false
	var landing_events: Array = screen.combat.events.slice(before_landing)
	if landing_events.filter(func(event): return event.kind == "follow_guard" \
			and event.source == "Silken Rhythm" and event.amount == 3).size() != 1 \
			or screen.combat.events.filter(func(event): return event.kind == "follow_guard").size() != 2 \
			or screen.rules.view(screen.combat).get("follow_guard", 0) != 0:
		return false
	print("Spore Relay kept 2 Poison on its source and copied 2 to the other Choir member; Silken Rhythm guarded once on each of two turns.")
	await _beat(0.62)
	return await _play_tactical_showcase(["poison_copy", "follow_guard", "death"]) \
		and screen.combat.result == "victory" \
		and screen.combat.events.filter(func(event): return event.kind == "death").size() == 2

func _play_sporeweave_showcase() -> bool:
	if screen.stage.hero.name != "Mothbinder" or screen.stage.opponents[0].name != "DrownedCarillon" \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "sporeweave" \
				and preset.character == Characters.MOTHBINDER):
		return false
	var saw_crossweave := false
	var saw_tack_follow := false
	var saw_dustfall := false
	var saw_scaled_briar := false
	for _step in range(85):
		if screen.combat.result != null:
			return screen.combat.result == "victory" and saw_crossweave and saw_tack_follow \
				and saw_dustfall and saw_scaled_briar
		var visible: Dictionary = screen.rules.view(screen.combat)
		var action: Dictionary = {}
		var preferred: Array[String] = []
		if not saw_tack_follow and visible.get("last_card_type", "") == "skill":
			preferred.append("mothTack")
		if not saw_crossweave:
			preferred.append("mothCrossweave")
		if not saw_dustfall:
			preferred.append("mothDustfall")
		if not saw_scaled_briar and visible.enemies[0].status.poison > 0:
			preferred.append("mothBriarPiercer")
		for id in preferred:
			for card in visible.hand:
				if card.card == id and card.cost <= visible.energy:
					action = {"type": "play", "uid": card.uid}
					if card.target:
						action["target"] = 0
					break
			if not action.is_empty():
				break
		if action.is_empty():
			# Keep Briar for a poisoned target so the showcase can show its
			# extra damage; the policy still chooses every other visible action.
			var choices := visible.duplicate(true)
			if not saw_scaled_briar:
				choices.hand = choices.hand.filter(func(card): return card.card != "mothBriarPiercer")
			action = TacticalPolicy.choose(choices)
		var before_commands: int = screen.combat.commands.size()
		var before_events: int = screen.combat.events.size()
		var card_id := ""
		var predicted_scaled := 0
		var predicted_plain := 0
		if action.type == "play":
			for card in visible.hand:
				if card.uid == action.uid:
					card_id = card.card
					break
			if card_id == "mothBriarPiercer" and visible.enemies[0].status.poison > 0:
				var instance: Dictionary = screen.combat.piles.hand.filter(func(item): return item.uid == action.uid)[0]
				var plain_state: Dictionary = screen.combat.duplicate(true)
				plain_state.enemies[0].status.poison = 0
				var scaled_hits: Array = screen.rules.preview(screen.combat, instance, 0)
				var plain_hits: Array = screen.rules.preview(plain_state, instance, 0)
				if not scaled_hits.is_empty() and not plain_hits.is_empty():
					predicted_scaled = scaled_hits[0].amount
					predicted_plain = plain_hits[0].amount
		match action.type:
			"play":
				screen._on_card_pressed(action.uid)
				if action.has("target"):
					await _beat(0.15)
					screen._on_enemy_pressed(action.target)
			"potion":
				screen._on_potion_pressed(action.slot)
			"end":
				screen._end_turn()
			_:
				return false
		if screen.combat.commands.size() != before_commands + 1:
			return false
		await _beat(0.92 if action.type == "end" else 0.36)
		var events: Array = screen.combat.events.slice(before_events)
		if card_id == "mothCrossweave" and events.any(func(event):
			return event.kind == "block" and event.actor == screen.combat.player.name and event.amount >= 6):
			saw_crossweave = true
		if card_id == "mothTack" and events.any(func(event):
			return event.kind == "follow" and event.after == "skill") and events.any(func(event):
			return event.kind == "block" and event.actor == screen.combat.player.name and event.amount >= 2):
			saw_tack_follow = true
		if card_id == "mothDustfall" and events.any(func(event):
			return event.kind == "status" and event.key == "poison" and event.amount == 4):
			saw_dustfall = true
		if card_id == "mothBriarPiercer" and predicted_scaled > predicted_plain and predicted_scaled > 0 \
				and events.any(func(event): return event.kind == "damage" and event.target == 0 \
					and event.amount == predicted_scaled):
			print("Briar Piercer dealt ", predicted_scaled, " HP (", predicted_plain,
				" without Poison; target had ", visible.enemies[0].status.poison, " Poison).")
			saw_scaled_briar = true
	return false

func _play_kiln_reserve_showcase() -> bool:
	if screen.combat.encounter != "carillon" or screen.combat.player.heat != 2 \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "kilnreserve" \
				and preset.character == Characters.GLASSWRIGHT):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["glassKilnReserve", "glassBellowsPin", "glassHeatSink", "glassWaterline"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	var sink: Dictionary = opening.filter(func(card): return card.card == "glassHeatSink")[0]
	var waterline: Dictionary = opening.filter(func(card): return card.card == "glassWaterline")[0]
	var water_face: String = screen.effect_text(waterline.effects, screen.card_definitions)
	var quake_face: String = screen.effect_text(screen.card_definitions.glassPrismQuake.effects,
		screen.card_definitions, true)
	var compact_faces := true
	for line in water_face.split("\n"):
		if line.length() > 25:
			compact_faces = false
	for line in quake_face.split("\n"):
		if line.length() > 25:
			compact_faces = false
	if not screen.effect_text(sink.effects, screen.card_definitions).contains("+1 per held Heat") \
			or not water_face.contains("Draw 1 at 2+") \
			or water_face.split("\n").size() != 4 or quake_face.split("\n").size() != 4 \
			or not compact_faces \
			or not screen._card_tooltip(waterline).contains("after the Block gain"):
		return false
	var empty_draw_view: Dictionary = screen.rules.view(screen.combat).duplicate(true)
	empty_draw_view.counts.draw = 0
	empty_draw_view.counts.discard = 0
	screen._render_hand(empty_draw_view)
	var empty_draw_hint := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == waterline.uid:
			empty_draw_hint = button.tooltip_text.contains("No card available to draw")
	screen._render_hand(screen.rules.view(screen.combat))
	if not empty_draw_hint:
		return false
	if not await _play_named("Kiln Reserve") or screen.combat.player.block != 4 \
			or screen.combat.piles.powers.size() != 1 \
			or screen.combat.events.any(func(event): return event.kind == "opening_heat"):
		return false
	await _beat(0.58)
	if not await _play_named("Bellows Pin") or screen.combat.player.heat != 3 \
			or screen.combat.player.block != 8:
		return false
	await _beat(0.58)
	var sink_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == sink.uid:
			sink_tip = button.tooltip_text.contains("Current Heat adds 3 Block and stays available")
	if not sink_tip:
		return false
	var before_sink: int = screen.combat.events.size()
	if not await _play_named("Heat Sink") or screen.combat.player.heat != 3 \
			or screen.combat.player.block != 17:
		return false
	var sink_events: Array = screen.combat.events.slice(before_sink)
	var bank_index := -1
	for index in range(sink_events.size()):
		if sink_events[index].kind == "banked_heat":
			bank_index = index
	if bank_index < 0 or bank_index + 1 >= sink_events.size() \
			or sink_events[bank_index].amount != 3 \
			or sink_events[bank_index + 1].kind != "block" \
			or sink_events[bank_index + 1].amount != 9 \
			or not screen.event_label.text.contains("Held Heat  ·  +3 Block"):
		return false
	await _beat(0.60)
	var waterline_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == waterline.uid:
			waterline_tip = button.tooltip_text.contains("Now: spend 3 Heat, +6 Block") \
				and button.tooltip_text.contains("Draw 1 after Block")
	if not waterline_tip:
		return false
	var hand_before: int = screen.combat.piles.hand.size()
	var draw_before: int = screen.combat.piles.draw.size()
	var before_waterline: int = screen.combat.events.size()
	if not await _play_named("Waterline") or screen.combat.player.heat != 0 \
			or screen.combat.player.block != 28 \
			or screen.combat.piles.hand.size() != hand_before \
			or screen.combat.piles.draw.size() != draw_before - 1:
		return false
	var water_events: Array = screen.combat.events.slice(before_waterline)
	var quench_index := -1
	for index in range(water_events.size()):
		if water_events[index].kind == "quench":
			quench_index = index
	if quench_index < 1 or quench_index + 2 >= water_events.size() \
			or water_events[quench_index - 1].kind != "block" \
			or water_events[quench_index - 1].amount != 5 \
			or water_events[quench_index].amount != 3 \
			or water_events[quench_index + 1].kind != "block" \
			or water_events[quench_index + 1].amount != 6 \
			or water_events[quench_index + 2].kind != "quench_draw" \
			or water_events[quench_index + 2].amount != 1 \
			or not screen.event_label.text.contains("Quench drew 1 card"):
		return false
	await _beat(0.62)
	for expected_turn in [2, 3]:
		var before_turn: int = screen.combat.events.size()
		var heat_before: int = screen.combat.player.heat
		screen._end_turn()
		await _beat(1.18)
		var turn_events: Array = screen.combat.events.slice(before_turn)
		var heat_index := -1
		var turn_index := -1
		for index in range(turn_events.size()):
			if turn_events[index].kind == "opening_heat":
				heat_index = index
			elif turn_events[index].kind == "turn" and turn_events[index].turn == expected_turn:
				turn_index = index
		if screen.combat.turn != expected_turn or screen.combat.player.heat != heat_before + 1 \
				or heat_index < 0 or heat_index >= turn_index \
				or turn_events[heat_index].source != "Kiln Reserve" \
				or turn_events[heat_index].amount != 1 \
				or not screen.event_label.text.contains("+1 Heat before draw"):
			return false
	print("Kiln Reserve kept 3 Heat for +3 Heat Sink Block, spent 3 for Waterline's draw, then gained opening Heat on turns 2 and 3.")
	await _beat(0.64)
	var before_policy: int = screen.combat.events.size()
	var won := await _play_tactical_showcase(["banked_heat", "quench_draw", "opening_heat", "temper", "death"])
	var later_tempers: Array = screen.combat.events.slice(before_policy).filter(
		func(event): return event.kind == "temper")
	if not won or screen.combat.result != "victory" or later_tempers.is_empty():
		return false
	print("Later Temper spent %d regenerated Heat before victory." % later_tempers[0].amount)
	return true

func _play_crucible_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" or screen.combat.player.heat != 2 \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "crucible" \
				and preset.character == Characters.GLASSWRIGHT):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand.map(func(card): return card.card)
	if not ["glassBasin", "glassFlueDraft", "glassCinderEtch"].all(func(id): return id in opening):
		return false
	var before_events: int = screen.combat.events.size()
	if not await _play_named("Quench Basin") or screen.combat.player.heat != 0:
		return false
	var basin_events: Array = screen.combat.events.slice(before_events)
	var basin_base_block: int = screen.card_definitions.glassBasin.effects[0].amount
	if not basin_events.any(func(event): return event.kind == "quench" and event.amount == 2) \
			or basin_events.filter(func(event): return event.kind == "block" \
				and event.actor == screen.combat.player.name).map(func(event): return event.amount) != [
				basin_base_block, 2 * Characters.QUENCH_BLOCK_PER_HEAT] \
			or not screen.heat_label.text.contains("HEAT  0") \
			or not screen.event_label.text.contains("Quenched 2 Heat"):
		return false
	await _beat(0.55)
	if not await _play_named("Flue Draft") or not await _play_named("Cinder Etch") \
			or screen.combat.player.heat != 2:
		return false
	await _beat(0.62)
	screen._end_turn()
	await _beat(1.22)
	if screen.combat.turn != 2 or screen.combat.player.heat != 2 \
			or not screen.heat_label.text.contains("HEAT  2") \
			or screen.stage.crucible_light.light_energy <= 0.0:
		return false
	var before_temper: int = screen.combat.events.size()
	var throughdraft: Dictionary = screen.card_definitions.glassThroughdraft
	var heat_gain: int = throughdraft.effects.filter(func(effect): return effect.kind == "heat")[0].amount
	var temper_cost: int = throughdraft.effects.filter(func(effect): return effect.kind == "temper")[0].amount
	if not await _play_named("Throughdraft") or screen.combat.player.heat != 2 + heat_gain - temper_cost:
		return false
	var temper_events: Array = screen.combat.events.slice(before_temper)
	if not temper_events.any(func(event): return event.kind == "heat" and event.amount == heat_gain) \
			or not temper_events.any(func(event): return event.kind == "temper" and event.amount == temper_cost):
		return false
	print("Crucible spent 2 starting Heat on Quench, carried 2 rebuilt Heat, then fully Tempered with ",
		temper_cost, ".")
	await _beat(0.58)
	return await _play_tactical_showcase(["quench", "temper", "death"]) and screen.combat.result == "victory"

func _play_wayfarer_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or screen.combat.get("character", Characters.BELLKEEPER) != Characters.BELLKEEPER \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "wayfarer" \
				and preset.get("character", Characters.BELLKEEPER) == Characters.BELLKEEPER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["neutralWaypostLantern", "neutralBulwarkLash", "neutralSignalFire", "hookAndBrace"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	for card in opening:
		if card.card.begins_with("neutral") and (card.character != Characters.NEUTRAL \
				or not screen._card_tooltip(card).contains("Any character can play")):
			return false
	var before_events: int = screen.combat.events.size()
	if not await _play_named("Waypost Lantern"):
		return false
	var waypost_events: Array = screen.combat.events.slice(before_events)
	if screen.combat.player.block != 6 or screen.combat.enemies[0].status.weak != 1 \
			or not waypost_events.any(func(event): return event.kind == "block" \
			and event.actor == screen.combat.player.name and event.amount == 6) \
			or not waypost_events.any(func(event): return event.kind == "status" and event.key == "weak" \
				and event.actor == screen.combat.enemies[0].name):
		return false
	await _beat(0.52)
	if not await _play_named("Hook and Brace") or screen.combat.player.block != 10:
		return false
	var lash: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "neutralBulwarkLash")[0]
	var instance: Dictionary = screen.combat.piles.hand.filter(func(item): return item.uid == lash.uid)[0]
	var boosted: Array = screen.rules.preview(screen.combat, instance, 0)
	var bare_state: Dictionary = screen.combat.duplicate(true)
	bare_state.player.block = 0
	var bare: Array = screen.rules.preview(bare_state, instance, 0)
	if boosted.is_empty() or bare.is_empty() or boosted[0].amount != 13 or bare[0].amount != 8:
		return false
	before_events = screen.combat.events.size()
	if not await _play_named("Bulwark Lash") or screen.combat.player.block != 10:
		return false
	var lash_events: Array = screen.combat.events.slice(before_events)
	if not lash_events.any(func(event): return event.kind == "damage" and event.target == 0 \
			and event.amount == boosted[0].amount):
		return false
	await _beat(0.59)
	if not await _play_named("Spark Vial") or screen.combat.energy < 2:
		return false
	var signal_cards: Array = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "neutralSignalFire")
	if signal_cards.size() != 1 or not signal_cards[0].target:
		return false
	var before_commands: int = screen.combat.commands.size()
	before_events = screen.combat.events.size()
	screen._on_card_pressed(signal_cards[0].uid)
	if screen.selected_uid != signal_cards[0].uid or screen.combat.commands.size() != before_commands:
		return false
	await _beat(0.18)
	screen._on_enemy_pressed(0)
	var signal_events: Array = screen.combat.events.slice(before_events)
	if screen.combat.commands.size() != before_commands + 1 or screen.combat.commands[-1].target != 0 \
			or not signal_events.any(func(event): return event.kind == "damage" and event.target == 0 \
				and event.amount > 0) \
			or not signal_events.any(func(event): return event.kind == "status" \
				and event.key == "vulnerable" and event.amount == 2 \
				and event.actor == screen.combat.enemies[0].name):
		return false
	if reduce_motion_showcase and (not screen.stage.reduced_motion \
			or (screen.feedback_tween != null and screen.feedback_tween.is_valid())):
		return false
	print("Wayfarer guard held 10 Block; Bulwark Lash dealt ", boosted[0].amount,
		" HP versus ", bare[0].amount, " without Block; Signal Fire targeted Vulnerable.")
	await _beat(0.65)
	return await _play_tactical_showcase(["block", "damage", "death"]) and screen.combat.result == "victory"

func _play_lamplight_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or screen.combat.get("character", Characters.BELLKEEPER) != Characters.BELLKEEPER \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "lamplight" \
				and preset.get("character", Characters.BELLKEEPER) == Characters.BELLKEEPER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["neutralCampBeacon", "neutralAnchorPin", "neutralCouriersFold"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	var beacon: Dictionary = opening.filter(func(card): return card.card == "neutralCampBeacon")[0]
	if not screen.effect_text(beacon.effects, screen.card_definitions).contains("Turn start: 2 Block") \
			or not screen._card_tooltip(beacon).contains("before drawing"):
		return false
	if not await _play_named("Camp Beacon") or screen.combat.player.block != 3 \
			or screen.combat.piles.powers.size() != 1:
		return false
	await _beat(0.64)
	if not await _play_named("Crossing Toll"):
		return false
	await _beat(0.66)
	var before_events: int = screen.combat.events.size()
	screen._end_turn()
	await _beat(1.28)
	var turn_events: Array = screen.combat.events.slice(before_events)
	var guard_index := -1
	var turn_index := -1
	for index in range(turn_events.size()):
		if turn_events[index].kind == "retain_guard":
			guard_index = index
		elif turn_events[index].kind == "turn" and turn_events[index].turn == 2:
			turn_index = index
	if screen.combat.turn != 2 or screen.combat.player.block != 6 \
			or screen.combat.piles.hand.size() != 7 or guard_index < 0 or guard_index + 1 >= turn_index \
			or turn_events[guard_index].source != "Camp Beacon" \
			or turn_events[guard_index].amount != 6 or turn_events[guard_index].retained != 2 \
			or turn_events[guard_index + 1].kind != "block" \
			or turn_events[guard_index + 1].amount != 6 \
			or not screen.event_label.text.contains("+6 Block from 2 held"):
		return false
	var next_hand: Array = screen.rules.view(screen.combat).hand
	if not ["neutralAnchorPin", "neutralCouriersFold"].all(
			func(id): return next_hand.any(func(card): return card.card == id)):
		return false
	print("Camp Beacon converted two retained cards into 6 opening Block before the turn-two draw.")
	await _beat(0.58)
	return await _play_tactical_showcase(["retain_guard", "block", "death"]) and screen.combat.result == "victory"

func _play_cinderwork_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "cinderwork"):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["temperedBearing", "spareCasting", "bellHammer", "closeShutters"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	var shutters: Dictionary = opening.filter(func(card): return card.card == "closeShutters")[0]
	var bearing: Dictionary = opening.filter(func(card): return card.card == "temperedBearing")[0]
	if not screen.effect_text(bearing.effects, screen.card_definitions).contains(
			"First played Exhaust each turn") \
			or not screen._card_tooltip(bearing).contains("after that card moves"):
		return false
	if not await _play_named("Tempered Bearing") or screen.combat.player.block != 4 \
			or screen.rules.view(screen.combat).get("exhaust_strength", 0) != 1:
		return false
	await _beat(0.55)
	var hammer: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "bellHammer")[0]
	if not await _play_named("Bell Hammer") \
			or not screen.combat.piles.discard.any(func(card): return card.uid == hammer.uid):
		return false
	await _beat(0.50)
	var casting: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "spareCasting")[0]
	var ready_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == casting.uid:
			ready_tip = button.tooltip_text.contains("Tempered Bearing ready: +1 Strength after play")
	if not ready_tip:
		return false
	var before_cast: int = screen.combat.events.size()
	if not await _play_named("Spare Casting") or screen.combat.piles.exhaust.size() != 1 \
			or screen.combat.player.status.strength != 1 \
			or screen.combat.energy != 1:
		return false
	var cast_events: Array = screen.combat.events.slice(before_cast)
	var strength_index := -1
	var move_index := -1
	for index in range(cast_events.size()):
		if cast_events[index].kind == "exhaust_strength":
			strength_index = index
		elif cast_events[index].kind == "move" and cast_events[index].uid == casting.uid:
			move_index = index
	if move_index < 0 or strength_index <= move_index or strength_index + 1 >= cast_events.size() \
			or cast_events[strength_index].source != "Tempered Bearing" \
			or cast_events[strength_index].amount != 1 \
			or cast_events[strength_index + 1].kind != "status" \
			or not screen.event_label.text.contains("+1 Strength from Exhaust"):
		return false
	await _beat(0.60)
	var splinters: Array = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "copperSplinter")
	if splinters.size() != 2 or not await _play_named("Copper Splinter") \
			or screen.combat.piles.exhaust.size() != 2 \
			or screen.combat.player.status.strength != 1 \
			or screen.combat.events.filter(func(event): return event.kind == "exhaust_strength").size() != 1:
		return false
	await _beat(0.62)
	screen._end_turn()
	await _beat(1.18)
	var next_hand: Array = screen.rules.view(screen.combat).hand
	if screen.combat.turn != 2 or screen.combat.enemies[0].block != 14 \
			or not ["breachPlate", "bellowsRam", "cinderMaul", "ashLedger"].all(
				func(id): return next_hand.any(func(card): return card.card == id)):
		return false
	var ram: Dictionary = next_hand.filter(func(card): return card.card == "bellowsRam")[0]
	if not screen.effect_text(ram.effects, screen.card_definitions).contains(
			"If this card breaks Block") \
			or not screen._card_tooltip(ram).contains("last Block"):
		return false
	if not await _play_named("Breach Plate") or screen.combat.enemies[0].block != 7 \
			or screen.combat.player.block != 5 or screen.combat.energy != 2:
		return false
	await _beat(0.62)
	var draw_before_ram: int = screen.combat.piles.draw.size()
	var events_before_ram: int = screen.combat.events.size()
	if not await _play_named("Bellows Ram") or screen.combat.enemies[0].block != 0 \
			or screen.combat.energy != 2 or screen.combat.piles.draw.size() != draw_before_ram - 1:
		return false
	var ram_events: Array = screen.combat.events.slice(events_before_ram)
	var burst_index := -1
	var damage_index := -1
	for index in range(ram_events.size()):
		if ram_events[index].kind == "breach_bonus":
			burst_index = index
		elif ram_events[index].kind == "damage":
			damage_index = index
	if damage_index < 0 or burst_index <= damage_index \
			or ram_events[burst_index].target != 0 \
			or not screen.event_label.text.contains("Block breached  ·  +1 Energy, draw 1"):
		return false
	await _beat(0.65)
	var maul: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "cinderMaul")[0]
	var instance: Dictionary = screen.combat.piles.hand.filter(func(card): return card.uid == maul.uid)[0]
	var boosted: Array = screen.rules.preview(screen.combat, instance, 0)
	var bare_state: Dictionary = screen.combat.duplicate(true)
	bare_state.piles.exhaust.clear()
	var bare: Array = screen.rules.preview(bare_state, instance, 0)
	if boosted.size() != 1 or bare.size() != 1 or boosted[0].amount <= bare[0].amount:
		return false
	var block_before_maul: int = screen.combat.player.block
	if not await _play_named("Cinder Maul") or screen.combat.player.block != block_before_maul + 5 \
			or screen.combat.energy != 1:
		return false
	await _beat(0.64)
	var ledger: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "ashLedger")[0]
	if ledger.exhaust_candidate != "Close Shutters":
		return false
	var ledger_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == ledger.uid:
			ledger_tip = button.tooltip_text.contains("Can exhaust now: Close Shutters")
	if not ledger_tip:
		return false
	var before_ledger: int = screen.combat.events.size()
	if not await _play_named("Ash Ledger") or screen.combat.player.status.strength != 1 \
			or screen.combat.piles.exhaust.size() != 3:
		return false
	var ledger_events: Array = screen.combat.events.slice(before_ledger).filter(
		func(event): return event.kind == "exhaust_basic")
	if ledger_events.size() != 1 or ledger_events[0].card != "Close Shutters" \
			or ledger_events[0].uid != shutters.uid \
			or not screen.event_label.text.contains("Exhausted Close Shutters from discard"):
		return false
	print("Cinderwork broke 14 Block for Bellows Ram refill, gained Strength from Spare Casting, and made Cinder Maul %d vs %d damage with 2 Exhaust." % [
		boosted[0].amount, bare[0].amount])
	await _beat(0.62)
	return await _play_tactical_showcase(["breach_bonus", "exhaust_strength", "exhaust_basic", "death"]) \
		and screen.combat.result == "victory"

func _play_last_light_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "lastlight"):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["neutralLastLight", "neutralPackframe", "neutralInkknife", "neutralWaystone"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	var packframe: Dictionary = opening.filter(func(card): return card.card == "neutralPackframe")[0]
	var last_light_card: Dictionary = opening.filter(func(card): return card.card == "neutralLastLight")[0]
	if packframe.draw_bonus != 4 or last_light_card.draw_bonus != 0 \
			or not screen.effect_text(packframe.effects, screen.card_definitions).contains(
				"+1 per 2 in draw (max +6)") \
			or not screen.effect_text(last_light_card.effects, screen.card_definitions).contains(
				"+6 if draw pile empty"):
		return false
	var pack_tooltip := false
	var light_tooltip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == packframe.uid:
			pack_tooltip = button.tooltip_text.contains("8 cards, +4 Block before drawing")
		elif button.get_meta("card_uid", -1) == last_light_card.uid:
			light_tooltip = button.tooltip_text.contains("8 cards, +0 damage")
	if not pack_tooltip or not light_tooltip or screen.combat.piles.draw.size() != 8:
		return false
	var before_pack: int = screen.combat.events.size()
	if not await _play_named("Packframe") or screen.combat.player.block != 9 \
			or screen.combat.piles.draw.size() != 7:
		return false
	var pack_events: Array = screen.combat.events.slice(before_pack)
	var pack_index := -1
	for index in range(pack_events.size()):
		if pack_events[index].kind == "draw_bonus":
			pack_index = index
	if pack_index < 0 or pack_index + 1 >= pack_events.size() \
			or pack_events[pack_index].effect != "block_deep_draw" \
			or pack_events[pack_index].remaining != 8 or pack_events[pack_index].amount != 4 \
			or pack_events[pack_index + 1].kind != "block" \
			or pack_events[pack_index + 1].amount != 9 \
			or not screen.event_label.text.contains("Draw pile 8  ·  +4 Block"):
		return false
	await _beat(0.60)
	if not await _play_named("Waystone") or screen.combat.player.block != 13 \
			or screen.combat.player.status.strength != 1 or screen.combat.player.status.dexterity != 1:
		return false
	await _beat(0.55)
	if not await _play_named("Inkknife") or screen.combat.piles.draw.size() != 6:
		return false
	await _beat(0.58)
	screen._end_turn()
	await _beat(1.15)
	var turn_two: Array = screen.rules.view(screen.combat).hand
	if screen.combat.turn != 2 or screen.combat.piles.draw.size() != 1 \
			or not turn_two.any(func(card): return card.uid == last_light_card.uid and card.draw_bonus == 0) \
			or not turn_two.any(func(card): return card.card == "hangingWeight"):
		return false
	if not await _play_named("Hanging Weight") or screen.combat.enemies[0].block != 0:
		return false
	await _beat(0.58)
	var instance: Dictionary = screen.combat.piles.hand.filter(
		func(card): return card.uid == last_light_card.uid)[0]
	var base_hits: Array = screen.rules.preview(screen.combat, instance, 0)
	if base_hits.size() != 1 or base_hits[0].amount != 8:
		return false
	if not await _play_named("Spark Vial") or screen.combat.piles.draw.size() != 0:
		return false
	var ready: Array = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.uid == last_light_card.uid)
	if ready.size() != 1 or ready[0].draw_bonus != 6:
		return false
	light_tooltip = false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == last_light_card.uid:
			light_tooltip = button.tooltip_text.contains("0 cards, +6 damage")
	if not light_tooltip:
		return false
	var bonus_hits: Array = screen.rules.preview(screen.combat, instance, 0)
	if bonus_hits.size() != 1 or bonus_hits[0].amount != 14 \
			or bonus_hits[0].amount != base_hits[0].amount + 6:
		return false
	await _beat(0.64)
	var before_light: int = screen.combat.events.size()
	if not await _play_named("Last Light"):
		return false
	var light_events: Array = screen.combat.events.slice(before_light)
	var bonus_index := -1
	for index in range(light_events.size()):
		if light_events[index].kind == "draw_bonus":
			bonus_index = index
	if bonus_index < 0 or bonus_index + 1 >= light_events.size() \
			or light_events[bonus_index].effect != "attack_empty_draw" \
			or light_events[bonus_index].remaining != 0 or light_events[bonus_index].amount != 6 \
			or light_events[bonus_index + 1].kind != "damage" \
			or light_events[bonus_index + 1].amount != bonus_hits[0].amount \
			or not screen.event_label.text.contains("Draw pile 0  ·  +6 damage"):
		return false
	print("Packframe gained 9 Block from 8 cards before drawing; Last Light rose from %d to %d damage at empty draw." % [
		base_hits[0].amount, bonus_hits[0].amount])
	await _beat(0.64)
	return await _play_tactical_showcase(["draw_bonus", "death"]) and screen.combat.result == "victory"

func _play_second_watch_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "secondwatch"):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["neutralInkknife", "neutralHookline", "neutralRepriseStrike",
			"neutralShelterRoll", "neutralNightwatchStandard"].all(
			func(id): return opening.any(func(card): return card.card == id)):
		return false
	var ink_uid: int = opening.filter(func(card): return card.card == "neutralInkknife")[0].uid
	var hook_uid: int = opening.filter(func(card): return card.card == "neutralHookline")[0].uid
	var standard: Dictionary = opening.filter(func(card): return card.card == "neutralNightwatchStandard")[0]
	if not screen.effect_text(standard.effects, screen.card_definitions).contains(
			"Turn start: 1 Block") or not screen._card_tooltip(standard).contains("before drawing"):
		return false
	if not await _play_named("Nightwatch Standard") or screen.combat.player.block != 5 \
			or screen.combat.piles.powers.size() != 1:
		return false
	await _beat(0.55)
	if not await _play_named("Inkknife") \
			or not screen.combat.piles.discard.any(func(card): return card.uid == ink_uid):
		return false
	await _beat(0.50)
	var hookline: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "neutralHookline")[0]
	if hookline.return_candidate != "Inkknife":
		return false
	var candidate_tooltip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == hook_uid:
			candidate_tooltip = button.tooltip_text.contains("Can return now: Inkknife")
	if not candidate_tooltip:
		return false
	var before_return: int = screen.combat.events.size()
	if not await _play_named("Hookline"):
		return false
	var returned: Array = screen.combat.events.slice(before_return).filter(
		func(event): return event.kind == "return_discard")
	if returned.size() != 1 or returned[0].uid != ink_uid or returned[0].card != "Inkknife" \
			or not screen.rules.view(screen.combat).hand.any(func(card): return card.uid == ink_uid) \
			or screen.combat.piles.discard.any(func(card): return card.uid == ink_uid) \
			or not screen.event_label.text.contains("Returned Inkknife to hand"):
		return false
	await _beat(0.58)
	if not await _play_named("Spark Vial") or screen.combat.potions[0] != null:
		return false
	await _beat(0.45)
	if not await _play_named("Inkknife") or screen.combat.commands[-1].uid != ink_uid \
			or not screen.combat.piles.discard.any(func(card): return card.uid == ink_uid):
		return false
	await _beat(0.55)
	if not await _play_named("Shelter Roll") \
			or screen.combat.piles.exhaust.filter(func(card): return card.card == "neutralShelterRoll").size() != 1:
		return false
	await _beat(0.55)
	var reprise: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "neutralRepriseStrike")[0]
	if reprise.return_candidate != "Hookline":
		return false
	before_return = screen.combat.events.size()
	if not await _play_named("Reprise Strike"):
		return false
	returned = screen.combat.events.slice(before_return).filter(
		func(event): return event.kind == "return_discard")
	if returned.size() != 1 or returned[0].uid != hook_uid or returned[0].card != "Hookline" \
			or not screen.rules.view(screen.combat).hand.any(func(card): return card.uid == hook_uid):
		return false
	await _beat(0.60)
	var before_turn: int = screen.combat.events.size()
	screen._end_turn()
	await _beat(1.18)
	var turn_events: Array = screen.combat.events.slice(before_turn)
	var guard_index := -1
	var turn_index := -1
	for index in range(turn_events.size()):
		if turn_events[index].kind == "exhaust_guard":
			guard_index = index
		elif turn_events[index].kind == "turn" and turn_events[index].turn == 2:
			turn_index = index
	if screen.combat.turn != 2 or screen.combat.player.block != 2 \
			or guard_index < 0 or guard_index + 1 >= turn_index \
			or turn_events[guard_index].source != "Nightwatch Standard" \
			or turn_events[guard_index].amount != 2 or turn_events[guard_index].exhausted != 1 \
			or turn_events[guard_index + 1].kind != "block" \
			or not screen.event_label.text.contains("+2 Block from 1 Exhaust"):
		return false
	print("Second Watch returned and replayed Inkknife UID %d, then Nightwatch gained 2 Block from Shelter Roll in Exhaust." % ink_uid)
	await _beat(0.60)
	return await _play_tactical_showcase(["return_discard", "exhaust_guard", "death"]) \
		and screen.combat.result == "victory"

func _play_stormbreak_showcase() -> bool:
	if screen.combat.encounter != "kiln_choir" or screen.combat.enemies.size() != 2 \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "stormbreak" \
				and preset.get("character", Characters.BELLKEEPER) == Characters.BELLKEEPER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["neutralCloudbrace", "neutralFuseCoil", "neutralSplinterArc", "neutralStormmark",
			"neutralSparksplitter"].all(
			func(id): return opening.any(func(card): return card.card == id)) \
			or screen.effect_text(screen.card_definitions.neutralSplinterArc.effects,
				screen.card_definitions) != "Deal 3 × 2 to all":
		return false
	var stormmark: Dictionary = opening.filter(func(card): return card.card == "neutralStormmark")[0]
	if stormmark.target or not await _play_named("Stormmark") \
			or not screen.combat.enemies.all(func(enemy): return enemy.status.vulnerable == 1) \
			or screen.combat.energy != 3:
		return false
	await _beat(0.55)
	var cloudbrace: Array = screen.rules.view(screen.combat).hand.filter(func(card): return card.card == "neutralCloudbrace")
	if cloudbrace.size() != 1 or cloudbrace[0].target or not await _play_named("Cloudbrace") \
			or screen.combat.player.block != 5 \
			or not screen.combat.enemies.all(func(enemy): return enemy.status.weak == 1) \
			or screen.combat.energy != 2:
		return false
	await _beat(0.58)
	if not await _play_named("Fuse Coil") or screen.combat.energy != 3 \
			or screen.combat.piles.exhaust.filter(func(card): return card.card == "neutralFuseCoil").size() != 1:
		return false
	await _beat(0.50)
	var hand_before_potion: int = screen.combat.piles.hand.size()
	if not await _play_named("Spark Vial") or screen.combat.energy != 5 \
			or screen.combat.piles.hand.size() != hand_before_potion + 1 \
			or screen.combat.potions[0] != null:
		return false
	await _beat(0.48)
	var before_arc: int = screen.combat.events.size()
	if not await _play_named("Splinter Arc") or screen.combat.energy != 4:
		return false
	var arc_hits: Array = screen.combat.events.slice(before_arc).filter(func(event): return event.kind == "damage")
	if arc_hits.size() != 4 or not [0, 1].all(func(index):
		return arc_hits.filter(func(event): return event.target == index).size() == 2):
		return false
	await _beat(0.60)
	var splitter: Dictionary = screen.rules.view(screen.combat).hand.filter(
		func(card): return card.card == "neutralSparksplitter")[0]
	if splitter.target or not screen.effect_text(splitter.effects, screen.card_definitions).contains(
			"Spend up to 2 extra Energy"):
		return false
	var tooltip_ready := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == splitter.uid:
			tooltip_ready = button.tooltip_text.contains("spend 2 extra for +8 damage")
	if not tooltip_ready:
		return false
	var before_commands: int = screen.combat.commands.size()
	var before_events: int = screen.combat.events.size()
	screen._on_card_pressed(splitter.uid)
	var burst_events: Array = screen.combat.events.slice(before_events)
	var burst_index := -1
	for index in range(burst_events.size()):
		if burst_events[index].kind == "energy_burst":
			burst_index = index
	if screen.combat.commands.size() != before_commands + 1 \
			or screen.combat.commands[-1].target != null or screen.combat.energy != 1 \
			or burst_index < 0 or burst_events[burst_index].amount != 2 \
			or burst_events[burst_index].bonus != 8 \
			or burst_events.filter(func(event): return event.kind == "damage" and event.target >= 0).size() != 2 \
			or not screen.event_label.text.contains("Spent 2 extra Energy"):
		return false
	for index in range(2):
		if burst_events[burst_index + 1 + index].kind != "damage" \
				or burst_events[burst_index + 1 + index].target != index \
				or burst_events[burst_index + 1 + index].amount <= 0:
			return false
	print("Stormmark exposed both Choir members; Fuse Coil and Spark Vial funded +8 Sparksplitter after Splinter Arc's twin hits.")
	await _beat(0.63)
	return await _play_tactical_showcase(["energy_burst", "death"]) and screen.combat.result == "victory" \
		and screen.combat.events.filter(func(event): return event.kind == "death").size() == 2

func _play_witness_showcase() -> bool:
	if screen.stage.opponents[0].name != "LastWitness" or screen.stage.verdict_pans.size() != 2:
		return false
	if not await _play_named("Hook and Brace") or not screen.stage.verdict_pans[0].visible \
			or screen.stage.verdict_pans[1].visible:
		return false
	await _beat(0.66)
	if not await _play_named("Close Shutters") or not screen.stage.verdict_pans[1].visible:
		return false
	await _beat(0.88)
	screen._end_turn()
	await _beat(1.22)
	if screen.combat.player.hp != 64 or screen.combat.enemies[0].block != 14:
		return false
	if not await _play_tactical_showcase(["verdict"], 4) or screen.combat.result != null:
		return false
	if screen.combat.potions[1] != null:
		screen._on_potion_pressed(1)
		await _beat(0.52)
	var amount: int = screen.rules.view(screen.combat).enemies[0].intent.amount
	var expected_hp: int = screen.combat.player.hp - maxi(0, amount - screen.combat.player.block)
	screen._end_turn()
	await _beat(1.37)
	if screen.combat.player.hp != expected_hp or not screen.combat.events.any(func(event):
		return event.kind == "verdict" and not event.answered):
		return false
	var won := await _play_tactical_showcase(["verdict", "block", "death"])
	return won and screen.combat.result == "victory"

func _play_dross_saint_showcase() -> bool:
	if screen.stage.opponents[0].name != "DrossSaint" or screen.stage.press_light == null:
		return false
	if not await _play_named("Hook and Brace"):
		return false
	await _beat(0.52)
	if not await _play_named("Hanging Weight"):
		return false
	await _beat(0.62)
	screen._end_turn()
	await _beat(1.31)
	if screen.combat.piles.hand[0].card != "dross" or screen.combat.piles.hand[1].card != "dross":
		return false
	if not await _play_named("Quiet the Room"):
		return false
	await _beat(0.52)
	if not await _play_named("Dross") or screen.combat.player.block != 7:
		return false
	if screen.combat.piles.exhaust.filter(func(card): return card.card == "dross").size() != 1:
		return false
	await _beat(0.62)
	if not await _play_named("Wedge Strike"):
		return false
	await _beat(0.54)
	screen._end_turn()
	await _beat(1.15)
	if screen.combat.player.hp != 53:
		return false
	var won := await _play_tactical_showcase(["spill", "block", "death"])
	return won and screen.combat.result == "victory"

func _play_saltcoil_showcase() -> bool:
	if screen.stage.opponents[0].name != "Saltcoil" or screen.stage.opponents[1].name != "TideAnchor":
		return false
	if not screen.stage.sounding_link.visible or not await _play_named("Hook and Brace", 1):
		return false
	await _beat(0.50)
	if not await _play_named("Backwash", 1):
		return false
	await _beat(0.50)
	if not await _play_named("Close Shutters"):
		return false
	await _beat(0.65)
	screen._end_turn()
	await _beat(1.15)
	if screen.combat.player.hp != 56 or screen.combat.enemies[1].block != 5:
		return false
	if not await _play_named("Wedge Strike", 1):
		return false
	await _beat(0.61)
	if not await _play_named("Bell Hammer", 1) or screen.combat.enemies[1].hp != 0:
		return false
	await _beat(0.75)
	var won := await _play_tactical_showcase(["sounding_strike", "block", "death"])
	return won and screen.combat.result == "victory" and screen.combat.events.any(func(event):
		return event.kind == "sounding_strike" and not event.linked)

func _play_harp_showcase() -> bool:
	if screen.stage.opponents[0].name != "MourningHarp" or screen.stage.harp_strings == null:
		return false
	if screen.rules.view(screen.combat).enemies[0].intent.amount != 22 or not await _play_named("Close Shutters"):
		return false
	await _beat(0.58)
	if screen.rules.view(screen.combat).enemies[0].intent.amount != 22 or not await _play_named("Hook and Brace"):
		return false
	if screen.rules.view(screen.combat).enemies[0].intent.amount != 19:
		return false
	await _beat(0.83)
	screen._end_turn()
	await _beat(1.25)
	if screen.combat.player.hp != 55 or not screen.combat.events.any(func(event):
			return event.kind == "aftertone_strike" and event.charges == 3):
		return false
	return await _play_tactical_showcase(["aftertone_strike", "block", "death"]) and screen.combat.result == "victory"

func _play_matron_showcase() -> bool:
	if screen.stage.opponents[0].name != "KilnMatron" or not await _play_named("Backwash"):
		return false
	await _beat(0.58)
	screen._end_turn()
	await _beat(1.25)
	if screen.combat.enemies[0].glaze.layers != 3 or not await _play_named("Tear the Clapper"):
		return false
	await _beat(0.55)
	var hp: int = screen.combat.enemies[0].hp
	for layers in [2, 1, 0]:
		if not await _play_named("Copper Splinter") or screen.combat.enemies[0].glaze.layers != layers \
				or screen.combat.enemies[0].hp != hp:
			return false
		await _beat(0.61)
		if not instant and screen.stage.glaze_tiles.get_children().filter(func(tile): return tile.visible).size() != layers:
			return false
	if not await _play_named("Hanging Weight") or screen.combat.enemies[0].hp != hp - 15:
		return false
	await _beat(0.75)
	return await _play_tactical_showcase(["refire", "damage"])

func _play_sluiceheart_showcase() -> bool:
	if screen.stage.opponents[0].name != "Sluiceheart" or not await _play_named("Close Shutters"):
		return false
	if screen.rules.view(screen.combat).enemies[0].intent.amount != 12:
		return false
	await _beat(0.66)
	if not await _play_named("Hook and Brace") or screen.rules.view(screen.combat).enemies[0].intent.amount != 16:
		return false
	await _beat(0.75)
	screen._end_turn()
	await _beat(1.20)
	if screen.combat.player.hp != 58 or screen.combat.turnAttacks != 0:
		return false
	return await _play_tactical_showcase(["pressure_rise", "backpressure_strike", "block"])

func _play_duet_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["Knellbearer", "Veilwright"]:
		return false
	if not await _play_named("Close Shutters"):
		return false
	await _beat(0.66)
	screen._end_turn()
	await _beat(1.40)
	if screen.combat.enemies[0].block != 11 or screen.combat.player.hp != 59:
		return false
	for card in screen.hand_row.get_children():
		var layout: VBoxContainer = card.face.get_child(0)
		if layout.get_global_rect().end.y > card.get_global_rect().end.y:
			return false
	if not await _play_named("Wedge Strike") or screen.combat.enemies[0].block != 0 \
			or screen.combat.enemies[0].hp != 40:
		return false
	await _beat(0.72)
	return await _play_tactical_showcase(["ward_link", "block"])

func _play_meridian_showcase() -> bool:
	for name in ["Crownward", "True Meridian"]:
		if not await _play_named(name):
			return false
		await _beat(0.62)
	if screen.combat.energy != 1:
		return false
	var visible: Dictionary = screen.rules.view(screen.combat)
	if "Next turn 3 Energy (+1 from Omens)" not in screen._intent_text(visible.enemies[0].intent, visible.omens):
		return false
	screen._end_turn()
	await _beat(1.25)
	if screen.combat.energy != 3 or screen.combat.player.status.strength != 3:
		return false
	if not await _play_named("Vesper Edge"):
		return false
	await _beat(0.55)
	if screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	if not await _play_named("Hold the Hour") or screen.combat.player.block != 9 or screen.combat.enemies[0].status.weak != 1:
		return false
	await _beat(0.75)
	return await _play_tactical_showcase(["siphon", "omen_resolve"])

func _play_slagwright_showcase() -> bool:
	var panel := func(): return screen.enemy_row.get_child(0).accessibility_name
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["Slagwright"] \
			or not panel.call().contains("Gain 6 Block and 3 Mantle") \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	var hammer: Dictionary = screen.rules.view(screen.combat).hand.filter(func(card): return card.name == "Bell Hammer")[0]
	screen._on_card_pressed(hammer.uid)
	if not screen.stage.target_marks.all(func(mark): return mark.visible):
		return false
	await _beat(0.5)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	screen._input(escape)
	if screen.stage.target_marks.any(func(mark): return mark.visible) or not screen.combat.commands.is_empty():
		return false
	# Before the first Pour, attacks cost nothing extra.
	if not await _play_named("Bell Hammer") or screen.combat.player.status.scorch != 0 \
			or not await _play_named("Close Shutters"):
		return false
	await _beat(0.6)
	screen.end_button.pressed.emit()
	await _beat(1.35)
	if screen.combat.enemies[0].mantle != 3 or screen.combat.enemies[0].block != 6 \
			or screen.stage.mantle_layers.filter(func(layer): return layer.visible).size() != 3:
		return false
	var weight: Dictionary = screen.rules.view(screen.combat).hand.filter(func(card): return card.name == "Hanging Weight")[0]
	screen._on_card_pressed(weight.uid)
	await _beat(0.45)
	if not panel.call().contains("Sheds 1 Mantle, +1 Scorch to you"):
		return false
	screen._on_enemy_pressed(0)
	await _beat(0.75)
	if screen.combat.enemies[0].mantle != 2 or screen.combat.player.status.scorch != 1 \
			or screen.stage.mantle_layers.filter(func(layer): return layer.visible).size() != 2:
		return false
	if not await _play_named("Ratchet Step") or screen.combat.enemies[0].mantle != 1 or screen.combat.player.status.scorch != 2:
		return false
	await _beat(0.7)
	screen.end_button.pressed.emit()
	await _beat(1.3)
	if not panel.call().contains("Slag Cast  ·  12 damage"):
		return false
	if not await _play_tactical_showcase(["pour_mantle", "mantle_shed", "slag_cast_strike", "death"]) \
			or screen.combat.result != "victory":
		return false
	print("Slagwright: two hits shed two Mantle layers for 2 Scorch and cut Slag Cast from 20 to 12.")
	return true

func _play_belfry_watchman_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["BelfryWatchman"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("for each Energy you left unspent"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var kept: Array = screen.combat.events.filter(func(event): return event.kind == "vigil")
	print("Belfry Watchman: %d Vigils. Victory on turn %d with %d HP." % [kept.size(), screen.combat.turn, screen.combat.player.hp])
	return not kept.is_empty()

func _play_kiln_colossus_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["KilnColossus"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("When first brought to half HP or less"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var cracked: Array = screen.combat.events.filter(func(event): return event.kind == "molten")
	print("Kiln Colossus: %d molten cores. Victory on turn %d with %d HP." % [cracked.size(), screen.combat.turn, screen.combat.player.hp])
	return cracked.size() == 1

func _play_drowned_anchorite_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["DrownedAnchorite"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("loses at most 18 HP between"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var held: Array = screen.combat.events.filter(func(event): return event.kind == "moored")
	print("Drowned Anchorite: %d Moorings holds. Victory on turn %d with %d HP." % [held.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_silent_verger_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["SilentVerger"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("Whenever you play a Skill, it gains 3 Block"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var swung: Array = screen.combat.events.filter(func(event): return event.kind == "censer")
	print("Silent Verger: %d Censers. Victory on turn %d with %d HP." % [swung.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_reflux_smelter_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["RefluxSmelter"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("you gain up to 2 of the same"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var returned: Array = screen.combat.events.filter(func(event): return event.kind == "reflux")
	print("Reflux Smelter: %d Refluxes. Victory on turn %d with %d HP." % [returned.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_barnacle_hulk_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["BarnacleHulk"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("under 5 damage that it survives leaves it 2 more Block"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var crusted: Array = screen.combat.events.filter(func(event): return event.kind == "accrete")
	print("Barnacle Hulk: %d Accretes. Victory on turn %d with %d HP." % [crusted.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_tower_clock_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["BelfryClock"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("Each card you play advances the hour"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var struck: Array = screen.combat.events.filter(func(event): return event.kind == "midnight")
	print("Tower Clock: %d Midnights. Victory on turn %d with %d HP." % [struck.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_bellows_twins_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["EmberBellows", "AshBellows"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("it heals 6 at the start of its turn"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var stoked: Array = screen.combat.events.filter(func(event): return event.kind == "stoke")
	print("Bellows Twins: %d Stokes. Victory on turn %d with %d HP." % [stoked.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_wreck_crew_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["DrownedDeckhand", "DrownedBosun", "WreckCaptain"]:
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var raised: Array = screen.combat.events.filter(func(event): return event.kind == "muster" and event.raised != "")
	if raised.is_empty() or screen.stage.opponents.any(func(actor): return not screen.stage.home[actor].defeated and screen.stage.home[actor].dead):
		return false
	print("Wreck Crew: %d crewmen raised. Victory on turn %d with %d HP." % [raised.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_dirge_mourners_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["HollowMourner", "VeiledMourner", "AshenMourner"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("Whenever another enemy dies, it gains 2 Strength"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var grief: Array = screen.combat.events.filter(func(event): return event.kind == "grief")
	print("Dirge Mourners: %d Grief gains. Victory on turn %d with %d HP." % [grief.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_ember_husks_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["EmberHusk", "CinderHusk", "KilnTender"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("bursts for 4 damage"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var bursts: Array = screen.combat.events.filter(func(event): return event.kind == "burst")
	print("Ember Husks: %d bursts. Victory on turn %d with %d HP." % [bursts.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_reef_shellbacks_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["Shellback", "ReefDarter"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("at most 5 damage"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var turned: Array = screen.combat.events.filter(func(event): return event.kind == "damage" and event.get("shelled", 0) > 0)
	print("Reef Shellbacks: %d hits capped by the Shell. Victory on turn %d with %d HP." % [turned.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_lantern_wake_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["LullLantern", "PallBearer"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("You draw 2 fewer cards next turn"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var lulls: Array = screen.combat.events.filter(func(event): return event.kind == "lulled")
	print("Lantern Wake: %d Lulled turns. Victory on turn %d with %d HP." % [lulls.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_slag_hounds_showcase() -> bool:
	if screen.stage.opponents.size() != 3 or not screen.enemy_row.get_child(0).accessibility_name.contains("with 2 other Hounds standing"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var bites: Array = screen.combat.events.filter(func(event): return event.kind == "pack_strike")
	print("Slag Hounds: %d Pack bites. Victory on turn %d with %d HP." % [bites.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_mimic_pool_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["BrineMimic", "KelpLurker"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("Copying nothing yet"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	print("Mimic Pool: victory on turn %d with %d HP." % [screen.combat.turn, screen.combat.player.hp])
	return true

func _play_vesper_thieves_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["CandlePilferer", "ClapperBrute"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("Takes up to 7 of your Block"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var taken: Array = screen.combat.events.filter(func(event): return event.kind == "pilfer" and event.amount > 0)
	print("Vesper Thieves: %d Pilfers took Block. Victory on turn %d with %d HP." % [
		taken.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_kiln_sappers_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["KilnSapper", "SlagBomb"] \
			or not screen.enemy_row.get_child(1).accessibility_name.contains("Explodes in 2 turns for 14 damage"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var blasts: Array = screen.combat.events.filter(func(event): return event.kind == "detonate")
	print("Kiln Sappers: %d detonations. Victory on turn %d with %d HP." % [
		blasts.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_brine_leeches_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["BrineLeech", "WrackDrudge"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("gets through your Block"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var heals: Array = screen.combat.events.filter(func(event): return event.kind == "leech_heal")
	var bites: Array = screen.combat.events.filter(func(event): return event.kind == "leech_strike")
	if bites.is_empty():
		return false
	print("Brine Leeches: %d bites, %d healed. Victory on turn %d with %d HP." % [
		bites.size(), heals.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_hush_abbess_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["HushAbbess"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("to silence it (0/12)"):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var silenced: Array = screen.combat.events.filter(func(event): return event.kind == "requiem_silenced")
	var struck: Array = screen.combat.events.filter(func(event): return event.kind == "requiem_strike")
	if silenced.is_empty():
		return false
	print("Hush Abbess: %d Requiems silenced, %d struck. Victory on turn %d with %d HP." % [
		silenced.size(), struck.size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_knell_echoes_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["RopeToller", "EchoShade"] \
			or not screen.enemy_row.get_child(1).accessibility_name.contains("Repeats one hit") \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["echo_strike", "death"]) or screen.combat.result != "victory":
		return false
	var echoes: Array = screen.combat.events.filter(func(event): return event.kind == "echo_strike")
	if not echoes.any(func(event): return event.echoing):
		return false
	print("Knell Echoes: %d Echo strikes, %d copied from the Rope Toller. Victory on turn %d with %d HP." % [
		echoes.size(), echoes.filter(func(event): return event.echoing).size(), screen.combat.turn, screen.combat.player.hp])
	return true

func _play_casting_crew_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["SlagDriver", "DraftSkimmer"] \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("3 Scorch at current Block") \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	var hand: Array = screen.rules.view(screen.combat).hand
	var hammer: Dictionary = hand.filter(func(card): return card.name == "Bell Hammer")[0]
	screen._on_card_pressed(hammer.uid)
	if not screen.stage.target_marks.all(func(mark): return mark.visible):
		return false
	await _beat(0.5)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	screen._input(escape)
	if screen.stage.target_marks.any(func(mark): return mark.visible) or not screen.combat.commands.is_empty():
		return false
	if not await _play_named("Close Shutters") or not screen.enemy_row.get_child(0).accessibility_name.contains("2 Scorch"):
		return false
	await _beat(0.66)
	screen.end_button.pressed.emit()
	await _beat(1.22)
	if screen.combat.player.hp != 56 or screen.combat.player.status.scorch != 1 \
			or not screen.enemy_row.get_child(1).accessibility_name.contains("Give 3 Block to each"):
		return false
	if not await _play_named("Hanging Weight") or screen.combat.enemies[0].hp != 21:
		return false
	await _beat(0.65)
	screen.end_button.pressed.emit()
	await _beat(1.22)
	if screen.combat.player.status.scorch != 0 or not screen.combat.enemies.all(func(enemy): return enemy.block == 3) \
			or not screen.combat.events.any(func(event): return event.kind == "draft_guard" and event.spent == 1):
		return false
	screen.end_button.pressed.emit()
	await _beat(1.05)
	if screen.combat.enemies[0].block != 7 or not screen.combat.events.any(func(event):
			return event.kind == "block" and event.actor == Campaign.SLAG_DRIVER_NAME and event.amount == 7):
		return false
	if not await _play_tactical_showcase(["hot_rivet_strike", "draft_guard", "death"]) or screen.combat.result != "victory":
		return false
	print("Casting Crew: 6 Block cut Hot Rivet to 2 Scorch. The next Draft spent the remaining Scorch to give both enemies 3 Block.")
	return true

func _play_lockwarden_showcase() -> bool:
	if screen.stage.opponents[0].name != "Lockwarden" or screen.stage.lockwarden_crystals.size() != 2 \
			or not screen.stage.lockwarden_crystals.all(func(crystal): return crystal.visible) \
			or screen.stage.lockwarden_light.light_energy < 1.3 \
			or not _lockwarden_intent_has("20 damage", "48 HP") \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	var hand: Array = screen.rules.view(screen.combat).hand
	var hammer: Dictionary = hand.filter(func(card): return card.name == "Bell Hammer")[0]
	screen._on_card_pressed(hammer.uid)
	if not screen.stage.target_marks[0].visible:
		return false
	await _beat(0.45)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	screen._input(escape)
	if screen.stage.target_marks[0].visible or not screen.combat.commands.is_empty():
		return false
	if not await _play_named("Close Shutters") or screen.combat.player.block != 6:
		return false
	await _beat(0.48)
	screen._end_turn()
	await _beat(1.10)
	if screen.combat.turn != 2 or screen.combat.player.hp != 50 or not _lockwarden_intent_has("10 Block", ""):
		return false
	if not await _play_tactical_showcase(["gate_seal_break"], 4) or not _lockwarden_intent_has("14 damage", "24 HP"):
		return false
	if screen.stage.lockwarden_crystals[0].visible or not screen.stage.lockwarden_crystals[1].visible:
		return false
	var weight: Dictionary = screen.rules.view(screen.combat).hand.filter(func(card): return card.name == "Hanging Weight")[0]
	screen._on_card_pressed(weight.uid)
	if not _lockwarden_intent_has("Gatefall → 8", ""):
		return false
	await _beat(0.70)
	screen._on_enemy_pressed(0)
	await _beat(0.80)
	if not _lockwarden_intent_has("8 damage", ""):
		return false
	if (not instant or reduce_motion_showcase) and (screen.stage.lockwarden_light.light_energy > 0.0 \
			or screen.stage.lockwarden_crystals.any(func(crystal): return crystal.visible)):
		return false
	if not await _play_named("Ring the Fault"):
		return false
	await _beat(0.50)
	screen._end_turn()
	await _beat(1.10)
	var strikes: Array = screen.combat.events.filter(func(event): return event.kind == "gatefall_strike")
	if strikes.map(func(event): return event.seals) != [2, 0]:
		return false
	if not await _play_tactical_showcase(["gate_seal_break", "gatefall_strike", "death"]) or screen.combat.result != "victory":
		return false
	print("Lockwarden: Gatefall resolved at 20 and 8, both HP seals shattered, and targeting forecast the second break.")
	return true

func _lockwarden_intent_has(first: String, second: String) -> bool:
	var label: String = screen.enemy_row.get_child(0).accessibility_name
	return label.contains(first) and (second.is_empty() or label.contains(second))

func _play_tideglass_patrol_showcase() -> bool:
	if screen.stage.opponents.map(func(actor): return str(actor.name)) != ["TideglassCrawler", "SiltLantern"] \
			or not is_instance_valid(screen.stage.patrol_lamp_light) \
			or not screen.enemy_row.get_child(1).accessibility_name.contains("Fen Ward") \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	if not await _play_named("Close Shutters") or screen.combat.player.block != 6:
		return false
	await _beat(0.44)
	screen._end_turn()
	await _beat(1.10)
	if screen.combat.turn != 2 or screen.combat.player.hp != 64 or screen.combat.enemies[0].block != 7 \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("11 damage") \
			or not screen.combat.events.any(func(event): return event.kind == "ward_link" and event.amount == 7):
		return false
	var latchkey: Dictionary = screen.rules.view(screen.combat).hand.filter(func(card): return card.name == "Latchkey")[0]
	screen._on_card_pressed(latchkey.uid)
	if not screen.stage.target_marks[0].visible or not screen.enemy_row.get_child(0).accessibility_name.contains("Block bonus → +3"):
		return false
	await _beat(0.34)
	screen._on_enemy_pressed(0)
	if screen.combat.enemies[0].block != 3 or not screen.enemy_row.get_child(0).accessibility_name.contains("9 damage"):
		return false
	await _beat(0.58)
	if not await _play_named("Ratchet Step") or screen.combat.enemies[0].block != 0 \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("6 damage"):
		return false
	await _beat(0.55)
	if not await _play_named("Spark Vial"):
		return false
	await _beat(0.44)
	screen._end_turn()
	await _beat(1.08)
	if screen.combat.turn != 3 or screen.combat.player.hp != 52 \
			or not screen.combat.events.any(func(event): return event.kind == "undertow_strike" and event.bonus == 0):
		return false
	if not await _play_named("Hanging Weight"):
		return false
	await _beat(0.52)
	if not await _play_named("Bell Hammer") or screen.combat.enemies[0].hp != 8:
		return false
	await _beat(0.48)
	screen._end_turn()
	await _beat(1.05)
	if screen.combat.turn != 4 or screen.combat.enemies[0].block != 12 \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("11 damage"):
		return false
	screen._end_turn()
	await _beat(1.03)
	if screen.combat.player.hp != 41 or not screen.combat.events.any(func(event):
			return event.kind == "undertow_strike" and event.bonus == 5):
		return false
	if not await _play_tactical_showcase(["ward_link", "undertow_strike", "death"]) or screen.combat.result != "victory":
		return false
	await _beat(0.72)
	if not instant and screen.stage.patrol_lamp_light.light_energy > 0.02:
		return false
	print("Tideglass Patrol: Ward adds 7 Block, the target forecast drops from 11 to 9 to 6, a later Ward caps at +5, and both rigs fall.")
	return true

func _play_apothecary_showcase() -> bool:
	var ids := ["seambreakSolvent", "cinderSalts", "hushExtract", "verdigrisOil",
		"glassrootTonic", "brassleafCordial"]
	var shown: Array = screen.rules.view(screen.combat).potions
	if screen.combat.encounter != "carillon_trial" or screen.stage.opponents[0].name != "DrownedCarillon" \
			or screen.LAB_DECKS[2].label != "Iron Ward" \
			or not screen.LAB_DECKS.any(func(preset): return preset.label == "Bellkeeper · Apothecary" \
				and preset.potions == ids) \
			or shown.map(func(potion): return potion.id) != ids \
			or shown.map(func(potion): return potion.get("target", false)) != [true, false, true, true, false, false] \
			or screen.potion_row.get_child_count() != 6 \
			or screen.potion_row.get_children().any(func(button):
				return button.get_combined_minimum_size().x > screen.potion_row.size.x) \
			or screen.potion_row.get_global_rect().end.y > screen.hero_panel.get_global_rect().end.y \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	var untouched: Dictionary = screen.combat.duplicate(true)
	screen._on_potion_pressed(0)
	if screen.selected_potion_slot != 0 or not screen.stage.target_marks[0].visible \
			or not screen.message_label.text.contains("Choose a living enemy") \
			or not screen.potion_row.get_child(0).tooltip_text.contains("Escape to cancel"):
		return false
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	screen._input(escape)
	if screen.selected_potion_slot != -1 or screen.stage.target_marks[0].visible \
			or screen.combat != untouched or screen.combat.potions[0] != ids[0]:
		return false
	screen._end_turn()
	await _beat(1.2)
	if screen.combat.turn != 2 or screen.combat.enemies[0].block != 14 \
			or screen.rules.view(screen.combat).enemies[0].intent.kind != "charged_attack":
		return false
	if not await _play_named("Latchkey") or not await _play_named("Ratchet Step") \
			or screen.combat.enemies[0].block != 5 or screen.combat.enemies[0].hp != 108:
		return false
	await _beat(0.56)
	screen._on_potion_pressed(0)
	var solvent_preview: Array = screen.rules.preview_potion(screen.combat, 0, 0)
	if screen.selected_potion_slot != 0 or solvent_preview.size() != 1 \
			or solvent_preview[0].kind != "strip_block" or solvent_preview[0].absorbed != 5 \
			or screen.potion_row.get_child(0).get_combined_minimum_size().x > screen.potion_row.size.x \
			or not screen.enemy_row.get_child(0).accessibility_name.contains(
				"Seambreak Solvent → -5 Block, +1 Vulnerable, Interrupts guard"):
		return false
	var before: int = screen.combat.events.size()
	screen._on_enemy_pressed(0)
	var events: Array = screen.combat.events.slice(before)
	if events.map(func(event): return event.kind) != ["potion", "strip_block", "guard_break", "status"] \
			or events[0].target != 0 or events[1].amount != 5 or events[3].key != "vulnerable" \
			or screen.combat.enemies[0].block != 0 or screen.combat.enemies[0].status.vulnerable != 1 \
			or not screen.event_label.text.contains("Guard shattered. Double Toll interrupted") \
			or not screen.event_label.text.contains("Used Seambreak Solvent on The Drowned Carillon"):
		return false
	await _beat(0.64)
	before = screen.combat.events.size()
	screen._on_potion_pressed(1)
	events = screen.combat.events.slice(before)
	if events.map(func(event): return event.kind) != ["potion", "damage"] \
			or events[0].has("target") or events[1].amount != 7 or events[1].absorbed != 0 \
			or screen.combat.enemies[0].hp != 101 \
			or not screen.event_label.text.contains("The Drowned Carillon lost 7 HP"):
		return false
	await _beat(0.65)
	for pair in [[2, "hushExtract", "weak", 2], [3, "verdigrisOil", "poison", 6]]:
		var slot: int = pair[0]
		before = screen.combat.events.size()
		screen._on_potion_pressed(slot)
		if screen.selected_potion_slot != slot or not screen.enemy_row.get_child(0).accessibility_name.contains(
				"+%d %s" % [pair[3], str(pair[2]).capitalize()]):
			return false
		screen._on_enemy_pressed(0)
		events = screen.combat.events.slice(before)
		if events.map(func(event): return event.kind) != ["potion", "status"] \
				or events[0].id != pair[1] or events[0].target != 0 \
				or events[1].key != pair[2] or events[1].amount != pair[3]:
			return false
		await _beat(0.54)
	for slot in [4, 5]:
		before = screen.combat.events.size()
		screen._on_potion_pressed(slot)
		events = screen.combat.events.slice(before)
		if events.is_empty() or events[0].kind != "potion" or events[0].id != ids[slot] \
				or events[0].has("target") or screen.selected_potion_slot >= 0:
			return false
		await _beat(0.52)
	if screen.combat.player.status.dexterity != 2 or screen.combat.player.status.strength != 1 \
			or screen.combat.enemies[0].status.weak != 2 or screen.combat.enemies[0].status.poison != 6 \
			or not screen.combat.potions.all(func(potion): return potion == null) \
			or screen.combat.events.filter(func(event): return event.kind == "potion").size() != 6:
		return false
	var won := await _play_tactical_showcase(["guard_break", "damage", "death"])
	if not won or screen.combat.result != "victory" or screen.combat.turn != 4:
		return false
	print("Apothecary: Escape kept the bottle, Solvent broke Double Toll, Salts hit 7 HP, all six bottles resolved, victory on turn 4.")
	return true

func _play_coldfire_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["cold", "vent", "temper_guard", "temper_blast", "temper"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
	print("Coldfire effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 5

func _play_faultline_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["cracked", "fault_guard"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Hairline Tap", "Split the Seam", "Widen the Fault", "Ground Shock", "Bring It Down", "Endless Tremor"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Faultline effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 8

func _play_longnight_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["hasten", "far_guard", "far_strength"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Far Arrow", "Deep Ward", "Night Map", "Distant Storm", "Great Year"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Long Night effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 8

func _play_dustwing_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["mote_blast", "turn_mote"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Powdered Needle", "Dust Shawl", "Rising Cloud", "Thick Dust", "Wingbeat", "Great Flight", "Dust Mote"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Dustwing effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_leadwork_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["kept", "kept_blast", "kept_block", "shatter"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Leaded Edge", "Thick Pane", "Double Pane", "Lead Line", "Great Pane"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Leadwork effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_longwatch_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind == "held_guard":
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "wind" and event.source != "":
			seen["Clockwork Heart winds"] = seen.get("Clockwork Heart winds", 0) + 1
		elif event.kind == "play" and event.card in ["Swung Bell", "Braced Beam", "Check the Ropes", "Wind the Works", "Full Peal", "Great Bell"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Long Watch effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 8

func _play_keptstars_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["fulfilled", "omen_ward"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Morning Edge", "Kept Promise", "Hush Before Dawn", "Star Reckoning", "Answered Call", "Great Conjunction", "Fate Kept"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Kept Stars effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_duskveil_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["dimmed", "weak_guard", "drain"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Dusk Cut", "Muffled Step", "Lamp Snuffer", "Smothering Dust", "Flicker", "Eclipse Wings"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Duskveil effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_emberwork_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["alight", "scorch_hold"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Ember Flick", "Crackling Edge", "Kiln Mitts", "Soot Veil", "Slow Char",
				"Draw the Flame", "Blowback"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Emberwork effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_copperwork_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["smelt", "turn_splinter", "break_guard"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Shear Pin", "Patched Hull", "Scrap Hammer", "Deep Toll", "Honed Copper", "Copper Splinter"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Copperwork effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_open_sky_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["omen_echo", "dawn_echo", "unseal_blast"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Plumb Line", "Long Comet", "Night Ledger", "Open the Sky", "Full Constellation"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Open Sky effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 8

func _play_long_thread_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var seen := {}
	for event in screen.combat.events:
		if event.kind in ["follow", "thread_reward", "burst_poison", "turn_poison"]:
			seen[event.kind] = seen.get(event.kind, 0) + 1
		elif event.kind == "play" and event.card in ["Unspool", "Long Stitch", "Dust Mote", "Gathered Silk", "Loose Thread"]:
			seen[event.card] = seen.get(event.card, 0) + 1
	print("Long Thread effects: %s. Victory on turn %d with %d HP." % [seen, screen.combat.turn, screen.combat.player.hp])
	return seen.size() == 9

func _play_vocation_relics_showcase() -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired := {}
	for event in screen.combat.events:
		if event.kind == "relic":
			fired[event.id] = fired.get(event.id, 0) + 1
	print("%s relics fired: %s. Victory on turn %d with %d HP." % [vocation_character, fired, screen.combat.turn, screen.combat.player.hp])
	return screen.combat.relics.size() == 3 and fired.size() == 3

func _play_bargain_relics_showcase() -> bool:
	var opening: Dictionary = screen.combat
	if opening.energy != 4 or opening.piles.hand.size() != 6 or opening.player.hp != 67 \
			or opening.player.status.strength != 3 or opening.player.status.weak != 2 \
			or not opening.enemies.all(func(enemy): return enemy.status.strength >= 2):
		return false
	await _beat(1.6)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	print("Bargains held: %s. Victory on turn %d with %d HP." % [screen.combat.relics, screen.combat.turn, screen.combat.player.hp])
	return true

func _play_abacus_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var relics: Dictionary = Content.relics()
	var paid := {}
	for id in screen.combat.tallies:
		@warning_ignore("integer_division")
		paid[id] = screen.combat.tallies[id] / int(relics[id].every)
	print("Abacus relics paid: %s. Victory on turn %d with %d HP." % [paid, screen.combat.turn, screen.combat.player.hp])
	return paid.values().all(func(count): return count > 0) and paid.values().any(func(count): return count > 1)

func _play_breakwater_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.relics.filter(func(id): return screen.combat.relicUsed[id])
	print("Breakwater relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return fired.size() == 6

func _play_pocket_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Pocket relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["liningPocket", "secondBellows", "openPalm", "emptyScabbard", "lastEmber", "quietTithe"].all(func(id): return fired.has(id))

func _play_rival_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Rival relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["hushWeight", "dampingCloth", "rivalsMark", "steadyHand", "challengeCoin", "mendersThread"].all(func(id): return fired.has(id))

func _play_ward_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Ward relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["saltWard", "thornCollar", "leadLining", "spiteThorn", "bitterRoot", "gallStone"].all(func(id): return fired.has(id))

func _play_brink_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Brink relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["lastCandle", "splintedShield", "bloodOath", "hollowBell", "rustedNail", "tarCloak"].all(func(id): return fired.has(id))

func _play_mill_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Mill relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["deckhandsGlove", "turnstone", "millwheel", "spindle", "siltSieve", "loomShuttle"].all(func(id): return fired.has(id))

func _play_keeper_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Keeper relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["bankedEmber", "misersPurse", "slackTide", "grudgeKnot", "bruiseSalve", "shellPlate"].all(func(id): return fired.has(id))

func _play_watch_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Watch relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["raggedBanner", "hearthBrick", "patienceStone", "watchGlass", "salveCork", "burnisher"].all(func(id): return fired.has(id))

func _play_weir_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Weir relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["cinderAnvil", "hymnBook", "tollRope", "barnacle", "weirStone", "salvageHook"].all(func(id): return fired.has(id))

func _play_ferry_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Ferry relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["ropeLadder", "riverStone", "ferrymansLantern", "eelskin", "lockKeeper", "oarlock"].all(func(id): return fired.has(id))

func _play_surveyor_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Surveyor relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["mapPin", "tallyStick", "brineJar", "surveyorsRope", "driftGlass", "sternLamp"].all(func(id): return fired.has(id))

func _play_lamplighter_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Lamplighter relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["wickTrimmer", "lampOil", "lamplightersPole", "oilcloth", "soapstone", "chainLink"].all(func(id): return fired.has(id))

func _play_harbor_relics_showcase() -> bool:
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Harbor relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["lanternWick", "harborBell", "tallowSeal", "mooringHook", "tideQuill", "slateCharm"].all(func(id): return fired.has(id))

func _play_shipwright_relics_showcase() -> bool:
	if screen.combat.piles.hand.size() != 7 or not screen.combat.relicUsed.saltedLedger:
		return false
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Shipwright relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["saltedLedger", "keelPlank", "gallowsChalk", "chimeworkSpring", "rivetPouch", "ashCirclet"].all(func(id): return fired.has(id))

func _play_reserve_draughts_showcase() -> bool:
	var shown: Array = screen.rules.view(screen.combat).potions
	var second := "--second-belt" in OS.get_cmdline_user_args()
	if screen.potion_row.get_child_count() != 6 or shown.map(func(potion): return potion.get("target", false)) \
			!= ([false, false, false, true, false, true] if second else [false, false, false, true, true, false]):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var used: Array = screen.combat.events.filter(func(event): return event.kind == "potion").map(func(event): return event.id)
	print("Reserve Draughts used: %s. Victory on turn %d with %d HP." % [used, screen.combat.turn, screen.combat.player.hp])
	return (["bellowsTonic", "ashenPhial"] if second else ["wardensBalm", "fogInk", "emberwine", "brokenSeal",
		"glassflyVenom", "pewterDraught"]).all(func(id): return used.has(id))

func _play_elixirs_showcase() -> bool:
	var shown: Array = screen.rules.view(screen.combat).potions
	if screen.potion_row.get_child_count() != 6 \
			or shown.map(func(potion): return potion.get("target", false)) != [false, false, false, true, false, false]:
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var used: Array = screen.combat.events.filter(func(event): return event.kind == "potion").map(func(event): return event.id)
	print("Elixirs used: %s. Victory on turn %d with %d HP." % [used, screen.combat.turn, screen.combat.player.hp])
	return ["rattlingBomb", "shellwax", "quietInk", "bitterNettle", "hearthsalt", "cracklewine"].all(func(id): return used.has(id))

func _play_distillates_showcase() -> bool:
	var shown: Array = screen.rules.view(screen.combat).potions
	if screen.potion_row.get_child_count() != 6 \
			or shown.map(func(potion): return potion.get("target", false)) != [false, false, false, true, true, false]:
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var used: Array = screen.combat.events.filter(func(event): return event.kind == "potion").map(func(event): return event.id)
	print("Distillates used: %s. Victory on turn %d with %d HP." % [used, screen.combat.turn, screen.combat.player.hp])
	return ["thunderJar", "copperTincture", "dawnmilk", "leechSalve", "rustBloom", "ironrootTea"].all(func(id): return used.has(id))

func _play_tinctures_showcase() -> bool:
	var shown: Array = screen.rules.view(screen.combat).potions
	if screen.potion_row.get_child_count() != 6 or shown.any(func(potion): return potion.get("target", false)):
		return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var used: Array = screen.combat.events.filter(func(event): return event.kind == "potion").map(func(event): return event.id)
	print("Tinctures used: %s. Victory on turn %d with %d HP." % [used, screen.combat.turn, screen.combat.player.hp])
	return ["smokeVial", "tarnishDraught", "ironwoodSap", "quickwickOil", "brineFlask", "scorchPowder"].all(func(id): return used.has(id))

func _play_tinker_relics_showcase() -> bool:
	if not screen.combat.enemies.all(func(enemy): return enemy.status.scorch == 2):
		return false
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Tinker relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["gaffersGlove", "tinderPouch", "fogHorn", "cinderTongs", "tatteredPennant", "pilgrimsCandle"].all(func(id): return fired.has(id))

func _play_chandler_relics_showcase() -> bool:
	if screen.combat.player.status.dexterity != 1 or not screen.combat.enemies.all(func(enemy): return enemy.status.weak == 1):
		return false
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Chandler relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["ropewalkKnot", "sextonsCoin", "fourthChime", "brassThimble", "sootLantern", "mendedBellrope"].all(func(id): return fired.has(id))

func _play_curio_relics_showcase() -> bool:
	if screen.relic_label.text.split("\n").size() != 6 or screen.combat.player.block != 6 \
			or not screen.combat.enemies.all(func(enemy): return enemy.status.vulnerable == 1):
		return false
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var fired: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id)
	print("Curio relics fired: %s. Victory on turn %d with %d HP." % [fired, screen.combat.turn, screen.combat.player.hp])
	return ["leadSounding", "tarnishedPin", "tallyWheel", "breachWedge", "emberBead", "corkFloat"].all(func(id): return fired.has(id))

func _play_guild_relics_showcase() -> bool:
	if screen.combat.encounter != "kiln_choir" or screen.stage.opponents.size() != 2 \
			or not screen.combat.enemies.all(func(enemy): return enemy.block == 6) \
			or screen.rules.view(screen.combat).hand.map(func(card): return card.name) != [
				"Passage Wedge", "Cloudbrace+", "Fuse Coil", "Trail Rations", "Sparksplitter"]:
		return false
	if not screen.LAB_DECKS.any(func(preset): return preset.key == "guildrelics" \
			and preset.deck == screen.GUILD_DECK and preset.enemyStartBlock == 6) \
			or screen.relic_label.text.split("\n").size() != 6 \
			or screen.relic_label.get_global_rect().end.y > screen.hero_panel.get_global_rect().end.y \
			or screen.hand_scroll.get_global_rect().end.y > screen.get_global_rect().end.y:
		return false
	for relic in screen.rules.view(screen.combat).relics:
		if not screen.relic_label.text.contains(relic.name) \
				or not screen.relic_label.tooltip_text.contains(relic.name) \
				or not screen.relic_label.tooltip_text.contains(relic.description):
			return false
	var before: int = screen.combat.events.size()
	if not await _play_named("Passage Wedge") or screen.combat.enemies[0].block != 0:
		return false
	var events: Array = screen.combat.events.slice(before)
	if events.map(func(event): return event.kind) != ["play", "strip_block", "move", "relic", "draw"] \
			or events[3].id != "fractureGauge" or events[4].source != "fractureGauge" \
			or not screen.event_label.text.contains("Fracture Gauge  ·  Draw 1 after breaking Block"):
		return false
	await _beat(0.52)
	before = screen.combat.events.size()
	if not await _play_named("Cloudbrace+") or screen.combat.player.block != 11:
		return false
	events = screen.combat.events.slice(before)
	if events[-2].kind != "relic" or events[-2].id != "engraversLens" \
			or events[-1].kind != "block" or events[-1].amount != 4 \
			or not screen.event_label.text.contains("Engraver’s Lens  ·  +4 Block from an upgrade"):
		return false
	await _beat(0.52)
	before = screen.combat.events.size()
	if not await _play_named("Fuse Coil") or screen.combat.energy != 4:
		return false
	events = screen.combat.events.slice(before)
	if events[-2].kind != "relic" or events[-2].id != "nightGlass" \
			or events[-1].kind != "energy" or events[-1].source != "nightGlass" \
			or not screen.event_label.text.contains("Night Glass  ·  +1 Energy from Retain"):
		return false
	await _beat(0.52)
	before = screen.combat.events.size()
	if not await _play_named("Spark Vial") or screen.combat.energy != 6 \
			or screen.combat.potions[0] != null:
		return false
	events = screen.combat.events.slice(before)
	if events.map(func(event): return event.kind) != ["potion", "energy", "draw", "relic", "draw"] \
			or events[3].id != "wickCoil" or events[4].source != "wickCoil" \
			or events[4].amount != 2 \
			or not screen.event_label.text.contains("Wick Coil  ·  Draw 2 after potion"):
		return false
	await _beat(0.55)
	if not await _play_named("Trail Rations"):
		return false
	screen._end_turn()
	await _beat(1.16)
	if screen.combat.turn != 2 or screen.combat.result != null:
		return false
	for name in ["Waypost Lantern", "Anchor Pin", "Cloudbrace+"]:
		if not await _play_named(name):
			return false
		await _beat(0.52)
	if screen.combat.enemies[0].hp != 23 or screen.combat.enemies[1].hp != 28 \
			or screen.combat.player.block != 13:
		return false
	screen._end_turn()
	await _beat(1.16)
	if screen.combat.turn != 3 or screen.combat.player.status.strength != 1 \
			or not screen.event_label.text.contains("Third Bell  ·  +1 Strength on turn 3"):
		return false
	var bell_events: Array = screen.combat.events.filter(func(event): return event.kind == "relic" \
		and event.id == "thirdBell")
	if bell_events.size() != 1:
		return false
	await _beat(0.58)
	var won := await _play_tactical_showcase(["block", "damage", "death"])
	var relic_ids: Array = screen.combat.events.filter(func(event): return event.kind == "relic").map(
		func(event): return event.id)
	if not won or screen.combat.result != "victory" or screen.combat.turn != 3 \
			or relic_ids != ["fractureGauge", "engraversLens", "nightGlass", "wickCoil",
				"thirdBell", "routStandard"] \
			or screen.combat.events.filter(func(event): return event.kind == "death").size() != 2 \
			or not screen.event_label.text.contains("Rout Standard  ·  +1 Energy after a kill"):
		return false
	var rout_index: int = screen.combat.events.find(screen.combat.events.filter(
		func(event): return event.kind == "relic" and event.id == "routStandard")[0])
	if rout_index <= 0 or rout_index >= screen.combat.events.size() - 1 \
			or screen.combat.events[rout_index - 1].kind != "move" \
			or screen.combat.events[rout_index + 1].kind != "energy" \
			or screen.combat.events[rout_index + 1].amount != 1:
		return false
	print("Guild relics: all six triggers in order; native ward, damage, and two deaths; victory on turn 3.")
	return true

func _play_astral_vigil_showcase() -> bool:
	if screen.combat.encounter != "carillon_trial" \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "astralvigil" \
				and preset.character == Characters.STARREADER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand
	if not ["starAstralVigil", "starParallaxEdge", "starPaleWick", "starVigilMantle",
			"starFarSeal"].all(func(id): return opening.any(func(card): return card.card == id)):
		return false
	for id in ["starVigilMantle", "starParallaxEdge", "starPaleWick",
			"starFarSeal", "starEclipticSweep", "starAstralVigil"]:
		var face: String = screen.effect_text(screen.card_definitions[id].effects,
			screen.card_definitions, id in ["starParallaxEdge", "starPaleWick", "starEclipticSweep"])
		if face.split("\n").size() > 4:
			return false
		for line in face.split("\n"):
			if line.length() > 31:
				return false
	var mantle: Dictionary = opening.filter(func(card): return card.card == "starVigilMantle")[0]
	var seal: Dictionary = opening.filter(func(card): return card.card == "starFarSeal")[0]
	var vigil: Dictionary = opening.filter(func(card): return card.card == "starAstralVigil")[0]
	if not screen.effect_text(mantle.effects, screen.card_definitions).contains("+2 per Omen") \
			or not screen.effect_text(seal.effects, screen.card_definitions).contains("Unseal last Omen") \
			or not screen.effect_text(vigil.effects, screen.card_definitions).contains("First natural Omen") \
			or not screen._card_tooltip(vigil).contains("released at dawn"):
		return false
	if not await _play_named("Astral Vigil") or screen.combat.player.block != 4 \
			or screen.combat.piles.powers.size() != 1:
		return false
	await _beat(0.58)
	if not await _play_named("Parallax Edge") or screen.combat.omens.size() != 1 \
			or screen.combat.omens[0].effects[0].kind != "status" \
			or screen.combat.energy != 2:
		return false
	await _beat(0.61)
	if not await _play_named("Pale Wick") or screen.combat.omens.size() != 2 \
			or screen.combat.omens[1].effects[0].kind != "energy" \
			or screen.combat.player.block != 7:
		return false
	await _beat(0.56)
	var mantle_tip := false
	for button in screen.hand_row.get_children():
		if button.get_meta("card_uid", -1) == mantle.uid:
			mantle_tip = button.tooltip_text.contains("2 queued Omens: +4 Block now")
	if not mantle_tip:
		return false
	var before_mantle: int = screen.combat.events.size()
	if not await _play_named("Vigil Mantle") or screen.combat.player.block != 16 \
			or screen.combat.omens.size() != 2:
		return false
	var mantle_events: Array = screen.combat.events.slice(before_mantle)
	var queued_index := -1
	for index in range(mantle_events.size()):
		if mantle_events[index].kind == "queued_guard":
			queued_index = index
	if queued_index < 0 or queued_index + 1 >= mantle_events.size() \
			or mantle_events[queued_index].amount != 4 or mantle_events[queued_index].pending != 2 \
			or mantle_events[queued_index + 1].kind != "block" \
			or mantle_events[queued_index + 1].amount != 9 \
			or not screen.event_label.text.contains("2 queued Omens  ·  +4 Block"):
		return false
	await _beat(0.61)
	var before_seal: int = screen.combat.events.size()
	if not await _play_named("Far Seal") or screen.combat.player.block != 22 \
			or screen.combat.energy != 1 or screen.combat.omens.size() != 1 \
			or screen.combat.omens[0].effects[0].kind != "status":
		return false
	var seal_events: Array = screen.combat.events.slice(before_seal)
	if seal_events.filter(func(event): return event.kind == "omen_resolve" \
			and event.unsealed and event.get("latest", false)).size() != 1 \
			or seal_events.any(func(event): return event.kind == "omen_guard") \
			or not screen.event_label.text.contains("Last queued Omen unsealed"):
		return false
	await _beat(0.65)
	var before_turn: int = screen.combat.events.size()
	screen._end_turn()
	await _beat(1.19)
	var turn_events: Array = screen.combat.events.slice(before_turn)
	var natural_index := -1
	var guard_index := -1
	for index in range(turn_events.size()):
		if turn_events[index].kind == "omen_resolve" and not turn_events[index].unsealed:
			natural_index = index
		elif turn_events[index].kind == "omen_guard":
			guard_index = index
	if screen.combat.turn != 2 or screen.combat.omens.size() != 0 \
			or screen.combat.player.block != 4 or natural_index < 0 or guard_index <= natural_index \
			or turn_events[natural_index].get("latest", false) \
			or turn_events[guard_index].source != "Astral Vigil" \
			or turn_events[guard_index].amount != 4 \
			or not screen.event_label.text.contains("+4 Block after Omen"):
		return false
	print("Far Seal released Pale Wick's last queued Energy Omen while Parallax stayed queued. Two Omens gave Mantle +4 Block, then dawn gave Astral Vigil +4 Block.")
	await _beat(0.66)
	return await _play_tactical_showcase(["queued_guard", "omen_guard", "death"]) \
		and screen.combat.result == "victory"

func _play_skyturn_showcase() -> bool:
	if screen.combat.encounter != "hollow_crown" or screen.combat.turn != 1 \
			or not screen.LAB_DECKS.any(func(preset): return preset.key == "skyturn" \
				and preset.character == Characters.STARREADER):
		return false
	var opening: Array = screen.rules.view(screen.combat).hand.map(func(card): return card.card)
	if not ["starDuskScreen", "starBorrowedNoon", "starRechart", "starCounterglow"].all(func(id): return id in opening):
		return false
	if not await _play_named("Dusk Screen") or screen.combat.omens.size() != 1 \
			or screen.combat.omens[0].effects[0].kind != "draw":
		return false
	await _beat(0.52)
	if not await _play_named("Borrowed Noon") or screen.combat.omens.size() != 2 \
			or screen.combat.omens[1].effects[0].kind != "energy":
		return false
	await _beat(0.58)
	var before: Dictionary = screen.rules.view(screen.combat)
	var forecast_before: String = screen._intent_text(before.enemies[0].intent, before.omens)
	if not forecast_before.contains("+2 from Omens") or not screen.omen_label.text.contains("Draw 1") \
			or not screen.enemy_row.get_child(0).accessibility_name.contains("+2 from Omens"):
		return false
	if not await _play_named("Rechart") or screen.combat.omens[0].effects[0].kind != "energy" \
			or screen.combat.omens[1].effects[0].kind != "draw" \
			or not screen.combat.events.any(func(event): return event.kind == "omen_rechart") \
			or not screen.omen_label.text.contains("Gain 2 Energy") \
			or not screen.event_label.text.contains("Newest Omen moved to front"):
		return false
	await _beat(0.64)
	if not await _play_named("Counterglow") or screen.combat.turn != 1 \
			or screen.combat.omens.size() != 1 or screen.combat.omens[0].effects[0].kind != "draw" \
			or not screen.combat.events.any(func(event): return event.kind == "omen_resolve" and event.unsealed):
		return false
	var after: Dictionary = screen.rules.view(screen.combat)
	var forecast_after: String = screen._intent_text(after.enemies[0].intent, after.omens)
	if forecast_after.contains("+2 from Omens") or after.energy != before.energy + 1 \
			or screen.enemy_row.get_child(0).accessibility_name.contains("+2 from Omens"):
		return false
	print("Skyturn moved the +2 Energy Omen first and Unsealed it before the Draw Omen.")
	await _beat(0.62)
	screen._end_turn()
	await _beat(1.24)
	if screen.combat.turn != 2 or not screen.combat.omens.is_empty() \
			or not screen.combat.events.any(func(event): return event.kind == "omen_resolve" and not event.unsealed):
		return false
	return await _play_tactical_showcase(["omen_rechart", "siphon", "omen_resolve"])

# Uses the batch's own lab deck against the two-enemy guild hall fight, with a seed from --seed= or the table.
func _batch_options(key: String) -> Dictionary:
	var batch: Dictionary = BATCH_SHOWCASES[key]
	var options := {"seed": batch.seed, "encounter": Campaign.DUET_ENCOUNTER, "hp": 70, "maxHp": 80,
		"regionName": "The Guild Hall", "deck": Content.deck_presets()[key], "character": batch.character,
		"relics": batch.relics + ["overwoundSpring"], "potions": ["sparkVial"]}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			options.seed = int(argument.trim_prefix("--seed="))
	return options

# The first eight cards of each batch deck are the batch's own cards; the rest is shared filler.
func _play_batch_showcase(key: String) -> bool:
	await _beat(0.8)
	if not await _play_tactical_showcase(["death"]) or screen.combat.result != "victory":
		return false
	var batch_names := {}
	var all_cards: Dictionary = Content.cards()
	for entry in Content.deck_presets()[key].slice(0, 8):
		var id: String = entry if entry is String else entry.card
		batch_names[all_cards[id].name] = true
	var played := {}
	for event in screen.combat.events:
		if event.kind == "play" and batch_names.has(event.card):
			played[event.card] = played.get(event.card, 0) + 1
	print("%s cards played: %s. Victory on turn %d with %d HP." % [key.capitalize(), played, screen.combat.turn,
		screen.combat.player.hp])
	return played.size() >= BATCH_CARDS_SHOWN

func _play_tactical_showcase(required_events: Array, stop_on_turn := -1) -> bool:
	for _step in range(90):
		var visible: Dictionary = screen.rules.view(screen.combat)
		if visible.result != null or visible.turn == stop_on_turn:
			return required_events.all(func(kind): return screen.combat.events.any(func(event): return event.kind == kind))
		var action := TacticalPolicy.choose(visible)
		var before: int = screen.combat.commands.size()
		match action.type:
			"play":
				screen._on_card_pressed(action.uid)
				if action.has("target"):
					await _beat(0.15)
					screen._on_enemy_pressed(action.target)
			"potion":
				screen._on_potion_pressed(action.slot)
				if action.has("target"):
					await _beat(0.15)
					screen._on_enemy_pressed(action.target)
			"end":
				screen._end_turn()
		if screen.combat.commands.size() != before + 1:
			return false
		await _beat(0.92 if action.type == "end" else 0.36)
	return false

func _record_frame() -> void:
	var tick := Time.get_ticks_usec()
	if previous_frame_usec > 0:
		frame_times.append(float(tick - previous_frame_usec) / 1000.0)
	previous_frame_usec = tick

func _report_frame_timing() -> void:
	process_frame.disconnect(_record_frame)
	var frames_over_20_ms := 0
	for time in frame_times:
		if time > 20.0:
			frames_over_20_ms += 1
	frame_times.sort()
	var percentiles: Array[float] = []
	for percentile in [0.5, 0.95, 0.99]:
		percentiles.append(frame_times[ceili(percentile * frame_times.size()) - 1])
	print("Native frame timing: ", frame_times.size(), " samples at ", root.size,
		", p50 %.2f ms, p95 %.2f ms, p99 %.2f ms, %d frames over 20 ms" % [
			percentiles[0], percentiles[1], percentiles[2], frames_over_20_ms])

func _play_named(card_name: String, target := 0) -> bool:
	var commands_before: int = screen.combat.commands.size()
	if card_name == "Spark Vial":
		screen._on_potion_pressed(0)
	else:
		for card in screen.rules.view(screen.combat).hand:
			if card.name != card_name:
				continue
			screen._on_card_pressed(card.uid)
			if card.target:
				await _beat(0.17)
				screen._on_enemy_pressed(target)
			break
	return screen.combat.commands.size() == commands_before + 1

func _beat(seconds: float) -> void:
	if instant:
		await process_frame
	else:
		await create_timer(seconds).timeout
