extends SceneTree

# The finished game's audio is all there: every enemy the player can meet has
# its attack, hurt and death sounds, and the music player is present. Music
# tracks are checked once the soundtrack is added; until then each context
# falls back to the ambience loop.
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
	var player = root.get_node_or_null(Music.NODE_PATH)
	_check("the music player autoload", player != null)
	if player != null:
		for context in CONTEXTS:
			_check("a known music context: " + context, Music.TRACKS.has(context))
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
