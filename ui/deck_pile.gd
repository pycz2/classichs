class_name DeckPile
extends Control
## A player's deck beside the hero, standing up in a slot cut into the table: on its short bottom edge, its back
## towards the board, its face towards the screen's right edge, sunk to half its height (only its upper half sticks
## out of the slot). Its top edge shows its thickness from above: thinner as cards are drawn, thicker as cards are
## shuffled in; a drawn card comes up out of the slot (top()). The exact number, and the cards in that player's hand,
## show on hover (on touch: a finger held on it, TouchInput).

const SIZE := Vector2(84, 138)
const CARD := Vector2(72, 104)  # a card: its short side lies along the table's depth, its long side stands up
const DEPTH := Vector2(-0.55, -0.42)  # one pixel of the table's depth on the screen (away from the player: up, left)
const FRONT := Vector2(52, 150)  # the deck's front bottom corner on its back's side, under the table
const SLOT := 24.0  # the slot's width: a full deck and a bit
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


## How thick the deck is (px along the screen's x): 0 for an empty one.
func thickness() -> float:
	return 0.0 if count <= 0 else minf(MAX, 3.0 + count * 0.65)


## Where the table cuts the deck: the slot's front corner on the back's side (the deck's half height).
func cut() -> Vector2:
	return FRONT - Vector2(0, CARD.y / 2.0)


## The slot's opening on the table: front left, front right, back right, back left.
func opening() -> PackedVector2Array:
	var f := cut()
	var z := DEPTH * CARD.x
	return PackedVector2Array([f + Vector2(-7, 8), f + Vector2(SLOT + 4, 8), f + Vector2(SLOT + 6, -4) + z, f + Vector2(-5, -5) + z])


## The middle of the slot's opening, in the parent's coordinates (a drawn card comes up out of it).
func mouth() -> Vector2:
	return position + cut() + Vector2(SLOT / 2.0, 0) + DEPTH * CARD.x / 2.0


## Where a card standing in the slot has its top left corner (cards are drawn from here: they come up out of it).
func top() -> Vector2:
	return mouth() - Vector2(CARD.x / 2.0, CARD.y)


static func draw_back(ci: CanvasItem, r: Rect2) -> void:
	CardBacks.draw(ci, r)


## The table round the slot: the deck's shadow, the dark opening and the far wall inside it.
func _draw() -> void:
	var o := opening()
	var t := thickness()
	if t > 0.0:  # the light comes from the board's side: a shadow on the table right of the deck
		var f := cut() + Vector2(t, 0)
		draw_colored_polygon(PackedVector2Array([f + Vector2(0, 2), f + Vector2(16, 6), f + Vector2(16, 6) + DEPTH * CARD.x,
			f + DEPTH * CARD.x]), Color(0, 0, 0, 0.28))
		var z := DEPTH * CARD.x
		for i in 5:  # its soft edge, away from the lamp (the tactile look)
			var g := 4.0 + i * 5.0
			draw_colored_polygon(PackedVector2Array([f + Vector2(-2, 3), f + Vector2(g + 6, 5 + g * 0.3),
				f + Vector2(g + 6, 5 + g * 0.3) + z, f + z + Vector2(-2, 0)]), Color(0, 0, 0, 0.1))
	var c := (o[0] + o[2]) / 2.0
	for g in [9.0, 5.0]:  # a dark bevel round the cut, softer outside
		var ring := PackedVector2Array()
		for q in o:
			ring.append(q + (q - c).normalized() * g)
		draw_colored_polygon(ring, Color(0.06, 0.04, 0.02, 0.25 if g > 6.0 else 0.5))
	draw_colored_polygon(o, Color(0.02, 0.015, 0.01, 0.95))
	var wall := PackedVector2Array([o[3], o[2], o[2] + Vector2(0, 9), o[3] + Vector2(0, 9)])  # the far wall, going down
	draw_colored_polygon(wall, Color(0.16, 0.11, 0.06, 0.9))
	draw_line(o[3], o[2], Color(0.55, 0.42, 0.25, 0.8), 1.5, true)  # the far edge of the cut, lit


## Above the table: everything over the plane the table cuts the deck at (the deck's own drawing is clipped to it).
class _Above:
	extends Control

	func _init() -> void:
		size = SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f: Vector2 = (get_parent() as DeckPile).cut()
		var back := f + DEPTH * CARD.x * 1.4
		draw_colored_polygon(PackedVector2Array([back, f, Vector2(SIZE.x, f.y), Vector2(SIZE.x, 0),
			Vector2(back.x, 0)]), Color.WHITE)


## The deck itself, whole (the part in the slot is clipped away): its back, its front edge and its top.
class _Stack:
	extends Control

	func _init() -> void:
		size = SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pile: DeckPile = get_parent().get_parent()
		var t := pile.thickness()
		if t <= 0.0:
			return
		var z := DEPTH * CARD.x
		var p0 := FRONT
		var top := p0 - Vector2(0, CARD.y)
		var layers := maxi(1, ceili(pile.count / 2.0))
		# the back of the outermost card, towards the board (seen at a slant)
		draw_set_transform_matrix(Transform2D(-DEPTH, Vector2(0, 1), top + z))
		DeckPile.draw_back(self, Rect2(Vector2.ZERO, CARD))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_colored_polygon(PackedVector2Array([p0, p0 + z, top + z, top]), Color(0, 0, 0, 0.18))  # (it faces away from the light a little)
		# the front edge: the cards' edges side by side
		draw_rect(Rect2(top, Vector2(t, CARD.y)), Color("2a2116"))
		for i in layers:
			var x := top.x + t * (i + 0.5) / layers
			draw_line(Vector2(x, top.y), Vector2(x, p0.y), Color("c9b48a") if i % 2 == 0 else Color("8a6d2c"), maxf(1.0, t / layers * 0.6))
		# the top edge from above, lit
		var lid := PackedVector2Array([top, top + Vector2(t, 0), top + Vector2(t, 0) + z, top + z])
		draw_colored_polygon(lid, Color("e8dcc0"))
		for i in layers:
			var a := top + Vector2(t * (i + 0.5) / layers, 0)
			draw_line(a, a + z, Color("b9a57a") if i % 2 == 0 else Color("f4ecd8"), maxf(1.0, t / layers * 0.5))
		draw_polyline(lid + PackedVector2Array([lid[0]]), Color(0.25, 0.18, 0.08, 0.9), 1.0, true)
		draw_line(top, p0, Color(0.15, 0.1, 0.05), 1.0, true)
		# darker where it goes down into the slot
		var f := pile.cut()
		var up := Vector2(0, -16)
		var dark := Color(0, 0, 0, 0.6)
		var clear := Color(0, 0, 0, 0)
		draw_polygon(PackedVector2Array([f, f + z, f + z + up, f + up]), PackedColorArray([dark, dark, clear, clear]))
		draw_polygon(PackedVector2Array([f, f + Vector2(t, 0), f + Vector2(t, 0) + up, f + up]), PackedColorArray([dark, dark, clear, clear]))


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
