extends SceneTree
## Plays the vertical slice fight through its own screen with the tactical
## policy, over several seeds, and checks that what the screen shows matches
## the rules after every command. Run headless with -- --instant, or windowed
## without it to exercise the timed presentation.

const Scene = preload("res://scenes/vertical_slice.tscn")
const TacticalPolicy = preload("res://tests/tactical_policy.gd")

var checks := 0
var failures := 0
var results := {}

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds: Array = [7, 8, 9, 10, 11, 12] if "--instant" in args else [10]
	for seed_value in seeds:
		await _play(seed_value)
	if not "--instant" in args:
		await _quick_end_turn()
	print("Slice checks: %d total, %d failed" % [checks, failures])
	print("Slice results: ", results)
	quit(1 if failures > 0 else 0)

func _settle(screen) -> void:
	for i in range(4):
		await process_frame
	var guard := 0
	while screen.phase not in ["player", "over"] and guard < 2400:
		await process_frame
		guard += 1

func _play(seed_value: int) -> void:
	var screen = Scene.instantiate()
	screen.seed_value = seed_value
	root.add_child(screen)
	await _settle(screen)
	var commands := 0
	while screen.phase == "player" and commands < 400:
		var view: Dictionary = screen.view
		_check("hand nodes match the rules hand (seed %d, command %d)" % [seed_value, commands],
			screen.hand_order == view.hand.map(func(item): return item.uid))
		_check("player HP shown matches (seed %d)" % seed_value, screen.shown_actors[-1].hp == view.player.hp)
		_check("boss HP shown matches (seed %d)" % seed_value, screen.shown_actors[0].hp == view.enemies[0].hp)
		_check("energy orb matches (seed %d)" % seed_value, screen.orb_label.text == "%d/3" % view.energy)
		_check("draw pile count matches (seed %d)" % seed_value, screen.draw_count.text == str(view.counts.draw))
		var action: Dictionary = TacticalPolicy.choose(view)
		match action.type:
			"play":
				var accepted: bool = screen.play_card(action.uid, action.get("target"))
				_check("policy play accepted (seed %d)" % seed_value, accepted)
			"potion":
				_check("policy potion accepted (seed %d)" % seed_value, screen.use_potion(action.slot))
			_:
				screen.end_turn()
		commands += 1
		await _settle(screen)
		while screen.clock < screen.settled_at:
			await process_frame
	_check("fight finished (seed %d)" % seed_value, screen.phase == "over")
	_check("rules agree the fight ended (seed %d)" % seed_value, screen.combat.result in ["victory", "defeat"])
	var deadline := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline and not screen.screen_overlay.visible:
		await process_frame
	_check("end screen shown (seed %d)" % seed_value, screen.screen_overlay.visible)
	results[seed_value] = "%s turn %d hp %d" % [screen.combat.result, screen.view.turn, screen.view.player.hp]
	screen.queue_free()
	await process_frame

## Ends the turn right after an attack, before its hits land, and checks the
## shown HP never drops below what the rules settle on.
func _quick_end_turn() -> void:
	var screen = Scene.instantiate()
	screen.seed_value = 9
	root.add_child(screen)
	await _settle(screen)
	var attack = null
	for item in screen.view.hand:
		if item.type == "attack" and item.cost <= screen.view.energy:
			attack = item
			break
	_check("quick end turn: an attack is in hand", attack != null)
	if attack != null:
		screen.play_card(attack.uid, 0)
		await process_frame
		screen.end_turn()
		var lowest_boss := 9999
		var lowest_hero := 9999
		while screen.phase not in ["player", "over"] or screen.clock < screen.settled_at:
			lowest_boss = mini(lowest_boss, screen.shown_actors[0].hp)
			lowest_hero = mini(lowest_hero, screen.shown_actors[-1].hp)
			await process_frame
		_check("quick end turn: boss HP never shown below the result", lowest_boss >= screen.view.enemies[0].hp)
		_check("quick end turn: hero HP never shown below the result", lowest_hero >= screen.view.player.hp)
		_check("quick end turn: HUD settles on the rules", screen.shown_actors[0].hp == screen.view.enemies[0].hp)
	screen.queue_free()
	await process_frame
	_check("time scale restored after leaving the slice", is_equal_approx(Engine.time_scale, 1.0))
