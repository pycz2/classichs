extends SceneTree
## The new icons as the game shows them (tools/icon_workshop.py review): every id of <dir>/icons.json (and the other
## series lengths) through Icons.texture / TournamentIcons.texture at 24, 32 and 48 px on a 2x screen (Retina: the page
## shows them at 1 css px = 2 screen px, so exactly as the game) into <dir>/px/<id>_<size>.png.
## Usage: godot --headless --path . --script res://tools/icon_workshop_px.gd -- <dir>


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir + "/px")
	Icons.set_pixel_scale(2.0)
	var n := 0
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string(dir + "/icons.json"))
	for id in ["bo1", "bo5", "bo7"]:
		items.append({"id": id, "from": "tournament"})
	for it: Dictionary in items:
		for s in [24, 32, 48]:
			var tex: Texture2D = TournamentIcons.texture(it.id, s) if it.from == "tournament" else Icons.texture(it.id, s)
			tex.get_image().save_png("%s/px/%s_%d.png" % [dir, it.id, s])
			n += 1
	print("pictures: ", n)
	quit()
