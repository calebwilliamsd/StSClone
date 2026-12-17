extends Button
## A button drawn by a callable instead of a text plate: potions, piles, relics
## and small toolbar marks. The painter receives this control and its center.
## Its drawing eases up under the pointer or focus and dips while held down,
## the same response plain buttons get from ui_feel.gd, but drawn in place so
## the control's own size and scale never change.

const HOVER_GROW := 1.08
const PRESS_GROW := 0.94

var painter: Callable
var plated := false
var draw_scale := 1.0
# The present growth of the drawing, eased toward the state's target.
var grow := 1.0:
	set(value):
		grow = value
		queue_redraw()
var _held := false
var _tween: Tween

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
		change.connect(_ease)
	button_down.connect(func():
		_held = true
		_ease())
	button_up.connect(func():
		_held = false
		_ease())

func target_grow() -> float:
	if disabled:
		return 1.0
	if _held:
		return PRESS_GROW
	return HOVER_GROW if is_hovered() or has_focus() else 1.0

func _ease() -> void:
	var target := target_grow()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var feel := get_node_or_null("/root/UiFeel")
	if not is_inside_tree() or (feel != null and feel.still):
		grow = target
		return
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.set_ignore_time_scale(true)
	_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "grow", target, 0.05 if target < grow else 0.09)

func _draw() -> void:
	if painter.is_valid():
		var grown := draw_scale * grow
		draw_set_transform(size * 0.5 * (1.0 - grown), 0.0, Vector2.ONE * grown)
		painter.call(self, size * 0.5)
