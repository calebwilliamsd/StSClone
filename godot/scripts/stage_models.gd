extends RefCounted

# Original low-poly actor models. +Z is forward and y=0 is the floor.
# The root moves around the stage, Body handles recoil, and each arm pivots
# at its shoulder so the clapper, gauntlet and guard follow the animation.

const WEATHERING_SHADER := """
shader_type spatial;

uniform vec4 base_tint : source_color;
uniform vec4 stain_tint : source_color;
uniform float roughness_base = 0.75;
uniform float metalness_base = 0.0;
uniform float grain_scale = 8.0;
uniform float stain_strength = 0.7;
varying vec3 local_position;
varying float stage_height;

float grain_hash(vec3 cell) {
	cell = fract(cell * 0.1031);
	cell += dot(cell, cell.yzx + 33.33);
	return fract((cell.x + cell.y) * cell.z);
}

float grain(vec3 point) {
	vec3 cell = floor(point);
	vec3 weight = fract(point);
	weight = weight * weight * (3.0 - 2.0 * weight);
	float a = mix(grain_hash(cell), grain_hash(cell + vec3(1.0, 0.0, 0.0)), weight.x);
	float b = mix(grain_hash(cell + vec3(0.0, 1.0, 0.0)), grain_hash(cell + vec3(1.0, 1.0, 0.0)), weight.x);
	float c = mix(grain_hash(cell + vec3(0.0, 0.0, 1.0)), grain_hash(cell + vec3(1.0, 0.0, 1.0)), weight.x);
	float d = mix(grain_hash(cell + vec3(0.0, 1.0, 1.0)), grain_hash(cell + vec3(1.0, 1.0, 1.0)), weight.x);
	return mix(mix(a, b, weight.y), mix(c, d, weight.y), weight.z);
}

void vertex() {
	local_position = VERTEX;
	stage_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 p = local_position * grain_scale + vec3(9.4, 3.7, 8.9);
	float large_grain = grain(p);
	float pits = grain(p * 4.3);
	float tarnish = smoothstep(0.22, 0.98, large_grain * 0.62 + pits * 0.38) * stain_strength;
	ALBEDO = mix(base_tint.rgb, stain_tint.rgb, tarnish) * (0.85 + 0.27 * pits);
	METALLIC = metalness_base * (1.0 - tarnish * 0.43);
	float wear = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	ALBEDO *= mix(0.66, 1.0, smoothstep(-0.1, 0.9, stage_height));
	float pale = dot(base_tint.rgb, vec3(0.299, 0.587, 0.114));
	EMISSION = mix(base_tint.rgb, vec3(1.0, 0.82, 0.62), 0.45) * wear * 0.34 * (1.0 - 0.85 * smoothstep(0.1, 0.5, pale));
	vec2 tilt = vec2(grain(p * 2.1 + vec3(0.35, 0.0, 0.0)) - grain(p * 2.1 - vec3(0.35, 0.0, 0.0)),
		grain(p * 2.1 + vec3(0.0, 0.35, 0.0)) - grain(p * 2.1 - vec3(0.0, 0.35, 0.0)));
	NORMAL = normalize(NORMAL + vec3(tilt * 0.22, 0.0));
	ROUGHNESS = clamp(roughness_base + tarnish * 0.14 + (pits - 0.5) * 0.17, 0.3, 1.0);
}
"""

static var weathering_shader: Shader

static func bellkeeper() -> Node3D:
	var root := _rig("Bellkeeper")
	var body: Node3D = root.get_node("Body")
	var teal := _weathered("#287774", "#133840", 0.84, 0.0, 8.2)
	var cloak := _material("#245b59", 0.91)
	var cloth := _material("#253a3e", 0.95)
	var thread := _material("#95b29f", 0.84)
	var leather := _weathered("#523630", "#2c2527", 0.81, 0.05, 9.0)
	var steel := _weathered("#586269", "#2b3947", 0.61, 0.33, 12.0)
	var brass := _weathered("#dec18a", "#806041", 0.41, 0.61, 12.0)
	var copper := _weathered("#bc7756", "#5b5b4e", 0.60, 0.43, 10.0)
	var dark := _material("#171e24", 0.78)
	var ember := _material("#efd299", 0.42, 0.18, 0.6)

	for side in [-1, 1]:
		var step := 0.18 if side == -1 else -0.13
		var x: float = side * 0.22
		_limb(body, Vector3(x * 0.78, 0.98, -0.02), Vector3(x, 0.54, step + 0.02), 0.16, 0.11, cloth)
		_limb(body, Vector3(x, 0.58, step), Vector3(x * 1.16, 0.14, step), 0.12, 0.095, leather)
		_profile(body, Vector3(x * 1.16, 0.0, step + 0.105), [
			Vector3(0.16, 0.0, 0.235), Vector3(0.16, 0.10, 0.235), Vector3(0.11, 0.22, 0.15)
		], 8, steel, PI / 8)
		_box(body, Vector3(x, 0.54, step + 0.11), Vector3(0.19, 0.18, 0.065), copper, Vector3(-0.15, 0, side * 0.1))
		_limb(body, Vector3(x * 1.04, 0.47, step + 0.003), Vector3(x * 1.09, 0.32, step + 0.004), 0.125, 0.112, teal)

	_profile(body, Vector3.ZERO, [
		Vector3(0.25, 0.82, 0.17), Vector3(0.29, 1.09, 0.19), Vector3(0.40, 1.54, 0.23),
		Vector3(0.34, 1.69, 0.20), Vector3(0.20, 1.82, 0.15)
	], 10, teal)
	_cape(body, cloak, thread)
	_plaque(body, Vector3(-0.03, 1.52, 0.215), PackedVector2Array([
		Vector2(-0.26, 0.14), Vector2(0.22, 0.14), Vector2(0.26, -0.015),
		Vector2(0.11, -0.18), Vector2(-0.15, -0.15), Vector2(-0.27, 0.005)
	]), 0.072, steel)
	_plaque(body, Vector3(-0.03, 1.53, 0.273), PackedVector2Array([
		Vector2(-0.235, 0.119), Vector2(0.193, 0.119), Vector2(0.23, -0.01),
		Vector2(0.097, -0.145), Vector2(-0.132, -0.125), Vector2(-0.241, 0.005)
	]), 0.025, teal)
	_profile(body, Vector3.ZERO, [
		Vector3(0.28, 0.99, 0.195), Vector3(0.29, 1.09, 0.203)
	], 10, leather)
	_plaque(body, Vector3(0.018, 0.97, 0.184), PackedVector2Array([
		Vector2(-0.142, 0.035), Vector2(0.107, 0.035), Vector2(0.153, -0.25),
		Vector2(0.039, -0.48), Vector2(-0.14, -0.39)
	]), 0.036, cloak)
	_limb(body, Vector3(-0.125, 0.94, 0.217), Vector3(-0.109, 0.594, 0.217), 0.011, 0.012, thread, 5)
	_limb(body, Vector3(0.137, 0.733, 0.217), Vector3(0.052, 0.512, 0.217), 0.011, 0.012, thread, 5)
	_box(body, Vector3(0.01, 1.048, 0.206), Vector3(0.16, 0.12, 0.055), brass)
	_box(body, Vector3(0.01, 1.048, 0.241), Vector3(0.085, 0.067, 0.014), dark)
	_box(body, Vector3(0.28, 0.96, 0.13), Vector3(0.15, 0.25, 0.12), leather, Vector3(-0.17, 0.12, 0.21))
	_box(body, Vector3(0.28, 0.99, 0.198), Vector3(0.08, 0.07, 0.025), copper)
	_limb(body, Vector3(-0.29, 1.66, 0.238), Vector3(0.22, 1.11, 0.185), 0.056, 0.045, leather, 4)
	_torus(body, Vector3(-0.083, 1.44, 0.323), 0.057, 0.09, brass, 12)
	_limb(body, Vector3(-0.08, 1.385, 0.328), Vector3(-0.08, 1.493, 0.328), 0.024, 0.044, copper)

	# The mask projects forward from a dark hood. The pale brow stays
	# readable in silhouette lighting while the ember eyes add a small accent.
	var head_geometry := _head(body, 2.10)
	_profile(head_geometry, Vector3(-0.015, 0, -0.053), [
		Vector3(0.18, 1.78, 0.17), Vector3(0.265, 1.985, 0.216), Vector3(0.239, 2.27, 0.242),
		Vector3(0.155, 2.43, 0.159), Vector3(0.018, 2.55, 0.025)
	], 8, cloth, PI / 8)
	_plaque(head_geometry, Vector3(-0.034, 2.34, 0.134), PackedVector2Array([
		Vector2(-0.186, -0.12), Vector2(-0.104, 0.055), Vector2(-0.032, 0.151),
		Vector2(0.159, 0.022), Vector2(0.188, -0.095), Vector2(0.046, -0.048)
	]), 0.073, cloak)
	_limb(head_geometry, Vector3(-0.227, 2.219, 0.201), Vector3(-0.068, 2.476, 0.204), 0.012, 0.01, thread, 5)
	_limb(head_geometry, Vector3(-0.068, 2.476, 0.204), Vector3(0.128, 2.357, 0.204), 0.01, 0.01, thread, 5)
	_profile(head_geometry, Vector3(0, 0, 0.14), [
		Vector3(0.038, 1.925, 0.077), Vector3(0.151, 2.046, 0.133),
		Vector3(0.176, 2.201, 0.134), Vector3(0.139, 2.314, 0.105), Vector3(0.05, 2.362, 0.069)
	], 10, copper, PI / 10)
	_limb(head_geometry, Vector3(0, 2.31, 0.255), Vector3(0, 2.041, 0.32), 0.058, 0.018, brass, 4)
	_box(head_geometry, Vector3(0, 2.051, 0.252), Vector3(0.123, 0.046, 0.059), dark)
	for side in [-1, 1]:
		_box(head_geometry, Vector3(side * 0.078, 2.201, 0.264), Vector3(0.129, 0.047, 0.037), dark,
			Vector3(0, side * 0.33, side * 0.25))
		_box(head_geometry, Vector3(side * 0.080, 2.205, 0.286), Vector3(0.083, 0.015, 0.016), ember,
			Vector3(0, side * 0.33, side * 0.25))
		_box(head_geometry, Vector3(side * 0.094, 2.254, 0.259), Vector3(0.145, 0.034, 0.036), brass,
			Vector3(0, side * 0.32, side * 0.23))
		_limb(head_geometry, Vector3(side * 0.146, 2.14, 0.246),
			Vector3(side * 0.054, 1.977, 0.236), 0.022, 0.012, brass, 5)

	var guard := _arm(body, "LeftArm", Vector3(0.36, 1.60, -0.015))
	_limb(guard, Vector3.ZERO, Vector3(0.12, -0.29, 0.05), 0.145, 0.105, teal)
	_limb(guard, Vector3(0.12, -0.29, 0.05), Vector3(0.15, -0.37, 0.29), 0.114, 0.087, leather)
	_profile(guard, Vector3(0.025, 0, 0), [
		Vector3(0.16, -0.12, 0.13), Vector3(0.23, -0.012, 0.18), Vector3(0.13, 0.13, 0.13)
	], 8, copper, PI / 8)
	_limb(guard, Vector3(-0.032, 0.105, 0.133), Vector3(0.175, 0.015, 0.144), 0.021, 0.02, brass, 5)
	_limb(guard, Vector3(-0.037, 0.023, 0.174), Vector3(0.175, -0.051, 0.141), 0.018, 0.017, brass, 5)
	_torus(guard, Vector3(0.15, -0.34, 0.317), 0.091, 0.135, brass)
	_box(guard, Vector3(0.15, -0.34, 0.295), Vector3(0.18, 0.17, 0.105), steel)

	var weapon := _arm(body, "RightArm", Vector3(-0.36, 1.61, 0.02))
	_limb(weapon, Vector3.ZERO, Vector3(-0.15, -0.26, 0.07), 0.142, 0.100, teal)
	_limb(weapon, Vector3(-0.15, -0.26, 0.07), Vector3(-0.17, -0.47, 0.22), 0.105, 0.088, copper)
	_profile(weapon, Vector3(-0.035, 0, 0), [
		Vector3(0.14, -0.13, 0.12), Vector3(0.19, -0.02, 0.16), Vector3(0.12, 0.10, 0.11)
	], 8, steel, PI / 8)
	var grip := Vector3(-0.18, -0.47, 0.26)
	var head := Vector3(-0.51, 0.405, 0.355)
	_limb(weapon, grip - (head - grip) * 0.28, head, 0.058, 0.047, leather, 8)
	_limb(weapon, grip - (head - grip) * 0.17, grip + (head - grip) * 0.14, 0.074, 0.069, brass, 8)
	_box(weapon, grip + Vector3(0.015, 0, -0.027), Vector3(0.15, 0.14, 0.14), leather)
	_limb(weapon, head + Vector3(0.082, 0.024, -0.309), head + Vector3(0.032, 0, -0.063), 0.037, 0.147, steel, 5)
	_limb(weapon, head + Vector3(0.039, 0, -0.166), head + Vector3(-0.064, 0, 0.156), 0.132, 0.195, copper, 6)
	_limb(weapon, head + Vector3(-0.061, 0, 0.123), head + Vector3(-0.087, 0, 0.218), 0.20, 0.158, brass, 6)
	_limb(weapon, head + Vector3(-0.085, 0, 0.213), head + Vector3(-0.094, 0, 0.248), 0.099, 0.083, steel, 6)
	_limb(weapon, head + Vector3(-0.093, 0, 0.244), head + Vector3(-0.099, 0, 0.261), 0.050, 0.042, copper, 6)
	return root

static func carillon() -> Node3D:
	var root := _rig("DrownedCarillon")
	var body: Node3D = root.get_node("Body")
	var stone := _weathered("#626e78", "#36404b", 0.91, 0.05, 6.9)
	var chiseled := _weathered("#aeb5b7", "#5a6365", 0.86, 0.05, 10.2)
	var soot := _weathered("#323844", "#212633", 0.95, 0.0, 6.5)
	var bronze := _weathered("#a57551", "#41675b", 0.65, 0.44, 4.8)
	var brass := _weathered("#d7ab76", "#67564b", 0.50, 0.46, 6.5)
	var patina := _weathered("#5a877f", "#2a4a4a", 0.84, 0.17, 6.4)
	var amber := _material("#ff9841", 0.45, 0.05, 0.94)
	var mouth := _material("#22252b", 0.86)

	for side in [-1, 1]:
		var toe := 0.13 if side == -1 else -0.13
		_profile(body, Vector3(side * 0.52, 0, toe + 0.08), [
			Vector3(0.37, 0, 0.37), Vector3(0.39, 0.14, 0.40),
			Vector3(0.32, 0.31, 0.32), Vector3(0.21, 0.40, 0.23)
		], 8, stone, PI / 8)
		_limb(body, Vector3(side * 0.44, 1.11, -0.12), Vector3(side * 0.53, 0.20, toe), 0.25, 0.21, soot)
		_box(body, Vector3(side * 0.51, 0.51, toe + 0.21), Vector3(0.34, 0.36, 0.12), chiseled,
			Vector3(-0.1, side * 0.14, side * 0.09))
		_box(body, Vector3(side * 0.53, 0.12, toe + 0.45), Vector3(0.24, 0.10, 0.035), bronze)

	# The lipped bell carries the main silhouette, with broad oxidized
	# ribs and a cut of glowing metal where the bell fractured.
	_profile(body, Vector3.ZERO, [
		Vector3(0.81, 0.90, 0.51), Vector3(1.03, 0.98, 0.68), Vector3(1.01, 1.10, 0.67),
		Vector3(0.79, 1.26, 0.56), Vector3(0.66, 1.48, 0.49), Vector3(0.56, 1.80, 0.44),
		Vector3(0.52, 2.12, 0.38), Vector3(0.46, 2.37, 0.36), Vector3(0.32, 2.50, 0.27)
	], 12, bronze)
	_profile(body, Vector3.ZERO, [
		Vector3(0.82, 0.88, 0.52), Vector3(1.045, 0.978, 0.69),
		Vector3(1.025, 1.070, 0.68), Vector3(0.963, 1.126, 0.64)
	], 12, brass)
	_profile(body, Vector3.ZERO, [
		Vector3(0.86, 1.175, 0.61), Vector3(0.84, 1.21, 0.597), Vector3(0.80, 1.265, 0.57)
	], 12, patina)
	_profile(body, Vector3.ZERO, [
		Vector3(0.52, 2.25, 0.386), Vector3(0.53, 2.33, 0.395),
		Vector3(0.46, 2.46, 0.35)
	], 10, chiseled)
	_plaque(body, Vector3(0.018, 2.33, 0.293), PackedVector2Array([
		Vector2(-0.54, 0.11), Vector2(-0.37, 0.245), Vector2(0.27, 0.245),
		Vector2(0.534, 0.14), Vector2(0.36, -0.105), Vector2(-0.079, -0.15), Vector2(-0.42, -0.096)
	]), 0.13, soot)
	_limb(body, Vector3(-0.477, 2.438, 0.371), Vector3(0.487, 2.45, 0.371), 0.047, 0.05, chiseled, 5)
	for side in [-1, 1]:
		_limb(body, Vector3(side * 0.28, 2.28, 0.316), Vector3(side * 0.43, 1.73, 0.355), 0.045, 0.055, patina, 5)
		_limb(body, Vector3(side * 0.43, 1.73, 0.355), Vector3(side * 0.66, 1.25, 0.343), 0.056, 0.055, patina, 5)
		_limb(body, Vector3(side * 0.23, 2.26, 0.379), Vector3(side * 0.25, 2.001, 0.421), 0.025, 0.035, brass, 5)
		_box(body, Vector3(side * 0.33, 1.405, 0.47), Vector3(0.20, 0.13, 0.075), mouth,
			Vector3(-0.24, side * 0.45, side * -0.16))
		_box(body, Vector3(side * 0.33, 1.416, 0.51), Vector3(0.148, 0.023, 0.029), amber,
			Vector3(-0.24, side * 0.45, side * -0.16))
	_plaque(body, Vector3(0.0, 1.74, 0.451), PackedVector2Array([
		Vector2(-0.211, 0.07), Vector2(-0.10, 0.235), Vector2(0.172, 0.157),
		Vector2(0.236, -0.028), Vector2(0.103, -0.203), Vector2(-0.133, -0.17)
	]), 0.048, soot)
	_plaque(body, Vector3(0.014, 1.731, 0.485), PackedVector2Array([
		Vector2(-0.167, 0.063), Vector2(-0.076, 0.189), Vector2(0.134, 0.124),
		Vector2(0.188, -0.027), Vector2(0.079, -0.157), Vector2(-0.108, -0.136)
	]), 0.027, mouth)
	_limb(body, Vector3(-0.109, 1.971, 0.473), Vector3(-0.215, 1.817, 0.477), 0.029, 0.021, brass, 5)
	_limb(body, Vector3(0.174, 1.9, 0.476), Vector3(0.238, 1.712, 0.481), 0.027, 0.025, bronze, 5)
	var crack := [Vector3(-0.04, 2.10, 0.392), Vector3(0.057, 1.92, 0.50),
		Vector3(-0.032, 1.81, 0.51), Vector3(0.077, 1.70, 0.50),
		Vector3(0.029, 1.56, 0.50), Vector3(0.123, 1.43, 0.528),
		Vector3(0.033, 1.23, 0.59), Vector3(0.13, 1.075, 0.67)]
	for index in range(crack.size() - 1):
		_limb(body, crack[index], crack[index + 1], 0.036 - index * 0.002, 0.026 - index * 0.002, mouth, 5)
		_limb(body, crack[index] + Vector3(0, 0, 0.018), crack[index + 1] + Vector3(0, 0, 0.018),
			0.013 - index * 0.001, 0.010 - index * 0.001, amber, 5)
	_limb(body, Vector3(-0.032, 1.81, 0.525), Vector3(-0.131, 1.747, 0.517), 0.013, 0.004, amber, 5)
	_limb(body, Vector3(0.123, 1.43, 0.538), Vector3(0.235, 1.36, 0.53), 0.01, 0.004, amber, 5)

	var head_geometry := _head(body, 2.63)
	_profile(head_geometry, Vector3(-0.025, 0, 0.014), [
		Vector3(0.225, 2.44, 0.215), Vector3(0.342, 2.58, 0.264), Vector3(0.369, 2.89, 0.315),
		Vector3(0.341, 3.06, 0.307), Vector3(0.177, 3.217, 0.191)
	], 8, soot, PI / 8)
	_plaque(head_geometry, Vector3(-0.028, 2.88, 0.29), PackedVector2Array([
		Vector2(-0.36, -0.146), Vector2(-0.315, 0.14), Vector2(-0.18, 0.247),
		Vector2(0.176, 0.187), Vector2(0.339, 0.077), Vector2(0.367, -0.144), Vector2(-0.042, -0.256)
	]), 0.097, stone)
	_plaque(head_geometry, Vector3(-0.018, 2.759, 0.354), PackedVector2Array([
		Vector2(-0.28, 0.070), Vector2(0.262, 0.059), Vector2(0.197, -0.123), Vector2(-0.147, -0.132)
	]), 0.042, mouth)
	for side in [-1, 1]:
		_box(head_geometry, Vector3(-0.019 + side * 0.138, 2.758, 0.411), Vector3(0.181, 0.034, 0.023), amber,
			Vector3(-0.06, side * 0.11, side * 0.19))
		_limb(head_geometry, Vector3(-0.023 + side * 0.057, 2.831, 0.382),
			Vector3(-0.026 + side * 0.283, 2.893, 0.331), 0.043, 0.047, chiseled, 5)
		_limb(head_geometry, Vector3(side * 0.19, 2.59, 0.323), Vector3(side * 0.249, 2.747, 0.359),
			0.044, 0.052, bronze, 5)
	_plaque(head_geometry, Vector3(-0.25, 3.093, -0.055), PackedVector2Array([
		Vector2(-0.13, -0.21), Vector2(-0.137, 0.129), Vector2(0.016, 0.31),
		Vector2(0.151, 0.166), Vector2(0.123, -0.178)
	]), 0.25, stone)
	_plaque(head_geometry, Vector3(0.236, 3.065, -0.087), PackedVector2Array([
		Vector2(-0.15, -0.22), Vector2(-0.11, 0.078), Vector2(0.04, 0.184),
		Vector2(0.143, 0.10), Vector2(0.121, -0.177)
	]), 0.23, bronze)
	_limb(head_geometry, Vector3(-0.013, 2.65, 0.379), Vector3(-0.021, 2.838, 0.389),
		0.025, 0.063, chiseled, 5)

	var arm := _arm(body, "LeftArm", Vector3(0.56, 2.25, 0.02))
	_limb(arm, Vector3(0.04, 0.025, -0.03), Vector3(0.44, -0.23, 0.07), 0.29, 0.20, stone)
	_limb(arm, Vector3(0.44, -0.23, 0.07), Vector3(0.51, -0.52, 0.32), 0.20, 0.17, soot)
	var guard := Node3D.new()
	guard.name = "OffsetGuard"
	arm.add_child(guard)
	guard.position = Vector3(0.45, -0.57, 0.34)
	guard.rotation = Vector3(-0.12, -0.21, -0.14)
	_plaque(guard, Vector3(0, 0, -0.05), PackedVector2Array([
		Vector2(-0.32, -0.58), Vector2(-0.51, -0.38), Vector2(-0.46, 0.32),
		Vector2(-0.26, 0.54), Vector2(0.233, 0.725), Vector2(0.45, 0.471),
		Vector2(0.51, -0.29), Vector2(0.225, -0.68)
	]), 0.34, stone)
	_plaque(guard, Vector3(0, 0, 0.22), PackedVector2Array([
		Vector2(-0.285, -0.47), Vector2(-0.415, -0.353), Vector2(-0.39, 0.285),
		Vector2(-0.24, 0.43), Vector2(0.205, 0.60), Vector2(0.373, 0.423),
		Vector2(0.412, -0.248), Vector2(0.182, -0.557)
	]), 0.085, soot)
	_limb(guard, Vector3(-0.462, 0.303, 0.277), Vector3(0.234, 0.708, 0.276), 0.065, 0.058, brass, 5)
	_limb(guard, Vector3(0.23, 0.694, 0.27), Vector3(0.447, 0.454, 0.27), 0.06, 0.055, brass, 5)
	_limb(guard, Vector3(-0.483, -0.366, 0.26), Vector3(0.216, -0.645, 0.253), 0.050, 0.058, bronze, 5)
	_limb(guard, Vector3(0.487, -0.305, 0.25), Vector3(0.21, -0.652, 0.258), 0.060, 0.046, brass, 5)
	_plaque(guard, Vector3(-0.016, 0.056, 0.312), PackedVector2Array([
		Vector2(-0.20, 0.218), Vector2(0.105, 0.327), Vector2(0.26, 0.107),
		Vector2(0.156, -0.264), Vector2(-0.052, -0.368), Vector2(-0.22, -0.092)
	]), 0.059, patina)
	_limb(guard, Vector3(-0.087, -0.298, 0.394), Vector3(0.009, 0.324, 0.398), 0.020, 0.036, brass, 5)
	_limb(guard, Vector3(0.004, 0.312, 0.39), Vector3(0.186, 0.041, 0.39), 0.032, 0.022, brass, 5)
	_limb(guard, Vector3(-0.088, -0.297, 0.392), Vector3(-0.189, 0.007, 0.391), 0.021, 0.022, brass, 5)
	_box(guard, Vector3(-0.027, 0.06, 0.404), Vector3(0.035, 0.165, 0.018), amber, Vector3(0, 0, -0.12))

	var weapon := _arm(body, "RightArm", Vector3(-0.58, 2.24, -0.035))
	_limb(weapon, Vector3(0, 0.04, 0), Vector3(-0.36, -0.34, 0.045), 0.29, 0.18, stone)
	_limb(weapon, Vector3(-0.36, -0.325, 0.04), Vector3(-0.45, -0.68, 0.25), 0.175, 0.125, patina)
	_plaque(weapon, Vector3(-0.18, -0.11, 0.17), PackedVector2Array([
		Vector2(-0.29, -0.11), Vector2(-0.145, 0.225), Vector2(0.115, 0.22),
		Vector2(0.215, 0.04), Vector2(0.09, -0.227), Vector2(-0.124, -0.26)
	]), 0.14, chiseled)
	_limb(weapon, Vector3(-0.405, -0.57, 0.21), Vector3(-0.61, -1.18, 0.33), 0.085, 0.107, brass)
	_profile(weapon, Vector3(-0.61, 0, 0.33), [
		Vector3(0.10, -1.49, 0.12), Vector3(0.26, -1.36, 0.24), Vector3(0.23, -1.13, 0.22),
		Vector3(0.116, -1.01, 0.11)
	], 8, bronze, PI / 8)
	_profile(weapon, Vector3(-0.61, 0, 0.33), [
		Vector3(0.25, -1.38, 0.23), Vector3(0.27, -1.34, 0.25), Vector3(0.26, -1.30, 0.24)
	], 8, brass, PI / 8)
	return root

static func lesser_enemy(variant_name: String) -> Node3D:
	var variant := variant_name.to_lower()
	if "chime" in variant or "talon" in variant:
		return _rook("talon" in variant)
	return _sentinel("sexton" in variant or "glass" in variant or "elite" in variant)

static func _rook(is_talon: bool) -> Node3D:
	var root := _rig("LeadTalon" if is_talon else "GutterChime")
	var body: Node3D = root.get_node("Body")
	var frame := _material("#43526a" if is_talon else "#557572", 0.86)
	var wing := _material("#657e96" if is_talon else "#91a692", 0.65, 0.18)
	var bronze := _material("#a97351", 0.53, 0.38)
	var dark := _material("#262f38", 0.8)
	var light := _material("#ffb84f" if is_talon else "#9be5bf", 0.58, 0.0, 0.74)
	for side in [-1, 1]:
		var x: float = side * 0.18
		_limb(body, Vector3(x, 0.61, -0.03), Vector3(x * 1.12, 0.14, 0.10), 0.08, 0.063, bronze)
		for talon in [-1, 0, 1]:
			_limb(body, Vector3(x * 1.12, 0.12, 0.06), Vector3(x + talon * 0.096, 0.028, 0.39), 0.054, 0.028, dark)
	_profile(body, Vector3.ZERO, [
		Vector3(0.19, 0.39, 0.22), Vector3(0.31, 0.68, 0.35),
		Vector3(0.30, 1.05, 0.38), Vector3(0.18, 1.25, 0.21)
	], 8, frame)
	_profile(body, Vector3(0, 0, 0.20), [
		Vector3(0.12, 1.08, 0.12), Vector3(0.235, 1.27, 0.22),
		Vector3(0.21, 1.53, 0.17), Vector3(0.09, 1.67, 0.10)
	], 8, wing, PI / 8)
	_limb(body, Vector3(0, 1.337, 0.33), Vector3(0, 1.205, 0.65), 0.13, 0.018, bronze, 5)
	for side in [-1, 1]:
		var pivot := _arm(body, "LeftArm" if side == 1 else "RightArm", Vector3(side * 0.25, 1.08, -0.08))
		_limb(pivot, Vector3.ZERO, Vector3(side * 0.46, 0.13, -0.10), 0.16, 0.12, frame, 7)
		for blade in range(4):
			var from := Vector3(side * (0.16 + blade * 0.095), 0.012 + blade * 0.035, -0.04 - blade * 0.02)
			var to := Vector3(side * (0.32 + blade * 0.12), -0.55 + blade * 0.15, -0.25 - blade * 0.06)
			_limb(pivot, from, to, 0.10, 0.022, wing, 5)
		_box(body, Vector3(side * 0.133, 1.397, 0.38), Vector3(0.12, 0.082, 0.04), dark, Vector3(0, side * 0.5, 0))
		_box(body, Vector3(side * 0.132, 1.400, 0.401), Vector3(0.071, 0.021, 0.019), light, Vector3(0, side * 0.5, 0))
	_torus(body, Vector3(0, 0.85, 0.353), 0.09, 0.128, bronze)
	if is_talon:
		root.scale = Vector3.ONE * 1.13
	return root

static func _sentinel(is_glass: bool) -> Node3D:
	var root := _rig("GlassSexton" if is_glass else "CorrodedBeadle")
	var body: Node3D = root.get_node("Body")
	var fabric := _material("#454356" if is_glass else "#354241", 0.93)
	var stone := _material("#5e5c79" if is_glass else "#71807a", 0.9)
	var plate := _material("#9497bf" if is_glass else "#af7b58", 0.53, 0.34)
	var inset := _material("#272839", 0.8)
	var light := _material("#d7a5f7" if is_glass else "#c9dd87", 0.50, 0.12, 0.77)
	for side in [-1, 1]:
		var x: float = side * 0.205
		var toe := 0.18 if side == 1 else -0.07
		_limb(body, Vector3(x, 0.83, -0.05), Vector3(x * 1.19, 0.12, toe), 0.13, 0.10, fabric)
		_profile(body, Vector3(x * 1.18, 0, toe + 0.092), [
			Vector3(0.15, 0, 0.205), Vector3(0.16, 0.12, 0.21), Vector3(0.115, 0.21, 0.114)
		], 8, stone, PI / 8)
	_profile(body, Vector3.ZERO, [
		Vector3(0.35, 0.45, 0.23), Vector3(0.26, 0.91, 0.24),
		Vector3(0.38, 1.50, 0.23), Vector3(0.27, 1.67, 0.19)
	], 8, fabric)
	_box(body, Vector3(0, 1.35, 0.224), Vector3(0.43, 0.34, 0.082), plate, Vector3(-0.12, 0, 0))
	_box(body, Vector3(0, 1.36, 0.273), Vector3(0.22, 0.061, 0.026), light, Vector3(-0.12, 0, 0))
	_profile(body, Vector3(0, 0, -0.016), [
		Vector3(0.10, 1.66, 0.14), Vector3(0.25, 1.84, 0.22), Vector3(0.24, 2.11, 0.19),
		Vector3(0.12, 2.30, 0.138), Vector3(0.046, 2.41, 0.06)
	], 8, stone, PI / 8)
	_box(body, Vector3(0, 1.996, 0.188), Vector3(0.29, 0.12, 0.057), inset)
	_box(body, Vector3(0, 1.994, 0.22), Vector3(0.18, 0.031, 0.018), light)
	var left := _arm(body, "LeftArm", Vector3(0.34, 1.48, 0))
	_limb(left, Vector3(0, 0.04, 0), Vector3(0.20, -0.28, 0.05), 0.18, 0.11, stone)
	_limb(left, Vector3(0.20, -0.28, 0.05), Vector3(0.22, -0.52, 0.25), 0.12, 0.1, fabric)
	_box(left, Vector3(0.21, -0.45, 0.26), Vector3(0.23, 0.30, 0.09), plate, Vector3(0.25, 0, -0.22))
	var right := _arm(body, "RightArm", Vector3(-0.34, 1.48, 0))
	_limb(right, Vector3(0, 0.04, 0), Vector3(-0.16, -0.28, 0.05), 0.17, 0.10, stone)
	_limb(right, Vector3(-0.16, -0.28, 0.05), Vector3(-0.25, -0.45, 0.29), 0.12, 0.11, plate)
	_limb(right, Vector3(-0.22, -1.20, 0.20), Vector3(-0.36, 0.60, 0.41), 0.042, 0.050, inset)
	if is_glass:
		_torus(right, Vector3(-0.36, 0.65, 0.44), 0.125, 0.166, plate)
		_limb(right, Vector3(-0.36, 0.50, 0.443), Vector3(-0.36, 0.80, 0.443), 0.046, 0.019, light, 5)
	else:
		_limb(right, Vector3(-0.36, 0.60, 0.27), Vector3(-0.37, 0.63, 0.55), 0.10, 0.13, plate, 8)
	return root

static func _rig(rig_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = rig_name
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	return root

static func _arm(body: Node3D, arm_name: String, at: Vector3) -> Node3D:
	var arm := Node3D.new()
	arm.name = arm_name
	body.add_child(arm)
	arm.position = at
	return arm

static func _head(body: Node3D, height: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Head"
	body.add_child(pivot)
	pivot.position.y = height
	var geometry := Node3D.new()
	pivot.add_child(geometry)
	geometry.position.y = -height
	return geometry

static func _material(tint: String, roughness: float, metalness: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = roughness
	material.metallic = metalness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = Color(tint)
		material.emission_energy_multiplier = glow
		return material
	dress(material)
	return material

static func dress(material: StandardMaterial3D) -> void:
	# Fine mottling, a shallow bump and a soft rim keep plain surfaces from looking like plastic.
	material.albedo_texture = _surface_grain()
	material.normal_enabled = true
	material.normal_texture = _surface_bump()
	material.normal_scale = 0.38
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 1.7
	material.rim_enabled = true
	material.rim = 0.42
	material.rim_tint = 0.35

static var _grain_texture: ImageTexture
static var _bump_texture: ImageTexture

static func _grain_image() -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.018
	noise.fractal_octaves = 5
	return noise.get_seamless_image(256, 256)

static func _surface_grain() -> ImageTexture:
	if _grain_texture == null:
		var image := _grain_image()
		image.convert(Image.FORMAT_RGB8)
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var shade := 0.70 + 0.42 * image.get_pixel(x, y).r
				image.set_pixel(x, y, Color(shade, shade, shade))
		image.generate_mipmaps()
		_grain_texture = ImageTexture.create_from_image(image)
	return _grain_texture

static func _surface_bump() -> ImageTexture:
	if _bump_texture == null:
		var image := _grain_image()
		image.convert(Image.FORMAT_RGBA8)
		image.bump_map_to_normal_map(5.0)
		image.generate_mipmaps()
		_bump_texture = ImageTexture.create_from_image(image)
	return _bump_texture

static func _weathered(base: String, stain: String, roughness: float, metalness: float,
		grain_scale: float) -> ShaderMaterial:
	if weathering_shader == null:
		weathering_shader = Shader.new()
		weathering_shader.code = WEATHERING_SHADER
	var material := ShaderMaterial.new()
	material.shader = weathering_shader
	material.set_shader_parameter("base_tint", Color(base))
	material.set_shader_parameter("stain_tint", Color(stain))
	material.set_shader_parameter("roughness_base", roughness)
	material.set_shader_parameter("metalness_base", metalness)
	material.set_shader_parameter("grain_scale", grain_scale)
	return material

static func _mesh(host: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	host.add_child(instance)
	return instance

static func _box(host: Node3D, at: Vector3, dimensions: Vector3, material: Material,
		angles: Vector3 = Vector3.ZERO) -> void:
	var instance := _mesh(host, rounded_box(dimensions), material)
	instance.position = at
	instance.rotation = angles

static var _boxes := {}

# A box with rounded edges that catch the light. Meshes are shared by size.
static func rounded_box(dimensions: Vector3, softness := 0.3) -> ArrayMesh:
	var key := "%.3f,%.3f,%.3f,%.2f" % [dimensions.x, dimensions.y, dimensions.z, softness]
	if _boxes.has(key):
		return _boxes[key]
	var half := dimensions.abs() * 0.5
	var radius := minf(0.07, minf(half.x, minf(half.y, half.z)) * 2.0 * softness)
	var inner := half - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for axis in range(3):
		var across := (axis + 1) % 3
		var along := (axis + 2) % 3
		for side in [-1.0, 1.0]:
			var columns := [-half[across], -half[across] + radius * 0.42, -inner[across], inner[across], half[across] - radius * 0.42, half[across]]
			var rows := [-half[along], -half[along] + radius * 0.42, -inner[along], inner[along], half[along] - radius * 0.42, half[along]]
			for column in columns:
				for row in rows:
					var point := Vector3.ZERO
					point[axis] = side * half[axis]
					point[across] = column
					point[along] = row
					var core := point.clamp(-inner, inner)
					var normal := (point - core).normalized()
					surface.set_normal(normal)
					surface.add_vertex(core + normal * radius)
			for column in range(5):
				for row in range(5):
					var a := base + column * 6 + row
					var quad := [a, a + 1, a + 7, a, a + 7, a + 6] if side > 0.0 else [a, a + 7, a + 1, a, a + 6, a + 7]
					for index in quad:
						surface.add_index(index)
			base += 36
	_boxes[key] = surface.commit()
	return _boxes[key]

# A tapered limb with domed ends, so joints meet without flat discs showing.
static func _limb(host: Node3D, start: Vector3, finish: Vector3, start_radius: float, finish_radius: float,
		material: Material, facets: int = 8) -> void:
	var direction := finish - start
	var length := direction.length()
	var sides := 8 if maxf(start_radius, finish_radius) < 0.03 else maxi(16, facets * 2)
	var rings: Array = []
	var dome := 0.0 if facets < 5 else 0.55
	if dome > 0.0:
		for step in range(3):
			var angle := PI * 0.5 * step / 3.0
			rings.append(Vector3(start_radius * sin(angle), -length * 0.5 - start_radius * dome * cos(angle), start_radius * sin(angle)))
	rings.append(Vector3(start_radius, -length * 0.5, start_radius))
	rings.append(Vector3(finish_radius, length * 0.5, finish_radius))
	if dome > 0.0:
		for step in range(1, 4):
			var angle := PI * 0.5 * step / 3.0
			rings.append(Vector3(finish_radius * cos(angle), length * 0.5 + finish_radius * dome * sin(angle), finish_radius * cos(angle)))
	var instance := _mesh(host, _turned(rings, sides, 0.0), material)
	instance.position = (start + finish) * 0.5
	if direction.normalized().dot(Vector3.UP) < -0.9999:
		instance.rotation.x = PI
	else:
		instance.quaternion = Quaternion(Vector3.UP, direction.normalized())

static func _torus(host: Node3D, at: Vector3, inner: float, outer: float,
		material: Material, facets: int = 10) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = maxi(32, facets * 2) if facets > 6 else facets
	mesh.ring_segments = 10
	var instance := _mesh(host, mesh, material)
	instance.position = at
	instance.rotation.x = PI / 2.0

# A smooth-shaded surface through (x radius, height, z radius) rings.
static func _turned(rings: Array, sides: int, phase: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(rings.size()):
		var row: Vector3 = rings[ring]
		var slope: Vector3 = rings[mini(ring + 1, rings.size() - 1)] - rings[maxi(ring - 1, 0)]
		for step in range(sides + 1):
			var angle := TAU * step / sides + phase
			var up := Vector3(slope.x * cos(angle), slope.y, slope.z * sin(angle))
			var around := Vector3(-maxf(row.x, 0.001) * sin(angle), 0.0, maxf(row.z, 0.001) * cos(angle))
			var normal := up.cross(around).normalized()
			if slope.length_squared() < 0.0000001:
				normal = Vector3(cos(angle), 0.0, sin(angle))
			surface.set_normal(normal)
			surface.add_vertex(_ring_point(row, angle))
	var width := sides + 1
	for ring in range(rings.size() - 1):
		for step in range(sides):
			var a := ring * width + step
			for index in [a, a + 1, a + width + 1, a, a + width + 1, a + width]:
				surface.add_index(index)
	var base := rings.size() * width
	for cap in [0, rings.size() - 1]:
		var row: Vector3 = rings[cap]
		if row.x < 0.002:
			continue
		var normal := Vector3.DOWN if cap == 0 else Vector3.UP
		surface.set_normal(normal)
		surface.add_vertex(Vector3(0, row.y, 0))
		for step in range(sides + 1):
			surface.set_normal(normal)
			surface.add_vertex(_ring_point(row, TAU * step / sides + phase))
		for step in range(sides):
			var triangle := [base, base + step + 2, base + step + 1] if cap == 0 else [base, base + step + 1, base + step + 2]
			for index in triangle:
				surface.add_index(index)
		base += sides + 2
	return surface.commit()

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var flip := normal.dot(facing) > 0.0
	var vertices := [a, c, b] if flip else [a, b, c]
	for at in vertices:
		surface.set_normal(normal if flip else -normal)
		surface.add_vertex(at)

# Profiles use (x radius, height, z radius). Round forms are drawn as smooth
# curves through the rings. Profiles with six or fewer sides stay faceted, for
# roofs, crystals and cut stone.
static func _profile(host: Node3D, at: Vector3, rings: Array, facets: int, material: Material,
		phase: float = 0.0) -> void:
	if facets > 6:
		# Details sit on the flat sides of the original polygon, so the curve stays inside them.
		var inset := cos(PI / facets)
		var slimmer := rings.map(func(ring): return Vector3(ring.x * inset, ring.y, ring.z * inset))
		var smooth_instance := _mesh(host, _turned(_curve_rings(slimmer), maxi(24, facets * 2), phase), material)
		smooth_instance.position = at
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for step in range(facets):
		var angle := TAU * float(step) / facets + phase
		var next_angle := TAU * float(step + 1) / facets + phase
		var facing := Vector3(cos((angle + next_angle) * 0.5), 0, sin((angle + next_angle) * 0.5))
		for ring in range(rings.size() - 1):
			var a := _ring_point(rings[ring], angle)
			var b := _ring_point(rings[ring], next_angle)
			var c := _ring_point(rings[ring + 1], next_angle)
			var d := _ring_point(rings[ring + 1], angle)
			_triangle(surface, a, b, c, facing)
			_triangle(surface, a, c, d, facing)
		for cap in [0, rings.size() - 1]:
			var row: Vector3 = rings[cap]
			_triangle(surface, Vector3(0, row.y, 0), _ring_point(row, angle),
				_ring_point(row, next_angle), Vector3.DOWN if cap == 0 else Vector3.UP)
	var instance := _mesh(host, surface.commit(), material)
	instance.position = at

# Adds points between rings along a gentle curve and eases the two end edges.
static func _curve_rings(rings: Array) -> Array:
	var result: Array = []
	for ring in range(rings.size() - 1):
		var a: Vector3 = rings[ring]
		var b: Vector3 = rings[ring + 1]
		var before: Vector3 = rings[maxi(ring - 1, 0)]
		var after: Vector3 = rings[mini(ring + 2, rings.size() - 1)]
		var reach := a.distance_to(b)
		var into := (b - before).normalized() * reach * 0.62
		var out := (after - a).normalized() * reach * 0.62
		for step in range(4):
			var t := step / 4.0
			var squared := t * t
			var cubed := squared * t
			var point := a * (2.0 * cubed - 3.0 * squared + 1.0) + into * (cubed - 2.0 * squared + t) \
				+ b * (3.0 * squared - 2.0 * cubed) + out * (cubed - squared)
			point.x = maxf(point.x, 0.0)
			point.z = maxf(point.z, 0.0)
			result.append(point)
	result.append(rings[-1])
	for end in [0, result.size() - 1]:
		var edge: Vector3 = result[end]
		var near: Vector3 = result[1 if end == 0 else result.size() - 2]
		var lip := minf(0.02, minf(edge.x, edge.z) * 0.2)
		if lip > 0.002:
			var rolled := Vector3(edge.x - lip, edge.y, edge.z - lip)
			var eased := edge.move_toward(near, minf(lip, edge.distance_to(near) * 0.5))
			if end == 0:
				result[0] = eased
				result.push_front(rolled)
			else:
				result[-1] = eased
				result.append(rolled)
	return result

static func _ring_point(row: Vector3, angle: float) -> Vector3:
	return Vector3(row.x * cos(angle), row.y, row.z * sin(angle))

static func _plaque(host: Node3D, at: Vector3, outline: PackedVector2Array, thickness: float, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(outline)
	var lip := minf(0.016, thickness * 0.45)
	var face := _inset(outline, lip * 1.3)
	for index in range(0, triangles.size(), 3):
		var a := outline[triangles[index]]
		var b := outline[triangles[index + 1]]
		var c := outline[triangles[index + 2]]
		_triangle(surface, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(c.x, c.y, 0), Vector3.FORWARD)
		a = face[triangles[index]]
		b = face[triangles[index + 1]]
		c = face[triangles[index + 2]]
		_triangle(surface, Vector3(a.x, a.y, thickness), Vector3(b.x, b.y, thickness),
			Vector3(c.x, c.y, thickness), Vector3.BACK)
	var area := 0.0
	for index in range(outline.size()):
		area += outline[index].cross(outline[(index + 1) % outline.size()])
	var winding := 1.0 if area > 0.0 else -1.0
	for index in range(outline.size()):
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		var edge := b - a
		var outward := Vector3(edge.y, -edge.x, 0) * winding
		var rim := thickness - lip
		var c := face[index]
		var d := face[(index + 1) % outline.size()]
		_triangle(surface, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, rim), outward)
		_triangle(surface, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, rim), Vector3(a.x, a.y, rim), outward)
		var slope := outward.normalized() + Vector3.BACK
		_triangle(surface, Vector3(a.x, a.y, rim), Vector3(b.x, b.y, rim), Vector3(d.x, d.y, thickness), slope)
		_triangle(surface, Vector3(a.x, a.y, rim), Vector3(d.x, d.y, thickness), Vector3(c.x, c.y, thickness), slope)
	var instance := _mesh(host, surface.commit(), material)
	instance.position = at

static func _inset(outline: PackedVector2Array, amount: float) -> PackedVector2Array:
	var area := 0.0
	for index in range(outline.size()):
		area += outline[index].cross(outline[(index + 1) % outline.size()])
	var winding := 1.0 if area > 0.0 else -1.0
	var result := PackedVector2Array()
	for index in range(outline.size()):
		var here := outline[index]
		var back := (here - outline[posmod(index - 1, outline.size())]).normalized()
		var ahead := (outline[(index + 1) % outline.size()] - here).normalized()
		var normal := (Vector2(-back.y, back.x) + Vector2(-ahead.y, ahead.x)).normalized() * winding
		result.append(here + normal * amount)
	return result

static func _cape(host: Node3D, outer: StandardMaterial3D, trim: Material) -> void:
	var cloth: StandardMaterial3D = outer.duplicate()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var panels := 48
	var rows := 14
	for row in range(rows + 1):
		for panel in range(panels + 1):
			surface.set_uv(Vector2(panel, row))
			surface.add_vertex(_cloth_point(3.0 * row / rows, -1.78 + 3.56 * panel / panels))
	for row in range(rows):
		for panel in range(panels):
			var a := row * (panels + 1) + panel
			for index in [a, a + 1, a + panels + 2, a, a + panels + 2, a + panels + 1]:
				surface.add_index(index)
	surface.generate_normals()
	for panel in range(0, panels, 2):
		_limb(host, _cloth_point(3.0, -1.78 + 3.56 * panel / panels),
			_cloth_point(3.0, -1.78 + 3.56 * (panel + 2) / panels), 0.009, 0.009, trim, 5)
	_mesh(host, surface.commit(), cloth)

static func _cloth_point(row: float, angle: float) -> Vector3:
	var low := mini(int(row), 2)
	var blend := row - low
	var width := lerpf([0.34, 0.44, 0.51, 0.62][low], [0.34, 0.44, 0.51, 0.62][low + 1], blend)
	var depth := lerpf([0.15, 0.25, 0.33, 0.42][low], [0.15, 0.25, 0.33, 0.42][low + 1], blend)
	var height := lerpf([1.77, 1.51, 0.86, 0.26][low], [1.77, 1.51, 0.86, 0.26][low + 1], blend)
	var fold := cos(angle * 9.0) * row * 0.021
	height += maxf(0.0, row - 2.0) * (0.071 * sin(angle * 4.8) + 0.073 * angle)
	return Vector3((width + fold * 0.4) * sin(angle), height, -0.115 - (depth + fold) * cos(angle))
