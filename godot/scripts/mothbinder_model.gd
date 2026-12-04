extends RefCounted

# Mothbinder: a slender silk traveler with a split moth mantle and ritual spindle.
# +Z faces the camera; y=0 is the floor. The mantle rests behind the shoulder rig.
const Meshes = preload("res://scripts/stage_models.gd")

static func mothbinder() -> Node3D:
	var root: Node3D = Meshes._rig("Mothbinder")
	var body: Node3D = root.get_node("Body")
	var robe := Meshes._weathered("#6e526a", "#382d43", 0.94, 0.0, 8.1)
	var plum := Meshes._material("#48334b", 0.95)
	var plum_edge := Meshes._material("#806378", 0.88)
	var dusk := Meshes._material("#282632", 0.97)
	var silk := Meshes._material("#d0a35e", 0.76, 0.0, 0.30)
	var silk_light := Meshes._material("#f1d28b", 0.65, 0.0, 0.74)
	var thread := Meshes._material("#f9dfa1", 0.72, 0.0, 0.49)
	var silver := Meshes._weathered("#b7b9b3", "#737c83", 0.56, 0.30, 10.1)
	var silver_edge := Meshes._material("#e0dfd0", 0.45, 0.28)
	var mask_dark := Meshes._material("#303641", 0.82)
	var eye := Meshes._material("#f7e7b6", 0.30, 0.02, 1.18)

	# The boots show below the robe's narrow hem, keeping the figure grounded.
	for side in [-1, 1]:
		var x: float = side * 0.17
		Meshes._limb(body, Vector3(x, 0.72, -0.025), Vector3(x * 1.08, 0.18, 0.035),
			0.095, 0.072, dusk, 7)
		Meshes._profile(body, Vector3(x * 1.09, 0, 0.085), [
			Vector3(0.115, 0.015, 0.185), Vector3(0.13, 0.105, 0.18),
			Vector3(0.085, 0.24, 0.105)
		], 7, plum, PI / 7)
		Meshes._box(body, Vector3(x * 1.09, 0.09, 0.205),
			Vector3(0.15, 0.033, 0.025), silk)

	# A traveling robe hugs the waist and narrows again above the collar. The
	# forward silk panels are layered, rather than a solid coat of light color.
	Meshes._profile(body, Vector3(0, 0, -0.015), [
		Vector3(0.245, 0.12, 0.20), Vector3(0.32, 0.45, 0.25),
		Vector3(0.30, 0.94, 0.235), Vector3(0.265, 1.45, 0.215),
		Vector3(0.23, 1.70, 0.19), Vector3(0.12, 1.85, 0.11)
	], 9, robe, PI / 9)
	Meshes._profile(body, Vector3(0, 0, 0.015), [
		Vector3(0.225, 0.87, 0.215), Vector3(0.277, 1.35, 0.245),
		Vector3(0.22, 1.67, 0.20), Vector3(0.12, 1.85, 0.105)
	], 9, plum)
	Meshes._plaque(body, Vector3(-0.11, 0.91, 0.248), PackedVector2Array([
		Vector2(-0.14, 0.70), Vector2(0.11, 0.75), Vector2(0.20, 0.27),
		Vector2(0.11, -0.71), Vector2(-0.10, -0.84), Vector2(-0.20, -0.45)
	]), 0.031, silk)
	Meshes._plaque(body, Vector3(0.14, 0.93, 0.247), PackedVector2Array([
		Vector2(-0.08, 0.60), Vector2(0.11, 0.70), Vector2(0.17, -0.44),
		Vector2(0.015, -0.81), Vector2(-0.16, -0.55)
	]), 0.033, plum_edge)
	for offset in [-0.075, 0.045]:
		Meshes._limb(body, Vector3(offset, 1.61, 0.313),
			Vector3(offset * 0.74, 0.55, 0.307), 0.010, 0.009, thread, 5)
	Meshes._torus(body, Vector3(0, 1.02, 0.274), 0.235, 0.275, silver, 10)
	Meshes._profile(body, Vector3(0, 0, -0.015), [
		Vector3(0.21, 1.69, 0.18), Vector3(0.24, 1.77, 0.21),
		Vector3(0.13, 1.91, 0.12)
	], 9, silk, PI / 9)
	Meshes._box(body, Vector3(0, 1.45, 0.304),
		Vector3(0.09, 0.14, 0.024), silver_edge, Vector3(0, 0, PI / 4))

	# The wings are cloth, not anatomy: two travel-mantle panels hung from a
	# shoulder pivot. Their broad upper fold contracts to points near the floor.
	var mantle := Node3D.new()
	mantle.name = "Mantle"
	mantle.position = Vector3(0, 1.61, -0.10)
	body.add_child(mantle)
	for side in [-1, 1]:
		var wing := PackedVector2Array([
			Vector2(side * 0.15, 0.12), Vector2(side * 0.45, 0.15),
			Vector2(side * 0.78, -0.20), Vector2(side * 0.80, -0.57),
			Vector2(side * 0.56, -1.03), Vector2(side * 0.25, -1.43),
			Vector2(side * 0.19, -0.88), Vector2(side * 0.31, -0.30)
		])
		Meshes._plaque(mantle, Vector3(0, 0, -0.15), wing, 0.035, plum)
		var inset := PackedVector2Array([
			Vector2(side * 0.27, 0.055), Vector2(side * 0.49, -0.025),
			Vector2(side * 0.66, -0.29), Vector2(side * 0.60, -0.57),
			Vector2(side * 0.41, -1.02), Vector2(side * 0.28, -1.25),
			Vector2(side * 0.27, -0.71), Vector2(side * 0.37, -0.31)
		])
		Meshes._plaque(mantle, Vector3(0, 0, -0.104), inset, 0.025, silk)
		for end in [Vector3(side * 0.67, -0.28, -0.06),
				Vector3(side * 0.49, -0.79, -0.06),
				Vector3(side * 0.29, -1.30, -0.06)]:
			Meshes._limb(mantle, Vector3(side * 0.27, 0.06, -0.06),
				end, 0.014, 0.007, thread, 5)
		Meshes._limb(mantle, Vector3(side * 0.76, -0.19, -0.065),
			Vector3(side * 0.55, -1.00, -0.065), 0.012, 0.008, plum_edge, 5)
		Meshes._box(mantle, Vector3(side * 0.56, -0.42, -0.035),
			Vector3(0.082, 0.087, 0.022), silk_light, Vector3(0, 0, PI / 4))

	# The ash-silver insect mask is exposed, with paired pale eyes and two
	# separate antennae. Its own Head pivot reacts to combat poses.
	var head_geometry: Node3D = Meshes._head(body, 2.04)
	Meshes._profile(head_geometry, Vector3(0, 0, -0.01), [
		Vector3(0.135, 1.85, 0.13), Vector3(0.21, 1.97, 0.19),
		Vector3(0.205, 2.19, 0.19), Vector3(0.14, 2.31, 0.13),
		Vector3(0.045, 2.35, 0.05)
	], 9, silver, PI / 9)
	Meshes._plaque(head_geometry, Vector3(0, 2.105, 0.196), PackedVector2Array([
		Vector2(-0.175, -0.12), Vector2(-0.18, 0.065),
		Vector2(-0.10, 0.165), Vector2(0.10, 0.165),
		Vector2(0.18, 0.065), Vector2(0.175, -0.12),
		Vector2(0, -0.22)
	]), 0.052, silver_edge)
	Meshes._plaque(head_geometry, Vector3(0, 2.09, 0.257), PackedVector2Array([
		Vector2(-0.15, -0.095), Vector2(-0.10, 0.093),
		Vector2(0, 0.13), Vector2(0.10, 0.093),
		Vector2(0.15, -0.095), Vector2(0, -0.18)
	]), 0.014, mask_dark)
	Meshes._limb(head_geometry, Vector3(0, 2.255, 0.29),
		Vector3(0, 1.95, 0.345), 0.025, 0.010, silver_edge, 6)
	for side in [-1, 1]:
		Meshes._box(head_geometry, Vector3(side * 0.087, 2.13, 0.285),
			Vector3(0.095, 0.031, 0.018), eye,
			Vector3(0, side * 0.12, side * 0.25))
		Meshes._limb(head_geometry, Vector3(side * 0.102, 2.29, 0.015),
			Vector3(side * 0.24, 2.43, 0.02), 0.020, 0.015, silver, 6)
		Meshes._limb(head_geometry, Vector3(side * 0.24, 2.43, 0.02),
			Vector3(side * 0.36, 2.49, 0.075), 0.015, 0.006, silk_light, 6)
		Meshes._limb(head_geometry, Vector3(side * 0.19, 2.39, 0.02),
			Vector3(side * 0.28, 2.50, -0.005), 0.009, 0.003, silver_edge, 5)

	# Loose sleeves preserve shoulder motion. The right hand carries a narrow
	# spindle with a gold whorl; the other hand keeps a loop of silk thread.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.30, 1.69, -0.015))
	Meshes._profile(left, Vector3(0.055, 0, 0), [
		Vector3(0.11, -0.18, 0.10), Vector3(0.17, -0.01, 0.14),
		Vector3(0.10, 0.12, 0.10)
	], 8, silk)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.15, -0.31, 0.06),
		0.12, 0.09, robe, 7)
	Meshes._limb(left, Vector3(0.15, -0.31, 0.06), Vector3(0.12, -0.47, 0.22),
		0.095, 0.06, plum, 7)
	Meshes._box(left, Vector3(0.12, -0.48, 0.26),
		Vector3(0.12, 0.13, 0.11), silver)
	Meshes._torus(left, Vector3(0.16, -0.45, 0.335), 0.085, 0.12, silk_light, 9)
	Meshes._limb(left, Vector3(0.16, -0.40, 0.36),
		Vector3(0.20, -0.64, 0.38), 0.009, 0.005, thread, 5)

	var right := Meshes._arm(body, "RightArm", Vector3(-0.30, 1.70, -0.015))
	Meshes._profile(right, Vector3(-0.055, 0, 0), [
		Vector3(0.11, -0.18, 0.10), Vector3(0.17, -0.01, 0.14),
		Vector3(0.10, 0.12, 0.10)
	], 8, silk)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.15, -0.31, 0.06),
		0.12, 0.09, robe, 7)
	Meshes._limb(right, Vector3(-0.15, -0.31, 0.06), Vector3(-0.18, -0.47, 0.22),
		0.095, 0.06, plum, 7)
	Meshes._box(right, Vector3(-0.18, -0.48, 0.26),
		Vector3(0.12, 0.13, 0.11), silver)
	var grip := Vector3(-0.20, -0.50, 0.34)
	var spindle := Vector3(-0.43, 0.31, 0.42)
	Meshes._limb(right, grip, spindle, 0.040, 0.024, silver, 7)
	Meshes._limb(right, spindle, spindle + Vector3(-0.055, 0.26, 0.026),
		0.023, 0.003, silver_edge, 7)
	Meshes._torus(right, spindle + Vector3(0, -0.055, 0.04),
		0.105, 0.155, silk_light, 10)
	Meshes._box(right, spindle + Vector3(0, -0.045, 0.095),
		Vector3(0.12, 0.11, 0.025), silk,
		Vector3(0, 0, PI / 4))
	return root
