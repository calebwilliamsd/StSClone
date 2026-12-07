extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, encounter := "corroded") -> Dictionary:
	return {"seed": 42, "encounter": encounter, "character": Characters.GLASSWRIGHT,
		"deck": deck, "relics": ["bankedCrucible"]}

func _hand(rules: RefCounted, combat: Dictionary, id: String) -> Dictionary:
	for card in rules.view(combat).hand:
		if card.card == id:
			return card
	return {}

func _play(rules: RefCounted, combat: Dictionary, id: String, target: int = -1) -> bool:
	var card := _hand(rules, combat, id)
	return not card.is_empty() and rules.dispatch(combat, {"type": "play", "uid": card.uid, "target": target}).ok

func _initialize() -> void:
	var rules := Rules.new()
	var cards := Content.cards()
	var glass_cards := cards.keys().filter(func(id): return cards[id].get("character") == Characters.GLASSWRIGHT)
	_check("36 Glasswright cards and the 10-card starter are registered", rules.validation_error.is_empty()
		and glass_cards.size() == 36 and Content.starting_deck(Characters.GLASSWRIGHT).size() == 10)
	_check("combat setup rejects another character's cards and exclusive relic",
		not rules.setup_error(_options(["bellHammer"])).is_empty()
		and not rules.setup_error({"seed": 42, "encounter": "corroded", "deck": ["bellHammer"],
			"relics": ["bankedCrucible"]}).is_empty())
	var options := _options(["glassKilnTap", "glassKilnTap", "glassApron"])
	var combat := rules.start(options)
	_check("Banked Crucible grants exactly 2 Heat and the Glasswright starts at 60 HP",
		combat.player.name == "The Glasswright" and combat.player.hp == 60 and combat.player.heat == 2
		and combat.relicUsed.bankedCrucible)
	var tap := _hand(rules, combat, "glassKilnTap")
	var before := combat.duplicate(true)
	var forecast := rules.preview(combat, tap, 0)
	_check("ready Temper previews both hits without changing live state",
		forecast.size() == 2 and forecast[0].amount == 5 and forecast[1].amount == 5 and combat == before)
	_check("a duplicate click without a target cannot spend Heat",
		not rules.dispatch(combat, {"type": "play", "uid": tap.uid}).ok and combat == before)
	_check("Kiln Tap spends two Heat for two hits", _play(rules, combat, "glassKilnTap", 0)
		and combat.enemies[0].hp == 28 and combat.player.heat == 0 and combat.energy == 2)
	_check("untempered Kiln Tap still hits once", _play(rules, combat, "glassKilnTap", 0)
		and combat.enemies[0].hp == 23 and combat.player.heat == 0 and combat.energy == 1)
	_play(rules, combat, "glassApron")
	rules.dispatch(combat, {"type": "end"})
	_check("Heat survives the turn, and replay restores it exactly", combat.player.heat == 1
		and combat.player.hp == 57 and rules.replay(options, combat.commands) == combat)
	_check("a new encounter starts with the relic charge", rules.start(options).player.heat == 2)

	var heat_options := _options([{"card": "glassStokeSleeve", "upgraded": true},
		"glassStokeSleeve", "glassFurnaceJet"], "rookery")
	var heat := rules.start(heat_options)
	_play(rules, heat, "glassStokeSleeve")
	_play(rules, heat, "glassStokeSleeve")
	_check("Heat caps at six", heat.player.heat == 6)
	_check("tempered area damage needs no target and reaches both enemies", _play(rules, heat, "glassFurnaceJet")
		and heat.player.heat == 3 and heat.enemies[0].hp == 12 and heat.enemies[1].hp == 17)
	var order := rules.start(_options(["glassAnneal", "glassBrightSeam", "glassApron"]))
	_check("Anneal uses its own Heat before resolving Strength", _play(rules, order, "glassAnneal")
		and order.player.heat == 0 and order.player.status.strength == 3 and order.piles.powers.size() == 1)
	var seam := rules.start(_options(["glassBrightSeam"]))
	_check("Bright Seam applies Vulnerable before its bonus hit", _play(rules, seam, "glassBrightSeam", 0)
		and seam.enemies[0].hp == 30 and seam.enemies[0].status.vulnerable == 2 and seam.player.heat == 0)
	var shell := rules.start(_options([{"card": "glassRefractory", "upgraded": true}, "glassStokeSleeve"]))
	_play(rules, shell, "glassStokeSleeve")
	_check("upgraded Shell spends less Heat and grants persistent Dexterity", _play(rules, shell, "glassRefractory")
		and shell.player.block == 13 and shell.player.status.dexterity == 3 and shell.player.heat == 1)
	var malformed := cards.duplicate(true)
	malformed.glassKilnTap.effects[1].effects.append({"kind": "temper", "amount": 1, "effects": [{"kind": "draw", "amount": 1}]})
	_check("nested Temper content is rejected", not Rules.new(malformed).validation_error.is_empty())
	var guard_options := _options(["glassUndercut", "glassUndercut"], "carillon_trial")
	var guard := rules.start(guard_options)
	rules.dispatch(guard, {"type": "end"})
	var before_strip := guard.duplicate(true)
	var strip := rules.preview(guard, _hand(rules, guard, "glassUndercut"), 0)
	_check("Undercut previews both seven-Block removals without touching HP or live state", guard == before_strip
		and strip == [{"kind": "strip_block", "target": 0, "amount": 0, "absorbed": 7},
			{"kind": "strip_block", "target": 0, "amount": 0, "absorbed": 7}])
	var accepted := _play(rules, guard, "glassUndercut", 0)
	var strip_events: Array = guard.events.slice(before_strip.events.size())
	_check("tempered Undercut spends Heat, breaks the guard once and deals no HP damage", accepted
		and guard.enemies[0].hp == 108 and guard.enemies[0].block == 0 and guard.player.heat == 0
		and strip_events.filter(func(event): return event.kind == "guard_break").size() == 1
		and not strip_events.any(func(event): return event.kind == "damage"))
	rules.dispatch(guard, {"type": "end"})
	_check("the interrupted turn preserves HP and replays exactly", guard.player.hp == 60
		and rules.replay(guard_options, guard.commands) == guard)
	var cold_guard := rules.start(_options(["glassUndercut"], "carillon_trial").merged({"relics": []}, true))
	rules.dispatch(cold_guard, {"type": "end"})
	_check("cold Undercut leaves half the guard standing", _play(rules, cold_guard, "glassUndercut", 0)
		and cold_guard.enemies[0].block == 7 and rules.view(cold_guard).enemies[0].intent.kind == "charged_attack")
	rules.dispatch(cold_guard, {"type": "end"})
	_check("a partial strip leaves the full 34-HP attack", cold_guard.player.hp == 26)
	var afterglow := rules.start(_options(["glassAfterglow"]).merged({"hp": 48, "maxHp": 60}, true))
	_check("Afterglow gives eight Block, heals three, and exhausts", _play(rules, afterglow, "glassAfterglow")
		and afterglow.player.block == 8 and afterglow.player.hp == 51 and afterglow.piles.exhaust.size() == 1)
	var umbrella := rules.start(_options(["glassUmbrella"], "rookery"))
	_check("Glass Umbrella blocks and sends four damage to each enemy", _play(rules, umbrella, "glassUmbrella")
		and umbrella.player.block == 6 and umbrella.enemies[0].hp == 18 and umbrella.enemies[1].hp == 23)
	var mold := rules.start(_options(["glassSetMold", "glassRivetLens", "glassFilament"]))
	_check("Set the Mold can use its own Heat to grant two Strength and Dexterity", _play(rules, mold, "glassSetMold")
		and mold.player.heat == 0 and mold.player.status.strength == 2 and mold.player.status.dexterity == 2)
	_check("Rivet Lens trades HP for an attack and Heat", _play(rules, mold, "glassRivetLens", 0)
		and mold.player.hp == 58 and mold.player.heat == 2 and mold.enemies[0].hp == 29)
	_check("Filament converts that Heat to Block with Dexterity", _play(rules, mold, "glassFilament", 0)
		and mold.player.block == 8 and mold.player.heat == 0 and mold.enemies[0].hp == 23)
	_verify_quench(rules)
	_verify_crucible_cards(rules)
	_verify_banked_heat(rules)
	_verify_waterline(rules)
	_verify_kiln_reserve(rules)
	_verify_kiln_reserve_attacks(rules)

	var campaign := Run.new(42, [], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	_check("campaign selects the character deck, relic and HP", campaign.character_id() == Characters.GLASSWRIGHT
		and campaign.state.deck == Content.starting_deck(Characters.GLASSWRIGHT)
		and campaign.state.relics == ["bankedCrucible"] and campaign.state.hp == 60)
	_check("starter relic is unavailable to the Bellkeeper loot pool", not Run.new(42)._available_relics().has("bankedCrucible"))
	_check("reward pool contains only Glasswright cards outside the base attack and skill",
		campaign._reward_pool().size() == 34 and campaign._reward_pool().all(func(id): return id in glass_cards)
		and "glassScore" not in campaign._reward_pool() and "glassApron" not in campaign._reward_pool())
	var older := Run.new(42, [], 3, 0, Run.CHARACTER_VERSION, Characters.GLASSWRIGHT)
	_check("version 7 offers the original pool as an ordered subset", older._reward_pool().size() == 16
		and campaign._reward_pool().filter(func(id): return cards[id].get("introduced_in", 0) < Run.FORGEWORK_VERSION)
			== older._reward_pool())
	var previous := Run.new(42, [], 3, 0, Characters.STARREADER_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var original_pool: Array = previous._reward_pool()
	var crucible_run := Run.new(42, [], 3, 0, Characters.GLASSWRIGHT_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var additions := crucible_run._reward_pool().filter(func(id): return id not in original_pool)
	var crucible: Array = Content.deck_presets().crucible
	_check("v27 keeps 22 rewards while v28 adds six pool cards and keeps the same starter",
		original_pool.size() == 22 and additions.size() == 6 and previous.initial_deck == campaign.initial_deck
		and additions.all(func(id): return cards[id].introduced_in == Characters.GLASSWRIGHT_REWARDS_VERSION and id in crucible))
	_verify_reserve_campaign(campaign)
	var basin_snapshot := Snapshot.take(Run.new(42, ["glassBasin"], 3, 0, Run.VERSION, Characters.GLASSWRIGHT))
	_check("v28 accepts a campaign with Quench Basin", Snapshot.restore(basin_snapshot).ok)
	basin_snapshot.version = Characters.STARREADER_REWARDS_VERSION
	_check("v27 rejects the v28 card in its starting deck", not Snapshot.restore(basin_snapshot).ok)
	malformed = cards.duplicate(true)
	malformed.glassBasin.effects[-1].amount = Characters.HEAT_LIMIT + 1
	_check("Quench caps above the Heat limit are rejected", not Rules.new(malformed).validation_error.is_empty())
	var older_snapshot := Snapshot.take(older)
	older_snapshot.starting_deck.append("glassUndercut")
	_check("version 7 journals reject a version 8 card in the starting deck", not Snapshot.restore(older_snapshot).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var active := rules.start(campaign.combat_options())
	var active_options := campaign.combat_options()
	rules.dispatch(active, {"type": "end"})
	var snapshot := Snapshot.take(campaign, active.commands)
	var reopened := Snapshot.restore(snapshot)
	_check("character, starting relic and active Heat round-trip through the journal", reopened.ok
		and reopened.run.state == campaign.state and reopened.combat == active and active_options.character == Characters.GLASSWRIGHT)
	snapshot.character = Characters.BELLKEEPER
	_check("a character label cannot substitute another character's deck", not Snapshot.restore(snapshot).ok)
	var completed := campaign.state.duplicate(true)
	completed.result = "defeat"
	var ledger := Ledger.record(Ledger.fresh(), "glasswright-test", completed, "2026-12-03")
	_check("run history associates results with the correct character", Ledger.valid(ledger)
		and ledger.history[0].character == Characters.GLASSWRIGHT)
	print("Glasswright checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)

func _verify_quench(rules: RefCounted) -> void:
	var options := _options(["glassBasin"])
	var partial: Dictionary = rules.start(options)
	_check("Quench Basin converts two available Heat into four extra Block and replays",
		_play(rules, partial, "glassBasin") and partial.player.block == 10 and partial.player.heat == 0
		and partial.events.filter(func(event): return event.kind == "quench").map(func(event): return event.amount) == [2]
		and rules.replay(options, partial.commands) == partial)
	var cold: Dictionary = rules.start(options.merged({"relics": []}, true))
	_check("a cold Basin still grants base Block without a Quench event",
		_play(rules, cold, "glassBasin") and cold.player.block == 6 and cold.player.heat == 0
		and cold.events.all(func(event): return event.kind != "quench"))
	var hot: Dictionary = rules.start(_options([{"card": "glassBasin", "upgraded": true},
		{"card": "glassStokeSleeve", "upgraded": true}, "glassStokeSleeve", "glassPrismEdge"]))
	hot.player.status.dexterity = 2
	_play(rules, hot, "glassStokeSleeve")
	_play(rules, hot, "glassStokeSleeve")
	_check("Basin+ spends four of six Heat and applies Dexterity to each separate Block gain",
		hot.player.heat == 6 and _play(rules, hot, "glassBasin") and hot.player.block == 20 and hot.player.heat == 2)
	rules.dispatch(hot, {"type": "end"})
	_check("unspent Heat carries to the next turn and pays Prism Edge after its first hit",
		hot.player.heat == 2 and _play(rules, hot, "glassPrismEdge", 0) and hot.enemies[0].hp == 30
		and hot.player.heat == 0 and hot.player.status.strength == 2)

func _verify_crucible_cards(rules: RefCounted) -> void:
	var options := _options(["glassCinderEtch", "glassSunFurnace"])
	var scorch: Dictionary = rules.start(options)
	_check("Cinder Etch enables Sun Furnace's full Temper without spending Energy",
		_play(rules, scorch, "glassCinderEtch", 0) and scorch.energy == 3 and scorch.player.heat == 3
		and _play(rules, scorch, "glassSunFurnace", 0) and scorch.enemies[0].hp == 27
		and scorch.enemies[0].status.scorch == 4 and scorch.player.heat == 0)
	rules.dispatch(scorch, {"type": "end"})
	_check("the Scorch ticks on the enemy turn and the fight replays exactly",
		scorch.enemies[0].hp == 23 and scorch.enemies[0].status.scorch == 3 and rules.replay(options, scorch.commands) == scorch)
	var draft: Dictionary = rules.start(_options(["glassThroughdraft"]).merged({"relics": []}, true))
	_check("cold Throughdraft grants Block and Heat and pays no partial Temper",
		_play(rules, draft, "glassThroughdraft") and draft.energy == 2 and draft.player.heat == 2 and draft.player.block == 3
		and draft.events.all(func(event): return event.kind != "temper"))

func _verify_banked_heat(rules: RefCounted) -> void:
	var cold: Dictionary = rules.start(_options(["glassHeatSink"]).merged({"relics": []}, true))
	cold.player.status.dexterity = 2
	_check("Cold Heat Sink gains its base Block with Dexterity and gives no Heat bonus",
		_play(rules, cold, "glassHeatSink") and cold.player.block == 8 and cold.player.heat == 0
		and cold.events.all(func(event): return event.kind != "banked_heat"))
	var hot: Dictionary = rules.start(_options([{"card": "glassHeatSink", "upgraded": true},
		{"card": "glassStokeSleeve", "upgraded": true}, "glassBellowsPin", "glassKilnTap"]))
	_play(rules, hot, "glassStokeSleeve")
	_play(rules, hot, "glassBellowsPin")
	var block_before: int = hot.player.block
	hot.player.status.dexterity = 2
	_check("Heat Sink+ uses all six stored Heat without spending any and applies Dexterity once",
		_play(rules, hot, "glassHeatSink") and hot.player.block == block_before + 17 and hot.player.heat == 6
		and hot.events.any(func(event): return event.kind == "banked_heat" and event.amount == 6))
	_check("The preserved Heat remains available for a subsequent Temper",
		_play(rules, hot, "glassKilnTap", 0) and hot.enemies[0].hp == 28 and hot.player.heat == 4)

func _verify_waterline(rules: RefCounted) -> void:
	var options := _options(["glassWaterline", "glassHeatSink"])
	var cold: Dictionary = rules.start(options.merged({"relics": []}, true))
	_check("A cold Waterline gives five Block and neither spends nor draws",
		_play(rules, cold, "glassWaterline") and cold.player.block == 5
		and cold.events.all(func(event): return event.kind not in ["quench", "quench_draw"]))
	var partial: Dictionary = rules.start(options)
	partial.player.heat = 1
	_check("Waterline spends one Heat for two extra Block and skips its draw",
		_play(rules, partial, "glassWaterline") and partial.player.block == 7 and partial.player.heat == 0
		and partial.events.any(func(event): return event.kind == "quench" and event.amount == 1)
		and partial.events.all(func(event): return event.kind != "quench_draw"))
	var ready: Dictionary = rules.start(options)
	var sink: Dictionary = _hand(rules, ready, "glassHeatSink")
	_play(rules, ready, "glassHeatSink")
	var first_event: int = ready.events.size()
	var played := _play(rules, ready, "glassWaterline")
	var events: Array = ready.events.slice(first_event)
	_check("Waterline spends two Heat and draws the same Heat Sink after awarding Quench Block",
		played and ready.player.block == 17 and ready.player.heat == 0
		and _hand(rules, ready, "glassHeatSink").uid == sink.uid
		and events.map(func(event): return event.kind) == ["play", "block", "quench", "block", "quench_draw", "move"]
		and events[-2].amount == 1 and rules.replay(options, ready.commands) == ready)
	var hot: Dictionary = rules.start(_options([{"card": "glassWaterline", "upgraded": true},
		{"card": "glassStokeSleeve", "upgraded": true}, "glassBellowsPin"]))
	_play(rules, hot, "glassStokeSleeve")
	_play(rules, hot, "glassBellowsPin")
	hot.player.status.dexterity = 2
	_check("Waterline+ caps spending at three, applies Dexterity twice, and cannot draw itself",
		_play(rules, hot, "glassWaterline") and hot.player.block == 22 and hot.player.heat == 3
		and hot.events[-2].kind == "quench_draw" and hot.events[-2].amount == 0 and hot.piles.hand.is_empty())

func _verify_kiln_reserve(rules: RefCounted) -> void:
	var deck := ["glassKilnReserve", {"card": "glassKilnReserve", "upgraded": true}, "glassWaterline"]
	var options := _options(deck, "carillon_trial")
	var state: Dictionary = rules.start(options)
	var played := _play(rules, state, "glassKilnReserve") and _play(rules, state, "glassKilnReserve")
	_check("Kiln Reserve and its upgrade grant four Block apiece and no Heat on play",
		played and state.player.block == 8 and state.player.heat == 2
		and state.events.all(func(event): return event.kind != "opening_heat"))
	rules.dispatch(state, {"type": "end"})
	var opening: Array = state.events.filter(func(event): return event.kind == "opening_heat")
	_check("Two copies stack their gains before the first following turn is presented",
		state.player.heat == 5 and opening.size() == 2 and opening[0].amount + opening[1].amount == 3
		and state.events[-2].kind == "opening_heat" and state.events[-1].kind == "turn")
	rules.dispatch(state, {"type": "end"})
	rules.dispatch(state, {"type": "end"})
	opening = state.events.filter(func(event): return event.kind == "opening_heat")
	_check("Only real opening Heat increases are logged as stacking reaches the six-Heat cap",
		state.player.heat == 6 and opening.size() == 3 and opening[-1].amount == 1
		and state.result == null and rules.replay(options, state.commands) == state)
	var lethal: Dictionary = rules.start(_options(["glassKilnReserve"], "carillon_trial"))
	_play(rules, lethal, "glassKilnReserve")
	lethal.player.hp = 1
	lethal.player.status.poison = 1
	rules.dispatch(lethal, {"type": "end"})
	_check("Opening Poison can end combat before Kiln Reserve grants Heat",
		lethal.result == "defeat" and lethal.player.heat == 2
		and lethal.events.all(func(event): return event.kind != "opening_heat"))
	var definitions := Content.cards()
	definitions.glassWaterline.effects[1].draw_at = 4
	_check("Quench rejects a draw threshold above the amount it can spend", not Rules.new(definitions).validation_error.is_empty())
	definitions = Content.cards()
	definitions.glassHeatSink.effects[0].kind = "opening_heat"
	_check("Opening Heat requires a Power", not Rules.new(definitions).validation_error.is_empty())

func _verify_kiln_reserve_attacks(rules: RefCounted) -> void:
	var cold: Dictionary = rules.start(_options(["glassRunningBead"]).merged({"relics": []}, true))
	_check("Running Bead builds one Heat at zero and hits only once",
		_play(rules, cold, "glassRunningBead", 0) and cold.enemies[0].hp == 33 and cold.player.heat == 1)
	var ready: Dictionary = rules.start(_options(["glassRunningBead", "glassBellowsPin"]).merged({"relics": []}, true))
	var pin: Dictionary = _hand(rules, ready, "glassBellowsPin")
	rules.dispatch(ready, {"type": "end"})
	var played := _play(rules, ready, "glassBellowsPin")
	var forecast: Array = rules.preview(ready, _hand(rules, ready, "glassRunningBead"), 0)
	_check("Retained Bellows Pin costs no Energy, Exhausts, and primes Running Bead's two-hit preview",
		played and ready.energy == 3 and ready.player.block == 4 and ready.piles.exhaust[0].uid == pin.uid
		and forecast.map(func(hit): return hit.amount) == [5, 3] and _play(rules, ready, "glassRunningBead", 0)
		and ready.enemies[0].hp == 30 and ready.player.heat == 0)
	var group: Dictionary = rules.start(_options(["glassPrismQuake", "glassBellowsPin"], "rookery"))
	_play(rules, group, "glassBellowsPin")
	group.enemies[0].hp = 4
	forecast = rules.preview(group, _hand(rules, group, "glassPrismQuake"))
	_check("Prism Quake applies Vulnerable to survivors between its area hits",
		forecast.map(func(hit): return hit.amount) == [4, 5, 10] and _play(rules, group, "glassPrismQuake")
		and group.enemies[0].hp == 0 and group.enemies[0].status.vulnerable == 0
		and group.enemies[1].hp == 12 and group.enemies[1].status.vulnerable == 1 and group.player.heat == 0)

func _verify_reserve_campaign(campaign: RefCounted) -> void:
	var prior := Run.new(42, [], 3, 0, Characters.CINDERWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var presets := Content.deck_presets()
	var added: Array = campaign._reward_pool().filter(func(id): return id not in old_pool)
	var cards := Content.cards()
	_check("v35 adds six Glasswright offers beside the same starter and complete neutral pool",
		old_pool.size() == 28 and added.size() == 6 and prior.initial_deck == campaign.initial_deck
		and added.all(func(id): return id in presets.kilnreserve \
			and cards[id].introduced_in == Characters.KILN_RESERVE_REWARDS_VERSION)
		and prior._draftable_cards(Characters.NEUTRAL) == campaign._draftable_cards(Characters.NEUTRAL))
	var replayed := Run.new(42, ["glassKilnReserve", "glassHeatSink", "glassWaterline"], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(replayed)
	legacy.version = Characters.CINDERWORK_REWARDS_VERSION
	_check("v34 rejects a version 35 card in its starter journal", not Snapshot.restore(legacy).ok)
	replayed.enter(replayed.legal_rooms()[0])
	var rules := Rules.new()
	var combat := rules.start(replayed.combat_options())
	var played := _play(rules, combat, "glassKilnReserve") and _play(rules, combat, "glassHeatSink") \
		and _play(rules, combat, "glassWaterline")
	rules.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(replayed, combat.commands))
	_check("A v35 campaign restores both the powers pile and its exact Heat and Quench events",
		played and combat.player.heat == 1 and restored.ok and restored.run.state == replayed.state and restored.combat == combat)
