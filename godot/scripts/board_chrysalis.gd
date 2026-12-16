extends BoardPiece
## The Mothbinder's Chrysalis: a painted twisted branch with three silk threads. Each wrapped
## card hangs from a thread as a cocoon whose colour follows the form it would hatch into
## now (fresh, Quick, Heavy, Ghost), and a stolen dream hangs as a dark cocoon veined with
## stolen light. A spool in the corner counts Silk, and the next free thread glows while a
## wrap is ready. With Broad Loom a fourth thread is spun from the tip of the branch, and its
## cocoon hangs a little lower, tucked behind the third.
##
## Effects: a cocoon spins in and is wound in silk on a wrap (from the enemy's side for a
## Net), cocoons swell when they age at the start of a turn (and cross-fade to their new
## colour), and a hatch splits the cocoon open with a moth and a burst of dust.
## The art is rendered by art/blender/board_chrysalis.py.

const Style = preload("res://scripts/slice/slice_style.gd")
const STOLEN_DREAM := "stolenDream"
const SLOTS := 3
## Where each thread ends, in panel pixels: the cocoons hang from these points.
const SPOTS := [Vector2(50, 50), Vector2(116, 50), Vector2(182, 50)]
## Broad Loom's fourth thread: spun from the tip of the branch, ending lower than the painted three.
const EXTRA_ROOT := Vector2(212, 25)
const EXTRA_SPOT := Vector2(211, 60)
## A cocoon picture is drawn in this box, its top centre on the thread's end.
const BOX := Vector2(64, 96)
## How far above the thread's end the box starts, so the picture's own thread overlaps the knot.
const LIFT := 8.0
const SILK_AT := Vector2(19, 150)
const FILES := {"fresh": "chrysalis_fresh.png", "quick": "chrysalis_quick.png", "heavy": "chrysalis_heavy.png",
	"ghost": "chrysalis_ghost.png", "dream": "chrysalis_dream.png"}
## The colour of each form's light, for glows, dust and rings.
const TINTS := {"fresh": Color("#f3ead8"), "quick": Color("#c8f070"), "heavy": Color("#ffb848"),
	"ghost": Color("#a8b8ff"), "dream": Color("#ff5a9a")}
const AURA_STRENGTH := {"quick": 0.28, "heavy": 0.34, "ghost": 0.5}
const SILK_COLOR := Color("#efe4ff")
const READY_COLOR := Color("#d8c0ff")
const FORM_NAMES := {"fresh": "wrapped this turn", "quick": "Quick", "heavy": "Heavy", "ghost": "Ghost"}
const FORM_HELP := {"fresh": "Wrapped this turn: it can hatch next turn, as Quick.",
	"quick": "Quick: costs 1 less this fight. Waits 1 more turn to turn Heavy.",
	"heavy": "Heavy: 50% more damage and Block this fight. Waits 1 more turn to turn Ghost.",
	"ghost": "Ghost: plays twice, then exhausts. Hatches by itself at the start of the turn."}

## uid -> the Control that hangs a cocoon (it sways from the thread); its child "Body" is the picture.
var cocoons := {}
## uid -> the picture key shown for that cocoon.
var keys := {}
## uid -> its spot index.
var spots := {}
## uid -> {point, key} for cocoons that left the branch, so a hatch can split them where they hung.
var gone := {}
## uids whose form changed since the last command, so the turn-start swell can mark them.
var changed := {}
## How many threads the Chrysalis has in this fight (3, or 4 with Broad Loom).
var slot_count := SLOTS
var extra_thread: Line2D
var silk_icon: TextureRect
var silk_label: Label
var ready_glow: TextureRect
var _ready_tween: Tween
var _ready_spot := -1
var _last_wrapped := -1
var _built := false

func _build() -> void:
	art.texture = texture("chrysalis_branch.png")
	extra_thread = Line2D.new()
	extra_thread.points = PackedVector2Array([EXTRA_ROOT, EXTRA_ROOT.lerp(EXTRA_SPOT, 0.5) + Vector2(-1.5, 0), EXTRA_SPOT])
	extra_thread.width = 2.0
	extra_thread.default_color = Color(SILK_COLOR, 0.9)
	extra_thread.antialiased = true
	extra_thread.visible = false
	overlay.add_child(extra_thread)
	ready_glow = TextureRect.new()
	ready_glow.texture = BoardPiece._radial_texture()
	ready_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ready_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ready_glow.size = Vector2(22, 22)
	ready_glow.pivot_offset = ready_glow.size * 0.5
	ready_glow.modulate = Color(READY_COLOR, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ready_glow.material = add
	overlay.add_child(ready_glow)
	silk_icon = token("chrysalis_silk.png", SILK_AT, 34)
	silk_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	silk_icon.tooltip_text = "Silk: each Silk pays for one more wrap this turn, with no Energy."
	silk_label = Label.new()
	silk_label.label_settings = Style.settings("number", 19, Color("#f3e6ff"), 6)
	silk_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silk_label.position = SILK_AT + Vector2(16, -14)
	silk_label.size = Vector2(40, 28)
	silk_label.pivot_offset = Vector2(8, 14)
	overlay.add_child(silk_label)

func show_state(current: Dictionary) -> void:
	var chrysalis: Dictionary = current.get("chrysalis", {})
	var slots: Array = chrysalis.get("slots", [])
	slot_count = clampi(int(chrysalis.get("size", SLOTS)), SLOTS, SLOTS + 1)
	extra_thread.visible = slot_count > SLOTS
	var seen := {}
	for index in range(mini(slots.size(), slot_count)):
		var slot: Dictionary = slots[index]
		var uid: int = int(slot.uid)
		seen[uid] = true
		var key := cocoon_key(slot)
		if not cocoons.has(uid):
			_hang(uid, key, index)
		else:
			if spots[uid] != index:
				_slide(uid, index)
			if keys[uid] != key:
				_recolour(uid, key)
		_describe(uid, slot)
		_light(uid, slot)
	for uid in cocoons.keys():
		if not seen.has(uid):
			var holder: Control = cocoons[uid]
			gone[uid] = {"point": holder.position + Vector2(BOX.x * 0.5, BOX.y * 0.5), "key": keys[uid]}
			holder.queue_free()
			cocoons.erase(uid)
			keys.erase(uid)
			spots.erase(uid)
	if gone.size() > 12:
		gone.erase(gone.keys()[0])
	var silk := int(chrysalis.get("silk", 0))
	silk_label.text = "%d" % silk
	silk_icon.modulate = Color(1, 1, 1, 1.0 if silk > 0 else 0.45)
	silk_label.modulate = Color(1, 1, 1, 1.0 if silk > 0 else 0.55)
	var waiting: bool = chrysalis.get("can_wrap", false) and current.get("result") == null and slots.size() < slot_count
	_show_ready(slots.size() if waiting else -1)
	_built = true

## The picture for a slot: a stolen dream is always the dark cocoon; a card wrapped this turn is
## fresh silk; after that it shows the form it would hatch into now.
static func cocoon_key(slot: Dictionary) -> String:
	if str(slot.get("card", "")) == STOLEN_DREAM:
		return "dream"
	if int(slot.get("age", 0)) <= 0:
		return "fresh"
	return str(slot.get("form", "quick"))

## Where a thread ends: one of the three painted threads, or Broad Loom's fourth.
static func spot_of(index: int) -> Vector2:
	return SPOTS[index] if index < SPOTS.size() else EXTRA_SPOT

static func top_of(index: int) -> Vector2:
	return spot_of(index) - Vector2(BOX.x * 0.5, LIFT)

## The centre of a cocoon's body at a spot, for effects.
static func centre_of(index: int) -> Vector2:
	return top_of(index) + Vector2(BOX.x * 0.5, BOX.y * 0.47)

func _hang(uid: int, key: String, index: int) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.size = BOX
	holder.position = top_of(index)
	holder.pivot_offset = Vector2(BOX.x * 0.5, 0)
	var aura := TextureRect.new()
	aura.name = "Aura"
	aura.texture = BoardPiece._radial_texture()
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	aura.size = Vector2(BOX.x * 1.15, BOX.y * 0.95)
	aura.position = Vector2(BOX.x * 0.5, BOX.y * 0.47) - aura.size * 0.5
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aura.material = add
	holder.add_child(aura)
	var body := TextureRect.new()
	body.name = "Body"
	body.texture = texture(FILES[key])
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.size = BOX
	body.pivot_offset = Vector2(BOX.x * 0.5, 0)
	holder.add_child(body)
	overlay.add_child(holder)
	_tuck(holder, index)
	cocoons[uid] = holder
	keys[uid] = key
	spots[uid] = index
	_sway(holder, index)

## The fourth cocoon hangs behind the third, where their edges meet.
func _tuck(holder: Control, index: int) -> void:
	if index >= SPOTS.size():
		overlay.move_child(holder, extra_thread.get_index() + 1)

## A slow sway from the thread, each spot a little out of step.
func _sway(holder: Control, index: int) -> void:
	if still:
		return
	var tween := holder.create_tween().set_loops()
	var swing := 0.035 + 0.01 * index
	tween.tween_interval(0.3 * index)
	tween.tween_property(holder, "rotation", swing, 1.7 + 0.2 * index).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(holder, "rotation", -swing, 1.7 + 0.2 * index).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _slide(uid: int, index: int) -> void:
	var holder: Control = cocoons[uid]
	spots[uid] = index
	_tuck(holder, index)
	if still or not _built:
		holder.position = top_of(index)
		return
	var tween := holder.create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(holder, "position", top_of(index), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Changes a cocoon's picture, fading the old one out over the new.
func _recolour(uid: int, key: String) -> void:
	var holder: Control = cocoons[uid]
	var body: TextureRect = holder.get_node("Body")
	var old := body.texture
	body.texture = texture(FILES[key])
	keys[uid] = key
	changed[uid] = key
	if still or old == null:
		return
	var fading := TextureRect.new()
	fading.texture = old
	fading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fading.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fading.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fading.size = BOX
	holder.add_child(fading)
	var tween := fading.create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(fading, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(fading.queue_free)

## A soft light behind a cocoon in the colour of the form it would hatch into now; a fresh
## cocoon has none. A stolen dream is lit by its form too, since its shell stays dark.
func _light(uid: int, slot: Dictionary) -> void:
	var aura: TextureRect = cocoons[uid].get_node("Aura")
	var age := int(slot.get("age", 0))
	if age <= 0:
		aura.modulate = Color(1, 1, 1, 0)
		return
	var form := str(slot.get("form", "quick"))
	aura.modulate = Color(TINTS.get(form, TINTS.quick), AURA_STRENGTH.get(form, 0.3))

func _describe(uid: int, slot: Dictionary) -> void:
	var holder: Control = cocoons[uid]
	var key := cocoon_key(slot)
	if key == "dream":
		var form := "fresh" if int(slot.get("age", 0)) <= 0 else str(slot.get("form", "quick"))
		holder.tooltip_text = "Stolen Dream (%d damage) · %s\n%s" % [int(slot.get("dream", 0)), FORM_NAMES[form], FORM_HELP[form]]
	else:
		holder.tooltip_text = "%s · %s\n%s" % [str(slot.get("name", "")), FORM_NAMES[key], FORM_HELP[key]]

## Lights the knot of the next free thread while a wrap is ready.
func _show_ready(spot: int) -> void:
	if spot == _ready_spot:
		return
	_ready_spot = spot
	if _ready_tween != null and _ready_tween.is_valid():
		_ready_tween.kill()
	if spot < 0:
		ready_glow.modulate.a = 0.0
		return
	ready_glow.position = spot_of(spot) - ready_glow.size * 0.5 + Vector2(0, 1)
	if still:
		ready_glow.modulate.a = 0.4
		return
	_ready_tween = ready_glow.create_tween().set_loops()
	_ready_tween.tween_property(ready_glow, "modulate:a", 0.55, 1.0).from(0.15).set_trans(Tween.TRANS_SINE)
	_ready_tween.tween_property(ready_glow, "modulate:a", 0.15, 1.0).set_trans(Tween.TRANS_SINE)

func play_event(event: Dictionary, current: Dictionary, index: int) -> bool:
	var delay := 0.14 * index
	match str(event.get("kind", "")):
		"chrysalis_wrap":
			_wrap_in(int(event.get("uid", -1)), delay)
			return true
		"chrysalis_net":
			_netted(delay)
			return true
		"chrysalis_hatch":
			_split(int(event.get("uid", -1)), str(event.get("form", "quick")), delay)
			return true
		"chrysalis_silk":
			_silk_gained(delay)
			return true
		"chrysalis_age":
			return _swell(delay)
		"turn":
			return _swell(delay)
		"chrysalis_mod":
			glow(SILK_COLOR, 0.8, delay, 0.5)
			return true
	return false

## A new cocoon spins in from the hand (or from the enemy for a stolen dream) and is wound in silk.
func _wrap_in(uid: int, delay: float) -> void:
	_last_wrapped = uid
	if not cocoons.has(uid):
		return
	var holder: Control = cocoons[uid]
	var body: TextureRect = holder.get_node("Body")
	var index: int = spots[uid]
	var dream: bool = keys[uid] == "dream"
	var centre := centre_of(index)
	ring(TINTS[keys[uid]], centre, 34.0, 0.55, delay + 0.3, 2.5)
	if still:
		flash(SILK_COLOR * 0.25, 0.4, delay)
		return
	var goal := holder.position
	var from := Vector2(size.x + 30, 70) if dream else Vector2(size.x * 0.5, size.y + 40)
	holder.position = from - Vector2(BOX.x * 0.5, BOX.y * 0.3)
	body.scale = Vector2(0.25, 0.25)
	body.rotation = -TAU * (1.0 if dream else 1.5)
	body.pivot_offset = BOX * 0.5
	holder.modulate.a = 0.0
	var tween := holder.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(holder, "modulate:a", 1.0, 0.12)
	tween.parallel().tween_property(holder, "position", goal, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(body, "rotation", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(body, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): body.pivot_offset = Vector2(BOX.x * 0.5, 0))
	var wrap := SilkWrap.new()
	wrap.color = Color("#ff9ac8") if dream else SILK_COLOR
	wrap.size = Vector2(BOX.x * 0.5, BOX.y * 0.5)
	wrap.position = centre - wrap.size * 0.5
	fx.add_child(wrap)
	var winding := wrap.create_tween()
	winding.tween_interval(delay + 0.3)
	winding.tween_property(wrap, "progress", 1.0, 0.5).from(0.0).set_trans(Tween.TRANS_SINE)
	winding.tween_property(wrap, "modulate:a", 0.0, 0.35)
	winding.tween_callback(wrap.queue_free)
	burst(SILK_COLOR, centre, 14, 70.0, delay + 0.45, 180.0, Vector2.UP, 0.6)

## A Net: the dream's cocoon pulls the attack in, with a dark ring and a spray of stolen light.
func _netted(delay: float) -> void:
	var point := Vector2(size.x - 20, 80)
	if cocoons.has(_last_wrapped):
		point = centre_of(spots[_last_wrapped])
	ring(Color("#7a2a9a"), point, 46.0, 0.7, delay + 0.2, 5.0)
	ring(TINTS.dream, point, 30.0, 0.55, delay + 0.35, 2.0)
	glow(Color("#9a3ab8"), 0.9, delay + 0.15, 0.6)
	burst(TINTS.dream, point, 12, 110.0, delay + 0.35, 70.0, Vector2.LEFT, 0.55)

## A cocoon splits in two, a moth climbs out and flutters up, and dust bursts in the form's colour.
func _split(uid: int, form: String, delay: float) -> void:
	var info: Dictionary = gone.get(uid, {})
	if info.is_empty():
		return
	gone.erase(uid)
	var key: String = info.key
	var tint: Color = TINTS.get(form, TINTS.quick) if key != "dream" else TINTS.dream
	var point: Vector2 = info.point
	ring(tint, point, 40.0, 0.6, delay + 0.1, 3.0)
	glow(tint, 0.8, delay, 0.65)
	if still:
		return
	var picture := texture(FILES["dream" if key == "dream" else (form if FILES.has(form) else key)])
	if picture != null:
		var width := float(picture.get_width())
		var height := float(picture.get_height())
		for side in [-1, 1]:
			var half := AtlasTexture.new()
			half.atlas = picture
			half.region = Rect2(0 if side < 0 else width * 0.5, 0, width * 0.5, height)
			var piece := TextureRect.new()
			piece.texture = half
			piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
			piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			piece.size = Vector2(BOX.x * 0.5, BOX.y)
			piece.position = point - Vector2(BOX.x * 0.5, BOX.y * 0.5) + Vector2(0 if side < 0 else BOX.x * 0.5, 0)
			piece.pivot_offset = Vector2(BOX.x * 0.5 if side < 0 else 0.0, BOX.y * 0.15)
			fx.add_child(piece)
			var tween := piece.create_tween()
			tween.tween_interval(delay)
			tween.tween_property(piece, "position:x", piece.position.x + 14 * side, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(piece, "position:y", piece.position.y + 16, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(piece, "rotation", 0.55 * side, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(piece, "modulate:a", 0.0, 0.6).set_delay(0.15)
			tween.tween_callback(piece.queue_free)
	burst(tint, point, 22, 130.0, delay + 0.08, 180.0, Vector2.UP, 0.8)
	burst(Color("#fff6e0"), point, 8, 70.0, delay + 0.14, 120.0, Vector2.UP, 0.9)
	var moth := TextureRect.new()
	moth.texture = texture("chrysalis_moth.png")
	moth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	moth.size = Vector2(40, 40)
	moth.pivot_offset = moth.size * 0.5
	moth.position = point - moth.size * 0.5
	moth.scale = Vector2(0.2, 0.2)
	moth.modulate = Color(tint.lerp(Color.WHITE, 0.6), 0.0)
	fx.add_child(moth)
	var drift := 1.0 if point.x < size.x * 0.6 else -1.0
	var goal := Vector2(clampf(point.x + 34 * drift, 20, size.x - 20), maxf(point.y - 58, 22)) - moth.size * 0.5
	var flight := moth.create_tween()
	flight.tween_interval(delay + 0.05)
	flight.tween_property(moth, "modulate:a", 1.0, 0.12)
	flight.parallel().tween_property(moth, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flight.parallel().tween_property(moth, "position", goal, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	flight.parallel().tween_property(moth, "rotation", 0.35 * drift, 0.95)
	flight.tween_property(moth, "modulate:a", 0.0, 0.3)
	flight.tween_callback(moth.queue_free)
	var flap := moth.create_tween()
	flap.tween_interval(delay + 0.4)
	for _beat in range(6):
		flap.tween_property(moth, "scale:x", 0.3, 0.07).set_trans(Tween.TRANS_SINE)
		flap.tween_property(moth, "scale:x", 1.0, 0.08).set_trans(Tween.TRANS_SINE)

## Silk gained: the spool bobs and sheds a little thread-light, and the number pops.
func _silk_gained(delay: float) -> void:
	burst(SILK_COLOR, SILK_AT, 12, 60.0, delay, 120.0, Vector2.UP, 0.6)
	ring(SILK_COLOR, SILK_AT, 24.0, 0.5, delay, 2.0)
	for item in [silk_icon, silk_label]:
		var tween: Tween = item.create_tween()
		tween.tween_interval(delay)
		tween.tween_property(item, "scale", Vector2(1.3, 1.3) if not still else Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(item, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)

## The wrapped cards age: each cocoon swells once from its thread, and those that turned into a
## new form ring in its colour.
func _swell(delay: float) -> bool:
	if cocoons.is_empty():
		changed.clear()
		return false
	var order := 0
	for uid in cocoons:
		var holder: Control = cocoons[uid]
		var body: TextureRect = holder.get_node("Body")
		var at := delay + 0.12 * order
		var tint: Color = TINTS[keys[uid]]
		var amount := 1.16 if not still else 1.04
		var tween := body.create_tween()
		tween.tween_interval(at)
		tween.tween_property(body, "scale", Vector2(amount, amount), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(body, "self_modulate", Color(1.35, 1.3, 1.35), 0.22)
		tween.tween_property(body, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(body, "self_modulate", Color.WHITE, 0.45)
		if changed.has(uid):
			ring(tint, centre_of(spots[uid]), 32.0, 0.6, at + 0.1, 2.5)
			burst(tint, centre_of(spots[uid]), 10, 50.0, at + 0.12, 180.0, Vector2.UP, 0.6)
		order += 1
	changed.clear()
	return true

## Silk threads that wind round a cocoon as it is wrapped: diagonal strands drawn one by one
## across an oval, front strands bright and back strands dim.
class SilkWrap:
	extends Control
	var color := Color.WHITE
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var strands := 6
		var shown := progress * strands
		var half := size * 0.5
		for strand in range(strands):
			var part := clampf(shown - strand, 0.0, 1.0)
			if part <= 0.0:
				break
			# Strands cross the body on alternating diagonals, like silk laid on in figure-eights.
			var height := lerpf(-0.62, 0.62, (strand + 0.5) / strands)
			var slope := 0.55 if strand % 2 == 0 else -0.55
			var points := PackedVector2Array()
			var steps := 16
			for step in range(int(steps * part) + 1):
				var t := float(step) / steps
				var x := lerpf(-1.0, 1.0, t)
				var y := clampf(height + slope * x, -0.95, 0.95)
				var across := sqrt(maxf(0.0, 1.0 - y * y))
				points.append(half + Vector2(x * across * half.x, y * half.y))
			if points.size() >= 2:
				draw_polyline(points, Color(color, 0.7), 1.2, true)
