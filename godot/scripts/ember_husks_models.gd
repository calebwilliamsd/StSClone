extends RefCounted

# Ember Husks, a late Kilnward ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A hollow figure of fired clay with a live coal burning in its open chest.
# Cracks across the shell glow; `variant` changes the clay and crack layout.
static func husk(variant: int) -> Node3D:
	var root := Meshes._rig("EmberHusk" if variant == 0 else "CinderHusk")
	var body: Node3D = root.get_node("Body")
	var clay := Meshes._weathered(["#7a5a46", "#5e4a40"][variant % 2], "#2e2018", 0.85, 0.0, 9.0)
	var soot := Meshes._weathered("#2a221e", "#0e0b0a", 0.9, 0.0, 13.0)
	var ember := Meshes._material("#ff8a3a", 0.3, 0.0, 2.4)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.16, 0.02, 0.0), Vector3(side * 0.18, 0.80, 0.0), 0.10, 0.13, clay, 8)
	# A barrel-shaped clay torso, open at the chest.
	Meshes._profile(body, Vector3(0, 0.78, 0), [
		Vector3(0.28, 0.0, 0.24), Vector3(0.36, 0.34, 0.30), Vector3(0.34, 0.72, 0.28), Vector3(0.20, 0.90, 0.18)
	], 9, clay, PI / 9.0)
	Meshes._profile(body, Vector3(0, 1.08, 0.18), [
		Vector3(0.14, 0.0, 0.06), Vector3(0.18, 0.12, 0.08), Vector3(0.14, 0.26, 0.06)
	], 10, soot, 0.0)
	Meshes._profile(body, Vector3(0, 1.12, 0.20), [
		Vector3(0.09, 0.0, 0.05), Vector3(0.11, 0.08, 0.07), Vector3(0.06, 0.18, 0.04)
	], 8, ember, 0.0)
	for crack in range(6):
		var angle := float(crack) * TAU / 6.0 + variant * 0.4
		var at := Vector3(sin(angle) * 0.33, 0.96 + (crack % 3) * 0.18, cos(angle) * 0.28)
		Meshes._box(body, at, Vector3(0.03, 0.16, 0.02), ember, Vector3(0, angle, 0.3 * ((crack % 2) * 2 - 1)))
	var head := Meshes._head(body, 1.80)
	Meshes._profile(head, Vector3(0, 1.66, 0), [
		Vector3(0.14, 0.0, 0.14), Vector3(0.17, 0.14, 0.17), Vector3(0.13, 0.28, 0.13), Vector3(0.04, 0.34, 0.04)
	], 9, clay, 0.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.07, 1.84, 0.15), Vector3(0.05, 0.03, 0.02), ember)
	Meshes._box(head, Vector3(0, 1.74, 0.15), Vector3(0.10, 0.02, 0.02), ember)
	for side in [-1, 1]:
		var arm := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.38, 1.54, 0.0))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.08, -0.40, 0.10), 0.08, 0.07, clay, 7)
		Meshes._limb(arm, Vector3(side * 0.08, -0.40, 0.10), Vector3(side * 0.10, -0.72, 0.18), 0.07, 0.05, soot, 7)
	return root

# A broad kiln worker in a scorched leather hood and apron, carrying a long iron
# rake for drawing out coals.
static func tender() -> Node3D:
	var root := Meshes._rig("KilnTender")
	var body: Node3D = root.get_node("Body")
	var leather := Meshes._weathered("#5c3f2c", "#24170f", 0.8, 0.0, 10.0)
	var cloth := Meshes._weathered("#4a4440", "#1c1916", 0.9, 0.0, 12.0)
	var iron := Meshes._weathered("#55524e", "#1e1c1a", 0.5, 0.7, 12.0)
	var glass := Meshes._material("#ff9a40", 0.2, 0.0, 1.6)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.22, 0.02, 0.0), Vector3(side * 0.22, 0.92, 0.0), 0.12, 0.15, cloth, 8)
		Meshes._box(body, Vector3(side * 0.22, 0.06, 0.06), Vector3(0.20, 0.12, 0.30), leather)
	Meshes._profile(body, Vector3(0, 0.88, 0), [
		Vector3(0.42, 0.0, 0.30), Vector3(0.48, 0.50, 0.34), Vector3(0.50, 0.92, 0.36), Vector3(0.20, 1.12, 0.18)
	], 10, cloth, PI / 10.0)
	# A heavy apron and a hood with a slitted glass visor.
	Meshes._box(body, Vector3(0, 1.10, 0.36), Vector3(0.66, 1.00, 0.04), leather)
	var head := Meshes._head(body, 2.18)
	Meshes._profile(head, Vector3(0, 1.98, 0.02), [
		Vector3(0.22, 0.0, 0.22), Vector3(0.24, 0.20, 0.24), Vector3(0.18, 0.40, 0.18), Vector3(0.04, 0.48, 0.04)
	], 10, leather, 0.0)
	Meshes._box(head, Vector3(0, 2.18, 0.22), Vector3(0.24, 0.05, 0.03), glass)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.50, 1.86, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.10, -0.46, 0.12), 0.10, 0.09, cloth, 7)
	Meshes._limb(left, Vector3(0.10, -0.46, 0.12), Vector3(0.12, -0.80, 0.22), 0.09, 0.08, leather, 7)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.50, 1.86, 0.0))
	var grip := Vector3(-0.12, -0.80, 0.24)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.10, -0.46, 0.12), 0.10, 0.09, cloth, 7)
	Meshes._limb(right, Vector3(-0.10, -0.46, 0.12), grip, 0.09, 0.08, leather, 7)
	# The coal rake: a long shaft and a toothed iron head.
	Meshes._limb(right, grip + Vector3(0, 0.60, -0.10), grip + Vector3(0, -0.70, 0.16), 0.03, 0.03, iron, 6)
	Meshes._box(right, grip + Vector3(0, -0.72, 0.18), Vector3(0.40, 0.06, 0.06), iron)
	for tooth in range(4):
		Meshes._box(right, grip + Vector3(-0.15 + tooth * 0.10, -0.80, 0.18), Vector3(0.03, 0.12, 0.03), iron)
	return root
