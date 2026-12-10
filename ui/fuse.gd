class_name Fuse
extends Control
## The burning rope of the turn timer, as in Hearthstone: a thick twisted hemp rope (painted: ui/sprites/rope.png,
## tools/gen_rope.py) comes out from under the End Turn button and lies across the table; it burns from its far
## (left) end towards the button (ui/rope.gdshader: a glowing ember, a small flame, the rope charring to ash behind
## it, its soft shadow on the table), throwing sparks and smoke. The fire reaches the button's edge (end_x) when
## left reaches 0. Reduced effects: the fire stands still, no sparks or smoke.
## left: 1.0 = whole, 0.0 = burnt out.

const FROM := Vector2(170, 322)  # the rope's far end (its middle line)
const UNDER := 8.0  # px of it tucked under the button (a see-through button of a theme shows no more)
const THICK := 22.0
const MARGIN := Vector2(60, 60)  # around the rope: its shadow, the flame, the light

## The x where the fire stops: the End Turn button's left edge (match_view keeps it).
var end_x := 1132.0
var left := 1.0:
	set(v):
		left = clampf(v, 0.0, 1.0)
		var tip := _tip()
		_sparks.position = tip
		_smoke.position = tip - Vector2(0, THICK * 0.4)
		queue_redraw()
var _sparks := CPUParticles2D.new()
var _smoke := CPUParticles2D.new()
var _t := 0.0
var _mat := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = preload("res://ui/rope.gdshader")
	_mat.set_shader_parameter("rope_tex", Sprites.get_tex("rope"))
	_mat.set_shader_parameter("char_tex", Sprites.get_tex("rope_char"))
	_mat.set_shader_parameter("thick", THICK)
	material = _mat
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sparks.material = add
	_sparks.texture = _dot(16)
	_sparks.amount = 10
	_sparks.lifetime = 0.8
	_sparks.direction = Vector2(-0.35, -1)  # thrown back over the burnt part
	_sparks.spread = 45.0
	_sparks.initial_velocity_min = 30.0
	_sparks.initial_velocity_max = 85.0
	_sparks.gravity = Vector2(0, 110)
	_sparks.scale_amount_min = 0.18
	_sparks.scale_amount_max = 0.38
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 0.9, 0.55))
	fade.set_color(1, Color(1, 0.3, 0.05, 0.0))
	_sparks.color_ramp = fade
	add_child(_sparks)
	_smoke.texture = _dot(48)
	_smoke.amount = 7
	_smoke.lifetime = 1.8
	_smoke.direction = Vector2(-0.1, -1)
	_smoke.spread = 12.0
	_smoke.initial_velocity_min = 14.0
	_smoke.initial_velocity_max = 24.0
	_smoke.gravity = Vector2(4, -4)  # drifting a little to the right as it rises
	_smoke.scale_amount_min = 0.35
	_smoke.scale_amount_max = 0.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.0))
	_smoke.scale_amount_curve = grow
	var grey := Gradient.new()
	grey.set_color(0, Color(0.42, 0.4, 0.38, 0.0))
	grey.add_point(0.2, Color(0.42, 0.4, 0.38, 0.16))
	grey.set_color(grey.get_point_count() - 1, Color(0.5, 0.48, 0.46, 0.0))
	_smoke.color_ramp = grey
	add_child(_smoke)


## A soft round dot of size px (a spark, a puff of smoke).
static func _dot(px: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = px
	t.height = px
	return t


## The ember: it walks from the rope's far end towards the End Turn button (on the right), as in Hearthstone.
func _tip() -> Vector2:
	return Vector2(lerpf(FROM.x, end_x, 1.0 - left), FROM.y)


func _process(delta: float) -> void:
	var on := visible and left > 0.0 and Tactile.fx()
	if on:
		_t += delta
	if visible:
		queue_redraw()
	_sparks.emitting = on
	_smoke.emitting = on


func _draw() -> void:
	var rope := Sprites.get_tex("rope")
	if left <= 0.0 or rope == null:
		return
	var r := Rect2(FROM - MARGIN, Vector2(end_x + UNDER - FROM.x, 0) + MARGIN * Vector2(1, 1.6))
	_mat.set_shader_parameter("rect_size", r.size)
	_mat.set_shader_parameter("rope_y", MARGIN.y)
	_mat.set_shader_parameter("rope_x0", MARGIN.x)
	_mat.set_shader_parameter("tip", _tip().x - r.position.x)
	_mat.set_shader_parameter("tile", THICK * rope.get_width() / float(rope.get_height()))
	_mat.set_shader_parameter("t", _t)
	draw_texture_rect(rope, r, false)
