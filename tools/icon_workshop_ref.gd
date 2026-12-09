extends SceneTree
## The icon workshop's current icons (tools/icon_workshop.py ref): every icon of <dir>/icons.json as the game draws it
## (Icons.texture or TournamentIcons.texture) into <dir>/current/<id>.png, and the reference sheet of the chosen ones
## in a row on chroma green (<dir>/ref_sheet.png: Codex redraws it in each style).
## Usage: godot --headless --path . --script res://tools/icon_workshop_ref.gd -- <dir> <id,id,…>

const SIZE := 160


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(dir + "/current")
	var pics := {}
	for it: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(dir + "/icons.json")):
		var tex: Texture2D = TournamentIcons.texture(it.id, SIZE) if it.from == "tournament" else Icons.texture(it.id, SIZE)
		var img := tex.get_image()
		img.save_png("%s/current/%s.png" % [dir, it.id])
		pics[it.id] = img
	var ref: PackedStringArray = args[1].split(",")
	var cell := SIZE * 2
	var sheet := Image.create(cell * ref.size(), cell, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 1, 0))
	for i in ref.size():
		var img: Image = pics[ref[i]]
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * cell + SIZE / 2, SIZE / 2))
	sheet.save_png(dir + "/ref_sheet.png")
	print("icons: ", pics.size())
	quit()
