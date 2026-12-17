extends SceneTree
# Saves a picture of every menu and room screen for looking at interface changes. It needs a window.
# --scale saves that interface size in the profile it runs in, so use a separate APPDATA folder.
# Usage: godot --path . --script res://tests/ui_gallery.gd -- --out=DIR [--only=shop,rest] [--hero=N] [--scale=1.5]

const ActScene = preload("res://scenes/act_screen.tscn")
const Settings = preload("res://scripts/game_settings.gd")
const TitleScene = preload("res://scenes/title_screen.tscn")

var out := ""
var only: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
	await RenderingServer.frame_post_draw

func _wanted(name: String) -> bool:
	return only.is_empty() or name in only

func _save(name: String) -> void:
	await _wait(0.6)
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _enter(screen, kind: String) -> void:
	# Stands just below a room of the wanted kind, then walks in.
	for floor in screen.run.state.map:
		for room in floor:
			if room.kind == kind:
				if floor == screen.run.state.map[0]:
					continue
				for below in screen.run.state.map:
					for from in below:
						if room.id in from.get("next", []):
							screen.run.state.current = from.id
				screen.run.state.phase = "route"
				screen.run.state.erase("gifts")
				screen._enter_room(room.id)
				return

func _run() -> void:
	var hero := 0
	var scale := 0.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
		elif argument.begins_with("--hero="):
			hero = int(argument.trim_prefix("--hero="))
		elif argument.begins_with("--scale="):
			scale = float(argument.trim_prefix("--scale="))
	DirAccess.make_dir_recursive_absolute(out)
	# Keep the size asked for with --resolution instead of the saved window size.
	Settings.display_applied = true
	if scale > 0.0:
		var settings := Settings.load_from(Settings.DEFAULT_PATH)
		settings.ui_scale = scale
		Settings.save_to(settings, Settings.DEFAULT_PATH)
	if _wanted("title"):
		var title = TitleScene.instantiate()
		root.add_child(title)
		await _save("title")
		if _wanted("library"):
			title.library.open()
			await _save("library")
			title.library.open(1)
			await _save("library_relics")
			title.library.hide()
			title.how_to_play.open()
			await _save("guide")
		title.free()
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	screen.tutorial_hint_enabled = false
	root.add_child(screen)
	await process_frame
	screen.character_picker.select(hero)
	screen._new_run()
	var state: Dictionary = screen.run.state
	if _wanted("map"):
		await _save("map")
		screen.route_board.slide_to(9999.0, false)
		await _save("map_top")
	if _wanted("gift"):
		screen._enter_room(screen.run.legal_rooms()[0])
		await _save("gift")
		screen.gift_room = ""
		screen._render()
	state.gold = 320
	state.hp = 41
	var relic_ids: Array = screen.relics.keys()
	state.relics.append_array([relic_ids[4], relic_ids[30], relic_ids[90], relic_ids[150]])
	var potion_ids: Array = screen.potions.keys()
	state.potions[0] = potion_ids[3]
	for kind in ["rest", "shop", "event", "treasure"]:
		if _wanted(kind):
			_enter(screen, kind)
			await _save(kind)
	if _wanted("reward"):
		state.phase = "reward"
		state.roomKind = "elite"
		screen.run.state.act = 2
		state.offers = screen.run._climb_cards(true).merged({"gold_gained": 28, "relic_gained": null,
			"relics": [relic_ids[12], relic_ids[60]], "potion": potion_ids[5]})
		screen.run.state.act = 0
		screen._render()
		await _save("reward")
	if _wanted("boss_reward"):
		state.phase = "boss_reward"
		state.offers = {"heal": 20, "relic": relic_ids[20], "bargain": relic_ids[40]}
		screen._render()
		await _save("boss_reward")
		state.offers["cards"] = screen.run._boss_cards()
		screen._render()
		await _save("boss_cards")
	if _wanted("dead"):
		state.phase = "dead"
		state.result = "defeat"
		screen._render()
		await _save("dead")
		state.result = null
		state.phase = "route"
		screen._render()
	for dialog in [["deck", screen._show_deck], ["potions", screen._show_potions], ["records", screen._show_history],
			["settings", screen.settings_dialog.open]]:
		if _wanted(dialog[0]):
			dialog[1].call()
			await _save(dialog[0])
			for child in screen.get_children():
				if child is Window:
					child.hide()
			screen.browser.close()
	if _wanted("removal"):
		_enter(screen, "shop")
		screen._show_removal()
		await _save("removal")
		screen.removal_dialog.hide()
	if _wanted("pause"):
		screen.pause_menu.open()
		await _save("pause")
		screen.pause_menu.close()
	if _wanted("fight"):
		_enter(screen, "fight")
		await _wait(1.2)
		await _save("fight")
	quit()
