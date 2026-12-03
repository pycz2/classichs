class_name Wards
extends RefCounted
## What guards or drives a minion or a hero, drawn by a shader over its portrait (wards.gdshader): Divine Shield's
## golden bubble (it pops when the shield is lost), Immune's ward of turning runes, Enrage's ember glow, an aura's
## ripples on the board, Dormant's dark amber (it cracks off when the minion awakens), Shadowform's violet veil on a
## hero. One rect per look on the view, one material per look and portrait (shared by every view). Settings' "Reduced
## effects": no shaders, the views draw a still version (MinionView, HeroView).

enum { SHIELD, IMMUNE, ENRAGE, AURA, AMBER, SHADOW }
const SHADER := preload("res://ui/wards.gdshader")
const NAMES := ["Shield", "Immune", "Enrage", "Aura", "Amber", "Shadow"]
const PAD := [16.0, 20.0, 2.0, 28.0, 18.0, 2.0]  # how far each look reaches out of the portrait (a pop's ring too)
const IN := [0.45, 0.45, 0.3, 0.6, 0.0, 0.5]  # how long each takes to come (Dormant: there from the start)
const BREAK := 0.5  # a pop, an awakening

static var _mats := {}


## The material of a look on a portrait (an oval, or a hero's arch), the gems at `holes` (x, y, radius in the view)
## left clear.
static func material(kind: int, portrait: Rect2, arch: bool, holes: Array) -> ShaderMaterial:
	var key := "%d %s %s" % [kind, portrait, arch]
	if not _mats.has(key):
		var o := portrait.grow(PAD[kind]).position
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("size", portrait.grow(PAD[kind]).size)
		m.set_shader_parameter("center", portrait.get_center() - o)
		m.set_shader_parameter("arch", 1.0 if arch else 0.0)
		m.set_shader_parameter("radii", Vector2(portrait.size.x / 2.0, portrait.size.x * 0.3) if arch else portrait.size / 2.0)  # (Art.outline's arch)
		m.set_shader_parameter("box", Vector4(portrait.position.x - o.x, portrait.position.y - o.y, portrait.end.x - o.x, portrait.end.y - o.y))
		for i in mini(holes.size(), 3):
			var h: Vector3 = holes[i]
			m.set_shader_parameter(["hole_a", "hole_b", "hole_c"][i], Vector3(h.x - o.x, h.y - o.y, h.z))
		_mats[key] = m
	return _mats[key]


## Puts a look on view v or takes it off (cur: the look's rect now on it, null for none); returns the rect now on it.
## Taken off with `burst` (the shield lost, the minion awakened), it breaks; else it fades. tint: an aura's colour.
static func put(v: EntityView, cur: ColorRect, on: bool, kind: int, portrait: Rect2, arch: bool, holes: Array,
		burst := false, tint := Color.WHITE) -> ColorRect:
	if on == (cur != null and not cur.has_meta("going")):
		return cur
	var slow := not Anim.instant and v.is_inside_tree()
	if not on:
		cur.set_meta("going", true)
		if burst:
			v.breaks += 1
		if not slow:
			cur.queue_free()
			return null
		var tw := cur.create_tween()
		if burst:
			tw.tween_property(cur, "color:g", 1.0, Anim.d(BREAK)).from(0.02)
		else:
			tw.tween_property(cur, "color:a", 0.0, Anim.d(0.4))
		tw.tween_callback(cur.queue_free)
		return null
	if cur != null:  # (coming back while it fades)
		cur.queue_free()
	var area := portrait.grow(PAD[kind])
	var r := ColorRect.new()
	r.name = NAMES[kind]
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = area.position
	r.size = area.size
	r.set_meta("at", area.position)  # (EntityView lifts it with the token)
	r.material = material(kind, portrait, arch, holes)
	var come := 0.0 if slow and IN[kind] > 0.0 else 1.0
	r.color = Color(tint.r, tint.g, tint.b, come) if kind == AURA else Color(randf(), 1.0 if kind in [ENRAGE, SHADOW] and slow else 0.0, 1, come)
	r.show_behind_parent = kind == AURA  # on the board, under the minion
	v.add_child(r)
	if kind in [ENRAGE, SHADOW]:
		v.move_child(r, 0)  # on the portrait, under the other looks
	elif kind == SHIELD and v.has_node(NAMES[IMMUNE]):
		v.move_child(r, v.get_node(NAMES[IMMUNE]).get_index())
	if slow and (come < 1.0 or kind in [ENRAGE, SHADOW]):
		var tw := r.create_tween().set_parallel()
		if come < 1.0:
			tw.tween_property(r, "color:a", 1.0, Anim.d(IN[kind])).set_trans(Tween.TRANS_SINE)
		if kind in [ENRAGE, SHADOW]:
			tw.tween_property(r, "color:g", 0.0, Anim.d(0.7)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # its flare
	return r
