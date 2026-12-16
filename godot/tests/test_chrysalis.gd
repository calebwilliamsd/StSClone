extends SceneTree

# Checks the Mothbinder's Chrysalis (version 137): wrapping, Silk, ageing and the three hatched forms,
# Nets and Stolen Dreams, the new card pool and starter deck, the retired older pool, and that older
# runs keep their cards.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Chrysalis = preload("res://scripts/chrysalis_cards.gd")
const Lab = preload("res://scripts/combat_lab.gd")

const DECK := ["wingJab", "wingJab", "wingJab", "wingJab", "wingJab",
	"silkGuard", "silkGuard", "silkGuard", "silkGuard", "silkGuard"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, deck := DECK, enemy_hp := 200, character := Characters.MOTHBINDER) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": [],
		"potions": [], "hp": 50, "maxHp": 62, "character": character})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	# The checks count Silk from zero; _wrap_checks covers the Silk a fight starts with.
	if state.has("chrysalis"):
		state.chrysalis.silk = 0
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _give(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card_id, upgraded)
	state.piles.hand.append(instance)
	return instance

func _play(rules: Rules, state: Dictionary, instance: Dictionary, aim: Variant = null) -> bool:
	if aim == null and rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Puts a fresh copy of the card in hand and plays it, with plenty of Energy.
func _give_and_play(rules: Rules, state: Dictionary, card_id: String, upgraded := false) -> bool:
	var instance := _give(rules, state, card_id, upgraded)
	state.energy = 9
	return _play(rules, state, instance)

func _enemy_hp(state: Dictionary) -> int:
	return state.enemies.reduce(func(total, enemy): return total + int(enemy.hp), 0)

# Ends the turn with every enemy asleep, so the hero takes no damage and the Chrysalis ages once.
func _quiet_turn(rules: Rules, state: Dictionary) -> void:
	for enemy in state.enemies:
		enemy["slumber"] = true
	rules.dispatch(state, {"type": "end"})

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_pool_checks()
	_wrap_checks(rules)
	_form_checks(rules)
	_net_checks(rules)
	_card_checks(rules)
	_run_checks()
	print("test_chrysalis: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _pool_checks() -> void:
	var cards := Content.cards()
	var pool := Chrysalis.cards()
	var counts := {"basic": 0, "common": 0, "uncommon": 0, "rare": 0}
	var drafted := 0
	for id in pool:
		var card: Dictionary = cards[id]
		_check(card.get("introduced_in") == Characters.MOTH_CHRYSALIS_VERSION, id + " arrives with the Chrysalis")
		_check(card.get("character") == Characters.MOTHBINDER, id + " belongs to the Mothbinder")
		_check(card.get("chrysalis", false), id + " is a Chrysalis card")
		_check(not card.has("retired_in"), id + " is not retired")
		if card.get("combat_only", false):
			continue
		drafted += 1
		counts[card.rarity] += 1
		_check(card.has("upgrade") and not card.upgrade.effects.is_empty(), id + " has an upgrade")
		_check(int(card.cost) <= 2, id + " costs 2 or less")
	_check(drafted >= 30 and drafted <= 34, "the Chrysalis pool has 30 to 34 cards: %d" % drafted)
	_check(counts.basic == 2 and counts.common == 11 and counts.uncommon == 13 and counts.rare == 6, "rarities: " + str(counts))
	var cheap := pool.keys().filter(func(id): return not pool[id].get("combat_only", false) and int(pool[id].cost) <= 1).size()
	_check(cheap * 10 >= drafted * 8, "most cards cost 0 or 1: %d of %d" % [cheap, drafted])
	for id in ["mothNick", "mothGuard", "mothWingbeat", "mothHatching", "mothImago"]:
		_check(cards[id].get("retired_in") == Characters.MOTH_CHRYSALIS_VERSION, id + " leaves new runs")
	for id in cards:
		if cards[id].get("character") == Characters.STARREADER:
			_check(not cards[id].has("retired_in") or cards[id].retired_in != Characters.MOTH_CHRYSALIS_VERSION,
				"Starreader cards stay")
			break
	_check(Content.starting_deck(Characters.MOTHBINDER, true, true, Characters.MOTH_CHRYSALIS_VERSION) == Chrysalis.starting_deck(),
		"the new starter deck")
	_check(Content.starting_deck(Characters.MOTHBINDER, true, true, Characters.BELL_TOWER_VERSION).has("mothNick"),
		"older starter deck kept")
	_check(Characters.LATEST_VERSION >= Characters.MOTH_CHRYSALIS_VERSION, "the latest version includes the Chrysalis")
	for id in ["wingJab", "silkGuard"]:
		_check(id in Characters.profile(Characters.MOTHBINDER).starter_basics, id + " is a starter basic")

func _wrap_checks(rules: Rules) -> void:
	var state := _fight(rules)
	_check(state.has("chrysalis") and state.chrysalis.slots.is_empty(), "a Mothbinder with Chrysalis cards has an empty Chrysalis")
	var opening: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": DECK, "relics": [], "potions": [],
		"character": Characters.MOTHBINDER})
	_check(opening.chrysalis.silk == Rules.CHRYSALIS_START_SILK and Rules.CHRYSALIS_START_SILK == 1, "a fight starts with 1 Silk")
	_check(not _fight(rules, ["mothNick", "mothGuard"]).has("chrysalis"), "an older deck has no Chrysalis")
	_check(not _fight(rules, ["clapperStrike", "tollGuard"], 200, Characters.BELLKEEPER).has("chrysalis"),
		"only the Mothbinder has a Chrysalis")

	# A paid wrap costs 1 Energy, once per turn.
	state = _fight(rules)
	state.energy = 3
	var first: Dictionary = state.piles.hand[0]
	_check(rules.dispatch(state, {"type": "wrap", "uid": first.uid}).ok, "wrap a card from hand")
	_check(state.energy == 2 and state.chrysalis.slots.size() == 1 and not state.piles.hand.has(first), "the wrap cost 1 Energy")
	_check(not rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid}).ok, "only one paid wrap a turn")
	_check(not rules.dispatch(state, {"type": "hatch", "slot": 0}).ok, "a card wrapped this turn cannot hatch")
	# Silk pays for more wraps.
	state.chrysalis.silk = 2
	_check(rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid}).ok, "Silk pays for a wrap")
	_check(state.energy == 2 and state.chrysalis.silk == 1, "the Silk wrap is free")
	_check(rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid}).ok, "a third wrap")
	_check(not rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid}).ok, "the Chrysalis holds 3 cards")
	var power := _give(rules, state, "deepSleep")
	state.chrysalis.slots.pop_back()
	_check(not rules.dispatch(state, {"type": "wrap", "uid": power.uid}).ok, "Powers cannot be wrapped")
	var seen: Dictionary = rules.view(state)
	_check(seen.has("chrysalis") and seen.chrysalis.slots.size() == 2 and not seen.chrysalis.can_wrap, "the view shows the Chrysalis")
	state.chrysalis.silk = 1
	_check(rules.view(state).chrysalis.can_wrap, "with Silk another wrap is ready")

	# Turn starts age the wrapped cards, and the forms follow the age.
	state = _fight(rules)
	state.energy = 3
	var jab := _give(rules, state, "wingJab")
	rules.dispatch(state, {"type": "wrap", "uid": jab.uid})
	_quiet_turn(rules, state)
	_check(state.chrysalis.slots[0].age == 1 and rules.view(state).chrysalis.slots[0].form == "quick", "one turn: Quick")
	_check(not state.chrysalis.paid and state.energy == 3, "the paid wrap is ready again")
	_quiet_turn(rules, state)
	_check(rules.view(state).chrysalis.slots[0].form == "heavy", "two turns: Heavy")
	_check(rules.dispatch(state, {"type": "hatch", "slot": 0}).ok, "hatch a Heavy card")
	_check(state.piles.hand.has(jab) and jab.form == "heavy" and state.chrysalis.hatched == 1, "it hatches into the hand")
	var before := _enemy_hp(state)
	state.energy = 3
	_play(rules, state, jab)
	_check(before - _enemy_hp(state) == 9, "Heavy Wing Jab deals 9: %d" % (before - _enemy_hp(state)))
	_check(state.piles.discard.has(jab) and jab.form == "heavy", "the Heavy form lasts the fight")

	# A Ghost hatches by itself after three turns.
	state = _fight(rules)
	state.energy = 3
	var guard := _give(rules, state, "silkGuard")
	rules.dispatch(state, {"type": "wrap", "uid": guard.uid})
	for _turn in range(3):
		_quiet_turn(rules, state)
	_check(state.chrysalis.slots.is_empty() and state.piles.hand.has(guard) and guard.form == "ghost", "three turns: a Ghost hatches")

func _form_checks(rules: Rules) -> void:
	# Quick costs 1 less.
	var state := _fight(rules)
	var jab := _give(rules, state, "wingJab")
	jab["form"] = "quick"
	_check(rules._card_of(jab).cost == 0, "Quick Wing Jab costs 0")
	state.energy = 0
	_check(_play(rules, state, jab), "Quick Wing Jab plays with no Energy")
	# Heavy raises damage and Block by half, rounded up.
	var guard := _give(rules, state, "silkGuard")
	guard["form"] = "heavy"
	_check(rules._card_of(guard).effects[0].amount == 8, "Heavy Silk Guard gives 8 Block")
	# A Heavy card wrapped again and hatched after one turn stays Heavy.
	state.chrysalis.silk = 1
	_check(rules.dispatch(state, {"type": "wrap", "uid": guard.uid}).ok, "a hatched card can be wrapped again")
	_quiet_turn(rules, state)
	var slot: int = state.chrysalis.slots.size() - 1
	_check(rules.dispatch(state, {"type": "hatch", "slot": slot}).ok and guard.form == "heavy", "a card never hatches into a weaker form")
	var shell := _give(rules, state, "cocoonShell")
	shell["form"] = "heavy"
	_check(rules._card_of(shell).effects[0].amount == 8 and rules._card_of(shell).effects[0].bonus == 5, "Heavy raises the bonus too")
	# A Ghost plays twice, then exhausts.
	state = _fight(rules)
	jab = _give(rules, state, "wingJab")
	jab["form"] = "ghost"
	var before := _enemy_hp(state)
	state.energy = 3
	_play(rules, state, jab)
	_check(before - _enemy_hp(state) == 12 and state.energy == 2, "a Ghost plays twice for one cost")
	_check(state.piles.exhaust.has(jab), "a Ghost exhausts")
	# Ghost Silk keeps the next Ghost, and Long Night plays it three times.
	state = _fight(rules)
	_give_and_play(rules, state, "ghostSilk")
	_give_and_play(rules, state, "longNight")
	jab = _give(rules, state, "wingJab")
	jab["form"] = "ghost"
	before = _enemy_hp(state)
	_play(rules, state, jab)
	_check(before - _enemy_hp(state) == 18, "Long Night: a Ghost plays three times")
	_check(state.piles.discard.has(jab) and state.chrysalis.ghost_keep == 0, "Ghost Silk keeps the Ghost")

func _net_checks(rules: Rules) -> void:
	var state := _fight(rules)
	var target := -1
	for index in range(state.enemies.size()):
		var damage := rules.net_damage(state, index)
		if damage >= 0 and damage <= 8:
			target = index
			break
	_check(target >= 0, "the test fight has an enemy attacking for 8 or less")
	if target < 0:
		return
	var stolen := rules.net_damage(state, target)
	var net := _give(rules, state, "nightmareNet")
	state.energy = 3
	rules.dispatch(state, {"type": "play", "uid": net.uid, "target": target})
	_check(state.enemies[target].get("slumber", false), "the Net stops the attack")
	_check(state.chrysalis.slots.size() == 1 and state.chrysalis.slots[0].instance.dream == stolen, "the attack is wrapped as a dream")
	var hp: int = state.player.hp
	rules.dispatch(state, {"type": "end"})
	_check(state.chrysalis.slots.size() == 1, "the dream waits in the Chrysalis")
	rules.dispatch(state, {"type": "hatch", "slot": 0})
	var dream: Dictionary = state.piles.hand[-1]
	_check(dream.card == Rules.STOLEN_DREAM and dream.form == "quick" and rules._card_of(dream).cost == 0, "the dream hatches Quick")
	var before := _enemy_hp(state)
	_play(rules, state, dream, _living(state))
	_check(before - _enemy_hp(state) == stolen, "the dream deals the stolen damage: %d" % stolen)
	_check(state.piles.exhaust.has(dream), "a Stolen Dream exhausts")
	_check(state.chrysalis.stolen_turn, "a stolen dream hatched this turn")
	_check(state.player.hp <= hp, "the hero still took the other attacks")

	# A Net does nothing to an attack over its cap.
	state = _fight(rules)
	state.enemyAttackBonus = 30
	net = _give(rules, state, "nightmareNet")
	state.energy = 3
	var attacker := -1
	for index in range(state.enemies.size()):
		if rules.net_damage(state, index) > 8:
			attacker = index
	if attacker >= 0:
		rules.dispatch(state, {"type": "play", "uid": net.uid, "target": attacker})
		_check(not state.enemies[attacker].get("slumber", false) and state.chrysalis.slots.is_empty(), "too big an attack is not Netted")

	# Dream Feast hatches dreams as Ghosts, and Dream Eater doubles them.
	state = _fight(rules)
	_give_and_play(rules, state, "dreamFeast")
	_give_and_play(rules, state, "dreamEater")
	var made := rules._add_card(state, Rules.STOLEN_DREAM)
	made["dream"] = 5
	rules._wrap_instance(state, made)
	state.chrysalis.slots[0].age = 1
	rules.dispatch(state, {"type": "hatch", "slot": 0})
	_check(made.form == "ghost", "Dream Feast: the dream is a Ghost")
	before = _enemy_hp(state)
	_play(rules, state, made, _living(state))
	_check(before - _enemy_hp(state) == 20, "Dream Eater doubles a Ghost dream: %d" % (before - _enemy_hp(state)))

func _card_checks(rules: Rules) -> void:
	# Spin gives Silk and draws.
	var state := _fight(rules)
	var hand: int = state.piles.hand.size()
	_give_and_play(rules, state, "spin")
	_check(state.chrysalis.silk == 1 and state.piles.hand.size() == hand + 1, "Spin: 1 Silk and draw 1")

	# Flutter wraps itself, and does not when the Chrysalis is full.
	state = _fight(rules)
	_give_and_play(rules, state, "flutter")
	_check(state.chrysalis.slots.size() == 1 and state.chrysalis.slots[0].instance.card == "flutter", "Flutter wraps itself")
	for _step in range(2):
		_give_and_play(rules, state, "flutter")
	_give_and_play(rules, state, "flutter")
	_check(state.chrysalis.slots.size() == 3 and state.piles.discard.any(func(item): return item.card == "flutter"),
		"a full Chrysalis sends Flutter to the discard pile")

	# Cocoon Shell and Weight of Sleep count wrapped cards.
	state = _fight(rules)
	state.chrysalis.silk = 2
	rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid})
	rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid})
	var block := int(state.player.block)
	_give_and_play(rules, state, "cocoonShell")
	_check(int(state.player.block) - block == 11, "Cocoon Shell: 5 + 3 per wrapped card")
	var before := _enemy_hp(state)
	_give_and_play(rules, state, "weightOfSleep")
	_check(before - _enemy_hp(state) == 16, "Weight of Sleep: 6 + 5 per wrapped card")

	# Lullaby and Torpor age the wrapped cards; Silk Thread gives a head start.
	_give_and_play(rules, state, "lullaby")
	_check(state.chrysalis.slots.all(func(slot): return slot.age == 1), "Lullaby ages every wrapped card")
	state = _fight(rules)
	_give_and_play(rules, state, "silkThread")
	rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid})
	_check(state.chrysalis.slots[0].age == 1, "Silk Thread: the next wrap starts 1 turn old")
	_check(rules.dispatch(state, {"type": "hatch", "slot": 0}).ok, "so it can hatch at once")

	# Moth Cloud counts hatches; Wingclap and Night Terror read this turn's hatches.
	state = _fight(rules)
	state.chrysalis.hatched = 3
	state.chrysalis.hatched_turn = 1
	before = _enemy_hp(state)
	_give_and_play(rules, state, "mothCloud")
	_check(before - _enemy_hp(state) == 18, "Moth Cloud: 6 + 4 per hatch")
	hand = state.piles.hand.size()
	_give_and_play(rules, state, "wingclap")
	_check(state.piles.hand.size() == hand + 2, "Wingclap draws 2 after a hatch")
	state.chrysalis.stolen_turn = true
	before = _enemy_hp(state)
	_give_and_play(rules, state, "nightTerror")
	_check(before - _enemy_hp(state) == 16, "Night Terror doubles after a stolen dream")

	# Pale Swarm and Restless Wings answer a hatch; Early Molt and Metamorphosis hatch at once.
	state = _fight(rules)
	_give_and_play(rules, state, "paleSwarm")
	_give_and_play(rules, state, "restlessWings")
	state.chrysalis.silk = 3
	for _step in range(3):
		rules.dispatch(state, {"type": "wrap", "uid": _give(rules, state, "wingJab").uid})
	before = _enemy_hp(state)
	hand = state.piles.hand.size()
	_give_and_play(rules, state, "earlyMolt")
	var living: int = state.enemies.filter(func(enemy): return enemy.hp > 0).size()
	_check(before - _enemy_hp(state) == 5 * living, "Pale Swarm hits every enemy on a hatch")
	_check(state.piles.hand.size() == hand + 3, "Early Molt hatches one and Restless Wings draws two")
	_check(state.piles.hand.any(func(item): return item.get("form", "") == "quick"), "Early Molt hatches Quick")
	_give_and_play(rules, state, "metamorphosis")
	_check(state.chrysalis.slots.is_empty() and state.chrysalis.hatched == 3, "Metamorphosis hatches every wrapped card")
	_check(state.piles.hand.filter(func(item): return item.get("form", "") == "ghost").size() == 2, "as Ghosts")

	# Deep Sleep guards for each wrapped card, and Silkmother gives Silk at the turn start.
	state = _fight(rules)
	_give_and_play(rules, state, "deepSleep")
	_give_and_play(rules, state, "silkmother")
	rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid})
	_quiet_turn(rules, state)
	_check(int(state.player.block) >= 2 and state.chrysalis.silk == 1, "Deep Sleep Block and Silkmother Silk")

	# Puppeteer Nets a small attack at the turn start.
	state = _fight(rules)
	_give_and_play(rules, state, "puppeteer")
	state.chrysalis.puppeteer = 30
	_quiet_turn(rules, state)
	_check(state.chrysalis.slots.any(func(slot): return slot.instance.card == Rules.STOLEN_DREAM), "Puppeteer Nets an attack")

	# Every card in the pool can be played without errors.
	for id in Chrysalis.cards():
		for upgraded in [false, true]:
			state = _fight(rules)
			_check(_give_and_play(rules, state, id, upgraded), "%s%s plays" % [id, "+" if upgraded else ""])

	# Each form is named on screen.
	var shown := {"slots": [{"card": "wingJab", "name": "Wing Jab", "age": 2, "form": "heavy", "dream": 0}],
		"silk": 1, "paid": false, "hatched": 0, "can_wrap": true}
	_check(Lab.chrysalis_text(shown).contains("Heavy") and Lab.chrysalis_text(shown).contains("Silk 1"), "the hero panel names the form")
	var CombatCard := load("res://scripts/combat_card.gd")
	for form in ["quick", "heavy", "ghost"]:
		_check(CombatCard.keyword_tags({"form": form}).has(form.capitalize()), "a hatched card shows " + form)

func _run_checks() -> void:
	var run := Run.new(9, [], 3, 0, Characters.MOTH_CHRYSALIS_VERSION, Characters.MOTHBINDER)
	_check(run.state.deck.map(func(entry): return entry.card if entry is Dictionary else entry) == Chrysalis.starting_deck(),
		"a new run starts with the Chrysalis deck")
	_check(run.state.maxHp == Characters.starting_max_hp(Characters.MOTHBINDER, Characters.BELL_TOWER_VERSION),
		"the Mothbinder keeps its maximum HP")
	var offered: Array = run._draftable_cards(Characters.MOTHBINDER)
	_check(offered.size() >= 28, "rewards draw from the Chrysalis pool: %d" % offered.size())
	_check(offered.all(func(id): return Content.cards()[id].get("chrysalis", false)), "rewards offer only Chrysalis cards")
	_check(not offered.has(Rules.STOLEN_DREAM), "Stolen Dreams are never offered")
	var old := Run.new(9, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.MOTHBINDER)
	var old_offer: Array = old._draftable_cards(Characters.MOTHBINDER)
	_check(old_offer.has("mothWingbeat") and not old_offer.has("flutter"), "an older run keeps its own pool")
	_check(old.state.deck.any(func(entry): return (entry.card if entry is Dictionary else entry) == "mothNick"),
		"an older run keeps its own starter deck")
