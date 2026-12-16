shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;

// A dome of hexagonal panes. A bright band climbs it as the guard goes up.
uniform vec4 tint : source_color = vec4(0.45, 0.82, 0.95, 1.0);
uniform float rise = 0.0;
uniform float fade = 1.0;

float hexagon(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.5, 0.8660254)), p.x);
}

void fragment() {
	vec2 cell = vec2(UV.x * 22.0, UV.y * 11.0);
	vec2 size = vec2(1.0, 1.7320508);
	vec2 a = mod(cell, size) - size * 0.5;
	vec2 b = mod(cell - size * 0.5, size) - size * 0.5;
	vec2 nearest = dot(a, a) < dot(b, b) ? a : b;
	float lines = smoothstep(0.415, 0.49, hexagon(nearest));
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.6);
	float height = 1.0 - UV.y;
	float band = smoothstep(0.20, 0.0, abs(height - rise));
	float built = smoothstep(rise + 0.05, rise - 0.10, height);
	float strength = (rim * 0.95 + lines * (0.16 + rim * 0.5) + 0.035) * built + band * (0.30 + lines * 0.9);
	strength *= fade;
	ALBEDO = mix(tint.rgb, vec3(1.0), band * 0.4) * strength;
	ALPHA = clamp(strength, 0.0, 1.0);
}
