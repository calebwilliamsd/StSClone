shader_type spatial;

uniform vec4 stone_tint : source_color = vec4(0.24, 0.25, 0.33, 1.0);
uniform float contrast = 0.26;
// Above zero, upright faces are laid in mortared blocks.
uniform float courses = 0.0;
varying vec3 stone_position;
varying vec3 stone_normal;

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grain(vec3 cell) {
	vec3 key = fract(cell * vec3(0.1031, 0.11369, 0.13787));
	key += dot(key, key.yzx + 19.19);
	return fract((key.x + key.y) * key.z);
}

float strata(vec3 point) {
	vec3 cell = floor(point);
	vec3 sub = fract(point);
	sub = sub * sub * (3.0 - 2.0 * sub);
	float a = mix(grain(cell), grain(cell + vec3(1, 0, 0)), sub.x);
	float b = mix(grain(cell + vec3(0, 1, 0)), grain(cell + vec3(1, 1, 0)), sub.x);
	float c = mix(grain(cell + vec3(0, 0, 1)), grain(cell + vec3(1, 0, 1)), sub.x);
	float d = mix(grain(cell + vec3(0, 1, 1)), grain(cell + vec3(1, 1, 1)), sub.x);
	return mix(mix(a, b, sub.y), mix(c, d, sub.y), sub.z);
}

void fragment() {
	// Detail fades with distance so far walls stay calm instead of streaking.
	float near = 1.0 - smoothstep(9.0, 22.0, -VERTEX.z);
	float broad = strata(stone_position * vec3(1.9, 2.3, 1.9));
	float patches = strata(stone_position * 0.55 + 7.0);
	float fine = strata(stone_position * 13.0);
	float shade = (broad - 0.5) * 0.9 + (patches - 0.5) * 0.7 + 0.45 * (fine - 0.5) * near;
	vec3 tilt = vec3(strata(stone_position * 6.0) - 0.5, strata(stone_position * 6.0 + 31.0) - 0.5, 0.0) * 0.34 * near;
	float gap = 0.0;
	if (courses > 0.0 && abs(stone_normal.y) < 0.7) {
		float along = abs(stone_normal.x) > abs(stone_normal.z) ? stone_position.z : stone_position.x;
		vec2 block = vec2(along / 1.25, stone_position.y / 0.56);
		float row = floor(block.y);
		block.x += 0.5 * mod(row, 2.0) + 0.13 * sin(row * 2.7);
		vec2 inside = fract(block);
		vec2 edge = min(inside, 1.0 - inside) * vec2(1.25, 0.56);
		float line = min(edge.x, edge.y) + (fine - 0.5) * 0.018;
		gap = (1.0 - smoothstep(0.012, 0.05, line)) * courses;
		shade += (grain(vec3(floor(block), 3.0)) - 0.5) * 0.75;
		tilt.y += (inside.y > 0.5 ? 1.0 : -1.0) * (1.0 - smoothstep(0.02, 0.09, edge.y)) * 0.5;
	}
	ALBEDO = stone_tint.rgb * max(0.12, 1.0 + shade * contrast * 2.0) * mix(1.0, 0.34, gap);
	NORMAL = normalize(NORMAL + tilt);
	ROUGHNESS = clamp(0.8 + (fine - 0.5) * 0.32, 0.45, 0.98);
}
