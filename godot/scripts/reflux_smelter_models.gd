extends RefCounted

# Reflux Smelter, a Kilnward elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A squat walking crucible on three iron legs, its rim lipped with a pour spout
# and a molten surface showing inside. Two tong arms hang from a yoke across the rim,
# and a ring of mirrored glass shards set into the bowl throws debuffs back.
static func smelter() -> Node3D:
	var root := Meshes._rig("RefluxSmelter")
	var body: Node3D = root.get_node("Body")
	var clay := Meshes._weathered("#7a5a46", "#2e1e14", 0.85, 0.0, 10.0)
	var iron := Meshes._weathered("#4a4642", "#151311", 0.45, 0.75, 11.0)
	var glass := Meshes._material("#cfe6ee", 0.05, 0.4, 0.5)
	var melt := Meshes._material("#ff8a3c", 0.3, 0.0, 2.4)
	for index in range(3):
		var angle := index * TAU / 3.0 + PI / 6.0
		var foot := Vector3(cos(angle) * 0.42, 0.0, sin(angle) * 0.42)
		Meshes._limb(body, foot, Vector3(cos(angle) * 0.24, 0.72, sin(angle) * 0.24), 0.07, 0.09, iron, 6)
	# The crucible bowl.
	Meshes._profile(body, Vector3(0, 0.66, 0), [
		Vector3(0.26, 0.0, 0.26), Vector3(0.46, 0.30, 0.46), Vector3(0.56, 0.70, 0.56), Vector3(0.58, 1.00, 0.58), Vector3(0.62, 1.06, 0.62)
	], 16, clay, 0.0)
	Meshes._limb(body, Vector3(0, 1.64, 0), Vector3(0, 1.66, 0), 0.54, 0.54, melt, 16)
	# Pour spout at the front.
	Meshes._box(body, Vector3(0, 1.66, 0.62), Vector3(0.18, 0.08, 0.20), clay, Vector3(-0.3, 0, 0))
	# Mirrored glass shards set around the bowl.
	for index in range(10):
		var angle := index * TAU / 10.0
		Meshes._box(body, Vector3(cos(angle) * 0.56, 1.22 + (index % 2) * 0.16, sin(angle) * 0.56),
			Vector3(0.12, 0.20, 0.02), glass, Vector3(0, -angle + PI / 2.0, 0.2))
	# A yoke across the rim is the head.
	var head := Meshes._head(body, 1.86)
	Meshes._box(head, Vector3(0, 1.86, 0.0), Vector3(1.40, 0.10, 0.12), iron)
	Meshes._box(head, Vector3(0, 1.98, 0.0), Vector3(0.28, 0.20, 0.20), iron)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.06, 2.00, 0.11), Vector3(0.05, 0.03, 0.01), melt)
	# Tong arms hanging from the yoke ends.
	for arm_side in [["LeftArm", 1], ["RightArm", -1]]:
		var side: int = arm_side[1]
		var arm := Meshes._arm(body, arm_side[0], Vector3(side * 0.70, 1.86, 0.0))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.06, -0.70, 0.20), 0.04, 0.04, iron, 6)
		Meshes._limb(arm, Vector3(side * 0.06, -0.70, 0.20), Vector3(side * 0.12, -0.92, 0.30), 0.03, 0.02, iron, 5)
		Meshes._limb(arm, Vector3(side * 0.06, -0.70, 0.20), Vector3(0.0, -0.92, 0.30), 0.03, 0.02, iron, 5)
	return root
