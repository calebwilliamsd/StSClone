extends RefCounted

# The Hush Abbess, a Mute Belfry elite. +Z is the front of the original rig.
const Meshes = preload("res://scripts/stage_models.gd")

# A tall abbess in a bell-shaped habit. A halo of small muted bells turns above
# her hood, and her right hand raises a great handbell bound in cloth strips.
static func abbess() -> Node3D:
	var root := Meshes._rig("HushAbbess")
	var body: Node3D = root.get_node("Body")
	var habit := Meshes._weathered("#3e3a52", "#211f2e", 0.9, 0.03, 12.4)
	var linen := Meshes._weathered("#d8d0c0", "#8e8577", 0.88, 0.0, 14.0)
	var bronze := Meshes._weathered("#c79a5e", "#6c523f", 0.42, 0.64, 9.0)
	var silver := Meshes._weathered("#d0d2de", "#7d8096", 0.36, 0.7, 8.2)
	var dark := Meshes._material("#1d1b27", 0.7, 0.3)
	var glow := Meshes._material("#f3e6c4", 0.3, 0.02, 1.0)

	# The habit flares to the floor like a bell's sound bow, with a linen hem.
	Meshes._profile(body, Vector3(0, 0, 0), [
		Vector3(0.78, 0.02, 0.66), Vector3(0.74, 0.20, 0.62), Vector3(0.60, 0.70, 0.50),
		Vector3(0.48, 1.30, 0.40), Vector3(0.42, 1.80, 0.34), Vector3(0.50, 2.06, 0.40),
		Vector3(0.30, 2.24, 0.26)
	], 14, habit, PI / 14.0)
	Meshes._torus(body, Vector3(0, 0.12, 0), 0.68, 0.77, linen, 18)
	Meshes._torus(body, Vector3(0, 1.30, 0), 0.40, 0.47, bronze, 16)
	# A linen scapular falls down the front, stitched with a closed-mouth sigil.
	Meshes._plaque(body, Vector3(0, 1.34, 0.42), PackedVector2Array([
		Vector2(-0.17, 0.62), Vector2(0.17, 0.62), Vector2(0.22, -0.70), Vector2(-0.22, -0.70)
	]), 0.03, linen)
	Meshes._box(body, Vector3(0, 1.55, 0.452), Vector3(0.16, 0.022, 0.02), dark)
	Meshes._torus(body, Vector3(0, 1.55, 0.45), 0.09, 0.105, bronze, 12)
	for row in range(3):
		Meshes._box(body, Vector3(0, 1.10 - row * 0.22, 0.455), Vector3(0.24, 0.016, 0.018), bronze)

	var head := Meshes._head(body, 2.28)
	# A deep hood with a silver veil mask and two narrow lit eyes.
	Meshes._profile(head, Vector3(0, 0, -0.04), [
		Vector3(0.28, 2.18, 0.26), Vector3(0.33, 2.40, 0.31), Vector3(0.30, 2.66, 0.29),
		Vector3(0.18, 2.86, 0.17), Vector3(0.04, 2.95, 0.04)
	], 12, habit, PI / 12.0)
	Meshes._plaque(head, Vector3(0, 2.46, 0.24), PackedVector2Array([
		Vector2(-0.16, 0.14), Vector2(0.16, 0.14), Vector2(0.13, -0.14), Vector2(0.0, -0.24), Vector2(-0.13, -0.14)
	]), 0.035, silver)
	for side in [-1, 1]:
		Meshes._box(head, Vector3(side * 0.06, 2.50, 0.262), Vector3(0.06, 0.014, 0.015), glow)
	# Halo of six small muted bells.
	var halo := Meshes._arm(head, "Halo", Vector3(0, 3.06, -0.10))
	Meshes._torus(halo, Vector3.ZERO, 0.36, 0.385, silver, 24)
	for bell in range(6):
		var angle := float(bell) * TAU / 6.0
		var at := Vector3(sin(angle) * 0.37, -0.02, cos(angle) * 0.37)
		Meshes._profile(halo, at - Vector3(0, 0.08, 0), [
			Vector3(0.06, 0.0, 0.06), Vector3(0.05, 0.05, 0.05), Vector3(0.025, 0.10, 0.025)
		], 8, bronze, PI / 8.0)
		Meshes._box(halo, at - Vector3(0, 0.03, 0), Vector3(0.12, 0.022, 0.03), linen, Vector3(0, angle, 0.4))

	var left := Meshes._arm(body, "LeftArm", Vector3(0.46, 1.98, 0.0))
	var elbow := Vector3(0.18, -0.38, 0.10)
	var hand := Vector3(0.16, -0.70, 0.34)
	Meshes._limb(left, Vector3.ZERO, elbow, 0.15, 0.12, habit, 9)
	Meshes._limb(left, elbow, hand, 0.13, 0.08, habit, 9)
	Meshes._profile(left, hand - Vector3(0, 0.08, 0), [
		Vector3(0.07, 0.0, 0.07), Vector3(0.08, 0.08, 0.08), Vector3(0.05, 0.14, 0.05)
	], 8, linen, PI / 8.0)
	# A raised silencing palm.
	Meshes._box(left, hand + Vector3(0, 0.12, 0.04), Vector3(0.12, 0.16, 0.04), silver, Vector3(-0.2, 0, 0))

	var right := Meshes._arm(body, "RightArm", Vector3(-0.46, 1.98, 0.0))
	elbow = Vector3(-0.22, -0.32, 0.14)
	hand = Vector3(-0.26, -0.56, 0.46)
	Meshes._limb(right, Vector3.ZERO, elbow, 0.15, 0.12, habit, 9)
	Meshes._limb(right, elbow, hand, 0.13, 0.08, habit, 9)
	Meshes._limb(right, hand, hand + Vector3(0, -0.22, 0.04), 0.035, 0.035, dark, 8)
	# The great handbell, mouth down, with cloth strips binding its sound bow.
	var bell := hand + Vector3(0, -0.60, 0.06)
	Meshes._profile(right, bell, [
		Vector3(0.34, 0.0, 0.34), Vector3(0.32, 0.06, 0.32), Vector3(0.24, 0.20, 0.24),
		Vector3(0.20, 0.34, 0.20), Vector3(0.14, 0.42, 0.14), Vector3(0.04, 0.44, 0.04)
	], 16, bronze, PI / 16.0)
	for strip in range(3):
		Meshes._torus(right, bell + Vector3(0, 0.06 + strip * 0.11, 0), 0.31 - strip * 0.04, 0.345 - strip * 0.045, linen, 16)
	var mouth := Marker3D.new()
	mouth.name = "BellMouth"
	right.add_child(mouth)
	mouth.position = bell
	return root
