class_name DeckPile
extends Control
## A player's deck beside the hero, standing straight up in a slot cut into the table, sunk to half its height (only
## its upper half sticks out of the slot). Its back faces the player, turned a little away on the right (a perspective:
## its right edge a bit shorter, farther), the cards' thickness a strip on its right: thinner as cards are drawn,
## thicker as cards are shuffled in; a drawn card comes up out of the slot (top()). The exact number, and the cards in
## that player's hand, show on hover (on touch: a finger held on it, TouchInput).

const SIZE := Vector2(84, 138)
const CARD := Vector2(72, 104)  # a card: its short side lies along the table, its long side stands up
const FRONT := Vector2(8, 150)  # the deck's bottom left corner (its back's), under the table
const BACK_W := 58.0  # how wide its back shows, turned a little away
const LEAN := 4.0  # how much shorter its right edge is at each end (the perspective)
const MAX := 22.0  # the thickest deck (30 cards and more)

var count := -1:
	set(v):
		if v == count:
			return
		count = v
		_tip()
		queue_redraw()
		if _stack:
			_stack.queue_redraw()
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
	var above := _Above.new()  # the part of the deck above the table: the rest is in the slot
	above.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(above)
	_stack = _Stack.new()
	_stack.material = Tactile.deck_material()  # (the lamp's glint on its back)
	above.add_child(_stack)
	add_child(_Lip.new())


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


## Where the table cuts the deck: the slot's front edge at the back's left (the deck's half height).
func cut() -> Vector2:
	return Vector2(FRONT.x, FRONT.y - CARD.y / 2.0)


## The slot's opening on the table: front left, front right, back right, back left (a narrow band: seen from the front).
func opening() -> PackedVector2Array:
	var c := cut()
	var r := FRONT.x + BACK_W + MAX / 2.0
	return PackedVector2Array([c + Vector2(-6, 5), Vector2(r + 6, c.y + 5), Vector2(r + 4, c.y - 3), c + Vector2(-4, -3)])


## The middle of the slot's opening, in the parent's coordinates (a drawn card comes up out of it).
func mouth() -> Vector2:
	return position + cut() + Vector2(BACK_W / 2.0, 0)


## Where a card standing in the slot has its top left corner (cards are drawn from here: they come up out of it).
func top() -> Vector2:
	return mouth() - Vector2(CARD.x / 2.0, CARD.y)


static func draw_back(ci: CanvasItem, r: Rect2, back := "") -> void:
	CardBacks.draw(ci, r, back)


## The table round the slot: the deck's shadow and the dark opening.
func _draw() -> void:
	var o := opening()
	var t := thickness()
	if t > 0.0:  # the light comes from the board's side: a soft shadow on the table right of the deck
		var f := side_quad()[2]
		f.y = cut().y
		for i in 5:
			var g := 3.0 + i * 4.0
			draw_colored_polygon(PackedVector2Array([f + Vector2(-2, 2), f + Vector2(g + 4, 4), f + Vector2(g + 2, -6 - g * 0.4),
				f + Vector2(-2, -6)]), Color(0, 0, 0, 0.1))
	var c := (o[0] + o[2]) / 2.0
	for g in [6.0, 3.0]:  # a dark bevel round the cut, softer outside
		var ring := PackedVector2Array()
		for q in o:
			ring.append(q + (q - c).normalized() * g)
		draw_colored_polygon(ring, Color(0.06, 0.04, 0.02, 0.25 if g > 4.0 else 0.5))
	draw_colored_polygon(o, Color(0.02, 0.015, 0.01, 0.95))
	draw_line(o[3], o[2], Color(0.55, 0.42, 0.25, 0.8), 1.5, true)  # the far edge of the cut, lit


## Above the table: the deck's outline over the plane the table cuts it at (the deck's own drawing is clipped to it).
class _Above:
	extends Control

	func _init() -> void:
		size = SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pile := get_parent() as DeckPile
		var q := pile.back_quad()
		var s := pile.side_quad()
		var y := pile.cut().y
		draw_colored_polygon(PackedVector2Array([q[0], q[1], s[1], Vector2(s[1].x, y), Vector2(q[0].x, y)]), Color.WHITE)


## The deck itself, whole (the part in the slot is clipped away): its back and the cards' edges on its right.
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
		# darker where it goes down into the slot
		var y := pile.cut().y
		var up := Vector2(0, -16)
		var dark := Color(0, 0, 0, 0.6)
		var a := Vector2(q[0].x, y)
		var b := Vector2(s[1].x, y)
		draw_polygon(PackedVector2Array([a, b, b + up, a + up]), PackedColorArray([dark, dark, clear, clear]))


## The slot's front rim over the deck's foot: the table's edge, lit, where the deck goes in.
class _Lip:
	extends Control

	func _init() -> void:
		size = SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var o: PackedVector2Array = (get_parent() as DeckPile).opening()
		draw_line(o[0] + Vector2(0, -1), o[1] + Vector2(0, -1), Color(0.05, 0.03, 0.02, 0.9), 2.0, true)
		draw_line(o[0] + Vector2(0, 1), o[1] + Vector2(0, 1), Color(1.0, 0.9, 0.7, 0.45), 1.5, true)
