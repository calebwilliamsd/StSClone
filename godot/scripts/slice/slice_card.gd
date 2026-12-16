extends Control
## One card in the vertical slice. The hand moves cards by setting a target
## transform; the card eases toward it every frame, so draws, fans, plays and
## discards all share one smooth motion model.

const Style = preload("res://scripts/slice/slice_style.gd")
const CardShader = preload("res://shaders/slice_card.gdshader")
const SIZE := Vector2(220, 300)
const MARGIN := 18.0
const ART_DIRECTORY := "res://assets/slice/art/"

var uid := -1
var card: Dictionary = {}
var face: ColorRect
var face_material: ShaderMaterial
var cost_label: Label
var name_label: Label
var type_label: Label
var description: RichTextLabel
var text_holder: VBoxContainer

var target_position := Vector2.ZERO
var target_rotation := 0.0
var target_scale := 0.7
var follow_speed := 13.0
var delay := 0.0
var leaving := false
var free_on_arrival := false
var playable := false
var highlight := 0.0
var dissolve := 0.0
var trail: CPUParticles2D
var trail_color := Color(1.0, 0.7, 0.35)

static var _art_cache := {}

static func art_for(card_id: String) -> Texture2D:
	if _art_cache.has(card_id):
		return _art_cache[card_id]
	var texture: Texture2D
	for extension in [".png", ".jpg"]:
		if ResourceLoader.exists(ART_DIRECTORY + card_id + extension):
			texture = load(ART_DIRECTORY + card_id + extension)
			break
	if texture == null:
		texture = _fallback_art(card_id)
	_art_cache[card_id] = texture
	return texture

static func _fallback_art(card_id: String) -> Texture2D:
	var gradient := Gradient.new()
	var tint := Color.from_hsv(float(hash(card_id) % 360) / 360.0, 0.45, 0.55)
	gradient.colors = PackedColorArray([tint.darkened(0.6), tint])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.45)
	texture.fill_to = Vector2(1.1, 1.1)
	return texture

func _init() -> void:
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = ColorRect.new()
	face.position = -Vector2.ONE * MARGIN
	face.size = SIZE + Vector2.ONE * MARGIN * 2.0
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_material = ShaderMaterial.new()
	face_material.shader = CardShader
	face.material = face_material
	add_child(face)
	cost_label = Style.label("", "number", 30, Style.INK, 8)
	cost_label.position = Vector2(2, 3)
	cost_label.size = Vector2(44, 44)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(cost_label)
	name_label = Style.label("", "title", 19, Style.INK, 6)
	name_label.position = Vector2(44, 17)
	name_label.size = Vector2(150, 30)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(name_label)
	type_label = Style.label("", "body", 11, Style.INK, 4)
	type_label.position = Vector2(77, 171)
	type_label.size = Vector2(66, 18)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(type_label)
	text_holder = VBoxContainer.new()
	text_holder.position = Vector2(16, 193)
	text_holder.size = Vector2(188, 94)
	text_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	text_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text_holder)
	description = Style.rich(16)
	description.custom_minimum_size.x = 188
	text_holder.add_child(description)
	trail = CPUParticles2D.new()
	trail.position = SIZE * 0.5
	trail.amount = 40
	trail.lifetime = 0.45
	trail.local_coords = false
	trail.emitting = false
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	trail.emission_rect_extents = SIZE * 0.35
	trail.gravity = Vector2(0, -60)
	trail.initial_velocity_min = 10.0
	trail.initial_velocity_max = 40.0
	trail.scale_amount_min = 3.0
	trail.scale_amount_max = 7.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1.0, 0.85, 0.5, 0.9), Color(1.0, 0.45, 0.15, 0.0)])
	trail.color_ramp = fade
	trail.show_behind_parent = true
	add_child(trail)

func setup(card_uid: int, definition: Dictionary, card_id: String) -> void:
	uid = card_uid
	card = definition
	var kind: String = definition.get("type", "skill")
	face_material.set_shader_parameter("art", art_for(card_id))
	face_material.set_shader_parameter("body_color", Style.TYPE_BODY.get(kind, Style.TYPE_BODY.skill))
	face_material.set_shader_parameter("rim_color", Style.TYPE_RIM.get(kind, Style.TYPE_RIM.skill))
	var rarity: String = definition.get("rarity", "basic")
	face_material.set_shader_parameter("banner_color", Style.RARITY_BANNER.get(rarity, Style.RARITY_BANNER.common))
	face_material.set_shader_parameter("window_shape", {"attack": 0, "skill": 1, "power": 2}.get(kind, 1))
	name_label.text = definition.name
	var length: int = definition.name.length()
	name_label.label_settings = Style.settings("title", 19 if length <= 11 else (17 if length <= 14 else 15),
		Style.UP if definition.name.ends_with("+") else Style.INK, 6)
	type_label.text = kind.capitalize()
	cost_label.text = str(definition.cost)

func show_back(enabled: bool) -> void:
	face_material.set_shader_parameter("back", 1.0 if enabled else 0.0)
	for child in [cost_label, name_label, type_label, text_holder]:
		child.visible = not enabled

func refresh(text: String, can_play: bool, affordable: bool) -> void:
	description.text = text
	playable = can_play
	face_material.set_shader_parameter("affordable", 1.0 if affordable else 0.0)
	cost_label.label_settings = Style.settings("number", 30, Style.INK if affordable else Style.DOWN, 8)

func snap() -> void:
	position = target_position - pivot_offset
	rotation = target_rotation
	scale = Vector2.ONE * target_scale

func center() -> Vector2:
	return position + pivot_offset

func contains(point: Vector2) -> bool:
	var local := (point - center()).rotated(-rotation) / scale.x
	return absf(local.x) <= SIZE.x * 0.5 and absf(local.y) <= SIZE.y * 0.5

func arrived() -> bool:
	return center().distance_to(target_position) < 6.0 and absf(scale.x - target_scale) < 0.03

func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	var blend := 1.0 - exp(-follow_speed * delta)
	var now := center().lerp(target_position, blend)
	position = now - pivot_offset
	rotation = lerp_angle(rotation, target_rotation, blend)
	scale = Vector2.ONE * lerpf(scale.x, target_scale, blend)
	face_material.set_shader_parameter("playable", 1.0 if playable and not leaving else 0.0)
	face_material.set_shader_parameter("highlight", highlight)
	face_material.set_shader_parameter("dissolve", dissolve)
	trail.emitting = leaving and not arrived() and modulate.a > 0.2
	if free_on_arrival and arrived():
		queue_free()
