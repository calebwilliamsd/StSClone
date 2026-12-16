class_name BoardPiece
extends Control
## A character's on-board piece (the Bell, Crucible, Orrery or Chrysalis) drawn above
## its text in the hero panel. Each piece script extends this one: it loads its
## painted art from res://assets/ui/board/, shows the combat state with small token
## pictures over the art, and plays short effects for its combat events.
##
## combat_lab calls show_state(current) from _render() and play_events(events, current)
## after each command. Effects respect the Reduce motion setting through `still`:
## when it is on, pieces still change their pictures but skip particles, shakes and
## big scale pulses.

const ART_DIR := "res://assets/ui/board/"
const WIDTH := 232.0

## True while Reduce motion is on.
var still := false
## The painted art of the piece itself.
var art: TextureRect
## A soft glow drawn behind the art, used by glow().
var halo: TextureRect
## Token pictures (Peals, tints, slots and the like) live here, over the art.
var overlay: Control
## Particles, rings and flashes live here, over everything.
var fx: Control

var _pulse: Tween
var _glow: Tween

func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, piece_height())
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false
	halo = TextureRect.new()
	halo.texture = _radial_texture()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.modulate = Color(1, 1, 1, 0)
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(halo)
	art = TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(art)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	resized.connect(_fit)
	_build()
	_fit()

## Height of the piece in the panel. Override for a taller or shorter piece.
func piece_height() -> float:
	return 168.0

## Override: make the art and the token nodes.
func _build() -> void:
	pass

## Override: show the piece's state from rules.view(combat). Called on every render.
func show_state(_current: Dictionary) -> void:
	pass

## Override: react to one combat event. Called for each event of a command, in order;
## `index` counts the events this piece reacted to so far, for staggering effects.
func play_event(_event: Dictionary, _current: Dictionary, _index: int) -> bool:
	return false

## Calls play_event for each event and staggers the ones the piece reacts to.
func play_events(events: Array, current: Dictionary) -> void:
	var index := 0
	for event in events:
		if play_event(event, current, index):
			index += 1

func _fit() -> void:
	for node in [art, overlay, fx]:
		node.position = Vector2.ZERO
		node.size = size
	halo.size = size * 1.1
	halo.position = (size - halo.size) * 0.5
	pivot_offset = size * 0.5
	art.pivot_offset = art.size * 0.5

## Loads a picture from the board art folder, or null if it is missing.
static func texture(file: String) -> Texture2D:
	var path := ART_DIR + file
	return load(path) if ResourceLoader.exists(path) else null

## A token picture placed with its centre at `point`, sized `side` pixels.
func token(file: String, point: Vector2, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(file)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size = Vector2(side, side)
	rect.position = point - rect.size * 0.5
	rect.pivot_offset = rect.size * 0.5
	overlay.add_child(rect)
	return rect

## Scales the art up and back, after `delay` seconds.
func pulse(amount := 1.1, time := 0.3, delay := 0.0) -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
		art.scale = Vector2.ONE
	if still:
		amount = 1.0 + (amount - 1.0) * 0.3
	_pulse = create_tween()
	_pulse.tween_interval(delay)
	_pulse.tween_property(art, "scale", Vector2(amount, amount), time * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse.tween_property(art, "scale", Vector2.ONE, time * 0.65).set_trans(Tween.TRANS_SINE)

## Brightens the art in `color` and fades it back.
func flash(color: Color, time := 0.45, delay := 0.0) -> void:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(art, "self_modulate", Color(1.0 + color.r, 1.0 + color.g, 1.0 + color.b), time * 0.25)
	tween.tween_property(art, "self_modulate", Color.WHITE, time * 0.75)

## Lights the soft glow behind the piece and fades it.
func glow(color: Color, time := 0.8, delay := 0.0, strength := 0.9) -> void:
	if _glow != null and _glow.is_valid():
		_glow.kill()
	halo.modulate = Color(color, 0.0)
	_glow = create_tween()
	_glow.tween_interval(delay)
	_glow.tween_property(halo, "modulate", Color(color, strength), time * 0.25)
	_glow.tween_property(halo, "modulate", Color(color, 0.0), time * 0.75)

## Keeps the glow lit at `strength` (0 turns it off), for a lasting state like a ready Bell.
func hold_glow(color: Color, strength: float) -> void:
	if _glow != null and _glow.is_valid():
		_glow.kill()
	halo.modulate = Color(color, strength)

## Shakes the piece sideways.
func shake(amount := 5.0, time := 0.3, delay := 0.0) -> void:
	if still:
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	var steps := 6
	for step in range(steps):
		var side := amount * (1.0 - float(step) / steps) * (1 if step % 2 == 0 else -1)
		tween.tween_property(art, "position:x", side, time / steps)
	tween.tween_property(art, "position:x", 0.0, time / steps)

## A ring that grows out from `point` and fades.
func ring(color: Color, point := Vector2(-1, -1), radius := 90.0, time := 0.6, delay := 0.0, width := 4.0) -> void:
	var wave := RingWave.new()
	wave.color = color
	wave.width = width
	wave.position = size * 0.5 if point.x < 0 else point
	fx.add_child(wave)
	var tween := wave.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(wave, "radius", radius if not still else radius * 0.6, time).from(radius * 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(wave, "modulate:a", 0.0, time).from(1.0).set_ease(Tween.EASE_IN)
	tween.tween_callback(wave.queue_free)

## A one-shot spray of glowing specks from `point`.
func burst(color: Color, point := Vector2(-1, -1), amount := 24, speed := 140.0, delay := 0.0, spread := 180.0, direction := Vector2.UP, life := 0.7) -> void:
	if still:
		return
	var specks := CPUParticles2D.new()
	specks.position = size * 0.5 if point.x < 0 else point
	specks.emitting = false
	specks.one_shot = true
	specks.amount = amount
	specks.lifetime = life
	specks.explosiveness = 0.9
	specks.direction = direction
	specks.spread = spread
	specks.initial_velocity_min = speed * 0.5
	specks.initial_velocity_max = speed
	specks.gravity = Vector2(0, 160)
	specks.scale_amount_min = 1.5
	specks.scale_amount_max = 3.5
	specks.texture = _speck_texture()
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 1.0))
	fade.set_color(1, Color(color, 0.0))
	specks.color_ramp = fade
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	specks.material = add
	fx.add_child(specks)
	var tween := specks.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func(): specks.emitting = true)
	tween.tween_interval(life + 0.2)
	tween.tween_callback(specks.queue_free)

## Moves a token in from `from` with a small pop, for a token that has just arrived.
func arrive(rect: Control, from: Vector2, time := 0.35, delay := 0.0) -> void:
	var goal := rect.position
	if still:
		return
	rect.position = from - rect.size * 0.5
	rect.scale = Vector2(0.4, 0.4)
	var tween := rect.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(rect, "position", goal, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rect, "scale", Vector2.ONE, time)

static var _radial: GradientTexture2D
static var _speck: GradientTexture2D

static func _radial_texture() -> GradientTexture2D:
	if _radial == null:
		_radial = _round_texture(128, 0.7)
	return _radial

static func _speck_texture() -> GradientTexture2D:
	if _speck == null:
		_speck = _round_texture(8, 0.0)
	return _speck

static func _round_texture(side: int, core: float) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, core * 0.5 + 0.25, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var result := GradientTexture2D.new()
	result.gradient = gradient
	result.fill = GradientTexture2D.FILL_RADIAL
	result.fill_from = Vector2(0.5, 0.5)
	result.fill_to = Vector2(1.0, 0.5)
	result.width = side
	result.height = side
	return result

## A circle outline that ring() grows and fades.
class RingWave:
	extends Control
	var color := Color.WHITE
	var width := 4.0
	var radius := 10.0:
		set(value):
			radius = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, color, width, true)
