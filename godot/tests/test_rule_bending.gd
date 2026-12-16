extends SceneTree

# Checks the rule-bending effects (version 128 onward) and the cards of all four characters built on them.
const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Lab = preload("res://scripts/combat_lab.gd")
const Policy = preload("res://tests/tactical_policy.gd")

const EXPECTED_CHECKS := 48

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

# Starts a fight with exactly these cards in hand, in this order, and a quiet draw pile under them.
func _fight(rules: RefCounted, hand: Array, encounter := "rookery", character := Characters.MOTHBINDER) -> Dictionary:
	var filler: String = {Characters.MOTHBINDER: "mothGuard", Characters.GLASSWRIGHT: "glassApron", Characters.STARREADER: "starWard"}.get(character, "closeShutters")
	var combat: Dictionary = rules.start({"seed": 7, "encounter": encounter, "character": character,
		"deck": hand + [filler, filler, filler, filler, filler, filler, filler], "openingHandSize": 0})
	combat.piles.hand = []
	for id in hand:
		combat.piles.hand.append(rules._add_card(combat, id))
	combat.energy = 9
	return combat

func _top(rules: RefCounted, combat: Dictionary, id: String) -> void:
	combat.piles.draw.append(rules._add_card(combat, id))

func _initialize() -> void:
	var rules := Rules.new()
	var cards := Content.cards()
	var group := Rules.new({}, Content.encounters())
	_check("the rule-bending cards are valid", rules.validation_error.is_empty())
	var old := Content.cards(Characters.KINDRED_RELICS_VERSION)
	_check("saved runs before version 128 keep the old Mothbinder cards", old.mothUnspool.type == "attack"
		and cards.mothUnspool.type == "skill" and old.mothHungryBrood.effects[0].kind == "turn_poison"
		and old.mothTack.introduced_in == cards.mothTack.introduced_in)

	# Mirror sends the next hit back at its attacker.
	var combat := _fight(rules, ["mothThickDust"])
	var hp: int = combat.player.hp
	var foe_hp: int = combat.enemies[0].hp
	_play(rules, combat, "mothThickDust")
	rules._strike(combat, combat.enemies[0], [-1], 6)
	_check("Mirror turns a hit back on the attacker", combat.player.hp == hp and combat.enemies[0].hp == foe_hp - 6
		and combat.mirror == 0)
	rules._strike(combat, combat.enemies[0], [-1], 6)
	_check("Mirror covers only the hits it names", combat.enemies[0].hp == foe_hp - 6)

	# Turncoat makes an enemy hit its ally.
	combat = _fight(group, ["mothAwl", "mothNick", "mothGuard"], "kiln_choir")
	_play(group, combat, "mothNick", 0)
	_play(group, combat, "mothGuard")
	_play(group, combat, "mothAwl", 0)
	hp = combat.player.hp
	foe_hp = combat.enemies[1].hp
	group._strike(combat, combat.enemies[0], [-1], 7)
	_check("a Turncoat's hit lands on another enemy", combat.enemies[0].turncoat and combat.player.hp == hp
		and combat.enemies[1].hp == foe_hp - 7)
	group.dispatch(combat, {"type": "end"})
	_check("Turncoat ends with the round", not combat.enemies[0].has("turncoat"))

	# Loan draws now and draws less next turn.
	combat = _fight(rules, ["mothSlipstitch"])
	_play(rules, combat, "mothSlipstitch")
	_check("Loan draws now", combat.piles.hand.size() == 2 and combat.lull == 2)
	rules.dispatch(combat, {"type": "end"})
	_check("Loan takes the draws back next turn", combat.piles.hand.size() == Rules.TURN_DRAW - 2)

	# Casting plays the top card of the draw pile for free.
	combat = _fight(rules, ["mothSwarm"])
	_top(rules, combat, "mothNick")
	foe_hp = combat.enemies[0].hp
	var energy: int = combat.energy
	_play(rules, combat, "mothSwarm", 0)
	_check("Shake the Wings plays the top card free", combat.enemies[0].hp == foe_hp - 6 and combat.energy == energy - 1
		and combat.piles.discard.any(func(card): return card.card == "mothNick"))

	# Rewind puts the discard pile's top card back on the draw pile.
	combat = _fight(rules, ["mothNick", "mothLooseThread"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothLooseThread", 0)
	_check("Loose Thread puts the last discard back on the draw pile", combat.piles.draw[-1].card == "mothNick")

	# Hatch brings Pupated cards back now.
	combat = _fight(rules, ["mothNick", "mothSnapThread", "mothHatching"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothSnapThread", 0)
	var waiting: int = combat.cocoons.size()
	_play(rules, combat, "mothHatching", 0)
	_check("Hatching brings Pupated cards back at once, upgraded and free", waiting == 1 and combat.cocoons.is_empty()
		and combat.piles.hand.any(func(card): return card.card == "mothNick" and card.upgraded and card.get("free", false)))

	# Metamorph turns cards in hand into random upgraded cards of one rarity.
	combat = _fight(rules, ["mothMolting"])
	combat.piles.hand.append(rules._add_card(combat, "mothNick"))
	_play(rules, combat, "mothMolting")
	var shaped: Dictionary = combat.piles.hand[-1]
	_check("Shed Skin turns the last card in hand into an upgraded uncommon", combat.piles.hand.size() == 1
		and cards[shaped.card].rarity == "uncommon" and cards[shaped.card].character == Characters.MOTHBINDER
		and shaped.upgraded and shaped.vanish)
	var twin := _fight(rules, ["mothMolting"])
	twin.piles.hand.append(rules._add_card(twin, "mothNick"))
	_play(rules, twin, "mothMolting")
	_check("Metamorph follows the fight's seed", twin.piles.hand[-1].card == shaped.card)

	# Undying Rot keeps enemy Poison from wearing down.
	combat = _fight(rules, ["mothHungryBrood"])
	_play(rules, combat, "mothHungryBrood")
	combat.enemies[0].status.poison = 5
	rules.dispatch(combat, {"type": "end"})
	_check("Undying Rot holds enemy Poison", combat.enemies[0].status.poison == 5)

	# Silken Rhythm remembers the last card of the turn.
	combat = _fight(rules, ["mothSilkenRhythm", "mothNick"])
	_play(rules, combat, "mothSilkenRhythm")
	_play(rules, combat, "mothNick", 0)
	rules.dispatch(combat, {"type": "end"})
	_check("Follow remembers last turn's final card", combat.lastCardType == "attack")

	# Block from enemy Poison, and Block turned into Poison.
	combat = _fight(rules, ["mothSporeQuilt", "mothSeamRipper"])
	combat.enemies[0].status.poison = 6
	_play(rules, combat, "mothSporeQuilt")
	_check("Spore Quilt counts enemy Poison as Block", combat.player.block == cards.mothSporeQuilt.effects[0].amount + 6)
	combat.enemies[0].block = 8
	foe_hp = combat.enemies[0].hp
	_play(rules, combat, "mothSeamRipper", 0)
	_check("Seam Ripper turns Block into Poison before it hits", combat.enemies[0].status.poison == 14
		and combat.enemies[0].block == 0 and combat.enemies[0].hp == foe_hp - 7)

	# Twin makes the next card resolve twice.
	combat = _fight(rules, ["mothWingbeat", "mothNick"])
	_play(rules, combat, "mothWingbeat")
	foe_hp = combat.enemies[0].hp
	_play(rules, combat, "mothNick", 0)
	_check("Wingbeat makes the next card resolve twice", combat.enemies[0].hp == foe_hp - 12 and combat.twinNext == 0)

	# Intent damage.
	combat = _fight(rules, ["mothGuard", "mothGuard", "mothDarningLunge"])
	_play(rules, combat, "mothGuard")
	_play(rules, combat, "mothGuard")
	var intended: int = rules.intended_damage(combat, 0)
	foe_hp = combat.enemies[0].hp
	_play(rules, combat, "mothDarningLunge", 0)
	_check("Darning Lunge adds the damage the target intends", combat.enemies[0].hp == maxi(0, foe_hp - 5 - 10 - intended))

	# Potion and relic effects on cards.
	combat = _fight(rules, ["mothRotLure"])
	combat.enemies[0].status.poison = 8
	_play(rules, combat, "mothRotLure", 0)
	_check("Rot Lure puts a Festering enemy to sleep", combat.enemies[0].get("slumber", false))
	combat = _fight(rules, ["mothGatheredSilk"])
	_check("a deck with a bend card keeps the alchemy record", combat.has("alchemy"))
	_play(rules, combat, "mothGatheredSilk")
	_check("Gathered Silk keeps the hand", combat.alchemy.keepHand)
	combat = _fight(rules, ["mothNick", "mothGuard", "mothUnspool"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothGuard")
	rules.dispatch(combat, {"type": "end"})
	combat.piles.hand.append(rules._add_card(combat, "mothUnspool"))
	combat.energy = 3
	_play(rules, combat, "mothUnspool")
	_check("Unspool returns last turn's cards free", combat.piles.hand.filter(func(card): return card.get("free", false)).size() == 2)

	# Text
	_check("Mirror and Loan read plainly", Lab.effect_text(cards.mothThickDust.effects, cards).contains("bounces")
		and Lab.effect_text(cards.mothSlipstitch.effects, cards).contains("Draw 2 now, -2 next turn"))
	_check("a bend card shows its own text", Lab.effect_text(cards.mothUnspool.effects, cards).contains("return to hand"))
	var silent := []
	for id in cards:
		for effect in cards[id].effects:
			if effect.kind in Rules.CARD_EFFECTS.slice(Rules.CARD_EFFECTS.find("bend")) and Lab.effect_text([effect], cards).is_empty():
				silent.append(id)
	_check("every new kind has text", silent.is_empty())

	# Glasswright (version 129): Refract makes the next Attack hit every enemy.
	var moth_era := Content.cards(Characters.MOTH_BENDING_VERSION)
	_check("saved runs before version 129 keep the old Glasswright cards", moth_era.glassBrightSeam.type == "attack"
		and cards.glassBrightSeam.type == "skill" and moth_era.glassBrightSeam.get("introduced_in", 0) == cards.glassBrightSeam.get("introduced_in", 0))
	combat = _fight(group, ["glassPrismEdge", "glassScore", "glassScore"], "kiln_choir", Characters.GLASSWRIGHT)
	for enemy in combat.enemies:
		enemy.block = 0
	_play(group, combat, "glassPrismEdge", 0)
	var spread: Array = combat.enemies.map(func(enemy): return enemy.hp)
	_play(group, combat, "glassScore", 0)
	_check("Refract turns a single hit into a hit on every enemy", combat.enemies.size() > 1
		and range(combat.enemies.size()).all(func(index): return spread[index] - combat.enemies[index].hp == 6)
		and combat.refractNext == 0)
	spread = combat.enemies.map(func(enemy): return enemy.hp)
	_play(group, combat, "glassScore", 0)
	_check("Refract covers only the Attacks it names", spread[0] - combat.enemies[0].hp == 6
		and range(1, combat.enemies.size()).all(func(index): return spread[index] == combat.enemies[index].hp))
	combat = _fight(rules, ["glassSetMold"], "rookery", Characters.GLASSWRIGHT)
	_play(rules, combat, "glassSetMold")
	combat.piles.hand.append(rules._add_card(combat, "glassShard"))
	_play(rules, combat, "glassShard", 0)
	_check("Set the Mold makes each Shard charge a Refract", combat.refractNext == 1)
	_check("Refract reads plainly", Lab.effect_text(cards.glassBrightSeam.effects, cards).contains("hit all foes")
		and Lab.effect_text(cards.glassPrismEdge.effects, cards).contains("hits all foes"))
	var glass_run := Run.new(42, ["glassBrightSeam", "glassPrismEdge", "glassDoublePane", "glassGreatPane", "glassCrownGlass"],
		3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	glass_run.enter(glass_run.legal_rooms()[0])
	var glass_state: Dictionary = rules.start(glass_run.combat_options())
	for _step in range(60):
		if glass_state.result != null:
			break
		var choice: Dictionary = Policy.choose(rules.view(glass_state))
		if choice.is_empty() or not rules.dispatch(glass_state, choice).ok:
			rules.dispatch(glass_state, {"type": "end"})
	var glass_restored := Snapshot.restore(Snapshot.take(glass_run, glass_state.commands))
	_check("a fight with Glasswright rule-bending cards replays exactly", glass_restored.ok and glass_restored.combat == glass_state)

	# Starreader (version 130): Fate repeats an enemy's HP loss at the next dawn, and Omens can bend the next turn.
	var glass_era := Content.cards(Characters.GLASS_BENDING_VERSION)
	_check("saved runs before version 130 keep the old Starreader cards", glass_era.starShatter.type == "attack"
		and cards.starShatter.type == "skill")
	combat = _fight(rules, ["starNorthPin"], "rookery", Characters.STARREADER)
	_play(rules, combat, "starNorthPin", 0)
	rules._strike(combat, combat.player, [0], 10)
	_check("Fate tracks the HP the enemy loses after the mark", combat.enemies[0].get("fated", -1) > 0
		and combat.enemies[0].fate_cap == 8)
	rules.dispatch(combat, {"type": "end"})
	var fates: Array = combat.events.filter(func(event): return event.kind == "fate")
	_check("Fate strikes at dawn for its cap and clears", fates.size() == 1 and fates[0].amount == 8
		and not combat.enemies[0].has("fated"))
	combat = _fight(rules, ["starVesper"], "rookery", Characters.STARREADER)
	_play(rules, combat, "starVesper", 0)
	rules.dispatch(combat, {"type": "end"})
	_check("an Omen can bend the next turn: Escapement twins the first card at dawn", int(combat.get("twinNext", 0)) == 1)
	var star_run := Run.new(42, ["starNorthPin", "starVesper", "starGrandCross", "starOvertake", "starLevee"],
		3, 0, Run.VERSION, Characters.STARREADER)
	star_run.enter(star_run.legal_rooms()[0])
	var star_state: Dictionary = rules.start(star_run.combat_options())
	for _step in range(60):
		if star_state.result != null:
			break
		var pick: Dictionary = Policy.choose(rules.view(star_state))
		if pick.is_empty() or not rules.dispatch(star_state, pick).ok:
			rules.dispatch(star_state, {"type": "end"})
	var star_restored := Snapshot.restore(Snapshot.take(star_run, star_state.commands))
	_check("a fight with Starreader rule-bending cards replays exactly", star_restored.ok and star_restored.combat == star_state)

	# Bellkeeper (version 131): Peals that twin, swapped Block, stolen Strength and tolls that turn enemies.
	var star_era := Content.cards(Characters.STAR_BENDING_VERSION)
	_check("saved runs before version 131 keep the old Bellkeeper cards", star_era.deepToll.effects[0].kind == "attack_heavy"
		and cards.deepToll.effects.any(func(effect): return effect.kind == "turncoat"))
	combat = _fight(rules, ["breachPlate", "changeRinger", "bellowsRam"], "rookery", Characters.BELLKEEPER)
	combat.player.block = 0
	combat.enemies[0].block = 10
	combat.enemies[0].hp = 80
	combat.enemies[0].maxHp = 80
	_play(rules, combat, "breachPlate", 0)
	_check("Breach Plate trades Block with the enemy, then adds its own", combat.player.block == 14 and combat.enemies[0].block == 0)
	_play(rules, combat, "changeRinger", 0)
	_play(rules, combat, "bellowsRam", 0)
	_check("a Peal can twin the next card: Bellows Ram steals Strength twice", int(combat.player.status.strength) == 2)
	var bell_run := Run.new(42, ["changeRinger", "bellowsRam", "deepToll", "grandsire", "ropeSally", "ratchetStep"],
		3, 0, Run.VERSION, Characters.BELLKEEPER)
	bell_run.enter(bell_run.legal_rooms()[0])
	var bell_state: Dictionary = rules.start(bell_run.combat_options())
	for _step in range(60):
		if bell_state.result != null:
			break
		var move: Dictionary = Policy.choose(rules.view(bell_state))
		if move.is_empty() or not rules.dispatch(bell_state, move).ok:
			rules.dispatch(bell_state, {"type": "end"})
	var bell_restored := Snapshot.restore(Snapshot.take(bell_run, bell_state.commands))
	_check("a fight with Bellkeeper rule-bending cards replays exactly", bell_restored.ok and bell_restored.combat == bell_state)

	# Tougher enemies (version 132).
	var plain_fight: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": ["closeShutters"]})
	var tough_fight: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": ["closeShutters"], "enemyHpPercent": 130})
	var scaled: bool = plain_fight.enemies.size() == tough_fight.enemies.size()
	for index in range(plain_fight.enemies.size()):
		var expected: int = (int(plain_fight.enemies[index].maxHp) * 130 + 50) / 100
		scaled = scaled and tough_fight.enemies[index].maxHp == expected and tough_fight.enemies[index].hp == expected
	_check("enemyHpPercent scales every enemy's HP with rounding", scaled
		and rules.setup_error({"seed": 7, "encounter": "rookery", "deck": ["closeShutters"], "enemyHpPercent": 99}) == "Invalid enemy HP percent")
	var old_run := Run.new(42, [], 3, 0, Characters.BELL_BENDING_VERSION, Characters.GLASSWRIGHT)
	old_run.enter(old_run.legal_rooms()[0])
	var new_run := Run.new(42, [], 3, 0, Characters.TOUGH_ENEMIES_VERSION, Characters.GLASSWRIGHT)
	new_run.enter(new_run.legal_rooms()[0])
	_check("version 132 runs face tougher enemies and older saves do not", not old_run.combat_options().has("enemyHpPercent")
		and new_run.combat_options().enemyHpPercent == Run.ENEMY_HP_PERCENT
		and new_run.combat_options().enemyAttackBonus == old_run.combat_options().enemyAttackBonus + Run.ENEMY_ATTACK_EXTRA)
	_check("version 132 evens starting HP and keeps the Bellkeeper at 64",
		Characters.starting_max_hp(Characters.BELLKEEPER, Characters.TOUGH_ENEMIES_VERSION) == 64
		and Characters.starting_max_hp(Characters.MOTHBINDER, Characters.TOUGH_ENEMIES_VERSION) == Characters.starting_max_hp(Characters.MOTHBINDER, Characters.BELL_BENDING_VERSION) - 10
		and Characters.starting_max_hp(Characters.STARREADER, Run.VERSION) == Characters.starting_max_hp(Characters.STARREADER, Characters.BELL_BENDING_VERSION) + 12)
	# Version 140 retunes the curve again (see test_enemy_traits), so this pins the version 133 numbers.
	var curve_run := Run.new(42, [], 3, 0, Characters.ACT_HEAL_VERSION, Characters.GLASSWRIGHT)
	curve_run.enter(curve_run.legal_rooms()[0])
	var by_act := []
	for act in [0, 1, 2]:
		curve_run.state.act = act
		var curve_options: Dictionary = curve_run.combat_options()
		by_act.append([curve_options.enemyHpPercent, curve_options.enemyAttackBonus - old_run.combat_options().enemyAttackBonus])
	_check("version 133 makes each act tougher than the one before", by_act == [[100, 0], [130, 1], [200, 4]]
		and new_run.combat_options().enemyHpPercent == Run.ENEMY_HP_PERCENT)
	_check("version 133 trims the Mothbinder to 42 HP and keeps the Bellkeeper at 64",
		Characters.starting_max_hp(Characters.MOTHBINDER, Run.VERSION) == 42
		and Characters.starting_max_hp(Characters.MOTHBINDER, Characters.TOUGH_ENEMIES_VERSION) == 46
		and Characters.starting_max_hp(Characters.BELLKEEPER, Run.VERSION) == 64)

	# Saves
	var run := Run.new(42, ["mothSwarm", "mothMolting", "mothWingbeat", "mothSlipstitch", "mothThickDust", "mothUnspool"],
		3, 0, Run.VERSION, Characters.MOTHBINDER)
	run.enter(run.legal_rooms()[0])
	var state: Dictionary = rules.start(run.combat_options())
	for _step in range(60):
		if state.result != null:
			break
		var action: Dictionary = Policy.choose(rules.view(state))
		if action.is_empty() or not rules.dispatch(state, action).ok:
			rules.dispatch(state, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(run, state.commands))
	_check("a fight with rule-bending cards replays exactly", restored.ok and restored.combat == state)
	_check("every rule-bending check ran", checks == EXPECTED_CHECKS - 1)
	print("Rule-bending checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)
