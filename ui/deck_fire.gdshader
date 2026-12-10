shader_type canvas_item;
// An empty deck's niche glows as in the original (DeckPile, count 0): an even coral-to-peach fire that burns OUT of the
// niche, the way the deck faced (`flow`: from its vanishing point out through the opening): broad soft tongues drift
// that way, hotter at the far side, lighter where they come out; a shining cream-yellow rim along the edge (uneven,
// shimmering); it breathes. (Its light around the opening: deck_fire_halo.gdshader.)

uniform float glow : hint_range(0.0, 1.0) = 1.0;  // faded in and out (DeckPile._fire_to)
uniform float calm = 0.0;  // 1: Reduced effects, a still glow
uniform vec2 aspect = vec2(1.0, 1.0);  // the opening's width and height (px): the flow's scale both ways
uniform vec2 flow = vec2(1.0, 0.0);  // where the fire burns to, on the screen (unit; DeckPile: out of the niche)
uniform float radius = 8.0;  // the opening's corners (px): its glowing rim follows them

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.02; a *= 0.5; }
	return v;
}

void fragment() {
	float t = TIME * (1.0 - calm);
	vec2 px = UV * aspect - aspect * 0.5;
	float d = rounded(px, aspect * 0.5, radius);  // < 0 inside: 0 at the opening's edge
	vec2 f = normalize(flow);
	float along = dot(px, f);  // towards where it burns
	float across = dot(px, vec2(-f.y, f.x));
	float reach = abs(f.x) * aspect.x * 0.5 + abs(f.y) * aspect.y * 0.5;  // half the opening along the flow
	float out_ = clamp(along / reach * 0.5 + 0.5, 0.0, 1.0);  // 0 at the far side, 1 where it comes out
	// broad soft tongues drifting outwards
	float tongue = fbm(vec2(across / 26.0, along / 40.0 - t * 0.9)) * 0.65 + fbm(vec2(across / 12.0 + 4.0, along / 20.0 - t * 1.5)) * 0.35;
	vec3 deep = vec3(0.9, 0.34, 0.28);  // coral red
	vec3 light = vec3(1.0, 0.68, 0.5);  // peach
	vec3 col = mix(deep, light, smoothstep(0.1, 1.0, out_ * 0.7 + tongue * 0.5));
	col *= 0.93 + 0.14 * tongue;  // gently uneven, no thin lines
	// the rim: a shining cream-yellow band along the edge, uneven and shimmering
	float ang = atan(px.y, px.x);
	float shimmer = 0.45 + 0.55 * fbm(vec2(ang * 3.0, t * 0.8) + px * 0.04);
	float rim = smoothstep(-5.0, -0.5, d) * shimmer;
	col = mix(col, vec3(1.0, 0.93, 0.6), clamp(rim, 0.0, 1.0) * 0.85);
	float breathe = 0.94 + 0.06 * sin(t * 2.1 + tongue * 3.0);
	COLOR = vec4(min(col * breathe, vec3(1.0)), glow * 0.96);
}
