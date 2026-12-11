extends SceneTree

# Walks through the eight Mute Belfry events, taking one choice at each.
const ActScene = preload("res://scenes/act_screen.tscn")
const Run = preload("res://scripts/act_run.gd")
const DECK := ["bellHammer", "closeShutters", "hookAndBrace", "siltKnot", {"card": "wedgeStrike", "upgraded": true}, "hairlineTap", "shoreUp"]
# Event, choice, and the deck, potion or relic slot it uses.
const VISITS := [["broken_choir", "rehearse", 3], ["cracked_mould", "pour", -1], ["widows_ledger", "settle", 0],
	["unlit_window", "candle", -1], ["silver_vestments", "pour_out", 1], ["sleeping_ringer", "keep_watch", -1],
	["quiet_reliquary", "exchange", 1], ["echoing_stair", "listen", -1]]

func _initialize() -> void:
	call_deferred("_play")

func _staged(event_id: String) -> RefCounted:
	for seed in range(200):
		var run := Run.new(seed)
		run.state.act = 2
		run._open_act()
		run.state.merge({"hp": 38, "gold": 70, "deck": DECK.duplicate(true), "relics": ["copperLatch", "harborBell"],
			"potions": [null, "wardglass", null]}, true)
		for floor in run.state.map:
			for node in floor:
				var room: Dictionary = run._rooms[node.id]
				if node.kind != "event" or room.floor == 0 or run._event_offers(room).get("event_id") != event_id:
					continue
				var parent: Dictionary = run.state.map[room.floor - 1].filter(func(entry): return node.id in entry.next)[0]
				run.state.current = parent.id
				run.state.visited = [parent.id]
				if run.enter(node.id).ok:
					return run
	return null

func _play() -> void:
	var screen := ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var taken := 0
	for visit in VISITS:
		var run := _staged(visit[0])
		if run == null:
			push_error("Could not stage " + visit[0])
			continue
		screen.run = run
		screen._render()
		await create_timer(2.2).timeout
		var ids: Array = run.state.offers.choices.map(func(choice): return choice.id)
		screen.room_actions.get_child(ids.find(visit[1])).pressed.emit()
		if visit[2] >= 0:
			var row: int = screen.removal_choices.find(visit[2])
			screen.removal_list.select(row)
			screen.removal_list.item_selected.emit(row)
			await create_timer(1.8).timeout
			screen.removal_dialog.confirmed.emit()
			screen.removal_dialog.hide()
		if run.state.phase == "room_done":
			taken += 1
		await create_timer(1.4).timeout
	print("Belfry events shown: %d of %d" % [taken, VISITS.size()])
	quit(0 if taken == VISITS.size() else 1)
