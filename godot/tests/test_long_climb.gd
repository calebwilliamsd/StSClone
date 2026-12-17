extends SceneTree

# Version 142, the long climb: map structure, unrepeated fights, relic choices, gifts, merchants, boss cards,
# the burning relics' floor, and saves that replay every new decision.
const ActRun = preload("res://scripts/act_run.gd")
const ActMap = preload("res://scripts/act_map.gd")
const LongClimb = preload("res://scripts/long_climb.gd")
const Characters = preload("res://scripts/characters.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")

const VERSION := Characters.LONG_CLIMB_VERSION
var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	_maps()
	_older_runs()
	_fights()
	_gifts()
	_relic_choice()
	_rewards()
	_shops()
	_boss_passage()
	_burning_relics()
	_saves()
	print("%d long climb checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _maps() -> void:
	var problems := {}
	var kinds := {}
	var short := 0
	for seed in range(1500):
		var floors := LongClimb.generate(seed)
		if floors != LongClimb.generate(seed):
			problems["not repeatable"] = seed
		var error := _map_error(floors)
		if error != "":
			problems[error] = seed
		var counts := {}
		for floor in floors:
			for room in floor:
				counts[room.kind] = counts.get(room.kind, 0) + 1
				kinds[room.kind] = kinds.get(room.kind, 0) + 1
		short += int(counts.get("elite", 0) < LongClimb.MIN_ELITES or counts.get("shop", 0) < LongClimb.MIN_SHOPS)
	_check("1500 maps are valid: %s" % problems, problems.is_empty())
	_check("every map has its elites and merchants, %d short" % short, short == 0)
	print("Room mix per act: ", kinds.keys().map(func(kind): return "%s %.1f" % [kind, kinds[kind] / 1500.0]))

func _map_error(floors: Array) -> String:
	if floors.size() != 16 or floors.back().size() != 1 or floors.back()[0].kind != "boss":
		return "wrong height"
	if floors[0].size() < 2:
		return "only one way in"
	var entered := {}
	for room in floors[0]:
		entered[room.id] = true
	for index in range(floors.size()):
		var lanes := {}
		for room in floors[index]:
			if lanes.has(room.lane) or room.id != "f%d-l%d" % [index, room.lane] or not entered.has(room.id):
				return "bad or unreachable room"
			lanes[room.lane] = room
			var fixed: String = {0: "fight", 8: "treasure", 14: "rest", 15: "boss"}.get(index, "")
			if (fixed != "" and room.kind != fixed) or (fixed == "" and room.kind not in ["fight", "elite", "event", "shop", "rest"]):
				return "wrong kind on floor %d" % index
			if index < 5 and room.kind in ["elite", "rest"]:
				return "elite or rest too early"
			if index < 15 and room.next.is_empty():
				return "dead end"
			for id in room.next:
				entered[id] = true
				var target: Array = floors[index + 1].filter(func(other): return other.id == id)
				if target.is_empty() or (index < 14 and absi(target[0].lane - room.lane) > 1):
					return "bad passage"
				if room.kind == target[0].kind and room.kind in ["elite", "shop", "rest"]:
					return "two in a row"
		for lane in lanes:
			if index < 14 and lanes.has(lane + 1) and "f%d-l%d" % [index + 1, lane + 1] in lanes[lane].next \
					and "f%d-l%d" % [index + 1, lane] in lanes[lane + 1].next:
				return "crossing passages"
	return ""

func _older_runs() -> void:
	var old := ActRun.new(42, [], 3, 0, Characters.BOSS_RELICS_VERSION)
	_check("a version 141 run keeps its map, its rewards and no gift", old.state.map == ActMap.generate(42, true)
		and not old.state.has("gifts") and not old.state.has("seenFights") and not old.state.has("rareChance"))
	old.enter("f0-l0")
	_check("a version 141 fight keeps its toughness and rules", old.combat_options().enemyHpPercent == 135
		and not old.combat_options().has("keepLastCards"))

func _win(run) -> void:
	run.finish_combat({"seed": run.state.combatSeed, "encounter": run.state.encounter, "result": "victory",
		"character": run.character_id(), "player": {"hp": run.state.hp, "maxHp": run.state.maxHp},
		"potions": run.state.potions.duplicate(true), "commands": []})

# Climbs to the first room of a kind, winning every fight on the way.
func _climb_to(run, kind: String) -> bool:
	while run.state.phase == "route":
		var legal: Array = run.legal_rooms()
		var pick: String = legal[0]
		for id in legal:
			if _leads_to(run, id, kind):
				pick = id
				break
		run.enter(pick)
		if run.state.roomKind == kind:
			return true
		_clear_room(run)
	return false

func _leads_to(run, id: String, kind: String) -> bool:
	return run._rooms[id].kind == kind or run._rooms[id].next.any(func(next): return _leads_to(run, next, kind))

func _clear_room(run) -> void:
	match run.state.phase:
		"combat":
			_win(run)
			if run.state.phase == "reward":
				run.choose_reward("skip")
		"event": run.choose_event("leave")
		"shop": run.shop_action("leave")
		"treasure": run.claim_treasure()
		"rest": run.choose_rest("heal" if run.state.offers.heal > 0 else "upgrade", -1 if run.state.offers.heal > 0 else run.state.offers.upgradable[0])
	if run.state.phase == "room_done":
		run.continue_route()

func _fights() -> void:
	var cards := Content.cards()
	var known := Rules.new(cards).fights
	for act in range(3):
		var all: Array = LongClimb.GENTLE[act] + LongClimb.FIERCE[act] + LongClimb.ELITES[act]
		_check("act %d pools hold real, different encounters" % act, all.all(func(id): return known.has(id) and all.count(id) == 1))
	var repeats := 0
	var early := 0
	for seed in range(60):
		var run := ActRun.new(seed, [], 3, 0, VERSION)
		var met := []
		while run.state.phase == "route":
			run.enter(run.legal_rooms()[seed % run.legal_rooms().size()])
			if run.state.roomKind in ["fight", "elite"]:
				repeats += int(run.state.encounter in met)
				if run.state.roomKind == "fight" and met.size() < 2:
					early += int(run.state.encounter not in LongClimb.GENTLE[0])
				met.append(run.state.encounter)
			_clear_room(run)
	_check("fights only repeat once an act's pool runs out, %d repeats in 60 acts" % repeats, repeats <= 25)
	_check("the first two fights are gentle", early == 0)
	var rising := ActRun.new(5, [], 3, 0, VERSION)
	rising.enter(rising.legal_rooms()[0])
	var first: int = rising.combat_options().enemyHpPercent
	_check("toughness starts at the act's first value", first == LongClimb.ENEMY_HP.bellkeeper[0][0])
	_check("toughness climbs to the act's last value", LongClimb.toughness(LongClimb.ENEMY_HP, "bellkeeper", 0, 14) == LongClimb.ENEMY_HP.bellkeeper[0][1]
		and LongClimb.toughness(LongClimb.ENEMY_HP, "bellkeeper", 0, 15) == LongClimb.ENEMY_HP.bellkeeper[0][2])

func _gifts() -> void:
	var seen := {}
	for seed in range(250):
		var character: String = Characters.IDS[seed % 4]
		var run := ActRun.new(seed, [], 3, 0, VERSION, character)
		_check("seed %d offers four different gifts" % seed, run.state.gifts.size() == 4
			and run.state.gifts.map(func(gift): return gift.id).all(func(id): return run.state.gifts.filter(func(gift): return gift.id == id).size() == 1))
		for gift in run.state.gifts:
			seen[gift.id] = true
			var fresh := ActRun.new(seed, [], 3, 0, VERSION, character)
			var before: Dictionary = fresh.state.duplicate(true)
			var taken: Dictionary = fresh.choose_gift(gift.id)
			var state: Dictionary = fresh.state
			var expected_max: int = before.maxHp + gift.get("max_hp", 0) - gift.get("lose_max_hp", 0)
			var relic_text: String = "" if not gift.has("relic") else str(fresh._relics[gift.relic].trigger)
			_check("%s is taken once" % gift.id, taken.ok and not state.has("gifts") and not fresh.choose_gift(gift.id).ok)
			_check("%s changes maximum HP as it says" % gift.id, state.maxHp == expected_max or relic_text == "pickup")
			_check("%s leaves a living hero" % gift.id, state.hp > 0 and state.hp <= state.maxHp)
			if gift.has("gold"):
				_check("%s pays its gold" % gift.id, state.gold == before.gold + gift.gold)
			if gift.has("remove_basics"):
				_check("%s removes cards" % gift.id, state.deck.size() == before.deck.size() - gift.remove_basics)
			if gift.has("upgrades"):
				_check("%s upgrades cards" % gift.id, state.deck.filter(func(entry): return entry is Dictionary).size() == gift.upgrades)
			if gift.has("potions"):
				_check("%s fills the belt" % gift.id, null not in state.potions)
			if gift.has("card"):
				_check("%s adds its card" % gift.id, fresh._card_id(state.deck.back()) == gift.card)
			if gift.has("relic"):
				_check("%s gives its relic" % gift.id, gift.relic in state.relics)
			if gift.has("lose_relic"):
				_check("%s takes the old relic" % gift.id, gift.lose_relic not in state.relics)
			_check("%s is restored from a save" % gift.id, _restores(fresh))
	_check("every gift can appear: %s" % [seen.keys()], seen.size() == 12)
	var declined := ActRun.new(9, [], 3, 0, VERSION)
	declined.enter(declined.legal_rooms()[0])
	_check("walking past the gate leaves the gifts behind", not declined.state.has("gifts") and not declined.choose_gift("vigor").ok)

func _restores(run) -> bool:
	var restored := Snapshot.restore(Snapshot.take(run))
	return restored.ok and restored.run.state == run.state

func _relic_choice() -> void:
	var run := ActRun.new(11, [], 3, 0, VERSION)
	_check("an elite can be reached", _climb_to(run, "elite"))
	var held: int = run.state.relics.size()
	_win(run)
	var offered: Array = run.state.offers.relics.duplicate()
	_check("an elite offers two relics and gives none unasked", offered.size() == 2 and offered[0] != offered[1] and run.state.relics.size() == held)
	_check("a relic that is not offered is refused", not run.choose_relic("ashCenser" if "ashCenser" not in offered else "pyreClock").ok)
	_check("the chosen relic is kept and the other is not", run.choose_relic(offered[1]).ok and offered[1] in run.state.relics
		and offered[0] not in run.state.relics and not run.choose_relic(offered[0]).ok)
	_check("the card reward is still open", run.state.phase == "reward" and run.state.offers.cards.size() == 3)
	var chest := ActRun.new(12, [], 3, 0, VERSION)
	_check("a strongbox can be reached", _climb_to(chest, "treasure"))
	var gold: int = chest.state.gold
	var relics: Array = chest.state.offers.relics.duplicate()
	_check("a strongbox offers two relics", relics.size() == 2)
	_check("taking one closes it", chest.choose_relic(relics[0]).ok and chest.state.phase == "room_done" and relics[0] in chest.state.relics)
	var paid := ActRun.new(12, [], 3, 0, VERSION)
	_climb_to(paid, "treasure")
	gold = paid.state.gold
	_check("the gold can be taken instead", paid.claim_treasure().ok and paid.state.gold == gold + LongClimb.STRONGBOX_GOLD
		and not paid.state.relics.has(relics[0]))

func _rewards() -> void:
	var rares := 0
	var longest := 0
	var upgraded := [0, 0, 0]
	var offers := 0
	for seed in range(40):
		var run := ActRun.new(seed, [], 3, 0, VERSION, Characters.IDS[seed % 4])
		for act in range(3):
			run.state.act = act
			var dry := 0
			for _fight in range(8):
				var offer: Dictionary = run._climb_cards(false)
				offers += 1
				upgraded[act] += offer.upgraded.size()
				_check("a reward offers three different cards", offer.cards.size() == 3 and offer.cards.all(func(id): return offer.cards.count(id) == 1))
				var found: int = offer.cards.filter(func(id): return run._cards[id].get("rarity", "common") == "rare").size()
				rares += found
				dry = 0 if found > 0 else dry + 1
				longest = maxi(longest, dry)
	_check("no upgraded cards in act 1 and more in act 3 than act 2: %s" % [upgraded], upgraded[0] == 0 and upgraded[1] > 100 and upgraded[2] > upgraded[1])
	print("Rare cards: %.2f per fight reward, longest dry spell %d rewards" % [rares / float(offers), longest])
	var run := ActRun.new(3, [], 3, 0, VERSION)
	run.state.act = 2
	run.enter(run.legal_rooms()[0])
	_win(run)
	run.state.offers.upgraded = [run.state.offers.cards[0]]
	var picked: String = run.state.offers.cards[0]
	run.choose_reward(picked)
	_check("an upgraded offer joins the deck upgraded", run.state.deck.back() == {"card": picked, "upgraded": true})
	var camp := ActRun.new(21, [], 3, 0, VERSION)
	camp.state.hp = 10
	_climb_to(camp, "rest")
	_check("a rest heals 30 percent of maximum HP", camp.state.offers.heal == ceili(camp.state.maxHp * 0.3))

func _shops() -> void:
	var run := ActRun.new(14, [], 3, 0, VERSION)
	_check("a merchant can be reached", _climb_to(run, "shop"))
	var offers: Dictionary = run.state.offers
	_check("the merchant sells five cards, three potions and three relics", offers.cards.size() == 5 and offers.potions.size() == 3 and offers.relics.size() == 3)
	var sales: Array = offers.cards.filter(func(offer): return offer.get("sale", false))
	_check("exactly one card is half price", sales.size() == 1 and sales[0].price in [24, 35, 55])
	run.state.gold = 500
	var relic: Dictionary = offers.relics[1].duplicate()
	_check("a relic is bought by its place", run.shop_action("buy_relic", 1).ok and relic.id in run.state.relics
		and run.state.gold == 500 - relic.price and run.state.offers.relics[1] == null)
	_check("it cannot be bought twice", not run.shop_action("buy_relic", 1).ok and not run.shop_action("buy_relic", 9).ok)

func _boss_passage() -> void:
	var run := ActRun.new(15, [], 3, 0, VERSION)
	_climb_to(run, "boss")
	var gold: int = run.state.gold
	_win(run)
	_check("a boss pays its gold and offers relics and three rare cards", run.state.gold == gold + LongClimb.BOSS_GOLD
		and run.state.offers.boss.size() == 3 and run.state.offers.cards.size() == 3
		and run.state.offers.cards.all(func(id): return run._cards[id].rarity == "rare"))
	var card: String = run.state.offers.cards[0]
	_check("the boss relic comes first", not run.choose_boss_reward("card:" + card).ok and run.choose_boss_reward("boss0").ok)
	_check("the passage waits for the card", not run.choose_boss_reward("cache").ok and not run.choose_boss_reward("card:bellHammer").ok)
	var size: int = run.state.deck.size()
	_check("the rare card joins the deck", run.choose_boss_reward("card:" + card).ok and run.state.deck.size() == size + 1 and run.state.deck.back() == card)
	_check("the passage reward follows", run.choose_boss_reward("cache").ok and run.state.phase == "act_break" and run.advance_act().ok
		and run.state.map.size() == 16 and run.state.seenFights.is_empty())

func _burning_relics() -> void:
	for relic in ["ashCenser", "pyreClock"]:
		for protected in [true, false]:
			var rules := Rules.new(Content.cards())
			var options := {"seed": 3, "encounter": "rookery", "relics": [relic], "hp": 60, "maxHp": 60,
				"deck": ["bellHammer", "bellHammer", "closeShutters", "closeShutters", "hookAndBrace", "hookAndBrace", "bellHammer"]}
			if protected:
				options["keepLastCards"] = true
			var state := rules.start(options)
			for _turn in range(4 if relic == "pyreClock" else 2):
				if state.piles.exhaust.is_empty():
					rules.dispatch(state, {"type": "end"})
			var left: int = state.piles.hand.size() + state.piles.draw.size() + state.piles.discard.size()
			_check("%s leaves %d cards when protected is %s" % [relic, left, protected], left == (5 if protected else 2))

func _saves() -> void:
	var run := ActRun.new(16, [], 3, 0, VERSION, Characters.MOTHBINDER)
	run.choose_gift(run.state.gifts[0].id)
	_climb_to(run, "treasure")
	run.choose_relic(run.state.offers.relics[0])
	var snapshot := Snapshot.take(run)
	# These fights were won by receipt, so a save cannot replay them, but the decisions before the first one can.
	snapshot.decisions = snapshot.decisions.slice(0, 1)
	_check("a gift replays from a save", Snapshot.restore(snapshot).ok)
