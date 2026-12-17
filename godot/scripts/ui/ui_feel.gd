extends Node
## Gives every plain button in the game the same quick response: it swells a
## little under the pointer and dips when pressed, scaled about its center so
## nothing around it moves. A press that sounds nothing of its own gets the soft
## button click, and the pointer arriving gets a quiet tick.
##
## Runs as an autoload and adopts each Button as it enters the tree. Buttons
## that draw and animate themselves (cards, route rooms, fighter plates, icon
## buttons) have scripts of their own and are left alone, as are option, menu
## and check buttons. Set the meta "no_feel" on a button to leave it out too.
## With reduced motion on, buttons keep their size and only the theme's light
## and sink show the change.
##
## Tooltips, plain and rich alike, fade in rather than snap on.

const Settings = preload("res://scripts/game_settings.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")

const HOVER_SCALE := 1.04
const PRESS_SCALE := 0.965
# A wide button grows no more than this many pixels on each side.
const MAX_GROWTH := 7.0
const HOVER_TIME := 0.09
const LEAVE_TIME := 0.12
const PRESS_TIME := 0.05
const RELEASE_TIME := 0.16
const HOVER_SOUND := "card_hover"
const PRESS_SOUND := "button"
const TOOLTIP_FADE := 0.14
# Sweeping the pointer down a menu ticks once per button, not in a burst.
const HOVER_SOUND_GAP_MS := 70

var still := false
var settings_path: String = Settings.DEFAULT_PATH
var _last_hover_sound := -100000
# Buttons pushed down and not yet settled, and those whose press went through,
# by instance id. A press emitted by code alone is not counted.
var _armed := {}
var _fired := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	still = Settings.load_from(settings_path).reduced_motion
	get_tree().node_added.connect(_adopt)
	for node in get_tree().root.find_children("*", "", true, false):
		_adopt(node)

# Plain buttons only; anything with its own script handles its own feel.
static func applies_to(node: Node) -> bool:
	return node is Button and node.get_class() == "Button" and node.get_script() == null \
		and not node.has_meta("no_feel")

func _adopt(node: Node) -> void:
	# Any settings dialog keeps the motion setting current.
	if node.has_signal("settings_changed") and not node.is_connected("settings_changed", _settings_changed):
		node.connect("settings_changed", _settings_changed)
	if _is_tooltip(node):
		for child in node.get_children():
			_fade_in(child)
	elif node is Control and _is_tooltip(node.get_parent()):
		_fade_in(node)
	if not applies_to(node) or node.has_meta("_feel"):
		return
	var button := node as Button
	button.set_meta("_feel", true)
	if button.pivot_offset == Vector2.ZERO:
		button.pivot_offset_ratio = Vector2(0.5, 0.5)
	button.mouse_entered.connect(_entered.bind(button))
	button.mouse_exited.connect(_settle.bind(button, LEAVE_TIME))
	button.button_down.connect(_down.bind(button))
	button.button_up.connect(_up.bind(button))
	var id := button.get_instance_id()
	button.pressed.connect(func():
		if _armed.has(id):
			_fired[id] = true)
	button.visibility_changed.connect(_reset.bind(button))
	button.tree_exiting.connect(_reset.bind(button))

static func _is_tooltip(node: Node) -> bool:
	return node is PopupPanel and node.theme_type_variation == &"TooltipPanel"

func _fade_in(content: Node) -> void:
	if not content is Control or content.has_meta("_feel_faded"):
		return
	content.set_meta("_feel_faded", true)
	content.modulate.a = 0.0
	var tween := content.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	tween.tween_property(content, "modulate:a", 1.0, TOOLTIP_FADE * (0.5 if still else 1.0)).set_ease(Tween.EASE_OUT)

func _settings_changed(changed: Dictionary) -> void:
	still = bool(changed.get("reduced_motion", still))

func _entered(button: Button) -> void:
	if button.disabled:
		return
	_settle(button, HOVER_TIME)
	var now := Time.get_ticks_msec()
	if now - _last_hover_sound >= HOVER_SOUND_GAP_MS:
		_last_hover_sound = now
		Sounds.ui(HOVER_SOUND)

func _down(button: Button) -> void:
	button.set_meta("_feel_down", true)
	_armed[button.get_instance_id()] = true
	_fired.erase(button.get_instance_id())
	# What has sounded so far, to tell afterwards whether the press sounded.
	button.set_meta("_feel_heard", Sounds.heard.duplicate())
	_settle(button, PRESS_TIME)

func _up(button: Button) -> void:
	button.set_meta("_feel_down", false)
	_settle(button, RELEASE_TIME, true)
	_click_if_silent(button)

# The press handlers run when the button is let go. If none of them played a
# sound by the next frame, the plain click plays, so no press goes unheard and
# none sounds twice.
func _click_if_silent(button: Button) -> void:
	var id := button.get_instance_id()
	var before: Array = button.get_meta("_feel_heard", [])
	await get_tree().process_frame
	if _fired.get(id, false) and Sounds.heard == before:
		Sounds.ui(PRESS_SOUND)
	_armed.erase(id)
	_fired.erase(id)

func scale_for(button: Button) -> float:
	if still or button.disabled or not button.is_visible_in_tree():
		return 1.0
	if button.get_meta("_feel_down", false):
		return PRESS_SCALE
	if button.is_hovered():
		var width := maxf(button.size.x, 1.0)
		return minf(HOVER_SCALE, 1.0 + MAX_GROWTH * 2.0 / width)
	return 1.0

func _settle(button: Button, time: float, spring := false) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree():
		return
	var target := Vector2.ONE * scale_for(button)
	var running: Tween = button.get_meta("_feel_tween") if button.has_meta("_feel_tween") else null
	if running != null and running.is_valid():
		running.kill()
	if button.scale.is_equal_approx(target):
		return
	if still:
		button.scale = target
		return
	var tween := button.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_BACK if spring else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target, time)
	button.set_meta("_feel_tween", tween)

func _reset(button: Button) -> void:
	if not is_instance_valid(button):
		return
	var running: Tween = button.get_meta("_feel_tween") if button.has_meta("_feel_tween") else null
	if running != null and running.is_valid():
		running.kill()
	button.set_meta("_feel_down", false)
	if button.has_meta("_feel"):
		button.scale = Vector2.ONE
