extends RefCounted

const Characters = preload("res://scripts/characters.gd")
# Steps for tests/board_gallery.gd: a Bellkeeper fight that fills the Bell, rings it twice with a
# chord, retunes a Peal, rings a plain mix and rings early.

const HAND := ["hammerOn", "grandCarillon", "graceNote", "hallowedWard", "tuningFork", "pealSweep",
	"shatteredToll", "ringingBlow", "tollGuard", "clapperStrike"]

func _hand_card(lab, id: String) -> Dictionary:
	for instance in lab.combat.piles.hand:
		if instance.card == id:
			return instance
	return {}

func _play(lab, id: String) -> void:
	var instance := _hand_card(lab, id)
	if instance.is_empty():
		push_error("Not in hand: " + id)
		return
	var aim: Variant = null
	if lab.rules._needs_target(lab.rules._card_of(instance).effects, ""):
		aim = 0
	lab.combat.energy = 20
	lab._commit({"type": "play", "uid": instance.uid, "target": aim})

func run(gallery, lab) -> void:
	await gallery.start(lab, {"seed": 7, "encounter": "corroded", "character": "bellkeeper", "version": Characters.LATEST_VERSION,
		"deck": ["hammerOn", "hallowedWard", "overtone", "shatteredToll", "bellRope", "graceNote", "brazenPeal", "clapperStrike", "tollGuard", "pealSweep"],
		"relics": [], "potions": []})
	# A fixed hand and sturdy enemies, so every step below can play.
	lab.combat.piles.hand = []
	for id in HAND:
		lab.combat.piles.hand.append(lab.rules._add_card(lab.combat, id))
	for enemy in lab.combat.enemies:
		enemy.hp = 400
		enemy.maxHp = 400
	lab.combat.energy = 20
	lab._render()
	await gallery.wait(0.4)
	await gallery.shoot(lab, "bell-start")

	# A brass Peal drops into the first socket.
	_play(lab, "hammerOn")
	await gallery.wait(0.07)
	await gallery.shoot(lab, "bell-peal-mid")
	await gallery.wait(0.8)
	await gallery.shoot(lab, "bell-one")

	# Grand Carillon: the next ring happens twice, and its silver Peal warms the bell.
	_play(lab, "grandCarillon")
	await gallery.wait(0.2)
	await gallery.shoot(lab, "bell-twice-mid")
	await gallery.wait(1.4)
	await gallery.shoot(lab, "bell-ready")

	# Grace Note adds the missing gold: a chord, rung twice.
	_play(lab, "graceNote")
	await gallery.wait(0.42)
	await gallery.shoot(lab, "bell-ring-rise")
	await gallery.wait(0.18)
	await gallery.shoot(lab, "bell-chord-a")
	await gallery.wait(0.15)
	await gallery.shoot(lab, "bell-chord-b")
	await gallery.wait(0.75)
	await gallery.shoot(lab, "bell-again")
	await gallery.wait(1.5)
	await gallery.shoot(lab, "bell-after-chord")

	# Two silvers, then Tuning Fork turns the newer one into gold.
	_play(lab, "hallowedWard")
	await gallery.wait(1.0)
	await gallery.shoot(lab, "bell-two-silver")
	_play(lab, "tuningFork")
	await gallery.wait(0.12)
	await gallery.shoot(lab, "bell-tune-mid")
	await gallery.wait(0.8)
	await gallery.shoot(lab, "bell-tuned")

	# Peal Sweep's brass completes a chord again; then a lone brass rings early.
	_play(lab, "pealSweep")
	await gallery.wait(0.75)
	await gallery.shoot(lab, "bell-chord-2")
	await gallery.wait(1.5)
	_play(lab, "shatteredToll")
	await gallery.wait(1.0)
	_play(lab, "ringingBlow")
	await gallery.wait(0.42)
	await gallery.shoot(lab, "bell-early-ring")
	await gallery.wait(1.5)
	await gallery.shoot(lab, "bell-end")
	for event in lab.combat.events:
		if str(event.kind).begins_with("bell"):
			print("EVENT ", event)
