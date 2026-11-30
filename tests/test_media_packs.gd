extends TestCase
## Media extension packs (docs/packs/format.md §14): a game's pictures, sounds, music and looks in packs of their own.
## Installed (a file, a server, a player), their sets are the game's to choose; deleted, they go; a game without any
## has its own default look.


func _pack(id: String) -> Pack:
	for p: Pack in Packs.all():
		if p.id() == id:
			return p
	return null


func _zip(files: Dictionary) -> PackedByteArray:
	var at := "user://test_media.zip"
	var w := ZIPPacker.new()
	w.open(at)
	for name in files:
		w.start_file(name)
		w.write_file(files[name])
		w.close_file()
	w.close()
	var out := FileAccess.get_file_as_bytes(at)
	DirAccess.remove_absolute(at)
	return out


## An extension of Neonfall (or `extends`): an art set "mine" with a picture of the archon, a sound set "loud".
func _ext(man := {}, extra := {}) -> PackedByteArray:
	var m := {"format": 1, "kind": "media", "id": "test.neon.media", "version": "1.0.0", "extends": "neon",
		"name": {"en": "Neon pictures"}, "art_sets": [{"id": "mine", "name": {"en": "Mine"}}], "sound_sets": [{"id": "loud"}]}
	m.merge(man, true)
	var files := {"manifest.json": JSON.stringify(m).to_utf8_buffer(), "art/mine/archon.jpg": "pic".to_utf8_buffer(),
		"sounds/loud/attack.ogg": "ogg".to_utf8_buffer()}
	files.merge(extra, true)
	return _zip(files)


func _ids(sets: Array) -> Array:
	return sets.map(func(s): return str(s.id))


## Classic is a base (the rules of every version, our generated sounds and music, the client draws its cards) and the
## built-in hs-eras-media brings the card art, the backgrounds of every era and the open music.
func test_classic_is_a_base_with_its_media_extension() -> void:
	var eras := _pack("hs-eras")
	check(not Packs.all().any(func(p: Pack): return p.is_media()), "an extension is not a game")
	eq(Packs.extensions(eras).map(func(e: Pack): return e.id()), ["hs-eras-media"], "Classic's")
	eq(_ids(eras.sets("art")), ["simple", "generated", "cartoon", "photo"], "its art sets")
	eq([eras.default_set("art"), _ids(eras.sets("music")), eras.default_set("music")], ["simple", ["generated", "open"], "generated"], "defaults")
	var alone := Pack.open("res://packs/eras.cardpack")
	eq([alone.sets("art"), _ids(alone.sets("sound")), _ids(alone.sets("music"))], [[], ["generated"], ["generated"]], "the base alone")
	var naxx := alone.version_view("6024")
	check(not naxx.has("ui/board.jpg") and naxx.has("ui/theme.json"), "no pictures: the client's own backdrop, the era's theme")
	check(eras.version_view("6024").read("ui/board.jpg") != eras.version_view("31761").read("ui/board.jpg"), "each era's board")
	alone.close()


## An extension's `versions` range: a version out of it does not see its sets.
func test_an_extension_fits_the_versions_it_names() -> void:
	var at := "user://test_media_range.cardpack"
	var f := FileAccess.open(at, FileAccess.WRITE)
	f.store_buffer(_ext({"id": "test.eras.media", "extends": "hs-eras", "versions": {"to": "5314"}}))
	f.close()
	var e := Pack.open(at, "imported")
	var eras := Pack.open("res://packs/eras.cardpack")
	eras.extensions = [e]
	check(_ids(eras.version_view("4944").sets("art")).has("mine"), "in its range")
	check(not _ids(eras.version_view("31761").sets("art")).has("mine"), "out of it")
	check(eras.version_view("5314").has("art/mine/archon.jpg") and not eras.version_view("6024").has("art/mine/archon.jpg"), "its files too")
	eras.close()
	e.close()
	DirAccess.remove_absolute(at)


func test_installing_an_extension_adds_its_sets_and_deleting_removes_them() -> void:
	var neon := _pack("neon")
	var r := Packs.install(_ext(), "imported")
	check(not r.has("error"), str(r))
	var e: Pack = r.pack
	check(e.is_media() and not Packs.all().has(e), "installed, not a game")
	eq(Packs.base_of(e), neon, "Neonfall's")
	eq(_ids(neon.sets("art")), ["default", "simple", "mine"], "its art set joins the game's")
	eq(_ids(neon.sets("sound")), ["default", "loud"], "and its sound set")
	eq(neon.read(neon.find("art/mine", "archon", Pack.IMAGE_EXT)).get_string_from_utf8(), "pic", "its pictures are the game's")
	Packs.set_choice(neon, "art", "mine")
	eq(Packs.choice(neon, "art"), "mine", "chosen")
	var v := GamesView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(v)
	v.select(neon)
	var pick := v.find_child("ArtSet", true, false) as OptionButton
	check(range(pick.item_count).map(func(i): return pick.get_item_text(i)).has("Mine"), "offered in the library")
	var row := v.find_child("Extension_test_neon_media", true, false)
	check(row != null, "listed with its game")
	(row.find_child("DeleteExtension", true, false) as Button).pressed.emit()
	(v.find_child("ConfirmDelete", true, false) as Button).pressed.emit()
	eq([_ids(neon.sets("art")), neon.find("art/mine", "archon", Pack.IMAGE_EXT), v.selected], [["default", "simple"], "", neon], "deleted: its sets go")
	eq(Packs.extensions(neon), [], "none left")
	v.free()
	Packs.set_choice(neon, "art", "default")


func test_an_extension_with_rules_or_no_game_is_refused() -> void:
	check(Packs.install(_ext({}, {"cards.json": "[]".to_utf8_buffer()}), "imported").has("error"), "rules in it")
	check(Packs.install(_ext({"extends": ""}), "imported").has("error"), "no game named")
	check(Packs.install(_ext({"kind": "sounds"}), "imported").has("error"), "an unknown kind")
	var v := GamesView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(v)
	v.import_bytes(_ext({"id": "test.other.media", "extends": "not-here"}), "x.cardpack").run_now()
	check(v.message.text.contains("not-here"), "its game is not on this device: " + v.message.text)
	for e: Pack in Packs._every().filter(func(p: Pack): return p.id() == "test.other.media"):
		Packs.remove(e)
	v.free()


## A server lists a game's extensions under it; downloaded, their sets are the game's choice there.
func test_a_servers_extension_is_listed_under_its_game_and_downloaded() -> void:
	var neon := _pack("neon")
	var bytes := _ext()
	var at := "user://test_media_hash.cardpack"
	var f := FileAccess.open(at, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	var tmp := Pack.open(at)
	var h := tmp.content_hash()
	tmp.close()
	DirAccess.remove_absolute(at)
	var l := FakeLink.new()
	l.url = "ws://h.test:7377"
	(Engine.get_main_loop() as SceneTree).root.add_child(l)
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": {"user": "me"}})
	var v := ServerHome.new()
	v.link = l
	(Engine.get_main_loop() as SceneTree).root.add_child(v)
	l.dispatch({"t": "packs", "server": [
		{"id": "test.neon.media", "name": {"en": "Neon pictures"}, "version": "1.0.0", "rules_hash": "", "content_hash": h,
		 "size": bytes.size(), "extends": "neon", "url": "/packs/%s.cardpack" % h},
		{"id": "neon", "name": {"en": "Neonfall"}, "version": "1.0.0", "rules_hash": neon.rules_hash(),
		 "content_hash": Packs.content_hash(neon), "size": neon.size, "url": "/packs/x.cardpack"}], "mine": []})
	var names := v.find_child("Games", true, false).get_children().map(func(c): return str(c.name))
	eq(names, ["Game_neon", "Game_test_neon_media"], "the game, then its extension")
	check(v.find_child("Game_neon", true, false).find_child("Play", true, false) != null, "the game is here")
	(v.find_child("Game_test_neon_media", true, false).find_child("Download", true, false) as Button).pressed.emit()
	l.http[0].done.call(200, bytes)
	l._process(0.0)
	H.installs()
	check(v.find_child("Game_test_neon_media", true, false).find_child("Installed", true, false) != null, "on this device now")
	var pick := v.find_child("Game_neon", true, false).find_child("ArtSet", true, false) as OptionButton
	check(range(pick.item_count).map(func(i): return pick.get_item_text(i)).has("Mine"), "its art set is offered for the game")
	check(v.find_child("Game_neon", true, false).find_child("SoundSet", true, false) != null, "the sounds too")
	for e: Pack in Packs.extensions(neon):
		Packs.remove(e)
	v.free()
	l.free()
