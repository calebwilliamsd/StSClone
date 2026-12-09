extends RefCounted

# Mimic Pool, a Tideworks ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A crab-like brine creature under a domed shell of mirror-bright plates. A round
# mirror on its front glows in the colour of the card type it is copying.
static func mimic() -> Node3D:
	var root := Meshes._rig("BrineMimic")
	var body: Node3D = root.get_node("Body")
	var shell := Meshes._weathered("#5f7a84", "#26363c", 0.32, 0.6, 8.0)
	var flesh := Meshes._weathered("#b67a6a", "#5a3530", 0.75, 0.0, 12.0)
	var barnacle := Meshes._weathered("#d8d2bf", "#8a826c", 0.85, 0.0, 15.0)
	var eye := Meshes._material("#f4f0d8", 0.2, 0.0, 1.0)
	# Six jointed legs splayed under the shell.
	for leg in range(6):
		var side := -1 if leg < 3 else 1
		var angle := (float(leg % 3) - 1.0) * 0.55
		var hip := Vector3(side * 0.40, 0.46, sin(angle) * 0.36)
		var knee := Vector3(side * 0.78, 0.58, sin(angle) * 0.62)
		var foot := Vector3(side * 0.92, 0.02, sin(angle) * 0.78)
		Meshes._limb(body, hip, knee, 0.06, 0.05, flesh, 7)
		Meshes._limb(body, knee, foot, 0.05, 0.02, flesh, 7)
	# The domed shell, made of faceted mirror plates with a barnacle crust.
	Meshes._profile(body, Vector3(0, 0.34, 0), [
		Vector3(0.66, 0.0, 0.58), Vector3(0.72, 0.18, 0.64), Vector3(0.66, 0.42, 0.58),
		Vector3(0.46, 0.66, 0.40), Vector3(0.18, 0.80, 0.16), Vector3(0.02, 0.84, 0.02)
	], 9, shell, PI / 9.0)
	for crust in range(7):
		var angle := float(crust) * TAU / 7.0
		Meshes._profile(body, Vector3(sin(angle) * 0.42, 0.92, cos(angle) * 0.38), [
			Vector3(0.07, 0.0, 0.07), Vector3(0.06, 0.06, 0.06), Vector3(0.03, 0.08, 0.03)
		], 6, barnacle, 0.0)
	# Eye stalks and the copying mirror on the front.
	var head := Meshes._head(body, 0.80)
	for side in [-1, 1]:
		Meshes._limb(head, Vector3(side * 0.16, 0.70, 0.50), Vector3(side * 0.22, 1.02, 0.56), 0.03, 0.025, flesh, 6)
		Meshes._limb(head, Vector3(side * 0.22, 1.04, 0.56), Vector3(side * 0.22, 1.08, 0.58), 0.05, 0.05, eye, 8)
	var mirror := Meshes._arm(body, "Mirror", Vector3(0, 0.66, 0.60))
	mirror.rotation.x = PI / 2.0 - 0.25
	Meshes._torus(mirror, Vector3.ZERO, 0.20, 0.25, barnacle, 16)
	# Two claws: the arms the pose rig animates.
	for side in [-1, 1]:
		var claw := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.50, 0.62, 0.40))
		Meshes._limb(claw, Vector3.ZERO, Vector3(side * 0.22, 0.10, 0.30), 0.07, 0.06, flesh, 7)
		Meshes._profile(claw, Vector3(side * 0.26, 0.04, 0.40), [
			Vector3(0.10, 0.0, 0.08), Vector3(0.14, 0.10, 0.10), Vector3(0.10, 0.20, 0.08), Vector3(0.02, 0.26, 0.02)
		], 8, shell, 0.0)
		Meshes._limb(claw, Vector3(side * 0.26, 0.14, 0.46), Vector3(side * 0.30, 0.04, 0.64), 0.04, 0.01, shell, 6)
	return root

# A tall stooped figure grown over with kelp, with a hooked whalebone arm and a
# lantern of trapped bioluminescence hanging from its ribs.
static func lurker() -> Node3D:
	var root := Meshes._rig("KelpLurker")
	var body: Node3D = root.get_node("Body")
	var kelp := Meshes._weathered("#3e6a45", "#1c3320", 0.8, 0.0, 11.0)
	var dark := Meshes._weathered("#2d4a36", "#132018", 0.85, 0.0, 12.0)
	var bone := Meshes._weathered("#d6cdb4", "#857c64", 0.7, 0.0, 13.0)
	var glow := Meshes._material("#7ff0d0", 0.2, 0.0, 1.6)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.16, 0.02, 0.0), Vector3(side * 0.14, 0.90, 0.0), 0.09, 0.12, dark, 8)
	# A drooping kelp mantle over a narrow trunk.
	Meshes._profile(body, Vector3(0, 0.84, 0), [
		Vector3(0.30, 0.0, 0.24), Vector3(0.34, 0.50, 0.26), Vector3(0.40, 0.92, 0.30),
		Vector3(0.28, 1.12, 0.24), Vector3(0.12, 1.20, 0.12)
	], 10, kelp, PI / 10.0)
	for strand in range(9):
		var angle := float(strand) * TAU / 9.0
		var top := Vector3(sin(angle) * 0.36, 1.70, cos(angle) * 0.28)
		Meshes._limb(body, top, top * Vector3(1.25, 0.0, 1.25) + Vector3(0, 0.70 + (strand % 3) * 0.12, 0), 0.04, 0.015, kelp, 5)
	var lamp := Meshes._arm(body, "Lamp", Vector3(0.10, 1.20, 0.30))
	Meshes._limb(lamp, Vector3(0, 0.10, 0), Vector3(0, -0.08, 0), 0.008, 0.008, bone, 4)
	Meshes._profile(lamp, Vector3(0, -0.26, 0), [
		Vector3(0.05, 0.0, 0.05), Vector3(0.09, 0.08, 0.09), Vector3(0.06, 0.18, 0.06)
	], 8, glow, 0.0)
	var head := Meshes._head(body, 2.02)
	Meshes._profile(head, Vector3(0, 1.96, 0.06), [
		Vector3(0.14, 0.0, 0.16), Vector3(0.18, 0.14, 0.20), Vector3(0.12, 0.30, 0.16), Vector3(0.03, 0.38, 0.05)
	], 8, bone, PI / 8.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.06, 2.12, 0.20), Vector3(0.04, 0.02, 0.02), glow)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.34, 1.82, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.12, -0.40, 0.08), 0.07, 0.06, dark, 7)
	Meshes._limb(left, Vector3(0.12, -0.40, 0.08), Vector3(0.14, -0.78, 0.18), 0.06, 0.05, dark, 7)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.34, 1.82, 0.0))
	var hand := Vector3(-0.18, -0.70, 0.30)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.14, -0.36, 0.12), 0.07, 0.06, dark, 7)
	Meshes._limb(right, Vector3(-0.14, -0.36, 0.12), hand, 0.06, 0.05, dark, 7)
	# A long whalebone hook.
	var points := [hand, hand + Vector3(-0.02, -0.34, 0.06), hand + Vector3(0.04, -0.52, 0.18),
		hand + Vector3(0.12, -0.46, 0.30)]
	for step in range(points.size() - 1):
		Meshes._limb(right, points[step], points[step + 1], 0.04 - step * 0.01, 0.03 - step * 0.01, bone, 6)
	return root
