extends SceneTree

# Checks the Glasswright rework: Glass Shards, Laminate, Set the Mold, Thermal Mass, Heat Cap and the cards that count Shards.
const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Lab = preload("res://scripts/combat_lab.gd")

const EXPECTED_CHECKS := 18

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

func _play(rules: RefCounted, combat: Dictionary, id: String, target := -1) -> bool:
	var card := _hand(rules, combat, id)
	return not card.is_empty() and rules.dispatch(combat, {"type": "play", "uid": card.uid, "target": target}).ok

func _count(combat: Dictionary, id: String) -> int:
	return combat.piles.hand.filter(func(item): return item.card == id).size()

# Starts a fight with exactly these cards in hand, in this order.
func _fight(rules: RefCounted, hand: Array, encounter := "rookery") -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": encounter, "character": Characters.GLASSWRIGHT,
		"deck": hand + ["glassApron", "glassApron", "glassApron", "glassApron", "glassApron"], "openingHandSize": 0})
	combat.piles.hand = []
	for id in hand:
		combat.piles.hand.append(rules._add_card(combat, id))
	combat.energy = 9
	for enemy in combat.enemies:
		enemy.hp = 80
	return combat

func _initialize() -> void:
	# Pinned to the last version before the Glasswright rule-bending rework.
	var cards := Content.cards(Characters.MOTH_BENDING_VERSION)
	var rules := Rules.new(cards)
	_check("the reworked cards are valid", rules.validation_error.is_empty())
	var owned: Array = cards.keys().filter(func(id): return cards[id].get("character") == Characters.GLASSWRIGHT \
		and not cards[id].get("combat_only", false) and cards[id].get("introduced_in", 0) <= Characters.MOTH_BENDING_VERSION)
	_check("the Glasswright keeps 75 draftable cards and the Glass Shard is never a reward", owned.size() == 75
		and cards.glassShard.combat_only and cards.glassShard.exhaust and cards.glassShard.cost == 0)
	var old := Content.cards(Characters.GLASS_FURNACE_VERSION - 1)
	_check("saved runs before the rework keep the old cards", old.glassQuickGlaze.name == "Quick Glaze"
		and cards.glassQuickGlaze.name == "Laminate" and old.glassRefractory.cost == 2)

	var combat := _fight(rules, ["glassPolish"])
	_play(rules, combat, "glassPolish")
	_check("Polish the Bevel creates a Glass Shard", _count(combat, "glassShard") == 1)
	var hp: int = combat.enemies[0].hp
	_check("a Glass Shard deals its damage, exhausts and is counted", _play(rules, combat, "glassShard", 0)
		and hp - combat.enemies[0].hp == cards.glassShard.effects[0].amount and rules.view(combat).shards_played == 1)

	combat = _fight(rules, ["glassBrightSeam", "glassFilament"])
	_play(rules, combat, "glassBrightSeam", 0)
	_play(rules, combat, "glassShard", 0)
	_play(rules, combat, "glassShard", 0)
	hp = combat.enemies[0].hp
	var filament: Dictionary = cards.glassFilament.effects[0]
	_check("Glass Filament grows with each Shard played this fight", _play(rules, combat, "glassFilament", 0)
		and hp - combat.enemies[0].hp == filament.amount + 2 * filament.bonus)

	combat = _fight(rules, ["glassQuickGlaze", "glassCinderEtch"])
	_play(rules, combat, "glassQuickGlaze")
	_play(rules, combat, "glassCinderEtch", 0)
	var block: int = combat.player.block
	_check("Laminate gives Block when a Shard is played", _play(rules, combat, "glassShard", 0)
		and combat.player.block - block == cards.glassQuickGlaze.effects[0].effects[0].amount)

	combat = _fight(rules, ["glassSetMold"])
	_play(rules, combat, "glassSetMold")
	_check("Set the Mold creates two Shards", _count(combat, "glassShard") == 2)
	_play(rules, combat, "glassShard", 0)
	_play(rules, combat, "glassShard", 0)
	_check("Set the Mold turns each Shard into 1 Heat", combat.player.heat == 2)

	combat = _fight(rules, ["glassRefractory", "glassRekindle"])
	_play(rules, combat, "glassRefractory")
	combat.player.heat = 5
	_play(rules, combat, "glassRekindle")
	_check("Refractory Shell raises the Heat cap to 9", combat.player.heat == 9 and rules.view(combat).heat_limit == 9)
	combat = _fight(rules, ["glassRekindle"])
	combat.player.heat = 5
	_play(rules, combat, "glassRekindle")
	_check("without it Heat stops at 6", combat.player.heat == Characters.HEAT_LIMIT and not rules.view(combat).has("heat_limit"))

	combat = _fight(rules, ["glassGreatPane", "glassAnneal"])
	_play(rules, combat, "glassGreatPane")
	_play(rules, combat, "glassAnneal")
	combat.player.block = 30
	rules.dispatch(combat, {"type": "end"})
	_check("Thermal Mass turns kept Block into Heat", combat.get("kept", 0) >= 4
		and combat.player.heat == combat.kept / int(cards.glassAnneal.effects[1].amount))

	combat = _fight(rules, ["glassSunFurnace"])
	_play(rules, combat, "glassSunFurnace")
	_check("Sun Furnace creates a Shard now", _count(combat, "glassShard") == 1)
	rules.dispatch(combat, {"type": "end"})
	_check("and another each later turn", combat.piles.hand.filter(func(item): return item.card == "glassShard").size() >= 1
		and combat.events.any(func(event): return event.kind == "turn_shard"))

	combat = _fight(rules, ["glassUndercut", "glassDeadlight"], "kiln_choir")
	_play(rules, combat, "glassUndercut", 0)
	_play(rules, combat, "glassShard", 0)
	var before: Array = combat.enemies.map(func(enemy): return enemy.hp)
	var lens: Dictionary = cards.glassDeadlight.effects[0]
	_play(rules, combat, "glassDeadlight")
	_check("Deadlight Lens hits every enemy, +1 per Shard", range(combat.enemies.size()).all(func(index):
		return before[index] - combat.enemies[index].hp == lens.amount + lens.bonus))

	var text := Lab.effect_text(cards.glassFilament.effects, cards)
	_check("card text names the Shard bonus", text.contains("per Shard played") and Lab.effect_text(cards.glassPolish.effects, cards).contains("Glass Shard"))

	var run := Run.new(42, ["glassSetMold", "glassQuickGlaze", "glassFilament", "glassRefractory"], 3, 0, Characters.MOTH_BENDING_VERSION, Characters.GLASSWRIGHT)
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
	print("Glasswright rework checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
