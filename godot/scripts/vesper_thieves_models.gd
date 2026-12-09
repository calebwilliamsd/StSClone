extends RefCounted

# Vesper Thieves, a Mute Belfry ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A thin hooded thief in a long patched coat, holding a hooked candle snuffer
# and a sack that glows with the Block it has taken.
static func pilferer() -> Node3D:
	var root := Meshes._rig("CandlePilferer")
	var body: Node3D = root.get_node("Body")
	var coat := Meshes._weathered("#5c5872", "#2a2836", 0.85, 0.02, 12.0)
	var patch := Meshes._weathered("#5b4a3a", "#2b231b", 0.92, 0.0, 14.0)
	var brass := Meshes._weathered("#b69152", "#5a4630", 0.4, 0.72, 8.5)
	var sack := Meshes._weathered("#6c6150", "#353026", 0.95, 0.0, 13.0)
	var eye := Meshes._material("#a9d4ff", 0.2, 0.0, 1.4)
	var glow := Meshes._material("#8ec5ff", 0.2, 0.05, 1.1)
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.12, 0.04, 0.02), Vector3(side * 0.13, 0.80, 0.0), 0.07, 0.09, coat, 8)
	# A narrow coat flaring at the hem, with two crooked patches.
	Meshes._profile(body, Vector3(0, 0.30, 0), [
		Vector3(0.34, 0.0, 0.28), Vector3(0.26, 0.40, 0.22), Vector3(0.24, 0.80, 0.20),
		Vector3(0.28, 1.10, 0.22), Vector3(0.20, 1.30, 0.17), Vector3(0.10, 1.38, 0.10)
	], 12, coat, PI / 12.0)
	Meshes._box(body, Vector3(0.12, 0.86, 0.24), Vector3(0.14, 0.16, 0.02), patch, Vector3(0, 0, 0.2))
	Meshes._box(body, Vector3(-0.10, 1.18, 0.22), Vector3(0.10, 0.12, 0.02), patch, Vector3(0, 0, -0.3))
	var head := Meshes._head(body, 1.68)
	# A deep peaked hood leaning forward, with two cold eyes inside.
	Meshes._profile(head, Vector3(0, 1.60, 0.02), [
		Vector3(0.17, 0.0, 0.17), Vector3(0.20, 0.16, 0.21), Vector3(0.17, 0.32, 0.19),
		Vector3(0.08, 0.46, 0.10), Vector3(0.01, 0.56, 0.02)
	], 10, coat, PI / 10.0)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.05, 1.78, 0.19), Vector3(0.035, 0.018, 0.02), eye)
	var left := Meshes._arm(body, "LeftArm", Vector3(0.28, 1.50, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.12, -0.36, 0.06), 0.07, 0.06, coat, 8)
	Meshes._limb(left, Vector3(0.12, -0.36, 0.06), Vector3(0.18, -0.66, 0.12), 0.06, 0.05, coat, 8)
	# The sack of stolen Block hangs from the left hand.
	var bag := Vector3(0.22, -0.94, 0.14)
	Meshes._profile(left, bag, [
		Vector3(0.10, 0.0, 0.10), Vector3(0.18, 0.08, 0.18), Vector3(0.17, 0.22, 0.17),
		Vector3(0.06, 0.30, 0.06), Vector3(0.04, 0.34, 0.04)
	], 10, sack, PI / 10.0)
	Meshes._torus(left, bag + Vector3(0, 0.29, 0), 0.04, 0.06, brass, 8)
	var hoard := Meshes._arm(left, "Hoard", bag + Vector3(0, 0.16, 0.16))
	for shard in range(3):
		Meshes._box(hoard, Vector3(-0.05 + shard * 0.05, 0.0, 0.0), Vector3(0.035, 0.06, 0.02), glow,
			Vector3(0, 0, 0.4 * (shard - 1)))
	var right := Meshes._arm(body, "RightArm", Vector3(-0.28, 1.50, 0.0))
	var hand := Vector3(-0.14, -0.56, 0.30)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.12, -0.30, 0.12), 0.07, 0.06, coat, 8)
	Meshes._limb(right, Vector3(-0.12, -0.30, 0.12), hand, 0.06, 0.05, coat, 8)
	# A long brass snuffer with a hooked tip, raised over the shoulder.
	var tip := hand + Vector3(0.10, 0.86, 0.12)
	Meshes._limb(right, hand + Vector3(-0.04, -0.30, -0.04), tip, 0.018, 0.018, brass, 6)
	Meshes._profile(right, tip - Vector3(0, 0.10, 0), [
		Vector3(0.06, 0.0, 0.06), Vector3(0.05, 0.08, 0.05), Vector3(0.015, 0.14, 0.015)
	], 8, brass, PI / 8.0)
	Meshes._limb(right, tip, tip + Vector3(0.10, 0.06, 0.0), 0.012, 0.008, brass, 5)
	var grab := Marker3D.new()
	grab.name = "Grab"
	right.add_child(grab)
	grab.position = tip
	return root

# A hulking bell-ringer in a leather apron, swinging a loose iron clapper on a
# chain, with a dented bell helm and rope-wrapped forearms.
static func brute() -> Node3D:
	var root := Meshes._rig("ClapperBrute")
	var body: Node3D = root.get_node("Body")
	var hide := Meshes._weathered("#6a5040", "#33261d", 0.82, 0.02, 11.0)
	var apron := Meshes._weathered("#40352d", "#1d1814", 0.92, 0.0, 13.0)
	var iron := Meshes._weathered("#55575b", "#232427", 0.5, 0.78, 9.0)
	var bronze := Meshes._weathered("#a8834f", "#54402b", 0.42, 0.7, 8.0)
	var rope := Meshes._material("#ad9067", 0.9, 0.0)
	for side in [-1, 1]:
		Meshes._box(body, Vector3(side * 0.28, 0.10, 0.06), Vector3(0.28, 0.20, 0.42), iron)
		Meshes._limb(body, Vector3(side * 0.28, 0.18, 0.0), Vector3(side * 0.26, 0.86, 0.0), 0.16, 0.19, hide, 10)
	Meshes._profile(body, Vector3(0, 0.80, 0), [
		Vector3(0.42, 0.0, 0.34), Vector3(0.52, 0.34, 0.42), Vector3(0.62, 0.76, 0.48),
		Vector3(0.54, 1.00, 0.42), Vector3(0.26, 1.10, 0.24)
	], 14, hide, PI / 14.0)
	Meshes._plaque(body, Vector3(0, 1.10, 0.45), PackedVector2Array([
		Vector2(-0.30, 0.44), Vector2(0.30, 0.44), Vector2(0.34, -0.46), Vector2(-0.34, -0.46)
	]), 0.03, apron)
	var head := Meshes._head(body, 1.94)
	# A dented bell helm with a narrow sight slot.
	Meshes._profile(head, Vector3(0, 1.84, 0.04), [
		Vector3(0.30, 0.0, 0.30), Vector3(0.28, 0.08, 0.28), Vector3(0.22, 0.30, 0.22),
		Vector3(0.16, 0.42, 0.16), Vector3(0.04, 0.46, 0.04)
	], 14, bronze, PI / 14.0)
	Meshes._box(head, Vector3(0, 2.02, 0.25), Vector3(0.24, 0.03, 0.03), Meshes._material("#ffcf7a", 0.3, 0.0, 1.0))
	var left := Meshes._arm(body, "LeftArm", Vector3(0.62, 1.66, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.18, -0.42, 0.14), 0.17, 0.15, hide, 10)
	Meshes._limb(left, Vector3(0.18, -0.42, 0.14), Vector3(0.20, -0.80, 0.30), 0.15, 0.13, hide, 10)
	for wrap in range(3):
		Meshes._torus(left, Vector3(0.19, -0.52 - wrap * 0.09, 0.20), 0.13, 0.16, rope, 10)
	Meshes._box(left, Vector3(0.20, -0.90, 0.32), Vector3(0.22, 0.20, 0.20), hide)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.62, 1.66, 0.0))
	var hand := Vector3(-0.22, -0.78, 0.30)
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.18, -0.42, 0.14), 0.17, 0.15, hide, 10)
	Meshes._limb(right, Vector3(-0.18, -0.42, 0.14), hand, 0.15, 0.13, hide, 10)
	for wrap in range(3):
		Meshes._torus(right, Vector3(-0.19, -0.52 - wrap * 0.09, 0.20), 0.13, 0.16, rope, 10)
	Meshes._box(right, hand + Vector3(0, -0.08, 0), Vector3(0.22, 0.20, 0.20), hide)
	# A short chain ending in a heavy clapper ball.
	var link := hand + Vector3(0, -0.14, 0.02)
	for step in range(4):
		Meshes._torus(right, link + Vector3(0, -step * 0.09, step * 0.02), 0.03, 0.05, iron, 8)
	var ball := link + Vector3(0, -0.48, 0.10)
	Meshes._profile(right, ball - Vector3(0, 0.18, 0), [
		Vector3(0.10, 0.0, 0.10), Vector3(0.20, 0.10, 0.20), Vector3(0.21, 0.22, 0.21),
		Vector3(0.12, 0.34, 0.12), Vector3(0.04, 0.38, 0.04)
	], 12, iron, PI / 12.0)
	return root
