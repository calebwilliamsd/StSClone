extends RefCounted

# Drowned Anchorite, a Tideworks elite encounter. +Z is the front of the rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A tall drowned hermit in a sodden, weed-hung habit, bound at the waist by heavy
# chain to a great iron anchor that stands planted beside it. The chain is its
# Moorings: however hard it is struck, it cannot be driven far in one turn.
static func anchorite() -> Node3D:
	var root := Meshes._rig("DrownedAnchorite")
	var body: Node3D = root.get_node("Body")
	var habit := Meshes._weathered("#3e4a44", "#141a18", 0.92, 0.0, 10.0)
	var weed := Meshes._weathered("#4f6b3a", "#1a2412", 0.9, 0.0, 12.0)
	var iron := Meshes._weathered("#3f3d3b", "#121110", 0.5, 0.8, 11.0)
	var skin := Meshes._material("#9fb2a8", 0.7, 0.0)
	var glow := Meshes._material("#7fe0d0", 0.3, 0.0, 2.0)
	# Sodden habit.
	Meshes._profile(body, Vector3(0, 0.0, 0), [
		Vector3(0.50, 0.0, 0.44), Vector3(0.42, 0.50, 0.36), Vector3(0.36, 1.10, 0.30), Vector3(0.40, 1.55, 0.32), Vector3(0.20, 1.80, 0.18)
	], 14, habit, 0.0)
	# Hanging weed strands.
	for index in range(7):
		var angle := index * TAU / 7.0
		Meshes._limb(body, Vector3(cos(angle) * 0.38, 1.50, sin(angle) * 0.32),
			Vector3(cos(angle) * 0.46, 0.70 + (index % 3) * 0.12, sin(angle) * 0.40), 0.025, 0.012, weed, 5)
	# Chain belt.
	for link in range(12):
		var angle := link * TAU / 12.0
		Meshes._box(body, Vector3(cos(angle) * 0.38, 0.95, sin(angle) * 0.32), Vector3(0.09, 0.05, 0.04), iron, Vector3(0, -angle, 0))
	var head := Meshes._head(body, 1.96)
	Meshes._limb(head, Vector3(0, 1.82, 0.02), Vector3(0, 2.14, 0.04), 0.12, 0.10, skin, 10)
	# Cowl.
	Meshes._profile(head, Vector3(0, 1.86, -0.02), [
		Vector3(0.18, 0.0, 0.18), Vector3(0.19, 0.22, 0.19), Vector3(0.10, 0.38, 0.12), Vector3(0.02, 0.42, 0.02)
	], 12, habit, 0.0)
	for side in [-1, 1]:
		Meshes._limb(head, Vector3(side * 0.045, 2.04, 0.12), Vector3(side * 0.045, 2.05, 0.13), 0.02, 0.02, glow, 6)
	# Arms: one gripping the chain, one hanging open.
	var left := Meshes._arm(body, "LeftArm", Vector3(0.38, 1.56, 0.0))
	Meshes._limb(left, Vector3.ZERO, Vector3(0.14, -0.56, 0.12), 0.07, 0.05, habit, 8)
	Meshes._limb(left, Vector3(0.14, -0.56, 0.12), Vector3(0.18, -0.72, 0.16), 0.05, 0.04, skin, 6)
	var right := Meshes._arm(body, "RightArm", Vector3(-0.38, 1.56, 0.0))
	Meshes._limb(right, Vector3.ZERO, Vector3(-0.12, -0.60, 0.18), 0.07, 0.05, habit, 8)
	Meshes._limb(right, Vector3(-0.12, -0.60, 0.18), Vector3(-0.14, -0.76, 0.24), 0.05, 0.04, skin, 6)
	# The planted anchor beside it, joined by a run of chain.
	var anchor := Node3D.new()
	anchor.name = "Anchor"
	root.add_child(anchor)
	anchor.position = Vector3(-0.85, 0.0, 0.1)
	Meshes._limb(anchor, Vector3(0, 0.15, 0), Vector3(0, 1.55, 0), 0.07, 0.07, iron, 8)
	Meshes._box(anchor, Vector3(0, 1.40, 0), Vector3(0.50, 0.08, 0.08), iron)
	Meshes._limb(anchor, Vector3(0, 1.62, 0), Vector3(0, 1.66, 0), 0.10, 0.10, iron, 10)
	for side in [-1, 1]:
		Meshes._limb(anchor, Vector3(0, 0.15, 0), Vector3(side * 0.42, 0.45, 0), 0.06, 0.05, iron, 6)
		Meshes._limb(anchor, Vector3(side * 0.42, 0.45, 0), Vector3(side * 0.48, 0.62, 0), 0.05, 0.015, iron, 6)
	for link in range(6):
		var t := float(link) / 5.0
		Meshes._box(root, Vector3(lerpf(-0.80, -0.36, t), 1.30 - sin(t * PI) * 0.30, 0.10), Vector3(0.08, 0.05, 0.04), iron, Vector3(0, 0, 0.6 * (link % 2)))
	return root
