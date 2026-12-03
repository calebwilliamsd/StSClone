extends SceneTree

const Scene = preload("res://scenes/combat_lab.tscn")
const Content = preload("res://scripts/game_content.gd")
# This is a reproducible sequence of player commands from the Iron Ward boss trial.
const TURNS := [
	["Backwash", "Tear the Clapper", "Hook and Brace", "Copper Splinter", "Copper Splinter", "Copper Splinter"],
	["Quiet the Room", "Rivercoat"],
	["Molten Gasket", "Hanging Weight", "Copper Splinter"],
	["Backwash", "Tear the Clapper", "Soot Filter", "Copper Splinter", "Copper Splinter", "Copper Splinter"],
	["Backwash", "Wedge Strike", "Hook and Brace"],
	["Quiet the Room", "Castoff Mantle", "Tear the Clapper", "Copper Splinter", "Copper Splinter",
		"Copper Splinter", "Spark Vial", "Wedge Strike", "Bell Hammer"],
	["Hanging Weight"]
]

var screen
var instant := false

func _initialize() -> void:
	instant = "--instant" in OS.get_cmdline_user_args()
	call_deferred("_play_showcase")

func _play_showcase() -> void:
	screen = Scene.instantiate()
	screen.prepare_encounter({
		"seed": 42, "encounter": "carillon", "deck": Content.deck_presets().bulwark,
		"relics": ["copperLatch", "kettlePlate"], "potions": ["sparkVial"]
	})
	root.add_child(screen)
	await process_frame
	if screen.stage == null:
		push_error("3D combat stage failed to initialize.")
		quit(1)
		return
	await _beat(1.15)
	for turn in TURNS:
		for card_name in turn:
			if not await _play_named(card_name):
				push_error("Showcase command unavailable: " + card_name)
				quit(1)
				return
			await _beat(0.46)
		if screen.combat.result != null:
			break
		screen._end_turn()
		await _beat(0.72)
	# Wait for the last presentation beat even when player commands run instantly.
	await create_timer(0.45 if instant else 1.5).timeout
	if screen.combat.result != "victory" or not screen.stage.home[screen.stage.opponents[0]].dead:
		push_error("Showcase did not reach the Carillon's defeat animation.")
		quit(1)
		return
	print("3D showcase ended in victory on turn ", screen.combat.turn, " with ", screen.combat.player.hp, " HP.")
	quit()

func _play_named(card_name: String) -> bool:
	var commands_before: int = screen.combat.commands.size()
	if card_name == "Spark Vial":
		screen._on_potion_pressed(0)
	else:
		for card in screen.rules.view(screen.combat).hand:
			if card.name != card_name:
				continue
			screen._on_card_pressed(card.uid)
			if card.target:
				await _beat(0.17)
				screen._on_enemy_pressed(0)
			break
	return screen.combat.commands.size() == commands_before + 1

func _beat(seconds: float) -> void:
	if instant:
		await process_frame
	else:
		await create_timer(seconds).timeout
