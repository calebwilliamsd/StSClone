extends SceneTree

# Checks the four time boss relics (version 141): Stolen Hour, Endless Ribbon, Chronicle Quill and Merging Forge.
# Each one is played in a real fight for every hero: the rule it bends against a fight without it, the counter it
# grows, and how a larger counter passed in as "bossGrowth" makes it stronger. Fights with them replay exactly.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const TimeRelics = preload("res://scripts/boss/boss_time.gd")

const IDS := ["stolenHour", "endlessRibbon", "chronicleQuill", "mergingForge"]
const HEROES := [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]
const ENCOUNTER := "rookery"
const TARGET := 0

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

func _options(hero: String, relics: Array, growth := {}, memory := {}, deck := []) -> Dictionary:
	var options := {"seed": 7, "encounter": ENCOUNTER, "deck": deck if not deck.is_empty() else _deck(hero),
		"relics": relics, "potions": [], "hp": 50, "maxHp": 64, "character": hero}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	if not memory.is_empty():
		options["bossMemory"] = memory
	return options

func _fight(rules: Rules, hero: String, relics: Array, growth := {}, memory := {}, deck := []) -> Dictionary:
	var state: Dictionary = rules.start(_options(hero, relics, growth, memory, deck))
	for enemy in state.enemies:
		enemy.hp = 500
		enemy.maxHp = 500
		enemy.block = 0
	state.energy = 20
	return state

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := TARGET) -> bool:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _dealt_by(rules: Rules, state: Dictionary, instance: Dictionary, target := TARGET) -> int:
	state.enemies[target].block = 0
	var before: int = state.enemies[target].hp
	_check(_play(rules, state, instance, target), "%s can be played" % rules._card_of(instance).name)
	return before - int(state.enemies[target].hp)

func _end(rules: Rules, state: Dictionary) -> void:
	state.player.block = 999
	state.player.hp = 50
	_check(rules.dispatch(state, {"type": "end"}).ok, "the turn can end")

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _count(state: Dictionary, kind: String, first := 0) -> int:
	return state.events.slice(first).filter(func(event): return event.kind == kind).size()

func _hand_uids(state: Dictionary) -> Array:
	return state.piles.hand.map(func(instance): return instance.uid)

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content()
	for hero in HEROES:
		_stolen_hour(rules, hero)
		_endless_ribbon(rules, hero)
		_chronicle_quill(rules, hero)
		_merging_forge(rules, hero)
		_replays(rules, hero)
	print("test_boss_time: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

# ---- Content ----

func _content() -> void:
	var relics := Content.relics()
	_check(TimeRelics.RULES.size() == 4 and TimeRelics.relics().size() == 4, "the time group holds four boss relics")
	for id in IDS:
		_check(relics.has(id), id + " is in the game's relics")
		if not relics.has(id):
			continue
		var relic: Dictionary = relics[id]
		_check(relic.get("boss", false) and relic.trigger == "rule" and relic.effects == []
			and relic.introduced_in == BossRelics.VERSION, id + " is a boss rule relic")
		_check(not relic.has("character"), id + " is shared by every hero")
		_check(relic.rule.begins_with("boss_") and relic.rule in TimeRelics.RULES and Rules.RULE_RELICS.count(relic.rule) == 1,
			id + " has its own fight rule")
		_check(relic.description.split(". ").size() <= 2 and relic.description.ends_with("."),
			id + " says what it does in two sentences at most")
		_check(relic.description.contains("adds a"), id + " says how it grows")
	_check(TimeRelics.RULES.all(func(rule): return BossRelics.RULES.count(rule) == 1), "each time boss rule is unique")

# ---- Stolen Hour ----

# How many times the first enemy has taken its turn, read from its move index.
func _enemy_turns(rules: Rules, state: Dictionary, start: int) -> int:
	var size: int = rules.fights[ENCOUNTER][TARGET].moves.size()
	return posmod(int(state.enemies[TARGET].move) - start, size)

func _stolen_hour(rules: Rules, hero: String) -> void:
	var size: int = rules.fights[ENCOUNTER][TARGET].moves.size()
	var plain := _fight(rules, hero, [])
	var start: int = plain.enemies[TARGET].move
	for _turn in range(3):
		_end(rules, plain)
	_check(plain.turn == 4 and _enemy_turns(rules, plain, start) == 3 % size,
		"%s: without the hour, enemies act after each of three turns" % hero)

	var state := _fight(rules, hero, ["stolenHour"])
	start = state.enemies[TARGET].move
	_end(rules, state)
	_end(rules, state)
	_check(state.turn == 3 and _enemy_turns(rules, state, start) == 2 % size and _growth(state, "stolenHour") == 0,
		"%s: the first two turns pass as usual" % hero)
	var mark: int = state.events.size()
	_end(rules, state)
	var after: Array = state.events.slice(mark)
	var enemy_names: Array = state.enemies.map(func(enemy): return enemy.name)
	_check(state.turn == 4 and _enemy_turns(rules, state, start) == 2 % size,
		"%s: the third turn's end is stolen and the enemies do not act" % hero)
	_check(not after.any(func(event): return event.get("actor", "") in enemy_names and event.kind in ["damage", "block", "status"]),
		"%s: no enemy acts in the stolen gap" % hero)
	_check(_count(state, "boss_stolen_turn", mark) == 1 and _growth(state, "stolenHour") == 1,
		"%s: the stolen turn adds a Minute" % hero)
	_check(state.piles.hand.size() >= 5 and state.energy >= 3, "%s: the stolen turn has a fresh hand and Energy" % hero)
	_end(rules, state)
	_check(state.turn == 5 and _enemy_turns(rules, state, start) == 3 % size, "%s: the next turn's end lets enemies act" % hero)

	# Six Minutes steal every 2nd turn.
	var quick := _fight(rules, hero, ["stolenHour"], {"stolenHour": 6})
	start = quick.enemies[TARGET].move
	_end(rules, quick)
	var normal_energy: int = quick.energy
	_end(rules, quick)
	_check(quick.turn == 3 and _enemy_turns(rules, quick, start) == 1 % size and _growth(quick, "stolenHour") == 7,
		"%s: with 6 Minutes, every 2nd turn is stolen" % hero)
	_check(quick.energy == normal_energy, "%s: 7 Minutes add no Energy yet" % hero)
	_end(rules, quick)
	_end(rules, quick)
	_check(_enemy_turns(rules, quick, start) == 2 % size and _growth(quick, "stolenHour") == 8,
		"%s: a shrunken period never steals twice in a row" % hero)

	# Each 6 Minutes past every 2nd turn add Energy to stolen turns.
	var rich := _fight(rules, hero, ["stolenHour"], {"stolenHour": 18})
	_end(rules, rich)
	normal_energy = rich.energy
	_end(rules, rich)
	_check(rich.energy == normal_energy + 2 and _growth(rich, "stolenHour") == 19,
		"%s: 19 Minutes give a stolen turn 2 more Energy" % hero)

# ---- Endless Ribbon ----

func _endless_ribbon(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	var first: Dictionary = plain.piles.hand[0]
	var second: Dictionary = plain.piles.hand[1]
	_play(rules, plain, first)
	_play(rules, plain, second)
	_end(rules, plain)
	_check(not first.uid in _hand_uids(plain) and not second.uid in _hand_uids(plain),
		"%s: without the ribbon, played cards wait in the discard pile" % hero)

	var state := _fight(rules, hero, ["endlessRibbon"])
	first = state.piles.hand[0]
	second = state.piles.hand[1]
	_play(rules, state, first)
	_play(rules, state, second)
	_end(rules, state)
	_check(state.piles.hand.size() == 5 and state.piles.hand[0].uid == second.uid and state.piles.hand[1].uid == first.uid,
		"%s: last turn's cards are drawn first, the latest first" % hero)
	_check(_growth(state, "endlessRibbon") == 2, "%s: each card that comes back adds a Loop" % hero)
	# The same card comes back turn after turn.
	for _turn in range(3):
		var again: Dictionary = state.piles.hand[0]
		var uid: int = again.uid
		_play(rules, state, again)
		_end(rules, state)
		_check(state.piles.hand[0].uid == uid, "%s: a card played every turn comes back every turn" % hero)
	_check(_growth(state, "endlessRibbon") == 5, "%s: Loops keep adding up" % hero)

	var grown := _fight(rules, hero, ["endlessRibbon"], {"endlessRibbon": 60})
	_check(grown.piles.hand.size() == 7, "%s: 60 Loops draw 2 more cards each turn" % hero)

	_play(rules, grown, grown.piles.hand[0])
	_end(rules, grown)
	_check(grown.piles.hand.size() == 7 and _growth(grown, "endlessRibbon") == 61, "%s: the extra draw holds every turn" % hero)

# ---- Chronicle Quill ----

func _copies(state: Dictionary) -> Array:
	return state.events.filter(func(event): return event.kind == "boss_copy")

func _chronicle_quill(rules: Rules, hero: String) -> void:
	var basics: Array = Characters.profile(hero).starter_basics
	var deck := _deck(hero) + [basics[2], basics[3]]
	var plain := _fight(rules, hero, [], {}, {}, deck)
	_check(plain.piles.hand.size() == 5, "%s: without the quill, a fight opens with 5 cards" % hero)

	# With nothing remembered, the deck's costliest cards are copied.
	var state := _fight(rules, hero, ["chronicleQuill"], {}, {}, deck)
	var copies := _copies(state)
	_check(copies.size() == 3 and state.piles.hand.size() == 8, "%s: the first fight opens with 3 copies in hand" % hero)
	var copied: Array = state.piles.hand.filter(func(instance): return instance.uid in copies.map(func(event): return event.uid))
	_check(copied.size() == 3 and copied.all(func(instance): return int(rules._card_of(instance).cost) == 0),
		"%s: the copies are free on the first turn" % hero)
	var top_cost: int = deck.map(func(card): return int(rules.definitions[card].cost)).max()
	_check(int(rules.definitions[copied[0].card].cost) == top_cost, "%s: the costliest card is copied first" % hero)
	_check(_growth(state, "chronicleQuill") == 1, "%s: the fight adds a Page" % hero)

	# Play the basic Skill three times and the basic Attack once; the next fight copies the Skill first.
	var skill: String = basics[1]
	var attack: String = basics[0]
	for card in [skill, skill, attack, skill]:
		var instance: Dictionary = rules._add_card(state, card)
		state.piles.hand.append(instance)
		_play(rules, state, instance)
	var tally: Dictionary = state.bossMemory.chronicleQuill.tally
	_check(int(tally.get(skill, 0)) == 3 and int(tally.get(attack, 0)) >= 1, "%s: the quill counts this fight's plays" % hero)
	_end(rules, state)
	_check(copied.filter(func(instance): return instance in state.piles.hand).all(func(instance): return not instance.has("free")),
		"%s: a copy kept past the first turn costs its full price" % hero)
	var next: Dictionary = rules.start(_options(hero, ["chronicleQuill"], state.bossGrowth, state.bossMemory, deck))
	var next_copies := _copies(next)
	_check(not next_copies.is_empty() and next_copies[0].card == rules.definitions[skill].name,
		"%s: the next fight opens with the card played most" % hero)
	_check(_growth(next, "chronicleQuill") == 2 and next.bossMemory.chronicleQuill.tally.is_empty(),
		"%s: the next fight adds a Page and starts a new count" % hero)

	# Eight Pages remember five cards.
	var many := {}
	for index in range(basics.size()):
		many[basics[index]] = 10 - index
		many[basics[index] + "+"] = 5 - index
	var grown := _fight(rules, hero, ["chronicleQuill"], {"chronicleQuill": 8}, {"chronicleQuill": {"tally": many}}, deck)
	var grown_copies := _copies(grown)
	_check(grown_copies.size() == 5 and grown.piles.hand.size() == 10, "%s: 8 Pages remember 5 cards" % hero)
	_check(grown_copies[0].card == rules.definitions[basics[0]].name, "%s: the most played card comes first" % hero)
	var upgraded: Array = grown.piles.hand.filter(func(instance): return instance.uid == grown_copies[4].uid)
	_check(upgraded.size() == 1 and upgraded[0].upgraded, "%s: an upgraded card is remembered upgraded" % hero)

# ---- Merging Forge ----

func _merging_forge(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	var cards: Array = plain.piles.hand.map(func(instance): return instance.card)
	_check(cards.size() == 5, "%s: without the forge, the hand opens with 5 cards" % hero)

	# Five cards of two kinds always hold a pair.
	var state := _fight(rules, hero, ["mergingForge"])
	var fusions := _count(state, "boss_fuse")
	_check(fusions > 0 and _growth(state, "mergingForge") == fusions, "%s: matching cards fuse, each adding a Seam" % hero)
	var kinds := {}
	for instance in state.piles.hand:
		kinds[instance.card] = int(kinds.get(instance.card, 0)) + 1
	_check(kinds.values().all(func(count): return count == 1), "%s: no two matching cards are left in hand" % hero)
	var weight := 0
	for instance in state.piles.hand:
		weight += 1 + int(instance.get("bossForge", 0))
	_check(weight == state.piles.hand.size() + state.bossForgeAside.size(), "%s: each absorbed copy is carried by its fused card" % hero)

	# A deck of one Attack fuses into one card that hits once per copy.
	var attack: String = _basics(hero)[0]
	var attacks := []
	for _copy in range(10):
		attacks.append(attack)
	var base_fight := _fight(rules, hero, [], {}, {}, attacks)
	var base := _dealt_by(rules, base_fight, base_fight.piles.hand[0])
	var forged := _fight(rules, hero, ["mergingForge"], {}, {}, attacks)
	_check(forged.piles.hand.size() == 1 and int(forged.piles.hand[0].bossForge) == 9 and _growth(forged, "mergingForge") == 9,
		"%s: ten copies fuse into one, drawing a card for each" % hero)
	var hits: int = 1 + 9 + 9 / TimeRelics.FORGE_STEP
	_check(base > 0 and _dealt_by(rules, forged, forged.piles.hand[0]) == base * hits,
		"%s: the fused Attack resolves once per copy, plus once for 8 Seams" % hero)
	_check(forged.energy == 20 - int(rules.definitions[attack].cost), "%s: the fused card costs one copy's cost" % hero)

	var grown := _fight(rules, hero, ["mergingForge"], {"mergingForge": 23}, {}, attacks)
	_check(_dealt_by(rules, grown, grown.piles.hand[0]) == base * (1 + 9 + 32 / TimeRelics.FORGE_STEP),
		"%s: 32 Seams make the fused Attack resolve four more times" % hero)

# ---- Replays ----

func _replays(rules: Rules, hero: String) -> void:
	var basics: Array = Characters.profile(hero).starter_basics
	var deck := _deck(hero) + [basics[2], basics[3]]
	var options := _options(hero, IDS.duplicate(), {"stolenHour": 5, "endlessRibbon": 29, "mergingForge": 7},
		{"chronicleQuill": {"tally": {basics[0]: 3, basics[1]: 2, basics[2]: 1}}}, deck)
	var state: Dictionary = rules.start(options)
	for _step in range(60):
		if state.result != null:
			break
		var played := false
		for instance in state.piles.hand:
			var card: Dictionary = rules._card_of(instance)
			# Only Skills, so the fight lasts long enough for every relic to act.
			if card.type != "skill" or card.get("unplayable", false) or int(card.cost) > int(state.energy):
				continue
			var living := range(state.enemies.size()).filter(func(index): return state.enemies[index].hp > 0)
			var aim: Variant = living[0] if rules._needs_target(card.effects, state.get("lastCardType", "")) and not living.is_empty() else null
			if rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok:
				played = true
				break
		if not played:
			rules.dispatch(state, {"type": "end"})
	_check(_count(state, "boss_stolen_turn") > 0 and _count(state, "boss_fuse") > 0 and _count(state, "boss_copy") > 0,
		"%s: all four relics act in one fight" % hero)
	var again: Dictionary = rules.replay(options, state.commands)
	_check(not again.is_empty() and again.events == state.events and again.bossGrowth == state.bossGrowth
		and again.bossMemory == state.bossMemory and again.player.hp == state.player.hp,
		"%s: the same commands give the same fight" % hero)
