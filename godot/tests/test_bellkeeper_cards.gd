extends SceneTree

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Rewards = preload("res://scripts/bellkeeper_cards.gd")

var rules := Rules.new()
var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _start(deck: Array, encounter: String = "corroded", relics: Array = []) -> Dictionary:
	return rules.start({"seed": 42, "encounter": encounter, "deck": deck, "relics": relics})

func _copy(card_id: String, upgraded: bool) -> Dictionary:
	return {"card": card_id, "upgraded": upgraded}

func _find(state: Dictionary, card_id: String) -> Dictionary:
	for card in rules.view(state)["hand"]:
		if card["card"] == card_id:
			return card
	return {}

func _play(state: Dictionary, card_id: String, target: int = 0) -> bool:
	var card := _find(state, card_id)
	if card.is_empty():
		return false
	return rules.dispatch(state, {"type": "play", "uid": card["uid"], "target": target})["ok"]

func _test_pressure(upgraded: bool) -> void:
	var wedge := _start([_copy("wedgeStrike", upgraded)])
	var card := _find(wedge, "wedgeStrike")
	_check("Wedge Strike is targeted and forecasts unguarded damage",
		card["target"] and rules.preview(wedge, card, 0)[0]["amount"] == (7 if upgraded else 5))
	wedge["enemies"][0]["block"] = 12
	var forecast: Array = rules.preview(wedge, card, 0)
	var damage := 5 if upgraded else 1
	_check("Wedge Strike forecast includes guarded bonus",
		forecast[0]["absorbed"] == 12 and forecast[0]["amount"] == damage
		and wedge["enemies"][0]["block"] == 12)
	_check("Wedge Strike resolves forecasted guard damage", _play(wedge, "wedgeStrike")
		and wedge["enemies"][0]["block"] == 0 and wedge["enemies"][0]["hp"] == 38 - damage)

	var clapper := _start([_copy("forkedClapper", upgraded)])
	clapper["player"]["status"]["strength"] = 2
	clapper["enemies"][0]["block"] = 3
	var expected := 22 if upgraded else 17
	_check("Forked Clapper applies Strength per hit and pays two Energy",
		_play(clapper, "forkedClapper") and clapper["enemies"][0]["hp"] == 38 - expected
		and clapper["energy"] == 1)

	var fault := _start([_copy("ringTheFault", upgraded)])
	_check("Ring the Fault adds Vulnerable before its damage", _play(fault, "ringTheFault")
		and fault["enemies"][0]["status"]["vulnerable"] == (2 if upgraded else 1)
		and fault["enemies"][0]["hp"] == (31 if upgraded else 32))

	var wash := _start([_copy("backwash", upgraded)], "rookery")
	_check("Backwash hits both enemies and poisons only the chosen target",
		_play(wash, "backwash", 1) and wash["enemies"][0]["hp"] == (17 if upgraded else 18)
		and wash["enemies"][1]["hp"] == (22 if upgraded else 23)
		and wash["enemies"][0]["status"]["poison"] == 0
		and wash["enemies"][1]["status"]["poison"] == (5 if upgraded else 3))

	var crown := _start([_copy("crownTheClapper", upgraded)])
	_check("Crown the Clapper pays HP for lasting Strength", _play(crown, "crownTheClapper")
		and crown["player"]["hp"] == 60 and crown["piles"]["powers"].size() == 1
		and crown["player"]["status"]["strength"] == (4 if upgraded else 3))

	var key := _start([_copy("latchkey", upgraded)])
	var before := _find(key, "latchkey")
	rules.dispatch(key, {"type": "end"})
	_check("Latchkey retains its UID and exhausts after dealing two free hits",
		_find(key, "latchkey")["uid"] == before["uid"] and _play(key, "latchkey")
		and key["energy"] == 3 and key["piles"]["exhaust"].size() == 1
		and key["enemies"][0]["hp"] == (32 if upgraded else 34))

	var weight := _start([_copy("hangingWeight", upgraded)])
	var weight_card := _find(weight, "hangingWeight")
	rules.dispatch(weight, {"type": "end"})
	_check("Hanging Weight holds its heavy hit for a later turn",
		_find(weight, "hangingWeight")["uid"] == weight_card["uid"]
		and _play(weight, "hangingWeight") and weight["energy"] == 1
		and weight["enemies"][0]["hp"] == (19 if upgraded else 23))

func _test_draw(upgraded: bool) -> void:
	for entry in [
		{"id": "ratchetStep", "draw": 1, "hp_loss": 7 if upgraded else 5},
		{"id": "sootFilter", "draw": 4 if upgraded else 3, "hp_loss": 0},
		{"id": "rushwork", "draw": 1, "hp_loss": 0}
	]:
		# Identical copies ensure the card and room to draw are available for
		# every seed. The draw count is measured from the actual draw pile.
		var deck: Array = []
		deck.resize(10)
		deck.fill(_copy(entry["id"], upgraded))
		var state := _start(deck)
		_check(entry["id"] + " resolves its damage and actual draw",
			_play(state, entry["id"]) and state["piles"]["draw"].size() == 5 - entry["draw"]
			and state["enemies"][0]["hp"] == 38 - entry["hp_loss"])
		if entry["id"] == "sootFilter":
			_check("Soot Filter exhausts after the draw", state["piles"]["exhaust"].size() == 1)
		if entry["id"] == "rushwork":
			_check("Rushwork spends HP and creates a pair of temporary Splinters",
				state["player"]["hp"] == (62 if upgraded else 61)
				and state["piles"]["exhaust"].size() == 1 and state["nextUid"] == 13
				and state["piles"]["hand"].filter(func(item): return item["card"] == "copperSplinter").size() == 2)

func _test_defense(upgraded: bool) -> void:
	var mantle_deck := [_copy("moltenGasket", upgraded), _copy("castoffMantle", upgraded)]
	var mantle := _start(mantle_deck, "corroded", ["copperLatch"])
	var base := 11 if upgraded else 8
	_check("Molten Gasket supplies Block and a Splinter and triggers Copper Latch",
		_play(mantle, "moltenGasket") and mantle["player"]["block"] == base
		and mantle["energy"] == 3 and mantle["piles"]["exhaust"].size() == 1
		and not _find(mantle, "copperSplinter").is_empty())
	_check("Castoff Mantle counts both exhausted cards, including the generated Splinter",
		_play(mantle, "copperSplinter") and _play(mantle, "castoffMantle")
		and mantle["player"]["block"] == base + (7 if upgraded else 5))

	var river := _start([_copy("rivercoat", upgraded), "closeShutters"])
	_check("Rivercoat applies Dexterity to its own Block and future cards",
		_play(river, "rivercoat") and river["player"]["block"] == (7 if upgraded else 6)
		and _play(river, "closeShutters") and river["player"]["block"] == (16 if upgraded else 14))

	var bank := _start([_copy("bankTheEmbers", upgraded)])
	var retained := _find(bank, "bankTheEmbers")
	rules.dispatch(bank, {"type": "end"})
	_check("Bank the Embers can wait for the next attack and refunds its Energy",
		_find(bank, "bankTheEmbers")["uid"] == retained["uid"] and _play(bank, "bankTheEmbers")
		and bank["energy"] == 3 and bank["player"]["block"] == (7 if upgraded else 5))

	var poultice := _start([_copy("verdigrisPoultice", upgraded)])
	poultice["player"]["hp"] = 60
	_check("Verdigris Poultice heals missing HP up to max HP and exhausts",
		_play(poultice, "verdigrisPoultice")
		and poultice["player"]["hp"] == (64 if upgraded else 63)
		and poultice["player"]["block"] == 3 and poultice["piles"]["exhaust"].size() == 1)

	var quiet := _start([_copy("quietTheRoom", upgraded)])
	var played := _play(quiet, "quietTheRoom")
	var incoming: int = rules.view(quiet)["enemies"][0]["intent"]["amount"]
	rules.dispatch(quiet, {"type": "end"})
	_check("Quiet the Room reduces the shown attack before Block absorbs it", played
		and incoming == 6 and quiet["player"]["hp"] == (64 if upgraded else 62)
		and quiet["enemies"][0]["status"]["weak"] == 1)

func _score_boss_card(state: Dictionary, visible: Dictionary, card: Dictionary, pressure: bool) -> float:
	var player: Dictionary = visible["player"]
	var enemy: Dictionary = visible["enemies"][0]
	var intent: Dictionary = enemy["intent"]
	var charging: bool = intent["kind"] == "charged_attack"
	var incoming: int = (intent["amount"] * intent.get("hits", 1)
		if intent["kind"] in ["attack", "charged_attack"] else 0)
	var damage := 0
	var absorbed := 0
	for hit in rules.preview(state, card, 0):
		damage += hit["amount"]
		absorbed += hit["absorbed"]
	if damage >= enemy["hp"]:
		return 1000.0
	if intent["kind"] == "brace" and card["card"] == "hangingWeight":
		return -1.0
	var guarded_damage_weight := 0.3 if charging and not pressure else 1.0
	var score := (float(damage) + float(absorbed) * guarded_damage_weight) * (1.0 if pressure else 0.85)
	if charging and absorbed == enemy["block"]:
		score += 50.0 if pressure else (30.0 if incoming >= player["hp"] + player["block"] else 10.0)
	var block := 0
	var potential_dexterity: int = player["status"]["dexterity"]
	for effect in card["effects"]:
		var amount: int = effect["amount"]
		match effect["kind"]:
			"block", "block_exhaust":
				block += amount + potential_dexterity
				if effect["kind"] == "block_exhaust":
					block += visible["counts"]["exhaust"]
			"draw", "energy", "create":
				score += float(amount) * 2.6
			"heal":
				score += float(mini(amount, player["maxHp"] - player["hp"])) * 2.0
			"selfLoss":
				if amount >= player["hp"]:
					return -1.0
				score -= amount
			"status":
				match effect["status"]:
					"dexterity":
						potential_dexterity += amount
						score += (5.0 if pressure else 10.0) * amount if enemy["hp"] >= 30 else 0.0
					"strength":
						score += 8.0 * amount if enemy["hp"] >= 30 else 0.0
					"weak":
						if enemy["status"]["weak"] == 0:
							block += (intent["amount"] - int(intent["amount"] * 0.75)) * intent.get("hits", 1) if incoming else 0
					"poison":
						score += 1.6 * amount
					"vulnerable":
						if enemy["status"]["vulnerable"] == 0:
							score += 2.0 * amount
	score += float(mini(block, maxi(0, incoming - player["block"]))) * (0.7 if pressure else 1.65)
	return score / float(maxi(card["cost"], 1))

func _probe_boss(options: Dictionary, pressure: bool) -> Dictionary:
	var state := rules.start(options)
	var turns: Array = []
	var broadsides := 0
	for _step in range(420):
		var visible := rules.view(state)
		if visible["result"] != null:
			return {"result": visible["result"], "hp": visible["player"]["hp"], "turns": turns,
				"replay": rules.replay(options, state["commands"]) == state,
				"guard_breaks": state["events"].filter(func(event): return event["kind"] == "guard_break").size(),
				"broadsides": broadsides}
		if turns.size() < visible["turn"]:
			turns.append([])
		var enemy: Dictionary = visible["enemies"][0]
		var best_score := 0.0
		var best_card: Dictionary = {}
		for card in visible["hand"]:
			if card["cost"] > visible["energy"] or card.get("unplayable", false):
				continue
			var score := _score_boss_card(state, visible, card, pressure)
			if score > best_score:
				best_score = score
				best_card = card
		if not best_card.is_empty():
			if not rules.dispatch(state, {"type": "play", "uid": best_card["uid"], "target": 0})["ok"]:
				return {"result": "illegal", "hp": 0, "turns": turns, "replay": false}
			turns.back().append(best_card["name"])
		elif (visible["potions"][0] != null and enemy["intent"]["kind"] in ["attack", "charged_attack"]
				and visible["player"]["block"] < enemy["intent"]["amount"] * enemy["intent"].get("hits", 1)):
			rules.dispatch(state, {"type": "potion", "slot": 0})
			turns.back().append("Spark Vial")
		else:
			if enemy["intent"]["kind"] == "charged_attack" and enemy["status"]["poison"] < enemy["hp"]:
				broadsides += 1
			rules.dispatch(state, {"type": "end"})
	return {"result": "stalled", "hp": 0, "turns": turns, "replay": false}

func _boss_probe() -> void:
	for id in Rewards.deck_presets():
		var pressure: bool = id == "pressure"
		var relics := ["copperLatch", "spareRatchet" if pressure else "kettlePlate"]
		var results: Array = []
		for seed in range(42, 50):
			var outcome := _probe_boss({"seed": seed, "encounter": "carillon",
				"deck": Rewards.deck_presets()[id], "relics": relics, "potions": ["sparkVial"]}, pressure)
			results.append({"seed": seed, "result": outcome["result"], "hp": outcome["hp"],
				"turn": outcome["turns"].size(), "replay": outcome["replay"],
				"guard_breaks": outcome.get("guard_breaks", 0), "broadsides": outcome.get("broadsides", 0)})
			if seed == 42:
				print("%s seed 42 turn sequence: %s" % [id, str(outcome["turns"])])
		print("%s boss probe: %s" % [id, str(results)])

func _initialize() -> void:
	if not rules.validation_error.is_empty():
		push_error(rules.validation_error)
		quit(1)
		return
	var rewards: Dictionary = Rewards.cards()
	var all_cards: Dictionary = Content.cards()
	var bell_cards := all_cards.keys().filter(func(id):
		return not all_cards[id].has("character") and not all_cards[id].get("combat_only", false))
	_check("all sixteen added cards are included in integrated content",
		rewards.size() == 16 and bell_cards.size() == 30
		and rewards.keys().all(func(id): return all_cards.has(id) and all_cards[id].has("upgrade")))
	if not all_cards.has("wedgeStrike"):
		quit(1)
		return
	for upgraded in [false, true]:
		_test_pressure(upgraded)
		_test_draw(upgraded)
		_test_defense(upgraded)
	for id in Rewards.deck_presets():
		var deck: Array = Rewards.deck_presets()[id]
		var demo := _start(deck)
		_check(id + " preset starts with thirteen valid cards",
			not demo.is_empty() and demo["nextUid"] == 14 and demo["piles"]["hand"].size() == 5)
	if OS.get_cmdline_user_args().has("--boss-probe"):
		_boss_probe()
	print("Bellkeeper reward checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)
