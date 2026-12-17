extends SceneTree

# Checks the engine group's boss relics: Gilded Fist, Blood Price, Second Skin and Shackle Mark.
# Each one is played in real fights for every hero: the rule it bends against a fight without it, the
# counter it grows, and how a larger counter passed in as "bossGrowth" makes it stronger. Fights with
# them replay the same from their commands, and Gilded Fist's gold reaches the run.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const EngineGroup = preload("res://scripts/boss/boss_engine.gd")
const Policy = preload("res://tests/tactical_policy.gd")
const Run = preload("res://scripts/act_run.gd")

const IDS := ["gildedFist", "bloodPrice", "secondSkin", "shackleMark"]
const HEROES := [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]
const ATTACKER := 0 # Gutter Chime opens with a 5 damage attack.
const BRACER := 1 # Lead Talon opens by gaining 2 Strength.

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

# The hero's basic Attack and basic Skill.
func _basics(hero: String) -> Array:
	var basics: Array = Characters.profile(hero).starter_basics
	return [basics[0], basics[1]]

func _deck(hero: String) -> Array:
	var basics := _basics(hero)
	var deck := []
	for _copy in range(5):
		deck.append(basics[0])
		deck.append(basics[1])
	return deck

func _fight(rules: Rules, hero: String, relics: Array, growth := {}, extra := {}, enemy_hp := 200) -> Dictionary:
	var options := {"seed": 7, "encounter": "rookery", "deck": _deck(hero), "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": hero}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	options.merge(extra, true)
	var state: Dictionary = rules.start(options)
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
		enemy.block = 0
	state.energy = 20
	return state

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := ATTACKER) -> Dictionary:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim})

func _add(rules: Rules, state: Dictionary, card: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card)
	state.piles.hand.append(instance)
	return instance

# Plays a fresh copy of the card and returns the HP the target lost to it.
func _dealt(rules: Rules, state: Dictionary, card: String, target := ATTACKER) -> int:
	var instance := _add(rules, state, card)
	state.enemies[target].block = 0
	var before: int = state.enemies[target].hp
	_check(_play(rules, state, instance, target).ok, "%s can be played" % card)
	return before - int(state.enemies[target].hp)

func _end(rules: Rules, state: Dictionary, guard := -1) -> void:
	if guard >= 0:
		state.player.block = guard
	_check(rules.dispatch(state, {"type": "end"}).ok, "the turn can end")

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _shown(rules: Rules, state: Dictionary, uid: int) -> Dictionary:
	for card in rules.view(state).hand:
		if card.uid == uid:
			return card
	return {}

func _hp_lost(state: Dictionary) -> int:
	var lost := 0
	for enemy in state.enemies:
		lost += int(enemy.maxHp) - int(enemy.hp)
	return lost

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content()
	for hero in HEROES:
		_gilded_fist(rules, hero)
		_blood_price(rules, hero)
		_second_skin(rules, hero)
		_shackle_mark(rules, hero)
		_real_fights(rules, hero)
	_blood_limits(rules)
	_skin_limits(rules)
	_shackle_limits(rules)
	_replays(rules)
	for hero in HEROES:
		_gold_reaches_run(rules, hero)

	print("test_boss_engine: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

# ---- Content ----

func _content() -> void:
	var relics := Content.relics()
	_check(EngineGroup.RULES.size() == 4 and EngineGroup.relics().size() == 4, "the engine group holds four boss relics")
	for id in IDS:
		_check(relics.has(id), id + " is in the game's relics")
		if not relics.has(id):
			continue
		var relic: Dictionary = relics[id]
		_check(relic.get("boss", false) and relic.trigger == "rule" and relic.effects == []
			and relic.introduced_in == BossRelics.VERSION, id + " is a boss rule relic")
		_check(not relic.has("character"), id + " is shared by every hero")
		_check(relic.rule.begins_with("boss_") and relic.rule in EngineGroup.RULES and relic.rule in Rules.RULE_RELICS
			and Rules.RULE_RELICS.count(relic.rule) == 1, id + " has its own fight rule")
		var sentences: int = relic.description.split(". ").size()
		_check(sentences <= 2 and relic.description.ends_with("."), id + " says what it does in two sentences at most")
		_check(relic.description.contains("Every "), id + " says how it grows")
	_check(EngineGroup.RULES.all(func(rule): return BossRelics.RULES.count(rule) == 1), "each engine boss rule is unique")

# ---- Gilded Fist ----

func _gilded_fist(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [], {}, {"gold": 200})
	var base := _dealt(rules, plain, attack)
	_check(base > 0, "%s: the basic Attack deals damage" % hero)

	var rich := _fight(rules, hero, ["gildedFist"], {}, {"gold": 200})
	_check(_dealt(rules, rich, attack) == base + 5, "%s: 200 gold makes each hit deal 5 more" % hero)
	var poor := _fight(rules, hero, ["gildedFist"], {}, {"gold": 39})
	_check(_dealt(rules, poor, attack) == base, "%s: under 40 gold adds nothing" % hero)

	# A kill pays a quarter of the enemy's max HP, and that gold counts at once.
	poor.enemies[ATTACKER].hp = 1
	_dealt(rules, poor, attack)
	_check(poor.enemies[ATTACKER].hp == 0 and int(poor.bossGold) == 50 and _growth(poor, "gildedFist") == 50,
		"%s: killing a 200 HP enemy pays 50 gold and adds 50 growth" % hero)
	_check(_dealt(rules, poor, attack, BRACER) == base + 2, "%s: the gold won counts at once (89 gold, 2 more per hit)" % hero)

	var grown := _fight(rules, hero, ["gildedFist"], {"gildedFist": 200}, {"gold": 0})
	grown.enemies[ATTACKER].hp = 1
	_dealt(rules, grown, attack)
	_check(int(grown.bossGold) == 70 and _growth(grown, "gildedFist") == 270,
		"%s: 200 growth makes a kill pay 35%% of its max HP" % hero)

# ---- Blood Price ----

func _blood_price(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var cost: int = int(rules.definitions[attack].cost)
	var plain := _fight(rules, hero, [])
	plain.energy = 0
	var held := _add(rules, plain, attack)
	_check(not _play(rules, plain, held).ok and not _shown(rules, plain, held.uid).has("blood_price"),
		"%s: without the relic a card short of Energy cannot be played" % hero)

	var state := _fight(rules, hero, ["bloodPrice"])
	var base := _dealt(rules, state, attack)
	_check(state.player.hp == 50 and _growth(state, "bloodPrice") == 0, "%s: with enough Energy no HP is paid" % hero)
	state.energy = 0
	var card := _add(rules, state, attack)
	_check(int(_shown(rules, state, card.uid).get("blood_price", 0)) == 3 * cost
		and int(_shown(rules, state, card.uid).cost) == cost, "%s: the fight view shows the HP price and the real cost" % hero)
	var before: int = state.enemies[ATTACKER].hp
	_check(_play(rules, state, card).ok, "%s: with no Energy the card is played for HP" % hero)
	_check(state.player.hp == 50 - 3 * cost and state.energy == 0 and _growth(state, "bloodPrice") == 3 * cost,
		"%s: it costs 3 HP per Energy, Energy stays at 0 and the HP paid is growth" % hero)
	_check(before - int(state.enemies[ATTACKER].hp) == base, "%s: the card resolves in full" % hero)

	# Pay until 20 HP has gone: the price falls in the same fight.
	var paid: int = 3 * cost
	while paid < 20:
		state.energy = 0
		_check(_play(rules, state, _add(rules, state, attack)).ok, "%s: another card is paid in HP" % hero)
		paid += 3 * cost
	state.energy = 0
	_check(int(_shown(rules, state, _add(rules, state, attack).uid).get("blood_price", 0)) == 2 * cost,
		"%s: after 20 HP paid the price is 2 HP per Energy" % hero)

	var grown := _fight(rules, hero, ["bloodPrice"], {"bloodPrice": 100})
	grown.energy = 0
	var cheap := _add(rules, grown, attack)
	_check(_play(rules, grown, cheap).ok and grown.player.hp == 50 - cost, "%s: large growth brings it down to 1 HP" % hero)

func _blood_limits(rules: Rules) -> void:
	# A card two Energy short costs twice as much; and the price may never take the last HP.
	var hero := Characters.BELLKEEPER
	var heavy := _two_cost(rules, hero)
	_check(not heavy.is_empty(), "the Bellkeeper has a 2 Energy card to test with")
	var state := _fight(rules, hero, ["bloodPrice"])
	state.energy = 0
	var two := _add(rules, state, heavy)
	_check(int(_shown(rules, state, two.uid).get("blood_price", 0)) == 6, "the price counts every missing Energy")
	state.energy = 1
	_check(int(_shown(rules, state, two.uid).get("blood_price", 0)) == 3 and _play(rules, state, two).ok
		and state.player.hp == 47 and state.energy == 0, "Energy on hand is spent first and only the rest is paid in HP")
	var low := _fight(rules, hero, ["bloodPrice"])
	low.energy = 0
	low.player.hp = 3
	var last := _add(rules, low, "bellHammer")
	_check(not _play(rules, low, last).ok and not _shown(rules, low, last.uid).has("blood_price"),
		"a price that would take the last HP is refused")
	low.player.hp = 4
	_check(_play(rules, low, last).ok and low.player.hp == 1, "a price that leaves 1 HP is allowed")
	# The bot reads the real cost, so it never pays HP on its own.
	var bot := _fight(rules, hero, ["bloodPrice"])
	bot.energy = 0
	bot.piles.hand = []
	_add(rules, bot, "bellHammer")
	_check(Policy.choose(rules.view(bot)).get("type") == "end", "the bot ends the turn rather than pay HP")

# A plain 2 Energy card the hero can use, with no target needed or one enemy target.
func _two_cost(rules: Rules, hero: String) -> String:
	var ids: Array = rules.definitions.keys()
	ids.sort()
	for id in ids:
		var card: Dictionary = rules.definitions[id]
		if int(card.cost) == 2 and card.type == "attack" and Characters.can_use_card(card, hero) \
				and not card.get("unplayable", false) and not card.get("combat_only", false):
			return id
	return ""

# ---- Second Skin ----

func _second_skin(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	_end(rules, plain, 30)
	var skin := _fight(rules, hero, ["secondSkin"])
	_end(rules, skin, 30)
	# Gutter Chime hits 5 into the 30 Block; 25 is kept and the 15 above 10 bursts against every enemy.
	_check(int(skin.player.block) == int(plain.player.block) + 10, "%s: Block outlasts the turn change and settles at 10" % hero)
	_check(_hp_lost(skin) - _hp_lost(plain) == 30, "%s: 15 Block bursts for 15 damage to each of two enemies" % hero)
	_check(_growth(skin, "secondSkin") == 15 and skin.player.hp == plain.player.hp, "%s: the burst adds 15 growth" % hero)

	var low := _fight(rules, hero, ["secondSkin"])
	_end(rules, low, 12)
	_check(int(low.player.block) == int(plain.player.block) + 7 and _hp_lost(low) == _hp_lost(plain)
		and _growth(low, "secondSkin") == 0, "%s: Block under the limit is simply kept" % hero)

	var grown := _fight(rules, hero, ["secondSkin"], {"secondSkin": 40})
	_end(rules, grown, 30)
	_check(_hp_lost(grown) - _hp_lost(plain) == 90 and _growth(grown, "secondSkin") == 55,
		"%s: 40 growth makes each burst point deal 3 damage" % hero)

func _skin_limits(rules: Rules) -> void:
	# The burst can win the fight before the hero's turn.
	var state := _fight(rules, Characters.MOTHBINDER, ["secondSkin"], {}, {}, 10)
	_end(rules, state, 30)
	_check(state.result == "victory", "a burst can end the fight")
	# Kept Block keeps soaking hits turn after turn.
	var keep := _fight(rules, Characters.GLASSWRIGHT, ["secondSkin"])
	_end(rules, keep, 30)
	_end(rules, keep)
	_check(keep.player.hp == 50, "the 10 Block carried from the turn before soaks Lead Talon's 8 damage")

# ---- Shackle Mark ----

func _shackle_mark(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	_end(rules, plain, 99)
	_check(int(plain.enemies[BRACER].status.strength) == 2, "%s: without the mark Lead Talon gains 2 Strength" % hero)
	var state := _fight(rules, hero, ["shackleMark"])
	_end(rules, state, 99)
	_check(int(state.enemies[BRACER].status.strength) == 0
		and int(state.player.status.strength) == int(plain.player.status.strength) + 2,
		"%s: the mark hands Lead Talon's 2 Strength to the hero" % hero)
	_check(_growth(state, "shackleMark") == 2, "%s: the 2 Strength taken is growth" % hero)

	# Block an enemy gains comes to the hero, and lasts into the hero's turn.
	var plain_block := _fight(rules, hero, [], {}, {"encounter": "corroded"})
	var block := _fight(rules, hero, ["shackleMark"], {}, {"encounter": "corroded"})
	for fight in [plain_block, block]:
		_end(rules, fight, 99)
		_end(rules, fight, 99)
	_check(int(plain_block.enemies[0].block) == 7, "%s: without the mark the Beadle keeps its 7 Block" % hero)
	_check(int(block.enemies[0].block) == 0 and int(block.player.block) == int(plain_block.player.block) + 7
		and _growth(block, "shackleMark") == 7, "%s: the Beadle's 7 Block becomes the hero's for their turn" % hero)

	var grown := _fight(rules, hero, ["shackleMark"], {"shackleMark": 45})
	var none := _fight(rules, hero, [])
	_check(int(grown.player.status.strength) == int(none.player.status.strength) + 3,
		"%s: 45 growth starts the fight with 3 Strength" % hero)

func _shackle_limits(rules: Rules) -> void:
	# Opening Block from later acts is taken before the first turn and kept for it.
	var fresh: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": _deck(Characters.STARREADER),
		"relics": ["shackleMark"], "potions": [], "character": Characters.STARREADER, "enemyStartBlock": 6})
	_check(fresh.enemies.all(func(enemy): return enemy.block == 0), "no enemy starts with Block")
	_check(int(fresh.player.block) >= 12 and _growth(fresh, "shackleMark") == 12, "the hero opens with the enemies' 12 Block")
	# Taking Strength away still works.
	var state := _fight(rules, Characters.BELLKEEPER, ["shackleMark"])
	rules._give_status(state, state.enemies[ATTACKER], "strength", -2)
	_check(int(state.enemies[ATTACKER].status.strength) == -2 and _growth(state, "shackleMark") == 0,
		"Strength an enemy loses is not touched")

# ---- Whole fights ----

# The policy plays a real fight to the end with each relic, against a fight without it.
func _run_fight(rules: Rules, hero: String, relics: Array, encounter: String, growth := {}) -> Dictionary:
	var options := {"seed": 21, "encounter": encounter, "deck": Content.starting_deck(hero, true, true, Characters.BOSS_RELICS_VERSION),
		"relics": relics, "potions": [], "character": hero, "gold": 160}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	var state: Dictionary = rules.start(options)
	for _step in range(400):
		if state.result != null:
			break
		var action := Policy.choose(rules.view(state))
		if action.is_empty() or not rules.dispatch(state, action).ok:
			break
	return state

func _real_fights(rules: Rules, hero: String) -> void:
	var plain := _run_fight(rules, hero, [], "sexton")
	var gilded := _run_fight(rules, hero, ["gildedFist"], "sexton")
	_check(gilded.result == "victory" and int(gilded.bossGold) > 0 and _growth(gilded, "gildedFist") == int(gilded.bossGold),
		"%s: a real fight with Gilded Fist is won and pays gold" % hero)
	_check(gilded.turn <= plain.turn, "%s: Gilded Fist wins the fight no slower" % hero)
	var shackle := _run_fight(rules, hero, ["shackleMark"], "sexton")
	_check(shackle.result == "victory" and _growth(shackle, "shackleMark") > 0
		and shackle.enemies.all(func(enemy): return int(enemy.status.strength) <= 0),
		"%s: a real fight with Shackle Mark takes the Sexton's Block and Strength" % hero)
	var skin := _run_fight(rules, hero, ["secondSkin"], "rookery")
	var carried := func(fight: Dictionary): return fight.events.any(func(event): return event.kind == "kept_block")
	_check(skin.result == "victory" and carried.call(skin) and not carried.call(_run_fight(rules, hero, [], "rookery")),
		"%s: a real fight with Second Skin is won, carrying Block from turn to turn" % hero)
	var blood := _run_fight(rules, hero, ["bloodPrice"], "sexton")
	_check(blood.result == plain.result, "%s: a real fight with Blood Price plays out" % hero)

# ---- Replays ----

func _replays(rules: Rules) -> void:
	for hero in HEROES:
		var options := {"seed": 11, "encounter": "corroded", "deck": _deck(hero), "relics": IDS,
			"potions": [], "character": hero, "gold": 120,
			"bossGrowth": {"gildedFist": 150, "bloodPrice": 10, "secondSkin": 25, "shackleMark": 30}}
		var state: Dictionary = rules.start(options)
		var paid := false
		for _step in range(80):
			if state.result != null:
				break
			var played := false
			for instance in state.piles.hand.duplicate():
				var card := rules._card_of(instance)
				if card.get("unplayable", false):
					continue
				# Spend down to 40 HP on Blood Price, then play only what Energy allows.
				if int(card.cost) > int(state.energy) and int(state.player.hp) < 40:
					continue
				var aim: Variant = rules._first_living(state) if rules._needs_target(card.effects, "") else null
				var answer := rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim})
				if answer.ok:
					paid = paid or state.events.any(func(event): return event.kind == "relic" and event.id == "bloodPrice")
					played = true
					break
			if not played:
				rules.dispatch(state, {"type": "end"})
		var again: Dictionary = rules.replay(options, state.commands)
		_check(state.result == "victory" and paid, "%s: a real fight with all four relics is won, paying HP for cards" % hero)
		_check(again.get("events", []) == state.events and again.get("bossGrowth", {}) == state.bossGrowth
			and again.get("bossGold", -1) == state.bossGold, "%s: the fight replays the same from its commands" % hero)
		for id in IDS:
			_check(_growth(state, id) >= int(options.bossGrowth[id]), "%s: %s never shrinks" % [hero, id])

# ---- The run ----

func _room_index(run: RefCounted) -> Dictionary:
	var index := {}
	for floor in run.state.map:
		for room in floor:
			index[room.id] = room
	return index

func _path_to_kind(run: RefCounted, kind: String) -> Array:
	var index := _room_index(run)
	var paths := []
	for room in run.state.map[0]:
		paths.append([room.id])
	while not paths.is_empty():
		var path: Array = paths.pop_front()
		var room: Dictionary = index[path[-1]]
		if room.kind == kind:
			return path
		for next_id in room.next:
			var next_path: Array = path.duplicate()
			next_path.append(next_id)
			paths.append(next_path)
	return []

# Gilded Fist's gold won in a fight lands in the run's purse, and the next fight hits harder with it.
func _gold_reaches_run(rules: Rules, hero: String) -> void:
	var run := Run.new(42, [], 3, 0, Characters.LATEST_VERSION, hero)
	run.state.relics.append("gildedFist")
	var first: Array = run.state.map[0].filter(func(room): return room.kind == "fight")
	_check(not first.is_empty() and run.enter(first[0].id).ok and run.state.phase == "combat",
		"%s: the run opens on a fight" % hero)
	if run.state.phase != "combat":
		return
	var options: Dictionary = run.combat_options()
	_check(int(options.get("gold", -1)) == int(run.state.gold), "%s: the fight knows the run's gold" % hero)
	var combat: Dictionary = rules.start(options)
	for _step in range(400):
		if combat.result != null:
			break
		if not rules.dispatch(combat, Policy.choose(rules.view(combat))).ok:
			break
	var before: int = run.state.gold
	_check(combat.result == "victory" and int(combat.bossGold) > 0, "%s: the fight is won and pays kill gold" % hero)
	_check(run.finish_combat(combat).ok and int(run.state.gold) >= before + int(combat.bossGold)
		and _growth(run.state, "gildedFist") == int(combat.bossGold), "%s: the gold and growth reach the run" % hero)
