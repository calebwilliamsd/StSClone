extends RefCounted

# Dirge Mourners, a Mute Belfry ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A gaunt mourner in a long hooded robe, carrying a small handbell.
# `variant` changes the robe colour and the hood or veil shape.
static func mourner(variant: int) -> Node3D:
	var names := ["HollowMourner", "VeiledMourner", "AshenMourner"]
	var root := Meshes._rig(names[variant % 3])
	var body: Node3D = root.get_node("Body")
	var robes := [["#3a3645", "#16141c"], ["#2a2c3a", "#101118"], ["#5a5650", "#25231f"]]
	var robe := Meshes._weathered(robes[variant % 3][0], robes[variant % 3][1], 0.9, 0.0, 12.0)
	var trim := Meshes._weathered("#8a7d64", "#3e3628", 0.7, 0.1, 13.0)
	var skin := Meshes._weathered("#c9c0b4", "#6e665c", 0.7, 0.0, 14.0)
	var bronze := Meshes._weathered("#b08a52", "#4e3a1e", 0.35, 0.8, 10.0)
	var tear := Meshes._material("#a8c8ff", 0.2, 0.0, 1.4)
	# A long robe that pools on the floor, narrowing to stooped shoulders.
	Meshes._profile(body, Vector3(0, 0.0, 0), [
		Vector3(0.40, 0.0, 0.36), Vector3(0.34, 0.50, 0.30), Vector3(0.28, 1.10, 0.24),
		Vector3(0.32, 1.50, 0.26), Vector3(0.18, 1.70, 0.16)
	], 11, robe, PI / 11.0)
	Meshes._torus(body, Vector3(0, 0.04, 0), 0.36, 0.42, trim, 18)
	var head := Meshes._head(body, 1.86)
	Meshes._profile(head, Vector3(0, 1.72, 0.06), [
		Vector3(0.12, 0.0, 0.12), Vector3(0.13, 0.14, 0.14), Vector3(0.09, 0.26, 0.10), Vector3(0.02, 0.30, 0.03)
	], 9, skin, 0.0)
	if variant % 3 == 1:
		# A long veil hangs to the chest.
		Meshes._profile(head, Vector3(0, 1.40, 0.04), [
			Vector3(0.20, 0.0, 0.20), Vector3(0.18, 0.30, 0.18), Vector3(0.17, 0.56, 0.17), Vector3(0.10, 0.66, 0.10)
		], 12, robe, 0.0)
	else:
		# A deep pointed hood.
		Meshes._profile(head, Vector3(0, 1.68, -0.02), [
			Vector3(0.20, 0.0, 0.20), Vector3(0.21, 0.20, 0.21), Vector3(0.16, 0.38, 0.16), Vector3(0.03, 0.58 + variant * 0.06, -0.06)
		], 10, robe, 0.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.05, 1.82, 0.16), Vector3(0.02, 0.10, 0.01), tear)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.28, 1.56, 0.02))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.06, -0.40, 0.14), 0.08, 0.07, robe, 7)
	Meshes._limb(left, Vector3(0.06, -0.40, 0.14), Vector3(0.06, -0.52, 0.20), 0.04, 0.03, skin, 6)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.28, 1.56, 0.02))
	var hand := Vector3(-0.06, -0.48, 0.20)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.06, -0.36, 0.14), 0.08, 0.07, robe, 7)
	Meshes._limb(right, Vector3(-0.06, -0.36, 0.14), hand, 0.04, 0.03, skin, 6)
	# The handbell, hanging mouth-down from its grip.
	Meshes._limb(right, hand, hand + Vector3(0, -0.12, 0), 0.015, 0.015, trim, 5)
	Meshes._profile(right, hand + Vector3(0, -0.32, 0), [
		Vector3(0.11, 0.0, 0.11), Vector3(0.09, 0.06, 0.09), Vector3(0.06, 0.16, 0.06), Vector3(0.02, 0.20, 0.02)
	], 12, bronze, 0.0)
	return root
