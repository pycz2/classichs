class_name Tactile
extends RefCounted
## The tactile look (0.78 §19; the concept `light` the owner chose): one lamp, up and a little left, lights everything
## the same way. Buttons and panels stand up from the screen and fields sink into it (Box: the theme's boxes and the
## screens' own); cards, minions, heroes, hero powers, weapons and the deck cast soft shadows on what they lie on, a
## lifted one higher; a card under the cursor turns a little towards it and a faint glint of the lamp lies on its
## varnish (tactile_card.gdshader); the board lies under a warm lamp with cool corners (tactile_board.gdshader).
## Settings' "Reduced effects" (weak devices) turns the shaders off: the glint, the tilt, the lamp; the boxes and the
## shadows stay (plain drawing).

## Where the light comes from on the screen (up and a little left).
const LIGHT := Vector2(-0.42, -0.91)
## The most a card under the cursor turns (radians): x turns its right edge away, y its bottom edge.
const TILT := Vector2(0.1, 0.08)
## How strong the lamp's glint on a card is (added light at its brightest).
const GLOSS := 0.1

const CARD_SHADER := preload("res://ui/tactile_card.gdshader")
const BOARD_SHADER := preload("res://ui/tactile_board.gdshader")


## The shaders are on (Settings' "Reduced effects" off).
static func fx() -> bool:
	return not Settings.data.get("reduced_fx", false)


## A card's shadow on the table, for a card k times CardView.SIZE lifted by `lift` (0 lying, 1 raised: hovered, shown
## big): {offset, blur, alpha}. It hangs low over the table: the shadow stays close under it.
static func card_shadow(lift: float, k := 1.0) -> Dictionary:
	return {"offset": Vector2(2, 4) * k * (1.0 + 0.9 * lift), "blur": (6.0 + 7.0 * lift) * k, "alpha": 0.5 - 0.1 * lift}


## A token's shadow on the board (a minion, a hero, a hero power or a weapon), lifted by `lift` (1: attacking). Close
## under it (0.79: 30 % closer than before, the owner); a lifted one falls farther and softer.
static func token_shadow(lift: float) -> Dictionary:
	return {"offset": Vector2(3.5, 6.3) * (1.0 + 0.7 * lift), "blur": 8.4 + 4.2 * lift, "alpha": 0.5 - 0.12 * lift}


## A lifted token grows this much (1: attacking) and rises this many pixels.
const LIFT_GROW := 0.08
const LIFT_RISE := 7.0


static var _cards := {}  # size -> the shared ShaderMaterial of cards that size


## The material every card of this size shares (glint and light; one per size, so they batch). Null with reduced
## effects.
static func card_material(size: Vector2) -> ShaderMaterial:
	if not fx():
		return null
	if not _cards.has(size):
		var m := ShaderMaterial.new()
		m.shader = CARD_SHADER
		m.set_shader_parameter("size", size)
		_cards[size] = m
	return _cards[size]


static var _deck: ShaderMaterial


## The standing deck's back takes the lamp's glint as a card does (DeckPile; both decks share it). Null with reduced
## effects.
static func deck_material() -> ShaderMaterial:
	if not fx():
		return null
	if _deck == null:
		_deck = ShaderMaterial.new()
		_deck.shader = CARD_SHADER
		_deck.set_shader_parameter("size", DeckPile.SIZE)
		_deck.set_shader_parameter("place", 0.62)
	return _deck


## A card's own material while it turns towards the cursor (the shared one cannot tilt it alone).
static func tilted_material(size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CARD_SHADER
	m.set_shader_parameter("size", size)
	return m


## A soft shadow of a convex shape (its outline pts, around c): the shape, offset, its edge fading out over `blur`.
## One mesh: cheap, no material.
static func shadow(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, s: Dictionary) -> void:
	var n := pts.size()
	var off: Vector2 = s.offset
	var blur: float = s.blur
	var col := Color(0, 0, 0, s.alpha)
	var clear := Color(0, 0, 0, 0)
	var at := PackedVector2Array([c + off])
	var cols := PackedColorArray([col])
	for p in pts:  # the shape...
		at.append(p + off)
		cols.append(col)
	for p in pts:  # ...and its edge fading out over the blur
		at.append(p + off + (p - c).normalized() * blur)
		cols.append(clear)
	var idx := PackedInt32Array()
	for i in n:
		var j := (i + 1) % n
		idx.append_array([0, 1 + i, 1 + j, 1 + i, 1 + j, 1 + n + i, 1 + j, 1 + n + j, 1 + n + i])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, at, cols)


static var _grad: Texture2D


## The slope of light over a face: white at the top fading out by the middle, black growing towards the bottom.
static func _gradient() -> Texture2D:
	if _grad == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 0.5001, 1.0])
		g.colors = PackedColorArray([Color(1, 0.97, 0.9, 0.13), Color(1, 1, 1, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.12)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 4
		t.height = 64
		_grad = t
	return _grad


## The lamp on a shape: lighter at its top, darker at its bottom (pts: its outline inside `rect`; k: how strong).
static func light(ci: CanvasItem, pts: PackedVector2Array, rect: Rect2, k := 1.0, flip := false) -> void:
	var uv := PackedVector2Array()
	for p in pts:
		var v := (p - rect.position) / rect.size
		uv.append(Vector2(v.x, 1.0 - v.y if flip else v.y))
	ci.draw_colored_polygon(pts, Color(1, 1, 1, k), uv, _gradient())


## The board under a lamp: a warm pool of light over the middle and the corners in a cool shadow (two layers over the
## board's picture, under everything on the table). Null with reduced effects.
static func board_lamp() -> Control:
	if not fx():
		return null
	var box := Control.new()
	box.name = "Lamp"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for add in [false, true]:  # the shadow first, the light over it
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.material = _board_material(add, 0.62)
		box.add_child(r)
	return box


## A screen's backdrop picture: a little darker towards the edges (Palette.backdrop). Null with reduced effects.
static func vignette() -> Control:
	if not fx():
		return null
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.material = _board_material(false, 0.5)
	return r


static var _boards := {}


static func _board_material(add: bool, strength: float) -> ShaderMaterial:
	var key := "%s%s" % [add, strength]
	if not _boards.has(key):
		var m := ShaderMaterial.new()
		if add:
			var s := Shader.new()  # the lamp's light: the same shader, added instead of multiplied
			s.code = BOARD_SHADER.code.replace("render_mode blend_mul;", "render_mode blend_add;\n#define ADD")
			m.shader = s
		else:
			m.shader = BOARD_SHADER
		m.set_shader_parameter("strength", strength)
		_boards[key] = m
	return _boards[key]


## A button's box in a state (normal, hover, pressed, hover_pressed, disabled) made tactile.
static func button(base: StyleBox, state := "normal") -> StyleBox:
	return base if base == null or base is StyleBoxEmpty or base is Box else Box.new(base, Box.BUTTON, state)


## A panel's box made tactile: a raised rim round a tray a little below it, a shadow under it.
static func panel(base: StyleBox) -> StyleBox:
	return base if base == null or base is StyleBoxEmpty or base is Box else Box.new(base, Box.PANEL)


## A field's box (LineEdit, TextEdit) sunk into the surface.
static func field(base: StyleBox) -> StyleBox:
	return base if base == null or base is StyleBoxEmpty or base is Box else Box.new(base, Box.FIELD)


## Makes a button's own boxes (set by its screen) tactile, each in its state.
static func dress(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if b.has_theme_stylebox_override(st):
			var sb := b.get_theme_stylebox(st)
			if not sb is Box and not sb is StyleBoxEmpty:
				b.add_theme_stylebox_override(st, button(sb, st))


## A box standing up from the screen (a button, a panel) or sunk into it (a field), lit from LIGHT: its own box drawn
## as it is, with a soft shadow under it, a lit edge (bright facing the lamp, dark away from it) and a slope of light
## over its face. A pressed button sinks 2 px (its words too), its shadow tightens, its edge turns concave; a hovered
## one glows warm.
class Box:
	extends StyleBox

	enum { BUTTON, PANEL, FIELD }

	var base: StyleBox
	var kind := BUTTON
	var hover := false
	var press := false
	var radius := 10.0
	var border := 3.0
	var _shadow := StyleBoxFlat.new()
	var _glow: StyleBoxFlat

	func _init(b: StyleBox = null, k := BUTTON, state := "normal") -> void:
		if b == null:
			return
		base = b
		kind = k
		hover = state in ["hover", "hover_pressed"]
		press = kind == BUTTON and state in ["pressed", "hover_pressed"]
		if b is StyleBoxFlat:
			radius = maxi((b as StyleBoxFlat).corner_radius_top_left, (b as StyleBoxFlat).corner_radius_bottom_right)
			border = (b as StyleBoxFlat).border_width_top
		_shadow.bg_color = Color(0, 0, 0, 0)
		_shadow.anti_aliasing = true
		if hover and kind == BUTTON:
			_glow = StyleBoxFlat.new()
			_glow.bg_color = Color(0, 0, 0, 0)
			_glow.shadow_color = Color(Palette.ATTACK.lerp(Color(1, 0.9, 0.6), 0.4), 0.38)
			_glow.shadow_size = 14
			_glow.set_corner_radius_all(int(radius) + 2)
		b.changed.connect(_fit)
		_fit()

	## Its words sit where its own box puts them (a pressed button's 2 px lower).
	func _fit() -> void:
		var sink := 2.0 if press else 0.0
		content_margin_left = base.get_margin(SIDE_LEFT)
		content_margin_right = base.get_margin(SIDE_RIGHT)
		content_margin_top = base.get_margin(SIDE_TOP) + sink
		content_margin_bottom = maxf(0.0, base.get_margin(SIDE_BOTTOM) - sink)
		emit_changed()

	func _draw(ci: RID, rect: Rect2) -> void:
		var r := rect
		match kind:
			BUTTON:  # a short dark shadow below it; held down, it nearly touches the surface
				_drop(ci, r, Color(0, 0, 0, 0.25 if press else 0.55), 3 if press else 9, Vector2(0, 1.5 if press else 4.0))
				if _glow:
					_glow.draw(ci, r)
				if press:
					r.position.y += 2.0
			PANEL:
				_drop(ci, r, Color(0, 0, 0, 0.45), 14, Vector2(0, 7))
		base.draw(ci, r)
		match kind:
			BUTTON:
				_face(ci, r, 0.0, 0.7 if press else 1.0, press)
				_edge(ci, r, 6.0, -1.0 if press else 1.0, 0.4, 0.5)
			PANEL:
				var b := maxf(border, 1.0) + 1.5
				_edge(ci, r, b / 2.0, 1.0, 0.3, 0.35)  # the rim, round in section: its outer slope lit at the top...
				_edge(ci, r.grow(-b / 2.0), b / 2.0, -1.0, 0.2, 0.3)  # ...its inner slope in shade there
				_tray(ci, r.grow(-b), 12.0)  # the rim's shadow falls into the tray along its upper edge
				_face(ci, r, b, 0.45, false)
			FIELD:
				_edge(ci, r, 5.5, -1.0, 0.35, 0.4)
				_tray(ci, r.grow(-1.0), 6.0)

	func _drop(ci: RID, r: Rect2, col: Color, blur: int, off: Vector2) -> void:
		_shadow.shadow_color = col
		_shadow.shadow_size = blur
		_shadow.shadow_offset = off
		_shadow.set_corner_radius_all(int(radius))
		_shadow.draw(ci, r)

	## The rounded edge, `w` px wide: bright where it faces the lamp, dark where it turns away (dir -1: concave).
	func _edge(ci: RID, r: Rect2, w: float, dir: float, lit: float, dark: float) -> void:
		var outer := Tactile._rounded(r, radius, 0.0)
		var mid := Tactile._rounded(r, radius, w * 0.4)
		var inner := Tactile._rounded(r, radius, w)
		var n := outer.size()
		var at := PackedVector2Array()
		var cols := PackedColorArray()
		for ring in [[outer, 1.0], [mid, 0.3], [inner, 0.0]]:  # steepest at the very edge
			for i in n:
				var s: float = Tactile._normal(i, n).dot(Tactile.LIGHT) * dir * ring[1]
				at.append(ring[0][i])
				cols.append(Color(1, 0.97, 0.9, lit * s) if s > 0.0 else Color(0, 0, 0, -dark * s))
		var idx := PackedInt32Array()
		for k in 2:
			for i in n:
				var j := (i + 1) % n
				var a := k * n
				idx.append_array([a + i, a + j, a + n + i, a + j, a + n + j, a + n + i])
		RenderingServer.canvas_item_add_triangle_array(ci, idx, at, cols)

	## The face inside the edge: lighter at the top, darker at the bottom (flipped when pressed).
	func _face(ci: RID, r: Rect2, inset: float, k: float, flip: bool) -> void:
		var pts := Tactile._rounded(r, radius, inset)
		var uv := PackedVector2Array()
		for p in pts:
			var v := (p - r.position) / r.size
			uv.append(Vector2(v.x, 1.0 - v.y if flip else v.y))
		RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([Color(1, 1, 1, k)]), uv, Tactile._gradient().get_rid())

	## A shadow inside its upper edge, `deep` px down (a cut into the surface, the tray under a rim).
	func _tray(ci: RID, r: Rect2, deep: float) -> void:
		var band := Tactile.tray_band(r, deep, radius)
		RenderingServer.canvas_item_add_triangle_array(ci, PackedInt32Array([0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6]),
			band[0], band[1])


## The tray's shadow band along r's upper edge, `deep` px down: dark at the top, clear below, and fading out over
## the rounded corners towards both ends (a square end would show as a piece cut off at the side). [points, colours]:
## the top row left to right, then the bottom row.
static func tray_band(r: Rect2, deep: float, radius: float) -> Array:
	var y := r.position.y
	var fade := maxf(radius, 6.0)
	var xs := [r.position.x, r.position.x + fade, r.end.x - fade, r.end.x]
	var dark := Color(0, 0, 0, 0.3)
	var clear := Color(0, 0, 0, 0)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for row in 2:
		for i in 4:
			pts.append(Vector2(xs[i], y + deep * row))
			cols.append(dark if row == 0 and i in [1, 2] else clear)
	return [pts, cols]


const _CORNER := 6  # segments per rounded corner


## A rounded rect's outline, `inset` px inside it: 4 corners of _CORNER + 1 points each, clockwise from the top left.
static func _rounded(r: Rect2, radius: float, inset: float) -> PackedVector2Array:
	var rad := minf(radius, minf(r.size.x, r.size.y) / 2.0)
	var cr := maxf(rad - inset, 0.0)
	var m := maxf(rad, inset)
	var centres := [r.position + Vector2(m, m), Vector2(r.end.x - m, r.position.y + m), r.end - Vector2(m, m),
		Vector2(r.position.x + m, r.end.y - m)]
	var out := PackedVector2Array()
	for c in 4:
		for i in _CORNER + 1:
			out.append(centres[c] + _normal(c * (_CORNER + 1) + i, 4 * (_CORNER + 1)) * cr)
	return out


## The outward direction of point i of _rounded's outline (n points).
static func _normal(i: int, n: int) -> Vector2:
	var c := i / (_CORNER + 1)
	var k := i % (_CORNER + 1)
	return Vector2.from_angle(PI + c * PI / 2.0 + k * (PI / 2.0) / _CORNER)
