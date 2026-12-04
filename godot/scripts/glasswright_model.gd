extends RefCounted

# Glasswright: an original glass artisan in ceramic kiln armor.
# +Z faces the player; Body, shoulders and Head match the combat stage rig.
const Meshes = preload("res://scripts/stage_models.gd")

static func glasswright() -> Node3D:
	var root: Node3D = Meshes._rig("Glasswright")
	var body: Node3D = root.get_node("Body")
	var porcelain := Meshes._weathered("#eee4ce", "#b7b4aa", 0.74, 0.08, 10.2)
	var ceramic_edge := Meshes._material("#f4e9d8", 0.61, 0.04)
	var wine := Meshes._weathered("#702f48", "#321f35", 0.91, 0.01, 8.8)
	var wine_dark := Meshes._material("#351d32", 0.95)
	var kiln := Meshes._weathered("#444f58", "#252d3b", 0.67, 0.24, 10.0)
	var charcoal := Meshes._material("#212734", 0.84, 0.08)
	var silver := Meshes._weathered("#9aafb3", "#586f79", 0.48, 0.52, 9.3)
	var cyan := Meshes._material("#81f2ed", 0.26, 0.05, 1.42)
	var cyan_soft := Meshes._material("#3da5b0", 0.34, 0.16, 0.44)
	var hot_glass := Meshes._material("#f6b47b", 0.31, 0.09, 0.86)

	# Low, separated work boots and exposed dark knees make the light armor
	# read as a craft suit rather than the Bellkeeper's continuous hood.
	for side in [-1, 1]:
		var x: float = side * 0.23
		Meshes._limb(body, Vector3(x * 0.78, 0.96, -0.02),
			Vector3(x, 0.49, 0.02), 0.14, 0.12, wine_dark, 7)
		Meshes._limb(body, Vector3(x, 0.51, 0.02),
			Vector3(x * 1.07, 0.18, 0.09), 0.12, 0.11, kiln, 7)
		Meshes._profile(body, Vector3(x * 1.07, 0, 0.12), [
			Vector3(0.15, 0.0, 0.20), Vector3(0.18, 0.11, 0.24),
			Vector3(0.11, 0.24, 0.14)
		], 8, charcoal, PI / 8)
		Meshes._box(body, Vector3(x * 1.07, 0.18, 0.29),
			Vector3(0.18, 0.075, 0.045), porcelain)
		Meshes._box(body, Vector3(x, 0.53, 0.15),
			Vector3(0.21, 0.19, 0.12), porcelain, Vector3(-0.10, 0, side * 0.06))

	# A fitted cuirass and kiln collar carry open shoulder plates. The apron
	# falls in two asymmetric panels so it reads distinctly at combat scale.
	Meshes._profile(body, Vector3(0, 0, -0.025), [
		Vector3(0.25, 0.70, 0.20), Vector3(0.31, 0.91, 0.25),
		Vector3(0.35, 1.42, 0.27), Vector3(0.30, 1.69, 0.23),
		Vector3(0.18, 1.78, 0.16)
	], 10, wine_dark)
	Meshes._profile(body, Vector3(0, 0, 0.02), [
		Vector3(0.29, 1.31, 0.24), Vector3(0.34, 1.52, 0.27),
		Vector3(0.24, 1.78, 0.19)
	], 9, porcelain, PI / 9)
	Meshes._plaque(body, Vector3(0, 1.38, 0.284), PackedVector2Array([
		Vector2(-0.24, -0.18), Vector2(-0.25, 0.17),
		Vector2(-0.13, 0.31), Vector2(0.16, 0.30),
		Vector2(0.26, 0.12), Vector2(0.22, -0.20),
		Vector2(0.02, -0.29)
	]), 0.049, ceramic_edge)
	Meshes._profile(body, Vector3(0, 0, 0.026), [
		Vector3(0.33, 1.68, 0.23), Vector3(0.27, 1.80, 0.20),
		Vector3(0.21, 1.88, 0.16)
	], 10, kiln)
	Meshes._torus(body, Vector3(0, 1.00, 0.04), 0.285, 0.34, silver, 10)
	Meshes._plaque(body, Vector3(-0.06, 0.88, 0.286), PackedVector2Array([
		Vector2(-0.22, 0.14), Vector2(0.16, 0.15),
		Vector2(0.30, -0.51), Vector2(0.05, -0.67),
		Vector2(-0.22, -0.46)
	]), 0.055, wine)
	Meshes._plaque(body, Vector3(0.18, 0.85, 0.332), PackedVector2Array([
		Vector2(-0.16, 0.13), Vector2(0.14, 0.13),
		Vector2(0.15, -0.55), Vector2(-0.08, -0.49)
	]), 0.048, wine_dark)
	Meshes._box(body, Vector3(0.02, 1.025, 0.356),
		Vector3(0.20, 0.085, 0.042), silver)
	for stitch in [-1, 0, 1]:
		Meshes._box(body, Vector3(-0.16 + stitch * 0.115, 0.73, 0.354),
			Vector3(0.025, 0.22, 0.018), ceramic_edge)

	# The Crucible is an optional Heat effect anchor. It is a small open
	# ceramic vessel on the left hip, with a cyan inner rim and ember core.
	var crucible := Node3D.new()
	crucible.name = "Crucible"
	body.add_child(crucible)
	crucible.position = Vector3(0.34, 0.90, 0.23)
	Meshes._profile(crucible, Vector3.ZERO, [
		Vector3(0.09, -0.19, 0.09), Vector3(0.16, -0.06, 0.15),
		Vector3(0.19, 0.04, 0.18), Vector3(0.15, 0.08, 0.15)
	], 9, porcelain, PI / 9)
	Meshes._torus(crucible, Vector3(0, 0.085, 0.05), 0.13, 0.19, silver, 10)
	Meshes._box(crucible, Vector3(0, 0.035, 0.18),
		Vector3(0.21, 0.055, 0.035), cyan_soft)
	Meshes._box(crucible, Vector3(0, -0.04, 0.20),
		Vector3(0.11, 0.10, 0.038), hot_glass)

	# A closed ceramic helmet leaves a large luminous faceplate, not eyes in
	# a hood. The Head pivot gives the mask a clear hit and death response.
	var head_geometry: Node3D = Meshes._head(body, 2.02)
	Meshes._profile(head_geometry, Vector3(0, 0, 0.015), [
		Vector3(0.16, 1.75, 0.16), Vector3(0.25, 1.86, 0.22),
		Vector3(0.27, 2.13, 0.23), Vector3(0.20, 2.29, 0.19),
		Vector3(0.08, 2.35, 0.09)
	], 9, porcelain, PI / 9)
	Meshes._plaque(head_geometry, Vector3(0, 2.06, 0.236), PackedVector2Array([
		Vector2(-0.208, -0.17), Vector2(-0.21, 0.11),
		Vector2(-0.095, 0.22), Vector2(0.123, 0.21),
		Vector2(0.213, 0.08), Vector2(0.19, -0.17),
		Vector2(0.04, -0.24)
	]), 0.074, kiln)
	Meshes._plaque(head_geometry, Vector3(0, 2.06, 0.309), PackedVector2Array([
		Vector2(-0.171, -0.13), Vector2(-0.17, 0.095),
		Vector2(-0.078, 0.17), Vector2(0.104, 0.16),
		Vector2(0.17, 0.063), Vector2(0.153, -0.13),
		Vector2(0.025, -0.18)
	]), 0.025, cyan)
	Meshes._box(head_geometry, Vector3(0, 1.91, 0.341),
		Vector3(0.23, 0.033, 0.029), ceramic_edge)
	for side in [-1, 1]:
		Meshes._limb(head_geometry, Vector3(side * 0.22, 2.07, 0.26),
			Vector3(side * 0.22, 1.90, 0.25), 0.032, 0.031, silver, 5)
		Meshes._profile(head_geometry, Vector3(side * 0.27, 0, -0.08), [
			Vector3(0.08, 2.17, 0.09), Vector3(0.10, 2.32, 0.10),
			Vector3(0.04, 2.45, 0.05)
		], 6, porcelain, PI / 6)

	var left := Meshes._arm(body, "LeftArm", Vector3(0.40, 1.61, -0.04))
	Meshes._profile(left, Vector3(0.08, 0, 0), [
		Vector3(0.14, -0.18, 0.13), Vector3(0.21, -0.015, 0.18),
		Vector3(0.14, 0.13, 0.13)
	], 8, porcelain, PI / 8)
	Meshes._limb(left, Vector3.ZERO, Vector3(0.14, -0.33, 0.06),
		0.14, 0.10, wine_dark, 7)
	Meshes._limb(left, Vector3(0.14, -0.33, 0.06),
		Vector3(0.10, -0.50, 0.25), 0.11, 0.09, kiln, 7)
	Meshes._box(left, Vector3(0.10, -0.51, 0.31),
		Vector3(0.18, 0.18, 0.15), porcelain)
	Meshes._box(left, Vector3(0.10, -0.50, 0.409),
		Vector3(0.10, 0.035, 0.025), cyan_soft)

	# The right arm carries a forked tong around a small molten glass gather.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.40, 1.64, 0.01))
	Meshes._profile(right, Vector3(-0.06, 0, 0), [
		Vector3(0.14, -0.17, 0.13), Vector3(0.21, -0.02, 0.19),
		Vector3(0.14, 0.13, 0.13)
	], 8, porcelain, PI / 8)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.16, -0.31, 0.04),
		0.14, 0.10, wine_dark, 7)
	Meshes._limb(right, Vector3(-0.16, -0.31, 0.04),
		Vector3(-0.20, -0.47, 0.24), 0.10, 0.085, kiln, 7)
	Meshes._box(right, Vector3(-0.20, -0.47, 0.29),
		Vector3(0.16, 0.15, 0.13), charcoal)
	Meshes._limb(right, Vector3(-0.20, -0.49, 0.31),
		Vector3(-0.44, 0.16, 0.37), 0.045, 0.037, silver, 7)
	for side in [-1, 1]:
		Meshes._limb(right, Vector3(-0.44, 0.12, 0.37),
			Vector3(-0.47 + side * 0.13, 0.45, 0.38),
			0.040, 0.026, silver, 6)
		Meshes._limb(right, Vector3(-0.47 + side * 0.13, 0.45, 0.38),
			Vector3(-0.46 + side * 0.055, 0.58, 0.42),
			0.027, 0.018, kiln, 6)
	Meshes._profile(right, Vector3(-0.46, 0, 0.42), [
		Vector3(0.045, 0.27, 0.045), Vector3(0.10, 0.38, 0.09),
		Vector3(0.08, 0.51, 0.08), Vector3(0.025, 0.61, 0.025)
	], 7, hot_glass, PI / 7)
	return root
