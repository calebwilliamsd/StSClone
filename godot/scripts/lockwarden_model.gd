extends RefCounted

# Original procedural Tideworks elite. +Z faces the camera and the shoulders
# turn with the stage's pose system. Each lit seal is a removable mesh group.
const Meshes = preload("res://scripts/stage_models.gd")

static func lockwarden() -> Node3D:
	var root := Meshes._rig("Lockwarden")
	var body: Node3D = root.get_node("Body")
	var stone := Meshes._weathered("#626d73", "#273e49", 0.81, 0.08, 6.7)
	var enamel := Meshes._weathered("#4a7574", "#253e47", 0.76, 0.19, 8.9)
	var iron := Meshes._weathered("#383842", "#202a31", 0.81, 0.43, 9.7)
	var brass := Meshes._weathered("#e6b778", "#725c48", 0.44, 0.51, 10.2)
	var rust := Meshes._weathered("#8b644d", "#3b5253", 0.66, 0.44, 9.8)
	var seal_glass := Meshes._material("#71d3df", 0.29, 0.18, 0.65)
	var seal_light := Meshes._material("#e3f4dd", 0.27, 0.11, 1.3)
	var visor := Meshes._material("#efb56f", 0.29, 0.15, 0.84)

	# Splayed stone boots, a narrow waist and a flared shoulder line.
	for side in [-1, 1]:
		var ankle := Vector3(side * 0.321, 0.18, -side * 0.06)
		var knee := Vector3(side * 0.36, 0.64, 0.04 - side * 0.09)
		Meshes._limb(body, Vector3(side * 0.22, 1.12, -0.09), knee, 0.20, 0.16, iron, 8)
		Meshes._limb(body, knee, ankle, 0.21, 0.14, stone, 6)
		Meshes._profile(body, Vector3(ankle.x, 0, ankle.z + 0.12), [
			Vector3(0.24, 0, 0.34), Vector3(0.25, 0.11, 0.35),
			Vector3(0.18, 0.28, 0.20)
		], 8, stone, PI / 8.0)
		Meshes._box(body, ankle + Vector3(0, -0.04, 0.345), Vector3(0.35, 0.065, 0.095), rust)
		Meshes._box(body, knee + Vector3(0, 0.065, 0.16), Vector3(0.23, 0.29, 0.10),
			enamel, Vector3(-0.13, side * 0.14, -side * 0.17))
		Meshes._limb(body, knee + Vector3(0, -0.065, 0.221), ankle + Vector3(0, 0.13, 0.16),
			0.024, 0.013, brass, 5)
	Meshes._profile(body, Vector3.ZERO, [
		Vector3(0.32, 0.92, 0.25), Vector3(0.39, 1.22, 0.29),
		Vector3(0.43, 1.65, 0.33), Vector3(0.59, 2.15, 0.29),
		Vector3(0.37, 2.30, 0.26)
	], 8, stone, PI / 8.0)
	Meshes._profile(body, Vector3.ZERO, [
		Vector3(0.36, 0.95, 0.26), Vector3(0.40, 1.08, 0.30),
		Vector3(0.39, 1.16, 0.29)
	], 8, rust, PI / 8.0)
	_frame(body, Vector3(0, 1.66, 0.28), enamel, brass, iron)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.47, 2.145, 0.185),
			Vector3(side * 0.40, 1.39, 0.305), 0.054, 0.041, rust, 7)
		Meshes._limb(body, Vector3(side * 0.30, 1.25, 0.04),
			Vector3(side * 0.34, 0.83, 0.34), 0.15, 0.105, enamel, 4)
		Meshes._torus(body, Vector3(side * 0.30, 1.27, 0.33), 0.044, 0.077, brass, 8)

	# A narrow armored visor and the fork of a head-mounted lock key.
	var head := Meshes._head(body, 2.52)
	Meshes._profile(head, Vector3(0, 0, -0.024), [
		Vector3(0.145, 2.26, 0.15), Vector3(0.245, 2.46, 0.19),
		Vector3(0.27, 2.72, 0.21), Vector3(0.17, 2.86, 0.13),
		Vector3(0.12, 2.91, 0.11)
	], 8, iron, PI / 8.0)
	for side in [-1, 1]:
		Meshes._limb(head, Vector3(side * 0.10, 2.73, 0.028),
			Vector3(side * 0.173, 3.025, 0.02), 0.072, 0.032, rust, 5)
		Meshes._box(head, Vector3(side * 0.128, 2.63, 0.185), Vector3(0.175, 0.094, 0.11),
			brass, Vector3(0, side * 0.31, side * 0.22))
		Meshes._box(head, Vector3(side * 0.116, 2.585, 0.222), Vector3(0.139, 0.025, 0.04),
			visor, Vector3(0, side * 0.31, side * 0.22))
	Meshes._plaque(head, Vector3(0, 2.49, 0.176), PackedVector2Array([
		Vector2(-0.15, 0.08), Vector2(0.15, 0.08), Vector2(0.115, -0.043),
		Vector2(0.065, -0.125), Vector2(-0.075, -0.125), Vector2(-0.115, -0.043)
	]), 0.105, enamel)
	Meshes._limb(head, Vector3(0, 2.66, 0.223), Vector3(0, 2.38, 0.235), 0.047, 0.022, brass, 5)

	var guard := Meshes._arm(body, "LeftArm", Vector3(0.51, 2.12, -0.035))
	Meshes._limb(guard, Vector3.ZERO, Vector3(0.15, -0.37, 0.11), 0.22, 0.15, iron, 8)
	Meshes._limb(guard, Vector3(0.15, -0.37, 0.11), Vector3(0.20, -0.62, 0.30), 0.17, 0.13, enamel, 7)
	Meshes._profile(guard, Vector3(0.10, 0, -0.031), [
		Vector3(0.18, -0.16, 0.23), Vector3(0.32, 0.02, 0.27),
		Vector3(0.28, 0.16, 0.21), Vector3(0.18, 0.25, 0.16)
	], 7, enamel, PI / 7.0)
	Meshes._plaque(guard, Vector3(0.23, -0.41, 0.305), PackedVector2Array([
		Vector2(-0.19, 0.21), Vector2(0.18, 0.20), Vector2(0.22, -0.08), Vector2(0.02, -0.34),
		Vector2(-0.17, -0.21)
	]), 0.104, stone)
	Meshes._limb(guard, Vector3(0.29, -0.207, 0.38),
		Vector3(0.27, -0.68, 0.39), 0.035, 0.025, brass, 4)
	_guard_ram(body, stone, enamel, brass, rust, iron)

	var sockets := Meshes._arm(body, "GateSeals", Vector3(0, 0, 0))
	for slot in range(2):
		var holder := Meshes._arm(sockets, "Seal%d" % slot, Vector3((slot * 2 - 1) * 0.216, 1.745, 0.439))
		Meshes._torus(holder, Vector3.ZERO, 0.132, 0.181, brass, 8)
		Meshes._limb(holder, Vector3(0, 0, -0.035), Vector3(0, 0, 0.056), 0.137, 0.129, iron, 8)
		for corner in [-1, 1]:
			Meshes._box(holder, Vector3(corner * 0.112, -0.084, 0.046), Vector3(0.066, 0.067, 0.06),
				rust, Vector3(0, 0, corner * 0.27))
		var lit := Meshes._arm(holder, "Crystal", Vector3(0, 0, 0.052))
		Meshes._limb(lit, Vector3(0, 0, -0.016), Vector3(0, 0, 0.07), 0.129, 0.093, seal_glass, 8)
		Meshes._plaque(lit, Vector3(0, 0, 0.069), PackedVector2Array([
			Vector2(0, 0.112), Vector2(0.052, 0.006), Vector2(0, -0.095), Vector2(-0.052, 0.006)
		]), 0.028, seal_light)
	return root

static func _frame(body: Node3D, at: Vector3, enamel: Material, brass: Material, iron: Material) -> void:
	Meshes._plaque(body, at, PackedVector2Array([
		Vector2(-0.414, 0.42), Vector2(0.414, 0.42), Vector2(0.363, -0.18),
		Vector2(0.208, -0.42), Vector2(-0.20, -0.42), Vector2(-0.363, -0.18)
	]), 0.109, enamel)
	Meshes._plaque(body, at + Vector3(0, 0, 0.104), PackedVector2Array([
		Vector2(-0.357, 0.31), Vector2(0.357, 0.31), Vector2(0.32, -0.14),
		Vector2(0.17, -0.30), Vector2(-0.17, -0.30), Vector2(-0.32, -0.14)
	]), 0.045, iron)
	for side in [-1, 1]:
		Meshes._limb(body, at + Vector3(side * 0.406, 0.383, 0.105),
			at + Vector3(side * 0.327, -0.17, 0.124), 0.028, 0.022, brass, 5)
		Meshes._limb(body, at + Vector3(side * 0.35, 0.351, 0.133),
			at + Vector3(side * 0.106, 0.27, 0.151), 0.044, 0.028, brass, 6)

static func _guard_ram(body: Node3D, stone: Material, enamel: Material, brass: Material,
		rust: Material, iron: Material) -> void:
	var arm := Meshes._arm(body, "RightArm", Vector3(-0.49, 2.13, 0.03))
	var elbow := Vector3(-0.26, -0.35, 0.08)
	var hand := Vector3(-0.27, -0.54, 0.36)
	Meshes._limb(arm, Vector3.ZERO, elbow, 0.226, 0.18, stone, 7)
	Meshes._limb(arm, elbow, hand, 0.19, 0.165, rust, 8)
	Meshes._limb(arm, elbow + Vector3(-0.20, -0.015, 0), elbow + Vector3(-0.113, -0.015, 0),
		0.15, 0.181, brass, 10)
	# An offset portcullis face on a squat independent arm pivot.
	var face := Vector3(-0.36, -0.54, 0.40)
	Meshes._plaque(arm, face, PackedVector2Array([
		Vector2(-0.30, 0.66), Vector2(0.23, 0.66), Vector2(0.29, 0.44),
		Vector2(0.25, -0.53), Vector2(0.09, -0.72), Vector2(-0.21, -0.59),
		Vector2(-0.36, -0.25)
	]), 0.20, iron)
	for rail in range(3):
		var x := (rail - 1) * 0.156
		Meshes._limb(arm, face + Vector3(x - 0.037, 0.58, 0.212),
			face + Vector3(x, -0.38 - rail * 0.06, 0.216), 0.046, 0.047, enamel, 4)
		Meshes._limb(arm, face + Vector3(x, -0.37 - rail * 0.055, 0.212),
			face + Vector3(x + 0.037, -0.68 - rail * 0.035, 0.252), 0.069, 0.003, brass, 5)
	for height in [0.51, 0.095, -0.32]:
		Meshes._box(arm, face + Vector3(-0.017, height, 0.20), Vector3(0.67, 0.102, 0.105),
			rust, Vector3(0, 0, -0.08))
		for side in [-1, 1]:
			var stud := face + Vector3(side * 0.254, height - side * 0.022, 0.273)
			Meshes._limb(arm, stud, stud + Vector3.BACK * 0.036, 0.044, 0.029, brass, 6)
	Meshes._limb(arm, face + Vector3(-0.34, 0.34, 0.127), face + Vector3(-0.30, -0.31, 0.155),
		0.056, 0.067, stone, 6)
