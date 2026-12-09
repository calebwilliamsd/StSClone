extends RefCounted
## Shared fonts, colors and label helpers for the one-fight vertical slice.
## Fonts are requested from the operating system at run time and are never
## bundled, so the slice ships no third-party font files.

const INK := Color("#f6ead2")
const INK_DIM := Color("#b9ab92")
const OUTLINE := Color("#140d0a")
const GOLD := Color("#f2c46b")
const EMBER := Color("#ff8a3d")
const BLOCK_BLUE := Color("#8fd0ff")
const HP_RED := Color("#d9473b")
const POISON := Color("#7ee07a")
const BUFF := Color("#ffd27a")
const DEBUFF := Color("#c58cff")
const KEYWORD := Color("#f2c46b")
const UP := Color("#8ff08a")
const DOWN := Color("#ff7a6b")

const TYPE_BODY := {
	"attack": Color("#5a1f1a"), "skill": Color("#163f3e"), "power": Color("#5a4116"),
	"status": Color("#3a3342"), "curse": Color("#2a1d2e")
}
const TYPE_RIM := {
	"attack": Color("#e0704f"), "skill": Color("#5fc7b0"), "power": Color("#f0c25e"),
	"status": Color("#a998b8"), "curse": Color("#8c6aa0")
}
const RARITY_BANNER := {
	"basic": Color("#5d5a55"), "common": Color("#5d5a55"),
	"uncommon": Color("#2f6f8f"), "rare": Color("#b8872a"), "special": Color("#6b4f8a")
}

static var _fonts := {}

static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var system := SystemFont.new()
	match kind:
		"title":
			system.font_names = PackedStringArray(["Constantia", "Georgia", "Palatino Linotype", "Book Antiqua", "serif"])
			system.font_weight = 700
		"number":
			system.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial", "sans-serif"])
			system.font_weight = 700
		_:
			system.font_names = PackedStringArray(["Segoe UI", "Calibri", "Arial", "sans-serif"])
			system.font_weight = 600
	system.multichannel_signed_distance_field = true
	system.msdf_pixel_range = 14
	system.msdf_size = 56
	system.allow_system_fallback = true
	_fonts[kind] = system
	return system

static func settings(kind: String, size: int, color := INK, outline := 6) -> LabelSettings:
	var label_settings := LabelSettings.new()
	label_settings.font = font(kind)
	label_settings.font_size = size
	label_settings.font_color = color
	label_settings.outline_size = outline
	label_settings.outline_color = OUTLINE
	if outline > 0:
		label_settings.shadow_size = 2
		label_settings.shadow_color = Color(0, 0, 0, 0.45)
		label_settings.shadow_offset = Vector2(0, 2)
	return label_settings

static func label(text: String, kind: String, size: int, color := INK, outline := 6) -> Label:
	var item := Label.new()
	item.text = text
	item.label_settings = settings(kind, size, color, outline)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

static func rich(size: int, color := INK, outline := 5) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.fit_content = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("normal_font", font("body"))
	text.add_theme_font_override("bold_font", font("number"))
	text.add_theme_font_size_override("normal_font_size", size)
	text.add_theme_font_size_override("bold_font_size", size + 1)
	text.add_theme_color_override("default_color", color)
	text.add_theme_constant_override("outline_size", outline)
	text.add_theme_color_override("font_outline_color", OUTLINE)
	text.add_theme_constant_override("line_separation", -2)
	return text

static func panel(background: Color, border: Color, border_width := 2, radius := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 3)
	box.anti_aliasing = true
	return box

static func hex(color: Color) -> String:
	return "#" + color.to_html(false)
