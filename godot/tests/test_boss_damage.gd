extends SceneTree

# Checks the four damage boss relics (version 141): Forked Prism, Lingering Peal, Pact of Doubling and
# Gorging Banner. Each one is played in a real fight for every hero: the rule it bends against the same fight
# without it, the counter it grows, and how a larger counter passed in as "bossGrowth" makes it stronger.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Damage = preload("res://scripts/boss/boss_damage.gd")
const Run = preload("res://scripts/act_run.gd")

const IDS := ["forkedPrism", "lingeringPeal", "pactOfDoubling", "gorgingBanner"]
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

func _options(hero: String, relics: Array, growth := {}, memory := {}) -> Dictionary:
	var options := {"seed": 7, "encounter": "rookery", "deck": _deck(hero), "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": hero}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	if not memory.is_empty():
		options["bossMemory"] = memory
	return options

func _fight(rules: Rules, hero: String, relics: Array, growth := {}, memory := {}, enemy_hp := 200) -> Dictionary:
	var state: Dictionary = rules.start(_options(hero, relics, growth, memory))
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

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content()
	for hero in HEROES:
		_forked_prism(rules, hero)
		_lingering_peal(rules, hero)
		_pact_of_doubling(rules, hero)
		_gorging_banner(rules, hero)
	_prism_limits(rules)
	_peal_limits(rules)
	_pact_limits(rules)
	_banner_limits(rules)
	_replays(rules)
	_act_run(Characters.MOTHBINDER)

	print("test_boss_damage: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

# ---- Content ----

func _content() -> void:
	var relics := Content.relics()
	_check(Damage.RULES.size() == 4 and Damage.relics().size() == 4, "the damage group holds four boss relics")
	for id in IDS:
		_check(relics.has(id), id + " is in the game's relics")
		if not relics.has(id):
			continue
		var relic: Dictionary = relics[id]
		_check(relic.get("boss", false) and relic.trigger == "rule" and relic.effects == []
			and relic.introduced_in == BossRelics.VERSION, id + " is a boss rule relic from version 141")
		_check(not relic.has("character"), id + " is shared by every hero")
		_check(relic.rule.begins_with("boss_") and relic.rule in Damage.RULES and relic.rule in Rules.RULE_RELICS
			and Rules.RULE_RELICS.count(relic.rule) == 1, id + " has its own fight rule")
		var sentences: int = relic.description.split(". ").size()
		_check(sentences <= 2 and relic.description.ends_with("."), id + " says what it does in two sentences at most")
		_check(relic.description.contains("Every") or relic.description.contains("Each fight won"), id + " says how it grows")
	_check(Damage.RULES.all(func(rule): return BossRelics.RULES.count(rule) == 1), "each damage boss rule is unique")

# ---- Forked Prism ----

func _forked_prism(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [])
	var base := _dealt(rules, plain, attack)
	_check(base > 0 and plain.enemies[BRACER].hp == 200, "%s: without the prism, an Attack hits only its target" % hero)

	var state := _fight(rules, hero, ["forkedPrism"])
	_check(_dealt(rules, state, attack) == base and state.enemies[BRACER].hp == 200 - base / 2,
		"%s: the prism forks half the hit into the other enemy" % hero)
	_check(_growth(state, "forkedPrism") == 1, "%s: the forked strike grows the prism" % hero)
	# A Skill is no Attack: it forks nothing.
	_dealt(rules, state, _basics(hero)[1])
	_check(state.enemies[BRACER].hp == 200 - base / 2 and _growth(state, "forkedPrism") == 1,
		"%s: a Skill does not fork" % hero)

	var lone := _fight(rules, hero, ["forkedPrism"])
	lone.enemies[BRACER].hp = 0
	_check(_dealt(rules, lone, attack) == base + base / 2 and _growth(lone, "forkedPrism") == 1,
		"%s: a lone enemy takes the fork on top of the hit" % hero)

	var grown := _fight(rules, hero, ["forkedPrism"], {"forkedPrism": 150})
	_check(_dealt(rules, grown, attack) == base and grown.enemies[BRACER].hp == 200 - base,
		"%s: 150 forked strikes fork the whole hit" % hero)
	var huge := _fight(rules, hero, ["forkedPrism"], {"forkedPrism": 300})
	_check(_dealt(rules, huge, attack) == base and huge.enemies[BRACER].hp == 200 - base * 3 / 2,
		"%s: the share keeps rising past the whole hit" % hero)

func _prism_limits(rules: Rules) -> void:
	# The fork lands on Block like any hit, and each enemy struck grows the prism.
	var state := _fight(rules, Characters.STARREADER, ["forkedPrism"])
	state.enemies[BRACER].block = 2
	var base := _dealt(rules, state, "starStrike")
	_check(state.enemies[BRACER].hp == 200 - (base / 2 - 2) and state.enemies[BRACER].block == 0,
		"Block soaks the fork")
	# An enemy's own hits never fork.
	_end(rules, state, 0)
	_check(_growth(state, "forkedPrism") == 1, "enemy attacks do not fork")
	# The fork works out from the hit that lands, so Vulnerable feeds it too.
	var plain := _fight(rules, Characters.STARREADER, [])
	plain.enemies[ATTACKER].status.vulnerable = 2
	var hard := _dealt(rules, plain, "starStrike")
	var sore := _fight(rules, Characters.STARREADER, ["forkedPrism"])
	sore.enemies[ATTACKER].status.vulnerable = 2
	_dealt(rules, sore, "starStrike")
	_check(hard > base and sore.enemies[BRACER].hp == 200 - hard / 2, "the fork is half of the hit as it lands")

# ---- Lingering Peal ----

func _lingering_peal(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [])
	var base := _dealt(rules, plain, attack)
	var plain_kill := _fight(rules, hero, [])
	plain_kill.enemies[ATTACKER].hp = 3
	_dealt(rules, plain_kill, attack)
	_check(plain_kill.enemies[ATTACKER].hp == 0 and plain_kill.enemies[BRACER].hp == 200,
		"%s: without the peal, damage past a kill is lost" % hero)

	var state := _fight(rules, hero, ["lingeringPeal"])
	state.enemies[ATTACKER].hp = 3
	_dealt(rules, state, attack)
	_check(state.enemies[ATTACKER].hp == 0 and state.enemies[BRACER].hp == 200 - (base - 3),
		"%s: the peal carries the overkill to the next enemy" % hero)
	_check(_growth(state, "lingeringPeal") == base - 3, "%s: the overkill carried grows the peal" % hero)

	# The last kill's overkill is banked and opens the next fight.
	var last := _fight(rules, hero, ["lingeringPeal"])
	last.enemies[BRACER].hp = 0
	last.enemies[ATTACKER].hp = 3
	_dealt(rules, last, attack)
	_check(last.result == "victory" and int(last.bossMemory.get("lingeringPeal", 0)) == base - 3,
		"%s: the fight's last overkill is banked for the next fight" % hero)
	var fresh: Dictionary = rules.start(_options(hero, ["lingeringPeal"]))
	var next: Dictionary = rules.start(_options(hero, ["lingeringPeal"], {}, last.bossMemory))
	_check(int(next.enemies[0].hp) == int(fresh.enemies[0].hp) - (base - 3) and int(next.enemies[1].hp) == int(fresh.enemies[1].hp),
		"%s: the bank strikes the next fight's first enemy at its start" % hero)
	_check(int(next.bossMemory.get("lingeringPeal", -1)) == 0, "%s: the bank is spent" % hero)

	var grown := _fight(rules, hero, ["lingeringPeal"], {"lingeringPeal": 80})
	grown.enemies[ATTACKER].hp = 3
	_dealt(rules, grown, attack)
	_check(grown.enemies[BRACER].hp == 200 - (base - 3) * 150 / 100, "%s: 80 overkill carried makes it carry half again" % hero)

func _peal_limits(rules: Rules) -> void:
	# Block on the dying enemy eats into the overkill; Block on the next one soaks the carry.
	var state := _fight(rules, Characters.BELLKEEPER, ["lingeringPeal"], {}, {}, 200)
	state.enemies[ATTACKER].hp = 1
	state.enemies[BRACER].block = 2
	var instance: Dictionary = rules._add_card(state, "bellHammer")
	state.piles.hand.append(instance)
	_play(rules, state, instance)
	_check(state.enemies[BRACER].block == 0 and state.enemies[BRACER].hp == 200 - (7 - 1 - 2),
		"Block soaks the carried overkill")
	# A carry that kills carries on again, and the chain banks what is left.
	var chain := _fight(rules, Characters.BELLKEEPER, ["lingeringPeal"], {"lingeringPeal": 0})
	chain.enemies[ATTACKER].hp = 1
	chain.enemies[BRACER].hp = 2
	var hammer: Dictionary = rules._add_card(chain, "bellHammer")
	chain.piles.hand.append(hammer)
	_play(rules, chain, hammer)
	_check(chain.result == "victory" and int(chain.bossMemory.lingeringPeal) == 4 and _growth(chain, "lingeringPeal") == 10,
		"each carried kill carries on, and the rest is banked")
	# Banks add up from fight to fight.
	var again := _fight(rules, Characters.BELLKEEPER, ["lingeringPeal"], {}, {"lingeringPeal": 0})
	again.bossMemory["lingeringPeal"] = 5
	again.enemies[BRACER].hp = 0
	again.enemies[ATTACKER].hp = 1
	var strike: Dictionary = rules._add_card(again, "bellHammer")
	again.piles.hand.append(strike)
	_play(rules, again, strike)
	_check(int(again.bossMemory.lingeringPeal) == 11, "a new bank adds to an unspent one")
	# A bank big enough clears the next fight before the first card.
	var flood: Dictionary = rules.start(_options(Characters.MOTHBINDER, ["lingeringPeal"], {}, {"lingeringPeal": 999}))
	_check(flood.result == "victory" and int(flood.bossMemory.lingeringPeal) > 0,
		"a huge bank sweeps the next fight and banks again")

# ---- Pact of Doubling ----

func _pact_of_doubling(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [])
	var base := _dealt(rules, plain, attack)
	_end(rules, plain, 0)
	var plain_taken: int = 50 - int(plain.player.hp)

	var state := _fight(rules, hero, ["pactOfDoubling"])
	_check(_dealt(rules, state, attack) == base * 2, "%s: the pact doubles your hits" % hero)
	_end(rules, state, 0)
	_check(plain_taken > 0 and 50 - int(state.player.hp) == plain_taken * 2, "%s: the pact doubles the hits you take" % hero)
	_check(_growth(state, "pactOfDoubling") == 0, "%s: an unwon fight adds nothing" % hero)

	var win := _fight(rules, hero, ["pactOfDoubling"])
	win.enemies[BRACER].hp = 1
	win.enemies[ATTACKER].hp = 1
	_dealt(rules, win, attack, BRACER)
	_check(_growth(win, "pactOfDoubling") == 0, "%s: one fall is not a win" % hero)
	_dealt(rules, win, attack)
	_check(win.result == "victory" and _growth(win, "pactOfDoubling") == 1, "%s: a fight won grows the pact" % hero)

	var eased := _fight(rules, hero, ["pactOfDoubling"], {"pactOfDoubling": 5})
	_dealt(rules, eased, attack)
	_end(rules, eased, 0)
	_check(50 - int(eased.player.hp) < plain_taken * 2 and 50 - int(eased.player.hp) > plain_taken,
		"%s: five wins take some of the doubling off what you take" % hero)
	var tamed := _fight(rules, hero, ["pactOfDoubling"], {"pactOfDoubling": 10})
	_check(_dealt(rules, tamed, attack) == base * 2, "%s: ten wins leave your hits doubled" % hero)
	_end(rules, tamed, 0)
	_check(50 - int(tamed.player.hp) == plain_taken, "%s: ten wins bring what you take back to normal" % hero)
	var wild := _fight(rules, hero, ["pactOfDoubling"], {"pactOfDoubling": 20})
	_check(_dealt(rules, wild, attack) == base * 3, "%s: twenty wins make your hits triple" % hero)

func _pact_limits(rules: Rules) -> void:
	# Poison is damage too, and doubles; so does the HP a card costs you.
	var plain := _fight(rules, Characters.MOTHBINDER, [])
	plain.enemies[ATTACKER].status.poison = 5
	var poisoned := _fight(rules, Characters.MOTHBINDER, ["pactOfDoubling"])
	poisoned.enemies[ATTACKER].status.poison = 5
	_end(rules, plain, 99)
	_end(rules, poisoned, 99)
	_check(200 - int(poisoned.enemies[ATTACKER].hp) == 2 * (200 - int(plain.enemies[ATTACKER].hp))
		and 200 - int(plain.enemies[ATTACKER].hp) > 0, "Poison on enemies doubles")
	var state := _fight(rules, Characters.BELLKEEPER, ["pactOfDoubling"])
	rules._card_effect(state, {"kind": "selfLoss", "amount": 3}, -1)
	_check(int(state.player.hp) == 44, "HP you pay doubles too")
	# Block soaks the doubled hit, not the plain one.
	var guarded := _fight(rules, Characters.BELLKEEPER, ["pactOfDoubling"])
	var unguarded := _fight(rules, Characters.BELLKEEPER, [])
	_end(rules, unguarded, 0)
	var hit: int = 50 - int(unguarded.player.hp)
	_end(rules, guarded, hit)
	_check(int(guarded.player.hp) == 50 - hit, "Block soaks only part of a doubled hit")

# ---- Gorging Banner ----

func _gorging_banner(rules: Rules, hero: String) -> void:
	var attack: String = _basics(hero)[0]
	var plain := _fight(rules, hero, [])
	plain.player.block = 0
	var base := _dealt(rules, plain, attack)
	_check(int(plain.player.hp) == 50, "%s: without the banner, an Attack heals nothing" % hero)

	var state := _fight(rules, hero, ["gorgingBanner"])
	state.player.block = 0
	_check(_dealt(rules, state, attack) == base and int(state.player.hp) == 50 + base and int(state.player.block) == 0,
		"%s: the banner heals the HP the Attack took" % hero)
	_check(_growth(state, "gorgingBanner") == base, "%s: HP drunk grows the banner" % hero)

	var full := _fight(rules, hero, ["gorgingBanner"])
	full.player.hp = 62
	full.player.block = 0
	_dealt(rules, full, attack)
	_check(int(full.player.hp) == 64 and int(full.player.maxHp) == 64 and int(full.player.block) == base - 2,
		"%s: healing past full HP becomes Block, and max HP stays" % hero)

	var grown := _fight(rules, hero, ["gorgingBanner"], {"gorgingBanner": 100})
	grown.player.hp = 64
	grown.player.block = 0
	_dealt(rules, grown, attack)
	_check(int(grown.player.block) == base + 2, "%s: 100 HP drunk adds 2 Block to each hit" % hero)

func _banner_limits(rules: Rules) -> void:
	# A hit into Block drinks nothing, but a grown banner still gives its Block.
	var state := _fight(rules, Characters.GLASSWRIGHT, ["gorgingBanner"], {"gorgingBanner": 50})
	state.player.block = 0
	state.enemies[ATTACKER].block = 99
	var instance: Dictionary = rules._add_card(state, "glassScore")
	state.piles.hand.append(instance)
	_play(rules, state, instance)
	_check(int(state.player.hp) == 50 and int(state.player.block) == 1 and _growth(state, "gorgingBanner") == 50,
		"a hit into Block gives only the banner's Block")
	# Poison is no Attack: it drinks nothing.
	var poisoned := _fight(rules, Characters.MOTHBINDER, ["gorgingBanner"])
	poisoned.enemies[ATTACKER].status.poison = 5
	_end(rules, poisoned, 99)
	_check(int(poisoned.player.hp) == 50 and _growth(poisoned, "gorgingBanner") == 0, "Poison does not feed the banner")

# ---- All four together, and replays ----

func _replays(rules: Rules) -> void:
	for hero in HEROES:
		var options := _options(hero, IDS, {"forkedPrism": 40, "lingeringPeal": 30, "pactOfDoubling": 3, "gorgingBanner": 60},
			{"lingeringPeal": 4})
		options.seed = 11
		var state: Dictionary = rules.start(options)
		for _step in range(60):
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
		_check(state.result == "victory", "%s: a real fight with all four relics is won" % hero)
		_check(IDS.all(func(id): return _growth(state, id) >= int(options.bossGrowth[id])), "%s: counters never fall" % hero)
		_check(_growth(state, "pactOfDoubling") == 4, "%s: the won fight grows the pact" % hero)
		_check(again.get("events", []) == state.events and again.get("bossGrowth", {}) == state.bossGrowth
			and again.get("bossMemory", {}) == state.bossMemory, "%s: the fight replays the same from its commands" % hero)

# ---- The run keeps growth and the peal's bank ----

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

func _receipt(run: RefCounted, growth := {}, memory := {}) -> Dictionary:
	var options: Dictionary = run.combat_options()
	var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
		"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true)}
	if options.has("character"):
		receipt["character"] = options.character
	if not growth.is_empty():
		receipt["bossGrowth"] = growth
	if not memory.is_empty():
		receipt["bossMemory"] = memory
	return receipt

func _finish_fast(run: RefCounted, growth := {}, memory := {}) -> bool:
	match run.state.phase:
		"combat":
			if not run.finish_combat(_receipt(run, growth, memory)).ok:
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
	var ours: Array = offered.filter(func(id): return id in IDS)
	_check(not ours.is_empty(), "%s: the passage can offer a damage boss relic" % hero)
	if ours.is_empty():
		return
	var pick: String = ours[0]
	_check(run.choose_boss_reward("boss%d" % offered.find(pick)).ok and run.state.relics.has(pick),
		"%s: taking %s adds it to the run" % [hero, pick])
	if run.state.offers.has("cards"):
		run.choose_boss_reward("card:")
	if run.state.phase == "boss_reward":
		run.choose_boss_reward("cache")
	_check(run.advance_act().ok, "%s: the next act opens" % hero)
	_check(_reach_kind(run, "fight") and run.state.phase == "combat", "%s: the next act reaches a fight" % hero)
	_check(_finish_fast(run, {pick: 7}, {"lingeringPeal": 12}) and int(run.state.get("bossGrowth", {}).get(pick, 0)) == 7
		and int(run.state.get("bossMemory", {}).get("lingeringPeal", 0)) == 12,
		"%s: the run keeps the fight's growth and the peal's bank" % hero)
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
	var options: Dictionary = run.combat_options() if fought else {}
	_check(fought and int(options.get("bossGrowth", {}).get(pick, 0)) == 7
		and int(options.get("bossMemory", {}).get("lingeringPeal", 0)) == 12,
		"%s: the next fight starts from the kept growth and bank" % hero)
