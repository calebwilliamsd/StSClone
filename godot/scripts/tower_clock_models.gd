extends RefCounted

# Tower Clock, a Mute Belfry elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A striding clock tower: a narrow stone shaft on two buttress legs, a pale clock
# face with iron hands, a swinging pendulum behind a grille and a small bell in an
# open lantern on top. Its arms are the iron striking hammers of the clock.
static func clock() -> Node3D:
	var root := Meshes._rig("BelfryClock")
	var body: Node3D = root.get_node("Body")
	var stone := Meshes._weathered("#6b6862", "#2a2824", 0.85, 0.0, 9.0)
	var trim := Meshes._weathered("#3c3a44", "#15141a", 0.7, 0.2, 12.0)
	var face := Meshes._material("#e8e0c8", 0.5, 0.0, 0.25)
	var iron := Meshes._weathered("#3a3836", "#111010", 0.4, 0.8, 11.0)
	var bronze := Meshes._weathered("#b08a52", "#4e3a1e", 0.35, 0.8, 10.0)
	var glow := Meshes._material("#ffe6a0", 0.2, 0.0, 1.6)
	# Buttress legs.
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.26, 0.42, 0.0), Vector3(0.24, 0.84, 0.42), stone, Vector3(0, 0, side * -0.06))
	# The shaft, with a cornice under the face.
	Meshes._box(body, Vector3(0, 1.40, 0.0), Vector3(0.74, 1.20, 0.60), stone)
	Meshes._box(body, Vector3(0, 2.03, 0.0), Vector3(0.86, 0.08, 0.70), trim)
	# The pendulum grille on the front of the shaft.
	Meshes._box(body, Vector3(0, 1.30, 0.31), Vector3(0.40, 0.80, 0.02), trim)
	var pendulum := Node3D.new()
	pendulum.name = "Pendulum"
	pendulum.position = Vector3(0, 1.66, 0.34)
	body.add_child(pendulum)
	Meshes._limb(pendulum, Vector3.ZERO, Vector3(0, -0.56, 0), 0.012, 0.012, bronze, 4)
	Meshes._torus(pendulum, Vector3(0, -0.60, 0), 0.01, 0.07, bronze, 12)
	# The clock face is the head.
	var head := Meshes._head(body, 2.40)
	Meshes._box(head, Vector3(0, 2.40, 0.0), Vector3(0.80, 0.70, 0.64), stone)
	Meshes._limb(head, Vector3(0, 2.40, 0.32), Vector3(0, 2.40, 0.36), 0.28, 0.28, face, 20)
	Meshes._torus(head, Vector3(0, 2.40, 0.36), 0.27, 0.30, bronze, 20)
	for hour in range(12):
		var angle := hour * TAU / 12.0
		Meshes._box(head, Vector3(sin(angle) * 0.23, 2.40 + cos(angle) * 0.23, 0.37), Vector3(0.02, 0.05, 0.01), iron, Vector3(0, 0, -angle))
	var hands := Node3D.new()
	hands.name = "Hands"
	hands.position = Vector3(0, 2.40, 0.38)
	head.add_child(hands)
	Meshes._box(hands, Vector3(0, 0.09, 0), Vector3(0.025, 0.18, 0.01), iron)
	Meshes._box(hands, Vector3(0.06, 0.0, 0.005), Vector3(0.12, 0.022, 0.01), iron)
	# An open lantern with a small bell on top.
	for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		Meshes._box(head, Vector3(corner.x * 0.30, 2.94, corner.y * 0.24), Vector3(0.06, 0.38, 0.06), trim)
	Meshes._profile(head, Vector3(0, 3.13, 0.0), [
		Vector3(0.40, 0.0, 0.34), Vector3(0.30, 0.10, 0.25), Vector3(0.04, 0.34, 0.04)
	], 4, trim, PI / 4.0)
	Meshes._profile(head, Vector3(0, 2.78, 0.0), [
		Vector3(0.16, 0.0, 0.16), Vector3(0.13, 0.08, 0.13), Vector3(0.08, 0.22, 0.08), Vector3(0.02, 0.26, 0.02)
	], 12, bronze, 0.0)
	Meshes._box(head, Vector3(0, 2.86, 0.0), Vector3(0.05, 0.05, 0.05), glow)
	# Striking hammers for arms.
	for arm_side in [["LeftArm", 1], ["RightArm", -1]]:
		var side: int = arm_side[1]
		var arm := Meshes._arm(body, arm_side[0], Vector3(side * 0.42, 1.90, 0.0))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.12, -0.70, 0.24), 0.05, 0.04, iron, 6)
		Meshes._box(arm, Vector3(side * 0.12, -0.78, 0.26), Vector3(0.24, 0.16, 0.16), iron)
	return root
