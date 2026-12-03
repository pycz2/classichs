class_name DeckFrames
extends RefCounted
## A deck's frame by its format (contract 2): a Wild deck is wrapped in stylised vines (the deck lists, the deck
## picker, the deck editor's header); a Standard deck keeps the plain look.
## Concepts (2026-12-03, ~/ClassicHS-local/concepts/vines/): CHS_VINES=<one of STYLES> picks the look, raised and
## lit from the upper left like the rest of 0.78; "current" is the flat vine of 0.78.

const VINE := Color("355e22")
const LEAF := Color("74b03c")
const LEAF_DARK := Color("3f7a22")
const STYLES := ["current", "carved", "bronze", "ivy", "thorn", "painted", "leaf"]
const LIGHT := Vector2(-0.6, -0.8)  # towards the light: the upper left
const SHADOW := Vector2(1.0, 1.5)  # where a raised thing's shadow falls, per unit of height

static var style := OS.get_environment("CHS_VINES") if STYLES.has(OS.get_environment("CHS_VINES")) else "current"

## An almond leaf and an ivy leaf in leaf space: x from the stalk (0) to the tip (1), y across.
static var ALMOND := _almond()
static var IVY := _smooth(PackedVector2Array([Vector2(0, 0), Vector2(-0.08, 0.17), Vector2(0.06, 0.4), Vector2(0.3, 0.58),
	Vector2(0.4, 0.38), Vector2(0.62, 0.3), Vector2(1.0, 0), Vector2(0.62, -0.3), Vector2(0.4, -0.38), Vector2(0.3, -0.58),
	Vector2(0.06, -0.4), Vector2(-0.08, -0.17)]))
const IVY_VEINS := [Vector2(0.02, 0), Vector2(0.9, 0), Vector2(0.1, 0), Vector2(0.3, 0.5), Vector2(0.1, 0), Vector2(0.3, -0.5)]
const ALMOND_VEINS := [Vector2(0.04, 0), Vector2(0.85, 0)]


## Draws the vines along rect's edges on a CanvasItem: wild(ci, rect). With a rect alone, wild(rect) gives a Control
## that draws them over that rect (add it as a child; it takes no clicks).
static func wild(on: Variant, rect := Rect2()) -> Variant:
	if on is Rect2:
		var v := _Vines.new()
		v.name = "WildFrame"
		v.position = on.position
		v.size = on.size
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return v
	var ci: CanvasItem = on
	var s := clampf(minf(rect.size.x, rect.size.y) / 64.0, 0.55, 1.4)  # (a small row: thinner vines)
	match style:
		"carved":
			_carved(ci, rect, s)
		"bronze":
			_bronze(ci, rect, s)
		"ivy":
			_ivy(ci, rect, s)
		"thorn":
			_thorn(ci, rect, s)
		"painted":
			_painted(ci, rect, s)
		"leaf":
			_leaf_mark(ci, rect, s)
		_:
			_current(ci, rect, s)
	return null


static func _current(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var r := rect.grow(-2.0 * s)
	var length := 2.0 * (r.size.x + r.size.y)
	var wave := 26.0 * s
	var line := PackedVector2Array()
	var d := 0.0
	while d <= length:
		var at := _along(r, d)
		line.append(at[0] + at[1] * sin(d / wave * TAU) * 2.2 * s)
		d += 3.0
	line.append(line[0])
	ci.draw_polyline(line, VINE, 2.6 * s, true)
	ci.draw_polyline(line, VINE.lightened(0.25), 1.0 * s, true)
	var n := 0
	d = wave * 0.25
	while d < length:  # a leaf at every crest of the wave, turned out and in by turns
		var at := _along(r, d)
		var side := 1.0 if n % 2 == 0 else -1.0
		var base: Vector2 = at[0] + at[1] * side * 2.2 * s
		var dir: Vector2 = (at[1] * side).rotated(side * 0.7)
		_leaf(ci, base, dir, 7.5 * s, LEAF if n % 3 else LEAF_DARK)
		n += 1
		d += wave * 0.5
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:  # a bud at each corner
		ci.draw_circle(c, 3.2 * s, LEAF_DARK, true, -1.0, true)
		ci.draw_circle(c, 1.8 * s, Color("c9e27a"), true, -1.0, true)


## 1. Carved relief: a band of mossy stone round the row, a vine and its leaves cut into it (a sunk groove: its
## lower-right wall catches the light).
static func _carved(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var band := 8.0 * s
	var rad := minf(11.0 * s, rect.size.y / 2.0)
	var mid := _ring(rect.grow(-band / 2.0), rad - band / 2.0)
	ci.draw_polyline(_closed(_points(mid)), Color("56664a", 0.95), band, true)
	_lip(ci, _ring(rect.grow(-0.7 * s), rad - 0.7 * s), 1.4 * s, 1.0)  # the band's outer edge, raised
	_lip(ci, _ring(rect.grow(-band + 0.7 * s), rad - band + 0.7 * s), 1.4 * s, -1.0)  # its inner edge
	var wl := _wave_length(mid, 30.0 * s)
	var groove := PackedVector2Array()
	for i in mid.size():
		groove.append(mid[i][0] + mid[i][1] * sin(i * 2.0 / wl * TAU) * band * 0.2)
	groove = _closed(groove)
	var sunk := Color(0.05, 0.07, 0.03, 0.95)
	var lit := Color(0.9, 1, 0.75, 0.6)
	var leaves := []
	for i in range(int(wl / 8.0), mid.size(), int(wl / 4.0)):  # a leaf at every crest (2 px a point), out and in by turns
		var side := signf(sin(i * 2.0 / wl * TAU))
		var tan: Vector2 = mid[i][1].rotated(PI / 2.0)
		leaves.append(_leaf_points(ALMOND, groove[i], (tan + mid[i][1] * side * 0.9).normalized(), band * 1.1))
	ci.draw_polyline(_shift(groove, SHADOW * 0.6 * s), lit, 2.0 * s, true)
	for l in leaves:
		ci.draw_colored_polygon(_shift(l, SHADOW * 0.6 * s), lit)
	ci.draw_polyline(groove, sunk, 2.0 * s, true)
	for l in leaves:
		ci.draw_colored_polygon(l, sunk)
		ci.draw_polyline(_closed(l), sunk, 0.8, true)
		ci.draw_polyline(_shift(PackedVector2Array([l[0], l[l.size() / 2]]), -SHADOW * 0.4 * s), Color(0.6, 0.7, 0.45, 0.5), 0.7 * s, true)


## 2. Raised bronze filigree: a thin cast-metal vine round the row with a few bevelled leaves and a curl in each
## corner; a soft shadow on the row under it.
static func _bronze(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var r := rect.grow(-3.5 * s)
	var rad := minf(9.0 * s, r.size.y / 2.0)
	var ring := _ring(r, rad)
	var wl := _wave_length(ring, 64.0 * s)
	var stem := PackedVector2Array()
	for i in ring.size():
		stem.append(ring[i][0] + ring[i][1] * sin(i * 2.0 / wl * TAU) * 1.8 * s)
	var bronze := Color("a8722e")
	var shine := Color("ffe3a0")
	_cord(ci, _closed(stem), 2.6 * s, s, bronze, shine)
	var inner := r.grow(-rad)
	for c in [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]:
		var out: Vector2 = (c - r.get_center()).sign()
		var curl := PackedVector2Array()  # a spiral from the corner's stem inwards
		for k in 22:
			var t := k / 21.0
			var a := atan2(out.y, out.x) + t * 4.2 * signf(out.x * out.y)
			curl.append(c + Vector2(cos(a), sin(a)) * rad * 0.8 * (1.0 - t * 0.78))
		_cord(ci, curl, 1.5 * s, s, bronze, shine)
	for i in range(int(wl / 8.0), ring.size(), int(wl / 4.0)):  # a leaf at every crest, out and in by turns
		var side := signf(sin(i * 2.0 / wl * TAU))
		var tan: Vector2 = ring[i][1].rotated(PI / 2.0)
		_blade(ci, ALMOND, stem[i], (tan * 0.8 + ring[i][1] * side).normalized(), 11.0 * s, bronze, s, ALMOND_VEINS)


## 3. Living ivy: no frame, only a few shaded ivy leaves climbing from two corners along the edges.
static func _ivy(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var stem_col := Color("5a4a26")
	for corner in [[rect.position, Vector2.RIGHT, Vector2.DOWN], [rect.end, Vector2.LEFT, Vector2.UP]]:
		var ax: Vector2 = corner[1]
		var ay: Vector2 = corner[2]
		var c: Vector2 = corner[0] + (ax + ay) * 2.5 * s
		var along := PackedVector2Array()
		var down := PackedVector2Array()
		for k in 31:
			along.append(c + ax * k * 3.2 * s + ay * sin(k * 0.45) * 1.4 * s)
		for k in 13:
			down.append(c + ay * k * 3.2 * s + ax * sin(k * 0.6) * 1.2 * s)
		_cord(ci, down, 2.0 * s, s, stem_col, Color("c8b078"))
		_cord(ci, along, 2.3 * s, s, stem_col, Color("c8b078"))
		var green := [Color("3f7a26"), Color("4f8f2c"), Color("5f9e34"), Color("3a6e22")]
		# [on which stem, at which point, size, out (-1: away from the row) or in, tilt along the stem, the row's inside]
		var spots := [[down, 7, 13.0, -1.0, 0.9, ax], [down, 12, 10.0, 1.0, 1.2, ax], [along, 27, 10.0, -1.0, 1.1, ay],
			[along, 18, 13.0, 1.0, 1.4, ay], [along, 9, 15.0, -1.0, 0.8, ay]]
		for i in spots.size():
			var sp: Array = spots[i]
			var line: PackedVector2Array = sp[0]
			var at: Vector2 = line[sp[1]]
			var tan: Vector2 = (line[sp[1]] - line[sp[1] - 1]).normalized()
			var dir: Vector2 = (tan * sp[4] + sp[5] * sp[3]).normalized()
			_blade(ci, IVY, at, dir, sp[2] * s, green[i % green.size()], s, IVY_VEINS)
		_blade(ci, IVY, c, -(ax + ay).normalized().rotated(0.25), 19.0 * s, Color("447f28"), s, IVY_VEINS)  # the corner's big leaf


## 4. Thorn branch: a dark twisted branch round the row, thorns along the top and the bottom, two rose hips.
static func _thorn(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var r := rect.grow(-3.0 * s)
	var rad := minf(8.0 * s, r.size.y / 2.0)
	var ring := _ring(r, rad)
	var wl := 22.0 * s
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in ring.size():
		var w: float = sin(i * 2.0 / wl * TAU) * 1.2 * s
		a.append(ring[i][0] + ring[i][1] * w)
		b.append(ring[i][0] - ring[i][1] * w)
	var bark := Color("553522")
	var sheen := Color("c79a6a")
	_cord(ci, _closed(b), 2.6 * s, s, bark.darkened(0.15), sheen.darkened(0.2))
	_cord(ci, _closed(a), 2.9 * s, s, bark, sheen)
	var n := 0
	for i in range(0, ring.size(), int(20.0 * s / 2.0)):
		var nrm: Vector2 = ring[i][1]
		if absf(nrm.y) < 0.9:  # only the long edges
			continue
		var side := 1.0 if n % 2 == 0 else -1.0
		var tan := nrm.rotated(PI / 2.0)
		var base: Vector2 = ring[i][0] + nrm * side * 1.2 * s
		var tip := base + (nrm * side * 1.0 + tan * 0.45).normalized() * 6.5 * s
		var l := base - tan * 2.0 * s
		var rr := base + tan * 2.0 * s
		ci.draw_colored_polygon(_shift(PackedVector2Array([l, tip, rr]), SHADOW * s), Color(0, 0, 0, 0.35))
		ci.draw_colored_polygon(PackedVector2Array([l, tip, base]), _lit(bark, (l - rr).normalized() * -side))
		ci.draw_colored_polygon(PackedVector2Array([base, tip, rr]), _lit(bark, (rr - l).normalized() * -side))
		ci.draw_line(base, tip, Color(sheen, 0.5), 0.6 * s, true)
		n += 1
	for at in [ring[int(ring.size() * 0.02)][0], ring[int(ring.size() * 0.52)][0]]:  # rose hips near two corners
		for k in [[Vector2(-2.8, 1.0), 2.9], [Vector2(2.2, 2.0), 2.4]]:
			var c: Vector2 = at + k[0] * s
			ci.draw_circle(c + SHADOW * s, k[1] * s, Color(0, 0, 0, 0.35), true, -1.0, true)
			_dome(ci, c, k[1] * s, Color("a3261c"))
			ci.draw_circle(c + LIGHT * k[1] * 0.4 * s, k[1] * 0.3 * s, Color(1, 0.85, 0.75, 0.8), true, -1.0, true)


## 5. Painted vines: our own Codex pictures (ui/vines/: two corners, two repeatable edges, cut from one sheet) laid
## round the row as a 9-slice: corners at the corners, the edge pieces repeated between them; a soft shadow under.
## Anchors (the stem's centre in each picture, px): a corner's horizontal stem at y, its vertical stem at x; an edge's stem at y.
const PIECES := {"corner_a": Vector2(18, 16.5), "corner_b": Vector2(13.5, 15.5), "edge_a": Vector2(0, 10.5), "edge_b": Vector2(0, 11.5)}
static var _tex := {}


static func _painted(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var k := 0.5 * s  # screen px per picture px (the stem: 6 px in the picture)
	var r := rect.grow(-3.0 * s)  # the stem's line
	var half := r.size / 2.0
	for pass_ in [[SHADOW * 1.6 * s, Color(0, 0, 0, 0.45)], [Vector2.ZERO, Color.WHITE]]:
		var off: Vector2 = pass_[0]
		# [the corner, its picture, x and y flips]
		for c in [[r.position, "corner_a", 1, 1], [Vector2(r.end.x, r.position.y), "corner_b", -1, 1], [r.end, "corner_a", -1, -1],
				[Vector2(r.position.x, r.end.y), "corner_b", 1, -1]]:
			var tex := _piece(c[1])
			var at: Vector2 = PIECES[c[1]]
			# the piece reaches at most half way along each edge (the other corner takes the rest)
			var src := Rect2(Vector2.ZERO, Vector2(minf(tex.get_width(), at.x + half.x / k), minf(tex.get_height(), at.y + half.y / k)))
			ci.draw_set_transform_matrix(Transform2D(Vector2(c[2] * k, 0), Vector2(0, c[3] * k), c[0] + off))
			ci.draw_texture_rect_region(tex, Rect2(-at, src.size), src, pass_[1])
		# the edges between the corners: [start, direction along, inwards, the corners' reach at each end]
		var ca: Vector2 = Vector2(_piece("corner_a").get_size()) - PIECES.corner_a
		var cb: Vector2 = Vector2(_piece("corner_b").get_size()) - PIECES.corner_b
		for e in [[r.position, Vector2.RIGHT, Vector2.DOWN, ca.x, cb.x, r.size.x], [Vector2(r.end.x, r.position.y), Vector2.DOWN, Vector2.LEFT, ca.y, cb.y, r.size.y],
				[r.end, Vector2.LEFT, Vector2.UP, ca.x, cb.x, r.size.x], [Vector2(r.position.x, r.end.y), Vector2.UP, Vector2.RIGHT, ca.y, cb.y, r.size.y]]:
			var from: float = minf(e[3] * k, e[5] / 2.0)
			var to: float = e[5] - minf(e[4] * k, e[5] / 2.0)
			if to - from < 4.0:
				continue
			var count := maxi(1, roundi((to - from) / (125.0 * k)))
			var step := (to - from) / count
			for i in count:
				var name := "edge_a" if i % 2 == 0 else "edge_b"
				var tex := _piece(name)
				ci.draw_set_transform_matrix(Transform2D(e[1] * step / tex.get_width(), e[2] * k, e[0] + e[1] * (from + i * step) + off))
				ci.draw_texture_rect_region(tex, Rect2(Vector2(0, -PIECES[name].y), tex.get_size()), Rect2(Vector2.ZERO, tex.get_size()), pass_[1])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _piece(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://ui/vines/%s.png" % name)
	return _tex[name]


## 6. The quiet mark: a faint green rim and one embossed leaf badge on the row's left edge.
static func _leaf_mark(ci: CanvasItem, rect: Rect2, s: float) -> void:
	var rad := int(minf(12.0, rect.size.y / 2.0))
	ci.draw_style_box(Palette.box(Color(0, 0, 0, 0), rad, Color(LEAF, 0.16), int(4.0 * s)), rect.grow(-1.0))
	ci.draw_style_box(Palette.box(Color(0, 0, 0, 0), rad, Color(LEAF.lightened(0.25), 0.7), maxi(1, roundi(1.4 * s))), rect)
	var R := 10.0 * s
	var c := Vector2(rect.position.x - 2.0 * s, rect.get_center().y)
	ci.draw_circle(c + SHADOW * 2.0 * s, R + 1.0 * s, Color(0, 0, 0, 0.22), true, -1.0, true)
	ci.draw_circle(c + SHADOW * 1.0 * s, R + 0.5 * s, Color(0, 0, 0, 0.35), true, -1.0, true)
	_dome(ci, c, R, Color("2d5a1c"))
	var rim := PackedVector2Array()
	var cols := PackedColorArray()
	for k in 41:
		var n := Vector2.RIGHT.rotated(k / 40.0 * TAU)
		rim.append(c + n * (R - 0.8 * s))
		var t := n.dot(LIGHT.normalized())
		cols.append(Color(0.85, 1, 0.65, 0.75 * t) if t > 0 else Color(0, 0, 0, -0.6 * t))
	ci.draw_polyline_colors(rim, cols, 1.4 * s, true)
	_blade(ci, ALMOND, c + Vector2(-0.6, 0.6) * R, Vector2(1, -1).normalized(), R * 1.75, Color("9ed35a"), s * 0.8, ALMOND_VEINS)


# --- the shared drawing --------------------------------------------------------------------------------------------

## Points round a rounded rect, clockwise from the top edge's left end, about 2 px apart: [point, outward normal].
static func _ring(r: Rect2, rad: float) -> Array:
	rad = clampf(rad, 0.5, minf(r.size.x, r.size.y) / 2.0)
	var inner := r.grow(-rad)
	var starts := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
	var out := []
	for i in 4:
		var a: Vector2 = starts[i]
		var b: Vector2 = starts[(i + 1) % 4]
		var nrm := Vector2.UP.rotated(i * PI / 2.0)
		var steps := maxi(1, roundi(a.distance_to(b) / 2.0))
		for k in steps:
			out.append([a.lerp(b, float(k) / steps) + nrm * rad, nrm])
		var arc := maxi(2, roundi(rad * PI / 4.0))
		for k in arc:
			var n2 := nrm.rotated(float(k) / arc * PI / 2.0)
			out.append([b + n2 * rad, n2])
	return out


## The ring's length in points (2 px each) split into whole waves about `want` px long: a wave's length in px.
static func _wave_length(ring: Array, want: float) -> float:
	var length := ring.size() * 2.0
	return length / maxf(1.0, roundf(length / want))


static func _points(ring: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for x in ring:
		p.append(x[0])
	return p


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var c := p.duplicate()
	c.append(p[0])
	return c


static func _shift(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var c := PackedVector2Array()
	for x in p:
		c.append(x + by)
	return c


## A colour lit by a surface facing n (a unit vector in the screen's plane): lighter towards the light.
static func _lit(col: Color, n: Vector2) -> Color:
	var t := n.dot(LIGHT.normalized())
	return col.lightened(0.38 * t) if t > 0.0 else col.darkened(-0.45 * t)


## An edge of a raised band (side 1: the outer edge, -1: the inner one): light where it faces the light, dark elsewhere.
static func _lip(ci: CanvasItem, ring: Array, width: float, side: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for x in ring:
		pts.append(x[0])
		var t: float = (x[1] * side).dot(LIGHT.normalized())
		cols.append(Color(0.9, 1, 0.75, 0.55 * t) if t > 0 else Color(0, 0, 0, -0.55 * t))
	ci.draw_polyline_colors(_closed(pts), cols + PackedColorArray([cols[0]]), width, true)


## A raised cord along pts (a stem, a wire): a soft shadow on the row, a dark edge, the body, the highlight on its
## upper-left side.
static func _cord(ci: CanvasItem, pts: PackedVector2Array, w: float, s: float, body: Color, shine: Color) -> void:
	ci.draw_polyline(_shift(pts, SHADOW * 2.0 * s), Color(0, 0, 0, 0.18), w + 2.0 * s, true)
	ci.draw_polyline(_shift(pts, SHADOW * 1.0 * s), Color(0, 0, 0, 0.4), w + 0.6 * s, true)
	ci.draw_polyline(pts, body.darkened(0.55), w, true)
	ci.draw_polyline(_shift(pts, LIGHT * 0.12 * w), body, w * 0.66, true)
	ci.draw_polyline(_shift(pts, LIGHT * 0.26 * w), Color(shine, 0.85), maxf(0.7, w * 0.24), true)


## A shape from leaf space placed at base, pointing at dir, `length` long.
static func _leaf_points(shape: PackedVector2Array, base: Vector2, dir: Vector2, length: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var side := dir.orthogonal()
	for q in shape:
		p.append(base + (dir * q.x + side * q.y) * length)
	return p


## A raised leaf: a soft shadow on the row, the blade shaded like a low dome lit from the upper left, its dark rim,
## the veins (pairs of points in leaf space) and a glint on the lit side.
static func _blade(ci: CanvasItem, shape: PackedVector2Array, base: Vector2, dir: Vector2, length: float, col: Color, s: float,
		veins := []) -> void:
	var pts := _leaf_points(shape, base, dir, length)
	ci.draw_colored_polygon(_shift(pts, SHADOW * 2.0 * s), Color(0, 0, 0, 0.16))
	ci.draw_colored_polygon(_shift(pts, SHADOW * 1.1 * s), Color(0, 0, 0, 0.34))
	var c := base + dir * length * 0.42
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		ci.draw_primitive(PackedVector2Array([c, a, b]),
			PackedColorArray([col.lightened(0.12), _lit(col, (a - c).normalized()), _lit(col, (b - c).normalized())]), PackedVector2Array())
	ci.draw_polyline(_closed(pts), col.darkened(0.6), maxf(0.7, length / 16.0), true)
	var vp := _leaf_points(PackedVector2Array(veins), base, dir, length)
	for i in range(0, vp.size() - 1, 2):
		ci.draw_line(vp[i], vp[i + 1], col.darkened(0.42), maxf(0.6, length / 18.0), true)
		ci.draw_line(vp[i] - LIGHT * 0.5, vp[i + 1] - LIGHT * 0.5, Color(col.lightened(0.5), 0.35), maxf(0.5, length / 26.0), true)
	ci.draw_line(base + dir * length * 0.2 + dir.orthogonal() * length * 0.1 * signf(dir.orthogonal().dot(LIGHT)),
		base + dir * length * 0.55 + dir.orthogonal() * length * 0.14 * signf(dir.orthogonal().dot(LIGHT)), Color(1, 1, 0.85, 0.45),
		maxf(0.7, length / 14.0), true)


## A disc shaded like a dome lit from the upper left.
static func _dome(ci: CanvasItem, c: Vector2, rad: float, col: Color) -> void:
	var hot := c + LIGHT * rad * 0.35
	for k in 24:
		var a := Vector2.RIGHT.rotated(k / 24.0 * TAU)
		var b := Vector2.RIGHT.rotated((k + 1) / 24.0 * TAU)
		ci.draw_primitive(PackedVector2Array([hot, c + a * rad, c + b * rad]),
			PackedColorArray([col.lightened(0.3), _lit(col, a), _lit(col, b)]), PackedVector2Array())
	ci.draw_arc(c, rad, 0, TAU, 32, col.darkened(0.6), 1.0, true)


static func _almond() -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 9:
		var x := k / 8.0
		p.append(Vector2(x, 0.3 * pow(sin(PI * x), 0.8) * (1.0 - 0.3 * x)))
	for k in range(7, 0, -1):
		var x := k / 8.0
		p.append(Vector2(x, -0.3 * pow(sin(PI * x), 0.8) * (1.0 - 0.3 * x)))
	return p


## A closed outline rounded off (Catmull-Rom, 3 points per side).
static func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var p0 := p[(i - 1 + n) % n]
		var p1 := p[i]
		var p2 := p[(i + 1) % n]
		var p3 := p[(i + 2) % n]
		for k in 3:
			var t := k / 3.0
			out.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	return out


## The point at distance d along the rect's edge (clockwise from the top left) and the outward normal there.
static func _along(r: Rect2, d: float) -> Array:
	d = fposmod(d, 2.0 * (r.size.x + r.size.y))
	if d < r.size.x:
		return [r.position + Vector2(d, 0), Vector2.UP]
	d -= r.size.x
	if d < r.size.y:
		return [Vector2(r.end.x, r.position.y + d), Vector2.RIGHT]
	d -= r.size.y
	if d < r.size.x:
		return [Vector2(r.end.x - d, r.end.y), Vector2.DOWN]
	d -= r.size.x
	return [Vector2(r.position.x, r.end.y - d), Vector2.LEFT]


## An almond leaf from base towards dir, length long, with its middle vein.
static func _leaf(ci: CanvasItem, base: Vector2, dir: Vector2, length: float, col: Color) -> void:
	var side := dir.orthogonal() * length * 0.32
	var tip := base + dir * length
	var mid := base + dir * length * 0.45
	ci.draw_colored_polygon(PackedVector2Array([base, mid + side, tip, mid - side]), col)
	ci.draw_line(base, tip - dir * length * 0.2, col.darkened(0.45), maxf(1.0, length / 9.0), true)


## wild(rect): the vines over a rect, as a node.
class _Vines:
	extends Control

	func _draw() -> void:
		DeckFrames.wild(self, Rect2(Vector2.ZERO, size))
