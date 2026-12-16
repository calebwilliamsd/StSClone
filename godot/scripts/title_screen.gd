extends Control

# The first screen the game opens on: continue the saved run, start a new one,
# open settings or credits, or quit.

const Save = preload("res://scripts/run_save.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const Music = preload("res://scripts/music_player.gd")
const ActScreen = preload("res://scripts/act_screen.gd")
const HowToPlay = preload("res://scripts/how_to_play.gd")
const LibraryScreen = preload("res://scripts/library_screen.gd")
const ACT_SCENE := "res://scenes/act_screen.tscn"
const GOLD := Color("#edcf9b")
const CREDITS := """[center][font_size=26][color=#edcf9b]Bellwrought[/color][/font_size]

A deckbuilding climb through drowned bell towers.

[b]Made by[/b]
Caleb, with Claude as a coding partner

[b]Art, sound and cards[/b]
Made for this game

[b]Engine[/b]
Godot Engine, used under the MIT license.
Press Engine license below for the full notice.[/center]"""

var save_path: String = Save.DEFAULT_PATH
var settings_path: String = Settings.DEFAULT_PATH
var buttons := {}
var saved_note: Label
var new_confirm: ConfirmationDialog
var credits_dialog: AcceptDialog
var license_dialog: AcceptDialog
var settings_dialog
var how_to_play
var library
var opened_scene := ""

func _ready() -> void:
	get_window().min_size = Vector2i(900, 700)
	get_tree().paused = false
	if "--vertical-slice" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/vertical_slice.tscn")
		return
	Settings.apply_saved(get_window(), settings_path)
	_build()
	refresh()
	Music.request("title")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#141926"))
	var middle := size * Vector2(0.5, 0.34)
	for ring in range(5):
		draw_arc(middle, 150.0 + ring * 70.0, 0.0, TAU, 96, Color(0.93, 0.81, 0.61, 0.06 - ring * 0.01), 2.0)

func _build() -> void:
	resized.connect(queue_redraw)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 340
	center.add_child(column)
	var name_label := Label.new()
	name_label.text = "Bellwrought"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 64)
	name_label.add_theme_color_override("font_color", GOLD)
	column.add_child(name_label)
	var tagline := Label.new()
	tagline.text = "Climb the drowned towers. Bend the rules."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 17)
	tagline.add_theme_color_override("font_color", Color("#c9bda5"))
	column.add_child(tagline)
	var gap := Control.new()
	gap.custom_minimum_size.y = 22
	column.add_child(gap)
	for entry in [["continue", "Continue", _continue], ["new", "New run", _ask_new_run],
			["help", "How to play", func(): how_to_play.open()], ["library", "Library", func(): library.open()],
			["settings", "Settings", _open_settings], ["credits", "Credits", _show_credits],
			["quit", "Quit", _quit]]:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(0, 50)
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(entry[2])
		column.add_child(button)
		buttons[entry[0]] = button
		if entry[0] == "continue":
			saved_note = Label.new()
			saved_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			saved_note.add_theme_font_size_override("font_size", 14)
			saved_note.add_theme_color_override("font_color", Color("#b9ad96"))
			column.add_child(saved_note)
	new_confirm = ConfirmationDialog.new()
	new_confirm.title = "New run"
	new_confirm.dialog_text = "Starting a new run ends your saved run.\nIt will not count in your records."
	new_confirm.ok_button_text = "Start new run"
	new_confirm.confirmed.connect(_new_run)
	add_child(new_confirm)
	credits_dialog = AcceptDialog.new()
	credits_dialog.title = "Credits"
	var credits := RichTextLabel.new()
	credits.bbcode_enabled = true
	credits.fit_content = true
	credits.custom_minimum_size = Vector2(460, 0)
	credits.text = CREDITS
	credits_dialog.add_child(credits)
	credits_dialog.add_button("Engine license", true, "license")
	credits_dialog.custom_action.connect(func(action):
		if action == "license":
			license_dialog.popup_centered(Vector2i(640, 520)))
	add_child(credits_dialog)
	license_dialog = AcceptDialog.new()
	license_dialog.title = "Godot Engine license"
	var license := RichTextLabel.new()
	license.custom_minimum_size = Vector2(600, 420)
	license.text = Engine.get_license_text()
	license_dialog.add_child(license)
	add_child(license_dialog)
	settings_dialog = SettingsDialog.new(settings_path)
	add_child(settings_dialog)
	how_to_play = HowToPlay.new()
	add_child(how_to_play)
	library = LibraryScreen.new()
	add_child(library)

# Shows Continue only when a saved run can be read, and says whose run it is.
func refresh() -> void:
	var summary := saved_run_summary(save_path)
	buttons["continue"].visible = not summary.is_empty()
	saved_note.visible = buttons["continue"].visible
	saved_note.text = summary
	(buttons["continue"] if buttons["continue"].visible else buttons["new"]).grab_focus.call_deferred()

static func saved_run_summary(path: String) -> String:
	if path.is_empty() or not Save.exists(path):
		return ""
	var restored := Save.read(path, Snapshot.restore)
	if not restored.ok:
		return ""
	var state: Dictionary = restored.run.state
	if state.result != null:
		return ""
	return "%s · Act %d · %d/%d HP" % [Characters.profile(restored.run.character_id()).label,
		state.act + 1, state.hp, state.maxHp]

func _continue() -> void:
	ActScreen.launch = "continue"
	_open(ACT_SCENE)

func _ask_new_run() -> void:
	if buttons["continue"].visible:
		new_confirm.popup_centered()
	else:
		_new_run()

func _new_run() -> void:
	ActScreen.launch = "new"
	_open(ACT_SCENE)

func _open(scene: String) -> void:
	opened_scene = scene
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(scene)

func _open_settings() -> void:
	settings_dialog.open()

func _show_credits() -> void:
	credits_dialog.popup_centered()

func _quit() -> void:
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Settings.set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN, get_window(), settings_path)
		get_viewport().set_input_as_handled()
