class_name Frames
extends RefCounted
## Card-frame pieces in the style of the original: the mana crystal, the attack
## gem, the health drop, the armour and durability shield, the rarity gem, the
## legendary crest. All draw on any CanvasItem.

const MANA := Color("2f6fe0")
const ATTACK := Color("f2b705")
const HEALTH := Color("d6202a")
const ARMOR := Color("8d99a6")
const GOLD := Color("d9b44a")
## Stat numbers above or below the card's own value.
const BUFFED := Color("4dff5a")
const DAMAGED := Color("ff3b3b")


## A number against the card's own: green above it, red below it (Attack, Health, a card's in the hand too).
static func stat_color(shown: int, base: int) -> Color:
	return BUFFED if shown > base else (DAMAGED if shown < base else Color.WHITE)


## A cost against the card's own: green when cheaper, red when dearer.
static func cost_color(shown: int, base: int) -> Color:
	return BUFFED if shown < base else (DAMAGED if shown > base else Color.WHITE)


## A weapon's Durability: red below its card's, green above (as a minion's Health).
## ponytail: the card's value stands for the maximum (the engine keeps none); a weapon given
## Durability (Upgrade!) and then used down to the card's value shows white, not red.
static func durability_color(dur: int, card: Dictionary) -> Color:
	var full := int(card.get("durability", card.get("health", 0)))
	return DAMAGED if dur < full else (BUFFED if dur > full else Color.WHITE)


static func _number(ci: CanvasItem, c: Vector2, value: int, size: float, col := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	var fs := int(size * 1.08)
	var s := str(value)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := c + Vector2(-w / 2.0, fs * 0.36)
	var outline := maxi(4, int(fs * 0.34))  # a thick black edge keeps every colour readable on every gem
	var u := maxf(0.8, fs / 18.0)
	ci.draw_string_outline(font, at + Vector2(0, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(0, 0, 0, 0.6))
	ci.draw_string_outline(font, at + Vector2(0.6, 2.2) * u, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline + 3, Color(0, 0, 0, 0.25))
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color.BLACK)
	# embossed (the tactile look): its lower edge in shade, its upper edge faintly lit by the lamp
	ci.draw_string(font, at + Vector2(0.3, 1.0) * u, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.darkened(0.5))
	ci.draw_string(font, at + Vector2(-0.3, -0.8) * u, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lerp(Color.WHITE, 0.35))
	ci.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, edge: Color, w: float) -> void:
	ci.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, edge, w, true)


## How wide each generated stat sprite is drawn, in gem radii (see ui/sprites).
const SPRITE_W := {"mana": 2.1, "health": 1.9, "attack_gem": 1.9, "sword": 1.05, "armor": 2.0, "durability": 2.0}


static func mana(ci: CanvasItem, c: Vector2, value: int, r: float, col := Color.WHITE) -> void:
	if Sprites.draw(ci, "mana", c, r * SPRITE_W.mana):
		_number(ci, c, value, r * 1.25, col)
		return
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	_shape(ci, pts, MANA, Color("0b1d4a"), maxf(1.5, r * 0.14))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.85), c + Vector2(r * 0.6, -r * 0.35), c + Vector2(0, -r * 0.1), c + Vector2(-r * 0.6, -r * 0.35)]), Color(1, 1, 1, 0.25))
	_number(ci, c, value, r * 1.25, col)


## aim: where the sword behind the gem points (radians from up, clockwise): to the top right, or (a card's,
## -PI / 4) to the top left, out of the card, away from its text.
static func attack(ci: CanvasItem, c: Vector2, value: int, r: float, col := Color.WHITE, aim := PI / 4.0) -> void:
	var d := Vector2(sin(aim), -cos(aim))
	var sword := Sprites.get_tex("sword")
	if sword and Sprites.get_tex("attack_gem"):
		var len := r * 3.1  # the hilt shows on one side of the gem, the blade on the other
		Sprites.draw(ci, "sword", c - d * r * 0.05, len * sword.get_width() / float(sword.get_height()), aim)
		Sprites.draw(ci, "attack_gem", c, r * SPRITE_W.attack_gem)
		_number(ci, c, value, r * 1.25, col)
		return
	var n := Vector2(-d.y, d.x)
	var dark := Color("3a2a05")
	var w := r * 0.32
	var tip := c + d * r * 1.75
	var base := c - d * r * 0.9
	var blade := PackedVector2Array([base + n * w, tip - d * w * 1.6 + n * w, tip, tip - d * w * 1.6 - n * w, base - n * w])
	_shape(ci, blade, ATTACK.lightened(0.15), dark, maxf(1.5, r * 0.12))
	ci.draw_line(base, tip - d * w * 1.8, Color(1, 1, 1, 0.45), maxf(1.0, r * 0.08), true)
	var guard := c - d * r * 1.0
	_shape(ci, PackedVector2Array([guard + n * r * 0.75 + d * w * 0.5, guard + n * r * 0.75 - d * w * 0.5, guard - n * r * 0.75 - d * w * 0.5, guard - n * r * 0.75 + d * w * 0.5]), ATTACK.darkened(0.15), dark, maxf(1.5, r * 0.12))
	var grip_end := c - d * r * 1.4
	ci.draw_line(guard, grip_end, dark, w * 1.5, true)
	ci.draw_line(guard, grip_end, Color("8a5a1a"), w * 0.9, true)
	ci.draw_circle(grip_end, w * 0.75, ATTACK.darkened(0.1))
	ci.draw_circle(c, r + maxf(1.5, r * 0.14), dark)
	ci.draw_circle(c, r, ATTACK)
	ci.draw_circle(c + Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color(1, 1, 1, 0.18))
	_number(ci, c, value, r * 1.25, col)


static func health(ci: CanvasItem, c: Vector2, value: int, r: float, col := Color.WHITE) -> void:
	# a darker drop makes red damage numbers stand out
	if Sprites.draw(ci, "health", c, r * SPRITE_W.health, 0.0, Color(0.55, 0.5, 0.5) if col == DAMAGED else Color.WHITE):
		_number(ci, c + Vector2(0, r * 0.08), value, r * 1.25, col)
		return
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		var p := Vector2(cos(a), sin(a)) * r
		if p.y < 0:  # the drop narrows to a point at the top
			p.x *= 1.0 + p.y / r * 0.45
			p.y *= 1.25
		pts.append(c + p + Vector2(0, r * 0.1))
	_shape(ci, pts, HEALTH.darkened(0.5) if col == DAMAGED else HEALTH, Color("3d0508"), maxf(1.5, r * 0.14))  # a darker drop makes red damage numbers stand out
	_number(ci, c + Vector2(0, r * 0.08), value, r * 1.25, col)


## Armor (kind "armor") or a weapon's durability (kind "durability").
static func shield(ci: CanvasItem, c: Vector2, value: int, r: float, col := Color.WHITE, kind := "armor") -> void:
	if Sprites.draw(ci, kind, c, r * SPRITE_W[kind]):
		_number(ci, c, value, r * 1.15, col)
		return
	var pts := PackedVector2Array([c + Vector2(-r, -r * 0.9), c + Vector2(r, -r * 0.9), c + Vector2(r * 0.9, r * 0.2), c + Vector2(0, r * 1.05), c + Vector2(-r * 0.9, r * 0.2)])
	_shape(ci, pts, ARMOR, Color("2b3036"), maxf(1.5, r * 0.14))
	_number(ci, c, value, r * 1.15, col)


static func rarity(ci: CanvasItem, c: Vector2, rar: String, r: float) -> void:
	var col: Color = {"COMMON": Color("f8f9fa"), "RARE": Color("339af0"), "EPIC": Color("ae3ec9"), "LEGENDARY": Color("fd7e14")}.get(rar, Color.TRANSPARENT)
	if rar != "" and (Palette.UI.rarities.has(rar) or (CardDb.pack() and CardDb.pack().id() != Packs.CLASSIC)):  # Classic keeps its gem colours
		col = Palette.of_rarity(rar, Color.TRANSPARENT)
	if col.a == 0.0:
		return
	# a round polished gem: a shadow under it, a dark rim, the colour darker at the bottom, a highlight
	ci.draw_circle(c + Vector2(0, r * 0.25), r * 1.15, Color(0, 0, 0, 0.45))
	ci.draw_circle(c, r * 1.1, Color("2a2118"))
	ci.draw_circle(c, r * 0.9, col.darkened(0.35))
	ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.72, col)
	ci.draw_circle(c + Vector2(-r * 0.25, -r * 0.32), r * 0.3, Color(1, 1, 1, 0.75))


## Preloaded: a texture first loaded while drawing shows white in the web build.
const DRAGON_CREST := preload("res://ui/dragon_crest.png")


## The gold dragon crest (generated with Codex, background cut out) sitting ON a
## line: base is the middle of its bottom edge, so it rises above a portrait or
## a card edge instead of covering it.
static func crest(ci: CanvasItem, base: Vector2, w: float) -> void:
	var h := w * DRAGON_CREST.get_height() / float(DRAGON_CREST.get_width())
	ci.draw_texture_rect(DRAGON_CREST, Rect2(base - Vector2(w / 2.0, h * 0.9), Vector2(w, h)), false, Color(1, 1, 1, 0.95))


## The dragon crest bent around an oval portrait: the frieze is laid along the
## oval's upper edge, its lower edge on the frame and its body outside, from
## t0 to t1 (radians on the ellipse; PI is the left, 1.5 PI the top).
static func crest_around(ci: CanvasItem, oval: Rect2, thick: float, t0 := PI - 0.3, t1 := TAU + 0.3) -> void:
	var c := oval.get_center()
	var r := oval.size / 2.0
	var n := 40
	for i in n:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for k in [[i, 1.0], [i + 1, 1.0], [i + 1, 0.0], [i, 0.0]]:  # inner, inner, outer, outer
			var u: float = float(k[0]) / n
			var t := lerpf(t0, t1, u)
			var d := Vector2(cos(t), sin(t))
			var inner := c + d * r * 0.97
			pts.append(inner if k[1] == 1.0 else inner + d * thick)
			uvs.append(Vector2(u, k[1]))
		ci.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, 0.95)]), uvs, DRAGON_CREST)


static func ring(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, col, w, true)


# --- the tactile card (0.78.1): paper, cloth, a bevelled moulding, an unrolled ribbon -------------------------------

const LIGHT := Vector2(-0.6, -0.8)  # towards the lamp: the upper left
static var _paper: Texture2D
static var _cloth: Texture2D


## The text box's paper: a faint mottled grain, made once (seamless noise), rounded like the box. Draw it over the
## box with a low alpha.
static func paper() -> Texture2D:
	if _paper == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.09
		n.fractal_octaves = 4
		var fine := FastNoiseLite.new()
		fine.seed = 11
		fine.frequency = 0.5
		_paper = _grain(Vector2i(153, 90), 9.0, func(x: int, y: int) -> float:
			return 0.65 * n.get_noise_2d(x, y) + 0.35 * fine.get_noise_2d(x, y))
	return _paper


## The card's cloth: a faint weave (threads over and under, 3 card px apart) with a little noise, made once, rounded
## like the card. Draw it over the card's body with a low alpha.
static func cloth() -> Texture2D:
	if _cloth == null:
		var n := FastNoiseLite.new()
		n.seed = 3
		n.frequency = 0.12
		_cloth = _grain(Vector2i(CardView.SIZE), 12.0, func(x: int, y: int) -> float:
			var over := (int(x / 3.0) + int(y / 3.0)) % 2 == 0  # which thread lies on top here
			var thread := absf(sin((y if over else x) * PI / 3.0))  # its round section: lit in the middle
			return 0.7 * (thread - 0.6) + 0.3 * n.get_noise_2d(x, y))
	return _cloth


## A texture of size from v(x, y) (about -1..1): white where above 0, black below, its alpha how far; rounded corners
## of `radius` px (none outside them).
static func _grain(size: Vector2i, radius: float, v: Callable) -> Texture2D:
	var data := PackedByteArray()
	data.resize(size.x * size.y * 2)
	var inner := Rect2(Vector2.ONE * radius, Vector2(size) - Vector2.ONE * radius * 2.0)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x + 0.5, y + 0.5)
			var edge := clampf(radius + 0.5 - p.distance_to(p.clamp(inner.position, inner.end)), 0.0, 1.0)
			var a: float = v.call(x, y)
			data[(y * size.x + x) * 2] = 255 if a > 0.0 else 0
			data[(y * size.x + x) * 2 + 1] = int(clampf(absf(a) * 1.6, 0.0, 1.0) * edge * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_LA8, data))


## A fine moulding along a closed outline (around c): lit where it faces the lamp, shaded where it faces away; a
## dark hairline inside it where the picture sinks.
static func moulding(ci: CanvasItem, pts: PackedVector2Array, c: Vector2, base: Color, w: float) -> void:
	var key := [pts.size(), pts[0] - c, base]  # (the same shape and size: the same colours; kept)
	if not _lit_cols.has(key):
		var cols := PackedColorArray()
		for p in pts:
			var t := (p - c).normalized().dot(LIGHT.normalized())
			cols.append(base.lightened(0.45 * t) if t > 0.0 else base.darkened(-0.5 * t))
		cols.append(cols[0])
		_lit_cols[key] = cols
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline_colors(closed, _lit_cols[key], w, true)


static var _lit_cols := {}
static var _bevels := {}


## A raised edge round a rounded rect: a light line on its upper and left sides, a dark one on its lower and right
## (sunk: the other way round, a step down into it).
static func bevel(ci: CanvasItem, r: Rect2, radius: int, w: float, light := 0.35, dark := 0.35, sunk := false) -> void:
	var key := [radius, maxi(1, roundi(w)), light, dark, sunk]
	if not _bevels.has(key):
		_bevels[key] = _bevel_boxes(radius, w, light, dark, sunk)
	for box in _bevels[key]:
		ci.draw_style_box(box, r)


static func _bevel_boxes(radius: int, w: float, light: float, dark: float, sunk: bool) -> Array:
	var lit := StyleBoxFlat.new()
	lit.draw_center = false
	lit.set_corner_radius_all(radius)
	lit.border_color = Color(0, 0, 0, dark) if sunk else Color(1, 0.97, 0.88, light)
	lit.border_width_top = maxi(1, roundi(w))
	lit.border_width_left = maxi(1, roundi(w))
	var shade := lit.duplicate() as StyleBoxFlat
	shade.border_color = Color(1, 0.97, 0.88, light) if sunk else Color(0, 0, 0, dark)
	shade.border_width_top = 0
	shade.border_width_left = 0
	shade.border_width_bottom = maxi(1, roundi(w))
	shade.border_width_right = maxi(1, roundi(w))
	return [lit, shade]


## The name banner as an unrolled ribbon (its outline: the top edge left to right, then the bottom edge right to
## left, 3 points each): a soft shadow under it, rolled ends, lit above and shaded below, a lit upper edge. One
## triangle list (a card in an animation redraws every frame: few draw commands keep it cheap).
static func ribbon(ci: CanvasItem, band: PackedVector2Array, col: Color, k: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var quad := func(q: Array, c: Array) -> void:  # a convex quad as two triangles, a colour per corner
		for i in [0, 1, 2, 0, 2, 3]:
			pts.append(q[i])
			cols.append(c[i])
	var halves := [[band[0], band[1], band[4], band[5]], [band[1], band[2], band[3], band[4]]]  # (a minion's band bends)
	for s in [[Vector2(0, 3.5) * k, 0.12], [Vector2(0.6, 2.0) * k, 0.28]]:
		var c := Color(0, 0, 0, s[1])
		for h in halves:
			quad.call(h.map(func(p): return p + s[0]), [c, c, c, c])
	var top := col.lightened(0.14)
	var bottom := col.darkened(0.22)
	for h in halves:
		quad.call(h, [top, top, bottom, bottom])
	var roll := col.darkened(0.3)
	for end in [[band[0], band[5]], [band[2], band[3]]]:  # the rolls: little cylinders lit on their left
		var a: Vector2 = end[0] + Vector2(0, -1.2 * k)
		var b: Vector2 = end[1] + Vector2(0, 1.2 * k)
		var half := Vector2(2.4 * k, 0)
		var sh := Color(0, 0, 0, 0.25)
		var off := Vector2(0.6, 2.0) * k
		quad.call([a - half + off, a + half + off, b + half + off, b - half + off], [sh, sh, sh, sh])
		quad.call([a - half, a, b, b - half], [roll.lightened(0.3), roll, roll, roll.lightened(0.3)])
		quad.call([a, a + half, b + half, b], [roll, roll.darkened(0.45), roll.darkened(0.45), roll])
	var lit := Color(1, 0.97, 0.85, 0.32)
	var low := Color(0, 0, 0, 0.25)
	var w := Vector2(0, 0.9 * k)
	for i in 2:  # the lit upper edge and the shaded lower one, as thin strips
		quad.call([band[i] + w * 0.5, band[i + 1] + w * 0.5, band[i + 1] + w * 1.5, band[i] + w * 1.5], [lit, lit, lit, lit])
		quad.call([band[5 - i] - w * 1.5, band[4 - i] - w * 1.5, band[4 - i] - w * 0.5, band[5 - i] - w * 0.5], [low, low, low, low])
	var idx := PackedInt32Array()
	for i in pts.size():
		idx.append(i)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
