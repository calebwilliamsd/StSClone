extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const Campaign = preload("res://scripts/campaign.gd")
const CampaignEvents = preload("res://scripts/campaign_events.gd")
const Characters = preload("res://scripts/characters.gd")
const CampaignPolicy = preload("res://tests/campaign_policy.gd")
const TacticalPolicy = preload("res://tests/tactical_policy.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

# A run with the eight-room acts used up to version 141, which the fixtures below were written for.
# test_long_climb.gd covers the acts of version 142.
func _short_run(seed: int) -> RefCounted:
	return Run.new(seed, [], 3, 0, Characters.BOSS_RELICS_VERSION)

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
			if run.state.offers.upgradable.is_empty():
				return run.choose_rest("leave").ok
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
		if not _finish_fast(run):
			return false
		if run.state.phase != "route" and not run.continue_route()["ok"]:
			return false
	return false

func _card_score(card: Dictionary, incoming: int, player_block: int, target_block: int, target_poison: int) -> float:
	var score := 0.0
	for effect in card["effects"]:
		match effect["kind"]:
			"attack", "area":
				score += effect["amount"] * effect.get("hits", 1)
			"attack_guard":
				score += effect["amount"] + (effect["bonus"] if target_block > 0 else 0)
			"attack_poison":
				score += (effect.amount + mini(effect.bonus, target_poison)) * effect.get("hits", 1)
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

func _play_visible_combat(rules: RefCounted, combat: Dictionary, first_legal := false, tactical := false) -> bool:
	for _step in range(320):
		if combat["result"] != null:
			return true
		var visible: Dictionary = rules.view(combat)
		if tactical:
			if not rules.dispatch(combat, TacticalPolicy.choose(visible)).ok:
				return false
			continue
		var targets := []
		var incoming := 0
		for index in range(visible["enemies"].size()):
			var enemy: Dictionary = visible["enemies"][index]
			if enemy["hp"] <= 0:
				continue
			targets.append({"index": index, "hp": enemy["hp"]})
			if enemy["intent"] != null and enemy["intent"]["kind"] in ["attack", "charged_attack", "undertow", "gatefall", "slag_cast", "hot_rivet", "echo"]:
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
				visible["enemies"][target]["block"], visible.enemies[target].status.poison)
			if score > best:
				best = score
				selected = card
		if selected.is_empty():
			var potion_slot := -1
			for index in range(visible["potions"].size()):
				var potion: Variant = visible.potions[index]
				if potion == null or visible.get("potionsRemaining", 1) == 0:
					continue
				if potion.id == "wardglass" and incoming - visible.player.block < 7:
					continue
				if potion.id == "emberTonic" and visible.player.maxHp - visible.player.hp < 8:
					continue
				potion_slot = index
				break
			if potion_slot >= 0:
				var action := {"type": "potion", "slot": potion_slot}
				if visible.potions[potion_slot].get("target", false):
					action["target"] = target
				if not rules.dispatch(combat, action)["ok"]:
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

func _observe_campaign(run: RefCounted) -> Dictionary:
	var visible := {"character": run.character_id()}
	for key in ["map", "act", "current", "hp", "maxHp", "gold", "deck", "relics", "potions"]:
		visible[key] = run.state[key]
	return visible

func _inventory_totals(state: Dictionary) -> Dictionary:
	return {"hp": state.hp, "max_hp": state.maxHp, "gold": state.gold, "cards": state.deck.size(),
		"upgrades": state.deck.filter(func(entry): return entry is Dictionary and entry.upgraded).size(),
		"relics": state.relics.size(), "potions": state.potions.size() - state.potions.count(null)}

# Picks one of the relics an elite or a strongbox offers, when there are any.
func _take_visible_relic(run: RefCounted, planner: RefCounted = null) -> bool:
	var offered: Array = run.state.offers.get("relics", [])
	if offered.is_empty():
		return true
	return run.choose_relic(offered[0] if planner == null else planner.relic_pick(offered, _observe_campaign(run))).ok

func _take_visible_potion(run: RefCounted, planner: RefCounted = null) -> Dictionary:
	var offered: Variant = run.state.offers.get("potion")
	if offered == null:
		return {"ok": true, "claimed": false, "replaced": false}
	var replaced := false
	if planner != null and null not in run.state.potions:
		var visible := _observe_campaign(run)
		var discard_slot := -1
		var minimum: float = planner.potion_value(offered, visible) - 0.5
		for slot in range(visible.potions.size()):
			var value: float = planner.potion_value(visible.potions[slot], visible)
			if value < minimum:
				minimum = value
				discard_slot = slot
		if discard_slot >= 0:
			if not run.discard_potion(discard_slot).ok:
				return {"ok": false}
			replaced = true
	if null not in run.state.potions:
		return {"ok": true, "claimed": false, "replaced": false}
	var claimed: bool = run.claim_reward_potion().ok
	return {"ok": claimed, "claimed": claimed, "replaced": replaced}

func _run_visible_act(seed: int, deck: Array = [], market_first := false,
		first_legal := false, act_count := 1, difficulty := 0, buy_supplies := false,
		version := Run.VERSION, config := {}) -> Dictionary:
	var run := Run.new(seed, deck, act_count, difficulty, version, config.get("character", Characters.BELLKEEPER))
	var rules := Rules.new(Content.cards(version))
	var planner := CampaignPolicy.new() if config.get("adaptive", false) else null
	if planner != null:
		planner.cards = Content.cards(version)
		planner.synergy = config.get("synergy", false)
	var route_preference: String = config.get("route_preference", "event" if config.get("favor_events", false) else "")
	var preference_act: int = config.get("route_preference_act", -1)
	var sampled_act: int = config.get("track_fight_act", -1)
	var combat_count := 0
	var combat_turns := 0
	var boss_entry_hp := -1
	var boss_entries := []
	var boss_journal_size := 0
	var carillon_deck := []
	var carillon_interruptions := 0
	var purchases := 0
	var supplies := 0
	var potions_claimed := 0
	var relics_bought := 0
	var encounters := {}
	var losses_by_encounter := {}
	var turns_by_encounter := {}
	var drafts := []
	var market_drafts := []
	var relic_samples := {}
	for id in config.get("watch_relics", []):
		relic_samples[id] = [0, 0, 0, 0]
	var potion_samples := {}
	for id in config.get("watch_potions", []):
		potion_samples[id] = [0, 0, 0, 0, 0, 0]
	var potion_replacements := 0
	var event_visits := []
	var fight_samples := {}
	var kilnward_entry := {}
	var replays_ok := true
	var all_actions_ok := true
	if planner != null and run.state.has("gifts"):
		all_actions_ok = run.choose_gift(planner.gift(run.state.gifts, _observe_campaign(run))).ok
	for _room in range(run.state["map"].size() * act_count):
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
		var room_id: String
		if planner == null:
			legal.sort_custom(func(a, b): return priority[index[a]["kind"]] < priority[index[b]["kind"]])
			room_id = legal[0]
		else:
			var preferred_kind := route_preference if preference_act < 0 or run.state.act == preference_act else ""
			room_id = planner.route(_observe_campaign(run), legal, preferred_kind)
		if not run.enter(room_id)["ok"]:
			all_actions_ok = false
			break
		match run.state["phase"]:
			"combat":
				var options: Dictionary = run.combat_options()
				if run.state["roomKind"] == "boss":
					boss_entry_hp = options["hp"]
					boss_entries.append(boss_entry_hp)
					boss_journal_size = run.journal.size()
				encounters[options["encounter"]] = encounters.get(options["encounter"], 0) + 1
				var combat: Dictionary = rules.start(options)
				if combat.is_empty() or not _play_visible_combat(rules, combat, first_legal, config.get("tactical", false)):
					all_actions_ok = false
					break
				for id in relic_samples:
					if combat.relicUsed.has(id):
						relic_samples[id][2] += 1
						relic_samples[id][3] += int(combat.events.any(func(event): return event.kind == "relic" and event.id == id))
				if not potion_samples.is_empty():
					for id in options.potions:
						if potion_samples.has(id):
							potion_samples[id][4] += 1
					for event in combat.events:
						if event.kind == "potion" and potion_samples.has(event.id):
							potion_samples[event.id][5] += 1
				if options.encounter == "carillon_trial":
					carillon_deck = options.deck
					carillon_interruptions = combat.events.filter(func(event): return event.kind == "guard_break").size()
				combat_count += 1
				combat_turns += int(combat["turn"])
				turns_by_encounter[options.encounter] = turns_by_encounter.get(options.encounter, 0) + combat.turn
				var loss: Array = losses_by_encounter.get(options.encounter, [0, 0, 0])
				loss[0] += 1
				loss[1] += options.hp - combat.player.hp
				loss[2] += int(combat.result == "defeat")
				losses_by_encounter[options.encounter] = loss
				if rules.replay(options, combat["commands"]) != combat:
					replays_ok = false
				if not run.finish_combat(combat)["ok"]:
					all_actions_ok = false
					break
				if config.get("track_fights", false) and run.state.roomKind in ["fight", "elite"] \
						and (sampled_act < 0 or run.state.act == sampled_act):
					fight_samples[room_id] = {"options": options, "kind": run.state.roomKind,
						"turns": combat.turn, "hp_lost": options.hp - combat.player.hp,
						"defeat": combat.result == "defeat", "reward": run.state.offers.duplicate(true),
						"enemies_killed": combat.enemies.filter(func(enemy): return enemy.hp <= 0).size(),
						"potions_used": combat.events.filter(func(event): return event.kind == "potion").size()}
					if options.encounter in [Campaign.CASTING_CREW, Campaign.KNELL_ECHOES, Campaign.BRINE_LEECHES, Campaign.KILN_SAPPERS, Campaign.VESPER_THIEVES, Campaign.MIMIC_POOL, Campaign.SLAG_HOUNDS, Campaign.LANTERN_WAKE, Campaign.REEF_SHELLBACKS, Campaign.EMBER_HUSKS, Campaign.DIRGE_MOURNERS]:
						var deaths: Array = combat.events.filter(func(event):
							return event.kind == "death" and combat.enemies.any(func(enemy): return enemy.name == event.actor))
						fight_samples[room_id]["first_kill"] = deaths[0].actor if not deaths.is_empty() else ""
					if options.encounter == Campaign.VESPER_THIEVES:
						fight_samples[room_id]["pilfered"] = combat.events.filter(func(event):
							return event.kind == "pilfer").reduce(func(total, event): return total + int(event.amount), 0)
					if options.encounter == Campaign.KILN_SAPPERS:
						fight_samples[room_id]["detonations"] = combat.events.filter(func(event):
							return event.kind == "detonate").size()
					if options.encounter == Campaign.BRINE_LEECHES:
						fight_samples[room_id]["leech_heal"] = combat.events.filter(func(event):
							return event.kind == "leech_heal").reduce(func(total, event): return total + int(event.amount), 0)
					if options.encounter == Campaign.HUSH_ABBESS:
						fight_samples[room_id]["requiem_silenced"] = combat.events.filter(func(event):
							return event.kind == "requiem_silenced").size()
				if run.state["phase"] == "reward":
					if not _take_visible_relic(run, planner):
						all_actions_ok = false
						break
					if not potion_samples.is_empty():
						var offered: Variant = run.state.offers.get("potion")
						var claim := _take_visible_potion(run, planner)
						if not claim.ok:
							all_actions_ok = false
							break
						potions_claimed += int(claim.claimed)
						potion_replacements += int(claim.replaced)
						if potion_samples.has(offered):
							potion_samples[offered][0] += 1
							potion_samples[offered][1] += int(claim.claimed)
					var offers: Array = run.state["offers"]["cards"]
					var best_id := "skip"
					var best_score := -1
					if planner == null:
						for id in offers:
							var card: Dictionary = Content.cards(version)[id]
							var score: int = 10 if card["type"] == "attack" else 5
							if score > best_score:
								best_score = score
								best_id = id
					else:
						best_id = planner.reward(_observe_campaign(run), offers)
					if config.get("track_drafts", false):
						drafts.append({"offers": offers.duplicate(), "pick": best_id})
					if not run.choose_reward(best_id)["ok"]:
						all_actions_ok = false
						break
					if run.state.phase == "reward":
						if potion_samples.is_empty():
							var claim := _take_visible_potion(run)
							if not claim.ok:
								all_actions_ok = false
								break
							potions_claimed += int(claim.claimed)
						if not run.choose_reward("skip").ok:
							all_actions_ok = false
							break
			"rest":
				var rest_offer: Dictionary = run.state.offers
				var recovery: int = rest_offer.heal
				var upgrade_index: int = -1
				if not rest_offer.upgradable.is_empty():
					upgrade_index = rest_offer.upgradable[0] if planner == null else \
						planner.upgrade(_observe_campaign(run), rest_offer.upgradable)
				# A badly hurt hero takes even a small rest, such as one reduced by Debtor's Seal.
				var heal: bool = recovery > 0 and (planner == null or recovery >= 7 or upgrade_index == -1
					or run.state.hp * 10 < run.state.maxHp * 4)
				var rest_action := "heal" if heal else ("leave" if upgrade_index == -1 else "upgrade")
				if not run.choose_rest(rest_action, upgrade_index if not heal else -1).ok:
					all_actions_ok = false
					break
			"event":
				var legacy_id: String = [CampaignEvents.FERRYMAN, CampaignEvents.ASH_COLLECTOR, CampaignEvents.BELLROPE][run.state.act]
				var event_id: String = run.state.offers.get("event_id", legacy_id)
				var event_choice := {"id": "leave", "index": -1}
				if run.state.offers.has("choices"):
					if planner != null:
						event_choice = planner.event_choice(_observe_campaign(run), run.state.offers)
				else:
					event_choice.id = "heal" if run.state.offers.heal.available else ("gold" if run.state.hp > 20 else "leave")
					if planner != null and run.state.maxHp - run.state.hp < 5:
						event_choice.id = "gold" if run.state.hp >= 54 and run.state.gold < 115 else "leave"
				var inventory := _inventory_totals(run.state) if config.get("track_events", false) else {}
				if not run.choose_event(event_choice.id, event_choice.index).ok:
					all_actions_ok = false
					break
				if not inventory.is_empty():
					var after := _inventory_totals(run.state)
					var visit := {"act": run.state.act, "event_id": event_id, "choice": event_choice.id}
					for key in inventory:
						visit[key] = after[key] - inventory[key]
					event_visits.append(visit)
			"shop":
				var stock: Array = []
				var potion_stock: Array = [] if potion_samples.is_empty() else run.state.offers.potions.duplicate()
				var relic_stock: Variant = run.state.offers.get("relic")
				if config.get("track_markets", false):
					stock = run.state.offers.cards.map(func(offer): return offer.id)
				while planner != null:
					var purchase := planner.shop(_observe_campaign(run), run.state.offers)
					if purchase.is_empty():
						break
					if not run.shop_action(purchase.action, purchase.index).ok:
						all_actions_ok = false
						break
					purchases += int(purchase.action == "buy_card")
					relics_bought += int(purchase.action == "buy_relic")
					supplies += int(purchase.action in ["buy_potion", "remove"])
					if not config.get("repeat_shop_purchases", false):
						break
				if not all_actions_ok:
					break
				if buy_supplies:
					var offers: Dictionary = run.state.offers
					var relic: Variant = offers.get("relic")
					if relic != null and run.state.gold >= relic.price:
						relics_bought += int(run.shop_action("buy_relic").ok)
					if null in run.state.potions and not offers.potions.is_empty() \
							and run.state.gold >= offers.potions[0].price:
						supplies += int(run.shop_action("buy_potion", 0).ok)
					for card_index in offers.removable_indices:
						var entry: Variant = run.state.deck[card_index]
						var basic_attack: String = Characters.profile(run.character_id()).starter_basics[0]
						if entry is String and entry == basic_attack and run.state.gold >= offers.remove_cost:
							supplies += int(run.shop_action("remove", card_index).ok)
							break
				if planner == null:
					var shop_offers: Array = run.state["offers"]["cards"]
					for offer_index in range(shop_offers.size()):
						if shop_offers[offer_index] != null and run.state["gold"] >= shop_offers[offer_index]["price"]:
							if run.shop_action("buy_card", offer_index)["ok"]:
								purchases += 1
							break
				if not stock.is_empty():
					var taken := []
					for stock_index in range(stock.size()):
						if run.state.offers.cards[stock_index] == null:
							taken.append(stock[stock_index])
					market_drafts.append({"offers": stock, "picks": taken})
				if relic_stock != null and relic_samples.has(relic_stock.id):
					relic_samples[relic_stock.id][0] += 1
					relic_samples[relic_stock.id][1] += int(run.state.relics.has(relic_stock.id))
				for stock_index in range(potion_stock.size()):
					var potion_id: String = potion_stock[stock_index].id
					if potion_samples.has(potion_id):
						potion_samples[potion_id][2] += 1
						potion_samples[potion_id][3] += int(run.state.offers.potions[stock_index] == null)
				if not run.shop_action("leave")["ok"]:
					all_actions_ok = false
					break
			"treasure":
				if not _take_visible_relic(run, planner) or (run.state.phase == "treasure" and not run.claim_treasure()["ok"]):
					all_actions_ok = false
					break
		if run.state.phase == "trial_gate":
			if not config.get("stop_at_trial", false):
				all_actions_ok = run.choose_trial(false).ok
			break
		if run.state["result"] != null:
			break
		if run.state.phase == "boss_reward" and run.state.offers.has("boss"):
			var pick := 0 if planner == null else planner.boss_relic_pick(run.state.offers.boss)
			if not run.choose_boss_reward("boss%d" % pick).ok:
				all_actions_ok = false
				break
		if run.state.phase == "boss_reward" and run.state.offers.has("cards"):
			var card: String = "" if planner == null else planner.boss_card(run.state.offers.cards, _observe_campaign(run))
			if not run.choose_boss_reward("card:" + card).ok:
				all_actions_ok = false
				break
		if run.state.phase == "boss_reward":
			var choice := "heal" if run.state.offers.heal >= 8 else "cache"
			if planner != null:
				choice = planner.boss_reward(_observe_campaign(run), run.state.offers)
			if not run.choose_boss_reward(choice).ok or not run.advance_act().ok:
				all_actions_ok = false
				break
			if run.state.act == 1 and config.get("track_kilnward_entry", false):
				var state: Dictionary = run.state.duplicate(true)
				state.erase("version")
				kilnward_entry = {"state": state, "journal": run.journal.duplicate(true)}
			continue
		if run.state.phase != "route" and not run.continue_route()["ok"]:
			all_actions_ok = false
			break
	return {"run": run, "actions_ok": all_actions_ok, "replays_ok": replays_ok,
		"combats": combat_count, "turns": combat_turns, "boss_entry_hp": boss_entry_hp,
		"carillon_deck": carillon_deck, "carillon_interruptions": carillon_interruptions,
		"boss_entries": boss_entries, "boss_journal_size": boss_journal_size,
		"purchases": purchases, "supplies": supplies,
		"encounters": encounters, "losses": losses_by_encounter, "encounter_turns": turns_by_encounter,
		"potions_claimed": potions_claimed, "relics_bought": relics_bought, "drafts": drafts,
		"market_drafts": market_drafts, "relic_samples": relic_samples,
		"potion_samples": potion_samples, "potion_replacements": potion_replacements, "events": event_visits,
		"fight_samples": fight_samples, "kilnward_entry": kilnward_entry}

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
	var run := _short_run(42)
	_check("initial route and economy", run.state["phase"] == "route"
		and run.state["hp"] == 64 and run.state["maxHp"] == 64
		and run.state["gold"] == 99 and run.state["deck"].size() == 10
		and run.state["potions"] == [null, null, null])
	_check("map has eight floors and legal starts", run.state["map"].size() == 8
		and run.legal_rooms().size() == 3)
	var room_a := _short_run(42)
	var room_b := _short_run(42)
	room_b.state["rng"] = 17
	var room_id: String = room_a.legal_rooms()[0]
	_check("room encounter and shuffle are independent of reward RNG",
		room_a.enter(room_id)["ok"] and room_b.enter(room_id)["ok"]
		and room_a.combat_options() == room_b.combat_options())
	_verify_duet_route()
	_verify_tideglass_rotation()
	var distinct_starts := false
	for seed in range(42, 50):
		var opening := {}
		for lane in range(3):
			var route := _short_run(seed)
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
		and run.state.phase == "reward" and run.state.deck.has(reward_offer) and run.state.offers.cards.is_empty())
	_check("same reward cannot be claimed twice", not run.choose_reward(reward_offer).ok)
	_check("leaving rewards restores legal choices", run.choose_reward("skip").ok
		and not run.legal_rooms().is_empty())

	var rest := _short_run(42)
	rest.state["hp"] = 30
	_check("rest reachable", _reach_kind(rest, "rest"))
	# The offered heal was fixed when the room opened; it cannot exceed max HP.
	var rest_heal: int = rest.state["offers"]["heal"]
	_check("rest heal option resolves", rest.choose_rest("heal")["ok"]
		and rest.state["hp"] == 30 + rest_heal and rest.state["phase"] == "room_done")
	var upgrade := _short_run(42)
	_check("upgrade rest reachable", _reach_kind(upgrade, "rest"))
	var upgrade_index: int = upgrade.state["offers"]["upgradable"][0]
	_check("rest upgrade persists", upgrade.choose_rest("upgrade", upgrade_index)["ok"]
		and upgrade.state["deck"][upgrade_index] is Dictionary
		and upgrade.state["deck"][upgrade_index]["upgraded"])

	var event_run := Run.new(42, [], 3, 0, Campaign.TIDEGLASS_PATROL_VERSION)
	_check("event reachable", _reach_kind(event_run, "event"))
	var event_hp: int = event_run.state["hp"]
	var event_gold: int = event_run.state["gold"]
	_check("event gold tradeoff applies", event_run.choose_event("gold")["ok"]
		and event_run.state["hp"] == event_hp - 6
		and event_run.state["gold"] == event_gold + 40)
	_verify_tideworks_events()
	var treasure := _short_run(42)
	_check("treasure reachable", _reach_kind(treasure, "treasure"))
	var offered_relic: Variant = treasure.state["offers"]["relic"]
	_check("treasure claim persists relic", treasure.claim_treasure()["ok"]
		and treasure.state["relics"].has(offered_relic))

	var shop := _short_run(42)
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
	var potion_shop := _short_run(42)
	_check("potion shop reachable", _reach_kind(potion_shop, "shop"))
	var stocked_potion: String = potion_shop.state.offers.potions[0].id
	_check("shop potion purchase fills first slot", potion_shop.shop_action("buy_potion", 0)["ok"]
		and potion_shop.state.potions[0] == stocked_potion)
	var removal_shop := _short_run(42)
	_check("removal shop reachable", _reach_kind(removal_shop, "shop"))
	var remove_index: int = removal_shop.state.deck.find("hallowedWard")
	var remove_size: int = removal_shop.state["deck"].size()
	_check("shop removal accepts a unique card", removal_shop.shop_action("remove", remove_index).ok
		and removal_shop.state.deck.size() == remove_size - 1 and not removal_shop.state.deck.has("hallowedWard"))
	var after_removal: Dictionary = removal_shop.state.duplicate(true)
	_check("removal is once per visit and does not charge a second time",
		not removal_shop.shop_action("remove", 0).ok and removal_shop.state == after_removal)
	var trader := _short_run(42)
	_check("relic shop reachable", _reach_kind(trader, "shop"))
	var relic_offer: Dictionary = trader.state.offers.relic
	trader.state.gold = relic_offer.price - 1
	var too_poor: Dictionary = trader.state.duplicate(true)
	_check("unaffordable relic leaves inventory and gold alone",
		not trader.shop_action("buy_relic").ok and trader.state == too_poor)
	trader.state.gold += 1
	_check("merchant sells one new relic for its listed price", trader.shop_action("buy_relic").ok
		and trader.state.gold == 0 and trader.state.relics == [relic_offer.id]
		and not trader.shop_action("buy_relic").ok)

	var loot := Run.new(44, [], 1, 0, Content.GUILD_RELICS_VERSION)
	loot.enter(loot.legal_rooms()[0])
	var loot_options := loot.combat_options()
	var rules := Rules.new()
	var loot_combat := rules.start(loot_options)
	_check("potion reward fixture fight won", _play_visible_combat(rules, loot_combat)
		and loot.finish_combat(loot_combat).ok and loot.state.phase == "reward")
	_check("opening fight offers a potion and three distinct deck cards",
		loot.state.offers.potion == "emberTonic" and loot.state.offers.cards.size() == 3
		and loot.state.offers.cards[0] not in loot.state.offers.cards.slice(1)
		and loot.state.offers.cards[1] != loot.state.offers.cards[2])
	loot.state.potions = ["emberTonic", "sparkVial", "wardglass"]
	var full_belt: Dictionary = loot.state.duplicate(true)
	_check("a full belt cannot claim a potion or change its offer",
		not loot.claim_reward_potion().ok and loot.state == full_belt)
	loot.state.potions = [null, null, null]
	var previous_card: String = loot.state.offers.cards[0]
	_check("potion and card can independently be taken in the same room", loot.claim_reward_potion().ok
		and loot.state.potions[0] == "emberTonic" and not loot.claim_reward_potion().ok
		and loot.choose_reward(previous_card).ok and loot.state.phase == "reward")
	var post_claim := Snapshot.restore(Snapshot.take(loot))
	_check("partially claimed rewards restore exactly", post_claim.ok and post_claim.run.state == loot.state)
	_check("discard clears only the selected occupied slot", loot.discard_potion(0).ok
		and loot.state.potions == [null, null, null] and not loot.discard_potion(0).ok)
	var replayed_discard := Snapshot.restore(Snapshot.take(loot))
	_check("reward and discard choices replay", replayed_discard.ok and replayed_discard.run.state == loot.state)
	var legacy := _run_visible_act(106, [], true, false, 3, 0, false, Run.LEGACY_VERSION)
	var legacy_save := Snapshot.take(legacy.run)
	var reopened := Snapshot.restore(legacy_save)
	_check("the checkpoint seed-106 victory replays under its version 4 economy", legacy.actions_ok
		and legacy.replays_ok and legacy.run.state.result == "victory" and legacy.run.state.hp == 17
		and reopened.ok and reopened.run.state == legacy.run.state and Snapshot.take(reopened.run) == legacy_save)
	_verify_trial()

	var boss := Run.new(43, [], 1, 0, Characters.BOSS_RELICS_VERSION)
	_check("boss reachable via run model", _reach_kind(boss, "boss"))
	var boss_options: Dictionary = boss.combat_options()
	_check("current seed 43 names the Saltcoil and enters the same encounter",
		boss_options.encounter == Campaign.SALTCOIL and boss_options.encounter == boss.boss_encounter()
		and boss.boss_name() == Campaign.SALTCOIL_NAME and boss.boss_hint().contains("Tide Anchor"))
	_check("older Tideworks saves retain both sides of the original rotation",
		Run.new(42, [], 3, 0, Run.BELFRY_DUET_VERSION).boss_encounter() == "carillon_trial"
		and Run.new(43, [], 3, 0, Campaign.BELFRY_BOSS_POOL_VERSION).boss_encounter() == "carillon_trial"
		and Run.new(45, [], 3, 0, Campaign.BELFRY_BOSS_POOL_VERSION).boss_encounter() == Campaign.SLUICEHEART)
	_check("the three-way Tideworks pool preserves both original bosses on stable seeds",
		_short_run(47).boss_encounter() == "carillon_trial" and _short_run(41).boss_encounter() == Campaign.SLUICEHEART)
	_verify_kilnward_selection()
	_verify_belfry_selection()
	var boss_receipt := {"seed": boss_options["seed"], "encounter": boss_options["encounter"],
		"result": "victory", "player": {"hp": 25, "maxHp": boss.state["maxHp"]},
		"potions": boss.state["potions"].duplicate(true)}
	_check("boss victory ends act", boss.finish_combat(boss_receipt)["ok"]
		and boss.state["phase"] == "victory" and boss.state["result"] == "victory")
	var passage := _short_run(42)
	_check("campaign reaches first boss", _reach_kind(passage, "boss"))
	var passage_before: Dictionary = passage.state.duplicate(true)
	_check("passage requires boss and choice", not passage.advance_act().ok
		and passage.state == passage_before)
	_check("campaign boss clears current region", _finish_fast(passage)
		and passage.state.phase == "boss_reward")
	_check("beating an act's boss heals to full from version 139",
		passage.state.version >= Characters.ACT_HEAL_VERSION
		and passage.state.hp == passage.state.maxHp and passage.state.offers.heal == 0)
	var old_passage := Run.new(42, [], 3, 0, Characters.RELIC_REFIT_VERSION)
	_check("older runs reach their first boss", _reach_kind(old_passage, "boss") and _finish_fast(old_passage)
		and old_passage.state.phase == "boss_reward")
	_check("older runs keep the capped passage heal", old_passage.state.offers.heal
		== mini(24, old_passage.state.maxHp - old_passage.state.hp))
	var previous_deck: Array = passage.state.deck.duplicate(true)
	var previous_gold: int = passage.state.gold
	_check("the passage offers boss relics first", passage.state.offers.get("boss", []).size() == 3
		and not passage.choose_boss_reward("cache").ok and passage.choose_boss_reward("boss0").ok)
	_check("act transition preserves deck and gold", passage.choose_boss_reward("cache").ok
		and passage.advance_act().ok and passage.state.act == 1
		and passage.state.deck == previous_deck and passage.state.gold >= previous_gold
		and passage.legal_rooms().size() == 3)
	_check("second act uses a new seeded map", passage.state.map != passage_before.map)
	var oath := Run.new(42, [], 3, 3, Characters.BOSS_RELICS_VERSION)
	_check("preset difficulty lowers starting gold", oath.state.gold == 75)
	oath.enter(oath.legal_rooms()[0])
	_check("preset difficulty passes pressure to combat", oath.combat_options().enemyAttackBonus == 1 + Run.TRAIT_ENEMY_ATTACK_EXTRA[0])
	var bad_snapshot := Snapshot.take(oath)
	bad_snapshot["combat"] = [{"type": "play", "uid": -1}]
	_check("malformed or illegal combat commands cannot resume", not Snapshot.restore(bad_snapshot).ok)
	var tally := Ledger.fresh()
	var completed := {"result": "victory", "actCount": 3, "difficulty": 0, "act": 2,
		"seed": 106, "roomsCleared": 24, "hp": 10, "gold": 99}
	tally = Ledger.record(tally, "one", completed, "2026-12-03")
	_check("a campaign win unlocks the next oath and records a result",
		Ledger.valid(tally) and tally.highest_oath == 1 and tally.attempts == 1 and tally.victories == 1)
	_check("a resumed completion does not duplicate run history",
		Ledger.record(tally, "one", completed, "2026-12-03") == tally)
	var death := _short_run(42)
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
	if "--campaign-probe" in OS.get_cmdline_user_args():
		_report_campaign_probe()
	if "--campaign-matrix" in OS.get_cmdline_user_args():
		_report_campaign_matrix()
	if "--kilnward-probe" in OS.get_cmdline_user_args():
		_report_kilnward_probe()
	if "--kilnward-holdout" in OS.get_cmdline_user_args():
		_report_kilnward_probe(400)
	if "--economy-probe" in OS.get_cmdline_user_args():
		_report_economy_probe()
	if "--economy-holdout" in OS.get_cmdline_user_args():
		_report_economy_probe(400)
	if "--hard-oaths" in OS.get_cmdline_user_args():
		_report_hard_oaths(200)
	if "--hard-oaths-holdout" in OS.get_cmdline_user_args():
		_report_hard_oaths(400)
	if "--glasswright-probe" in OS.get_cmdline_user_args():
		_report_glasswright(200)
	if "--glasswright-holdout" in OS.get_cmdline_user_args():
		_report_glasswright(400)
	if "--glasswright-expansion" in OS.get_cmdline_user_args():
		_report_glasswright_expansion(200)
		_report_glasswright_expansion(400)
	if "--crown-reserve" in OS.get_cmdline_user_args():
		_report_crown_reserve(Characters.GLASSWRIGHT, 400)
		_report_crown_reserve(Characters.GLASSWRIGHT, 600)
		_report_crown_reserve(Characters.BELLKEEPER, 400)
	if "--mothbinder-probe" in OS.get_cmdline_user_args():
		_report_mothbinder_decks()
		_report_mothbinder_campaign(200)
		_report_mothbinder_campaign(400)
		_verify_mothbinder_trial()
	if "--mothbinder-tideworks" in OS.get_cmdline_user_args():
		_report_mothbinder_opening()
		_report_mothbinder_starters(200, [2, 3])
		_report_mothbinder_starters(400, [2, 3])
		_report_mothbinder_starters(600, [0, 2, 3])
	if "--sporeweave-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.MOTHBINDER_REWARDS_VERSION, 3800, 24)
		_report_card_pool(Characters.MOTHBINDER, Characters.MOTHBINDER_REWARDS_VERSION, 3900, 24)
		_verify_mothbinder_trial(Characters.MOTHBINDER_REWARDS_VERSION, 3200, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1)
	if "--starreader-probe" in OS.get_cmdline_user_args():
		_report_starreader_decks()
		_report_starreader_campaign(200)
		_report_starreader_campaign(400)
		_verify_starreader_trial()
	if "--starreader-starter" in OS.get_cmdline_user_args():
		_report_starreader_starter(200, [2, 3])
		_report_starreader_starter(400, [2, 3])
		_report_starreader_starter(600, [0, 2, 3])
		_verify_starreader_trial(Run.RINGFALL_STARTER_VERSION)
	if "--starreader-meridian" in OS.get_cmdline_user_args():
		_report_starreader_meridian(200, [2, 3])
		_report_starreader_meridian(1000, [0, 2, 3])
		_verify_starreader_trial(Characters.MERIDIAN_REWARDS_VERSION, 42)
	if "--skyturn-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.STARREADER_REWARDS_VERSION, 4000, 24)
		_report_card_pool(Characters.STARREADER, Characters.STARREADER_REWARDS_VERSION, 4100, 24)
		_verify_starreader_trial(Characters.STARREADER_REWARDS_VERSION, 2800, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1)
	if "--crucible-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.GLASSWRIGHT_REWARDS_VERSION, 4600, 24)
		_report_card_pool(Characters.GLASSWRIGHT, Characters.GLASSWRIGHT_REWARDS_VERSION, 4700, 24)
		_verify_glasswright_trial(Characters.GLASSWRIGHT_REWARDS_VERSION, 3301, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1)
	if "--wayfarer-matrix" in OS.get_cmdline_user_args():
		_report_neutral_pool("Wayfarer", Characters.NEUTRAL_REWARDS_VERSION, 5000, 16)
		_report_neutral_pool("Wayfarer", Characters.NEUTRAL_REWARDS_VERSION, 5100, 16)
	if "--lamplight-matrix" in OS.get_cmdline_user_args():
		_report_neutral_pool("Lamplight", Characters.LAMPLIGHT_REWARDS_VERSION, 5200, 16)
		_report_neutral_pool("Lamplight", Characters.LAMPLIGHT_REWARDS_VERSION, 5300, 16)
	if "--stormbreak-matrix" in OS.get_cmdline_user_args():
		_report_neutral_pool("Stormbreak", Characters.STORMBREAK_REWARDS_VERSION, 5400, 16)
		_report_neutral_pool("Stormbreak", Characters.STORMBREAK_REWARDS_VERSION, 5500, 16)
	if "--second-watch-matrix" in OS.get_cmdline_user_args():
		var watch := ["neutralSparksplitter", "neutralFuseCoil", "neutralStormmark", "neutralCouriersFold"]
		_report_neutral_pool("Second Watch", Characters.SECOND_WATCH_REWARDS_VERSION, 5800, 16, watch)
		_report_neutral_pool("Second Watch", Characters.SECOND_WATCH_REWARDS_VERSION, 5900, 16, watch)
	if "--last-light-matrix" in OS.get_cmdline_user_args():
		var watch := ["neutralSparksplitter", "neutralFuseCoil", "neutralStormmark", "neutralCouriersFold",
			"neutralRepriseStrike", "neutralNightwatchStandard"]
		_report_neutral_pool("Last Light", Characters.LAST_LIGHT_REWARDS_VERSION, 6000, 16, watch)
		_report_neutral_pool("Last Light", Characters.LAST_LIGHT_REWARDS_VERSION, 6100, 16, watch)
	if "--cinderwork-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.CINDERWORK_REWARDS_VERSION, 6400, 24)
		_report_card_pool(Characters.BELLKEEPER, Characters.CINDERWORK_REWARDS_VERSION, 6500, 24)
	if "--kiln-reserve-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.KILN_RESERVE_REWARDS_VERSION, 7000, 24)
		_report_card_pool(Characters.GLASSWRIGHT, Characters.KILN_RESERVE_REWARDS_VERSION, 7100, 24)
	if "--silken-rhythm-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.SILKEN_RHYTHM_REWARDS_VERSION, 7600, 24)
		_report_card_pool(Characters.MOTHBINDER, Characters.SILKEN_RHYTHM_REWARDS_VERSION, 7700, 24)
	if "--astral-vigil-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.ASTRAL_VIGIL_REWARDS_VERSION, 8200, 24)
		_report_card_pool(Characters.STARREADER, Characters.ASTRAL_VIGIL_REWARDS_VERSION, 8300, 24)
	if "--guild-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(8600, 16)
	if "--coldfire-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.COLDFIRE_REWARDS_VERSION, 20300, 96)
	if "--coldfire-holdout" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.COLDFIRE_REWARDS_VERSION, 20400, 96)
	if "--leadwork-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.LEADWORK_REWARDS_VERSION, 28800, 96)
	if "--leadwork-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.LEADWORK_REWARDS_VERSION, 28900, 96)
	if "--dustwing-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSTWING_REWARDS_VERSION, 29000, 96)
	if "--dustwing-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSTWING_REWARDS_VERSION, 29100, 96)
	if "--belfry-events" in OS.get_cmdline_user_args():
		_report_belfry_events(30300, 24)
	if "--brimwork-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.BRIMWORK_REWARDS_VERSION, 31000, 96)
	if "--brimwork-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.BRIMWORK_REWARDS_VERSION, 31100, 96)
	if "--pealwork-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.PEALWORK_REWARDS_VERSION, 31400, 96)
	if "--pealwork-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.PEALWORK_REWARDS_VERSION, 31500, 96)
	if "--alignment-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.ALIGNMENT_REWARDS_VERSION, 31600, 96)
	if "--alignment-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.ALIGNMENT_REWARDS_VERSION, 31700, 96)
	if "--annealing-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.ANNEALING_REWARDS_VERSION, 31800, 96)
	if "--annealing-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.ANNEALING_REWARDS_VERSION, 31900, 96)
	if "--recasting-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.RECASTING_REWARDS_VERSION, 32200, 96)
	if "--recasting-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.RECASTING_REWARDS_VERSION, 32300, 96)
	if "--eclosion-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.ECLOSION_REWARDS_VERSION, 32400, 96)
	if "--eclosion-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.ECLOSION_REWARDS_VERSION, 32500, 96)
	if "--lodestar-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.LODESTAR_REWARDS_VERSION, 32600, 96)
	if "--lodestar-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.LODESTAR_REWARDS_VERSION, 32700, 96)
	if "--events-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Campaign.REGIONAL_EVENTS_VERSION, 32000, 96)
	if "--events-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Campaign.REGIONAL_EVENTS_VERSION, 32100, 96)
	if "--rotsilk-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.ROTSILK_REWARDS_VERSION, 31200, 96)
	if "--rotsilk-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.ROTSILK_REWARDS_VERSION, 31300, 96)
	if "--faultline-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.FAULTLINE_REWARDS_VERSION, 30000, 96)
	if "--faultline-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.FAULTLINE_REWARDS_VERSION, 30100, 96)
	if "--longnight-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.LONG_NIGHT_REWARDS_VERSION, 29600, 96)
	if "--longnight-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.LONG_NIGHT_REWARDS_VERSION, 29800, 96)
	if "--balance-fresh" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.CARD_BALANCE_VERSION, 28600, 96)
		_report_card_pool(Characters.GLASSWRIGHT, Characters.CARD_BALANCE_VERSION, 28700, 96)
	if "--longwatch-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.LONG_WATCH_REWARDS_VERSION, 28200, 96)
	if "--longwatch-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.LONG_WATCH_REWARDS_VERSION, 28300, 96)
	if "--longwatch-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.LONG_WATCH_REWARDS_VERSION, 28400, 96)
	if "--longwatch-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.LONG_WATCH_REWARDS_VERSION, 28500, 96)
	if "--keptstars-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.KEPT_STARS_REWARDS_VERSION, 26200, 96)
	if "--keptstars-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.KEPT_STARS_REWARDS_VERSION, 26300, 96)
	if "--keptstars-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.KEPT_STARS_REWARDS_VERSION, 26400, 96)
	if "--keptstars-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.KEPT_STARS_REWARDS_VERSION, 26500, 96)
	if "--duskveil-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSKVEIL_REWARDS_VERSION, 23600, 96)
	if "--duskveil-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSKVEIL_REWARDS_VERSION, 23700, 96)
	if "--duskveil-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSKVEIL_REWARDS_VERSION, 24000, 96)
	if "--duskveil-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.DUSKVEIL_REWARDS_VERSION, 24100, 96)
	if "--emberwork-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.EMBERWORK_REWARDS_VERSION, 22800, 96)
	if "--emberwork-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.EMBERWORK_REWARDS_VERSION, 22900, 96)
	if "--emberwork-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.EMBERWORK_REWARDS_VERSION, 23000, 96)
	if "--emberwork-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.GLASSWRIGHT, Characters.EMBERWORK_REWARDS_VERSION, 23100, 96)
	if "--copperwork-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.COPPERWORK_REWARDS_VERSION, 22400, 96)
	if "--copperwork-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.COPPERWORK_REWARDS_VERSION, 22500, 96)
	if "--copperwork-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.COPPERWORK_REWARDS_VERSION, 22600, 96)
	if "--copperwork-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.BELLKEEPER, Characters.COPPERWORK_REWARDS_VERSION, 22700, 96)
	if "--open-sky-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.OPEN_SKY_REWARDS_VERSION, 22000, 96)
	if "--open-sky-tune" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.OPEN_SKY_REWARDS_VERSION, 22100, 96)
	if "--open-sky-fresh-a" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.OPEN_SKY_REWARDS_VERSION, 22200, 96)
	if "--open-sky-fresh-b" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.STARREADER, Characters.OPEN_SKY_REWARDS_VERSION, 22300, 96)
	if "--long-thread-matrix" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.LONG_THREAD_REWARDS_VERSION, 21700, 96)
	if "--long-thread-holdout" in OS.get_cmdline_user_args():
		_report_card_pool(Characters.MOTHBINDER, Characters.LONG_THREAD_REWARDS_VERSION, 21800, 96)
	if "--vocation-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(20100, 48, Content.VOCATION_RELICS_VERSION)
	if "--vocation-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(20200, 48, Content.VOCATION_RELICS_VERSION)
	if "--bargain-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(19900, 24, Content.BARGAIN_RELICS_VERSION)
	if "--bargain-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(20000, 24, Content.BARGAIN_RELICS_VERSION)
	if "--abacus-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(19600, 24, Content.ABACUS_RELICS_VERSION)
	if "--abacus-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(19700, 24, Content.ABACUS_RELICS_VERSION)
	if "--abacus-relics-second-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(19800, 24, Content.ABACUS_RELICS_VERSION)
	if "--breakwater-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(19400, 24, Content.BREAKWATER_RELICS_VERSION)
	if "--breakwater-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(19500, 24, Content.BREAKWATER_RELICS_VERSION)
	if "--satchel-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(19200, 24, Content.SATCHEL_RELICS_VERSION)
	if "--satchel-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(19300, 24, Content.SATCHEL_RELICS_VERSION)
	if "--wayfarer-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(19000, 24, Content.WAYFARER_RELICS_VERSION)
	if "--wayfarer-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(19100, 24, Content.WAYFARER_RELICS_VERSION)
	if "--pocket-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(18800, 24, Content.POCKET_RELICS_VERSION)
	if "--pocket-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(18900, 24, Content.POCKET_RELICS_VERSION)
	if "--rival-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(18600, 24, Content.RIVAL_RELICS_VERSION)
	if "--rival-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(18700, 24, Content.RIVAL_RELICS_VERSION)
	if "--ward-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(18400, 24, Content.WARD_RELICS_VERSION)
	if "--ward-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(18500, 24, Content.WARD_RELICS_VERSION)
	if "--brink-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(18200, 24, Content.BRINK_RELICS_VERSION)
	if "--brink-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(18300, 24, Content.BRINK_RELICS_VERSION)
	if "--mill-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(18000, 24, Content.MILL_RELICS_VERSION)
	if "--mill-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(18100, 24, Content.MILL_RELICS_VERSION)
	if "--keeper-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(17800, 24, Content.KEEPER_RELICS_VERSION)
	if "--keeper-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(17900, 24, Content.KEEPER_RELICS_VERSION)
	if "--watch-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(17600, 24, Content.WATCH_RELICS_VERSION)
	if "--watch-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(17700, 24, Content.WATCH_RELICS_VERSION)
	if "--weir-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(17400, 24, Content.WEIR_RELICS_VERSION)
	if "--weir-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(17500, 24, Content.WEIR_RELICS_VERSION)
	if "--ferry-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(17200, 24, Content.FERRY_RELICS_VERSION)
	if "--ferry-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(17300, 24, Content.FERRY_RELICS_VERSION)
	if "--surveyor-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(17000, 24, Content.SURVEYOR_RELICS_VERSION)
	if "--surveyor-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(17100, 24, Content.SURVEYOR_RELICS_VERSION)
	if "--lamplighter-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(16800, 24, Content.LAMPLIGHTER_RELICS_VERSION)
	if "--lamplighter-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(16900, 24, Content.LAMPLIGHTER_RELICS_VERSION)
	if "--harbor-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(16600, 16, Content.HARBOR_RELICS_VERSION)
	if "--harbor-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(16700, 16, Content.HARBOR_RELICS_VERSION)
	if "--shipwright-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(16400, 16, Content.SHIPWRIGHT_RELICS_VERSION)
	if "--shipwright-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(16500, 16, Content.SHIPWRIGHT_RELICS_VERSION)
	if "--tinker-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(15400, 16, Content.TINKER_RELICS_VERSION)
	if "--tinker-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(15500, 16, Content.TINKER_RELICS_VERSION)
	if "--chandler-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(15200, 16, Content.CHANDLER_RELICS_VERSION)
	if "--chandler-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(15300, 16, Content.CHANDLER_RELICS_VERSION)
	if "--curio-relics-matrix" in OS.get_cmdline_user_args():
		_report_guild_relics(15000, 16, Content.CURIO_RELICS_VERSION)
	if "--curio-relics-holdout" in OS.get_cmdline_user_args():
		_report_guild_relics(15100, 16, Content.CURIO_RELICS_VERSION)
	if "--reserve-draughts-matrix" in OS.get_cmdline_user_args():
		_report_apothecary(16200, 24, Content.RESERVE_DRAUGHTS_VERSION)
	if "--reserve-draughts-holdout" in OS.get_cmdline_user_args():
		_report_apothecary(16300, 24, Content.RESERVE_DRAUGHTS_VERSION)
	if "--elixirs-matrix" in OS.get_cmdline_user_args():
		_report_apothecary(16000, 16, Content.ELIXIRS_VERSION)
	if "--elixirs-holdout" in OS.get_cmdline_user_args():
		_report_apothecary(16100, 16, Content.ELIXIRS_VERSION)
	if "--distillates-matrix" in OS.get_cmdline_user_args():
		_report_apothecary(15800, 16, Content.DISTILLATES_VERSION)
	if "--distillates-holdout" in OS.get_cmdline_user_args():
		_report_apothecary(15900, 16, Content.DISTILLATES_VERSION)
	if "--tinctures-matrix" in OS.get_cmdline_user_args():
		_report_apothecary(15600, 16, Content.TINCTURES_VERSION)
	if "--tinctures-holdout" in OS.get_cmdline_user_args():
		_report_apothecary(15700, 16, Content.TINCTURES_VERSION)
	if "--apothecary-matrix" in OS.get_cmdline_user_args():
		_report_apothecary(9000, 16)
	if "--apothecary-holdout" in OS.get_cmdline_user_args():
		_report_apothecary(9100, 16)
	if "--tideglass-matrix" in OS.get_cmdline_user_args():
		_report_tideglass_patrol(9500, 32)
	if "--tideworks-events-matrix" in OS.get_cmdline_user_args():
		_report_tideworks_events(9800, 32)
	if "--tideworks-events-holdout" in OS.get_cmdline_user_args():
		_report_tideworks_events(9900, 16)
	if "--tower-clock-matrix" in OS.get_cmdline_user_args():
		_report_tower_clock(13600, 32)
	if "--tower-clock-holdout" in OS.get_cmdline_user_args():
		_report_tower_clock(13700, 16)
	if "--belfry-watchman-matrix" in OS.get_cmdline_user_args():
		_report_belfry_watchman(14800, 64)
	if "--belfry-watchman-holdout" in OS.get_cmdline_user_args():
		_report_belfry_watchman(14900, 32)
	if "--kiln-colossus-matrix" in OS.get_cmdline_user_args():
		_report_kiln_colossus(14600, 64)
	if "--kiln-colossus-holdout" in OS.get_cmdline_user_args():
		_report_kiln_colossus(14700, 24)
	if "--drowned-anchorite-matrix" in OS.get_cmdline_user_args():
		_report_drowned_anchorite(14400, 48)
	if "--drowned-anchorite-holdout" in OS.get_cmdline_user_args():
		_report_drowned_anchorite(14500, 40)
	if "--silent-verger-matrix" in OS.get_cmdline_user_args():
		_report_silent_verger(14200, 32)
	if "--silent-verger-holdout" in OS.get_cmdline_user_args():
		_report_silent_verger(14300, 16)
	if "--reflux-smelter-matrix" in OS.get_cmdline_user_args():
		_report_reflux_smelter(14000, 32)
	if "--reflux-smelter-holdout" in OS.get_cmdline_user_args():
		_report_reflux_smelter(14100, 16)
	if "--bellows-twins-matrix" in OS.get_cmdline_user_args():
		_report_bellows_twins(13400, 32)
	if "--bellows-twins-holdout" in OS.get_cmdline_user_args():
		_report_bellows_twins(13500, 16)
	if "--barnacle-hulk-matrix" in OS.get_cmdline_user_args():
		_report_barnacle_hulk(13800, 48)
	if "--barnacle-hulk-holdout" in OS.get_cmdline_user_args():
		_report_barnacle_hulk(13900, 24)
	if "--wreck-crew-matrix" in OS.get_cmdline_user_args():
		_report_wreck_crew(13200, 48)
	if "--wreck-crew-holdout" in OS.get_cmdline_user_args():
		_report_wreck_crew(13300, 24)
	if "--lockwarden-matrix" in OS.get_cmdline_user_args():
		_report_lockwarden(10000, 32)
	if "--lockwarden-holdout" in OS.get_cmdline_user_args():
		_report_lockwarden(10100, 16)
	if "--kilnward-events-matrix" in OS.get_cmdline_user_args():
		_report_kilnward_events(10400, 32)
	if "--kilnward-events-holdout" in OS.get_cmdline_user_args():
		_report_kilnward_events(10500, 16)
	if "--casting-crew-matrix" in OS.get_cmdline_user_args():
		_report_casting_crew(10600, 32)
	if "--casting-crew-holdout" in OS.get_cmdline_user_args():
		_report_casting_crew(10700, 16)
	if "--dirge-mourners-matrix" in OS.get_cmdline_user_args():
		_report_dirge_mourners(13000, 32)
	if "--dirge-mourners-holdout" in OS.get_cmdline_user_args():
		_report_dirge_mourners(13100, 16)
	if "--ember-husks-matrix" in OS.get_cmdline_user_args():
		_report_ember_husks(12800, 32)
	if "--ember-husks-holdout" in OS.get_cmdline_user_args():
		_report_ember_husks(12900, 16)
	if "--reef-shellbacks-matrix" in OS.get_cmdline_user_args():
		_report_reef_shellbacks(12600, 32)
	if "--reef-shellbacks-holdout" in OS.get_cmdline_user_args():
		_report_reef_shellbacks(12700, 16)
	if "--lantern-wake-matrix" in OS.get_cmdline_user_args():
		_report_lantern_wake(12400, 32)
	if "--lantern-wake-holdout" in OS.get_cmdline_user_args():
		_report_lantern_wake(12500, 16)
	if "--slag-hounds-matrix" in OS.get_cmdline_user_args():
		_report_slag_hounds(12200, 32)
	if "--slag-hounds-holdout" in OS.get_cmdline_user_args():
		_report_slag_hounds(12300, 16)
	if "--mimic-pool-matrix" in OS.get_cmdline_user_args():
		_report_mimic_pool(12000, 32)
	if "--mimic-pool-holdout" in OS.get_cmdline_user_args():
		_report_mimic_pool(12100, 16)
	if "--vesper-thieves-matrix" in OS.get_cmdline_user_args():
		_report_vesper_thieves(11800, 32)
	if "--vesper-thieves-holdout" in OS.get_cmdline_user_args():
		_report_vesper_thieves(11900, 16)
	if "--kiln-sappers-matrix" in OS.get_cmdline_user_args():
		_report_kiln_sappers(11600, 32)
	if "--kiln-sappers-holdout" in OS.get_cmdline_user_args():
		_report_kiln_sappers(11700, 16)
	if "--brine-leeches-matrix" in OS.get_cmdline_user_args():
		_report_brine_leeches(11400, 32)
	if "--brine-leeches-holdout" in OS.get_cmdline_user_args():
		_report_brine_leeches(11500, 16)
	if "--hush-abbess-matrix" in OS.get_cmdline_user_args():
		_report_hush_abbess(11200, 32)
	if "--hush-abbess-holdout" in OS.get_cmdline_user_args():
		_report_hush_abbess(11300, 16)
	if "--knell-echoes-matrix" in OS.get_cmdline_user_args():
		_report_knell_echoes(11000, 32)
	if "--knell-echoes-holdout" in OS.get_cmdline_user_args():
		_report_knell_echoes(11100, 16)
	if "--slagwright-matrix" in OS.get_cmdline_user_args():
		_report_slagwright(10800, 32)
	if "--slagwright-holdout" in OS.get_cmdline_user_args():
		_report_slagwright(10900, 16)
	if "--belfry-duet" in OS.get_cmdline_user_args():
		_report_belfry_duet(1000)
		_report_belfry_duet(1200)
	if "--tideworks-bosses" in OS.get_cmdline_user_args():
		_report_boss_rotation(1, 200, 48)
		_report_boss_rotation(1, 1400, 48)
	if "--saltcoil" in OS.get_cmdline_user_args():
		_report_third_boss_rotation(1, 2100, 24)
		_report_third_boss_rotation(1, 2300, 24)
	if "--kilnward-bosses" in OS.get_cmdline_user_args():
		_report_boss_rotation(2, 1600, 24)
		_report_boss_rotation(2, 1800, 24)
	if "--dross-saint" in OS.get_cmdline_user_args():
		_report_third_boss_rotation(2, 2400, 24)
		_report_third_boss_rotation(2, 2500, 24)
	if "--belfry-bosses" in OS.get_cmdline_user_args():
		_report_boss_rotation(3, 1900, 24)
		_report_boss_rotation(3, 2000, 24)
		_verify_belfry_trials()
	if "--last-witness" in OS.get_cmdline_user_args():
		_report_third_boss_rotation(3, 2600, 24)
		_report_third_boss_rotation(3, 2700, 24)
		_verify_belfry_trials(Campaign.BELFRY_THIRD_BOSS_VERSION)
	print("Act run checks: ", checks, " total, ", failures, " failed")
	quit(1 if failures else 0)

func _verify_trial() -> void:
	var old_economy := _run_visible_act(106, [], true, false, 3, 0, false, Run.ECONOMY_VERSION)
	var old_save := Snapshot.restore(Snapshot.take(old_economy.run))
	_check("version 5 reaches its original ending and round-trips", old_save.ok and old_economy.run.state.hp == 32
		and old_economy.run.state.phase == "victory" and old_save.run.state == old_economy.run.state)
	var reached := _run_visible_act(106, [], true, false, 3, 0, false, Run.KILNWARD_BOSS_POOL_VERSION, {"stop_at_trial": true})
	var run = reached.run
	_check("the third boss opens the optional trial gate", reached.actions_ok and run.state.phase == "trial_gate"
		and run.state.result == null and run.state.roomsCleared == 24)
	if run.state.phase != "trial_gate":
		return
	var before: Dictionary = run.state.duplicate(true)
	var gate_save := Snapshot.restore(Snapshot.take(run))
	_check("the gate recovers with its exact offers and inventory", gate_save.ok and gate_save.run.state == before)
	_check("leaving at the gate records the ordinary three-act victory", gate_save.ok
		and gate_save.run.choose_trial(false).ok and gate_save.run.state.result == "victory"
		and gate_save.run.state.hp == before.hp and gate_save.run.state.trial_result == null)
	_check("entering the Underworks carries the deck and healed HP into a seeded new fight", run.choose_trial(true).ok
		and run.state.phase == "combat" and run.state.roomKind == "trial"
		and run.state.encounter == Campaign.TRIAL_ENCOUNTER and run.state.deck == before.deck
		and run.state.relics == before.relics and run.state.potions == before.potions
		and run.state.hp == mini(before.maxHp, before.hp + Campaign.TRIAL_RECOVERY)
		and run.state.combatSeed != before.combatSeed and not run.choose_trial(true).ok)
	var rules := Rules.new(Content.cards(run.state.version))
	var options: Dictionary = run.combat_options()
	var battle := rules.start(options)
	rules.dispatch(battle, {"type": "end"})
	var active := Snapshot.restore(Snapshot.take(run, battle.commands))
	_check("an active Underworks fight resumes exactly", active.ok and active.run.state == run.state and active.combat == battle)
	if not active.ok:
		return
	for _step in range(60):
		if battle.result != null:
			break
		rules.dispatch(battle, {"type": "end"})
	_check("losing the trial keeps a three-act campaign victory", battle.result == "defeat"
		and run.finish_combat(battle).ok and run.state.result == "victory" and run.state.trial_result == "defeat"
		and run.state.roomsCleared == 24)
	var tally := Ledger.record(Ledger.fresh(), "engine", run.state, "2026-12-03")
	_check("the ledger records the campaign and trial results separately", Ledger.valid(tally)
		and tally.victories == 1 and tally.history[0].trial == "defeat")
	var completed := Snapshot.restore(Snapshot.take(run))
	_check("the completed trial defeat replays exactly", completed.ok and completed.run.state == run.state)
	var replay: RefCounted = active.run
	var full_health := rules.start(options)
	_check("a real trial victory records the 25th room", _play_visible_combat(rules, full_health, false, true)
		and full_health.result == "victory" and replay.finish_combat(full_health).ok
		and replay.state.trial_result == "victory" and replay.state.roomsCleared == 25)
	var won := Snapshot.restore(Snapshot.take(replay))
	_check("the completed trial victory replays exactly", won.ok and won.run.state == replay.state)
	print("Underworks seed 106: %s at %d HP" % [full_health.result, full_health.player.hp])

func _report_campaign_probe() -> void:
	var wins := 0
	var clean := true
	for seed in [42, 100, 101, 102, 103, 104, 105, 106]:
		var result := _run_visible_act(seed, [], true, false, 3)
		var run = result.run
		var restored := Snapshot.restore(Snapshot.take(run))
		clean = clean and result.actions_ok and result.replays_ok and restored.ok \
			and restored.run.state == run.state and run.state.result in ["victory", "defeat"]
		wins += int(run.state.result == "victory")
		print("Campaign ", seed, ": ", run.state.result, ", act ", run.state.act + 1, ", ",
			run.state.roomsCleared, " rooms, ", run.state.hp, " HP")
	_check("campaign decisions and state restore exactly", clean)
	print("Campaign probe: ", wins, " wins from 8 starter-deck runs")

func _report_campaign_matrix() -> void:
	var seeds := range(200, 248)
	for difficulty in range(Campaign.OATHS.size()):
		for market_first in [false, true]:
			var wins := 0
			var boss_arrivals := [0, 0, 0]
			var boss_entry_hp := [0, 0, 0]
			var act_defeats := [0, 0, 0]
			var clean := true
			var route := "market route" if market_first else "fight route"
			for seed in seeds:
				var result := _run_visible_act(seed, [], market_first, false, 3, difficulty)
				var run = result.run
				var restored := Snapshot.restore(Snapshot.take(run))
				if not result.actions_ok or not result.replays_ok or not restored.ok \
						or restored.run.state != run.state or run.state.result not in ["victory", "defeat"]:
					clean = false
					push_error("Failed campaign validation on seed %d, oath %d, %s" % [seed, difficulty, route])
					continue
				if run.state.result == "victory":
					wins += 1
				else:
					act_defeats[run.state.act] += 1
				for region in range(result.boss_entries.size()):
					boss_arrivals[region] += 1
					boss_entry_hp[region] += result.boss_entries[region]
			var mean_hp: Array[String] = []
			for region in range(boss_arrivals.size()):
				var arrivals: int = boss_arrivals[region]
				mean_hp.append("%.1f" % (float(boss_entry_hp[region]) / arrivals) if arrivals > 0 else "—")
			var label := "%s / %s" % [Campaign.oath(difficulty).name, route]
			_check(label + " campaigns terminate legally and replay exactly", clean)
			print("%s, seeds 200–247: %d/%d wins, defeats by act %s, boss arrivals %s, boss HP [%s]" % [
				label, wins, seeds.size(), act_defeats, boss_arrivals, ", ".join(mean_hp)])

func _report_kilnward_probe(first_seed := 200) -> void:
	var region_encounters := ["kiln_sentries", "kiln_choir", "kiln_elite", "furnace_cantor"]
	for buy_supplies in [false, true]:
		var totals := {}
		var wins := 0
		var supplies := 0
		var cards := 0
		var clean := true
		for seed in range(first_seed, first_seed + 48):
			var result := _run_visible_act(seed, [], true, false, 3, 0, buy_supplies)
			var terminal: Variant = result.run.state.result
			clean = clean and result.actions_ok and result.replays_ok and terminal in ["victory", "defeat"]
			wins += int(terminal == "victory")
			supplies += result.supplies
			cards += result.purchases
			for encounter in region_encounters:
				var loss: Array = result.losses.get(encounter, [0, 0, 0])
				var total: Array = totals.get(encounter, [0, 0, 0])
				totals[encounter] = [total[0] + loss[0], total[1] + loss[1], total[2] + loss[2]]
		var policy := "supplies plus cards" if buy_supplies else "cards only"
		_check("Kilnward %s policy terminates and replays" % policy, clean)
		print("Kilnward / %s, seeds %d–%d: %d/48 campaign wins, %d card buys, %d potion buys or removals" % [
			policy, first_seed, first_seed + 47, wins, cards, supplies])
		for encounter in region_encounters:
			var total: Array = totals[encounter]
			print("  %s: %d fights, %.1f mean net HP lost, %d defeats" % [
				encounter, total[0], float(total[1]) / maxi(1, total[0]), total[2]])

func _report_economy_probe(first_seed := 200) -> void:
	for scenario in [[Run.LEGACY_VERSION, false], [Run.VERSION, false], [Run.VERSION, true]]:
		var version: int = scenario[0]
		var buy_supplies: bool = scenario[1]
		var label := "v%d %s" % [version, "relics and supplies first" if buy_supplies else "cards first"]
		var wins := 0
		var drops := 0
		var cards_bought := 0
		var relics_bought := 0
		var clean := true
		for seed in range(first_seed, first_seed + 48):
			var outcome := _run_visible_act(seed, [], true, false, 3, 0, buy_supplies, version)
			var run = outcome.run
			var restored := Snapshot.restore(Snapshot.take(run))
			clean = clean and outcome.actions_ok and outcome.replays_ok and restored.ok \
				and restored.run.state == run.state and run.state.result in ["victory", "defeat"]
			wins += int(run.state.result == "victory")
			drops += outcome.potions_claimed
			cards_bought += outcome.purchases
			relics_bought += outcome.relics_bought
		_check("economy probe replays for " + label, clean)
		print("%s on seeds %d–%d: %d/48 wins, %d potions claimed, %d cards bought, %d relics bought" % [
			label, first_seed, first_seed + 47, wins, drops, cards_bought, relics_bought])

func _report_hard_oaths(first_seed: int) -> void:
	var policies := {
		"market baseline": {},
		"market with tactical combat": {"tactical": true},
		"adaptive route, deck and combat": {"tactical": true, "adaptive": true}
	}
	for difficulty in [2, 3]:
		for label in policies:
			var wins := 0
			var deaths := [0, 0, 0]
			var boss_arrivals := [0, 0, 0]
			var loss_encounters := {}
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], true, false, 3, difficulty, false, Run.VERSION, policies[label])
				var run = played.run
				var saved := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and saved.ok \
					and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
				wins += int(run.state.result == "victory")
				if run.state.result == "defeat":
					deaths[run.state.act] += 1
					loss_encounters[run.state.encounter] = loss_encounters.get(run.state.encounter, 0) + 1
				for act in range(played.boss_entries.size()):
					boss_arrivals[act] += 1
			_check("visible policy terminates and replays exactly at oath %d, seed set %d, %s" % [
				difficulty, first_seed, label], clean)
			print("%s / %s, seeds %d–%d: %d/48 wins, deaths %s, boss arrivals %s" % [
				Campaign.oath(difficulty).name, label, first_seed, first_seed + 47, wins, deaths, boss_arrivals])
			print("  defeats by encounter: ", loss_encounters)

func _report_glasswright(first_seed: int) -> void:
	for difficulty in [0, 2]:
		var config := {"character": Characters.GLASSWRIGHT, "tactical": true, "adaptive": true}
		var wins := 0
		var deaths := [0, 0, 0]
		var clean := true
		var winning_seed := -1
		var winning_hp := 0
		for seed in range(first_seed, first_seed + 48):
			var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, Run.VERSION, config)
			var run = played.run
			var saved := Snapshot.restore(Snapshot.take(run))
			clean = clean and played.actions_ok and played.replays_ok and saved.ok \
				and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
			if run.state.result == "victory":
				wins += 1
				if winning_seed == -1:
					winning_seed = seed
					winning_hp = run.state.hp
			else:
				deaths[run.state.act] += 1
		_check("Glasswright campaigns terminate and replay on " + Campaign.oath(difficulty).name, clean)
		print("Glasswright / %s, seeds %d–%d: %d/48 wins, deaths %s, first win seed %d at %d HP" % [
			Campaign.oath(difficulty).name, first_seed, first_seed + 47, wins, deaths, winning_seed, winning_hp])
	var rules := Rules.new()
	if first_seed == 400:
		_verify_glasswright_trial(Characters.STARREADER_REWARDS_VERSION, 400)
		return
	for key in ["heatshield", "flashforge"]:
		var wins := 0
		var clean := true
		for seed in range(42, 50):
			var options := {"seed": seed, "encounter": "carillon_trial", "character": Characters.GLASSWRIGHT,
				"deck": Content.deck_presets()[key], "relics": ["bankedCrucible"], "potions": ["sparkVial"]}
			var combat := rules.start(options)
			clean = clean and _play_visible_combat(rules, combat, false, true) and rules.replay(options, combat.commands) == combat
			wins += int(combat.result == "victory")
		_check("the Glasswright %s preset terminates and replays" % key, clean)
		print("Glasswright %s versus campaign Carillon, seeds 42–49: %d/8 wins" % [key, wins])

func _report_glasswright_expansion(first_seed: int) -> void:
	var config := {"character": Characters.GLASSWRIGHT, "tactical": true, "adaptive": true}
	var definitions := Content.cards()
	for difficulty in [0, 2, 3]:
		for version in [Run.CHARACTER_VERSION, Run.FORGEWORK_VERSION]:
			var campaign_wins := 0
			var carillon_entries := 0
			var entry_hp := 0
			var interruptions := 0
			var defeats_by_act := [0, 0, 0]
			var carillon_deaths := 0
			var crown_entries := 0
			var crown_entry_hp := 0
			var crown_deaths := 0
			var expansion_cards := {}
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var saved := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and saved.ok \
					and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
				campaign_wins += int(run.state.result == "victory")
				if not played.boss_entries.is_empty():
					carillon_entries += 1
					entry_hp += played.boss_entries[0]
					interruptions += played.carillon_interruptions
				if played.boss_entries.size() == Campaign.ACTS.size():
					crown_entries += 1
					crown_entry_hp += played.boss_entries[-1]
				if run.state.result == "defeat":
					defeats_by_act[run.state.act] += 1
					carillon_deaths += int(run.state.encounter == "carillon_trial")
					crown_deaths += int(run.state.encounter == "hollow_crown")
				for entry in played.carillon_deck:
					var id: String = entry if entry is String else entry.card
					if definitions[id].get("introduced_in", 0) == Run.FORGEWORK_VERSION:
						expansion_cards[id] = expansion_cards.get(id, 0) + 1
			var label := "%s v%d, %d–%d" % [Campaign.oath(difficulty).name, version, first_seed, first_seed + 47]
			_check("matched Glasswright %s runs end legally and replay exactly" % label, clean)
			print("Glasswright %s: %d/48 campaign wins, Carillon %d/%d wins, entry %.1f HP, %d pre-boss defeats" % [
				label, campaign_wins, carillon_entries - carillon_deaths, carillon_entries,
				float(entry_hp) / maxi(1, carillon_entries), 48 - carillon_entries])
			print("  Carillon interruptions: ", interruptions, " | Defeats by act: ", defeats_by_act,
				" | Expansion cards in Carillon decks: ", expansion_cards)
			print("  Hollow Crown: %d defeats in %d arrivals, entry %.1f HP" % [crown_deaths,
				crown_entries, float(crown_entry_hp) / maxi(1, crown_entries)])

func _report_crown_reserve(character: String, first_seed: int) -> void:
	var config := {"character": character, "tactical": true, "adaptive": true}
	for difficulty in [2, 3]:
		var baseline_entries := {}
		for version in [Run.FORGEWORK_VERSION, Run.SIPHON_RESERVE_VERSION]:
			var wins := 0
			var arrivals := 0
			var crown_defeats := 0
			var entry_hp := 0
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var saved := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and saved.ok \
					and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
				if version == Run.FORGEWORK_VERSION:
					baseline_entries[seed] = played.boss_entries
				else:
					clean = clean and baseline_entries[seed] == played.boss_entries
				wins += int(run.state.result == "victory")
				crown_defeats += int(run.state.encounter == "hollow_crown" and run.state.result == "defeat")
				if played.boss_entries.size() == Campaign.ACTS.size():
					arrivals += 1
					entry_hp += played.boss_entries[-1]
			var label := "%s / %s v%d, %d–%d" % [Characters.profile(character).name,
				Campaign.oath(difficulty).name, version, first_seed, first_seed + 47]
			_check("Crown reserve: %s completes legal runs with exact replays and matching boss entries" % label, clean)
			print("%s: %d/48 campaign wins. Crown defeated %d of %d arrivals at %.1f mean entry HP." % [
				label, wins, crown_defeats, arrivals, float(entry_hp) / maxi(1, arrivals)])

func _report_mothbinder_decks() -> void:
	var rules := Rules.new()
	for key in ["silksteel", "nightspore"]:
		var wins := 0
		var interruptions := 0
		var poison_damage := 0
		var clean := true
		for seed in range(42, 50):
			var options := {"seed": seed, "encounter": "carillon_trial", "character": Characters.MOTHBINDER,
				"deck": Content.deck_presets()[key], "relics": ["spindleCharm"], "potions": ["sparkVial"]}
			var combat := rules.start(options)
			clean = clean and _play_visible_combat(rules, combat, false, true) and rules.replay(options, combat.commands) == combat
			wins += int(combat.result == "victory")
			for event in combat.events:
				if event.kind == "guard_break":
					interruptions += 1
				if event.kind == "damage" and event.target >= 0 and event.source.is_empty():
					poison_damage += event.amount
		_check("Mothbinder %s can defeat the Carillon and replays exactly" % key, clean and wins > 0)
		print("Mothbinder %s, seeds 42–49: %d/8 wins, %d Double Toll interruptions, %d Poison damage." % [
			key, wins, interruptions, poison_damage])

func _report_mothbinder_campaign(first_seed: int) -> void:
	var config := {"character": Characters.MOTHBINDER, "tactical": true, "adaptive": true}
	for difficulty in [0, 2]:
		var wins := 0
		var defeats := [0, 0, 0]
		var first_win := -1
		var clean := true
		for seed in range(first_seed, first_seed + 24):
			var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, Characters.MOTHBINDER_VERSION, config)
			var run = played.run
			var saved := Snapshot.restore(Snapshot.take(run))
			clean = clean and played.actions_ok and played.replays_ok and saved.ok \
				and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
			if run.state.result == "victory":
				wins += 1
				if first_win < 0:
					first_win = seed
			elif run.state.result == "defeat":
				defeats[run.state.act] += 1
		var label := "%s, seeds %d–%d" % [Campaign.oath(difficulty).name, first_seed, first_seed + 23]
		_check("Mothbinder %s campaigns end legally and restore exactly" % label, clean)
		print("Mothbinder %s: %d/24 campaign victories, defeats by act %s, first winning seed %d." % [
			label, wins, defeats, first_win])

func _verify_glasswright_trial(version: int, seed: int, difficulty := 0) -> void:
	var expanded := version >= Characters.GLASSWRIGHT_REWARDS_VERSION
	var config := {"character": Characters.GLASSWRIGHT, "tactical": true, "adaptive": true,
		"stop_at_trial": true, "repeat_shop_purchases": expanded}
	var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
	var run: RefCounted = played.run
	var entered: bool = played.actions_ok and played.replays_ok and run.choose_trial(true).ok
	_check("Glasswright enters the Underworks with its class intact", entered)
	if not entered:
		return
	var rules := Rules.new()
	var options: Dictionary = run.combat_options()
	var trial := rules.start(options)
	var played_trial := _play_visible_combat(rules, trial, false, true)
	if expanded:
		var prefix: Array = trial.commands.slice(0, 2)
		var active := Snapshot.restore(Snapshot.take(run, prefix))
		_check("the expanded Glasswright deck contains Prism Edge and restores active combat exactly",
			options.deck.any(func(entry): return run._card_id(entry) == "glassPrismEdge")
			and active.ok and active.combat == rules.replay(options, prefix) and active.run.state == run.state)
	var finished: bool = played_trial and run.finish_combat(trial).ok
	var restored := Snapshot.restore(Snapshot.take(run))
	_check("Glasswright completes and restores its Underworks outcome", finished and restored.ok
		and restored.run.state == run.state and run.state.result == "victory"
		and (run.state.trial_result == "victory" if expanded else run.state.trial_result != null))
	print("Glasswright %s Underworks seed %d: %s at %d HP" % [Campaign.oath(difficulty).name, seed, run.state.trial_result, run.state.hp])

func _report_tideworks_events(first_seed: int, count: int) -> void:
	var new_version := Campaign.TIDEWORKS_EVENTS_VERSION
	var seen_events := {}
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true,
			"repeat_shop_purchases": true, "track_events": true, "favor_events": true}
		for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
			for version in [new_version - 1, new_version]:
				var totals := {"wins": 0, "boss_arrivals": 0, "boss_hp": 0, "events": 0, "new_events": 0,
					"event_hp": 0, "event_gold": 0, "event_cards": 0, "gold": 0, "cards": 0,
					"upgrades": 0, "curses": 0, "relics": 0, "potions": 0}
				var choices := {}
				var exact := true
				for seed in range(first_seed, first_seed + count):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, version, config)
					var run = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					totals.wins += int(run.state.result == "victory")
					totals.boss_arrivals += int(played.boss_entry_hp >= 0)
					totals.boss_hp += maxi(0, played.boss_entry_hp)
					totals.gold += run.state.gold
					totals.cards += run.state.deck.size()
					totals.upgrades += run.state.deck.filter(func(entry): return entry is Dictionary and entry.upgraded).size()
					totals.curses += run.state.deck.count(CampaignEvents.SILT_KNOT)
					totals.relics += run.state.relics.size()
					totals.potions += run.state.potions.size() - run.state.potions.count(null)
					for event in played.events:
						totals.events += 1
						totals.new_events += int(event.event_id != CampaignEvents.FERRYMAN)
						totals.event_hp += event.hp
						totals.event_gold += event.gold
						totals.event_cards += event.cards
						var key := "%s/%s" % [event.event_id, event.choice]
						choices[key] = choices.get(key, 0) + 1
						if version == new_version:
							seen_events[event.event_id] = seen_events.get(event.event_id, 0) + 1
				var label := "%s v%d %s" % [Characters.profile(character).label, version, Campaign.oath(difficulty).name]
				_check(label + " legal and exactly restorable with its event rotation", exact
					and (totals.new_events > 0) == (version == new_version))
				print(label, " ", first_seed, "–", first_seed + count - 1, ": ", totals, " choices ", choices)
	_check("all four Tideworks events occur naturally in v41 routes", seen_events.size() == CampaignEvents.TIDEWORKS.size())
	print("Tideworks event visits: ", seen_events)

func _report_kilnward_events(first_seed: int, count: int) -> void:
	var latest := Campaign.KILNWARD_EVENTS_VERSION
	var seen := {}
	var resource_keys := ["hp", "max_hp", "gold", "cards", "upgrades", "relics", "potions"]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var results := []
		for _variant in 2:
			results.append({"arrivals": 0, "wins": 0, "boss_arrivals": 0, "boss_hp": 0,
				"events": 0, "new_events": 0, "total_delta": {}, "event_delta": {}, "choices": {}})
		var exact := true
		var matched_entry := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true, "repeat_shop_purchases": true,
				"track_events": true, "route_preference": "event", "route_preference_act": 1, "track_kilnward_entry": true}
			for seed in range(first_seed, first_seed + count):
				var entry_v42 := {}
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					if variant == 0:
						entry_v42 = played.kilnward_entry
					else:
						matched_entry = matched_entry and entry_v42 == played.kilnward_entry
					if played.kilnward_entry.is_empty():
						continue
					var stats: Dictionary = results[variant]
					stats.arrivals += 1
					stats.wins += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						stats.boss_arrivals += 1
						stats.boss_hp += played.boss_entries[1]
					var starting := _inventory_totals(played.kilnward_entry.state)
					var ending := _inventory_totals(run.state)
					for key in resource_keys:
						stats.total_delta[key] = stats.total_delta.get(key, 0) + ending[key] - starting[key]
					for visit in played.events:
						if visit.act != 1:
							continue
						stats.events += 1
						stats.new_events += int(visit.event_id != CampaignEvents.ASH_COLLECTOR)
						for key in resource_keys:
							stats.event_delta[key] = stats.event_delta.get(key, 0) + visit[key]
						var choice := "%s/%s" % [visit.event_id, visit.choice]
						stats.choices[choice] = stats.choices.get(choice, 0) + 1
						if variant == 1:
							seen[visit.event_id] = seen.get(visit.event_id, 0) + 1
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Kilnward comparison replays and restores every terminal run" % oath, exact)
		_check("%s Kilnward comparison enters Act II with identical state and Tideworks decisions" % oath,
			matched_entry and results[0].arrivals > 0 and results[0].new_events == 0 and results[1].new_events > 0)
		for variant in 2:
			print("Kilnward events %s v%d %d–%d: %s" % [oath, latest - 1 + variant, first_seed,
				first_seed + count - 1, results[variant]])
	_check("all four Kilnward events occur naturally across the sample", seen.size() == CampaignEvents.KILNWARD.size())
	print("Kilnward event visits: ", seen)

func _report_belfry_events(first_seed: int, count: int) -> void:
	var latest := Campaign.BELFRY_EVENTS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var results := [{"wins": 0, "arrivals": 0, "belfry_events": 0}, {"wins": 0, "arrivals": 0, "belfry_events": 0}]
		var exact := true
		var distinct := true
		var choices := {}
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true, "repeat_shop_purchases": true, "track_events": true}
			for seed in range(first_seed, first_seed + count):
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok 						and restored.run.state == run.state and restored.run.journal == run.journal
					results[variant].wins += int(run.state.result == "victory")
					results[variant].arrivals += int(run.state.act == 2)
					var met := []
					for visit in played.events:
						if visit.act != 2:
							continue
						results[variant].belfry_events += 1
						if variant == 1:
							distinct = distinct and visit.event_id not in met
							met.append(visit.event_id)
							var key := "%s/%s" % [visit.event_id, visit.choice]
							choices[key] = choices.get(key, 0) + 1
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Belfry event campaigns replay and restore exactly" % oath, exact)
		_check("%s campaigns never repeat a Belfry event" % oath, distinct)
		print("Belfry events %s %d–%d, v%d: %s, v%d: %s" % [oath, first_seed, first_seed + count - 1, latest - 1, results[0], latest, results[1]])
		print("Belfry event choices %s: %s" % [oath, choices])

func _report_reef_shellbacks(first_seed: int, count: int) -> void:
	var latest := Campaign.REEF_SHELLBACKS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 0}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 1:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[0]
					outcomes.append(played)
				for room in outcomes[1].fight_samples:
					var reef: Dictionary = outcomes[1].fight_samples[room]
					if reef.options.encounter != Campaign.REEF_SHELLBACKS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter == Campaign.REEF_SHELLBACKS \
							or original.options.merged({"encounter": Campaign.REEF_SHELLBACKS}, true) != reef.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "reef": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.reef[key] = result.reef.get(key, 0) + int(reef[key])
					if not reef.first_kill.is_empty():
						first_kills[reef.first_kill] = first_kills.get(reef.first_kill, 0) + 1
					if not original.defeat and not reef.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == reef.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Reef Shellbacks comparison replays and restores every terminal run" % oath, exact)
		_check("%s Reef Shellbacks comparison matches first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Reef Shellbacks %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills,
				"shared_rewards": shared_rewards})])

func _report_mimic_pool(first_seed: int, count: int) -> void:
	var latest := Campaign.MIMIC_POOL_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 0}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 1:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[0]
					outcomes.append(played)
				for room in outcomes[1].fight_samples:
					var mimic: Dictionary = outcomes[1].fight_samples[room]
					if mimic.options.encounter != Campaign.MIMIC_POOL:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["corroded", "rookery", Campaign.TIDEGLASS_PATROL] \
							or original.options.merged({"encounter": Campaign.MIMIC_POOL}, true) != mimic.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "mimic": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.mimic[key] = result.mimic.get(key, 0) + int(mimic[key])
					if not mimic.first_kill.is_empty():
						first_kills[mimic.first_kill] = first_kills.get(mimic.first_kill, 0) + 1
					if not original.defeat and not mimic.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == mimic.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Mimic Pool comparison replays and restores every terminal run" % oath, exact)
		_check("%s Mimic Pool comparison matches first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Mimic Pool %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills,
				"shared_rewards": shared_rewards})])

func _report_brine_leeches(first_seed: int, count: int) -> void:
	var latest := Campaign.BRINE_LEECHES_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var healed := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 0}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 1:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[0]
					outcomes.append(played)
				for room in outcomes[1].fight_samples:
					var leeches: Dictionary = outcomes[1].fight_samples[room]
					if leeches.options.encounter != Campaign.BRINE_LEECHES:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["corroded", "rookery"] \
							or original.options.merged({"encounter": Campaign.BRINE_LEECHES}, true) != leeches.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "leeches": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.leeches[key] = result.leeches.get(key, 0) + int(leeches[key])
					healed += int(leeches.get("leech_heal", 0))
					if not leeches.first_kill.is_empty():
						first_kills[leeches.first_kill] = first_kills.get(leeches.first_kill, 0) + 1
					if not original.defeat and not leeches.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == leeches.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Brine Leeches comparison replays and restores every terminal run" % oath, exact)
		_check("%s Brine Leeches comparison matches first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and fights.size() == 2 and shared_rewards > 0)
		print("Brine Leeches %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "healed": healed,
				"shared_rewards": shared_rewards})])

func _report_hush_abbess(first_seed: int, count: int) -> void:
	var latest := Campaign.HUSH_ABBESS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{}, {}]
		var silenced := 0
		var pairs := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 2,
				"track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].belfry_arrivals += int(played.boss_entries.size() >= 2)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 3:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[2]
					outcomes.append(played)
				# The first two acts are identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 2) == outcomes[1].boss_entries.slice(0, 2)
				for room in outcomes[1].fight_samples:
					var abbess: Dictionary = outcomes[1].fight_samples[room]
					if abbess.options.encounter != Campaign.HUSH_ABBESS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter != "hollow_elite" \
							or original.options.merged({"encounter": Campaign.HUSH_ABBESS}, true) != abbess.options:
						matched_entry = false
						break
					pairs += 1
					silenced += int(abbess.get("requiem_silenced", 0))
					var matched := [original, abbess]
					for variant in 2:
						for key in ["turns", "hp_lost", "potions_used", "defeat"]:
							elite[variant][key] = elite[variant].get(key, 0) + int(matched[variant][key])
					if not original.defeat and not abbess.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == abbess.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Hush Abbess comparison replays and restores every terminal run" % oath, exact)
		_check("%s Hush Abbess comparison matches earlier acts, first substitutions and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Hush Abbess %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "abbess": elite[1],
				"silenced": silenced, "shared_rewards": shared_rewards})])

func _report_ember_husks(first_seed: int, count: int) -> void:
	var latest := Campaign.EMBER_HUSKS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].kilnward_arrivals += int(played.boss_entries.size() >= 1)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[1]
					outcomes.append(played)
				# The first act is identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 1) == outcomes[1].boss_entries.slice(0, 1)
				for room in outcomes[1].fight_samples:
					var husks: Dictionary = outcomes[1].fight_samples[room]
					if husks.options.encounter != Campaign.EMBER_HUSKS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter == Campaign.EMBER_HUSKS \
							or original.options.merged({"encounter": Campaign.EMBER_HUSKS}, true) != husks.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "husks": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.husks[key] = result.husks.get(key, 0) + int(husks[key])
					if not husks.first_kill.is_empty():
						first_kills[husks.first_kill] = first_kills.get(husks.first_kill, 0) + 1
					if not original.defeat and not husks.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == husks.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Ember Husks comparison replays and restores every terminal run" % oath, exact)
		_check("%s Ember Husks comparison matches the first act, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Ember Husks %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_slag_hounds(first_seed: int, count: int) -> void:
	var latest := Campaign.SLAG_HOUNDS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].kilnward_arrivals += int(played.boss_entries.size() >= 1)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[1]
					outcomes.append(played)
				# The first act is identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 1) == outcomes[1].boss_entries.slice(0, 1)
				for room in outcomes[1].fight_samples:
					var hounds: Dictionary = outcomes[1].fight_samples[room]
					if hounds.options.encounter != Campaign.SLAG_HOUNDS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter == Campaign.SLAG_HOUNDS \
							or original.options.merged({"encounter": Campaign.SLAG_HOUNDS}, true) != hounds.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "hounds": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.hounds[key] = result.hounds.get(key, 0) + int(hounds[key])
					if not hounds.first_kill.is_empty():
						first_kills[hounds.first_kill] = first_kills.get(hounds.first_kill, 0) + 1
					if not original.defeat and not hounds.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == hounds.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Slag Hounds comparison replays and restores every terminal run" % oath, exact)
		_check("%s Slag Hounds comparison matches the first act, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Slag Hounds %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_kiln_sappers(first_seed: int, count: int) -> void:
	var latest := Campaign.KILN_SAPPERS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var detonations := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].kilnward_arrivals += int(played.boss_entries.size() >= 1)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[1]
					outcomes.append(played)
				# The first act is identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 1) == outcomes[1].boss_entries.slice(0, 1)
				for room in outcomes[1].fight_samples:
					var sappers: Dictionary = outcomes[1].fight_samples[room]
					if sappers.options.encounter != Campaign.KILN_SAPPERS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["kiln_sentries", "kiln_choir"] \
							or original.options.merged({"encounter": Campaign.KILN_SAPPERS}, true) != sappers.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "sappers": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.sappers[key] = result.sappers.get(key, 0) + int(sappers[key])
					detonations += int(sappers.get("detonations", 0))
					if not sappers.first_kill.is_empty():
						first_kills[sappers.first_kill] = first_kills.get(sappers.first_kill, 0) + 1
					if not original.defeat and not sappers.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == sappers.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Kiln Sappers comparison replays and restores every terminal run" % oath, exact)
		_check("%s Kiln Sappers comparison matches the first act, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and fights.size() == 2 and shared_rewards > 0)
		print("Kiln Sappers %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "detonations": detonations, "shared_rewards": shared_rewards})])

func _report_dirge_mourners(first_seed: int, count: int) -> void:
	var latest := Campaign.DIRGE_MOURNERS_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].belfry_arrivals += int(played.boss_entries.size() >= 2)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 3:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[2]
					outcomes.append(played)
				# The first two acts are identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 2) == outcomes[1].boss_entries.slice(0, 2)
				for room in outcomes[1].fight_samples:
					var dirge: Dictionary = outcomes[1].fight_samples[room]
					if dirge.options.encounter != Campaign.DIRGE_MOURNERS:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter == Campaign.DIRGE_MOURNERS \
							or original.options.merged({"encounter": Campaign.DIRGE_MOURNERS}, true) != dirge.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "dirge": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.dirge[key] = result.dirge.get(key, 0) + int(dirge[key])
					if not dirge.first_kill.is_empty():
						first_kills[dirge.first_kill] = first_kills.get(dirge.first_kill, 0) + 1
					if not original.defeat and not dirge.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == dirge.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Dirge Mourners comparison replays and restores every terminal run" % oath, exact)
		_check("%s Dirge Mourners comparison matches earlier acts, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Dirge Mourners %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_lantern_wake(first_seed: int, count: int) -> void:
	var latest := Campaign.LANTERN_WAKE_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].belfry_arrivals += int(played.boss_entries.size() >= 2)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 3:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[2]
					outcomes.append(played)
				# The first two acts are identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 2) == outcomes[1].boss_entries.slice(0, 2)
				for room in outcomes[1].fight_samples:
					var wake: Dictionary = outcomes[1].fight_samples[room]
					if wake.options.encounter != Campaign.LANTERN_WAKE:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter == Campaign.LANTERN_WAKE \
							or original.options.merged({"encounter": Campaign.LANTERN_WAKE}, true) != wake.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "wake": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.wake[key] = result.wake.get(key, 0) + int(wake[key])
					if not wake.first_kill.is_empty():
						first_kills[wake.first_kill] = first_kills.get(wake.first_kill, 0) + 1
					if not original.defeat and not wake.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == wake.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Lantern Wake comparison replays and restores every terminal run" % oath, exact)
		_check("%s Lantern Wake comparison matches earlier acts, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Lantern Wake %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_vesper_thieves(first_seed: int, count: int) -> void:
	var latest := Campaign.VESPER_THIEVES_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var stolen := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].belfry_arrivals += int(played.boss_entries.size() >= 2)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 3:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[2]
					outcomes.append(played)
				# The first two acts are identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 2) == outcomes[1].boss_entries.slice(0, 2)
				for room in outcomes[1].fight_samples:
					var thieves: Dictionary = outcomes[1].fight_samples[room]
					if thieves.options.encounter != Campaign.VESPER_THIEVES:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["hollow_watch", "hollow_procession"] \
							or original.options.merged({"encounter": Campaign.VESPER_THIEVES}, true) != thieves.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "thieves": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.thieves[key] = result.thieves.get(key, 0) + int(thieves[key])
					stolen += int(thieves.get("pilfered", 0))
					if not thieves.first_kill.is_empty():
						first_kills[thieves.first_kill] = first_kills.get(thieves.first_kill, 0) + 1
					if not original.defeat and not thieves.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == thieves.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Vesper Thieves comparison replays and restores every terminal run" % oath, exact)
		_check("%s Vesper Thieves comparison matches earlier acts, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and not fights.is_empty() and shared_rewards > 0)
		print("Vesper Thieves %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "pilfered": stolen, "shared_rewards": shared_rewards})])

func _report_knell_echoes(first_seed: int, count: int) -> void:
	var latest := Campaign.KNELL_ECHOES_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"belfry_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].belfry_arrivals += int(played.boss_entries.size() >= 2)
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 3:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[2]
					outcomes.append(played)
				# The first two acts are identical between versions.
				matched_entry = matched_entry and outcomes[0].boss_entries.slice(0, 2) == outcomes[1].boss_entries.slice(0, 2)
				for room in outcomes[1].fight_samples:
					var echoes: Dictionary = outcomes[1].fight_samples[room]
					if echoes.options.encounter != Campaign.KNELL_ECHOES:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["hollow_watch", "hollow_procession"] \
							or original.options.merged({"encounter": Campaign.KNELL_ECHOES}, true) != echoes.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "echoes": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.echoes[key] = result.echoes.get(key, 0) + int(echoes[key])
					if not echoes.first_kill.is_empty():
						first_kills[echoes.first_kill] = first_kills.get(echoes.first_kill, 0) + 1
					if not original.defeat and not echoes.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == echoes.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Knell Echoes comparison replays and restores every terminal run" % oath, exact)
		_check("%s Knell Echoes comparison matches earlier acts, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and fights.size() == 2 and shared_rewards > 0)
		print("Knell Echoes %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_slagwright(first_seed: int, count: int) -> void:
	var latest := Campaign.SLAGWRIGHT_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{}, {}]
		var pairs := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 1,
				"track_fights": true, "track_fight_act": 1, "track_kilnward_entry": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].kilnward_arrivals += int(not played.kilnward_entry.is_empty())
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[1]
					outcomes.append(played)
				matched_entry = matched_entry and outcomes[0].kilnward_entry == outcomes[1].kilnward_entry
				for room in outcomes[1].fight_samples:
					var wright: Dictionary = outcomes[1].fight_samples[room]
					if wright.options.encounter != Campaign.SLAGWRIGHT:
						continue
					var deacon: Dictionary = outcomes[0].fight_samples.get(room, {})
					if deacon.is_empty() or deacon.options.encounter != "kiln_elite" \
							or deacon.options.merged({"encounter": Campaign.SLAGWRIGHT}, true) != wright.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [deacon, wright]
					for variant in 2:
						for key in ["turns", "hp_lost", "potions_used", "defeat"]:
							elite[variant][key] = elite[variant].get(key, 0) + int(matched[variant][key])
					if not deacon.defeat and not wright.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and deacon.reward == wright.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Slagwright comparison replays and restores every terminal run" % oath, exact)
		_check("%s Slagwright comparison matches Kilnward entry, first substitutions and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Slagwright %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "deacon": elite[0], "slagwright": elite[1],
				"shared_rewards": shared_rewards})])

func _report_casting_crew(first_seed: int, count: int) -> void:
	var latest := Campaign.CASTING_CREW_VERSION
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0},
			{"kilnward_arrivals": 0, "clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var fights := {}
		var first_kills := {}
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		var shared_rewards := 0
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "track_fights": true, "track_fight_act": 1, "track_kilnward_entry": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in 2:
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, latest - 1 + variant, config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].kilnward_arrivals += int(not played.kilnward_entry.is_empty())
					acts[variant].clears += int(run.state.result == "victory")
					if played.boss_entries.size() == 2:
						acts[variant].boss_arrivals += 1
						acts[variant].boss_hp += played.boss_entries[1]
					outcomes.append(played)
				matched_entry = matched_entry and outcomes[0].kilnward_entry == outcomes[1].kilnward_entry
				for room in outcomes[1].fight_samples:
					var crew: Dictionary = outcomes[1].fight_samples[room]
					if crew.options.encounter != Campaign.CASTING_CREW:
						continue
					var original: Dictionary = outcomes[0].fight_samples.get(room, {})
					if original.is_empty() or original.options.encounter not in ["kiln_sentries", "kiln_choir"] \
							or original.options.merged({"encounter": Campaign.CASTING_CREW}, true) != crew.options:
						matched_entry = false
						break
					var id: String = original.options.encounter
					if not fights.has(id):
						fights[id] = {"pairs": 0, "original": {}, "crew": {}}
					var result: Dictionary = fights[id]
					result.pairs += 1
					for key in ["turns", "hp_lost", "enemies_killed", "potions_used", "defeat"]:
						result.original[key] = result.original.get(key, 0) + int(original[key])
						result.crew[key] = result.crew.get(key, 0) + int(crew[key])
					if not crew.first_kill.is_empty():
						first_kills[crew.first_kill] = first_kills.get(crew.first_kill, 0) + 1
					if not original.defeat and not crew.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and original.reward == crew.reward
					# A substitution changes the entry conditions of any later fight.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Casting Crew comparison replays and restores every terminal run" % oath, exact)
		_check("%s Casting Crew comparison matches Kilnward entry, first substitutions and reward offers" % oath,
			matched_entry and matched_rewards and fights.size() == 2 and shared_rewards > 0)
		print("Casting Crew %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "matches": fights, "first_kills": first_kills, "shared_rewards": shared_rewards})])

func _report_belfry_watchman(first_seed: int, count: int) -> void:
	var versions := [Campaign.BELFRY_WATCHMAN_VERSION - 1, Campaign.BELFRY_WATCHMAN_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 2, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.BELFRY_WATCHMAN:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["hollow_elite", Campaign.HUSH_ABBESS, Campaign.TOWER_CLOCK, Campaign.SILENT_VERGER] \
							or sexton.options.merged({"encounter": Campaign.BELFRY_WATCHMAN}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Belfry Watchman comparison replays and restores every run" % oath, exact)
		_check("%s Belfry Watchman compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Belfry Watchman %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "watchman": elite[1], "shared_rewards": shared_rewards})])

func _report_silent_verger(first_seed: int, count: int) -> void:
	var versions := [Campaign.SILENT_VERGER_VERSION - 1, Campaign.SILENT_VERGER_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 2, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.SILENT_VERGER:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["hollow_elite", Campaign.HUSH_ABBESS, Campaign.TOWER_CLOCK] \
							or sexton.options.merged({"encounter": Campaign.SILENT_VERGER}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Silent Verger comparison replays and restores every run" % oath, exact)
		_check("%s Silent Verger compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Silent Verger %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "verger": elite[1], "shared_rewards": shared_rewards})])

func _report_tower_clock(first_seed: int, count: int) -> void:
	var versions := [Campaign.TOWER_CLOCK_VERSION - 1, Campaign.TOWER_CLOCK_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 2, "track_fights": true, "track_fight_act": 2}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.TOWER_CLOCK:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["hollow_elite", Campaign.HUSH_ABBESS] \
							or sexton.options.merged({"encounter": Campaign.TOWER_CLOCK}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Tower Clock comparison replays and restores every run" % oath, exact)
		_check("%s Tower Clock compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Tower Clock %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "clock": elite[1], "shared_rewards": shared_rewards})])

func _report_kiln_colossus(first_seed: int, count: int) -> void:
	var versions := [Campaign.KILN_COLOSSUS_VERSION - 1, Campaign.KILN_COLOSSUS_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 1, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.KILN_COLOSSUS:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["kiln_elite", Campaign.SLAGWRIGHT, Campaign.BELLOWS_TWINS, Campaign.REFLUX_SMELTER] \
							or sexton.options.merged({"encounter": Campaign.KILN_COLOSSUS}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Kiln Colossus comparison replays and restores every run" % oath, exact)
		_check("%s Kiln Colossus compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Kiln Colossus %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "colossus": elite[1], "shared_rewards": shared_rewards})])

func _report_reflux_smelter(first_seed: int, count: int) -> void:
	var versions := [Campaign.REFLUX_SMELTER_VERSION - 1, Campaign.REFLUX_SMELTER_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 1, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.REFLUX_SMELTER:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["kiln_elite", Campaign.SLAGWRIGHT, Campaign.BELLOWS_TWINS] \
							or sexton.options.merged({"encounter": Campaign.REFLUX_SMELTER}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Reflux Smelter comparison replays and restores every run" % oath, exact)
		_check("%s Reflux Smelter compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Reflux Smelter %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "smelter": elite[1], "shared_rewards": shared_rewards})])

func _report_bellows_twins(first_seed: int, count: int) -> void:
	var versions := [Campaign.BELLOWS_TWINS_VERSION - 1, Campaign.BELLOWS_TWINS_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "route_preference_act": 1, "track_fights": true, "track_fight_act": 1}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 2, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.BELLOWS_TWINS:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["kiln_elite", Campaign.SLAGWRIGHT] \
							or sexton.options.merged({"encounter": Campaign.BELLOWS_TWINS}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Bellows Twins comparison replays and restores every run" % oath, exact)
		_check("%s Bellows Twins compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Bellows Twins %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "twins": elite[1], "shared_rewards": shared_rewards})])

func _report_drowned_anchorite(first_seed: int, count: int) -> void:
	var versions := [Campaign.DROWNED_ANCHORITE_VERSION - 1, Campaign.DROWNED_ANCHORITE_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "track_fights": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.DROWNED_ANCHORITE:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["sexton", Campaign.LOCKWARDEN, Campaign.WRECK_CREW, Campaign.BARNACLE_HULK] \
							or sexton.options.merged({"encounter": Campaign.DROWNED_ANCHORITE}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Drowned Anchorite comparison replays and restores every run" % oath, exact)
		_check("%s Drowned Anchorite compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Drowned Anchorite %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "anchorite": elite[1], "shared_rewards": shared_rewards})])

func _report_barnacle_hulk(first_seed: int, count: int) -> void:
	var versions := [Campaign.BARNACLE_HULK_VERSION - 1, Campaign.BARNACLE_HULK_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "track_fights": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.BARNACLE_HULK:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["sexton", Campaign.LOCKWARDEN, Campaign.WRECK_CREW] \
							or sexton.options.merged({"encounter": Campaign.BARNACLE_HULK}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Barnacle Hulk comparison replays and restores every run" % oath, exact)
		_check("%s Barnacle Hulk compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Barnacle Hulk %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "hulk": elite[1], "shared_rewards": shared_rewards})])

func _report_wreck_crew(first_seed: int, count: int) -> void:
	var versions := [Campaign.WRECK_CREW_VERSION - 1, Campaign.WRECK_CREW_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "track_fights": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.WRECK_CREW:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or not sexton.options.encounter in ["sexton", Campaign.LOCKWARDEN] \
							or sexton.options.merged({"encounter": Campaign.WRECK_CREW}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Wreck Crew comparison replays and restores every run" % oath, exact)
		_check("%s Wreck Crew compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Wreck Crew %s %d–%d: %s" % [oath, first_seed, first_seed + count - 1,
			JSON.stringify({"acts": acts, "pairs": pairs, "original": elite[0], "crew": elite[1], "shared_rewards": shared_rewards})])

func _report_lockwarden(first_seed: int, count: int) -> void:
	var versions := [Campaign.LOCKWARDEN_VERSION - 1, Campaign.LOCKWARDEN_VERSION]
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		var acts := [{"clears": 0, "boss_arrivals": 0, "boss_hp": 0}, {"clears": 0, "boss_arrivals": 0, "boss_hp": 0}]
		var elite := [{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0},
			{"turns": 0, "hp_lost": 0, "defeats": 0, "potions_used": 0}]
		var pairs := 0
		var shared_rewards := 0
		var reward_gold := 0
		var reward_relics := 0
		var exact := true
		var matched_entry := true
		var matched_rewards := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true,
				"repeat_shop_purchases": true, "route_preference": "elite", "track_fights": true}
			for seed in range(first_seed, first_seed + count):
				var outcomes := []
				for variant in range(versions.size()):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, versions[variant], config)
					var run: RefCounted = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					acts[variant].clears += int(run.state.result == "victory")
					acts[variant].boss_arrivals += int(played.boss_entry_hp >= 0)
					acts[variant].boss_hp += maxi(0, played.boss_entry_hp)
					outcomes.append(played.fight_samples)
				for room in outcomes[1]:
					var warden: Dictionary = outcomes[1][room]
					if warden.options.encounter != Campaign.LOCKWARDEN:
						continue
					var sexton: Dictionary = outcomes[0].get(room, {})
					if sexton.is_empty() or sexton.options.encounter != "sexton" \
							or sexton.options.merged({"encounter": Campaign.LOCKWARDEN}, true) != warden.options:
						matched_entry = false
						break
					pairs += 1
					var matched := [sexton, warden]
					for variant in range(matched.size()):
						var sample: Dictionary = matched[variant]
						for key in ["turns", "hp_lost", "potions_used"]:
							elite[variant][key] += sample[key]
						elite[variant].defeats += int(sample.defeat)
					if not sexton.defeat and not warden.defeat:
						shared_rewards += 1
						matched_rewards = matched_rewards and sexton.reward == warden.reward
						reward_gold += warden.reward.gold_gained
						reward_relics += int(warden.reward.relic_gained != null)
					# Later fights may start with different HP or inventory after this encounter.
					break
		var oath: String = Campaign.oath(difficulty).name
		_check("%s Lockwarden comparison replays and restores every run" % oath, exact)
		_check("%s compares the first substitution with identical entry state and elite rewards" % oath,
			matched_entry and matched_rewards and pairs > 0 and shared_rewards > 0)
		print("Lockwarden %s %d–%d: acts %s, pairs %d, elites %s, shared rewards %d, gold %d, relics %d" % [
			oath, first_seed, first_seed + count - 1, acts, pairs, elite, shared_rewards, reward_gold, reward_relics])

func _report_tideglass_patrol(first_seed: int, count: int) -> void:
	var new_version := Campaign.TIDEGLASS_PATROL_VERSION
	var ordinary := ["corroded", "rookery", "bell_escort", Campaign.TIDEGLASS_PATROL]
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true, "repeat_shop_purchases": true}
		for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
			for version in [new_version - 1, new_version]:
				var totals := {"wins": 0, "boss_arrivals": 0, "boss_entry_hp": 0, "ordinary_fights": 0,
					"ordinary_turns": 0, "net_hp_lost": 0, "patrol_fights": 0, "patrol_turns": 0,
					"patrol_hp_lost": 0, "patrol_deaths": 0}
				var exact := true
				for seed in range(first_seed, first_seed + count):
					var played := _run_visible_act(seed, [], false, false, 1, difficulty, false, version, config)
					var run = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					totals.wins += int(run.state.result == "victory")
					if played.boss_entry_hp >= 0:
						totals.boss_arrivals += 1
						totals.boss_entry_hp += played.boss_entry_hp
					for id in ordinary:
						var loss: Array = played.losses.get(id, [0, 0, 0])
						var turns: int = played.encounter_turns.get(id, 0)
						totals.ordinary_fights += loss[0]
						totals.net_hp_lost += loss[1]
						totals.ordinary_turns += turns
						if id == Campaign.TIDEGLASS_PATROL:
							totals.patrol_fights += loss[0]
							totals.patrol_hp_lost += loss[1]
							totals.patrol_deaths += loss[2]
							totals.patrol_turns += turns
				var label := "%s v%d %s %d–%d" % [Characters.profile(character).label, version,
					Campaign.oath(difficulty).name, first_seed, first_seed + count - 1]
				_check(label + " legal and exactly restorable with versioned patrols", exact
					and (totals.patrol_fights > 0) == (version == new_version))
				print(label, ": ", totals)

func _report_apothecary(first_seed: int, count: int, current := Content.APOTHECARY_VERSION) -> void:
	var definitions := Content.potions()
	var added := definitions.keys().filter(func(id): return definitions[id].get("introduced_in", 0) == current)
	var totals := {}
	for id in added:
		totals[id] = [0, 0, 0, 0, 0, 0]
	var replacements := 0
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true,
			"repeat_shop_purchases": true, "watch_potions": added}
		for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
			for version in [current - 1, current]:
				var wins := 0
				var arrivals := 0
				var used := 0
				var exact := true
				for seed in range(first_seed, first_seed + count):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
					var run = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					wins += int(run.state.result == "victory")
					arrivals += int(played.boss_entries.size() == Campaign.ACTS.size())
					replacements += played.potion_replacements
					for id in added:
						var sample: Array = played.potion_samples[id]
						if version == current:
							for column in range(sample.size()):
								totals[id][column] += sample[column]
							used += sample[5]
						else:
							exact = exact and sample == [0, 0, 0, 0, 0, 0]
				var label := "%s v%d %s" % [Characters.profile(character).label, version, Campaign.oath(difficulty).name]
				_check(label + " legal and exactly restorable with the correct potion pool", exact and (used > 0) == (version == current))
				print(label, ": ", wins, "/", count, " clears, ", arrivals, " final boss arrivals, ", used, " new potions used")
	for id in added:
		# Matched samples replay the same seeds for every character, so one potion can miss every drop by chance.
		_check(id + " offered as a drop or stock and used in matched runs", totals[id][0] + totals[id][2] > 0
			and totals[id][3] + totals[id][1] > 0 and totals[id][5] > 0)
	print("Apothecary drop offers/claims, shop offers/buys, carried slots/uses: ", totals)
	print("Potion reward replacements: ", replacements)

func _report_guild_relics(first_seed: int, count: int, current := Content.GUILD_RELICS_VERSION) -> void:
	var definitions := Content.relics()
	var added := definitions.keys().filter(func(id): return definitions[id].get("introduced_in", 0) == current)
	var totals := {}
	for id in added:
		totals[id] = [0, 0, 0, 0, 0]
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true,
			"repeat_shop_purchases": true, "watch_relics": added}
		for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
			for version in [current - 1, current]:
				var wins := 0
				var arrivals := 0
				var held := 0
				var exact := true
				for seed in range(first_seed, first_seed + count):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
					var run = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					wins += int(run.state.result == "victory")
					arrivals += int(played.boss_entries.size() == Campaign.ACTS.size())
					for id in added:
						held += int(run.state.relics.has(id))
						if version == current:
							for column in range(4):
								totals[id][column] += played.relic_samples[id][column]
							# Campaign relics never fire in combat; the run counts their payouts instead.
							totals[id][3] += run.state.get("relicGains", {}).get(id, 0)
							totals[id][4] += int(run.state.relics.has(id))
						else:
							exact = exact and played.relic_samples[id] == [0, 0, 0, 0]
				var label := "%s v%d %s" % [Characters.profile(character).label, version, Campaign.oath(difficulty).name]
				# Legality, exact replay and old pools never seeing new relics are hard gates. Whether one
				# 24-campaign group happens to pick up a new relic is luck and is only reported.
				_check(label + " legal and exactly restorable with the correct relic pool", exact and (version == current or held == 0))
				if version == current and held == 0:
					print("Note: %s picked up no new relic." % label)
				print(label, ": ", wins, "/", count, " clears, ", arrivals, " final boss arrivals, ", held, " new relics acquired")
	# With 60+ relics, any one relic reaches a merchant shelf only a few times in 192 campaigns, so
	# shop stock is reported rather than required; acquisition and triggering still are.
	for id in added:
		_check(id + " acquired and triggered in matched runs", totals[id][3] > 0 and totals[id][4] > 0)
		if totals[id][0] == 0 and not definitions[id].get("bargain", false):
			print("Note: no merchant stocked %s in this sample." % id)
	_check("merchants stocked at least one new relic in matched runs", current == Content.BARGAIN_RELICS_VERSION or added.any(func(id): return totals[id][0] > 0))
	print("v%d relics shop offers/buys, fights carried/triggered, campaigns acquired: " % current, totals)

func _report_card_pool(character: String, current: int, first_seed: int, count: int) -> void:
	var config := {"character": character, "tactical": true, "adaptive": true,
		"repeat_shop_purchases": true, "track_drafts": true, "track_markets": true}
	var definitions := Content.cards()
	var added := definitions.keys().filter(func(id): return definitions[id].get("introduced_in", 0) == current)
	for difficulty in [0, Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1]:
		for version in [current - 1, current]:
			var counts := {"wins": 0, "arrivals": 0, "entry_hp": 0, "deck_total": 0, "card_buys": 0,
				"drafted": 0, "offered_new": 0, "drafted_new": 0, "stocked_new": 0, "bought_new": 0, "death_acts": [0, 0, 0]}
			var samples := {}
			for id in added:
				samples[id] = [0, 0, 0, 0]
			var exact := true
			for seed in range(first_seed, first_seed + count):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var restored := Snapshot.restore(Snapshot.take(run))
				exact = exact and played.actions_ok and played.replays_ok and restored.ok \
					and restored.run.state == run.state and restored.run.journal == run.journal
				counts.deck_total += run.state.deck.size()
				counts.card_buys += played.purchases
				if played.boss_entries.size() == Campaign.ACTS.size():
					counts.arrivals += 1
					counts.entry_hp += played.boss_entries[-1]
				if run.state.result == "victory":
					counts.wins += 1
				elif run.state.result == "defeat":
					counts.death_acts[run.state.act] += 1
				else:
					exact = false
				for draft in played.drafts:
					counts.drafted += int(draft.pick != "skip")
					for id in draft.offers:
						if samples.has(id):
							samples[id][0] += 1
							samples[id][1] += int(draft.pick == id)
							counts.offered_new += 1
							counts.drafted_new += int(draft.pick == id)
				for shop in played.market_drafts:
					for id in shop.offers:
						if samples.has(id):
							samples[id][2] += 1
							samples[id][3] += int(id in shop.picks)
							counts.stocked_new += 1
							counts.bought_new += int(id in shop.picks)
			var label := "%s v%d %s %d–%d" % [Characters.profile(character).label, version,
				Campaign.oath(difficulty).name, first_seed, first_seed + count - 1]
			_check(label + " legal and exactly restorable", exact and (counts.offered_new > 0) == (version == current and not added.is_empty())
				and (version == current or counts.stocked_new == 0))
			print(label, ": ", counts)
			if version == current:
				print(label, " reward offers/drafts, merchant offers/buys: ", samples)

func _report_neutral_pool(expansion: String, current: int, first_seed: int, count: int, watch := []) -> void:
	var definitions := Content.cards()
	var neutral := definitions.keys().filter(func(id): return definitions[id].get("character") == Characters.NEUTRAL)
	var card_counts := {}
	var observed := {}
	for version in [current - 1, current]:
		observed[version] = {}
		for id in watch:
			observed[version][id] = [0, 0, 0, 0]
	for id in neutral:
		if definitions[id].introduced_in == current:
			card_counts[id] = [0, 0, 0, 0]
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true,
			"repeat_shop_purchases": true, "track_drafts": true, "track_markets": true}
		for difficulty in [0, Campaign.oath_count(Run.VERSION) - 1]:
			var results := {}
			for version in [current - 1, current]:
				var counts := {"wins": 0, "arrivals": 0, "reward_offers": 0, "drafts": 0, "shop_offers": 0, "buys": 0,
					"new_offers": 0, "new_drafts": 0, "new_buys": 0, "class_drafts": 0, "class_buys": 0}
				var exact := true
				for seed in range(first_seed, first_seed + count):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
					var run = played.run
					var restored := Snapshot.restore(Snapshot.take(run))
					exact = exact and played.actions_ok and played.replays_ok and restored.ok \
						and restored.run.state == run.state and restored.run.journal == run.journal \
						and run.state.result in ["victory", "defeat"]
					counts.wins += int(run.state.result == "victory")
					counts.arrivals += int(played.boss_entries.size() == Campaign.ACTS.size())
					for draft in played.drafts:
						counts.class_drafts += int(draft.pick != "skip" and draft.pick not in neutral)
						for id in draft.offers:
							if id not in neutral:
								continue
							counts.reward_offers += 1
							counts.drafts += int(draft.pick == id)
							if card_counts.has(id):
								card_counts[id][0] += 1
								card_counts[id][1] += int(draft.pick == id)
								counts.new_offers += 1
								counts.new_drafts += int(draft.pick == id)
							if id in watch:
								observed[version][id][0] += 1
								observed[version][id][1] += int(draft.pick == id)
					for shop in played.market_drafts:
						counts.class_buys += shop.picks.filter(func(id): return id not in neutral).size()
						for id in shop.offers:
							if id not in neutral:
								continue
							counts.shop_offers += 1
							counts.buys += int(id in shop.picks)
							if card_counts.has(id):
								card_counts[id][2] += 1
								card_counts[id][3] += int(id in shop.picks)
								counts.new_offers += 1
								counts.new_buys += int(id in shop.picks)
							if id in watch:
								observed[version][id][2] += 1
								observed[version][id][3] += int(id in shop.picks)
				var label := "%s %s v%d, %d–%d" % [Characters.profile(character).label,
					Campaign.oath(difficulty).name, version, first_seed, first_seed + count - 1]
				var with_new_cards: bool = counts.new_offers > 0
				_check(label + " completes, replays, restores and uses only versioned offers",
					exact and with_new_cards == (version == current))
				results[version] = counts
			print("%s %s %s %d–%d: %s" % [expansion, Characters.profile(character).label, Campaign.oath(difficulty).name,
				first_seed, first_seed + count - 1, results])
	print("%s %d–%d added-card reward offers/drafts and merchant offers/buys: %s" % [expansion, first_seed, first_seed + count - 1, card_counts])
	if not watch.is_empty():
		print("%s %d–%d tracked existing neutral cards (elite offers/drafts, shop offers/buys): %s" % [
			expansion, first_seed, first_seed + count - 1, observed])

func _verify_mothbinder_trial(version := Characters.MOTHBINDER_VERSION, seed := 401, difficulty := 0) -> void:
	var expanded := version >= Characters.MOTHBINDER_REWARDS_VERSION
	var config := {"character": Characters.MOTHBINDER, "tactical": true, "adaptive": true, "stop_at_trial": true,
		"repeat_shop_purchases": expanded}
	var reached := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
	var run = reached.run
	var entered: bool = reached.actions_ok and reached.replays_ok and run.choose_trial(true).ok
	_check("the Mothbinder's ordinary starter reaches the optional trial", entered and run.character_id() == Characters.MOTHBINDER)
	if entered:
		var rules := Rules.new()
		var options: Dictionary = run.combat_options()
		var combat := rules.start(options)
		var finished: bool = _play_visible_combat(rules, combat, false, true)
		if expanded:
			var prefix: Array = combat.commands.slice(0, 2)
			var active := Snapshot.restore(Snapshot.take(run, prefix))
			_check("the expanded Underworks deck has Briar Piercer and restores active combat exactly",
				options.deck.any(func(entry): return run._card_id(entry) == "mothBriarPiercer")
				and active.ok and active.combat == rules.replay(options, prefix) and active.run.state == run.state)
		finished = finished and run.finish_combat(combat).ok
		var restored := Snapshot.restore(Snapshot.take(run))
		_check("the Mothbinder wins and restores Underworks field for field", finished
			and rules.replay(options, combat.commands) == combat and restored.ok
			and restored.run.state == run.state and run.state.trial_result == "victory")
		print("Mothbinder %s Underworks seed %d: %s at %d HP." % [
			Campaign.oath(difficulty).name, seed, run.state.trial_result, run.state.hp])

func _report_mothbinder_starters(first_seed: int, oaths: Array) -> void:
	var config := {"character": Characters.MOTHBINDER, "tactical": true, "adaptive": true}
	for difficulty in oaths:
		for version in [Characters.MOTHBINDER_VERSION, Run.TIDEWORKS_STARTER_VERSION]:
			var wins := 0
			var boss_arrivals := 0
			var boss_defeats := 0
			var boss_entry_hp := 0
			var interruptions := 0
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var restored := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and restored.ok \
					and restored.run.state == run.state and run.state.result in ["victory", "defeat"]
				wins += int(run.state.result == "victory")
				if not played.boss_entries.is_empty():
					boss_arrivals += 1
					boss_entry_hp += played.boss_entries[0]
					interruptions += played.carillon_interruptions
				boss_defeats += int(run.state.result == "defeat" and run.state.encounter == "carillon_trial")
			var label := "%s v%d, %d–%d" % [Campaign.oath(difficulty).name, version, first_seed, first_seed + 47]
			_check("Mothbinder starter %s runs complete and replay exactly" % label, clean)
			print("Mothbinder %s: %d/48 campaign wins, %d/%d Carillon wins, %.1f entry HP, %d interruptions." % [
				label, wins, boss_arrivals - boss_defeats, boss_arrivals,
				float(boss_entry_hp) / maxi(1, boss_arrivals), interruptions])

func _report_mothbinder_opening() -> void:
	var rules := Rules.new()
	for encounter in ["rookery", "bell_escort"]:
		for revised in [false, true]:
			var wins := 0
			var remaining_hp := 0
			var follows := 0
			var clean := true
			for seed in range(600, 648):
				var options := {"seed": seed, "encounter": encounter, "character": Characters.MOTHBINDER,
					"deck": Content.starting_deck(Characters.MOTHBINDER, revised), "enemyAttackBonus": 1,
					"hp": 62 if encounter == "rookery" else 50, "maxHp": 62, "relics": ["spindleCharm"]}
				var combat := rules.start(options)
				if not _play_visible_combat(rules, combat, false, true) or rules.replay(options, combat.commands) != combat:
					clean = false
					continue
				wins += int(combat.result == "victory")
				remaining_hp += combat.player.hp
				follows += combat.events.filter(func(event): return event.kind == "follow").size()
			_check("Mothbinder opening probe %s, revised %s replays each fight" % [encounter, revised], clean)
			print("Mothbinder %s revised %s, 600–647: %d/48 wins, %.1f mean exit HP, %d Follow activations." % [
				encounter, revised, wins, float(remaining_hp) / 48.0, follows])

func _report_starreader_decks() -> void:
	var rules := Rules.new()
	for key in ["daybreak", "stillwater"]:
		var wins := 0
		var breaks := 0
		var unsealed := 0
		var block := 0
		var clean := true
		for seed in range(42, 50):
			var options := {"seed": seed, "encounter": "carillon_trial", "character": Characters.STARREADER,
				"deck": Content.deck_presets()[key], "relics": ["dawnCompass"], "potions": ["sparkVial"]}
			var combat := rules.start(options)
			clean = clean and _play_visible_combat(rules, combat, false, true) and rules.replay(options, combat.commands) == combat
			wins += int(combat.result == "victory")
			for event in combat.events:
				breaks += int(event.kind == "guard_break")
				unsealed += int(event.kind == "omen_resolve" and event.unsealed)
				if event.kind == "block" and event.actor == combat.player.name:
					block += event.amount
		_check("Starreader %s defeats the Carillon and replays exactly" % key, clean and wins > 0)
		print("Starreader %s, 42–49: %d/8 wins, %d guard breaks, %d early releases, %d total Block." % [
			key, wins, breaks, unsealed, block])

func _report_starreader_campaign(first_seed: int) -> void:
	var config := {"character": Characters.STARREADER, "tactical": true, "adaptive": true}
	for difficulty in [0, 2]:
		var wins := 0
		var defeats := [0, 0, 0]
		var first_win := -1
		var clean := true
		for seed in range(first_seed, first_seed + 24):
			var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, Characters.STARREADER_VERSION, config)
			var run = played.run
			var saved := Snapshot.restore(Snapshot.take(run))
			clean = clean and played.actions_ok and played.replays_ok and saved.ok \
				and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
			if run.state.result == "victory":
				wins += 1
				if first_win < 0:
					first_win = seed
			elif run.state.result == "defeat":
				defeats[run.state.act] += 1
		var label := "%s, %d–%d" % [Campaign.oath(difficulty).name, first_seed, first_seed + 23]
		_check("Starreader %s runs end legally and restore exactly" % label, clean)
		print("Starreader %s: %d/24 wins, defeats by act %s, first winning seed %d." % [
			label, wins, defeats, first_win])

func _report_starreader_starter(first_seed: int, oaths: Array) -> void:
	var config := {"character": Characters.STARREADER, "tactical": true, "adaptive": true}
	for difficulty in oaths:
		for version in [Characters.STARREADER_VERSION, Run.RINGFALL_STARTER_VERSION]:
			var wins := 0
			var defeats := [0, 0, 0]
			var carillon_arrivals := 0
			var carillon_defeats := 0
			var carillon_entry_hp := 0
			var group_fights := 0
			var group_loss := 0
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var restored := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and restored.ok \
					and restored.run.state == run.state and run.state.result in ["victory", "defeat"]
				if run.state.result == "victory":
					wins += 1
				elif run.state.result == "defeat":
					defeats[run.state.act] += 1
				if not played.boss_entries.is_empty():
					carillon_arrivals += 1
					carillon_entry_hp += played.boss_entries[0]
				var loss: Array = played.losses.get("carillon_trial", [0, 0, 0])
				carillon_defeats += loss[2]
				for encounter in ["rookery", "bell_escort"]:
					loss = played.losses.get(encounter, [0, 0, 0])
					group_fights += loss[0]
					group_loss += loss[1]
			var label := "%s v%d, %d–%d" % [Campaign.oath(difficulty).name, version, first_seed, first_seed + 47]
			_check("Starreader starter %s runs complete and replay exactly" % label, clean)
			print("Starreader %s: %d/48 wins, defeats by act %s, %d/%d Carillon wins, %.1f entry HP, %.2f HP lost over %d group fights." % [
				label, wins, defeats, carillon_arrivals - carillon_defeats, carillon_arrivals,
				float(carillon_entry_hp) / maxi(1, carillon_arrivals), float(group_loss) / maxi(1, group_fights), group_fights])

func _report_starreader_meridian(first_seed: int, oaths: Array) -> void:
	var config := {"character": Characters.STARREADER, "tactical": true, "adaptive": true}
	var definitions := Content.cards()
	for difficulty in oaths:
		for version in [Run.RINGFALL_STARTER_VERSION, Characters.MERIDIAN_REWARDS_VERSION]:
			var wins := 0
			var defeats := [0, 0, 0]
			var crown_arrivals := 0
			var crown_hp := 0
			var drafted := {}
			var clean := true
			for seed in range(first_seed, first_seed + 48):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
				var run = played.run
				var saved := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and saved.ok \
					and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
				wins += int(run.state.result == "victory")
				if run.state.result == "defeat":
					defeats[run.state.act] += 1
				if played.boss_entries.size() != Campaign.ACTS.size():
					continue
				crown_arrivals += 1
				crown_hp += played.boss_entries[-1]
				for entry in run.state.deck:
					var id: String = entry if entry is String else entry.card
					if definitions[id].get("introduced_in", 0) == Characters.MERIDIAN_REWARDS_VERSION:
						drafted[id] = drafted.get(id, 0) + 1
			var label := "%s v%d, %d–%d" % [Campaign.oath(difficulty).name, version, first_seed, first_seed + 47]
			_check("Starreader reward pool %s completes and restores exactly" % label, clean)
			print("Starreader %s: %d/48 wins, %d Crown arrivals at %.1f HP, defeats by act %s. Drafted Crown cards %s." % [
				label, wins, crown_arrivals, float(crown_hp) / maxi(1, crown_arrivals), defeats, drafted])

# A seeded pending room lets the edge checks set exact resource boundaries.
# Pinned to version 110 so these fixed rooms keep rolling the events they were written for.
func _event_fixture(seed: int, room_id: String, changes := {}, difficulty := 0) -> RefCounted:
	var run := Run.new(seed, [], 3, difficulty, Characters.ANNEALING_REWARDS_VERSION)
	run.state.merge(changes, true)
	run.state.phase = "event"
	run.state.current = room_id
	run.state.offers = run._event_offers(run._rooms[room_id])
	return run

func _event_choice(run: RefCounted, id: String) -> Dictionary:
	for choice in run.state.offers.get("choices", []):
		if choice.id == id:
			return choice
	return {}

func _verify_tideworks_events() -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var sieve := _event_fixture(42, "f2-l1", {"deck": ["bellHammer", hammer, "closeShutters"], "gold": 30})
	var before: Dictionary = sieve.state.duplicate(true)
	_check("Silt Sieve rejects wrong actions, nonselection indices, missing and invalid deck slots atomically",
		sieve.state.offers.event_id == "silt_sieve" and _event_choice(sieve, "sift").indices == [0, 1, 2]
		and not sieve.choose_event("gold").ok and not sieve.choose_event("salvage", 0).ok
		and not sieve.choose_event("sift").ok and not sieve.choose_event("sift", 3).ok
		and sieve.state == before and sieve.journal.is_empty())
	_check("Sift removes the exact upgraded copy and charges only after valid selection",
		sieve.choose_event("sift", 1).ok and sieve.state.deck == ["bellHammer", "closeShutters"]
		and sieve.state.gold == 0 and sieve.state.removals == 0 and sieve.state.roomsCleared == 1
		and sieve.journal.back() == {"kind": "event", "args": ["sift", 1]} and not sieve.choose_event("salvage").ok)
	var one_card := _event_fixture(42, "f2-l1", {"deck": ["bellHammer"]})
	_check("Sift cannot remove the last card", not _event_choice(one_card, "sift").available
		and not one_card.choose_event("sift", 0).ok and one_card.state.deck == ["bellHammer"])
	var salvage := _event_fixture(42, "f2-l1", {"gold": 29})
	var curse := CampaignEvents.SILT_KNOT
	_check("Silt salvage gives 25 gold and a permanent Unplayable Curse outside the draft pool",
		not _event_choice(salvage, "sift").available and salvage.choose_event("salvage").ok
		and salvage.state.gold == 54 and salvage.state.deck.back() == curse
		and salvage.journal.back().args == ["salvage"] and curse not in salvage._draftable_cards(Characters.NEUTRAL))
	var rules := Rules.new()
	var cursed: Dictionary = rules.start({"seed": 7, "encounter": "corroded", "character": Characters.MOTHBINDER,
		"deck": [curse, Content.starting_deck(Characters.MOTHBINDER)[0]]})
	var knot: Dictionary = rules.view(cursed).hand.filter(func(card): return card.card == curse)[0]
	_check("Silt Knot reaches every class's combat deck and cannot be played",
		knot.type == "curse" and knot.unplayable and not rules.dispatch(cursed, {"type": "play", "uid": knot.uid}).ok
		and cursed.energy == 3 and cursed.piles.hand.size() == 2 and cursed.commands.is_empty())

	var bench := _event_fixture(63, "f5-l1", {"hp": 7, "deck": ["closeShutters", hammer, curse]})
	_check("Bench excludes an upgraded card and a curse, then spends 6 HP for the selected upgrade",
		bench.state.offers.event_id == "floodglass_bench" and _event_choice(bench, "reforge").indices == [0]
		and not bench.choose_event("reforge", 2).ok and bench.choose_event("reforge", 0).ok
		and bench.state.hp == 1 and bench.state.deck == [{"card": "closeShutters", "upgraded": true}, hammer, curse]
		and bench.journal.back().args == ["reforge", 0])
	var quench := _event_fixture(63, "f5-l1", {"hp": 60, "gold": 18})
	_check("Bench quotes only missing HP and pays 18 gold to fill it",
		_event_choice(quench, "quench").reward.heal == 4 and quench.choose_event("quench").ok
		and quench.state.hp == 64 and quench.state.gold == 0)
	var full_health := _event_fixture(63, "f5-l1")
	var at_cost := _event_fixture(63, "f5-l1", {"hp": 6})
	_check("Bench refuses both full-health healing and a lethal HP payment",
		not _event_choice(full_health, "quench").available and not full_health.choose_event("quench").ok
		and not _event_choice(at_cost, "reforge").available and not at_cost.choose_event("reforge", 0).ok
		and at_cost.state.hp == 6 and at_cost.state.deck[0] == "bellHammer")

	var cache := _event_fixture(45, "f3-l0", {"hp": 59})
	var relic: String = _event_choice(cache, "unseal").reward.relic
	_check("Cache grants the shown unowned relic and clamps only HP above the new maximum",
		cache.state.offers.event_id == "lamplighter_cache" and relic not in cache.state.relics
		and cache.choose_event("unseal").ok and cache.state.relics == [relic]
		and cache.state.maxHp == 56 and cache.state.hp == 56 and cache.state.gold == Run.START_GOLD)
	# The fixture plays at an older version, so its pool still holds the relics retired later.
	var owned := Run.new(45, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION)._available_relics()
	var exhausted := _event_fixture(45, "f3-l0", {"relics": owned})
	_check("An exhausted relic pool disables the case without charging maximum HP",
		_event_choice(exhausted, "unseal").reward.relic == null and not _event_choice(exhausted, "unseal").available
		and not exhausted.choose_event("unseal").ok and exhausted.state.maxHp == 64)
	var belt := _event_fixture(45, "f3-l0", {"potions": ["wardglass", "sparkVial"], "gold": 24}, Campaign.ALARM_BELLS)
	var potion: String = _event_choice(belt, "buy_potion").reward.potion
	var original: Dictionary = belt.state.duplicate(true)
	_check("A full Cache belt disables buying without consuming the offer or payment",
		_event_choice(belt, "buy_potion").can_free_belt and not _event_choice(belt, "buy_potion").available
		and not belt.choose_event("buy_potion").ok and belt.state == original)
	_check("Freeing a slot refreshes the same Cache offer and enables exactly one purchase",
		belt.discard_potion(1).ok and not _event_choice(belt, "buy_potion").can_free_belt
		and _event_choice(belt, "buy_potion").available and _event_choice(belt, "buy_potion").reward.potion == potion
		and belt.choose_event("buy_potion").ok and belt.state.potions == ["wardglass", potion]
		and belt.state.gold == 0 and not belt.choose_event("unseal").ok)
	var all_declined := true
	for sample in [[42, "f2-l1"], [63, "f5-l1"], [45, "f3-l0"]]:
		var skipped := _event_fixture(sample[0], sample[1])
		var unchanged: Dictionary = skipped.state.duplicate(true)
		all_declined = all_declined and skipped.choose_event("leave").ok and skipped.state.phase == "room_done"
		for key in ["hp", "maxHp", "gold", "deck", "relics", "potions", "rng"]:
			all_declined = all_declined and skipped.state[key] == unchanged[key]
	_check("Each new event can be left without changing inventory, health, gold or reward RNG", all_declined)

	var live := Run.new(42, Content.deck_presets().pressure, 3, 0, Characters.LODESTAR_REWARDS_VERSION)
	var live_rules := Rules.new(Content.cards(live.state.version))
	var reached := false
	for room_id in _path_to_kind(live, "event"):
		if not live.enter(room_id).ok:
			break
		if live.state.phase == "event":
			reached = true
			break
		if live.state.phase == "combat":
			var battle := live_rules.start(live.combat_options())
			if not _play_visible_combat(live_rules, battle, false, true) or battle.result != "victory" \
					or not live.finish_combat(battle).ok or not live.choose_reward("skip").ok:
				break
		elif not _finish_fast(live) or not live.continue_route().ok:
			break
	_check("a real Tideworks run reaches Silt Sieve and records the selected index",
		reached and live.state.offers.get("event_id") == "silt_sieve" and live.choose_event("sift", 1).ok)
	if reached and live.state.phase == "room_done":
		var snapshot := Snapshot.take(live)
		var restored := Snapshot.restore(snapshot)
		_check("an accepted card selection restores the complete campaign state and journal",
			restored.ok and restored.run.state == live.state and restored.run.journal == live.journal)
		snapshot.decisions[-1].args = ["sift", 99]
		_check("the snapshot rejects a forged deck index", not Snapshot.restore(snapshot).ok)

func _verify_tideglass_rotation() -> void:
	var original := Run.new(63, [], 3, 0, Content.APOTHECARY_VERSION)
	var expanded := Run.new(63, [], 3, 0, Campaign.TIDEGLASS_PATROL_VERSION)
	var room: Dictionary = expanded._rooms["f3-l2"]
	var rng: int = expanded.state.rng
	_check("seed 63 admits a Patrol in its ordinary fourth-floor Tideworks lane only in v40",
		room.kind == "fight" and original._encounter(room) == "corroded"
		and expanded._encounter(room) == Campaign.TIDEGLASS_PATROL)
	var stable := true
	for slot in expanded._rooms.values():
		if slot.kind in ["fight", "elite", "boss"] and expanded._encounter(slot) != original._encounter(slot):
			stable = stable and slot.kind == "fight" and slot.floor in [3, 5]
	_check("Patrol allocation leaves the map, reward RNG, early fights, elite and boss untouched",
		stable and expanded.state.map == original.state.map and expanded.state.rng == rng and rng == original.state.rng)
	var leeches_found := 0
	var leeches_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.HUSH_ABBESS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.BRINE_LEECHES_VERSION)
		leeches_stable = leeches_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for slot in after._rooms.values():
			if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
				leeches_stable = leeches_stable and slot.kind == "fight" and slot.floor in [1, 2] \
					and after._encounter(slot) == Campaign.BRINE_LEECHES
				leeches_found += 1
	_check("Brine Leeches replace only ordinary second- and third-floor Tideworks fights from v48",
		leeches_stable and leeches_found > 0)
	var sappers_found := 0
	var sappers_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.BRINE_LEECHES_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.KILN_SAPPERS_VERSION)
		sappers_stable = sappers_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					sappers_stable = sappers_stable and act == 1 and slot.kind == "fight" and slot.floor in [1, 2] \
						and after._encounter(slot) == Campaign.KILN_SAPPERS
					sappers_found += 1
	_check("Kiln Sappers replace only ordinary second- and third-floor Kilnward fights from v49",
		sappers_stable and sappers_found > 0)
	var thieves_found := 0
	var thieves_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.KILN_SAPPERS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.VESPER_THIEVES_VERSION)
		thieves_stable = thieves_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					thieves_stable = thieves_stable and act == 2 and slot.kind == "fight" and slot.floor in [0, 2] \
						and after._encounter(slot) == Campaign.VESPER_THIEVES
					thieves_found += 1
	_check("Vesper Thieves replace only ordinary first- and third-floor Mute Belfry fights from v50",
		thieves_stable and thieves_found > 0)
	var mimics_found := 0
	var mimics_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.VESPER_THIEVES_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.MIMIC_POOL_VERSION)
		mimics_stable = mimics_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					mimics_stable = mimics_stable and act == 0 and slot.kind == "fight" and slot.floor in [0, 3] \
						and after._encounter(slot) == Campaign.MIMIC_POOL
					mimics_found += 1
	_check("the Mimic Pool replaces only ordinary first- and fourth-floor Tideworks fights from v51",
		mimics_stable and mimics_found > 0)
	var hounds_found := 0
	var hounds_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.MIMIC_POOL_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.SLAG_HOUNDS_VERSION)
		hounds_stable = hounds_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					hounds_stable = hounds_stable and act == 1 and slot.kind == "fight" and slot.floor in [0, 3] \
						and after._encounter(slot) == Campaign.SLAG_HOUNDS
					hounds_found += 1
	_check("Slag Hounds replace only ordinary first- and fourth-floor Kilnward fights from v52",
		hounds_stable and hounds_found > 0)
	var wakes_found := 0
	var wakes_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.SLAG_HOUNDS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.LANTERN_WAKE_VERSION)
		wakes_stable = wakes_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					wakes_stable = wakes_stable and act == 2 and slot.kind == "fight" and slot.floor >= 5 \
						and after._encounter(slot) == Campaign.LANTERN_WAKE
					wakes_found += 1
	_check("Lantern Wake replaces only ordinary late Mute Belfry fights from v53",
		wakes_stable and wakes_found > 0)
	var reefs_found := 0
	var reefs_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.LANTERN_WAKE_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.REEF_SHELLBACKS_VERSION)
		reefs_stable = reefs_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					reefs_stable = reefs_stable and act == 0 and slot.kind == "fight" and slot.floor >= 5 \
						and after._encounter(slot) == Campaign.REEF_SHELLBACKS
					reefs_found += 1
	_check("Reef Shellbacks replace only ordinary late Tideworks fights from v54",
		reefs_stable and reefs_found > 0)
	var husks_found := 0
	var husks_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.REEF_SHELLBACKS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.EMBER_HUSKS_VERSION)
		husks_stable = husks_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					husks_stable = husks_stable and act == 1 and slot.kind == "fight" and slot.floor >= 5 \
						and after._encounter(slot) == Campaign.EMBER_HUSKS
					husks_found += 1
	_check("Ember Husks replace only ordinary late Kilnward fights from v55",
		husks_stable and husks_found > 0)
	var dirges_found := 0
	var dirges_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.EMBER_HUSKS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.DIRGE_MOURNERS_VERSION)
		dirges_stable = dirges_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					dirges_stable = dirges_stable and act == 2 and slot.kind == "fight" and slot.floor in [1, 2] \
						and after._encounter(slot) == Campaign.DIRGE_MOURNERS
					dirges_found += 1
	_check("Dirge Mourners replace only ordinary second- and third-floor Mute Belfry fights from v56",
		dirges_stable and dirges_found > 0)
	var wrecks_found := 0
	var wrecks_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.DIRGE_MOURNERS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.WRECK_CREW_VERSION)
		wrecks_stable = wrecks_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					wrecks_stable = wrecks_stable and act == 0 and slot.kind == "elite" and after._encounter(slot) == Campaign.WRECK_CREW
					wrecks_found += 1
	_check("the Wreck Crew replaces only Tideworks elites from v57", wrecks_stable and wrecks_found > 0)
	var forges_found := 0
	var forges_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.WRECK_CREW_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.BELLOWS_TWINS_VERSION)
		forges_stable = forges_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					forges_stable = forges_stable and act == 1 and slot.kind == "elite" and after._encounter(slot) == Campaign.BELLOWS_TWINS
					forges_found += 1
	_check("the Bellows Twins replace only Kilnward elites from v58", forges_stable and forges_found > 0)
	var clocks_found := 0
	var clocks_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.BELLOWS_TWINS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.TOWER_CLOCK_VERSION)
		clocks_stable = clocks_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					clocks_stable = clocks_stable and act == 2 and slot.kind == "elite" and after._encounter(slot) == Campaign.TOWER_CLOCK
					clocks_found += 1
	_check("the Tower Clock replaces only Mute Belfry elites from v59", clocks_stable and clocks_found > 0)
	var hulks_found := 0
	var hulks_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.TOWER_CLOCK_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.BARNACLE_HULK_VERSION)
		hulks_stable = hulks_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					hulks_stable = hulks_stable and act == 0 and slot.kind == "elite" and after._encounter(slot) == Campaign.BARNACLE_HULK
					hulks_found += 1
	_check("the Barnacle Hulk replaces only Tideworks elites from v60", hulks_stable and hulks_found > 0)
	var smelters_found := 0
	var smelters_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.BARNACLE_HULK_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.REFLUX_SMELTER_VERSION)
		smelters_stable = smelters_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					smelters_stable = smelters_stable and act == 1 and slot.kind == "elite" and after._encounter(slot) == Campaign.REFLUX_SMELTER
					smelters_found += 1
	_check("the Reflux Smelter replaces only Kilnward elites from v61", smelters_stable and smelters_found > 0)
	var vergers_found := 0
	var vergers_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.REFLUX_SMELTER_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.SILENT_VERGER_VERSION)
		vergers_stable = vergers_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					vergers_stable = vergers_stable and act == 2 and slot.kind == "elite" and after._encounter(slot) == Campaign.SILENT_VERGER
					vergers_found += 1
	_check("the Silent Verger replaces only Mute Belfry elites from v62", vergers_stable and vergers_found > 0)
	var anchorites_found := 0
	var anchorites_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.SILENT_VERGER_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.DROWNED_ANCHORITE_VERSION)
		anchorites_stable = anchorites_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					anchorites_stable = anchorites_stable and act == 0 and slot.kind == "elite" and after._encounter(slot) == Campaign.DROWNED_ANCHORITE
					anchorites_found += 1
	_check("the Drowned Anchorite replaces only Tideworks elites from v63", anchorites_stable and anchorites_found > 0)
	var colossi_found := 0
	var colossi_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.DROWNED_ANCHORITE_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.KILN_COLOSSUS_VERSION)
		colossi_stable = colossi_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					colossi_stable = colossi_stable and act == 1 and slot.kind == "elite" and after._encounter(slot) == Campaign.KILN_COLOSSUS
					colossi_found += 1
	_check("the Kiln Colossus replaces only Kilnward elites from v64", colossi_stable and colossi_found > 0)
	var watchmen_found := 0
	var watchmen_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.KILN_COLOSSUS_VERSION)
		var after := Run.new(seed, [], 3, 0, Campaign.BELFRY_WATCHMAN_VERSION)
		watchmen_stable = watchmen_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				if slot.kind in ["fight", "elite", "boss"] and after._encounter(slot) != before._encounter(slot):
					watchmen_stable = watchmen_stable and act == 2 and slot.kind == "elite" and after._encounter(slot) == Campaign.BELFRY_WATCHMAN
					watchmen_found += 1
	_check("the Belfry Watchman replaces only Mute Belfry elites from v65", watchmen_stable and watchmen_found > 0)
	var curios_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Campaign.BELFRY_WATCHMAN_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.CURIO_RELICS_VERSION)
		curios_stable = curios_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				curios_stable = curios_stable and after._encounter(slot) == before._encounter(slot)
	var old_pool := Run.new(60, [], 3, 0, Campaign.BELFRY_WATCHMAN_VERSION)._available_relics()
	var new_pool := Run.new(60, [], 3, 0, Content.CURIO_RELICS_VERSION)._available_relics()
	_check("the v66 curio relics join only the relic pool", curios_stable and new_pool.size() == old_pool.size() + 6
		and old_pool.all(func(id): return new_pool.has(id)))
	var chandlers_stable := true
	for seed in range(60, 90):
		var before := Run.new(seed, [], 3, 0, Content.CURIO_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.CHANDLER_RELICS_VERSION)
		chandlers_stable = chandlers_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				chandlers_stable = chandlers_stable and after._encounter(slot) == before._encounter(slot)
	var curio_pool := Run.new(60, [], 3, 0, Content.CURIO_RELICS_VERSION)._available_relics()
	var chandler_pool := Run.new(60, [], 3, 0, Content.CHANDLER_RELICS_VERSION)._available_relics()
	_check("the v67 chandler relics join only the relic pool", chandlers_stable
		and chandler_pool.size() == curio_pool.size() + 6 and curio_pool.all(func(id): return chandler_pool.has(id)))
	var tinkers_stable := true
	for seed in range(90, 120):
		var before := Run.new(seed, [], 3, 0, Content.CHANDLER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.TINKER_RELICS_VERSION)
		tinkers_stable = tinkers_stable and before.state.map == after.state.map and before.state.rng == after.state.rng
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				tinkers_stable = tinkers_stable and after._encounter(slot) == before._encounter(slot)
	var tinker_pool := Run.new(60, [], 3, 0, Content.TINKER_RELICS_VERSION)._available_relics()
	_check("the v68 tinker relics join only the relic pool", tinkers_stable
		and tinker_pool.size() == chandler_pool.size() + 6 and chandler_pool.all(func(id): return tinker_pool.has(id)))
	var tinctures_stable := true
	for seed in range(120, 150):
		var before := Run.new(seed, [], 3, 0, Content.TINKER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.TINCTURES_VERSION)
		tinctures_stable = tinctures_stable and before.state.map == after.state.map and before.state.rng == after.state.rng \
			and before._available_relics() == after._available_relics()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				tinctures_stable = tinctures_stable and after._encounter(slot) == before._encounter(slot)
	var old_potions := Run.new(60, [], 3, 0, Content.TINKER_RELICS_VERSION)._potion_pool()
	var new_potions := Run.new(60, [], 3, 0, Content.TINCTURES_VERSION)._potion_pool()
	_check("the v69 tinctures join only the potion pool", tinctures_stable
		and new_potions.size() == old_potions.size() + 6 and old_potions.all(func(id): return new_potions.has(id)))
	var distillates_stable := true
	for seed in range(150, 180):
		var before := Run.new(seed, [], 3, 0, Content.TINCTURES_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.DISTILLATES_VERSION)
		distillates_stable = distillates_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._available_relics() == after._available_relics()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				distillates_stable = distillates_stable and after._encounter(slot) == before._encounter(slot)
	var distilled := Run.new(60, [], 3, 0, Content.DISTILLATES_VERSION)._potion_pool()
	_check("the v70 distillates join only the potion pool", distillates_stable
		and distilled.size() == new_potions.size() + 6 and new_potions.all(func(id): return distilled.has(id)))
	var elixirs_stable := true
	for seed in range(180, 210):
		var before := Run.new(seed, [], 3, 0, Content.DISTILLATES_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.ELIXIRS_VERSION)
		elixirs_stable = elixirs_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._available_relics() == after._available_relics()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				elixirs_stable = elixirs_stable and after._encounter(slot) == before._encounter(slot)
	var elixir_pool := Run.new(60, [], 3, 0, Content.ELIXIRS_VERSION)._potion_pool()
	_check("the v71 elixirs join only the potion pool", elixirs_stable
		and elixir_pool.size() == distilled.size() + 6 and distilled.all(func(id): return elixir_pool.has(id)))
	var reserve_stable := true
	for seed in range(210, 240):
		var before := Run.new(seed, [], 3, 0, Content.ELIXIRS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.RESERVE_DRAUGHTS_VERSION)
		reserve_stable = reserve_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._available_relics() == after._available_relics()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				reserve_stable = reserve_stable and after._encounter(slot) == before._encounter(slot)
	var reserve_pool := Run.new(60, [], 3, 0, Content.RESERVE_DRAUGHTS_VERSION)._potion_pool()
	_check("the v72 reserve draughts complete the 35-potion pool", reserve_stable and reserve_pool.size() == 35
		and reserve_pool.size() == elixir_pool.size() + 8 and elixir_pool.all(func(id): return reserve_pool.has(id)))
	var shipwright_stable := true
	for seed in range(240, 270):
		var before := Run.new(seed, [], 3, 0, Content.RESERVE_DRAUGHTS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.SHIPWRIGHT_RELICS_VERSION)
		shipwright_stable = shipwright_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				shipwright_stable = shipwright_stable and after._encounter(slot) == before._encounter(slot)
	var reserve_relics := Run.new(60, [], 3, 0, Content.RESERVE_DRAUGHTS_VERSION)._available_relics()
	var shipwright_relics := Run.new(60, [], 3, 0, Content.SHIPWRIGHT_RELICS_VERSION)._available_relics()
	_check("the v73 shipwright relics join only the relic pool", shipwright_stable
		and shipwright_relics.size() == reserve_relics.size() + 6 and reserve_relics.all(func(id): return shipwright_relics.has(id)))
	var harbor_stable := true
	for seed in range(270, 300):
		var before := Run.new(seed, [], 3, 0, Content.SHIPWRIGHT_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.HARBOR_RELICS_VERSION)
		harbor_stable = harbor_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				harbor_stable = harbor_stable and after._encounter(slot) == before._encounter(slot)
	var harbor_relics := Run.new(60, [], 3, 0, Content.HARBOR_RELICS_VERSION)._available_relics()
	_check("the v74 harbor relics join only the relic pool", harbor_stable
		and harbor_relics.size() == shipwright_relics.size() + 6 and shipwright_relics.all(func(id): return harbor_relics.has(id)))
	var lamplighter_stable := true
	for seed in range(300, 330):
		var before := Run.new(seed, [], 3, 0, Content.HARBOR_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.LAMPLIGHTER_RELICS_VERSION)
		lamplighter_stable = lamplighter_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				lamplighter_stable = lamplighter_stable and after._encounter(slot) == before._encounter(slot)
	var lamplighter_relics := Run.new(60, [], 3, 0, Content.LAMPLIGHTER_RELICS_VERSION)._available_relics()
	_check("the v75 lamplighter relics join only the relic pool", lamplighter_stable
		and lamplighter_relics.size() == harbor_relics.size() + 6 and harbor_relics.all(func(id): return lamplighter_relics.has(id)))
	var surveyor_stable := true
	for seed in range(330, 360):
		var before := Run.new(seed, [], 3, 0, Content.LAMPLIGHTER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.SURVEYOR_RELICS_VERSION)
		surveyor_stable = surveyor_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				surveyor_stable = surveyor_stable and after._encounter(slot) == before._encounter(slot)
	var surveyor_relics := Run.new(60, [], 3, 0, Content.SURVEYOR_RELICS_VERSION)._available_relics()
	_check("the v76 surveyor relics join only the relic pool", surveyor_stable
		and surveyor_relics.size() == lamplighter_relics.size() + 6 and lamplighter_relics.all(func(id): return surveyor_relics.has(id)))
	var ferry_stable := true
	for seed in range(360, 390):
		var before := Run.new(seed, [], 3, 0, Content.SURVEYOR_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.FERRY_RELICS_VERSION)
		ferry_stable = ferry_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				ferry_stable = ferry_stable and after._encounter(slot) == before._encounter(slot)
	var ferry_relics := Run.new(60, [], 3, 0, Content.FERRY_RELICS_VERSION)._available_relics()
	_check("the v77 ferry relics join only the relic pool", ferry_stable
		and ferry_relics.size() == surveyor_relics.size() + 6 and surveyor_relics.all(func(id): return ferry_relics.has(id)))
	var weir_stable := true
	for seed in range(390, 420):
		var before := Run.new(seed, [], 3, 0, Content.FERRY_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.WEIR_RELICS_VERSION)
		weir_stable = weir_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				weir_stable = weir_stable and after._encounter(slot) == before._encounter(slot)
	var weir_relics := Run.new(60, [], 3, 0, Content.WEIR_RELICS_VERSION)._available_relics()
	_check("the v78 weir relics join only the relic pool", weir_stable
		and weir_relics.size() == ferry_relics.size() + 6 and ferry_relics.all(func(id): return weir_relics.has(id)))
	var watch_stable := true
	for seed in range(420, 450):
		var before := Run.new(seed, [], 3, 0, Content.WEIR_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.WATCH_RELICS_VERSION)
		watch_stable = watch_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				watch_stable = watch_stable and after._encounter(slot) == before._encounter(slot)
	var watch_relics := Run.new(60, [], 3, 0, Content.WATCH_RELICS_VERSION)._available_relics()
	_check("the v79 watch relics join only the relic pool", watch_stable
		and watch_relics.size() == weir_relics.size() + 6 and weir_relics.all(func(id): return watch_relics.has(id)))
	var keeper_stable := true
	for seed in range(450, 480):
		var before := Run.new(seed, [], 3, 0, Content.WATCH_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.KEEPER_RELICS_VERSION)
		keeper_stable = keeper_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				keeper_stable = keeper_stable and after._encounter(slot) == before._encounter(slot)
	var keeper_relics := Run.new(60, [], 3, 0, Content.KEEPER_RELICS_VERSION)._available_relics()
	_check("the v80 keeper relics join only the relic pool", keeper_stable
		and keeper_relics.size() == watch_relics.size() + 6 and watch_relics.all(func(id): return keeper_relics.has(id)))
	var mill_stable := true
	for seed in range(480, 510):
		var before := Run.new(seed, [], 3, 0, Content.KEEPER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.MILL_RELICS_VERSION)
		mill_stable = mill_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				mill_stable = mill_stable and after._encounter(slot) == before._encounter(slot)
	var mill_relics := Run.new(60, [], 3, 0, Content.MILL_RELICS_VERSION)._available_relics()
	_check("the v81 mill relics join only the relic pool", mill_stable
		and mill_relics.size() == keeper_relics.size() + 6 and keeper_relics.all(func(id): return mill_relics.has(id)))
	var brink_stable := true
	for seed in range(510, 540):
		var before := Run.new(seed, [], 3, 0, Content.MILL_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.BRINK_RELICS_VERSION)
		brink_stable = brink_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				brink_stable = brink_stable and after._encounter(slot) == before._encounter(slot)
	var brink_relics := Run.new(60, [], 3, 0, Content.BRINK_RELICS_VERSION)._available_relics()
	_check("the v82 brink relics join only the relic pool", brink_stable
		and brink_relics.size() == mill_relics.size() + 6 and mill_relics.all(func(id): return brink_relics.has(id)))
	var ward_stable := true
	for seed in range(540, 570):
		var before := Run.new(seed, [], 3, 0, Content.BRINK_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.WARD_RELICS_VERSION)
		ward_stable = ward_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				ward_stable = ward_stable and after._encounter(slot) == before._encounter(slot)
	var ward_relics := Run.new(60, [], 3, 0, Content.WARD_RELICS_VERSION)._available_relics()
	_check("the v83 ward relics join only the relic pool", ward_stable
		and ward_relics.size() == brink_relics.size() + 6 and brink_relics.all(func(id): return ward_relics.has(id)))
	var rival_stable := true
	for seed in range(570, 600):
		var before := Run.new(seed, [], 3, 0, Content.WARD_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.RIVAL_RELICS_VERSION)
		rival_stable = rival_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				rival_stable = rival_stable and after._encounter(slot) == before._encounter(slot)
	var rival_relics := Run.new(60, [], 3, 0, Content.RIVAL_RELICS_VERSION)._available_relics()
	_check("the v84 rival relics join only the relic pool", rival_stable
		and rival_relics.size() == ward_relics.size() + 6 and ward_relics.all(func(id): return rival_relics.has(id)))
	var pocket_stable := true
	for seed in range(600, 630):
		var before := Run.new(seed, [], 3, 0, Content.RIVAL_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.POCKET_RELICS_VERSION)
		pocket_stable = pocket_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				pocket_stable = pocket_stable and after._encounter(slot) == before._encounter(slot)
	var pocket_relics := Run.new(60, [], 3, 0, Content.POCKET_RELICS_VERSION)._available_relics()
	_check("the v85 pocket relics join only the relic pool", pocket_stable
		and pocket_relics.size() == rival_relics.size() + 6 and rival_relics.all(func(id): return pocket_relics.has(id)))
	var wayfarer_stable := true
	for seed in range(630, 660):
		var before := Run.new(seed, [], 3, 0, Content.POCKET_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.WAYFARER_RELICS_VERSION)
		wayfarer_stable = wayfarer_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				wayfarer_stable = wayfarer_stable and after._encounter(slot) == before._encounter(slot)
	var wayfarer_relics := Run.new(60, [], 3, 0, Content.WAYFARER_RELICS_VERSION)._available_relics()
	_check("the v86 wayfarer relics join only the relic pool", wayfarer_stable
		and wayfarer_relics.size() == pocket_relics.size() + 6 and pocket_relics.all(func(id): return wayfarer_relics.has(id)))
	var satchel_stable := true
	for seed in range(660, 690):
		var before := Run.new(seed, [], 3, 0, Content.WAYFARER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.SATCHEL_RELICS_VERSION)
		satchel_stable = satchel_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				satchel_stable = satchel_stable and after._encounter(slot) == before._encounter(slot)
	var satchel_relics := Run.new(60, [], 3, 0, Content.SATCHEL_RELICS_VERSION)._available_relics()
	_check("the v87 satchel relics join only the relic pool", satchel_stable
		and satchel_relics.size() == wayfarer_relics.size() + 6 and wayfarer_relics.all(func(id): return satchel_relics.has(id)))
	var breakwater_stable := true
	for seed in range(690, 720):
		var before := Run.new(seed, [], 3, 0, Content.SATCHEL_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.BREAKWATER_RELICS_VERSION)
		breakwater_stable = breakwater_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				breakwater_stable = breakwater_stable and after._encounter(slot) == before._encounter(slot)
	var breakwater_relics := Run.new(60, [], 3, 0, Content.BREAKWATER_RELICS_VERSION)._available_relics()
	_check("the v88 breakwater relics join only the relic pool", breakwater_stable
		and breakwater_relics.size() == satchel_relics.size() + 6 and satchel_relics.all(func(id): return breakwater_relics.has(id)))
	var abacus_stable := true
	for seed in range(720, 750):
		var before := Run.new(seed, [], 3, 0, Content.BREAKWATER_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.ABACUS_RELICS_VERSION)
		abacus_stable = abacus_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				abacus_stable = abacus_stable and after._encounter(slot) == before._encounter(slot)
	var abacus_relics := Run.new(60, [], 3, 0, Content.ABACUS_RELICS_VERSION)._available_relics()
	_check("the v89 abacus relics join only the relic pool", abacus_stable
		and abacus_relics.size() == breakwater_relics.size() + 6 and breakwater_relics.all(func(id): return abacus_relics.has(id)))
	var bargain_stable := true
	for seed in range(750, 780):
		var before := Run.new(seed, [], 3, 0, Content.ABACUS_RELICS_VERSION)
		var after := Run.new(seed, [], 3, 0, Content.BARGAIN_RELICS_VERSION)
		bargain_stable = bargain_stable and before.state.map == after.state.map \
			and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool() \
			and before._available_relics() == after._available_relics()
		for act in [0, 1, 2]:
			before.state.act = act
			after.state.act = act
			for slot in after._rooms.values():
				bargain_stable = bargain_stable and after._encounter(slot) == before._encounter(slot)
	_check("the v90 bargain relics join no ordinary relic pool", bargain_stable)
	var vocation_stable := true
	for seed in range(780, 800):
		for character in Characters.IDS:
			var before := Run.new(seed, [], 3, 0, Content.BARGAIN_RELICS_VERSION, character)
			var after := Run.new(seed, [], 3, 0, Content.VOCATION_RELICS_VERSION, character)
			var shared := before._available_relics()
			var joined: Array = after._available_relics().filter(func(id): return not shared.has(id))
			vocation_stable = vocation_stable and before.state.map == after.state.map \
				and before.state.rng == after.state.rng and before._potion_pool() == after._potion_pool() \
				and joined.size() == 3 and joined.all(func(id): return Content.relics()[id].character == character) \
				and after._available_relics().size() == shared.size() + 3
			for act in [0, 1, 2]:
				before.state.act = act
				after.state.act = act
				for slot in after._rooms.values():
					vocation_stable = vocation_stable and after._encounter(slot) == before._encounter(slot)
	_check("the v91 relics add exactly three to each character's own pool", vocation_stable)
	var own_offers := 0
	var other_offers := 0
	var sampler := Run.new(800, [], 3, 0, Content.VOCATION_RELICS_VERSION, Characters.MOTHBINDER)
	for _index in range(4000):
		var offered: Dictionary = Content.relics()[sampler._relic_offer()]
		own_offers += int(offered.get("character", "") == Characters.MOTHBINDER)
		other_offers += int(offered.get("character", Characters.MOTHBINDER) != Characters.MOTHBINDER)
	var expected := 4000.0 * 12 / (sampler._available_relics().size() + 9)
	_check("a character's own relics are offered four times as often", other_offers == 0 and absf(own_offers - expected) < expected * 0.2)
	# Version 123 keeps the 150 older relics for saved runs and adds 34 clockwork relics.
	_check("the relic list reaches the 150 target", Content.relics().size() == 335)

func _verify_duet_route() -> void:
	var original := Run.new(609, [], 3, 0, Characters.MERIDIAN_REWARDS_VERSION)
	var expanded := Run.new(609, [], 3, 0, Run.BELFRY_DUET_VERSION)
	var room := {"kind": "fight", "floor": 5, "lane": 0}
	original.state.act = 2
	expanded.state.act = 2
	_check("the archived late lane picks Watch in v14 and Duet in v15", original._encounter(room) == "hollow_watch"
		and expanded._encounter(room) == Campaign.DUET_ENCOUNTER)
	_check("the expanded branch applies only to late normal rooms", expanded._encounter({"kind": "boss"}) == "hollow_crown"
		and expanded._encounter({"kind": "elite"}) == "hollow_elite"
		and expanded._encounter(room.merged({"floor": 4}, true)) == original._encounter(room.merged({"floor": 4}, true)))

func _report_belfry_duet(first_seed: int) -> void:
	var lineups := ["hollow_watch", "hollow_procession", Campaign.DUET_ENCOUNTER]
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true}
		for difficulty in [0, 2]:
			var earlier_bosses := {}
			for version in [Characters.MERIDIAN_REWARDS_VERSION, Run.BELFRY_DUET_VERSION]:
				var totals := {}
				var wins := 0
				var arrivals := 0
				var entry_hp := 0
				var clean := true
				for seed in range(first_seed, first_seed + 24):
					var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
					var run = played.run
					var saved := Snapshot.restore(Snapshot.take(run))
					clean = clean and played.actions_ok and played.replays_ok and saved.ok \
						and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
					var earlier: Array = played.boss_entries.slice(0, 2)
					if version == Characters.MERIDIAN_REWARDS_VERSION:
						earlier_bosses[seed] = earlier
					else:
						clean = clean and earlier == earlier_bosses[seed]
					wins += int(run.state.result == "victory")
					if played.boss_entries.size() == Campaign.ACTS.size():
						arrivals += 1
						entry_hp += played.boss_entries[-1]
					for id in lineups:
						var total: Array = totals.get(id, [0, 0, 0, 0])
						var loss: Array = played.losses.get(id, [0, 0, 0])
						for field in range(loss.size()):
							total[field] += loss[field]
						total[3] += played.encounter_turns.get(id, 0)
						totals[id] = total
				var label := "%s %s v%d, %d–%d" % [Characters.profile(character).label,
					Campaign.oath(difficulty).name, version, first_seed, first_seed + 23]
				_check("Belfry %s replays exactly and earlier boss entries agree" % label, clean)
				print("Belfry %s: %d/24 wins, %d Crown arrivals at %.1f HP." % [label, wins,
					arrivals, float(entry_hp) / maxi(1, arrivals)])
				for id in lineups:
					var total: Array = totals[id]
					if total[0] > 0:
						print("  %s: %d fights, %.2f turns, %.2f net HP lost, %d defeats" % [id, total[0],
							float(total[3]) / total[0], float(total[1]) / total[0], total[2]])

func _verify_kilnward_selection() -> void:
	var original := Run.new(47, [], 3, 0, Run.TIDEWORKS_BOSS_POOL_VERSION)
	var expanded := _short_run(47)
	var even_seed := _short_run(44)
	for run in [original, expanded, even_seed]:
		run.state.act = 1
		run._open_act()
	_check("seed 47 names the Kiln Matron from v17, and seed 44 keeps the Cantor",
		expanded.boss_name() == Campaign.KILN_MATRON_NAME and expanded.boss_hint().contains("Glaze")
		and expanded.boss_encounter() == Campaign.KILN_MATRON and original.boss_encounter() == "furnace_cantor"
		and even_seed.boss_encounter() == "furnace_cantor")
	_check("the boss shown at Kilnward's entry is still the fight entered",
		_reach_kind(expanded, "boss") and expanded.combat_options().encounter == Campaign.KILN_MATRON)
	for sample in [[46, "furnace_cantor"], [88, Campaign.KILN_MATRON]]:
		var prior := Run.new(sample[0], [], 3, 0, Campaign.TIDEWORKS_THIRD_BOSS_VERSION)
		var current := _short_run(sample[0])
		for run in [prior, current]:
			run.state.act = 1
			run._open_act()
		_check("seed %d previews Spill and enters the Dross Saint fight with the original shuffle seed" % sample[0],
			prior.boss_encounter() == sample[1] and current.boss_name() == Campaign.DROSS_SAINT_NAME
			and current.boss_hint().contains("Spill") and _reach_kind(prior, "boss") and _reach_kind(current, "boss")
			and current.combat_options().encounter == Campaign.DROSS_SAINT
			and current.combat_options().seed == prior.combat_options().seed)

func _verify_belfry_selection() -> void:
	var prior := Run.new(43, [], 3, 0, Run.KILNWARD_BOSS_POOL_VERSION)
	var expanded := Run.new(43, [], 3, 0, Campaign.BELFRY_BOSS_POOL_VERSION)
	var even_seed := _short_run(42)
	for run in [prior, expanded, even_seed]:
		run.state.act = 2
		run._open_act()
	_check("seed 43 previews Aftertone in v18 while v17 and even seed 42 show the Crown",
		expanded.boss_name() == Campaign.MOURNING_HARP_NAME and expanded.boss_hint().contains("Aftertone")
		and prior.boss_encounter() == "hollow_crown" and even_seed.boss_encounter() == "hollow_crown")
	_check("the seeded Belfry fights keep the same room RNG across the rotation",
		_reach_kind(prior, "boss") and _reach_kind(expanded, "boss")
		and expanded.combat_options().encounter == Campaign.MOURNING_HARP
		and prior.combat_options().seed == expanded.combat_options().seed)
	_check("either final boss opens the same Underworks entry after victory",
		_finish_fast(expanded) and expanded.choose_trial(true).ok and _reach_kind(even_seed, "boss")
		and _finish_fast(even_seed) and even_seed.choose_trial(true).ok
		and expanded.combat_options().encounter == Campaign.TRIAL_ENCOUNTER
		and even_seed.combat_options().encounter == Campaign.TRIAL_ENCOUNTER)
	for sample in [[85, "hollow_crown"], [47, Campaign.MOURNING_HARP]]:
		var original := Run.new(sample[0], [], 3, 0, Campaign.KILNWARD_THIRD_BOSS_VERSION)
		var current := _short_run(sample[0])
		for run in [original, current]:
			run.state.act = 2
			run._open_act()
		_check("seed %d previews Verdict and enters the last boss with the original shuffle seed" % sample[0],
			original.boss_encounter() == sample[1] and current.boss_name() == Campaign.LAST_WITNESS_NAME
			and current.boss_hint().contains("Verdict") and _reach_kind(original, "boss") and _reach_kind(current, "boss")
			and current.combat_options().encounter == Campaign.LAST_WITNESS
			and current.combat_options().seed == original.combat_options().seed)
		_check("a Last Witness victory opens the Underworks for seed %d" % sample[0],
			_finish_fast(current) and current.choose_trial(true).ok and current.combat_options().encounter == Campaign.TRIAL_ENCOUNTER)

func _report_boss_rotation(act_count: int, first_seed: int, seed_count: int) -> void:
	var region := Campaign.act(act_count - 1)
	var alternate: Dictionary = region.bosses[1]
	var version: int = alternate.since
	var definitions := Content.cards()
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true}
		for difficulty in [0, 2]:
			var totals: Array[Dictionary] = []
			for _version in range(2):
				totals.append({"arrivals": 0, "hp": 0, "wins": 0, "campaign_wins": 0, "turns": 0, "net_loss": 0})
			var switched := 0
			var drafts := {"attack": 0, "skill": 0, "power": 0}
			var clean := true
			for seed in range(first_seed, first_seed + seed_count):
				var prior := _run_visible_act(seed, [], false, false, act_count, difficulty, false, version - 1, config)
				var latest := _run_visible_act(seed, [], false, false, act_count, difficulty, false, version, config)
				totals[0].campaign_wins += int(prior.run.state.result == "victory")
				totals[1].campaign_wins += int(latest.run.state.result == "victory")
				for played in [prior, latest]:
					var run = played.run
					var saved := Snapshot.restore(Snapshot.take(run))
					clean = clean and played.actions_ok and played.replays_ok and saved.ok \
						and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
				if latest.run.state.act != act_count - 1 or latest.run.boss_encounter() != alternate.id:
					var expected: Dictionary = prior.run.state.duplicate(true)
					expected.version = latest.run.state.version
					clean = clean and expected == latest.run.state and prior.run.journal == latest.run.journal
					continue
				switched += 1
				clean = clean and prior.boss_entries == latest.boss_entries and prior.run.state.deck == latest.run.state.deck \
					and prior.run.journal.slice(0, prior.boss_journal_size) == latest.run.journal.slice(0, latest.boss_journal_size)
				if latest.boss_entries.size() != act_count:
					continue
				var starter: Array = latest.run.initial_deck.duplicate()
				for entry in latest.run.state.deck:
					var id: String = entry if entry is String else entry.card
					if id in starter:
						starter.erase(id)
					else:
						drafts[definitions[id].type] += 1
				for index in range(totals.size()):
					var played: Dictionary = prior if index == 0 else latest
					var stats := totals[index]
					var encounter: String = played.run.state.encounter
					stats.arrivals += 1
					stats.hp += played.boss_entry_hp
					stats.net_loss += played.losses[encounter][1]
					if played.run.state.result == "victory":
						stats.wins += 1
						stats.turns += played.encounter_turns[encounter]
			var label := "%s %s, %d–%d" % [Characters.profile(character).label, Campaign.oath(difficulty).name,
				first_seed, first_seed + seed_count - 1]
			_check("%s %s ends legally with exact replays and matching preparation" % [region.name, label], clean and switched > 0)
			print("%s %s: %d alternate-act routes, %d arrived at %.1f HP, cards added %s." % [region.name, label, switched,
				totals[0].arrivals, float(totals[0].hp) / maxi(1, totals[0].arrivals), drafts])
			for index in range(totals.size()):
				var stats := totals[index]
				print("  %s: %d matched wins, %d/%d overall clears, %.2f turns per win, %.2f net HP lost per fight." % [
					region.bosses[index].name, stats.wins, stats.campaign_wins, seed_count,
					float(stats.turns) / maxi(1, stats.wins),
					float(stats.net_loss) / maxi(1, stats.arrivals)])

func _report_third_boss_rotation(act_count: int, first_seed: int, seed_count: int) -> void:
	var region := Campaign.act(act_count - 1)
	var added: Dictionary = region.bosses[2]
	var version: int = added.since
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true}
		for difficulty in [0, 2]:
			var matched := {}
			var clears := [0, 0]
			var third_boss_arrivals := 0
			var clean := true
			for seed in range(first_seed, first_seed + seed_count):
				var prior := _run_visible_act(seed, [], false, false, act_count, difficulty, false, version - 1, config)
				var latest := _run_visible_act(seed, [], false, false, act_count, difficulty, false, version, config)
				for index in range(2):
					var played: Dictionary = prior if index == 0 else latest
					var run = played.run
					var saved := Snapshot.restore(Snapshot.take(run))
					clean = clean and played.actions_ok and played.replays_ok and saved.ok \
						and saved.run.state == run.state and run.state.result in ["victory", "defeat"]
					clears[index] += int(run.state.result == "victory")
				var old_boss: String = prior.run.boss_encounter()
				var new_boss: String = latest.run.boss_encounter()
				if old_boss == new_boss or latest.boss_entries.size() != act_count:
					var expected: Dictionary = prior.run.state.duplicate(true)
					expected.version = version
					clean = clean and expected == latest.run.state and prior.run.journal == latest.run.journal
					continue
				clean = clean and prior.boss_entries == latest.boss_entries and prior.run.state.deck == latest.run.state.deck \
					and prior.run.journal.slice(0, prior.boss_journal_size) == latest.run.journal.slice(0, latest.boss_journal_size)
				var transition := "%s → %s" % [old_boss, new_boss]
				third_boss_arrivals += int(new_boss == added.id)
				var pair: Dictionary = matched.get(transition, {"arrivals": 0, "hp": 0, "wins": [0, 0], "net_loss": [0, 0]})
				pair.arrivals += 1
				pair.hp += latest.boss_entry_hp
				pair.wins[0] += int(prior.run.state.result == "victory")
				pair.wins[1] += int(latest.run.state.result == "victory")
				pair.net_loss[0] += prior.losses[old_boss][1]
				pair.net_loss[1] += latest.losses[new_boss][1]
				matched[transition] = pair
			var label := "%s %s, %d–%d" % [Characters.profile(character).label, Campaign.oath(difficulty).name,
				first_seed, first_seed + seed_count - 1]
			_check("three-boss %s %s replays and preserves preparation" % [region.name, label], clean and third_boss_arrivals > 0)
			print("%s: %s clears. Changed encounters: %s" % [label, clears, matched])

func _verify_belfry_trials(version := Campaign.BELFRY_BOSS_POOL_VERSION) -> void:
	var samples := {
		Characters.BELLKEEPER: [42, 43],
		Characters.GLASSWRIGHT: [402, 106],
		Characters.MOTHBINDER: [402, 43],
		Characters.STARREADER: [42, 43]
	}
	var bosses := ["hollow_crown", Campaign.MOURNING_HARP]
	if version == Campaign.BELFRY_THIRD_BOSS_VERSION:
		samples = {
			Characters.BELLKEEPER: [42, 88, 47],
			Characters.GLASSWRIGHT: [1600, 44, 47],
			Characters.MOTHBINDER: [43, 44, 47],
			Characters.STARREADER: [42, 44, 47]
		}
		bosses.append(Campaign.LAST_WITNESS)
	var rules := Rules.new()
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true, "stop_at_trial": true}
		for index in range(bosses.size()):
			var seed: int = samples[character][index]
			var boss: String = bosses[index]
			var played := _run_visible_act(seed, [], false, false, 3, 0, false, version, config)
			var run = played.run
			var valid: bool = played.actions_ok and played.replays_ok and run.state.encounter == boss and run.choose_trial(true).ok
			var label := "%s proceeds from %s to exact Underworks victory (seed %d)" % [character, boss, seed]
			if not valid:
				_check(label, false)
				continue
			var options: Dictionary = run.combat_options()
			var combat := rules.start(options)
			var finished: bool = _play_visible_combat(rules, combat, false, true) and run.finish_combat(combat).ok
			var saved := Snapshot.take(run)
			var restored := Snapshot.restore(saved)
			_check(label, finished and run.state.trial_result == "victory"
				and rules.replay(options, combat.commands) == combat and restored.ok
				and restored.run.state == run.state and Snapshot.take(restored.run) == saved)
			print(label, " at ", run.state.hp, " HP.")

func _verify_starreader_trial(version := Characters.STARREADER_VERSION, seed := 400, difficulty := 0) -> void:
	var expanded := version >= Characters.STARREADER_REWARDS_VERSION
	var config := {"character": Characters.STARREADER, "tactical": true, "adaptive": true, "stop_at_trial": true,
		"repeat_shop_purchases": expanded}
	var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
	var run = played.run
	var entered: bool = played.actions_ok and played.replays_ok and run.choose_trial(true).ok
	_check("a standard Starreader campaign reaches the optional trial", entered and run.character_id() == Characters.STARREADER)
	if entered:
		var rules := Rules.new()
		var options: Dictionary = run.combat_options()
		var combat := rules.start(options)
		var finished: bool = _play_visible_combat(rules, combat, false, true)
		if expanded:
			var prefix: Array = combat.commands.slice(0, 2)
			var active := Snapshot.restore(Snapshot.take(run, prefix))
			_check("the expanded Starreader deck contains Rechart and restores the active trial exactly",
				options.deck.any(func(entry): return run._card_id(entry) == "starRechart")
				and active.ok and active.combat == rules.replay(options, prefix) and active.run.state == run.state)
		finished = finished and run.finish_combat(combat).ok
		var restored := Snapshot.restore(Snapshot.take(run))
		_check("Starreader wins and restores Underworks field for field", finished
			and rules.replay(options, combat.commands) == combat and restored.ok
			and restored.run.state == run.state and run.state.trial_result == "victory")
		print("Starreader v%d %s Underworks seed %d: %s at %d HP." % [
			version, Campaign.oath(difficulty).name, seed, run.state.trial_result, run.state.hp])
