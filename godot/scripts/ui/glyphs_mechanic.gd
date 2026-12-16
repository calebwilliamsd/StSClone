extends RefCounted
## Glyphs for enemy abilities, drawn inside the pewter hexagon badges.
## draw() returns false for keys it does not know. Every glyph is designed on a
## 32-unit grid centred on the origin and scaled by size / 32.

const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")

const LINE := Icons.LINE
const OUT := 1.8  # outline width in grid units

static func draw(canvas: CanvasItem, key: String, center: Vector2, size: float) -> bool:
	var s := size / 32.0
	match key:
		"mantle":
			_mantle(canvas, center, s)
		"vigil":
			_vigil(canvas, center, s)
		"molten":
			_molten(canvas, center, s)
		"moorings":
			_moorings(canvas, center, s)
		"censer":
			_censer(canvas, center, s)
		"reflux":
			_reflux(canvas, center, s)
		"accrete":
			_accrete(canvas, center, s)
		"clock":
			_clock(canvas, center, s)
		"stoke":
			_stoke(canvas, center, s)
		"grief":
			_grief(canvas, center, s)
		"burst":
			_burst(canvas, center, s)
		"shell":
			_shell(canvas, center, s)
		"glaze":
			_glaze(canvas, center, s)
		_:
			return false
	return true

# --- helpers ---------------------------------------------------------------

## Grid points to canvas points: scaled, rotated, then moved (all in grid units).
static func _pts(c: Vector2, s: float, grid: Array, rot := 0.0, off := Vector2.ZERO, scale := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in grid:
		out.append(c + (((p as Vector2) * scale).rotated(rot) + off) * s)
	return out

static func _at(c: Vector2, s: float, p: Vector2) -> Vector2:
	return c + p * s

## Fills a polygon with a dark outline of width w (grid units). The outline is
## grown round the shape rather than stroked, so sharp tips get no miter spikes.
static func _fill(canvas: CanvasItem, points: PackedVector2Array, color: Color, s: float, w := OUT) -> void:
	for ring in Geometry2D.offset_polygon(points, maxf(0.5, w * s * 0.5), Geometry2D.JOIN_ROUND):
		canvas.draw_colored_polygon(ring, LINE)
		var closed: PackedVector2Array = ring.duplicate()
		closed.append(ring[0])
		canvas.draw_polyline(closed, LINE, 1.0, true)
	canvas.draw_colored_polygon(points, color)
	var edge := points.duplicate()
	edge.append(points[0])
	canvas.draw_polyline(edge, LINE, 1.0, true)

static func _flat(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(points, color)

## A filled, outlined disc (grid units).
static func _disc(canvas: CanvasItem, c: Vector2, s: float, at: Vector2, r: float, color: Color, w := OUT) -> void:
	var p := _at(c, s, at)
	canvas.draw_circle(p, (r + w * 0.5) * s, LINE, true, -1.0, true)
	canvas.draw_circle(p, maxf(0.5, (r - w * 0.5) * s), color, true, -1.0, true)

static func _dot(canvas: CanvasItem, c: Vector2, s: float, at: Vector2, r: float, color: Color) -> void:
	canvas.draw_circle(_at(c, s, at), r * s, color, true, -1.0, true)

## Points along an elliptical arc, in grid units. Angles in degrees, y down.
static func _arc(at: Vector2, rx: float, ry: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	if absf(a1 - a0) >= 359.9:
		out.pop_back()  # a full ring: drop the repeated point so polygons stay valid
	return out

## Outline pass of a stroked path: a dark line wider than the stroke, round ends.
static func _stroke_under(canvas: CanvasItem, points: PackedVector2Array, s: float, w: float, caps := true) -> void:
	var full := (w + OUT * 2.0) * s
	canvas.draw_polyline(points, LINE, full, true)
	if caps:
		canvas.draw_circle(points[0], full * 0.5, LINE, true, -1.0, true)
		canvas.draw_circle(points[points.size() - 1], full * 0.5, LINE, true, -1.0, true)

static func _stroke_over(canvas: CanvasItem, points: PackedVector2Array, s: float, w: float, color: Color, caps := true) -> void:
	canvas.draw_polyline(points, color, w * s, true)
	if caps:
		canvas.draw_circle(points[0], w * 0.5 * s, color, true, -1.0, true)
		canvas.draw_circle(points[points.size() - 1], w * 0.5 * s, color, true, -1.0, true)

static func _stroke(canvas: CanvasItem, points: PackedVector2Array, s: float, w: float, color: Color, caps := true) -> void:
	_stroke_under(canvas, points, s, w, caps)
	_stroke_over(canvas, points, s, w, color, caps)

## A plain line through grid points, at least one pixel wide.
static func _line(canvas: CanvasItem, c: Vector2, s: float, grid: Array, color: Color, w: float) -> void:
	canvas.draw_polyline(_pts(c, s, grid), color, maxf(1.0, w * s), true)

## Small teardrop flame pointing up, its round base centred on `at`.
static func _flame(canvas: CanvasItem, c: Vector2, s: float, at: Vector2, r: float, outer: Color, inner: Color) -> void:
	var grid := [Vector2(0, -r * 2.6)]
	grid.append_array(_arc(Vector2.ZERO, r, r, -40, 220, 14))
	_fill(canvas, _pts(c, s, grid, 0.0, at), outer, s)
	_flat(canvas, _pts(c, s, grid, 0.0, at + Vector2(0, r * 0.35), 0.55), inner)

# --- glyphs ----------------------------------------------------------------

## A hooded slag mantle: cape plates stacked like shingles, molten seams between.
static func _mantle(canvas: CanvasItem, c: Vector2, s: float) -> void:
	# [top y, top half-width, bottom y, bottom half-width, colour], hem plate first
	var plates := [[0.5, 9.0, 12.0, 13.5, Color("#9a3a14")], [-3.5, 7.0, 6.0, 11.0, Color("#bf5320")], [-6.0, 5.0, 0.5, 8.0, Color("#de752e")]]
	for i in plates.size():
		var plate: Array = plates[i]
		var yt: float = plate[0]
		var wt: float = plate[1]
		var yb: float = plate[2]
		var wb: float = plate[3]
		var col: Color = plate[4]
		var poly := [Vector2(-wt, yt), Vector2(wt, yt)]
		var hem := []
		for k in 11:
			var t := lerpf(1.0, -1.0, float(k) / 10.0)
			var y := yb - 1.5 + 1.5 * (1.0 - t * t)
			if i == 0 and k % 2 == 1:
				y -= 2.2  # tattered, dripping hem
			hem.append(Vector2(t * wb, y))
		poly.append_array(hem)
		_fill(canvas, _pts(c, s, poly), col, s)
		_line(canvas, c, s, [Vector2(-wt + 1.0, yt + 1.2), Vector2(wt - 1.0, yt + 1.2)], col.lightened(0.35), 1.1)
		if i > 0:
			var seam := []
			for p in hem.slice(1, 10):
				seam.append(p + Vector2(0, -1.3))
			_line(canvas, c, s, seam, Color("#ffc24a"), 1.5)
	# glowing drips from the hem points
	for x in [-5.4, 2.7]:
		_disc(canvas, c, s, Vector2(x, 12.6), 1.3, Color("#ffb03a"), 1.2)
	# the hood, its dark opening and two ember eyes
	var hood := [Vector2(0, -14.5)]
	hood.append_array(_arc(Vector2(0, -6.5), 6.0, 6.0, -58, 238, 20))
	_fill(canvas, _pts(c, s, hood), Color("#a8441a"), s)
	_flat(canvas, _pts(c, s, _arc(Vector2(0, -5.0), 4.2, 4.5, 0, 360, 16)), Color("#2a120a"))
	for x in [-1.4, 1.4]:
		_dot(canvas, c, s, Vector2(x * 1.15, -5.2), 1.3, Color("#ffc24a"))
	canvas.draw_arc(_at(c, s, Vector2(0, -6.5)), 4.8 * s, deg_to_rad(200), deg_to_rad(250), 6, Color("#e88a4a"), 1.1 * s, true)
## Watchful eye beneath a candle flame.
static func _vigil(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var cy := 4.5
	var eye := []
	for i in 17:
		var t := lerpf(-1.0, 1.0, float(i) / 16.0)
		eye.append(Vector2(t * 13.5, cy - 8.0 * (1.0 - t * t)))
	for i in range(1, 16):
		var t := lerpf(1.0, -1.0, float(i) / 16.0)
		eye.append(Vector2(t * 13.5, cy + 7.0 * (1.0 - t * t)))
	_fill(canvas, _pts(c, s, eye), Color("#f4e7c6"), s)
	_disc(canvas, c, s, Vector2(0, cy), 5.6, Color("#f0a02a"), 1.4)
	canvas.draw_arc(_at(c, s, Vector2(0, cy)), 3.6 * s, deg_to_rad(20), deg_to_rad(160), 10, Color("#ffd36a"), 1.2 * s, true)
	_flat(canvas, _pts(c, s, _arc(Vector2(0, cy), 1.5, 3.4, 0, 360, 16)), LINE)
	_dot(canvas, c, s, Vector2(-2.0, cy - 2.2), 1.2, Color(1, 1, 1, 0.9))
	# candle flame keeping watch above the lid
	_flame(canvas, c, s, Vector2(0, -8.5), 3.4, Color("#ff9a2e"), Color("#fff0a8"))
	for side in [-1.0, 1.0]:
		_stroke(canvas, _pts(c, s, [Vector2(7.5 * side, -6.5), Vector2(10.5 * side, -10.0)]), s, 1.6, Color("#ffc24a"))

## A basalt core split open with lava glowing through the crack.
static func _molten(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var crack := [Vector2(0.8, -11.6), Vector2(-2.0, -6.0), Vector2(2.2, -1.0), Vector2(-1.5, 4.5), Vector2(1.5, 8.5), Vector2(0.0, 11.6)]
	_disc(canvas, c, s, Vector2.ZERO, 12.8, Color("#ff6a1e"))
	_line(canvas, c, s, crack, Color("#ffe27a"), 1.6)
	var gap := 2.4
	var r := 12.0
	var left := []
	var right := []
	for p in crack:
		left.append(p + Vector2(-gap, 0))
		right.append(p + Vector2(gap, 0))
	# close each half along the rim, from the crack's lower end round to its upper end
	var lb: Vector2 = left[left.size() - 1]
	var lt: Vector2 = left[0]
	left.append_array(_arc(Vector2.ZERO, r, r, rad_to_deg(lb.angle()) + 6.0, fposmod(rad_to_deg(lt.angle()), 360.0) - 6.0, 16))
	var rb: Vector2 = right[right.size() - 1]
	var rt: Vector2 = right[0]
	right.append_array(_arc(Vector2.ZERO, r, r, rad_to_deg(rb.angle()) - 6.0, rad_to_deg(rt.angle()) + 6.0, 16))
	var rock := Color("#7a4432")
	_fill(canvas, _pts(c, s, left), rock, s)
	_fill(canvas, _pts(c, s, right), rock.darkened(0.15), s)
	# glowing hairline cracks and a cool highlight on the rock
	_line(canvas, c, s, [Vector2(-10.5, -3.0), Vector2(-6.0, -0.8), Vector2(-1.0, -1.4)], Color("#ff7a2a"), 1.4)
	_line(canvas, c, s, [Vector2(10.5, 2.5), Vector2(6.0, 5.0), Vector2(2.0, 4.4)], Color("#ff7a2a"), 1.4)
	canvas.draw_arc(c, 10.0 * s, deg_to_rad(200), deg_to_rad(250), 8, Color("#c8967a"), 1.6 * s, true)

## An iron anchor.
static func _moorings(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var iron := Color("#93a8bf")
	var w := 3.0
	var ring_grid := _arc(Vector2(0, -10.5), 3.0, 3.0, 0, 360, 20)
	ring_grid.append(ring_grid[0])
	var ring := _pts(c, s, ring_grid)
	var shank := _pts(c, s, [Vector2(0, -7.5), Vector2(0, 11.5)])
	var stock := _pts(c, s, [Vector2(-7.5, -4.5), Vector2(7.5, -4.5)])
	var arm_grid := _arc(Vector2(0, 1.0), 10.5, 10.5, 28, 152, 18)
	var arms := _pts(c, s, arm_grid)
	var flukes := []
	for end in [[arm_grid[0], 28.0, 1.0], [arm_grid[arm_grid.size() - 1], 152.0, -1.0]]:
		var p: Vector2 = end[0]
		var a := deg_to_rad(end[1])
		var dir := Vector2(sin(a), -cos(a)) * float(end[2])
		var nrm := dir.orthogonal()
		flukes.append(_pts(c, s, [p + dir * 4.6, p + nrm * 3.3 - dir * 0.8, p - nrm * 3.3 - dir * 0.8]))
	for f in flukes:
		for halo in Geometry2D.offset_polygon(f, OUT * s, Geometry2D.JOIN_ROUND):
			canvas.draw_colored_polygon(halo, LINE)
	_stroke_under(canvas, ring, s, 2.4, false)
	_stroke_under(canvas, shank, s, w)
	_stroke_under(canvas, stock, s, w)
	_stroke_under(canvas, arms, s, w)
	_stroke_over(canvas, ring, s, 2.4, iron, false)
	_stroke_over(canvas, arms, s, w, iron)
	_stroke_over(canvas, shank, s, w, iron)
	_stroke_over(canvas, stock, s, w, iron)
	for f in flukes:
		_flat(canvas, f, iron)
	# highlights
	var lit := Color("#e2eef8")
	_line(canvas, c, s, [Vector2(-0.7, -3.0), Vector2(-0.7, 9.0)], lit, 1.0)
	_line(canvas, c, s, [Vector2(-6.5, -5.0), Vector2(6.0, -5.0)], lit, 0.9)
	canvas.draw_arc(_at(c, s, Vector2(0, 1.0)), 10.0 * s, deg_to_rad(110), deg_to_rad(145), 6, lit, 0.9 * s, true)

## A brass censer swinging on its chains, smoke curling from the lid.
static func _censer(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var rot := -0.1
	var pivot := Vector2(-0.5, -10.0)
	var brass := Color("#d9a646")
	var pale := Color("#f2cf7a")
	var dark := Color("#94621f")
	var lid_y := 11.0
	# smoke curling up and away from the lid, behind the chains
	for wisp in [[1.0, 5.0, 11.5, 0.0], [-1.0, 3.0, 8.0, 2.4]]:
		var side: float = wisp[0]
		var spread: float = wisp[1]
		var rise: float = wisp[2]
		var phase: float = wisp[3]
		var path := []
		for i in 13:
			var t := float(i) / 12.0
			path.append(Vector2(side * (5.5 + t * spread) + sin(t * TAU * 1.5 + phase) * 1.2, -1.5 - t * rise))
		_stroke(canvas, _pts(c, s, path), s, 1.6, Color("#e4dcef"))
	# a single chain up top, forking down to the bowl
	for chain_grid in [[Vector2(0, -4.0), Vector2.ZERO], [Vector2.ZERO, Vector2(-7.0, lid_y)], [Vector2.ZERO, Vector2(7.0, lid_y)]]:
		var chain := _pts(c, s, chain_grid, rot, pivot)
		canvas.draw_polyline(chain, LINE, maxf(1.6, 3.0 * s), true)
		canvas.draw_polyline(chain, pale, maxf(0.8, 1.3 * s), true)
	_disc(canvas, c, s, pivot, 1.7, brass, 1.4)
	# bowl and foot
	var bowl := [Vector2(-9.5, lid_y + 1.0)]
	bowl.append_array(_arc(Vector2(0, lid_y + 1.0), 9.5, 8.0, 180, 0, 18))
	_fill(canvas, _pts(c, s, bowl, rot, pivot), brass, s)
	var foot := [Vector2(-3.0, lid_y + 8.5), Vector2(3.0, lid_y + 8.5), Vector2(4.5, lid_y + 11.0), Vector2(-4.5, lid_y + 11.0)]
	_fill(canvas, _pts(c, s, foot, rot, pivot), dark, s, 1.4)
	# pierced onion-dome lid
	var dome := [Vector2(0, lid_y - 5.8)]
	for i in 9:
		var t := float(i) / 8.0
		dome.append(Vector2(0.8 + 7.2 * sin(t * PI * 0.7), lid_y - 5.8 + t * 5.3))
	for i in range(8, -1, -1):
		var t := float(i) / 8.0
		dome.append(Vector2(-0.8 - 7.2 * sin(t * PI * 0.7), lid_y - 5.8 + t * 5.3))
	_fill(canvas, _pts(c, s, dome, rot, pivot), pale, s)
	for p in [Vector2(-3.2, lid_y - 2.2), Vector2(0, lid_y - 2.6), Vector2(3.2, lid_y - 2.2)]:
		_flat(canvas, _pts(c, s, _arc(p, 0.9, 1.2, 0, 360, 10), rot, pivot), LINE)
		_flat(canvas, _pts(c, s, _arc(p + Vector2(0, 0.3), 0.45, 0.6, 0, 360, 8), rot, pivot), Color("#ff9a2a"))
	canvas.draw_polyline(_pts(c, s, [Vector2(-1.8, lid_y - 5.4), Vector2(-4.6, lid_y - 3.2)], rot, pivot), Color("#fff6d8"), maxf(1.0, 1.1 * s), true)
	var band := [Vector2(-10.0, lid_y - 1.0), Vector2(10.0, lid_y - 1.0), Vector2(10.0, lid_y + 2.0), Vector2(-10.0, lid_y + 2.0)]
	_fill(canvas, _pts(c, s, band, rot, pivot), dark, s, 1.4)
	canvas.draw_polyline(_pts(c, s, _arc(Vector2(0, lid_y + 1.0), 6.8, 5.6, 160, 115, 6), rot, pivot), Color("#fff0b8"), 1.4 * s, true)
## Two arrows chasing each other round: what it takes, you take.
static func _reflux(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var arrows := [[198.0, 320.0, Color("#a8e05c")], [18.0, 140.0, Color("#b884f0")]]
	var r := 9.5
	var w := 3.6
	for arrow in arrows:
		var a0: float = arrow[0]
		var a1: float = arrow[1]
		var col: Color = arrow[2]
		var path := _pts(c, s, _arc(Vector2.ZERO, r, r, a0, a1, 18))
		var end := Vector2(cos(deg_to_rad(a1)), sin(deg_to_rad(a1))) * r
		var dir := Vector2(-sin(deg_to_rad(a1)), cos(deg_to_rad(a1)))
		var nrm := dir.orthogonal()
		var head := _pts(c, s, [end + dir * 6.0, end + nrm * 4.6 - dir * 0.5, end - nrm * 4.6 - dir * 0.5])
		_stroke(canvas, path, s, w, col)
		_fill(canvas, head, col, s)
		canvas.draw_polyline(_pts(c, s, _arc(Vector2.ZERO, r - 0.6, r - 0.6, a0 + 10.0, a1 - 18.0, 10)), col.lightened(0.5), 1.0 * s, true)
	# a sickly drop in the middle, half and half
	var drop := [Vector2(0, -4.4)]
	drop.append_array(_arc(Vector2(0, 0.8), 2.8, 2.8, -40, 220, 12))
	_fill(canvas, _pts(c, s, drop), Color("#9a6ad8"), s, 1.4)
	var half := [Vector2(0, -4.0)]
	half.append_array(_arc(Vector2(0, 0.8), 2.2, 2.2, -50, 90, 8))
	_flat(canvas, _pts(c, s, half), Color("#8ed04c"))

## Pale crystals accreting out of a stone base.
static func _accrete(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var crystals := [[Vector2(-5.5, 9.0), -0.5, 13.5, 3.0], [Vector2(6.0, 9.0), 0.55, 11.0, 2.8], [Vector2(0.5, 9.0), 0.04, 21.0, 3.8]]
	for crystal in crystals:
		var base: Vector2 = crystal[0]
		var rot: float = crystal[1]
		var length: float = crystal[2]
		var hw: float = crystal[3]
		var body := [Vector2(-hw, 0), Vector2(-hw, -length + hw * 1.7), Vector2(0, -length), Vector2(hw, -length + hw * 1.7), Vector2(hw, 0)]
		_fill(canvas, _pts(c, s, body, rot, base), Color("#7fcfd8"), s)
		var face := [Vector2(-hw + 0.6, -0.5), Vector2(-hw + 0.6, -length + hw * 1.7), Vector2(0, -length + 1.2), Vector2(0, -0.5)]
		_flat(canvas, _pts(c, s, face, rot, base), Color("#dcfbff"))
		canvas.draw_polyline(_pts(c, s, [Vector2(0, -length + 1.0), Vector2(0, -0.5)], rot, base), Color("#3f8a96"), maxf(1.0, 0.9 * s), true)
	var stone := [Vector2(-13.0, 13.0), Vector2(-12.0, 9.0), Vector2(-8.0, 6.5), Vector2(-3.0, 8.0), Vector2(1.5, 6.0),
		Vector2(6.5, 7.5), Vector2(11.0, 6.5), Vector2(13.0, 10.0), Vector2(13.0, 13.0)]
	_fill(canvas, _pts(c, s, stone), Color("#8c8a86"), s)
	_line(canvas, c, s, [Vector2(-11.0, 9.5), Vector2(-8.0, 8.0), Vector2(-4.0, 9.2)], Color("#c8c4bc"), 1.1)
	_line(canvas, c, s, [Vector2(3.0, 8.0), Vector2(6.5, 9.0), Vector2(10.0, 8.2)], Color("#c8c4bc"), 1.1)

## A bronze clock face, its hands closing on midnight.
static func _clock(canvas: CanvasItem, c: Vector2, s: float) -> void:
	_disc(canvas, c, s, Vector2.ZERO, 13.2, Color("#b8783a"))
	canvas.draw_arc(c, 11.8 * s, deg_to_rad(190), deg_to_rad(260), 10, Color("#f0c27a"), 1.4 * s, true)
	_disc(canvas, c, s, Vector2.ZERO, 10.0, Color("#f6e8c8"), 1.4)
	for i in 12:
		var a := i * TAU / 12.0 - PI / 2.0
		var dir := Vector2(cos(a), sin(a))
		var inner := 6.2 if i % 3 == 0 else 7.4
		var col := Color("#c0392b") if i == 0 else LINE
		var tw := 2.0 if i % 3 == 0 else 1.1
		canvas.draw_line(_at(c, s, dir * inner), _at(c, s, dir * 8.8), col, maxf(1.0, tw * s), true)
	var hour := deg_to_rad(-100.0)
	var minute := deg_to_rad(-150.0)
	_stroke_over(canvas, _pts(c, s, [Vector2.ZERO, Vector2(cos(minute), sin(minute)) * 8.0]), s, 1.6, LINE)
	_stroke_over(canvas, _pts(c, s, [Vector2.ZERO, Vector2(cos(hour), sin(hour)) * 5.6]), s, 2.6, LINE)
	_disc(canvas, c, s, Vector2.ZERO, 1.9, Color("#d9a050"), 1.2)

## A heap of banked coals glowing, heat rising off them.
static func _stoke(canvas: CanvasItem, c: Vector2, s: float) -> void:
	# heat shimmer first, so the coals sit over its roots
	for wave in [[-6.0, -9.0, 0.0], [0.0, -12.5, 1.6], [6.0, -9.0, 3.0]]:
		var x0: float = wave[0]
		var top: float = wave[1]
		var phase: float = wave[2]
		var path := []
		for i in 13:
			var t := float(i) / 12.0
			path.append(Vector2(x0 + sin(t * TAU * 1.1 + phase) * 1.3, lerpf(0.0, top, t)))
		_stroke(canvas, _pts(c, s, path), s, 1.6, Color("#ffb347"))
	# three coals, back to front
	for coal in [[Vector2(-6.6, 8.6), 6.0, 0.3], [Vector2(6.6, 8.8), 5.8, 1.7], [Vector2(0.0, 5.6), 6.4, 4.0]]:
		var at: Vector2 = coal[0]
		var r: float = coal[1]
		var seed: float = coal[2]
		var lump := []
		for i in 9:
			var a := i * TAU / 9.0 + seed
			lump.append(at + Vector2(cos(a), sin(a) * 0.82) * r * (0.88 + 0.14 * sin(i * 2.3 + seed)))
		_fill(canvas, _pts(c, s, lump), Color("#5a1c12"), s)
		var core := []
		for p in lump:
			core.append(at + ((p as Vector2) - at) * 0.62 + Vector2(-0.4, -0.6))
		_flat(canvas, _pts(c, s, core), Color("#e0481a"))
		_dot(canvas, c, s, at + Vector2(-0.6, -0.9), r * 0.28, Color("#ffd25a"))
## A single cold tear.
static func _grief(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var r := 9.0
	var mid := Vector2(0, 3.5)
	var tear := [Vector2(0, -13.5)]
	tear.append_array(_arc(mid, r, r, -30, 210, 26))
	_fill(canvas, _pts(c, s, tear), Color("#6aa6ee"), s)
	var shade := _arc(mid, r - 0.9, r - 0.9, -10, 130, 14)
	shade.append_array(_arc(mid + Vector2(-1.6, -1.8), r - 1.6, r - 1.6, 130, -10, 14))
	_flat(canvas, _pts(c, s, shade), Color("#3e70c4"))
	_flat(canvas, _pts(c, s, _arc(Vector2.ZERO, 1.8, 3.2, 0, 360, 14), 0.45, mid + Vector2(-3.6, -2.6)), Color(1, 1, 1, 0.85))
	_line(canvas, c, s, [Vector2(-1.2, -9.0), Vector2(-3.4, -4.5)], Color(1, 1, 1, 0.6), 1.2)

## A bursting star of fire.
static func _burst(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var radii := [14.0, 11.0, 14.5, 10.5, 13.5, 12.0, 14.5, 10.5, 13.5, 11.5]
	var star := []
	for i in 20:
		var a := -PI / 2.0 + i * TAU / 20.0
		var r: float = radii[i / 2] if i % 2 == 0 else 6.6
		star.append(Vector2(cos(a), sin(a)) * r)
	_fill(canvas, _pts(c, s, star), Color("#ff7a26"), s)
	_flat(canvas, _pts(c, s, star, 0.0, Vector2.ZERO, 0.6), Color("#ffd23a"))
	_dot(canvas, c, s, Vector2.ZERO, 3.0, Color("#fff8d8"))

## A domed carapace with plated scutes.
static func _shell(canvas: CanvasItem, c: Vector2, s: float) -> void:
	_fill(canvas, _pts(c, s, _arc(Vector2(0, 5.5), 12.5, 15.5, 180, 360, 24)), Color("#8c8a38"), s)
	var hex := [Vector2(-3.8, -6.0), Vector2(3.8, -6.0), Vector2(6.0, -0.5), Vector2(3.8, 4.5), Vector2(-3.8, 4.5), Vector2(-6.0, -0.5)]
	_flat(canvas, _pts(c, s, hex), Color("#b8b454"))
	var closed := hex.duplicate()
	closed.append(hex[0])
	_line(canvas, c, s, closed, LINE, 1.3)
	for spoke in [[hex[0], Vector2(-6.0, -8.5)], [hex[1], Vector2(6.0, -8.5)], [hex[2], Vector2(12.0, 0.0)],
			[hex[5], Vector2(-12.0, 0.0)], [hex[3], Vector2(6.5, 5.5)], [hex[4], Vector2(-6.5, 5.5)]]:
		_line(canvas, c, s, spoke, LINE, 1.3)
	canvas.draw_arc(_at(c, s, Vector2(0, 5.5)), 10.5 * s, deg_to_rad(205), deg_to_rad(250), 8, Color("#d8d488"), 1.3 * s, true)
	var rim := [Vector2(-14.0, 4.5), Vector2(14.0, 4.5), Vector2(13.0, 9.5), Vector2(-13.0, 9.5)]
	_fill(canvas, _pts(c, s, rim), Color("#6b4a26"), s)
	_line(canvas, c, s, [Vector2(-12.0, 6.0), Vector2(12.0, 6.0)], Color("#a07a48"), 1.0)

## A porcelain jar with cobalt glaze running down it in glossy drips.
static func _glaze(canvas: CanvasItem, c: Vector2, s: float) -> void:
	var profile := [Vector2(8.0, -12.5), Vector2(8.0, -10.0), Vector2(6.4, -9.0), Vector2(6.8, -7.0), Vector2(10.5, -4.0),
		Vector2(12.2, 0.5), Vector2(11.6, 5.0), Vector2(9.2, 9.5), Vector2(6.5, 12.5)]
	var vase := []
	for p in profile:
		vase.append(p)
	for i in range(profile.size() - 1, -1, -1):
		vase.append(Vector2(-profile[i].x, profile[i].y))
	_fill(canvas, _pts(c, s, vase), Color("#eef3fb"), s)
	# two glaze layers, the paler one running further
	_glaze_layer(canvas, c, s, profile, 0.5, [[-6.0, 8.0, 2.6], [1.5, 9.0, 2.8], [7.5, 5.0, 2.2]], Color("#7ea6ee"))
	_glaze_layer(canvas, c, s, profile, -2.5, [[-3.0, 7.0, 2.6], [5.0, 5.5, 2.4], [-8.8, 3.5, 1.8]], Color("#2f5cc4"))
	var outline := _pts(c, s, vase)
	outline.append(outline[0])
	canvas.draw_polyline(outline, LINE, maxf(1.0, OUT * s), true)
	# lip and gloss
	_line(canvas, c, s, [Vector2(-8.0, -10.0), Vector2(8.0, -10.0)], LINE, 1.2)
	canvas.draw_polyline(_pts(c, s, _arc(Vector2(0, 2.5), 9.0, 9.0, 195, 235, 6)), Color(1, 1, 1, 0.9), maxf(1.0, 1.6 * s), true)
	_dot(canvas, c, s, Vector2(-8.4, 5.0), 1.0, Color(1, 1, 1, 0.85))
	_dot(canvas, c, s, Vector2(-5.0, -11.3), 0.9, Color(1, 1, 1, 0.9))
## The part of the vase above a dripping edge, filled with one glaze colour.
static func _glaze_layer(canvas: CanvasItem, c: Vector2, s: float, profile: Array, base: float, drips: Array, color: Color) -> void:
	var right := []
	for p in profile:
		if p.y < base:
			right.append(p)
	var edge := _half_width(profile, base)
	var poly := right.duplicate()
	var x := edge - 0.3
	while x > -edge + 0.3:
		var y := base
		for d in drips:
			var t: float = (x - d[0]) / d[2]
			if absf(t) < 1.0:
				y = maxf(y, base + d[1] * sqrt(1.0 - t * t))
		poly.append(Vector2(x, minf(y, base + 11.0)))
		x -= 0.5
	for i in range(right.size() - 1, -1, -1):
		poly.append(Vector2(-right[i].x, right[i].y))
	var pts := _pts(c, s, poly)
	_flat(canvas, pts, color)
	var lip := PackedVector2Array()
	for i in range(right.size(), right.size() + int((edge * 2.0 - 0.6) / 0.5)):
		if i < pts.size():
			lip.append(pts[i])
	if lip.size() > 1:
		canvas.draw_polyline(lip, color.darkened(0.45), maxf(1.0, 1.0 * s), true)

static func _half_width(profile: Array, y: float) -> float:
	for i in profile.size() - 1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		if y >= a.y and y <= b.y:
			return lerpf(a.x, b.x, (y - a.y) / maxf(0.001, b.y - a.y))
	return profile[profile.size() - 1].x
