extends RefCounted
## Vector icons for the slice HUD, drawn directly on a CanvasItem so they stay
## sharp at any size. Each draw function takes the canvas, a center and a size.

const Style = preload("res://scripts/slice/slice_style.gd")
const STEEL := Color("#d8d8e0")
const STEEL_DARK := Color("#6b6f7c")
const LINE := Color("#140d0a")

static func _poly(canvas: CanvasItem, points: PackedVector2Array, color: Color, outline := true, width := 2.0) -> void:
	canvas.draw_colored_polygon(points, color)
	if outline:
		var closed := points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, LINE, width, true)

static func _blade(canvas: CanvasItem, at: Vector2, length: float, angle: float, width: float, tint: Color) -> void:
	var axis := Vector2.UP.rotated(angle)
	var side := axis.orthogonal()
	var tip := at + axis * length
	var points := PackedVector2Array([at + side * width, tip - axis * width * 1.6 + side * width,
		tip, tip - axis * width * 1.6 - side * width, at - side * width])
	_poly(canvas, points, tint)
	canvas.draw_line(at + axis * 3.0, tip - axis * 4.0, Color(1, 1, 1, 0.55), 1.5, true)
	var guard := PackedVector2Array([at + side * width * 2.6 + axis * 2.0, at + side * width * 2.6 - axis * 3.0,
		at - side * width * 2.6 - axis * 3.0, at - side * width * 2.6 + axis * 2.0])
	_poly(canvas, guard, Color("#c79a52"))
	var grip := PackedVector2Array([at - axis * 3.0 + side * width * 0.55, at - axis * length * 0.32 + side * width * 0.55,
		at - axis * length * 0.32 - side * width * 0.55, at - axis * 3.0 - side * width * 0.55])
	_poly(canvas, grip, Color("#5b3a24"))

static func attack(canvas: CanvasItem, center: Vector2, size: float, heavy := false) -> void:
	var s := size / 64.0
	if heavy:
		_blade(canvas, center + Vector2(-10, 16) * s, 40.0 * s, 0.55, 5.0 * s, STEEL)
		_blade(canvas, center + Vector2(10, 16) * s, 40.0 * s, -0.55, 5.0 * s, STEEL)
	else:
		_blade(canvas, center + Vector2(-6, 18) * s, 44.0 * s, 0.42, 5.5 * s, STEEL)

static func defend(canvas: CanvasItem, center: Vector2, size: float, tint := Color("#6fb6e8")) -> void:
	var s := size / 64.0
	var points := PackedVector2Array()
	for i in range(13):
		var t := float(i) / 12.0
		var x := lerpf(-22.0, 22.0, t)
		points.append(center + Vector2(x, -22.0 + absf(x) * 0.12) * s)
	for i in range(13):
		var t := float(i) / 12.0
		var angle := lerpf(0.0, PI, t)
		points.append(center + Vector2(cos(angle) * 22.0, 2.0 + sin(angle) * 24.0) * s)
	_poly(canvas, points, tint)
	var inner := PackedVector2Array()
	for point in points:
		inner.append(center + (point - center) * 0.62 + Vector2(0, -2) * s)
	canvas.draw_colored_polygon(inner, tint.lightened(0.25))

static func buff(canvas: CanvasItem, center: Vector2, size: float, tint := Style.BUFF) -> void:
	var s := size / 64.0
	var points := PackedVector2Array([Vector2(0, -26), Vector2(20, -2), Vector2(8, -2), Vector2(8, 24),
		Vector2(-8, 24), Vector2(-8, -2), Vector2(-20, -2)])
	for i in range(points.size()):
		points[i] = center + points[i] * s
	_poly(canvas, points, tint)

static func unknown(canvas: CanvasItem, center: Vector2, size: float) -> void:
	canvas.draw_circle(center, size * 0.36, Color("#7d6aa8"))
	canvas.draw_arc(center, size * 0.36, 0, TAU, 32, LINE, 2.0, true)
	canvas.draw_string(Style.font("number"), center + Vector2(-size * 0.13, size * 0.16), "?",
		HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.5), Style.INK)

static func intent(canvas: CanvasItem, kind: String, center: Vector2, size: float) -> void:
	match kind:
		"attack":
			attack(canvas, center, size)
		"heavy":
			attack(canvas, center, size, true)
		"defend":
			defend(canvas, center, size)
		"buff":
			buff(canvas, center, size)
		"stunned":
			stunned(canvas, center, size)
		"debuff":
			debuff(canvas, center, size)
		"bomb":
			bomb(canvas, center, size)
		"asleep":
			asleep(canvas, center, size)
		_:
			unknown(canvas, center, size)

static func debuff(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var s := size / 64.0
	canvas.draw_circle(center, 24.0 * s, LINE)
	canvas.draw_circle(center, 22.0 * s, Color("#4a2a66"))
	canvas.draw_arc(center, 19.0 * s, 0, TAU, 40, Color("#8e5cc0"), 2.0 * s, true)
	var points := PackedVector2Array([Vector2(0, 17), Vector2(14, 0), Vector2(5, 0), Vector2(5, -15),
		Vector2(-5, -15), Vector2(-5, 0), Vector2(-14, 0)])
	for i in range(points.size()):
		points[i] = center + points[i] * s
	_poly(canvas, points, Style.DEBUFF)

static func bomb(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var s := size / 64.0
	canvas.draw_circle(center + Vector2(0, 5) * s, 20.0 * s, LINE)
	canvas.draw_circle(center + Vector2(0, 5) * s, 18.0 * s, Color("#454a5c"))
	canvas.draw_circle(center + Vector2(-6, -1) * s, 5.0 * s, Color(1, 1, 1, 0.35))
	canvas.draw_rect(Rect2(center + Vector2(-5, -19) * s, Vector2(10, 7) * s), Color("#c79a52"))
	canvas.draw_arc(center + Vector2(9, -19) * s, 9.0 * s, PI, TAU * 0.92, 12, Color("#d8c49a"), 2.5 * s, true)
	canvas.draw_circle(center + Vector2(18, -22) * s, 6.0 * s, Color("#ff8a3d"))
	canvas.draw_circle(center + Vector2(18, -22) * s, 3.0 * s, Color("#fff0b0"))

static func asleep(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var font := Style.font("title")
	for mark in [[-0.30, 0.30, 0.36], [0.0, 0.08, 0.46], [0.30, -0.18, 0.58]]:
		var point := center + Vector2(mark[0] - 0.14, mark[1] + 0.10) * size
		canvas.draw_string_outline(font, point, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * mark[2]), 6, LINE)
		canvas.draw_string(font, point, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * mark[2]), Color("#b9c8ff"))

static func flame(canvas: CanvasItem, center: Vector2, size: float, tint := Color("#ff8a3d")) -> void:
	var s := size / 64.0
	for layer in [[1.0, tint], [0.56, Color("#ffd98a")]]:
		var points := PackedVector2Array()
		for spot in [Vector2(0, -26), Vector2(9, -12), Vector2(17, 2), Vector2(16, 14), Vector2(8, 23), Vector2(0, 25),
				Vector2(-8, 23), Vector2(-16, 14), Vector2(-15, 1), Vector2(-8, -5), Vector2(-5, -14)]:
			points.append(center + (spot * layer[0] + Vector2(0, (1.0 - layer[0]) * 20.0)) * s)
		_poly(canvas, points, layer[1], layer[0] == 1.0, 2.0 * s)

static func heart(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var points := PackedVector2Array()
	for i in range(40):
		var t := float(i) / 40.0 * TAU
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		points.append(center + Vector2(x, y) * size / 36.0)
	_poly(canvas, points, Style.HP_RED)
	canvas.draw_circle(center + Vector2(-0.18, -0.18) * size, size * 0.08, Color(1, 1, 1, 0.5))

static func coin(canvas: CanvasItem, center: Vector2, size: float) -> void:
	canvas.draw_circle(center, size * 0.45, LINE)
	canvas.draw_circle(center, size * 0.40, Color("#e4b04a"))
	canvas.draw_circle(center, size * 0.28, Color("#c48a2c"))
	canvas.draw_arc(center, size * 0.28, -2.4, -0.8, 12, Color("#ffe39a"), 2.0, true)

static func shield_badge(canvas: CanvasItem, center: Vector2, size: float) -> void:
	defend(canvas, center, size, Color("#5f9fd0"))

static func status(canvas: CanvasItem, key: String, center: Vector2, size: float) -> void:
	var s := size / 32.0
	match key:
		"strength":
			canvas.draw_circle(center, 13.0 * s, Color("#8a2b20"))
			buff(canvas, center, size * 0.85, Color("#ff9a6a"))
		"dexterity":
			canvas.draw_circle(center, 13.0 * s, Color("#1d5a46"))
			buff(canvas, center, size * 0.85, Color("#8fe0b0"))
		"vulnerable":
			canvas.draw_circle(center, 13.0 * s, Color("#5a2a6a"))
			defend(canvas, center, size * 0.8, Color("#c58cff"))
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-2, -10) * s, center + Vector2(3, -2) * s,
				center + Vector2(-3, 3) * s, center + Vector2(2, 11) * s]), LINE, 2.0 * s, true)
		"weak":
			canvas.draw_circle(center, 13.0 * s, Color("#3c3f5c"))
			_blade(canvas, center + Vector2(-4, 10) * s, 18.0 * s, 0.6, 3.0 * s, Color("#9aa0b8"))
		"poison":
			canvas.draw_circle(center, 13.0 * s, Color("#245a2a"))
			canvas.draw_circle(center + Vector2(0, 2) * s, 7.0 * s, Style.POISON)
		"scorch":
			canvas.draw_circle(center, 13.0 * s, Color("#5c2412"))
			flame(canvas, center, size * 0.8)
		_:
			canvas.draw_circle(center, 13.0 * s, Color("#4a4a4a"))

static func latch(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var s := size / 64.0
	canvas.draw_circle(center, 28.0 * s, Color("#2b1d14"))
	canvas.draw_arc(center, 28.0 * s, 0, TAU, 40, Color("#c98a4b"), 3.0 * s, true)
	var body := PackedVector2Array([Vector2(-14, -4), Vector2(14, -4), Vector2(14, 18), Vector2(-14, 18)])
	for i in range(body.size()):
		body[i] = center + body[i] * s
	_poly(canvas, body, Color("#c47a3c"))
	canvas.draw_arc(center + Vector2(0, -6) * s, 10.0 * s, PI, TAU, 16, Color("#e0a76a"), 5.0 * s, true)
	canvas.draw_circle(center + Vector2(0, 6) * s, 3.5 * s, LINE)

static func flask(canvas: CanvasItem, center: Vector2, size: float, tint := Color("#ffb347")) -> void:
	var s := size / 64.0
	var glass := PackedVector2Array()
	for i in range(21):
		var angle := lerpf(-PI * 0.18, PI * 1.18, float(i) / 20.0)
		glass.append(center + Vector2(cos(angle) * 18.0, 8.0 + sin(angle) * 18.0) * s)
	glass.append(center + Vector2(-6, -14) * s)
	glass.append(center + Vector2(-6, -22) * s)
	glass.append(center + Vector2(6, -22) * s)
	glass.append(center + Vector2(6, -14) * s)
	_poly(canvas, glass, Color(0.75, 0.85, 0.95, 0.35))
	var liquid := PackedVector2Array()
	for i in range(17):
		var angle := lerpf(0.05, PI - 0.05, float(i) / 16.0)
		liquid.append(center + Vector2(cos(angle) * 16.0, 8.0 + sin(angle) * 16.0) * s)
	canvas.draw_colored_polygon(liquid, tint)
	canvas.draw_rect(Rect2(center + Vector2(-7, -27) * s, Vector2(14, 6) * s), Color("#8a5a32"))
	canvas.draw_circle(center + Vector2(-6, 6) * s, 3.0 * s, Color(1, 1, 1, 0.6))

static func empty_slot(canvas: CanvasItem, center: Vector2, size: float) -> void:
	canvas.draw_arc(center, size * 0.3, 0, TAU, 24, Color(1, 1, 1, 0.18), 2.0, true)

static func deck(canvas: CanvasItem, center: Vector2, size: float, back_tint := Color("#2d4a55")) -> void:
	var s := size / 64.0
	for i in range(3):
		var offset := Vector2(-6 + i * 4, -4 + i * 3) * s
		var rect := Rect2(center + offset - Vector2(16, 22) * s, Vector2(32, 44) * s)
		canvas.draw_rect(rect, back_tint.darkened(0.2 - i * 0.1))
		canvas.draw_rect(rect, Color("#c79a52"), false, 2.0 * s)

static func stunned(canvas: CanvasItem, center: Vector2, size: float) -> void:
	var s := size / 64.0
	canvas.draw_arc(center, 20.0 * s, 0.0, TAU, 40, Color(1.0, 0.85, 0.45, 0.6), 3.0 * s, true)
	var time := Time.get_ticks_msec() * 0.002
	for i in range(3):
		var angle := time + i * TAU / 3.0
		var point := center + Vector2(cos(angle) * 22.0, sin(angle) * 9.0) * s
		var star := PackedVector2Array()
		for k in range(10):
			var radius := (9.0 if k % 2 == 0 else 4.0) * s
			var a := k * PI / 5.0 - PI / 2.0
			star.append(point + Vector2(cos(a), sin(a)) * radius)
		_poly(canvas, star, Style.BUFF, true, 1.5)
