extends SceneTree
## The skeuomorphic concepts' shots (~/ClassicHS-local/pages/concepts/skeuo/BRIEF.md): the same 12 screens and the same
## board for every variant, from the real screens, in a profile of its own. Needs a window (never the owner's
## profile, never his mouse: the window lets the mouse through; hover and drags are pushed as events).
## Usage: CHS_SHOTS=<folder> godot --path . --script res://tools/concept_shots.gd -- [shot names…]
##   (no CHS_SHOTS: "final"). Out: ~/ClassicHS-local/pages/concepts/skeuo/<folder>/<shot>.png.
##   `-- fps [match|collection]`: the frame rate (tools/fps_probe.gd).
##   `-- clip <button|card|attack>`: frames for a clip (run with --write-movie <dir>/f.png --fixed-fps 30).
## Hand hover needs one line in MatchView._track_hand_hover: `var m: Vector2 = get_meta("mouse", get_local_mouse_position())`.

## Classic (hs-eras): Jaina (secret, 7 cards in hand) against Garrosh (weapon, armor).
const SCENE := {"current": 0, "turn": 9, "seed": 4, "players": [
	{"hero": "HERO_08", "mana": 7, "max_mana": 9, "damage": 9, "secrets": ["VAN_EX1_289"],
		"hand": ["VAN_CS2_029", "VAN_CS2_024", "VAN_CS2_032", "VAN_CS2_033", "VAN_EX1_559", "VAN_CS2_023", "VAN_EX1_279"],
		"board": [{"card": "VAN_EX1_067"}, "VAN_CS2_033", "VAN_CS2_179", "VAN_EX1_559"],
		"deck": ["VAN_CS2_023", "VAN_CS2_029", "VAN_CS2_032", "VAN_EX1_279", "VAN_CS2_182", "VAN_CS2_182", "VAN_EX1_295", "VAN_CS2_022",
			"VAN_CS2_182", "VAN_CS2_029", "VAN_CS2_024", "VAN_CS2_032", "VAN_EX1_295", "VAN_CS2_022"]},
	{"hero": "HERO_01", "damage": 13, "armor": 4, "weapon": "VAN_CS2_106",
		"hand": ["VAN_CS2_108", "VAN_EX1_400", "VAN_CS2_106", "VAN_EX1_604", "VAN_CS2_182"],
		"board": ["VAN_EX1_298", {"card": "VAN_EX1_393", "damage": 1}, "VAN_EX1_110", "VAN_CS2_182"],
		"deck": ["VAN_CS2_108", "VAN_EX1_400", "VAN_CS2_106", "VAN_CS2_182", "VAN_CS2_182"]}]}
const SHOTS := ["01_library", "02_versions", "03_menu", "04_collection", "05_deckbuilder", "06_tournament", "07_match",
	"08_match_hover", "09_match_target", "10_observe", "11_victory", "12_phone"]
const BOARD_SEED := 8  # the match's board is random (§20): the same one (Classic's tavern) in every shot
const WAIT := 2.4  # animations (the turn banner) end

var variant := "current"
var out := ""
var m: Node
var eras: Pack


func _init() -> void:
	variant = OS.get_environment("CHS_SHOTS") if OS.get_environment("CHS_SHOTS") != "" else "final"
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-concept-" + variant)
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_factor = 1.0
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	# the system's own mouse and keys never reach the game (a hover from the real cursor spoiled a shot): only the
	# events this script pushes do
	DisplayServer.window_set_input_event_callback(func(_e: InputEvent): pass)
	out = OS.get_environment("HOME") + "/ClassicHS-local/pages/concepts/skeuo/" + variant
	DirAccess.make_dir_recursive_absolute(out)
	_run()


func _run() -> void:
	await _wait(0.5)
	while Rules.missing() == "loading":
		await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1 and args[0] == "fps":  # 07_match's (or the Collection's) frame rate, vsync off: tools/fps_probe.gd
		await _open()
		await load("res://tools/fps_probe.gd").run(m, args[1] if args.size() > 1 else "match")
		m.free()
		quit()
		return
	if args.size() >= 2 and args[0] == "clip":
		await _clip(args[1])
		quit()
		return
	var want: Array = SHOTS.filter(func(s): return args.is_empty() or args.has(s))
	for s in want:
		await call("_" + s.substr(3))
		await _shot(s)
	if m:
		m.free()
	print("SHOTS DONE ", variant)
	quit()


func _wait(t: float) -> void:
	await create_timer(t).timeout


func _shot(name: String) -> void:
	await _wait(WAIT)
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
	print("saved ", name)


## A fresh main screen (English, the generated art, no tracker); fake: a fake server logged in (tournaments, watching).
func _open(fake := false) -> void:
	if m:
		m.free()
		m = null
	Settings.load_settings()
	Settings.first_run = false
	Settings.data.language = "en"
	Settings.data.tracker = false
	Settings.data.reduced_fx = OS.get_environment("CHS_REDUCED") != ""  # (the "Reduced effects" setting)
	Settings.data.servers = [{"url": "ws://localhost:7441", "name": "Tavern"}] if fake else []
	Settings.save()
	Settings.apply()
	eras = null
	for p: Pack in Packs.all():
		if p.id() == "hs-eras":
			eras = p
	for s in eras.sets("art"):  # the generated art (our own pictures)
		if str(s.id).contains("gen"):
			Packs.set_choice(eras, "art", str(s.id))
	m = load("res://ui/main.tscn").instantiate()
	if fake:
		m.server_link = FakeLink.new()
	root.add_child(m)
	while m.screen == null:
		await process_frame
	if fake:
		m.server_link.dispatch({"t": "auth", "ok": true, "token": "t", "me": {"user": "anna", "tag": null, "arena": null,
			"season": "2026-12", "rank": {}}})


func _version() -> Pack:
	return eras.version_view(Packs.version(eras))


## Mouse events pushed into the window (the owner's real mouse never reaches it).
func move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	root.push_input(e)
	if m:
		for v in [m.screen, m.watch_view]:
			if v is MatchView and is_instance_valid(v):
				v.set_meta("mouse", at)


func button(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(e)


# --- the shots ---------------------------------------------------------------------------

func _library() -> void:
	await _open()
	m.show_library()


func _versions() -> void:
	m.show_versions(eras)


func _menu() -> void:
	m.enter_game(_version())
	await _wait(2.0)  # (a pack unpacked in the background may rebuild the menu once: its buttons fade in again)


func _collection() -> void:
	_deck()
	m.show_collection()
	await process_frame
	m.screen.browser.set_tab("MAGE")


func _deckbuilder() -> void:
	_deck()
	m.show_collection()
	await process_frame
	m.screen.edit_deck(0)


## The same deck in every profile: Tempo Mage, 20 cards of the Mage's template.
func _deck() -> void:
	var t: Dictionary = Decks.templates().filter(func(x): return x.deck.hero == "HERO_08").front() \
		if Decks.templates().any(func(x): return x.deck.hero == "HERO_08") else Decks.templates()[0]
	var d: Dictionary = t.deck.to_dict().merged({"name": "Tempo Mage"}, true)
	d.cards = Array(d.cards).slice(0, 20)
	DeckStore.write(DeckStore.file(), [d])


func _tournament() -> void:
	await _open(true)
	m.mode = "server"
	m.enter_game(_version())
	TournamentsView.cache = {}
	var tv: TournamentsView = m.show_tournaments(7)
	var t: Dictionary = load("res://tests/test_tournaments.gd").full("swiss", 8, {"name": "Friday Tavern Cup", "status": "running"})
	m.server_link.dispatch(JSON.parse_string(JSON.stringify({"t": "tournament", "tournament": t})))
	tv.page_tab = "overview"


func _match() -> void:
	await _open()
	m.enter_game(_version())
	await _wait(0.5)
	seed(BOARD_SEED)
	m.start_match({"scenario": SCENE}, [false, true], false)
	await _wait(2.5)  # (the weapon sheathes and the turn banner goes: the board settles)
	move(Vector2(640, 300))  # the mouse on the empty table


func _match_hover() -> void:
	var v: MatchView = m.screen
	var fan := TableLayout.hand(v.g.players[0].hand.size(), true)
	var f: Dictionary = fan[2]
	move(f.pos + Vector2(CardView.SIZE.x * f.scale / 2.0, 60))
	await _wait(0.8)
	move(f.pos + Vector2(CardView.SIZE.x * f.scale / 2.0 + 20, 40))  # (the GUI's hover follows the next motion: it turns a little)


func _match_target() -> void:
	var v: MatchView = m.screen
	move(Vector2(640, 300))
	await _wait(0.6)
	var me := v.g.players[0]
	var foe := v.g.players[1]
	var src: EntityView = v._views[me.board[1].id]
	var dst: EntityView = v._views[foe.board[1].id]
	var a := src.position + src.size * src.scale / 2.0
	var b := dst.position + dst.size * dst.scale / 2.0
	move(a)
	button(a, true)
	for i in 10:
		move(a.lerp(b, (i + 1) / 10.0))
		await process_frame


func _observe() -> void:
	button(Vector2(640, 300), false)
	await _open(true)
	m.mode = "server"
	m.enter_game(_version())
	Rules.request({"op": "new", "game": "concept_watch", "scenario": SCENE})
	seed(BOARD_SEED)
	m.server_link.dispatch({"t": "spectating", "game": "w1", "mode": "casual", "pack": Packs.active().rules_hash(),
		"players": ["Jaina", "Garrosh"], "seat": 0, "full": true, "elapsed": 425})
	var msg := FakeLink.state("w1", "concept_watch", 0)
	msg.t = "spectate_state"
	var other: Dictionary = FakeLink.state("w1", "concept_watch", 1).view.entities
	for id in other:
		if not msg.view.entities.has(id) or msg.view.entities[id].card == "":
			msg.view.entities[id] = other[id]
	m.server_link.dispatch(JSON.parse_string(JSON.stringify(msg)))
	await _wait(0.3)
	move(Vector2(640, 300))  # no card under the mouse: both hands as they lie


func _victory() -> void:
	await _match()
	await _wait(1.5)
	var v: MatchView = m.screen
	v.controller.submit({"type": "concede", "player": 1})
	await _wait(4.0)


func _phone() -> void:
	root.size = Vector2i(915, 412)
	await _match()


# --- clips (frames by the movie maker) ----------------------------------------------------

func _clip(which: String) -> void:
	match which:
		"button":  # a menu button hovered, pressed, released
			await _open()
			m.enter_game(_version())
			await _wait(1.2)
			var b: Button = _first_button(m.screen)
			var c := b.get_global_rect().get_center()
			move(c + Vector2(420, 0))
			await _wait(0.6)
			move(c)
			await _wait(1.0)
			button(c, true)
			await _wait(0.5)
			move(c + Vector2(420, 0))  # moved away and released outside: nothing happens
			button(c + Vector2(420, 0), false)
			await _wait(0.8)
			move(c)
			await _wait(0.6)
			button(c, true)
			await _wait(0.35)
			button(c, false)  # a click: the menu goes on
			await _wait(1.2)
		"card":  # a hand card hovered, dragged, played
			await _match()
			var v: MatchView = m.screen
			var fan := TableLayout.hand(v.g.players[0].hand.size(), true)
			for i in [1, 2, 3]:
				move(fan[i].pos + Vector2(CardView.SIZE.x * fan[i].scale / 2.0, 60))
				await _wait(0.7)
			var mid: Vector2 = fan[3].pos + Vector2(CardView.SIZE.x * fan[3].scale / 2.0, 60)
			for k in 60:  # the mouse wanders over the raised card: it turns towards it
				var t := k / 59.0 * TAU
				move(mid + Vector2(sin(t) * 30.0, -30.0 + sin(t * 2.0) * 25.0))
				await process_frame
			var hid: int = v.g.players[0].hand[3].id  # Water Elemental... any minion of the hand
			for e in v.g.players[0].hand:
				if e.is_minion():
					hid = e.id
			var i: int = v.g.players[0].hand.map(func(e): return e.id).find(hid)
			var a: Vector2 = fan[i].pos + Vector2(CardView.SIZE.x * fan[i].scale / 2.0, 60)
			move(a)
			await _wait(0.5)
			button(a, true)
			var b := Vector2(980, 390)
			for k in 24:
				move(a.lerp(b, (k + 1) / 24.0))
				await process_frame
			await _wait(0.3)
			button(b, false)
			move(Vector2(640, 300))
			await _wait(3.0)
		"attack":  # a minion attacks another
			await _match()
			var v: MatchView = m.screen
			var src: EntityView = v._views[v.g.players[0].board[1].id]
			var dst: EntityView = v._views[v.g.players[1].board[1].id]
			var a := src.position + src.size * src.scale / 2.0
			var b := dst.position + dst.size * dst.scale / 2.0
			move(a)
			await _wait(0.4)
			button(a, true)
			for k in 30:
				move(a.lerp(b, (k + 1) / 30.0))
				await process_frame
			await _wait(0.5)
			button(b, false)
			move(Vector2(640, 300))
			await _wait(3.5)
	if m:
		m.free()


func _first_button(n: Node) -> Button:
	for c in n.find_children("*", "Button", true, false):
		if c.is_visible_in_tree() and c.text != "" and c.size.x > 150:
			return c
	return null
