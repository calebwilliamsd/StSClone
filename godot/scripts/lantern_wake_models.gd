extends RefCounted

# Lantern Wake, a late Mute Belfry ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A drifting shroud with a caged lantern for a head. The flame inside is the
# "Flame" node, which the stage dims and swells while a Lull is coming.
static func lantern() -> Node3D:
	var root := Meshes._rig("LullLantern")
	var body: Node3D = root.get_node("Body")
	var shroud := Meshes._weathered("#5a5468", "#26232e", 0.9, 0.0, 12.0)
	var hem := Meshes._weathered("#3c3846", "#1a1820", 0.9, 0.0, 14.0)
	var brass := Meshes._weathered("#a5844c", "#4d3b20", 0.4, 0.75, 10.0)
	var glass := Meshes._material("#e8d9a8", 0.1, 0.0, 0.4)
	# A tattered shroud tapering to a ragged hem that never touches the floor.
	Meshes._profile(body, Vector3(0, 0.30, 0), [
		Vector3(0.40, 0.0, 0.36), Vector3(0.44, 0.30, 0.40), Vector3(0.36, 0.80, 0.32),
		Vector3(0.28, 1.20, 0.26), Vector3(0.20, 1.40, 0.18)
	], 11, shroud, PI / 11.0)
	for strip in range(8):
		var angle := float(strip) * TAU / 8.0
		var top := Vector3(sin(angle) * 0.40, 0.36, cos(angle) * 0.36)
		Meshes._limb(body, top, top * Vector3(1.1, 0.0, 1.1) + Vector3(0, 0.10 + (strip % 3) * 0.05, 0), 0.06, 0.02, hem, 5)
	var head := Meshes._head(body, 1.86)
	# The cage: a brass cap, four ribs and a base ring around a glass chimney.
	Meshes._torus(head, Vector3(0, 1.74, 0), 0.18, 0.22, brass, 16)
	Meshes._torus(head, Vector3(0, 2.14, 0), 0.14, 0.18, brass, 16)
	for rib in range(4):
		var angle := float(rib) * TAU / 4.0 + PI / 4.0
		Meshes._limb(head, Vector3(sin(angle) * 0.20, 1.74, cos(angle) * 0.20),
			Vector3(sin(angle) * 0.16, 2.14, cos(angle) * 0.16), 0.02, 0.02, brass, 5)
	Meshes._profile(head, Vector3(0, 1.76, 0), [
		Vector3(0.14, 0.0, 0.14), Vector3(0.15, 0.20, 0.15), Vector3(0.11, 0.36, 0.11)
	], 12, glass, 0.0)
	Meshes._profile(head, Vector3(0, 2.14, 0), [
		Vector3(0.18, 0.0, 0.18), Vector3(0.10, 0.10, 0.10), Vector3(0.02, 0.20, 0.02)
	], 10, brass, 0.0)
	Meshes._limb(head, Vector3(0, 2.32, 0), Vector3(0, 2.46, 0), 0.04, 0.04, brass, 6)
	var flame := Meshes._arm(body, "Flame", Vector3(0, 1.92, 0))
	Meshes._profile(flame, Vector3.ZERO, [
		Vector3(0.06, 0.0, 0.06), Vector3(0.08, 0.08, 0.08), Vector3(0.04, 0.18, 0.04), Vector3(0.0, 0.24, 0.0)
	], 8, Meshes._material("#ffd27a", 0.3, 0.0, 2.6), 0.0)
	# Thin sleeves that end in long pale fingers.
	var pale := Meshes._weathered("#d8d0c2", "#8a8070", 0.7, 0.0, 14.0)
	for side in [-1, 1]:
		var arm := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.26, 1.54, 0.04))
		Meshes._limb(arm, Vector3.ZERO, Vector3(side * 0.16, -0.40, 0.14), 0.08, 0.05, shroud, 7)
		for finger in range(3):
			Meshes._limb(arm, Vector3(side * 0.16, -0.40, 0.14),
				Vector3(side * (0.16 + (finger - 1) * 0.04), -0.62, 0.20), 0.015, 0.006, pale, 4)
	return root

# A hulking pallbearer in a mourning coat with a coffin slab strapped to its back
# and a heavy iron-shod bier pole.
static func bearer() -> Node3D:
	var root := Meshes._rig("PallBearer")
	var body: Node3D = root.get_node("Body")
	var coat := Meshes._weathered("#2e2c33", "#121116", 0.85, 0.0, 11.0)
	var wood := Meshes._weathered("#5a4231", "#2a1d14", 0.8, 0.0, 9.0)
	var iron := Meshes._weathered("#5c5a58", "#24221f", 0.5, 0.7, 12.0)
	var skin := Meshes._weathered("#b7a596", "#6a5b4f", 0.7, 0.0, 14.0)
	var veil := Meshes._weathered("#1d1b20", "#0a090b", 0.95, 0.0, 15.0)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.22, 0.02, 0.0), Vector3(side * 0.22, 0.96, 0.0), 0.12, 0.16, coat, 8)
		Meshes._box(body, Vector3(side * 0.22, 0.05, 0.06), Vector3(0.20, 0.10, 0.32), iron)
	Meshes._profile(body, Vector3(0, 0.90, 0), [
		Vector3(0.44, 0.0, 0.32), Vector3(0.50, 0.50, 0.36), Vector3(0.56, 0.96, 0.40),
		Vector3(0.40, 1.14, 0.32), Vector3(0.14, 1.20, 0.14)
	], 10, coat, PI / 10.0)
	# The coffin lid on its back, bound with iron straps.
	Meshes._box(body, Vector3(0, 1.50, -0.46), Vector3(0.70, 1.30, 0.12), wood, Vector3(0.12, 0, 0))
	for strap in [1.20, 1.80]:
		Meshes._box(body, Vector3(0, strap, -0.40), Vector3(0.76, 0.06, 0.16), iron, Vector3(0.12, 0, 0))
	var head := Meshes._head(body, 2.24)
	Meshes._profile(head, Vector3(0, 2.10, 0.04), [
		Vector3(0.16, 0.0, 0.16), Vector3(0.18, 0.16, 0.18), Vector3(0.14, 0.30, 0.14), Vector3(0.04, 0.36, 0.04)
	], 10, skin, 0.0)
	# A black mourning veil hangs over the face from a flat-brimmed hat.
	Meshes._profile(head, Vector3(0, 1.98, 0.04), [
		Vector3(0.24, 0.0, 0.24), Vector3(0.22, 0.30, 0.22), Vector3(0.20, 0.44, 0.20)
	], 12, veil, 0.0)
	Meshes._profile(head, Vector3(0, 2.42, 0.04), [
		Vector3(0.36, 0.0, 0.36), Vector3(0.36, 0.04, 0.36), Vector3(0.20, 0.05, 0.20),
		Vector3(0.18, 0.22, 0.18), Vector3(0.0, 0.23, 0.0)
	], 14, veil, 0.0)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.52, 1.96, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.10, -0.50, 0.12), 0.11, 0.09, coat, 7)
	Meshes._limb(left, Vector3(0.10, -0.50, 0.12), Vector3(0.12, -0.86, 0.24), 0.08, 0.07, skin, 7)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.52, 1.96, 0.0))
	var grip := Vector3(-0.12, -0.84, 0.26)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.10, -0.48, 0.12), 0.11, 0.09, coat, 7)
	Meshes._limb(right, Vector3(-0.10, -0.48, 0.12), grip, 0.08, 0.07, skin, 7)
	# The bier pole, shod with iron at both ends.
	Meshes._limb(right, grip + Vector3(0, 0.70, -0.06), grip + Vector3(0, -0.70, 0.10), 0.04, 0.04, wood, 7)
	Meshes._limb(right, grip + Vector3(0, -0.56, 0.08), grip + Vector3(0, -0.76, 0.11), 0.06, 0.06, iron, 8)
	return root
