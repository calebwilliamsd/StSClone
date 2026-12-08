extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")
const FERRYMAN := "ferryman_toll"
const ASH_COLLECTOR := "ash_collector"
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
	}
]
