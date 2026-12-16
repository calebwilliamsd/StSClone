class_name GameSettings
extends RefCounted

# Player settings: window, interface size, animation speed, motion, volume,
# controls, language and the last profile slot used.
# They are kept apart from runs, as plain JSON, so a damaged settings file
# never touches a save and never decodes anything but plain values.
const DEFAULT_PATH := "user://settings.json"
const MAX_BYTES := 16 * 1024
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(900, 700), Vector2i(1280, 800), Vector2i(1440, 900),
	Vector2i(1600, 1000), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const UI_SCALES: Array[float] = [0.85, 1.0, 1.15, 1.3, 1.5]
const ANIMATION_SPEEDS: Array[float] = [0.5, 1.0, 1.5, 2.0]
const VOLUME_KEYS := ["master_volume", "music_volume", "sfx_volume"]
const Localization = preload("res://scripts/localization.gd")
const PROFILE_SLOTS := 3
const MUSIC_BUS := "Music"
const Controls = preload("res://scripts/controls.gd")
const SFX_BUS := "SFX"
# The smallest layout every screen is built for. A larger interface size only
# applies where the window still holds this layout.
const LAYOUT_MIN := Vector2i(900, 700)

# Window mode and size are applied once per launch, so moving between screens
# does not undo a size the player set by dragging the window.
static var display_applied := false

static func defaults() -> Dictionary:
	return {
		"fullscreen": false,
		"resolution": Vector2i(1440, 900),
		"ui_scale": 1.0,
		"animation_speed": 1.0,
		"reduced_motion": false,
		"master_volume": 80,
		"music_volume": 70,
		"sfx_volume": 80,
	}

static func language_of(settings: Dictionary) -> String:
	return settings.get("language", Localization.DEFAULT_LOCALE)

static func profile_slot_of(settings: Dictionary) -> int:
	return settings.get("profile_slot", 1)

static func _nearest(value: float, choices: Array[float]) -> float:
	for choice in choices:
		if absf(choice - value) < 0.001:
			return choice
	return NAN

# Keeps only known keys with values the game offers. Anything else falls back
# to the default for that key.
static func sanitize(raw: Variant) -> Dictionary:
	var clean := defaults()
	if typeof(raw) != TYPE_DICTIONARY:
		return clean
	for key in ["fullscreen", "reduced_motion"]:
		if typeof(raw.get(key)) == TYPE_BOOL:
			clean[key] = raw[key]
	# Present only once the first-run hint has been shown.
	if raw.get("seen_tutorial") is bool and raw.seen_tutorial:
		clean["seen_tutorial"] = true
	var resolution: Variant = raw.get("resolution")
	if typeof(resolution) == TYPE_STRING:
		resolution = parse_resolution(resolution)
	if typeof(resolution) == TYPE_VECTOR2I and RESOLUTIONS.has(resolution):
		clean.resolution = resolution
	for pair in [["ui_scale", UI_SCALES], ["animation_speed", ANIMATION_SPEEDS]]:
		var value: Variant = raw.get(pair[0])
		if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
			var choice := _nearest(float(value), pair[1])
			if not is_nan(choice):
				clean[pair[0]] = choice
	for key in VOLUME_KEYS:
		var value: Variant = raw.get(key)
		if typeof(value) in [TYPE_INT, TYPE_FLOAT] and not is_nan(float(value)):
			clean[key] = clampi(roundi(float(value)), 0, 100)
	# Language and profile slot are kept only once chosen; language_of and
	# profile_slot_of give their defaults.
	if typeof(raw.get("language")) == TYPE_STRING and Localization.is_available(raw.language):
		clean.language = raw.language
	var slot: Variant = raw.get("profile_slot")
	if typeof(slot) in [TYPE_INT, TYPE_FLOAT] and float(slot) == roundf(float(slot)) \
			and int(slot) >= 1 and int(slot) <= PROFILE_SLOTS:
		clean.profile_slot = int(slot)
	# Changed keys and buttons. Left out entirely while every action is at its default.
	var bindings := Controls.sanitize(raw.get("bindings"))
	if not bindings.is_empty():
		clean.bindings = bindings
	return clean

static func resolution_text(resolution: Vector2i) -> String:
	return "%dx%d" % [resolution.x, resolution.y]

static func parse_resolution(text: String) -> Variant:
	var parts := text.split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return null
	return Vector2i(parts[0].to_int(), parts[1].to_int())

static func to_json(settings: Dictionary) -> String:
	var clean := sanitize(settings)
	clean.resolution = resolution_text(clean.resolution)
	return JSON.stringify(clean, "\t", true)

static func load_from(path := DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return defaults()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return defaults()
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return defaults()
	return sanitize(json.data)

# Writes beside the file first, so a failed write leaves the old settings.
static func save_to(settings: Dictionary, path := DEFAULT_PATH) -> bool:
	# The first-run hint is shown once. A settings window opened before it never brings it back.
	if not settings.get("seen_tutorial", false) and tutorial_seen(path):
		settings = settings.merged({"seen_tutorial": true}, true)
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_json(settings))
	file.close()
	if file.get_error() != OK:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),
		ProjectSettings.globalize_path(path)) == OK

# The interface size actually used: the chosen size, made smaller where the
# window could not otherwise hold the smallest layout.
static func effective_ui_scale(chosen: float, window_size: Vector2i) -> float:
	if window_size.x <= 0 or window_size.y <= 0:
		return chosen
	var room := minf(float(window_size.x) / LAYOUT_MIN.x, float(window_size.y) / LAYOUT_MIN.y)
	return minf(chosen, maxf(room, UI_SCALES[0]))

static func volume_db(percent: int) -> float:
	return linear_to_db(clampi(percent, 0, 100) / 100.0) if percent > 0 else -80.0

static func ensure_buses() -> void:
	for bus in [MUSIC_BUS, SFX_BUS]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")

static func apply_audio(settings: Dictionary) -> void:
	ensure_buses()
	for pair in [["Master", "master_volume"], [MUSIC_BUS, "music_volume"], [SFX_BUS, "sfx_volume"]]:
		var index := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(index, volume_db(settings[pair[1]]))
		AudioServer.set_bus_mute(index, settings[pair[1]] == 0)

static func apply_scale(settings: Dictionary, window: Window) -> void:
	window.content_scale_factor = effective_ui_scale(settings.ui_scale, window.size)

static func apply_display(settings: Dictionary, window: Window) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if settings.fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var target: Vector2i = settings.resolution
	if usable.size.x > 0 and usable.size.y > 0:
		target = Vector2i(mini(target.x, usable.size.x), mini(target.y, usable.size.y))
	target = Vector2i(maxi(target.x, LAYOUT_MIN.x), maxi(target.y, LAYOUT_MIN.y))
	window.size = target
	if usable.size.x > 0:
		window.position = usable.position + (usable.size - target) / 2

# Everything but the window itself, which apply_display handles.
static func apply(settings: Dictionary, window: Window) -> void:
	Engine.time_scale = settings.animation_speed
	Localization.apply(language_of(settings))
	apply_audio(settings)
	Controls.apply(settings.get("bindings", {}))
	apply_scale(settings, window)

# Called by each screen as it opens: loads the saved settings and applies them.
static func apply_saved(window: Window, path := DEFAULT_PATH) -> Dictionary:
	var settings := load_from(path)
	apply(settings, window)
	if not display_applied:
		display_applied = true
		apply_display(settings, window)
	for connection in window.size_changed.get_connections():
		if connection.callable.get_method() == "_rescale_from_file":
			window.size_changed.disconnect(connection.callable)
	window.size_changed.connect(_rescale_from_file.bind(window, path))
	return settings

static func _rescale_from_file(window: Window, path: String) -> void:
	apply_scale(load_from(path), window)

# The first new run offers the How to play guide once.
static func tutorial_seen(path := DEFAULT_PATH) -> bool:
	return load_from(path).get("seen_tutorial", false)

static func mark_tutorial_seen(path := DEFAULT_PATH) -> bool:
	var settings := load_from(path)
	settings.seen_tutorial = true
	return save_to(settings, path)

# F11 and the settings window both use this.
static func set_fullscreen(enabled: bool, window: Window, path := DEFAULT_PATH) -> Dictionary:
	var settings := load_from(path)
	settings.fullscreen = enabled
	save_to(settings, path)
	apply_display(settings, window)
	return settings
