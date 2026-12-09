shader_type spatial;
// Character surface for the vertical slice's Blender models: baked cavity
// shading from vertex color, triplanar grime, height-based patina for bronze
// and a soft rim so silhouettes read against the dark vault.

uniform vec4 albedo : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform float roughness = 0.7;
uniform float metallic = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float grime_strength = 0.35;
uniform float grime_scale = 1.6;
uniform vec4 patina_color : source_color = vec4(0.31, 0.56, 0.5, 1.0);
uniform float patina_strength = 0.0;
uniform float patina_height = 1.6;
uniform vec4 rim_color : source_color = vec4(1.0, 0.78, 0.55, 1.0);
uniform float rim_strength = 0.35;
uniform float flash = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float triplanar(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(grime, p.yz).r * w.x + texture(grime, p.xz).r * w.y + texture(grime, p.xy).r * w.z;
}

void fragment() {
	float cavity = COLOR.r;
	float dirt = triplanar(world_position * grime_scale, world_normal);
	float fine = triplanar(world_position * grime_scale * 4.3, world_normal);
	vec3 base = albedo.rgb * mix(1.0, 0.55 + 0.75 * dirt, grime_strength);
	base *= mix(0.92, 1.08, fine);
	float green = patina_strength * smoothstep(0.35, 0.75,
		dirt * 0.8 + (patina_height - world_position.y) * 0.45 + (1.0 - cavity) * 0.9);
	base = mix(base, patina_color.rgb * (0.8 + 0.4 * fine), clamp(green, 0.0, 1.0));
	ALBEDO = base * (0.35 + 0.65 * cavity);
	ROUGHNESS = clamp(roughness + (dirt - 0.5) * 0.25 + green * 0.35, 0.05, 1.0);
	METALLIC = metallic * (1.0 - clamp(green, 0.0, 1.0));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * rim * rim_strength * cavity
		+ vec3(1.0, 0.9, 0.8) * flash;
}
