extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")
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
		"description": "Salt water fills a basin carved into the harbour wall. Dockhands pour their remedies into it for luck. A boy sells clean cups for a coin or two.",
		"choices": [
			{"id": "offer", "label": "Pour in a potion", "selection": "potion", "reward": {"heal": 6, "max_hp": 6}},
			{"id": "cup", "label": "Buy a cup", "cost": {"gold": 18}, "reward": {"heal": 12}}
		]
	},
	{
		"id": "pilots_chart", "since": Campaign.REGIONAL_EVENTS_VERSION, "title": "The Pilot’s Chart",
		"description": "A harbour pilot redraws her charts with every tide. She will buy a page of your notes and hand you one of hers with the change. A finished chart, already marked up, hangs for sale.",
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
		"description": "An old surveyor maps the kilns by the colour of their ash. She pays well for relics she can study, and sells what she has already finished with.",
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
	}
]
