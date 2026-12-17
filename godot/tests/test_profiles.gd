extends SceneTree

# Profile slots and interface translation.
const ActScene = preload("res://scenes/act_screen.tscn")
const TitleScene = preload("res://scenes/title_screen.tscn")
const Profiles = preload("res://scripts/profiles.gd")
const Localization = preload("res://scripts/localization.gd")
const Save = preload("res://scripts/run_save.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const Characters = preload("res://scripts/characters.gd")
const KEY_PATTERN := "\"((?:TITLE|PAUSE|SETTINGS|ACT|PROFILE|RUN)_[A-Z0-9_]+)\""
const LOCALIZED_SCRIPTS := ["res://scripts/title_screen.gd", "res://scripts/pause_menu.gd",
	"res://scripts/settings_dialog.gd", "res://scripts/act_screen.gd", "res://scripts/profile_picker.gd",
	"res://scripts/profiles.gd", "res://scripts/localization.gd"]

var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_paths()
	_check_translations()
	var stamp := Time.get_ticks_usec()
	var folder := "user://test-profiles-%d" % stamp
	var settings_path := "user://test-profiles-settings-%d.json" % stamp
	Profiles.storage_override = folder
	await _check_slots(settings_path)
	_check_language(settings_path)
	for slot in range(1, Profiles.SLOT_COUNT + 1):
		Profiles.delete(slot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
	Profiles.storage_override = ""
	Profiles.active = 1
	TranslationServer.set_locale(Localization.DEFAULT_LOCALE)
	print("Profile checks passed: %d" % checks)
	quit(1 if failed else 0)

func _check_paths() -> void:
	_check(Profiles.run_path(1) == Save.DEFAULT_PATH and Profiles.run_path(1) == "user://bellwrought-run.dat",
		"Profile 1 must keep the old run save path.")
	_check(Profiles.ledger_path(1) == Ledger.DEFAULT_PATH and Profiles.ledger_path(1) == "user://bellwrought-ledger.dat",
		"Profile 1 must keep the old run history path.")
	var seen := {}
	for slot in range(1, Profiles.SLOT_COUNT + 1):
		seen[Profiles.run_path(slot)] = true
		seen[Profiles.ledger_path(slot)] = true
		_check(Profiles.run_path(slot).begins_with("user://") and Profiles.ledger_path(slot).begins_with("user://"),
			"Profile %d must save in user data." % slot)
	_check(seen.size() == Profiles.SLOT_COUNT * 2, "Every profile must have its own run save and run history.")
	_check(Profiles.SLOT_COUNT == 3, "There must be three profiles.")
	_check(not Profiles.valid_slot(0) and not Profiles.valid_slot(4) and Profiles.valid_slot(2),
		"Only slots 1 to 3 are profiles.")
	var screen = ActScene.instantiate()
	_check(screen.save_path == Save.DEFAULT_PATH and screen.ledger_path == Ledger.DEFAULT_PATH,
		"The act screen must use the old files for Profile 1.")
	screen.free()

func _check_slots(settings_path: String) -> void:
	for slot in range(1, Profiles.SLOT_COUNT + 1):
		_check(Profiles.summary(slot).empty, "Profile %d must start empty." % slot)
	_check(Profiles.describe(Profiles.summary(1)).contains("Empty"), "An empty profile must say Empty.")

	# A run started in Profile 2 saves only there.
	Profiles.active = 2
	var screen = ActScene.instantiate()
	_check(screen.save_path == Profiles.run_path(2) and screen.ledger_path == Profiles.ledger_path(2),
		"The act screen must take its files from the chosen profile.")
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "42"
	screen.character_picker.select(Characters.IDS.find("bellkeeper"))
	screen.new_run_button.pressed.emit()
	await process_frame
	screen.run.state.erase("gifts")
	screen._enter_room(screen.run.legal_rooms()[0])
	await process_frame
	screen.queue_free()
	await process_frame
	_check(Save.exists(Profiles.run_path(2)) and not Save.exists(Profiles.run_path(1))
		and not Save.exists(Profiles.run_path(3)), "A run in Profile 2 must not touch the other profiles.")
	var second := Profiles.summary(2)
	_check(not second.empty and second.run.get("character") == "Bellkeeper" and second.run.get("act") == 1
		and second.run.hp > 0 and second.run.hp <= second.run.max_hp and second.wins == 0,
		"Profile 2 must sum up its Bellkeeper run in act 1 with its HP.")
	var described := Profiles.describe(second)
	_check(described.begins_with("Profile 2") and described.contains("Bellkeeper · Act 1")
		and described.contains("Wins: 0"), "Profile 2's button must show its run and wins.")

	# Records in Profile 3 count only there.
	var history := Ledger.fresh()
	history.attempts = 3
	history.victories = 2
	_check(Save.write(history, Profiles.ledger_path(3)).ok, "Profile 3's history must save.")
	var third := Profiles.summary(3)
	_check(not third.empty and third.run.is_empty() and third.wins == 2,
		"Profile 3 must show its wins without a run.")
	_check(Profiles.describe(third).contains("No run in progress") and Profiles.describe(third).contains("Wins: 2"),
		"A profile with records but no run must say so.")
	_check(Profiles.summary(1).empty and Profiles.summary(2).wins == 0, "Wins must stay in their own profile.")

	# The title screen remembers the chosen profile in the settings file.
	Profiles.active = 1
	var title = TitleScene.instantiate()
	title.settings_path = settings_path
	root.add_child(title)
	await process_frame
	_check(title.save_path == Profiles.run_path(1) and title.profile_picker.slot == 1
		and not title.buttons["continue"].visible, "With no settings, the title must open on Profile 1.")
	_check(title.profile_picker.slot_buttons.size() == 3
		and title.profile_picker.slot_buttons[1].text.contains("Bellkeeper"),
		"The title must list three profiles with their runs.")
	_check(title.profile_picker.delete_button.disabled, "An empty profile cannot be deleted.")
	title.profile_picker.slot_buttons[1].pressed.emit()
	_check(Profiles.active == 2 and title.save_path == Profiles.run_path(2)
		and title.buttons["continue"].visible and title.saved_note.text.begins_with("Bellkeeper · Act 1"),
		"Choosing Profile 2 must offer its saved run.")
	_check(Profiles.load_slot(settings_path) == 2, "The chosen profile must be saved in the settings file.")
	title.queue_free()
	await process_frame
	Profiles.active = 1
	title = TitleScene.instantiate()
	title.settings_path = settings_path
	root.add_child(title)
	await process_frame
	_check(Profiles.active == 2 and title.profile_picker.slot == 2 and title.save_path == Profiles.run_path(2)
		and title.profile_picker.slot_buttons[1].button_pressed, "The title must reopen on the last profile used.")
	title._continue()
	_check(title.opened_scene == title.ACT_SCENE and Profiles.active == 2,
		"Continue must open the run of the chosen profile.")

	# Deleting asks first and clears only the chosen profile.
	_check(not title.profile_picker.delete_button.disabled, "A profile with a run can be deleted.")
	title.profile_picker.delete_button.pressed.emit()
	_check(title.profile_picker.delete_confirm.visible
		and title.profile_picker.delete_confirm.dialog_text.contains("Profile 2"),
		"Deleting must ask for confirmation first.")
	_check(Save.exists(Profiles.run_path(2)), "Nothing is deleted before confirming.")
	title.profile_picker.delete_confirm.confirmed.emit()
	title.profile_picker.delete_confirm.hide()
	_check(not Save.exists(Profiles.run_path(2)) and not Save.exists(Profiles.ledger_path(2))
		and Profiles.summary(2).empty, "Deleting must remove the profile's run and history.")
	_check(not title.buttons["continue"].visible and title.profile_picker.slot_buttons[1].text.contains("Empty"),
		"After deleting, the title must show the profile as empty.")
	_check(Save.exists(Profiles.ledger_path(3)) and Profiles.summary(3).wins == 2,
		"Deleting one profile must keep the others.")
	_check(Profiles.load_slot(settings_path) == 2, "Deleting a profile keeps the settings.")
	title.queue_free()
	await process_frame
	_check(Profiles.delete(3) and Profiles.summary(3).empty, "Profile 3 must delete too.")
	_check(not Profiles.delete(0) and not Profiles.remember(4, settings_path), "Bad slots are refused.")

func _check_translations() -> void:
	var table := Localization.read_csv()
	_check(table.get("header", PackedStringArray()).size() >= 2 and table.header[0] == "keys"
		and table.header[1] == "en", "The interface table must start with keys,en.")
	var listed: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	_check(listed.has("res://translations/ui.en.translation"), "project.godot must register the interface table.")
	_check(Localization.available_locales() == PackedStringArray(Array(table.locales)),
		"The language list must match the locales in the table.")
	TranslationServer.set_locale("en")
	_check(Localization.text("TITLE_CONTINUE") == "Continue" and Localization.text("PAUSE_HEADING") == "Paused",
		"English interface text must load from the table.")
	var used := {}
	var pattern := RegEx.create_from_string(KEY_PATTERN)
	for path in LOCALIZED_SCRIPTS:
		var source := FileAccess.get_file_as_string(path)
		_check(not source.is_empty(), "Could not read %s." % path)
		for found in pattern.search_all(source):
			used[found.get_string(1)] = path
	_check(used.size() >= 40, "The menus must use the interface table (found %d keys)." % used.size())
	for key in used:
		_check(table.rows.has(key), "Key %s in %s is missing from the table." % [key, used[key]])
		_check(Localization.text(key) != key, "Key %s must translate." % key)
	for key in table.rows:
		_check(used.has(key), "Key %s in the table is not used." % key)
		for locale in table.locales:
			_check(not str(table.rows[key].get(locale, "")).is_empty(), "Key %s has no %s text." % [key, locale])

func _check_language(settings_path: String) -> void:
	_check(Settings.language_of(Settings.defaults()) == "en", "English must be the default language.")
	_check(Settings.language_of(Settings.sanitize({"language": "xx"})) == "en"
		and Settings.language_of(Settings.sanitize({"language": 3})) == "en"
		and Settings.sanitize({"language": "en"}).language == "en", "Unknown languages must fall back to English.")
	_check(Settings.profile_slot_of(Settings.defaults()) == 1
		and Settings.profile_slot_of(Settings.sanitize({"profile_slot": 9})) == 1
		and Settings.profile_slot_of(Settings.sanitize({"profile_slot": 2.0})) == 2
		and Settings.profile_slot_of(Settings.sanitize({"profile_slot": 2.5})) == 1, "Only slots 1 to 3 are kept.")
	var saved := Settings.load_from(settings_path)
	saved.language = "en"
	_check(Settings.save_to(saved, settings_path) and Settings.language_of(Settings.load_from(settings_path)) == "en"
		and Settings.load_from(settings_path).has("language"),
		"The language must save in the settings file.")
	TranslationServer.set_locale("de")
	Settings.apply_saved(root, settings_path)
	_check(TranslationServer.get_locale() == "en", "The saved language must apply at start.")
	var dialog = SettingsDialog.new(settings_path)
	root.add_child(dialog)
	_check(dialog.language.item_count == Localization.available_locales().size()
		and dialog.language.get_item_text(0) == "English", "Settings must list the table's languages.")
	_check(dialog.title == "Settings" and dialog.fullscreen.text == "Full screen (F11)",
		"The settings window must show its English text.")
	TranslationServer.set_locale("de")
	dialog.language.select(0)
	dialog.language.item_selected.emit(0)
	_check(Settings.load_from(settings_path).get("language") == "en" and TranslationServer.get_locale() == "en",
		"Choosing a language must save and apply it.")
	dialog.restore_defaults()
	_check(Settings.load_from(settings_path).profile_slot == 2, "Restoring default settings keeps the profile.")
	dialog.queue_free()

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("FAIL: " + message)
