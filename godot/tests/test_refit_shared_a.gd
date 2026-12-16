extends SceneTree

# Checks the first half of the refit shared relics (version 138): Pressed Violet, Caught Breath, Tamping Rod,
# Riptide Charm and Balance Beam, each in a real fight, including when they must stay quiet and their limits.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Refit = preload("res://scripts/refit_relics.gd")

const DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]
const ATTACKER := 0 # Gutter Chime opens with an attack.
const BRACER := 1 # Lead Talon opens by gaining Strength.

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, enemy_hp := 200) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": DECK, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": Characters.BELLKEEPER})
	for enemy in state.enemies:
		enemy.hp = enemy_hp
		enemy.maxHp = enemy_hp
	state.energy = 20
	return state

# Replaces the hand with fresh copies of these cards and returns them.
func _hand(rules: Rules, state: Dictionary, cards: Array) -> Array:
	state.piles.hand = []
	for card in cards:
		state.piles.hand.append(rules._add_card(state, card))
	return state.piles.hand.duplicate()

func _play(rules: Rules, state: Dictionary, instance: Dictionary, target := ATTACKER) -> bool:
	var aim: Variant = target if rules._needs_target(rules._card_of(instance).effects, "") else null
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# The HP an enemy loses to one card.
func _dealt(rules: Rules, state: Dictionary, card: String, target := ATTACKER, extra := {}) -> int:
	var instance: Dictionary = rules._add_card(state, card)
	instance.merge(extra, true)
	state.piles.hand.append(instance)
	var before: int = state.enemies[target].hp
	_check(_play(rules, state, instance, target), "%s can be played" % card)
	return before - int(state.enemies[target].hp)

func _relic_events(state: Dictionary, id: String) -> int:
	return state.events.filter(func(event): return event.kind == "relic" and event.id == id).size()

func _uids(cards: Array) -> Array:
	return cards.map(func(instance): return instance.uid)

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	for id in ["pressedViolet", "caughtBreath", "tampingRod", "riptideCharm", "balanceBeam"]:
		_check(relics.has(id) and relics[id].trigger == "rule" and not relics[id].has("character"), id + " is a shared rule relic")
		_check(relics[id].rule in Refit.RULES and relics[id].rule in Rules.RULE_RELICS, id + " is a fight rule")
	_check(rules._intends_attack(_fight(rules, []), ATTACKER) and not rules._intends_attack(_fight(rules, []), BRACER),
		"the test fight opens with one attacker and one enemy that does not attack")

	_pressed_violet(rules)
	_caught_breath(rules)
	_tamping_rod(rules)
	_riptide(rules)
	_balance_beam(rules)
	_together(rules)

	print("test_refit_shared_a: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _pressed_violet(rules: Rules) -> void:
	# Ends turn 1 with 3 cards: all 3 stay, beside the new draw.
	var state := _fight(rules, ["pressedViolet"])
	var kept := _uids(_hand(rules, state, ["bellHammer", "closeShutters", "bellHammer"]))
	rules.dispatch(state, {"type": "end"})
	var now := _uids(state.piles.hand)
	_check(kept.all(func(uid): return uid in now), "Pressed Violet keeps a 3-card hand")
	_check(state.piles.hand.size() == 3 + Rules.TURN_DRAW, "Pressed Violet: kept cards sit beside a full draw")
	_check(state.relicUsed.pressedViolet and _relic_events(state, "pressedViolet") == 1, "Pressed Violet flashes and is spent")
	# Turn 2 ends with 8 cards: once per fight, so nothing stays.
	rules.dispatch(state, {"type": "end"})
	_check(state.piles.hand.size() == Rules.TURN_DRAW, "Pressed Violet keeps nothing the second time")
	_check(_relic_events(state, "pressedViolet") == 1, "Pressed Violet fires once per fight")

	# A 2-card hand is not enough and does not spend it; the next 3-card hand does.
	state = _fight(rules, ["pressedViolet"])
	var short := _uids(_hand(rules, state, ["bellHammer", "closeShutters"]))
	rules.dispatch(state, {"type": "end"})
	_check(not short.any(func(uid): return uid in _uids(state.piles.hand)), "Pressed Violet ignores a 2-card hand")
	_check(not state.relicUsed.pressedViolet and _relic_events(state, "pressedViolet") == 0, "Pressed Violet waits after a 2-card hand")
	kept = _uids(_hand(rules, state, ["bellHammer", "bellHammer", "bellHammer", "closeShutters"]))
	rules.dispatch(state, {"type": "end"})
	_check(kept.all(func(uid): return uid in _uids(state.piles.hand)), "Pressed Violet fires on the first turn with 3 or more cards")

	# Without the relic, the hand is discarded as usual.
	state = _fight(rules, [])
	kept = _uids(_hand(rules, state, ["bellHammer", "closeShutters", "bellHammer"]))
	rules.dispatch(state, {"type": "end"})
	_check(state.piles.hand.size() == Rules.TURN_DRAW, "without Pressed Violet the hand is discarded")

func _caught_breath(rules: Rules) -> void:
	# 4 cards in hand at the end of turn 1: 8 damage to each enemy.
	var state := _fight(rules, ["caughtBreath"])
	_hand(rules, state, ["bellHammer", "closeShutters", "bellHammer", "closeShutters"])
	rules.dispatch(state, {"type": "end"})
	_check(state.enemies.all(func(enemy): return enemy.hp == 192), "Caught Breath deals 2 per card in hand to every enemy")
	_check(state.relicUsed.caughtBreath and _relic_events(state, "caughtBreath") == 1, "Caught Breath flashes and is spent")
	_check(state.piles.hand.size() == Rules.TURN_DRAW, "Caught Breath does not keep the hand")
	rules.dispatch(state, {"type": "end"})
	_check(state.enemies.all(func(enemy): return enemy.hp == 192), "Caught Breath fires once per fight")

	# A 2-card hand does nothing and keeps it waiting; a later 5-card hand pays 10.
	state = _fight(rules, ["caughtBreath"])
	_hand(rules, state, ["bellHammer", "closeShutters"])
	rules.dispatch(state, {"type": "end"})
	_check(state.enemies.all(func(enemy): return enemy.hp == 200), "Caught Breath ignores a 2-card hand")
	_check(not state.relicUsed.caughtBreath, "Caught Breath waits after a 2-card hand")
	rules.dispatch(state, {"type": "end"})
	_check(state.enemies.all(func(enemy): return enemy.hp == 190), "Caught Breath fires on the first turn with 3 or more cards")

	# It can win the fight before the enemies act.
	state = _fight(rules, ["caughtBreath"], 6)
	_hand(rules, state, ["bellHammer", "closeShutters", "bellHammer"])
	var hp: int = state.player.hp
	rules.dispatch(state, {"type": "end"})
	_check(state.result == "victory" and state.player.hp == hp, "Caught Breath can finish the fight before the enemies act")

func _tamping_rod(rules: Rules) -> void:
	var state := _fight(rules, ["tampingRod"])
	_hand(rules, state, [])
	_check(_dealt(rules, state, "hangingWeight", BRACER) == 19, "Tamping Rod adds 4 to a 2-cost Attack")
	_check(_relic_events(state, "tampingRod") == 1, "Tamping Rod flashes on a 2-cost Attack")
	_check(_dealt(rules, state, "hangingWeight", BRACER) == 19, "Tamping Rod works on every 2-cost Attack")
	_check(_dealt(rules, state, "bellHammer", BRACER) == 7, "Tamping Rod skips a 1-cost Attack")
	_check(_dealt(rules, state, "hangingWeight", BRACER, {"cut": 1}) == 15, "Tamping Rod skips an Attack cut to 1 Energy")
	_check(_relic_events(state, "tampingRod") == 2, "Tamping Rod stays quiet on cheaper Attacks")
	rules.definitions["testTwinMaul"] = {"name": "Twin Maul", "type": "attack", "cost": 2,
		"effects": [{"kind": "attack", "amount": 5, "hits": 2}]}
	_check(_dealt(rules, state, "testTwinMaul", BRACER) == 14, "Tamping Rod adds to the first hit only")
	rules.definitions.erase("testTwinMaul")
	_check(not state.has("firstHit") or int(state.firstHit) == 0, "Tamping Rod leaves nothing behind after the play")
	var plain := _fight(rules, [])
	_check(_dealt(rules, plain, "hangingWeight", BRACER) == 15, "without Tamping Rod a 2-cost Attack deals its own damage")

func _riptide(rules: Rules) -> void:
	var state := _fight(rules, ["riptideCharm"])
	_hand(rules, state, [])
	_check(_dealt(rules, state, "bellHammer", ATTACKER) == 9, "Riptide Charm adds 2 against an attacking enemy")
	_check(_relic_events(state, "riptideCharm") == 1, "Riptide Charm flashes on the hit")
	_check(_dealt(rules, state, "bellHammer", BRACER) == 7, "Riptide Charm skips an enemy that does not attack")
	_check(_relic_events(state, "riptideCharm") == 1, "Riptide Charm stays quiet against a non-attacker")
	_check(_dealt(rules, state, "carillonRush", ATTACKER) == 21, "Riptide Charm adds 2 to every hit")
	# Next turn Lead Talon attacks and Gutter Chime weakens.
	rules.dispatch(state, {"type": "end"})
	state.energy = 20
	_check(_dealt(rules, state, "bellHammer", BRACER) == 9, "Riptide Charm follows the intent as it changes")
	_check(_dealt(rules, state, "bellHammer", ATTACKER) == 7, "Riptide Charm skips the enemy that stopped attacking")
	var plain := _fight(rules, [])
	_check(_dealt(rules, plain, "bellHammer", ATTACKER) == 7, "without Riptide Charm an attacker takes the card's damage")

func _balance_beam(rules: Rules) -> void:
	var state := _fight(rules, ["balanceBeam"])
	_hand(rules, state, [])
	_check(_dealt(rules, state, "bellHammer", BRACER) == 7, "Balance Beam needs a Skill first")
	_check(_relic_events(state, "balanceBeam") == 0, "Balance Beam stays quiet without a Skill")
	_dealt(rules, state, "closeShutters")
	_check(_dealt(rules, state, "bellHammer", BRACER) == 10, "Balance Beam adds 3 to the Attack after a Skill")
	_check(_relic_events(state, "balanceBeam") == 1, "Balance Beam flashes on that Attack")
	_check(_dealt(rules, state, "bellHammer", BRACER) == 7, "Balance Beam is spent by one Attack")
	_dealt(rules, state, "closeShutters")
	_dealt(rules, state, "closeShutters")
	_check(_dealt(rules, state, "bellHammer", BRACER) == 10, "Balance Beam does not stack over two Skills")
	_dealt(rules, state, "closeShutters")
	_check(_dealt(rules, state, "carillonRush", BRACER) == 18, "Balance Beam adds to the first hit only")
	_dealt(rules, state, "closeShutters")
	rules.dispatch(state, {"type": "end"})
	state.energy = 20
	_check(_dealt(rules, state, "bellHammer", ATTACKER) == 7, "Balance Beam does not carry into the next turn")
	_check(_relic_events(state, "balanceBeam") == 3, "Balance Beam fired once per Skill-then-Attack")

func _together(rules: Rules) -> void:
	# Tamping Rod, Balance Beam and Riptide Charm all reach one big swing at an attacker.
	var state := _fight(rules, ["tampingRod", "balanceBeam", "riptideCharm"])
	_hand(rules, state, [])
	_dealt(rules, state, "closeShutters")
	_check(_dealt(rules, state, "hangingWeight", ATTACKER) == 24, "Tamping Rod, Balance Beam and Riptide Charm add up")
	# Pressed Violet and Caught Breath share the same turn: the damage counts the hand that is kept.
	state = _fight(rules, ["pressedViolet", "caughtBreath"])
	var kept := _uids(_hand(rules, state, ["bellHammer", "closeShutters", "bellHammer"]))
	rules.dispatch(state, {"type": "end"})
	_check(state.enemies.all(func(enemy): return enemy.hp == 194), "Caught Breath pays beside Pressed Violet")
	_check(kept.all(func(uid): return uid in _uids(state.piles.hand)), "Pressed Violet keeps the hand beside Caught Breath")
