extends SceneTree
## Drives the vertical slice with real mouse events chosen by the tactical
## policy: hover, drag, aim and release, so a movie capture shows the slice
## as a player would see it. Record with:
##   Godot --path godot --resolution 1440x900 --fixed-fps 60 --write-movie out.avi --script res://tests/slice_showcase.gd

const Scene = preload("res://scenes/vertical_slice.tscn")
const TacticalPolicy = preload("res://tests/tactical_policy.gd")

var screen

func _initialize() -> void:
	screen = Scene.instantiate()
	root.add_child(screen)
	await _until(func(): return screen.phase == "player")
	await _seconds(1.2)
	var guard := 0
	while screen.phase == "player" and guard < 200:
		guard += 1
		var action: Dictionary = TacticalPolicy.choose(screen.view)
		match action.type:
			"play":
				await _drag_card(action.uid, action.get("target"))
			"potion":
				await _move_to(screen.potion_buttons[action.slot].get_global_rect().get_center(), 0.4)
				screen.use_potion(action.slot)
				await _seconds(0.8)
			_:
				await _move_to(screen.end_button.get_global_rect().get_center(), 0.5)
				await _seconds(0.3)
				screen.end_turn()
		await _until(func(): return screen.phase in ["player", "over"])
		await _seconds(0.35)
		while screen.clock < screen.settled_at:
			await process_frame
	await _seconds(5.0)
	if screen.screen_overlay.visible:
		await _move_to(screen.size * Vector2(0.5, 0.5), 0.8)
		await _seconds(2.0)
	print("Slice showcase ended: %s on turn %d with %d HP" % [screen.combat.result, screen.view.turn, screen.view.player.hp])
	quit()

func _seconds(value: float) -> void:
	var frames := int(value * 60.0)
	for i in range(frames):
		await process_frame

func _until(condition: Callable) -> void:
	var guard := 0
	while not condition.call() and guard < 3600:
		await process_frame
		guard += 1

func _motion(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	screen._gui_input(event)

func _button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	screen._gui_input(event)

func _move_to(point: Vector2, duration: float) -> void:
	var start: Vector2 = screen.mouse
	var frames := maxi(1, int(duration * 60.0))
	for i in range(1, frames + 1):
		var t := float(i) / frames
		t = t * t * (3.0 - 2.0 * t)
		_motion(start.lerp(point, t))
		await process_frame

func _drag_card(uid: int, target: Variant) -> void:
	if not screen.cards.has(uid):
		return
	var rest: Vector2 = screen._fan_slot(screen.hand_order.find(uid), screen.hand_order.size()).position
	await _move_to(rest + Vector2(0, -20), 0.35)
	await _seconds(0.45)
	var grab: Vector2 = screen.mouse
	_button(grab, true)
	var destination: Vector2 = screen.size * Vector2(0.5, 0.42)
	if target != null:
		var anchor: Dictionary = screen.stage.actor_anchor(target)
		destination = anchor.foot.lerp(anchor.head, 0.5)
	await _move_to(destination, 0.55)
	await _seconds(0.25)
	_button(destination, false)
	await _seconds(0.5)
