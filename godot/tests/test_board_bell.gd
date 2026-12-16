extends SceneTree

# Checks the Bellkeeper's painted Bell piece: its pictures load, the socket tokens match the
# Bell's real Peals through fills, rings (a doubled chord, an early ring) and a retune, the
# bell warms with two Peals in, the "rings twice" badge follows the state, and Reduce motion
# still shows the right state.
const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Piece = preload("res://scripts/board_bell.gd")

const HAND := ["hammerOn", "grandCarillon", "graceNote", "hallowedWard", "tuningFork", "pealSweep",
	"shatteredToll", "ringingBlow", "tollGuard", "clapperStrike"]

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules) -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": "corroded", "character": Characters.BELLKEEPER,
		"version": Characters.LATEST_VERSION, "deck": ["hammerOn", "hallowedWard", "graceNote", "clapperStrike", "tollGuard",
		"pealSweep", "shatteredToll", "overtone", "bellRope", "brazenPeal"], "relics": [], "potions": []})
	combat.piles.hand = []
	for id in HAND:
		combat.piles.hand.append(rules._add_card(combat, id))
	for enemy in combat.enemies:
		enemy.hp = 400
		enemy.maxHp = 400
	return combat

## Plays a card from hand and returns that command's events.
func _play(rules: Rules, combat: Dictionary, id: String) -> Array:
	var start: int = combat.events.size()
	for instance in combat.piles.hand:
		if instance.card == id:
			combat.energy = 20
			var aim: Variant = 0 if rules._needs_target(rules._card_of(instance).effects, "") else null
			var result: Dictionary = rules.dispatch(combat, {"type": "play", "uid": instance.uid, "target": aim})
			_check(id + " plays", result.ok)
			return combat.events.slice(start)
	_check(id + " is in hand", false)
	return []

## What the sockets show: the tone of each visible token, left to right.
func _tokens(piece) -> Array:
	var tones := []
	for rect in piece.tokens:
		if rect.visible:
			var path: String = rect.texture.resource_path if rect.texture != null else ""
			tones.append(path.get_file().trim_prefix("bell_peal_").trim_suffix(".png"))
	return tones

## Shows a command the way combat_lab does: render, then play the events, then let them finish.
func _step(piece, rules: Rules, combat: Dictionary, events: Array, settle := true) -> void:
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	piece.play_events(events, current)
	if settle:
		await create_timer(0.1).timeout
		piece.settle()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for file in ["bell_frame.png", "bell_bell.png", "bell_lit.png", "bell_peal_brass.png", "bell_peal_silver.png", "bell_peal_gold.png"]:
		var picture: Texture2D = BoardPiece.texture(file)
		_check(file + " loads", picture != null)
		if picture != null:
			var small: bool = file.begins_with("bell_peal_")
			_check(file + " has the expected size", picture.get_size() == (Vector2(96, 96) if small else Vector2(464, 336)))

	var rules := Rules.new()
	var combat := _fight(rules)
	_check("a Bellkeeper fight has a Bell", combat.has("bell"))
	var piece = Piece.new()
	piece.size = Vector2(232, 168)
	root.add_child(piece)
	await process_frame
	_check("the piece is 168 px tall", is_equal_approx(piece.piece_height(), 168.0))
	_check("the frame, bell and lit bell are drawn", piece.art.texture != null and piece.bell.texture != null and piece.lit.texture != null)

	piece.show_state(rules.view(combat))
	await process_frame
	_check("an empty Bell shows no tokens", _tokens(piece).is_empty())
	_check("an empty Bell is not warm", piece.lit.modulate.a < 0.01)

	var events := _play(rules, combat, "hammerOn")
	await _step(piece, rules, combat, events, false)
	_check("the Peal's effect sequence runs", piece.busy())
	await create_timer(1.0).timeout
	_check("the sequence ends by itself", not piece.busy())
	_check("one brass Peal shows one brass token", _tokens(piece) == ["brass"] and combat.bell.peals == ["brass"])

	events = _play(rules, combat, "grandCarillon")
	await _step(piece, rules, combat, events)
	_check("brass and silver show in order", _tokens(piece) == combat.bell.peals and _tokens(piece) == ["brass", "silver"])
	await create_timer(0.5).timeout
	_check("two Peals warm the bell", piece.lit.modulate.a > 0.9 and piece.warmth.modulate.a > 0.2)
	_check("the rings-twice badge shows", piece.badge.visible and int(combat.bell.double) == 1)

	events = _play(rules, combat, "graceNote")
	var rings := events.filter(func(event): return event.kind == "bell_ring")
	_check("Grace Note completes a chord that rings twice", rings.size() == 2 and rings.all(func(event): return event.chord))
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	piece.play_events(events, current)
	await create_timer(0.75).timeout
	_check("the ringing Peals leave the sockets mid-sequence", _tokens(piece).size() < 3)
	_check("a chord caption floats over the bell", piece.fx.get_children().any(func(node): return node is Label and node.text == "CHORD"))
	_check("the bell swings when it rings", absf(piece.bell.rotation) > 0.001 or piece._swing != null)
	await create_timer(2.5).timeout
	_check("after the chord only Grace Note's silver Peal is left", _tokens(piece) == ["silver"] and combat.bell.peals == ["silver"])
	_check("the badge leaves once the doubled ring is spent", not piece.badge.visible and int(combat.bell.double) == 0)
	_check("one Peal is not warm", piece.lit.modulate.a < 0.1)
	_check("the bell comes to rest", is_zero_approx(piece.bell.rotation))

	events = _play(rules, combat, "hallowedWard")
	await _step(piece, rules, combat, events)
	_check("two silvers show", _tokens(piece) == ["silver", "silver"])
	events = _play(rules, combat, "tuningFork")
	_check("Tuning Fork retunes a Peal", events.any(func(event): return event.kind == "bell_tune"))
	current = rules.view(combat)
	piece.show_state(current)
	piece.play_events(events, current)
	await create_timer(0.6).timeout
	_check("the newer silver flips to gold", _tokens(piece) == ["silver", "gold"] and combat.bell.peals == ["silver", "gold"])
	await create_timer(0.5).timeout

	events = _play(rules, combat, "pealSweep")
	await _step(piece, rules, combat, events)
	_check("the second chord empties the Bell", _tokens(piece).is_empty() and combat.bell.peals.is_empty())

	# Reduce motion: no swing, but the state is still right.
	piece.still = true
	events = _play(rules, combat, "shatteredToll")
	await _step(piece, rules, combat, events)
	_check("with Reduce motion a brass Peal still shows", _tokens(piece) == ["brass"])
	events = _play(rules, combat, "ringingBlow")
	_check("Ringing Blow rings the Bell early", events.any(func(event): return event.kind == "bell_ring" and event.early))
	current = rules.view(combat)
	piece.show_state(current)
	piece.play_events(events, current)
	await create_timer(0.15).timeout
	_check("with Reduce motion the bell does not swing", is_zero_approx(piece.bell.rotation))
	await create_timer(1.0).timeout
	_check("the early ring empties the Bell", _tokens(piece).is_empty() and combat.bell.peals.is_empty())

	# A state with no Bell events is drawn on the next frame.
	combat.bell.peals = ["gold", "brass"]
	piece.show_state(rules.view(combat))
	await process_frame
	await process_frame
	_check("a state set without events shows on the next frame", _tokens(piece) == ["gold", "brass"])

	# A second command mid-sequence ends at the newest state.
	piece.still = false
	combat.bell.peals = []
	piece.settle()
	piece.show_state(rules.view(combat))
	await process_frame
	var fresh := _fight(rules)
	events = _play(rules, fresh, "hammerOn")
	await _step(piece, rules, fresh, events, false)
	events = _play(rules, fresh, "hallowedWard")
	await _step(piece, rules, fresh, events, false)
	await create_timer(1.2).timeout
	_check("back-to-back commands end on the real Peals", _tokens(piece) == fresh.bell.peals and fresh.bell.peals == ["brass", "silver"])

	print("Bell board checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)
