extends RefCounted
## The small framed icons that sit under each fighter for statuses and
## abilities. Statuses are round coins; an enemy's lasting abilities are
## hexagons so the two read apart at a glance. Each tone has its own rim:
## gold for help, red for harm, pewter for an ability.

const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")
const StatusGlyphs = preload("res://scripts/ui/glyphs_status.gd")
const MechanicGlyphs = preload("res://scripts/ui/glyphs_mechanic.gd")

const RIM := {"buff": Color("#e2b454"), "debuff": Color("#c2465a"), "trait": Color("#9fb2c4")}
const BODY := {"buff": Color("#3a2614"), "debuff": Color("#341422"), "trait": Color("#1d2633")}
const HARMFUL := ["vulnerable", "weak", "poison", "scorch"]

static func tone_for(key: String, amount: int) -> String:
	if key in HARMFUL or amount < 0:
		return "debuff"
	return "buff"

static func _hexagon(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var angle := PI / 6.0 + i * PI / 3.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points

## Draws the empty frame of a badge.
static func frame(canvas: CanvasItem, center: Vector2, size: float, tone: String, lit := false) -> void:
	var radius := size * 0.5
	var rim: Color = RIM.get(tone, RIM.buff)
	var body: Color = BODY.get(tone, BODY.buff)
	if lit:
		rim = rim.lightened(0.35)
	canvas.draw_circle(center + Vector2(0, radius * 0.12), radius * 1.02, Color(0, 0, 0, 0.45))
	if tone == "trait":
		var outer := _hexagon(center, radius * 1.04)
		canvas.draw_colored_polygon(outer, Icons.LINE)
		canvas.draw_colored_polygon(_hexagon(center, radius * 0.94), rim.darkened(0.35))
		canvas.draw_colored_polygon(_hexagon(center, radius * 0.86), rim)
		canvas.draw_colored_polygon(_hexagon(center, radius * 0.74), Icons.LINE)
		canvas.draw_colored_polygon(_hexagon(center, radius * 0.69), body)
		canvas.draw_colored_polygon(_hexagon(center + Vector2(0, -radius * 0.08), radius * 0.5), body.lightened(0.08))
		var top := _hexagon(center, radius * 0.9)
		canvas.draw_line(top[4], top[5], rim.lightened(0.45), maxf(1.0, size * 0.04), true)
	else:
		canvas.draw_circle(center, radius * 1.02, Icons.LINE)
		canvas.draw_circle(center, radius * 0.94, rim.darkened(0.35))
		canvas.draw_arc(center, radius * 0.86, PI * 1.05, PI * 1.95, 20, rim.lightened(0.4), size * 0.07, true)
		canvas.draw_arc(center, radius * 0.86, 0, TAU, 32, rim, size * 0.1, true)
		canvas.draw_circle(center, radius * 0.75, Icons.LINE)
		canvas.draw_circle(center, radius * 0.7, body)
		canvas.draw_circle(center + Vector2(0, -radius * 0.12), radius * 0.48, body.lightened(0.07))

## Draws the glyph for a key inside a frame. Unknown keys get a plain mark.
static func glyph(canvas: CanvasItem, key: String, center: Vector2, size: float) -> void:
	if StatusGlyphs.draw(canvas, key, center, size):
		return
	if MechanicGlyphs.draw(canvas, key, center, size):
		return
	canvas.draw_circle(center, size * 0.16, Style.INK_DIM)

## Draws a whole badge: frame, glyph and, when given, a stack count chip.
static func badge(canvas: CanvasItem, key: String, tone: String, center: Vector2, size: float, amount := "", lit := false) -> void:
	frame(canvas, center, size, tone, lit)
	glyph(canvas, key, center, size * 0.7)
	if amount.is_empty():
		return
	var font := Style.font("number")
	var font_size := int(round(clampf(size * 0.5, 13.0, 22.0)))
	var negative := amount.begins_with("-")
	var tint := Style.DOWN if negative else Color("#fff6e2")
	var wide := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var point := center + Vector2(size * 0.56 - wide, size * 0.6)
	# A dark pill behind the count keeps it readable over any glyph or scene.
	var tall := font_size * 0.95
	var pill := Rect2(point + Vector2(-3 - maxf(0.0, tall - wide - 6) * 0.5, -font_size * 0.78), Vector2(maxf(wide + 6, tall), tall))
	var round_end := pill.size.y * 0.5
	canvas.draw_rect(pill.grow_individual(-round_end, 0, -round_end, 0), Color(0.05, 0.03, 0.03, 0.82))
	canvas.draw_circle(Vector2(pill.position.x + round_end, pill.get_center().y), round_end, Color(0.05, 0.03, 0.03, 0.82))
	canvas.draw_circle(Vector2(pill.end.x - round_end, pill.get_center().y), round_end, Color(0.05, 0.03, 0.03, 0.82))
	canvas.draw_string_outline(font, point, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(4, int(size * 0.2)), Icons.LINE)
	canvas.draw_string(font, point, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
