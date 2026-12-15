extends Button
## One room on the act map, drawn as a medallion with a symbol and its name.

const LIT := Color("#ffd98f")

var kind := "fight"
var tint := Color.WHITE
var visited := false
var current := false
var available := false
var reachable := false
var still := false
var choice := 0
var disc := 22.0
var clock := 0.0
var swell := 0.0

func prepare() -> void:
	# The button keeps its words for screen readers; the medallion draws them.
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color",
			"font_hover_pressed_color", "font_outline_color"]:
		add_theme_color_override(state, Color(0, 0, 0, 0))
	autowrap_mode = TextServer.AUTOWRAP_OFF
	clip_text = true
	custom_minimum_size = Vector2.ZERO
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if available else CURSOR_ARROW
	z_index = 1 if available or current else 0
	set_process(not still)

func place(center: Vector2, new_disc: float) -> void:
	disc = new_disc
	var width := _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x
	position = center - Vector2(disc + 6.0, disc + 6.0)
	size = Vector2(disc * (2.3 if kind == "boss" else 2.0) + 18.0 + width, disc * 2.0 + 12.0)
	queue_redraw()

func _font() -> Font:
	return get_theme_default_font()

func _font_size() -> int:
	return 20 if kind == "boss" else (16 if disc > 21.0 else 14)

func _process(delta: float) -> void:
	clock += delta
	var goal := 1.0 if is_hovered() or has_focus() else 0.0
	swell = move_toward(swell, goal, delta * 7.0)
	if available or current or swell > 0.0 or goal > 0.0:
		queue_redraw()

func _draw() -> void:
	if still:
		swell = 1.0 if is_hovered() or has_focus() else 0.0
	var at := Vector2(disc + 6.0, disc + 6.0)
	var pulse := 0.0 if still else 0.5 + 0.5 * sin(clock * 3.2)
	var r := disc * (1.0 + swell * 0.10 + (0.03 * pulse if available else 0.0))
	var strength := 1.0 if available or current or visited else (0.80 if reachable else 0.34)
	var face := tint.darkened(0.42)
	if visited and not current:
		face = Color("#4b4452")
	elif not available and not current:
		face = tint.darkened(0.58).lerp(Color("#2c2a3a"), 0.25)
	var rim := Color("#8d8496")
	if available or current:
		rim = LIT
	elif visited:
		rim = Color("#b89f70")
	elif reachable:
		rim = tint.lightened(0.10)
	if available:
		for ring in range(5):
			draw_circle(at, r + 3.0 + ring * 2.6, Color(LIT, (0.10 + 0.07 * pulse) * (1.0 - ring / 5.0)))
	draw_circle(at + Vector2(0, 3), r + 1.5, Color(0, 0, 0, 0.45 * strength))
	if kind == "boss":
		_spikes(at, r, Color(rim, strength))
	# Solid backing first, so faded rooms still cover the paths behind them.
	draw_circle(at, r, Color("#171724"))
	draw_circle(at, r, Color(face, strength), true, -1.0, true)
	draw_circle(at - Vector2(0, r * 0.16), r * 0.76, Color(face.lightened(0.16), 0.55 * strength), true, -1.0, true)
	draw_arc(at, r, 0, TAU, 48, Color(rim, strength), 3.0 if available or current else 2.0, true)
	draw_arc(at, r - 4.0, 0, TAU, 48, Color(0, 0, 0, 0.28 * strength), 1.5, true)
	_symbol(at, r * 0.58, Color(Color("#fff3da") if not visited or current else Color("#b7abac"), strength))
	if visited and not current:
		_tick(at + Vector2(r * 0.72, r * 0.72), 7.5)
	if current:
		_marker(at - Vector2(0, r + 8.0 + (3.0 * pulse)))
	if available and choice > 0:
		var badge := at + Vector2(-r * 0.78, -r * 0.78)
		draw_circle(badge, 8.5, Color("#171724"), true, -1.0, true)
		draw_arc(badge, 8.5, 0, TAU, 24, LIT, 1.5, true)
		draw_string(_font(), badge + Vector2(-8.5, 4.5), str(choice), HORIZONTAL_ALIGNMENT_CENTER, 17, 12, LIT)
	if has_focus():
		draw_arc(at, r + 6.0, 0, TAU, 48, Color.WHITE, 2.0, true)
	var ink := Color("#fff0cf") if available or current else Color("#e0d8dc")
	var spot := Vector2(at.x + r * (1.28 if kind == "boss" else 1.0) + 9.0, at.y + _font_size() * 0.36)
	var caption := text.trim_suffix("  ✓")
	draw_string_outline(_font(), spot, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), 6, Color(0.05, 0.05, 0.09, 0.85 * strength))
	draw_string(_font(), spot, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(), Color(ink, maxf(strength, 0.45)))

func _spikes(at: Vector2, r: float, color: Color) -> void:
	for index in range(12):
		var angle := TAU * index / 12.0
		var out := Vector2(cos(angle), sin(angle))
		var across := Vector2(-out.y, out.x) * r * 0.13
		var reach := 1.24 if index % 3 == 0 else 1.14
		draw_colored_polygon(PackedVector2Array([at + out * r * 0.94 + across, at + out * r * reach, at + out * r * 0.94 - across]), color)

func _tick(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("#2f5b4c"), true, -1.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(-3.4, 0.2), at + Vector2(-0.8, 3.0), at + Vector2(3.8, -3.0)]), Color("#d9f5df"), 2.0, true)

# A small lantern shows where the player stands.
func _marker(at: Vector2) -> void:
	draw_circle(at - Vector2(0, 6), 11.0, Color(LIT, 0.22), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([at, at + Vector2(-6.5, -8), at + Vector2(0, -15), at + Vector2(6.5, -8)]), LIT)
	draw_circle(at - Vector2(0, 8), 2.6, Color("#7a3d1d"), true, -1.0, true)

func _symbol(at: Vector2, s: float, ink: Color) -> void:
	draw_symbol(self, kind, at, s, ink, tint.darkened(0.6))

## Room symbols are shared with the legend.
static func draw_symbol(canvas: CanvasItem, kind: String, at: Vector2, s: float, ink: Color, shade: Color) -> void:
	var w := maxf(1.6, s * 0.17)
	var shape := func(points: Array, color: Color):
		var placed := PackedVector2Array()
		for point in points:
			placed.append(at + point * s)
		canvas.draw_colored_polygon(placed, color)
		# A fine line over the edge smooths the polygon's steps.
		placed.append(placed[0])
		canvas.draw_polyline(placed, color, 1.0, true)
	match kind:
		"fight":
			for side in [-1.0, 1.0]:
				# Two crossed blades with guards and pommels.
				shape.call([Vector2(side * 0.95, -0.98), Vector2(side * 0.92, -0.66), Vector2(side * -0.36, 0.56), Vector2(side * -0.56, 0.36), Vector2(side * 0.66, -0.92)], ink)
				canvas.draw_line(at + Vector2(side * -0.72, 0.20) * s, at + Vector2(side * -0.20, 0.72) * s, ink, w, true)
				canvas.draw_line(at + Vector2(side * -0.46, 0.46) * s, at + Vector2(side * -0.86, 0.86) * s, ink, w * 1.2, true)
		"elite":
			# A horned helm.
			shape.call([Vector2(-0.58, -0.16), Vector2(-0.36, -0.56), Vector2(0.36, -0.56), Vector2(0.58, -0.16), Vector2(0.54, 0.52), Vector2(0.20, 0.94), Vector2(-0.20, 0.94), Vector2(-0.54, 0.52)], ink)
			for side in [-1.0, 1.0]:
				shape.call([Vector2(side * 0.42, -0.50), Vector2(side * 0.60, -0.12), Vector2(side * 1.02, -0.48), Vector2(side * 0.98, -1.06), Vector2(side * 0.78, -0.62)], ink)
				shape.call([Vector2(side * 0.10, 0.10), Vector2(side * 0.44, -0.06), Vector2(side * 0.40, 0.20), Vector2(side * 0.14, 0.28)], shade)
			canvas.draw_line(at + Vector2(0, 0.40) * s, at + Vector2(0, 0.90) * s, shade, w * 0.8, true)
		"rest":
			# A campfire over crossed logs.
			shape.call([Vector2(0.02, -1.02), Vector2(0.40, -0.42), Vector2(0.56, 0.02), Vector2(0.34, 0.46), Vector2(-0.34, 0.46), Vector2(-0.56, 0.04), Vector2(-0.34, -0.36), Vector2(-0.16, -0.18)], ink)
			shape.call([Vector2(0.02, -0.26), Vector2(0.24, 0.12), Vector2(0.12, 0.42), Vector2(-0.14, 0.42), Vector2(-0.24, 0.14)], shade)
			canvas.draw_line(at + Vector2(-0.78, 0.60) * s, at + Vector2(0.78, 0.92) * s, ink, w * 1.2, true)
			canvas.draw_line(at + Vector2(0.78, 0.60) * s, at + Vector2(-0.78, 0.92) * s, ink, w * 1.2, true)
		"shop":
			# A tied coin purse.
			canvas.draw_circle(at + Vector2(0, 0.30) * s, s * 0.64, ink, true, -1.0, true)
			shape.call([Vector2(-0.30, -0.36), Vector2(0.30, -0.36), Vector2(0.50, 0.04), Vector2(-0.50, 0.04)], ink)
			shape.call([Vector2(-0.22, -0.48), Vector2(-0.46, -0.94), Vector2(0.0, -0.76), Vector2(0.46, -0.94), Vector2(0.22, -0.48)], ink)
			canvas.draw_line(at + Vector2(-0.34, -0.42) * s, at + Vector2(0.34, -0.42) * s, shade, w, true)
			canvas.draw_arc(at + Vector2(0, 0.32) * s, s * 0.30, 0, TAU, 20, shade, w, true)
		"event":
			# A question mark.
			canvas.draw_arc(at + Vector2(0, -0.40) * s, s * 0.44, -PI * 1.02, PI * 0.42, 18, ink, w * 1.7, true)
			canvas.draw_line(at + Vector2(0.13, 0.00) * s, at + Vector2(0.0, 0.36) * s, ink, w * 1.7, true)
			canvas.draw_circle(at + Vector2(0, 0.78) * s, s * 0.17, ink, true, -1.0, true)
		"treasure":
			# A banded chest.
			shape.call([Vector2(-0.86, -0.06), Vector2(-0.80, -0.50), Vector2(-0.50, -0.74), Vector2(0.50, -0.74), Vector2(0.80, -0.50), Vector2(0.86, -0.06)], ink)
			shape.call([Vector2(-0.86, 0.06), Vector2(0.86, 0.06), Vector2(0.80, 0.76), Vector2(-0.80, 0.76)], ink)
			for x in [-0.50, 0.50]:
				canvas.draw_line(at + Vector2(x, -0.70) * s, at + Vector2(x, 0.74) * s, shade, w * 0.8, true)
			shape.call([Vector2(-0.17, -0.16), Vector2(0.17, -0.16), Vector2(0.17, 0.30), Vector2(-0.17, 0.30)], shade)
		"boss":
			# A cracked bell.
			shape.call([Vector2(-0.16, -0.86), Vector2(0.16, -0.86), Vector2(0.44, -0.62), Vector2(0.54, 0.10), Vector2(0.86, 0.56), Vector2(-0.86, 0.56), Vector2(-0.54, 0.10), Vector2(-0.44, -0.62)], ink)
			canvas.draw_circle(at + Vector2(0, 0.72) * s, s * 0.20, ink, true, -1.0, true)
			canvas.draw_arc(at + Vector2(0, -0.92) * s, s * 0.16, 0, TAU, 14, ink, w * 0.8, true)
			canvas.draw_polyline(PackedVector2Array([at + Vector2(0.12, -0.50) * s, at + Vector2(-0.12, -0.18) * s, at + Vector2(0.14, 0.06) * s, at + Vector2(-0.04, 0.50) * s]), shade, w * 0.8, true)
