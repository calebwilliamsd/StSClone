extends RefCounted

# Kiln Sappers, a Kilnward ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A lean demolition worker in a soot apron and goggled hood, with a pick in one
# hand and a coil of fuse cord on the shoulder.
static func sapper() -> Node3D:
	var root := Meshes._rig("KilnSapper")
	var body: Node3D = root.get_node("Body")
	var leather := Meshes._weathered("#5a4334", "#2a1f19", 0.85, 0.02, 11.5)
	var apron := Meshes._weathered("#3b3632", "#1b1816", 0.92, 0.0, 13.0)
	var iron := Meshes._weathered("#5d5a58", "#262424", 0.55, 0.72, 9.0)
	var cord := Meshes._material("#b08a52", 0.9, 0.0)
	var lens := Meshes._material("#ffb064", 0.2, 0.1, 1.3)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.18, 0.08, 0.05), Vector3(0.20, 0.16, 0.34), iron)
		Meshes._limb(body, Vector3(side * 0.18, 0.14, 0.0), Vector3(side * 0.16, 0.86, 0.0), 0.11, 0.13, leather, 9)
	Meshes._profile(body, Vector3(0, 0.82, 0), [
		Vector3(0.28, 0.0, 0.22), Vector3(0.34, 0.30, 0.26), Vector3(0.38, 0.62, 0.28),
		Vector3(0.30, 0.82, 0.24), Vector3(0.14, 0.90, 0.12)
	], 12, leather, PI / 12.0)
	Meshes._plaque(body, Vector3(0, 1.12, 0.27), PackedVector2Array([
		Vector2(-0.22, 0.40), Vector2(0.22, 0.40), Vector2(0.27, -0.42), Vector2(-0.27, -0.42)
	]), 0.03, apron)
	# Fuse cord coiled over the left shoulder and down across the chest.
	Meshes._torus(body, Vector3(0.24, 1.56, 0.0), 0.14, 0.19, cord, 14)
	Meshes._limb(body, Vector3(0.22, 1.50, 0.18), Vector3(-0.24, 0.98, 0.30), 0.018, 0.018, cord, 6)
	var head := Meshes._head(body, 1.74)
	Meshes._profile(head, Vector3(0, 1.70, 0), [
		Vector3(0.18, 0.0, 0.18), Vector3(0.22, 0.14, 0.22), Vector3(0.21, 0.30, 0.21), Vector3(0.10, 0.42, 0.10)
	], 12, apron, PI / 12.0)
	for side in [-1, 1]:
		Meshes._torus(head, Vector3(side * 0.08, 1.90, 0.20), 0.035, 0.06, iron, 10)
		Meshes._limb(head, Vector3(side * 0.08, 1.90, 0.19), Vector3(side * 0.08, 1.90, 0.22), 0.04, 0.04, lens, 10)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.36, 1.52, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.10, -0.34, 0.12), 0.10, 0.08, leather, 8)
	Meshes._limb(left, Vector3(0.10, -0.34, 0.12), Vector3(0.08, -0.62, 0.28), 0.08, 0.07, leather, 8)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.36, 1.52, 0.0))
	var hand := Vector3(-0.14, -0.58, 0.30)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.12, -0.32, 0.12), 0.10, 0.08, leather, 8)
	Meshes._limb(right, Vector3(-0.12, -0.32, 0.12), hand, 0.08, 0.07, leather, 8)
	# A short pick with a heavy iron head.
	var top := hand + Vector3(0, 0.58, 0.10)
	Meshes._limb(right, hand + Vector3(0, -0.18, -0.03), top, 0.028, 0.028, leather, 6)
	Meshes._limb(right, top + Vector3(-0.22, -0.06, 0), top + Vector3(0.22, -0.02, 0), 0.04, 0.012, iron, 6)
	return root

# A squat clay-and-iron charge on three stubby legs, banded with straps, with a
# glowing slag core showing through vents and a lit fuse curling from the top.
static func bomb() -> Node3D:
	var root := Meshes._rig("SlagBomb")
	var body: Node3D = root.get_node("Body")
	var clay := Meshes._weathered("#7a5a44", "#3a2a20", 0.9, 0.0, 10.0)
	var iron := Meshes._weathered("#4f4c4a", "#201e1d", 0.5, 0.75, 8.5)
	var core := Meshes._material("#ff7a2e", 0.3, 0.0, 2.2)
	var cord := Meshes._material("#b08a52", 0.9, 0.0)
	for leg in range(3):
		var angle := float(leg) * TAU / 3.0 + 0.5
		var foot := Vector3(sin(angle) * 0.42, 0.0, cos(angle) * 0.42)
		Meshes._limb(body, foot + Vector3(0, 0.04, 0), foot * 0.6 + Vector3(0, 0.40, 0), 0.06, 0.08, iron, 6)
	Meshes._profile(body, Vector3(0, 0.30, 0), [
		Vector3(0.30, 0.0, 0.30), Vector3(0.50, 0.18, 0.50), Vector3(0.56, 0.46, 0.56),
		Vector3(0.50, 0.74, 0.50), Vector3(0.30, 0.92, 0.30), Vector3(0.14, 0.98, 0.14)
	], 14, clay, PI / 14.0)
	for band in [0.52, 0.86]:
		Meshes._torus(body, Vector3(0, band, 0), 0.52, 0.58, iron, 16)
	# Glowing vents around the belly.
	var vents := Meshes._arm(body, "Core", Vector3(0, 0.76, 0))
	for vent in range(6):
		var angle := float(vent) * TAU / 6.0
		Meshes._box(vents, Vector3(sin(angle) * 0.555, 0.0, cos(angle) * 0.555), Vector3(0.08, 0.20, 0.04), core,
			Vector3(0, angle, 0))
	# The fuse: a short iron collar and a curling cord ending in a spark marker.
	Meshes._limb(body, Vector3(0, 1.24, 0), Vector3(0, 1.36, 0), 0.08, 0.08, iron, 10)
	var fuse := Meshes._arm(body, "Fuse", Vector3(0, 1.36, 0))
	var points := [Vector3.ZERO, Vector3(0.06, 0.14, 0.04), Vector3(0.14, 0.24, 0.10), Vector3(0.24, 0.28, 0.16)]
	for step in range(points.size() - 1):
		Meshes._limb(fuse, points[step], points[step + 1], 0.022, 0.02, cord, 6)
	# Pose rigs expect two arms: on the bomb they are carrying handles.
	for side in [-1, 1]:
		var handle := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.56, 0.98, 0))
		Meshes._torus(handle, Vector3(side * 0.06, 0, 0), 0.06, 0.09, iron, 10)
	var spark := Marker3D.new()
	spark.name = "Spark"
	fuse.add_child(spark)
	spark.position = points.back()
	return root
