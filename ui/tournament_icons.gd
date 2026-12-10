class_name TournamentIcons
extends RefCounted
## The tournament screens' icons (0.78): the tabs and actions, the formats (Swiss: a Swiss flag), the series, the
## lengths, bans, decklists, spectators and the game modes. A kind the game's own icon set has (contract 1, kinds in
## SHARED) comes from it (Icons.texture / Icons.button); the tournament's own ones are pictures too since 0.80
## (Icons.picture), drawn here in code only when a picture is missing.

const SHARED := ["back", "close", "standard", "wild", "arena", "tournament", "leave", "collection"]
const GOLD := Color("f2c94c")
const RED := Color("e0533d")
const GREEN := Color("6cc04a")


## The icon for a tournament's mode ("" : none, a tournament made before 0.78).
static func mode_kind(t: Dictionary) -> String:
	var m := str(t.get("mode", ""))
	return m if m in ["standard", "wild", "arena"] else ""


## The format's icon (elimination: single or double).
static func format_kind(t: Dictionary) -> String:
	var f := str(t.get("format", ""))
	if f == "elimination":
		return "double_elimination" if int(TournamentsView.opt(t, "losses", 1)) == 2 else "elimination"
	return f


## An icon button with its translated tooltip and accessible name.
static func button(kind: String, tip: String, side := 48.0) -> Button:
	if kind in SHARED:
		return Icons.button(kind, tip, int(side))
	var b := IconButton.new()
	b.kind = kind
	b.tooltip_text = tip
	b.set("accessibility_name", tip)
	b.custom_minimum_size = Vector2(side, side)
	b.pressed.connect(Sound.play.bind("click"))
	return b


## Paints the icon in rect (col: the main colour of the drawn ones; its alpha fades the whole): its texture, raised
## and smooth as the game's own icons (Icons.relief).
static func paint(ci: CanvasItem, kind: String, rect: Rect2, col := GOLD) -> void:
	var side := minf(rect.size.x, rect.size.y)
	var sq := Rect2(rect.get_center() - Vector2(side, side) / 2.0, Vector2(side, side))
	if kind in SHARED:
		ci.draw_texture_rect(Icons.texture(kind, maxi(8, ceili(side))), sq, false, Color(1, 1, 1, col.a))
		return
	ci.draw_texture_rect(texture(kind, maxi(8, ceili(side)), Color(col, 1.0)), sq, false, Color(1, 1, 1, col.a))


## A tournament icon as a size x size texture at the screen's real pixel size (Icons.sharp): its picture (0.80, Icons'
## own: the same bronze for every col), else drawn in code (drawn).
static func texture(kind: String, size: int, col := GOLD) -> Texture2D:
	if Icons.picture(kind):
		return Icons.texture(kind, size)
	var key := "tournament:%s|%d|%s|%s" % [kind, size, col.to_html(), Palette.ui(Icons.GOLD).to_html()]
	return Icons.sharp(key, size, func(px: int) -> Image: return drawn(kind, px, col))


## A kind drawn in code, px x px: drawn 4x bigger (_Shapes records the drawing as Icons' shapes), shrunk, raised.
static func drawn(kind: String, px: int, col := GOLD) -> Image:
	var n := px * 4
	var rec := _Shapes.new()
	_draw_kind(rec, kind, Rect2(n * 0.03, n * 0.02, n * 0.92, n * 0.92), col)
	return Icons.relief(Icons.fill(rec.out, px))


## Draws the icon in rect on ci (a CanvasItem, or a _Shapes that records it).
static func _draw_kind(ci: Object, kind: String, rect: Rect2, col: Color) -> void:
	var side := minf(rect.size.x, rect.size.y)
	var o := rect.position + (rect.size - Vector2(side, side)) / 2.0
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * side
	var w := maxf(1.5, side * 0.085)
	var line := func(pts: Array, c := col, width := w) -> void:
		ci.draw_polyline(PackedVector2Array(pts.map(func(q): return p.call(q[0], q[1]))), c, width, true)
	var poly := func(pts: Array, c := col) -> void:
		ci.draw_colored_polygon(PackedVector2Array(pts.map(func(q): return p.call(q[0], q[1]))), c)
	var ring := func(x: float, y: float, r: float, c := col, width := w) -> void:
		ci.draw_arc(p.call(x, y), r * side, 0, TAU, 32, c, width, true)
	var dot := func(x: float, y: float, r: float, c := col) -> void:
		ci.draw_circle(p.call(x, y), r * side, c)
	var slash := func() -> void: line.call([[0.15, 0.85], [0.85, 0.15]], RED, w * 1.2)
	match kind:
		"overview":
			for i in 3:
				dot.call(0.18, 0.25 + 0.25 * i, 0.065)
				line.call([[0.33, 0.25 + 0.25 * i], [0.88, 0.25 + 0.25 * i]])
		"bracket", "elimination":
			_bracket(line, 0.1, 0.12, 0.8, 0.76)
		"double_elimination":
			_bracket(line, 0.1, 0.06, 0.8, 0.5)
			_bracket(line, 0.3, 0.62, 0.6, 0.32)
		"swiss":
			ci.draw_rect(Rect2(p.call(0.1, 0.1), Vector2(0.8, 0.8) * side), RED)
			ci.draw_rect(Rect2(p.call(0.41, 0.22), Vector2(0.18, 0.56) * side), Color.WHITE)
			ci.draw_rect(Rect2(p.call(0.22, 0.41), Vector2(0.56, 0.18) * side), Color.WHITE)
		"round_robin":
			var pts: Array = []
			for i in 5:
				var a := -PI / 2 + TAU * i / 5.0
				pts.append([0.5 + 0.38 * cos(a), 0.52 + 0.38 * sin(a)])
			for i in 5:
				for j in range(i + 1, 5):
					line.call([pts[i], pts[j]], Color(col, 0.55), w * 0.6)
			for q in pts:
				dot.call(q[0], q[1], 0.08)
		"scheveningen", "teams":
			for i in 3:
				for j in 3:
					line.call([[0.22, 0.2 + 0.3 * i], [0.78, 0.2 + 0.3 * j]], Color(col, 0.45), w * 0.5)
			for i in 3:
				dot.call(0.22, 0.2 + 0.3 * i, 0.09, Color("6fa8dc"))
				dot.call(0.78, 0.2 + 0.3 * i, 0.09, RED)
		"conquest":
			line.call([[0.25, 0.08], [0.25, 0.92]])
			poly.call([[0.25, 0.1], [0.84, 0.28], [0.25, 0.48]])
		"lhs":
			poly.call([[0.5, 0.06], [0.86, 0.18], [0.8, 0.56], [0.5, 0.94], [0.2, 0.56], [0.14, 0.18]])
			poly.call([[0.5, 0.22], [0.58, 0.42], [0.78, 0.42], [0.62, 0.55], [0.68, 0.76], [0.5, 0.63], [0.32, 0.76], [0.38, 0.55], [0.22, 0.42], [0.42, 0.42]], Color("1b140f"))
		"bo1", "bo3", "bo5", "bo7":
			var n := int(kind.substr(2))
			var rows := [n] if n <= 3 else [ceili(n / 2.0), n / 2]
			for r in rows.size():
				for i in rows[r]:
					var x: float = 0.5 + (i - (rows[r] - 1) / 2.0) * 0.27
					dot.call(x, 0.5 + (r - (rows.size() - 1) / 2.0) * 0.3, 0.11)
		"bans", "cancel":
			ring.call(0.5, 0.5, 0.38, RED, w * 1.2)
			line.call([[0.24, 0.76], [0.76, 0.24]], RED, w * 1.2)
		"bans2":  # two bans: two smaller signs, one over the other
			for c in [[0.33, 0.36], [0.67, 0.64]]:
				ring.call(c[0], c[1], 0.25, RED, w)
				line.call([[c[0] - 0.17, c[1] + 0.17], [c[0] + 0.17, c[1] - 0.17]], RED, w)
		"no_bans", "decks":
			for i in 3:
				var d := 0.08 * i
				ci.draw_rect(Rect2(p.call(0.2 + d, 0.14 + d), Vector2(0.44, 0.62) * side), Color("1b140f"))
				ci.draw_rect(Rect2(p.call(0.2 + d, 0.14 + d), Vector2(0.44, 0.62) * side), col, false, w * 0.8)
		"decklists_open", "decklists_hidden", "spectators", "no_spectators":
			if kind.ends_with("spectators"):
				dot.call(0.32, 0.36, 0.11)
				dot.call(0.68, 0.36, 0.11)
				poly.call([[0.12, 0.84], [0.18, 0.58], [0.46, 0.58], [0.52, 0.84]])
				poly.call([[0.48, 0.84], [0.54, 0.58], [0.82, 0.58], [0.88, 0.84]])
			else:
				var top: Array = []
				var bot: Array = []
				for i in 11:
					var x := 0.08 + 0.084 * i
					var h := 0.3 * sin(PI * i / 10.0)
					top.append([x, 0.5 - h])
					bot.append([x, 0.5 + h])
				line.call(top)
				line.call(bot)
				dot.call(0.5, 0.5, 0.13)
			if kind.begins_with("no_") or kind.ends_with("hidden"):
				slash.call()
		"remove":
			dot.call(0.5, 0.5, 0.44, Color(RED, 0.85))
			line.call([[0.28, 0.28], [0.72, 0.72]], Color.WHITE, w * 1.3)
			line.call([[0.72, 0.28], [0.28, 0.72]], Color.WHITE, w * 1.3)
		"add_bots":
			ci.draw_rect(Rect2(p.call(0.1, 0.36), Vector2(0.56, 0.44) * side), col)
			dot.call(0.27, 0.56, 0.06, Color("1b140f"))
			dot.call(0.49, 0.56, 0.06, Color("1b140f"))
			line.call([[0.38, 0.36], [0.38, 0.2]])
			dot.call(0.38, 0.18, 0.05)
			line.call([[0.78, 0.12], [0.78, 0.44]], GREEN, w * 1.2)
			line.call([[0.62, 0.28], [0.94, 0.28]], GREEN, w * 1.2)
		"edit":
			poly.call([[0.66, 0.12], [0.88, 0.34], [0.38, 0.84], [0.16, 0.62]])
			poly.call([[0.16, 0.62], [0.38, 0.84], [0.1, 0.9]], Color("e8d8b0"))
		"reschedule", "clock":
			ring.call(0.5, 0.52, 0.38)
			line.call([[0.5, 0.52], [0.5, 0.28]])
			line.call([[0.5, 0.52], [0.68, 0.6]])
			if kind == "reschedule":
				poly.call([[0.78, 0.04], [0.96, 0.2], [0.74, 0.26]], GREEN)
		"join":
			dot.call(0.5, 0.5, 0.44, Color(GREEN, 0.9))
			line.call([[0.5, 0.26], [0.5, 0.74]], Color.WHITE, w * 1.4)
			line.call([[0.26, 0.5], [0.74, 0.5]], Color.WHITE, w * 1.4)
		"players":
			dot.call(0.5, 0.3, 0.17)
			poly.call([[0.18, 0.9], [0.24, 0.6], [0.76, 0.6], [0.82, 0.9]])
		"draft":
			for i in 3:
				var a := (i - 1) * 0.35
				var c := Vector2(0.5, 0.62)
				var corners := [Vector2(-0.16, -0.46), Vector2(0.16, -0.46), Vector2(0.16, 0.2), Vector2(-0.16, 0.2)]
				var pts := corners.map(func(v: Vector2):
					var r := v.rotated(a) + c
					return [r.x, r.y])
				poly.call(pts, Color("1b140f"))
				line.call(pts + [pts[0]], col, w * 0.7)
		_:
			ring.call(0.5, 0.5, 0.4)  # (a kind not drawn yet)


## Records the drawing calls _draw_kind makes as Icons' shapes (circle, poly, line), to fill them on an image.
class _Shapes:
	var out := []

	func draw_colored_polygon(pts: PackedVector2Array, c: Color) -> void:
		out.append(["poly", pts, c])

	func draw_circle(at: Vector2, r: float, c: Color, _filled := true, _width := -1.0, _aa := false) -> void:
		out.append(["circle", at, r, c])

	func draw_polyline(pts: PackedVector2Array, c: Color, width := -1.0, _aa := false) -> void:
		for i in pts.size() - 1:
			out.append(["line", pts[i], pts[i + 1], c, width])
			if i > 0:  # (a round joint)
				out.append(["circle", pts[i], width / 2.0, c])

	func draw_arc(at: Vector2, r: float, a0: float, a1: float, n: int, c: Color, width := -1.0, _aa := false) -> void:
		var pts := PackedVector2Array()
		for i in n + 1:
			pts.append(at + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * (r + width / 2.0))
		for i in range(n, -1, -1):
			pts.append(at + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * (r - width / 2.0))
		out.append(["poly", pts, c])

	func draw_rect(r: Rect2, c: Color, filled := true, width := -1.0, _aa := false) -> void:
		if filled:
			out.append(["poly", PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c])
			return
		var p := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			out.append(["line", p[i], p[(i + 1) % 4], c, width])
			out.append(["circle", p[i], width / 2.0, c])


## A bracket of four into one, in the box (x, y, w, h) of the unit square.
static func _bracket(line: Callable, x: float, y: float, w: float, h: float) -> void:
	var at := func(u: float, v: float) -> Array: return [x + u * w, y + v * h]
	for half in [0.0, 0.5]:
		var a: float = half + 0.08
		var b: float = half + 0.42
		line.call([at.call(0, a), at.call(0.4, a), at.call(0.4, b), at.call(0, b)])
		line.call([at.call(0.4, (a + b) / 2.0), at.call(0.7, (a + b) / 2.0)])
	line.call([at.call(0.7, 0.25), at.call(0.7, 0.75)])
	line.call([at.call(0.7, 0.5), at.call(1.0, 0.5)])


## A button that shows one of these icons (its tooltip says what it does).
class IconButton:
	extends Button
	var kind := ""
	var color := TournamentIcons.GOLD

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var side := minf(size.x, size.y) * 0.62
		var r := Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
		TournamentIcons.paint(self, kind, r, color if not disabled else Color(color, 0.4))


## One icon as a control (in rows, beside words).
class Icon:
	extends Control
	var kind := ""
	var color := TournamentIcons.GOLD

	func _init(k := "", side := 24.0) -> void:
		kind = k
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		TournamentIcons.paint(self, kind, Rect2(Vector2.ZERO, size), color)
