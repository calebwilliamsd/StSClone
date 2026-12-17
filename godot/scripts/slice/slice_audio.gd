extends Node
## Plays the game's synthesized sounds. Three kinds of name are understood:
##   "hit_light"                the slice's sounds in assets/slice/audio/ (.wav)
##   "gold_gain"                the game's sounds in assets/audio/sfx/ (.ogg)
##   "enemy:<slug>:<cue>"       one enemy's own sound in assets/audio/enemies/
## Missing files are skipped, or stand in for a generic sound, so the game runs
## before any sound is generated. Sound only listens: nothing here reads or
## changes a fight.

const DIRECTORY := "res://assets/slice/audio/"
const SFX_DIRECTORY := "res://assets/audio/sfx/"
const ENEMY_DIRECTORY := "res://assets/audio/enemies/"
# Trims in dB. The sounds were regenerated with more body; each trim keeps the
# loudness the slice was mixed at (the old trim plus the difference in peak
# loudness between the old and new file).
const VOLUMES := {
	"ambience": -17.0, "card_draw": -14.0, "card_hover": -23.0, "card_play": -9.5,
	"hit_light": -8.5, "hit_heavy": -5.5, "block_gain": -10.0, "block_hit": -10.0,
	"turn_bell": -9.5, "enemy_turn": -9.0, "shuffle": -14.5, "exhaust": -11.5,
	"victory": -8.5, "defeat": -8.0, "button": -15.5, "deny": -13.0, "power": -12.5,
	"buff": -10.5, "debuff": -11.0, "heal": -12.0, "boss_intro": -5.0
}
# The game's own sounds, trimmed so each family sits at its place in the mix:
# menu and route ticks well under the music, rewards level with it, a boss
# relic and an act change over it, and the hero flavors quietly under a card.
const SFX_VOLUMES := {
	"map_hover": -11.5, "map_select": -11.5, "travel": -11.5, "act_transition": -5.5,
	"gold_gain": -7.5, "gold_spend": -9.0, "gold_short": -12.5, "shop_buy": -7.5,
	"relic_gain": -9.0, "boss_relic": -6.0, "potion_gain": -12.5, "potion_drink": -7.0,
	"potion_throw": -9.5, "reward_reveal": -9.5, "card_pick": -8.0, "reward_skip": -15.0,
	"card_upgrade": -6.0, "rest_heal": -8.5, "card_remove": -7.5, "chest_open": -7.5,
	"event_choice": -11.5, "deck_open": -7.5, "deck_close": -13.5, "menu_open": -14.0,
	"menu_close": -16.0, "tooltip": -15.0, "slider_tick": -9.5, "turn_start": -11.5,
	"energy_gain": -17.0, "card_exhaust": -2.5, "card_discard": -7.0, "status_tick": -5.0,
	"low_hp": -7.5, "hero_bellkeeper": -15.0, "hero_glasswright": -18.0,
	"hero_mothbinder": -11.5, "hero_starreader": -16.5, "enemy_death": -7.0,
	"enemy_block": -9.5, "enemy_cast": -9.5
}
# Each enemy cue sits at its own level, under or over the generic impacts.
const ENEMY_CUES := ["attack", "hurt", "death", "block", "cast", "intro"]
const ENEMY_VOLUMES := {"attack": -8.0, "hurt": -9.0, "death": -6.0, "block": -10.0, "cast": -8.0, "intro": -5.0}
# When an enemy has no file for a cue, the generic sound plays instead. An
# empty name means silence: the generic impact already sounds for a hit.
const ENEMY_FALLBACKS := {"attack": "", "hurt": "", "death": "enemy_death", "block": "enemy_block",
	"cast": "enemy_cast", "intro": "boss_intro"}
const VOICES := 24
const SHARED_PATH := "/root/MusicPlayer/Effects"

const Settings = preload("res://scripts/game_settings.gd")
const Music = preload("res://scripts/music_player.gd")

# Sounds asked for through ui(), newest last, so tests can see what a player's
# action would have played even where nothing is heard.
static var heard: Array = []

var streams := {}
var players: Array[AudioStreamPlayer] = []
var ambience: AudioStreamPlayer
var muted := false
# Enemy and game sounds load the first time they are asked for; a missing file
# is remembered as null.
var lazy := {}

func _ready() -> void:
	Settings.ensure_buses()
	for sound in VOLUMES:
		var path: String = DIRECTORY + sound + ".wav"
		if ResourceLoader.exists(path):
			streams[sound] = load(path)
	for i in range(VOICES):
		var player := AudioStreamPlayer.new()
		player.bus = Settings.SFX_BUS
		add_child(player)
		players.append(player)
	ambience = AudioStreamPlayer.new()
	ambience.bus = Settings.MUSIC_BUS
	add_child(ambience)
	ambience.finished.connect(func():
		if not muted:
			ambience.play())

# The file one enemy cue plays, from the enemy's slug.
static func enemy_path(enemy_slug: String, cue: String) -> String:
	return ENEMY_DIRECTORY + enemy_slug + "/" + cue + ".ogg"

static func sfx_path(sound: String) -> String:
	return SFX_DIRECTORY + sound + ".ogg"

# "The Still Engine" -> the_still_engine, "Thief's X" -> thief_s_x: lower case,
# every run of characters outside a-z and 0-9 becomes one underscore, and no
# underscore is left at either end.
static func slug(display_name: String) -> String:
	var out := ""
	var gap := false
	var lowered := display_name.to_lower()
	for index in range(lowered.length()):
		var code := lowered.unicode_at(index)
		if (code >= 97 and code <= 122) or (code >= 48 and code <= 57):
			if gap and not out.is_empty():
				out += "_"
			out += char(code)
			gap = false
		else:
			gap = true
	return out

# What a sound name plays: {"stream": stream or null, "volume": dB, "name": the
# sound that stands in}. An enemy cue with no file of its own resolves to its
# generic stand-in, or to nothing.
func resolve(sound: String) -> Dictionary:
	if streams.has(sound):
		return {"stream": streams[sound], "volume": VOLUMES[sound], "name": sound}
	if SFX_VOLUMES.has(sound):
		var stream: AudioStream = _lazy(sfx_path(sound))
		return {"stream": stream, "volume": SFX_VOLUMES[sound], "name": sound if stream != null else ""}
	if sound.begins_with("enemy:"):
		var parts := sound.split(":")
		if parts.size() == 3 and parts[2] in ENEMY_CUES:
			var stream: AudioStream = _lazy(enemy_path(parts[1], parts[2]))
			if stream != null:
				return {"stream": stream, "volume": ENEMY_VOLUMES[parts[2]], "name": sound}
			var fallback: String = ENEMY_FALLBACKS[parts[2]]
			if not fallback.is_empty():
				return resolve(fallback)
	return {"stream": null, "volume": 0.0, "name": ""}

func _lazy(path: String) -> AudioStream:
	if not lazy.has(path):
		lazy[path] = load(path) if ResourceLoader.exists(path) else null
	return lazy[path]

func play(sound: String, pitch_spread := 0.06, volume_offset := 0.0) -> void:
	if muted or players.is_empty():
		return
	var found := resolve(sound)
	if found.stream == null:
		return
	var player := _free_voice()
	player.stream = found.stream
	player.volume_db = found.volume + volume_offset
	player.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	player.play()

# A free voice, or the one that has played longest when all are busy, so a
# new cue is never dropped.
func _free_voice() -> AudioStreamPlayer:
	var oldest := players[0]
	for player in players:
		if not player.playing:
			return player
		if player.get_playback_position() > oldest.get_playback_position():
			oldest = player
	oldest.stop()
	return oldest

# Plays a sound after a short wait, unless the bank has left the tree.
func play_later(sound: String, delay := 0.0, pitch_spread := 0.03, volume_offset := 0.0) -> void:
	if delay <= 0.0 or not is_inside_tree():
		play(sound, pitch_spread, volume_offset)
		return
	get_tree().create_timer(delay, true).timeout.connect(func():
		if is_inside_tree():
			play(sound, pitch_spread, volume_offset))

# The music player owns the music bus when it is running, and plays this
# same loop where a context has no track of its own.
func start_ambience() -> void:
	if muted or not streams.has("ambience") or Music.present():
		return
	ambience.stream = streams["ambience"]
	ambience.volume_db = VOLUMES["ambience"]
	ambience.play()

func set_muted(value: bool) -> void:
	muted = value
	if muted:
		ambience.stop()
		for player in players:
			player.stop()
	else:
		start_ambience()

# The bank the music player keeps for menus and the route. It outlives any one
# screen, so a sound started on the way out is not cut. Missing in tests that
# build screens by hand.
static func shared() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(SHARED_PATH)

# A sound for something the player just did in a menu or on the route. It is
# recorded for tests, but headless runs play nothing.
static func ui(sound: String, delay := 0.0, volume_offset := 0.0) -> void:
	heard.append(sound)
	if heard.size() > 64:
		heard.pop_front()
	if DisplayServer.get_name() == "headless":
		return
	var bank := shared()
	if bank != null:
		bank.play_later(sound, delay, 0.03, volume_offset)
