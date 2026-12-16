extends SceneTree

# Checks the Orrery's board piece: its pictures load, and its planets, Constellation stars,
# Eclipse discs and alignment glow follow the real combat state through reorders, Orrery
# plays, a finished Constellation, an Eclipse and a short draw pile.
const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Piece = preload("res://scripts/board_orrery.gd")

var checks := 0
var failures := 0

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _stack(rules: Rules, combat: Dictionary, ids: Array) -> void:
	for index in range(ids.size() - 1, -1, -1):
		combat.piles.draw.append(rules._add_card(combat, ids[index]))

func _command(rules: Rules, combat: Dictionary, piece, command: Dictionary) -> bool:
	var start: int = combat.events.size()
	var ok: bool = rules.dispatch(combat, command).ok
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	piece.play_events(combat.events.slice(start), current)
	return ok

func _settle() -> void:
	await process_frame
	await process_frame

## The planets as shown: [kind, cost text, slot] in slot order.
func _planets(piece) -> Array:
	var rows := []
	for record in piece._planets.values():
		rows.append([record.kind, record.cost.text, int(record.slot)])
	rows.sort_custom(func(a, b): return a[2] < b[2])
	return rows

func _expected(current: Dictionary) -> Array:
	var rows := []
	for slot in range(current.orrery.cards.size()):
		var card: Dictionary = current.orrery.cards[slot]
		var kind := Piece.planet_kind(card)
		rows.append([kind, "" if kind == "other" else str(int(card.cost)), slot])
	return rows

func _lit(piece) -> Array:
	return piece._groups.map(func(group): return group.get_meta("points").filter(func(parts): return parts.lit.visible).size())

func _bright_eclipses(piece) -> int:
	return piece._eclipse_tokens.filter(func(rect): return rect.modulate.a > 0.9).size()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var rules := Rules.new()
	for file in ["orrery_base.png", "orrery_planet_attack.png", "orrery_planet_skill.png", "orrery_planet_power.png", "orrery_planet_other.png",
			"orrery_star_lit.png", "orrery_star_dim.png", "orrery_eclipse.png", "orrery_top.png"]:
		_check("picture loads: " + file, Piece.texture(file) != null)

	var combat: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "character": Characters.STARREADER, "version": Characters.LATEST_VERSION,
		"deck": ["orrStarshot", "orrStarshot", "orrStarshot", "orrVeil", "orrVeil", "orrVeil", "orrTwinComet", "orrMoonstep", "orrFallingStar", "orrSextant"],
		"relics": [], "potions": []})
	_check("the fight has an Orrery", combat.has("orrery"))
	for enemy in combat.enemies:
		enemy.hp = 300
		enemy.maxHp = 300
	combat.energy = 9
	combat.orrery.stars = []
	for star in Rules.ORRERY_STARS:
		if star.name in ["The Archer", "The Lantern", "The Crown"]:
			var copy: Dictionary = star.duplicate(true)
			copy["progress"] = 0
			copy["done"] = false
			combat.orrery.stars.append(copy)
	_stack(rules, combat, ["orrFallingStar", "orrStarshot", "orrSextant"])
	combat.piles.hand = [rules._add_card(combat, "orrStarshot"), rules._add_card(combat, "orrVeil"), rules._add_card(combat, "rustFlake")]

	var piece = Piece.new()
	root.add_child(piece)
	piece.size = Vector2(232, 180)
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	await _settle()
	_check("three planets match the three face-up cards", _planets(piece) == _expected(current))
	_check("the top ring shows over a playable top card", piece._top_ring.visible and piece._top_ring.modulate.a > 0.9)
	_check("three Constellation figures, none lit", piece._groups.size() == 3 and _lit(piece) == [0, 0, 0])
	_check("one bright Eclipse disc", piece._eclipse_tokens.size() == 1 and _bright_eclipses(piece) == 1)
	_check("mixed costs: no alignment glow", not current.orrery.matched and piece._planets.values().all(func(record): return record.aura.modulate.a == 0.0))

	var shown: Array = Rules.orrery_shown(combat)
	_check("reorder accepted", _command(rules, combat, piece, {"type": "reorder", "order": [shown[1].uid, shown[2].uid, shown[0].uid]}))
	current = rules.view(combat)
	_check("planets move to the reordered cups", _planets(piece) == _expected(current) and _planets(piece)[0][0] == "attack")
	_check("each card keeps its planet through a reorder", piece._planets.size() == 3 and piece._leaving.is_empty() and piece._joining.is_empty())

	_check("Orrery play accepted", _command(rules, combat, piece, {"type": "orrery", "uid": Rules.orrery_shown(combat)[0].uid, "target": 0}))
	current = rules.view(combat)
	_check("the played planet left and the event claimed it", piece._leaving.is_empty() and _planets(piece) == _expected(current))
	_check("the Archer's first step is lit", _lit(piece)[0] == 1)
	await _settle()

	var starshot: Dictionary = combat.piles.hand.filter(func(item): return item.card == "orrStarshot")[0]
	_command(rules, combat, piece, {"type": "play", "uid": starshot.uid, "target": 0})
	var veil: Dictionary = combat.piles.hand.filter(func(item): return item.card == "orrVeil")[0]
	_command(rules, combat, piece, {"type": "play", "uid": veil.uid, "target": null})
	current = rules.view(combat)
	_check("the Archer is finished in the rules", current.orrery.stars[0].done)
	_check("its three stars are lit", _lit(piece)[0] == 3)
	_check("finished figure glows gold", piece._groups[0].get_meta("glow").modulate.a > 0.0)
	_check("Constellation event reacts", piece.play_event({"kind": "orrery_star", "name": "The Archer", "text": ""}, current, 0))
	await _settle()

	_stack(rules, combat, ["orrTwinComet", "orrVeil", "orrStarshot"])
	combat.energy = 9
	current = rules.view(combat)
	piece.show_state(current)
	await _settle()
	_check("aligned: matched and Eclipse ready in the rules", current.orrery.matched and current.orrery.eclipse_ready)
	_check("aligned planets glow", piece._planets.values().all(func(record): return record.aura.modulate.a > 0.0))
	_check("Eclipse ready lights the alignment glow", piece._align_glow.modulate.a > 0.25)

	_check("Eclipse accepted", _command(rules, combat, piece, {"type": "eclipse", "target": 0}))
	current = rules.view(combat)
	_check("Eclipse pulls the three planets in and shows the next three", piece._leaving.is_empty() and _planets(piece) == _expected(current))
	_check("the next three wait for the Eclipse to pass", piece._joining.size() == 3 and piece._join_delay > 1.0)
	_check("the spent Eclipse disc dims", piece._eclipse_tokens.size() == 1 and _bright_eclipses(piece) == 0)
	await _settle()

	# A status card on top shows a grey planet with no cost; a short draw pile shows fewer planets.
	combat.piles.draw = [rules._add_card(combat, "orrVeil"), rules._add_card(combat, "rustFlake")]
	current = rules.view(combat)
	piece.show_state(current)
	await _settle()
	_check("two cards: two planets, the top one grey", _planets(piece) == _expected(current) and _planets(piece).size() == 2 and _planets(piece)[0][0] == "other")
	_check("an unplayable top card dims the top ring", piece._top_ring.modulate.a < 0.9)
	combat.piles.draw = []
	current = rules.view(combat)
	piece.show_state(current)
	await _settle()
	_check("empty draw pile: no planets and no top ring", piece._planets.is_empty() and not piece._top_ring.visible)

	_check("unrelated events are ignored", not piece.play_event({"kind": "damage"}, current, 0))
	piece.still = true
	_stack(rules, combat, ["orrStarshot", "orrVeil", "orrSextant"])
	current = rules.view(combat)
	piece.show_state(current)
	await _settle()
	_check("Reduce motion still shows the state", _planets(piece) == _expected(current))

	print("Orrery board checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
