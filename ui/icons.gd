class_name Icons
extends RefCounted
## The interface's icons: a crest for every class and small interface icons (the tournament's too, TournamentIcons).
## 0.80: each is a picture in engraved bronze (ui/icons/<kind>.webp, 128 px, drawn with Codex: tools/icon_workshop.py),
## shrunk to the screen's real pixels. A kind without a picture is drawn from shapes: plain data like Art's, in unit
## coordinates inside a square.

const CLASSES := ["DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR", "NEUTRAL"]
const GOLD := Color("f2c94c")
const DARK := Color("1b140f")
const PICTURES := "res://ui/icons"
## Kinds shown by another kind's picture (the tournament's own names for the same thing).
const SAME := {"elimination": "bracket", "scheveningen": "teams", "no_bans": "decks", "cancel": "bans", "clock": "reschedule"}


## A kind's picture (imported as an Image: resized on the CPU, the web included), or null: none for it.
static func picture(kind: String) -> Image:
	var path := "%s/%s.webp" % [PICTURES, SAME.get(kind, kind)]
	return load(path) if ResourceLoader.exists(path) else null


static func shapes(kind: String, rect: Rect2) -> Array:
	var side := minf(rect.size.x, rect.size.y)
	var sq := Rect2(rect.position + (rect.size - Vector2(side, side)) / 2.0, Vector2(side, side))
	var p := _Pen.new(sq)
	if kind in CLASSES:
		p.circle(0.5, 0.5, 0.48, GOLD.darkened(0.25))
		p.circle(0.5, 0.5, 0.43, Palette.of_class(kind).darkened(0.15))
	if p.has_method("i_" + kind.to_lower()):
		p.call("i_" + kind.to_lower())
	else:  # a kind not drawn yet: a plain placeholder
		p.circle(0.5, 0.5, 0.36, GOLD)
		p.circle(0.5, 0.5, 0.26, DARK)
	return p.out


## An icon button: the icon alone, with a translated tooltip and accessible name, so it says the same in every
## language and keeps its width. `tip` is the English text (data/i18n).
static func button(kind: String, tip: String, size := 40) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.tooltip_text = TranslationServer.translate(tip)
	b.accessibility_name = b.tooltip_text
	attach(b, kind, size * 0.7).name = "Icon"
	return b


## A tab or a game mode to choose (casual, ranked, standard, wild, arena …) as an icon: an icon button (button) that
## stays pressed; the chosen one in the gold outline (select). The same size in every language.
static func tab(kind: String, tip: String, on: bool, size := 48) -> Button:
	var b := button(kind, tip, size)
	b.toggle_mode = true
	b.pressed.connect(Sound.play.bind("click"))
	select(b, on)
	return b


## Shows a tab chosen (pressed, in the gold outline, raised and lit) or not (dimmed).
static func select(b: Button, on: bool) -> void:
	b.set_pressed_no_signal(on)
	b.modulate = Color.WHITE if on else Color(0.72, 0.68, 0.64)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		if on:
			var box := Palette.box(Color("4a3110"), 8, Palette.SELECTED, 3)
			box.set_content_margin_all(4)
			b.add_theme_stylebox_override(st, box)
		else:
			b.remove_theme_stylebox_override(st)
	if on:
		Tactile.dress(b)  # (raised, lit; the tactile look)


static var _textures := {}  # "<kind>|<size>|<theme gold>|<pack>" (or a caller's own key) -> ImageTexture
static var _makers := {}  # the same key -> [its size, a Callable drawing its Image at a pixel size]
static var _scale := 0.0  # the pixels a unit of the base screen covers, the textures are drawn for (0: not read yet)
static var _resizes := 0  # the window's size changes (the last one redraws)


## An icon as a size x size texture (tabs, menus' items, Button.icon): the shapes rasterized in code,
## a class crest's emblem, or "set:<set key>" (CardText.set_key): the active pack's mark of that set.
static func texture(kind: String, size: int) -> Texture2D:
	var key := "%s|%d|%s|%s" % [kind, size, Palette.ui(GOLD).to_html(), CardDb.pack().path if CardDb.pack() else ""]
	return sharp(key, size, func(px: int) -> Image: return _image(kind, px))


## A texture of size x size base units drawn by draw(pixels) at the screen's real pixel size (0.79): its size stays the
## asked one, its pixels are size x pixel_scale(), so the window's stretch (Retina, a 4K window, the web's
## devicePixelRatio) shows it sharp. Kept by key; a new scale redraws it in place.
static func sharp(key: String, size: int, draw: Callable) -> Texture2D:
	if not _textures.has(key):
		var tex := ImageTexture.create_from_image(draw.call(ceili(size * pixel_scale())))
		tex.set_size_override(Vector2i(size, size))
		tex.set_meta("pixels", ceili(size * pixel_scale()))  # (its width in pixels: tests; headless keeps no redraw)
		_textures[key] = tex
		_makers[key] = [size, draw]
	return _textures[key]


## The pixels one unit of the 1280x720 base screen covers now (scale_of the root window), following the window.
static func pixel_scale() -> float:
	if _scale == 0.0:
		var root := (Engine.get_main_loop() as SceneTree).root
		root.size_changed.connect(func() -> void:  # once the window stops changing (a redraw at 4x: ~30 ms an icon)
			_resizes += 1
			var mine := _resizes
			root.get_tree().create_timer(0.25).timeout.connect(func() -> void:
				if mine == _resizes:
					set_pixel_scale(scale_of(root.get_stretch_transform()))))
		_scale = scale_of(root.get_stretch_transform())
	return _scale


## A window's stretch as the icons' scale: rounded up to a quarter (fewer redraws while a window is dragged bigger),
## 1 to 4.
static func scale_of(stretch: Transform2D) -> float:
	return clampf(ceilf(stretch.get_scale().x * 4.0 - 0.01) / 4.0, 1.0, 4.0)


## Draws every texture handed out again at a new scale, in place (the same Texture2D objects).
static func set_pixel_scale(s: float) -> void:
	pixel_scale()  # (connected to the window once)
	s = scale_of(Transform2D.IDENTITY.scaled(Vector2(s, s)))
	if s == _scale:
		return
	_scale = s
	for key in _textures:
		var m: Array = _makers[key]
		var tex: ImageTexture = _textures[key]
		tex.set_image(m[1].call(ceili(m[0] * s)))
		tex.set_size_override(Vector2i(m[0], m[0]))
		tex.set_meta("pixels", ceili(m[0] * s))


static func _image(kind: String, size: int) -> Image:
	var art := picture(kind) if not kind.begins_with("set:") else null
	if art:
		return _fit(art.duplicate(), size)
	var pic: Texture2D = Packs.set_mark(kind.substr(4)) if kind.begins_with("set:") else null
	if kind in CLASSES:
		pic = Sprites.get_tex("class_" + kind)
	if not pic:
		return _raster(kind, size)
	var sq := _fit(pic.get_image(), size)
	return relief(sq) if kind in CLASSES else sq  # (a class crest raised too; a set's mark as it is)


## A picture shrunk (Lanczos: sharp, no shimmer) into the middle of a size x size square, its shape kept.
static func _fit(img: Image, size: int) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var k := float(size) / maxi(img.get_width(), img.get_height())
	img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var sq := Image.create(size, size, false, Image.FORMAT_RGBA8)
	sq.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (Vector2i(size, size) - img.get_size()) / 2)
	return sq


## A kind without a picture: its shapes raised under the lamp (relief), a little smaller than its square to leave room
## for its shadow; the rank stars are drawn in relief already.
static func _raster(kind: String, size: int) -> Image:
	var n := size * 4
	if kind.begins_with("star_"):
		return fill(shapes(kind, Rect2(0, 0, n, n)), size)
	return relief(fill(shapes(kind, Rect2(n * 0.03, n * 0.02, n * 0.92, n * 0.92)), size))


## Fills shapes (of a square size * 4 wide) on that bigger image and shrinks it: smooth edges without a viewport
## (works headless too).
static func fill(list: Array, size: int) -> Image:
	var n := size * 4
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for s in list:
		match s[0]:
			"circle":
				var pts := PackedVector2Array()
				for i in 48:
					pts.append(s[1] + Vector2.from_angle(TAU * i / 48.0) * s[2])
				_fill(img, pts, Palette.ui(s[3]))
			"poly":
				_fill(img, s[1], Palette.ui(s[2]))
			"line":
				var d: Vector2 = (s[2] - s[1]).normalized().orthogonal() * s[4] / 2.0
				_fill(img, PackedVector2Array([s[1] + d, s[2] + d, s[2] - d, s[1] - d]), Palette.ui(s[3]))
	img.fix_alpha_edges()  # the colour under the transparent edge, so shrinking leaves no dark fringe
	img.shrink_x2()
	img.shrink_x2()
	return img


## The tactile look of an icon (0.78.1): its silhouette raised under the lamp (Tactile.LIGHT, up and a little left).
## Near its edges each part slopes: lit where it faces the lamp, shaded where it faces away; a gentle sheen from the
## lamp's side over the whole; a soft shadow down and to the right under it. The shapes and colours stay.
static func relief(img: Image) -> Image:
	var s := img.get_width()
	var src := img.get_data()
	var a := PackedFloat32Array()
	a.resize(s * s)
	for i in s * s:
		a[i] = src[i * 4 + 3] / 255.0
	var r := maxi(1, roundi(s * 0.045))
	var h := _blur(a, s, r)  # the height: highest inside, sloping down at the edges
	var sh := _blur(a, s, maxi(1, roundi(s * 0.04)))
	var off := Vector2i(maxi(1, roundi(s * 0.025)), maxi(1, roundi(s * 0.045)))
	var light: Vector2 = Tactile.LIGHT
	var out := PackedByteArray()
	out.resize(s * s * 4)
	for y in s:
		for x in s:
			var i := y * s + x
			var sx := x - off.x
			var sy := y - off.y
			var shadow := sh[sy * s + sx] * 0.5 if sx >= 0 and sy >= 0 else 0.0
			var ca := a[i]
			var rgb := Color(src[i * 4] / 255.0, src[i * 4 + 1] / 255.0, src[i * 4 + 2] / 255.0)
			if ca > 0.0:
				var gx := (h[i + 1 if x < s - 1 else i] - h[i - 1 if x > 0 else i]) * 0.5
				var gy := (h[i + s if y < s - 1 else i] - h[i - s if y > 0 else i]) * 0.5
				var slope := -(gx * light.x + gy * light.y) * r * 2.4  # > 0: facing the lamp
				var sheen := ((x + 0.5) / s - 0.5) * light.x + ((y + 0.5) / s - 0.5) * light.y  # > 0: the lamp's side
				var k := clampf(slope * 0.6 + sheen * 0.3, -0.45, 0.55)
				rgb = rgb.lightened(k) if k > 0.0 else rgb.darkened(-k)
			var oa := ca + shadow * (1.0 - ca)  # the icon over its (black) shadow
			if oa > 0.0:
				out[i * 4] = roundi(rgb.r * ca / oa * 255.0)
				out[i * 4 + 1] = roundi(rgb.g * ca / oa * 255.0)
				out[i * 4 + 2] = roundi(rgb.b * ca / oa * 255.0)
				out[i * 4 + 3] = roundi(oa * 255.0)
	return Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, out)


## A box blur of radius r over an s x s field, twice (close to a Gaussian one).
static func _blur(a: PackedFloat32Array, s: int, r: int) -> PackedFloat32Array:
	var cur := a
	for _pass in 2:
		for vertical in [false, true]:
			var nxt := PackedFloat32Array()
			nxt.resize(s * s)
			var step := s if vertical else 1
			for line in s:
				var base := line if vertical else line * s
				var acc := 0.0
				for k in range(-r, r + 1):
					acc += cur[base + clampi(k, 0, s - 1) * step]
				for j in s:
					nxt[base + j * step] = acc / (2 * r + 1)
					acc += cur[base + clampi(j + r + 1, 0, s - 1) * step] - cur[base + clampi(j - r, 0, s - 1) * step]
			cur = nxt
	return cur


## A polygon (even-odd) filled row by row, over what is there.
static func _fill(img: Image, pts: PackedVector2Array, col: Color) -> void:
	var see_through: Image = null  # a colour not quite opaque is laid over what is there (a shadow, a glow)
	if col.a < 1.0:
		see_through = Image.create(img.get_width(), 1, false, Image.FORMAT_RGBA8)
		see_through.fill(col)
	var top := INF
	var bottom := -INF
	for v in pts:
		top = minf(top, v.y)
		bottom = maxf(bottom, v.y)
	for y in range(maxi(0, floori(top)), mini(img.get_height(), ceili(bottom) + 1)):
		var yc := y + 0.5
		var xs := []
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= yc) != (b.y <= yc):
				xs.append(a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for i in range(0, xs.size() - 1, 2):
			var x0 := clampi(roundi(xs[i]), 0, img.get_width())
			var x1 := clampi(roundi(xs[i + 1]), 0, img.get_width())
			if x1 > x0 and see_through:
				img.blend_rect(see_through, Rect2i(0, 0, x1 - x0, 1), Vector2i(x0, y))
			elif x1 > x0:
				img.fill_rect(Rect2i(x0, y, x1 - x0, 1), col)


## Paints an icon in the middle of rect: its texture (raised, smooth at every size), or a pack's own class's champion.
static func paint(ci: CanvasItem, kind: String, rect: Rect2) -> void:
	if kind in CLASSES or kind.begins_with("set:") or Decks.hero(kind) == "":
		var side := minf(rect.size.x, rect.size.y)
		var at := maxi(8, ceili(side)) if side <= 32 else 8 * ceili(side / 8.0)  # (a growing star: a texture per 8 px)
		ci.draw_texture_rect(texture(kind, at), Rect2(rect.get_center() - Vector2(side, side) / 2.0, Vector2(side, side)), false)
		return
	var side := minf(rect.size.x, rect.size.y)  # a pack's own class: its champion in a gold ring
	var c := rect.get_center()
	ci.draw_circle(c, side * 0.48, GOLD.darkened(0.25))
	ci.draw_circle(c, side * 0.44, Palette.of_class(kind).darkened(0.15))
	Art.paint_in(ci, Rect2(c - Vector2(side, side) * 0.41, Vector2(side, side) * 0.82), Decks.hero(kind), "circle")


## Puts an icon on a button: alone (centred) or to the left of the text.
static func attach(b: Button, kind: String, side := 30.0) -> IconView:
	var v := IconView.new()
	v.kind = kind
	v.size = Vector2(side, side)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	b.resized.connect(v.follow)
	b.minimum_size_changed.connect(v.follow)  # (a text set later)
	b.draw.connect(v.follow)  # (a text set later that leaves the size as it was)
	b.tree_entered.connect(v.follow, CONNECT_DEFERRED)  # (a size taken outside the tree sends no `resized`)
	v.follow()
	return v


class _Pen:
	var sq: Rect2
	var out := []

	func _init(p_sq: Rect2) -> void:
		sq = p_sq

	func at(x: float, y: float) -> Vector2:
		return sq.position + Vector2(x, y) * sq.size.x

	func poly(pts: Array, col: Color) -> void:
		var a := PackedVector2Array()
		for i in range(0, pts.size(), 2):
			a.append(at(pts[i], pts[i + 1]))
		out.append(["poly", a, col])

	func circle(x: float, y: float, r: float, col: Color) -> void:
		out.append(["circle", at(x, y), r * sq.size.x, col])

	func line(x0: float, y0: float, x1: float, y1: float, col: Color, w := 0.06) -> void:
		out.append(["line", at(x0, y0), at(x1, y1), col, maxf(1.0, w * sq.size.x)])

	# --- class crests (gold symbols) ---------------------------------------------

	func i_druid() -> void:  # a paw with a leaf
		circle(0.5, 0.6, 0.13, Icons.GOLD)
		for p in [[0.3, 0.42], [0.42, 0.32], [0.58, 0.32], [0.7, 0.42]]:
			circle(p[0], p[1], 0.06, Icons.GOLD)
		poly([0.5, 0.86, 0.6, 0.76, 0.5, 0.72, 0.4, 0.76], Color("8ce99a"))

	func i_hunter() -> void:  # a bow and an arrow
		for i in 8:
			var a0 := lerpf(-1.2, 1.2, i / 8.0)
			var a1 := lerpf(-1.2, 1.2, (i + 1) / 8.0)
			line(0.36 + cos(a0) * 0.3, 0.5 + sin(a0) * 0.3, 0.36 + cos(a1) * 0.3, 0.5 + sin(a1) * 0.3, Icons.GOLD, 0.07)
		line(0.36 + cos(-1.2) * 0.3, 0.5 + sin(-1.2) * 0.3, 0.36 + cos(1.2) * 0.3, 0.5 + sin(1.2) * 0.3, Color("f8f9fa"), 0.025)
		line(0.22, 0.5, 0.8, 0.5, Icons.GOLD, 0.045)
		poly([0.86, 0.5, 0.76, 0.43, 0.76, 0.57], Icons.GOLD)

	func i_mage() -> void:  # an arcane eye
		poly([0.14, 0.5, 0.32, 0.34, 0.5, 0.28, 0.68, 0.34, 0.86, 0.5, 0.68, 0.66, 0.5, 0.72, 0.32, 0.66], Icons.GOLD)
		circle(0.5, 0.5, 0.15, Color("e5dbff"))
		circle(0.5, 0.5, 0.08, Icons.DARK)
		poly([0.5, 0.12, 0.54, 0.24, 0.46, 0.24], Icons.GOLD)
		poly([0.5, 0.88, 0.54, 0.76, 0.46, 0.76], Icons.GOLD)

	func i_paladin() -> void:  # a hammer over the sun
		for i in 8:
			var a := TAU * i / 8.0
			line(0.5 + cos(a) * 0.2, 0.5 + sin(a) * 0.2, 0.5 + cos(a) * 0.36, 0.5 + sin(a) * 0.36, Color("fff3bf"), 0.04)
		line(0.5, 0.36, 0.5, 0.84, Icons.GOLD, 0.08)
		poly([0.3, 0.2, 0.7, 0.2, 0.7, 0.4, 0.3, 0.4], Icons.GOLD)

	func i_priest() -> void:  # a winged halo
		for sx in [-1, 1]:
			poly([0.5 + sx * 0.08, 0.5, 0.5 + sx * 0.4, 0.3, 0.5 + sx * 0.36, 0.46, 0.5 + sx * 0.42, 0.52, 0.5 + sx * 0.3, 0.6, 0.5 + sx * 0.32, 0.68, 0.5 + sx * 0.1, 0.62], Icons.GOLD)
		for i in 16:
			var a0 := TAU * i / 16.0
			var a1 := TAU * (i + 1) / 16.0
			line(0.5 + cos(a0) * 0.12, 0.42 + sin(a0) * 0.12, 0.5 + cos(a1) * 0.12, 0.42 + sin(a1) * 0.12, Color("fff3bf"), 0.05)

	func i_rogue() -> void:  # crossed daggers
		for sx in [-1, 1]:
			line(0.5 - sx * 0.24, 0.78, 0.5 + sx * 0.22, 0.22, Icons.GOLD, 0.08)
			line(0.5 - sx * 0.3, 0.66, 0.5 - sx * 0.12, 0.74, Icons.GOLD, 0.06)
		circle(0.5, 0.5, 0.06, Icons.DARK)

	func i_shaman() -> void:  # a lightning bolt in a ring of elements
		for i in 4:
			var a := TAU * i / 4.0 + PI / 4
			circle(0.5 + cos(a) * 0.3, 0.5 + sin(a) * 0.3, 0.06, [Color("ff6b6b"), Color("74c0fc"), Color("8ce99a"), Color("f8f9fa")][i])
		poly([0.56, 0.16, 0.34, 0.54, 0.48, 0.54, 0.42, 0.84, 0.66, 0.44, 0.52, 0.44], Icons.GOLD)

	func i_warlock() -> void:  # a horned skull
		for sx in [-1, 1]:
			poly([0.5 + sx * 0.14, 0.34, 0.5 + sx * 0.34, 0.16, 0.5 + sx * 0.26, 0.4], Icons.GOLD)
		circle(0.5, 0.48, 0.2, Icons.GOLD)
		poly([0.38, 0.6, 0.62, 0.6, 0.58, 0.76, 0.42, 0.76], Icons.GOLD)
		circle(0.43, 0.48, 0.05, Color("82c91e"))
		circle(0.57, 0.48, 0.05, Color("82c91e"))

	func i_warrior() -> void:  # crossed axes over a shield
		poly([0.32, 0.3, 0.68, 0.3, 0.66, 0.58, 0.5, 0.78, 0.34, 0.58], Icons.DARK)
		for sx in [-1, 1]:
			line(0.5 - sx * 0.26, 0.8, 0.5 + sx * 0.2, 0.2, Icons.GOLD, 0.06)
			poly([0.5 + sx * 0.2, 0.2, 0.5 + sx * 0.36, 0.14, 0.5 + sx * 0.32, 0.36, 0.5 + sx * 0.14, 0.3], Icons.GOLD)

	func i_neutral() -> void:  # a gem
		poly([0.5, 0.2, 0.74, 0.42, 0.5, 0.8, 0.26, 0.42], Icons.GOLD)
		poly([0.5, 0.28, 0.64, 0.42, 0.5, 0.68, 0.36, 0.42], Color("fff3bf"))

	# --- interface icons ------------------------------------------------------------

	func i_gear() -> void:
		for i in 8:
			var a := TAU * i / 8.0
			var d := Vector2(cos(a), sin(a))
			var n := Vector2(-d.y, d.x) * 0.08
			var p0 := Vector2(0.5, 0.5) + d * 0.28
			var p1 := Vector2(0.5, 0.5) + d * 0.44
			poly([p0.x - n.x, p0.y - n.y, p1.x - n.x, p1.y - n.y, p1.x + n.x, p1.y + n.y, p0.x + n.x, p0.y + n.y], Icons.GOLD)
		circle(0.5, 0.5, 0.3, Icons.GOLD)
		circle(0.5, 0.5, 0.13, Icons.DARK)

	func i_cards() -> void:  # three fanned cards (the deck tracker)
		for a in [-0.42, 0.0, 0.42]:
			var pts := []
			for c in [[-0.17, -0.5], [0.17, -0.5], [0.17, 0.0], [-0.17, 0.0]]:  # around the bottom middle
				var v := Vector2(c[0], c[1]).rotated(a) * 1.25
				pts.append_array([0.5 + v.x, 0.86 + v.y])
			poly(pts, Icons.GOLD)
			var inner := []
			for c in [[-0.12, -0.45], [0.12, -0.45], [0.12, -0.05], [-0.12, -0.05]]:
				var v := Vector2(c[0], c[1]).rotated(a) * 1.25
				inner.append_array([0.5 + v.x, 0.86 + v.y])
			poly(inner, Color("6b3a1a"))

	## Half an ellipse (the shoulders of a bust) as polygon points.
	func _shoulders(cx: float, top: float, rx: float, ry: float) -> Array:
		var pts := []
		for i in 13:
			var a := PI + PI * i / 12.0
			pts.append_array([cx + cos(a) * rx, top + ry + sin(a) * ry])
		return pts

	func i_friends() -> void:  # two busts, one behind the other
		poly(_shoulders(0.66, 0.5, 0.22, 0.3), Icons.GOLD.darkened(0.35))
		circle(0.66, 0.36, 0.13, Icons.GOLD.darkened(0.35))
		poly(_shoulders(0.4, 0.56, 0.26, 0.34), Icons.GOLD)
		circle(0.4, 0.4, 0.15, Icons.GOLD)

	func i_chat() -> void:  # a speech bubble with three dots
		var pts := []
		for i in 24:
			var a := TAU * i / 24.0
			pts.append_array([0.5 + cos(a) * 0.42, 0.44 + sin(a) * 0.3])
		poly(pts, Icons.GOLD)
		poly([0.24, 0.62, 0.4, 0.7, 0.16, 0.88], Icons.GOLD)
		for x in [0.33, 0.5, 0.67]:
			circle(x, 0.44, 0.06, Icons.DARK)

	func i_report() -> void:  # a speech bubble with an exclamation mark (report a problem)
		var pts := []
		for i in 24:
			var a := TAU * i / 24.0
			pts.append_array([0.5 + cos(a) * 0.4, 0.44 + sin(a) * 0.34])
		poly(pts, Icons.GOLD)
		poly([0.62, 0.7, 0.78, 0.9, 0.46, 0.76], Icons.GOLD)
		line(0.5, 0.24, 0.5, 0.5, Icons.DARK, 0.1)
		circle(0.5, 0.62, 0.055, Icons.DARK)

	func i_swords() -> void:  # crossed swords (a friendly duel)
		for s in [1.0, -1.0]:
			var a := Vector2(0.5 - 0.34 * s, 0.16)
			var b := Vector2(0.5 + 0.3 * s, 0.8)
			line(a.x, a.y, b.x, b.y, Icons.GOLD, 0.09)
			var g := a.lerp(b, 0.78)
			var n := Vector2(b.y - a.y, -(b.x - a.x)).normalized() * 0.13
			line(g.x - n.x, g.y - n.y, g.x + n.x, g.y + n.y, Icons.GOLD, 0.08)

	func i_more() -> void:  # three dots
		for x in [0.22, 0.5, 0.78]:
			circle(x, 0.5, 0.09, Icons.GOLD)

	func i_check() -> void:  # a tick (accept)
		line(0.2, 0.52, 0.42, 0.74, Color("7be36f"), 0.13)
		line(0.42, 0.74, 0.8, 0.26, Color("7be36f"), 0.13)

	func i_eye() -> void:  # an open eye (watch a game)
		var pts := []
		for i in 13:  # the upper lid, then the lower one
			var t := i / 12.0
			pts.append_array([0.06 + 0.88 * t, 0.5 - sin(PI * t) * 0.3])
		for i in range(11, 0, -1):
			var t := i / 12.0
			pts.append_array([0.06 + 0.88 * t, 0.5 + sin(PI * t) * 0.3])
		poly(pts, Icons.GOLD)
		circle(0.5, 0.5, 0.2, Icons.DARK)
		circle(0.5, 0.5, 0.1, Icons.GOLD)
		circle(0.45, 0.45, 0.04, Icons.DARK)

	func i_cross() -> void:  # a cross (decline, unblock)
		line(0.25, 0.25, 0.75, 0.75, Color("ff7a5c"), 0.12)
		line(0.75, 0.25, 0.25, 0.75, Color("ff7a5c"), 0.12)

	# --- replay controls (and its list) --------------------------------------------

	func _tri(x0: float, x1: float, h := 0.32) -> void:  # a triangle pointing from x0 to x1
		poly([x0, 0.5 - h, x1, 0.5, x0, 0.5 + h], Icons.GOLD)

	func _bar(x: float) -> void:
		poly([x - 0.045, 0.2, x + 0.045, 0.2, x + 0.045, 0.8, x - 0.045, 0.8], Icons.GOLD)

	func i_play() -> void:
		_tri(0.3, 0.8, 0.34)

	func i_pause() -> void:
		for x in [0.36, 0.64]:
			poly([x - 0.08, 0.2, x + 0.08, 0.2, x + 0.08, 0.8, x - 0.08, 0.8], Icons.GOLD)

	func i_step_back() -> void:  # one action back
		_bar(0.28)
		_tri(0.76, 0.34)

	func i_step_fwd() -> void:
		_tri(0.24, 0.66)
		_bar(0.72)

	func i_turn_back() -> void:  # a turn back: two triangles
		_tri(0.52, 0.14, 0.27)
		_tri(0.88, 0.5, 0.27)

	func i_turn_fwd() -> void:
		_tri(0.12, 0.5, 0.27)
		_tri(0.48, 0.86, 0.27)

	func i_to_start() -> void:
		_bar(0.18)
		_tri(0.56, 0.24, 0.27)
		_tri(0.86, 0.54, 0.27)

	func i_to_end() -> void:
		_tri(0.14, 0.46, 0.27)
		_tri(0.44, 0.76, 0.27)
		_bar(0.82)

	func i_export() -> void:  # an arrow up out of a tray
		line(0.5, 0.64, 0.5, 0.16, Icons.GOLD, 0.1)
		poly([0.28, 0.36, 0.5, 0.12, 0.72, 0.36], Icons.GOLD)
		line(0.16, 0.58, 0.16, 0.84, Icons.GOLD, 0.08)
		line(0.16, 0.84, 0.84, 0.84, Icons.GOLD, 0.08)
		line(0.84, 0.84, 0.84, 0.58, Icons.GOLD, 0.08)

	func i_import() -> void:  # an arrow down into a tray
		line(0.5, 0.12, 0.5, 0.58, Icons.GOLD, 0.1)
		poly([0.28, 0.42, 0.5, 0.68, 0.72, 0.42], Icons.GOLD)
		line(0.16, 0.58, 0.16, 0.84, Icons.GOLD, 0.08)
		line(0.16, 0.84, 0.84, 0.84, Icons.GOLD, 0.08)
		line(0.84, 0.84, 0.84, 0.58, Icons.GOLD, 0.08)

	func i_film() -> void:  # a film frame (a replay)
		poly([0.14, 0.22, 0.86, 0.22, 0.86, 0.78, 0.14, 0.78], Icons.GOLD)
		poly([0.26, 0.32, 0.74, 0.32, 0.74, 0.68, 0.26, 0.68], Icons.DARK)
		_tri(0.42, 0.62, 0.12)

	# --- 0.78.0's set: menus, modes, servers, filters (contract 1) -------------------------

	func rect(x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
		poly([x0, y0, x1, y0, x1, y1, x0, y1], col)

	func arc(cx: float, cy: float, r: float, w: float, a0: float, a1: float, col: Color) -> void:  # a band along a circle
		var pts := []
		for i in 25:
			var a := lerpf(a0, a1, i / 24.0)
			pts.append_array([cx + cos(a) * (r + w / 2.0), cy + sin(a) * (r + w / 2.0)])
		for i in range(24, -1, -1):
			var a := lerpf(a0, a1, i / 24.0)
			pts.append_array([cx + cos(a) * (r - w / 2.0), cy + sin(a) * (r - w / 2.0)])
		poly(pts, col)

	func star(cx: float, cy: float, ro: float, ri: float, col: Color, n := 5) -> void:
		var pts := []
		for i in n * 2:
			var a := -PI / 2.0 + i * PI / n
			pts.append_array([cx + cos(a) * (ro if i % 2 == 0 else ri), cy + sin(a) * (ro if i % 2 == 0 else ri)])
		poly(pts, col)

	func arrow(x0: float, y0: float, x1: float, y1: float, col: Color, w := 0.1, head := 0.2) -> void:
		var d := Vector2(x1 - x0, y1 - y0).normalized()
		var n := d.orthogonal() * head * 0.6
		var b := Vector2(x1, y1) - d * head
		line(x0, y0, b.x, b.y, col, w)
		poly([x1, y1, b.x + n.x, b.y + n.y, b.x - n.x, b.y - n.y], col)

	func bust(cx: float, cy: float, s: float, col: Color) -> void:  # a head over shoulders
		poly(_shoulders(cx, cy + 0.16 * s, 0.26 * s, 0.34 * s), col)
		circle(cx, cy, 0.15 * s, col)

	func badge(sign: String, col: Color) -> void:  # a small round sign at the bottom right
		circle(0.76, 0.76, 0.21, Icons.DARK)
		circle(0.76, 0.76, 0.17, col)
		match sign:
			"plus":
				line(0.76, 0.66, 0.76, 0.86, Icons.DARK, 0.06)
				line(0.66, 0.76, 0.86, 0.76, Icons.DARK, 0.06)
			"minus":
				line(0.66, 0.76, 0.86, 0.76, Icons.DARK, 0.06)
			"check":
				line(0.67, 0.77, 0.74, 0.84, Icons.DARK, 0.06)
				line(0.74, 0.84, 0.86, 0.68, Icons.DARK, 0.06)
			"play":
				poly([0.71, 0.67, 0.86, 0.76, 0.71, 0.85], Icons.DARK)

	func leaf(x: float, y: float, a: float, length: float, col: Color) -> void:
		var d := Vector2.from_angle(a) * length
		var n := d.orthogonal() * 0.3
		poly([x, y, x + d.x * 0.5 + n.x, y + d.y * 0.5 + n.y, x + d.x, y + d.y, x + d.x * 0.5 - n.x, y + d.y * 0.5 - n.y], col)

	func gem(col: Color) -> void:  # a cut gem: an outline, the body, the lit crown and a glint
		poly([0.5, 0.06, 0.92, 0.4, 0.5, 0.96, 0.08, 0.4], Icons.DARK)
		poly([0.5, 0.13, 0.84, 0.4, 0.5, 0.87, 0.16, 0.4], col.darkened(0.35))
		poly([0.5, 0.13, 0.84, 0.4, 0.5, 0.5, 0.16, 0.4], col)
		poly([0.5, 0.18, 0.62, 0.3, 0.42, 0.32], col.lightened(0.55))

	func card(x0: float, y0: float, x1: float, y1: float) -> void:  # a card face down: gold with a dark middle
		rect(x0, y0, x1, y1, Icons.GOLD)
		rect(x0 + 0.05, y0 + 0.05, x1 - 0.05, y1 - 0.05, Icons.DARK)

	func i_back() -> void:  # a U-turn arrow
		arc(0.56, 0.5, 0.22, 0.11, -PI / 2.0, PI / 2.0, Icons.GOLD)
		line(0.56, 0.28, 0.34, 0.28, Icons.GOLD, 0.11)
		poly([0.1, 0.28, 0.36, 0.1, 0.36, 0.46], Icons.GOLD)
		line(0.56, 0.72, 0.28, 0.72, Icons.GOLD, 0.11)

	func i_close() -> void:
		line(0.22, 0.22, 0.78, 0.78, Icons.GOLD, 0.13)
		line(0.78, 0.22, 0.22, 0.78, Icons.GOLD, 0.13)

	func i_next() -> void:
		line(0.34, 0.16, 0.68, 0.5, Icons.GOLD, 0.14)
		line(0.68, 0.5, 0.34, 0.84, Icons.GOLD, 0.14)
		circle(0.68, 0.5, 0.07, Icons.GOLD)

	func i_prev() -> void:
		line(0.66, 0.16, 0.32, 0.5, Icons.GOLD, 0.14)
		line(0.32, 0.5, 0.66, 0.84, Icons.GOLD, 0.14)
		circle(0.32, 0.5, 0.07, Icons.GOLD)

	func i_compare() -> void:  # two cards and a two-way arrow under them
		card(0.08, 0.1, 0.42, 0.6)
		card(0.58, 0.1, 0.92, 0.6)
		line(0.24, 0.8, 0.76, 0.8, Icons.GOLD, 0.08)
		poly([0.06, 0.8, 0.24, 0.68, 0.24, 0.92], Icons.GOLD)
		poly([0.94, 0.8, 0.76, 0.68, 0.76, 0.92], Icons.GOLD)

	func i_diff() -> void:  # a page with a plus and a minus
		rect(0.2, 0.1, 0.8, 0.9, Icons.GOLD)
		line(0.5, 0.22, 0.5, 0.5, Icons.DARK, 0.09)
		line(0.36, 0.36, 0.64, 0.36, Icons.DARK, 0.09)
		line(0.36, 0.7, 0.64, 0.7, Icons.DARK, 0.09)

	func i_history() -> void:  # a clock with an arrow going back round it
		arc(0.5, 0.52, 0.34, 0.09, -PI / 2.0, PI, Icons.GOLD)
		poly([0.28, 0.18, 0.5, 0.04, 0.5, 0.32], Icons.GOLD)
		line(0.5, 0.52, 0.5, 0.32, Icons.GOLD, 0.07)
		line(0.5, 0.52, 0.64, 0.62, Icons.GOLD, 0.07)
		circle(0.5, 0.52, 0.05, Icons.GOLD)

	func i_ladder() -> void:
		line(0.3, 0.08, 0.3, 0.92, Icons.GOLD, 0.08)
		line(0.7, 0.08, 0.7, 0.92, Icons.GOLD, 0.08)
		for y in [0.24, 0.42, 0.6, 0.78]:
			line(0.3, y, 0.7, y, Icons.GOLD, 0.07)

	func i_scoreboard() -> void:  # a podium with a star over the first place
		rect(0.36, 0.42, 0.64, 0.9, Icons.GOLD)
		rect(0.08, 0.58, 0.34, 0.9, Icons.GOLD.darkened(0.25))
		rect(0.66, 0.68, 0.92, 0.9, Icons.GOLD.darkened(0.4))
		star(0.5, 0.22, 0.15, 0.06, Icons.GOLD)

	func i_my_place() -> void:  # a map pin
		poly([0.27, 0.48, 0.73, 0.48, 0.5, 0.94], Icons.GOLD)
		circle(0.5, 0.36, 0.27, Icons.GOLD)
		circle(0.5, 0.36, 0.11, Icons.DARK)

	func i_ranked() -> void:  # a shield with a star
		poly([0.16, 0.1, 0.84, 0.1, 0.82, 0.52, 0.5, 0.92, 0.18, 0.52], Icons.GOLD)
		star(0.5, 0.42, 0.22, 0.09, Icons.DARK)

	func i_casual() -> void:  # a tavern's tankard with foam
		arc(0.64, 0.56, 0.15, 0.08, -PI / 2.0, PI / 2.0, Icons.GOLD)
		rect(0.18, 0.3, 0.64, 0.88, Icons.GOLD)
		for x in [0.33, 0.49]:
			line(x, 0.42, x, 0.78, Icons.DARK, 0.04)
		for c in [[0.25, 0.26, 0.1], [0.41, 0.2, 0.12], [0.57, 0.26, 0.1]]:
			circle(c[0], c[1], c[2], Color("fff3bf"))

	func _arch(x0: float, x1: float, spring: float, bottom: float) -> Array:  # a round-topped gate outline
		var r := (x1 - x0) / 2.0
		var pts := [x0, bottom]
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append_array([x0 + r + cos(a) * r, spring + sin(a) * r])
		pts.append_array([x1, bottom])
		return pts

	func i_arena() -> void:  # an arena's gate with a portcullis
		poly(_arch(0.12, 0.88, 0.46, 0.92), Icons.GOLD)
		poly(_arch(0.27, 0.73, 0.46, 0.92), Icons.DARK)
		for x in [0.39, 0.5, 0.61]:
			line(x, 0.46 - sqrt(0.23 * 0.23 - (x - 0.5) * (x - 0.5)) + 0.02, x, 0.92, Icons.GOLD, 0.035)
		line(0.27, 0.64, 0.73, 0.64, Icons.GOLD, 0.035)

	func i_standard() -> void:  # a blue crystal in a gold ring
		circle(0.5, 0.5, 0.44, Icons.GOLD)
		circle(0.5, 0.5, 0.37, Icons.DARK)
		poly([0.5, 0.18, 0.72, 0.5, 0.5, 0.82, 0.28, 0.5], Color("4dabf7"))
		poly([0.5, 0.18, 0.72, 0.5, 0.5, 0.5, 0.28, 0.5], Color("a5d8ff"))

	func i_wild() -> void:  # a vine sprouting leaves in a gold ring (Standard's pair)
		circle(0.5, 0.5, 0.44, Icons.GOLD)
		circle(0.5, 0.5, 0.37, Icons.DARK)
		arc(0.62, 0.62, 0.2, 0.09, PI * 0.5, PI * 1.25, Color("40c057"))
		arc(0.48, 0.32, 0.13, 0.08, -PI * 0.75, PI * 0.25, Color("40c057"))
		leaf(0.44, 0.62, PI * 1.05, 0.3, Color("8ce99a"))
		leaf(0.5, 0.46, -PI * 0.1, 0.32, Color("8ce99a"))
		leaf(0.6, 0.82, PI * 0.02, 0.26, Color("8ce99a"))
		circle(0.38, 0.24, 0.07, Color("da77f2"))

	func i_new_deck() -> void:  # a card with a plus
		card(0.2, 0.08, 0.8, 0.92)
		line(0.5, 0.3, 0.5, 0.7, Icons.GOLD, 0.1)
		line(0.32, 0.5, 0.68, 0.5, Icons.GOLD, 0.1)

	func i_collection() -> void:  # an open book
		poly([0.06, 0.22, 0.47, 0.3, 0.47, 0.88, 0.06, 0.8], Icons.GOLD)
		poly([0.94, 0.22, 0.53, 0.3, 0.53, 0.88, 0.94, 0.8], Icons.GOLD)
		for k in 3:
			var y := 0.42 + k * 0.13
			line(0.14, y - 0.02, 0.4, y + 0.03, Icons.DARK, 0.035)
			line(0.86, y - 0.02, 0.6, y + 0.03, Icons.DARK, 0.035)

	func i_single_player() -> void:
		bust(0.5, 0.32, 1.25, Icons.GOLD)

	func i_multiplayer() -> void:  # a globe
		circle(0.5, 0.5, 0.42, Icons.GOLD)
		line(0.1, 0.5, 0.9, 0.5, Icons.DARK, 0.04)
		line(0.5, 0.08, 0.5, 0.92, Icons.DARK, 0.04)
		for y in [0.3, 0.7]:
			var h := sqrt(0.42 * 0.42 - (y - 0.5) * (y - 0.5))
			line(0.5 - h, y, 0.5 + h, y, Icons.DARK, 0.035)
		for i in 16:  # a meridian
			var a0 := PI * 2.0 * i / 16.0
			var a1 := PI * 2.0 * (i + 1) / 16.0
			line(0.5 + cos(a0) * 0.2, 0.5 + sin(a0) * 0.42, 0.5 + cos(a1) * 0.2, 0.5 + sin(a1) * 0.42, Icons.DARK, 0.035)

	func i_training() -> void:  # a target with an arrow in it
		circle(0.44, 0.56, 0.38, Icons.GOLD)
		circle(0.44, 0.56, 0.28, Icons.DARK)
		circle(0.44, 0.56, 0.19, Icons.GOLD)
		circle(0.44, 0.56, 0.09, Icons.DARK)
		line(0.44, 0.56, 0.84, 0.16, Color("fff3bf"), 0.05)
		for d in [Vector2(-0.12, 0.0), Vector2(0.0, 0.12)]:
			line(0.8, 0.2, 0.8 + d.x, 0.2 - d.y, Color("fff3bf"), 0.04)

	func i_tutorial() -> void:  # a graduate's cap
		poly([0.26, 0.46, 0.74, 0.46, 0.72, 0.72, 0.5, 0.8, 0.28, 0.72], Icons.GOLD.darkened(0.3))
		poly([0.5, 0.14, 0.94, 0.36, 0.5, 0.58, 0.06, 0.36], Icons.GOLD)
		line(0.5, 0.36, 0.84, 0.44, Color("fff3bf"), 0.035)
		line(0.84, 0.44, 0.84, 0.7, Color("fff3bf"), 0.035)
		circle(0.84, 0.74, 0.06, Color("fff3bf"))

	func i_code_play() -> void:  # a key
		line(0.3, 0.3, 0.86, 0.86, Icons.GOLD, 0.1)
		for t in [0.62, 0.76]:
			line(t, t, t - 0.12, t + 0.12, Icons.GOLD, 0.08)
		circle(0.28, 0.28, 0.21, Icons.GOLD)
		circle(0.28, 0.28, 0.09, Icons.DARK)

	func i_tournament() -> void:  # a cup
		arc(0.24, 0.3, 0.11, 0.06, PI * 0.5, PI * 1.5, Icons.GOLD)
		arc(0.76, 0.3, 0.11, 0.06, -PI * 0.5, PI * 0.5, Icons.GOLD)
		poly([0.24, 0.12, 0.76, 0.12, 0.72, 0.38, 0.62, 0.52, 0.5, 0.56, 0.38, 0.52, 0.28, 0.38], Icons.GOLD)
		rect(0.45, 0.54, 0.55, 0.72, Icons.GOLD)
		rect(0.3, 0.72, 0.7, 0.8, Icons.GOLD)
		rect(0.22, 0.8, 0.78, 0.9, Icons.GOLD)
		star(0.5, 0.3, 0.1, 0.04, Icons.DARK)

	func i_replays() -> void:
		i_film()

	func i_settings() -> void:
		i_gear()

	func i_leave() -> void:  # an open door and an arrow out of it
		rect(0.1, 0.08, 0.56, 0.92, Icons.GOLD.darkened(0.3))
		rect(0.17, 0.15, 0.49, 0.92, Icons.DARK)
		poly([0.17, 0.15, 0.36, 0.22, 0.36, 0.98, 0.17, 0.92], Icons.GOLD)
		arrow(0.46, 0.52, 0.96, 0.52, Icons.GOLD, 0.1, 0.2)

	func i_logout() -> void:  # an arrow out of a bracket
		line(0.44, 0.12, 0.12, 0.12, Icons.GOLD, 0.09)
		line(0.12, 0.08, 0.12, 0.92, Icons.GOLD, 0.09)
		line(0.12, 0.88, 0.44, 0.88, Icons.GOLD, 0.09)
		arrow(0.34, 0.5, 0.94, 0.5, Icons.GOLD, 0.11, 0.24)

	func _server() -> void:  # a rack of three servers with lights
		for y in [0.08, 0.32, 0.56]:
			rect(0.06, y, 0.8, y + 0.19, Icons.GOLD)
			circle(0.17, y + 0.095, 0.04, Icons.DARK)
			line(0.3, y + 0.095, 0.6, y + 0.095, Icons.DARK, 0.04)

	func i_server_open() -> void:
		_server()
		badge("play", Color("7be36f"))

	func i_server_add() -> void:
		_server()
		badge("plus", Color("7be36f"))

	func i_server_remove() -> void:
		_server()
		badge("minus", Color("ff7a5c"))

	func i_friend_add() -> void:
		bust(0.42, 0.3, 1.1, Icons.GOLD)
		badge("plus", Color("7be36f"))

	func i_tag_save() -> void:  # a name tag with a tick
		poly([0.04, 0.42, 0.24, 0.16, 0.9, 0.16, 0.9, 0.68, 0.24, 0.68], Icons.GOLD)
		circle(0.22, 0.42, 0.06, Icons.DARK)
		line(0.38, 0.34, 0.78, 0.34, Icons.DARK, 0.05)
		line(0.38, 0.5, 0.6, 0.5, Icons.DARK, 0.05)
		badge("check", Color("7be36f"))

	func i_message() -> void:  # an envelope
		rect(0.08, 0.22, 0.92, 0.78, Icons.GOLD)
		line(0.11, 0.26, 0.5, 0.54, Icons.DARK, 0.05)
		line(0.5, 0.54, 0.89, 0.26, Icons.DARK, 0.05)
		line(0.11, 0.75, 0.38, 0.47, Icons.DARK, 0.03)
		line(0.89, 0.75, 0.62, 0.47, Icons.DARK, 0.03)

	func i_filter() -> void:  # a funnel
		poly([0.08, 0.14, 0.92, 0.14, 0.59, 0.52, 0.59, 0.88, 0.41, 0.78, 0.41, 0.52], Icons.GOLD)

	func i_type_minion() -> void:  # a minion's oval portrait
		var outer := []
		var inner := []
		for i in 32:
			var a := TAU * i / 32.0
			outer.append_array([0.5 + cos(a) * 0.34, 0.5 + sin(a) * 0.44])
			inner.append_array([0.5 + cos(a) * 0.26, 0.5 + sin(a) * 0.36])
		poly(outer, Icons.GOLD)
		poly(inner, Icons.DARK)
		bust(0.5, 0.42, 0.8, Icons.GOLD)

	func i_type_spell() -> void:  # a spark of magic
		star(0.44, 0.56, 0.38, 0.1, Icons.GOLD, 4)
		star(0.78, 0.2, 0.16, 0.045, Color("fff3bf"), 4)
		circle(0.18, 0.18, 0.05, Color("fff3bf"))

	func i_type_weapon() -> void:  # a sword
		line(0.32, 0.68, 0.76, 0.24, Icons.GOLD, 0.12)
		poly([0.9, 0.1, 0.8, 0.31, 0.69, 0.2], Icons.GOLD)
		line(0.2, 0.56, 0.44, 0.8, Icons.GOLD, 0.08)
		line(0.32, 0.68, 0.16, 0.84, Icons.GOLD.darkened(0.35), 0.08)
		circle(0.13, 0.87, 0.07, Icons.GOLD)

	func i_type_hero() -> void:  # a crown
		poly([0.1, 0.78, 0.1, 0.3, 0.31, 0.52, 0.5, 0.22, 0.69, 0.52, 0.9, 0.3, 0.9, 0.78], Icons.GOLD)
		rect(0.1, 0.68, 0.9, 0.8, Icons.GOLD.darkened(0.3))
		for c in [[0.1, 0.27], [0.5, 0.19], [0.9, 0.27]]:
			circle(c[0], c[1], 0.06, Icons.GOLD)
		circle(0.5, 0.74, 0.05, Color("ff6b6b"))

	func i_rarity_free() -> void:  # Basic cards have no gem: a hollow grey one
		gem(Color("adb5bd"))
		poly([0.5, 0.28, 0.68, 0.44, 0.5, 0.7, 0.32, 0.44], Icons.DARK)

	func i_rarity_common() -> void:
		gem(Color("f8f9fa"))

	func i_rarity_rare() -> void:
		gem(Color("339af0"))

	func i_rarity_epic() -> void:
		gem(Color("ae3ec9"))

	func i_rarity_legendary() -> void:
		gem(Color("fd7e14"))

	func i_dice() -> void:  # a die showing five (a random name)
		poly([0.14, 0.2, 0.2, 0.14, 0.8, 0.14, 0.86, 0.2, 0.86, 0.8, 0.8, 0.86, 0.2, 0.86, 0.14, 0.8], Icons.GOLD)
		for c in [[0.32, 0.32], [0.68, 0.32], [0.5, 0.5], [0.32, 0.68], [0.68, 0.68]]:
			circle(c[0], c[1], 0.08, Icons.DARK)

	func i_star_full() -> void:
		rank_star(false)

	func i_star_empty() -> void:
		rank_star(true)

	## A rank star in relief under the lamp (Tactile.LIGHT, up and a little left): a soft shadow under it, a dark rim,
	## each ray split along its ridge into two facets lit by how they face the lamp, the edges towards it caught by
	## the light, a glow in the middle. sunk: an empty star's socket carved into the plate instead: dark inside, the
	## light the other way round (the wall towards the lamp in shade, the far one lit), a gold lip around it.
	func rank_star(sunk: bool) -> void:
		var c := Vector2(0.5, 0.53)
		var ro := 0.43
		var ri := 0.185
		var g := Palette.ui(Icons.GOLD)
		if sunk:
			star(c.x, c.y, ro + 0.045, ri + 0.03, g.darkened(0.3))  # the lip
		else:
			star(c.x + 0.02, c.y + 0.035, ro + 0.035, ri + 0.025, Color(0, 0, 0, 0.45))  # the shadow
			star(c.x, c.y, ro + 0.04, ri + 0.025, g.darkened(0.6))  # the rim
		var tips := []
		var inner := []
		for i in 5:
			tips.append(c + Vector2.from_angle(-PI / 2.0 + i * TAU / 5.0) * ro)
			inner.append(c + Vector2.from_angle(-PI / 2.0 + (i + 0.5) * TAU / 5.0) * ri)
		for i in 5:
			var t: Vector2 = tips[i]
			for e: Vector2 in [inner[(i + 4) % 5], inner[i]]:  # the ray's two halves: the ridge c–t and an edge t–e
				var n := (t - e).orthogonal().normalized()
				if n.dot(t - c) < 0:
					n = -n  # (outwards)
				var lit := n.dot(Tactile.LIGHT) * (-1.0 if sunk else 1.0)
				var col := Color("0d0805").lerp(g.darkened(0.62), (lit + 1.0) / 2.0) if sunk else g.darkened(0.5).lerp(g.lightened(0.25), (lit + 1.0) / 2.0)
				poly([c.x, c.y, t.x, t.y, e.x, e.y], col)
				if not sunk and lit > 0.3:  # the rim light along an edge facing the lamp
					var a := t.lerp(c, 0.06)
					var b := e.lerp(c, 0.1)
					line(a.x, a.y, b.x, b.y, Color(1, 0.97, 0.82, 0.75 * lit), 0.03)
		if not sunk:  # the glow inside
			circle(c.x, c.y, 0.11, Color(1, 0.9, 0.6, 0.3))
			circle(c.x - 0.01, c.y - 0.015, 0.05, Color(1, 0.97, 0.85, 0.45))
