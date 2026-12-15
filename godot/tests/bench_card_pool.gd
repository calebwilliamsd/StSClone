extends "res://tests/test_act_run.gd"

# Counts bot campaign wins for one card pool version, for comparing versions over the same seeds.
# Arguments: character, first seed, seed count, version, "final" or "pilgrim", and optionally "synergy".
# Run several seed ranges in parallel. 4,200 seeds per version can resolve a change of about 3 points.
func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() not in [5, 6] or not Characters.valid(arguments[0]) or arguments[4] not in ["final", "pilgrim"]:
		push_error("Usage: -- <character> <first seed> <count> <version> <final|pilgrim> [synergy]")
		quit(1)
		return
	var config := {"character": arguments[0], "tactical": true, "adaptive": true,
		"repeat_shop_purchases": true, "track_drafts": true, "track_markets": true,
		"synergy": arguments.size() == 6 and arguments[5] == "synergy"}
	var difficulty := Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1 if arguments[4] == "final" else 0
	var first := int(arguments[1])
	var wins := 0
	for seed in range(first, first + int(arguments[2])):
		var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, int(arguments[3]), config)
		wins += int(played.run.state.result == "victory")
	print("RES wins %d of %d" % [wins, int(arguments[2])])
	quit()
