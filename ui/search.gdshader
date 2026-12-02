// Searching for an opponent: a golden portal turning round the hero's portrait. Spiral arms of flame wind in
// towards it, a ring of fire breathes on its edge and embers are drawn in along the spiral; `found` (0 … 1) closes
// the portal in on the portrait with a flash. Light only (added to what is under it), one pass, no textures:
// GLSL ES 3.0, so the web's Compatibility renderer draws it the same.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 size = vec2(408.0, 330.0);  // the rect in pixels
uniform vec2 center = vec2(204.0, 157.0);  // the portrait's centre in it
uniform vec2 radii = vec2(105.0, 113.0);  // the portrait's half size
uniform vec4 glow : source_color = vec4(1.0, 0.74, 0.28, 1.0);
uniform vec4 deep : source_color = vec4(0.55, 0.22, 0.95, 1.0);
uniform float found = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 9.1) * 0.15;
}

void fragment() {
	vec2 px = UV * size;
	vec2 q = (px - center) / radii;  // 1.0 on the portrait's edge
	float r = length(q);
	float ang = atan(q.y, q.x);
	float t = TIME * (1.0 + found * 2.5);
	float edge = mix(1.12, 1.0, found);  // the ring closes in when found
	// the spiral: the angle twisted by the distance, turning; its noise read on a circle (no seam)
	float sp = ang + 2.4 / (r + 0.35) - t * 1.3;
	vec2 on = vec2(cos(sp), sin(sp));
	float n = fbm(on * 1.7 + vec2(r * 2.2 - t * 0.9, t * 0.2));
	float arms = pow(0.5 + 0.5 * sin(sp * 3.0 + n * 5.0), 3.0);
	float ring = exp(-pow((r - edge) * (r < edge ? 11.0 : 6.0), 2.0)) * (0.55 + 0.9 * n) * (0.85 + 0.15 * sin(t * 3.1));  // (sharp inside: the hero stays clear)
	float outside = smoothstep(edge - 0.08, edge + 0.06, r) * (1.0 - smoothstep(edge + 0.1, 1.75, r));
	float flame = ring + outside * arms * n * 1.5;
	vec3 col = mix(deep.rgb, glow.rgb, clamp(n * 1.5 - 0.15 + ring * 0.4, 0.0, 1.0)) * flame;
	// embers drawn in along the spiral: cells in (spiral, distance) space moving inwards
	vec2 cellp = vec2(sp * 14.0 / 6.2831853, r * 7.0 + t * 2.2);  // (14 cells round: no seam where atan jumps)
	vec2 id = floor(cellp);
	vec2 f = fract(cellp) - 0.5;
	float h = hash(vec2(mod(id.x, 14.0), id.y));
	float ember = h > 0.72 ? exp(-dot(f, f) * 26.0) * (0.6 + 0.4 * sin(t * 6.0 + h * 30.0)) : 0.0;
	col += glow.rgb * ember * smoothstep(edge, edge + 0.15, r) * (1.0 - smoothstep(1.3, 1.7, r)) * 0.9;
	// found: a flash running in to the portrait's edge
	col += vec3(1.0, 0.9, 0.6) * found * exp(-pow((r - mix(1.7, 1.0, found)) * 5.0, 2.0)) * 1.2;
	// a soft end before the rect's edges
	vec2 e = min(px, size - px);
	col *= smoothstep(0.0, 18.0, min(e.x, e.y));
	COLOR = vec4(col, 1.0);
}
