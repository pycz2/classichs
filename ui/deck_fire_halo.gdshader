shader_type canvas_item;
render_mode blend_add;
// The light spilling out of an empty deck's niche (DeckPile): a warm glow around the opening that reaches farther the
// way the deck faced (`flow`), with soft volumes of heat haze drifting out that way; none inside (the magma is
// there). It fades to nothing before this rect's edge.

uniform float glow : hint_range(0.0, 1.0) = 1.0;
uniform float calm = 0.0;
uniform vec2 box = vec2(60.0, 120.0);  // the opening's size (px)
uniform float radius = 8.0;
uniform float margin = 40.0;  // this rect is the opening grown by it
uniform vec2 flow = vec2(1.0, 0.0);

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec2 grad(vec2 p) {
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

void fragment() {
	vec2 size = box + vec2(margin * 2.0);
	vec2 p = UV * size - size * 0.5;
	float d = rounded(p, box * 0.5, radius);  // < 0 inside the opening
	vec2 f = normalize(flow);
	float t = TIME * (1.0 - calm);
	// how far it reaches here: short behind, long the way it burns out
	float toward = clamp(dot(normalize(p + vec2(0.0001)), f), -1.0, 1.0);
	float reach = mix(5.0, margin * 0.55, smoothstep(-0.2, 0.9, toward));
	float haze = 0.6 + 0.6 * gnoise(p / 14.0 - f * t * 0.8) * gnoise(p / 23.0 - f * t * 0.45 + vec2(4.0, 1.0));
	float a = exp(-max(d, 0.0) / reach) * smoothstep(-1.5, 1.5, d) * smoothstep(margin, margin * 0.5, d) * haze;
	float breathe = 0.88 + 0.12 * sin(t * 2.1) * sin(t * 1.3 + 1.0);
	COLOR = vec4(vec3(1.0, 0.62, 0.3) * a * 0.55 * breathe * glow, 1.0);
}
