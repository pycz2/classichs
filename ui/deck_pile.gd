class_name DeckPile
extends Control
## A player's deck at the board's right edge, in a niche of the table's frame as in the original (the opponent's above
## End Turn, the player's below it). 0.81: a real box in perspective. The deck is a box (a card wide and tall, as thick
## as its cards) turned in space (yaw, pitch, roll) and placed in the niche (its back's centre `at`, `depth` behind the
## frame's face); each deck has its own camera (`focal`: the perspective's strength, `eye`: where its vanishing point
## is, from the back's centre). The 8 corners are projected; the faces turned to the eye are drawn, each lit from the
## board's lamp (up and left): the back with the card back's picture over the whole face in true perspective (a shader:
## deck_face.gdshader, turned 0/90/180/270 and mirrored as `back_turn`, `back_mirror` say), the cards' edges as lines.
## The niche is an opening in the frame (`opening`, rounded) with a recess behind it (walls lit by the lamp, a back
## wall `niche_depth` deep, the deck's shadow on it); what of the deck is behind the frame's face and outside the
## opening is hidden. A drawn card leaves from the back as it is seen (top_fit()). The exact numbers (cards in the deck,
## in that player's hand) show on hover after `hint_delay` seconds, as two small icons (Icons: deck_count, hand_count)
## with the numbers; the words stay the accessible name (and the hint's fallback).
## Every number of its look comes from data/deck_pile.json ({"own": {…}, "opp": {…}}: each deck its full set; read
## once; DEFAULTS, OPP for the keys the file leaves out); tune() applies other values live (the owner's page,
## docs/deck-pile.md).

const PATH := "res://data/deck_pile.json"
## One deck's values. Points [x, y], rects [x, y, w, h], colours "#rrggbbaa", angles in degrees, lengths in px of the
## 1280x720 table. Space: x right, y down, z into the wall; z = 0 is the frame's face, the deck's box (`size` at `pos`)
## holds it all. Fitted (0.81) to the 2D deck it replaces.
const DEFAULTS := {
	"pos": [1195, 374],  # the deck's box on the table (the player's: below End Turn and the clock)
	"size": [76, 152],  # its box: the hover area
	"at": [0, 78],  # the back's centre in the box
	"depth": 4,  # ...this far behind the frame's face
	"card": [105, 127.11],  # a card: its width and height
	"card_radius": 3.84,  # its corners rounded (px of the card; 0: sharp)
	"focal": 657,  # the eye's distance: smaller, a stronger perspective
	"eye": [-135, -30],  # the vanishing point, from the back's centre: right, it shows the right side
	"yaw": -57,  # turned round the upright axis: + the right edge goes away
	"pitch": 0,  # tilted: + the top edge goes away
	"roll": 90,  # turned in its plane, clockwise (90: lying on its side)
	"thick_one": 3.33,  # how thick (px) with 1 card...
	"thick_per_card": 0.6,  # ...and each card more...
	"thick_max": 20.81,  # ...up to the thickest
	"strip": "#3c2715ff",  # the cards' edges: under the lines
	"edge_light": "#ffd482ff",  # the edges' lines, light and dark by turns
	"edge_dark": "#c48029ff",
	"edge_cards": 2,  # cards per line
	"edge_w": 0.6,  # a line's width, of its share of the thickness
	"back_turn": 0,  # the back's picture turned: 0, 90, 180, 270 (clockwise; its up then the card's right at 90)
	"back_mirror": false,  # the picture mirrored left to right
	"glint": 0.62,  # where the lamp's glint lies across the back (0 right, 1 left)
	"gloss": 0.1,  # how bright the glint is
	"bottom_shade": 0.08,  # the back a little darker towards its bottom
	"opening": [-15, 25, 44, 111],  # the niche's opening in the frame, in the box
	"opening_radius": 9.5,
	"pop_out": true,  # a part nearer than the frame's face drawn over the frame (else all of the deck only in the opening)
	"niche_depth": 40,  # how deep the recess goes behind the frame's face
	"niche_fill": "#261410d9",  # its back wall
	"niche_wall": "#825040d9",  # its walls (lit by the lamp)...
	"niche_dark": 0.5,  # ...this much darker deeper in
	"niche_border": "#050403b3",  # the opening's edge
	"niche_border_w": 1,
	"niche_lip": "#ffe6b359",  # the opening's lit lower lip
	"niche_lip_w": 1.5,
	"light": [-0.75, -0.75, -0.5],  # towards the lamp (up, left, before the table)
	"light_power": 0.5,  # how much a face turned to it (away) is lighter (darker)
	"shadow_alpha": 0.11,  # the deck's shadow on the niche's back wall: layers this dark...
	"shadow_layers": 4,
	"shadow_step": 2.2,  # ...each this much wider (its soft edge)
	"hint_delay": 0.2,  # seconds of hover before the numbers show
	"hint_hold": 0.0,  # seconds they stay (0: while hovered)
}
## The opponent's deck's values over DEFAULTS (its place: above End Turn).
const OPP := {"pos": [1195, 137], "focal": 550, "eye": [-125, 210], "light": [-0.45, -0.75, -0.5]}
const KEYS := ["own", "opp"]

## The values in use: {"own": …, "opp": …}, each DEFAULTS (OPP) with the file's over them, or the last tune()'s.
static var V := _load()
## The back's picture shows which way is up (an arrow, "ВЕРХ"): the tuner page's switch (show_up()).
static var up_mark := false

var count := -1:
	set(n):
		if n == count:
			return
		count = n
		_tip()
		_redraw()
		_fire_to(n == 0)
## Cards in the same player's hand (shown on hover too; -1 = not shown).
var hand := -1:
	set(n):
		if n != hand:
			hand = n
			_tip()
## The player's own deck (V.own) or the opponent's (V.opp).
var own := true:
	set(x):
		own = x
		_apply()
## The back its cards show (CardBacks; "" = the player's own): its owner's (Looks).
var back := "":
	set(b):
		back = b
		_paint_back()
## This deck's values (V.own or V.opp) and the ones its drawing uses.
var v := {}
var card: Vector2
var at: Vector2
var _rot := Basis.IDENTITY  # the card's own axes (u right, v down, n into the wall) in space
var _light := Vector3.ZERO
## The last build: the back's corners seen (top left, top right, bottom right, bottom left of the card), what is drawn
## behind the frame's face ("in": clipped to the opening) and before it ("out"): [["poly", pts, colour] | ["line", a,
## b, colour, width]], the back's parts (polygons) and its mapping (the node's px -> the card, 0..1).
var quad := PackedVector2Array()
var ops := {"in": [], "out": []}
var face := {"in": PackedVector2Array(), "out": PackedVector2Array()}
var inv := Basis.IDENTITY
var shade_back := 1.0

var _hole: Control  # clips its children to the opening
var _fire: ColorRect  # an empty deck's lava (_fire_to)
var _halo: ColorRect  # and its light around the opening
var _fire_tw: Tween
var _niche: Control
var _inner: Control
var _face_in: Control
var _rim: Control
var _outer: Control
var _face_out: Control
var _mat: ShaderMaterial
var _tex: SubViewport  # the back's picture, flat (the shader lays it over the face)
var _paint: Control
var _hint: PanelContainer
var _hover := 0  # counts hovers (a late timer of an old one does nothing)


static func _load() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	return _over(d if d is Dictionary else {})


## The file's form ({"own": {…}, "opp": {…}}, either may leave keys out) as full sets.
static func _over(d: Dictionary) -> Dictionary:
	var out := {}
	for k in KEYS:
		var one := DEFAULTS.duplicate(true)
		if k == "opp":
			one.merge(OPP.duplicate(true), true)
		var f = d.get(k, {})
		if f is Dictionary:
			one.merge(f.duplicate(true), true)
		out[k] = one
	return out


## Applies a look's values (the file's form; keys left out take DEFAULTS) to every deck at once.
static func tune(d: Dictionary) -> void:
	V = _over(d)
	_each("_apply")


## The back's way up shown on every deck (the tuner page) or not.
static func show_up(on: bool) -> void:
	up_mark = on
	_each("_paint_back")


static func _each(what: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		for p in tree.get_nodes_in_group("deck_piles"):
			p.call(what)


## The numbers in words (the accessible name; the hint without its icons).
func hint_text() -> String:
	var t := TranslationServer.translate("Cards in deck: %d") % count
	if hand >= 0:
		t += "\n" + TranslationServer.translate("Cards in hand: %d") % hand
	return t


func _tip() -> void:
	accessibility_name = hint_text()
	if _hint and _hint.visible:
		_fill_hint()


func _init() -> void:
	add_to_group("deck_piles")
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tex = SubViewport.new()
	_tex.transparent_bg = true
	_tex.disable_3d = true
	_tex.render_target_update_mode = SubViewport.UPDATE_ONCE
	_paint = _Paint.new()
	_tex.add_child(_paint)
	add_child(_tex)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://ui/deck_face.gdshader")
	_mat.set_shader_parameter("back", _tex.get_texture())
	_hole = _Layer.new(self, "hole")
	_hole.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(_hole)
	_niche = _Layer.new(self, "niche")
	_inner = _Layer.new(self, "in")
	_face_in = _Layer.new(self, "face_in")
	_face_in.material = _mat
	_fire = ColorRect.new()  # an empty deck's niche glows like a stove (deck_fire.gdshader)
	_fire.name = "Fire"
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire.material = ShaderMaterial.new()
	_fire.material.shader = preload("res://ui/deck_fire.gdshader")
	_fire.material.set_shader_parameter("glow", 0.0)
	_fire.visible = false
	_halo = ColorRect.new()  # its light around the opening, over the frame (deck_fire_halo.gdshader)
	_halo.name = "FireLight"
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.material = ShaderMaterial.new()
	_halo.material.shader = preload("res://ui/deck_fire_halo.gdshader")
	_halo.material.set_shader_parameter("glow", 0.0)
	_halo.visible = false
	for c in [_niche, _fire, _inner, _face_in]:
		_hole.add_child(c)
	add_child(_halo)
	_rim = _Layer.new(self, "rim")
	_outer = _Layer.new(self, "out")
	_face_out = _Layer.new(self, "face_out")
	_face_out.material = _mat
	for c in [_rim, _outer, _face_out]:
		add_child(c)
	mouse_entered.connect(_hovered.bind(true))
	mouse_exited.connect(_hovered.bind(false))
	_apply()


## Takes its values (V.own or V.opp) and draws again.
func _apply() -> void:
	v = V.own if own else V.opp
	card = vec("card")
	at = vec("at")
	size = vec("size")
	custom_minimum_size = size
	position = vec("pos")
	for c in [_hole, _niche, _inner, _face_in, _rim, _outer, _face_out]:
		c.size = size
	_fire.position = opening().position
	_fire.size = opening().size
	(_fire.material as ShaderMaterial).set_shader_parameter("aspect", opening().size)
	(_fire.material as ShaderMaterial).set_shader_parameter("radius", float(v.opening_radius))
	var vp := at + vec("eye")  # the deck's vanishing point: the fire burns from it out through the opening
	var out := opening().get_center() - vp
	(_fire.material as ShaderMaterial).set_shader_parameter("flow", out.normalized() if out.length() > 1.0 else Vector2.UP)
	var hm: ShaderMaterial = _halo.material
	hm.set_shader_parameter("box", opening().size)
	hm.set_shader_parameter("radius", float(v.opening_radius))
	var margin := 40.0  # how far the light reaches over the frame (the way the deck faced)
	hm.set_shader_parameter("margin", margin)
	_halo.position = opening().position - Vector2(margin, margin)
	_halo.size = opening().size + Vector2(margin, margin) * 2.0
	hm.set_shader_parameter("flow", out.normalized() if out.length() > 1.0 else Vector2.UP)
	_rot = Basis(_turn(Vector3(1, 0, 0)), _turn(Vector3(0, 1, 0)), _turn(Vector3(0, 0, 1)))
	var l: Array = v.light
	_light = Vector3(l[0], l[1], l[2]).normalized()
	_mat.set_shader_parameter("turn", (int(round(float(v.back_turn) / 90.0)) % 4 + 4) % 4)
	_mat.set_shader_parameter("flip", bool(v.back_mirror))
	_mat.set_shader_parameter("place", float(v.glint))
	_mat.set_shader_parameter("gloss", float(v.gloss) if Tactile.fx() else 0.0)  # (no glint with reduced effects)
	_mat.set_shader_parameter("shade", float(v.bottom_shade))
	_mat.set_shader_parameter("card_px", card)
	_mat.set_shader_parameter("radius", float(v.card_radius))
	_paint_back()
	_redraw()


## The stove's glow in an empty niche: it lights up when the last card leaves and goes out when a card comes back.
func _fire_to(on: bool) -> void:
	if _fire_tw and _fire_tw.is_valid():
		_fire_tw.kill()
	var now := Anim.instant or not is_inside_tree()
	if not now:
		_fire_tw = create_tween().set_parallel()
	for r: ColorRect in [_fire, _halo]:
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("calm", 0.0 if Tactile.fx() else 1.0)
		if on:
			r.visible = true
		if now:
			m.set_shader_parameter("glow", 1.0 if on else 0.0)
			r.visible = on
		else:
			_fire_tw.tween_property(m, "shader_parameter/glow", 1.0 if on else 0.0, 1.4 if on else 0.9).set_trans(Tween.TRANS_SINE)
	if not now and not on:
		_fire_tw.chain().tween_callback(func(): _fire.visible = false; _halo.visible = false)


func _redraw() -> void:
	_build()
	queue_redraw()
	if _hole:
		for c in [_hole, _niche, _inner, _face_in, _rim, _outer, _face_out]:
			c.queue_redraw()


## A value as a Vector2 ([x, y]), a Rect2 ([x, y, w, h]), a Color ("#rrggbbaa").
func vec(k: String) -> Vector2:
	return Vector2(v[k][0], v[k][1])


func col(k: String) -> Color:
	return Color.html(str(v[k]))


## The niche's opening in the frame (in the box).
func opening() -> Rect2:
	var n: Array = v.opening
	return Rect2(n[0], n[1], n[2], n[3])


## How thick the deck is (the cards' count as px): 0 for an empty one.
func thickness() -> float:
	return 0.0 if count <= 0 else minf(float(v.thick_max), float(v.thick_one) + (count - 1) * float(v.thick_per_card))


## A direction of the card's own (u right, v down, n into the wall) turned in space: roll (in its plane), pitch, yaw.
func _turn(p: Vector3) -> Vector3:
	var r := deg_to_rad(float(v.roll))
	p = Vector3(p.x * cos(r) - p.y * sin(r), p.x * sin(r) + p.y * cos(r), p.z)
	var a := deg_to_rad(float(v.pitch))
	p = Vector3(p.x, p.y * cos(a) + p.z * sin(a), -p.y * sin(a) + p.z * cos(a))
	var b := deg_to_rad(float(v.yaw))
	return Vector3(p.x * cos(b) - p.z * sin(b), p.y, p.x * sin(b) + p.z * cos(b))


## A point of the card's own (from the back's centre: u right, v down, n into the wall) in space.
func corner(u: float, w: float, n: float) -> Vector3:
	return _rot * Vector3(u, w, n) + Vector3(at.x, at.y, float(v.depth))


## The vanishing point (in the box) and the eye in space (focal before the frame's face).
func eye() -> Vector3:
	var e := at + vec("eye")
	return Vector3(e.x, e.y, -maxf(1.0, float(v.focal)))


## A point in space as seen (in the box): towards the vanishing point the deeper it is; on the frame's face as it is.
func project(p: Vector3) -> Vector2:
	var e := eye()
	var k := -e.z / maxf(p.z - e.z, 1.0)
	return Vector2(e.x, e.y) + (Vector2(p.x, p.y) - Vector2(e.x, e.y)) * k


## A face (its outward normal n, at a point p of it) is turned to the eye.
func facing(n: Vector3, p: Vector3) -> bool:
	return n.dot(p - eye()) < -0.001


## How lit a face is (its normal in space): 1 for one facing the table straight, lighter turned to the lamp.
func lit(n: Vector3) -> float:
	return clampf(1.0 + float(v.light_power) * (n.dot(_light) - Vector3.FORWARD.dot(_light)), 0.15, 1.8)


## A convex polygon in space cut by the frame's face (z = 0): [its part before the face, the part behind it].
static func cut(pts: Array) -> Array:
	var front := []
	var behind := []
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		(front if a.z < 0.0 else behind).append(a)
		if (a.z < 0.0) != (b.z < 0.0):
			var x := a.lerp(b, a.z / (a.z - b.z))
			x.z = 0.0
			front.append(x)
			behind.append(x)
	return [front, behind]


## The mapping of the unit square (u, v) onto a quad (top left, top right, bottom right, bottom left): M * (u, v, 1)
## is the point times its w (Heckbert's square-to-quad).
static func square_to_quad(q: PackedVector2Array) -> Basis:
	var d1 := q[1] - q[2]
	var d2 := q[3] - q[2]
	var d3 := q[0] - q[1] + q[2] - q[3]
	var den := d1.x * d2.y - d2.x * d1.y
	var g := 0.0
	var h := 0.0
	if absf(den) > 1e-6:
		g = (d3.x * d2.y - d2.x * d3.y) / den
		h = (d1.x * d3.y - d3.x * d1.y) / den
	return Basis(Vector3(q[1].x - q[0].x + g * q[1].x, q[1].y - q[0].y + g * q[1].y, g),
		Vector3(q[3].x - q[0].x + h * q[3].x, q[3].y - q[0].y + h * q[3].y, h), Vector3(q[0].x, q[0].y, 1.0))


## Where a point of the box falls on the card's back (0..1 across and down): the shader's mapping.
func on_card(p: Vector2) -> Vector2:
	var h := inv * Vector3(p.x, p.y, 1.0)
	return Vector2(h.x, h.y) / h.z


## Works out what is drawn: the back's corners, the faces turned to the eye cut by the frame's face, their lines.
func _build() -> void:
	ops = {"in": [], "out": []}
	face = {"in": PackedVector2Array(), "out": PackedVector2Array()}
	var hw := card.x / 2.0
	var hh := card.y / 2.0
	var t := thickness()
	var c := [corner(-hw, -hh, 0), corner(hw, -hh, 0), corner(hw, hh, 0), corner(-hw, hh, 0)]
	quad = PackedVector2Array(c.map(project))
	var m := square_to_quad(quad)
	inv = m.inverse() if absf(m.determinant()) > 1e-9 else Basis.IDENTITY
	_mat.set_shader_parameter("inv", inv)
	if t <= 0.0:
		return
	var o := Array(rim())
	var front := o.map(func(q: Vector2) -> Vector3: return corner(q.x, q.y, 0))
	var f := o.map(func(q: Vector2) -> Vector3: return corner(q.x, q.y, t))
	var n_back := _rot * Vector3.FORWARD
	shade_back = lit(n_back)
	if facing(n_back, c[0]):
		var parts := _cut(front)
		face.out = PackedVector2Array(parts[0].map(project))
		face["in"] = PackedVector2Array(parts[1].map(project))
	if facing(-n_back, f[0]):  # (the last card's face, turned to the wall: seen only from behind)
		_poly(f, col("strip") * Color(lit(-n_back), lit(-n_back), lit(-n_back)))
	var layers := maxi(1, ceili(count / maxf(1.0, float(v.edge_cards))))
	for i in o.size():  # the cards' edges: top, right, bottom, left (and the rounded corners' parts between)
		var d: Vector2 = o[(i + 1) % o.size()] - o[i]
		if d.length() < 0.001:
			continue
		var a0: Vector3 = front[i]
		var b0: Vector3 = front[(i + 1) % o.size()]
		var n: Vector3 = _rot * Vector3(d.y, -d.x, 0).normalized()
		if not facing(n, a0):
			continue
		var a1: Vector3 = f[i]
		var b1: Vector3 = f[(i + 1) % o.size()]
		var s := lit(n)
		var k := Color(s, s, s)
		_poly([a0, b0, b1, a1], col("strip") * k)
		var w := maxf(1.0, project(a0).distance_to(project(a1)) / layers * float(v.edge_w))
		for j in layers:
			var at_j := (j + 0.5) / layers
			_line(a0.lerp(a1, at_j), b0.lerp(b1, at_j), (col("edge_light") if j % 2 == 0 else col("edge_dark")) * k, w)


## The card's outline in its own plane (from the back's centre), clockwise from its top left: its corners rounded
## by `card_radius` (5 points a corner; just the 4 corners when sharp).
func rim() -> PackedVector2Array:
	return outline(Rect2(-card / 2.0, card), float(v.card_radius))


## cut(), or all of it behind the frame's face when no part may stand out (`pop_out` off).
func _cut(pts: Array) -> Array:
	return cut(pts) if v.pop_out else [[], pts]


func _poly(pts: Array, colour: Color) -> void:
	var parts := _cut(pts)
	for i in 2:
		if parts[i].size() >= 3:
			var p := PackedVector2Array(parts[i].map(project))
			if absf(_area(p)) > 0.25:
				ops["out" if i == 0 else "in"].append(["poly", p, colour])


func _line(a: Vector3, b: Vector3, colour: Color, w: float) -> void:
	if not v.pop_out:
		ops["in"].append(["line", project(a), project(b), colour, w])
		return
	if a.z * b.z < 0.0:
		var x := a.lerp(b, a.z / (a.z - b.z))
		x.z = 0.0
		_line(a, x, colour, w)
		_line(x, b, colour, w)
		return
	ops["out" if a.z + b.z < 0.0 else "in"].append(["line", project(a), project(b), colour, w])


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s / 2.0


## The opening's outline (clockwise from its top left), its corners rounded.
func outline(r: Rect2, rad: float) -> PackedVector2Array:
	rad = clampf(rad, 0.0, minf(r.size.x, r.size.y) / 2.0)
	var out := PackedVector2Array()
	var cs := [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad),
		Vector2(r.position.x + rad, r.end.y - rad)]
	for i in 4:
		for j in (5 if rad >= 0.5 else 1):
			var a := PI + i * PI / 2.0 + j * PI / 8.0
			out.append(cs[i] + Vector2(cos(a), sin(a)) * rad)
	return out


## The middle of the back's foot, in the parent's coordinates.
func mouth() -> Vector2:
	return get_transform() * quad[2].lerp(quad[3], 0.5)


## The back's centre as seen, in the parent's coordinates (where a card comes from or goes to the deck).
func center() -> Vector2:
	return get_transform() * on_back(Vector2(0.5, 0.5))


## A point of the back (0..1 across and down the card) as seen, in the box.
func on_back(uv: Vector2) -> Vector2:
	var h := square_to_quad(quad) * Vector3(uv.x, uv.y, 1.0)
	return Vector2(h.x, h.y) / h.z


## Where the deck's top card has its top left corner, upright (center() less half a card).
func top() -> Vector2:
	return center() - card / 2.0


## The top card's corners as seen (top left, top right, bottom right, bottom left of the card, whichever way its back's
## picture is turned: a drawn card is the card's shape), in the parent's coordinates.
func top_quad() -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in quad:
		out.append(get_transform() * q)
	return out


## The upright card of `card_size` laid as close as it goes over the top card's back as seen (a drawn card starts
## there): {"center", "scale", "rot"} in the parent's coordinates (least squares: a turn and a scale, no skew).
func top_fit(card_size: Vector2) -> Dictionary:
	var q := top_quad()
	var c := (q[0] + q[1] + q[2] + q[3]) / 4.0
	var h := card_size / 2.0
	var a := [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]
	var z := Vector2.ZERO
	var n := 0.0
	for i in 4:
		var b: Vector2 = q[i] - c
		z += Vector2(a[i].x * b.x + a[i].y * b.y, a[i].x * b.y - a[i].y * b.x)
		n += a[i].length_squared()
	return {"center": c, "scale": z.length() / n, "rot": z.angle()}


static func draw_back(ci: CanvasItem, r: Rect2, b := "") -> void:
	CardBacks.draw(ci, r, b)


## Draws the back's picture again (its own frame: the card's size, turned at 90 and 270) at the screen's pixels.
func _paint_back() -> void:
	if not _tex:
		return
	var turned := (int(round(float(v.get("back_turn", 0)) / 90.0)) % 2) != 0
	var frame := Vector2(card.y, card.x) if turned else card
	var res := Icons.pixel_scale() * 1.5  # (a little more: the page shows it 2-3x)
	_tex.size = Vector2i(maxi(1, ceili(frame.x * res)), maxi(1, ceili(frame.y * res)))
	_paint.frame = frame
	_paint.res = res
	_paint.back = back
	_paint.size = Vector2(_tex.size)
	_paint.queue_redraw()
	_tex.render_target_update_mode = SubViewport.UPDATE_ONCE


func _hovered(on: bool) -> void:
	_hover += 1
	if not on:
		_show_hint(false)
		return
	if is_inside_tree():
		get_tree().create_timer(maxf(0.0, float(v.hint_delay))).timeout.connect(_hint_due.bind(_hover))


func _hint_due(n: int) -> void:
	if n != _hover or not is_inside_tree():
		return
	_show_hint(true)
	if float(v.hint_hold) > 0.0:
		get_tree().create_timer(float(v.hint_hold)).timeout.connect(func(): if n == _hover: _show_hint(false))


## The hint by the deck (on its left: the decks are at the board's right edge): a deck icon and the cards in the deck,
## a hand icon and the cards in hand (words when there are no icons).
func _show_hint(on: bool) -> void:
	if not on:
		if _hint:
			_hint.visible = false
		return
	if not _hint:
		_hint = PanelContainer.new()
		_hint.name = "Hint"
		_hint.theme = Fonts.theme()
		_hint.theme_type_variation = &"TooltipPanel"
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint.top_level = true
		_hint.z_index = 100
		add_child(_hint)
	_hint.visible = true
	_fill_hint()


func _fill_hint() -> void:
	for c in _hint.get_children():
		_hint.remove_child(c)
		c.queue_free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_hint.add_child(row)
	var icons := Icons.picture("deck_count") != null and Icons.picture("hand_count") != null
	if not icons:
		var l := Label.new()
		l.theme_type_variation = &"TooltipLabel"
		l.text = hint_text()
		row.add_child(l)
	else:
		for part in [["deck_count", count], ["hand_count", hand]]:
			if part[1] < 0:
				continue
			var pic := TextureRect.new()
			pic.name = part[0]
			pic.texture = Icons.texture(part[0], 22)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.custom_minimum_size = Vector2(22, 22)
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var l := Label.new()
			l.theme_type_variation = &"TooltipLabel"
			l.text = str(part[1])
			l.custom_minimum_size.x = 18
			row.add_child(pic)
			row.add_child(l)
	_hint.reset_size()
	var g := get_global_transform_with_canvas()
	var left := g * Vector2(opening().position.x, opening().get_center().y)
	_hint.position = Vector2(left.x - _hint.size.x - 6.0, left.y - _hint.size.y / 2.0)


## The niche (its back wall, its walls lit by the lamp, darker deeper in; the deck's shadow on the back wall).
func _draw_niche(ci: CanvasItem) -> void:
	var o := outline(opening(), float(v.opening_radius))
	var d := float(v.niche_depth)
	var deep := PackedVector2Array()
	for p in o:
		deep.append(project(Vector3(p.x, p.y, d)))
	ci.draw_colored_polygon(deep, col("niche_fill"))
	var mid := opening().get_center()
	var wall := col("niche_wall")
	var dark := float(v.niche_dark)
	for i in o.size():
		var a := o[i]
		var b := o[(i + 1) % o.size()]
		var n2 := (b - a).orthogonal().normalized()
		if n2.dot(mid - (a + b) / 2.0) < 0.0:
			n2 = -n2
		var n := Vector3(n2.x, n2.y, 0.0)
		if not facing(n, Vector3(a.x, a.y, 0.0)) or a.distance_to(b) < 0.01:
			continue
		var s := lit(n)
		var near := Color(wall.r * s, wall.g * s, wall.b * s, wall.a)
		var far := near.darkened(dark)
		ci.draw_polygon(PackedVector2Array([a, b, deep[(i + 1) % o.size()], deep[i]]), PackedColorArray([near, near, far, far]))
	var t := thickness()
	if t <= 0.0 or int(v.shadow_layers) <= 0:
		return
	var away := -_light  # (from the lamp: onto the back wall)
	if away.z <= 0.01:
		return
	var hw := card.x / 2.0
	var hh := card.y / 2.0
	var on_wall := PackedVector2Array()
	for u in [-hw, hw]:
		for w in [-hh, hh]:
			for n in [0.0, t]:
				var p := corner(u, w, n)
				on_wall.append(project(p + away * (d - p.z) / away.z))
	var hull := Geometry2D.convex_hull(on_wall)
	hull.remove_at(hull.size() - 1)  # (it ends where it starts)
	for i in int(v.shadow_layers):
		for p in Geometry2D.offset_polygon(hull, i * float(v.shadow_step), Geometry2D.JOIN_ROUND):
			ci.draw_colored_polygon(p, Color(0, 0, 0, float(v.shadow_alpha)))


func _draw_ops(ci: CanvasItem, list: Array) -> void:
	for op in list:
		if op[0] == "poly":
			ci.draw_colored_polygon(op[1], op[2])
		else:
			ci.draw_line(op[1], op[2], op[3], op[4], true)


func _draw_face(ci: CanvasItem, pts: PackedVector2Array) -> void:
	if pts.size() >= 3 and absf(_area(pts)) > 0.25:
		ci.draw_colored_polygon(pts, Color(shade_back, shade_back, shade_back))


## The opening's edge and its lit lower lip (over what is in the niche).
func _draw_rim(ci: CanvasItem) -> void:
	var r := opening()
	var rad := float(v.opening_radius)
	if int(v.niche_border_w) > 0:
		var o := outline(r, rad)
		o.append(o[0])
		ci.draw_polyline(o, col("niche_border"), float(v.niche_border_w), true)
	ci.draw_line(Vector2(r.position.x + rad, r.end.y + 0.5), Vector2(r.end.x - rad, r.end.y + 0.5), col("niche_lip"), float(v.niche_lip_w), true)


## One of the deck's layers: draws its part (hole: the opening as the clip's mask).
class _Layer:
	extends Control
	var pile: DeckPile
	var part := ""

	func _init(p: DeckPile, what: String) -> void:
		pile = p
		part = what
		name = what.capitalize().replace(" ", "")
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		match part:
			"hole":
				draw_colored_polygon(pile.outline(pile.opening(), float(pile.v.opening_radius)), Color.WHITE)
			"niche":
				pile._draw_niche(self)
			"in", "out":
				pile._draw_ops(self, pile.ops[part])
			"face_in":
				pile._draw_face(self, pile.face["in"])
			"face_out":
				pile._draw_face(self, pile.face.out)
			"rim":
				pile._draw_rim(self)


## The back's picture, flat, in its own frame (drawn into the SubViewport the shader reads), and its way up when
## DeckPile.up_mark is on.
class _Paint:
	extends Control
	var frame := Vector2(72, 104)
	var res := 1.0
	var back := ""

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(res, res))
		DeckPile.draw_back(self, Rect2(Vector2.ZERO, frame), back)
		if not DeckPile.up_mark:
			return
		var c := Vector2(frame.x / 2.0, frame.y * 0.3)
		var s := minf(frame.x, frame.y) * 0.22
		var ink := Color(1.0, 0.95, 0.75, 0.95)
		var rim := Color(0.1, 0.05, 0.0, 0.9)
		var fs := int(maxf(8.0, minf(frame.x, frame.y) * 0.2))
		draw_style_box(Palette.raw_box(Color(0, 0, 0, 0.55), 6), Rect2(c.x - fs * 1.9, c.y - s - 4, fs * 3.8, s * 1.2 + fs + 14))
		var tip := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c + Vector2(-s * 0.8, 0)])
		draw_colored_polygon(tip, rim)
		draw_colored_polygon(PackedVector2Array([tip[0] + Vector2(0, 2), tip[1] + Vector2(-2, -1), tip[2] + Vector2(2, -1)]), ink)
		draw_line(c, c + Vector2(0, s * 1.2), rim, s * 0.5)
		draw_line(c, c + Vector2(0, s * 1.2 - 1), ink, s * 0.5 - 2)
		var font := ThemeDB.fallback_font
		var at := Vector2(0, c.y + s * 1.2 + fs + 2)
		draw_string_outline(font, at, "ВЕРХ", HORIZONTAL_ALIGNMENT_CENTER, frame.x, fs, 4, rim)
		draw_string(font, at, "ВЕРХ", HORIZONTAL_ALIGNMENT_CENTER, frame.x, fs, ink)
