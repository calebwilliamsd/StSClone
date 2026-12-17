extends CanvasLayer

# The in-run menu that Escape opens. It pauses the game underneath it. Every
# room and every combat move is already autosaved, so leaving never loses a run.

signal restart_requested
signal settings_requested
signal title_requested
signal quit_requested

const Style = preload("res://scripts/slice/slice_style.gd")
const HowToPlay = preload("res://scripts/how_to_play.gd")
const LibraryScreen = preload("res://scripts/library_screen.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")
const Backdrop = preload("res://scripts/ui/backdrop.gd")
const Settings = preload("res://scripts/game_settings.gd")

var panel: PanelContainer
var buttons := {}
var restart_confirm: ConfirmationDialog
var was_paused := false
var how_to_play
var library
var shade: ColorRect
## Where the reduced motion setting is read when the menu opens.
var settings_path: String = Settings.DEFAULT_PATH

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	shade = Backdrop.new()
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 300
	panel.add_child(column)
	var heading := Style.label(tr("PAUSE_HEADING"), "title", 36, Style.GOLD, 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	for entry in [["resume", "PAUSE_RESUME", close], ["restart", "PAUSE_RESTART", _ask_restart],
			["help", "How to play", func(): how_to_play.open()],
			["library", "Library", func(): library.open()],
			["settings", "PAUSE_SETTINGS", func(): settings_requested.emit()],
			["title", "PAUSE_TO_TITLE", func(): title_requested.emit()],
			["quit", "PAUSE_QUIT", func(): quit_requested.emit()]]:
		var button := Button.new()
		button.text = tr(entry[1])
		button.custom_minimum_size = Vector2(0, 46)
		button.add_theme_font_size_override("font_size", 19)
		if entry[0] == "resume":
			button.theme_type_variation = "EmberButton"
		button.pressed.connect(entry[2])
		column.add_child(button)
		buttons[entry[0]] = button
	var note := Label.new()
	note.text = tr("PAUSE_NOTE")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color("#b9ad96"))
	column.add_child(note)
	restart_confirm = ConfirmationDialog.new()
	restart_confirm.title = tr("PAUSE_RESTART_TITLE")
	restart_confirm.dialog_text = tr("PAUSE_RESTART_TEXT")
	restart_confirm.ok_button_text = tr("PAUSE_RESTART_OK")
	restart_confirm.process_mode = Node.PROCESS_MODE_ALWAYS
	restart_confirm.confirmed.connect(func(): restart_requested.emit())
	add_child(restart_confirm)
	how_to_play = HowToPlay.new()
	add_child(how_to_play)
	library = LibraryScreen.new()
	add_child(library)

func open() -> void:
	if visible:
		return
	was_paused = get_tree().paused
	get_tree().paused = true
	visible = true
	shade.fade_in(Settings.load_from(settings_path).reduced_motion)
	Sounds.ui("menu_open")
	buttons.resume.grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	visible = false
	Sounds.ui("menu_close")
	restart_confirm.hide()
	how_to_play.hide()
	library.hide()
	get_tree().paused = was_paused

func toggle() -> void:
	if visible:
		close()
	else:
		open()

# The screen under the menu is paused and cannot hear its own pause key, so
# the menu closes itself on Pause or Cancel (Escape, Start or B).
func _unhandled_input(event: InputEvent) -> void:
	if visible and not restart_confirm.visible and (event.is_action_pressed("pause") or event.is_action_pressed("cancel")):
		close()
		get_viewport().set_input_as_handled()

func _ask_restart() -> void:
	restart_confirm.popup_centered()
