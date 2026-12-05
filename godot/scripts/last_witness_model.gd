extends RefCounted

# The Last Witness: a floating sepulchral magistrate built around a real
# balance beam. +Z faces the player and y=0 is the stage floor.
const Meshes = preload("res://scripts/stage_models.gd")

static func last_witness() -> Node3D:
	var root: Node3D = Meshes._rig("LastWitness")
	var body: Node3D = root.get_node("Body")
	var jade := Meshes._weathered("#365861", "#223a48", 0.83, 0.12, 9.6)
	var deep := Meshes._weathered("#243d49", "#1d303d", 0.91, 0.08, 8.3)
	var blue := Meshes._material("#567b83", 0.77, 0.04)
	var bone := Meshes._weathered("#d4cbb8", "#8f9c98", 0.64, 0.05, 10.2)
	var ivory := Meshes._material("#eee4cb", 0.53, 0.03)
	var bronze := Meshes._weathered("#a38c6f", "#596d6d", 0.56, 0.51, 11.0)
	var edge := Meshes._material("#d1b58a", 0.44, 0.58)
	var void_glass := Meshes._material("#14272f", 0.38, 0.24)
	var attack := Meshes._material("#f6bf85", 0.34, 0.03, 0.96)
	var skill := Meshes._material("#9be5d6", 0.34, 0.03, 0.96)

	# A faceted altar narrows to a pointed suspended heel. The offset front
	# stone panels keep this solid tribunal distinct from the Crown's shroud
	# and the Harp's open bow.
	Meshes._profile(body, Vector3(0, 0, -0.11), [
		Vector3(0.055, 0.23, 0.06), Vector3(0.17, 0.43, 0.16),
		Vector3(0.29, 0.82, 0.22), Vector3(0.37, 1.35, 0.27),
		Vector3(0.41, 1.95, 0.31), Vector3(0.46, 2.40, 0.31),
		Vector3(0.31, 2.62, 0.22)
	], 8, jade, PI / 8)
	Meshes._profile(body, Vector3(0, 0, -0.15), [
		Vector3(0.24, 0.64, 0.18), Vector3(0.31, 0.74, 0.23),
		Vector3(0.27, 0.79, 0.20)
	], 8, bronze, PI / 8)
	for side in [-1, 1]:
		Meshes._plaque(body, Vector3(side * 0.18, 1.43, 0.234), PackedVector2Array([
			Vector2(-0.17, 0.76), Vector2(0.12, 0.75),
			Vector2(0.18, 0.28), Vector2(0.12, -0.57),
			Vector2(side * 0.035, -0.79), Vector2(-0.15, -0.52)
		]), 0.048, deep)
		Meshes._limb(body, Vector3(side * 0.35, 2.14, 0.259),
			Vector3(side * 0.22, 0.81, 0.228), 0.022, 0.016, bronze, 6)
	Meshes._plaque(body, Vector3(0, 1.53, 0.291), PackedVector2Array([
		Vector2(-0.18, 0.40), Vector2(0, 0.55), Vector2(0.18, 0.40),
		Vector2(0.16, -0.42), Vector2(0, -0.67), Vector2(-0.16, -0.42)
	]), 0.045, blue)
	Meshes._box(body, Vector3(0, 1.96, 0.358),
		Vector3(0.24, 0.063, 0.032), ivory)
	Meshes._box(body, Vector3(0, 1.12, 0.345),
		Vector3(0.30, 0.060, 0.035), bronze)

	# Five pale tally strokes make the judicial theme readable without text.
	# A diagonal sixth stroke closes the count across the central tablet.
	for index in range(5):
		var x: float = (float(index) - 2.0) * 0.063
		Meshes._limb(body, Vector3(x, 1.73, 0.349),
			Vector3(x, 1.40, 0.356), 0.012, 0.012, ivory, 5)
	Meshes._limb(body, Vector3(-0.16, 1.45, 0.367),
		Vector3(0.16, 1.74, 0.368), 0.013, 0.013, edge, 5)
	Meshes._box(body, Vector3(0, 0.61, 0.129),
		Vector3(0.20, 0.16, 0.16), bone,
		Vector3(0, 0, PI / 4))
	Meshes._box(body, Vector3(0, 0.61, 0.224),
		Vector3(0.073, 0.074, 0.024), attack,
		Vector3(0, 0, PI / 4))

	# A rigid center beam rests on an ivory fulcrum. Each outer half belongs
	# to an arm pivot, so stage attack/defend poses tip its hanging pan.
	Meshes._profile(body, Vector3(0, 0, -0.075), [
		Vector3(0.16, 2.40, 0.15), Vector3(0.22, 2.55, 0.19),
		Vector3(0.08, 2.71, 0.09)
	], 7, bone, PI / 7)
	Meshes._limb(body, Vector3(-0.51, 2.62, 0.014),
		Vector3(0.51, 2.62, 0.014), 0.062, 0.062, bone, 8)
	Meshes._box(body, Vector3(0, 2.62, 0.096),
		Vector3(0.16, 0.16, 0.06), bronze,
		Vector3(0, 0, PI / 4))
	Meshes._box(body, Vector3(0, 2.62, 0.139),
		Vector3(0.064, 0.064, 0.027), ivory,
		Vector3(0, 0, PI / 4))

	# The hood is a chisel-cut, slit-faced slab rather than a floating crown.
	# Its tilted cap and small verdict finial finish the 3.2 metre silhouette.
	var head: Node3D = Meshes._head(body, 2.74)
	Meshes._profile(head, Vector3(0, 0, -0.09), [
		Vector3(0.25, 2.57, 0.20), Vector3(0.34, 2.74, 0.27),
		Vector3(0.31, 2.99, 0.25), Vector3(0.16, 3.13, 0.15),
		Vector3(0.045, 3.17, 0.055)
	], 8, deep, PI / 8)
	Meshes._plaque(head, Vector3(0, 2.83, 0.179), PackedVector2Array([
		Vector2(-0.23, 0.10), Vector2(0.23, 0.10),
		Vector2(0.19, -0.14), Vector2(0, -0.27), Vector2(-0.19, -0.14)
	]), 0.057, bone)
	Meshes._box(head, Vector3(0, 2.85, 0.244),
		Vector3(0.35, 0.053, 0.024), void_glass)
	Meshes._box(head, Vector3(0, 2.85, 0.264),
		Vector3(0.25, 0.019, 0.015), skill)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.23, 2.94, 0.071),
			Vector3(0.12, 0.26, 0.21), jade,
			Vector3(0, 0, side * 0.18))
		Meshes._limb(head, Vector3(side * 0.24, 3.00, 0.194),
			Vector3(side * 0.15, 3.13, 0.138), 0.021, 0.013, bronze, 6)
	Meshes._box(head, Vector3(0, 3.13, 0.034),
		Vector3(0.12, 0.075, 0.20), bone,
		Vector3(0, 0, PI / 4))

	# Left pan weighs warm Attack evidence; right pan weighs cool Skill evidence.
	# Both pivots expose an Evidence child near the bowl for separate lamps.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.48, 2.62, 0.014))
	_make_pan(left, 1.0, bone, bronze, edge, jade, attack)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.48, 2.62, 0.014))
	_make_pan(right, -1.0, bone, bronze, edge, jade, skill)
	return root


static func _make_pan(arm: Node3D, side: float, bone: Material, bronze: Material,
		edge: Material, jade: Material, evidence_light: Material) -> void:
	# A short beam arm, paired chains, and a hollow-looking dark basin.
	Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.45, -0.035, 0.0),
		0.067, 0.047, bone, 8)
	Meshes._box(arm, Vector3(side * 0.44, -0.035, 0.015),
		Vector3(0.13, 0.11, 0.13), bronze)
	Meshes._box(arm, Vector3(side * 0.44, -0.035, 0.098),
		Vector3(0.058, 0.054, 0.025), edge,
		Vector3(0, 0, PI / 4))
	var pan_x: float = side * 0.31
	for chain_side in [-1, 1]:
		var rim_x: float = pan_x + chain_side * 0.22
		Meshes._limb(arm, Vector3(side * 0.44, -0.08, 0.005),
			Vector3(rim_x, -0.99, 0.19),
			0.022, 0.015, bronze, 6)
		Meshes._box(arm, Vector3(rim_x, -0.99, 0.19),
			Vector3(0.07, 0.075, 0.07), edge,
			Vector3(0, 0, PI / 4))
	Meshes._limb(arm, Vector3(side * 0.44, -0.08, -0.035),
		Vector3(pan_x, -0.97, -0.12),
		0.019, 0.014, bronze, 6)
	Meshes._profile(arm, Vector3(pan_x, 0, 0.12), [
		Vector3(0.11, -1.31, 0.10), Vector3(0.24, -1.23, 0.23),
		Vector3(0.31, -1.08, 0.29), Vector3(0.32, -0.99, 0.30)
	], 10, bronze, PI / 10)
	Meshes._profile(arm, Vector3(pan_x, 0, 0.134), [
		Vector3(0.24, -0.984, 0.225), Vector3(0.25, -0.966, 0.232)
	], 10, jade, PI / 10)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.275
	lip.outer_radius = 0.335
	lip.rings = 16
	lip.ring_segments = 7
	var lip_mesh := Meshes._mesh(arm, lip, bone)
	lip_mesh.position = Vector3(pan_x, -0.985, 0.12)
	for x_offset in [-0.23, 0.23]:
		Meshes._box(arm, Vector3(pan_x + x_offset, -1.12, 0.39),
			Vector3(0.064, 0.13, 0.032), edge)

	var evidence := Node3D.new()
	evidence.name = "Evidence"
	evidence.position = Vector3(pan_x, -0.97, 0.20)
	arm.add_child(evidence)
	Meshes._box(evidence, Vector3(0, 0.105, 0.17),
		Vector3(0.18, 0.21, 0.048), evidence_light,
		Vector3(0, 0, PI / 4))
	Meshes._box(evidence, Vector3(-0.09, 0.047, 0.20),
		Vector3(0.068, 0.08, 0.034), evidence_light,
		Vector3(0, 0, PI / 6))
	Meshes._box(evidence, Vector3(0.09, 0.058, 0.20),
		Vector3(0.062, 0.11, 0.034), evidence_light,
		Vector3(0, 0, -PI / 7))
