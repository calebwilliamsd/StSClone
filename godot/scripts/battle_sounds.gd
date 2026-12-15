extends RefCounted

# Turns the events of one accepted command into timed sound cues for the
# campaign combat screen. It only reads events, so sound can never change a
# fight. Each cue is {"at": seconds, "sound": name from slice_audio.gd}.
const HIT_SPACING := 0.16
const IMPACT_TIME := 0.2
const HEAVY_HIT := 10
# A command that resolves dozens of events plays at most this many cues, so a
# long chain does not turn into noise.
const MAX_CUES := 14

static func cues(command: Dictionary, events: Array, player_name: String) -> Array:
	var found: Array = []
	var packets := 0
	if command.get("type", "") == "end":
		found.append({"at": 0.0, "sound": "enemy_turn"})
	for event in events:
		var at := packets * HIT_SPACING
		match event.kind:
			"play":
				found.append({"at": at, "sound": "card_play"})
			"potion":
				found.append({"at": at, "sound": "buff"})
			"damage":
				var impact := at + IMPACT_TIME
				packets += 1
				if int(event.amount) == 0 and int(event.get("absorbed", 0)) > 0:
					found.append({"at": impact, "sound": "block_hit"})
				elif int(event.amount) >= HEAVY_HIT:
					found.append({"at": impact, "sound": "hit_heavy"})
				elif int(event.amount) > 0:
					found.append({"at": impact, "sound": "hit_light"})
			"block":
				if event.get("actor", "") == player_name and int(event.get("amount", 0)) > 0:
					found.append({"at": at, "sound": "block_gain"})
			"heal":
				found.append({"at": at, "sound": "heal"})
			"status":
				var helps: bool = int(event.get("amount", 0)) > 0 and event.get("actor", "") == player_name
				found.append({"at": at, "sound": "buff" if helps else "debuff"})
			"relic":
				found.append({"at": at, "sound": "power"})
			"turn":
				found.append({"at": packets * HIT_SPACING + IMPACT_TIME + 0.15, "sound": "turn_bell"})
	# Keep the first cue of each sound, then fill up in order, so a long chain
	# still sounds every kind of thing that happened.
	var kept: Array = []
	var seen := {}
	for cue in found:
		if not seen.has(cue.sound):
			seen[cue.sound] = true
			kept.append(cue)
	for cue in found:
		if kept.size() >= MAX_CUES:
			break
		if not kept.has(cue):
			kept.append(cue)
	kept.sort_custom(func(a, b): return a.at < b.at)
	return kept.slice(0, MAX_CUES)
