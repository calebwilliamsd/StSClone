extends SceneTree

# The game's sound wiring: enemy sound names, music contexts per room and act,
# the cues combat events make, generic stand-ins for missing enemy files, the
# sounds menus and the route ask for, and that listening never changes a fight.
const Bank = preload("res://scripts/slice/slice_audio.gd")
const BattleSounds = preload("res://scripts/battle_sounds.gd")
const Music = preload("res://scripts/music_player.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const Slice = preload("res://scripts/slice/slice_battle.gd")
const ActScene = preload("res://scenes/act_screen.tscn")
const Save = preload("res://scripts/run_save.gd")

var checks := 0
var failures := 0

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_slugs()
	_contexts()
	_enemy_cues()
	_combat_layers()
	_fallbacks()
	_files()
	_read_only()
	await _screens()
	print("Audio checks: %d total, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _names(cues: Array) -> Array:
	return cues.map(func(cue): return cue.sound)

func _slugs() -> void:
	var cases := {
		"The Still Engine": "the_still_engine", "Thief's X": "thief_s_x", "Bell-Clasp": "bell_clasp",
		"  Hollow   Crown!! ": "hollow_crown", "Sexton of Glass": "sexton_of_glass", "A--B__C": "a_b_c",
		"Knell Effigy 2": "knell_effigy_2", "Échoes": "choes", "": "", "___": "", "UPPER case": "upper_case",
	}
	for name in cases:
		_check("slug of '%s' is '%s' (got '%s')" % [name, cases[name], Bank.slug(name)], Bank.slug(name) == cases[name])
	_check("an enemy cue names its file under assets/audio/enemies",
		Bank.enemy_path("the_still_engine", "intro") == "res://assets/audio/enemies/the_still_engine/intro.ogg")

func _contexts() -> void:
	var expected := {
		"fight": ["fight_1", "fight_2", "fight_3"], "elite": ["elite_1", "elite_2", "elite_3"],
		"boss": ["boss_1", "boss_2", "boss_3"], "trial": ["boss_3", "boss_3", "boss_3"],
		"shop": ["shop", "shop", "shop"], "rest": ["rest", "rest", "rest"], "event": ["event", "event", "event"],
		"treasure": ["map_1", "map_2", "map_3"], "": ["map_1", "map_2", "map_3"],
	}
	for kind in expected:
		for act in range(3):
			var context := Music.context_for_room(kind, act)
			_check("room '%s' in act %d plays %s (got %s)" % [kind, act + 1, expected[kind][act], context],
				context == expected[kind][act] and Music.TRACKS.has(context))
	_check("a later act than the last keeps the last act's music", Music.context_for_room("fight", 7) == "fight_3")
	_check("without an act the generic contexts stay", Music.context_for_room("elite") == "elite"
		and Music.context_for_room("boss") == "boss" and Music.context_for_room("trial") == "boss"
		and Music.context_for_room("fight") == "fight")
	_check("each act has its own route music", Music.map_context(0) == "map_1" and Music.map_context(1) == "map_2"
		and Music.map_context(2) == "map_3")
	for context in ["title", "map_1", "map_2", "map_3", "fight_1", "fight_2", "fight_3", "elite_1", "elite_2", "elite_3",
			"boss_1", "boss_2", "boss_3", "shop", "rest", "event", "victory", "defeat"]:
		var listed: Array = Music.TRACKS.get(context, [])
		_check("the %s context lists its own file first" % context,
			not listed.is_empty() and listed[0] == "res://assets/music/%s.ogg" % context)
	for kind in ["map", "fight", "elite", "boss"]:
		for act in range(1, 4):
			_check("%s_%d falls back to the generic %s track" % [kind, act, kind],
				Music.TRACKS["%s_%d" % [kind, act]].has("res://assets/music/%s.ogg" % kind))
	_check("victory and defeat play once, everything else loops",
		not Music.loops("victory") and not Music.loops("defeat") and Music.loops("fight_2") and Music.loops("title"))

func _enemy_cues() -> void:
	var hero := "Hero"
	# An enemy strikes the hero twice in one attack: one wind-up for the packet.
	var cues := BattleSounds.cues({"type": "end"}, [
		{"kind": "damage", "actor": hero, "target": -1, "amount": 7, "absorbed": 0, "source": "The Still Engine"},
		{"kind": "damage", "actor": hero, "target": -1, "amount": 7, "absorbed": 0, "source": "The Still Engine"},
		{"kind": "block", "actor": "Thief's X", "amount": 6},
		{"kind": "damage", "actor": hero, "target": -1, "amount": 4, "absorbed": 0, "source": "Thief's X"}], hero)
	var names := _names(cues)
	_check("an enemy's attack plays its attack cue once per strike",
		names.count("enemy:the_still_engine:attack") == 1 and names.count("enemy:thief_s_x:attack") == 1)
	_check("the generic impact still sounds under an enemy attack", names.has("hit_light"))
	_check("an enemy gaining Block plays its block cue", names.has("enemy:thief_s_x:block") and not names.has("block_gain"))
	var wind_up: Dictionary = cues.filter(func(cue): return cue.sound == "enemy:the_still_engine:attack")[0]
	var impact: Dictionary = cues.filter(func(cue): return cue.sound == "hit_light")[0]
	_check("the attack winds up before its impact", wind_up.at < impact.at)

	cues = BattleSounds.cues({"type": "play"}, [
		{"kind": "play", "card": "Strike"},
		{"kind": "damage", "actor": "Kiln Warden", "target": 0, "amount": 6, "absorbed": 0, "source": hero},
		{"kind": "damage", "actor": "Kiln Warden", "target": 0, "amount": 6, "absorbed": 0, "source": hero},
		{"kind": "damage", "actor": "Bell-Clasp", "target": 1, "amount": 12, "absorbed": 0, "source": hero},
		{"kind": "death", "actor": "Bell-Clasp"}], hero)
	names = _names(cues)
	var hurt: Array = cues.filter(func(cue): return cue.sound == "enemy:kiln_warden:hurt")
	_check("the hero's hit plays the enemy's hurt cue once, layered on the impact",
		hurt.size() == 1 and cues.any(func(cue): return cue.sound == "hit_light" and is_equal_approx(cue.at, hurt[0].at)))
	_check("a killing blow plays the hurt and then the death cue",
		names.has("enemy:bell_clasp:hurt") and names.has("enemy:bell_clasp:death")
		and names.find("enemy:bell_clasp:death") > names.find("enemy:bell_clasp:hurt"))
	_check("a fully blocked hit makes no hurt cue", not _names(BattleSounds.cues({"type": "play"}, [
		{"kind": "damage", "actor": "Kiln Warden", "target": 0, "amount": 0, "absorbed": 5, "source": hero}], hero)).has("enemy:kiln_warden:hurt"))

	# Non-attack moves: an event the move logs, or a debuff its intent promised.
	cues = BattleSounds.cues({"type": "end"}, [
		{"kind": "lull", "actor": "Lull Lantern", "amount": 2},
		{"kind": "status", "actor": hero, "key": "weak", "amount": 1},
		{"kind": "status", "actor": "Rope Toller", "key": "strength", "amount": 2},
		{"kind": "turn", "turn": 2}], hero, {"foes": [
			{"name": "Lull Lantern", "hp": 30, "intent": {"kind": "lull"}},
			{"name": "Drowned Bosun", "hp": 12, "intent": {"kind": "weak"}},
			{"name": "Rope Toller", "hp": 38, "intent": {"kind": "strength"}},
			{"name": "Pall Bearer", "hp": 42, "intent": {"kind": "attack"}},
			{"name": "Mute Pilgrim", "hp": 20, "intent": null}]})
	names = _names(cues)
	_check("a move that logs itself plays the enemy's cast cue", names.has("enemy:lull_lantern:cast"))
	_check("a debuff landing on the hero plays the cast cue of the enemy that meant it", names.has("enemy:drowned_bosun:cast"))
	_check("an enemy buffing itself plays its cast cue", names.has("enemy:rope_toller:cast"))
	_check("an attacking enemy never casts", not names.has("enemy:pall_bearer:cast"))
	_check("an enemy with no intent shown stays quiet", not names.has("enemy:mute_pilgrim:cast"))

	var intro := BattleSounds.intro_cues([{"name": "Tide Anchor", "maxHp": 40}, {"name": "The Saltcoil", "maxHp": 120}], "boss")
	_check("a boss fight opens with the strongest enemy's intro", _names(intro) == ["enemy:the_saltcoil:intro"])
	_check("an elite announces itself too", _names(BattleSounds.intro_cues([{"name": "Chain Regent", "maxHp": 90}], "elite")) == ["enemy:chain_regent:intro"])
	_check("the Underworks counts as a boss", _names(BattleSounds.intro_cues([{"name": "The Still Engine", "maxHp": 300}], "trial")) == ["enemy:the_still_engine:intro"])
	_check("an ordinary fight has no intro", BattleSounds.intro_cues([{"name": "Ash Hound", "maxHp": 17}], "fight").is_empty())

	# A long multi-enemy chain keeps both caps.
	var chain: Array = [{"kind": "play", "card": "Flurry"}]
	for i in range(30):
		chain.append({"kind": "damage", "actor": "Foe %d" % (i % 10), "target": i % 10, "amount": 3, "absorbed": 0, "source": hero})
		chain.append({"kind": "death", "actor": "Foe %d" % (i % 10)})
	cues = BattleSounds.cues({"type": "play"}, chain, hero, {"hero": "bellkeeper"})
	var voices := cues.filter(func(cue): return cue.sound.begins_with("enemy:") or cue.sound.begins_with("hero_"))
	_check("enemy voices are capped", voices.size() <= BattleSounds.MAX_VOICES)
	_check("generic cues keep their cap", cues.size() - voices.size() <= BattleSounds.MAX_CUES)

func _combat_layers() -> void:
	var hero := "Hero"
	var names := _names(BattleSounds.cues({"type": "play"}, [{"kind": "play", "card": "Strike"}], hero, {"hero": "glasswright"}))
	_check("each hero layers its own flavor on a played card", names == ["card_play", "hero_glasswright"])
	for id in BattleSounds.HERO_FLAVORS:
		_check("%s has a flavor sound" % id, Bank.SFX_VOLUMES.has(BattleSounds.HERO_FLAVORS[id]))
	_check("a potion on the hero is drunk", _names(BattleSounds.cues({"type": "potion"}, [{"kind": "potion", "id": "x", "slot": 0}], hero)).has("potion_drink"))
	_check("a potion at an enemy is thrown", _names(BattleSounds.cues({"type": "potion"}, [{"kind": "potion", "id": "x", "slot": 0, "target": 1}], hero)).has("potion_throw"))
	names = _names(BattleSounds.cues({"type": "end"}, [
		{"kind": "damage", "actor": "Foe", "target": 0, "amount": 3, "absorbed": 0, "source": "", "status": "poison"}], hero))
	_check("poison and burn damage ticks instead of striking", names.has("status_tick") and not names.has("hit_light"))
	names = _names(BattleSounds.cues({"type": "play"}, [{"kind": "move", "uid": 4, "to": "exhaust"}], hero))
	_check("an exhausted card burns", names.has("card_exhaust"))
	var turn := BattleSounds.cues({"type": "end"}, [{"kind": "turn", "turn": 3}], hero,
		{"piles_before": {"hand": [1, 2, 3], "draw": 2, "discard": 4}, "piles_after": {"hand": [5, 6, 7, 8, 9], "draw": 3, "discard": 0},
		"hp_before": 10, "hp": 10, "max_hp": 80})
	names = _names(turn)
	_check("a new turn starts, refills energy and rings the bell",
		names.has("turn_start") and names.has("energy_gain") and names.has("turn_bell"))
	_check("the hand is discarded, the discard reshuffled and new cards drawn",
		names.has("card_discard") and names.has("shuffle") and names.has("card_draw"))
	_check("a turn begun under the line warns with a heartbeat", names.has("low_hp"))
	names = _names(BattleSounds.cues({"type": "play"}, [{"kind": "damage", "actor": hero, "target": -1, "amount": 9, "absorbed": 0, "source": "Foe"}],
		hero, {"hp_before": 30, "hp": 21, "max_hp": 80}))
	_check("falling under the line sounds the heartbeat", names.has("low_hp"))
	names = _names(BattleSounds.cues({"type": "play"}, [{"kind": "damage", "actor": hero, "target": -1, "amount": 9, "absorbed": 0, "source": "Foe"}],
		hero, {"hp_before": 70, "hp": 61, "max_hp": 80}))
	_check("healthy heroes hear no heartbeat", not names.has("low_hp"))

func _fallbacks() -> void:
	var bank = Bank.new()
	root.add_child(bank)
	var missing := "enemy:no_such_enemy_%d" % Time.get_ticks_usec()
	_check("a missing death falls back to the generic death", bank.resolve(missing + ":death").name == "enemy_death"
		and bank.resolve(missing + ":death").stream != null)
	_check("a missing block falls back to the generic enemy Block", bank.resolve(missing + ":block").name == "enemy_block")
	_check("a missing cast falls back to the generic cast", bank.resolve(missing + ":cast").name == "enemy_cast")
	_check("a missing intro falls back to the boss intro", bank.resolve(missing + ":intro").name == "boss_intro")
	_check("a missing attack or hurt is silent: the generic impact already sounds",
		bank.resolve(missing + ":attack").stream == null and bank.resolve(missing + ":hurt").stream == null)
	_check("a missing file is looked up once", bank.lazy.has(Bank.enemy_path(missing.get_slice(":", 1), "attack")))
	_check("unknown names resolve to nothing", bank.resolve("enemy:x").stream == null and bank.resolve("no_such_sound").stream == null
		and bank.resolve("enemy:foe:sing").stream == null)
	for cue in ["attack", "hurt", "death", "block", "cast", "intro", "sing"]:
		bank.play(missing + ":" + cue)
	bank.play("no_such_sound")
	_check("playing missing sounds is harmless", true)
	_check("the voice pool is large enough for layered cues", bank.players.size() >= BattleSounds.MAX_CUES + BattleSounds.MAX_VOICES)
	bank.queue_free()

# Every sound the code names exists as a generated file.
func _files() -> void:
	for sound in Bank.VOLUMES:
		_check("slice sound %s exists" % sound, ResourceLoader.exists(Bank.DIRECTORY + sound + ".wav"))
	for sound in Bank.SFX_VOLUMES:
		_check("game sound %s exists" % sound, ResourceLoader.exists(Bank.sfx_path(sound)))
	for cue in Bank.ENEMY_FALLBACKS:
		var fallback: String = Bank.ENEMY_FALLBACKS[cue]
		_check("the %s stand-in is a known sound" % cue, fallback.is_empty() or Bank.VOLUMES.has(fallback) or Bank.SFX_VOLUMES.has(fallback))
	# Sound names written into the scripts: in the calls that play them and in
	# the cues they build, ternaries included.
	var patterns := [
		RegEx.create_from_string("(?:\\.ui|audio\\.play|sounds\\.append)\\(\\s*\"([a-z_]+)\""),
		RegEx.create_from_string("\"sound\":\\s*\"([a-z_]+)\""),
		RegEx.create_from_string("\"deny_sound\",\\s*\"([a-z_]+)\""),
		RegEx.create_from_string("(?:\\.ui|audio\\.play|sounds\\.append|\"sound\":).*\\belse\\s+\"([a-z_]+)\""),
	]
	var enemy_cue := RegEx.create_from_string("enemy_cue\\([^,]+,\\s*\"([a-z_]+)\"\\)")
	var named := {}
	var cues_named := {}
	for path in _scripts("res://scripts"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			for pattern in patterns:
				for found in pattern.search_all(line):
					named[found.get_string(1)] = path
			for found in enemy_cue.search_all(line):
				cues_named[found.get_string(1)] = path
	_check("the scripts name sounds (%d found)" % named.size(), named.size() > 50)
	for sound in named:
		var known: bool = Bank.VOLUMES.has(sound) or Bank.SFX_VOLUMES.has(sound)
		_check("%s, named in %s, is a generated sound" % [sound, named[sound]], known)
	_check("the combat sounds ask for every enemy cue", cues_named.size() == Bank.ENEMY_CUES.size())
	for cue in cues_named:
		_check("enemy cue %s is one the bank knows" % cue, Bank.ENEMY_CUES.has(cue))
	var unused: Array = []
	for sound in Bank.SFX_VOLUMES:
		if not named.has(sound) and not BattleSounds.HERO_FLAVORS.values().has(sound) \
				and not Bank.ENEMY_FALLBACKS.values().has(sound):
			unused.append(sound)
	_check("every generated game sound is played somewhere (unused: %s)" % [unused], unused.is_empty())

func _scripts(folder: String) -> Array:
	var found: Array = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(sub)))
	return found

# Sound only listens: building every cue with every piece of context, intents
# included, leaves the same fight as building none.
func _read_only() -> void:
	var finals: Array = []
	var heard := 0
	for listening in [false, true]:
		var rules := Rules.new()
		var combat: Dictionary = rules.start({"seed": 11, "deck": Slice.DECK.duplicate(), "encounter": Slice.ENCOUNTER})
		for step in range(60):
			if combat.result != null:
				break
			var start: int = combat.events.size()
			var context := {}
			if listening:
				context = {"foes": rules.view(combat).enemies, "hero": "bellkeeper", "hp_before": combat.player.hp,
					"piles_before": _piles(combat)}
			var command := {"type": "end"}
			for uid in combat.piles.hand.map(func(card): return card.uid):
				var attempt := {"type": "play", "uid": uid, "target": 0}
				if rules.dispatch(combat, attempt).ok:
					command = attempt
					break
			if command.type == "end":
				rules.dispatch(combat, command)
			if listening:
				context["piles_after"] = _piles(combat)
				context["hp"] = combat.player.hp
				context["max_hp"] = combat.player.maxHp
				heard += BattleSounds.cues(command, combat.events.slice(start), combat.player.name, context).size()
		finals.append(var_to_str(combat))
	_check("listening heard the fight", heard > 50)
	_check("listening never changes a fight", finals[0] == finals[1])

func _piles(combat: Dictionary) -> Dictionary:
	return {"hand": combat.piles.hand.map(func(card): return card.uid),
		"draw": combat.piles.draw.size(), "discard": combat.piles.discard.size()}

# The route and the menus ask for their sounds on the player's actions, and a
# headless run plays none of them.
func _screens() -> void:
	var shared = Bank.shared()
	_check("the music player keeps a sound bank for menus", shared != null and shared.process_mode == Node.PROCESS_MODE_ALWAYS)
	var save_path := "user://test-audio-%d.dat" % Time.get_ticks_usec()
	var settings_path := "user://test-audio-%d.json" % Time.get_ticks_usec()
	var screen = ActScene.instantiate()
	screen.save_path = save_path
	screen.ledger_path = ""
	screen.settings_path = settings_path
	root.add_child(screen)
	await process_frame
	screen.seed_input.text = "42"
	screen.new_run_button.pressed.emit()
	await process_frame
	_check("the first act's route plays map_1", screen.music_context() == "map_1")
	Bank.heard.clear()
	var room: String = screen.run.legal_rooms()[0]
	# The opening gift would come first. test_long_climb_screen.gd covers it.
	screen.run.state.erase("gifts")
	screen._enter_room(room)
	await process_frame
	_check("entering a room selects it and travels", Bank.heard.slice(0, 2) == ["map_select", "travel"])
	_check("a fight in the first act plays its music", screen.music_context() == Music.context_for_room(str(screen.run.state.roomKind), 0))
	_check("the battle knows its room", screen.battle.room_kind == str(screen.run.state.roomKind))
	var before: Dictionary = screen._sound_state()
	var boss_relic := ""
	for id in screen.relics:
		if screen.relics[id].get("boss", false) and not screen.run.state.relics.has(id):
			boss_relic = id
			break
	screen.run.state.gold += 40
	screen.run.state.relics.append(boss_relic)
	before["potions"] = before.potions - 1
	Bank.heard.clear()
	screen._change_sounds(before)
	_check("gold, a boss relic and a potion each sound (heard %s)" % [Bank.heard],
		Bank.heard.has("gold_gain") and Bank.heard.has("boss_relic") and Bank.heard.has("potion_gain"))
	before = screen._sound_state()
	before["phase"] = "shop"
	screen.run.state.gold -= 30
	screen.run.state.deck.pop_back()
	Bank.heard.clear()
	screen._change_sounds(before)
	_check("buying a card removal at the merchant spends gold and removes a card",
		Bank.heard.has("shop_buy") and Bank.heard.has("gold_spend") and Bank.heard.has("card_remove"))
	before = screen._sound_state()
	before["phase"] = "rest"
	before["hp"] = before.hp - 10
	before["upgraded"] = before.upgraded - 1
	Bank.heard.clear()
	screen._change_sounds(before)
	_check("resting heals and the smith upgrades", Bank.heard.has("rest_heal") and Bank.heard.has("card_upgrade"))
	before = screen._sound_state()
	before["phase"] = "reward"
	screen.run.state.phase = "route"
	Bank.heard.clear()
	screen._change_sounds(before)
	_check("leaving a reward untaken skips it", Bank.heard == ["reward_skip"])
	before = screen._sound_state()
	before["act"] = 0
	screen.run.state.act = 1
	Bank.heard.clear()
	screen._change_sounds(before)
	_check("a new act sounds its transition", Bank.heard.has("act_transition"))
	_check("a battle in the second act plays that act's music",
		screen.music_context() == Music.context_for_room(str(screen.run.state.roomKind), 1) and screen.music_context().ends_with("_2"))
	screen.run.state.act = 0
	screen.pause_menu.open()
	screen.pause_menu.close()
	_check("the pause menu opens and closes with a sound", Bank.heard.has("menu_open") and Bank.heard.has("menu_close"))
	screen.settings_dialog.open()
	var slider: Range = screen.settings_dialog.volumes["sfx_volume"]
	slider.value = 56 if slider.value == 55 else 55
	screen.settings_dialog.hide()
	_check("the settings sliders tick", Bank.heard.has("slider_tick"))
	_check("nothing plays in a headless run", shared == null or shared.players.all(func(player): return not player.playing))
	screen.queue_free()
	await process_frame
	Save.remove(save_path)
	for path in [settings_path, settings_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
