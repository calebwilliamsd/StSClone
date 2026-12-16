extends CanvasLayer

# The in-run menu that Escape opens. It pauses the game underneath it. Every
# room and every combat move is already autosaved, so leaving never loses a run.

signal restart_requested
signal settings_requested
signal title_requested
signal quit_requested

const GOLD := Color("#edcf9b")
const HowToPlay = preload("res://scripts/how_to_play.gd")
const LibraryScreen = preload("res://scripts/library_screen.gd")

var panel: PanelContainer
var buttons := {}
var restart_confirm: ConfirmationDialog
var was_paused := false
var how_to_play
var library

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.05, 0.08, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#222839")
	style.border_color = Color("#8a7350")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size.x = 300
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "Paused"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", GOLD)
	column.add_child(heading)
	for entry in [["resume", "Resume", close], ["restart", "Restart run", _ask_restart],
			["help", "How to play", func(): how_to_play.open()],
			["library", "Library", func(): library.open()],
			["settings", "Settings", func(): settings_requested.emit()],
			["title", "Quit to title", func(): title_requested.emit()],
			["quit", "Quit game", func(): quit_requested.emit()]]:
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(0, 46)
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(entry[2])
		column.add_child(button)
		buttons[entry[0]] = button
	var note := Label.new()
	note.text = "Your run is saved after every move."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color("#b9ad96"))
	column.add_child(note)
	restart_confirm = ConfirmationDialog.new()
	restart_confirm.title = "Restart run"
	restart_confirm.dialog_text = "Start this run over from the first room?\nThe same character, seed and oath are kept, and this attempt is not recorded."
	restart_confirm.ok_button_text = "Restart"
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
	buttons.resume.grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	visible = false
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
