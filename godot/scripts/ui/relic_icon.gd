extends Control
## One relic as a small medallion with its counter. Spent relics go dim.

const Style = preload("res://scripts/slice/slice_style.gd")
const DIRECTORY := "res://assets/ui/relics/"

# Pictures stay loaded once drawn. A picture dropped after drawing shows white.
static var _pictures := {}

var relic := {}
var span := 44.0

func setup(shown: Dictionary, hint: String, across := 44.0) -> void:
	relic = shown
	span = across
	custom_minimum_size = Vector2.ONE * span
	tooltip_text = hint
	accessibility_name = hint
	mouse_filter = Control.MOUSE_FILTER_PASS

func _ready() -> void:
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		var path := DIRECTORY + id + ".png"
		_pictures[id] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[id]

## Draws a relic anywhere, for rows here and offers on other screens.
static func paint(canvas: CanvasItem, center: Vector2, id: String, across: float, tint := Color.WHITE) -> void:
	var art := picture(id)
	if art != null:
		canvas.draw_texture_rect(art, Rect2(center - Vector2.ONE * across * 0.5, Vector2.ONE * across), false, tint)
		return
	canvas.draw_circle(center, across * 0.46, Style.OUTLINE)
	canvas.draw_circle(center, across * 0.42, Color("#80633a") * tint)
	canvas.draw_circle(center, across * 0.33, Color("#1c2534") * tint)

func _draw() -> void:
	var lit := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	paint(self, size * 0.5, relic.id, span * (1.12 if lit else 1.0), Color(0.45, 0.45, 0.5, 0.8) if relic.get("used", false) else Color.WHITE)
	if relic.has("progress") and not relic.get("used", false):
		var count := str(relic.progress).get_slice("/", 0)
		var font := Style.font("number")
		var at := Vector2(size.x - font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x - 1, size.y - 1)
		draw_string_outline(font, at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Style.OUTLINE)
		draw_string(font, at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.INK)
