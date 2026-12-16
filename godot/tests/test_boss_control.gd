extends SceneTree

# Checks the four control boss relics (version 141): Puppet Strings, Soul Exchange, Doom Clock and Thief's Gauntlet.
# Each one is played in real fights for every hero: the rule it bends against the same fight without it, the counter
# it grows, and how a larger counter passed in as "bossGrowth" makes it stronger. Whole fights then replay exactly.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const ControlGroup = preload("res://scripts/boss/boss_control.gd")

const IDS := ["puppetStrings", "soulExchange", "doomClock", "thiefsGauntlet"]
const HEROES := [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]
const CHIME := 0 # Gutter Chime opens with a 5 damage attack, then Weak, then a 7 damage attack.
const TALON := 1 # Lead Talon opens by gaining 2 Strength, then attacks for 6.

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

func _options(hero: String, relics: Array, growth := {}, encounter := "rookery") -> Dictionary:
	var options := {"seed": 7, "encounter": encounter, "deck": _deck(hero), "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": hero}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	return options

func _fight(rules: Rules, hero: String, relics: Array, growth := {}, enemy_hp := 200, encounter := "rookery") -> Dictionary:
	var state: Dictionary = rules.start(_options(hero, relics, growth, encounter))
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
		enemy.block = 0
	state.energy = 20
	return state

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := CHIME) -> bool:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Plays a fresh copy of the card at the target.
func _play_new(rules: Rules, state: Dictionary, card: String, target := CHIME) -> void:
	var instance: Dictionary = rules._add_card(state, card)
	state.piles.hand.append(instance)
	_check(_play(rules, state, instance, target), "%s can be played" % card)

func _end(rules: Rules, state: Dictionary, guard := 0) -> void:
	state.player.block = guard
	_check(rules.dispatch(state, {"type": "end"}).ok, "the turn can end")
	state.energy = 20

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _notes(state: Dictionary, id: String) -> Array:
	return state.events.filter(func(event): return event.kind == "alchemy" and event.source == id).map(func(event): return event.text)

func _stolen(state: Dictionary) -> Array:
	return state.piles.hand.filter(func(instance): return instance.has("bossCard"))

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content()
	for hero in HEROES:
		_puppet_strings(rules, hero)
		_soul_exchange(rules, hero)
		_doom_clock(rules, hero)
		_thiefs_gauntlet(rules, hero)
		_replays(rules, hero)
	_puppet_limits(rules)
	_soul_limits(rules)
	_doom_limits(rules)
	_thief_limits(rules)
	print("test_boss_control: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

# ---- Content ----

func _content() -> void:
	var relics := Content.relics()
	_check(ControlGroup.RULES.size() == 4 and ControlGroup.relics().size() == 4, "the control group holds four boss relics")
	for id in IDS:
		_check(relics.has(id), id + " is in the game's relics")
		if not relics.has(id):
			continue
		var relic: Dictionary = relics[id]
		_check(relic.get("boss", false) and relic.trigger == "rule" and relic.effects == []
			and relic.introduced_in == BossRelics.VERSION, id + " is a boss rule relic from version 141")
		_check(not relic.has("character"), id + " is shared by every hero")
		_check(relic.rule.begins_with("boss_") and relic.rule in ControlGroup.RULES and relic.rule in Rules.RULE_RELICS
			and Rules.RULE_RELICS.count(relic.rule) == 1, id + " has its own fight rule")
		var sentences: int = relic.description.split(". ").size()
		_check(sentences <= 2 and relic.description.ends_with("."), id + " says what it does in two sentences at most")
		_check(relic.description.contains("adds a"), id + " says how it grows")
	_check(ControlGroup.RULES.all(func(rule): return BossRelics.RULES.count(rule) == 1), "each control boss rule is unique")

# ---- Puppet Strings ----

func _puppet_strings(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	var talon_before: int = plain.enemies[TALON].hp
	_end(rules, plain)
	_check(plain.player.hp == 45, "%s: without strings, the Chime's 5 damage lands on the hero" % hero)

	var state := _fight(rules, hero, ["puppetStrings"])
	_check(state.enemies[CHIME].get("turncoat", false) and not state.enemies[TALON].get("turncoat", false),
		"%s: the Chime, the only attacker, is the puppet from the first turn" % hero)
	_end(rules, state)
	_check(state.player.hp == 50, "%s: the puppet's attack never reaches the hero" % hero)
	_check(state.enemies[TALON].hp == plain.enemies[TALON].hp - 5 and plain.enemies[TALON].hp == talon_before,
		"%s: the puppet strikes the Talon, the enemy with the most HP, for 5" % hero)
	_check(_growth(state, "puppetStrings") == 1, "%s: the puppeted attack adds a String" % hero)
	# Turn 2: the Chime means to Weaken, the Talon to hit for 8, so the Talon is the puppet now.
	_check(state.enemies[TALON].get("turncoat", false) and not state.enemies[CHIME].get("turncoat", false),
		"%s: the next turn the hardest hitter is chosen again" % hero)
	var chime_before: int = state.enemies[CHIME].hp
	_end(rules, state)
	_check(state.player.hp == 50 and state.enemies[CHIME].hp == chime_before - 8,
		"%s: the Talon's 8 damage strikes the Chime instead of the hero" % hero)
	_check(int(state.player.status.weak) > 0, "%s: a puppet's other moves still reach the hero" % hero)
	_check(_growth(state, "puppetStrings") == 2, "%s: each puppeted attack adds a String" % hero)

	# Ten Strings puppet two enemies a turn: both attackers hit each other.
	var grown := _fight(rules, hero, ["puppetStrings"], {"puppetStrings": 10})
	grown.enemies[TALON].move = 1
	_end(rules, grown)
	_check(grown.player.hp == 50 and grown.enemies[CHIME].hp == 194 and grown.enemies[TALON].hp == 195,
		"%s: with ten Strings both enemies are puppets and strike each other" % hero)
	_check(_growth(grown, "puppetStrings") == 12, "%s: two puppeted attacks add two Strings" % hero)
	var small := _fight(rules, hero, ["puppetStrings"])
	small.enemies[TALON].move = 1
	_end(rules, small)
	_check(small.player.hp == 44, "%s: with fewer Strings the second attacker still hits the hero" % hero)

func _puppet_limits(rules: Rules) -> void:
	# Alone, the puppet strikes itself.
	var alone := _fight(rules, Characters.BELLKEEPER, ["puppetStrings"])
	alone.enemies[TALON].hp = 0
	_end(rules, alone)
	_check(alone.player.hp == 50 and alone.enemies[CHIME].hp == 195, "a lone puppet strikes itself")
	# No enemy means to attack: nobody is puppeted and nothing grows.
	var calm := _fight(rules, Characters.BELLKEEPER, ["puppetStrings"])
	calm.enemies[CHIME].move = 1
	_end(rules, calm)
	_check(_growth(calm, "puppetStrings") == 0 and calm.enemies.all(func(foe): return not foe.get("turncoat", false) or foe == calm.enemies[TALON]),
		"no String is added when no puppet attacks")
	# A puppet that falls during the turn is replaced by the next attacker before the enemies act.
	var swap := _fight(rules, Characters.BELLKEEPER, ["puppetStrings"])
	swap.enemies[TALON].move = 1
	swap.enemies[CHIME].hp = 0
	_end(rules, swap)
	_check(swap.player.hp == 50 and swap.enemies[TALON].hp == 194, "a fallen puppet's place is taken at the turn's end")
	_check(ControlGroup.puppet_count({"bossGrowth": {"puppetStrings": 29}}, "puppetStrings") == 3, "twenty Strings puppet three enemies")

# ---- Soul Exchange ----

func _soul_exchange(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	plain.player.hp = 20
	_end(rules, plain)
	_check(plain.player.hp == 15, "%s: without the exchange, the hit leaves the hero at 15 HP" % hero)

	var state := _fight(rules, hero, ["soulExchange"])
	state.player.hp = 20
	_end(rules, state)
	_check(state.player.hp == 64 and state.player.maxHp == 64, "%s: the hero takes the Chime's full health, max HP unchanged" % hero)
	_check(state.enemies[CHIME].hp == 46 and state.enemies[CHIME].maxHp == 200, "%s: the Chime falls to the hero's 15 of 64" % hero)
	_check(_growth(state, "soulExchange") == 1, "%s: the trade adds a Soul" % hero)
	# One trade per fight at first.
	state.player.hp = 12
	rules._damage(state, state.player, 3, -1, false, "test")
	_check(state.player.hp == 9, "%s: a second low hit in the same fight trades nothing" % hero)

	# Three Souls give a second trade in the same fight.
	var grown := _fight(rules, hero, ["soulExchange"], {"soulExchange": 3})
	grown.player.hp = 20
	_end(rules, grown)
	grown.player.hp = 12
	rules._damage(grown, grown.player, 3, -1, false, "test")
	_check(grown.player.hp == 64 and _growth(grown, "soulExchange") == 5, "%s: three Souls give a second trade" % hero)

	# A killing blow is traded away: the hero lives and the healthiest enemy takes the zero.
	var doomed := _fight(rules, hero, ["soulExchange"])
	doomed.player.hp = 3
	_end(rules, doomed)
	_check(doomed.result == null and doomed.player.hp == 64 and doomed.enemies[CHIME].hp == 0,
		"%s: a killing blow is traded, and the Chime dies in the hero's place" % hero)

func _soul_limits(rules: Rules) -> void:
	# Above a quarter of max HP, nothing happens.
	var high := _fight(rules, Characters.GLASSWRIGHT, ["soulExchange"])
	high.player.hp = 22
	_end(rules, high)
	_check(high.player.hp == 17 and _growth(high, "soulExchange") == 0, "a hit leaving the hero above 25% trades nothing")
	# When every enemy is worse off than the hero, there is nothing to gain.
	var weak := _fight(rules, Characters.GLASSWRIGHT, ["soulExchange"], {}, 10)
	weak.enemies[CHIME].maxHp = 200
	weak.enemies[TALON].maxHp = 200
	weak.player.hp = 20
	_end(rules, weak)
	_check(weak.player.hp == 15 and _growth(weak, "soulExchange") == 0, "no trade with enemies healthier than the hero")
	# The healthiest enemy by share, not by raw HP, is chosen.
	var share := _fight(rules, Characters.MOTHBINDER, ["soulExchange"])
	share.enemies[CHIME].hp = 150
	share.enemies[TALON].maxHp = 40
	share.enemies[TALON].hp = 40
	share.player.hp = 20
	_end(rules, share)
	_check(share.player.hp == 64 and share.enemies[TALON].hp == 9 and share.enemies[CHIME].hp == 150,
		"the trade goes to the enemy with the highest share of its HP")

# ---- Doom Clock ----

func _doom_clock(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	for _turn in range(7):
		_end(rules, plain, 999)
	_check(plain.result == null and plain.enemies.all(func(foe): return foe.hp > 100), "%s: without the clock, the fight goes on past turn 7" % hero)

	var state := _fight(rules, hero, ["doomClock"])
	for _turn in range(6):
		_end(rules, state, 999)
	_check(state.result == null and state.enemies.all(func(foe): return foe.hp > 100), "%s: the clock waits through turn 6" % hero)
	_check(_notes(state, "doomClock").has("The Doom Clock strikes at the end of this turn"), "%s: the log counts down to the strike" % hero)
	_check(_notes(state, "doomClock").has("The Doom Clock strikes at the end of turn 7 (7 turns left)"), "%s: the first turn shows the full wait" % hero)
	_end(rules, state, 999)
	_check(state.result == "victory" and state.enemies.all(func(foe): return foe.hp == 0), "%s: at the end of turn 7 every enemy dies" % hero)
	_check(_growth(state, "doomClock") == 7, "%s: each turn ended adds a Wind" % hero)

	var grown := _fight(rules, hero, ["doomClock"], {"doomClock": 40})
	_end(rules, grown, 999)
	_end(rules, grown, 999)
	_check(grown.result == null, "%s: forty Winds still wait for turn 3" % hero)
	_end(rules, grown, 999)
	_check(grown.result == "victory", "%s: forty Winds strike at the end of turn 3" % hero)

	# In a boss fight the clock halves every enemy, and strikes again after the next wait.
	var boss_plain := _fight(rules, hero, [], {}, 400, "carillon_trial")
	var boss := _fight(rules, hero, ["doomClock"], {}, 400, "carillon_trial")
	for _turn in range(7):
		_end(rules, boss_plain, 999)
		_end(rules, boss, 999)
	_check(boss.result == null and boss.enemies[0].hp > 0 and boss.enemies[0].hp <= boss_plain.enemies[0].hp / 2 + 1,
		"%s: in a boss fight the strike halves the boss instead of killing it" % hero)
	_check(int(boss.doomTurn) == 14, "%s: the clock strikes again seven turns later" % hero)

func _doom_limits(rules: Rules) -> void:
	_check(ControlGroup.doom_period({"bossGrowth": {"doomClock": 9}}, "doomClock") == 7, "nine Winds keep turn 7")
	_check(ControlGroup.doom_period({"bossGrowth": {"doomClock": 10}}, "doomClock") == 6, "ten Winds strike at turn 6")
	_check(ControlGroup.doom_period({"bossGrowth": {"doomClock": 999}}, "doomClock") == 3, "the clock never strikes sooner than turn 3")
	_check(ControlGroup.is_boss_fight({"encounter": "still_engine"}) and ControlGroup.is_boss_fight({"encounter": "hollow_crown"})
		and not ControlGroup.is_boss_fight({"encounter": "sexton"}), "act bosses and the Underworks count as boss fights, elites do not")
	# Block does not stop the strike.
	var guarded := _fight(rules, Characters.STARREADER, ["doomClock"], {"doomClock": 40})
	for _turn in range(2):
		_end(rules, guarded, 999)
	for foe in guarded.enemies:
		foe.block = 99
	_end(rules, guarded, 999)
	_check(guarded.result == "victory", "Block does not stop the Doom Clock")

# ---- Thief's Gauntlet ----

func _thiefs_gauntlet(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [])
	plain.enemies[CHIME].hp = 1
	_play_new(rules, plain, attack)
	_check(plain.enemies[CHIME].hp == 0 and _stolen(plain).is_empty(), "%s: without the gauntlet a kill steals nothing" % hero)

	var state := _fight(rules, hero, ["thiefsGauntlet"])
	state.enemies[CHIME].hp = 1
	_play_new(rules, state, attack)
	var loot := _stolen(state)
	_check(loot.size() == 1 and _growth(state, "thiefsGauntlet") == 1, "%s: killing the Chime steals its intent and adds a Trophy" % hero)
	if loot.size() != 1:
		return
	var blow: Dictionary = rules._card_of(loot[0])
	_check(blow.name == "Stolen Blow" and blow.type == "attack" and blow.cost == 0 and blow.exhaust and blow.combat_only,
		"%s: the stolen attack is a free, fight-only Attack" % hero)
	_check(blow.effects == [{"kind": "area", "amount": 5}], "%s: it deals the Chime's 5 to every enemy" % hero)
	var shown: Array = rules.view(state).hand.filter(func(card): return card.has("bossCard"))
	_check(shown.size() == 1 and shown[0].name == "Stolen Blow" and not shown[0].target, "%s: the hand shows it, needing no target" % hero)
	var talon_before: int = state.enemies[TALON].hp
	var energy_before: int = state.energy
	_check(_play(rules, state, loot[0], TALON), "%s: the stolen card can be played" % hero)
	_check(state.enemies[TALON].hp <= talon_before - 5 and state.energy == energy_before, "%s: it strikes the Talon for free" % hero)
	_check(state.piles.exhaust.has(loot[0]) and _stolen(state).is_empty(), "%s: it exhausts after use" % hero)

	# A strength intent becomes your Strength.
	state.enemies[TALON].hp = 1
	state.enemies[TALON].move = 0
	_play_new(rules, state, attack, TALON)
	loot = _stolen(state)
	_check(loot.size() == 1 and rules._card_of(loot[0]).name == "Stolen Fury" and state.result == "victory",
		"%s: killing the Talon steals its Strength" % hero)

	var fury := _fight(rules, hero, ["thiefsGauntlet"])
	fury.enemies[TALON].hp = 1
	_play_new(rules, fury, attack, TALON)
	loot = _stolen(fury)
	var strength_before: int = fury.player.status.strength
	if loot.size() == 1:
		_play(rules, fury, loot[0])
	_check(fury.player.status.strength == strength_before + 2, "%s: Stolen Fury gives the Talon's 2 Strength" % hero)

	# Five Trophies make stolen cards a quarter stronger.
	var grown := _fight(rules, hero, ["thiefsGauntlet"], {"thiefsGauntlet": 5})
	grown.enemies[CHIME].hp = 1
	_play_new(rules, grown, attack)
	loot = _stolen(grown)
	_check(loot.size() == 1 and rules._card_of(loot[0]).effects[0].amount == 7, "%s: five Trophies turn the 5 damage into 7" % hero)

func _thief_limits(rules: Rules) -> void:
	var state := _fight(rules, Characters.BELLKEEPER, ["thiefsGauntlet"])
	# Block, debuffs, siphons and anything else.
	var cases := [
		[{"kind": "block", "amount": 7}, {"kind": "block", "amount": 7}],
		[{"kind": "weak", "amount": 1}, {"kind": "area_status", "status": "weak", "amount": 1}],
		[{"kind": "sear", "amount": 2}, {"kind": "area_status", "status": "scorch", "amount": 2}],
		[{"kind": "siphon", "amount": 1}, {"kind": "energy", "amount": 1}],
		[{"kind": "lull", "amount": 1}, {"kind": "draw", "amount": 2}],
		[{"kind": "attack", "amount": 4, "hits": 3}, {"kind": "area", "amount": 4, "hits": 3}],
	]
	for case in cases:
		rules.fights[state.encounter][CHIME].moves[0] = case[0]
		state.enemies[CHIME].move = 0
		var card: Dictionary = ControlGroup.stolen_card(rules, state, state.enemies[CHIME], CHIME, 100)
		_check(card.effects == [case[1]], "a stolen %s becomes %s" % [case[0].kind, case[1].kind])
	rules.fights = Rules.new().fights
	# The enemy's Strength counts toward a stolen attack.
	state.enemies[CHIME].status.strength = 3
	state.enemies[CHIME].move = 0
	_check(ControlGroup.stolen_card(rules, state, state.enemies[CHIME], CHIME, 100).effects[0].amount == 8, "a stolen attack keeps the enemy's Strength")
	# A full hand sends the stolen card to the discard pile.
	var full := _fight(rules, Characters.BELLKEEPER, ["thiefsGauntlet"])
	while full.piles.hand.size() < 10:
		full.piles.hand.append(rules._add_card(full, _basics(Characters.BELLKEEPER)[1]))
	full.enemies[CHIME].hp = 0
	full.enemies[TALON].hp = 1
	rules._damage(full, full.enemies[TALON], 5, TALON, false, full.player.name)
	_check(full.piles.discard.any(func(instance): return instance.has("bossCard")), "a full hand sends the stolen card to the discard pile")
	# The Glasswright cannot fuse a stolen card into another piece.
	var glass := _fight(rules, Characters.GLASSWRIGHT, ["thiefsGauntlet"])
	glass.enemies[CHIME].hp = 1
	_play_new(rules, glass, _basics(Characters.GLASSWRIGHT)[0])
	var loot := _stolen(glass)
	var other: Dictionary = rules._add_card(glass, _basics(Characters.GLASSWRIGHT)[0])
	glass.piles.hand.append(other)
	if loot.size() == 1:
		var fused: Dictionary = rules.dispatch(glass, {"type": "fuse", "uids": [loot[0].uid, other.uid]})
		_check(not fused.ok, "a stolen card cannot be fused")
	# Every relic together: the Doom Clock's deaths are stolen too.
	var both := _fight(rules, Characters.MOTHBINDER, ["thiefsGauntlet", "doomClock"], {"doomClock": 40})
	both.enemies[0].hp = 999
	both.enemies[0].maxHp = 999
	for _turn in range(3):
		_end(rules, both, 999)
	_check(both.result == "victory" and _growth(both, "thiefsGauntlet") == 2, "the Doom Clock's kills feed the gauntlet")

# ---- Replays ----

# A whole fight with all four relics: play the first playable card each step until Energy runs out, then end.
func _replays(rules: Rules, hero: String) -> void:
	var options := _options(hero, IDS, {"puppetStrings": 4, "soulExchange": 1, "doomClock": 20, "thiefsGauntlet": 4}, "corroded")
	var state: Dictionary = rules.start(options)
	var commands := []
	var guard := 0
	while state.result == null and guard < 200:
		guard += 1
		var played := false
		for instance in state.piles.hand:
			var card: Dictionary = rules._card_of(instance)
			if card.get("unplayable", false) or int(card.cost) > int(state.energy):
				continue
			var target: Variant = null
			if rules._needs_target(card.effects, state.get("lastCardType", "")):
				for index in range(state.enemies.size()):
					if state.enemies[index].hp > 0:
						target = index
						break
			var command := {"type": "play", "uid": instance.uid, "target": target}
			if rules.dispatch(state, command).ok:
				commands.append(command)
				played = true
				break
		if not played:
			commands.append({"type": "end"})
			rules.dispatch(state, {"type": "end"})
	_check(state.result != null, "%s: a fight with every control relic ends" % hero)
	var again: Dictionary = rules.replay(options, commands)
	var fresh: Dictionary = Rules.new().replay(options, commands)
	for copy in [again, fresh]:
		_check(not copy.is_empty() and copy.result == state.result and copy.player.hp == state.player.hp
			and copy.events.size() == state.events.size() and copy.bossGrowth == state.bossGrowth
			and copy.turn == state.turn, "%s: the same commands give the same fight" % hero)
	_check(state.bossGrowth.doomClock > 20, "%s: the replayed fight winds the clock" % hero)
