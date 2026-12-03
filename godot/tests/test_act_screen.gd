extends SceneTree

const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")

func _initialize() -> void:
	call_deferred("_exercise_screen")

func _exercise_screen() -> void:
	var screen = ActScene.instantiate()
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
	root.add_child(screen)
	await process_frame
	var first: String = screen.run.legal_rooms()[2]
	var tile: Button = screen.route_tiles[first]
	if tile.disabled:
		_fail("The first room tile should be selectable.")
		return
	tile.pressed.emit()
	await process_frame
	var battle = screen.battle
	if battle == null or screen.map_layout.visible:
		_fail("Selecting a route tile should open its combat scene.")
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

	for step in range(120):
		var visible: Dictionary = battle.rules.view(battle.combat)
		if visible.result != null:
			break
		var action := {"type": "end"}
		var target := 0
		for enemy in visible.enemies:
			if enemy.hp > 0:
				break
			target += 1
		for card in visible.hand:
			if card.get("unplayable", false) or card.cost > visible.energy:
				continue
			action = {"type": "play", "uid": card.uid, "target": target}
			if card.type == "attack":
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
	print("Act screen: route tile, exact battle and ledger recovery, safe rewrite, reward, and next floor passed.")
	quit()

func _exercise_history_retry(save_path: String) -> bool:
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	# The save itself is a file, so a ledger beneath it cannot be written.
	screen.ledger_path = save_path + "/ledger.dat"
	root.add_child(screen)
	await process_frame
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
