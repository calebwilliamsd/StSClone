extends RefCounted

# The Dross Saint is a walking slag press with an exposed crucible, a scoop,
# and a descending mold. +Z faces the camera and y=0 is the floor.
const Meshes = preload("res://scripts/stage_models.gd")

static func dross_saint() -> Node3D:
	var root: Node3D = Meshes._rig("DrossSaint")
	var body: Node3D = root.get_node("Body")
	var basalt := Meshes._weathered("#474249", "#272b34", 0.85, 0.13, 9.1)
	var slag := Meshes._weathered("#655157", "#34353b", 0.88, 0.09, 11.2)
	var brass := Meshes._weathered("#ad855d", "#685b53", 0.59, 0.51, 10.6)
	var dark := Meshes._material("#251f2b", 0.86, 0.18)
	var copper := Meshes._weathered("#bb6c4c", "#62584e", 0.67, 0.34, 10.1)
	var rim := Meshes._material("#e1b27a", 0.43, 0.60)
	var molten := Meshes._material("#ff823b", 0.38, 0.02, 1.42)
	var hot := Meshes._material("#ffd171", 0.32, 0.01, 1.05)

	# Broad offset shoes and bent supports give the press real floor weight.
	for side in [-1, 1]:
		var x: float = side * (0.43 if side == -1 else 0.52)
		Meshes._profile(body, Vector3(x, 0, -0.08), [
			Vector3(0.26, 0.015, 0.34), Vector3(0.31, 0.16, 0.37),
			Vector3(0.21, 0.35, 0.23)
		], 8, basalt, PI / 8)
		Meshes._limb(body, Vector3(x * 0.73, 1.05, -0.18),
			Vector3(x, 0.24, -0.08), 0.22, 0.16, brass, 8)
		Meshes._box(body, Vector3(x, 0.31, 0.16),
			Vector3(0.31, 0.20, 0.14), slag)
		Meshes._box(body, Vector3(x, 0.10, 0.294),
			Vector3(0.33, 0.07, 0.12), brass)
	Meshes._box(body, Vector3(-0.25, 0.50, -0.44),
		Vector3(0.73, 0.42, 0.58), basalt)
	Meshes._limb(body, Vector3(-0.29, 0.37, -0.35),
		Vector3(-0.30, 1.16, -0.30), 0.15, 0.17, brass, 8)

	# The squat, asymmetric frame is a cast basalt mass wrapped in segmented
	# tarnished brass; broad planar faces catch the kiln's side lighting.
	Meshes._profile(body, Vector3(0, 0, -0.16), [
		Vector3(0.51, 0.68, 0.39), Vector3(0.65, 1.05, 0.46),
		Vector3(0.72, 1.57, 0.48), Vector3(0.67, 2.20, 0.43),
		Vector3(0.57, 2.62, 0.38), Vector3(0.35, 2.79, 0.25)
	], 8, basalt, PI / 8)
	for height in [0.98, 2.47]:
		Meshes._profile(body, Vector3(0, 0, -0.16), [
			Vector3(0.59, height - 0.07, 0.42),
			Vector3(0.70, height, 0.49),
			Vector3(0.61, height + 0.08, 0.43)
		], 8, brass, PI / 8)
	Meshes._box(body, Vector3(0.16, 1.65, 0.245),
		Vector3(0.94, 1.32, 0.17), brass)
	Meshes._box(body, Vector3(0.16, 1.65, 0.347),
		Vector3(0.78, 1.17, 0.08), dark)
	Meshes._box(body, Vector3(0.16, 1.65, 0.394),
		Vector3(0.65, 1.02, 0.032), copper)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(0.16 + side * 0.50, 1.65, 0.355),
			Vector3(0.14, 1.51, 0.13), slag)
		for y in [1.08, 2.25]:
			Meshes._box(body, Vector3(0.16 + side * 0.50, y, 0.445),
				Vector3(0.19, 0.12, 0.08), brass)
	Meshes._box(body, Vector3(0.16, 2.25, 0.442),
		Vector3(1.10, 0.15, 0.14), basalt)
	Meshes._box(body, Vector3(0.16, 1.04, 0.443),
		Vector3(1.07, 0.17, 0.15), basalt)

	# Body/Crucible owns the exposed orange heat, so a stage lamp or a very
	# slow scale pulse can follow the furnace without moving its cast frame.
	var crucible := Node3D.new()
	crucible.name = "Crucible"
	crucible.position = Vector3(0.16, 1.63, 0.48)
	body.add_child(crucible)
	Meshes._box(crucible, Vector3.ZERO,
		Vector3(0.60, 0.94, 0.050), molten)
	Meshes._box(crucible, Vector3(-0.12, -0.12, 0.039),
		Vector3(0.22, 0.47, 0.028), hot)
	Meshes._box(crucible, Vector3(0.13, 0.15, 0.044),
		Vector3(0.19, 0.34, 0.030), hot)
	for diagonal in [-1, 1]:
		Meshes._limb(crucible,
			Vector3(diagonal * 0.28, -0.37, 0.065),
			Vector3(diagonal * 0.08, 0.35, 0.066),
			0.019, 0.014, hot, 5)
	Meshes._box(crucible, Vector3(0.0, 0.01, 0.083),
		Vector3(0.085, 0.68, 0.029), molten, Vector3(0, 0, PI / 5))

	# A chipped slag crust floats over the edges of the opening. Fine bright
	# fissures and rivets make the heat look trapped inside cooled matter.
	for patch in [
		{"x": -0.18, "y": 1.93, "w": 0.30, "h": 0.21, "angle": -0.18},
		{"x": 0.43, "y": 1.95, "w": 0.25, "h": 0.26, "angle": 0.14},
		{"x": -0.14, "y": 1.33, "w": 0.29, "h": 0.23, "angle": 0.10},
		{"x": 0.40, "y": 1.24, "w": 0.31, "h": 0.18, "angle": -0.11}
	]:
		Meshes._box(body, Vector3(patch.x, patch.y, 0.542),
			Vector3(patch.w, patch.h, 0.075), slag,
			Vector3(0, 0, patch.angle))
		Meshes._box(body, Vector3(patch.x + 0.04, patch.y - 0.08, 0.591),
			Vector3(patch.w * 0.40, 0.020, 0.016), molten,
			Vector3(0, 0, patch.angle - 0.24))
	for x in [-0.39, 0.70]:
		for y in [1.13, 1.69, 2.21]:
			Meshes._box(body, Vector3(x, y, 0.451),
				Vector3(0.055, 0.055, 0.033), rim,
				Vector3(0, 0, PI / 4))
	Meshes._box(body, Vector3(-0.42, 1.88, 0.28),
		Vector3(0.28, 0.51, 0.22), basalt,
		Vector3(0, 0, -0.16))
	Meshes._box(body, Vector3(-0.44, 1.90, 0.406),
		Vector3(0.07, 0.41, 0.026), brass)
	Meshes._box(body, Vector3(-0.43, 1.97, 0.432),
		Vector3(0.039, 0.19, 0.017), molten)

	# A low, canted press crown replaces a humanoid face and the Cantor's
	# vertical organ pipes. The Head pivot lets recoil bend the whole cap.
	var head: Node3D = Meshes._head(body, 2.72)
	Meshes._profile(head, Vector3(-0.06, 0, -0.14), [
		Vector3(0.37, 2.55, 0.29), Vector3(0.52, 2.78, 0.34),
		Vector3(0.43, 2.96, 0.28), Vector3(0.18, 3.09, 0.19)
	], 8, basalt, PI / 8)
	Meshes._box(head, Vector3(-0.08, 2.86, 0.208),
		Vector3(0.75, 0.15, 0.14), brass,
		Vector3(0, 0, 0.11))
	Meshes._box(head, Vector3(0.14, 3.04, 0.04),
		Vector3(0.42, 0.18, 0.36), slag,
		Vector3(0, 0, -0.23))
	Meshes._box(head, Vector3(0.14, 3.15, 0.045),
		Vector3(0.31, 0.07, 0.27), brass)
	Meshes._box(head, Vector3(0.12, 3.16, 0.195),
		Vector3(0.23, 0.035, 0.030), molten)
	Meshes._plaque(head, Vector3(-0.20, 2.72, 0.263), PackedVector2Array([
		Vector2(-0.19, 0.06), Vector2(0.21, 0.13),
		Vector2(0.16, -0.12), Vector2(-0.07, -0.19)
	]), 0.037, dark)
	Meshes._box(head, Vector3(-0.19, 2.75, 0.310),
		Vector3(0.20, 0.047, 0.028), hot)

	# Left arm: the Spill animation tips the scoop around the left pivot.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.59, 2.28, -0.09))
	Meshes._torus(left, Vector3.ZERO, 0.13, 0.20, brass, 10)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.25, -0.34, 0.10),
		0.19, 0.14, basalt, 8)
	Meshes._limb(left, Vector3(0.25, -0.34, 0.10),
		Vector3(0.28, -0.63, 0.23), 0.14, 0.12, brass, 8)
	Meshes._box(left, Vector3(0.29, -0.69, 0.34),
		Vector3(0.40, 0.38, 0.23), basalt,
		Vector3(0, 0, -0.13))
	Meshes._box(left, Vector3(0.29, -0.67, 0.473),
		Vector3(0.32, 0.28, 0.038), dark)
	Meshes._box(left, Vector3(0.29, -0.65, 0.502),
		Vector3(0.23, 0.20, 0.028), molten)
	var spill_lip := Marker3D.new()
	spill_lip.name = "SpillLip"
	spill_lip.position = Vector3(0.29, -0.65, 0.53)
	left.add_child(spill_lip)
	for side in [-1, 1]:
		Meshes._box(left, Vector3(0.29 + side * 0.19, -0.69, 0.50),
			Vector3(0.045, 0.37, 0.077), brass)
	Meshes._box(left, Vector3(0.29, -0.89, 0.50),
		Vector3(0.45, 0.064, 0.075), rim)
	Meshes._box(left, Vector3(0.29, -0.48, 0.50),
		Vector3(0.43, 0.060, 0.071), brass)

	# Right arm: a telescoping piston with a broad, chipped pressing shoe.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.62, 2.32, -0.11))
	Meshes._torus(right, Vector3.ZERO, 0.13, 0.20, brass, 10)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.22, -0.35, 0.05),
		0.19, 0.14, basalt, 8)
	Meshes._limb(right, Vector3(-0.22, -0.35, 0.05),
		Vector3(-0.25, -0.68, 0.18), 0.13, 0.10, brass, 8)
	Meshes._limb(right, Vector3(-0.25, -0.65, 0.18),
		Vector3(-0.27, -0.88, 0.24), 0.073, 0.068, rim, 8)
	Meshes._box(right, Vector3(-0.27, -0.95, 0.31),
		Vector3(0.41, 0.25, 0.22), slag,
		Vector3(0, 0, 0.10))
	Meshes._box(right, Vector3(-0.27, -1.07, 0.34),
		Vector3(0.49, 0.08, 0.29), basalt)
	for tooth in [-1, 0, 1]:
		Meshes._box(right, Vector3(-0.27 + tooth * 0.14, -1.11, 0.51),
			Vector3(0.074, 0.055, 0.055), brass)
	Meshes._box(right, Vector3(-0.27, -0.96, 0.434),
		Vector3(0.16, 0.055, 0.031), molten)
	return root
