extends BoardPiece
## The Bellkeeper's Bell: a painted bronze bell in a small belfry, with three Peal sockets on
## the sill below it. Each Peal shows as a brass, silver or gold token in its socket. With two
## Peals in, the bell warms from inside because the next Peal rings it. When it rings, the
## tokens fly up into the bell, the bell swings and sound rings spread in the tones' colours;
## a chord (one Peal of each tone) adds a gold flourish. A retune flips a token to its new tone,
## and a small badge marks a ring that will happen twice.
##
## The pictures come from art/blender/board_bell.py. Every position below is in the 232x168
## design space of those pictures (they are rendered at twice that size).

const DESIGN := Vector2(232.0, 168.0)
## Where the bell hangs from its beam: the bell swings about this point.
const PIVOT := Vector2(116.0, 32.6)
## The middle of the bell's body and its mouth.
const BODY := Vector2(116.0, 70.0)
const MOUTH := Vector2(116.0, 102.0)
const SOCKETS: Array[Vector2] = [Vector2(74.4, 138.4), Vector2(116.0, 141.1), Vector2(157.6, 138.4)]
const TOKEN_SIDE := 37.0
const TONES := ["brass", "silver", "gold"]
const TONE_COLORS := {"brass": Color("#ff7c3c"), "silver": Color("#78f0dc"), "gold": Color("#ffd25a")}
const WARM := Color("#ffa040")
## How strongly the wall behind the bell glows while the Bell is about to ring.
const READY_WARMTH := 0.75
const CHORD_GOLD := Color("#ffd86a")
const KINDS := ["bell_peal", "bell_ring", "bell_tune", "bell_mod", "peal"]

## The art scaled into the piece: the bell layers live under `art`, tokens under `overlay`.
var bell_rig: Control
var token_rig: Control
## The bell itself (it swings) and its warm, lit copy on top.
var bell: TextureRect
var lit: TextureRect
## Warm light on the back wall behind the bell, shown while the Bell is about to ring.
var warmth: TextureRect
## The three socket tokens, left to right.
var tokens: Array[TextureRect] = []
## The "rings twice" badge.
var badge: Control

## The Peals the newest state holds, and the Peals on screen now.
var target: Array = []
var shown: Array = []
var double_ring := 0

var _timeline: Tween
var _goal: Array = []
var _swing: Tween
var _breath: Tween
var _lit_tween: Tween
var _ready_shown := false
var _last_ring_tones: Array = []

func piece_height() -> float:
	return 168.0

func _build() -> void:
	art.texture = texture("bell_frame.png")
	bell_rig = Control.new()
	bell_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bell_rig.size = DESIGN
	art.add_child(bell_rig)
	warmth = TextureRect.new()
	warmth.texture = _radial_texture()
	warmth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warmth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	warmth.size = Vector2(210, 170)
	warmth.position = BODY - warmth.size * 0.5 + Vector2(0, 8)
	warmth.modulate = Color(WARM, 0.0)
	warmth.material = _additive()
	bell_rig.add_child(warmth)
	bell = _layer("bell_bell.png")
	bell.pivot_offset = PIVOT
	bell_rig.add_child(bell)
	lit = _layer("bell_lit.png")
	lit.modulate.a = 0.0
	bell.add_child(lit)
	token_rig = Control.new()
	token_rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token_rig.size = DESIGN
	overlay.add_child(token_rig)
	for point in SOCKETS:
		var rect := TextureRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size = Vector2(TOKEN_SIDE, TOKEN_SIDE)
		rect.position = point - rect.size * 0.5
		rect.pivot_offset = rect.size * 0.5
		rect.hide()
		token_rig.add_child(rect)
		tokens.append(rect)
	badge = TwiceBadge.new()
	badge.position = Vector2(164, 44)
	badge.hide()
	token_rig.add_child(badge)
	resized.connect(_fit_rigs)
	_fit_rigs()

func _layer(file: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(file)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = DESIGN
	return rect

## The art keeps its aspect and sits centred, so the rigs follow the same fit.
func _fit_rigs() -> void:
	if bell_rig == null:
		return
	var fit := _fit_scale()
	var offset := (size - DESIGN * fit) * 0.5
	for rig in [bell_rig, token_rig]:
		rig.position = offset
		rig.scale = Vector2(fit, fit)

func _fit_scale() -> float:
	if size.x <= 0 or size.y <= 0:
		return 1.0
	return minf(size.x / DESIGN.x, size.y / DESIGN.y)

## A design-space point in piece coordinates, for effects drawn on `fx`.
func at(point: Vector2) -> Vector2:
	var fit := _fit_scale()
	return (size - DESIGN * fit) * 0.5 + point * fit

# --- State -------------------------------------------------------------------------

func show_state(current: Dictionary) -> void:
	var state: Dictionary = current.get("bell", {})
	target = Array(state.get("peals", [])).duplicate()
	double_ring = int(state.get("double", 0))
	if not busy():
		# Effects for this state's events start right after this render, in the same frame,
		# so wait a moment before drawing the new state outright.
		call_deferred("_settle_if_idle")

## True while an effect sequence is playing.
func busy() -> bool:
	return _timeline != null and _timeline.is_valid() and _timeline.is_running()

func _settle_if_idle() -> void:
	if not busy():
		_display(target)
		_show_badge(double_ring > 0, false)

## Stops any effect sequence and shows the newest state at once.
func settle() -> void:
	if _timeline != null and _timeline.is_valid():
		_timeline.kill()
	_timeline = null
	if _swing != null and _swing.is_valid():
		_swing.kill()
	bell.rotation = 0.0
	_display(target)
	_show_badge(double_ring > 0, false)

## Puts these Peals in the sockets (at most three) and sets the bell's warmth.
func _display(peals: Array) -> void:
	shown = peals.duplicate()
	for index in range(tokens.size()):
		var rect := tokens[index]
		rect.scale = Vector2.ONE
		rect.position = SOCKETS[index] - rect.size * 0.5
		rect.modulate = Color.WHITE
		if index < peals.size() and str(peals[index]) in TONES:
			rect.texture = texture("bell_peal_%s.png" % peals[index])
			rect.show()
		else:
			rect.hide()
	_set_ready(peals.size() >= 2)

## The warm "about to ring" look: the lit bell, a glow on the wall and a slow breath.
func _set_ready(ready: bool) -> void:
	if ready == _ready_shown:
		return
	_ready_shown = ready
	if _lit_tween != null and _lit_tween.is_valid():
		_lit_tween.kill()
	if _breath != null and _breath.is_valid():
		_breath.kill()
	_lit_tween = create_tween().set_parallel()
	_lit_tween.tween_property(lit, "modulate:a", 1.0 if ready else 0.0, 0.35)
	_lit_tween.tween_property(warmth, "modulate", Color(WARM, READY_WARMTH if ready else 0.0), 0.35)
	if ready and not still:
		_breath = create_tween().set_loops()
		_breath.tween_interval(0.35)
		_breath.tween_property(warmth, "modulate:a", READY_WARMTH * 0.55, 1.1).set_trans(Tween.TRANS_SINE)
		_breath.tween_property(warmth, "modulate:a", READY_WARMTH, 1.1).set_trans(Tween.TRANS_SINE)

func _show_badge(on: bool, animate := true) -> void:
	if on == badge.visible and not animate:
		return
	if on:
		badge.show()
		if animate and not still:
			badge.scale = Vector2(0.2, 0.2)
			var pop := badge.create_tween()
			pop.tween_property(badge, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			badge.scale = Vector2.ONE
	elif badge.visible:
		if animate and not still:
			var fade := badge.create_tween()
			fade.tween_property(badge, "scale", Vector2(1.5, 1.5), 0.25)
			fade.parallel().tween_property(badge, "modulate:a", 0.0, 0.25)
			fade.tween_callback(func():
				badge.hide()
				badge.scale = Vector2.ONE
				badge.modulate.a = 1.0)
		else:
			badge.hide()

# --- Events ------------------------------------------------------------------------

## Plays this command's Bell events in order, from the Peals on screen to the newest state.
func play_events(events: Array, current: Dictionary) -> void:
	if not events.any(func(event): return str(event.get("kind", "")) in KINDS):
		return
	if busy():
		# A new command arrived mid-sequence: jump to where that sequence was going.
		_timeline.kill()
		_display(_goal)
	_timeline = create_tween()
	_timeline.tween_interval(0.05)
	_goal = target.duplicate()
	_last_ring_tones = []
	super.play_events(events, current)
	_timeline.tween_callback(_finish)

func _finish() -> void:
	_timeline = null
	_display(target)
	_show_badge(double_ring > 0, true)

func play_event(event: Dictionary, _current: Dictionary, _index: int) -> bool:
	if _timeline == null or not _timeline.is_valid():
		_timeline = create_tween()
		_goal = target.duplicate()
	match str(event.get("kind", "")):
		"bell_peal":
			_last_ring_tones = []
			var peals: Array = event.get("peals", [])
			_timeline.tween_callback(_peal_arrives.bind(str(event.tone), peals.duplicate()))
			_timeline.tween_interval(0.16 if still else 0.3)
			return true
		"bell_ring":
			var tones: Array = event.get("tones", [])
			var again: bool = not _last_ring_tones.is_empty() and _last_ring_tones == tones
			_last_ring_tones = tones.duplicate()
			if not again:
				_timeline.tween_callback(_tokens_rise.bind(tones.size()))
				_timeline.tween_interval(0.12 if still else 0.26)
			_timeline.tween_callback(_ring.bind(tones.duplicate(), bool(event.get("chord", false)), again))
			_timeline.tween_interval(0.3 if still else (0.85 if event.get("chord", false) else 0.65))
			return true
		"bell_tune":
			_timeline.tween_callback(_retune.bind(str(event.from), str(event.to)))
			_timeline.tween_interval(0.16 if still else 0.32)
			return true
		"bell_mod":
			_timeline.tween_callback(_mod.bind(str(event.get("mod", ""))))
			_timeline.tween_interval(0.12 if still else 0.25)
			return true
		"peal":
			_timeline.tween_callback(_shimmer)
			_timeline.tween_interval(0.1 if still else 0.18)
			return true
	return false

## A new Peal drops into its socket (or, past three, straight into the bell).
func _peal_arrives(tone: String, peals: Array) -> void:
	var slot := peals.size() - 1
	var color: Color = TONE_COLORS.get(tone, WARM)
	shown = peals.duplicate()
	if slot >= tokens.size():
		burst(color, at(MOUTH), 10, 90.0)
		return
	var rect := tokens[slot]
	rect.texture = texture("bell_peal_%s.png" % tone)
	rect.show()
	rect.modulate = Color.WHITE
	var home := SOCKETS[slot] - rect.size * 0.5
	if still:
		rect.position = home
		rect.scale = Vector2.ONE
		rect.modulate.a = 0.0
		create_tween().tween_property(rect, "modulate:a", 1.0, 0.15)
	else:
		rect.position = home + Vector2(0, 34)
		rect.scale = Vector2(0.35, 0.35)
		rect.modulate.a = 0.0
		var drop := rect.create_tween().set_parallel()
		drop.tween_property(rect, "position", home, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		drop.tween_property(rect, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		drop.tween_property(rect, "modulate:a", 1.0, 0.12)
	_glint(at(SOCKETS[slot]), color, 0.2)
	ring(color, at(SOCKETS[slot]), 30.0 * _fit_scale(), 0.4, 0.18, 2.5)
	burst(color, at(SOCKETS[slot]), 12, 70.0, 0.18, 70.0, Vector2.UP, 0.5)
	_nudge(2.5)
	_set_ready(peals.size() >= 2)

## The ringing Peals leave their sockets and fly up into the bell's mouth.
func _tokens_rise(count: int) -> void:
	for index in range(mini(count, tokens.size())):
		var rect := tokens[index]
		if not rect.visible:
			continue
		var flier := TextureRect.new()
		flier.texture = rect.texture
		flier.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flier.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flier.size = rect.size * _fit_scale()
		flier.pivot_offset = flier.size * 0.5
		flier.position = at(SOCKETS[index]) - flier.size * 0.5
		fx.add_child(flier)
		rect.hide()
		var go := flier.create_tween().set_parallel()
		var time := 0.12 if still else 0.24
		var delay := 0.0 if still else index * 0.03
		go.tween_property(flier, "position", at(MOUTH) - flier.size * 0.5, time).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		go.tween_property(flier, "scale", Vector2(0.35, 0.35), time).set_delay(delay)
		go.tween_property(flier, "modulate:a", 0.0, time * 0.5).set_delay(delay + time * 0.5)
		go.chain().tween_callback(flier.queue_free)

## The bell rings: it swings, sound spreads in each tone's colour, and the sockets empty.
func _ring(tones: Array, chord: bool, again: bool) -> void:
	shown = shown.slice(mini(tones.size(), shown.size()))
	_slide_remaining()
	if not again:
		_show_badge(double_ring > 0, true)
	_swing_bell(12.0 if chord and not again else 9.0)
	_flash_bell(CHORD_GOLD if chord else WARM, 0.55)
	var center := at(BODY)
	var fit := _fit_scale()
	for index in range(tones.size()):
		var color: Color = TONE_COLORS.get(str(tones[index]), WARM)
		_sound(color, center, 34.0 * fit, 104.0 * fit, 0.7, index * 0.11, 3.5 * fit)
		burst(color, at(MOUTH), 8, 110.0, index * 0.08, 70.0, Vector2.DOWN, 0.6)
	if chord and not again:
		_rays(CHORD_GOLD, center, 0.05)
		_sound(CHORD_GOLD, center, 50.0 * fit, 112.0 * fit, 0.9, 0.3, 5.0 * fit)
		burst(CHORD_GOLD, at(PIVOT + Vector2(0, 8)), 18, 150.0, 0.05, 80.0, Vector2.UP, 0.8)
		flash(Color(0.3, 0.24, 0.06), 0.6)
		_caption("Chord", CHORD_GOLD)
	elif again:
		if chord:
			burst(CHORD_GOLD, at(PIVOT + Vector2(0, 8)), 12, 130.0, 0.05, 80.0, Vector2.UP, 0.7)
		_caption("Twice", CHORD_GOLD if chord else WARM)
	_set_ready(shown.size() >= 2)

## Any Peals left after a ring slide down to the first sockets.
func _slide_remaining() -> void:
	for index in range(tokens.size()):
		var rect := tokens[index]
		if index >= shown.size():
			rect.hide()
			continue
		rect.texture = texture("bell_peal_%s.png" % shown[index])
		var home := SOCKETS[index] - rect.size * 0.5
		if not rect.visible or still:
			rect.position = home
			rect.scale = Vector2.ONE
			rect.modulate = Color.WHITE
			rect.show()
		else:
			rect.create_tween().tween_property(rect, "position", home, 0.25).set_trans(Tween.TRANS_SINE)

## A repeated Peal turns into the tone the Bell lacks: the token flips over to its new face.
func _retune(from: String, to: String) -> void:
	var index := -1
	for step in range(shown.size() - 1, -1, -1):
		if str(shown[step]) == from and shown.count(from) > 1:
			index = step
			break
	if index < 0:
		index = shown.rfind(from)
	if index < 0 or index >= tokens.size():
		return
	shown[index] = to
	var rect := tokens[index]
	var face := texture("bell_peal_%s.png" % to)
	var color: Color = TONE_COLORS.get(to, WARM)
	if still:
		rect.texture = face
	else:
		var flip := rect.create_tween()
		flip.tween_property(rect, "scale", Vector2(0.05, 1.12), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		flip.tween_callback(func(): rect.texture = face)
		flip.tween_property(rect, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glint(at(SOCKETS[index]), color, 0.12)
	ring(color, at(SOCKETS[index]), 28.0 * _fit_scale(), 0.4, 0.1, 2.5)
	burst(color, at(SOCKETS[index]), 10, 60.0, 0.1, 180.0)

func _mod(mod: String) -> void:
	if mod == "double":
		_show_badge(true, true)
		ring(CHORD_GOLD, at(badge.position + TwiceBadge.CENTER), 26.0 * _fit_scale(), 0.45, 0.0, 2.5)
		burst(CHORD_GOLD, at(badge.position + TwiceBadge.CENTER), 12, 70.0)
	else:
		_flash_bell(CHORD_GOLD, 0.45)
		burst(CHORD_GOLD, at(BODY), 10, 70.0, 0.0, 180.0)
	_nudge(2.0)

## A card's Pealing bonus: a short shimmer from the bell.
func _shimmer() -> void:
	_sound(Color("#ffe6b0"), at(BODY), 30.0 * _fit_scale(), 70.0 * _fit_scale(), 0.45, 0.0, 2.0 * _fit_scale())
	_nudge(1.5)

# --- Effect helpers ----------------------------------------------------------------

## Swings the bell about its hanging point and lets it settle.
func _swing_bell(degrees: float) -> void:
	if _swing != null and _swing.is_valid():
		_swing.kill()
	bell.rotation = 0.0
	if still:
		return
	_swing = bell.create_tween()
	var side := 1.0
	var amount := degrees
	for step in range(5):
		_swing.tween_property(bell, "rotation_degrees", amount * side, 0.12 if step == 0 else 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if step == 0 else Tween.EASE_IN_OUT)
		side = -side
		amount *= 0.55
	_swing.tween_property(bell, "rotation_degrees", 0.0, 0.18).set_trans(Tween.TRANS_SINE)

## A small sway, for a Peal landing.
func _nudge(degrees: float) -> void:
	if still or (_swing != null and _swing.is_valid() and _swing.is_running()):
		return
	_swing = bell.create_tween()
	_swing.tween_property(bell, "rotation_degrees", degrees, 0.08).set_trans(Tween.TRANS_SINE)
	_swing.tween_property(bell, "rotation_degrees", -degrees * 0.5, 0.14).set_trans(Tween.TRANS_SINE)
	_swing.tween_property(bell, "rotation_degrees", 0.0, 0.14).set_trans(Tween.TRANS_SINE)

func _flash_bell(color: Color, time: float) -> void:
	var tween := bell.create_tween()
	tween.tween_property(bell, "self_modulate", Color(1.0 + color.r * 0.3, 1.0 + color.g * 0.3, 1.0 + color.b * 0.3), time * 0.2)
	tween.tween_property(bell, "self_modulate", Color.WHITE, time * 0.8)
	var light := create_tween()
	light.tween_property(warmth, "modulate", Color(color, 0.6), time * 0.2)
	light.tween_property(warmth, "modulate", Color(WARM, READY_WARMTH if _ready_shown else 0.0), time * 0.8)

## A soft additive glow at a point that blooms and fades.
func _glint(point: Vector2, color: Color, delay: float) -> void:
	var spot := TextureRect.new()
	spot.texture = _radial_texture()
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spot.material = _additive()
	var side := 64.0 * _fit_scale()
	spot.size = Vector2(side, side)
	spot.pivot_offset = spot.size * 0.5
	spot.position = point - spot.size * 0.5
	spot.modulate = Color(color, 0.0)
	fx.add_child(spot)
	var tween := spot.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(spot, "modulate:a", 0.9, 0.08)
	tween.tween_property(spot, "modulate:a", 0.0, 0.4)
	tween.tween_callback(spot.queue_free)

## Sound leaving the bell: a pair of arcs, one on each side, that spread and fade.
func _sound(color: Color, center: Vector2, from: float, to: float, time: float, delay: float, width: float) -> void:
	var wave := SoundArcs.new()
	wave.color = color
	wave.width = width
	wave.position = center
	wave.radius = from
	wave.modulate.a = 0.0
	wave.material = _additive()
	fx.add_child(wave)
	var reach := to if not still else lerpf(from, to, 0.5)
	var tween := wave.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(wave, "modulate:a", 1.0, 0.05)
	tween.tween_property(wave, "radius", reach, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(wave, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	tween.tween_callback(wave.queue_free)

## Gold rays around the bell for a chord.
func _rays(color: Color, center: Vector2, delay: float) -> void:
	if still:
		return
	var star := ChordRays.new()
	star.color = color
	star.position = center
	star.material = _additive()
	star.modulate.a = 0.0
	star.scale = Vector2.ONE * _fit_scale()
	fx.add_child(star)
	var tween := star.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(star, "modulate:a", 1.0, 0.08)
	tween.parallel().tween_property(star, "grow", 1.0, 0.7).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(star, "rotation", 0.25, 0.9)
	tween.tween_property(star, "modulate:a", 0.0, 0.3)
	tween.tween_callback(star.queue_free)

## A short word over the bell ("Chord", "Again") that rises and fades.
func _caption(word: String, color: Color) -> void:
	var text := Style.label(word.to_upper(), "title", 17, color, 6)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.size = Vector2(120, 26)
	text.pivot_offset = text.size * 0.5
	text.position = at(Vector2(116, 112)) - text.size * 0.5
	text.modulate.a = 0.0
	fx.add_child(text)
	var tween := text.create_tween()
	tween.tween_interval(0.12)
	tween.tween_property(text, "modulate:a", 1.0, 0.1)
	if not still:
		tween.parallel().tween_property(text, "scale", Vector2.ONE, 0.25).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(text, "position:y", text.position.y - 10, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.45)
	tween.tween_property(text, "modulate:a", 0.0, 0.3)
	tween.tween_callback(text.queue_free)

const Style = preload("res://scripts/slice/slice_style.gd")

static var _add_material: CanvasItemMaterial

static func _additive() -> CanvasItemMaterial:
	if _add_material == null:
		_add_material = CanvasItemMaterial.new()
		_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_material

## Two arcs, left and right of the bell, like sound leaving it.
class SoundArcs:
	extends Control
	var color := Color.WHITE
	var width := 3.0
	var radius := 10.0:
		set(value):
			radius = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var spread := deg_to_rad(38.0)
		for middle in [0.0, PI]:
			draw_arc(Vector2.ZERO, radius, middle - spread, middle + spread, 24, Color(color, 0.35), width * 2.6, true)
			draw_arc(Vector2.ZERO, radius, middle - spread, middle + spread, 24, color, width, true)
			draw_arc(Vector2.ZERO, radius * 0.86, middle - spread * 0.8, middle + spread * 0.8, 20, Color(color, 0.6), width * 0.6, true)

## A ring of tapering gold rays, for a chord.
class ChordRays:
	extends Control
	const COUNT := 14
	var color := Color.WHITE
	var grow := 0.0:
		set(value):
			grow = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for index in range(COUNT):
			var angle := TAU * index / COUNT
			var direction := Vector2.from_angle(angle)
			var inner := 40.0 + 6.0 * grow
			var outer := inner + (34.0 if index % 2 == 0 else 20.0) * grow
			var side := direction.orthogonal() * (3.2 if index % 2 == 0 else 2.2)
			draw_colored_polygon(PackedVector2Array([direction * inner + side, direction * outer, direction * inner - side]), color)

## The small gold "x2" badge shown while the next ring will happen twice.
class TwiceBadge:
	extends Control
	const CENTER := Vector2(14, 14)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(28, 28)
		pivot_offset = CENTER
		var text := Label.new()
		text.text = "×2"
		text.label_settings = preload("res://scripts/slice/slice_style.gd").settings("number", 14, Color("#2a1806"), 0)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.size = size
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(text)

	func _draw() -> void:
		draw_circle(CENTER, 13.0, Color("#3a2410"))
		draw_circle(CENTER, 11.5, Color("#ffcf5a"))
		draw_circle(CENTER + Vector2(-3, -3), 6.0, Color(1, 0.95, 0.75, 0.35))
		draw_arc(CENTER, 12.0, 0.0, TAU, 32, Color("#fff0b0"), 1.2, true)
