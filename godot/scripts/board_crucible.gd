extends BoardPiece
## The Glasswright's Crucible: a brick glass furnace. Its ten arch bricks are the Heat
## gauge and light from the left foot over the top as Heat builds; the mouth glows
## hotter with them. The three stained-glass lancets above the arch light for the red,
## blue and gold tints the furnace holds. The gathers on the blowpipe rack beside it
## are the Fuses left (three at most are drawn; the text below has the number).
##
## Effects: a Fuse feeds a gather into the mouth with a white-hot flare and sparks; a
## new tint lights its pane with a flare in its colour; spending Heat cools bricks with
## a puff of steam; a gold draw or Magnum Opus return gives a gold glint; and a vent
## lights the whole arch, then bursts out of the mouth with a shake and drains it.

const ART_SIZE := Vector2(464, 336)
const HEAT_STEPS := 10
const SHOWN_FUSES := 3
const TINT_COLORS := {"red": Color("#ff4a36"), "blue": Color("#4a9cff"), "gold": Color("#ffc23a")}
const EMBER := Color("#ff8a2a")
const STEAM := Color("#cfe8ff")
const WHITE_HOT := Color("#fff0c8")
const PANE_SHINE := 0.42

## Where each token picture sits on the 464x336 base picture (from art/blender/board_crucible.py).
const PLACES := {
	"gather0": Rect2(337, 156, 49, 52),
	"gather1": Rect2(367, 148, 49, 52),
	"gather2": Rect2(396, 158, 51, 52),
	"heat0": Rect2(86, 197, 49, 39),
	"heat1": Rect2(90, 174, 52, 46),
	"heat2": Rect2(102, 156, 50, 50),
	"heat3": Rect2(120, 144, 46, 51),
	"heat4": Rect2(143, 139, 39, 49),
	"heat5": Rect2(168, 139, 39, 50),
	"heat6": Rect2(184, 144, 46, 52),
	"heat7": Rect2(199, 158, 51, 50),
	"heat8": Rect2(210, 178, 52, 45),
	"heat9": Rect2(217, 202, 51, 39),
	"pane_blue": Rect2(145, 59, 60, 91),
	"pane_gold": Rect2(190, 59, 60, 92),
	"pane_red": Rect2(102, 60, 59, 90),
}
const MOUTH := Vector2(184, 238)
const ARCH := Vector2(175, 231)

var heat_tokens: Array[TextureRect] = []
var pane_tokens := {}
## A soft glow in each pane's colour, behind the pane, while its tint is held.
var pane_glows := {}
var gather_tokens: Array[TextureRect] = []
var mouth_glow: TextureRect
var blast: TextureRect

## What the piece shows now, so a new state can animate only what changed.
var shown_heat := 0
var shown_tints := {}
var shown_fuses := 0
var primed := false

var _heat_tweens := {}
var _flicker: Tween
var _flicker_fast := false

func _build() -> void:
	art.texture = texture("crucible_base.png")
	mouth_glow = TextureRect.new()
	mouth_glow.texture = _radial_texture()
	mouth_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouth_glow.stretch_mode = TextureRect.STRETCH_SCALE
	mouth_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouth_glow.material = _additive()
	mouth_glow.modulate = Color(EMBER, 0.0)
	overlay.add_child(mouth_glow)
	for index in range(HEAT_STEPS):
		heat_tokens.append(_place_token("crucible_heat%d.png" % index))
	for tint in CombatRules.TINTS:
		var shine := TextureRect.new()
		shine.texture = _radial_texture()
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shine.stretch_mode = TextureRect.STRETCH_SCALE
		shine.material = _additive()
		shine.modulate = Color(TINT_COLORS[tint], 0.0)
		overlay.add_child(shine)
		pane_glows[tint] = shine
	for tint in CombatRules.TINTS:
		pane_tokens[tint] = _place_token("crucible_pane_%s.png" % tint)
	for index in range(SHOWN_FUSES):
		gather_tokens.append(_place_token("crucible_gather%d.png" % index))
	blast = TextureRect.new()
	blast.texture = texture("crucible_blast.png")
	blast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blast.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blast.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	blast.material = _additive()
	blast.visible = false
	fx.add_child(blast)
	resized.connect(_layout)
	_layout()

func _place_token(file: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(file)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.modulate = Color(1, 1, 1, 0)
	rect.set_meta("file", file)
	overlay.add_child(rect)
	return rect

static func _additive() -> CanvasItemMaterial:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return add

## Scale and offset of the base picture inside the piece (it keeps its aspect, centred).
func _art_scale() -> float:
	return minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y) if size.x > 0 and size.y > 0 else 0.5

func _art_origin() -> Vector2:
	var area := size if size.x > 0 and size.y > 0 else ART_SIZE * 0.5
	return (area - ART_SIZE * _art_scale()) * 0.5

## A point on the base picture, in the piece's own coordinates.
func at(point: Vector2) -> Vector2:
	return _art_origin() + point * _art_scale()

func _layout() -> void:
	var scale_by := _art_scale()
	for index in range(HEAT_STEPS):
		_fit_token(heat_tokens[index], PLACES["heat%d" % index], scale_by)
	for tint in pane_tokens:
		_fit_token(pane_tokens[tint], PLACES["pane_" + tint], scale_by)
		var shine: TextureRect = pane_glows[tint]
		shine.size = Vector2(96, 116) * scale_by
		shine.position = token_center(pane_tokens[tint]) - shine.size * 0.5
	for index in range(SHOWN_FUSES):
		_fit_token(gather_tokens[index], PLACES["gather%d" % index], scale_by)
	var glow_side := 118.0 * scale_by
	mouth_glow.size = Vector2(glow_side, glow_side * 1.1)
	mouth_glow.position = at(MOUTH + Vector2(0, -8)) - mouth_glow.size * 0.5
	mouth_glow.pivot_offset = mouth_glow.size * 0.5

func _fit_token(rect: TextureRect, place: Rect2, scale_by: float) -> void:
	var picture := place.size
	if rect.texture != null:
		picture = Vector2(rect.texture.get_size())
	rect.size = picture * scale_by
	rect.position = at(place.position)
	rect.pivot_offset = rect.size * 0.5
	rect.set_meta("home", rect.position)

func token_center(rect: Control) -> Vector2:
	return Vector2(rect.get_meta("home", rect.position)) + rect.size * 0.5

# --- State ----------------------------------------------------------------

func show_state(current: Dictionary) -> void:
	var crucible: Dictionary = current.get("crucible", {})
	var heat := clampi(int(current.get("player", {}).get("heat", 0)), 0, HEAT_STEPS)
	var tints := {}
	for tint in CombatRules.TINTS:
		tints[tint] = CombatRules.crucible_has_tint(crucible, tint)
	var fuses := clampi(int(crucible.get("fuses", 0)), 0, SHOWN_FUSES)
	var animate := primed and is_inside_tree()
	_show_heat(heat, animate)
	for tint in tints:
		var lit: bool = tints[tint]
		var pane: TextureRect = pane_tokens[tint]
		var shine: TextureRect = pane_glows[tint]
		if animate and lit and not shown_tints.get(tint, false):
			_pop_in(pane, 0.15)
			var tween := shine.create_tween()
			tween.tween_interval(0.15)
			tween.tween_property(shine, "modulate:a", 0.95, 0.12)
			tween.tween_property(shine, "modulate:a", PANE_SHINE, 0.7)
		else:
			pane.modulate.a = 1.0 if lit else 0.0
			shine.modulate.a = PANE_SHINE if lit else 0.0
	_show_fuses(fuses, int(crucible.get("free", 0)) > 0, animate)
	shown_heat = heat
	shown_tints = tints
	shown_fuses = fuses
	primed = true
	_show_mouth(heat)

## Lights the first `heat` arch bricks. New ones pop in one after another; cooled ones fade.
func _show_heat(heat: int, animate: bool) -> void:
	for index in range(HEAT_STEPS):
		var stone := heat_tokens[index]
		var lit := index < heat
		var was := index < shown_heat
		if not animate or lit == was:
			if not _stone_busy(index):
				stone.modulate.a = 1.0 if lit else 0.0
				stone.scale = Vector2.ONE
			continue
		if lit:
			_light_stone(index, 0.06 * (index - shown_heat))
		else:
			_cool_stone(index, 0.05 * (shown_heat - 1 - index))

func _stone_busy(index: int) -> bool:
	return _heat_tweens.has(index) and _heat_tweens[index].is_valid() and _heat_tweens[index].is_running()

func _stone_tween(index: int) -> Tween:
	if _heat_tweens.has(index) and _heat_tweens[index].is_valid():
		_heat_tweens[index].kill()
	var tween := heat_tokens[index].create_tween()
	_heat_tweens[index] = tween
	tween.finished.connect(func(): _heat_tweens.erase(index))
	return tween

func _light_stone(index: int, delay: float) -> void:
	var stone := heat_tokens[index]
	var tween := _stone_tween(index)
	tween.tween_interval(maxf(0.0, delay))
	if still:
		tween.tween_property(stone, "modulate:a", 1.0, 0.15)
		return
	tween.tween_callback(func():
		stone.scale = Vector2(1.3, 1.3)
		stone.self_modulate = Color(1.6, 1.5, 1.3))
	tween.tween_property(stone, "modulate:a", 1.0, 0.08)
	tween.parallel().tween_property(stone, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(stone, "self_modulate", Color.WHITE, 0.4)

func _cool_stone(index: int, delay: float) -> void:
	var stone := heat_tokens[index]
	var tween := _stone_tween(index)
	tween.tween_interval(maxf(0.0, delay))
	tween.tween_property(stone, "self_modulate", Color(1.5, 1.4, 1.3), 0.06)
	tween.tween_property(stone, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): stone.self_modulate = Color.WHITE)

func _show_fuses(fuses: int, free: bool, animate: bool) -> void:
	for index in range(SHOWN_FUSES):
		var gather := gather_tokens[index]
		gather.self_modulate = Color(1.25, 1.2, 1.1) if free else Color.WHITE
		var lit := index < fuses
		var was := index < shown_fuses
		if animate and was and not lit:
			_feed_gather(gather)
		elif animate and lit and not was:
			_pop_in(gather, 0.1 * (index - shown_fuses))
		else:
			gather.modulate.a = 1.0 if lit else 0.0

## A spent gather flies into the furnace mouth and melts away.
func _feed_gather(gather: TextureRect) -> void:
	var home: Vector2 = gather.get_meta("home", gather.position)
	var tween := gather.create_tween()
	if still:
		tween.tween_property(gather, "modulate:a", 0.0, 0.3)
		return
	var goal := at(MOUTH) - gather.size * 0.5
	tween.tween_property(gather, "position", goal, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(gather, "scale", Vector2(0.45, 0.45), 0.32)
	tween.tween_property(gather, "modulate:a", 0.0, 0.1)
	tween.tween_callback(func():
		gather.position = home
		gather.scale = Vector2.ONE)

func _pop_in(rect: TextureRect, delay: float) -> void:
	var tween := rect.create_tween()
	tween.tween_interval(maxf(0.0, delay))
	if still:
		tween.tween_property(rect, "modulate:a", 1.0, 0.2)
		return
	tween.tween_callback(func():
		rect.scale = Vector2(1.3, 1.3)
		rect.self_modulate = Color(1.7, 1.7, 1.7))
	tween.tween_property(rect, "modulate:a", 1.0, 0.1)
	tween.parallel().tween_property(rect, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rect, "self_modulate", Color.WHITE, 0.6)

## The mouth glows brighter as Heat builds, and flickers faster close to a vent.
func _show_mouth(heat: int) -> void:
	var level := 0.12 + 0.6 * float(heat) / HEAT_STEPS
	var fast := heat >= HEAT_STEPS - 2
	mouth_glow.modulate = Color(EMBER.lerp(WHITE_HOT, float(heat) / HEAT_STEPS * 0.5), level)
	if still:
		if _flicker != null:
			_flicker.kill()
		mouth_glow.self_modulate = Color.WHITE
		return
	if _flicker != null and _flicker.is_valid() and fast == _flicker_fast:
		return
	if _flicker != null:
		_flicker.kill()
	_flicker_fast = fast
	_flicker = mouth_glow.create_tween().set_loops()
	var beat := 0.22 if fast else 0.6
	_flicker.tween_property(mouth_glow, "self_modulate", Color(1, 1, 1, 0.7), beat).set_trans(Tween.TRANS_SINE)
	_flicker.tween_property(mouth_glow, "self_modulate", Color(1, 1, 1, 1.0), beat * 1.3).set_trans(Tween.TRANS_SINE)

# --- Events ---------------------------------------------------------------

func play_event(event: Dictionary, current: Dictionary, index: int) -> bool:
	var delay := 0.14 * index
	match str(event.get("kind", "")):
		"heat", "opening_heat":
			if int(event.get("amount", 0)) <= 0:
				return false
			burst(EMBER, at(MOUTH + Vector2(0, -30)), 8 + 2 * int(event.amount), 70.0, delay, 40.0, Vector2.UP, 0.6)
			return true
		"fuse":
			_flare(WHITE_HOT, at(MOUTH + Vector2(0, -12)), 70.0, delay + 0.22)
			burst(Color("#ffd27a"), at(MOUTH), 34, 170.0, delay + 0.25, 70.0, Vector2.UP, 0.75)
			ring(Color("#ffcf7a"), at(MOUTH), 70.0, 0.55, delay + 0.25, 3.0)
			flash(Color(0.35, 0.22, 0.08), 0.5, delay + 0.25)
			pulse(1.05, 0.35, delay + 0.25)
			return true
		"tint":
			var tint := str(event.get("tint", ""))
			if not pane_tokens.has(tint):
				return false
			var color: Color = TINT_COLORS[tint]
			var center := token_center(pane_tokens[tint])
			_flare(color.lerp(Color.WHITE, 0.35), center, 64.0, delay + 0.3)
			ring(color, center, 46.0, 0.6, delay + 0.3, 3.0)
			burst(color, center, 18, 90.0, delay + 0.3, 180.0, Vector2.UP, 0.6)
			glow(color, 0.9, delay + 0.3, 0.55)
			return true
		"crucible_spend":
			var spent := int(event.get("amount", 0))
			var heat := clampi(int(current.get("player", {}).get("heat", 0)), 0, HEAT_STEPS)
			for step in range(heat, mini(HEAT_STEPS, heat + spent)):
				burst(STEAM, token_center(heat_tokens[step]), 12, 55.0, delay + 0.04 * (step - heat), 60.0, Vector2.UP, 0.9)
				_flare(STEAM, token_center(heat_tokens[step]), 34.0, delay + 0.04 * (step - heat))
			ring(STEAM, at(ARCH), 52.0, 0.5, delay, 2.0)
			return true
		"tint_draw":
			var gold: TextureRect = pane_tokens.gold
			_flare(TINT_COLORS.gold.lerp(Color.WHITE, 0.3), token_center(gold), 46.0, delay)
			_bump(gold, delay)
			return true
		"fuse_return":
			_flare(Color("#ffe08a"), at(MOUTH + Vector2(0, -12)), 56.0, delay)
			ring(Color("#ffd27a"), at(MOUTH), 48.0, 0.5, delay, 2.0)
			return true
		"vent":
			if event.get("crucible", false):
				_vent(current, delay)
			else:
				# A card's own vent spends all the Heat into one blow.
				burst(EMBER, at(ARCH), 26, 140.0, delay, 120.0, Vector2.UP, 0.6)
				flash(Color(0.4, 0.18, 0.04), 0.4, delay)
			return true
	return false

## The arch flares fully lit, the mouth blasts, the piece shakes, then the arch drains.
func _vent(current: Dictionary, delay: float) -> void:
	var heat := clampi(int(current.get("player", {}).get("heat", 0)), 0, HEAT_STEPS)
	for index in range(HEAT_STEPS):
		var stone := heat_tokens[index]
		var tween := _stone_tween(index)
		tween.tween_interval(delay + 0.025 * index)
		tween.tween_property(stone, "modulate:a", 1.0, 0.08)
		tween.parallel().tween_property(stone, "self_modulate", Color(1.5, 1.35, 1.2), 0.1)
		if index < heat:
			tween.tween_interval(0.5)
			tween.tween_property(stone, "self_modulate", Color.WHITE, 0.4)
		else:
			# Drain from the hottest brick back down to the ones the furnace keeps.
			tween.tween_interval(0.45 + 0.05 * (HEAT_STEPS - 1 - index))
			tween.tween_property(stone, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
			tween.parallel().tween_property(stone, "self_modulate", Color.WHITE, 0.35)
	var boom := delay + 0.32
	var center := at(MOUTH + Vector2(0, -10))
	var side := 190.0 if not still else 120.0
	blast.size = Vector2(side, side)
	blast.pivot_offset = blast.size * 0.5
	blast.position = center - blast.size * 0.5
	blast.scale = Vector2(0.2, 0.2)
	blast.modulate = Color(1, 1, 1, 0)
	var tween := blast.create_tween()
	tween.tween_interval(boom)
	tween.tween_callback(func(): blast.visible = true)
	tween.tween_property(blast, "modulate:a", 1.0, 0.06)
	tween.parallel().tween_property(blast, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(blast, "rotation", 0.35, 0.7)
	tween.tween_property(blast, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		blast.visible = false
		blast.rotation = 0.0)
	flash(Color(0.8, 0.4, 0.1), 0.7, boom)
	shake(7.0, 0.45, boom)
	ring(Color("#ff9a3a"), center, 82.0, 0.7, boom, 5.0)
	ring(Color("#ffe0a0"), center, 58.0, 0.5, boom + 0.05, 3.0)
	burst(Color("#ffb040"), center, 46, 230.0, boom, 180.0, Vector2.UP, 0.9)
	burst(Color("#ff6a1a"), center, 24, 150.0, boom + 0.05, 180.0, Vector2.UP, 0.7)
	glow(Color("#ff8a2a"), 1.2, boom, 1.0)

## A white-hot four-pointed glint, tinted, that blooms and fades at `point`.
func _flare(color: Color, point: Vector2, side: float, delay: float) -> void:
	var glint := TextureRect.new()
	glint.texture = texture("crucible_flare.png")
	glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glint.material = _additive()
	glint.size = Vector2(side, side)
	glint.pivot_offset = glint.size * 0.5
	glint.position = point - glint.size * 0.5
	glint.modulate = Color(color, 0.0)
	glint.scale = Vector2(0.3, 0.3)
	fx.add_child(glint)
	var grow := 1.0 if not still else 0.7
	var tween := glint.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(glint, "modulate:a", 1.0, 0.08)
	tween.parallel().tween_property(glint, "scale", Vector2(grow, grow), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(glint, "rotation", 0.5, 0.6)
	tween.tween_property(glint, "modulate:a", 0.0, 0.4)
	tween.tween_callback(glint.queue_free)

## Briefly brightens and swells a lit token.
func _bump(rect: TextureRect, delay: float) -> void:
	var tween := rect.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(rect, "self_modulate", Color(1.6, 1.5, 1.3), 0.1)
	if not still:
		tween.parallel().tween_property(rect, "scale", Vector2(1.12, 1.12), 0.12)
	tween.tween_property(rect, "self_modulate", Color.WHITE, 0.45)
	tween.parallel().tween_property(rect, "scale", Vector2.ONE, 0.3)
