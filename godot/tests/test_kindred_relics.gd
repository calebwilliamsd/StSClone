extends SceneTree

# Checks the Kindred relics (version 127): the retired bargains and character relics, every new relic in a real
# fight for its own character, and known outcomes.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Run = preload("res://scripts/act_run.gd")
const Kindred = preload("res://scripts/kindred_relics.gd")

const DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, deck := DECK, character := Characters.BELLKEEPER, enemy_hp := 200) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": deck, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": character})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	return state

func _deck(character: String) -> Array:
	return Run.new(9, [], 3, 0, Characters.KINDRED_RELICS_VERSION, character).state.deck

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _play(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

func _play_first(rules: Rules, state: Dictionary, card_id: String) -> bool:
	for instance in state.piles.hand:
		if instance.card == card_id:
			return _play(rules, state, instance)
	return false

func _relic_events(state: Dictionary, id: String) -> int:
	return state.events.filter(func(event): return event.kind == "relic" and event.id == id).size()

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	var fresh := Kindred.relics()
	_check(fresh.size() == 18, "18 Kindred relics")
	_check(fresh.keys().filter(func(id): return fresh[id].get("bargain", false)).size() == 6, "6 new bargains")
	for character in Characters.IDS:
		_check(fresh.keys().filter(func(id): return fresh[id].get("character", "") == character).size() == 3, "3 new relics for " + character)
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 0) == Characters.KINDRED_RELICS_VERSION)
	_check(retired.size() == 18, "6 bargains and 12 character relics retired (got %d)" % retired.size())
	for id in retired:
		_check(relics[id].get("bargain", false) or relics[id].has("character"), "only bargains and character relics retire: " + id)
		_check(not relics[id].get("starter_only", false), "starting relics stay: " + id)
	for id in ["bankedCrucible", "spindleCharm", "dawnCompass"]:
		_check(relics.has(id) and relics[id].get("retired_in", 1 << 30) > Characters.KINDRED_RELICS_VERSION, "starting relic kept: " + id)
	var names := {}
	for id in relics:
		names[relics[id].name] = names.get(relics[id].name, 0) + 1
	_check(names.keys().all(func(name): return names[name] == 1), "every relic name is unique")
	_check(relics.size() == 335, "the relic list holds every version's relics (got %d)" % relics.size())
	for character in Characters.IDS:
		var run := Run.new(42, [], 3, 0, Characters.KINDRED_RELICS_VERSION, character)
		var pool: Array = run._available_relics()
		_check(not pool.any(func(id): return retired.has(id)), "version 127 runs offer no retired relic: " + character)
		var own: Array = fresh.keys().filter(func(id): return fresh[id].get("character", "") == character)
		_check(own.all(func(id): return pool.has(id)), "new runs offer the character's Kindred relics: " + character)
		_check(not fresh.keys().any(func(id): return fresh[id].has("character") and fresh[id].character != character and pool.has(id)), "no other character's relics: " + character)
		var seen := {}
		for floor in run.state.map:
			for node in floor:
				run.state.current = node.id
				var offer: Variant = run._bargain_offer()
				if offer != null:
					seen[offer] = true
		_check(not seen.is_empty() and seen.keys().all(func(id): return fresh.has(id)), "version 127 bargains are new ones: " + str(seen.keys()))
	var old_run := Run.new(42, [], 3, 0, Characters.WAYSIDE_RELICS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = old_run._available_relics()
	_check(old_pool.has("annealingFork") and not old_pool.has("shardstormLens"), "version 126 runs keep the old character relics")
	old_run.state.current = old_run.state.map[0][0].id
	var old_bargain: Variant = old_run._bargain_offer()
	_check(old_bargain == null or relics[old_bargain].introduced_in < Characters.KINDRED_RELICS_VERSION, "version 126 bargains stay old")

	# Every new fight relic lasts six turns of a real fight for its own character.
	for id in fresh:
		if fresh[id].trigger in Content.CAMPAIGN_RELIC_TRIGGERS:
			continue
		var character: String = fresh[id].get("character", Characters.BELLKEEPER)
		var deck: Array = Run.new(9, [], 3, 0, Characters.KINDRED_RELICS_VERSION, character).state.deck
		var state := _fight(rules, [id], deck, character, 60)
		for turn in range(6):
			if state.result != null:
				break
			for _attempt in range(6):
				var played := false
				for instance in state.piles.hand.duplicate():
					if _play(rules, state, instance):
						played = true
						break
				if not played or state.result != null:
					break
			if state.result == null:
				rules.dispatch(state, {"type": "end"})
		_check(state.result != null or state.turn == 7, "fight runs with " + id)
		_check(not state.resolving and state.actionQueue.is_empty(), "queue settles with " + id)

	# Tolling Hammer: Vulnerable on an enemy lands 1 higher.
	var state := _fight(rules, ["tollingHammer"])
	var foe := _living(state)
	rules._give_status(state, state.enemies[foe], "vulnerable", 2)
	_check(int(state.enemies[foe].status.vulnerable) == 3, "Tolling Hammer turns 2 Vulnerable into 3")
	rules._give_status(state, state.player, "vulnerable", 1)
	_check(int(state.player.status.vulnerable) == 1, "Tolling Hammer leaves your own Vulnerable alone")

	# Red Ledger: your hits deal half again as much, and you start Weak.
	state = _fight(rules, ["redLedger"])
	_check(int(state.player.status.weak) == 2, "Red Ledger starts the fight with 2 Weak")
	var plain := _fight(rules, [])
	state.player.status.weak = 0
	plain.player.status.weak = 0
	foe = _living(state)
	_play_first(rules, state, "bellHammer")
	_play_first(rules, plain, "bellHammer")
	var ledger_hit: int = 200 - state.enemies[foe].hp
	var plain_hit: int = 200 - plain.enemies[foe].hp
	_check(ledger_hit == plain_hit * 3 / 2 and ledger_hit > plain_hit, "Red Ledger: %d becomes %d" % [plain_hit, ledger_hit])

	# Splinter Quiver and Debt Collector pay out when an enemy dies.
	state = _fight(rules, ["splinterQuiver", "debtCollector"])
	foe = _living(state)
	state.enemies[foe].hp = 1
	var energy_before: int = state.energy
	_play_first(rules, state, "bellHammer")
	_check(state.piles.hand.filter(func(item): return item.card == Rules.SPLINTER).size() == 2, "Splinter Quiver adds 2 Copper Splinters")
	_check(_relic_events(state, "debtCollector") == 1, "Debt Collector fires on the kill")
	_check(state.energy >= energy_before, "Debt Collector refunds 1 Energy")

	# Carrion Bloom: a poisoned enemy's Poison spreads when it dies.
	state = _fight(rules, ["carrionBloom"], _deck(Characters.MOTHBINDER), Characters.MOTHBINDER)
	if state.enemies.size() > 1:
		state.enemies[0].status.poison = 6
		state.enemies[0].hp = 1
		rules._strike(state, state.player, [0], 5)
		_check(state.enemies.slice(1).all(func(enemy): return enemy.hp <= 0 or int(enemy.status.poison) >= 6), "Carrion Bloom spreads 6 Poison")

	# Twinned Soul: the first card each turn resolves twice.
	state = _fight(rules, ["twinnedSoul"])
	foe = _living(state)
	_play_first(rules, state, "bellHammer")
	var twin_hit: int = 200 - state.enemies[foe].hp
	plain = _fight(rules, [])
	_play_first(rules, plain, "bellHammer")
	_check(twin_hit == 2 * (200 - plain.enemies[foe].hp), "Twinned Soul doubles the first card")
	var after_first: int = state.enemies[foe].hp
	_play_first(rules, state, "bellHammer")
	_check(after_first - state.enemies[foe].hp == 200 - plain.enemies[foe].hp, "Twinned Soul only doubles the first card")

	# Shardstorm Lens: a Glass Shard also cuts every enemy for 2.
	state = _fight(rules, ["shardstormLens"], _deck(Characters.GLASSWRIGHT), Characters.GLASSWRIGHT)
	state.piles.hand.append(rules._add_card(state, Rules.SHARD))
	var hp_all: Array = state.enemies.map(func(enemy): return enemy.hp)
	_play_first(rules, state, Rules.SHARD)
	_check(_relic_events(state, "shardstormLens") == 1, "Shardstorm Lens fires on a Glass Shard")
	_check(range(state.enemies.size()).all(func(index): return state.enemies[index].hp <= hp_all[index] - 2), "Shardstorm Lens hits every enemy")

	# Candle Stub: burning Omens gives Block.
	state = _fight(rules, ["candleStub"], _deck(Characters.STARREADER), Characters.STARREADER)
	state["omens"] = [{"effects": []}, {"effects": []}]
	var block_before: int = state.player.block
	rules._burn_omens(state, 2)
	_check(state.player.block == block_before + 2 * Rules.CANDLE_GUARD, "Candle Stub gives 3 Block per Omen burnt")

	# Bargains taken from the boss cost what they say.
	var run := Run.new(5, [], 3, 0, Characters.KINDRED_RELICS_VERSION, Characters.BELLKEEPER)
	run.state.gold = 90
	run.state.current = run.state.map[0][0].id
	var basics: Array = Characters.profile(run.character_id()).starter_basics
	var size_before: int = run.state.deck.size()
	run._gain_relic("hermitsLantern")
	_check(run.state.gold == 0, "Hermit's Lantern takes all the gold")
	var cut: int = mini(5, size_before - 5)
	_check(run.state.deck.size() == size_before - cut, "Hermit's Lantern removes %d starting basics (deck %d to %d)" % [cut, size_before, run.state.deck.size()])
	run = Run.new(5, [], 3, 0, Characters.KINDRED_RELICS_VERSION, Characters.BELLKEEPER)
	run.state.current = run.state.map[0][0].id
	run.state.deck.append("wedgeStrike")
	size_before = run.state.deck.size()
	run._gain_relic("gluttonsSpoon")
	var others: int = size_before - run.state.deck.filter(func(entry): return run._card_id(entry) in basics).size()
	_check(others > 0 and run.state.deck.size() == size_before + 3, "Glutton's Spoon copies 3 cards that are not basics")
	run = Run.new(5, [], 3, 0, Characters.KINDRED_RELICS_VERSION, Characters.BELLKEEPER)
	var max_before: int = run.state.maxHp
	run._gain_relic("twinnedSoul")
	_check(run.state.maxHp == max_before - 12, "Twinned Soul costs 12 maximum HP")

	print("test_kindred_relics: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)
