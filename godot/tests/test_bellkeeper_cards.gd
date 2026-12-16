extends SceneTree

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Rewards = preload("res://scripts/bellkeeper_cards.gd")
const CardRevisions = preload("res://scripts/card_revisions.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Tactics = preload("res://tests/tactical_policy.gd")

const EXPECTED_CHECKS := 324
# The cards as they were before the Recast rework; test_bell_foundry.gd checks the new ones.
const OLD := Characters.BELL_FOUNDRY_VERSION - 1

var rules := Rules.new(Content.cards(OLD))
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
	var expanded := Run.new(42, [], 3, 0, Characters.CINDERWORK_REWARDS_VERSION)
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

func _copper(deck: Array, encounter := "sexton") -> Dictionary:
	var state := _start(deck, encounter)
	state.energy = 12
	for enemy in state.enemies:
		enemy.block = 0
		enemy.hp = 60
		enemy.maxHp = 60
	return state

func _amounts(effects: Array) -> Array:
	var found := []
	for effect in effects:
		if effect.has("amount"):
			found.append(effect.amount)
		found.append_array(_amounts(effect.get("effects", [])))
	return found

func _test_card_revisions() -> void:
	var before := Content.cards(Characters.LONG_WATCH_REWARDS_VERSION)
	var after := Content.cards(Characters.CARD_BALANCE_VERSION)
	_check("version 99 runs keep the old Deep Toll", before.deepToll.effects[0].amount == 14
		and before.deepToll.upgrade.effects[0].amount == 17 and after.deepToll.effects[0].amount == 18
		and after.deepToll.upgrade.effects[0].amount == 22)
	var changed: Array = after.keys().filter(func(id): return before[id] != after[id])
	_check("version 100 changes only ten cards: %s" % ", ".join(changed), changed.size() == 10 and before.keys() == after.keys())
	for id in changed:
		var old: Dictionary = before[id]
		var same := old.merged({"effects": after[id].effects, "upgrade": after[id].upgrade}, true)
		_check("%s changes only its effects" % old.name, same == after[id])
	# Every number on the old cards, base then upgraded. A wrong one would break saves from version 92 to 99.
	var printed := {"shearPin": [4, 7, 6, 10], "patchedHull": [6, 1, 9, 1], "meltDown": [5, 4, 7, 5], "deepToll": [14, 17],
		"glassColdChisel": [7, 5, 9, 7], "glassColdStart": [6, 2, 8, 3], "glassRadiantShard": [6, 9],
		"glassCoolingRack": [4, 6], "glassFlashover": [5, 8], "glassSparkShower": [4, 6]}
	for id in printed:
		_check("%s keeps its earlier values" % before[id].name,
			_amounts(before[id].effects) + _amounts(before[id].upgrade.effects) == printed[id])
	before.deepToll.effects[0].amount = 99
	_check("old values cannot be edited through a copy",
		Content.cards(Characters.LONG_WATCH_REWARDS_VERSION).deepToll.effects[0].amount == 14)
	var history := [{"version": 9, "cards": {"a": {"amount": 2}}}, {"version": 5, "cards": {"a": {"amount": 1}}}]
	for case in [[4, 1], [5, 2], [8, 2], [9, 3]]:
		_check("version %d uses the value of its time" % case[0],
			CardRevisions.apply({"a": {"amount": 3}}, case[0], history).a.amount == case[1])
	for case in [[Characters.LONG_WATCH_REWARDS_VERSION, 14], [Characters.CARD_BALANCE_VERSION, 18]]:
		var run := Run.new(42, ["deepToll", "deepToll", "deepToll", "deepToll", "deepToll"], 3, 0, case[0])
		run.enter(run.legal_rooms()[0])
		var era := Rules.new(Content.cards(case[0]))
		var fight: Dictionary = era.start(run.combat_options())
		var target: Dictionary = fight.enemies[0]
		var total: int = target.hp + target.block
		era.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid, "target": 0})
		var restored := Snapshot.restore(Snapshot.take(run, fight.commands))
		_check("a version %d save replays Deep Toll for %d" % case, restored.ok and restored.combat == fight
			and total - fight.enemies[0].hp - fight.enemies[0].block == case[1])

func _test_copperwork() -> void:
	var pin := _copper(["shearPin"])
	pin.enemies[0].block = 6
	_check("Shear Pin removes 5 Block before dealing 8", _play(pin, "shearPin") and pin.enemies[0].block == 0 and pin.enemies[0].hp == 53)
	var hull := _copper(["patchedHull"])
	_check("Patched Hull gives 7 Block and a Splinter", _play(hull, "patchedHull") and hull.player.block == 7
		and hull.piles.hand.map(func(item): return item.card) == ["copperSplinter"])

	for case in [[0, false, 7], [4, false, 11], [14, false, 17], [14, true, 23], [20, true, 23]]:
		var scrap := _copper([_copy("scrapHammer", case[1])])
		for index in range(case[0]):
			scrap.piles.exhaust.append({"card": "copperSplinter", "upgraded": false, "uid": 700 + index})
		var forecast: Array = rules.preview(scrap, _find(scrap, "scrapHammer"), 0)
		_check("Scrap Hammer deals %d with %d Exhausted cards" % [case[2], case[0]], forecast[0].amount == case[2]
			and _play(scrap, "scrapHammer") and scrap.enemies[0].hp == 60 - case[2])

	var toll := _copper(["deepToll", _copy("deepToll", true)])
	toll.player.status.strength = 2
	var uids: Array = toll.piles.hand.map(func(item): return item.uid)
	var upgraded_first: bool = toll.piles.hand[0].upgraded
	_check("Deep Toll previews its Strength", rules.preview(toll, toll.piles.hand[0], 0)[0].amount == (32 if upgraded_first else 24))
	rules.dispatch(toll, {"type": "play", "uid": uids[0], "target": 0})
	_check("Deep Toll counts Strength 3 times, or 5 when upgraded", toll.enemies[0].hp == 60 - (32 if upgraded_first else 24))
	rules.dispatch(toll, {"type": "play", "uid": uids[1], "target": 0})
	_check("both copies of Deep Toll deal 56 in total", toll.enemies[0].hp == 4)

	var melt := _copper(["meltDown", "bellHammer"])
	for index in range(3):
		melt.piles.hand.append({"card": "copperSplinter", "upgraded": false, "uid": 700 + index})
	melt.player.status.dexterity = 1
	_check("Melt Down Exhausts only the Splinters in hand for 4 Block each", _play(melt, "meltDown")
		and melt.player.block == 8 + 12 and melt.piles.exhaust.size() == 3
		and melt.piles.hand.map(func(item): return item.card) == ["bellHammer"])
	var plain := _copper(["meltDown"])
	_check("Melt Down without Splinters is only Block", _play(plain, "meltDown") and plain.player.block == 7
		and plain.events.all(func(event): return event.kind != "smelt"))

	var honed := _copper(["honedCopper", _copy("honedCopper", true)])
	_play(honed, "honedCopper")
	_play(honed, "honedCopper")
	var splinter := _find(honed, "copperSplinter")
	_check("two Honed Coppers add 5 damage and the card shows it", honed.piles.hand.size() == 4 and splinter.effects[0].amount == 8
		and rules.preview(honed, splinter, 0)[0].amount == 8 and _play(honed, "copperSplinter") and honed.enemies[0].hp == 52)
	_check("the Splinter definition itself is unchanged", rules.definitions.copperSplinter.effects[0].amount == 3)

	var hopper := _copper(["filingsHopper", "filingsHopper"])
	_play(hopper, "filingsHopper")
	_check("Filings Hopper waits for the next turn", hopper.piles.hand.size() == 1)
	_play(hopper, "filingsHopper")
	hopper.player.block = 99
	rules.dispatch(hopper, {"type": "end"})
	_check("each Filings Hopper creates a Splinter at the start of the turn",
		hopper.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 2)

	var rhythm := _copper(["breakersRhythm", "shearPin", "shearPin", "bellHammer"])
	_play(rhythm, "breakersRhythm")
	_play(rhythm, "bellHammer")
	_check("Breaker's Rhythm needs a break", rhythm.player.block == 4 and rules.view(rhythm).break_guard == 5)
	rhythm.enemies[0].block = 5
	_play(rhythm, "shearPin")
	_check("the first break each turn gives 5 Block", rhythm.player.block == 9 and not rules.view(rhythm).has("break_guard"))
	rhythm.enemies[0].block = 5
	_play(rhythm, "shearPin")
	_check("a second break the same turn gives nothing", rhythm.player.block == 9)
	rhythm.player.block = 99
	rules.dispatch(rhythm, {"type": "end"})
	_check("Breaker's Rhythm is ready again next turn", rules.view(rhythm).break_guard == 5)

	for case in [["shearPin", 0, 49], ["patchedHull", 10, 60], ["breakersRhythm", 5, 60], ["meltDown", 9 + 5, 60], ["filingsHopper", 0, 60]]:
		var better := _copper([_copy(case[0], true)])
		if case[0] == "meltDown":
			better.piles.hand.append({"card": "copperSplinter", "upgraded": true, "uid": 700})
		_check("%s+ has its upgraded values" % case[0], _play(better, case[0]) and better.player.block == case[1]
			and better.enemies[0].hp == case[2] and better.energy == (12 if case[0] == "filingsHopper" else 11)
			and rules.view(better).get("break_guard", 0) == (8 if case[0] == "breakersRhythm" else 0))

	var early := _copper(["filingsHopper"])
	_play(early, "filingsHopper")
	for index in range(5):
		early.piles.draw.append({"card": "bellHammer", "upgraded": false, "uid": 700 + index})
	early.player.block = 99
	rules.dispatch(early, {"type": "end"})
	_check("the Hopper's Splinter arrives before the draw", early.piles.hand.size() == 6 and early.piles.hand[0].card == "copperSplinter")

	var quiet := _copper(["temperedBearing", "meltDown", "copperSplinter"])
	_play(quiet, "temperedBearing")
	_play(quiet, "meltDown")
	_check("melting a Splinter does not trigger Tempered Bearing", quiet.piles.exhaust.size() == 1 and quiet.player.status.strength == 0)

	var strip := _copper(["breakersRhythm", "breachPlate", "bellHammer"], "rookery")
	_play(strip, "breakersRhythm")
	strip.enemies[0].block = 5
	_check("a break without damage counts", _play(strip, "breachPlate") and strip.player.block == 4 + 5 + 5)
	var kill := _copper(["breakersRhythm", "bellHammer"], "rookery")
	_play(kill, "breakersRhythm")
	kill.enemies[0].block = 2
	kill.enemies[0].hp = 3
	_check("a killing blow through Block counts", _play(kill, "bellHammer") and kill.enemies[0].hp == 0 and kill.player.block == 9)

	for bad in [["scrapHammer", {"kind": "attack_exhaust", "amount": 7, "bonus": 1}], ["deepToll", {"kind": "attack_heavy", "amount": 14, "bonus": 1}],
			["meltDown", {"kind": "smelt", "amount": 0}], ["patchedHull", {"kind": "turn_splinter", "amount": 1}],
			["patchedHull", {"kind": "splinter_power", "amount": 1}], ["patchedHull", {"kind": "break_guard", "amount": 1}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s is rejected" % bad[1].kind, Rules.new(definitions).validation_error.ends_with(bad[0]))

	var prior := Run.new(42, [], 3, 0, Characters.OPEN_SKY_REWARDS_VERSION)
	var current := Run.new(42, [], 3, 0, Characters.COPPERWORK_REWARDS_VERSION)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v95 adds exactly eight Bellkeeper offers", old_pool.size() == 32 and added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().copperwork)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.STARREADER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v95 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.OPEN_SKY_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.COPPERWORK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().copperwork, 3, 0, Characters.COPPERWORK_REWARDS_VERSION)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.OPEN_SKY_REWARDS_VERSION
	_check("v94 rejects a version 95 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v95 campaign fight restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["smelt", "turn_splinter", "break_guard"]))

func _end_safely(state: Dictionary) -> void:
	state.player.block = 99
	rules.dispatch(state, {"type": "end"})
	state.energy = 12
	for enemy in state.enemies:
		enemy.block = 0
		enemy.hp = 60
	state.player.block = 0
	for key in state.player.status:
		state.player.status[key] = 0

func _test_long_watch() -> void:
	var swing := _copper(["swungBell", "bracedBeam", "bellHammer"])
	for case in [[0, 7], [1, 11], [2, 15], [3, 19], [4, 19]]:
		var bell := _find(swing, "swungBell")
		_check("Swung Bell previews %d damage after %d turns held" % [case[1], case[0]], bell.get("held", 0) == case[0]
			and rules.preview(swing, bell, 0)[0].amount == case[1])
		if case[0] < 4:
			_end_safely(swing)
	_check("Swung Bell+ bonus and Braced Beam stop at their limits", _play(swing, "swungBell") and swing.enemies[0].hp == 60 - 19
		and _play(swing, "bracedBeam") and swing.player.block == 6 + 9)
	_check("playing a card starts its count again", swing.piles.discard.all(func(item): return not item.has("held")))
	_check("a card without Retain is never held", swing.piles.values().all(func(pile):
		return pile.all(func(item): return item.card != "bellHammer" or not item.has("held"))))

	var ropes := _copper(["checkTheRopes", "windTheWorks", "greatBell", "hangingWeight", "bellHammer"])
	_play(ropes, "checkTheRopes")
	_play(ropes, "windTheWorks")
	_check("Wind counts as extra turns for every Retain card in hand", ropes.player.block == 8 and _find(ropes, "greatBell").held == 2
		and _find(ropes, "hangingWeight").held == 2 and not _find(ropes, "bellHammer").has("held")
		and ropes.piles.exhaust.size() == 1)
	_check("Great Bell deals 31 after two turns", rules.preview(ropes, _find(ropes, "greatBell"), 0)[0].amount == 31
		and _play(ropes, "greatBell") and ropes.enemies[0].hp == 29)
	var wound := _copper([_copy("windTheWorks", true), "swungBell"])
	_check("Wind the Works+ winds 3 and draws before it winds", _play(wound, "windTheWorks") and _find(wound, "swungBell").held == 3)
	var fresh := _copper(["windTheWorks"])
	fresh.piles.draw = [{"card": "swungBell", "upgraded": false, "uid": 900}, {"card": "bellHammer", "upgraded": false, "uid": 901}]
	_check("Wind the Works winds a card it just drew", _play(fresh, "windTheWorks") and fresh.piles.hand.size() == 2
		and _find(fresh, "swungBell").held == 1)
	var empty := _copper(["checkTheRopes", "bellHammer"])
	_check("Wind with no Retain card does nothing", _play(empty, "checkTheRopes") and empty.events.all(func(event): return event.kind != "wind"))

	var peal := _copper(["fullPeal"], "rookery")
	_end_safely(peal)
	_check("Full Peal deals 8 to every enemy after one turn", _play(peal, "fullPeal") and peal.enemies.all(func(enemy): return enemy.hp == 52))

	var watch := _copper(["longWatch", _copy("longWatch", true), "latchkey", "hangingWeight", "bellHammer"])
	_play(watch, "longWatch")
	_play(watch, "longWatch")
	_check("Long Watch gives only its own Block at first", watch.player.block == 7 and rules.view(watch).held_guard == 15)
	_play(watch, "bellHammer")
	_check("a card that was not held does not trigger Long Watch", watch.player.block == 7)
	_end_safely(watch)
	_play(watch, "bellHammer")
	_play(watch, "latchkey")
	_check("the first held card triggers every copy, whatever it does", watch.player.block == 15 and not rules.view(watch).has("held_guard"))
	_play(watch, "hangingWeight")
	_check("a second held card the same turn gives nothing", watch.player.block == 15)
	_end_safely(watch)
	_check("Long Watch is ready again next turn", rules.view(watch).held_guard == 15)

	var heart := _copper(["clockworkHeart", "swungBell"])
	_play(heart, "clockworkHeart")
	_check("Clockwork Heart waits for the next turn", heart.player.block == 5 and not _find(heart, "swungBell").has("held"))
	_end_safely(heart)
	_check("Clockwork Heart counts a kept card twice", _find(heart, "swungBell").held == 2)
	var late := _copper(["clockworkHeart", "swungBell", "greatBell", "swungBell", "greatBell", "swungBell", "greatBell", "swungBell"])
	if _find(late, "clockworkHeart").is_empty():
		late.piles.hand.append({"card": "clockworkHeart", "upgraded": false, "uid": 900})
	_play(late, "clockworkHeart")
	var kept: Array = late.piles.hand.map(func(item): return item.uid)
	_end_safely(late)
	_check("cards drawn this turn are not wound by Clockwork Heart", late.piles.hand.size() > kept.size()
		and late.piles.hand.all(func(item): return item.get("held", 0) == (2 if item.uid in kept else 0)))

	for case in [["swungBell", 46, 0], ["bracedBeam", 60, 12], ["checkTheRopes", 60, 11], ["windTheWorks", 60, 0],
			["longWatch", 60, 4], ["fullPeal", 49, 0], ["greatBell", 31, 0], ["clockworkHeart", 60, 9]]:
		var better := _copper([_copy(case[0], true)])
		if case[0] in ["swungBell", "bracedBeam", "fullPeal", "greatBell"]:
			better.piles.hand[0]["held"] = 1
		_check("%s+ has its upgraded values" % case[0], _play(better, case[0]) and better.enemies[0].hp == case[1] and better.player.block == case[2])
	for case in [["swungBell", 24], ["greatBell", 49], ["fullPeal", 19]]:
		var full := _copper([_copy(case[0], true)])
		full.piles.hand[0]["held"] = 9
		_check("%s+ stops at %d damage" % case, rules.preview(full, _find(full, case[0]), 0)[0].amount == case[1])

	for case in [["greatBell", 39], ["fullPeal", 14]]:
		var base := _copper([case[0]])
		base.piles.hand[0]["held"] = 9
		_check("%s stops at %d damage" % case, rules.preview(base, _find(base, case[0]), 0)[0].amount == case[1])
	var beam := _copper([_copy("bracedBeam", true)])
	beam.piles.hand[0]["held"] = 9
	beam.player.status.dexterity = 2
	_check("Braced Beam+ stops at 12 extra Block and adds Dexterity once", _play(beam, "bracedBeam") and beam.player.block == 8 + 12 + 2)
	var aimed := _copper(["swungBell"])
	_check("a held attack needs a target", _find(aimed, "swungBell").target and not rules.dispatch(aimed,
		{"type": "play", "uid": _find(aimed, "swungBell").uid, "target": null}).ok)
	var nimble := _copper(["longWatch", _copy("bracedBeam", true)])
	_play(nimble, "longWatch")
	_end_safely(nimble)
	nimble.player.status.dexterity = 2
	_check("Long Watch adds Dexterity and answers upgraded Skills", rules.view(nimble).held_guard == 8
		and _play(nimble, "bracedBeam") and nimble.player.block == 8 + 4 + 2 + 8)
	var twin := _copper(["clockworkHeart", "clockworkHeart", "swungBell"])
	_play(twin, "clockworkHeart")
	_play(twin, "clockworkHeart")
	_end_safely(twin)
	_check("two Clockwork Hearts both wind", _find(twin, "swungBell").held == 3
		and twin.events.filter(func(event): return event.kind == "wind" and event.source == "Clockwork Heart").size() == 2)

	var Lab := preload("res://scripts/combat_lab.gd")
	for case in [[0, "Deal 15 damage\n+8 per turn held (max +24)"], [2, "Deal 31 damage\nHeld 2: +16 of 24"], [5, "Deal 39 damage\nHeld 5: +24 (full)"]]:
		var face := _copper(["greatBell"])
		if case[0] > 0:
			face.piles.hand[0]["held"] = case[0]
		_check("Great Bell shows its value after %d turns" % case[0],
			Lab.effect_text(Lab.held_effects(_find(face, "greatBell")), rules.definitions) == case[1])

	for bad in [["swungBell", {"kind": "attack_held", "amount": 7, "bonus": 4}], ["bracedBeam", {"kind": "block_held", "amount": 6, "bonus": 0, "limit": 9}],
			["checkTheRopes", {"kind": "wind", "amount": 0}], ["checkTheRopes", {"kind": "held_guard", "amount": 1}],
			["checkTheRopes", {"kind": "turn_wind", "amount": 1}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], Rules.new(definitions).validation_error.ends_with(bad[0]))

	var prior := Run.new(42, [], 3, 0, Characters.KEPT_STARS_REWARDS_VERSION)
	var current := Run.new(42, [], 3, 0, Characters.LONG_WATCH_REWARDS_VERSION)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v99 adds exactly eight Bellkeeper offers", old_pool.size() == 40 and added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().longwatch)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.STARREADER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v99 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.KEPT_STARS_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.LONG_WATCH_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().longwatch, 3, 0, Characters.LONG_WATCH_REWARDS_VERSION)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.KEPT_STARS_REWARDS_VERSION
	_check("v98 rejects a version 99 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if (not card.get("retain", false) or card.get("held", 0) > 0) \
					and era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v99 campaign fight with held cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["wind", "held_guard"]))

func _vulnerable(state: Dictionary) -> Array:
	return state.enemies.map(func(enemy): return enemy.status.vulnerable)

func _test_faultline() -> void:
	var tap := _copper(["hairlineTap", "splitTheSeam"])
	_check("Split the Seam hits a sound target for 8", _play(tap, "splitTheSeam") and tap.enemies[0].hp == 52)
	_check("Hairline Tap hits for 6, then leaves 1 Vulnerable", _play(tap, "hairlineTap") and tap.enemies[0].hp == 46 and _vulnerable(tap) == [1])
	var seam := _copper(["hairlineTap", "splitTheSeam", "bringItDown"])
	_play(seam, "hairlineTap")
	seam.enemies[0].hp = 100
	_play(seam, "splitTheSeam")
	_check("Vulnerable adds 5 to Split the Seam, then raises it by half", seam.enemies[0].hp == 100 - 19)
	_play(seam, "bringItDown")
	_check("Bring It Down hits a Vulnerable target for 37", seam.enemies[0].hp == 100 - 19 - 37)

	var pair := _copper(["hairlineTap", "splitTheSeam", "shoreUp", "shoreUp"], "rookery")
	_play(pair, "shoreUp")
	_check("Shore Up gives 8 Block with no Vulnerable enemy", pair.player.block == 8)
	_play(pair, "hairlineTap", 1)
	_play(pair, "splitTheSeam", 0)
	_check("the bonus looks only at its own target", pair.enemies[0].hp == 52)
	pair.player.status.dexterity = 1
	_play(pair, "shoreUp")
	_check("Cracked needs any Vulnerable enemy, and Dexterity counts for both gains", pair.player.block == 8 + 9 + 5)
	pair.piles.hand.append({"card": "shoreUp", "upgraded": false, "uid": 900})
	pair.enemies[1].hp = 0
	_play(pair, "shoreUp")
	_check("a dead Vulnerable enemy does not count", pair.player.block == 22 + 9)

	var widen := _copper(["widenTheFault", _copy("widenTheFault", true), "hairlineTap", "closeShutters", "closeShutters"])
	widen.piles.draw = widen.piles.hand.filter(func(item): return item.card == "closeShutters")
	widen.piles.hand = widen.piles.hand.filter(func(item): return item.card != "closeShutters")
	_play(widen, "widenTheFault")
	_check("Widen the Fault applies 1 Vulnerable, doubles it and draws 1", _vulnerable(widen) == [2] and widen.piles.hand.size() == 3
		and widen.piles.exhaust.size() == 1 and widen.energy == 12)
	_play(widen, "widenTheFault")
	_check("a second copy doubles the whole stack", _vulnerable(widen) == [6])

	var shock := _copper(["groundShock"], "rookery")
	_play(shock, "groundShock")
	_check("Ground Shock hits every enemy for 7 before its Vulnerable", shock.enemies.all(func(enemy): return enemy.hp == 53) and _vulnerable(shock) == [1, 1])

	var wall := _copper([_copy("rubbleWall", true), "rubbleWall", "groundShock", "hairlineTap", "splitTheSeam"])
	_play(wall, "rubbleWall")
	_play(wall, "rubbleWall")
	_check("Rubble Wall and its upgrade give 6 and 8 Block", wall.player.block == 14 and rules.view(wall).fault_guard == 12)
	_play(wall, "splitTheSeam")
	_check("a card without Vulnerable does not move Rubble Wall", wall.player.block == 14)
	_play(wall, "groundShock")
	_check("each copy pays once when a card applies Vulnerable", wall.player.block == 26 and not rules.view(wall).has("fault_guard"))
	_play(wall, "hairlineTap")
	_check("Rubble Wall pays only once a turn", wall.player.block == 26)
	_end_safely(wall)
	_check("Rubble Wall is ready again next turn", rules.view(wall).fault_guard == 12)

	var fading := _copper(["hairlineTap"])
	_play(fading, "hairlineTap")
	_end_safely(fading)
	_check("enemy Vulnerable normally fades", _vulnerable(fading) == [0])
	var tremor := _copper(["endlessTremor", "hairlineTap"], "rookery")
	_play(tremor, "endlessTremor")
	_play(tremor, "hairlineTap", 1)
	tremor.enemies[0].status.weak = 2
	tremor.player.status.vulnerable = 2
	tremor.player.block = 99
	rules.dispatch(tremor, {"type": "end"})
	_check("Endless Tremor keeps enemy Vulnerable but lets Weak fade", _vulnerable(tremor) == [1, 2] and tremor.enemies[0].status.weak == 1
		and rules.view(tremor).vulnerable_hold)
	_check("your own Vulnerable still fades", tremor.player.status.vulnerable < 2)

	var pouch := _start(["rubbleWall", "bellHammer"], "sexton", ["rivetPouch"])
	_play(pouch, "rubbleWall")
	_play(pouch, "bellHammer")
	_check("Vulnerable from a relic does not move Rubble Wall", _vulnerable(pouch) == [1] and pouch.player.block == 6)
	var flask: Dictionary = rules.start({"seed": 42, "encounter": "sexton", "deck": ["rubbleWall"], "relics": [], "potions": ["tarnishDraught"]})
	_play(flask, "rubbleWall")
	_check("Vulnerable from a potion does not move Rubble Wall", rules.dispatch(flask, {"type": "potion", "slot": 0}).ok
		and _vulnerable(flask) == [2] and flask.player.block == 6)
	var smelter := _start(["widenTheFault"], "reflux_smelter")
	_play(smelter, "widenTheFault")
	_check("doubling Vulnerable counts as applying it, so a Reflux enemy returns both", smelter.enemies[0].status.vulnerable == 2
		and smelter.player.status.vulnerable == 2)
	var twice := _copper(["endlessTremor", "endlessTremor"])
	_play(twice, "endlessTremor")
	_play(twice, "endlessTremor")
	twice.player.block = 99
	rules.dispatch(twice, {"type": "end"})
	_check("a second Endless Tremor changes nothing about the hold", _vulnerable(twice) == [2])
	var nimble := _copper(["rubbleWall", "hairlineTap"])
	_play(nimble, "rubbleWall")
	nimble.player.status.dexterity = 2
	var promised: int = rules.view(nimble).fault_guard
	_play(nimble, "hairlineTap")
	_check("Dexterity raises Rubble Wall, and the view says so", promised == 7 and nimble.player.block == 13)
	var deep := _copper([_copy("widenTheFault", true), "closeShutters", "closeShutters", "closeShutters"])
	deep.piles.draw = deep.piles.hand.filter(func(item): return item.card == "closeShutters")
	deep.piles.hand = deep.piles.hand.filter(func(item): return item.card != "closeShutters")
	_play(deep, "widenTheFault")
	_check("Widen the Fault+ draws 2", deep.piles.hand.size() == 2)
	var costs := Content.cards(OLD)
	_check("the Faultline cards cost what they say", ["hairlineTap", "splitTheSeam", "shoreUp", "widenTheFault", "groundShock", "rubbleWall",
		"bringItDown", "endlessTremor"].map(func(id): return costs[id].cost) == [1, 1, 1, 0, 1, 1, 2, 1])
	for plan in [["hairlineTap", "bringItDown"], ["widenTheFault", "splitTheSeam"], ["groundShock", "bringItDown"], ["endlessTremor", "bringItDown"], ["rubbleWall", "hairlineTap"]]:
		var duel := _copper(plan)
		duel.energy = 3
		duel.enemies[0].hp = 100
		var pick := Tactics.choose(rules.view(duel))
		_check("the bot plays %s before %s" % plan, _find(duel, plan[0]).uid == pick.get("uid", -1))

	for case in [["hairlineTap", 52, 0, 2], ["splitTheSeam", 50, 0, 0], ["shoreUp", 60, 10, 0], ["widenTheFault", 60, 0, 2],
			["groundShock", 50, 0, 1], ["rubbleWall", 60, 8, 0], ["bringItDown", 41, 0, 0], ["endlessTremor", 60, 6, 1]]:
		var better := _copper([_copy(case[0], true)])
		_check("%s+ has its upgraded values" % case[0], _play(better, case[0]) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and _vulnerable(better) == [case[3]])
	var cracked := _copper(["hairlineTap", _copy("splitTheSeam", true), _copy("shoreUp", true), _copy("bringItDown", true)])
	_play(cracked, "hairlineTap")
	cracked.enemies[0].hp = 200
	_play(cracked, "splitTheSeam")
	_play(cracked, "bringItDown")
	_play(cracked, "shoreUp")
	_check("upgraded bonuses are 7, 14 and 6", cracked.enemies[0].hp == 200 - 25 - 49 and cracked.player.block == 16)
	for bad in [["splitTheSeam", {"kind": "attack_fault", "amount": 5, "bonus": 0}], ["shoreUp", {"kind": "cracked", "effects": []}],
			["widenTheFault", {"kind": "double_vulnerable", "amount": 2}], ["rubbleWall", {"kind": "fault_guard", "amount": 0}],
			["shoreUp", {"kind": "fault_guard", "amount": 3}], ["endlessTremor", {"kind": "vulnerable_hold", "amount": 2}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.LONG_NIGHT_REWARDS_VERSION)
	var current := Run.new(42, [], 3, 0, Characters.FAULTLINE_REWARDS_VERSION)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v104 adds exactly eight Bellkeeper offers", old_pool.size() == 48 and added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().faultline)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.STARREADER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v104 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.LONG_NIGHT_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.FAULTLINE_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().faultline, 3, 0, Characters.FAULTLINE_REWARDS_VERSION)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.LONG_NIGHT_REWARDS_VERSION
	_check("v103 rejects a version 104 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v104 campaign fight with Cracked cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["cracked", "fault_guard"]))

func _test_pealwork() -> void:
	var plain := _start(["bellHammer"])
	_check("a fight with no Pealing card keeps no play count", not plain.has("turnPlays") and not rules.view(plain).has("turn_plays"))

	var ring := _copper(["changeRinger", "changeRinger", "bellHammer"])
	_check("Change Ringer played first hits for 7 only", _play(ring, "changeRinger") and ring.enemies[0].hp == 53
		and rules.view(ring).turn_plays == 1 and not ring.events.any(func(event): return event.kind == "peal"))
	var before := ring.duplicate(true)
	_check("Change Ringer previews its Pealing hit as the second card", rules.preview(ring, _find(ring, "changeRinger"), 0).map(func(hit): return hit.amount) == [7, 4]
		and ring == before)
	ring.enemies[0].hp = 60
	_play(ring, "changeRinger")
	_check("Change Ringer as the second card hits for 7 and 4", ring.enemies[0].hp == 49 and rules.view(ring).turn_plays == 2
		and ring.events.filter(func(event): return event.kind == "peal").size() == 1)
	ring.player.block = 99
	rules.dispatch(ring, {"type": "end"})
	_check("the play count starts again each turn", rules.view(ring).turn_plays == 0)

	var vial := rules.start({"seed": 42, "encounter": "sexton", "deck": ["ropeSally", "ropeSally", "bellHammer"], "relics": [], "potions": ["sparkVial"]})
	vial.energy = 12
	var drank: bool = rules.dispatch(vial, {"type": "potion", "slot": 0}).ok
	_check("the Spark Vial is drunk", drank and vial.energy == 14 and vial.potions[0] == null)
	_play(vial, "ropeSally")
	_check("a potion is not a played card, so Rope Sally played first blocks 7 only", vial.player.block == 7 and rules.view(vial).turn_plays == 1)
	_play(vial, "ropeSally")
	_check("Rope Sally as the second card blocks 7 and 4", vial.player.block == 18)

	var caller := _copper(["callChange", "callChange"])
	var energy: int = caller.energy
	_play(caller, "callChange")
	_check("Call Change played first makes a Copper Splinter and no Energy", caller.energy == energy
		and caller.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 1)
	_play(caller, "copperSplinter")
	_play(caller, "callChange")
	_check("a Copper Splinter counts, so the second Call Change refunds 1 Energy", caller.energy == energy + 1
		and caller.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 1)

	var tenor := _copper(["tenorStrike", "tenorStrike", "bellHammer", "bellHammer"])
	tenor.piles.draw = [rules._add_card(tenor, "closeShutters")]
	_play(tenor, "tenorStrike")
	_check("Tenor Strike played first hits for 4 and draws nothing", tenor.enemies[0].hp == 56 and tenor.piles.hand.size() == 3)
	_play(tenor, "bellHammer")
	tenor.enemies[0].hp = 60
	_play(tenor, "tenorStrike")
	_check("Tenor Strike as the third card hits for 4 and draws 1", tenor.enemies[0].hp == 56
		and tenor.piles.hand.size() == 2 and tenor.piles.hand.any(func(item): return item.card == "closeShutters"))

	var tower := _copper(["roundOfBells", "plainHunt", "bellHammer", "bellHammer"], "rookery")
	var hunt := _copper(["plainHunt"], "rookery")
	_check("Plain Hunt played first blocks 8 and makes no enemy Vulnerable", _play(hunt, "plainHunt") and hunt.player.block == 8 and _vulnerable(hunt) == [0, 0])
	_play(tower, "bellHammer")
	_play(tower, "plainHunt")
	_check("Plain Hunt as the second card blocks 8 and makes every enemy Vulnerable", tower.player.block == 8 and _vulnerable(tower) == [1, 1])
	for enemy in tower.enemies:
		enemy.hp = 60
		enemy.status.vulnerable = 0
	_play(tower, "roundOfBells")
	_check("Round of Bells as the third card hits its target 3 twice and 3 twice more", tower.enemies[0].hp == 48 and tower.enemies[1].hp == 60)
	var early := _copper(["roundOfBells"])
	_check("Round of Bells played first hits 3 twice only", _play(early, "roundOfBells") and early.enemies[0].hp == 54)

	var grand := _copper(["grandsire", "grandsire", "quarterPeal", "bellHammer", "bellHammer"])
	grand.piles.draw = [rules._add_card(grand, "closeShutters"), rules._add_card(grand, "closeShutters")]
	_play(grand, "bellHammer")
	_play(grand, "bellHammer")
	grand.enemies[0].hp = 60
	_play(grand, "grandsire")
	_check("Grandsire as the third card hits for 20 only", grand.enemies[0].hp == 40)
	var left: int = grand.energy
	_play(grand, "quarterPeal")
	_check("Quarter Peal as the fourth card draws 2, gains 2 Energy and Exhausts", grand.energy == left + 2
		and grand.piles.hand.size() == 3 and grand.piles.exhaust.any(func(item): return item.card == "quarterPeal"))
	grand.enemies[0].hp = 60
	_play(grand, "grandsire")
	_check("Grandsire as the fifth card hits for 20 and 12", grand.enemies[0].hp == 28)

	for case in [["changeRinger", 51, 0], ["ropeSally", 60, 9], ["tenorStrike", 54, 0], ["roundOfBells", 52, 0], ["plainHunt", 60, 11], ["grandsire", 35, 0]]:
		var better := _copper([_copy(case[0], true)])
		_check("%s+ has its upgraded values" % case[0], _play(better, case[0]) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and _vulnerable(better) == [0])
	var spare := _copper([_copy("callChange", true), _copy("quarterPeal", true)])
	spare.piles.draw = [rules._add_card(spare, "closeShutters"), rules._add_card(spare, "closeShutters"), rules._add_card(spare, "closeShutters")]
	var full: int = spare.energy
	_play(spare, "callChange")
	_play(spare, "quarterPeal")
	_check("Call Change+ makes 2 Splinters and Quarter Peal+ draws 3, with no Energy played first and second", spare.piles.hand.size() == 5
		and spare.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 2 and spare.energy == full)
	var late := _copper([_copy("callChange", true), _copy("quarterPeal", true), "bellHammer", "bellHammer"])
	late.piles.draw = [rules._add_card(late, "closeShutters"), rules._add_card(late, "closeShutters"), rules._add_card(late, "closeShutters")]
	_play(late, "bellHammer")
	_play(late, "bellHammer")
	var spent: int = late.energy
	_play(late, "callChange")
	_play(late, "quarterPeal")
	_check("Call Change+ as the third card refunds 1 and Quarter Peal+ as the fourth gains 2", late.energy == spent + 3)
	var bonus := _copper([_copy("changeRinger", true), _copy("roundOfBells", true), _copy("grandsire", true), "bellHammer", "bellHammer"])
	_play(bonus, "bellHammer")
	_play(bonus, "bellHammer")
	bonus.enemies[0].hp = 200
	bonus.enemies[0].maxHp = 200
	_play(bonus, "changeRinger")
	_play(bonus, "roundOfBells")
	_play(bonus, "grandsire")
	_check("upgraded Pealing bonuses are 6, 4 twice and 14", bonus.enemies[0].hp == 200 - 15 - 16 - 39)
	var rope := _copper(["bellHammer", _copy("ropeSally", true)])
	_play(rope, "bellHammer")
	_play(rope, "ropeSally")
	_check("Rope Sally+ as the second card blocks 9 and 6", rope.player.block == 15)

	var aims := _copper(["changeRinger", "ropeSally", "plainHunt", "roundOfBells", "callChange"])
	_check("Change Ringer and Round of Bells need a target; Rope Sally, Plain Hunt and Call Change do not",
		_find(aims, "changeRinger").target and _find(aims, "roundOfBells").target and not _find(aims, "ropeSally").target and not _find(aims, "plainHunt").target
		and not _find(aims, "callChange").target)
	var costs := Content.cards(OLD)
	_check("the Pealwork cards cost what they say", ["changeRinger", "ropeSally", "tenorStrike", "callChange", "roundOfBells", "plainHunt",
		"grandsire", "quarterPeal"].map(func(id): return costs[id].cost) == [1, 1, 0, 0, 1, 1, 2, 0])
	for bad in [{"kind": "peal", "amount": 1, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "peal", "amount": 11, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "peal", "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "peal", "amount": 3, "effects": []},
			{"kind": "peal", "amount": 3, "effects": [{"kind": "peal", "amount": 3, "effects": [{"kind": "block", "amount": 1}]}]}]:
		var definitions := Content.cards(OLD)
		definitions.ropeSally.effects[1] = bad
		_check("malformed Pealing is rejected: %s" % JSON.stringify(bad), not Rules.new(definitions).validation_error.is_empty())
	var spawner := Content.cards(OLD)
	spawner.ropeSally.effects = [{"kind": "create", "card": "changeRinger", "amount": 1}]
	_check("no card may create a Pealing card", not Rules.new(spawner).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.ROTSILK_REWARDS_VERSION)
	var current := Run.new(42, [], 3, 0, Characters.PEALWORK_REWARDS_VERSION)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v108 adds exactly eight Bellkeeper offers", old_pool.size() == 56 and added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().pealwork)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.STARREADER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v108 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.ROTSILK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.PEALWORK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().pealwork, 3, 0, Characters.PEALWORK_REWARDS_VERSION)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.ROTSILK_REWARDS_VERSION
	_check("v107 rejects a version 108 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for step in range(80):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v108 campaign fight with Pealing cards restores exactly", restored.ok and restored.combat == combat
		and combat.has("turnPlays") and combat.events.any(func(event): return event.kind == "peal"))

func _shutters(state: Dictionary, count: int) -> void:
	state.piles.draw = []
	for i in range(count):
		state.piles.draw.append(rules._add_card(state, "closeShutters"))

func _test_recasting() -> void:
	var muted := _copper(["mutedClapper"])
	_shutters(muted, 3)
	var spare: int = muted.energy
	_check("Muted Clapper on a sound target blocks 3, costs nothing and draws nothing", _play(muted, "mutedClapper") and muted.player.block == 3
		and muted.energy == spare and muted.piles.hand.is_empty())
	var cracked := _copper(["mutedClapper"])
	_shutters(cracked, 3)
	cracked.enemies[0].status.vulnerable = 1
	cracked.piles.hand[0]["held"] = 2
	_check("Muted Clapper held 2 turns beside a Vulnerable enemy blocks 7 and draws 1", _play(cracked, "mutedClapper")
		and cracked.player.block == 7 and cracked.piles.hand.size() == 1)
	var capped := _copper(["mutedClapper"])
	capped.piles.hand[0]["held"] = 9
	capped.player.status.dexterity = 2
	_check("Muted Clapper stops at 6 extra Block and adds Dexterity once", _play(capped, "mutedClapper") and capped.player.block == 11)

	var round := _copper(["openingRound", "openingRound"])
	_check("Opening Round played first hits 7 and makes no Splinter", _play(round, "openingRound") and round.enemies[0].hp == 53
		and round.piles.hand.size() == 1)
	_check("Opening Round as the second card hits 7 and makes 1 Splinter", _play(round, "openingRound") and round.enemies[0].hp == 46
		and round.piles.hand.size() == 1 and round.piles.hand[0].card == "copperSplinter")

	var swarf := _copper(["swarfShield", "swarfShield"])
	var full: int = swarf.energy
	_check("Swarf Shield on a sound target blocks 2, costs nothing and makes no Splinter", _play(swarf, "swarfShield")
		and swarf.player.block == 2 and swarf.energy == full and swarf.piles.hand.size() == 1)
	swarf.enemies[0].status.vulnerable = 1
	_check("Swarf Shield beside a Vulnerable enemy also makes 1 Splinter", _play(swarf, "swarfShield") and swarf.player.block == 4
		and swarf.piles.hand.size() == 1 and swarf.piles.hand[0].card == "copperSplinter")

	var toll := _copper(["shatterToll", "shatterToll"], "rookery")
	_check("Shatter Toll with no Vulnerable enemy hits every enemy for 5", _play(toll, "shatterToll")
		and toll.enemies.all(func(enemy): return enemy.hp == 55))
	toll.enemies[0].status.vulnerable = 1
	_check("Shatter Toll beside a Vulnerable enemy hits everyone for 5 and 3 more", _play(toll, "shatterToll")
		and toll.enemies[0].hp == 55 - 7 - 4 and toll.enemies[1].hp == 55 - 8)

	var frame := _copper(["rewindTheFrame", "hangingWeight", "bellHammer"])
	_shutters(frame, 2)
	_check("Rewind the Frame on a sound target blocks 6, winds 1 and draws nothing", _play(frame, "rewindTheFrame")
		and frame.player.block == 6 and _find(frame, "hangingWeight").held == 1 and not _find(frame, "bellHammer").has("held")
		and frame.piles.hand.size() == 2)
	var wound_clapper := _copper(["rewindTheFrame", "mutedClapper"])
	_play(wound_clapper, "rewindTheFrame")
	_check("Rewind the Frame then Muted Clapper in one turn blocks 6, then 5", _play(wound_clapper, "mutedClapper")
		and wound_clapper.player.block == 11)
	var drawn := _copper(["rewindTheFrame"])
	_shutters(drawn, 2)
	drawn.enemies[0].status.vulnerable = 1
	_check("Rewind the Frame beside a Vulnerable enemy also draws 1", _play(drawn, "rewindTheFrame") and drawn.piles.hand.size() == 1)

	var bell := _copper(["foundersBell"])
	bell.enemies[0].hp = 200
	bell.piles.hand[0]["held"] = 2
	_shutters(bell, 2)
	_check("Founder's Bell held 2 turns hits a sound target for 24 and draws nothing", _play(bell, "foundersBell") and bell.enemies[0].hp == 176
		and bell.piles.hand.is_empty())
	var crack := _copper(["foundersBell"])
	crack.enemies[0].hp = 200
	crack.enemies[0].status.vulnerable = 1
	_shutters(crack, 2)
	_check("Founder's Bell fresh hits a Vulnerable target for 18 and draws 1", _play(crack, "foundersBell") and crack.enemies[0].hp == 182
		and crack.piles.hand.size() == 1)
	var aside := _copper(["foundersBell"], "rookery")
	aside.enemies[0].hp = 200
	aside.enemies[1].status.vulnerable = 1
	_shutters(aside, 2)
	_check("Founder's Bell hits a sound target for 12 and still draws 1 when another enemy is Vulnerable", _play(aside, "foundersBell")
		and aside.enemies[0].hp == 188 and aside.enemies[1].hp == 60 and aside.piles.hand.size() == 1)
	var kill := _copper(["foundersBell"])
	kill.enemies[0].hp = 10
	kill.enemies[0].status.vulnerable = 1
	_shutters(kill, 2)
	_check("Founder's Bell gets no bonus after it kills the only Vulnerable enemy", _play(kill, "foundersBell")
		and kill.enemies[0].hp == 0 and not kill.events.any(func(event): return event.kind == "cracked"))
	var long := _copper(["foundersBell"])
	long.piles.hand[0]["held"] = 9
	_check("Founder's Bell stops at 36 damage", rules.preview(long, _find(long, "foundersBell"), 0)[0].amount == 36)

	var last := _copper(["lastChange"], "rookery")
	_shutters(last, 4)
	var before: int = last.energy
	_check("Last Change makes every enemy Vulnerable, makes 2 Splinters and Exhausts", _play(last, "lastChange")
		and _vulnerable(last) == [1, 1] and last.energy == before - 1 and last.piles.hand.size() == 2
		and last.piles.hand.all(func(item): return item.card == "copperSplinter")
		and last.piles.exhaust.any(func(item): return item.card == "lastChange"))

	for case in [["mutedClapper", 60, 7], ["openingRound", 50, 0], ["swarfShield", 60, 4], ["shatterToll", 53, 0],
			["rewindTheFrame", 60, 8], ["foundersBell", 38, 0]]:
		var better := _copper([_copy(case[0], true)])
		if case[0] in ["mutedClapper", "foundersBell"]:
			better.piles.hand[0]["held"] = 1
		_check("%s+ has its upgraded values" % case[0], _play(better, case[0]) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and _vulnerable(better) == [0])
	var wound := _copper([_copy("rewindTheFrame", true), "hangingWeight"])
	_play(wound, "rewindTheFrame")
	_check("Rewind the Frame+ winds 2", _find(wound, "hangingWeight").held == 2)
	var broad := _copper([_copy("shatterToll", true)], "rookery")
	broad.enemies[0].status.vulnerable = 1
	broad.enemies[1].status.vulnerable = 1
	_check("Shatter Toll+ adds 4 beside a Vulnerable enemy", _play(broad, "shatterToll")
		and broad.enemies.all(func(enemy): return enemy.hp == 60 - 10 - 6))
	var heavy := _copper([_copy("foundersBell", true)])
	heavy.enemies[0].hp = 200
	heavy.enemies[0].status.vulnerable = 1
	_shutters(heavy, 3)
	_check("Founder's Bell+ draws 2 beside a Vulnerable target", _play(heavy, "foundersBell") and heavy.enemies[0].hp == 200 - 22
		and heavy.piles.hand.size() == 2)
	var deeper := _copper([_copy("lastChange", true)])
	_shutters(deeper, 4)
	var cheap: int = deeper.energy
	_check("Last Change+ costs nothing and makes 2 Splinters", _play(deeper, "lastChange") and deeper.energy == cheap
		and deeper.piles.hand.size() == 2 and deeper.piles.hand.all(func(item): return item.card == "copperSplinter"))

	var aims := _copper(["openingRound", "foundersBell", "shatterToll", "lastChange"])
	var more := _copper(["mutedClapper", "swarfShield", "rewindTheFrame"])
	_check("Opening Round and Founder's Bell need a target; the other five do not",
		_find(aims, "openingRound").target and _find(aims, "foundersBell").target and not _find(aims, "shatterToll").target
		and not _find(aims, "lastChange").target and not _find(more, "mutedClapper").target and not _find(more, "swarfShield").target
		and not _find(more, "rewindTheFrame").target)
	var costs := Content.cards(OLD)
	_check("the Recasting cards cost what they say and keep what they say", ["mutedClapper", "openingRound", "swarfShield", "shatterToll",
		"rewindTheFrame", "foundersBell", "lastChange"].map(func(id): return costs[id].cost) == [0, 1, 0, 1, 1, 2, 1]
		and costs.mutedClapper.retain and costs.foundersBell.retain and costs.lastChange.exhaust)

	var prior := Run.new(42, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION)
	var current := Run.new(42, [], 3, 0, Characters.RECASTING_REWARDS_VERSION)
	_check("v111 keeps the v110 Bellkeeper pool", Run.new(42, [], 3, 0, Campaign.REGIONAL_EVENTS_VERSION)._reward_pool() == prior._reward_pool())
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v112 adds exactly seven Bellkeeper offers", old_pool.size() == 64 and added.size() == 7
		and added.all(func(id): return id in Content.deck_presets().recasting)
		and prior.initial_deck == current.initial_deck)
	for character in [Characters.STARREADER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v112 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.RECASTING_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().recasting, 3, 0, Characters.RECASTING_REWARDS_VERSION)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.ANNEALING_REWARDS_VERSION
	_check("v110 rejects a version 112 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for step in range(80):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v112 campaign fight with Recasting cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["cracked", "peal"]))

func _initialize() -> void:
	if not rules.validation_error.is_empty():
		push_error(rules.validation_error)
		quit(1)
		return
	var rewards: Dictionary = Rewards.cards()
	var all_cards: Dictionary = Content.cards(OLD)
	var bell_cards := all_cards.keys().filter(func(id):
		return not all_cards[id].has("character") and not all_cards[id].get("combat_only", false) and int(all_cards[id].get("introduced_in", 0)) < Characters.BELL_TOWER_VERSION)
	_check("all sixty-one added cards are included in the seventy-five Bellkeeper definitions",
		rewards.size() == 61 and bell_cards.size() == 75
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
	_test_copperwork()
	_test_card_revisions()
	_test_long_watch()
	_test_faultline()
	_test_pealwork()
	_test_recasting()
	_test_breach()
	_test_ledger()
	_test_exhaust_power()
	_test_cinder_maul()
	_test_cinderwork_campaign()
	if OS.get_cmdline_user_args().has("--boss-probe"):
		_boss_probe()
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every Bellkeeper check ran", checks == EXPECTED_CHECKS - 1)
	print("Bellkeeper reward checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)
