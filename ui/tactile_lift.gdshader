shader_type canvas_item;
// The tactile look (ui/tactile.gd): a token picked up off the board (a minion or a hero attacking, or chosen to) grows
// a little towards the viewer and rises. Only a lifted token has this material (EntityView._rise_to).

uniform vec2 center = vec2(48.0, 54.0);
uniform float lift = 0.0;
const float GROW = 0.08;  // Tactile.LIFT_GROW
const float RISE = 7.0;  // Tactile.LIFT_RISE

void vertex() {
	VERTEX = center + (VERTEX - center) * (1.0 + GROW * lift) - vec2(0.0, RISE * lift);
}
