extends RefCounted

# Reef Shellbacks, a late Tideworks ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A squat upright creature hunched under a ridged reef shell that covers its back
# and shoulders, with a coral crest and two heavy, plated forearms.
static func shellback() -> Node3D:
	var root := Meshes._rig("Shellback")
	var body: Node3D = root.get_node("Body")
	var hide := Meshes._weathered("#566a62", "#253530", 0.8, 0.0, 11.0)
	var shell := Meshes._weathered("#a28f6e", "#4c3f2c", 0.55, 0.15, 7.0)
	var coral := Meshes._weathered("#d0705c", "#6e3028", 0.7, 0.0, 12.0)
	var eye := Meshes._material("#ffe39a", 0.2, 0.0, 1.4)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.24, 0.02, 0.04), Vector3(side * 0.26, 0.70, 0.0), 0.12, 0.16, hide, 8)
		Meshes._box(body, Vector3(side * 0.24, 0.05, 0.12), Vector3(0.24, 0.10, 0.34), shell)
	Meshes._profile(body, Vector3(0, 0.66, 0.04), [
		Vector3(0.40, 0.0, 0.34), Vector3(0.46, 0.40, 0.38), Vector3(0.40, 0.78, 0.34), Vector3(0.20, 0.92, 0.20)
	], 10, hide, PI / 10.0)
	# The reef shell: a broad dome on the back with raised ridges and plates.
	Meshes._profile(body, Vector3(0, 0.80, -0.20), [
		Vector3(0.62, 0.0, 0.48), Vector3(0.70, 0.30, 0.56), Vector3(0.62, 0.66, 0.50),
		Vector3(0.40, 0.92, 0.34), Vector3(0.10, 1.02, 0.08)
	], 9, shell, PI / 9.0)
	for ridge in range(5):
		var x := (ridge - 2) * 0.22
		Meshes._box(body, Vector3(x, 1.56 - absf(x) * 0.5, -0.20), Vector3(0.08, 0.16, 0.70), shell)
	for branch in range(5):
		var base := Vector3((branch - 2) * 0.14, 1.78 - absf(branch - 2) * 0.08, -0.24)
		Meshes._limb(body, base, base + Vector3((branch - 2) * 0.06, 0.24 + (branch % 2) * 0.10, -0.04), 0.035, 0.015, coral, 5)
	var head := Meshes._head(body, 1.52)
	Meshes._profile(head, Vector3(0, 1.40, 0.30), [
		Vector3(0.16, 0.0, 0.14), Vector3(0.18, 0.12, 0.18), Vector3(0.12, 0.24, 0.14), Vector3(0.02, 0.28, 0.04)
	], 9, hide, 0.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.08, 1.54, 0.46), Vector3(0.05, 0.03, 0.02), eye)
	for side in [-1, 1]:
		var arm := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.50, 1.38, 0.06))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.10, -0.40, 0.14), 0.11, 0.10, hide, 7)
		# A plated forearm that ends in a blunt shell club.
		Meshes._profile(arm, Vector3(side * 0.10, -0.86, 0.20), [
			Vector3(0.12, 0.0, 0.12), Vector3(0.18, 0.22, 0.16), Vector3(0.16, 0.44, 0.14), Vector3(0.10, 0.50, 0.10)
		], 8, shell, 0.0)
	return root

# A slim, fast eel-like fish standing on curled fins, with a long needle snout.
static func darter() -> Node3D:
	var root := Meshes._rig("ReefDarter")
	var body: Node3D = root.get_node("Body")
	var scales := Meshes._weathered("#3c8aa0", "#173c48", 0.45, 0.2, 9.0)
	var belly := Meshes._weathered("#d6e2d4", "#7c8a7c", 0.6, 0.0, 12.0)
	var fin := Meshes._weathered("#e0a23e", "#7a5418", 0.6, 0.0, 10.0)
	var eye := Meshes._material("#10181c", 0.1, 0.0, 0.0)
	# A curled tail resting on the floor, rising into an upright body.
	var points := [Vector3(0.30, 0.10, -0.40), Vector3(0.0, 0.08, -0.52), Vector3(-0.18, 0.20, -0.30),
		Vector3(-0.06, 0.50, -0.10), Vector3(0, 0.96, 0.0), Vector3(0, 1.40, 0.06)]
	for step in range(points.size() - 1):
		Meshes._limb(body, points[step], points[step + 1], 0.06 + step * 0.03, 0.08 + step * 0.03, scales, 9)
	Meshes._limb(body, Vector3(0, 0.70, 0.12), Vector3(0, 1.30, 0.16), 0.10, 0.12, belly, 8)
	Meshes._box(body, Vector3(0.30, 0.10, -0.42), Vector3(0.02, 0.22, 0.20), fin, Vector3(0, 0.6, 0))
	for spine in range(4):
		Meshes._box(body, Vector3(0, 0.90 + spine * 0.16, -0.16), Vector3(0.02, 0.16, 0.10), fin)
	var head := Meshes._head(body, 1.56)
	Meshes._profile(head, Vector3(0, 1.44, 0.06), [
		Vector3(0.14, 0.0, 0.16), Vector3(0.16, 0.12, 0.20), Vector3(0.10, 0.24, 0.16), Vector3(0.02, 0.28, 0.04)
	], 9, scales, 0.0)
	Meshes._limb(head, Vector3(0, 1.56, 0.24), Vector3(0, 1.52, 0.66), 0.05, 0.008, belly, 6)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.13, 1.60, 0.14), Vector3(0.02, 0.06, 0.06), eye)
		var arm := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.16, 1.20, 0.10))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.16, -0.24, 0.16), 0.04, 0.02, fin, 6)
		Meshes._box(arm, Vector3(side * 0.20, -0.26, 0.20), Vector3(0.02, 0.18, 0.14), fin)
	return root
