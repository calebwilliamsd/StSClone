extends RefCounted
## The tooltip shown over a fighter or one of its badges: an optional heading,
## then one row per status or ability with its icon, name and rule. It sits in
## the theme's tooltip frame, so it matches every other tooltip in the game, and
## fades in with them (see ui_feel.gd). Rules are set at the game's body size so
## they read at a glance; numbers in them are lit gold.

const Style = preload("res://scripts/slice/slice_style.gd")
const Badges = preload("res://scripts/ui/status_badges.gd")

const WIDTH := 384.0
const ICON := 40.0
const NAME_TINT := {"buff": Color("#f6cf7a"), "debuff": Color("#ff9d8c"), "trait": Color("#cfe2f2")}

## A thin gold rule with a small diamond in the middle, between rows.
class Divider extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(WIDTH, 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var middle := size * 0.5
		for side in [-1.0, 1.0]:
			var points := PackedVector2Array([middle + Vector2(side * 8, 0), middle + Vector2(side * size.x * 0.48, 0)])
			var colors := PackedColorArray([Color("#d9a85a", 0.85), Color("#d9a85a", 0.0)])
			draw_polyline_colors(points, colors, 1.2, true)
		var diamond := PackedVector2Array([middle + Vector2(0, -3.5), middle + Vector2(3.5, 0), middle + Vector2(0, 3.5), middle + Vector2(-3.5, 0)])
		draw_colored_polygon(diamond, Color("#e9bf70"))

class Icon extends Control:
	var key := ""
	var tone := ""
	func _init(badge_key: String, badge_tone: String) -> void:
		key = badge_key
		tone = badge_tone
		custom_minimum_size = Vector2(ICON + 4, ICON + 4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Badges.badge(self, key, tone, Vector2(size.x * 0.5, ICON * 0.5 + 3), ICON)

## Turns numbers in a rule into gold so the amounts stand out.
static func _highlight(text: String) -> String:
	var pattern := RegEx.create_from_string("(?<![A-Za-z])(\\d+%?)")
	return pattern.sub(text.replace("[", "[lb]"), "[color=#f6cf7a]$1[/color]", true)

static func _label(text: String, kind: String, font_size: int, tint: Color) -> Label:
	var item := Style.label(text, kind, font_size, tint, 4)
	item.label_settings.shadow_size = 0
	return item

static func _rule(text: String, font_size := 16) -> RichTextLabel:
	var body := Style.rich(font_size, Style.INK, 0)
	body.custom_minimum_size.x = WIDTH - ICON - 14
	body.add_theme_constant_override("line_separation", 2)
	body.text = _highlight(text)
	return body

## Builds the tooltip. Each entry is a dictionary with key, tone, name, amount and text.
static func build(entries: Array, heading := "", subheading := "") -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not heading.is_empty():
		column.add_child(_label(heading, "title", 21, Style.GOLD))
	if not subheading.is_empty():
		var under := _rule(subheading, 16)
		under.custom_minimum_size.x = WIDTH
		column.add_child(under)
	for entry in entries:
		if column.get_child_count() > 0:
			column.add_child(Divider.new())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(Icon.new(entry.key, entry.tone))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 1)
		var title: String = entry.name
		if not str(entry.get("amount", "")).is_empty():
			title += "  " + str(entry.amount)
		words.add_child(_label(title, "title", 18, NAME_TINT.get(entry.tone, Style.GOLD)))
		if not str(entry.get("text", "")).is_empty():
			words.add_child(_rule(entry.text))
		row.add_child(words)
		column.add_child(row)
	return column
