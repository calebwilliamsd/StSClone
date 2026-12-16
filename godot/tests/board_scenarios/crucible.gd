extends RefCounted

const Characters = preload("res://scripts/characters.gd")
# Steps for tests/board_gallery.gd: a Glasswright fight that stokes, Fuses, tints, spends and vents the Crucible.

func run(gallery, lab) -> void:
	await gallery.start(lab, {"seed": 7, "encounter": "corroded", "character": "glasswright", "version": Characters.LATEST_VERSION,
		"deck": ["blowpipe", "blowpipe", "glaze", "glaze", "bellows", "flux", "emberGlass", "gatherBatch", "kilnSpark", "redPane"],
		"relics": [], "potions": []})
	for enemy in lab.combat.enemies:
		enemy.hp = 250
		enemy.maxHp = 250
	_hand(lab, ["bellows", "bellows", "blowpipe", "blowpipe", "glaze", "glaze", "flux", "gatherBatch", "gatherBatch", "bellows"])
	await gallery.shoot(lab, "crucible-start")
	# Stoke: +4 Heat lights four arch bricks.
	_play(lab, "bellows")
	await gallery.wait(0.12)
	await gallery.shoot(lab, "crucible-heat-mid")
	await gallery.wait(0.6)
	await gallery.shoot(lab, "crucible-heat4")
	# Fuse two Attacks: the red pane lights.
	_fuse(lab, "blowpipe", "blowpipe")
	await gallery.wait(0.2)
	await gallery.shoot(lab, "crucible-fuse-mid")
	await gallery.wait(0.25)
	await gallery.shoot(lab, "crucible-fuse-tint")
	await gallery.wait(0.9)
	await gallery.shoot(lab, "crucible-red")
	# Two more Fuses: blue from two Skills, gold from a mixed pair.
	_play(lab, "gatherBatch")
	await gallery.wait(0.4)
	await gallery.shoot(lab, "crucible-more-fuses")
	_play(lab, "gatherBatch")
	await gallery.wait(0.5)
	_fuse(lab, "glaze", "glaze")
	await gallery.wait(1.2)
	_hand(lab, ["blowpipe", "glaze"], false)
	_fuse(lab, "blowpipe", "glaze")
	await gallery.wait(0.45)
	await gallery.shoot(lab, "crucible-gold-mid")
	await gallery.wait(1.0)
	await gallery.shoot(lab, "crucible-three-tints")
	# Spend 2 Heat: two bricks cool with steam.
	_play(lab, "flux")
	await gallery.wait(0.15)
	await gallery.shoot(lab, "crucible-spend-mid")
	await gallery.wait(0.8)
	await gallery.shoot(lab, "crucible-spent")
	# Stoke to 10: the Crucible vents.
	_play(lab, "bellows")
	await gallery.wait(0.8)
	_hand(lab, ["bellows"], false)
	_play(lab, "bellows")
	await gallery.wait(0.12)
	await gallery.shoot(lab, "crucible-vent-lit")
	await gallery.wait(0.3)
	await gallery.shoot(lab, "crucible-vent-blast")
	await gallery.wait(0.2)
	await gallery.shoot(lab, "crucible-vent-late")
	await gallery.wait(1.2)
	await gallery.shoot(lab, "crucible-after-vent")
	# Next turn: the gold furnace draws one more.
	lab._commit({"type": "end"})
	await gallery.wait(0.5)
	await gallery.shoot(lab, "crucible-gold-draw")
	await gallery.wait(1.5)
	await gallery.shoot(lab, "crucible-next-turn")

func _hand(lab, ids: Array, replace := true) -> void:
	if replace:
		lab.combat.piles.hand.clear()
	for id in ids:
		lab.combat.piles.hand.append(lab.rules._add_card(lab.combat, id))
	lab.combat.energy = 9
	lab._render()

func _uid(lab, id: String, skip := -1) -> int:
	for instance in lab.combat.piles.hand:
		if instance.card == id and not instance.has("fused") and instance.uid != skip:
			return instance.uid
	return -1

func _play(lab, id: String) -> void:
	lab.combat.energy = 9
	lab._commit({"type": "play", "uid": _uid(lab, id), "target": 0})

func _fuse(lab, first: String, second: String) -> void:
	lab.combat.energy = 9
	var one := _uid(lab, first)
	lab._commit({"type": "fuse", "uids": [one, _uid(lab, second, one)]})
