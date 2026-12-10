class_name GameCursor
extends Node
## The game's own mouse cursor (0.79), over every screen (ui/main.gd adds it): a small dark pointer in a bronze rim
## (0.81: pictures in the icons' engraved-bronze style, ui/icons/cursor_<state>.webp, tools/gen_ui_sheets.py). Its
## states: normal; over something to click (a warm amber body); holding a card (a card under the pointer); aiming at a target (a bronze ring with a green middle) or at something it
## may not target (a red ring, struck through). Fields keep the system's I-beam (their own shape). Settings'
## "System cursor" (system_cursor) brings the system's arrow back. Touch screens show no cursor anyway.

const SIZE := 32  # pixels (a hardware cursor's size)
## Each state's hotspot (the pixel that points).
const STATES := {"normal": Vector2(3, 2), "click": Vector2(3, 2), "drag": Vector2(3, 2), "target": Vector2(16, 16),
	"no_target": Vector2(16, 16)}
## The box the pointer's picture is fitted into, its tip on the hotspot.
const POINTER := 26.0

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


## A state's picture, SIZE x SIZE: its painted picture trimmed, shrunk (a pointer into POINTER, its tip on the
## hotspot; the crosshairs across the square, their middle on it).
static func image(st: String) -> Image:
	var img := Icons.picture("cursor_" + st).duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(img.get_used_rect())
	var spot: Vector2 = STATES[st]
	var pointer := spot != Vector2(SIZE, SIZE) / 2.0
	var k := (POINTER if pointer else SIZE - 2.0) / maxf(img.get_width(), img.get_height())
	img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var at := Vector2i(spot) - (_tip(img) if pointer else img.get_size() / 2)
	var out := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	out.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
	return out


## A pointer's tip: the leftmost solid pixel of its top solid row.
static func _tip(img: Image) -> Vector2i:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				return Vector2i(x, y)
	return Vector2i.ZERO
