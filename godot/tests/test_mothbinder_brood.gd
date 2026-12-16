extends SceneTree

# Checks the Mothbinder rework: Patterns, Pupate, Spread, Spore Count and the cards that count them.
const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Lab = preload("res://scripts/combat_lab.gd")

const EXPECTED_CHECKS := 27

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

# Starts a fight with exactly these cards in hand, in this order.
func _fight(rules: RefCounted, hand: Array, encounter := "rookery") -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": encounter, "character": Characters.MOTHBINDER,
		"deck": hand + ["mothGuard", "mothGuard", "mothGuard", "mothGuard", "mothGuard"], "openingHandSize": 0})
	combat.piles.hand = []
	for id in hand:
		combat.piles.hand.append(rules._add_card(combat, id))
	combat.energy = 9
	return combat

func _initialize() -> void:
	# These checks cover the Brood cards as they stood before the rule-bending rework (version 128).
	var cards := Content.cards(Characters.KINDRED_RELICS_VERSION)
	var rules := Rules.new(cards)
	_check("the reworked cards are valid", rules.validation_error.is_empty())
	var owned: Array = cards.keys().filter(func(id): return cards[id].get("character") == Characters.MOTHBINDER and not cards[id].get("combat_only", false) and id not in ["mothNick", "mothGuard"] and cards[id].get("introduced_in", 0) < Characters.MOTH_CHRYSALIS_VERSION)
	var counts := {"common": 0, "uncommon": 0, "rare": 0}
	for id in owned:
		counts[cards[id].rarity] += 1
	_check("the rework keeps every card id, with 31 common, 27 uncommon and 15 rare",
		owned.size() == 73 and counts == {"common": 31, "uncommon": 27, "rare": 15})
	var old := Content.cards(Characters.MOTHBINDER_BROOD_VERSION - 1)
	_check("saved runs before the rework keep the old cards", old.mothSealedHem.name == "Sealed Hem"
		and cards.mothSealedHem.name == "Threadbare" and old.mothTension.effects[0].kind == "status")

	# Patterns
	var combat := _fight(rules, ["mothNick", "mothGuard", "mothAwl"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothGuard")
	_check("Attack then Skill completes Awl Thrust's Pattern", _play(rules, combat, "mothAwl", 0)
		and combat.enemies[0].status.vulnerable == 2 and combat.patterns == 1 and combat.patternsFight == 1)
	combat = _fight(rules, ["mothGuard", "mothNick", "mothAwl"])
	_play(rules, combat, "mothGuard")
	_play(rules, combat, "mothNick", 0)
	_check("the wrong order misses the Pattern", _play(rules, combat, "mothAwl", 0)
		and combat.enemies[0].status.vulnerable == 0 and combat.patterns == 0)
	combat = _fight(rules, ["mothNick", "mothNick", "mothNick", "mothLongStitch"])
	var hp: int = combat.enemies[1].hp
	_play(rules, combat, "mothNick", 1)
	_play(rules, combat, "mothNick", 1)
	_check("the latest card types are tracked", combat.turnTypes == ["attack", "attack"])
	_play(rules, combat, "mothNick", 1)
	var long: Dictionary = cards.mothLongStitch.effects[0]
	_check("Long Stitch counts no Patterns when none were completed", _play(rules, combat, "mothLongStitch", 1)
		and hp - combat.enemies[1].hp == 6 * 3 + long.amount)
	combat = _fight(rules, ["mothNick", "mothNick", "mothNightDust", "mothLongStitch"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothNightDust")
	combat.enemies[0].hp = 60
	hp = combat.enemies[0].hp
	var dust: Array = cards.mothNightDust.effects
	_check("Night Dust completes Attack → Attack and Long Stitch adds its bonus for it",
		combat.enemies[0].status.poison == dust[0].amount + dust[1].effects[0].amount
		and _play(rules, combat, "mothLongStitch", 0) and hp - combat.enemies[0].hp == long.amount + long.bonus)
	combat = _fight(rules, ["mothTension", "mothWeaversCount", "mothSilkenRhythm", "mothLantern", "mothNick", "mothGuard", "mothAwl"])
	for id in ["mothTension", "mothWeaversCount", "mothSilkenRhythm", "mothLantern"]:
		_play(rules, combat, id)
	combat.energy = 3
	var hand_before: int = combat.piles.hand.size()
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothGuard")
	_play(rules, combat, "mothAwl", 0)
	var rhythm: int = cards.mothSilkenRhythm.effects[0].effects[0].amount
	var loom: int = cards.mothLantern.effects[0].effects[0].amount
	_check("each Pattern Power answers a completed Pattern", combat.energy == 0 + 1
		and combat.player.block == 5 + rhythm and combat.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.poison == loom)
		and combat.piles.hand.size() == hand_before - 3 + 1)

	# Spore Count
	combat = _fight(rules, ["mothDustCloak", "mothBlightBarb", "mothNick", "mothSlipstitch", "mothStitch"])
	_play(rules, combat, "mothDustCloak")
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothBlightBarb", 0)
	_check("a Poison card counts as any type", combat.lastCardType == "wild" and combat.turnTypes.back() == "wild"
		and Rules.follow_ready("skill", "wild"))
	hand_before = combat.piles.hand.size()
	_check("so Attack then a Poison card completes Attack → Skill", _play(rules, combat, "mothSlipstitch")
		and combat.patterns == 1 and combat.piles.hand.size() == hand_before + 1)

	# Pupate
	combat = _fight(rules, ["mothNick", "mothPupalShell", "mothImago"])
	_play(rules, combat, "mothNick", 0)
	_check("Pupal Shell sets the top discard aside", _play(rules, combat, "mothPupalShell")
		and combat.cocoons.size() == 1 and combat.cocoons[0].instance.card == "mothNick"
		and combat.piles.discard.all(func(card): return card.card != "mothNick"))
	rules.dispatch(combat, {"type": "end"})
	_check("it waits through the next turn", combat.cocoons.size() == 1 and _hand(rules, combat, "mothNick").is_empty()
		or combat.piles.hand.filter(func(card): return card.get("free", false)).is_empty())
	rules.dispatch(combat, {"type": "end"})
	var nick: Array = combat.piles.hand.filter(func(card): return card.get("free", false))
	_check("then returns upgraded and free", combat.cocoons.is_empty() and nick.size() == 1 and nick[0].upgraded
		and rules._card_of(nick[0]).cost == 0 and combat.emerged == 1)
	var view_card: Dictionary = rules.view(combat).hand.filter(func(card): return card.uid == nick[0].uid)[0]
	_check("the hand shows its free cost and upgraded name", view_card.cost == 0 and view_card.name == "Nick+")
	combat.energy = 0
	_check("a free card plays with no Energy", rules.dispatch(combat, {"type": "play", "uid": nick[0].uid, "target": 0}).ok)
	combat.piles.hand.append(rules._add_card(combat, "mothImago"))
	combat.energy = 2
	combat.player.status.weak = 0
	hp = combat.enemies[1].hp
	var imago: Dictionary = cards.mothImago.effects[0]
	_check("Imago adds its bonus per card that emerged", _play(rules, combat, "mothImago", 1)
		and hp - combat.enemies[1].hp == imago.amount + imago.bonus)
	rules.dispatch(combat, {"type": "end"})
	_check("the free cost lasts only that turn", combat.result != null or combat.piles.hand.all(func(card): return not card.get("free", false))
		and combat.piles.discard.all(func(card): return not card.get("free", false)))
	combat = _fight(rules, ["mothNursery", "mothWideLoom", "mothNick", "mothSoftLanding"])
	_play(rules, combat, "mothNursery")
	_play(rules, combat, "mothWideLoom")
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothSoftLanding")
	rules.dispatch(combat, {"type": "end"})
	_check("Pupate 1 returns next turn, and Silk Husk and Endless Molt answer it", combat.emerged == 1
		and combat.energy == 3 + 1 and combat.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.poison >= 2)
		and combat.events.any(func(event): return event.kind == "emerge"))
	combat = _fight(rules, ["mothFinalMolt"])
	_check("Pupate with an empty discard does nothing", _play(rules, combat, "mothFinalMolt") and combat.cocoons.is_empty())

	# Plague
	var encounters := Content.encounters()
	var group := Rules.new(cards, encounters)
	combat = _fight(group, ["mothSporeRelay", "mothBloomburst"], "kiln_choir")
	var relay: Array = cards.mothSporeRelay.effects
	var dose: int = relay[0].amount
	_check("Spore Relay spreads Poison to the other enemy", _play(group, combat, "mothSporeRelay", 0)
		and combat.enemies[0].status.poison == dose and combat.enemies[1].status.poison == mini(dose, relay[1].amount))
	hp = combat.enemies[0].hp
	_check("Rot Bloom adds the target's Poison", _play(group, combat, "mothBloomburst", 0)
		and hp - combat.enemies[0].hp == cards.mothBloomburst.effects[0].amount + dose * cards.mothBloomburst.effects[0].bonus)
	combat = _fight(rules, ["mothNick", "mothGuard", "mothTack"])
	_play(rules, combat, "mothNick", 0)
	_play(rules, combat, "mothGuard")
	hp = combat.enemies[0].hp
	var tack: Dictionary = cards.mothTack.effects[0]
	_check("Tack Stitch adds its bonus per other card this turn", _play(rules, combat, "mothTack", 0)
		and hp - combat.enemies[0].hp == tack.amount + 2 * tack.bonus)

	# Text
	var text := Lab.effect_text(cards.mothAwl.effects, cards)
	_check("Pattern text names the order", text.contains("Pattern Attack → Skill"))
	_check("Pupate and Spread read plainly", Lab.effect_text(cards.mothPupalShell.effects, cards).contains("Pupate (2 turns)")
		and Lab.effect_text(cards.mothSporeRelay.effects, cards).contains("Spread up to 4 Poison")
		and Lab.effect_text(cards.mothFinalMolt.effects, cards) == "Pupate 3 cards (2 turns)")

	# Saves
	var run := Run.new(42, ["mothSealedHem", "mothFinalMolt", "mothDustCloak"], 3, 0, Run.VERSION, Characters.MOTHBINDER)
	run.enter(run.legal_rooms()[0])
	var live := Rules.new()
	var state: Dictionary = live.start(run.combat_options())
	var policy := preload("res://tests/tactical_policy.gd")
	for _step in range(40):
		if state.result != null:
			break
		var action: Dictionary = policy.choose(live.view(state))
		if action.is_empty() or not live.dispatch(state, action).ok:
			live.dispatch(state, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(run, state.commands))
	_check("a fight with the reworked cards replays exactly", restored.ok and restored.combat == state)
	_check("every rework check ran", checks == EXPECTED_CHECKS - 1)
	print("Mothbinder rework checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
