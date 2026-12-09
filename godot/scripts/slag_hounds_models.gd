extends RefCounted

# Slag Hounds, a Kilnward ordinary encounter. +Z is the front of each rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A lean hound of cooling slag: a dark cracked crust over a molten core that
# shows through seams along its back, jaw and chest. `variant` shifts the crust
# colour and ear shape so the three pack members read apart.
static func hound(variant: int) -> Node3D:
	var root := Meshes._rig("SlagHound")
	var body: Node3D = root.get_node("Body")
	var crusts := ["#3a2f2b", "#45352c", "#33302f"]
	var crust := Meshes._weathered(crusts[variant % 3], "#151110", 0.9, 0.05, 10.0)
	var cinder := Meshes._weathered("#5b4a40", "#241b17", 0.85, 0.05, 13.0)
	var molten := Meshes._material("#ff7a2a", 0.4, 0.0, 2.2)
	var tooth := Meshes._weathered("#d8c8a4", "#7d6c4d", 0.6, 0.0, 14.0)
	# Hind legs; the forelegs are the arms the pose rig animates.
	for side in [-1, 1]:
		Meshes._limb(body, Vector3(side * 0.20, 0.78, -0.42), Vector3(side * 0.22, 0.42, -0.58), 0.10, 0.07, crust, 7)
		Meshes._limb(body, Vector3(side * 0.22, 0.42, -0.58), Vector3(side * 0.22, 0.02, -0.48), 0.06, 0.05, cinder, 7)
	# A deep chest tapering to narrow haunches.
	Meshes._limb(body, Vector3(0, 0.86, -0.46), Vector3(0, 0.98, 0.34), 0.20, 0.30, crust, 10)
	Meshes._limb(body, Vector3(0, 0.98, 0.34), Vector3(0, 0.92, 0.52), 0.30, 0.22, crust, 10)
	# Molten seams along the spine and a glowing chest crack.
	for seam in range(5):
		var z := -0.36 + seam * 0.18
		Meshes._box(body, Vector3(0, 1.12 + seam * 0.025, z), Vector3(0.05, 0.04, 0.12), molten)
		Meshes._box(body, Vector3(0, 1.16 + seam * 0.025, z + 0.06), Vector3(0.06, 0.12, 0.05), cinder)
	Meshes._box(body, Vector3(0, 0.80, 0.56), Vector3(0.08, 0.20, 0.04), molten)
	Meshes._limb(body, Vector3(0, 0.96, -0.50), Vector3(0, 1.20, -0.86), 0.05, 0.02, cinder, 6)
	var head := Meshes._head(body, 1.10)
	Meshes._limb(head, Vector3(0, 1.10, 0.50), Vector3(0, 1.16, 0.70), 0.15, 0.16, crust, 9)
	Meshes._limb(head, Vector3(0, 1.12, 0.70), Vector3(0, 1.04, 1.00), 0.14, 0.07, crust, 9)
	# Open jaw showing the molten throat.
	Meshes._limb(head, Vector3(0, 0.98, 0.70), Vector3(0, 0.90, 0.96), 0.08, 0.05, cinder, 7)
	Meshes._box(head, Vector3(0, 0.98, 0.86), Vector3(0.10, 0.03, 0.18), molten)
	for side in [-1, 1]:
		for fang in range(2):
			Meshes._limb(head, Vector3(side * 0.05, 1.02, 0.90 + fang * 0.06), Vector3(side * 0.05, 0.94, 0.92 + fang * 0.06),
				0.015, 0.004, tooth, 4)
		Meshes._box(head, Vector3(side * 0.08, 1.20, 0.82), Vector3(0.04, 0.02, 0.03), molten)
		var ear_tip := Vector3(side * 0.16, 1.48 - variant * 0.06, 0.58 - variant * 0.06)
		Meshes._limb(head, Vector3(side * 0.09, 1.24, 0.64), ear_tip, 0.05, 0.01, crust, 5)
	for side in [-1, 1]:
		var leg := Meshes._arm(body, "LeftArm" if side > 0 else "RightArm", Vector3(side * 0.20, 0.90, 0.40))
		Meshes._limb(leg, Vector3.ZERO, Vector3(0, -0.46, 0.06), 0.09, 0.07, crust, 7)
		Meshes._limb(leg, Vector3(0, -0.46, 0.06), Vector3(0, -0.88, 0.10), 0.06, 0.05, cinder, 7)
		Meshes._box(leg, Vector3(0, -0.86, 0.16), Vector3(0.10, 0.04, 0.14), cinder)
	return root
