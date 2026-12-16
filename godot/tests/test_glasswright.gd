extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Snapshot = preload("res://scripts/campaign_snapshot.gd")
const Ledger = preload("res://scripts/campaign_ledger.gd")

const EXPECTED_CHECKS := 260
# These checks cover the cards that saved runs before the rework still use. test_glass_furnace.gd covers the new ones.
const OLD := Characters.GLASS_FURNACE_VERSION - 1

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
	var rules := Rules.new(Content.cards(OLD))
	var cards := Content.cards(OLD)
	# The Crucible cards (version 135) are checked in test_glass_crucible.gd.
	var glass_cards := cards.keys().filter(func(id): return cards[id].get("character") == Characters.GLASSWRIGHT \
		and not cards[id].get("combat_only", false) and not cards[id].get("crucible", false))
	_check("75 Glasswright cards and the 10-card starter are registered", rules.validation_error.is_empty()
		and glass_cards.size() == 75 and Content.starting_deck(Characters.GLASSWRIGHT).size() == 10)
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
	_verify_coldfire(rules)
	_verify_emberwork(rules)
	_verify_leadwork(rules)
	_verify_brimwork(rules)
	_verify_annealing(rules)
	_verify_kiln_reserve_attacks(rules)

	var campaign := Run.new(42, [], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	_check("campaign selects the character deck, relic and HP", campaign.character_id() == Characters.GLASSWRIGHT
		and campaign.state.deck == Content.starting_deck(Characters.GLASSWRIGHT, true, true, Run.VERSION)
		and campaign.state.relics == ["bankedCrucible"] and campaign.state.hp == 66)
	_check("starter relic is unavailable to the Bellkeeper loot pool", not Run.new(42)._available_relics().has("bankedCrucible"))
	# The pool before the Crucible (version 135) is the one these cards belong to.
	var pre_crucible := Run.new(42, [], 3, 0, Characters.BELL_TOWER_VERSION, Characters.GLASSWRIGHT)
	_check("reward pool contains only Glasswright cards outside the base attack and skill",
		pre_crucible._reward_pool().size() == 73 and pre_crucible._reward_pool().all(func(id): return id in glass_cards)
		and "glassScore" not in pre_crucible._reward_pool() and "glassApron" not in pre_crucible._reward_pool())
	var older := Run.new(42, [], 3, 0, Run.CHARACTER_VERSION, Characters.GLASSWRIGHT)
	_check("version 7 offers the original pool as an ordered subset", older._reward_pool().size() == 16
		and pre_crucible._reward_pool().filter(func(id): return cards[id].get("introduced_in", 0) < Run.FORGEWORK_VERSION)
			== older._reward_pool())
	var previous := Run.new(42, [], 3, 0, Characters.STARREADER_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var original_pool: Array = previous._reward_pool()
	var crucible_run := Run.new(42, [], 3, 0, Characters.GLASSWRIGHT_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var additions := crucible_run._reward_pool().filter(func(id): return id not in original_pool)
	var crucible: Array = Content.deck_presets().crucible
	_check("v27 keeps 22 rewards while v28 adds six pool cards and keeps the same starter",
		original_pool.size() == 22 and additions.size() == 6 and previous.initial_deck == pre_crucible.initial_deck
		and additions.all(func(id): return cards[id].introduced_in == Characters.GLASSWRIGHT_REWARDS_VERSION and id in crucible))
	_verify_reserve_campaign(Run.new(42, [], 3, 0, Characters.KILN_RESERVE_REWARDS_VERSION, Characters.GLASSWRIGHT))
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
	var hardy := Run.new(42, [], 3, 0, Characters.GLASSWRIGHT_VITALITY_VERSION, Characters.GLASSWRIGHT)
	var earlier := Run.new(42, [], 3, 0, Characters.GLASSWRIGHT_VITALITY_VERSION - 1, Characters.GLASSWRIGHT)
	_check("from version 117 the Glasswright starts at 66 HP, and older runs keep 60", hardy.state.hp == 66 and hardy.state.maxHp == 66
		and earlier.state.hp == 60 and earlier.state.maxHp == 60)
	_check("the extra starting HP is the Glasswright's alone", Characters.IDS.all(func(id): return (id == Characters.GLASSWRIGHT
		or Run.new(42, [], 3, 0, Characters.GLASSWRIGHT_VITALITY_VERSION, id).state.maxHp == Characters.profile(id).max_hp)))
	var restored := Snapshot.restore(Snapshot.take(hardy))
	_check("a version 117 Glasswright run restores at 66 HP", restored.ok and restored.run.state.maxHp == 66)
	# A script error ends a section early without failing it, so the count is checked too.
	_check("every Glasswright check ran", checks == EXPECTED_CHECKS - 1)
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
	var definitions := Content.cards(OLD)
	definitions.glassWaterline.effects[1].draw_at = 4
	_check("Quench rejects a draw threshold above the amount it can spend", not Rules.new(definitions).validation_error.is_empty())
	definitions = Content.cards(OLD)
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

func _warm(rules: RefCounted, deck: Array, heat: int, encounter := "corroded") -> Dictionary:
	var fight: Dictionary = rules.start(_options(deck, encounter))
	fight.player.heat = heat
	return fight

func _verify_coldfire(rules: RefCounted) -> void:
	var chisel := _warm(rules, ["glassColdChisel"], 0)
	_check("Cold Chisel previews and lands both hits with no Heat",
		rules.preview(chisel, _hand(rules, chisel, "glassColdChisel"), 0).map(func(hit): return hit.amount) == [8, 6]
		and _play(rules, chisel, "glassColdChisel", 0) and chisel.enemies[0].hp == 38 - 14)
	var warm_chisel := _warm(rules, ["glassColdChisel"], 1)
	_check("Cold Chisel hits once while any Heat is held", _play(rules, warm_chisel, "glassColdChisel", 0)
		and warm_chisel.enemies[0].hp == 30 and warm_chisel.player.heat == 1
		and warm_chisel.events.all(func(event): return event.kind != "cold"))
	var start := _warm(rules, ["glassColdStart", "glassColdStart"], 0)
	_play(rules, start, "glassColdStart")
	_check("Cold Start gives 9 Block and 2 Heat when Cold", start.player.block == 9 and start.player.heat == 2)
	_play(rules, start, "glassColdStart")
	_check("a second Cold Start gives only Block", start.player.block == 18 and start.player.heat == 2)
	var shard := _warm(rules, ["glassRadiantShard"], 6)
	_check("Radiant Shard adds held Heat to damage and keeps it", _play(rules, shard, "glassRadiantShard", 0)
		and shard.enemies[0].hp == 38 - 14 and shard.player.heat == 6)
	var kindle := _warm(rules, ["glassRekindle", "glassApron"], 2)
	_check("Rekindle doubles Heat for no Energy and Exhausts", _play(rules, kindle, "glassRekindle")
		and kindle.player.heat == 4 and kindle.energy == 3 and kindle.piles.exhaust.size() == 1)
	var capped := _warm(rules, [{"card": "glassRekindle", "upgraded": true}], 4)
	_play(rules, capped, "glassRekindle")
	_check("Rekindle+ gains 1 Heat first and stops at the cap", capped.player.heat == 6)
	var empty := _warm(rules, [{"card": "glassRekindle", "upgraded": true}], 0)
	_play(rules, empty, "glassRekindle")
	_check("Rekindle+ turns no Heat into 2", empty.player.heat == 2)
	var screen := _warm(rules, ["glassFrostedScreen"], 0, "rookery")
	_play(rules, screen, "glassFrostedScreen")
	_check("Frosted Screen weakens every enemy and gives 9 Block when Cold",
		screen.player.block == 9 and screen.enemies.all(func(enemy): return enemy.status.weak == 1))
	var flash := _warm(rules, ["glassFlashover"], 4, "rookery")
	_check("Flashover spends all Heat for 20 damage to every enemy", _play(rules, flash, "glassFlashover")
		and flash.player.heat == 0 and flash.enemies[0].hp == 22 - 20 and flash.enemies[1].hp == 27 - 20
		and flash.events.any(func(event): return event.kind == "vent" and event.amount == 4 and event.bonus == 12))
	var cold_flash := _warm(rules, ["glassFlashover"], 0, "rookery")
	_play(rules, cold_flash, "glassFlashover")
	_check("Flashover without Heat deals its base damage", cold_flash.enemies[0].hp == 14
		and cold_flash.events.all(func(event): return event.kind != "vent"))
	var forked: Dictionary = rules.start(_options(["glassFlashover", "glassApron"]).merged({"relics": ["annealingFork"]}, true))
	forked.player.heat = 4
	_play(rules, forked, "glassFlashover")
	_check("vented Heat counts as Heat spent", forked.tallies.annealingFork == 4)

	var options := _options(["glassCoolingRack", "glassSparkShower", "glassKilnTap", "glassKilnTap", "glassFlashover"], "rookery")
	var powers: Dictionary = rules.start(options)
	_play(rules, powers, "glassCoolingRack")
	_play(rules, powers, "glassSparkShower")
	_check("Temper powers do nothing when played", powers.player.block == 0 and powers.enemies[0].hp == 22
		and rules.view(powers).temper_guard == 5 and rules.view(powers).temper_blast == [5])
	rules.dispatch(powers, {"type": "end"})
	powers.player.heat = 4
	powers.player.block = 0
	var hp: Array = powers.enemies.map(func(enemy): return enemy.hp + enemy.block)
	_play(rules, powers, "glassKilnTap", 0)
	_check("the first Temper gives 5 Block and 5 damage to every enemy", powers.player.block == 5
		and powers.enemies[0].hp + powers.enemies[0].block == hp[0] - 15 and powers.enemies[1].hp + powers.enemies[1].block == hp[1] - 5)
	_play(rules, powers, "glassKilnTap", 1)
	_check("the second Temper deals damage again but gives no more Block", powers.player.block == 5
		and powers.enemies[0].hp + powers.enemies[0].block == hp[0] - 20 and not rules.view(powers).has("temper_guard"))
	var stacked: Dictionary = rules.start(_options(["glassSparkShower", {"card": "glassSparkShower", "upgraded": true}, "glassKilnTap"], "rookery"))
	stacked.energy = 9
	_play(rules, stacked, "glassSparkShower")
	_play(rules, stacked, "glassSparkShower")
	stacked.enemies[1].hp = 2
	stacked.enemies[0].hp = 13
	_play(rules, stacked, "glassKilnTap", 0)
	_check("two Showers stack and can win the fight", stacked.result == "victory")
	var missed: Dictionary = rules.start(_options(["glassSparkShower", "glassCoolingRack", "glassKilnTap"]).merged({"relics": []}, true))
	missed.energy = 9
	_play(rules, missed, "glassSparkShower")
	_play(rules, missed, "glassCoolingRack")
	_play(rules, missed, "glassKilnTap", 0)
	_check("a card that fails to Temper triggers neither power", missed.enemies[0].hp == 33 and missed.player.block == 0)
	var late: Dictionary = rules.start(_options(["glassCoolingRack", "glassKilnTap", "glassKilnTap"]))
	late.energy = 9
	late.player.heat = 4
	_play(rules, late, "glassKilnTap", 0)
	_play(rules, late, "glassCoolingRack")
	_play(rules, late, "glassKilnTap", 0)
	_check("Cooling Rack played after a Temper still answers the next one", late.player.block == 5)
	var husks: Dictionary = rules.start(_options(["glassSparkShower", "glassBafflePlate"], Campaign.EMBER_HUSKS).merged({"relics": []}, true))
	husks.energy = 9
	_play(rules, husks, "glassSparkShower")
	husks.player.heat = 2
	husks.player.hp = 1
	for enemy in husks.enemies:
		enemy.hp = 1
		enemy.block = 0
	_play(rules, husks, "glassBafflePlate")
	_check("sparks that burst Husks settle the fight without reviving anyone", husks.result != null
		and husks.actionQueue.is_empty() and (husks.result == "defeat") == (husks.player.hp == 0))
	for bad in [["glassColdChisel", {"kind": "cold", "effects": []}], ["glassFlashover", {"kind": "area_vent", "amount": 5, "bonus": 0}],
			["glassColdStart", {"kind": "temper_blast", "amount": 3}], ["glassRekindle", {"kind": "double_heat", "amount": 2}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s is rejected" % bad[1].kind, not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Content.VOCATION_RELICS_VERSION, Characters.GLASSWRIGHT)
	var current := Run.new(42, [], 3, 0, Characters.COLDFIRE_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v92 adds exactly eight Glasswright offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().coldfire) and prior.initial_deck == current.initial_deck
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.MOTHBINDER, Characters.STARREADER]:
		_check("v92 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Content.VOCATION_RELICS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.COLDFIRE_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().coldfire, 3, 0, Characters.COLDFIRE_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(campaign)
	legacy.version = Content.VOCATION_RELICS_VERSION
	_check("v91 rejects a version 92 card in its starter journal", not Snapshot.restore(legacy).ok)
	campaign.enter(campaign.legal_rooms()[0])
	var era := Rules.new(Content.cards(campaign.state.version))
	var combat: Dictionary = era.start(campaign.combat_options())
	for _step in range(40):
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
	_check("a v92 campaign fight restores exactly", restored.ok and restored.combat == combat)

func _verify_emberwork(rules: RefCounted) -> void:
	var flick := _warm(rules, ["glassEmberFlick", "glassCracklingEdge", "glassApron", "glassApron"], 0)
	flick.energy = 9
	flick.piles.draw = flick.piles.hand.filter(func(item): return item.card == "glassApron")
	flick.piles.hand = flick.piles.hand.filter(func(item): return item.card != "glassApron")
	var unlit: Dictionary = flick.duplicate(true)
	_play(rules, unlit, "glassCracklingEdge", 0)
	_check("Crackling Edge draws nothing when no enemy has Scorch", unlit.enemies[0].hp == 30 and unlit.piles.hand.size() == 1
		and unlit.events.all(func(event): return event.kind != "alight"))
	_check("Ember Flick hits for 5 and applies 2 Scorch", _play(rules, flick, "glassEmberFlick", 0)
		and flick.enemies[0].hp == 33 and flick.enemies[0].status.scorch == 2)
	_play(rules, flick, "glassCracklingEdge", 0)
	_check("Crackling Edge draws 1 when an enemy has Scorch", flick.enemies[0].hp == 25 and flick.piles.hand.size() == 1)
	var last_ember := _warm(rules, ["glassCracklingEdge", "glassApron"], 0, "rookery")
	last_ember.piles.draw = last_ember.piles.hand.filter(func(item): return item.card == "glassApron")
	last_ember.piles.hand = last_ember.piles.hand.filter(func(item): return item.card != "glassApron")
	last_ember.enemies[0].hp = 5
	last_ember.enemies[0].status.scorch = 3
	_play(rules, last_ember, "glassCracklingEdge", 0)
	_check("Crackling Edge still draws when it kills the only burning enemy", last_ember.enemies[0].hp == 0 and last_ember.piles.hand.size() == 1)
	var embers: int = flick.enemies[0].hp
	rules.dispatch(flick, {"type": "end"})
	_check("a burn is reported as Scorch, not Poison", flick.events.filter(func(event): return event.get("status", "") == "scorch").size() == 1
		and flick.events.all(func(event): return event.get("status", "") != "poison"))
	_check("Scorch burns for its value and fades by 1", flick.enemies[0].hp == embers - 2 and flick.enemies[0].status.scorch == 1)

	var mitts := _warm(rules, ["glassKilnMitts", "glassKilnMitts", "glassSootVeil"], 0, "rookery")
	mitts.energy = 9
	_play(rules, mitts, "glassKilnMitts")
	_check("Kiln Mitts gives only Block with no Scorch in play", mitts.player.block == 7 and mitts.player.heat == 0)
	_play(rules, mitts, "glassSootVeil")
	_check("Soot Veil gives 6 Block and 2 Scorch to every enemy", mitts.player.block == 13
		and mitts.enemies.all(func(enemy): return enemy.status.scorch == 2))
	mitts.enemies[0].hp = 0
	mitts.enemies[1].status.scorch = 0
	_check("a fallen enemy's Scorch does not count for Alight", not Rules.any_scorched(mitts.enemies))
	mitts.enemies[1].status.scorch = 1
	_play(rules, mitts, "glassKilnMitts")
	_check("Kiln Mitts gives 2 Heat when Alight", mitts.player.block == 20 and mitts.player.heat == 2)

	var char_cold := _warm(rules, ["glassSlowChar"], 1)
	_play(rules, char_cold, "glassSlowChar", 0)
	var char_warm := _warm(rules, ["glassSlowChar"], 2)
	_play(rules, char_warm, "glassSlowChar", 0)
	_check("Slow Char gives 4 Block and 3 Scorch, or 5 after a Temper", char_cold.player.block == 4 and char_cold.enemies[0].status.scorch == 3 and char_cold.player.heat == 1
		and char_warm.enemies[0].status.scorch == 5 and char_warm.player.heat == 0)

	var flame := _warm(rules, ["glassDrawFlame", {"card": "glassDrawFlame", "upgraded": true}], 0)
	flame.enemies[0].status.scorch = 4
	_check("Draw the Flame previews 14 damage against 4 Scorch",
		rules.preview(flame, flame.piles.hand.filter(func(item): return not item.upgraded)[0], 0)[0].amount == 14)
	for item in flame.piles.hand.duplicate():
		rules.dispatch(flame, {"type": "play", "uid": item.uid, "target": 0})
	_check("Draw the Flame adds 2 per Scorch, or 3 upgraded, and leaves it there", flame.enemies[0].hp == 38 - 14 - 20
		and flame.enemies[0].status.scorch == 4)

	var sharp := _warm(rules, ["glassDrawFlame"], 0)
	sharp.enemies[0].status.scorch = 3
	sharp.enemies[0].status.vulnerable = 1
	sharp.player.status.strength = 2
	_check("Strength and Vulnerable apply after the Scorch bonus", _play(rules, sharp, "glassDrawFlame", 0) and sharp.enemies[0].hp == 38 - 21)

	var furnace := _warm(rules, ["glassBlowback"], 3, "rookery")
	_play(rules, furnace, "glassBlowback")
	_check("Blowback hits every enemy for 9 and applies 5 Scorch with 3 Heat", furnace.enemies[0].hp == 13
		and furnace.enemies[1].hp == 18 and furnace.enemies.all(func(enemy): return enemy.status.scorch == 5) and furnace.player.heat == 0)

	for copies in [1, 2]:
		var deck := []
		for _copy in range(copies):
			deck.append("glassEverlit")
		var kiln := _warm(rules, deck, 0, "rookery")
		kiln.energy = 9
		for _copy in range(copies):
			_play(rules, kiln, "glassEverlit")
		kiln.player.block = 99
		kiln.player.status.scorch = 3
		var before: Array = kiln.enemies.map(func(enemy): return enemy.hp)
		_check("the view reports Everlit Kiln", rules.view(kiln).scorch_hold)
		rules.dispatch(kiln, {"type": "end"})
		_check("Everlit Kiln x%d keeps enemy Scorch while yours fades" % copies, kiln.enemies[0].hp == before[0] - 2 * copies
			and kiln.enemies.all(func(enemy): return enemy.status.scorch == 2 * copies) and kiln.player.status.scorch == 2)
		kiln.enemies[0].hp = 1
		kiln.enemies[1].hp = 1
		rules.dispatch(kiln, {"type": "end"})
		_check("held Scorch can win the fight", kiln.result == "victory")
	var forged: Dictionary = rules.start(_options([{"card": "glassEverlit", "upgraded": true}]))
	_check("Everlit Kiln+ applies 4 Scorch", _play(rules, forged, "glassEverlit") and forged.energy == 2 and forged.enemies[0].status.scorch == 4)
	for case in [["glassEmberFlick", 30, 2, 0], ["glassCracklingEdge", 27, 0, 0], ["glassKilnMitts", 38, 0, 10],
			["glassSootVeil", 38, 2, 9], ["glassSlowChar", 38, 4, 6], ["glassBlowback", 26, 2, 0]]:
		var better := _warm(rules, [{"card": case[0], "upgraded": true}], 0)
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.enemies[0].status.scorch == case[2] and better.player.block == case[3])

	var mirror: Dictionary = rules.start(_options(["glassSootVeil"]))
	mirror.enemies[0]["reflux"] = 2
	_play(rules, mirror, "glassSootVeil")
	_check("a Reflux enemy returns the Scorch", mirror.player.status.scorch == 2)

	for bad in [["glassCracklingEdge", {"kind": "alight", "effects": []}], ["glassDrawFlame", {"kind": "attack_scorch", "amount": 5, "bonus": 0}],
			["glassEverlit", {"kind": "scorch_hold", "amount": 2}], ["glassKilnMitts", {"kind": "scorch_hold", "amount": 1}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s on %s is rejected" % [bad[1].kind, bad[0]], not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.COPPERWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var current := Run.new(42, [], 3, 0, Characters.EMBERWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v96 adds exactly eight Glasswright offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().emberwork) and prior.initial_deck == current.initial_deck
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.MOTHBINDER, Characters.STARREADER]:
		_check("v96 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.COPPERWORK_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.EMBERWORK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().emberwork, 3, 0, Characters.EMBERWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.COPPERWORK_REWARDS_VERSION
	_check("v95 rejects a version 96 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v96 campaign fight with Alight restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "alight"))

func _verify_leadwork(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var plain := _warm(rules, ["glassApron"], 0)
	plain.player.block = 99
	rules.dispatch(plain, end)
	_check("without Set, all Block is lost", plain.player.block == 0 and not rules.view(plain).has("set_block") and not plain.has("kept"))

	var pane := _warm(rules, ["glassThickPane", "glassLeadEdge"], 0)
	_play(rules, pane, "glassThickPane")
	_check("Thick Pane gives 7 Block and Set 6", pane.player.block == 7 and rules.view(pane).set_block == 6)
	_play(rules, pane, "glassLeadEdge", 0)
	_check("Leaded Edge deals 8 and adds Set 6", pane.enemies[0].hp == 30 and rules.view(pane).set_block == 12)
	pane.player.block = 99
	rules.dispatch(pane, end)
	_check("Set keeps Block up to its total, once", pane.player.block == 12 and rules.view(pane).kept == 12 and not rules.view(pane).has("set_block"))
	pane.player.block = 99
	rules.dispatch(pane, end)
	_check("used Set does not last another turn", pane.player.block == 0 and not rules.view(pane).has("kept"))

	var thin := _warm(rules, ["glassGreatPane"], 0)
	_play(rules, thin, "glassGreatPane")
	_check("Great Pane gives 15 Block and Set 15 for 2 Energy", thin.player.block == 15 and rules.view(thin).set_block == 15 and thin.energy == 1)
	var hit: int = rules.view(thin).enemies[0].intent.get("amount", 0) if rules.view(thin).enemies[0].intent.kind == "attack" else 0
	rules.dispatch(thin, end)
	_check("Set keeps only the Block that survived the enemies", thin.player.block == 15 - hit and thin.player.hp == 60)

	var shatter := _warm(rules, ["glassShatter", "glassShatter"], 0)
	_play(rules, shatter, "glassShatter", 0)
	_check("Shatter the Pane deals 7 with no Block", shatter.enemies[0].hp == 31 and shatter.events.all(func(event): return event.kind != "shatter"))
	shatter.player.block = 9
	_check("Shatter the Pane previews its Block", rules.preview(shatter, _hand(rules, shatter, "glassShatter"), 0)[0].amount == 16
		and shatter.player.block == 9)
	_play(rules, shatter, "glassShatter", 0)
	_check("Shatter the Pane turns 9 Block into 9 more damage", shatter.enemies[0].hp == 15 and shatter.player.block == 0)
	var capped := _warm(rules, ["glassShatter"], 0)
	capped.player.block = 30
	_play(rules, capped, "glassShatter", 0)
	_check("Shatter the Pane spends at most 14 Block", capped.enemies[0].hp == 17 and capped.player.block == 16)

	var cold := _warm(rules, ["glassDoublePane"], 1)
	_play(rules, cold, "glassDoublePane")
	var warm := _warm(rules, ["glassDoublePane"], 2)
	_play(rules, warm, "glassDoublePane")
	_check("Double Pane needs its Temper to Set", cold.player.block == 6 and not rules.view(cold).has("set_block")
		and warm.player.block == 11 and rules.view(warm).set_block == 8 and warm.player.heat == 0)

	var clear := _warm(rules, ["glassClearView", "glassApron"], 0)
	_play(rules, clear, "glassClearView")
	_check("Clear View gives no Heat without kept Block", clear.player.heat == 0 and clear.piles.exhaust.size() == 1 and clear.energy == 3)
	var seen := _warm(rules, ["glassClearView", "glassApron", "glassApron"], 0)
	seen["kept"] = 1
	seen.piles.draw = seen.piles.hand.filter(func(item): return item.card == "glassApron")
	seen.piles.hand = seen.piles.hand.filter(func(item): return item.card != "glassApron")
	_play(rules, seen, "glassClearView")
	_check("Clear View gives 2 Heat and a second card with kept Block", seen.player.heat == 2 and seen.piles.hand.size() == 2)

	var line := _warm(rules, ["glassLeadLine", "glassLeadLine"], 0)
	_play(rules, line, "glassLeadLine")
	_check("Lead Line gives 5 Block and Sets 6 at once", line.player.block == 5 and rules.view(line).set_block == 6)
	_play(rules, line, "glassLeadLine")
	for _turn in range(2):
		line.player.block = 99
		rules.dispatch(line, end)
		_check("two Lead Lines Set 12 every turn", line.player.block == 12 and rules.view(line).set_block == 12)

	# The same fight without the Power shows what Rose Window adds after the enemies act.
	var totals := []
	for panes in [0, 2]:
		var rose := _warm(rules, ["glassRoseWindow", "glassRoseWindow", "glassThickPane"], 0, "rookery")
		rose.energy = 9
		rose.player.status.strength = 3
		for _pane in range(panes):
			_play(rules, rose, "glassRoseWindow")
		_play(rules, rose, "glassThickPane")
		rose.player.block = 99
		rules.dispatch(rose, end)
		totals.append(rose.enemies.map(func(enemy): return enemy.hp + enemy.block))
		_check("%d Rose Windows leave the 6 kept Block in place" % panes, rose.player.block == 6
			and rose.events.filter(func(event): return event.kind == "kept_blast").size() == panes)
	_check("each Rose Window deals the 6 kept Block to every enemy, without Strength",
		totals[1] == totals[0].map(func(total): return total - 12))
	var bare := _warm(rules, ["glassRoseWindow"], 0)
	_play(rules, bare, "glassRoseWindow")
	var health: int = bare.enemies[0].hp
	rules.dispatch(bare, end)
	_check("Rose Window is silent with no kept Block", bare.enemies[0].hp == health)
	var wide := _warm(rules, ["glassRoseWindow", "glassGreatPane"], 0)
	_play(rules, wide, "glassRoseWindow")
	_play(rules, wide, "glassGreatPane")
	wide.player.block = 99
	wide.enemies[0].hp = 8
	rules.dispatch(wide, end)
	_check("Rose Window deals at most 8 and can win the fight", wide.enemies[0].hp == maxi(0, 8 - 8 + wide.enemies[0].block)
		and (wide.result == "victory") == (wide.enemies[0].hp == 0)
		and wide.events.any(func(event): return event.kind == "kept_blast" and event.amount == 8))

	var both := _warm(rules, ["glassLeadLine", "glassThickPane"], 0)
	both.player.status.dexterity = 2
	_play(rules, both, "glassLeadLine")
	_play(rules, both, "glassThickPane")
	_check("Power and card Set add together, and Dexterity changes only Block", rules.view(both).set_block == 12 and both.player.block == 16)
	both.player.block = 99
	rules.dispatch(both, end)
	_check("12 Set keeps 12 Block", both.player.block == 12)
	var fresh := _warm(rules, ["glassClearView", "glassThickPane", "glassApron"], 0)
	_play(rules, fresh, "glassThickPane")
	_play(rules, fresh, "glassClearView")
	_check("new Block does not count as kept", fresh.player.block == 7 and fresh.player.heat == 0)
	var strong := _warm(rules, ["glassShatter"], 0)
	strong.player.block = 5
	strong.player.status.strength = 2
	strong.enemies[0].status.vulnerable = 1
	var aim: Dictionary = _hand(rules, strong, "glassShatter")
	_check("Shatter the Pane needs a target", aim.target and not rules.dispatch(strong, {"type": "play", "uid": aim.uid, "target": -1}).ok)
	_play(rules, strong, "glassShatter", 0)
	_check("Strength and Vulnerable apply to Shatter the Pane", strong.enemies[0].hp == 38 - 21)
	var heavy := _warm(rules, [{"card": "glassShatter", "upgraded": true}], 0)
	heavy.player.block = 30
	heavy.enemies[0].hp = 99
	_play(rules, heavy, "glassShatter", 0)
	_check("Shatter the Pane+ spends at most 22 Block", heavy.enemies[0].hp == 99 - 31 and heavy.player.block == 8)
	var bright := _warm(rules, [{"card": "glassClearView", "upgraded": true}, "glassApron", "glassApron", "glassApron"], 0)
	bright.piles.draw = bright.piles.hand.filter(func(item): return item.card == "glassApron")
	bright.piles.hand = bright.piles.hand.filter(func(item): return item.card != "glassApron")
	_play(rules, bright, "glassClearView")
	_check("Clear View+ draws 2", bright.piles.hand.size() == 2)
	var tall := _warm(rules, [{"card": "glassGreatPane", "upgraded": true}, {"card": "glassRoseWindow", "upgraded": true}], 0)
	_play(rules, tall, "glassGreatPane")
	_play(rules, tall, "glassRoseWindow")
	_check("the view lists Rose Window+, and Great Pane+ costs 2", rules.view(tall).kept_blast == [12] and tall.energy == 0)
	# The trigger is called directly so that enemy actions cannot change the numbers.
	tall["kept"] = 20
	tall.enemies[0].block = 5
	rules._trigger_kept_blast(tall)
	_check("Rose Window+ deals 12 through enemy Block", tall.enemies[0].block == 0 and tall.enemies[0].hp == 38 - 7)
	tall.enemies[0].hp = 1
	tall.player.block = 99
	rules.dispatch(tall, end)
	_check("a Rose Window win ends the fight before the draw", tall.result == "victory" and tall.piles.hand.is_empty())

	var husks := _warm(rules, ["glassRoseWindow"], 0, Campaign.EMBER_HUSKS)
	_play(rules, husks, "glassRoseWindow")
	husks["kept"] = 1
	husks.player.block = 0
	husks.player.hp = 3
	for enemy in husks.enemies:
		enemy.hp = 1
	rules._trigger_kept_blast(husks)
	_check("Rose Window stops when a burst defeats you", husks.player.hp == 0 and husks.enemies[0].hp == 0 and husks.enemies[-1].hp == 1)

	for case in [["glassLeadEdge", 27, 0, 8], ["glassThickPane", 38, 10, 9], ["glassShatter", 29, 0, 0],
			["glassDoublePane", 38, 14, 12], ["glassLeadLine", 38, 7, 9], ["glassGreatPane", 38, 20, 20]]:
		var better := _warm(rules, [{"card": case[0], "upgraded": true}], 2)
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and rules.view(better).get("set_block", 0) == case[3])
	for bad in [["glassThickPane", {"kind": "set_block", "amount": 0}], ["glassShatter", {"kind": "attack_shatter", "amount": 6}],
			["glassClearView", {"kind": "kept", "effects": []}], ["glassRoseWindow", {"kind": "kept_blast", "amount": 0}],
			["glassLeadLine", {"kind": "turn_set", "amount": 0}]]:
		var definitions := Content.cards(OLD)
		definitions[bad[0]].effects[0] = bad[1]
		_check("malformed %s is rejected" % bad[1].kind, not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.CARD_BALANCE_VERSION, Characters.GLASSWRIGHT)
	var current := Run.new(42, [], 3, 0, Characters.LEADWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v101 adds exactly eight Glasswright offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().leadwork) and prior.initial_deck == current.initial_deck
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.MOTHBINDER, Characters.STARREADER]:
		_check("v101 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.CARD_BALANCE_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.LEADWORK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().leadwork, 3, 0, Characters.LEADWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.CARD_BALANCE_VERSION
	_check("v100 rejects a version 101 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v101 campaign fight with Set restores exactly", restored.ok and restored.combat == combat
		and combat.events.any(func(event): return event.kind == "kept_block"))

func _verify_brimwork(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var low := _warm(rules, ["glassMoltenLip"], 1)
	_check("Molten Lip below 3 Heat hits once and adds 1 Heat", _play(rules, low, "glassMoltenLip", 0)
		and low.enemies[0].hp == 38 - 6 and low.player.heat == 2 and low.events.all(func(event): return event.kind != "brim"))
	var lip := _warm(rules, ["glassMoltenLip"], 2)
	_check("Molten Lip's own Heat can bring it to Brimming, and nothing is spent", _play(rules, lip, "glassMoltenLip", 0)
		and lip.enemies[0].hp == 38 - 11 and lip.player.heat == 3 and lip.events.any(func(event): return event.kind == "brim" and event.amount == 3))
	var capped := _warm(rules, ["glassMoltenLip"], 6)
	_check("Molten Lip at the Heat limit keeps 6 Heat", _play(rules, capped, "glassMoltenLip", 0) and capped.player.heat == 6
		and capped.enemies[0].hp == 38 - 11)
	var preview := _warm(rules, ["glassMoltenLip"], 3)
	_check("Molten Lip previews its Brimming hit", rules.preview(preview, _hand(rules, preview, "glassMoltenLip"), 0).map(func(hit): return hit.amount) == [6, 5])
	var rod := _warm(rules, ["glassGatheringRod", "glassGatheringRod"], 1)
	_play(rules, rod, "glassGatheringRod")
	_check("Gathering Rod gives 6 Block below 3 Heat", rod.player.block == 6 and rod.player.heat == 2)
	_play(rules, rod, "glassGatheringRod")
	_check("a second Gathering Rod brims for 11 more Block", rod.player.block == 17 and rod.player.heat == 3)
	var punty := _warm(rules, ["glassHotPunty", "glassApron"], 2)
	punty.piles.draw = punty.piles.hand.filter(func(item): return item.card == "glassApron")
	punty.piles.hand = punty.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Hot Punty is free and draws while Brimming", _play(rules, punty, "glassHotPunty", 0) and punty.energy == 3
		and punty.enemies[0].hp == 34 and punty.piles.hand.size() == 1 and punty.player.heat == 2)
	var dull := _warm(rules, ["glassHotPunty", "glassApron"], 1)
	dull.piles.draw = dull.piles.hand.filter(func(item): return item.card == "glassApron")
	dull.piles.hand = dull.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Hot Punty draws nothing below 2 Heat", _play(rules, dull, "glassHotPunty", 0) and dull.piles.hand.is_empty())
	var coals := _warm(rules, ["glassBankedCoals"], 2)
	_check("Banked Coals is free and gives 1 Energy once it reaches 3 Heat", _play(rules, coals, "glassBankedCoals")
		and coals.player.heat == 3 and coals.energy == 4)
	var cool := _warm(rules, ["glassBankedCoals", "glassBankedCoals"], 0)
	_play(rules, cool, "glassBankedCoals")
	_check("Banked Coals from 0 Heat only adds 1 Heat", cool.player.heat == 1 and cool.energy == 3)
	cool.player.block = 99
	rules.dispatch(cool, end)
	_check("Banked Coals is retained", cool.piles.hand.any(func(item): return item.card == "glassBankedCoals"))
	var flood := _warm(rules, ["glassOverflow"], 3, "rookery")
	for enemy in flood.enemies:
		enemy.hp = 50
		enemy.block = 0
	_check("Overflow hits every enemy twice while Brimming", flood.enemies.size() > 1 and _play(rules, flood, "glassOverflow")
		and flood.enemies.all(func(enemy): return enemy.hp == 39) and flood.player.heat == 3)
	var wall := _warm(rules, ["glassCrucibleWall"], 3)
	_play(rules, wall, "glassCrucibleWall")
	_check("Crucible Wall Sets 6 Block while Brimming", wall.player.block == 9 and rules.view(wall).set_block == 6)
	var thin := _warm(rules, ["glassCrucibleWall"], 2)
	_play(rules, thin, "glassCrucibleWall")
	_check("Crucible Wall Sets nothing below 3 Heat", thin.player.block == 9 and not rules.view(thin).has("set_block"))
	var crown := _warm(rules, ["glassCrownGlass"], 4)
	crown.enemies[0].hp = 99
	_check("Crown Glass deals 16 and 12 more at 4 Heat", _play(rules, crown, "glassCrownGlass", 0) and crown.enemies[0].hp == 99 - 28)
	var shy := _warm(rules, ["glassCrownGlass"], 3)
	shy.enemies[0].hp = 99
	_check("Crown Glass hits once at 3 Heat", _play(rules, shy, "glassCrownGlass", 0) and shy.enemies[0].hp == 99 - 16)
	var gather := _warm(rules, ["glassFullGather", "glassApron", "glassApron"], 3)
	gather.piles.draw = gather.piles.hand.filter(func(item): return item.card == "glassApron")
	gather.piles.hand = gather.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Full Gather from 3 Heat fills to 6, gains 2 Energy and draws 1", _play(rules, gather, "glassFullGather")
		and gather.player.heat == 6 and gather.energy == 4 and gather.piles.hand.size() == 1 and gather.piles.exhaust.size() == 1)
	var short := _warm(rules, ["glassFullGather"], 2)
	_check("Full Gather from 2 Heat reaches only 4", _play(rules, short, "glassFullGather") and short.player.heat == 4 and short.energy == 2)
	var bell := Rules.new(Content.cards(OLD))
	var plain: Dictionary = bell.start(_options(["glassMoltenLip"]))
	plain.player.erase("heat")
	_check("Brimming never fires for a fighter without Heat", _play(bell, plain, "glassMoltenLip", 0) and plain.enemies[0].hp == 32)

	for case in [["glassMoltenLip", 38 - 16, 0, 0], ["glassGatheringRod", 38, 15, 0], ["glassHotPunty", 32, 0, 0],
			["glassOverflow", 38 - 14, 0, 0], ["glassCrucibleWall", 38, 12, 8], ["glassCrownGlass", 38 - 36, 0, 0]]:
		var better := _warm(rules, [{"card": case[0], "upgraded": true}], 5)
		_check("%s+ has its upgraded values" % case[0], _play(rules, better, case[0], 0) and better.enemies[0].hp == case[1]
			and better.player.block == case[2] and rules.view(better).get("set_block", 0) == case[3])
	var hotter := _warm(rules, [{"card": "glassBankedCoals", "upgraded": true}], 1)
	_check("Banked Coals+ adds 2 Heat and brims from 1", _play(rules, hotter, "glassBankedCoals") and hotter.player.heat == 3 and hotter.energy == 4)
	var fuller := _warm(rules, [{"card": "glassFullGather", "upgraded": true}], 3)
	_check("Full Gather+ costs 0", _play(rules, fuller, "glassFullGather") and fuller.player.heat == 6 and fuller.energy == 5)
	for bad in [{"kind": "brim", "amount": 0, "effects": [{"kind": "draw", "amount": 1}]},
			{"kind": "brim", "amount": 7, "effects": [{"kind": "draw", "amount": 1}]},
			{"kind": "brim", "amount": 3, "effects": []},
			{"kind": "brim", "amount": 3, "effects": [{"kind": "brim", "amount": 3, "effects": [{"kind": "draw", "amount": 1}]}]}]:
		var definitions := Content.cards(OLD)
		definitions["glassHotPunty"].effects[1] = bad
		_check("malformed Brimming %s is rejected" % str(bad.amount), not Rules.new(definitions).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Campaign.BELFRY_EVENTS_VERSION, Characters.GLASSWRIGHT)
	var current := Run.new(42, [], 3, 0, Characters.BRIMWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v106 adds exactly eight Glasswright offers beside the same starter and map", added.size() == 8
		and added.all(func(id): return id in Content.deck_presets().brimwork) and prior.initial_deck == current.initial_deck
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.MOTHBINDER, Characters.STARREADER]:
		_check("v106 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Campaign.BELFRY_EVENTS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.BRIMWORK_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().brimwork, 3, 0, Characters.BRIMWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(campaign)
	legacy.version = Campaign.BELFRY_EVENTS_VERSION
	_check("v105 rejects a version 106 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v106 campaign fight restores exactly", restored.ok and restored.combat == combat)

func _armed(rules: RefCounted, deck: Array, block: int, encounter := "corroded") -> Dictionary:
	var fight := _warm(rules, deck, 1, encounter)
	fight.player.block = block
	for enemy in fight.enemies:
		enemy.hp = 99
		enemy.block = 0
	return fight

func _annealed_fired(fight: Dictionary) -> bool:
	return fight.events.any(func(event): return event.kind == "annealed")

func _verify_annealing(rules: RefCounted) -> void:
	var lens := _armed(rules, ["glassBulwarkLens", "glassApron"], 0)
	lens.piles.draw = lens.piles.hand.filter(func(item): return item.card == "glassApron")
	lens.piles.hand = lens.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Bulwark Lens from 0 Block gives 8 and draws nothing", _play(rules, lens, "glassBulwarkLens")
		and lens.player.block == 8 and lens.piles.hand.is_empty() and not _annealed_fired(lens))
	var held := _armed(rules, ["glassBulwarkLens", "glassApron"], 4)
	held.piles.draw = held.piles.hand.filter(func(item): return item.card == "glassApron")
	held.piles.hand = held.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Bulwark Lens counts its own Block, passes 10 and draws 1 without spending Block", _play(rules, held, "glassBulwarkLens")
		and held.player.block == 12 and held.piles.hand.size() == 1 and _annealed_fired(held))
	var nimble := _armed(rules, ["glassBulwarkLens", "glassApron"], 3)
	nimble.player.status.dexterity = 1
	nimble.piles.draw = nimble.piles.hand.filter(func(item): return item.card == "glassApron")
	nimble.piles.hand = nimble.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Dexterity on the card's Block counts toward Annealed", _play(rules, nimble, "glassBulwarkLens")
		and nimble.player.block == 12 and nimble.piles.hand.size() == 1)
	var slab := _armed(rules, ["glassHotSlab"], 8)
	_check("Hot Slab with 8 Block (6 needed) deals 7 and 5 and adds 1 Heat", _play(rules, slab, "glassHotSlab", 0)
		and slab.enemies[0].hp == 99 - 12 and slab.player.heat == 2 and slab.player.block == 8)
	var bare := _armed(rules, ["glassHotSlab"], 5)
	_check("Hot Slab with 5 Block hits once", _play(rules, bare, "glassHotSlab", 0) and bare.enemies[0].hp == 99 - 7)
	var preview := _armed(rules, ["glassHotSlab"], 8)
	_check("Hot Slab previews its Annealed hit", rules.preview(preview, _hand(rules, preview, "glassHotSlab"), 0).map(func(hit): return hit.amount) == [7, 5])
	var marver := _armed(rules, ["glassMarver"], 6)
	_check("Marver is free, passes 8 Block and adds 2 Heat", _play(rules, marver, "glassMarver")
		and marver.player.block == 10 and marver.player.heat == 3 and marver.energy == 3)
	var cold := _armed(rules, ["glassMarver"], 3)
	_check("Marver at 7 Block adds no Heat", _play(rules, cold, "glassMarver") and cold.player.block == 7 and cold.player.heat == 1)
	var crack := _armed(rules, ["glassStressCrack"], 10, "rookery")
	_check("Stress Crack with 10 Block (8 needed) hits every enemy for 5 twice", crack.enemies.size() > 1 and _play(rules, crack, "glassStressCrack")
		and crack.enemies.all(func(enemy): return enemy.hp == 89))
	var shallow := _armed(rules, ["glassStressCrack"], 7, "rookery")
	_check("Stress Crack with 7 Block hits every enemy once", _play(rules, shallow, "glassStressCrack")
		and shallow.enemies.all(func(enemy): return enemy.hp == 94))
	var oven := _armed(rules, ["glassAnnealingOven"], 6)
	_check("Annealing Oven passes 12 Block, adds 1 Heat and refunds 1 Energy", _play(rules, oven, "glassAnnealingOven")
		and oven.player.block == 15 and oven.player.heat == 2 and oven.energy == 3)
	var cool := _armed(rules, ["glassAnnealingOven"], 2)
	_check("Annealing Oven at 11 Block refunds nothing", _play(rules, cool, "glassAnnealingOven") and cool.energy == 2)
	var lehr := _armed(rules, ["glassLehr"], 15)
	_check("Lehr with 15 Block (12 needed) deals 16 twice", _play(rules, lehr, "glassLehr", 0) and lehr.enemies[0].hp == 99 - 32)
	var short := _armed(rules, ["glassLehr"], 11)
	_check("Lehr with 11 Block deals 16 once", _play(rules, short, "glassLehr", 0) and short.enemies[0].hp == 99 - 16)
	var pane := _armed(rules, ["glassToughenedPane", "glassApron", "glassApron"], 8)
	pane.piles.draw = pane.piles.hand.filter(func(item): return item.card == "glassApron")
	pane.piles.hand = pane.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Toughened Pane passes 16 Block, gains 2 Energy, draws 2 and is exhausted", _play(rules, pane, "glassToughenedPane")
		and pane.player.block == 20 and pane.energy == 4 and pane.piles.hand.size() == 2 and pane.piles.exhaust.size() == 1)
	var thin := _armed(rules, ["glassToughenedPane"], 3)
	_check("Toughened Pane at 15 Block gives nothing more", _play(rules, thin, "glassToughenedPane") and thin.energy == 2)
	for case in [["glassBulwarkLens", 99, 9], ["glassHotSlab", 99 - 9, 0], ["glassMarver", 99, 6], ["glassAnnealingOven", 99, 11],
			["glassLehr", 99 - 20, 0], ["glassToughenedPane", 99, 15]]:
		var better := _armed(rules, [{"card": case[0], "upgraded": true}], 0)
		_check("%s+ has its upgraded values and does not meet its own Annealed check" % case[0], _play(rules, better, case[0], 0)
			and better.enemies[0].hp == case[1] and better.player.block == case[2] and not _annealed_fired(better))
	var hot := _armed(rules, [{"card": "glassHotSlab", "upgraded": true}, {"card": "glassLehr", "upgraded": true}], 12)
	_check("Hot Slab+ and Lehr+ add 7 and 20 when Annealed", _play(rules, hot, "glassHotSlab", 0) and hot.enemies[0].hp == 99 - 16
		and _play(rules, hot, "glassLehr", 0) and hot.enemies[0].hp == 99 - 56)
	var cards_up := _armed(rules, [{"card": "glassToughenedPane", "upgraded": true}, "glassApron", "glassApron", "glassApron"], 1)
	cards_up.piles.draw = cards_up.piles.hand.filter(func(item): return item.card == "glassApron")
	cards_up.piles.hand = cards_up.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Toughened Pane+ with 1 Block held gains 2 Energy and draws 3", _play(rules, cards_up, "glassToughenedPane")
		and cards_up.energy == 4 and cards_up.piles.hand.size() == 3)
	var waiting := _armed(rules, ["glassBulwarkLens", "glassApron"], 0)
	waiting.setBlock = 20
	waiting.piles.draw = waiting.piles.hand.filter(func(item): return item.card == "glassApron")
	waiting.piles.hand = waiting.piles.hand.filter(func(item): return item.card != "glassApron")
	_check("Set Block waiting for next turn does not count toward Annealed", _play(rules, waiting, "glassBulwarkLens")
		and waiting.piles.hand.is_empty() and not _annealed_fired(waiting))
	var miss := _armed(rules, ["glassHotSlab"], 5)
	_check("Hot Slab previews one hit when it will miss its Annealed check",
		rules.preview(miss, _hand(rules, miss, "glassHotSlab"), 0).map(func(hit): return hit.amount) == [7])
	var wider := _armed(rules, [{"card": "glassStressCrack", "upgraded": true}], 10, "rookery")
	_check("Stress Crack+ deals 7 and 6 to every enemy", _play(rules, wider, "glassStressCrack")
		and wider.enemies.all(func(enemy): return enemy.hp == 99 - 13))
	for bad in [{"kind": "annealed", "amount": 0, "effects": [{"kind": "draw", "amount": 1}]},
			{"kind": "annealed", "amount": 41, "effects": [{"kind": "draw", "amount": 1}]},
			{"kind": "annealed", "amount": 12, "effects": []},
			{"kind": "annealed", "amount": 12, "effects": [{"kind": "annealed", "amount": 12, "effects": [{"kind": "draw", "amount": 1}]}]}]:
		var definitions := Content.cards(OLD)
		definitions["glassBulwarkLens"].effects[1] = bad
		_check("malformed Annealed %s is rejected" % str(bad.amount), not Rules.new(definitions).validation_error.is_empty())
	var widest := Content.cards(OLD)
	widest["glassBulwarkLens"].effects[1].amount = 40
	_check("Annealed 40 is allowed", Rules.new(widest).validation_error.is_empty())

	var prior := Run.new(42, [], 3, 0, Characters.ALIGNMENT_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var current := Run.new(42, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var added: Array = current._reward_pool().filter(func(id): return id not in old_pool)
	_check("v110 adds exactly seven Glasswright offers beside the same starter and map", added.size() == 7
		and added.all(func(id): return id in Content.deck_presets().annealing) and prior.initial_deck == current.initial_deck
		and prior.state.map == current.state.map)
	for character in [Characters.BELLKEEPER, Characters.MOTHBINDER, Characters.STARREADER]:
		_check("v110 leaves the %s pool unchanged" % character,
			Run.new(42, [], 3, 0, Characters.ALIGNMENT_REWARDS_VERSION, character)._reward_pool()
			== Run.new(42, [], 3, 0, Characters.ANNEALING_REWARDS_VERSION, character)._reward_pool())
	var campaign := Run.new(42, Content.deck_presets().annealing, 3, 0, Characters.ANNEALING_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(campaign)
	legacy.version = Characters.ALIGNMENT_REWARDS_VERSION
	_check("v109 rejects a version 110 card in its starter journal", not Snapshot.restore(legacy).ok)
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
	_check("a v110 campaign fight restores exactly", restored.ok and restored.combat == combat)

func _verify_reserve_campaign(campaign: RefCounted) -> void:
	var prior := Run.new(42, [], 3, 0, Characters.CINDERWORK_REWARDS_VERSION, Characters.GLASSWRIGHT)
	var old_pool: Array = prior._reward_pool()
	var presets := Content.deck_presets()
	var added: Array = campaign._reward_pool().filter(func(id): return id not in old_pool)
	var cards := Content.cards(OLD)
	_check("v35 adds six Glasswright offers beside the same starter and complete neutral pool",
		old_pool.size() == 28 and added.size() == 6 and prior.initial_deck == campaign.initial_deck
		and added.all(func(id): return id in presets.kilnreserve \
			and cards[id].introduced_in == Characters.KILN_RESERVE_REWARDS_VERSION)
		and prior._draftable_cards(Characters.NEUTRAL) == campaign._draftable_cards(Characters.NEUTRAL))
	var replayed := Run.new(42, ["glassKilnReserve", "glassHeatSink", "glassWaterline"], 3, 0, Characters.MOTH_BENDING_VERSION, Characters.GLASSWRIGHT)
	var legacy := Snapshot.take(replayed)
	legacy.version = Characters.CINDERWORK_REWARDS_VERSION
	_check("v34 rejects a version 35 card in its starter journal", not Snapshot.restore(legacy).ok)
	replayed.enter(replayed.legal_rooms()[0])
	var rules := Rules.new(Content.cards(OLD))
	var combat := rules.start(replayed.combat_options())
	var played := _play(rules, combat, "glassKilnReserve") and _play(rules, combat, "glassHeatSink") \
		and _play(rules, combat, "glassWaterline")
	rules.dispatch(combat, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(replayed, combat.commands))
	_check("A v35 campaign restores both the powers pile and its exact Heat and Quench events",
		played and combat.player.heat == 1 and restored.ok and restored.run.state == replayed.state and restored.combat == combat)
