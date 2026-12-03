// A card that becomes another each turn in a hand (CardView.shifting): a faint oil-slick sheen, a soft rainbow band
// sliding slowly over it, the colours shifting along it. Light only, low (added to the card). One material for all.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 size = vec2(120.0, 170.0);  // the rect in pixels

vec3 rainbow(float h) {
	return 0.5 + 0.5 * cos(6.2831853 * (h + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec2 uv = UV;
	float diag = uv.x * 0.8 + uv.y * 0.6;
	float t = TIME * 0.11;  // one pass in about 9 seconds
	float at = fract(t) * 2.2 - 0.6;
	float band = exp(-pow((diag - at) / 0.22, 2.0));
	// the film's colours: bands of hue along the diagonal, bent a little by a slow ripple
	float h = diag * 1.6 + sin(uv.y * 5.0 + TIME * 0.4) * 0.08 + TIME * 0.03;
	vec3 film = rainbow(h);
	// round corners: fade the last pixels of each edge
	vec2 px = uv * size;
	float edge = smoothstep(0.0, 6.0, min(min(px.x, size.x - px.x), min(px.y, size.y - px.y)));
	COLOR = vec4(film * (0.05 + band * 0.16) * edge * COLOR.a, 1.0);
}
