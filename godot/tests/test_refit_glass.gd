extends SceneTree

# Checks the Glasswright's refit relics (version 138) in real fights: Annealing Tongs takes 1 off the first
# fused card each fight, and Prism Flue adds 3 damage per held tint to every Crucible vent.

const Rules = preload("res://scripts/combat_rules.gd")
const Characters = preload("res://scripts/characters.gd")
const Refit = preload("res://scripts/refit_relics.gd")

const DECK := ["blowpipe", "blowpipe", "glaze", "glaze", "flux", "flux", "emberGlass", "emberGlass", "kilnSpark", "kilnSpark"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, encounter := "rookery") -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": encounter, "deck": DECK, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": Characters.GLASSWRIGHT, "version": Characters.LATEST_VERSION})
	for enemy in state.enemies:
		enemy.hp = 200
		enemy.maxHp = 200
		enemy.block = 0
	state.piles.hand.clear()
	state.energy = 9
	return state

func _give(rules: Rules, state: Dictionary, id: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, id)
	state.piles.hand.append(instance)
	return instance

func _fuse(rules: Rules, state: Dictionary, first: Dictionary, second: Dictionary) -> Dictionary:
	state.energy = 9
	var result: Dictionary = rules.dispatch(state, {"type": "fuse", "uids": [first.uid, second.uid]})
	_check(result.ok, "the Fuse is accepted: " + str(result.get("reason", "")))
	return _newest_fused(state)

func _newest_fused(state: Dictionary) -> Dictionary:
	var newest := {}
	for instance in state.piles.hand:
		if instance.has("fused") and (newest.is_empty() or instance.uid > newest.uid):
			newest = instance
	return newest

func _relic_events(state: Dictionary, id: String) -> int:
	return state.events.filter(func(event): return event.kind == "relic" and event.get("id") == id).size()

func _vents(state: Dictionary) -> int:
	return state.events.filter(func(event): return event.kind == "vent").size()

## Brings the Crucible to its vent with a real card (Kiln Spark gives 2 Heat) and returns each enemy's HP lost
## to the vent alone (Kiln Spark's own area damage is measured out by playing it once before the vent).
func _vent_losses(rules: Rules, state: Dictionary) -> Array:
	state.player.heat = 8
	var before: Array = state.enemies.map(func(enemy): return int(enemy.hp))
	var spark := _give(rules, state, "kilnSpark")
	state.energy = 9
	var vents := _vents(state)
	var result: Dictionary = rules.dispatch(state, {"type": "play", "uid": spark.uid, "target": 0})
	_check(result.ok, "Kiln Spark plays: " + str(result.get("reason", "")))
	_check(_vents(state) == vents + 1, "the Crucible vents at 10 Heat")
	var spark_damage := 10 + Rules.crucible_tint_bonus(state.crucible, "area")
	var losses := []
	for index in range(state.enemies.size()):
		losses.append(int(before[index]) - int(state.enemies[index].hp) - spark_damage)
	return losses

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Refit.relics()
	for id in ["annealingTongs", "prismFlue"]:
		_check(relics.has(id) and relics[id].get("character") == Characters.GLASSWRIGHT, id + " is a Glasswright relic")
	_check(rules.relic_definitions.has("annealingTongs") and rules.relic_definitions.has("prismFlue"), "both relics are in the game")
	_tongs(rules)
	_flue(rules)
	print("test_refit_glass: %d passed, %d failed" % [passes, failures])
	quit(failures)

func _tongs(rules: Rules) -> void:
	# Without the Tongs a Fused Blowpipe + Glaze costs the sum.
	var plain := _fight(rules, [])
	var plain_card := _fuse(rules, plain, _give(rules, plain, "blowpipe"), _give(rules, plain, "glaze"))
	_check(int(rules._card_of(plain_card).cost) == 2, "without the Tongs the fused card costs 2")

	var state := _fight(rules, ["annealingTongs"])
	_check(not state.relicUsed.annealingTongs, "the Tongs start the fight unused")
	var first := _fuse(rules, state, _give(rules, state, "blowpipe"), _give(rules, state, "glaze"))
	_check(int(rules._card_of(first).cost) == 1, "the first fused card costs 1 less")
	_check(_relic_events(state, "annealingTongs") == 1, "the Tongs flash once on the first Fuse")
	_check(state.relicUsed.annealingTongs, "the Tongs show as used after the first Fuse")
	var shown: Array = rules.view(state).relics.filter(func(relic): return relic.id == "annealingTongs")
	_check(shown.size() == 1 and shown[0].used, "the view shows the Tongs used")

	# Playing it costs only the discounted Energy.
	state.energy = 3
	var played: Dictionary = rules.dispatch(state, {"type": "play", "uid": first.uid, "target": 0})
	_check(played.ok and state.energy == 2, "the discounted fused card spends 1 Energy (left %d)" % state.energy)

	# A second Fuse in the same fight pays full price.
	state.crucible.fuses += 1
	var second := _fuse(rules, state, _give(rules, state, "emberGlass"), _give(rules, state, "flux"))
	_check(int(rules._card_of(second).cost) == 2, "the second fused card in a fight costs the full sum")
	_check(_relic_events(state, "annealingTongs") == 1, "the Tongs do not flash again")

	# Fusing the discounted card again keeps its discount; the Tongs still act only once.
	var again := _fight(rules, ["annealingTongs"])
	again.crucible.fuses += 1
	var cheap := _fuse(rules, again, _give(rules, again, "blowpipe"), _give(rules, again, "glaze"))
	var bigger := _fuse(rules, again, cheap, _give(rules, again, "emberGlass"))
	_check(int(rules._card_of(bigger).cost) == 2, "re-fusing the first fused card keeps its 1 off (3 - 1)")
	_check(_relic_events(again, "annealingTongs") == 1, "re-fusing does not count as a new first Fuse")

	# A new fight gives the Tongs again.
	var next := _fight(rules, ["annealingTongs"])
	var fresh := _fuse(rules, next, _give(rules, next, "blowpipe"), _give(rules, next, "blowpipe"))
	_check(int(rules._card_of(fresh).cost) == 1, "each fight's first fused card costs 1 less")

	# Millefiori's hand Fuse is a fused card too: its own 2 off plus the Tongs' 1.
	var melt := _fight(rules, ["annealingTongs"])
	for id in ["blowpipe", "glaze", "emberGlass"]:
		_give(rules, melt, id)
	var millefiori := _give(rules, melt, "millefiori")
	melt.energy = 9
	var cast: Dictionary = rules.dispatch(melt, {"type": "play", "uid": millefiori.uid, "target": null})
	_check(cast.ok, "Millefiori plays: " + str(cast.get("reason", "")))
	var melted := _newest_fused(melt)
	_check(not melted.is_empty() and int(rules._card_of(melted).cost) == 0, "Millefiori's fused card costs 3 - 2 - 1 = 0")
	_check(_relic_events(melt, "annealingTongs") == 1, "the Tongs flash for Millefiori's fused card")

	# Without any Fuse the Tongs stay unused.
	var idle := _fight(rules, ["annealingTongs"])
	var blow := _give(rules, idle, "blowpipe")
	rules.dispatch(idle, {"type": "play", "uid": blow.uid, "target": 0})
	_check(not idle.relicUsed.annealingTongs and _relic_events(idle, "annealingTongs") == 0, "the Tongs wait for a Fuse")

func _flue(rules: Rules) -> void:
	# No tints: the vent is the plain 8 and the Flue does not flash.
	var bare := _fight(rules, ["prismFlue"])
	var bare_losses := _vent_losses(rules, bare)
	_check(bare_losses.all(func(lost): return lost == 8), "with no tints the vent deals 8 (%s)" % str(bare_losses))
	_check(_relic_events(bare, "prismFlue") == 0, "the Flue stays dark with no tints")

	# One tint without the Flue: still 8.
	var plain := _fight(rules, [])
	_fuse(rules, plain, _give(rules, plain, "blowpipe"), _give(rules, plain, "glaze"))
	var plain_losses := _vent_losses(rules, plain)
	_check(plain_losses.all(func(lost): return lost == 8), "without the Flue a tinted vent deals 8 (%s)" % str(plain_losses))

	# One tint with the Flue: 11 to every enemy, the Glasswright still takes 3.
	var one := _fight(rules, ["prismFlue"])
	_check(one.enemies.size() >= 2, "the Flue is tested against more than one enemy")
	_fuse(rules, one, _give(rules, one, "blowpipe"), _give(rules, one, "glaze"))
	var hp_before: int = int(one.player.hp)
	var one_losses := _vent_losses(rules, one)
	_check(one_losses.all(func(lost): return lost == 11), "one tint: the vent deals 8 + 3 to every enemy (%s)" % str(one_losses))
	_check(one.player.hp == hp_before - 3, "the vent still scalds the Glasswright for 3")
	_check(_relic_events(one, "prismFlue") == 1, "the Flue flashes on the vent")

	# It works on every vent, not once per fight, and counts each tint held.
	one.crucible.fuses += 1
	_fuse(rules, one, _give(rules, one, "blowpipe"), _give(rules, one, "emberGlass"))
	var two_losses := _vent_losses(rules, one)
	_check(Rules.crucible_tints(one.crucible) == 2, "a red Fuse after a gold one holds two tints")
	_check(two_losses.all(func(lost): return lost == 14), "two tints: the second vent deals 8 + 6 (%s)" % str(two_losses))
	_check(_relic_events(one, "prismFlue") == 2, "the Flue flashes on each vent")

	# Oculus holds all three tints: 8 + 9.
	var all_three := _fight(rules, ["prismFlue"])
	all_three.crucible.oculus = 1
	var three_losses := _vent_losses(rules, all_three)
	_check(three_losses.all(func(lost): return lost == 17), "three tints: the vent deals 8 + 9 (%s)" % str(three_losses))

	# Annealed doubles the vent's base, and the Flue adds on top.
	var annealed := _fight(rules, ["prismFlue"])
	annealed.crucible.annealed = 1
	_fuse(rules, annealed, _give(rules, annealed, "glaze"), _give(rules, annealed, "flux"))
	var annealed_losses := _vent_losses(rules, annealed)
	_check(annealed_losses.all(func(lost): return lost == 19), "annealed with one tint: 16 + 3 (%s)" % str(annealed_losses))
