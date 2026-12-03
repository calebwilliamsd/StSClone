extends Control

signal fight_finished(state: Dictionary)

# This screen is a native input and rendering adapter. CombatRules owns every
# gameplay transition; rebuilding these controls cannot consume gameplay RNG.
const Stage = preload("res://scripts/combat_stage.gd")
const ENCOUNTER_KEYS := ["corroded", "rookery", "sexton", "carillon"]
const ENCOUNTER_NAMES := ["Corroded Beadle", "Rookery", "Sexton of Glass", "The Drowned Carillon"]
const DECK_KEYS := ["starter", "pressure", "bulwark"]
const DECK_NAMES := ["Starter", "Guard Break", "Iron Ward"]
const DECK_RELICS := [["copperLatch"], ["copperLatch", "spareRatchet"], ["copperLatch", "kettlePlate"]]

var rules
var combat: Dictionary = {}
var card_definitions: Dictionary = {}
var selected_uid := -1
var busy := false

var seed_input: LineEdit
var encounter_picker: OptionButton
var deck_picker: OptionButton
var reduced_motion: CheckButton
var hero_label: Label
var hero_panel: PanelContainer
var relic_label: Label
var potion_row: HBoxContainer
var pile_label: Label
var message_label: Label
var enemy_row: HBoxContainer
var hand_row: HBoxContainer
var event_label: Label
var end_button: Button
var feedback_tween: Tween
var run_encounter: Dictionary = {}
var leave_battle: Button
var stage
var stage_pointer: Control

func _ready() -> void:
	get_window().min_size = Vector2i(900, 700)
	rules = CombatRules.new()
	card_definitions = GameContent.cards()
	_build_interface()
	_start_fight()

func prepare_encounter(options: Dictionary) -> void:
	run_encounter = options.duplicate(true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131722"))

func _build_interface() -> void:
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		outer.add_theme_constant_override("margin_" + side, 22)
	add_child(outer)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	outer.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	var title := _label("BELLWROUGHT", 29, Color("#edcf9b"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if run_encounter.is_empty():
		var run_button := _button("Play the Tideworks", Color("#594931"), Color("#d2af75"))
		run_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/act_screen.tscn"))
		header.add_child(run_button)
	reduced_motion = CheckButton.new()
	reduced_motion.text = "Reduce motion"
	header.add_child(reduced_motion)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	column.add_child(controls)
	controls.add_child(_label("Seed", 16, Color("#e2d9c8")))
	seed_input = LineEdit.new()
	seed_input.text = "42"
	seed_input.custom_minimum_size = Vector2(105, 42)
	seed_input.add_theme_font_size_override("font_size", 17)
	controls.add_child(seed_input)
	controls.add_child(_label("Encounter", 16, Color("#e2d9c8")))
	encounter_picker = OptionButton.new()
	encounter_picker.custom_minimum_size = Vector2(205, 42)
	for name in ENCOUNTER_NAMES:
		encounter_picker.add_item(name)
	encounter_picker.select(3)
	controls.add_child(encounter_picker)
	controls.add_child(_label("Deck", 16, Color("#e2d9c8")))
	deck_picker = OptionButton.new()
	deck_picker.custom_minimum_size = Vector2(140, 42)
	for name in DECK_NAMES:
		deck_picker.add_item(name)
	deck_picker.select(2)
	controls.add_child(deck_picker)
	var restart := _button("Restart fight", Color("#4a5167"), Color("#bcaa88"))
	restart.pressed.connect(_start_fight)
	controls.add_child(restart)
	if not run_encounter.is_empty():
		for child in controls.get_children():
			child.hide()
		controls.add_child(_label("The Tideworks  /  Combat", 19, Color("#e2d9c8")))
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(filler)
	end_button = _button("End turn  [Space]", Color("#89503c"), Color("#e6ad78"))
	end_button.pressed.connect(_end_turn)
	controls.add_child(end_button)
	leave_battle = _button("Continue", Color("#6d5b37"), Color("#ebc782"))
	leave_battle.pressed.connect(func(): fight_finished.emit(combat))
	leave_battle.hide()
	controls.add_child(leave_battle)

	var arena := HBoxContainer.new()
	arena.add_theme_constant_override("separation", 18)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(arena)
	hero_panel = PanelContainer.new()
	hero_panel.custom_minimum_size = Vector2(275, 220)
	hero_panel.add_theme_stylebox_override("panel", _panel(Color("#293043", 0.95), Color("#c79565"), 3))
	arena.add_child(hero_panel)
	var hero_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		hero_margin.add_theme_constant_override("margin_" + side, 16)
	hero_panel.add_child(hero_margin)
	var hero_stack := VBoxContainer.new()
	hero_stack.add_theme_constant_override("separation", 10)
	hero_margin.add_child(hero_stack)
	hero_stack.add_child(_label("THE BELLKEEPER", 18, Color("#f2cf94")))
	hero_label = _label("", 24, Color("#f4e7d0"))
	hero_stack.add_child(hero_label)
	relic_label = _label("", 14, Color("#d0b98c"))
	relic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_stack.add_child(relic_label)
	potion_row = HBoxContainer.new()
	potion_row.add_theme_constant_override("separation", 8)
	hero_stack.add_child(potion_row)

	var battlefield := VBoxContainer.new()
	battlefield.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battlefield.add_theme_constant_override("separation", 5)
	arena.add_child(battlefield)
	var stage_frame := Control.new()
	stage_frame.custom_minimum_size = Vector2(480, 320)
	stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.add_child(stage_frame)
	stage = Stage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_frame.add_child(stage)
	stage_pointer = Control.new()
	stage_pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_pointer.mouse_default_cursor_shape = Control.CURSOR_CROSS
	stage_pointer.gui_input.connect(_stage_input)
	stage_pointer.set_drag_forwarding(Callable(), _can_drop_on_stage, _drop_on_stage)
	stage_frame.add_child(stage_pointer)
	reduced_motion.toggled.connect(stage.set_reduced_motion)
	enemy_row = HBoxContainer.new()
	enemy_row.custom_minimum_size.y = 112
	enemy_row.add_theme_constant_override("separation", 14)
	battlefield.add_child(enemy_row)

	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", _panel(Color("#191f30", 0.95), Color("#667084"), 1))
	column.add_child(status_panel)
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 12)
	status_margin.add_theme_constant_override("margin_right", 12)
	status_margin.add_theme_constant_override("margin_top", 8)
	status_margin.add_theme_constant_override("margin_bottom", 8)
	status_panel.add_child(status_margin)
	var status_column := VBoxContainer.new()
	status_margin.add_child(status_column)
	pile_label = _label("", 15, Color("#c7cad2"))
	status_column.add_child(pile_label)
	message_label = _label("", 16, Color("#f0ce91"))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_column.add_child(message_label)

	var hand_scroll := ScrollContainer.new()
	hand_scroll.custom_minimum_size = Vector2(0, 158)
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(hand_scroll)
	hand_row = HBoxContainer.new()
	hand_row.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(hand_row)

	event_label = _label("", 14, Color("#abb2bf"))
	event_label.custom_minimum_size = Vector2(0, 46)
	event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(event_label)

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(10)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _button(value: String, background: Color, border: Color) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#fff1d9"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_stylebox_override("normal", _panel(background, border, 1))
	button.add_theme_stylebox_override("hover", _panel(background.lightened(0.16), border.lightened(0.2), 2))
	button.add_theme_stylebox_override("pressed", _panel(background.darkened(0.2), border, 2))
	button.add_theme_stylebox_override("disabled", _panel(Color("#2a2e38"), Color("#50535e"), 1))
	return button

func _start_fight() -> void:
	if busy:
		return
	if not run_encounter.is_empty():
		combat = rules.start(run_encounter)
		stage.set_encounter(combat.encounter, combat.enemies)
		message_label.text = "Choose a card to play. Press Escape to cancel targeting."
		_render()
		return
	var seed_text := seed_input.text.strip_edges()
	if not seed_text.is_valid_int() or int(seed_text) < 0 or int(seed_text) > 4294967295:
		message_label.text = "Enter a whole seed between 0 and 4294967295."
		return
	var encounter_id: String = ENCOUNTER_KEYS[encounter_picker.selected]
	var deck_key: String = DECK_KEYS[deck_picker.selected]
	var deck: Array = GameContent.starting_deck() if deck_key == "starter" else GameContent.deck_presets()[deck_key]
	combat = rules.start({
		"seed": int(seed_text),
		"encounter": encounter_id,
		"deck": deck,
		"relics": DECK_RELICS[deck_picker.selected],
		"potions": ["sparkVial"]
	})
	stage.set_encounter(combat.encounter, combat.enemies)
	selected_uid = -1
	hero_panel.modulate = Color.WHITE
	message_label.text = "Choose a card to play. Press Escape to cancel targeting."
	_render()

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _render() -> void:
	var current: Dictionary = rules.view(combat)
	stage.set_targeting(selected_uid >= 0)
	var player: Dictionary = current.player
	hero_label.text = "HP  %d / %d\nBLOCK  %d\nENERGY  %d\nTURN  %d%s" % [
		player.hp, player.maxHp, player.block, current.energy, current.turn, _status_text(player.status)
	]
	var relic_lines: Array[String] = []
	for relic in current.get("relics", []):
		relic_lines.append("RELIC  %s%s" % [relic.name, " (spent)" if relic.used else ""])
	relic_label.text = "\n".join(relic_lines)
	relic_label.tooltip_text = "\n".join(
		current.get("relics", []).map(func(relic: Dictionary) -> String: return relic.description)
	)
	_clear(potion_row)
	var potions: Array = current.get("potions", [])
	for slot in range(potions.size()):
		var potion: Variant = potions[slot]
		if potion == null:
			continue
		var potion_button := _button("Use %s" % potion.name, Color("#66553c"), Color("#d5ae69"))
		potion_button.tooltip_text = potion.description
		potion_button.disabled = current.result != null
		potion_button.pressed.connect(_on_potion_pressed.bind(slot))
		potion_row.add_child(potion_button)
	var counts: Dictionary = current.counts
	pile_label.text = "DRAW  %d    DISCARD  %d    EXHAUST  %d    POWERS  %d" % [
		counts.draw, counts.discard, counts.exhaust, counts.powers
	]
	_clear(enemy_row)
	var enemies: Array = current.enemies
	var selected_instance: Dictionary = {}
	if selected_uid >= 0:
		for instance in combat["piles"]["hand"]:
			if instance["uid"] == selected_uid:
				selected_instance = instance
				break
	for index in range(enemies.size()):
		var enemy: Dictionary = enemies[index]
		var intent_text := _intent_text(enemy.intent)
		var predicted_damage := 0
		var predicted_block := 0
		if not selected_instance.is_empty() and enemy.hp > 0:
			var forecast: Array = rules.preview(combat, selected_instance, index)
			for hit in forecast:
				if hit["target"] == index:
					predicted_damage += int(hit["amount"])
					predicted_block += int(hit["absorbed"])
		if predicted_damage > 0 or predicted_block > 0:
			intent_text += "\nYour hit  ·  %d HP  /  %d Block" % [predicted_damage, predicted_block]
			if enemy.intent.kind == "charged_attack" and predicted_block == enemy.block and predicted_damage < enemy.hp:
				intent_text += "  ·  Breaks the guard"
		var statuses := _status_text(enemy.status)
		var detail := "%s   ·   %d / %d HP   ·   %d Block\n%s%s" % [
			enemy.name, enemy.hp, enemy.maxHp, enemy.block, intent_text, statuses]
		var enemy_button := _button(detail, Color("#35334a", 0.96), Color("#a56d55"))
		enemy_button.custom_minimum_size = Vector2(185, 112)
		enemy_button.add_theme_font_size_override("font_size", 14)
		enemy_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		enemy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_button.disabled = enemy.hp <= 0
		enemy_button.pressed.connect(_on_enemy_pressed.bind(index))
		enemy_row.add_child(enemy_button)
	_clear(hand_row)
	for item in current.hand:
		var card: Dictionary = item
		var playable: bool = not card.get("unplayable", false) and card.cost <= current.energy and current.result == null
		var card_text := "%d  ·  %s\n%s\n%s" % [
			card.cost, str(card.type).to_upper(), card.name, _effect_text(card.effects)
		]
		var keywords: Array[String] = []
		for keyword in ["exhaust", "retain", "ethereal"]:
			if card.get(keyword, false):
				keywords.append(keyword.capitalize())
		if not keywords.is_empty():
			card_text += "\n" + " · ".join(keywords)
		var tint := Color("#714638") if card.type == "attack" else Color("#2f665d")
		if card.type == "power":
			tint = Color("#786334")
		if card.type == "status" or card.type == "curse":
			tint = Color("#484653")
		var card_button := _button(card_text, tint, Color("#d4b17d"))
		card_button.custom_minimum_size = Vector2(130, 140)
		card_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_button.add_theme_font_size_override("font_size", 14)
		card_button.disabled = not playable
		if card.uid == selected_uid:
			card_button.add_theme_stylebox_override("normal", _panel(tint.lightened(0.25), Color("#fff2ce"), 3))
		if card.get("unplayable", false):
			card_button.tooltip_text = "Unplayable status or curse."
		elif card.cost > current.energy:
			card_button.tooltip_text = "Insufficient energy."
		else:
			card_button.tooltip_text = _card_tooltip(card)
		card_button.pressed.connect(_on_card_pressed.bind(card.uid))
		card_button.set_drag_forwarding(_drag_card.bind(card_button, card), Callable(), Callable())
		hand_row.add_child(card_button)
	end_button.disabled = current.result != null
	leave_battle.visible = not run_encounter.is_empty() and current.result != null
	if current.result != null:
		message_label.text = "VICTORY — the belfry is quiet." if current.result == "victory" else "DEFEAT — the bell has fallen."
	var lines: Array[String] = []
	for event in current.events:
		if event.kind == "play":
			lines.append("Played %s" % event.card)
		elif event.kind == "damage":
			if event.amount > 0:
				lines.append("%s lost %d HP" % [event.actor, event.amount])
			elif event.absorbed > 0:
				lines.append("%s blocked %d" % [event.actor, event.absorbed])
		elif event.kind == "relic":
			lines.append("%s triggered" % rules.relic_definitions[event.id].name)
		elif event.kind == "potion":
			lines.append("Used %s" % rules.potion_definitions[event.id].name)
		elif event.kind == "guard_break":
			lines.append("Guard shattered. Double Toll interrupted.")
		elif event.kind == "heal":
			lines.append("%s recovered %d HP" % [event.actor, event.amount])
	event_label.text = "  •  ".join(lines.slice(maxi(0, lines.size() - 4)))

func _intent_text(intent: Variant) -> String:
	if intent == null:
		return "Defeated"
	match intent.kind:
		"brace":
			return "Brace  ·  Gain %d Block\nDouble Toll follows next turn." % intent.amount
		"charged_attack":
			return "Double Toll  ·  %d × %d damage\nBreak its remaining Block to interrupt." % [intent.amount, intent.get("hits", 1)]
		"recover":
			return "Interrupted  ·  No attack this turn"
	var value := "%s  ·  %d" % [str(intent.kind).capitalize(), intent.amount]
	if intent.has("hits"):
		value += " × %d" % intent.hits
	return value

func _animate_feedback(events: Array) -> void:
	if feedback_tween != null and feedback_tween.is_valid():
		feedback_tween.kill()
	hero_panel.modulate = Color.WHITE
	if reduced_motion.button_pressed:
		return
	var tints := {}
	for event in events:
		var panel: Control
		var tint := Color("#ffc0ab")
		if event.kind == "damage":
			panel = hero_panel if event.target == -1 else enemy_row.get_child(event.target)
			if event.amount == 0:
				tint = Color("#b3d9f5")
		elif event.kind == "guard_break":
			panel = enemy_row.get_child(event.target)
			tint = Color("#ffffff") * 1.25
			tint.a = 1.0
		else:
			continue
		tints[panel] = tint
	if tints.is_empty():
		return
	feedback_tween = create_tween().set_parallel()
	for panel in tints:
		panel.modulate = tints[panel]
		feedback_tween.tween_property(panel, "modulate", Color.WHITE, 0.22)

func _status_text(statuses: Dictionary) -> String:
	var parts: Array[String] = []
	for key in statuses:
		var amount: int = statuses[key]
		if amount != 0:
			parts.append("%s %d" % [str(key).capitalize(), amount])
	return "\n" + ", ".join(parts) if not parts.is_empty() else ""

func _effect_text(effects: Array) -> String:
	return effect_text(effects, card_definitions)

static func effect_text(effects: Array, definitions: Dictionary) -> String:
	var parts: Array[String] = []
	for effect in effects:
		var kind: String = effect.kind
		var amount: int = effect.amount
		match kind:
			"attack":
				var hits: int = effect.get("hits", 1)
				parts.append("Deal %d damage" % amount if hits == 1 else "Deal %d × %d" % [amount, hits])
			"attack_guard":
				parts.append("Deal %d. +%d vs Block" % [amount, effect.bonus])
			"area":
				parts.append("Deal %d to all" % amount)
			"block":
				parts.append("Gain %d Block" % amount)
			"block_exhaust":
				parts.append("%d Block +1 per Exhaust" % amount)
			"draw":
				parts.append("Draw %d" % amount)
			"energy":
				parts.append("Gain %d Energy" % amount)
			"status":
				parts.append("%s %d %s" % [str(effect.status).capitalize(), amount, effect.target])
			"create":
				var created: Dictionary = definitions.get(effect.card, {})
				parts.append("Create %d %s" % [amount, created.get("name", effect.card)])
			"selfLoss":
				parts.append("Lose %d HP" % amount)
			"heal":
				parts.append("Recover %d HP" % amount)
	return "\n".join(parts)

func _card_tooltip(card: Dictionary) -> String:
	var detail := _effect_text(card.effects)
	for keyword in ["exhaust", "retain", "ethereal"]:
		if card.get(keyword, false):
			detail += "\n" + {
				"exhaust": "Exhaust: Remove this card from the cycle after play.",
				"retain": "Retain: Keep this card in hand at turn end.",
				"ethereal": "Ethereal: Exhaust this card if it is in hand at turn end."
			}[keyword]
	if card.has("upgrade") and not card.upgraded:
		detail += "\n\nUpgrade · %d Energy\n%s" % [
			card.upgrade.get("cost", card.cost), _effect_text(card.upgrade.effects)]
	return detail

func _on_card_pressed(uid: int) -> void:
	if busy or combat.is_empty():
		return
	var current: Dictionary = rules.view(combat)
	for item in current.hand:
		if item.uid == uid:
			if item.target:
				selected_uid = uid
				message_label.text = "Choose a living enemy for %s. Escape cancels." % item.name
				_render()
			else:
				_commit({"type": "play", "uid": uid})
			return

func _on_enemy_pressed(index: int) -> void:
	if selected_uid < 0 or busy:
		return
	_commit({"type": "play", "uid": selected_uid, "target": index})

func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var target: int = stage.pick_enemy(event.position)
		if target >= 0 and selected_uid >= 0:
			_on_enemy_pressed(target)
			stage_pointer.accept_event()

func _drag_card(_point: Vector2, button: Button, card: Dictionary) -> Variant:
	if busy or button.disabled:
		return null
	var preview := PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_theme_stylebox_override("panel", _panel(Color("#383750"), Color("#efcf90"), 2))
	preview.add_child(_label(card.name, 16, Color("#fff1d9")))
	button.set_drag_preview(preview)
	stage.set_targeting(card.target)
	return {"uid": card.uid, "needs_target": card.target}

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and is_instance_valid(stage):
		stage.set_targeting(selected_uid >= 0)

func _can_drop_on_stage(point: Vector2, data: Variant) -> bool:
	if busy or not data is Dictionary or not data.has("uid") or not data.has("needs_target"):
		return false
	var target: int = stage.pick_enemy(point)
	return rules.rejection(combat, {"type": "play", "uid": data.uid, "target": target}) == null

func _drop_on_stage(point: Vector2, data: Variant) -> void:
	if _can_drop_on_stage(point, data):
		_commit({"type": "play", "uid": data.uid, "target": stage.pick_enemy(point)})

func _end_turn() -> void:
	if busy or combat.is_empty():
		return
	selected_uid = -1
	_commit({"type": "end"})

func _on_potion_pressed(slot: int) -> void:
	if busy or combat.is_empty():
		return
	selected_uid = -1
	_commit({"type": "potion", "slot": slot})

func _commit(command: Dictionary) -> void:
	busy = true
	var event_start: int = combat.events.size()
	var result: Dictionary = rules.dispatch(combat, command)
	selected_uid = -1
	busy = false
	if result.ok:
		message_label.text = "Choose a card to play. Press Escape to cancel targeting."
	else:
		message_label.text = result.reason
	_render()
	if result.ok:
		var recent: Array = combat.events.slice(event_start)
		_animate_feedback(recent)
		stage.present(command, recent)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and selected_uid >= 0:
			selected_uid = -1
			message_label.text = "Choose a card to play."
			_render()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE and not event.alt_pressed and not event.ctrl_pressed \
			and not event.meta_pressed and not seed_input.has_focus() \
			and not encounter_picker.has_focus() and not encounter_picker.get_popup().visible \
			and not deck_picker.has_focus() and not deck_picker.get_popup().visible \
			and not reduced_motion.has_focus():
			_end_turn()
			get_viewport().set_input_as_handled()
