class_name GameContent
extends RefCounted

const CardRevisions = preload("res://scripts/card_revisions.gd")
const BellkeeperCards = preload("res://scripts/bellkeeper_cards.gd")
const BellTowerCards = preload("res://scripts/bell_tower_cards.gd")
const ChrysalisCards = preload("res://scripts/chrysalis_cards.gd")
const GlasswrightCards = preload("res://scripts/glasswright_cards.gd")
const CrucibleCards = preload("res://scripts/crucible_cards.gd")
const MothbinderCards = preload("res://scripts/mothbinder_cards.gd")
const StarreaderCards = preload("res://scripts/starreader_cards.gd")
const OrreryCards = preload("res://scripts/orrery_cards.gd")
const NeutralCards = preload("res://scripts/neutral_cards.gd")
const ClimbCards = preload("res://scripts/climb_cards.gd")
const AlchemyPotions = preload("res://scripts/alchemy_potions.gd")
const ClockworkRelics = preload("res://scripts/clockwork_relics.gd")
const BallastRelics = preload("res://scripts/ballast_relics.gd")
const LanternRelics = preload("res://scripts/lantern_relics.gd")
const WaysideRelics = preload("res://scripts/wayside_relics.gd")
const KindredRelics = preload("res://scripts/kindred_relics.gd")
const RefitRelics = preload("res://scripts/refit_relics.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Characters = preload("res://scripts/characters.gd")
const CampaignEncounters = preload("res://scripts/campaign_encounters.gd")
const Campaign = preload("res://scripts/campaign.gd")
const CampaignEvents = preload("res://scripts/campaign_events.gd")
const GUILD_RELICS_VERSION := 38
const CURIO_RELICS_VERSION := 66
const CHANDLER_RELICS_VERSION := 67
const TINKER_RELICS_VERSION := 68
const TINCTURES_VERSION := 69
const DISTILLATES_VERSION := 70
const ELIXIRS_VERSION := 71
const RESERVE_DRAUGHTS_VERSION := 72
const SHIPWRIGHT_RELICS_VERSION := 73
const HARBOR_RELICS_VERSION := 74
const LAMPLIGHTER_RELICS_VERSION := 75
const SURVEYOR_RELICS_VERSION := 76
const FERRY_RELICS_VERSION := 77
const WEIR_RELICS_VERSION := 78
const WATCH_RELICS_VERSION := 79
const KEEPER_RELICS_VERSION := 80
const MILL_RELICS_VERSION := 81
const BRINK_RELICS_VERSION := 82
const WARD_RELICS_VERSION := 83
const RIVAL_RELICS_VERSION := 84
const POCKET_RELICS_VERSION := 85
const WAYFARER_RELICS_VERSION := 86
const SATCHEL_RELICS_VERSION := 87
const BREAKWATER_RELICS_VERSION := 88
const ABACUS_RELICS_VERSION := 89
const BARGAIN_RELICS_VERSION := 90
const VOCATION_RELICS_VERSION := 91
# These fire in the campaign rather than in combat. All but "pickup" fire every time and only give gold or healing.
const CAMPAIGN_RELIC_TRIGGERS := ["enter_shop", "enter_event", "rest_heal", "rest_upgrade", "win_fight", "win_elite", "pickup"]
# Bargain relics pair an effect with a "cost". Only a boss passage offers them, where they can be refused.
const RELIC_COSTS := ["enemy_strength", "fight_hp", "fight_weak", "max_hp", "rest_heal", "all_gold"]
# What a "tally" relic can count. It pays out each time its count reaches another multiple of "every".
const TALLY_COUNTS := ["attack", "skill", "card", "exhaust", "upgraded", "turn", "break", "heat_spent", "follow", "omen", "unseal"]
const PICKUP_EFFECTS := ["gold", "heal", "max_hp", "upgrade", "potion_slot", "potion", "remove_basic", "duplicate"]
# From version 126 relics on the other campaign triggers may use these too; older relics only use gold and heal.
const CAMPAIGN_EFFECTS := ["gold", "heal", "max_hp", "upgrade", "potion", "remove_basic", "duplicate"]
const APOTHECARY_VERSION := 39

# Original Bellwrought development content. Return fresh containers so callers
# cannot change the definitions used by another combat.
static func _attack(amount: int, hits: int = 1) -> Dictionary:
	var effect := {"kind": "attack", "amount": amount}
	if hits != 1:
		effect["hits"] = hits
	return effect

static func _block(amount: int) -> Dictionary:
	return {"kind": "block", "amount": amount}

static func _status(target: String, key: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": key, "amount": amount}

# Runs pass their campaign version so that they keep the card values they started with.
static func cards(version := CardRevisions.CURRENT) -> Dictionary:
	var starter := {
		"bellHammer": {"name": "Bell Hammer", "type": "attack", "cost": 1,
			"effects": [_attack(7)], "upgrade": {"effects": [_attack(10)]}},
		"hookAndBrace": {"name": "Hook and Brace", "type": "attack", "cost": 1,
			"effects": [_attack(4), _block(4)], "upgrade": {"effects": [_attack(6), _block(6)]}},
		"closeShutters": {"name": "Close Shutters", "type": "skill", "cost": 1,
			"effects": [_block(6)], "upgrade": {"effects": [_block(9)]}},
		"copperSplinter": {"name": "Copper Splinter", "plural": "Copper Splinters", "type": "attack", "cost": 0,
			"exhaust": true, "effects": [_attack(3)], "upgrade": {"effects": [_attack(5)]}},
		"tearTheClapper": {"name": "Tear the Clapper", "type": "skill", "cost": 1,
			"effects": [{"kind": "create", "card": "copperSplinter", "amount": 3}],
			"upgrade": {"effects": [{"kind": "create", "card": "copperSplinter", "amount": 4}]}},
		"steadyRinging": {"name": "Steady Ringing", "type": "power", "cost": 1,
			"effects": [_status("self", "dexterity", 1)],
			"upgrade": {"effects": [_status("self", "dexterity", 2)]}},
		"rustFlake": {"name": "Rust Flake", "type": "status", "cost": 0,
			"unplayable": true, "ethereal": true, "effects": []},
		CampaignEvents.SILT_KNOT: {"name": "Silt Knot", "type": "curse", "cost": 0, "character": Characters.NEUTRAL,
			"introduced_in": Campaign.TIDEWORKS_EVENTS_VERSION, "unplayable": true, "effects": []},
		"dross": {"name": "Dross", "type": "status", "cost": 1, "combat_only": true,
			"exhaust": true, "effects": [_block(3)]},
		"cathedralSweep": {"name": "Cathedral Sweep", "type": "attack", "cost": 1,
			"effects": [{"kind": "area", "amount": 5}],
			"upgrade": {"effects": [{"kind": "area", "amount": 8}]}},
		"tollTwice": {"name": "Toll Twice", "type": "attack", "cost": 1,
			"effects": [_attack(4, 2)], "upgrade": {"effects": [_attack(5, 2)]}},
		"markTheSeam": {"name": "Mark the Seam", "type": "skill", "cost": 0,
			"exhaust": true, "effects": [_status("enemy", "vulnerable", 1)],
			"upgrade": {"effects": [_status("enemy", "vulnerable", 2)]}},
		"bitterOil": {"name": "Bitter Oil", "type": "skill", "cost": 1,
			"effects": [_status("enemy", "poison", 3), _status("enemy", "weak", 1)],
			"upgrade": {"effects": [_status("enemy", "poison", 5), _status("enemy", "weak", 1)]}},
		"woundUp": {"name": "Wound Up", "type": "skill", "cost": 0, "exhaust": true,
			"effects": [{"kind": "selfLoss", "amount": 2}, {"kind": "energy", "amount": 1},
				{"kind": "draw", "amount": 2}],
			"upgrade": {"effects": [{"kind": "selfLoss", "amount": 2},
				{"kind": "energy", "amount": 2}, {"kind": "draw", "amount": 2}]}},
		"hushCloth": {"name": "Hush Cloth", "type": "skill", "cost": 1, "retain": true,
			"effects": [_block(8)], "upgrade": {"effects": [_block(10)]}},
		"redSparks": {"name": "Red Sparks", "type": "skill", "cost": 1,
			"effects": [{"kind": "selfLoss", "amount": 2}, _status("self", "strength", 2)],
			"upgrade": {"effects": [{"kind": "selfLoss", "amount": 2},
				_status("self", "strength", 3)]}}
	}
	starter.merge(BellkeeperCards.cards())
	# The Bell (version 134) replaces every earlier Bellkeeper card in new runs. Old saves keep theirs.
	for id in starter:
		var owned: Dictionary = starter[id]
		if not owned.has("character") and owned.type in ["attack", "skill", "power"] and not owned.get("combat_only", false):
			owned["retired_in"] = Characters.BELL_TOWER_VERSION
	starter.merge(BellTowerCards.cards())
	var glasswright := GlasswrightCards.cards()
	for id in glasswright:
		glasswright[id]["character"] = Characters.GLASSWRIGHT
		# The Crucible (version 135) replaces every earlier Glasswright card in new runs. Old saves keep theirs.
		if glasswright[id].type in ["attack", "skill", "power"] and not glasswright[id].get("combat_only", false):
			glasswright[id]["retired_in"] = Characters.GLASS_CRUCIBLE_VERSION
	starter.merge(glasswright)
	starter.merge(CrucibleCards.cards())
	var mothbinder := MothbinderCards.cards()
	for id in mothbinder:
		mothbinder[id]["character"] = Characters.MOTHBINDER
		# The Chrysalis (version 137) replaces every earlier Mothbinder card in new runs. Old saves keep theirs.
		if mothbinder[id].type in ["attack", "skill", "power"] and not mothbinder[id].get("combat_only", false):
			mothbinder[id]["retired_in"] = Characters.MOTH_CHRYSALIS_VERSION
	starter.merge(mothbinder)
	starter.merge(ChrysalisCards.cards())
	var starreader := StarreaderCards.cards()
	for id in starreader:
		starreader[id]["character"] = Characters.STARREADER
		# The Orrery (version 136) replaces every earlier Starreader card in new runs. Old saves keep theirs.
		if starreader[id].type in ["attack", "skill", "power"] and not starreader[id].get("combat_only", false):
			starreader[id]["retired_in"] = Characters.STAR_ORRERY_VERSION
	starter.merge(starreader)
	var orrery := OrreryCards.cards()
	for id in orrery:
		orrery[id]["character"] = Characters.STARREADER
	starter.merge(orrery)
	starter.merge(NeutralCards.cards())
	starter.merge(ClimbCards.cards())
	return CardRevisions.apply(starter, version)

static func deck_presets() -> Dictionary:
	var presets := BellkeeperCards.deck_presets()
	presets.merge(GlasswrightCards.deck_presets())
	presets.merge(MothbinderCards.deck_presets())
	presets.merge(StarreaderCards.deck_presets())
	presets["wayfarer"] = [
		"neutralWaypostLantern", "neutralTrailRations", "neutralRidgeLine", "neutralBulwarkLash",
		"neutralTravelingForge", "neutralSignalFire", "bellHammer", "closeShutters", "hushCloth",
		"wedgeStrike", "steadyRinging", "tearTheClapper", "hookAndBrace"
	]
	presets["lamplight"] = [
		"neutralCampBeacon", "neutralAnchorPin", "neutralCouriersFold", "neutralPassageWedge",
		"neutralCrossingToll", "neutralCoalMark", "neutralBulwarkLash", "neutralSignalFire",
		"closeShutters", "hookAndBrace", "steadyRinging", "tearTheClapper", "wedgeStrike"
	]
	presets["stormbreak"] = [
		"neutralCloudbrace", "neutralSplinterArc", "neutralFuseCoil", "neutralForkedGust",
		"neutralStormmark", "neutralSparksplitter", "neutralRidgeLine", "neutralWaypostLantern",
		"closeShutters", "hookAndBrace", "tollTwice", "tearTheClapper", "wedgeStrike"
	]
	presets["secondwatch"] = [
		"neutralInkknife", "neutralBriarScreen", "neutralHookline", "neutralRepriseStrike",
		"neutralShelterRoll", "neutralNightwatchStandard", "neutralAnchorPin", "neutralPassageWedge",
		"closeShutters", "hookAndBrace", "tearTheClapper", "wedgeStrike", "neutralBulwarkLash"
	]
	presets["lastlight"] = [
		"neutralLastLight", "neutralPackframe", "neutralWaystone", "neutralFallowWard", "neutralRivetBurst",
		"neutralPilgrimsFlask", "neutralInkknife", "neutralCloudbrace",
		"neutralBulwarkLash", "neutralFuseCoil", "hangingWeight", "wedgeStrike", "hookAndBrace"
	]
	return presets

static func encounters() -> Dictionary:
	var roster := {
		"corroded": [{"name": "Corroded Beadle", "hp": 38, "moves": [
			{"kind": "attack", "amount": 8}, {"kind": "block", "amount": 7},
			{"kind": "attack", "amount": 6, "hits": 2}]}],
		"rookery": [
			{"name": "Gutter Chime", "hp": 22, "moves": [
				{"kind": "attack", "amount": 5}, {"kind": "weak", "amount": 1},
				{"kind": "attack", "amount": 7}]},
			{"name": "Lead Talon", "hp": 27, "moves": [
				{"kind": "strength", "amount": 2}, {"kind": "attack", "amount": 6},
				{"kind": "attack", "amount": 4, "hits": 2}]}
		],
		"sexton": [{"name": "Sexton of Glass", "hp": 74, "moves": [
			{"kind": "vulnerable", "amount": 2}, {"kind": "attack", "amount": 13},
			{"kind": "block", "amount": 12}, {"kind": "attack", "amount": 5, "hits": 3},
			{"kind": "strength", "amount": 3}]}],
		"carillon": [{"name": "The Drowned Carillon", "hp": 108, "moves": [
			{"kind": "brace", "amount": 12},
			{"kind": "charged_attack", "amount": 13, "hits": 2},
			{"kind": "attack", "amount": 11},
			{"kind": "strength", "amount": 2}]}]
	}
	# A later Tideworks fight pairs the Block of the Beadle with the Chime's Weak.
	roster["bell_escort"] = [roster["corroded"][0], roster["rookery"][0]]
	# The campaign version asks for more deliberate guarding and faster scaling.
	# Keep the recorded demonstration's encounter and values available in the lab.
	roster["carillon_trial"] = [{"name": "The Drowned Carillon", "hp": 108, "moves": [
		{"kind": "brace", "amount": 14}, {"kind": "charged_attack", "amount": 17, "hits": 2},
		{"kind": "attack", "amount": 13}, {"kind": "strength", "amount": 3},
		{"kind": "attack", "amount": 7, "hits": 3}
	]}]
	roster.merge(CampaignEncounters.encounters())
	return roster

static func starting_deck(character := Characters.BELLKEEPER, tideworks_starter := true,
		ringfall_starter := true, version := 0) -> Array:
	if character == Characters.GLASSWRIGHT:
		return CrucibleCards.starting_deck() if version >= Characters.GLASS_CRUCIBLE_VERSION else GlasswrightCards.starting_deck()
	if character == Characters.MOTHBINDER:
		if version >= Characters.MOTH_CHRYSALIS_VERSION:
			return ChrysalisCards.starting_deck()
		return MothbinderCards.starting_deck(tideworks_starter)
	if character == Characters.STARREADER:
		return OrreryCards.starting_deck() if version >= Characters.STAR_ORRERY_VERSION else StarreaderCards.starting_deck(ringfall_starter)
	if version >= Characters.BELL_TOWER_VERSION:
		return BellTowerCards.starting_deck()
	return [
		"bellHammer", "bellHammer", "bellHammer", "closeShutters", "closeShutters",
		"hookAndBrace", "hushCloth", "markTheSeam", "tearTheClapper", "woundUp"
	]

# Version 123 retires the oldest shared relics from new runs and adds the clockwork set.
# Relics that burn the hand spare its last cards only in the long climb, so only there do they say so.
const KEPT_CARDS_NOTE := " Your last %d cards never burn."

static func note_kept_cards(relics: Dictionary, spared: bool) -> void:
	for id in relics:
		for effect in relics[id].effects:
			if effect is Dictionary and effect.has("keep"):
				var note: String = KEPT_CARDS_NOTE % int(effect.keep)
				relics[id].description = relics[id].description.trim_suffix(note) + (note if spared else "")

static func relics() -> Dictionary:
	var result := _legacy_relics()
	for id in result:
		var relic: Dictionary = result[id]
		if not relic.has("character") and not relic.get("starter_only", false) and not relic.get("bargain", false) \
				and relic.get("introduced_in", 0) <= ClockworkRelics.RETIRED_THROUGH:
			relic["retired_in"] = ClockworkRelics.CLOCKWORK_VERSION
	result.merge(ClockworkRelics.relics())
	for id in result:
		var relic: Dictionary = result[id]
		if not relic.has("character") and not relic.get("starter_only", false) and not relic.get("bargain", false) \
				and relic.get("introduced_in", 0) > ClockworkRelics.RETIRED_THROUGH \
				and relic.get("introduced_in", 0) <= BallastRelics.RETIRED_THROUGH:
			relic["retired_in"] = BallastRelics.BALLAST_VERSION
	result.merge(BallastRelics.relics())
	for id in result:
		var relic: Dictionary = result[id]
		if not relic.has("character") and not relic.get("starter_only", false) and not relic.get("bargain", false) \
				and relic.get("introduced_in", 0) > BallastRelics.RETIRED_THROUGH \
				and relic.get("introduced_in", 0) <= LanternRelics.RETIRED_THROUGH:
			relic["retired_in"] = LanternRelics.LANTERN_VERSION
	result.merge(LanternRelics.relics())
	for id in result:
		var relic: Dictionary = result[id]
		if not relic.has("character") and not relic.get("starter_only", false) and not relic.get("bargain", false) \
				and relic.get("introduced_in", 0) > LanternRelics.RETIRED_THROUGH \
				and relic.get("introduced_in", 0) <= WaysideRelics.RETIRED_THROUGH:
			relic["retired_in"] = WaysideRelics.WAYSIDE_VERSION
	result.merge(WaysideRelics.relics())
	for id in result:
		var relic: Dictionary = result[id]
		if not relic.get("starter_only", false) and (relic.get("bargain", false) or relic.has("character")) \
				and relic.get("introduced_in", 0) <= KindredRelics.RETIRED_THROUGH:
			relic["retired_in"] = KindredRelics.KINDRED_VERSION
	result.merge(KindredRelics.relics())
	for id in RefitRelics.REPLACES:
		result[id]["retired_in"] = RefitRelics.REFIT_VERSION
	result.merge(RefitRelics.relics())
	result.merge(BossRelics.relics())
	return result

static func _legacy_relics() -> Dictionary:
	return {
		"bankedCrucible": {
			"name": "Banked Crucible",
			"description": "Start each fight with 2 Heat.",
			"character": Characters.GLASSWRIGHT, "starter_only": true,
			"trigger": "combat_start", "effects": [{"kind": "heat", "amount": 2}]
		},
		"spindleCharm": {
			"name": "Spindle Charm",
			"description": "Gain 1 Energy after your first successful Follow each fight.",
			"character": Characters.MOTHBINDER, "starter_only": true,
			"trigger": "first_follow", "effects": [{"kind": "energy", "amount": 1}]
		},
		"dawnCompass": {
			"name": "Dawn Compass",
			"description": "Gain 1 Energy after setting your first Omen each fight.",
			"character": Characters.STARREADER, "starter_only": true,
			"trigger": "first_omen", "effects": [{"kind": "energy", "amount": 1}]
		},
		"copperLatch": {
			"name": "Copper Latch",
			"description": "The first card you play that Exhausts each combat grants 1 Energy.",
			"trigger": "first_played_exhaust",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"spareRatchet": {
			"name": "Spare Ratchet",
			"description": "Draw 1 additional card at the start of combat.",
			"trigger": "combat_start",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"kettlePlate": {
			"name": "Kettle Plate",
			"description": "Gain 8 Block after the first Power you play each combat.",
			"trigger": "first_played_power",
			"effects": [_block(8)]
		},
		"engraversLens": {
			"name": "Engraver’s Lens",
			"description": "Gain 4 Block after the first upgraded card you play each combat.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "first_upgraded_card",
			"effects": [_block(4)]
		},
		"fractureGauge": {
			"name": "Fracture Gauge",
			"description": "Once per fight, draw 1 card after a card you play removes an enemy’s last Block.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "first_block_break",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"nightGlass": {
			"name": "Night Glass",
			"description": "The first time you play a Retain card each combat, gain 1 Energy.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "first_played_retain",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"routStandard": {
			"name": "Rout Standard",
			"description": "Once per fight, gain 1 Energy after a card you play defeats an enemy and leaves another alive.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "first_partial_kill",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"thirdBell": {
			"name": "Third Bell",
			"description": "Gain 1 Strength at the start of your third turn, before any Omens resolve.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "turn_three",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"wickCoil": {
			"name": "Wick Coil",
			"description": "Draw 2 cards after the first potion you use each combat.",
			"introduced_in": GUILD_RELICS_VERSION, "trigger": "first_potion",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"leadSounding": {
			"name": "Lead Sounding",
			"description": "Start each fight with 6 Block.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "combat_start",
			"effects": [_block(6)]
		},
		"tarnishedPin": {
			"name": "Tarnished Pin",
			"description": "At the start of each fight, give every enemy 1 Vulnerable.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "combat_start",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}]
		},
		"tallyWheel": {
			"name": "Tally Wheel",
			"description": "Draw 2 more cards at the start of your second turn.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "turn_two",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"breachWedge": {
			"name": "Breach Wedge",
			"description": "Once per fight, gain 5 Block after a card you play removes an enemy’s last Block.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "first_block_break",
			"effects": [_block(5)]
		},
		"emberBead": {
			"name": "Ember Bead",
			"description": "Gain 1 Strength after the first Power you play each combat.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "first_played_power",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"corkFloat": {
			"name": "Cork Float",
			"description": "Gain 6 Block after the first potion you use each combat.",
			"introduced_in": CURIO_RELICS_VERSION, "trigger": "first_potion",
			"effects": [_block(6)]
		},
		"ropewalkKnot": {
			"name": "Ropewalk Knot",
			"description": "Draw 1 card after the first Skill you play each combat.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "first_played_skill",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"sextonsCoin": {
			"name": "Sexton’s Coin",
			"description": "Heal 4 HP the first time a card you play defeats an enemy each combat.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "first_kill",
			"effects": [{"kind": "heal", "amount": 4}]
		},
		"fourthChime": {
			"name": "Fourth Chime",
			"description": "Gain 2 Energy at the start of your fourth turn.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "turn_four",
			"effects": [{"kind": "energy", "amount": 2}]
		},
		"brassThimble": {
			"name": "Brass Thimble",
			"description": "Start each fight with 1 Dexterity.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "combat_start",
			"effects": [_status("self", "dexterity", 1)]
		},
		"sootLantern": {
			"name": "Soot Lantern",
			"description": "At the start of each fight, give every enemy 1 Weak.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "combat_start",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 1}]
		},
		"mendedBellrope": {
			"name": "Mended Bellrope",
			"description": "Heal 3 HP at the start of your third turn.",
			"introduced_in": CHANDLER_RELICS_VERSION, "trigger": "turn_three",
			"effects": [{"kind": "heal", "amount": 3}]
		},
		"gaffersGlove": {
			"name": "Gaffer’s Glove",
			"description": "Gain 4 Block after the first Attack you play each combat.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "first_played_attack",
			"effects": [_block(4)]
		},
		"tinderPouch": {
			"name": "Tinder Pouch",
			"description": "At the start of each fight, give every enemy 2 Scorch.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "combat_start",
			"effects": [{"kind": "area_status", "status": "scorch", "amount": 2}]
		},
		"fogHorn": {
			"name": "Fog Horn",
			"description": "Gain 10 Block at the start of your fourth turn.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "turn_four",
			"effects": [_block(10)]
		},
		"cinderTongs": {
			"name": "Cinder Tongs",
			"description": "Draw 1 card after the first card you play that Exhausts each combat.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "first_played_exhaust",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"tatteredPennant": {
			"name": "Tattered Pennant",
			"description": "Gain 8 Block the first time a card you play defeats an enemy while another still stands.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "first_partial_kill",
			"effects": [_block(8)]
		},
		"pilgrimsCandle": {
			"name": "Pilgrim’s Candle",
			"description": "Draw 2 cards the first time a card you play defeats an enemy each combat.",
			"introduced_in": TINKER_RELICS_VERSION, "trigger": "first_kill",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"saltedLedger": {
			"name": "Salted Ledger",
			"description": "Draw 2 more cards at the start of each fight.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "combat_start",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"keelPlank": {
			"name": "Keel Plank",
			"description": "Gain 8 Block at the start of your second turn.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "turn_two",
			"effects": [_block(8)]
		},
		"gallowsChalk": {
			"name": "Gallows Chalk",
			"description": "Gain 1 Strength the first time a card you play defeats an enemy each combat.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "first_kill",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"chimeworkSpring": {
			"name": "Chimework Spring",
			"description": "Gain 1 Energy after the first Power you play each combat.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "first_played_power",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"rivetPouch": {
			"name": "Rivet Pouch",
			"description": "After the first Attack you play each combat, give every enemy 1 Vulnerable.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "first_played_attack",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}]
		},
		"ashCirclet": {
			"name": "Ash Circlet",
			"description": "At the start of your third turn, give every enemy 3 Scorch.",
			"introduced_in": SHIPWRIGHT_RELICS_VERSION, "trigger": "turn_three",
			"effects": [{"kind": "area_status", "status": "scorch", "amount": 3}]
		},
		"lanternWick": {
			"name": "Lantern Wick",
			"description": "Draw 1 card after the first card with Retain you play each combat.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "first_played_retain",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"harborBell": {
			"name": "Harbor Bell",
			"description": "Gain 1 Strength at the start of your fourth turn.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "turn_four",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"tallowSeal": {
			"name": "Tallow Seal",
			"description": "Gain 1 Energy the first time a card you play removes an enemy's last Block each combat.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "first_block_break",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"mooringHook": {
			"name": "Mooring Hook",
			"description": "Gain 1 Strength after the first potion you use each combat.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "first_potion",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"tideQuill": {
			"name": "Tide Quill",
			"description": "Draw 1 card after the first upgraded card you play each combat.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "first_upgraded_card",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"slateCharm": {
			"name": "Slate Charm",
			"description": "At the start of your second turn, give every enemy 1 Weak.",
			"introduced_in": HARBOR_RELICS_VERSION, "trigger": "turn_two",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 1}]
		},
		"wickTrimmer": {
			"name": "Wick Trimmer",
			"description": "Gain 6 Block after the first card you play that Exhausts each combat.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "first_played_exhaust",
			"effects": [_block(6)]
		},
		"lampOil": {
			"name": "Lamp Oil",
			"description": "Heal 3 HP after the first Skill you play each combat.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "first_played_skill",
			"effects": [{"kind": "heal", "amount": 3}]
		},
		"lamplightersPole": {
			"name": "Lamplighter's Pole",
			"description": "Gain 1 Energy at the start of your third turn.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "turn_three",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"oilcloth": {
			"name": "Oilcloth",
			"description": "Draw 2 cards at the start of your fourth turn.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "turn_four",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"soapstone": {
			"name": "Soapstone",
			"description": "At the start of each fight, give every enemy 2 Poison.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "combat_start",
			"effects": [{"kind": "area_status", "status": "poison", "amount": 2}]
		},
		"chainLink": {
			"name": "Chain Link",
			"description": "The first time a card you play defeats an enemy while another still stands, gain 5 Block and draw 1 card.",
			"introduced_in": LAMPLIGHTER_RELICS_VERSION, "trigger": "first_partial_kill",
			"effects": [_block(5), {"kind": "draw", "amount": 1}]
		},
		"mapPin": {
			"name": "Map Pin",
			"description": "Gain 5 Block after the first Skill you play each combat.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "first_played_skill",
			"effects": [_block(5)]
		},
		"tallyStick": {
			"name": "Tally Stick",
			"description": "Gain 1 Energy at the start of your second turn.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "turn_two",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"brineJar": {
			"name": "Brine Jar",
			"description": "The first time a card you play removes an enemy's last Block each combat, give every enemy 3 Poison.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "first_block_break",
			"effects": [{"kind": "area_status", "status": "poison", "amount": 3}]
		},
		"surveyorsRope": {
			"name": "Surveyor's Rope",
			"description": "Heal 5 HP the first time a card you play defeats an enemy each combat.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "first_kill",
			"effects": [{"kind": "heal", "amount": 5}]
		},
		"driftGlass": {
			"name": "Drift Glass",
			"description": "Gain 1 Energy after the first potion you use each combat.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "first_potion",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"sternLamp": {
			"name": "Stern Lamp",
			"description": "Gain 10 Block at the start of your third turn.",
			"introduced_in": SURVEYOR_RELICS_VERSION, "trigger": "turn_three",
			"effects": [_block(10)]
		},
		"ropeLadder": {
			"name": "Rope Ladder",
			"description": "Draw 2 cards after the first Power you play each combat.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "first_played_power",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"riverStone": {
			"name": "River Stone",
			"description": "At the start of your fourth turn, give every enemy 2 Weak.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "turn_four",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 2}]
		},
		"ferrymansLantern": {
			"name": "Ferryman's Lantern",
			"description": "Gain 6 Block after the first card with Retain you play each combat.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "first_played_retain",
			"effects": [_block(6)]
		},
		"eelskin": {
			"name": "Eelskin",
			"description": "Gain 1 Energy after the first upgraded card you play each combat.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "first_upgraded_card",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"lockKeeper": {
			"name": "Lock Keeper",
			"description": "Gain 1 Strength the first time a card you play removes an enemy's last Block each combat.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "first_block_break",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"oarlock": {
			"name": "Oarlock",
			"description": "Draw 1 card after the first Attack you play each combat.",
			"introduced_in": FERRY_RELICS_VERSION, "trigger": "first_played_attack",
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"cinderAnvil": {
			"name": "Cinder Anvil",
			"description": "Gain 1 Strength after the first card you play that Exhausts each combat.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "first_played_exhaust",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"hymnBook": {
			"name": "Hymn Book",
			"description": "Gain 1 Energy after the first Skill you play each combat.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "first_played_skill",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"tollRope": {
			"name": "Toll Rope",
			"description": "Gain 1 Energy after the first Attack you play each combat.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "first_played_attack",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"barnacle": {
			"name": "Barnacle",
			"description": "Gain 8 Block the first time a card you play defeats an enemy each combat.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "first_kill",
			"effects": [_block(8)]
		},
		"weirStone": {
			"name": "Weir Stone",
			"description": "At the start of your second turn, give every enemy 3 Poison.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "turn_two",
			"effects": [{"kind": "area_status", "status": "poison", "amount": 3}]
		},
		"salvageHook": {
			"name": "Salvage Hook",
			"description": "Gain 1 Strength after the first upgraded card you play each combat.",
			"introduced_in": WEIR_RELICS_VERSION, "trigger": "first_upgraded_card",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"raggedBanner": {
			"name": "Ragged Banner",
			"description": "Gain 1 Strength the first time a card you play defeats an enemy while another still stands each combat.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "first_partial_kill",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"hearthBrick": {
			"name": "Hearth Brick",
			"description": "Heal 4 HP after the first Power you play each combat.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "first_played_power",
			"effects": [{"kind": "heal", "amount": 4}]
		},
		"patienceStone": {
			"name": "Patience Stone",
			"description": "Gain 1 Strength after the first card with Retain you play each combat.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "first_played_retain",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"watchGlass": {
			"name": "Watch Glass",
			"description": "Draw 2 cards at the start of your third turn.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "turn_three",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"salveCork": {
			"name": "Salve Cork",
			"description": "Heal 5 HP after the first potion you use each combat.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "first_potion",
			"effects": [{"kind": "heal", "amount": 5}]
		},
		"burnisher": {
			"name": "Burnisher",
			"description": "After the first upgraded card you play each combat, give every enemy 1 Vulnerable.",
			"introduced_in": WATCH_RELICS_VERSION, "trigger": "first_upgraded_card",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 1}]
		},
		"bankedEmber": {
			"name": "Banked Ember",
			"description": "The first time you end a turn with unspent Energy each combat, gain 8 Block.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "turn_end_energy",
			"effects": [_block(8)]
		},
		"misersPurse": {
			"name": "Miser's Purse",
			"description": "The first time you end a turn with unspent Energy each combat, gain 1 Strength.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "turn_end_energy",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"slackTide": {
			"name": "Slack Tide",
			"description": "The first time you end a turn with unspent Energy each combat, give every enemy 1 Weak.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "turn_end_energy",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 1}]
		},
		"grudgeKnot": {
			"name": "Grudge Knot",
			"description": "The first time an enemy's turn costs you HP each combat, gain 1 Strength.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "first_enemy_wound",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"bruiseSalve": {
			"name": "Bruise Salve",
			"description": "The first time an enemy's turn costs you HP each combat, heal 4 HP.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "first_enemy_wound",
			"effects": [{"kind": "heal", "amount": 4}]
		},
		"shellPlate": {
			"name": "Shell Plate",
			"description": "The first time an enemy's turn costs you HP each combat, gain 6 Block.",
			"introduced_in": KEEPER_RELICS_VERSION, "trigger": "first_enemy_wound",
			"effects": [_block(6)]
		},
		"deckhandsGlove": {
			"name": "Deckhand's Glove",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, draw 2 cards.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"turnstone": {
			"name": "Turnstone",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, gain 1 Energy.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"millwheel": {
			"name": "Millwheel",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, gain 7 Block.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [_block(7)]
		},
		"spindle": {
			"name": "Spindle",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, gain 1 Strength.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"siltSieve": {
			"name": "Silt Sieve",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, give every enemy 3 Poison.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [{"kind": "area_status", "status": "poison", "amount": 3}]
		},
		"loomShuttle": {
			"name": "Loom Shuttle",
			"description": "The first time your discard pile is shuffled into your draw pile each combat, heal 4 HP.",
			"introduced_in": MILL_RELICS_VERSION, "trigger": "first_reshuffle",
			"effects": [{"kind": "heal", "amount": 4}]
		},
		"lastCandle": {
			"name": "Last Candle",
			"description": "The first time you are at or below half HP each combat, heal 6 HP.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [{"kind": "heal", "amount": 6}]
		},
		"splintedShield": {
			"name": "Splinted Shield",
			"description": "The first time you are at or below half HP each combat, gain 10 Block.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [_block(10)]
		},
		"bloodOath": {
			"name": "Blood Oath",
			"description": "The first time you are at or below half HP each combat, gain 2 Strength.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [{"kind": "strength", "amount": 2}]
		},
		"hollowBell": {
			"name": "Hollow Bell",
			"description": "The first time you are at or below half HP each combat, give every enemy 2 Weak.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 2}]
		},
		"rustedNail": {
			"name": "Rusted Nail",
			"description": "The first time you are at or below half HP each combat, give every enemy 2 Vulnerable.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 2}]
		},
		"tarCloak": {
			"name": "Tar Cloak",
			"description": "The first time you are at or below half HP each combat, gain 2 Dexterity.",
			"introduced_in": BRINK_RELICS_VERSION, "trigger": "first_bloodied",
			"effects": [{"kind": "status", "target": "self", "status": "dexterity", "amount": 2}]
		},
		"saltWard": {
			"name": "Salt Ward",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, remove up to 2 of each.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "cleanse", "amount": 2}]
		},
		"thornCollar": {
			"name": "Thorn Collar",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, deal 6 damage to every enemy.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "blast", "amount": 6}]
		},
		"leadLining": {
			"name": "Lead Lining",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, gain 1 Dexterity.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "status", "target": "self", "status": "dexterity", "amount": 1}]
		},
		"spiteThorn": {
			"name": "Spite Thorn",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, gain 1 Strength.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"bitterRoot": {
			"name": "Bitter Root",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, heal 5 HP.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "heal", "amount": 5}]
		},
		"gallStone": {
			"name": "Gall Stone",
			"description": "The first time you gain Weak, Vulnerable, Poison or Scorch each combat, give every enemy 3 Poison.",
			"introduced_in": WARD_RELICS_VERSION, "trigger": "first_debuffed",
			"effects": [{"kind": "area_status", "status": "poison", "amount": 3}]
		},
		"hushWeight": {
			"name": "Hush Weight",
			"description": "The first time an enemy gains Strength each combat, every enemy loses up to 2 Strength.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "sap", "amount": 2}]
		},
		"dampingCloth": {
			"name": "Damping Cloth",
			"description": "The first time an enemy gains Strength each combat, give every enemy 2 Weak.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 2}]
		},
		"rivalsMark": {
			"name": "Rival's Mark",
			"description": "The first time an enemy gains Strength each combat, gain 2 Strength.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "strength", "amount": 2}]
		},
		"steadyHand": {
			"name": "Steady Hand",
			"description": "The first time an enemy gains Strength each combat, gain 1 Dexterity.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "status", "target": "self", "status": "dexterity", "amount": 1}]
		},
		"challengeCoin": {
			"name": "Challenge Coin",
			"description": "The first time an enemy gains Strength each combat, deal 5 damage to every enemy.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "blast", "amount": 5}]
		},
		"mendersThread": {
			"name": "Mender's Thread",
			"description": "The first time an enemy gains Strength each combat, heal 5 HP.",
			"introduced_in": RIVAL_RELICS_VERSION, "trigger": "first_enemy_strength",
			"effects": [{"kind": "heal", "amount": 5}]
		},
		"liningPocket": {
			"name": "Lining Pocket",
			"description": "The first time you play a fourth card in one turn each combat, draw 2 cards.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"secondBellows": {
			"name": "Second Bellows",
			"description": "The first time you play a fourth card in one turn each combat, gain 1 Energy.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"openPalm": {
			"name": "Open Palm",
			"description": "The first time you play a fourth card in one turn each combat, gain 8 Block.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [_block(8)]
		},
		"emptyScabbard": {
			"name": "Empty Scabbard",
			"description": "The first time you play a fourth card in one turn each combat, gain 1 Strength.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"lastEmber": {
			"name": "Last Ember",
			"description": "The first time you play a fourth card in one turn each combat, deal 6 damage to every enemy.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [{"kind": "blast", "amount": 6}]
		},
		"quietTithe": {
			"name": "Quiet Tithe",
			"description": "The first time you play a fourth card in one turn each combat, heal 4 HP.",
			"introduced_in": POCKET_RELICS_VERSION, "trigger": "fourth_card_turn",
			"effects": [{"kind": "heal", "amount": 4}]
		},
		"tollPurse": {
			"name": "Toll Purse",
			"description": "Whenever you reach a merchant, gain 35 gold.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "enter_shop",
			"effects": [{"kind": "gold", "amount": 35}]
		},
		"roadsideCairn": {
			"name": "Roadside Cairn",
			"description": "Whenever you reach an event, heal 8 HP.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "enter_event",
			"effects": [{"kind": "heal", "amount": 8}]
		},
		"beddingRoll": {
			"name": "Bedding Roll",
			"description": "Resting to recover heals 8 more HP.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "rest_heal",
			"effects": [{"kind": "heal", "amount": 8}]
		},
		"whetstoneKit": {
			"name": "Whetstone Kit",
			"description": "Upgrading a card at a rest site also heals 10 HP.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "rest_upgrade",
			"effects": [{"kind": "heal", "amount": 10}]
		},
		"pilgrimsFlask": {
			"name": "Pilgrim's Flask",
			"description": "Whenever you win a fight, heal 2 HP.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "win_fight",
			"effects": [{"kind": "heal", "amount": 2}]
		},
		"bountyLedger": {
			"name": "Bounty Ledger",
			"description": "Whenever you defeat an elite encounter, gain 40 more gold.",
			"introduced_in": WAYFARER_RELICS_VERSION, "trigger": "win_elite",
			"effects": [{"kind": "gold", "amount": 40}]
		},
		"stoutThread": {
			"name": "Stout Thread",
			"description": "When you take this, gain 8 maximum HP and 8 HP.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "max_hp", "amount": 8}]
		},
		"sealedPurse": {
			"name": "Sealed Purse",
			"description": "When you take this, gain 90 gold.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "gold", "amount": 90}]
		},
		"grindersGift": {
			"name": "Grinder's Gift",
			"description": "When you take this, upgrade 2 random cards in your deck.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "upgrade", "amount": 2}]
		},
		"deepSash": {
			"name": "Deep Sash",
			"description": "When you take this, gain 1 potion slot.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "potion_slot", "amount": 1}]
		},
		"crateOfVials": {
			"name": "Crate of Vials",
			"description": "When you take this, fill up to 2 empty potion slots with random potions.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "potion", "amount": 2}]
		},
		"warmLadle": {
			"name": "Warm Ladle",
			"description": "When you take this, heal 24 HP.",
			"introduced_in": SATCHEL_RELICS_VERSION, "trigger": "pickup",
			"effects": [{"kind": "heal", "amount": 24}]
		},
		"breakwaterBell": {
			"name": "Breakwater Bell",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, gain 1 Energy on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"harborLog": {
			"name": "Harbor Log",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, draw 2 more cards on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "draw", "amount": 2}]
		},
		"unbowedCrest": {
			"name": "Unbowed Crest",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, gain 1 Strength on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"answeringHammer": {
			"name": "Answering Hammer",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, deal 8 damage to every enemy on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "blast", "amount": 8}]
		},
		"openedGuard": {
			"name": "Opened Guard",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, give every enemy 2 Vulnerable on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 2}]
		},
		"seasonedPlanks": {
			"name": "Seasoned Planks",
			"description": "The first time your Block stops all damage from the enemies' turn each combat, gain 1 Dexterity on your next turn.",
			"introduced_in": BREAKWATER_RELICS_VERSION, "trigger": "first_clean_round",
			"effects": [{"kind": "status", "target": "self", "status": "dexterity", "amount": 1}]
		},
		"strikersCount": {
			"name": "Striker's Count",
			"description": "Every fifth Attack you play in a combat, gain 1 Strength.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "attack", "every": 5,
			"effects": [{"kind": "strength", "amount": 1}]
		},
		"knottedCord": {
			"name": "Knotted Cord",
			"description": "Every fifth Skill you play in a combat, gain 1 Dexterity.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "skill", "every": 5,
			"effects": [{"kind": "status", "target": "self", "status": "dexterity", "amount": 1}]
		},
		"beadAbacus": {
			"name": "Bead Abacus",
			"description": "Every eighth card you play in a combat, gain 1 Energy.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "card", "every": 8,
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"ashPips": {
			"name": "Ash Pips",
			"description": "Every second card you play that Exhausts in a combat, gain 5 Block.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "exhaust", "every": 2,
			"effects": [_block(5)]
		},
		"scoredTablet": {
			"name": "Scored Tablet",
			"description": "Every second upgraded card you play in a combat, draw 1 card.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "upgraded", "every": 2,
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"waterClock": {
			"name": "Water Clock",
			"description": "At the start of every third turn in a combat, deal 6 damage to every enemy.",
			"introduced_in": ABACUS_RELICS_VERSION, "trigger": "tally", "counts": "turn", "every": 3,
			"effects": [{"kind": "blast", "amount": 6}]
		},
		"overwoundSpring": {
			"name": "Overwound Spring",
			"description": "Gain 1 more Energy each turn. Cost: every enemy starts each fight with 2 Strength.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "each_turn", "cost": {"enemy_strength": 2},
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"bottomlessSatchel": {
			"name": "Bottomless Satchel",
			"description": "Draw 1 more card each turn. Cost: lose 3 HP at the start of each fight, but never your last.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "each_turn", "cost": {"fight_hp": 3},
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"glassHeart": {
			"name": "Glass Heart",
			"description": "Start each fight with 3 Strength. Cost: lose 14 maximum HP when you take this.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "combat_start", "cost": {"max_hp": 14},
			"effects": [{"kind": "strength", "amount": 3}]
		},
		"leadenAnchor": {
			"name": "Leaden Anchor",
			"description": "Start each fight with 10 Block and 2 Dexterity. Cost: also start with 2 Weak.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "combat_start", "cost": {"fight_weak": 2},
			"effects": [_block(10), {"kind": "status", "target": "self", "status": "dexterity", "amount": 2}]
		},
		"debtorsSeal": {
			"name": "Debtor's Seal",
			"description": "When you take this, gain 220 gold. Cost: resting heals 8 less HP.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "pickup", "cost": {"rest_heal": 8},
			"effects": [{"kind": "gold", "amount": 220}]
		},
		"hungryGrindstone": {
			"name": "Hungry Grindstone",
			"description": "When you take this, upgrade 4 random cards. Cost: lose all your gold.",
			"introduced_in": BARGAIN_RELICS_VERSION, "bargain": true,
			"trigger": "pickup", "cost": {"all_gold": 1},
			"effects": [{"kind": "upgrade", "amount": 4}]
		},
		"crackedTongue": {
			"name": "Cracked Tongue",
			"description": "Each card you play that removes an enemy's last Block also deals 4 damage to every enemy.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.BELLKEEPER,
			"trigger": "tally", "counts": "break", "every": 1,
			"effects": [{"kind": "blast", "amount": 4}]
		},
		"furnaceRoll": {
			"name": "Furnace Roll",
			"description": "Every third card you play that Exhausts in a combat, gain 1 Energy, at most once each turn.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.BELLKEEPER,
			"trigger": "tally", "counts": "exhaust", "every": 3, "once_per_turn": true,
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"cinderApron": {
			"name": "Cinder Apron",
			"description": "At the start of each turn, gain 1 Block for each card in your Exhaust pile, up to 6.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.BELLKEEPER,
			"trigger": "each_turn",
			"effects": [{"kind": "exhaust_pile_block", "amount": 1, "limit": 6}]
		},
		"slowKiln": {
			"name": "Slow Kiln",
			"description": "At the start of each turn, gain 1 Heat.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.GLASSWRIGHT,
			"trigger": "each_turn",
			"effects": [{"kind": "heat", "amount": 1}]
		},
		"annealingFork": {
			"name": "Annealing Fork",
			"description": "Every fourth Heat you spend in a combat, draw 1 card.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.GLASSWRIGHT,
			"trigger": "tally", "counts": "heat_spent", "every": 4,
			"effects": [{"kind": "draw", "amount": 1}]
		},
		"crucibleLid": {
			"name": "Crucible Lid",
			"description": "Whenever you end your turn with 4 or more Heat, gain 5 Block.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.GLASSWRIGHT,
			"trigger": "turn_end_heat", "at_least": 4,
			"effects": [_block(5)]
		},
		"silkBobbin": {
			"name": "Silk Bobbin",
			"description": "Every third card that Follows in a combat, gain 1 Energy.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.MOTHBINDER,
			"trigger": "tally", "counts": "follow", "every": 3,
			"effects": [{"kind": "energy", "amount": 1}]
		},
		"wingDust": {
			"name": "Wing Dust",
			"description": "Every second card that Follows in a combat, give every enemy 2 Poison.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.MOTHBINDER,
			"trigger": "tally", "counts": "follow", "every": 2,
			"effects": [{"kind": "area_status", "status": "poison", "amount": 2}]
		},
		"twinSpool": {
			"name": "Twin Spool",
			"description": "Each turn starts as if you had just played a Skill, so the first card can Follow.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.MOTHBINDER,
			"trigger": "each_turn",
			"effects": [{"kind": "prime_follow", "amount": 1, "card_type": "skill"}]
		},
		"starChart": {
			"name": "Star Chart",
			"description": "Whenever one of your Omens resolves, gain 3 Block.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.STARREADER,
			"trigger": "tally", "counts": "omen", "every": 1,
			"effects": [_block(3)]
		},
		"foldedAlmanac": {
			"name": "Folded Almanac",
			"description": "Start each fight with an Omen set: gain 1 Energy and draw 1 card.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.STARREADER,
			"trigger": "combat_start",
			"effects": [{"kind": "set_omen", "amount": 1, "effects": [{"kind": "energy", "amount": 1}, {"kind": "draw", "amount": 1}]}]
		},
		"secondSight": {
			"name": "Second Sight",
			"description": "Whenever you Unseal an Omen, draw 1 card.",
			"introduced_in": VOCATION_RELICS_VERSION, "character": Characters.STARREADER,
			"trigger": "tally", "counts": "unseal", "every": 1,
			"effects": [{"kind": "draw", "amount": 1}]
		}
	}

# Version 122 retires every earlier potion from new runs and adds the alchemy set.
static func potions() -> Dictionary:
	var result := {}
	var legacy := _legacy_potions()
	for id in legacy:
		var potion: Dictionary = legacy[id]
		potion["retired_in"] = AlchemyPotions.ALCHEMY_VERSION
		result[id] = potion
	result.merge(AlchemyPotions.potions())
	return result

static func _legacy_potions() -> Dictionary:
	return {
		"sparkVial": {
			"name": "Spark Vial", "price": 40,
			"description": "Gain 2 Energy. Draw 1 card.",
			"effects": [{"kind": "energy", "amount": 2}, {"kind": "draw", "amount": 1}]
		},
		"wardglass": {
			"name": "Wardglass", "price": 35,
			"description": "Gain 10 Block.",
			"effects": [{"kind": "block", "amount": 10}]
		},
		"emberTonic": {
			"name": "Ember Tonic", "price": 35,
			"description": "Heal 8 HP.",
			"effects": [{"kind": "heal", "amount": 8}]
		},
		"brassleafCordial": {
			"name": "Brassleaf Cordial", "introduced_in": APOTHECARY_VERSION, "price": 45,
			"description": "Gain 1 Strength. Draw 2 cards.",
			"effects": [{"kind": "strength", "amount": 1}, {"kind": "draw", "amount": 2}]
		},
		"cinderSalts": {
			"name": "Cinder Salts", "introduced_in": APOTHECARY_VERSION, "price": 45,
			"description": "Deal 7 damage to all enemies. Strength, Weak, and Vulnerable do not modify this damage.",
			"effects": [{"kind": "blast", "amount": 7}]
		},
		"glassrootTonic": {
			"name": "Glassroot Tonic", "introduced_in": APOTHECARY_VERSION, "price": 45,
			"description": "Gain 2 Dexterity for this fight.",
			"effects": [_status("self", "dexterity", 2)]
		},
		"hushExtract": {
			"name": "Hush Extract", "introduced_in": APOTHECARY_VERSION, "price": 35,
			"description": "Apply 2 Weak to one enemy.",
			"effects": [_status("enemy", "weak", 2)]
		},
		"seambreakSolvent": {
			"name": "Seambreak Solvent", "introduced_in": APOTHECARY_VERSION, "price": 40,
			"description": "Remove up to 12 Block from one enemy. Apply 1 Vulnerable to it.",
			"effects": [{"kind": "strip_block", "amount": 12}, _status("enemy", "vulnerable", 1)]
		},
		"verdigrisOil": {
			"name": "Verdigris Oil", "introduced_in": APOTHECARY_VERSION, "price": 35,
			"description": "Apply 6 Poison to one enemy.",
			"effects": [_status("enemy", "poison", 6)]
		},
		"smokeVial": {
			"name": "Smoke Vial", "introduced_in": TINCTURES_VERSION, "price": 40,
			"description": "Apply 2 Weak to every enemy.",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 2}]
		},
		"tarnishDraught": {
			"name": "Tarnish Draught", "introduced_in": TINCTURES_VERSION, "price": 45,
			"description": "Apply 2 Vulnerable to every enemy.",
			"effects": [{"kind": "area_status", "status": "vulnerable", "amount": 2}]
		},
		"ironwoodSap": {
			"name": "Ironwood Sap", "introduced_in": TINCTURES_VERSION, "price": 50,
			"description": "Gain 1 Strength and 1 Dexterity for this fight.",
			"effects": [{"kind": "strength", "amount": 1}, _status("self", "dexterity", 1)]
		},
		"quickwickOil": {
			"name": "Quickwick Oil", "introduced_in": TINCTURES_VERSION, "price": 35,
			"description": "Draw 3 cards.",
			"effects": [{"kind": "draw", "amount": 3}]
		},
		"brineFlask": {
			"name": "Brine Flask", "introduced_in": TINCTURES_VERSION, "price": 40,
			"description": "Gain 6 Block. Heal 4 HP.",
			"effects": [{"kind": "block", "amount": 6}, {"kind": "heal", "amount": 4}]
		},
		"scorchPowder": {
			"name": "Scorch Powder", "introduced_in": TINCTURES_VERSION, "price": 40,
			"description": "Apply 4 Scorch to every enemy.",
			"effects": [{"kind": "area_status", "status": "scorch", "amount": 4}]
		},
		"thunderJar": {
			"name": "Thunder Jar", "introduced_in": DISTILLATES_VERSION, "price": 45,
			"description": "Deal 5 damage to all enemies. Apply 1 Weak to every enemy.",
			"effects": [{"kind": "blast", "amount": 5}, {"kind": "area_status", "status": "weak", "amount": 1}]
		},
		"copperTincture": {
			"name": "Copper Tincture", "introduced_in": DISTILLATES_VERSION, "price": 40,
			"description": "Gain 1 Energy. Gain 5 Block.",
			"effects": [{"kind": "energy", "amount": 1}, {"kind": "block", "amount": 5}]
		},
		"dawnmilk": {
			"name": "Dawnmilk", "introduced_in": DISTILLATES_VERSION, "price": 50,
			"description": "Heal 14 HP.",
			"effects": [{"kind": "heal", "amount": 14}]
		},
		"leechSalve": {
			"name": "Leech Salve", "introduced_in": DISTILLATES_VERSION, "price": 40,
			"description": "Apply 4 Poison to one enemy. Heal 3 HP.",
			"effects": [_status("enemy", "poison", 4), {"kind": "heal", "amount": 3}]
		},
		"rustBloom": {
			"name": "Rust Bloom", "introduced_in": DISTILLATES_VERSION, "price": 40,
			"description": "Apply 3 Vulnerable to one enemy.",
			"effects": [_status("enemy", "vulnerable", 3)]
		},
		"ironrootTea": {
			"name": "Ironroot Tea", "introduced_in": DISTILLATES_VERSION, "price": 55,
			"description": "Gain 2 Strength for this fight.",
			"effects": [{"kind": "strength", "amount": 2}]
		},
		"rattlingBomb": {
			"name": "Rattling Bomb", "introduced_in": ELIXIRS_VERSION, "price": 55,
			"description": "Deal 10 damage to all enemies. Strength, Weak, and Vulnerable do not modify this damage.",
			"effects": [{"kind": "blast", "amount": 10}]
		},
		"shellwax": {
			"name": "Shellwax", "introduced_in": ELIXIRS_VERSION, "price": 45,
			"description": "Gain 8 Block. Gain 1 Dexterity for this fight.",
			"effects": [{"kind": "block", "amount": 8}, _status("self", "dexterity", 1)]
		},
		"quietInk": {
			"name": "Quiet Ink", "introduced_in": ELIXIRS_VERSION, "price": 45,
			"description": "Gain 1 Energy. Draw 2 cards.",
			"effects": [{"kind": "energy", "amount": 1}, {"kind": "draw", "amount": 2}]
		},
		"bitterNettle": {
			"name": "Bitter Nettle", "introduced_in": ELIXIRS_VERSION, "price": 45,
			"description": "Apply 9 Poison to one enemy.",
			"effects": [_status("enemy", "poison", 9)]
		},
		"hearthsalt": {
			"name": "Hearthsalt", "introduced_in": ELIXIRS_VERSION, "price": 45,
			"description": "Heal 6 HP. Gain 1 Strength for this fight.",
			"effects": [{"kind": "heal", "amount": 6}, {"kind": "strength", "amount": 1}]
		},
		"cracklewine": {
			"name": "Cracklewine", "introduced_in": ELIXIRS_VERSION, "price": 45,
			"description": "Apply 1 Weak and 1 Vulnerable to every enemy.",
			"effects": [{"kind": "area_status", "status": "weak", "amount": 1},
				{"kind": "area_status", "status": "vulnerable", "amount": 1}]
		},
		"pewterDraught": {
			"name": "Pewter Draught", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 45,
			"description": "Gain 14 Block.",
			"effects": [{"kind": "block", "amount": 14}]
		},
		"emberwine": {
			"name": "Emberwine", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 45,
			"description": "Gain 2 Energy.",
			"effects": [{"kind": "energy", "amount": 2}]
		},
		"bellowsTonic": {
			"name": "Bellows Tonic", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 45,
			"description": "Gain 1 Strength for this fight. Gain 6 Block.",
			"effects": [{"kind": "strength", "amount": 1}, {"kind": "block", "amount": 6}]
		},
		"glassflyVenom": {
			"name": "Glassfly Venom", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 40,
			"description": "Apply 5 Poison and 1 Weak to one enemy.",
			"effects": [_status("enemy", "poison", 5), _status("enemy", "weak", 1)]
		},
		"ashenPhial": {
			"name": "Ashen Phial", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 40,
			"description": "Apply 2 Scorch and 1 Weak to every enemy.",
			"effects": [{"kind": "area_status", "status": "scorch", "amount": 2},
				{"kind": "area_status", "status": "weak", "amount": 1}]
		},
		"wardensBalm": {
			"name": "Warden’s Balm", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 55,
			"description": "Heal 10 HP. Gain 1 Dexterity for this fight.",
			"effects": [{"kind": "heal", "amount": 10}, _status("self", "dexterity", 1)]
		},
		"brokenSeal": {
			"name": "Broken Seal", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 45,
			"description": "Remove up to 20 Block from one enemy.",
			"effects": [{"kind": "strip_block", "amount": 20}]
		},
		"fogInk": {
			"name": "Fog Ink", "introduced_in": RESERVE_DRAUGHTS_VERSION, "price": 35,
			"description": "Gain 4 Block. Draw 2 cards.",
			"effects": [{"kind": "block", "amount": 4}, {"kind": "draw", "amount": 2}]
		}
	}
