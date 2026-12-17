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
const Style = preload("res://scripts/slice/slice_style.gd")
const Icons = preload("res://scripts/slice/slice_icons.gd")
const CombatCard = preload("res://scripts/combat_card.gd")
const CardBrowser = preload("res://scripts/ui/card_browser.gd")
const IconButton = preload("res://scripts/ui/icon_button.gd")
const RelicIcon = preload("res://scripts/ui/relic_icon.gd")
const PotionArt = preload("res://scripts/ui/potion_art.gd")
const OfferCard = preload("res://scripts/ui/offer_card.gd")
const Backdrop = preload("res://scripts/ui/backdrop.gd")
const BAR_HEIGHT := 52.0
const DETAIL_WIDTH := 392.0
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const ROOM_LABELS := {
	"fight": "Fight", "elite": "Elite", "rest": "Rest", "shop": "Merchant",
	"event": "Event", "treasure": "Treasure", "boss": "Boss"
}
const GOLD := Color("#edcf9b")
## The frame of a relic, potion or service for sale, above its price.
const WARE := Vector2(184, 138)
## A rule across the offers is this much narrower than the list it divides.
const RULE_SLACK := 40.0
## How long the screen takes to come back out of the dark between rooms.
const PHASE_FADE := 0.26

var run
var map_layout: Control
var veil: ColorRect
var detail: PanelContainer
var picture: TextureRect
var setup: VBoxContainer
var face_buttons: Array = []
var belt: HBoxContainer
var relic_row: HFlowContainer
var health_label: Label
var gold_label: Label
var deck_button: Button
var browser
var removal_cards: HBoxContainer
var route_board: RouteMap
var route_guide: RouteGuide
var room_actions: HFlowContainer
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
# Set by tests that need the same run every time.
static var fixed_seed := ""
# The campaign version new runs use. Tests of older acts set an earlier one.
var run_version: int = ActRun.VERSION
var new_run_button: Button
var lab_button: Button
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
# The room the pointer or the keys last rested on, so a hover sounds once.
var hover_heard := ""
# The room chosen while the run's opening gift is still open. The gift comes first, then the room.
var gift_room := ""
var gift_taken := false
# Dims the room behind an open dialog.
var dialog_shade: ColorRect
# The dark that a change of room fades out of, above the fight as well.
var curtain_layer: CanvasLayer
var curtain: ColorRect
var curtain_fade: Tween
# The part of the run the screen last showed, so only a change fades.
var shown_phase := ""
# Reward and shop offers are laid out in rows when these are set.
var reward_strip: HBoxContainer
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

func _build_screen() -> void:
	map_layout = Control.new()
	map_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(map_layout)
	route_board = RouteMap.new()
	route_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	route_board.offset_top = BAR_HEIGHT
	route_board.side_room = DETAIL_WIDTH + 30.0
	route_board.still = Settings.load_from(settings_path).reduced_motion
	route_board.room_hovered.connect(_preview_room)
	route_board.room_hovered.connect(_hover_sound)
	map_layout.add_child(route_board)
	veil = ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.05, 0.74)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.offset_top = BAR_HEIGHT
	veil.z_index = 2
	veil.hide()
	map_layout.add_child(veil)
	_build_bar()
	relic_row = HFlowContainer.new()
	relic_row.position = Vector2(14, BAR_HEIGHT + 8)
	relic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	relic_row.add_theme_constant_override("h_separation", 3)
	relic_row.add_theme_constant_override("v_separation", 3)
	relic_row.z_index = 4
	map_layout.add_child(relic_row)
	_build_detail()

	browser = CardBrowser.new()
	add_child(browser)
	settings_dialog = SettingsDialog.new(settings_path)
	add_child(settings_dialog)
	settings_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_dialog.settings_changed.connect(func(changed: Dictionary):
		if route_board.still != changed.reduced_motion:
			route_board.still = changed.reduced_motion
			if run != null:
				_render_route())
	pause_menu = PauseMenu.new()
	pause_menu.settings_path = settings_path
	add_child(pause_menu)
	pause_menu.settings_requested.connect(settings_dialog.open)
	pause_menu.restart_requested.connect(restart_run)
	pause_menu.title_requested.connect(quit_to_title)
	pause_menu.quit_requested.connect(func(): get_tree().quit())
	_build_dialogs()
	_build_curtain()
	resized.connect(_place_detail)

# Open dialogs dim the screen behind them, and a change of room fades through
# a short dark instead of cutting.
func _build_curtain() -> void:
	dialog_shade = Backdrop.new()
	dialog_shade.z_index = 70
	dialog_shade.hide()
	add_child(dialog_shade)
	for dialog in [history_dialog, potion_dialog, removal_dialog]:
		dialog.visibility_changed.connect(_sync_dialog_shade)
	curtain_layer = CanvasLayer.new()
	curtain_layer.layer = 30
	add_child(curtain_layer)
	curtain = ColorRect.new()
	curtain.color = Color(0.01, 0.01, 0.02)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.hide()
	curtain_layer.add_child(curtain)

func _sync_dialog_shade() -> void:
	var open := [history_dialog, potion_dialog, removal_dialog].any(func(dialog): return dialog.visible)
	if open and not dialog_shade.visible:
		dialog_shade.fade_in(route_board.still)
	elif not open:
		dialog_shade.hide()

# Called whenever the screen shows the run. Entering a room, a fight, the
# rewards or the route again comes up out of a brief dark. Reduced motion cuts.
func _phase_shift() -> void:
	if run == null or curtain == null:
		return
	var phase := "combat" if is_instance_valid(battle) else str(run.state.phase)
	if phase == shown_phase:
		return
	var opening := shown_phase.is_empty()
	shown_phase = phase
	if curtain_fade != null and curtain_fade.is_valid():
		curtain_fade.kill()
	if opening or route_board.still or not is_inside_tree():
		curtain.hide()
		return
	curtain.show()
	curtain.modulate.a = 1.0
	curtain_fade = create_tween()
	curtain_fade.tween_interval(0.05)
	curtain_fade.tween_property(curtain, "modulate:a", 0.0, PHASE_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	curtain_fade.tween_callback(curtain.hide)

# Health, gold, potions and the deck stay in one strip along the top.
func _build_bar() -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "BarPanel"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = BAR_HEIGHT
	map_layout.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	resources = Style.label("", "title", 20, Style.GOLD, 6)
	row.add_child(resources)
	row.add_child(_mark(func(canvas, center): Icons.heart(canvas, center, 27), "Your health"))
	health_label = Style.label("", "number", 21, Color("#ff9d90"), 6)
	row.add_child(health_label)
	row.add_child(_mark(func(canvas, center): Icons.coin(canvas, center, 27), "Your gold"))
	gold_label = Style.label("", "number", 21, Color("#ffd98a"), 6)
	row.add_child(gold_label)
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	row.add_child(gap)
	belt = HBoxContainer.new()
	belt.add_theme_constant_override("separation", 2)
	row.add_child(belt)
	potion_button = _button(tr("ACT_POTIONS"))
	potion_button.pressed.connect(_show_potions)
	potion_button.hide()
	row.add_child(potion_button)
	title = Style.label("The Tideworks", "title", 20, Style.INK, 6)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title)
	deck_button = IconButton.make(_draw_deck, Vector2(58, 44), tr("ACT_VIEW_DECK"))
	deck_button.pressed.connect(_show_deck)
	row.add_child(deck_button)
	var history_button := _button(tr("ACT_RECORDS"))
	history_button.pressed.connect(_show_history)
	row.add_child(history_button)
	var settings_button := _button(tr("ACT_SETTINGS"))
	settings_button.tooltip_text = tr("ACT_SETTINGS_TIP")
	settings_button.pressed.connect(func(): settings_dialog.open())
	row.add_child(settings_button)
	var menu_button := _button(tr("ACT_MENU"))
	menu_button.tooltip_text = tr("ACT_MENU_TIP")
	menu_button.pressed.connect(func(): pause_menu.open())
	row.add_child(menu_button)

func _mark(paint: Callable, hint: String) -> Control:
	var mark := IconButton.make(paint, Vector2(30, 40), hint)
	mark.focus_mode = Control.FOCUS_NONE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark

func _draw_deck(canvas: Control, center: Vector2) -> void:
	Icons.deck(canvas, center + Vector2(-8, 0), 44, Color("#2d4a55"))
	if run == null:
		return
	var count := str(run.state.deck.size())
	var at := center + Vector2(8, 18)
	canvas.draw_string_outline(Style.font("number"), at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 7, Style.OUTLINE)
	canvas.draw_string(Style.font("number"), at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Style.INK)

# One panel explains the route at the side of the map, and opens into the
# middle of the screen when a room is entered.
func _build_detail() -> void:
	detail = PanelContainer.new()
	# Above the lit rooms of the map, which rise over their neighbors.
	detail.z_index = 3
	map_layout.add_child(detail)
	var room_panel := VBoxContainer.new()
	room_panel.add_theme_constant_override("separation", 10)
	detail.add_child(room_panel)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room_panel.add_child(picture)
	phase_heading = Style.label("", "title", 28, Style.GOLD, 7)
	phase_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_panel.add_child(phase_heading)
	room_description = _label("", 17)
	room_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_panel.add_child(room_description)
	_build_run_setup(room_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The bar keeps its space. A bar that comes and goes changes how the offers
	# wrap, and at some window heights that never settled.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	# Room above and below the offers, so a card that rises under the pointer
	# is not cut off at the top of the list.
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	reward_strip = HBoxContainer.new()
	reward_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_strip.add_theme_constant_override("separation", 14)
	reward_strip.hide()
	room_panel.add_child(reward_strip)
	room_panel.add_child(scroll)
	room_actions = HFlowContainer.new()
	room_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room_actions.alignment = FlowContainer.ALIGNMENT_CENTER
	room_actions.last_wrap_alignment = FlowContainer.LAST_WRAP_ALIGNMENT_CENTER
	room_actions.add_theme_constant_override("h_separation", 20)
	room_actions.add_theme_constant_override("v_separation", 12)
	scroll.add_child(room_actions)
	route_guide = RouteGuide.new()
	route_guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room_panel.add_child(route_guide)
	room_message = _label("", 16, GOLD)
	room_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_panel.add_child(room_message)
	oath_note = _label("", 14, Color("#d6c5a5"))
	oath_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oath_note.mouse_filter = Control.MOUSE_FILTER_PASS
	room_panel.add_child(oath_note)

# Choices that only matter before the first room: who, which oath, which seed.
func _build_run_setup(room_panel: VBoxContainer) -> void:
	setup = VBoxContainer.new()
	setup.add_theme_constant_override("separation", 6)
	room_panel.add_child(setup)
	var faces := HBoxContainer.new()
	faces.add_theme_constant_override("separation", 6)
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	setup.add_child(faces)
	character_picker = OptionButton.new()
	character_picker.accessibility_name = tr("ACT_CHARACTER_NAME")
	for index in range(Characters.IDS.size()):
		var id: String = Characters.IDS[index]
		var profile := Characters.profile(id)
		character_picker.add_item(profile.label)
		var face := IconButton.make(_draw_face.bind(index), Vector2(79, 104), "%s\n%s" % [profile.label, profile.description])
		face.pressed.connect(func():
			character_picker.select(index)
			character_picker.item_selected.emit(index))
		faces.add_child(face)
		face_buttons.append(face)
	character_picker.item_selected.connect(_character_selected)
	character_picker.hide()
	setup.add_child(character_picker)
	oath_picker = OptionButton.new()
	oath_picker.custom_minimum_size = Vector2(0, 42)
	oath_picker.fit_to_longest_item = false
	oath_picker.clip_text = true
	oath_picker.accessibility_name = tr("ACT_OATH_NAME")
	for oath in Campaign.OATHS:
		oath_picker.add_item(oath.name)
	_refresh_oaths()
	oath_picker.item_selected.connect(_oath_selected)
	oath_picker.tooltip_text = Campaign.oath_description(0)
	setup.add_child(oath_picker)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 9)
	setup.add_child(seed_row)
	seed_row.add_child(_label(tr("ACT_SEED"), 16))
	seed_input = LineEdit.new()
	seed_input.text = random_seed()
	seed_input.placeholder_text = tr("ACT_SEED_RANDOM")
	seed_input.tooltip_text = tr("ACT_SEED_TIP")
	seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(seed_input)
	new_run_button = _button(tr("ACT_NEW_RUN"))
	new_run_button.custom_minimum_size.x = 110
	new_run_button.pressed.connect(_new_run)
	seed_row.add_child(new_run_button)
	var extras := HBoxContainer.new()
	setup.add_child(extras)
	var slice_button := _button(tr("ACT_SLICE"))
	slice_button.tooltip_text = tr("ACT_SLICE_TIP")
	slice_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/vertical_slice.tscn"))
	lab_button = _button(tr("ACT_LAB"))
	lab_button.pressed.connect(func(): get_tree().change_scene_to_packed(BattleScene))
	for extra in [slice_button, lab_button]:
		extra.theme_type_variation = "QuietButton"
		extra.add_theme_font_size_override("font_size", 14)
		extra.custom_minimum_size.y = 28
		extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		extras.add_child(extra)

func _draw_face(canvas: Control, center: Vector2, index: int) -> void:
	var area := Rect2(center - Vector2(36, 48), Vector2(72, 96))
	var chosen := character_picker.selected == index
	canvas.draw_rect(area.grow(4), Style.OUTLINE)
	canvas.draw_rect(area.grow(3), Style.GOLD if chosen else Color("#6d5433"))
	var art := _room_art("portrait_" + Characters.IDS[index])
	if art != null:
		# The picture is cropped evenly at the sides to keep its shape.
		var tall := float(art.get_height())
		var wide := tall * area.size.x / area.size.y
		canvas.draw_texture_rect_region(art, area, Rect2((art.get_width() - wide) * 0.5, 0, wide, tall), Color.WHITE if chosen else Color(0.62, 0.62, 0.68))
	var name: String = Characters.profile(Characters.IDS[index]).label
	var wide := Style.font("title").get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var at := Vector2(center.x - wide * 0.5, area.end.y - 5)
	canvas.draw_string_outline(Style.font("title"), at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 6, Style.OUTLINE)
	canvas.draw_string(Style.font("title"), at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Style.INK)

static var _pictures := {}

# Kept once loaded, because a picture dropped after drawing shows white.
static func _room_art(name: String) -> Texture2D:
	if not _pictures.has(name):
		var path := "res://assets/ui/rooms/%s.jpg" % name
		_pictures[name] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[name]

func _build_dialogs() -> void:
	history_dialog = AcceptDialog.new()
	history_dialog.title = tr("ACT_RECORDS_TITLE")
	history_list = RichTextLabel.new()
	history_list.custom_minimum_size = Vector2(640, 520)
	history_list.bbcode_enabled = true
	history_dialog.add_child(history_list)
	add_child(history_dialog)
	potion_dialog = AcceptDialog.new()
	potion_dialog.title = tr("ACT_POTIONS_TITLE")
	potion_dialog.ok_button_text = tr("ACT_DONE")
	potion_slots = VBoxContainer.new()
	potion_slots.custom_minimum_size.x = 460
	potion_slots.add_theme_constant_override("separation", 10)
	potion_dialog.add_child(potion_slots)
	add_child(potion_dialog)
	removal_dialog = AcceptDialog.new()
	removal_dialog.ok_button_text = tr("ACT_REMOVE_SELECTED")
	removal_dialog.add_cancel_button(tr("ACT_CANCEL"))
	removal_dialog.confirmed.connect(_confirm_removal)
	removal_dialog.canceled.connect(_cancel_selection)
	var picker_body := HBoxContainer.new()
	picker_body.add_theme_constant_override("separation", 18)
	removal_list = ItemList.new()
	removal_list.custom_minimum_size = Vector2(310, 470)
	removal_list.add_theme_font_size_override("font_size", 18)
	removal_list.item_selected.connect(_preview_selection)
	# Pointing at a name shows its card, or its card before and after an upgrade.
	removal_list.gui_input.connect(_hover_selection)
	removal_list.mouse_exited.connect(_show_selection_cards.bind(-1))
	picker_body.add_child(removal_list)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	picker_body.add_child(side)
	removal_cards = HBoxContainer.new()
	removal_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	removal_cards.custom_minimum_size = Vector2(470, 290)
	removal_cards.add_theme_constant_override("separation", 12)
	side.add_child(removal_cards)
	removal_preview = RichTextLabel.new()
	removal_preview.custom_minimum_size = Vector2(450, 168)
	removal_preview.scroll_active = true
	side.add_child(removal_preview)
	removal_dialog.add_child(picker_body)
	add_child(removal_dialog)

func _place_detail() -> void:
	if run == null or detail == null:
		return
	var on_route := _on_route()
	var low := size.y - BAR_HEIGHT
	relic_row.size = Vector2(size.x - DETAIL_WIDTH - 50.0, 0)
	if on_route:
		detail.position = Vector2(size.x - DETAIL_WIDTH - 14.0, BAR_HEIGHT + 12.0)
		# Before the first room the panel also holds the run's choices. In a
		# short window the smaller notes make way for them.
		var roomy := low >= 800.0 or not setup.visible
		oath_note.visible = roomy and setup.visible
		route_guide.brief = not roomy
		route_guide.keys.visible = roomy and route_guide.legend.visible
		route_guide.custom_minimum_size.y = 178 if roomy else 140
		detail.size = Vector2(DETAIL_WIDTH, low - 24.0)
		return
	var wide := minf(1120.0, size.x - 48.0)
	# Rules across the offers follow the panel's width before it is measured.
	for rule in room_actions.get_children():
		if rule.has_meta("rule"):
			rule.custom_minimum_size.x = maxf(160.0, wide - 60.0 - RULE_SLACK)
	var tall := low - 34.0
	var top := BAR_HEIGHT + 17.0
	# Relics stand in the space beside the panel, or in a row above it.
	var beside := (size.x - wide) * 0.5 - 20.0
	relic_row.size.x = beside if beside >= 94.0 else size.x - 28.0
	if beside < 94.0 and relic_row.get_child_count() > 0:
		var line := relic_row.get_combined_minimum_size().y
		tall -= line
		top += line
	# The picture shrinks first when the window is short.
	picture.custom_minimum_size = Vector2(0, clampf(low * 0.27, 90.0, 250.0))
	detail.size = Vector2(wide, tall)
	# A room with little to say gets a smaller panel instead of an empty one.
	room_actions.size.x = wide - 60.0
	room_actions.get_parent().custom_minimum_size.y = 0
	var wanted := room_actions.get_combined_minimum_size().y + 6.0
	var fixed := detail.get_combined_minimum_size().y
	# When the choices need the space, the picture gives some of its height.
	var spare := picture.custom_minimum_size.y - 48.0
	if fixed + wanted > tall and spare > 0.0:
		var taken := minf(spare, fixed + wanted - tall)
		picture.custom_minimum_size.y -= taken
		fixed -= taken
	tall = clampf(fixed + wanted, minf(360.0, tall), tall)
	detail.size = Vector2(wide, tall)
	detail.position = Vector2((size.x - wide) * 0.5, top + (size.y - 17.0 - top - tall) * 0.4)

# The route shows unless a room, or the gift before the first room, is open.
func _on_route() -> bool:
	return run.state.phase == "route" and gift_room.is_empty()

func _room_picture() -> Texture2D:
	var act: int = clampi(run.state.act, 0, 2)
	match run.state.phase:
		"rest", "shop":
			return _room_art("%s%d" % [run.state.phase, act])
		"event":
			return _room_art("event%d" % (hash(str(run.state.offers.get("title", act))) % 10))
		"trial_gate":
			return _room_art("trial")
		"room_done", "route":
			return _room_art("act_break")
	return _room_art(run.state.phase)

# Every run gets its own seed unless the player types one, so no two climbs are alike.
static func random_seed() -> String:
	if not fixed_seed.is_empty():
		return fixed_seed
	return str(randi_range(1, 999999999))

func _new_run() -> void:
	if run != null and not _record_finished_run():
		return
	if seed_input.text.strip_edges().is_empty():
		seed_input.text = random_seed()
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
	run = ActRun.new(int(seed_text), [], Campaign.ACTS.size(), difficulty, run_version, character)
	cards = GameContent.cards(run.state.version)
	GameContent.note_kept_cards(relics, run.long_climb())
	attempt_id = Crypto.new().generate_random_bytes(16).hex_encode()
	gift_room = ""
	gift_taken = false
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
	GameContent.note_kept_cards(relics, run.long_climb())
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
	return Style.label(value, "body", font_size, color, 4)

func _button(value: String, look := "") -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 40
	if not look.is_empty():
		button.theme_type_variation = look
	button.pressed.connect(_click)
	return button

func _click() -> void:
	if audio != null:
		audio.play("button")

func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _render() -> void:
	var state: Dictionary = run.state
	var profile := Characters.profile(run.character_id())
	title.text = "%s  ·  Act %d of %d" % [Campaign.act(state.act).name, state.act + 1, state.actCount]
	var held: int = state.potions.filter(func(slot): return slot != null).size()
	resources.text = profile.label
	health_label.text = "%d/%d" % [state.hp, state.maxHp]
	gold_label.text = str(state.gold)
	deck_button.queue_redraw()
	deck_button.accessibility_name = "%s, %d cards" % [tr("ACT_VIEW_DECK"), state.deck.size()]
	potion_button.text = "Potions %d/%d" % [held, state.potions.size()]
	_clear(belt)
	for id in state.potions:
		var slot := IconButton.make(
			(func(canvas, center): Icons.empty_slot(canvas, center, 42)) if id == null else PotionArt.paint.bind(id),
			Vector2(38, 42), "Empty potion slot" if id == null else "%s\n%s" % [potions[id].name, potions[id].description])
		slot.pressed.connect(_show_potions)
		belt.add_child(slot)
	_clear(relic_row)
	for id in state.relics:
		var relic_mark := RelicIcon.new()
		var shown := {"id": id}
		var hint := "%s\n%s" % [relics[id].name, relics[id].description]
		if relics[id].get("boss", false):
			# A boss relic shows its run-long growth on its icon and in its tooltip.
			var grown := int(state.get("bossGrowth", {}).get(id, 0))
			shown["progress"] = str(grown)
			hint += "\nGrown %d this run." % grown
		relic_mark.setup(shown, hint)
		relic_row.add_child(relic_mark)
	var can_reset: bool = (state.act == 0 and state.visited.is_empty()) or state.result != null
	character_picker.tooltip_text = Characters.profile(Characters.IDS[character_picker.selected]).description
	# The run's choices show only while a run is being set up: on the route
	# before the first room, and once a run has ended. Inside a run, in a room
	# or on its route, the panel keeps to the act, a hint and the legend.
	setup.visible = setup_shown()
	for face in face_buttons:
		face.queue_redraw()
	seed_input.editable = can_reset
	if state.result != null and seed_input.text == str(state.seed):
		# The next climb after a finished one is a new one. The old seed can still be typed in.
		seed_input.text = random_seed()
	oath_picker.disabled = not can_reset
	_update_oath_note()
	new_run_button.visible = setup.visible
	lab_button.visible = setup.visible
	_render_route()
	_render_room()
	_place_detail()
	_place_detail.call_deferred()
	Music.request(music_context())
	_phase_shift()

## Whether the new-run choices (character, oath, seed and the demo links) are
## on screen: before the first room of a fresh run, or after a run has ended.
func setup_shown() -> bool:
	if run == null:
		return true
	var state: Dictionary = run.state
	if state.result != null:
		return true
	return _on_route() and state.act == 0 and state.visited.is_empty()

func _render_route() -> void:
	var names := {}
	for floor in run.state.map:
		for room in floor:
			var words: String = run.boss_name() if room.kind == "boss" else ROOM_LABELS[room.kind]
			names[room.id] = words + ("  ✓" if room.id in run.state.visited else "")
	route_board.show_run(run, names, _enter_room, _button)
	route_tiles = route_board.tiles
	var on_route := _on_route()
	veil.visible = not on_route
	picture.visible = not on_route
	picture.texture = null if on_route else _room_picture()
	for words in [phase_heading, room_description, room_message]:
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if on_route else HORIZONTAL_ALIGNMENT_CENTER
	oath_note.visible = setup_shown()
	_place_detail()
	route_guide.visible = on_route
	room_actions.get_parent().visible = not route_guide.visible
	_preview_room("")

func _preview_room(room_id: String) -> void:
	route_guide.describe(route_board.rooms.get(room_id, {}), route_board.rooms, run.boss_name(),
		route_board.tiles[room_id] if route_board.tiles.has(room_id) else null)

func _hover_sound(room_id: String) -> void:
	if room_id.is_empty() or room_id == hover_heard:
		return
	hover_heard = room_id
	Audio.ui("map_hover")

func _enter_room(room_id: String) -> void:
	if run.state.has("gifts") and room_id in run.legal_rooms():
		# The first room waits while the gift at the gate is chosen.
		gift_room = room_id
		Audio.ui("map_select")
		_render()
		return
	gift_room = ""
	gift_taken = false
	var result: Dictionary = run.enter(room_id)
	if not result.ok:
		room_message.text = result.reason
		Audio.ui("deny")
		return
	room_message.text = ""
	hover_heard = ""
	Audio.ui("map_select")
	Audio.ui("travel", 0.1)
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
	battle.room_kind = str(run.state.roomKind)
	battle.fight_finished.connect(_finish_battle)
	battle.command_accepted.connect(_save_run)
	battle.menu_requested.connect(pause_menu.open)
	map_layout.hide()
	add_child(battle)
	Music.request(music_context())
	_phase_shift()

# The music for what the screen shows: the fight, the merchant, the rest site,
# the event, the route of the current act, or the end of the run.
func music_context() -> String:
	if run == null:
		return Music.map_context(0)
	var act := int(run.state.act)
	if run.state.result != null:
		return "victory" if run.state.result == "victory" else "defeat"
	if is_instance_valid(battle):
		return Music.context_for_room(str(run.state.roomKind), act)
	if run.state.phase in ["shop", "rest", "event"]:
		return Music.context_for_room(str(run.state.phase), act)
	return Music.map_context(act)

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
	_reward_sounds()

# The spoils of a won fight are laid out: the reveal, then the gold and any relic.
func _reward_sounds() -> void:
	var offers: Dictionary = run.state.offers
	if run.state.phase not in ["reward", "boss_reward"]:
		return
	Audio.ui("reward_reveal", 0.25)
	if int(offers.get("gold_gained", 0)) > 0:
		Audio.ui("gold_gain", 0.6)
	if offers.get("relic_gained") != null:
		Audio.ui("relic_gain", 0.85)

# A wide button for one thing to do here. Extra lines explain it under its name.
func _action(value: String, callback: Callable, tooltip := "", available := true, art := Callable(), main := false) -> Button:
	var button := _button(value, "EmberButton" if main else "ChoiceButton")
	button.pressed.connect(callback)
	button.tooltip_text = tooltip
	button.disabled = not available
	_deny_sound(button)
	button.accessibility_name = value
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if main:
		button.custom_minimum_size = Vector2(620, 54)
	else:
		_dress(button, value, art)
	room_actions.add_child(button)
	return button

# Draws the wording as a heading with smaller lines beneath. The button keeps
# its own text for screen readers and tests, so it is only made invisible.
func _dress(button: Button, value: String, art: Callable) -> void:
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_outline_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	button.clip_text = true
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 84 if art.is_valid() else 24
	words.offset_right = -24
	words.offset_top = 10
	words.offset_bottom = -10
	var faded := Color(1, 1, 1, 0.45) if button.disabled else Color.WHITE
	var tall := 24.0
	# A merchant has many things to sell and an elite leaves two relics, so they stand two to a line.
	var paired: bool = run.state.phase == "shop" or (run.state.phase == "reward" and run.state.offers.has("relics"))
	var wide := 500.0 if paired and size.x >= 1150.0 else 620.0
	for index in range(value.get_slice_count("\n")):
		var line := Style.label(value.get_slice("\n", index), "title" if index == 0 else "body", 20 if index == 0 else 16,
			Color("#fff3d8") if index == 0 else Color("#d9cdb6"), 5)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.modulate = faded
		words.add_child(line)
		var room := wide - words.offset_left + words.offset_right
		tall += line.label_settings.font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, room, line.label_settings.font_size).y + 1.0
	button.add_child(words)
	if art.is_valid():
		var mark := Control.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.modulate = faded
		mark.draw.connect(func(): art.call(mark, Vector2(48, mark.size.y * 0.5)))
		button.add_child(mark)
		tall = maxf(tall, 76.0)
	button.custom_minimum_size = Vector2(wide, tall)

# One thing a fight already paid, shown above the reward offers.
func _spoil(paint: Callable, heading: String, note: String, tooltip := "") -> void:
	var chip := PanelContainer.new()
	chip.theme_type_variation = "BarPanel"
	chip.tooltip_text = tooltip
	reward_strip.add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	chip.add_child(row)
	var mark := IconButton.make(paint, Vector2(44, 44), "")
	mark.focus_mode = Control.FOCUS_NONE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	words.add_child(Style.label(heading, "title", 19, Style.GOLD, 5))
	words.add_child(_label(note, 14, Color("#c9bfa8")))
	row.add_child(words)
	var tick := Style.label("✓", "number", 22, Style.UP, 5)
	tick.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tick)
	reward_strip.show()

# A rule across the offers that starts a new group, with an optional caption.
func _divider(caption := "") -> Control:
	var rule := Control.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# As wide as the list, so the rule always takes a line of its own.
	rule.custom_minimum_size = Vector2(maxf(160.0, minf(1120.0, size.x - 48.0) - 60.0 - RULE_SLACK), 30 if not caption.is_empty() else 22)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.set_meta("rule", true)
	rule.draw.connect(func():
		var middle := rule.size.y * 0.5
		var line := Color(Style.GOLD, 0.35)
		if caption.is_empty():
			rule.draw_line(Vector2(rule.size.x * 0.2, middle), Vector2(rule.size.x * 0.8, middle), line, 1.5, true)
			return
		var font := Style.font("title")
		var wide := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var left := (rule.size.x - wide) * 0.5
		rule.draw_line(Vector2(0, middle), Vector2(left - 14, middle), line, 1.5, true)
		rule.draw_line(Vector2(left + wide + 14, middle), Vector2(rule.size.x, middle), line, 1.5, true)
		rule.draw_string_outline(font, Vector2(left, middle + 6), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Style.OUTLINE)
		rule.draw_string(font, Vector2(left, middle + 6), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e2c48e")))
	room_actions.add_child(rule)
	return rule

# Tiles narrow when a merchant has many wares, so they share one row and Leave stays in view.
func _ware_width() -> float:
	var offers: Dictionary = run.state.offers
	var count: int = offers.potions.size() + offers.get("relics", [offers.get("relic")]).size() + 1
	var row := minf(1120.0, size.x - 48.0) - 60.0 - RULE_SLACK
	return clampf(floorf((row + 20.0) / count - 20.0), 120.0, WARE.x)

# A relic, a potion or a service for sale: a tile with its picture and name,
# and its price beneath. The description is in the tooltip and read aloud.
func _ware(heading: String, description: String, price: int, paint: Callable, callback: Callable, available: bool,
		refusal := "") -> Button:
	var wide := _ware_width()
	var button := _button("%s  ·  %d gold\n%s" % [heading, price, description], "ChoiceButton")
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_outline_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	button.clip_text = true
	# The tile's own frame covers the picture and name only, so the price
	# stands beneath it like a card's.
	var looks := {}
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		looks[state] = button.get_theme_stylebox(state, "ChoiceButton")
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var plate := Control.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size = Vector2(wide, WARE.y)
	plate.draw.connect(func():
		var look: String = {BaseButton.DRAW_PRESSED: "pressed", BaseButton.DRAW_HOVER_PRESSED: "pressed",
			BaseButton.DRAW_HOVER: "hover", BaseButton.DRAW_DISABLED: "disabled"}.get(button.get_draw_mode(), "normal")
		plate.draw_style_box(looks[look], Rect2(Vector2.ZERO, plate.size))
		if button.has_focus():
			plate.draw_style_box(looks.focus, Rect2(Vector2.ZERO, plate.size)))
	button.add_child(plate)
	for cue in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited, button.button_down, button.button_up]:
		cue.connect(plate.queue_redraw)
	button.pressed.connect(callback)
	button.disabled = not available
	button.tooltip_text = description + ("\n" + refusal if not refusal.is_empty() else "")
	button.accessibility_name = "%s, %d gold. %s" % [heading, price, description]
	button.custom_minimum_size = Vector2(wide, WARE.y)
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_deny_sound(button)
	_short_of_gold(button, price)
	room_actions.add_child(button)
	var faded := Color(1, 1, 1, 0.5) if button.disabled else Color.WHITE
	var mark := Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(0, 6)
	mark.size = Vector2(wide, 78)
	mark.modulate = faded
	mark.draw.connect(func(): paint.call(mark, mark.size * 0.5))
	button.add_child(mark)
	var name_line := Style.label(heading, "title", 17, Color("#fff3d8"), 5)
	name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_line.position = Vector2(10, 84)
	name_line.size = Vector2(wide - 20, 50)
	name_line.modulate = faded
	button.add_child(name_line)
	var tint := Color("#ffd98a") if available else Color("#9a92a4")
	if run.state.gold < price:
		tint = Style.DOWN
	var tag := Style.label("%d gold" % price, "number", 20, tint, 7)
	tag.name = "Tag"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(0, WARE.y + 3)
	tag.size = Vector2(wide, 28)
	button.add_child(tag)
	button.custom_minimum_size.y += 32
	return button

# A real card to press, with an optional price or note beneath it. With
# `upgrade_preview` the card shows as it is now, and turns to its upgraded face
# while the pointer or focus rests on it. A price shows red when the purse is
# short of it.
func _card_offer(id: String, upgraded: bool, callback: Callable, tooltip := "", note := "", available := true,
		upgrade_preview := false, card_size := 0.88, price := -1) -> Button:
	var button := OfferCard.new()
	button.configure(_card_face(id, upgraded), _card_words(id, upgraded), true, false, route_board.still)
	button.card_scale = card_size
	button.lift = 14.0
	if upgrade_preview and not upgraded:
		button.preview_upgrade(_card_face(id, true), _card_words(id, true))
	button.tooltip_text = tooltip if not tooltip.is_empty() else _describe_card(id, upgraded)
	button.pressed.connect(_click)
	button.pressed.connect(callback)
	room_actions.add_child(button)
	button.disabled = not available
	_deny_sound(button)
	if not note.is_empty():
		var tint := Color("#ffd98a") if available else Color("#9a92a4")
		if price >= 0 and run.state.gold < price:
			tint = Style.DOWN
		var tag := Style.label(note, "number", 20, tint, 7)
		tag.name = "Tag"
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.position = Vector2(0, button.custom_minimum_size.y + 3)
		tag.size = Vector2(button.custom_minimum_size.x, 28)
		button.add_child(tag)
		button.custom_minimum_size.y += 32
		if upgrade_preview:
			button.preview_changed.connect(func(showing: bool):
				tag.label_settings.font_color = Style.UP if showing else tint)
	if upgrade_preview:
		# The face itself shows the upgrade, so no tooltip covers it.
		button.tooltip_text = ""
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if not available:
		button.face.modulate = Color(0.55, 0.55, 0.6)
	return button

# A press on an offer that cannot be taken answers with a refusal: "not enough
# gold" at a merchant the player cannot afford, a plain one elsewhere.
func _deny_sound(button: BaseButton) -> void:
	button.gui_input.connect(func(event: InputEvent):
		if button.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Audio.ui(str(button.get_meta("deny_sound", "deny"))))

func _short_of_gold(button: BaseButton, price: int) -> void:
	if run.state.gold < price:
		button.set_meta("deny_sound", "gold_short")

func _card_face(id: String, upgraded: bool) -> Dictionary:
	var face: Dictionary = cards[id].duplicate(true)
	face["card"] = id
	if upgraded:
		for key in face.get("upgrade", {}):
			face[key] = face.upgrade[key]
		face["name"] = str(cards[id].name) + "+"
	return face

func _card_words(id: String, upgraded: bool) -> String:
	return BattleUI.effect_text(_card_face(id, upgraded).effects, cards, true)

func _relic_art(id: String) -> Callable:
	return RelicIcon.paint.bind(id, 58.0)

func _potion_art(id: String) -> Callable:
	return PotionArt.paint.bind(id, false, false, 58.0)

# Boss relics can carry a cost, so the full text is on the button instead of in a tooltip.
func _relic_action(verb: String, id: String, choice: String) -> void:
	_action("%s %s\n%s" % [verb, relics[id].name, relics[id].description],
		func(): _choose(run.choose_boss_reward.bind(choice)), "", true, _relic_art(id))

func _choose_gift(id: String) -> void:
	gift_taken = true
	_choose(run.choose_gift.bind(id))
	# A gift that changed cards at random says which before the climb starts.
	if run.state.get("relicNotes", []).is_empty():
		_enter_room(gift_room)

func _render_gift() -> void:
	if gift_taken:
		phase_heading.text = "The gift is yours"
		room_description.text = ""
		_action("Begin the climb", func(): _enter_room(gift_room), "", true, Callable(), true)
		return
	phase_heading.text = "A gift at the gate"
	room_description.text = "The old toll keeper offers every climber one thing. Choose well: it stays with you for the whole run."
	for gift in run.state.gifts:
		var art := Callable()
		if gift.has("relic"):
			art = _relic_art(str(gift.relic))
		elif gift.has("gold"):
			art = func(canvas, center): Icons.coin(canvas, center, 46)
		elif gift.has("max_hp"):
			art = func(canvas, center): Icons.heart(canvas, center, 50)
		elif gift.has("potions"):
			art = _potion_art("spiteDraught")
		else:
			art = func(canvas, center): Icons.deck(canvas, center, 58, Color("#5a3a2a"))
		var tooltip: String = _describe_card(gift.card, gift.get("upgraded", false)) if gift.has("card") else ""
		var words: String = gift.detail
		if gift.has("card") and cards[gift.card].type != "curse":
			words += " " + _card_words(gift.card, gift.get("upgraded", false))
		_action("%s\n%s" % [gift.label, words], _choose_gift.bind(str(gift.id)), tooltip, true, art)

func _choose(callback: Callable) -> void:
	var before := _sound_state()
	var result: Dictionary = callback.call()
	room_message.text = "" if result.ok else result.reason
	if not result.ok:
		Audio.ui("deny")
	else:
		_change_sounds(before)
	if result.ok:
		if run.state.phase == "combat":
			_open_battle()
		else:
			_render()
		_save_run()
		_record_finished_run()

# What the sounds of a choice compare: the run before and after it.
func _sound_state() -> Dictionary:
	var state: Dictionary = run.state
	return {"phase": str(state.phase), "act": int(state.act), "gold": int(state.gold), "hp": int(state.hp),
		"deck": state.deck.size(), "upgraded": _upgraded_count(state.deck), "relics": state.relics.duplicate(),
		"potions": state.potions.filter(func(slot): return slot != null).size()}

static func _upgraded_count(deck: Array) -> int:
	return deck.filter(func(entry): return entry is Dictionary and entry.get("upgraded", false)).size()

# The sounds of what a choice changed, in order and a moment apart. Only the
# player's own choices come here.
func _change_sounds(before: Dictionary) -> void:
	var now := _sound_state()
	var phase: String = before.phase
	var sounds: Array[String] = []
	if now.act != before.act:
		sounds.append("act_transition")
	match phase:
		"treasure":
			sounds.append("chest_open")
		"event":
			sounds.append("event_choice")
		"shop":
			if now.gold < before.gold:
				sounds.append("shop_buy")
	if now.hp > before.hp:
		sounds.append("rest_heal" if phase == "rest" else "heal")
	if now.upgraded > before.upgraded:
		sounds.append("card_upgrade")
	if now.deck > before.deck:
		sounds.append("card_pick")
	elif now.deck < before.deck:
		sounds.append("card_remove")
	if now.gold > before.gold:
		sounds.append("gold_gain")
	elif now.gold < before.gold:
		sounds.append("gold_spend")
	var gained: Array = now.relics.filter(func(id): return not before.relics.has(id))
	if not gained.is_empty():
		sounds.append("boss_relic" if gained.any(func(id): return relics[id].get("boss", false)) else "relic_gain")
	if now.potions > before.potions:
		sounds.append("potion_gain")
	elif now.potions < before.potions:
		sounds.append("potion_drink" if phase == "event" else "potion_throw")
	if sounds.is_empty() and phase == "reward" and now.phase != "reward":
		sounds.append("reward_skip")
	for index in range(mini(sounds.size(), 4)):
		Audio.ui(sounds[index], index * 0.09)

func _choose_event(choice_id: String) -> void:
	_choose(run.choose_event.bind(choice_id))

func _show_deck() -> void:
	var entries := {}
	var type_counts := {}
	for entry in run.state.deck:
		var id: String = entry if entry is String else entry.card
		var upgraded: bool = entry is Dictionary and entry.get("upgraded", false)
		var kind: String = cards[id].type
		var key := id + ("+" if upgraded else "")
		if not entries.has(key):
			entries[key] = {"definition": _card_face(id, upgraded), "text": _card_words(id, upgraded), "tooltip": _describe_card(id, upgraded), "count": 0, "key": key}
		entries[key].count += 1
		type_counts[kind] = type_counts.get(kind, 0) + 1
	var kinds := ["attack", "skill", "power", "status", "curse"]
	var listed: Array = entries.values()
	listed.sort_custom(func(a, b):
		var first := kinds.find(a.definition.type)
		var second := kinds.find(b.definition.type)
		return first < second if first != second else a.definition.name < b.definition.name)
	var counts: Array[String] = ["%d cards" % run.state.deck.size()]
	for kind in kinds:
		if type_counts.has(kind):
			counts.append("%d %s" % [type_counts[kind], {"attack": "Attacks", "skill": "Skills", "power": "Powers", "status": "Statuses", "curse": "Curses"}[kind]])
	browser.reduce_motion = route_board.still
	browser.open(Characters.profile(run.character_id()).label + " deck", "  ·  ".join(counts), listed)

func _show_potions() -> void:
	_render_potion_slots()
	potion_dialog.reset_size()
	potion_dialog.popup_centered()

func _render_potion_slots() -> void:
	_clear(potion_slots)
	potion_dialog.title = "Potions · %d slots" % run.state.potions.size()
	for slot in range(run.state.potions.size()):
		var id: Variant = run.state.potions[slot]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		potion_slots.add_child(row)
		var bottle := IconButton.make(
			(func(canvas, center): Icons.empty_slot(canvas, center, 54)) if id == null else PotionArt.paint.bind(id, false, false, 62.0),
			Vector2(64, 64), "")
		bottle.focus_mode = Control.FOCUS_NONE
		bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bottle)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(words)
		if id == null:
			words.add_child(_label("Empty slot", 17, Color("#9a92a4")))
			continue
		var potion: Dictionary = potions[id]
		words.add_child(Style.label(potion.name, "title", 19, Style.GOLD, 5))
		var effect := _label(potion.description, 17)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.custom_minimum_size.x = 380
		words.add_child(effect)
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
		selection_summary = "Gain %d gold" % reward.gold if reward.has("gold") else _trade_summary(reward)
		if reward.get("heal", 0) > 0:
			selection_summary += " and recover %d HP" % reward.heal
	elif removal_mode == "potion":
		selection_summary = _trade_summary(reward)
	elif removal_mode == "relic" and reward.has("relic"):
		selection_summary = "Take %s" % relics[reward.relic].name
	elif removal_mode == "relic" and not reward.has("gold"):
		selection_summary = _trade_summary(reward)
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

# What a traded potion, card or relic buys. Gold is added by the caller, so a trade for gold alone starts empty here.
func _trade_summary(reward: Dictionary) -> String:
	if reward.has("max_hp"):
		return "Gain %d maximum HP" % reward.max_hp
	if reward.has("heal"):
		return "Recover %d HP" % reward.heal
	if reward.get("relic") != null:
		return "Take %s" % relics[reward.relic].name
	if reward.get("card") != null:
		return "Add %s%s" % [cards[reward.card].name, "+" if reward.get("upgraded", false) else ""]
	if reward.has("upgrade_random"):
		return "Upgrade %d random cards" % reward.upgrade_random
	return ""

func _populate_selection() -> void:
	var spending_potion := removal_mode == "potion"
	var upgrades := removal_mode == "upgrade"
	removal_preview.custom_minimum_size.y = 168
	removal_list.clear()
	_clear(removal_cards)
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
	_clear(removal_cards)
	if removal_mode in ["potion", "relic"]:
		var marks: Array = [_potion_art(run.state.potions[slot])] if removal_mode == "potion" else [RelicIcon.paint.bind(run.state.relics[slot], 130.0)]
		if removal_mode == "potion":
			marks = [PotionArt.paint.bind(run.state.potions[slot], false, false, 150.0)]
		elif not event_relic.is_empty():
			marks.append(RelicIcon.paint.bind(event_relic, 130.0))
		for paint in marks:
			var mark := IconButton.make(paint, Vector2(150, 150), "")
			mark.focus_mode = Control.FOCUS_NONE
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			removal_cards.add_child(mark)
	else:
		_show_selection_cards(index)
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

var hovered_choice := -1

func _hover_selection(event: InputEvent) -> void:
	if not event is InputEventMouseMotion or removal_mode in ["potion", "relic"]:
		return
	var index := removal_list.get_item_at_position(event.position, true)
	if index != hovered_choice:
		_show_selection_cards(index)

# The card at this place in the list, or the selected one when `index` is -1.
# An upgrade shows the card as it is, an arrow, and the upgraded card with
# what changes marked in green.
func _show_selection_cards(index: int) -> void:
	if removal_mode in ["potion", "relic"] or run == null:
		return
	hovered_choice = index
	if index < 0:
		var picked := removal_list.get_selected_items()
		index = picked[0] if not picked.is_empty() else -1
	_clear(removal_cards)
	if index < 0 or index >= removal_choices.size():
		return
	var chosen: Variant = run.state.deck[removal_choices[index]]
	var card_id: String = chosen if chosen is String else chosen.card
	var upgraded: bool = chosen is Dictionary and chosen.get("upgraded", false)
	var shown := CombatCard.new()
	shown.configure(_card_face(card_id, upgraded), _card_words(card_id, upgraded), true, false, true)
	shown.card_scale = 0.88
	shown.focus_mode = Control.FOCUS_NONE
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	removal_cards.add_child(shown)
	if removal_mode != "upgrade" or upgraded:
		return
	removal_cards.add_child(upgrade_arrow())
	var after := OfferCard.new()
	after.configure(_card_face(card_id, false), _card_words(card_id, false), true, false, true)
	after.preview_upgrade(_card_face(card_id, true), _card_words(card_id, true))
	after.always_upgraded = true
	after.card_scale = 0.88
	after.focus_mode = Control.FOCUS_NONE
	after.mouse_filter = Control.MOUSE_FILTER_IGNORE
	removal_cards.add_child(after)

## A green arrow that points from a card to its upgraded face.
static func upgrade_arrow() -> Control:
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(40, 48)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(func():
		var mid := arrow.size * 0.5
		var shape := PackedVector2Array([mid + Vector2(-17, -6), mid + Vector2(2, -6), mid + Vector2(2, -15), mid + Vector2(18, 0),
			mid + Vector2(2, 15), mid + Vector2(2, 6), mid + Vector2(-17, 6)])
		var ring := shape.duplicate()
		ring.append(shape[0])
		arrow.draw_polyline(ring, Style.OUTLINE, 5.0, true)
		arrow.draw_colored_polygon(shape, Style.UP))
	return arrow

func _cancel_selection() -> void:
	removal_choices.clear()
	event_choice_id = ""
	selection_summary = ""
	removal_preview.text = ""
	_clear(removal_cards)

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
	if note.kind != "upgrade":
		return _note_text(note).capitalize().left(1) + _note_text(note).substr(1)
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
	# Rooms that offer cards leave room above them for a card that rises.
	var breathing := StyleBoxEmpty.new()
	breathing.content_margin_top = 16.0 if run.state.phase in ["reward", "shop", "rest"] else 0.0
	room_actions.get_parent().add_theme_stylebox_override("panel", breathing)
	_clear(reward_strip)
	reward_strip.hide()
	var state: Dictionary = run.state
	var offers: Dictionary = state.offers
	var region := Campaign.act(state.act)
	match state.phase:
		"route" when not gift_room.is_empty():
			_render_gift()
		"route":
			var boss: String = run.boss_name()
			if setup_shown():
				phase_heading.text = "Choose your route"
				room_description.text = "Start at the bottom. Follow the lit passages to reach %s." % boss
			else:
				# Inside a run the panel names the act and gives a short hint.
				phase_heading.text = region.name
				room_description.text = ("Start at the bottom and follow the lit passages to %s." if state.visited.is_empty() \
					else "Choose a highlighted passage toward %s.") % boss
			var boss_hint: String = run.boss_hint()
			if not boss_hint.is_empty():
				room_description.text += "\n\n" + boss_hint
			if setup_shown():
				room_description.text += "\n\n" + Characters.profile(run.character_id()).description
		"reward":
			phase_heading.text = "Combat rewards"
			room_description.text = "You found %d gold." % offers.gold_gained
			if offers.relic_gained != null:
				room_description.text += "\nYou found %s." % relics[offers.relic_gained].name
			if not offers.cards.is_empty():
				room_description.text += " You may add one card."
			# What the fight already paid stands in a row above the offers.
			# An elite also leaves relics to choose from, so there the line above is enough.
			var crowded: bool = not offers.get("relics", []).is_empty()
			if int(offers.gold_gained) > 0 and not crowded:
				_spoil(func(canvas, center): Icons.coin(canvas, center, 34), "+%d gold" % offers.gold_gained, "Added to your purse")
			if offers.relic_gained != null:
				_spoil(RelicIcon.paint.bind(offers.relic_gained, 40.0), relics[offers.relic_gained].name, "Added to your relics",
					relics[offers.relic_gained].description)
			for id in offers.cards:
				_card_offer(id, id in offers.get("upgraded", []), func(): _choose(run.choose_reward.bind(id)), "", "", true, false, 0.84 if crowded else 1.0)
			if not offers.get("relics", []).is_empty():
				room_description.text += "\nThe fallen guarded %s relics. Take one." % _count_word(offers.relics.size())
				_relic_picks(offers.relics)
			var potion_id: Variant = offers.get("potion")
			if potion_id != null:
				var potion: Dictionary = potions[potion_id]
				var has_space: bool = null in state.potions
				_action("Take %s\n%s" % [potion.name, potion.description],
					func(): _choose(run.claim_reward_potion), "", has_space, _potion_art(potion_id))
				if not has_space:
					_action("Free a potion slot", _show_potions)
			var continue_label := "Return to route" if state.version >= ActRun.ECONOMY_VERSION else "Skip card"
			if not offers.get("relics", []).is_empty():
				continue_label = "Leave the relics and return to route"
			# Leaving stands apart from the cards, under a rule of its own.
			if room_actions.get_child_count() > 0:
				_divider()
			_action(continue_label, func(): _choose(run.choose_reward.bind("skip")), "", true, Callable(), true)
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
				func(): _choose(run.choose_rest.bind("heal")), "", offers.heal > 0, func(canvas, center): Icons.flame(canvas, center, 58))
			# Rest takes a line of its own above the cards that can be upgraded.
			room_actions.get_child(-1).custom_minimum_size.x = minf(860.0, size.x - 130.0)
			if offers.heal <= 0 and offers.upgradable.is_empty():
				room_description.text = "You are at full health and every card is upgraded."
				_action("Move on", func(): _choose(run.choose_rest.bind("leave")))
			if not offers.upgradable.is_empty():
				room_description.text += "\nPoint at a card, or move to it, to see it upgraded."
			# Each card shows as it is now. Pointing at it, or moving focus to
			# it, turns it to its upgraded face with the changes in green.
			for index in offers.upgradable:
				var entry: Variant = state.deck[index]
				var id: String = entry if entry is String else entry.card
				var smith := _card_offer(id, false, func(): _choose(run.choose_rest.bind("upgrade", index)),
					"", "Upgrade", true, true)
				smith.accessibility_name = "Upgrade %s. Now: %s. After: %s" % [_card_name(entry), _describe_card(id), _describe_card(id, true)]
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
					if reward.get("curse") != null:
						tooltip += "\n%s\n%s" % [cards[reward.curse].name, _describe_card(str(reward.curse))]
					var selection: String = str(choice.get("selection", ""))
					var art := Callable()
					if reward.get("relic") != null:
						art = _relic_art(str(reward.relic))
					elif reward.get("potion") != null:
						art = _potion_art(str(reward.potion))
					if not selection.is_empty():
						_action(button_text, _show_event_picker.bind(choice), tooltip, available, art)
					else:
						_action(button_text, _choose_event.bind(str(choice.id)), tooltip, available, art)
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
			# The wares stand in groups: cards, then relics and potions, then the
			# removal service. Each price sits under its ware, red when short.
			for index in range(offers.cards.size()):
				var offer: Variant = offers.cards[index]
				if offer != null:
					var card: Dictionary = cards[offer.id]
					var tag := _card_offer(offer.id, false, func(): _choose(run.shop_action.bind("buy_card", index)),
						"", "Half price · %d gold" % offer.price if offer.get("sale", false) else "%d gold" % offer.price, can_trade and state.gold >= offer.price, false, 0.8, offer.price)
					_short_of_gold(tag, offer.price)
					tag.accessibility_name = "%s, %d gold. %s" % [card.name, offer.price, _describe_card(offer.id)]
			var wares: Array = offers.get("relics", [offers.get("relic")])
			var bottles: Array = offers.potions.filter(func(offer): return offer != null)
			if wares.any(func(ware): return ware != null) or not bottles.is_empty() or not offers.removable_indices.is_empty():
				_divider("Relics, potions and services")
			for index in range(wares.size()):
				var ware: Variant = wares[index]
				if ware == null:
					continue
				var relic: Dictionary = relics[ware.id]
				_ware(relic.name, relic.description, ware.price, RelicIcon.paint.bind(ware.id, 70.0),
					func(): _choose(run.shop_action.bind("buy_relic", index if offers.has("relics") else -1)),
					can_trade and state.gold >= ware.price)
			for index in range(offers.potions.size()):
				var offer: Variant = offers.potions[index]
				if offer != null:
					var potion: Dictionary = potions[offer.id]
					_ware(potion.name, potion.description, offer.price, PotionArt.paint.bind(offer.id, false, false, 70.0),
						func(): _choose(run.shop_action.bind("buy_potion", index)),
						can_trade and state.gold >= offer.price and null in state.potions,
						"" if null in state.potions else "Your potion belt is full.")
			# Card removal shares the row with the wares, so Leave stays in view.
			if not offers.removable_indices.is_empty():
				_ware("Remove a card", "Take one card out of your deck for good.", offers.remove_cost,
					func(canvas, center): Icons.deck(canvas, center, 66, Color("#5a3a2a")), _show_removal,
					can_trade and state.gold >= offers.remove_cost)
			_action("Leave merchant", func(): _choose(run.shop_action.bind("leave")), "", true, Callable(), true)
		"treasure":
			phase_heading.text = "A sealed strongbox"
			if not offers.get("relics", []).is_empty():
				room_description.text = "The lock gives, but only one thing can leave the box."
				_relic_picks(offers.relics)
				_action("Take %d gold instead" % offers.gold_if_no_relic, func(): _choose(run.claim_treasure), "", true,
					func(canvas, center): Icons.coin(canvas, center, 46))
				return
			if offers.relic != null:
				var relic: Dictionary = relics[offers.relic]
				room_description.text = "%s\n%s" % [relic.name, relic.description]
			else:
				room_description.text = "%d gold" % offers.gold_if_no_relic
			_action("Take treasure", func(): _choose(run.claim_treasure), "", true, Callable(), true)
			if offers.relic != null:
				_show_prize(_relic_art(offers.relic))
		"room_done":
			phase_heading.text = "Room cleared"
			room_description.text = "Choose your next passage."
			_action("Return to route", func(): _choose(run.continue_route), "", true, Callable(), true)
		"boss_reward" when offers.has("boss"):
			phase_heading.text = "A relic of the fallen"
			room_description.text = "%s falls. Take one boss relic. Each one changes a rule of the fight and grows stronger for the rest of the run." % run.boss_name()
			for index in offers.boss.size():
				_relic_action("Take", offers.boss[index], "boss%d" % index)
		"boss_reward" when offers.has("cards"):
			phase_heading.text = "What the fallen knew"
			room_description.text = "Add one of these rare cards to your deck."
			for id in offers.cards:
				_card_offer(id, false, func(): _choose(run.choose_boss_reward.bind("card:" + id)))
			_action("Take none", func(): _choose(run.choose_boss_reward.bind("card:")), "", true, Callable(), true)
		"boss_reward":
			phase_heading.text = "The passage opens"
			room_description.text = "%s falls. You found 35 gold. Choose one reward before crossing." % run.boss_name()
			if state.version >= Characters.ACT_HEAL_VERSION:
				# The hero is already back to full HP, so the passage offers no heal.
				room_description.text = "%s falls. You recover to full HP and find %d gold. Choose one reward before crossing." % [
					run.boss_name(), ActRun.LongClimb.BOSS_GOLD if run.long_climb() else 35]
			else:
				_action("Recover %d HP" % offers.heal, func(): _choose(run.choose_boss_reward.bind("heal")),
					"", offers.heal > 0, func(canvas, center): Icons.heart(canvas, center, 50))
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
			_action("Enter " + next_name, func(): _choose(run.advance_act), "", true, Callable(), true)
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
	if state.result != null:
		_action("Return to title", quit_to_title, "", true, Callable(), true)
	# A gain belongs to the room that paid it, so it is gone once the route shows.
	if state.result == null and not _on_route():
		for note in state.get("relicNotes", []):
			room_description.text += "\n%s." % _event_note_text(note) if note.has("event") \
				else "\n%s: %s." % [relics[note.id].name, _note_text(note)]

# Relics to choose between, each with its full text.
func _relic_picks(offered: Array) -> void:
	for id in offered:
		_action("Take %s\n%s" % [relics[id].name, relics[id].description],
			func(): _choose(run.choose_relic.bind(id)), "", true, _relic_art(id))

static func _count_word(count: int) -> String:
	return ["no", "one", "two", "three", "four"][clampi(count, 0, 4)]

# The strongbox shows its relic large above the button that takes it.
func _show_prize(paint: Callable) -> void:
	var prize := IconButton.make(paint, Vector2(700, 150), "")
	prize.draw_scale = 2.2
	prize.focus_mode = Control.FOCUS_NONE
	prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room_actions.add_child(prize)
	room_actions.move_child(prize, 0)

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
	if not event.is_pressed() or event.is_echo() or run == null or not _on_route() or is_instance_valid(battle) \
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
