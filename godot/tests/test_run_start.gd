extends SceneTree

# Starting runs and answering events through the real screen: every climb gets its own seed,
# and every event choice that asks for a card, potion or relic opens its window.
const ActScene = preload("res://scenes/act_screen.tscn")
const ActRun = preload("res://scripts/act_run.gd")
const CampaignEvents = preload("res://scripts/campaign_events.gd")
const Save = preload("res://scripts/run_save.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _screen():
	var screen = ActScene.instantiate()
	screen.save_path = ""
	screen.ledger_path = ""
	root.add_child(screen)
	return screen

func _run() -> void:
	var seeds := {}
	var screen
	for _index in range(4):
		screen = _screen()
		await process_frame
		seeds[screen.run.state.seed] = true
		screen.free()
	_check("four new runs use four different seeds", seeds.size() == 4)

	screen = _screen()
	await process_frame
	screen.seed_input.text = "42"
	screen._new_run()
	_check("a typed seed is used", screen.run.state.seed == 42)
	screen.seed_input.text = "  "
	screen._new_run()
	_check("an empty seed box rolls a seed", screen.run.state.seed != 42 and screen.seed_input.text == str(screen.run.state.seed))
	screen.seed_input.text = "42"
	screen._new_run()
	screen.restart_run()
	_check("restarting keeps the seed", screen.run.state.seed == 42)
	screen.run.state.phase = "dead"
	screen.run.state.result = "defeat"
	screen._render()
	screen._new_run()
	_check("a run after a defeat is a new climb", screen.run.state.seed != 42)

	var opened := 0
	for act in range(3):
		for event in [CampaignEvents.TIDEWORKS, CampaignEvents.KILNWARD, CampaignEvents.BELFRY][act]:
			opened += _open_pickers(screen, act, event)
	_check("event choices with a selection were found", opened > 20)
	screen.free()
	print("%d run start checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)

# Builds the event's offer as the run does, then opens the window behind every choice that needs one.
func _open_pickers(screen, act: int, event: Dictionary) -> int:
	var run = ActRun.new(42, [], 3)
	run.state.act = act
	run._open_act()
	run.state.potions[0] = "spiteDraught"
	run.state.relics.append("plumbLine")
	run.state.deck[0] = {"card": run._card_id(run.state.deck[0]), "upgraded": true}
	run.state.gold = 500
	run.state.hp = 30
	var opened := 0
	var room := {}
	# Only the room seed decides the event, so the search varies the seed until this one is rolled.
	for seed in range(4000):
		run.state.seed = seed
		for floor in run.state.map:
			for candidate in floor:
				if room.is_empty() and candidate.kind == "event" and run._roll_event(run._rooms[candidate.id]).get("id") == event.id:
					room = run._rooms[candidate.id]
		if not room.is_empty():
			break
	_check("%s can be rolled" % event.id, not room.is_empty())
	if room.is_empty():
		return 0
	run.state.phase = "event"
	run.state.current = room.id
	run.state.offers = run._event_offers(room)
	screen.run = run
	if not run.state.offers.has("choices"):
		# The oldest event, a plain trade of gold and HP, has no windows.
		return 0
	for choice in run.state.offers.choices:
		if choice.selection == "" or not choice.available:
			continue
		screen.removal_dialog.title = ""
		screen._show_event_picker(choice)
		_check("%s / %s opens its window" % [event.id, choice.id],
			screen.removal_list.item_count > 0 and screen.removal_dialog.title != "")
		if choice.selection == "potion":
			_check("%s / %s says what the potion buys" % [event.id, choice.id], not screen.selection_summary.is_empty())
		screen._preview_selection(0)
		screen.removal_dialog.hide()
		screen._cancel_selection()
		opened += 1
	return opened
