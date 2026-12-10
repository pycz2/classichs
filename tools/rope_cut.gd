extends SceneTree
## Cuts the rope sheet of tools/gen_rope.py: the green keyed out (as tools/key_green.gd), its top half the hemp rope,
## its bottom half the charred one. Of each a stretch a whole number of twists long whose two ends match (found by
## comparing columns), its last columns faded into its first, so it repeats along the rope without a seam.
## Both come out the same size: <out>/rope.png and <out>/rope_char.png.
## Usage: godot --headless --path . --script res://tools/rope_cut.gd -- <sheet.png> <out dir>

const H := 64  # px: the rope's thickness in the picture
const BLEND := 24  # px of the sheet faded across the seam


func _process(_d: float) -> bool:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var green := c.g - maxf(c.r, c.b)
			c.a = clampf(1.0 - (green - 0.08) / 0.25, 0.0, 1.0)
			if green > 0.0:
				c.g = maxf(c.r, c.b)
			img.set_pixel(x, y, c)
	var half := img.get_height() / 2
	var rope := _band(img.get_region(Rect2i(0, 0, img.get_width(), half)))
	var char := _band(img.get_region(Rect2i(0, half, img.get_width(), half)))
	var w := int(round(rope.get_width() * H / float(rope.get_height())))
	for pair in [[rope, "rope"], [char, "rope_char"]]:
		var im: Image = pair[0]
		im.resize(w, H, Image.INTERPOLATE_LANCZOS)
		im.save_png(args[1].path_join(pair[1] + ".png"))
		print(pair[1], " ", im.get_size())
	return true


## The rope's rows (trimmed) and a seamless stretch of them.
func _band(img: Image) -> Image:
	img = img.get_region(img.get_used_rect())
	var w := img.get_width()
	var best := [INF, 0, 0]  # difference, start, length
	for len in range(w / 2, w - 2 * BLEND):
		for x0 in range(BLEND, w - len, 16):
			var diff := 0.0
			for y in range(0, img.get_height(), 3):
				var a := img.get_pixel(x0, y)
				var b := img.get_pixel(x0 + len, y)
				diff += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)
			if diff < best[0]:
				best = [diff, x0, len]
	var x0: int = best[1]
	var n: int = best[2]
	var out := img.get_region(Rect2i(x0, 0, n, img.get_height()))
	for i in BLEND:  # the columns before the start fade into the stretch's last ones: its end leads into its start
		var k := float(i + 1) / (BLEND + 1)
		for y in img.get_height():
			out.set_pixel(n - BLEND + i, y, img.get_pixel(x0 + n - BLEND + i, y).lerp(img.get_pixel(x0 - BLEND + i, y), k))
	return out
