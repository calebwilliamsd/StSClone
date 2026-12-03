extends RefCounted

# The Still Engine: an original post-campaign iron kiln with a visible
# emerald time weight. +Z faces the player. Shoulder pivots match CombatStage.
const Meshes = preload("res://scripts/stage_models.gd")

static func still_engine() -> Node3D:
	var root: Node3D = Meshes._rig("StillEngine")
	var body: Node3D = root.get_node("Body")
	var iron := Meshes._weathered("#303838", "#172528", 0.79, 0.30, 9.2)
	var forged := Meshes._weathered("#4d5651", "#253133", 0.67, 0.43, 8.1)
	var ash := Meshes._weathered("#555b53", "#313b39", 0.88, 0.10, 7.2)
	var dark := Meshes._material("#121f22", 0.88, 0.25)
	var brass := Meshes._weathered("#9c8869", "#4f5c54", 0.53, 0.54, 8.3)
	var brass_edge := Meshes._material("#c6ac7b", 0.44, 0.70)
	var glass := Meshes._material("#102f2e", 0.28, 0.30)
	var emerald := Meshes._material("#48efb0", 0.28, 0.08, 1.56)
	var ember := Meshes._material("#d49c68", 0.53, 0.08, 0.52)

	# Three uneven anchor feet keep the machine grounded and separate it
	# from the hovering Hollow Crown and the broad-mouthed Furnace Cantor.
	for side in [-1, 1]:
		var x: float = side * 0.63
		Meshes._profile(body, Vector3(x, 0, -0.06), [
			Vector3(0.34, 0.0, 0.39), Vector3(0.28, 0.17, 0.30),
			Vector3(0.19, 0.42, 0.21)
		], 8, forged, PI / 8)
		Meshes._limb(body, Vector3(side * 0.49, 0.94, -0.10),
			Vector3(x, 0.23, -0.06), 0.19, 0.15, iron, 7)
		Meshes._box(body, Vector3(x, 0.11, 0.30), Vector3(0.37, 0.10, 0.34),
			iron, Vector3(0, side * 0.13, 0))
	Meshes._box(body, Vector3(0, 0.13, -0.48), Vector3(0.60, 0.17, 0.44), ash)
	Meshes._limb(body, Vector3(0, 0.34, -0.46), Vector3(0, 1.02, -0.26),
		0.20, 0.15, forged, 8)

	# A narrow kiln column sits behind an open, framed clockwork cavity.
	Meshes._profile(body, Vector3(0, 0, -0.20), [
		Vector3(0.37, 0.46, 0.37), Vector3(0.52, 0.83, 0.48),
		Vector3(0.49, 1.70, 0.42), Vector3(0.44, 2.35, 0.34),
		Vector3(0.34, 2.76, 0.29)
	], 8, iron, PI / 8)
	for height in [0.73, 2.34]:
		Meshes._profile(body, Vector3(0, 0, -0.20), [
			Vector3(0.48, height - 0.08, 0.41),
			Vector3(0.55, height, 0.48),
			Vector3(0.50, height + 0.075, 0.43)
		], 8, forged, PI / 8)
	Meshes._box(body, Vector3(0, 1.48, 0.237), Vector3(0.79, 1.29, 0.11), brass)
	Meshes._box(body, Vector3(0, 1.48, 0.318), Vector3(0.65, 1.14, 0.08), dark)
	Meshes._box(body, Vector3(0, 1.48, 0.373), Vector3(0.55, 1.00, 0.045), glass)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.54, 0.58, 0.37),
			Vector3(side * 0.54, 2.68, 0.31), 0.092, 0.084, brass, 7)
		Meshes._box(body, Vector3(side * 0.55, 1.44, 0.43),
			Vector3(0.079, 1.50, 0.075), forged)
		for height in [0.84, 2.17]:
			Meshes._torus(body, Vector3(side * 0.54, height, 0.42),
				0.091, 0.14, brass_edge, 9)
	Meshes._limb(body, Vector3(-0.62, 2.68, 0.27),
		Vector3(0.62, 2.68, 0.27), 0.10, 0.10, forged, 8)

	# The flywheel reads as a ring, not a solid disk, around the pendulum.
	var flywheel := Node3D.new()
	flywheel.name = "Flywheel"
	flywheel.position = Vector3(0, 1.53, 0.52)
	body.add_child(flywheel)
	Meshes._torus(flywheel, Vector3.FORWARD * 0.05, 0.39, 0.56, iron, 14)
	Meshes._torus(flywheel, Vector3.BACK * 0.02, 0.425, 0.48, brass, 14)
	Meshes._torus(flywheel, Vector3.BACK * 0.07, 0.35, 0.38, emerald, 14)
	for angle in [0.0, PI / 2.0, PI, PI * 1.5]:
		var direction := Vector3(cos(angle), sin(angle), 0)
		Meshes._limb(flywheel, direction * 0.16, direction * 0.46, 0.042, 0.031, brass, 6)
	Meshes._torus(flywheel, Vector3.BACK * 0.10, 0.095, 0.16, forged, 10)
	Meshes._box(flywheel, Vector3.BACK * 0.19, Vector3(0.12, 0.12, 0.06), emerald,
		Vector3(0, 0, PI / 4))

	# The Head pivot owns the tall fork and the suspended weight. Stage idle,
	# hit and death motion sway the whole assembly around y=2.68.
	var top: Node3D = Meshes._head(body, 2.68)
	for side in [-1, 1]:
		Meshes._limb(top, Vector3(side * 0.28, 2.55, 0.19),
			Vector3(side * 0.29, 3.44, 0.16), 0.095, 0.074, forged, 7)
		Meshes._profile(top, Vector3(side * 0.30, 0, 0.16), [
			Vector3(0.13, 3.29, 0.12), Vector3(0.17, 3.48, 0.14),
			Vector3(0.05, 3.70, 0.07)
		], 7, brass, PI / 7)
		Meshes._box(top, Vector3(side * 0.29, 3.43, 0.31),
			Vector3(0.09, 0.19, 0.035), emerald)
	Meshes._limb(top, Vector3(-0.30, 3.19, 0.18),
		Vector3(0.30, 3.19, 0.18), 0.064, 0.064, iron, 7)
	Meshes._torus(top, Vector3(0, 2.68, 0.44), 0.15, 0.24, brass, 10)
	Meshes._limb(top, Vector3(0, 2.67, 0.48), Vector3(0.06, 1.30, 0.70),
		0.047, 0.034, brass_edge, 7)
	Meshes._profile(top, Vector3(0.06, 0, 0.71), [
		Vector3(0.11, 1.17, 0.11), Vector3(0.20, 1.30, 0.15),
		Vector3(0.17, 1.58, 0.12), Vector3(0.065, 1.73, 0.06)
	], 8, emerald, PI / 8)
	Meshes._torus(top, Vector3(0.06, 1.36, 0.78), 0.16, 0.215, brass_edge, 10)
	Meshes._box(top, Vector3(0.06, 1.41, 0.88),
		Vector3(0.10, 0.36, 0.036), emerald)

	# The left arm is a hinged ward plate; the right is a heavy striker.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.63, 2.34, -0.02))
	Meshes._torus(left, Vector3(0, 0, 0.02), 0.15, 0.22, brass, 10)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.30, -0.37, 0.06),
		0.17, 0.12, forged, 7)
	Meshes._limb(left, Vector3(0.30, -0.37, 0.06),
		Vector3(0.33, -0.84, 0.28), 0.12, 0.10, iron, 7)
	Meshes._box(left, Vector3(0.33, -0.84, 0.43),
		Vector3(0.43, 0.57, 0.18), iron, Vector3(0, -0.14, -0.12))
	for rib in [-1, 0, 1]:
		Meshes._box(left, Vector3(0.33 + rib * 0.13, -0.83, 0.54),
			Vector3(0.044, 0.46, 0.045), brass)
	Meshes._box(left, Vector3(0.33, -0.84, 0.58),
		Vector3(0.12, 0.32, 0.035), emerald)

	var right := Meshes._arm(body, "RightArm", Vector3(-0.63, 2.37, -0.10))
	Meshes._torus(right, Vector3(0, 0, 0.03), 0.16, 0.23, brass, 10)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.35, -0.35, 0.03),
		0.20, 0.13, forged, 7)
	Meshes._limb(right, Vector3(-0.35, -0.35, 0.03),
		Vector3(-0.44, -0.79, 0.26), 0.13, 0.12, iron, 7)
	Meshes._limb(right, Vector3(-0.44, -0.77, 0.29),
		Vector3(-0.49, -1.15, 0.37), 0.072, 0.08, brass, 7)
	Meshes._profile(right, Vector3(-0.49, 0, 0.38), [
		Vector3(0.18, -1.35, 0.18), Vector3(0.27, -1.19, 0.24),
		Vector3(0.21, -0.96, 0.19), Vector3(0.10, -0.91, 0.10)
	], 7, forged, PI / 7)
	Meshes._box(right, Vector3(-0.49, -1.20, 0.63),
		Vector3(0.23, 0.11, 0.049), dark)
	Meshes._box(right, Vector3(-0.49, -1.20, 0.67),
		Vector3(0.15, 0.042, 0.026), ember)
	return root
