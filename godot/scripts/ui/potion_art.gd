extends RefCounted
## Draws a potion bottle. Each potion keeps its own color everywhere.

const Icons = preload("res://scripts/slice/slice_icons.gd")

static func tint(id: String) -> Color:
	return Color.from_hsv(fposmod(hash(id) * 0.61803, 1.0), 0.68, 0.96)

static func paint(canvas: CanvasItem, center: Vector2, id: String, chosen := false, spent := false, across := 44.0) -> void:
	if chosen:
		canvas.draw_circle(center, across * 0.50, Color(1.0, 0.8, 0.4, 0.35))
		canvas.draw_arc(center, across * 0.50, 0, TAU, 32, Color("#ffd98a"), 2.0, true)
	Icons.flask(canvas, center, across, tint(id).lerp(Color("#6b6f7c"), 0.75 if spent else 0.0))
