extends SceneTree

# Checks the four shared boss relics (version 141): Trophy Chain, Rising Psalter, Scar Mantle and Stilled Pendulum.
# Each one is played in a real fight for every hero: the rule it changes, the counter it grows, and how a larger
# counter passed in as "bossGrowth" makes it stronger. A run then offers them after its first boss.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Shared = preload("res://scripts/boss/boss_shared.gd")
const Run = preload("res://scripts/act_run.gd")

const IDS := ["trophyChain", "risingPsalter", "scarMantle", "stilledPendulum"]
const HEROES := [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER, Characters.STARREADER]
const ATTACKER := 0 # Gutter Chime opens with an attack.
const BRACER := 1 # Lead Talon opens by gaining Strength.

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

func _fight(rules: Rules, hero: String, relics: Array, growth := {}, enemy_hp := 200) -> Dictionary:
	var options := {"seed": 7, "encounter": "rookery", "deck": _deck(hero), "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": hero}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	var state: Dictionary = rules.start(options)
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
		enemy.block = 0
	state.energy = 20
	return state

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := ATTACKER) -> bool:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Plays a fresh copy of the card and returns the HP the target lost to it.
func _dealt(rules: Rules, state: Dictionary, card: String, target := ATTACKER) -> int:
	var instance: Dictionary = rules._add_card(state, card)
	state.piles.hand.append(instance)
	state.enemies[target].block = 0
	var before: int = state.enemies[target].hp
	_check(_play(rules, state, instance, target), "%s can be played" % card)
	return before - int(state.enemies[target].hp)

func _end(rules: Rules, state: Dictionary, guard := 0) -> void:
	state.player.block = guard
	_check(rules.dispatch(state, {"type": "end"}).ok, "the turn can end")

func _relic_events(state: Dictionary, id: String, first := 0) -> int:
	return state.events.slice(first).filter(func(event): return event.kind == "relic" and event.id == id).size()

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content()
	for hero in HEROES:
		_trophy_chain(rules, hero)
		_rising_psalter(rules, hero)
		_scar_mantle(rules, hero)
		_stilled_pendulum(rules, hero)
	_trophy_chain_limits(rules)
	_psalter_limits(rules)
	_scar_limits(rules)
	_pendulum_limits(rules)
	_together(rules)
	_replays(rules)
	for hero in HEROES:
		_act_run(hero)

	print("test_boss_shared: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

# ---- Content ----

func _content() -> void:
	var relics := Content.relics()
	_check(Shared.RULES.size() == 4 and Shared.relics().size() == 4, "the shared group holds four boss relics")
	for id in IDS:
		_check(relics.has(id), id + " is in the game's relics")
		if not relics.has(id):
			continue
		var relic: Dictionary = relics[id]
		_check(relic.get("boss", false) and relic.trigger == "rule" and relic.effects == []
			and relic.introduced_in == BossRelics.VERSION, id + " is a boss rule relic from version 141")
		_check(not relic.has("character"), id + " is shared by every hero")
		_check(relic.rule.begins_with("boss_") and relic.rule in Shared.RULES and relic.rule in Rules.RULE_RELICS
			and Rules.RULE_RELICS.count(relic.rule) == 1, id + " has its own fight rule")
		var sentences: int = relic.description.split(". ").size()
		_check(sentences <= 2 and relic.description.ends_with("."), id + " says what it does in two sentences at most")
		_check(relic.description.contains("adds a"), id + " says how it grows")
	_check(Shared.RULES.all(func(rule): return BossRelics.RULES.count(rule) == 1), "each shared boss rule is unique")

# ---- Trophy Chain ----

func _trophy_chain(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	plain.enemies[ATTACKER].hp = 4
	_end(rules, plain, 99)
	_check(plain.enemies[ATTACKER].hp == 4, "%s: without the chain, a 4 HP enemy lives through the turn's end" % hero)

	var state := _fight(rules, hero, ["trophyChain"])
	state.enemies[ATTACKER].hp = 4
	_end(rules, state, 99)
	_check(state.enemies[ATTACKER].hp == 0 and state.enemies[BRACER].hp == 200,
		"%s: the chain cuts down an enemy at 4 HP at the end of the turn and spares the healthy one" % hero)
	_check(_relic_events(state, "trophyChain") == 1 and _growth(state, "trophyChain") == 1,
		"%s: the fall adds a link" % hero)
	_check(state.result == null and state.turn == 2, "%s: the fight goes on against the rest" % hero)

	# A kill by a hit adds a link too, and the longer chain reaches higher.
	var hits := _fight(rules, hero, ["trophyChain"])
	hits.enemies[ATTACKER].hp = 3
	_dealt(rules, hits, _basics(hero)[0])
	_check(hits.enemies[ATTACKER].hp == 0 and _growth(hits, "trophyChain") == 1, "%s: a kill by an Attack adds a link" % hero)
	hits.enemies[BRACER].hp = 5
	_end(rules, hits, 99)
	_check(hits.enemies[BRACER].hp == 0 and hits.result == "victory" and _growth(hits, "trophyChain") == 2,
		"%s: one link lifts the line to 5 HP" % hero)

	var grown := _fight(rules, hero, ["trophyChain"], {"trophyChain": 20})
	grown.enemies[ATTACKER].hp = 24
	grown.enemies[BRACER].hp = 26
	_end(rules, grown, 99)
	_check(grown.enemies[ATTACKER].hp == 0 and grown.enemies[BRACER].hp > 0 and _growth(grown, "trophyChain") == 21,
		"%s: twenty links cut down an enemy at 24 HP" % hero)

func _trophy_chain_limits(rules: Rules) -> void:
	# Each fall lengthens the chain at once, so the next enemy in line is read against the longer chain.
	var state := _fight(rules, Characters.BELLKEEPER, ["trophyChain"])
	state.enemies[ATTACKER].hp = 4
	state.enemies[BRACER].hp = 5
	_end(rules, state, 99)
	_check(state.result == "victory" and _growth(state, "trophyChain") == 2, "a fall in the chain reaches the next enemy at once")
	var short := _fight(rules, Characters.BELLKEEPER, ["trophyChain"])
	short.enemies[ATTACKER].hp = 4
	short.enemies[BRACER].hp = 6
	_end(rules, short, 99)
	_check(short.enemies[BRACER].hp > 0 and short.result == null, "an enemy above the line lives")
	# The chain ignores Block: the cut takes the rest of the enemy's HP.
	var guarded := _fight(rules, Characters.BELLKEEPER, ["trophyChain"])
	guarded.enemies[ATTACKER].hp = 4
	guarded.enemies[ATTACKER].block = 30
	_end(rules, guarded, 99)
	_check(guarded.enemies[ATTACKER].hp == 0, "Block does not stop the chain")

# ---- Rising Psalter ----

func _rising_psalter(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var skill: String = _basics(hero)[1]
	var plain := _fight(rules, hero, [])
	var base := _dealt(rules, plain, attack)
	_dealt(rules, plain, skill)
	_dealt(rules, plain, skill)
	_check(_dealt(rules, plain, attack) == base, "%s: without the psalter, the fourth card hits as hard as the first" % hero)

	var state := _fight(rules, hero, ["risingPsalter"])
	_check(_dealt(rules, state, attack) == base, "%s: the turn's first card gains nothing" % hero)
	_dealt(rules, state, skill)
	_check(_dealt(rules, state, attack) == base + 2, "%s: the third card hits 2 harder" % hero)
	_check(_growth(state, "risingPsalter") == 0, "%s: three cards add no Verse" % hero)
	_check(_dealt(rules, state, attack) == base + 3 and _growth(state, "risingPsalter") == 1,
		"%s: the fourth card hits 3 harder and adds a Verse" % hero)
	_dealt(rules, state, skill)
	_check(_growth(state, "risingPsalter") == 2, "%s: the fifth card adds another Verse" % hero)
	_end(rules, state, 99)
	_check(_dealt(rules, state, attack) == base, "%s: the count starts again each turn" % hero)

	var grown := _fight(rules, hero, ["risingPsalter"], {"risingPsalter": 40})
	_dealt(rules, grown, skill)
	_dealt(rules, grown, skill)
	_check(_dealt(rules, grown, attack) == base + 6, "%s: forty Verses make each earlier card worth 3" % hero)

func _psalter_limits(rules: Rules) -> void:
	_check(Shared.psalter_step({"bossGrowth": {"risingPsalter": 19}}, "risingPsalter") == 1
		and Shared.psalter_step({"bossGrowth": {"risingPsalter": 20}}, "risingPsalter") == 2,
		"every 20 Verses add 1 per card")
	# Skills gain nothing themselves, but they still count for the Attacks after them.
	var state := _fight(rules, Characters.BELLKEEPER, ["risingPsalter"])
	for _card in range(5):
		_dealt(rules, state, "closeShutters")
	_check(state.enemies[ATTACKER].hp == 200, "Skills deal no damage from the psalter")
	_check(_dealt(rules, state, "bellHammer") == 7 + 5, "five Skills make the next Attack hit 5 harder")

# ---- Scar Mantle ----

# The damage the relic's strike dealt to each enemy in the latest turn, Block included.
func _scar_strike(state: Dictionary, first: int) -> Array:
	var dealt := [0, 0]
	var events: Array = state.events.slice(first)
	var at := -1
	for index in range(events.size()):
		if events[index].kind == "relic" and events[index].id == "scarMantle":
			at = index
	if at < 0:
		return dealt
	for event in events.slice(at + 1):
		if event.kind == "turn":
			break
		if event.kind == "damage" and int(event.target) >= 0:
			dealt[int(event.target)] += int(event.amount) + int(event.absorbed)
	return dealt

func _scar_mantle(rules: Rules, hero: String) -> void:
	var state := _fight(rules, hero, ["scarMantle"])
	var before: int = state.player.hp
	var first: int = state.events.size()
	_end(rules, state)
	var lost: int = before - int(state.player.hp)
	_check(lost > 0, "%s: the attacker wounds the hero" % hero)
	_check(_scar_strike(state, first) == [lost, lost], "%s: the HP lost comes back at every enemy" % hero)
	_check(_growth(state, "scarMantle") == lost, "%s: each HP lost adds a Scar" % hero)

	var grown := _fight(rules, hero, ["scarMantle"], {"scarMantle": 40})
	var grown_before: int = grown.player.hp
	var grown_first: int = grown.events.size()
	_end(rules, grown)
	var grown_lost: int = grown_before - int(grown.player.hp)
	_check(grown_lost > 0 and _scar_strike(grown, grown_first) == [3 * grown_lost, 3 * grown_lost],
		"%s: forty Scars make the strike land three times over" % hero)

func _scar_limits(rules: Rules) -> void:
	var state := _fight(rules, Characters.BELLKEEPER, ["scarMantle"])
	var first: int = state.events.size()
	_end(rules, state, 99)
	_check(_relic_events(state, "scarMantle", first) == 0 and _growth(state, "scarMantle") == 0,
		"no HP lost means no strike and no Scar")
	# HP lost during the hero's own turn counts as well.
	var own := _fight(rules, Characters.BELLKEEPER, ["scarMantle"])
	own.player.hp -= 3
	var own_first: int = own.events.size()
	_end(rules, own, 99)
	_check(_scar_strike(own, own_first) == [3, 3] and _growth(own, "scarMantle") == 3,
		"HP lost during the hero's own turn strikes back at the next turn")
	# The strike can end the fight.
	var lethal := _fight(rules, Characters.BELLKEEPER, ["scarMantle"], {}, 1)
	_end(rules, lethal)
	_check(lethal.result == "victory", "the strike can win the fight")

# ---- Stilled Pendulum ----

func _sleeps(state: Dictionary, first: int) -> int:
	var slept := 0
	for event in state.events.slice(first):
		if event.kind == "alchemy" and event.get("source", "") == "stilledPendulum":
			slept += 1
	return slept

func _stilled_pendulum(rules: Rules, hero: String) -> void:
	var plain := _fight(rules, hero, [])
	for _turn in range(3):
		_end(rules, plain, 99)
	_check(plain.turn == 4 and plain.enemies.all(func(enemy): return not enemy.get("slumber", false)),
		"%s: without the pendulum, nobody sleeps on turn 4" % hero)

	var state := _fight(rules, hero, ["stilledPendulum"])
	var first: int = state.events.size()
	for _turn in range(3):
		_check(state.enemies.all(func(enemy): return not enemy.get("slumber", false)), "%s: no sleep before turn 4" % hero)
		_end(rules, state, 99)
	_check(_sleeps(state, first) == 0 and state.turn == 4, "%s: the enemies act on the first three turns" % hero)
	var shown: Array = rules.view(state).enemies
	_check(state.enemies.all(func(enemy): return enemy.get("slumber", false))
		and shown.all(func(enemy): return enemy.get("slumber", false)), "%s: turn 4 shows every enemy asleep" % hero)
	_check(not rules._intends_attack(state, ATTACKER), "%s: a sleeping attacker does not mean to attack" % hero)
	var hp_before: int = state.player.hp
	var asleep: int = state.events.size()
	_end(rules, state)
	_check(_sleeps(state, asleep) == 2 and state.player.hp == hp_before, "%s: every enemy sleeps through its move" % hero)
	_check(_growth(state, "stilledPendulum") == 4, "%s: each turn ended adds a Swing" % hero)

	var grown := _fight(rules, hero, ["stilledPendulum"], {"stilledPendulum": 80})
	_end(rules, grown, 99)
	_check(grown.turn == 2 and grown.enemies.all(func(enemy): return enemy.get("slumber", false)),
		"%s: eighty Swings put the enemies to sleep every second turn" % hero)

func _pendulum_limits(rules: Rules) -> void:
	for pair in [[0, 4], [39, 4], [40, 3], [80, 2], [5000, 2]]:
		_check(Shared.pendulum_period({"bossGrowth": {"stilledPendulum": pair[0]}}, "stilledPendulum") == pair[1],
			"%d Swings sleep every %d turns" % pair)
	var state := _fight(rules, Characters.BELLKEEPER, ["stilledPendulum"], {"stilledPendulum": 40})
	_end(rules, state, 99)
	_end(rules, state, 99)
	_check(state.turn == 3 and state.enemies.all(func(enemy): return enemy.get("slumber", false)), "forty Swings sleep on turn 3")
	_end(rules, state, 99)
	_check(state.enemies.all(func(enemy): return not enemy.get("slumber", false)), "the enemies wake after their skipped move")
	_check(_growth(state, "stilledPendulum") == 43, "the Swings keep climbing")

# ---- All four together, and the fight's growth record ----

func _together(rules: Rules) -> void:
	var start_growth := {"trophyChain": 3, "risingPsalter": 5, "scarMantle": 7, "stilledPendulum": 9}
	var state := _fight(rules, Characters.GLASSWRIGHT, IDS, start_growth)
	_check(state.get("bossRelics", false) and state.bossGrowth == start_growth, "the fight starts from the run's counters")
	_check(start_growth.trophyChain == 3, "the fight does not change the run's own counters")
	_dealt(rules, state, "glassApron")
	_dealt(rules, state, "glassApron")
	_dealt(rules, state, "glassApron")
	_dealt(rules, state, "glassScore")
	_end(rules, state)
	_check(IDS.all(func(id): return _growth(state, id) >= int(start_growth[id])), "counters never fall")
	_check(_growth(state, "risingPsalter") == 6 and _growth(state, "stilledPendulum") == 10,
		"all four relics grow side by side")

func _replays(rules: Rules) -> void:
	var options := {"seed": 11, "encounter": "rookery", "deck": _deck(Characters.STARREADER), "relics": IDS,
		"potions": [], "character": Characters.STARREADER, "bossGrowth": {"trophyChain": 30, "scarMantle": 10}}
	var state: Dictionary = rules.start(options)
	for _step in range(40):
		if state.result != null:
			break
		var played := false
		for instance in state.piles.hand.duplicate():
			var card := rules._card_of(instance)
			if int(card.cost) <= int(state.energy) and not card.get("unplayable", false):
				var aim: Variant = rules._first_living(state) if rules._needs_target(card.effects, "") else null
				if rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok:
					played = true
					break
		if not played:
			rules.dispatch(state, {"type": "end"})
	var again: Dictionary = rules.replay(options, state.commands)
	_check(state.result == "victory", "a real fight with all four relics is won")
	_check(again.get("events", []) == state.events and again.get("bossGrowth", {}) == state.bossGrowth,
		"the fight replays the same from its commands")

# ---- The run offers them after a boss ----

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

func _receipt(run: RefCounted, growth := {}) -> Dictionary:
	var options: Dictionary = run.combat_options()
	var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
		"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true)}
	if options.has("character"):
		receipt["character"] = options.character
	if not growth.is_empty():
		receipt["bossGrowth"] = growth
	return receipt

func _finish_fast(run: RefCounted, growth := {}) -> bool:
	match run.state.phase:
		"combat":
			if not run.finish_combat(_receipt(run, growth)).ok:
				return false
			return run.choose_reward("skip").ok if run.state.phase == "reward" else true
		"rest":
			if run.state.offers.heal > 0:
				return run.choose_rest("heal").ok
			if run.state.offers.upgradable.is_empty():
				return run.choose_rest("leave").ok
			return run.choose_rest("upgrade", run.state.offers.upgradable[0]).ok
		"event":
			return run.choose_event("leave").ok
		"shop":
			return run.shop_action("leave").ok
		"treasure":
			return run.claim_treasure().ok
	return false

func _reach_kind(run: RefCounted, kind: String) -> bool:
	for room_id in _path_to_kind(run, kind):
		if not run.enter(room_id).ok:
			return false
		if run.state.roomKind == kind:
			return true
		if not _finish_fast(run):
			return false
		if run.state.phase != "route" and not run.continue_route().ok:
			return false
	return false

func _act_run(hero: String) -> void:
	var run := Run.new(42, [], 3, 0, Characters.LATEST_VERSION, hero)
	_check(_reach_kind(run, "boss") and _finish_fast(run) and run.state.phase == "boss_reward",
		"%s: the run reaches its first passage" % hero)
	var offered: Array = run.state.offers.get("boss", [])
	var relics := Content.relics()
	var shared: Array = offered.filter(func(id): return not relics[id].has("character"))
	_check(shared.size() == 1 and shared[0] in IDS, "%s: the passage offers one shared boss relic from this group" % hero)
	_check(offered.all(func(id): return relics[id].get("boss", false) and relics[id].get("character", hero) == hero),
		"%s: every boss relic offered fits the hero" % hero)
	_check(not run.choose_boss_reward("cache").ok, "%s: the boss relic is chosen first" % hero)
	var pick: String = shared[0] if not shared.is_empty() else ""
	_check(run.choose_boss_reward("boss%d" % offered.find(pick)).ok and run.state.relics.has(pick)
		and not run.state.offers.has("boss"), "%s: taking %s adds it to the run" % [hero, pick])
	_check(run.choose_boss_reward("cache").ok and run.advance_act().ok, "%s: the passage then opens as before" % hero)
	_check(not run._available_relics().any(func(id): return relics[id].get("boss", false)),
		"%s: ordinary rewards never offer boss relics" % hero)
	# A fight's growth comes back to the run, and the next fight starts from it.
	_check(_reach_kind(run, "fight") and run.state.phase == "combat", "%s: the next act reaches a fight" % hero)
	_check(_finish_fast(run, {pick: 7}) and int(run.state.get("bossGrowth", {}).get(pick, 0)) == 7,
		"%s: the fight's growth is kept by the run" % hero)
	# Walk on until the next fight, clearing whatever rooms lie between.
	var fought := false
	for _room in range(12):
		if run.state.phase != "route" and not run.continue_route().ok:
			break
		if run.legal_rooms().is_empty() or not run.enter(run.legal_rooms()[0]).ok:
			break
		if run.state.phase == "combat":
			fought = true
			break
		if not _finish_fast(run):
			break
	_check(fought and int(run.combat_options().get("bossGrowth", {}).get(pick, 0)) == 7,
		"%s: the next fight starts from the kept growth" % hero)
	_check(fought and _finish_fast(run, {pick: 2}) and int(run.state.bossGrowth[pick]) == 7, "%s: growth never falls" % hero)
