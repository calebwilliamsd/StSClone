extends SceneTree

# Checks the Bellkeeper's boss relics (version 141). Each changes a rule of the Bell and grows over the run:
# Tithe Clapper strikes again at the end of the turn for every ring, Sounding Board lets cards that don't exhaust
# peal, Passing Bell turns each kill into a chord, and Founder's Mold returns exhausted cards each turn.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const BossRelics = preload("res://scripts/boss_relics.gd")
const BossBell = preload("res://scripts/boss/boss_bell.gd")
const Run = preload("res://scripts/act_run.gd")

const DECK := ["clapperStrike", "clapperStrike", "clapperStrike", "clapperStrike", "tollGuard", "tollGuard",
	"tollGuard", "tollGuard", "hammerOn", "hallowedWard"]
const IDS := ["titheClapper", "soundingBoard", "passingBell", "foundersMold"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, hand := [], growth := {}, enemy_hp := 400) -> Dictionary:
	var options := {"seed": 7, "encounter": "corroded", "deck": DECK, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": Characters.BELLKEEPER, "version": Characters.LATEST_VERSION}
	if not growth.is_empty():
		options["bossGrowth"] = growth
	var state: Dictionary = rules.start(options)
	_check(state.has("bell"), "the fight has a Bell")
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = maxi(enemy_hp, 1)
		enemy.block = 0
	if not hand.is_empty():
		_set_hand(rules, state, hand)
	return state

func _set_hand(rules: Rules, state: Dictionary, hand: Array) -> void:
	state.piles.hand = []
	for id in hand:
		state.piles.hand.append(rules._add_card(state, id))

## Plays the first copy of a card in hand with plenty of Energy and returns that command's events.
func _play(rules: Rules, state: Dictionary, id: String, target := 0) -> Array:
	var start: int = state.events.size()
	for instance in state.piles.hand:
		if instance.card == id:
			state.energy = 20
			var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
			var result: Dictionary = rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim})
			_check(result.ok, id + " plays")
			return state.events.slice(start)
	_check(false, id + " is in hand")
	return []

func _end_turn(rules: Rules, state: Dictionary) -> Array:
	var start: int = state.events.size()
	for enemy in state.enemies:
		enemy.block = 0
	_check(rules.dispatch(state, {"type": "end"}).ok, "the turn ends")
	return state.events.slice(start)

func _rings(events: Array) -> Array:
	return events.filter(func(event): return event.kind == "bell_ring")

func _flashes(events: Array, id: String) -> int:
	return events.filter(func(event): return event.kind == "relic" and event.get("id") == id).size()

# The damage each enemy takes from Tithe Clapper's strikes: the hits that follow its flash.
func _tithe_hits(events: Array) -> Array:
	var hits := []
	var after := false
	for event in events:
		if event.kind == "relic" and event.get("id") == "titheClapper":
			after = true
		elif after and event.kind == "damage" and int(event.target) >= 0:
			hits.append(int(event.amount) + int(event.absorbed))
		elif after and not event.kind in ["death", "damage"]:
			break
	return hits

func _growth(state: Dictionary, id: String) -> int:
	return int(state.get("bossGrowth", {}).get(id, 0))

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	for id in IDS:
		_check(relics.has(id) and relics[id].get("boss", false) and relics[id].trigger == "rule"
			and relics[id].get("character") == Characters.BELLKEEPER and relics[id].rule in BossBell.RULES
			and relics[id].rule.begins_with("boss_") and not relics[id].description.is_empty(),
			id + " is a Bellkeeper boss rule relic")
	_check(BossBell.RULES.size() == IDS.size() and BossBell.RULES.all(func(rule): return rule in Rules.RULE_RELICS),
		"every rule is a fight rule relic")
	var rule_names := {}
	for id in relics:
		if relics[id].has("rule") and relics[id].rule in BossBell.RULES:
			rule_names[relics[id].rule] = rule_names.get(relics[id].rule, 0) + 1
	_check(rule_names.size() == 4 and rule_names.values().all(func(count): return count == 1), "each rule belongs to one relic")
	_tithe_clapper(rules)
	_sounding_board(rules)
	_passing_bell(rules)
	_founders_mold(rules)
	_whole_fights(rules)
	_act_run()
	print("test_boss_bell: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _tithe_clapper(rules: Rules) -> void:
	# Without the relic, a ring is paid once and the turn ends quietly.
	var plain := _fight(rules, [], ["hammerOn", "tollGuard"])
	plain.bell.peals = ["brass", "brass"]
	_play(rules, plain, "hammerOn")
	_check(_tithe_hits(_end_turn(rules, plain)).is_empty(), "without Tithe Clapper nothing strikes at the end of the turn")

	# With it, a ring this turn strikes every enemy again at the end of the turn for 3 plus the Tithe.
	var state := _fight(rules, ["titheClapper"], ["hammerOn", "tollGuard"])
	var enemies: int = state.enemies.size()
	state.bell.peals = ["brass", "brass"]
	_check(_rings(_play(rules, state, "hammerOn")).size() == 1, "the Bell rings once")
	var events := _end_turn(rules, state)
	_check(_flashes(events, "titheClapper") == 1, "Tithe Clapper flashes at the end of the turn")
	var hits := _tithe_hits(events)
	_check(hits.size() == enemies and hits.all(func(hit): return hit == 4), "one ring strikes every enemy for 3 + 1: " + str(hits))
	_check(_growth(state, "titheClapper") == 1, "the Tithe grew by 1 for the ring")

	# A silver ring deals no damage by itself, but the Tithe still strikes; two rings strike twice.
	state = _fight(rules, ["titheClapper"], ["hallowedWard", "hammerOn", "tollGuard"])
	state.bell.peals = ["silver", "silver"]
	var rang := _rings(_play(rules, state, "hallowedWard"))
	_check(rang.size() == 1 and rang[0].damage == 0, "a silver ring deals no damage of its own")
	state.bell.peals = ["brass", "brass"]
	_play(rules, state, "hammerOn")
	hits = _tithe_hits(_end_turn(rules, state))
	_check(hits.size() == 2 * enemies and hits.slice(0, enemies).all(func(hit): return hit == 5)
		and hits.slice(enemies).all(func(hit): return hit == 5), "two rings strike twice for 3 + 2: " + str(hits))
	_check(_growth(state, "titheClapper") == 2, "two rings grew the Tithe by 2")

	# The next turn starts the count again: no ring, no strike, and the Tithe keeps what it gained.
	hits = _tithe_hits(_end_turn(rules, state))
	_check(hits.is_empty() and _growth(state, "titheClapper") == 2, "a turn with no ring strikes nothing")

	# Growth carried in from the run makes every strike far harder.
	state = _fight(rules, ["titheClapper"], ["hammerOn", "tollGuard"], {"titheClapper": 40})
	state.bell.peals = ["brass", "brass"]
	_play(rules, state, "hammerOn")
	hits = _tithe_hits(_end_turn(rules, state))
	_check(hits.size() == enemies and hits.all(func(hit): return hit == 44), "a Tithe of 40 strikes for 3 + 41: " + str(hits))
	_check(_growth(state, "titheClapper") == 41, "growth climbs from what the run carried in")

	# A ring that ends the fight still counts for the run.
	state = _fight(rules, ["titheClapper"], ["hammerOn"], {}, 30)
	state.bell.peals = ["brass", "brass"]
	_play(rules, state, "hammerOn")
	_check(state.result == "victory" and _growth(state, "titheClapper") == 1, "the winning ring still grows the Tithe")

func _sounding_board(rules: Rules) -> void:
	# Without the relic, cards that don't exhaust add no Peal.
	var plain := _fight(rules, [], ["clapperStrike", "tollGuard"])
	_play(rules, plain, "clapperStrike")
	_play(rules, plain, "tollGuard")
	_check(plain.bell.peals.is_empty(), "without Sounding Board Strikes and Guards don't peal")

	# With it, the first two cards each turn that don't exhaust add their Peal.
	var state := _fight(rules, ["soundingBoard"], ["clapperStrike", "tollGuard", "clapperStrike", "hammerOn"])
	var events := _play(rules, state, "clapperStrike")
	_check(state.bell.peals == ["brass"] and _flashes(events, "soundingBoard") == 1, "a Strike adds brass: " + str(state.bell.peals))
	_play(rules, state, "tollGuard")
	_check(state.bell.peals == ["brass", "silver"], "a Guard adds silver: " + str(state.bell.peals))
	events = _play(rules, state, "clapperStrike")
	_check(state.bell.peals == ["brass", "silver"] and _flashes(events, "soundingBoard") == 0, "a third card does not peal")
	# A card that exhausts peals as usual and does not use the count.
	_play(rules, state, "hammerOn")
	_check(state.bell.peals.is_empty() and state.bell.rings == 1, "the exhausted card completes a ring")

	# The count comes back each turn.
	_end_turn(rules, state)
	_set_hand(rules, state, ["tollGuard"])
	_play(rules, state, "tollGuard")
	_check(state.bell.peals == ["silver"], "the next turn pealing starts again: " + str(state.bell.peals))

	# A Peal from the Board can complete a chord, and each chord grows the relic.
	state = _fight(rules, ["soundingBoard"], ["clapperStrike", "tollGuard"])
	state.bell.peals = ["silver", "gold"]
	var rang := _rings(_play(rules, state, "clapperStrike"))
	_check(rang.size() == 1 and rang[0].chord, "the Board's brass Peal completes a chord: " + str(rang))
	_play(rules, state, "tollGuard")
	_check(_growth(state, "soundingBoard") == 1, "the chord grew Sounding Board")
	_end_turn(rules, state)
	_check(_growth(state, "soundingBoard") == 1, "a chord counts once")

	# With 9 chords behind it, five cards peal each turn.
	var hand := ["clapperStrike", "tollGuard", "clapperStrike", "tollGuard", "clapperStrike", "tollGuard"]
	state = _fight(rules, ["soundingBoard"], hand, {"soundingBoard": 9})
	_check(BossBell.board_limit(state, "soundingBoard") == 5, "9 chords let 5 cards peal")
	var flashes := 0
	for id in hand:
		flashes += _flashes(_play(rules, state, id), "soundingBoard")
	_check(flashes == 5 and state.bell.rings == 1 and state.bell.peals.size() == 2,
		"five of six cards peal: one ring and two waiting: %d %d %s" % [flashes, state.bell.rings, state.bell.peals])

func _passing_bell(rules: Rules) -> void:
	# An encounter with at least two enemies so a kill leaves someone for the chord to hit.
	var state := _fight(rules, ["passingBell"], ["clapperStrike", "clapperStrike"])
	if state.enemies.size() < 2:
		state.enemies.append(state.enemies[0].duplicate(true))
	state.enemies[0].hp = 1
	var before: int = state.enemies[1].hp
	var events := _play(rules, state, "clapperStrike", 0)
	var rang := _rings(events)
	_check(state.enemies[0].hp == 0 and _flashes(events, "passingBell") == 1, "the kill tolls the Passing Bell")
	_check(rang.size() == 1 and rang[0].chord and rang[0].damage == 12, "the kill rings a chord at once: " + str(rang))
	_check(state.enemies[1].hp < before and state.bell.peals.is_empty(), "the chord strikes the survivors")
	_check(_growth(state, "passingBell") == 1, "the kill grew the Passing Bell")

	# Without it a kill adds nothing.
	var plain := _fight(rules, [], ["clapperStrike"])
	plain.enemies[0].hp = 1
	_check(_rings(_play(rules, plain, "clapperStrike", 0)).is_empty() and plain.bell.peals.is_empty(),
		"without Passing Bell a kill adds no Peals")

	# Kills chain: the chord from one fall fells the next weakened enemy, and so on.
	state = _fight(rules, ["passingBell"], ["clapperStrike"])
	while state.enemies.size() < 3:
		state.enemies.append(state.enemies[0].duplicate(true))
	state.enemies[0].hp = 1
	for index in range(1, state.enemies.size()):
		state.enemies[index].hp = 10
	_play(rules, state, "clapperStrike", 0)
	_check(state.result == "victory" and _growth(state, "passingBell") == state.enemies.size(),
		"one kill chains through the room: %s %d" % [state.result, _growth(state, "passingBell")])

	# Kills behind it make brass hit harder, and it climbs mid-fight.
	state = _fight(rules, ["passingBell"], ["clapperStrike"], {"passingBell": 11})
	_check(state.bell.brass == 5, "11 kills add 5 to each brass Peal: " + str(state.bell.brass))
	if state.enemies.size() < 2:
		state.enemies.append(state.enemies[0].duplicate(true))
	state.enemies[0].hp = 1
	rang = _rings(_play(rules, state, "clapperStrike", 0))
	_check(state.bell.brass == 6 and _growth(state, "passingBell") == 12, "the twelfth kill raises brass to 6")
	_check(rang.size() == 1 and rang[0].damage == 2 * (6 + 6), "the chord's brass pays 6 more, doubled: " + str(rang))

func _founders_mold(rules: Rules) -> void:
	# Without the relic, an exhausted card stays gone.
	var plain := _fight(rules, [], ["hammerOn"])
	_play(rules, plain, "hammerOn")
	_end_turn(rules, plain)
	_check(not plain.piles.hand.any(func(instance): return instance.card == "hammerOn"), "without the Mold Hammer On stays exhausted")

	# With it, the newest exhausted card comes back at the start of the turn, free.
	var state := _fight(rules, ["foundersMold"], ["tollGuard", "hammerOn"])
	_play(rules, state, "tollGuard")
	_play(rules, state, "hammerOn")
	_check(state.piles.exhaust.size() == 1 and state.bell.peals == ["brass"], "Hammer On exhausts into a brass Peal")
	var events := _end_turn(rules, state)
	var back: Array = state.piles.hand.filter(func(instance): return instance.card == "hammerOn")
	_check(back.size() == 1 and _flashes(events, "foundersMold") == 1, "Hammer On returns to hand")
	_check(back.size() == 1 and rules._card_of(back[0]).cost == 0, "it costs 0 this turn")
	_check(_growth(state, "foundersMold") == 1, "the Mold grew by 1")
	# It peals again when it exhausts again.
	state.energy = 0
	var uid: int = back[0].uid
	_check(rules.dispatch(state, {"type": "play", "uid": uid, "target": 0}).ok, "the free Hammer On plays with no Energy")
	_check(state.bell.peals == ["brass", "brass"], "it peals again: " + str(state.bell.peals))

	# Statuses and curses are left in the exhaust pile.
	var status := ""
	for id in rules.definitions:
		if rules.definitions[id].get("type") in ["status", "curse"]:
			status = id
			break
	state = _fight(rules, ["foundersMold"], ["hammerOn"])
	_play(rules, state, "hammerOn")
	if not status.is_empty():
		state.piles.exhaust.append(rules._add_card(state, status))
	_end_turn(rules, state)
	_check(state.piles.hand.any(func(instance): return instance.card == "hammerOn")
		and not state.piles.hand.any(func(instance): return instance.card == status), "a status or curse is skipped")

	# Eight returns behind it bring back two cards each turn.
	state = _fight(rules, ["foundersMold"], ["hammerOn", "hallowedWard"], {"foundersMold": 8})
	_check(BossBell.mold_returns(state, "foundersMold") == 2, "8 returns let it return 2")
	_play(rules, state, "hammerOn")
	_play(rules, state, "hallowedWard")
	_end_turn(rules, state)
	_check(state.piles.hand.any(func(instance): return instance.card == "hammerOn")
		and state.piles.hand.any(func(instance): return instance.card == "hallowedWard")
		and state.piles.exhaust.is_empty(), "both exhausted cards come back")
	_check(_growth(state, "foundersMold") == 10, "the Mold grew by 2")

# Whole fights with each relic stay deterministic and only ever add growth.
func _whole_fights(rules: Rules) -> void:
	for id in IDS:
		var runs := []
		for _repeat in range(2):
			var state: Dictionary = rules.start({"seed": 11, "encounter": "corroded", "deck": DECK, "relics": [id],
				"potions": [], "hp": 64, "maxHp": 64, "character": Characters.BELLKEEPER,
				"version": Characters.LATEST_VERSION, "bossGrowth": {id: 3}})
			var turns := 0
			while state.result == null and turns < 40:
				var played := true
				while played and state.result == null:
					played = false
					for instance in state.piles.hand:
						var card: Dictionary = rules._card_of(instance)
						if card.cost <= state.energy and not card.get("unplayable", false) and card.type in ["attack", "skill", "power"]:
							var aim: Variant = rules._first_living(state) if rules._needs_target(card.effects, "") else null
							if rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok:
								played = true
								break
				if state.result == null:
					rules.dispatch(state, {"type": "end"})
				turns += 1
			_check(state.result != null, id + " fight ends")
			_check(_growth(state, id) >= 3, id + " growth never drops: " + str(_growth(state, id)))
			runs.append([state.result, state.turn, state.player.hp, state.get("bossGrowth", {}).duplicate()])
		_check(runs[0] == runs[1], id + " replays the same: " + str(runs))

func _act_run() -> void:
	var relics := Content.relics()
	var run := Run.new(42)
	_check(_reach_boss(run), "the run reaches its first boss")
	var boss: Array = run.state.offers.get("boss", [])
	var mine: Array = boss.filter(func(id): return id in IDS)
	_check(mine.size() == BossRelics.OWN_OFFERS, "the Bellkeeper is offered two of these relics: " + str(boss))
	var suits := func(id): return relics[id].get("boss", false) and relics[id].get("character", Characters.BELLKEEPER) == Characters.BELLKEEPER
	_check(boss.all(suits), "every offer suits the Bellkeeper")
	_check(not run.choose_boss_reward("cache").ok, "the boss relic comes first")
	var pick: String = boss[0]
	_check(run.choose_boss_reward("boss0").ok and run.state.relics.has(pick) and not run.state.offers.has("boss"),
		"taking a boss relic adds it")
	_check(run.choose_boss_reward("cache").ok and run.advance_act().ok, "the passage goes on to act 2")

	# Growth a fight brings back is kept and handed to the next fight.
	var room := ""
	for floor_rooms in run.state.map:
		for candidate in floor_rooms:
			if candidate.id in run.legal_rooms() and candidate.kind == "fight":
				room = candidate.id
	if room.is_empty():
		_check(false, "act 2 opens with a fight")
		return
	_check(run.enter(room).ok and run.state.phase == "combat", "act 2's first fight starts")
	var options: Dictionary = run.combat_options()
	var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
		"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true),
		"bossGrowth": {pick: 6}}
	_check(run.finish_combat(receipt).ok and int(run.state.get("bossGrowth", {}).get(pick, 0)) == 6, "the run keeps the growth")
	if run.state.phase == "reward":
		run.choose_reward("skip")

	# Other heroes are never offered these.
	var glass := Run.new(42, [], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	_check(_reach_boss(glass), "a Glasswright run reaches its first boss")
	_check(not glass.state.offers.get("boss", []).any(func(id): return id in IDS), "the Glasswright is not offered them")

func _reach_boss(run: RefCounted) -> bool:
	var index := {}
	for floor in run.state.map:
		for room in floor:
			index[room.id] = room
	var path := []
	var paths := []
	for room in run.state.map[0]:
		paths.append([room.id])
	while not paths.is_empty():
		var next: Array = paths.pop_front()
		if index[next[-1]].kind == "boss":
			path = next
			break
		for following in index[next[-1]].next:
			paths.append(next + [following])
	for room_id in path:
		if not run.enter(room_id).ok:
			return false
		if not _finish_fast(run):
			return false
		if run.state.phase == "boss_reward":
			return true
		if run.state.phase != "route" and not run.continue_route().ok:
			return false
	return false

func _finish_fast(run: RefCounted) -> bool:
	match run.state.phase:
		"combat":
			var options: Dictionary = run.combat_options()
			var receipt := {"seed": options.seed, "encounter": options.encounter, "result": "victory",
				"character": run.character_id(),
				"player": {"hp": run.state.hp, "maxHp": run.state.maxHp}, "potions": run.state.potions.duplicate(true)}
			if not run.finish_combat(receipt).ok:
				return false
			if run.state.phase == "reward":
				return run.choose_reward("skip").ok
			return true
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
