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
	_check("24 original cards and the 10-card starter are registered", rules.validation_error.is_empty()
		and glass_cards.size() == 24 and Content.starting_deck(Characters.GLASSWRIGHT).size() == 10)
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

	var campaign := Run.new(42, [], 3, 0, Run.VERSION, Characters.GLASSWRIGHT)
	_check("campaign selects the character deck, relic and HP", campaign.character_id() == Characters.GLASSWRIGHT
		and campaign.state.deck == Content.starting_deck(Characters.GLASSWRIGHT)
		and campaign.state.relics == ["bankedCrucible"] and campaign.state.hp == 60)
	_check("starter relic is unavailable to the Bellkeeper loot pool", not Run.new(42)._available_relics().has("bankedCrucible"))
	_check("reward pool contains only Glasswright cards outside the base attack and skill",
		campaign._reward_pool().size() == 22 and campaign._reward_pool().all(func(id): return id in glass_cards)
		and "glassScore" not in campaign._reward_pool() and "glassApron" not in campaign._reward_pool())
	var older := Run.new(42, [], 3, 0, Run.CHARACTER_VERSION, Characters.GLASSWRIGHT)
	_check("version 7 offers the original pool as an ordered subset", older._reward_pool().size() == 16
		and campaign._reward_pool().filter(func(id): return cards[id].get("introduced_in", 0) < Run.FORGEWORK_VERSION)
			== older._reward_pool())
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
