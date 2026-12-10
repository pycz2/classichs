shader_type canvas_item;
// The standing deck's back (ui/deck_pile.gd): the card back's picture (drawn flat into a SubViewport) laid over the
// whole face in true perspective: each pixel goes back to the card through the face's homography (inv), so nothing
// is skewed. The picture turned (turn: its up at the card's top, right, bottom, left) and mirrored (flip) as
// data/deck_pile.json says; lit by the lamp (the vertex colour), a faint glint across it (as a card's: Tactile), a
// little darker towards the card's bottom. Rounded corners (radius, px of the card; card_px its size): the face is
// drawn as the rounded outline (DeckPile.rim) and its edge fades over a pixel (antialiased) along the rounded rect.

uniform sampler2D back : filter_linear, repeat_disable;
uniform mat3 inv;  // the node's px -> the card's face (0..1: u right, v down)
uniform int turn = 0;
uniform bool flip = false;
uniform float place = 0.62;  // where the glint lies (0 right, 1 left)
uniform float gloss = 0.1;
uniform float shade = 0.08;
uniform vec2 card_px = vec2(72.0, 104.0);
uniform float radius = 0.0;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 h = inv * vec3(lp, 1.0);
	vec2 uv = clamp(h.xy / h.z, 0.0, 1.0);
	vec2 b = turn == 1 ? vec2(uv.y, 1.0 - uv.x) : turn == 2 ? 1.0 - uv : turn == 3 ? vec2(1.0 - uv.y, uv.x) : uv;
	if (flip) {
		b.x = 1.0 - b.x;
	}
	vec4 c = texture(back, b);
	if (radius > 0.0) {  // (inside the rounded rect: 1; over its edge to 0 within a pixel)
		vec2 p = (h.xy / h.z) * card_px;
		float r = min(radius, min(card_px.x, card_px.y) * 0.5);
		vec2 q = abs(p - card_px * 0.5) - (card_px * 0.5 - r);
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
		c.a *= clamp(0.5 - d / max(length(fwidth(p)), 1e-4), 0.0, 1.0);
	}
	float face = 1.04 - shade * uv.y;
	float diag = uv.x * 0.75 + uv.y * 0.55;
	float at = 1.65 - place * 1.4;
	float band = exp(-pow((diag - at) / 0.09, 2.0)) + 0.45 * exp(-pow((diag - at + 0.2) / 0.035, 2.0));
	COLOR = vec4(c.rgb * COLOR.rgb * face + vec3(1.0, 0.97, 0.9) * band * 0.6 * gloss, c.a * COLOR.a);
}
