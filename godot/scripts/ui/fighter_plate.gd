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
const BAR_HEIGHT := 20.0
const BAR_TOP := 24.0
const HEIGHT := 96.0
const STATUS_ORDER := ["strength", "dexterity", "vulnerable", "weak", "poison", "scorch"]
const HP_FILL := Color("#c8343a")
const HP_SHINE := Color("#f06a5c")
const BLOCK_FILL := Color("#4b7fae")
const BLOCK_SHINE := Color("#8cc1e8")
const CHIP := Color("#f2cf7c")
## The ring colour around each kind of move above an enemy's head.
const INTENT_RING := {"attack": Color("#d9473b"), "heavy": Color("#e8402f"), "defend": Color("#5fa6dc"),
	"buff": Color("#e2b454"), "debuff": Color("#a466d8"), "bomb": Color("#ff8a3d"), "stunned": Color("#9fa8c4"),
	"asleep": Color("#9fb0e8"), "unknown": Color("#9a8f80")}

var title := ""
var hp := 0
var max_hp := 1
var block := 0
## Health and Block to show while blows are still landing, or -1 to show the real ones.
var held_hp := -1
var held_block := -1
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
## The move: an icon key (two joined by "+" for a mixed move), its number and its name.
var intent_icon := ""
var intent_value := ""
var intent_name := ""
## What hovering the move says; the plate's own tooltip when empty.
var intent_tip := ""
var targeting := false
var still := false
## Health shown behind the bar, easing down to the real amount after a hit.
var ghost := 0.0
## How far the plate is knocked aside by a blow; added to its place.
var jolt := Vector2.ZERO
## A bright wash over the bar right after a blow, fading from 1 to 0.
var flash := 0.0
var flash_tint := Color.WHITE
var intent: Control
var drain: Tween
var _struck: Tween

func _ready() -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	intent = Control.new()
	intent.mouse_filter = Control.MOUSE_FILTER_PASS
	intent.tooltip_text = intent_tip if not intent_tip.is_empty() else tooltip_text
	intent.size = Vector2(190, 86)
	intent.draw.connect(_draw_intent)
	add_child(intent)
	for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		change.connect(queue_redraw)
	settle()

## The health the bar shows now.
func shown_hp() -> int:
	return hp if held_hp < 0 else held_hp

## The Block the bar shows now.
func shown_block() -> int:
	return block if held_block < 0 else held_block

## Eases the pale part of the bar down to the health shown.
func settle() -> void:
	if drain != null and drain.is_valid():
		drain.kill()
	var target := float(shown_hp())
	if ghost < target or still:
		ghost = target
	elif ghost > target:
		drain = create_tween()
		drain.tween_interval(0.45)
		drain.tween_method(func(value: float):
			ghost = value
			queue_redraw(), ghost, target, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	queue_redraw()

## A blow lands: the bar flashes, the plate brightens and is knocked aside.
## `soaked` means Block took all of it; `force` runs from 0 to 1; `push` is -1 or 1.
func hit(soaked: bool, force: float, push := 1.0) -> void:
	if _struck != null and _struck.is_valid():
		_struck.kill()
	flash_tint = Color("#a8dcff") if soaked else Color("#fff3ea")
	flash = 1.0
	modulate = Color(1.15, 1.45, 1.9) if soaked else Color(1.7, 1.35, 1.3)
	_struck = create_tween().set_parallel()
	_struck.tween_property(self, "modulate", Color.WHITE, 0.26).set_ease(Tween.EASE_OUT)
	_struck.tween_method(func(value: float):
		flash = value
		queue_redraw(), 1.0, 0.0, 0.32)
	if still:
		return
	var reach := (3.0 if soaked else 5.0 + 9.0 * clampf(force, 0.0, 1.0)) * push
	_struck.tween_method(func(t: float):
		jolt = Vector2(cos(t * 17.0) * reach * (1.0 - t) * (1.0 - t), -absf(sin(t * 17.0)) * 2.0 * (1.0 - t)),
		0.0, 1.0, 0.36)
	_struck.chain().tween_callback(func(): jolt = Vector2.ZERO)

## Places the plate under a figure's feet and its move above the head.
func place(foot: Vector2, head: Vector2, wide: float, ceiling: float) -> void:
	var per_row := maxi(1, int((wide + 12.0) / BADGE_STEP))
	var rows := ceili(float(badges.size()) / per_row)
	size = Vector2(wide, maxf(HEIGHT, 52.0 + rows * (BADGE_STEP + 2.0)))
	position = Vector2(foot.x - wide * 0.5, foot.y + 3.0) + jolt
	if intent != null:
		var top := maxf(ceiling, head.y - intent.size.y - 2.0)
		intent.position = Vector2(head.x - intent.size.x * 0.5, top) - position + jolt

func _process(_delta: float) -> void:
	if not still and not intent_icon.is_empty():
		intent.queue_redraw()
	if forecast > 0 and not still:
		queue_redraw()

func _text(canvas: Control, value: String, center: Vector2, font_size: int, tint := Style.INK, kind := "number", outline := 6) -> void:
	var font := Style.font(kind)
	var wide := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var point := center + Vector2(-wide * 0.5, font_size * 0.35)
	canvas.draw_string_outline(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Style.OUTLINE)
	canvas.draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)

func _bar_rect() -> Rect2:
	return Rect2(16, BAR_TOP, size.x - 30, BAR_HEIGHT)

func _draw() -> void:
	var active := has_focus() or (targeting and is_hovered())
	var middle := size.x * 0.5
	var life := shown_hp()
	if active and not disabled:
		draw_style_box(get_theme_stylebox("hover", "QuietButton"), Rect2(-8, -8, size.x + 16, 82))
	if max_hp <= 0 or life <= 0:
		_text(self, title, Vector2(middle, 12), 15, Style.INK_DIM, "title")
		_text(self, "Defeated", Vector2(middle, 32), 14, Style.INK_DIM, "body")
		return
	_text(self, title, Vector2(middle, 8), 16, Color("#fff3d8") if active else Style.INK, "title")
	var guard := shown_block()
	var bar := _bar_rect()
	_draw_frame(bar)
	var ghost_width := bar.size.x * clampf(ghost / max_hp, 0, 1)
	var width := bar.size.x * clampf(float(life) / max_hp, 0, 1)
	if ghost_width > width:
		var chip := Rect2(bar.position + Vector2(width, 0), Vector2(ghost_width - width, bar.size.y))
		draw_rect(chip, CHIP.lerp(flash_tint, flash))
		draw_rect(Rect2(chip.position, Vector2(chip.size.x, 3)), Color(1, 1, 1, 0.3))
	var fill := HP_FILL if guard == 0 else BLOCK_FILL
	var shine := HP_SHINE if guard == 0 else BLOCK_SHINE
	if width > 0:
		draw_rect(Rect2(bar.position, Vector2(width, bar.size.y)), fill)
		draw_rect(Rect2(bar.position, Vector2(width, bar.size.y * 0.42)), Color(shine, 0.55))
		draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - 4), Vector2(width, 4)), Color(0, 0, 0, 0.28))
		draw_rect(Rect2(bar.position + Vector2(width - 1.5, 0), Vector2(1.5, bar.size.y)), Color(1, 1, 1, 0.35))
	if forecast > 0:
		var left := bar.size.x * clampf(float(life - forecast) / max_hp, 0, 1)
		var glow := 0.7 if still else 0.6 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
		draw_rect(Rect2(bar.position + Vector2(left, 0), Vector2(width - left, bar.size.y)), Color("#ffe2a0", glow))
	if flash > 0.0:
		draw_rect(bar, Color(flash_tint, flash * 0.45))
	# A notch every 10 health helps judge a long bar at a glance.
	if max_hp >= 20:
		var step := 10.0 if max_hp <= 120 else 25.0
		var mark := step
		while mark < max_hp:
			var x := bar.position.x + bar.size.x * mark / max_hp
			draw_line(Vector2(x, bar.position.y + 1), Vector2(x, bar.position.y + 5), Color(0, 0, 0, 0.35), 1.0)
			mark += step
	var nudge := 10.0 if guard > 0 else 0.0
	_text(self, "%d / %d" % [life, max_hp], bar.get_center() + Vector2(nudge, -0.5), 17, Color.WHITE, "number", 7)
	if guard > 0:
		_draw_guard(Vector2(bar.position.x - 1, bar.get_center().y), guard)
	_draw_badges(bar)

## A dark bronze frame with a lit top edge around the bar's trough.
func _draw_frame(bar: Rect2) -> void:
	var frame := bar.grow(3)
	draw_rect(frame.grow(2), Color(0, 0, 0, 0.6))
	draw_rect(frame, Color("#3b2818"))
	draw_rect(Rect2(frame.position, Vector2(frame.size.x, 1.5)), Color("#d7ad6a"))
	draw_rect(Rect2(frame.position + Vector2(0, frame.size.y - 1.5), Vector2(frame.size.x, 1.5)), Color("#1a0f08"))
	draw_rect(bar, Color("#170a0c"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x, 4)), Color(0, 0, 0, 0.35))

## The shield on the bar's left end with the Block amount on it.
func _draw_guard(center: Vector2, amount: int) -> void:
	draw_circle(center + Vector2(0, 1), 23, Color(0.36, 0.65, 0.92, 0.18 + 0.4 * flash))
	Icons.defend(self, center + Vector2(0, 2), 50, Color("#3f7fb8"))
	Icons.defend(self, center + Vector2(0, 1), 40, Color("#6fb0e2"))
	_text(self, str(amount), center + Vector2(0, -1), 19 if amount < 100 else 15, Color.WHITE, "number", 7)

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
		points.append(Vector2(x, bar.end.y + 25 + row * (BADGE_STEP + 2)))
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

## The move above the head: a ringed medallion with the icon, the number large beside it.
func _draw_intent() -> void:
	if intent_icon.is_empty() or shown_hp() <= 0:
		return
	var bob := 0.0 if still else sin(Time.get_ticks_msec() * 0.0032 + position.x * 0.01) * 3.5
	var font := Style.font("number")
	var middle := intent.size.x * 0.5
	var parts := intent_value.split("×")
	var big := parts[0].strip_edges()
	var small := "" if parts.size() < 2 else "×" + parts[1].strip_edges()
	var big_width := 0.0 if big.is_empty() else font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var small_width := 0.0 if small.is_empty() else font.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 3.0
	var value_width := big_width + small_width
	var radius := 25.0
	var center := Vector2(middle - (value_width + 6.0) * 0.5 if value_width > 0 else middle, 50 + bob)
	var kinds := intent_icon.split("+")
	var ring: Color = INTENT_RING.get(kinds[0], INTENT_RING.unknown)
	for step in 3:
		intent.draw_circle(center, radius + 9.0 - step * 3.0, Color(ring, 0.07 + step * 0.05))
	intent.draw_circle(center + Vector2(0, 2), radius + 2.0, Color(0, 0, 0, 0.55))
	intent.draw_circle(center, radius + 1.5, Icons.LINE)
	intent.draw_circle(center, radius, ring.darkened(0.6))
	intent.draw_arc(center, radius - 1.5, 0, TAU, 40, ring, 3.0, true)
	intent.draw_arc(center, radius - 1.5, PI * 1.1, PI * 1.9, 20, ring.lightened(0.45), 2.0, true)
	if kinds.size() > 1:
		Icons.intent(intent, kinds[0], center + Vector2(-4, -3), 40)
		var corner := center + Vector2(radius * 0.62, radius * 0.62)
		var second: Color = INTENT_RING.get(kinds[1], ring)
		intent.draw_circle(corner, 12.5, Icons.LINE)
		intent.draw_circle(corner, 11.0, second.darkened(0.5))
		Icons.intent(intent, kinds[1], corner, 24)
	else:
		Icons.intent(intent, kinds[0], center, 44)
	if not big.is_empty():
		var tint := Color("#ffe9dc") if kinds[0] in ["attack", "heavy"] else Style.INK
		var point := Vector2(center.x + radius + 6.0, center.y + 12)
		intent.draw_string_outline(font, point, big, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, Style.OUTLINE)
		intent.draw_string(font, point, big, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, tint)
		if not small.is_empty():
			var after := point + Vector2(big_width + 3.0, 0)
			intent.draw_string_outline(font, after, small, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Style.OUTLINE)
			intent.draw_string(font, after, small, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, tint.darkened(0.08))
	if not forecast_text.is_empty():
		_text(intent, forecast_text, Vector2(middle, 8), 14, Color("#ffe2a0"), "body", 7)
