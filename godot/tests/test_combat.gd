extends SceneTree

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Characters = preload("res://scripts/characters.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _options(deck: Array, encounter: String = "corroded", seed: int = 42, hp: int = 64) -> Dictionary:
	return {"seed": seed, "encounter": encounter, "deck": deck, "hp": hp}

func _play(rules: RefCounted, state: Dictionary, card_id: String, target: int = 0) -> bool:
	for item in state["piles"]["hand"]:
		if item["card"] == card_id:
			return rules.dispatch(state, {"type": "play", "uid": item["uid"], "target": target})["ok"]
	return false

func _verify_duet(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, hammer, "copperSplinter", "markTheSeam"], "hollow_duet")
	var duet: Dictionary = rules.start(options)
	_check("Veilwright announces 11 Block for the attacking Knellbearer",
		rules.view(duet).enemies[1].intent == {"kind": "ward_ally", "amount": 11, "recipient": "Knellbearer"})
	rules.dispatch(duet, {"type": "end"})
	_check("the ward follows the attack and persists throughout the next player turn",
		duet.player.hp == 53 and duet.enemies[0].block == 11 and duet.enemies[1].block == 0
		and duet.events.any(func(event): return event.kind == "ward_link" and event.recipient == "Knellbearer"))
	_check("the ward absorbs a 10-point Hammer without changing the unprotected ally",
		_play(rules, duet, "bellHammer", 0) and duet.enemies[0].hp == 42 and duet.enemies[0].block == 1
		and duet.enemies[1].hp == 32 and rules.replay(options, duet.commands) == duet)
	var caster_first: Dictionary = rules.start(options)
	_check("defeating Veilwright prevents all shared Block",
		_play(rules, caster_first, "bellHammer", 1) and _play(rules, caster_first, "bellHammer", 1)
		and _play(rules, caster_first, "bellHammer", 1) and _play(rules, caster_first, "copperSplinter", 1)
		and rules.dispatch(caster_first, {"type": "end"}).ok and caster_first.enemies[0].block == 0
		and caster_first.enemies[1].hp == 0 and rules.replay(options, caster_first.commands) == caster_first)
	var poison_options := _options([hammer, hammer, "markTheSeam",
		{"card": "copperSplinter", "upgraded": true}, {"card": "bitterOil", "upgraded": true}], "hollow_duet")
	var poisoned: Dictionary = rules.start(poison_options)
	_check("a poisoned ally known to fall before the ward changes the intent to self-defense",
		_play(rules, poisoned, "markTheSeam", 0) and _play(rules, poisoned, "bellHammer", 0)
		and _play(rules, poisoned, "bellHammer", 0) and _play(rules, poisoned, "copperSplinter", 0)
		and _play(rules, poisoned, "bitterOil", 0) and poisoned.enemies[0].hp == 5
		and not rules.view(poisoned).enemies[1].intent.has("recipient"))
	_check("the solo Veilwright gains its own Block when Poison kills the earlier actor",
		rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 0
		and poisoned.player.hp == 64 and poisoned.enemies[1].block == 11
		and not poisoned.events.any(func(event): return event.kind == "ward_link")
		and rules.replay(poison_options, poisoned.commands) == poisoned)

func _verify_sluiceheart(rules: RefCounted) -> void:
	var options := _options(["tollTwice", "bellHammer", "copperSplinter", "copperSplinter", "closeShutters"], "sluiceheart")
	options["enemyAttackBonus"] = 1
	var battle: Dictionary = rules.start(options)
	var initial: Dictionary = rules.view(battle).enemies[0].intent
	_check("the attack oath and one additional Attack appear in the Backpressure preview",
		initial.amount == 13 and initial.next_amount == 17 and initial.charges == 0)
	_check("playing a skill does not raise pressure, and a two-hit Attack raises it once",
		_play(rules, battle, "closeShutters") and rules.view(battle).enemies[0].intent.amount == 13
		and _play(rules, battle, "tollTwice") and rules.view(battle).enemies[0].intent.amount == 17
		and battle.enemies[0].hp == 104)
	_check("free Attacks also count and the fourth Attack does not exceed the cap",
		_play(rules, battle, "bellHammer") and _play(rules, battle, "copperSplinter")
		and _play(rules, battle, "copperSplinter") and rules.view(battle).enemies[0].intent.amount == 25
		and rules.view(battle).enemies[0].intent.charges == 3
		and battle.events.filter(func(event): return event.kind == "pressure_rise").size() == 3)
	_check("Backpressure deals the previewed damage and clears its charge on the next turn",
		rules.dispatch(battle, {"type": "end"}).ok and battle.player.hp == 45 and battle.turnAttacks == 0
		and rules.view(battle).enemies[0].intent.kind == "block" and rules.replay(options, battle.commands) == battle)
	var weak_options := _options(["bitterOil", "bellHammer"], "sluiceheart")
	var weakened: Dictionary = rules.start(weak_options)
	_check("Weak scales both current and next-attack pressure forecasts",
		_play(rules, weakened, "bitterOil") and rules.view(weakened).enemies[0].intent.amount == 9
		and rules.view(weakened).enemies[0].intent.next_amount == 12
		and _play(rules, weakened, "bellHammer") and rules.dispatch(weakened, {"type": "end"}).ok
		and weakened.player.hp == 52 and rules.replay(weak_options, weakened.commands) == weakened)

func _verify_glaze(rules: RefCounted) -> void:
	var options := _options(["tollTwice", "closeShutters", "bellHammer", "bitterOil", "copperSplinter"], "kiln_matron")
	var battle: Dictionary = rules.start(options)
	_check("the Matron forecasts three Glaze layers and absorbs no damage before Refire",
		rules.view(battle).enemies[0].intent == {"kind": "refire", "amount": 3, "absorb": 5}
		and not battle.enemies[0].has("glaze"))
	rules.dispatch(battle, {"type": "end"})
	var twin_hit: Dictionary = battle.piles.hand.filter(func(card): return card.card == "tollTwice")[0]
	var before := battle.duplicate(true)
	var forecast: Array = rules.preview(battle, twin_hit, 0)
	_check("two hits preview two consumed Glaze layers without changing combat state", battle == before
		and forecast.size() == 2 and forecast.all(func(hit): return hit.amount == 0 and hit.glazed == 4))
	_check("a small third hit removes the last layer and a heavy attack then deals full damage",
		_play(rules, battle, "tollTwice") and battle.enemies[0].glaze.layers == 1
		and _play(rules, battle, "copperSplinter") and battle.enemies[0].glaze.layers == 0
		and _play(rules, battle, "bellHammer") and battle.enemies[0].hp == 113
		and rules.replay(options, battle.commands) == battle)
	_check("the same three cards deal less damage if the heavy attack goes first",
		_play(rules, before, "bellHammer") and _play(rules, before, "tollTwice")
		and _play(rules, before, "copperSplinter") and before.enemies[0].hp == 115)
	var poison: Dictionary = rules.start(options)
	rules.dispatch(poison, {"type": "end"})
	_check("Poison bypasses all three layers and Glaze persists after the Matron acts",
		_play(rules, poison, "bitterOil") and rules.dispatch(poison, {"type": "end"}).ok
		and poison.enemies[0].hp == 117 and poison.enemies[0].glaze.layers == 3
		and rules.replay(options, poison.commands) == poison)
	_check("the second Refire replaces leftover layers with two",
		rules.dispatch(poison, {"type": "end"}).ok and rules.dispatch(poison, {"type": "end"}).ok
		and poison.enemies[0].hp == 114 and poison.enemies[0].glaze.layers == 2
		and rules.replay(options, poison.commands) == poison)

func _verify_aftertone(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "closeShutters", "bellHammer", "hushCloth", "rustFlake"], "mourning_harp")
	var battle: Dictionary = rules.start(options)
	var opening: Dictionary = rules.view(battle).enemies[0].intent
	_check("Aftertone caps a five-card hand at four charges", opening.kind == "aftertone" and opening.charges == 4
		and opening.amount == 22 and opening.next_amount == 22)
	var held := battle.duplicate(true)
	_check("ending with five cards deals the forecast 22 damage before cleanup",
		rules.dispatch(held, {"type": "end"}).ok and held.player.hp == 42
		and held.events.any(func(event): return event.kind == "aftertone_strike" and event.charges == 4))
	_check("an Exhaust play stays at the cap, a Block play lowers the forecast, and an attack lowers it again",
		_play(rules, battle, "copperSplinter") and rules.view(battle).enemies[0].intent.amount == 22
		and _play(rules, battle, "closeShutters") and rules.view(battle).enemies[0].intent.amount == 19
		and _play(rules, battle, "bellHammer") and rules.view(battle).enemies[0].intent.amount == 16)
	_check("Retain and Ethereal count before either moves, then Block absorbs six and the fight replays exactly",
		rules.dispatch(battle, {"type": "end"}).ok and battle.player.hp == 54
		and battle.piles.exhaust.any(func(card): return card.card == "rustFlake")
		and battle.piles.hand.any(func(card): return card.card == "hushCloth")
		and battle.events.any(func(event): return event.kind == "aftertone_strike" and event.charges == 2)
		and rules.replay(options, battle.commands) == battle)
	var created: Dictionary = rules.start(_options(["tearTheClapper", "bellHammer"], "mourning_harp"))
	_check("generating cards raises Aftertone and playing them removes the charges",
		rules.view(created).enemies[0].intent.amount == 16 and _play(rules, created, "tearTheClapper")
		and rules.view(created).enemies[0].intent.amount == 22 and _play(rules, created, "copperSplinter")
		and rules.view(created).enemies[0].intent.amount == 19)
	var modified := _options(["bitterOil"], "mourning_harp")
	modified.enemyAttackBonus = 1
	var weakened: Dictionary = rules.start(modified)
	_check("empty hand, Weak, and Honed Edges share the strike and forecast calculation",
		_play(rules, weakened, "bitterOil") and rules.view(weakened).enemies[0].intent.amount == 8
		and rules.dispatch(weakened, {"type": "end"}).ok and weakened.player.hp == 56)

func _verify_sounding(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options(["hangingWeight", hammer, "closeShutters", "hookAndBrace"], "saltcoil")
	var linked: Dictionary = rules.start(options)
	var intent: Dictionary = rules.view(linked).enemies[0].intent
	_check("Sounding shows both damage outcomes and the live Tide Anchor",
		intent.linked and intent.anchor == 1 and intent.amount == 18 and intent.unlinked_amount == 9
		and intent.anchor_name == "Tide Anchor")
	var broken := linked.duplicate(true)
	_check("a living Anchor strengthens Sounding through 10 Block and braces afterwards",
		_play(rules, linked, "closeShutters") and _play(rules, linked, "hookAndBrace", 1)
		and rules.dispatch(linked, {"type": "end"}).ok and linked.player.hp == 56
		and linked.enemies[1].hp == 21 and linked.enemies[1].block == 5
		and linked.events.any(func(event): return event.kind == "sounding_strike" and event.linked)
		and rules.replay(options, linked.commands) == linked)
	_check("destroying the Anchor before End Turn drops the forecast and strike from 18 to 9",
		_play(rules, broken, "hangingWeight", 1) and _play(rules, broken, "bellHammer", 1)
		and broken.enemies[1].hp == 0 and not rules.view(broken).enemies[0].intent.linked
		and rules.view(broken).enemies[0].intent.amount == 9
		and rules.dispatch(broken, {"type": "end"}).ok and broken.player.hp == 55
		and broken.events.any(func(event): return event.kind == "sounding_strike" and not event.linked)
		and rules.replay(options, broken.commands) == broken)
	var oath := _options(["bitterOil"], "saltcoil")
	oath.enemyAttackBonus = 1
	var weakened: Dictionary = rules.start(oath)
	_check("linked and broken forecasts share oath and Weak modifiers",
		_play(rules, weakened, "bitterOil") and rules.view(weakened).enemies[0].intent.amount == 14
		and rules.view(weakened).enemies[0].intent.unlinked_amount == 7
		and rules.dispatch(weakened, {"type": "end"}).ok and weakened.player.hp == 50)
	var rush: Dictionary = rules.start(_options([hammer, hammer, hammer], "saltcoil"))
	rush.enemies[0].hp = 10
	_check("the Anchor remains a legal target when the Saltcoil falls first",
		_play(rules, rush, "bellHammer", 0) and rush.result == null
		and _play(rules, rush, "bellHammer", 1) and rush.enemies[1].hp == 15)
	# Backwash and Rivercoat changed in the Bellkeeper rework, so these fights use the cards from before it.
	var bell_v120 := Rules.new(Content.cards(Characters.BELL_FOUNDRY_VERSION - 1))
	var poison_options := _options(["hangingWeight", "backwash", "copperSplinter"], "saltcoil")
	var poison: Dictionary = bell_v120.start(poison_options)
	_check("an Anchor about to die from Poison still powers the earlier Sounding",
		_play(bell_v120, poison, "hangingWeight", 1) and _play(bell_v120, poison, "backwash", 1)
		and _play(bell_v120, poison, "copperSplinter", 1) and poison.enemies[1].hp == 3
		and bell_v120.dispatch(poison, {"type": "end"}).ok and poison.player.hp == 46 and poison.enemies[1].hp == 0
		and poison.events.any(func(event): return event.kind == "sounding_strike" and event.linked)
		and bell_v120.replay(poison_options, poison.commands) == poison)

func _verify_spill(rules: RefCounted) -> void:
	var options := _options(Content.starting_deck(), "dross_saint")
	var battle: Dictionary = rules.start(options)
	var intent: Dictionary = rules.view(battle).enemies[0].intent
	_check("Spill announces two Dross cards without touching the player's deck",
		intent.kind == "spill" and intent.amount == 2 and intent.card_name == "Dross"
		and battle.piles.hand.all(func(card): return card.card != "dross"))
	var next_draw: Array = battle.piles.draw.duplicate(true)
	next_draw.reverse()
	var rng: Dictionary = battle.rng.duplicate()
	_check("Spill puts unique cards at the front of the next hand without consuming shuffle RNG",
		rules.dispatch(battle, {"type": "end"}).ok and battle.piles.hand[0].card == "dross"
		and battle.piles.hand[1].card == "dross" and battle.piles.hand[0].uid != battle.piles.hand[1].uid
		and battle.piles.hand.slice(2) == next_draw.slice(0, 3) and battle.rng == rng
		and rules.view(battle).enemies[0].intent.amount == 12)
	_check("playing Dross costs one Energy, adds three Block and exhausts just that copy",
		_play(rules, battle, "dross") and battle.energy == 2 and battle.player.block == 3
		and battle.piles.exhaust.size() == 1 and battle.piles.exhaust[0].card == "dross")
	_check("an unplayed Dross stays in the draw cycle and the fight replays exactly",
		rules.dispatch(battle, {"type": "end"}).ok and battle.player.hp == 43
		and (battle.piles.discard + battle.piles.draw + battle.piles.hand).filter(
			func(card): return card.card == "dross").size() == 1
		and rules.replay(options, battle.commands) == battle)
	_check("generated Dross cannot be submitted as a starting card",
		not rules.setup_error(_options(["dross"])).is_empty())
	for character in preload("res://scripts/characters.gd").IDS:
		var setup := _options(Content.starting_deck(character), "dross_saint")
		setup.character = character
		var fight: Dictionary = rules.start(setup)
		_check("Spill creates playable Dross for %s" % character, rules.dispatch(fight, {"type": "end"}).ok
			and _play(rules, fight, "dross") and fight.piles.exhaust[0].card == "dross"
			and rules.replay(setup, fight.commands) == fight)

func _verify_verdict(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "closeShutters", "bellHammer", "steadyRinging", "bitterOil"], "last_witness")
	options.potions = ["wardglass"]
	var battle: Dictionary = rules.start(options)
	var opening: Dictionary = rules.view(battle).enemies[0].intent
	_check("Verdict starts at 23 damage and offers 14 enemy Block for both card types",
		opening.kind == "verdict" and opening.amount == 23 and opening.guard == 14
		and opening.evidence == 0 and not opening.answered)
	var unanswered := battle.duplicate(true)
	_check("two Attacks, a Power and a potion provide only Attack evidence",
		_play(rules, unanswered, "copperSplinter") and _play(rules, unanswered, "bellHammer")
		and _play(rules, unanswered, "steadyRinging") and rules.dispatch(unanswered, {"type": "potion", "slot": 0}).ok
		and rules.view(unanswered).enemies[0].intent.evidence == 1 and not rules.view(unanswered).enemies[0].intent.answered)
	_check("unanswered Verdict deals 23 through Block and replays exactly",
		rules.dispatch(unanswered, {"type": "end"}).ok and unanswered.player.hp == 51
		and unanswered.events.any(func(event): return event.kind == "verdict" and not event.answered)
		and rules.replay(options, unanswered.commands) == unanswered)
	_check("a zero-cost Attack and a Skill satisfy Verdict and leave the boss with 14 Block",
		_play(rules, battle, "closeShutters") and rules.view(battle).enemies[0].intent.evidence == 2
		and _play(rules, battle, "copperSplinter") and rules.view(battle).enemies[0].intent.answered
		and rules.dispatch(battle, {"type": "end"}).ok and battle.player.hp == 64 and battle.enemies[0].block == 14
		and battle.events.any(func(event): return event.kind == "verdict" and event.answered)
		and rules.replay(options, battle.commands) == battle)
	_check("later Verdict starts with fresh evidence and its own attack and Block values",
		rules.dispatch(battle, {"type": "end"}).ok and rules.dispatch(battle, {"type": "end"}).ok
		and rules.view(battle).enemies[0].intent.evidence == 0 and rules.view(battle).enemies[0].intent.amount == 27
		and rules.view(battle).enemies[0].intent.guard == 16)
	var oath := _options(["bitterOil"], "last_witness")
	oath.enemyAttackBonus = 1
	var weakened: Dictionary = rules.start(oath)
	_check("an unanswered Verdict uses normal oath and Weak modifiers in preview and damage",
		_play(rules, weakened, "bitterOil") and rules.view(weakened).enemies[0].intent.amount == 18
		and rules.dispatch(weakened, {"type": "end"}).ok and weakened.player.hp == 46)

func _verify_reserve_draughts(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var results := {}
	for id in ["pewterDraught", "emberwine", "bellowsTonic", "glassflyVenom", "ashenPhial", "wardensBalm", "brokenSeal", "fogInk"]:
		var options := _options(deck, "rookery")
		options.potions = [id]
		var state: Dictionary = rules.start(options)
		state.player.hp = 40
		state.enemies[1].block = 15
		var command := {"type": "potion", "slot": 0}
		if id in ["glassflyVenom", "brokenSeal"]:
			command["target"] = 1
		var ok: bool = rules.dispatch(state, command).ok and state.potions[0] == null
		results[id] = [ok, state]
	_check("Pewter Draught gives 14 Block", results.pewterDraught[0] and results.pewterDraught[1].player.block == 14)
	_check("Emberwine gives 2 Energy", results.emberwine[0] and results.emberwine[1].energy == 5)
	var tonic: Dictionary = results.bellowsTonic[1]
	_check("Bellows Tonic gives 1 Strength and 6 Block", results.bellowsTonic[0]
		and tonic.player.status.strength == 1 and tonic.player.block == 6)
	var venom: Dictionary = results.glassflyVenom[1]
	_check("Glassfly Venom gives only the chosen enemy 5 Poison and 1 Weak", results.glassflyVenom[0]
		and venom.enemies[1].status.poison == 5 and venom.enemies[1].status.weak == 1 and venom.enemies[0].status.poison == 0)
	var ash: Dictionary = results.ashenPhial[1]
	_check("Ashen Phial gives every enemy 2 Scorch and 1 Weak", results.ashenPhial[0]
		and ash.enemies.all(func(enemy): return enemy.status.scorch == 2 and enemy.status.weak == 1))
	var balm: Dictionary = results.wardensBalm[1]
	_check("Warden's Balm heals 10 and gives 1 Dexterity", results.wardensBalm[0] and balm.player.hp == 50
		and balm.player.status.dexterity == 1)
	var seal: Dictionary = results.brokenSeal[1]
	_check("Broken Seal strips the chosen enemy's 15 Block", results.brokenSeal[0] and seal.enemies[1].block == 0
		and seal.events.any(func(event): return event.kind == "strip_block" and event.amount == 15))
	var ink: Dictionary = results.fogInk[1]
	_check("Fog Ink gives 4 Block and draws 2", results.fogInk[0] and ink.player.block == 4 and ink.piles.hand.size() == 7)

func _verify_elixirs(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var results := {}
	for id in ["rattlingBomb", "shellwax", "quietInk", "bitterNettle", "hearthsalt", "cracklewine"]:
		var options := _options(deck, "rookery")
		options.potions = [id]
		var state: Dictionary = rules.start(options)
		state.player.hp = 40
		var command := {"type": "potion", "slot": 0}
		if id == "bitterNettle":
			command["target"] = 1
		var ok: bool = rules.dispatch(state, command).ok and state.potions[0] == null
		results[id] = [ok, state]
	var bomb: Dictionary = results.rattlingBomb[1]
	_check("Rattling Bomb hits both enemies for 10", results.rattlingBomb[0]
		and bomb.enemies[0].hp == 12 and bomb.enemies[1].hp == 17)
	var wax: Dictionary = results.shellwax[1]
	_check("Shellwax gives 8 Block and 1 Dexterity", results.shellwax[0] and wax.player.block == 8
		and wax.player.status.dexterity == 1)
	var ink: Dictionary = results.quietInk[1]
	_check("Quiet Ink gives 1 Energy and draws 2", results.quietInk[0] and ink.energy == 4 and ink.piles.hand.size() == 7)
	var nettle: Dictionary = results.bitterNettle[1]
	_check("Bitter Nettle poisons only the chosen enemy for 9", results.bitterNettle[0]
		and nettle.enemies[1].status.poison == 9 and nettle.enemies[0].status.poison == 0)
	var salt: Dictionary = results.hearthsalt[1]
	_check("Hearthsalt heals 6 and gives 1 Strength", results.hearthsalt[0] and salt.player.hp == 46
		and salt.player.status.strength == 1)
	var wine: Dictionary = results.cracklewine[1]
	_check("Cracklewine gives every enemy 1 Weak and 1 Vulnerable", results.cracklewine[0]
		and wine.enemies.all(func(enemy): return enemy.status.weak == 1 and enemy.status.vulnerable == 1))

func _verify_distillates(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var results := {}
	for id in ["thunderJar", "copperTincture", "dawnmilk", "leechSalve", "rustBloom", "ironrootTea"]:
		var options := _options(deck, "rookery")
		options.potions = [id]
		var state: Dictionary = rules.start(options)
		state.player.hp = 40
		var command := {"type": "potion", "slot": 0}
		if id in ["leechSalve", "rustBloom"]:
			command["target"] = 1
		var ok: bool = rules.dispatch(state, command).ok and state.potions[0] == null
		results[id] = [ok, state]
	var thunder: Dictionary = results.thunderJar[1]
	_check("Thunder Jar hits both enemies for 5 and gives each 1 Weak", results.thunderJar[0]
		and thunder.enemies[0].hp == 17 and thunder.enemies[1].hp == 22
		and thunder.enemies.all(func(enemy): return enemy.status.weak == 1))
	var tincture: Dictionary = results.copperTincture[1]
	_check("Copper Tincture gives 1 Energy and 5 Block", results.copperTincture[0]
		and tincture.energy == 4 and tincture.player.block == 5)
	_check("Dawnmilk heals 14", results.dawnmilk[0] and results.dawnmilk[1].player.hp == 54)
	var leech: Dictionary = results.leechSalve[1]
	_check("Leech Salve poisons the chosen enemy for 4 and heals 3", results.leechSalve[0]
		and leech.enemies[1].status.poison == 4 and leech.enemies[0].status.poison == 0 and leech.player.hp == 43)
	var rust: Dictionary = results.rustBloom[1]
	_check("Rust Bloom gives the chosen enemy 3 Vulnerable", results.rustBloom[0]
		and rust.enemies[1].status.vulnerable == 3 and rust.enemies[0].status.vulnerable == 0)
	_check("Ironroot Tea gives 2 Strength", results.ironrootTea[0] and results.ironrootTea[1].player.status.strength == 2)
	var untargeted := _options(deck, "rookery")
	untargeted.potions = ["rustBloom"]
	var refused: Dictionary = rules.start(untargeted)
	_check("Rust Bloom needs a living target", not rules.dispatch(refused, {"type": "potion", "slot": 0}).ok
		and refused.potions[0] == "rustBloom")

func _verify_tinctures(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var results := {}
	for id in ["smokeVial", "tarnishDraught", "ironwoodSap", "quickwickOil", "brineFlask", "scorchPowder"]:
		var options := _options(deck, "rookery")
		options.potions = [id]
		var state: Dictionary = rules.start(options)
		state.player.hp = 40
		var hand_before: int = state.piles.hand.size()
		var ok: bool = rules.dispatch(state, {"type": "potion", "slot": 0}).ok and state.potions[0] == null
		results[id] = [ok, state, hand_before]
	var smoke: Dictionary = results.smokeVial[1]
	_check("Smoke Vial gives every enemy 2 Weak without a target", results.smokeVial[0]
		and smoke.enemies.all(func(enemy): return enemy.status.weak == 2))
	var tarnish: Dictionary = results.tarnishDraught[1]
	_check("Tarnish Draught gives every enemy 2 Vulnerable", results.tarnishDraught[0]
		and tarnish.enemies.all(func(enemy): return enemy.status.vulnerable == 2))
	var sap: Dictionary = results.ironwoodSap[1]
	_check("Ironwood Sap gives 1 Strength and 1 Dexterity", results.ironwoodSap[0]
		and sap.player.status.strength == 1 and sap.player.status.dexterity == 1)
	var oil: Dictionary = results.quickwickOil[1]
	_check("Quickwick Oil draws 3", results.quickwickOil[0] and oil.piles.hand.size() == results.quickwickOil[2] + 3)
	var brine: Dictionary = results.brineFlask[1]
	_check("Brine Flask gives 6 Block and heals 4", results.brineFlask[0] and brine.player.block == 6 and brine.player.hp == 44)
	var powder: Dictionary = results.scorchPowder[1]
	_check("Scorch Powder gives every enemy 4 Scorch", results.scorchPowder[0]
		and powder.enemies.all(func(enemy): return enemy.status.scorch == 4))
	rules.dispatch(powder, {"type": "end"})
	_check("Scorch Powder burns each enemy for 4 at the end of its turn", powder.enemies[0].hp == 18
		and powder.enemies[0].status.scorch == 3)
	var belt_options := _options(deck, "rookery")
	belt_options.potions = ["smokeVial", "tarnishDraught", "scorchPowder"]
	var belt: Dictionary = rules.start(belt_options)
	_check("area potions need no target", rules.view(belt).potions.all(func(potion): return potion.id != "" and not potion.get("target", false)))

func _verify_distinct_relics() -> void:
	var seen := {}
	var copies: Array = []
	var relics: Dictionary = Content.relics()
	for id in relics:
		# A rule relic has no effects; its rule name is what makes it its own design.
		var shape: Array = relics[id].get("effects", []).map(func(effect): return "%s:%s" % [effect.get("kind", ""), effect.get("status", "")])
		var key := "%s|%s" % [relics[id].get("trigger", "") + relics[id].get("rule", "") + relics[id].get("counts", "") + "".join(relics[id].get("cost", {}).keys()), shape]
		# Two pairs shipped in v73 and v76 before this check counted amounts as the same design.
		# They stay as they are so saved runs keep their rules; nothing new may join them.
		if seen.has(key) and not ["spareRatchet=saltedLedger", "sextonsCoin=surveyorsRope"].has("%s=%s" % [seen[key], id]):
			copies.append("%s=%s" % [seen[key], id])
		seen[key] = id
	if not copies.is_empty():
		print("Relics with the same trigger and effect kinds: %s" % [copies])
	_check("no two relics share the same trigger and effect kinds", copies.is_empty())

func _verify_wayfarer_relics(rules: RefCounted) -> void:
	var options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"], "corroded", 42, 50)
	var plain: Dictionary = rules.start(options)
	options.relics = ["tollPurse", "roadsideCairn", "beddingRoll", "whetstoneKit", "pilgrimsFlask", "bountyLedger"]
	var state: Dictionary = rules.start(options)
	for fight in [plain, state]:
		while fight.result == null:
			if not _play(rules, fight, "bellHammer"):
				rules.dispatch(fight, {"type": "end"})
	_check("Wayfarer relics change nothing inside combat", state.result == plain.result and state.turn == plain.turn
		and state.player.hp == plain.player.hp and state.relics.all(func(id): return not state.relicUsed[id]))
	var rejected := true
	for effect in [{"kind": "draw", "amount": 1}, {"kind": "gold", "amount": 0}]:
		rejected = rejected and "Invalid relic" in Rules.new({}, {}, {"badRoad": {"name": "Bad Road", "description": "x",
			"trigger": "enter_shop", "effects": [effect]}}).validation_error
	_check("campaign relics may only give gold or healing, and combat relics may not give gold", rejected
		and "Invalid relic" in Rules.new({}, {}, {"badGold": {"name": "Bad Gold", "description": "x",
			"trigger": "combat_start", "effects": [{"kind": "gold", "amount": 5}]}}).validation_error)

func _verify_vocation_relics(rules: RefCounted) -> void:
	var begin := func(character: String, relics: Array, deck: Array, encounter := "sexton") -> Dictionary:
		var options := _options(deck, encounter, 42, 50)
		options.maxHp = 60
		options.character = character
		options.relics = relics
		return rules.start(options)
	var fill := func(card: String, count := 20) -> Array:
		var deck := []
		deck.resize(count)
		deck.fill(card)
		return deck
	var keeper := Characters.BELLKEEPER
	var tongue: Dictionary = begin.call(keeper, ["crackedTongue"], fill.call("bellHammer"), "rookery")
	tongue.enemies[0].block = 7
	tongue.enemies[1].block = 2
	_play(rules, tongue, "bellHammer", 0)
	_check("Cracked Tongue hits every enemy for 4 when Block breaks", tongue.enemies[0].hp == 22 - 4
		and tongue.enemies[1].hp == 27 - 2 and tongue.enemies[1].block == 0)
	_play(rules, tongue, "bellHammer", 0)
	_check("Cracked Tongue ignores hits on an unguarded enemy", tongue.enemies[1].hp == 25 and tongue.enemies[0].hp == 18 - 7)
	var roll: Dictionary = begin.call(keeper, ["furnaceRoll", "cinderApron"], fill.call("copperSplinter"))
	_check("Cinder Apron gives nothing while the Exhaust pile is empty", roll.player.block == 0)
	for _index in range(3):
		_play(rules, roll, "copperSplinter")
	_check("Furnace Roll gives 1 Energy on the third Exhaust", roll.energy == 4)
	roll.player.block = 99
	rules.dispatch(roll, {"type": "end"})
	_check("Cinder Apron gives 1 Block per exhausted card", roll.turn == 2 and roll.player.block == 3)
	for _index in range(5):
		_play(rules, roll, "copperSplinter")
	roll.piles.hand.append({"uid": 9001, "card": "copperSplinter", "upgraded": false})
	_play(rules, roll, "copperSplinter")
	_check("Furnace Roll pays once in a turn, even on the sixth and ninth Exhaust", roll.tallies.furnaceRoll == 9 and roll.energy == 4)
	roll.piles.exhaust.pop_back()
	roll.player.block = 99
	rules.dispatch(roll, {"type": "end"})
	_check("Cinder Apron stops at 6 Block", roll.piles.exhaust.size() == 8 and roll.player.block == 6)
	var glass := Characters.GLASSWRIGHT
	var kiln: Dictionary = begin.call(glass, ["slowKiln", "annealingFork", "crucibleLid"], fill.call("glassKilnTap"))
	_check("Slow Kiln gives 1 Heat as the fight starts", kiln.player.heat == 1)
	kiln.player.heat = 6
	var hand: int = kiln.piles.hand.size()
	_play(rules, kiln, "glassKilnTap")
	_check("Annealing Fork counts Heat, not cards", kiln.player.heat == 4 and kiln.piles.hand.size() == hand - 1)
	_play(rules, kiln, "glassKilnTap")
	_check("Annealing Fork draws 1 on the fourth Heat spent", kiln.player.heat == 2 and kiln.piles.hand.size() == hand - 1)
	var cold: Dictionary = kiln.duplicate(true)
	cold.player.heat = 3
	kiln.player.heat = 4
	for fight in [cold, kiln]:
		fight.enemies[0].move = 1
		rules.dispatch(fight, {"type": "end"})
	_check("Crucible Lid blocks 5 at 4 Heat and nothing at 3", kiln.player.hp == cold.player.hp + 5)
	_check("Slow Kiln gives 1 Heat each turn", kiln.player.heat == 5 and cold.player.heat == 4)
	var moth := Characters.MOTHBINDER
	var spool: Dictionary = begin.call(moth, ["twinSpool", "silkBobbin", "wingDust"], fill.call("mothStitch"))
	_check("Twin Spool starts each turn after a Skill", rules.view(spool).last_card_type == "skill")
	_play(rules, spool, "mothStitch")
	_check("Twin Spool lets the first Attack Follow, then the real card counts", spool.enemies[0].hp == 74 - 11
		and rules.view(spool).last_card_type == "attack" and spool.tallies.silkBobbin == 1)
	rules.dispatch(spool, {"type": "end"})
	_play(rules, spool, "mothStitch")
	_check("Wing Dust gives 2 Poison on the second Follow", spool.enemies[0].status.poison == 2)
	rules.dispatch(spool, {"type": "end"})
	var energy: int = spool.energy
	_play(rules, spool, "mothStitch")
	_check("Silk Bobbin gives 1 Energy on the third Follow", spool.energy == energy and spool.tallies.silkBobbin == 3)
	var star := Characters.STARREADER
	var chart: Dictionary = begin.call(star, ["starChart", "foldedAlmanac", "secondSight"], fill.call("starShelter"))
	_check("Folded Almanac starts the fight with one untargeted Omen", chart.omens.size() == 1 and chart.omens[0].target == -1
		and chart.energy == 3 and chart.piles.hand.size() == 5)
	_play(rules, chart, "starShelter")
	chart.player.block = 99
	rules.dispatch(chart, {"type": "end"})
	_check("Star Chart gives 3 Block for each of two Omens, and the Almanac pays Energy and a card", chart.omens.is_empty()
		and chart.player.block == 6 + 3 + 3 and chart.energy == 4 and chart.piles.hand.size() == 6)
	var opener := ""
	var cards: Dictionary = Content.cards()
	for id in cards:
		if cards[id].type != "power" and cards[id].effects.any(func(effect): return effect.kind == "unseal"):
			opener = id
			break
	var sight: Dictionary = begin.call(star, ["starChart", "foldedAlmanac", "secondSight"], fill.call(opener))
	_play(rules, sight, opener)
	_check("Second Sight draws 1 when an Omen is Unsealed", sight.omens.is_empty() and sight.player.block == 3
		and sight.piles.hand.size() == 4 + 1 + 1 and sight.relicUsed.secondSight == false)
	_play(rules, sight, opener)
	_check("Unsealing with no Omen set pays nothing", sight.player.block == 3 and sight.tallies.secondSight == 1)
	_check("every-time relics show no counter", rules.view(sight).relics.all(func(relic): return not relic.has("progress")))
	for owner in [keeper, moth, star]:
		_check("a relic of another character is refused for %s" % owner,
			"different character" in rules.setup_error({"seed": 1, "encounter": "sexton", "deck": Content.starting_deck(owner), "character": owner,
				"relics": ["slowKiln"]}))
	var sight_options := _options(fill.call(opener), "sexton", 42, 50)
	sight_options.maxHp = 60
	sight_options.character = star
	sight_options.relics = ["starChart", "foldedAlmanac", "secondSight"]
	var late := Rules.new({}, {}, {
		"lateBlast": {"name": "Late Blast", "description": "x", "trigger": "first_played_attack", "effects": [{"kind": "blast", "amount": 6}]},
		"breakPay": {"name": "Break Pay", "description": "x", "trigger": "first_block_break", "effects": [{"kind": "energy", "amount": 1}]}}, {})
	var late_options := _options(fill.call("bellHammer"), "sexton", 42, 50)
	late_options.relics = ["lateBlast", "breakPay"]
	var chained: Dictionary = late.start(late_options)
	chained.enemies[0].block = 10
	_play(late, chained, "bellHammer")
	_check("older break relics still count a break caused by a relic in the same play",
		chained.enemies[0].block == 0 and chained.relicUsed.breakPay and chained.energy == 3)
	var full: Dictionary = begin.call(glass, ["slowKiln"], fill.call("glassApron"))
	full.player.heat = 6
	var shown: int = full.events.filter(func(event): return event.kind == "relic").size()
	rules.dispatch(full, {"type": "end"})
	_check("Slow Kiln stays quiet at full Heat", full.player.heat == 6
		and full.events.filter(func(event): return event.kind == "relic").size() == shown)
	for bad in [{"trigger": "combat_start", "effects": [{"kind": "set_omen", "amount": 1, "effects": []}]},
			{"trigger": "combat_start", "effects": [{"kind": "set_omen", "amount": 1, "effects": [{"kind": "attack", "amount": 4}]}]},
			{"trigger": "each_turn", "effects": [{"kind": "prime_follow", "amount": 1, "card_type": "power"}]},
			{"trigger": "each_turn", "effects": [{"kind": "exhaust_pile_block", "amount": 1, "limit": 0}]},
			{"trigger": "turn_end_heat", "effects": [{"kind": "block", "amount": 5}]},
			{"trigger": "turn_end_heat", "at_least": 4, "effects": [{"kind": "energy", "amount": 1}]},
			{"trigger": "each_turn", "once_per_turn": true, "effects": [{"kind": "draw", "amount": 1}]}]:
		var definition := {"name": "Bad Own", "description": "x"}
		definition.merge(bad)
		_check("a character relic defined as %s fails validation" % [bad],
			"Invalid relic" in Rules.new({}, {}, {"badOwn": definition}, {}).validation_error)
	_check("a fight with character relics replays exactly", rules.replay(sight_options, sight.commands) == sight)

func _verify_bargain_relics(rules: RefCounted) -> void:
	var deck := []
	deck.resize(20)
	deck.fill("closeShutters")
	var options := _options(deck, "rookery", 42, 50)
	options.maxHp = 64
	var plain: Dictionary = rules.start(options)
	var start := func(relics: Array, hp := 50) -> Dictionary:
		var held := options.duplicate(true)
		held.relics = relics
		held.hp = hp
		return rules.start(held)
	var spring: Dictionary = start.call(["overwoundSpring"])
	_check("Overwound Spring gives 1 Energy on turn one and 2 Strength to every enemy", spring.energy == plain.energy + 1
		and spring.enemies.all(func(enemy): return enemy.status.strength == 2))
	_check("enemy intents show the bargained Strength", rules.view(plain).enemies[0].intent.kind == "attack"
		and rules.view(spring).enemies[0].intent.amount == rules.view(plain).enemies[0].intent.amount + 2)
	rules.dispatch(spring, {"type": "end"})
	rules.dispatch(plain, {"type": "end"})
	_check("Overwound Spring pays every turn and is never spent", spring.turn == 2 and spring.energy == plain.energy + 1
		and not spring.relicUsed.overwoundSpring and spring.player.hp == plain.player.hp - 2)
	var satchel: Dictionary = start.call(["bottomlessSatchel"])
	_check("Bottomless Satchel draws 1 more card and costs 3 HP", satchel.piles.hand.size() == 6 and satchel.player.hp == 47)
	rules.dispatch(satchel, {"type": "end"})
	_check("Bottomless Satchel draws on later turns without another cost", satchel.piles.hand.size() == 6
		and satchel.player.hp == plain.player.hp - 3)
	_check("the Satchel's cost never takes the last HP", start.call(["bottomlessSatchel"], 2).player.hp == 1
		and start.call(["bottomlessSatchel"], 1).player.hp == 1)
	var crown_options := _options(deck, "hollow_crown", 42, 60)
	crown_options.maxHp = 64
	crown_options.reserveSiphonEnergy = true
	crown_options.relics = ["overwoundSpring"]
	var crown: Dictionary = rules.start(crown_options)
	var forecasts := 0
	var forecast_ok := true
	for _turn in range(6):
		var intent: Dictionary = rules.view(crown).enemies[0].intent
		rules.dispatch(crown, {"type": "end"})
		if crown.result != null:
			break
		if intent.kind == "siphon":
			forecasts += 1
			forecast_ok = forecast_ok and intent.next_energy == crown.energy
	_check("the Siphon forecast includes Overwound Spring", forecasts > 0 and forecast_ok)
	var full_options := options.duplicate(true)
	full_options.relics = ["bottomlessSatchel"]
	full_options.openingHandSize = 10
	_check("Bottomless Satchel respects the hand limit", rules.start(full_options).piles.hand.size() == Rules.HAND_LIMIT)
	var heart: Dictionary = start.call(["glassHeart"])
	_check("Glass Heart starts the fight with 3 Strength", heart.player.status.strength == 3 and heart.player.hp == 50)
	var anchor: Dictionary = start.call(["leadenAnchor"])
	_check("Leaden Anchor starts with 10 Block, 2 Dexterity and 2 Weak", anchor.player.block == 10
		and anchor.player.status.dexterity == 2 and anchor.player.status.weak == 2)
	var paired: Dictionary = start.call(["saltWard", "leadLining", "hushWeight", "overwoundSpring", "leadenAnchor"])
	_check("bargain costs trigger no other relic", not paired.relicUsed.saltWard and not paired.relicUsed.leadLining
		and not paired.relicUsed.hushWeight)
	_play(rules, satchel, "closeShutters")
	var satchel_options := options.duplicate(true)
	satchel_options.relics = ["bottomlessSatchel"]
	_check("a fight with a bargain replays exactly", rules.replay(satchel_options, satchel.commands) == satchel)
	for bad in [{"bargain": true}, {"cost": {"fight_hp": 3}}, {"bargain": true, "cost": {"soul": 1}}, {"bargain": true, "cost": {"fight_hp": 0}}]:
		var definition: Dictionary = {"name": "Bad Bargain", "description": "x", "trigger": "each_turn", "effects": [{"kind": "draw", "amount": 1}]}
		definition.merge(bad)
		_check("a bargain defined as %s fails validation" % [bad], "Invalid relic" in Rules.new({}, {}, {"badBargain": definition}, {}).validation_error)

func _verify_abacus_relics(rules: RefCounted) -> void:
	var attacks := []
	attacks.resize(20)
	attacks.fill("copperSplinter")
	var options := _options(attacks, "sexton", 42, 60)
	options.maxHp = 64
	options.relics = ["strikersCount", "knottedCord", "beadAbacus", "ashPips", "scoredTablet", "waterClock"]
	var state: Dictionary = rules.start(options)
	var progress := func(id: String) -> String:
		return rules.view(state).relics.filter(func(relic): return relic.id == id)[0].progress
	_check("Abacus relics start empty and show their counts", progress.call("strikersCount") == "0/5"
		and progress.call("beadAbacus") == "0/8" and progress.call("waterClock") == "1/3")
	# Copper Splinter is a 0-cost Attack for 3 that Exhausts.
	_play(rules, state, "copperSplinter")
	_check("Ash Pips waits for a second Exhaust", state.player.block == 0 and progress.call("ashPips") == "1/2")
	_play(rules, state, "copperSplinter")
	_check("Ash Pips gives 5 Block on the second Exhaust and starts over", state.player.block == 5 and progress.call("ashPips") == "0/2")
	_play(rules, state, "copperSplinter")
	_play(rules, state, "copperSplinter")
	_check("Ash Pips pays again on the fourth Exhaust", state.player.block == 10 and state.player.status.strength == 0)
	_play(rules, state, "copperSplinter")
	_check("Striker's Count gives 1 Strength after the fifth Attack", state.player.status.strength == 1
		and state.enemies[0].hp == 74 - 15 and not state.relicUsed.strikersCount)
	rules.dispatch(state, {"type": "end"})
	_play(rules, state, "copperSplinter")
	_play(rules, state, "copperSplinter")
	var energy: int = state.energy
	_play(rules, state, "copperSplinter")
	_check("Bead Abacus counts across turns and gives 1 Energy on the eighth card", state.energy == energy + 1
		and progress.call("beadAbacus") == "0/8")
	_play(rules, state, "copperSplinter")
	_play(rules, state, "copperSplinter")
	_check("Striker's Count pays again on the tenth Attack", state.player.status.strength == 2)
	var before: int = state.enemies[0].hp
	rules.dispatch(state, {"type": "end"})
	_check("Water Clock deals 6 to every enemy as turn three begins", state.turn == 3 and state.enemies[0].hp == before - 6)
	_check("a fight with tally relics replays exactly", rules.replay(options, state.commands) == state)
	var skills := []
	skills.resize(20)
	skills.fill({"card": "closeShutters", "upgraded": true})
	var defence := options.duplicate(true)
	defence.deck = skills
	defence.relics = ["knottedCord", "scoredTablet"]
	var guard: Dictionary = rules.start(defence)
	_play(rules, guard, "closeShutters")
	_check("Scored Tablet waits for a second upgraded card", guard.piles.hand.size() == 4)
	_play(rules, guard, "closeShutters")
	_check("Scored Tablet draws 1 on the second upgraded card", guard.piles.hand.size() == 4
		and guard.player.status.dexterity == 0)
	_play(rules, guard, "closeShutters")
	rules.dispatch(guard, {"type": "end"})
	for _index in range(2):
		_play(rules, guard, "closeShutters")
	_check("Knotted Cord gives 1 Dexterity after the fifth Skill", guard.player.status.dexterity == 1 and guard.player.block == 18)
	var last: Dictionary = rules.start({"seed": 42, "encounter": "sexton", "deck": attacks, "hp": 60, "maxHp": 64, "relics": ["waterClock"]})
	rules.dispatch(last, {"type": "end"})
	last.enemies[0].hp = 6
	rules.dispatch(last, {"type": "end"})
	_check("Water Clock can win the fight as the turn begins", last.result == "victory" and last.turn == 3)
	var husk_options := _options(attacks, "ember_husks", 42, 4)
	husk_options.maxHp = 64
	husk_options.relics = ["waterClock"]
	var husks: Dictionary = rules.start(husk_options)
	husks.player.block = 99
	rules.dispatch(husks, {"type": "end"})
	husks.player.block = 99
	for enemy in husks.enemies:
		if enemy.has("burst"):
			enemy.hp = 6
			enemy.block = 0
	rules.dispatch(husks, {"type": "end"})
	_check("a Husk burst from Water Clock can defeat an unblocked hero", husks.turn == 3 and husks.result == "defeat")
	for bad in [{"counts": "gold", "every": 3}, {"counts": "attack", "every": 0}, {"counts": "attack"}]:
		var definition: Dictionary = {"name": "Bad Count", "description": "x", "trigger": "tally", "effects": [{"kind": "draw", "amount": 1}]}
		definition.merge(bad)
		_check("a tally relic with %s fails validation" % [bad], "Invalid relic" in Rules.new({}, {}, {"badCount": definition}, {}).validation_error)
	_check("fights without a tally relic keep no tallies", not rules.start(_options(attacks, "sexton", 42, 60)).has("tallies"))

func _verify_breakwater_relics(rules: RefCounted) -> void:
	var deck := []
	deck.resize(14)
	deck.fill("closeShutters")
	var plain_options := _options(deck, "corroded", 42, 50)
	plain_options.maxHp = 64
	var options := plain_options.duplicate(true)
	options.relics = ["breakwaterBell", "harborLog", "unbowedCrest", "answeringHammer", "openedGuard", "seasonedPlanks"]
	# The Beadle opens with 8 damage: one Shutters leaves a 2 HP leak, two stop it.
	var leaked: Dictionary = rules.start(options)
	_play(rules, leaked, "closeShutters")
	rules.dispatch(leaked, {"type": "end"})
	_check("a turn that lets any damage through does not trigger Breakwater relics", leaked.player.hp == 48
		and leaked.relics.all(func(id): return not leaked.relicUsed[id]))
	rules.dispatch(leaked, {"type": "end"})
	_check("a turn without enemy attacks does not trigger Breakwater relics", leaked.turn == 3 and leaked.player.hp == 48
		and leaked.relics.all(func(id): return not leaked.relicUsed[id]))
	var healed_options := options.duplicate(true)
	healed_options.relics = ["bruiseSalve"] + options.relics
	var healed: Dictionary = rules.start(healed_options)
	_play(rules, healed, "closeShutters")
	rules.dispatch(healed, {"type": "end"})
	_check("healing the damage back does not count as a full block", healed.player.hp == 52
		and healed.relicUsed.bruiseSalve and not healed.relicUsed.breakwaterBell)
	var plain: Dictionary = rules.start(plain_options)
	var state: Dictionary = rules.start(options)
	for fight in [plain, state]:
		_play(rules, fight, "closeShutters")
		_play(rules, fight, "closeShutters")
		rules.dispatch(fight, {"type": "end"})
	_check("a fully blocked enemy turn triggers all six Breakwater relics on the next turn", state.turn == 2
		and state.player.hp == 50 and state.relics.all(func(id): return state.relicUsed[id]) and not state.has("cleanRoundPending"))
	_check("the Breakwater relics give Energy, cards, Strength, Dexterity, damage and Vulnerable",
		state.energy == plain.energy + 1 and state.piles.hand.size() == plain.piles.hand.size() + 2
		and state.player.status.strength == 1 and state.player.status.dexterity == 1
		and plain.enemies[0].hp - state.enemies[0].hp == 8 and state.enemies[0].status.vulnerable == 2)
	var strength: int = state.player.status.strength
	state.enemies[0].move = 0
	for _index in range(2):
		_play(rules, state, "closeShutters")
	rules.dispatch(state, {"type": "end"})
	_check("a second full block in the same fight pays nothing", state.turn == 3 and state.player.hp == 50
		and state.player.status.strength == strength)
	var poisoned: Dictionary = rules.start(options)
	_play(rules, poisoned, "closeShutters")
	_play(rules, poisoned, "closeShutters")
	poisoned.player.hp = 2
	poisoned.player.status.poison = 2
	rules.dispatch(poisoned, {"type": "end"})
	_check("dying to Poison after a full block leaves no pending trigger", poisoned.result == "defeat"
		and not poisoned.has("cleanRoundPending") and not poisoned.relicUsed.breakwaterBell)
	var husk_options := _options(deck, "ember_husks", 42, 4)
	husk_options.maxHp = 64
	husk_options.relics = ["answeringHammer", "unbowedCrest"]
	var husks: Dictionary = rules.start(husk_options)
	husks.player.block = 99
	for enemy in husks.enemies:
		if enemy.has("burst"):
			enemy.hp = 6
			enemy.block = 0
	rules.dispatch(husks, {"type": "end"})
	_check("a Husk burst from Answering Hammer is final and stops later relics", husks.relicUsed.answeringHammer
		and husks.result == "defeat" and not husks.relicUsed.unbowedCrest)
	var final: Dictionary = rules.start(options)
	_play(rules, final, "closeShutters")
	_play(rules, final, "closeShutters")
	final.enemies[0].hp = 8
	rules.dispatch(final, {"type": "end"})
	_check("Answering Hammer can win the fight as the turn begins", final.result == "victory" and final.enemies[0].hp == 0
		and final.player.hp == 50)

func _verify_pocket_relics(rules: RefCounted) -> void:
	var deck := []
	deck.resize(14)
	deck.fill("copperSplinter")
	var plain_options := _options(deck, "corroded", 42, 50)
	plain_options.maxHp = 64
	var plain: Dictionary = rules.start(plain_options)
	var options := plain_options.duplicate(true)
	options.relics = ["liningPocket", "secondBellows", "openPalm", "emptyScabbard", "lastEmber", "quietTithe"]
	var split: Dictionary = rules.start(options)
	for _index in range(3):
		_play(rules, split, "copperSplinter")
	rules.dispatch(split, {"type": "end"})
	_play(rules, split, "copperSplinter")
	_check("cards from different turns do not add up to a fourth card", split.turn == 2
		and split.relics.all(func(id): return not split.relicUsed[id]))
	var state: Dictionary = rules.start(options)
	for _index in range(3):
		_play(rules, state, "copperSplinter")
		_play(rules, plain, "copperSplinter")
	_check("an unused Pocket relic shows the turn's card count",
		rules.view(state).relics.all(func(relic): return relic.progress == "3/4"))
	_check("Pocket relics wait through the first three cards of a turn", state.relics.all(func(id): return not state.relicUsed[id])
		and state.enemies[0].hp == plain.enemies[0].hp)
	_check("the fourth card in one turn triggers all six Pocket relics", _play(rules, state, "copperSplinter")
		and _play(rules, plain, "copperSplinter") and state.relics.all(func(id): return state.relicUsed[id]))
	_check("the Pocket relics draw 2, give Energy, Block, Strength, heal and hit every enemy",
		state.piles.hand.size() == plain.piles.hand.size() + 2 and state.energy == plain.energy + 1
		and state.player.block == 8 and state.player.status.strength == 1 and state.player.hp == 54
		and state.enemies[0].hp == plain.enemies[0].hp - 6)
	_check("fights without a fourth-card relic keep no card count", not plain.has("turnCards"))
	for pair in [["lastEmber"], ["lastEmber", "quietTithe"]]:
		var burst_options := _options(deck, "ember_husks", 42, 4)
		burst_options.maxHp = 64
		burst_options.relics = pair
		var burst: Dictionary = rules.start(burst_options)
		for _index in range(3):
			_play(rules, burst, "copperSplinter", 1)
		burst.player.hp = 4
		burst.player.block = 0
		for enemy in burst.enemies:
			if enemy.has("burst"):
				enemy.hp = 6
				enemy.block = 0
		_play(rules, burst, "copperSplinter", 1)
		_check("a Husk burst from Last Ember is final with relics %s" % [pair], burst.player.hp == 0
			and burst.result == "defeat" and not burst.relicUsed.get("quietTithe", false))

func _verify_rival_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var end := {"type": "end"}
	var plain_options := _options(deck, "rookery", 42, 50)
	plain_options.maxHp = 64
	var plain: Dictionary = rules.start(plain_options)
	rules.dispatch(plain, end)
	var options := _options(deck, "rookery", 42, 50)
	options.maxHp = 64
	options.relics = ["hushWeight", "dampingCloth", "rivalsMark", "steadyHand", "challengeCoin", "mendersThread"]
	var state: Dictionary = rules.start(options)
	_check("Rival relics wait for an enemy to gain Strength", state.relics.all(func(id): return not state.relicUsed[id]))
	rules.dispatch(state, end)
	_check("the Lead Talon's Strength triggers all six Rival relics after its turn", plain.enemies[1].status.strength == 2
		and state.turn == 2 and state.relics.all(func(id): return state.relicUsed[id]) and not state.has("enemyStrengthPending"))
	_check("the Rival relics sap the Talon, Weaken both enemies, hit both, heal and give Strength and Dexterity",
		state.enemies[1].status.strength == 0 and state.enemies.all(func(enemy): return enemy.status.weak == 2)
		and range(2).all(func(index): return state.enemies[index].hp == plain.enemies[index].hp - 5)
		and state.player.hp == plain.player.hp + 5 and state.player.status.strength == 2 and state.player.status.dexterity == 1)
	var vigil_options := _options(["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"],
		"belfry_watchman", 5, 70)
	vigil_options.relics = ["hushWeight"]
	var vigil: Dictionary = rules.start(vigil_options)
	var vigil_start: int = vigil.events.size()
	rules.dispatch(vigil, end)
	var vigil_kinds: Array = vigil.events.slice(vigil_start).map(func(event): return event.kind)
	_check("Hush Weight saps Vigil Strength before the Watchman attacks with it", vigil_kinds.has("vigil")
		and vigil_kinds.find("sap") >= 0 and vigil_kinds.find("sap") < vigil_kinds.find("damage")
		and not vigil.has("enemyStrengthPending"))
	var bad := Rules.new({}, {}, {"badRival": {"name": "Bad Rival", "description": "x", "trigger": "first_enemy_strength",
		"effects": [{"kind": "draw", "amount": 1}]}})
	_check("enemy-Strength relics may not draw", "Invalid relic" in bad.validation_error)

func _verify_ward_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var end := {"type": "end"}
	var plain_options := _options(deck, "sexton", 42, 50)
	plain_options.maxHp = 64
	var plain: Dictionary = rules.start(plain_options)
	rules.dispatch(plain, end)
	var options := _options(deck, "sexton", 42, 50)
	options.maxHp = 64
	options.relics = ["saltWard", "thornCollar", "leadLining", "spiteThorn", "bitterRoot", "gallStone"]
	var state: Dictionary = rules.start(options)
	_check("Ward relics wait for the first debuff", state.relics.all(func(id): return not state.relicUsed[id]))
	rules.dispatch(state, end)
	_check("the Sexton's Vulnerable triggers all six Ward relics after its turn", plain.player.status.vulnerable == 2
		and state.turn == 2 and state.relics.all(func(id): return state.relicUsed[id]) and not state.has("debuffPending"))
	_check("the Ward relics shed the Vulnerable, heal, give Strength and Dexterity, and hit and poison the Sexton",
		state.player.status.vulnerable == 0 and state.player.hp == plain.player.hp + 5
		and state.player.status.strength == 1 and state.player.status.dexterity == 1
		and state.enemies[0].hp == plain.enemies[0].hp - 6 and state.enemies[0].status.poison == 3)
	var weak_options := _options(deck, "corroded", 42, 64)
	weak_options.playerStartWeak = 3
	weak_options.relics = ["saltWard"]
	var weak: Dictionary = rules.start(weak_options)
	_check("starting a fight Weak triggers Salt Ward at once and leaves the rest", weak.relicUsed.saltWard
		and weak.player.status.weak == 1 and not weak.has("debuffPending"))
	var last_options := _options(deck, "sexton", 42, 3)
	last_options.relics = ["thornCollar"]
	var last: Dictionary = rules.start(last_options)
	last.enemies[0].hp = 6
	last.player.status.poison = 3
	rules.dispatch(last, end)
	_check("Thorn Collar killing the last enemy after its turn wins before the hero's Poison ticks",
		last.result == "victory" and last.turn == 1 and last.player.hp == 3)
	var bad := Rules.new({}, {}, {"badWard": {"name": "Bad Ward", "description": "x", "trigger": "first_debuffed",
		"effects": [{"kind": "energy", "amount": 1}]}})
	_check("debuff relics may not give Energy", "Invalid relic" in bad.validation_error)

func _verify_brink_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var end := {"type": "end"}
	var plain_options := _options(deck, "rookery", 42, 34)
	plain_options.maxHp = 64
	var plain: Dictionary = rules.start(plain_options)
	rules.dispatch(plain, end)
	var options := _options(deck, "rookery", 42, 34)
	options.maxHp = 64
	options.relics = ["lastCandle", "splintedShield", "bloodOath", "hollowBell", "rustedNail", "tarCloak"]
	var state: Dictionary = rules.start(options)
	_check("Brink relics wait above half HP", state.relics.all(func(id): return not state.relicUsed[id]))
	rules.dispatch(state, end)
	_check("falling to half HP during the enemy turn triggers all six Brink relics", plain.player.hp * 2 <= 64
		and state.turn == 2 and state.relics.all(func(id): return state.relicUsed[id]) and not state.has("bloodiedPending"))
	_check("the Brink relics heal, give Strength and Dexterity, and leave every living enemy Vulnerable",
		state.player.hp > plain.player.hp and state.player.status.strength == 2 and state.player.status.dexterity == 2
		and state.enemies.all(func(enemy): return enemy.hp <= 0 or (enemy.status.vulnerable >= 1 and enemy.status.weak >= 1))
		and state.enemies[0].status.vulnerable == 2 and state.enemies[0].status.weak == 2)
	var low_options := _options(deck, "rookery", 42, 30)
	low_options.maxHp = 64
	low_options.relics = ["splintedShield"]
	var low: Dictionary = rules.start(low_options)
	_check("starting a fight at half HP or below triggers Splinted Shield at once", low.relicUsed.splintedShield
		and low.player.block == 10)
	var cost_options := _options(["crownTheClapper", "closeShutters", "closeShutters", "closeShutters", "closeShutters"],
		"corroded", 42, 35)
	cost_options.maxHp = 64
	cost_options.relics = ["bloodOath"]
	var cost: Dictionary = rules.start(cost_options)
	_check("paying Crown the Clapper's HP down to half triggers Blood Oath during the card", _play(rules, cost, "crownTheClapper")
		and cost.player.hp == 31 and cost.relicUsed.bloodOath and cost.player.status.strength == 5)
	var clock_options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"],
		"tower_clock", 42, 40)
	clock_options.maxHp = 64
	clock_options.relics = ["splintedShield", "bloodOath"]
	var clock: Dictionary = rules.start(clock_options)
	clock.enemies[0].hour = 11
	_check("a Midnight strike that halves HP resolves Brink relics before the card's command returns",
		_play(rules, clock, "closeShutters") and clock.player.hp * 2 <= 64 and not clock.has("bloodiedPending")
		and clock.relicUsed.splintedShield and clock.relicUsed.bloodOath and clock.player.status.strength == 2)
	var bad := Rules.new({}, {}, {"badCandle": {"name": "Bad Candle", "description": "x", "trigger": "first_bloodied",
		"effects": [{"kind": "draw", "amount": 1}]}})
	_check("half-HP relics may not draw", "Invalid relic" in bad.validation_error)

func _verify_mill_relics(rules: RefCounted) -> void:
	var thin := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"]
	var end := {"type": "end"}
	var plain: Dictionary = rules.start(_options(thin, "rookery", 42, 50))
	_play(rules, plain, "bellHammer", 1)
	rules.dispatch(plain, end)
	var options := _options(thin, "rookery", 42, 50)
	options.maxHp = 64
	options.relics = ["deckhandsGlove", "turnstone", "millwheel", "spindle", "siltSieve", "loomShuttle"]
	var state: Dictionary = rules.start(options)
	_check("Mill relics wait for the first reshuffle", state.relics.all(func(id): return not state.relicUsed[id]))
	_play(rules, state, "bellHammer", 1)
	rules.dispatch(state, end)
	_check("the turn-two reshuffle triggers all six Mill relics", state.turn == 2
		and state.relics.all(func(id): return state.relicUsed[id]) and not state.has("reshufflePending"))
	_check("the Mill relics draw, give Energy, Block, Strength and Poison, and heal", state.piles.hand.size() == 6
		and state.energy == rules.START_ENERGY + 1 and state.player.block == 7 and state.player.status.strength == 1
		and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.poison == 3)
		and state.player.hp == plain.player.hp + 4)
	var deep_options := _options(["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters"], "rookery", 42, 64)
	deep_options.relics = ["millwheel"]
	var deep: Dictionary = rules.start(deep_options)
	rules.dispatch(deep, end)
	_check("a draw pile that still has cards does not reshuffle", deep.turn == 2 and not deep.relicUsed.millwheel)
	# Ratchet Step drew a card until the version 131 rework.
	var legacy := Rules.new(Content.cards(Characters.STAR_BENDING_VERSION))
	var mid_options := _options(["ratchetStep", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"], "rookery")
	mid_options.relics = ["spindle"]
	mid_options.openingHandSize = 6
	var mid: Dictionary = legacy.start(mid_options)
	_check("a reshuffle inside Ratchet Step's draw triggers Spindle during the turn", mid.piles.draw.is_empty()
		and _play(legacy, mid, "bellHammer", 1) and _play(legacy, mid, "ratchetStep", 1) and mid.turn == 1
		and mid.relicUsed.spindle and mid.player.status.strength == 1 and not mid.has("reshufflePending"))

func _verify_keeper_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var end := {"type": "end"}
	var plain: Dictionary = rules.start(_options(deck, "rookery", 42, 50))
	rules.dispatch(plain, end)
	var spare_options := _options(deck, "rookery", 42, 50)
	spare_options.relics = ["bankedEmber", "misersPurse", "slackTide"]
	var spare: Dictionary = rules.start(spare_options)
	var events_before: int = spare.events.size()
	rules.dispatch(spare, end)
	var first_damage: Array = spare.events.slice(events_before).filter(func(event):
		return event.kind == "damage" and event.actor == spare.player.name)
	_check("ending with unspent Energy triggers Banked Ember, Miser's Purse and Slack Tide before enemies act",
		spare.relicUsed.bankedEmber and spare.relicUsed.misersPurse and spare.relicUsed.slackTide
		and spare.player.status.strength == 1 and not first_damage.is_empty() and first_damage[0].absorbed > 0
		and spare.player.hp > plain.player.hp)
	var spent_options := _options(["closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters",
		"closeShutters", "closeShutters", "closeShutters"], "rookery", 42, 50)
	spent_options.relics = ["bankedEmber"]
	var spent: Dictionary = rules.start(spent_options)
	while spent.energy > 0:
		if not _play(rules, spent, "closeShutters"):
			break
	rules.dispatch(spent, end)
	_check("spending every Energy leaves Banked Ember unused", spent.energy == rules.START_ENERGY and spent.turn == 2
		and not spent.relicUsed.bankedEmber)
	var wound_options := _options(deck, "rookery", 42, 50)
	wound_options.maxHp = 64
	wound_options.relics = ["grudgeKnot", "bruiseSalve", "shellPlate"]
	var wound: Dictionary = rules.start(wound_options)
	_check("wound relics wait for an enemy to cost HP", not wound.relicUsed.grudgeKnot)
	rules.dispatch(wound, end)
	_check("the first enemy wound triggers Grudge Knot, Bruise Salve and Shell Plate", wound.turn == 2
		and wound.relicUsed.grudgeKnot and wound.relicUsed.bruiseSalve and wound.relicUsed.shellPlate
		and wound.player.status.strength == 1 and wound.player.hp > plain.player.hp)
	var bad_draw := Rules.new({}, {}, {"badDraw": {"name": "Bad Draw", "description": "x", "trigger": "turn_end_energy",
		"effects": [{"kind": "draw", "amount": 1}]}})
	var bad_energy := Rules.new({}, {}, {"badSpark": {"name": "Bad Spark", "description": "x", "trigger": "first_enemy_wound",
		"effects": [{"kind": "energy", "amount": 1}]}})
	var good_block := Rules.new({}, {}, {"goodPlate": {"name": "Good Plate", "description": "x", "trigger": "first_enemy_wound",
		"effects": [{"kind": "block", "amount": 3}]}})
	_check("end-of-turn and wound relics may not draw or give Energy", "Invalid relic" in bad_draw.validation_error
		and "Invalid relic" in bad_energy.validation_error and good_block.validation_error.is_empty())

func _verify_watch_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["watchGlass"]
	var state: Dictionary = rules.start(options)
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Watch Glass waits through turn two", state.turn == 2 and not state.relicUsed.watchGlass and state.piles.hand.size() == 5)
	rules.dispatch(state, end)
	_check("Watch Glass draws 2 more on turn three", state.result == null and state.turn == 3
		and state.piles.hand.size() == 7 and state.relicUsed.watchGlass)
	var kill_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer"], "rookery")
	kill_options.relics = ["raggedBanner"]
	var kill: Dictionary = rules.start(kill_options)
	kill.enemies[0].hp = 1
	_check("a kill with another enemy standing triggers Ragged Banner", _play(rules, kill, "bellHammer", 0)
		and kill.player.status.strength == 1 and kill.relicUsed.raggedBanner)
	var power_options := _options(["crownTheClapper", "closeShutters", "closeShutters", "closeShutters", "closeShutters"], "corroded", 42, 50)
	power_options.maxHp = 64
	power_options.relics = ["hearthBrick"]
	var power: Dictionary = rules.start(power_options)
	_check("Hearth Brick heals 4 after Crown the Clapper's 4 HP cost", _play(rules, power, "crownTheClapper")
		and power.player.hp == 50 and power.relicUsed.hearthBrick)
	var upgraded := {"card": "latchkey", "upgraded": true}
	var latch_options := _options([upgraded, upgraded, upgraded, upgraded, upgraded], "rookery")
	latch_options.relics = ["patienceStone", "burnisher"]
	var latch: Dictionary = rules.start(latch_options)
	_check("an upgraded Latchkey triggers Patience Stone and Burnisher", _play(rules, latch, "latchkey", 1)
		and latch.player.status.strength == 1 and latch.relicUsed.patienceStone and latch.relicUsed.burnisher
		and latch.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.vulnerable == 1))
	var potion_options := _options(deck, "rookery", 42, 50)
	potion_options.maxHp = 64
	potion_options.relics = ["salveCork"]
	potion_options.potions = ["wardglass"]
	var potion: Dictionary = rules.start(potion_options)
	_check("Salve Cork heals 5 after the first potion", rules.dispatch(potion, {"type": "potion", "slot": 0}).ok
		and potion.player.hp == 55 and potion.relicUsed.salveCork)

func _verify_weir_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["weirStone"]
	var state: Dictionary = rules.start(options)
	_check("Weir Stone waits for turn two", not state.relicUsed.weirStone
		and state.enemies.all(func(enemy): return enemy.status.poison == 0))
	rules.dispatch(state, {"type": "end"})
	_check("Weir Stone gives every living enemy 3 Poison on turn two", state.turn == 2 and state.relicUsed.weirStone
		and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.poison == 3))
	var skill_options := _options(["moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket"], "rookery")
	skill_options.relics = ["cinderAnvil", "hymnBook"]
	var skill: Dictionary = rules.start(skill_options)
	var energy_before: int = skill.energy
	var gasket_cost: int = Content.cards().moltenGasket.cost
	_check("Molten Gasket triggers Cinder Anvil and Hymn Book", _play(rules, skill, "moltenGasket")
		and skill.player.status.strength == 1 and skill.energy == energy_before - gasket_cost + 1
		and skill.relicUsed.cinderAnvil and skill.relicUsed.hymnBook)
	var kill_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer"], "rookery")
	kill_options.relics = ["tollRope", "barnacle"]
	var kill: Dictionary = rules.start(kill_options)
	kill.enemies[0].hp = 1
	energy_before = kill.energy
	var hammer_cost: int = Content.cards().bellHammer.cost
	_check("the first Attack's kill triggers Toll Rope and Barnacle", _play(rules, kill, "bellHammer", 0)
		and kill.energy == energy_before - hammer_cost + 1 and kill.player.block == 8
		and kill.relicUsed.tollRope and kill.relicUsed.barnacle)
	var upgraded := {"card": "bellHammer", "upgraded": true}
	var hook_options := _options([upgraded, upgraded, upgraded, upgraded, upgraded], "rookery")
	hook_options.relics = ["salvageHook"]
	var hook: Dictionary = rules.start(hook_options)
	_check("an upgraded card triggers Salvage Hook", _play(rules, hook, "bellHammer", 1)
		and hook.player.status.strength == 1 and hook.relicUsed.salvageHook)

func _verify_ferry_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["riverStone"]
	var state: Dictionary = rules.start(options)
	var end := {"type": "end"}
	for turn in range(3):
		_check("River Stone waits for turn four (turn %d)" % state.turn, not state.relicUsed.riverStone
			and state.enemies.all(func(enemy): return enemy.status.weak == 0))
		rules.dispatch(state, end)
	_check("River Stone gives every living enemy 2 Weak on turn four", state.result == null and state.turn == 4
		and state.relicUsed.riverStone and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.weak == 2))
	var power_options := _options(["crownTheClapper", "closeShutters", "closeShutters", "closeShutters", "closeShutters",
		"closeShutters", "closeShutters", "closeShutters"])
	power_options.relics = ["ropeLadder"]
	var power: Dictionary = rules.start(power_options)
	_check("Rope Ladder draws 2 after the first Power", _play(rules, power, "crownTheClapper")
		and power.piles.hand.size() == 6 and power.relicUsed.ropeLadder)
	var play_options := _options(["latchkey", {"card": "bellHammer", "upgraded": true}, "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"], "rookery")
	play_options.relics = ["ferrymansLantern", "lockKeeper", "oarlock", "eelskin"]
	play_options.openingHandSize = 2
	var play: Dictionary = rules.start(play_options)
	play.enemies[0].block = 3
	_check("Latchkey triggers Ferryman's Lantern, Lock Keeper and Oarlock", _play(rules, play, "latchkey", 0)
		and play.player.block == 6 and play.piles.hand.size() == 2 and play.player.status.strength == 1
		and play.relicUsed.ferrymansLantern
		and play.relicUsed.lockKeeper and play.relicUsed.oarlock and not play.relicUsed.eelskin)
	var upgraded_uid := -1
	for item in play.piles.hand:
		if item.get("upgraded", false):
			upgraded_uid = item.uid
	var energy_before: int = play.energy
	var cost: int = Content.cards().bellHammer.cost
	_check("an upgraded card triggers Eelskin", upgraded_uid >= 0
		and rules.dispatch(play, {"type": "play", "uid": upgraded_uid, "target": 1}).ok
		and play.energy == energy_before - cost + 1 and play.relicUsed.eelskin)

func _verify_surveyor_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["tallyStick", "sternLamp"]
	var state: Dictionary = rules.start(options)
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Tally Stick gives 1 more Energy on turn two", state.turn == 2 and state.energy == rules.START_ENERGY + 1
		and state.relicUsed.tallyStick and not state.relicUsed.sternLamp)
	rules.dispatch(state, end)
	_check("Stern Lamp gives 10 Block on turn three", state.result == null and state.turn == 3
		and state.player.block == 10 and state.relicUsed.sternLamp)
	var skill_options := _options(["moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket"], "rookery")
	skill_options.relics = ["mapPin"]
	var skill: Dictionary = rules.start(skill_options)
	_check("Map Pin adds 5 Block after the first Skill", _play(rules, skill, "moltenGasket")
		and skill.player.block == 13 and skill.relicUsed.mapPin)
	var hit_options := _options(["latchkey", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer"], "rookery", 42, 50)
	hit_options.maxHp = 64
	hit_options.relics = ["brineJar", "surveyorsRope"]
	var hit: Dictionary = rules.start(hit_options)
	hit.enemies[1].block = 3
	_check("Latchkey removes the Block and Brine Jar poisons every enemy", _play(rules, hit, "latchkey", 1)
		and hit.relicUsed.brineJar and hit.enemies.all(func(enemy): return enemy.status.poison == 3))
	hit.enemies[0].hp = 1
	_check("the first kill triggers Surveyor's Rope", _play(rules, hit, "bellHammer", 0)
		and hit.player.hp == 55 and hit.relicUsed.surveyorsRope)
	var potion_options := _options(deck, "rookery")
	potion_options.relics = ["driftGlass"]
	potion_options.potions = ["wardglass"]
	var potion: Dictionary = rules.start(potion_options)
	var energy_before: int = potion.energy
	_check("Drift Glass gives 1 Energy after the first potion", rules.dispatch(potion, {"type": "potion", "slot": 0}).ok
		and potion.energy == energy_before + 1 and potion.relicUsed.driftGlass)

func _verify_lamplighter_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["soapstone", "lamplightersPole", "oilcloth"]
	var state: Dictionary = rules.start(options)
	_check("Soapstone gives every enemy 2 Poison to open the fight", state.relicUsed.soapstone
		and state.enemies.all(func(enemy): return enemy.status.poison == 2))
	var end := {"type": "end"}
	rules.dispatch(state, end)
	rules.dispatch(state, end)
	_check("Lamplighter's Pole gives 1 more Energy on turn three", state.result == null and state.turn == 3
		and state.energy == rules.START_ENERGY + 1 and state.relicUsed.lamplightersPole and not state.relicUsed.oilcloth)
	rules.dispatch(state, end)
	_check("Oilcloth draws 2 more on turn four", state.result == null and state.turn == 4
		and state.piles.hand.size() == 7 and state.relicUsed.oilcloth)
	var skill_options := _options(["moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket", "moltenGasket"], "rookery", 42, 50)
	skill_options.maxHp = 64
	skill_options.relics = ["wickTrimmer", "lampOil"]
	var skill: Dictionary = rules.start(skill_options)
	_check("Molten Gasket triggers Wick Trimmer and Lamp Oil", _play(rules, skill, "moltenGasket")
		and skill.player.block == 14 and skill.player.hp == 53 and skill.relicUsed.wickTrimmer and skill.relicUsed.lampOil)
	var kill_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer"], "rookery")
	kill_options.relics = ["chainLink"]
	var kill: Dictionary = rules.start(kill_options)
	kill.enemies[0].hp = 1
	_check("a kill with another enemy standing triggers Chain Link", _play(rules, kill, "bellHammer", 0)
		and kill.player.block == 5 and kill.piles.hand.size() == 5 and kill.relicUsed.chainLink)

func _verify_harbor_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["slateCharm", "harborBell"]
	var state: Dictionary = rules.start(options)
	_check("Slate Charm waits for turn two", state.enemies.all(func(enemy): return enemy.status.weak == 0))
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Slate Charm gives every living enemy 1 Weak on turn two", state.turn == 2 and state.relicUsed.slateCharm
		and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.weak == 1))
	rules.dispatch(state, end)
	rules.dispatch(state, end)
	_check("Harbor Bell gives 1 Strength on turn four", state.result == null and state.turn == 4
		and state.player.status.strength == 1 and state.relicUsed.harborBell)
	var play_options := _options(["latchkey", {"card": "bellHammer", "upgraded": true}, "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"], "rookery")
	play_options.relics = ["lanternWick", "tideQuill", "tallowSeal", "mooringHook"]
	play_options.potions = ["wardglass"]
	play_options.openingHandSize = 2
	var play: Dictionary = rules.start(play_options)
	play.enemies[0].block = 3
	var energy_before: int = play.energy
	_check("Latchkey breaks the Block and triggers Lantern Wick and Tallow Seal", _play(rules, play, "latchkey", 0)
		and play.relicUsed.lanternWick and play.relicUsed.tallowSeal and play.energy == energy_before + 1
		and play.piles.hand.size() == 2)
	var hand_before: int = play.piles.hand.size()
	var upgraded_uid := -1
	for item in play.piles.hand:
		if item.get("upgraded", false):
			upgraded_uid = item.uid
	_check("an upgraded card triggers Tide Quill", upgraded_uid >= 0
		and rules.dispatch(play, {"type": "play", "uid": upgraded_uid, "target": 1}).ok
		and play.relicUsed.tideQuill and play.piles.hand.size() == hand_before)
	_check("Mooring Hook gives 1 Strength after the first potion", rules.dispatch(play, {"type": "potion", "slot": 0}).ok
		and play.player.status.strength == 1 and play.relicUsed.mooringHook)

func _verify_shipwright_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["saltedLedger", "keelPlank", "ashCirclet"]
	var state: Dictionary = rules.start(options)
	_check("Salted Ledger opens with 7 cards", state.piles.hand.size() == 7 and state.relicUsed.saltedLedger)
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Keel Plank gives 8 Block on turn two", state.turn == 2 and state.player.block == 8 and state.relicUsed.keelPlank
		and not state.relicUsed.ashCirclet)
	rules.dispatch(state, end)
	_check("Ash Circlet gives every living enemy 3 Scorch on turn three", state.result == null and state.turn == 3
		and state.enemies.all(func(enemy): return enemy.hp <= 0 or enemy.status.scorch == 3))
	var attack_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer", "bellHammer"], "rookery")
	attack_options.relics = ["rivetPouch", "gallowsChalk"]
	var attack: Dictionary = rules.start(attack_options)
	attack.enemies[0].hp = 1
	_check("the first Attack's kill triggers Gallows Chalk and Rivet Pouch", _play(rules, attack, "bellHammer", 0)
		and attack.player.status.strength == 1 and attack.enemies[1].status.vulnerable == 1
		and attack.relicUsed.rivetPouch and attack.relicUsed.gallowsChalk)
	var power_options := _options(["crownTheClapper", "closeShutters", "closeShutters", "closeShutters", "closeShutters"])
	power_options.relics = ["chimeworkSpring"]
	var power: Dictionary = rules.start(power_options)
	var energy_before: int = power.energy
	var cost: int = Content.cards().crownTheClapper.cost
	_check("Chimework Spring refunds 1 Energy after the first Power", _play(rules, power, "crownTheClapper")
		and power.energy == energy_before - cost + 1 and power.relicUsed.chimeworkSpring)

func _verify_tinker_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "closeShutters", "copperSplinter", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters", "bellHammer", "closeShutters",
		"bellHammer", "closeShutters", "bellHammer", "closeShutters"]
	var options := _options(deck, "rookery", 42, 64)
	options.relics = ["tinderPouch", "fogHorn"]
	var state: Dictionary = rules.start(options)
	_check("Tinder Pouch gives every enemy 2 Scorch", state.enemies.all(func(enemy): return enemy.status.scorch == 2))
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Tinder Pouch Scorch burns 2 then 1", state.enemies[0].hp == 20 and state.enemies[0].status.scorch == 1)
	rules.dispatch(state, end)
	_check("Fog Horn waits until turn four", state.turn == 3 and not state.relicUsed.fogHorn)
	rules.dispatch(state, end)
	_check("Fog Horn gives 10 Block on turn four", state.result == null and state.turn == 4
		and state.player.block == 10 and state.relicUsed.fogHorn)
	var play_options := _options(deck)
	play_options.relics = ["gaffersGlove", "cinderTongs"]
	var play: Dictionary = rules.start(play_options)
	_check("Gaffer's Glove ignores Skills", _play(rules, play, "closeShutters") and not play.relicUsed.gaffersGlove)
	var block_before: int = play.player.block
	var hand_before: int = play.piles.hand.size()
	_check("Copper Splinter triggers Gaffer's Glove and Cinder Tongs together", _play(rules, play, "copperSplinter", 0)
		and play.player.block == block_before + 4 and play.piles.hand.size() == hand_before
		and play.relicUsed.gaffersGlove and play.relicUsed.cinderTongs)
	var kill_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
		"bellHammer", "bellHammer"], "rookery")
	kill_options.relics = ["tatteredPennant", "pilgrimsCandle"]
	var kill: Dictionary = rules.start(kill_options)
	kill.enemies[0].hp = 1
	var kill_hand: int = kill.piles.hand.size()
	_check("a kill with another enemy standing triggers Tattered Pennant and Pilgrim's Candle", _play(rules, kill, "bellHammer", 0)
		and kill.player.block == 8 and kill.piles.hand.size() == kill_hand + 1
		and kill.relicUsed.tatteredPennant and kill.relicUsed.pilgrimsCandle)

func _verify_chandler_relics(rules: RefCounted) -> void:
	var deck := ["bellHammer", "bellHammer", "closeShutters", "closeShutters", "bellHammer", "bellHammer",
		"closeShutters", "bellHammer", "bellHammer", "closeShutters", "bellHammer", "bellHammer",
		"closeShutters", "bellHammer", "bellHammer", "closeShutters", "bellHammer", "bellHammer"]
	var options := _options(deck, "corroded", 42, 64)
	options.relics = ["brassThimble", "sootLantern", "mendedBellrope", "fourthChime"]
	var state: Dictionary = rules.start(options)
	_check("Brass Thimble opens with 1 Dexterity", state.player.status.dexterity == 1 and state.relicUsed.brassThimble)
	_check("Soot Lantern gives every enemy 1 Weak", state.enemies.all(func(enemy): return enemy.status.weak == 1))
	state.player.hp = 50
	var end := {"type": "end"}
	rules.dispatch(state, end)
	_check("Mended Bellrope and Fourth Chime wait", not state.relicUsed.mendedBellrope and not state.relicUsed.fourthChime)
	var hp_before: int = state.player.hp
	rules.dispatch(state, end)
	_check("Mended Bellrope heals 3 on turn three", state.turn == 3 and state.player.hp == mini(hp_before + 3, 64)
		and state.relicUsed.mendedBellrope)
	rules.dispatch(state, end)
	_check("Fourth Chime gives 2 Energy on turn four", state.result == null and state.turn == 4 and state.energy == 5
		and state.relicUsed.fourthChime)
	var skill_options := _options(deck)
	skill_options.relics = ["ropewalkKnot"]
	var skill: Dictionary = rules.start(skill_options)
	_check("Ropewalk Knot ignores Attacks", _play(rules, skill, "bellHammer") and not skill.relicUsed.ropewalkKnot)
	var hand_before: int = skill.piles.hand.size()
	_check("Ropewalk Knot draws 1 after the first Skill only", _play(rules, skill, "closeShutters")
		and skill.relicUsed.ropewalkKnot and skill.piles.hand.size() == hand_before)
	var kill_options := _options(deck)
	kill_options.relics = ["sextonsCoin"]
	var kill: Dictionary = rules.start(kill_options)
	kill.player.hp = 40
	kill.enemies[0].hp = 1
	_check("Sexton's Coin heals 4 after the first kill", _play(rules, kill, "bellHammer", 0)
		and kill.relicUsed.sextonsCoin and kill.player.hp == 44)
	var invalid := Rules.new({}, {}, {"badThimble": {"name": "Bad", "description": "x", "trigger": "combat_start",
		"effects": [{"kind": "status", "target": "enemy", "status": "weak", "amount": 1}]}})
	_check("a relic status aimed at an enemy fails validation", "Invalid relic" in invalid.validation_error)

func _verify_curio_relics(rules: RefCounted) -> void:
	var opening_options := _options(["bellHammer", "bellHammer", "closeShutters", "closeShutters", "bellHammer", "bellHammer",
		"closeShutters", "bellHammer", "bellHammer", "closeShutters", "bellHammer", "bellHammer"], "corroded")
	opening_options.relics = ["leadSounding", "tarnishedPin", "tallyWheel"]
	var opening: Dictionary = rules.start(opening_options)
	_check("Lead Sounding starts the fight with 6 Block", opening.player.block == 6 and opening.relicUsed.leadSounding)
	_check("Tarnished Pin gives every enemy 1 Vulnerable at the start",
		opening.enemies.all(func(enemy): return enemy.status.vulnerable == 1) and opening.relicUsed.tarnishedPin)
	_check("Tally Wheel waits for the second turn", not opening.relicUsed.tallyWheel and opening.piles.hand.size() == 5)
	_check("Tally Wheel draws 2 more on the second turn",
		rules.dispatch(opening, {"type": "end"}).ok and opening.turn == 2 and opening.relicUsed.tallyWheel
		and opening.piles.hand.size() == 7 and rules.replay(opening_options, opening.commands) == opening)
	var breach_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"])
	breach_options.merge({"relics": ["breachWedge"], "enemyStartBlock": 3})
	var breach: Dictionary = rules.start(breach_options)
	_check("Breach Wedge gains 5 Block once after a card removes an enemy's last Block",
		_play(rules, breach, "bellHammer") and breach.enemies[0].block == 0 and breach.player.block == 5
		and breach.relicUsed.breachWedge)
	var power_options := _options(["rivercoat", "rivercoat", "bellHammer", "bellHammer", "bellHammer"])
	power_options.relics = ["emberBead"]
	var power: Dictionary = rules.start(power_options)
	_check("Ember Bead gives 1 Strength after the first Power only",
		_play(rules, power, "rivercoat") and power.player.status.strength == 1 and power.relicUsed.emberBead)
	var potion_options := _options(["bellHammer", "closeShutters", "hushCloth", "hookAndBrace", "bellHammer", "bellHammer"])
	potion_options.merge({"relics": ["corkFloat"], "potions": ["wardglass", "wardglass", null]})
	var potion: Dictionary = rules.start(potion_options)
	_check("Cork Float adds 6 Block after the first potion only",
		rules.dispatch(potion, {"type": "potion", "slot": 0}).ok and potion.player.block == 16
		and rules.dispatch(potion, {"type": "potion", "slot": 1}).ok and potion.player.block == 26)
	var paired_options := potion_options.duplicate(true)
	paired_options.relics = ["wickCoil", "corkFloat"]
	var paired: Dictionary = rules.start(paired_options)
	_check("Wick Coil and Cork Float both fire on the same first potion, in held order",
		rules.dispatch(paired, {"type": "potion", "slot": 0}).ok and paired.player.block == 16
		and paired.events.filter(func(event): return event.kind == "relic").map(func(event): return event.id) == ["wickCoil", "corkFloat"])
	var reflux_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"], Campaign.REFLUX_SMELTER)
	reflux_options.relics = ["tarnishedPin"]
	var reflux: Dictionary = rules.start(reflux_options)
	_check("Tarnished Pin on the Reflux Smelter returns 1 Vulnerable to the player",
		reflux.enemies[0].status.vulnerable == 1 and reflux.player.status.vulnerable == 1)
	var invalid := Rules.new({}, {}, {"badPin": {"name": "Bad Pin", "description": "x", "trigger": "combat_start",
		"effects": [{"kind": "area_status", "status": "glory", "amount": 1}]}})
	_check("a relic with an unknown area status fails validation", "Invalid relic" in invalid.validation_error)

func _verify_guild_relics(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var upgraded_hammer := {"card": "bellHammer", "upgraded": true}
	var guard_options := _options(["steadyRinging", {"card": "hushCloth", "upgraded": true}, "hushCloth", upgraded_hammer])
	guard_options.relics = ["nightGlass", "engraversLens"]
	var guard: Dictionary = rules.start(guard_options)
	_check("unupgraded play and keeping a Retain card in hand spend neither relic",
		_play(rules, guard, "steadyRinging") and rules.dispatch(guard, end).ok
		and guard.relicUsed == {"nightGlass": false, "engraversLens": false})
	var upgraded_hush: Dictionary = guard.piles.hand.filter(func(card): return card.card == "hushCloth" and card.upgraded)[0]
	_check("first upgraded Retain play grants flat Block and refunds 1 Energy",
		rules.dispatch(guard, {"type": "play", "uid": upgraded_hush.uid}).ok and guard.player.block == 15 and guard.energy == 3
		and guard.events.slice(-5).map(func(event): return event.kind) == ["move", "relic", "block", "relic", "energy"]
		and rules.view(guard).relics.all(func(relic): return relic.used))
	_check("later upgraded and Retain cards get no extra Block or Energy",
		_play(rules, guard, "hushCloth") and _play(rules, guard, "bellHammer")
		and guard.player.block == 24 and guard.energy == 1 and rules.replay(guard_options, guard.commands) == guard)

	var potion_options := _options(["bellHammer", "closeShutters", "hushCloth", "hookAndBrace", "bellHammer",
		"closeShutters", "hushCloth", "hookAndBrace", "bellHammer", "closeShutters", "bellHammer"])
	potion_options.merge({"relics": ["wickCoil"], "potions": [null, "sparkVial", "wardglass"]})
	var mix: Dictionary = rules.start(potion_options)
	_check("missing potion slot preserves Wick Coil", not rules.dispatch(mix, {"type": "potion", "slot": 0}).ok
		and not mix.relicUsed.wickCoil and mix.commands.is_empty())
	_check("Spark Vial resolves fully before Wick Coil draws two cards",
		rules.dispatch(mix, {"type": "potion", "slot": 1}).ok and mix.energy == 5 and mix.piles.hand.size() == 8
		and mix.events.slice(-3) == [{"kind": "draw", "source": "sparkVial", "amount": 1},
			{"kind": "relic", "id": "wickCoil"}, {"kind": "draw", "source": "wickCoil", "amount": 2}])
	_check("second potion gets its own effect only", rules.dispatch(mix, {"type": "potion", "slot": 2}).ok
		and mix.player.block == 10 and mix.piles.hand.size() == 8 and rules.replay(potion_options, mix.commands) == mix)
	var capped_options := potion_options.duplicate(true)
	capped_options.openingHandSize = 9
	var capped: Dictionary = rules.start(capped_options)
	_check("Wick Coil spends on first potion even when its draw reaches the ten-card limit",
		rules.dispatch(capped, {"type": "potion", "slot": 1}).ok and capped.piles.hand.size() == 10
		and capped.relicUsed.wickCoil and capped.events.back().amount == 0)

	var breach_options := _options(["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer"])
	breach_options.merge({"relics": ["fractureGauge"], "enemyStartBlock": 8})
	var breach: Dictionary = rules.start(breach_options)
	_check("Fracture Gauge waits for the last Block and follows a resolved hit",
		_play(rules, breach, "bellHammer") and breach.enemies[0].block == 1 and not breach.relicUsed.fractureGauge
		and _play(rules, breach, "bellHammer") and breach.enemies[0].block == 0 and breach.enemies[0].hp == 32
		and breach.events.back() == {"kind": "draw", "source": "fractureGauge", "amount": 1}
		and rules.replay(breach_options, breach.commands) == breach)
	# Breach Plate stripped Block until the version 131 rework.
	var legacy := Rules.new(Content.cards(Characters.STAR_BENDING_VERSION))
	var strip_options := _options(["breachPlate", "breachPlate"], "rookery")
	strip_options.merge({"relics": ["fractureGauge"], "enemyStartBlock": 7})
	var strip: Dictionary = legacy.start(strip_options)
	_check("removing Block without a hit triggers Fracture Gauge once even with another target",
		_play(legacy, strip, "breachPlate", 0) and _play(legacy, strip, "breachPlate", 1)
		and strip.enemies[0].hp == 22 and strip.enemies[1].hp == 27
		and strip.enemies.all(func(enemy): return enemy.block == 0)
		and strip.events.filter(func(event): return event.kind == "relic").size() == 1
		and legacy.replay(strip_options, strip.commands) == strip)

	var rout_options := _options([upgraded_hammer, upgraded_hammer, "copperSplinter", "bitterOil"], "rookery")
	rout_options.relics = ["routStandard"]
	var rout: Dictionary = rules.start(rout_options)
	_check("Rout Standard refunds 1 Energy after the first of two enemies is defeated by a card",
		_play(rules, rout, "bellHammer") and _play(rules, rout, "bellHammer") and not rout.relicUsed.routStandard
		and _play(rules, rout, "copperSplinter") and rout.enemies[0].hp == 0 and rout.enemies[1].hp == 27
		and rout.energy == 2 and rout.relicUsed.routStandard and rules.replay(rout_options, rout.commands) == rout)
	var poison: Dictionary = rules.start(rout_options)
	_check("end-turn Poison defeat bypasses Rout Standard",
		_play(rules, poison, "bellHammer") and _play(rules, poison, "bellHammer") and _play(rules, poison, "bitterOil")
		and rules.dispatch(poison, end).ok and poison.enemies[0].hp == 0 and not poison.relicUsed.routStandard)
	var pair := [{"name": "First Sentry", "hp": 5, "moves": [{"kind": "block", "amount": 1}]},
		{"name": "Second Sentry", "hp": 5, "moves": [{"kind": "block", "amount": 1}]}]
	var group_rules := Rules.new({}, {"sentries": pair})
	var sweep_options := _options(["cathedralSweep"], "sentries")
	sweep_options.relics = ["routStandard"]
	var sweep := group_rules.start(sweep_options)
	_check("a card that defeats the entire group in one play leaves Rout Standard ready",
		_play(group_rules, sweep, "cathedralSweep") and sweep.result == "victory" and not sweep.relicUsed.routStandard)

	var dawn_options := _options(["starRise", "starStrike"])
	dawn_options.merge({"character": "starreader", "relics": ["thirdBell", "fractureGauge"]})
	var dawn: Dictionary = rules.start(dawn_options)
	_check("Third Bell stays ready through the opening of turn two", rules.dispatch(dawn, end).ok
		and dawn.turn == 2 and dawn.player.status.strength == 0 and not dawn.relicUsed.thirdBell)
	_check("Third Bell strengthens dawn Omens, which do not spend the played-card Fracture Gauge",
		_play(rules, dawn, "starRise") and rules.dispatch(dawn, end).ok and dawn.turn == 3
		and dawn.player.status.strength == 1 and dawn.relicUsed.thirdBell and not dawn.relicUsed.fractureGauge
		and dawn.enemies[0].block == 0 and dawn.enemies[0].hp == 33
		and dawn.events.slice(-5).map(func(event): return event.kind) == ["turn", "relic", "status", "omen_resolve", "damage"])
	_check("Fourth turn keeps the one Strength from Third Bell",
		rules.dispatch(dawn, end).ok and dawn.turn == 4 and dawn.player.status.strength == 1
		and rules.replay(dawn_options, dawn.commands) == dawn)

func _verify_apothecary(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var solvent := {"type": "potion", "slot": 0, "target": 0}
	var guard_options := _options(["bellHammer", "closeShutters", "hookAndBrace", "hushCloth", "tollTwice",
		"bellHammer", "closeShutters", "bellHammer"], "carillon")
	guard_options.merge({"potions": ["seambreakSolvent", "hushExtract"], "potionLimit": 1,
		"relics": ["fractureGauge", "wickCoil"], "bossFourthCardBlock": 4})
	var guard: Dictionary = rules.start(guard_options)
	rules.dispatch(guard, end)
	var before := guard.duplicate(true)
	_check("targeted potion rejects missing, floating-point and out-of-range targets without consuming the slot",
		not rules.dispatch(guard, {"type": "potion", "slot": 0}).ok
		and not rules.dispatch(guard, {"type": "potion", "slot": 0, "target": 0.0}).ok
		and not rules.dispatch(guard, {"type": "potion", "slot": 0, "target": 1}).ok and guard == before
		and rules.view(guard).potions[0].target)
	_check("Solvent preview shows 12 Block stripped without mutating combat",
		rules.preview_potion(guard, 0, 0) == [{"kind": "strip_block", "target": 0, "amount": 0, "absorbed": 12}]
		and guard == before and rules.preview_potion(guard, 0, -1).is_empty())
	_check("Solvent clears the charged guard, applies Vulnerable, then fires Wick Coil after consuming the potion",
		rules.dispatch(guard, solvent).ok and guard.enemies[0].status.vulnerable == 1
		and rules.view(guard).enemies[0].intent.kind == "recover" and guard.potions == [null, "hushExtract"]
		and guard.events.slice(-6).map(func(event): return event.kind) == ["potion", "strip_block", "guard_break", "status", "relic", "draw"]
		and guard.events[-6].target == 0 and guard.events.back().amount == 2 and guard.relicUsed.wickCoil
		and not guard.relicUsed.fractureGauge and guard.cardsPlayedThisTurn == 0 and guard.commands.back() == solvent)
	_check("a targeted potion spends the boss allowance and replays exactly",
		not rules.dispatch(guard, {"type": "potion", "slot": 1, "target": 0}).ok and guard.potionsRemaining == 0
		and guard.potions[1] == "hushExtract" and rules.replay(guard_options, guard.commands) == guard)

	var group_options := _options(["markTheSeam"], "rookery")
	group_options.merge({"potions": ["cinderSalts", "hushExtract", "verdigrisOil"], "enemyStartBlock": 3,
		"playerStartWeak": 1, "relics": ["fractureGauge", "routStandard"]})
	var group: Dictionary = rules.start(group_options)
	_play(rules, group, "markTheSeam")
	var preview: Array = rules.preview_potion(group, 0)
	_check("Cinder Salts preview shows equal flat damage through Block even with Weak and Vulnerable",
		preview.size() == 2 and preview.all(func(hit): return hit.amount == 4 and hit.absorbed == 3))
	_check("Cinder Salts keeps the untargeted command shape and does not trigger played-card relics",
		rules.dispatch(group, {"type": "potion", "slot": 0, "target": 0}).ok
		and group.commands.back() == {"type": "potion", "slot": 0} and group.enemies[0].hp == 18 and group.enemies[1].hp == 23
		and not group.relicUsed.fractureGauge and not group.relicUsed.routStandard)
	_check("Hush Extract weakens only the chosen enemy and updates the current forecast",
		rules.dispatch(group, {"type": "potion", "slot": 1, "target": 0}).ok
		and group.enemies[0].status.weak == 2 and group.enemies[1].status.weak == 0
		and rules.view(group).enemies[0].intent.amount == 3)
	_check("Verdigris Oil applies delayed damage to its own target and replays the mixed belt",
		rules.dispatch(group, {"type": "potion", "slot": 2, "target": 1}).ok
		and group.enemies[1].status.poison == 6 and group.enemies[1].hp == 23
		and rules.dispatch(group, end).ok and group.player.hp == 61 and group.enemies[0].status.weak == 1
		and group.enemies[1].hp == 17 and group.enemies[1].status.poison == 5
		and rules.replay(group_options, group.commands) == group)

	var glaze_options := _options(["closeShutters"], "kiln_matron")
	glaze_options.potions = ["cinderSalts"]
	var glaze: Dictionary = rules.start(glaze_options)
	rules.dispatch(glaze, end)
	_check("Cinder Salts consumes one layer of Glaze and the preview reports absorption",
		rules.preview_potion(glaze, 0)[0].glazed == 5 and rules.preview_potion(glaze, 0)[0].amount == 2
		and glaze.enemies[0].glaze.layers == 3 and rules.dispatch(glaze, {"type": "potion", "slot": 0}).ok
		and glaze.enemies[0].glaze.layers == 2)
	var sentry := {"name": "Practice Sentry", "hp": 7, "moves": [{"kind": "block", "amount": 1}]}
	var sentry_rules := Rules.new({}, {"sentry": [sentry]})
	var lethal_options := _options(["bellHammer"], "sentry")
	lethal_options.merge({"potions": ["cinderSalts", "verdigrisOil"], "relics": ["wickCoil"]})
	var lethal := sentry_rules.start(lethal_options)
	_check("a lethal potion resolves death and Wick Coil, then settles victory without starting another turn",
		sentry_rules.dispatch(lethal, {"type": "potion", "slot": 0}).ok and lethal.result == "victory" and lethal.turn == 1
		and lethal.potions == [null, "verdigrisOil"] and lethal.relicUsed.wickCoil
		and not sentry_rules.dispatch(lethal, {"type": "potion", "slot": 1, "target": 0}).ok
		and sentry_rules.replay(lethal_options, lethal.commands) == lethal)

	var tonic_options := _options(["closeShutters", "closeShutters", "closeShutters", "closeShutters",
		"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"])
	tonic_options.merge({"openingHandSize": 9, "potions": ["glassrootTonic", "brassleafCordial", "wardglass"]})
	var tonic: Dictionary = rules.start(tonic_options)
	_check("Glassroot improves card Block without changing Wardglass's flat ten",
		rules.dispatch(tonic, {"type": "potion", "slot": 0}).ok and tonic.player.status.dexterity == 2
		and rules.dispatch(tonic, {"type": "potion", "slot": 2}).ok and tonic.player.block == 10
		and _play(rules, tonic, "closeShutters") and tonic.player.block == 18)
	_check("Brassleaf grants Strength then draws, and both buffs carry into the next turn",
		rules.dispatch(tonic, {"type": "potion", "slot": 1}).ok and tonic.piles.hand.size() == 10
		and tonic.events[-2].kind == "status" and tonic.events[-2].key == "strength"
		and tonic.events.back() == {"kind": "draw", "source": "brassleafCordial", "amount": 2}
		and rules.dispatch(tonic, end).ok and tonic.player.status.strength == 1 and tonic.player.status.dexterity == 2
		and rules.replay(tonic_options, tonic.commands) == tonic)

func _verify_tideglass_patrol(rules: RefCounted) -> void:
	var end := {"type": "end"}
	var options := _options(["closeShutters", "hookAndBrace", "breachPlate", "bellHammer", "hushCloth"],
		Campaign.TIDEGLASS_PATROL)
	options.merge({"potions": ["seambreakSolvent", "hushExtract"], "relics": ["fractureGauge"]})
	var intact: Dictionary = rules.start(options)
	var opening: Array = rules.view(intact).enemies
	_check("Patrol opens with a 6-point strike and a 7-point cross-ward",
		opening[0].name == "Tideglass Crawler" and opening[0].hp == 32 and opening[0].intent.amount == 6
		and opening[1].name == "Silt Lantern" and opening[1].hp == 24
		and opening[1].intent == {"kind": "ward_ally", "amount": 7, "recipient": "Tideglass Crawler"})
	_check("the Lantern wards after the Crawler attacks, charging its next Undertow",
		_play(rules, intact, "closeShutters") and rules.dispatch(intact, end).ok and intact.player.hp == 64
		and intact.enemies[0].block == 7 and intact.enemies[1].block == 0
		and rules.view(intact).enemies[0].intent == {"kind": "undertow", "amount": 11, "limit": 5, "bonus": 5, "base_damage": 6}
		and intact.events.any(func(event): return event.kind == "ward_link" and event.recipient == "Tideglass Crawler"))
	var pressured := intact.duplicate(true)
	_check("partial Block removal lowers Undertow without interrupting the strike",
		_play(rules, pressured, "hookAndBrace") and pressured.enemies[0].block == 3 and pressured.enemies[0].hp == 32
		and rules.view(pressured).enemies[0].intent.amount == 9 and rules.view(pressured).enemies[0].intent.bonus == 3
		and rules.dispatch(pressured, end).ok and pressured.player.hp == 53 and pressured.enemies[0].block == 0
		and pressured.events.any(func(event): return event == {
			"kind": "undertow_strike", "actor": "Tideglass Crawler", "bonus": 3, "limit": 5})
		and rules.replay(options, pressured.commands) == pressured)
	_check("self-Block and a later Ward stack while Undertow stays capped",
		rules.dispatch(pressured, end).ok and pressured.turn == 4 and pressured.enemies[0].block == 12
		and rules.view(pressured).enemies[0].intent.amount == 11)
	var counter := intact.duplicate(true)
	_check("Breach Plate removes the whole ward and activates Fracture Gauge but leaves a 6-point Undertow",
		_play(Rules.new(Content.cards(Characters.STAR_BENDING_VERSION)), counter, "breachPlate") and counter.enemies[0].block == 0 and counter.relicUsed.fractureGauge
		and rules.view(counter).enemies[0].intent.amount == 6 and rules.view(counter).enemies[0].intent.kind == "undertow"
		and not counter.events.any(func(event): return event.kind == "guard_break"))
	_check("Solvent also removes the ward without spending the played-card relic",
		rules.dispatch(intact, {"type": "potion", "slot": 0, "target": 0}).ok and intact.enemies[0].block == 0
		and not intact.relicUsed.fractureGauge and rules.view(intact).enemies[0].intent.amount == 6
		and rules.replay(options, intact.commands) == intact)
	var oath_options := options.duplicate(true)
	oath_options.enemyAttackBonus = 1
	var oath: Dictionary = rules.start(oath_options)
	rules.dispatch(oath, end)
	_check("the attack oath and Weak scale the whole Undertow once",
		rules.view(oath).enemies[0].intent.amount == 12 and rules.view(oath).enemies[0].intent.base_damage == 7
		and rules.dispatch(oath, {"type": "potion", "slot": 1, "target": 0}).ok
		and rules.view(oath).enemies[0].intent.amount == 9 and rules.view(oath).enemies[0].intent.base_damage == 5
		and rules.dispatch(oath, end).ok and oath.player.hp == 41)
	var hammer := {"card": "bellHammer", "upgraded": true}
	var focus_options := _options([hammer, hammer, "copperSplinter", "markTheSeam"], Campaign.TIDEGLASS_PATROL)
	var focus: Dictionary = rules.start(focus_options)
	_check("defeating the Lantern denies the first ward, while the Crawler can still defend itself later",
		_play(rules, focus, "markTheSeam", 1) and _play(rules, focus, "bellHammer", 1)
		and _play(rules, focus, "bellHammer", 1) and focus.enemies[1].hp == 0 and rules.dispatch(focus, end).ok
		and rules.view(focus).enemies[0].intent.amount == 6 and rules.dispatch(focus, end).ok
		and rules.dispatch(focus, end).ok and focus.enemies[0].block == 6 and rules.view(focus).enemies[0].intent.amount == 11)
	var lone: Dictionary = rules.start(focus_options)
	_check("a surviving Lantern redirects Ward to itself when the Crawler falls before its turn",
		_play(rules, lone, "markTheSeam") and _play(rules, lone, "bellHammer") and _play(rules, lone, "bellHammer")
		and _play(rules, lone, "copperSplinter") and lone.enemies[0].hp == 0
		and not rules.view(lone).enemies[1].intent.has("recipient") and rules.dispatch(lone, end).ok
		and lone.enemies[1].block == 7 and lone.player.hp == 64 and rules.replay(focus_options, lone.commands) == lone)
	var invalid := Rules.new({}, {"broken": [{"name": "Bad current", "hp": 12,
		"moves": [{"kind": "undertow", "amount": 6, "limit": 5, "hits": 2}]}]})
	_check("Undertow definitions require a single hit", "Undertow" in invalid.validation_error)

func _verify_lockwarden(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, "tollTwice", "closeShutters", "bitterOil", "copperSplinter"], Campaign.LOCKWARDEN)
	var end := {"type": "end"}
	var fresh: Dictionary = rules.start(options)
	var opening: Dictionary = rules.view(fresh).enemies[0]
	_check("the Lockwarden opens with two seals and a 20-point Gatefall",
		opening.hp == 66 and opening.gate_seals == [48, 24] and opening.intent.kind == "gatefall"
		and opening.intent.damage_by_seals == [8, 14, 20] and opening.intent.amount == 20)
	_check("Gatefall resolves as one strike through player Block, then the Lockwarden guards",
		_play(rules, fresh, "closeShutters") and rules.dispatch(fresh, end).ok and fresh.player.hp == 50
		and fresh.events.any(func(event): return event.kind == "gatefall_strike" and event.seals == 2)
		and rules.view(fresh).enemies[0].intent == {"kind": "block", "amount": 10}
		and rules.dispatch(fresh, end).ok and fresh.enemies[0].block == 10
		and rules.view(fresh).enemies[0].intent == {"kind": "attack", "amount": 6, "hits": 2})
	var split: Dictionary = rules.start(options)
	_check("the second hit of Toll Twice breaks the upper seal exactly on 48 HP",
		_play(rules, split, "bellHammer") and split.enemies[0].hp == 56
		and rules.view(split).enemies[0].intent.amount == 20
		and _play(rules, split, "tollTwice") and split.enemies[0].hp == 48
		and rules.view(split).enemies[0].gate_seals == [24]
		and rules.view(split).enemies[0].intent.amount == 14
		and split.events[-3].kind == "damage" and split.events[-2].kind == "gate_seal_break"
		and split.events[-2].seals == [48])
	_check("a weakened Gatefall resolves at the forecast and its cycle replays exactly",
		rules.dispatch(split, end).ok and split.player.hp == 50
		and split.events.any(func(event): return event.kind == "gatefall_strike" and event.seals == 1)
		and rules.dispatch(split, end).ok and rules.dispatch(split, end).ok and split.player.hp == 38
		and rules.view(split).enemies[0].intent.amount == 14 and rules.replay(options, split.commands) == split)
	var shielded: Dictionary = rules.start(options.merged({"enemyStartBlock": 18}))
	_check("hits absorbed by enemy Block leave both seals intact",
		_play(rules, shielded, "bellHammer") and _play(rules, shielded, "tollTwice")
		and shielded.enemies[0].block == 0 and rules.view(shielded).enemies[0].intent.amount == 20
		and not shielded.events.any(func(event): return event.kind == "gate_seal_break"))
	var poisoned: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	_check("Poison that leaves 50 HP keeps both seals, with Weak and the oath applied once",
		_play(rules, poisoned, "bellHammer") and _play(rules, poisoned, "copperSplinter")
		and poisoned.enemies[0].hp == 53 and _play(rules, poisoned, "bitterOil")
		and poisoned.enemies[0].status.poison == 3 and rules.view(poisoned).enemies[0].intent.amount == 15)
	var oil := {"card": "bitterOil", "upgraded": true}
	var venom_options := _options([hammer, oil, "copperSplinter"], Campaign.LOCKWARDEN).merged({"enemyAttackBonus": 1})
	var venom: Dictionary = rules.start(venom_options)
	_check("a projected Poison break leaves the 3D seal intact until damage actually lands",
		_play(rules, venom, "bellHammer") and _play(rules, venom, "copperSplinter") and _play(rules, venom, "bitterOil")
		and venom.enemies[0].hp == 53 and rules.view(venom).enemies[0].gate_seals == [48, 24]
		and rules.view(venom).enemies[0].intent.gate_hp == 48 and rules.view(venom).enemies[0].intent.amount == 11
		and rules.dispatch(venom, end).ok and venom.player.hp == 53 and venom.enemies[0].hp == 48
		and rules.view(venom).enemies[0].gate_seals == [24] and rules.replay(venom_options, venom.commands) == venom)
	var heavy: Dictionary = rules.start(options)
	heavy.player.status.strength = 32
	_check("a single blow may break both seals together, leaving an 8-point Gatefall at 24 HP",
		_play(rules, heavy, "bellHammer") and heavy.enemies[0].hp == 24 and heavy.events[-2].seals == [48, 24]
		and rules.view(heavy).enemies[0].gate_seals.is_empty() and rules.view(heavy).enemies[0].intent.amount == 8
		and rules.dispatch(heavy, end).ok and heavy.player.hp == 56)
	var doomed: Dictionary = rules.start(options)
	doomed.enemies[0].hp = 2
	doomed.enemies[0].status.scorch = 2
	_check("lethal Scorch prevents Gatefall and wins the fight", rules.view(doomed).enemies[0].intent.gate_hp == 0
		and rules.dispatch(doomed, end).ok and doomed.result == "victory" and doomed.player.hp == 64
		and not doomed.events.any(func(event): return event.kind == "gatefall_strike"))
	var invalid := Rules.new({}, {"broken": [{"name": "Bad seals", "hp": 66, "gate_seals": [24, 48],
		"moves": [{"kind": "gatefall", "amount": 8, "per_seal": 6}]}]})
	_check("Gatefall rejects reversed seal thresholds", "Gatefall" in invalid.validation_error)

func _verify_slagwright(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, "tollTwice", "closeShutters", "copperSplinter", "markTheSeam"], Campaign.SLAGWRIGHT)
	var end := {"type": "end"}
	var shed: Dictionary = rules.start(options)
	var opening: Dictionary = rules.view(shed).enemies[0]
	_check("the Slagwright opens bare and telegraphs a three-layer Mantle with 6 Block",
		opening.hp == 72 and opening.mantle == 0
		and opening.intent == {"kind": "pour_mantle", "amount": 6, "mantle": 3})
	_check("Pour Mantle raises three layers and 6 Block, then the double hit follows",
		rules.dispatch(shed, end).ok and shed.player.hp == 64 and shed.enemies[0].mantle == 3
		and shed.enemies[0].block == 6 and rules.view(shed).enemies[0].intent == {"kind": "attack", "amount": 7, "hits": 2})
	var hits: Array = rules.preview(shed, shed.piles.hand.filter(func(card): return card.card == "tollTwice")[0], 0)
	_check("aiming Toll Twice forecasts two shed layers",
		hits.filter(func(hit): return hit.get("kind", "") == "mantle_shed").size() == 2)
	_check("each surviving hit sheds one layer and burns the player for 1 Scorch, even into Block",
		_play(rules, shed, "tollTwice") and shed.enemies[0].hp == 70 and shed.enemies[0].block == 0
		and shed.enemies[0].mantle == 1 and shed.player.status.scorch == 2
		and shed.events.filter(func(event): return event.kind == "mantle_shed").size() == 2
		and _play(rules, shed, "bellHammer") and shed.enemies[0].hp == 60 and shed.enemies[0].mantle == 0
		and shed.player.status.scorch == 3 and rules.view(shed).enemies[0].mantle == 0)
	_check("the bare Slagwright's Slag Cast falls to its 8-point base after Scorch ticks",
		rules.dispatch(shed, end).ok and shed.player.hp == 47 and shed.player.status.scorch == 2
		and rules.view(shed).enemies[0].intent.amount == 8 and rules.view(shed).enemies[0].intent.damage_by_mantle == [8]
		and rules.replay(options, shed.commands) == shed)
	var kept: Dictionary = rules.start(options)
	_check("an intact Mantle adds 4 per layer to Slag Cast",
		rules.dispatch(kept, end).ok and _play(rules, kept, "closeShutters") and rules.dispatch(kept, end).ok
		and kept.player.hp == 56 and rules.view(kept).enemies[0].intent.amount == 20
		and rules.view(kept).enemies[0].intent.damage_by_mantle == [8, 12, 16, 20])
	_check("one splinter cuts the Cast to 16, the Cast spends the Mantle, and Scorch ticks next turn",
		_play(rules, kept, "copperSplinter") and kept.player.status.scorch == 1
		and rules.view(kept).enemies[0].intent.amount == 16 and rules.dispatch(kept, end).ok
		and kept.player.hp == 39 and kept.enemies[0].mantle == 0
		and kept.events.any(func(event): return event.kind == "slag_cast_strike" and event.mantle == 2)
		and rules.view(kept).enemies[0].intent.kind == "pour_mantle" and rules.replay(options, kept.commands) == kept)
	var marked: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	_check("the attack oath adds once to every Slag Cast forecast",
		rules.dispatch(marked, end).ok and rules.dispatch(marked, end).ok
		and rules.view(marked).enemies[0].intent.amount == 21
		and rules.view(marked).enemies[0].intent.damage_by_mantle == [9, 13, 17, 21])
	var lethal: Dictionary = rules.start(options)
	lethal.enemies[0].mantle = 3
	lethal.enemies[0].hp = 5
	_check("a lethal hit sheds nothing and leaves the player unburned",
		_play(rules, lethal, "bellHammer") and lethal.result == "victory" and lethal.player.status.scorch == 0
		and not lethal.events.any(func(event): return event.kind == "mantle_shed"))
	var clapper: Dictionary = rules.start(_options(["forkedClapper", "closeShutters"], Campaign.SLAGWRIGHT))
	clapper.enemies[0].mantle = 3
	_check("four hits shed only the three available layers",
		_play(rules, clapper, "forkedClapper") and clapper.enemies[0].hp == 60 and clapper.enemies[0].mantle == 0
		and clapper.player.status.scorch == 3)
	var feeble: Dictionary = rules.start(_options(["tollTwice", "closeShutters"], Campaign.SLAGWRIGHT))
	feeble.enemies[0].mantle = 3
	feeble.player.status.strength = -4
	_check("a hit reduced to 0 damage sheds nothing",
		_play(rules, feeble, "tollTwice") and feeble.enemies[0].mantle == 3 and feeble.player.status.scorch == 0)
	var dot: Dictionary = rules.start(_options(["bitterOil", "closeShutters"], Campaign.SLAGWRIGHT))
	_check("Poison and Pour do not shed the Mantle",
		_play(rules, dot, "bitterOil") and rules.dispatch(dot, end).ok and dot.enemies[0].hp == 69
		and dot.enemies[0].mantle == 3 and dot.player.status.scorch == 0)
	var invalid := Rules.new({}, {"broken": [{"name": "Bad cast", "hp": 40,
		"moves": [{"kind": "slag_cast", "amount": 8, "per_mantle": 4}]}]})
	_check("Slag Cast requires a Pour Mantle move", "Slag Cast" in invalid.validation_error)

func _verify_casting_crew(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options(["closeShutters", "closeShutters", hammer, hammer, "markTheSeam"], Campaign.CASTING_CREW)
	var end := {"type": "end"}
	var charged: Dictionary = rules.start(options)
	var opening: Array = rules.view(charged).enemies
	_check("the Casting Crew telegraphs Hot Rivet and a supporting 4-point attack",
		opening[0].hp == 36 and opening[0].intent == {"kind": "hot_rivet", "amount": 8, "cap": 3, "scorch": 3}
		and opening[1].hp == 27 and opening[1].intent.amount == 4)
	_check("an unguarded Rivet applies three Scorch, ticks once and feeds both Draft guards",
		rules.dispatch(charged, end).ok and charged.player.hp == 49 and charged.player.status.scorch == 2
		and rules.view(charged).enemies[1].intent == {"kind": "draft_guard", "amount": 6, "cap": 2,
			"spent": 2, "recipients": [Campaign.SLAG_DRIVER_NAME, Campaign.DRAFT_SKIMMER_NAME]})
	var next: int = charged.events.size()
	var ready := charged.duplicate(true)
	_check("Draw Draft spends Scorch before the next tick and guards the crew after both regular moves",
		rules.dispatch(charged, end).ok and charged.player.hp == 43 and charged.player.status.scorch == 0
		and charged.enemies[0].block == 6 and charged.enemies[1].block == 6
		and charged.events[next + 1].kind == "draft_guard" and charged.events[next + 2].kind == "block"
		and rules.replay(options, charged.commands) == charged)
	var partial: Dictionary = rules.start(options)
	_check("partial Block applies Scorch only for uncovered HP and leaves one unit for Draft",
		_play(rules, partial, "closeShutters") and rules.view(partial).enemies[0].intent.scorch == 2
		and rules.dispatch(partial, end).ok and partial.player.hp == 56 and partial.player.status.scorch == 1
		and rules.view(partial).enemies[1].intent.amount == 3 and rules.dispatch(partial, end).ok
		and partial.enemies.all(func(enemy): return enemy.block == 3) and partial.player.status.scorch == 0)
	var guarded: Dictionary = rules.start(options)
	_check("fully blocking Rivet denies Scorch and leaves both Draft wards empty",
		_play(rules, guarded, "closeShutters") and _play(rules, guarded, "closeShutters")
		and rules.view(guarded).enemies[0].intent.scorch == 0 and rules.dispatch(guarded, end).ok
		and guarded.player.hp == 64 and rules.view(guarded).enemies[1].intent.amount == 0
		and rules.dispatch(guarded, end).ok and guarded.enemies.all(func(enemy): return enemy.block == 0))
	var relentless: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1, "potions": ["hushExtract"]}))
	_check("the attack oath and Weak modify damage before checking for Scorch through Block",
		rules.view(relentless).enemies[0].intent.amount == 9
		and rules.dispatch(relentless, {"type": "potion", "slot": 0, "target": 0}).ok
		and rules.view(relentless).enemies[0].intent.amount == 6 and _play(rules, relentless, "closeShutters")
		and rules.view(relentless).enemies[0].intent.scorch == 0 and rules.dispatch(relentless, end).ok
		and relentless.player.hp == 59 and relentless.player.status.scorch == 0)
	var no_skimmer: Dictionary = rules.start(options)
	_check("defeating the Skimmer prevents the guard without removing the Driver's Scorch",
		_play(rules, no_skimmer, "markTheSeam", 1) and _play(rules, no_skimmer, "bellHammer", 1)
		and _play(rules, no_skimmer, "bellHammer", 1) and no_skimmer.enemies[1].hp == 0
		and rules.dispatch(no_skimmer, end).ok and rules.dispatch(no_skimmer, end).ok
		and no_skimmer.player.status.scorch == 1 and no_skimmer.enemies[0].block == 0
		and not no_skimmer.events.any(func(event): return event.kind == "draft_guard"))
	var dying_driver := ready.duplicate(true)
	dying_driver.enemies[0].hp = 2
	dying_driver.enemies[0].status.poison = 2
	_check("a Driver set to fall from Poison drops out of the forecast and gets no Block",
		rules.view(dying_driver).enemies[1].intent.recipients == [Campaign.DRAFT_SKIMMER_NAME]
		and rules.dispatch(dying_driver, end).ok and dying_driver.enemies[0].hp == 0 and dying_driver.enemies[0].block == 0
		and dying_driver.enemies[1].block == 6)
	var capped := ready.duplicate(true)
	capped.player.status.scorch = 4
	_check("Draw Draft spends at most two Scorch and leaves the rest to tick",
		rules.view(capped).enemies[1].intent.spent == 2 and rules.dispatch(capped, end).ok
		and capped.player.hp == 41 and capped.player.status.scorch == 1)
	var lethal: Dictionary = rules.start(options.merged({"hp": 7}, true))
	_check("a lethal Rivet ends the fight before a burn or supporting attack",
		rules.dispatch(lethal, end).ok and lethal.result == "defeat" and lethal.player.status.scorch == 0
		and lethal.events.filter(func(event): return event.kind == "damage").size() == 1)
	var invalid := Rules.new({}, {"broken": [{"name": "Invalid draft", "hp": 12,
		"moves": [{"kind": "draft_guard", "amount": 3, "cap": 0}]}]})
	_check("zero-cap Draft Guard definitions fail validation", "draft_guard" in invalid.validation_error)

func _verify_knell_echoes(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, hammer, "closeShutters", "markTheSeam"], Campaign.KNELL_ECHOES)
	var end := {"type": "end"}
	var echoes: Dictionary = rules.start(options)
	var opening: Array = rules.view(echoes).enemies
	_check("Knell Echoes telegraphs a 7-damage toll and an Echo that copies it",
		opening[0].hp == 38 and opening[0].intent == {"kind": "attack", "amount": 7}
		and opening[1].hp == 24 and opening[1].intent == {"kind": "echo", "amount": 7, "source": 0,
			"echoing": true, "source_name": Campaign.ROPE_TOLLER_NAME, "fallback": 4})
	var next: int = echoes.events.size()
	_check("an unguarded turn takes the toll and its Echo, then replays exactly",
		rules.dispatch(echoes, end).ok and echoes.player.hp == 50
		and echoes.events.slice(next).any(func(event): return event.kind == "echo_strike" and event.echoing)
		and rules.replay(options, echoes.commands) == echoes)
	_check("the Echo copies one hit of a two-hit toll and falls back when the Toller gains Strength",
		rules.dispatch(echoes, end).ok and rules.view(echoes).enemies[1].intent.amount == 5
		and rules.view(echoes).enemies[0].intent.hits == 2 and rules.dispatch(echoes, end).ok
		and rules.view(echoes).enemies[0].intent.kind == "strength"
		and rules.view(echoes).enemies[1].intent.amount == 4 and not rules.view(echoes).enemies[1].intent.echoing)
	var silenced: Dictionary = rules.start(options)
	_check("defeating the Toller drops the Echo to its own 4 damage",
		_play(rules, silenced, "markTheSeam") and _play(rules, silenced, "bellHammer")
		and _play(rules, silenced, "bellHammer") and _play(rules, silenced, "bellHammer")
		and silenced.enemies[0].hp == 0 and rules.view(silenced).enemies[1].intent.amount == 4
		and rules.dispatch(silenced, end).ok and silenced.player.hp == 60)
	var weakened: Dictionary = rules.start(options.merged({"potions": ["hushExtract"]}))
	_check("Weak on the Shade reduces only the Echo, and Block covers both strikes",
		rules.dispatch(weakened, {"type": "potion", "slot": 0, "target": 1}).ok
		and rules.view(weakened).enemies[0].intent.amount == 7 and rules.view(weakened).enemies[1].intent.amount == 5
		and _play(rules, weakened, "closeShutters") and rules.dispatch(weakened, end).ok and weakened.player.hp == 58)
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	_check("the attack oath raises the toll once and the Echo copies it without doubling",
		rules.view(honed).enemies[0].intent.amount == 8 and rules.view(honed).enemies[1].intent.amount == 8
		and rules.view(honed).enemies[1].intent.fallback == 5 and rules.dispatch(honed, end).ok and honed.player.hp == 48)
	var strong: Dictionary = rules.start(options)
	strong.enemies[0].status.strength = 3
	_check("the Echo copies the Toller's Strength in the forecast and the strike",
		rules.view(strong).enemies[1].intent.amount == 10 and rules.dispatch(strong, end).ok and strong.player.hp == 44)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].hp = 2
	poisoned.enemies[0].status.poison = 2
	_check("a Toller set to fall from Poison leaves the Echo with nothing to copy",
		not rules.view(poisoned).enemies[1].intent.echoing and rules.view(poisoned).enemies[1].intent.amount == 4
		and rules.dispatch(poisoned, end).ok and poisoned.enemies[0].hp == 0 and poisoned.player.hp == 60)
	var lethal: Dictionary = rules.start(options.merged({"hp": 7}, true))
	_check("a lethal toll ends the fight before the Echo strikes",
		rules.dispatch(lethal, end).ok and lethal.result == "defeat"
		and not lethal.events.any(func(event): return event.kind == "echo_strike"))
	var invalid := Rules.new({}, {"broken": [{"name": "Lonely echo", "hp": 12,
		"moves": [{"kind": "echo", "amount": 4, "source": 0}]}]})
	_check("an Echo without an earlier enemy fails validation", "Echo" in invalid.validation_error)

func _verify_hush_abbess(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, hammer, "closeShutters", "markTheSeam"], Campaign.HUSH_ABBESS)
	var end := {"type": "end"}
	var abbess: Dictionary = rules.start(options)
	_check("the Hush Abbess opens with a 16-damage Requiem silenced by 12 damage",
		abbess.enemies[0].hp == 88 and rules.view(abbess).enemies[0].intent
			== {"kind": "requiem", "amount": 16, "silence": 12, "lost": 0, "silenced": false})
	_check("an unanswered Requiem strikes and replays exactly",
		rules.dispatch(abbess, end).ok and abbess.player.hp == 48
		and abbess.events.any(func(event): return event.kind == "requiem_strike")
		and rules.replay(options, abbess.commands) == abbess)
	var quiet: Dictionary = rules.start(options)
	_check("12 damage in one turn silences Requiem and the forecast tracks progress",
		_play(rules, quiet, "bellHammer") and rules.view(quiet).enemies[0].intent.lost == 10
		and not rules.view(quiet).enemies[0].intent.silenced and _play(rules, quiet, "bellHammer")
		and rules.view(quiet).enemies[0].intent.silenced and rules.dispatch(quiet, end).ok
		and quiet.player.hp == 64 and quiet.events.any(func(event): return event.kind == "requiem_silenced"))
	var guarded: Dictionary = rules.start(options)
	guarded.enemies[0].block = 15
	_check("damage absorbed by the Abbess's Block does not count toward silence",
		_play(rules, guarded, "bellHammer") and _play(rules, guarded, "bellHammer")
		and rules.view(guarded).enemies[0].intent.lost == 5 and not rules.view(guarded).enemies[0].intent.silenced
		and _play(rules, guarded, "bellHammer") and rules.view(guarded).enemies[0].intent.silenced)
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1, "potions": ["hushExtract"]}))
	_check("the attack oath and Weak modify Requiem damage",
		rules.view(honed).enemies[0].intent.amount == 17
		and rules.dispatch(honed, {"type": "potion", "slot": 0, "target": 0}).ok
		and rules.view(honed).enemies[0].intent.amount == 12 and rules.dispatch(honed, end).ok and honed.player.hp == 52)
	var later: Dictionary = rules.start(options)
	_check("the count resets each turn and the second Requiem needs 15",
		_play(rules, later, "bellHammer") and rules.dispatch(later, end).ok and rules.dispatch(later, end).ok
		and rules.dispatch(later, end).ok and later.enemies[0].hp < 88
		and rules.view(later).enemies[0].intent.kind == "requiem" and rules.view(later).enemies[0].intent.lost == 0
		and rules.view(later).enemies[0].intent.silence == 15 and rules.view(later).enemies[0].intent.amount == 20)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 20
	_check("Poison ticking in the enemy phase does not silence Requiem",
		rules.dispatch(poisoned, end).ok and poisoned.enemies[0].hp == 68 and poisoned.player.hp == 48)
	var invalid := Rules.new({}, {"broken": [{"name": "Loud abbess", "hp": 12,
		"moves": [{"kind": "requiem", "amount": 4, "silence": 0}]}]})
	_check("Requiem without a silence threshold fails validation", "Requiem" in invalid.validation_error)

func _verify_brine_leeches(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, hammer, "closeShutters", "markTheSeam"], Campaign.BRINE_LEECHES)
	var end := {"type": "end"}
	var full: Dictionary = rules.start(options)
	_check("Brine Leeches open with a 6-damage Leech that cannot heal at full HP",
		rules.view(full).enemies[0].intent == {"kind": "leech", "amount": 6, "heal": 0}
		and rules.view(full).enemies[1].intent.kind == "vulnerable")
	var hurt: Dictionary = rules.start(options)
	_check("an unblocked Leech heals by the HP it takes and replays exactly",
		_play(rules, hurt, "bellHammer") and hurt.enemies[0].hp == 20 and rules.view(hurt).enemies[0].intent.heal == 6
		and rules.dispatch(hurt, end).ok and hurt.player.hp == 58 and hurt.enemies[0].hp == 26
		and hurt.events.any(func(event): return event.kind == "leech_heal" and event.amount == 6)
		and rules.replay(options, hurt.commands) == hurt)
	var shut: Dictionary = rules.start(options)
	_check("Block that stops the Leech also stops its healing",
		_play(rules, shut, "bellHammer") and _play(rules, shut, "closeShutters")
		and rules.view(shut).enemies[0].intent.heal == 0 and rules.dispatch(shut, end).ok
		and shut.player.hp == 64 and shut.enemies[0].hp == 20)
	var partial: Dictionary = rules.start(options)
	partial.enemies[0].hp = 20
	partial.player.block = 4
	_check("partial Block lowers the forecast heal",
		rules.view(partial).enemies[0].intent.heal == 2 and rules.dispatch(partial, end).ok and partial.enemies[0].hp == 22)
	var capped: Dictionary = rules.start(options)
	capped.enemies[0].hp = 28
	_check("healing stops at maximum HP",
		rules.view(capped).enemies[0].intent.heal == 2 and rules.dispatch(capped, end).ok and capped.enemies[0].hp == 30)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].hp = 20
	poisoned.enemies[0].status.poison = 3
	_check("the forecast heal accounts for Poison before the strike",
		rules.view(poisoned).enemies[0].intent.heal == 6 and rules.dispatch(poisoned, end).ok and poisoned.enemies[0].hp == 23)
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	honed.enemies[0].hp = 10
	honed.player.status.vulnerable = 2
	_check("the attack oath and Vulnerable raise both damage and heal",
		rules.view(honed).enemies[0].intent.amount == 10 and rules.view(honed).enemies[0].intent.heal == 10
		and rules.dispatch(honed, end).ok and honed.enemies[0].hp == 20)
	var dying: Dictionary = rules.start(options)
	dying.enemies[0].hp = 4
	dying.enemies[0].status.poison = 5
	_check("a Leech that Poison will kill before it acts forecasts no heal",
		rules.view(dying).enemies[0].intent.heal == 0 and rules.dispatch(dying, end).ok
		and dying.enemies[0].hp == 0 and dying.player.hp == 64)
	var lethal: Dictionary = rules.start(options.merged({"hp": 5}, true))
	lethal.enemies[0].hp = 20
	_check("a lethal Leech forecasts and grants no heal",
		rules.view(lethal).enemies[0].intent.heal == 0 and rules.dispatch(lethal, end).ok
		and lethal.result == "defeat" and not lethal.events.any(func(event): return event.kind == "leech_heal"))

func _verify_kiln_sappers(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, hammer, "closeShutters", "markTheSeam"], Campaign.KILN_SAPPERS)
	var end := {"type": "end"}
	var lit: Dictionary = rules.start(options)
	_check("the Slag Bomb opens with a two-turn fuse and a 14-damage blast",
		rules.view(lit).enemies[1].intent == {"kind": "fuse", "amount": 2, "blast": 14}
		and rules.view(lit).enemies[0].intent.kind == "attack")
	var ignored: Dictionary = rules.start(options)
	for _turn in range(2):
		rules.dispatch(ignored, end)
	_check("the fuse counts down and the third turn forecasts the detonation",
		rules.view(ignored).enemies[1].intent == {"kind": "detonate", "amount": 14}
		and ignored.events.filter(func(event): return event.kind == "fuse").size() == 2)
	var hp_before: int = ignored.player.hp
	_check("the detonation deals its damage, destroys the bomb and replays exactly",
		rules.dispatch(ignored, end).ok and ignored.enemies[1].hp == 0
		and hp_before - ignored.player.hp == 14 + 8 and ignored.result == null
		and ignored.events.any(func(event): return event.kind == "death" and event.actor == Campaign.SLAG_BOMB_NAME)
		and rules.replay(options, ignored.commands) == ignored)
	var shielded: Dictionary = rules.start(options)
	for _turn in range(2):
		rules.dispatch(shielded, end)
	shielded.player.block = 30
	shielded.player.status.vulnerable = 0
	var blocked_before: int = shielded.player.hp
	_check("Block absorbs the blast",
		rules.dispatch(shielded, end).ok and shielded.player.hp == blocked_before and shielded.enemies[1].hp == 0)
	var defused: Dictionary = rules.start(options)
	defused.enemies[1].hp = 10
	_check("killing the bomb before it detonates prevents the blast",
		_play(rules, defused, "bellHammer", 1) and defused.enemies[1].hp == 0
		and rules.view(defused).enemies[1].intent == null)
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	honed.enemies[1].status.strength = 2
	_check("the attack oath and the bomb's Strength raise the forecast blast",
		rules.view(honed).enemies[1].intent.blast == 17)
	var last: Dictionary = rules.start(options)
	last.enemies[0].hp = 0
	for _turn in range(2):
		rules.dispatch(last, end)
	_check("a detonation that destroys the last enemy ends the fight in victory",
		rules.dispatch(last, end).ok and last.result == "victory" and last.player.hp > 0)
	var lethal: Dictionary = rules.start(options.merged({"hp": 14}, true))
	lethal.enemies[0].hp = 0
	for _turn in range(2):
		rules.dispatch(lethal, end)
	_check("a lethal blast is a defeat",
		lethal.player.hp == 14 and rules.dispatch(lethal, end).ok and lethal.result == "defeat")
	var invalid := Rules.new({}, {"broken": [{"name": "Dud", "hp": 12, "moves": [{"kind": "fuse", "amount": 2}]}]})
	_check("a fuse without blast damage fails validation", "Fuse" in invalid.validation_error)

func _verify_vesper_thieves(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, "closeShutters", "closeShutters", "markTheSeam"], Campaign.VESPER_THIEVES)
	var end := {"type": "end"}
	var open: Dictionary = rules.start(options)
	_check("the Candle Pilferer opens by forecasting no Block to take",
		rules.view(open).enemies[0].intent == {"kind": "pilfer", "amount": 7, "taken": 0}
		and rules.view(open).enemies[1].intent.amount == 8)
	var guarded: Dictionary = rules.start(options)
	_check("Pilfer takes the player's Block before the Brute strikes and replays exactly",
		_play(rules, guarded, "closeShutters") and _play(rules, guarded, "closeShutters")
		and rules.view(guarded).enemies[0].intent.taken == 7 and rules.dispatch(guarded, end).ok
		and guarded.player.hp == 64 - 3 and guarded.enemies[0].block == 7
		and guarded.events.any(func(event): return event.kind == "pilfer" and event.amount == 7)
		and rules.replay(options, guarded.commands) == guarded)
	var thin: Dictionary = rules.start(options)
	thin.player.block = 5
	_check("Pilfer takes only the Block there is",
		rules.view(thin).enemies[0].intent.taken == 5 and rules.dispatch(thin, end).ok
		and thin.enemies[0].block == 5 and thin.player.hp == 56)
	var gone: Dictionary = rules.start(options)
	gone.player.block = 12
	gone.enemies[0].hp = 10
	_check("defeating the Pilferer keeps your Block for the Brute",
		_play(rules, gone, "bellHammer") and gone.enemies[0].hp == 0 and rules.dispatch(gone, end).ok
		and gone.player.hp == 64 and gone.player.block == 0)
	var poisoned: Dictionary = rules.start(options)
	poisoned.player.block = 12
	poisoned.enemies[0].hp = 3
	poisoned.enemies[0].status.poison = 3
	_check("a Pilferer that Poison kills first forecasts and takes nothing",
		rules.view(poisoned).enemies[0].intent.taken == 0 and rules.dispatch(poisoned, end).ok
		and poisoned.player.hp == 64)
	var weak: Dictionary = rules.start(options)
	weak.player.block = 12
	weak.enemies[0].status.weak = 2
	_check("Weak does not reduce Pilfer",
		rules.view(weak).enemies[0].intent.taken == 7 and rules.dispatch(weak, end).ok and weak.player.hp == 61)
	var later: Dictionary = rules.start(options)
	rules.dispatch(later, end)
	var hp_before: int = later.player.hp
	later.player.block = 4
	_check("the Pilferer's own attack turn leaves Block alone",
		rules.view(later).enemies[0].intent.kind == "attack" and rules.dispatch(later, end).ok
		and later.player.hp == hp_before - 1 and later.enemies[0].block == 0)

func _verify_belfry_watchman(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "closeShutters"], Campaign.BELFRY_WATCHMAN)
	var open: Dictionary = rules.start(options)
	_check("the Belfry Watchman shows Vigil 2", rules.view(open).enemies[0].vigil == 2)
	var idle: Dictionary = rules.start(options)
	idle.energy = 3
	rules._keep_vigils(idle)
	_check("ending a turn with 3 Energy unspent gives it 6 Strength",
		idle.enemies[0].status.strength == 6 and idle.events.any(func(event): return event.kind == "vigil" and event.energy == 3))
	var spent: Dictionary = rules.start(options)
	spent.energy = 0
	rules._keep_vigils(spent)
	_check("ending a turn with no Energy left gives it none", spent.enemies[0].status.strength == 0)
	var fallen: Dictionary = rules.start(options)
	fallen.enemies[0].hp = 0
	rules._keep_vigils(fallen)
	_check("a fallen Watchman gains no Strength", fallen.enemies[0].status.strength == 0)
	var ended: Dictionary = rules.start(options)
	var energy_left: int = ended.energy
	_check("ending the turn through the rules applies the Vigil",
		rules.dispatch(ended, {"type": "end"}).ok)
	_check("its Strength matches the Energy that was left", ended.enemies[0].status.strength == energy_left * 2)
	var invalid := Rules.new({}, {"broken": [{"name": "Glass", "hp": 12, "vigil": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a zero vigil fails validation", "vigil" in invalid.validation_error)

func _verify_kiln_colossus(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "closeShutters"], Campaign.KILN_COLOSSUS)
	var open: Dictionary = rules.start(options)
	var shown: Dictionary = rules.view(open).enemies[0]
	_check("the Kiln Colossus shows an unspent molten core of 12 Block and 2 Strength",
		shown.molten == 12 and shown.molten_strength == 2 and not shown.molten_spent)
	var state: Dictionary = rules.start(options)
	var colossus: Dictionary = state.enemies[0]
	rules._damage(state, colossus, 35, 0, false, state.player.name)
	_check("damage leaving it above half does not crack the core", not colossus.molten_spent and colossus.block == 0)
	rules._damage(state, colossus, 2, 0, false, state.player.name)
	_check("reaching half HP gives 12 Block and 2 Strength once",
		colossus.molten_spent and colossus.block == 12 and colossus.status.strength == 2
		and state.events.any(func(event): return event.kind == "molten"))
	colossus.block = 0
	rules._damage(state, colossus, 10, 0, false, state.player.name)
	_check("the core cracks only once", colossus.block == 0 and colossus.status.strength == 2)
	var killed: Dictionary = rules.start(options)
	rules._damage(killed, killed.enemies[0], 200, 0, false, killed.player.name)
	_check("a killing blow does not crack the core", not killed.enemies[0].molten_spent)
	var invalid := Rules.new({}, {"broken": [{"name": "Glass", "hp": 12, "molten": 0, "molten_strength": 1, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a zero molten core fails validation", "molten core" in invalid.validation_error)

func _verify_drowned_anchorite(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "closeShutters"], Campaign.DROWNED_ANCHORITE)
	var open: Dictionary = rules.start(options)
	_check("the Drowned Anchorite shows Moorings 18 with 18 left",
		rules.view(open).enemies[0].moorings == 18 and rules.view(open).enemies[0].moored_taken == 0)
	var state: Dictionary = rules.start(options)
	var anchorite: Dictionary = state.enemies[0]
	var full: int = anchorite.hp
	rules._damage(state, anchorite, 15, 0, false, state.player.name)
	_check("a hit under the limit lands in full", anchorite.hp == full - 15)
	rules._damage(state, anchorite, 10, 0, false, state.player.name)
	_check("the next hit stops at the limit of 18 and logs the rest held back",
		anchorite.hp == full - 18 and state.events.any(func(event): return event.kind == "moored" and event.amount == 7))
	rules._damage(state, anchorite, 6, 0, true, "")
	_check("Poison past the limit is held back too", anchorite.hp == full - 18)
	rules._start_player(state)
	rules._damage(state, anchorite, 5, 0, false, state.player.name)
	_check("the limit resets at the start of the player's turn", anchorite.hp == full - 23)
	var invalid := Rules.new({}, {"broken": [{"name": "Glass", "hp": 12, "moorings": 2, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("Moorings under 4 fail validation", "Moorings" in invalid.validation_error)

func _verify_silent_verger(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "closeShutters"], Campaign.SILENT_VERGER)
	var open: Dictionary = rules.start(options)
	_check("the Silent Verger shows Censer 3", rules.view(open).enemies[0].censer == 3)
	var skill: Dictionary = rules.start(options)
	_check("a Skill gives the Verger 3 Block",
		_play(rules, skill, "closeShutters", 0) and skill.enemies[0].block == 3
		and skill.events.any(func(event): return event.kind == "censer" and event.amount == 3))
	_check("a second Skill gives 3 more", _play(rules, skill, "closeShutters", 0) and skill.enemies[0].block == 6)
	var attack: Dictionary = rules.start(options)
	_check("an Attack gives the Verger no Block",
		_play(rules, attack, "copperSplinter", 0) and attack.enemies[0].block == 0
		and not attack.events.any(func(event): return event.kind == "censer"))
	var fallen: Dictionary = rules.start(options)
	fallen.enemies[0].hp = 0
	rules._swing_censers(fallen)
	_check("a fallen Verger gains no Block", fallen.enemies[0].block == 0)
	var invalid := Rules.new({}, {"broken": [{"name": "Glass", "hp": 12, "censer": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a zero censer fails validation", "censer" in invalid.validation_error)

func _verify_reflux_smelter(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.REFLUX_SMELTER)
	var open: Dictionary = rules.start(options)
	_check("the Reflux Smelter shows Reflux 2", rules.view(open).enemies[0].reflux == 2)
	var rules_state: Dictionary = rules.start(options)
	rules._give_status(rules_state, rules_state.enemies[0], "vulnerable", 3)
	_check("a debuff of 3 on the Smelter returns 2 of the same to the player",
		rules_state.enemies[0].status.vulnerable == 3 and rules_state.player.status.vulnerable == 2
		and rules_state.events.any(func(event): return event.kind == "reflux" and event.amount == 2))
	rules._give_status(rules_state, rules_state.enemies[0], "poison", 1)
	_check("a debuff of 1 returns only 1", rules_state.player.status.poison == 1)
	rules._give_status(rules_state, rules_state.enemies[0], "strength", 2)
	_check("buffs are not returned", rules_state.player.status.strength == 0)
	var mark: Dictionary = rules.start(options)
	_check("a card that applies Vulnerable to the Smelter returns it",
		_play(rules, mark, "markTheSeam", 0) and mark.enemies[0].status.vulnerable > 0 and mark.player.status.vulnerable > 0)
	var invalid := Rules.new({}, {"broken": [{"name": "Glass", "hp": 12, "reflux": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a Reflux of zero fails validation", "Reflux" in invalid.validation_error)

func _verify_barnacle_hulk(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.BARNACLE_HULK)
	var open: Dictionary = rules.start(options)
	_check("the Barnacle Hulk shows Accrete 2 under 5 damage",
		rules.view(open).enemies[0].accrete == 2 and rules.view(open).enemies[0].accrete_under == 5)
	var weak: Dictionary = rules.start(options)
	weak.player.status.weak = 2
	var light := _attack_card_damage(rules, weak)
	_check("a hit under 5 damage leaves it 2 Block after landing",
		light < 5 and _play(rules, weak, "copperSplinter", 0) and weak.enemies[0].hp == 72 - light and weak.enemies[0].block == 2
		and weak.events.any(func(event): return event.kind == "accrete"))
	var heavy: Dictionary = rules.start(options)
	heavy.player.status.strength = 4
	_check("a hit of 5 or more leaves no Block",
		_play(rules, heavy, "copperSplinter", 0) and heavy.enemies[0].block == 0
		and not heavy.events.any(func(event): return event.kind == "accrete"))
	var lethal: Dictionary = rules.start(options)
	lethal.enemies[0].hp = 1
	lethal.player.status.weak = 2
	_check("a killing hit under the threshold leaves no Block",
		_play(rules, lethal, "copperSplinter", 0) and lethal.result == "victory"
		and not lethal.events.any(func(event): return event.kind == "accrete"))
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 3
	_check("Poison ticks do not accrete",
		rules.dispatch(poisoned, {"type": "end"}).ok and not poisoned.events.any(func(event): return event.kind == "accrete"))
	var invalid := Rules.new({}, {"broken": [{"name": "Crust", "hp": 12, "accrete": 2, "accrete_under": 1, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("an Accrete threshold below 2 fails validation", "Accrete" in invalid.validation_error)

func _attack_card_damage(rules: RefCounted, state: Dictionary) -> int:
	var probe: Dictionary = state.duplicate(true)
	var before: int = probe.enemies[0].hp
	probe.enemies[0].erase("accrete")
	_play(rules, probe, "copperSplinter", 0)
	return before - probe.enemies[0].hp

func _verify_tower_clock(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.TOWER_CLOCK)
	var open: Dictionary = rules.start(options)
	_check("the Belfry Clock starts at hour 0 of 12 and shows 14 Midnight damage",
		rules.view(open).enemies[0].hour == 0 and rules.view(open).enemies[0].clock == 12 and rules.view(open).enemies[0].midnight == 14)
	_check("each card played advances the hour",
		_play(rules, open, "copperSplinter", 0) and open.enemies[0].hour == 1)
	open.enemies[0].hour = 11
	open.player.block = 5
	_check("the card that reaches 12 strikes Midnight at once through Block and resets the hour",
		_play(rules, open, "closeShutters", -1) and _check_midnight(open))
	var strong: Dictionary = rules.start(options)
	strong.enemies[0].status.strength = 2
	strong.enemies[0].hour = 11
	_check("Midnight uses the Clock's Strength and its forecast shows it",
		rules.view(strong).enemies[0].midnight == 16 and _play(rules, strong, "copperSplinter", 0) and strong.player.hp == 64 - 16)
	var lethal: Dictionary = rules.start(options)
	lethal.enemies[0].hour = 11
	lethal.player.hp = 7
	_check("a Midnight that kills the player ends the fight in defeat",
		_play(rules, lethal, "copperSplinter", 0) and lethal.result == "defeat")
	var invalid := Rules.new({}, {"broken": [{"name": "Tick", "hp": 12, "clock": 4, "midnight": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a clock without Midnight damage fails validation", "clock" in invalid.validation_error)

func _check_midnight(state: Dictionary) -> bool:
	var strikes: Array = state.events.filter(func(event): return event.kind == "midnight")
	var hits: Array = state.events.filter(func(event): return event.kind == "damage" and event.target == -1)
	return strikes.size() == 1 and state.enemies[0].hour == 0 and not hits.is_empty() \
		and hits.back().amount + hits.back().absorbed == 14 and hits.back().absorbed > 0

func _verify_bellows_twins(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.BELLOWS_TWINS)
	var open: Dictionary = rules.start(options)
	_check("both Bellows show Stoke 6 and start unstruck",
		rules.view(open).enemies.all(func(enemy): return enemy.stoke == 6 and not enemy.struck))
	open.enemies[0].hp = 30
	open.enemies[1].hp = 30
	_check("striking one Bellows marks it struck",
		_play(rules, open, "copperSplinter", 0) and rules.view(open).enemies[0].struck and not rules.view(open).enemies[1].struck)
	var struck_hp: int = open.enemies[0].hp
	_check("only the untouched Bellows stokes for 6 at the start of its turn",
		rules.dispatch(open, {"type": "end"}).ok and open.enemies[0].hp == struck_hp and open.enemies[1].hp == 36
		and open.events.filter(func(event): return event.kind == "stoke").size() == 1)
	_check("the struck mark clears on the next player turn", not rules.view(open).enemies[0].struck)
	var guarded: Dictionary = rules.start(options)
	guarded.enemies[1].hp = 30
	guarded.enemies[1].block = 20
	_check("damage fully absorbed by Block still prevents the Stoke",
		_play(rules, guarded, "copperSplinter", 1) and guarded.enemies[1].hp == 30
		and rules.dispatch(guarded, {"type": "end"}).ok and guarded.enemies[1].hp == 30)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].hp = 30
	poisoned.enemies[0].status.poison = 3
	_check("Poison ticking in the enemy phase does not stop the Stoke and the heal is capped at max HP",
		rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 30 - 3 + 6 and poisoned.enemies[1].hp == 38)
	var doomed: Dictionary = rules.start(options)
	doomed.enemies[0].hp = 3
	doomed.enemies[0].status.poison = 3
	_check("a Bellows killed by Poison does not Stoke back to life",
		rules.dispatch(doomed, {"type": "end"}).ok and doomed.enemies[0].hp == 0
		and not doomed.events.any(func(event): return event.kind == "stoke"))
	var invalid := Rules.new({}, {"broken": [{"name": "Puff", "hp": 12, "stoke": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a Stoke of zero fails validation", "Stoke" in invalid.validation_error)

func _verify_wreck_crew(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.WRECK_CREW)
	var open: Dictionary = rules.start(options)
	open.enemies[2].move = 2
	_check("a Muster with nobody fallen only gains Block and names no one",
		rules.view(open).enemies[2].intent.kind == "muster" and rules.view(open).enemies[2].intent.raises == "")
	open.enemies[1].hp = 1
	_check("the Muster intent names the crewman it will raise",
		_play(rules, open, "copperSplinter", 1) and open.enemies[1].hp == 0
		and rules.view(open).enemies[2].intent.raises == Campaign.DROWNED_BOSUN_NAME)
	open.enemies[1].status.vulnerable = 2
	_check("Muster raises the fallen crewman at full HP with no statuses, and the Captain gains Block",
		rules.dispatch(open, {"type": "end"}).ok and open.enemies[1].hp == 12 and open.enemies[1].status.vulnerable == 0
		and open.enemies[2].block == 5 and open.enemies[1].block == 0
		and open.events.any(func(event): return event.kind == "muster" and event.raised == Campaign.DROWNED_BOSUN_NAME))
	_check("a raised crewman keeps its place in its pattern", rules.view(open).enemies[1].intent.kind == "weak")
	var both: Dictionary = rules.start(options)
	both.enemies[2].move = 2
	both.enemies[0].hp = 1
	both.enemies[1].hp = 1
	_check("only the first fallen crewman rises",
		_play(rules, both, "copperSplinter", 0) and _play(rules, both, "copperSplinter", 1)
		and rules.dispatch(both, {"type": "end"}).ok and both.enemies[0].hp == 12 and both.enemies[1].hp == 0)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[2].move = 2
	poisoned.enemies[0].status.poison = 12
	_check("the forecast names a crewman that Poison will kill before the Muster",
		rules.view(poisoned).enemies[2].intent.raises == Campaign.DROWNED_DECKHAND_NAME
		and rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 12)
	var won: Dictionary = rules.start(options)
	won.enemies[2].hp = 1
	_check("defeating the Captain while crew stand does not end the fight",
		_play(rules, won, "copperSplinter", 2) and won.result == null)

func _verify_dirge_mourners(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.DIRGE_MOURNERS)
	var fresh: Dictionary = rules.start(options)
	_check("each Mourner shows Grief 2 and opens without Strength",
		rules.view(fresh).enemies.all(func(enemy): return enemy.grief == 2 and enemy.status.strength == 0)
		and rules.view(fresh).enemies[0].intent.amount == 6)
	var mourning: Dictionary = rules.start(options)
	mourning.enemies[0].hp = 1
	_check("killing a Mourner gives each survivor 2 Strength, shown in their intents",
		_play(rules, mourning, "copperSplinter", 0) and mourning.enemies[0].hp == 0
		and mourning.enemies[1].status.strength == 2 and mourning.enemies[2].status.strength == 2
		and rules.view(mourning).enemies[2].intent.amount == 5
		and mourning.events.filter(func(event): return event.kind == "grief").size() == 2)
	_check("the grieving Mourners strike harder",
		rules.dispatch(mourning, {"type": "end"}).ok and mourning.player.hp == 64 - 10)
	var twice: Dictionary = rules.start(options)
	twice.enemies[0].hp = 1
	twice.enemies[1].hp = 1
	_check("Grief stacks for each fallen Mourner",
		_play(rules, twice, "copperSplinter", 0) and _play(rules, twice, "copperSplinter", 1)
		and twice.enemies[2].status.strength == 4)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 18
	_check("the intent forecasts Grief from a Mourner that Poison will kill first",
		rules.view(poisoned).enemies[2].intent.amount == 5 and rules.view(poisoned).enemies[2].status.strength == 0)
	_check("a Mourner killed by Poison still grieves the others before they act",
		rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 0
		and poisoned.enemies[2].status.strength == 2 and poisoned.player.hp == 64 - 10)
	var invalid := Rules.new({}, {"broken": [{"name": "Weeper", "hp": 12, "grief": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a Grief of zero fails validation", "Grief" in invalid.validation_error)

func _verify_ember_husks(rules: RefCounted) -> void:
	var options := _options(["copperSplinter", "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.EMBER_HUSKS)
	var open: Dictionary = rules.start(options)
	open.enemies[0].hp = 1
	_check("killing a Husk bursts for 4 against the player",
		rules.view(open).enemies[0].burst == 4 and _play(rules, open, "copperSplinter", 0) and open.enemies[0].hp == 0
		and open.player.hp == 60 and open.events.any(func(event): return event.kind == "burst" and event.amount == 4))
	var guarded: Dictionary = rules.start(options)
	guarded.enemies[0].hp = 1
	_check("Block absorbs the burst",
		_play(rules, guarded, "closeShutters") and _play(rules, guarded, "copperSplinter", 0)
		and guarded.player.hp == 64 and guarded.player.block == 2)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 14
	_check("a Husk that Poison kills still bursts",
		rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 0 and poisoned.player.hp == 64 - 4 - 7)
	var mutual: Dictionary = rules.start(options)
	mutual.player.hp = 3
	mutual.enemies[0].hp = 1
	mutual.enemies[1].hp = 0
	mutual.enemies[2].hp = 0
	_check("a burst that kills the player is a defeat even when the last enemy falls",
		_play(rules, mutual, "copperSplinter", 0) and mutual.result == "defeat")
	_check("the Kiln Tender does not burst", not rules.view(rules.start(options)).enemies[2].has("burst"))
	var invalid := Rules.new({}, {"broken": [{"name": "Ash", "hp": 12, "burst": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a Burst of zero fails validation", "Burst" in invalid.validation_error)

func _verify_reef_shellbacks(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, "copperSplinter", "closeShutters", "closeShutters", "markTheSeam"], Campaign.REEF_SHELLBACKS)
	var capped: Dictionary = rules.start(options)
	_check("the Shellback shows Shell 5 and takes at most 5 from a heavy hit",
		rules.view(capped).enemies[0].shell == 5 and _play(rules, capped, "bellHammer", 0) and capped.enemies[0].hp == 25
		and capped.events.any(func(event): return event.kind == "damage" and event.get("shelled", 0) > 0)
		and rules.replay(options, capped.commands) == capped)
	var light: Dictionary = rules.start(options)
	_check("a hit at or under the Shell deals full damage",
		_play(rules, light, "copperSplinter", 0) and light.enemies[0].hp == 27)
	var guarded: Dictionary = rules.start(options)
	guarded.enemies[0].block = 4
	_check("Block absorbs the capped hit, not the full hit",
		_play(rules, guarded, "bellHammer", 0) and guarded.enemies[0].block == 0 and guarded.enemies[0].hp == 29)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 8
	_check("Poison bypasses the Shell",
		rules.dispatch(poisoned, {"type": "end"}).ok and poisoned.enemies[0].hp == 22)
	_check("the Reef Darter has no Shell", not rules.view(rules.start(options)).enemies[1].has("shell"))
	var invalid := Rules.new({}, {"broken": [{"name": "Husk", "hp": 12, "shell": 0, "moves": [{"kind": "attack", "amount": 3}]}]})
	_check("a Shell of zero fails validation", "Shell" in invalid.validation_error)

func _verify_lantern_wake(rules: RefCounted) -> void:
	var deck := ["markTheSeam", "markTheSeam", "markTheSeam", "markTheSeam", "markTheSeam",
		"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]
	var options := _options(deck, Campaign.LANTERN_WAKE)
	var end := {"type": "end"}
	var lulled: Dictionary = rules.start(options)
	_check("the Lull Lantern shows Lull 2 and the next hand has 3 cards",
		rules.view(lulled).enemies[0].intent == {"kind": "lull", "amount": 2}
		and rules.dispatch(lulled, end).ok and lulled.piles.hand.size() == 3 and lulled.player.hp == 64 - 11
		and lulled.events.any(func(event): return event.kind == "lulled" and event.amount == 2)
		and rules.replay(options, lulled.commands) == lulled)
	_check("Lull lasts one turn",
		rules.dispatch(lulled, end).ok and lulled.piles.hand.size() == 5)
	var silenced: Dictionary = rules.start(options)
	silenced.enemies[0].status.poison = 30
	_check("a Lantern that Poison kills first does not Lull",
		rules.dispatch(silenced, end).ok and silenced.enemies[0].hp == 0 and silenced.piles.hand.size() == 5)
	var deep: Dictionary = rules.start(options)
	deep.lull = 9
	_check("Lull always leaves at least one card to draw",
		rules.dispatch(deep, end).ok and deep.piles.hand.size() == 1)
	var invalid := Rules.new({}, {"broken": [{"name": "Wick", "hp": 12, "moves": [{"kind": "lull", "amount": 0}]}]})
	_check("a Lull of zero cards fails validation", "Lull" in invalid.validation_error)

func _verify_slag_hounds(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, hammer, "closeShutters", "closeShutters", "markTheSeam"], Campaign.SLAG_HOUNDS)
	var end := {"type": "end"}
	var full: Dictionary = rules.start(options)
	var opening: Array = rules.view(full).enemies.map(func(enemy): return enemy.intent)
	_check("each Hound bites for 4 plus 2 for each other living Hound",
		opening[0] == {"kind": "pack", "amount": 8, "step": 2, "pack": 2, "lone_amount": 4}
		and opening[1].kind == "block" and opening[2].amount == 8
		and rules.dispatch(full, end).ok and full.player.hp == 64 - 16 and rules.replay(options, full.commands) == full)
	var culled: Dictionary = rules.start(options)
	culled.enemies[0].hp = 1
	_check("killing a Hound shrinks the others' bites before they land",
		_play(rules, culled, "bellHammer", 0) and culled.enemies[0].hp == 0
		and rules.view(culled).enemies[2].intent.amount == 6 and rules.view(culled).enemies[2].intent.pack == 1
		and rules.dispatch(culled, end).ok and culled.player.hp == 64 - 6)
	var poisoned: Dictionary = rules.start(options)
	poisoned.enemies[0].status.poison = 17
	_check("a Hound that Poison kills first leaves the pack before later Hounds bite",
		rules.view(poisoned).enemies[2].intent.amount == 6 and rules.dispatch(poisoned, end).ok
		and poisoned.enemies[0].hp == 0 and poisoned.player.hp == 64 - 6)
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	honed.player.status.vulnerable = 2
	_check("the attack oath and Vulnerable raise a pack bite and its forecast",
		rules.view(honed).enemies[0].intent.amount == 13 and rules.dispatch(honed, end).ok and honed.player.hp == 64 - 26)
	var invalid := Rules.new({}, {"broken": [{"name": "Stray", "hp": 12, "moves": [{"kind": "pack", "amount": 3}]}]})
	_check("a Pack bite without a step fails validation", "Pack" in invalid.validation_error)

func _verify_mimic_pool(rules: RefCounted) -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var options := _options([hammer, "closeShutters", "closeShutters", "crownTheClapper", "markTheSeam"], Campaign.MIMIC_POOL)
	var end := {"type": "end"}
	var idle: Dictionary = rules.start(options)
	_check("the Brine Mimic opens copying nothing, so it threatens Weak",
		rules.view(idle).enemies[0].intent == {"kind": "weak", "amount": 1, "mimic": "", "mimic_attack": 8,
			"mimic_block": 8, "mimic_strength": 1, "mimic_weak": 1}
		and rules.dispatch(idle, end).ok and idle.player.status.weak > 0 and idle.player.hp == 64
		and rules.replay(options, idle.commands) == idle)
	var struck: Dictionary = rules.start(options)
	_check("an Attack played last makes the Mimic strike for 8",
		_play(rules, struck, "bellHammer") and rules.view(struck).enemies[0].intent.kind == "attack"
		and rules.view(struck).enemies[0].intent.amount == 8 and rules.dispatch(struck, end).ok
		and struck.player.hp == 64 - 8)
	var guarded: Dictionary = rules.start(options)
	_check("a Skill played last makes the Mimic gain 8 Block, even after an Attack",
		_play(rules, guarded, "bellHammer") and _play(rules, guarded, "closeShutters")
		and rules.view(guarded).enemies[0].intent.kind == "block" and rules.dispatch(guarded, end).ok
		and guarded.enemies[0].block == 8 and guarded.player.hp == 64)
	var empowered: Dictionary = rules.start(options)
	_check("a Power played last gives the Mimic 1 Strength",
		_play(rules, empowered, "crownTheClapper") and rules.view(empowered).enemies[0].intent.kind == "strength"
		and rules.dispatch(empowered, end).ok and empowered.enemies[0].status.strength == 1)
	var reset: Dictionary = rules.start(options)
	_check("the copied type resets each turn and the Mimic's next move is plain Block",
		_play(rules, reset, "bellHammer") and rules.dispatch(reset, end).ok
		and rules.view(reset).enemies[0].intent == {"kind": "block", "amount": 5})
	var honed: Dictionary = rules.start(options.merged({"enemyAttackBonus": 1}))
	honed.player.status.vulnerable = 2
	_check("the attack oath and Vulnerable raise the copied attack and its forecast",
		rules.view(honed).enemies[0].intent.mimic_attack == 13 and _play(rules, honed, "bellHammer")
		and rules.view(honed).enemies[0].intent.amount == 13)
	var moth: Dictionary = rules.start(_options(["mothGuard", "mothStitch", "mothGuard", "mothStitch", "mothGuard"]).merged(
		{"character": Characters.MOTHBINDER, "relics": ["spindleCharm"]}))
	_check("a successful Follow still triggers the Spindle Charm outside the Mimic Pool",
		_play(rules, moth, "mothGuard") and _play(rules, moth, "mothStitch") and moth.energy == 2)
	var omen: Dictionary = rules.start(_options(["starRise", "starRise", "starRise", "starRise", "starRise"], Campaign.MIMIC_POOL).merged(
		{"character": Characters.STARREADER, "relics": ["dawnCompass"]}))
	_check("setting an Omen in the Mimic Pool still triggers the Dawn Compass",
		_play(rules, omen, "starRise") and omen.energy == 3 and omen.mimicType == "attack")
	var invalid := Rules.new({}, {"broken": [{"name": "Blank", "hp": 12, "moves": [{"kind": "mimic", "amount": 0, "attack": 4}]}]})
	_check("a Mimic missing a shape fails validation", "Mimic" in invalid.validation_error)

func _initialize() -> void:
	var rules := Rules.new()
	_check("content definitions valid", rules.validation_error.is_empty())
	var definitions := Content.cards()
	var bell_cards := definitions.keys().filter(func(id):
		return not definitions[id].has("character") and not definitions[id].get("combat_only", false) and int(definitions[id].get("introduced_in", 0)) < Characters.BELL_TOWER_VERSION)
	_check("Bellkeeper starter deck and cards loaded", Content.starting_deck().size() == 10 and bell_cards.size() == 75)
	var bell_tower_cards := definitions.keys().filter(func(id):
		return int(definitions[id].get("introduced_in", 0)) == Characters.BELL_TOWER_VERSION)
	_check("the Bell's card pool is loaded", bell_tower_cards.size() == 32)
	_verify_duet(rules)
	_verify_sluiceheart(rules)
	_verify_glaze(rules)
	_verify_aftertone(rules)
	_verify_sounding(rules)
	_verify_spill(rules)
	_verify_verdict(rules)
	_verify_guild_relics(rules)
	_verify_curio_relics(rules)
	_verify_chandler_relics(rules)
	_verify_tinker_relics(rules)
	_verify_shipwright_relics(rules)
	_verify_harbor_relics(rules)
	_verify_lamplighter_relics(rules)
	_verify_surveyor_relics(rules)
	_verify_ferry_relics(rules)
	_verify_weir_relics(rules)
	_verify_watch_relics(rules)
	_verify_keeper_relics(rules)
	_verify_mill_relics(rules)
	_verify_brink_relics(rules)
	_verify_ward_relics(rules)
	_verify_rival_relics(rules)
	_verify_pocket_relics(rules)
	_verify_breakwater_relics(rules)
	_verify_abacus_relics(rules)
	_verify_bargain_relics(rules)
	_verify_vocation_relics(rules)
	_verify_wayfarer_relics(rules)
	_verify_distinct_relics()
	_verify_tinctures(rules)
	_verify_distillates(rules)
	_verify_elixirs(rules)
	_verify_reserve_draughts(rules)
	_verify_apothecary(rules)
	_verify_tideglass_patrol(rules)
	_verify_lockwarden(rules)
	_verify_casting_crew(rules)
	_verify_slagwright(rules)
	_verify_knell_echoes(rules)
	_verify_hush_abbess(rules)
	_verify_brine_leeches(rules)
	_verify_kiln_sappers(rules)
	_verify_vesper_thieves(rules)
	_verify_mimic_pool(rules)
	_verify_slag_hounds(rules)
	_verify_lantern_wake(rules)
	_verify_reef_shellbacks(rules)
	_verify_ember_husks(rules)
	_verify_dirge_mourners(rules)
	_verify_wreck_crew(rules)
	_verify_bellows_twins(rules)
	_verify_tower_clock(rules)
	_verify_barnacle_hulk(rules)
	_verify_reflux_smelter(rules)
	_verify_silent_verger(rules)
	_verify_drowned_anchorite(rules)
	_verify_kiln_colossus(rules)
	_verify_belfry_watchman(rules)

	var kiln_options := _options(["closeShutters"], "furnace_cantor")
	var kiln := rules.start(kiln_options)
	_play(rules, kiln, "closeShutters")
	_check("Furnace Cantor announces Scorch", rules.view(kiln).enemies[0].intent.kind == "sear")
	rules.dispatch(kiln, {"type": "end"})
	var kiln_intent: Dictionary = rules.view(kiln).enemies[0].intent
	_check("Scorch bypasses Block and loses a stack after burning",
		kiln.player.hp == 60 and kiln.player.status.scorch == 3 and kiln.player.block == 0
		and kiln_intent.amount == 8 and kiln_intent.hits == 2)
	rules.dispatch(kiln, {"type": "end"})
	_check("Scorch follows the next enemy hit and replays",
		kiln.player.hp == 41 and kiln.player.status.scorch == 2
		and rules.replay(kiln_options, kiln.commands) == kiln)
	var crown_options := _options(["bellHammer"], "hollow_crown")
	crown_options["enemyAttackBonus"] = 1
	var crown := rules.start(crown_options)
	_check("Hollow Crown announces a two-energy siphon", rules.view(crown).enemies[0].intent.amount == 2)
	rules.dispatch(crown, {"type": "end"})
	_check("Siphon applies to one turn and oath bonus is visible",
		crown.energy == 1 and rules.view(crown).enemies[0].intent.amount == 17)
	rules.dispatch(crown, {"type": "end"})
	_check("Oath damage matches intent and normal energy returns",
		crown.player.hp == 47 and crown.energy == 3 and rules.replay(crown_options, crown.commands) == crown)
	var reserve_options := _options(["bellHammer", "bellHammer", "bellHammer"], "hollow_crown")
	reserve_options["reserveSiphonEnergy"] = true
	var reserve := rules.start(reserve_options)
	_play(rules, reserve, "bellHammer")
	_play(rules, reserve, "bellHammer")
	var reserve_intent: Dictionary = rules.view(reserve).enemies[0].intent
	_check("one unused Energy forecasts two on the next turn", reserve.energy == 1
		and reserve_intent.amount == 2 and reserve_intent.reserve == 1 and reserve_intent.next_energy == 2)
	var spent := reserve.duplicate(true)
	_play(rules, spent, "bellHammer")
	_check("spending the last Energy updates the forecast", spent.energy == 0
		and rules.view(spent).enemies[0].intent.next_energy == 1)
	rules.dispatch(reserve, {"type": "end"})
	rules.dispatch(spent, {"type": "end"})
	_check("reservation shifts one Energy forward and records the actual drain", reserve.energy == 2
		and spent.energy == 1 and reserve.events[-2].kind == "siphon" and reserve.events[-2].amount == 1
		and spent.events[-2].kind == "siphon" and spent.events[-2].amount == 2)
	rules.dispatch(reserve, {"type": "end"})
	_check("reservation lasts one turn and both decisions replay", reserve.energy == 3
		and rules.replay(reserve_options, reserve.commands) == reserve
		and rules.replay(reserve_options, spent.commands) == spent)
	var excess := rules.start(reserve_options)
	rules.dispatch(excess, {"type": "end"})
	_check("reserving more than one Energy has no additional benefit", excess.energy == 2)
	var engine_options := _options(["closeShutters", "closeShutters", "bellHammer"], "still_engine")
	engine_options["enemyAttackBonus"] = 1
	var engine := rules.start(engine_options)
	var return_intent: Dictionary = rules.view(engine).enemies[0].intent
	_check("Return Stroke advertises oath-adjusted damage, Block threshold and recoil",
		return_intent.kind == "return_stroke" and return_intent.amount == 25 and return_intent.threshold == 12
		and return_intent.recoil == 14 and not return_intent.braced)
	_play(rules, engine, "closeShutters")
	var half_braced := engine.duplicate(true)
	rules.dispatch(half_braced, {"type": "end"})
	_check("insufficient Block absorbs part of Return Stroke normally", half_braced.player.hp == 45
		and half_braced.enemies[0].hp == 136 and half_braced.turn == 2)
	_play(rules, engine, "closeShutters")
	_check("the intent confirms exactly 12 Block changes the outcome", rules.view(engine).enemies[0].intent.braced)
	rules.dispatch(engine, {"type": "end"})
	_check("bracing turns an entire Return Stroke back on the Engine", engine.player.hp == 64
		and engine.enemies[0].hp == 122 and engine.events.any(func(event): return event.kind == "recoil")
		and rules.replay(engine_options, engine.commands) == engine)

	var boss_options := _options(["wedgeStrike", "bellHammer", "bitterOil", "closeShutters"], "carillon")
	var boss := rules.start(boss_options)
	_check("Carillon telegraphs its brace on turn one", rules.view(boss).enemies[0].intent.kind == "brace")
	rules.dispatch(boss, {"type": "end"})
	_check("brace creates 12 Block and telegraphs a double hit",
		boss.enemies[0].block == 12 and rules.view(boss).enemies[0].intent ==
		{"kind": "charged_attack", "amount": 13, "hits": 2})
	var intact: Dictionary = boss.duplicate(true)
	_play(rules, intact, "bellHammer")
	_check("partial damage leaves Double Toll active",
		intact.enemies[0].block == 5 and rules.view(intact).enemies[0].intent.kind == "charged_attack")
	_play(rules, intact, "closeShutters")
	rules.dispatch(intact, {"type": "end"})
	_check("intact guard resolves both hits after Block expires",
		intact.player.hp == 44 and intact.enemies[0].block == 0
		and rules.view(intact).enemies[0].intent.kind == "attack")
	_play(rules, boss, "wedgeStrike")
	_check("breaking guard absorbs 12, loses 1 HP, and rewrites intent",
		boss.enemies[0].hp == 107 and boss.enemies[0].block == 0
		and rules.view(boss).enemies[0].intent.kind == "recover"
		and boss.events.any(func(event): return event.kind == "guard_break"))
	rules.dispatch(boss, {"type": "end"})
	_check("interrupted boss loses its action and resumes the cycle",
		boss.player.hp == 64 and rules.view(boss).enemies[0].intent.kind == "attack"
		and boss.events.any(func(event): return event.kind == "recover"))
	_check("interrupted boss fight replays", rules.replay(boss_options, boss.commands) == boss)
	var poison_branch := rules.start(boss_options)
	rules.dispatch(poison_branch, {"type": "end"})
	_play(rules, poison_branch, "bitterOil")
	rules.dispatch(poison_branch, {"type": "end"})
	_check("Poison passes through Block and Weak reduces both charged hits",
		poison_branch.enemies[0].hp == 105 and poison_branch.player.hp == 46)
	var expiring := rules.start(boss_options)
	rules.dispatch(expiring, {"type": "end"})
	expiring.player.status.vulnerable = 1
	_check("Double Toll forecast accounts for Vulnerable expiring before the enemy moves",
		rules.view(expiring).enemies[0].intent.amount == 13)
	rules.dispatch(expiring, {"type": "end"})
	_check("expired Vulnerable leaves Double Toll damage unchanged", expiring.player.hp == 38)

	var relic_options := _options(["steadyRinging", "rivercoat", "bellHammer", "bellHammer",
		"closeShutters", "hookAndBrace", "hushCloth"])
	relic_options["relics"] = ["spareRatchet", "kettlePlate"]
	var relic_state := rules.start(relic_options)
	_check("Spare Ratchet draws a sixth opening card",
		relic_state.piles.hand.size() == 6 and relic_state.relicUsed.spareRatchet)
	var bell_v120 := Rules.new(Content.cards(Characters.BELL_FOUNDRY_VERSION - 1))
	var plate_state := bell_v120.start({"seed": 42, "encounter": "carillon",
		"deck": ["steadyRinging", "rivercoat"], "relics": ["kettlePlate"]})
	_play(bell_v120, plate_state, "steadyRinging")
	_check("Kettle Plate grants fixed Block after the first Power",
		plate_state.player.block == 8 and plate_state.piles.powers.size() == 1
		and plate_state.relicUsed.kettlePlate)
	_play(bell_v120, plate_state, "rivercoat")
	_check("Kettle Plate does not trigger on the second Power",
		plate_state.player.block == 15 and plate_state.piles.powers.size() == 2)

	var opening := rules.start(_options(Content.starting_deck(), "rookery"))
	var again := rules.start(_options(Content.starting_deck(), "rookery"))
	_check("seeded first draw", opening == again)
	_check("seed 42 matches JavaScript shuffle", opening["piles"]["hand"].map(func(item): return item["card"]) == [
		"bellHammer", "bellHammer", "tearTheClapper", "bellHammer", "closeShutters"] \
		and opening["rng"]["shuffle"] == 939572726)
	_check("opening resources and hand", opening["turn"] == 1 and opening["energy"] == 3 and opening["piles"]["hand"].size() == 5)
	_check("default combat has no items", rules.view(opening)["relics"].is_empty()
		and rules.view(opening)["potions"].is_empty())
	_check("draw stack distinct from hand", opening["piles"]["draw"].size() == 5)
	_check("rookery has two visible intents", rules.view(opening)["enemies"].size() == 2)

	var attack := rules.start(_options(["bellHammer"]))
	attack["enemies"][0]["block"] = 4
	attack["player"]["status"]["strength"] = 2
	attack["player"]["status"]["weak"] = 1
	attack["enemies"][0]["status"]["vulnerable"] = 1
	_check("modified attack accepted", _play(rules, attack, "bellHammer"))
	_check("strength weak vulnerable block arithmetic", attack["enemies"][0]["hp"] == 32 and attack["enemies"][0]["block"] == 0)
	_check("energy and discard after play", attack["energy"] == 2 and attack["piles"]["discard"].size() == 1)

	var recycle := rules.start(_options(["bellHammer"]))
	_check("play to discard", _play(rules, recycle, "bellHammer"))
	rules.dispatch(recycle, {"type": "end"})
	_check("draw into reshuffle", recycle["piles"]["hand"].size() == 1 and recycle["piles"]["hand"][0]["card"] == "bellHammer")
	_check("reset energy and advance turn", recycle["turn"] == 2 and recycle["energy"] == 3)

	var retain := rules.start(_options(["hushCloth"]))
	rules.dispatch(retain, {"type": "end"})
	_check("retain survives end turn", retain["piles"]["hand"].size() == 1 and retain["piles"]["hand"][0]["card"] == "hushCloth")
	var ethereal := rules.start(_options(["rustFlake"]))
	rules.dispatch(ethereal, {"type": "end"})
	_check("ethereal exhausts", ethereal["piles"]["exhaust"].size() == 1 and ethereal["piles"]["hand"].is_empty())

	var creation := rules.start(_options(["tearTheClapper"]))
	_check("card creates three temporary attacks", _play(rules, creation, "tearTheClapper") and creation["piles"]["hand"].size() == 3)
	_check("creation keeps unique ids", creation["nextUid"] == 5 and creation["piles"]["discard"].size() == 1)
	_check("card effect queue drains after play", creation["actionQueue"].is_empty() and not creation["resolving"])
	var power := rules.start(_options([{"card": "steadyRinging", "upgraded": true}, "closeShutters"]))
	_check("upgraded power name", rules.view(power)["hand"][0]["name"] == "Steady Ringing+")
	_check("upgraded power accepted", _play(rules, power, "steadyRinging"))
	_check("power permanent pile and dexterity", power["piles"]["powers"].size() == 1 and power["player"]["status"]["dexterity"] == 2)
	_check("dexterity raises block", _play(rules, power, "closeShutters") and power["player"]["block"] == 8)

	var poison := rules.start(_options(["bitterOil"]))
	poison["enemies"][0]["hp"] = 3
	poison["enemies"][0]["status"]["poison"] = 3
	rules.dispatch(poison, {"type": "end"})
	_check("poison bypasses block and kills before move", poison["result"] == "victory" and poison["player"]["hp"] == 64)
	_check("terminal action rejected", not rules.dispatch(poison, {"type": "end"})["ok"])
	_check("enemy move queue drains after end", poison["actionQueue"].is_empty() and not poison["resolving"])

	var custom_cards: Dictionary = Content.cards()
	custom_cards["ordered"] = {"name": "Ordered", "type": "attack", "cost": 0, "effects": [
		{"kind": "status", "target": "enemy", "status": "vulnerable", "amount": 1},
		{"kind": "attack", "amount": 7},
		{"kind": "selfLoss", "amount": 2}
	]}
	custom_cards["abort"] = {"name": "Abort", "type": "attack", "cost": 0, "effects": [
		{"kind": "selfLoss", "amount": 2}, {"kind": "attack", "amount": 40},
		{"kind": "energy", "amount": 5}
	]}
	var ordered_rules := Rules.new(custom_cards, Content.encounters())
	var ordered := ordered_rules.start(_options(["ordered"], "corroded", 42, 2))
	ordered["enemies"][0]["hp"] = 7
	_check("queued ordered effects accepted", _play(ordered_rules, ordered, "ordered"))
	var event_kinds: Array = ordered["events"].map(func(event): return event["kind"])
	_check("queued status precedes attack and self-loss", event_kinds == [
		"turn", "play", "status", "damage", "death", "damage", "death", "move"])
	_check("player defeat precedes simultaneous victory", ordered["result"] == "defeat"
		and ordered["enemies"][0]["hp"] == 0 and ordered["player"]["hp"] == 0)
	_check("ordered queue settles before dispatch returns", ordered["actionQueue"].is_empty()
		and not ordered["resolving"] and ordered["piles"]["discard"].size() == 1)
	var aborted := ordered_rules.start(_options(["abort"], "corroded", 42, 2))
	_check("lethal self-loss dispatch accepted", _play(ordered_rules, aborted, "abort"))
	_check("lethal self-loss skips later queued effects", aborted["enemies"][0]["hp"] == 38
		and aborted["energy"] == 3 and aborted["actionQueue"].is_empty()
		and aborted["piles"]["discard"].size() == 1)

	var enemy_order := rules.start(_options(["closeShutters"], "rookery"))
	rules.dispatch(enemy_order, {"type": "end"})
	var first_damage := -1
	var second_status := -1
	for index in range(enemy_order["events"].size()):
		var event: Dictionary = enemy_order["events"][index]
		if event["kind"] == "damage" and event["actor"] == "The Bellkeeper" and first_damage == -1:
			first_damage = index
		if event["kind"] == "status" and event["actor"] == "Lead Talon":
			second_status = index
	_check("enemy moves resolve left to right", first_damage >= 0 and second_status > first_damage)
	_check("enemy queue drains before next turn", enemy_order["turn"] == 2
		and enemy_order["actionQueue"].is_empty() and not enemy_order["resolving"])
	var blocked_command := rules.start(_options(["bellHammer"]))
	blocked_command["resolving"] = true
	_check("command refused during resolution", not rules.dispatch(blocked_command, {"type": "end"})["ok"]
		and blocked_command["commands"].is_empty())

	var item_options := _options(["bellHammer", "copperSplinter", "copperSplinter", "rustFlake"])
	item_options["relics"] = ["copperLatch"]
	item_options["potions"] = ["sparkVial", null]
	var item_state := rules.start(item_options)
	var item_view := rules.view(item_state)
	_check("item metadata visible with stable slots", item_view["relics"].size() == 1
		and item_view["relics"][0]["id"] == "copperLatch"
		and not item_view["relics"][0]["used"]
		and item_view["potions"][0]["id"] == "sparkVial"
		and item_view["potions"][1] == null)
	_check("non-exhausted play does not use relic", _play(rules, item_state, "bellHammer")
		and not item_state["relicUsed"]["copperLatch"] and item_state["energy"] == 2)
	_check("first exhausted play grants energy", _play(rules, item_state, "copperSplinter")
		and item_state["relicUsed"]["copperLatch"] and item_state["energy"] == 3)
	var move_index := -1
	var relic_index := -1
	var relic_energy_index := -1
	for index in range(item_state["events"].size()):
		var event: Dictionary = item_state["events"][index]
		if event["kind"] == "move" and event["to"] == "exhaust":
			move_index = index
		if event["kind"] == "relic" and event["id"] == "copperLatch":
			relic_index = index
		if event["kind"] == "energy" and event["source"] == "copperLatch":
			relic_energy_index = index
	_check("relic triggers after exhausted card moves", move_index >= 0
		and relic_index > move_index and relic_energy_index > relic_index)
	_check("relic queue drains before view", item_state["actionQueue"].is_empty()
		and not item_state["resolving"] and rules.view(item_state)["relics"][0]["used"])
	_check("second exhausted play gets no relic energy", _play(rules, item_state, "copperSplinter")
		and item_state["energy"] == 3
		and item_state["events"].filter(func(event): return event["kind"] == "relic").size() == 1)
	_check("relic state replays", rules.replay(item_options, item_state["commands"]) == item_state)

	var potion_options := _options(["bellHammer", "bellHammer", "bellHammer",
		"closeShutters", "closeShutters", "hushCloth"])
	potion_options["potions"] = ["sparkVial"]
	var potion_state := rules.start(potion_options)
	var potion_before: Dictionary = potion_state.duplicate(true)
	_check("invalid potion slot rejected", not rules.dispatch(potion_state, {"type": "potion", "slot": 1})["ok"]
		and not rules.dispatch(potion_state, {"type": "potion", "slot": -1})["ok"]
		and not rules.dispatch(potion_state, {"type": "potion", "slot": "0"})["ok"]
		and potion_state == potion_before)
	_check("potion command accepted", rules.dispatch(potion_state, {"type": "potion", "slot": 0})["ok"])
	_check("potion energy then draw", potion_state["energy"] == 5
		and potion_state["piles"]["hand"].size() == 6
		and potion_state["turn"] == 1)
	var potion_events: Array = potion_state["events"].slice(1).map(func(event): return event["kind"])
	_check("potion queue event order", potion_events == ["potion", "energy", "draw"]
		and potion_state["events"][-1]["amount"] == 1)
	_check("used potion slot remains empty", potion_state["potions"] == [null]
		and rules.view(potion_state)["potions"] == [null])
	var after_potion: Dictionary = potion_state.duplicate(true)
	_check("potion one use and no mutation on rejection",
		not rules.dispatch(potion_state, {"type": "potion", "slot": 0})["ok"]
		and potion_state == after_potion)
	_check("potion queue drains", potion_state["actionQueue"].is_empty() and not potion_state["resolving"])
	_check("potion use replays", rules.replay(potion_options, potion_state["commands"]) == potion_state)
	var new_potion_options := _options(["bellHammer"], "corroded", 42, 55)
	new_potion_options["maxHp"] = 64
	new_potion_options["potions"] = ["wardglass", "emberTonic"]
	var new_potions := rules.start(new_potion_options)
	_check("new targetless potion IDs validate", not new_potions.is_empty()
		and rules.view(new_potions)["potions"][0]["id"] == "wardglass"
		and rules.view(new_potions)["potions"][1]["id"] == "emberTonic")
	_check("Wardglass grants fixed Block", rules.dispatch(new_potions, {"type": "potion", "slot": 0})["ok"]
		and new_potions["player"]["block"] == 10
		and new_potions["potions"] == [null, "emberTonic"])
	var after_ward: Dictionary = new_potions.duplicate(true)
	_check("Wardglass slot cannot be reused", not rules.dispatch(new_potions, {
		"type": "potion", "slot": 0})["ok"] and new_potions == after_ward)
	_check("Ember Tonic heals eight", rules.dispatch(new_potions, {"type": "potion", "slot": 1})["ok"]
		and new_potions["player"]["hp"] == 63
		and new_potions["potions"] == [null, null])
	_check("new potion queues drain and replay", new_potions["actionQueue"].is_empty()
		and not new_potions["resolving"]
		and rules.replay(new_potion_options, new_potions["commands"]) == new_potions)
	var capped_options := _options(["bellHammer"], "corroded", 42, 60)
	capped_options["maxHp"] = 64
	capped_options["potions"] = ["emberTonic"]
	var capped := rules.start(capped_options)
	_check("Ember Tonic caps at max HP", rules.dispatch(capped, {"type": "potion", "slot": 0})["ok"]
		and capped["player"]["hp"] == 64 and capped["player"]["maxHp"] == 64)
	var bad_relic_options := _options(["bellHammer"])
	bad_relic_options["relics"] = ["fake"]
	var bad_potion_options := _options(["bellHammer"])
	bad_potion_options["potions"] = ["fake"]
	_check("unknown item IDs rejected by setup validation",
		"relic" in rules.setup_error(bad_relic_options)
		and "potion" in rules.setup_error(bad_potion_options))
	var duplicate_relic_options := _options(["bellHammer"])
	duplicate_relic_options["relics"] = ["copperLatch", "copperLatch"]
	_check("duplicate relic IDs rejected", "relic" in rules.setup_error(duplicate_relic_options))
	var invalid_potions: Dictionary = Content.potions()
	invalid_potions["sparkVial"]["effects"] = [{"kind": "unknown", "amount": 2}]
	var invalid_item_rules := Rules.new(Content.cards(), Content.encounters(),
		Content.relics(), invalid_potions)
	_check("invalid potion effect rejected", "potion" in invalid_item_rules.validation_error)
	var ethereal_relic_options := _options(["rustFlake"])
	ethereal_relic_options["relics"] = ["copperLatch"]
	var ethereal_relic := rules.start(ethereal_relic_options)
	rules.dispatch(ethereal_relic, {"type": "end"})
	_check("ethereal end turn is not a played exhaust", not ethereal_relic["relicUsed"]["copperLatch"])

	var illegal := rules.start(_options(["bellHammer", "rustFlake"]))
	var before: Dictionary = illegal.duplicate(true)
	var view: Dictionary = rules.view(illegal)
	view["hand"][0]["effects"][0]["amount"] = 999
	_check("invalid target rejected", not rules.dispatch(illegal, {"type": "play", "uid": view["hand"][0]["uid"], "target": 7})["ok"])
	_check("rejection and view cannot mutate simulation", illegal == before)

	var replay_options := _options(Content.starting_deck(), "rookery", 7)
	var timeline := rules.start(replay_options)
	for turn in range(8):
		if timeline["result"] != null:
			break
		var visible: Dictionary = rules.view(timeline)
		var candidate: Dictionary = {}
		for item in visible["hand"]:
			if not item.get("unplayable", false) and item["cost"] <= visible["energy"]:
				candidate = item
				break
		var command: Dictionary = {"type": "end"} if candidate.is_empty() else {
			"type": "play", "uid": candidate["uid"], "target": 0
		}
		if not rules.dispatch(timeline, command)["ok"]:
			break
	_check("accepted decisions replay exactly", rules.replay(replay_options, timeline["commands"]) == timeline)

	var encounter_ids := ["corroded", "rookery", "sexton"]
	var completed := 0
	var decisions := 0
	for seed in range(48):
		var options := _options(Content.starting_deck(), encounter_ids[seed % encounter_ids.size()], seed)
		var sample := rules.start(options)
		var invariant_ok := true
		for step in range(320):
			if sample["result"] != null:
				break
			var visible: Dictionary = rules.view(sample)
			var selected: Dictionary = {}
			var living_target := 0
			for index in range(visible["enemies"].size()):
				if visible["enemies"][index]["hp"] > 0:
					living_target = index
					break
			for card in visible["hand"]:
				if card.get("unplayable", false) or card["cost"] > visible["energy"]:
					continue
				selected = card
				if card["type"] == "attack":
					break
			var action: Dictionary = {"type": "end"} if selected.is_empty() else {
				"type": "play", "uid": selected["uid"], "target": living_target
			}
			if not rules.dispatch(sample, action)["ok"]:
				invariant_ok = false
				break
			var seen := {}
			var total := 0
			for pile in sample["piles"].values():
				for item in pile:
					seen[item["uid"]] = true
					total += 1
			if total != sample["nextUid"] - 1 or seen.size() != total \
					or sample["energy"] < 0 or sample["player"]["hp"] < 0 \
					or sample["piles"]["hand"].size() > 10 \
					or not sample["actionQueue"].is_empty() or sample["resolving"]:
				invariant_ok = false
				break
			decisions += 1
		_check("seed %d: resources and card identity" % seed, invariant_ok)
		_check("seed %d: deterministic replay" % seed, rules.replay(options, sample["commands"]) == sample)
		if sample["result"] != null:
			completed += 1
	_check("48 isolated seeded fights terminate", completed == 48)
	print("Seeded sample: ", completed, " fights, ", decisions, " accepted decisions")

	var bad := Rules.new({"bad": {"name": "Bad", "type": "skill", "cost": 1,
		"effects": [{"kind": "unknown", "amount": 1}]}}, Content.encounters())
	_check("invalid effect rejected at construction", not bad.validation_error.is_empty())

	print("Godot combat checks: ", checks, " total, ", failures, " failed")
	quit(1 if failures else 0)
