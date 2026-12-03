class_name EntityView
extends Control
## Base of everything clickable on the table: knows its entity and draws a glow.

signal clicked(view: EntityView)
signal hovered(view: EntityView, on: bool)
signal right_clicked(view: EntityView)

const LONG_PRESS_MS := 550
var _held := {}  # a finger on the view: {n (which press), at}
var _presses := 0

var entity_id := -1
var glow := Color.TRANSPARENT
## The online opponent points at it: red when it has no glow of its own, else a
## faint red ring outside its own glow (the player's green or yellow stays).
var opp_mark := false
const MARK_OUT := 8.0
var _pops := {}  # a number that just changed ("atk", "hp", "armor", "cost") -> 1.0 down to 0.0
## A short bright light (flash()): its colour and how much of it is left (1.0 down to 0.0).
var flash_color := Color.TRANSPARENT
var _flash := 0.0
## How many times it flashed (tests see it even when Anim.instant makes it end at once).
var flashes := 0
## How many times a look on it broke (Wards: a Divine Shield popped, Dormant's amber cracked off; tests see it).
var breaks := 0


var _under_mouse := false
## The tactile look (Tactile): a token (a minion, a hero, a hero power) picked up — attacking (`raised`: the table sets
## it), or chosen to attack — rises off the board (_rise 0..1), its shadow farther below it.
var raised := false
var _rise := 0.0
var _lift_mat: ShaderMaterial
const LIFT_SHADER := preload("res://ui/tactile_lift.gdshader")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func():
		_under_mouse = true
		queue_redraw()
		hovered.emit(self, true))
	mouse_exited.connect(func():
		_under_mouse = false
		queue_redraw()
		hovered.emit(self, false))


## The glow to draw: the game's (playable, selected, target), else a soft light
## while the mouse is over it.
func shown_glow() -> Color:
	if _flash > 0.0:  # something just happened to it: a light over its own glow for a moment
		return Color(flash_color, flash_color.a * minf(1.0, _flash * 1.6)) if glow.a <= 0.0 or _flash > 0.35 else glow
	if glow.a > 0.0:
		return glow
	if opp_mark:
		return Palette.OPPONENT
	return Color(1, 0.96, 0.8, 0.75) if _under_mouse else Color.TRANSPARENT


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		right_clicked.emit(self)
		accept_event()
	elif ev is InputEventScreenTouch:
		_presses += 1
		var n := _presses
		_held = {"n": n, "at": ev.position} if ev.pressed else {}
		if ev.pressed and is_inside_tree():
			get_tree().create_timer(LONG_PRESS_MS / 1000.0).timeout.connect(func():
				if _held.get("n", -1) == n:
					long_press())
	elif ev is InputEventScreenDrag and not _held.is_empty() and ev.position.distance_to(_held.at) > 12.0:
		_held = {}


## A finger held still on the view for a moment: the right click (touch has none).
func long_press() -> void:
	if not _held.is_empty():
		_held = {}
		right_clicked.emit(self)


func set_glow(c: Color) -> void:
	glow = c
	queue_redraw()


func set_opp_mark(on: bool) -> void:
	if on != opp_mark:
		opp_mark = on
		queue_redraw()


## The opponent's ring outside this player's own glow (both shown), or nothing.
func outer_mark() -> Color:
	return Color(Palette.OPPONENT, 0.55) if opp_mark and glow.a > 0.0 else Color.TRANSPARENT


func _draw_glow(rect: Rect2, radius: int, on: CanvasItem = null) -> void:
	var ci: CanvasItem = on if on else self
	if outer_mark().a > 0.0:  # under the own glow: the glows are filled shapes
		soft_glow(ci, func(g: float) -> PackedVector2Array: return PackedVector2Array(), outer_mark(), rect.grow(MARK_OUT), radius + int(MARK_OUT))
	if shown_glow().a > 0.0:
		soft_glow(ci, func(g: float) -> PackedVector2Array: return PackedVector2Array(), shown_glow(), rect, radius)


## A soft light around a shape, not a line: layers of the shape grown wider and
## fainter, gently pulsing. shape(grow) gives the outline grown by grow pixels;
## with a rect, rounded rects are drawn instead.
static func soft_glow(ci: CanvasItem, shape: Callable, col: Color, rect := Rect2(), radius := 0) -> void:
	var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * 3.0)
	for i in range(5, 0, -1):  # narrow, strongest right at the edge
		var gr := i * 1.8
		var c := Color(col, col.a * (0.16 + 0.13 * (5 - i)) * pulse)
		if rect.size != Vector2.ZERO:
			ci.draw_style_box(Palette.box(c, radius + int(gr)), rect.grow(gr))
		else:
			ci.draw_colored_polygon(shape.call(gr), c)


## Eases _rise towards picked up or not (c: the middle it grows from), with the lift's material while it is up.
func _rise_to(delta: float, c: Vector2) -> void:
	var up := 1.0 if raised or glow == Palette.SELECTED else 0.0
	_lift_looks(c)
	if _rise == up:
		return
	_rise = move_toward(_rise, up, delta * 7.0)
	if material == null or material == _lift_mat:
		if _rise > 0.0 and Tactile.fx():
			if _lift_mat == null:
				_lift_mat = ShaderMaterial.new()
				_lift_mat.shader = LIFT_SHADER
			_lift_mat.set_shader_parameter("center", c)
			_lift_mat.set_shader_parameter("lift", _rise)
			material = _lift_mat
		else:
			material = null
	queue_redraw()


## The looks on it with their own material (Wards, the frost, the arcane glow: meta `at`, their place) rise with it.
func _lift_looks(c: Vector2) -> void:
	var k := 1.0 + Tactile.LIFT_GROW * (_rise if material == _lift_mat else 0.0)
	var up := Tactile.LIFT_RISE * (_rise if material == _lift_mat else 0.0)
	for n in get_children():
		if n is Control and n.has_meta("at"):
			n.pivot_offset = c - n.get_meta("at")
			n.scale = Vector2(k, k)
			n.position = n.get_meta("at") - Vector2(0, up)


## A token's soft shadow on the board (its outline pts round c), drawn first: it stays on the board when the token
## rises (the lift's material moves everything the view draws: the shadow is drawn where the lift puts it back).
func _token_shadow(pts: PackedVector2Array, c: Vector2) -> void:
	if material == _lift_mat and _rise > 0.0:
		var k := 1.0 + Tactile.LIFT_GROW * _rise
		var up := Vector2(0, Tactile.LIFT_RISE * _rise)
		var back := PackedVector2Array()
		for p in pts:
			back.append(c + (p + up - c) / k)
		pts = back
		c = c + up / k
	Tactile.shadow(self, pts, c, Tactile.token_shadow(_rise))


## A number in a coloured circle (cost, attack, health).
func _draw_stat(center: Vector2, value: int, color: Color, text_color := Color.WHITE, r := 15.0) -> void:
	draw_circle(center, r + 2, Color.BLACK)
	draw_circle(center, r, color)
	var font := ThemeDB.fallback_font
	var size := int(r * 1.3)
	var s := str(value)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(font, center + Vector2(-w / 2, size * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color.BLACK)
	draw_string(font, center + Vector2(-w / 2, size * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, text_color)


## Card art (procedural, see Art).
func _draw_art(rect: Rect2, card_id: String) -> void:
	Art.paint(self, rect, card_id)


## A number that changed grows for a moment, with its gem, and settles back.
func pop(stat: String) -> void:
	if Anim.d(0.5) > 0.0:
		_pops[stat] = 1.0
		queue_redraw()


## A bright light around it that fades (an effect reached it: a Hero Power changed, a card in the hand buffed).
func flash(col := Color(1.0, 0.9, 0.45)) -> void:
	flashes += 1
	flash_color = col
	if Anim.d(0.7) > 0.0:
		_flash = 1.0
		queue_redraw()


## How big a number draws now (1.0 when it is not popping).
## The glow pulses: draws it again (a card draws only its glow's layer).
func _pulse() -> void:
	queue_redraw()


func bump(stat: String) -> float:
	var p: float = _pops.get(stat, 0.0)
	return 1.0 + 0.55 * sin(PI * (1.0 - p)) if p > 0.0 else 1.0


func _process(delta: float) -> void:
	if glow.a > 0.0 or _flash > 0.0:
		_pulse()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta / maxf(0.01, Anim.d(0.7)))
	if _pops.is_empty():
		return
	for k in _pops.keys():
		_pops[k] -= delta / maxf(0.01, Anim.d(0.5))
		if _pops[k] <= 0.0:
			_pops.erase(k)
	queue_redraw()
