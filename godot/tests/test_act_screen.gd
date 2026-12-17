extends SceneTree

const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const Characters = preload("res://scripts/characters.gd")
const Campaign = preload("res://scripts/campaign.gd")
const ActRun = preload("res://scripts/act_run.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const TacticalPolicy = preload("res://tests/tactical_policy.gd")

func _initialize() -> void:
	call_deferred("_exercise_screen")

func _exercise_screen() -> void:
	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	var save_path := "user://test-campaign-screen-%d.dat" % Time.get_ticks_usec()
	var ledger_path := save_path + ".ledger"
	var original_history := Ledger.fresh()
	original_history.highest_oath = 1
	original_history.attempts = 1
	original_history.victories = 1
	if not Save.write(original_history, ledger_path).ok or not Save.write({"version": 1}, ledger_path).ok:
		_fail("Could not set up the run history recovery fixture.")
		return
	screen.save_path = save_path
	screen.ledger_path = ledger_path
	# This walk was written for the eight-room acts. test_long_climb_screen.gd covers the long ones.
	screen.run_version = 141
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "43"
	screen.new_run_button.pressed.emit()
	await process_frame
	if screen.route_tiles["f7-l1"].text != Campaign.SALTCOIL_NAME \
			or not screen.room_description.text.contains("Tide Anchor"):
		_fail("A fresh route must name the Saltcoil and explain the Tide Anchor before the first draft.")
		return
	screen.seed_input.text = "42"
	screen.new_run_button.pressed.emit()
	await process_frame
	var first: String = screen.run.legal_rooms()[2]
	var tile: Button = screen.route_tiles[first]
	if tile.disabled:
		_fail("The first room tile should be selectable.")
		return
	if not await _verify_route_guide(screen):
		return
	_press_key(screen, KEY_3)
	await process_frame
	var battle = screen.battle
	if battle == null or screen.map_layout.visible or screen.run.state.current != first:
		_fail("The number key on a room's badge should open its combat scene.")
		return
	battle._end_turn()
	var before_resume: Dictionary = battle.combat.duplicate(true)
	var expected_run: Dictionary = screen.run.state.duplicate(true)
	var bad_snapshot: Dictionary = Save.read(save_path).snapshot.duplicate(true)
	bad_snapshot.combat.append({"type": "unknown_action"})
	if not Save.write(bad_snapshot, save_path).ok:
		_fail("Could not set up the invalid combat journal fixture.")
		return
	screen.queue_free()
	await process_frame
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ledger_path
	root.add_child(screen)
	await process_frame
	battle = screen.battle
	if battle == null or battle.combat != before_resume or screen.run.state != expected_run \
			or battle.stage.opponents.size() != before_resume.enemies.size() or not screen.run_recovered:
		_fail("Reopening the game must restore the exact active battle from the valid backup.")
		return
	if screen.ledger != original_history or not screen.ledger_recovered:
		_fail("Reopening the game must recover the prior oath unlock and run history.")
		return
	battle._end_turn()
	var backup: Dictionary = Save.read(save_path + ".bak", Snapshot.restore)
	if not backup.ok or backup.combat != before_resume or screen.run_recovered:
		_fail("The first action after recovery must preserve the good backup and install a new active save.")
		return

	for step in range(240):
		var visible: Dictionary = battle.rules.view(battle.combat)
		if visible.result != null:
			break
		var action := {"type": "end"}
		var target := 0
		for enemy in visible.enemies:
			if enemy.hp > 0:
				break
			target += 1
		# Guard against a big incoming hit, otherwise strike.
		var incoming := 0
		for enemy in visible.enemies:
			if enemy.hp > 0 and str(enemy.get("intent", {}).get("kind", "")) == "attack":
				incoming += int(enemy.intent.get("amount", 0)) * int(enemy.intent.get("hits", 1))
		var preferred := "skill" if incoming > int(battle.combat.player.block) + 6 else "attack"
		for card in visible.hand:
			if card.get("unplayable", false) or card.cost > visible.energy:
				continue
			action = {"type": "play", "uid": card.uid, "target": target}
			if card.type == preferred:
				break
		battle._commit(action)
		await process_frame
	if battle.combat.result != "victory" or not battle.leave_battle.visible:
		_fail("The seed 42 opening battle should offer Continue on victory.")
		return
	var combat_hp: int = battle.combat.player.hp
	battle.leave_battle.pressed.emit()
	await process_frame
	if screen.battle != null or not screen.map_layout.visible or screen.run.state.phase != "reward":
		_fail("Continuing the battle should return to the combat reward panel.")
		return
	var deck_before: int = screen.run.state.deck.size()
	screen.room_actions.get_child(0).pressed.emit()
	await process_frame
	if screen.run.state.deck.size() != deck_before + 1 or screen.run.state.hp != combat_hp:
		_fail("Taking a reward should keep the outcome HP and add exactly one card.")
		return
	var offered: Variant = screen.run.state.offers.get("potion")
	if offered == null:
		_fail("This opening room should offer a potion independently of its card reward.")
		return
	screen.room_actions.get_child(0).pressed.emit()
	await process_frame
	var saved_reward := Save.read(save_path, Snapshot.restore)
	if screen.run.state.potions[0] != offered or not saved_reward.ok \
			or saved_reward.run.state != screen.run.state:
		_fail("Taking the potion should update the belt and preserve the reward screen on resumption.")
		return
	screen.room_actions.get_child(0).pressed.emit()
	await process_frame
	if screen.run.state.phase != "route" or screen.run.legal_rooms().is_empty():
		_fail("Returning from rewards should unlock the next route floor.")
		return
	Save.remove(save_path)
	Save.remove(ledger_path)
	screen.queue_free()
	await process_frame
	if not await _exercise_history_retry(save_path):
		return
	if not await _exercise_glasswright(save_path):
		return
	if not await _exercise_old_cards(save_path):
		return
	if not await _exercise_oaths(save_path, ledger_path):
		return
	if not await _exercise_tideworks_events(save_path):
		return
	if not await _exercise_belfry_events():
		quit(1)
		return
	if not await _exercise_kilnward_events():
		return
	print("Act screen: route tile, exact battle and ledger recovery, safe rewrite, reward, and next floor passed.")
	quit()

# The guide names a room before it is entered, and keys reach every open room.
func _verify_route_guide(screen: Control) -> bool:
	var rooms: Array = screen.run.legal_rooms()
	if not screen.route_guide.visible or not screen.route_guide.legend.visible:
		_fail("The map should explain its symbols before a room is pointed at.")
		return false
	screen._preview_room(rooms[0])
	var kind: String = screen.route_board.rooms[rooms[0]].kind
	if screen.route_guide.legend.visible or screen.route_guide.heading.text != screen.RouteGuide.NAMES[kind] \
			or screen.route_guide.note.text != screen.RouteGuide.NOTES[kind]:
		_fail("Pointing at a room should name it and say what it offers.")
		return false
	screen._preview_room("")
	var seen := {}
	for press in rooms.size():
		_press_key(screen, KEY_RIGHT)
		await process_frame
		seen[screen.route_tiles.find_key(root.gui_get_focus_owner())] = true
	if seen.size() != rooms.size() or not seen.has_all(rooms):
		_fail("The arrow keys should reach every open room and no closed one.")
		return false
	if screen.run.state.phase != "route":
		_fail("Moving between rooms with the arrow keys must not enter one.")
		return false
	return true

func _press_key(screen: Control, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	screen._steer_route(event)

func _stage_event(screen: Control, event_id: String, act := 0, state: Dictionary = {}) -> bool:
	for seed in range(96):
		var candidate = ActRun.new(seed)
		if act != 0:
			candidate.state.act = act
			candidate._open_act()
		candidate.state.merge(state.duplicate(true), true)
		for floor in candidate.state.map:
			for room in floor:
				if room.kind != "event":
					continue
				var offers: Dictionary = candidate._event_offers(candidate._rooms[room.id])
				if offers.get("event_id") != event_id:
					continue
				screen.run = candidate
				candidate.state.current = room.id
				candidate.state.visited = [room.id]
				candidate.state.roomKind = "event"
				candidate.state.phase = "event"
				candidate.state.offers = offers
				screen._render()
				return true
	return false

func _exercise_tideworks_events(save_path: String) -> bool:
	root.size = Vector2i(900, 700)
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	if not _stage_event(screen, "silt_sieve"):
		_fail("Could not find a live Silt Sieve fixture.")
		return false
	await process_frame
	if screen.room_actions.get_parent().get_global_rect().end.x > screen.get_global_rect().end.x:
		_fail("The event action panel should fit the 900 pixel viewport.")
		return false
	var before: Dictionary = screen.run.state.duplicate(true)
	var journal_size: int = screen.run.journal.size()
	var sift: Button = screen.room_actions.get_child(0)
	if sift.disabled or not sift.text.contains("30 gold") or screen.room_actions.get_child(1).tooltip_text.find("Unplayable") < 0:
		_fail("Silt Sieve should show its removal cost and the curse consequence.")
		return false
	sift.pressed.emit()
	var selected: int = screen.removal_choices.size() - 1
	if selected < 0 or screen.removal_list.item_count != screen.removal_choices.size() \
			or not screen.removal_dialog.get_ok_button().disabled \
			or not screen.removal_dialog.title.contains("30 gold"):
		_fail("Sift should open a guarded list of eligible cards.")
		return false
	screen.removal_list.select(selected)
	screen.removal_list.item_selected.emit(selected)
	if not screen.removal_preview.text.contains("Current ·") or screen.removal_dialog.get_ok_button().disabled:
		_fail("Selecting a Sift card should show its current effects and enable confirmation.")
		return false
	screen.removal_dialog.canceled.emit()
	screen.removal_dialog.hide()
	if screen.run.state != before or screen.run.journal.size() != journal_size:
		_fail("Canceling card removal must leave the event and journal unchanged.")
		return false
	sift.pressed.emit()
	selected = screen.removal_choices.size() - 1
	var deck_index: int = screen.removal_choices[selected]
	screen.removal_list.select(selected)
	screen.removal_list.item_selected.emit(selected)
	screen._confirm_removal()
	screen.removal_dialog.hide()
	if screen.run.state.phase != "room_done" or screen.run.state.deck.size() != before.deck.size() - 1 \
			or screen.run.state.gold != before.gold - 30 or screen.run.journal.back().args != ["sift", deck_index]:
		_fail("Confirmed Sift mismatch: phase=%s deck=%d/%d gold=%d/%d journal=%s index=%d" % [
			screen.run.state.phase, screen.run.state.deck.size(), before.deck.size() - 1,
			screen.run.state.gold, before.gold - 30, str(screen.run.journal.back()), deck_index])
		return false
	if not _stage_event(screen, "floodglass_bench"):
		_fail("Could not find a live Floodglass Bench fixture.")
		return false
	var quench: Button = screen.room_actions.get_child(1)
	if not quench.disabled or not quench.text.contains("Health is full"):
		_fail("Healing at full health should be visibly disabled.")
		return false
	before = screen.run.state.duplicate(true)
	screen.room_actions.get_child(0).pressed.emit()
	selected = 0
	deck_index = screen.removal_choices[selected]
	screen.removal_list.select(selected)
	screen.removal_list.item_selected.emit(selected)
	if not screen.removal_preview.text.contains("After ·") or not screen.removal_preview.text.contains("Current ·") \
			or not screen.removal_preview.text.contains("Lose 6 HP on confirmation"):
		_fail("Reforge should preview the current and upgraded card before confirmation.")
		return false
	screen._confirm_removal()
	screen.removal_dialog.hide()
	if screen.run.state.hp != before.hp - 6 or not screen.run.state.deck[deck_index] is Dictionary \
			or not screen.run.state.deck[deck_index].upgraded \
			or screen.run.journal.back().args != ["reforge", deck_index]:
		_fail("Reforge should spend 6 HP, upgrade the chosen slot and journal it.")
		return false
	if not _stage_event(screen, "lamplighter_cache"):
		_fail("Could not find a live Lamplighter Cache fixture.")
		return false
	screen.run.state.potions.fill("sparkVial")
	screen.run._refresh_event_choices(screen.run.state.offers)
	screen._render()
	var bottle: Button = screen.room_actions.get_child(1)
	var free_slot: Button = screen.room_actions.get_child(2)
	if not bottle.disabled or not bottle.text.contains("Potion slots are full") \
			or not free_slot.text.contains("Free a potion slot") or bottle.tooltip_text.is_empty() \
			or screen.room_actions.get_child(0).tooltip_text.is_empty():
		_fail("A full Cache belt should explain the blocked bottle and expose a discard path.")
		return false
	var offered: String = screen.run.state.offers.choices[1].reward.potion
	free_slot.pressed.emit()
	if not screen.potion_dialog.visible or screen.potion_slots.get_child_count() < 2:
		_fail("Free a potion slot should open the existing belt dialog.")
		return false
	screen.potion_slots.get_child(1).pressed.emit()
	if screen.run.state.potions[0] != null or not screen.run.state.offers.choices[1].available \
			or screen.run.state.offers.choices[1].reward.potion != offered:
		_fail("Discarding a held potion should refresh Cache availability without rerolling it.")
		return false
	screen.potion_dialog.hide()
	var prior_gold: int = screen.run.state.gold
	screen.room_actions.get_child(1).pressed.emit()
	if screen.run.state.phase != "room_done" or screen.run.state.potions[0] != offered \
			or screen.run.state.gold != prior_gold - 24:
		_fail("Taking the Cache bottle should use the opened slot and charge its stated price.")
		return false
	Save.remove(save_path)
	screen.queue_free()
	await process_frame
	if not await _exercise_live_event_save(save_path):
		return false
	print("Act screen: Tideworks choices, guarded card preview, cancellation, exact indices and full-belt Cache passed.")
	return true

func _exercise_belfry_events() -> bool:
	root.size = Vector2i(900, 700)
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	if not _stage_event(screen, "broken_choir", 2, {"deck": ["closeShutters", "siltKnot"], "gold": 30}):
		_fail("Could not stage the Broken Choir.")
		return false
	screen.room_actions.get_child(1).pressed.emit()
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	if screen.removal_choices != [0, 1] or screen.removal_dialog.ok_button_text != "Change selected card" 			or not screen.removal_preview.text.contains("random upgraded card") or not screen.removal_preview.text.contains("Pay 30 gold"):
		_fail("The Choir must offer every card and say that the result is random.")
		return false
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	var changed: Dictionary = screen.run.state.deck[1]
	if not changed.upgraded or not screen.room_description.text.contains("Silt Knot became %s+." % screen.cards[changed.card].name):
		_fail("The Choir must name the card it gave back.")
		return false
	if not _stage_event(screen, "cracked_mould", 2, {"deck": ["bellHammer", "closeShutters", "siltKnot"], "hp": 30}):
		_fail("Could not stage the Cracked Mould.")
		return false
	screen.room_actions.get_child(0).pressed.emit()
	if screen.removal_dialog.visible or not screen.room_description.text.contains("Upgraded ") 			or not screen.room_description.text.contains("Bell Hammer") or not screen.room_description.text.contains("Close Shutters"):
		_fail("The Mould must name both cards it upgraded.")
		return false
	if not _stage_event(screen, "quiet_reliquary", 2, {"relics": ["copperLatch", "harborBell"]}):
		_fail("Could not stage the Quiet Reliquary.")
		return false
	var offered: String = screen.run.state.offers.choices[0].reward.relic
	screen.room_actions.get_child(0).pressed.emit()
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	if screen.removal_list.get_item_text(1) != screen.relics.harborBell.name or not screen.removal_preview.text.contains(screen.relics.harborBell.description) 			or not screen.removal_preview.text.contains("Take %s" % screen.relics[offered].name):
		_fail("The Reliquary must show the relic you leave and the one you take.")
		return false
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	if screen.run.state.relics.slice(0, 2) != ["copperLatch", offered] or screen.run.journal.back().args != ["exchange", 1]:
		_fail("The Reliquary must trade exactly the chosen relic.")
		return false
	if not _stage_event(screen, "ash_cartographer", 1, {"relics": ["copperLatch", "harborBell"], "gold": 0}):
		_fail("Could not stage the Ash Cartographer.")
		return false
	screen.room_actions.get_child(0).pressed.emit()
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	if not screen.removal_dialog.title.contains("Gain 75 gold") or screen.removal_dialog.ok_button_text != "Sell selected relic" \
			or not screen.removal_preview.text.contains(screen.relics.harborBell.name) or screen.removal_preview.text.contains("Taking"):
		_fail("The Cartographer must show the relic you sell and the gold it pays.")
		return false
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	if screen.run.state.relics != ["copperLatch"] or screen.run.state.gold != 75:
		_fail("The Cartographer must buy exactly the chosen relic.")
		return false
	if not _stage_event(screen, "apprentice_bench", 1, {"deck": ["bellHammer", "closeShutters"], "hp": 30}):
		_fail("Could not stage the Apprentice's Bench.")
		return false
	screen.room_actions.get_child(0).pressed.emit()
	screen.removal_list.select(0)
	screen.removal_list.item_selected.emit(0)
	if not screen.removal_preview.text.contains("random upgraded card"):
		_fail("The Apprentice must say the new card comes upgraded.")
		return false
	screen._cancel_selection()
	screen.removal_dialog.hide()
	if not _stage_event(screen, "silver_vestments", 2, {"potions": [null, "wardglass", null]}):
		_fail("Could not stage the Moth-Eaten Vestments.")
		return false
	screen.room_actions.get_child(0).pressed.emit()
	if screen.removal_choices != [1] or not screen.removal_dialog.title.contains("Gain 6 maximum HP"):
		_fail("The font must say what the potion buys.")
		return false
	screen._cancel_selection()
	screen.removal_dialog.hide()
	for event in ["widows_ledger", "unlit_window", "sleeping_ringer", "echoing_stair"]:
		if not _stage_event(screen, event, 2) or screen.room_actions.get_child_count() < 3:
			_fail("Could not show the %s choices." % event)
			return false
		await process_frame
		if not screen.get_global_rect().encloses(screen.room_actions.get_parent().get_global_rect()):
			_fail("The %s choices should fit the minimum viewport." % event)
			return false
	screen.queue_free()
	await process_frame
	print("Act screen: Belfry offers, hidden card change, random upgrades and the relic trade passed at 900×700.")
	return true

func _exercise_kilnward_events() -> bool:
	root.size = Vector2i(900, 700)
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	if not _verify_auction_screen(screen) or not _verify_trough_screen(screen) or not _verify_press_screen(screen):
		return false
	await process_frame
	var room_bounds: Rect2 = screen.room_actions.get_parent().get_global_rect()
	if not screen.get_global_rect().encloses(room_bounds):
		_fail("The Kilnward choices should fit the minimum viewport.")
		return false
	screen.queue_free()
	await process_frame
	print("Act screen: Kilnward offers, disabled choices, exact potion and deck slots, and upgraded imprint passed at 900×700.")
	return true

func _verify_auction_screen(screen: Control) -> bool:
	if not _stage_event(screen, "copper_auction", 1):
		_fail("Could not stage the Copper Auction.")
		return false
	var buy: Button = screen.room_actions.get_child(0)
	var sell: Button = screen.room_actions.get_child(1)
	var relic_id: String = screen.run.state.offers.choices[0].reward.relic
	var relic: Dictionary = screen.relics[relic_id]
	if buy.disabled or not buy.text.contains(relic.name) or not buy.text.contains("54 gold") \
			or not buy.tooltip_text.contains(relic.description) or not sell.disabled or not sell.text.contains("upgraded"):
		_fail("The Auction must show the seeded relic and explain why an unupgraded deck cannot sell a card.")
		return false
	var gold: int = screen.run.state.gold
	buy.pressed.emit()
	if screen.run.state.gold != gold - 54 or screen.run.state.relics.back() != relic_id \
			or screen.run.journal.back().args != ["buy"] or screen.removal_dialog.visible:
		_fail("Buying at the Auction must grant the disclosed relic without opening a picker.")
		return false
	var sale_deck := [{"card": "bellHammer", "upgraded": true}, "closeShutters", {"card": "bellHammer", "upgraded": true}]
	if not _stage_event(screen, "copper_auction", 1, {"deck": sale_deck, "hp": 59}):
		return false
	gold = screen.run.state.gold
	screen.room_actions.get_child(1).pressed.emit()
	if screen.removal_choices != [0, 2] or not screen.removal_dialog.title.contains("30 gold and recover 5 HP") \
			or not screen.removal_list.get_item_text(1).contains("Deck slot 3") or not screen.removal_dialog.get_ok_button().disabled:
		_fail("The Auction must offer only upgraded cards and distinguish duplicate deck slots.")
		return false
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	if not screen.removal_preview.text.contains("Bell Hammer+") or screen.removal_dialog.get_ok_button().disabled:
		_fail("The Auction confirmation must preview the exact upgraded card.")
		return false
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	if screen.run.state.deck != sale_deck.slice(0, 2) or screen.run.state.gold != gold + 30 or screen.run.state.hp != 64 \
			or screen.run.journal.back().args != ["sell", 2]:
		_fail("Selling must remove the selected upgraded copy and grant the stated gold.")
		return false
	return true

func _verify_trough_screen(screen: Control) -> bool:
	if not _stage_event(screen, "cooling_trough", 1, {"hp": 56}):
		_fail("Could not stage the Cooling Trough.")
		return false
	if not screen.room_actions.get_child(0).disabled or not screen.room_actions.get_child(0).text.contains("potion"):
		_fail("The Trough must disable healing when the belt is empty.")
		return false
	var brace: Button = screen.room_actions.get_child(1)
	if brace.disabled or not brace.text.contains("8 HP") or not brace.text.contains("5 maximum HP"):
		_fail("The hot brace choice must state both HP consequences.")
		return false
	brace.pressed.emit()
	if screen.run.state.hp != 48 or screen.run.state.maxHp != 69 or screen.run.journal.back().args != ["bank"]:
		_fail("Accepting the hot brace must cost current HP and raise maximum HP.")
		return false
	if not _stage_event(screen, "cooling_trough", 1, {"hp": 56, "potions": ["wardglass", null, "wardglass"]}):
		return false
	var before: Dictionary = screen.run.state.duplicate(true)
	var bath: Button = screen.room_actions.get_child(0)
	if bath.disabled or not bath.text.contains("Recover 8 HP"):
		_fail("The bath must show the actual recovery before taking a potion.")
		return false
	bath.pressed.emit()
	if not screen.removal_dialog.visible or screen.removal_choices != [0, 2] \
			or screen.removal_dialog.ok_button_text != "Spend selected potion" or not screen.removal_dialog.get_ok_button().disabled:
		_fail("Spending a potion must prompt for an occupied slot and start with confirmation disabled.")
		return false
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	if not screen.removal_preview.text.contains("Slot 3 · Wardglass") \
			or not screen.removal_preview.text.contains(screen.potions.wardglass.description) \
			or not screen.removal_preview.text.contains("Recover 8 HP on confirmation"):
		_fail("The potion preview must distinguish the exact slot, its combat effect and the healing here.")
		return false
	screen.removal_dialog.canceled.emit()
	screen.removal_dialog.hide()
	if screen.run.state != before or not screen.run.journal.is_empty():
		_fail("Canceling the bath must keep all potions and HP.")
		return false
	bath.pressed.emit()
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	if screen.run.state.hp != 64 or screen.run.state.potions != ["wardglass", null, null] \
			or screen.run.journal.back().args != ["cool", 2]:
		_fail("The bath must spend the selected potion and recover only missing HP.")
		return false
	return true

func _verify_press_screen(screen: Control) -> bool:
	var upgraded := {"card": "bellHammer", "upgraded": true}
	var deck := ["closeShutters", upgraded, "siltKnot"]
	if not _stage_event(screen, "imprint_press", 1, {"deck": deck}):
		_fail("Could not stage the Imprint Press.")
		return false
	var stamp: Button = screen.room_actions.get_child(1)
	var card_id: String = screen.run.state.offers.choices[1].reward.card
	if not stamp.text.contains(screen.cards[card_id].name + "+") or not stamp.text.contains("34 gold") \
			or not stamp.tooltip_text.contains(screen._describe_card(card_id, true)):
		_fail("The Press must preview the upgraded seeded imprint and its price before a purchase.")
		return false
	var hp: int = screen.run.state.hp
	screen.room_actions.get_child(0).pressed.emit()
	if screen.removal_choices != [0, 1] or not screen.removal_dialog.title.contains("7 HP") \
			or screen.removal_dialog.ok_button_text != "Copy selected card":
		_fail("The Press must exclude the curse and disclose the copy's HP cost.")
		return false
	screen.removal_list.select(1)
	screen.removal_list.item_selected.emit(1)
	screen.removal_dialog.confirmed.emit()
	screen.removal_dialog.hide()
	if screen.run.state.deck != ["closeShutters", upgraded, "siltKnot", upgraded] or screen.run.state.hp != hp - 7 \
			or screen.run.journal.back().args != ["copy", 1]:
		_fail("The Press must preserve the selected copy's upgrade and record its exact source slot.")
		return false
	if not _stage_event(screen, "imprint_press", 1):
		return false
	card_id = screen.run.state.offers.choices[1].reward.card
	var gold: int = screen.run.state.gold
	screen.room_actions.get_child(1).pressed.emit()
	if screen.run.state.gold != gold - 34 or screen.run.state.deck.back() != {"card": card_id, "upgraded": true} \
			or screen.run.journal.back().args != ["stamp"] or screen.removal_dialog.visible:
		_fail("Buying at the Press must grant the displayed upgraded imprint without a picker.")
		return false
	return true

func _path_to_event(run: RefCounted) -> Array:
	var index := {}
	for floor in run.state.map:
		for room in floor:
			index[room.id] = room
	var paths := []
	for room in run.state.map[0]:
		paths.append([room.id])
	while not paths.is_empty():
		var path: Array = paths.pop_front()
		if index[path.back()].kind == "event":
			return path
		for next_id in index[path.back()].next:
			var next_path: Array = path.duplicate()
			next_path.append(next_id)
			paths.append(next_path)
	return []

func _exercise_live_event_save(save_path: String) -> bool:
	var live := ActRun.new(42, Content.deck_presets().pressure, 3, 0, Characters.LODESTAR_REWARDS_VERSION)
	var rules := CombatRules.new(Content.cards(live.state.version))
	var path := _path_to_event(live)
	for room_id in path:
		if not live.enter(room_id).ok:
			_fail("Could not enter the live route to a Tideworks event.")
			return false
		if live.state.phase == "event":
			break
		if live.state.phase == "combat":
			var combat: Dictionary = rules.start(live.combat_options())
			for _step in range(320):
				if combat.result != null:
					break
				if not rules.dispatch(combat, TacticalPolicy.choose(rules.view(combat))).ok:
					break
			if combat.result != "victory" or not live.finish_combat(combat).ok \
					or not live.choose_reward("skip").ok:
				_fail("The live route could not clear its opening combat.")
				return false
		elif live.state.phase == "rest":
			if not live.choose_rest("upgrade", live.state.offers.upgradable[0]).ok:
				_fail("The live route could not pass its rest site.")
				return false
		elif live.state.phase == "shop":
			if not live.shop_action("leave").ok:
				_fail("The live route could not pass its shop.")
				return false
		elif live.state.phase == "treasure":
			if not live.claim_treasure().ok:
				_fail("The live route could not claim its treasure.")
				return false
		if live.state.phase != "route" and not live.continue_route().ok:
			_fail("The live route could not advance to the event.")
			return false
	if live.state.phase != "event" or live.state.offers.get("event_id") != "silt_sieve" \
			or not Save.write(Snapshot.take(live), save_path).ok:
		_fail("Could not save the live seeded Silt Sieve before making a choice.")
		return false
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	if screen.run.state != live.state or screen.room_actions.get_child(0).disabled:
		_fail("The live pending event should resume into its actionable screen.")
		return false
	screen.room_actions.get_child(0).pressed.emit()
	var deck_index: int = screen.removal_choices[0]
	screen.removal_list.select(0)
	screen.removal_list.item_selected.emit(0)
	screen._confirm_removal()
	screen.removal_dialog.hide()
	var after: Dictionary = screen.run.state.duplicate(true)
	var journal: Array = screen.run.journal.duplicate(true)
	screen.queue_free()
	await process_frame
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	if screen.run.state != after or screen.run.journal != journal or screen.run_recovered \
			or journal.back().args != ["sift", deck_index]:
		_fail("A live event card selection should autosave and restore with its exact journal slot.")
		return false
	screen.queue_free()
	Save.remove(save_path)
	print("Act screen: live Silt Sieve route, autosave and exact event replay passed.")
	return true

# A fight saved by an older version must resume with the card values it was saved with.
func _exercise_old_cards(save_path: String) -> bool:
	const OLD := 99
	var run := ActRun.new(42, ["deepToll", "deepToll", "deepToll", "deepToll", "deepToll"], 3, 0, OLD)
	run.enter(run.legal_rooms()[0])
	if run.state.phase != "combat" or not Save.write(Snapshot.take(run), save_path).ok:
		push_error("FAIL: could not save an older fight")
		quit(1)
		return false
	var screen := ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	await process_frame
	var old_cards: Dictionary = Content.cards(OLD)
	var resumed: bool = screen.battle != null and screen.run.state.version == OLD and screen.cards == old_cards 		and screen.battle.rules.definitions == old_cards and screen.battle.card_definitions == old_cards 		and "14" in screen._describe_card("deepToll")
	screen.queue_free()
	await process_frame
	Save.remove(save_path)
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var current: bool = screen.run.state.version == ActRun.VERSION and screen.cards == Content.cards() 		and "ally" in screen._describe_card("deepToll")
	screen.run.state.erase("gifts")
	screen._enter_room(screen.run.legal_rooms()[0])
	current = current and screen.battle != null and screen.battle.card_version == ActRun.VERSION
	screen.queue_free()
	await process_frame
	Save.remove(save_path)
	if not resumed or not current:
		push_error("FAIL: card values follow the run's version. Resumed %s, new run %s" % [resumed, current])
		quit(1)
		return false
	print("Act screen: an older fight resumes with its own card values, and a new run uses current ones, passed.")
	return true

func _exercise_oaths(save_path: String, ledger_path: String) -> bool:
	var history := Ledger.fresh()
	history.highest_oath = Campaign.EMPTY_PURSE
	var victory := {"result": "victory", "actCount": 3, "act": 2, "difficulty": Campaign.EMPTY_PURSE,
		"seed": 47, "roomsCleared": 24, "hp": 21, "gold": 70}
	history = Ledger.record(history, "archived-empty-purse", victory, "2026-12-05")
	history.highest_oath = Campaign.EMPTY_PURSE
	if not Save.write(history, ledger_path).ok:
		_fail("Could not prepare the old capped oath ledger.")
		return false
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ledger_path
	root.add_child(screen)
	await process_frame
	if screen.oath_picker.item_count != Campaign.OATHS.size() or screen.oath_picker.is_item_disabled(4) \
			or not screen.oath_picker.is_item_disabled(5) or screen.ledger.history != history.history:
		_fail("A recorded Empty purse victory should unlock only Short belt and retain history.")
		return false
	screen.oath_picker.select(4)
	screen.oath_picker.item_selected.emit(4)
	if not screen.oath_note.text.begins_with("Next run 4 · Short belt · Win to unlock Thin offerings") \
			or not screen.oath_note.tooltip_text.contains("24 less gold"):
		_fail("The picker should explain the queued setting and its cumulative rules.")
		return false
	screen.new_run_button.pressed.emit()
	await process_frame
	if screen.run.state.difficulty != 4 or screen.potion_button.text != "Potions 0/2" \
			or not screen.oath_note.text.contains("Run oath"):
		_fail("Starting Short belt should show two potion slots and the active oath.")
		return false
	screen.run.state.erase("gifts")
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var reopened := Save.read(save_path, Snapshot.restore)
	if screen.battle == null or screen.battle.combat.potions.size() != 2 or not reopened.ok \
			or reopened.combat != screen.battle.combat or reopened.run.state != screen.run.state:
		_fail("Short belt must reach native combat and restore the two-slot fight exactly.")
		return false
	Save.remove(save_path)
	Save.remove(ledger_path)
	screen.queue_free()
	print("Act screen: archived oath unlock, cumulative note, two-slot belt and active reload passed.")
	return true

func _exercise_glasswright(save_path: String) -> bool:
	var screen = ActScene.instantiate()
	screen.run_version = 141
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var character_index: int = Characters.IDS.find(Characters.GLASSWRIGHT)
	screen.character_picker.select(character_index)
	screen.character_picker.item_selected.emit(character_index)
	if screen.run.character_id() != Characters.GLASSWRIGHT or screen.run.state.hp != Characters.starting_max_hp(Characters.GLASSWRIGHT, screen.run.state.version):
		_fail("Selecting the Glasswright at the map should prepare the character and the starter HP.")
		return false
	screen.run.state.erase("gifts")
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	if battle == null or battle.stage.hero.name != "Glasswright" or not battle.heat_label.visible \
			or battle.heat_label.text != "HEAT  2 / 10":
		_fail("The selected character should use its 3D rig and display the opening Heat.")
		return false
	for card in battle.rules.view(battle.combat).hand:
		if card.card == "blowpipe":
			battle._on_card_pressed(card.uid)
			battle._on_enemy_pressed(0)
			break
	if battle.heat_label.text != "HEAT  3 / 10":
		_fail("An accepted Glasswright attack should refresh the Heat HUD.")
		return false
	# The Fuse button merges two picked cards into one.
	var hand_size: int = battle.combat.piles.hand.size()
	battle._on_fuse_pressed()
	for card in battle.rules.view(battle.combat).hand.slice(0, 2):
		battle._on_card_pressed(card.uid)
	if battle.combat.crucible.fused != 1 or battle.combat.piles.hand.size() != hand_size - 1 \
			or not battle.fuse_button.disabled:
		_fail("The Fuse button should fuse two picked cards once per fight.")
		return false
	var expected: Dictionary = battle.combat.duplicate(true)
	screen.queue_free()
	await process_frame
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	battle = screen.battle
	if battle == null or battle.combat != expected or battle.stage.hero.name != "Glasswright" \
			or battle.heat_label.text != "HEAT  3 / 10" or screen.character_picker.selected != character_index:
		_fail("Resume should recover the Glasswright's current Heat, 3D rig and selected profile.")
		return false
	for _turn in range(18):
		if battle.combat.result != null:
			break
		battle._end_turn()
	await create_timer(0.70).timeout
	if battle.combat.result != "defeat" or not battle.stage.home[battle.stage.hero].dead:
		_fail("The Glasswright's defeat must reach the selected model's death pose.")
		return false
	Save.remove(save_path)
	print("Act screen: Glasswright selection, 3D defeat, Heat display, and exact active recovery passed.")
	screen.queue_free()
	return true

func _exercise_history_retry(save_path: String) -> bool:
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	# The save itself is a file, so a ledger beneath it cannot be written.
	screen.ledger_path = save_path + "/ledger.dat"
	root.add_child(screen)
	await process_frame
	screen.run.state.erase("gifts")
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	for turn in range(16):
		if battle.combat.result != null:
			break
		battle._end_turn()
	if battle.combat.result != "defeat":
		_fail("Ending every turn should produce a terminal defeat for the history test.")
		return false
	battle.leave_battle.pressed.emit()
	screen.queue_free()
	await process_frame
	screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = save_path + "/ledger.dat"
	root.add_child(screen)
	await process_frame
	if screen.run.state.result != "defeat" or not screen.room_message.text.begins_with("Run history could not be saved"):
		_fail("Reopening a completed run should retain a failed ledger write message.")
		return false
	screen.new_run_button.pressed.emit()
	if screen.run.state.result != "defeat":
		_fail("A new run must leave the previous result available until it is recorded.")
		return false
	screen.ledger_path = save_path + ".ledger"
	screen.new_run_button.pressed.emit()
	var recorded := Save.read(screen.ledger_path, Ledger.restore)
	if screen.run.state.result != null or not recorded.ok or recorded.snapshot.attempts != 1:
		_fail("Retrying a completed result should write one history entry and allow a fresh run.")
		return false
	Save.remove(screen.ledger_path)
	Save.remove(save_path)
	print("Act screen: terminal result and history error retained until a successful retry.")
	return true

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
