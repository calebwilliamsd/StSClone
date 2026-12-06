extends "res://tests/test_act_run.gd"

const LADDER_VERSION := Campaign.OATH_EXPANSION_VERSION
const PASSAGE_VERSION := Campaign.OATH_PASSAGE_VERSION
const ALARM_BELLS := Campaign.ALARM_BELLS
const FADING_PASSAGE := 8
const WATCHFUL_ELITES := 9
const FEWER_DRAUGHTS := 10
const HEAVY_DRAW := 11

func _initialize() -> void:
	_verify_oath_rules()
	_verify_passage_rules()
	_verify_unlocks()
	_verify_earlier_settings(Campaign.BELFRY_THIRD_BOSS_VERSION, LADDER_VERSION)
	_verify_earlier_settings(LADDER_VERSION, PASSAGE_VERSION)
	_verify_heavy_draw_trials()
	if "--pilot" in OS.get_cmdline_user_args():
		_report_ladder(2800, 8)
	if "--matrix" in OS.get_cmdline_user_args():
		_report_ladder(2800, 16)
		_report_ladder(2900, 16)
	if "--passage-matrix" in OS.get_cmdline_user_args():
		_report_ladder(3000, 16, PASSAGE_VERSION, ALARM_BELLS)
		_report_ladder(3100, 16, PASSAGE_VERSION, ALARM_BELLS)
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

func _verify_passage_rules() -> void:
	_check("version 23 introduces four more cumulative settings",
		Campaign.oath_count(PASSAGE_VERSION) == 12 and Campaign.oath_description(HEAVY_DRAW).split("\n").size() == 11)
	for difficulty in range(FADING_PASSAGE, HEAVY_DRAW + 1):
		var snapshot := Snapshot.take(Run.new(42, [], 3, difficulty, PASSAGE_VERSION))
		snapshot.version = LADDER_VERSION
		_check("v22 rejects v23 setting %d" % difficulty, not Snapshot.restore(snapshot).ok)
	_verify_passage_healing()
	_verify_watchful_elites()
	_verify_fewer_draughts()
	_verify_heavy_draw()

func _verify_passage_healing() -> void:
	var original := Run.new(43, [], 3, ALARM_BELLS, PASSAGE_VERSION)
	var fading := Run.new(43, [], 3, FADING_PASSAGE, PASSAGE_VERSION)
	for act in range(2):
		_check("both routes reach the passage fight in act %d" % (act + 1),
			_reach_kind(original, "boss") and _reach_kind(fading, "boss"))
		var remaining_hp: int = original.state.maxHp - 28
		original.state.hp = remaining_hp
		fading.state.hp = remaining_hp
		_check("passage %d caps healing at 19 and keeps the same cache reward" % (act + 1),
			_finish_fast(original) and _finish_fast(fading) and original.state.offers.heal == 24
			and fading.state.offers.heal == 19 and fading.state.offers.relic == original.state.offers.relic
			and fading.state.gold == original.state.gold and fading.choose_boss_reward("heal").ok
			and original.choose_boss_reward("heal").ok and fading.advance_act().ok and original.advance_act().ok
			and fading.state.hp == remaining_hp + 19 and original.state.hp == remaining_hp + 24)
	_check("the final passage still offers up to 18 HP when entering the Underworks", _reach_kind(fading, "boss"))
	fading.state.hp = fading.state.maxHp - 21
	_check("Underworks healing keeps its separate cap", _finish_fast(fading) and fading.state.phase == "trial_gate"
		and fading.state.offers.heal == 18 and fading.choose_trial(true).ok and fading.state.hp == fading.state.maxHp - 3)

func _verify_watchful_elites() -> void:
	var rules := Rules.new()
	var prior := Run.new(42, [], 3, FADING_PASSAGE, PASSAGE_VERSION)
	var watchful := Run.new(42, [], 3, WATCHFUL_ELITES, PASSAGE_VERSION)
	_check("Watchful elites is limited to elite room setup",
		_reach_kind(prior, "elite") and _reach_kind(watchful, "elite"))
	var options: Dictionary = watchful.combat_options()
	var base := rules.start(prior.combat_options())
	var battle := rules.start(options)
	_check("the opening elite hand keeps its shuffle, uses 1 Weak and retains 6 enemy Block",
		base.player.status.weak == 0 and battle.player.status.weak == 1 and battle.piles == base.piles
		and battle.enemies[0].block == 6 and battle.piles.hand.size() == 5)
	var attacks: Array = battle.piles.hand.filter(func(card): return card.card == "bellHammer")
	_check("the matched elite hand contains Bell Hammer", not attacks.is_empty())
	if attacks.is_empty():
		return
	var attack: Dictionary = attacks[0]
	var command := {"type": "play", "uid": attack.uid, "target": 0}
	var initial_hp: int = base.enemies[0].hp
	rules.dispatch(base, command)
	rules.dispatch(battle, command)
	_check("Weak reduces the first elite hit and expires before turn two",
		base.enemies[0].block == 0 and base.enemies[0].hp == initial_hp - 1
		and battle.enemies[0].block == 1 and battle.enemies[0].hp == initial_hp
		and rules.dispatch(battle, {"type": "end"}).ok and battle.player.status.weak == 0 and battle.turn == 2)
	var ordinary := Run.new(42, [], 3, WATCHFUL_ELITES, PASSAGE_VERSION)
	_check("normal setup has no opening Weak and invalid Weak is rejected",
		ordinary.enter(ordinary.legal_rooms()[0]).ok and not ordinary.combat_options().has("playerStartWeak")
		and not rules.setup_error(options.merged({"playerStartWeak": -1}, true)).is_empty())

func _verify_fewer_draughts() -> void:
	var exact := true
	var removed := 0
	for seed in range(64):
		var base := Run.new(seed, [], 3, WATCHFUL_ELITES, PASSAGE_VERSION)
		var scarce := Run.new(seed, [], 3, FEWER_DRAUGHTS, PASSAGE_VERSION)
		for room in base._rooms.values():
			if room.kind not in ["fight", "elite"]:
				continue
			var old: Variant = base._potion_drop(room)
			var next: Variant = scarce._potion_drop(room)
			var roll: int = base._room_roll(room, Run.POTION_DROP_SALT) % 100
			if room.kind == "fight" and roll >= 25 and roll < 35:
				exact = exact and old != null and next == null
				removed += 1
			else:
				exact = exact and next == old
		exact = exact and base.state.rng == scarce.state.rng
	_check("Fewer draughts removes exactly normal rolls 25–34 without altering elite drops, types or RNG", exact and removed > 0)

func _verify_heavy_draw() -> void:
	var rules := Rules.new()
	var prior := Run.new(43, [], 3, FEWER_DRAUGHTS, PASSAGE_VERSION)
	var heavy := Run.new(43, [], 3, HEAVY_DRAW, PASSAGE_VERSION)
	_check("the matched routes reach the Saltcoil", _reach_kind(prior, "boss") and _reach_kind(heavy, "boss"))
	prior.state.relics.clear()
	heavy.state.relics.clear()
	var options: Dictionary = heavy.combat_options()
	var start := rules.start(options)
	var base := rules.start(prior.combat_options())
	_check("Heavy draw moves card five to the top of the draw pile without changing the shuffle or starting Energy",
		start.piles.hand == base.piles.hand.slice(0, 4) and start.piles.draw.back() == base.piles.hand[4]
		and start.rng == base.rng and start.energy == 3 and start.player.status.weak == 0 and options.enemyStartBlock == 6)
	rules.dispatch(start, {"type": "end"})
	_check("Heavy draw ends after turn one and a boss replay reproduces the exact next hand",
		start.turn == 2 and start.piles.hand.size() == 5 and start.piles.hand[0] == base.piles.hand[4]
		and rules.replay(options, start.commands) == start)
	_check("Spare Ratchet still draws after the reduced opening deal",
		rules.start(options.merged({"relics": ["spareRatchet"]}, true)).piles.hand == base.piles.hand)
	var ordinary := Run.new(42, [], 3, HEAVY_DRAW, PASSAGE_VERSION)
	var elite := Run.new(42, [], 3, HEAVY_DRAW, PASSAGE_VERSION)
	_check("normal fights and elites keep the usual opening draw", ordinary.enter(ordinary.legal_rooms()[0]).ok
		and not ordinary.combat_options().has("openingHandSize") and _reach_kind(elite, "elite")
		and not elite.combat_options().has("openingHandSize"))
	var trial := Run.new(47, [], 3, HEAVY_DRAW, PASSAGE_VERSION)
	trial.state.act = 2
	trial._open_act()
	_check("the Still Engine uses Heavy draw and the usual boss defenses", _reach_kind(trial, "boss")
		and _finish_fast(trial) and trial.choose_trial(true).ok and trial.combat_options().openingHandSize == 4
		and trial.combat_options().enemyStartBlock == 6 and not trial.combat_options().has("playerStartWeak")
		and rules.start(trial.combat_options()).piles.hand.size() == 4)
	_check("invalid opening hand sizes are rejected", not rules.setup_error(options.merged({"openingHandSize": -1}, true)).is_empty()
		and not rules.setup_error(options.merged({"openingHandSize": Rules.HAND_LIMIT + 1}, true)).is_empty())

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
	for difficulty in range(4, last_oath + 1):
		completed.difficulty = difficulty
		won = Ledger.record(won, "win-%d" % difficulty, completed, date)
		_check("%s victory unlocks one rung and remains bounded by the roster" % Campaign.oath(difficulty).name,
			Ledger.valid(won) and won.highest_oath == mini(difficulty + 1, last_oath))
		if difficulty == ALARM_BELLS:
			var capped := won.duplicate(true)
			capped.highest_oath = ALARM_BELLS
			_check("a retained old Alarm bells win unlocks Fading passage while preserving history",
				Ledger.restore(capped).ledger == won and capped.highest_oath == ALARM_BELLS)
	old.highest_oath = ALARM_BELLS
	partial.difficulty = ALARM_BELLS
	loss.difficulty = ALARM_BELLS
	var still_capped := Ledger.record(Ledger.record(old, "alarm-partial", partial, date), "alarm-loss", loss, date)
	_check("an Alarm bells defeat, partial victory or lower-oath victory does not unlock Fading passage",
		Ledger.restore(still_capped).ledger == still_capped and still_capped.highest_oath == ALARM_BELLS)
	_check("replaying a recorded completion does not add a second result",
		Ledger.record(won, "win-%d" % last_oath, completed, date) == won
		and won.attempts == last_oath and won.victories == last_oath - 2)

func _verify_earlier_settings(previous_version: int, next_version: int) -> void:
	for difficulty in range(Campaign.oath_count(previous_version)):
		var exact := true
		for character in Characters.IDS:
			var config := {"character": character, "tactical": true, "adaptive": true}
			for seed in [42, 47]:
				var prior := _run_visible_act(seed, [], false, false, 3, difficulty, false, previous_version, config)
				var current := _run_visible_act(seed, [], false, false, 3, difficulty, false, next_version, config)
				var expected: Dictionary = prior.run.state.duplicate(true)
				expected.version = next_version
				exact = exact and expected == current.run.state and prior.run.journal == current.run.journal \
					and prior.actions_ok and prior.replays_ok and current.actions_ok and current.replays_ok
		_check("%s campaigns reproduce v%d states and journals in v%d across all characters" % [
			Campaign.oath(difficulty).name, previous_version, next_version], exact)

func _verify_heavy_draw_trials() -> void:
	var seeds := {Characters.BELLKEEPER: 2800, Characters.GLASSWRIGHT: 2801,
		Characters.MOTHBINDER: 2801, Characters.STARREADER: 2901}
	var rules := Rules.new()
	for character in Characters.IDS:
		var seed: int = seeds[character]
		var config := {"character": character, "tactical": true, "adaptive": true, "stop_at_trial": true}
		var played := _run_visible_act(seed, [], false, false, 3, HEAVY_DRAW, false, PASSAGE_VERSION, config)
		var run = played.run
		var label := "%s clears the Heavy draw Underworks on seed %d and restores active and completed saves" % [
			Characters.profile(character).label, seed]
		if not played.actions_ok or not played.replays_ok or not run.choose_trial(true).ok:
			_check(label, false)
			continue
		var options: Dictionary = run.combat_options()
		var combat := rules.start(options)
		var won: bool = _play_visible_combat(rules, combat, false, true) and combat.result == "victory"
		var opening_action: Array = combat.commands.slice(0, 1)
		var active := Snapshot.restore(Snapshot.take(run, opening_action))
		var exact: bool = active.ok and active.run.state == run.state and active.run.journal == run.journal \
			and active.combat == rules.replay(options, opening_action)
		var accepted: bool = run.finish_combat(combat).ok
		var completed := Snapshot.restore(Snapshot.take(run))
		_check(label, options.openingHandSize == 4 and won and exact and accepted and run.state.trial_result == "victory"
			and completed.ok and completed.run.state == run.state and completed.run.journal == run.journal)

func _report_ladder(first_seed: int, seed_count: int, version := LADDER_VERSION, first_oath := 3) -> void:
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true}
		for difficulty in range(first_oath, Campaign.oath_count(version)):
			var clean := true
			var stats := {"wins": 0, "final_arrivals": 0, "turns": 0, "combats": 0,
				"potions_claimed": 0, "removals": 0, "winning_seed": -1, "death_acts": [0, 0, 0]}
			for seed in range(first_seed, first_seed + seed_count):
				var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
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
