extends SceneTree

# Checks the Bellkeeper's refit relics (version 138): Chord Clapper makes the Bell's first ring each fight pay as a
# chord, and Belfry Rope starts each fight with a silver Peal in the Bell.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")

const DECK := ["clapperStrike", "clapperStrike", "clapperStrike", "clapperStrike", "tollGuard", "tollGuard",
	"tollGuard", "tollGuard", "hammerOn", "hallowedWard"]
# An older Bellkeeper deck with no Bell cards, so the fight has no Bell.
const OLD_DECK := ["bellHammer", "bellHammer", "bellHammer", "bellHammer", "bellHammer",
	"closeShutters", "closeShutters", "closeShutters", "closeShutters", "closeShutters"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules, relics: Array, hand := [], character := Characters.BELLKEEPER, deck := DECK) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "corroded", "deck": deck, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 64, "character": character, "version": Characters.LATEST_VERSION})
	for enemy in state.enemies:
		enemy.hp = 400
		enemy.maxHp = 400
	if not hand.is_empty():
		state.piles.hand = []
		for id in hand:
			state.piles.hand.append(rules._add_card(state, id))
	return state

## Plays the first copy of a card in hand with plenty of Energy and returns that command's events.
func _play(rules: Rules, state: Dictionary, id: String) -> Array:
	var start: int = state.events.size()
	for instance in state.piles.hand:
		if instance.card == id:
			state.energy = 20
			var aim: Variant = 0 if rules._needs_target(rules._card_of(instance).effects, "") else null
			var result: Dictionary = rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim})
			_check(result.ok, id + " plays")
			return state.events.slice(start)
	_check(false, id + " is in hand")
	return []

func _rings(events: Array) -> Array:
	return events.filter(func(event): return event.kind == "bell_ring")

func _relic_events(events: Array, id: String) -> int:
	return events.filter(func(event): return event.kind == "relic" and event.id == id).size()

func _initialize() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	var relics := Content.relics()
	for id in ["chordClapper", "belfryRope"]:
		_check(relics.has(id) and relics[id].trigger == "rule" and relics[id].get("character") == Characters.BELLKEEPER,
			id + " is a Bellkeeper rule relic")
	_check(relics.chordClapper.rule == "chord_clapper" and relics.belfryRope.rule == "belfry_rope", "rule names")
	_chord_clapper(rules)
	_belfry_rope(rules)
	print("test_refit_bell: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _chord_clapper(rules: Rules) -> void:
	# Without the relic, three brass Peals ring plainly: 18 to all, no Block.
	var plain := _fight(rules, [], ["hammerOn", "hammerOn", "hammerOn"])
	plain.bell.peals = ["brass", "brass"]
	var rings := _rings(_play(rules, plain, "hammerOn"))
	_check(rings.size() == 1 and not rings[0].chord and rings[0].damage == 18 and rings[0].block == 0,
		"without Chord Clapper three brass ring plainly: " + str(rings))

	# With it, the same first ring pays a chord: 12 to all, 12 Block, draw 2.
	var state := _fight(rules, ["chordClapper"], ["hammerOn", "hammerOn", "hammerOn", "hammerOn", "hammerOn"])
	_check(not state.relicUsed.chordClapper, "Chord Clapper waits until the Bell rings")
	state.bell.peals = ["brass", "brass"]
	var hand_before: int = state.piles.hand.size()
	var block_before: int = state.player.block
	var events := _play(rules, state, "hammerOn")
	rings = _rings(events)
	_check(rings.size() == 1 and rings[0].chord and rings[0].damage == 12 and rings[0].block == 12 and rings[0].draw == 2,
		"first ring pays as a chord: " + str(rings))
	_check(state.player.block == block_before + 12, "the chord's Block lands")
	_check(state.piles.hand.size() == hand_before - 1 + 2, "the chord draws 2")
	_check(state.bell.chords == 1, "it counts as a chord")
	_check(_relic_events(events, "chordClapper") == 1, "Chord Clapper flashes")
	_check(state.relicUsed.chordClapper, "Chord Clapper is spent for the fight")
	_check(rules.view(state).relics.any(func(relic): return relic.id == "chordClapper" and relic.used), "the view shows it spent")

	# The second ring that fight is plain again.
	state.bell.peals = ["brass", "brass"]
	events = _play(rules, state, "hammerOn")
	rings = _rings(events)
	_check(rings.size() == 1 and not rings[0].chord and rings[0].damage == 18, "second ring is plain: " + str(rings))
	_check(_relic_events(events, "chordClapper") == 0, "no second flash")

	# A natural chord as the first ring spends it without changing anything, so a later ring stays plain.
	state = _fight(rules, ["chordClapper"], ["graceNote", "hammerOn", "hammerOn"])
	state.bell.peals = ["brass", "silver"]
	events = _play(rules, state, "graceNote")
	rings = _rings(events)
	_check(rings.size() == 1 and rings[0].chord and rings[0].damage == 12 and rings[0].block == 12,
		"a natural first chord pays as usual: " + str(rings))
	_check(_relic_events(events, "chordClapper") == 0 and state.relicUsed.chordClapper, "a natural chord spends it quietly")
	state.bell.peals = ["brass", "brass"]
	rings = _rings(_play(rules, state, "hammerOn"))
	_check(rings.size() == 1 and not rings[0].chord, "after a natural first chord the next ring is plain")

	# An early ring with a single Peal still pays a full chord.
	state = _fight(rules, ["chordClapper"], ["ringingBlow"])
	state.bell.peals = ["silver"]
	rings = _rings(_play(rules, state, "ringingBlow"))
	_check(rings.size() == 1 and rings[0].chord and rings[0].early and rings[0].damage == 12 and rings[0].block == 12,
		"an early one-Peal ring pays a chord: " + str(rings))
	_check(state.bell.peals.is_empty(), "the early ring empties the Bell")

	# Hymn pays its Energy for the Clapper's chord.
	state = _fight(rules, ["chordClapper"], ["hammerOn"])
	state.bell.peals = ["silver", "silver"]
	state.bell.hymn = 1
	var played := false
	for instance in state.piles.hand:
		if instance.card == "hammerOn":
			state.energy = 1
			played = rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": 0}).ok
	_check(played and state.energy == 1, "Hymn pays 1 Energy for the Clapper's chord (energy %d)" % state.energy)

	# A doubled first ring pays the chord both times.
	state = _fight(rules, ["chordClapper"], ["grandCarillon", "hammerOn"])
	_play(rules, state, "grandCarillon")
	state.bell.peals = ["brass", "brass"]
	rings = _rings(_play(rules, state, "hammerOn"))
	_check(rings.size() == 2 and rings.all(func(ring): return ring.chord), "a doubled first ring is a chord twice: " + str(rings))

	# A new fight brings it back.
	state = _fight(rules, ["chordClapper"], ["hammerOn"])
	_check(not state.relicUsed.chordClapper, "each fight starts with Chord Clapper ready")
	state.bell.peals = ["gold", "gold"]
	rings = _rings(_play(rules, state, "hammerOn"))
	_check(rings.size() == 1 and rings[0].chord, "the next fight's first ring is a chord again")

	# Without a Bell (an older deck) it never fires or breaks anything.
	state = _fight(rules, ["chordClapper"], [], Characters.BELLKEEPER, OLD_DECK)
	_check(not state.has("bell") and not state.relicUsed.chordClapper, "no Bell, nothing happens")

func _belfry_rope(rules: Rules) -> void:
	var plain := _fight(rules, [])
	_check(plain.bell.peals.is_empty(), "without Belfry Rope the Bell starts empty")

	var state := _fight(rules, ["belfryRope"])
	_check(state.bell.peals == ["silver"], "Belfry Rope starts the fight with a silver Peal: " + str(state.bell.peals))
	_check(_relic_events(state.events, "belfryRope") == 1, "Belfry Rope flashes once at the start")
	_check(_rings(state.events).is_empty(), "the opening Peal does not ring")
	_check(rules.view(state).bell.peals == ["silver"], "the view shows the opening Peal")

	# Two exhausted cards then ring the Bell with the rope's Peal first.
	state = _fight(rules, ["belfryRope"], ["hammerOn", "hammerOn"])
	_check(_rings(_play(rules, state, "hammerOn")).is_empty(), "two Peals do not ring")
	var rings := _rings(_play(rules, state, "hammerOn"))
	_check(rings.size() == 1 and rings[0].tones == ["silver", "brass", "brass"] and rings[0].block == 6 \
		and rings[0].damage == 12, "the rope's Peal rings with the next two: " + str(rings))
	_check(_relic_events(state.events, "belfryRope") == 1, "Belfry Rope adds only one Peal a fight")

	# Each fight gets its own Peal.
	state = _fight(rules, ["belfryRope"])
	_check(state.bell.peals == ["silver"], "the next fight opens with a silver Peal too")

	# Both relics together: the rope's Peal plus a brass and a gold make the first ring a natural chord.
	state = _fight(rules, ["belfryRope", "chordClapper"], ["counterpoint"])
	rings = _rings(_play(rules, state, "counterpoint"))
	_check(rings.size() == 1 and rings[0].chord, "rope and clapper together ring a chord: " + str(rings))

	# Without a Bell (an older deck) it adds nothing and does not flash.
	state = _fight(rules, ["belfryRope"], [], Characters.BELLKEEPER, OLD_DECK)
	_check(not state.has("bell") and _relic_events(state.events, "belfryRope") == 0, "no Bell, no Peal")
