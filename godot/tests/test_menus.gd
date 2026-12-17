extends SceneTree

# Title screen, pause menu, restart and quit to title.
const ActScene = preload("res://scenes/act_screen.tscn")
const TitleScene = preload("res://scenes/title_screen.tscn")
const ActScreen = preload("res://scripts/act_screen.gd")
const Save = preload("res://scripts/run_save.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")

var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_path := "user://test-menus-%d.dat" % Time.get_ticks_usec()
	var title = TitleScene.instantiate()
	title.save_path = save_path
	root.add_child(title)
	await process_frame
	_check(not title.buttons["continue"].visible, "Continue must be hidden when there is no saved run.")
	_check(main_loop_scene() == "res://scenes/title_screen.tscn", "The game must open on the title screen.")
	title.queue_free()

	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "42"
	screen.character_picker.select(Characters.IDS.find("bellkeeper"))
	screen.new_run_button.pressed.emit()
	await process_frame
	var first: String = screen.run.legal_rooms()[0]
	# The opening gift would come first. test_long_climb_screen.gd covers it.
	screen.run.state.erase("gifts")
	screen._enter_room(first)
	await process_frame
	_check(screen.battle != null, "Entering the first room should open a fight.")

	_press(screen, KEY_ESCAPE)
	_check(screen.pause_menu.visible and paused, "Escape must open the pause menu and pause the game.")
	_press(screen, KEY_ESCAPE)
	_check(not screen.pause_menu.visible and not paused, "Escape again must resume.")
	screen.pause_menu.open()
	screen.pause_menu.buttons["resume"].pressed.emit()
	_check(not paused, "Resume must unpause the game.")

	title = TitleScene.instantiate()
	title.save_path = save_path
	root.add_child(title)
	await process_frame
	_check(title.buttons["continue"].visible and title.saved_note.text.begins_with("Bellkeeper · Act 1"),
		"Continue must show the saved Bellkeeper run.")
	title.queue_free()

	screen.pause_menu.open()
	screen.restart_run()
	await process_frame
	_check(not paused and not screen.pause_menu.visible, "Restarting must close the menu and resume.")
	_check(screen.battle == null and screen.map_layout.visible, "Restarting mid-fight must leave the fight.")
	_check(screen.run.state.seed == 42 and screen.run.character_id() == "bellkeeper"
		and screen.run.state.act == 0 and screen.run.state.visited.is_empty(),
		"Restarting must start the same character and seed from the first room.")
	var saved := Save.read(save_path, Snapshot.restore)
	_check(saved.ok and saved.run.state.visited.is_empty() and saved.run.state.phase == "route",
		"Restarting must overwrite the autosave with the fresh run.")
	screen.queue_free()
	await process_frame

	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	screen._enter_room(screen.run.legal_rooms()[0])
	await process_frame
	screen.queue_free()
	await process_frame
	ActScreen.launch = "new"
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	_check(screen.battle == null and screen.run.state.visited.is_empty() and ActScreen.launch == "",
		"New run from the title must replace the saved run.")
	screen.queue_free()
	Save.remove(save_path)
	print("Menu checks passed: %d" % checks)
	quit(1 if failed else 0)

func main_loop_scene() -> String:
	return str(ProjectSettings.get_setting("application/run/main_scene"))

func _press(screen: Control, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	screen._unhandled_key_input(event)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("FAIL: " + message)
