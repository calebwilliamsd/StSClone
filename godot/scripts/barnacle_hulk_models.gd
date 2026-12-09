extends RefCounted

# Barnacle Hulk, a Tideworks elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A hunched hulk of salvaged hull plate grown over with barnacles, with a heavy
# anchor-fluke fist and a dragging net of weed. Barnacle cones are placed on a
# fixed pattern so the rig is identical every time it is built.
static func hulk() -> Node3D:
	var root := Meshes._rig("BarnacleHulk")
	var body: Node3D = root.get_node("Body")
	var plate := Meshes._weathered("#3f5a5c", "#162224", 0.6, 0.6, 10.0)
	var rust := Meshes._weathered("#7a4a2c", "#2c180c", 0.8, 0.3, 12.0)
	var shell := Meshes._weathered("#d8d2c0", "#7a7466", 0.8, 0.0, 14.0)
	var weed := Meshes._weathered("#2f5a3a", "#122417", 0.8, 0.0, 9.0)
	var glow := Meshes._material("#7fe0d0", 0.2, 0.0, 1.6)
	# Thick bowed legs.
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.30, 0.0, 0.05), Vector3(side * 0.36, 0.78, 0.0), 0.16, 0.20, plate, 8)
	# A humped torso leaning forward.
	Meshes._profile(body, Vector3(0, 0.74, 0), [
		Vector3(0.44, 0.0, 0.36), Vector3(0.56, 0.40, 0.46), Vector3(0.60, 0.80, 0.50), Vector3(0.46, 1.16, 0.42), Vector3(0.18, 1.34, 0.20)
	], 12, plate, PI / 12.0)
	Meshes._torus(body, Vector3(0, 1.10, 0), 0.52, 0.60, rust, 16)
	# Barnacle cones across the back and shoulders.
	for index in range(18):
		var angle := PI * 0.15 + index * 0.37
		var y := 1.05 + (index % 5) * 0.16
		var radius: float = 0.58 - abs(y - 1.4) * 0.35
		var at := Vector3(cos(angle) * radius, y, -abs(sin(angle)) * radius * 0.9)
		Meshes._limb(body, at, at + at.normalized() * 0.10 + Vector3(0, 0.03, 0), 0.06, 0.025, shell, 6)
	# A low head under the hump, with a single glowing porthole eye.
	var head := Meshes._head(body, 1.72)
	Meshes._profile(head, Vector3(0, 1.62, 0.30), [
		Vector3(0.20, 0.0, 0.18), Vector3(0.22, 0.14, 0.20), Vector3(0.16, 0.26, 0.14), Vector3(0.04, 0.30, 0.04)
	], 10, plate, 0.0)
	Meshes._torus(head, Vector3(0, 1.76, 0.48), 0.06, 0.10, rust, 12)
	Meshes._limb(head, Vector3(0, 1.76, 0.46), Vector3(0, 1.76, 0.50), 0.065, 0.065, glow, 10)
	# Left: a fist shaped from an anchor fluke.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.62, 1.60, 0.10))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.14, -0.70, 0.26), 0.14, 0.12, plate, 8)
	Meshes._box(left, Vector3(0.16, -0.86, 0.30), Vector3(0.40, 0.22, 0.30), rust)
	Meshes._box(left, Vector3(0.16, -1.00, 0.30), Vector3(0.52, 0.06, 0.14), rust, Vector3(0, 0, 0.0))
	# Right: a long arm trailing a net of weed.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.62, 1.60, 0.10))
	var hand := Vector3(-0.16, -0.80, 0.22)
	Meshes._limb(right, Vector3.ZERO, hand, 0.13, 0.10, plate, 8)
	for strand in range(5):
		var x := -0.10 + strand * 0.05
		Meshes._limb(right, hand + Vector3(x - 0.05, 0, 0), hand + Vector3(x * 1.6 - 0.05, -0.60 - (strand % 2) * 0.10, 0.06), 0.02, 0.01, weed, 4)
	return root
