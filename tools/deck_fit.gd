extends SceneTree
## Fits the decks in their niches (data/deck_pile.json's values) to a picture of the original game (docs/deck-pile.md,
## "Подбор по картинке"). Both decks are drawn by the game's own DeckPile at the picture's scale, in flat colours
## (the back magenta, the cards' edges green, the niche blue), and their parts are scored against the picture's, marked
## by hand in the job (tools/deck_fit.json): 1 less the mean overlap (intersection over union) of the back, the edges
## (each twice) and the niche's dark. The search: a coarse grid of yaw, pitch and focal, then one value at a time up and
## down, the steps halved when nothing helps; both decks at once, each on its own. Then the colours of the edges and
## the niche are matched to the picture's, and the pictures are made: the picture | ours with the original's backs |
## ours with the game's back | both laid over, at 1x and 3x. Needs a window (a small one; it closes at the end).
## Usage: godot --path . --script res://tools/deck_fit.gd -- <job.json> <out folder> [fit|show]
##   fit (default): searches, writes <out>/best.json (the values, the scores before and after, the history), then show.
##   show: from <out>/best.json, the pictures only. The backs cut out of the picture go to <out>/back_<deck>.png
##   (the original's art: keep them local).

const PARAMS := ["ax", "ay", "depth", "w", "focal", "ex", "ey", "yaw", "pitch", "thick", "ox", "oy", "ow", "oh", "rad",
	"cr"]
const STEP := {"ax": 2.0, "ay": 2.0, "depth": 4.0, "w": 3.0, "focal": 60.0, "ex": 40.0, "ey": 40.0, "yaw": 4.0,
	"pitch": 4.0, "thick": 3.0, "ox": 2.0, "oy": 2.0, "ow": 3.0, "oh": 3.0, "rad": 2.0, "cr": 1.5}
const LOW := {"w": 30.0, "focal": 60.0, "thick": 1.0, "ow": 10.0, "oh": 10.0, "rad": 0.0, "cr": 0.0}
const SS := 2  # rendered pixels a side per picture pixel
const FLAT := {"strip": "#00ff00ff", "edge_light": "#00ff00ff", "edge_dark": "#00ff00ff", "niche_fill": "#0000ffff",
	"niche_wall": "#0000ffff", "niche_dark": 0.0, "niche_border": "#00000000", "niche_lip": "#00000000",
	"shadow_alpha": 0.0, "light_power": 0.0, "gloss": 0.0, "bottom_shade": 0.0}
const SIDES := ["opp", "own"]
const KINDS := ["back", "edge", "niche"]  # the marks 1, 2, 3 (0: anything else)

var job: Dictionary
var out := ""
var ref: Image
var origin: Vector2
var scale := 1.0
var marks := {}  # side -> PackedByteArray over its roi: 0 other, 1 back, 2 edge, 3 niche
var vp: SubViewport  # the flat drawing at the picture's scale x SS
var piles := {}
var evals := 0
var history := []


func _init() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)  # (never the player's user://)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-deckfit")
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _initialize() -> void:
	root.size = Vector2i(200, 120)
	var a := OS.get_cmdline_user_args()
	job = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	out = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	ref = Image.load_from_file(str(job.reference).replace("~", OS.get_environment("HOME")))
	ref.convert(Image.FORMAT_RGB8)
	origin = Vector2(job.at[0], job.at[1])
	scale = float(job.scale)
	for side in SIDES:
		marks[side] = _marks(job.decks[side])
	_main.call_deferred(a[2] if a.size() > 2 else "fit")


func _main(what: String) -> void:
	CardBacks.extra["fit:flat"] = _plain(Color(1, 0, 1))
	_flat_scene()
	var best := {}
	if what == "probe":  # the start's flat drawing with the hand marks over it (<out>/probe.png), its score
		var game := DeckPile._load()
		var vals := {}
		for side in SIDES:
			vals[side] = values(side, job.decks[side].start, game)
		var t := Time.get_ticks_msec()
		print("start ", await score(vals), " in %d ms" % (Time.get_ticks_msec() - t))
		_probe()
		quit(0)
		return
	if what == "fit":
		best = await _fit()
		FileAccess.open(out.path_join("best.json"), FileAccess.WRITE).store_string(JSON.stringify(best, " "))
	else:
		best = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("best.json")))
	await _show(best)
	print("deck_fit: done, %d drawings" % evals)
	quit(0)


func _probe() -> void:
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(ref.get_width(), ref.get_height(), Image.INTERPOLATE_BILINEAR)
	var rr := ref.duplicate()
	for side in SIDES:
		var r: Array = job.decks[side].roi
		var m: PackedByteArray = marks[side]
		for y in int(r[3]):
			for x in int(r[2]):
				var k := m[y * int(r[2]) + x]
				var edge := x == 0 or y == 0 or m[y * int(r[2]) + x - 1] != k or m[(y - 1) * int(r[2]) + x] != k
				if edge:
					img.set_pixel(int(r[0]) + x, int(r[1]) + y, Color.WHITE)
					rr.set_pixel(int(r[0]) + x, int(r[1]) + y, Color.WHITE)
	var both := Image.create(ref.get_width() * 2, ref.get_height(), false, Image.FORMAT_RGB8)
	both.blit_rect(rr, Rect2i(Vector2i.ZERO, ref.get_size()), Vector2i.ZERO)
	both.blit_rect(img, Rect2i(Vector2i.ZERO, ref.get_size()), Vector2i(ref.get_width(), 0))
	both.resize(both.get_width() * 3, both.get_height() * 3, Image.INTERPOLATE_NEAREST)
	both.save_png(out.path_join("probe.png"))


## The hand marks of a deck as a label a picture pixel over its roi (a pixel's centre in a polygon).
func _marks(d: Dictionary) -> PackedByteArray:
	var r: Array = d.roi
	var m := PackedByteArray()
	m.resize(int(r[2]) * int(r[3]))
	for k in 3:
		for poly in d[KINDS[k]]:
			var pts := PackedVector2Array()
			for p in poly:
				pts.append(Vector2(p[0], p[1]))
			for y in int(r[3]):
				for x in int(r[2]):
					if Geometry2D.is_point_in_polygon(Vector2(r[0] + x + 0.5, r[1] + y + 0.5), pts):
						m[y * int(r[2]) + x] = k + 1
	return m


func _plain(c: Color) -> ImageTexture:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


## The two decks alone on black, at the picture's scale x SS.
func _flat_scene() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(ref.get_width() * SS, ref.get_height() * SS)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var k := SS / scale
	root.add_child(vp)
	vp.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, -origin * k)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.position = origin - Vector2(50, 50)
	bg.size = Vector2(ref.get_size()) * scale + Vector2(100, 100)
	vp.add_child(bg)
	for side in SIDES:
		var p := DeckPile.new()
		p.own = side == "own"
		p.count = 30
		p.back = "fit:flat"
		vp.add_child(p)
		piles[side] = p


## A deck's values (the file's form) from the search's numbers over the game's own.
func values(side: String, p: Dictionary, base: Dictionary) -> Dictionary:
	var d: Dictionary = job.decks[side]
	var v: Dictionary = base[side].duplicate(true)
	v.merge({"pos": d.pos, "size": d.size, "at": [p.ax, p.ay], "depth": p.depth, "card": [p.w, p.w * 104.0 / 72.0],
		"focal": p.focal, "eye": [p.ex, p.ey], "yaw": p.yaw, "pitch": p.pitch, "roll": 0.0, "thick_one": p.thick * 0.16,
		"thick_per_card": p.thick * 0.84 / 29.0, "thick_max": p.thick, "opening": [p.ox, p.oy, p.ow, p.oh],
		"opening_radius": p.rad, "card_radius": p.get("cr", 0.0), "pop_out": false}, true)
	return v


## Draws both decks flat with these values (the file's form) and scores each: {side: score}.
func score(vals: Dictionary) -> Dictionary:
	var flat := {}
	for side in SIDES:
		flat[side] = vals[side].duplicate(true)
		flat[side].merge(FLAT, true)
	var img := await _draw(flat)
	var s := {}
	for side in SIDES:
		var v: Dictionary = vals[side]
		s[side] = _score(img, side) + 0.0005 * (absf(float(v.yaw)) + absf(float(v.pitch)))  # (of equals, the straighter)
	return s


## n frames, each drawn by hand (macOS draws no frame while the window is hidden behind others).
func _frames(n: int) -> void:
	for i in n:
		await process_frame
		RenderingServer.force_draw(false)


func _draw(vals: Dictionary) -> PackedByteArray:
	DeckPile.tune(vals)
	await _frames(3)
	evals += 1
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img.get_data()


## Each picture pixel of the roi: our drawing's share of back, edge and niche in it against the mark.
func _score(data: PackedByteArray, side: String) -> float:
	var r: Array = job.decks[side].roi
	var rw := int(r[2])
	var w := vp.size.x
	var m: PackedByteArray = marks[side]
	var both := [0.0, 0.0, 0.0, 0.0]
	var theirs := [0.0, 0.0, 0.0, 0.0]
	var ours := [0.0, 0.0, 0.0, 0.0]
	var n := float(SS * SS)
	for y in int(r[3]):
		for x in rw:
			var f := [0.0, 0.0, 0.0, 0.0]
			for sy in SS:
				var row := ((int(r[1]) + y) * SS + sy) * w + (int(r[0]) + x) * SS
				for sx in SS:
					f[_kind(data, (row + sx) * 3)] += 1.0
			var l := m[y * rw + x]
			theirs[l] += 1.0
			for k in [1, 2, 3]:
				ours[k] += f[k] / n
				if l == k:
					both[k] += f[k] / n
	var iou := func(k: int) -> float: return both[k] / maxf(1.0, theirs[k] + ours[k] - both[k])
	return 1.0 - (2.0 * iou.call(1) + 2.0 * iou.call(2) + iou.call(3)) / 5.0


static func _kind(d: PackedByteArray, i: int) -> int:
	var r := d[i]
	var g := d[i + 1]
	var b := d[i + 2]
	if g > 128 and r < 100 and b < 100:
		return 2
	if r > 128 and b > 128 and g < 100:
		return 1
	if b > 128 and r < 100 and g < 100:
		return 3
	return 0


func _fit() -> Dictionary:
	var game := DeckPile._load()
	var start := {}
	var before := {}
	for side in SIDES:
		start[side] = job.decks[side].start.duplicate()
		before[side] = DeckPile._over(job.before)[side]
	var s_before: Dictionary = await score(before)
	var s_game: Dictionary = await score(game)
	var p := start.duplicate(true)
	var best: Dictionary = await score({"opp": values("opp", p.opp, game), "own": values("own", p.own, game)})
	print("start ", best, "  before (old preset) ", s_before, "  game ", s_game)
	_log(best, "start")
	# a coarse grid: yaw, pitch, focal, the cards' corners
	var grid := []
	for yaw in [-20.0, -10.0, 0.0, 10.0, 20.0]:
		for pitch in [-10.0, 0.0, 10.0]:
			for focal in [200.0, 324.0, 500.0]:
				for cr in [0.0, 4.0, 8.0]:
					grid.append({"yaw": yaw, "pitch": pitch, "focal": focal, "cr": cr})
	var from := p.duplicate(true)
	for g in grid:
		var t := {}
		var vals := {}
		for side in SIDES:
			t[side] = from[side].duplicate()
			t[side].merge(g, true)
			vals[side] = values(side, t[side], game)
		var s: Dictionary = await score(vals)
		for side in SIDES:
			if s[side] < best[side]:
				best[side] = s[side]
				p[side] = t[side]
	print("grid ", best, " ", p)
	_log(best, "grid")
	# one value at a time, smaller and smaller steps
	var step := {}
	var done := {}
	for side in SIDES:
		step[side] = STEP.duplicate()
		done[side] = false
	for round in 60:
		var moved := {"opp": false, "own": false}
		for k in PARAMS:
			var won := {"opp": false, "own": false}
			for dir in [1.0, -1.0]:
				var t := {}
				var vals := {}
				for side in SIDES:
					t[side] = p[side].duplicate()
					if not won[side] and not done[side]:
						t[side][k] = maxf(LOW.get(k, -INF), float(t[side][k]) + dir * float(step[side][k]))
					vals[side] = values(side, t[side], game)
				var s: Dictionary = await score(vals)
				for side in SIDES:
					if not won[side] and not done[side] and s[side] < best[side] - 1e-6:
						best[side] = s[side]
						p[side] = t[side]
						won[side] = true
						moved[side] = true
		for side in SIDES:
			if not moved[side] and not done[side]:
				var small := true
				for k in PARAMS:
					step[side][k] = float(step[side][k]) / 2.0
					small = small and float(step[side][k]) < float(STEP[k]) / 32.0
				done[side] = small
		_log(best, "round %d" % round)
		print("round %d %s %s" % [round, best, done])
		if done.opp and done.own:
			break
	var vals := {}
	for side in SIDES:
		vals[side] = values(side, p[side], game)
	return {"values": vals, "params": p, "scores": {"before_old_preset": s_before, "before_game": s_game, "after": best},
		"history": history, "evals": evals}


func _log(best: Dictionary, what: String) -> void:
	history.append({"evals": evals, "step": what, "opp": snappedf(best.opp, 0.0001), "own": snappedf(best.own, 0.0001)})


# --- the pictures ---

var table: SubViewport
var show: Node


## The colours matched, the backs cut out of the picture, the four pictures side by side (and the old preset's).
func _show(best: Dictionary) -> void:
	var vals: Dictionary = best.values
	# our parts, flat (which picture pixel is which part of ours)
	var flat := {}
	for side in SIDES:
		flat[side] = vals[side].duplicate(true)
		flat[side].merge(FLAT, true)
	var ours_marks := _labels(await _draw(flat))
	for side in SIDES:
		_cut_back(side)
	var preset := DeckPile._over(best.get("preset", {})) if best.get("preset") is Dictionary else {}
	if preset:  # (the page's preset, as it is: written into best.json by hand after a fit)
		best["preset_score"] = await score(preset)
	table = SubViewport.new()
	table.size = Vector2i(1280, 720)
	table.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(table)
	vp.queue_free()
	show = load("res://showcase/showcase.tscn").instantiate()
	table.add_child(show)
	show.show_request(show.parse("#mode=deck&own=30&opp=30"))
	for i in 3:
		vals = await _match_colours(vals, ours_marks)
	best.values = vals
	best["colour_after"] = await _colour_score(vals)
	var old := DeckPile._over(job.before)
	best["colour_before_old_preset"] = await _colour_score(old)
	if preset:
		best["colour_preset"] = await _colour_score(preset)
		await _sheet(preset, "preset")
	FileAccess.open(out.path_join("best.json"), FileAccess.WRITE).store_string(JSON.stringify(best, " "))
	await _sheet(vals, "fit")
	await _sheet(old, "before")


## The picture-sized label of our flat drawing (the part most of a pixel's SS x SS shows).
func _labels(data: PackedByteArray) -> PackedByteArray:
	var w := ref.get_width()
	var m := PackedByteArray()
	m.resize(w * ref.get_height())
	for y in ref.get_height():
		for x in w:
			var f := [0, 0, 0, 0]
			for sy in SS:
				for sx in SS:
					f[_kind(data, (((y * SS + sy) * vp.size.x) + x * SS + sx) * 3)] += 1
			var k := 0
			for i in 4:
				if f[i] > f[k]:
					k = i
			m[y * w + x] = k
	return m


## The deck's back as the picture shows it, laid flat (the visible part through the fitted values' mapping, the rest
## mirrored from the other side, else the nearest seen in its row): <out>/back_<side>.png, and CardBacks "fit:<side>".
func _cut_back(side: String) -> void:
	var p: DeckPile = piles[side]
	var w := int(round(p.card.x * 2))
	var h := int(round(p.card.y * 2))
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var r: Array = job.decks[side].roi
	var m: PackedByteArray = marks[side]
	for y in h:
		for x in w:
			var q := (p.position + p.on_back(Vector2((x + 0.5) / w, (y + 0.5) / h)) - origin) / scale
			var mx := int(q.x) - int(r[0])
			var my := int(q.y) - int(r[1])
			if mx >= 0 and my >= 0 and mx < int(r[2]) and my < int(r[3]) and m[my * int(r[2]) + mx] == 1:
				img.set_pixel(x, y, _sample(q))
				seen[y * w + x] = 1
	for y in h:
		for x in w:
			if seen[y * w + x]:
				continue
			if seen[y * w + (w - 1 - x)]:
				img.set_pixel(x, y, img.get_pixel(w - 1 - x, y))
				continue
			var near := -1
			for d in w:
				for xx in [x - d, x + d, w - 1 - x - d, w - 1 - x + d]:
					if near < 0 and xx >= 0 and xx < w and seen[y * w + xx]:
						near = xx
				if near >= 0:
					break
			if near >= 0:
				img.set_pixel(x, y, img.get_pixel(near, y))
	var rows := range(h).filter(func(y): return Array(seen.slice(y * w, y * w + w)).has(1))
	for y in h:
		if rows.is_empty() or rows.has(y):
			continue
		var from: int = rows.reduce(func(a, b): return b if absi(b - y) < absi(a - y) else a)
		img.blit_rect(img, Rect2i(0, from, w, 1), Vector2i(0, y))
	img.save_png(out.path_join("back_%s.png" % side))
	CardBacks.extra["fit:" + side] = ImageTexture.create_from_image(img)


func _sample(q: Vector2) -> Color:
	var x := clampf(q.x - 0.5, 0, ref.get_width() - 1.001)
	var y := clampf(q.y - 0.5, 0, ref.get_height() - 1.001)
	var x0 := int(x)
	var y0 := int(y)
	var fx := x - x0
	var fy := y - y0
	var top := ref.get_pixel(x0, y0).lerp(ref.get_pixel(x0 + 1, y0), fx)
	return top.lerp(ref.get_pixel(x0, y0 + 1).lerp(ref.get_pixel(x0 + 1, y0 + 1), fx), fy)


## The real table's niches with these values and backs ("" the player's), cut and scaled to the picture.
func _table(vals: Dictionary, backs: Dictionary) -> Image:
	for side in SIDES:
		show.set_back(side, backs[side])
	DeckPile.tune(vals)
	await _frames(4)
	evals += 1
	var img := table.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var wide := Image.create(1280 + 300, 720, false, Image.FORMAT_RGB8)  # (the picture reaches past the table's edge)
	wide.blit_rect(img, Rect2i(0, 0, 1280, 720), Vector2i.ZERO)
	var part := wide.get_region(Rect2i(Vector2i(origin), Vector2i((Vector2(ref.get_size()) * scale).round())))
	part.resize(ref.get_width(), ref.get_height(), Image.INTERPOLATE_LANCZOS)
	return part


## Our parts' colours (edges, niche) brought to the picture's: each the mean over the pixels both call that part.
func _match_colours(vals: Dictionary, ours_marks: PackedByteArray) -> Dictionary:
	var img := await _table(vals, {"opp": "fit:opp", "own": "fit:own"})
	vals = vals.duplicate(true)
	for side in SIDES:
		for kind in [[2, ["strip", "edge_light", "edge_dark"]], [3, ["niche_fill", "niche_wall"]]]:
			var a := _mean(ref, side, kind[0], ours_marks)
			var b := _mean(img, side, kind[0], ours_marks)
			if a.a == 0.0 or b.a == 0.0:
				continue
			for key in kind[1]:
				var c := Color.html(str(vals[side][key]))
				for ch in 3:
					c[ch] = clampf(c[ch] * a[ch] / maxf(0.02, b[ch]), 0.0, 1.0)
				if kind[0] == 3:
					c.a = maxf(c.a, 0.85)
				vals[side][key] = "#" + c.to_html(true)
	return vals


## The mean colour of a picture over the roi's pixels the hand marks and our drawing both call `kind` (alpha 0: none).
func _mean(img: Image, side: String, kind: int, ours_marks: PackedByteArray) -> Color:
	var r: Array = job.decks[side].roi
	var m: PackedByteArray = marks[side]
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in int(r[3]):
		for x in int(r[2]):
			var px := int(r[0]) + x
			var py := int(r[1]) + y
			if m[y * int(r[2]) + x] == kind and ours_marks[py * ref.get_width() + px] == kind:
				var c := img.get_pixel(px, py)
				sum += Color(c.r, c.g, c.b, 0)
				n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n, 1.0) if n else Color(0, 0, 0, 0)


## The mean colour difference (0..255) over the roi's marked pixels, our decks with the original's backs.
func _colour_score(vals: Dictionary) -> Dictionary:
	var img := await _table(vals, {"opp": "fit:opp", "own": "fit:own"})
	var s := {}
	for side in SIDES:
		var r: Array = job.decks[side].roi
		var m: PackedByteArray = marks[side]
		var sum := 0.0
		var n := 0
		for y in int(r[3]):
			for x in int(r[2]):
				if m[y * int(r[2]) + x] == 0:
					continue
				var a := ref.get_pixel(int(r[0]) + x, int(r[1]) + y)
				var b := img.get_pixel(int(r[0]) + x, int(r[1]) + y)
				sum += (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0 * 255.0
				n += 1
		s[side] = snappedf(sum / maxf(1, n), 0.01)
	return s


## <out>/<name>-1x.png and -3x.png: the picture | ours with its backs | ours with the game's back | laid over.
func _sheet(vals: Dictionary, name: String) -> void:
	var with := await _table(vals, {"opp": "fit:opp", "own": "fit:own"})
	var game := await _table(vals, {"opp": "", "own": ""})
	var over := ref.duplicate()
	for y in ref.get_height():
		for x in ref.get_width():
			over.set_pixel(x, y, ref.get_pixel(x, y).lerp(with.get_pixel(x, y), 0.5))
	var w := ref.get_width()
	var gap := 4
	var sheet := Image.create(w * 4 + gap * 3, ref.get_height(), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.95, 0.93, 0.88))
	for i in 4:
		sheet.blit_rect([ref, with, game, over][i], Rect2i(0, 0, w, ref.get_height()), Vector2i(i * (w + gap), 0))
	sheet.save_png(out.path_join(name + "-1x.png"))
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out.path_join(name + "-3x.png"))
