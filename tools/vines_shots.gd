extends SceneTree
## The Wild deck frame concepts (~/ClassicHS-local/concepts/vines/): the same screens for every DeckFrames style, from
## the real screens, in a profile of its own (a window that lets the mouse through; never the owner's profile).
## Usage: godot --path . --script res://tools/vines_shots.gd [-- style …]   (no styles: every DeckFrames.STYLES)
## Out: ~/ClassicHS-local/concepts/vines/<style>/: 1_chooser, 2_lobby, 3_editor, 4_templates (1280×720, each with a
## *_zoom.png: its Wild rows at 2×) and 5_strip.png (one Wild deck row at 2×).

const VERSION := "12574"  # Whispers of the Old Gods: the first version with Standard and Wild

var out := ""
var m: Node
var eras: Pack
var sv := SubViewport.new()  # the game drawn at 2× (stretched like the window: 1280×720 game px)


func _init() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-concept-vines")
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	sv.size = Vector2i(2560, 1440)
	sv.size_2d_override = Vector2i(1280, 720)
	sv.size_2d_override_stretch = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.gui_embed_subwindows = true
	root.add_child(sv)
	var view := TextureRect.new()  # (what the window shows)
	view.texture = sv.get_texture()
	view.size = Vector2(1280, 720)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(view)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	DisplayServer.window_set_input_event_callback(func(_e: InputEvent): pass)
	_run()


func _run() -> void:
	await _wait(0.5)
	while Rules.missing() == "loading":
		await process_frame
	var styles: Array = OS.get_cmdline_user_args()
	for st in styles if not styles.is_empty() else DeckFrames.STYLES:
		DeckFrames.style = st
		out = OS.get_environment("HOME") + "/ClassicHS-local/concepts/vines/" + st
		DirAccess.make_dir_recursive_absolute(out)
		await _chooser()
		await _shot("1_chooser", Rect2(380, 125, 770, 225))
		await _lobby()
		await _shot("2_lobby", Rect2(40, 120, 780, 360))
		await _editor()
		await _shot("3_editor", Rect2(880, 0, 400, 225))
		await _templates()
		await _shot("4_templates", Rect2(240, 200, 800, 450))
		await _strip()
		print("SHOTS DONE ", st)
	if m:
		m.free()
	quit()


func _wait(t: float) -> void:
	await create_timer(t).timeout


## The screen at 1280×720, and `zoom` (in game px) at 2×.
func _shot(name: String, zoom: Rect2) -> void:
	await _wait(1.2)
	await process_frame
	await process_frame
	var img := sv.get_texture().get_image()
	var k := img.get_width() / 1280.0
	var z := img.get_region(Rect2i(zoom.position * k, zoom.size * k))
	z.resize(int(zoom.size.x * 2), int(zoom.size.y * 2), Image.INTERPOLATE_LANCZOS)
	z.save_png(out + "/" + name + "_zoom.png")
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(out + "/" + name + ".png")
	print("saved ", name, " (rendered at ", k, "×)")


## A fresh main screen in Whispers of the Old Gods (English, the generated art), the same six decks: three Standard,
## three Wild; fake: a fake server logged in.
func _open(fake := false) -> void:
	if m:
		m.free()
		m = null
	Settings.load_settings()
	Settings.first_run = false
	Settings.data.language = "en"
	Settings.data.tracker = false
	Settings.data.training_format = "wild"  # every deck can be picked: the Standard and the Wild ones side by side
	Settings.data.servers = [{"url": "ws://localhost:7441", "name": "Tavern"}] if fake else []
	Settings.save()
	Settings.apply()
	for p: Pack in Packs.all():
		if p.id() == "hs-eras":
			eras = p
	for s in eras.sets("art"):
		if str(s.id).contains("gen"):
			Packs.set_choice(eras, "art", str(s.id))
	m = load("res://ui/main.tscn").instantiate()
	if fake:
		m.server_link = FakeLink.new()
	sv.add_child(m)
	while m.screen == null:
		await process_frame
	if fake:
		m.server_link.dispatch({"t": "auth", "ok": true, "token": "t", "me": {"user": "anna", "tag": null, "arena": null,
			"season": "2026-12", "rank": {}}})
	if fake:
		m.mode = "server"
	m.enter_game(eras.version_view(VERSION))
	_decks()


func _decks() -> void:
	var std := Decks.templates().filter(func(t): return t.format == "standard")
	var wild := Decks.templates().filter(func(t): return t.format == "wild")
	var picked := [std[0], wild[0] if wild.size() > 0 else std[3], std[1], wild[1] if wild.size() > 1 else std[4], std[2],
		wild[2] if wild.size() > 2 else std[5]]
	var list := []
	for i in picked.size():
		var d: Dictionary = picked[i].deck.to_dict()
		if i % 2 == 1:
			d.format = "wild"
		list.append(d)
	DeckStore.write(DeckStore.file(), list)


func _chooser() -> void:
	await _open()
	m.show_training_setup()


## The lobby's decks; the frame is added here over each Wild deck box, as part X makes the lobby do.
func _lobby() -> void:
	await _open(true)
	var v: Control = m.show_server()
	await process_frame
	await process_frame
	for b in v.find_children("Deck*", "Button", true, false):
		if b.get("deck") is Deck and b.deck.wild_only() and b.get_node_or_null("WildFrame") == null:
			var f: Control = DeckFrames.wild(Rect2(Vector2(4, 4), b.size - Vector2(8, 8)))
			b.add_child(f)


func _editor() -> void:
	await _open()
	m.show_collection()
	await process_frame
	m.screen.edit_deck(1)


func _templates() -> void:
	await _open()
	m.show_collection()
	await process_frame
	m.screen.choose_start("DRUID")
	await process_frame
	# this version's templates are all Standard: the second and third wear the frame here, as Wild templates do
	var rows: Array = m.screen.find_child("Templates", true, false).get_children()
	for b: Control in rows.slice(1, 3):
		var f: Control = DeckFrames.wild(Rect2(Vector2.ZERO, b.size))
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(f)


## One Wild deck row at 2× (and a Standard one under it), on the training screen's table.
func _strip() -> void:
	await _open()
	m.show_training_setup()
	await process_frame
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.size = Vector2(1280, 720)
	m.add_child(bg)
	var holder := Control.new()
	holder.position = Vector2(40, 60)
	holder.scale = Vector2(2, 2)
	m.add_child(holder)
	var decks := DeckStore.load_all()
	for i in 2:
		var row := DeckTiles.DeckRow.new(decks[1 - i])
		row.position = Vector2(0, i * 80)
		row.size = Vector2(560, 64)
		holder.add_child(row)
	await _wait(1.0)
	var img := sv.get_texture().get_image()
	var k := img.get_width() / 1280.0
	img = img.get_region(Rect2i(Vector2(20, 40) * k, Vector2(1160, 330) * k))
	img.resize(1160, 330, Image.INTERPOLATE_LANCZOS)  # (the row itself at 2×)
	img.save_png(out + "/5_strip.png")
	print("saved 5_strip")
