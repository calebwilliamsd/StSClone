extends RefCounted

const Run = preload("res://scripts/act_run.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Content = preload("res://scripts/game_content.gd")
const Characters = preload("res://scripts/characters.gd")

static func take(run: RefCounted, combat_commands: Array = []) -> Dictionary:
	var snapshot := {
		"version": run.state.version, "seed": run.state.seed, "act_count": run.state.actCount,
		"difficulty": run.state.difficulty, "starting_deck": run.initial_deck.duplicate(true),
		"decisions": run.journal.duplicate(true),
		"combat": combat_commands.duplicate(true) if run.state.phase == "combat" else []
	}
	if run.state.has("character"):
		snapshot["character"] = run.state.character
	return snapshot

static func restore(snapshot: Dictionary) -> Dictionary:
	var version: Variant = snapshot.get("version")
	if not _range(version, Run.LEGACY_VERSION, Run.VERSION):
		return _fail("This run uses a different campaign version.")
	if not _range(snapshot.get("seed"), 0, Run.UINT32_MASK) \
			or not _range(snapshot.get("act_count"), 1, Campaign.ACTS.size()) \
			or not _range(snapshot.get("difficulty"), 0, Campaign.oath_count(version) - 1):
		return _fail("Run settings are invalid.")
	var deck: Variant = snapshot.get("starting_deck")
	var character: Variant = snapshot.get("character") if version >= Run.CHARACTER_VERSION else Characters.BELLKEEPER
	if not Characters.available_in(character, version):
		return _fail("The saved character is invalid.")
	if not _valid_deck(deck, character, version):
		return _fail("The saved starting deck is invalid.")
	var entries: Variant = snapshot.get("decisions")
	var pending: Variant = snapshot.get("combat")
	if not entries is Array or not pending is Array:
		return _fail("Saved decisions are missing.")

	var run := Run.new(snapshot.seed, deck, snapshot.act_count, snapshot.difficulty, version, character)
	var rules := Rules.new(Content.cards(version))
	for entry in entries:
		var result := _apply(run, rules, entry)
		if not result.ok:
			return _fail("Saved decision %d could not be replayed. %s" % [run.journal.size() + 1, result.reason])
	var battle := {}
	if run.state.phase == "combat":
		battle = _battle_replay(run, rules, pending)
		if battle.is_empty():
			return _fail("The active fight could not be restored.")
	elif not pending.is_empty():
		return _fail("There is no active fight for the saved combat commands.")
	return {"ok": true, "run": run, "combat": battle}

static func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}

static func _range(value: Variant, low: int, high: int) -> bool:
	return value is int and value >= low and value <= high

static func _valid_deck(deck: Variant, character: String, version: int) -> bool:
	if not deck is Array or deck.is_empty():
		return false
	var cards := Content.cards(version)
	for entry in deck:
		var id: Variant = entry if entry is String else entry.get("card") if entry is Dictionary else null
		if not cards.has(id) or not Characters.can_use_card(cards[id], character) \
				or cards[id].get("introduced_in", 0) > version or cards[id].get("combat_only", false):
			return false
		if entry is Dictionary and (not entry.get("upgraded", false) is bool \
				or (entry.get("upgraded", false) and not cards[id].has("upgrade"))):
			return false
	return true

static func _battle_replay(run: RefCounted, rules: RefCounted, commands: Array) -> Dictionary:
	if run.state.phase != "combat":
		return {}
	var state: Dictionary = rules.start(run.combat_options())
	for command in commands:
		if not command is Dictionary or not rules.dispatch(state, command).ok:
			return {}
	return state

static func _apply(run: RefCounted, rules: RefCounted, entry: Variant) -> Dictionary:
	if not entry is Dictionary or not entry.get("kind") is String or not entry.get("args") is Array:
		return _fail("Malformed decision.")
	var args: Array = entry.args
	match entry.kind:
		"enter", "reward", "boss_reward", "gift", "relic":
			if args.size() != 1 or not args[0] is String:
				return _fail("Expected one choice.")
			match entry.kind:
				"enter": return run.enter(args[0])
				"reward": return run.choose_reward(args[0])
				"boss_reward": return run.choose_boss_reward(args[0])
				"gift": return run.choose_gift(args[0])
				"relic": return run.choose_relic(args[0])
		"event":
			if args.size() == 1 and args[0] is String:
				return run.choose_event(args[0])
			if args.size() == 2 and args[0] is String and args[1] is int and args[1] >= 0:
				return run.choose_event(args[0], args[1])
			return _fail("Expected an event choice and an optional selection index.")
		"rest", "shop":
			if args.size() != 2 or not args[0] is String or not args[1] is int:
				return _fail("Expected a choice and an index.")
			return run.choose_rest(args[0], args[1]) if entry.kind == "rest" else run.shop_action(args[0], args[1])
		"discard_potion":
			if args.size() != 1 or not args[0] is int:
				return _fail("Expected a potion slot.")
			return run.discard_potion(args[0])
		"trial":
			if args.size() != 1 or not args[0] is bool:
				return _fail("Expected the Underworks choice.")
			return run.choose_trial(args[0])
		"finish_combat":
			if args.size() != 1 or not args[0] is Array:
				return _fail("Expected combat commands.")
			var battle := _battle_replay(run, rules, args[0])
			if battle.is_empty() or battle.result == null:
				return _fail("The fight did not finish.")
			return run.finish_combat(battle)
		"treasure", "continue", "advance_act", "reward_potion":
			if not args.is_empty():
				return _fail("Unexpected choice arguments.")
			match entry.kind:
				"treasure": return run.claim_treasure()
				"continue": return run.continue_route()
				"advance_act": return run.advance_act()
				"reward_potion": return run.claim_reward_potion()
	return _fail("Unknown saved decision.")
