extends RefCounted

# Belfry Watchman, a Mute Belfry elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A gaunt night watchman in a long coat with a high collar and a brimmed hat,
# holding a hooded lantern high in one hand and a hooked bell-pole in the other.
# Its lantern eye never closes: every Energy the Bellkeeper leaves idle feeds its Vigil.
static func watchman() -> Node3D:
	var root := Meshes._rig("BelfryWatchman")
	var body: Node3D = root.get_node("Body")
	var coat := Meshes._weathered("#2e3440", "#0e1014", 0.88, 0.0, 10.0)
	var leather := Meshes._weathered("#4a3626", "#1a120c", 0.8, 0.0, 11.0)
	var brass := Meshes._weathered("#a8874a", "#3a2c14", 0.4, 0.8, 11.0)
	var face := Meshes._material("#b8b0a4", 0.7, 0.0)
	var flame := Meshes._material("#ffd27a", 0.3, 0.0, 2.6)
	# Boots and long coat.
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.14, 0.0, 0.04), Vector3(side * 0.14, 0.50, 0.0), 0.08, 0.07, leather, 8)
	Meshes._profile(body, Vector3(0, 0.36, 0), [
		Vector3(0.40, 0.0, 0.34), Vector3(0.32, 0.50, 0.26), Vector3(0.28, 1.00, 0.22), Vector3(0.32, 1.30, 0.24), Vector3(0.14, 1.44, 0.12)
	], 14, coat, 0.0)
	# Brass buttons and a belt.
	for button in range(4):
		Meshes._box(body, Vector3(0, 0.90 + button * 0.18, 0.25), Vector3(0.04, 0.04, 0.02), brass)
	Meshes._limb(body, Vector3(0, 0.98, 0), Vector3(0, 1.04, 0), 0.30, 0.30, leather, 14)
	# High collar.
	Meshes._limb(body, Vector3(0, 1.76, 0), Vector3(0, 1.94, 0), 0.20, 0.17, coat, 12)
	var head := Meshes._head(body, 2.04)
	Meshes._limb(head, Vector3(0, 1.90, 0.02), Vector3(0, 2.16, 0.03), 0.11, 0.10, face, 10)
	# Brimmed hat.
	Meshes._limb(head, Vector3(0, 2.16, 0), Vector3(0, 2.18, 0), 0.26, 0.26, coat, 14)
	Meshes._limb(head, Vector3(0, 2.18, 0), Vector3(0, 2.36, 0), 0.14, 0.13, coat, 12)
	# One sleepless lantern eye and a closed one.
	Meshes._limb(head, Vector3(0.04, 2.06, 0.11), Vector3(0.04, 2.07, 0.12), 0.024, 0.024, flame, 6)
	Meshes._box(head, Vector3(-0.04, 2.06, 0.11), Vector3(0.04, 0.01, 0.01), leather)
	# Lantern arm held high.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.32, 1.70, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.20, 0.18, 0.22), 0.06, 0.05, coat, 8)
	Meshes._limb(left, Vector3(0.20, 0.18, 0.22), Vector3(0.22, 0.10, 0.26), 0.01, 0.01, brass, 4)
	Meshes._profile(left, Vector3(0.22, -0.12, 0.26), [
		Vector3(0.08, 0.0, 0.08), Vector3(0.09, 0.14, 0.09), Vector3(0.05, 0.22, 0.05)
	], 8, brass, 0.0)
	Meshes._limb(left, Vector3(0.22, -0.08, 0.26), Vector3(0.22, 0.04, 0.26), 0.055, 0.055, flame, 8)
	# Bell-pole arm.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.32, 1.70, 0.0))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.10, -0.52, 0.18), 0.06, 0.05, coat, 8)
	Meshes._limb(right, Vector3(-0.12, -1.54, 0.22), Vector3(-0.12, 0.62, 0.22), 0.022, 0.022, leather, 6)
	Meshes._limb(right, Vector3(-0.12, 0.62, 0.22), Vector3(-0.26, 0.74, 0.22), 0.02, 0.012, brass, 5)
	return root
