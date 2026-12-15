extends "res://tests/test_act_run.gd"

# Tallies which event choices the bot takes, and how often those runs win, for one version.
# Arguments: character, first seed, seed count, version. Prints one line per event and choice.
func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 4 or not Characters.valid(arguments[0]):
		push_error("Usage: -- <character> <first seed> <count> <version>")
		quit(1)
		return
	var config := {"character": arguments[0], "tactical": true, "adaptive": true,
		"repeat_shop_purchases": true, "track_drafts": true, "track_markets": true}
	var difficulty := Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1
	var tally := {}
	var first := int(arguments[1])
	for seed in range(first, first + int(arguments[2])):
		var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, int(arguments[3]), config)
		var run: RefCounted = played.run
		var won := int(run.state.result == "victory")
		var seen: Array = run.state.get("seenEvents", [])
		var choices: Array = run.journal.filter(func(entry): return entry.kind == "event")
		for i in range(mini(seen.size(), choices.size())):
			var key := "%s %s" % [seen[i], choices[i].args[0]]
			var entry: Array = tally.get(key, [0, 0])
			tally[key] = [entry[0] + 1, entry[1] + won]
	for key in tally:
		print("EVT %s %d %d" % [key, tally[key][0], tally[key][1]])
	quit()
