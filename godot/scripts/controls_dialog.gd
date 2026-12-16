extends AcceptDialog

# Lists every action with its keys and controller buttons. Rebind waits for
# the next key or button; Escape backs out. A key another action uses is
# swapped, or refused with a reason when there is nothing to swap.
const Settings = preload("res://scripts/game_settings.gd")
const Controls = preload("res://scripts/controls.gd")

signal bindings_changed(bindings: Dictionary)

var settings_path: String = Settings.DEFAULT_PATH
var bindings := {}
var rows := {}
var buttons := {}
var status: Label
var listening := ""
var restore: Button

func _init(path: String = Settings.DEFAULT_PATH) -> void:
	settings_path = path
	title = "Controls"
	ok_button_text = "Close"
	min_size = Vector2i(560, 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	bindings = Settings.load_from(settings_path).get("bindings", {})
	_build()
	_show_values()
	canceled.connect(_stop_listening)
	confirmed.connect(_stop_listening)

func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var note := Label.new()
	note.text = "Keyboard  ·  Controller. Choose Rebind, then press a key or a controller button."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.modulate = Color(1, 1, 1, 0.75)
	column.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	scroll.add_child(grid)
	for action in Controls.ACTIONS:
		var name_label := Label.new()
		name_label.text = Controls.LABELS[action]
		name_label.custom_minimum_size.x = 190
		grid.add_child(name_label)
		var keys := Label.new()
		keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(keys)
		rows[action] = keys
		var button := Button.new()
		button.text = "Rebind"
		button.accessibility_name = "Rebind " + Controls.LABELS[action]
		button.pressed.connect(start_rebind.bind(action))
		grid.add_child(button)
		buttons[action] = button
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 520
	column.add_child(status)
	restore = Button.new()
	restore.text = "Restore default controls"
	restore.pressed.connect(restore_defaults)
	column.add_child(restore)

func _show_values() -> void:
	for action in Controls.ACTIONS:
		rows[action].text = "%s  ·  %s" % [Controls.describe(bindings, action, "keys"),
			Controls.describe(bindings, action, "pads")]
		buttons[action].text = "Press…" if listening == action else "Rebind"

func start_rebind(action: String) -> void:
	listening = action
	Controls.capturing = true
	status.text = "Press a key or controller button for %s. Escape cancels." % Controls.LABELS[action]
	_show_values()

func _stop_listening() -> void:
	listening = ""
	Controls.capturing = false
	_show_values()

# Takes the next key or button press while a rebind waits. Returns true when
# the press was used here.
func capture(event: InputEvent) -> bool:
	if listening.is_empty() or Controls.kind_of(event).is_empty() or not event.pressed or event.is_echo():
		return false
	var action := listening
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		_stop_listening()
		status.text = "Rebind cancelled."
		return true
	var result := Controls.rebind(bindings, action, event)
	_stop_listening()
	status.text = result.message
	if result.ok:
		_save(result.bindings)
	if is_inside_tree() and buttons.has(action):
		buttons[action].grab_focus()
	return true

func _input(event: InputEvent) -> void:
	if capture(event):
		set_input_as_handled()

func restore_defaults() -> void:
	_stop_listening()
	_save({})
	status.text = "Default keys and buttons restored."

func _save(next: Dictionary) -> void:
	var settings := Settings.load_from(settings_path)
	settings.erase("bindings")
	if not next.is_empty():
		settings.bindings = next
	settings = Settings.sanitize(settings)
	Settings.save_to(settings, settings_path)
	bindings = settings.get("bindings", {})
	Controls.apply(bindings)
	_show_values()
	bindings_changed.emit(bindings)

func open() -> void:
	bindings = Settings.load_from(settings_path).get("bindings", {})
	status.text = ""
	_stop_listening()
	popup_centered()
	buttons[Controls.ACTIONS[0]].grab_focus.call_deferred()
