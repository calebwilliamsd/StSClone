extends Button
## A button drawn by a callable instead of a text plate: potions, piles, relics
## and small toolbar marks. The painter receives this control and its center.

var painter: Callable
var plated := false
var draw_scale := 1.0

static func make(paint: Callable, area: Vector2, hint: String, with_plate := false) -> Button:
	var button = load("res://scripts/ui/icon_button.gd").new()
	button.painter = paint
	button.custom_minimum_size = area
	button.size = area
	button.tooltip_text = hint
	button.accessibility_name = hint
	button.plated = with_plate
	return button

func _ready() -> void:
	if not plated:
		theme_type_variation = "QuietButton"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		change.connect(queue_redraw)

func _draw() -> void:
	if painter.is_valid():
		var grown := draw_scale * 1.08 if (is_hovered() or has_focus()) and not disabled else draw_scale
		draw_set_transform(size * 0.5 * (1.0 - grown), 0.0, Vector2.ONE * grown)
		painter.call(self, size * 0.5)
