extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Save = preload("res://scripts/run_save.gd")
const ActScene = preload("res://scenes/act_screen.tscn")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, encounter := "corroded") -> Dictionary:
	return {"seed": 42, "character": Characters.STARREADER, "encounter": encounter,
		"deck": deck, "relics": ["dawnCompass"]}

func _hand(rules: RefCounted, combat: Dictionary, id: String) -> Dictionary:
	for card in rules.view(combat).hand:
		if card.card == id:
			return card
	return {}

func _play(rules: RefCounted, combat: Dictionary, id: String, target := -1) -> bool:
	var card := _hand(rules, combat, id)
	return not card.is_empty() and rules.dispatch(combat, {"type": "play", "uid": card.uid, "target": target}).ok

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var rules := Rules.new()
	var cards := Content.cards()
	var owned := cards.keys().filter(func(id): return cards[id].get("character") == Characters.STARREADER)
	_check("Starreader registers thirty cards with upgrades and a ten-card starter", rules.validation_error.is_empty()
		and owned.size() == 30 and owned.all(func(id): return cards[id].has("upgrade"))
		and Content.starting_deck(Characters.STARREADER).size() == 10)
	var options := _options(["starRise", "starShelter", "starStrike"])
	var battle := rules.start(options)
	var needle := _hand(rules, battle, "starRise")
	var initial := battle.duplicate(true)
	var forecast := rules.preview(battle, needle, 0)
	_check("Dawn Needle previews only the immediate hit and does not set an Omen", battle == initial
		and forecast.size() == 1 and forecast[0].amount == 5 and battle.omens.is_empty())
	_check("a rejected target neither sets an Omen nor spends Dawn Compass",
		not rules.dispatch(battle, {"type": "play", "uid": needle.uid, "target": 9}).ok and battle == initial)
	_check("the first Omen preserves its target and refunds one Energy after the play",
		_play(rules, battle, "starRise", 0) and battle.enemies[0].hp == 33 and battle.player.hp == 61
		and battle.omens.size() == 1 and battle.omens[0].target == 0
		and battle.energy == 3 and battle.relicUsed.dawnCompass)
	_check("a second Omen is queued behind the first and gives no extra refund",
		_play(rules, battle, "starShelter") and battle.player.block == 4 and battle.omens[1].target == -1
		and battle.omens.size() == 2 and battle.energy == 2)
	var before_turn: int = battle.events.size()
	rules.dispatch(battle, {"type": "end"})
	var turn_events: Array = battle.events.slice(before_turn)
	var releases := turn_events.filter(func(event): return event.kind == "omen_resolve")
	_check("Omens resolve in order after enemy damage, Block reset and normal Energy",
		battle.player.hp == 57 and battle.player.block == 6 and battle.enemies[0].hp == 27
		and battle.energy == 3 and battle.turn == 2 and battle.omens.is_empty()
		and releases.map(func(event): return event.target) == [0, -1] and not releases[0].unsealed)
	_check("the whole Omen sequence replays exactly", rules.replay(options, battle.commands) == battle)

	var group := rules.start(_options(["starRing", "starStrike", "starWard"], "rookery"))
	_check("Ringfall deals three to both enemies and queues an untargeted Omen",
		_play(rules, group, "starRing") and group.enemies[0].hp == 19 and group.enemies[1].hp == 24
		and group.omens.size() == 1 and group.omens[0].target == -1 and group.energy == 3)
	rules.dispatch(group, {"type": "end"})
	_check("Ringfall deals five more to both living enemies at dawn", group.turn == 2
		and group.enemies[0].hp == 14 and group.enemies[1].hp == 19 and group.omens.is_empty())

	var cross := rules.start(_options(["starRise", "starShelter", "starShatter"], "rookery"))
	_play(rules, cross, "starRise", 1)
	_play(rules, cross, "starShelter")
	var cross_before := cross.duplicate(true)
	var unseal := rules.preview(cross, _hand(rules, cross, "starShatter"), 0)
	_check("Unseal uses the saved target even when the card targets a different enemy", cross == cross_before
		and unseal.map(func(hit): return hit.target) == [0, 1] and unseal[0].amount == 5 and unseal[1].amount == 6)
	_check("Unseal consumes only the oldest Omen",
		_play(rules, cross, "starShatter", 0) and cross.enemies[0].hp == 17
		and cross.enemies[1].hp == 16 and cross.omens.size() == 1 and cross.omens[0].target == -1)
	var fighter := rules.start(_options(["starRise", "starShatter",
		{"card": "starStrike", "upgraded": true}, {"card": "starStrike", "upgraded": true}], "rookery"))
	_play(rules, fighter, "starRise", 0)
	_play(rules, fighter, "starStrike", 0)
	_play(rules, fighter, "starStrike", 0)
	_check("Unsealing a defeated target does not transfer its Omen",
		_play(rules, fighter, "starShatter", 1) and fighter.enemies[0].hp == 0
		and fighter.enemies[1].hp == 22 and fighter.omens.is_empty())

	var brace := rules.start(_options(["starEclipse", "starShelter"], "carillon_trial"))
	_play(rules, brace, "starEclipse", 0)
	_play(rules, brace, "starShelter")
	rules.dispatch(brace, {"type": "end"})
	_check("Eclipse Hook removes the new fourteen-Block guard before any cards are played on turn two",
		brace.enemies[0].hp == 106 and brace.enemies[0].block == 0 and brace.player.block == 6
		and rules.view(brace).enemies[0].intent.kind == "recover")
	rules.dispatch(brace, {"type": "end"})
	_check("the prepared interruption cancels both hits of Double Toll", brace.player.hp == 61)
	var silence := rules.start(_options(["starTideClock"], "hollow_crown").merged({"reserveSiphonEnergy": true}, true))
	_play(rules, silence, "starTideClock")
	rules.dispatch(silence, {"type": "end"})
	_check("Tide Clock adds Energy after the Hollow Crown's Siphon result", silence.turn == 2 and silence.energy == 3)
	_verify_meridian(rules)
	_verify_rechart(rules)
	_verify_skyturn_attacks(rules)

	var invalid := cards.duplicate(true)
	invalid.starRise.effects[-1].effects.append({"kind": "unseal", "amount": 1})
	_check("Omens reject nested Unseal and cannot be played by other characters",
		not Rules.new(invalid).validation_error.is_empty()
		and not rules.setup_error(options.merged({"character": Characters.GLASSWRIGHT}, true)).is_empty())
	invalid = cards.duplicate(true)
	invalid.starRechart.effects[-1].amount = 2
	_check("Rechart rejects a malformed amount", not Rules.new(invalid).validation_error.is_empty())
	var run := Run.new(42, [], 3, 0, Run.VERSION, Characters.STARREADER)
	var previous := Run.new(42, [], 3, 0, Characters.MOTHBINDER_REWARDS_VERSION, Characters.STARREADER)
	var ringfall := Run.new(42, [], 3, 0, Run.RINGFALL_STARTER_VERSION, Characters.STARREADER)
	var original := Run.new(42, [], 3, 0, Characters.STARREADER_VERSION, Characters.STARREADER)
	var restored := Snapshot.restore(Snapshot.take(original))
	_check("Ringfall replaces exactly the fourth Star Cut for new campaigns and the lab starter",
		run.initial_deck == Content.starting_deck(Characters.STARREADER)
		and original.initial_deck[3] == "starStrike" and run.initial_deck[3] == "starRing"
		and original.initial_deck.slice(0, 3) == run.initial_deck.slice(0, 3)
		and original.initial_deck.slice(4) == run.initial_deck.slice(4)
		and restored.ok and restored.run.state == original.state)
	_check("Starreader campaign registers starter relic, HP and character-only rewards",
		run.state.relics == ["dawnCompass"] and run.state.hp == 61
		and run._reward_pool().size() == 28 and previous._reward_pool().size() == 20
		and run._reward_pool().all(func(id): return id in owned)
		and not Run.new(42)._available_relics().has("dawnCompass"))
	var ringfall_pool: Array = ringfall._reward_pool()
	var added := previous._reward_pool().filter(func(id): return id not in ringfall_pool)
	var bellkeeper_pool := Run.new(42)._reward_pool()
	_check("Meridian rewards extend only the v14 Starreader pool without changing the starter",
		run.initial_deck == ringfall.initial_deck and ringfall._reward_pool() == original._reward_pool()
		and added == ["starCrownward", "starHour", "starMeridian", "starVesper"]
		and added.all(func(id): return id not in bellkeeper_pool))
	var previous_pool: Array = previous._reward_pool()
	var skyturn: Array = Content.deck_presets().skyturn
	var expansion := run._reward_pool().filter(func(id): return id not in previous_pool)
	_check("Skyturn includes the eight new v27 rewards and keeps the existing ten-card starter",
		expansion.size() == 8 and previous.initial_deck == run.initial_deck
		and expansion.all(func(id): return id in skyturn and cards[id].introduced_in == Characters.STARREADER_REWARDS_VERSION))
	var current_save := Snapshot.take(Run.new(42, ["starRechart"], 3, 0, Run.VERSION, Characters.STARREADER))
	_check("v27 can store a run built with Rechart", Snapshot.restore(current_save).ok)
	current_save.version = Characters.MOTHBINDER_REWARDS_VERSION
	_check("v26 rejects the new card in a starting snapshot", not Snapshot.restore(current_save).ok)
	var unsupported := Snapshot.take(run)
	unsupported.version = Run.TIDEWORKS_STARTER_VERSION
	_check("pre-Starreader journals reject the new character", not Snapshot.restore(unsupported).ok)
	await _exercise_screen()
	print("Starreader checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _verify_meridian(rules: RefCounted) -> void:
	var options := _options(["starCrownward", "starHour", "starMeridian", "starVesper"], "hollow_crown")
	options["reserveSiphonEnergy"] = true
	var combat: Dictionary = rules.start(options)
	var retained_uid: int = _hand(rules, combat, "starHour").uid
	_check("Crownward grants six Block and True Meridian grants one Strength while leaving one Energy in reserve",
		_play(rules, combat, "starCrownward") and _play(rules, combat, "starMeridian")
		and combat.energy == 1 and combat.player.block == 9 and combat.player.status.strength == 1)
	rules.dispatch(combat, {"type": "end"})
	_check("reserved Siphon and Crownward leave three Energy, and the Meridian Omen adds two Strength",
		combat.turn == 2 and combat.energy == 3 and combat.player.block == 0 and combat.player.status.strength == 3
		and combat.omens.is_empty() and _hand(rules, combat, "starHour").get("uid") == retained_uid)
	_check("Vesper Edge can be Unsealed to weaken the Crown's current attack, then Hold the Hour exhausts",
		_play(rules, combat, "starVesper", 0) and _play(rules, combat, "starHour")
		and combat.enemies[0].hp == 142 and rules.view(combat).enemies[0].intent.amount == 12
		and combat.player.block == 9 and combat.energy == 2 and combat.omens.is_empty()
		and combat.piles.exhaust.size() == 1 and combat.piles.exhaust[0].uid == retained_uid
		and rules.replay(options, combat.commands) == combat)
	var upgrades: Array = options.deck.map(func(id): return {"card": id, "upgraded": true})
	var upgraded: Dictionary = rules.start(options.merged({"deck": upgrades}, true))
	_check("upgraded Meridian cards improve current Block, Strength at dawn and the Vesper defense",
		_play(rules, upgraded, "starCrownward") and upgraded.player.block == 8
		and _play(rules, upgraded, "starMeridian") and upgraded.player.block == 13
		and rules.dispatch(upgraded, {"type": "end"}).ok and upgraded.player.status.strength == 4
		and _play(rules, upgraded, "starVesper", 0) and _play(rules, upgraded, "starHour")
		and upgraded.enemies[0].hp == 139 and upgraded.player.block == 13)
	var rookery: Dictionary = rules.start(_options(["starVesper",
		{"card": "starStrike", "upgraded": true}, {"card": "starStrike", "upgraded": true}], "rookery"))
	_check("Vesper grants its Block even when its Weak target was defeated",
		_play(rules, rookery, "starVesper", 0) and _play(rules, rookery, "starStrike", 0)
		and _play(rules, rookery, "starStrike", 0) and rules.dispatch(rookery, {"type": "end"}).ok
		and rookery.enemies[0].hp == 0 and rookery.enemies[1].status.weak == 0 and rookery.player.block == 5)

func _verify_rechart(rules: RefCounted) -> void:
	var options := _options(["starRise", "starDuskScreen", "starBorrowedNoon", "starRechart", "starCounterglow"], "hollow_crown")
	options["reserveSiphonEnergy"] = true
	var battle: Dictionary = rules.start(options)
	_check("three Omens include a targeted hit, a draw, and two delayed Energy",
		_play(rules, battle, "starRise", 0) and _play(rules, battle, "starDuskScreen")
		and _play(rules, battle, "starBorrowedNoon") and battle.player.block == 11 and battle.energy == 1
		and rules.view(battle).omens.map(func(omen): return omen.effects[0].kind) == ["attack", "draw", "energy"])
	var before := battle.duplicate(true)
	var original := before.duplicate(true)
	var queued: Array = before.omens
	_check("Rechart moves the newest whole Omen to the front and preserves the other two positions",
		_play(rules, battle, "starRechart") and battle.omens == [queued[2], queued[0], queued[1]]
		and battle.player.block == 14 and battle.energy == 1 and battle.relicUsed.dawnCompass
		and battle.events.filter(func(event): return event.kind == "omen_rechart").size() == 1)
	_check("Counterglow releases the promoted Energy before Siphon and keeps the earlier two Omens queued",
		_play(rules, battle, "starCounterglow") and battle.energy == 2 and battle.player.block == 20
		and battle.omens == queued.slice(0, 2) and rules.view(battle).enemies[0].intent.next_energy == 2)
	var hp_before: int = battle.enemies[0].hp
	_check("the untouched hit goes off at dawn and reserved Siphon leaves two Energy",
		rules.dispatch(battle, {"type": "end"}).ok and battle.energy == 2 and battle.turn == 2
		and battle.enemies[0].hp == hp_before - 6 and battle.omens.is_empty()
		and rules.replay(options, battle.commands) == battle)
	_check("keeping the original order releases damage immediately and yields three Energy after full Siphon",
		_play(rules, original, "starCounterglow") and original.energy == 0 and original.enemies[0].hp == hp_before - 6
		and rules.view(original).enemies[0].intent.next_energy == 1
		and rules.dispatch(original, {"type": "end"}).ok and original.energy == 3)
	var spare: Dictionary = rules.start(_options(["starRechart", "starRechart", "starSignal"]))
	_check("Rechart still blocks with an empty or single-entry queue and triggers no reorder",
		_play(rules, spare, "starRechart") and spare.player.block == 3 and spare.omens.is_empty()
		and _play(rules, spare, "starSignal", 0) and _play(rules, spare, "starRechart") and spare.player.block == 6
		and spare.omens.size() == 1 and spare.events.all(func(event): return event.kind != "omen_rechart"))

func _verify_skyturn_attacks(rules: RefCounted) -> void:
	var options := _options(["starSurveyor", "starOvertake"])
	var fight: Dictionary = rules.start(options)
	_play(rules, fight, "starSurveyor", 0)
	var before := fight.duplicate(true)
	var forecast: Array = rules.preview(fight, _hand(rules, fight, "starOvertake"), 0)
	_check("Overtake Dawn forecasts the hit after Unsealing Vulnerable without changing live state",
		fight == before and forecast.size() == 1 and forecast[0].amount == 18)
	_check("Overtake Dawn gains the Omen's Block and hits for the forecast damage", _play(rules, fight, "starOvertake", 0)
		and fight.player.block == 3 and fight.enemies[0].hp == 13 and fight.omens.is_empty()
		and rules.replay(options, fight.commands) == fight)
	var strike := {"card": "starStrike", "upgraded": true}
	var group: Dictionary = rules.start(_options([strike, strike, "starFallingArc"], "rookery"))
	_check("Falling Arc hits the full party and preserves the selected enemy for its Omen",
		_play(rules, group, "starStrike", 0) and _play(rules, group, "starStrike", 0)
		and _play(rules, group, "starFallingArc", 0) and group.enemies[0].hp == 0 and group.enemies[1].hp == 23
		and group.omens.size() == 1 and group.omens[0].target == 0)
	_check("Falling Arc still grants Block when its Weak target has fallen", rules.dispatch(group, {"type": "end"}).ok
		and group.player.block == 3 and group.enemies[1].status.weak == 0 and group.omens.is_empty())

func _exercise_screen() -> void:
	var save_path := "user://test-starreader-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var index := Characters.IDS.find(Characters.STARREADER)
	screen.character_picker.select(index)
	screen.character_picker.item_selected.emit(index)
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	var mounted: bool = battle != null and battle.stage.hero.name == "Starreader" \
		and battle.stage.hero.has_node("Body/Astrolabe") and battle.omen_label.text == "OMENS  —"
	_check("character picker loads the 3D Starreader and Omen HUD", mounted)
	if mounted:
		for _turn in range(2):
			for card in battle.rules.view(battle.combat).hand:
				if card.card not in ["starRise", "starShelter"]:
					continue
				battle._on_card_pressed(card.uid)
				if card.target:
					battle._on_enemy_pressed(0)
				break
			if not battle.combat.omens.is_empty():
				break
			battle._end_turn()
		var expected: Dictionary = battle.combat.duplicate(true)
		var label: String = battle.omen_label.text
		_check("the Omen HUD exposes the pending effect", not expected.omens.is_empty() and label.begins_with("OMENS  1"))
		screen.queue_free()
		await process_frame
		screen = ActScene.instantiate()
		screen.save_path = save_path
		screen.ledger_path = ""
		root.add_child(screen)
		await process_frame
		battle = screen.battle
		var recovered: bool = battle != null and battle.combat == expected \
			and battle.omen_label.text == label and battle.stage.hero.name == "Starreader"
		_check("the active autosave restores the exact Omen queue and 3D rig", recovered)
		if recovered:
			battle._end_turn()
			_check("the restored Omen resolves once on the next turn",
				battle.combat.omens.is_empty() and battle.combat.events.any(func(event): return event.kind == "omen_resolve"))
			for _turn in range(18):
				if battle.combat.result != null:
					break
				battle._end_turn()
			await create_timer(0.9).timeout
			_check("Starreader defeat reaches its death pose", battle.combat.result == "defeat"
				and battle.stage.home[battle.stage.hero].dead)
	screen.queue_free()
	Save.remove(save_path)
