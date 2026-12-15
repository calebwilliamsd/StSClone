extends SceneTree
# Saves pictures of fights and the route map for looking at art changes. It needs a window, so do not run it headless.
# Usage: godot --path . --script res://tests/visual_gallery.gd -- --out=DIR [--only=carillon,rookery] [--map] [--full] [--strike] [--hero=N]
# --small with --map uses the smallest window.
# --full saves the whole window, not only the 3D stage. --strike also saves frames of a hero attack and an enemy turn.
# --hero picks the lab deck by number, which sets the character.

const LabScene = preload("res://scenes/combat_lab.tscn")
const ActScene = preload("res://scenes/act_screen.tscn")

var out := ""

func _initialize() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

func _save(image: Image, name: String) -> void:
	image.save_png(out.path_join(name + ".png"))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = []
	var hero := 2
	for argument in args:
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
		elif argument.begins_with("--hero="):
			hero = int(argument.trim_prefix("--hero="))
	if out.is_empty():
		push_error("Give a folder with --out=DIR")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	if "--map" in args:
		await _map()
		quit()
		return
	var lab = LabScene.instantiate()
	root.add_child(lab)
	await process_frame
	for id in lab.ENCOUNTER_KEYS:
		if not only.is_empty() and id not in only:
			continue
		lab.encounter_picker.select(lab.ENCOUNTER_KEYS.find(id))
		lab.deck_picker.select(hero)
		lab._start_fight()
		await _wait(0.7)
		var shot: Viewport = root if "--full" in args else lab.stage.viewport
		_save(shot.get_texture().get_image(), "%s-h%d" % [id, hero])
		if "--strike" in args:
			var view: Dictionary = lab.rules.view(lab.combat)
			for card in view.hand:
				if card.type == "attack" and card.cost <= view.energy:
					lab._commit({"type": "play", "uid": card.uid, "target": 0})
					break
			for frame in range(8):
				await _wait(0.09)
				_save(shot.get_texture().get_image(), "%s-h%d-strike%d" % [id, hero, frame])
			await _wait(1.2)
			lab._end_turn()
			for frame in range(10):
				await _wait(0.12)
				_save(shot.get_texture().get_image(), "%s-h%d-turn%d" % [id, hero, frame])
			await _wait(2.0)
	quit()

func _map() -> void:
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	root.add_child(screen)
	if "--small" in OS.get_cmdline_user_args():
		root.size = Vector2i(900, 700)
	await _wait(0.8)
	_save(root.get_texture().get_image(), "map-start")
	for act in range(3):
		screen.run.state.act = act
		screen.run._open_act()
		screen._render()
		await _wait(0.5)
		_save(root.get_texture().get_image(), "map-act%d" % act)
		screen.route_board._hover("f3-l1")
		await _wait(0.3)
		_save(root.get_texture().get_image(), "map-act%d-hover" % act)
		for step in range(4):
			var rooms: Array = screen.run.legal_rooms()
			if rooms.is_empty():
				break
			screen.run.state.current = rooms[step % rooms.size()]
			screen.run.state.visited.append(screen.run.state.current)
			screen.run.state.phase = "route"
		screen._render()
		await _wait(0.9)
		_save(root.get_texture().get_image(), "map-act%d-walked" % act)
