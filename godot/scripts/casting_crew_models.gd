extends RefCounted

# Kilnward furnace tenders. +Z is the front of each original rig.
const Meshes = preload("res://scripts/stage_models.gd")

static func driver() -> Node3D:
	var root := Meshes._rig("SlagDriver")
	var body: Node3D = root.get_node("Body")
	var iron := Meshes._weathered("#494052", "#282936", 0.78, 0.28, 10.2)
	var oxide := Meshes._weathered("#ad5e45", "#6d493c", 0.72, 0.29, 11.4)
	var bronze := Meshes._weathered("#e2ac70", "#8b6755", 0.48, 0.58, 9.1)
	var cloth := Meshes._weathered("#6a3642", "#362338", 0.91, 0.02, 13.0)
	var dark := Meshes._material("#262432", 0.76, 0.43)
	var ember := Meshes._material("#ffab69", 0.36, 0.08, 0.48)
	var rivet := Meshes._material("#ffda9a", 0.30, 0.08, 0.88)

	for side in [-1, 1]:
		var ankle := Vector3(side * 0.35, 0.11, -side * 0.06)
		var knee := Vector3(side * 0.362, 0.47, 0.08 - side * 0.045)
		Meshes._limb(body, Vector3(side * 0.20, 0.93, -0.10), knee, 0.21, 0.14, iron, 7)
		Meshes._limb(body, knee, ankle, 0.15, 0.153, oxide, 7)
		Meshes._profile(body, ankle - Vector3(0, 0.11, -0.11), [
			Vector3(0.24, 0.015, 0.30), Vector3(0.26, 0.11, 0.33),
			Vector3(0.22, 0.23, 0.18)
		], 8, iron, PI / 8.0)
		Meshes._box(body, knee + Vector3(0, 0, 0.132), Vector3(0.24, 0.26, 0.10), bronze,
			Vector3(-0.15, 0.0, side * 0.12))
		Meshes._box(body, ankle + Vector3(0, -0.035, 0.302), Vector3(0.30, 0.078, 0.13), dark)

	Meshes._profile(body, Vector3(0, 0, -0.06), [
		Vector3(0.40, 0.70, 0.29), Vector3(0.57, 1.04, 0.37),
		Vector3(0.65, 1.46, 0.40), Vector3(0.57, 1.70, 0.35),
		Vector3(0.36, 1.88, 0.27)
	], 8, oxide, PI / 8.0)
	# An offset tuyere seam and a hanging leather apron break up the furnace shell.
	Meshes._plaque(body, Vector3(0.02, 1.32, 0.30), PackedVector2Array([
		Vector2(-0.43, 0.32), Vector2(0.43, 0.32), Vector2(0.48, 0.13),
		Vector2(0.35, -0.24), Vector2(-0.31, -0.26), Vector2(-0.49, -0.07)
	]), 0.085, iron)
	for slot in range(4):
		var vent := Vector3(-0.205 + slot * 0.131, 1.39, 0.39)
		Meshes._box(body, vent, Vector3(0.060, 0.23, 0.061), ember, Vector3(0, 0, -0.20))
		Meshes._box(body, vent + Vector3(0.037, 0.018, 0.048),
			Vector3(0.034, 0.27, 0.08), bronze, Vector3(0, 0, -0.20))
	Meshes._plaque(body, Vector3(-0.033, 0.87, 0.34), PackedVector2Array([
		Vector2(-0.34, 0.16), Vector2(0.38, 0.13), Vector2(0.26, -0.28),
		Vector2(0.08, -0.34), Vector2(-0.28, -0.22)
	]), 0.045, cloth)
	Meshes._box(body, Vector3(0.03, 1.009, 0.392), Vector3(0.70, 0.086, 0.071), bronze,
		Vector3(0, 0, -0.059))
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.43, 1.61, 0.27),
			Vector3(side * 0.38, 1.12, 0.37), 0.029, 0.029, bronze, 5)
		Meshes._limb(body, Vector3(side * 0.40, 1.61, 0.392),
			Vector3(side * 0.40, 1.61, 0.44), 0.036, 0.03, bronze, 6)

	var head := Meshes._head(body, 1.87)
	Meshes._profile(head, Vector3(0.045, 0, 0.058), [
		Vector3(0.20, 1.72, 0.16), Vector3(0.29, 1.90, 0.23),
		Vector3(0.29, 2.09, 0.24), Vector3(0.18, 2.19, 0.17)
	], 8, iron, PI / 8.0)
	Meshes._plaque(head, Vector3(0.06, 1.96, 0.253), PackedVector2Array([
		Vector2(-0.238, 0.129), Vector2(0.241, 0.106), Vector2(0.173, -0.172),
		Vector2(0.02, -0.208), Vector2(-0.17, -0.158)
	]), 0.071, bronze)
	Meshes._box(head, Vector3(0.057, 2.028, 0.331), Vector3(0.36, 0.077, 0.025), dark)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(0.055 + side * 0.095, 2.033, 0.351),
			Vector3(0.10, 0.021, 0.022), rivet, Vector3(0, side * 0.13, side * 0.10))
	Meshes._box(head, Vector3(0.048, 2.097, 0.29), Vector3(0.60, 0.083, 0.16), oxide,
		Vector3(0, 0, -0.08))

	var left := Meshes._arm(body, "LeftArm", Vector3(0.49, 1.57, -0.012))
	var elbow := Vector3(0.20, -0.25, 0.021)
	var hand := Vector3(0.27, -0.48, 0.23)
	Meshes._limb(left, Vector3.ZERO, elbow, 0.235, 0.142, oxide, 8)
	Meshes._limb(left, elbow, hand, 0.181, 0.125, iron, 7)
	Meshes._plaque(left, hand + Vector3(0, 0.10, 0.07), PackedVector2Array([
		Vector2(-0.16, 0.29), Vector2(0.19, 0.25), Vector2(0.22, 0.10),
		Vector2(0.09, -0.23), Vector2(-0.16, -0.17)
	]), 0.105, bronze)

	var right := Meshes._arm(body, "RightArm", Vector3(-0.48, 1.55, 0.011))
	elbow = Vector3(-0.20, -0.30, 0.19)
	hand = Vector3(-0.24, -0.52, 0.43)
	Meshes._limb(right, Vector3.ZERO, elbow, 0.246, 0.169, oxide, 8)
	Meshes._limb(right, elbow, hand, 0.168, 0.136, iron, 7)
	Meshes._box(right, hand, Vector3(0.24, 0.26, 0.23), bronze)
	var hammer := Vector3(-0.45, -0.20, 0.65)
	Meshes._limb(right, hand + Vector3(0.15, -0.31, -0.03), hammer, 0.049, 0.054, dark, 7)
	Meshes._limb(right, hammer + Vector3(-0.031, 0.05, -0.15), hammer + Vector3(0.02, -0.044, 0.22),
		0.21, 0.176, iron, 6)
	Meshes._limb(right, hammer + Vector3(0.01, -0.041, 0.186), hammer + Vector3(0.02, -0.052, 0.268),
		0.205, 0.201, bronze, 6)
	Meshes._limb(right, hammer + Vector3(0.02, -0.049, 0.267), hammer + Vector3(0.025, -0.054, 0.287),
		0.119, 0.130, ember, 6)
	Meshes._limb(right, hammer + Vector3(-0.02, 0.024, -0.111), hammer + Vector3(-0.024, 0.064, -0.227),
		0.213, 0.166, oxide, 6)
	_marker(right, "RivetFace", hammer + Vector3(0.025, -0.054, 0.29))
	return root


static func skimmer() -> Node3D:
	var root := Meshes._rig("DraftSkimmer")
	var body: Node3D = root.get_node("Body")
	var porcelain := Meshes._weathered("#cad5cb", "#7b989a", 0.65, 0.08, 10.0)
	var glaze := Meshes._weathered("#637e85", "#384a60", 0.51, 0.18, 8.4)
	var bronze := Meshes._weathered("#bc956f", "#665b5a", 0.48, 0.57, 10.6)
	var iron := Meshes._material("#344050", 0.78, 0.26)
	var teeth := Meshes._material("#e4c199", 0.50, 0.54)
	var glass := Meshes._material("#74c9c2", 0.25, 0.13, 0.48)
	var eye := Meshes._material("#c4f0d5", 0.28, 0.02, 0.92)

	# A tapering suspended vent and three glazed tabs put its weight above the floor.
	Meshes._profile(body, Vector3(0, 0, -0.08), [
		Vector3(0.10, 0.52, 0.12), Vector3(0.21, 0.73, 0.15),
		Vector3(0.28, 1.11, 0.25), Vector3(0.36, 1.62, 0.23),
		Vector3(0.34, 1.92, 0.22)
	], 9, iron, PI / 9.0)
	Meshes._torus(body, Vector3(0, 0.70, -0.08), 0.152, 0.218, bronze, 10)
	Meshes._torus(body, Vector3(0, 1.04, -0.08), 0.234, 0.288, bronze, 11)
	for side in [-1, 1]:
		Meshes._plaque(body, Vector3(side * 0.24, 0.97, 0.13), PackedVector2Array([
			Vector2(-0.16, 0.29), Vector2(0.17, 0.27), Vector2(0.13, 0.03),
			Vector2(0.0, -0.36), Vector2(-0.12, -0.13)
		]), 0.058, porcelain)
		Meshes._limb(body, Vector3(side * 0.22, 0.66, 0.19), Vector3(side * 0.24, 1.16, 0.20),
			0.019, 0.019, glaze, 5)
	Meshes._plaque(body, Vector3(0, 0.90, 0.21), PackedVector2Array([
		Vector2(-0.14, 0.28), Vector2(0.14, 0.28), Vector2(0.12, -0.19), Vector2(0, -0.46), Vector2(-0.12, -0.19)
	]), 0.057, glaze)
	Meshes._limb(body, Vector3(0, 0.56, 0.29), Vector3(0, 0.98, 0.29), 0.022, 0.026, teeth, 6)

	var cage := Meshes._arm(body, "DraftCage", Vector3(0, 1.52, 0.16))
	Meshes._limb(cage, Vector3(0, 0, -0.088), Vector3(0, 0, 0.22), 0.289, 0.242, bronze, 10)
	Meshes._limb(cage, Vector3(0, 0, 0.218), Vector3(0, 0, 0.304), 0.239, 0.256, iron, 10)
	var rotor := Meshes._arm(cage, "Rotor", Vector3(0, 0, 0.310))
	for blade in range(5):
		var angle := float(blade) * TAU / 5.0
		var point := Vector3(-sin(angle) * 0.126, cos(angle) * 0.126, 0)
		Meshes._box(rotor, point, Vector3(0.087, 0.16, 0.036), glaze, Vector3(0, 0, angle + 0.26))
		Meshes._box(rotor, point * 1.35 + Vector3(0, 0, 0.017),
			Vector3(0.060, 0.03, 0.028), glass, Vector3(0, 0, angle))
	Meshes._limb(rotor, Vector3(0, 0, -0.008), Vector3(0, 0, 0.065), 0.078, 0.063, glass, 8)
	var front_ring := Meshes._arm(cage, "Mouth", Vector3(0, 0, 0.323))
	front_ring.rotation.x = -PI / 2.0
	Meshes._torus(front_ring, Vector3.ZERO, 0.222, 0.278, teeth, 12)
	_marker(cage, "Intake", Vector3(0, 0, 0.39))

	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.26, 1.50, 0.12), Vector3(side * 0.43, 1.72, 0.06),
			0.071, 0.052, bronze, 8)
		Meshes._limb(body, Vector3(side * 0.43, 1.72, 0.06), Vector3(side * 0.36, 2.10, -0.04),
			0.052, 0.036, bronze, 8)
		Meshes._plaque(body, Vector3(side * 0.32, 1.81, 0.13), PackedVector2Array([
			Vector2(-0.17, 0.19), Vector2(0.16, 0.15), Vector2(0.13, -0.08),
			Vector2(-0.10, -0.14)
		]), 0.07, porcelain)
		var arm_name := "LeftArm" if side == 1 else "RightArm"
		var arm := Meshes._arm(body, arm_name, Vector3(side * 0.36, 1.77, -0.023))
		var elbow := Vector3(side * 0.17, -0.29, 0.10)
		var hand := Vector3(side * 0.26, -0.50, 0.35)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.094, 0.054, glaze, 7)
		Meshes._limb(arm, elbow, hand, 0.077, 0.051, porcelain, 7)
		Meshes._box(arm, hand, Vector3(0.17, 0.12, 0.150), bronze, Vector3(0, 0, -side * 0.18))
		for finger in [-1, 1]:
			Meshes._limb(arm, hand + Vector3(finger * 0.057, -0.02, 0.040),
				hand + Vector3(finger * 0.09, -0.16, 0.14), 0.032, 0.012, teeth, 5)

	var hood := Meshes._head(body, 2.13)
	Meshes._profile(hood, Vector3(0, 0, -0.07), [
		Vector3(0.23, 1.91, 0.19), Vector3(0.30, 2.13, 0.24),
		Vector3(0.31, 2.34, 0.26), Vector3(0.20, 2.56, 0.17), Vector3(0.09, 2.73, 0.09)
	], 9, porcelain, PI / 9.0)
	Meshes._plaque(hood, Vector3(0, 2.16, 0.166), PackedVector2Array([
		Vector2(-0.215, 0.135), Vector2(0.215, 0.135), Vector2(0.18, -0.09),
		Vector2(0.046, -0.205), Vector2(-0.071, -0.17), Vector2(-0.163, -0.05)
	]), 0.066, iron)
	Meshes._box(hood, Vector3(0.00, 2.240, 0.24), Vector3(0.22, 0.026, 0.029), eye)
	Meshes._limb(hood, Vector3(0.05, 2.22, 0.232), Vector3(0.03, 1.99, 0.266), 0.025, 0.015, teeth, 6)
	for side in [-1, 1]:
		Meshes._limb(hood, Vector3(side * 0.16, 2.46, 0.13), Vector3(side * 0.25, 2.24, 0.18),
			0.033, 0.026, glaze, 6)
	return root


static func _marker(parent: Node3D, marker_name: String, at: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	parent.add_child(marker)
	marker.position = at
