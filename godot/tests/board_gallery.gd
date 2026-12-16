extends SceneTree
# Saves pictures of a character's board piece (the Bell, Crucible, Orrery or Chrysalis) in a real fight.
# It needs a window, so do not run it headless. On a machine without a screen use xvfb-run:
#   xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --resolution 1440x900 \
#     --script res://tests/board_gallery.gd -- --piece=bell --out=DIR
# The steps for each piece are in tests/board_scenarios/<piece>.gd: a script with
# func run(gallery, lab) that starts a fight with gallery.start(lab, setup), plays
# commands with lab._commit(...), waits with await gallery.wait(seconds) and saves
# pictures with gallery.shoot(lab, name). Each picture is saved twice: the whole
# window as <name>.png and the hero panel, doubled in size, as <name>-panel.png.

const LabScene = preload("res://scenes/combat_lab.tscn")

var out := ""

func _initialize() -> void:
	call_deferred("_run")

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw

## Starts a fight from a rules.start setup, the way the lab's Restart fight does.
func start(lab, setup: Dictionary) -> void:
	lab.combat = lab.rules.start(setup)
	lab.stage.set_encounter(lab.combat.encounter, lab.combat.enemies, true, setup.get("character", "bellkeeper"))
	lab.stage.enter_fight()
	lab._render()
	await wait(0.8)

func shoot(lab, name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var panel: Control = lab.hero_panel
	if panel.visible:
		var area := Rect2i(Vector2i(panel.global_position) - Vector2i(8, 8), Vector2i(panel.size) + Vector2i(16, 16))
		area = area.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		var crop := image.get_region(area)
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
		crop.save_png(out.path_join(name + "-panel.png"))

func _run() -> void:
	var piece := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument.begins_with("--piece="):
			piece = argument.trim_prefix("--piece=")
	var path := "res://tests/board_scenarios/%s.gd" % piece
	if out.is_empty() or not ResourceLoader.exists(path):
		push_error("Give --out=DIR and --piece=NAME with a script at " + path)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var lab = LabScene.instantiate()
	root.add_child(lab)
	await process_frame
	var steps: Script = load(path)
	if steps == null or not steps.can_instantiate():
		push_error("Could not load " + path)
		quit(1)
		return
	await steps.new().run(self, lab)
	quit()
