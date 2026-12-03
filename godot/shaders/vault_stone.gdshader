shader_type spatial;

uniform vec4 stone_tint : source_color = vec4(0.24, 0.25, 0.33, 1.0);
uniform float contrast = 0.26;
varying vec3 stone_position;

void vertex() {
	stone_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float broad = strata(stone_position * vec3(2.7, 4.7, 2.7));
	float fine = strata(stone_position * 17.0);
	float layering = sin(stone_position.y * 34.0 + broad * 6.0 + stone_position.x * 5.0);
	float shade = (broad - 0.5) + 0.35 * (fine - 0.5) + 0.09 * layering;
	ALBEDO = stone_tint.rgb * (1.0 + shade * contrast * 2.0);
	ROUGHNESS = clamp(0.8 + (fine - 0.5) * 0.32, 0.45, 0.98);
}
