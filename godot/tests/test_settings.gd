extends SceneTree

# Settings: saved values survive a round trip, bad files fall back to the
# defaults, and applying them sets the time scale, buses and interface size.
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const PATH := "user://test-settings.json"
const EXPECTED_CHECKS := 27

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_exercise")

func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _remove() -> void:
	for path in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _exercise() -> void:
	_remove()
	var defaults := Settings.defaults()
	_check("a missing file gives the defaults", Settings.load_from(PATH) == defaults)
	_check("defaults are already clean", Settings.sanitize(defaults) == defaults)

	var chosen := {"fullscreen": true, "resolution": Vector2i(1920, 1080), "ui_scale": 1.3,
		"animation_speed": 2.0, "reduced_motion": true, "master_volume": 55,
		"music_volume": 0, "sfx_volume": 100}
	_check("saving succeeds", Settings.save_to(chosen, PATH))
	_check("no temporary file is left behind", not FileAccess.file_exists(PATH + ".tmp"))
	_check("every saved value comes back", Settings.load_from(PATH) == chosen)
	var text := FileAccess.get_file_as_string(PATH)
	_check("the file is plain JSON with the size written out", text.contains("\"1920x1080\"") and JSON.parse_string(text) is Dictionary)

	_write("{ not json")
	_check("a damaged file gives the defaults", Settings.load_from(PATH) == defaults)
	_write("[1, 2, 3]")
	_check("a file that is not an object gives the defaults", Settings.load_from(PATH) == defaults)
	_write(JSON.stringify({"fullscreen": "yes", "resolution": "123x45", "ui_scale": 7,
		"animation_speed": 1.5, "master_volume": 250, "music_volume": -3, "sfx_volume": 42.6,
		"unknown": true}))
	var mixed := Settings.load_from(PATH)
	_check("a fullscreen value that is not true or false is ignored", mixed.fullscreen == false)
	_check("a size the game does not offer is ignored", mixed.resolution == defaults.resolution)
	_check("an interface size the game does not offer is ignored", mixed.ui_scale == 1.0)
	_check("an offered animation speed is kept", mixed.animation_speed == 1.5)
	_check("volumes are held between 0 and 100 and rounded", mixed.master_volume == 100 and mixed.music_volume == 0 and mixed.sfx_volume == 43)
	_check("unknown keys are dropped", not mixed.has("unknown") and mixed.size() == defaults.size())
	_write("x".repeat(Settings.MAX_BYTES + 1))
	_check("an oversized file is not read", Settings.load_from(PATH) == defaults)

	_check("a large window keeps the chosen interface size", Settings.effective_ui_scale(1.5, Vector2i(1920, 1080)) == 1.5)
	_check("a small window lowers a large interface size", is_equal_approx(Settings.effective_ui_scale(1.5, Vector2i(900, 700)), 1.0))
	_check("a small interface size is never raised", Settings.effective_ui_scale(0.85, Vector2i(900, 700)) == 0.85)
	_check("silence mutes", Settings.volume_db(0) <= -80.0 and is_equal_approx(Settings.volume_db(100), 0.0))

	var window := get_root()
	var time_before := Engine.time_scale
	Settings.apply(chosen, window)
	var music := AudioServer.get_bus_index(Settings.MUSIC_BUS)
	var sfx := AudioServer.get_bus_index(Settings.SFX_BUS)
	_check("music and sound effect buses exist and feed the master bus", music > 0 and sfx > 0
		and AudioServer.get_bus_send(music) == "Master" and AudioServer.get_bus_send(sfx) == "Master")
	_check("animation speed sets the time scale", Engine.time_scale == 2.0)
	_check("music at 0 is muted and sound effects at 100 are full", AudioServer.is_bus_mute(music)
		and not AudioServer.is_bus_mute(sfx) and is_equal_approx(AudioServer.get_bus_volume_db(sfx), 0.0))
	Settings.ensure_buses()
	_check("applying again adds no buses", AudioServer.bus_count == 3)

	_remove()
	var dialog := SettingsDialog.new(PATH)
	window.add_child(dialog)
	dialog.animation_speed.select(0)
	dialog.animation_speed.item_selected.emit(0)
	_check("choosing a speed in the window saves it", Settings.load_from(PATH).animation_speed == 0.5)
	_check("and applies it at once", Engine.time_scale == 0.5)
	dialog.volumes.sfx_volume.value = 35
	_check("moving a volume slider saves it", Settings.load_from(PATH).sfx_volume == 35)
	dialog.restore_defaults()
	_check("restoring defaults saves the defaults", Settings.load_from(PATH) == defaults and Engine.time_scale == 1.0)
	dialog.queue_free()
	_remove()
	Engine.time_scale = time_before

	_check("settings check count", checks == EXPECTED_CHECKS)
	print("Settings checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)
