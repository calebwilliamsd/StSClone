extends RefCounted

# Brine Leeches, a Tideworks ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A coiled eel-like leech in rusted segment rings. Its front rears up into a
# round lamprey mouth ringed with teeth, with gill slits that glow when it feeds.
static func leech() -> Node3D:
	var root := Meshes._rig("BrineLeech")
	var body: Node3D = root.get_node("Body")
	var hide := Meshes._weathered("#4f6a63", "#25332f", 0.62, 0.08, 10.5)
	var belly := Meshes._weathered("#a9a08a", "#5c5848", 0.7, 0.0, 13.0)
	var rust := Meshes._weathered("#9a5a3a", "#4a2c21", 0.55, 0.45, 8.0)
	var tooth := Meshes._material("#e9e2cf", 0.35, 0.05)
	var gill := Meshes._material("#ff7f6e", 0.3, 0.0, 1.4)
	var maw := Meshes._material("#2a0f12", 0.8, 0.0)
	# The coil on the floor: a spiral of tapering segments.
	var points := []
	for step in range(14):
		var t := float(step) / 13.0
		var angle := t * TAU * 1.15 + 0.6
		var radius := 0.62 - t * 0.38
		points.append(Vector3(cos(angle) * radius, 0.16 + t * 0.10, sin(angle) * radius - 0.10))
	for step in range(points.size() - 1):
		var thick := 0.20 - float(step) * 0.008
		Meshes._limb(body, points[step], points[step + 1], thick, thick - 0.008, hide, 10)
		if step % 2 == 0:
			Meshes._torus(body, points[step], thick * 0.92, thick * 1.12, rust, 10)
	# The rearing neck rises from the front of the coil.
	var neck := Meshes._arm(body, "Neck", Vector3(0.0, 0.22, 0.48))
	var joints := [Vector3.ZERO, Vector3(0.0, 0.42, 0.02), Vector3(0.0, 0.80, 0.10), Vector3(0.0, 1.08, 0.26)]
	for step in range(joints.size() - 1):
		var radius := 0.22 - step * 0.015
		Meshes._limb(neck, joints[step], joints[step + 1], radius, radius - 0.015, hide, 12)
		Meshes._box(neck, (joints[step] + joints[step + 1]) * 0.5 + Vector3(0, 0, 0.17), Vector3(0.18, 0.34, 0.06), belly)
		Meshes._torus(neck, joints[step + 1], radius * 0.9, radius * 1.1, rust, 12)
	# Three glowing gill slits on each side of the neck.
	for side in [-1, 1]:
		for slit in range(3):
			Meshes._box(neck, Vector3(side * 0.19, 0.50 + slit * 0.10, 0.04), Vector3(0.02, 0.03, 0.14), gill)
	# The round mouth faces the player, a dark disc rimmed by rows of teeth.
	var mouth_at := Vector3(0.0, 1.18, 0.36)
	Meshes._profile(neck, mouth_at - Vector3(0, 0, 0.12), [
		Vector3(0.21, 0.0, 0.21), Vector3(0.25, 0.10, 0.25), Vector3(0.24, 0.16, 0.24)
	], 14, hide, PI / 14.0)
	var disc := Meshes._arm(neck, "MouthDisc", mouth_at)
	disc.rotation.x = PI / 2.0
	Meshes._limb(disc, Vector3(0, -0.01, 0), Vector3(0, 0.02, 0), 0.20, 0.20, maw, 16)
	for row in range(2):
		var ring_radius := 0.17 - row * 0.07
		var count := 12 - row * 4
		for index in range(count):
			var angle := float(index) * TAU / count + row * 0.2
			var at := Vector3(cos(angle) * ring_radius, 0.04, sin(angle) * ring_radius)
			Meshes._limb(disc, at, at * 0.7 + Vector3(0, 0.07, 0), 0.022, 0.004, tooth, 5)
	# Pose rigs expect two arms: on the Leech they are side fins at the base of the neck.
	for side in [-1, 1]:
		var fin := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.22, 0.46, 0.50))
		Meshes._plaque(fin, Vector3(side * 0.10, 0.0, 0.0), PackedVector2Array([
			Vector2(0.0, 0.10), Vector2(side * 0.22, 0.02), Vector2(side * 0.16, -0.12), Vector2(0.0, -0.08)
		]), 0.02, rust)
	var marker := Marker3D.new()
	marker.name = "Mouth"
	neck.add_child(marker)
	marker.position = mouth_at + Vector3(0, 0, 0.08)
	return root

# A hunched salvage diver in a rusted helmet with a round brass window, a weighted
# belt and a long grappling hook. Its window glows with brine light.
static func drudge() -> Node3D:
	var root := Meshes._rig("WrackDrudge")
	var body: Node3D = root.get_node("Body")
	var canvas := Meshes._weathered("#6c6a55", "#36352a", 0.9, 0.0, 12.0)
	var brass := Meshes._weathered("#b8904f", "#5d4a30", 0.4, 0.7, 8.5)
	var iron := Meshes._weathered("#545b61", "#23272b", 0.58, 0.72, 9.5)
	var kelp := Meshes._material("#3f6a3e", 0.8, 0.0)
	var window := Meshes._material("#8fe6d4", 0.15, 0.1, 1.2)
	# Heavy boots and squat legs.
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.24, 0.10, 0.06), Vector3(0.26, 0.20, 0.40), iron)
		Meshes._limb(body, Vector3(side * 0.24, 0.18, 0.0), Vector3(side * 0.22, 0.78, 0.0), 0.15, 0.17, canvas, 10)
	# The suit: a broad barrel torso with a riveted collar and weight belt.
	Meshes._profile(body, Vector3(0, 0.74, 0), [
		Vector3(0.40, 0.0, 0.34), Vector3(0.50, 0.30, 0.42), Vector3(0.52, 0.66, 0.44),
		Vector3(0.44, 0.92, 0.38), Vector3(0.30, 1.02, 0.28)
	], 14, canvas, PI / 14.0)
	Meshes._torus(body, Vector3(0, 0.82, 0), 0.40, 0.50, iron, 16)
	for weight in range(4):
		var angle := -0.9 + weight * 0.6
		Meshes._box(body, Vector3(sin(angle) * 0.48, 0.80, cos(angle) * 0.42), Vector3(0.14, 0.18, 0.08), iron,
			Vector3(0, angle, 0))
	Meshes._torus(body, Vector3(0, 1.74, 0), 0.28, 0.38, brass, 16)
	# Kelp strands caught on the shoulders.
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.40, 1.62, 0.10), Vector3(side * 0.46, 1.10, 0.30), 0.025, 0.012, kelp, 5)
	var head := Meshes._head(body, 1.80)
	Meshes._profile(head, Vector3(0, 1.74, 0), [
		Vector3(0.28, 0.0, 0.28), Vector3(0.33, 0.16, 0.33), Vector3(0.32, 0.38, 0.32),
		Vector3(0.22, 0.54, 0.22), Vector3(0.06, 0.60, 0.06)
	], 16, brass, PI / 16.0)
	Meshes._torus(head, Vector3(0, 2.0, 0.30), 0.13, 0.18, brass, 16)
	var face := Meshes._arm(head, "Window", Vector3(0, 2.0, 0.31))
	face.rotation.x = PI / 2.0
	Meshes._limb(face, Vector3(0, -0.01, 0), Vector3(0, 0.01, 0), 0.14, 0.14, window, 16)
	for side in [-1, 1]:
		Meshes._limb(head, Vector3(side * 0.30, 1.98, 0.0), Vector3(side * 0.36, 1.98, 0.0), 0.08, 0.08, brass, 10)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.50, 1.56, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.16, -0.40, 0.18), 0.14, 0.12, canvas, 9)
	Meshes._limb(left, Vector3(0.16, -0.40, 0.18), Vector3(0.12, -0.70, 0.36), 0.12, 0.10, canvas, 9)
	Meshes._box(left, Vector3(0.12, -0.78, 0.38), Vector3(0.18, 0.16, 0.16), iron)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.50, 1.56, 0.0))
	var hand := Vector3(-0.20, -0.62, 0.36)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.18, -0.36, 0.14), 0.14, 0.12, canvas, 9)
	Meshes._limb(right, Vector3(-0.18, -0.36, 0.14), hand, 0.12, 0.10, canvas, 9)
	Meshes._box(right, hand + Vector3(0, -0.06, 0), Vector3(0.18, 0.16, 0.16), iron)
	# A grappling hook on a long iron shaft, its curved tines raised.
	var tip := hand + Vector3(0.0, 0.92, 0.26)
	Meshes._limb(right, hand + Vector3(0, -0.40, -0.08), tip, 0.035, 0.035, iron, 8)
	for tine in range(3):
		var angle := float(tine) * TAU / 3.0
		var out := Vector3(cos(angle) * 0.16, -0.10, sin(angle) * 0.16)
		Meshes._limb(right, tip, tip + out, 0.03, 0.022, iron, 6)
		Meshes._limb(right, tip + out, tip + out * 1.15 + Vector3(0, -0.14, 0), 0.022, 0.006, iron, 6)
	return root
