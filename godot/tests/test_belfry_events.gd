extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Events = preload("res://scripts/campaign_events.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Policy = preload("res://tests/campaign_policy.gd")
const EXPECTED_CHECKS := 56

var checks := 0
var failures := 0

func _initialize() -> void:
	_verify_choir()
	_verify_mould()
	_verify_trades()
	_verify_window_and_vestments()
	_verify_ringer_and_reliquary()
	_verify_stair()
	_verify_rotation()
	_verify_policy()
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every Belfry event check ran", checks == EXPECTED_CHECKS - 1)
	print("Belfry event checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

# Stage a legal entry into a Belfry room that rolls the wanted event.
func _event(id: String, resources: Dictionary = {}, character := Characters.BELLKEEPER) -> RefCounted:
	for seed in range(120):
		var run := Run.new(seed, [], 3, 0, Run.VERSION, character)
		run.state.act = 2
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
				run.state.current = parents[0].id
				if run.enter(node.id).ok:
					return run
	push_error("No fixture for Belfry event " + id)
	return null

func _choice(run: RefCounted, id: String) -> Dictionary:
	return run.state.offers.choices.filter(func(choice): return choice.id == id)[0]

func _choice_cost(event: String, choice: String) -> Dictionary:
	var found: Dictionary = Events.BELFRY.filter(func(entry): return entry.id == event)[0]
	return found.choices.filter(func(entry): return entry.id == choice)[0].cost

func _refused(run: RefCounted, action: String, index := -1) -> bool:
	var before: Dictionary = run.state.duplicate(true)
	var journal: Array = run.journal.duplicate(true)
	return not run.choose_event(action, index).ok and run.state == before and run.journal == journal

func _verify_choir() -> void:
	var deck := ["bellHammer", {"card": "closeShutters", "upgraded": true}, Events.SILT_KNOT]
	for character in Characters.IDS:
		var run := _event("broken_choir", {"hp": 40, "deck": deck}, character)
		var rng: int = run.state.rng
		_check("the Choir offers every card, curses too (%s)" % character, _choice(run, "rehearse").indices == [0, 1, 2])
		var taken: bool = run.choose_event("rehearse", 2).ok
		var changed: Variant = run.state.deck[2]
		_check("a curse becomes a plain card from the %s pool" % character, taken and changed is String and changed in run._reward_pool()
			and run.state.deck.slice(0, 2) == deck.slice(0, 2) and run.state.hp == mini(49, run.state.maxHp) and run.state.rng == rng)
		_check("the note names both cards (%s)" % character, run.state.relicNotes == [{"event": true, "kind": "transform",
			"names": ["Silt Knot", run._cards[changed].name]}])
	var paid := _event("broken_choir", {"gold": 30, "deck": deck})
	_check("the lead singer returns an upgraded card", paid.choose_event("solo", 0).ok and paid.state.gold == 0
		and paid.state.deck[0].upgraded and paid.state.deck[0].card != "bellHammer" and paid.state.deck.size() == 3)
	var poor := _event("broken_choir", {"gold": 29, "hp": 64, "maxHp": 64, "deck": deck})
	_check("the Choir refuses low gold, but still changes a card at full health", _refused(poor, "solo", 0)
		and poor.choose_event("rehearse", 0).ok and poor.state.hp == 64)
	var loose := _event("broken_choir", {"hp": 40, "deck": deck})
	_check("the Choir needs an exact deck slot", _refused(loose, "rehearse") and _refused(loose, "rehearse", 3))
	_check("the paid change says its card is upgraded", "random upgraded card" in _choice(loose, "solo").detail)
	var always_new := true
	for id in loose._reward_pool():
		loose.state.deck[0] = id
		loose._transform_card(0, false)
		always_new = always_new and loose.state.deck[0] != id
	_check("a changed card is never the one you gave", always_new)
	var picked := {}
	for size in range(2, 12):
		loose.state.deck = range(size).map(func(_slot): return "bellHammer")
		loose._event_upgrades(1)
		picked[range(size).filter(func(slot): return loose.state.deck[slot] is Dictionary)[0]] = true
	_check("random upgrades are not always the first card", picked.size() > 2)
	_check("the offer does not give away the result", "random" in _choice(loose, "rehearse").detail and not loose.state.offers.has("card"))

func _verify_mould() -> void:
	var run := _event("cracked_mould", {"hp": 30, "deck": ["bellHammer", "closeShutters", "hookAndBrace", {"card": "wedgeStrike", "upgraded": true}]})
	var rng: int = run.state.rng
	var taken: bool = run.choose_event("pour").ok and run.state.rng == rng
	_check("the last bronze upgrades exactly two cards", taken and run.state.hp == 25
		and run.state.deck.filter(func(entry): return entry is Dictionary and entry.upgraded).size() == 3 and run.state.relicNotes[0].names.size() == 2)
	var last := _event("cracked_mould", {"hp": 30, "deck": ["bellHammer", Events.SILT_KNOT]})
	_check("the button says how many cards can really change", _choice(last, "pour").detail == "Lose 5 HP. Upgrade 1 random card."
		and _choice(_event("cracked_mould", {"hp": 30}), "pour").detail == "Lose 5 HP. Upgrade 2 random cards.")
	_check("with one card left to upgrade, only that one changes", last.choose_event("pour").ok
		and last.state.deck == [{"card": "bellHammer", "upgraded": true}, Events.SILT_KNOT] and last.state.relicNotes[0].names == ["Bell Hammer"])
	var done := _event("cracked_mould", {"hp": 30, "gold": 99, "deck": [{"card": "bellHammer", "upgraded": true}]})
	_check("a finished deck gets nothing from the Mould", _refused(done, "pour") and _refused(done, "file", 0))
	var files := _event("cracked_mould", {"gold": 24, "deck": ["bellHammer", "closeShutters"]})
	_check("the files upgrade the chosen card for 24 gold", files.choose_event("file", 1).ok and files.state.gold == 0
		and files.state.deck == ["bellHammer", {"card": "closeShutters", "upgraded": true}])
	var weak := _event("cracked_mould", {"hp": 5, "gold": 23})
	_check("the Mould cannot take the last HP or unpaid files", _refused(weak, "pour") and _refused(weak, "file", 0))

func _verify_trades() -> void:
	var run := _event("widows_ledger", {"gold": 50, "hp": 40, "deck": ["bellHammer", "closeShutters"]})
	_check("the Widow strikes out a card and tends 11 HP for 36 gold", run.choose_event("settle", 0).ok and run.state.gold == 14
		and run.state.hp == 51 and run.state.deck == ["closeShutters"] and run.state.removals == 0)
	var loan := _event("widows_ledger", {"gold": 0, "hp": 64, "maxHp": 64})
	var pledge: String = _choice(loan, "sign").reward.relic
	_check("a pledge costs 8 maximum HP and no gold", pledge not in loan.state.relics and loan.choose_event("sign").ok and loan.state.gold == 0
		and loan.state.maxHp == 56 and loan.state.relics[-1] == pledge)
	var rested := _event("widows_ledger", {"gold": 36, "hp": 64, "maxHp": 64, "deck": ["bellHammer", "closeShutters"]})
	_check("the Widow still strikes out a card at full health", rested.choose_event("settle", 1).ok and rested.state.deck == ["bellHammer"])
	var single := _event("widows_ledger", {"gold": 50, "deck": ["bellHammer"]})
	_check("the last card cannot be struck out", _refused(single, "settle", 0))

func _verify_window_and_vestments() -> void:
	var candle := _event("unlit_window", {"gold": 24, "hp": 40, "maxHp": 64})
	_check("the candle gives 4 maximum HP and 10 HP", candle.choose_event("candle").ok and candle.state.hp == 50
		and candle.state.maxHp == 68 and candle.state.gold == 0)
	var full := _event("unlit_window", {"gold": 24, "hp": 64, "maxHp": 64})
	_check("at full health the candle still raises maximum HP", _choice(full, "candle").available and full.choose_event("candle").ok
		and full.state.maxHp == 68 and full.state.hp == 64)
	var reach := _event("unlit_window", {"gold": 0, "hp": 40, "maxHp": 64, "potions": [null, null, null]})
	var bottle: String = _choice(reach, "reach").reward.potion
	_check("the bottle costs 2 maximum HP", reach.choose_event("reach").ok and reach.state.maxHp == 62
		and reach.state.hp == 40 and reach.state.gold == 0 and reach.state.potions == [bottle, null, null])
	var belt := _event("unlit_window", {"potions": ["wardglass", "wardglass", "wardglass"]})
	_check("a full belt blocks the bottle", _refused(belt, "reach"))
	var font := _event("silver_vestments", {"hp": 40, "maxHp": 64, "potions": [null, "wardglass", null]})
	_check("the font takes the chosen potion for 6 maximum HP and 12 HP", _refused(font, "pour_out", 0) and font.choose_event("pour_out", 1).ok
		and font.state.maxHp == 70 and font.state.hp == 52 and font.state.potions == [null, null, null])
	var silver := _event("silver_vestments", {"hp": 6, "gold": 17, "deck": ["bellHammer", "closeShutters"]})
	_check("the silver upgrades the chosen card for 5 HP", silver.choose_event("unpick", 1).ok and silver.state.gold == 17 and silver.state.hp == 1
		and silver.state.deck == ["bellHammer", {"card": "closeShutters", "upgraded": true}])
	var robe := _event("silver_vestments", {"hp": 8, "gold": 17})
	_check("a whole robe gives 11 HP for 16 gold", robe.choose_event("mend").ok and robe.state.gold == 1 and robe.state.hp == 19)

func _verify_ringer_and_reliquary() -> void:
	var run := _event("sleeping_ringer", {"hp": 13})
	var relic: String = _choice(run, "lift").reward.relic
	var owned: Array = run.state.relics.duplicate()
	_check("the Ringer's relic costs 12 HP", relic not in owned and run.choose_event("lift").ok and run.state.relics.slice(0, owned.size()) == owned
		and run.state.relics[owned.size()] == relic and _choice_cost("sleeping_ringer", "lift") == {"hp": 12})
	var weak := _event("sleeping_ringer", {"hp": 4})
	_check("the Ringer takes no one's last HP", _refused(weak, "lift") and _refused(weak, "pocket")
		and weak.choose_event("keep_watch").ok and weak.state.hp == 14)
	var full_belt := ["wardglass", "wardglass", "wardglass"]
	_check("freeing a potion slot is offered only when the bottle is then affordable",
		not _choice(_event("sleeping_ringer", {"hp": 4, "potions": full_belt}), "pocket").can_free_belt
		and _choice(_event("sleeping_ringer", {"hp": 5, "potions": full_belt}), "pocket").can_free_belt)

	var pickup: String = Content.relics().keys().filter(func(id): return Content.relics()[id].trigger == "pickup")[0]
	var bargain: String = Content.relics().keys().filter(func(id): return Content.relics()[id].get("bargain", false))[0]
	var held := [pickup, "copperLatch", bargain, "harborBell"]
	var trade := _event("quiet_reliquary", {"relics": held, "gold": 59, "hp": 30})
	var offered: String = _choice(trade, "exchange").reward.relic
	_check("only relics with lasting value can be left", _choice(trade, "exchange").indices == [1, 3]
		and _refused(trade, "exchange", 0) and _refused(trade, "exchange", 2) and _refused(trade, "sacristan"))
	_check("the exchange leaves one relic and takes the other", trade.choose_event("exchange", 1).ok
		and trade.state.relics.slice(0, 4) == [pickup, bargain, "harborBell", offered] and trade.state.hp >= 40)
	var bare := _event("quiet_reliquary", {"relics": [], "gold": 60})
	var bought: String = _choice(bare, "sacristan").reward.relic
	_check("the sacristan sells the same relic for 60 gold", _choice(bare, "exchange").reward.relic == bought
		and _refused(bare, "exchange", 0) and bare.choose_event("sacristan").ok and bare.state.relics[0] == bought)
	var empty := _event("quiet_reliquary", {"relics": Content.relics().keys(), "gold": 99})
	_check("an empty case offers neither trade", _refused(empty, "exchange", 1) and _refused(empty, "sacristan"))
	var lamp := _event("quiet_reliquary", {"gold": 14, "hp": 30})
	_check("a lamp gives 11 HP for 14 gold", lamp.choose_event("kneel").ok and lamp.state.gold == 0 and lamp.state.hp == 41)

func _verify_stair() -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var run := _event("echoing_stair", {"gold": 24, "deck": [hammer, Events.SILT_KNOT]})
	_check("the Stair copies a card for 24 gold, but not a curse", _refused(run, "answer", 1) and run.choose_event("answer", 0).ok
		and run.state.deck == [hammer, Events.SILT_KNOT, hammer] and run.state.gold == 0)
	var listen := _event("echoing_stair", {"hp": 5})
	var card: String = _choice(listen, "listen").reward.card
	_check("the other voice teaches an upgraded neutral card for 4 HP", Content.cards()[card].character == Characters.NEUTRAL
		and listen.choose_event("listen").ok and listen.state.hp == 1 and listen.state.deck[-1] == {"card": card, "upgraded": true})

func _verify_rotation() -> void:
	var reached := {}
	var distinct := true
	var exact := true
	for seed in range(60):
		var run := Run.new(seed)
		for act in range(3):
			run.state.act = act
			run._open_act()
			var found := []
			for floor in run.state.map:
				for node in floor:
					if node.kind == "event" and run._rooms[node.id].floor > 0 and found.size() < 4:
						var room: Dictionary = run._rooms[node.id]
						run.state.phase = "route"
						run.state.current = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)[0].id
						run.enter(node.id)
						found.append(run.state.seenEvents[-1])
						reached[run.state.seenEvents[-1]] = true
			for id in found:
				distinct = distinct and found.count(id) == 1
	_check("four event rooms in one region never repeat an event", distinct)
	_check("every event in all three regions turns up", reached.size() == Events.TIDEWORKS.size() + Events.KILNWARD.size() + Events.BELFRY.size())
	for seed in range(40):
		var before := Run.new(seed, [], 3, 0, Characters.FAULTLINE_REWARDS_VERSION)
		for act in range(3):
			before.state.act = act
			before._open_act()
			for floor in before.state.map:
				for node in floor:
					if node.kind == "event" and act == 2:
						exact = exact and not before._event_offers(before._rooms[node.id]).has("choices")
	_check("version 104 keeps its three-choice Belfry bargain", exact)
	var earlier := Run.new(7, [], 3, 0, Characters.FAULTLINE_REWARDS_VERSION)
	for floor in earlier.state.map:
		for node in floor:
			if node.kind == "event" and earlier._rooms[node.id].floor > 0:
				earlier.state.phase = "route"
				earlier.state.current = earlier.state.map[earlier._rooms[node.id].floor - 1].filter(func(parent): return node.id in parent.next)[0].id
				earlier.enter(node.id)
	_check("version 104 runs do not record seen events", earlier.state.phase == "event" and not earlier.state.has("seenEvents"))
	var bellrope := _event(Events.BELLROPE)
	_check("the last bellrope stays in the rotation", not bellrope.state.offers.has("choices") and bellrope.choose_event("leave").ok)

# The planner sees the same terms as the player.
func _verify_policy() -> void:
	var planner := Policy.new()
	var chosen := {}
	for id in Events.BELFRY.map(func(event): return event.id):
		if id == Events.BELLROPE:
			continue
		for resources in [{"hp": 60, "gold": 120}, {"hp": 25, "gold": 40}]:
			var run := _event(id, resources)
			var visible := {"character": run.character_id()}
			for key in ["map", "act", "current", "hp", "maxHp", "gold", "deck", "relics", "potions"]:
				visible[key] = run.state[key]
			var before: Dictionary = run.state.duplicate(true)
			var pick := planner.event_choice(visible, run.state.offers)
			chosen[id] = chosen.get(id, true) and run.state == before and run.choose_event(pick.id, pick.index).ok
	_check("the planner makes a legal choice at every Belfry event", chosen.size() == Events.BELFRY.size() - 1 and chosen.values().all(func(ok): return ok))
	var room := func(id: String, kind: String, next: Array) -> Dictionary: return {"id": id, "kind": kind, "next": next}
	var base := {"character": Characters.BELLKEEPER, "act": 2, "current": "a", "hp": 60, "maxHp": 72, "gold": 120, "relics": ["copperLatch"], "potions": [null, null, null],
		"deck": ["bringItDown", Events.SILT_KNOT, "closeShutters"], "map": [[room.call("a", "event", ["b"])], [room.call("b", "fight", ["c"]), room.call("x", "shop", ["c"])], [room.call("c", "boss", [])]]}
	var open_shop: Dictionary = base.duplicate(true)
	open_shop.map[0][0].next = ["x"]
	var earlier: Dictionary = base.merged({"act": 1}, true)
	_check("the planner stops valuing gold once no merchant or event is ahead", not planner._gold_matters(base)
		and planner._gold_matters(open_shop) and planner._gold_matters(earlier))
	var change := {"cost": {}, "reward": {"heal": 0}, "selection": "transform", "indices": [0, 1, 2]}
	_check("the planner changes the curse first", planner._event_terms(change, base).index == 1)
	var price := {"cost": {"max_hp": 8}, "reward": {}, "selection": "", "indices": []}
	_check("the planner counts lost maximum HP", planner._event_terms(price, base).score < -3.0)
