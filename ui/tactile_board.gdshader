shader_type canvas_item;
render_mode blend_mul;
// The tactile look (ui/tactile.gd): the board under a lamp hanging over the middle of the table. Multiplied (this
// file): the edges and corners sink into a cool shadow, the light is warm. Added (Tactile's copy with ADD): a soft
// warm pool of light, breathing a little as a flame does. Also a screen's backdrop picture, darker at its edges.

uniform vec2 lamp = vec2(0.5, 0.47);
uniform float aspect = 1.7778;
uniform float strength = 0.62;  // how dark the corners get

void fragment() {
	vec2 d = (UV - lamp) * vec2(aspect, 1.0);
	float r = length(d);
#ifdef ADD
	float flick = 1.0 + 0.04 * sin(TIME * 5.3) + 0.03 * sin(TIME * 11.7 + 1.3) + 0.02 * sin(TIME * 2.1);
	COLOR = vec4(vec3(1.0, 0.72, 0.4) * exp(-r * r * 4.2) * flick * 0.2, 1.0);
#else
	float shade = 1.0 - strength * smoothstep(0.32, 1.15, r);
	vec3 warm = mix(vec3(0.86, 0.9, 1.0), vec3(1.0, 0.94, 0.84), exp(-r * r * 2.5));  // cool shadows, warm light
	COLOR = vec4(warm * shade, 1.0);
#endif
}
