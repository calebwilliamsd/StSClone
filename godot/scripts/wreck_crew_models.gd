extends RefCounted

# Wreck Crew, a Tideworks elite encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A drowned sailor hung with weed and barnacles. `variant` 0 carries a boathook, 1 a coiled chain.
static func crewman(variant: int) -> Node3D:
	var root := Meshes._rig(["DrownedDeckhand", "DrownedBosun"][variant % 2])
	var body: Node3D = root.get_node("Body")
	var cloth := Meshes._weathered(["#41574f", "#4f4a3c"][variant % 2], "#1a2421", 0.9, 0.0, 12.0)
	var skin := Meshes._weathered("#8fa39a", "#3c4a45", 0.6, 0.0, 14.0)
	var weed := Meshes._weathered("#2f5a3a", "#122417", 0.8, 0.0, 9.0)
	var iron := Meshes._weathered("#6e6458", "#2c2620", 0.45, 0.7, 11.0)
	var glow := Meshes._material("#7fe0d0", 0.2, 0.0, 1.5)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.12, 0.0, 0.0), Vector3(side * 0.13, 0.80, 0.02), 0.08, 0.10, cloth, 7)
	Meshes._profile(body, Vector3(0, 0.78, 0), [
		Vector3(0.24, 0.0, 0.18), Vector3(0.27, 0.30, 0.20), Vector3(0.30, 0.62, 0.22), Vector3(0.14, 0.80, 0.12)
	], 10, cloth, PI / 10.0)
	# Weed trailing from the shoulders and belt.
	for index in range(5):
		var x := -0.24 + index * 0.12
		Meshes._limb(body, Vector3(x, 1.38, 0.16), Vector3(x * 1.1, 0.98 - (index % 2) * 0.10, 0.22), 0.025, 0.012, weed, 4)
	var head := Meshes._head(body, 1.72)
	Meshes._profile(head, Vector3(0, 1.58, 0.02), [
		Vector3(0.12, 0.0, 0.12), Vector3(0.14, 0.12, 0.14), Vector3(0.12, 0.24, 0.12), Vector3(0.03, 0.30, 0.03)
	], 9, skin, 0.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.05, 1.74, 0.13), Vector3(0.035, 0.025, 0.01), glow)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.30, 1.42, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.08, -0.52, 0.10), 0.07, 0.05, skin, 7)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.30, 1.42, 0.0))
	var hand := Vector3(-0.08, -0.50, 0.16)
	Meshes._limb(right, Vector3.ZERO, hand, 0.07, 0.05, skin, 7)
	if variant % 2 == 0:
		# A boathook held upright.
		Meshes._limb(right, hand + Vector3(0, -0.40, 0), hand + Vector3(0, 0.90, 0), 0.025, 0.025, Meshes._weathered("#5a4630", "#251a10", 0.8, 0.0, 10.0), 6)
		Meshes._limb(right, hand + Vector3(0, 0.90, 0), hand + Vector3(0, 0.98, 0.14), 0.02, 0.015, iron, 5)
	else:
		# A coiled chain hanging from the fist.
		for link in range(5):
			Meshes._torus(right, hand + Vector3(0, -0.06 - link * 0.08, 0.02), 0.02, 0.045, iron, 8)
	return root

# The captain: a tall drowned officer in a sodden greatcoat and tricorn, with a cutlass and a bell lantern.
static func captain() -> Node3D:
	var root := Meshes._rig("WreckCaptain")
	var body: Node3D = root.get_node("Body")
	var coat := Meshes._weathered("#2b3550", "#0e121c", 0.85, 0.0, 12.0)
	var trim := Meshes._weathered("#b39150", "#4b3a1a", 0.4, 0.8, 11.0)
	var skin := Meshes._weathered("#8aa098", "#34443f", 0.6, 0.0, 14.0)
	var steel := Meshes._weathered("#b8c0c4", "#4c5458", 0.25, 0.9, 10.0)
	var glow := Meshes._material("#7fe0d0", 0.2, 0.0, 1.8)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.15, 0.0, 0.0), Vector3(side * 0.16, 0.95, 0.02), 0.10, 0.12, coat, 7)
	# A greatcoat flaring at the hem.
	Meshes._profile(body, Vector3(0, 0.55, 0), [
		Vector3(0.42, 0.0, 0.34), Vector3(0.32, 0.45, 0.26), Vector3(0.34, 0.90, 0.26), Vector3(0.38, 1.20, 0.27), Vector3(0.16, 1.36, 0.14)
	], 12, coat, PI / 12.0)
	for row in range(4):
		for side in [-1, 1]:
			Meshes._box(body, Vector3(side * 0.10, 1.05 + row * 0.16, 0.28), Vector3(0.035, 0.035, 0.02), trim)
	var head := Meshes._head(body, 2.08)
	Meshes._profile(head, Vector3(0, 1.92, 0.02), [
		Vector3(0.13, 0.0, 0.13), Vector3(0.15, 0.12, 0.15), Vector3(0.13, 0.26, 0.13), Vector3(0.04, 0.32, 0.04)
	], 9, skin, 0.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.055, 2.09, 0.14), Vector3(0.04, 0.025, 0.01), glow)
	# A tricorn: a flat brim and three raised corners.
	Meshes._profile(head, Vector3(0, 2.18, 0.0), [
		Vector3(0.30, 0.0, 0.30), Vector3(0.30, 0.03, 0.30), Vector3(0.16, 0.05, 0.16), Vector3(0.14, 0.18, 0.14), Vector3(0.02, 0.20, 0.02)
	], 3, coat, PI / 2.0)
	Meshes._torus(head, Vector3(0, 2.19, 0.0), 0.28, 0.30, trim, 3)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.38, 1.80, 0.0))
	var lamp := Vector3(0.10, -0.62, 0.14)
	Meshes._limb(left, Vector3.ZERO, lamp + Vector3(0, 0.06, 0), 0.09, 0.06, coat, 7)
	# The bell lantern that calls the crew back.
	Meshes._limb(left, lamp, lamp + Vector3(0, -0.12, 0), 0.01, 0.01, steel, 4)
	Meshes._profile(left, lamp + Vector3(0, -0.34, 0), [
		Vector3(0.10, 0.0, 0.10), Vector3(0.08, 0.10, 0.08), Vector3(0.05, 0.20, 0.05), Vector3(0.015, 0.22, 0.015)
	], 10, trim, 0.0)
	Meshes._box(left, lamp + Vector3(0, -0.30, 0), Vector3(0.07, 0.10, 0.07), glow)
	left.get_child(left.get_child_count() - 1).name = "CallLamp"
	var right := Meshes._arm(body, "RightArm", Vector3(-0.38, 1.80, 0.0))
	var hand := Vector3(-0.10, -0.60, 0.18)
	Meshes._limb(right, Vector3.ZERO, hand, 0.09, 0.06, coat, 7)
	# A curved cutlass.
	Meshes._limb(right, hand, hand + Vector3(0, 0.08, 0.10), 0.025, 0.025, trim, 5)
	Meshes._limb(right, hand + Vector3(0, 0.06, 0.10), hand + Vector3(-0.04, 0.50, 0.40), 0.035, 0.012, steel, 4)
	Meshes._limb(right, hand + Vector3(-0.04, 0.50, 0.40), hand + Vector3(-0.10, 0.76, 0.48), 0.012, 0.004, steel, 4)
	return root
