extends RefCounted

# Silent Verger, a Mute Belfry elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A tall, narrow verger in a stiff ash-grey cassock with a bound-shut mouth plate.
# One hand holds a staff topped with a muffled bell; the other swings a pierced
# censer on a chain, and every Skill the Bellkeeper plays stirs its smoke into Block.
static func verger() -> Node3D:
	var root := Meshes._rig("SilentVerger")
	var body: Node3D = root.get_node("Body")
	var cloth := Meshes._weathered("#5c5a58", "#1e1c1c", 0.9, 0.0, 10.0)
	var trim := Meshes._weathered("#8a7448", "#2a2214", 0.45, 0.7, 11.0)
	var face := Meshes._material("#c9c1b2", 0.6, 0.0)
	var ember := Meshes._material("#ffb05a", 0.3, 0.0, 2.2)
	# Long cassock.
	Meshes._profile(body, Vector3(0, 0.0, 0), [
		Vector3(0.46, 0.0, 0.40), Vector3(0.38, 0.60, 0.32), Vector3(0.30, 1.20, 0.24), Vector3(0.34, 1.60, 0.26), Vector3(0.18, 1.86, 0.16)
	], 14, cloth, 0.0)
	# Stole down the front.
	Meshes._box(body, Vector3(0, 1.10, 0.27), Vector3(0.12, 1.20, 0.02), trim)
	var head := Meshes._head(body, 2.02)
	Meshes._limb(head, Vector3(0, 1.88, 0), Vector3(0, 2.22, 0), 0.13, 0.11, face, 10)
	# Hood.
	Meshes._profile(head, Vector3(0, 1.92, -0.02), [
		Vector3(0.19, 0.0, 0.19), Vector3(0.20, 0.22, 0.20), Vector3(0.12, 0.40, 0.14), Vector3(0.02, 0.46, 0.02)
	], 12, cloth, 0.0)
	# Bound-shut mouth plate and two narrow eye slits.
	Meshes._box(head, Vector3(0, 1.98, 0.12), Vector3(0.14, 0.06, 0.03), trim)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.05, 2.10, 0.12), Vector3(0.04, 0.012, 0.01), ember)
	# Staff arm with a muffled bell.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.34, 1.62, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.08, -0.50, 0.20), 0.06, 0.05, cloth, 8)
	Meshes._limb(left, Vector3(0.10, -1.50, 0.24), Vector3(0.10, 0.70, 0.24), 0.025, 0.025, trim, 6)
	Meshes._profile(left, Vector3(0.10, 0.62, 0.24), [
		Vector3(0.10, 0.0, 0.10), Vector3(0.08, 0.10, 0.08), Vector3(0.04, 0.20, 0.04)
	], 10, trim, 0.0)
	Meshes._limb(left, Vector3(0.10, 0.64, 0.24), Vector3(0.10, 0.70, 0.24), 0.115, 0.115, cloth, 10)
	# Censer arm: chain and a pierced brass censer with glowing coals.
	var right := Meshes._arm(body, "RightArm", Vector3(-0.34, 1.62, 0.0))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.10, -0.52, 0.22), 0.06, 0.05, cloth, 8)
	Meshes._limb(right, Vector3(-0.10, -0.52, 0.22), Vector3(-0.12, -1.00, 0.30), 0.01, 0.01, trim, 4)
	Meshes._limb(right, Vector3(-0.12, -1.02, 0.30), Vector3(-0.12, -1.20, 0.30), 0.10, 0.08, trim, 10)
	Meshes._limb(right, Vector3(-0.12, -1.06, 0.30), Vector3(-0.12, -1.14, 0.30), 0.105, 0.105, ember, 10)
	return root
