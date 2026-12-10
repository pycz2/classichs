class_name DeckPile
extends Control
## A player's deck at the board's right edge, standing up in a niche of the table's frame as in the original (the
## opponent's above End Turn, the player's below it): its back to the player, turned a little away on the right (a
## perspective: its right edge a bit shorter, farther), the cards' thickness a strip on its right: thinner as cards are
## drawn, thicker as cards are shuffled in; a drawn card lifts off it (top()). The exact number, and the cards in that
## player's hand, show on hover (on touch: a finger held on it, TouchInput).

const SIZE := Vector2(96, 124)
const CARD := Vector2(72, 104)  # a card standing up: its short side along the niche's floor
const FRONT := Vector2(10, 114)  # the back's bottom left corner, on the niche's floor
const BACK_W := 62.0  # how wide its back shows, turned a little away
const LEAN := 3.0  # how much shorter its right edge is at each end (the perspective)
const MAX := 20.0  # the thickest deck (30 cards and more)

var count := -1:
	set(v):
		if v == count:
			return
		count = v
		_tip()
		queue_redraw()
		if _stack:
			_stack.queue_redraw()
			_stack.get_parent().queue_redraw()
## Cards in the same player's hand (shown on hover too; -1 = not shown).
var hand := -1:
	set(v):
		if v != hand:
			hand = v
			_tip()

var _stack: Control
## The back its cards show (CardBacks; "" = the player's own): its owner's (Looks).
var back := "":
	set(v):
		back = v
		if _stack:
			_stack.queue_redraw()


func _tip() -> void:
	tooltip_text = TranslationServer.translate("Cards in deck: %d") % count
	if hand >= 0:
		tooltip_text += "\n" + TranslationServer.translate("Cards in hand: %d") % hand


func _init() -> void:
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shape := _Shape.new()  # the deck's outline: its drawing is clipped to it (the back's ends lean in)
	shape.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(shape)
	_stack = _Stack.new()
	_stack.material = Tactile.deck_material()  # (the lamp's glint on its back)
	shape.add_child(_stack)


## How thick the deck is (the cards' count as px): 0 for an empty one.
func thickness() -> float:
	return 0.0 if count <= 0 else minf(MAX, 3.0 + count * 0.65)


## Its back as seen: top left, top right, bottom right, bottom left; its left and right edges vertical, the right one
## shorter (turned away).
func back_quad() -> PackedVector2Array:
	var top := FRONT.y - CARD.y
	var r := FRONT.x + BACK_W
	return PackedVector2Array([Vector2(FRONT.x, top), Vector2(r, top + LEAN), Vector2(r, FRONT.y - LEAN), FRONT])


## The cards' edges seen on its right (the same corners' order): as wide as half its thickness, narrowing away.
func side_quad() -> PackedVector2Array:
	var q := back_quad()
	var w := thickness() / 2.0
	var d := Vector2(w, w * 0.35)
	return PackedVector2Array([q[1], q[1] + d, q[2] + Vector2(w, -d.y), q[2]])


## The niche it stands in, cut into the table's frame: a little bigger than the thickest deck.
func niche() -> Rect2:
	return Rect2(FRONT.x - 6, FRONT.y - CARD.y - 6, BACK_W + MAX / 2.0 + 14, CARD.y + 12)


## The middle of the deck's foot, in the parent's coordinates (a drawn card stands on it before it lifts off).
func mouth() -> Vector2:
	return position + FRONT + Vector2(BACK_W / 2.0, 0)


## Where the deck's top card has its top left corner (cards are drawn from here: they lift off it).
func top() -> Vector2:
	return mouth() - Vector2(CARD.x / 2.0, CARD.y)


static func draw_back(ci: CanvasItem, r: Rect2, back := "") -> void:
	CardBacks.draw(ci, r, back)


## The niche: a dark recess with a soft shade under its upper edge and a lit lower lip; the deck's shadow on its
## back wall.
func _draw() -> void:
	var n := niche()
	var rad := 7
	draw_style_box(Palette.raw_box(Color(0.03, 0.02, 0.01, 0.62), rad, Color(0.02, 0.015, 0.01, 0.7), 1), n)
	var band := Tactile.tray_band(n.grow(-1), 10.0, rad)  # (the frame's edge shades the recess from the lamp)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6]),
		band[0], band[1])
	draw_line(Vector2(n.position.x + rad, n.end.y + 0.5), Vector2(n.end.x - rad, n.end.y + 0.5), Color(1.0, 0.9, 0.7, 0.35), 1.5, true)
	var t := thickness()
	if t > 0.0:  # the light comes from the board's side, up and left: a soft shadow right of and behind the deck
		var q := back_quad()
		var s := side_quad()
		for i in 4:
			var g := 2.0 + i * 2.5
			draw_colored_polygon(PackedVector2Array([q[1] + Vector2(g * 0.4, g * 0.3), s[1] + Vector2(g, g * 0.3), s[2] + Vector2(g, g * 0.2),
				q[3] + Vector2(g, g * 0.2)]), Color(0, 0, 0, 0.09))


## The deck's outline: its back and the cards' edges.
class _Shape:
	extends Control

	func _init() -> void:
		size = SIZE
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
		size = SIZE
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
		var dim := Color(0, 0, 0, 0.16)
		draw_polygon(q, PackedColorArray([clear, dim, dim, clear]))  # (darker where it turns away)
		# the cards' edges side by side
		draw_colored_polygon(s, Color("2a2116"))
		var layers := maxi(1, ceili(pile.count / 2.0))
		var w := s[1].x - s[0].x
		for i in layers:
			var k := (i + 0.5) / layers
			draw_line(s[0].lerp(s[1], k), s[3].lerp(s[2], k), Color("c9b48a") if i % 2 == 0 else Color("8a6d2c"), maxf(1.0, w / layers * 0.6))
		draw_line(s[0], s[1], Color("f4ecd8"), 1.0, true)  # its top edge, lit
		draw_line(q[1], q[2], Color(0.15, 0.1, 0.05), 1.0, true)
		draw_line(s[3], s[2], Color(0.1, 0.07, 0.03), 1.0, true)  # its foot on the niche's floor
