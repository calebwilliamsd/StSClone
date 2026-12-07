extends SceneTree

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Rewards = preload("res://scripts/bellkeeper_cards.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")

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

func _test_breach() -> void:
	var options := {"seed": 42, "encounter": "carillon_trial", "deck": ["breachPlate", "bellowsRam", "closeShutters"]}
	var state := rules.start(options)
	rules.dispatch(state, {"type": "end"})
	_check("Breach Plate strips seven and gives five Block with Double Toll still charged",
		_play(state, "breachPlate") and state.player.block == 5 and state.enemies[0].block == 7
		and rules.view(state).enemies[0].intent.kind == "charged_attack")
	var forecast := rules.preview(state, _find(state, "bellowsRam"), 0)
	var first_event: int = state.events.size()
	var ram_played := _play(state, "bellowsRam")
	var events: Array = state.events.slice(first_event)
	_check("Bellows Ram breaks the charge, refunds its cost and draws the discarded Breach Plate",
		ram_played and state.energy == 2 and state.enemies[0].hp == 107 and state.enemies[0].block == 0
		and rules.view(state).enemies[0].intent.kind == "recover" and not _find(state, "breachPlate").is_empty()
		and events.map(func(event): return event.kind) == ["play", "damage", "guard_break", "breach_bonus", "move"]
		and forecast == [events[1]] and rules.replay(options, state.commands) == state)
	var unguarded := _start(["bellowsRam"])
	_check("Bellows Ram retains its base hit against a target with zero starting Block",
		_play(unguarded, "bellowsRam") and unguarded.energy == 2 and unguarded.enemies[0].hp == 30
		and unguarded.events.all(func(event): return event.kind != "breach_bonus"))
	var blocked := _start(["bellowsRam"], "rookery")
	blocked.enemies[0].block = 9
	blocked.enemies[1].block = 2
	_check("The refund requires dropping the selected enemy's Block to zero",
		_play(blocked, "bellowsRam", 0) and blocked.energy == 2
		and blocked.enemies[0].block == 1 and blocked.enemies[1].block == 2)
	var upgraded := _start([_copy("bellowsRam", true)])
	upgraded.enemies[0].block = 11
	_check("Bellows Ram+ can break ordinary Block and refund without dealing HP damage",
		_play(upgraded, "bellowsRam") and upgraded.energy == 3 and upgraded.enemies[0].hp == 38
		and upgraded.events.any(func(event): return event.kind == "breach_bonus")
		and upgraded.events.all(func(event): return event.kind != "guard_break"))

func _test_ledger() -> void:
	var campaign := Run.new(42, ["bellHammer", _copy("closeShutters", true), "ashLedger"])
	campaign.enter(campaign.legal_rooms()[0])
	var state := rules.start(campaign.combat_options())
	var basic := _find(state, "closeShutters")
	_play(state, "bellHammer")
	_play(state, "closeShutters")
	_check("Ash Ledger shows the newest eligible discard with its upgrade",
		_find(state, "ashLedger").exhaust_candidate == "Close Shutters+")
	var ledger_played := _play(state, "ashLedger")
	var restored := Snapshot.restore(Snapshot.take(campaign, state.commands))
	_check("Ash Ledger Exhausts that same basic before its draw reshuffles the discard",
		ledger_played and state.player.block == 14 and _find(state, "closeShutters").is_empty()
		and state.piles.exhaust[0].uid == basic.uid and state.piles.exhaust[0].upgraded
		and not _find(state, "bellHammer").is_empty() and restored.ok and restored.combat == state)
	var powered := _start(["temperedBearing", "closeShutters", "ashLedger"], "corroded", ["copperLatch"])
	_play(powered, "temperedBearing")
	_play(powered, "closeShutters")
	_check("Exhausting a basic from discard leaves both played-Exhaust triggers ready",
		_play(powered, "ashLedger") and powered.energy == 0 and powered.piles.exhaust.size() == 1
		and rules.view(powered).exhaust_strength == 1 and not powered.relicUsed.copperLatch
		and powered.player.status.strength == 0)
	var no_basics := _start(["ashLedger", "hookAndBrace"])
	_play(no_basics, "hookAndBrace")
	_check("Ash Ledger still blocks and draws if the only discard is a nonbasic starter card",
		_find(no_basics, "ashLedger").exhaust_candidate.is_empty() and _play(no_basics, "ashLedger")
		and no_basics.player.block == 9 and no_basics.piles.exhaust.is_empty() and not _find(no_basics, "hookAndBrace").is_empty())

func _test_exhaust_power() -> void:
	var options := {"seed": 42, "encounter": "carillon_trial", "relics": ["copperLatch"],
		"deck": ["temperedBearing", "spareCasting", "tearTheClapper"]}
	var state := rules.start(options)
	_check("Tempered Bearing arms on entering play and grants immediate Block",
		_play(state, "temperedBearing") and state.player.block == 4 and rules.view(state).exhaust_strength == 1)
	_check("Spare Casting Exhausts, creates two Splinters, and fires Copper Latch and Tempered Bearing",
		_play(state, "spareCasting") and state.energy == 2 and state.player.status.strength == 1
		and state.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 2
		and rules.view(state).get("exhaust_strength", 0) == 0 and state.relicUsed.copperLatch)
	_play(state, "copperSplinter")
	_play(state, "copperSplinter")
	_check("Extra same-turn Exhausts do not repeat the Strength trigger",
		state.enemies[0].hp == 100 and state.player.status.strength == 1 and state.piles.exhaust.size() == 3)
	rules.dispatch(state, {"type": "end"})
	_play(state, "tearTheClapper")
	var after_attack: int = state.enemies[0].block
	_check("On the next turn the first Exhausting hit uses prior Strength, then grants the new point",
		rules.view(state).exhaust_strength == 1 and _play(state, "copperSplinter")
		and state.enemies[0].block == after_attack - 4 and state.player.status.strength == 2
		and state.events.filter(func(event): return event.kind == "exhaust_strength").size() == 2
		and rules.replay(options, state.commands) == state)
	var stacked := _start(["temperedBearing", _copy("temperedBearing", true), "spareCasting"])
	_play(stacked, "temperedBearing")
	_play(stacked, "temperedBearing")
	_check("Two active copies stack their Strength independently on the same Exhaust",
		stacked.player.block == 11 and rules.view(stacked).exhaust_strength == 2
		and _play(stacked, "spareCasting") and stacked.player.status.strength == 2
		and stacked.events.filter(func(event): return event.kind == "exhaust_strength").size() == 2)

func _test_cinder_maul() -> void:
	var state := _start(["spareCasting", "cinderMaul"])
	_play(state, "spareCasting")
	_play(state, "copperSplinter")
	var maul := _find(state, "cinderMaul")
	var forecast := rules.preview(state, maul, 0)
	_check("Cinder Maul counts both exhausted cards, then uses the new Block for its attack",
		forecast[0].amount == 9 and _play(state, "cinderMaul") and state.player.block == 9 and state.enemies[0].hp == 26)
	var upgraded := _start([_copy("cinderMaul", true)])
	upgraded.player.block = 40
	upgraded.player.status.dexterity = 1
	_check("Cinder Maul+ caps the damage bonus and keeps all Block available",
		_play(upgraded, "cinderMaul") and upgraded.player.block == 45 and upgraded.enemies[0].hp == 25)

func _test_cinderwork_campaign() -> void:
	var legacy := Run.new(42, [], 3, 0, Characters.LAST_LIGHT_REWARDS_VERSION)
	var expanded := Run.new(42)
	var old_pool := legacy._reward_pool()
	var new_pool := expanded._reward_pool()
	_check("v34 adds six draftable Bellkeeper cards beside the same starter and neutral pool",
		old_pool.size() == 26 and new_pool.size() == 32 and old_pool.all(func(id): return id in new_pool)
		and expanded.initial_deck == legacy.initial_deck
		and expanded._draftable_cards(Characters.NEUTRAL) == legacy._draftable_cards(Characters.NEUTRAL))
	var newer_card_in_old_save := Run.new(42, ["ashLedger"], 3, 0, Characters.LAST_LIGHT_REWARDS_VERSION)
	_check("v33 saves and other classes reject Cinderwork cards",
		not Snapshot.restore(Snapshot.take(newer_card_in_old_save)).ok and not rules.setup_error({"seed": 42,
			"deck": ["ashLedger"], "encounter": "corroded", "character": Characters.GLASSWRIGHT}).is_empty())
	var normal_old := legacy._reward_cards(false)
	var normal_new := expanded._reward_cards(false)
	var elite_old := legacy._reward_cards(true)
	var elite_new := expanded._reward_cards(true)
	var shop_old := legacy._shop_cards()
	var shop_new := expanded._shop_cards()
	_check("The class expansion shares draw counts and neutral offers with the legacy pool",
		normal_old.size() == normal_new.size() and elite_old[2] == elite_new[2]
		and shop_old[2] == shop_new[2] and legacy.state.rng == expanded.state.rng)

func _initialize() -> void:
	if not rules.validation_error.is_empty():
		push_error(rules.validation_error)
		quit(1)
		return
	var rewards: Dictionary = Rewards.cards()
	var all_cards: Dictionary = Content.cards()
	var bell_cards := all_cards.keys().filter(func(id):
		return not all_cards[id].has("character") and not all_cards[id].get("combat_only", false))
	_check("all twenty-two added cards are included in the thirty-six Bellkeeper definitions",
		rewards.size() == 22 and bell_cards.size() == 36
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
		_check(id + " preset starts with the complete deck and five cards in hand",
			not demo.is_empty() and demo["nextUid"] == deck.size() + 1 and demo["piles"]["hand"].size() == 5)
	_test_breach()
	_test_ledger()
	_test_exhaust_power()
	_test_cinder_maul()
	_test_cinderwork_campaign()
	if OS.get_cmdline_user_args().has("--boss-probe"):
		_boss_probe()
	print("Bellkeeper reward checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)
