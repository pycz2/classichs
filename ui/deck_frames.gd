class_name DeckFrames
extends RefCounted
## A deck's frame by its format (contract 2): a Wild deck is wrapped in stylised vines (the deck lists, the deck
## picker, the deck editor's header); a Standard deck keeps the plain look.

const VINE := Color("355e22")
const LEAF := Color("74b03c")
const LEAF_DARK := Color("3f7a22")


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
	return null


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
