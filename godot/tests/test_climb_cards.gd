extends SceneTree

# Version 142's new cards: X cards, the extra turn, curses that act in hand, and the events that hand them out.
const ActRun = preload("res://scripts/act_run.gd")
const Characters = preload("res://scripts/characters.gd")
const ClimbCards = preload("res://scripts/climb_cards.gd")
const CombatCard = preload("res://scripts/combat_card.gd")
const CardText = preload("res://scripts/card_text.gd")
const Content = preload("res://scripts/game_content.gd")
const Events = preload("res://scripts/campaign_events.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _fight(rules, deck: Array, extra := {}) -> Dictionary:
	return rules.start({"seed": 5, "encounter": "sexton", "deck": deck, "hp": 60, "maxHp": 60}.merged(extra, true))

func _uid(fight: Dictionary, id: String) -> int:
	for instance in fight.piles.hand:
		if instance.card == id:
			return instance.uid
	return -1

func _initialize() -> void:
	_x_cards()
	_x_with_heroes()
	_extra_turn()
	_curses()
	_events()
	_pools()
	_review()
	print("%d climb card checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)

# Faults found in the independent review of version 142.
func _review() -> void:
	var rules := Rules.new()
	var fight := _fight(rules, ["coldEmber"], {"relics": ["dinnerGong"]})
	fight.player.hp = 2
	fight.enemies[0].hp = 1
	fight["gong"] = 1
	rules.dispatch(fight, {"type": "end"})
	_check("a curse takes nothing once the fight is won", fight.result == "victory" and fight.player.hp == 2)
	fight = _fight(rules, ["coldEmber"])
	fight.player.hp = 2
	rules.dispatch(fight, {"type": "end"})
	_check("a fatal curse ends the fight before any enemy acts", fight.result == "defeat" and fight.turn == 1)
	fight = _fight(rules, ["countTheStars"], {"character": Characters.STARREADER})
	fight.piles.draw.append(fight.piles.hand.pop_back())
	for energy in [1, 2]:
		fight.energy = energy
		var top: Dictionary = rules.orrery_view(fight).cards[0]
		var trial: Dictionary = fight.duplicate(true)
		_check("the Orrery offers an X card only when it can be played, at %d Energy" % energy,
			top.affordable == rules.dispatch(trial, {"type": "orrery", "uid": top.uid}).ok)
	var run := ActRun.new(3)
	run.state.erase("gifts")
	run.state.gold = 900
	for floor in run.state.map:
		for room in floor:
			if room.kind == "shop" and run.state.phase == "route":
				run.state.current = run.state.map[run._rooms[room.id].floor - 1].filter(func(parent): return room.id in parent.next)[0].id
				run.enter(room.id)
	run.state.offers.relics[0] = {"id": "pruningKnife", "price": 10}
	_check("Pruning Knife can be bought", run.shop_action("buy_relic", 0).ok and run.state.deck.size() < 10)
	_check("removal then lists only cards still in the deck", run.state.offers.removable_indices == range(run.state.deck.size()))
	var size: int = run.state.deck.size()
	_check("the last card can be removed", run.shop_action("remove", size - 1).ok and run.state.deck.size() == size - 1)
	_check("removal stays used after another relic", run.state.offers.removable_indices.is_empty())
	rules.start({"seed": 5, "encounter": "sexton", "deck": ["clapperStrike"], "hp": 60, "maxHp": 60})
	_check("older fights do not promise to spare cards", not "never burn" in rules.relic_definitions.ashCenser.description)
	_fight(rules, ["clapperStrike"], {"keepLastCards": true})
	_check("climb fights say cards are spared", "never burn" in rules.relic_definitions.ashCenser.description)

func _x_cards() -> void:
	var rules := Rules.new()
	_check("the content is valid", rules.validation_error.is_empty())
	var options := {"seed": 5, "encounter": "sexton", "deck": ["neutralEmptyThePurse", "neutralEveryPlank", "clapperStrike"], "hp": 60, "maxHp": 60}
	var fight: Dictionary = rules.start(options)
	var foe: int = fight.enemies[0].hp
	var shown: Dictionary = rules.view(fight).hand.filter(func(card): return card.card == "neutralEmptyThePurse")[0]
	_check("the hand shows what X is worth and asks for a target", shown.times == 3 and shown.target)
	_check("All In needs a living enemy", not rules.dispatch(fight, {"type": "play", "uid": _uid(fight, "neutralEmptyThePurse")}).ok)
	_check("an ordinary card can come first", rules.dispatch(fight, {"type": "play", "uid": _uid(fight, "clapperStrike"), "target": 0}).ok)
	_check("All In hits once per Energy left and spends it all", rules.dispatch(fight,
		{"type": "play", "uid": _uid(fight, "neutralEmptyThePurse"), "target": 0}).ok and fight.energy == 0
		and fight.enemies[0].hp == foe - 6 - 16)
	_check("an X card needs at least 1 Energy", not rules.dispatch(fight, {"type": "play", "uid": _uid(fight, "neutralEveryPlank")}).ok)
	_check("the fight replays the same", rules.replay(options, fight.commands) == fight)
	fight = _fight(rules, [{"card": "neutralEveryPlank", "upgraded": true}])
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("Every Last Plank+ gives 10 Block per Energy", fight.player.block == 30)
	fight = _fight(rules, ["neutralOpenSluices"], {"encounter": "rookery"})
	var before: Array = fight.enemies.map(func(enemy): return enemy.hp)
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("Open the Sluices hits every enemy three times", fight.enemies[0].hp == before[0] - 18 and fight.enemies[1].hp == before[1] - 18)
	fight = _fight(rules, ["neutralEveryPlank"])
	fight.piles.hand[0]["free"] = true
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("a free X card counts Energy without spending it", fight.player.block == 21 and fight.energy == 3)
	fight = _fight(rules, ["neutralEveryPlank"])
	fight["twinNext"] = 1
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("a twinned X card repeats the whole X", fight.player.block == 42 and fight.energy == 0)
	var cards := Content.cards()
	_check("X is printed on the card and in its text", CombatCard.cost_text(cards.neutralEveryPlank) == "X"
		and CardText.describe(cards, "neutralEveryPlank").begins_with("X Energy") and "X times" in CardText.describe(cards, "neutralEveryPlank")
		and "X+1 times" in CardText.describe(cards, "countTheStars", true))

func _x_with_heroes() -> void:
	var rules := Rules.new()
	var fight := _fight(rules, ["ringAllNight"], {"encounter": "corroded"})
	var foe: int = fight.enemies[0].hp
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("Ring All Night fills the Bell twice", fight.enemies[0].hp < foe and fight.player.block > 0 and fight.bell.peals.is_empty())
	fight = _fight(rules, ["openEveryDamper"], {"character": Characters.GLASSWRIGHT})
	var heat: int = fight.player.heat
	foe = fight.enemies[0].hp
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid, "target": 0})
	_check("Open Every Damper strikes and stokes per Energy", fight.player.heat == heat + 6 and fight.enemies[0].hp == foe - 21)
	fight = _fight(rules, ["openEveryDamper", "blowpipe"], {"character": Characters.GLASSWRIGHT})
	foe = fight.enemies[0].hp
	_check("an X card can be fused", rules.dispatch(fight, {"type": "fuse", "uids": fight.piles.hand.map(func(card): return card.uid)}).ok)
	var fused: Dictionary = rules.view(fight).hand[0]
	_check("the fused card pays the other half first", CombatCard.cost_text(fused) == "1+X" and fused.times == fight.energy - 1)
	_check("the fused card can be played", rules.dispatch(fight, {"type": "play", "uid": fused.uid, "target": 0}).ok
		and fight.energy == 0 and fight.enemies[0].hp < foe)
	fight = _fight(rules, [{"card": "spinUntilDawn", "upgraded": true}], {"character": Characters.MOTHBINDER})
	var silk: int = fight.chrysalis.silk
	rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid})
	_check("Spin Until Dawn+ works one extra time", fight.player.block == 24 and fight.chrysalis.silk == silk + 4)
	fight = _fight(rules, ["countTheStars", "orrVeil", "orrVeil", "orrVeil", "orrVeil", "orrVeil", "orrVeil", "orrVeil", "orrVeil"],
		{"character": Characters.STARREADER, "openingHandSize": 5})
	while _uid(fight, "countTheStars") < 0:
		rules.dispatch(fight, {"type": "end"})
	var held: int = fight.piles.hand.size()
	rules.dispatch(fight, {"type": "play", "uid": _uid(fight, "countTheStars")})
	_check("Count the Stars draws and blocks per Energy", fight.player.block == 15 and fight.piles.hand.size() == held + 2)

func _extra_turn() -> void:
	var rules := Rules.new()
	var deck := ["neutralLongDusk", "tollGuard", "tollGuard", "tollGuard", "tollGuard"]
	var options := {"seed": 5, "encounter": "corroded", "deck": deck, "hp": 60, "maxHp": 60}
	var fight: Dictionary = rules.start(options)
	_check("The Long Dusk is played", rules.dispatch(fight, {"type": "play", "uid": _uid(fight, "neutralLongDusk")}).ok and fight.turn == 1)
	rules.dispatch(fight, {"type": "end"})
	_check("the next turn comes before any enemy acts", fight.turn == 2 and fight.player.hp == 60 and fight.energy == 3
		and fight.piles.hand.size() == 4 and fight.piles.exhaust.size() == 1 and not fight.has("extraTurn"))
	rules.dispatch(fight, {"type": "end"})
	_check("only one turn is taken", fight.player.hp < 60 and fight.turn == 3)
	_check("the extra turn replays the same", rules.replay(options, fight.commands) == fight)

func _curses() -> void:
	var rules := Rules.new()
	var plain := _fight(rules, ["tollGuard", "tollGuard"])
	var ember := _fight(rules, ["tollGuard", ClimbCards.COLD_EMBER])
	rules.dispatch(plain, {"type": "end"})
	rules.dispatch(ember, {"type": "end"})
	_check("Cold Ember burns 2 HP at the end of a turn in hand", ember.player.hp == plain.player.hp - 2)
	var doubt := _fight(rules, ["tollGuard", ClimbCards.CREEPING_DOUBT])
	rules.dispatch(doubt, {"type": "end"})
	_check("Creeping Doubt leaves Weak for the next turn", doubt.player.status.weak == 1)
	var thumb := _fight(rules, ["clapperStrike", "tollGuard", ClimbCards.THUMB_SPLINTER])
	rules.dispatch(thumb, {"type": "play", "uid": _uid(thumb, "tollGuard")})
	_check("the thumb splinter ignores Skills", thumb.player.hp == 60)
	rules.dispatch(thumb, {"type": "play", "uid": _uid(thumb, "clapperStrike"), "target": 0})
	_check("the thumb splinter costs 1 HP for an Attack", thumb.player.hp == 59)
	thumb = _fight(rules, ["clapperStrike", ClimbCards.THUMB_SPLINTER], {"hp": 1})
	rules.dispatch(thumb, {"type": "play", "uid": _uid(thumb, "clapperStrike"), "target": 0})
	_check("a fatal splinter ends the fight", thumb.result == "defeat" and thumb.actionQueue.is_empty())
	_check("these curses cannot be played", not rules.dispatch(ember, {"type": "play", "uid": _uid(ember, ClimbCards.COLD_EMBER)}).ok)
	var debt := _fight(rules, ["tollGuard", ClimbCards.OWED_TOLL])
	_check("Owed Toll can be paid off for the fight", rules.dispatch(debt, {"type": "play", "uid": _uid(debt, ClimbCards.OWED_TOLL)}).ok
		and debt.energy == 2 and debt.piles.exhaust.size() == 1)

func _events() -> void:
	var groups := [Events.TIDEWORKS, Events.KILNWARD, Events.BELFRY]
	for act in range(3):
		var added: Array = groups[act].filter(func(event): return event.since == Characters.LONG_CLIMB_VERSION)
		_check("act %d has one new event" % (act + 1), added.size() == 1)
		for choice in added[0].choices:
			var run = _at_event(act, added[0].id)
			if run == null:
				_check("act %d's new event opens" % (act + 1), false)
				break
			var offer: Dictionary = run.state.offers.choices.filter(func(item): return item.id == choice.id)[0]
			var before: Dictionary = run.state.duplicate(true)
			_check("%s can be chosen" % choice.id, offer.available and run.choose_event(choice.id).ok and run.state.phase == "room_done")
			if offer.reward.has("curse"):
				_check("%s adds its curse and names it" % choice.id, run.state.deck.count(offer.reward.curse) == before.deck.count(offer.reward.curse) + 1
					and "a Curse" in offer.detail)
			if offer.reward.has("relic"):
				_check("%s gives its relic" % choice.id, run.state.relics.has(offer.reward.relic))
			if offer.reward.has("card"):
				_check("%s gives its card" % choice.id, run.state.deck.size() == before.deck.size() + 1)

# A run standing in the wanted event, found by trying seeds and event rooms.
func _at_event(act: int, id: String) -> RefCounted:
	for seed in range(60):
		var run := ActRun.new(seed)
		run.state.erase("gifts")
		if act > 0:
			run.state.act = act
			run._open_act()
		run.state.hp = 40
		for floor in run.state.map:
			for room in floor:
				if room.kind == "event" and run._roll_event(run._rooms[room.id]).get("id") == id:
					var parents: Array = run.state.map[run._rooms[room.id].floor - 1].filter(func(parent): return room.id in parent.next)
					run.state.current = parents[0].id
					if run.enter(room.id).ok:
						return run
	return null

func _pools() -> void:
	for hero in Characters.IDS:
		var now := ActRun.new(1, [], 3, 0, Characters.LATEST_VERSION, hero)
		var old := ActRun.new(1, [], 3, 0, Characters.BOSS_RELICS_VERSION, hero)
		var added: Array = now._reward_pool().filter(func(id): return id not in old._reward_pool())
		_check("%s gains one X card, and older runs do not" % hero, added.size() == 1 and now._cards[added[0]].x)
	var run := ActRun.new(1)
	var neutral: Array = run._draftable_cards(Characters.NEUTRAL)
	_check("neutral rewards include the new cards and no curse", ["neutralEmptyThePurse", "neutralOpenSluices", "neutralEveryPlank",
		"neutralLongDusk"].all(func(id): return id in neutral) and not ClimbCards.CURSES.any(func(id): return id in neutral))
	var saved := Snapshot.take(run)
	_check("a fresh run still saves", Snapshot.restore(saved).ok)
	for id in ClimbCards.cards():
		_check("%s has a picture" % id, ResourceLoader.exists("res://assets/slice/art/%s.jpg" % id))
