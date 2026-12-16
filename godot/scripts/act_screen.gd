extends Control

const ActRun = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Save = preload("res://scripts/run_save.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const BattleScene = preload("res://scenes/combat_lab.tscn")
const BattleUI = preload("res://scripts/combat_lab.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SettingsDialog = preload("res://scripts/settings_dialog.gd")
const Audio = preload("res://scripts/slice/slice_audio.gd")
const Achievements = preload("res://scripts/achievements.gd")
const RouteMap = preload("res://scripts/route_map.gd")
const RouteGuide = preload("res://scripts/route_guide.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const Profiles = preload("res://scripts/profiles.gd")
const Controls = preload("res://scripts/controls.gd")
const Music = preload("res://scripts/music_player.gd")
const CardText = preload("res://scripts/card_text.gd")
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const ROOM_LABELS := {
	"fight": "Fight", "elite": "Elite", "rest": "Rest", "shop": "Merchant",
	"event": "Event", "treasure": "Treasure", "boss": "Boss"
}
const GOLD := Color("#edcf9b")

var run
var map_layout: MarginContainer
var route_board: RouteMap
var route_guide: RouteGuide
var room_actions: VBoxContainer
var resources: Label
var oath_note: Label
var phase_heading: Label
var room_description: Label
var room_message: Label
var seed_input: LineEdit
var title: Label
var oath_picker: OptionButton
var character_picker: OptionButton
# The profile slot the title screen chose decides both files. Tests may still
# set either path directly.
var save_path: String = Profiles.run_path(Profiles.active)
var ledger_path: String = Profiles.ledger_path(Profiles.active)
var ledger: Dictionary
var run_recovered := false
var ledger_recovered := false
var attempt_id := ""
var new_run_button: Button
var lab_button: Button
var deck_dialog: AcceptDialog
var deck_list: RichTextLabel
var history_dialog: AcceptDialog
var history_list: RichTextLabel
var potion_button: Button
var potion_dialog: AcceptDialog
var potion_slots: VBoxContainer
var removal_dialog: AcceptDialog
var removal_list: ItemList
var removal_preview: RichTextLabel
var removal_choices: Array
var removal_mode := "shop"
var event_choice_id := ""
var event_relic := ""
var transform_upgraded := false
var selection_summary := ""
var route_tiles: Dictionary = {}
var battle: Control
var cards: Dictionary
var relics: Dictionary
var potions: Dictionary
var settings_path: String = Settings.DEFAULT_PATH
var settings_dialog
var audio
var pause_menu
# The first new run offers How to play once. Headless test runs skip it.
var tutorial_hint_enabled := DisplayServer.get_name() != "headless"
var tutorial_hint: ConfirmationDialog
# Set by the title screen: "new" clears the saved run before starting.
static var launch := ""

func _ready() -> void:
	get_tree().paused = false
	get_window().min_size = Vector2i(900, 700)
	if "--vertical-slice" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred("res://scenes/vertical_slice.tscn")
		return
	Settings.apply_saved(get_window(), settings_path)
	audio = Audio.new()
	add_child(audio)
	cards = GameContent.cards()
	relics = GameContent.relics()
	potions = GameContent.potions()
	ledger = Ledger.fresh()
	var history_error := ""
	if not ledger_path.is_empty() and Save.exists(ledger_path):
		var receipt := Save.read(ledger_path, Ledger.restore)
		if receipt.ok:
			ledger = receipt.ledger
			ledger_recovered = receipt.recovered
		else:
			history_error = "Could not load run history. " + str(receipt.reason)
	_build_screen()
	if launch == "new":
		Save.remove(save_path)
	launch = ""
	if not _resume_run():
		_new_run()
	if not history_error.is_empty():
		room_message.text = (room_message.text + "\n" + history_error).strip_edges()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#171c29"))

func _build_screen() -> void:
	map_layout = MarginContainer.new()
	map_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "left", "bottom", "right"]:
		map_layout.add_theme_constant_override("margin_" + side, 26)
	add_child(map_layout)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 14)
	map_layout.add_child(frame)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	frame.add_child(header)
	title = _label("The Tideworks", 32, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_label(tr("ACT_SEED"), 16))
	seed_input = LineEdit.new()
	seed_input.text = "42"
	seed_input.custom_minimum_size = Vector2(112, 40)
	header.add_child(seed_input)
	oath_picker = OptionButton.new()
	oath_picker.custom_minimum_size = Vector2(178, 40)
	oath_picker.fit_to_longest_item = false
	oath_picker.clip_text = true
	oath_picker.accessibility_name = tr("ACT_OATH_NAME")
	for oath in Campaign.OATHS:
		oath_picker.add_item(oath.name)
	_refresh_oaths()
	oath_picker.item_selected.connect(_oath_selected)
	oath_picker.tooltip_text = Campaign.oath_description(0)
	header.add_child(oath_picker)
	new_run_button = _button(tr("ACT_NEW_RUN"))
	new_run_button.custom_minimum_size.x = 96
	new_run_button.pressed.connect(_new_run)
	header.add_child(new_run_button)
	var slice_button := _button(tr("ACT_SLICE"))
	slice_button.custom_minimum_size.x = 140
	slice_button.tooltip_text = tr("ACT_SLICE_TIP")
	slice_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/vertical_slice.tscn"))
	header.add_child(slice_button)
	lab_button = _button(tr("ACT_LAB"))
	lab_button.custom_minimum_size.x = 154
	lab_button.pressed.connect(func(): get_tree().change_scene_to_packed(BattleScene))
	header.add_child(lab_button)
	var settings_button := _button(tr("ACT_SETTINGS"))
	settings_button.custom_minimum_size.x = 104
	settings_button.tooltip_text = tr("ACT_SETTINGS_TIP")
	settings_dialog = SettingsDialog.new(settings_path)
	add_child(settings_dialog)
	settings_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_button.pressed.connect(settings_dialog.open)
	settings_dialog.settings_changed.connect(func(changed: Dictionary):
		if route_board.still != changed.reduced_motion:
			route_board.still = changed.reduced_motion
			if run != null:
				_render_route())
	header.add_child(settings_button)
	var menu_button := _button(tr("ACT_MENU"))
	menu_button.custom_minimum_size.x = 86
	menu_button.tooltip_text = tr("ACT_MENU_TIP")
	header.add_child(menu_button)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	menu_button.pressed.connect(pause_menu.open)
	pause_menu.settings_requested.connect(settings_dialog.open)
	pause_menu.restart_requested.connect(restart_run)
	pause_menu.title_requested.connect(quit_to_title)
	pause_menu.quit_requested.connect(func(): get_tree().quit())

	var status := HBoxContainer.new()
	frame.add_child(status)
	var status_copy := VBoxContainer.new()
	status_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_copy.add_theme_constant_override("separation", 0)
	status.add_child(status_copy)
	resources = _label("", 18)
	status_copy.add_child(resources)
	oath_note = _label("", 14, Color("#d6c5a5"))
	oath_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	oath_note.mouse_filter = Control.MOUSE_FILTER_PASS
	status_copy.add_child(oath_note)
	character_picker = OptionButton.new()
	character_picker.custom_minimum_size = Vector2(158, 40)
	character_picker.accessibility_name = tr("ACT_CHARACTER_NAME")
	for id in Characters.IDS:
		character_picker.add_item(Characters.profile(id).label)
	character_picker.item_selected.connect(_character_selected)
	status.add_child(character_picker)
	potion_button = _button(tr("ACT_POTIONS"))
	potion_button.custom_minimum_size.x = 112
	potion_button.pressed.connect(_show_potions)
	status.add_child(potion_button)
	var deck_button := _button(tr("ACT_VIEW_DECK"))
	deck_button.custom_minimum_size.x = 111
	deck_button.pressed.connect(_show_deck)
	status.add_child(deck_button)
	var history_button := _button(tr("ACT_RECORDS"))
	history_button.custom_minimum_size.x = 116
	history_button.pressed.connect(_show_history)
	status.add_child(history_button)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	frame.add_child(body)

	var board_panel := PanelContainer.new()
	board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_panel.add_theme_stylebox_override("panel", _style("#202536", "#4c4750", 1))
	body.add_child(board_panel)
	route_board = RouteMap.new()
	route_board.custom_minimum_size = Vector2(455, 540)
	route_board.still = Settings.load_from(settings_path).reduced_motion
	route_board.room_hovered.connect(_preview_room)
	board_panel.add_child(route_board)

	var detail := PanelContainer.new()
	detail.custom_minimum_size = Vector2(425, 0)
	detail.add_theme_stylebox_override("panel", _style("#252a3a", "#695849", 1))
	body.add_child(detail)
	var margin := MarginContainer.new()
	for side in ["top", "left", "bottom", "right"]:
		margin.add_theme_constant_override("margin_" + side, 15)
	detail.add_child(margin)
	var room_panel := VBoxContainer.new()
	room_panel.add_theme_constant_override("separation", 10)
	margin.add_child(room_panel)
	phase_heading = _label("", 26, GOLD)
	room_panel.add_child(phase_heading)
	room_description = _label("", 17)
	room_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_panel.add_child(room_description)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room_panel.add_child(scroll)
	room_actions = VBoxContainer.new()
	room_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_actions.add_theme_constant_override("separation", 9)
	scroll.add_child(room_actions)
	route_guide = RouteGuide.new()
	room_panel.add_child(route_guide)
	room_message = _label("", 16, GOLD)
	room_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_panel.add_child(room_message)
	deck_dialog = AcceptDialog.new()
	deck_dialog.title = tr("ACT_DECK_TITLE")
	deck_list = RichTextLabel.new()
	deck_list.custom_minimum_size = Vector2(460, 490)
	deck_dialog.add_child(deck_list)
	add_child(deck_dialog)
	history_dialog = AcceptDialog.new()
	history_dialog.title = tr("ACT_RECORDS_TITLE")
	history_list = RichTextLabel.new()
	history_list.custom_minimum_size = Vector2(600, 520)
	history_list.bbcode_enabled = true
	history_dialog.add_child(history_list)
	add_child(history_dialog)
	potion_dialog = AcceptDialog.new()
	potion_dialog.title = tr("ACT_POTIONS_TITLE")
	potion_dialog.ok_button_text = tr("ACT_DONE")
	potion_slots = VBoxContainer.new()
	potion_slots.custom_minimum_size.x = 410
	potion_slots.add_theme_constant_override("separation", 10)
	potion_dialog.add_child(potion_slots)
	add_child(potion_dialog)
	removal_dialog = AcceptDialog.new()
	removal_dialog.ok_button_text = tr("ACT_REMOVE_SELECTED")
	removal_dialog.add_cancel_button(tr("ACT_CANCEL"))
	removal_dialog.confirmed.connect(_confirm_removal)
	removal_dialog.canceled.connect(_cancel_selection)
	var picker_body := VBoxContainer.new()
	picker_body.add_theme_constant_override("separation", 9)
	removal_list = ItemList.new()
	removal_list.custom_minimum_size = Vector2(420, 270)
	removal_list.add_theme_font_size_override("font_size", 19)
	removal_list.item_selected.connect(_preview_selection)
	picker_body.add_child(removal_list)
	removal_preview = RichTextLabel.new()
	removal_preview.custom_minimum_size = Vector2(420, 120)
	removal_preview.scroll_active = true
	picker_body.add_child(removal_preview)
	removal_dialog.add_child(picker_body)
	add_child(removal_dialog)
	resized.connect(queue_redraw)

func _new_run() -> void:
	if run != null and not _record_finished_run():
		return
	var seed_text := seed_input.text.strip_edges()
	if not seed_text.is_valid_int() or int(seed_text) < 0 or int(seed_text) > 4294967295:
		room_message.text = "Enter a whole seed from 0 to 4294967295."
		if run != null:
			character_picker.select(Characters.IDS.find(run.character_id()))
			character_picker.tooltip_text = Characters.profile(run.character_id()).description
		return
	var difficulty: int = mini(oath_picker.selected, ledger.highest_oath)
	oath_picker.select(difficulty)
	var character: String = Characters.IDS[character_picker.selected]
	run = ActRun.new(int(seed_text), [], Campaign.ACTS.size(), difficulty, ActRun.VERSION, character)
	cards = GameContent.cards(run.state.version)
	attempt_id = Crypto.new().generate_random_bytes(16).hex_encode()
	room_message.text = ""
	_render()
	_offer_tutorial()

func _offer_tutorial() -> void:
	if not tutorial_hint_enabled or Settings.tutorial_seen(settings_path):
		return
	Settings.mark_tutorial_seen(settings_path)
	if tutorial_hint == null:
		tutorial_hint = ConfirmationDialog.new()
		tutorial_hint.title = "New here?"
		tutorial_hint.dialog_text = "How to play explains a run in a few short pages.\nYou can also open it later from the title screen or the pause menu."
		tutorial_hint.ok_button_text = "Show me"
		tutorial_hint.cancel_button_text = "Not now"
		tutorial_hint.confirmed.connect(func(): pause_menu.how_to_play.open())
		add_child(tutorial_hint)
	tutorial_hint.popup_centered.call_deferred()

# Starts the current run over from the first room with the same character, seed
# and oath. The abandoned attempt is not recorded.
func restart_run() -> void:
	pause_menu.close()
	if run == null:
		return
	if is_instance_valid(battle):
		battle.queue_free()
		battle = null
	map_layout.show()
	seed_input.text = str(run.state.seed)
	character_picker.select(Characters.IDS.find(run.character_id()))
	oath_picker.select(run.state.difficulty)
	var finished: bool = run.state.result != null
	if not finished:
		run = null
	_new_run()
	_save_run()
	room_message.text = "Run restarted."

func quit_to_title() -> void:
	pause_menu.close()
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file(TITLE_SCENE)

func _character_selected(index: int) -> void:
	character_picker.tooltip_text = Characters.profile(Characters.IDS[index]).description
	if run != null and run.state.result == null and run.state.act == 0 and run.state.visited.is_empty():
		_new_run()

func _resume_run() -> bool:
	if save_path.is_empty() or not Save.exists(save_path):
		return false
	var restored := Save.read(save_path, Snapshot.restore)
	if not restored.ok:
		_new_run()
		room_message.text = restored.reason
		return true
	run = restored.run
	cards = GameContent.cards(run.state.version)
	run_recovered = restored.recovered
	attempt_id = str(restored.snapshot.get("attempt_id", ""))
	seed_input.text = str(run.state.seed)
	character_picker.select(Characters.IDS.find(run.character_id()))
	oath_picker.select(run.state.difficulty)
	oath_picker.tooltip_text = Campaign.oath_description(run.state.difficulty)
	if run.state.phase == "combat":
		_open_battle(restored.combat)
	else:
		_render()
		room_message.text = "Recovered the previous autosave." if run_recovered else "Run resumed."
		_record_finished_run()
	return true

func _save_run(commands: Array = []) -> void:
	if save_path.is_empty():
		return
	var snapshot := Snapshot.take(run, commands)
	snapshot["attempt_id"] = attempt_id
	var receipt := Save.write(snapshot, save_path, run_recovered)
	if receipt.ok:
		run_recovered = false
	else:
		var message := "Autosave failed. " + str(receipt.reason)
		if is_instance_valid(battle):
			battle.message_label.text = message
		else:
			room_message.text = message

func _label(value: String, font_size: int, color := Color("#e5decb")) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _style(background: String, border: String, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(background)
	style.border_color = Color(border)
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(8)
	return style

func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 42
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_disabled_color", Color("#b5a99e"))
	for style_entry in [["normal", "#383342"], ["hover", "#564757"], ["pressed", "#635059"]]:
		var box := _style(style_entry[1], "#b09161", 1)
		box.content_margin_left = 11
		box.content_margin_right = 11
		button.add_theme_stylebox_override(style_entry[0], box)
	button.pressed.connect(func():
		if audio != null:
			audio.play("button"))
	return button

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _render() -> void:
	var state: Dictionary = run.state
	var profile := Characters.profile(run.character_id())
	title.text = Campaign.act(state.act).name
	var held: int = state.potions.filter(func(slot): return slot != null).size()
	resources.text = "Act %d/%d · %d/%d HP · %d gold · %d cards · %d relics" % [
		state.act + 1, state.actCount, state.hp, state.maxHp, state.gold, state.deck.size(), state.relics.size()]
	potion_button.text = "Potions %d/%d" % [held, state.potions.size()]
	var can_reset: bool = (state.act == 0 and state.visited.is_empty()) or state.result != null
	character_picker.visible = can_reset
	character_picker.tooltip_text = Characters.profile(Characters.IDS[character_picker.selected]).description
	if not can_reset:
		resources.text = profile.label + "    ·    " + resources.text
	var inventory: Array[String] = []
	for id in state.relics:
		inventory.append(relics[id].name)
	for id in state.potions:
		if id != null:
			inventory.append(potions[id].name)
	resources.tooltip_text = "Inventory\n" + "\n".join(inventory)
	resources.mouse_filter = Control.MOUSE_FILTER_PASS
	seed_input.editable = can_reset
	oath_picker.disabled = not can_reset
	_update_oath_note()
	new_run_button.visible = can_reset
	lab_button.visible = can_reset
	_render_route()
	_render_room()
	Music.request(music_context())

func _render_route() -> void:
	var names := {}
	for floor in run.state.map:
		for room in floor:
			var words: String = run.boss_name() if room.kind == "boss" else ROOM_LABELS[room.kind]
			names[room.id] = words + ("  ✓" if room.id in run.state.visited else "")
	route_board.show_run(run, names, _enter_room, _button)
	route_tiles = route_board.tiles
	route_guide.visible = run.state.phase == "route"
	room_actions.get_parent().visible = not route_guide.visible
	_preview_room("")

func _preview_room(room_id: String) -> void:
	route_guide.describe(route_board.rooms.get(room_id, {}), route_board.rooms, run.boss_name(),
		route_board.tiles[room_id] if route_board.tiles.has(room_id) else null)

func _enter_room(room_id: String) -> void:
	var result: Dictionary = run.enter(room_id)
	if not result.ok:
		room_message.text = result.reason
		return
	room_message.text = ""
	if run.state.phase == "combat":
		_open_battle()
	else:
		_render()
	_save_run()

func _open_battle(restored: Dictionary = {}) -> void:
	battle = BattleScene.instantiate()
	var options: Dictionary = run.combat_options()
	options["regionName"] = Campaign.TRIAL_REGION if run.state.roomKind == "trial" else Campaign.act(run.state.act).name
	battle.prepare_encounter(options, restored, run.state.version)
	battle.fight_finished.connect(_finish_battle)
	battle.command_accepted.connect(_save_run)
	battle.menu_requested.connect(pause_menu.open)
	map_layout.hide()
	add_child(battle)
	Music.request(music_context())

# The music for what the screen shows: the fight, the route, or the end of the run.
func music_context() -> String:
	if run == null:
		return "map"
	if run.state.result != null:
		return "victory" if run.state.result == "victory" else "defeat"
	if is_instance_valid(battle):
		return Music.context_for_room(str(run.state.roomKind))
	return "map"

func _finish_battle(final_state: Dictionary) -> void:
	var result: Dictionary = run.finish_combat(final_state)
	if not result.ok:
		push_error(result.reason)
		return
	battle.hide()
	battle.queue_free()
	battle = null
	map_layout.show()
	_render()
	_save_run()
	_record_finished_run()

func _action(value: String, callback: Callable, tooltip := "", available := true) -> void:
	var button := _button(value)
	button.pressed.connect(callback)
	button.tooltip_text = tooltip
	button.disabled = not available
	room_actions.add_child(button)

# Boss relics can carry a cost, so the full text is on the button instead of in a tooltip.
func _relic_action(verb: String, id: String, choice: String) -> void:
	_action("%s %s\n%s" % [verb, relics[id].name, relics[id].description],
		func(): _choose(run.choose_boss_reward.bind(choice)))
	var button: Button = room_actions.get_child(-1)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 92

func _choose(callback: Callable) -> void:
	var result: Dictionary = callback.call()
	room_message.text = "" if result.ok else result.reason
	if result.ok:
		if run.state.phase == "combat":
			_open_battle()
		else:
			_render()
		_save_run()
		_record_finished_run()

func _choose_event(choice_id: String) -> void:
	_choose(run.choose_event.bind(choice_id))

func _show_deck() -> void:
	deck_dialog.title = Characters.profile(run.character_id()).label + " deck"
	var entries := {}
	var type_counts := {}
	for entry in run.state.deck:
		var id: String = entry if entry is String else entry.card
		var upgraded: bool = entry is Dictionary and entry.get("upgraded", false)
		var kind: String = cards[id].type
		var key := id + ("+" if upgraded else "")
		if not entries.has(key):
			entries[key] = {"id": id, "name": _card_name(entry), "upgraded": upgraded, "type": kind, "count": 0}
		entries[key].count += 1
		type_counts[kind] = type_counts.get(kind, 0) + 1
	deck_list.clear()
	for kind in ["attack", "skill", "power", "status", "curse"]:
		if not type_counts.has(kind):
			continue
		deck_list.push_color(GOLD)
		deck_list.add_text("%s · %d\n" % [{
			"attack": "Attacks", "skill": "Skills", "power": "Powers", "status": "Statuses", "curse": "Curses"
		}[kind], type_counts[kind]])
		deck_list.pop()
		for entry in entries.values():
			if entry.type != kind:
				continue
			deck_list.push_bold()
			deck_list.add_text(entry.name + (" ×%d" % entry.count if entry.count > 1 else "") + "\n")
			deck_list.pop()
			deck_list.add_text(_describe_card(entry.id, entry.upgraded) + "\n\n")
	deck_dialog.popup_centered()
	deck_list.scroll_to_line(0)

func _show_potions() -> void:
	_render_potion_slots()
	potion_dialog.popup_centered()

func _render_potion_slots() -> void:
	_clear(potion_slots)
	potion_dialog.title = "Potions · %d slots" % run.state.potions.size()
	for slot in range(run.state.potions.size()):
		var id: Variant = run.state.potions[slot]
		if id == null:
			potion_slots.add_child(_label("Empty slot", 17))
			continue
		var potion: Dictionary = potions[id]
		potion_slots.add_child(_label(potion.name + " · " + potion.description, 17))
		if run.state.version >= ActRun.ECONOMY_VERSION and run.state.result == null:
			var discard := _button("Discard " + potion.name)
			discard.pressed.connect(_discard_potion.bind(slot))
			potion_slots.add_child(discard)

func _discard_potion(slot: int) -> void:
	_choose(run.discard_potion.bind(slot))
	_render_potion_slots()

func _show_removal() -> void:
	var offers: Dictionary = run.state.offers
	removal_mode = "shop"
	event_choice_id = ""
	selection_summary = "Pay %d gold" % offers.remove_cost
	removal_choices = offers.removable_indices.duplicate()
	removal_dialog.title = "Remove a card · %d gold" % offers.remove_cost
	removal_dialog.ok_button_text = "Remove selected card"
	_populate_selection()

func _show_event_picker(choice: Dictionary) -> void:
	removal_mode = str(choice.selection)
	event_choice_id = str(choice.id)
	var cost: Dictionary = choice.get("cost", {})
	var reward: Dictionary = choice.get("reward", {})
	selection_summary = "Pay %d gold" % cost.gold if cost.has("gold") else \
		"Lose %d HP" % cost.hp if cost.has("hp") else ""
	if removal_mode == "sell":
		selection_summary = "Gain %d gold" % reward.gold
		if reward.get("heal", 0) > 0:
			selection_summary += " and recover %d HP" % reward.heal
	elif removal_mode == "potion":
		selection_summary = "Gain %d maximum HP" % reward.max_hp if reward.has("max_hp") else "Recover %d HP" % reward.heal
	elif removal_mode == "relic" and reward.has("relic"):
		selection_summary = "Take %s" % relics[reward.relic].name
	if removal_mode != "sell" and reward.get("gold", 0) > 0:
		selection_summary = "Gain %d gold" % reward.gold if selection_summary.is_empty() else selection_summary + " and gain %d gold" % reward.gold
	if removal_mode not in ["sell", "upgrade", "copy"] and reward.get("heal", 0) > 0 and "recover" not in selection_summary.to_lower():
		selection_summary = "Recover %d HP" % reward.heal if selection_summary.is_empty() else selection_summary + " and recover %d HP" % reward.heal
	event_relic = str(reward.relic) if removal_mode == "relic" and reward.has("relic") else ""
	transform_upgraded = removal_mode == "transform" and reward.get("upgraded", false)
	removal_choices = choice.indices.duplicate()
	var title_text := "Sell a card" if removal_mode == "sell" else str(choice.label)
	# The preview repeats the terms, so a title too long for the window keeps only the choice.
	var full_title := title_text + (" · " + selection_summary if not selection_summary.is_empty() else "")
	removal_dialog.title = full_title if full_title.length() <= 50 else title_text
	removal_dialog.ok_button_text = {
		"remove": "Remove selected card", "upgrade": "Upgrade selected card", "copy": "Copy selected card",
		"sell": "Sell selected card", "potion": "Spend selected potion",
		"relic": "Leave selected relic" if not event_relic.is_empty() else "Sell selected relic", "transform": "Change selected card"
	}[removal_mode]
	_populate_selection()

func _populate_selection() -> void:
	var spending_potion := removal_mode == "potion"
	var upgrades := removal_mode == "upgrade"
	var tall_preview := removal_mode in ["upgrade", "transform", "relic", "potion"]
	removal_list.custom_minimum_size.y = 150 if spending_potion else (215 if tall_preview else 270)
	removal_preview.custom_minimum_size.y = 236 if tall_preview else 120
	removal_list.clear()
	for index in removal_choices:
		if spending_potion:
			var potion: Dictionary = potions[run.state.potions[index]]
			removal_list.add_item("Slot %d · %s" % [index + 1, potion.name])
			removal_list.set_item_tooltip(removal_list.item_count - 1, str(potion.description))
		elif removal_mode == "relic":
			var relic: Dictionary = relics[run.state.relics[index]]
			removal_list.add_item(str(relic.name))
			removal_list.set_item_tooltip(removal_list.item_count - 1, str(relic.description))
		else:
			var entry: Variant = run.state.deck[index]
			var id: String = entry if entry is String else entry.card
			var name := _card_name(entry)
			if removal_mode in ["copy", "sell"]:
				name += " · Deck slot %d" % (index + 1)
			removal_list.add_item(name)
			var current: String = _describe_card(id, entry is Dictionary and entry.get("upgraded", false))
			var after: String = _describe_card(id, true) if upgrades else ""
			removal_list.set_item_tooltip(removal_list.item_count - 1,
				current + ("\n\nAfter upgrade\n" + after if not after.is_empty() else ""))
	removal_preview.text = "Choose a potion to spend." if spending_potion else \
		"Choose a relic to leave behind." if removal_mode == "relic" else \
		"Choose a card. Its current effects%s appear here." % (" and upgraded effects" if upgrades else "")
	if not selection_summary.is_empty():
		removal_preview.text += "\n" + selection_summary + " on confirmation."
	removal_dialog.get_ok_button().disabled = true
	removal_dialog.popup_centered()

func _preview_selection(index: int) -> void:
	if index < 0 or index >= removal_choices.size():
		return
	var slot: int = removal_choices[index]
	if removal_mode == "potion":
		var potion: Dictionary = potions[run.state.potions[slot]]
		removal_preview.text = "Slot %d · %s\nCombat effect · %s\nSpent here." % [slot + 1, potion.name, potion.description]
	elif removal_mode == "relic":
		var relic: Dictionary = relics[run.state.relics[slot]]
		removal_preview.text = "Leaving · %s\n%s" % [relic.name, relic.description]
		if not event_relic.is_empty():
			removal_preview.text += "\n\nTaking · %s\n%s" % [relics[event_relic].name, relics[event_relic].description]
	else:
		var entry: Variant = run.state.deck[slot]
		var id: String = entry if entry is String else entry.card
		var upgraded: bool = entry is Dictionary and entry.get("upgraded", false)
		removal_preview.text = "Current · %s\n%s" % [_card_name(entry), _describe_card(id, upgraded)]
		if removal_mode == "upgrade":
			removal_preview.text += "\n\nAfter · %s+\n%s" % [cards[id].name, _describe_card(id, true)]
		elif removal_mode == "transform":
			removal_preview.text += "\n\nIt becomes a random %scard for your character. You will not see which until it is done." \
				% ("upgraded " if transform_upgraded else "")
	if not selection_summary.is_empty():
		removal_preview.text += "\n\n" + selection_summary + " on confirmation."
	removal_preview.scroll_to_line(0)
	removal_dialog.get_ok_button().disabled = false

func _cancel_selection() -> void:
	removal_choices.clear()
	event_choice_id = ""
	selection_summary = ""
	removal_preview.text = ""

func _confirm_removal() -> void:
	var selection := removal_list.get_selected_items()
	if not selection.is_empty() and selection[0] < removal_choices.size():
		var slot: int = removal_choices[selection[0]]
		if removal_mode == "shop":
			_choose(run.shop_action.bind("remove", slot))
		else:
			_choose(run.choose_event.bind(event_choice_id, slot))
	_cancel_selection()

func _refresh_oaths() -> void:
	for index in range(Campaign.OATHS.size()):
		var unlocked: bool = index <= ledger.highest_oath
		oath_picker.set_item_disabled(index, not unlocked)
		oath_picker.set_item_text(index, Campaign.oath(index).name + ("" if unlocked else " · Locked"))
		var item_hint: String = Campaign.oath_description(index)
		if not unlocked:
			item_hint = "Locked. Win on %s to unlock.\n%s" % [Campaign.oath(index - 1).name, item_hint]
		elif index == ledger.highest_oath and index + 1 < Campaign.OATHS.size():
			item_hint += "\nWin on this oath to unlock %s." % Campaign.oath(index + 1).name
		oath_picker.get_popup().set_item_tooltip(index, item_hint)
	_update_oath_note()

func _oath_selected(index: int) -> void:
	oath_picker.tooltip_text = Campaign.oath_description(index)
	_update_oath_note()

func _update_oath_note() -> void:
	if oath_note == null or oath_picker == null or oath_picker.selected < 0:
		return
	var index: int = oath_picker.selected
	var oath := Campaign.oath(index)
	var next_run: bool = run == null or index != run.state.difficulty
	var prefix := "Next run" if next_run else "Run oath"
	var can_unlock_next: bool = index == ledger.highest_oath and index + 1 < Campaign.OATHS.size()
	oath_note.text = "%s %d · %s" % [prefix, index, oath.name]
	if can_unlock_next:
		oath_note.text += " · Win to unlock %s" % Campaign.oath(index + 1).name
	oath_note.text += " · %s" % str(oath.text).trim_suffix(".")
	oath_note.tooltip_text = Campaign.oath_description(index)
	if can_unlock_next:
		oath_note.tooltip_text += "\nWin on this oath to unlock %s." % Campaign.oath(index + 1).name

func _record_finished_run() -> bool:
	if ledger_path.is_empty() or run.state.result == null:
		return true
	var updated := Ledger.record(ledger, attempt_id, run.state, Time.get_date_string_from_system())
	if updated == ledger:
		return true
	var receipt := Save.write(updated, ledger_path, ledger_recovered)
	if not receipt.ok:
		room_message.text = "Run history could not be saved. " + str(receipt.reason)
		return false
	ledger_recovered = false
	var new_oath: bool = updated.highest_oath > ledger.highest_oath
	var earned: Array = Achievements.list().filter(func(entry):
		return updated.achievements.has(entry.id) and not ledger.get("achievements", {}).has(entry.id))
	ledger = updated
	_refresh_oaths()
	if new_oath:
		room_message.text = "Unlocked %s." % Campaign.oath(ledger.highest_oath).name
	if not earned.is_empty():
		room_message.text = (room_message.text + "\nAchievement: " + ", ".join(earned.map(func(entry): return entry.name)) + ".").strip_edges()
	return true

func _show_history() -> void:
	history_list.text = records_text(ledger)
	history_dialog.popup_centered()

static func _count_text(count: int, one: String, many := "") -> String:
	return "%d %s" % [count, one if count == 1 else (many if not many.is_empty() else one + "s")]

static func records_text(record: Dictionary) -> String:
	var lines: Array[String] = ["[b]Statistics[/b]", "%s  ·  %s" % [_count_text(record.attempts, "completed run"), _count_text(record.victories, "victory", "victories")]]
	var stats: Dictionary = record.get("stats", Achievements.fresh_stats())
	for id in Characters.IDS:
		var line: Dictionary = stats[id]
		var text := "%s: %s, %d won" % [Characters.profile(id).label, _count_text(line.runs, "run"), line.victories]
		if line.runs > 0:
			text += " (%d%%), reached %s" % [roundi(100.0 * line.victories / line.runs), Campaign.act(line.furthest_act).name]
		if line.best_oath >= 0:
			text += ", hardest win under %s, fastest win in %d rooms" % [Campaign.oath(line.best_oath).name, line.fewest_rooms]
		if line.trials > 0:
			text += ", Underworks won %d" % line.trials
		lines.append(text)
	var earned: Dictionary = record.get("achievements", {})
	lines.append("")
	lines.append("[b]Achievements[/b]  %d of %d" % [earned.size(), Achievements.list().size()])
	for entry in Achievements.list():
		if earned.has(entry.id):
			lines.append("✓ %s · %s  (%s)" % [entry.name, entry.text, earned[entry.id]])
		else:
			lines.append("[color=#8f8a80]○ %s · %s[/color]" % [entry.name, entry.text])
	lines.append("")
	lines.append("[b]Recent runs[/b]")
	for entry in record.history:
		var profile := Characters.profile(entry.get("character", Characters.BELLKEEPER))
		var summary := "%s  %s  ·  %s  ·  %s\n%s  ·  Seed %d  ·  %d rooms  ·  %d HP" % [
			entry.date, entry.result.capitalize(), profile.label, Campaign.act(entry.act).name,
			Campaign.oath(entry.difficulty).name, entry.seed, entry.rooms, entry.hp]
		if entry.has("trial"):
			summary += "\nThe Underworks · " + ("Engine stopped" if entry.trial == "victory" else "Engine held")
		lines.append(summary + "\n")
	if record.history.is_empty():
		lines.append("Finish a campaign to record your first result.")
	return "\n".join(lines)

func _card_name(entry: Variant) -> String:
	var id: String = entry if entry is String else entry.card
	var upgraded: bool = entry is Dictionary and entry.get("upgraded", false)
	var definition: Dictionary = cards[id]
	return definition.name + ("+" if upgraded else "")

func _describe_card(id: String, upgraded := false) -> String:
	return CardText.describe(cards, id, upgraded)

func _name_list(names: Array) -> String:
	if names.size() < 3:
		return " and ".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]

func _event_note_text(note: Dictionary) -> String:
	if note.kind == "transform":
		return "%s became %s" % note.names
	return "Upgraded " + _name_list(note.names)

func _note_text(note: Dictionary) -> String:
	match note.kind:
		"gold": return "+%d gold" % note.amount
		"none": return "no effect"
		"lost_max_hp": return "-%d maximum HP" % note.amount
		"lost_gold": return "-%d gold" % note.amount
		"max_hp": return "+%d maximum HP" % note.amount
		"potion_slot": return "+%d potion slot" % note.amount
		"upgrade": return "upgraded " + _name_list(note.names)
		"potion": return "found " + _name_list(note.names)
		"remove_basic": return "removed " + _name_list(note.names)
		"duplicate": return "copied " + _name_list(note.names)
	return "+%d HP" % note.amount

func _render_room() -> void:
	_clear(room_actions)
	var state: Dictionary = run.state
	var offers: Dictionary = state.offers
	var region := Campaign.act(state.act)
	match state.phase:
		"route":
			phase_heading.text = "Choose your route"
			var boss: String = run.boss_name()
			room_description.text = "Start at the bottom. Follow the lit passages to reach %s." % boss \
				if state.visited.is_empty() else "Choose a highlighted passage toward %s." % boss
			var boss_hint: String = run.boss_hint()
			if not boss_hint.is_empty():
				room_description.text += "\n\n" + boss_hint
			if state.act == 0 and state.visited.is_empty():
				room_description.text += "\n\n" + Characters.profile(run.character_id()).description
		"reward":
			phase_heading.text = "Combat rewards"
			room_description.text = "You found %d gold." % offers.gold_gained
			if offers.relic_gained != null:
				room_description.text += "\nYou found %s." % relics[offers.relic_gained].name
			if not offers.cards.is_empty():
				room_description.text += " You may add one card."
			for id in offers.cards:
				_action("%s · %s\n%s" % [cards[id].name, cards[id].get("rarity", "common").capitalize(), _describe_card(id)],
					func(): _choose(run.choose_reward.bind(id)), "", true)
				room_actions.get_child(-1).custom_minimum_size.y = 100
			var potion_id: Variant = offers.get("potion")
			if potion_id != null:
				var potion: Dictionary = potions[potion_id]
				var has_space: bool = null in state.potions
				_action("Take %s\n%s" % [potion.name, potion.description],
					func(): _choose(run.claim_reward_potion), "", has_space)
				room_actions.get_child(-1).custom_minimum_size.y = 64
				if not has_space:
					_action("Free a potion slot", _show_potions)
			var continue_label := "Return to route" if state.version >= ActRun.ECONOMY_VERSION else "Skip card"
			_action(continue_label, func(): _choose(run.choose_reward.bind("skip")))
		"rest":
			phase_heading.text = region.rest
			room_description.text = "Rest or upgrade one card."
			var upgrade_cost: int = offers.get("upgrade_cost", 0)
			if upgrade_cost > 0:
				room_description.text = "Rest or spend %d HP to upgrade one card." % upgrade_cost
				if state.hp <= upgrade_cost:
					room_description.text = "Upgrading requires more than %d HP." % upgrade_cost
			for id in state.relics:
				if relics[id].trigger == "rest_upgrade" and not offers.upgradable.is_empty():
					room_description.text += "\n%s: upgrading heals up to %d HP." % [relics[id].name, relics[id].effects[0].amount]
				if relics[id].get("cost", {}).has("rest_heal"):
					room_description.text += "\n%s: resting heals %d less." % [relics[id].name, relics[id].cost.rest_heal]
			_action("Rest · Recover %d HP" % offers.heal,
				func(): _choose(run.choose_rest.bind("heal")), "", offers.heal > 0)
			if offers.heal <= 0 and offers.upgradable.is_empty():
				room_description.text = "You are at full health and every card is upgraded."
				_action("Move on", func(): _choose(run.choose_rest.bind("leave")))
			for index in offers.upgradable:
				var entry: Variant = state.deck[index]
				var id: String = entry if entry is String else entry.card
				_action("Upgrade %s" % _card_name(entry),
					func(): _choose(run.choose_rest.bind("upgrade", index)), _describe_card(id, true))
		"event":
			if offers.has("choices"):
				phase_heading.text = str(offers.title)
				room_description.text = str(offers.description)
				var offered_belt_access := false
				for choice in offers.choices:
					var available: bool = choice.available
					var detail: String = str(choice.detail)
					var reason: String = str(choice.get("reason", ""))
					var button_text := str(choice.label)
					if not detail.is_empty():
						button_text += "\n" + detail
					if not available and not reason.is_empty():
						button_text += "\nUnavailable: " + reason
					var tooltip := detail + ("\n" + reason if not available and not reason.is_empty() else "")
					var reward: Dictionary = choice.get("reward", {})
					if reward.get("relic") != null:
						tooltip += "\n" + str(relics[reward.relic].description)
					if reward.get("potion") != null:
						tooltip += "\n" + str(potions[reward.potion].description)
					if reward.get("card") != null:
						tooltip += "\n" + _describe_card(str(reward.card), reward.get("upgraded", false))
					var selection: String = str(choice.get("selection", ""))
					if not selection.is_empty():
						_action(button_text, _show_event_picker.bind(choice), tooltip, available)
					else:
						_action(button_text, _choose_event.bind(str(choice.id)), tooltip, available)
					room_actions.get_child(-1).custom_minimum_size.y = 76
					if not available and choice.get("can_free_belt", false) and not offered_belt_access:
						_action("Free a potion slot", _show_potions,
							"Discard a held potion, then return here to take the offered bottle.")
						offered_belt_access = true
			else:
				phase_heading.text = region.event
				room_description.text = [
					"A ferryman offers a purse for your help hauling a line. His brazier is warm, if you can pay.",
					"A worker offers gold to clear the vents. A quiet corner near the kiln is available for a fee.",
					"The rope has snarled through the rafters. The keeper pays for help and sells a place by the fire."
				][state.act]
				_action("Haul the line · Lose %d HP, gain %d gold" % [offers.gold.hp_cost, offers.gold.gold_gain],
					func(): _choose(run.choose_event.bind("gold")), "", offers.gold.available)
				_action("Warm up · Pay %d gold, recover %d HP" % [offers.heal.gold_cost, offers.heal.hp_gain],
					func(): _choose(run.choose_event.bind("heal")), "", offers.heal.available)
				_action("Leave", func(): _choose(run.choose_event.bind("leave")))
		"shop":
			phase_heading.text = region.merchant
			room_description.text = "Buy supplies or remove a card from your deck."
			var can_trade: bool = offers.get("transactions_left", 1) > 0
			if offers.has("transactions_left"):
				room_description.text = "Choose one purchase or card removal." if can_trade \
					else "You made your bargain at this merchant."
			for index in range(offers.cards.size()):
				var offer: Variant = offers.cards[index]
				if offer != null:
					var card: Dictionary = cards[offer.id]
					var origin := " · Neutral" if card.get("character") == Characters.NEUTRAL else ""
					_action("%s%s · %d gold" % [card.name, origin, offer.price],
						func(): _choose(run.shop_action.bind("buy_card", index)),
						_describe_card(offer.id), can_trade and state.gold >= offer.price)
			for index in range(offers.potions.size()):
				var offer: Variant = offers.potions[index]
				if offer != null:
					_action("Potion · %s · %d gold" % [potions[offer.id].name, offer.price],
						func(): _choose(run.shop_action.bind("buy_potion", index)),
						potions[offer.id].description, can_trade and state.gold >= offer.price and null in state.potions)
			var relic_offer: Variant = offers.get("relic")
			if relic_offer != null:
				var relic: Dictionary = relics[relic_offer.id]
				_action("Relic · %s · %d gold" % [relic.name, relic_offer.price],
					func(): _choose(run.shop_action.bind("buy_relic")), relic.description, can_trade and state.gold >= relic_offer.price)
			if not offers.removable_indices.is_empty():
				_action("Remove a card · %d gold" % offers.remove_cost, _show_removal,
					"", can_trade and state.gold >= offers.remove_cost)
			_action("Leave merchant", func(): _choose(run.shop_action.bind("leave")))
		"treasure":
			phase_heading.text = "A sealed strongbox"
			if offers.relic != null:
				var relic: Dictionary = relics[offers.relic]
				room_description.text = "%s\n%s" % [relic.name, relic.description]
			else:
				room_description.text = "%d gold" % offers.gold_if_no_relic
			_action("Take treasure", func(): _choose(run.claim_treasure))
		"room_done":
			phase_heading.text = "Room cleared"
			room_description.text = "Choose your next passage."
			_action("Return to route", func(): _choose(run.continue_route))
		"boss_reward":
			phase_heading.text = "The passage opens"
			room_description.text = "%s falls. You found 35 gold. Choose one reward before crossing." % run.boss_name()
			_action("Recover %d HP" % offers.heal, func(): _choose(run.choose_boss_reward.bind("heal")),
				"", offers.heal > 0)
			if offers.relic == null:
				_action("Take 35 gold", func(): _choose(run.choose_boss_reward.bind("cache")))
			else:
				_relic_action("Take", offers.relic, "cache")
			if offers.has("bargain"):
				_relic_action("Bargain ·", offers.bargain, "bargain")
		"act_break":
			var next_name := str(Campaign.act(state.act + 1).name)
			phase_heading.text = next_name
			room_description.text = "Your HP, deck, gold, relics and potions carry forward."
			_action("Enter " + next_name, func(): _choose(run.advance_act))
		"trial_gate":
			phase_heading.text = Campaign.TRIAL_REGION
			room_description.text = "All three acts are clear. Descend to face %s in an optional final fight, or end your run here." % Campaign.TRIAL_BOSS
			var entry := "Descend · Recover %d HP" % offers.heal if offers.heal > 0 else "Descend"
			_action(entry, func(): _choose(run.choose_trial.bind(true)),
				"Your deck, relics and remaining potions carry into the encounter.")
			_action("Finish campaign", func(): _choose(run.choose_trial.bind(false)))
		"victory":
			phase_heading.text = "The tower falls silent"
			room_description.text = "You cleared %d acts and %d rooms with %d HP and %d gold." % [
				state.actCount, state.roomsCleared, state.hp, state.gold]
			match state.get("trial_result"):
				"victory":
					phase_heading.text = "The Engine is still"
					room_description.text += "\nYou also cleared the Underworks trial."
				"defeat":
					phase_heading.text = "Campaign victory"
					room_description.text += "\nThe Still Engine held the Underworks."
		"dead":
			phase_heading.text = "The bell falls silent"
			room_description.text = "Your run ended in %s after %d cleared rooms." % [region.name, state.roomsCleared]
	# A gain belongs to the room that paid it, so it is gone once the route shows.
	if state.result == null and state.phase != "route":
		for note in state.get("relicNotes", []):
			room_description.text += "\n%s." % _event_note_text(note) if note.has("event") \
				else "\n%s: %s." % [relics[note.id].name, _note_text(note)]

func _unhandled_key_input(event: InputEvent) -> void:
	_handle_action(event)

# Controller buttons do the same as their keys. Keys already went through
# _unhandled_key_input, so only other events are handled here.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		_handle_action(event)

func _handle_action(event: InputEvent) -> void:
	if Controls.capturing or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("pause"):
		pause_menu.toggle()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("fullscreen"):
		Settings.set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN, get_window(), settings_path)
		get_viewport().set_input_as_handled()
		return
	_steer_route(event)

# The route keys move between open rooms, and the pick keys choose the room with that badge.
func _steer_route(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or run == null or run.state.phase != "route" or is_instance_valid(battle) \
			or not map_layout.visible:
		return
	var owner := get_viewport().gui_get_focus_owner()
	if owner is LineEdit:
		return
	var step := 0
	if event.is_action_pressed("map_left"):
		step = -1
	elif event.is_action_pressed("map_right"):
		step = 1
	if step != 0 and (owner == null or owner in route_tiles.values()):
		if route_board.focus_route(step):
			get_viewport().set_input_as_handled()
		return
	var choice := -1
	for index in range(9):
		if event.is_action_pressed("pick_%d" % (index + 1)):
			choice = index
			break
	if choice >= 0 and choice < route_board.legal.size() and route_board.legal.size() > 1:
		get_viewport().set_input_as_handled()
		_enter_room(route_board.legal[choice])
	elif owner == null and event is InputEventJoypadButton and event.is_action_pressed("confirm"):
		# A controller has no pointer, so its first press wakes focus on the route.
		if route_board.focus_route(0):
			get_viewport().set_input_as_handled()
