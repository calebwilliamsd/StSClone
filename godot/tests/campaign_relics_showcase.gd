extends SceneTree

# Records the Wayfarer relics paying out in real campaign rooms.
const ActScene = preload("res://scenes/act_screen.tscn")
const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const BARGAINS := ["glassHeart", "debtorsSeal", "hungryGrindstone"]
const PICKUPS := ["stoutThread", "sealedPurse", "grindersGift", "deepSash", "crateOfVials", "warmLadle"]
const RELICS := ["tollPurse", "roadsideCairn", "beddingRoll", "whetstoneKit", "pilgrimsFlask", "bountyLedger"]

func _initialize() -> void:
	call_deferred("_play")

func _staged(kind: String) -> RefCounted:
	for seed in range(32):
		var run := Run.new(seed)
		run.state.hp = 30
		run.state.gold = 60
		run.state.relics = RELICS.duplicate()
		for floor in run.state.map:
			for node in floor:
				if node.kind != kind:
					continue
				var room: Dictionary = run._rooms[node.id]
				if room.floor > 0:
					var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
					run.state.current = parents[0].id
					run.state.visited = [parents[0].id]
				if run.enter(node.id).ok:
					return run
	return null

func _show(screen: Node, run: RefCounted) -> void:
	screen.run = run
	screen._render()
	await create_timer(2.6).timeout

func _play() -> void:
	var screen := ActScene.instantiate()
	screen.save_path = "user://campaign-relics-showcase-%d.dat" % Time.get_ticks_usec()
	screen.ledger_path = screen.save_path + ".ledger"
	root.add_child(screen)
	await process_frame
	if "--pickups" in OS.get_cmdline_user_args():
		for id in PICKUPS:
			var run := _staged("treasure")
			run.state.relics = []
			run.state.offers = {"relic": id, "gold_if_no_relic": 25}
			await _show(screen, run)
			run.claim_treasure()
			await _show(screen, run)
			if not screen.room_description.text.contains(screen.relics[id].name):
				push_error("A pickup was missing from the room text: " + id)
			print(screen.room_description.text.replace("\n", " "))
		quit()
		return
	if "--bargains" in OS.get_cmdline_user_args():
		for id in BARGAINS:
			var run := _staged("boss")
			run.state.relics = []
			run.state.phase = "boss_reward"
			run.state.offers = {"relic": "tollPurse", "heal": 24, "bargain": id}
			await _show(screen, run)
			run.choose_boss_reward("bargain")
			await _show(screen, run)
			print(id, ": ", screen.room_description.text.replace("\n", " "))
		quit()
		return
	var paid := {}
	for kind in ["shop", "event", "rest", "rest", "elite"]:
		var run := _staged(kind)
		match kind:
			"rest":
				await _show(screen, run)
				if paid.has("beddingRoll"):
					run.choose_rest("upgrade", run.state.offers.upgradable[0])
				else:
					run.choose_rest("heal")
			"elite":
				var combat: Dictionary = Rules.new().start(run.combat_options())
				combat.result = "victory"
				run.finish_combat(combat)
		await _show(screen, run)
		for note in run.state.get("relicNotes", []):
			paid[note.id] = note.amount
			if not screen.room_description.text.contains("+%d" % note.amount):
				push_error("A relic payout was missing from the room text.")
	print("Campaign relics paid: ", paid)
	quit(0 if RELICS.all(func(id): return paid.has(id)) else 1)
