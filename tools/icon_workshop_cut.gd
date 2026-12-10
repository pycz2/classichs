extends SceneTree
## Cuts a Codex sheet of icons (tools/icon_workshop.py cut): keys out the chroma green (as tools/key_green.gd), finds
## the rows and, in each, the icons by the empty gaps between them (the widest gaps split them; equal cells when there
## are too few gaps), trims each icon to its content and centres it in a square SIZE picture.
## Out: <out>/<id>/<column>.png for a sheet of rows (one id per row), or <out>/<id>.png when there is an id per cell
## (a style sheet, a final sheet: row by row). The background: chroma green, or magenta (key "magenta").
## Usage: godot --headless --path . --script res://tools/icon_workshop_cut.gd -- <sheet.png> <out dir> <rows> <cols> <id,id,…> [green|magenta]

const SIZE := 160


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	var out: String = args[1]
	var rows := int(args[2])
	var cols := int(args[3])
	var ids: PackedStringArray = args[4].split(",")
	key(img, args.size() > 5 and args[5] == "magenta")
	var w := img.get_width()
	var h := img.get_height()
	var ys := spans(func(y: int) -> bool: return has_ink(img, Rect2i(0, y, w, 1)), h, rows)
	for r in ys.size():
		var band: Vector2i = ys[r]
		var xs := spans(func(x: int) -> bool: return has_ink(img, Rect2i(x, band.x, 1, band.y - band.x)), w, cols)
		for c in xs.size():
			var cell := img.get_region(Rect2i(xs[c].x, band.x, xs[c].y - xs[c].x, band.y - band.x))
			var used := cell.get_used_rect()
			if used.size.x < 4 or used.size.y < 4:
				continue
			var pic := square(cell.get_region(used))
			var file := "%s/%s.png" % [out, ids[r * cols + c]] if ids.size() == rows * cols else "%s/%s/%d.png" % [out, ids[r], c + 1]
			DirAccess.make_dir_recursive_absolute(file.get_base_dir())
			pic.save_png(file)
	print("cut ", args[0], ": ", ys.size(), " rows")
	quit()


## The green (or magenta) background made transparent, its spill on the edges taken away.
static func key(img: Image, magenta := false) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if magenta:  # (red enamel stays: it has little blue)
				var m := minf(c.r, c.b) - c.g
				c.a = clampf(1.0 - (m - 0.15) / 0.3, 0.0, 1.0)
				if m > 0.0:
					c.r -= m
					c.b -= m
			else:
				var green := c.g - maxf(c.r, c.b)
				c.a = clampf(1.0 - (green - 0.08) / 0.25, 0.0, 1.0)
				if green > 0.0:
					c.g = maxf(c.r, c.b)
			img.set_pixel(x, y, c)


static func has_ink(img: Image, r: Rect2i) -> bool:
	return not img.get_region(r).get_used_rect().size == Vector2i.ZERO


## The n runs of lines (0 … len) with ink, split by the n - 1 widest empty gaps; equal parts when there are fewer gaps.
static func spans(ink: Callable, length: int, n: int) -> Array:
	var runs := []  # [start, end) of the inked runs
	var start := -1
	for i in length + 1:
		var on: bool = i < length and ink.call(i)
		if on and start < 0:
			start = i
		elif not on and start >= 0:
			runs.append(Vector2i(start, i))
			start = -1
	if runs.size() < n:
		var parts := []
		for k in n:
			parts.append(Vector2i(length * k / n, length * (k + 1) / n))
		return parts
	var gaps := []  # [width, index of the run after the gap]
	for i in range(1, runs.size()):
		gaps.append([runs[i].x - runs[i - 1].y, i])
	gaps.sort_custom(func(a, b): return a[0] > b[0])
	var cuts := gaps.slice(0, n - 1).map(func(g): return g[1])
	cuts.sort()
	var parts := []
	var from := 0
	for c in cuts + [runs.size()]:
		parts.append(Vector2i(runs[from].x, runs[c - 1].y))
		from = c
	return parts


## A picture centred in a SIZE square with a small margin, its aspect kept.
static func square(pic: Image) -> Image:
	var k := SIZE * 0.9 / maxf(pic.get_width(), pic.get_height())
	pic.resize(maxi(1, roundi(pic.get_width() * k)), maxi(1, roundi(pic.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	var sq := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	sq.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), (Vector2i(SIZE, SIZE) - pic.get_size()) / 2)
	return sq
