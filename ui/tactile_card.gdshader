shader_type canvas_item;
// The tactile look (ui/tactile.gd): a card is a stiff sheet with a faint varnish. Turned towards the cursor (only the
// one under it has its own material with a tilt) it goes in a little on that side, in perspective, and catches more
// or less of the lamp; a faint glint of the lamp lies across it where its place on the table puts it. Every card of
// one size shares one material (Tactile.card_material): the glint's place comes from the card's own transform.

uniform vec2 size = vec2(120.0, 170.0);
uniform vec2 tilt = vec2(0.0);  // radians: x turns the right edge away, y the bottom edge (Tactile.TILT at most)
uniform float persp = 650.0;
uniform float place = -1.0;  // where the glint lies when it is not from its place on the screen (the standing deck's)
uniform float gloss = 0.1;  // Tactile.GLOSS (the standing deck's own: data/deck_pile.json)
uniform float shade = 0.08;  // a little darker towards the bottom (the standing deck's own too)
const vec2 TILT = vec2(0.1, 0.08);  // Tactile.TILT

varying vec2 lp;
varying float glint;

void vertex() {
	lp = VERTEX;
	vec2 at = (MODEL_MATRIX * vec4(size * 0.5, 0.0, 1.0)).xy;  // its middle on the screen (1280x720)
	glint = place >= 0.0 ? place : at.x / 1280.0 + at.y / 1600.0;
	vec2 c = size * 0.5;
	vec3 p = vec3(VERTEX - c, 0.0);
	p = vec3(p.x * cos(tilt.x), p.y, p.x * sin(tilt.x));
	p = vec3(p.x, p.y * cos(tilt.y), p.z + p.y * sin(tilt.y));
	VERTEX = c + p.xy * persp / (persp + p.z);
}

void fragment() {
	vec2 uv = lp / size;
	float face = 1.0 + 0.9 * (0.45 * tilt.x + 0.8 * tilt.y);  // turned towards the lamp (up and left): brighter
	face *= 1.04 - shade * clamp(uv.y, 0.0, 1.0);  // a little darker towards the bottom: the light comes from above
	float diag = uv.x * 0.75 + uv.y * 0.55;
	vec2 t = tilt / TILT;  // (how far it turned: -1..1)
	float at = 1.65 - glint * 1.4 + 0.15 * (t.x + t.y);
	float band = exp(-pow((diag - at) / 0.09, 2.0)) + 0.45 * exp(-pow((diag - at + 0.2) / 0.035, 2.0));
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);  // (not on its glow, its shadow)
	float shine = 0.6 + 0.4 * min(1.0, length(t));
	COLOR.rgb = COLOR.rgb * face + vec3(1.0, 0.97, 0.9) * band * shine * gloss * inside;
}
