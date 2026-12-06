extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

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
	var owned := cards.keys().filter(func(id): return cards[id].get("character") == Characters.MOTHBINDER)
	_check("30 valid Mothbinder cards and the ten-card starter are registered", rules.validation_error.is_empty()
		and owned.size() == 30 and Content.starting_deck(Characters.MOTHBINDER).size() == 10)
	var options := {"seed": 42, "encounter": "corroded", "character": Characters.MOTHBINDER,
		"deck": ["mothGuard", "mothStitch", "mothScreen", "mothNick", "mothTension"],
		"relics": ["spindleCharm"], "potions": ["sparkVial"]}
	var combat := rules.start(options)
	var stitch := _hand(rules, combat, "mothStitch")
	var initial := combat.duplicate(true)
	var cold := rules.preview(combat, stitch, 0)
	_check("the first card of a turn cannot qualify itself", combat == initial
		and rules.view(combat).last_card_type.is_empty() and cold.size() == 1 and cold[0].amount == 5)
	_check("a Skill updates Follow and a potion preserves it",
		_play(rules, combat, "mothGuard") and rules.dispatch(combat, {"type": "potion", "slot": 0}).ok
		and rules.view(combat).last_card_type == "skill" and combat.energy == 4)
	var primed := combat.duplicate(true)
	var warm := rules.preview(combat, stitch, 0)
	_check("the ready Follow forecast is exact and does not mutate the fight", combat == primed
		and warm.size() == 2 and warm[0].amount == 5 and warm[1].amount == 6)
	_check("an invalid target cannot change Follow or spend the relic",
		not rules.dispatch(combat, {"type": "play", "uid": stitch.uid, "target": 1}).ok and combat == primed)
	_check("Serrated Stitch follows a Skill and the relic refunds 1 Energy",
		_play(rules, combat, "mothStitch", 0) and combat.enemies[0].hp == 27
		and combat.energy == 4 and combat.relicUsed.spindleCharm and combat.lastCardType == "attack")
	_check("Silk Screen follows the Attack and the relic remains spent", _play(rules, combat, "mothScreen")
		and combat.player.block == 14 and combat.energy == 3 and combat.lastCardType == "skill")
	_check("a Power can follow and becomes the immediately preceding card", _play(rules, combat, "mothTension")
		and combat.player.status.strength == 2 and combat.lastCardType == "power")
	rules.dispatch(combat, {"type": "end"})
	_check("Follow resets at turn start and replays exactly", combat.lastCardType.is_empty()
		and combat.energy == 3 and combat.player.hp == 62 and rules.replay(options, combat.commands) == combat)

	var drill := rules.start(options.merged({"encounter": "carillon_trial",
		"deck": ["mothGuard", "mothSeamRipper", "mothSnapThread"]}, true))
	rules.dispatch(drill, {"type": "end"})
	_check("a ready Seam Ripper interrupts Double Toll through exactly 14 Block",
		_play(rules, drill, "mothGuard") and _play(rules, drill, "mothSeamRipper", 0)
		and drill.enemies[0].hp == 108 and drill.enemies[0].block == 0
		and rules.view(drill).enemies[0].intent.kind == "recover")
	var dust := rules.start(options.merged({"encounter": "carillon_trial",
		"deck": ["mothNick", "mothNightDust", "mothDarkVeil"]}, true))
	rules.dispatch(dust, {"type": "end"})
	_play(rules, dust, "mothNick", 0)
	_play(rules, dust, "mothNightDust", 0)
	_play(rules, dust, "mothDarkVeil", 0)
	_check("Night Dust and Sable Veil mitigate the charge when the guard remains",
		dust.enemies[0].block == 8 and dust.enemies[0].status.poison == 3
		and dust.enemies[0].status.weak == 3 and dust.player.block == 9)
	rules.dispatch(dust, {"type": "end"})
	_check("Poison bypasses the remaining guard while Weak and Block reduce the two hits",
		dust.enemies[0].hp == 105 and dust.player.hp == 47)
	var group_options := options.merged({"encounter": "bell_escort",
		"deck": ["mothNick", "mothPinwheel", "mothScreen"], "potions": []}, true)
	var group := rules.start(group_options)
	_play(rules, group, "mothNick", 0)
	var sweep := _hand(rules, group, "mothPinwheel")
	var area_forecast := rules.preview(group, sweep)
	_check("ready Pinwheel forecasts two waves across both living enemies",
		area_forecast.map(func(hit): return hit.target) == [0, 1, 0, 1]
		and area_forecast.all(func(hit): return hit.amount == 4))
	_check("ready Pinwheel lands for eight damage on each enemy and spends Spindle once",
		_play(rules, group, "mothPinwheel") and group.enemies[0].hp == 24 and group.enemies[1].hp == 14
		and group.energy == 2 and group.relicUsed.spindleCharm)
	_check("Silk Screen follows Pinwheel for nine Block and the whole fight replays",
		_play(rules, group, "mothScreen") and group.player.block == 9 and group.energy == 1
		and rules.replay(group_options, group.commands) == group)
	var malformed := cards.duplicate(true)
	malformed.mothStitch.effects[-1].effects.append({"kind": "follow", "after": "attack", "effects": [{"kind": "block", "amount": 1}]})
	_check("nested Follow is rejected", not Rules.new(malformed).validation_error.is_empty())
	_check("cards and starting relic are character-exclusive",
		not rules.setup_error(options.merged({"character": Characters.GLASSWRIGHT}, true)).is_empty()
		and not rules.setup_error(options.merged({"relics": ["bankedCrucible"]}, true)).is_empty()
		and not Run.new(42)._available_relics().has("spindleCharm"))

	var run := Run.new(42, [], 3, 0, Run.VERSION, Characters.MOTHBINDER)
	_check("campaign starts with the proper HP, relic and twenty-eight eligible rewards", run.state.hp == 62
		and run.state.relics == ["spindleCharm"] and run._reward_pool().size() == 28
		and run._reward_pool().all(func(id): return id in owned))
	_check("the revised ten-card starter trades one Nick and one Fold for group damage and Follow defense",
		run.initial_deck.size() == 10 and run.initial_deck.count("mothNick") == 3
		and run.initial_deck.count("mothGuard") == 3 and run.initial_deck.count("mothPinwheel") == 1
		and run.initial_deck.count("mothScreen") == 2 and run.initial_deck.count("mothStitch") == 1)
	var original := Run.new(42, [], 3, 0, Characters.MOTHBINDER_VERSION, Characters.MOTHBINDER)
	var previous := Run.new(42, [], 3, 0, Campaign.OATH_FINAL_VERSION, Characters.MOTHBINDER)
	var original_save := Snapshot.restore(Snapshot.take(original))
	_check("v10 keeps the original starter and v25 still offers its sixteen original rewards",
		original.initial_deck.count("mothNick") == 4 and original.initial_deck.count("mothGuard") == 4
		and not original.initial_deck.has("mothPinwheel") and original._reward_pool() == previous._reward_pool()
		and previous._reward_pool().size() == 16 and previous.initial_deck == run.initial_deck
		and original_save.ok and original_save.run.state == original.state)
	var previous_pool: Array = previous._reward_pool()
	var added := run._reward_pool().filter(func(id): return id not in previous_pool)
	var preset: Array = Content.deck_presets().sporeweave
	_check("the updated pool adds five commons, five uncommons and two rares at version 26",
		added.size() == 12 and added.all(func(id): return cards[id].introduced_in == Characters.MOTHBINDER_REWARDS_VERSION)
		and added.filter(func(id): return cards[id].rarity == "common").size() == 5
		and added.filter(func(id): return cards[id].rarity == "uncommon").size() == 5
		and added.filter(func(id): return cards[id].rarity == "rare").size() == 2)
	_check("Sporeweave includes all twelve additions", added.all(func(id): return id in preset))
	var new_save := Snapshot.take(Run.new(42, ["mothBriarPiercer", "mothGuard"], 3, 0, Run.VERSION, Characters.MOTHBINDER))
	_check("v26 accepts a legal new card in a starting snapshot", Snapshot.restore(new_save).ok)
	new_save.version = Campaign.OATH_FINAL_VERSION
	_check("a v25 snapshot cannot import a new Mothbinder card", not Snapshot.restore(new_save).ok)
	var old := Snapshot.take(run)
	old.version = Run.SIPHON_RESERVE_VERSION
	_check("older versions reject a Mothbinder journal", not Snapshot.restore(old).ok)
	_verify_briar_piercer(rules)
	_verify_sporeweave_choices(rules)
	await _exercise_screen()
	print("Mothbinder checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _verify_briar_piercer(rules: RefCounted) -> void:
	var options := {"seed": 42, "encounter": "corroded", "character": Characters.MOTHBINDER,
		"deck": ["mothBriarPiercer", "mothDustfall", "mothDustfall", "mothNick", "mothGuard"]}
	var fight: Dictionary = rules.start(options)
	var piercer := _hand(rules, fight, "mothBriarPiercer")
	_check("Briar Piercer targets one enemy and deals 7 against a clean target",
		piercer.target and rules.preview(fight, piercer, 0)[0].amount == 7)
	_check("Dustfall raises the hit to 11 using the four visible Poison stacks",
		_play(rules, fight, "mothDustfall", 0) and fight.enemies[0].status.poison == 4
		and rules.preview(fight, piercer, 0)[0].amount == 11)
	_play(rules, fight, "mothDustfall", 0)
	var primed := fight.duplicate(true)
	_check("the forecast caps the bonus at 6 and leaves state unchanged", rules.preview(fight, piercer, 0)[0].amount == 13
		and not rules.dispatch(fight, {"type": "play", "uid": piercer.uid, "target": 1}).ok and fight == primed)
	_check("Briar Piercer deals the forecast hit, keeps the Poison and replays exactly", _play(rules, fight, "mothBriarPiercer", 0)
		and fight.enemies[0].hp == 25 and fight.enemies[0].status.poison == 8 and rules.replay(options, fight.commands) == fight)
	var upgraded: Dictionary = rules.start(options.merged({"encounter": "saltcoil", "enemyStartBlock": 6,
		"deck": [{"card": "mothBriarPiercer", "upgraded": true}, {"card": "mothDustfall", "upgraded": true},
			"mothDustfall", "mothNick", "mothGuard"]}, true))
	_play(rules, upgraded, "mothDustfall", 0)
	_play(rules, upgraded, "mothDustfall", 0)
	var forecast: Array = rules.preview(upgraded, _hand(rules, upgraded, "mothBriarPiercer"), 0)
	_check("Briar Piercer+ hits for up to 17 and uses ordinary enemy Block",
		forecast[0].amount == 11 and forecast[0].absorbed == 6 and _play(rules, upgraded, "mothBriarPiercer", 0)
		and upgraded.enemies[0].hp == 93 and upgraded.enemies[0].status.poison == 10)

func _verify_sporeweave_choices(rules: RefCounted) -> void:
	var options := {"seed": 42, "encounter": "bell_escort", "character": Characters.MOTHBINDER,
		"deck": Content.deck_presets().sporeweave}
	var fight: Dictionary = rules.start(options)
	# Resolve the exact ordering with both new actions guaranteed in hand.
	var group: Dictionary = rules.start(options.merged({"deck": ["mothCrossweave", "mothFanlash", "mothTack"]}, true))
	_check("Crossweave into Fan Lash deals 5 to each foe and gains a total of 11 Block",
		_play(rules, group, "mothCrossweave") and _play(rules, group, "mothFanlash")
		and group.enemies[0].hp == 33 and group.enemies[1].hp == 17 and group.player.block == 11)
	var guard: Dictionary = rules.start(options.merged({"deck": ["mothTack", "mothFoilWings", "mothRavel"]}, true))
	_check("Foil Wings gains Block before Follow is ready and can be played without a target",
		not _hand(rules, guard, "mothFoilWings").target and _play(rules, guard, "mothFoilWings") and guard.player.block == 12)
	rules.dispatch(guard, {"type": "end"})
	_check("Ravel retains, and Tack Stitch readies Foil Wings' aimed Weak",
		not _hand(rules, guard, "mothRavel").is_empty() and _play(rules, guard, "mothTack", 0)
		and _hand(rules, guard, "mothFoilWings").target and _play(rules, guard, "mothFoilWings", 0)
		and guard.enemies[0].status.weak == 1)
	_check("the fifteen-card preset opens a legal fight", fight.piles.hand.size() == 5
		and Content.deck_presets().sporeweave.size() == 15)

func _exercise_screen() -> void:
	var save_path := "user://test-mothbinder-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var index := Characters.IDS.find(Characters.MOTHBINDER)
	screen.character_picker.select(index)
	screen.character_picker.item_selected.emit(index)
	screen._show_deck()
	var deck_text: String = screen.deck_list.get_parsed_text()
	_check("deck viewer shows counts, duplicates and Follow rules",
		"Attacks · 5" in deck_text and "Skills · 5" in deck_text and "Silk Screen ×2" in deck_text
		and "Pinwheel" in deck_text and "Follow Attack" in deck_text)
	screen.deck_dialog.hide()
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	var mounted: bool = battle != null and battle.stage.hero.name == "Mothbinder" and battle.follow_label.visible
	_check("character picker loads the native rig, mantle and Follow HUD", mounted
		and battle.stage.hero.has_node("Body/Mantle") and battle.follow_label.text == "FOLLOW  —")
	if mounted:
		var nick := _hand(battle.rules, battle.combat, "mothNick")
		_check("the opening hand has Nick for the targeting check", not nick.is_empty())
		if not nick.is_empty():
			battle._on_card_pressed(nick.uid)
			var selected: Control
			for button in battle.hand_row.get_children():
				if button.get_meta("card_uid", -1) == nick.uid:
					selected = button
					break
			var forecast: String = battle.enemy_row.get_child(0).accessibility_name
			_check("selected card has a visible damage forecast with no overlapping tooltip",
				selected != null and selected.tooltip_text.is_empty() and "Your hit" in forecast and "6 HP" in forecast)
			battle._on_enemy_pressed(0)
		_play_from_screen(battle, "mothGuard")
		var expected: Dictionary = battle.combat.duplicate(true)
		_check("a played Skill updates the Follow HUD", battle.follow_label.text == "FOLLOW  Skill")
		screen.queue_free()
		await process_frame
		screen = ActScene.instantiate()
		screen.save_path = save_path
		screen.ledger_path = ""
		root.add_child(screen)
		await process_frame
		battle = screen.battle
		var resumed: bool = battle != null and battle.combat == expected and battle.stage.hero.name == "Mothbinder"
		_check("a current autosave resumes the exact fight, rig and Follow HUD", resumed
			and battle.follow_label.text == "FOLLOW  Skill")
		if resumed:
			for _turn in range(18):
				if battle.combat.result != null:
					break
				battle._end_turn()
			await create_timer(0.9).timeout
			_check("defeat reaches the Mothbinder death pose", battle.combat.result == "defeat"
				and battle.stage.home[battle.stage.hero].dead)
	screen.queue_free()
	Save.remove(save_path)

func _play_from_screen(battle: Control, id: String) -> void:
	var card := _hand(battle.rules, battle.combat, id)
	if not card.is_empty():
		battle._on_card_pressed(card.uid)
