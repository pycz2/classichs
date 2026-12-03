// The looks of what guards or drives a portrait (a minion's oval, a hero's arch), ui/wards.gd, lit from the upper left:
// 0 Divine Shield: a golden bubble over it, a fresnel rim, slow bands of light sliding over the dome; it pops: a flash,
//   cracks, the shards swell out and go;
// 1 Immune: a silver-blue ward round it, a ring of runes slowly turning between two thin lines;
// 2 Enrage: a red ember glow from inside the edge, beating like a heart;
// 3 an aura: soft rings of light rippling out over the board round it (under the minion);
// 4 Dormant: sealed in dark amber, light moving inside it, trapped flecks, a glossy rim; it awakens: the amber cracks
//   and falls away;
// 5 Shadowform: a dark violet smoke veil flowing slowly over a hero, a soft violet rim; it comes with a dark surge.
// One cheap pass over a small rect. The rect's colour: r = a seed (an aura: rgb = its tint), g = a burst (a pop or an
// awakening 0..1; Enrage's flare 1..0), a = how far it has come in (0..1).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform int kind = 0;
uniform vec2 size = vec2(100.0, 120.0);  // the rect in pixels
uniform vec2 center = vec2(50.0, 60.0);  // the oval's centre (arch: the portrait's)
uniform vec2 radii = vec2(36.0, 46.0);  // the oval's half size (arch: half width, the cap's height)
uniform vec4 box = vec4(0.0);  // arch only: x0, y0, x1, y1 of the portrait
uniform float arch = 0.0;  // 1: a hero's arch, 0: an oval
uniform vec3 hole_a = vec3(0.0);  // stat gems left clear: x, y, radius (radius 0: none)
uniform vec3 hole_b = vec3(0.0);
uniform vec3 hole_c = vec3(0.0);

const vec2 LAMP = vec2(-0.42, -0.91);  // Tactile.LIGHT

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float smoke(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 8.1) * 0.15;
}

// How far inside the portrait a pixel is (px; negative outside).
float inside(vec2 px) {
	if (arch < 0.5) {
		vec2 q = (px - center) / radii;
		return (1.0 - length(q)) * min(radii.x, radii.y);
	}
	float cap = box.y + radii.y;
	float sides = min(min(px.x - box.x, box.z - px.x), box.w - px.y);
	if (px.y >= cap) {
		return sides;
	}
	vec2 q = (px - vec2(center.x, cap)) / radii;
	return min((1.0 - length(q)) * radii.y, box.w - px.y);
}

float hole(vec2 px, vec3 h) {
	return h.z > 0.0 ? smoothstep(h.z - 1.5, h.z + 1.0, distance(px, h.xy)) : 1.0;
}

// Cracks: the distance to the nearest border between cells of `cell` px (0 on a crack) and the cell's id.
vec3 cracks(vec2 px, float cell) {
	vec2 g = px / cell;
	vec2 gi = floor(g);
	vec2 gf = fract(g);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 near = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + hash2(gi + o) - gf;
			float dd = dot(r, r);
			if (dd < d1) {
				d2 = d1;
				d1 = dd;
				near = gi + o;
			} else if (dd < d2) {
				d2 = dd;
			}
		}
	}
	return vec3((sqrt(d2) - sqrt(d1)) * cell, near);
}

// A rune in a cell (u across, v along the ring; px from its middle): a few strokes picked by h.
float rune(vec2 p, float h) {
	float s = 9.0;
	vec2 a = abs(p);
	s = min(s, max(a.x - 0.7, a.y - 4.0));  // the stave
	if (h > 0.5) {
		s = min(s, abs(dot(p - vec2(0.0, -1.5), normalize(vec2(1.0, 1.1)))) + max(0.0, abs(p.x - 1.4) - 1.6));  // a branch up right
	} else {
		s = min(s, abs(dot(p - vec2(0.0, 1.0), normalize(vec2(1.0, -1.1)))) + max(0.0, abs(p.x + 1.4) - 1.6));  // a branch down left
	}
	if (fract(h * 7.0) > 0.45) {
		s = min(s, max(abs(p.y + 3.2) - 0.6, abs(p.x) - 2.4));  // a bar at its top
	}
	if (fract(h * 13.0) > 0.6) {
		s = min(s, length(p - vec2(2.4, 2.2)) - 0.9);  // a dot
	}
	return 1.0 - smoothstep(0.0, 0.9, s);
}

void fragment() {
	float seed = COLOR.r * 61.0;
	float burst = COLOR.g;
	float come = COLOR.a;
	vec2 px = UV * size;
	bool is_arch = arch > 0.5;
	vec2 mid = is_arch ? (box.xy + box.zw) * 0.5 : center;
	vec2 half_size = is_arch ? (box.zw - box.xy) * 0.5 : radii;
	float depth = min(half_size.x, half_size.y);
	float holes = hole(px, hole_a) * hole(px, hole_b) * hole(px, hole_c);
	float t = TIME + seed;
	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (kind == 0 || kind == 4) {
		// a dome over the portrait: it swells a little as it breaks
		float swell = 1.0 + 0.22 * burst * burst;
		vec2 p = mid + (px - mid) / swell;
		float out_px = kind == 0 ? 4.0 : 1.5;  // the bubble stands out of the portrait, the amber fills it
		float d = inside(p) + out_px;
		float body = smoothstep(-0.8, 0.8, d);
		float e = clamp(1.0 - d / (depth + out_px), 0.0, 1.0);  // 0 in the middle, 1 at the edge
		vec2 q = (p - mid) / (half_size + out_px);
		float z = sqrt(max(0.0, 1.0 - min(1.0, dot(q, q))));  // the dome's height
		vec2 n = q * 0.9;  // its slope, towards the edge
		float facing = clamp(dot(normalize(n + vec2(0.0001)), -LAMP), -1.0, 1.0);  // the edge turned to the lamp
		float spec = exp(-dot(q - vec2(-0.36, -0.5), q - vec2(-0.36, -0.5)) * 22.0);
		float glint = exp(-dot(q - vec2(-0.3, -0.56), q - vec2(-0.3, -0.56)) * 260.0);
		float rim = exp(-pow(d / 1.6, 2.0));
		if (kind == 0) {
			vec3 gold = vec3(1.0, 0.8, 0.32);
			float fres = pow(e, 2.6);
			float breath = 0.88 + 0.12 * sin(t * 1.6);
			float bands = pow(0.5 + 0.5 * sin((q.x * 1.2 + q.y) * 4.2 - t * 0.9 + z * 2.2), 9.0)
				+ 0.6 * pow(0.5 + 0.5 * sin((q.x - q.y * 0.6) * 3.1 + t * 0.6 - z * 1.7 + 2.0), 12.0);
			float glow = (1.0 - body) * exp(-max(0.0, -d) / 3.5);
			col = gold * (fres * 0.55 + bands * 0.22 * (0.4 + 0.6 * z)) * body * breath
				+ mix(gold, vec3(1.0), 0.45 + 0.35 * facing) * rim * (0.75 + 0.35 * max(facing, 0.0))
				+ gold * glow * 0.5 * breath
				+ vec3(1.0, 0.98, 0.9) * (spec * 0.35 + glint * 0.7) * body;
			alpha = body * (0.06 + fres * 0.22) + rim * 0.35;
		} else {
			// dark amber: the portrait darkened under warm resin; light drifting inside, flecks caught in it
			vec3 amber = mix(vec3(0.42, 0.16, 0.01), vec3(0.95, 0.48, 0.06), z * 0.6);
			vec2 w = p * 0.06;
			float caust = pow(0.5 + 0.25 * sin(w.x * 3.1 + t * 0.5 + sin(w.y * 2.3 - t * 0.37) * 1.7)
				+ 0.25 * sin(w.y * 3.7 - t * 0.41 + sin(w.x * 2.9 + t * 0.29) * 1.5), 3.0);
			vec2 fc = p / 9.0 + seed;
			vec2 fi = floor(fc);
			vec2 fo = fract(fc) - 0.5 - (hash2(fi) - 0.5) * 0.6;
			float fleck = step(0.9, hash(fi + 2.7)) * (1.0 - smoothstep(0.05, 0.14 + 0.06 * hash(fi), length(fo)));
			col = amber * (0.26 + caust * 0.34) * body
				+ vec3(1.0, 0.75, 0.4) * fleck * 0.3 * body
				+ mix(vec3(0.95, 0.6, 0.2), vec3(1.0, 0.92, 0.75), max(facing, 0.0)) * rim * (0.35 + 0.6 * max(facing, 0.0))
				+ vec3(1.0, 0.93, 0.8) * (spec * 0.25 + glint * 0.8) * body;
			alpha = body * (0.46 + 0.14 * e) + rim * 0.2;
		}
		if (burst > 0.0) {
			// it breaks: a flash, then cracks spreading and the shards going one by one
			vec3 c = cracks(p + seed * 13.0, kind == 0 ? 13.0 : 11.0);
			float h = hash(c.yz);
			float line = 1.0 - smoothstep(0.0, 0.6 + 2.2 * burst, c.x);
			float gone = smoothstep(h * 0.75, h * 0.75 + 0.2, burst * 1.15);
			float keep = (1.0 - gone) * (1.0 - smoothstep(0.0, 1.0, line * smoothstep(0.0, 0.25, burst)));
			float flash = exp(-burst * 11.0) * body;
			col = col * keep + (kind == 0 ? vec3(1.0, 0.92, 0.6) : vec3(1.0, 0.7, 0.3)) * line * body * (1.0 - burst) * 0.45
				+ vec3(1.0, 0.95, 0.8) * flash * 0.9;
			alpha = alpha * keep;
			// a ring of light running out of it
			float ring = exp(-pow((inside(px) + 2.0 + burst * 16.0) / 2.0, 2.0)) * (1.0 - burst);
			col += (kind == 0 ? vec3(1.0, 0.85, 0.45) : vec3(1.0, 0.6, 0.2)) * ring * 0.9;
		}
		col *= come;
		alpha *= come;
	} else if (kind == 1) {
		// a ward of runes round the portrait, closing in from outside as it comes
		float d = inside(px) + 6.5 + (1.0 - come) * 10.0;  // 0 on the middle of the band
		vec2 q = (px - mid) / half_size;
		float ang = atan(q.y, q.x);
		vec3 silver = vec3(0.72, 0.86, 1.0);
		float sweep = pow(0.5 + 0.5 * cos(ang + t * 0.9), 10.0) + 0.6 * pow(0.5 + 0.5 * cos(ang - t * 0.55 + 2.0), 14.0);
		float lines = exp(-pow((d - 4.6) / 0.8, 2.0)) + exp(-pow((d + 4.6) / 0.8, 2.0));
		float band = exp(-pow(d / 5.5, 2.0));
		float veil = smoothstep(-5.0, -1.0, -inside(px)) * (1.0 - smoothstep(0.0, 9.0, inside(px))) * step(0.0, inside(px));
		// runes: cells round the band, turning slowly
		float rad = length(half_size) * 0.71 + 6.5;
		float count = floor(TAU * rad / 15.0);
		float a = (ang + t * 0.22) / TAU * count;
		float cell = floor(a);
		vec2 rp = vec2((fract(a) - 0.5) * TAU * rad / count, d);
		float glyph = rune(rp, hash(vec2(cell, seed))) * (0.6 + 0.4 * sin(t * 1.3 + cell * 1.7));
		col = silver * (band * 0.22 + lines * 0.45 + glyph * 0.4) * (0.8 + 0.3 * sweep) + vec3(0.9, 0.96, 1.0) * veil * 0.12
			+ vec3(1.0) * glyph * sweep * 0.15;
		alpha = band * 0.06 + lines * 0.15 + glyph * 0.1;
		col *= come;
		alpha *= come;
	} else if (kind == 2) {
		// Enrage: embers glowing from inside the edge, a heartbeat (a beat and a softer one)
		float d = inside(px);
		vec2 q = (px - mid) / half_size;
		float ang = atan(q.y, q.x);
		float beat = fract(t * 0.75);
		float heart = exp(-pow((beat - 0.1) * 14.0, 2.0)) + 0.6 * exp(-pow((beat - 0.32) * 14.0, 2.0));
		float flicker = 0.7 + 0.3 * sin(ang * 7.0 + t * 1.3) * sin(ang * 3.0 - t * 0.7 + seed);
		float reach = 4.5 + 2.0 * heart + 6.0 * burst;
		float glow = step(0.0, d) * exp(-d / reach) * smoothstep(-0.5, 1.0, d);
		vec3 ember = mix(vec3(0.85, 0.08, 0.03), vec3(1.0, 0.45, 0.12), heart * 0.6 + burst * 0.4);
		col = ember * glow * (0.8 + 0.6 * heart + 1.2 * burst) * flicker;
		alpha = glow * (0.25 + 0.08 * heart);
		col *= come;
		alpha *= come;
	} else if (kind == 5) {
		// Shadowform: dark smoke drifting up through a violet veil, a soft violet rim inside the edge
		float d = inside(px);
		float body = smoothstep(-0.5, 1.0, d);
		vec2 p = px * 0.04 + vec2(seed, t * 0.1);
		float wisp = smoothstep(0.35, 0.8, smoke(p + vec2(sin(t * 0.21) * 0.6, 0.0)));
		float rim = exp(-max(d, 0.0) / 6.0) * body;
		vec3 violet = vec3(0.3, 0.1, 0.42);
		col = violet * (wisp * 0.3 + rim * (0.55 + 0.15 * sin(t * 0.9))) * body + vec3(0.5, 0.2, 0.75) * rim * burst;
		alpha = body * (0.42 + wisp * 0.25 + burst * 0.3) + rim * 0.12;
		col *= come;
		alpha *= come;
	} else {
		// an aura: rings of light rippling out over the board
		vec3 tint = COLOR.rgb;
		float out_d = -inside(px);  // px out of the edge
		float reach = 22.0;
		float r = 0.0;
		for (int i = 0; i < 3; i++) {
			float at = fract(TIME * 0.32 + float(i) / 3.0) * reach;
			r += exp(-pow((out_d - at) / 2.2, 2.0)) * (1.0 - at / reach) * smoothstep(0.0, 3.0, at);
		}
		float base = exp(-max(0.0, out_d) / 5.0) * step(-2.0, out_d) * 0.45;
		col = tint * (r * 0.75 + base) * come;
		alpha = 0.0;
		holes = 1.0;
	}
	col *= holes;
	alpha *= holes;
	COLOR = vec4(col, clamp(alpha, 0.0, 0.9));
}
