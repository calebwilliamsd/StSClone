extends SceneTree

const ActScene = preload("res://scenes/act_screen.tscn")

func _initialize() -> void:
	call_deferred("_exercise_screen")

func _exercise_screen() -> void:
	var screen = ActScene.instantiate()
	root.add_child(screen)
	await process_frame
	var first: String = screen.run.legal_rooms()[0]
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
	screen.room_actions.get_child(0).pressed.emit()
	await process_frame
	if screen.run.state.phase != "route" or screen.run.legal_rooms().is_empty():
		_fail("Returning from rewards should unlock the next route floor.")
		return
	print("Act screen: route tile, native battle, Continue, card reward, and next floor passed.")
	quit()

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
