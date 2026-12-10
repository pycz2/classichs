extends SceneTree
## The pictures of the board markup page (tools/board_markup_page.py): the match of Classic (hs-eras) at version
## 25252 (The Witchwood) on that era's own board (gil's ui/board), in a profile of its own (never the owner's), and
## the same board alone. The scene: both decks empty, both hands full (10), no minions, the Hero Powers locked (not
## drawn), 10/10 mana, the history strip full, names, avatars and ranks shown. Needs a window (mouse passes through).
## Usage: godot --path . --script res://tools/board_markup_shots.gd -- <out folder> [scale]
##   Out: <out>/reference.png (the match), reference-open.png (the game menu, the emotes and the deck tracker open),
##   board.png (the board as the match draws it, nothing over it); scale 2: <name>@2x.png at 2560x1440.
##   CHS_PACKS: the folder with eras.cardpack and eras-media.cardpack (default res://packs; a worktree has none:
##   the main checkout's packs/).

const VERSION := "25252"
const ERA := "gil"  # The Witchwood: the version's own era board
const MINE := "res://packs/eras/versions/25252/decks/standard_08_mage_budgetstone_ruby_mage.json"
const THEIRS := "res://packs/eras/versions/25252/decks/standard_04_hunter_top_1_legend_hybrid_hunter.json"

var out := ""
var suffix := ""
var m: Node
var host: Viewport  # the match's viewport: the window, or (scale 2) a 2560x1440 one drawing the 1280x720 game


func _init() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-boardmarkup")
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_environment("HOME") + "/ClassicHS-local/pages/board-markup"
	var scale := int(args[1]) if args.size() > 1 else 1
	suffix = "@2x" if scale == 2 else ""
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	root.content_scale_factor = 1.0
	host = root
	if scale == 2:  # (a window that big does not fit the screen: drawn off screen)
		var vp := SubViewport.new()
		vp.size = Vector2i(2560, 1440)
		vp.size_2d_override = Vector2i(1280, 720)
		vp.size_2d_override_stretch = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		host = vp
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	DisplayServer.window_set_input_event_callback(func(_e: InputEvent): pass)
	var dir := OS.get_environment("CHS_PACKS")
	if dir == "":
		dir = ProjectSettings.globalize_path("res://packs")
	Packs.builtin_files = [dir + "/eras.cardpack", dir + "/eras-media.cardpack"]
	_run()


func _wait(t: float) -> void:
	await create_timer(t).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := host.get_texture().get_image()
	img.save_png(out + "/" + name + suffix + ".png")
	print("saved ", name, suffix, " ", img.get_size())


func _hand(path: String) -> Array:
	var cards: Array = JSON.parse_string(FileAccess.get_file_as_string(path)).cards
	var hand := []
	for c in cards:  # ten different cards (a full hand)
		if not hand.has(c) and hand.size() < 10:
			hand.append(c)
	return hand


func _run() -> void:
	await _wait(0.5)
	while Rules.missing() == "loading":
		await process_frame
	Settings.load_settings()
	Settings.first_run = false
	Settings.data.language = "en"
	Settings.data.tracker = false
	Settings.data.card_back = "tide"
	Settings.data.servers = []
	Settings.save()
	Settings.apply()
	var eras: Pack = null
	for p: Pack in Packs.all():
		if p.id() == "hs-eras":
			eras = p
	if eras == null:
		push_error("no hs-eras pack: set CHS_PACKS")
		quit(1)
		return
	m = load("res://ui/main.tscn").instantiate()
	host.add_child(m)
	while m.screen == null:
		await process_frame
	m.enter_game(eras.version_view(VERSION))
	await _wait(1.0)
	var player := {"mana": 10, "max_mana": 10, "deck": [], "board": [], "hero_power_locked": true}
	var scene := {"current": 0, "turn": 14, "seed": 4, "players": [
		player.merged({"hero": "HERO_08", "hand": _hand(MINE)}),
		player.merged({"hero": "HERO_05", "hand": _hand(THEIRS)})]}
	var v: MatchView = m.start_match({"scenario": scene}, [false, true], false)
	v.set_meta("mouse", Vector2(640, 300))  # (the hand's hover follows this, not the real cursor)
	await _wait(3.0)  # the turn banner goes, the cards settle
	# the era's own board (Packs.board picks among the eras up to the version's: the gil one)
	var boards := []
	for e: Pack in Packs.era_views():
		var f := e.find("ui", "board", Pack.IMAGE_EXT)
		if f != "" and not boards.has(Packs.stored(e, f)):
			boards.append(Packs.stored(e, f))
	var pick := -1
	for i in boards.size():
		if str(boards[i]).contains("/" + ERA + "/") or str(boards[i]).contains(ERA + "/ui/board"):
			pick = i
	print("boards: ", boards, " pick ", pick)
	if pick < 0:
		pick = boards.size() - 1  # (the last: the version's own era)
	v.board_pick = pick
	(v.find_child("Board", false, false) as TextureRect).texture = Packs.board(Palette.shell_picture(), false, pick)
	print("board: ", boards[pick])
	v.player_names = ["Ruslan", "Innkeeper"]
	v.player_avatars = [Avatar.LIST[0], Avatar.LIST[1]]
	v.player_ranks = [{"rank": 5}, {"rank": 0, "legend": 120}]
	v.refresh()
	await _wait(1.0)
	_fill_history(v)  # (after the last layout: a layout draws the strip from the game's own history)
	await _shot("reference")
	v.find_child("GameMenu", true, false).visible = true
	v.find_child("EmoteWheel", true, false).visible = true
	v._tracker.visible = true
	v._tracker.slide(true)
	await _wait(1.0)
	_fill_history(v)
	await _shot("reference-open")
	# the board alone: the table's colour, the board and its lamp, nothing else of the match or the screen
	for c in root.get_children() + host.get_children() + m.get_children():  # (the report button: a layer of its own)
		if (c is CanvasItem or c is CanvasLayer) and c != v and c != m and c != host:
			c.visible = false
	for c in v.get_children():
		if c is CanvasItem:
			c.visible = c.get_index() <= 2 and not (c is Fuse)  # bg, Board, the lamp
	await _wait(0.3)
	await _shot("board")
	m.free()
	print("SHOTS DONE")
	quit()


## The strip full: two turns of five moves each (the most it shows with two turn lines), the own hand's cards.
func _fill_history(v: MatchView) -> void:
	var ids: Array = v.g.players[0].hand.map(func(e): return e.id)
	var hist := []
	for i in 10:
		var p := 0 if i < 5 else 1
		hist.append({"player": p, "turn": 12 + p, "action": {"type": "play", "entity": ids[i % ids.size()]}, "events": []})
	v.g.history = hist
	v._strip.update_from(v.g, 0)
