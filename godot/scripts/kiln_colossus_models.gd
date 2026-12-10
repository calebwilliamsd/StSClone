extends RefCounted

# Kiln Colossus, a Kilnward elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A hulking figure built like a beehive kiln: fired-brick courses stacked into a
# barrel chest, a domed head with a firing-port mouth, and slab arms banded in iron.
# Seams of molten glow run between the courses; cracked to half, the core floods out.
static func colossus() -> Node3D:
	var root := Meshes._rig("KilnColossus")
	var body: Node3D = root.get_node("Body")
	var brick := Meshes._weathered("#8a4a32", "#2a1610", 0.85, 0.0, 9.0)
	var soot := Meshes._weathered("#3a302c", "#121010", 0.9, 0.0, 10.0)
	var iron := Meshes._weathered("#4a4642", "#151311", 0.45, 0.75, 11.0)
	var molten := Meshes._material("#ff7a2a", 0.3, 0.0, 2.6)
	# Stubby legs.
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.26, 0.0, 0.0), Vector3(side * 0.24, 0.62, 0.0), 0.17, 0.15, soot, 8)
	# Barrel chest of brick courses with glowing seams between them.
	for course in range(5):
		var y := 0.62 + course * 0.24
		var radius := 0.52 + sin(course / 4.0 * PI) * 0.12
		Meshes._limb(body, Vector3(0, y, 0), Vector3(0, y + 0.20, 0), radius, radius, brick, 14)
		Meshes._limb(body, Vector3(0, y + 0.20, 0), Vector3(0, y + 0.24, 0), radius - 0.03, radius - 0.03, molten, 14)
	# Iron band around the waist.
	Meshes._limb(body, Vector3(0, 0.88, 0), Vector3(0, 0.96, 0), 0.62, 0.62, iron, 16)
	# Domed head with a glowing firing port.
	var head := Meshes._head(body, 2.02)
	Meshes._profile(head, Vector3(0, 1.84, 0), [
		Vector3(0.30, 0.0, 0.30), Vector3(0.30, 0.16, 0.30), Vector3(0.22, 0.34, 0.22), Vector3(0.04, 0.44, 0.04)
	], 12, brick, 0.0)
	Meshes._box(head, Vector3(0, 1.98, 0.27), Vector3(0.20, 0.10, 0.04), molten)
	Meshes._box(head, Vector3(0, 2.06, 0.27), Vector3(0.26, 0.04, 0.05), iron)
	# Slab arms banded in iron.
	for arm_side in [["LeftArm", 1], ["RightArm", -1]]:
		var side: int = arm_side[1]
		var arm := Meshes._arm(body, arm_side[0], Vector3(side * 0.64, 1.62, 0.0))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.14, -0.62, 0.12), 0.16, 0.14, brick, 8)
		Meshes._limb(arm, Vector3(side * 0.10, -0.40, 0.08), Vector3(side * 0.11, -0.46, 0.09), 0.17, 0.17, iron, 8)
		Meshes._box(arm, Vector3(side * 0.16, -0.78, 0.16), Vector3(0.28, 0.26, 0.26), soot)
	return root
