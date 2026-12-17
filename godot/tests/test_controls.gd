extends SceneTree

# Named input actions, key rebinding, controller play and the music player.
const ActScene = preload("res://scenes/act_screen.tscn")
const TitleScene = preload("res://scenes/title_screen.tscn")
const Save = preload("res://scripts/run_save.gd")
const Characters = preload("res://scripts/characters.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const ControlsDialog = preload("res://scripts/controls_dialog.gd")
const Controls = preload("res://scripts/controls.gd")
const Music = preload("res://scripts/music_player.gd")

var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var settings_path := "user://test-controls-%d.json" % Time.get_ticks_usec()
	_defaults()
	_rebinding(settings_path)
	await _controller(settings_path)
	await _music()
	for path in [settings_path, settings_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	InputMap.load_from_project_settings()
	print("Controls checks passed: %d" % checks)
	quit(1 if failed else 0)

func _defaults() -> void:
	InputMap.load_from_project_settings()
	for action in Controls.ACTIONS:
		_check(InputMap.has_action(action), "The %s action must exist." % action)
		_check(Controls.LABELS.has(action), "The %s action needs a label in the Controls window." % action)
	_check(_has_key("pause", KEY_ESCAPE) and _has_pad("pause", JOY_BUTTON_START), "Pause must be Escape and Start.")
	_check(_has_key("cancel", KEY_ESCAPE) and _has_pad("cancel", JOY_BUTTON_B), "Cancel must be Escape and B.")
	_check(_has_key("confirm", KEY_ENTER) and _has_pad("confirm", JOY_BUTTON_A), "Confirm must be Enter and A.")
	_check(_has_key("end_turn", KEY_SPACE) and _has_key("end_turn", KEY_E) and _has_pad("end_turn", JOY_BUTTON_Y),
		"End turn must be Space, E and Y.")
	_check(_has_key("map_left", KEY_LEFT) and _has_key("map_left", KEY_DOWN) and _has_pad("map_left", JOY_BUTTON_DPAD_LEFT)
		and _has_key("map_right", KEY_RIGHT) and _has_key("map_right", KEY_UP) and _has_pad("map_right", JOY_BUTTON_DPAD_RIGHT),
		"The route must move with the arrow keys and the d-pad.")
	_check(_has_key("fullscreen", KEY_F11), "Full screen must be F11.")
	var picks_ok := true
	for index in range(9):
		picks_ok = picks_ok and _has_key("pick_%d" % (index + 1), KEY_1 + index)
	_check(picks_ok, "Pick 1 to 9 must be the number keys.")
	_check(_has_pad("ui_accept", JOY_BUTTON_A) and _has_pad("ui_cancel", JOY_BUTTON_B)
		and _has_pad("ui_left", JOY_BUTTON_DPAD_LEFT) and _has_pad("ui_down", JOY_BUTTON_DPAD_DOWN),
		"Menus must accept, back out and move focus with a controller.")
	_check(_key(KEY_SPACE).is_action_pressed("end_turn") and not _key(KEY_SPACE).is_action_pressed("pause"),
		"A Space press must read as End turn and nothing else of ours.")

func _rebinding(path: String) -> void:
	var swap := Controls.rebind({}, "pick_1", _key(KEY_2))
	_check(swap.ok and Controls.codes(swap.bindings, "pick_1", "keys") == [KEY_2]
		and Controls.codes(swap.bindings, "pick_2", "keys") == [KEY_1], "A key in use must be swapped.")
	var shared := Controls.rebind({}, "pause", _key(KEY_SPACE))
	_check(shared.ok and Controls.codes(shared.bindings, "end_turn", "keys") == [KEY_E],
		"Taking one of two keys from another action must leave it the other.")
	var refused := Controls.rebind({}, "pause", _key(KEY_F11))
	_check(not refused.ok and refused.message.contains("Full screen") and refused.bindings.is_empty(),
		"Taking the only key of another action with nothing to give back must be refused with a reason.")
	_check(not Controls.rebind({}, "confirm", _key(KEY_ESCAPE)).ok, "Escape must stay reserved for backing out.")
	_check(Settings.sanitize({"bindings": {"end_turn": {"keys": ["x"]}, "nope": {"keys": [65]},
		"pause": {"keys": [KEY_ESCAPE]}}}).has("bindings") == false,
		"Damaged, unknown and default bindings must not be kept.")

	var dialog := ControlsDialog.new(path)
	root.add_child(dialog)
	dialog.start_rebind("confirm")
	_check(Controls.capturing, "Screens must ignore presses while a rebind waits.")
	_check(dialog.capture(_key(KEY_ESCAPE)) and not Controls.capturing and dialog.listening.is_empty()
		and not FileAccess.file_exists(path), "Escape must cancel a rebind and save nothing.")
	dialog.start_rebind("end_turn")
	_check(dialog.capture(_key(KEY_Q)), "A rebind must take the next key.")
	var saved := Settings.load_from(path)
	_check(saved.get("bindings", {}).get("end_turn", {}).get("keys", []) == [KEY_Q],
		"The new key must be saved in the settings file.")
	_check(_key(KEY_Q).is_action_pressed("end_turn") and not _key(KEY_SPACE).is_action_pressed("end_turn")
		and _pad(JOY_BUTTON_Y).is_action_pressed("end_turn"), "The new key must apply at once and keep the controller button.")
	dialog.start_rebind("end_turn")
	dialog.capture(_pad(JOY_BUTTON_RIGHT_SHOULDER))
	_check(_pad(JOY_BUTTON_RIGHT_SHOULDER).is_action_pressed("end_turn") and not _pad(JOY_BUTTON_Y).is_action_pressed("end_turn")
		and _key(KEY_Q).is_action_pressed("end_turn"), "A controller button must rebind the controller side only.")
	dialog.start_rebind("confirm")
	dialog.capture(_pad(JOY_BUTTON_X))
	_check(_pad(JOY_BUTTON_X).is_action_pressed("ui_accept"), "A rebound Confirm button must also accept in menus.")

	InputMap.load_from_project_settings()
	_check(_key(KEY_SPACE).is_action_pressed("end_turn"), "Resetting the input map must bring back the defaults.")
	Settings.apply_saved(root, path)
	_check(_key(KEY_Q).is_action_pressed("end_turn") and not _key(KEY_SPACE).is_action_pressed("end_turn"),
		"Saved bindings must load and apply on start.")

	var settings_dialog := SettingsDialog.new(path)
	root.add_child(settings_dialog)
	settings_dialog.controls_dialog.start_rebind("map_left")
	settings_dialog.controls_dialog.capture(_key(KEY_A))
	settings_dialog.animation_speed.select(2)
	settings_dialog.animation_speed.item_selected.emit(2)
	saved = Settings.load_from(path)
	_check(saved.animation_speed == 1.5 and saved.bindings.get("map_left", {}).get("keys", []) == [KEY_A]
		and saved.bindings.get("end_turn", {}).get("keys", []) == [KEY_Q],
		"Changing another setting must keep the rebound controls.")
	settings_dialog.restore_defaults()
	_check(Settings.load_from(path).has("bindings"), "Restoring the other settings must leave controls alone.")

	dialog.restore_defaults()
	saved = Settings.load_from(path)
	_check(not saved.has("bindings") and _key(KEY_SPACE).is_action_pressed("end_turn")
		and not _key(KEY_Q).is_action_pressed("end_turn") and not _pad(JOY_BUTTON_X).is_action_pressed("ui_accept"),
		"Restore default controls must clear the saved bindings and bring back the defaults.")
	settings_dialog.queue_free()
	dialog.queue_free()
	Engine.time_scale = 1.0

func _controller(path: String) -> void:
	var save_path := "user://test-controls-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	# The opening hand below belongs to the eight-room acts of version 141.
	screen.run_version = 141
	screen.get_script().fixed_seed = "42"
	screen.save_path = save_path
	screen.ledger_path = ""
	screen.settings_path = path
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "42"
	screen.character_picker.select(Characters.IDS.find("bellkeeper"))
	screen.new_run_button.pressed.emit()
	await process_frame
	screen._unhandled_input(_pad(JOY_BUTTON_START))
	_check(screen.pause_menu.visible and paused, "Start on a controller must open the pause menu.")
	screen.pause_menu._unhandled_input(_pad(JOY_BUTTON_B))
	_check(not screen.pause_menu.visible and not paused, "B must close the pause menu and resume.")
	screen.pause_menu.open()
	screen.pause_menu._unhandled_input(_key(KEY_ESCAPE))
	_check(not screen.pause_menu.visible and not paused, "Escape must close the pause menu while the game is paused.")

	screen._unhandled_input(_pad(JOY_BUTTON_DPAD_RIGHT))
	var focused := root.gui_get_focus_owner()
	_check(focused != null and focused in screen.route_tiles.values(), "The d-pad must put focus on a route room.")
	var first: String = screen.run.legal_rooms()[0]
	# The opening gift would come first. test_long_climb_screen.gd covers it.
	screen.run.state.erase("gifts")
	screen._enter_room(first)
	await process_frame
	var battle = screen.battle
	_check(battle != null, "Entering the first room should open a fight.")
	root.gui_release_focus()
	battle._input(_pad(JOY_BUTTON_A))
	focused = root.gui_get_focus_owner()
	_check(focused != null and focused.get_parent() == battle.hand_row, "A with nothing focused must wake focus in the hand.")
	var target_uid := -1
	var energy: int = battle.combat.player.get("energy", 3)
	for card in battle.rules.view(battle.combat).hand:
		if card.target and card.cost <= energy and not card.get("unplayable", false):
			target_uid = card.uid
			break
	_check(target_uid >= 0, "The opening hand should hold a card that needs a target.")
	var played: int = battle.combat.commands.size()
	if target_uid >= 0:
		battle._on_card_pressed(target_uid)
		focused = root.gui_get_focus_owner()
		_check(focused != null and focused.get_parent() == battle.enemy_row,
			"Choosing a targeted card with a controller must move focus to an enemy.")
		if focused != null and focused.get_parent() == battle.enemy_row:
			focused.pressed.emit()
		_check(battle.combat.commands.size() == played + 1, "Pressing the focused enemy must play the card on it.")
		focused = root.gui_get_focus_owner()
		_check(focused == null or focused.get_parent() == battle.hand_row or focused == battle.end_button,
			"After a play, focus must return to the hand.")
	played = battle.combat.commands.size()
	battle._input(_pad(JOY_BUTTON_Y))
	_check(battle.combat.commands.size() == played + 1 and battle.combat.commands[-1].type == "end",
		"Y must end the turn.")
	screen._unhandled_input(_pad(JOY_BUTTON_START))
	_check(screen.pause_menu.visible, "Start must pause during a fight.")
	screen.pause_menu.close()
	screen.queue_free()
	await process_frame
	Save.remove(save_path)

func _music() -> void:
	var player = root.get_node_or_null(Music.NODE_PATH)
	_check(player != null and Music.present(), "The music player must run as an autoload.")
	if player == null:
		return
	_check(player.process_mode == Node.PROCESS_MODE_ALWAYS
		and player.players.all(func(each): return each.bus == Settings.MUSIC_BUS),
		"Music must keep playing through the pause menu, on the music bus.")
	var title = TitleScene.instantiate()
	title.save_path = ""
	root.add_child(title)
	await process_frame
	_check(player.context == "title", "The title screen must ask for title music.")
	title.queue_free()
	_check(Music.context_for_room("elite") == "elite" and Music.context_for_room("boss") == "boss"
		and Music.context_for_room("trial") == "boss" and Music.context_for_room("fight") == "fight",
		"Elite and boss rooms must have their own music.")
	var save_path := "user://test-controls-music-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "42"
	screen.new_run_button.pressed.emit()
	await process_frame
	_check(player.context == Music.map_context(0) and player.context == "map_1", "The route must ask for the first act's route music.")
	screen._enter_room(screen.run.legal_rooms()[0])
	await process_frame
	_check(player.context == Music.context_for_room(screen.run.state.roomKind, screen.run.state.act) and player.context.ends_with("_1"),
		"A fight must ask for fight music.")
	screen.run.state.result = "defeat"
	_check(screen.music_context() == "defeat", "A lost run must ask for defeat music.")
	screen.run.state.result = "victory"
	_check(screen.music_context() == "victory", "A won run must ask for victory music.")
	screen.run.state.result = null
	screen.queue_free()
	await process_frame
	Save.remove(save_path)

	for context in Music.TRACKS:
		var listed: Array = Music.TRACKS[context].filter(func(path): return ResourceLoader.exists(path))
		_check(player.resolve(context) == (listed[0] if not listed.is_empty() else Music.FALLBACK),
			"The %s context must play its first track that exists, else the ambience loop." % context)
	var real := "res://assets/slice/audio/victory.wav"
	player.tracks["fight"] = ["res://assets/music/missing-%d.ogg" % Time.get_ticks_usec(), real]
	_check(player.resolve("fight") == real, "A missing track must be skipped for the next one listed.")
	player.play("fight")
	_check(player.context == "fight" and player.current_path == real, "Playing a context must pick its track.")
	player.tracks["probe"] = ["res://assets/music/missing-%d.ogg" % Time.get_ticks_usec()]
	player.play("probe")
	_check(player.current_path == Music.FALLBACK, "A context without a track must fall back to the ambience.")
	player.tracks = Music.TRACKS.duplicate(true)

func _has_key(action: String, code: Key) -> bool:
	return InputMap.action_get_events(action).any(func(event): return event is InputEventKey and event.keycode == code)

func _has_pad(action: String, button: JoyButton) -> bool:
	return InputMap.action_get_events(action).any(func(event): return event is InputEventJoypadButton and event.button_index == button)

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("FAIL: " + message)
