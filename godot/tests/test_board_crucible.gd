extends SceneTree

# Checks the Glasswright's Crucible board piece against real fights: the lit arch bricks match
# Heat, the lit panes match the furnace's tints, the gathers match the Fuses left, every
# picture loads, and the piece reacts to the Crucible's events.

const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Piece = preload("res://scripts/board_crucible.gd")

const DECK := ["blowpipe", "blowpipe", "glaze", "glaze", "bellows", "flux", "emberGlass", "gatherBatch", "kilnSpark", "redPane"]

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules) -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": "corroded", "character": Characters.GLASSWRIGHT,
		"version": Characters.LATEST_VERSION, "deck": DECK, "relics": [], "potions": []})
	for enemy in combat.enemies:
		enemy.hp = 250
		enemy.maxHp = 250
	return combat

func _give(rules: Rules, combat: Dictionary, ids: Array) -> void:
	for id in ids:
		combat.piles.hand.append(rules._add_card(combat, id))

func _uid(combat: Dictionary, id: String, skip := -1) -> int:
	for instance in combat.piles.hand:
		if instance.card == id and not instance.has("fused") and instance.uid != skip:
			return instance.uid
	return -1

## Runs a command, then shows the new state and its events on the piece, as combat_lab does.
func _step(rules: Rules, combat: Dictionary, piece, command: Dictionary) -> Array:
	combat.energy = 9
	var first: int = combat.events.size()
	var result: Dictionary = rules.dispatch(combat, command)
	_check("command %s is accepted: %s" % [command.type, result.get("reason", "")], result.ok)
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	var events: Array = combat.events.slice(first)
	piece.play_events(events, current)
	return events

func _play(rules: Rules, combat: Dictionary, piece, id: String) -> Array:
	return _step(rules, combat, piece, {"type": "play", "uid": _uid(combat, id), "target": 0})

func _fuse(rules: Rules, combat: Dictionary, piece, first: String, second: String) -> Array:
	var one := _uid(combat, first)
	return _step(rules, combat, piece, {"type": "fuse", "uids": [one, _uid(combat, second, one)]})

func _lit_heat(piece) -> int:
	return piece.heat_tokens.filter(func(rect): return rect.modulate.a > 0.5).size()

func _settle() -> void:
	await create_timer(2.2).timeout
	await process_frame

## Compares the piece's settled tokens with the fight's state.
func _matches(label: String, rules: Rules, combat: Dictionary, piece) -> void:
	await _settle()
	var current: Dictionary = rules.view(combat)
	var heat := int(current.player.heat)
	_check("%s: %d arch bricks lit for %d Heat" % [label, _lit_heat(piece), heat], _lit_heat(piece) == heat)
	for index in range(piece.heat_tokens.size()):
		if (piece.heat_tokens[index].modulate.a > 0.5) != (index < heat):
			_check("%s: arch brick %d lit only below the Heat" % [label, index], false)
	for tint in CombatRules.TINTS:
		var held := CombatRules.crucible_has_tint(current.crucible, tint)
		_check("%s: the %s pane is %s" % [label, tint, "lit" if held else "dark"], (piece.pane_tokens[tint].modulate.a > 0.5) == held)
	var fuses := mini(int(current.crucible.fuses), piece.gather_tokens.size())
	var shown: int = piece.gather_tokens.filter(func(rect): return rect.modulate.a > 0.5).size()
	_check("%s: %d gathers for %d Fuses left" % [label, shown, current.crucible.fuses], shown == fuses)

func _kinds(events: Array) -> Array:
	return events.map(func(event): return event.kind)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var rules := Rules.new()
	var files := ["crucible_base.png", "crucible_blast.png", "crucible_flare.png", "crucible_pane_red.png", "crucible_pane_blue.png",
		"crucible_pane_gold.png", "crucible_gather0.png", "crucible_gather1.png", "crucible_gather2.png"]
	for index in range(10):
		files.append("crucible_heat%d.png" % index)
	for file in files:
		_check("%s loads" % file, BoardPiece.texture(file) != null)

	var piece = Piece.new()
	piece.size = Vector2(232, 168)
	root.add_child(piece)
	await process_frame
	_check("the piece is 168 px tall", is_equal_approx(piece.piece_height(), 168.0))
	_check("every token sits inside the piece", piece.heat_tokens.all(func(rect): return Rect2(Vector2.ZERO, piece.size).encloses(Rect2(rect.position, rect.size)))
		and piece.pane_tokens.values().all(func(rect): return Rect2(Vector2.ZERO, piece.size).encloses(Rect2(rect.position, rect.size))))

	var combat := _fight(rules)
	_check("a Glasswright with Crucible cards has a Crucible", combat.has("crucible"))
	combat.piles.hand.clear()
	_give(rules, combat, ["bellows", "bellows", "bellows", "blowpipe", "blowpipe", "glaze", "glaze", "flux", "gatherBatch", "gatherBatch"])
	piece.show_state(rules.view(combat))
	await _matches("at the start", rules, combat, piece)

	var events := _play(rules, combat, piece, "bellows")
	_check("Bellows adds Heat", "heat" in _kinds(events))
	await _matches("after +4 Heat", rules, combat, piece)

	events = _fuse(rules, combat, piece, "blowpipe", "blowpipe")
	_check("a Fuse of two Attacks tints the furnace red", "fuse" in _kinds(events) and events.any(func(event): return event.kind == "tint" and event.tint == "red"))
	_check("the piece reacts to a Fuse", piece.play_event({"kind": "fuse"}, rules.view(combat), 0))
	await _matches("after a red Fuse", rules, combat, piece)

	_play(rules, combat, piece, "gatherBatch")
	await _matches("with a Fuse given back", rules, combat, piece)
	_fuse(rules, combat, piece, "glaze", "glaze")
	await _matches("after a blue Fuse", rules, combat, piece)
	_play(rules, combat, piece, "gatherBatch")
	_give(rules, combat, ["blowpipe", "glaze"])
	events = _fuse(rules, combat, piece, "blowpipe", "glaze")
	_check("a mixed Fuse tints the furnace gold", events.any(func(event): return event.kind == "tint" and event.tint == "gold"))
	await _matches("with all three tints", rules, combat, piece)

	events = _play(rules, combat, piece, "flux")
	_check("Flux spends Heat", "crucible_spend" in _kinds(events))
	await _matches("after spending Heat", rules, combat, piece)

	_play(rules, combat, piece, "bellows")
	await _matches("after stoking again", rules, combat, piece)
	events = _play(rules, combat, piece, "bellows")
	_check("reaching 10 Heat vents the Crucible", events.any(func(event): return event.kind == "vent" and event.get("crucible", false)))
	await create_timer(0.42).timeout
	_check("the vent lights the whole arch first (%d lit)" % _lit_heat(piece), _lit_heat(piece) == 10)
	await create_timer(0.15).timeout
	_check("the vent's blast bursts from the mouth", piece.blast.visible)
	await _matches("after the vent", rules, combat, piece)
	_check("the vent's blast has faded", not piece.blast.visible)

	events = _step(rules, combat, piece, {"type": "end"})
	_check("a gold furnace draws one more at turn start", "tint_draw" in _kinds(events))
	await _matches("on the next turn", rules, combat, piece)

	# Reduce motion: the piece still shows the state, without particles.
	piece.still = true
	_give(rules, combat, ["bellows"])
	events = _play(rules, combat, piece, "bellows")
	await _matches("under Reduce motion", rules, combat, piece)
	_check("Reduce motion leaves no particles behind", piece.fx.get_children().filter(func(node): return node is CPUParticles2D).is_empty())

	# A fight without the Crucible: the piece is not shown, so it is never asked to draw one.
	var plain: Dictionary = rules.start({"seed": 7, "encounter": "corroded", "character": Characters.BELLKEEPER,
		"version": Characters.LATEST_VERSION, "deck": ["hammerOn", "hallowedWard", "overtone"], "relics": [], "potions": []})
	_check("other characters have no Crucible", not rules.view(plain).has("crucible"))

	piece.queue_free()
	print("Crucible board checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
