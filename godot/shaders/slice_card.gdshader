shader_type canvas_item;
// Procedural card face for the vertical slice. The rect is the card plus a
// MARGIN on every side for the playable glow. Every shape is a signed distance
// in card pixels, so the face stays crisp at any scale.

const float MARGIN = 18.0;
const float WIDTH = 220.0;

// The campaign card is taller and gives more of itself to rules text.
uniform float card_height = 300.0;
uniform float window_middle = 113.0;
uniform float window_half = 58.0;
uniform float plaque_middle = 180.0;
uniform float text_top = 190.0;
uniform vec4 gem_color : source_color = vec4(0.0);
uniform float dim = 0.0;

uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec4 body_color : source_color = vec4(0.35, 0.12, 0.1, 1.0);
uniform vec4 rim_color : source_color = vec4(0.88, 0.44, 0.31, 1.0);
uniform vec4 banner_color : source_color = vec4(0.36, 0.35, 0.33, 1.0);
uniform int window_shape = 0; // 0 attack, 1 skill, 2 power
uniform float playable = 0.0;
uniform float highlight = 0.0;
uniform float dissolve = 0.0;
uniform float back = 0.0;
uniform float affordable = 1.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.78, 0.36, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		total += noise(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return total;
}

float round_box(vec2 p, vec2 center, vec2 half_size, float radius) {
	vec2 q = abs(p - center) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float window_distance(vec2 p) {
	vec2 center = vec2(110.0, window_middle);
	vec2 half_size = vec2(89.0, window_half);
	if (window_shape == 2) {
		vec2 q = (p - center) / half_size;
		return (length(q) - 1.0) * min(half_size.x, half_size.y);
	}
	float box = round_box(p, center, half_size, window_shape == 1 ? 7.0 : 2.0);
	if (window_shape == 0) {
		// A pointed top: two chamfers meet above the center of the art.
		vec2 q = vec2(abs(p.x - center.x), center.y - p.y);
		float chamfer = (q.x * 0.42 + q.y - (half_size.y + 10.0)) * 0.92;
		box = max(box, chamfer);
	}
	return box;
}

float fill(float d) {
	return clamp(0.5 - d, 0.0, 1.0);
}

vec3 bronze(vec2 p, float light) {
	float grain = fbm(p * vec2(0.09, 0.05));
	vec3 base = mix(vec3(0.33, 0.22, 0.12), vec3(0.79, 0.58, 0.32), light);
	return base * (0.78 + grain * 0.42);
}

void fragment() {
	vec2 CARD = vec2(WIDTH, card_height);
	vec2 p = UV * (CARD + 2.0 * MARGIN) - MARGIN;
	vec2 center = CARD * 0.5;
	float outer = round_box(p, center, center, 15.0);
	float inner = round_box(p, center, center - 9.0, 9.0);
	vec4 result = vec4(0.0);

	// Glow outside the frame.
	float pulse = 0.82 + 0.18 * sin(TIME * 4.2);
	float glow = max(playable * pulse, highlight * 1.25);
	if (outer > 0.0) {
		float halo = exp(-outer / 6.5) * glow;
		result = vec4(glow_color.rgb, clamp(halo, 0.0, 1.0));
		float shadow = exp(-max(round_box(p - vec2(0.0, 6.0), center, center, 15.0), 0.0) / 5.0) * 0.55;
		result = mix(vec4(0.0, 0.0, 0.0, shadow), result, clamp(halo * 1.4, 0.0, 1.0));
		result.a = max(result.a, shadow * (1.0 - halo));
	} else {
		float grime = fbm(p * 0.045 + 3.1);
		float vertical = 1.0 - p.y / CARD.y;
		// Bronze frame with a bevel lit from the upper left.
		vec3 frame = bronze(p, 0.35 + 0.45 * vertical);
		float bevel = smoothstep(-2.5, -0.2, outer);
		frame += vec3(0.45, 0.35, 0.2) * bevel * 0.55;
		vec3 color = frame;
		// Card body, a dark lacquer tinted by card type.
		vec3 body = body_color.rgb * (0.72 + 0.55 * grime) * (0.85 + 0.3 * vertical);
		body += rim_color.rgb * 0.05 * fbm(p * 0.2);
		float body_mask = fill(inner);
		color = mix(color, body, body_mask);
		// Type-colored rim just inside the frame.
		float rim = smoothstep(2.4, 0.0, abs(inner + 1.6));
		color = mix(color, rim_color.rgb * 1.05, rim * 0.85);

		if (back > 0.5) {
			// Card back: concentric bell rings and a central clapper sigil.
			float r = length(p - center);
			float rings = smoothstep(1.4, 0.0, abs(fract(r / 22.0) - 0.5) * 22.0 - 2.0);
			vec3 sigil = mix(vec3(0.07, 0.12, 0.16), vec3(0.11, 0.2, 0.24), grime);
			sigil += vec3(0.75, 0.55, 0.3) * rings * 0.35 * smoothstep(120.0, 20.0, r);
			float bell = round_box(p, center + vec2(0.0, -6.0), vec2(26.0, 34.0), 24.0);
			sigil = mix(sigil, bronze(p, 0.8), fill(bell) * 0.9);
			sigil = mix(sigil, vec3(1.0, 0.62, 0.3), fill(length(p - center - vec2(0.0, 34.0)) - 7.0));
			color = mix(color, sigil, body_mask);
		} else {
			// Description panel.
			float text_panel = round_box(p, vec2(110.0, (text_top + card_height - 10.0) * 0.5), vec2(96.0, (card_height - 10.0 - text_top) * 0.5), 8.0);
			color = mix(color, color * 0.55, fill(text_panel) * 0.8);
			// Art window, inner shadow and a fine bronze lip.
			float window = window_distance(p);
			// Fills the window and crops top and bottom evenly, keeping the picture's own shape.
			vec2 art_uv = (p - vec2(21.0, window_middle - 63.0)) / vec2(178.0, 126.0);
			vec3 picture = texture(art, art_uv).rgb;
			float inner_shadow = smoothstep(-9.0, 0.0, window);
			picture *= 1.12 - inner_shadow * 0.55;
			color = mix(color, picture, fill(window));
			float lip = smoothstep(1.6, 0.0, abs(window - 1.2));
			color = mix(color, bronze(p, 0.95) * 1.15, lip);
			// Type plaque under the art.
			float plaque = round_box(p, vec2(110.0, plaque_middle), vec2(33.0, 9.0), 5.0);
			color = mix(color, bronze(p, 0.25) * 0.8, fill(plaque));
			color = mix(color, rim_color.rgb, smoothstep(1.2, 0.0, abs(plaque)) * 0.9);
			// A cut gem in the lower frame shows rarity.
			if (gem_color.a > 0.0) {
				vec2 g = p - vec2(110.0, card_height - 10.5);
				float gem = abs(g.x) * 0.82 + abs(g.y) - 8.5;
				float facet = 0.55 + 0.45 * step(0.0, -g.y) + 0.35 * step(0.0, -g.x) * step(0.0, -g.y);
				color = mix(color, vec3(0.05, 0.03, 0.02), fill(gem - 2.5));
				color = mix(color, bronze(p, 0.95), fill(gem - 1.4));
				color = mix(color, gem_color.rgb * facet * 1.15, fill(gem));
			}
			// Name ribbon with folded tails beyond the frame.
			float ribbon_y = abs(p.y - 32.0);
			float notch = abs(p.x - 110.0) - (113.0 - (15.0 - ribbon_y) * 0.5);
			float ribbon = max(ribbon_y - 15.0, notch);
			float tail = step(101.0, abs(p.x - 110.0));
			vec3 cloth = banner_color.rgb * (0.78 + 0.32 * (1.0 - ribbon_y / 15.0));
			cloth *= 0.92 + 0.08 * sin(p.x * 0.9);
			cloth *= mix(1.0, 0.62, tail);
			color = mix(color, cloth, fill(ribbon));
			color = mix(color, cloth * 1.5, smoothstep(1.4, 0.0, abs(ribbon + 1.0)) * fill(ribbon - 1.0) * 0.5);
			// Cost medallion: a bronze bell boss with a glowing ember core.
			float boss = length(p - vec2(24.0, 25.0)) - 21.0;
			vec3 coin = bronze(p, 0.7) * (1.0 - 0.35 * smoothstep(-21.0, 0.0, boss));
			float core = length(p - vec2(24.0, 25.0)) - 15.0;
			vec3 ember = mix(vec3(0.35, 0.33, 0.33), mix(vec3(0.95, 0.42, 0.12), vec3(1.0, 0.8, 0.45),
				smoothstep(15.0, 0.0, length(p - vec2(20.0, 20.0)))), affordable);
			coin = mix(coin, ember, fill(core));
			color = mix(color, coin, fill(boss));
			color = mix(color, vec3(0.1, 0.06, 0.03), smoothstep(1.5, 0.0, abs(boss)) * 0.8);
		}
		// Edge darkening and a soft highlight sweep.
		color *= 0.88 + 0.12 * smoothstep(-40.0, -5.0, -abs(outer));
		color += vec3(0.08, 0.07, 0.05) * highlight * smoothstep(-30.0, 0.0, -abs(p.x - 60.0 - p.y * 0.3));
		color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))) * 0.62, dim * 0.62);
		float edge = smoothstep(0.0, -1.0, outer);
		// The glow carries on under the softened outer edge.
		result = vec4(mix(glow_color.rgb, color, max(edge, 1.0 - glow)), max(edge, clamp(glow, 0.0, 1.0)));
	}
	if (dissolve > 0.0) {
		float n = fbm(p * 0.035) * 0.75 + hash(floor(p / 3.0)) * 0.25;
		float cut = dissolve * 1.2 - 0.1;
		if (n < cut) {
			result.a = 0.0;
		} else {
			float band = smoothstep(cut + 0.08, cut, n);
			result.rgb = mix(result.rgb, vec3(1.0, 0.55, 0.15) * 2.0, band);
		}
	}
	COLOR = result;
}
