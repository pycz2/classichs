extends SceneTree
## The pictures of the icon review page (tools/icon_review.py): with Classic's newest version active, for every set
## mark a card of that set as the game draws it (sets/<key>_card.png) and the mark alone (sets/<key>.png), every card
## back as the game frames it (backs/<id>.png) and every interface icon (icons/<kind>.png), plus list.json naming them.
## Needs a window (no --headless). Its own user files (user://uitest_review_*), never the player's.
## Usage: godot --path . --script res://tools/icon_review_shots.gd -- <out dir>

const K := 2.0

var out := ""
var jobs := []  # [file, "card" | "back", card id or back]
var vp := SubViewport.new()
var _wait := 0


func _initialize() -> void:
	Settings.path = "user://uitest_review_settings.json"
	Profile.path = "user://uitest_review_profile.json"
	DeckStore.path = "user://uitest_review_decks.json"
	Progress.path = "user://uitest_review_progress.json"
	ServerLink.session_path = "user://uitest_review_session.json"
	Replay.dir = "user://uitest_review_replays"
	Packs.user_dir = "user://uitest_review_packs"
	out = OS.get_cmdline_user_args()[0]
	for d in ["sets", "backs", "icons"]:
		DirAccess.make_dir_recursive_absolute(out + "/" + d)
	for p: Pack in Packs.all():
		if p.id() == Packs.default_id:
			Packs.set_active(p)
			Packs.set_version(p, p.default_version())
	var list := {"sets": [], "backs": [], "icons": []}
	var marks: Dictionary = Packs.active().manifest.get("set_marks", {})
	for key: String in marks:
		var card := ""
		for id in CardDb.collectible():
			if CardText.set_key(id) == key and (card == "" or CardDb.card(id).get("type") == "MINION"):
				card = id
				if CardDb.card(id).get("type") == "MINION":
					break
		var name := key.replace(":", "_")
		Packs.set_mark(key).get_image().save_png("%s/sets/%s.png" % [out, name])
		list.sets.append({"key": key, "name": CardText.term("sets", key), "file": name, "card": card, "icon": marks[key].icon})
		if card != "":
			jobs.append(["%s/sets/%s_card.png" % [out, name], "card", card])
	for back in CardBacks.NAMES + CardBacks.era_backs():
		var name: String = back.replace(":", "_")
		list.backs.append({"id": back, "name": CardBacks.label(back), "file": name})
		jobs.append(["%s/backs/%s.png" % [out, name], "back", back])
	var kinds: Array = load("res://tests/test_icons.gd").KINDS + Icons.CLASSES
	for kind: String in kinds:
		Icons.texture(kind, 128).get_image().save_png("%s/icons/%s.png" % [out, kind])
		list.icons.append(kind)
	var f := FileAccess.open(out + "/list.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(list, " "))
	f.close()
	vp.transparent_bg = true
	vp.size = Vector2i(((CardView.SIZE + Vector2(16, 16)) * K).ceil())
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	_show()


func _show() -> void:
	for c in vp.get_children():
		c.free()
	var j: Array = jobs[0]
	if j[1] == "card":
		var cv := CardView.make(j[2], K)
		cv.position = Vector2(8, 8) * K
		vp.add_child(cv)
	else:
		var b := CardBacks.Preview.new()
		b.back = j[2]
		b.position = Vector2(8, 8) * K
		b.size = CardView.SIZE * K
		vp.add_child(b)


func _process(_d: float) -> bool:
	_wait += 1
	if _wait < 3:
		return false
	_wait = 0
	var j: Array = jobs.pop_front()
	vp.get_texture().get_image().save_png(j[0])
	if jobs.is_empty():
		print("review pictures in ", out)
		for p in [Settings.path, Profile.path, DeckStore.path, Progress.path, ServerLink.session_path]:
			DirAccess.remove_absolute(p)
		for f in DirAccess.get_files_at(Packs.user_dir) if DirAccess.dir_exists_absolute(Packs.user_dir) else []:
			DirAccess.remove_absolute(Packs.user_dir + "/" + f)
		DirAccess.remove_absolute(Packs.user_dir)
		quit()
		return true
	_show()
	return false
