extends Button
## A playing card: picture window shaped by type, name ribbon, energy stone,
## type plate, rules text and a rarity gem. It is drawn at NATIVE size and
## scaled, so the same card serves the hand, rewards, the shop and the deck.
## The button keeps its place while `face` lifts, grows or tilts, so hovering
## never moves the part the pointer rests on.

const Style = preload("res://scripts/slice/slice_style.gd")
const SliceCard = preload("res://scripts/slice/slice_card.gd")
const CardShader = preload("res://shaders/slice_card.gdshader")
const NATIVE := Vector2(220, 320)
const MARGIN := 18.0
const DEFAULT_SCALE := 0.82
const TEXT_TOP := 188.0
const TEXT_WIDTH := 184.0
const TEXT_HEIGHT := 117.0
const BODY_FONT := 17
const SMALLEST_FONT := 12
const LINE_GAP := -3
const RARITY_GEM := {"common": Color("#a9b2bb"), "uncommon": Color("#49b6ea"), "rare": Color("#ffc23d"), "special": Color("#b684ea")}
const KEYWORDS := ["Block", "Vulnerable", "Weak", "Strength", "Dexterity", "Poison", "Scorch", "Exhaust", "Retain", "Ethereal",
	"Energy", "Heat", "Temper", "Tempered", "Quench", "Follow", "Followed", "Pattern", "Pupate", "Omen", "Omens", "Unseal", "Far",
	"Wax", "Set", "Kept", "Cold", "Alight", "Dimmed", "Cracked", "Fulfilled", "Held", "Wind", "Brimming", "Festering", "Pealing",
	"Aligned", "Annealed", "Rechart", "Recast", "Burn", "Shatter", "Vent", "Glaze", "Copper Splinter", "Copper Splinters",
	"Glass Shard", "Glass Shards", "Dust Mote", "Dust Motes", "Unplayable"]
## Cards whose condition is met now glow in their keyword's own color.
const READY_COLORS := {"Follow": Color("#eec180"), "Temper": Color("#7de5d8"), "Cold": Color("#a9d4ff"), "Alight": Color("#ff9d66"),
	"Dimmed": Color("#b79be0"), "Fulfilled": Color("#f4e08a"), "Held": Color("#e8a86f"), "Kept": Color("#9fc6d8"),
	"Cracked": Color("#e7b7a0"), "Brimming": Color("#ffc46b"), "Festering": Color("#a8d47a"), "Pealing": Color("#e8d9a0"),
	"Aligned": Color("#9fb8f0"), "Annealed": Color("#d9c7b0"), "Unseal": Color("#c5b8ff")}

static var _keyword_pattern: RegEx

## Sent when the player tries to play this card while it cannot be played.
signal refused

var card: Dictionary
var effect_lines: String
var highlighted := false
var ready_keyword := ""
var reduce_motion := false
var card_scale := DEFAULT_SCALE
## False where a container such as the hand moves the face itself.
var moves_itself := true
## Shows the rules glow of a playable card in hand.
var glows := false
## In hand, a card the player cannot afford shows its cost in red; one held back
## for another reason shows it dimmed.
var short_of_energy := false
var face: Control
var plate: ColorRect
var shade: ShaderMaterial
var heading: Label
var cost_label: Label
var type_label: Label
var body: RichTextLabel
var body_font := BODY_FONT
var glide: Tween
var shake: Tween

func configure(definition: Dictionary, effect_text: String, available: bool, selected: bool, still: bool,
		ready := "") -> void:
	card = definition
	effect_lines = effect_text
	disabled = not available
	highlighted = selected
	ready_keyword = ready if available else ""
	reduce_motion = still

func _ready() -> void:
	custom_minimum_size = NATIVE * card_scale
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not disabled else Control.CURSOR_ARROW
	var tags := keyword_tags(card)
	accessibility_name = "%s. %s energy. %s" % [card.name, cost_text(card), effect_lines.replace("\n", ". ")]
	if not ready_keyword.is_empty():
		accessibility_name += ". %s ready" % ready_keyword
	for tag in tags:
		accessibility_name += ". " + tag
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_build_face(tags)
	mouse_entered.connect(_sync_face)
	mouse_exited.connect(_sync_face)
	focus_entered.connect(_sync_face)
	focus_exited.connect(_sync_face)
	gui_input.connect(_on_gui_input)
	_sync_face()

# The cost as printed: X cards spend whatever is left, and a fused X card pays its other half first.
static func cost_text(definition: Dictionary) -> String:
	if not definition.get("x", false):
		return str(definition.cost)
	return "X" if int(definition.cost) == 0 else "%d+X" % definition.cost

## A click, or Accept, on a card that cannot be played asks why instead of
## doing nothing.
func _on_gui_input(event: InputEvent) -> void:
	if not disabled:
		return
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if clicked or (event is InputEventKey and event.is_action_pressed("ui_accept")) \
			or (event is InputEventJoypadButton and event.is_action_pressed("ui_accept")):
		refused.emit()
		accept_event()

## A short shake, with the cost flashing red when Energy is what is missing.
func refuse(red_cost: bool) -> void:
	if red_cost and is_instance_valid(cost_label):
		cost_label.pivot_offset = cost_label.size * 0.5
		cost_label.modulate = Color(1.8, 0.45, 0.4)
		var flash := cost_label.create_tween().set_parallel()
		flash.tween_property(cost_label, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_QUAD)
		if not reduce_motion:
			cost_label.scale = Vector2.ONE * 1.35
			flash.tween_property(cost_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if reduce_motion:
		return
	if shake != null and shake.is_valid():
		shake.kill()
	var home := position
	shake = create_tween()
	for nudge in [-10.0, 9.0, -7.0, 5.0, -3.0, 0.0]:
		shake.tween_property(self, "position:x", home.x + nudge, 0.035)

static func keyword_tags(definition: Dictionary) -> Array[String]:
	var tags: Array[String] = []
	for keyword in ["unplayable", "ethereal", "retain", "exhaust"]:
		if definition.get(keyword, false):
			tags.append(keyword.capitalize())
	if not str(definition.get("form", "")).is_empty():
		tags.append(str(definition.form).capitalize())
	return tags

func _build_face(tags: Array[String]) -> void:
	face = Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = NATIVE
	face.pivot_offset = NATIVE * 0.5
	face.scale = Vector2.ONE * card_scale
	face.position = NATIVE * (card_scale - 1.0) * 0.5
	add_child(face)
	plate = ColorRect.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = -Vector2.ONE * MARGIN
	plate.size = NATIVE + Vector2.ONE * MARGIN * 2.0
	shade = ShaderMaterial.new()
	shade.shader = CardShader
	plate.material = shade
	face.add_child(plate)
	var kind: String = card.type
	var rarity: String = card.get("rarity", "basic")
	_paint(kind, rarity)
	var cost_tint := Style.INK
	if disabled:
		# In hand, red means short of Energy; a card held back for another reason is dimmed.
		cost_tint = Style.DOWN if moves_itself or short_of_energy else Color("#a39a8c")
	cost_label = _line(cost_text(card) if not card.get("unplayable", false) else "–", "number", 30,
		cost_tint, 8, Rect2(2, 3, 44, 44))
	var length: int = card.name.length()
	heading = _line(card.name, "title", 19 if length <= 11 else (17 if length <= 14 else (15 if length <= 17 else 13)),
		Style.UP if card.name.ends_with("+") else Style.INK, 6, Rect2(46, 17, 162, 30))
	type_label = _line(kind.capitalize(), "body", 12, Style.INK, 4, Rect2(72, 166, 76, 18))
	var wording := effect_lines
	if not tags.is_empty():
		wording += "\n" + " · ".join(tags)
	body_font = BODY_FONT
	while body_font > SMALLEST_FONT and text_height(wording, body_font) > TEXT_HEIGHT:
		body_font -= 1
	body = Style.rich(body_font)
	body.add_theme_constant_override("line_separation", LINE_GAP)
	body.text = "[center]" + color_keywords(wording) + "[/center]"
	body.size = Vector2(TEXT_WIDTH, TEXT_HEIGHT)
	body.position = Vector2((NATIVE.x - TEXT_WIDTH) * 0.5, TEXT_TOP + maxf(0.0, (TEXT_HEIGHT - text_height(wording, body_font)) * 0.5))
	face.add_child(body)
	if not ready_keyword.is_empty():
		var tag := _line(ready_keyword, "title", 17, READY_COLORS.get(ready_keyword, Style.GOLD), 7, Rect2(20, -26, 180, 24))
		tag.name = "ReadyTag"

func _paint(kind: String, rarity: String) -> void:
	shade.set_shader_parameter("card_height", NATIVE.y)
	shade.set_shader_parameter("window_middle", 111.0)
	shade.set_shader_parameter("window_half", 59.0)
	shade.set_shader_parameter("plaque_middle", 175.0)
	shade.set_shader_parameter("text_top", 185.0)
	shade.set_shader_parameter("art", SliceCard.art_for(art_id()))
	shade.set_shader_parameter("body_color", Style.TYPE_BODY.get(kind, Style.TYPE_BODY.skill))
	shade.set_shader_parameter("rim_color", Style.TYPE_RIM.get(kind, Style.TYPE_RIM.skill))
	shade.set_shader_parameter("banner_color", Style.RARITY_BANNER.get(rarity, Style.RARITY_BANNER.common))
	shade.set_shader_parameter("gem_color", RARITY_GEM.get(rarity, Color.TRANSPARENT))
	shade.set_shader_parameter("window_shape", {"attack": 0, "skill": 1, "power": 2}.get(kind, 1))
	shade.set_shader_parameter("affordable", 0.0 if disabled else 1.0)
	shade.set_shader_parameter("dim", 1.0 if disabled else 0.0)
	if not ready_keyword.is_empty():
		shade.set_shader_parameter("glow_color", READY_COLORS.get(ready_keyword, Style.GOLD))

func art_id() -> String:
	return str(card.get("card", card.get("id", "")))

static func text_height(wording: String, font_size: int) -> float:
	var paragraph := TextParagraph.new()
	paragraph.width = TEXT_WIDTH
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(wording, Style.font("body"), font_size)
	return paragraph.get_size().y + maxi(0, paragraph.get_line_count() - 1) * LINE_GAP

## Marks each rules keyword in gold. The wording itself never changes.
static func color_keywords(wording: String) -> String:
	if _keyword_pattern == null:
		_keyword_pattern = RegEx.new()
		var longest_first := KEYWORDS.duplicate()
		longest_first.sort_custom(func(a, b): return a.length() > b.length())
		_keyword_pattern.compile("\\b(" + "|".join(longest_first) + ")\\b")
	return _keyword_pattern.sub(wording.replace("[", "[lb]"), "[color=%s]$1[/color]" % Style.hex(Style.KEYWORD), true)

func _line(value: String, font: String, font_size: int, tint: Color, outline: int, area: Rect2) -> Label:
	var label := Style.label(value, font, font_size, tint, outline)
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(label)
	return label

## In hand the card's note is shown beside the raised card, so the pointer's
## tooltip would only cover the card.
func _get_tooltip(_at_position: Vector2) -> String:
	return tooltip_text if moves_itself else ""

func is_raised() -> bool:
	return is_hovered() or has_focus()

func _sync_face() -> void:
	shade.set_shader_parameter("playable", 1.0 if glows and not disabled else 0.0)
	shade.set_shader_parameter("highlight", 1.0 if highlighted or (is_raised() and not disabled) else 0.0)
	if not moves_itself:
		return
	if glide != null and glide.is_valid():
		glide.kill()
	var size_now := Vector2.ONE * card_scale * (1.05 if is_raised() and not disabled else 1.0)
	z_index = 1 if is_raised() else 0
	if reduce_motion:
		face.scale = size_now
	else:
		glide = create_tween()
		glide.tween_property(face, "scale", size_now, 0.12).set_trans(Tween.TRANS_QUAD)
