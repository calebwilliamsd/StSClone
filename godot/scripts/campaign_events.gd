extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const FERRYMAN := "ferryman_toll"
const ASH_COLLECTOR := "ash_collector"
const BELLROPE := "last_bellrope"
const SILT_KNOT := "siltKnot"

# Definitions stay in rotation order. Filter by version before the room roll.
const TIDEWORKS := [
	{"id": FERRYMAN, "since": 0},
	{
		"id": "silt_sieve", "since": Campaign.TIDEWORKS_EVENTS_VERSION, "title": "The Silt Sieve",
		"description": "A dredger sorts relic wire from the silt. She can sift an unwanted card out of your deck, or pay you to take a knot that clings to whatever it touches.",
		"choices": [
			{"id": "sift", "label": "Cull a card", "selection": "remove", "cost": {"gold": 30}},
			{"id": "salvage", "label": "Take the dredger’s pay", "reward": {"gold": 25, "card": SILT_KNOT}}
		]
	},
	{
		"id": "floodglass_bench", "since": Campaign.TIDEWORKS_EVENTS_VERSION, "title": "The Floodglass Bench",
		"description": "A bench straddles a vent where hot glass meets the tide. A glassworker offers to temper a card while you hold the tongs, or to tend your burns over a basin of cool water.",
		"choices": [
			{"id": "reforge", "label": "Temper a card", "selection": "upgrade", "cost": {"hp": 6}},
			{"id": "quench", "label": "Cool your wounds", "cost": {"gold": 18}, "reward": {"heal": 12}}
		]
	},
	{
		"id": "lamplighter_cache", "since": Campaign.TIDEWORKS_EVENTS_VERSION, "title": "The Lamplighter’s Cache",
		"description": "The old lamplighter kept a sealed case beside a shelf of bottles. The case takes a lasting toll to open. The bottle on the shelf has a price scratched into its glass.",
		"choices": [
			{"id": "unseal", "label": "Open the case", "cost": {"max_hp": 8}, "reward": {"relic": null}},
			{"id": "buy_potion", "label": "Buy the bottle", "cost": {"gold": 24}, "reward": {"potion": null}}
		]
	},
	{
		"id": "salvage_barge", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Salvage Barge",
		"description": "A barge rides low in the water with a crate lashed below the waterline. The crew will let you dive for it, or pay you to help sort the morning's nets.",
		"choices": [
			{"id": "dive", "label": "Dive for the crate", "cost": {"hp": 11}, "reward": {"relic": null}},
			{"id": "nets", "label": "Sort the nets", "cost": {"hp": 4}, "reward": {"gold": 32}}
		]
	},
	{
		"id": "brine_font", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Brine Font",
		"description": "Salt water fills a basin carved into the harbor wall. Dockhands pour their remedies into it for luck. A boy sells clean cups for a coin or two.",
		"choices": [
			{"id": "offer", "label": "Pour in a potion", "selection": "potion", "reward": {"heal": 6, "max_hp": 6}},
			{"id": "cup", "label": "Buy a cup", "cost": {"gold": 18}, "reward": {"heal": 12}}
		]
	},
	{
		"id": "pilots_chart", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Pilot’s Chart",
		"description": "A harbor pilot redraws her charts with every tide. She will buy a page of your notes and hand you one of hers with the change. A finished chart, already marked up, hangs for sale.",
		"choices": [
			{"id": "trade", "label": "Trade notes with her", "selection": "transform", "reward": {"gold": 18}},
			{"id": "chart", "label": "Buy the finished chart", "cost": {"gold": 38},
				"card_pool": ["neutralWaypostLantern", "neutralAnchorPin", "neutralCrossingToll", "neutralShelterRoll"],
				"reward": {"card": null, "upgraded": true}}
		]
	},
	{
		"id": "wreckers_lantern", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Wrecker’s Lantern",
		"description": "A lantern swings over the rocks where ships once ran aground. Its keeper is long gone, but whatever drew the ships in still burns inside it. The drowned are said to accept offerings left on the rocks.",
		"choices": [
			{"id": "take", "label": "Take the lantern", "cost": {"max_hp": 8}, "reward": {"relic": null}},
			{"id": "offering", "label": "Leave an offering", "selection": "remove", "cost": {"hp": 5}}
		]
	},
	{
		"id": "gull_market", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Gull Market",
		"description": "Traders on the jetty buy anything that has seen use and sell anything that floats. The gulls take whatever is left.",
		"choices": [
			{"id": "barter", "label": "Sell a finished card", "selection": "sell", "reward": {"gold": 35}},
			{"id": "bottle", "label": "Buy a corked bottle", "cost": {"gold": 22}, "reward": {"potion": null}}
		]
	},
	{
		"id": "drowned_buoy", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Drowned Buoy",
		"description": "A storm tore a bell-buoy from its chain and left it in the shallows, still ringing. Something is wedged in its cage, wrapped in black weed that will not wash off.",
		"choices": [
			{"id": "pry", "label": "Pry the thing loose", "reward": {"relic": null, "card": SILT_KNOT}},
			{"id": "ring", "label": "Ring it for the boats", "reward": {"heal": 10}}
		]
	},
	{
		"id": "net_mender", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Net Mender",
		"description": "An old woman mends nets on the quay. She will trade her knotwork for a remedy, or teach you one good knot for a fee.",
		"choices": [
			{"id": "knotwork", "label": "Trade her a potion", "selection": "potion", "reward": {"upgrade_random": 2}},
			{"id": "lesson", "label": "Pay for a lesson", "selection": "upgrade", "cost": {"gold": 28}}
		]
	},
	{
		"id": "customs_house", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Customs House",
		"description": "A clerk stamps every crate that leaves the harbor, and keeps the ones he likes. For a fee he will release a seized parcel. Porters in the yard pay for an extra back.",
		"choices": [
			{"id": "release", "label": "Pay the seizure fee", "cost": {"gold": 48}, "reward": {"relic": null}},
			{"id": "carry", "label": "Carry crates for a day", "cost": {"max_hp": 2}, "reward": {"gold": 55}}
		]
	},
	{
		"id": "lighthouse_larder", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Lighthouse Larder",
		"description": "The keeper has more food than visitors. She feeds anyone who climbs the stair, and lends her old watch-gear to anyone who will sit out the night.",
		"choices": [
			{"id": "supper", "label": "Share her supper", "reward": {"heal": 14}},
			{"id": "night_watch", "label": "Keep the night watch", "cost": {"hp": 8},
				"card_pool": ["neutralNightwatchStandard", "neutralLastLight", "neutralCampBeacon", "neutralSignalFire"],
				"reward": {"card": null, "upgraded": true}}
		]
	},
	{
		"id": "ballast_hold", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Ballast Hold",
		"description": "A listing barge is being lightened before the tide turns. The mate will take anything heavy off your hands, and sells the stores below for coin.",
		"choices": [
			{"id": "dump", "label": "Throw a card overboard", "selection": "remove", "reward": {"potion": null}},
			{"id": "stores", "label": "Buy from the stores", "cost": {"gold": 24}, "reward": {"upgrade_random": 2}}
		]
	},
	{
		"id": "tidecallers_debt", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Tidecaller’s Debt",
		"description": "A woman in a wet coat says the sea is owed a knot for every favor. She will pay well for yours, or sharpen one thing you carry.",
		"choices": [
			{"id": "accept", "label": "Take her money", "reward": {"gold": 80, "card": SILT_KNOT}},
			{"id": "bargain", "label": "Have her sharpen a card", "selection": "upgrade", "reward": {"card": SILT_KNOT}}
		]
	},
	{
		"id": "pearl_diver", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Pearl Diver",
		"description": "A diver trades what she finds on the harbor floor. She wants remedies for the cold, or coin for the oil she rubs into her own skin.",
		"choices": [
			{"id": "swap", "label": "Trade her a potion", "selection": "potion", "reward": {"relic": null}},
			{"id": "oil", "label": "Buy a flask of her oil", "cost": {"gold": 35}, "reward": {"max_hp": 5}}
		]
	},
	{
		"id": "harbor_chapel", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Harbor Chapel",
		"description": "Sailors leave their best work on this altar before a long voyage. The priest gives each of them a blessing, and the blessing costs a little blood.",
		"choices": [
			{"id": "pray", "label": "Ask for a blessing", "cost": {"max_hp": 2}, "reward": {"upgrade_random": 2}},
			{"id": "offer", "label": "Leave your best work", "selection": "sell", "reward": {"heal": 20, "max_hp": 3}}
		]
	},
	{
		"id": "sunken_strongroom", "since": Characters.LONG_CLIMB_VERSION, "title": "The Sunken Strongroom",
		"description": "A strongroom lies open to the tide, its lamps still burning under water. The shelves nearest the door are safe enough. Whatever burns at the back has burned everyone who reached for it.",
		"choices": [
			{"id": "deep", "label": "Reach for the back shelf", "reward": {"curse": "coldEmber", "relic": null}},
			{"id": "everything", "label": "Fill your arms", "cost": {"hp": 9}, "reward": {"gold": 130, "curse": "thumbSplinter"}},
			{"id": "near", "label": "Take what is near", "reward": {"gold": 28}}
		]
	}
]

const KILNWARD := [
	{"id": ASH_COLLECTOR, "since": 0},
	{
		"id": "copper_auction", "since": Campaign.KILNWARD_EVENTS_VERSION, "title": "The Copper Auction",
		"description": "A broker displays a relic between stacks of worn casting plates. Sell her a card you've already worked on to earn some coin and a cup of restorative broth.",
		"choices": [
			{"id": "buy", "label": "Buy the relic", "cost": {"gold": 54}, "reward": {"relic": null}},
			{"id": "sell", "label": "Sell a finished card", "selection": "sell", "reward": {"gold": 30, "heal": 10}}
		]
	},
	{
		"id": "cooling_trough", "since": Campaign.KILNWARD_EVENTS_VERSION, "title": "The Cooling Trough",
		"description": "The forge's cooling trough is still warm. There is clean water for sale, or you can add one of your potions for a stronger bath. Those who endure the hot brace leave hardier.",
		"choices": [
			{"id": "cool", "label": "Prepare a healing bath", "selection": "potion", "reward": {"heal": 16}},
			{"id": "bank", "label": "Endure the hot brace", "cost": {"hp": 8}, "reward": {"max_hp": 5}},
			{"id": "soak", "label": "Buy a cool soak", "cost": {"gold": 22}, "reward": {"heal": 12}}
		]
	},
	{
		"id": "imprint_press", "since": Campaign.KILNWARD_EVENTS_VERSION, "title": "The Imprint Press",
		"description": "A hand press can copy one of your cards if you hold the hot plate steady. The presskeeper also has a finished impression ready for sale.",
		"choices": [
			{"id": "copy", "label": "Copy a card", "selection": "copy", "cost": {"hp": 7}},
			{"id": "stamp", "label": "Buy the finished imprint", "cost": {"gold": 34},
				"card_pool": ["neutralCloudbrace", "neutralSplinterArc", "neutralFuseCoil", "neutralHookline"],
				"reward": {"card": null, "upgraded": true}}
		]
	},
	{
		"id": "slag_heap", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Slag Heap",
		"description": "Cooling slag covers a whole yard. Diggers pick through it for anything the furnace spat out whole. One of them offers to sell a find.",
		"choices": [
			{"id": "dig", "label": "Dig with your hands", "cost": {"hp": 7}, "reward": {"gold": 18, "potion": null}},
			{"id": "hire", "label": "Pay a digger", "cost": {"gold": 26}, "reward": {"potion": null}}
		]
	},
	{
		"id": "apprentice_bench", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Apprentice’s Bench",
		"description": "A glassblower's apprentice needs practice and has no glass of her own. She will rework one of your cards for nothing if you hold the hot pipe. Her master's work sits on the shelf behind her.",
		"choices": [
			{"id": "practice", "label": "Hold the pipe for her", "selection": "transform", "cost": {"hp": 7}, "reward": {"upgraded": true}},
			{"id": "shelf", "label": "Buy from the shelf", "cost": {"gold": 36},
				"card_pool": ["neutralCoalMark", "neutralTravelingForge", "neutralRivetBurst", "neutralBulwarkLash"],
				"reward": {"card": null, "upgraded": true}}
		]
	},
	{
		"id": "bellows_shrine", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Bellows Shrine",
		"description": "Workers stop at an old pair of bellows to give a few pumps for luck. The air that comes out stings, and somehow leaves you steadier. A bowl beside them takes what you no longer need.",
		"choices": [
			{"id": "pump", "label": "Work the bellows", "cost": {"hp": 7}, "reward": {"max_hp": 4}},
			{"id": "bowl", "label": "Leave a card in the bowl", "selection": "remove", "reward": {"heal": 7}}
		]
	},
	{
		"id": "ash_cartographer", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Ash Cartographer",
		"description": "An old surveyor maps the kilns by the color of their ash. She pays well for relics she can study, and sells what she has already finished with.",
		"choices": [
			{"id": "trade", "label": "Sell her a relic", "selection": "relic", "reward": {"gold": 75}},
			{"id": "commission", "label": "Buy her best find", "cost": {"gold": 56}, "reward": {"relic": null}}
		]
	},
	{
		"id": "quench_barrel", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Quench Barrel",
		"description": "A barrel of oily water stands by the anvils. Smiths plunge their work into it and come away with scalded arms and harder tools. The bench beside it is a good place to sit.",
		"choices": [
			{"id": "plunge", "label": "Plunge your tools in", "cost": {"hp": 9}, "reward": {"upgrade_random": 2}},
			{"id": "sit", "label": "Sit and catch your breath", "reward": {"heal": 9}}
		]
	},
	{
		"id": "cracked_kiln", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Cracked Kiln",
		"description": "A kiln has split down one side and still glows. Through the crack you can see something fired on the shelf. The potter will pay for anything that cools fast enough to seal it.",
		"choices": [
			{"id": "reach", "label": "Reach through the crack", "cost": {"hp": 4, "max_hp": 1}, "reward": {"relic": null}},
			{"id": "seal", "label": "Seal it with a potion", "selection": "potion", "reward": {"gold": 40}}
		]
	},
	{
		"id": "glass_wager", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Glassblowers’ Wager",
		"description": "Two glassblowers bet on whose bubble lasts longer. Strangers may blow one too, and the loser pays the winner in finished work.",
		"choices": [
			{"id": "blow", "label": "Blow a bubble yourself", "cost": {"hp": 5}, "reward": {"gold": 15, "upgrade_random": 1}},
			{"id": "stake", "label": "Back the older one", "cost": {"gold": 30}, "reward": {"potion": null, "upgrade_random": 1}}
		]
	},
	{
		"id": "tinder_market", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Tinder Market",
		"description": "Traders sell scraps of anything that burns. A widow buys old trinkets for her stove and pays in remedies and a seat by the fire.",
		"choices": [
			{"id": "kindling", "label": "Trade her a relic", "selection": "relic", "reward": {"potion": null, "heal": 15, "max_hp": 3}},
			{"id": "warm", "label": "Warm your hands", "reward": {"heal": 9}}
		]
	},
	{
		"id": "furnace_grate", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Furnace Grate",
		"description": "A forge-priest listens through a grate of hot iron. Name a regret and he burns it. Ask for an ember and he hands one through the bars.",
		"choices": [
			{"id": "confess", "label": "Name a regret", "selection": "remove", "cost": {"max_hp": 2}},
			{"id": "ember", "label": "Ask for an ember", "cost": {"hp": 3}, "reward": {"potion": null}}
		]
	},
	{
		"id": "bone_kiln", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Bone Kiln",
		"description": "An old kiln fires bone into porcelain. The keeper grinds down trinkets for the glaze, and will fire anything you hand her into something new.",
		"choices": [
			{"id": "grind", "label": "Give her a relic to grind", "selection": "relic", "reward": {"max_hp": 8}},
			{"id": "fire", "label": "Fire a card in the kiln", "selection": "transform", "reward": {"potion": null}}
		]
	},
	{
		"id": "smelters_strike", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Smelters’ Strike",
		"description": "The smelters have downed tools. Join the picket and they share their secrets, though the foremen will remember your face. Or pay their strike fund.",
		"choices": [
			{"id": "join", "label": "Join the picket", "reward": {"card": SILT_KNOT, "upgrade_random": 2}},
			{"id": "fund", "label": "Pay the strike fund", "cost": {"gold": 30}, "reward": {"heal": 10, "upgrade_random": 1}}
		]
	},
	{
		"id": "assay_office", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Assay Office",
		"description": "A clerk buys scrap for testing and pays in coin and medicine. For a fee in nerve, she will cast a second of anything, flaw and all.",
		"choices": [
			{"id": "assay", "label": "Have a card assayed", "selection": "remove", "reward": {"gold": 15, "potion": null}},
			{"id": "cast", "label": "Have a card recast", "selection": "copy", "reward": {"card": SILT_KNOT}}
		]
	},
	{
		"id": "cinder_road", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Cinder Road",
		"description": "Porters carry goods across a road of hot ash. One will trade his traveling kit for a remedy. Another needs help with a load and pays in tonic.",
		"choices": [
			{"id": "barter", "label": "Trade a potion for his kit", "selection": "potion", "card_pool": ["neutralPackframe", "neutralTrailRations", "neutralWaystone", "neutralRidgeLine"], "reward": {"card": null, "upgraded": true}},
			{"id": "carry", "label": "Help with the load", "selection": "upgrade", "cost": {"hp": 5}, "reward": {"potion": null}}
		]
	},
	{
		"id": "spendthrift_furnace", "since": Characters.LONG_CLIMB_VERSION, "title": "The Spendthrift Furnace",
		"description": "A furnace roars with its doors chained open. Its keeper swears that holding anything back is what kills people. She will teach you to spend it all, if you leave something of yourself behind.",
		"choices": [
			{"id": "learn", "label": "Learn to hold nothing back", "cost": {"hp": 5},
				"card_pool": ["neutralEmptyThePurse", "neutralOpenSluices", "neutralEveryPlank"], "reward": {"card": null, "upgraded": true}},
			{"id": "stoke", "label": "Feed it your certainty", "reward": {"upgrade_random": 4, "curse": "creepingDoubt"}},
			{"id": "warm", "label": "Warm yourself and go", "reward": {"heal": 10}}
		]
	}
]

const BELFRY := [
	{"id": BELLROPE, "since": 0},
	{
		"id": "broken_choir", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Broken Choir",
		"description": "Nine stone singers sit in the dark with their mouths open. Give one of them a card and it will hum the thing back to you changed. Hum along and your aches ease. Their leader works only for coin.",
		"choices": [
			{"id": "rehearse", "label": "Let them hum it back", "selection": "transform", "reward": {"heal": 9}},
			{"id": "solo", "label": "Pay the lead singer", "selection": "transform", "cost": {"gold": 30}, "reward": {"upgraded": true}}
		]
	},
	{
		"id": "cracked_mould", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Cracked Mould",
		"description": "A bell mould lies split on its trestle, still warm. There is enough bronze left to pour over your tools, if you don't mind the spatter. The founder's files hang beside it, for a fee.",
		"choices": [
			{"id": "pour", "label": "Pour the last bronze", "cost": {"hp": 5}, "reward": {"upgrade_random": 2}},
			{"id": "file", "label": "Rent the files", "selection": "upgrade", "cost": {"gold": 24}}
		]
	},
	{
		"id": "widows_ledger", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Widow’s Ledger",
		"description": "A widow keeps the belfry's debts in a book as thick as a doorstep. For coin she will strike out a burden and share her fire. For years you have not used yet, she will part with a pledge nobody came back for.",
		"choices": [
			{"id": "settle", "label": "Strike out a burden", "selection": "remove", "cost": {"gold": 36}, "reward": {"heal": 11}},
			{"id": "sign", "label": "Sign for a pledge", "cost": {"max_hp": 8}, "reward": {"relic": null}}
		]
	},
	{
		"id": "unlit_window", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Unlit Window",
		"description": "Every window in the stair holds a candle except one. The keeper sells tapers. Someone has hidden a bottle behind the cold glass.",
		"choices": [
			{"id": "candle", "label": "Light the window", "cost": {"gold": 24}, "reward": {"heal": 10, "max_hp": 4}},
			{"id": "reach", "label": "Reach behind the glass", "cost": {"max_hp": 2}, "reward": {"potion": null}}
		]
	},
	{
		"id": "silver_vestments", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Moth-Eaten Vestments",
		"description": "Robes hang in a press, more hole than cloth. Their silver thread would mend your gear well, though the needles are still in them. A dry font beside them waits for something to be poured.",
		"choices": [
			{"id": "pour_out", "label": "Fill the font", "selection": "potion", "reward": {"heal": 12, "max_hp": 6}},
			{"id": "unpick", "label": "Unpick the silver", "selection": "upgrade", "cost": {"hp": 5}},
			{"id": "mend", "label": "Buy a whole robe", "cost": {"gold": 16}, "reward": {"heal": 11}}
		]
	},
	{
		"id": "sleeping_ringer", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Sleeping Ringer",
		"description": "The last ringer sleeps sitting up with the rope wound round his fist. A treasure hangs at his belt and a bottle stands at his knee. He does not sleep deeply.",
		"choices": [
			{"id": "lift", "label": "Take what hangs at his belt", "cost": {"hp": 12}, "reward": {"relic": null}},
			{"id": "pocket", "label": "Take the bottle", "cost": {"hp": 4}, "reward": {"potion": null}},
			{"id": "keep_watch", "label": "Sit with him a while", "reward": {"heal": 10}}
		]
	},
	{
		"id": "quiet_reliquary", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Quiet Reliquary",
		"description": "A glass case holds one relic on a bed of wool. The catch opens for something of equal weight, or for the sacristan, who prefers coin. Lamps burn on either side.",
		"choices": [
			{"id": "exchange", "label": "Leave a relic in its place", "selection": "relic", "reward": {"heal": 10, "relic": null}},
			{"id": "sacristan", "label": "Pay the sacristan", "cost": {"gold": 60}, "reward": {"relic": null}},
			{"id": "kneel", "label": "Light a lamp and kneel", "cost": {"gold": 14}, "reward": {"heal": 11}}
		]
	},
	{
		"id": "echoing_stair", "since": Campaign.BELFRY_EVENTS_VERSION, "title": "The Echoing Stair",
		"description": "Words spoken on this stair come back a moment later, and not always in your own voice. Say something useful.",
		"choices": [
			{"id": "answer", "label": "Repeat yourself", "selection": "copy", "cost": {"gold": 24}},
			{"id": "listen", "label": "Listen to the other voice", "cost": {"hp": 4},
				"card_pool": ["neutralStormmark", "neutralSparksplitter", "neutralRepriseStrike", "neutralNightwatchStandard", "neutralLastLight"],
				"reward": {"card": null, "upgraded": true}}
		]
	},
	{
		"id": "rope_loft", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Rope Loft",
		"description": "Bell ropes hang in coils from the rafters, some frayed through. The ringers kept their stores on the floor above, and the ropes are the quick way up.",
		"choices": [
			{"id": "climb", "label": "Climb the ropes", "cost": {"hp": 3}, "reward": {"potion": null, "upgrade_random": 1}},
			{"id": "splice", "label": "Splice a frayed rope", "selection": "upgrade", "cost": {"max_hp": 2}}
		]
	},
	{
		"id": "muffled_bell", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Muffled Bell",
		"description": "Someone wrapped the great bell in felt so it could never ring again. A reliquary hangs from the clapper inside. The felt itself is thick and warm, though knotted through with river weed.",
		"choices": [
			{"id": "unwrap", "label": "Unwrap the bell", "cost": {"hp": 3, "max_hp": 3}, "reward": {"relic": null}},
			{"id": "felt", "label": "Wear the felt", "reward": {"max_hp": 10, "card": SILT_KNOT}}
		]
	},
	{
		"id": "alms_box", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Alms Box",
		"description": "A verger keeps an alms box by the door. Pilgrims pay to leave a burden behind. Those who sign his book in their own blood may take a second of something they carry.",
		"choices": [
			{"id": "give", "label": "Leave coins in the box", "selection": "remove", "cost": {"gold": 40}},
			{"id": "take", "label": "Sign the book", "selection": "copy", "cost": {"max_hp": 3}}
		]
	},
	{
		"id": "founders_workshop", "since": Campaign.MORE_EVENTS_VERSION, "title": "The Founder’s Workshop",
		"description": "Bell moulds line the walls of an abandoned workshop. The founder's notes explain how to melt down an old charm and pour its strength into new work.",
		"choices": [
			{"id": "melt", "label": "Melt down a relic", "selection": "relic", "reward": {"upgrade_random": 3}},
			{"id": "read", "label": "Read the founder’s notes", "reward": {"heal": 9}}
		]
	},
	{
		"id": "hollow_organ", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Hollow Organ",
		"description": "The belfry organ has lost half its pipes. Lay a fine piece of work in its throat and it breathes again. Play it yourself and it changes what you know.",
		"choices": [
			{"id": "silence", "label": "Lay down your best work", "selection": "sell", "reward": {"max_hp": 6}},
			{"id": "play", "label": "Play the organ", "selection": "transform", "cost": {"hp": 2}, "reward": {"max_hp": 3}}
		]
	},
	{
		"id": "tower_crows", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Tower Crows",
		"description": "Crows nest in the broken louvers and hoard bright things. They trade fairly for anything that glitters, and do not like being chased off.",
		"choices": [
			{"id": "feed", "label": "Trade them a relic", "selection": "relic", "card_pool": ["neutralBriarScreen", "neutralFallowWard", "neutralInkknife", "neutralForkedGust"], "reward": {"card": null, "upgraded": true}},
			{"id": "shoo", "label": "Chase them off the nest", "cost": {"hp": 2}, "reward": {"potion": null, "max_hp": 2}}
		]
	},
	{
		"id": "empty_pews", "since": Campaign.LAST_EVENTS_VERSION, "title": "The Empty Pews",
		"description": "No one has prayed here in years. The pews are long enough to sleep on, and the old hymn boards still list verses no one needs to sing again.",
		"choices": [
			{"id": "rest", "label": "Sleep on a pew", "cost": {"max_hp": 3}, "reward": {"heal": 25}},
			{"id": "carve", "label": "Scratch out a verse", "selection": "remove", "reward": {"max_hp": 3}}
		]
	},
	{
		"id": "hour_broker", "since": Characters.LONG_CLIMB_VERSION, "title": "The Hour Broker",
		"description": "A broker keeps stolen hours in stoppered jars. He sells them dear, and he also buys debts. His own are the kind that follow a person up the stairs.",
		"choices": [
			{"id": "hour", "label": "Buy an hour", "cost": {"max_hp": 5}, "reward": {"card": "neutralLongDusk"}},
			{"id": "debts", "label": "Carry his debt", "reward": {"curse": "owedToll", "relic": null}},
			{"id": "sit", "label": "Wait with him", "reward": {"heal": 12}}
		]
	}
]
