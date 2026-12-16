extends SceneTree

# The finished game's audio is all there: every music context has its own
# track, and every enemy the player can meet has its attack, hurt and death
# sounds. The music and enemy sounds are made on other branches, so this test
# only passes once those are merged in.
const Bank = preload("res://scripts/slice/slice_audio.gd")
const Music = preload("res://scripts/music_player.gd")
const Rules = preload("res://scripts/combat_rules.gd")
const CONTEXTS := ["title", "map_1", "map_2", "map_3", "fight_1", "fight_2", "fight_3", "elite_1", "elite_2", "elite_3",
	"boss_1", "boss_2", "boss_3", "shop", "rest", "event", "victory", "defeat"]
const REQUIRED_CUES := ["attack", "hurt", "death"]

var checks := 0
var missing: Array = []

func _check(label: String, result: bool) -> void:
	checks += 1
	if not result:
		missing.append(label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for context in CONTEXTS:
		var path := "res://assets/music/%s.ogg" % context
		_check("music " + path, ResourceLoader.exists(path))
	var player = root.get_node_or_null(Music.NODE_PATH)
	_check("the music player autoload", player != null)
	if player != null:
		for context in Music.TRACKS:
			_check("a track for the %s context" % context, player.resolve(context) != Music.FALLBACK)
	var names := {}
	for fight in Rules.new().fights.values():
		for enemy in fight:
			names[str(enemy.name)] = true
	_check("enemies to check", names.size() > 50)
	for name in names:
		for cue in REQUIRED_CUES:
			var path := Bank.enemy_path(Bank.slug(name), cue)
			_check("%s %s: %s" % [name, cue, path], ResourceLoader.exists(path))
	for label in missing.slice(0, 40):
		push_error("MISSING: " + label)
	if missing.size() > 40:
		push_error("... and %d more" % (missing.size() - 40))
	print("Audio asset checks: %d total, %d missing" % [checks, missing.size()])
	quit(1 if not missing.is_empty() else 0)
