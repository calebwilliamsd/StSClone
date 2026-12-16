extends SceneTree

# Checks the Chrysalis board piece against real Mothbinder fights: one cocoon per wrapped card in
# the right colour for its age, a dark cocoon for a stolen dream, the Silk count, the glow on the
# next free thread, and that wraps, nets, ageing, Silk and hatches each play an effect.
const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Piece = preload("res://scripts/board_chrysalis.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

func _fight(rules: Rules) -> Dictionary:
	var combat: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "character": Characters.MOTHBINDER,
		"version": Characters.LATEST_VERSION, "relics": [], "potions": [],
		"deck": ["wingJab", "wingJab", "wingJab", "flutter", "silkGuard", "silkGuard", "silkGuard", "hibernate", "spin", "nightmareNet"]})
	combat.player.hp = 99
	for enemy in combat.enemies:
		enemy.hp = 200
	return combat

func _give(rules: Rules, combat: Dictionary, id: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(combat, id)
	combat.piles.hand.append(instance)
	return instance

## Dispatches a command and shows the result the way combat_lab does: render, then animate.
func _run(rules: Rules, combat: Dictionary, piece, command: Dictionary) -> Array:
	var start: int = combat.events.size()
	var ok: bool = rules.dispatch(combat, command).ok
	_check("command %s is accepted" % command.type, ok)
	var recent: Array = combat.events.slice(start)
	piece.show_state(rules.view(combat))
	piece.play_events(recent, rules.view(combat))
	return recent

func _reacted(piece, events: Array, kind: String, current: Dictionary) -> bool:
	for event in events:
		if event.kind == kind:
			return piece.play_event(event, current, 0)
	return false

func _keys(piece, current: Dictionary) -> Array:
	var out := []
	for slot in current.chrysalis.slots:
		out.append(piece.keys.get(int(slot.uid), "missing"))
	return out

func _fx_count(piece) -> int:
	return piece.fx.get_child_count()

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var rules := Rules.new()
	for file in ["chrysalis_branch.png", "chrysalis_silk.png", "chrysalis_moth.png"] + Piece.FILES.values():
		_check("texture %s loads" % file, BoardPiece.texture(file) != null)

	var piece = Piece.new()
	root.add_child(piece)
	piece.size = Vector2(232, 168)
	_check("the branch picture is set", piece.art.texture != null)
	var combat := _fight(rules)
	var current: Dictionary = rules.view(combat)
	piece.show_state(current)
	_check("an empty Chrysalis hangs no cocoons", piece.cocoons.is_empty())
	_check("the Silk count shows the fight's starting Silk", piece.silk_label.text == str(current.chrysalis.silk) and current.chrysalis.silk == 1)
	_check("the first free thread glows while a wrap is ready", piece._ready_spot == 0)

	# A wrap paid with Silk.
	var jab := _give(rules, combat, "wingJab")
	var events := _run(rules, combat, piece, {"type": "wrap", "uid": jab.uid})
	current = rules.view(combat)
	_check("one wrapped card hangs one cocoon", piece.cocoons.size() == 1 and piece.cocoons.has(int(jab.uid)))
	_check("a card wrapped this turn is a fresh cocoon", _keys(piece, current) == ["fresh"])
	_check("the wrap plays an effect", _reacted(piece, events, "chrysalis_wrap", current))
	_check("the Silk count drops to 0", piece.silk_label.text == "0")
	_check("the next free thread glows", piece._ready_spot == 1)
	_check("the cocoon's tooltip names the card", piece.cocoons[int(jab.uid)].tooltip_text.begins_with("Wing Jab"))

	# A paid wrap, then a Net that steals an attack.
	combat.energy = 6
	var guard := _give(rules, combat, "silkGuard")
	_run(rules, combat, piece, {"type": "wrap", "uid": guard.uid})
	var foe := -1
	for index in range(combat.enemies.size()):
		var damage: int = rules.net_damage(combat, index)
		if damage >= 0 and damage <= 24:
			foe = index
	_check("an enemy intends an attack to net", foe >= 0)
	var net := _give(rules, combat, "dreamcatcher")
	events = _run(rules, combat, piece, {"type": "play", "uid": net.uid, "target": foe})
	current = rules.view(combat)
	_check("three cocoons hang", piece.cocoons.size() == 3 and piece.overlay.get_children().filter(func(node): return node.has_node("Body")).size() == 3)
	_check("the stolen dream is the dark cocoon", _keys(piece, current) == ["fresh", "fresh", "dream"])
	_check("the net plays an effect", _reacted(piece, events, "chrysalis_net", current))
	_check("a full Chrysalis shows no free thread", piece._ready_spot == -1)

	# The turn ends: every cocoon ages into Quick and swells.
	for enemy in combat.enemies:
		enemy["slumber"] = true
	events = _run(rules, combat, piece, {"type": "end"})
	current = rules.view(combat)
	_check("after a turn the cards show Quick and the dream stays dark", _keys(piece, current) == ["quick", "quick", "dream"])
	var aura: TextureRect = piece.cocoons[int(jab.uid)].get_node("Aura")
	_check("a Quick cocoon has a lime light", aura.modulate.a > 0.1 and aura.modulate.g > aura.modulate.b)
	var dream_uid: int = int(current.chrysalis.slots[2].uid)
	_check("the dream is lit by its form too", piece.cocoons[dream_uid].get_node("Aura").modulate.a > 0.1)
	piece.changed[int(jab.uid)] = "quick"
	_check("the turn start swells the cocoons", _reacted(piece, events, "turn", current))
	_check("the swell clears the changed forms", piece.changed.is_empty())

	# Silk from Spin.
	combat.energy = 6
	var spin := _give(rules, combat, "spin")
	events = _run(rules, combat, piece, {"type": "play", "uid": spin.uid})
	_check("Spin's Silk shows", piece.silk_label.text == str(combat.chrysalis.silk) and combat.chrysalis.silk == 1)
	_check("Silk plays an effect", _reacted(piece, events, "chrysalis_silk", rules.view(combat)))

	# Another turn: Heavy.
	for enemy in combat.enemies:
		enemy["slumber"] = true
	_run(rules, combat, piece, {"type": "end"})
	current = rules.view(combat)
	_check("after two turns the cards show Heavy", _keys(piece, current) == ["heavy", "heavy", "dream"])

	# Hatch the first: it leaves the branch, the others move along, and the split plays.
	var before := _fx_count(piece)
	var start: int = combat.events.size()
	rules.dispatch(combat, {"type": "hatch", "slot": 0})
	piece.show_state(rules.view(combat))
	_check("the hatched cocoon leaves the branch", piece.cocoons.size() == 2 and not piece.cocoons.has(int(jab.uid)))
	_check("the next cocoon moves to the first thread", piece.spots[int(guard.uid)] == 0)
	_check("the hatched cocoon is remembered for its effect", piece.gone.has(int(jab.uid)))
	piece.play_events(combat.events.slice(start), rules.view(combat))
	_check("the hatch splits the cocoon and a moth flies out", _fx_count(piece) >= before + 3)
	_check("the remembered cocoon is used up", not piece.gone.has(int(jab.uid)))

	# Under Reduce motion a hatch keeps to a ring and a glow.
	piece.still = true
	before = piece.fx.get_children().filter(func(node): return node is TextureRect).size()
	start = combat.events.size()
	rules.dispatch(combat, {"type": "hatch", "slot": 0})
	piece.show_state(rules.view(combat))
	piece.play_events(combat.events.slice(start), rules.view(combat))
	_check("Reduce motion adds no flying pieces", piece.fx.get_children().filter(func(node): return node is TextureRect).size() == before)
	_check("one cocoon left", piece.cocoons.size() == 1)

	# Lullaby ages the last one to Ghost while it still hangs.
	piece.still = false
	combat.energy = 6
	var lullaby := _give(rules, combat, "lullaby")
	events = _run(rules, combat, piece, {"type": "play", "uid": lullaby.uid})
	current = rules.view(combat)
	_check("ageing plays an effect", _reacted(piece, events, "chrysalis_age", current))
	_check("the dream keeps its dark shell at Ghost", _keys(piece, current) == ["dream"] and current.chrysalis.slots[0].form == "ghost")

	# A new fight with no Chrysalis state clears the branch.
	piece.show_state({"chrysalis": {"slots": [], "silk": 0, "can_wrap": false}, "result": null})
	_check("an empty state clears every cocoon", piece.cocoons.is_empty() and piece.silk_label.text == "0")
	_check("other events are ignored", not piece.play_event({"kind": "damage"}, current, 0))

	print("Chrysalis board checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures else 0)
