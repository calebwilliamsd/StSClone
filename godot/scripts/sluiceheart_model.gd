extends RefCounted

# The Sluiceheart: an ambulatory floodgate with a caged reservoir.
# +Z is forward; the root stands on y=0. CombatStage owns the standard
# shoulder/head animation pivots and may spin Body/Flywheel around Z.
const Meshes = preload("res://scripts/stage_models.gd")

static func sluiceheart() -> Node3D:
	var root: Node3D = Meshes._rig("Sluiceheart")
	var body: Node3D = root.get_node("Body")
	var slate := Meshes._weathered("#344c4e", "#203238", 0.83, 0.18, 8.7)
	var gate := Meshes._weathered("#52696a", "#263c41", 0.73, 0.37, 11.2)
	var iron := Meshes._weathered("#35464b", "#202c35", 0.69, 0.49, 10.4)
	var bronze := Meshes._weathered("#988361", "#486d66", 0.60, 0.53, 12.0)
	var edge := Meshes._material("#c7ac7c", 0.47, 0.62)
	var dark := Meshes._material("#132b32", 0.42, 0.22)
	var water := Meshes._material("#146d83", 0.30, 0.16, 0.42)
	var light := Meshes._material("#52d6df", 0.27, 0.04, 1.36)
	var foam := Meshes._material("#b0f0e6", 0.37, 0.01, 0.72)

	# A low two-foot chassis carries the slab-shaped gate. The offset rear
	# counterweight and front treads make the body look walkable, not mounted.
	for side in [-1, 1]:
		var x: float = side * 0.47
		Meshes._profile(body, Vector3(x, 0, -0.06), [
			Vector3(0.25, 0.015, 0.34), Vector3(0.29, 0.15, 0.35),
			Vector3(0.19, 0.31, 0.23)
		], 8, iron, PI / 8)
		Meshes._limb(body, Vector3(side * 0.36, 1.00, -0.16),
			Vector3(x, 0.22, -0.07), 0.22, 0.16, gate, 8)
		Meshes._box(body, Vector3(x, 0.13, 0.265),
			Vector3(0.42, 0.11, 0.26), bronze)
		Meshes._box(body, Vector3(x, 0.21, 0.302),
			Vector3(0.31, 0.07, 0.12), slate)
	Meshes._box(body, Vector3(0.26, 0.45, -0.43),
		Vector3(0.49, 0.35, 0.53), iron)
	Meshes._limb(body, Vector3(0.19, 0.38, -0.40),
		Vector3(0.21, 1.12, -0.31), 0.17, 0.18, bronze, 8)

	# Broad squared shoulders and a tapered lower gate distinguish this boss
	# from the Still Engine's vertical kiln column and front pendulum.
	Meshes._profile(body, Vector3(0, 0, -0.15), [
		Vector3(0.49, 0.68, 0.38), Vector3(0.59, 1.02, 0.43),
		Vector3(0.67, 1.47, 0.42), Vector3(0.70, 2.33, 0.40),
		Vector3(0.61, 2.65, 0.34), Vector3(0.39, 2.80, 0.25)
	], 8, slate, PI / 8)
	Meshes._box(body, Vector3(0, 1.63, 0.227),
		Vector3(1.27, 1.51, 0.16), bronze)
	Meshes._box(body, Vector3(0, 1.63, 0.327),
		Vector3(1.11, 1.33, 0.08), iron)
	Meshes._box(body, Vector3(0, 1.65, 0.380),
		Vector3(0.98, 1.17, 0.043), dark)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.61, 1.71, 0.35),
			Vector3(0.105, 1.82, 0.11), gate)
		for y in [0.97, 2.45]:
			Meshes._box(body, Vector3(side * 0.61, y, 0.44),
				Vector3(0.20, 0.13, 0.10), bronze)
	Meshes._box(body, Vector3(0, 0.84, 0.385),
		Vector3(1.40, 0.19, 0.17), gate)
	Meshes._box(body, Vector3(0, 2.52, 0.39),
		Vector3(1.44, 0.20, 0.18), gate)
	for x in [-0.47, 0.47]:
		Meshes._box(body, Vector3(x, 2.54, 0.50),
			Vector3(0.16, 0.055, 0.035), edge)

	# Water sits behind an iron lattice. The separate glow pivot lets the
	# Backpressure cue brighten the reservoir without changing the grille.
	var reservoir := Node3D.new()
	reservoir.name = "ReservoirGlow"
	body.add_child(reservoir)
	Meshes._box(reservoir, Vector3(0, 1.65, 0.424),
		Vector3(0.86, 1.04, 0.048), water)
	Meshes._box(reservoir, Vector3(-0.15, 1.74, 0.455),
		Vector3(0.43, 0.69, 0.025), light)
	Meshes._box(reservoir, Vector3(0.23, 1.53, 0.465),
		Vector3(0.28, 0.43, 0.025), light)
	for y in [1.21, 1.48, 1.83, 2.07]:
		Meshes._limb(reservoir, Vector3(-0.36, y, 0.483),
			Vector3(0.33, y + 0.06, 0.483), 0.010, 0.009, foam, 5)
	for x in [-0.41, -0.20, 0.025, 0.24, 0.43]:
		Meshes._box(body, Vector3(x, 1.65, 0.500),
			Vector3(0.056, 1.20, 0.092), bronze)
		Meshes._box(body, Vector3(x, 1.09, 0.554),
			Vector3(0.10, 0.12, 0.07), iron)
	for y in [1.07, 2.21]:
		Meshes._box(body, Vector3(0, y, 0.522),
			Vector3(1.02, 0.085, 0.098), gate)
	Meshes._box(body, Vector3(-0.38, 2.04, 0.569),
		Vector3(0.10, 0.11, 0.045), edge)
	Meshes._box(body, Vector3(0.35, 1.28, 0.569),
		Vector3(0.11, 0.10, 0.045), edge)

	# The handwheel is exposed in front of the bars. Stage animation can
	# rotate this pivot; its spokes and offset handle show the motion clearly.
	var flywheel := Node3D.new()
	flywheel.name = "Flywheel"
	flywheel.position = Vector3(0.12, 1.66, 0.65)
	body.add_child(flywheel)
	Meshes._torus(flywheel, Vector3.ZERO, 0.255, 0.34, bronze, 14)
	Meshes._torus(flywheel, Vector3(0, 0, 0.045), 0.27, 0.30, edge, 14)
	for angle in [0.0, PI / 2.0, PI, PI * 1.5]:
		var ray := Vector3(cos(angle), sin(angle), 0)
		Meshes._limb(flywheel, ray * 0.055, ray * 0.29,
			0.031, 0.025, gate, 7)
	Meshes._torus(flywheel, Vector3(0, 0, 0.065),
		0.068, 0.111, bronze, 10)
	Meshes._box(flywheel, Vector3(0, 0, 0.123),
		Vector3(0.09, 0.09, 0.05), edge, Vector3(0, 0, PI / 4))
	Meshes._limb(flywheel, Vector3(0.29, 0, 0.06),
		Vector3(0.29, 0, 0.21), 0.026, 0.025, edge, 7)
	Meshes._profile(flywheel, Vector3(0.29, 0, 0.21), [
		Vector3(0.064, -0.07, 0.065), Vector3(0.075, 0.025, 0.075),
		Vector3(0.04, 0.10, 0.04)
	], 7, bronze, PI / 7)

	# A squat head carries the pressure dial, asymmetrical overflow horn,
	# and the short gate crest rather than a humanoid face.
	var head: Node3D = Meshes._head(body, 2.71)
	Meshes._profile(head, Vector3(0.08, 0, -0.09), [
		Vector3(0.29, 2.57, 0.25), Vector3(0.33, 2.78, 0.26),
		Vector3(0.25, 3.02, 0.19), Vector3(0.11, 3.10, 0.10)
	], 8, iron, PI / 8)
	Meshes._box(head, Vector3(0.08, 2.80, 0.18),
		Vector3(0.49, 0.20, 0.10), bronze)
	Meshes._torus(head, Vector3(0.08, 2.80, 0.265),
		0.145, 0.19, edge, 12)
	Meshes._torus(head, Vector3(0.08, 2.80, 0.286),
		0.115, 0.13, light, 12)
	Meshes._limb(head, Vector3(0.08, 2.80, 0.30),
		Vector3(0.16, 2.87, 0.305), 0.019, 0.016, iron, 6)
	Meshes._limb(head, Vector3(-0.23, 2.71, -0.19),
		Vector3(-0.34, 3.10, -0.23), 0.125, 0.10, gate, 8)
	Meshes._limb(head, Vector3(-0.34, 3.10, -0.23),
		Vector3(-0.17, 3.11, -0.22), 0.105, 0.10, bronze, 8)
	Meshes._box(head, Vector3(-0.17, 3.10, -0.21),
		Vector3(0.10, 0.075, 0.15), dark)
	Meshes._box(head, Vector3(-0.17, 3.02, -0.12),
		Vector3(0.08, 0.07, 0.045), light)
	Meshes._box(head, Vector3(0.25, 3.06, -0.08),
		Vector3(0.15, 0.15, 0.32), slate)

	# Left: a suspended gate leaf used for warding and sweeping strikes.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.62, 2.35, -0.02))
	left.scale.x = 0.80
	Meshes._torus(left, Vector3(0, 0, 0.02), 0.12, 0.19, bronze, 10)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.26, -0.30, 0.05),
		0.18, 0.13, iron, 8)
	Meshes._limb(left, Vector3(0.26, -0.30, 0.05),
		Vector3(0.31, -0.61, 0.18), 0.12, 0.11, bronze, 7)
	Meshes._box(left, Vector3(0.33, -0.59, 0.32),
		Vector3(0.31, 0.78, 0.17), gate, Vector3(0, 0, -0.08))
	for x in [0.24, 0.42]:
		Meshes._box(left, Vector3(x, -0.59, 0.432),
			Vector3(0.037, 0.67, 0.043), bronze)
	Meshes._box(left, Vector3(0.33, -0.95, 0.43),
		Vector3(0.37, 0.08, 0.07), iron)
	Meshes._box(left, Vector3(0.33, -0.20, 0.43),
		Vector3(0.35, 0.08, 0.07), iron)
	Meshes._box(left, Vector3(0.33, -0.58, 0.465),
		Vector3(0.09, 0.24, 0.027), light)

	# Right: a piston and circular ram, deliberately unlike the gate leaf.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.62, 2.30, -0.07))
	right.scale.x = 0.80
	Meshes._torus(right, Vector3.ZERO, 0.14, 0.20, bronze, 10)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.22, -0.32, 0.07),
		0.18, 0.14, iron, 8)
	Meshes._limb(right, Vector3(-0.22, -0.32, 0.07),
		Vector3(-0.25, -0.70, 0.30), 0.135, 0.12, gate, 8)
	Meshes._limb(right, Vector3(-0.25, -0.68, 0.30),
		Vector3(-0.25, -0.86, 0.47), 0.083, 0.085, edge, 8)
	Meshes._profile(right, Vector3(-0.25, 0, 0.49), [
		Vector3(0.21, -0.99, 0.21), Vector3(0.26, -0.81, 0.24),
		Vector3(0.20, -0.68, 0.19), Vector3(0.09, -0.63, 0.10)
	], 8, bronze, PI / 8)
	Meshes._torus(right, Vector3(-0.25, -0.83, 0.715),
		0.13, 0.19, iron, 12)
	Meshes._box(right, Vector3(-0.25, -0.83, 0.731),
		Vector3(0.17, 0.09, 0.05), dark)
	Meshes._box(right, Vector3(-0.25, -0.83, 0.765),
		Vector3(0.11, 0.035, 0.022), light)
	return root
