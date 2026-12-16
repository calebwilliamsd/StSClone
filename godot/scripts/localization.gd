class_name Localization
extends RefCounted

# Interface language. The interface strings live in translations/ui.csv (one
# column per locale), which Godot imports and project.godot registers. Card,
# relic and event text is English only for now.
const CSV_PATH := "res://translations/ui.csv"
const DEFAULT_LOCALE := "en"

# The locales the game can show, taken from the translations Godot loaded.
static func available_locales() -> PackedStringArray:
	var locales := PackedStringArray()
	for locale in TranslationServer.get_loaded_locales():
		if not locales.has(locale):
			locales.append(locale)
	if not locales.has(DEFAULT_LOCALE):
		locales.append(DEFAULT_LOCALE)
	locales.sort()
	return locales

static func is_available(locale: String) -> bool:
	return available_locales().has(locale)

# The name a player sees for a locale, written in that locale where the engine
# knows it.
static func display_name(locale: String) -> String:
	var name := TranslationServer.get_locale_name(locale)
	return name if not name.is_empty() else locale

static func apply(locale: String) -> void:
	TranslationServer.set_locale(locale if is_available(locale) else DEFAULT_LOCALE)

static func text(key: String) -> String:
	return String(TranslationServer.translate(key))

# Reads the source table. Used by tests and to list the locales the table has.
static func read_csv(path := CSV_PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"locales": PackedStringArray(), "rows": {}}
	var header := file.get_csv_line()
	var locales := header.slice(1)
	var rows := {}
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < 2 or line[0].is_empty():
			continue
		var values := {}
		for index in range(1, mini(line.size(), header.size())):
			values[header[index]] = line[index]
		rows[line[0]] = values
	file.close()
	return {"header": header, "locales": locales, "rows": rows}
