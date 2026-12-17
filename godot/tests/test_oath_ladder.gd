extends "res://tests/test_act_run.gd"

const LADDER_VERSION := Campaign.OATH_EXPANSION_VERSION
const PASSAGE_VERSION := Campaign.OATH_PASSAGE_VERSION
const BARGAIN_VERSION := Campaign.OATH_BARGAIN_VERSION
const FINAL_VERSION := Campaign.OATH_FINAL_VERSION
const ALARM_BELLS := Campaign.ALARM_BELLS
const FADING_PASSAGE := 8
const WATCHFUL_ELITES := 9
const FEWER_DRAUGHTS := 10
const HEAVY_DRAW := Campaign.HEAVY_DRAW
const NARROW_BARGAIN := 12
const FRAYED_REFUGE := 13
const SPENT_SUPPLIES := 14
const RISING_TOLL := Campaign.RISING_TOLL
const DWINDLING_WAGES := 16
const HOLLOW_CACHE := 17
const FLAKED_START := 18
const FINAL_MEASURE := 19

func _initialize() -> void:
	_verify_oath_rules()
	_verify_passage_rules()
	_verify_bargain_rules()
	_verify_final_oaths()
	_verify_unlocks()
	_verify_earlier_settings(Campaign.BELFRY_THIRD_BOSS_VERSION, LADDER_VERSION)
	_verify_earlier_settings(LADDER_VERSION, PASSAGE_VERSION)
	_verify_earlier_settings(PASSAGE_VERSION, BARGAIN_VERSION)
	_verify_earlier_settings(BARGAIN_VERSION, FINAL_VERSION)
	_verify_oath_trials(PASSAGE_VERSION, HEAVY_DRAW, {Characters.BELLKEEPER: 2800, Characters.GLASSWRIGHT: 2801,
		Characters.MOTHBINDER: 2801, Characters.STARREADER: 2901})
	_verify_oath_trials(BARGAIN_VERSION, RISING_TOLL, {Characters.BELLKEEPER: 3200, Characters.GLASSWRIGHT: 3000,
		Characters.MOTHBINDER: 2801, Characters.STARREADER: 2901}, true)
	_verify_oath_trials(FINAL_VERSION, FINAL_MEASURE, {Characters.BELLKEEPER: 3415, Characters.GLASSWRIGHT: 3000,
		Characters.MOTHBINDER: 3200, Characters.STARREADER: 2800}, true)
	if "--pilot" in OS.get_cmdline_user_args():
		_report_ladder(2800, 8)
	if "--matrix" in OS.get_cmdline_user_args():
		_report_ladder(2800, 16)
		_report_ladder(2900, 16)
	if "--passage-matrix" in OS.get_cmdline_user_args():
		_report_ladder(3000, 16, PASSAGE_VERSION, ALARM_BELLS)
		_report_ladder(3100, 16, PASSAGE_VERSION, ALARM_BELLS)
	if "--bargain-matrix" in OS.get_cmdline_user_args():
		_report_ladder(3200, 16, BARGAIN_VERSION, HEAVY_DRAW, true)
		_report_ladder(3300, 16, BARGAIN_VERSION, HEAVY_DRAW, true)
	if "--full-ladder" in OS.get_cmdline_user_args():
		_report_ladder(3400, 8, FINAL_VERSION, 0, true)
		_report_ladder(3500, 8, FINAL_VERSION, 0, true)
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

func _verify_bargain_rules() -> void:
	_check("version 24 introduces four more cumulative settings",
		Campaign.oath_count(BARGAIN_VERSION) == 16 and Campaign.oath_description(RISING_TOLL).split("\n").size() == 15)
	for difficulty in range(NARROW_BARGAIN, RISING_TOLL + 1):
		var snapshot := Snapshot.take(Run.new(42, [], 3, difficulty, BARGAIN_VERSION))
		snapshot.version = PASSAGE_VERSION
		_check("v23 rejects v24 setting %d" % difficulty, not Snapshot.restore(snapshot).ok)
	_verify_narrow_bargain()
	_verify_frayed_refuge()
	_verify_boss_constraints()

func _verify_narrow_bargain() -> void:
	var prior := Run.new(42, [], 3, HEAVY_DRAW, BARGAIN_VERSION)
	var narrow := Run.new(42, [], 3, NARROW_BARGAIN, BARGAIN_VERSION)
	_check("Narrow bargain opens the same shop with one available transaction",
		_reach_kind(prior, "shop") and _reach_kind(narrow, "shop")
		and narrow.state.offers == prior.state.offers.merged({"transactions_left": 1}) and narrow.state.rng == prior.state.rng)
	var before: Dictionary = narrow.state.duplicate(true)
	_check("a failed purchase leaves the bargain open", not narrow.shop_action("buy_card", -1).ok and narrow.state == before)
	var gold: int = narrow.state.gold
	var rooms: int = narrow.state.roomsCleared
	_check("card removal spends the bargain and charges its normal price",
		narrow.shop_action("remove", 0).ok and narrow.state.gold == gold - 60 and narrow.state.removals == 1
		and narrow.state.offers.transactions_left == 0 and prior.shop_action("remove", 0).ok)
	var spent: Dictionary = narrow.state.duplicate(true)
	var logged: int = narrow.journal.size()
	_check("a second paid action changes neither state nor journal, and leaving still counts the room once",
		not narrow.shop_action("buy_potion", 0).ok and narrow.state == spent and narrow.journal.size() == logged
		and narrow.shop_action("leave").ok and narrow.state.roomsCleared == rooms + 1 and narrow.continue_route().ok)

func _verify_frayed_refuge() -> void:
	var frayed := Run.new(42, [], 3, FRAYED_REFUGE, BARGAIN_VERSION)
	_check("Frayed refuge posts the upgrade price at a rest site", _reach_kind(frayed, "rest")
		and frayed.state.offers.upgrade_cost == 4 and not frayed.state.offers.upgradable.is_empty())
	var hp: int = frayed.state.hp
	var index: int = frayed.state.offers.upgradable[0]
	_check("an upgrade charges 4 HP and retains the upgraded card", frayed.choose_rest("upgrade", index).ok
		and frayed.state.deck[index].upgraded and frayed.state.hp == hp - 4)
	var hurt := Run.new(42, [], 3, FRAYED_REFUGE, BARGAIN_VERSION)
	hurt.state.hp = 4
	_check("the rest site offers healing when an upgrade could be fatal", _reach_kind(hurt, "rest")
		and hurt.state.offers.upgradable.is_empty() and hurt.state.offers.heal == 10)
	var before: Dictionary = hurt.state.duplicate(true)
	_check("the fatal upgrade is rejected without payment and resting still restores 10 HP",
		not hurt.choose_rest("upgrade", 0).ok and hurt.state == before
		and hurt.choose_rest("heal").ok and hurt.state.hp == 14)

func _verify_boss_constraints() -> void:
	var boss := Run.new(43, [], 3, RISING_TOLL, BARGAIN_VERSION)
	var prior := Run.new(43, [], 3, SPENT_SUPPLIES, BARGAIN_VERSION)
	_check("the matched routes reach the Saltcoil", _reach_kind(boss, "boss") and _reach_kind(prior, "boss"))
	var extra := {"hp": 120, "maxHp": 120, "potions": ["wardglass", "sparkVial"]}
	var options: Dictionary = boss.combat_options().merged(extra, true)
	var rules := Rules.new()
	var fight := rules.start(options)
	var baseline := rules.start(prior.combat_options().merged(extra, true))
	_check("Spent supplies limits use and retains the unused potion and the Heavy draw deal",
		fight.potions.size() == 2 and rules.view(fight).potionsRemaining == 1 and options.openingHandSize == 4
		and rules.dispatch(fight, {"type": "potion", "slot": 0}).ok and fight.player.block == 10
		and rules.view(fight).potionsRemaining == 0 and fight.potions == [null, "sparkVial"])
	var spent := fight.duplicate(true)
	_check("a second potion use cannot consume a slot or enter the replay",
		not rules.dispatch(fight, {"type": "potion", "slot": 1}).ok and fight == spent
		and rules.replay(options, fight.commands) == fight)
	rules.dispatch(baseline, {"type": "potion", "slot": 0})
	for _turn in range(2):
		rules.dispatch(fight, {"type": "end"})
		rules.dispatch(baseline, {"type": "end"})
	_check("Rising toll adds no Strength before turn four", fight.turn == 3 and fight.enemies == baseline.enemies)
	rules.dispatch(fight, {"type": "end"})
	rules.dispatch(baseline, {"type": "end"})
	_check("each surviving enemy gains 2 Strength on turn four and Saltcoil forecasts 2 more damage",
		fight.turn == 4 and fight.enemies.all(func(enemy): return enemy.status.strength == 2)
		and rules.view(fight).enemies[0].intent.amount == rules.view(baseline).enemies[0].intent.amount + 2
		and rules.replay(options, fight.commands) == fight)
	rules.dispatch(fight, {"type": "end"})
	_check("Rising toll applies once and the potion allowance stays spent", fight.turn == 5
		and fight.enemies.all(func(enemy): return enemy.status.strength == 2) and fight.potionsRemaining == 0)
	var field := Run.new(42, [], 3, RISING_TOLL, BARGAIN_VERSION)
	var elite := Run.new(42, [], 3, RISING_TOLL, BARGAIN_VERSION)
	_check("normal and elite fights have neither boss-only option", field.enter(field.legal_rooms()[0]).ok
		and _reach_kind(elite, "elite") and not field.combat_options().has("potionLimit")
		and not elite.combat_options().has("potionLimit") and not field.combat_options().has("turnFourEnemyStrength")
		and not elite.combat_options().has("turnFourEnemyStrength"))
	var trial := Run.new(47, [], 3, RISING_TOLL, BARGAIN_VERSION)
	trial.state.act = 2
	trial._open_act()
	_check("the Underworks uses both new boss rules", _reach_kind(trial, "boss") and _finish_fast(trial)
		and trial.choose_trial(true).ok and trial.combat_options().potionLimit == 1
		and trial.combat_options().turnFourEnemyStrength == 2)
	_check("invalid boss options are rejected", not rules.setup_error(options.merged({"potionLimit": -1}, true)).is_empty()
		and not rules.setup_error(options.merged({"turnFourEnemyStrength": -1}, true)).is_empty())

func _verify_final_oaths() -> void:
	_check("version 25 completes the twenty-oath ladder", Campaign.oath_count(FINAL_VERSION) == 20
		and Campaign.oath_description(FINAL_MEASURE).split("\n").size() == 19)
	for difficulty in range(DWINDLING_WAGES, FINAL_MEASURE + 1):
		var snapshot := Snapshot.take(Run.new(42, [], 3, difficulty, FINAL_VERSION))
		snapshot.version = BARGAIN_VERSION
		_check("v24 rejects v25 setting %d" % difficulty, not Snapshot.restore(snapshot).ok)
	_verify_wages_and_cache()
	_verify_flaked_start()
	_verify_final_measure()

func _verify_wages_and_cache() -> void:
	var prior := Run.new(42, [], 3, RISING_TOLL, FINAL_VERSION)
	var wages := Run.new(42, [], 3, DWINDLING_WAGES, FINAL_VERSION)
	_check("Dwindling wages lowers payment by 10 gold and preserves both event choices", _reach_kind(prior, "event")
		and _reach_kind(wages, "event") and prior.state.offers.gold.gold_gain == 40
		and wages.state.offers.gold.gold_gain == 30 and wages.state.offers.gold.hp_cost == 6
		and wages.state.offers.heal == prior.state.offers.heal and wages.state.offers.leave)
	var before: Dictionary = wages.state.duplicate(true)
	_check("Dwindling wages pays exactly 30 gold for 6 HP", wages.choose_event("gold").ok
		and wages.state.gold == before.gold + 30 and wages.state.hp == before.hp - 6)
	for act in range(2):
		prior = Run.new(42, [], 3, DWINDLING_WAGES, Characters.BOSS_RELICS_VERSION)
		var cache := Run.new(42, [], 3, HOLLOW_CACHE, Characters.BOSS_RELICS_VERSION)
		prior.state.act = act
		cache.state.act = act
		prior._open_act()
		cache._open_act()
		_check("the matched routes reach the strongbox in act %d" % (act + 1),
			prior.state.map == cache.state.map and _reach_kind(prior, "treasure") and _reach_kind(cache, "treasure")
			and prior.state.rng == cache.state.rng and prior.state.offers.relic != null)
		if act == 0:
			var gold: int = cache.state.gold
			var relics: Array = cache.state.relics.duplicate()
			_check("only the Tideworks strongbox exchanges the relic for gold", cache.state.offers.relic == null
				and cache.claim_treasure().ok and cache.state.gold == gold + 25 and cache.state.relics == relics)
		else:
			_check("the second act strongbox keeps its seeded relic", cache.state.offers == prior.state.offers)

func _verify_flaked_start() -> void:
	var prior := Run.new(42, [], 3, HOLLOW_CACHE, Characters.BOSS_RELICS_VERSION)
	var flaked := Run.new(42, [], 3, FLAKED_START, Characters.BOSS_RELICS_VERSION)
	_check("Flaked start modifies only the elite opening", _reach_kind(prior, "elite") and _reach_kind(flaked, "elite")
		and not prior.combat_options().has("openingRustFlake") and flaked.combat_options().openingRustFlake)
	var rules := Rules.new()
	var options: Dictionary = flaked.combat_options().merged({"relics": []}, true)
	var normal := rules.start(prior.combat_options().merged({"relics": []}, true))
	var fight := rules.start(options)
	var flake: Dictionary = fight.piles.hand[0]
	_check("Rust Flake replaces one normal draw without changing the shuffle or persistent deck",
		flake.card == "rustFlake" and fight.piles.hand.slice(1) == normal.piles.hand.slice(0, 4)
		and fight.rng == normal.rng and fight.piles.draw.back() == normal.piles.hand[4]
		and flaked.state.deck == prior.state.deck and fight.player.status.weak == 1)
	_check("Rust Flake is unplayable and exhausts at the end of the first turn", not rules.dispatch(fight,
		{"type": "play", "uid": flake.uid}).ok and rules.dispatch(fight, {"type": "end"}).ok
		and fight.piles.exhaust.has(flake) and fight.piles.hand[0] == normal.piles.hand[4]
		and fight == rules.replay(options, fight.commands))
	_check("invalid opening Rust Flake setups are rejected", not rules.setup_error(options.merged({"openingRustFlake": 1}, true)).is_empty())

func _verify_final_measure() -> void:
	var boss := Run.new(43, [], 3, FINAL_MEASURE, Characters.BOSS_RELICS_VERSION)
	var elite := Run.new(42, [], 3, FINAL_MEASURE, Characters.BOSS_RELICS_VERSION)
	var field := Run.new(42, [], 3, FINAL_MEASURE, Characters.BOSS_RELICS_VERSION)
	_check("Final measure applies only to boss parties", _reach_kind(boss, "boss") and _reach_kind(elite, "elite")
		and field.enter(field.legal_rooms()[0]).ok and boss.combat_options().bossFourthCardBlock == 4
		and not boss.combat_options().has("openingRustFlake") and not elite.combat_options().has("bossFourthCardBlock")
		and not field.combat_options().has("bossFourthCardBlock") and not field.combat_options().has("openingRustFlake"))
	var deck := []
	deck.resize(12)
	deck.fill("bellHammer")
	var rules := Rules.new()
	var options: Dictionary = boss.combat_options().merged({"deck": deck, "relics": [], "potions": ["sparkVial", null]}, true)
	var fight := rules.start(options)
	for _play in range(3):
		rules.dispatch(fight, {"type": "play", "uid": fight.piles.hand[0].uid, "target": 0})
	_check("potion use leaves Final measure at three cards", rules.dispatch(fight, {"type": "potion", "slot": 0}).ok
		and rules.view(fight).cardsPlayedThisTurn == 3 and fight.enemies[0].block == 0 and fight.enemies[1].block == 6)
	var fourth := {"type": "play", "uid": fight.piles.hand[0].uid, "target": 0}
	var before_hp: int = fight.enemies[0].hp
	var lethal := fight.duplicate(true)
	lethal.enemies[0].hp = 1
	lethal.enemies[1].hp = 0
	_check("the fourth hit lands before both living enemies gain Block", rules.dispatch(fight, fourth).ok
		and fight.enemies[0].hp == before_hp - 7 and fight.enemies[0].block == 4 and fight.enemies[1].block == 10
		and rules.view(fight).cardsPlayedThisTurn == 4 and rules.view(fight).bossFourthCardBlock == 4)
	_check("a lethal fourth card ends combat without another Block event", rules.dispatch(lethal, fourth).ok
		and lethal.result == "victory" and lethal.events.all(func(event): return event.kind != "final_measure"))
	_check("the fifth play spends the new Block without triggering it again", rules.dispatch(fight,
		{"type": "play", "uid": fight.piles.hand[0].uid, "target": 0}).ok and fight.enemies[0].hp == before_hp - 10
		and fight.enemies[0].block == 0 and fight.enemies[1].block == 10 and fight.cardsPlayedThisTurn == 5)
	_check("Final measure resets to zero on the next turn and replays exactly", rules.dispatch(fight, {"type": "end"}).ok
		and fight.cardsPlayedThisTurn == 0 and rules.replay(options, fight.commands) == fight)
	var trial := Run.new(47, [], 3, FINAL_MEASURE, Characters.BOSS_RELICS_VERSION)
	trial.state.act = 2
	trial._open_act()
	_check("the Still Engine also uses Final measure", _reach_kind(trial, "boss") and _finish_fast(trial)
		and trial.choose_trial(true).ok and trial.combat_options().bossFourthCardBlock == 4)
	_check("invalid fourth-card Block values are rejected", not rules.setup_error(options.merged({"bossFourthCardBlock": -1}, true)).is_empty())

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
		if difficulty in [ALARM_BELLS, HEAVY_DRAW, RISING_TOLL]:
			var capped := won.duplicate(true)
			capped.highest_oath = difficulty
			_check("a retained old %s win unlocks one rung while preserving history" % Campaign.oath(difficulty).name,
				Ledger.restore(capped).ledger == won and capped.highest_oath == difficulty)
	for difficulty in [ALARM_BELLS, HEAVY_DRAW, RISING_TOLL]:
		old.highest_oath = difficulty
		partial.difficulty = difficulty
		loss.difficulty = difficulty
		var still_capped := Ledger.record(Ledger.record(old, "capped-partial", partial, date), "capped-loss", loss, date)
		_check("a capped %s defeat, partial victory or lower-oath victory stays capped" % Campaign.oath(difficulty).name,
			Ledger.restore(still_capped).ledger == still_capped and still_capped.highest_oath == difficulty)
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

func _verify_oath_trials(version: int, difficulty: int, seeds: Dictionary, repeat_shop_purchases := false) -> void:
	var rules := Rules.new(Content.cards(version))
	for character in Characters.IDS:
		var seed: int = seeds[character]
		var config := {"character": character, "tactical": true, "adaptive": true, "stop_at_trial": true,
			"repeat_shop_purchases": repeat_shop_purchases}
		var played := _run_visible_act(seed, [], false, false, 3, difficulty, false, version, config)
		var run = played.run
		var label := "%s clears the %s Underworks on seed %d and restores active and completed saves" % [
			Characters.profile(character).label, Campaign.oath(difficulty).name, seed]
		if not played.actions_ok or not played.replays_ok or not run.choose_trial(true).ok:
			_check(label, false)
			continue
		var options: Dictionary = run.combat_options()
		var combat := rules.start(options)
		var won: bool = _play_visible_combat(rules, combat, false, true) and combat.result == "victory"
		var opening_actions: Array = []
		var ends := 0
		for command in combat.commands:
			opening_actions.append(command)
			ends += int(command.type == "end")
			if ends == 3:
				break
		var active := Snapshot.restore(Snapshot.take(run, opening_actions))
		var exact: bool = active.ok and active.run.state == run.state and active.run.journal == run.journal \
			and active.combat == rules.replay(options, opening_actions)
		if difficulty >= RISING_TOLL:
			exact = exact and active.combat.turn == 4 and active.combat.enemies[0].status.strength == 2 \
				and combat.commands.filter(func(command): return command.type == "potion").size() <= 1
		if difficulty == FINAL_MEASURE:
			exact = exact and active.combat.bossFourthCardBlock == 4 and active.combat.cardsPlayedThisTurn == 0
		var accepted: bool = run.finish_combat(combat).ok
		var completed := Snapshot.restore(Snapshot.take(run))
		_check(label, options.openingHandSize == 4 and won and exact and accepted and run.state.trial_result == "victory"
			and completed.ok and completed.run.state == run.state and completed.run.journal == run.journal)

func _report_ladder(first_seed: int, seed_count: int, version := LADDER_VERSION, first_oath := 3,
		repeat_shop_purchases := false) -> void:
	for character in Characters.IDS:
		var config := {"character": character, "tactical": true, "adaptive": true,
			"repeat_shop_purchases": repeat_shop_purchases}
		for difficulty in range(first_oath, Campaign.oath_count(version)):
			var clean := true
			var stats := {"wins": 0, "final_arrivals": 0, "turns": 0, "combats": 0,
				"potions_claimed": 0, "removals": 0, "transactions": 0, "winning_seed": -1, "death_acts": [0, 0, 0]}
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
				stats.transactions += played.purchases + played.relics_bought + played.supplies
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
