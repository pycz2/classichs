shader_type canvas_item;
// An empty deck's niche full of bright magma under a haze (DeckPile, count 0): an orange molten glow, darker towards
// the far side of the niche (where the deck's vanishing point is) and brighter towards the way it faced (`flow`); a
// thick, almost white glow along the opening's edges, uneven, quivering; soft volumes of mist rising out of it, lit
// from below. It fades in when the last card leaves and out when a card comes back (`glow`, DeckPile._fire_to).
// (Its light spilling out of the niche: deck_fire_halo.gdshader.) Smooth noise only: no cells, no stripes.

uniform float glow : hint_range(0.0, 1.0) = 1.0;
uniform float calm = 0.0;  // 1: Reduced effects, a still glow
uniform vec2 aspect = vec2(1.0, 1.0);  // the opening's width and height (px)
uniform vec2 flow = vec2(1.0, 0.0);  // where it burns out to, on the screen (unit; DeckPile: out of the niche)
uniform float radius = 8.0;  // the opening's corners (px)

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec2 grad(vec2 p) {  // a smooth gradient noise (no visible cells)
	float a = fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453) * 6.2831853;
	return vec2(cos(a), sin(a));
}
float gnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(grad(i), f), b = dot(grad(i + vec2(1, 0)), f - vec2(1, 0));
	float c = dot(grad(i + vec2(0, 1)), f - vec2(0, 1)), d = dot(grad(i + vec2(1, 1)), f - vec2(1, 1));
	return 0.5 + 0.7 * mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.55;
	for (int i = 0; i < 4; i++) { v += a * gnoise(p); p = p * 2.1 + vec2(1.7, 9.2); a *= 0.48; }
	return v;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec2 px = UV * aspect - aspect * 0.5;
	float d = rounded(px, aspect * 0.5, radius);  // < 0 inside: 0 at the opening's edge
	vec2 f = normalize(flow);
	float reach = abs(f.x) * aspect.x * 0.5 + abs(f.y) * aspect.y * 0.5;
	float out_ = clamp(dot(px, f) / reach * 0.5 + 0.5, 0.0, 1.0);  // 0 at the far side, 1 where it comes out
	// the magma: a smooth orange glow, slowly moving outwards; deeper and redder at the far side
	float m = fbm(px / 26.0 - f * t * 0.35);
	vec3 col = mix(vec3(0.82, 0.26, 0.03), vec3(1.0, 0.56, 0.06), smoothstep(0.0, 0.85, out_ * 0.6 + m * 0.55));
	// the edges: thick, almost white, uneven along the edge, quivering
	float uneven = smoothstep(0.25, 0.85, fbm(px / 18.0 + vec2(t * 0.4, -t * 0.3)));
	float quiver = 0.9 + 0.1 * sin(t * 21.0) * sin(t * 13.0 + 1.3);
	float width = (8.0 + 8.0 * uneven) * quiver;
	float edge = exp(d / width) * (0.5 + 0.5 * uneven) * smoothstep(-width * 2.6, -width * 0.7, d);
	vec3 hot = mix(vec3(1.0, 0.84, 0.42), vec3(1.0, 0.98, 0.9), smoothstep(0.4, 0.95, edge));
	col = mix(col, hot, clamp(edge * 1.2, 0.0, 1.0));
	// soft volumes of mist rising out of the niche, lit from below
	float mist = fbm(px / 30.0 - f * t * 0.55 + vec2(0.0, 3.0)) * 0.65 + fbm(px / 15.0 - f * t * 0.9) * 0.35;
	mist = smoothstep(0.55, 1.05, mist) * (0.4 + 0.6 * out_);
	vec3 haze = vec3(1.0, 0.86, 0.7) * (0.75 + 0.35 * dot(col, vec3(0.3, 0.55, 0.15)));
	col = mix(col, haze, mist * 0.35);
	float a = clamp(glow * 1.2 - 0.2 * (1.0 - mist), 0.0, 1.0);  // (as it fades in, the mist comes first)
	COLOR = vec4(min(col * mix(0.7, 1.0, glow), vec3(1.0)), a * 0.97);
}
