extends Control
## The vertical slice: one complete, polished boss fight. Combat rules come
## from CombatRules unchanged; this script only presents them.

signal command_presented(command: Dictionary)
signal fight_over(result: String)

const Stage = preload("res://scripts/combat_stage.gd")
const SliceModels = preload("res://scripts/slice/slice_models.gd")
const SliceCard = preload("res://scripts/slice/slice_card.gd")
const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")
const Text = preload("res://scripts/slice/slice_text.gd")
const Audio = preload("res://scripts/slice/slice_audio.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Music = preload("res://scripts/music_player.gd")
const Characters = preload("res://scripts/characters.gd")
const OrbShader = preload("res://shaders/slice_orb.gdshader")
const MenuScene = "res://scenes/act_screen.tscn"

const ENCOUNTER := "carillon_trial"
const START_HP := 52
const MAX_HP := 64
const DECK := [
	"bellHammer", "bellHammer", "bellHammer", "closeShutters", "closeShutters", "hookAndBrace",
	"hushCloth", "markTheSeam", "tearTheClapper", "woundUp", "forkedClapper", "hangingWeight",
	"ringTheFault", "crownTheClapper"
]
const RELICS := ["copperLatch"]
const POTIONS := ["sparkVial"]
const REWARD_CARDS := ["ratchetStep", "latchkey", "rushwork"]
const HIT_SPACING := 0.25
const IMPACT_TIME := 0.20
const HAND_RISE := 300.0

var rules: CombatRules
var combat: Dictionary = {}
var definitions: Dictionary = {}
var seed_value := 10
var stage
var audio
var phase := "intro"
var reduced_motion := false
var instant := false

var cards := {}
var hand_order: Array = []
var hovered_uid := -1
var held_uid := -1
var held_by_click := false
var press_point := Vector2.ZERO
var mouse := Vector2.ZERO
var targeting_index := -1
var timeline_revision := 0
var settled_at := 0.0
var clock := 0.0

var shown_actors := {}
var view: Dictionary = {}

var overlay: Control
var plates_layer: Control
var plates := {}
var hand_layer: Control
var fx_layer: Control
var top_bar: Control
var hp_text: Label
var gold_text: Label
var potion_buttons: Array[Control] = []
var relic_row: HBoxContainer
var deck_count: Label
var orb: Control
var orb_label: Label
var draw_pile: Control
var draw_count: Label
var discard_pile: Control
var discard_count: Label
var exhaust_pile: Control
var exhaust_count: Label
var end_button: Control
var end_label: Label
var end_hover := false
var banner: Control
var banner_title: Label
var banner_subtitle: Label
var tooltip: PanelContainer
var tip_text: RichTextLabel
var speech: PanelContainer
var speech_label: Label
var screen_overlay: Control
var motion_toggle: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	rules = CombatRules.new()
	definitions = GameContent.cards()
	instant = "--instant" in OS.get_cmdline_user_args()
	reduced_motion = Settings.apply_saved(get_window()).reduced_motion
	audio = Audio.new()
	add_child(audio)
	_build()
	if reduced_motion:
		stage.set_reduced_motion(true)
	start_fight(seed_value)

# Fight lifecycle --------------------------------------------------------------

func start_fight(new_seed: int) -> void:
	seed_value = new_seed
	timeline_revision += 1
	for uid in cards:
		cards[uid].queue_free()
	cards.clear()
	hand_order.clear()
	hovered_uid = -1
	held_uid = -1
	for child in screen_overlay.get_children():
		child.queue_free()
	screen_overlay.hide()
	combat = rules.start({
		"seed": seed_value, "encounter": ENCOUNTER, "character": Characters.BELLKEEPER,
		"deck": DECK.duplicate(), "relics": RELICS.duplicate(), "potions": POTIONS.duplicate(),
		"hp": START_HP, "maxHp": MAX_HP
	})
	stage.slice_models = SliceModels.available()
	stage.set_encounter(combat.encounter, combat.enemies, true, Characters.BELLKEEPER)
	stage.use_cinematic_frame()
	view = rules.view(combat)
	_snap_actors(view)
	_build_plates()
	_refresh_hud()
	phase = "intro"
	audio.start_ambience()
	Music.request("boss")
	if instant:
		_begin_player_turn(true)
		return
	stage.intro_dolly(2.6)
	audio.play("boss_intro", 0.0)
	_show_banner(view.enemies[0].name, "Boss of the Drowned Belfry", 2.0, Style.GOLD)
	await _wait(2.3)
	_begin_player_turn(true)

func _begin_player_turn(first: bool) -> void:
	if combat.result != null:
		return
	if not first or not instant:
		audio.play("turn_bell", 0.02)
		_show_banner("Your Turn", "Turn %d" % view.turn, 1.0, Style.INK)
	_sync_hand(true)
	phase = "player"
	_refresh_hud()

func _wait(seconds: float) -> void:
	if instant or seconds <= 0.0:
		await get_tree().process_frame
		return
	await get_tree().create_timer(seconds).timeout

# Building the interface -------------------------------------------------------

func _build() -> void:
	stage = Stage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 axis = (UV - vec2(0.5, 0.45)) * vec2(1.6, 1.25);
	float edge = smoothstep(0.55, 1.25, length(axis));
	float floor_band = smoothstep(0.62, 1.0, UV.y) * 0.55;
	COLOR = vec4(0.02, 0.015, 0.03, clamp(edge * 0.75 + floor_band, 0.0, 0.85));
}
"""
	vignette.material = shade
	add_child(vignette)
	plates_layer = Control.new()
	plates_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plates_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plates_layer)
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	_build_top_bar()
	_build_corners()
	hand_layer = Control.new()
	hand_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hand_layer)
	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	_build_banner()
	_build_tooltip()
	screen_overlay = Control.new()
	screen_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_overlay.hide()
	add_child(screen_overlay)

func _icon_control(draw_callable: Callable, icon_size: Vector2) -> Control:
	var icon := Control.new()
	icon.custom_minimum_size = icon_size
	icon.size = icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func(): draw_callable.call(icon, icon.size * 0.5, minf(icon.size.x, icon.size.y)))
	return icon

func _build_top_bar() -> void:
	top_bar = Control.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.custom_minimum_size.y = 58
	top_bar.size.y = 58
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.draw.connect(func():
		var width := top_bar.size.x
		top_bar.draw_rect(Rect2(0, 0, width, 54), Color(0.06, 0.05, 0.07, 0.92))
		top_bar.draw_rect(Rect2(0, 54, width, 3), Color("#7a5a34"))
		top_bar.draw_rect(Rect2(0, 57, width, 2), Color(0, 0, 0, 0.5))
		for x in range(0, int(width), 6):
			top_bar.draw_line(Vector2(x, 0), Vector2(x + 30, 54), Color(1, 1, 1, 0.012), 1.0))
	add_child(top_bar)
	var row := HBoxContainer.new()
	row.position = Vector2(18, 6)
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(row)
	row.add_child(Style.label("The Bellkeeper", "title", 24, Style.INK))
	row.add_child(_icon_control(Icons.heart, Vector2(34, 40)))
	hp_text = Style.label("64/64", "number", 24, Color("#ff8c7a"))
	row.add_child(hp_text)
	row.add_child(_icon_control(Icons.coin, Vector2(34, 40)))
	gold_text = Style.label("112", "number", 24, Style.GOLD)
	row.add_child(gold_text)
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 16
	row.add_child(spacer)
	for slot in range(3):
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(40, 42)
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		holder.draw.connect(_draw_potion_slot.bind(holder, slot))
		holder.gui_input.connect(_potion_input.bind(slot))
		holder.mouse_entered.connect(_potion_hover.bind(slot, true))
		holder.mouse_exited.connect(_potion_hover.bind(slot, false))
		row.add_child(holder)
		potion_buttons.append(holder)
	var center_title := Style.label("Floor 16  ·  The Drowned Belfry", "title", 20, Style.INK_DIM)
	center_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	center_title.position = Vector2(-120, 14)
	center_title.size = Vector2(340, 30)
	center_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_bar.add_child(center_title)
	var right := HBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(-330, 6)
	right.size = Vector2(312, 44)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 14)
	top_bar.add_child(right)
	motion_toggle = _top_button("Motion: Reduced" if reduced_motion else "Motion: Full", func():
		reduced_motion = not reduced_motion
		stage.set_reduced_motion(reduced_motion)
		motion_toggle.text = "Motion: Reduced" if reduced_motion else "Motion: Full")
	right.add_child(motion_toggle)
	var deck_holder := _top_button("", _show_pile.bind("deck"))
	deck_holder.custom_minimum_size = Vector2(54, 42)
	deck_holder.text = ""
	deck_holder.draw.connect(func():
		Icons.deck(deck_holder, Vector2(22, 22), 40)
		deck_holder.draw_string(Style.font("number"), Vector2(30, 38), str(DECK.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.INK))
	right.add_child(deck_holder)
	right.add_child(_top_button("Menu", func(): get_tree().change_scene_to_file(MenuScene)))
	relic_row = HBoxContainer.new()
	relic_row.position = Vector2(16, 64)
	relic_row.add_theme_constant_override("separation", 6)
	relic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(relic_row)

func _top_button(text: String, action: Callable) -> Label:
	var button := Style.label(text, "title", 18, Style.INK_DIM, 5)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size.y = 42
	button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.mouse_entered.connect(func():
		button.label_settings.font_color = Style.GOLD
		audio.play("card_hover"))
	button.mouse_exited.connect(func(): button.label_settings.font_color = Style.INK_DIM)
	button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			audio.play("button")
			action.call())
	return button

func _build_corners() -> void:
	orb = Control.new()
	orb.size = Vector2(150, 150)
	orb.mouse_filter = Control.MOUSE_FILTER_STOP
	var orb_face := ColorRect.new()
	orb_face.size = orb.size
	orb_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var orb_material := ShaderMaterial.new()
	orb_material.shader = OrbShader
	orb_face.material = orb_material
	orb.add_child(orb_face)
	orb_label = Style.label("3/3", "number", 36, Style.INK, 9)
	orb_label.size = orb.size
	orb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orb_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	orb.add_child(orb_label)
	orb.mouse_entered.connect(_show_tooltip.bind("Energy", Text.KEYWORDS["Energy"], orb))
	orb.mouse_exited.connect(_hide_tooltip)
	add_child(orb)
	draw_pile = _pile_control("draw", Color("#2d4a55"))
	draw_count = draw_pile.get_node("Count")
	discard_pile = _pile_control("discard", Color("#4a2d2d"))
	discard_count = discard_pile.get_node("Count")
	exhaust_pile = _pile_control("exhaust", Color("#3a3342"))
	exhaust_count = exhaust_pile.get_node("Count")
	end_button = Control.new()
	end_button.size = Vector2(176, 66)
	end_button.mouse_filter = Control.MOUSE_FILTER_STOP
	end_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	end_button.draw.connect(_draw_end_button)
	end_button.mouse_entered.connect(func():
		end_hover = true
		audio.play("card_hover")
		end_button.queue_redraw())
	end_button.mouse_exited.connect(func():
		end_hover = false
		end_button.queue_redraw())
	end_button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			end_turn())
	end_label = Style.label("End Turn", "title", 24, Style.INK, 7)
	end_label.size = end_button.size
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_button.add_child(end_label)
	add_child(end_button)

func _pile_control(kind: String, tint: Color) -> Control:
	var pile := Control.new()
	pile.size = Vector2(84, 84)
	pile.mouse_filter = Control.MOUSE_FILTER_STOP
	pile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pile.draw.connect(func():
		pile.draw_circle(pile.size * 0.5, 38, Color(0.05, 0.04, 0.06, 0.85))
		pile.draw_arc(pile.size * 0.5, 38, 0, TAU, 40, Color("#7a5a34"), 3.0, true)
		Icons.deck(pile, pile.size * 0.5, 54, tint))
	var count := Style.label("0", "number", 22, Style.INK, 7)
	count.name = "Count"
	count.position = Vector2(48, 50)
	count.size = Vector2(40, 30)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile.add_child(count)
	var names := {"draw": "Draw Pile", "discard": "Discard Pile", "exhaust": "Exhausted"}
	var notes := {
		"draw": "Cards you will draw. Click to view them in a sorted order.",
		"discard": "Cards you have played or discarded. Shuffled into the draw pile when it runs out.",
		"exhaust": "Cards removed for the rest of this combat."
	}
	pile.mouse_entered.connect(_show_tooltip.bind(names[kind], notes[kind], pile))
	pile.mouse_exited.connect(_hide_tooltip)
	pile.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			audio.play("button")
			_show_pile(kind))
	add_child(pile)
	return pile

func _build_banner() -> void:
	banner = Control.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	banner.draw.connect(func():
		var mid := banner.size.y * 0.40
		for i in range(24):
			var t := float(i) / 23.0
			var band := 64.0 * (1.0 - t)
			banner.draw_rect(Rect2(0, mid - band, banner.size.x, band * 2.0), Color(0.02, 0.015, 0.03, 0.05))
		banner.draw_rect(Rect2(0, mid - 52, banner.size.x, 2), Color(0.95, 0.75, 0.4, 0.5))
		banner.draw_rect(Rect2(0, mid + 50, banner.size.x, 2), Color(0.95, 0.75, 0.4, 0.5)))
	add_child(banner)
	banner_title = Style.label("", "title", 58, Style.INK, 10)
	banner_title.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(banner_title)
	banner_subtitle = Style.label("", "title", 22, Style.INK_DIM, 6)
	banner_subtitle.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	banner_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(banner_subtitle)

func _build_tooltip() -> void:
	tooltip = PanelContainer.new()
	tooltip.add_theme_stylebox_override("panel", Style.panel(Color(0.07, 0.06, 0.08, 0.95), Color("#8a6a3a"), 2, 8))
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.custom_minimum_size.x = 250
	tip_text = Style.rich(15, Style.INK, 3)
	tip_text.custom_minimum_size.x = 238
	tooltip.add_child(tip_text)
	tooltip.hide()
	add_child(tooltip)
	speech = PanelContainer.new()
	speech.add_theme_stylebox_override("panel", Style.panel(Color(0.95, 0.91, 0.82, 0.96), Color("#2a1d14"), 3, 14))
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech_label = Style.label("", "title", 18, Color("#2a1d14"), 0)
	speech.add_child(speech_label)
	speech.modulate.a = 0.0
	add_child(speech)

func _build_plates() -> void:
	for child in plates_layer.get_children():
		child.queue_free()
	plates.clear()
	for index in range(-1, combat.enemies.size()):
		var plate := Control.new()
		plate.size = Vector2(230, 90)
		plate.mouse_filter = Control.MOUSE_FILTER_PASS
		plate.draw.connect(_draw_plate.bind(plate, index))
		plate.mouse_entered.connect(_plate_hover.bind(index, true))
		plate.mouse_exited.connect(_plate_hover.bind(index, false))
		plates_layer.add_child(plate)
		plates[index] = plate
		if index >= 0:
			var intent := Control.new()
			intent.size = Vector2(120, 80)
			intent.mouse_filter = Control.MOUSE_FILTER_PASS
			intent.draw.connect(_draw_intent.bind(intent, index))
			intent.mouse_entered.connect(_intent_hover.bind(index, intent, true))
			intent.mouse_exited.connect(_intent_hover.bind(index, intent, false))
			plates_layer.add_child(intent)
			plates["intent%d" % index] = intent
	for child in relic_row.get_children():
		child.queue_free()
	for relic in view.relics:
		var icon := _icon_control(Icons.latch, Vector2(48, 48))
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.mouse_entered.connect(_show_tooltip.bind(relic.name, relic.description, icon))
		icon.mouse_exited.connect(_hide_tooltip)
		relic_row.add_child(icon)

# Displayed state --------------------------------------------------------------

func _snap_actors(source: Dictionary) -> void:
	shown_actors[-1] = {"hp": source.player.hp, "max": source.player.maxHp, "block": source.player.block,
		"ghost": float(source.player.hp)}
	for index in range(source.enemies.size()):
		var enemy: Dictionary = source.enemies[index]
		var ghost: float = shown_actors.get(index, {}).get("ghost", float(enemy.hp))
		shown_actors[index] = {"hp": enemy.hp, "max": enemy.maxHp, "block": enemy.block, "ghost": ghost}
	if shown_actors[-1].ghost < shown_actors[-1].hp:
		shown_actors[-1].ghost = float(shown_actors[-1].hp)

func _refresh_hud() -> void:
	var player: Dictionary = shown_actors[-1]
	hp_text.text = "%d/%d" % [player.hp, player.max]
	orb_label.text = "%d/3" % view.energy
	orb.get_child(0).material.set_shader_parameter("charge", clampf(float(view.energy) / 3.0, 0.0, 1.0))
	draw_count.text = str(view.counts.draw)
	discard_count.text = str(view.counts.discard)
	exhaust_count.text = str(view.counts.exhaust)
	exhaust_pile.visible = view.counts.exhaust > 0
	end_label.text = "End Turn" if phase != "enemy" else "Enemy Turn"
	end_button.queue_redraw()
	for slot in potion_buttons:
		slot.queue_redraw()
	for key in plates:
		plates[key].queue_redraw()
	_refresh_cards()

# Hand -------------------------------------------------------------------------

func _hand_card(uid: int) -> Dictionary:
	for item in view.hand:
		if item.uid == uid:
			return item
	return {}

func _card_id(uid: int) -> String:
	for pile in combat.piles.values():
		for instance in pile:
			if instance.uid == uid:
				return instance.card
	return ""

func _sync_hand(from_draw: bool) -> void:
	var current: Array = view.hand.map(func(item): return item.uid)
	var stagger := 0.0
	for uid in current:
		if cards.has(uid):
			continue
		var item := _hand_card(uid)
		var card: Control = SliceCard.new()
		hand_layer.add_child(card)
		card.setup(uid, item, _card_id(uid))
		var created: bool = item.get("card", "") == "copperSplinter" and not from_draw
		card.target_position = (orb.position + Vector2(260, -40)) if created else draw_pile.position + draw_pile.size * 0.5
		card.target_scale = 0.08
		card.target_rotation = -0.6
		card.snap()
		card.delay = stagger
		if not instant:
			get_tree().create_timer(stagger).timeout.connect(func(): audio.play("card_draw", 0.12))
		stagger += 0.09
		cards[uid] = card
	hand_order = current
	_refresh_cards()
	_layout_hand()

func _refresh_cards() -> void:
	if view.is_empty():
		return
	var enemy: Variant = view.enemies[targeting_index] if targeting_index >= 0 else (view.enemies[0] if view.enemies.size() == 1 else null)
	for uid in hand_order:
		if not cards.has(uid):
			continue
		var item := _hand_card(uid)
		if item.is_empty():
			continue
		# Blood Price (a boss relic) pays the Energy a card lacks in HP.
		var affordable: bool = int(item.cost) <= int(view.energy) or item.has("blood_price")
		var legal := phase == "player" and _playable(item)
		cards[uid].refresh(Text.describe(item, view.player, enemy, definitions), legal, affordable)

func _playable(item: Dictionary) -> bool:
	var command := {"type": "play", "uid": item.uid}
	if item.target:
		for index in range(view.enemies.size()):
			if view.enemies[index].hp > 0:
				command["target"] = index
				break
	return rules.rejection(combat, command) == null

func _fan_slot(index: int, count: int) -> Dictionary:
	var width := size.x
	var spacing := minf(136.0, 700.0 / maxf(1.0, count - 1)) if count > 1 else 0.0
	var mid := (count - 1) * 0.5
	var offset := index - mid
	var x := width * 0.5 + offset * spacing
	var y := size.y - 74.0 + absf(offset) * absf(offset) * 3.6
	return {"position": Vector2(x, y), "rotation": deg_to_rad(offset * 3.2), "scale": 0.64}

func _layout_hand() -> void:
	var count := hand_order.size()
	var hover_index := hand_order.find(hovered_uid)
	for index in range(count):
		var uid: int = hand_order[index]
		if not cards.has(uid):
			continue
		var card: Control = cards[uid]
		if card.leaving:
			continue
		var slot := _fan_slot(index, count)
		card.target_position = slot.position
		card.target_rotation = slot.rotation
		card.target_scale = slot.scale
		card.highlight = 0.0
		card.z_index = index
		if uid == held_uid:
			card.z_index = 100
			if _held_needs_target():
				card.target_position = Vector2(size.x * 0.5, size.y - 250.0)
				card.target_rotation = 0.0
				card.target_scale = 0.84
			else:
				card.target_position = mouse
				card.target_rotation = 0.0
				card.target_scale = 0.84
				card.highlight = 1.0 if mouse.y < size.y - HAND_RISE else 0.0
		elif hover_index >= 0:
			if index == hover_index:
				card.target_position = Vector2(slot.position.x, size.y - SliceCard.SIZE.y * 0.5 * 1.08 - 8.0)
				card.target_rotation = 0.0
				card.target_scale = 1.08
				card.highlight = 0.6
				card.z_index = 100
			else:
				var push := 70.0 * signf(index - hover_index) / maxf(1.0, absf(index - hover_index) * 0.8)
				card.target_position.x += push

func _held_needs_target() -> bool:
	var item := _hand_card(held_uid)
	return not item.is_empty() and item.target

func _card_at(point: Vector2) -> int:
	if hovered_uid >= 0 and cards.has(hovered_uid) and cards[hovered_uid].contains(point):
		return hovered_uid
	var count := hand_order.size()
	for index in range(count - 1, -1, -1):
		var slot := _fan_slot(index, count)
		var local: Vector2 = (point - slot.position).rotated(-slot.rotation) / slot.scale
		if absf(local.x) <= SliceCard.SIZE.x * 0.5 and absf(local.y) <= SliceCard.SIZE.y * 0.5:
			return hand_order[index]
	return -1

# Input ------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse = event.position
		_update_hover()
	elif event is InputEventMouseButton and event.pressed:
		mouse = event.position
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_hold()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if held_uid >= 0 and held_by_click:
				_release_hold()
			else:
				_press()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		mouse = event.position
		if held_uid >= 0 and not held_by_click:
			if mouse.distance_to(press_point) < 12.0:
				held_by_click = true
			else:
				_release_hold()

func _unhandled_key_input(event: InputEvent) -> void:
	_handle_action(event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_handle_action(event)

func _handle_action(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or Controls.capturing:
		return
	var pick := -1
	for index in range(9):
		if event.is_action_pressed("pick_%d" % (index + 1)):
			pick = index
			break
	if event.is_action_pressed("fullscreen"):
		Settings.set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN, get_window())
	elif event.is_action_pressed("pause") or event.is_action_pressed("cancel"):
		if screen_overlay.visible and phase != "over":
			_close_overlay()
		else:
			_cancel_hold()
	elif event.is_action_pressed("end_turn"):
		end_turn()
	elif pick >= 0:
		var index: int = pick
		if phase == "player" and index < hand_order.size():
			_cancel_hold()
			held_uid = hand_order[index]
			held_by_click = true
			mouse = size * Vector2(0.5, 0.45)
			audio.play("card_hover")
			_layout_hand()

func _update_hover() -> void:
	if held_uid >= 0:
		targeting_index = stage.pick_enemy(mouse) if _held_needs_target() else -1
		_refresh_cards()
		_layout_hand()
		overlay.queue_redraw()
		return
	var previous := hovered_uid
	hovered_uid = _card_at(mouse) if phase in ["player", "enemy"] else -1
	if hovered_uid != previous:
		if hovered_uid >= 0:
			audio.play("card_hover", 0.1)
			_show_card_keywords(hovered_uid)
		else:
			_hide_tooltip()
		_layout_hand()

func _press() -> void:
	if phase != "player":
		return
	var uid := _card_at(mouse)
	if uid < 0:
		return
	held_uid = uid
	held_by_click = false
	press_point = mouse
	hovered_uid = -1
	_hide_tooltip()
	_layout_hand()

func _cancel_hold() -> void:
	if held_uid < 0:
		return
	held_uid = -1
	held_by_click = false
	targeting_index = -1
	stage.set_targeting(false)
	overlay.queue_redraw()
	_refresh_cards()
	_layout_hand()

func _release_hold() -> void:
	var uid := held_uid
	var item := _hand_card(uid)
	if item.is_empty():
		_cancel_hold()
		return
	if item.target:
		var target: int = stage.pick_enemy(mouse)
		if target >= 0:
			_cancel_hold()
			play_card(uid, target)
		elif mouse.y > size.y - HAND_RISE:
			_cancel_hold()
	elif mouse.y < size.y - HAND_RISE:
		_cancel_hold()
		play_card(uid, null)
	else:
		_cancel_hold()

# Commands ---------------------------------------------------------------------

func play_card(uid: int, target: Variant) -> bool:
	if phase != "player":
		return false
	var command := {"type": "play", "uid": uid}
	if target != null:
		command["target"] = target
	var reason: Variant = rules.rejection(combat, command)
	if reason != null:
		var item := _hand_card(uid)
		var text := "Not enough Energy." if not item.is_empty() and int(item.cost) > int(view.energy) else str(reason)
		_say(text)
		audio.play("deny", 0.0)
		if cards.has(uid):
			_shake_card(cards[uid])
		return false
	var card: Control = cards[uid]
	_run_command(command)
	_animate_played(card, uid)
	return true

func use_potion(slot: int) -> bool:
	if phase != "player" or slot >= view.potions.size() or view.potions[slot] == null:
		return false
	var command := {"type": "potion", "slot": slot}
	if rules.rejection(combat, command) != null:
		return false
	audio.play("heal")
	_run_command(command)
	return true

func end_turn() -> void:
	if phase != "player":
		return
	_cancel_hold()
	phase = "enemy"
	hovered_uid = -1
	_hide_tooltip()
	audio.play("button")
	# Drop hit callbacks still pending from the last play; the enemy turn
	# timeline restarts from the settled view.
	timeline_revision += 1
	var before := view.duplicate(true)
	var start: int = combat.events.size()
	var command := {"type": "end"}
	var result: Dictionary = rules.dispatch(combat, command)
	if not result.ok:
		phase = "player"
		return
	var events: Array = combat.events.slice(start)
	view = rules.view(combat)
	shown_actors.clear()
	_snap_actors(before)
	var kept: Array = view.hand.map(func(item): return item.uid)
	var stagger := 0.0
	for uid in hand_order.duplicate():
		if kept.has(uid) and _was_retained(uid, events):
			continue
		var card: Control = cards[uid]
		cards.erase(uid)
		card.leaving = true
		card.delay = stagger
		card.target_position = discard_pile.position + discard_pile.size * 0.5
		card.target_rotation = 0.8
		card.target_scale = 0.08
		card.free_on_arrival = true
		stagger += 0.05
	hand_order = hand_order.filter(func(uid): return cards.has(uid))
	_layout_hand()
	_refresh_hud_counts(before)
	end_label.text = "Enemy Turn"
	end_button.queue_redraw()
	await _wait(0.35 + stagger)
	audio.play("enemy_turn", 0.0)
	_show_banner("Enemy Turn", "", 0.8, Color("#ff9a7a"))
	await _wait(1.0)
	stage.present(command, events)
	command_presented.emit(command)
	var length := _schedule_timeline(events)
	await _wait(length + 0.45)
	_snap_actors(view)
	if combat.result != null:
		_refresh_hud()
		_finish()
		return
	_maybe_shuffle(before)
	_refresh_hud()
	await _wait(0.1)
	_begin_player_turn(false)

func _was_retained(uid: int, events: Array) -> bool:
	for event in events:
		if event.kind == "move" and event.get("uid", -1) == uid:
			return false
	return true

func _refresh_hud_counts(source: Dictionary) -> void:
	draw_count.text = str(source.counts.draw)
	discard_count.text = str(view.counts.discard)

func _run_command(command: Dictionary) -> void:
	var before := view.duplicate(true)
	var start: int = combat.events.size()
	var result: Dictionary = rules.dispatch(combat, command)
	if not result.ok:
		return
	var events: Array = combat.events.slice(start)
	view = rules.view(combat)
	timeline_revision += 1
	_snap_actors(before)
	stage.present(command, events)
	command_presented.emit(command)
	_play_event_sounds(events)
	if before.enemies[0].intent != null and before.enemies[0].intent.kind == "charged_attack" 			and view.enemies[0].intent != null and view.enemies[0].intent.kind == "recover":
		var announce := func():
			audio.play("turn_bell", 0.0)
			_show_banner("Guard Broken", "The Double Toll is interrupted", 0.9, Style.GOLD)
		if instant:
			announce.call()
		else:
			get_tree().create_timer(0.45).timeout.connect(func():
				if is_inside_tree():
					announce.call())
	_maybe_shuffle(before)
	_sync_hand(false)
	_refresh_hud()
	var length := _schedule_timeline(events)
	if combat.result != null:
		phase = "resolving"
		await _wait(length + 0.6)
		_snap_actors(view)
		_refresh_hud()
		_finish()

func _play_event_sounds(events: Array) -> void:
	for event in events:
		match event.kind:
			"block":
				if event.actor == view.player.name:
					audio.play("block_gain")
			"status":
				audio.play("buff" if event.get("amount", 0) > 0 and event.get("actor", "") == view.player.name else "debuff")
			"heal":
				audio.play("heal")

func _maybe_shuffle(before: Dictionary) -> void:
	if view.counts.draw <= before.counts.draw or instant:
		return
	audio.play("shuffle", 0.0)
	var flights := mini(8, view.counts.draw)
	for i in range(flights):
		var back: Control = SliceCard.new()
		fx_layer.add_child(back)
		back.show_back(true)
		back.target_position = discard_pile.position + discard_pile.size * 0.5
		back.target_scale = 0.16
		back.snap()
		back.delay = i * 0.05
		back.target_position = draw_pile.position + draw_pile.size * 0.5
		back.target_rotation = -0.4
		back.free_on_arrival = true
		back.follow_speed = 9.0

func _animate_played(card: Control, uid: int) -> void:
	cards.erase(uid)
	hand_order.erase(uid)
	card.leaving = true
	card.highlight = 0.0
	card.z_index = 200
	var destination := "discard"
	for event in combat.events.slice(maxi(0, combat.events.size() - 40)):
		if event.kind == "move" and event.get("uid", -1) == uid:
			destination = event.to
	var item: Dictionary = card.card
	audio.play("card_play", 0.05)
	card.target_position = Vector2(size.x * 0.5, size.y * 0.47)
	card.target_rotation = 0.0
	card.target_scale = 0.9
	card.follow_speed = 18.0
	_layout_hand()
	await _wait(0.32)
	if not is_instance_valid(card):
		return
	match destination:
		"exhaust":
			audio.play("exhaust")
			var tween := card.create_tween()
			tween.tween_property(card, "dissolve", 1.0, 0.75)
			tween.tween_callback(card.queue_free)
		"powers":
			audio.play("power")
			card.target_position.y -= 140.0
			card.target_scale = 1.05
			card.highlight = 1.4
			var fade := card.create_tween()
			fade.tween_property(card, "modulate:a", 0.0, 0.5)
			fade.tween_callback(card.queue_free)
		_:
			card.follow_speed = 10.0
			card.target_position = discard_pile.position + discard_pile.size * 0.5
			card.target_rotation = 0.9
			card.target_scale = 0.08
			card.free_on_arrival = true
	if item.get("type", "") == "attack" and not reduced_motion:
		stage.shake(0.12)

func _shake_card(card: Control) -> void:
	var tween := card.create_tween()
	for i in range(4):
		tween.tween_property(card, "rotation", card.target_rotation + (0.08 if i % 2 == 0 else -0.08), 0.04)
	tween.tween_property(card, "rotation", card.target_rotation, 0.04)

# Timeline of hits, matched to the stage's own hit spacing ---------------------

func _schedule_timeline(events: Array) -> float:
	var packets := 0
	var revision := timeline_revision
	var last := 0.0
	for event in events:
		match event.kind:
			"damage":
				var at := packets * HIT_SPACING + IMPACT_TIME
				_at(at, revision, _land_hit.bind(event))
				last = maxf(last, at)
				packets += 1
			"strip_block":
				var at := packets * HIT_SPACING + IMPACT_TIME
				_at(at, revision, func():
					var shown: Dictionary = shown_actors[event.target]
					shown.block = maxi(0, shown.block - event.amount))
				last = maxf(last, at)
				packets += 1
			"block":
				var at := packets * HIT_SPACING
				var index := _actor_index(event.actor)
				if index != -2:
					_at(at, revision, func():
						shown_actors[index].block += event.amount
						_redraw_plates())
			"heal":
				var at := packets * HIT_SPACING
				_at(at, revision, func():
					shown_actors[-1].hp = mini(shown_actors[-1].max, shown_actors[-1].hp + event.amount)
					_redraw_plates())
	_at(last + 0.3, revision, func():
		_snap_actors(view)
		_refresh_hud())
	settled_at = clock + last + 0.35 if not instant else 0.0
	return last + 0.3

func _actor_index(actor_name: String) -> int:
	if actor_name == view.player.name:
		return -1
	for index in range(view.enemies.size()):
		if view.enemies[index].name == actor_name:
			return index
	return -2

func _at(seconds: float, revision: int, callback: Callable) -> void:
	if instant or seconds <= 0.0:
		callback.call()
		return
	get_tree().create_timer(seconds).timeout.connect(func():
		if revision == timeline_revision:
			callback.call())

func _land_hit(event: Dictionary) -> void:
	var index: int = event.target
	if not shown_actors.has(index):
		return
	var shown: Dictionary = shown_actors[index]
	shown.block = maxi(0, shown.block - int(event.absorbed))
	shown.hp = maxi(0, shown.hp - int(event.amount))
	if event.amount == 0 and event.absorbed > 0:
		audio.play("block_hit")
	elif event.amount >= 10:
		audio.play("hit_heavy")
		_hit_stop(0.07)
		stage.shake(0.55 if index == -1 else 0.4)
	elif event.amount > 0:
		audio.play("hit_light", 0.1)
		stage.shake(0.25 if index == -1 else 0.16)
	if index == -1 and event.amount > 0:
		_flash_damage(minf(1.0, float(event.amount) / 15.0))
	_refresh_hud()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _hit_stop(seconds: float) -> void:
	if reduced_motion or instant:
		return
	Engine.time_scale = 0.08
	await get_tree().create_timer(seconds, true, false, true).timeout
	if is_inside_tree():
		Engine.time_scale = 1.0

func _flash_damage(strength: float) -> void:
	if reduced_motion:
		return
	var flash := ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(0.7, 0.05, 0.02, 0.28 * strength)
	fx_layer.add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.45)
	tween.tween_callback(flash.queue_free)

func _redraw_plates() -> void:
	for key in plates:
		plates[key].queue_redraw()
	hp_text.text = "%d/%d" % [shown_actors[-1].hp, shown_actors[-1].max]

# Banners, speech, tooltips ----------------------------------------------------

func _show_banner(title: String, subtitle: String, hold: float, tint: Color) -> void:
	if instant:
		return
	banner_title.text = title
	banner_title.label_settings = Style.settings("title", 58, tint, 10)
	banner_subtitle.text = subtitle
	var mid := size.y * 0.40
	banner_title.position.y = mid - 46
	banner_title.size = Vector2(size.x, 70)
	banner_subtitle.position.y = mid + 18
	banner_subtitle.size = Vector2(size.x, 30)
	banner.queue_redraw()
	var tween := banner.create_tween()
	banner.modulate.a = 0.0
	banner_title.scale = Vector2.ONE
	banner_title.pivot_offset = banner_title.size * 0.5
	tween.tween_property(banner, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(banner_title, "scale", Vector2.ONE * 1.04, hold + 0.18).from(Vector2.ONE * 0.92)
	tween.tween_interval(hold)
	tween.tween_property(banner, "modulate:a", 0.0, 0.25)

func _say(text: String) -> void:
	speech_label.text = text
	var anchor: Dictionary = stage.actor_anchor(-1)
	if anchor.is_empty():
		return
	speech.reset_size()
	speech.position = anchor.head + Vector2(20, -70)
	var tween := speech.create_tween()
	speech.modulate.a = 1.0
	tween.tween_interval(1.1)
	tween.tween_property(speech, "modulate:a", 0.0, 0.3)

func _show_tooltip(title: String, body: String, near: Control, side := "auto") -> void:
	tip_text.text = "[color=%s][b]%s[/b][/color]\n%s" % [Style.hex(Style.GOLD), title, body]
	tooltip.reset_size()
	var rect := near.get_global_rect()
	var point := rect.position + Vector2(rect.size.x + 8, 0)
	if side == "left" or point.x + tooltip.size.x > size.x:
		point.x = rect.position.x - tooltip.size.x - 8
	point.y = clampf(point.y, 64, size.y - tooltip.size.y - 8)
	tooltip.position = point
	tooltip.show()

func _show_tooltip_at(title: String, body: String, point: Vector2) -> void:
	tip_text.text = "[color=%s][b]%s[/b][/color]\n%s" % [Style.hex(Style.GOLD), title, body]
	tooltip.reset_size()
	tooltip.position = Vector2(clampf(point.x, 8, size.x - tooltip.size.x - 8), clampf(point.y, 64, size.y - tooltip.size.y - 8))
	tooltip.show()

func _hide_tooltip() -> void:
	tooltip.hide()

func _show_card_keywords(uid: int) -> void:
	var item := _hand_card(uid)
	if item.is_empty() or not cards.has(uid):
		return
	var words := Text.keywords_of(item, definitions)
	if words.is_empty():
		_hide_tooltip()
		return
	var lines: Array[String] = []
	for word in words:
		lines.append("[color=%s][b]%s[/b][/color]\n%s" % [Style.hex(Style.GOLD), word, Text.KEYWORDS[word]])
	tip_text.text = "\n".join(lines)
	tooltip.reset_size()
	var card: Control = cards[uid]
	var x: float = card.target_position.x + SliceCard.SIZE.x * 0.58
	if x + tooltip.size.x > size.x - 8:
		x = card.target_position.x - SliceCard.SIZE.x * 0.58 - tooltip.size.x
	tooltip.position = Vector2(x, size.y - SliceCard.SIZE.y * 1.08 - 6)
	tooltip.show()

func _plate_hover(index: int, entered: bool) -> void:
	if not entered:
		_hide_tooltip()
		return
	var statuses: Dictionary = view.player.status if index < 0 else view.enemies[index].status
	var lines: Array[String] = []
	for key in statuses:
		if int(statuses[key]) != 0 and Text.KEYWORDS.has(str(key).capitalize()):
			lines.append("[color=%s][b]%s %d[/b][/color]\n%s" % [Style.hex(Style.GOLD), str(key).capitalize(),
				statuses[key], Text.KEYWORDS[str(key).capitalize()]])
	var block: int = shown_actors[index].block
	if block > 0:
		lines.append("[color=%s][b]Block %d[/b][/color]\n%s" % [Style.hex(Style.BLOCK_BLUE), block, Text.KEYWORDS["Block"]])
	if lines.is_empty():
		return
	tip_text.text = "\n".join(lines)
	tooltip.reset_size()
	var rect: Rect2 = plates[index].get_global_rect()
	_show_tooltip_raw(rect.position + Vector2(rect.size.x * 0.5 - tooltip.size.x * 0.5, -tooltip.size.y - 6))

func _show_tooltip_raw(point: Vector2) -> void:
	tooltip.position = Vector2(clampf(point.x, 8, size.x - tooltip.size.x - 8), clampf(point.y, 64, size.y - tooltip.size.y - 8))
	tooltip.show()

func _intent_hover(index: int, control: Control, entered: bool) -> void:
	if not entered or phase == "enemy":
		_hide_tooltip()
		return
	var summary := Text.intent_summary(view.enemies[index].intent)
	if summary.is_empty():
		return
	_show_tooltip(summary.title, summary.text, control)

func _potion_hover(slot: int, entered: bool) -> void:
	if not entered:
		_hide_tooltip()
		return
	if slot < view.potions.size() and view.potions[slot] != null:
		_show_tooltip(view.potions[slot].name, view.potions[slot].description + "\n[color=#b9ab92]Click to drink.[/color]", potion_buttons[slot])
	else:
		_show_tooltip("Potion Slot", "Empty.", potion_buttons[slot])

func _potion_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if use_potion(slot):
			_hide_tooltip()

# Drawing ----------------------------------------------------------------------

func _draw_potion_slot(holder: Control, slot: int) -> void:
	var center := holder.size * 0.5
	holder.draw_circle(center, 18, Color(0, 0, 0, 0.35))
	if not view.is_empty() and slot < view.potions.size() and view.potions[slot] != null:
		Icons.flask(holder, center, 40)
	else:
		Icons.empty_slot(holder, center, 40)

func _draw_end_button() -> void:
	var rect := Rect2(Vector2.ZERO, end_button.size)
	var active := phase == "player"
	var out_of_plays := active and not hand_order.any(func(uid): return _playable(_hand_card(uid)))
	var base := Color("#8a4a24") if active else Color("#3d3a40")
	if end_hover and active:
		base = base.lightened(0.18)
	var points := PackedVector2Array([Vector2(18, 0), Vector2(rect.size.x - 18, 0), Vector2(rect.size.x, rect.size.y * 0.5),
		Vector2(rect.size.x - 18, rect.size.y), Vector2(18, rect.size.y), Vector2(0, rect.size.y * 0.5)])
	if out_of_plays:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var halo := PackedVector2Array()
		for point in points:
			halo.append(rect.size * 0.5 + (point - rect.size * 0.5) * (1.08 + 0.03 * pulse))
		end_button.draw_colored_polygon(halo, Color(1.0, 0.75, 0.35, 0.35 + 0.3 * pulse))
	end_button.draw_colored_polygon(points, base)
	var inner := PackedVector2Array()
	for point in points:
		inner.append(rect.size * 0.5 + (point - rect.size * 0.5) * Vector2(0.92, 0.8))
	end_button.draw_colored_polygon(inner, base.darkened(0.25))
	var closed := points.duplicate()
	closed.append(points[0])
	end_button.draw_polyline(closed, Color("#d8a35a") if active else Color("#6a6470"), 3.0, true)

func _draw_plate(plate: Control, index: int) -> void:
	if not shown_actors.has(index):
		return
	var shown: Dictionary = shown_actors[index]
	var bar := Rect2(20, 26, plate.size.x - 40, 16)
	var ratio := clampf(float(shown.hp) / float(maxi(1, shown.max)), 0.0, 1.0)
	var ghost_ratio := clampf(float(shown.ghost) / float(maxi(1, shown.max)), 0.0, 1.0)
	plate.draw_rect(bar.grow(3), Color(0.03, 0.02, 0.03, 0.9))
	plate.draw_rect(bar, Color(0.18, 0.06, 0.06))
	plate.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ghost_ratio, bar.size.y)), Color("#f0c070"))
	var fill_color := Style.HP_RED if shown.block == 0 else Color("#4f8fc0")
	plate.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), fill_color)
	plate.draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, 5)), Color(1, 1, 1, 0.18))
	var font := Style.font("number")
	var text := "%d/%d" % [shown.hp, shown.max]
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	var text_point := Vector2(plate.size.x * 0.5 - text_size.x * 0.5, bar.position.y + 14)
	plate.draw_string_outline(font, text_point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Style.OUTLINE)
	plate.draw_string(font, text_point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.INK)
	if shown.block > 0:
		var badge := Vector2(16, bar.position.y + 8)
		Icons.shield_badge(plate, badge, 36)
		var block_text := str(shown.block)
		var block_size := font.get_string_size(block_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
		plate.draw_string_outline(font, badge + Vector2(-block_size.x * 0.5, 7), block_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Style.OUTLINE)
		plate.draw_string(font, badge + Vector2(-block_size.x * 0.5, 7), block_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.INK)
	var statuses: Dictionary = {} if view.is_empty() else (view.player.status if index < 0 else view.enemies[index].status)
	var x := bar.position.x
	for key in ["strength", "dexterity", "vulnerable", "weak", "poison"]:
		var amount: int = int(statuses.get(key, 0))
		if amount == 0:
			continue
		var point := Vector2(x + 13, bar.end.y + 22)
		Icons.status(plate, key, point, 26)
		plate.draw_string_outline(font, point + Vector2(6, 13), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Style.OUTLINE)
		plate.draw_string(font, point + Vector2(6, 13), str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Style.INK)
		x += 32

func _draw_intent(control: Control, index: int) -> void:
	if phase in ["enemy", "intro", "over"] or view.is_empty() or view.enemies[index].hp <= 0:
		return
	var summary := Text.intent_summary(view.enemies[index].intent)
	if summary.is_empty():
		return
	var bob := 0.0 if reduced_motion else sin(Time.get_ticks_msec() * 0.003 + index) * 4.0
	var center := Vector2(control.size.x * 0.5 - 14, control.size.y * 0.5 + bob)
	Icons.intent(control, summary.icon, center, 52)
	if not str(summary.value).is_empty():
		var font := Style.font("number")
		var point := center + Vector2(20, 18)
		control.draw_string_outline(font, point, summary.value, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 7, Style.OUTLINE)
		control.draw_string(font, point, summary.value, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.INK)

func _draw_overlay() -> void:
	if held_uid < 0 or not _held_needs_target() or not cards.has(held_uid):
		return
	var start: Vector2 = cards[held_uid].center() + Vector2(0, -SliceCard.SIZE.y * 0.42 * cards[held_uid].scale.x)
	var finish := mouse
	var control := (start + finish) * 0.5 + Vector2(0, -180)
	var valid := targeting_index >= 0
	var tint := Color("#ff8a5a") if valid else Color("#f2e6d0")
	var steps := 14
	for i in range(steps):
		var t := float(i) / float(steps)
		var t2 := float(i + 0.6) / float(steps)
		var a := _bezier(start, control, finish, t)
		var b := _bezier(start, control, finish, minf(1.0, t2))
		var width := 5.0 + 6.0 * t
		var direction := (b - a).normalized()
		var side := direction.orthogonal() * width
		overlay.draw_colored_polygon(PackedVector2Array([a + side, b + side * 0.6 + direction * 2.0, b - side * 0.6 + direction * 2.0, a - side]),
			Color(tint, 0.35 + 0.65 * t))
	var tip_direction := (finish - _bezier(start, control, finish, 0.94)).normalized()
	var tip_side := tip_direction.orthogonal()
	overlay.draw_colored_polygon(PackedVector2Array([finish + tip_direction * 18.0, finish - tip_direction * 10.0 + tip_side * 18.0,
		finish - tip_direction * 4.0, finish - tip_direction * 10.0 - tip_side * 18.0]), tint)
	if valid:
		var anchor: Dictionary = stage.actor_anchor(targeting_index)
		var top: Vector2 = anchor.head
		var bottom: Vector2 = anchor.foot
		var half_width := (bottom.y - top.y) * 0.42
		var rect := Rect2(Vector2(bottom.x - half_width, top.y), Vector2(half_width * 2.0, bottom.y - top.y))
		var corner := 26.0
		var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() * 0.01)
		rect = Rect2(rect.get_center() - rect.size * 0.5 * pulse, rect.size * pulse)
		for c in [[rect.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(rect.end.x, rect.position.y), Vector2(-1, 0), Vector2(0, 1)],
				[Vector2(rect.position.x, rect.end.y), Vector2(1, 0), Vector2(0, -1)], [rect.end, Vector2(-1, 0), Vector2(0, -1)]]:
			overlay.draw_polyline(PackedVector2Array([c[0] + c[1] * corner, c[0], c[0] + c[2] * corner]), tint, 5.0, true)

func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

# Frame update -----------------------------------------------------------------

func _process(delta: float) -> void:
	clock += delta
	var width := size.x
	var height := size.y
	orb.position = Vector2(34, height - 290)
	draw_pile.position = Vector2(26, height - 112)
	discard_pile.position = Vector2(width - 112, height - 112)
	exhaust_pile.position = Vector2(width - 112, height - 206)
	end_button.position = Vector2(width - 230, height - 300)
	for key in plates:
		var plate: Control = plates[key]
		var index: int = key if key is int else int(str(key).trim_prefix("intent"))
		var anchor: Dictionary = stage.actor_anchor(index)
		if anchor.is_empty():
			continue
		plate.visible = not anchor.defeated
		if key is int:
			plate.position = anchor.foot + Vector2(-plate.size.x * 0.5, 4)
			var shown: Dictionary = shown_actors.get(index, {})
			if not shown.is_empty() and shown.ghost > shown.hp:
				shown.ghost = move_toward(shown.ghost, float(shown.hp), delta * maxf(8.0, (shown.ghost - shown.hp) * 2.2))
				plate.queue_redraw()
		else:
			plate.position = anchor.head + Vector2(-plate.size.x * 0.5, -plate.size.y - 6)
			plate.queue_redraw()
	if held_uid >= 0:
		_layout_hand()
		overlay.queue_redraw()
		stage.set_targeting(_held_needs_target())
	if phase == "player":
		end_button.queue_redraw()

# End of fight -----------------------------------------------------------------

func _finish() -> void:
	phase = "over"
	_cancel_hold()
	for uid in cards:
		var card: Control = cards[uid]
		card.leaving = true
		card.target_position = Vector2(card.target_position.x, size.y + 260)
		card.free_on_arrival = true
	cards.clear()
	hand_order.clear()
	var won: bool = combat.result == "victory"
	audio.play("victory" if won else "defeat", 0.0)
	fight_over.emit(combat.result)
	_show_banner("Victory" if won else "Defeated", "The Drowned Carillon falls silent." if won else "The bells toll for the Bellkeeper.",
		1.4, Style.GOLD if won else Style.DOWN)
	await _wait(2.0)
	if won:
		_show_rewards()
	else:
		_show_defeat()

func _overlay_panel(title: String) -> VBoxContainer:
	for child in screen_overlay.get_children():
		child.queue_free()
	screen_overlay.show()
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.03, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_overlay.add_child(dim)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 22)
	screen_overlay.add_child(column)
	var heading := Style.label(title, "title", 48, Style.GOLD, 10)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	screen_overlay.modulate.a = 0.0
	screen_overlay.create_tween().tween_property(screen_overlay, "modulate:a", 1.0, 0.3)
	return column

func _menu_button(text: String, action: Callable) -> Control:
	var holder := CenterContainer.new()
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240, 54)
	button.add_theme_font_override("font", Style.font("title"))
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Style.INK)
	button.add_theme_stylebox_override("normal", Style.panel(Color("#6a3a1e"), Color("#d8a35a"), 2, 10))
	button.add_theme_stylebox_override("hover", Style.panel(Color("#8a4a24"), Color("#ffd27a"), 2, 10))
	button.add_theme_stylebox_override("pressed", Style.panel(Color("#4a2a16"), Color("#d8a35a"), 2, 10))
	button.add_theme_stylebox_override("focus", Style.panel(Color("#8a4a24"), Color("#ffd27a"), 2, 10))
	button.pressed.connect(func():
		audio.play("button")
		action.call())
	holder.add_child(button)
	return holder

func _show_rewards() -> void:
	var column := _overlay_panel("Rewards")
	var gold := Style.label("+ 94 Gold", "number", 28, Style.GOLD, 7)
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(gold)
	var prompt := Style.label("Choose a card to add to your deck", "title", 24, Style.INK, 6)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(prompt)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.custom_minimum_size.y = 330
	column.add_child(row)
	for card_id in REWARD_CARDS:
		var holder := Control.new()
		holder.custom_minimum_size = SliceCard.SIZE
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card: Control = SliceCard.new()
		var definition: Dictionary = definitions[card_id].duplicate(true)
		card.setup(-1, definition, card_id)
		card.refresh(Text.describe(definition, view.player, null, definitions), false, true)
		card.target_position = SliceCard.SIZE * 0.5
		card.target_scale = 1.0
		card.snap()
		holder.add_child(card)
		holder.mouse_entered.connect(func():
			card.target_scale = 1.08
			card.highlight = 1.0
			audio.play("card_hover"))
		holder.mouse_exited.connect(func():
			card.target_scale = 1.0
			card.highlight = 0.0)
		holder.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				audio.play("card_play")
				_show_epilogue(definition.name))
		row.add_child(holder)
	column.add_child(_menu_button("Skip", _show_epilogue.bind("")))

func _show_epilogue(chosen: String) -> void:
	var column := _overlay_panel("The Belfry Falls Silent")
	var note := Style.label(("%s added to your deck." % chosen) if not chosen.is_empty() else "You leave the reward behind.",
		"title", 24, Style.INK, 6)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	var thanks := Style.label("This vertical slice ends here. Thank you for playing.", "body", 18, Style.INK_DIM, 4)
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(thanks)
	column.add_child(_menu_button("Fight again", func(): start_fight(seed_value + 1)))
	column.add_child(_menu_button("Main menu", func(): get_tree().change_scene_to_file(MenuScene)))

func _show_defeat() -> void:
	var column := _overlay_panel("Defeated")
	var note := Style.label("The Drowned Carillon still stands at %d HP." % view.enemies[0].hp, "title", 24, Style.INK, 6)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	column.add_child(_menu_button("Try again", func(): start_fight(seed_value + 1)))
	column.add_child(_menu_button("Main menu", func(): get_tree().change_scene_to_file(MenuScene)))

func _show_pile(kind: String) -> void:
	if phase == "over":
		return
	var titles := {"deck": "Your Deck", "draw": "Draw Pile (sorted)", "discard": "Discard Pile", "exhaust": "Exhausted Cards"}
	var column := _overlay_panel(titles[kind])
	var instances: Array = []
	if kind == "deck":
		for pile in combat.piles.values():
			instances.append_array(pile)
	else:
		instances = combat.piles[kind].duplicate()
	if kind != "discard":
		instances.sort_custom(func(a, b): return str(a.card) < str(b.card))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var center := CenterContainer.new()
	center.add_child(grid)
	column.add_child(center)
	for instance in instances:
		var holder := Control.new()
		holder.custom_minimum_size = SliceCard.SIZE * 0.62
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card: Control = SliceCard.new()
		var definition: Dictionary = rules._card_of(instance).duplicate(true)
		card.setup(instance.uid, definition, instance.card)
		card.refresh(Text.describe(definition, view.player, null, definitions), false, true)
		card.target_position = SliceCard.SIZE * 0.31
		card.target_scale = 0.62
		card.snap()
		holder.add_child(card)
		grid.add_child(holder)
	if instances.is_empty():
		var empty := Style.label("No cards.", "title", 22, Style.INK_DIM, 5)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(empty)
	column.add_child(_menu_button("Return", _close_overlay))

func _close_overlay() -> void:
	for child in screen_overlay.get_children():
		child.queue_free()
	screen_overlay.hide()
