extends RefCounted

# Bellows Twins, a Kilnward elite encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A walking forge bellows: two hinged boards around a pleated leather bag, an iron
# nozzle for a snout and a live coal box on its back. `variant` 0 is the Ember
# Bellows, 1 the Ash Bellows.
static func bellows(variant: int) -> Node3D:
	var root := Meshes._rig(["EmberBellows", "AshBellows"][variant % 2])
	var body: Node3D = root.get_node("Body")
	var wood := Meshes._weathered(["#6a4226", "#4f4a44"][variant % 2], "#21150c", 0.8, 0.0, 10.0)
	var leather := Meshes._weathered(["#7a3a22", "#4a4038"][variant % 2], "#2a120a", 0.9, 0.0, 13.0)
	var iron := Meshes._weathered("#55504a", "#1f1b18", 0.45, 0.75, 11.0)
	var coal := Meshes._material(["#ff7a2a", "#d8d0c0"][variant % 2], 0.3, 0.0, [2.2, 1.2][variant % 2])
	# Stubby iron-shod legs.
	for side in [-1, 1]:
		for front in [-1, 1]:
			Meshes._limb(body, Vector3(side * 0.30, 0.0, front * 0.30), Vector3(side * 0.28, 0.62, front * 0.24), 0.07, 0.09, iron, 6)
	# The pleated bag between the boards.
	for pleat in range(5):
		var y := 0.80 + pleat * 0.14
		Meshes._torus(body, Vector3(0, y, 0), 0.30 - abs(pleat - 2) * 0.03, 0.42 - abs(pleat - 2) * 0.03, leather, 14)
	Meshes._box(body, Vector3(0, 0.66, 0.0), Vector3(0.90, 0.08, 1.10), wood)
	Meshes._box(body, Vector3(0, 1.52, 0.0), Vector3(0.90, 0.08, 1.10), wood, Vector3(-0.10, 0, 0))
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.40, 1.56, 0.0), Vector3(0.05, 0.05, 1.12), iron, Vector3(-0.10, 0, 0))
	# The nozzle snout, glowing at the tip.
	var head := Meshes._head(body, 1.12)
	Meshes._limb(head, Vector3(0, 1.12, 0.50), Vector3(0, 1.02, 1.05), 0.14, 0.05, iron, 10)
	Meshes._torus(head, Vector3(0, 1.02, 1.05), 0.03, 0.06, coal, 10)
	# The coal box on its back.
	Meshes._box(body, Vector3(0, 1.72, -0.20), Vector3(0.52, 0.28, 0.48), iron)
	Meshes._box(body, Vector3(0, 1.87, -0.20), Vector3(0.40, 0.04, 0.36), coal)
	# Two handle arms, used as stamping forelimbs.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.42, 1.30, 0.40))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.10, -0.60, 0.30), 0.05, 0.05, wood, 6)
	Meshes._box(left, Vector3(0.10, -0.62, 0.30), Vector3(0.14, 0.06, 0.20), iron)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.42, 1.30, 0.40))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.10, -0.60, 0.30), 0.05, 0.05, wood, 6)
	Meshes._box(right, Vector3(-0.10, -0.62, 0.30), Vector3(0.14, 0.06, 0.20), iron)
	return root
