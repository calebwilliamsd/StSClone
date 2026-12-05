extends RefCounted

# The campaign actors share Bellwrought's faceted mesh and weathered material
# builders. Each rig faces +Z and uses the standard shoulder pivots.
const Meshes = preload("res://scripts/stage_models.gd")
const DuetModels = preload("res://scripts/duet_models.gd")

static func model(enemy_name: String) -> Node3D:
	match enemy_name:
		"Furnace Cantor":
			return _furnace()
		"Hollow Crown":
			return _crown()
		"Knellbearer":
			return DuetModels.knellbearer()
		"Veilwright":
			return DuetModels.veilwright()
		"Cinder Porter", "Kiln Warden", "Vent Canticle", "Ash Mendicant", "Crucible Deacon":
			return _kiln_worker(enemy_name)
		"Latch Wraith", "Bell-Clasp", "Mute Pilgrim", "Knell Effigy", "Chain Regent":
			return _hollow_retainer(enemy_name)
	return null

static func _furnace() -> Node3D:
	var root: Node3D = Meshes._rig("FurnaceCantor")
	var body: Node3D = root.get_node("Body")
	var firebrick := Meshes._weathered("#a46d56", "#4c3c43", 0.88, 0.05, 6.8)
	var coal := Meshes._weathered("#424450", "#2a222b", 0.82, 0.14, 8.2)
	var copper := Meshes._weathered("#d89462", "#86514d", 0.54, 0.38, 9.0)
	var bronze := Meshes._weathered("#8e6150", "#4b6462", 0.66, 0.43, 6.5)
	var slag := Meshes._material("#271e2d", 0.9)
	var flame := Meshes._material("#ff6a28", 0.49, 0.06, 1.28)
	var bright := Meshes._material("#ffc264", 0.46, 0.08, 0.94)

	for side in [-1, 1]:
		var x: float = side * 0.53
		var step := 0.15 if side == -1 else -0.09
		Meshes._profile(body, Vector3(x, 0.0, step + 0.13), [
			Vector3(0.28, 0.0, 0.34), Vector3(0.33, 0.15, 0.36), Vector3(0.22, 0.33, 0.26)
		], 7, firebrick, PI / 7)
		Meshes._limb(body, Vector3(x * 0.81, 1.06, -0.12), Vector3(x, 0.19, step), 0.21, 0.16, coal, 7)
		Meshes._box(body, Vector3(x, 0.42, step + 0.168), Vector3(0.31, 0.32, 0.12), bronze,
			Vector3(-0.18, side * 0.12, 0.10 * side))
		Meshes._box(body, Vector3(x, 0.21, step + 0.43), Vector3(0.22, 0.075, 0.045), copper)

	# The kiln is broad and rectangular at the lip, with organ pipes breaking
	# the skyline. Its mouth is a recessed charcoal chamber behind copper ribs.
	Meshes._profile(body, Vector3(0, 0, -0.032), [
		Vector3(0.51, 0.83, 0.43), Vector3(0.81, 1.06, 0.58), Vector3(0.84, 2.12, 0.56),
		Vector3(0.69, 2.47, 0.49), Vector3(0.53, 2.62, 0.39)
	], 8, firebrick, PI / 8)
	for ring in [0.99, 2.32]:
		Meshes._profile(body, Vector3.ZERO, [
			Vector3(0.73, ring - 0.08, 0.52), Vector3(0.81, ring, 0.58), Vector3(0.79, ring + 0.10, 0.53)
		], 8, bronze, PI / 8)
	Meshes._plaque(body, Vector3(0, 1.64, 0.43), PackedVector2Array([
		Vector2(-0.52, -0.50), Vector2(-0.56, 0.29), Vector2(-0.306, 0.59),
		Vector2(0.33, 0.55), Vector2(0.53, 0.26), Vector2(0.49, -0.47)
	]), 0.13, copper)
	Meshes._plaque(body, Vector3(0, 1.64, 0.563), PackedVector2Array([
		Vector2(-0.425, -0.416), Vector2(-0.463, 0.24), Vector2(-0.255, 0.48),
		Vector2(0.26, 0.45), Vector2(0.435, 0.215), Vector2(0.399, -0.385)
	]), 0.032, slag)
	for vent in range(5):
		var x := float(vent - 2) * 0.157
		var light_height := 1.97 - absf(x) * 0.37
		Meshes._limb(body, Vector3(x, 1.27, 0.611),
			Vector3(x - 0.06, light_height, 0.606), 0.055, 0.027, flame, 5)
		Meshes._limb(body, Vector3(x + 0.034, 1.245, 0.637),
			Vector3(x + 0.043, light_height + 0.12, 0.624), 0.033, 0.039, coal, 5)
	Meshes._limb(body, Vector3(-0.43, 1.41, 0.635), Vector3(0.43, 1.43, 0.635), 0.031, 0.03, copper, 5)
	Meshes._box(body, Vector3(-0.08, 2.197, 0.587), Vector3(0.34, 0.096, 0.095), coal, Vector3(-0.09, 0, -0.14))
	Meshes._box(body, Vector3(-0.08, 2.208, 0.642), Vector3(0.257, 0.027, 0.024), bright, Vector3(-0.09, 0, -0.14))

	var chimneys := Meshes._head(body, 2.52)
	for entry in [
		{"x": -0.48, "z": -0.10, "height": 3.19, "lean": -0.12},
		{"x": -0.18, "z": -0.22, "height": 3.48, "lean": -0.055},
		{"x": 0.127, "z": -0.17, "height": 3.26, "lean": 0.053},
		{"x": 0.40, "z": 0.012, "height": 3.05, "lean": 0.14}
	]:
		var foot := Vector3(entry.x, 2.38, entry.z)
		var cap := Vector3(entry.x + entry.lean, entry.height, entry.z - 0.06)
		Meshes._limb(chimneys, foot, cap, 0.145, 0.104, bronze, 7)
		Meshes._limb(chimneys, cap - Vector3.UP * 0.15, cap, 0.12, 0.153, copper, 7)
		Meshes._limb(chimneys, cap, cap + Vector3.UP * 0.018, 0.098, 0.092, slag, 7)
		Meshes._box(chimneys, cap + Vector3(0.0, -0.104, 0.127), Vector3(0.109, 0.028, 0.029), flame)

	var left := Meshes._arm(body, "LeftArm", Vector3(0.64, 2.15, 0.10))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.41, -0.31, 0.02), 0.26, 0.175, firebrick, 7)
	Meshes._limb(left, Vector3(0.41, -0.31, 0.02), Vector3(0.46, -0.62, 0.25), 0.197, 0.165, bronze, 7)
	Meshes._profile(left, Vector3(0.46, 0, 0.25), [
		Vector3(0.23, -0.8, 0.18), Vector3(0.32, -0.64, 0.24), Vector3(0.28, -0.47, 0.20),
		Vector3(0.15, -0.40, 0.14)
	], 7, firebrick)
	for rib in [-1, 0, 1]:
		Meshes._box(left, Vector3(0.46 + rib * 0.137, -0.64, 0.465), Vector3(0.072, 0.209, 0.055), copper)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.66, 2.17, 0.024))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.31, -0.37, 0.024), 0.245, 0.17, firebrick, 7)
	Meshes._limb(right, Vector3(-0.31, -0.37, 0.024), Vector3(-0.44, -0.62, 0.30), 0.184, 0.137, bronze)
	Meshes._limb(right, Vector3(-0.44, -0.52, 0.23), Vector3(-0.60, -1.08, 0.40), 0.089, 0.09, coal, 6)
	Meshes._profile(right, Vector3(-0.60, 0, 0.40), [
		Vector3(0.15, -1.23, 0.16), Vector3(0.26, -1.10, 0.21), Vector3(0.22, -0.87, 0.19),
		Vector3(0.13, -0.78, 0.12)
	], 6, copper)
	Meshes._box(right, Vector3(-0.60, -1.08, 0.602), Vector3(0.15, 0.095, 0.053), slag)
	Meshes._box(right, Vector3(-0.60, -1.08, 0.637), Vector3(0.11, 0.025, 0.018), flame)
	return root

static func _crown() -> Node3D:
	var root: Node3D = Meshes._rig("HollowCrown")
	var body: Node3D = root.get_node("Body")
	var ash := Meshes._weathered("#57596f", "#292d46", 0.83, 0.12, 7.7)
	var enamel := Meshes._weathered("#8589a9", "#4a586c", 0.73, 0.29, 8.2)
	var silk := Meshes._weathered("#455268", "#222b40", 0.96, 0.01, 6.5)
	var silver := Meshes._weathered("#b8b8bd", "#6c6982", 0.50, 0.55, 8.1)
	var void_glass := Meshes._material("#151c33", 0.33, 0.36)
	var ghost := Meshes._material("#90bce0", 0.44, 0.08, 0.71)

	# The torso hangs above the floor. The actual crown is an open ring so
	# the far wall remains visible through its center from the stage camera.
	Meshes._profile(body, Vector3(0, 0, -0.095), [
		Vector3(0.12, 0.36, 0.09), Vector3(0.40, 0.79, 0.17),
		Vector3(0.37, 1.36, 0.29), Vector3(0.65, 1.93, 0.31), Vector3(0.465, 2.20, 0.18)
	], 8, silk, PI / 8)
	Meshes._plaque(body, Vector3(0.015, 1.53, 0.188), PackedVector2Array([
		Vector2(-0.526, 0.36), Vector2(-0.275, 0.16), Vector2(0.039, 0.219), Vector2(0.50, 0.42),
		Vector2(0.318, -0.168), Vector2(0.077, -0.49), Vector2(-0.151, -0.19)
	]), 0.094, ash)
	for strip in [-1, 0, 1]:
		var x: float = strip * 0.18
		var tip := -0.7 - 0.39 * float(strip == 0)
		Meshes._plaque(body, Vector3(x, 1.34, 0.23 + float(strip == 0) * 0.05), PackedVector2Array([
			Vector2(-0.086, 0.17), Vector2(0.109, 0.098), Vector2(0.088, tip + 0.23),
			Vector2(-0.035 + strip * 0.06, tip), Vector2(-0.091, tip + 0.25)
		]), 0.032, enamel if strip == 1 else silk)
		Meshes._limb(body, Vector3(x - 0.06, 1.44, 0.298),
			Vector3(x - 0.04 + strip * 0.05, 1.38 + tip, 0.299), 0.014, 0.009, silver, 5)
	Meshes._torus(body, Vector3(0, 1.469, 0.299), 0.111, 0.148, silver, 10)
	Meshes._box(body, Vector3(0, 1.469, 0.313), Vector3(0.036, 0.172, 0.034), ghost,
		Vector3(0, 0, PI * 0.25))

	var halo := Meshes._head(body, 2.41)
	Meshes._torus(halo, Vector3(0.0, 2.56, 0.067), 0.381, 0.577, ash, 12)
	Meshes._torus(halo, Vector3(0.0, 2.56, 0.186), 0.407, 0.508, enamel, 12)
	Meshes._torus(halo, Vector3(0.0, 2.56, 0.246), 0.390, 0.423, silver, 12)
	for entry in [
		{"x": -0.48, "y": 2.78, "rise": 0.31, "lean": -0.21},
		{"x": -0.30, "y": 2.986, "rise": 0.45, "lean": -0.14},
		{"x": 0.028, "y": 3.071, "rise": 0.51, "lean": 0.039},
		{"x": 0.28, "y": 2.981, "rise": 0.32, "lean": 0.11},
		{"x": 0.46, "y": 2.817, "rise": 0.25, "lean": 0.16}
	]:
		Meshes._plaque(halo, Vector3(entry.x, entry.y, 0.076), PackedVector2Array([
			Vector2(-0.115, -0.125), Vector2(-0.082, 0.08), Vector2(entry.lean, entry.rise),
			Vector2(0.115, entry.rise * 0.51), Vector2(0.123, -0.097)
		]), 0.19, enamel)
		Meshes._limb(halo, Vector3(entry.x - 0.065, entry.y + 0.004, 0.277),
			Vector3(entry.x + entry.lean * 0.80, entry.y + entry.rise * 0.79, 0.275), 0.022, 0.011, silver, 5)
	Meshes._plaque(halo, Vector3(0.024, 2.54, 0.144), PackedVector2Array([
		Vector2(-0.111, 0.07), Vector2(-0.016, 0.202), Vector2(0.102, 0.085),
		Vector2(0.079, -0.095), Vector2(-0.021, -0.192), Vector2(-0.104, -0.056)
	]), 0.089, void_glass)
	Meshes._limb(halo, Vector3(-0.055, 2.55, 0.242), Vector3(0.094, 2.55, 0.242), 0.018, 0.016, ghost, 5)

	for side in [-1, 1]:
		var hand_kind := "RightArm" if side == -1 else "LeftArm"
		var arm := Meshes._arm(body, hand_kind, Vector3(side * 0.53, 1.99, -0.048))
		var elbow := Vector3(side * 0.37, -0.31, 0.12)
		var wrist := Vector3(side * 0.48, -0.58, 0.34)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.226, 0.113, ash, 7)
		Meshes._limb(arm, elbow, wrist, 0.111, 0.09, enamel, 6)
		Meshes._torus(arm, elbow + Vector3(0.0, 0.004, 0.107), 0.10, 0.138, silver, 9)
		Meshes._plaque(arm, Vector3(side * 0.193, -0.073, 0.091), PackedVector2Array([
			Vector2(side * -0.20, -0.18), Vector2(side * -0.19, 0.127),
			Vector2(side * 0.228, 0.27), Vector2(side * 0.22, 0.04), Vector2(side * 0.149, -0.202)
		]), 0.13, enamel)
		for claw in [-1, 0, 1]:
			Meshes._limb(arm, wrist + Vector3(0.07 * claw, 0.025, 0.04),
				wrist + Vector3(0.12 * claw + side * 0.06, -0.253 + 0.043 * absf(claw), 0.12), 0.043, 0.014, silver, 6)
		Meshes._box(arm, wrist + Vector3(0, -0.048, 0.114), Vector3(0.112, 0.034, 0.026), ghost)
	return root

static func _kiln_worker(enemy_name: String) -> Node3D:
	var root: Node3D = Meshes._rig("KilnWorker")
	var body: Node3D = root.get_node("Body")
	var brick := Meshes._weathered("#a05b49", "#4d3942", 0.82, 0.06, 7.3)
	var tin := Meshes._weathered("#6b5455", "#9a6247", 0.69, 0.29, 8.8)
	var fire := Meshes._material("#ff953b", 0.60, 0.0, 1.18)
	var coal := Meshes._material("#242331", 0.89)
	var guard := enemy_name in ["Kiln Warden", "Crucible Deacon"]
	var vent := enemy_name in ["Vent Canticle", "Crucible Deacon"]
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.16, 0.69, 0), Vector3(side * 0.26, 0.14, 0.10),
			0.12, 0.10, tin, 6)
		Meshes._box(body, Vector3(side * 0.26, 0.105, 0.20), Vector3(0.25, 0.21, 0.35), brick)
	Meshes._profile(body, Vector3.ZERO, [
		Vector3(0.30, 0.56, 0.22), Vector3(0.40, 0.93, 0.32), Vector3(0.37, 1.29, 0.28),
		Vector3(0.26, 1.46, 0.23)
	], 8, brick, PI / 8)
	Meshes._box(body, Vector3(0, 1.04, 0.309), Vector3(0.48, 0.34, 0.10), tin)
	for grate in range(3):
		Meshes._box(body, Vector3((grate - 1) * 0.14, 1.05, 0.367),
			Vector3(0.045, 0.21, 0.018), fire)
	var head := Meshes._head(body, 1.48)
	Meshes._profile(head, Vector3.ZERO, [
		Vector3(0.17, 1.42, 0.16), Vector3(0.23, 1.55, 0.22),
		Vector3(0.21, 1.77, 0.19), Vector3(0.12, 1.89, 0.13)
	], 7, tin, PI / 7)
	Meshes._box(head, Vector3(0, 1.64, 0.215), Vector3(0.25, 0.095, 0.056), coal)
	Meshes._box(head, Vector3(0, 1.66, 0.248), Vector3(0.179, 0.032, 0.010), fire)
	if vent:
		for pipe in [-1, 1]:
			var base := Vector3(pipe * 0.28, 1.30, -0.24)
			var tip := Vector3(pipe * 0.39, 2.08 if pipe == -1 else 1.87, -0.28)
			Meshes._limb(body, base, tip, 0.085, 0.061, tin, 7)
			Meshes._limb(body, tip - Vector3.UP * 0.10, tip, 0.08, 0.092, brick, 7)
			Meshes._limb(body, tip, tip + Vector3.UP * 0.025, 0.059, 0.057, fire, 7)
	for side in [-1, 1]:
		var arm := Meshes._arm(body, "LeftArm" if side == 1 else "RightArm",
			Vector3(side * 0.35, 1.34, 0.03))
		var elbow := Vector3(side * 0.16, -0.28, 0)
		var hand := Vector3(side * 0.22, -0.47, 0.17)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.15, 0.10, brick, 7)
		Meshes._limb(arm, elbow, hand, 0.10, 0.071, tin, 6)
		if side == 1 and guard:
			Meshes._box(arm, hand + Vector3(0, 0.08, 0.085), Vector3(0.37, 0.52, 0.10), tin)
			Meshes._box(arm, hand + Vector3(0, 0.08, 0.143), Vector3(0.055, 0.37, 0.018), fire)
		elif side == -1:
			var tool := hand + Vector3(0, 0.38, 0.105)
			Meshes._limb(arm, hand - Vector3.UP * 0.12, tool, 0.037, 0.035, tin, 6)
			Meshes._limb(arm, tool - Vector3.RIGHT * 0.09, tool + Vector3.RIGHT * 0.09,
				0.11, 0.09, brick, 7)
	return root

static func _hollow_retainer(enemy_name: String) -> Node3D:
	var root: Node3D = Meshes._rig("HollowRetainer")
	var body: Node3D = root.get_node("Body")
	var slate := Meshes._weathered("#555975", "#303448", 0.76, 0.12, 8.2)
	var patina := Meshes._weathered("#637477", "#34434e", 0.64, 0.33, 7.3)
	var shadow := Meshes._material("#23283b", 0.94)
	var cold := Meshes._material("#8ad3d1", 0.51, 0.04, 1.03)
	var guard := enemy_name in ["Bell-Clasp", "Chain Regent", "Knell Effigy"]
	var high := enemy_name == "Chain Regent"
	Meshes._profile(body, Vector3.ZERO, [
		Vector3(0.33, 0.09, 0.21), Vector3(0.39, 0.39, 0.25), Vector3(0.27, 0.86, 0.19),
		Vector3(0.38, 1.24, 0.25), Vector3(0.28, 1.48, 0.23)
	], 7, slate, PI / 7)
	Meshes._box(body, Vector3(0, 0.98, 0.244), Vector3(0.27, 0.39, 0.081), shadow)
	Meshes._torus(body, Vector3(0, 1.04, 0.32), 0.089, 0.115, cold, 10)
	for chain in [-1, 1]:
		for link in range(4):
			Meshes._torus(body, Vector3(chain * (0.195 + 0.025 * link), 0.82 - link * 0.125, 0.226),
				0.044, 0.062, patina, 7)
	var head := Meshes._head(body, 1.52)
	Meshes._profile(head, Vector3.ZERO, [
		Vector3(0.15, 1.40, 0.13), Vector3(0.21, 1.63, 0.20), Vector3(0.17, 1.83, 0.17),
		Vector3(0.064, 2.10 if high else 1.97, 0.089)
	], 7, shadow, PI / 7)
	Meshes._box(head, Vector3(0, 1.64, 0.194), Vector3(0.209, 0.067, 0.063), patina)
	Meshes._box(head, Vector3(0, 1.652, 0.229), Vector3(0.133, 0.020, 0.010), cold)
	for side in [-1, 1]:
		var arm := Meshes._arm(body, "LeftArm" if side == 1 else "RightArm",
			Vector3(side * 0.31, 1.30, 0.02))
		var elbow := Vector3(side * 0.22, -0.22, 0.03)
		var hand := Vector3(side * 0.27, -0.45, 0.20)
		Meshes._limb(arm, Vector3.ZERO, elbow, 0.14, 0.10, slate, 6)
		Meshes._limb(arm, elbow, hand, 0.09, 0.062, patina, 6)
		if side == 1 and guard:
			Meshes._torus(arm, hand + Vector3(0, 0.09, 0.07), 0.12, 0.166, patina, 8)
			Meshes._torus(arm, hand + Vector3(0, 0.09, 0.095), 0.061, 0.080, cold, 8)
		else:
			for claw in [-1, 1]:
				Meshes._limb(arm, hand, hand + Vector3(claw * 0.07 + side * 0.06, -0.19, 0.06),
					0.032, 0.017, patina, 5)
	return root
