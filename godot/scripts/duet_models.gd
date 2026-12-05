extends RefCounted

# The Mute Belfry duet. +Z faces the camera; both roots stand at stage y=0.
# Their open frames and narrow weapons keep each silhouette within its lane.
const Meshes = preload("res://scripts/stage_models.gd")

static func veilwright() -> Node3D:
	var root: Node3D = Meshes._rig("Veilwright")
	var body: Node3D = root.get_node("Body")
	var slate := Meshes._weathered("#465b62", "#243541", 0.85, 0.05, 9.4)
	var deep := Meshes._material("#202e39", 0.94)
	var veil := Meshes._material("#647d83", 0.88)
	var pale := Meshes._material("#a7cec6", 0.60, 0.12)
	var thread := Meshes._material("#b9e3d6", 0.48, 0.08, 0.48)
	var jade := Meshes._material("#a5f0d6", 0.29, 0.03, 1.05)
	var frame := Meshes._weathered("#77999a", "#3e6771", 0.64, 0.36, 11.0)

	# The single pointed hem hovers above the floor. Split triangular veils
	# give a fabric silhouette without borrowing the Bellkeeper's heavy cloak.
	Meshes._profile(body, Vector3(0, 0, -0.035), [
		Vector3(0.035, 0.20, 0.045), Vector3(0.19, 0.48, 0.16),
		Vector3(0.25, 0.91, 0.19), Vector3(0.22, 1.29, 0.19),
		Vector3(0.26, 1.61, 0.21), Vector3(0.15, 1.81, 0.13)
	], 9, slate, PI / 9)
	for side in [-1, 1]:
		Meshes._plaque(body, Vector3(side * 0.17, 0.89, -0.13), PackedVector2Array([
			Vector2(-0.16, 0.63), Vector2(0.16, 0.57),
			Vector2(side * 0.21, -0.50), Vector2(side * 0.025, -0.72)
		]), 0.028, veil)
		Meshes._limb(body, Vector3(side * 0.16, 1.38, 0.18),
			Vector3(side * 0.12, 0.35, 0.16), 0.012, 0.010, pale, 5)
	Meshes._plaque(body, Vector3(0, 1.28, 0.198), PackedVector2Array([
		Vector2(-0.18, 0.23), Vector2(0, 0.34), Vector2(0.18, 0.23),
		Vector2(0.14, -0.26), Vector2(0, -0.42), Vector2(-0.14, -0.26)
	]), 0.023, deep)
	Meshes._limb(body, Vector3(-0.13, 1.44, 0.233),
		Vector3(0.10, 1.12, 0.234), 0.012, 0.010, thread, 5)
	Meshes._limb(body, Vector3(0.13, 1.42, 0.241),
		Vector3(-0.08, 1.11, 0.242), 0.012, 0.010, thread, 5)
	Meshes._box(body, Vector3(0, 1.28, 0.273),
		Vector3(0.085, 0.085, 0.025), jade, Vector3(0, 0, PI / 4))

	# The loom is an open, double-ribbed portal behind the hood. Its visible
	# negative space reads as the ward-caster's tool from either side of a duel.
	for side in [-1, 1]:
		var x: float = side * 0.47
		Meshes._limb(body, Vector3(x * 0.88, 0.68, -0.18),
			Vector3(x, 1.78, -0.19), 0.041, 0.032, frame, 6)
		Meshes._limb(body, Vector3(x, 1.76, -0.19),
			Vector3(side * 0.23, 1.98, -0.17), 0.031, 0.022, frame, 6)
		Meshes._limb(body, Vector3(x * 0.90, 0.81, -0.155),
			Vector3(side * 0.26, 1.78, -0.155), 0.008, 0.007, thread, 5)
		Meshes._box(body, Vector3(x, 1.35, -0.148),
			Vector3(0.082, 0.048, 0.050), pale)
	Meshes._limb(body, Vector3(-0.46, 1.67, -0.19),
		Vector3(0.46, 1.67, -0.19), 0.025, 0.025, frame, 6)
	Meshes._limb(body, Vector3(-0.38, 0.88, -0.18),
		Vector3(0.38, 0.88, -0.18), 0.021, 0.021, frame, 6)
	for x in [-0.27, -0.09, 0.09, 0.27]:
		Meshes._limb(body, Vector3(x, 1.66, -0.145),
			Vector3(x * 0.90, 0.88, -0.145), 0.006, 0.006, thread, 5)

	var head_geometry: Node3D = Meshes._head(body, 1.79)
	Meshes._profile(head_geometry, Vector3(0, 0, -0.03), [
		Vector3(0.16, 1.66, 0.16), Vector3(0.235, 1.83, 0.20),
		Vector3(0.215, 2.04, 0.20), Vector3(0.035, 2.14, 0.045)
	], 8, deep, PI / 8)
	Meshes._plaque(head_geometry, Vector3(0, 1.88, 0.184), PackedVector2Array([
		Vector2(-0.15, 0.10), Vector2(0.15, 0.10),
		Vector2(0.13, -0.10), Vector2(0, -0.22), Vector2(-0.13, -0.10)
	]), 0.037, pale)
	Meshes._box(head_geometry, Vector3(0, 1.922, 0.223),
		Vector3(0.24, 0.048, 0.018), jade)
	for side in [-1, 1]:
		Meshes._limb(head_geometry, Vector3(side * 0.11, 2.035, 0.17),
			Vector3(side * 0.20, 2.075, 0.07), 0.017, 0.007, frame, 5)

	var left := Meshes._arm(body, "LeftArm", Vector3(0.29, 1.58, 0.02))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.17, -0.33, 0.21),
		0.092, 0.066, slate, 7)
	Meshes._box(left, Vector3(0.18, -0.35, 0.23),
		Vector3(0.15, 0.13, 0.14), frame)
	Meshes._torus(left, Vector3(0.21, -0.35, 0.32), 0.10, 0.127, thread, 10)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.29, 1.58, 0.02))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.15, -0.30, 0.21),
		0.090, 0.060, slate, 7)
	Meshes._box(right, Vector3(-0.16, -0.31, 0.23),
		Vector3(0.14, 0.12, 0.12), frame)
	Meshes._limb(right, Vector3(-0.17, -0.30, 0.31),
		Vector3(-0.17, 0.17, 0.33), 0.026, 0.012, pale, 6)
	Meshes._box(right, Vector3(-0.17, 0.205, 0.33),
		Vector3(0.068, 0.12, 0.07), jade, Vector3(0, 0, PI / 4))
	return root


static func knellbearer() -> Node3D:
	var root: Node3D = Meshes._rig("Knellbearer")
	var body: Node3D = root.get_node("Body")
	var iron := Meshes._weathered("#414a56", "#232c36", 0.76, 0.43, 11.0)
	var slate := Meshes._weathered("#667581", "#364750", 0.68, 0.34, 10.2)
	var dark := Meshes._material("#222a33", 0.86, 0.18)
	var bronze := Meshes._weathered("#8e8067", "#566d62", 0.61, 0.54, 11.0)
	var bronze_edge := Meshes._material("#c3a779", 0.47, 0.56)
	var amber := Meshes._material("#f5c178", 0.34, 0.08, 0.9)

	# Two planted greaves carry a broad armored torso and a narrow bell skirt.
	for side in [-1, 1]:
		var x: float = side * 0.20
		Meshes._limb(body, Vector3(x * 0.77, 0.84, -0.02),
			Vector3(x, 0.24, 0.02), 0.14, 0.11, dark, 8)
		Meshes._profile(body, Vector3(x, 0, 0.06), [
			Vector3(0.16, 0.025, 0.20), Vector3(0.17, 0.12, 0.21),
			Vector3(0.115, 0.36, 0.14)
		], 8, iron, PI / 8)
		Meshes._box(body, Vector3(x, 0.40, 0.135),
			Vector3(0.22, 0.22, 0.08), slate)
	Meshes._profile(body, Vector3(0, 0, -0.03), [
		Vector3(0.32, 0.59, 0.25), Vector3(0.38, 0.86, 0.27),
		Vector3(0.31, 1.08, 0.23), Vector3(0.40, 1.53, 0.29),
		Vector3(0.34, 1.78, 0.24), Vector3(0.18, 1.91, 0.15)
	], 10, iron, PI / 10)
	Meshes._profile(body, Vector3(0, 0, 0.01), [
		Vector3(0.33, 0.72, 0.27), Vector3(0.34, 0.82, 0.27),
		Vector3(0.30, 0.87, 0.24)
	], 10, bronze)
	Meshes._plaque(body, Vector3(0, 1.43, 0.278), PackedVector2Array([
		Vector2(-0.30, 0.24), Vector2(0.29, 0.24),
		Vector2(0.25, -0.28), Vector2(0, -0.47), Vector2(-0.25, -0.28)
	]), 0.063, slate)
	Meshes._plaque(body, Vector3(0, 1.44, 0.34), PackedVector2Array([
		Vector2(-0.13, 0.16), Vector2(0.13, 0.16),
		Vector2(0.16, -0.16), Vector2(0, -0.33), Vector2(-0.16, -0.16)
	]), 0.033, iron)
	Meshes._box(body, Vector3(0, 1.46, 0.382),
		Vector3(0.095, 0.21, 0.036), bronze_edge)
	Meshes._box(body, Vector3(0, 1.58, 0.407),
		Vector3(0.068, 0.068, 0.022), amber, Vector3(0, 0, PI / 4))

	# The high left pauldron and lower bell-brace make the ringer asymmetric.
	Meshes._profile(body, Vector3(0.38, 0, -0.018), [
		Vector3(0.19, 1.54, 0.22), Vector3(0.23, 1.72, 0.27),
		Vector3(0.17, 1.91, 0.21), Vector3(0.08, 1.99, 0.11)
	], 8, slate, PI / 8)
	Meshes._box(body, Vector3(0.38, 1.67, 0.264),
		Vector3(0.31, 0.068, 0.085), bronze)
	Meshes._box(body, Vector3(-0.37, 1.66, 0.016),
		Vector3(0.31, 0.25, 0.30), iron, Vector3(0, 0, -0.13))
	Meshes._limb(body, Vector3(0.36, 0.95, -0.17),
		Vector3(0.37, 1.61, -0.20), 0.041, 0.041, bronze, 7)

	var head_geometry: Node3D = Meshes._head(body, 2.07)
	Meshes._profile(head_geometry, Vector3(0, 0, -0.027), [
		Vector3(0.17, 1.82, 0.14), Vector3(0.25, 2.00, 0.21),
		Vector3(0.24, 2.22, 0.20), Vector3(0.16, 2.31, 0.14),
		Vector3(0.045, 2.36, 0.05)
	], 9, iron, PI / 9)
	Meshes._plaque(head_geometry, Vector3(0, 2.085, 0.174), PackedVector2Array([
		Vector2(-0.18, 0.13), Vector2(0.18, 0.13),
		Vector2(0.19, -0.08), Vector2(0, -0.21), Vector2(-0.19, -0.08)
	]), 0.048, slate)
	Meshes._box(head_geometry, Vector3(0, 2.105, 0.232),
		Vector3(0.38, 0.064, 0.045), dark)
	for side in [-1, 1]:
		Meshes._box(head_geometry, Vector3(side * 0.10, 2.108, 0.264),
			Vector3(0.087, 0.039, 0.019), amber)
	Meshes._box(head_geometry, Vector3(0, 2.275, 0.067),
		Vector3(0.10, 0.11, 0.23), bronze, Vector3(0, 0, PI / 4))

	var left := Meshes._arm(body, "LeftArm", Vector3(0.43, 1.65, 0.012))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.12, -0.42, 0.16),
		0.14, 0.095, iron, 8)
	Meshes._box(left, Vector3(0.13, -0.42, 0.18),
		Vector3(0.20, 0.17, 0.18), bronze)
	Meshes._box(left, Vector3(0.13, -0.40, 0.286),
		Vector3(0.12, 0.10, 0.027), slate)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.42, 1.64, 0.012))
	Meshes._limb(right, Vector3.ZERO, Vector3(0.015, -0.36, 0.17),
		0.135, 0.098, iron, 8)
	Meshes._box(right, Vector3(0.015, -0.38, 0.19),
		Vector3(0.20, 0.18, 0.19), slate)
	# The hand grips a short hanging bell-clapper. The amber strike core is
	# large enough to remain legible after combat-stage scaling.
	Meshes._limb(right, Vector3(0.01, -0.37, 0.27),
		Vector3(0.025, -0.70, 0.31), 0.055, 0.065, bronze, 8)
	Meshes._profile(right, Vector3(0.025, 0, 0.31), [
		Vector3(0.085, -0.75, 0.085), Vector3(0.17, -0.90, 0.17),
		Vector3(0.14, -1.05, 0.14), Vector3(0.04, -1.09, 0.04)
	], 9, bronze, PI / 9)
	Meshes._torus(right, Vector3(0.025, -0.92, 0.486),
		0.08, 0.115, bronze_edge, 10)
	Meshes._box(right, Vector3(0.025, -0.92, 0.49),
		Vector3(0.11, 0.13, 0.055), amber, Vector3(0, 0, PI / 4))
	return root
