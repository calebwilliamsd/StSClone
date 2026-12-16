extends RefCounted

const Characters = preload("res://scripts/characters.gd")
# Steps for tests/board_gallery.gd: a Mothbinder fight that wraps cards into the Chrysalis, nets an
# attack into a stolen dream, ages the cocoons through Quick and Heavy to Ghost, gains Silk and hatches.

func run(gallery, lab) -> void:
	await gallery.start(lab, {"seed": 7, "encounter": "rookery", "character": "mothbinder", "version": Characters.LATEST_VERSION,
		"deck": ["wingJab", "wingJab", "wingJab", "flutter", "silkGuard", "silkGuard", "silkGuard", "hibernate", "spin", "nightmareNet"],
		"relics": [], "potions": []})
	_steady(lab)
	await gallery.shoot(lab, "chrysalis-start")
	# A wrap paid with Silk: the cocoon spins in and is wound in silk.
	_give(lab, "wingJab")
	lab._commit({"type": "wrap", "uid": lab.combat.piles.hand[-1].uid})
	await gallery.wait(0.12)
	await gallery.shoot(lab, "chrysalis-wrap-spin")
	await gallery.wait(0.3)
	await gallery.shoot(lab, "chrysalis-wrap-wind")
	await gallery.wait(1.0)
	# A paid wrap.
	_give(lab, "silkGuard")
	lab._commit({"type": "wrap", "uid": lab.combat.piles.hand[-1].uid})
	await gallery.wait(1.2)
	await gallery.shoot(lab, "chrysalis-two-fresh")
	# Net an attack into a stolen dream.
	var foe := _attacker(lab)
	if foe >= 0:
		_steady(lab)
		var net := _give(lab, "dreamcatcher")
		lab._commit({"type": "play", "uid": net.uid, "target": foe})
		await gallery.wait(0.35)
		await gallery.shoot(lab, "chrysalis-net")
		await gallery.wait(1.2)
		await gallery.shoot(lab, "chrysalis-dream")
	# End the turn: the cocoons age and swell into Quick.
	lab._commit({"type": "end"})
	await gallery.wait(0.35)
	await gallery.shoot(lab, "chrysalis-swell")
	await gallery.wait(1.4)
	_steady(lab)
	lab._render()
	await gallery.shoot(lab, "chrysalis-quick")
	# Silk from Spin.
	var spin := _give(lab, "spin")
	lab._commit({"type": "play", "uid": spin.uid})
	await gallery.wait(0.12)
	await gallery.shoot(lab, "chrysalis-silk")
	await gallery.wait(0.8)
	# Another turn: Heavy.
	lab._commit({"type": "end"})
	await gallery.wait(1.6)
	_steady(lab)
	lab._render()
	await gallery.shoot(lab, "chrysalis-heavy")
	# Lullaby ages them once more: the oldest turns Ghost while it still hangs.
	var lullaby := _give(lab, "lullaby")
	lab._commit({"type": "play", "uid": lullaby.uid})
	await gallery.wait(1.4)
	await gallery.shoot(lab, "chrysalis-ghost")
	# Hatch the Ghost: the cocoon splits and a moth flies out.
	lab._commit({"type": "hatch", "slot": 0})
	await gallery.wait(0.12)
	await gallery.shoot(lab, "chrysalis-hatch-split")
	await gallery.wait(0.3)
	await gallery.shoot(lab, "chrysalis-hatch-moth")
	await gallery.wait(1.3)
	await gallery.shoot(lab, "chrysalis-after-hatch")

# Keeps the fight going: plenty of health and Energy for the steps.
func _steady(lab) -> void:
	lab.combat.player.hp = 99
	lab.combat.player.maxHp = 99
	lab.combat.energy = 6
	for enemy in lab.combat.enemies:
		enemy.hp = maxi(int(enemy.hp), 150)
		enemy.maxHp = maxi(int(enemy.maxHp), 150)

func _give(lab, card_id: String) -> Dictionary:
	var instance: Dictionary = lab.rules._add_card(lab.combat, card_id)
	lab.combat.piles.hand.append(instance)
	lab._render()
	return instance

func _attacker(lab) -> int:
	for index in range(lab.combat.enemies.size()):
		var damage: int = lab.rules.net_damage(lab.combat, index)
		if damage >= 0 and damage <= 18:
			return index
	return -1
