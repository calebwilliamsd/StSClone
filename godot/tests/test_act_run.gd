extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _room_index(run: RefCounted) -> Dictionary:
	var index := {}
	for floor in run.state["map"]:
		for room in floor:
			index[room["id"]] = room
	return index

func _path_to_kind(run: RefCounted, kind: String) -> Array:
	var index := _room_index(run)
	var paths := []
	for room in run.state["map"][0]:
		paths.append([room["id"]])
	while not paths.is_empty():
		var path: Array = paths.pop_front()
		var room: Dictionary = index[path[-1]]
		if room["kind"] == kind:
			return path
		for next_id in room["next"]:
			var next_path: Array = path.duplicate()
			next_path.append(next_id)
			paths.append(next_path)
	return []

# Isolate run-state transitions with a known victorious combat receipt.
# The final integration sample below uses the actual authoritative engine.
func _finish_fast(run: RefCounted) -> bool:
	match run.state["phase"]:
		"combat":
			var options: Dictionary = run.combat_options()
			var receipt := {"seed": options["seed"], "encounter": options["encounter"],
				"result": "victory",
				"player": {"hp": run.state["hp"], "maxHp": run.state["maxHp"]},
				"potions": run.state["potions"].duplicate(true)}
			if not run.finish_combat(receipt)["ok"]:
				return false
			if run.state["phase"] == "reward":
				return run.choose_reward("skip")["ok"]
			return true
		"rest":
			if run.state["offers"]["heal"] > 0:
				return run.choose_rest("heal")["ok"]
			return run.choose_rest("upgrade", run.state["offers"]["upgradable"][0])["ok"]
		"event":
			return run.choose_event("leave")["ok"]
		"shop":
			return run.shop_action("leave")["ok"]
		"treasure":
			return run.claim_treasure()["ok"]
	return false

func _reach_kind(run: RefCounted, kind: String) -> bool:
	var path := _path_to_kind(run, kind)
	if path.is_empty():
		return false
	for room_id in path:
		if not run.enter(room_id)["ok"]:
			return false
		if run.state["roomKind"] == kind:
			return true
		if not _finish_fast(run) or run.state["phase"] != "room_done":
			return false
		if not run.continue_route()["ok"]:
			return false
	return false

func _card_score(card: Dictionary, incoming: int, player_block: int, target_block: int) -> float:
	var score := 0.0
	for effect in card["effects"]:
		match effect["kind"]:
			"attack", "area":
				score += effect["amount"] * effect.get("hits", 1)
			"attack_guard":
				score += effect["amount"] + (effect["bonus"] if target_block > 0 else 0)
			"block", "block_exhaust":
				score += min(effect["amount"], maxi(0, incoming - player_block)) * 1.4
			"heal":
				score += effect["amount"] * 1.5
			"energy", "draw":
				score += effect["amount"] * 2.0
			"create":
				score += effect["amount"] * 2.0
			"status":
				score += effect["amount"] * 2.5
			"selfLoss":
				score -= effect["amount"]
	return score

func _play_visible_combat(rules: RefCounted, combat: Dictionary, first_legal := false) -> bool:
	for _step in range(320):
		if combat["result"] != null:
			return true
		var visible: Dictionary = rules.view(combat)
		var targets := []
		var incoming := 0
		for index in range(visible["enemies"].size()):
			var enemy: Dictionary = visible["enemies"][index]
			if enemy["hp"] <= 0:
				continue
			targets.append({"index": index, "hp": enemy["hp"]})
			if enemy["intent"] != null and enemy["intent"]["kind"] in ["attack", "charged_attack"]:
				incoming += enemy["intent"]["amount"] * enemy["intent"].get("hits", 1)
		targets.sort_custom(func(a, b): return a["hp"] < b["hp"])
		var target: int = targets[0]["index"]
		var selected: Dictionary = {}
		var best := -100000.0
		for card in visible["hand"]:
			if card.get("unplayable", false) or card["cost"] > visible["energy"]:
				continue
			if first_legal:
				selected = card
				break
			var score := _card_score(card, incoming, visible["player"]["block"],
				visible["enemies"][target]["block"])
			if score > best:
				best = score
				selected = card
		if selected.is_empty():
			var potion_slot := -1
			for index in range(visible["potions"].size()):
				if visible["potions"][index] != null:
					potion_slot = index
					break
			if potion_slot >= 0:
				if not rules.dispatch(combat, {"type": "potion", "slot": potion_slot})["ok"]:
					return false
				continue
			if not rules.dispatch(combat, {"type": "end"})["ok"]:
				return false
		else:
			if not rules.dispatch(combat, {
				"type": "play", "uid": selected["uid"], "target": target
			})["ok"]:
				return false
	return combat["result"] != null

func _run_visible_act(seed: int, deck: Array = [], market_first := false,
		first_legal := false) -> Dictionary:
	var run := Run.new(seed, deck)
	var rules := Rules.new()
	var combat_count := 0
	var combat_turns := 0
	var boss_entry_hp := -1
	var purchases := 0
	var encounters := {}
	var replays_ok := true
	var all_actions_ok := true
	for _floor in range(run.state["map"].size()):
		var legal: Array = run.legal_rooms()
		if legal.is_empty():
			all_actions_ok = false
			break
		var index := _room_index(run)
		var priority := {"fight": 0, "treasure": 1, "rest": 2, "event": 3,
			"shop": 4, "elite": 5, "boss": 6}
		if market_first:
			priority["shop"] = -2 if run.state["gold"] >= 45 else 4
			priority["event"] = -1
		legal.sort_custom(func(a, b): return priority[index[a]["kind"]] < priority[index[b]["kind"]])
		if not run.enter(legal[0])["ok"]:
			all_actions_ok = false
			break
		match run.state["phase"]:
			"combat":
				var options: Dictionary = run.combat_options()
				if run.state["roomKind"] == "boss":
					boss_entry_hp = options["hp"]
				encounters[options["encounter"]] = encounters.get(options["encounter"], 0) + 1
				var combat: Dictionary = rules.start(options)
				if combat.is_empty() or not _play_visible_combat(rules, combat, first_legal):
					all_actions_ok = false
					break
				combat_count += 1
				combat_turns += int(combat["turn"])
				if rules.replay(options, combat["commands"]) != combat:
					replays_ok = false
				if not run.finish_combat(combat)["ok"]:
					all_actions_ok = false
					break
				if run.state["phase"] == "reward":
					var offers: Array = run.state["offers"]["cards"]
					var best_id := "skip"
					var best_score := -1
					for id in offers:
						var card: Dictionary = Content.cards()[id]
						var score: int = 10 if card["type"] == "attack" else 5
						if score > best_score:
							best_score = score
							best_id = id
					if not run.choose_reward(best_id)["ok"]:
						all_actions_ok = false
						break
			"rest":
				var rest_ok := run.choose_rest("heal") if run.state["offers"]["heal"] > 0 else (
					run.choose_rest("upgrade", run.state["offers"]["upgradable"][0]))
				if not rest_ok["ok"]:
					all_actions_ok = false
					break
			"event":
				var event_choice := "heal" if run.state["offers"]["heal"]["available"] else (
					"gold" if run.state["hp"] > 20 else "leave")
				if not run.choose_event(event_choice)["ok"]:
					all_actions_ok = false
					break
			"shop":
				var shop_offers: Array = run.state["offers"]["cards"]
				for offer_index in range(shop_offers.size()):
					if shop_offers[offer_index] != null and run.state["gold"] >= shop_offers[offer_index]["price"]:
						if run.shop_action("buy_card", offer_index)["ok"]:
							purchases += 1
						break
				if not run.shop_action("leave")["ok"]:
					all_actions_ok = false
					break
			"treasure":
				if not run.claim_treasure()["ok"]:
					all_actions_ok = false
					break
		if run.state["result"] != null:
			break
		if run.state["phase"] != "room_done" or not run.continue_route()["ok"]:
			all_actions_ok = false
			break
	return {"run": run, "actions_ok": all_actions_ok, "replays_ok": replays_ok,
		"combats": combat_count, "turns": combat_turns, "boss_entry_hp": boss_entry_hp,
		"purchases": purchases, "encounters": encounters}

func _report_act_probe(market_first: bool, first_legal := false) -> void:
	var wins := 0
	var losses := 0
	var combats := 0
	var turns := 0
	var boss_attempts := 0
	var boss_hp := 0
	var ending_gold := 0
	var ending_cards := 0
	var purchases := 0
	var clean := true
	var encounters := {}
	for seed in range(100, 124):
		var result := _run_visible_act(seed, [], market_first, first_legal)
		var run = result["run"]
		var terminal: Variant = run.state["result"]
		clean = clean and result["actions_ok"] and result["replays_ok"] and terminal in ["victory", "defeat"]
		wins += int(terminal == "victory")
		losses += int(terminal == "defeat")
		combats += result["combats"]
		turns += result["turns"]
		purchases += result["purchases"]
		for encounter in result["encounters"]:
			encounters[encounter] = encounters.get(encounter, 0) + result["encounters"][encounter]
		if result["boss_entry_hp"] >= 0:
			boss_attempts += 1
			boss_hp += result["boss_entry_hp"]
		ending_gold += run.state["gold"]
		ending_cards += run.state["deck"].size()
	var route := "market route" if market_first else "fight route"
	var policy := "first legal card" if first_legal else "scored card choice"
	_check(route + " runs terminate with legal actions and exact combat replays", clean)
	print("%s / %s, seeds 100–123: %d wins, %d defeats, %d combats, %.2f turns per combat, " % [
		route, policy, wins, losses, combats, float(turns) / maxi(1, combats)]
		+ "%d boss entries at %.1f mean HP, %d card purchases, %.1f final gold and %.1f cards on average" % [
			boss_attempts, float(boss_hp) / maxi(1, boss_attempts), purchases, ending_gold / 24.0, ending_cards / 24.0])
	print("Encounter mix: ", encounters)

func _initialize() -> void:
	var run := Run.new(42)
	_check("initial route and economy", run.state["phase"] == "route"
		and run.state["hp"] == 64 and run.state["maxHp"] == 64
		and run.state["gold"] == 99 and run.state["deck"].size() == 10
		and run.state["potions"] == [null, null, null])
	_check("map has eight floors and legal starts", run.state["map"].size() == 8
		and run.legal_rooms().size() == 3)
	var room_a := Run.new(42)
	var room_b := Run.new(42)
	room_b.state["rng"] = 17
	var room_id: String = room_a.legal_rooms()[0]
	_check("room encounter and shuffle are independent of reward RNG",
		room_a.enter(room_id)["ok"] and room_b.enter(room_id)["ok"]
		and room_a.combat_options() == room_b.combat_options())
	var distinct_starts := false
	for seed in range(42, 50):
		var opening := {}
		for lane in range(3):
			var route := Run.new(seed)
			route.enter(route.legal_rooms()[lane])
			opening[route.combat_options()["encounter"]] = true
		distinct_starts = distinct_starts or opening.size() > 1
	_check("the same seed can offer different combat compositions on different lanes", distinct_starts)
	var snapshot: Dictionary = run.state.duplicate(true)
	_check("illegal initial room has no effect", not run.enter("f7-l1")["ok"]
		and run.state == snapshot)
	var first_id: String = run.legal_rooms()[0]
	_check("fight entry legal", run.enter(first_id)["ok"] and run.state["phase"] == "combat")
	var options: Dictionary = run.combat_options()
	_check("combat handoff preserves persistent data", options["hp"] == 64
		and options["maxHp"] == 64 and options["deck"] == run.state["deck"]
		and options["potions"] == run.state["potions"])
	var wrong: Dictionary = {"seed": options["seed"] + 1, "encounter": options["encounter"],
		"result": "victory", "player": {"hp": 60, "maxHp": 64},
		"potions": run.state["potions"].duplicate(true)}
	snapshot = run.state.duplicate(true)
	_check("wrong combat receipt has no effect", not run.finish_combat(wrong)["ok"]
		and run.state == snapshot)
	wrong["seed"] = options["seed"]
	_check("combat victory accepted", run.finish_combat(wrong)["ok"]
		and run.state["phase"] == "reward" and run.state["hp"] == 60
		and run.state["gold"] > 99 and run.state["offers"]["cards"].size() == 3)
	var reward_offer: String = run.state["offers"]["cards"][0]
	snapshot = run.state.duplicate(true)
	_check("invalid reward has no effect", not run.choose_reward("fake")["ok"]
		and run.state == snapshot)
	_check("reward choice adds persistent card", run.choose_reward(reward_offer)["ok"]
		and run.state["phase"] == "room_done" and run.state["deck"].has(reward_offer))
	_check("route continuation restores legal choices", run.continue_route()["ok"]
		and not run.legal_rooms().is_empty())

	var rest := Run.new(42)
	rest.state["hp"] = 30
	_check("rest reachable", _reach_kind(rest, "rest"))
	# The offered heal was fixed when the room opened; it cannot exceed max HP.
	var rest_heal: int = rest.state["offers"]["heal"]
	_check("rest heal option resolves", rest.choose_rest("heal")["ok"]
		and rest.state["hp"] == 30 + rest_heal and rest.state["phase"] == "room_done")
	var upgrade := Run.new(42)
	_check("upgrade rest reachable", _reach_kind(upgrade, "rest"))
	var upgrade_index: int = upgrade.state["offers"]["upgradable"][0]
	_check("rest upgrade persists", upgrade.choose_rest("upgrade", upgrade_index)["ok"]
		and upgrade.state["deck"][upgrade_index] is Dictionary
		and upgrade.state["deck"][upgrade_index]["upgraded"])

	var event_run := Run.new(42)
	_check("event reachable", _reach_kind(event_run, "event"))
	var event_hp: int = event_run.state["hp"]
	var event_gold: int = event_run.state["gold"]
	_check("event gold tradeoff applies", event_run.choose_event("gold")["ok"]
		and event_run.state["hp"] == event_hp - 6
		and event_run.state["gold"] == event_gold + 40)
	var treasure := Run.new(42)
	_check("treasure reachable", _reach_kind(treasure, "treasure"))
	var offered_relic: Variant = treasure.state["offers"]["relic"]
	_check("treasure claim persists relic", treasure.claim_treasure()["ok"]
		and treasure.state["relics"].has(offered_relic))

	var shop := Run.new(42)
	_check("shop reachable", _reach_kind(shop, "shop"))
	var card_offer: Dictionary = shop.state["offers"]["cards"][0]
	var before_gold: int = shop.state["gold"]
	var before_deck: int = shop.state["deck"].size()
	_check("shop card purchase", shop.shop_action("buy_card", 0)["ok"]
		and shop.state["gold"] == before_gold - card_offer["price"]
		and shop.state["deck"].size() == before_deck + 1
		and shop.state["offers"]["cards"][0] == null)
	snapshot = shop.state.duplicate(true)
	_check("sold card cannot be bought twice", not shop.shop_action("buy_card", 0)["ok"]
		and shop.state == snapshot)
	_check("shop leave completes room", shop.shop_action("leave")["ok"]
		and shop.state["phase"] == "room_done")
	var potion_shop := Run.new(42)
	_check("potion shop reachable", _reach_kind(potion_shop, "shop"))
	_check("shop potion purchase fills first slot", potion_shop.shop_action("buy_potion", 0)["ok"]
		and potion_shop.state["potions"][0] == "sparkVial")
	var removal_shop := Run.new(42)
	_check("removal shop reachable", _reach_kind(removal_shop, "shop"))
	var remove_index: int = removal_shop.state["offers"]["removable_indices"][0]
	var remove_size: int = removal_shop.state["deck"].size()
	_check("shop removal removes one duplicate", removal_shop.shop_action("remove", remove_index)["ok"]
		and removal_shop.state["deck"].size() == remove_size - 1)

	var boss := Run.new(42)
	_check("boss reachable via run model", _reach_kind(boss, "boss"))
	var boss_options: Dictionary = boss.combat_options()
	_check("boss combat handoff", boss_options["encounter"] == "carillon")
	var boss_receipt := {"seed": boss_options["seed"], "encounter": boss_options["encounter"],
		"result": "victory", "player": {"hp": 25, "maxHp": boss.state["maxHp"]},
		"potions": boss.state["potions"].duplicate(true)}
	_check("boss victory ends act", boss.finish_combat(boss_receipt)["ok"]
		and boss.state["phase"] == "victory" and boss.state["result"] == "victory")
	var death := Run.new(42)
	death.enter(death.legal_rooms()[0])
	var death_options: Dictionary = death.combat_options()
	var death_receipt := {"seed": death_options["seed"], "encounter": death_options["encounter"],
		"result": "defeat", "player": {"hp": 0, "maxHp": death.state["maxHp"]},
		"potions": death.state["potions"].duplicate(true)}
	_check("combat defeat ends run", death.finish_combat(death_receipt)["ok"]
		and death.state["phase"] == "dead" and death.state["result"] == "defeat")

	var actual: Dictionary = _run_visible_act(42)
	var actual_run: RefCounted = actual["run"]
	_check("starter run used only legal actions", actual["actions_ok"])
	_check("starter combat replays", actual["replays_ok"])
	_check("starter run terminates", actual_run.state["result"] in ["victory", "defeat"])
	print("Starter act seed 42: ", actual_run.state["result"], " after ",
		actual_run.state["visited"].size(), " rooms / ", actual["combats"], " combats; HP ",
		actual_run.state["hp"], ", gold ", actual_run.state["gold"])

	if "--act-probe" in OS.get_cmdline_user_args():
		_report_act_probe(false)
		_report_act_probe(true)
		_report_act_probe(false, true)
	print("Act run checks: ", checks, " total, ", failures, " failed")
	quit(1 if failures else 0)
