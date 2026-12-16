extends RefCounted

# Turns the events of one accepted command into timed sound cues for the
# campaign combat screen. It only reads events and the copies it is handed, so
# sound can never change a fight. Each cue is {"at": seconds, "sound": name},
# where the name is one slice_audio.gd knows: a generic sound such as
# "hit_light", a game sound such as "card_exhaust", or one enemy's own voice,
# "enemy:<slug>:<cue>", which falls back to a generic sound when its file is
# missing.
const Bank = preload("res://scripts/slice/slice_audio.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const HIT_SPACING := 0.16
const IMPACT_TIME := 0.2
const HEAVY_HIT := 10
# A command that resolves dozens of events plays at most this many generic
# cues, so a long chain does not turn into noise.
const MAX_CUES := 14
# Enemy voices and quiet layers (hero flavors, energy, heartbeat) have their own
# smaller cap, so they never crowd out the impacts and are never drowned out.
const MAX_VOICES := 8
# Below this share of maximum HP the heartbeat warns the player.
const LOW_HP := 0.3
# Logged by an enemy's move when it spends the turn on something other than a
# strike or a guard.
const CAST_EVENTS := ["lull", "pilfer", "muster", "pour_mantle", "fuse", "refire", "spill", "ward_link",
	"recover", "siphon", "draft_guard", "verdict", "requiem_silenced", "stoke"]
const HERO_FLAVORS := {"bellkeeper": "hero_bellkeeper", "glasswright": "hero_glasswright",
	"mothbinder": "hero_mothbinder", "starreader": "hero_starreader"}

static func enemy_cue(display_name: String, cue: String) -> String:
	return "enemy:%s:%s" % [Bank.slug(display_name), cue]

# The intro of an elite or boss fight: the strongest enemy announces itself.
# Other rooms are silent here.
static func intro_cues(foes: Array, room_kind: String) -> Array:
	if room_kind not in ["elite", "boss", "trial"] or foes.is_empty():
		return []
	var leader: Dictionary = foes[0]
	for foe in foes:
		if int(foe.get("maxHp", 0)) > int(leader.get("maxHp", 0)):
			leader = foe
	return cues({"type": "start"}, [{"kind": "intro", "actor": str(leader.name)}], "")

# context may hold:
#   "foes": the enemies as rules.view() showed them before the command (name, hp, intent)
#   "hero": the hero's character id, for the card-play flavor
#   "piles_before", "piles_after": {"hand": [uids], "draw": count, "discard": count}
#   "hp_before", "hp", "max_hp": the hero's health around the command
static func cues(command: Dictionary, events: Array, player_name: String, context := {}) -> Array:
	var found: Array = []
	var voices: Array = []
	var packets := 0
	var ending: bool = command.get("type", "") == "end"
	if ending:
		found.append({"at": 0.0, "sound": "enemy_turn"})
	# Enemies that meant to spend this turn on something other than a strike or a guard.
	var casting := {}
	if ending:
		for foe in context.get("foes", []):
			if not foe is Dictionary or not foe.get("intent") is Dictionary:
				continue
			var move: String = str(foe.intent.get("kind", ""))
			if int(foe.get("hp", 1)) > 0 and not move.is_empty() and move not in Rules.ATTACK_MOVES \
					and move not in ["block", "brace"]:
				casting[str(foe.name)] = move
	var cast_done := {}
	var hurt_done := {}
	var block_done := {}
	var attack_count := {}
	var last_attacker := ""
	var turn_at := -1.0
	var last_impact := 0.0
	for event in events:
		var at := packets * HIT_SPACING
		var actor: String = str(event.get("actor", ""))
		var is_foe := not actor.is_empty() and actor != player_name
		if event.kind != "damage":
			last_attacker = ""
		match event.kind:
			"play":
				found.append({"at": at, "sound": "card_play"})
				var flavor: String = HERO_FLAVORS.get(str(context.get("hero", "")), "")
				if not flavor.is_empty():
					voices.append({"at": at + 0.03, "sound": flavor})
			"potion":
				found.append({"at": at, "sound": "buff"})
				voices.append({"at": at, "sound": "potion_throw" if int(event.get("target", -1)) >= 0 else "potion_drink"})
			"damage":
				var impact := at + IMPACT_TIME
				last_impact = impact
				packets += 1
				var source: String = str(event.get("source", ""))
				var target := int(event.get("target", 0))
				var ticking: bool = event.has("status")
				if ticking:
					# Poison, Scorch and other damage over time tick instead of striking.
					found.append({"at": impact, "sound": "status_tick"})
				elif int(event.amount) == 0 and int(event.get("absorbed", 0)) > 0:
					found.append({"at": impact, "sound": "block_hit"})
				elif int(event.amount) >= HEAVY_HIT:
					found.append({"at": impact, "sound": "hit_heavy"})
				elif int(event.amount) > 0:
					found.append({"at": impact, "sound": "hit_light"})
				if not ticking and target < 0 and not source.is_empty() and source != player_name:
					# One wind-up per strike: the hits of a multi-hit attack are one packet.
					if source != last_attacker and int(attack_count.get(source, 0)) < 2:
						voices.append({"at": at, "sound": enemy_cue(source, "attack")})
						attack_count[source] = int(attack_count.get(source, 0)) + 1
					last_attacker = source
				elif not ticking and target >= 0 and source == player_name and is_foe and int(event.amount) > 0 \
						and not hurt_done.has(actor):
					hurt_done[actor] = true
					voices.append({"at": impact, "sound": enemy_cue(actor, "hurt")})
			"death":
				if is_foe:
					voices.append({"at": last_impact + 0.08, "sound": enemy_cue(actor, "death")})
			"block":
				if actor == player_name and int(event.get("amount", 0)) > 0:
					found.append({"at": at, "sound": "block_gain"})
				elif is_foe and int(event.get("amount", 0)) > 0 and not block_done.has(actor):
					block_done[actor] = true
					voices.append({"at": at, "sound": enemy_cue(actor, "block")})
			"heal":
				found.append({"at": at, "sound": "heal"})
			"status":
				var helps: bool = int(event.get("amount", 0)) > 0 and actor == player_name
				found.append({"at": at, "sound": "buff" if helps else "debuff"})
				if ending and int(event.get("amount", 0)) > 0:
					var caster := ""
					if actor == player_name:
						# A debuff lands on the hero: the next enemy that meant to cast it.
						var key: String = str(event.get("key", ""))
						for name in casting:
							if not cast_done.has(name) and (casting[name] == key or (casting[name] == "sear" and key == "scorch")):
								caster = name
								break
					elif casting.has(actor):
						caster = actor
					if not caster.is_empty() and not cast_done.has(caster):
						cast_done[caster] = true
						voices.append({"at": at, "sound": enemy_cue(caster, "cast")})
			"relic":
				found.append({"at": at, "sound": "power"})
			"move":
				if event.get("to", "") == "exhaust":
					found.append({"at": at, "sound": "card_exhaust"})
			"draw":
				if int(event.get("amount", 0)) > 0:
					found.append({"at": at, "sound": "card_draw"})
			"energy":
				if int(event.get("amount", 0)) > 0:
					voices.append({"at": at, "sound": "energy_gain"})
			"turn_poison":
				found.append({"at": at, "sound": "status_tick"})
			"intro":
				if is_foe:
					voices.append({"at": at, "sound": enemy_cue(actor, "intro")})
			"turn":
				turn_at = packets * HIT_SPACING + IMPACT_TIME + 0.15
				found.append({"at": turn_at - 0.06, "sound": "turn_start"})
				found.append({"at": turn_at, "sound": "turn_bell"})
				voices.append({"at": turn_at + 0.3, "sound": "energy_gain"})
			_:
				if is_foe and event.kind in CAST_EVENTS and not cast_done.has(actor):
					cast_done[actor] = true
					voices.append({"at": at, "sound": enemy_cue(actor, "cast")})
	_pile_cues(found, ending, turn_at, packets * HIT_SPACING, context)
	_heartbeat(voices, ending, turn_at, last_impact, context)
	var kept := _cap(found, MAX_CUES)
	kept.append_array(_cap(voices, MAX_VOICES))
	return _in_time(kept)

# Draws, reshuffles and discards are read from the piles around the command.
static func _pile_cues(found: Array, ending: bool, turn_at: float, end_at: float, context: Dictionary) -> void:
	var before: Dictionary = context.get("piles_before", {})
	var after: Dictionary = context.get("piles_after", {})
	if before.is_empty() or after.is_empty():
		return
	var old_hand: Array = before.get("hand", [])
	var new_hand: Array = after.get("hand", [])
	var drawn := new_hand.filter(func(uid): return not old_hand.has(uid)).size()
	var at := turn_at + 0.4 if turn_at >= 0.0 else end_at + 0.1
	var sounds := found.map(func(cue): return cue.sound)
	if ending and old_hand.any(func(uid): return not new_hand.has(uid)):
		found.append({"at": 0.05, "sound": "card_discard"})
	if drawn > int(before.get("draw", 0)) and int(before.get("discard", 0)) + (old_hand.size() if ending else 0) > 0:
		# More cards came in than the draw pile held: the discard was shuffled back.
		found.append({"at": maxf(0.0, at - 0.2), "sound": "shuffle"})
	if drawn > 0 and not sounds.has("card_draw"):
		found.append({"at": at, "sound": "card_draw"})

# The heartbeat sounds when the hero falls under the line, and again at the
# start of each turn spent under it.
static func _heartbeat(voices: Array, ending: bool, turn_at: float, last_impact: float, context: Dictionary) -> void:
	if not context.has("hp") or int(context.get("max_hp", 0)) <= 0:
		return
	var line: float = LOW_HP * int(context.max_hp)
	var hp := int(context.hp)
	if hp <= 0 or hp > line:
		return
	if int(context.get("hp_before", hp)) > line:
		voices.append({"at": last_impact + 0.35, "sound": "low_hp"})
	elif ending and turn_at >= 0.0:
		voices.append({"at": turn_at + 0.55, "sound": "low_hp"})

# Keeps the first cue of each sound, then fills up in order, so a long chain
# still sounds every kind of thing that happened.
static func _cap(found: Array, limit: int) -> Array:
	var kept: Array = []
	var seen := {}
	for cue in found:
		if not seen.has(cue.sound) and kept.size() < limit:
			seen[cue.sound] = true
			kept.append(cue)
	for cue in found:
		if kept.size() >= limit:
			break
		if not kept.has(cue):
			kept.append(cue)
	return _in_time(kept)

# A stable sort by time: cues at the same moment keep the order they were
# found in, generic sounds before the voices layered on them.
static func _in_time(list: Array) -> Array:
	var sorted: Array = []
	for cue in list:
		var index := sorted.size()
		while index > 0 and sorted[index - 1].at > cue.at:
			index -= 1
		sorted.insert(index, cue)
	return sorted
