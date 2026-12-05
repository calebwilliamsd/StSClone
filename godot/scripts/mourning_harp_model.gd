extends RefCounted

# The Mourning Harp is a hovering funerary instrument, not a crowned figure.
# Its open frame and separate strings remain legible against the Belfry wall.
# +Z faces the camera; y=0 is the stage floor.
const Meshes = preload("res://scripts/stage_models.gd")

static func mourning_harp() -> Node3D:
	var root: Node3D = Meshes._rig("MourningHarp")
	var body: Node3D = root.get_node("Body")
	var slate := Meshes._weathered("#55505d", "#2c303d", 0.82, 0.17, 8.7)
	var dark := Meshes._material("#242632", 0.90, 0.06)
	var plum := Meshes._material("#70627e", 0.82)
	var bone := Meshes._weathered("#d5c9bd", "#8f8791", 0.69, 0.06, 9.5)
	var bone_edge := Meshes._material("#ede0d2", 0.56, 0.04)
	var pewter := Meshes._weathered("#a8a8ad", "#656776", 0.55, 0.52, 10.6)
	var lilac := Meshes._material("#d6a5e8", 0.36, 0.03, 0.82)
	var bright := Meshes._material("#f3d8ff", 0.29, 0.01, 1.32)

	# A weighted, suspended heel and two split mourning ribbons establish the
	# hover without hiding the negative space inside the actual harp frame.
	Meshes._profile(body, Vector3(-0.20, 0, -0.14), [
		Vector3(0.05, 0.27, 0.07), Vector3(0.16, 0.48, 0.14),
		Vector3(0.24, 0.72, 0.19), Vector3(0.17, 0.88, 0.15)
	], 8, slate, PI / 8)
	Meshes._box(body, Vector3(-0.20, 0.47, 0.015),
		Vector3(0.25, 0.10, 0.10), bone)
	for side in [-1, 1]:
		var x: float = side * 0.36
		Meshes._plaque(body, Vector3(x, 0.67, -0.21), PackedVector2Array([
			Vector2(-0.12, 0.33), Vector2(0.13, 0.27),
			Vector2(side * 0.09, -0.33), Vector2(-side * 0.02, -0.53),
			Vector2(-0.11, -0.27)
		]), 0.032, plum)
		Meshes._limb(body, Vector3(x - 0.06, 0.91, -0.169),
			Vector3(x - 0.04, 0.28, -0.168), 0.011, 0.009, bone_edge, 5)

	# The load-bearing slate bow climbs the left side, curls into a high
	# funerary scroll, then reaches across to the string rail on the right.
	# Every piece is volumetric so the frame catches side light and shadow.
	Meshes._limb(body, Vector3(-0.43, 0.70, -0.04),
		Vector3(-0.64, 1.44, -0.11), 0.15, 0.16, slate, 8)
	Meshes._limb(body, Vector3(-0.64, 1.44, -0.11),
		Vector3(-0.72, 2.31, -0.15), 0.16, 0.13, slate, 8)
	Meshes._limb(body, Vector3(-0.72, 2.31, -0.15),
		Vector3(-0.49, 2.93, -0.17), 0.13, 0.105, bone, 8)
	Meshes._limb(body, Vector3(-0.49, 2.93, -0.17),
		Vector3(-0.12, 3.16, -0.16), 0.105, 0.092, bone, 8)
	Meshes._limb(body, Vector3(-0.12, 3.16, -0.16),
		Vector3(0.43, 2.94, -0.14), 0.09, 0.075, bone, 8)
	Meshes._limb(body, Vector3(0.43, 2.94, -0.14),
		Vector3(0.56, 2.64, -0.14), 0.075, 0.07, pewter, 7)
	Meshes._limb(body, Vector3(0.52, 2.70, -0.16),
		Vector3(0.50, 0.87, -0.08), 0.086, 0.10, pewter, 8)
	Meshes._limb(body, Vector3(-0.43, 0.72, -0.04),
		Vector3(0.50, 0.87, -0.08), 0.125, 0.092, bone, 8)
	Meshes._limb(body, Vector3(-0.39, 0.91, 0.02),
		Vector3(0.43, 1.03, -0.01), 0.042, 0.035, pewter, 7)

	# A second, pale inlay tracks the outer bow without closing the opening.
	for segment in [
		[Vector3(-0.54, 0.80, 0.087), Vector3(-0.76, 1.49, 0.017)],
		[Vector3(-0.76, 1.49, 0.017), Vector3(-0.81, 2.29, -0.007)],
		[Vector3(-0.81, 2.29, -0.007), Vector3(-0.57, 2.98, -0.044)],
		[Vector3(-0.57, 2.98, -0.044), Vector3(-0.13, 3.24, -0.047)]
	]:
		Meshes._limb(body, segment[0], segment[1], 0.027, 0.022, bone_edge, 6)
	for at in [Vector3(-0.67, 1.51, 0.065), Vector3(-0.72, 2.30, 0.033),
		Vector3(-0.48, 2.95, 0.024)]:
		Meshes._box(body, at, Vector3(0.11, 0.14, 0.07),
			pewter, Vector3(0, 0, PI / 4))
		Meshes._box(body, at + Vector3(0, 0, 0.047),
			Vector3(0.045, 0.057, 0.020), lilac, Vector3(0, 0, PI / 4))

	# The hollow soundbox hangs low on the bow, offset from the string field.
	# Its dark opening and pale rim make the instrument read from a distance.
	Meshes._profile(body, Vector3(-0.43, 0, -0.04), [
		Vector3(0.18, 0.62, 0.19), Vector3(0.28, 0.85, 0.25),
		Vector3(0.29, 1.25, 0.27), Vector3(0.22, 1.48, 0.20)
	], 9, slate, PI / 9)
	Meshes._torus(body, Vector3(-0.40, 1.07, 0.238),
		0.17, 0.23, bone, 12)
	Meshes._torus(body, Vector3(-0.40, 1.07, 0.263),
		0.13, 0.16, pewter, 12)
	Meshes._box(body, Vector3(-0.40, 1.07, 0.243),
		Vector3(0.19, 0.24, 0.037), dark)
	Meshes._box(body, Vector3(-0.40, 1.07, 0.274),
		Vector3(0.07, 0.18, 0.028), lilac, Vector3(0, 0, PI / 5))
	Meshes._plaque(body, Vector3(-0.40, 1.67, 0.054), PackedVector2Array([
		Vector2(-0.09, 0.15), Vector2(0.11, 0.15),
		Vector2(0.13, -0.10), Vector2(0, -0.21), Vector2(-0.13, -0.10)
	]), 0.033, bone)
	Meshes._box(body, Vector3(-0.40, 1.67, 0.097),
		Vector3(0.09, 0.057, 0.020), plum)

	# Strings occupy their own pivot for a slight idle sway or pluck cue.
	# Eight lines have staggered top anchors and a shared sloped bridge;
	# brighter third/sixth courses remain visible at the full combat camera.
	var strings := Node3D.new()
	strings.name = "Strings"
	strings.position = Vector3(0, 1.86, 0)
	body.add_child(strings)
	for index in range(8):
		var x: float = -0.31 + float(index) * 0.103
		var top_y: float = 3.00 - 0.18 * float(index) / 7.0
		var bottom_y: float = 0.96 + 0.12 * float(index) / 7.0
		var front_z: float = 0.093 + 0.005 * float(index % 2)
		Meshes._limb(strings,
			Vector3(x - 0.05, top_y - 1.86, front_z),
			Vector3(x + 0.025, bottom_y - 1.86, front_z),
			0.012 if index in [2, 5] else 0.008,
			0.010 if index in [2, 5] else 0.007,
			bright if index in [2, 5] else lilac, 5)
		Meshes._box(body, Vector3(x - 0.05, top_y, 0.095),
			Vector3(0.060, 0.095, 0.055), bone)
		Meshes._box(body, Vector3(x + 0.025, bottom_y, 0.101),
			Vector3(0.044, 0.075, 0.051), pewter)
	Meshes._limb(strings, Vector3(-0.32, -0.75, 0.118),
		Vector3(0.44, -0.62, 0.118), 0.015, 0.015, bone_edge, 6)

	# The Head pivot owns a small scroll and funeral finial, rather than a
	# humanoid face or the Hollow Crown's circular halo.
	var head: Node3D = Meshes._head(body, 2.96)
	Meshes._torus(head, Vector3(-0.23, 3.12, -0.08),
		0.12, 0.175, pewter, 11)
	Meshes._torus(head, Vector3(-0.23, 3.12, -0.013),
		0.065, 0.09, lilac, 11)
	Meshes._limb(head, Vector3(-0.12, 3.16, -0.15),
		Vector3(0.045, 3.33, -0.13), 0.055, 0.022, bone, 7)
	Meshes._profile(head, Vector3(0.045, 0, -0.13), [
		Vector3(0.025, 3.22, 0.03), Vector3(0.073, 3.28, 0.07),
		Vector3(0.04, 3.37, 0.04)
	], 7, bone_edge, PI / 7)
	Meshes._box(head, Vector3(0.045, 3.30, -0.048),
		Vector3(0.052, 0.062, 0.020), bright,
		Vector3(0, 0, PI / 4))

	# Left: a defensive, ribbed resonator shutter that can fold over strings.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.52, 2.12, -0.12))
	Meshes._torus(left, Vector3.ZERO, 0.10, 0.155, pewter, 10)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.21, -0.33, 0.08),
		0.12, 0.09, slate, 7)
	Meshes._limb(left, Vector3(0.21, -0.33, 0.08),
		Vector3(0.25, -0.66, 0.24), 0.09, 0.08, bone, 7)
	Meshes._plaque(left, Vector3(0.27, -0.56, 0.28), PackedVector2Array([
		Vector2(-0.18, 0.35), Vector2(0.17, 0.36),
		Vector2(0.24, 0.05), Vector2(0.15, -0.35),
		Vector2(-0.15, -0.37), Vector2(-0.23, 0.03)
	]), 0.09, plum)
	for rib in [-1, 0, 1]:
		Meshes._box(left, Vector3(0.27 + float(rib) * 0.11, -0.56, 0.385),
			Vector3(0.028, 0.65, 0.042), bone)
	Meshes._box(left, Vector3(0.27, -0.56, 0.416),
		Vector3(0.10, 0.32, 0.024), lilac)

	# Right: a long ceremonial striker, with a pale bell-bone head.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.65, 1.94, -0.10))
	Meshes._torus(right, Vector3.ZERO, 0.10, 0.15, pewter, 10)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.22, -0.30, 0.11),
		0.12, 0.08, slate, 7)
	Meshes._limb(right, Vector3(-0.22, -0.30, 0.11),
		Vector3(-0.24, -0.69, 0.26), 0.08, 0.07, bone, 7)
	Meshes._limb(right, Vector3(-0.24, -0.69, 0.26),
		Vector3(-0.28, -1.07, 0.36), 0.038, 0.040, pewter, 7)
	Meshes._profile(right, Vector3(-0.28, 0, 0.36), [
		Vector3(0.12, -1.18, 0.12), Vector3(0.20, -1.04, 0.19),
		Vector3(0.16, -0.89, 0.15), Vector3(0.07, -0.84, 0.07)
	], 8, bone, PI / 8)
	Meshes._torus(right, Vector3(-0.28, -1.04, 0.552),
		0.08, 0.12, pewter, 10)
	Meshes._box(right, Vector3(-0.28, -1.04, 0.566),
		Vector3(0.09, 0.06, 0.026), bright)
	return root
