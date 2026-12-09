shader_type canvas_item;
// The energy orb: a molten bell-metal sphere inside a bronze ring. Charge dims
// the core as Energy is spent.

uniform float charge = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec4 color = vec4(0.0);
	// Outer glow.
	float glow = exp(-max(r - 0.78, 0.0) * 9.0) * (0.25 + 0.45 * charge);
	color = vec4(1.0, 0.55, 0.2, glow * 0.6);
	if (r < 0.84) {
		// Bronze ring with notches like a bell's rim.
		float angle = atan(p.y, p.x);
		float notch = step(0.82, abs(sin(angle * 6.0)));
		vec3 ring = mix(vec3(0.42, 0.28, 0.14), vec3(0.86, 0.64, 0.36), 0.5 + 0.5 * -p.y);
		ring *= 0.85 + 0.15 * notch;
		color = vec4(ring, 1.0);
	}
	if (r < 0.68) {
		vec2 swirl = p * 2.4;
		float t = TIME * 0.6;
		float a = atan(p.y, p.x) + t + r * 3.0;
		float n = noise(vec2(cos(a), sin(a)) * 2.0 + r * 4.0 - t) * 0.6 + noise(swirl * 2.0 + t) * 0.4;
		vec3 hot = mix(vec3(0.75, 0.22, 0.05), vec3(1.0, 0.82, 0.45), n);
		vec3 cold = mix(vec3(0.12, 0.1, 0.12), vec3(0.3, 0.24, 0.24), n);
		vec3 core = mix(cold, hot, charge);
		core *= 1.0 - smoothstep(0.35, 0.68, r) * 0.55;
		core += vec3(1.0, 0.9, 0.7) * smoothstep(0.25, 0.0, length(p - vec2(-0.22, -0.26))) * 0.5;
		color = vec4(core, 1.0);
	}
	float lip = smoothstep(0.02, 0.0, abs(r - 0.68)) + smoothstep(0.02, 0.0, abs(r - 0.84));
	color.rgb = mix(color.rgb, vec3(0.1, 0.06, 0.03), lip * 0.8);
	COLOR = color;
}
