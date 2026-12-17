extends SceneTree
# Every room screen must settle and stay inside the window at any size. A room
# once wrapped and unwrapped forever at certain heights and crashed the game.

const ActScene = preload("res://scenes/act_screen.tscn")

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	screen.save_path = ""
	screen.ledger_path = ""
	screen.tutorial_hint_enabled = false
	root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	await process_frame
	screen._new_run()
	var state: Dictionary = screen.run.state
	state.gold = 320
	state.hp = 41
	state.relics.append_array(screen.relics.keys().slice(0, 14))
	var checked := 0
	for kind in ["rest", "shop", "event", "treasure", "reward", "boss_reward", "dead"]:
		_stage(screen, kind)
		for width in [960, 1152, 1440, 1920]:
			for height in range(600, 1200, 23):
				screen.size = Vector2(width, height)
				await process_frame
				await process_frame
				checked += 1
				var area: Rect2 = screen.detail.get_global_rect()
				if not Rect2(Vector2.ZERO, screen.size).grow(1.0).encloses(area):
					failures += 1
					push_error("FAIL: %s leaves the window at %dx%d: %s" % [kind, width, height, area])
	print("Room layout: %d layouts checked, %d failed" % [checked, failures])
	quit(1 if failures else 0)

func _stage(screen, kind: String) -> void:
	var state: Dictionary = screen.run.state
	state.result = null
	state.phase = kind
	if kind == "reward":
		state.roomKind = "elite"
		state.offers = {"gold_gained": 28, "relic_gained": state.relics[2], "cards": screen.run._reward_cards(true), "potion": screen.potions.keys()[5]}
	elif kind == "boss_reward":
		state.offers = {"heal": 20, "relic": state.relics[1], "bargain": state.relics[3]}
	elif kind == "dead":
		state.result = "defeat"
	else:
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
				return
	screen._render()
