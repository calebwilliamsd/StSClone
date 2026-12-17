extends SceneTree

# The long climb on the real screen: the gift before the first room, a map taller than the window,
# relic choices, boss cards, merchants with several relics, and a save that resumes after the gift.
const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")
const Characters = preload("res://scripts/characters.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _screen(path := ""):
	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	screen.save_path = path
	screen.ledger_path = ""
	root.add_child(screen)
	return screen

func _choice(screen, words: String) -> Button:
	for child in screen.room_actions.get_children():
		if child is Button and child.accessibility_name.begins_with(words):
			return child
	return null

func _run() -> void:
	var path := "user://test-long-climb-%d.dat" % Time.get_ticks_usec()
	var screen = _screen(path)
	await process_frame
	var board = screen.route_board
	_check("a full-size window shows the whole act at once", board.reach == 0.0)
	board.size = Vector2(1000, 560)
	_check("the map shows sixteen floors", screen.run.state.map.size() == 16 and screen.route_tiles.has("f15-l2"))
	_check("the view starts at the first floor of an act taller than the window", board.reach > 0.0 and board.pan == 0.0
		and board.centers[screen.run.legal_rooms()[0]].y < board.size.y)
	board.still = true
	board.slide_to(99999.0)
	_check("the boss comes into view at the top", board.pan == board.reach and board.centers["f15-l2"].y > 0.0)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	board._gui_input(wheel)
	_check("the wheel moves down the act", board.pan < board.reach)

	var first: String = screen.run.legal_rooms()[0]
	screen.route_tiles[first].pressed.emit()
	_check("the first room waits for the gift", screen.battle == null and screen.gift_room == first
		and not screen.route_guide.visible and not screen.setup.visible and screen.phase_heading.text == "A gift at the gate")
	_check("every gift has a button", screen.run.state.gifts.all(func(gift): return _choice(screen, gift.label) != null))
	var gift: Dictionary = screen.run.state.gifts[0]
	_choice(screen, gift.label).pressed.emit()
	if screen.battle == null:
		# A gift that changed cards at random names them first.
		_check("a random gift says what it did", screen.gift_taken and screen.room_description.text.length() > 3)
		_choice(screen, "Begin the climb").pressed.emit()
	await process_frame
	_check("the chosen room follows the gift", screen.battle != null and screen.run.state.current == first
		and screen.run.journal[0] == {"kind": "gift", "args": [gift.id]})
	var expected: Dictionary = screen.run.state.duplicate(true)
	screen.queue_free()
	await process_frame
	screen = _screen(path)
	await process_frame
	_check("the gift and the fight resume from the save", screen.run.state == expected and screen.battle != null)
	screen.queue_free()
	await process_frame
	Save.remove(path)

	screen = _screen()
	await process_frame
	var run = screen.run
	run.state.erase("gifts")
	run.state.current = first
	run.state.roomKind = "elite"
	run.state.phase = "reward"
	run.state.offers = run._climb_cards(true).merged({"gold_gained": 30, "relic_gained": null, "potion": null,
		"relics": ["plumbLine", "spiteNail"]})
	screen._render()
	_check("an elite shows both relics and warns before leaving them", _choice(screen, "Take Plumb Line") != null
		and _choice(screen, "Take Spite Nail") != null and _choice(screen, "Leave the relics") != null)
	_choice(screen, "Take Spite Nail").pressed.emit()
	_check("one relic is taken and the cards stay open", run.state.relics.back() == "spiteNail" and run.state.phase == "reward"
		and _choice(screen, "Take Plumb Line") == null and _choice(screen, "Return to route") != null)

	run.state.phase = "treasure"
	run.state.offers = {"relics": ["plumbLine", "tideTable"], "relic": null, "gold_if_no_relic": 45}
	screen._render()
	var gold: int = run.state.gold
	_choice(screen, "Take 45 gold instead").pressed.emit()
	_check("the strongbox can pay gold instead", run.state.gold == gold + 45 and run.state.phase == "room_done")

	run.state.phase = "shop"
	run.state.gold = 1000
	run.state.offers = run._climb_shop(run._rooms[first])
	screen._render()
	var ware: Dictionary = run.state.offers.relics[2]
	_choice(screen, screen.relics[ware.id].name).pressed.emit()
	_check("the third relic at a merchant can be bought", ware.id in run.state.relics and run.state.gold == 1000 - ware.price)

	run.state.phase = "boss_reward"
	run.state.offers = {"heal": 0, "relic": "plumbLine", "cards": run._boss_cards()}
	screen._render()
	var card: String = run.state.offers.cards[1]
	_check("a beaten boss shows its rare cards first", screen.phase_heading.text == "What the fallen knew" and _choice(screen, "Take none") != null)
	screen._choose(run.choose_boss_reward.bind("card:" + card))
	_check("the passage follows the card", run.state.deck.back() == card and screen.phase_heading.text == "The passage opens"
		and "75 gold" in screen.room_description.text)
	screen.free()
	print("%d long climb screen checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)
