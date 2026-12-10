shader_type canvas_item;
render_mode blend_add;
// The lava's light around an empty deck's niche (DeckPile): a soft warm glow spilling over the frame, strongest at the
// opening's edge and fading outwards; none inside (the lava is there). Breathes with the lava.

uniform float glow : hint_range(0.0, 1.0) = 1.0;
uniform float calm = 0.0;
uniform vec2 box = vec2(60.0, 120.0);  // the opening's size (px)
uniform float radius = 8.0;  // its corners
uniform float margin = 24.0;  // how far the light reaches (this rect is the opening grown by it)

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 size = box + vec2(margin * 2.0);
	vec2 p = UV * size - size * 0.5;
	float d = rounded(p, box * 0.5, radius);  // < 0 inside the opening
	float t = TIME * (1.0 - calm);
	float breathe = 0.85 + 0.15 * sin(t * 2.1) * sin(t * 1.3 + 1.0);
	float a = exp(-max(d, 0.0) / (margin * 0.3)) * smoothstep(-1.5, 1.5, d) * smoothstep(margin, margin * 0.4, d);  // (gone before this rect's edge)
	float right = mix(0.8, 1.25, UV.x);  // a little brighter on the right
	COLOR = vec4(vec3(1.0, 0.78, 0.76) * a * 0.5 * breathe * right * glow, 1.0);  // a soft pinkish white haze
}
