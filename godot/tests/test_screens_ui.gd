extends SceneTree
# The screens between fights: the rest site shows each card as it is and its
# upgrade on hover or focus, the event picker shows a card before and after,
# the new-run choices stay out of a run, dialogs dim the room, and a change of
# room fades through dark unless motion is reduced.

const ActScene = preload("res://scenes/act_screen.tscn")
const OfferCard = preload("res://scripts/ui/offer_card.gd")
const Settings = preload("res://scripts/game_settings.gd")

var checks := 0
var failures := 0
var settings_path := "user://test-screens-ui-%d.json" % Time.get_ticks_usec()

func _initialize() -> void:
	call_deferred("_run")

func _check(name: String, passed: bool) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error("FAIL: " + name)

func _run() -> void:
	_marking()
	var screen = await _screen()
	_check("a fresh run shows its new-run choices on the route", screen.setup.visible and screen.setup_shown())
	_check("a fresh run keeps the demo links with the new-run choices", screen.lab_button.visible)
	await _rest_site(screen)
	await _event_picker(screen)
	await _run_panel(screen)
	await _fades(screen)
	screen.queue_free()
	await process_frame
	screen = await _screen()
	await _reward_and_shop(screen)
	screen.queue_free()
	await process_frame
	for path in [settings_path, settings_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Screens UI checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _screen():
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	screen.settings_path = settings_path
	screen.tutorial_hint_enabled = false
	root.add_child(screen)
	await process_frame
	# The gift before the first room has its own checks in test_long_climb_screen.gd.
	screen.run.state.erase("gifts")
	return screen

# The upgraded wording marks only what changed.
func _marking() -> void:
	var marked: String = OfferCard.marked_changes("Deal 6 damage", "Deal 9 damage")
	_check("a changed number is green (%s)" % marked, marked.contains("[color=%s]9" % OfferCard.CHANGED))
	_check("unchanged words stay unmarked", not marked.contains("[color=%s]Deal" % OfferCard.CHANGED)
		and not marked.contains("[color=%s]damage" % OfferCard.CHANGED))
	marked = OfferCard.marked_changes("Gain 5 Block", "Gain 8 Block\nDraw 1 card")
	_check("new text is green (%s)" % marked, marked.contains("[color=%s]" % OfferCard.CHANGED) and marked.contains("Draw 1 card"))
	_check("an unchanged keyword keeps its own color", marked.contains("Block[/color]") and not marked.contains("[color=%s]Block" % OfferCard.CHANGED))
	_check("identical text has no marks", not OfferCard.marked_changes("Gain 5 Block", "Gain 5 Block").contains(OfferCard.CHANGED))

func _enter(screen, kind: String) -> bool:
	var state: Dictionary = screen.run.state
	for floor in state.map.slice(1):
		for room in floor:
			if room.kind != kind:
				continue
			for below in state.map:
				for from in below:
					if room.id in from.get("next", []):
						state.current = from.id
			state.phase = "route"
			screen._enter_room(room.id)
			return state.phase == kind
	return false

func _hover(control: Control) -> void:
	var motion := InputEventMouseMotion.new()
	# The window is scaled to the screen's design size, so the point is mapped back.
	motion.position = root.get_final_transform() * control.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion)

func _away() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(2, 2)
	motion.global_position = motion.position
	root.push_input(motion)

func _rest_site(screen) -> void:
	screen.run.state.hp = 30
	if not _enter(screen, "rest"):
		_check("a rest site can be entered", false)
		return
	await process_frame
	var offers: Dictionary = screen.run.state.offers
	var smiths: Array = screen.room_actions.get_children().filter(func(node): return node is OfferCard)
	_check("each upgradable card is offered once", smiths.size() == offers.upgradable.size() and not smiths.is_empty())
	if smiths.size() < 2:
		return
	var all_base := true
	for index in smiths.size():
		var entry: Variant = screen.run.state.deck[offers.upgradable[index]]
		var name: String = screen.cards[entry if entry is String else entry.card].name
		var smith = smiths[index]
		all_base = all_base and smith.heading.text == name and not smith.heading.text.ends_with("+") \
			and smith.upgrade_heading.text == name + "+" and not smith.showing_upgrade and smith.upgrade_face.modulate.a == 0.0
	_check("the rest grid shows every card under its current name", all_base)
	_check("a rest card has no tooltip over its face", smiths[0].tooltip_text.is_empty())
	var hovered = smiths[1]
	_hover(hovered)
	await process_frame
	await create_timer(0.35).timeout
	_check("hovering a rest card shows its upgraded face", hovered.showing_upgrade and hovered.upgrade_face.modulate.a > 0.99)
	_check("only the hovered card turns", not smiths[0].showing_upgrade)
	var id: String = str(hovered.card.card)
	var base_words: String = screen._card_words(id, false)
	var up_words: String = screen._card_words(id, true)
	_check("the upgraded face carries the upgraded wording", hovered.upgraded_lines == up_words)
	if base_words != up_words:
		_check("the upgraded face marks its changes green", hovered.upgrade_body.text.contains("[color=%s]" % OfferCard.CHANGED))
	_check("the note under a previewed card turns green", hovered.get_node("Tag").label_settings.font_color == screen.Style.UP)
	_away()
	await process_frame
	await create_timer(0.35).timeout
	_check("moving away turns the card back", not hovered.showing_upgrade and hovered.upgrade_face.modulate.a < 0.01)
	smiths[0].grab_focus()
	await process_frame
	_check("keyboard or controller focus also shows the upgrade", smiths[0].showing_upgrade)
	smiths[0].release_focus()
	await process_frame
	# A card whose upgrade lowers its cost marks the new cost.
	if screen.cards.has("verdigrisPoultice"):
		var poultice := OfferCard.new()
		poultice.configure(screen._card_face("verdigrisPoultice", false), screen._card_words("verdigrisPoultice", false), true, false, true)
		poultice.preview_upgrade(screen._card_face("verdigrisPoultice", true), screen._card_words("verdigrisPoultice", true))
		screen.add_child(poultice)
		_check("a cost change is marked on the upgraded face", poultice.upgrade_cost.label_settings.font_color == screen.Style.UP
			and poultice.upgrade_face.has_node("CostWas") and poultice.cost_label.text != poultice.upgrade_cost.text)
		poultice.queue_free()
	# The choice is the same as before: the pressed card's deck slot is upgraded.
	var slot: int = offers.upgradable[1]
	var deck_before: Array = screen.run.state.deck.duplicate(true)
	hovered.pressed.emit()
	await process_frame
	var deck_after: Array = screen.run.state.deck
	var only_that := true
	for index in deck_after.size():
		if index != slot:
			only_that = only_that and deck_after[index] == deck_before[index]
	_check("pressing a rest card upgrades exactly that deck slot",
		deck_after[slot] is Dictionary and deck_after[slot].upgraded and only_that and screen.run.state.phase != "rest")

func _event_picker(screen) -> void:
	var slots: Array = []
	for index in screen.run.state.deck.size():
		var entry: Variant = screen.run.state.deck[index]
		if entry is String:
			slots.append(index)
	screen._show_event_picker({"id": "reforge", "selection": "upgrade", "label": "Temper a card", "cost": {"hp": 6}, "indices": slots})
	await process_frame
	_check("an open dialog dims the room", screen.dialog_shade.visible)
	screen.removal_list.select(0)
	screen.removal_list.item_selected.emit(0)
	var shown: Array = screen.removal_cards.get_children()
	_check("the event picker shows the card, an arrow and its upgrade", shown.size() == 3 and shown[2] is OfferCard
		and shown[2].showing_upgrade and not shown[0].heading.text.ends_with("+") and shown[2].upgrade_heading.text.ends_with("+"))
	screen.removal_dialog.hide()
	screen._cancel_selection()
	await process_frame
	_check("closing the dialog lifts the dim", not screen.dialog_shade.visible)

# Inside a run the route panel holds the act, a hint and the legend only.
func _run_panel(screen) -> void:
	if screen.run.state.phase != "route" and screen.run.state.phase != "room_done":
		return
	if screen.run.state.phase == "room_done":
		screen._choose(screen.run.continue_route)
	await process_frame
	_check("the route inside a run hides the new-run choices", not screen.setup.visible and not screen.lab_button.is_visible_in_tree()
		and not screen.new_run_button.is_visible_in_tree() and not screen.seed_input.is_visible_in_tree())
	_check("the route inside a run names the act", screen.phase_heading.text == screen.Campaign.act(screen.run.state.act).name)
	_check("the route inside a run shows its legend", screen.route_guide.visible and screen.route_guide.legend.visible)
	# A reward reached without a room on record still keeps them out.
	var state: Dictionary = screen.run.state
	state.phase = "reward"
	state.visited.clear()
	state.offers = {"gold_gained": 12, "relic_gained": null, "cards": [], "potion": null}
	screen._render()
	_check("the combat rewards never show the new-run choices", not screen.setup.visible)
	state.result = "defeat"
	state.phase = "dead"
	screen._render()
	_check("a finished run offers the new-run choices again", screen.setup.visible and screen.new_run_button.visible)

func _fades(screen) -> void:
	screen.seed_input.text = "7"
	screen.new_run_button.pressed.emit()
	await process_frame
	await create_timer(0.5).timeout
	_check("the route shows without a dark cover", not screen.curtain.visible)
	screen.run.state.erase("gifts")
	var room: String = screen.run.legal_rooms()[0]
	screen.run.state.current = ""
	screen._enter_room(room)
	await process_frame
	_check("entering a room fades in from dark", screen.curtain.visible and screen.curtain.modulate.a > 0.5)
	await create_timer(0.5).timeout
	_check("the fade clears", not screen.curtain.visible)
	if screen.battle != null:
		screen.battle.queue_free()
		screen.battle = null
	# With reduced motion the screen cuts instead.
	var settings := Settings.load_from(settings_path)
	settings.reduced_motion = true
	Settings.save_to(settings, settings_path)
	screen.route_board.still = true
	screen.run.state.phase = "route"
	screen.map_layout.show()
	screen._render()
	await process_frame
	_check("reduced motion skips the fade", not screen.curtain.visible)
	screen.pause_menu.open()
	_check("the pause menu dims at once with reduced motion", screen.pause_menu.shade.visible and screen.pause_menu.shade.modulate.a == 1.0)
	screen.pause_menu.close()

# Rewards: the paid gold stands above the cards, the cards come first and
# larger, and leaving sits under a rule of its own. The merchant groups its
# wares and shows a price it cannot meet in red.
func _reward_and_shop(screen) -> void:
	var state: Dictionary = screen.run.state
	var first: Array = state.map[0]
	state.current = first[0].id
	state.visited.append(first[0].id)
	state.roomKind = "fight"
	state.offers = {"cards": screen.run._reward_cards(false), "gold_gained": 15, "relic_gained": null, "potion": screen.potions.keys()[0]}
	state.phase = "reward"
	screen._render()
	await process_frame
	var shown: Array = screen.room_actions.get_children()
	_check("the paid gold shows as a row with its icon", screen.reward_strip.visible and screen.reward_strip.get_child_count() == 1)
	_check("reward cards come first, larger than before", shown[0] is OfferCard and shown[0].card_scale > 0.95)
	_check("leaving stands last, after a rule", shown[-1].text == "Return to route" and shown[-2].has_meta("rule"))
	_check("the potion is a row to take", shown.any(func(node): return node is Button and node.text.begins_with("Take ")))
	_check("reward cards lift under the pointer", shown[0].lift > 0.0)
	state.gold = 50
	if not _enter(screen, "shop"):
		_check("a merchant can be entered", false)
		return
	await process_frame
	var offers: Dictionary = state.offers
	var wares: Array = screen.room_actions.get_children()
	var captions: Array = wares.filter(func(node): return node.has_meta("rule"))
	# Cards sit above one rule; relics, potions and card removal share the row under it.
	_check("the merchant groups its wares under a rule", captions.size() >= 1)
	var red := 0
	var gold := 0
	for node in wares:
		if node is Button and node.has_node("Tag"):
			var color: Color = node.get_node("Tag").label_settings.font_color
			if color == screen.Style.DOWN:
				red += 1
			else:
				gold += 1
	var short := 0
	for offer in offers.cards + offers.potions + offers.get("relics", [offers.get("relic")]):
		if offer != null and offer.price > state.gold:
			short += 1
	if not offers.removable_indices.is_empty() and offers.remove_cost > state.gold:
		short += 1
	_check("every price the purse cannot meet is red (%d of %d)" % [red, short], red == short and red + gold > 0)
