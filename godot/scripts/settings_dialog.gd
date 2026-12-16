extends AcceptDialog

# The Settings window, shared by the route map and the combat screens. Every
# change is saved and applied at once.
const Settings = preload("res://scripts/game_settings.gd")
const Localization = preload("res://scripts/localization.gd")
const ControlsDialog = preload("res://scripts/controls_dialog.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")
# Dragging a slider ticks at most this often, in milliseconds.
const TICK_GAP := 70

signal settings_changed(settings: Dictionary)

var settings_path: String = Settings.DEFAULT_PATH
var settings: Dictionary
var fullscreen: CheckButton
var resolution: OptionButton
var ui_scale: OptionButton
var animation_speed: OptionButton
var reduced_motion: CheckButton
var language: OptionButton
var language_codes := PackedStringArray()
var volumes := {}
var volume_labels := {}
var scale_note: Label
var updating := false
var controls_dialog
var last_tick := -TICK_GAP

const VOLUME_NAMES := {
	"master_volume": "SETTINGS_MASTER_VOLUME",
	"music_volume": "SETTINGS_MUSIC_VOLUME",
	"sfx_volume": "SETTINGS_SFX_VOLUME",
}

func _init(path: String = Settings.DEFAULT_PATH) -> void:
	settings_path = path
	title = tr("SETTINGS_TITLE")
	ok_button_text = tr("SETTINGS_CLOSE")
	min_size = Vector2i(460, 0)
	settings = Settings.load_from(settings_path)
	_build()
	_show_values()
	visibility_changed.connect(func():
		if not visible and is_inside_tree():
			Sounds.ui("menu_close"))

func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	fullscreen = CheckButton.new()
	fullscreen.text = tr("SETTINGS_FULLSCREEN")
	fullscreen.accessibility_name = tr("SETTINGS_FULLSCREEN_NAME")
	fullscreen.toggled.connect(func(value: bool): _change("fullscreen", value, true))
	column.add_child(fullscreen)
	resolution = _picker(column, tr("SETTINGS_WINDOW_SIZE"))
	for size in Settings.RESOLUTIONS:
		resolution.add_item("%d × %d" % [size.x, size.y])
	resolution.item_selected.connect(func(index: int): _change("resolution", Settings.RESOLUTIONS[index], true))
	ui_scale = _picker(column, tr("SETTINGS_INTERFACE_SIZE"))
	for value in Settings.UI_SCALES:
		ui_scale.add_item("%d%%" % roundi(value * 100))
	ui_scale.item_selected.connect(func(index: int): _change("ui_scale", Settings.UI_SCALES[index]))
	scale_note = Label.new()
	scale_note.custom_minimum_size.x = 440
	scale_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scale_note.add_theme_font_size_override("font_size", 13)
	scale_note.modulate = Color(1, 1, 1, 0.75)
	column.add_child(scale_note)
	animation_speed = _picker(column, tr("SETTINGS_ANIMATION_SPEED"))
	for value in Settings.ANIMATION_SPEEDS:
		animation_speed.add_item(("%.1f×" % value).replace(".0×", "×"))
	animation_speed.item_selected.connect(func(index: int): _change("animation_speed", Settings.ANIMATION_SPEEDS[index]))
	reduced_motion = CheckButton.new()
	reduced_motion.text = tr("SETTINGS_REDUCE_MOTION")
	reduced_motion.tooltip_text = tr("SETTINGS_REDUCE_MOTION_TIP")
	reduced_motion.toggled.connect(func(value: bool): _change("reduced_motion", value))
	column.add_child(reduced_motion)
	for key in Settings.VOLUME_KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)
		var label := Label.new()
		label.custom_minimum_size.x = 210
		row.add_child(label)
		volume_labels[key] = label
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.custom_minimum_size = Vector2(230, 24)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.accessibility_name = tr(VOLUME_NAMES[key])
		slider.value_changed.connect(func(value: float): _change(key, roundi(value)))
		row.add_child(slider)
		volumes[key] = slider
	_build_controls(column)
	var restore := Button.new()
	restore.text = tr("SETTINGS_RESTORE")
	restore.pressed.connect(restore_defaults)
	column.add_child(restore)
	# Language: one entry per locale the interface table has.
	language = _picker(column, tr("SETTINGS_LANGUAGE"))
	language_codes = Localization.available_locales()
	for code in language_codes:
		language.add_item(Localization.display_name(code))
	language.item_selected.connect(func(index: int): _change("language", language_codes[index]))
	language.tooltip_text = tr("SETTINGS_LANGUAGE_NOTE")

# Keys and controller buttons have their own window, opened from here.
func _build_controls(column: VBoxContainer) -> void:
	var open_controls := Button.new()
	open_controls.text = "Keys and controller…"
	open_controls.tooltip_text = "Rebind each action to another key or controller button."
	column.add_child(open_controls)
	controls_dialog = ControlsDialog.new(settings_path)
	add_child(controls_dialog)
	open_controls.pressed.connect(controls_dialog.open)
	controls_dialog.bindings_changed.connect(func(bindings: Dictionary):
		settings.erase("bindings")
		if not bindings.is_empty():
			settings.bindings = bindings)

func _picker(column: VBoxContainer, label_text: String) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(170, 36)
	picker.accessibility_name = label_text
	row.add_child(picker)
	return picker

func _show_values() -> void:
	updating = true
	fullscreen.button_pressed = settings.fullscreen
	resolution.select(Settings.RESOLUTIONS.find(settings.resolution))
	resolution.disabled = settings.fullscreen
	ui_scale.select(Settings.UI_SCALES.find(settings.ui_scale))
	animation_speed.select(Settings.ANIMATION_SPEEDS.find(settings.animation_speed))
	reduced_motion.button_pressed = settings.reduced_motion
	for key in Settings.VOLUME_KEYS:
		volumes[key].value = settings[key]
		volume_labels[key].text = tr("SETTINGS_VOLUME_LINE") % [tr(VOLUME_NAMES[key]), settings[key]]
	language.select(language_codes.find(Settings.language_of(settings)))
	_show_scale_note()
	updating = false

func _show_scale_note() -> void:
	var window_size := get_tree().root.size if is_inside_tree() else Vector2i.ZERO
	var used := Settings.effective_ui_scale(settings.ui_scale, window_size)
	scale_note.text = "" if is_equal_approx(used, settings.ui_scale) else \
		tr("SETTINGS_SCALE_NOTE") % [roundi(settings.ui_scale * 100), roundi(used * 100)]
	scale_note.visible = not scale_note.text.is_empty()

func _change(key: String, value: Variant, display := false) -> void:
	if updating:
		return
	settings[key] = value
	_commit(display)
	if key in Settings.VOLUME_KEYS and Time.get_ticks_msec() - last_tick >= TICK_GAP:
		# Played after the change, so the effects slider is heard at its new level.
		last_tick = Time.get_ticks_msec()
		Sounds.ui("slider_tick")

func restore_defaults() -> void:
	var was_fullscreen: bool = settings.fullscreen
	var size_before: Vector2i = settings.resolution
	var slot := Settings.profile_slot_of(settings)
	var bindings: Dictionary = settings.get("bindings", {})
	settings = Settings.defaults()
	if slot != 1:
		settings.profile_slot = slot
	# Controls keep their own Restore in the Controls window.
	if not bindings.is_empty():
		settings.bindings = bindings
	_commit(was_fullscreen != settings.fullscreen or size_before != settings.resolution)

func _commit(display: bool) -> void:
	settings = Settings.sanitize(settings)
	Settings.save_to(settings, settings_path)
	if is_inside_tree():
		var window := get_tree().root
		if display:
			Settings.apply_display(settings, window)
		Settings.apply(settings, window)
	_show_values()
	settings_changed.emit(settings)

func open() -> void:
	settings = Settings.load_from(settings_path)
	_show_values()
	reset_size()
	if not visible:
		Sounds.ui("menu_open")
	popup_centered()
