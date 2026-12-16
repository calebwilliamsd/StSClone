extends SceneTree

# Checks the Mothbinder's boss relics (version 141): each changes how the Chrysalis plays in a real fight,
# each grows from play, more growth passed into a fight makes each stronger, a fight replays the same,
# and a Mothbinder run offers them after an act's boss.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const Moth = preload("res://scripts/boss/boss_moth.gd")

const DECK := ["wingJab", "wingJab", "wingJab", "wingJab", "wingJab",
	"silkGuard", "silkGuard", "silkGuard", "silkGuard", "silkGuard"]
const CRADLE := "thousandfoldCradle"
const NIGHTJAR := "nightjarVeil"
const PUPA := "feveredPupa"
const SPINNERET := "spinneretHeart"
const IDS := [CRADLE, NIGHTJAR, PUPA, SPINNERET]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _options(relics: Array, growth := {}, encounter := "rookery") -> Dictionary:
	return {"seed": 7, "encounter": encounter, "deck": DECK, "relics": relics, "potions": [], "hp": 50, "maxHp": 62,
		"character": Characters.MOTHBINDER, "bossGrowth": growth}

func _fight(rules: Rules, relics: Array, growth := {}, encounter := "rookery") -> Dictionary:
	var state: Dictionary = rules.start(_options(relics, growth, encounter))
	for enemy in state.enemies:
		enemy.hp = 200
		enemy.maxHp = 200
	return state

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _give(rules: Rules, state: Dictionary, card_id: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card_id)
	state.piles.hand.append(instance)
	return instance

func _play(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _wrap(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	state.chrysalis.silk = maxi(1, int(state.chrysalis.silk))
	return rules.dispatch(state, {"type": "wrap", "uid": instance.uid}).ok

# Ends the turn with every enemy asleep, so the hero takes no damage and the Chrysalis ages.
func _quiet_turn(rules: Rules, state: Dictionary) -> void:
	for enemy in state.enemies:
		enemy["slumber"] = true
	rules.dispatch(state, {"type": "end"})

func _grown(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _enemy_hp(state: Dictionary) -> int:
	return state.enemies.reduce(func(total, enemy): return total + int(enemy.hp), 0)

# Every copy of a card in the fight that carries a hatched form.
func _formed(state: Dictionary, card_id: String) -> int:
	var count := 0
	for pile in ["hand", "draw", "discard", "exhaust"]:
		for instance in state.piles[pile]:
			if instance.card == card_id and instance.has("form"):
				count += 1
	return count

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_definition_checks()
	_cradle_checks(rules)
	_nightjar_checks(rules)
	_pupa_checks(rules)
	_spinneret_checks(rules)
	_other_hero_checks(rules)
	_replay_checks(rules)
	_run_checks()
	print("test_boss_moth: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _definition_checks() -> void:
	var relics := Content.relics()
	var rules_seen := []
	for id in IDS:
		var relic: Dictionary = relics.get(id, {})
		_check(relic.get("boss", false) and relic.get("trigger") == "rule", id + " is a boss rule relic")
		_check(relic.get("character") == Characters.MOTHBINDER, id + " belongs to the Mothbinder")
		_check(relic.get("rule", "") in Moth.RULES and relic.rule.begins_with("boss_") and not relic.rule in rules_seen,
			id + " has its own boss_ rule")
		rules_seen.append(relic.get("rule", ""))
		_check(relic.get("rule", "") in BossRelics.RULES and relic.get("rule", "") in Rules.RULE_RELICS, id + " reaches the fight")
		_check(relic.get("description", "").contains("Grows") and relic.description.split(". ").size() <= 2,
			id + " says how it grows in two sentences")
	_check(Moth.RULES.size() == 4 and rules_seen.size() == 4, "four Mothbinder boss relics")

# Thousandfold Cradle: the turn's first hatch leaves a copy in its form; growth adds more copies.
func _cradle_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	var state := _fight(rules, [CRADLE])
	for fight in [plain, state]:
		_wrap(rules, fight, _give(rules, fight, "silkGuard"))
		_wrap(rules, fight, _give(rules, fight, "silkGuard"))
		_quiet_turn(rules, fight)
		rules.dispatch(fight, {"type": "hatch", "slot": 0})
		rules.dispatch(fight, {"type": "hatch", "slot": 0})
		_quiet_turn(rules, fight)
	_check(_formed(plain, "silkGuard") == 2, "without the Cradle two hatched cards stay two")
	_check(_formed(state, "silkGuard") == 3, "the Cradle copies the turn's first hatch: %d" % _formed(state, "silkGuard"))
	var quick := 0
	for pile in ["hand", "draw", "discard"]:
		quick += state.piles[pile].filter(func(item): return item.card == "silkGuard" and item.get("form", "") == "quick").size()
	_check(quick == 3, "the copy keeps the Quick form: %d" % quick)
	_check(_grown(state, CRADLE) == 2, "the Cradle grows 1 per hatch: %d" % _grown(state, CRADLE))
	var big := _fight(rules, [CRADLE], {CRADLE: 10})
	_wrap(rules, big, _give(rules, big, "silkGuard"))
	_wrap(rules, big, _give(rules, big, "silkGuard"))
	_quiet_turn(rules, big)
	rules.dispatch(big, {"type": "hatch", "slot": 0})
	rules.dispatch(big, {"type": "hatch", "slot": 0})
	_quiet_turn(rules, big)
	_check(_formed(big, "silkGuard") == 4, "at 10 growth both hatches are copied: %d" % _formed(big, "silkGuard"))
	_check(_grown(big, CRADLE) == 12, "growth carries in and climbs: %d" % _grown(big, CRADLE))
	# A Ghost's copy is a Ghost too, and plays twice.
	var ghost := _fight(rules, [CRADLE])
	var guard := _give(rules, ghost, "silkGuard")
	_wrap(rules, ghost, guard)
	for _turn in range(3):
		_quiet_turn(rules, ghost)
	_quiet_turn(rules, ghost)
	var ghosts := 0
	for pile in ["hand", "draw", "discard"]:
		ghosts += ghost.piles[pile].filter(func(item): return item.card == "silkGuard" and item.get("form", "") == "ghost").size()
	_check(ghosts == 2, "a Ghost hatching on its own is copied as a Ghost: %d" % ghosts)

# Nightjar Veil: Nets the biggest enemy attack within its reach each turn, and Stolen Dreams swell while wrapped.
func _nightjar_checks(rules: Rules) -> void:
	var plain := _fight(rules, [], {}, "corroded")
	_check(plain.chrysalis.slots.is_empty() and rules.net_damage(plain, 0) == 8, "the Beadle means to hit for 8")
	var small := _fight(rules, [NIGHTJAR], {}, "corroded")
	_check(small.chrysalis.slots.is_empty() and rules.net_damage(small, 0) == 8, "at 0 growth the Veil cannot reach an 8")
	var big := _fight(rules, [NIGHTJAR], {NIGHTJAR: 2}, "corroded")
	_check(big.chrysalis.slots.size() == 1 and big.chrysalis.slots[0].instance.card == Moth.STOLEN_DREAM
		and int(big.chrysalis.slots[0].instance.dream) == 8 and big.enemies[0].get("slumber", false),
		"at 2 growth the Veil Nets the 8 at the turn's start")
	# With two attacks in reach it takes the bigger one.
	var pair := _fight(rules, [NIGHTJAR], {NIGHTJAR: 50}, "bell_escort")
	_check(pair.chrysalis.slots.size() == 1 and int(pair.chrysalis.slots[0].instance.dream) == 8,
		"the Veil Nets the biggest attack it can reach")
	var rookery := _fight(rules, [NIGHTJAR], {}, "rookery")
	_check(rookery.chrysalis.slots.size() == 1 and int(rookery.chrysalis.slots[0].instance.dream) == 5, "a 5 is in reach at 0 growth")
	# The Net counts once the next hook reads the log; the Dream swells each turn it stays wrapped.
	_quiet_turn(rules, rookery)
	var dream: Dictionary = rookery.chrysalis.slots[0].instance
	_check(_grown(rookery, NIGHTJAR) == 1, "a Net grows the Veil: %d" % _grown(rookery, NIGHTJAR))
	_check(int(dream.dream) == 7, "the wrapped Dream swells by 2: %d" % int(dream.dream))
	var swelling := _fight(rules, [NIGHTJAR], {NIGHTJAR: 16}, "rookery")
	_quiet_turn(rules, swelling)
	_check(int(swelling.chrysalis.slots[0].instance.dream) == 5 + 4, "at 16 growth a Dream swells by 4: %d"
		% int(swelling.chrysalis.slots[0].instance.dream))
	# The hatched Dream deals its swollen damage.
	rookery.energy = 3
	_check(rules.dispatch(rookery, {"type": "hatch", "slot": 0}).ok, "hatch the Stolen Dream")
	var before := _enemy_hp(rookery)
	_check(_play(rules, rookery, dream), "play the swollen Dream")
	_check(before - _enemy_hp(rookery) >= 7, "the Dream strikes with what it stole and grew: %d" % (before - _enemy_hp(rookery)))
	# A full Chrysalis has no room to Net.
	var full := _fight(rules, [NIGHTJAR], {NIGHTJAR: 50}, "corroded")
	full.chrysalis.slots.clear()
	for _slot in range(3):
		full.chrysalis.slots.append({"instance": rules._add_card(full, "wingJab"), "age": 0})
	full.enemies[0].erase("slumber")
	rules.dispatch(full, {"type": "end"})
	_check(full.chrysalis.slots.size() == 3 and not full.chrysalis.slots.any(func(slot): return slot.instance.card == Moth.STOLEN_DREAM),
		"with the Chrysalis full nothing is Netted")

# Fevered Pupa: wrapped cards age twice each turn, and Ghosts return instead of exhausting.
func _pupa_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	var state := _fight(rules, [PUPA])
	_check(plain.chrysalis.ghost_keep == 0 and state.chrysalis.ghost_keep == 1, "the Pupa keeps one Ghost a fight")
	var guard := _give(rules, state, "silkGuard")
	_wrap(rules, state, guard)
	var plain_guard := _give(rules, plain, "silkGuard")
	_wrap(rules, plain, plain_guard)
	_quiet_turn(rules, state)
	_quiet_turn(rules, plain)
	_check(state.chrysalis.slots[0].age == 2 and plain.chrysalis.slots[0].age == 1, "one turn ages a wrapped card twice")
	_check(rules.view(state).chrysalis.slots[0].form == "heavy", "after one turn it is already Heavy")
	_quiet_turn(rules, state)
	_check(state.chrysalis.slots.is_empty() and guard.get("form", "") == "ghost" and state.piles.hand.has(guard),
		"after two turns a Ghost hatches")
	state.energy = 3
	_check(_play(rules, state, guard), "play the Ghost")
	_check(state.piles.discard.has(guard) and not state.piles.exhaust.has(guard), "the Ghost returns to the discard pile")
	_check(_grown(state, PUPA) == 1, "a Ghost hatching grows the Pupa: %d" % _grown(state, PUPA))
	var grown := _fight(rules, [PUPA], {PUPA: 8})
	_check(grown.chrysalis.ghost_keep == 3, "at 8 growth three Ghosts return each fight: %d" % grown.chrysalis.ghost_keep)
	# Reaching a step inside the fight keeps one more Ghost at once.
	var stepping := _fight(rules, [PUPA], {PUPA: 3})
	_check(stepping.chrysalis.ghost_keep == 1, "at 3 growth one Ghost returns")
	_wrap(rules, stepping, _give(rules, stepping, "wingJab"))
	_quiet_turn(rules, stepping)
	_quiet_turn(rules, stepping)
	_quiet_turn(rules, stepping)
	_check(_grown(stepping, PUPA) == 4 and stepping.chrysalis.ghost_keep == 2, "the fourth Ghost hatched adds a kept Ghost: %d"
		% stepping.chrysalis.ghost_keep)

# Spinneret Heart: the first Attack or Skill each turn wraps itself, and each wrapped card adds damage to every hit.
func _spinneret_checks(rules: Rules) -> void:
	var plain := _fight(rules, [])
	var state := _fight(rules, [SPINNERET])
	for fight in [plain, state]:
		fight.energy = 9
	var first := _give(rules, state, "wingJab")
	var before := _enemy_hp(state)
	_check(_play(rules, state, first), "play the first Wing Jab")
	_check(before - _enemy_hp(state) == 6, "with nothing wrapped it deals 6")
	_check(state.chrysalis.slots.size() == 1 and state.chrysalis.slots[0].instance == first and not state.piles.discard.has(first),
		"the first card of the turn wraps itself")
	var second := _give(rules, state, "wingJab")
	before = _enemy_hp(state)
	_play(rules, state, second)
	_check(before - _enemy_hp(state) == 7, "one wrapped card adds 1 to the hit: %d" % (before - _enemy_hp(state)))
	_check(state.piles.discard.has(second) and state.chrysalis.slots.size() == 1, "only the first card a turn wraps itself")
	var plain_first := _give(rules, plain, "wingJab")
	_play(rules, plain, plain_first)
	_check(plain.chrysalis.slots.is_empty() and plain.piles.discard.has(plain_first), "without the Heart a card goes to the discard pile")
	_quiet_turn(rules, state)
	_check(_grown(state, SPINNERET) == 1, "a wrap grows the Heart: %d" % _grown(state, SPINNERET))
	# The next turn's first card wraps itself too, and Powers never do.
	state.energy = 9
	var power := _give(rules, state, "deepSleep")
	_play(rules, state, power)
	_check(state.chrysalis.slots.size() == 1, "a Power does not wrap itself")
	var skill := _give(rules, state, "silkGuard")
	_play(rules, state, skill)
	_check(state.chrysalis.slots.size() == 2 and state.chrysalis.slots[1].instance == skill, "a Skill can be the card that wraps")
	# Growth raises the damage each wrapped card adds.
	var big := _fight(rules, [SPINNERET], {SPINNERET: 20})
	big.energy = 9
	for _slot in range(2):
		big.chrysalis.slots.append({"instance": rules._add_card(big, "silkGuard"), "age": 0})
	before = _enemy_hp(big)
	_play(rules, big, _give(rules, big, "wingJab"))
	_check(before - _enemy_hp(big) == 6 + 2 * 3, "at 20 growth two wrapped cards add 6 to the hit: %d" % (before - _enemy_hp(big)))
	_check(rules.preview(big, _give(rules, big, "wingJab"), 0).size() == 1
		and int(rules.preview(big, big.piles.hand[-1], 0)[0].amount) >= 6 + 3 * 3, "the preview shows the bonus")

# The relics need the Chrysalis; a Mothbinder with an older deck has none, and the relics then do nothing.
func _other_hero_checks(rules: Rules) -> void:
	var options := {"seed": 7, "encounter": "rookery", "deck": ["mothNick", "mothNick", "mothGuard", "mothGuard"],
		"relics": IDS.duplicate(), "potions": [], "hp": 50, "maxHp": 62, "character": Characters.MOTHBINDER}
	var state: Dictionary = rules.start(options)
	_check(not state.is_empty() and not state.has("chrysalis"), "an older Mothbinder deck starts with the relics and no Chrysalis")
	if state.is_empty():
		return
	state.energy = 9
	for instance in state.piles.hand.duplicate():
		_play(rules, state, instance)
	rules.dispatch(state, {"type": "end"})
	_check(state.result == null and state.bossGrowth.is_empty(), "nothing grows without a Chrysalis")

# A fight with all four relics replays to the same state.
func _replay_checks(rules: Rules) -> void:
	var options := _options(IDS.duplicate(), {NIGHTJAR: 3, PUPA: 2})
	var state: Dictionary = rules.start(options)
	for _turn in range(6):
		if state.result != null:
			break
		for slot in range(state.chrysalis.slots.size()):
			if int(state.chrysalis.slots[slot].age) >= 1:
				rules.dispatch(state, {"type": "hatch", "slot": slot})
				break
		for _card in range(4):
			var playable: Array = state.piles.hand.filter(func(item): return int(rules._card_of(item).cost) <= int(state.energy))
			if playable.is_empty() or state.result != null:
				break
			_play(rules, state, playable[0])
		if state.result == null and not state.piles.hand.is_empty() and rules.rejection(state, {"type": "wrap", "uid": state.piles.hand[0].uid}) == null:
			rules.dispatch(state, {"type": "wrap", "uid": state.piles.hand[0].uid})
		if state.result == null:
			rules.dispatch(state, {"type": "end"})
	var again: Dictionary = rules.replay(options, state.commands)
	_check(not again.is_empty() and again.bossGrowth == state.bossGrowth and again.enemies == state.enemies
		and again.player == state.player and again.piles == state.piles, "the fight replays the same")
	_check(IDS.any(func(id): return _grown(state, id) > 0), "the relics grew over six turns: " + str(state.bossGrowth))

func _room_index(run: RefCounted) -> Dictionary:
	var index := {}
	for row in run.state["map"]:
		for room in row:
			index[room["id"]] = room
	return index

func _path_to_kind(run: RefCounted, kind: String) -> Array:
	var index := _room_index(run)
	var paths := []
	for room in run.state["map"][0]:
		paths.append([room["id"]])
	while not paths.is_empty():
		var path: Array = paths.pop_front()
		var room: Dictionary = index[path[-1]]
		if room["kind"] == kind:
			return path
		for next_id in room["next"]:
			var next_path: Array = path.duplicate()
			next_path.append(next_id)
			paths.append(next_path)
	return []

func _finish_fast(run: RefCounted, growth := {}) -> bool:
	match run.state["phase"]:
		"combat":
			var options: Dictionary = run.combat_options()
			var receipt := {"seed": options["seed"], "encounter": options["encounter"], "result": "victory",
				"character": run.character_id(), "player": {"hp": run.state["hp"], "maxHp": run.state["maxHp"]},
				"potions": run.state["potions"].duplicate(true), "bossGrowth": growth}
			if not run.finish_combat(receipt)["ok"]:
				return false
			if run.state["phase"] == "reward":
				return run.choose_reward("skip")["ok"]
			return true
		"rest":
			if run.state["offers"]["heal"] > 0:
				return run.choose_rest("heal")["ok"]
			if run.state.offers.upgradable.is_empty():
				return run.choose_rest("leave").ok
			return run.choose_rest("upgrade", run.state["offers"]["upgradable"][0])["ok"]
		"event":
			return run.choose_event("leave")["ok"]
		"shop":
			return run.shop_action("leave")["ok"]
		"treasure":
			return run.claim_treasure()["ok"]
	return false

func _reach_kind(run: RefCounted, kind: String) -> bool:
	var path := _path_to_kind(run, kind)
	if path.is_empty():
		return false
	for room_id in path:
		if not run.enter(room_id)["ok"]:
			return false
		if run.state["roomKind"] == kind:
			return true
		if not _finish_fast(run):
			return false
		if run.state.phase != "route" and not run.continue_route()["ok"]:
			return false
	return false

func _run_checks() -> void:
	var relics := Content.relics()
	var run := Run.new(42, [], 3, 0, Run.VERSION, Characters.MOTHBINDER)
	_check(run.character_id() == Characters.MOTHBINDER, "a Mothbinder run")
	_check(_reach_kind(run, "boss") and _finish_fast(run) and run.state.phase == "boss_reward", "the Mothbinder beats the first boss")
	var offered: Array = run.state.offers.get("boss", [])
	var own := offered.filter(func(id): return relics[id].get("character", "") == Characters.MOTHBINDER)
	_check(own.size() == BossRelics.OWN_OFFERS and own.all(func(id): return id in IDS), "two of the Mothbinder's boss relics are offered: " + str(offered))
	_check(offered.all(func(id): return relics[id].get("character", Characters.MOTHBINDER) == Characters.MOTHBINDER),
		"no other hero's boss relic is offered")
	var picked: String = offered[0]
	_check(run.choose_boss_reward("boss0").ok and run.state.relics.has(picked) and not run.state.offers.has("boss"), "take " + picked)
	_check(run.choose_boss_reward("cache").ok and run.advance_act().ok, "go on to the next act")
	# The growth a fight brings back is kept and carried into the next fight.
	_check(_reach_kind(run, "boss") and run.state.phase == "combat", "reach the next act's boss fight")
	_check(run.combat_options().get("bossGrowth", {}).get(picked, 0) == 0, "no growth before a fight with it")
	_check(_finish_fast(run, {picked: 5}) and int(run.state.bossGrowth.get(picked, 0)) == 5, "a fight's growth is kept")
	var second: Array = run.state.offers.get("boss", [])
	_check(second.size() >= 1 and not second.has(picked), "the second passage offers boss relics not yet owned: " + str(second))
	_check(run.choose_boss_reward("boss0").ok and run.choose_boss_reward("cache").ok and run.advance_act().ok, "go on to the last act")
	_check(_reach_kind(run, "boss") and int(run.combat_options().get("bossGrowth", {}).get(picked, 0)) == 5,
		"the kept growth goes into a later act's fights")
	var options: Dictionary = Rules.new().start(_options([picked], {picked: 5}))
	_check(_grown(options, picked) == 5, "a fight starts with the run's growth")
	var bell := Run.new(42, [], 3, 0, Run.VERSION, Characters.BELLKEEPER)
	_check(_reach_kind(bell, "boss") and _finish_fast(bell) and bell.state.phase == "boss_reward", "the Bellkeeper beats the first boss")
	_check(not bell.state.offers.get("boss", []).any(func(id): return id in IDS), "a Bellkeeper is never offered a Mothbinder boss relic")
