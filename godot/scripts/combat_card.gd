extends Button

const Characters = preload("res://scripts/characters.gd")
const CARD_WIDTH := 148
const CARD_HEIGHT := 174
# Keeps the last line of text above the trim at the bottom of the frame.
const BOTTOM_MARGIN := 9
const PALETTE := {
	"attack": Color("#e69d7c"),
	"skill": Color("#88cebd"),
	"power": Color("#e4bc77"),
	"status": Color("#c0aecb"),
	"curse": Color("#c0aecb")
}

var card: Dictionary
var effect_lines: String
var highlighted := false
var ready_keyword := ""
var reduce_motion := false
var ink: Color
var face: Control
var glide: Tween

func configure(definition: Dictionary, effect_text: String, available: bool, selected: bool, still: bool,
		ready := "") -> void:
	card = definition
	effect_lines = effect_text
	disabled = not available
	highlighted = selected
	ready_keyword = ready if available else ""
	reduce_motion = still

func _ready() -> void:
	custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not disabled else Control.CURSOR_ARROW
	accessibility_name = "%s. %d energy. %s" % [card.name, card.cost, effect_lines.replace("\n", ". ")]
	if not ready_keyword.is_empty():
		accessibility_name += ". %s ready" % ready_keyword
	for keyword in ["exhaust", "retain", "ethereal"]:
		if card.get(keyword, false):
			accessibility_name += ". " + keyword.capitalize()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ink = PALETTE[card.type]
	face = Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.draw.connect(_draw_face)
	add_child(face)
	_build_labels()
	mouse_entered.connect(_sync_face)
	mouse_exited.connect(_sync_face)
	focus_entered.connect(_sync_face)
	focus_exited.connect(_sync_face)

func _build_labels() -> void:
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 9
	layout.offset_right = -9
	layout.offset_top = 4
	layout.offset_bottom = -BOTTOM_MARGIN
	layout.add_theme_constant_override("separation", 2)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(layout)
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(title_row)
	var energy := _line(str(card.cost), 19, Color("#fff0cc") if not disabled else Color("#b4ac9d"))
	energy.custom_minimum_size.x = 28
	title_row.add_child(energy)
	var retain_in_header: bool = card.get("character") == Characters.MOTHBINDER and card.get("retain", false)
	var category_text := str(card.type).to_upper() + (" · RETAIN" if retain_in_header else "")
	var category := _line(category_text, 14, ink if not disabled else Color("#beaeb3"))
	category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(category)
	var heading := _line(card.name, 18, Color("#fff0d6") if not disabled else Color("#c8c0ba"))
	heading.custom_minimum_size.y = 30 if card.get("character", Characters.BELLKEEPER) != Characters.BELLKEEPER else 36
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.max_lines_visible = 2
	layout.add_child(heading)
	var body_font := 15 if effect_lines.count("\n") >= 3 else 16
	var body := _line(effect_lines, body_font, Color("#f6e9d9") if not disabled else Color("#c5c1c6"))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(body)
	var tags: Array[String] = []
	for keyword in ["exhaust", "retain", "ethereal"]:
		if card.get(keyword, false) and not (keyword == "retain" and retain_in_header):
			tags.append(keyword.capitalize())
	# The row has no width yet, so its own minimum size would count wrapped lines that never appear.
	var room_for_text := CARD_HEIGHT - 4 - BOTTOM_MARGIN - maxf(_wrapped_height(energy), _wrapped_height(category)) - 4
	if not tags.is_empty():
		var footer := _line("  ·  ".join(tags), 14, ink.lightened(0.14))
		layout.add_child(footer)
		room_for_text -= _wrapped_height(footer) + 2
	var heading_height := _wrapped_height(heading)
	if _wrapped_height(body) + maxf(heading.custom_minimum_size.y, heading_height) > room_for_text:
		heading.custom_minimum_size.y = 0
		body.add_theme_constant_override("line_spacing", 0)
		if _wrapped_height(body) + heading_height > room_for_text:
			heading.add_theme_font_size_override("font_size", 16)
			heading_height = _wrapped_height(heading)
		while body_font > 14 and _wrapped_height(body) + heading_height > room_for_text:
			body_font -= 1
			body.add_theme_font_size_override("font_size", body_font)

func _wrapped_height(label: Label) -> float:
	var paragraph := TextParagraph.new()
	paragraph.width = CARD_WIDTH - 18
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(label.text, label.get_theme_font("font"), label.get_theme_font_size("font_size"))
	return paragraph.get_size().y + maxi(0, paragraph.get_line_count() - 1) * label.get_theme_constant("line_spacing")

func _line(value: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _sync_face() -> void:
	face.queue_redraw()
	if glide != null and glide.is_valid():
		glide.kill()
	var lift := -4.0 if not disabled and (is_hovered() or has_focus()) else 0.0
	if reduce_motion:
		face.position.y = 0.0
	else:
		glide = create_tween()
		glide.tween_property(face, "position:y", lift, 0.10).set_trans(Tween.TRANS_QUAD)

func _draw_face() -> void:
	var w := face.size.x
	var h := face.size.y
	var over := not disabled and (is_hovered() or has_focus())
	var accent := ink if not disabled else ink.lerp(Color("#706a77"), 0.57)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#20242f").lerp(accent, 0.14 if over else 0.055)
	frame.border_color = Color("#fff0bc") if highlighted else accent.darkened(0.27)
	if not ready_keyword.is_empty() and not highlighted:
		frame.border_color = {"Follow": Color("#eec180"), "Temper": Color("#7de5d8"), "Cold": Color("#a9d4ff"), "Alight": Color("#ff9d66"), "Dimmed": Color("#b79be0"), "Fulfilled": Color("#f4e08a"), "Held": Color("#e8a86f"), "Kept": Color("#9fc6d8"), "Cracked": Color("#e7b7a0"), "Brimming": Color("#ffc46b"), "Festering": Color("#a8d47a"), "Pealing": Color("#e8d9a0"), "Aligned": Color("#9fb8f0"), "Annealed": Color("#d9c7b0"),
			"Unseal": Color("#c5b8ff")}.get(ready_keyword, accent)
	frame.set_border_width_all(2 if highlighted or over else 1)
	frame.set_corner_radius_all(8)
	face.draw_style_box(frame, Rect2(Vector2.ZERO, face.size))
	var edge := Color(accent, 0.65)
	var strength := 0.55 if disabled else 1.0
	# Colour pools under the header and fades down the card, with a faint emblem for the card type.
	var band := StyleBoxFlat.new()
	band.bg_color = Color(accent.darkened(0.45), 0.55 * strength)
	band.corner_radius_top_left = 7
	band.corner_radius_top_right = 7
	face.draw_style_box(band, Rect2(2, 2, w - 4, 29))
	var glow := Color(accent, (0.24 if over else 0.17) * strength)
	var clear := Color(accent, 0.0)
	face.draw_polygon(PackedVector2Array([Vector2(2, 31), Vector2(w - 2, 31), Vector2(w - 2, h * 0.78), Vector2(2, h * 0.78)]),
		PackedColorArray([glow, glow, clear, clear]))
	_draw_emblem(Vector2(w * 0.5, h * 0.60), 46.0, Color(accent, (0.13 if over else 0.085) * strength))
	face.draw_line(Vector2(3, 31), Vector2(w - 3, 31), edge, 1.0, true)
	face.draw_line(Vector2(14, h - 7), Vector2(w * 0.5 - 8, h - 7), Color(accent, 0.34), 1.0, true)
	face.draw_line(Vector2(w * 0.5 + 8, h - 7), Vector2(w - 14, h - 7), Color(accent, 0.34), 1.0, true)
	_draw_gem(Vector2(w * 0.5, h - 7), 3.5, edge)
	# The energy cost sits in a cut stone.
	_draw_gem(Vector2(23, 17), 18.0, Color(accent.darkened(0.15), 0.95))
	_draw_gem(Vector2(23, 17), 15.5, Color("#1d202b").lerp(accent, 0.20))
	face.draw_colored_polygon(PackedVector2Array([Vector2(23, 2.5), Vector2(36.5, 16), Vector2(9.5, 16)]), Color(1, 1, 1, 0.07 * strength))
	for corner in [Vector2(8, h - 8), Vector2(w - 8, h - 8)]:
		face.draw_rect(Rect2(corner - Vector2.ONE, Vector2(2, 2)), edge)

func _draw_gem(at: Vector2, radius: float, tint: Color) -> void:
	face.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0)]), tint)

## A large, quiet symbol behind the text: blades, a shield, a star or a split drop.
func _draw_emblem(at: Vector2, radius: float, tint: Color) -> void:
	match card.type:
		"attack":
			for side in [-1.0, 1.0]:
				var along := Vector2(side * 0.66, -0.75)
				var across := along.orthogonal()
				face.draw_colored_polygon(PackedVector2Array([
					at + along * radius, at + along * radius * 0.78 + across * radius * 0.13,
					at - along * radius * 0.42 + across * radius * 0.13, at - along * radius * 0.42 - across * radius * 0.13,
					at + along * radius * 0.78 - across * radius * 0.13]), tint)
				face.draw_line(at - along * radius * 0.48 - across * radius * 0.36,
					at - along * radius * 0.48 + across * radius * 0.36, tint, radius * 0.11, true)
				face.draw_line(at - along * radius * 0.54, at - along * radius * 0.88, tint, radius * 0.11, true)
		"skill":
			var outline := PackedVector2Array()
			for step in range(13):
				var t := step / 12.0
				outline.append(at + Vector2(lerpf(-0.74, 0.74, t), -0.78 + 0.16 * absf(sin(t * TAU))) * radius)
			for step in range(1, 16):
				var t := step / 16.0
				outline.append(at + Vector2(0.74 * cos(t * PI), -0.62 + 1.55 * sin(t * PI)) * radius)
			face.draw_colored_polygon(outline, tint)
			face.draw_line(at + Vector2(0, -0.62) * radius, at + Vector2(0, 0.80) * radius, tint, radius * 0.07, true)
		"power":
			var star := PackedVector2Array()
			for step in range(16):
				var reach := radius * (0.36 if step % 2 == 1 else (1.0 if step % 4 == 0 else 0.68))
				star.append(at + Vector2.from_angle(step * TAU / 16.0 - PI * 0.5) * reach)
			face.draw_colored_polygon(star, tint)
			face.draw_arc(at, radius * 0.86, 0, TAU, 48, tint, radius * 0.05, true)
		_:
			for side in [-1.0, 1.0]:
				face.draw_colored_polygon(PackedVector2Array([
					at + Vector2(side * 0.05, -0.92) * radius, at + Vector2(side * 0.52, -0.05) * radius,
					at + Vector2(side * 0.56, 0.42) * radius, at + Vector2(side * 0.30, 0.78) * radius,
					at + Vector2(side * 0.05, 0.84) * radius, at + Vector2(side * 0.05 + 0.10, 0.36) * radius,
					at + Vector2(side * 0.05 - 0.08, -0.12) * radius]), tint)
