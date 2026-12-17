extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Characters = preload("res://scripts/characters.gd")

var checks := 0
var failures := 0
var rules := Rules.new()

func _initialize() -> void:
	var neutral := Run.new(42, [], 3, 0, Characters.BOSS_RELICS_VERSION)._draftable_cards(Characters.NEUTRAL)
	var wayfarer := Run.new(42, [], 3, 0, Characters.NEUTRAL_REWARDS_VERSION)._draftable_cards(Characters.NEUTRAL)
	var lamplight := Run.new(42, [], 3, 0, Characters.LAMPLIGHT_REWARDS_VERSION)._draftable_cards(Characters.NEUTRAL)
	var stormbreak := Run.new(42, [], 3, 0, Characters.STORMBREAK_REWARDS_VERSION)._draftable_cards(Characters.NEUTRAL)
	var second_watch := Run.new(42, [], 3, 0, Characters.SECOND_WATCH_REWARDS_VERSION)._draftable_cards(Characters.NEUTRAL)
	_check("v33 has thirty upgradable neutral cards and older versions keep their smaller pools",
		rules.validation_error.is_empty() and wayfarer.size() == 6 and lamplight.size() == 12
		and stormbreak.size() == 18 and second_watch.size() == 24 and neutral.size() == 30
		and wayfarer.all(func(id): return id in lamplight) and lamplight.all(func(id): return id in stormbreak)
		and stormbreak.all(func(id): return id in second_watch) and second_watch.all(func(id): return id in neutral)
		and neutral.all(func(id): return rules.definitions[id].has("upgrade")))
	_check("neutral is a card owner and cannot be selected as a character", not Characters.valid(Characters.NEUTRAL)
		and not rules.setup_error(_options(neutral, Characters.NEUTRAL)).is_empty())
	for character in Characters.IDS:
		_verify_ownership(character, neutral)
		_verify_offers(character)
	_verify_bulwark()
	_verify_support()
	_verify_group_attacks()
	_verify_camp_beacon()
	_verify_beacon_stacking_and_timing()
	_verify_lamplight_support()
	_verify_sparksplitter()
	_verify_stormbreak_targets()
	_verify_returns()
	_verify_return_limits()
	_verify_nightwatch()
	_verify_last_light()
	_verify_packframe()
	_verify_last_light_support()
	print("Neutral card checks: %d total, %d failed" % [checks, failures])
	quit(int(failures > 0))

func _check(label: String, passed: bool) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, character := Characters.BELLKEEPER, encounter := "corroded") -> Dictionary:
	return {"seed": 42, "deck": deck, "encounter": encounter, "character": character}

func _hand(state: Dictionary, id: String) -> Dictionary:
	for card in state.piles.hand:
		if card.card == id:
			return card
	return {}

func _play(state: Dictionary, id: String, target := -1) -> bool:
	var card := _hand(state, id)
	return not card.is_empty() and rules.dispatch(state, {"type": "play", "uid": card.uid, "target": target}).ok

func _verify_ownership(character: String, neutral: Array) -> void:
	var class_card: String = Characters.profile(character).starter_basics[0]
	var deck := [class_card, {"card": "neutralBulwarkLash", "upgraded": true}, "neutralTravelingForge"]
	var run := Run.new(42, deck, 3, 0, Run.VERSION, character)
	var old_run := Run.new(42, deck, 3, 0, Characters.NEUTRAL_REWARDS_VERSION - 1, character)
	_check(character + " receives no neutrals in its starter or normal class pool",
		not Run.new(42, [], 3, 0, Run.VERSION, character).initial_deck.any(func(id): return id in neutral)
		and not run._reward_pool().any(func(id): return id in neutral) and old_run._draftable_cards(Characters.NEUTRAL).is_empty())
	_check(character + " starts combat with each neutral card",
		rules.setup_error(_options(neutral, character)).is_empty())
	_check(character + " rejects neutral cards in a v28 saved starting deck", not Snapshot.restore(Snapshot.take(old_run)).ok)
	var v29 := Run.new(42, [class_card, "neutralCampBeacon"], 3, 0, Characters.NEUTRAL_REWARDS_VERSION, character)
	_check(character + " rejects Lamplight cards from v29 saves", not Snapshot.restore(Snapshot.take(v29)).ok)
	var v30 := Run.new(42, [class_card, "neutralSparksplitter"], 3, 0, Characters.LAMPLIGHT_REWARDS_VERSION, character)
	_check(character + " rejects Stormbreak cards from v30 saves", not Snapshot.restore(Snapshot.take(v30)).ok)
	var v31 := Run.new(42, [class_card, "neutralHookline"], 3, 0, Characters.STORMBREAK_REWARDS_VERSION, character)
	_check(character + " rejects Second Watch cards from v31 saves", not Snapshot.restore(Snapshot.take(v31)).ok)
	var v32 := Run.new(42, [class_card, "neutralPackframe"], 3, 0, Characters.SECOND_WATCH_REWARDS_VERSION, character)
	_check(character + " rejects Last Light cards from v32 saves", not Snapshot.restore(Snapshot.take(v32)).ok)
	var other := "glassScore" if character == Characters.BELLKEEPER else "bellHammer"
	var foreign := Run.new(42, [other], 3, 0, Run.VERSION, character)
	_check(character + " still rejects foreign class cards in combat and saves",
		not rules.setup_error(_options([other], character)).is_empty() and not Snapshot.restore(Snapshot.take(foreign)).ok)
	run.enter(run.legal_rooms()[0])
	var state := rules.start(run.combat_options())
	var played := _play(state, "neutralTravelingForge") and _play(state, "neutralBulwarkLash", 0)
	var restored := Snapshot.restore(Snapshot.take(run, state.commands))
	_check(character + " restores a mixed active deck with an upgraded neutral play exactly",
		played and restored.ok and restored.run.state == run.state and restored.combat == state)

func _verify_offers(character: String) -> void:
	var prior := Run.new(47, [], 3, 19, Characters.SECOND_WATCH_REWARDS_VERSION, character)
	var latest := Run.new(47, [], 3, 19, Characters.LAST_LIGHT_REWARDS_VERSION, character)
	var neutral := latest._draftable_cards(Characters.NEUTRAL)
	_check(character + " normal Thin offerings reward and RNG are identical to v32",
		prior._reward_cards(false) == latest._reward_cards(false) and prior.state.rng == latest.state.rng)
	var old_elite := prior._reward_cards(true)
	var new_elite := latest._reward_cards(true)
	_check(character + " elite third slot is neutral and keeps the first two picks and draw count",
		new_elite.size() == 3 and old_elite.slice(0, 2) == new_elite.slice(0, 2)
		and old_elite[2] in prior._draftable_cards(Characters.NEUTRAL) and new_elite[2] in neutral
		and prior.state.rng == latest.state.rng)
	var old_stock := prior._shop_cards()
	var new_stock := latest._shop_cards()
	var card: Dictionary = rules.definitions[new_stock[2].id]
	var price: int = {"common": 45, "uncommon": 65, "rare": 90}[card.rarity]
	_check(character + " merchant keeps two class cards and sells one neutral at its rarity price",
		new_stock.size() == 3 and old_stock.slice(0, 2) == new_stock.slice(0, 2)
		and new_stock[2].id in neutral and new_stock[2].price == price and prior.state.rng == latest.state.rng)

func _verify_bulwark() -> void:
	var id := "neutralBulwarkLash"
	var options := _options(["neutralTravelingForge", id])
	var state := rules.start(options)
	var before := state.duplicate(true)
	var card := _hand(state, id)
	var forecast := rules.preview(state, card, 0)
	_check("Bulwark Lash forecasts 8 without Block and preview leaves the fight unchanged",
		forecast.size() == 1 and forecast[0].amount == 8 and state == before)
	_play(state, "neutralTravelingForge")
	forecast = rules.preview(state, card, 0)
	_check("seven Block adds three to a targeted attack and the attack spends no Block",
		forecast.size() == 1 and forecast[0].amount == 11 and _play(state, id, 0)
		and state.player.block == 7 and state.enemies[0].hp == 27 and rules.replay(options, state.commands) == state)
	var capped := rules.start(_options([{"card": id, "upgraded": true}]))
	capped.player.block = 40
	capped.player.status.strength = 1
	capped.enemies[0].status.vulnerable = 1
	capped.enemies[0].block = 4
	_check("upgraded Lash caps at eight bonus damage, then applies Strength, Vulnerable and enemy Block",
		_play(capped, id, 0) and capped.enemies[0].hp == 14 and capped.enemies[0].block == 0 and capped.player.block == 40)

func _verify_support() -> void:
	var lantern := rules.start(_options(["neutralWaypostLantern"], Characters.MOTHBINDER, "rookery"))
	_check("Waypost Lantern guards and Weakens only the selected enemy",
		not _play(lantern, "neutralWaypostLantern") and _play(lantern, "neutralWaypostLantern", 1)
		and lantern.player.block == 6 and lantern.enemies[0].status.weak == 0 and lantern.enemies[1].status.weak == 1)
	var rations := rules.start(_options([{"card": "neutralTrailRations", "upgraded": true}]).merged({"hp": 63, "maxHp": 64}))
	_check("Trail Rations+ caps recovery at maximum HP and Exhausts after gaining Block",
		_play(rations, "neutralTrailRations") and rations.player.hp == 64 and rations.player.block == 7
		and rations.piles.exhaust.size() == 1)
	var forge := rules.start(_options([{"card": "neutralTravelingForge", "upgraded": true}]))
	rules.dispatch(forge, {"type": "end"})
	_check("Traveling Forge+ Retains, repays its Energy and Exhausts after gaining Block",
		not _hand(forge, "neutralTravelingForge").is_empty() and _play(forge, "neutralTravelingForge")
		and forge.energy == 3 and forge.player.block == 10 and forge.piles.exhaust.size() == 1)

func _verify_group_attacks() -> void:
	var options := _options([], Characters.STARREADER, "rookery")
	options.deck = ["neutralRidgeLine", "starStrike", "starStrike", "starStrike", "starStrike", "starStrike"]
	options.openingHandSize = 6
	var ridge := rules.start(options)
	ridge.piles.draw.append(ridge.piles.hand.pop_at(0 if ridge.piles.hand[0].card != "neutralRidgeLine" else 1))
	_check("Ridge Line hits both enemies and draws one card",
		_play(ridge, "neutralRidgeLine") and ridge.enemies[0].hp == 17 and ridge.enemies[1].hp == 22
		and ridge.piles.hand.size() == 5 and ridge.piles.draw.is_empty())
	var flare := rules.start(_options([{"card": "neutralSignalFire", "upgraded": true}], Characters.STARREADER, "rookery"))
	_check("Signal Fire hits both enemies before making only the chosen enemy Vulnerable",
		not _play(flare, "neutralSignalFire") and _play(flare, "neutralSignalFire", 0) and flare.energy == 1
		and flare.enemies[0].hp == 9 and flare.enemies[1].hp == 14
		and flare.enemies[0].status.vulnerable == 3 and flare.enemies[1].status.vulnerable == 0)

func _beacon_events(state: Dictionary) -> Array:
	return state.events.filter(func(event): return event.kind == "retain_guard")

func _verify_camp_beacon() -> void:
	var options := _options(["neutralCampBeacon", "neutralAnchorPin", "neutralCouriersFold", "neutralTrailRations"])
	var state := rules.start(options)
	_check("Camp Beacon grants immediate Block and enters the power pile once",
		_play(state, "neutralCampBeacon") and state.player.block == 3 and state.piles.powers.size() == 1
		and state.energy == 2 and _beacon_events(state).is_empty())
	rules.dispatch(state, {"type": "end"})
	var fired := _beacon_events(state)
	_check("Beacon gives six starting Block with two retained cards and replays exactly",
		state.turn == 2 and state.player.block == 6 and fired.size() == 1 and fired[0].retained == 2
		and fired[0].amount == 6 and state.piles.hand[0].card in ["neutralAnchorPin", "neutralCouriersFold"]
		and rules.replay(options, state.commands) == state)
	var fresh := rules.start(_options(["neutralCampBeacon", "neutralAnchorPin"]))
	_play(fresh, "neutralAnchorPin", 0)
	_play(fresh, "neutralCampBeacon")
	rules.dispatch(fresh, {"type": "end"})
	fired = _beacon_events(fresh)
	_check("a newly drawn Retain card grants no turn-start bonus",
		fresh.player.block == 2 and not _hand(fresh, "neutralAnchorPin").is_empty()
		and fired.size() == 1 and fired[0].retained == 0)
	var campaign := Run.new(42, ["neutralCampBeacon", "neutralAnchorPin"])
	campaign.enter(campaign.legal_rooms()[0])
	var battle := rules.start(campaign.combat_options())
	_play(battle, "neutralCampBeacon")
	rules.dispatch(battle, {"type": "end"})
	var reopened := Snapshot.restore(Snapshot.take(campaign, battle.commands))
	_check("the active campaign restores Camp Beacon and the retained bonus exactly",
		reopened.ok and reopened.run.state == campaign.state and reopened.combat == battle
		and battle.player.block == 4 and _beacon_events(battle).size() == 1)

func _verify_beacon_stacking_and_timing() -> void:
	var active := rules.start(_options(["neutralCampBeacon", {"card": "neutralCampBeacon", "upgraded": true},
		"steadyRinging", "neutralAnchorPin", "neutralAnchorPin", "neutralAnchorPin",
		"neutralCouriersFold", "neutralCouriersFold"]).merged({"openingHandSize": 8}))
	_play(active, "steadyRinging")
	_play(active, "neutralCampBeacon")
	_play(active, "neutralCampBeacon")
	rules.dispatch(active, {"type": "end"})
	var fired := _beacon_events(active)
	var amounts := fired.map(func(event): return event.amount)
	amounts.sort()
	_check("two Beacons stack in play order with a capped Retain bonus and Dexterity per grant",
		active.player.block == 19 and amounts == [9, 10] and fired.all(func(event): return event.retained == 5)
		and fired.map(func(event): return event.source) == active.piles.powers.slice(1).map(
			func(instance): return "Camp Beacon+" if instance.upgraded else "Camp Beacon"))
	var lethal := rules.start(_options(["neutralCampBeacon", "neutralAnchorPin"], Characters.BELLKEEPER, "carillon_trial"))
	_play(lethal, "neutralCampBeacon")
	lethal.player.status.scorch = lethal.player.hp
	rules.dispatch(lethal, {"type": "end"})
	_check("lethal Scorch settles before the power or draw",
		lethal.result == "defeat" and lethal.player.block == 0 and _beacon_events(lethal).is_empty())
	var malformed := rules.definitions.duplicate(true)
	malformed.neutralCampBeacon.type = "skill"
	_check("an opening Block trigger is rejected on a non-Power", not Rules.new(malformed).validation_error.is_empty())
	malformed.neutralCampBeacon.type = "power"
	malformed.neutralCampBeacon.effects[-1].limit = 1
	_check("an opening Block trigger requires a valid cap", not Rules.new(malformed).validation_error.is_empty())

func _verify_lamplight_support() -> void:
	var options := _options(["neutralPassageWedge", "neutralCrossingToll"]).merged({"enemyStartBlock": 8})
	var wedge := rules.start(options)
	_check("Passage Wedge strips the target's guard, then Exhausts with no Energy spent",
		_play(wedge, "neutralPassageWedge", 0) and wedge.enemies[0].block == 0 and wedge.enemies[0].hp == 38
		and wedge.piles.exhaust.size() == 1 and wedge.energy == 3)
	_check("Crossing Toll gains Block from the exhausted card before its strike",
		_play(wedge, "neutralCrossingToll", 0) and wedge.player.block == 4 and wedge.enemies[0].hp == 33
		and rules.replay(options, wedge.commands) == wedge)
	var coal := rules.start(_options([{"card": "neutralCoalMark", "upgraded": true}]))
	_play(coal, "neutralCoalMark", 0)
	rules.dispatch(coal, {"type": "end"})
	_check("Coal Mark+ deals nine on the hit and ticks three Scorch before decay",
		coal.enemies[0].hp == 26 and coal.enemies[0].status.scorch == 2)

func _verify_sparksplitter() -> void:
	var card_id := "neutralSparksplitter"
	var options := _options(["closeShutters", "closeShutters", card_id], Characters.BELLKEEPER, "rookery")
	var base := rules.start(options)
	_play(base, "closeShutters")
	_play(base, "closeShutters")
	_check("Sparksplitter deals six to all with only its printed Energy and emits no burst",
		_play(base, card_id) and base.energy == 0 and base.enemies[0].hp == 16 and base.enemies[1].hp == 21
		and base.events.all(func(event): return event.kind != "energy_burst"))
	var partial := rules.start(options)
	_play(partial, "closeShutters")
	_check("one remaining Energy buys four extra damage per enemy",
		_play(partial, card_id) and partial.energy == 0 and partial.enemies[0].hp == 12 and partial.enemies[1].hp == 17
		and partial.events.any(func(event): return event.kind == "energy_burst" and event.amount == 1 and event.bonus == 4))
	var boosted := _options(["neutralStormmark", "neutralFuseCoil", {"card": card_id, "upgraded": true}],
		Characters.BELLKEEPER, "rookery").merged({"enemyStartBlock": 4, "potions": ["sparkVial"]})
	var fight := rules.start(boosted)
	_play(fight, "neutralStormmark")
	rules.dispatch(fight, {"type": "potion", "slot": 0})
	_play(fight, "neutralFuseCoil")
	var instance := _hand(fight, card_id)
	var before := fight.duplicate(true)
	var forecast := rules.preview(fight, instance)
	_check("burst preview accounts for Vulnerable, Block and Energy while leaving state unchanged",
		fight == before and fight.energy == 5 and forecast.map(func(hit): return hit.amount) == [20, 20]
		and forecast.map(func(hit): return hit.absorbed) == [4, 4])
	_check("upgraded burst leaves excess Energy and broadcasts one event for the entire group",
		_play(fight, card_id) and fight.energy == 2 and fight.enemies[0].hp == 2 and fight.enemies[1].hp == 7
		and fight.piles.exhaust.size() == 2 and fight.events.filter(func(event):
			return event.kind == "energy_burst").map(func(event): return event.amount) == [2]
		and rules.replay(boosted, fight.commands) == fight)
	var campaign := Run.new(43, ["neutralFuseCoil", card_id])
	campaign.enter(campaign.legal_rooms()[0])
	var active := rules.start(campaign.combat_options())
	_play(active, "neutralFuseCoil")
	_play(active, card_id)
	var restored := Snapshot.restore(Snapshot.take(campaign, active.commands))
	_check("campaign save restores the extra Energy spend and its full damage sequence",
		restored.ok and restored.run.state == campaign.state and restored.combat == active
		and active.energy == 1 and active.events.any(func(event): return event.kind == "energy_burst"))

func _verify_stormbreak_targets() -> void:
	var options := _options(["neutralCloudbrace", "neutralForkedGust", "neutralSplinterArc"], Characters.BELLKEEPER, "rookery")
	var state := rules.start(options)
	_check("Cloudbrace blocks and Weakens both enemies without a selected target",
		_play(state, "neutralCloudbrace") and state.player.block == 5
		and state.enemies.all(func(enemy): return enemy.status.weak == 1)
		and rules.view(state).enemies[0].intent.amount == 3)
	_check("Forked Gust requires a living target and only its second effect is concentrated",
		not _play(state, "neutralForkedGust") and _play(state, "neutralForkedGust", 1)
		and state.enemies[0].hp == 18 and state.enemies[1].hp == 18)
	var event_index: int = state.events.size()
	state.player.status.strength = 2
	_check("Splinter Arc applies Strength to each of two hits on each enemy",
		_play(state, "neutralSplinterArc") and state.enemies[0].hp == 8 and state.enemies[1].hp == 8
		and state.events.slice(event_index).filter(func(event): return event.kind == "damage").size() == 4)
	var fallen := rules.start(options)
	fallen.enemies[0].hp = 0
	_check("group status skips enemies that already fell",
		_play(fallen, "neutralCloudbrace") and fallen.enemies[0].status.weak == 0 and fallen.enemies[1].status.weak == 1)
	var invalid := rules.definitions.duplicate(true)
	invalid.neutralSparksplitter.effects[0].limit = -1
	_check("energy bursts reject a negative spend cap", not Rules.new(invalid).validation_error.is_empty())
	invalid = rules.definitions.duplicate(true)
	invalid.neutralStormmark.effects[0].status = "unlisted_status"
	_check("group status rejects unknown statuses", not Rules.new(invalid).validation_error.is_empty())

func _verify_returns() -> void:
	var lash := {"card": "neutralBulwarkLash", "upgraded": true}
	var options := _options(["neutralAnchorPin", lash, "closeShutters", "neutralHookline"]).merged({"potions": ["sparkVial"]})
	var state := rules.start(options)
	var uid: int = _hand(state, lash.card).uid
	rules.dispatch(state, {"type": "potion", "slot": 0})
	_play(state, "neutralAnchorPin", 0)
	_play(state, lash.card, 0)
	_play(state, "closeShutters")
	var visible: Dictionary = rules.view(state).hand.filter(func(card): return card.card == "neutralHookline")[0]
	var before: Dictionary = state.rng.duplicate()
	_check("Hookline previews and returns the most recent Attack past a newer Skill",
		visible.return_candidate == "Bulwark Lash+" and _play(state, "neutralHookline")
		and state.player.block == 11 and _hand(state, lash.card).uid == uid and _hand(state, lash.card).upgraded
		and state.piles.discard.any(func(card): return card.card == "neutralAnchorPin")
		and not state.piles.discard.any(func(card): return card.uid == uid) and state.rng == before)
	_check("the same upgraded Attack uses its new Block bonus on replay",
		_play(state, lash.card, 0) and state.enemies[0].hp == 5 and state.energy == 0
		and rules.replay(options, state.commands) == state)
	var cycle := rules.start(_options(["closeShutters", "neutralRepriseStrike", "neutralShelterRoll"]))
	_play(cycle, "neutralShelterRoll")
	_play(cycle, "closeShutters")
	_check("Reprise Strike returns a Skill from discard while leaving Exhaust alone",
		_play(cycle, "neutralRepriseStrike", 0) and cycle.enemies[0].hp == 32
		and not _hand(cycle, "closeShutters").is_empty() and _hand(cycle, "neutralShelterRoll").is_empty()
		and cycle.piles.exhaust.size() == 1)
	var campaign := Run.new(42, ["neutralAnchorPin", "neutralHookline"])
	campaign.enter(campaign.legal_rooms()[0])
	var active := rules.start(campaign.combat_options())
	_play(active, "neutralAnchorPin", 0)
	_play(active, "neutralHookline")
	var restored := Snapshot.restore(Snapshot.take(campaign, active.commands))
	_check("an active campaign restores the recovered card instance and full event history",
		restored.ok and restored.run.state == campaign.state and restored.combat == active
		and active.events.any(func(event): return event.kind == "return_discard" and event.card == "Anchor Pin"))

func _verify_return_limits() -> void:
	var empty := rules.start(_options(["neutralHookline"]))
	_check("Hookline keeps its base Block when no matching card can be returned",
		rules.view(empty).hand[0].return_candidate.is_empty() and _play(empty, "neutralHookline")
		and empty.player.block == 5 and empty.events.all(func(event): return event.kind != "return_discard"))
	var definitions := rules.definitions.duplicate(true)
	definitions.neutralHookline.effects.push_front({"kind": "draw", "amount": 1})
	var test_rules := Rules.new(definitions)
	var deck := ["neutralHookline"]
	for _index in range(9):
		deck.append("closeShutters")
	var full := test_rules.start(_options(deck).merged({"openingHandSize": 10}))
	var candidate := test_rules._add_card(full, "neutralAnchorPin")
	full.piles.discard.append(candidate)
	full.piles.draw.append(test_rules._add_card(full, "closeShutters"))
	var receipt := test_rules.dispatch(full, {"type": "play", "uid": _hand(full, "neutralHookline").uid})
	_check("a full hand leaves the matching card in discard after an earlier draw effect",
		receipt.ok and full.piles.hand.size() == 10 and full.piles.discard[0] == candidate
		and full.events.all(func(event): return event.kind != "return_discard"))
	definitions.neutralHookline.effects[-1].card_type = "power"
	_check("card recovery validates the printed card type", not Rules.new(definitions).validation_error.is_empty())

func _verify_nightwatch() -> void:
	var standard := "neutralNightwatchStandard"
	var options := _options([standard, "neutralShelterRoll", "neutralPassageWedge"], Characters.BELLKEEPER, "carillon_trial")
	var watch := rules.start(options)
	_check("Nightwatch Standard gives immediate Block and enters the Power pile",
		_play(watch, standard) and watch.player.block == 5 and watch.piles.powers.size() == 1)
	_play(watch, "neutralShelterRoll")
	_play(watch, "neutralPassageWedge", 0)
	rules.dispatch(watch, {"type": "end"})
	_check("two exhausted cards give three Nightwatch Block on the next turn",
		watch.player.block == 3 and watch.events.any(func(event):
			return event.kind == "exhaust_guard" and event.exhausted == 2 and event.amount == 3)
		and rules.replay(options, watch.commands) == watch)
	var deck := [{"card": standard, "upgraded": true}, "steadyRinging"]
	for _index in range(7):
		deck.append("neutralPassageWedge")
	var veteran := rules.start(_options(deck, Characters.BELLKEEPER, "carillon_trial").merged({"openingHandSize": 9}))
	_play(veteran, "steadyRinging")
	_play(veteran, standard)
	for _index in range(7):
		_play(veteran, "neutralPassageWedge", 0)
	rules.dispatch(veteran, {"type": "end"})
	_check("Nightwatch+ caps its bonus and applies Dexterity once to the grant",
		veteran.player.block == 9 and veteran.events.any(func(event):
			return event.kind == "exhaust_guard" and event.exhausted == 7 and event.amount == 9))

func _verify_last_light() -> void:
	var id := "neutralLastLight"
	var deck := []
	deck.resize(6)
	deck.fill(id)
	var options := _options(deck)
	var state := rules.start(options)
	var card: Dictionary = rules.view(state).hand[0]
	var hit := rules.preview(state, card, 0)
	_check("Last Light requires a target and deals seven while one card remains in draw",
		card.target and card.draw_bonus == 0 and hit.size() == 1 and hit[0].amount == 7
		and not _play(state, id) and state.piles.draw.size() == 1)
	var retained_uid: int = card.uid
	rules.dispatch(state, {"type": "end"})
	card = rules.view(state).hand[0]
	var before := state.duplicate(true)
	hit = rules.preview(state, card, 0)
	_check("Last Light Retains its UID and forecasts thirteen once draw is empty",
		card.uid == retained_uid and card.draw_bonus == 6 and hit.size() == 1 and hit[0].amount == 13 and state == before)
	_check("Last Light logs the empty-pile bonus before the exact attack resolves and replays",
		_play(state, id, 0) and state.events[-3].kind == "draw_bonus" and state.events[-3].remaining == 0
		and state.events[-3].effect == "attack_empty_draw" and state.events[-3].amount == 6
		and state.events[-2] == hit[0] and rules.replay(options, state.commands) == state)
	var upgraded := rules.start(_options([{"card": id, "upgraded": true}]))
	upgraded.player.status.strength = 2
	upgraded.enemies[0].status.vulnerable = 1
	upgraded.enemies[0].block = 4
	_check("Last Light+ applies Strength, Vulnerable and enemy Block after its six bonus damage",
		_play(upgraded, id, 0) and upgraded.events[-2].absorbed == 4 and upgraded.events[-2].amount == 23)

func _verify_packframe() -> void:
	var id := "neutralPackframe"
	var deck := []
	deck.resize(9)
	deck.fill(id)
	var state := rules.start(_options(deck))
	state.player.status.dexterity = 2
	_check("Packframe checks four cards before drawing and applies Dexterity once",
		rules.view(state).hand[0].draw_bonus == 2 and _play(state, id) and state.player.block == 9
		and state.piles.draw.size() == 3 and state.piles.hand.size() == 5
		and state.events[-3].kind == "draw_bonus" and state.events[-3].effect == "block_deep_draw"
		and state.events[-3].remaining == 4 and state.events[-3].amount == 2)
	deck.resize(18)
	deck.fill({"card": id, "upgraded": true})
	var capped := rules.start(_options(deck))
	_check("Packframe+ caps an opening draw pile of thirteen at six bonus Block",
		rules.view(capped).hand[0].draw_bonus == 6 and _play(capped, id)
		and capped.player.block == 14 and capped.events[-3].remaining == 13 and capped.piles.draw.size() == 12)
	var campaign := Run.new(42, [id, "neutralLastLight"])
	campaign.enter(campaign.legal_rooms()[0])
	var cycling := rules.start(campaign.combat_options())
	var initial_uid: int = _hand(cycling, "neutralLastLight").uid
	var played := _play(cycling, "neutralLastLight", 0) and _play(cycling, id)
	var restored := Snapshot.restore(Snapshot.take(campaign, cycling.commands))
	_check("Packframe gets base Block before reshuffling and the active save replays exactly",
		played and cycling.player.block == 5 and _hand(cycling, "neutralLastLight").uid == initial_uid
		and cycling.events.filter(func(event): return event.kind == "draw_bonus").size() == 1
		and restored.ok and restored.run.state == campaign.state and restored.combat == cycling)
	var definitions := rules.definitions.duplicate(true)
	definitions[id].effects[0].step = 0
	_check("Packframe validates a positive draw step", not Rules.new(definitions).validation_error.is_empty())

func _verify_last_light_support() -> void:
	var options := _options(["neutralWaystone", "neutralFallowWard", "neutralRivetBurst",
		{"card": "neutralPilgrimsFlask", "upgraded": true}], Characters.STARREADER, "rookery")
	options.hp = 57
	options.maxHp = 60
	var state := rules.start(options)
	_check("Waystone gives its base Block before applying Dexterity and Strength",
		_play(state, "neutralWaystone") and state.player.block == 4 and state.player.status.dexterity == 1
		and state.player.status.strength == 1 and state.piles.powers.size() == 1)
	_check("Fallow Ward gains seven with Dexterity and poisons only the selected enemy",
		_play(state, "neutralFallowWard", 1) and state.player.block == 11
		and state.enemies[0].status.poison == 0 and state.enemies[1].status.poison == 2)
	state.enemies[0].block = 7
	var expected := rules.preview(state, _hand(state, "neutralRivetBurst"), 0)
	_check("Rivet Burst removes six Block before the Strength-modified hit",
		expected.size() == 2 and expected[0].absorbed == 6 and expected[1].amount == 7
		and _play(state, "neutralRivetBurst", 0) and state.enemies[0].hp == 15 and state.enemies[0].block == 0)
	_check("Pilgrim's Flask+ can heal at zero Energy, caps at max HP and Exhausts",
		state.energy == 0 and _play(state, "neutralPilgrimsFlask") and state.player.hp == 60
		and state.energy == 0 and state.piles.exhaust[0].card == "neutralPilgrimsFlask")
