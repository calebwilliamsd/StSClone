extends RefCounted

# Original procedural Tideworks patrol. +Z faces the camera; both roots sit at
# y=0. Each silhouette stays inside its lane in a two-enemy stage.
const Meshes = preload("res://scripts/stage_models.gd")

static func crawler() -> Node3D:
	var root: Node3D = Meshes._rig("TideglassCrawler")
	var body: Node3D = root.get_node("Body")
	var silt := Meshes._weathered("#344c55", "#1c333d", 0.84, 0.11, 10.5)
	var joint := Meshes._material("#263842", 0.83, 0.18)
	var rim := Meshes._weathered("#628e97", "#365865", 0.48, 0.35, 12.0)
	var glass := Meshes._material("#72c3d2", 0.23, 0.14, 0.24)
	var glass_deep := Meshes._material("#388eaa", 0.32, 0.22, 0.13)
	var edge := Meshes._material("#c1e2df", 0.31, 0.09, 0.13)
	var eye := Meshes._material("#ffdca2", 0.25, 0.05, 0.92)

	# Six planted, double-jointed legs support a flattened scavenger body.
	# Narrow feet keep its broad shell clear of the Silt Lantern's lane.
	for side in [-1, 1]:
		for row in range(3):
			var z: float = 0.34 - row * 0.35
			var x: float = side * (0.30 + row * 0.026)
			var knee := Vector3(side * (0.57 + row * 0.036), 0.35, z - 0.09)
			var foot := Vector3(side * (0.69 + row * 0.028), 0.09, z + 0.12)
			Meshes._limb(body, Vector3(x, 0.64, z), knee, 0.086, 0.073, silt, 7)
			Meshes._limb(body, knee, foot, 0.064, 0.044, rim, 7)
			Meshes._box(body, knee, Vector3(0.13, 0.12, 0.13), joint,
				Vector3(0.0, side * 0.16, 0.0))
			Meshes._box(body, foot + Vector3(0, -0.026, 0.055),
				Vector3(0.14, 0.052, 0.21), joint)
	Meshes._profile(body, Vector3(0, 0, -0.04), [
		Vector3(0.30, 0.29, 0.33), Vector3(0.45, 0.48, 0.48),
		Vector3(0.48, 0.70, 0.52), Vector3(0.38, 0.91, 0.44)
	], 10, silt, PI / 10.0)
	Meshes._profile(body, Vector3(0, 0, -0.06), [
		Vector3(0.42, 0.76, 0.48), Vector3(0.51, 0.91, 0.52),
		Vector3(0.49, 1.10, 0.49), Vector3(0.37, 1.24, 0.36),
		Vector3(0.13, 1.32, 0.15)
	], 11, rim, PI / 11.0)
	# Layered blue panes read as collected sea glass, with pale seams through
	# the entire carapace instead of a single smooth crustacean oval.
	for row in range(3):
		var z: float = 0.33 - row * 0.30
		var height: float = 1.135 + (1 - abs(row - 1)) * 0.085
		Meshes._box(body, Vector3(0, height, z),
			Vector3(0.79 - abs(row - 1) * 0.08, 0.065, 0.26),
			glass if row != 1 else glass_deep, Vector3(-0.18 + row * 0.08, 0, 0))
		Meshes._limb(body, Vector3(-0.42, height + 0.025, z + 0.14),
			Vector3(0.42, height + 0.025, z + 0.14), 0.013, 0.013, edge, 5)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.445, 0.96, 0.025),
			Vector3(0.18, 0.16, 0.76), glass_deep, Vector3(0.10, 0, side * 0.21))
		Meshes._limb(body, Vector3(side * 0.48, 0.93, 0.30),
			Vector3(side * 0.47, 0.91, -0.31), 0.017, 0.017, edge, 6)

	var face: Node3D = Meshes._head(body, 0.86)
	Meshes._profile(face, Vector3(0, 0, 0.39), [
		Vector3(0.20, 0.60, 0.16), Vector3(0.26, 0.77, 0.24),
		Vector3(0.23, 0.97, 0.24), Vector3(0.12, 1.06, 0.13)
	], 8, silt, PI / 8.0)
	Meshes._plaque(face, Vector3(0, 0.81, 0.625), PackedVector2Array([
		Vector2(-0.21, 0.12), Vector2(0.21, 0.12), Vector2(0.17, -0.13),
		Vector2(0, -0.20), Vector2(-0.17, -0.13)
	]), 0.045, glass_deep)
	for side in [-1, 1]:
		Meshes._box(face, Vector3(side * 0.13, 0.85, 0.679),
			Vector3(0.087, 0.042, 0.028), eye,
			Vector3(0, side * 0.15, side * 0.19))
		Meshes._limb(face, Vector3(side * 0.17, 0.69, 0.61),
			Vector3(side * 0.09, 0.57, 0.71), 0.026, 0.009, edge, 5)

	for side in [-1, 1]:
		var arm_name := "LeftArm" if side == 1 else "RightArm"
		var arm := Meshes._arm(body, arm_name, Vector3(side * 0.40, 0.78, 0.20))
		var elbow := Vector3(side * 0.19, -0.18, 0.18)
		var wrist := Vector3(side * 0.27, -0.31, 0.39)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.113, 0.082, silt, 8)
		Meshes._box(arm, elbow, Vector3(0.18, 0.13, 0.16), rim)
		Meshes._limb(arm, elbow, wrist, 0.082, 0.071, glass_deep, 7)
		Meshes._box(arm, wrist, Vector3(0.23, 0.14, 0.21), rim,
			Vector3(0, side * 0.15, side * 0.09))
		# Two curved teeth make each pincer visibly open at gameplay scale.
		for tooth in [-1, 1]:
			var outer := wrist + Vector3(side * 0.10 + tooth * 0.08, -0.035, 0.18)
			var tip := wrist + Vector3(side * 0.06 + tooth * 0.044, -0.10, 0.36)
			Meshes._limb(arm, wrist + Vector3(tooth * 0.067, 0, 0.075),
				outer, 0.059, 0.044, glass, 6)
			Meshes._limb(arm, outer, tip, 0.041, 0.007, edge, 6)
	return root


static func lantern() -> Node3D:
	var root: Node3D = Meshes._rig("SiltLantern")
	var body: Node3D = root.get_node("Body")
	var cage := Meshes._weathered("#8c674c", "#47505a", 0.49, 0.58, 12.0)
	var bronze := Meshes._material("#c99b68", 0.37, 0.62)
	var dark := Meshes._weathered("#3b4148", "#27343b", 0.78, 0.28, 9.5)
	var wick := Meshes._material("#f7c36a", 0.25, 0.08, 1.25)
	var flame := Meshes._material("#ffe0a2", 0.19, 0.04, 2.05)
	var glass := Meshes._material("#ad8054", 0.25, 0.10, 0.24)
	var fin := Meshes._weathered("#8d7f70", "#515e63", 0.64, 0.34, 10.0)

	# The lower body ends above the floor; all the downward fins hang free.
	Meshes._profile(body, Vector3.ZERO, [
		Vector3(0.08, 0.42, 0.09), Vector3(0.23, 0.65, 0.21),
		Vector3(0.29, 0.91, 0.26), Vector3(0.32, 1.48, 0.28),
		Vector3(0.27, 1.87, 0.25), Vector3(0.18, 2.03, 0.17)
	], 10, dark, PI / 10.0)
	Meshes._torus(body, Vector3(0, 0.69, 0), 0.245, 0.292, bronze, 12)
	Meshes._torus(body, Vector3(0, 1.81, 0), 0.252, 0.301, bronze, 12)
	for side in [-1, 1]:
		for index in range(2):
			var x: float = side * (0.24 + index * 0.075)
			Meshes._limb(body, Vector3(x, 0.82, 0.13), Vector3(x * 0.89, 1.76, 0.11),
				0.027, 0.021, cage, 7)
			Meshes._box(body, Vector3(x, 1.03 + index * 0.26, 0.215),
				Vector3(0.067, 0.27, 0.038), glass, Vector3(0, 0, side * 0.14))
		Meshes._plaque(body, Vector3(side * 0.40, 1.08, 0.035), PackedVector2Array([
			Vector2(-0.085, 0.61), Vector2(0.085, 0.57), Vector2(0.13, -0.31),
			Vector2(0.015, -0.59), Vector2(-0.13, -0.31)
		]), 0.039, fin)
		Meshes._box(body, Vector3(side * 0.40, 0.54, 0.12),
			Vector3(0.094, 0.074, 0.08), bronze)
	for index in range(8):
		var angle := TAU * index / 8.0
		var x := sin(angle) * 0.29
		var z := cos(angle) * 0.275
		Meshes._limb(body, Vector3(x, 0.82, z), Vector3(x * 0.84, 1.79, z * 0.86),
			0.023, 0.020, cage, 6)

	# Stage animation turns this named core slightly and pulses its warm light.
	var core := Node3D.new()
	core.name = "LampCore"
	body.add_child(core)
	Meshes._profile(core, Vector3(0, 0, 0.022), [
		Vector3(0.105, 0.88, 0.11), Vector3(0.20, 1.09, 0.19),
		Vector3(0.24, 1.45, 0.22), Vector3(0.16, 1.71, 0.15),
		Vector3(0.045, 1.86, 0.05)
	], 9, wick, PI / 9.0)
	Meshes._profile(core, Vector3(0, 0, 0.23), [
		Vector3(0.085, 1.05, 0.06), Vector3(0.13, 1.28, 0.09),
		Vector3(0.10, 1.57, 0.08), Vector3(0.025, 1.69, 0.025)
	], 8, flame, PI / 8.0)
	for height in [1.08, 1.43, 1.72]:
		Meshes._torus(body, Vector3(0, height, 0), 0.293, 0.323, bronze, 12)
	Meshes._box(body, Vector3(0, 1.36, 0.328),
		Vector3(0.18, 0.65, 0.041), glass)
	Meshes._box(body, Vector3(0, 1.36, 0.355),
		Vector3(0.052, 0.45, 0.021), wick)

	var cap: Node3D = Meshes._head(body, 2.03)
	Meshes._profile(cap, Vector3.ZERO, [
		Vector3(0.29, 1.88, 0.27), Vector3(0.29, 2.04, 0.27),
		Vector3(0.18, 2.18, 0.17), Vector3(0.095, 2.27, 0.09)
	], 10, cage, PI / 10.0)
	Meshes._torus(cap, Vector3(0, 2.055, 0), 0.26, 0.30, bronze, 12)
	Meshes._limb(cap, Vector3(0, 2.23, 0), Vector3(0, 2.39, 0),
		0.061, 0.042, bronze, 8)
	Meshes._torus(cap, Vector3(0, 2.425, 0), 0.09, 0.126, bronze, 10)

	for side in [-1, 1]:
		var arm_name := "LeftArm" if side == 1 else "RightArm"
		var arm := Meshes._arm(body, arm_name, Vector3(side * 0.32, 1.70, 0.012))
		var elbow := Vector3(side * 0.22, -0.33, 0.10)
		var hand := Vector3(side * 0.29, -0.60, 0.27)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.067, 0.049, cage, 7)
		Meshes._box(arm, elbow, Vector3(0.13, 0.12, 0.13), bronze)
		Meshes._limb(arm, elbow, hand, 0.053, 0.039, fin, 7)
		Meshes._torus(arm, hand, 0.084, 0.118, bronze, 10)
		Meshes._limb(arm, hand + Vector3(side * 0.055, -0.055, 0.042),
			hand + Vector3(side * 0.10, -0.25, 0.16), 0.033, 0.009, bronze, 6)
		Meshes._limb(arm, hand + Vector3(-side * 0.055, -0.055, 0.042),
			hand + Vector3(-side * 0.10, -0.25, 0.16), 0.033, 0.009, bronze, 6)
	return root
