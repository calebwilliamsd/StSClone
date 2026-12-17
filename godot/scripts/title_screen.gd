extends Control

# The first screen the game opens on: continue the saved run, start a new one,
# open settings or credits, or quit.

const Save = preload("res://scripts/run_save.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const Music = preload("res://scripts/music_player.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")
const ActScreen = preload("res://scripts/act_screen.gd")
const Profiles = preload("res://scripts/profiles.gd")
const ProfilePicker = preload("res://scripts/profile_picker.gd")
const HowToPlay = preload("res://scripts/how_to_play.gd")
const LibraryScreen = preload("res://scripts/library_screen.gd")
const ACT_SCENE := "res://scenes/act_screen.tscn"
const Style = preload("res://scripts/slice/slice_style.gd")
const COVER = preload("res://assets/ui/rooms/title.jpg")
const CREDITS := """[center][font_size=26][color=#edcf9b]Bellwrought[/color][/font_size]

A deckbuilding climb through drowned bell towers.

[b]Made by[/b]
Caleb, with Claude as a coding partner

[b]Art, sound and cards[/b]
Made for this game

[b]Engine[/b]
Godot Engine, used under the MIT license.
Press Engine license below for the full notice.[/center]"""

# Empty until _ready fills it from the remembered profile slot. A test may set
# it first to point the screen at another file.
var save_path := ""
var settings_path: String = Settings.DEFAULT_PATH
var profile_picker
var shown_language := ""
var buttons := {}
var saved_note: Label
var new_confirm: ConfirmationDialog
var credits_dialog: AcceptDialog
var license_dialog: AcceptDialog
var settings_dialog
var how_to_play
var library
var opened_scene := ""

# A thin gold rule with a diamond, between the name and the menu.
class Flourish extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(300, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var middle := size * 0.5
		var gold := Color("#d9a85a")
		for side in [-1.0, 1.0]:
			var points := PackedVector2Array([middle + Vector2(side * 12, 0), middle + Vector2(side * size.x * 0.46, 0)])
			draw_polyline_colors(points, PackedColorArray([Color(gold, 0.9), Color(gold, 0.0)]), 1.5, true)
		var diamond := PackedVector2Array([middle + Vector2(0, -5), middle + Vector2(5, 0), middle + Vector2(0, 5), middle + Vector2(-5, 0)])
		draw_colored_polygon(diamond, Color("#f2c46b"))

func _ready() -> void:
	get_window().min_size = Vector2i(900, 700)
	get_tree().paused = false
	if "--vertical-slice" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/vertical_slice.tscn")
		return
	var settings := Settings.apply_saved(get_window(), settings_path)
	Profiles.active = Settings.profile_slot_of(settings)
	shown_language = Settings.language_of(settings)
	if save_path.is_empty():
		save_path = Profiles.run_path(Profiles.active)
	_build()
	refresh()
	Music.request("title")

# The cover fills the window. Its figures stand at the right, so wide and
# narrow windows both keep that side and crop the left, under the menu.
func _draw() -> void:
	var art := Vector2(COVER.get_size())
	var grown := maxf(size.x / art.x, size.y / art.y)
	var shown := art * grown
	draw_texture_rect(COVER, Rect2(Vector2(size.x - shown.x, (size.y - shown.y) * 0.4), shown), false)
	var edge := minf(size.x, 820.0)
	var dark := Color(0.03, 0.035, 0.06, 0.93)
	var clear := Color(0.03, 0.035, 0.06, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(edge * 0.45, 0), Vector2(edge * 0.45, size.y), Vector2(0, size.y)]),
		PackedColorArray([dark, Color(dark, 0.84), Color(dark, 0.84), dark]))
	draw_polygon(PackedVector2Array([Vector2(edge * 0.45, 0), Vector2(edge, 0), Vector2(edge, size.y), Vector2(edge * 0.45, size.y)]),
		PackedColorArray([Color(dark, 0.84), clear, clear, Color(dark, 0.84)]))

func _build() -> void:
	resized.connect(queue_redraw)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = 34
	center.offset_right = 494
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size.x = 380
	center.add_child(column)
	var name_label := Style.label("Bellwrought", "title", 76, Style.GOLD, 16)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.label_settings.shadow_size = 10
	name_label.label_settings.shadow_color = Color(0, 0, 0, 0.55)
	name_label.label_settings.shadow_offset = Vector2(0, 5)
	column.add_child(name_label)
	var tagline := Style.label(tr("TITLE_TAGLINE"), "body", 19, Color("#e6d9bf"), 6)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tagline)
	column.add_child(Flourish.new())
	# One menu: the likeliest choice large and lit, the rest smaller and plain.
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 8)
	column.add_child(menu)
	for entry in [["continue", "TITLE_CONTINUE", _continue], ["new", "TITLE_NEW_RUN", _ask_new_run],
			["help", "How to play", func(): how_to_play.open()], ["library", "Library", func(): library.open()],
			["settings", "TITLE_SETTINGS", _open_settings], ["credits", "TITLE_CREDITS", _show_credits],
			["quit", "TITLE_QUIT", _quit]]:
		var button := Button.new()
		button.text = tr(entry[1])
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(func(): Sounds.ui("button"))
		button.pressed.connect(entry[2])
		if entry[0] == "quit":
			var gap := Control.new()
			gap.custom_minimum_size.y = 4
			menu.add_child(gap)
		menu.add_child(button)
		buttons[entry[0]] = button
		_emphasize(button, entry[0] in ["continue", "new"])
		if entry[0] == "continue":
			saved_note = Label.new()
			saved_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			saved_note.add_theme_font_size_override("font_size", 16)
			saved_note.add_theme_color_override("font_color", Color("#cdbfa5"))
			menu.add_child(saved_note)
	# The profile row sits below the menu, quieter than it.
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	column.add_child(gap)
	profile_picker = ProfilePicker.new(Profiles.active)
	profile_picker.slot_chosen.connect(_choose_profile)
	profile_picker.slot_deleted.connect(func(_slot: int): refresh())
	column.add_child(profile_picker)
	_style_profiles()
	new_confirm = ConfirmationDialog.new()
	new_confirm.title = tr("TITLE_NEW_CONFIRM_TITLE")
	new_confirm.dialog_text = tr("TITLE_NEW_CONFIRM_TEXT")
	new_confirm.ok_button_text = tr("TITLE_NEW_CONFIRM_OK")
	new_confirm.confirmed.connect(_new_run)
	add_child(new_confirm)
	credits_dialog = AcceptDialog.new()
	credits_dialog.title = tr("TITLE_CREDITS_TITLE")
	var credits := RichTextLabel.new()
	credits.bbcode_enabled = true
	credits.fit_content = true
	credits.custom_minimum_size = Vector2(460, 0)
	credits.text = CREDITS
	credits_dialog.add_child(credits)
	credits_dialog.add_button(tr("TITLE_ENGINE_LICENSE"), true, "license")
	credits_dialog.custom_action.connect(func(action):
		if action == "license":
			license_dialog.popup_centered(Vector2i(640, 520)))
	add_child(credits_dialog)
	license_dialog = AcceptDialog.new()
	license_dialog.title = tr("TITLE_LICENSE_TITLE")
	var license := RichTextLabel.new()
	license.custom_minimum_size = Vector2(600, 420)
	license.text = Engine.get_license_text()
	license_dialog.add_child(license)
	add_child(license_dialog)
	settings_dialog = SettingsDialog.new(settings_path)
	settings_dialog.settings_changed.connect(_settings_changed)
	add_child(settings_dialog)
	how_to_play = HowToPlay.new()
	add_child(how_to_play)
	library = LibraryScreen.new()
	add_child(library)

# The lit, larger plate for the one action the screen expects next; the others
# are plain and a step smaller.
static func _emphasize(button: Button, primary: bool) -> void:
	button.theme_type_variation = "EmberButton" if primary else ""
	button.custom_minimum_size = Vector2(360, 58) if primary else Vector2(290, 44)
	button.add_theme_font_size_override("font_size", 25 if primary else 19)

# The profile slots are a quiet row under the menu. Deleting is offered only
# for a slot that has something in it.
func _style_profiles() -> void:
	var heading := profile_picker.get_child(0) as Label
	if heading != null:
		heading.add_theme_font_size_override("font_size", 16)
	for button in profile_picker.slot_buttons:
		button.custom_minimum_size = Vector2(122, 62)
		button.add_theme_font_size_override("font_size", 15)
	profile_picker.delete_button.add_theme_font_size_override("font_size", 15)
	profile_picker.delete_button.add_theme_color_override("font_color", Color("#c9a98a"))
	_show_delete()

func _show_delete() -> void:
	var delete: Button = profile_picker.delete_button
	var offered := not delete.disabled
	# Kept in the layout either way, so the menu does not shift.
	delete.modulate.a = 1.0 if offered else 0.0
	delete.mouse_filter = Control.MOUSE_FILTER_STOP if offered else Control.MOUSE_FILTER_IGNORE
	delete.focus_mode = Control.FOCUS_ALL if offered else Control.FOCUS_NONE

# Shows Continue only when a saved run can be read, and says whose run it is.
func refresh() -> void:
	var summary := saved_run_summary(save_path)
	buttons["continue"].visible = not summary.is_empty()
	saved_note.visible = buttons["continue"].visible
	# Only the likeliest choice is lit.
	_emphasize(buttons["new"], not buttons["continue"].visible)
	saved_note.text = summary
	_show_delete()
	(buttons["continue"] if buttons["continue"].visible else buttons["new"]).grab_focus.call_deferred()

static func saved_run_summary(path: String) -> String:
	return Profiles.run_summary(path)

# Picking a profile points Continue and New run at that slot's files and
# remembers the slot for the next launch.
func _choose_profile(slot: int) -> void:
	Profiles.active = slot
	Profiles.remember(slot, settings_path)
	save_path = Profiles.run_path(slot)
	refresh()

# A new language takes effect by rebuilding the screen.
func _settings_changed(changed: Dictionary) -> void:
	if Settings.language_of(changed) != shown_language and is_inside_tree() \
			and get_tree().current_scene == self:
		get_tree().reload_current_scene.call_deferred()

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
