extends RefCounted

# Original low-poly actor models. +Z is forward and y=0 is the floor.
# The root moves around the stage, Body handles recoil, and each arm pivots
# at its shoulder so the clapper, gauntlet and guard follow the animation.

static func bellkeeper() -> Node3D:
	var root := _rig("Bellkeeper")
	var body: Node3D = root.get_node("Body")
	var teal := _material("#206865", 0.83)
	var cloth := _material("#253a3e", 0.95)
	var thread := _material("#67918a", 0.84)
	var leather := _material("#362727", 0.83)
	var steel := _material("#343d43", 0.55, 0.30)
	var brass := _material("#d5a66a", 0.45, 0.58)
	var copper := _material("#a6644d", 0.62, 0.45)
	var dark := _material("#171e24", 0.78)
	var ember := _material("#eccb85", 0.42, 0.18, 0.75)

	for side in [-1, 1]:
		var step := 0.18 if side == -1 else -0.13
		var x: float = side * 0.22
		_limb(body, Vector3(x * 0.78, 0.98, -0.02), Vector3(x, 0.54, step + 0.02), 0.16, 0.11, cloth)
		_limb(body, Vector3(x, 0.58, step), Vector3(x * 1.16, 0.14, step), 0.12, 0.095, leather)
		_profile(body, Vector3(x * 1.16, 0.0, step + 0.105), [
			Vector3(0.16, 0.0, 0.235), Vector3(0.16, 0.10, 0.235), Vector3(0.11, 0.22, 0.15)
		], 8, steel, PI / 8)
		_box(body, Vector3(x, 0.54, step + 0.11), Vector3(0.19, 0.18, 0.065), copper, Vector3(-0.15, 0, side * 0.1))
		_limb(body, Vector3(x * 1.04, 0.47, step + 0.003), Vector3(x * 1.09, 0.32, step + 0.004), 0.125, 0.112, teal)

	_profile(body, Vector3.ZERO, [
		Vector3(0.25, 0.82, 0.17), Vector3(0.29, 1.09, 0.19), Vector3(0.40, 1.54, 0.23),
		Vector3(0.34, 1.69, 0.20), Vector3(0.20, 1.82, 0.15)
	], 10, teal)
	_cape(body, teal, thread)
	_profile(body, Vector3.ZERO, [
		Vector3(0.28, 0.99, 0.195), Vector3(0.29, 1.09, 0.203)
	], 10, leather)
	_box(body, Vector3(0.01, 1.048, 0.206), Vector3(0.16, 0.12, 0.055), brass)
	_box(body, Vector3(0.01, 1.048, 0.241), Vector3(0.085, 0.067, 0.014), dark)
	_box(body, Vector3(0.28, 0.96, 0.13), Vector3(0.15, 0.25, 0.12), leather, Vector3(-0.17, 0.12, 0.21))
	_box(body, Vector3(0.28, 0.99, 0.198), Vector3(0.08, 0.07, 0.025), copper)
	_limb(body, Vector3(-0.29, 1.56, 0.155), Vector3(0.22, 1.11, 0.177), 0.055, 0.045, leather, 4)
	_torus(body, Vector3(-0.10, 1.40, 0.238), 0.065, 0.095, brass)
	_limb(body, Vector3(-0.10, 1.35, 0.245), Vector3(-0.10, 1.46, 0.245), 0.025, 0.046, copper)

	# The mask projects forward from a dark hood. The pale brow stays
	# readable in silhouette lighting while the ember eyes add a small accent.
	_profile(body, Vector3(0, 0, -0.025), [
		Vector3(0.17, 1.79, 0.15), Vector3(0.24, 1.98, 0.21), Vector3(0.23, 2.29, 0.20),
		Vector3(0.14, 2.43, 0.14), Vector3(0.06, 2.49, 0.075)
	], 9, cloth)
	_profile(body, Vector3(0, 0, 0.13), [
		Vector3(0.066, 1.94, 0.090), Vector3(0.16, 2.035, 0.119),
		Vector3(0.177, 2.20, 0.134), Vector3(0.12, 2.32, 0.105), Vector3(0.04, 2.36, 0.062)
	], 10, copper, PI / 10)
	_limb(body, Vector3(0, 2.275, 0.242), Vector3(0, 2.12, 0.297), 0.048, 0.028, brass, 4)
	_box(body, Vector3(0, 2.061, 0.246), Vector3(0.15, 0.053, 0.05), dark)
	for side in [-1, 1]:
		_box(body, Vector3(side * 0.078, 2.201, 0.253), Vector3(0.127, 0.052, 0.037), dark,
			Vector3(0, side * 0.30, side * 0.14))
		_box(body, Vector3(side * 0.077, 2.202, 0.274), Vector3(0.087, 0.016, 0.016), ember,
			Vector3(0, side * 0.30, side * 0.14))
		_box(body, Vector3(side * 0.087, 2.249, 0.25), Vector3(0.135, 0.039, 0.036), brass,
			Vector3(0, side * 0.29, side * 0.14))
		_limb(body, Vector3(side * 0.147, 2.14, 0.226), Vector3(side * 0.098, 2.013, 0.24), 0.024, 0.018, brass, 5)

	var guard := _arm(body, "LeftArm", Vector3(0.36, 1.60, -0.015))
	_limb(guard, Vector3.ZERO, Vector3(0.12, -0.29, 0.05), 0.145, 0.105, teal)
	_limb(guard, Vector3(0.12, -0.29, 0.05), Vector3(0.15, -0.37, 0.29), 0.114, 0.087, leather)
	_profile(guard, Vector3(0.025, 0, 0), [
		Vector3(0.14, -0.11, 0.11), Vector3(0.21, -0.02, 0.17), Vector3(0.15, 0.11, 0.13)
	], 8, copper, PI / 8)
	_torus(guard, Vector3(0.15, -0.34, 0.317), 0.091, 0.135, brass)
	_box(guard, Vector3(0.15, -0.34, 0.295), Vector3(0.18, 0.17, 0.105), steel)

	var weapon := _arm(body, "RightArm", Vector3(-0.36, 1.61, 0.02))
	_limb(weapon, Vector3.ZERO, Vector3(-0.15, -0.26, 0.07), 0.142, 0.100, teal)
	_limb(weapon, Vector3(-0.15, -0.26, 0.07), Vector3(-0.17, -0.47, 0.22), 0.105, 0.088, copper)
	_profile(weapon, Vector3(-0.035, 0, 0), [
		Vector3(0.14, -0.13, 0.12), Vector3(0.19, -0.02, 0.16), Vector3(0.12, 0.10, 0.11)
	], 8, steel, PI / 8)
	var grip := Vector3(-0.18, -0.47, 0.26)
	var head := Vector3(-0.48, 0.39, 0.35)
	_limb(weapon, grip - (head - grip) * 0.28, head, 0.058, 0.047, leather, 8)
	_limb(weapon, grip - (head - grip) * 0.17, grip + (head - grip) * 0.14, 0.074, 0.069, brass, 8)
	_box(weapon, grip + Vector3(0.015, 0, -0.027), Vector3(0.15, 0.14, 0.14), leather)
	_limb(weapon, head + Vector3(0.035, 0, -0.22), head + Vector3(-0.05, 0, 0.16), 0.12, 0.164, copper, 8)
	_limb(weapon, head + Vector3(-0.05, 0, 0.12), head + Vector3(-0.065, 0, 0.20), 0.171, 0.147, brass, 8)
	_limb(weapon, head + Vector3(-0.066, 0, 0.196), head + Vector3(-0.067, 0, 0.217), 0.075, 0.065, steel, 8)
	return root

static func carillon() -> Node3D:
	var root := _rig("DrownedCarillon")
	var body: Node3D = root.get_node("Body")
	var stone := _material("#5d6876", 0.96)
	var chiseled := _material("#8d9092", 0.93)
	var soot := _material("#313841", 0.89)
	var bronze := _material("#93634b", 0.68, 0.42)
	var brass := _material("#cb986a", 0.53, 0.52)
	var patina := _material("#4b7971", 0.89, 0.18)
	var amber := _material("#ffb347", 0.45, 0.05, 1.20)
	var mouth := _material("#22252b", 0.86)

	for side in [-1, 1]:
		var toe := 0.13 if side == -1 else -0.13
		_profile(body, Vector3(side * 0.52, 0, toe + 0.08), [
			Vector3(0.37, 0, 0.37), Vector3(0.39, 0.14, 0.40),
			Vector3(0.32, 0.31, 0.32), Vector3(0.21, 0.40, 0.23)
		], 8, stone, PI / 8)
		_limb(body, Vector3(side * 0.44, 1.11, -0.12), Vector3(side * 0.53, 0.20, toe), 0.25, 0.21, soot)
		_box(body, Vector3(side * 0.51, 0.51, toe + 0.21), Vector3(0.34, 0.36, 0.12), chiseled,
			Vector3(-0.1, side * 0.14, side * 0.09))
		_box(body, Vector3(side * 0.53, 0.12, toe + 0.45), Vector3(0.24, 0.10, 0.035), bronze)

	# The lipped bell carries the main silhouette, with broad oxidized
	# ribs and a cut of glowing metal where the bell fractured.
	_profile(body, Vector3.ZERO, [
		Vector3(0.81, 0.90, 0.51), Vector3(1.03, 0.98, 0.68), Vector3(1.01, 1.10, 0.67),
		Vector3(0.79, 1.26, 0.56), Vector3(0.66, 1.48, 0.49), Vector3(0.56, 1.80, 0.44),
		Vector3(0.52, 2.12, 0.38), Vector3(0.46, 2.37, 0.36), Vector3(0.32, 2.50, 0.27)
	], 12, bronze)
	_profile(body, Vector3.ZERO, [
		Vector3(0.82, 0.88, 0.52), Vector3(1.045, 0.978, 0.69),
		Vector3(1.025, 1.070, 0.68), Vector3(0.963, 1.126, 0.64)
	], 12, brass)
	_profile(body, Vector3.ZERO, [
		Vector3(0.86, 1.175, 0.61), Vector3(0.84, 1.21, 0.597), Vector3(0.80, 1.265, 0.57)
	], 12, patina)
	_profile(body, Vector3.ZERO, [
		Vector3(0.52, 2.25, 0.386), Vector3(0.53, 2.33, 0.395),
		Vector3(0.46, 2.46, 0.35)
	], 10, chiseled)
	for side in [-1, 1]:
		_limb(body, Vector3(side * 0.28, 2.28, 0.316), Vector3(side * 0.43, 1.73, 0.355), 0.045, 0.055, patina, 5)
		_limb(body, Vector3(side * 0.43, 1.73, 0.355), Vector3(side * 0.66, 1.25, 0.343), 0.056, 0.055, patina, 5)
		_box(body, Vector3(side * 0.33, 1.405, 0.47), Vector3(0.20, 0.13, 0.075), mouth,
			Vector3(-0.24, side * 0.45, side * -0.16))
		_box(body, Vector3(side * 0.33, 1.416, 0.51), Vector3(0.148, 0.023, 0.029), amber,
			Vector3(-0.24, side * 0.45, side * -0.16))
	_torus(body, Vector3(0.0, 1.77, 0.44), 0.195, 0.245, brass, 12)
	_profile(body, Vector3(0, 0, 0.438), [
		Vector3(0.115, 1.60, 0.045), Vector3(0.166, 1.69, 0.063),
		Vector3(0.15, 1.87, 0.067), Vector3(0.093, 1.94, 0.035)
	], 8, mouth)
	var crack := [Vector3(-0.04, 2.10, 0.392), Vector3(0.057, 1.92, 0.50),
		Vector3(-0.032, 1.81, 0.51), Vector3(0.077, 1.70, 0.50),
		Vector3(0.029, 1.56, 0.50), Vector3(0.123, 1.43, 0.528),
		Vector3(0.033, 1.23, 0.59), Vector3(0.13, 1.075, 0.67)]
	for index in range(crack.size() - 1):
		_limb(body, crack[index], crack[index + 1], 0.025, 0.021, mouth, 5)
		_limb(body, crack[index] + Vector3(0, 0, 0.018), crack[index + 1] + Vector3(0, 0, 0.018),
			0.011, 0.009, amber, 5)

	_profile(body, Vector3(0, 0, 0.012), [
		Vector3(0.29, 2.42, 0.247), Vector3(0.37, 2.57, 0.28), Vector3(0.40, 2.91, 0.31),
		Vector3(0.33, 3.05, 0.32), Vector3(0.19, 3.23, 0.20)
	], 8, stone, PI / 8)
	_box(body, Vector3(0.0, 2.781, 0.322), Vector3(0.50, 0.192, 0.077), mouth, Vector3(-0.10, 0, 0))
	_box(body, Vector3(0.0, 2.78, 0.371), Vector3(0.395, 0.034, 0.032), amber, Vector3(-0.10, 0, 0))
	_box(body, Vector3(0.0, 2.877, 0.350), Vector3(0.54, 0.065, 0.105), chiseled, Vector3(-0.16, 0, 0))
	_limb(body, Vector3(0.0, 2.69, 0.376), Vector3(0.0, 2.852, 0.381), 0.036, 0.046, brass, 5)
	_limb(body, Vector3(0, 3.13, -0.015), Vector3(0, 3.38, -0.014), 0.14, 0.062, bronze, 7)
	for side in [-1, 1]:
		_box(body, Vector3(side * 0.33, 2.917, 0.015), Vector3(0.13, 0.25, 0.21), brass,
			Vector3(0.02, side * 0.15, side * -0.16))

	var arm := _arm(body, "LeftArm", Vector3(0.56, 2.25, 0.02))
	_limb(arm, Vector3(0.04, 0.025, -0.03), Vector3(0.44, -0.23, 0.07), 0.29, 0.20, stone)
	_limb(arm, Vector3(0.44, -0.23, 0.07), Vector3(0.51, -0.52, 0.32), 0.20, 0.17, soot)
	var guard := Node3D.new()
	guard.name = "OffsetGuard"
	arm.add_child(guard)
	guard.position = Vector3(0.45, -0.57, 0.34)
	guard.rotation = Vector3(-0.12, -0.21, -0.14)
	_profile(guard, Vector3.ZERO, [
		Vector3(0.27, -0.63, 0.16), Vector3(0.48, -0.42, 0.22), Vector3(0.51, 0.28, 0.235),
		Vector3(0.39, 0.61, 0.17), Vector3(0.18, 0.69, 0.12)
	], 8, brass, PI / 8)
	_profile(guard, Vector3(0, 0, 0.10), [
		Vector3(0.19, -0.54, 0.10), Vector3(0.40, -0.38, 0.14), Vector3(0.43, 0.27, 0.15),
		Vector3(0.31, 0.56, 0.11), Vector3(0.12, 0.63, 0.07)
	], 8, stone, PI / 8)
	_torus(guard, Vector3(0, 0.13, 0.251), 0.145, 0.185, bronze, 12)
	for offset in [-0.15, 0, 0.15]:
		_box(guard, Vector3(offset, 0.13, 0.245), Vector3(0.046, 0.55, 0.034), patina)
	_limb(guard, Vector3(-0.25, -0.30, 0.19), Vector3(0.22, 0.35, 0.23), 0.04, 0.034, brass, 5)
	_box(guard, Vector3(0, 0.13, 0.269), Vector3(0.047, 0.19, 0.022), amber, Vector3(0, 0, -0.05))

	var weapon := _arm(body, "RightArm", Vector3(-0.58, 2.24, -0.035))
	_limb(weapon, Vector3(0, 0.04, 0), Vector3(-0.36, -0.34, 0.045), 0.29, 0.18, stone)
	_limb(weapon, Vector3(-0.36, -0.325, 0.04), Vector3(-0.45, -0.68, 0.25), 0.175, 0.125, patina)
	_limb(weapon, Vector3(-0.405, -0.57, 0.21), Vector3(-0.61, -1.18, 0.33), 0.085, 0.107, brass)
	_profile(weapon, Vector3(-0.61, 0, 0.33), [
		Vector3(0.10, -1.49, 0.12), Vector3(0.26, -1.36, 0.24), Vector3(0.23, -1.13, 0.22),
		Vector3(0.116, -1.01, 0.11)
	], 8, bronze, PI / 8)
	_profile(weapon, Vector3(-0.61, 0, 0.33), [
		Vector3(0.25, -1.38, 0.23), Vector3(0.27, -1.34, 0.25), Vector3(0.26, -1.30, 0.24)
	], 8, brass, PI / 8)
	return root

static func lesser_enemy(variant_name: String) -> Node3D:
	var variant := variant_name.to_lower()
	if "chime" in variant or "talon" in variant:
		return _rook("talon" in variant)
	return _sentinel("sexton" in variant or "glass" in variant or "elite" in variant)

static func _rook(is_talon: bool) -> Node3D:
	var root := _rig("LeadTalon" if is_talon else "GutterChime")
	var body: Node3D = root.get_node("Body")
	var frame := _material("#43526a" if is_talon else "#557572", 0.86)
	var wing := _material("#657e96" if is_talon else "#91a692", 0.65, 0.18)
	var bronze := _material("#a97351", 0.53, 0.38)
	var dark := _material("#262f38", 0.8)
	var light := _material("#ffb84f" if is_talon else "#9be5bf", 0.58, 0.0, 0.74)
	for side in [-1, 1]:
		var x: float = side * 0.18
		_limb(body, Vector3(x, 0.61, -0.03), Vector3(x * 1.12, 0.14, 0.10), 0.08, 0.063, bronze)
		for talon in [-1, 0, 1]:
			_limb(body, Vector3(x * 1.12, 0.12, 0.06), Vector3(x + talon * 0.096, 0.028, 0.39), 0.054, 0.028, dark)
	_profile(body, Vector3.ZERO, [
		Vector3(0.19, 0.39, 0.22), Vector3(0.31, 0.68, 0.35),
		Vector3(0.30, 1.05, 0.38), Vector3(0.18, 1.25, 0.21)
	], 8, frame)
	_profile(body, Vector3(0, 0, 0.20), [
		Vector3(0.12, 1.08, 0.12), Vector3(0.235, 1.27, 0.22),
		Vector3(0.21, 1.53, 0.17), Vector3(0.09, 1.67, 0.10)
	], 8, wing, PI / 8)
	_limb(body, Vector3(0, 1.337, 0.33), Vector3(0, 1.205, 0.65), 0.13, 0.018, bronze, 5)
	for side in [-1, 1]:
		var pivot := _arm(body, "LeftArm" if side == 1 else "RightArm", Vector3(side * 0.25, 1.08, -0.08))
		_limb(pivot, Vector3.ZERO, Vector3(side * 0.46, 0.13, -0.10), 0.16, 0.12, frame, 7)
		for blade in range(4):
			var from := Vector3(side * (0.16 + blade * 0.095), 0.012 + blade * 0.035, -0.04 - blade * 0.02)
			var to := Vector3(side * (0.32 + blade * 0.12), -0.55 + blade * 0.15, -0.25 - blade * 0.06)
			_limb(pivot, from, to, 0.10, 0.022, wing, 5)
		_box(body, Vector3(side * 0.133, 1.397, 0.38), Vector3(0.12, 0.082, 0.04), dark, Vector3(0, side * 0.5, 0))
		_box(body, Vector3(side * 0.132, 1.400, 0.401), Vector3(0.071, 0.021, 0.019), light, Vector3(0, side * 0.5, 0))
	_torus(body, Vector3(0, 0.85, 0.353), 0.09, 0.128, bronze)
	if is_talon:
		root.scale = Vector3.ONE * 1.13
	return root

static func _sentinel(is_glass: bool) -> Node3D:
	var root := _rig("GlassSexton" if is_glass else "CorrodedBeadle")
	var body: Node3D = root.get_node("Body")
	var fabric := _material("#454356" if is_glass else "#354241", 0.93)
	var stone := _material("#5e5c79" if is_glass else "#71807a", 0.9)
	var plate := _material("#9497bf" if is_glass else "#af7b58", 0.53, 0.34)
	var inset := _material("#272839", 0.8)
	var light := _material("#d7a5f7" if is_glass else "#c9dd87", 0.50, 0.12, 0.77)
	for side in [-1, 1]:
		var x: float = side * 0.205
		var toe := 0.18 if side == 1 else -0.07
		_limb(body, Vector3(x, 0.83, -0.05), Vector3(x * 1.19, 0.12, toe), 0.13, 0.10, fabric)
		_profile(body, Vector3(x * 1.18, 0, toe + 0.092), [
			Vector3(0.15, 0, 0.205), Vector3(0.16, 0.12, 0.21), Vector3(0.115, 0.21, 0.114)
		], 8, stone, PI / 8)
	_profile(body, Vector3.ZERO, [
		Vector3(0.35, 0.45, 0.23), Vector3(0.26, 0.91, 0.24),
		Vector3(0.38, 1.50, 0.23), Vector3(0.27, 1.67, 0.19)
	], 8, fabric)
	_box(body, Vector3(0, 1.35, 0.224), Vector3(0.43, 0.34, 0.082), plate, Vector3(-0.12, 0, 0))
	_box(body, Vector3(0, 1.36, 0.273), Vector3(0.22, 0.061, 0.026), light, Vector3(-0.12, 0, 0))
	_profile(body, Vector3(0, 0, -0.016), [
		Vector3(0.10, 1.66, 0.14), Vector3(0.25, 1.84, 0.22), Vector3(0.24, 2.11, 0.19),
		Vector3(0.12, 2.30, 0.138), Vector3(0.046, 2.41, 0.06)
	], 8, stone, PI / 8)
	_box(body, Vector3(0, 1.996, 0.188), Vector3(0.29, 0.12, 0.057), inset)
	_box(body, Vector3(0, 1.994, 0.22), Vector3(0.18, 0.031, 0.018), light)
	var left := _arm(body, "LeftArm", Vector3(0.34, 1.48, 0))
	_limb(left, Vector3(0, 0.04, 0), Vector3(0.20, -0.28, 0.05), 0.18, 0.11, stone)
	_limb(left, Vector3(0.20, -0.28, 0.05), Vector3(0.22, -0.52, 0.25), 0.12, 0.1, fabric)
	_box(left, Vector3(0.21, -0.45, 0.26), Vector3(0.23, 0.30, 0.09), plate, Vector3(0.25, 0, -0.22))
	var right := _arm(body, "RightArm", Vector3(-0.34, 1.48, 0))
	_limb(right, Vector3(0, 0.04, 0), Vector3(-0.16, -0.28, 0.05), 0.17, 0.10, stone)
	_limb(right, Vector3(-0.16, -0.28, 0.05), Vector3(-0.25, -0.45, 0.29), 0.12, 0.11, plate)
	_limb(right, Vector3(-0.22, -1.20, 0.20), Vector3(-0.36, 0.60, 0.41), 0.042, 0.050, inset)
	if is_glass:
		_torus(right, Vector3(-0.36, 0.65, 0.44), 0.125, 0.166, plate)
		_limb(right, Vector3(-0.36, 0.50, 0.443), Vector3(-0.36, 0.80, 0.443), 0.046, 0.019, light, 5)
	else:
		_limb(right, Vector3(-0.36, 0.60, 0.27), Vector3(-0.37, 0.63, 0.55), 0.10, 0.13, plate, 8)
	return root

static func _rig(rig_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = rig_name
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	return root

static func _arm(body: Node3D, arm_name: String, at: Vector3) -> Node3D:
	var arm := Node3D.new()
	arm.name = arm_name
	body.add_child(arm)
	arm.position = at
	return arm

static func _material(tint: String, roughness: float, metalness: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = roughness
	material.metallic = metalness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = Color(tint)
		material.emission_energy_multiplier = glow
	return material

static func _mesh(host: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	host.add_child(instance)
	return instance

static func _box(host: Node3D, at: Vector3, dimensions: Vector3, material: Material,
		angles: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := _mesh(host, mesh, material)
	instance.position = at
	instance.rotation = angles

static func _limb(host: Node3D, start: Vector3, finish: Vector3, start_radius: float, finish_radius: float,
		material: Material, facets: int = 8) -> void:
	var mesh := CylinderMesh.new()
	var direction := finish - start
	mesh.height = direction.length()
	mesh.bottom_radius = start_radius
	mesh.top_radius = finish_radius
	mesh.radial_segments = facets
	var instance := _mesh(host, mesh, material)
	instance.position = (start + finish) * 0.5
	instance.quaternion = Quaternion(Vector3.UP, direction.normalized())

static func _torus(host: Node3D, at: Vector3, inner: float, outer: float,
		material: Material, facets: int = 10) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = facets
	mesh.ring_segments = 6
	var instance := _mesh(host, mesh, material)
	instance.position = at
	instance.rotation.x = PI / 2.0

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var flip := normal.dot(facing) > 0.0
	var vertices := [a, c, b] if flip else [a, b, c]
	for at in vertices:
		surface.set_normal(normal if flip else -normal)
		surface.add_vertex(at)

# Profiles use (x radius, height, z radius). Flat normals and explicitly
# outward winding give the armor and bell their broad planar facets.
static func _profile(host: Node3D, at: Vector3, rings: Array, facets: int, material: Material,
		phase: float = 0.0) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in range(facets):
		var angle := TAU * float(step) / facets + phase
		var next_angle := TAU * float(step + 1) / facets + phase
		var facing := Vector3(cos((angle + next_angle) * 0.5), 0, sin((angle + next_angle) * 0.5))
		for ring in range(rings.size() - 1):
			var a := _ring_point(rings[ring], angle)
			var b := _ring_point(rings[ring], next_angle)
			var c := _ring_point(rings[ring + 1], next_angle)
			var d := _ring_point(rings[ring + 1], angle)
			_triangle(surface, a, b, c, facing)
			_triangle(surface, a, c, d, facing)
		for cap in [0, rings.size() - 1]:
			var row: Vector3 = rings[cap]
			_triangle(surface, Vector3(0, row.y, 0), _ring_point(row, angle),
				_ring_point(row, next_angle), Vector3.DOWN if cap == 0 else Vector3.UP)
	var instance := _mesh(host, surface.commit(), material)
	instance.position = at

static func _ring_point(row: Vector3, angle: float) -> Vector3:
	return Vector3(row.x * cos(angle), row.y, row.z * sin(angle))

static func _cape(host: Node3D, outer: StandardMaterial3D, trim: Material) -> void:
	var cloth: StandardMaterial3D = outer.duplicate()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.vertex_color_use_as_albedo = true
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for panel in range(8):
		var angle := -1.78 + 3.56 * float(panel) / 8.0
		var next_angle := -1.78 + 3.56 * float(panel + 1) / 8.0
		var tint := Color(0.73, 0.86, 0.87) if panel % 2 == 0 else Color.WHITE
		surface.set_color(tint)
		for row in range(3):
			var a := _cloth_point(row, angle)
			var b := _cloth_point(row, next_angle)
			var c := _cloth_point(row + 1, next_angle)
			var d := _cloth_point(row + 1, angle)
			_triangle(surface, a, b, c, Vector3.FORWARD)
			_triangle(surface, a, c, d, Vector3.FORWARD)
		_limb(host, _cloth_point(3, angle), _cloth_point(3, next_angle), 0.009, 0.009, trim, 5)
	_mesh(host, surface.commit(), cloth)

static func _cloth_point(row: int, angle: float) -> Vector3:
	var width: float = [0.31, 0.40, 0.46, 0.49][row]
	var depth: float = [0.15, 0.24, 0.30, 0.37][row]
	var height: float = [1.76, 1.49, 0.81, 0.27][row]
	if row == 3:
		height += 0.08 * sin(angle * 4.2) + 0.065 * angle
	return Vector3(width * sin(angle), height, -0.12 - depth * cos(angle))
