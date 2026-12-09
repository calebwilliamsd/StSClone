extends RefCounted

# Original procedural Kilnward elite. +Z faces the camera and the shoulders
# turn with the stage's pose system. Each Mantle layer is a removable group of
# cooling slag plates, stacked from the hips (layer 0) to the shoulders (layer 2).
const Meshes = preload("res://scripts/stage_models.gd")

static func slagwright() -> Node3D:
	var root := Meshes._rig("Slagwright")
	var body: Node3D = root.get_node("Body")
	var soot := Meshes._weathered("#3e3438", "#1f1a22", 0.86, 0.12, 7.4)
	var iron := Meshes._weathered("#4a4450", "#262330", 0.74, 0.46, 9.6)
	var copper := Meshes._weathered("#b8774e", "#5a3a34", 0.52, 0.55, 10.8)
	var leather := Meshes._weathered("#5b3b31", "#2d1f22", 0.92, 0.03, 12.4)
	var clay := Meshes._weathered("#8a7b72", "#4b3f3f", 0.83, 0.05, 8.1)
	var molten := Meshes._material("#ff8a3c", 0.32, 0.0, 1.35)
	var glow := Meshes._material("#ffd08a", 0.25, 0.0, 1.9)
	var crust := Meshes._weathered("#5d534f", "#2a2224", 0.88, 0.04, 14.0)

	# Short, wide-set legs under a heavy apron keep the silhouette low and hunched.
	for side in [-1, 1]:
		var ankle := Vector3(side * 0.39, 0.16, -side * 0.04)
		var knee := Vector3(side * 0.43, 0.56, 0.10)
		Meshes._limb(body, Vector3(side * 0.24, 1.02, -0.06), knee, 0.23, 0.17, soot, 8)
		Meshes._limb(body, knee, ankle, 0.18, 0.15, iron, 7)
		Meshes._profile(body, Vector3(ankle.x, 0, ankle.z + 0.10), [
			Vector3(0.25, 0, 0.33), Vector3(0.27, 0.10, 0.35), Vector3(0.19, 0.26, 0.21)
		], 8, iron, PI / 8.0)
		Meshes._box(body, knee + Vector3(0, 0.04, 0.17), Vector3(0.25, 0.27, 0.10), copper,
			Vector3(-0.16, side * 0.12, -side * 0.15))
	# A barrel torso leaning forward over the ladle hand.
	Meshes._profile(body, Vector3(0, 0, -0.05), [
		Vector3(0.42, 0.88, 0.31), Vector3(0.58, 1.22, 0.42),
		Vector3(0.70, 1.66, 0.47), Vector3(0.66, 2.02, 0.43),
		Vector3(0.40, 2.24, 0.30)
	], 9, soot, PI / 9.0)
	Meshes._plaque(body, Vector3(0.0, 1.06, 0.33), PackedVector2Array([
		Vector2(-0.46, 0.34), Vector2(0.44, 0.36), Vector2(0.40, -0.40),
		Vector2(0.12, -0.58), Vector2(-0.18, -0.55), Vector2(-0.42, -0.36)
	]), 0.06, leather)
	# A furnace grille in the chest shows the heat feeding the Mantle.
	Meshes._plaque(body, Vector3(0.02, 1.70, 0.40), PackedVector2Array([
		Vector2(-0.30, 0.20), Vector2(0.30, 0.20), Vector2(0.24, -0.20), Vector2(-0.24, -0.20)
	]), 0.06, iron)
	for slot in range(4):
		Meshes._box(body, Vector3(-0.18 + slot * 0.12, 1.70, 0.465), Vector3(0.05, 0.30, 0.03), molten)
	Meshes._torus(body, Vector3(0.02, 1.70, 0.47), 0.36, 0.41, copper, 8)

	# A cowled head with a single slit of furnace light.
	var head := Meshes._head(body, 2.30)
	Meshes._profile(head, Vector3(0, 0, 0.05), [
		Vector3(0.20, 2.18, 0.20), Vector3(0.29, 2.38, 0.28),
		Vector3(0.27, 2.62, 0.26), Vector3(0.12, 2.78, 0.14)
	], 8, leather, PI / 8.0)
	Meshes._box(head, Vector3(0, 2.47, 0.31), Vector3(0.30, 0.05, 0.05), glow)
	Meshes._plaque(head, Vector3(0, 2.33, 0.27), PackedVector2Array([
		Vector2(-0.20, 0.08), Vector2(0.20, 0.08), Vector2(0.11, -0.16), Vector2(-0.11, -0.16)
	]), 0.06, copper)

	# Left arm: long tongs for handling plates.
	var tongs := Meshes._arm(body, "LeftArm", Vector3(0.60, 1.98, 0.02))
	Meshes._limb(tongs, Vector3.ZERO, Vector3(0.14, -0.42, 0.12), 0.20, 0.15, iron, 8)
	Meshes._limb(tongs, Vector3(0.14, -0.42, 0.12), Vector3(0.18, -0.78, 0.30), 0.15, 0.12, leather, 7)
	for jaw in [-1, 1]:
		Meshes._limb(tongs, Vector3(0.18, -0.78, 0.30), Vector3(0.19 + jaw * 0.07, -1.32, 0.46),
			0.03, 0.022, copper, 5)
	# Right arm: a long-handled crucible ladle that delivers Slag Cast.
	var ladle := Meshes._arm(body, "RightArm", Vector3(-0.62, 2.00, 0.04))
	Meshes._limb(ladle, Vector3.ZERO, Vector3(-0.18, -0.44, 0.14), 0.22, 0.17, iron, 8)
	Meshes._limb(ladle, Vector3(-0.18, -0.44, 0.14), Vector3(-0.22, -0.74, 0.38), 0.17, 0.13, leather, 7)
	Meshes._limb(ladle, Vector3(-0.22, -0.74, 0.38), Vector3(-0.34, -0.98, 1.02), 0.04, 0.035, copper, 6)
	Meshes._profile(ladle, Vector3(-0.36, -1.18, 1.10), [
		Vector3(0.10, 0.0, 0.10), Vector3(0.22, 0.10, 0.22), Vector3(0.26, 0.25, 0.26)
	], 9, clay, PI / 9.0)
	Meshes._limb(ladle, Vector3(-0.36, -0.93, 1.10), Vector3(-0.36, -0.91, 1.10), 0.22, 0.22, molten, 9)
	var mouth := Marker3D.new()
	mouth.name = "LadleMouth"
	mouth.position = Vector3(-0.36, -0.90, 1.10)
	ladle.add_child(mouth)

	# Three Mantle layers wrap the torso; each glows through its cracks.
	var mantle := Meshes._arm(body, "Mantle", Vector3.ZERO)
	var rows := [1.20, 1.58, 1.96]
	for layer in range(rows.size()):
		var group := Meshes._arm(mantle, "Layer%d" % layer, Vector3(0, rows[layer], 0))
		var radius_x: float = 0.62 + (0.07 if layer == 1 else 0.0)
		var radius_z: float = 0.43 + (0.05 if layer == 1 else 0.0)
		for plate in range(5):
			var angle := -2.2 + plate * 1.1 + layer * 0.22
			var at := Vector3(radius_x * sin(angle), 0, radius_z * cos(angle))
			var turn := Vector3(0.12, angle, (plate - 2) * 0.09)
			Meshes._box(group, at, Vector3(0.40, 0.27, 0.09), crust, turn)
			Meshes._box(group, at + Vector3(0, 0, 0.01).rotated(Vector3.UP, angle) * 4.0,
				Vector3(0.30, 0.07, 0.03), molten, turn)
	return root
