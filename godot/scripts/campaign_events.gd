extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")
const FERRYMAN := "ferryman_toll"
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
