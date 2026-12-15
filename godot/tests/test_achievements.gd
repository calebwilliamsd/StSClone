extends SceneTree

# Achievements and lifetime statistics: known runs earn known achievements
# once, statistics add up, old ledgers are filled in, and bad data is refused.
const Achievements = preload("res://scripts/achievements.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")
const Save = preload("res://scripts/run_save.gd")
const Screen = preload("res://scripts/act_screen.gd")
const PATH := "user://test-achievements-ledger.dat"
const EXPECTED_CHECKS := 22

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_exercise")

func _run(character: String, won: bool, act: int, difficulty := 0, deck := 20, relics := 3, hp := 30, max_hp := 70, gold := 99, rooms := 40) -> Dictionary:
	var cards: Array = []
	for i in range(deck):
		cards.append("bellHammer")
	var held: Array = []
	for i in range(relics):
		held.append("relic%d" % i)
	return {"result": "victory" if won else "defeat", "actCount": Campaign.ACTS.size(), "act": act,
		"difficulty": difficulty, "roomsCleared": rooms, "hp": hp, "maxHp": max_hp, "gold": gold,
		"deck": cards, "relics": held, "character": character, "seed": 7}

func _exercise() -> void:
	var all := Achievements.list()
	var names := {}
	for entry in all:
		names[entry.name] = true
	_check("seventeen achievements with distinct ids and names", all.size() == 17 and Achievements.ids().size() == 17 and names.size() == 17)
	var ledger := Ledger.fresh()
	_check("a fresh ledger is valid and has a line per character", Ledger.valid(ledger) and ledger.stats.size() == Characters.IDS.size())

	ledger = Ledger.record(ledger, "a", _run(Characters.BELLKEEPER, false, 1), "2026-12-01")
	_check("a loss in the Kilnward earns only reaching it", ledger.achievements.keys() == ["reach_kilnward"])
	_check("and counts one run, no wins", ledger.stats.bellkeeper.runs == 1 and ledger.stats.bellkeeper.victories == 0
		and ledger.stats.bellkeeper.furthest_act == 1 and ledger.stats.bellkeeper.best_oath == -1)

	ledger = Ledger.record(ledger, "b", _run(Characters.GLASSWRIGHT, true, 2, 15, 15, 15, 70, 70, 120, 38), "2026-12-02")
	var got: Array = ledger.achievements.keys()
	for id in ["first_victory", "win_glasswright", "reach_belfry", "oath_5", "oath_10", "oath_15", "lean_deck", "full_health", "relic_hoard"]:
		if not got.has(id):
			_check("a strong win earns " + id, false)
	_check("a strong win earns every achievement it meets", got.size() == 10)
	_check("but not ones it misses", not got.has("oath_final") and not got.has("heavy_purse") and not got.has("all_four"))
	_check("a win records the oath and rooms", ledger.stats.glasswright.best_oath == 15 and ledger.stats.glasswright.fewest_rooms == 38)

	var before := ledger.duplicate(true)
	ledger = Ledger.record(ledger, "c", _run(Characters.GLASSWRIGHT, true, 2, 3, 30, 3, 10, 70, 99, 45), "2026-12-03")
	_check("a later win keeps the first dates", ledger.achievements.first_victory == "2026-12-02")
	_check("an easier, slower win keeps the best oath and fewest rooms", ledger.stats.glasswright.best_oath == 15
		and ledger.stats.glasswright.fewest_rooms == 38 and ledger.stats.glasswright.victories == 2)
	_check("recording the same run again changes nothing", Ledger.record(ledger, "c", _run(Characters.GLASSWRIGHT, true, 2), "2026-12-09") == ledger)
	_check("one-act wins do not count as full campaigns", not Achievements.summary_of_state(
		{"result": "victory", "actCount": 1, "act": 0, "difficulty": 0, "roomsCleared": 9, "hp": 1, "gold": 0}).won)

	for id in [Characters.BELLKEEPER, Characters.MOTHBINDER]:
		ledger = Ledger.record(ledger, "win-" + id, _run(id, true, 2), "2026-12-04")
	_check("three of four winners is not yet Four Voices", not ledger.achievements.has("all_four"))
	ledger = Ledger.record(ledger, "win-star", _run(Characters.STARREADER, true, 2, Campaign.OATHS.size() - 1, 20, 3, 30, 70, 600), "2026-12-05")
	_check("the fourth winner earns Four Voices", ledger.achievements.has("all_four"))
	_check("the last oath and a heavy purse are earned", ledger.achievements.has("oath_final") and ledger.achievements.has("heavy_purse"))
	_check("the ledger is still valid", Ledger.valid(ledger))

	var old := ledger.duplicate(true)
	old.erase("stats")
	old.erase("achievements")
	_check("a ledger from before achievements is still valid", Ledger.valid(old))
	var restored: Dictionary = Ledger.restore(old).ledger
	_check("restoring it fills statistics from the runs it holds", restored.stats.glasswright.victories == 2
		and restored.stats.starreader.victories == 1 and restored.stats.bellkeeper.runs == 2)
	_check("and earns what those runs show", restored.achievements.has("all_four") and restored.achievements.has("oath_final")
		and restored.achievements.first_victory == "2026-12-02")

	var forged := ledger.duplicate(true)
	forged.achievements["not_real"] = "2026-12-01"
	var lopsided := ledger.duplicate(true)
	lopsided.stats.bellkeeper.victories = 99
	var half := ledger.duplicate(true)
	half.erase("achievements")
	_check("unknown achievements, impossible counts and half records are refused",
		not Ledger.valid(forged) and not Ledger.valid(lopsided) and not Ledger.valid(half))

	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var receipt := Save.write(ledger, PATH)
	var read := Save.read(PATH, Ledger.restore)
	_check("achievements and statistics survive a save", receipt.ok and read.ok and read.ledger == ledger)
	Save.remove(PATH)

	var text := Screen.records_text(ledger)
	_check("the Records window lists statistics, all achievements and recent runs", text.contains("[b]Statistics[/b]")
		and text.contains("Achievements[/b]  %d of 17" % ledger.achievements.size()) and text.contains("Four Voices")
		and text.contains("[b]Recent runs[/b]"))
	_check("locked achievements show as locked", Screen.records_text(Ledger.fresh()).contains("○ The Quiet Tower"))

	_check("achievement check count", checks == EXPECTED_CHECKS)
	print("Achievement checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)
