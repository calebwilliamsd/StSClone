extends RefCounted
## Glyphs drawn inside status badges. draw() returns false for keys it does not know.
## Every glyph is designed on a 32-unit grid centred on the origin, then scaled
## so it fills most of a size x size box. Shapes get a dark ink outline so they
## read on the dark coin at row size and still look finished in tooltips.

const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")

const INK := Color("#140d0a")
const SHINE := Color(1, 1, 1, 0.6)

static func draw(canvas: CanvasItem, key: String, center: Vector2, size: float) -> bool:
	var s := size / 32.0
	match key:
		"strength":
			_strength(canvas, center, s)
		"dexterity":
			_dexterity(canvas, center, s)
		"vulnerable":
			_vulnerable(canvas, center, s)
		"weak":
			_weak(canvas, center, s)
		"poison":
			_poison(canvas, center, s)
		"scorch":
			_scorch(canvas, center, s)
		"barbs":
			_barbs(canvas, center, s)
		"undertide":
			_undertide(canvas, center, s)
		"tithe":
			_tithe(canvas, center, s)
		"hush":
			_hush(canvas, center, s)
		"covet":
			_covet(canvas, center, s)
		"pecking":
			_pecking(canvas, center, s)
		"spite":
			_spite(canvas, center, s)
		"muffle":
			_muffle(canvas, center, s)
		_:
			return false
	return true

# --- helpers -----------------------------------------------------------------

## Outline width for a glyph at scale s.
static func _ow(s: float) -> float:
	return maxf(1.0, 1.5 * s)

## Grid points (flat x, y list) to canvas points, optionally rotated about the
## grid origin and then offset in grid units.
static func _xf(c: Vector2, s: float, flat: Array, rot := 0.0, off := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(c + (Vector2(flat[i], flat[i + 1]).rotated(rot) + off) * s)
	return out

static func _g(c: Vector2, s: float, p: Vector2, rot := 0.0, off := Vector2.ZERO) -> Vector2:
	return c + (p.rotated(rot) + off) * s

## Points along an ellipse (grid units) from angle a0 to a1.
static func _arc(c: Vector2, s: float, centre: Vector2, rx: float, ry: float, a0: float, a1: float, steps := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / steps)
		out.append(c + (centre + Vector2(cos(a) * rx, sin(a) * ry)) * s)
	return out

## Closed ellipse (no repeated end point).
static func _oval(c: Vector2, s: float, centre: Vector2, rx: float, ry: float, steps := 24) -> PackedVector2Array:
	var out := _arc(c, s, centre, rx, ry, 0.0, TAU, steps)
	out.remove_at(out.size() - 1)
	return out

## Tapered stroke along a quadratic curve, as a polygon in canvas space.
static func _taper(c: Vector2, s: float, p0: Vector2, p1: Vector2, p2: Vector2, w0: float, w1: float, steps := 10) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		var d := (p1 - p0).lerp(p2 - p1, t).normalized()
		var n := d.orthogonal()
		var w := lerpf(w0, w1, t)
		left.append(c + (p + n * w) * s)
		if i < steps or w1 > 0.01:
			right.append(c + (p - n * w) * s)
	right.reverse()
	left.append_array(right)
	return left

static func _fill(canvas: CanvasItem, pts: PackedVector2Array, color: Color, s: float) -> void:
	canvas.draw_colored_polygon(pts, color)
	_outline(canvas, pts, s)

static func _flat(canvas: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(pts, color)

## Ink outline with round joins. A plain thick polyline spikes and floods
## sharp corners (thorn tips, beaks), so each edge is drawn on its own.
static func _outline(canvas: CanvasItem, pts: PackedVector2Array, s: float) -> void:
	var w := _ow(s)
	var count := pts.size()
	for i in count:
		canvas.draw_line(pts[i], pts[(i + 1) % count], INK, w, true)
	if w > 1.6:
		for p in pts:
			canvas.draw_circle(p, w * 0.5, INK, true, -1.0, true)

## Colored line with an ink casing and round caps. Width in grid units.
static func _stroke(canvas: CanvasItem, pts: PackedVector2Array, color: Color, s: float, w: float) -> void:
	var inner := w * s
	var outer := inner + _ow(s) * 2.0
	canvas.draw_polyline(pts, INK, outer, true)
	canvas.draw_circle(pts[0], outer * 0.5, INK, true, -1.0, true)
	canvas.draw_circle(pts[pts.size() - 1], outer * 0.5, INK, true, -1.0, true)
	canvas.draw_polyline(pts, color, inner, true)
	canvas.draw_circle(pts[0], inner * 0.5, color, true, -1.0, true)
	canvas.draw_circle(pts[pts.size() - 1], inner * 0.5, color, true, -1.0, true)

## Filled circle with an ink rim; radius in grid units, p in canvas space.
static func _disc(canvas: CanvasItem, p: Vector2, r: float, color: Color, s: float) -> void:
	var o := _ow(s)
	canvas.draw_circle(p, r * s + o * 0.5, INK, true, -1.0, true)
	canvas.draw_circle(p, maxf(0.5, r * s - o * 0.5), color, true, -1.0, true)

static func _dot(canvas: CanvasItem, p: Vector2, r: float, color: Color, s: float) -> void:
	canvas.draw_circle(p, maxf(0.5, r * s), color, true, -1.0, true)

static func _line(canvas: CanvasItem, pts: PackedVector2Array, color: Color, s: float, w: float) -> void:
	canvas.draw_polyline(pts, color, maxf(1.0, w * s), true)

## Fills the parts of base outside mask, unoutlined (used for shading).
static func _shade_out(canvas: CanvasItem, base: PackedVector2Array, mask: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.clip_polygons(base, mask):
		if not Geometry2D.is_polygon_clockwise(piece):
			canvas.draw_colored_polygon(piece, color)

## Fills the parts of base inside mask, unoutlined.
static func _shade_in(canvas: CanvasItem, base: PackedVector2Array, mask: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(base, mask):
		canvas.draw_colored_polygon(piece, color)

# --- statuses ----------------------------------------------------------------

## Strength: a raised bronze bell hammer.
static func _strength(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var rot := 0.72
	var off := Vector2(-0.6, 0.8)
	var handle := _xf(c, s, [-2.0, -4.0, 2.0, -4.0, 2.0, 12.0, -2.0, 12.0], rot, off)
	_fill(canvas, handle, Color("#8a5530"), s)
	_line(canvas, _xf(c, s, [-0.7, -3.0, -0.7, 11.0], rot, off), Color("#c98a55"), s, 1.0)
	_disc(canvas, _g(c, s, Vector2(0, 13.2), rot, off), 2.6, Color("#e2b454"), s)
	var head := _xf(c, s, [-13.0, -15.5, -9.5, -13.5, 9.5, -13.5, 13.0, -15.5, 13.0, -2.5, 9.5, -4.5, -9.5, -4.5, -13.0, -2.5], rot, off)
	_flat(canvas, head, Color("#e0532c"))
	_flat(canvas, _xf(c, s, [-9.5, -13.5, 9.5, -13.5, 9.5, -10.6, -9.5, -10.6], rot, off), Color("#ff8c5a"))
	_flat(canvas, _xf(c, s, [-9.5, -6.8, 9.5, -6.8, 9.5, -4.5, -9.5, -4.5], rot, off), Color("#a8361c"))
	_flat(canvas, _xf(c, s, [-13.0, -15.5, -10.3, -14.0, -10.3, -4.0, -13.0, -2.5], rot, off), Color("#ffc08a"))
	_flat(canvas, _xf(c, s, [13.0, -15.5, 10.3, -14.0, 10.3, -4.0, 13.0, -2.5], rot, off), Color("#ffb070"))
	_outline(canvas, head, s)
	_line(canvas, _xf(c, s, [-8.0, -12.4, 6.0, -12.4], rot, off), SHINE, s, 1.1)
	var collar := _xf(c, s, [-3.4, -5.0, 3.4, -5.0, 3.4, -1.6, -3.4, -1.6], rot, off)
	_fill(canvas, collar, Color("#f2c46b"), s)

## Dexterity: a light feather beside a small buckler.
static func _dexterity(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var p0 := Vector2(-12.0, 13.0)
	var p1 := Vector2(-9.0, -5.0)
	var p2 := Vector2(10.0, -14.0)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var spine := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		var t := lerpf(0.16, 1.0, float(i) / steps)
		var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		var d := (p1 - p0).lerp(p2 - p1, t).normalized()
		var n := d.orthogonal()
		var u := (t - 0.16) / 0.84
		var w := pow(sin(PI * clampf(u * 0.92 + 0.04, 0.0, 1.0)), 0.75)
		left.append(c + (p - n * w * 6.4) * s)
		if i < steps:
			right.append(c + (p + n * w * 4.6) * s)
		spine.append(c + p * s)
	right.reverse()
	var vane := left.duplicate()
	vane.append_array(right)
	_flat(canvas, vane, Color("#3fbf98"))
	var upper := left.duplicate()
	var back := spine.duplicate()
	back.reverse()
	back.remove_at(0)
	upper.append_array(back)
	_flat(canvas, upper, Color("#8ff0c8"))
	_outline(canvas, vane, s)
	# Notches cut into the vane.
	for t in [0.48, 0.7]:
		var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		var n := (p1 - p0).lerp(p2 - p1, t).normalized().orthogonal()
		canvas.draw_line(c + (p - n * 6.5) * s, c + (p - n * 2.6 + Vector2(1.2, 1.2)) * s, INK, _ow(s), true)
	var t2 := 0.58
	var q := p0.lerp(p1, t2).lerp(p1.lerp(p2, t2), t2)
	var m := (p1 - p0).lerp(p2 - p1, t2).normalized().orthogonal()
	canvas.draw_line(c + (q + m * 4.8) * s, c + (q + m * 1.8 + Vector2(1.0, 1.0)) * s, INK, _ow(s), true)
	# Quill and spine.
	_stroke(canvas, PackedVector2Array([c + p0 * s, spine[0]]), Color("#e8fff4"), s, 1.4)
	_line(canvas, spine, Color("#e8fff4"), s, 1.1)
	# Buckler.
	var shield := _xf(c, s, [2.0, 1.0, 8.0, -0.5, 14.0, 1.0, 14.0, 6.5, 12.6, 10.6, 8.0, 14.0, 3.4, 10.6, 2.0, 6.5])
	_fill(canvas, shield, Color("#38b898"), s)
	_flat(canvas, _xf(c, s, [4.4, 2.9, 8.0, 2.0, 11.6, 2.9, 11.6, 6.4, 10.6, 9.0, 8.0, 11.0, 5.4, 9.0, 4.4, 6.4]), Color("#b9f5e0"))
	_dot(canvas, c + Vector2(8.0, 6.0) * s, 1.4, Color("#38b898"), s)

## Vulnerable: a violet shield split by a crack.
static func _vulnerable(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var shape := [-11.5, -11.5, -5.0, -13.0, 0.0, -14.5, 5.0, -13.0, 11.5, -11.5, 11.5, -1.0, 10.5, 4.0, 8.0, 8.5, 4.0, 12.0, 0.0, 14.5, -4.0, 12.0, -8.0, 8.5, -10.5, 4.0, -11.5, -1.0]
	var crack := [1.5, -17.0, -1.8, -7.5, 2.6, -2.5, -1.6, 4.0, 1.4, 17.0]
	var lmask := crack.duplicate()
	lmask.append_array([-20.0, 17.0, -20.0, -17.0])
	var rmask := crack.duplicate()
	rmask.append_array([20.0, 17.0, 20.0, -17.0])
	var halves := [[lmask, Vector2(-1.8, 0.7), -0.06], [rmask, Vector2(1.8, -0.5), 0.07]]
	for half in halves:
		var off: Vector2 = half[1]
		var rot: float = half[2]
		var body := _xf(c, s, shape, rot, off)
		var inner_flat: Array = []
		for i in range(0, shape.size(), 2):
			inner_flat.append_array([shape[i] * 0.62, shape[i + 1] * 0.62 - 1.0])
		var inner := _xf(c, s, inner_flat, rot, off)
		var mask := _xf(c, s, half[0], rot, off)
		for piece in Geometry2D.intersect_polygons(body, mask):
			_flat(canvas, piece, Color("#9a5fd6"))
			_shade_in(canvas, inner, piece, Color("#c99cff"))
			_outline(canvas, piece, s)
	_line(canvas, _xf(c, s, [-9.5, -9.8, -5.0, -11.2, -2.8, -11.8], -0.06, Vector2(-1.8, 0.7)), SHINE, s, 1.3)
	_dot(canvas, c + Vector2(-5.5, -4.5) * s, 1.3, Color(1, 1, 1, 0.5), s)

## Weak: a sword snapped partway, its tip tumbling away.
static func _weak(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var rot := 0.785
	var off := Vector2(0, 2.6).rotated(rot) + Vector2(-0.6, 0.6)
	var steel := Color("#b8c6de")
	var shadow := Color("#7a88a6")
	_fill(canvas, _xf(c, s, [-1.9, 7.0, 1.9, 7.0, 1.9, 10.2, -1.9, 10.2], rot, off), Color("#46506a"), s)
	_disc(canvas, _g(c, s, Vector2(0, 11.4), rot, off), 2.4, Color("#8e9ab4"), s)
	var blade := _xf(c, s, [-4.0, 6.0, -4.0, -5.0, -1.6, -7.8, 0.4, -5.0, 1.8, -8.6, 4.0, -6.0, 4.0, 6.0], rot, off)
	_flat(canvas, blade, steel)
	_flat(canvas, _xf(c, s, [0.4, 6.0, 0.4, -5.0, 1.8, -8.6, 4.0, -6.0, 4.0, 6.0], rot, off), shadow)
	_outline(canvas, blade, s)
	_line(canvas, _xf(c, s, [-1.9, 4.6, -1.9, -4.4], rot, off), SHINE, s, 1.1)
	_fill(canvas, _xf(c, s, [-8.4, 4.6, 8.4, 4.6, 7.2, 8.0, -7.2, 8.0], rot, off), Color("#6d7a98"), s)
	_line(canvas, _xf(c, s, [-6.6, 5.9, 6.6, 5.9], rot, off), Color("#aab6cc"), s, 1.0)
	# The snapped-off tip, turned askew and drifting from the break.
	var trot := rot + 0.55
	var toff := Vector2(1.2, -13.6).rotated(rot) + off
	var tip_flat := [-4.0, 3.0, -1.6, 4.8, 0.2, 2.6, 1.8, 4.6, 4.0, 2.8, 4.0, -1.0, 0.0, -6.2, -4.0, -1.0]
	var tip := _xf(c, s, tip_flat, trot, toff)
	_flat(canvas, tip, steel)
	_flat(canvas, _xf(c, s, [0.0, 3.4, 0.2, 2.6, 1.8, 4.6, 4.0, 2.8, 4.0, -1.0, 0.0, -6.2], trot, toff), shadow)
	_outline(canvas, tip, s)

## Poison: a heavy green drop with bubbles rising off it.
static func _poison(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var centre := Vector2(-2.5, 4.0)
	var r := 9.5
	var drop := _arc(c, s, centre, r, r, -PI / 6.0, PI * 7.0 / 6.0, 20)
	drop.append(c + (centre + Vector2(0, -2.0 * r)) * s)
	_flat(canvas, drop, Style.POISON)
	_shade_out(canvas, drop, _oval(c, s, centre + Vector2(-2.6, -3.2), r, r, 28), Color("#3aa84a"))
	_outline(canvas, drop, s)
	_flat(canvas, _oval(c, s, centre + Vector2(-4.0, 0.0), 2.0, 3.6, 14), Color(1, 1, 1, 0.65))
	_dot(canvas, c + (centre + Vector2(-2.6, -5.8)) * s, 1.1, Color(1, 1, 1, 0.55), s)
	for b in [[Vector2(9.5, -4.5), 3.0], [Vector2(7.0, -11.5), 2.1], [Vector2(12.0, -12.5), 1.4]]:
		var p: Vector2 = c + b[0] * s
		_disc(canvas, p, b[1], Color("#a8f0a0"), s)
		_dot(canvas, p + Vector2(-0.35, -0.35) * b[1] * s, b[1] * 0.32, Color(1, 1, 1, 0.85), s)

## Scorch: a three-tongued flame with a white-hot heart.
static func _scorch(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var outer := [-1.0, -15.0, 3.2, -9.5, 5.0, -6.5, 8.6, -12.0, 10.6, -5.0, 11.6, 1.0, 10.4, 7.5, 6.2, 12.4, 0.0, 14.2, -6.2, 12.4, -10.4, 7.5, -11.6, 1.0, -10.0, -4.5, -7.4, -8.5, -5.0, -5.4, -3.6, -10.4]
	var layers := [[1.0, Color("#ff6a1f")], [0.66, Color("#ffae3a")], [0.36, Color("#fff1b8")]]
	for layer in layers:
		var k: float = layer[0]
		var flat: Array = []
		for i in range(0, outer.size(), 2):
			flat.append_array([outer[i] * k, outer[i + 1] * k + (1.0 - k) * 13.0])
		var pts := _xf(c, s, flat)
		if k == 1.0:
			_fill(canvas, pts, layer[1], s)
		else:
			_flat(canvas, pts, layer[1])
	_dot(canvas, c + Vector2(12.6, -12.6) * s, 1.3, Color("#ffd36a"), s)
	_dot(canvas, c + Vector2(-12.0, -11.0) * s, 1.0, Color("#ffae3a"), s)

# --- traits ------------------------------------------------------------------

## Barbs: a bramble stem bristling with back-swept thorns.
static func _barbs(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var a := Vector2(-10.0, 11.0)
	var b := Vector2(10.0, -11.0)
	var u := (b - a).normalized()
	var n := u.orthogonal()
	var wave := 3.2
	var stem := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		stem.append(c + (a.lerp(b, t) + n * sin(t * TAU) * wave) * s)
	var inner := 2.8 * s
	var outer := inner + _ow(s) * 2.0
	canvas.draw_polyline(stem, INK, outer, true)
	for end in [stem[0], stem[stem.size() - 1]]:
		canvas.draw_circle(end, outer * 0.5, INK, true, -1.0, true)
	var spots := [[0.14, -1.0], [0.38, 1.0], [0.62, -1.0], [0.86, 1.0]]
	for spot in spots:
		var t: float = spot[0]
		var side: float = spot[1]
		var p := a.lerp(b, t) + n * sin(t * TAU) * wave
		var root := p + n * side * 0.6
		var tip := p + n * side * 8.4 - u * 2.6
		var pts := PackedVector2Array([c + (root + u * 3.6) * s, c + tip * s, c + (root - u * 3.4) * s])
		_fill(canvas, pts, Color("#ff7c4c"), s)
		_flat(canvas, PackedVector2Array([c + (root + u * 1.6) * s, c + tip * s, c + (root - u * 0.6) * s]), Color("#ffc29a"))
	canvas.draw_polyline(stem, Color("#9c3822"), inner, true)
	for end in [stem[0], stem[stem.size() - 1]]:
		canvas.draw_circle(end, inner * 0.5, Color("#9c3822"), true, -1.0, true)
	var hi := PackedVector2Array()
	for i in range(2, 15):
		var t := float(i) / 16.0
		hi.append(c + (a.lerp(b, t) + n * sin(t * TAU) * wave - Vector2(0.5, 0.5)) * s)
	_line(canvas, hi, Color("#d8664a"), s, 0.8)

## Undertide: a wave rearing up to break.
static func _undertide(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var wave := _xf(c, s, [-12.0, 12.5, -13.4, 7.0, -13.4, 2.0, -12.0, -3.5, -8.6, -8.8, -3.8, -12.2, 2.0, -13.6, 7.4, -12.2, 11.2, -8.8, 12.8, -4.4, 12.0, -0.4,
		9.6, 0.4, 10.0, -3.0, 8.4, -6.0, 5.0, -6.8, 1.6, -5.0, -0.6, -1.0, -0.4, 4.0, 2.6, 7.8, 8.0, 10.0, 12.6, 10.0, 11.6, 12.5])
	_flat(canvas, wave, Color("#3cc8b4"))
	_flat(canvas, _xf(c, s, [-12.0, 12.5, -13.0, 8.0, -8.0, 9.6, -2.0, 9.0, 2.6, 7.8, 8.0, 10.0, 12.6, 10.0, 11.6, 12.5]), Color("#1d8a86"))
	_flat(canvas, _xf(c, s, [-10.6, -2.0, -8.2, -6.0, -5.8, -2.0, -6.4, 3.0, -8.8, 6.0, -10.8, 3.0]), Color("#86eedd"))
	_outline(canvas, wave, s)
	# Foam on the crest.
	var foam := _xf(c, s, [-10.2, -6.0, -5.8, -10.4, 0.0, -12.2, 6.0, -11.0, 10.0, -7.6, 11.4, -3.8])
	_line(canvas, foam, Color("#eafffb"), s, 1.8)
	_dot(canvas, c + Vector2(10.4, -0.2) * s, 0.9, Color("#eafffb"), s)

## Tithe: a notched coin dropping into an offering bowl.
static func _tithe(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var y := 1.6
	_fill(canvas, _xf(c, s, [-4.4, 9.0 + y, 4.4, 9.0 + y, 5.8, 12.4 + y, -5.8, 12.4 + y]), Color("#9c6a22"), s)
	var bowl := _arc(c, s, Vector2(0, y), 13.2, 9.6, 0.0, PI, 18)
	_flat(canvas, bowl, Color("#d49a34"))
	_flat(canvas, _arc(c, s, Vector2(-2.0, y), 9.0, 7.0, PI * 0.5, PI, 8), Color("#f4c862"))
	_outline(canvas, bowl, s)
	_fill(canvas, _oval(c, s, Vector2(0, y), 13.2, 3.4, 24), Color("#f2c46b"), s)
	_flat(canvas, _oval(c, s, Vector2(0, y + 0.2), 10.2, 2.0, 20), Color("#4a2c12"))
	# The coin, square-holed, with a notch bitten from its edge.
	var cp := c + Vector2(1.6, -7.4) * s
	var coin := PackedVector2Array()
	for i in 28:
		var a := float(i) / 28.0 * TAU
		var rr := 6.4
		if absf(wrapf(a + 0.75, -PI, PI)) < 0.25:
			rr = 4.2
		coin.append(cp + Vector2.from_angle(a) * rr * s)
	_fill(canvas, coin, Color("#ffd45a"), s)
	canvas.draw_arc(cp, 4.4 * s, 0, TAU, 20, Color("#c98d22"), maxf(1.0, 1.0 * s), true)
	var hole := 1.6 * s
	canvas.draw_rect(Rect2(cp - Vector2(hole, hole), Vector2(hole, hole) * 2.0), INK)
	canvas.draw_arc(cp, 5.2 * s, PI * 0.95, PI * 1.45, 8, Color(1, 1, 1, 0.8), maxf(1.0, 1.1 * s), true)
	# Fall lines.
	for x: float in [-7.6, -5.0]:
		var top: float = -12.0 + (x + 7.6) * 0.6
		_line(canvas, _xf(c, s, [x, top, x, top + 4.6]), Color("#ffe39a"), s, 1.1)

## Hush: a bell hidden under a tied cloth shroud.
static func _hush(canvas: CanvasItem, c: Vector2, s: float) -> void:
	_disc(canvas, c + Vector2(0, 12.4) * s, 2.3, Color("#c98a4b"), s)
	_fill(canvas, _xf(c, s, [-10.0, 7.0, 10.0, 7.0, 11.0, 10.4, -11.0, 10.4]), Color("#c98a4b"), s)
	_line(canvas, _xf(c, s, [-9.6, 8.6, 9.6, 8.6]), Color("#f0b878"), s, 1.0)
	var cloth := _xf(c, s, [-2.4, -11.0, 2.4, -11.0, 5.6, -9.4, 7.2, -5.6, 7.8, -0.6, 9.2, 3.4, 12.2, 7.4,
		9.2, 9.0, 6.2, 7.2, 3.0, 9.4, 0.0, 7.4, -3.0, 9.4, -6.2, 7.2, -9.2, 9.0, -12.2, 7.4, -9.2, 3.4, -7.8, -0.6, -7.2, -5.6, -5.6, -9.4])
	_flat(canvas, cloth, Color("#cbb6f2"))
	_flat(canvas, _xf(c, s, [-2.4, -11.0, -0.6, -11.0, -2.6, -4.0, -3.6, 3.0, -3.0, 9.4, -6.2, 7.2, -9.2, 9.0, -12.2, 7.4, -9.2, 3.4, -7.8, -0.6, -7.2, -5.6, -5.6, -9.4]), Color("#ebe2ff"))
	_flat(canvas, _xf(c, s, [3.0, -10.4, 5.6, -9.4, 7.2, -5.6, 7.8, -0.6, 9.2, 3.4, 12.2, 7.4, 9.2, 9.0, 6.2, 7.2, 5.4, 0.0, 4.6, -6.0]), Color("#9d85d0"))
	_outline(canvas, cloth, s)
	_line(canvas, _xf(c, s, [0.6, -8.0, 0.4, 0.0, 0.0, 7.4]), Color("#9d85d0"), s, 1.0)
	_line(canvas, _xf(c, s, [-5.0, -4.0, -6.4, 2.4, -6.2, 7.2]), Color("#b8a2e4"), s, 1.0)
	# Gathered tie at the crown.
	_fill(canvas, _xf(c, s, [-0.8, -12.4, -5.6, -14.6, -5.2, -10.6]), Color("#cbb6f2"), s)
	_fill(canvas, _xf(c, s, [0.8, -12.4, 5.6, -14.6, 5.2, -10.6]), Color("#b8a2e4"), s)
	_disc(canvas, c + Vector2(0, -12.4) * s, 2.3, Color("#ebe2ff"), s)

## Covet: a clawed purple hand reaching up for a gold gem.
static func _covet(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var gem := _xf(c, s, [4.4, -14.0, 11.0, -14.0, 13.8, -10.4, 7.7, -3.6, 1.6, -10.4])
	_flat(canvas, gem, Color("#f2b83a"))
	_flat(canvas, _xf(c, s, [4.4, -14.0, 11.0, -14.0, 12.2, -10.4, 3.2, -10.4]), Color("#fff0a8"))
	_flat(canvas, _xf(c, s, [9.8, -10.4, 13.8, -10.4, 7.7, -3.6]), Color("#c07a18"))
	_outline(canvas, gem, s)
	_line(canvas, _xf(c, s, [1.6, -10.4, 13.8, -10.4]), INK, s, 0.9)
	_line(canvas, _xf(c, s, [5.8, -10.4, 7.7, -3.6, 9.8, -10.4]), Color("#a8681a"), s, 0.9)
	# The hand, drawn upright then tilted to reach toward the gem.
	var rot := 0.52
	var off := Vector2(-3.0, 3.4)
	var purple := Color("#9c5ce0")
	var light := Color("#c69af2")
	var nail := Color("#f4e6ff")
	var fingers := [
		[Vector2(-4.4, 3.0), Vector2(-7.6, -4.0), Vector2(-4.6, -9.6)],
		[Vector2(-1.0, 2.6), Vector2(-1.8, -5.4), Vector2(1.2, -11.0)],
		[Vector2(2.6, 3.0), Vector2(4.4, -3.6), Vector2(6.6, -7.2)],
		[Vector2(4.0, 6.6), Vector2(9.0, 5.8), Vector2(9.6, 1.4)],
	]
	for f in fingers:
		var p0: Vector2 = f[0].rotated(rot) + off
		var p1: Vector2 = f[1].rotated(rot) + off
		var p2: Vector2 = f[2].rotated(rot) + off
		var d: Vector2 = (p2 - p1).normalized()
		var o: Vector2 = d.orthogonal()
		_fill(canvas, PackedVector2Array([c + (p2 + o * 2.0 - d * 1.0) * s, c + (p2 + d * 3.8 - o * 0.6) * s, c + (p2 - o * 2.0 - d * 1.0) * s]), nail, s)
		_fill(canvas, _taper(c, s, p0, p1, p2, 2.6, 1.7, 10), purple, s)
	var palm := _xf(c, s, [-5.8, 2.0, -3.0, 0.6, 3.0, 0.6, 5.6, 2.0, 6.0, 6.6, 4.4, 9.6, -4.2, 9.6, -6.0, 6.6], rot, off)
	_fill(canvas, palm, purple, s)
	_flat(canvas, _xf(c, s, [-4.6, 2.6, -1.0, 2.0, -1.8, 6.4, -4.6, 5.8], rot, off), light)
	var cuff := _xf(c, s, [-4.8, 9.2, 5.0, 9.2, 5.0, 12.2, -4.8, 12.2], rot, off)
	_fill(canvas, cuff, Color("#f2c46b"), s)
	_line(canvas, _xf(c, s, [-3.6, 10.3, 3.8, 10.3], rot, off), Color("#fff0a8"), s, 0.9)
	_dot(canvas, c + Vector2(14.0, -2.0) * s, 0.9, Color("#fff0a8"), s)
	_dot(canvas, c + Vector2(1.0, -14.6) * s, 0.7, Color("#fff0a8"), s)

## Pecking: a sharp-beaked bird head stabbing down.
static func _pecking(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var ochre := Color("#e0a23a")
	var brown := Color("#b8782a")
	_fill(canvas, _xf(c, s, [2.6, -7.6, 4.4, -13.6, 7.6, -8.4]), brown, s)
	_fill(canvas, _xf(c, s, [6.6, -7.0, 11.2, -11.6, 10.6, -4.6]), brown, s)
	_fill(canvas, _xf(c, s, [1.6, 4.6, 9.4, 0.6, 11.8, 11.0, 2.8, 13.0]), brown, s)
	_line(canvas, _xf(c, s, [4.0, 7.6, 9.4, 6.0]), Color("#8a5418"), s, 1.0)
	var head := _oval(c, s, Vector2(4.0, -1.0), 8.6, 8.6, 28)
	_flat(canvas, head, ochre)
	_flat(canvas, _oval(c, s, Vector2(2.2, -3.0), 4.8, 4.4, 16), Color("#f6c86a"))
	_outline(canvas, head, s)
	_fill(canvas, _xf(c, s, [-3.2, -4.4, -13.6, 5.4, -2.8, 2.2]), Color("#ffe08a"), s)
	_fill(canvas, _xf(c, s, [-2.8, 2.2, -10.8, 7.0, -1.8, 5.0]), Color("#d9a43a"), s)
	var eye := c + Vector2(1.6, -2.4) * s
	_disc(canvas, eye, 2.6, Color("#fff6e2"), s)
	_dot(canvas, eye + Vector2(-0.4, 0.2) * s, 1.4, INK, s)
	_dot(canvas, eye + Vector2(-0.9, -0.5) * s, 0.5, Color.WHITE, s)
	_line(canvas, _xf(c, s, [-1.8, -6.2, 4.2, -4.8]), INK, s, 1.6)

## Spite: a cracked mask with eyes glinting red.
static func _spite(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var mask := PackedVector2Array()
	for i in 28:
		var a := float(i) / 28.0 * TAU
		var ry := 13.5 if sin(a) > 0.0 else 12.5
		var rx := 11.5 - maxf(0.0, sin(a)) * 2.2
		mask.append(c + Vector2(cos(a) * rx, sin(a) * ry + 0.8) * s)
	_flat(canvas, mask, Color("#e6dcc6"))
	_shade_out(canvas, mask, _oval(c, s, Vector2(-3.0, -1.0), 13.2, 13.2, 28), Color("#b2a48a"))
	_outline(canvas, mask, s)
	var red := Color("#ff3b2e")
	for side in [-1.0, 1.0]:
		var eye := _xf(c, s, [side * 1.6, -1.2, side * 9.2, -4.6, side * 8.4, 0.6, side * 3.0, 1.6])
		if side > 0.0:
			eye.reverse()
		_fill(canvas, eye, Color("#5a0c0a"), s)
		_dot(canvas, _g(c, s, Vector2(side * 5.4, -0.6)), 1.6, red, s)
	_fill(canvas, _xf(c, s, [-5.5, 8.6, 0.0, 6.4, 5.5, 8.6, 0.0, 9.4]), Color("#3a1410"), s)
	# Crack running down from the brow.
	_line(canvas, _xf(c, s, [3.0, -11.8, 1.0, -8.4, 3.6, -6.4, 1.8, -3.4]), INK, s, 1.5)
	# Glints in the eyes.
	for side in [-1.0, 1.0]:
		_dot(canvas, _g(c, s, Vector2(side * 5.4 + 0.6, -1.3)), 0.55, Color("#fff4ea"), s)

## Muffle: a slate bell strapped shut.
static func _muffle(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var slate := Color("#8aa2c8")
	canvas.draw_arc(c + Vector2(0, -12.6) * s, 2.6 * s, PI, TAU, 10, INK, maxf(2.0, 4.2 * s), true)
	canvas.draw_arc(c + Vector2(0, -12.6) * s, 2.6 * s, PI, TAU, 10, Color("#c4d2ea"), maxf(1.0, 1.4 * s), true)
	_disc(canvas, c + Vector2(0, 12.2) * s, 2.3, Color("#4a5a78"), s)
	var bell := _xf(c, s, [-3.4, -12.6, 3.4, -12.6, 6.2, -10.8, 7.6, -6.8, 8.0, -1.6, 8.8, 3.0, 11.2, 7.2, 11.2, 10.2, -11.2, 10.2, -11.2, 7.2, -8.8, 3.0, -8.0, -1.6, -7.6, -6.8, -6.2, -10.8])
	_flat(canvas, bell, slate)
	_flat(canvas, _xf(c, s, [3.0, -12.2, 6.2, -10.8, 7.6, -6.8, 8.0, -1.6, 8.8, 3.0, 11.2, 7.2, 11.2, 10.2, 5.6, 10.2, 5.4, 3.0, 5.2, -4.0]), Color("#5e74a0"))
	_flat(canvas, _xf(c, s, [-11.2, 7.4, 11.2, 7.4, 11.2, 10.2, -11.2, 10.2]), Color("#4a5a78"))
	_outline(canvas, bell, s)
	_line(canvas, _xf(c, s, [-4.6, -9.4, -5.4, -4.2, -6.2, 2.0]), Color("#e2ebf8"), s, 1.6)
	# Leather strap cinched round the waist, with an iron buckle.
	_fill(canvas, _xf(c, s, [-11.8, -2.2, 11.8, -4.2, 12.0, 0.6, -11.6, 2.6]), Color("#6a4a34"), s)
	_line(canvas, _xf(c, s, [-10.2, -1.2, 10.2, -3.0]), Color("#a07656"), s, 0.9)
	_fill(canvas, _xf(c, s, [-3.2, -4.4, 3.2, -4.8, 3.4, 1.2, -3.0, 1.6]), Color("#d0d8e4"), s)
	_flat(canvas, _xf(c, s, [-1.4, -2.6, 1.4, -2.8, 1.5, -0.4, -1.3, -0.2]), Color("#6a4a34"))
