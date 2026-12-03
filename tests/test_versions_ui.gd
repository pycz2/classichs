extends TestCase
## A pack with versions in the games library (game/versions.gd, ui/versions_view.gd): the version shown and chosen,
## the versions by era, and Compare versions: every card that differs between two versions, drawn as in each.

const ERAS := "res://packs/eras.cardpack"  # Classic, built in (tools/build_packs.sh; ./run_tests.sh builds it)


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## Hearthstone 2014–2019 straight from its file (not installed), with its media extension (its pictures).
func _eras() -> Pack:
	var p := Pack.open(ProjectSettings.globalize_path(ERAS), "imported")
	check(p != null, ERAS + " (tools/build_packs.sh)")
	if p:
		p.extensions = [Pack.open(ProjectSettings.globalize_path("res://packs/eras-media.cardpack"), "imported")]
	return p


## Classic as the library lists it (built in).
func _installed() -> Pack:
	var l := Packs.all().filter(func(p: Pack): return p.id() == "hs-eras")
	check(not l.is_empty(), "Classic is built in")
	return l[0] if not l.is_empty() else null


## A version of the test: 6485 with one card taken out and a new collectible one.
func _test_version(p: Pack) -> Pack:
	var b := p.version_view("6485")
	var cards: Array = b.cards().duplicate(true).filter(func(c): return c.id != "VAN_EX1_009")  # Angry Chicken
	var yeti: Dictionary = cards.filter(func(c): return c.id == "VAN_CS2_182")[0].duplicate()
	yeti.id = "TEST_NEW"
	cards.append(yeti)
	b._json["cards.json"] = cards
	var en: Dictionary = b.locale("en").duplicate(true)
	en.cards["TEST_NEW"] = {"name": "Test Yeti", "text": ""}
	en.cards["VAN_EX1_116"].text = "[x]" + en.cards["VAN_EX1_116"].text.replace(". ", ".\n  ")  # (only its line breaks)
	# (only its markup: bold and italics, non-breaking spaces, no final period)
	var archer: String = en.cards["VAN_CS2_189"].text
	en.cards["VAN_CS2_189"].text = "<i>" + archer.replace("<b>", "").replace("</b>", "").replace(" ", "\u00a0").trim_suffix(".").replace("Deal", "<b>Deal</b>") + "</i>"
	b._json["locales/en.json"] = en
	return b


func test_the_diff_of_6024_and_6485_is_leeroy_jenkins_and_starving_buzzard() -> void:
	var p := _eras()
	if p == null:
		return
	var d := Versions.diff(p.version_view("6024"), p.version_view("6485"), "en")
	var stats: Array = d.changed.filter(func(c): return c.fields != ["text"])
	eq(stats.map(func(c): return [c.id, c.fields]), [["VAN_EX1_116", ["cost"]],
		["VAN_CS2_237", ["cost", "attack", "health"]]], "Leeroy Jenkins and Starving Buzzard; the rest only the build's texts")
	# the texts are the player's language: the English one of Starving Buzzard stayed, the Italian one changed
	var it: Array = Versions.diff(p.version_view("6024"), p.version_view("6485"), "it").changed
	eq(it.filter(func(c): return c.id == "VAN_CS2_237").map(func(c): return c.fields),
		[["cost", "attack", "health", "text"]], "in Italian Starving Buzzard's text changed too")
	var leeroy: Dictionary = stats[0]
	eq([leeroy.a.cost, leeroy.b.cost], [4.0, 5.0], "Leeroy Jenkins: cost 4 -> 5")
	eq([d.added, d.removed], [[], []], "no card added or removed")
	eq(Versions.diff(p.version_view("6485"), p.version_view("6485")).changed, [], "a version is itself")
	eq(Versions.label(p, "6485"), "Leeroy Jenkins and Starving Buzzard nerfed, 2014-09-22", "a version's name and date")
	var eras := Versions.eras(p)
	eq(eras.filter(func(e): return e.id == "naxx").map(func(e): return [e.id, e.name, e.from, e.to, e.versions.size()]),
		[["naxx", "Curse of Naxxramas", "2014-07-22", "2014-09-22", 2]], "the versions by era (the other eras' versions come and go)")
	p.close()


func test_texts_are_compared_without_their_markup() -> void:
	var t := "<b>Battlecry:</b> Deal 1 damage."
	for same in ["Battlecry: Deal 1 damage", "[x]<b>Battlecry:</b>\nDeal\u00a01\u202fdamage.", "<i>Battlecry:  Deal 1 damage.</i> ",
			"Battlecry:\u2009Deal 1\u2007damage."]:
		eq(Versions.plain(same), Versions.plain(t), "the same text: " + same.c_escape())
	eq(Versions.plain(t), "Battlecry: Deal 1 damage", "as plain text")
	check(Versions.plain("Deal 2 damage.") != Versions.plain(t), "another text differs")
	eq(Versions.plain("Costs $3 (#2)."), "Costs $3 (#2)", "numbers kept")


func test_added_and_removed_cards() -> void:
	var p := _eras()
	if p == null:
		return
	var d := Versions.diff(p.version_view("6485"), _test_version(p), "en")
	eq(d.added.map(func(c): return c.id), ["TEST_NEW"], "the new card")
	eq(d.removed.map(func(c): return c.id), ["VAN_EX1_009"], "the card taken out")
	eq(d.changed, [], "nothing else (new line breaks or markup of a text are no change)")
	var back := Versions.diff(_test_version(p), p.version_view("6485"), "en")
	eq([back.added.map(func(c): return c.id), back.removed.map(func(c): return c.id)], [["VAN_EX1_009"], ["TEST_NEW"]],
		"the other way round")
	var v := VersionsView.new()
	v.pack = p
	root().add_child(v)
	v.compare(p.version_view("6485"), _test_version(p))
	eq((v.find_child("Summary", true, false) as Label).text, "0 changed, 1 added, 1 removed", "the summary")
	check(v.find_child("Added_TEST_NEW", true, false) != null and v.find_child("Removed_VAN_EX1_009", true, false) != null,
		"the sections show the cards")
	v.free()
	p.close()


func _press(parent: Node, button_name: String) -> void:
	var b := parent.find_child(button_name, true, false) as Button
	check(b != null and b.is_visible_in_tree() and not b.disabled, button_name + " shown")
	if b:
		b.pressed.emit()


## The library -> the game's Versions (by era) -> Play this version: a game of its own (its menu, its look, no other
## version to switch to); Leave the game: the Versions again (Compare versions there); Back: the library.
func test_a_version_is_entered_from_the_versions_screen() -> void:
	var p := _installed()
	if p == null:
		return
	var m: Node = load("res://ui/main.tscn").instantiate()
	root().add_child(m)
	var g: GamesView = m.show_library()
	g.select(p)
	for n in ["VersionName", "ChooseVersion", "CompareVersions", "FormatSlot"]:
		check(g.find_child(n, true, false) == null, "no version line or choice in the library: " + n)
	_press(g, "Activate")
	var v := m.screen as VersionsView
	check(v != null, "the game opens its versions")
	if v == null:
		m.free()
		return
	eq([v.page, (v.find_child("Title", true, false) as Label).text], ["choose", "Versions"], "the Versions screen")
	eq((v.find_child("Era_naxx", true, false) as Label).text, "Curse of Naxxramas", "versions by era")
	check(Packs.shell, "the client's own look until a version is entered")
	check(v.find_child("Version_" + p.default_version(), true, false).chosen, "the last played one chosen (none yet: the default)")
	_press(v, "Version_6024")
	check(v.find_child("Version_6024", true, false).chosen and not v.find_child("Version_" + p.default_version(), true, false).chosen,
		"the one pressed is chosen")
	eq(Packs.version(p), p.default_version(), "nothing played before Play")
	_press(v, "PlayVersion")
	var menu := m.screen as MainMenu
	check(menu != null and not Packs.shell, "Play this version: its menu, in its look")
	eq([Packs.active().whole(), Packs.active().version_id, Packs.look()], [p, "6024", Packs.active()], "the version is the active game")
	eq(Settings.data.pack_versions.get(p.id()), "6024", "remembered")
	if menu:
		eq((menu.find_child("GameVersion", true, false) as Label).text, "Curse of Naxxramas, 2014-07-22", "the menu names it")
		for b in menu.find_children("*", "Button", true, false):
			check(not str(b.name).contains("Version") or b.name == "Version", "no version to switch to inside: " + b.name)
		_press(menu, "LeaveTheGame")
	v = m.screen as VersionsView
	check(v != null and v.find_child("Version_6024", true, false).chosen, "leaving the version: the Versions, it chosen")
	_press(v, "Compare")
	eq([v.mode, v.pair()], ["compare", ["5314", "6024"]], "Compare versions: the one before the chosen one and it")
	_press(v, "ShowDifferences")
	eq([v.page, v.a.version_id, v.b.version_id], ["compare", "5314", "6024"], "their differences")
	_press(v, "ToLater")
	eq(v.b.version_id, "6485", "an end moved")
	_press(v, "Back")
	eq([m.screen, v.page, v.mode], [v, "choose", "compare"], "Back: the Versions, still comparing")
	_press(v, "Back")
	eq([m.screen, v.mode], [v, "play"], "Back: play mode")
	_press(v, "Back")
	check(m.screen is GamesView, "Back: the library")
	m.free()
	Packs.set_active(Packs.all()[0])
	Settings.data.pack_versions.erase(p.id())


## Decks are kept per version (decks.<pack id>.<version>.json); the old Classic decks (decks.json) are copied once
## into 5314, the old file kept.
func test_decks_per_version_and_the_old_classic_decks() -> void:
	var p := _installed()
	if p == null:
		return
	var before := FileAccess.get_file_as_string(DeckStore.path)  # (the other tests' Classic decks)
	DeckStore.write(DeckStore.path, [{"name": "My old Classic deck", "hero": "HERO_08", "cards": []}])
	var v5314 := p.version_view("5314")
	var v6024 := p.version_view("6024")
	eq(DeckStore.key(v5314), p.id() + ".5314", "a version's key")
	eq(DeckStore.file(DeckStore.key(v6024)), "%s.%s.6024.json" % [DeckStore.path.get_basename(), p.id()], "its own file")
	DirAccess.remove_absolute(DeckStore.file(DeckStore.key(v5314)))
	DirAccess.remove_absolute(DeckStore.file(DeckStore.key(v6024)))
	Packs.set_active(v5314)
	eq(DeckStore.load_all().map(func(d): return d.name), ["My old Classic deck"], "5314 starts with the old Classic decks")
	check(FileAccess.file_exists(DeckStore.path), "the old file stays")
	DeckStore.save_all([])
	eq(DeckStore.load_all().size(), 0, "deleted there: not copied again")
	Packs.set_active(v6024)
	eq(DeckStore.load_all().size(), 0, "another version: its own decks")
	var d := Deck.new()
	d.name = "Naxx deck"
	d.hero = "HERO_08"
	DeckStore.save_all([d])
	eq([DeckStore.count_local(DeckStore.key(v6024)), DeckStore.count_local(DeckStore.key(v5314))], [1, 0], "kept apart")
	eq(DeckStore.load_local().map(func(x): return x.name), ["Naxx deck"], "the active version's")
	Packs.set_active(Packs.all()[0])
	eq(DeckStore.load_all().map(func(x): return x.name), ["My old Classic deck"], "the old Classic pack keeps its file")
	for k in [DeckStore.key(v5314), DeckStore.key(v6024)]:
		DirAccess.remove_absolute(DeckStore.file(k))
	var f := FileAccess.open(DeckStore.path, FileAccess.WRITE)
	f.store_string(before)
	f.close()
	Settings.data.pack_versions.erase(p.id())


## A deck code brings only the cards of the version played (a Naxxramas card is not in 5314).
func test_a_deck_code_is_read_with_the_versions_cards() -> void:
	var p := _installed()
	if p == null:
		return
	Packs.set_active(p.version_view("6024"))
	var d := Deck.new()
	d.hero = "HERO_08"
	for id in ["FP1_001", "FP1_001", "VAN_CS2_182", "VAN_CS2_182"]:  # Zombie Chow (Naxxramas), Chillwind Yeti
		d.cards.append(id)
	for id in Decks.basic("MAGE").slice(0, 26):
		d.cards.append(id)
	var code := DeckCode.encode(d)
	eq(DeckCode.decode(code).error, "", "6024 has Zombie Chow")
	Packs.set_active(p.version_view("5314"))
	check(DeckCode.decode(code).error != "", "5314 has not: " + str(DeckCode.decode(code).error))
	Packs.set_active(Packs.all()[0])
	Settings.data.pack_versions.erase(p.id())


## Through a server: its game -> the Versions -> Play this version -> its menu and lobby (Standard and Wild where it
## has both, no version to choose); leaving it: the Versions; Back: the server's home.
func test_a_version_through_a_server() -> void:
	var p := _installed()
	if p == null:
		return
	var two := ""
	for x in p.versions():
		if x.get("formats", []).size() > 1:
			two = str(x.id)
	Settings.data.servers = [{"id": "ws://a.test:7377", "url": "ws://a.test:7377", "name": "Alpha"}]
	Settings.save()
	var m: Node = load("res://ui/main.tscn").instantiate()
	var l := FakeLink.new()
	l.url = "ws://a.test:7377"
	m.server_links.append(l)
	root().add_child(m)
	m.show_connections()
	m.open_connection("ws://a.test:7377")
	l.dispatch({"t": "auth", "ok": true, "token": "tok", "me": {"user": "anna", "tag": null, "arena": null, "season": "2026-10",
		"rank": {"rank": 25.0, "stars": 1.0, "streak": 1.0, "legend": null}}})
	var entry := {"id": p.id(), "name": p.manifest.name, "version": p.version(), "rules_hash": p.rules_hash(),
		"content_hash": Packs.content_hash(p), "size": p.size,
		"versions": p.versions().map(func(x): return {"id": x.id, "rules_hash": x.rules_hash})}
	for msg in [{"t": "chats", "list": []}, {"t": "packs", "server": [entry], "mine": []}, {"t": "decks", "list": []}]:
		l.dispatch(msg)
	check(m.screen is ServerHome, "the server's home")
	var row: Node = m.screen.find_child("Game_" + p.id(), true, false)
	check(row != null, "the game on the server")
	if row == null:
		m.free()
		return
	_press(row, "Play")
	var v := m.screen as VersionsView
	check(v != null, "its Versions")
	if v == null:
		m.free()
		return
	_press(v, "Version_" + two)
	_press(v, "PlayVersion")
	check(m.screen is MainMenu and m.screen.through_server, "the version's menu, through the server")
	eq(Packs.active().version_id, two, "that version")
	eq(DeckStore.link, l, "its decks are the server's")
	m.show_game_menu("multi")
	_press(m.screen, "Play")
	var s := m.screen as ServerView
	check(s != null and s.stage == "lobby", "its lobby")
	if s:
		check(s.find_child("Version", true, false) == null, "no version to choose there")
		check(s.find_child("Format_standard", true, false) != null and s.find_child("Format_wild", true, false) != null, "Standard and Wild")
		_press(s, "Back")
	m.show_game_menu()
	_press(m.screen, "LeaveTheGame")
	check(m.screen is VersionsView, "leaving: the Versions")
	_press(m.screen, "Back")
	check(m.screen is ServerHome, "Back: the server's home")
	m.free()
	Packs.set_active(Packs.all()[0])
	Settings.data.pack_versions.erase(p.id())
	Settings.data.servers = []
	Settings.save()


## The server's decks of a game with versions: each version shows its own (the deck's `version`).
func test_server_decks_per_version() -> void:
	var p := _installed()
	if p == null:
		return
	var l := FakeLink.new()
	l.url = "ws://a.test:7377"
	l.decks = [{"id": 1, "pack": p.id(), "version": "5314", "name": "Old", "hero": "HERO_08", "cards": [], "updated": 1},
		{"id": 2, "pack": p.id(), "version": "6024", "name": "Naxx", "hero": "HERO_08", "cards": [], "updated": 1}]
	eq(l.decks_of(p.version_view("6024")).map(func(d): return d.name), ["Naxx"], "6024's")
	eq(l.decks_of(p.version_view("5314")).map(func(d): return d.name), ["Old"], "5314's")
	l.free()


func test_compare_versions_lists_filters_and_goes_back() -> void:
	var p := _eras()
	if p == null:
		return
	Settings.data.pack_versions = {"hs-eras": "6485"}
	var v := VersionsView.new()
	v.pack = p
	root().add_child(v)
	_press(v, "Compare")
	_press(v, "ShowDifferences")
	eq([v.a.version_id, v.b.version_id], ["6024", "6485"], "the previous version and the chosen one")
	var n: int = Versions.diff(p.version_view("6024"), p.version_view("6485"), "en").changed.size()
	eq((v.find_child("Summary", true, false) as Label).text, "%d changed, 0 added, 0 removed" % n, "the summary")
	var leeroy: Control = v.find_child("Change_VAN_EX1_116", true, false)
	check(leeroy != null, "Leeroy Jenkins' row")
	if leeroy:
		var old: CardView = leeroy.find_child("Old", true, false)
		var new: CardView = leeroy.find_child("New", true, false)
		eq([old.pack.version_id, new.pack.version_id], ["6024", "6485"], "each card as in its version")
		CardDb.begin(new.pack)
		eq(CardDb.card("VAN_EX1_116").cost, 5, "drawn from 6485")
		check(Art.texture("FP1_001") != null, "with its pack's pictures (a Naxxramas card)")
		CardDb.end()
		eq([CardDb.card("VAN_EX1_116").cost, CardDb.has("FP1_001")], [4, false], "the active pack's cards stay (Classic)")
		eq(old.get_child(0).fields, ["cost"], "its cost marked")
	var field := (v.find_child("FieldFilter", true, false) as MenuButton).get_popup()
	field.id_pressed.emit(10 + VersionsView.KINDS.find("attack"))
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_CS2_237"], "only the Attack changes")
	field.id_pressed.emit(0)
	var search: LineEdit = v.find_child("Search", true, false)
	search.text_changed.emit("leeroy")
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_EX1_116"], "found by name")
	search.text_changed.emit("")
	(v.find_child("Class_HUNTER", true, false) as Button).button_pressed = true
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_CS2_237"], "a class")
	var bk := v.find_child("Back", true, false) as Button
	check(bk.text == "" and bk.get_node_or_null("Icon") is IconView, "Back: the icon set's icon (Icons.button)")
	bk.pressed.emit()
	eq(v.page, "choose", "Back: the version choice")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()


## Hundreds of changes (every card's cost): only the rows in view are made; scrolling makes the others.
func test_a_long_diff_makes_only_the_rows_in_view() -> void:
	var p := _eras()
	if p == null:
		return
	var b := p.version_view("6485")
	var cards: Array = b.cards().duplicate(true)
	for c in cards:
		c.cost = int(c.get("cost", 0)) + 1
	b._json["cards.json"] = cards
	var v := VersionsView.new()
	v.pack = p
	root().add_child(v)
	v.compare(p.version_view("6485"), b)
	eq(v.shown().changed.size(), cards.size(), "every card changed")
	var rows: Control = v.find_child("Rows", true, false)
	check(rows.get_child_count() < 12, "only the rows in view: %d" % rows.get_child_count())
	var scroll: ScrollContainer = v.find_child("DiffList", true, false)
	for i in 2:  # (the list takes its size)
		await (Engine.get_main_loop() as SceneTree).process_frame
	scroll.scroll_vertical = int(rows.custom_minimum_size.y)
	v._fill_rows()
	var last: Dictionary = v.shown().changed[-1]
	check(v.find_child("Change_" + last.id, true, false) != null, "the last one after scrolling")
	check(rows.get_child_count() < 12, "and the first ones are gone")
	v.free()
	p.close()


## The screens at the game's size and a phone's (the whole game in view), with no errors.
func test_the_screens_at_desktop_and_phone_sizes() -> void:
	var p := _installed()
	if p == null:
		return
	var was := TouchInput.phone
	var size0 := root().size
	for phone in [false, true]:
		TouchInput.phone = phone
		var m: Node = load("res://ui/main.tscn").instantiate()
		root().add_child(m)
		for size in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(2484, 1116), Vector2i(2440, 2268)]:
			root().size = size
			var v: VersionsView = m.show_versions(p)
			eq(v.size, Vector2(1280, 720), "the Versions fill the screen at %s" % size)
			var play := v.find_child("PlayVersion", true, false) as Button
			check(play != null and Rect2(Vector2.ZERO, v.size).encloses(play.get_rect()), "Play this version in view at %s" % size)
			await (Engine.get_main_loop() as SceneTree).process_frame
			for t in ["Timeline", "VersionList", "FavouritesOnly", "Compare", "History", "Back"]:
				var c := v.find_child(t, true, false) as Control
				check(c != null and v.get_global_rect().encloses(c.get_global_rect()), "%s in view at %s" % [t, size])
			(v.find_child("Compare", true, false) as Button).pressed.emit()
			(v.find_child("ShowDifferences", true, false) as Button).pressed.emit()
			check((v.find_child("Summary", true, false) as Label).text.contains(" changed, "), "the comparison at %s" % size)
			await (Engine.get_main_loop() as SceneTree).process_frame
			for t in ["FromEarlier", "FromLater", "ToEarlier", "ToLater", "FieldFilter", "ClassFilter", "Search", "Summary"]:
				var c := v.find_child(t, true, false) as Control
				check(c != null and v.get_global_rect().encloses(c.get_global_rect()), "%s in view at %s" % [t, size])
		m.free()
	root().size = size0
	TouchInput.phone = was


static func _frame() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame


func _view(p: Pack, vid := "6485") -> VersionsView:
	Settings.data.pack_versions = {"hs-eras": vid}
	var v := VersionsView.new()
	v.pack = p
	root().add_child(v)
	return v


func _ids(v: VersionsView) -> Array:
	return v.find_children("Version_*", "Button", true, false).map(func(r): return r.id)


## A star on each version marks it a favourite (kept on this device per pack and version); Favourites only shows
## only them (the list, the timeline, compare mode and its moves), and says how to mark one when there are none.
func test_favourite_versions_and_favourites_only() -> void:
	var p := _eras()
	if p == null:
		return
	Settings.data.favourite_versions = {}
	var v := _view(p)
	var row: VersionsView.VersionRow = v.find_child("Version_6024", true, false)
	check(not row.favourite, "none at first")
	row.star.pressed.emit()
	(v.find_child("Version_7234", true, false) as VersionsView.VersionRow).star.pressed.emit()
	eq(Versions.favourites(p), ["6024", "7234"], "marked, oldest first")
	Settings.load_settings()
	eq(Settings.data.favourite_versions, {"hs-eras": ["6024", "7234"]}, "kept on the device per pack and version")
	var tl: VersionsView.Timeline = v.find_child("Timeline", true, false)
	eq(tl.dots.filter(func(d): return d.fav).map(func(d): return d.id), ["6024", "7234"], "the timeline marks them")
	_press(v, "FavouritesOnly")
	eq(_ids(v), ["6024", "7234"], "Favourites only: only they")
	tl = v.find_child("Timeline", true, false)
	eq(tl.dots.filter(func(d): return d.on).map(func(d): return d.id), ["6024", "7234"], "only they on the timeline")
	check((v.find_child("FavouritesOnly", true, false) as Button).button_pressed, "the filter shown on")
	_press(v, "Compare")
	eq([v.mode, _ids(v)], ["compare", ["6024", "7234"]], "with compare mode")
	_press(v, "Version_7234")
	_press(v, "Version_6024")
	_press(v, "ShowDifferences")
	eq([v.a.version_id, v.b.version_id], ["6024", "7234"], "two favourites compared")
	check(not v.can_move(0, 1) and not v.can_move(1, -1), "adjacent among the favourites")
	check(not v.can_move(0, -1) and not v.can_move(1, 1), "the first and the last favourite")
	_press(v, "Back")
	_press(v, "Back")
	eq([v.mode, v.only_favourites], ["play", true], "play mode, the filter kept")
	(v.find_child("Version_6024", true, false) as VersionsView.VersionRow).star.pressed.emit()
	eq(_ids(v), ["7234"], "unmarked: gone from the list")
	(v.find_child("Version_7234", true, false) as VersionsView.VersionRow).star.pressed.emit()
	eq(_ids(v), [], "none left")
	check(v.find_child("NoFavourites", true, false) != null, "it says how to mark one")
	_press(v, "FavouritesOnly")
	eq(_ids(v).size(), p.versions().size(), "the filter off: every version")
	v.free()
	Settings.data.favourite_versions = {}
	Settings.data.pack_versions.erase("hs-eras")
	Settings.save()
	p.close()


## Compare mode: clicks pick two versions in a ring (a third drops the first chosen, a fourth the second), Show the
## differences opens them, the older always on the left; buttons move each end until the two are adjacent or at the
## first or last version.
func test_compare_mode_picks_two_in_a_ring_older_left_and_moves_each_end() -> void:
	var p := _eras()
	if p == null:
		return
	var v := _view(p)
	_press(v, "Compare")
	eq([v.mode, v.pair()], ["compare", ["6024", "6485"]], "starts with the version before the chosen one and it")
	check(v.find_child("PlayVersion", true, false) == null, "no Play this version")
	eq((v.find_child("ShowDifferences", true, false) as Button).text, "Show the differences", "Show the differences instead")
	_press(v, "Version_7234")
	eq(v.pair(), ["6485", "7234"], "a third click drops the first chosen")
	_press(v, "Version_4944")
	eq(v.pair(), ["4944", "7234"], "a fourth the second")
	eq(v.find_children("Version_*", "Button", true, false).filter(func(r): return r.chosen).map(func(r): return r.id),
		["4944", "7234"], "the rows show them")
	var tl: VersionsView.Timeline = v.find_child("Timeline", true, false)
	eq([tl.marks, tl.span], [["7234", "4944"], true], "the timeline: both and the time between them")
	_press(v, "Version_4944")
	eq(v.pair(), ["7234"], "a chosen one clicked again: dropped")
	check((v.find_child("ShowDifferences", true, false) as Button).disabled, "one is not enough")
	_press(v, "Version_5314")
	eq(v.page, "choose", "the differences open only on the button")
	_press(v, "ShowDifferences")
	eq([v.page, v.a.version_id, v.b.version_id], ["compare", "5314", "7234"], "the older on the left, though clicked last")
	eq([(v.find_child("From", true, false) as Label).text, (v.find_child("To", true, false) as Label).text],
		[Versions.label(p, "5314"), Versions.label(p, "7234")], "named")
	_press(v, "FromEarlier")
	eq(v.a.version_id, "4944", "the older end one earlier")
	check((v.find_child("FromEarlier", true, false) as Button).disabled, "the first version: no earlier")
	_press(v, "ToEarlier")
	_press(v, "ToEarlier")
	_press(v, "ToEarlier")
	eq(v.b.version_id, "5314", "the newer end one earlier, three times")
	check((v.find_child("ToEarlier", true, false) as Button).disabled and (v.find_child("FromLater", true, false) as Button).disabled,
		"adjacent: no narrower")
	_press(v, "ToLater")
	_press(v, "FromLater")
	eq([v.a.version_id, v.b.version_id], ["5314", "6024"], "each end later")
	var ids := v.all_ids()
	v.compare(v.view(ids[-2]), v.view(ids[-1]))
	check((v.find_child("ToLater", true, false) as Button).disabled, "the last version: no later")
	_press(v, "Back")
	eq([v.page, v.mode, v.picks], ["choose", "compare", ["7234", "5314"]], "Back: the list, the two still chosen")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()


## History mode: one version picked, Compare shows it and the next one; buttons step the pair back and forth.
func test_history_mode_steps_through_pairs() -> void:
	var p := _eras()
	if p == null:
		return
	var v := _view(p)
	_press(v, "History")
	eq(v.mode, "history", "history mode")
	_press(v, "Version_6024")
	_press(v, "ComparePair")
	eq([v.page, v.a.version_id, v.b.version_id], ["compare", "6024", "6485"], "it and the next one")
	eq((v.find_child("Title", true, false) as Label).text, "History of changes", "named")
	check(v.find_child("FromEarlier", true, false) == null and v.find_child("ToLater", true, false) == null, "the pair moves as one")
	_press(v, "PairLater")
	eq([v.a.version_id, v.b.version_id], ["6485", "7234"], "the next pair")
	_press(v, "PairEarlier")
	_press(v, "PairEarlier")
	_press(v, "PairEarlier")
	eq([v.a.version_id, v.b.version_id], ["4944", "5314"], "back to the first pair")
	check((v.find_child("PairEarlier", true, false) as Button).disabled, "nothing before the first")
	_press(v, "Back")
	_press(v, "Version_" + v.all_ids()[-1])
	check((v.find_child("ComparePair", true, false) as Button).disabled, "the last version has no next one")
	_press(v, "Back")
	eq(v.mode, "play", "Back: play mode")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()


## The kinds of change are checkboxes (any of them), with Gameplay changes only (cost, stats, what a card does; not
## its wording); the class filter is class crests (any of them); moving an end keeps the filters.
func test_change_filters_are_checkboxes_with_gameplay_changes_only() -> void:
	var p := _eras()
	if p == null:
		return
	var v := _view(p)
	v.mode = "compare"
	v.compare(v.view("6024"), v.view("6485"))
	var kinds := v.find_child("FieldFilter", true, false) as MenuButton
	var menu := kinds.get_popup()
	eq(kinds.text, "All changes", "every change at first")
	check(v.shown().changed.size() > 2, "with the texts' new wording")
	menu.id_pressed.emit(1)
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_EX1_116", "VAN_CS2_237"], "Gameplay changes only: Leeroy and Buzzard")
	eq(kinds.text, "Gameplay changes only", "named")
	check(menu.is_item_checked(menu.get_item_index(10 + VersionsView.KINDS.find("cost"))), "its kinds checked")
	menu.id_pressed.emit(0)
	menu.id_pressed.emit(10 + VersionsView.KINDS.find("attack"))
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_CS2_237"], "Attack")
	menu.id_pressed.emit(10 + VersionsView.KINDS.find("cost"))
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_EX1_116", "VAN_CS2_237"], "Attack and Cost")
	eq(kinds.text, "Cost, Attack", "both named")
	check(v.find_child("Class_HUNTER", true, false) != null and v.find_child("Class_NEUTRAL", true, false) != null,
		"the classes of the changes as crests")
	(v.find_child("Class_HUNTER", true, false) as Button).button_pressed = true
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_CS2_237"], "Hunter")
	check((v.find_child("Class_NEUTRAL", true, false) as Control).modulate.a < 1.0, "the other crests dimmed")
	(v.find_child("Class_NEUTRAL", true, false) as Button).button_pressed = true
	eq(v.shown().changed.map(func(c): return c.id), ["VAN_EX1_116", "VAN_CS2_237"], "Hunter and neutral")
	v.move(0, -1)
	eq([v.a.version_id, (v.find_child("FieldFilter", true, false) as MenuButton).text], ["5314", "Cost, Attack"], "moved, the filters kept")
	check((v.find_child("Class_HUNTER", true, false) as Button).button_pressed, "the classes kept")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()


## Each era's versions are over that era's own background (its menu picture in the game).
func test_each_era_has_its_own_background() -> void:
	var p := _eras()
	if p == null:
		return
	var v := _view(p)
	var pics := {}
	for era in ["classic", "naxx", "gvg"]:
		var box: Control = v.find_child("EraBox_" + era, true, false)
		var pic: TextureRect = box.find_child("EraPicture", true, false) if box else null
		check(pic != null and pic.texture != null, era + ": a background")
		if pic and pic.texture:
			pics[era] = pic.texture.get_image().get_data()
	eq(pics.size(), 3, "three")
	check(pics.get("classic") != pics.get("naxx") and pics.get("naxx") != pics.get("gvg"), "each its own")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()


## The timeline: a dot per version from the first date to the last (hover: its name and date), the chosen one
## marked; a click on a dot picks it; a window shows the versions the list shows, follows the scrolling, and
## dragging it scrolls the list.
func test_the_timeline() -> void:
	var p := _eras()
	if p == null:
		return
	var v := _view(p, "4944")
	var tl: VersionsView.Timeline = v.find_child("Timeline", true, false)
	eq(tl.dots.map(func(d): return d.id), v.all_ids(), "a dot per version")
	eq(tl.marks, ["4944"], "the chosen one marked")
	var places := tl.places()
	check(places[0].x < places[-1].x and places[0].x >= 0 and places[-1].x <= tl.size.x, "first to last, in time")
	var i := v.all_ids().find("7234")
	eq(tl._get_tooltip(places[i]), Versions.label(p, "7234"), "hover: its name and date")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = places[i]
	tl._gui_input(click)
	eq([v.chosen, tl.marks], ["7234", ["7234"]], "a click on a dot picks it")
	for k in 3:
		await _frame()
	var list: ScrollContainer = v.find_child("VersionList", true, false)
	list.scroll_vertical = 0
	v._update_window()
	var top := tl.window
	check(top.x == VersionsView.Timeline.day("2014-03-11") and top.y > top.x, "the window: the first versions (%s)" % top)
	tl.dragged.emit(VersionsView.Timeline.day("2017-01-01"))
	check(list.scroll_vertical > 0 and tl.window.x > top.y, "dragged: the list scrolled to later versions (%s)" % tl.window)
	list.scroll_vertical = 0
	v._update_window()
	eq(tl.window, top, "the list scrolled back: the window too")
	v.free()
	Settings.data.pack_versions.erase("hs-eras")
	p.close()
