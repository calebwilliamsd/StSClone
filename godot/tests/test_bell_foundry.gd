extends SceneTree

# Checks the Bellkeeper rework: Recast, damage per Vulnerable and the Copper Splinter powers.
const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Lab = preload("res://scripts/combat_lab.gd")

const EXPECTED_CHECKS := 14

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _hand(rules: RefCounted, combat: Dictionary, id: String) -> Dictionary:
	for card in rules.view(combat).hand:
		if card.card == id:
			return card
	return {}

func _play(rules: RefCounted, combat: Dictionary, id: String, target := 0) -> bool:
	var card := _hand(rules, combat, id)
	return not card.is_empty() and rules.dispatch(combat, {"type": "play", "uid": card.uid, "target": target}).ok

func _fight(rules: RefCounted, hand: Array) -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "character": Characters.BELLKEEPER,
		"deck": hand + ["closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"], "openingHandSize": 0})
	combat.piles.hand = []
	for id in hand:
		combat.piles.hand.append(rules._add_card(combat, id))
	combat.energy = 9
	for enemy in combat.enemies:
		enemy.hp = 90
	return combat

func _initialize() -> void:
	var rules := Rules.new()
	var cards := Content.cards()
	_check("the reworked cards are valid", rules.validation_error.is_empty())
	var old := Content.cards(Characters.BELL_FOUNDRY_VERSION - 1)
	_check("saved runs before the rework keep the old cards", old.rivercoat.name == "Rivercoat" and cards.rivercoat.name == "Singing Copper")

	var combat := _fight(rules, ["woundUp", "copperSplinter", "quietTheRoom"])
	_play(rules, combat, "woundUp")
	_play(rules, combat, "copperSplinter")
	_play(rules, combat, "quietTheRoom")
	var back := _hand(rules, combat, "woundUp")
	_check("Salvage Run returns the newest exhausted card, skipping Copper Splinters", not back.is_empty() and back.cost == 0
		and combat.piles.exhaust.size() == 1 and combat.piles.exhaust[0].card == "copperSplinter")
	_check("the returned card is free this turn", _play(rules, combat, "woundUp") and combat.energy == 9 - 1 + 1 + 1)

	combat = _fight(rules, ["quietTheRoom"])
	_check("Salvage Run with nothing exhausted still gives Block", _play(rules, combat, "quietTheRoom")
		and combat.player.block == cards.quietTheRoom.effects[0].amount and combat.piles.hand.is_empty())

	combat = _fight(rules, ["markTheSeam", "widenTheFault", "verdigrisPoultice"])
	_play(rules, combat, "markTheSeam")
	_play(rules, combat, "widenTheFault")
	_play(rules, combat, "verdigrisPoultice")
	_check("Lost Wax Casting returns two cards", not _hand(rules, combat, "markTheSeam").is_empty() and not _hand(rules, combat, "widenTheFault").is_empty())

	combat = _fight(rules, ["splitTheSeam"])
	combat.enemies[0].status.vulnerable = 3
	var hp: int = combat.enemies[0].hp
	var split: Dictionary = cards.splitTheSeam.effects[0]
	_play(rules, combat, "splitTheSeam")
	_check("Split the Seam grows with each Vulnerable", hp - combat.enemies[0].hp == (split.amount + mini(split.limit, 3 * split.bonus)) * 3 / 2)

	combat = _fight(rules, ["ringTheFault"])
	hp = combat.enemies[0].hp
	var ring: Dictionary = cards.ringTheFault.effects[1]
	_play(rules, combat, "ringTheFault")
	_check("Ring the Fault counts the Vulnerable it just applied on both hits", hp - combat.enemies[0].hp == 2 * ((ring.amount + ring.bonus) * 3 / 2))

	combat = _fight(rules, ["rivercoat"])
	_play(rules, combat, "rivercoat")
	_check("Singing Copper makes Copper Splinters", combat.piles.hand.filter(func(item): return item.card == "copperSplinter").size() == 2)
	_play(rules, combat, "copperSplinter")
	_play(rules, combat, "copperSplinter")
	_check("each Copper Splinter applies Vulnerable", combat.enemies[0].status.vulnerable == 2)

	combat = _fight(rules, ["backwash"])
	_play(rules, combat, "backwash")
	var block: int = combat.player.block
	_play(rules, combat, "copperSplinter")
	_check("Copper Mail gives Block for each Copper Splinter", combat.player.block - block == cards.backwash.effects[1].effects[0].amount)

	_check("card text names Recast and the Vulnerable bonus", Lab.effect_text(cards.quietTheRoom.effects, cards).contains("Recast")
		and Lab.effect_text(cards.splitTheSeam.effects, cards).contains("per Vulnerable"))

	var run := Run.new(42, ["rivercoat", "backwash", "quietTheRoom", "splitTheSeam", "ringTheFault"], 3, 0, Run.VERSION, Characters.BELLKEEPER)
	run.enter(run.legal_rooms()[0])
	var state: Dictionary = rules.start(run.combat_options())
	var policy := preload("res://tests/tactical_policy.gd")
	for _step in range(40):
		if state.result != null:
			break
		var action: Dictionary = policy.choose(rules.view(state))
		if action.is_empty() or not rules.dispatch(state, action).ok:
			rules.dispatch(state, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(run, state.commands))
	_check("a fight with the reworked cards replays exactly", restored.ok and restored.combat == state)
	_check("every rework check ran", checks == EXPECTED_CHECKS - 1)
	print("Bellkeeper rework checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
