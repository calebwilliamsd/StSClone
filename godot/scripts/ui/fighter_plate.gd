extends Button
## The health bar, Block, statuses and planned move of one fighter. It sits
## under the figure, with the move above its head. Pressing it picks the enemy.

const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")
const Badges = preload("res://scripts/ui/status_badges.gd")
const RichTooltip = preload("res://scripts/ui/rich_tooltip.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")
const BADGE := 34.0
const BADGE_STEP := 38.0
const BAR_HEIGHT := 17.0
const HEIGHT := 92.0
const STATUS_ORDER := ["strength", "dexterity", "vulnerable", "weak", "poison", "scorch"]

var title := ""
var hp := 0
var max_hp := 1
var block := 0
var statuses := {}
var traits: Array[String] = []
## The icons under the bar: dictionaries with key, tone, name, amount and text.
var badges: Array = []
## What the whole-plate tooltip says above the badge rows.
var tip_heading := ""
var tip_lines := ""
var badge_spots: Array[Rect2] = []
var hovered_badge := -1
## HP the chosen card or potion would remove.
var forecast := 0
var forecast_text := ""
var intent_icon := ""
var intent_value := ""
var intent_name := ""
var targeting := false
var still := false
## Health shown behind the bar, easing down to the real amount after a hit.
var ghost := 0.0
var intent: Control
var drain: Tween

func _ready() -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	intent = Control.new()
	intent.mouse_filter = Control.MOUSE_FILTER_PASS
	intent.tooltip_text = tooltip_text
	intent.size = Vector2(190, 96)
	intent.draw.connect(_draw_intent)
	add_child(intent)
	for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		change.connect(queue_redraw)
	settle()

## Eases the pale part of the bar down to the current health.
func settle() -> void:
	if drain != null and drain.is_valid():
		drain.kill()
	if ghost < hp or still:
		ghost = hp
	elif ghost > hp:
		drain = create_tween()
		drain.tween_interval(0.25)
		drain.tween_method(func(value: float):
			ghost = value
			queue_redraw(), ghost, float(hp), 0.4)

## Places the plate under a figure's feet and its move above the head.
func place(foot: Vector2, head: Vector2, wide: float, ceiling: float) -> void:
	var per_row := maxi(1, int((wide + 12.0) / BADGE_STEP))
	var rows := ceili(float(badges.size()) / per_row)
	size = Vector2(wide, maxf(HEIGHT, 48.0 + rows * (BADGE_STEP + 2.0)))
	position = Vector2(foot.x - wide * 0.5, foot.y + 3.0)
	if intent != null:
		var top := maxf(ceiling, head.y - intent.size.y - 2.0)
		intent.position = Vector2(head.x - intent.size.x * 0.5, top) - position

func _process(_delta: float) -> void:
	if not still and not intent_icon.is_empty():
		intent.queue_redraw()

func _text(canvas: Control, value: String, center: Vector2, font_size: int, tint := Style.INK, kind := "number", outline := 6) -> void:
	var font := Style.font(kind)
	var wide := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var point := center + Vector2(-wide * 0.5, font_size * 0.35)
	canvas.draw_string_outline(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.OUTLINE)
	canvas.draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _draw() -> void:
	var active := has_focus() or (targeting and is_hovered())
	var middle := size.x * 0.5
	if active and not disabled:
		draw_style_box(get_theme_stylebox("hover", "QuietButton"), Rect2(-8, -8, size.x + 16, 78))
	if max_hp <= 0 or hp <= 0:
		_text(self, title, Vector2(middle, 12), 15, Style.INK_DIM, "title")
		_text(self, "Defeated", Vector2(middle, 32), 14, Style.INK_DIM, "body")
		return
	_text(self, title, Vector2(middle, 7), 16, Color("#fff3d8") if active else Style.INK, "title")
	var bar := Rect2(14, 23, size.x - 28, BAR_HEIGHT)
	var frame := bar.grow(3)
	draw_rect(frame.grow(1), Color(0, 0, 0, 0.55))
	draw_rect(frame, Color("#8a6a3e"))
	draw_rect(Rect2(frame.position, Vector2(frame.size.x, 1.5)), Color("#e7c383"))
	draw_rect(bar, Color("#1a0d10"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(ghost / max_hp, 0, 1), bar.size.y)), Color("#f0c070"))
	var fill := Style.HP_RED if block == 0 else Color("#4a86b8")
	var width := bar.size.x * clampf(float(hp) / max_hp, 0, 1)
	draw_rect(Rect2(bar.position, Vector2(width, bar.size.y)), fill)
	draw_rect(Rect2(bar.position, Vector2(width, 5)), Color(1, 1, 1, 0.22))
	draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - 4), Vector2(width, 4)), Color(0, 0, 0, 0.22))
	if forecast > 0:
		var left := bar.size.x * clampf(float(hp - forecast) / max_hp, 0, 1)
		draw_rect(Rect2(bar.position + Vector2(left, 0), Vector2(width - left, bar.size.y)), Color("#ffe2a0", 0.85))
	_text(self, "%d / %d" % [hp, max_hp], bar.get_center() + Vector2(0, -0.5), 16)
	if block > 0:
		var badge := Vector2(bar.position.x - 2, bar.get_center().y)
		Icons.shield_badge(self, badge, 40)
		_text(self, str(block), badge + Vector2(0, -1), 17)
	_draw_badges(bar)

## Lays the badges out in rows under the bar, centred, wrapping when they run out of room.
func _badge_centers(bar: Rect2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var per_row := maxi(1, int((size.x + 12.0) / BADGE_STEP))
	var count := badges.size()
	for i in count:
		var row := i / per_row
		var in_row := mini(per_row, count - row * per_row)
		var column := i % per_row
		var x := size.x * 0.5 + (column - (in_row - 1) * 0.5) * BADGE_STEP
		points.append(Vector2(x, bar.end.y + 23 + row * (BADGE_STEP + 2)))
	return points

func _draw_badges(bar: Rect2) -> void:
	badge_spots.clear()
	var points := _badge_centers(bar)
	for i in badges.size():
		var entry: Dictionary = badges[i]
		Badges.badge(self, entry.key, entry.tone, points[i], BADGE, str(entry.get("amount", "")), i == hovered_badge)
		badge_spots.append(Rect2(points[i] - Vector2.ONE * BADGE_STEP * 0.5, Vector2.ONE * BADGE_STEP))

func _badge_at(point: Vector2) -> int:
	for i in badge_spots.size():
		if badge_spots[i].has_point(point):
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := _badge_at(event.position)
		if over != hovered_badge:
			hovered_badge = over
			queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hovered_badge >= 0:
		hovered_badge = -1
		queue_redraw()

## Over a badge, the tooltip explains that one; elsewhere it explains the fighter.
func _get_tooltip(at_position: Vector2) -> String:
	var over := _badge_at(at_position)
	if over >= 0:
		var entry: Dictionary = badges[over]
		return "%s %s\n%s" % [entry.name, entry.get("amount", ""), entry.text]
	return tooltip_text

# The rich tooltip pops with a soft tick when the pointer rests on a fighter.
func _make_custom_tooltip(for_text: String) -> Object:
	var tip: Object = _tooltip_for(for_text)
	if tip != null:
		Sounds.ui("tooltip")
	return tip

func _tooltip_for(for_text: String) -> Object:
	if for_text != tooltip_text:
		for entry in badges:
			if for_text.begins_with(entry.name + " " + str(entry.get("amount", ""))) and for_text.ends_with(entry.text):
				return RichTooltip.build([entry])
	if tip_heading.is_empty() and badges.is_empty():
		return null
	return RichTooltip.build(badges, tip_heading, tip_lines)

func _draw_intent() -> void:
	if intent_icon.is_empty() or hp <= 0:
		return
	var bob := 0.0 if still else sin(Time.get_ticks_msec() * 0.003 + position.x) * 3.0
	var font := Style.font("number")
	var middle := intent.size.x * 0.5
	var value_width := 0.0 if intent_value.is_empty() else font.get_string_size(intent_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x
	var center := Vector2(middle - (value_width * 0.5 if value_width > 0 else 0.0), 42 + bob)
	Icons.intent(intent, intent_icon, center, 54)
	if value_width > 0:
		_text(intent, intent_value, Vector2(center.x + 25 + value_width * 0.5, center.y + 5), 29, Style.INK, "number", 9)
	_text(intent, intent_name, Vector2(middle, 82), 14, Color("#f0d9ab"), "title", 6)
	if not forecast_text.is_empty():
		_text(intent, forecast_text, Vector2(middle, 6), 14, Color("#ffe2a0"), "body", 7)
