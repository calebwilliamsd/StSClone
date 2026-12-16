extends RefCounted

const Characters = preload("res://scripts/characters.gd")
# Steps for tests/board_gallery.gd: a Bellkeeper fight that fills and rings the Bell.

func run(gallery, lab) -> void:
	await gallery.start(lab, {"seed": 7, "encounter": "corroded", "character": "bellkeeper", "version": Characters.LATEST_VERSION,
		"deck": ["hammerOn", "hallowedWard", "overtone", "shatteredToll", "bellRope", "graceNote", "brazenPeal", "clapperStrike", "tollGuard", "pealSweep"],
		"relics": [], "potions": []})
	await gallery.shoot(lab, "bell-start")
