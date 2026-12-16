shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

// A sweeping cut: a thin bright crescent that is drawn from one end to the
// other and leaves a soft, torn trail behind it.
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.45, 1.0);
uniform float sweep = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	// 0 at the start of the cut, 1 at its end.
	float along = (atan(p.y, p.x) + 1.75) / 3.5;
	float inside = step(0.0, along) * step(along, 1.0);
	float drawn = smoothstep(sweep, sweep - 0.04, along);
	float age = clamp((sweep - along) / 0.85, 0.0, 1.0);
	float body = sin(clamp(along, 0.0, 1.0) * PI);
	float outer = 0.90;
	float inner = outer - 0.34 * body * (1.0 - age * 0.45);
	float edge = smoothstep(outer + 0.03, outer - 0.015, radius);
	float trail = smoothstep(inner, outer, radius);
	float torn = mix(1.0, smoothstep(0.25, 0.75, noise(vec2(along * 5.0, radius * 26.0))), 0.35 + age * 0.6);
	float core = smoothstep(0.085, 0.0, abs(radius - outer + 0.04)) * body;
	float strength = (pow(trail, 1.8) * torn * 0.85 + core * 1.6) * edge * inside * drawn * (1.0 - age * 0.75) * fade;
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(core * 0.40, 0.0, 1.0)) * strength;
	ALPHA = clamp(strength, 0.0, 1.0);
}
