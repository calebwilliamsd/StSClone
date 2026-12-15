extends "res://tests/test_act_run.gd"

# Tallies where bot campaigns are lost: act, room kind and encounter. Arguments as bench_card_pool.gd.
func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var config := {"character": arguments[0], "tactical": true, "adaptive": true,
		"repeat_shop_purchases": true, "track_drafts": true, "track_markets": true}
	var difficulty := Campaign.oath_count(Campaign.OATH_FINAL_VERSION) - 1
	var tally := {}
	var first := int(arguments[1])
	for seed in range(first, first + int(arguments[2])):
		var run: RefCounted = _run_visible_act(seed, [], false, false, 3, difficulty, false, int(arguments[3]), config).run
		var key := "win" if run.state.result == "victory" else "%d %s %s" % [run.state.act, run.state.roomKind, run.state.encounter]
		tally[key] = tally.get(key, 0) + 1
	for key in tally:
		print("LOSS %s|%d" % [key, tally[key]])
	quit()
