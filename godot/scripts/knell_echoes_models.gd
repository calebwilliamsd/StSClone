extends RefCounted

# Mute Belfry ringers for Knell Echoes. +Z is the front of each original rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A broad bell-ringer in a slate robe. Its torso is a hanging bronze bell, a
# coil of rope crosses its shoulder, and its right hand swings a rope weight.
static func toller() -> Node3D:
	var root := Meshes._rig("RopeToller")
	var body: Node3D = root.get_node("Body")
	var slate := Meshes._weathered("#4a4f63", "#272a38", 0.86, 0.06, 11.8)
	var robe := Meshes._weathered("#5b4a6a", "#2c2438", 0.92, 0.02, 12.6)
	var bronze := Meshes._weathered("#c99a62", "#6f5547", 0.44, 0.62, 9.4)
	var rope := Meshes._weathered("#b49a72", "#6b5a45", 0.95, 0.0, 15.0)
	var iron := Meshes._material("#2d2c38", 0.72, 0.38)
	var glow := Meshes._material("#d8c4ff", 0.32, 0.02, 0.85)

	# Heavy boots under a hem that flares like a bell lip.
	for side in [-1, 1]:
		var ankle := Vector3(side * 0.30, 0.12, 0.02)
		Meshes._limb(body, Vector3(side * 0.22, 0.72, -0.02), ankle, 0.17, 0.14, slate, 7)
		Meshes._profile(body, ankle - Vector3(0, 0.12, -0.08), [
			Vector3(0.20, 0.01, 0.27), Vector3(0.22, 0.10, 0.30), Vector3(0.18, 0.21, 0.17)
		], 8, iron, PI / 8.0)
	Meshes._profile(body, Vector3(0, 0, -0.04), [
		Vector3(0.62, 0.42, 0.50), Vector3(0.55, 0.62, 0.45), Vector3(0.47, 0.86, 0.39)
	], 10, robe, PI / 10.0)
	# The bell torso: a waisted bronze shell with a sound bow and two bands.
	Meshes._profile(body, Vector3(0, 0, -0.04), [
		Vector3(0.58, 0.84, 0.48), Vector3(0.60, 0.96, 0.50), Vector3(0.50, 1.20, 0.42),
		Vector3(0.44, 1.52, 0.37), Vector3(0.46, 1.76, 0.38), Vector3(0.30, 1.94, 0.26)
	], 12, bronze, PI / 12.0)
	Meshes._torus(body, Vector3(0, 0.98, -0.04), 0.56, 0.63, iron, 14)
	Meshes._torus(body, Vector3(0, 1.62, -0.04), 0.41, 0.47, iron, 14)
	# A faint crack of trapped sound on the bell's face.
	for step in range(4):
		var at := Vector3(0.10 - step * 0.05, 1.50 - step * 0.13, 0.43 - step * 0.015)
		Meshes._box(body, at, Vector3(0.032, 0.15, 0.03), glow, Vector3(0, 0, 0.35 - (step % 2) * 0.7))
	# Rope coil slung from right shoulder to left hip.
	for turn in range(3):
		var offset := Vector3(0, -turn * 0.06, turn * 0.03)
		Meshes._limb(body, Vector3(-0.44, 1.86, 0.20) + offset, Vector3(0.40, 1.02, 0.46) + offset,
			0.045, 0.045, rope, 6)
	Meshes._limb(body, Vector3(0.40, 1.02, 0.46), Vector3(0.48, 0.70, 0.38), 0.04, 0.03, rope, 6)

	var head := Meshes._head(body, 1.95)
	# A hooded yoke with a narrow lit slit, like a belfry louver.
	Meshes._profile(head, Vector3(0, 0, -0.02), [
		Vector3(0.22, 1.90, 0.20), Vector3(0.28, 2.08, 0.25), Vector3(0.26, 2.30, 0.23),
		Vector3(0.15, 2.48, 0.14), Vector3(0.03, 2.58, 0.03)
	], 9, robe, PI / 9.0)
	for row in range(3):
		Meshes._box(head, Vector3(0, 2.26 - row * 0.07, 0.235), Vector3(0.28, 0.026, 0.05), iron,
			Vector3(0.28, 0, 0))
	Meshes._box(head, Vector3(0, 2.16, 0.215), Vector3(0.24, 0.022, 0.03), glow)

	var left := Meshes._arm(body, "LeftArm", Vector3(0.56, 1.70, -0.02))
	var elbow := Vector3(0.16, -0.36, 0.06)
	var hand := Vector3(0.20, -0.70, 0.22)
	Meshes._limb(left, Vector3.ZERO, elbow, 0.19, 0.14, robe, 8)
	Meshes._limb(left, elbow, hand, 0.15, 0.12, slate, 7)
	Meshes._box(left, hand, Vector3(0.20, 0.22, 0.20), iron)
	Meshes._profile(left, Vector3(0, 0, 0), [
		Vector3(0.22, 0.04, 0.20), Vector3(0.25, 0.12, 0.22), Vector3(0.14, 0.22, 0.12)
	], 8, bronze, PI / 8.0)

	var right := Meshes._arm(body, "RightArm", Vector3(-0.56, 1.70, -0.02))
	elbow = Vector3(-0.18, -0.34, 0.12)
	hand = Vector3(-0.22, -0.66, 0.36)
	Meshes._limb(right, Vector3.ZERO, elbow, 0.19, 0.14, robe, 8)
	Meshes._limb(right, elbow, hand, 0.15, 0.12, slate, 7)
	Meshes._box(right, hand, Vector3(0.21, 0.22, 0.21), iron)
	# The bellrope drops from the fist to a bronze weight shaped like a small bell.
	var weight := hand + Vector3(-0.06, -0.62, 0.20)
	Meshes._limb(right, hand + Vector3(0, -0.08, 0.03), weight + Vector3(0, 0.12, 0), 0.034, 0.03, rope, 6)
	Meshes._profile(right, weight - Vector3(0, 0.18, 0), [
		Vector3(0.20, 0.0, 0.18), Vector3(0.17, 0.08, 0.15), Vector3(0.13, 0.20, 0.11),
		Vector3(0.06, 0.28, 0.05)
	], 10, bronze, PI / 10.0)
	_marker(right, "Weight", weight - Vector3(0, 0.12, 0))
	return root

# A floating veiled shade of pale lilac glass with a ring resonator in its chest.
static func shade() -> Node3D:
	var root := Meshes._rig("EchoShade")
	var body: Node3D = root.get_node("Body")
	var veil := _translucent("#b9a6e8", 0.55, 0.30)
	var deep := _translucent("#6c5ca8", 0.72, 0.16)
	var silver := Meshes._weathered("#d7d8e4", "#7c7f96", 0.36, 0.72, 8.6)
	var glow := Meshes._material("#e8dcff", 0.25, 0.02, 1.15)

	# A tapering veil that ends in tatters above the floor.
	Meshes._profile(body, Vector3(0, 0, 0), [
		Vector3(0.05, 0.36, 0.05), Vector3(0.30, 0.52, 0.26), Vector3(0.40, 0.90, 0.33),
		Vector3(0.36, 1.36, 0.30), Vector3(0.26, 1.72, 0.22)
	], 11, veil, PI / 11.0)
	for tatter in range(7):
		var angle := float(tatter) * TAU / 7.0 + 0.2
		var top := Vector3(sin(angle) * 0.30, 0.58, cos(angle) * 0.26)
		Meshes._limb(body, top, top * Vector3(1.1, 0, 1.1) + Vector3(0, 0.18 + (tatter % 3) * 0.06, 0),
			0.06, 0.012, deep, 5)
	# Chest resonator: two silver rings around a lit core; the rings turn on Echo.
	var resonator := Meshes._arm(body, "Resonator", Vector3(0, 1.22, 0.30))
	var outer := Meshes._arm(resonator, "Outer", Vector3.ZERO)
	outer.rotation.x = PI / 2.0
	Meshes._torus(outer, Vector3.ZERO, 0.20, 0.235, silver, 16)
	var inner := Meshes._arm(resonator, "Inner", Vector3.ZERO)
	inner.rotation.z = PI / 2.0
	Meshes._torus(inner, Vector3.ZERO, 0.13, 0.155, silver, 14)
	Meshes._limb(resonator, Vector3(0, 0, -0.06), Vector3(0, 0, 0.06), 0.075, 0.075, glow, 10)
	_marker(resonator, "Core", Vector3.ZERO)

	var head := Meshes._head(body, 1.80)
	Meshes._profile(head, Vector3(0, 0, -0.03), [
		Vector3(0.18, 1.70, 0.17), Vector3(0.24, 1.90, 0.22), Vector3(0.21, 2.10, 0.20),
		Vector3(0.10, 2.28, 0.09)
	], 10, veil, PI / 10.0)
	# A silver mask with a closed mouth and two pale eyes.
	Meshes._plaque(head, Vector3(0, 1.97, 0.19), PackedVector2Array([
		Vector2(-0.14, 0.12), Vector2(0.14, 0.12), Vector2(0.12, -0.08),
		Vector2(0.0, -0.18), Vector2(-0.12, -0.08)
	]), 0.04, silver)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.055, 1.99, 0.215), Vector3(0.05, 0.018, 0.02), glow)
	Meshes._box(head, Vector3(0, 1.88, 0.215), Vector3(0.08, 0.008, 0.02), deep)

	for side in [-1, 1]:
		var arm_name := "LeftArm" if side == 1 else "RightArm"
		var arm := Meshes._arm(body, arm_name, Vector3(side * 0.30, 1.62, 0.0))
		var elbow := Vector3(side * 0.20, -0.30, 0.10)
		var hand := Vector3(side * 0.24, -0.58, 0.28)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.08, 0.06, veil, 7)
		Meshes._limb(arm, elbow, hand, 0.06, 0.035, veil, 7)
		for finger in [-1, 0, 1]:
			Meshes._limb(arm, hand, hand + Vector3(finger * 0.04, -0.13, 0.08), 0.018, 0.006, silver, 4)
	return root

static func _translucent(tint: String, roughness: float, alpha: float) -> StandardMaterial3D:
	var material := Meshes._material(tint, roughness, 0.05, 0.35)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 1.0 - alpha
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

static func _marker(parent: Node3D, marker_name: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	parent.add_child(marker)
	marker.position = at
