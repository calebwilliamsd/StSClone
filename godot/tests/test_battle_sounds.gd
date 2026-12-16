extends SceneTree

# Campaign combat sounds: each kind of event maps to the right sound at the
# right moment, long chains are capped, and real fights only ask for sounds
# that exist.
const BattleSounds = preload("res://scripts/battle_sounds.gd")
const Audio = preload("res://scripts/slice/slice_audio.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Slice = preload("res://scripts/slice/slice_battle.gd")
const EXPECTED_CHECKS := 11

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_exercise")

func _sounds(cues: Array) -> Array:
	return cues.map(func(cue): return cue.sound)

func _exercise() -> void:
	var play := {"type": "play"}
	var cues := BattleSounds.cues(play, [
		{"kind": "play", "card": "Strike"},
		{"kind": "damage", "actor": "Foe", "target": 0, "amount": 12, "absorbed": 0},
		{"kind": "damage", "actor": "Foe", "target": 0, "amount": 3, "absorbed": 2},
		{"kind": "damage", "actor": "Foe", "target": 0, "amount": 0, "absorbed": 5}], "Hero")
	_check("a played card sounds first, at once", cues[0] == {"at": 0.0, "sound": "card_play"})
	_check("a hit of 10 or more is heavy, at the first impact", cues[1].sound == "hit_heavy" and is_equal_approx(cues[1].at, BattleSounds.IMPACT_TIME))
	_check("smaller hits are light and a fully blocked hit sounds the Block",
		cues[2].sound == "hit_light" and cues[3].sound == "block_hit")
	_check("hits are spaced in order", cues[3].at > cues[2].at and cues[2].at > cues[1].at)

	cues = BattleSounds.cues({"type": "end"}, [
		{"kind": "block", "actor": "Foe", "amount": 6},
		{"kind": "damage", "actor": "Hero", "target": -1, "amount": 7, "absorbed": 0},
		{"kind": "status", "actor": "Hero", "amount": -1},
		{"kind": "turn", "turn": 2}], "Hero")
	_check("ending the turn starts with the enemy turn sound", cues[0].sound == "enemy_turn")
	_check("enemy Block is silent, a debuff on the hero sounds as one",
		not _sounds(cues).has("block_gain") and _sounds(cues).has("debuff"))
	var bell: Array = cues.filter(func(cue): return cue.sound == "turn_bell")
	_check("the new turn bell rings after every enemy action", bell.size() == 1 and cues.all(func(cue):
		return cue.sound not in ["enemy_turn", "hit_light", "debuff"] or cue.at < bell[0].at))

	var chain: Array = [{"kind": "play", "card": "Flurry"}]
	for i in range(40):
		chain.append({"kind": "damage", "actor": "Foe", "target": 0, "amount": 2, "absorbed": 0})
	chain.append({"kind": "heal", "actor": "Hero", "amount": 3})
	cues = BattleSounds.cues(play, chain, "Hero")
	_check("a long chain is capped", cues.size() == BattleSounds.MAX_CUES)
	_check("and still sounds every kind of event in it", _sounds(cues).has("heal") and _sounds(cues).has("card_play"))

	# Real fights: every cue names a sound the player knows.
	var rules := Rules.new()
	var unknown := {}
	var total := 0
	for fight_seed in range(1, 21):
		var combat: Dictionary = rules.start({"seed": fight_seed, "deck": Slice.DECK.duplicate(),
			"encounter": ["sexton", "carillon", Slice.ENCOUNTER][fight_seed % 3]})
		if combat.is_empty():
			break
		for step in range(60):
			if combat.result != null:
				break
			var start: int = combat.events.size()
			var command := {"type": "end"}
			for uid in combat.piles.hand.map(func(card): return card.uid):
				var attempt := {"type": "play", "uid": uid, "target": 0}
				if rules.dispatch(combat, attempt).ok:
					command = attempt
					break
			if command.type == "end":
				rules.dispatch(combat, command)
			for cue in BattleSounds.cues(command, combat.events.slice(start), combat.player.name):
				total += 1
				if not Audio.VOLUMES.has(cue.sound) and not Audio.SFX_VOLUMES.has(cue.sound) \
						and not cue.sound.begins_with("enemy:"):
					unknown[cue.sound] = true
	_check("real fights produce sounds", total > 200)
	_check("every sound real fights ask for exists", unknown.is_empty())

	_check("battle sound check count", checks == EXPECTED_CHECKS)
	print("Battle sound checks: %d total, %d failed (%d cues from real fights)" % [checks, failures, total])
	quit(1 if failures > 0 else 0)
