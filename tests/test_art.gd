extends TestCase


func test_designs_follow_the_card() -> void:
	var want := {
		"VAN_CS2_029": ["spell", "fire", "projectile"],  # Fireball
		"VAN_CS2_032": ["spell", "fire", "area"],  # Flamestrike
		"VAN_CS2_022": ["spell", "arcane", "transform"],  # Polymorph
		"VAN_CS2_023": ["spell", "arcane", "draw"],  # Arcane Intellect
		"VAN_CS2_182": ["motif", "yeti"],  # Chillwind Yeti
		"VAN_CS2_168": ["motif", "murloc"],  # Murloc Raider
		"VAN_CS2_172": ["beast", "raptor"],  # Bloodfen Raptor
		"VAN_CS2_189": ["humanoid", "elf", "hunter"],  # Elven Archer
		"VAN_CS2_112": ["weapon", "axe"],  # Arcanite Reaper
		"HERO_08": ["hero", "MAGE"],
		"VAN_HERO_08bp": ["spell", "fire", "projectile"],  # Fireblast
	}
	for id in want:
		var d := Art.design(id)
		eq([d.kind] + d.subject, want[id], id)


func test_every_card_has_its_own_picture() -> void:
	var keys := {}
	var pairs := {}
	var shapes := {}
	for id in CardDb.all_ids():
		var d := Art.design(id)
		var k := Art.key(d)
		check(not keys.has(k), "%s and %s share the design %s" % [id, keys.get(k), k])
		keys[k] = id
		var pair := "%s|%s|%s" % [d.subject, d.scene, d.look]
		check(not pairs.has(pair), "%s and %s share subject and scene %s" % [id, pairs.get(pair), pair])
		pairs[pair] = id
		var sig := str(Art.shapes(id, Rect2(0, 0, 100, 70))).sha256_text()
		check(not shapes.has(sig), "%s and %s draw the same shapes" % [id, shapes.get(sig)])
		shapes[sig] = id


func test_every_card_draws_inside_its_rect() -> void:
	for rect in [Rect2(10, 20, 100, 70), Rect2(0, 0, 80, 80)]:
		var bounds: Rect2 = rect.grow(1.0)
		var start := Time.get_ticks_msec()
		for id in CardDb.all_ids():
			var shapes := Art.shapes(id, rect)
			if shapes.size() < 8:
				check(false, "too few shapes for " + id)
				continue
			for s in shapes:
				for p in Art.points(s):
					if not bounds.has_point(p):
						check(false, "%s: %s outside %s (%s)" % [id, p, rect, s[0]])
						break
		check(Time.get_ticks_msec() - start < 3000, "fast enough")


func test_same_card_same_art() -> void:
	eq(Art.shapes("VAN_CS2_182", Rect2(0, 0, 50, 50)), Art.shapes("VAN_CS2_182", Rect2(0, 0, 50, 50)), "deterministic")


func test_generated_illustrations_load_when_present() -> void:
	check(Art.texture("HERO_08") != null, "Jaina has an illustration")
	eq(Art.texture("NO_SUCH_CARD"), null, "missing: drawn art instead")
	eq(Art.outline("oval", Rect2(0, 0, 100, 50)).size(), 32, "oval outline")


func test_art_sets_are_folders_and_switch_pictures() -> void:
	var root := "user://test_art_root"
	for d in ["cards", "original", "my_set"]:
		DirAccess.make_dir_recursive_absolute(root + "/" + d)
	var jpg := FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg")
	for path in ["/cards/HERO_01.jpg", "/original/HERO_08.jpg", "/my_set/HERO_09.jpg"]:
		var f := FileAccess.open(root + path, FileAccess.WRITE)
		f.store_buffer(jpg)
		f.close()
	var was := Art.root
	Art.root = root
	Art.reset()
	eq(Art.sets(), ["generated", "cartoon", "simple", "photo", "original", "my_set"], "the pack's sets first, then the player's folders")
	Packs.set_choice(Packs.active(), "art", "original")
	check(Art.texture("HERO_08") != null, "original picture used")
	check(Art.texture("HERO_01") != null, "no picture in this set: the pack's default set's (docs/packs/format.md §7)")
	Packs.set_choice(Packs.active(), "art", "my_set")
	check(Art.texture("HERO_09") != null, "the player's own set")
	Packs.set_choice(Packs.active(), "art", "no_such_set")
	check(Art.texture("HERO_01") != null, "an unknown set falls back to the generated pictures")
	Packs.set_choice(Packs.active(), "art", "generated")
	Art.root = was
	Art.reset()
	for path in ["/cards/HERO_01.jpg", "/original/HERO_08.jpg", "/my_set/HERO_09.jpg", "/cards", "/original", "/my_set", ""]:
		DirAccess.remove_absolute(root + path)


## framing.json (docs/packs/format.md §7) moves and zooms a picture in every window: Art.paint_in draws it
## on Art.square; a picture without framing covers the window, centred, as before.
func test_framing_moves_and_zooms_the_picture() -> void:
	var root := "user://test_art_framing"
	DirAccess.make_dir_recursive_absolute(root + "/my_set")
	var jpg := FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg")
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg"]:
		var f := FileAccess.open(root + path, FileAccess.WRITE)
		f.store_buffer(jpg)
		f.close()
	var f := FileAccess.open(root + "/my_set/framing.json", FileAccess.WRITE)
	f.store_string('{"HERO_08": {"x": 0.1, "y": -0.05, "zoom": 1.5}}')
	f.close()
	var was := Art.root
	Art.root = root
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "my_set")
	var hand := Rect2(10, 20, 100, 50)
	var side := maxf(hand.size.x, hand.size.y)
	var before := Rect2(hand.get_center() - Vector2(side, side) / 2.0, Vector2(side, side))  # paint_in's square until 0.73.0
	check(Art.texture("HERO_09") != null and Art.texture("HERO_08") != null, "both pictures from the player's folder")
	eq(Art.square(hand, "HERO_09"), before, "no framing: exactly as before")
	check(Art.square(hand, "HERO_08").is_equal_approx(Rect2(60 + 10 - 75, 45 - 5 - 75, 150, 150)), "moved right and up, zoomed: %s" % Art.square(hand, "HERO_08"))
	check(Art.square(Rect2(0, 0, 40, 40), "HERO_08").is_equal_approx(Rect2(20 + 4 - 30, 20 - 2 - 30, 60, 60)), "the same numbers in the board's oval")
	Packs.set_choice(Packs.active(), "art", "generated")
	Art.texture("HERO_08")
	eq(Art.square(hand, "HERO_08"), before, "the generated set has no framing of it")
	Art.root = was
	Art.reset()
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg", "/my_set/framing.json", "/my_set", ""]:
		DirAccess.remove_absolute(root + path)


## A pack's set: art/<set>/framing.json in the pack (tools/pack.py takes it along with the pictures).
func test_framing_of_a_packs_set() -> void:
	var classic: Pack = Packs.all().filter(func(p): return p.id() == Packs.CLASSIC and p.builtin())[0]
	var src := "user://test_framing_src.zip"
	var out := "user://test_framing_out.zip"
	var f := FileAccess.open(src, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(classic.path))
	f.close()
	var r := ZIPReader.new()
	r.open(src)
	var w := ZIPPacker.new()
	w.open(out)
	for name in r.get_files():
		w.start_file(name)
		w.write_file(r.read_file(name))
		w.close_file()
	w.start_file("art/generated/framing.json")
	w.write_file('{"HERO_08": {"zoom": 2}}'.to_utf8_buffer())
	w.close_file()
	w.close()
	r.close()
	var p: Pack = Packs.install(FileAccess.get_file_as_bytes(out), "imported").get("pack")
	DirAccess.remove_absolute(src)
	DirAccess.remove_absolute(out)
	Packs.set_active(p)
	check(Art.texture("HERO_08") != null, "the pack's picture")
	eq(Art.square(Rect2(0, 0, 100, 50), "HERO_08"), Rect2(-50, -75, 200, 200), "zoomed twice")
	Packs.set_active(classic)
	Packs.remove(p)
	Art.texture("HERO_08")
	eq(Art.square(Rect2(0, 0, 100, 50), "HERO_08"), Rect2(0, -25, 100, 100), "the bundled pack frames none")


## framing.json's per-window entries (contract 5): `deck_row` frames the picture in deck rows (DeckTiles.strip),
## `hero` in the hero portraits (Art.paint_in(…, "hero")); a window without its entry takes the general framing, and
## a deck row without one the band it always had.
func test_framing_windows_of_deck_rows_and_heroes() -> void:
	var root := "user://test_art_windows"
	DirAccess.make_dir_recursive_absolute(root + "/my_set")
	var jpg := FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg")
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg"]:
		var f := FileAccess.open(root + path, FileAccess.WRITE)
		f.store_buffer(jpg)
		f.close()
	var f := FileAccess.open(root + "/my_set/framing.json", FileAccess.WRITE)
	f.store_string('{"HERO_08": {"x": 0.1, "zoom": 1.5, "deck_row": {"y": 0.2}, "hero": {"zoom": 2}}, "HERO_09": {"x": -0.1}}')
	f.close()
	var was := Art.root
	Art.root = root
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "my_set")
	var row := Rect2(0, 0, 200, 40)
	Art.texture("HERO_08")
	Art.texture("HERO_09")
	eq(Art.square(row, "HERO_08"), Rect2(100 + 20 - 150, 20 - 150, 300, 300), "the general framing")
	eq(Art.square(row, "HERO_08", "deck_row"), Rect2(0, 20 + 40 - 100, 200, 200), "the deck row's own")
	eq(Art.square(row, "HERO_08", "hero"), Rect2(-100, -180, 400, 400), "the hero's own")
	check(Art.framed("HERO_08", "deck_row") and Art.framed("HERO_08", "hero"), "framed for both windows")
	check(not Art.framed("HERO_09", "deck_row") and not Art.framed("HERO_09", "hero"), "HERO_09 for neither")
	eq(Art.square(row, "HERO_09", "hero"), Art.square(row, "HERO_09"), "a window without its entry: the general framing")
	# a dying hero's shards show the picture as its portrait did (the hero framing), each corner where it was
	var arch := Rect2(40, 30, 110, 116)
	var sq := Art.square(arch, "HERO_08", "hero")
	var shards: Array = MatchView._Shard.cut(arch, "HERO_08")
	var same_pic: bool = shards[0].tex == Art.texture("HERO_08")
	var off := 0
	for sh in shards:
		for i in 3:
			if not (sh.position + sh.pts[i]).is_equal_approx(sq.position + sh.uv[i] * sq.size):
				off += 1
		sh.free()
	eq([off, same_pic], [0, true], "the shards' picture framed for the hero")
	var tile := DeckTiles.DeckTile.new("HERO_08", 1)
	(Engine.get_main_loop() as SceneTree).root.add_child(tile)
	await (Engine.get_main_loop() as SceneTree).process_frame  # the framed strip draws (Art.paint_in) without errors
	tile.free()
	Art.root = was
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "generated")
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg", "/my_set/framing.json", "/my_set", ""]:
		DirAccess.remove_absolute(root + path)


## 0.79's windows (item 21): `history` (the match's history), `list` (a hero's band in the rows of decks and the deck
## tiles), `avatar` (a player's round picture), `ladder` (his picture in the Scoreboard's rows). A `list` without its
## own takes the deck row's, a `ladder` the avatar's; then the general framing.
func test_framing_windows_of_history_lists_avatars_and_the_ladder() -> void:
	var root := "user://test_art_windows_079"
	DirAccess.make_dir_recursive_absolute(root + "/my_set")
	var jpg := FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg")
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg"]:
		var f := FileAccess.open(root + path, FileAccess.WRITE)
		f.store_buffer(jpg)
		f.close()
	var f := FileAccess.open(root + "/my_set/framing.json", FileAccess.WRITE)
	f.store_string('{"HERO_08": {"x": 0.1, "deck_row": {"y": 0.2}, "history": {"zoom": 2}, "avatar": {"y": 0.1}},'
		+ ' "HERO_09": {"zoom": 1.5, "list": {"y": -0.1}, "ladder": {"zoom": 2}}}')
	f.close()
	var was := Art.root
	Art.root = root
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "my_set")
	var r := Rect2(0, 0, 100, 100)
	Art.texture("HERO_08")
	Art.texture("HERO_09")
	eq(Art.square(r, "HERO_08", "history"), Rect2(-50, -50, 200, 200), "the history's own")
	eq(Art.square(r, "HERO_08", "list"), Art.square(r, "HERO_08", "deck_row"), "a list without its own: the deck row's")
	eq(Art.square(r, "HERO_08", "ladder"), Rect2(0, 10, 100, 100), "the ladder without its own: the avatar's")
	eq(Art.square(r, "HERO_09", "list"), Rect2(0, -10, 100, 100), "the list's own")
	eq(Art.square(r, "HERO_09", "ladder"), Rect2(-50, -50, 200, 200), "the ladder's own")
	for w in ["history", "avatar"]:
		eq(Art.square(r, "HERO_09", w), Art.square(r, "HERO_09"), w + " without its own: the general framing")
	check(Art.framed("HERO_08", "list") and Art.framed("HERO_09", "list"), "a list framed by its own or the deck row's")
	check(not Art.framed("HERO_09", "deck_row") and not Art.framed("HERO_09", "history"), "HERO_09's deck row, history")
	var av := Avatar.node("x", 40, "VAN_EX1_116")
	eq(av.window, "avatar", "a player's picture: the avatar window")
	av.free()
	Art.root = was
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "generated")
	for path in ["/my_set/HERO_08.jpg", "/my_set/HERO_09.jpg", "/my_set/framing.json", "/my_set", ""]:
		DirAccess.remove_absolute(root + path)


## The framing is read from the pack the picture comes from: a media extension's framing.json frames its own
## pictures, never the game's own pictures of a set of the same name.
func test_framing_comes_from_the_pack_of_the_picture() -> void:
	var neon: Pack = Packs.all().filter(func(p): return p.id() == "neon")[0]
	var was: Pack = Packs.active()
	var man := {"format": 1, "kind": "media", "id": "test.neon.framing", "version": "1.0.0", "extends": "neon",
		"name": {"en": "Framed"}, "art_sets": [{"id": "mine"}, {"id": "default"}]}
	var at := "user://test_framing_ext.zip"
	var w := ZIPPacker.new()
	w.open(at)
	for it in [["manifest.json", JSON.stringify(man)], ["art/mine/archon.jpg", null],
			["art/mine/framing.json", '{"archon": {"zoom": 1.5, "hero": {"y": 0.25}}}'],
			["art/default/framing.json", '{"archon": {"zoom": 2}}']]:
		w.start_file(it[0])
		w.write_file(FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg") if it[1] == null else it[1].to_utf8_buffer())
		w.close_file()
	w.close()
	var r := Packs.install(FileAccess.get_file_as_bytes(at), "imported")
	DirAccess.remove_absolute(at)
	check(not r.has("error"), str(r))
	Packs.set_active(neon)
	var box := Rect2(0, 0, 100, 100)
	Packs.set_choice(neon, "art", "mine")
	Art.reset()
	check(Art.texture("archon") != null, "the extension's picture")
	eq([Art.square(box, "archon"), Art.square(box, "archon", "hero")], [Rect2(-25, -25, 150, 150), Rect2(0, 25, 100, 100)], "framed by the extension")
	Packs.set_choice(neon, "art", "default")
	Art.reset()
	check(Art.texture("archon") != null, "the game's own picture")
	eq(Art.square(box, "archon"), box, "the extension's framing of its set \"default\" is not for the game's pictures")
	if r.has("pack"):
		Packs.remove(r.pack)
	Packs.set_active(was)
	Art.reset()


## The art set is chosen per game in the library (no longer in the settings).
func test_library_offers_art_sets() -> void:
	var root := "user://test_art_root2"
	for d in ["cards", "original"]:
		DirAccess.make_dir_recursive_absolute(root + "/" + d)
	var f := FileAccess.open(root + "/original/HERO_08.jpg", FileAccess.WRITE)  # a folder with the pack's cards
	f.store_buffer(FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg"))
	f.close()
	var was := Art.root
	Art.root = root
	Art.reset()
	var s := SettingsView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	check(s.find_child("ArtSet", true, false) == null and s.find_child("MusicSet", true, false) == null, "not in the settings")
	s.free()
	var g := GamesView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	var pick := g.find_child("ArtSet", true, false) as OptionButton
	eq(pick.item_count, Art.sets().size(), "every picture set")
	pick.item_selected.emit(4)  # generated, cartoon, simple, photo (the pack's sets), then the player's folder
	eq(Packs.choice(Packs.active(), "art"), "original", "stored for this game")
	pick.item_selected.emit(0)
	eq(Settings.data.pack_sets[Packs.CLASSIC].art, "generated", "back")
	g.free()
	Art.root = was
	Art.reset()
	for d in ["/original/HERO_08.jpg", "/cards", "/original", ""]:
		DirAccess.remove_absolute(root + d)


func test_card_backs_are_chosen_in_the_settings() -> void:
	eq(Settings.data.card_back, CardBacks.DEFAULT, "default back")
	var s := SettingsView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	var pic := s.find_child("CardBack", true, false) as Looks.Swatch
	pic.pressed.emit()
	var grid := s.find_child("LooksPicker", true, false).find_child("Grid", true, false) as GridContainer
	eq(grid.get_child_count(), CardBacks.NAMES.size() + CardBacks.era_backs().size(), "every back offered")
	check(CardBacks.NAMES.size() >= 3, "several neutral backs")
	for n in ["classic", "horde", "druid"]:
		check(not CardBacks.NAMES.has(n), n + ": a game's back, not offered")
	(grid.get_child(2) as Button).pressed.emit()
	eq(Settings.data.card_back, CardBacks.NAMES[2], "stored")
	Settings.load_settings()
	eq(Settings.data.card_back, CardBacks.NAMES[2], "kept after loading")
	Settings.data.card_back = CardBacks.DEFAULT
	Settings.save()
	s.free()


func test_unknown_card_back_falls_back_to_the_default() -> void:
	var f := FileAccess.open(Settings.path, FileAccess.WRITE)
	f.store_string('{"card_back": "no_such_back"}')
	f.close()
	Settings.load_settings()
	eq(Settings.data.card_back, CardBacks.DEFAULT, "unknown back ignored")
