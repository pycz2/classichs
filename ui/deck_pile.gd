class_name DeckPile
extends Control
## A player's deck at the board's right edge, standing up in a niche of the table's frame as in the original (the
## opponent's above End Turn, the player's below it): its back to the player, turned a little away on the right (a
## perspective: its right edge a bit shorter, farther), the cards' thickness a strip on its right: thinner as cards are
## drawn, thicker as cards are shuffled in; a drawn card lifts off it (top()). The exact number, and the cards in that
## player's hand, show on hover (on touch: a finger held on it, TouchInput).
## Every number of its look comes from data/deck_pile.json (read once; DEFAULTS are the values it had in code, used
## for the keys the file leaves out); tune() applies other values live (the owner's page, docs/deck-pile.md).

const PATH := "res://data/deck_pile.json"
## The look's values. Points are [x, y], rects [x, y, w, h], colours "#rrggbbaa". "opp" holds the opponent's deck's own
## values over these (its place at least); "mirror" flips a deck left to right (its strip on the left).
const DEFAULTS := {
	"pos": [1166, 400],  # the player's deck: below End Turn and the clock (in a niche of the frame, as the original)
	"opp": {"pos": [1166, 176]},  # the opponent's: above End Turn
	"mirror": false,
	"size": [96, 124],  # its box (the hover area; the glint's frame)
	"niche": [4, 4, 86, 116],  # the niche cut into the frame, in the box
	"niche_radius": 7,
	"niche_fill": "#0805039e",
	"niche_border": "#050403b3",
	"niche_border_w": 1,
	"niche_shade": 10,  # the frame's edge shades the recess from the lamp: this deep under its upper edge
	"niche_shade_alpha": 0.3,
	"niche_lip": "#ffe6b359",  # the lit lower lip
	"niche_lip_w": 1.5,
	"card": [72, 104],  # a card standing up: its short side along the niche's floor
	"front": [10, 114],  # the back's bottom left corner, on the niche's floor
	"back_w": 62,  # how wide its back shows, turned a little away
	"lean": 3,  # how much shorter its right edge is at each end (the perspective)
	"thick_one": 3.65,  # how thick (px) with 1 card...
	"thick_per_card": 0.65,  # ...and each card more...
	"thick_max": 20,  # ...up to the thickest (30 cards)
	"side_w": 0.5,  # the cards' edges as wide as this part of its thickness...
	"side_slope": 0.35,  # ...narrowing away by this much of that width
	"strip": "#2a2116ff",  # the strip under the cards' edges
	"edge_light": "#c9b48aff",  # the cards' edges, light and dark by turns
	"edge_dark": "#8a6d2cff",
	"edge_cards": 2,  # cards per edge line
	"edge_w": 0.6,  # an edge line's width, of its share of the strip
	"edge_top": "#f4ecd8ff",  # the strip's top edge, lit
	"edge_right": "#261a0dff",  # the back's right edge
	"edge_foot": "#1a1208ff",  # the strip's foot on the niche's floor
	"turn_dim": 0.16,  # the back darker where it turns away (right)
	"shadow_alpha": 0.09,  # the deck's shadow on the niche's back wall, right of and behind it: layers this dark...
	"shadow_layers": 4,
	"shadow_start": 2,  # ...the first this far out...
	"shadow_step": 2.5,  # ...each next one this much farther
	"shadow_top_x": 0.4,  # how far its top left corner goes right (of the layer's offset)...
	"shadow_top_y": 0.3,  # ...and down; the right side goes down as much
	"shadow_bottom_y": 0.2,  # its bottom goes down this much
	"glint": 0.62,  # where the lamp's glint lies across its back (the cards' shader place: 0 right, 1 left)
	"gloss": 0.1,  # how bright the glint is
	"bottom_shade": 0.08,  # its back a little darker towards the bottom
}

## The values in use: DEFAULTS with the file's over them, or the last tune()'s.
static var V := _load()

var count := -1:
	set(n):
		if n == count:
			return
		count = n
		_tip()
		_redraw()
## Cards in the same player's hand (shown on hover too; -1 = not shown).
var hand := -1:
	set(n):
		if n != hand:
			hand = n
			_tip()
## The player's own deck (V) or the opponent's (V with V.opp over it).
var own := true:
	set(x):
		own = x
		_apply()
## This deck's values (V, the opponent's with V.opp over them) and the ones its drawing uses.
var v := {}
var card: Vector2  # a card standing up
var front: Vector2  # the back's bottom left corner
var back_w := 0.0
var lean := 0.0

var _stack: Control
var _shape: Control
## The back its cards show (CardBacks; "" = the player's own): its owner's (Looks).
var back := "":
	set(b):
		back = b
		if _stack:
			_stack.queue_redraw()


static func _load() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	return _over(d if d is Dictionary else {})


static func _over(d: Dictionary) -> Dictionary:
	var out := DEFAULTS.duplicate(true)
	out.merge(d.duplicate(true), true)
	out.opp = DEFAULTS.opp.merged(d.get("opp", {}), true)  # (its place stays its own when the values leave it out)
	return out


## Applies a look's values (the file's form; keys left out take DEFAULTS) to every deck at once.
static func tune(d: Dictionary) -> void:
	V = _over(d)
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		for p in tree.get_nodes_in_group("deck_piles"):
			p._apply()


func _tip() -> void:
	tooltip_text = TranslationServer.translate("Cards in deck: %d") % count
	if hand >= 0:
		tooltip_text += "\n" + TranslationServer.translate("Cards in hand: %d") % hand


func _init() -> void:
	add_to_group("deck_piles")
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shape = _Shape.new()  # the deck's outline: its drawing is clipped to it (the back's ends lean in)
	_shape.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(_shape)
	_stack = _Stack.new()
	_stack.material = Tactile.deck_material()  # (the lamp's glint on its back)
	_shape.add_child(_stack)
	_apply()


## Takes its values (V, the opponent's over them) and draws again.
func _apply() -> void:
	v = V.duplicate(true)
	if not own:
		v.merge(V.get("opp", {}), true)
	card = vec("card")
	front = vec("front")
	back_w = float(v.back_w)
	lean = float(v.lean)
	size = vec("size")
	custom_minimum_size = size
	_shape.size = size
	_stack.size = size
	position = vec("pos")
	pivot_offset = Vector2(niche().get_center().x, 0)
	scale = Vector2(-1, 1) if v.mirror else Vector2.ONE
	var m := _stack.material as ShaderMaterial
	if m:
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("place", float(v.glint))
		m.set_shader_parameter("gloss", float(v.gloss))
		m.set_shader_parameter("shade", float(v.bottom_shade))
	_redraw()


func _redraw() -> void:
	queue_redraw()
	if _shape:
		_shape.queue_redraw()
		_stack.queue_redraw()


## A value as a Vector2 ([x, y]), a Rect2 ([x, y, w, h]), a Color ("#rrggbbaa").
func vec(k: String) -> Vector2:
	return Vector2(v[k][0], v[k][1])


func col(k: String) -> Color:
	return Color.html(str(v[k]))


## How thick the deck is (the cards' count as px): 0 for an empty one.
func thickness() -> float:
	return 0.0 if count <= 0 else minf(float(v.thick_max), float(v.thick_one) + (count - 1) * float(v.thick_per_card))


## Its back as seen: top left, top right, bottom right, bottom left; its left and right edges vertical, the right one
## shorter (turned away).
func back_quad() -> PackedVector2Array:
	var top := front.y - card.y
	var r := front.x + back_w
	return PackedVector2Array([Vector2(front.x, top), Vector2(r, top + lean), Vector2(r, front.y - lean), front])


## The cards' edges seen on its right (the same corners' order): as wide as half its thickness, narrowing away.
func side_quad() -> PackedVector2Array:
	var q := back_quad()
	var w := thickness() * float(v.side_w)
	var d := Vector2(w, w * float(v.side_slope))
	return PackedVector2Array([q[1], q[1] + d, q[2] + Vector2(w, -d.y), q[2]])


## The niche it stands in, cut into the table's frame.
func niche() -> Rect2:
	var n: Array = v.niche
	return Rect2(n[0], n[1], n[2], n[3])


## The middle of the deck's foot, in the parent's coordinates (a drawn card stands on it before it lifts off).
func mouth() -> Vector2:
	return get_transform() * (front + Vector2(back_w / 2.0, 0))


## Where the deck's top card has its top left corner (cards are drawn from here: they lift off it).
func top() -> Vector2:
	return mouth() - Vector2(card.x / 2.0, card.y)


static func draw_back(ci: CanvasItem, r: Rect2, b := "") -> void:
	CardBacks.draw(ci, r, b)


## The niche: a dark recess with a soft shade under its upper edge and a lit lower lip; the deck's shadow on its
## back wall.
func _draw() -> void:
	var n := niche()
	var rad := int(v.niche_radius)
	draw_style_box(Palette.raw_box(col("niche_fill"), rad, col("niche_border"), int(v.niche_border_w)), n)
	var band := Tactile.tray_band(n.grow(-1), float(v.niche_shade), rad)  # (the frame's edge shades the recess from the lamp)
	var shade: PackedColorArray = band[1]
	for i in shade.size():
		if shade[i].a > 0.0:
			shade[i].a = float(v.niche_shade_alpha)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6]),
		band[0], shade)
	draw_line(Vector2(n.position.x + rad, n.end.y + 0.5), Vector2(n.end.x - rad, n.end.y + 0.5), col("niche_lip"), float(v.niche_lip_w), true)
	var t := thickness()
	if t > 0.0:  # the light comes from the board's side, up and left: a soft shadow right of and behind the deck
		var q := back_quad()
		var s := side_quad()
		var tx := float(v.shadow_top_x)
		var ty := float(v.shadow_top_y)
		var by := float(v.shadow_bottom_y)
		for i in int(v.shadow_layers):
			var g := float(v.shadow_start) + i * float(v.shadow_step)
			draw_colored_polygon(PackedVector2Array([q[1] + Vector2(g * tx, g * ty), s[1] + Vector2(g, g * ty), s[2] + Vector2(g, g * by),
				q[3] + Vector2(g, g * by)]), Color(0, 0, 0, float(v.shadow_alpha)))


## The deck's outline: its back and the cards' edges.
class _Shape:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pile := get_parent() as DeckPile
		draw_colored_polygon(pile.back_quad(), Color.WHITE)
		if pile.thickness() > 0.0:
			draw_colored_polygon(pile.side_quad(), Color.WHITE)


## The deck itself: its back and the cards' edges on its right.
class _Stack:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pile: DeckPile = get_parent().get_parent()
		if pile.thickness() <= 0.0:
			return
		var q := pile.back_quad()
		var s := pile.side_quad()
		# the back of the outermost card, upright (clipped to its quad: the right end leans in)
		DeckPile.draw_back(self, Rect2(q[0], Vector2(q[1].x - q[0].x, q[3].y - q[0].y)), pile.back)
		var clear := Color(0, 0, 0, 0)
		var dim := Color(0, 0, 0, float(pile.v.turn_dim))
		draw_polygon(q, PackedColorArray([clear, dim, dim, clear]))  # (darker where it turns away)
		# the cards' edges side by side
		draw_colored_polygon(s, pile.col("strip"))
		var layers := maxi(1, ceili(pile.count / maxf(1.0, float(pile.v.edge_cards))))
		var w := s[1].x - s[0].x
		var light := pile.col("edge_light")
		var dark := pile.col("edge_dark")
		for i in layers:
			var k := (i + 0.5) / layers
			draw_line(s[0].lerp(s[1], k), s[3].lerp(s[2], k), light if i % 2 == 0 else dark, maxf(1.0, w / layers * float(pile.v.edge_w)))
		draw_line(s[0], s[1], pile.col("edge_top"), 1.0, true)  # its top edge, lit
		draw_line(q[1], q[2], pile.col("edge_right"), 1.0, true)
		draw_line(s[3], s[2], pile.col("edge_foot"), 1.0, true)  # its foot on the niche's floor
