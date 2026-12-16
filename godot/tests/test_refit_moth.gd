extends SceneTree

# Checks the Mothbinder's refit relics (version 138), each in a real Chrysalis fight: Moth Spindle (the new starter),
# Cocoon Pin, Broad Loom and Night Bloom.

const Rules = preload("res://scripts/combat_rules.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")
const Refit = preload("res://scripts/refit_relics.gd")
const Lab = preload("res://scripts/combat_lab.gd")
const Policy = preload("res://tests/tactical_policy.gd")
const Piece = preload("res://scripts/board_chrysalis.gd")

const DECK := ["wingJab", "wingJab", "wingJab", "wingJab", "wingJab",
	"silkGuard", "silkGuard", "silkGuard", "silkGuard", "silkGuard"]

var failures := 0
var passes := 0

func _check(ok: bool, label: String) -> void:
	if ok:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)

# A Chrysalis fight with these relics. Silk is cleared so each wrap below is paid unless a check adds Silk.
func _fight(rules: Rules, relics: Array, keep_silk := false) -> Dictionary:
	var state: Dictionary = rules.start({"seed": 7, "encounter": "rookery", "deck": DECK, "relics": relics,
		"potions": [], "hp": 50, "maxHp": 62, "character": Characters.MOTHBINDER})
	for enemy in state.enemies:
		enemy.hp = 200
		enemy.maxHp = 200
	if not keep_silk:
		state.chrysalis.silk = 0
	return state

func _give(rules: Rules, state: Dictionary, card_id: String) -> Dictionary:
	var instance: Dictionary = rules._add_card(state, card_id, false)
	state.piles.hand.append(instance)
	return instance

func _wrap(rules: Rules, state: Dictionary, card_id := "wingJab") -> bool:
	return rules.dispatch(state, {"type": "wrap", "uid": _give(rules, state, card_id).uid}).ok

func _living(state: Dictionary) -> int:
	for index in range(state.enemies.size()):
		if state.enemies[index].hp > 0:
			return index
	return -1

func _play(rules: Rules, state: Dictionary, instance: Dictionary) -> bool:
	var aim: Variant = null
	if rules._needs_target(rules._card_of(instance).effects, ""):
		aim = _living(state)
	return rules.dispatch(state, {"type": "play", "uid": instance.uid, "target": aim}).ok

# Ends the turn with every enemy asleep, so the hero takes no damage and the Chrysalis ages once.
func _quiet_turn(rules: Rules, state: Dictionary) -> void:
	for enemy in state.enemies:
		enemy["slumber"] = true
	rules.dispatch(state, {"type": "end"})

func _relic_events(state: Dictionary, id: String) -> int:
	return state.events.filter(func(event): return event.kind == "relic" and event.id == id).size()

func _view_relic(rules: Rules, state: Dictionary, id: String) -> Dictionary:
	for relic in rules.view(state).relics:
		if relic.id == id:
			return relic
	return {}

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var rules := Rules.new()
	_check(rules.validation_error.is_empty(), "content validates: " + str(rules.validation_error))
	_content_checks()
	_spindle_checks(rules)
	_pin_checks(rules)
	_loom_checks(rules)
	_bloom_checks(rules)
	_policy_checks(rules)
	_board_checks(rules)
	print("test_refit_moth: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

func _content_checks() -> void:
	var relics := Content.relics()
	for id in ["mothSpindle", "cocoonPin", "broadLoom", "nightBloom"]:
		_check(relics.has(id) and relics[id].get("character") == Characters.MOTHBINDER, id + " is a Mothbinder relic")
		_check(relics[id].get("introduced_in") == Characters.RELIC_REFIT_VERSION, id + " arrives at version 138")
	_check(relics.mothSpindle.get("starter_only", false), "Moth Spindle is a starting relic")
	_check(Characters.starting_relics(Characters.MOTHBINDER, Characters.RELIC_REFIT_VERSION) == ["mothSpindle"],
		"the Mothbinder starts with Moth Spindle from version 138")
	_check(Characters.starting_relics(Characters.MOTHBINDER, Characters.RELIC_REFIT_VERSION - 1) == ["spindleCharm"],
		"older runs keep Spindle Charm")
	_check(Characters.profile(Characters.MOTHBINDER).max_hp == 62, "the Mothbinder's max HP is unchanged")

func _spindle_checks(rules: Rules) -> void:
	# The first paid wrap costs nothing in the end: 1 Energy out, 1 back.
	var state := _fight(rules, ["mothSpindle"])
	state.energy = 3
	_check(not _view_relic(rules, state, "mothSpindle").used, "Moth Spindle starts ready")
	_check(_wrap(rules, state) and state.energy == 3, "the first wrap gives back its Energy: %d" % state.energy)
	_check(_relic_events(state, "mothSpindle") == 1 and state.relicUsed.mothSpindle, "Moth Spindle flashes and is spent")
	_check(_view_relic(rules, state, "mothSpindle").used, "the view shows Moth Spindle spent")
	state.chrysalis.silk = 1
	_check(_wrap(rules, state) and state.energy == 3, "the second wrap gives nothing back")
	_quiet_turn(rules, state)
	state.energy = 3
	_check(_wrap(rules, state) and state.energy == 2, "a later turn's wrap gives nothing back")
	_check(_relic_events(state, "mothSpindle") == 1, "Moth Spindle pays once a fight")

	# A Silk wrap gains the Energy outright, the opening fight's spare Silk included.
	state = _fight(rules, ["mothSpindle"], true)
	var energy: int = state.energy
	_check(_wrap(rules, state) and state.energy == energy + 1 and state.chrysalis.silk == 0, "a Silk wrap gains 1 Energy")

	# A card that wraps itself counts as a wrap.
	state = _fight(rules, ["mothSpindle"])
	state.energy = 3
	_check(_play(rules, state, _give(rules, state, "hibernate")) and state.chrysalis.slots.size() == 1, "Hibernate wraps itself")
	_check(state.energy == 3 and state.relicUsed.mothSpindle, "a self-wrap pays Moth Spindle: %d" % state.energy)

	# A Net wraps a Stolen Dream, which counts as a wrap too.
	state = _fight(rules, ["mothSpindle"])
	state.energy = 3
	var aim := -1
	for index in range(state.enemies.size()):
		var damage := rules.net_damage(state, index)
		if damage >= 0 and damage <= 24:
			aim = index
	_check(aim >= 0, "an enemy attack fits a Net")
	if aim >= 0:
		var net := _give(rules, state, "dreamcatcher")
		_check(rules.dispatch(state, {"type": "play", "uid": net.uid, "target": aim}).ok, "Dreamcatcher nets an attack")
		_check(state.chrysalis.slots.size() == 1 and state.energy == 3, "a Net pays Moth Spindle: %d" % state.energy)

	# Without the relic, nothing comes back.
	state = _fight(rules, [])
	state.energy = 3
	_check(_wrap(rules, state) and state.energy == 2, "no relic, no Energy back")
	# Spindle Charm stays a Follow relic for older runs and does nothing for a wrap.
	state = _fight(rules, ["spindleCharm"])
	state.energy = 3
	_check(_wrap(rules, state) and state.energy == 2 and not state.relicUsed.spindleCharm, "Spindle Charm ignores wraps")

func _pin_checks(rules: Rules) -> void:
	var state := _fight(rules, ["cocoonPin"])
	state.energy = 3
	_wrap(rules, state)
	var block: int = state.player.block
	_check(_relic_events(state, "cocoonPin") == 0, "Cocoon Pin waits for a hatch")
	_quiet_turn(rules, state)
	block = state.player.block
	_check(rules.dispatch(state, {"type": "hatch", "slot": 0}).ok and state.player.block == block + 3,
		"a hatch gives 3 Block: %d -> %d" % [block, state.player.block])
	_check(_relic_events(state, "cocoonPin") == 1, "Cocoon Pin flashes on the hatch")
	# Every hatch pays, many in one turn: Metamorphosis hatches three at once.
	state = _fight(rules, ["cocoonPin"])
	state.energy = 3
	state.chrysalis.silk = 2
	for _wrapped in range(3):
		_wrap(rules, state)
	state.energy = 3
	block = state.player.block
	_check(_play(rules, state, _give(rules, state, "metamorphosis")) and state.chrysalis.slots.is_empty(), "Metamorphosis hatches all")
	_check(state.player.block == block + 9 and _relic_events(state, "cocoonPin") == 3, "three hatches give 9 Block")
	# A Ghost that hatches by itself at the start of the turn pays too.
	state = _fight(rules, ["cocoonPin"])
	state.energy = 3
	_wrap(rules, state, "silkGuard")
	for _turn in range(3):
		_quiet_turn(rules, state)
	_check(state.chrysalis.slots.is_empty() and state.player.block >= 3 and _relic_events(state, "cocoonPin") == 1,
		"a Ghost's own hatch gives Block: %d" % state.player.block)
	# Without the relic a hatch gives no Block.
	state = _fight(rules, [])
	state.energy = 3
	_wrap(rules, state)
	_quiet_turn(rules, state)
	block = state.player.block
	rules.dispatch(state, {"type": "hatch", "slot": 0})
	_check(state.player.block == block, "no relic, no Block from a hatch")

func _loom_checks(rules: Rules) -> void:
	var state := _fight(rules, ["broadLoom"])
	_check(rules.chrysalis_size(state) == 4 and rules.view(state).chrysalis.size == 4, "Broad Loom: the Chrysalis holds 4")
	state.energy = 3
	state.chrysalis.silk = 3
	for _wrapped in range(4):
		_check(_wrap(rules, state), "Broad Loom wrap %d" % (_wrapped + 1))
	_check(state.chrysalis.slots.size() == 4, "four cards wrapped")
	_check(not _wrap(rules, state), "a fifth does not fit")
	state.chrysalis.silk = 1
	_check(not rules.view(state).chrysalis.can_wrap, "a full four-slot Chrysalis shows no wrap ready")
	state.chrysalis.slots.pop_back()
	_check(rules.view(state).chrysalis.can_wrap, "with the fourth slot free a wrap is ready")
	# A card that wraps itself and a Net use the fourth slot too.
	_check(_play(rules, state, _give(rules, state, "hibernate")) and state.chrysalis.slots.size() == 4,
		"a self-wrap fills the fourth slot")
	# Lab text shows four places.
	state.chrysalis.slots.pop_back()
	var text: String = Lab.chrysalis_text(rules.view(state).chrysalis)
	_check(text.count("·") >= 1 and text.split("\n")[0].count("(") == 3, "the lab text shows the empty fourth place: " + text)
	# Without the relic it holds 3.
	state = _fight(rules, [])
	_check(rules.chrysalis_size(state) == 3 and rules.view(state).chrysalis.size == 3, "without Broad Loom the Chrysalis holds 3")
	state.energy = 3
	state.chrysalis.silk = 3
	for _wrapped in range(3):
		_wrap(rules, state)
	_check(not _wrap(rules, state), "a fourth card does not fit without Broad Loom")

func _bloom_checks(rules: Rules) -> void:
	var state := _fight(rules, ["nightBloom"])
	state.energy = 3
	state.chrysalis.silk = 2
	for _wrapped in range(3):
		_wrap(rules, state)
	_quiet_turn(rules, state)
	_check(state.energy == Rules.START_ENERGY + 1 and _relic_events(state, "nightBloom") == 1,
		"a full Chrysalis at the turn start gives 1 Energy: %d" % state.energy)
	_quiet_turn(rules, state)
	_check(state.energy == Rules.START_ENERGY + 1 and _relic_events(state, "nightBloom") == 2, "it pays every turn the Chrysalis is full")
	# Not full: nothing.
	state = _fight(rules, ["nightBloom"])
	state.energy = 3
	state.chrysalis.silk = 1
	for _wrapped in range(2):
		_wrap(rules, state)
	_quiet_turn(rules, state)
	_check(state.energy == Rules.START_ENERGY and _relic_events(state, "nightBloom") == 0, "two of three slots give nothing")
	# With Broad Loom every slot means four.
	state = _fight(rules, ["nightBloom", "broadLoom"])
	state.energy = 3
	state.chrysalis.silk = 2
	for _wrapped in range(3):
		_wrap(rules, state)
	_quiet_turn(rules, state)
	_check(state.energy == Rules.START_ENERGY and _relic_events(state, "nightBloom") == 0, "with Broad Loom three cards are not full")
	state.chrysalis.silk = 1
	_wrap(rules, state)
	_quiet_turn(rules, state)
	_check(state.energy == Rules.START_ENERGY + 1 and _relic_events(state, "nightBloom") == 1, "with Broad Loom four cards are full")
	# The Chrysalis is read before a Ghost hatches out of it.
	state = _fight(rules, ["nightBloom"])
	state.energy = 3
	state.chrysalis.silk = 2
	for _wrapped in range(3):
		_wrap(rules, state)
	state.chrysalis.slots[0].age = 2
	_quiet_turn(rules, state)
	_check(state.chrysalis.slots.size() == 2 and state.energy == Rules.START_ENERGY + 1, "a Ghost hatching at the turn start still counts as full")

func _policy_checks(rules: Rules) -> void:
	# With Moth Spindle ready and Silk to pay, the bot wraps before it plays.
	var state := _fight(rules, ["mothSpindle"], true)
	var action: Dictionary = Policy.choose(rules.view(state))
	_check(action.get("type") == "wrap", "the bot wraps first while Moth Spindle is ready: " + str(action))
	rules.dispatch(state, action)
	_check(state.relicUsed.mothSpindle, "the bot's wrap spends Moth Spindle")
	action = Policy.choose(rules.view(state))
	_check(action.get("type") != "wrap", "after that the bot plays before it wraps: " + str(action))
	# Without Silk the early wrap would only break even, so the bot plays first.
	state = _fight(rules, ["mothSpindle"])
	action = Policy.choose(rules.view(state))
	_check(action.get("type") == "play", "with no Silk the bot plays first: " + str(action))

# The board piece hangs a fourth cocoon on its own thread with Broad Loom, and keeps three threads without it.
func _board_checks(rules: Rules) -> void:
	var piece = Piece.new()
	root.add_child(piece)
	piece.still = true
	piece.size = Vector2(232, 168)
	var state := _fight(rules, [])
	piece.show_state(rules.view(state))
	_check(not piece.extra_thread.visible and piece.slot_count == 3, "three threads without Broad Loom")
	piece.queue_free()

	piece = Piece.new()
	root.add_child(piece)
	piece.still = true
	piece.size = Vector2(232, 168)
	state = _fight(rules, ["broadLoom"])
	piece.show_state(rules.view(state))
	_check(piece.extra_thread.visible and piece.slot_count == 4, "Broad Loom spins a fourth thread")
	state.energy = 3
	state.chrysalis.silk = 3
	for _wrapped in range(3):
		_wrap(rules, state)
	piece.show_state(rules.view(state))
	_check(piece._ready_spot == 3, "the fourth thread glows while a wrap is ready")
	_wrap(rules, state)
	var shown: Dictionary = rules.view(state)
	piece.show_state(shown)
	var fourth: int = int(shown.chrysalis.slots[3].uid)
	_check(piece.cocoons.size() == 4 and piece.spots.get(fourth) == 3, "four cocoons hang")
	_check(piece.cocoons[fourth].position == Piece.top_of(3) and Piece.spot_of(3) == Piece.EXTRA_SPOT,
		"the fourth cocoon hangs from the new thread")
	# The painted cocoons fill the middle two thirds of their box (the widest, Heavy, is 42 of 64 pixels).
	var right_edge: float = Piece.spot_of(3).x + 21.0
	_check(right_edge <= 232.0, "the fourth cocoon stays inside the panel: %.1f" % right_edge)
	_check(piece.cocoons[fourth].get_index() < piece.cocoons[int(shown.chrysalis.slots[2].uid)].get_index(),
		"the fourth cocoon hangs behind the third")
	_check(piece._ready_spot == -1, "a full four-slot Chrysalis shows no ready thread")
	# When an earlier card hatches the rest slide along, and the fourth thread is free again.
	_quiet_turn(rules, state)
	rules.dispatch(state, {"type": "hatch", "slot": 0})
	shown = rules.view(state)
	piece.show_state(shown)
	_check(piece.cocoons.size() == 3 and piece.spots.get(fourth) == 2, "the fourth cocoon slides onto the third thread")
	piece.queue_free()
