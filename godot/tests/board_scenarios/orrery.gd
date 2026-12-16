extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const Rules = preload("res://scripts/combat_rules.gd")
# Steps for tests/board_gallery.gd: a Starreader fight that reorders the Orrery, plays from it,
# finishes a Constellation, aligns and Eclipses, sinks a card and ends the turn.

func run(gallery, lab) -> void:
	await gallery.start(lab, {"seed": 7, "encounter": "rookery", "character": "starreader", "version": Characters.LATEST_VERSION,
		"deck": ["orrStarshot", "orrStarshot", "orrStarshot", "orrVeil", "orrVeil", "orrVeil", "orrTwinComet", "orrMoonstep",
			"orrFallingStar", "orrSextant", "orrGuidedShot", "orrStarMap", "orrCometTail", "orrNightWatch"],
		"relics": [], "potions": []})
	var combat: Dictionary = lab.combat
	for enemy in combat.enemies:
		enemy.hp = 300
		enemy.maxHp = 300
	combat.energy = 9
	# Known Constellations, and a mixed-cost top three so nothing is aligned yet.
	combat.orrery.stars = []
	for star in Rules.ORRERY_STARS:
		if star.name in ["The Archer", "The Lantern", "The Crown"]:
			var copy: Dictionary = star.duplicate(true)
			copy["progress"] = 0
			copy["done"] = false
			combat.orrery.stars.append(copy)
	_stack(lab, ["orrFallingStar", "orrStarshot", "orrSextant"])
	_hand(lab, ["orrStarshot", "orrVeil", "orrMoonstep", "orrStarshot", "orrVeil"])
	lab._render()
	await gallery.wait(0.6)
	await gallery.shoot(lab, "orrery-start")

	# Reorder: Starshot to the top, Falling Star to the back.
	var shown: Array = Rules.orrery_shown(lab.combat)
	lab._commit({"type": "reorder", "order": [shown[1].uid, shown[2].uid, shown[0].uid]})
	await gallery.wait(0.15)
	await gallery.shoot(lab, "orrery-reorder-mid")
	await gallery.wait(0.6)
	await gallery.shoot(lab, "orrery-reordered")

	# Play the top card from the Orrery (an Attack: the Archer's first step).
	lab._commit({"type": "orrery", "uid": Rules.orrery_shown(lab.combat)[0].uid, "target": 0})
	await gallery.wait(0.12)
	await gallery.shoot(lab, "orrery-play-mid")
	await gallery.wait(0.25)
	await gallery.shoot(lab, "orrery-play-late")
	await gallery.wait(0.8)
	await gallery.shoot(lab, "orrery-played")

	# Attack then Skill from the hand finishes the Archer.
	_play(lab, "orrStarshot")
	await gallery.wait(0.5)
	await gallery.shoot(lab, "orrery-star-progress")
	_play(lab, "orrVeil")
	await gallery.wait(0.18)
	await gallery.shoot(lab, "orrery-star-mid")
	await gallery.wait(0.9)
	await gallery.shoot(lab, "orrery-star-done")

	# Three 1-cost cards on top: aligned, Eclipse ready.
	lab.combat.energy = 9
	_stack(lab, ["orrTwinComet", "orrVeil", "orrStarshot"])
	lab._render()
	await gallery.wait(0.8)
	await gallery.shoot(lab, "orrery-aligned")
	lab._commit({"type": "eclipse", "target": 0})
	await gallery.wait(0.15)
	await gallery.shoot(lab, "orrery-eclipse-pull")
	await gallery.wait(0.3)
	await gallery.shoot(lab, "orrery-eclipse-disc")
	await gallery.wait(0.35)
	await gallery.shoot(lab, "orrery-eclipse-burst")
	await gallery.wait(1.6)
	await gallery.shoot(lab, "orrery-eclipsed")

	# Moonstep sinks the top card to the bottom of the draw pile.
	_play(lab, "orrMoonstep")
	await gallery.wait(0.2)
	await gallery.shoot(lab, "orrery-sink-mid")
	await gallery.wait(0.9)
	await gallery.shoot(lab, "orrery-sunk")

	# A new turn draws the face-up cards and shows the next three.
	lab._commit({"type": "end"})
	await gallery.wait(0.25)
	await gallery.shoot(lab, "orrery-draw-mid")
	await gallery.wait(1.2)
	await gallery.shoot(lab, "orrery-next-turn")

## Puts fresh cards on top of the draw pile, top card first.
func _stack(lab, ids: Array) -> void:
	for index in range(ids.size() - 1, -1, -1):
		lab.combat.piles.draw.append(lab.rules._add_card(lab.combat, ids[index]))

func _hand(lab, ids: Array) -> void:
	lab.combat.piles.hand.clear()
	for id in ids:
		lab.combat.piles.hand.append(lab.rules._add_card(lab.combat, id))

func _play(lab, id: String) -> void:
	for instance in lab.combat.piles.hand:
		if instance.card == id:
			var aim: Variant = 0 if lab.rules._needs_target(lab.rules._card_of(instance).effects, lab.combat.get("lastCardType", "")) else null
			lab._commit({"type": "play", "uid": instance.uid, "target": aim})
			return
	push_error("No %s in hand" % id)
