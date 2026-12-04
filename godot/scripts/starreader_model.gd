extends RefCounted

# Starreader: a traveling astronomer with stacked indigo robes and an open
# armillary. +Z faces the camera, and the root stands on y=0.
const Meshes = preload("res://scripts/stage_models.gd")

static func starreader() -> Node3D:
	var root: Node3D = Meshes._rig("Starreader")
	var body: Node3D = root.get_node("Body")
	var ink := Meshes._weathered("#293653", "#131d37", 0.90, 0.01, 8.8)
	var indigo := Meshes._weathered("#46527a", "#25314f", 0.86, 0.02, 9.8)
	var midnight := Meshes._material("#171f35", 0.94)
	var blue_edge := Meshes._material("#66769c", 0.83)
	var brass := Meshes._weathered("#bd9c62", "#71684e", 0.53, 0.54, 9.3)
	var brass_edge := Meshes._material("#e0c58a", 0.45, 0.52)
	var thread := Meshes._material("#e2c888", 0.76, 0.05, 0.44)
	var silver := Meshes._weathered("#bac1cf", "#75849a", 0.56, 0.31, 10.2)
	var silver_edge := Meshes._material("#e1e4e8", 0.45, 0.26)
	var lavender := Meshes._material("#c6b9ff", 0.27, 0.02, 1.24)
	var lavender_soft := Meshes._material("#8f83cb", 0.40, 0.06, 0.52)

	# Low boots and the separated coat hem make the traveler stand at floor
	# height even though the long robe is the dominant shape.
	for side in [-1, 1]:
		var x: float = side * 0.19
		Meshes._limb(body, Vector3(x * 0.8, 0.81, -0.025),
			Vector3(x, 0.21, 0.035), 0.11, 0.075, midnight, 7)
		Meshes._profile(body, Vector3(x, 0, 0.08), [
			Vector3(0.14, 0.015, 0.20), Vector3(0.15, 0.11, 0.20),
			Vector3(0.095, 0.28, 0.13)
		], 7, ink, PI / 7)
		Meshes._box(body, Vector3(x, 0.12, 0.215),
			Vector3(0.16, 0.034, 0.023), brass)

	# The lower robe has an ink-blue core and two overlapping traveling panels.
	# Pale edge piping separates the layers from the dark vault background.
	Meshes._profile(body, Vector3(0, 0, -0.025), [
		Vector3(0.31, 0.13, 0.24), Vector3(0.34, 0.62, 0.27),
		Vector3(0.285, 1.04, 0.225), Vector3(0.30, 1.48, 0.225),
		Vector3(0.25, 1.70, 0.19), Vector3(0.13, 1.86, 0.12)
	], 10, ink, PI / 10)
	Meshes._profile(body, Vector3(0, 0, -0.006), [
		Vector3(0.26, 0.91, 0.23), Vector3(0.31, 1.33, 0.26),
		Vector3(0.23, 1.66, 0.20), Vector3(0.14, 1.82, 0.12)
	], 10, indigo)
	Meshes._plaque(body, Vector3(-0.09, 0.88, 0.275), PackedVector2Array([
		Vector2(-0.18, 0.79), Vector2(0.10, 0.83),
		Vector2(0.20, 0.32), Vector2(0.12, -0.70),
		Vector2(-0.07, -0.75), Vector2(-0.22, -0.36)
	]), 0.040, indigo)
	Meshes._plaque(body, Vector3(0.14, 0.86, 0.284), PackedVector2Array([
		Vector2(-0.15, 0.76), Vector2(0.16, 0.76),
		Vector2(0.22, -0.56), Vector2(0.05, -0.76),
		Vector2(-0.18, -0.51)
	]), 0.039, midnight)
	Meshes._limb(body, Vector3(-0.26, 1.58, 0.315),
		Vector3(-0.22, 0.22, 0.319), 0.012, 0.009, brass_edge, 5)
	Meshes._limb(body, Vector3(0.28, 1.58, 0.327),
		Vector3(0.29, 0.30, 0.328), 0.012, 0.009, brass_edge, 5)
	Meshes._torus(body, Vector3(0, 1.00, 0.247), 0.255, 0.295, brass, 10)
	Meshes._box(body, Vector3(0, 1.02, 0.295),
		Vector3(0.14, 0.09, 0.047), brass_edge)
	Meshes._box(body, Vector3(0, 1.02, 0.325),
		Vector3(0.055, 0.055, 0.024), lavender_soft, Vector3(0, 0, PI / 4))

	# A large constellation arcs over the chest. Raised thread makes a readable
	# shape at combat distance, with several bright knots rather than tiny text.
	var stars := [
		Vector3(-0.18, 1.46, 0.326), Vector3(-0.03, 1.58, 0.331),
		Vector3(0.15, 1.43, 0.325), Vector3(0.06, 1.25, 0.326),
		Vector3(-0.12, 1.19, 0.324), Vector3(-0.18, 1.46, 0.326)
	]
	for index in range(stars.size() - 1):
		Meshes._limb(body, stars[index], stars[index + 1], 0.009, 0.008, thread, 5)
	for index in range(stars.size() - 1):
		Meshes._box(body, stars[index] + Vector3(0, 0, 0.012),
			Vector3(0.060, 0.060, 0.019), brass_edge, Vector3(0, 0, PI / 4))
	Meshes._profile(body, Vector3(0, 0, -0.02), [
		Vector3(0.22, 1.70, 0.18), Vector3(0.25, 1.79, 0.21),
		Vector3(0.15, 1.95, 0.14)
	], 10, midnight, PI / 10)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.16, 1.78, 0.226),
			Vector3(side * 0.04, 1.92, 0.157), 0.016, 0.012, brass, 6)

	# The silver face stays exposed within a narrow indigo crown. A single
	# luminous lavender visor is distinct from the Mothbinder's paired eyes.
	var head_geometry: Node3D = Meshes._head(body, 2.08)
	Meshes._profile(head_geometry, Vector3(0, 0, -0.025), [
		Vector3(0.15, 1.86, 0.13), Vector3(0.23, 1.99, 0.20),
		Vector3(0.225, 2.27, 0.20), Vector3(0.16, 2.38, 0.15),
		Vector3(0.05, 2.43, 0.06)
	], 10, silver, PI / 10)
	Meshes._profile(head_geometry, Vector3(0, 0, -0.09), [
		Vector3(0.23, 2.26, 0.20), Vector3(0.245, 2.39, 0.19),
		Vector3(0.155, 2.47, 0.12), Vector3(0.04, 2.49, 0.04)
	], 10, ink)
	Meshes._plaque(head_geometry, Vector3(0, 2.135, 0.196), PackedVector2Array([
		Vector2(-0.188, -0.10), Vector2(-0.19, 0.08),
		Vector2(-0.10, 0.17), Vector2(0.10, 0.17),
		Vector2(0.19, 0.08), Vector2(0.188, -0.10),
		Vector2(0, -0.19)
	]), 0.055, silver)
	Meshes._box(head_geometry, Vector3(0, 2.155, 0.267),
		Vector3(0.345, 0.087, 0.032), midnight)
	Meshes._box(head_geometry, Vector3(0, 2.155, 0.290),
		Vector3(0.305, 0.043, 0.024), lavender)
	Meshes._box(head_geometry, Vector3(0, 2.155, 0.307),
		Vector3(0.060, 0.050, 0.016), silver_edge, Vector3(0, 0, PI / 4))
	Meshes._limb(head_geometry, Vector3(0, 2.085, 0.270),
		Vector3(0, 1.98, 0.286), 0.015, 0.010, brass_edge, 5)
	for side in [-1, 1]:
		Meshes._box(head_geometry, Vector3(side * 0.20, 2.16, 0.23),
			Vector3(0.035, 0.115, 0.042), brass)
		Meshes._limb(head_geometry, Vector3(side * 0.13, 2.42, 0.04),
			Vector3(side * 0.25, 2.48, 0.04), 0.019, 0.010, brass, 6)

	# Loose but narrow sleeves preserve the shoulder animation contract.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.34, 1.69, -0.025))
	Meshes._profile(left, Vector3(0.045, 0, 0), [
		Vector3(0.12, -0.18, 0.11), Vector3(0.19, -0.015, 0.16),
		Vector3(0.11, 0.12, 0.10)
	], 8, indigo, PI / 8)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.15, -0.35, 0.065),
		0.125, 0.09, ink, 7)
	Meshes._limb(left, Vector3(0.15, -0.35, 0.065),
		Vector3(0.10, -0.53, 0.22), 0.095, 0.065, indigo, 7)
	Meshes._torus(left, Vector3(0.11, -0.46, 0.19), 0.085, 0.12, brass, 8)
	Meshes._box(left, Vector3(0.10, -0.54, 0.265),
		Vector3(0.14, 0.14, 0.11), silver)

	var right := Meshes._arm(body, "RightArm", Vector3(-0.34, 1.69, -0.025))
	Meshes._profile(right, Vector3(-0.045, 0, 0), [
		Vector3(0.12, -0.18, 0.11), Vector3(0.19, -0.015, 0.16),
		Vector3(0.11, 0.12, 0.10)
	], 8, indigo, PI / 8)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.15, -0.34, 0.065),
		0.125, 0.09, ink, 7)
	Meshes._limb(right, Vector3(-0.15, -0.34, 0.065),
		Vector3(-0.15, -0.51, 0.23), 0.095, 0.065, indigo, 7)
	Meshes._box(right, Vector3(-0.15, -0.52, 0.27),
		Vector3(0.14, 0.14, 0.11), silver)
	Meshes._limb(right, Vector3(-0.16, -0.57, 0.32),
		Vector3(-0.49, 0.19, 0.38), 0.034, 0.024, brass, 7)
	Meshes._limb(right, Vector3(-0.49, 0.19, 0.38),
		Vector3(-0.56, 0.35, 0.39), 0.023, 0.004, silver, 7)
	Meshes._torus(right, Vector3(-0.45, 0.10, 0.40),
		0.075, 0.11, lavender_soft, 9)

	# A shoulder-mounted armillary is an optional, independent animation pivot.
	# Three open rings leave negative space around the small lavender star.
	Meshes._limb(body, Vector3(0.31, 1.71, -0.075),
		Vector3(0.52, 2.00, -0.115), 0.057, 0.032, brass, 7)
	var astrolabe := Node3D.new()
	astrolabe.name = "Astrolabe"
	astrolabe.position = Vector3(0.53, 2.10, -0.105)
	body.add_child(astrolabe)
	for orientation in [Vector3.ZERO, Vector3(0.0, PI / 3.0, PI / 7.0),
			Vector3(0.0, -PI / 3.0, -PI / 7.0)]:
		var orbit := Node3D.new()
		astrolabe.add_child(orbit)
		orbit.rotation = orientation
		Meshes._torus(orbit, Vector3.ZERO, 0.215, 0.255, brass_edge, 12)
	Meshes._profile(astrolabe, Vector3.ZERO, [
		Vector3(0.025, -0.07, 0.025), Vector3(0.074, 0, 0.074),
		Vector3(0.025, 0.07, 0.025)
	], 8, lavender, PI / 8)
	Meshes._box(astrolabe, Vector3(0, 0, 0.078),
		Vector3(0.072, 0.072, 0.024), brass_edge, Vector3(0, 0, PI / 4))
	return root
