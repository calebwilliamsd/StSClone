extends SceneTree

# Version 111 events: five more each in the Tideworks and the Kilnward.
const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Events = preload("res://scripts/campaign_events.gd")
const Characters = preload("res://scripts/characters.gd")
const Policy = preload("res://tests/campaign_policy.gd")
const EXPECTED_CHECKS := 41
const TIDE_IDS := ["salvage_barge", "brine_font", "pilots_chart", "wreckers_lantern", "gull_market"]
const KILN_IDS := ["slag_heap", "apprentice_bench", "bellows_shrine", "ash_cartographer", "quench_barrel"]

var checks := 0
var failures := 0

func _initialize() -> void:
	_verify_tideworks()
	_verify_kilnward()
	_verify_versions()
	_verify_policy()
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every regional event check ran", checks == EXPECTED_CHECKS - 1)
	print("Regional event checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

# Stage a legal entry into a room of that act that rolls the wanted event.
func _event(act: int, id: String, resources: Dictionary = {}, character := Characters.BELLKEEPER) -> RefCounted:
	for seed in range(160):
		var run := Run.new(seed, [], 3, 0, Run.VERSION, character)
		if act > 0:
			run.state.act = act
			run._open_act()
		run.state.merge(resources.duplicate(true), true)
		for floor in run.state.map:
			for node in floor:
				if node.kind != "event" or run._rooms[node.id].floor == 0:
					continue
				var room: Dictionary = run._rooms[node.id]
				if run._roll_event(room).id != id:
					continue
				var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
				run.state.phase = "route"
				run.state.current = parents[0].id
				if run.enter(node.id).ok:
					return run
	push_error("No fixture for event " + id)
	return null

func _choice(run: RefCounted, id: String) -> Dictionary:
	return run.state.offers.choices.filter(func(choice): return choice.id == id)[0]

func _refused(run: RefCounted, action: String, index := -1) -> bool:
	var before: Dictionary = run.state.duplicate(true)
	var journal: Array = run.journal.duplicate(true)
	return not run.choose_event(action, index).ok and run.state == before and run.journal == journal

func _verify_tideworks() -> void:
	var barge := _event(0, "salvage_barge", {"hp": 40})
	var relic: String = _choice(barge, "dive").reward.relic
	_check("the Salvage Barge trades 11 HP for an unowned relic", _choice(barge, "dive").detail.begins_with("Lose 11 HP.")
		and relic not in barge.state.relics and barge.choose_event("dive").ok and relic in barge.state.relics)
	var nets := _event(0, "salvage_barge", {"hp": 40, "gold": 10})
	_check("sorting the nets pays 32 gold for 4 HP", nets.choose_event("nets").ok and nets.state.hp == 36 and nets.state.gold == 42)
	var weak := _event(0, "salvage_barge", {"hp": 11})
	_check("diving needs more than 11 HP", _refused(weak, "dive") and "11 HP" in _choice(weak, "dive").reason)

	var font := _event(0, "brine_font", {"hp": 30, "maxHp": 60, "potions": [null, "emberTonic", null]})
	_check("the Brine Font offers only held potions", _choice(font, "offer").indices == [1])
	_check("a potion in the font gives 6 maximum HP and heals 6", font.choose_event("offer", 1).ok and font.state.maxHp == 66
		and font.state.hp == 36 and font.state.potions == [null, null, null])
	var dry := _event(0, "brine_font", {"potions": [null, null, null], "gold": 17, "hp": 30})
	_check("the font refuses without a potion or 18 gold", _refused(dry, "offer", 0) and _refused(dry, "cup"))
	var cup := _event(0, "brine_font", {"gold": 24, "hp": 55, "maxHp": 60})
	_check("a cup heals no more than is missing", cup.choose_event("cup").ok and cup.state.hp == 60 and cup.state.gold == 6)

	var deck := ["bellHammer", {"card": "closeShutters", "upgraded": true}, Events.SILT_KNOT]
	var chart := _event(0, "pilots_chart", {"deck": deck, "gold": 5})
	var traded: bool = chart.choose_event("trade", 2).ok
	_check("trading notes changes the chosen card and pays 18 gold", traded and chart.state.gold == 23
		and chart.state.deck[2] is String and chart.state.deck[2] != Events.SILT_KNOT and chart.state.deck[2] in chart._reward_pool())
	var shop := _event(0, "pilots_chart", {"deck": deck, "gold": 40})
	var card: String = _choice(shop, "chart").reward.card
	_check("the finished chart is an upgraded neutral card for 38 gold", card in ["neutralWaypostLantern", "neutralAnchorPin",
		"neutralCrossingToll", "neutralShelterRoll"] and shop.choose_event("chart").ok and shop.state.gold == 2
		and shop.state.deck.back() == {"card": card, "upgraded": true})
	_check("the chart's price is checked", _refused(_event(0, "pilots_chart", {"gold": 37}), "chart"))

	var lantern := _event(0, "wreckers_lantern", {"hp": 70, "maxHp": 72})
	var light: String = _choice(lantern, "take").reward.relic
	_check("the lantern costs 8 maximum HP and caps current HP", lantern.choose_event("take").ok and lantern.state.maxHp == 64
		and lantern.state.hp == 64 and light in lantern.state.relics)
	var rocks := _event(0, "wreckers_lantern", {"hp": 20, "deck": deck})
	_check("an offering removes the chosen card for 5 HP", rocks.choose_event("offering", 2).ok and rocks.state.hp == 15
		and rocks.state.deck == deck.slice(0, 2))
	_check("an offering needs a chosen card", _refused(_event(0, "wreckers_lantern", {"deck": deck}), "offering"))

	var market := _event(0, "gull_market", {"deck": deck, "gold": 0})
	_check("the Gull Market buys only upgraded cards", _choice(market, "barter").indices == [1])
	_check("selling a finished card pays 35 gold", market.choose_event("barter", 1).ok and market.state.gold == 35
		and market.state.deck == ["bellHammer", Events.SILT_KNOT])
	var full := _event(0, "gull_market", {"gold": 30, "potions": ["emberTonic", "emberTonic", "emberTonic"]})
	_check("a bottle needs a free potion slot", _refused(full, "bottle") and _choice(full, "bottle").can_free_belt)
	var bottle := _event(0, "gull_market", {"gold": 30, "potions": [null, null, null]})
	var potion: String = _choice(bottle, "bottle").reward.potion
	_check("a corked bottle costs 22 gold", bottle.choose_event("bottle").ok and bottle.state.gold == 8 and bottle.state.potions[0] == potion)

func _verify_kilnward() -> void:
	var heap := _event(1, "slag_heap", {"hp": 30, "gold": 0, "potions": [null, null, null]})
	var found: String = _choice(heap, "dig").reward.potion
	_check("digging costs 7 HP and finds 18 gold and a potion", heap.choose_event("dig").ok and heap.state.hp == 23
		and heap.state.gold == 18 and heap.state.potions[0] == found)
	var digger := _event(1, "slag_heap", {"gold": 26, "potions": [null, null, null]})
	_check("a digger sells a potion for 26 gold", digger.choose_event("hire").ok and digger.state.gold == 0 and digger.state.potions[0] != null)

	var deck := ["bellHammer", {"card": "closeShutters", "upgraded": true}, Events.SILT_KNOT]
	var bench := _event(1, "apprentice_bench", {"hp": 30, "deck": deck})
	_check("the apprentice offers every card", _choice(bench, "practice").indices == [0, 1, 2])
	var practiced: bool = bench.choose_event("practice", 0).ok
	_check("holding the pipe costs 7 HP and returns an upgraded new card", practiced and bench.state.hp == 23
		and bench.state.deck[0] is Dictionary and bench.state.deck[0].upgraded and bench.state.deck[0].card != "bellHammer")
	var shelf := _event(1, "apprentice_bench", {"gold": 36})
	var piece: String = _choice(shelf, "shelf").reward.card
	_check("the shelf sells an upgraded neutral card for 36 gold", piece in ["neutralCoalMark", "neutralTravelingForge",
		"neutralRivetBurst", "neutralBulwarkLash"] and shelf.choose_event("shelf").ok and shelf.state.gold == 0
		and shelf.state.deck.back() == {"card": piece, "upgraded": true})

	var shrine := _event(1, "bellows_shrine", {"hp": 30, "maxHp": 60})
	_check("the bellows trade 7 HP for 4 maximum HP", shrine.choose_event("pump").ok and shrine.state.hp == 23 and shrine.state.maxHp == 64)
	var bowl := _event(1, "bellows_shrine", {"hp": 60, "maxHp": 60, "deck": deck})
	_check("the bowl removes a card even at full health", bowl.choose_event("bowl", 2).ok and bowl.state.deck == deck.slice(0, 2)
		and bowl.state.hp == 60)
	var mended := _event(1, "bellows_shrine", {"hp": 50, "maxHp": 60, "deck": deck})
	_check("the bowl heals 7", mended.choose_event("bowl", 0).ok and mended.state.hp == 57)

	var maps := _event(1, "ash_cartographer", {"gold": 0, "relics": ["copperLatch", "bankedCrucible"]})
	var tradable: Array = _choice(maps, "trade").indices
	_check("the cartographer buys a relic for 75 gold", not tradable.is_empty() and maps.choose_event("trade", tradable[0]).ok
		and maps.state.gold == 75 and maps.state.relics.size() == 1)
	var bound := _event(1, "ash_cartographer", {"relics": ["copperLatch"] + _price_relics(maps)})
	_check("relics that paid out on pickup or came with a price cannot be sold", _choice(bound, "trade").indices == [0])
	var none := _event(1, "ash_cartographer", {"gold": 55, "relics": []})
	_check("with no relic and 55 gold, both offers are refused", _refused(none, "trade", 0) and _refused(none, "commission"))
	var buyer := _event(1, "ash_cartographer", {"gold": 60})
	var find: String = _choice(buyer, "commission").reward.relic
	_check("her best find is an unowned relic for 56 gold", find not in buyer.state.relics and buyer.choose_event("commission").ok
		and buyer.state.gold == 4 and find in buyer.state.relics)

	var barrel := _event(1, "quench_barrel", {"hp": 30, "deck": ["bellHammer", "closeShutters", "hookAndBrace"]})
	_check("plunging costs 9 HP and upgrades two random cards", barrel.choose_event("plunge").ok and barrel.state.hp == 21
		and barrel.state.deck.filter(func(entry): return entry is Dictionary and entry.upgraded).size() == 2)
	var tired := _event(1, "quench_barrel", {"hp": 9})
	_check("plunging needs more than 9 HP", _refused(tired, "plunge"))
	var rest := _event(1, "quench_barrel", {"hp": 40, "maxHp": 60})
	_check("sitting heals 9", rest.choose_event("sit").ok and rest.state.hp == 49)
	_check("sitting is refused at full health", _refused(_event(1, "quench_barrel", {"hp": 60, "maxHp": 60}), "sit"))

# One relic that pays out when taken and one bargain relic, to check the Cartographer refuses both.
func _price_relics(run: RefCounted) -> Array:
	var pickup := ""
	var bargain := ""
	for id in run._relics:
		if pickup.is_empty() and run._relics[id].trigger == "pickup":
			pickup = id
		if bargain.is_empty() and run._relics[id].get("bargain", false):
			bargain = id
	return [pickup, bargain]

func _verify_versions() -> void:
	var tide_ids: Array = Events.TIDEWORKS.map(func(event): return event.id)
	var kiln_ids: Array = Events.KILNWARD.map(func(event): return event.id)
	_check("each of the two regions has nine events", tide_ids.size() == 9 and kiln_ids.size() == 9
		and TIDE_IDS.all(func(id): return id in tide_ids) and KILN_IDS.all(func(id): return id in kiln_ids))
	_check("the new events start at version 111", Events.TIDEWORKS.filter(func(event): return event.since == Campaign.REGIONAL_EVENTS_VERSION).size() == 5
		and Events.KILNWARD.filter(func(event): return event.since == Campaign.REGIONAL_EVENTS_VERSION).size() == 5
		and Run.VERSION >= Campaign.REGIONAL_EVENTS_VERSION)
	var older_only := true
	var reached := {}
	for seed in range(80):
		for version in [Characters.ANNEALING_REWARDS_VERSION, Campaign.REGIONAL_EVENTS_VERSION]:
			var run := Run.new(seed, [], 3, 0, version)
			for act in range(2):
				if act > 0:
					run.state.act = act
					run._open_act()
				for floor in run.state.map:
					for node in floor:
						if node.kind != "event":
							continue
						var id: String = run._roll_event(run._rooms[node.id]).id
						if version == Characters.ANNEALING_REWARDS_VERSION:
							older_only = older_only and id not in TIDE_IDS and id not in KILN_IDS
						else:
							reached[id] = true
	_check("version 110 runs never roll a version 111 event", older_only)
	_check("every new event turns up at version 111", (TIDE_IDS + KILN_IDS).all(func(id): return reached.has(id)))
	var labels := true
	for event in Events.TIDEWORKS + Events.KILNWARD:
		if event.has("choices"):
			labels = labels and event.choices.all(func(choice): return choice.label.length() <= 28)
	_check("every choice label stays short enough for its button", labels)

# The planner sees the same terms as the player. Saves and replays are checked by the act report runs.
func _verify_policy() -> void:
	var planner := Policy.new()
	var legal := true
	for pair in [[0, TIDE_IDS], [1, KILN_IDS]]:
		for id in pair[1]:
			for resources in [{"hp": 60, "gold": 120}, {"hp": 20, "gold": 10}]:
				var run := _event(pair[0], id, resources)
				var visible := {"character": run.character_id()}
				for key in ["map", "act", "current", "hp", "maxHp", "gold", "deck", "relics", "potions"]:
					visible[key] = run.state[key]
				var pick := planner.event_choice(visible, run.state.offers)
				legal = legal and run.choose_event(pick.id, pick.index).ok
	_check("the planner makes a legal choice at every new event", legal)
	var hands := true
	for pair in [[0, "gull_market"], [1, "ash_cartographer"], [0, "pilots_chart"]]:
		var run := _event(pair[0], pair[1], {"gold": 0, "hp": 30, "deck": ["bellHammer", {"card": "closeShutters", "upgraded": true}, "closeShutters"],
			"relics": ["copperLatch"]})
		var visible := {"character": run.character_id()}
		for key in ["map", "act", "current", "hp", "maxHp", "gold", "deck", "relics", "potions"]:
			visible[key] = run.state[key]
		var pick := planner.event_choice(visible, run.state.offers)
		hands = hands and run.choose_event(pick.id, pick.index).ok
	_check("the planner names a card or relic whenever a choice needs one", hands)
