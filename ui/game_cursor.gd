class_name GameCursor
extends Node
## The game's own mouse cursor (0.79), over every screen (ui/main.gd adds it): a small dark pointer in a gold rim with
## a soft shadow (the tactile look), drawn in code. Its states: normal; over something to click (a warm amber body);
## holding a card (a card under the pointer); aiming at a target (a gold ring with a green middle) or at something it
## may not target (a red ring, struck through). Fields keep the system's I-beam (their own shape). Settings'
## "System cursor" (system_cursor) brings the system's arrow back. Touch screens show no cursor anyway.

const SIZE := 32  # pixels (a hardware cursor's size)
## Each state's hotspot (the pixel that points).
const STATES := {"normal": Vector2(3, 2), "click": Vector2(3, 2), "drag": Vector2(3, 2), "target": Vector2(16, 16),
	"no_target": Vector2(16, 16)}
const RIM := Color("f2c94c")
const BODY := Color("1b140f")
const WARM := Color("7a5416")
const GREEN := Color("6cc04a")
const RED := Color("e0533d")
## The pointer's outline (units of SIZE pixels): the tip, down the left side, the notch, the tail, back up.
const ARROW := [Vector2(3, 2), Vector2(3, 24), Vector2(8.5, 19), Vector2(12.5, 27.5), Vector2(16, 26),
	Vector2(12.2, 17.8), Vector2(19.5, 17.8)]

## The state shown now ("": the system's cursor).
var state := "none"
static var _pics := {}  # state -> Texture2D


func _process(_delta: float) -> void:
	var want := "" if Settings.data.get("system_cursor", false) else state_for(get_viewport().gui_get_hovered_control())
	if want == state:
		return
	state = want
	if want == "":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		return
	if not _pics.has(want):
		_pics[want] = ImageTexture.create_from_image(image(want))
	Input.set_custom_mouse_cursor(_pics[want], Input.CURSOR_ARROW, STATES[want])


## The state for the control under the pointer: in a match, what the player does there (holding a card, aiming, over
## a card of the hand); an enabled button: click; else normal.
static func state_for(c: Control) -> String:
	var n: Node = c
	while n:
		if n is MatchView:
			var arrow: TargetArrow = n._arrow
			if arrow.visible:
				return "target" if arrow.hot else "no_target"
			if n._dragging:
				return "drag"
			if n._hover_hand >= 0:  # a card of the hand under the pointer
				return "click"
			break
		n = n.get_parent()
	if c is BaseButton and not c.disabled:
		return "click"
	return "normal"


## A state's picture, SIZE x SIZE: drawn 4x bigger as Icons' shapes, shrunk, raised under the lamp (Icons.relief).
static func image(st: String) -> Image:
	var k := 4.0
	var list := []
	var poly := func(pts: Array, col: Color) -> void:
		list.append(["poly", PackedVector2Array(pts.map(func(p: Vector2) -> Vector2: return p * k)), col])
	var ring := func(r: float, w: float, col: Color) -> void:  # a band around the middle (even-odd: outer, then inner)
		var pts := []
		for rr in [r + w / 2.0, r - w / 2.0]:
			for i in 41:
				pts.append(Vector2(16, 16) + Vector2.from_angle(TAU * i / 40.0) * rr)
		poly.call(pts, col)
	var bar := func(a: Vector2, b: Vector2, w: float, col: Color) -> void:
		var d := (b - a).normalized().orthogonal() * w / 2.0
		poly.call([a + d, b + d, b - d, a - d], col)
	match st:
		"target", "no_target":
			var col := GREEN if st == "target" else RED
			ring.call(10.0, 4.2, BODY)  # (a dark edge: readable on a light screen too)
			ring.call(10.0, 2.2, RIM if st == "target" else col)
			if st == "target":
				for a in 4:
					var dir := Vector2.from_angle(TAU * a / 4.0)
					bar.call(Vector2(16, 16) + dir * 12.4, Vector2(16, 16) + dir * 16.0, 3.2, BODY)
					bar.call(Vector2(16, 16) + dir * 13.0, Vector2(16, 16) + dir * 15.4, 1.6, RIM)
				ring.call(2.0, 4.0, col)
			else:
				bar.call(Vector2(9.5, 22.5), Vector2(22.5, 9.5), 3.8, BODY)
				bar.call(Vector2(9.5, 22.5), Vector2(22.5, 9.5), 1.9, col)
		_:
			if st == "drag":  # a small card held under the pointer
				var card := [Vector2(13, 15), Vector2(24, 13.5), Vector2(26.5, 28.5), Vector2(15.5, 30)]
				poly.call(card, RIM.darkened(0.25))
				poly.call(Array(Geometry2D.offset_polygon(PackedVector2Array(card), -1.4)[0]), BODY)
				poly.call(Array(Geometry2D.offset_polygon(PackedVector2Array(card), -4.0)[0]), Color("3a2a14"))
			poly.call(ARROW, RIM)
			poly.call(Array(Geometry2D.offset_polygon(PackedVector2Array(ARROW), -1.6)[0]), WARM if st == "click" else BODY)
	return Icons.relief(Icons.fill(list, SIZE))
