extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Save = preload("res://scripts/run_save.gd")
const ActScene = preload("res://scenes/act_screen.tscn")

const EXPECTED_CHECKS := 250
# The cards as they were before the Wax and Burn rework; test_star_chart.gd checks the new ones.
const OLD := Characters.STAR_CHART_VERSION - 1

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, encounter := "corroded") -> Dictionary:
	return {"seed": 42, "character": Characters.STARREADER, "encounter": encounter,
		"deck": deck, "relics": ["dawnCompass"]}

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
	# The Orrery cards (version 136) are checked in test_orrery.gd; this file keeps the older Starreader pool.
	var owned := cards.keys().filter(func(id): return cards[id].get("character") == Characters.STARREADER and cards[id].get("introduced_in", 0) < Characters.STAR_ORRERY_VERSION)
	_check("Starreader registers seventy-five cards with upgrades and a ten-card starter", rules.validation_error.is_empty()
		and owned.size() == 75 and owned.all(func(id): return cards[id].has("upgrade"))
		and Content.starting_deck(Characters.STARREADER).size() == 10)
	var options := _options(["starRise", "starShelter", "starStrike"])
	var battle := rules.start(options)
	var needle := _hand(rules, battle, "starRise")
	var initial := battle.duplicate(true)
	var forecast := rules.preview(battle, needle, 0)
	_check("Dawn Needle previews only the immediate hit and does not set an Omen", battle == initial
		and forecast.size() == 1 and forecast[0].amount == 5 and battle.omens.is_empty())
	_check("a rejected target neither sets an Omen nor spends Dawn Compass",
		not rules.dispatch(battle, {"type": "play", "uid": needle.uid, "target": 9}).ok and battle == initial)
	_check("the first Omen preserves its target and refunds one Energy after the play",
		_play(rules, battle, "starRise", 0) and battle.enemies[0].hp == 33 and battle.player.hp == 61
		and battle.omens.size() == 1 and battle.omens[0].target == 0
		and battle.energy == 3 and battle.relicUsed.dawnCompass)
	_check("a second Omen is queued behind the first and gives no extra refund",
		_play(rules, battle, "starShelter") and battle.player.block == 4 and battle.omens[1].target == -1
		and battle.omens.size() == 2 and battle.energy == 2)
	var before_turn: int = battle.events.size()
	rules.dispatch(battle, {"type": "end"})
	var turn_events: Array = battle.events.slice(before_turn)
	var releases := turn_events.filter(func(event): return event.kind == "omen_resolve")
	_check("Omens resolve in order after enemy damage, Block reset and normal Energy",
		battle.player.hp == 57 and battle.player.block == 6 and battle.enemies[0].hp == 27
		and battle.energy == 3 and battle.turn == 2 and battle.omens.is_empty()
		and releases.map(func(event): return event.target) == [0, -1] and not releases[0].unsealed)
	_check("the whole Omen sequence replays exactly", rules.replay(options, battle.commands) == battle)

	var group := rules.start(_options(["starRing", "starStrike", "starWard"], "rookery"))
	_check("Ringfall deals three to both enemies and queues an untargeted Omen",
		_play(rules, group, "starRing") and group.enemies[0].hp == 19 and group.enemies[1].hp == 24
		and group.omens.size() == 1 and group.omens[0].target == -1 and group.energy == 3)
	rules.dispatch(group, {"type": "end"})
	_check("Ringfall deals five more to both living enemies at dawn", group.turn == 2
		and group.enemies[0].hp == 14 and group.enemies[1].hp == 19 and group.omens.is_empty())

	var cross := rules.start(_options(["starRise", "starShelter", "starShatter"], "rookery"))
	_play(rules, cross, "starRise", 1)
	_play(rules, cross, "starShelter")
	var cross_before := cross.duplicate(true)
	var unseal := rules.preview(cross, _hand(rules, cross, "starShatter"), 0)
	_check("Unseal uses the saved target even when the card targets a different enemy", cross == cross_before
		and unseal.map(func(hit): return hit.target) == [0, 1] and unseal[0].amount == 5 and unseal[1].amount == 6)
	_check("Unseal consumes only the oldest Omen",
		_play(rules, cross, "starShatter", 0) and cross.enemies[0].hp == 17
		and cross.enemies[1].hp == 16 and cross.omens.size() == 1 and cross.omens[0].target == -1)
	var fighter := rules.start(_options(["starRise", "starShatter",
		{"card": "starStrike", "upgraded": true}, {"card": "starStrike", "upgraded": true}], "rookery"))
	_play(rules, fighter, "starRise", 0)
	_play(rules, fighter, "starStrike", 0)
	_play(rules, fighter, "starStrike", 0)
	_check("Unsealing a defeated target does not transfer its Omen",
		_play(rules, fighter, "starShatter", 1) and fighter.enemies[0].hp == 0
		and fighter.enemies[1].hp == 22 and fighter.omens.is_empty())

	var brace := rules.start(_options(["starEclipse", "starShelter"], "carillon_trial"))
	_play(rules, brace, "starEclipse", 0)
	_play(rules, brace, "starShelter")
	rules.dispatch(brace, {"type": "end"})
	_check("Eclipse Hook removes the new fourteen-Block guard before any cards are played on turn two",
		brace.enemies[0].hp == 106 and brace.enemies[0].block == 0 and brace.player.block == 6
		and rules.view(brace).enemies[0].intent.kind == "recover")
	rules.dispatch(brace, {"type": "end"})
	_check("the prepared interruption cancels both hits of Double Toll", brace.player.hp == 61)
	var silence := rules.start(_options(["starTideClock"], "hollow_crown").merged({"reserveSiphonEnergy": true}, true))
	_play(rules, silence, "starTideClock")
	rules.dispatch(silence, {"type": "end"})
	_check("Tide Clock adds Energy after the Hollow Crown's Siphon result", silence.turn == 2 and silence.energy == 3)
	_verify_meridian(rules)
	_verify_rechart(rules)
	_verify_skyturn_attacks(rules)
	_verify_wait_or_unseal(rules)
	_verify_vigil_stacking(rules)
	_verify_queued_guard_and_sweep(rules)

	var invalid := cards.duplicate(true)
	invalid.starRise.effects[-1].effects.append({"kind": "unseal", "amount": 1})
	_check("Omens reject nested Unseal and cannot be played by other characters",
		not Rules.new(invalid).validation_error.is_empty()
		and not rules.setup_error(options.merged({"character": Characters.GLASSWRIGHT}, true)).is_empty())
	invalid = cards.duplicate(true)
	invalid.starRechart.effects[-1].amount = 2
	_check("Rechart rejects a malformed amount", not Rules.new(invalid).validation_error.is_empty())
	# The last version before the Orrery, whose new runs still start with the Omen cards.
	var run := Run.new(42, [], 3, 0, Characters.STAR_ORRERY_VERSION - 1, Characters.STARREADER)
	var previous := Run.new(42, [], 3, 0, Characters.MOTHBINDER_REWARDS_VERSION, Characters.STARREADER)
	var ringfall := Run.new(42, [], 3, 0, Run.RINGFALL_STARTER_VERSION, Characters.STARREADER)
	var original := Run.new(42, [], 3, 0, Characters.STARREADER_VERSION, Characters.STARREADER)
	var restored := Snapshot.restore(Snapshot.take(original))
	_check("Ringfall replaces exactly the fourth Star Cut for new campaigns and the lab starter",
		run.initial_deck == Content.starting_deck(Characters.STARREADER)
		and original.initial_deck[3] == "starStrike" and run.initial_deck[3] == "starRing"
		and original.initial_deck.slice(0, 3) == run.initial_deck.slice(0, 3)
		and original.initial_deck.slice(4) == run.initial_deck.slice(4)
		and restored.ok and restored.run.state == original.state)
	_check("Starreader campaign registers starter relic, HP and character-only rewards",
		run.state.relics == ["dawnCompass"] and run.state.hp == Characters.starting_max_hp(Characters.STARREADER, run.state.version)
		and run._reward_pool().size() == 73 and previous._reward_pool().size() == 20
		and run._reward_pool().all(func(id): return id in owned)
		and not Run.new(42)._available_relics().has("dawnCompass"))
	var ringfall_pool: Array = ringfall._reward_pool()
	var added := previous._reward_pool().filter(func(id): return id not in ringfall_pool)
	var bellkeeper_pool := Run.new(42)._reward_pool()
	_check("Meridian rewards extend only the v14 Starreader pool without changing the starter",
		run.initial_deck == ringfall.initial_deck and ringfall._reward_pool() == original._reward_pool()
		and added == ["starCrownward", "starHour", "starMeridian", "starVesper"]
		and added.all(func(id): return id not in bellkeeper_pool))
	var previous_pool: Array = previous._reward_pool()
	var skyturn: Array = Content.deck_presets().skyturn
	var skyturn_run := Run.new(42, [], 3, 0, Characters.STARREADER_REWARDS_VERSION, Characters.STARREADER)
	var expansion := skyturn_run._reward_pool().filter(func(id): return id not in previous_pool)
	_check("Skyturn includes the eight new v27 rewards and keeps the existing ten-card starter",
		expansion.size() == 8 and previous.initial_deck == run.initial_deck
		and expansion.all(func(id): return id in skyturn and cards[id].introduced_in == Characters.STARREADER_REWARDS_VERSION))
	var current_save := Snapshot.take(Run.new(42, ["starRechart"], 3, 0, Run.VERSION, Characters.STARREADER))
	_check("v27 can store a run built with Rechart", Snapshot.restore(current_save).ok)
	current_save.version = Characters.MOTHBINDER_REWARDS_VERSION
	_check("v26 rejects the new card in a starting snapshot", not Snapshot.restore(current_save).ok)
	var unsupported := Snapshot.take(run)
	unsupported.version = Run.TIDEWORKS_STARTER_VERSION
	_check("pre-Starreader journals reject the new character", not Snapshot.restore(unsupported).ok)
	_verify_vigil_campaign(Run.new(42, [], 3, 0, Characters.ASTRAL_VIGIL_REWARDS_VERSION, Characters.STARREADER), rules)
	_verify_open_sky(rules)
	_verify_kept_stars(rules)
	_verify_long_night(rules)
	_verify_alignment(rules)
	_verify_lodestar(rules)
	await _exercise_screen()
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every Starreader check ran", checks == EXPECTED_CHECKS - 1)
	print("Starreader checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _verify_meridian(rules: RefCounted) -> void:
	var options := _options(["starCrownward", "starHour", "starMeridian", "starVesper"], "hollow_crown")
	options["reserveSiphonEnergy"] = true
	var combat: Dictionary = rules.start(options)
	var retained_uid: int = _hand(rules, combat, "starHour").uid
	_check("Crownward grants six Block and True Meridian grants one Strength while leaving one Energy in reserve",
		_play(rules, combat, "starCrownward") and _play(rules, combat, "starMeridian")
		and combat.energy == 1 and combat.player.block == 9 and combat.player.status.strength == 1)
	rules.dispatch(combat, {"type": "end"})
	_check("reserved Siphon and Crownward leave three Energy, and the Meridian Omen adds two Strength",
		combat.turn == 2 and combat.energy == 3 and combat.player.block == 0 and combat.player.status.strength == 3
		and combat.omens.is_empty() and _hand(rules, combat, "starHour").get("uid") == retained_uid)
	_check("Vesper Edge can be Unsealed to weaken the Crown's current attack, then Hold the Hour exhausts",
		_play(rules, combat, "starVesper", 0) and _play(rules, combat, "starHour")
		and combat.enemies[0].hp == 142 and rules.view(combat).enemies[0].intent.amount == 12
		and combat.player.block == 9 and combat.energy == 2 and combat.omens.is_empty()
		and combat.piles.exhaust.size() == 1 and combat.piles.exhaust[0].uid == retained_uid
		and rules.replay(options, combat.commands) == combat)
	var upgrades: Array = options.deck.map(func(id): return {"card": id, "upgraded": true})
	var upgraded: Dictionary = rules.start(options.merged({"deck": upgrades}, true))
	_check("upgraded Meridian cards improve current Block, Strength at dawn and the Vesper defense",
		_play(rules, upgraded, "starCrownward") and upgraded.player.block == 8
		and _play(rules, upgraded, "starMeridian") and upgraded.player.block == 13
		and rules.dispatch(upgraded, {"type": "end"}).ok and upgraded.player.status.strength == 4
		and _play(rules, upgraded, "starVesper", 0) and _play(rules, upgraded, "starHour")
		and upgraded.enemies[0].hp == 139 and upgraded.player.block == 13)
	var rookery: Dictionary = rules.start(_options(["starVesper",
		{"card": "starStrike", "upgraded": true}, {"card": "starStrike", "upgraded": true}], "rookery"))
	_check("Vesper grants its Block even when its Weak target was defeated",
		_play(rules, rookery, "starVesper", 0) and _play(rules, rookery, "starStrike", 0)
		and _play(rules, rookery, "starStrike", 0) and rules.dispatch(rookery, {"type": "end"}).ok
		and rookery.enemies[0].hp == 0 and rookery.enemies[1].status.weak == 0 and rookery.player.block == 5)

func _verify_rechart(rules: RefCounted) -> void:
	var options := _options(["starRise", "starDuskScreen", "starBorrowedNoon", "starRechart", "starCounterglow"], "hollow_crown")
	options["reserveSiphonEnergy"] = true
	var battle: Dictionary = rules.start(options)
	_check("three Omens include a targeted hit, a draw, and two delayed Energy",
		_play(rules, battle, "starRise", 0) and _play(rules, battle, "starDuskScreen")
		and _play(rules, battle, "starBorrowedNoon") and battle.player.block == 11 and battle.energy == 1
		and rules.view(battle).omens.map(func(omen): return omen.effects[0].kind) == ["attack", "draw", "energy"])
	var before := battle.duplicate(true)
	var original := before.duplicate(true)
	var queued: Array = before.omens
	_check("Rechart moves the newest whole Omen to the front and preserves the other two positions",
		_play(rules, battle, "starRechart") and battle.omens == [queued[2], queued[0], queued[1]]
		and battle.player.block == 14 and battle.energy == 1 and battle.relicUsed.dawnCompass
		and battle.events.filter(func(event): return event.kind == "omen_rechart").size() == 1)
	_check("Counterglow releases the promoted Energy before Siphon and keeps the earlier two Omens queued",
		_play(rules, battle, "starCounterglow") and battle.energy == 2 and battle.player.block == 20
		and battle.omens == queued.slice(0, 2) and rules.view(battle).enemies[0].intent.next_energy == 2)
	var hp_before: int = battle.enemies[0].hp
	_check("the untouched hit goes off at dawn and reserved Siphon leaves two Energy",
		rules.dispatch(battle, {"type": "end"}).ok and battle.energy == 2 and battle.turn == 2
		and battle.enemies[0].hp == hp_before - 6 and battle.omens.is_empty()
		and rules.replay(options, battle.commands) == battle)
	_check("keeping the original order releases damage immediately and yields three Energy after full Siphon",
		_play(rules, original, "starCounterglow") and original.energy == 0 and original.enemies[0].hp == hp_before - 6
		and rules.view(original).enemies[0].intent.next_energy == 1
		and rules.dispatch(original, {"type": "end"}).ok and original.energy == 3)
	var spare: Dictionary = rules.start(_options(["starRechart", "starRechart", "starSignal"]))
	_check("Rechart still blocks with an empty or single-entry queue and triggers no reorder",
		_play(rules, spare, "starRechart") and spare.player.block == 3 and spare.omens.is_empty()
		and _play(rules, spare, "starSignal", 0) and _play(rules, spare, "starRechart") and spare.player.block == 6
		and spare.omens.size() == 1 and spare.events.all(func(event): return event.kind != "omen_rechart"))

func _verify_skyturn_attacks(rules: RefCounted) -> void:
	var options := _options(["starSurveyor", "starOvertake"])
	var fight: Dictionary = rules.start(options)
	_play(rules, fight, "starSurveyor", 0)
	var before := fight.duplicate(true)
	var forecast: Array = rules.preview(fight, _hand(rules, fight, "starOvertake"), 0)
	_check("Overtake Dawn forecasts the hit after Unsealing Vulnerable without changing live state",
		fight == before and forecast.size() == 1 and forecast[0].amount == 18)
	_check("Overtake Dawn gains the Omen's Block and hits for the forecast damage", _play(rules, fight, "starOvertake", 0)
		and fight.player.block == 3 and fight.enemies[0].hp == 13 and fight.omens.is_empty()
		and rules.replay(options, fight.commands) == fight)
	var strike := {"card": "starStrike", "upgraded": true}
	var group: Dictionary = rules.start(_options([strike, strike, "starFallingArc"], "rookery"))
	_check("Falling Arc hits the full party and preserves the selected enemy for its Omen",
		_play(rules, group, "starStrike", 0) and _play(rules, group, "starStrike", 0)
		and _play(rules, group, "starFallingArc", 0) and group.enemies[0].hp == 0 and group.enemies[1].hp == 23
		and group.omens.size() == 1 and group.omens[0].target == 0)
	_check("Falling Arc still grants Block when its Weak target has fallen", rules.dispatch(group, {"type": "end"}).ok
		and group.player.block == 3 and group.enemies[1].status.weak == 0 and group.omens.is_empty())

func _verify_wait_or_unseal(rules: RefCounted) -> void:
	var options := _options(["starAstralVigil", "starParallaxEdge", "starPaleWick", "starVigilMantle", "starFarSeal"], "carillon_trial")
	var state: Dictionary = rules.start(options)
	_check("Astral Vigil enters play and advertises its next dawn Block",
		_play(rules, state, "starAstralVigil") and state.player.block == 4 and rules.view(state).dawn_guard == 4)
	var played := _play(rules, state, "starParallaxEdge", 0) and _play(rules, state, "starPaleWick")
	var pending: Array = state.omens.duplicate(true)
	_check("Parallax queues its chosen target before Pale Wick's free Energy Omen",
		played and state.enemies[0].hp == 103 and state.energy == 2 and pending.size() == 2
		and pending[0].target == 0 and pending[1].target == -1 and state.piles.exhaust[0].card == "starPaleWick")
	_check("Mantle counts both queued Omens for nine Block without consuming them",
		_play(rules, state, "starVigilMantle") and state.omens == pending and state.player.block == 16
		and state.events.any(func(event): return event.kind == "queued_guard" and event.pending == 2 and event.amount == 4))
	_check("Far Seal resolves the newest Omen while keeping the earlier target and leaving Vigil inactive",
		_play(rules, state, "starFarSeal") and state.energy == 1 and state.player.block == 22 and state.omens == pending.slice(0, 1)
		and state.events.any(func(event): return event.kind == "omen_resolve" and event.unsealed and event.latest)
		and state.events.all(func(event): return event.kind != "omen_guard"))
	var before: int = state.events.size()
	rules.dispatch(state, {"type": "end"})
	var dawn: Array = state.events.slice(before)
	var kinds: Array = dawn.map(func(event): return event.kind)
	_check("Parallax applies Vulnerable before hitting the new guard, then Vigil adds Block after dawn",
		state.turn == 2 and state.omens.is_empty() and state.enemies[0].block == 8 and state.enemies[0].status.vulnerable == 1
		and state.player.block == 4 and kinds.find("turn") < kinds.find("omen_resolve")
		and kinds.find("omen_resolve") < kinds.find("damage") and kinds.find("damage") < kinds.find("omen_guard")
		and rules.replay(options, state.commands) == state)
	var cold: Dictionary = rules.start(_options(["starFarSeal"]))
	_check("Far Seal still grants six Block with no queued Omen", _play(rules, cold, "starFarSeal")
		and cold.player.block == 6 and cold.events.all(func(event): return event.kind != "omen_resolve"))
	var moved: Dictionary = rules.start(_options(["starParallaxEdge", "starPaleWick", "starRechart", "starFarSeal"]))
	_play(rules, moved, "starParallaxEdge", 0)
	_play(rules, moved, "starPaleWick")
	_play(rules, moved, "starRechart")
	_check("Far Seal reads the current queue order after Rechart",
		_play(rules, moved, "starFarSeal") and moved.enemies[0].hp == 27 and moved.enemies[0].status.vulnerable == 1
		and moved.omens.size() == 1 and moved.omens[0].effects[0].kind == "energy")

func _verify_vigil_stacking(rules: RefCounted) -> void:
	var options := _options(["starAstralVigil", {"card": "starAstralVigil", "upgraded": true},
		"starShelter", "starPaleWick"], "carillon_trial")
	var state: Dictionary = rules.start(options)
	state.player.status.dexterity = 2
	_play(rules, state, "starAstralVigil")
	_play(rules, state, "starAstralVigil")
	_play(rules, state, "starShelter")
	_play(rules, state, "starPaleWick")
	rules.dispatch(state, {"type": "end"})
	var guards: Array = state.events.filter(func(event): return event.kind == "omen_guard")
	_check("Two Vigils stack once each after two natural Omens and each apply Dexterity",
		state.player.block == 21 and state.energy == 4 and guards.size() == 2 and guards[0].amount + guards[1].amount == 13)
	_play(rules, state, "starShelter")
	rules.dispatch(state, {"type": "end"})
	_check("Each equipped Vigil rearms for another natural Omen on a later turn",
		state.turn == 3 and state.player.block == 21 and state.events.filter(func(event): return event.kind == "omen_guard").size() == 4)

func _verify_queued_guard_and_sweep(rules: RefCounted) -> void:
	var deck := ["starPaleWick", "starPaleWick", "starPaleWick", "starPaleWick", {"card": "starVigilMantle", "upgraded": true}]
	var state: Dictionary = rules.start(_options(deck))
	for _index in range(4):
		_play(rules, state, "starPaleWick")
	state.player.status.dexterity = 2
	_check("Mantle+ caps the bonus at six across four queued Omens and applies Dexterity once",
		_play(rules, state, "starVigilMantle") and state.player.block == 28 and state.omens.size() == 4
		and state.events.any(func(event): return event.kind == "queued_guard" and event.pending == 4 and event.amount == 6))
	var group: Dictionary = rules.start(_options(["starEclipticSweep", "starPaleWick"], "rookery"))
	var wick := _hand(rules, group, "starPaleWick")
	group.enemies[0].hp = 4
	_check("Ecliptic Sweep deals immediate group damage and queues group Weak without a target",
		_play(rules, group, "starEclipticSweep") and group.enemies[0].hp == 0 and group.enemies[1].hp == 23
		and group.enemies[1].status.weak == 0 and group.omens[0].target == -1)
	rules.dispatch(group, {"type": "end"})
	_check("The group Omen Weakens survivors and leaves the retained Wick available",
		group.enemies[0].status.weak == 0 and group.enemies[1].status.weak == 1 and group.omens.is_empty()
		and _hand(rules, group, "starPaleWick").uid == wick.uid)
	var malformed := Content.cards(OLD)
	malformed.starAstralVigil.type = "skill"
	_check("An Omen guard effect requires a Power", not Rules.new(malformed).validation_error.is_empty())
	malformed = Content.cards(OLD)
	malformed.starVigilMantle.effects[0].limit = 1
	_check("Queued guard rejects a cap below the per-Omen bonus", not Rules.new(malformed).validation_error.is_empty())

func _sky_fight(rules: RefCounted, deck: Array, encounter := "sexton") -> Dictionary:
	var fight: Dictionary = rules.start({"seed": 42, "encounter": encounter, "character": Characters.STARREADER, "deck": deck, "relics": []})
	fight.energy = 12
	for enemy in fight.enemies:
		enemy.block = 0
		enemy.hp = 60
		enemy.maxHp = 60
	fight.player.block = 0
	return fight

func _events(fight: Dictionary, kind: String) -> Array:
	return fight.events.filter(func(event): return event.kind == kind)

func _verify_open_sky(rules: RefCounted) -> void:
	for case in [[0, 6], [2, 12], [5, 15]]:
		var plumb := _sky_fight(rules, ["starPlumbLine"])
		for _omen in range(case[0]):
			plumb.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 1}]})
		var forecast: Array = rules.preview(plumb, _hand(rules, plumb, "starPlumbLine"), 0)
		_play(rules, plumb, "starPlumbLine", 0)
		_check("Plumb Line deals %d with %d Omens, as previewed, and keeps them" % [case[1], case[0]],
			plumb.enemies[0].hp == 60 - case[1] and forecast[0].amount == case[1] and plumb.omens.size() == case[0])

	var comet := _sky_fight(rules, ["starLongComet", "starNightLedger"])
	_play(rules, comet, "starLongComet", 0)
	_play(rules, comet, "starNightLedger")
	_check("Long Comet hits for 3 now and Night Ledger gives 6 Block", comet.enemies[0].hp == 57 and comet.player.block == 6)
	comet.enemies[0].block = 0
	comet.player.block = 99
	for index in range(9):
		comet.piles.draw.append({"card": "starWard", "upgraded": false, "uid": 900 + index})
	rules.dispatch(comet, {"type": "end"})
	_check("Night Ledger draws 2 extra cards at dawn", comet.piles.hand.size() == 7)
	var landed: Array = _events(comet, "damage").filter(func(event): return event.target == 0)
	_check("Long Comet's Omen hits for 10", landed.size() == 2 and landed[1].amount + landed[1].absorbed == 10)

	var twin := _sky_fight(rules, ["starTwinDawn", "starTwinDawn", "starRise", "starCounterglow"])
	_play(rules, twin, "starTwinDawn")
	_check("Twin Dawn with no Omen only gives Block and Exhausts", twin.player.block == 5 and twin.omens.is_empty()
		and twin.piles.exhaust.size() == 1 and _events(twin, "omen_echo").is_empty())
	_play(rules, twin, "starRise", 0)
	_play(rules, twin, "starTwinDawn")
	_check("Twin Dawn copies the first Omen with its target", twin.omens.size() == 2 and twin.omens[0] == twin.omens[1]
		and twin.omens[1].target == 0 and not is_same(twin.omens[0], twin.omens[1]))
	_play(rules, twin, "starCounterglow")
	_check("an Unsealed original leaves the copy waiting", twin.omens.size() == 1 and twin.enemies[0].hp == 60 - 5 - 6)

	var seal := _sky_fight(rules, ["starBrokenSeal", "starBrokenSeal", "starRise", "starShelter", "starOpenSky"], "rookery")
	seal.player.status.strength = 3
	_play(rules, seal, "starRise", 0)
	_play(rules, seal, "starBrokenSeal")
	_check("Broken Seal does not answer its own Unseal", seal.omens.is_empty() and _events(seal, "unseal_blast").is_empty()
		and seal.enemies[0].hp == 60 - 8 - 9 and seal.enemies[1].hp == 60 and rules.view(seal).unseal_blast == [4])
	_play(rules, seal, "starBrokenSeal")
	_play(rules, seal, "starShelter")
	seal.omens.append({"target": 1, "effects": [{"kind": "attack", "amount": 6}]})
	var block: int = seal.player.block
	_play(rules, seal, "starOpenSky")
	_check("Open the Sky Unseals every Omen in order and both seals answer each one without Strength",
		seal.omens.is_empty() and seal.player.block == block + 8 + 6 and seal.piles.exhaust.size() == 1 and _events(seal, "unseal_blast").size() == 4
		and seal.enemies[0].hp == 60 - 17 - 16 and seal.enemies[1].hp == 60 - 9 - 16)
	var bare := _sky_fight(rules, ["starOpenSky"])
	_check("Open the Sky without Omens is only Block", _play(rules, bare, "starOpenSky") and bare.player.block == 8
		and _events(bare, "omen_resolve").is_empty())

	var stars := _sky_fight(rules, ["starConstellation"], "rookery")
	for _omen in range(2):
		stars.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 1}]})
	_play(rules, stars, "starConstellation")
	_check("Full Constellation hits every enemy for 8 plus 4 for each Omen",
		stars.enemies.map(func(enemy): return enemy.hp) == [44, 44] and stars.omens.size() == 2)

	var dawn := _sky_fight(rules, ["starSecondDawn", "starSecondDawn", "starCounterglow"])
	_play(rules, dawn, "starSecondDawn")
	dawn.omens.append({"target": 0, "effects": [{"kind": "attack", "amount": 5}]})
	_play(rules, dawn, "starCounterglow")
	_check("Second Dawn ignores an Unsealed Omen", dawn.enemies[0].hp == 55 and _events(dawn, "dawn_echo").is_empty())
	_play(rules, dawn, "starSecondDawn")
	dawn.omens.append({"target": -1, "effects": [{"kind": "energy", "amount": 1}]})
	dawn.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 7}]})
	dawn.player.block = 99
	rules.dispatch(dawn, {"type": "end"})
	_check("two Second Dawns repeat only the first Omen, twice", dawn.energy == 6 and dawn.player.block == 7
		and _events(dawn, "dawn_echo").size() == 2)
	dawn.omens.append({"target": -1, "effects": [{"kind": "energy", "amount": 1}]})
	dawn.player.block = 99
	rules.dispatch(dawn, {"type": "end"})
	_check("Second Dawn works again the next turn", dawn.energy == 6)

	var queue := [{"target": -1, "effects": [{"kind": "energy", "amount": 1}]}, {"target": -1, "effects": [{"kind": "energy", "amount": 2}]}]
	_check("the dawn forecast repeats only the front Omen", Rules.dawn_omens({"omens": queue, "dawn_echo": 2})
		== [queue[0], queue[0], queue[0], queue[1]] and Rules.dawn_omens({"omens": [], "dawn_echo": 1}).is_empty()
		and Rules.dawn_omens({"omens": queue}) == queue)
	var crown: Dictionary = rules.start({"seed": 42, "encounter": "hollow_crown", "character": Characters.STARREADER, "reserveSiphonEnergy": true,
		"deck": [{"card": "starSecondDawn", "upgraded": true}, "starCrownward"], "relics": []})
	for _step in range(8):
		if rules.view(crown).enemies[0].intent.kind == "siphon":
			break
		crown.player.block = 99
		rules.dispatch(crown, {"type": "end"})
	_play(rules, crown, "starSecondDawn")
	_play(rules, crown, "starCrownward")
	var predicted: int = rules.view(crown).enemies[0].intent.next_energy + 2
	crown.player.block = 99
	var sipped: bool = rules.view(crown).enemies[0].intent.kind == "siphon"
	var lab := preload("res://scripts/combat_lab.gd").new()
	var siphon_text: String = lab._intent_text(rules.view(crown).enemies[0].intent, Rules.dawn_omens(rules.view(crown)))
	lab.free()
	rules.dispatch(crown, {"type": "end"})
	_check("the Siphon forecast counts Second Dawn's extra Energy", sipped and crown.energy == predicted
		and ("Next turn %d Energy (+2 from Omens)" % predicted) in siphon_text)

	for relic in [["starChart", 3 * 1], ["secondSight", 0]]:
		var counted: Dictionary = rules.start({"seed": 42, "encounter": "sexton", "character": Characters.STARREADER,
			"deck": ["starSecondDawn"], "relics": [relic[0]]})
		_play(rules, counted, "starSecondDawn")
		counted.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 4}]})
		counted.player.block = 99
		rules.dispatch(counted, {"type": "end"})
		_check("a Second Dawn repeat does not count again for %s" % relic[0], counted.player.block == 8 + relic[1])
	var chart: Dictionary = rules.start({"seed": 42, "encounter": "sexton", "character": Characters.STARREADER,
		"deck": ["starOpenSky"], "relics": ["starChart"]})
	for _omen in range(3):
		chart.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 1}]})
	_play(rules, chart, "starOpenSky")
	_check("Star Chart pays for every Omen Open the Sky releases", chart.player.block == 8 + 3 + 9)

	var vigil := _sky_fight(rules, ["starSecondDawn", "starAstralVigil"])
	_play(rules, vigil, "starSecondDawn")
	_play(rules, vigil, "starAstralVigil")
	vigil.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 4}]})
	vigil.player.block = 99
	rules.dispatch(vigil, {"type": "end"})
	_check("Astral Vigil guards once after the repeat", vigil.player.block == 4 + 4 + 4 and _events(vigil, "omen_guard").size() == 1)

	var finish := _sky_fight(rules, ["starOpenSky"])
	finish.enemies[0].hp = 5
	for _omen in range(2):
		finish.omens.append({"target": 0, "effects": [{"kind": "attack", "amount": 6}]})
	_play(rules, finish, "starOpenSky")
	_check("releasing Omens at a fallen enemy ends in victory", finish.result == "victory" and _events(finish, "death").size() == 1)

	for bad in [["starPlumbLine", {"kind": "attack_omens", "amount": 6, "bonus": 3}], ["starTwinDawn", {"kind": "echo_omen", "amount": 2}],
			["starOpenSky", {"kind": "unseal_blast", "amount": 3}], ["starTwinDawn", {"kind": "dawn_echo", "amount": 1}],
			["starLongComet", {"kind": "omen", "effects": [{"kind": "unseal_all", "amount": 1}]}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s is rejected" % bad[1].kind, not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.LONG_THREAD_REWARDS_VERSION, Characters.STARREADER)
	var current := Run.new(42, [], 3, 0, Characters.OPEN_SKY_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v94 adds exactly eight Starreader offers", added.size() == 8 and prior.initial_deck == current.initial_deck
		and added.all(func(id): return id in Content.deck_presets().opensky) and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v94 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.LONG_THREAD_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.OPEN_SKY_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().opensky, 3, 0, Characters.OPEN_SKY_REWARDS_VERSION, Characters.STARREADER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.LONG_THREAD_REWARDS_VERSION
	_check("v93 rejects a version 94 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v94 campaign fight restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["omen_echo", "dawn_echo", "unseal_blast"]))

func _verify_kept_stars(rules: RefCounted) -> void:
	var guard_omen := {"target": -1, "effects": [{"kind": "block", "amount": 1}]}
	var edge := _sky_fight(rules, ["starMorningEdge", "starMorningEdge", "starKeptPromise", "starKeptPromise", "starCounterglow"])
	edge.piles.draw = [{"card": "starWard", "upgraded": false, "uid": 900}, {"card": "starWard", "upgraded": false, "uid": 901}]
	edge.omens.append(guard_omen.duplicate(true))
	_play(rules, edge, "starMorningEdge", 0)
	_play(rules, edge, "starKeptPromise")
	_check("a waiting Omen does not make a card Fulfilled", edge.enemies[0].hp == 53 and edge.player.block == 8
		and edge.piles.draw.size() == 2 and rules.view(edge).omens_kept == 0)
	_play(rules, edge, "starCounterglow")
	_check("Unseal counts as an Omen resolved this turn", edge.player.block == 15 and rules.view(edge).omens_kept == 1)
	_play(rules, edge, "starMorningEdge", 0)
	_play(rules, edge, "starKeptPromise")
	_check("Fulfilled adds 4 Block and 1 card", edge.enemies[0].hp == 46 and edge.player.block == 27 and edge.piles.draw.size() == 1)
	edge.player.block = 99
	rules.dispatch(edge, {"type": "end"})
	_check("the count starts again each turn", rules.view(edge).omens_kept == 0)

	for case in [[0, 6], [2, 14], [5, 18]]:
		var count := _sky_fight(rules, ["starReckoning"])
		for _omen in range(case[0]):
			count.omens.append(guard_omen.duplicate(true))
		count.player.block = 99
		rules.dispatch(count, {"type": "end"})
		count.enemies[0].block = 0
		count.enemies[0].hp = 60
		count.enemies[0].status.vulnerable = 0
		var forecast: Array = rules.preview(count, _hand(rules, count, "starReckoning"), 0)
		_play(rules, count, "starReckoning", 0)
		_check("Star Reckoning deals %d after %d Omens resolve at dawn, as previewed" % [case[1], case[0]],
			count.enemies[0].hp == 60 - case[1] and forecast.size() == 1 and forecast[0].amount == case[1])

	var hush := _sky_fight(rules, ["starHush", "starConjunction"], "rookery")
	_play(rules, hush, "starHush")
	_play(rules, hush, "starConjunction")
	_check("Great Conjunction hits every enemy for 7 now, and Hush Before Dawn gives 7 Block", hush.player.block == 7
		and hush.enemies.all(func(enemy): return enemy.hp == 53 and enemy.status.weak == 0))
	hush.player.block = 99
	rules.dispatch(hush, {"type": "end"})
	_check("at dawn every enemy takes 13 and is Weak", hush.enemies.all(func(enemy): return enemy.status.weak == 1)
		and _events(hush, "damage").filter(func(event): return event.target >= 0 and event.amount + event.absorbed == 13).size() == 2)

	var keeper := _sky_fight(rules, ["starDawnkeeper", {"card": "starDawnkeeper", "upgraded": true}, "starOpenSky", "starSecondDawn"])
	_play(rules, keeper, "starDawnkeeper")
	_play(rules, keeper, "starDawnkeeper")
	_play(rules, keeper, "starSecondDawn")
	keeper.player.status.dexterity = 1
	for _omen in range(3):
		keeper.omens.append(guard_omen.duplicate(true))
	_check("the view sums both Dawnkeepers with Dexterity", keeper.player.block == 5 and rules.view(keeper).omen_ward == 7)
	_play(rules, keeper, "starOpenSky")
	_check("each Unsealed Omen triggers both Dawnkeepers", keeper.player.block == 5 + 9 + 3 * (2 + 7))
	for _omen in range(2):
		keeper.omens.append(guard_omen.duplicate(true))
	keeper.player.block = 99
	rules.dispatch(keeper, {"type": "end"})
	_check("Omens at dawn trigger Dawnkeeper too, but a repeat does not", keeper.player.block == 3 * 2 + 2 * 7
		and rules.view(keeper).omens_kept == 2)

	var upgraded := _sky_fight(rules, [{"card": "starHush", "upgraded": true}, {"card": "starConjunction", "upgraded": true}])
	_play(rules, upgraded, "starHush")
	_play(rules, upgraded, "starConjunction")
	upgraded.player.block = 99
	rules.dispatch(upgraded, {"type": "end"})
	_check("upgraded Omens give 1 Weak and 17 damage", upgraded.enemies[0].status.weak == 1
		and _events(upgraded, "damage").any(func(event): return event.target == 0 and event.amount + event.absorbed == 17))
	var capped := _sky_fight(rules, [{"card": "starReckoning", "upgraded": true}])
	capped.omensKept = 9
	_play(rules, capped, "starReckoning", 0)
	_check("Star Reckoning+ stops at 15 bonus damage", capped.enemies[0].hp == 60 - 8 - 15)

	var burst := _sky_fight(rules, ["starDawnkeeper", "starOpenSky"], Campaign.EMBER_HUSKS)
	_play(rules, burst, "starDawnkeeper")
	burst.omens.append({"target": -1, "effects": [{"kind": "area", "amount": 13}]})
	burst.omens.append(guard_omen.duplicate(true))
	for enemy in burst.enemies:
		enemy.hp = 5
	burst.player.block = 0
	burst.player.status.dexterity = -20
	burst.player.hp = 1
	_play(rules, burst, "starOpenSky")
	_check("a Husk burst that kills you during an Omen stops Dawnkeeper and the queue", burst.player.hp == 0
		and burst.result == "defeat" and _events(burst, "omen_ward").is_empty() and burst.omens.size() == 1)

	var call := _sky_fight(rules, ["starAnsweredCall", "starAnsweredCall", "starFateKept", "starFateKept", "starShatter"])
	call.piles.draw = [{"card": "starWard", "upgraded": false, "uid": 900}, {"card": "starWard", "upgraded": false, "uid": 901}]
	_play(rules, call, "starAnsweredCall")
	_play(rules, call, "starFateKept")
	_check("with no Omen, Answered Call and Fate Kept give only Block and Exhaust", call.player.block == 11 and call.energy == 11
		and call.player.status.strength == 0 and call.piles.exhaust.size() == 2)
	call.omens.append(guard_omen.duplicate(true))
	_play(rules, call, "starShatter", 0)
	_play(rules, call, "starAnsweredCall")
	_play(rules, call, "starFateKept")
	_check("Fulfilled gives 1 Energy, 1 card and 2 Strength", call.energy == 10 and call.player.status.strength == 2 and call.piles.draw.size() == 1)

	for case in [["starMorningEdge", 51, 6], ["starKeptPromise", 60, 11], ["starHush", 60, 10], ["starReckoning", 47, 0],
			["starAnsweredCall", 60, 6], ["starConjunction", 51, 0], ["starFateKept", 60, 12], ["starDawnkeeper", 60, 3]]:
		var better := _sky_fight(rules, [{"card": case[0], "upgraded": true}])
		better.omensKept = 1
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2])

	for bad in [["starMorningEdge", {"kind": "fulfilled", "effects": []}], ["starReckoning", {"kind": "attack_fulfilled", "amount": 6, "bonus": 4, "limit": 3}],
			["starDawnkeeper", {"kind": "omen_ward", "amount": 0}], ["starKeptPromise", {"kind": "omen_ward", "amount": 2}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.DUSKVEIL_REWARDS_VERSION, Characters.STARREADER)
	var current := Run.new(42, [], 3, 0, Characters.KEPT_STARS_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v98 adds exactly eight Starreader offers beside the same starter and map", added.size() == 8 and prior.initial_deck == current.initial_deck
		and added.all(func(id): return id in Content.deck_presets().keptstars) and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v98 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.DUSKVEIL_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.KEPT_STARS_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().keptstars, 3, 0, Characters.KEPT_STARS_REWARDS_VERSION, Characters.STARREADER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.DUSKVEIL_REWARDS_VERSION
	_check("v97 rejects a version 98 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v98 campaign fight with Fulfilled restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "fulfilled"))

func _verify_long_night(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var guard_omen := {"target": -1, "effects": [{"kind": "block", "amount": 1}]}
	var far := _sky_fight(rules, ["starFarArrow", "starRise"])
	far.enemies[0].hp = 200
	_play(rules, far, "starFarArrow", 0)
	_play(rules, far, "starRise", 0)
	_check("Far Arrow hits for 3 and its Omen is marked to wait", far.enemies[0].hp == 192 and rules.view(far).omens[0].wait == 1
		and not far.omens[1].has("wait"))
	_check("the dawn forecast leaves out Far Omens on their first dawn", Rules.dawn_omens(rules.view(far)) == [far.omens[1]])
	far.player.block = 99
	var begun: int = far.events.size()
	rules.dispatch(far, end)
	var dawn: Array = far.events.slice(begun).filter(func(event): return event.kind == "omen_resolve")
	_check("only the ordinary Omen resolves at the first dawn, even from the back", dawn.size() == 1 and far.omens.size() == 1
		and far.omens[0].effects[0].amount == 14 and not far.omens[0].has("wait") and rules.view(far).omens_kept == 1)
	far.player.block = 99
	far.enemies[0].block = 0
	begun = far.events.size()
	rules.dispatch(far, end)
	_check("the Far Omen hits for 14 at the second dawn", far.omens.is_empty()
		and far.events.slice(begun).any(func(event): return event.kind == "damage" and event.get("target", -1) == 0 and event.amount + event.absorbed == 14))

	var early := _sky_fight(rules, ["starFarArrow", "starShatter"])
	_play(rules, early, "starFarArrow", 0)
	_play(rules, early, "starShatter", 0)
	_check("Unseal releases a Far Omen at once", early.enemies[0].hp == 60 - 3 - 5 - 14 and early.omens.is_empty())

	var hurry := _sky_fight(rules, ["starDeepWard", "starDeepWard", "starHasten", "starWard"])
	hurry.piles.draw = hurry.piles.hand.filter(func(item): return item.card == "starWard")
	hurry.piles.hand = hurry.piles.hand.filter(func(item): return item.card != "starWard")
	_play(rules, hurry, "starDeepWard")
	_play(rules, hurry, "starDeepWard")
	_play(rules, hurry, "starHasten")
	_check("Hasten Dawn gives 7 Block, draws 1 and hurries every Far Omen", hurry.player.block == 13 and hurry.piles.hand.size() == 1
		and hurry.omens.all(func(omen): return not omen.has("wait")) and _events(hurry, "hasten")[0].amount == 2)
	hurry.player.block = 99
	rules.dispatch(hurry, end)
	_check("hurried Far Omens give 12 Block each at the next dawn", hurry.player.block == 24 and hurry.omens.is_empty())
	var idle := _sky_fight(rules, ["starHasten"])
	idle.omens.append(guard_omen.duplicate(true))
	_play(rules, idle, "starHasten")
	_check("Hasten Dawn leaves ordinary Omens alone", _events(idle, "hasten").is_empty() and idle.omens == [guard_omen])

	var map := _sky_fight(rules, ["starNightMap", "starHour", "starWard", "starWard"])
	map.piles.draw = map.piles.hand.filter(func(item): return item.card == "starWard")
	map.piles.hand = map.piles.hand.filter(func(item): return item.card != "starWard")
	_play(rules, map, "starNightMap")
	_play(rules, map, "starHour")
	_check("Night Map gives 2 Energy and 2 cards when released", map.energy == 14 and map.piles.hand.size() == 2 and map.piles.exhaust.size() == 2)

	var storm := _sky_fight(rules, ["starDistantStorm", "starShatter"], "rookery")
	_play(rules, storm, "starDistantStorm")
	_check("Distant Storm hits every enemy for 3", storm.enemies.all(func(enemy): return enemy.hp == 57))
	_play(rules, storm, "starShatter", 0)
	_check("its Far Omen hits every enemy for 12", storm.enemies[0].hp == 40 and storm.enemies[1].hp == 45)

	var night := _sky_fight(rules, ["starLongNight", {"card": "starLongNight", "upgraded": true}, "starDeepWard", "starDeepWard"])
	_play(rules, night, "starLongNight")
	_play(rules, night, "starLongNight")
	_check("the view sums both Long Nights", night.player.block == 14 and rules.view(night).far_guard == 12)
	_play(rules, night, "starDeepWard")
	_play(rules, night, "starDeepWard")
	night.player.status.dexterity = 1
	night.player.block = 99
	rules.dispatch(night, end)
	_check("each Long Night pays for 2 waiting Omens, with Dexterity once", night.player.block == 11 + 15)
	night.player.block = 99
	rules.dispatch(night, end)
	_check("with nothing left waiting it pays nothing", night.player.block == 2 * 13 and _events(night, "far_guard").size() == 2)

	var pole := _sky_fight(rules, ["starPolestar", {"card": "starPolestar", "upgraded": true}, "starGreatYear", "starShatter", "starRise", "starShatter"])
	pole.enemies[0].hp = 200
	_play(rules, pole, "starPolestar")
	_play(rules, pole, "starPolestar")
	_play(rules, pole, "starGreatYear", 0)
	_check("Great Year hits for 7 and waits", pole.enemies[0].hp == 193 and pole.player.status.strength == 0 and rules.view(pole).far_strength == 3)
	_play(rules, pole, "starShatter", 0)
	_check("its Far Omen hits for 30, then both Polestars give Strength", pole.enemies[0].hp == 193 - 5 - 30 and pole.player.status.strength == 3)
	_play(rules, pole, "starRise", 0)
	_play(rules, pole, "starShatter", 0)
	_check("an ordinary Omen does not move Polestar", pole.player.status.strength == 3)
	var doubled := _sky_fight(rules, ["starPolestar", "starSecondDawn", "starDeepWard"])
	_play(rules, doubled, "starPolestar")
	_play(rules, doubled, "starSecondDawn")
	_play(rules, doubled, "starDeepWard")
	for _dawn in range(2):
		doubled.player.block = 99
		rules.dispatch(doubled, end)
	_check("Second Dawn repeats a Far Omen's effects but not Polestar", doubled.player.block == 24 and doubled.player.status.strength == 1)
	var sealed := _sky_fight(rules, ["starPolestar", "starFarSeal", "starDeepWard", "starHasten"])
	_play(rules, sealed, "starPolestar")
	_play(rules, sealed, "starDeepWard")
	_play(rules, sealed, "starFarSeal")
	_check("Polestar answers a Far Omen released from the back", sealed.player.status.strength == 1 and sealed.omens.is_empty())
	var rushed := _sky_fight(rules, ["starPolestar", "starHasten", "starDeepWard"])
	_play(rules, rushed, "starPolestar")
	_play(rules, rushed, "starDeepWard")
	_play(rules, rushed, "starHasten")
	rushed.player.block = 99
	rules.dispatch(rushed, end)
	_check("a hurried Far Omen still moves Polestar", rushed.player.status.strength == 1 and rushed.player.block == 12)
	var clumsy := _sky_fight(rules, ["starLongNight", "starDeepWard"])
	_play(rules, clumsy, "starLongNight")
	_play(rules, clumsy, "starDeepWard")
	clumsy.player.status.dexterity = -9
	clumsy.player.block = 99
	rules.dispatch(clumsy, end)
	_check("negative Dexterity cannot push The Long Night below zero", clumsy.player.block == 0 and _events(clumsy, "far_guard")[0].amount == 0)
	var missed := _sky_fight(rules, ["starGreatYear"], "rookery")
	_play(rules, missed, "starGreatYear", 0)
	missed.enemies[0].hp = 0
	for _dawn in range(2):
		missed.player.block = 99
		rules.dispatch(missed, end)
	_check("a Far Omen does nothing once its target is dead", missed.enemies[1].hp == 60 and missed.omens.is_empty())
	var twin := _sky_fight(rules, ["starFarArrow", "starTwinDawn"])
	_play(rules, twin, "starFarArrow", 0)
	_play(rules, twin, "starTwinDawn")
	_check("a copied Far Omen waits as long as the first", twin.omens.size() == 2 and twin.omens[0] == twin.omens[1] and twin.omens[1].wait == 1)

	for case in [["starFarArrow", 56, 0, 18], ["starDeepWard", 60, 4, 16], ["starHasten", 60, 10, 0], ["starNightMap", 60, 4, 2],
			["starDistantStorm", 56, 0, 16], ["starLongNight", 60, 8, 0], ["starGreatYear", 51, 0, 40], ["starPolestar", 60, 7, 0]]:
		var better := _sky_fight(rules, [{"card": case[0], "upgraded": true}])
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and (better.omens[0].effects[0].amount if not better.omens.is_empty() else 0) == case[3])
	for bad in [["starFarArrow", {"kind": "omen", "dawns": 3, "effects": [{"kind": "block", "amount": 1}]}], ["starHasten", {"kind": "hasten", "amount": 2}],
			["starLongNight", {"kind": "far_guard", "amount": 0}], ["starPolestar", {"kind": "far_strength", "amount": 0}], ["starDeepWard", {"kind": "far_guard", "amount": 3}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.DUSTWING_REWARDS_VERSION, Characters.STARREADER)
	var current := Run.new(42, [], 3, 0, Characters.LONG_NIGHT_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v103 adds exactly eight Starreader offers beside the same starter and map", added.size() == 8 and prior.initial_deck == current.initial_deck
		and added.all(func(id): return id in Content.deck_presets().longnight) and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v103 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.DUSTWING_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.LONG_NIGHT_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().longnight, 3, 0, Characters.LONG_NIGHT_REWARDS_VERSION, Characters.STARREADER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.DUSTWING_REWARDS_VERSION
	_check("v102 rejects a version 103 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v103 campaign fight with Far Omens restores exactly", restored.ok and restored.combat == combat
		and combat.events.filter(func(event): return event.kind == "omen_resolve").size() > 1)

func _seeded(rules: RefCounted, deck: Array, waiting: int, encounter := "sexton") -> Dictionary:
	var fight := _sky_fight(rules, deck, encounter)
	for _omen in range(waiting):
		fight.omens.append({"target": -1, "effects": [{"kind": "block", "amount": 1}]})
	return fight

func _verify_alignment(rules: RefCounted) -> void:
	var lone := _seeded(rules, ["starSextant"], 0)
	_check("Sextant Cut with no Omen waiting hits for 7 only", _play(rules, lone, "starSextant", 0) and lone.enemies[0].hp == 53
		and _events(lone, "aligned").is_empty())
	var pair := _seeded(rules, ["starSextant"], 1)
	var before := pair.duplicate(true)
	_check("Sextant Cut previews its Aligned hit", rules.preview(pair, _hand(rules, pair, "starSextant"), 0).map(func(hit): return hit.amount) == [7, 4]
		and pair == before)
	_check("Sextant Cut with an Omen waiting hits for 7 and 4", _play(rules, pair, "starSextant", 0) and pair.enemies[0].hp == 49
		and _events(pair, "aligned").size() == 1 and _events(pair, "aligned")[0].amount == 1 and pair.omens.size() == 1)
	var opened := _seeded(rules, ["starShatter", "starSextant"], 1)
	_play(rules, opened, "starShatter", 0)
	_play(rules, opened, "starSextant", 0)
	_check("an Omen released by Unseal no longer counts", opened.enemies[0].hp == 60 - 5 - 7 and opened.omens.is_empty()
		and _events(opened, "aligned").is_empty())
	var distant := _sky_fight(rules, ["starDeepWard", "starSextant", "starSextant"])
	distant.enemies[0].hp = 200
	_play(rules, distant, "starDeepWard")
	_play(rules, distant, "starSextant", 0)
	_check("a Far Omen counts on the turn it is set", distant.enemies[0].hp == 189)
	distant.player.block = 99
	rules.dispatch(distant, {"type": "end"})
	distant.piles.hand.append(rules._add_card(distant, "starSextant"))
	distant.energy = 3
	distant.enemies[0].hp = 200
	_check("and still counts while it waits a second dawn", distant.omens.size() == 1 and _play(rules, distant, "starSextant", 0)
		and distant.enemies[0].hp == 189)
	var echoed := _seeded(rules, ["starTwinDawn", "starStarwheel"], 1, "rookery")
	_play(rules, echoed, "starTwinDawn")
	_play(rules, echoed, "starStarwheel")
	_check("a copied Omen counts", echoed.omens.size() == 2 and echoed.enemies.all(func(enemy): return enemy.hp == 50))
	var wards := [_seeded(rules, ["starOrrery"], 0), _seeded(rules, ["starOrrery"], 1)]
	_check("Orrery Ward gives 7 Block, and 4 more with an Omen waiting", wards.all(func(fight): return _play(rules, fight, "starOrrery"))
		and wards[0].player.block == 7 and wards[1].player.block == 11)

	var lamp := _sky_fight(rules, ["starLantern", "starWard"])
	lamp.piles.draw = lamp.piles.hand.filter(func(item): return item.card == "starWard")
	lamp.piles.hand = lamp.piles.hand.filter(func(item): return item.card != "starWard")
	var energy: int = lamp.energy
	_check("Hung Lantern is free, draws 1 and sets an Omen for 5 Block", _play(rules, lamp, "starLantern") and lamp.energy == energy
		and lamp.player.block == 0 and lamp.piles.hand.size() == 1 and lamp.omens.size() == 1 and lamp.omens[0].effects == [{"kind": "block", "amount": 5}])
	lamp.player.block = 99
	rules.dispatch(lamp, {"type": "end"})
	_check("Hung Lantern's Omen gives 5 Block at dawn", lamp.player.block == 5 and lamp.omens.is_empty())

	var short := _seeded(rules, ["starTransit", "starWard", "starWard"], 0)
	short.piles.draw = short.piles.hand.filter(func(item): return item.card == "starWard")
	short.piles.hand = short.piles.hand.filter(func(item): return item.card != "starWard")
	_check("Transit with no Omen waiting hits for 5, sets its own and draws nothing", _play(rules, short, "starTransit", 0)
		and short.enemies[0].hp == 55 and short.omens.size() == 1 and short.piles.hand.is_empty())
	var transit := _seeded(rules, ["starTransit", "starWard", "starWard"], 1)
	transit.piles.draw = transit.piles.hand.filter(func(item): return item.card == "starWard")
	transit.piles.hand = transit.piles.hand.filter(func(item): return item.card != "starWard")
	_check("Transit's own Omen makes the second, so it draws 2", _play(rules, transit, "starTransit", 0)
		and transit.piles.hand.size() == 2 and transit.omens.size() == 2 and transit.omens[1].effects[0].amount == 5 and transit.omens[1].target == 0)

	var wheel := [_seeded(rules, ["starStarwheel"], 1, "rookery"), _seeded(rules, ["starStarwheel"], 2, "rookery")]
	_check("Starwheel hits every enemy for 4, and 6 more with two Omens waiting", wheel.all(func(fight): return _play(rules, fight, "starStarwheel"))
		and wheel[0].enemies.all(func(enemy): return enemy.hp == 56) and wheel[1].enemies.all(func(enemy): return enemy.hp == 50))
	var azimuth := [_seeded(rules, ["starAzimuth"], 0, "rookery"), _seeded(rules, ["starAzimuth"], 1, "rookery")]
	_check("Azimuth gives 8 Block, and makes every enemy Weak with an Omen waiting", azimuth.all(func(fight): return _play(rules, fight, "starAzimuth"))
		and azimuth[0].player.block == 8 and azimuth[0].enemies.all(func(enemy): return enemy.status.weak == 0)
		and azimuth[1].player.block == 8 and azimuth[1].enemies.all(func(enemy): return enemy.status.weak == 1))
	var cross := [_seeded(rules, ["starGrandCross"], 2), _seeded(rules, ["starGrandCross"], 3)]
	_check("Grand Cross hits for 15, and 15 more with three Omens waiting", cross.all(func(fight): return _play(rules, fight, "starGrandCross", 0))
		and cross[0].enemies[0].hp == 45 and cross[1].enemies[0].hp == 30)

	var dim := _seeded(rules, ["starZenith", "starWard"], 0)
	dim.piles.draw = dim.piles.hand.filter(func(item): return item.card == "starWard")
	dim.piles.hand = dim.piles.hand.filter(func(item): return item.card != "starWard")
	energy = dim.energy
	_check("Zenith with no Omen waiting only sets an Omen for 1 Energy", _play(rules, dim, "starZenith") and dim.energy == energy
		and dim.piles.hand.is_empty() and dim.omens.size() == 1 and dim.piles.exhaust.size() == 1)
	var zenith := _seeded(rules, ["starZenith", "starWard"], 1)
	zenith.piles.draw = zenith.piles.hand.filter(func(item): return item.card == "starWard")
	zenith.piles.hand = zenith.piles.hand.filter(func(item): return item.card != "starWard")
	energy = zenith.energy
	_play(rules, zenith, "starZenith")
	_check("Zenith's own Omen makes the second, so it gains 2 Energy and Exhausts", zenith.energy == energy + 2
		and zenith.piles.hand.is_empty() and zenith.piles.exhaust.any(func(item): return item.card == "starZenith"))
	zenith.player.block = 99
	rules.dispatch(zenith, {"type": "end"})
	_check("Zenith's Omen gives 1 Energy at dawn", zenith.energy == 4 and zenith.omens.is_empty())

	for case in [["starSextant", 51, 0, 0], ["starOrrery", 60, 9, 0], ["starLantern", 60, 0, 8], ["starTransit", 53, 0, 7],
			["starStarwheel", 54, 0, 0], ["starAzimuth", 60, 11, 0], ["starGrandCross", 41, 0, 0], ["starZenith", 60, 0, 2]]:
		var better := _sky_fight(rules, [{"card": case[0], "upgraded": true}])
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and (better.omens[0].effects[0].amount if not better.omens.is_empty() else 0) == case[3])
	var bonus := _seeded(rules, [{"card": "starSextant", "upgraded": true}, {"card": "starOrrery", "upgraded": true},
		{"card": "starStarwheel", "upgraded": true}, {"card": "starGrandCross", "upgraded": true}], 4)
	bonus.enemies[0].hp = 200
	_play(rules, bonus, "starSextant", 0)
	_play(rules, bonus, "starOrrery")
	_play(rules, bonus, "starStarwheel")
	_play(rules, bonus, "starGrandCross", 0)
	_check("upgraded Aligned bonuses are 6, 6 Block, 7 to all and 18", bonus.enemies[0].hp == 200 - 15 - 13 - 37 and bonus.player.block == 15)

	var aims := _sky_fight(rules, ["starSextant", "starOrrery", "starLantern", "starTransit", "starStarwheel", "starAzimuth", "starGrandCross", "starZenith"])
	aims.piles.hand.append_array(aims.piles.draw)
	aims.piles.draw = []
	_check("Sextant Cut, Transit and Grand Cross need a target and the others do not",
		["starSextant", "starTransit", "starGrandCross"].all(func(id): return _hand(rules, aims, id).target)
		and ["starOrrery", "starLantern", "starStarwheel", "starAzimuth", "starZenith"].all(func(id): return not _hand(rules, aims, id).target))
	var costs := Content.cards(OLD)
	_check("the Alignment cards cost what they say", ["starSextant", "starOrrery", "starLantern", "starTransit", "starStarwheel", "starAzimuth",
		"starGrandCross", "starZenith"].map(func(id): return costs[id].cost) == [1, 1, 0, 1, 1, 1, 2, 0])
	for bad in [{"kind": "aligned", "amount": 0, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "aligned", "amount": 7, "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "aligned", "effects": [{"kind": "block", "amount": 1}]},
			{"kind": "aligned", "amount": 2, "effects": []},
			{"kind": "aligned", "amount": 2, "effects": [{"kind": "omen", "effects": [{"kind": "block", "amount": 1}]}]},
			{"kind": "aligned", "amount": 2, "effects": [{"kind": "aligned", "amount": 1, "effects": [{"kind": "block", "amount": 1}]}]}]:
		var definitions := Content.cards(OLD)
		definitions.starOrrery.effects[1] = bad
		_check("malformed Aligned is rejected: %s" % JSON.stringify(bad), not Rules.new(definitions).validation_error.is_empty())

	var widest := Content.cards(OLD)
	widest.starOrrery.effects[1] = {"kind": "aligned", "amount": 6, "effects": [{"kind": "block", "amount": 1}]}
	_check("Aligned 6 is allowed", Rules.new(widest).validation_error.is_empty())
	var full := _seeded(rules, [{"card": "starTransit", "upgraded": true}, {"card": "starAzimuth", "upgraded": true}, "starWard", "starWard"], 1, "rookery")
	full.piles.draw = full.piles.hand.filter(func(item): return item.card == "starWard")
	full.piles.hand = full.piles.hand.filter(func(item): return item.card != "starWard")
	_play(rules, full, "starAzimuth")
	_play(rules, full, "starTransit", 0)
	_check("Azimuth+ makes every enemy Weak and Transit+ draws 2", full.player.block == 11 and full.enemies.all(func(enemy): return enemy.status.weak == 1)
		and full.piles.hand.size() == 2)
	var prior := Run.new(42, [], 3, 0, Characters.PEALWORK_REWARDS_VERSION, Characters.STARREADER)
	var current := Run.new(42, [], 3, 0, Characters.ALIGNMENT_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v109 adds exactly eight Starreader offers beside the same starter and map", old_pool.size() == 58 and added.size() == 8
		and prior.initial_deck == current.initial_deck and added.all(func(id): return id in Content.deck_presets().alignment)
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v109 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.PEALWORK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.ALIGNMENT_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().alignment, 3, 0, Characters.ALIGNMENT_REWARDS_VERSION, Characters.STARREADER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.PEALWORK_REWARDS_VERSION
	_check("v108 rejects a version 109 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v109 campaign fight with Aligned cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "aligned"))

func _verify_vigil_campaign(run: RefCounted, rules: RefCounted) -> void:
	var prior := Run.new(42, [], 3, 0, Characters.SILKEN_RHYTHM_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var cards := Content.cards(OLD)
	var deck: Array = Content.deck_presets().astralvigil
	var added: Array = run._reward_pool().filter(func(id): return id not in old_pool)
	_check("v37 adds six Starreader offers and keeps the starter and neutrals",
		old_pool.size() == 28 and added.size() == 6 and prior.initial_deck == run.initial_deck
		and added.all(func(id): return id in deck and cards[id].introduced_in == Characters.ASTRAL_VIGIL_REWARDS_VERSION)
		and prior._draftable_cards(Characters.NEUTRAL) == run._draftable_cards(Characters.NEUTRAL))
	var campaign := Run.new(42, ["starAstralVigil", "starPaleWick"], 3, 0, Run.VERSION, Characters.STARREADER)
	var old := Snapshot.take(campaign)
	old.version = Characters.SILKEN_RHYTHM_REWARDS_VERSION
	_check("v36 rejects a v37 card in its starter journal", not Snapshot.restore(old).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var fight: Dictionary = rules.start(campaign.combat_options())
	_play(rules, fight, "starAstralVigil")
	_play(rules, fight, "starPaleWick")
	rules.dispatch(fight, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(campaign, fight.commands))
	_check("The active campaign restores Vigil's exact guard, turn and Omen events",
		fight.player.block == 4 and fight.energy == 4 and fight.piles.powers[0].omenGuardTurn == fight.turn
		and restored.ok and restored.run.state == campaign.state and restored.combat == fight)

func _exercise_screen() -> void:
	var save_path := "user://test-starreader-%d.dat" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	screen.save_path = save_path
	screen.ledger_path = ""
	root.add_child(screen)
	await process_frame
	var index := Characters.IDS.find(Characters.STARREADER)
	screen.character_picker.select(index)
	screen.character_picker.item_selected.emit(index)
	# The Omen checks below need a run from before the Orrery (version 136), which still deals Omen cards.
	screen.run = Run.new(int(screen.run.state.seed), [], Campaign.ACTS.size(), 0, Characters.STAR_ORRERY_VERSION - 1,
		Characters.STARREADER)
	screen.cards = Content.cards(screen.run.state.version)
	screen._render()
	screen.route_tiles[screen.run.legal_rooms()[0]].pressed.emit()
	await process_frame
	var battle = screen.battle
	var mounted: bool = battle != null and battle.stage.hero.name == "Starreader" \
		and battle.stage.hero.has_node("Body/Astrolabe") and battle.omen_label.text == "OMENS  —"
	_check("character picker loads the 3D Starreader and Omen HUD", mounted)
	if mounted:
		var queued: Dictionary = battle.rules.view(battle.combat)
		queued.omens = [{"target": -1, "far": true, "wait": 1, "effects": [{"kind": "energy", "amount": 2}]},
			{"target": -1, "effects": [{"kind": "energy", "amount": 1}]}]
		battle._render_omens(queued)
		_check("the Omen panel marks only the Far Omen as two dawns away", "in 2 dawns" in battle.omen_label.text
			and battle.omen_label.tooltip_text.count("in 2 dawns") == 1 and "behind the others" in battle.omen_label.tooltip_text)
		battle._render()
		_check("a Far Omen card is labelled as one", battle.effect_text(battle.card_definitions.starDeepWard.effects, battle.card_definitions).contains("Far Omen")
			and not battle.effect_text(battle.card_definitions.starRise.effects, battle.card_definitions).contains("Far Omen"))
		for _turn in range(2):
			for card in battle.rules.view(battle.combat).hand:
				if card.card not in ["starRise", "starShelter"]:
					continue
				battle._on_card_pressed(card.uid)
				if card.target:
					battle._on_enemy_pressed(0)
				break
			if not battle.combat.omens.is_empty():
				break
			battle._end_turn()
		var expected: Dictionary = battle.combat.duplicate(true)
		var label: String = battle.omen_label.text
		_check("the Omen HUD exposes the pending effect", not expected.omens.is_empty() and label.begins_with("OMENS  1"))
		screen.queue_free()
		await process_frame
		screen = ActScene.instantiate()
		screen.save_path = save_path
		screen.ledger_path = ""
		root.add_child(screen)
		await process_frame
		battle = screen.battle
		var recovered: bool = battle != null and battle.combat == expected \
			and battle.omen_label.text == label and battle.stage.hero.name == "Starreader"
		_check("the active autosave restores the exact Omen queue and 3D rig", recovered)
		if recovered:
			battle._end_turn()
			_check("the restored Omen resolves once on the next turn",
				battle.combat.omens.is_empty() and battle.combat.events.any(func(event): return event.kind == "omen_resolve"))
			for id in ["starMorningEdge", "starReckoning"]:
				battle.combat.piles.hand.append({"card": id, "upgraded": false, "uid": 800 + battle.combat.piles.hand.size()})
			battle._render_hand(battle.rules.view(battle.combat))
			var shown: Array = battle.hand_row.get_children().filter(func(node): return not node.is_queued_for_deletion())
			_check("the hand marks Fulfilled cards and shows Star Reckoning's bonus", battle.combat.omensKept == 1
				and shown[-2].ready_keyword == "Fulfilled" and "Omens resolved this turn: 1. Bonus now: +4 damage." in shown[-1].tooltip_text)
			battle.combat.piles.hand.resize(battle.combat.piles.hand.size() - 2)
			for _turn in range(18):
				if battle.combat.result != null:
					break
				battle._end_turn()
			await create_timer(0.9).timeout
			_check("Starreader defeat reaches its death pose", battle.combat.result == "defeat"
				and battle.stage.home[battle.stage.hero].dead)
	screen.queue_free()
	Save.remove(save_path)

func _drawn(fight: Dictionary, count := 2) -> void:
	for index in range(count):
		fight.piles.draw.append({"card": "starWard", "upgraded": false, "uid": 950 + index})

func _verify_lodestar(rules: RefCounted) -> void:
	var low := _sky_fight(rules, ["starLowStar", "starLowStar"])
	var energy: int = low.energy
	_check("Low Star is free and hits for 3 when no Omen has resolved", _play(rules, low, "starLowStar", 0)
		and low.energy == energy and low.enemies[0].hp == 57 and _events(low, "fulfilled").is_empty())
	low.omensKept = 1
	_check("Low Star previews its Fulfilled hit", rules.preview(low, _hand(rules, low, "starLowStar"), 0).map(func(hit): return hit.amount) == [3, 4])
	_check("Low Star hits for 3 and 4 once an Omen has resolved", _play(rules, low, "starLowStar", 0) and low.enemies[0].hp == 50)

	var lamps := [_seeded(rules, ["starHarborLamp"], 1), _seeded(rules, ["starHarborLamp"], 2)]
	_check("Harbor Lamp gives 6 Block, and refunds its Energy with two Omens waiting",
		lamps.all(func(fight): return _play(rules, fight, "starHarborLamp"))
		and lamps[0].player.block == 6 and lamps[0].energy == 11 and lamps[1].player.block == 6 and lamps[1].energy == 12)

	var meteor := _sky_fight(rules, ["starSlowMeteor"], "rookery")
	_play(rules, meteor, "starSlowMeteor", 0)
	_check("Slow Meteor hits one enemy for 5 and sets a Far Omen", meteor.enemies[0].hp == 55 and meteor.enemies[1].hp == 60
		and meteor.omens.size() == 1 and meteor.omens[0].effects == [{"kind": "area", "amount": 8}])
	meteor.player.block = 99
	rules.dispatch(meteor, {"type": "end"})
	var first_dawn := _events(meteor, "damage").filter(func(event): return event.target >= 0 and event.amount + event.absorbed == 8).size()
	_check("the Far Omen waits through the first dawn", first_dawn == 0 and meteor.omens.size() == 1)
	meteor.player.block = 99
	var seen: int = meteor.events.size()
	rules.dispatch(meteor, {"type": "end"})
	var expected := 6 if meteor.player.status.get("weak", 0) > 0 else 8
	_check("and hits every enemy for 8 at the second, less while Weak", meteor.omens.is_empty()
		and meteor.events.slice(seen).filter(func(event): return (event.kind == "damage" and event.target >= 0
			and event.amount + event.absorbed == expected)).size() == 2)

	var dark := _seeded(rules, ["starLamplighter"], 0)
	_drawn(dark)
	_check("Lamplighter with no Omen waiting or resolved gives 5 Block and draws nothing", _play(rules, dark, "starLamplighter")
		and dark.player.block == 5 and dark.piles.hand.is_empty() and _events(dark, "fulfilled").is_empty())
	var waiting := _seeded(rules, ["starLamplighter"], 1)
	_drawn(waiting)
	_check("with an Omen waiting it draws 1 but gains no more Block", _play(rules, waiting, "starLamplighter")
		and waiting.player.block == 5 and waiting.piles.hand.size() == 1 and waiting.omens.size() == 1)
	var kept := _seeded(rules, ["starLamplighter"], 0)
	_drawn(kept)
	kept.omensKept = 1
	_check("with an Omen resolved this turn it gains 5 more Block but draws nothing", _play(rules, kept, "starLamplighter")
		and kept.player.block == 10 and kept.piles.hand.is_empty())
	var both := _seeded(rules, ["starLamplighter"], 1)
	_drawn(both)
	both.omensKept = 1
	_check("with both it gains 10 Block and draws 1", _play(rules, both, "starLamplighter")
		and both.player.block == 10 and both.piles.hand.size() == 1)
	var tally := _seeded(rules, ["starNightTally"], 0)
	_drawn(tally)
	energy = tally.energy
	_check("Night Tally alone is free, gives 3 Block, sets a Far Omen and draws nothing", _play(rules, tally, "starNightTally")
		and tally.energy == energy and tally.player.block == 3 and tally.omens.size() == 1 and tally.piles.hand.is_empty())
	var tallied := _seeded(rules, ["starNightTally"], 1)
	_drawn(tallied)
	_check("its own Far Omen makes the second, so it draws 2", _play(rules, tallied, "starNightTally")
		and tallied.piles.hand.size() == 2 and tallied.omens.size() == 2)
	for _dawn in range(2):
		tally.player.block = 99
		rules.dispatch(tally, {"type": "end"})
	_check("Night Tally's Far Omen gives 1 Energy at the second dawn", tally.omens.is_empty() and tally.energy == 4)

	var volleys := [_sky_fight(rules, ["starDaybreakVolley"], "rookery"), _sky_fight(rules, ["starDaybreakVolley"], "rookery")]
	volleys[1].omensKept = 1
	_check("Daybreak Volley hits every enemy for 9, and 9 more once an Omen has resolved",
		volleys.all(func(fight): return _play(rules, fight, "starDaybreakVolley"))
		and volleys[0].enemies.all(func(enemy): return enemy.hp == 51) and volleys[1].enemies.all(func(enemy): return enemy.hp == 42))

	var closed := _seeded(rules, ["starSkyUnbound"], 0)
	_drawn(closed)
	_check("Sky Unbound with no Omen waiting gains and draws nothing, then Exhausts", _play(rules, closed, "starSkyUnbound")
		and closed.energy == 11 and closed.piles.hand.is_empty() and closed.piles.exhaust.size() == 1)
	var unbound := _seeded(rules, ["starSkyUnbound"], 2)
	_drawn(unbound)
	_check("Sky Unbound releases every Omen, then gains 1 Energy and draws 2", _play(rules, unbound, "starSkyUnbound")
		and unbound.omens.is_empty() and unbound.player.block == 2 and unbound.energy == 12 and unbound.piles.hand.size() == 2)

	var better := _seeded(rules, [{"card": "starLowStar", "upgraded": true}, {"card": "starHarborLamp", "upgraded": true},
		{"card": "starSlowMeteor", "upgraded": true}, {"card": "starNightTally", "upgraded": true}], 0)
	better.enemies[0].hp = 200
	better.omensKept = 1
	_play(rules, better, "starLowStar", 0)
	_play(rules, better, "starHarborLamp")
	_play(rules, better, "starSlowMeteor", 0)
	_play(rules, better, "starNightTally")
	_check("upgraded Low Star hits 5 and 5, Harbor Lamp gives 9, Slow Meteor hits 7 and sets 11, Night Tally gives 6",
		better.enemies[0].hp == 200 - 10 - 7 and better.player.block == 15 and better.omens[0].effects == [{"kind": "area", "amount": 11}])
	var bright := _seeded(rules, [{"card": "starLamplighter", "upgraded": true}], 1)
	_drawn(bright)
	bright.omensKept = 1
	_check("Lamplighter+ gives 7 and 7 Block and still draws 1", _play(rules, bright, "starLamplighter") and bright.player.block == 14
		and bright.piles.hand.size() == 1)
	var louder := _sky_fight(rules, [{"card": "starDaybreakVolley", "upgraded": true}], "rookery")
	louder.omensKept = 1
	_check("Daybreak Volley+ hits every enemy for 12 and 11", _play(rules, louder, "starDaybreakVolley")
		and louder.enemies.all(func(enemy): return enemy.hp == 37))
	var free := _seeded(rules, [{"card": "starSkyUnbound", "upgraded": true}], 1)
	_drawn(free)
	energy = free.energy
	_check("Sky Unbound+ costs 0, still gains 1 Energy and draws 2, and Exhausts", _play(rules, free, "starSkyUnbound")
		and free.energy == energy + 1 and free.piles.hand.size() == 2 and free.piles.exhaust.size() == 1)
	var later := _seeded(rules, ["starSkyUnbound"], 0)
	_drawn(later)
	later.omensKept = 1
	_check("Sky Unbound with no Omen waiting still pays if one resolved earlier this turn", _play(rules, later, "starSkyUnbound")
		and later.energy == 12 and later.piles.hand.size() == 2)
	var harbor := _seeded(rules, [{"card": "starHarborLamp", "upgraded": true}, {"card": "starNightTally", "upgraded": true}], 2)
	_drawn(harbor)
	_play(rules, harbor, "starHarborLamp")
	_play(rules, harbor, "starNightTally")
	_check("upgraded Harbor Lamp and Night Tally keep their Aligned Energy and draw", harbor.energy == 12
		and harbor.player.block == 15 and harbor.piles.hand.size() == 2)

	var aims := _sky_fight(rules, ["starLowStar", "starHarborLamp", "starSlowMeteor", "starLamplighter", "starNightTally", "starDaybreakVolley", "starSkyUnbound"])
	aims.piles.hand.append_array(aims.piles.draw)
	aims.piles.draw = []
	_check("Low Star and Slow Meteor need a target and the others do not",
		["starLowStar", "starSlowMeteor"].all(func(id): return _hand(rules, aims, id).target)
		and ["starHarborLamp", "starLamplighter", "starNightTally", "starDaybreakVolley", "starSkyUnbound"].all(func(id): return not _hand(rules, aims, id).target))
	var costs := Content.cards(OLD)
	_check("the Lodestar cards cost what they say", ["starLowStar", "starHarborLamp", "starSlowMeteor", "starLamplighter", "starNightTally",
		"starDaybreakVolley", "starSkyUnbound"].map(func(id): return costs[id].cost) == [0, 1, 1, 1, 0, 2, 1])

	var prior := Run.new(42, [], 3, 0, Characters.ECLOSION_REWARDS_VERSION, Characters.STARREADER)
	var current := Run.new(42, [], 3, 0, Characters.LODESTAR_REWARDS_VERSION, Characters.STARREADER)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v114 adds exactly seven Starreader offers beside the same starter and map", old_pool.size() == 66 and added.size() == 7
		and prior.initial_deck == current.initial_deck and added.all(func(id): return id in Content.deck_presets().lodestar)
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER]:
		_check("v114 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.ECLOSION_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.LODESTAR_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().lodestar, 3, 0, Characters.LODESTAR_REWARDS_VERSION, Characters.STARREADER)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.ECLOSION_REWARDS_VERSION
	_check("v113 rejects a version 114 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v114 campaign fight with Lodestar cards restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind in ["fulfilled", "aligned"]))
