extends Node
## Plays the slice's synthesized sounds. Missing files are skipped, so the
## slice still runs before the sounds are generated.

const DIRECTORY := "res://assets/slice/audio/"
const VOLUMES := {
	"ambience": -15.0, "card_draw": -13.0, "card_hover": -24.0, "card_play": -9.0,
	"hit_light": -6.0, "hit_heavy": -3.0, "block_gain": -9.0, "block_hit": -7.0,
	"turn_bell": -7.0, "enemy_turn": -8.0, "shuffle": -12.0, "exhaust": -10.0,
	"victory": -5.0, "defeat": -6.0, "button": -14.0, "deny": -12.0, "power": -8.0,
	"buff": -9.0, "debuff": -9.0, "heal": -9.0, "boss_intro": -4.0
}

const Settings = preload("res://scripts/game_settings.gd")
const Music = preload("res://scripts/music_player.gd")

var streams := {}
var players: Array[AudioStreamPlayer] = []
var ambience: AudioStreamPlayer
var muted := false

func _ready() -> void:
	Settings.ensure_buses()
	for sound in VOLUMES:
		var path: String = DIRECTORY + sound + ".wav"
		if ResourceLoader.exists(path):
			streams[sound] = load(path)
	for i in range(14):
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

func play(sound: String, pitch_spread := 0.06, volume_offset := 0.0) -> void:
	if muted or not streams.has(sound):
		return
	for player in players:
		if not player.playing:
			player.stream = streams[sound]
			player.volume_db = VOLUMES[sound] + volume_offset
			player.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
			player.play()
			return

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
