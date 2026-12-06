extends "res://tests/test_act_run.gd"

const LADDER_VERSION := Campaign.OATH_EXPANSION_VERSION
const ALARM_BELLS := 7

func _initialize() -> void:
	_verify_oath_rules()
	_verify_unlocks()
	_verify_earlier_settings()
	if "--pilot" in OS.get_cmdline_user_args():
		_report_ladder(2800, 8)
	if "--matrix" in OS.get_cmdline_user_args():
		_report_ladder(2800, 16)
		_report_ladder(2900, 16)
	print("Oath ladder checks: ", checks, " total, ", failures, " failed")
	quit(1 if failures else 0)

func _verify_oath_rules() -> void:
	var prior_version := Campaign.BELFRY_THIRD_BOSS_VERSION
	_check("version 22 unlocks an eight-setting roster and the four old rows are unchanged in scope",
		Campaign.oath_count(prior_version) == 4 and Campaign.oath_count(LADDER_VERSION) == 8
		and Campaign.oath_description(ALARM_BELLS).split("\n").size() == 7)
	var short := Run.new(42, [], 3, 4, LADDER_VERSION)
	var normal := Run.new(42, [], 3, 3, LADDER_VERSION)
	_check("Short belt starts with two slots and keeps the Empty purse price and attack rules",
		short.state.potions == [null, null] and normal.state.potions == [null, null, null]
		and short.state.gold == normal.state.gold and short.state.gold == 75)
	_check("the two-slot belt is used by actual combat and restores without resizing",
		short.enter(short.legal_rooms()[2]).ok and short.combat_options().enemyAttackBonus == 1
		and short.combat_options().potions == [null, null])
	var rules := Rules.new()
	var options: Dictionary = short.combat_options()
	var active := rules.start(options)
	rules.dispatch(active, {"type": "end"})
	var restored := Snapshot.restore(Snapshot.take(short, active.commands))
	_check("an active Short belt save restores both the campaign and combat exactly",
		restored.ok and restored.run.state == short.state and restored.combat == active)
	var invalid := Snapshot.take(short)
	invalid.version = prior_version
	_check("earlier run versions reject settings introduced in version 22", not Snapshot.restore(invalid).ok)
	var full := Run.new(42, [], 3, 4, LADDER_VERSION)
	_check("Short belt can reach a merchant", _reach_kind(full, "shop"))
	full.state.potions = ["wardglass", "sparkVial"]
	var before: Dictionary = full.state.duplicate(true)
	_check("a full two-slot belt rejects a third potion without a debit",
		not full.shop_action("buy_potion", 0).ok and full.state == before
		and full.discard_potion(1).ok and full.shop_action("buy_potion", 0).ok and full.state.potions.size() == 2)

	var old_offers := Run.new(42, [], 3, 4, LADDER_VERSION)
	var thin := Run.new(42, [], 3, 5, LADDER_VERSION)
	var original: Array = old_offers._reward_cards(false)
	var reduced: Array = thin._reward_cards(false)
	_check("Thin offerings removes only the third displayed normal reward, preserving the RNG stream",
		original.size() == 3 and reduced == original.slice(0, 2) and thin.state.rng == old_offers.state.rng)
	var elite_cards: Array = thin._reward_cards(true)
	_check("elite card rewards stay at three and use the same future rolls",
		elite_cards.size() == 3 and elite_cards == old_offers._reward_cards(true) and thin.state.rng == old_offers.state.rng)

	var costly := Run.new(42, [], 3, 6, LADDER_VERSION)
	var base_price := Run.new(42, [], 3, 5, LADDER_VERSION)
	_check("Costly removal changes the posted price from 45 to 60 with the same shop stock",
		_reach_kind(costly, "shop") and _reach_kind(base_price, "shop")
		and costly.state.offers.remove_cost == 60 and base_price.state.offers.remove_cost == 45
		and costly.state.offers.cards == base_price.state.offers.cards)
	var gold: int = costly.state.gold
	_check("a real removal spends 60 gold and the next posted price is 70",
		costly.shop_action("remove", 0).ok and costly.state.gold == gold - 60 and costly.state.removals == 1
		and costly._shop_offers(costly._rooms[costly.state.current]).remove_cost == 70)

	var ordinary := Run.new(42, [], 3, ALARM_BELLS, LADDER_VERSION)
	var elite := Run.new(42, [], 3, ALARM_BELLS, LADDER_VERSION)
	var boss := Run.new(43, [], 3, ALARM_BELLS, LADDER_VERSION)
	_check("Alarm bells leaves normal fights alone and passes six Block into elite and boss options",
		ordinary.enter(ordinary.legal_rooms()[0]).ok and not ordinary.combat_options().has("enemyStartBlock")
		and _reach_kind(elite, "elite") and elite.combat_options().enemyStartBlock == 6
		and _reach_kind(boss, "boss") and boss.combat_options().enemyStartBlock == 6)
	var defended_options: Dictionary = boss.combat_options()
	var defended := rules.start(defended_options)
	_check("both Saltcoil enemies open with six Block and retain it in an exact replay",
		defended.enemies.size() == 2 and defended.enemies.all(func(enemy): return enemy.block == 6)
		and rules.replay(defended_options, []) == defended)
	rules.dispatch(defended, {"type": "end"})
	_check("opening Block expires on each owner's turn before any new Block",
		defended.enemies[0].block == 0 and defended.enemies[1].block == 5)
	var trial := Run.new(47, [], 3, ALARM_BELLS, LADDER_VERSION)
	trial.state.act = 2
	trial._open_act()
	_check("the Underworks uses the same Alarm bells rule while keeping the short belt",
		_reach_kind(trial, "boss") and _finish_fast(trial) and trial.choose_trial(true).ok
		and trial.combat_options().encounter == Campaign.TRIAL_ENCOUNTER
		and trial.combat_options().enemyStartBlock == 6 and trial.combat_options().potions.size() == 2)

func _verify_unlocks() -> void:
	var history := Ledger.fresh()
	history.highest_oath = 3
	var completed := {"result": "victory", "actCount": 3, "difficulty": 3, "act": 2,
		"seed": 47, "roomsCleared": 24, "hp": 21, "gold": 70}
	var date := "2026-12-05"
	var partial := completed.duplicate()
	partial.actCount = 2
	partial.act = 1
	var loss := completed.duplicate()
	loss.result = "defeat"
	var stopped := Ledger.record(Ledger.record(history, "partial", partial, date), "loss", loss, date)
	_check("defeat and a partial-act victory leave Short belt locked",
		stopped.highest_oath == 3 and Ledger.restore(stopped).ledger == stopped)
	var won := Ledger.record(stopped, "full", completed, date)
	var old := won.duplicate(true)
	old.highest_oath = 3
	var converted := Ledger.restore(old)
	_check("a retained old Empty purse win unlocks Short belt and preserves records without mutating the save",
		converted.ok and converted.ledger.highest_oath == 4 and old.highest_oath == 3
		and converted.ledger == won and Ledger.restore(converted.ledger).ledger == won)
	var last_oath := Campaign.OATHS.size() - 1
	for difficulty in range(4, ALARM_BELLS + 1):
		completed.difficulty = difficulty
		won = Ledger.record(won, "win-%d" % difficulty, completed, date)
		_check("%s victory unlocks one rung and remains bounded by the roster" % Campaign.oath(difficulty).name,
			Ledger.valid(won) and won.highest_oath == mini(difficulty + 1, last_oath))
	_check("replaying a recorded completion does not add a second result",
		Ledger.record(won, "win-7", completed, date) == won and won.attempts == 7 and won.victories == 5)

func _verify_earlier_settings() -> void:
	for difficulty in range(4):
		var exact := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true}
			for seed in [42, 47]:
				var prior := _run_visible_act(seed, [], false, false, 3, difficulty, false, Campaign.BELFRY_THIRD_BOSS_VERSION, config)
				var current := _run_visible_act(seed, [], false, false, 3, difficulty, false, LADDER_VERSION, config)
				var expected: Dictionary = prior.run.state.duplicate(true)
				expected.version = LADDER_VERSION
				exact = exact and expected == current.run.state and prior.run.journal == current.run.journal \
					and prior.actions_ok and prior.replays_ok and current.actions_ok and current.replays_ok
		_check("%s campaigns reproduce earlier states and journals across all characters" % Campaign.oath(difficulty).name, exact)

func _report_ladder(first_seed: int, seed_count: int) -> void:
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true}
		for difficulty in range(3, ALARM_BELLS + 1):
			var clean := true
			var stats := {"wins": 0, "final_arrivals": 0, "turns": 0, "combats": 0,
				"potions_claimed": 0, "removals": 0, "winning_seed": -1, "death_acts": [0, 0, 0]}
			for seed in range(first_seed, first_seed + seed_count):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, LADDER_VERSION, config)
				var run = played.run
				var restored := Snapshot.restore(Snapshot.take(run))
				clean = clean and played.actions_ok and played.replays_ok and restored.ok and restored.run.state == run.state \
					and run.state.result in ["victory", "defeat"]
				stats.final_arrivals += int(played.boss_entries.size() == 3)
				stats.turns += played.turns
				stats.combats += played.combats
				stats.potions_claimed += played.potions_claimed
				stats.removals += run.state.removals
				if run.state.result == "victory":
					stats.wins += 1
					if stats.winning_seed < 0:
						stats.winning_seed = seed
				else:
					stats.death_acts[run.state.act] += 1
			var label := "%s %s, %d–%d" % [Characters.profile(character).label, Campaign.oath(difficulty).name,
				first_seed, first_seed + seed_count - 1]
			_check("%s completes legal campaigns and restores exact results" % label, clean)
			print("%s: %s" % [label, stats])
