extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")

const EXPECTED_CHECKS := 243
# These checks cover the cards that saved runs before the rework still use. test_mothbinder_brood.gd covers the new ones.
const OLD := Characters.MOTHBINDER_BROOD_VERSION - 1

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _hand(rules: RefCounted, combat: Dictionary, id: String) -> Dictionary:
	for card in rules.view(combat).hand:
		if card.card == id:
			return card
	return {}

func _play(rules: RefCounted, combat: Dictionary, id: String, target := -1) -> bool:
	var card := _hand(rules, combat, id)
	return not card.is_empty() and rules.dispatch(combat, {"type": "play", "uid": card.uid, "target": target}).ok

func _initialize() -> void:
	call_deferred("_exercise")

func _exercise() -> void:
	var rules := Rules.new(Content.cards(OLD))
	var cards := Content.cards(OLD)
	# The Chrysalis cards (version 137) replaced this pool in new runs; these checks cover the older pool.
	var owned := cards.keys().filter(func(id): return cards[id].get("character") == Characters.MOTHBINDER and not cards[id].get("combat_only", false) and cards[id].get("introduced_in", 0) < Characters.MOTH_CHRYSALIS_VERSION)
	_check("75 valid Mothbinder cards and the ten-card starter are registered", rules.validation_error.is_empty()
		and owned.size() == 75 and Content.starting_deck(Characters.MOTHBINDER).size() == 10)
	var options := {"seed": 42, "encounter": "corroded", "character": Characters.MOTHBINDER,
		"deck": ["mothGuard", "mothStitch", "mothScreen", "mothNick", "mothTension"],
		"relics": ["spindleCharm"], "potions": ["sparkVial"]}
	var combat := rules.start(options)
	var stitch := _hand(rules, combat, "mothStitch")
	var initial := combat.duplicate(true)
	var cold := rules.preview(combat, stitch, 0)
	_check("the first card of a turn cannot qualify itself", combat == initial
		and rules.view(combat).last_card_type.is_empty() and cold.size() == 1 and cold[0].amount == 5)
	_check("a Skill updates Follow and a potion preserves it",
		_play(rules, combat, "mothGuard") and rules.dispatch(combat, {"type": "potion", "slot": 0}).ok
		and rules.view(combat).last_card_type == "skill" and combat.energy == 4)
	var primed := combat.duplicate(true)
	var warm := rules.preview(combat, stitch, 0)
	_check("the ready Follow forecast is exact and does not mutate the fight", combat == primed
		and warm.size() == 2 and warm[0].amount == 5 and warm[1].amount == 6)
	_check("an invalid target cannot change Follow or spend the relic",
		not rules.dispatch(combat, {"type": "play", "uid": stitch.uid, "target": 1}).ok and combat == primed)
	_check("Serrated Stitch follows a Skill and the relic refunds 1 Energy",
		_play(rules, combat, "mothStitch", 0) and combat.enemies[0].hp == 27
		and combat.energy == 4 and combat.relicUsed.spindleCharm and combat.lastCardType == "attack")
	_check("Silk Screen follows the Attack and the relic remains spent", _play(rules, combat, "mothScreen")
		and combat.player.block == 14 and combat.energy == 3 and combat.lastCardType == "skill")
	_check("a Power can follow and becomes the immediately preceding card", _play(rules, combat, "mothTension")
		and combat.player.status.strength == 2 and combat.lastCardType == "power")
	rules.dispatch(combat, {"type": "end"})
	_check("Follow resets at turn start and replays exactly", combat.lastCardType.is_empty()
		and combat.energy == 3 and combat.player.hp == 62 and rules.replay(options, combat.commands) == combat)

	var drill := rules.start(options.merged({"encounter": "carillon_trial",
		"deck": ["mothGuard", "mothSeamRipper", "mothSnapThread"]}, true))
	rules.dispatch(drill, {"type": "end"})
	_check("a ready Seam Ripper interrupts Double Toll through exactly 14 Block",
		_play(rules, drill, "mothGuard") and _play(rules, drill, "mothSeamRipper", 0)
		and drill.enemies[0].hp == 108 and drill.enemies[0].block == 0
		and rules.view(drill).enemies[0].intent.kind == "recover")
	var dust := rules.start(options.merged({"encounter": "carillon_trial",
		"deck": ["mothNick", "mothNightDust", "mothDarkVeil"]}, true))
	rules.dispatch(dust, {"type": "end"})
	_play(rules, dust, "mothNick", 0)
	_play(rules, dust, "mothNightDust", 0)
	_play(rules, dust, "mothDarkVeil", 0)
	_check("Night Dust and Sable Veil mitigate the charge when the guard remains",
		dust.enemies[0].block == 8 and dust.enemies[0].status.poison == 3
		and dust.enemies[0].status.weak == 3 and dust.player.block == 9)
	rules.dispatch(dust, {"type": "end"})
	_check("Poison bypasses the remaining guard while Weak and Block reduce the two hits",
		dust.enemies[0].hp == 105 and dust.player.hp == 47)
	var group_options := options.merged({"encounter": "bell_escort",
		"deck": ["mothNick", "mothPinwheel", "mothScreen"], "potions": []}, true)
	var group := rules.start(group_options)
	_play(rules, group, "mothNick", 0)
	var sweep := _hand(rules, group, "mothPinwheel")
	var area_forecast := rules.preview(group, sweep)
	_check("ready Pinwheel forecasts two waves across both living enemies",
		area_forecast.map(func(hit): return hit.target) == [0, 1, 0, 1]
		and area_forecast.all(func(hit): return hit.amount == 4))
	_check("ready Pinwheel lands for eight damage on each enemy and spends Spindle once",
		_play(rules, group, "mothPinwheel") and group.enemies[0].hp == 24 and group.enemies[1].hp == 14
		and group.energy == 2 and group.relicUsed.spindleCharm)
	_check("Silk Screen follows Pinwheel for nine Block and the whole fight replays",
		_play(rules, group, "mothScreen") and group.player.block == 9 and group.energy == 1
		and rules.replay(group_options, group.commands) == group)
	var malformed := cards.duplicate(true)
	malformed.mothStitch.effects[-1].effects.append({"kind": "follow", "after": "attack", "effects": [{"kind": "block", "amount": 1}]})
	_check("nested Follow is rejected", not Rules.new(malformed).validation_error.is_empty())
	_check("cards and starting relic are character-exclusive",
		not rules.setup_error(options.merged({"character": Characters.GLASSWRIGHT}, true)).is_empty()
		and not rules.setup_error(options.merged({"relics": ["bankedCrucible"]}, true)).is_empty()
		and not Run.new(42)._available_relics().has("spindleCharm"))

	var run := Run.new(42, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.MOTHBINDER)
	_check("campaign starts with the proper HP, relic and seventy-three eligible rewards", run.state.hp == 56 - 14
		and run.state.relics == ["spindleCharm"] and run._reward_pool().size() == 73
		and run._reward_pool().all(func(id): return id in owned))
	_check("the revised ten-card starter trades one Nick and one Fold for group damage and Follow defense",
		run.initial_deck.size() == 10 and run.initial_deck.count("mothNick") == 3
		and run.initial_deck.count("mothGuard") == 3 and run.initial_deck.count("mothPinwheel") == 1
		and run.initial_deck.count("mothScreen") == 2 and run.initial_deck.count("mothStitch") == 1)
	var original := Run.new(42, [], 3, 0, Characters.MOTHBINDER_VERSION, Characters.MOTHBINDER)
	var previous := Run.new(42, [], 3, 0, Campaign.OATH_FINAL_VERSION, Characters.MOTHBINDER)
	var original_save := Snapshot.restore(Snapshot.take(original))
	_check("v10 keeps the original starter and v25 still offers its sixteen original rewards",
		original.initial_deck.count("mothNick") == 4 and original.initial_deck.count("mothGuard") == 4
		and not original.initial_deck.has("mothPinwheel") and original._reward_pool() == previous._reward_pool()
		and previous._reward_pool().size() == 16 and previous.initial_deck == run.initial_deck
		and original_save.ok and original_save.run.state == original.state)
	var previous_pool: Array = previous._reward_pool()
	var sporeweave := Run.new(42, [], 3, 0, Characters.MOTHBINDER_REWARDS_VERSION, Characters.MOTHBINDER)
	var added := sporeweave._reward_pool().filter(func(id): return id not in previous_pool)
	var preset: Array = Content.deck_presets().sporeweave
	_check("the updated pool adds five commons, five uncommons and two rares at version 26",
		added.size() == 12 and added.all(func(id): return cards[id].introduced_in == Characters.MOTHBINDER_REWARDS_VERSION)
		and added.filter(func(id): return cards[id].rarity == "common").size() == 5
		and added.filter(func(id): return cards[id].rarity == "uncommon").size() == 5
		and added.filter(func(id): return cards[id].rarity == "rare").size() == 2)
	_check("Sporeweave includes all twelve additions", added.all(func(id): return id in preset))
	var new_save := Snapshot.take(Run.new(42, ["mothBriarPiercer", "mothGuard"], 3, 0, Run.VERSION, Characters.MOTHBINDER))
	_check("v26 accepts a legal new card in a starting snapshot", Snapshot.restore(new_save).ok)
	new_save.version = Campaign.OATH_FINAL_VERSION
	_check("a v25 snapshot cannot import a new Mothbinder card", not Snapshot.restore(new_save).ok)
	var old := Snapshot.take(run)
	old.version = Run.SIPHON_RESERVE_VERSION
	_check("older versions reject a Mothbinder journal", not Snapshot.restore(old).ok)
	_verify_briar_piercer(rules)
	_verify_sporeweave_choices(rules)
	_verify_spore_relay(rules)
	_verify_rhythm(rules)
	_verify_rhythm_attacks(rules)
	_verify_rhythm_campaign(Run.new(42, [], 3, 0, Characters.SILKEN_RHYTHM_REWARDS_VERSION, Characters.MOTHBINDER), rules)
	_verify_long_thread(rules)
	_verify_duskveil(rules)
	_verify_dustwing(rules)
	_verify_rotsilk(rules)
	_verify_eclosion(rules)
	await _exercise_screen()
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every Mothbinder check ran", checks == EXPECTED_CHECKS - 1)
	print("Mothbinder checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _verify_briar_piercer(rules: RefCounted) -> void:
	var options := {"seed": 42, "encounter": "corroded", "character": Characters.MOTHBINDER,
		"deck": ["mothBriarPiercer", "mothDustfall", "mothDustfall", "mothNick", "mothGuard"]}
	var fight: Dictionary = rules.start(options)
	var piercer := _hand(rules, fight, "mothBriarPiercer")
	_check("Briar Piercer targets one enemy and deals 7 against a clean target",
		piercer.target and rules.preview(fight, piercer, 0)[0].amount == 7)
	_check("Dustfall raises the hit to 11 using the four visible Poison stacks",
		_play(rules, fight, "mothDustfall", 0) and fight.enemies[0].status.poison == 4
		and rules.preview(fight, piercer, 0)[0].amount == 11)
	_play(rules, fight, "mothDustfall", 0)
	var primed := fight.duplicate(true)
	_check("the forecast caps the bonus at 6 and leaves state unchanged", rules.preview(fight, piercer, 0)[0].amount == 13
		and not rules.dispatch(fight, {"type": "play", "uid": piercer.uid, "target": 1}).ok and fight == primed)
	_check("Briar Piercer deals the forecast hit, keeps the Poison and replays exactly", _play(rules, fight, "mothBriarPiercer", 0)
		and fight.enemies[0].hp == 25 and fight.enemies[0].status.poison == 8 and rules.replay(options, fight.commands) == fight)
	var upgraded: Dictionary = rules.start(options.merged({"encounter": "saltcoil", "enemyStartBlock": 6,
		"deck": [{"card": "mothBriarPiercer", "upgraded": true}, {"card": "mothDustfall", "upgraded": true},
			"mothDustfall", "mothNick", "mothGuard"]}, true))
	_play(rules, upgraded, "mothDustfall", 0)
	_play(rules, upgraded, "mothDustfall", 0)
	var forecast: Array = rules.preview(upgraded, _hand(rules, upgraded, "mothBriarPiercer"), 0)
	_check("Briar Piercer+ hits for up to 17 and uses ordinary enemy Block",
		forecast[0].amount == 11 and forecast[0].absorbed == 6 and _play(rules, upgraded, "mothBriarPiercer", 0)
		and upgraded.enemies[0].hp == 93 and upgraded.enemies[0].status.poison == 10)

func _verify_sporeweave_choices(rules: RefCounted) -> void:
	var options := {"seed": 42, "encounter": "bell_escort", "character": Characters.MOTHBINDER,
		"deck": Content.deck_presets().sporeweave}
	var fight: Dictionary = rules.start(options)
	# Resolve the exact ordering with both new actions guaranteed in hand.
	var group: Dictionary = rules.start(options.merged({"deck": ["mothCrossweave", "mothFanlash", "mothTack"]}, true))
	_check("Crossweave into Fan Lash deals 5 to each foe and gains a total of 11 Block",
		_play(rules, group, "mothCrossweave") and _play(rules, group, "mothFanlash")
		and group.enemies[0].hp == 33 and group.enemies[1].hp == 17 and group.player.block == 11)
	var guard: Dictionary = rules.start(options.merged({"deck": ["mothTack", "mothFoilWings", "mothRavel"]}, true))
	_check("Foil Wings gains Block before Follow is ready and can be played without a target",
		not _hand(rules, guard, "mothFoilWings").target and _play(rules, guard, "mothFoilWings") and guard.player.block == 12)
	rules.dispatch(guard, {"type": "end"})
	_check("Ravel retains, and Tack Stitch readies Foil Wings' aimed Weak",
		not _hand(rules, guard, "mothRavel").is_empty() and _play(rules, guard, "mothTack", 0)
		and _hand(rules, guard, "mothFoilWings").target and _play(rules, guard, "mothFoilWings", 0)
		and guard.enemies[0].status.weak == 1)
	_check("the fifteen-card preset opens a legal fight", fight.piles.hand.size() == 5
		and Content.deck_presets().sporeweave.size() == 15)

func _rhythm_options(deck: Array, encounter := "rookery") -> Dictionary:
	return {"seed": 42, "encounter": encounter, "character": Characters.MOTHBINDER, "deck": deck}

func _verify_spore_relay(rules: RefCounted) -> void:
	var encounters := Content.encounters()
	encounters.kiln_choir.append(encounters.rookery[0].duplicate(true))
	var three_foes := Rules.new(Content.cards(OLD), encounters)
	var options := _rhythm_options(["mothDustfall", "mothNick", "mothSporeRelay"], "kiln_choir")
	var cold := three_foes.start(options)
	_check("Unsequenced Spore Relay blocks and poisons only its target",
		_play(three_foes, cold, "mothSporeRelay", 0) and cold.player.block == 4
		and cold.enemies.map(func(enemy): return enemy.status.poison) == [2, 0, 0]
		and cold.events.all(func(event): return event.kind not in ["follow", "poison_copy"]))
	var group := three_foes.start(options)
	_play(three_foes, group, "mothDustfall", 1)
	_play(three_foes, group, "mothNick", 0)
	var before: int = group.events.size()
	var played := _play(three_foes, group, "mothSporeRelay", 1)
	var events: Array = group.events.slice(before)
	_check("Spore Relay copies three from the target's increased Poison to both other foes",
		played and group.enemies.map(func(enemy): return enemy.status.poison) == [3, 6, 3]
		and events.map(func(event): return event.kind) == ["play", "block", "status", "follow", "poison_copy", "status", "status", "move"]
		and events[4].target == 1 and events[4].amount == 3 and events[4].recipients == 2
		and three_foes.replay(options, group.commands) == group)
	var veteran := three_foes.start(_rhythm_options(["mothDustfall", "mothNick",
		{"card": "mothSporeRelay", "upgraded": true}], "kiln_choir"))
	veteran.enemies[0].hp = 1
	_play(three_foes, veteran, "mothDustfall", 1)
	_play(three_foes, veteran, "mothNick", 0)
	_check("Spore Relay+ copies up to four and skips defeated recipients",
		_play(three_foes, veteran, "mothSporeRelay", 1) and veteran.player.block == 6
		and veteran.enemies.map(func(enemy): return enemy.status.poison) == [0, 7, 4]
		and veteran.events.any(func(event): return event.kind == "poison_copy" and event.recipients == 1 and event.amount == 4))
	var solo: Dictionary = rules.start(_rhythm_options(["mothNick", "mothSporeRelay"], "corroded"))
	_play(rules, solo, "mothNick", 0)
	_check("A solo fight keeps the on-target Poison and activates Follow without a copy event",
		_play(rules, solo, "mothSporeRelay", 0) and solo.enemies[0].status.poison == 2
		and solo.events.any(func(event): return event.kind == "follow")
		and solo.events.all(func(event): return event.kind != "poison_copy"))

func _verify_rhythm(rules: RefCounted) -> void:
	var options := _rhythm_options(["mothSilkenRhythm", "mothTack", "mothGossamerGuard", "mothWidowcut", "mothSoftLanding"])
	options.relics = ["spindleCharm"]
	var state: Dictionary = rules.start(options)
	_check("Silken Rhythm enters play and shows the ready Block in the public view",
		_play(rules, state, "mothSilkenRhythm") and state.player.block == 4
		and rules.view(state).follow_guard == 3 and state.piles.powers.size() == 1)
	_play(rules, state, "mothTack", 0)
	var start: int = state.events.size()
	var defended := _play(rules, state, "mothGossamerGuard")
	var kinds: Array = state.events.slice(start).map(func(event): return event.kind)
	_check("Follow Weakens all living enemies and Rhythm grants Block after Spindle Charm",
		defended and state.player.block == 14 and state.energy == 2
		and state.enemies.all(func(enemy): return enemy.status.weak == 1)
		and kinds.find("move") < kinds.find("relic") and kinds.find("relic") < kinds.find("follow_guard")
		and state.events[-2].kind == "follow_guard" and state.events[-2].amount == 3)
	_play(rules, state, "mothWidowcut", 0)
	var landing := _hand(rules, state, "mothSoftLanding")
	var before: Dictionary = state.duplicate(true)
	_check("Soft Landing needs a target only while its Poison Follow is ready",
		landing.target and not _play(rules, state, "mothSoftLanding") and state == before
		and _play(rules, state, "mothSoftLanding", 0) and state.enemies[0].status.poison == 2)
	_check("Further same-turn Follows grant no more Rhythm Block",
		state.player.block == 17 and state.events.filter(func(event): return event.kind == "follow_guard").size() == 1
		and rules.view(state).get("follow_guard", 0) == 0 and state.piles.exhaust[0].card == "mothSoftLanding")
	rules.dispatch(state, {"type": "end"})
	_check("Rhythm rearms as Follow resets for the next turn",
		rules.view(state).follow_guard == 3 and rules.view(state).last_card_type.is_empty()
		and _play(rules, state, "mothTack", 0) and _play(rules, state, "mothGossamerGuard")
		and state.player.block == 10 and state.events.filter(func(event): return event.kind == "follow_guard").size() == 2
		and rules.replay(options, state.commands) == state)
	var stacked: Dictionary = rules.start(_rhythm_options(["mothSilkenRhythm", "mothTack", "mothSoftLanding",
		{"card": "mothSilkenRhythm", "upgraded": true}]))
	stacked.player.status.dexterity = 2
	_play(rules, stacked, "mothSilkenRhythm")
	_play(rules, stacked, "mothSilkenRhythm")
	_play(rules, stacked, "mothTack", 0)
	_check("Rhythm copies stack and each applies Dexterity to its own bonus once",
		rules.view(stacked).follow_guard == 11 and _play(rules, stacked, "mothSoftLanding", 0)
		and stacked.player.block == 30 and stacked.events.filter(func(event): return event.kind == "follow_guard").size() == 2)

func _verify_rhythm_attacks(rules: RefCounted) -> void:
	var charge: Dictionary = rules.start(_rhythm_options(["mothGossamerGuard",
		{"card": "mothDarningLunge", "upgraded": true}], "carillon_trial"))
	rules.dispatch(charge, {"type": "end"})
	var lunge := _hand(rules, charge, "mothDarningLunge")
	var cold: Array = rules.preview(charge, lunge, 0)
	_play(rules, charge, "mothGossamerGuard")
	var warm: Array = rules.preview(charge, lunge, 0)
	_check("Ready Lunge strips before hitting and the upgrade breaks Double Toll",
		cold.size() == 1 and cold[0].absorbed == 9 and warm.map(func(hit): return hit.kind) == ["strip_block", "damage"]
		and warm[0].absorbed == 7 and warm[1].amount == 2 and _play(rules, charge, "mothDarningLunge", 0)
		and charge.enemies[0].hp == 106 and rules.view(charge).enemies[0].intent.kind == "recover")
	var poisoned: Dictionary = rules.start(_rhythm_options(["mothDustfall", "mothDustfall",
		{"card": "mothWidowcut", "upgraded": true}], "corroded"))
	_play(rules, poisoned, "mothDustfall", 0)
	_play(rules, poisoned, "mothDustfall", 0)
	poisoned.player.status.strength = 1
	poisoned.enemies[0].status.vulnerable = 1
	poisoned.enemies[0].block = 5
	var forecast: Array = rules.preview(poisoned, _hand(rules, poisoned, "mothWidowcut"), 0)
	_check("Widowcut+ caps Poison on its second hit before normal damage modifiers",
		forecast.map(func(hit): return hit.amount) == [8, 15] and _play(rules, poisoned, "mothWidowcut", 0)
		and poisoned.enemies[0].hp == 15 and poisoned.enemies[0].status.poison == 8)
	var malformed := Content.cards(OLD)
	malformed.mothSporeRelay.effects[-1].effects[0].amount = 0
	_check("Poison copy requires a positive cap", not Rules.new(malformed).validation_error.is_empty())
	malformed = Content.cards(OLD)
	malformed.mothSilkenRhythm.type = "skill"
	_check("Follow guard requires a Power", not Rules.new(malformed).validation_error.is_empty())

func _thread_fight(rules: RefCounted, deck: Array, encounter := "corroded") -> Dictionary:
	var fight: Dictionary = rules.start({"seed": 42, "encounter": encounter, "character": Characters.MOTHBINDER, "deck": deck, "relics": []})
	fight.energy = 12
	return fight

func _verify_long_thread(rules: RefCounted) -> void:
	var chain := _thread_fight(rules, ["mothNick", "mothScreen", "mothStitch", "mothLongStitch", "mothGatheredSilk"], "sexton")
	var foe: Dictionary = chain.enemies[0]
	foe.block = 0
	_check("no card has Followed at the start of a turn", rules.view(chain).follows == 0)
	_play(rules, chain, "mothNick", 0)
	_play(rules, chain, "mothScreen")
	_play(rules, chain, "mothStitch", 0)
	_check("each card that Follows counts once", rules.view(chain).follows == 2 and chain.player.block == 9)
	var before: int = foe.hp
	_check("Long Stitch previews and deals 3 more for each Follow",
		rules.preview(chain, _hand(rules, chain, "mothLongStitch"), 0)[0].amount == 13
		and _play(rules, chain, "mothLongStitch", 0) and foe.hp == before - 13)
	_play(rules, chain, "mothGatheredSilk")
	_check("Gathered Silk gives 3 more Block for each Follow", chain.player.block == 9 + 13 and rules.view(chain).follows == 2)
	rules.dispatch(chain, {"type": "end"})
	_check("the Follow count resets each turn", rules.view(chain).follows == 0)

	var loose := _thread_fight(rules, ["mothLooseThread", "mothLooseThread", "mothHungryBrood"], "sexton")
	foe = loose.enemies[0]
	foe.block = 0
	before = foe.hp
	_play(rules, loose, "mothLooseThread", 0)
	_check("Loose Thread cannot Follow as the first card", foe.hp == before - 5 and loose.follows == 0)
	_play(rules, loose, "mothHungryBrood")
	_play(rules, loose, "mothLooseThread", 0)
	_check("Loose Thread Follows a Power", foe.hp == before - 15 and loose.follows == 1)

	var hatch := _thread_fight(rules, ["mothHatching", "mothHatching"], "sexton")
	foe = hatch.enemies[0]
	foe.block = 6
	foe.status.poison = 5
	hatch.player.status.strength = 2
	before = foe.hp
	_play(rules, hatch, "mothHatching", 0)
	_check("Hatching removes 5 Poison for 15 damage, with Strength only on its first hit and Block absorbing",
		foe.status.poison == 0 and foe.block == 0 and before + 6 - foe.hp == 8 + 15)
	before = foe.hp
	_play(rules, hatch, "mothHatching", 0)
	_check("Hatching without Poison only hits", before - foe.hp == 8
		and hatch.events.filter(func(event): return event.kind == "burst_poison").size() == 1)

	var wings := _thread_fight(rules, ["mothSwarm"])
	_play(rules, wings, "mothSwarm")
	_check("Shake the Wings gives 5 Block and two Dust Motes", wings.player.block == 5
		and wings.piles.hand.map(func(item): return item.card) == ["mothMote", "mothMote"])
	_play(rules, wings, "mothMote", 0)
	_check("a Dust Mote costs nothing, blocks 2, poisons 1 and Exhausts", wings.energy == 11 and wings.player.block == 7
		and wings.enemies[0].status.poison == 1 and wings.piles.exhaust.size() == 1 and wings.lastCardType == "skill")

	var count := _thread_fight(rules, ["mothWeaversCount", "mothScreen", "mothStitch", "mothNick", "mothStitch"], "sexton")
	count.piles.draw.append_array([{"card": "mothGuard", "upgraded": false, "uid": 901}, {"card": "mothGuard", "upgraded": false, "uid": 902}])
	for id in ["mothWeaversCount", "mothNick", "mothScreen"]:
		_play(rules, count, id, 0)
	_check("Weaver's Count waits for the second Follow", count.follows == 1 and count.energy == 9
		and rules.view(count).thread_rewards == [2])
	_play(rules, count, "mothStitch", 0)
	_check("the second Follow returns 1 Energy and draws 1 card", count.follows == 2 and count.energy == 9
		and count.piles.hand.size() == 2 and not rules.view(count).has("thread_rewards"))
	_play(rules, count, "mothGuard")
	_play(rules, count, "mothStitch", 0)
	_check("a third Follow pays nothing more", count.follows == 3 and count.energy == 7 and count.piles.hand.is_empty())

	var unspool := _thread_fight(rules, ["mothUnspool"], "sexton")
	unspool.enemies[0].block = 0
	unspool.follows = 6
	before = unspool.enemies[0].hp
	_play(rules, unspool, "mothUnspool", 0)
	_check("Unspool hits once plus once for each Follow, up to five hits", unspool.enemies[0].hp == before - 30 and unspool.energy == 11)

	for case in [[0, 6], [2, 18]]:
		var partial := _thread_fight(rules, ["mothUnspool"], "sexton")
		partial.enemies[0].block = 0
		partial.follows = case[0]
		before = partial.enemies[0].hp
		_play(rules, partial, "mothUnspool", 0)
		_check("Unspool deals %d after %d Follows" % [case[1], case[0]], partial.enemies[0].hp == before - case[1])
	var shelled := _thread_fight(rules, ["mothHatching"], Campaign.REEF_SHELLBACKS)
	var turtle: Dictionary = shelled.enemies[0]
	turtle.block = 0
	turtle.status.poison = 8
	before = turtle.hp
	_play(rules, shelled, "mothHatching", 0)
	_check("a Shell limits the burst as it limits any hit", turtle.status.poison == 0 and before - turtle.hp == 2 * mini(5, turtle.shell))
	var guard := _thread_fight(rules, ["mothHatching"], "carillon_trial")
	for _step in range(6):
		if rules.view(guard).enemies[0].intent.kind == "charged_attack":
			break
		guard.player.block = 99
		rules.dispatch(guard, {"type": "end"})
	guard.enemies[0].block = 10
	guard.enemies[0].status.poison = 8
	_play(rules, guard, "mothHatching", 0)
	_check("the burst can break a charged guard", rules.view(guard).enemies[0].intent.kind == "recover")
	var packed := _thread_fight(rules, ["mothSwarm"])
	for index in range(9):
		packed.piles.hand.append({"card": "mothGuard", "upgraded": false, "uid": 800 + index})
	_play(rules, packed, "mothSwarm")
	_check("Motes that do not fit in hand go to the discard pile", packed.piles.hand.size() == 10
		and packed.piles.discard.filter(func(item): return item.card == "mothMote").size() == 1)

	var brood := _thread_fight(rules, ["mothHungryBrood", {"card": "mothHungryBrood", "upgraded": true}], "rookery")
	_play(rules, brood, "mothHungryBrood")
	_play(rules, brood, "mothHungryBrood")
	_check("Hungry Brood does nothing when played", brood.enemies.all(func(enemy): return enemy.status.poison == 0))
	brood.player.block = 99
	rules.dispatch(brood, {"type": "end"})
	_check("two Hungry Broods add their Poison to every enemy next turn", brood.enemies.all(func(enemy): return enemy.status.poison == 4))

	for bad in [["mothLongStitch", {"kind": "attack_thread", "amount": 5, "bonus": 0}], ["mothUnspool", {"kind": "attack_thread_hits", "amount": 5}],
			["mothHatching", {"kind": "burst_poison", "amount": 0}], ["mothGatheredSilk", {"kind": "turn_poison", "amount": 2}],
			["mothLooseThread", {"kind": "follow", "after": "power", "effects": [{"kind": "draw", "amount": 1}]}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s is rejected" % bad[1].kind, not Rules.new(definitions).validation_error.is_empty())
	_check("a deck cannot contain Dust Motes", not rules.setup_error({"seed": 1, "encounter": "corroded",
		"character": Characters.MOTHBINDER, "deck": ["mothMote"]}).is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.COLDFIRE_REWARDS_VERSION, Characters.MOTHBINDER)
	var current := Run.new(42, [], 3, 0, Characters.LONG_THREAD_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v93 adds exactly eight Mothbinder offers and never a Dust Mote", added.size() == 8 and "mothMote" not in added
		and added.all(func(id): return id in Content.deck_presets().longthread)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.STARREADER]:
		_check("v93 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.COLDFIRE_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.LONG_THREAD_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().longthread, 3, 0, Characters.LONG_THREAD_REWARDS_VERSION, Characters.MOTHBINDER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.COLDFIRE_REWARDS_VERSION
	_check("v92 rejects a version 93 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v93 campaign fight restores exactly", restored.ok and restored.combat == combat)

func _verify_duskveil(rules: RefCounted) -> void:
	var cut := _thread_fight(rules, ["mothMuffledStep", "mothMuffledStep", "mothDuskCut", "mothLampSnuffer", "mothLampSnuffer"])
	var foe: Dictionary = cut.enemies[0]
	var start: int = foe.hp
	_play(rules, cut, "mothMuffledStep")
	_play(rules, cut, "mothLampSnuffer", 0)
	_check("Dimmed cards give only their base effect with no Weak enemy", cut.player.block == 8 and foe.hp == start - 7
		and cut.events.all(func(event): return event.kind != "dimmed"))
	_play(rules, cut, "mothDuskCut", 0)
	_check("Dusk Cut hits for 6 and applies 1 Weak", foe.hp == start - 13 and foe.status.weak == 1)
	_check("Lamp Snuffer previews both hits when Dimmed",
		rules.preview(cut, _hand(rules, cut, "mothLampSnuffer"), 0).map(func(hit): return hit.amount) == [7, 4])
	_play(rules, cut, "mothLampSnuffer", 0)
	_play(rules, cut, "mothMuffledStep")
	_check("Dimmed adds 4 damage and 3 Block", foe.hp == start - 24 and cut.player.block == 19)

	var pair := _thread_fight(rules, ["mothSmotheringDust", "mothFlicker", "mothNick", "mothNick", "mothNick"], "rookery")
	pair.piles.draw = pair.piles.hand.filter(func(item): return item.card == "mothNick")
	pair.piles.hand = pair.piles.hand.filter(func(item): return item.card != "mothNick")
	pair.enemies[0].hp = 0
	pair.enemies[0].status.weak = 2
	_check("a fallen enemy's Weak does not count", not Rules.any_weak(pair.enemies))
	pair.enemies[0].hp = 22
	pair.enemies[0].status.weak = 0
	_play(rules, pair, "mothSmotheringDust")
	_check("Smothering Dust gives 4 Block, and 1 Weak and 2 Poison to every enemy", pair.player.block == 4
		and pair.enemies.all(func(enemy): return enemy.status.weak == 1 and enemy.status.poison == 2))
	_play(rules, pair, "mothFlicker")
	_check("Flicker draws 2 when Dimmed and Exhausts", pair.player.block == 8 and pair.piles.hand.size() == 2 and pair.piles.exhaust.size() == 1)

	var cloak := _thread_fight(rules, ["mothDustCloak", {"card": "mothDustCloak", "upgraded": true}, "mothDuskCut", "mothDuskCut", "mothNick"])
	cloak.enemies[0].hp = 200
	_play(rules, cloak, "mothDustCloak")
	_play(rules, cloak, "mothDustCloak")
	var worn: int = cloak.player.block
	_check("the view sums both Dust Cloaks", worn == 9 and rules.view(cloak).weak_guard == 10)
	_play(rules, cloak, "mothNick", 0)
	_check("an attack without Weak does not trigger Dust Cloak", cloak.player.block == worn)
	_play(rules, cloak, "mothDuskCut", 0)
	_check("the first Weak each turn triggers every copy", cloak.player.block == worn + 10 and not rules.view(cloak).has("weak_guard"))
	_play(rules, cloak, "mothDuskCut", 0)
	_check("a second Weak the same turn gives nothing", cloak.player.block == worn + 10)
	cloak.player.hp = 60
	rules.dispatch(cloak, {"type": "end"})
	_check("Dust Cloak is ready again next turn", rules.view(cloak).weak_guard == 10)
	var mirror := _thread_fight(rules, ["mothDustCloak", "mothNick"])
	_play(rules, mirror, "mothDustCloak")
	mirror.events.append({"kind": "status", "actor": mirror.player.name, "key": "weak", "amount": 1})
	_check("Weak on you does not count as weakening an enemy", not rules._play_weakened_enemy(mirror, 0))

	var nested := _thread_fight(rules, ["mothDustCloak", "mothNick", "mothGossamerGuard"])
	nested.enemies[0].hp = 99
	_play(rules, nested, "mothDustCloak")
	_play(rules, nested, "mothNick", 0)
	_play(rules, nested, "mothGossamerGuard")
	_check("Weak from a Follow bonus triggers Dust Cloak", nested.player.block == 4 + 7 + 4)
	var finish := _thread_fight(rules, ["mothDustCloak", "mothDuskCut"], "rookery")
	_play(rules, finish, "mothDustCloak")
	finish.enemies[0].hp = 3
	_play(rules, finish, "mothDuskCut", 0)
	_check("a killing Dusk Cut applies no Weak and keeps Dust Cloak ready", finish.player.block == 4 and rules.view(finish).weak_guard == 4)
	var damp: Dictionary = rules.start({"seed": 42, "encounter": Campaign.KILN_COLOSSUS, "character": Characters.MOTHBINDER,
		"deck": ["mothDustCloak", "mothDrainLamp"], "relics": ["dampingCloth"]})
	damp.energy = 12
	_play(rules, damp, "mothDustCloak")
	damp.enemies[0].block = 0
	damp.enemies[0].hp = floori(damp.enemies[0].maxHp / 2.0) + 1
	_play(rules, damp, "mothDrainLamp", 0)
	_check("Weak from a relic during a card leaves Dust Cloak ready", damp.enemies[0].status.weak == 2 and damp.player.block == 16
		and rules.view(damp).weak_guard == 4)

	var shell := _thread_fight(rules, ["mothDrainLamp"])
	shell.enemies[0]["shell"] = 5
	_play(rules, shell, "mothDrainLamp", 0)
	_check("a Shell limits Drain the Lamp's Block too", shell.enemies[0].hp == 33 and shell.player.block == 5)
	var drain := _thread_fight(rules, ["mothDrainLamp", "mothDrainLamp"])
	drain.enemies[0].block = 5
	_play(rules, drain, "mothDrainLamp", 0)
	_check("Drain the Lamp turns only lost HP into Block", drain.enemies[0].hp == 38 - 7 and drain.player.block == 7)
	drain.enemies[0].hp = 4
	_play(rules, drain, "mothDrainLamp", 0)
	_check("Drain the Lamp counts no overkill", drain.enemies[0].hp == 0 and drain.player.block == 11)

	for case in [["mothDuskCut", 29, 1, 0], ["mothMuffledStep", 38, 0, 10], ["mothLampSnuffer", 29, 0, 0], ["mothSmotheringDust", 38, 1, 5],
			["mothDustCloak", 38, 0, 5], ["mothFlicker", 38, 0, 7], ["mothEclipseWings", 38, 3, 16], ["mothDrainLamp", 22, 0, 16]]:
		var better := _thread_fight(rules, [{"card": case[0], "upgraded": true}])
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.enemies[0].status.weak == case[2] and better.player.block == case[3])
	var eclipse := _thread_fight(rules, ["mothEclipseWings"], "rookery")
	_play(rules, eclipse, "mothEclipseWings")
	_check("Eclipse Wings gives 12 Block and 2 Weak to every enemy", eclipse.player.block == 12
		and eclipse.enemies.all(func(enemy): return enemy.status.weak == 2))

	for bad in [["mothLampSnuffer", {"kind": "dimmed", "effects": []}], ["mothDrainLamp", {"kind": "attack_drain", "amount": 0}],
			["mothDustCloak", {"kind": "weak_guard", "amount": 0}], ["mothDuskCut", {"kind": "weak_guard", "amount": 3}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.EMBERWORK_REWARDS_VERSION, Characters.MOTHBINDER)
	var current := Run.new(42, [], 3, 0, Characters.DUSKVEIL_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v97 adds exactly eight Mothbinder offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().duskveil)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.STARREADER]:
		_check("v97 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.EMBERWORK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.DUSKVEIL_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().duskveil, 3, 0, Characters.DUSKVEIL_REWARDS_VERSION, Characters.MOTHBINDER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.EMBERWORK_REWARDS_VERSION
	_check("v96 rejects a version 97 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v97 campaign fight with Dimmed restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "dimmed"))

func _verify_dustwing(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var cloud := _thread_fight(rules, ["mothPowderedNeedle", "mothDustShawl", "mothRisingCloud", "mothRisingCloud", "mothThickDust"])
	cloud.energy = 9
	cloud.enemies[0].hp = 99
	_play(rules, cloud, "mothPowderedNeedle", 0)
	_play(rules, cloud, "mothDustShawl")
	_check("Powdered Needle and Dust Shawl hit for 6, block 6 and make a Mote each", cloud.enemies[0].hp == 93 and cloud.player.block == 6
		and cloud.piles.hand.filter(func(item): return item.card == Rules.MOTE).size() == 2)
	_play(rules, cloud, "mothRisingCloud", 0)
	_check("Motes waiting in hand do not count", cloud.enemies[0].hp == 86 and rules.view(cloud).motes_played == 0)
	_play(rules, cloud, Rules.MOTE, 0)
	_play(rules, cloud, Rules.MOTE, 0)
	_check("the view counts Motes played, not other Exhausted cards", rules.view(cloud).motes_played == 2
		and Rules.motes_played([{"card": Rules.MOTE}, {"card": "mothFlicker"}]) == 1)
	_check("Rising Cloud previews 2 more damage per Mote",
		rules.preview(cloud, _hand(rules, cloud, "mothRisingCloud"), 0)[0].amount == 11)
	_play(rules, cloud, "mothRisingCloud", 0)
	_check("Rising Cloud deals 7 plus 4", cloud.enemies[0].hp == 75)
	var guarded: int = cloud.player.block
	cloud.player.status.dexterity = 2
	_play(rules, cloud, "mothThickDust")
	_check("Thick Dust gives 6 plus 4, with Dexterity once", cloud.player.block == guarded + 12)

	for case in [["mothRisingCloud", false, 17, 0], ["mothRisingCloud", true, 23, 0], ["mothThickDust", false, 0, 14], ["mothThickDust", true, 0, 18],
			["mothGreatFlight", false, 22, 0], ["mothGreatFlight", true, 29, 0]]:
		var full := _thread_fight(rules, [{"card": case[0], "upgraded": case[1]}])
		full.enemies[0].hp = 99
		for index in range(20):
			full.piles.exhaust.append({"uid": 900 + index, "card": Rules.MOTE, "upgraded": false})
		_check("%s%s stops at its limit" % [case[0], "+" if case[1] else ""], _play(rules, full, case[0], 0)
			and full.enemies[0].hp == 99 - case[2] and full.player.block == case[3])

	var flight := _thread_fight(rules, ["mothGreatFlight"], "rookery")
	var flock: Array = flight.enemies.map(func(enemy): return enemy.hp)
	flight.piles.exhaust.append({"uid": 900, "card": Rules.MOTE, "upgraded": false})
	_play(rules, flight, "mothGreatFlight")
	_check("Great Flight deals 10 plus 2 to every enemy", range(2).all(func(index): return flight.enemies[index].hp == flock[index] - 12))

	for upgraded in [false, true]:
		var beat := _thread_fight(rules, [{"card": "mothWingbeat", "upgraded": upgraded}])
		_play(rules, beat, "mothWingbeat")
		_check("Wingbeat%s makes free Motes and Exhausts" % ("+" if upgraded else ""), beat.piles.hand.size() == (3 if upgraded else 2)
			and beat.piles.exhaust.size() == 1 and rules.view(beat).motes_played == 0)

	var nursery := _thread_fight(rules, ["mothNursery", {"card": "mothNursery", "upgraded": true}])
	nursery.energy = 9
	nursery.player.block = 99
	_play(rules, nursery, "mothNursery")
	_play(rules, nursery, "mothNursery")
	_check("Moth Nursery makes 1 Mote when played, or 2 upgraded", nursery.piles.hand.size() == 3)
	nursery.piles.hand = []
	rules.dispatch(nursery, end)
	_check("each Moth Nursery makes 1 Mote every later turn", nursery.piles.hand.filter(func(item): return item.card == Rules.MOTE).size() == 2
		and nursery.events.filter(func(event): return event.kind == "turn_mote").size() == 2)

	var glitter := _thread_fight(rules, ["mothGlitteringDust", {"card": "mothGlitteringDust", "upgraded": true}, "mothNick"], "rookery")
	glitter.energy = 9
	glitter.player.status.strength = 4
	_play(rules, glitter, "mothGlitteringDust")
	_play(rules, glitter, "mothGlitteringDust")
	var before: Array = glitter.enemies.map(func(enemy): return enemy.hp)
	_check("the view lists both Glittering Dusts", rules.view(glitter).mote_blast == [3, 5])
	_play(rules, glitter, Rules.MOTE, 0)
	_check("every copy hits every enemy after a Mote, without Strength", range(2).all(func(index): return glitter.enemies[index].hp == before[index] - 8))
	_play(rules, glitter, "mothNick", 0)
	_check("other cards do not trigger Glittering Dust", glitter.enemies[1].hp == before[1] - 8)
	glitter.enemies[0].hp = 0
	glitter.enemies[1].hp = 3
	_play(rules, glitter, Rules.MOTE, 1)
	_check("Glittering Dust can win the fight, and later copies stay silent", glitter.result == "victory"
		and glitter.events.filter(func(event): return event.kind == "mote_blast").size() == 3)

	var strong := _thread_fight(rules, ["mothRisingCloud", "mothGreatFlight"])
	strong.energy = 9
	strong.enemies[0].hp = 99
	strong.piles.exhaust.append({"uid": 900, "card": Rules.MOTE, "upgraded": false})
	strong.player.status.strength = 1
	strong.enemies[0].status.vulnerable = 2
	var aim: Dictionary = _hand(rules, strong, "mothRisingCloud")
	_check("Rising Cloud needs a target and Great Flight does not", aim.target and not _hand(rules, strong, "mothGreatFlight").target
		and not rules.dispatch(strong, {"type": "play", "uid": aim.uid, "target": -1}).ok)
	_play(rules, strong, "mothRisingCloud", 0)
	_check("Strength and Vulnerable apply to Rising Cloud once", strong.enemies[0].hp == 99 - 15)
	_play(rules, strong, "mothGreatFlight")
	_check("Strength and Vulnerable apply to Great Flight once", strong.enemies[0].hp == 99 - 15 - 19)

	var twins := _thread_fight(rules, ["mothGlitteringDust", "mothGlitteringDust", "mothGlitteringDust"], Campaign.BELLOWS_TWINS)
	twins.energy = 9
	for enemy in twins.enemies:
		enemy.block = 0
	for _copy in range(3):
		_play(rules, twins, "mothGlitteringDust")
	var fires: Array = twins.enemies.map(func(enemy): return enemy.hp)
	var begun: int = twins.events.size()
	_play(rules, twins, Rules.MOTE, 0)
	_check("three copies all hit, and count as damage from you", range(twins.enemies.size()).all(func(index):
		return twins.enemies[index].hp == fires[index] - 9 and twins.enemies[index].struck))
	var order: Array = twins.events.slice(begun).map(func(event): return event.kind)
	_check("Glittering Dust hits after the Mote Exhausts", order.find("move") >= 0 and order.find("move") < order.find("mote_blast"))
	var braced := _thread_fight(rules, ["mothGlitteringDust"], "carillon")
	_play(rules, braced, "mothGlitteringDust")
	for _turn in range(6):
		if rules.view(braced).enemies[0].intent.kind == "charged_attack":
			break
		braced.player.block = 99
		rules.dispatch(braced, {"type": "end"})
	braced.enemies[0].block = 2
	var charged: bool = rules.view(braced).enemies[0].intent.kind == "charged_attack"
	_play(rules, braced, Rules.MOTE, 0)
	_check("Glittering Dust can break a charged attack's Block", charged and braced.enemies[0].block == 0
		and rules.view(braced).enemies[0].intent.kind != "charged_attack")
	var clumsy := _thread_fight(rules, ["mothThickDust"])
	clumsy.player.status.dexterity = -2
	_play(rules, clumsy, "mothThickDust")
	_check("lost Dexterity lowers Thick Dust", clumsy.player.block == 4)

	var husks := _thread_fight(rules, ["mothGlitteringDust"], Campaign.EMBER_HUSKS)
	_play(rules, husks, "mothGlitteringDust")
	husks.player.block = 0
	husks.player.hp = 3
	for enemy in husks.enemies:
		enemy.hp = 1
	rules._trigger_mote_blast(husks)
	_check("Glittering Dust stops when a burst defeats you", husks.player.hp == 0 and husks.enemies[-1].hp == 1)
	husks.player.hp = 60
	husks.enemies[-1].hp = 20
	husks.enemies[-1].block = 2
	rules._trigger_mote_blast(husks)
	_check("enemy Block reduces Glittering Dust", husks.enemies[-1].block == 0 and husks.enemies[-1].hp == 19)

	for case in [["mothPowderedNeedle", 29, 0, 1], ["mothDustShawl", 38, 9, 1], ["mothGlitteringDust", 38, 0, 1]]:
		var better := _thread_fight(rules, [{"card": case[0], "upgraded": true}])
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and better.piles.hand.size() == case[3])
	for bad in [["mothRisingCloud", {"kind": "attack_motes", "amount": 7, "bonus": 2}], ["mothGreatFlight", {"kind": "area_motes", "amount": 7, "bonus": 0, "limit": 4}],
			["mothThickDust", {"kind": "block_motes", "amount": 0, "bonus": 2, "limit": 8}], ["mothNursery", {"kind": "turn_mote", "amount": 0}],
			["mothGlitteringDust", {"kind": "mote_blast", "amount": 0}], ["mothDustShawl", {"kind": "mote_blast", "amount": 3}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.LEADWORK_REWARDS_VERSION, Characters.MOTHBINDER)
	var current := Run.new(42, [], 3, 0, Characters.DUSTWING_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v102 adds exactly eight Mothbinder offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().dustwing)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.STARREADER]:
		_check("v102 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.LEADWORK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.DUSTWING_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().dustwing, 3, 0, Characters.DUSTWING_REWARDS_VERSION, Characters.MOTHBINDER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.LEADWORK_REWARDS_VERSION
	_check("v101 rejects a version 102 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(60):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v102 campaign fight with Dust Motes restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "play" and event.card == "Dust Mote"))

func _rot_fight(rules: RefCounted, deck: Array, encounter := "corroded") -> Dictionary:
	var fight := _thread_fight(rules, deck, encounter)
	for enemy in fight.enemies:
		enemy.hp = 99
		enemy.block = 0
	return fight

func _verify_rotsilk(rules: RefCounted) -> void:
	var barb := _rot_fight(rules, ["mothBlightBarb", "mothBlightBarb"])
	var foe: Dictionary = barb.enemies[0]
	_play(rules, barb, "mothBlightBarb", 0)
	_check("Blight Barb hits for 5 and adds 2 Poison, not enough to Fester", foe.hp == 94 and foe.status.poison == 2
		and not barb.events.any(func(event): return event.kind == "fester"))
	_check("Blight Barb previews its Festering hit when its own Poison lifts the enemy to 3",
		rules.preview(barb, _hand(rules, barb, "mothBlightBarb"), 0).map(func(hit): return hit.amount) == [5, 4])
	_play(rules, barb, "mothBlightBarb", 0)
	_check("the Poison Blight Barb adds counts toward its own Festering hit", foe.hp == 85 and foe.status.poison == 4
		and barb.events.filter(func(event): return event.kind == "fester").size() == 1)

	var quilt := _rot_fight(rules, ["mothSporeQuilt", "mothSporeQuilt"])
	_play(rules, quilt, "mothSporeQuilt")
	quilt.enemies[0].status.poison = 3
	_play(rules, quilt, "mothSporeQuilt")
	_check("Spore Quilt blocks 6, or 10 once an enemy has 3 Poison", quilt.player.block == 16)

	var flock := _rot_fight(rules, ["mothSporeQuilt", "mothSporeQuilt", "mothBloomburst"], "rookery")
	flock.enemies[1].status.poison = 3
	_play(rules, flock, "mothSporeQuilt")
	_check("Festering counts Poison on any living enemy", flock.player.block == 10)
	flock.enemies[1].status.poison = 8
	_play(rules, flock, "mothBloomburst", 0)
	_check("Bloomburst hits its target for 24 when another enemy has 8 Poison", flock.enemies[0].hp == 75 and flock.enemies[1].hp == 99)
	flock.enemies[1].hp = 0
	flock.player.block = 0
	_play(rules, flock, "mothSporeQuilt")
	_check("Poison on a defeated enemy does not count", flock.player.block == 6 and Rules.most_poison(flock.enemies) == 0)

	var puff := _rot_fight(rules, ["mothPuffball", "mothPuffball"], "rookery")
	puff.piles.draw.append({"uid": 950, "card": "mothNick", "upgraded": false})
	_play(rules, puff, "mothPuffball")
	_check("Puffball Poisons every enemy for 1 and draws nothing below 4", puff.enemies.all(func(enemy): return enemy.status.poison == 1)
		and puff.piles.hand.size() == 1)
	puff.enemies[1].status.poison = 3
	_play(rules, puff, "mothPuffball")
	_check("Puffball draws 1 once an enemy reaches 4 Poison", puff.enemies[1].status.poison == 4
		and puff.piles.hand.size() == 1 and puff.piles.hand[0].card == "mothNick")

	var lure := _rot_fight(rules, ["mothRotLure", "mothRotLure"])
	_play(rules, lure, "mothRotLure", 0)
	_check("Rot Lure adds 4 Poison and gives no Energy below 6", lure.enemies[0].status.poison == 4 and lure.energy == 11)
	_play(rules, lure, "mothRotLure", 0)
	_check("Rot Lure refunds its Energy once an enemy has 6 Poison", lure.enemies[0].status.poison == 8 and lure.energy == 11)

	var shroud := _rot_fight(rules, ["mothMildewShroud", "mothMildewShroud"], "rookery")
	_play(rules, shroud, "mothMildewShroud")
	_check("Mildew Shroud blocks 8 and Weakens no one below 4 Poison", shroud.player.block == 8
		and shroud.enemies.all(func(enemy): return enemy.status.weak == 0))
	shroud.enemies[0].status.poison = 4
	_play(rules, shroud, "mothMildewShroud")
	_check("Mildew Shroud Weakens every enemy at 4 Poison", shroud.player.block == 16
		and shroud.enemies.all(func(enemy): return enemy.status.weak == 1))

	var creep := _rot_fight(rules, ["mothCreepingRot"], "rookery")
	creep.enemies[1].status.poison = 4
	_play(rules, creep, "mothCreepingRot")
	_check("Creeping Rot hits every enemy for 5 and spreads 2 Poison at 4", creep.enemies.all(func(enemy): return enemy.hp == 94)
		and creep.enemies[0].status.poison == 2 and creep.enemies[1].status.poison == 6)

	var deep := _rot_fight(rules, ["mothDeepRot", "mothDeepRot"])
	deep.piles.draw.append({"uid": 951, "card": "mothNick", "upgraded": false})
	_play(rules, deep, "mothDeepRot", 0)
	_check("Deep Rot adds 5 Poison, Exhausts, and does nothing more below 10", deep.enemies[0].status.poison == 5 and deep.energy == 11
		and deep.piles.exhaust.size() == 1 and deep.piles.hand.size() == 1)
	_play(rules, deep, "mothDeepRot", 0)
	_check("Deep Rot gives 2 Energy and draws 1 at 10 Poison", deep.enemies[0].status.poison == 10 and deep.energy == 12
		and deep.piles.hand.size() == 1 and deep.piles.hand[0].card == "mothNick")

	for case in [["mothBlightBarb", 92, 0, 2], ["mothSporeQuilt", 99, 8, 0], ["mothRotLure", 99, 0, 5], ["mothMildewShroud", 99, 11, 0],
			["mothCreepingRot", 92, 0, 0], ["mothBloomburst", 81, 0, 0], ["mothDeepRot", 99, 0, 7]]:
		var better := _rot_fight(rules, [{"card": case[0], "upgraded": true}])
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and better.enemies[0].status.poison == case[3])
	var hot := _rot_fight(rules, [{"card": "mothBlightBarb", "upgraded": true}])
	hot.enemies[0].status.poison = 1
	_play(rules, hot, "mothBlightBarb", 0)
	_check("Blight Barb+ hits 7 and 6 once its Poison reaches 3", hot.enemies[0].hp == 86 and hot.enemies[0].status.poison == 3)
	var lure_up := _rot_fight(rules, [{"card": "mothRotLure", "upgraded": true}, {"card": "mothRotLure", "upgraded": true}])
	_play(rules, lure_up, "mothRotLure", 0)
	var spent: int = lure_up.energy
	_play(rules, lure_up, "mothRotLure", 0)
	_check("Rot Lure+ adds 5 Poison and refunds only once 6 is reached", spent == 11 and lure_up.energy == 11 and lure_up.enemies[0].status.poison == 10)
	var deep_up := _rot_fight(rules, [{"card": "mothDeepRot", "upgraded": true}])
	deep_up.enemies[0].status.poison = 3
	deep_up.piles.draw.append({"uid": 952, "card": "mothNick", "upgraded": false})
	_play(rules, deep_up, "mothDeepRot", 0)
	_check("Deep Rot+ reaches 10 Poison from 3 and pays 2 Energy and a card", deep_up.energy == 13 and deep_up.piles.hand.size() == 1)
	var puff_up := _rot_fight(rules, [{"card": "mothPuffball", "upgraded": true}], "rookery")
	puff_up.enemies[0].status.poison = 2
	puff_up.piles.draw.append({"uid": 953, "card": "mothNick", "upgraded": false})
	_play(rules, puff_up, "mothPuffball")
	_check("Puffball+ Poisons every enemy for 2 and can reach 4 by itself", puff_up.enemies[0].status.poison == 4
		and puff_up.enemies[1].status.poison == 2 and puff_up.piles.hand.size() == 1)

	var aims := _rot_fight(rules, ["mothBlightBarb", "mothSporeQuilt", "mothMildewShroud", "mothPuffball", "mothRotLure"])
	_check("Blight Barb and Rot Lure need a target; Spore Quilt, Mildew Shroud and Puffball do not",
		_hand(rules, aims, "mothBlightBarb").target and _hand(rules, aims, "mothRotLure").target
		and not _hand(rules, aims, "mothSporeQuilt").target and not _hand(rules, aims, "mothMildewShroud").target
		and not _hand(rules, aims, "mothPuffball").target)
	for bad in [{"kind": "fester", "amount": 0, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "fester", "amount": 21, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "fester", "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "fester", "amount": 3, "effects": []},
			{"kind": "fester", "amount": 3, "effects": [{"kind": "fester", "amount": 3, "effects": [{"kind": "block", "amount": 1}]}]}]:
		var definitions := Content.cards(OLD)
		definitions.mothSporeQuilt.effects[1] = bad
		_check("malformed Festering is rejected: %s" % JSON.stringify(bad), not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.BRIMWORK_REWARDS_VERSION, Characters.MOTHBINDER)
	var current := Run.new(42, [], 3, 0, Characters.ROTSILK_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v107 adds exactly eight Mothbinder offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().rotsilk)
		and prior.initial_deck == current.initial_deck and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.STARREADER]:
		_check("v107 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.BRIMWORK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.ROTSILK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().rotsilk, 3, 0, Characters.ROTSILK_REWARDS_VERSION, Characters.MOTHBINDER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.BRIMWORK_REWARDS_VERSION
	_check("v106 rejects a version 107 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(80):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v107 campaign fight with Rotsilk cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "play" and event.card in ["Blight Barb", "Rot Lure", "Puffball", "Deep Rot"])
		and combat.events.any(func(event): return event.kind == "fester"))

func _drawn(rules: RefCounted, fight: Dictionary, count: int) -> void:
	fight.piles.draw = []
	for i in range(count):
		fight.piles.draw.append(rules._add_card(fight, "mothGuard"))

func _verify_eclosion(rules: RefCounted) -> void:
	var jab := _rot_fight(rules, ["mothGauzeJab", "mothGauzeJab"])
	var foe: Dictionary = jab.enemies[0]
	_check("Gauze Jab hits a sound enemy for 7 and makes no Dust Mote", _play(rules, jab, "mothGauzeJab", 0) and foe.hp == 92
		and jab.piles.hand.size() == 1)
	foe.status.weak = 1
	_check("Gauze Jab beside a Weak enemy hits for 7 and makes a Dust Mote", _play(rules, jab, "mothGauzeJab", 0) and foe.hp == 85
		and jab.piles.hand.size() == 1 and jab.piles.hand[0].card == "mothMote")

	var veil := _rot_fight(rules, ["mothAshVeil", "mothAshVeil"], "rookery")
	_check("Ash Veil with no Weak enemy blocks 6 and poisons none", _play(rules, veil, "mothAshVeil") and veil.player.block == 6
		and veil.enemies.all(func(enemy): return enemy.status.poison == 0))
	veil.enemies[1].status.weak = 1
	_check("Ash Veil beside a Weak enemy blocks 6 and gives every enemy 1 Poison", _play(rules, veil, "mothAshVeil")
		and veil.player.block == 12 and veil.enemies.all(func(enemy): return enemy.status.poison == 1))

	var shell := _rot_fight(rules, ["mothPupalShell", "mothPupalShell"])
	var energy: int = shell.energy
	shell.enemies[0].status.poison = 2
	_check("Pupal Shell costs nothing, makes a Dust Mote and no Block below 3 Poison", _play(rules, shell, "mothPupalShell")
		and shell.energy == energy and shell.player.block == 0 and shell.piles.hand.filter(func(item): return item.card == "mothMote").size() == 1)
	shell.enemies[0].status.poison = 3
	_check("Pupal Shell gains 5 Block once an enemy has 3 Poison", _play(rules, shell, "mothPupalShell") and shell.player.block == 5)

	var lash := _rot_fight(rules, ["mothWitherLash", "mothWitherLash", "mothGuard"], "rookery")
	_check("Wither Lash played first hits every enemy for 4 and weakens none", _play(rules, lash, "mothWitherLash")
		and lash.enemies.all(func(enemy): return enemy.hp == 95 and enemy.status.weak == 0))
	_play(rules, lash, "mothGuard")
	_check("Wither Lash after a skill hits every enemy for 4 and makes each 1 Weak", _play(rules, lash, "mothWitherLash")
		and lash.enemies.all(func(enemy): return enemy.hp == 91 and enemy.status.weak == 1))

	var molt := _rot_fight(rules, ["mothMolting", "mothMolting", "mothGuard"], "rookery")
	_drawn(rules, molt, 3)
	_check("Molting played first makes every enemy 1 Weak and draws nothing", _play(rules, molt, "mothMolting")
		and molt.enemies.all(func(enemy): return enemy.status.weak == 1) and molt.piles.hand.size() == 2 and molt.piles.draw.size() == 3)
	_play(rules, molt, "mothGuard")
	_check("Molting after a skill adds 1 Weak to every enemy and draws 2", _play(rules, molt, "mothMolting")
		and molt.enemies.all(func(enemy): return enemy.status.weak == 2) and molt.piles.hand.size() == 2)

	var imago := _rot_fight(rules, ["mothImago", "mothImago"])
	_check("Imago hits a sound enemy for 16 and adds no Poison", _play(rules, imago, "mothImago", 0) and imago.enemies[0].hp == 83
		and imago.enemies[0].status.poison == 0)
	imago.enemies[0].status.weak = 1
	_check("Imago beside a Weak enemy hits for 16 and adds 6 Poison", _play(rules, imago, "mothImago", 0) and imago.enemies[0].hp == 67
		and imago.enemies[0].status.poison == 6)
	var aside := _rot_fight(rules, ["mothImago"], "rookery")
	aside.enemies[1].status.weak = 1
	_check("Imago poisons its own target when another enemy is the Weak one", _play(rules, aside, "mothImago", 0)
		and aside.enemies[0].status.poison == 6 and aside.enemies[1].status.poison == 0)

	var final := _rot_fight(rules, ["mothFinalMolt", "mothFinalMolt"], "rookery")
	_drawn(rules, final, 3)
	var before: int = final.energy
	_check("Final Molt costs 1, gives every enemy 3 Poison, draws nothing with no Weak enemy and is not Exhausted",
		_play(rules, final, "mothFinalMolt") and final.energy == before - 1 and final.enemies.all(func(enemy): return enemy.status.poison == 3)
		and final.piles.hand.size() == 1 and final.piles.discard.any(func(item): return item.card == "mothFinalMolt"))
	final.enemies[0].status.weak = 1
	_check("Final Molt beside a Weak enemy draws 2", _play(rules, final, "mothFinalMolt") and final.piles.hand.size() == 2
		and final.enemies.all(func(enemy): return enemy.status.poison == 6))

	var better := _rot_fight(rules, [{"card": "mothGauzeJab", "upgraded": true}, {"card": "mothAshVeil", "upgraded": true},
		{"card": "mothPupalShell", "upgraded": true}, {"card": "mothImago", "upgraded": true}])
	better.enemies[0].status.poison = 3
	_play(rules, better, "mothGauzeJab", 0)
	_play(rules, better, "mothAshVeil")
	_play(rules, better, "mothPupalShell")
	_play(rules, better, "mothImago", 0)
	_check("upgraded Gauze Jab, Ash Veil, Pupal Shell and Imago give 10 damage, 8 Block, 7 Block and 20 damage",
		better.enemies[0].hp == 99 - 10 - 20 and better.player.block == 15)
	var wider := _rot_fight(rules, [{"card": "mothWitherLash", "upgraded": true}, {"card": "mothMolting", "upgraded": true},
		{"card": "mothFinalMolt", "upgraded": true}], "rookery")
	_drawn(rules, wider, 3)
	_play(rules, wider, "mothMolting")
	_play(rules, wider, "mothWitherLash")
	_play(rules, wider, "mothFinalMolt")
	_check("upgraded Molting, Wither Lash and Final Molt give 2 Weak, 6 damage with 1 Weak more, 4 Poison and 2 cards",
		wider.enemies.all(func(enemy): return enemy.status.weak == 3 and enemy.hp == 93 and enemy.status.poison == 4)
		and wider.piles.hand.size() == 2)
	var shroud := _rot_fight(rules, [{"card": "mothAshVeil", "upgraded": true}])
	shroud.enemies[0].status.weak = 1
	_check("Ash Veil+ gives 2 Poison beside a Weak enemy", _play(rules, shroud, "mothAshVeil") and shroud.enemies[0].status.poison == 2)
	var heavy := _rot_fight(rules, [{"card": "mothImago", "upgraded": true}])
	heavy.enemies[0].status.weak = 1
	_check("Imago+ adds 8 Poison beside a Weak enemy", _play(rules, heavy, "mothImago", 0) and heavy.enemies[0].status.poison == 8)

	var cards := Content.cards(OLD)
	_check("the Eclosion cards cost what they say", ["mothGauzeJab", "mothAshVeil", "mothPupalShell", "mothWitherLash", "mothMolting",
		"mothImago", "mothFinalMolt"].map(func(id): return cards[id].cost) == [1, 1, 0, 1, 1, 2, 1]
		and not cards.mothFinalMolt.get("exhaust", false))

	var prior := Run.new(42, [], 3, 0, Characters.RECASTING_REWARDS_VERSION, Characters.MOTHBINDER)
	var current := Run.new(42, [], 3, 0, Characters.ECLOSION_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v112 keeps the v110 Mothbinder pool", old_pool == Run.new(42, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION, Characters.MOTHBINDER)._reward_pool())
	_check("v113 adds exactly seven Mothbinder offers beside the same starter", old_pool.size() == 66 and added.size() == 7
		and added.all(func(id): return id in Content.deck_presets().eclosion) and prior.initial_deck == current.initial_deck)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.STARREADER]:
		_check("v113 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.RECASTING_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.ECLOSION_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().eclosion, 3, 0, Characters.ECLOSION_REWARDS_VERSION, Characters.MOTHBINDER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.RECASTING_REWARDS_VERSION
	_check("v112 rejects a version 113 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(80):
		if combat.result != null:
			break
		var played := false
		for card in era.view(combat).hand:
			if era.dispatch(combat, {"type": "play", "uid": card.uid, "target": 0}).ok:
				played = true
				break
		if not played:
			era.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, combat.commands))
	_check("a v113 campaign fight with Eclosion cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "play" and event.card in ["Gauze Jab", "Ash Veil", "Pupal Shell", "Wither Lash",
			"Molting", "Imago", "Final Molt"]))

func _verify_rhythm_campaign(run: RefCounted, rules: RefCounted) -> void:
	var prior := Run.new(42, [], 3, 0, Characters.KILN_RESERVE_REWARDS_VERSION, Characters.MOTHBINDER)
	var old_pool: Array = prior._reward_pool()
	var cards := Content.cards(OLD)
	var deck: Array = Content.deck_presets().silkenrhythm
	var added: Array = run._reward_pool().filter(func(id): return id not in old_pool)
	_check("v36 adds exactly six class cards and keeps the starter and neutral pool",
		old_pool.size() == 28 and added.size() == 6 and prior.initial_deck == run.initial_deck
		and added.all(func(id): return id in deck and cards[id].introduced_in == Characters.SILKEN_RHYTHM_REWARDS_VERSION)
		and prior._draftable_cards(Characters.NEUTRAL) == run._draftable_cards(Characters.NEUTRAL))
	var actual := Run.new(42, ["mothSilkenRhythm", "mothTack", "mothSporeRelay"], 3, 0, OLD, Characters.MOTHBINDER)
	var old_snapshot := Snapshot.take(actual)
	old_snapshot.version = Characters.KILN_RESERVE_REWARDS_VERSION
	_check("A v35 save rejects the v36 starting cards", not Snapshot.restore(old_snapshot).ok)
	actual.enter(actual.legal_rooms()[0])
	var state: Dictionary = rules.start(actual.combat_options())
	var played := _play(rules, state, "mothSilkenRhythm") and _play(rules, state, "mothTack", 0) \
		and _play(rules, state, "mothSporeRelay", 0)
	var restored := Snapshot.restore(Snapshot.take(actual, state.commands))
	_check("An active v36 save replays the spent Power and Poison events exactly",
		played and state.piles.powers[0].followGuardTurn == state.turn and restored.ok
		and restored.run.state == actual.state and restored.combat == state)

func _exercise_screen() -> void:
	var save_path := "user://test-mothbinder-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	# The opening hand below belongs to the eight-room acts of version 141.
	screen.run_version = 141
	screen.get_script().fixed_seed = "42"
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var index := Characters.IDS.find(Characters.MOTHBINDER)
	screen.character_picker.select(index)
	screen.character_picker.item_selected.emit(index)
	screen._show_deck()
	var shown := {}
	for holder in screen.browser.grid.get_children():
		shown[holder.get_child(0).heading.text] = holder
	# New runs use the Chrysalis deck (version 137).
	_check("deck viewer shows counts, duplicates and Chrysalis cards",
		"4 Attacks" in screen.browser.note.text and "6 Skills" in screen.browser.note.text and shown.has("Silk Guard")
		and shown["Silk Guard"].get_child_count() > 1 and shown["Silk Guard"].get_child(1).text == "×3"
		and shown.has("Spin") and "Silk" in shown["Spin"].get_child(0).tooltip_text)
	screen.browser.close()
	screen.run.state.erase("gifts")
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	var mounted: bool = battle != null and battle.stage.hero.name == "Mothbinder" and battle.chrysalis_label.visible
	_check("character picker loads the native rig, mantle and Chrysalis HUD", mounted
		and battle.stage.hero.has_node("Body/Mantle") and battle.chrysalis_label.text.begins_with("CHRYSALIS")
		and not battle.follow_label.visible)
	if mounted:
		var panel_width: float = battle.hero_panel.size.x
		var saved_slots: Array = battle.combat.chrysalis.slots.duplicate(true)
		for _slot in range(3):
			battle.combat.chrysalis.slots.append({"instance": {"card": "silkThread", "upgraded": false, "uid": 900 + _slot}, "age": 2})
		battle._render()
		await process_frame
		_check("a full Chrysalis shows without widening the hero panel",
			battle.chrysalis_label.text.count("Silk Thread (Heavy)") == 3 and battle.hero_panel.size.x == panel_width)
		battle.combat.chrysalis.slots = saved_slots
		battle._render()
		await process_frame
		var nick := _hand(battle.rules, battle.combat, "wingJab")
		_check("the opening hand has Wing Jab for the targeting check", not nick.is_empty())
		if not nick.is_empty():
			battle._on_card_pressed(nick.uid)
			var selected: Control
			for button in battle.hand_row.get_children():
				if button.get_meta("card_uid", -1) == nick.uid:
					selected = button
					break
			var forecast: String = battle.enemy_row.get_child(0).accessibility_name
			_check("selected card has a visible damage forecast with no overlapping tooltip",
				selected != null and selected.tooltip_text.is_empty() and "Your hit" in forecast and "6 HP" in forecast)
			battle._on_enemy_pressed(0)
		var guard := _hand(battle.rules, battle.combat, "silkGuard")
		if guard.is_empty():
			guard = _hand(battle.rules, battle.combat, "spin")
		battle._toggle_wrap()
		battle._on_card_pressed(guard.uid)
		var expected: Dictionary = battle.combat.duplicate(true)
		_check("a wrapped card shows in the Chrysalis HUD", battle.chrysalis_label.text.contains("(wrapped)")
			and battle.combat.chrysalis.slots.size() == 1 and not battle.wrapping)
		screen.queue_free()
		await process_frame
		screen = ActScene.instantiate()
		screen.save_path = save_path
		screen.ledger_path = ""
		root.add_child(screen)
		await process_frame
		battle = screen.battle
		var resumed: bool = battle != null and battle.combat == expected and battle.stage.hero.name == "Mothbinder"
		_check("a current autosave resumes the exact fight, rig and Chrysalis HUD", resumed
			and battle.chrysalis_label.text.contains("(wrapped)"))
		if resumed:
			for _turn in range(18):
				if battle.combat.result != null:
					break
				battle._end_turn()
			await create_timer(0.9).timeout
			_check("defeat reaches the Mothbinder death pose", battle.combat.result == "defeat"
				and battle.stage.home[battle.stage.hero].dead)
	screen.queue_free()
	Save.remove(save_path)

func _play_from_screen(battle: Control, id: String) -> void:
	var card := _hand(battle.rules, battle.combat, id)
	if not card.is_empty():
		battle._on_card_pressed(card.uid)
