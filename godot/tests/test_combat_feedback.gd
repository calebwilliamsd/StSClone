extends SceneTree

# Combat feedback checks: each blow pops a number over the fighter it hit when
# the stage shows it landing, the plate keeps its old health until then, Block
# soaks show as their own number, Reduce motion keeps the numbers but drops the
# wait, the moves above enemies get the right icon, and the side panel stays compact.

const LabScene = preload("res://scenes/combat_lab.tscn")
const Characters = preload("res://scripts/characters.gd")
const Stage = preload("res://scripts/combat_stage.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_exercise")

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _numbers(lab) -> Array:
	return [] if lab.popups == null else lab.popups.get_children().map(func(number): return number.text)

func _play(lab, card_name: String, target := 0) -> void:
	for item in lab.rules.view(lab.combat).hand:
		if item.name == card_name:
			lab._commit({"type": "play", "uid": item.uid, "target": target} if item.target else {"type": "play", "uid": item.uid})
			return

func _exercise() -> void:
	var lab = LabScene.instantiate()
	lab.settings_path = "user://test-combat-feedback-%d.json" % OS.get_process_id()
	root.add_child(lab)
	await process_frame
	lab.combat = lab.rules.start({"seed": 7, "encounter": "rookery", "character": Characters.BELLKEEPER,
		"version": Characters.LATEST_VERSION, "relics": [], "potions": [],
		"deck": ["clapperStrike", "clapperStrike", "tollGuard", "tollGuard", "tollGuard"]})
	lab.stage.set_encounter(lab.combat.encounter, lab.combat.enemies, true, Characters.BELLKEEPER)
	lab._render()
	await process_frame
	var before: int = lab.combat.enemies[0].hp
	_play(lab, "Clapper Strike", 0)
	var lost: int = before - int(lab.combat.enemies[0].hp)
	var plate = lab.enemy_row.get_child(0)
	_check("the hit enemy's plate keeps its old health until the blow lands", lost > 0 and plate.shown_hp() == before)
	_check("no number shows before the blow lands", not _numbers(lab).has(str(lost)))
	await _wait(Stage.IMPACT_TIME + 0.12)
	plate = lab.enemy_row.get_child(0)
	_check("the blow's number pops when it lands", _numbers(lab).has(str(lost)))
	_check("the plate's bar steps down as the blow lands", plate.shown_hp() == before - lost)
	_check("the plate keeps a pale chip of the lost health for a moment", plate.ghost > plate.shown_hp())
	await _wait(1.4)
	_check("numbers fade away", _numbers(lab).is_empty())
	_check("holds end once every blow has landed", lab.fighter_holds.is_empty() and lab.enemy_row.get_child(0).held_hp == -1)
	_check("the chip drains to the real health", is_equal_approx(lab.enemy_row.get_child(0).ghost, float(lab.combat.enemies[0].hp)))

	_play(lab, "Toll Guard")
	await _wait(0.1)
	_check("a Block gain pops over the hero", _numbers(lab).any(func(text): return text.begins_with("+")))
	_check("the hero plate shows the Block it holds", lab.hero_plate.shown_block() == int(lab.combat.player.block) and lab.hero_plate.shown_block() > 0)
	await _wait(1.2)

	# An enemy blow soaked by Block shows the soaked amount behind a shield.
	lab.combat.player.block = 40
	lab._render()
	var guard_before: int = lab.combat.player.block
	lab._end_turn()
	var soaked := 0
	for event in lab.combat.events:
		if event.kind == "damage" and int(event.target) == -1:
			soaked = int(event.absorbed)
	_check("the hero plate keeps its Block until the enemies strike", lab.hero_plate.shown_block() == guard_before)
	await _wait(Stage.IMPACT_TIME + 0.12)
	_check("a soaked blow shows how much Block took", soaked > 0 and lab.popups.get_children().any(
		func(number): return number.kind == "blocked" and number.text == str(soaked)))
	await _wait(1.6)

	# With Reduce motion the numbers still show, at once, and nothing is held back.
	lab.reduced_motion.button_pressed = true
	await process_frame
	before = lab.combat.enemies[1].hp
	_play(lab, "Clapper Strike", 1)
	_check("reduce motion shows the new health at once", lab.fighter_holds.is_empty() and lab.enemy_row.get_child(1).shown_hp() == int(lab.combat.enemies[1].hp))
	await _wait(0.05)
	_check("reduce motion still pops the number", _numbers(lab).has(str(before - int(lab.combat.enemies[1].hp))))
	_check("reduce motion numbers do not scale or drift", lab.popups.get_children().all(func(number): return number.scale == Vector2.ONE))
	lab.reduced_motion.button_pressed = false

	# Moves above enemies: one icon per kind, two for a mixed move, the number beside it.
	var attack: Array = lab._intent_mark({"hp": 10, "intent": {"kind": "attack", "amount": 5, "hits": 2}})
	_check("a multi-hit attack shows its hit count", attack == ["attack", "5×2"])
	_check("a move that blocks and builds shows both icons", lab._intent_mark({"hp": 10, "intent": {"kind": "pour_mantle", "amount": 9, "mantle": 2}})[0] == "defend+buff")
	_check("the move's long text sits in its tooltip", lab.enemy_row.get_child(1).intent_tip.contains("Next move"))

	# The side panel stays compact around the Bell.
	await process_frame
	var panel: Control = lab.hero_panel
	_check("the side panel is narrow", panel.size.x <= lab.SIDE_WIDTH + 1.0)
	_check("the side panel is short", panel.size.y < 200.0)
	_check("the Bell and its counter keep their tooltip", lab.board_pieces.bell.tooltip_text.contains("Peal") and lab.bell_label.tooltip_text.contains("Peal"))
	lab.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-combat-feedback-%d.json" % OS.get_process_id()))
	print("Combat feedback checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)
