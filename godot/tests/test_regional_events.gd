extends SceneTree

# Version 111 events: five more each in the Tideworks and the Kilnward. Version 115: four more in each region.
const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Events = preload("res://scripts/campaign_events.gd")
const Characters = preload("res://scripts/characters.gd")
const Policy = preload("res://tests/campaign_policy.gd")
const EXPECTED_CHECKS := 111
const TIDE_IDS := ["salvage_barge", "brine_font", "pilots_chart", "wreckers_lantern", "gull_market"]
const KILN_IDS := ["slag_heap", "apprentice_bench", "bellows_shrine", "ash_cartographer", "quench_barrel"]
const LAST_IDS := [["ballast_hold", "tidecallers_debt", "pearl_diver", "harbor_chapel"],
	["bone_kiln", "smelters_strike", "assay_office", "cinder_road"],
	["hollow_organ", "tower_crows", "empty_pews"]]
const MORE_IDS := [["drowned_buoy", "net_mender", "customs_house", "lighthouse_larder"],
	["cracked_kiln", "glass_wager", "tinder_market", "furnace_grate"],
	["rope_loft", "muffled_bell", "alms_box", "founders_workshop"]]

var checks := 0
var failures := 0

func _initialize() -> void:
	_verify_tideworks()
	_verify_kilnward()
	_verify_versions()
	_verify_policy()
	_verify_more()
	_verify_last()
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
	var tide_ids: Array = Events.TIDEWORKS.filter(func(event): return event.since < Characters.LONG_CLIMB_VERSION).map(func(event): return event.id)
	var kiln_ids: Array = Events.KILNWARD.filter(func(event): return event.since < Characters.LONG_CLIMB_VERSION).map(func(event): return event.id)
	_check("each of the two regions has seventeen events at version 116", tide_ids.size() == 17 and kiln_ids.size() == 17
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

func _seen(run: RefCounted) -> Dictionary:
	var visible := {"character": run.character_id()}
	for key in ["map", "act", "current", "hp", "maxHp", "gold", "deck", "relics", "potions"]:
		visible[key] = run.state[key]
	return visible

func _upgraded_count(run: RefCounted) -> int:
	return run.state.deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()

func _verify_more() -> void:
	var buoy := _event(0, "drowned_buoy", {"hp": 40})
	var relic: String = _choice(buoy, "pry").reward.relic
	var size: int = buoy.state.deck.size()
	_check("prying at the buoy gives an unowned relic and a Silt Knot", _choice(buoy, "pry").detail.contains("Silt Knot, an Unplayable Curse")
		and buoy.choose_event("pry").ok and relic in buoy.state.relics and buoy.state.deck.size() == size + 1
		and buoy.state.deck.back() == Events.SILT_KNOT and buoy.state.hp == 40)
	var ring := _event(0, "drowned_buoy", {"hp": 40, "maxHp": 60})
	var owned: int = ring.state.relics.size()
	_check("ringing the buoy only heals 10", ring.choose_event("ring").ok and ring.state.hp == 50 and ring.state.relics.size() == owned)

	var mender := _event(0, "net_mender", {"potions": [null, "emberTonic", null]})
	var before := _upgraded_count(mender)
	_check("the net mender takes a held potion for two random upgrades", _choice(mender, "knotwork").indices == [1]
		and mender.choose_event("knotwork", 1).ok and mender.state.potions == [null, null, null] and _upgraded_count(mender) == before + 2)
	var lesson := _event(0, "net_mender", {"gold": 30, "potions": [null, null, null]})
	_check("a lesson upgrades the chosen card for 28 gold", _refused(lesson, "knotwork", 0) and lesson.choose_event("lesson", 0).ok
		and lesson.state.gold == 2 and lesson.state.deck[0] is Dictionary and lesson.state.deck[0].upgraded)
	_check("a lesson needs 28 gold", _refused(_event(0, "net_mender", {"gold": 27}), "lesson", 0))

	var customs := _event(0, "customs_house", {"gold": 50})
	var parcel: String = _choice(customs, "release").reward.relic
	_check("the customs clerk releases an unowned relic for 48 gold", parcel not in customs.state.relics and customs.choose_event("release").ok
		and parcel in customs.state.relics and customs.state.gold == 2)
	var porter := _event(0, "customs_house", {"gold": 0, "hp": 30, "maxHp": 60})
	_check("carrying crates costs 2 maximum HP and pays 55 gold", porter.choose_event("carry").ok and porter.state.maxHp == 58
		and porter.state.hp == 30 and porter.state.gold == 55)
	var full := _event(0, "customs_house", {"hp": 60, "maxHp": 60})
	_check("the hidden HP cost is shown when maximum HP falls", _choice(full, "carry").detail.contains("Current HP falls to 58"))

	var larder := _event(0, "lighthouse_larder", {"hp": 30, "maxHp": 60})
	_check("supper heals 14", larder.choose_event("supper").ok and larder.state.hp == 44)
	var watch := _event(0, "lighthouse_larder", {"hp": 30})
	var card: String = _choice(watch, "night_watch").reward.card
	_check("the night watch costs 8 HP for an upgraded watch card", card in ["neutralNightwatchStandard", "neutralLastLight", "neutralCampBeacon", "neutralSignalFire"]
		and watch.choose_event("night_watch").ok and watch.state.hp == 22 and watch.state.deck.back() == {"card": card, "upgraded": true})

	var shown := _event(1, "cracked_kiln", {"hp": 60, "maxHp": 60})
	_check("the kiln counts the HP cost before saying the maximum cuts current HP", not _choice(shown, "reach").detail.contains("Current HP falls to"))
	var kiln := _event(1, "cracked_kiln", {"hp": 50, "maxHp": 60})
	var fired: String = _choice(kiln, "reach").reward.relic
	_check("reaching into the kiln costs 4 HP and 1 maximum HP for a relic", kiln.choose_event("reach").ok and kiln.state.hp == 46
		and kiln.state.maxHp == 59 and fired in kiln.state.relics)
	var sealed := _event(1, "cracked_kiln", {"gold": 5, "potions": ["emberTonic", null, null]})
	_check("sealing the kiln spends a potion for 40 gold", sealed.choose_event("seal", 0).ok and sealed.state.gold == 45
		and sealed.state.potions == [null, null, null])
	_check("sealing needs a potion", _refused(_event(1, "cracked_kiln", {"potions": [null, null, null]}), "seal", 0))

	var wager := _event(1, "glass_wager", {"hp": 30, "gold": 0})
	before = _upgraded_count(wager)
	_check("blowing a bubble costs 5 HP for 15 gold and an upgrade", wager.choose_event("blow").ok and wager.state.hp == 25
		and wager.state.gold == 15 and _upgraded_count(wager) == before + 1)
	var backer := _event(1, "glass_wager", {"gold": 30, "potions": [null, null, null]})
	before = _upgraded_count(backer)
	_check("backing the older one costs 30 gold for a potion and an upgrade", backer.choose_event("stake").ok and backer.state.gold == 0
		and backer.state.potions[0] != null and _upgraded_count(backer) == before + 1)

	var tinder := _event(1, "tinder_market", {"hp": 30, "maxHp": 60, "relics": ["copperLatch"], "potions": [null, null, null]})
	_check("the widow takes a relic for a potion, 15 HP and 3 maximum HP", tinder.choose_event("kindling", 0).ok
		and tinder.state.relics.is_empty() and tinder.state.potions[0] != null and tinder.state.hp == 45 and tinder.state.maxHp == 63)
	var warm := _event(1, "tinder_market", {"hp": 30, "maxHp": 60})
	_check("warming your hands heals 9, but not at full health", _refused(_event(1, "tinder_market", {"hp": 60, "maxHp": 60}), "warm")
		and warm.choose_event("warm").ok and warm.state.hp == 39)

	var deck := ["bellHammer", "closeShutters", "bellHammer"]
	var grate := _event(1, "furnace_grate", {"deck": deck.duplicate(), "maxHp": 60, "hp": 60})
	_check("naming a regret removes the chosen card for 2 maximum HP", grate.choose_event("confess", 1).ok
		and grate.state.deck == ["bellHammer", "bellHammer"] and grate.state.maxHp == 58 and grate.state.hp == 58)
	var ember := _event(1, "furnace_grate", {"hp": 30, "potions": [null, null, null]})
	_check("an ember costs 3 HP and gives a potion", ember.choose_event("ember").ok and ember.state.hp == 27 and ember.state.potions[0] != null)

	var loft := _event(2, "rope_loft", {"hp": 30, "potions": [null, null, null]})
	before = _upgraded_count(loft)
	_check("climbing the ropes costs 3 HP for a potion and an upgrade", loft.choose_event("climb").ok and loft.state.hp == 27
		and loft.state.potions[0] != null and _upgraded_count(loft) == before + 1)
	var splice := _event(2, "rope_loft", {"maxHp": 60, "hp": 40})
	_check("splicing a rope upgrades the chosen card for 2 maximum HP", splice.choose_event("splice", 0).ok and splice.state.maxHp == 58
		and splice.state.deck[0] is Dictionary and splice.state.deck[0].upgraded)

	var bell := _event(2, "muffled_bell", {"hp": 50, "maxHp": 60})
	var reliquary: String = _choice(bell, "unwrap").reward.relic
	_check("unwrapping the bell costs 3 HP and 3 maximum HP for a relic", bell.choose_event("unwrap").ok and bell.state.hp == 47
		and bell.state.maxHp == 57 and reliquary in bell.state.relics)
	var felt := _event(2, "muffled_bell", {"maxHp": 60, "hp": 60})
	var cards_before: int = felt.state.deck.size()
	_check("wearing the felt gives 10 maximum HP and a Silt Knot", felt.choose_event("felt").ok and felt.state.maxHp == 70
		and felt.state.hp == 60 and felt.state.deck.size() == cards_before + 1 and felt.state.deck.back() == Events.SILT_KNOT)

	var alms := _event(2, "alms_box", {"gold": 45, "deck": deck.duplicate()})
	_check("alms of 40 gold remove the chosen card", alms.choose_event("give", 1).ok and alms.state.gold == 5
		and alms.state.deck == ["bellHammer", "bellHammer"])
	_check("alms need 40 gold", _refused(_event(2, "alms_box", {"gold": 39}), "give", 0))
	var signer := _event(2, "alms_box", {"maxHp": 60, "hp": 60, "deck": deck.duplicate()})
	_check("signing the book copies the chosen card for 3 maximum HP", signer.choose_event("take", 1).ok and signer.state.maxHp == 57
		and signer.state.deck.size() == 4 and signer.state.deck.back() == "closeShutters")

	var foundry := _event(2, "founders_workshop", {"relics": ["copperLatch"]})
	before = _upgraded_count(foundry)
	_check("melting a relic upgrades three random cards", foundry.choose_event("melt", 0).ok and foundry.state.relics.is_empty()
		and _upgraded_count(foundry) == before + 3)
	var locked := _event(2, "founders_workshop", {"relics": []})
	_check("melting needs a relic that can be handed back", _refused(locked, "melt", 0)
		and _choice(_event(2, "founders_workshop", {"relics": ["copperLatch", "sealedPurse"]}), "melt").indices == [0])

	_check("no new Mute Belfry event pays gold", Events.BELFRY.filter(func(event): return event.id in MORE_IDS[2]).all(
		func(event): return event.choices.all(func(choice): return not choice.get("reward", {}).has("gold"))))
	var pools := [Events.TIDEWORKS, Events.KILNWARD, Events.BELFRY]
	_check("each region gains four events at version 115", range(3).all(func(act): return pools[act].filter(
		func(event): return event.since == Campaign.MORE_EVENTS_VERSION).map(func(event): return event.id) == MORE_IDS[act]))
	var older_only := true
	var reached := {}
	for seed in range(80):
		for version in [Characters.LODESTAR_REWARDS_VERSION, Campaign.MORE_EVENTS_VERSION]:
			var run := Run.new(seed, [], 3, 0, version)
			for act in range(3):
				if act > 0:
					run.state.act = act
					run._open_act()
				for floor in run.state.map:
					for node in floor:
						if node.kind != "event":
							continue
						var id: String = run._roll_event(run._rooms[node.id]).id
						if version == Characters.LODESTAR_REWARDS_VERSION:
							older_only = older_only and MORE_IDS.all(func(ids): return id not in ids)
						else:
							reached[id] = true
	_check("version 114 runs never roll a version 115 event", older_only)
	_check("every version 115 event turns up", MORE_IDS.all(func(ids): return ids.all(func(id): return reached.has(id))))
	var labels := true
	for event in Events.TIDEWORKS + Events.KILNWARD + Events.BELFRY:
		if event.has("choices"):
			labels = labels and event.choices.all(func(choice): return choice.label.length() <= 28)
	_check("every choice label in all three regions fits its button", labels)

	var planner := Policy.new()
	var legal := true
	var engaged := {}
	for act in range(3):
		for id in MORE_IDS[act]:
			for resources in [{"hp": 60, "gold": 120}, {"hp": 20, "gold": 10}]:
				var run := _event(act, id, resources)
				var pick := planner.event_choice(_seen(run), run.state.offers)
				legal = legal and run.choose_event(pick.id, pick.index).ok
				if pick.id != "leave":
					engaged[id] = true
	_check("the planner makes a legal choice at every version 115 event", legal)
	_check("the planner takes an offer at most version 115 events", engaged.size() >= 9)
	var calm := _event(0, "drowned_buoy", {"hp": 60, "maxHp": 60})
	_check("the planner does not take a curse for a relic lightly", planner.event_choice(_seen(calm), calm.state.offers).id != "pry")

func _upgraded_deck(run: RefCounted) -> RefCounted:
	run.state.deck[0] = {"card": run.state.deck[0], "upgraded": true}
	return run

func _verify_last() -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer"]
	var ballast := _event(0, "ballast_hold", {"deck": deck.duplicate(), "potions": [null, null, null]})
	_check("throwing a card overboard removes it and gives a potion", ballast.choose_event("dump", 1).ok
		and ballast.state.deck == ["bellHammer", "bellHammer"] and ballast.state.potions[0] != null)
	_check("the overboard card needs a free potion slot",
		_refused(_event(0, "ballast_hold", {"potions": ["emberTonic", "emberTonic", "emberTonic"]}), "dump", 0))
	var stores := _event(0, "ballast_hold", {"gold": 30})
	var before := _upgraded_count(stores)
	_check("the stores upgrade 2 random cards for 24 gold", stores.choose_event("stores").ok and stores.state.gold == 6
		and _upgraded_count(stores) == before + 2)

	var debt := _event(0, "tidecallers_debt", {"gold": 0})
	var size: int = debt.state.deck.size()
	_check("the Tidecaller pays 80 gold for a Silt Knot", debt.choose_event("accept").ok and debt.state.gold == 80
		and debt.state.deck.size() == size + 1 and debt.state.deck.back() == Events.SILT_KNOT)
	var sharpen := _event(0, "tidecallers_debt")
	size = sharpen.state.deck.size()
	_check("she upgrades the chosen card for a Silt Knot", sharpen.choose_event("bargain", 0).ok and sharpen.state.deck[0] is Dictionary
		and sharpen.state.deck[0].upgraded and sharpen.state.deck.size() == size + 1 and sharpen.state.deck.back() == Events.SILT_KNOT)

	var diver := _event(0, "pearl_diver", {"potions": [null, "emberTonic", null]})
	var pearl: String = _choice(diver, "swap").reward.relic
	_check("the diver trades a held potion for an unowned relic", pearl not in diver.state.relics and diver.choose_event("swap", 1).ok
		# A pickup relic such as Deep Sash may add a slot, so only check that the belt is now empty.
		and diver.state.potions.all(func(potion): return potion == null) and pearl in diver.state.relics)
	var oil := _event(0, "pearl_diver", {"gold": 50, "maxHp": 60, "hp": 40})
	_check("her oil gives 5 maximum HP for 35 gold", oil.choose_event("oil").ok and oil.state.gold == 15 and oil.state.maxHp == 65
		and oil.state.hp == 40)

	var chapel := _event(0, "harbor_chapel", {"maxHp": 60, "hp": 60})
	before = _upgraded_count(chapel)
	_check("a blessing costs 2 maximum HP for 2 random upgrades", chapel.choose_event("pray").ok and chapel.state.maxHp == 58
		and _upgraded_count(chapel) == before + 2)
	var altar := _upgraded_deck(_event(0, "harbor_chapel", {"maxHp": 60, "hp": 30, "deck": deck.duplicate()}))
	altar._refresh_event_choices(altar.state.offers)
	_check("the altar takes an upgraded card for 20 HP and 3 maximum HP", _choice(altar, "offer").indices == [0]
		and altar.choose_event("offer", 0).ok and altar.state.deck == ["closeShutters", "bellHammer"] and altar.state.hp == 50
		and altar.state.maxHp == 63)

	var kiln := _event(1, "bone_kiln", {"maxHp": 60, "hp": 60, "relics": ["copperLatch"]})
	_check("the bone kiln grinds a relic into 8 maximum HP", kiln.choose_event("grind", 0).ok and kiln.state.relics.is_empty()
		and kiln.state.maxHp == 68)
	var fired := _event(1, "bone_kiln", {"deck": deck.duplicate(), "potions": [null, null, null]})
	_check("firing a card changes it and gives a potion", fired.choose_event("fire", 1).ok and fired.state.deck.size() == 3
		and fired.state.deck[1] != "closeShutters" and fired.state.potions[0] != null)

	var picket := _event(1, "smelters_strike")
	before = _upgraded_count(picket)
	size = picket.state.deck.size()
	_check("joining the picket gives 2 random upgrades and a Silt Knot", picket.choose_event("join").ok
		and _upgraded_count(picket) == before + 2 and picket.state.deck.size() == size + 1 and picket.state.deck.back() == Events.SILT_KNOT)
	var fund := _event(1, "smelters_strike", {"gold": 30, "hp": 30, "maxHp": 60})
	before = _upgraded_count(fund)
	_check("the strike fund heals 10 and upgrades 1 random card for 30 gold", fund.choose_event("fund").ok and fund.state.gold == 0
		and fund.state.hp == 40 and _upgraded_count(fund) == before + 1)

	var assay := _event(1, "assay_office", {"deck": deck.duplicate(), "gold": 0, "potions": [null, null, null]})
	_check("the assay removes the chosen card for 15 gold and a potion", assay.choose_event("assay", 1).ok
		and assay.state.deck == ["bellHammer", "bellHammer"] and assay.state.gold == 15 and assay.state.potions[0] != null)
	_check("the assay needs a free potion slot", _refused(_event(1, "assay_office", {"potions": ["emberTonic", "emberTonic", "emberTonic"]}), "assay", 0))
	var recast := _event(1, "assay_office", {"deck": deck.duplicate()})
	_check("a recast copies the chosen card and adds a Silt Knot", recast.choose_event("cast", 1).ok
		and recast.state.deck == ["bellHammer", "closeShutters", "bellHammer", "closeShutters", Events.SILT_KNOT])

	var road := _event(1, "cinder_road", {"potions": ["emberTonic", null, null]})
	var kit: String = _choice(road, "barter").reward.card
	_check("a porter trades a potion for an upgraded travelling card", kit in ["neutralPackframe", "neutralTrailRations", "neutralWaystone", "neutralRidgeLine"]
		and road.choose_event("barter", 0).ok and road.state.potions == [null, null, null] and road.state.deck.back() == {"card": kit, "upgraded": true})
	var load := _event(1, "cinder_road", {"hp": 30, "potions": [null, null, null]})
	_check("helping with the load costs 5 HP to upgrade a card and take a potion", load.choose_event("carry", 0).ok and load.state.hp == 25
		and load.state.deck[0] is Dictionary and load.state.deck[0].upgraded and load.state.potions[0] != null)

	var organ := _upgraded_deck(_event(2, "hollow_organ", {"deck": deck.duplicate(), "maxHp": 60, "hp": 60}))
	organ._refresh_event_choices(organ.state.offers)
	_check("the organ takes an upgraded card for 6 maximum HP", organ.choose_event("silence", 0).ok
		and organ.state.deck == ["closeShutters", "bellHammer"] and organ.state.maxHp == 66)
	var played := _event(2, "hollow_organ", {"deck": deck.duplicate(), "maxHp": 60, "hp": 60})
	_check("playing the organ costs 2 HP to change a card and gives 3 maximum HP", played.choose_event("play", 1).ok
		and played.state.hp == 58 and played.state.maxHp == 63 and played.state.deck.size() == 3 and played.state.deck[1] != "closeShutters")

	var crows := _event(2, "tower_crows", {"relics": ["copperLatch"]})
	var shiny: String = _choice(crows, "feed").reward.card
	_check("the crows trade a relic for an upgraded card", shiny in ["neutralBriarScreen", "neutralFallowWard", "neutralInkknife", "neutralForkedGust"]
		and crows.choose_event("feed", 0).ok and crows.state.relics.is_empty() and crows.state.deck.back() == {"card": shiny, "upgraded": true})
	var chased := _event(2, "tower_crows", {"hp": 30, "maxHp": 60, "potions": [null, null, null]})
	_check("chasing the crows costs 2 HP for a potion and 2 maximum HP", chased.choose_event("shoo").ok and chased.state.hp == 28
		and chased.state.maxHp == 62 and chased.state.potions[0] != null)

	var pew := _event(2, "empty_pews", {"hp": 20, "maxHp": 60})
	_check("sleeping on a pew costs 3 maximum HP and heals 25", pew.choose_event("rest").ok and pew.state.maxHp == 57 and pew.state.hp == 45)
	var tired := _event(2, "empty_pews", {"hp": 40, "maxHp": 60})
	_check("the pew shows the heal the lower maximum allows", _choice(tired, "rest").detail.contains("Recover 17 HP")
		and tired.choose_event("rest").ok and tired.state.hp == 57)
	_check("sleeping is refused when the lower maximum leaves nothing to heal", _refused(_event(2, "empty_pews", {"hp": 58, "maxHp": 60}), "rest"))
	var verse := _event(2, "empty_pews", {"maxHp": 60, "hp": 60, "deck": deck.duplicate()})
	_check("scratching out a verse removes the chosen card for 3 maximum HP", verse.choose_event("carve", 1).ok
		and verse.state.deck == ["bellHammer", "bellHammer"] and verse.state.maxHp == 63)

	_check("no last Mute Belfry event pays gold", Events.BELFRY.filter(func(event): return event.id in LAST_IDS[2]).all(
		func(event): return event.choices.all(func(choice): return not choice.get("reward", {}).has("gold"))))
	var pools := [Events.TIDEWORKS, Events.KILNWARD, Events.BELFRY]
	_check("the regions gain four, four and three events at version 116", range(3).all(func(act): return pools[act].filter(
		func(event): return event.since == Campaign.LAST_EVENTS_VERSION).map(func(event): return event.id) == LAST_IDS[act]))
	_check("the game has all 53 events", pools.reduce(func(sum, pool): return sum + pool.size(), 0) == 53)
	var older_only := true
	var reached := {}
	for seed in range(80):
		for version in [Campaign.MORE_EVENTS_VERSION, Campaign.LAST_EVENTS_VERSION]:
			var run := Run.new(seed, [], 3, 0, version)
			for act in range(3):
				if act > 0:
					run.state.act = act
					run._open_act()
				for floor in run.state.map:
					for node in floor:
						if node.kind != "event":
							continue
						var id: String = run._roll_event(run._rooms[node.id]).id
						if version == Campaign.MORE_EVENTS_VERSION:
							older_only = older_only and LAST_IDS.all(func(ids): return id not in ids)
						else:
							reached[id] = true
	_check("version 115 runs never roll a version 116 event", older_only)
	_check("every version 116 event turns up", LAST_IDS.all(func(ids): return ids.all(func(id): return reached.has(id))))

	var planner := Policy.new()
	var legal := true
	var engaged := {}
	for act in range(3):
		for id in LAST_IDS[act]:
			for resources in [{"hp": 60, "gold": 120}, {"hp": 20, "gold": 10},
					{"hp": 30, "gold": 50, "relics": ["copperLatch"], "potions": ["emberTonic", null, null], "deck": deck.duplicate()}]:
				var run := _event(act, id, resources)
				if resources.has("relics"):
					_upgraded_deck(run)
					run._refresh_event_choices(run.state.offers)
				var pick := planner.event_choice(_seen(run), run.state.offers)
				legal = legal and run.choose_event(pick.id, pick.index).ok
				if pick.id != "leave":
					engaged[id] = true
	_check("the planner makes a legal choice at every version 116 event, with relics, potions and upgraded cards to trade", legal)
	_check("the planner takes an offer at most version 116 events", engaged.size() >= 8)
