class_name DeckFrames
extends RefCounted
## A deck's frame by its format (contract 2): a Wild deck is wrapped in painted ivy (the deck lists, the deck
## picker, the deck editor's header, the server's and the tournaments' deck choices); a Standard deck keeps the plain look.
## The ivy is our own Codex picture (0.78.1): one sheet of two corners and two repeatable edges on flat magenta, cut
## into ui/vines/ (the prompt and the cutter: ~/ClassicHS-local/pages/concepts/vines/painted/).

## The pieces and where the stem leaves each (px in the picture): a corner's vertical stem at x and its horizontal one
## at y; an edge's stem at y (the stem is 6 px thick).
const PIECES := {
	"corner_a": [preload("res://ui/vines/corner_a.png"), Vector2(18, 16.5)],
	"corner_b": [preload("res://ui/vines/corner_b.png"), Vector2(13.5, 15.5)],
	"edge_a": [preload("res://ui/vines/edge_a.png"), Vector2(0, 10.5)],
	"edge_b": [preload("res://ui/vines/edge_b.png"), Vector2(0, 11.5)],
}
const SHADOW := Vector2(1.6, 2.4)  # the soft shadow under the ivy (light from the upper left), per unit of scale


## Draws the ivy along rect's edges on a CanvasItem: wild(ci, rect). With a rect alone, wild(rect) gives a Control
## that draws it over that rect (add it as a child; it takes no clicks).
static func wild(on: Variant, rect := Rect2()) -> Variant:
	if on is Rect2:
		var v := _Vines.new()
		v.name = "WildFrame"
		v.position = on.position
		v.size = on.size
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return v
	_ivy(on, rect)
	return null


## The pieces as a 9-slice round rect: the corners at the corners (the top left and the bottom right from one picture,
## the others from the other one, mirrored), the edge pieces repeated between them, their stems joining 3 px in from
## the edge; on a short side each corner reaches half way. A soft shadow first, then the ivy.
static func _ivy(ci: CanvasItem, rect: Rect2) -> void:
	var s := _scale(rect)
	for pass_ in [[SHADOW * s, Color(0, 0, 0, 0.45)], [Vector2.ZERO, Color.WHITE]]:
		for p in pieces(rect):
			ci.draw_set_transform_matrix(p[1].translated(pass_[0]))
			ci.draw_texture_rect_region(p[0], p[3], p[2], pass_[1])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Where the pieces go round rect: [texture, its transform, the part of it drawn, where (in the transformed space)].
static func pieces(rect: Rect2) -> Array:
	var k := 0.5 * _scale(rect)  # screen px per picture px
	var r := rect.grow(-3.0 * _scale(rect))  # the stem's line
	var half := r.size / 2.0
	var out := []
	# [the corner, its piece, x and y flips]
	for c in [[r.position, "corner_a", 1, 1], [Vector2(r.end.x, r.position.y), "corner_b", -1, 1], [r.end, "corner_a", -1, -1],
			[Vector2(r.position.x, r.end.y), "corner_b", 1, -1]]:
		var tex: Texture2D = PIECES[c[1]][0]
		var at: Vector2 = PIECES[c[1]][1]
		var src := Rect2(Vector2.ZERO, Vector2(minf(tex.get_width(), at.x + half.x / k), minf(tex.get_height(), at.y + half.y / k)))
		out.append([tex, Transform2D(Vector2(c[2] * k, 0), Vector2(0, c[3] * k), c[0]), src, Rect2(-at, src.size)])
	var ca: Vector2 = PIECES.corner_a[0].get_size() - PIECES.corner_a[1]  # how far each corner reaches past its stem
	var cb: Vector2 = PIECES.corner_b[0].get_size() - PIECES.corner_b[1]
	# [start, along, inwards, the corners' reach at its two ends, its length]
	for e in [[r.position, Vector2.RIGHT, Vector2.DOWN, ca.x, cb.x, r.size.x], [Vector2(r.end.x, r.position.y), Vector2.DOWN, Vector2.LEFT, cb.y, ca.y, r.size.y],
			[r.end, Vector2.LEFT, Vector2.UP, ca.x, cb.x, r.size.x], [Vector2(r.position.x, r.end.y), Vector2.UP, Vector2.RIGHT, cb.y, ca.y, r.size.y]]:
		var from: float = minf(e[3] * k, e[5] / 2.0)
		var to: float = e[5] - minf(e[4] * k, e[5] / 2.0)
		if to - from < 4.0:
			continue
		var count := maxi(1, roundi((to - from) / (125.0 * k)))  # whole pieces, stretched a little to fit
		var step := (to - from) / count
		for i in count:
			var piece: Array = PIECES.edge_a if i % 2 == 0 else PIECES.edge_b
			var tex: Texture2D = piece[0]
			out.append([tex, Transform2D(e[1] * step / tex.get_width(), e[2] * k, e[0] + e[1] * (from + i * step)),
				Rect2(Vector2.ZERO, tex.get_size()), Rect2(Vector2(0, -piece[1].y), tex.get_size())])
	return out


static func _scale(rect: Rect2) -> float:
	return clampf(minf(rect.size.x, rect.size.y) / 64.0, 0.55, 1.4)  # (a small row: a finer vine)


## wild(rect): the ivy over a rect, as a node.
class _Vines:
	extends Control

	func _draw() -> void:
		DeckFrames.wild(self, Rect2(Vector2.ZERO, size))
