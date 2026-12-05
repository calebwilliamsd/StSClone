extends RefCounted

# The Kiln Matron: a walking, skeletal kiln crowned by a porcelain fan.
# +Z is forward; y=0 is the floor. The three removable front panels live
# under Body/GlazeTiles/Tile1..Tile3 in protection order.
const Meshes = preload("res://scripts/stage_models.gd")

static func kiln_matron() -> Node3D:
	var root: Node3D = Meshes._rig("KilnMatron")
	var body: Node3D = root.get_node("Body")
	var frame := Meshes._weathered("#554e4e", "#302d35", 0.82, 0.20, 10.2)
	var ribs := Meshes._weathered("#7b6b63", "#423943", 0.73, 0.28, 9.7)
	var ivory := Meshes._material("#e5d9c6", 0.36, 0.03)
	var blush := Meshes._material("#d4acaa", 0.38, 0.04)
	var oxblood := Meshes._material("#793f47", 0.43, 0.10)
	var gold := Meshes._material("#d9b776", 0.43, 0.63)
	var gold_dark := Meshes._weathered("#9f7f58", "#735a51", 0.57, 0.51, 11.2)
	var fissure := Meshes._material("#ff9e5e", 0.43, 0.02, 1.20)
	var light := Meshes._material("#ffe2a3", 0.37, 0.01, 0.86)

	# Narrow taloned kiln legs and the open ribs keep the figure light and
	# angular, even with its broad ceremonial crown.
	for side in [-1, 1]:
		var x: float = side * 0.27
		Meshes._limb(body, Vector3(side * 0.18, 0.91, -0.07),
			Vector3(x, 0.43, -0.05), 0.12, 0.085, frame, 7)
		Meshes._limb(body, Vector3(x, 0.44, -0.05),
			Vector3(side * 0.31, 0.13, 0.08), 0.09, 0.075, ribs, 7)
		Meshes._profile(body, Vector3(side * 0.31, 0, 0.11), [
			Vector3(0.15, 0.015, 0.20), Vector3(0.16, 0.08, 0.21),
			Vector3(0.085, 0.19, 0.12)
		], 7, ivory, PI / 7)
		Meshes._box(body, Vector3(side * 0.31, 0.09, 0.292),
			Vector3(0.19, 0.032, 0.029), gold)
	Meshes._profile(body, Vector3(0, 0, -0.07), [
		Vector3(0.20, 0.78, 0.18), Vector3(0.29, 1.11, 0.24),
		Vector3(0.34, 1.54, 0.29), Vector3(0.38, 2.06, 0.29),
		Vector3(0.31, 2.43, 0.25), Vector3(0.16, 2.58, 0.15)
	], 9, frame, PI / 9)
	Meshes._profile(body, Vector3(0, 0, -0.055), [
		Vector3(0.27, 0.82, 0.20), Vector3(0.30, 0.91, 0.22),
		Vector3(0.26, 0.97, 0.18)
	], 9, gold_dark)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.22, 0.86, -0.15),
			Vector3(side * 0.58, 2.35, -0.20), 0.062, 0.075, ribs, 7)
		Meshes._limb(body, Vector3(side * 0.27, 1.16, 0.18),
			Vector3(side * 0.58, 2.35, 0.13), 0.031, 0.047, gold_dark, 6)
		for height in [1.16, 1.64, 2.13]:
			Meshes._limb(body, Vector3(side * 0.28, height, -0.15),
				Vector3(side * (0.40 + height * 0.06), height + 0.10, 0.11),
				0.055, 0.035, ribs, 6)
	Meshes._limb(body, Vector3(-0.56, 2.38, -0.16),
		Vector3(0.56, 2.38, -0.16), 0.056, 0.056, gold_dark, 7)
	Meshes._box(body, Vector3(0, 2.39, 0.17),
		Vector3(0.85, 0.10, 0.12), ivory)
	Meshes._box(body, Vector3(0, 2.40, 0.245),
		Vector3(0.59, 0.025, 0.028), gold)

	# A deep oxblood furnace core remains visible through the exposed frame.
	# Its fissures appear as the porcelain protection tiles are removed.
	Meshes._plaque(body, Vector3(0, 1.69, 0.244), PackedVector2Array([
		Vector2(-0.39, -0.55), Vector2(0.39, -0.55),
		Vector2(0.45, 0.34), Vector2(0.29, 0.67),
		Vector2(-0.29, 0.67), Vector2(-0.45, 0.34)
	]), 0.066, oxblood)
	for seam in [
		[Vector3(-0.36, 1.23, 0.331), Vector3(-0.11, 1.61, 0.334)],
		[Vector3(-0.11, 1.61, 0.334), Vector3(-0.26, 2.21, 0.334)],
		[Vector3(0.02, 1.31, 0.335), Vector3(0.17, 1.79, 0.335)],
		[Vector3(0.17, 1.79, 0.335), Vector3(0.37, 2.12, 0.333)],
		[Vector3(0.35, 1.30, 0.334), Vector3(0.19, 1.70, 0.334)]
	]:
		Meshes._limb(body, seam[0], seam[1], 0.027, 0.019, fissure, 5)
	for y in [1.12, 2.28]:
		Meshes._limb(body, Vector3(-0.48, y, 0.315),
			Vector3(0.48, y, 0.315), 0.037, 0.037, gold_dark, 6)

	# Each removable tile owns every bit of its porcelain and gilding. The
	# caller can set Tile1..Tile3.visible for exactly N active protection plates.
	var glaze_tiles := Node3D.new()
	glaze_tiles.name = "GlazeTiles"
	body.add_child(glaze_tiles)
	var tile_colors: Array[Material] = [ivory, blush, ivory]
	for index in range(3):
		var tile := Node3D.new()
		tile.name = "Tile%d" % (index + 1)
		glaze_tiles.add_child(tile)
		var x: float = float(index - 1) * 0.285
		var rise: float = 0.08 if index == 1 else -0.03
		Meshes._plaque(tile, Vector3(x, 1.72 + rise, 0.348), PackedVector2Array([
			Vector2(-0.125, 0.44), Vector2(0.11, 0.43),
			Vector2(0.15, 0.22), Vector2(0.12, -0.39),
			Vector2(0, -0.49), Vector2(-0.13, -0.36),
			Vector2(-0.15, 0.20)
		]), 0.060, tile_colors[index])
		Meshes._limb(tile, Vector3(x - 0.105, 2.08 + rise, 0.414),
			Vector3(x - 0.105, 1.39 + rise, 0.414),
			0.010, 0.010, gold, 5)
		Meshes._limb(tile, Vector3(x + 0.105, 2.08 + rise, 0.414),
			Vector3(x + 0.105, 1.39 + rise, 0.414),
			0.010, 0.010, gold, 5)
		Meshes._box(tile, Vector3(x, 1.77 + rise, 0.431),
			Vector3(0.065, 0.085, 0.020), gold, Vector3(0, 0, PI / 4))
		Meshes._box(tile, Vector3(x, 1.77 + rise, 0.448),
			Vector3(0.028, 0.037, 0.015), fissure, Vector3(0, 0, PI / 4))

	# The mask is a smooth glaze surrounded by a thin skeletal kiln hood.
	# Its fan of curved spokes, unlike the Cantor's straight organ pipes,
	# gives a wide high crown that closes at a small central finial.
	var head: Node3D = Meshes._head(body, 2.59)
	Meshes._profile(head, Vector3(0, 0, -0.045), [
		Vector3(0.17, 2.40, 0.15), Vector3(0.23, 2.59, 0.21),
		Vector3(0.20, 2.82, 0.19), Vector3(0.10, 2.91, 0.12)
	], 8, frame, PI / 8)
	Meshes._plaque(head, Vector3(0, 2.66, 0.187), PackedVector2Array([
		Vector2(-0.17, 0.18), Vector2(0.17, 0.18),
		Vector2(0.15, -0.16), Vector2(0, -0.28), Vector2(-0.15, -0.16)
	]), 0.046, ivory)
	Meshes._box(head, Vector3(0, 2.68, 0.244),
		Vector3(0.25, 0.045, 0.025), oxblood)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.065, 2.68, 0.264),
			Vector3(0.057, 0.018, 0.018), fissure)
		Meshes._limb(head, Vector3(side * 0.14, 2.79, 0.207),
			Vector3(side * 0.27, 2.62, 0.179),
			0.016, 0.010, gold, 5)
	Meshes._plaque(head, Vector3(0, 2.73, -0.22), PackedVector2Array([
		Vector2(-0.18, -0.17), Vector2(0.18, -0.17),
		Vector2(0.15, 0.30), Vector2(0, 0.44), Vector2(-0.15, 0.30)
	]), 0.036, blush)
	for side in [-1, 1]:
		var x: float = side * 0.48
		Meshes._plaque(head, Vector3(x, 2.73, -0.24), PackedVector2Array([
			Vector2(-0.22, -0.16), Vector2(0.19, -0.16),
			Vector2(side * 0.29, 0.24), Vector2(side * 0.18, 0.42),
			Vector2(-side * 0.13, 0.18)
		]), 0.038, ivory if side == 1 else oxblood)
		Meshes._limb(head, Vector3(side * 0.14, 2.60, -0.26),
			Vector3(side * 0.75, 3.04, -0.25),
			0.035, 0.024, gold_dark, 6)
		Meshes._limb(head, Vector3(side * 0.22, 2.61, -0.27),
			Vector3(side * 0.43, 3.13, -0.25),
			0.025, 0.018, gold, 6)
		Meshes._limb(head, Vector3(side * 0.75, 3.04, -0.25),
			Vector3(side * 0.43, 3.13, -0.25),
			0.018, 0.018, gold, 5)
	Meshes._limb(head, Vector3(0, 2.83, -0.24),
		Vector3(0, 3.16, -0.24), 0.045, 0.018, gold_dark, 6)
	Meshes._box(head, Vector3(0, 3.10, -0.195),
		Vector3(0.085, 0.11, 0.035), light, Vector3(0, 0, PI / 4))

	# Left shoulder: a folding porcelain ward fan on a jointed arm.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.57, 2.30, -0.04))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.25, -0.39, 0.14),
		0.13, 0.085, ribs, 7)
	Meshes._box(left, Vector3(0.25, -0.40, 0.17),
		Vector3(0.18, 0.15, 0.16), gold_dark)
	Meshes._plaque(left, Vector3(0.34, -0.55, 0.30), PackedVector2Array([
		Vector2(-0.25, -0.35), Vector2(0.23, -0.36),
		Vector2(0.30, -0.13), Vector2(0.17, 0.32),
		Vector2(-0.02, 0.50), Vector2(-0.27, 0.20)
	]), 0.065, ivory)
	for from_to in [
		[Vector3(0.08, -0.81, 0.373), Vector3(0.32, -0.08, 0.373)],
		[Vector3(0.33, -0.90, 0.373), Vector3(0.32, -0.08, 0.373)],
		[Vector3(0.57, -0.81, 0.373), Vector3(0.32, -0.08, 0.373)]
	]:
		Meshes._limb(left, from_to[0], from_to[1], 0.012, 0.010, gold, 5)
	Meshes._box(left, Vector3(0.32, -0.56, 0.392),
		Vector3(0.11, 0.13, 0.025), blush)

	# Right shoulder: a long glazing needle, tipped with kiln light.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.58, 2.30, -0.04))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.24, -0.37, 0.12),
		0.13, 0.083, ribs, 7)
	Meshes._box(right, Vector3(-0.24, -0.39, 0.16),
		Vector3(0.18, 0.16, 0.16), oxblood)
	Meshes._limb(right, Vector3(-0.24, -0.38, 0.19),
		Vector3(-0.34, -0.90, 0.31),
		0.045, 0.036, gold_dark, 7)
	Meshes._profile(right, Vector3(-0.34, 0, 0.31), [
		Vector3(0.064, -1.00, 0.066), Vector3(0.13, -0.86, 0.13),
		Vector3(0.08, -0.72, 0.09)
	], 7, ivory, PI / 7)
	Meshes._limb(right, Vector3(-0.34, -1.00, 0.31),
		Vector3(-0.34, -1.24, 0.37),
		0.046, 0.006, fissure, 7)
	Meshes._box(right, Vector3(-0.34, -0.85, 0.431),
		Vector3(0.09, 0.045, 0.030), light)
	return root
