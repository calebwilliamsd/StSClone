extends RefCounted

# The Tideworks' living seaworks: a brine-lit eel and its chewed buoy anchor.
# Both rigs face +Z and use the standard shoulder and head animation pivots.
const Meshes = preload("res://scripts/stage_models.gd")

static func saltcoil() -> Node3D:
	var root: Node3D = Meshes._rig("Saltcoil")
	var body: Node3D = root.get_node("Body")
	var patina := Meshes._weathered("#56827b", "#305457", 0.74, 0.18, 10.4)
	var scales := Meshes._weathered("#87a797", "#486e6d", 0.69, 0.22, 11.2)
	var belly := Meshes._weathered("#a7a391", "#697e78", 0.78, 0.08, 8.4)
	var dark := Meshes._material("#253c42", 0.84, 0.12)
	var copper := Meshes._weathered("#a77959", "#59786d", 0.60, 0.48, 11.6)
	var rim := Meshes._material("#d1ae7a", 0.48, 0.59)
	var brine := Meshes._material("#5fe2ca", 0.32, 0.04, 1.23)
	var pale := Meshes._material("#c4fff0", 0.31, 0.01, 0.85)

	# A weighted tail coils up from the floor around an open luminous spine.
	# The alternating broad bends make an unmistakably serpentine silhouette.
	var coil: Array[Vector3] = [
		Vector3(-0.49, 0.20, -0.13), Vector3(0.05, 0.53, -0.16),
		Vector3(0.52, 0.94, -0.21), Vector3(0.43, 1.37, -0.23),
		Vector3(-0.42, 1.72, -0.20), Vector3(-0.52, 2.13, -0.18),
		Vector3(0.23, 2.52, -0.17), Vector3(0.38, 2.80, -0.11)
	]
	var radii: Array[float] = [0.07, 0.16, 0.24, 0.255, 0.24, 0.22, 0.18, 0.15]
	for index in range(coil.size() - 1):
		Meshes._limb(body, coil[index], coil[index + 1],
			radii[index], radii[index + 1], patina, 9)
		if index > 0:
			Meshes._profile(body, Vector3(coil[index].x, 0, coil[index].z), [
				Vector3(radii[index] * 0.86, coil[index].y - 0.055, radii[index] * 0.79),
				Vector3(radii[index], coil[index].y, radii[index]),
				Vector3(radii[index] * 0.84, coil[index].y + 0.055, radii[index] * 0.81)
			], 8, scales, PI / 8)
	# Pale segmented ventral plates and copper harness bands turn the tube into
	# a creature salvaged and riveted into the old seaworks.
	for entry in [
		{"x": -0.30, "y": 0.42, "z": 0.012, "w": 0.20},
		{"x": 0.23, "y": 0.67, "z": 0.030, "w": 0.24},
		{"x": 0.51, "y": 1.11, "z": 0.018, "w": 0.20},
		{"x": 0.12, "y": 1.57, "z": 0.075, "w": 0.29},
		{"x": -0.40, "y": 1.88, "z": 0.036, "w": 0.22},
		{"x": -0.26, "y": 2.26, "z": 0.052, "w": 0.18},
		{"x": 0.23, "y": 2.57, "z": 0.047, "w": 0.16}
	]:
		Meshes._plaque(body, Vector3(entry.x, entry.y, entry.z), PackedVector2Array([
			Vector2(-entry.w * 0.55, 0.11), Vector2(entry.w * 0.55, 0.10),
			Vector2(entry.w * 0.40, -0.09), Vector2(0, -0.15),
			Vector2(-entry.w * 0.48, -0.08)
		]), 0.043, belly)
		Meshes._box(body, Vector3(entry.x, entry.y + 0.11, entry.z + 0.055),
			Vector3(entry.w + 0.055, 0.034, 0.040), copper)
		for side in [-1, 1]:
			Meshes._box(body, Vector3(entry.x + side * entry.w * 0.43,
				entry.y + 0.11, entry.z + 0.082),
				Vector3(0.032, 0.032, 0.023), rim)

	# Exposed brine vents travel up a separate pivot. Subtle scale or light
	# pulses can animate Body/Spine without shifting the eel's outer coil.
	var spine := Node3D.new()
	spine.name = "Spine"
	spine.position = Vector3(0, 1.53, 0)
	body.add_child(spine)
	var spine_points: Array[Vector3] = [
		Vector3(-0.12, -0.73, 0.15), Vector3(0.14, -0.32, 0.18),
		Vector3(-0.12, 0.15, 0.21), Vector3(0.13, 0.58, 0.18),
		Vector3(-0.05, 0.94, 0.15)
	]
	for index in range(spine_points.size() - 1):
		Meshes._limb(spine, spine_points[index], spine_points[index + 1],
			0.072, 0.055, dark, 7)
		Meshes._limb(spine, spine_points[index] + Vector3(0, 0, 0.056),
			spine_points[index + 1] + Vector3(0, 0, 0.055),
			0.034, 0.026, brine, 6)
	for point in spine_points:
		Meshes._box(spine, point + Vector3(0, 0, 0.090),
			Vector3(0.12, 0.15, 0.039), pale,
			Vector3(0, 0, PI / 4))
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.29, 0.64, -0.30),
			Vector3(side * 0.45, 1.38, -0.33), 0.038, 0.036, copper, 7)
		Meshes._limb(body, Vector3(side * 0.42, 1.39, -0.33),
			Vector3(side * 0.31, 2.12, -0.30), 0.035, 0.028, copper, 7)
		for y in [0.97, 1.80]:
			Meshes._box(body, Vector3(side * 0.34, y, -0.269),
				Vector3(0.12, 0.084, 0.057), rim)

	# The separate head is a blunt eel skull and forward biting snout, with
	# luminous eyes and a dorsal crest instead of an armored human helmet.
	var head: Node3D = Meshes._head(body, 2.80)
	Meshes._profile(head, Vector3(0.38, 0, -0.11), [
		Vector3(0.17, 2.67, 0.20), Vector3(0.25, 2.87, 0.25),
		Vector3(0.21, 3.02, 0.22), Vector3(0.09, 3.09, 0.11)
	], 9, patina, PI / 9)
	Meshes._profile(head, Vector3(0.38, 0, 0.09), [
		Vector3(0.17, 2.80, 0.14), Vector3(0.22, 2.91, 0.20),
		Vector3(0.14, 3.03, 0.14)
	], 9, belly)
	Meshes._limb(head, Vector3(0.37, 2.87, 0.23),
		Vector3(0.28, 2.78, 0.49), 0.14, 0.11, scales, 8)
	Meshes._box(head, Vector3(0.28, 2.76, 0.44),
		Vector3(0.22, 0.045, 0.25), dark)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(0.38 + side * 0.14, 2.93, 0.105),
			Vector3(0.080, 0.078, 0.035), copper,
			Vector3(0, 0, PI / 4))
		Meshes._box(head, Vector3(0.38 + side * 0.14, 2.93, 0.132),
			Vector3(0.037, 0.039, 0.018), pale)
		Meshes._plaque(head, Vector3(0.36 + side * 0.10, 3.06, -0.105), PackedVector2Array([
			Vector2(-0.09, -0.07), Vector2(0.09, -0.07),
			Vector2(side * 0.17, 0.13), Vector2(0, 0.08)
		]), 0.057, copper)
	Meshes._limb(head, Vector3(0.10, 2.99, -0.11),
		Vector3(0.02, 3.16, -0.13), 0.08, 0.012, scales, 6)
	Meshes._box(head, Vector3(0.28, 2.81, 0.555),
		Vector3(0.13, 0.040, 0.046), rim)

	# The side fins are the combat arms. One is a broad copper ward, the
	# other a three-pronged fin that cuts across the target on attack.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.54, 1.66, -0.18))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.24, -0.26, 0.14),
		0.12, 0.083, patina, 7)
	Meshes._plaque(left, Vector3(0.31, -0.37, 0.23), PackedVector2Array([
		Vector2(-0.20, 0.32), Vector2(0.14, 0.35),
		Vector2(0.25, 0.08), Vector2(0.16, -0.39),
		Vector2(-0.17, -0.32)
	]), 0.073, copper)
	for ridge in [-1, 0, 1]:
		Meshes._limb(left, Vector3(0.13 + ridge * 0.07, -0.16, 0.310),
			Vector3(0.31 + ridge * 0.09, -0.68, 0.310),
			0.013, 0.010, rim, 5)
	Meshes._box(left, Vector3(0.31, -0.34, 0.330),
		Vector3(0.10, 0.13, 0.024), brine)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.55, 1.76, -0.17))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.25, -0.27, 0.12),
		0.11, 0.075, patina, 7)
	Meshes._plaque(right, Vector3(-0.29, -0.43, 0.20), PackedVector2Array([
		Vector2(-0.17, 0.30), Vector2(0.17, 0.30),
		Vector2(0.09, -0.34), Vector2(-0.09, -0.43)
	]), 0.064, scales)
	for prong in [-1, 0, 1]:
		Meshes._limb(right, Vector3(-0.29 + prong * 0.11, -0.48, 0.265),
			Vector3(-0.32 + prong * 0.13, -0.85 - 0.09 * absf(prong), 0.31),
			0.040, 0.008, copper, 6)
	return root


static func tide_anchor() -> Node3D:
	var root: Node3D = Meshes._rig("TideAnchor")
	var body: Node3D = root.get_node("Body")
	var iron := Meshes._weathered("#46575a", "#25383d", 0.76, 0.42, 10.4)
	var patina := Meshes._weathered("#6b968b", "#3c6867", 0.72, 0.24, 10.9)
	var bronze := Meshes._weathered("#af8b68", "#617a70", 0.57, 0.48, 11.2)
	var rim := Meshes._material("#d5b38a", 0.48, 0.55)
	var dark := Meshes._material("#20353b", 0.58, 0.20)
	var brine := Meshes._material("#73e7d8", 0.27, 0.02, 1.27)

	# A scarred central stock keeps the small unit grounded. Its buoy lamp
	# makes it an obvious separate target beside the much taller Saltcoil.
	Meshes._profile(body, Vector3(0, 0, -0.07), [
		Vector3(0.21, 0.03, 0.20), Vector3(0.24, 0.14, 0.22),
		Vector3(0.13, 0.26, 0.14)
	], 8, iron, PI / 8)
	Meshes._limb(body, Vector3(0, 0.17, -0.07),
		Vector3(0, 1.32, -0.09), 0.13, 0.11, bronze, 8)
	for y in [0.38, 0.76, 1.17]:
		Meshes._box(body, Vector3(0, y, 0.045),
			Vector3(0.29, 0.073, 0.064), iron)
		Meshes._box(body, Vector3(0, y, 0.083),
			Vector3(0.12, 0.022, 0.022), rim)
	Meshes._limb(body, Vector3(-0.32, 0.77, -0.09),
		Vector3(0.32, 0.77, -0.09), 0.092, 0.092, iron, 7)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.34, 0.77, -0.09),
			Vector3(0.13, 0.17, 0.14), bronze)
		Meshes._box(body, Vector3(side * 0.35, 0.77, 0.004),
			Vector3(0.054, 0.055, 0.024), rim)

	# The lantern is carried on the Head pivot, so a hit bends its ring and
	# pale glass together. It reads as a buoy instead of a humanoid face.
	var head: Node3D = Meshes._head(body, 1.30)
	Meshes._torus(head, Vector3(0, 1.42, -0.09),
		0.14, 0.20, bronze, 11)
	Meshes._torus(head, Vector3(0, 1.42, -0.045),
		0.09, 0.12, rim, 11)
	Meshes._box(head, Vector3(0, 1.27, 0.06),
		Vector3(0.28, 0.28, 0.21), patina)
	Meshes._box(head, Vector3(0, 1.27, 0.191),
		Vector3(0.20, 0.19, 0.043), dark)
	Meshes._box(head, Vector3(0, 1.27, 0.221),
		Vector3(0.14, 0.14, 0.027), brine)
	Meshes._box(head, Vector3(0, 1.27, 0.249),
		Vector3(0.025, 0.19, 0.019), bronze)
	Meshes._box(head, Vector3(0, 1.27, 0.249),
		Vector3(0.19, 0.026, 0.019), bronze)
	Meshes._profile(head, Vector3(0, 0, -0.08), [
		Vector3(0.10, 1.48, 0.10), Vector3(0.13, 1.56, 0.12),
		Vector3(0.055, 1.64, 0.060)
	], 7, patina, PI / 7)

	# The flukes are independently animated arms. One tooth is bitten short;
	# the other grows a full hooked barb, giving a clear uneven silhouette.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.25, 0.77, -0.09))
	left.scale.x = 0.85
	Meshes._limb(left, Vector3.ZERO, Vector3(0.21, -0.31, 0.04),
		0.085, 0.075, iron, 7)
	Meshes._limb(left, Vector3(0.21, -0.31, 0.04),
		Vector3(0.30, -0.54, 0.11), 0.075, 0.060, bronze, 7)
	Meshes._plaque(left, Vector3(0.32, -0.48, 0.16), PackedVector2Array([
		Vector2(-0.13, -0.12), Vector2(0.08, -0.13),
		Vector2(0.16, 0.08), Vector2(0.02, 0.24), Vector2(-0.12, 0.08)
	]), 0.068, iron)
	Meshes._box(left, Vector3(0.32, -0.39, 0.244),
		Vector3(0.08, 0.055, 0.027), brine)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.25, 0.77, -0.09))
	right.scale.x = 0.85
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.19, -0.30, 0.04),
		0.085, 0.074, iron, 7)
	Meshes._limb(right, Vector3(-0.19, -0.30, 0.04),
		Vector3(-0.22, -0.48, 0.10), 0.070, 0.047, bronze, 7)
	Meshes._plaque(right, Vector3(-0.24, -0.42, 0.15), PackedVector2Array([
		Vector2(-0.12, -0.10), Vector2(0.08, -0.12),
		Vector2(0.13, 0.02), Vector2(0.015, 0.15), Vector2(-0.105, 0.10)
	]), 0.060, iron)
	Meshes._box(right, Vector3(-0.24, -0.36, 0.229),
		Vector3(0.045, 0.045, 0.024), rim)
	return root
