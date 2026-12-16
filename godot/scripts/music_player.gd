extends Node

# Plays one music loop per part of the game and crossfades when the part
# changes. It is an autoload (MusicPlayer), so the music carries on across
# scene changes and keeps playing while the game is paused.
#
# To add a real track, put the file in res://assets/music/ and list its path
# under its context below. The first file that exists is played. A context
# with no file falls back to the ambience loop, so a missing file is never an
# error.
const TRACKS := {
	"title": ["res://assets/music/title.ogg"],
	"map": ["res://assets/music/map.ogg"],
	"fight": ["res://assets/music/fight.ogg"],
	"elite": ["res://assets/music/elite.ogg"],
	"boss": ["res://assets/music/boss.ogg"],
	"victory": ["res://assets/music/victory.ogg"],
	"defeat": ["res://assets/music/defeat.ogg"],
}
const FALLBACK := "res://assets/slice/audio/ambience.wav"
# The ambience was mixed as a quiet bed under sound effects; real tracks sit higher.
const FALLBACK_DB := -15.0
const TRACK_DB := -8.0
const SILENT_DB := -60.0
const FADE_SECONDS := 1.6
const NODE_PATH := "/root/MusicPlayer"

const Settings = preload("res://scripts/game_settings.gd")

var tracks: Dictionary = TRACKS.duplicate(true)
var context := ""
var current_path := ""
var players: Array[AudioStreamPlayer] = []
var active := 0
var fade: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.ensure_buses()
	for i in range(2):
		var player := AudioStreamPlayer.new()
		player.bus = Settings.MUSIC_BUS
		player.volume_db = SILENT_DB
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.finished.connect(_loop.bind(player))
		add_child(player)
		players.append(player)

# The file a context plays: its first listed track that exists, else the
# ambience loop, else nothing.
func resolve(name: String) -> String:
	for path in tracks.get(name, []):
		if ResourceLoader.exists(path):
			return path
	return FALLBACK if ResourceLoader.exists(FALLBACK) else ""

func is_placeholder(name: String) -> bool:
	return resolve(name) == FALLBACK

# Switches to a context. The same file keeps playing without a restart, so
# moving between contexts that share a track never stutters.
func play(name: String) -> void:
	if not TRACKS.has(name) and not tracks.has(name):
		push_warning("Unknown music context: " + name)
		return
	context = name
	var path := resolve(name)
	if path == current_path and (path.is_empty() or players[active].playing or DisplayServer.get_name() == "headless"):
		return
	current_path = path
	var old := players[active]
	active = 1 - active
	var next := players[active]
	if fade != null and fade.is_valid():
		fade.kill()
	next.stop()
	var target := FALLBACK_DB if path == FALLBACK else TRACK_DB
	# Headless runs (tests, servers) have no speakers; the choice of track is
	# still made and recorded, but nothing is streamed.
	if not path.is_empty() and DisplayServer.get_name() != "headless":
		next.stream = load(path)
		next.volume_db = SILENT_DB
		next.play()
	if not is_inside_tree():
		old.stop()
		next.volume_db = target
		return
	fade = create_tween().set_parallel(true)
	if next.playing:
		fade.tween_property(next, "volume_db", target, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	if old.playing:
		fade.tween_property(old, "volume_db", SILENT_DB, FADE_SECONDS).set_trans(Tween.TRANS_SINE)
	fade.chain().tween_callback(old.stop)

func stop() -> void:
	context = ""
	current_path = ""
	for player in players:
		player.stop()

func playing_path() -> String:
	var player := players[active]
	return player.stream.resource_path if player.playing and player.stream != null else ""

# Lets go of the streams on the way out, so quitting mid-track leaks nothing.
func _exit_tree() -> void:
	if fade != null and fade.is_valid():
		fade.kill()
	for player in players:
		player.stop()
		player.stream = null

func _loop(player: AudioStreamPlayer) -> void:
	if player == players[active] and not current_path.is_empty():
		player.play()

# Screens call this. It does nothing where the autoload is missing, such as a
# test that builds a screen by hand.
static func request(name: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var player := tree.root.get_node_or_null(NODE_PATH)
	if player != null:
		player.play(name)

static func present() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.root != null and tree.root.get_node_or_null(NODE_PATH) != null

# The music for a campaign room: elite and boss rooms have their own.
static func context_for_room(room_kind: String) -> String:
	match room_kind:
		"elite":
			return "elite"
		"boss", "trial":
			return "boss"
	return "fight"
