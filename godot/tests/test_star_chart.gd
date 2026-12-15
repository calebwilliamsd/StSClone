extends SceneTree

# Checks the Starreader rework: Wax raises waiting Omens, Burn trades them for damage or Block.
const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Lab = preload("res://scripts/combat_lab.gd")

const EXPECTED_CHECKS := 17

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

func _fight(rules: RefCounted, hand: Array, encounter := "rookery") -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": encounter, "character": Characters.STARREADER,
		"deck": hand + ["starWard", "starWard", "starWard", "starWard", "starWard"], "openingHandSize": 0})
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
	var old := Content.cards(Characters.STAR_CHART_VERSION - 1)
	_check("the Starreader starts with 4 more HP from this version", Characters.starting_max_hp(Characters.STARREADER, Characters.STAR_CHART_VERSION)
		== Characters.starting_max_hp(Characters.STARREADER, Characters.STAR_CHART_VERSION - 1) + 4)
	_check("saved runs before the rework keep the old cards", old.starSplit.name == "Split Horizon"
		and cards.starSplit.name == "Kindle the Chart" and old.starMeridian.type == "power")

	var combat := _fight(rules, ["starRise", "starDuskScreen"])
	_play(rules, combat, "starRise")
	var wax: int = cards.starDuskScreen.effects[1].amount
	_play(rules, combat, "starDuskScreen")
	_check("Winding Key waxes the waiting Omen", combat.omens[0].effects[0].amount == cards.starRise.effects[1].effects[0].amount + wax
		and combat.omens[0].wax == wax)
	var hp: int = combat.enemies[0].hp
	rules.dispatch(combat, {"type": "end"})
	_check("the waxed Omen hits harder at dawn", combat.enemies[0].hp <= hp - (cards.starRise.effects[1].effects[0].amount + wax))

	combat = _fight(rules, ["starWash"])
	_play(rules, combat, "starWash")
	_check("Moonwash waxes its own Omen", combat.omens[0].effects[0].amount == cards.starWash.effects[1].effects[0].amount + cards.starWash.effects[2].amount)

	combat = _fight(rules, ["starRise", "starShelter", "starSplit"])
	_play(rules, combat, "starRise")
	_play(rules, combat, "starShelter")
	hp = combat.enemies[0].hp
	var kindle: Dictionary = cards.starSplit.effects[1]
	_check("Kindle the Chart burns one Omen for its bonus", _play(rules, combat, "starSplit")
		and hp - combat.enemies[0].hp == kindle.amount + kindle.bonus and combat.omens.size() == 1)
	_check("a burned Omen never resolves", combat.events.any(func(event): return event.kind == "omen_burn")
		and not combat.events.any(func(event): return event.kind == "omen_resolve"))

	combat = _fight(rules, ["starFarArrow", "starHush"])
	_play(rules, combat, "starFarArrow")
	var ward: Dictionary = cards.starHush.effects[1]
	_play(rules, combat, "starHush")
	_check("a Far Omen burns as two", combat.player.block == ward.amount + mini(ward.limit, 2 * ward.bonus))

	combat = _fight(rules, ["starHush"])
	_play(rules, combat, "starHush")
	_check("Ash Ward with nothing to burn gives its base Block", combat.player.block == ward.amount)

	combat = _fight(rules, ["starRise", "starRise", "starRise", "starConjunction", "starEclipse"], "kiln_choir")
	for _index in range(3):
		_play(rules, combat, "starRise")
	_play(rules, combat, "starConjunction")
	var before: Array = combat.enemies.map(func(enemy): return enemy.hp)
	var pyre: int = cards.starConjunction.effects[0].effects[0].amount
	var chart: Dictionary = cards.starEclipse.effects[1]
	_play(rules, combat, "starEclipse")
	_check("Burn the Chart burns every Omen", combat.omens.is_empty() and rules.view(combat).burnt == 3)
	_check("Pyre of Stars hits everything for each Omen burned", range(combat.enemies.size()).all(func(index):
		return before[index] - combat.enemies[index].hp == chart.amount + 3 * chart.bonus + 3 * pyre))

	combat = _fight(rules, ["starDew", "starRise", "starShelter", "starSplit"])
	_play(rules, combat, "starDew")
	_play(rules, combat, "starRise")
	_play(rules, combat, "starShelter")
	var shelter: int = combat.omens[1].effects[0].amount
	_play(rules, combat, "starSplit")
	_check("Ember Almanac waxes the Omens left after a burn", combat.omens[0].effects[0].amount == shelter + cards.starDew.effects[0].effects[0].amount)

	combat = _fight(rules, ["starMeridian", "starFarArrow"])
	_play(rules, combat, "starMeridian")
	_play(rules, combat, "starFarArrow")
	var far_hit: int = combat.omens[0].effects[0].amount
	rules.dispatch(combat, {"type": "end"})
	_check("Clockwork Heaven waxes waiting Omens at the end of each turn", combat.omens.size() == 1
		and combat.omens[0].effects[0].amount == far_hit + cards.starMeridian.effects[0].amount)

	_check("card text names Wax and Burn", Lab.effect_text(cards.starDuskScreen.effects, cards).contains("Wax")
		and Lab.effect_text(cards.starSplit.effects, cards).contains("per Omen burned"))

	var run := Run.new(42, ["starMeridian", "starSplit", "starWash", "starConjunction", "starEclipse"], 3, 0, Run.VERSION, Characters.STARREADER)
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
	print("Starreader rework checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
