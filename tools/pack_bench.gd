extends SceneTree
## How long the steps of a big pack take on this machine (docs/perf/pack-storage.md): installing it in the
## background (the longest frame meanwhile), opening it, entering a version, its cards, the deck list and a new
## deck's class and templates, the first deck check.
## godot --headless --path . --script res://tools/pack_bench.gd [-- <a.cardpack>,<b.cardpack>…]  (default: Classic's two)
## The web build runs the same with ?bench in its address (ui/main.gd), printing to the browser's console.
## Its own user:// (classichs-bench), emptied first: never the player's files (the web: its own folder of user://).

static var _t := 0
var _started := false


func _init() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-bench")
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _process(_d: float) -> bool:
	if not _started:
		_started = true
		create_timer(600).timeout.connect(quit.bind(2))  # (a script error stops bench: never wait forever)
		_main()
	return false


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	await bench(self, args[0] if not args.is_empty() else "")
	quit(0)


static func _lap(what: String) -> void:
	var now := Time.get_ticks_usec()
	print("%-46s %8.1f ms" % [what, (now - _t) / 1000.0])
	_t = Time.get_ticks_usec()


static func _wipe(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_wipe(dir + "/" + d)
		DirAccess.remove_absolute(dir + "/" + d)


static func bench(tree: SceneTree, src := "") -> void:
	var root := tree.root
	if src == "":  # Classic: its rules and its media extension
		src = "res://packs/eras.cardpack,res://packs/eras-media.cardpack"
	var home := "user://bench"
	DirAccess.make_dir_recursive_absolute(home)
	_wipe(home)
	Settings.path = home + "/settings.json"
	DeckStore.path = home + "/decks.json"
	Profile.path = home + "/profile.json"
	Progress.path = home + "/tutorial.json"
	Packs.user_dir = home + "/packs"
	Packs.builtin_files = []
	Settings.load_settings()
	print("pack_bench: ", src, " on ", OS.get_name())
	_t = Time.get_ticks_usec()
	Packs.rescan()
	for b in Packs.all():
		Packs.content_hash(b)
		_lap("content hash of the built-in %s (first time)" % b.id())
	Packs.builtin_dir = ""  # (the pack is installed as a downloaded one would be)
	Packs.rescan()
	_t = Time.get_ticks_usec()
	for file in src.split(","):
		await _install(tree, file)
	Packs.rescan()
	Packs.all()
	_lap("Packs.all() again (open every pack)")
	var p: Pack = null  # an installed one before a built-in one
	for e in Packs.all():
		if e.id() == "hs-eras" and (p == null or p.builtin()):
			p = e
	print("  the pack: %s (%s), %d files, %d versions, read from %s" % [p.path, p.origin, p.files().size(),
		p.versions().size(), p.folder() if p.folder() != "" else "the zip"])
	_t = Time.get_ticks_usec()
	Packs.content_hash(p)
	_lap("Packs.content_hash (%s)" % ("known" if p.builtin() else "from the index"))
	var vv := VersionsView.new()
	vv.pack = p
	root.add_child(vv)
	_lap("Versions screen")
	vv.free()
	_t = Time.get_ticks_usec()
	var view := p.version_view(p.default_version())
	_lap("version_view (default)")
	Packs.enter(view)
	Packs.active()
	_lap("Packs.enter (the version)")
	CardDb.has("")
	_lap("CardDb: the version's cards")
	var heroes := Decks.heroes()
	Decks.ready()
	_lap("Decks.ready (every ready deck)")
	for cls in heroes:
		Decks.templates(cls)
	_lap("Decks.templates of each class")
	DeckStore.save_all(Decks.templates().map(func(x): return x.deck))
	var decks := DeckStore.load_all()
	_lap("DeckStore save + load (%d decks)" % decks.size())
	if not decks.is_empty():
		decks[0].validate()
	_lap("the first deck check (the engine loads the rules)")
	for d in decks:
		d.validate()
	_lap("check each deck")
	var dl := DeckListView.new()
	root.add_child(dl)
	_lap("DeckListView (My Decks + the collection)")
	dl._choose_hero()
	_lap("New Deck: the classes")
	dl._close()
	dl.choose_start(heroes.keys()[0])
	_lap("A class: its templates")
	dl.free()
	_t = Time.get_ticks_usec()
	Packs.enter(p.version_view(str(p.versions()[0].id)))
	CardDb.has("")
	Decks.ready()
	_lap("Another version: enter, cards, ready decks")
	print("pack_bench: done")


## Installs a pack file as a download would be, in the background: how long, and the longest frame meanwhile.
static func _install(tree: SceneTree, file: String) -> void:
	_t = Time.get_ticks_usec()
	var bytes := FileAccess.get_file_as_bytes(file)
	_lap("%s: read the file (%d MB)" % [file.get_file(), bytes.size() >> 20])
	var job := PackInstall.of_bytes(bytes, "bench", "imported")
	bytes = PackedByteArray()
	_lap("install: write it into user://")
	job.start()
	var longest := 0
	var frames := 0
	var last := Time.get_ticks_usec()
	while job.stage != "done":
		await tree.process_frame
		var now := Time.get_ticks_usec()
		longest = maxi(longest, now - last)
		if now - last > 100000:
			print("  a long frame: %.0f ms, %s %d/%d" % [(now - last) / 1000.0, job.stage, job.done, job.total])
		last = now
		frames += 1
	_lap("install in the background (check, store, unpack)")
	print("  %d frames, the longest %.1f ms; %s" % [frames, longest / 1000.0, str(job.result.get("error", "ok"))])
