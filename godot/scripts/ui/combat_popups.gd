extends Control
## Floating combat numbers. Each number pops over the fighter it happened to:
## it grows past full size, settles, then drifts up and fades. Damage is white
## with a red rim, damage soaked by Block is steel blue behind a shield, healing
## is green and statuses show their badge beside the amount. With Reduce motion
## on, numbers appear in place and fade quickly instead.

const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")
const Badges = preload("res://scripts/ui/status_badges.gd")

## Fill, inner rim and outer rim for each kind of number.
const LOOKS := {
	"damage": [Color("#fff7ef"), Color("#c8232c"), Color("#1c0507")],
	"blocked": [Color("#e4ecf5"), Color("#47719a"), Color("#0b1520")],
	"block": [Color("#e2f2ff"), Color("#2f73ad"), Color("#08131f")],
	"heal": [Color("#d9ffd2"), Color("#2b8c3c"), Color("#06160a")],
	"poison": [Color("#e6ffcf"), Color("#4c9a2c"), Color("#0b1806")],
	"scorch": [Color("#fff0c9"), Color("#d0601c"), Color("#1d0c03")],
	"buff": [Color("#fff4d6"), Color("#b98422"), Color("#1a1105")],
	"debuff": [Color("#ffe9f2"), Color("#9c3a8c"), Color("#170612")],
}
## How long a number lives, with and without Reduce motion.
const LIFE := 1.05
const STILL_LIFE := 0.6
## Numbers that land on the same fighter close together step aside so each one reads.
const CROWD_TIME := 0.6

var reduce_motion := false
var _recent := {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 30

## Shows one number at `at`. `kind` is a key of LOOKS or "status"; `text` is what
## is written; `key` names the status badge or "shield" for the Block glyph.
## `crowd` groups numbers that should step aside from each other, usually one per fighter.
func pop(at: Vector2, kind: String, text: String, size_hint := 1.0, key := "", tone := "", crowd := "") -> Control:
	var number := Number.new()
	number.kind = kind
	number.text = text
	number.key = key
	number.tone = tone
	number.font_size = int(round(52.0 * size_hint))
	number.position = at + _step_aside(crowd)
	add_child(number)
	_animate(number)
	return number

func _step_aside(crowd: String) -> Vector2:
	if crowd.is_empty():
		return Vector2.ZERO
	var now := Time.get_ticks_msec() / 1000.0
	var entry: Dictionary = _recent.get(crowd, {"at": -10.0, "count": 0})
	var count: int = entry.count + 1 if now - float(entry.at) < CROWD_TIME else 0
	_recent[crowd] = {"at": now, "count": count}
	if count == 0:
		return Vector2.ZERO
	if reduce_motion:
		# Numbers stay put, so stack them upward instead.
		return Vector2(0.0, -40.0 * count)
	# Alternate sides, a little further out each time; earlier numbers are already rising.
	var side := 1.0 if count % 2 == 1 else -1.0
	return Vector2(side * (44.0 + 16.0 * floorf((count - 1) / 2.0)), 10.0 * count)

func _animate(number: Control) -> void:
	var tween := number.create_tween()
	if reduce_motion:
		number.modulate.a = 0.0
		tween.tween_property(number, "modulate:a", 1.0, 0.06)
		tween.tween_interval(STILL_LIFE - 0.26)
		tween.tween_property(number, "modulate:a", 0.0, 0.2)
		tween.tween_callback(number.queue_free)
		return
	var drift := Vector2(randf_range(-10.0, 10.0), -64.0)
	number.scale = Vector2.ONE * 0.35
	tween.set_parallel()
	tween.tween_property(number, "scale", Vector2.ONE * 1.3, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(number, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_delay(0.09)
	tween.tween_property(number, "position", number.position + drift, LIFE - 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.12)
	tween.tween_property(number, "modulate:a", 0.0, 0.32).set_delay(LIFE - 0.32)
	tween.chain().tween_callback(number.queue_free)

## One floating number, drawn around its own origin so it scales from the middle.
class Number extends Control:
	var kind := "damage"
	var text := ""
	var key := ""
	var tone := ""
	var font_size := 46

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var look: Array = LOOKS.get(kind if kind != "status" else (tone if LOOKS.has(tone) else "buff"), LOOKS.damage)
		var font := Style.font("number")
		var glyph := 0.0
		if key == "shield":
			glyph = font_size * 0.86
		elif not key.is_empty():
			glyph = font_size * 1.35
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var left := -(wide + glyph) * 0.5
		if key == "shield":
			Icons.defend(self, Vector2(left + glyph * 0.42, -font_size * 0.02), glyph * 1.15, look[1].lightened(0.25))
		elif not key.is_empty():
			Badges.badge(self, key, tone if tone in Badges.RIM else "buff", Vector2(left + glyph * 0.4, -font_size * 0.04), glyph * 0.8)
		var point := Vector2(left + glyph, font_size * 0.36)
		var outer := maxi(8, int(font_size * 0.36))
		var inner := maxi(5, int(font_size * 0.2))
		draw_string_outline(font, point + Vector2(0, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outer, Color(0, 0, 0, 0.45))
		draw_string_outline(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outer, look[2])
		draw_string_outline(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, inner, look[1])
		draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, look[0])
