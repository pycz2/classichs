shader_type canvas_item;
render_mode blend_premul_alpha;
// The turn timer's burning rope (ui/fuse.gd), drawn over one rect of the table: the painted hemp rope (rope_tex,
// a seamless stretch repeated along it) with its soft shadow on the table, burning from its far (left) end: a glowing
// ember at the burning point with a small flame, the rope charred (char_tex) and crumbling to ash behind it.
// Light comes from the upper left (the shadow falls down and to the right). Coordinates in px of the rect.

uniform sampler2D rope_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D char_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 rect_size = vec2(1000.0, 80.0);
uniform float rope_y = 50.0;  // the rope's middle line
uniform float thick = 22.0;  // the rope's thickness
uniform float tile = 200.0;  // px of rope per texture repeat
uniform float rope_x0 = 40.0;  // the rope's far end
uniform float tip = 40.0;  // the burning point
uniform float t = 0.0;  // s (stands still with reduced effects)
uniform float ash = 44.0;  // px of charred rope left behind the ember

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// how much rope is still there at x (0 burnt away … 1 whole): a jagged crumbling edge behind the ember
float exists(float x, float y) {
	float behind = tip - x + (vnoise(vec2(x * 0.3, y * 0.45)) - 0.5) * 16.0;
	return (1.0 - smoothstep(ash * 0.55, ash, behind)) * smoothstep(rope_x0 - 1.5, rope_x0 + 1.5, x);
}

vec4 sample_rope(sampler2D tex, vec2 p) {
	float v = (p.y - rope_y) / thick + 0.5;
	if (v <= 0.0 || v >= 1.0) return vec4(0.0);
	return texture(tex, vec2(p.x / tile, v));
}

void fragment() {
	vec2 p = UV * rect_size;
	float flick = 0.8 + 0.2 * vnoise(vec2(t * 9.0, 1.7));
	// the rope: whole, scorched just before the ember, charred and greying to ash behind it
	vec4 rope = sample_rope(rope_tex, p);
	vec4 burnt = sample_rope(char_tex, p);
	float behind = tip - p.x;
	float charred = smoothstep(-12.0, 0.0, behind);
	vec4 col = mix(rope, burnt, charred);
	col.rgb = mix(col.rgb, col.rgb * 0.55, smoothstep(-16.0, -2.0, behind) * (1.0 - charred));  // scorch
	col.rgb = mix(col.rgb, vec3(0.42, 0.40, 0.37), smoothstep(ash * 0.35, ash, behind) * 0.6);  // ash
	col.a *= exists(p.x, p.y);
	// its soft shadow on the table (down and to the right)
	float sh = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 o = vec2(3.0, 6.0) + vec2(float(i - 2) * 2.0, float((i * 3) % 5 - 2) * 1.6);
		sh += sample_rope(rope_tex, p - o).a * exists(p.x - o.x, p.y - o.y);
	}
	sh *= 0.5 / 5.0;
	vec4 outc = vec4(col.rgb * col.a, col.a);
	outc += vec4(0.0, 0.0, 0.0, sh) * (1.0 - col.a);
	// the ember: the rope glows where it burns, through its fibres
	float d = p.x - tip;
	float ember = exp(-d * d / 70.0) * col.a;
	float fib = 0.55 + 0.45 * vnoise(vec2(p.x * 0.5, p.y * 0.5 + t * 3.0));
	outc.rgb += mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.8, 0.4), exp(-d * d / 12.0)) * ember * fib * flick * 1.5;
	outc.rgb += vec3(0.9, 0.25, 0.04) * exp(-max(behind, 0.0) / 6.0) * step(0.0, behind) * col.a * 0.35 * fib;  // live cinders
	// a warm light on the table around it
	vec2 c = p - vec2(tip, rope_y);
	outc.rgb += vec3(1.0, 0.5, 0.12) * exp(-dot(c, c) / (2.0 * 22.0 * 22.0)) * 0.34 * flick;
	// a small flame rising from it, licking and leaning a little
	vec2 q = vec2(c.x / 16.0, -(c.y + thick * 0.3) / 30.0);
	float sway = (vnoise(vec2(q.y * 2.5 - t * 4.0, t * 1.3)) - 0.5) * 0.9 * max(q.y, 0.0);
	float w = 1.1 * sqrt(clamp(q.y + 0.25, 0.0, 1.0)) * (1.0 - clamp(q.y, 0.0, 1.0));
	float tongue = vnoise(vec2(q.x * 2.0, q.y * 3.0 - t * 6.0));
	float flame = smoothstep(w, w * 0.25, abs(q.x - sway - 0.2 * q.y)) * (1.0 - smoothstep(0.55, 1.0, q.y + tongue * 0.3));
	flame *= step(-0.25, q.y);
	vec3 fcol = mix(vec3(1.0, 0.3, 0.05), vec3(1.0, 0.85, 0.45), smoothstep(0.4, 0.95, flame) * (1.0 - q.y));
	outc.rgb = outc.rgb * (1.0 - flame * 0.5) + fcol * flame * 1.2;  // a light of its own, a little opaque
	outc.a += flame * 0.5 * (1.0 - outc.a);
	COLOR = outc;
}
