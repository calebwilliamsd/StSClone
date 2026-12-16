extends Control
## A full-screen spread of cards: a pile, the deck, or a choice to make. Cards
## come as {"definition", "text", "count", "note", "tooltip", "key"}.

signal picked(key: Variant)
signal closed

const CombatCard = preload("res://scripts/combat_card.gd")
const Style = preload("res://scripts/slice/slice_style.gd")
const Sounds = preload("res://scripts/slice/slice_audio.gd")

var heading: Label
var note: Label
var grid: HFlowContainer
var close_button: Button
var choosing := false
var reduce_motion := false

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	hide()
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.05, 0.86)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 22
	column.offset_bottom = -20
	column.offset_left = 40
	column.offset_right = -40
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	heading = Style.label("", "title", 34, Style.GOLD, 8)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	note = Style.label("", "body", 17, Style.INK_DIM, 4)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.follow_focus = true
	column.add_child(scroll)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 18)
	scroll.add_child(inset)
	grid = HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 22)
	inset.add_child(grid)
	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(190, 50)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	column.add_child(close_button)

func open(title: String, detail: String, cards: Array, pick := false) -> void:
	choosing = pick
	heading.text = title
	note.text = detail
	note.visible = not detail.is_empty()
	close_button.text = "Cancel" if pick else "Close"
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for entry in cards:
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 2)
		var card := CombatCard.new()
		card.configure(entry.definition, entry.text, true, false, reduce_motion)
		card.card_scale = 0.88
		card.tooltip_text = entry.get("tooltip", "")
		holder.add_child(card)
		var tag: String = entry.get("note", "")
		if entry.get("count", 1) > 1:
			tag = "×%d" % entry.count + ("  " + tag if not tag.is_empty() else "")
		if not tag.is_empty():
			var mark := Style.label(tag, "number", 19, Style.GOLD, 6)
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			holder.add_child(mark)
		if pick:
			card.pressed.connect(func(): picked.emit(entry.key))
		grid.add_child(holder)
	if not visible:
		Sounds.ui("deck_open")
	show()
	if grid.get_child_count() > 0 and pick:
		grid.get_child(0).get_child(0).grab_focus.call_deferred()
	else:
		close_button.grab_focus.call_deferred()

func close() -> void:
	if not visible:
		return
	hide()
	Sounds.ui("deck_close")
	closed.emit()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("end_turn") and not event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
