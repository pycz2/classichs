extends RefCounted
## The frame rate of 07_match's board (tools/concept_shots.gd's SCENE) or of the Collection's Mage page, counted for
## 8 s with vsync off. On the web: main.gd starts it on `?probe=match` or `?probe=collection` (`&reduced`: the
## "Reduced effects" setting), run by `node tools/web_bench.mjs <export> <port> "probe=match"` (it waits for
## "pack_bench: done"). On the desktop: `godot --path . --script res://tools/concept_shots.gd -- fps [match|collection]`.


static func run(main: Node, what: String) -> float:
	var tree := main.get_tree()
	Settings.first_run = false
	Settings.data.language = "en"
	Settings.data.tracker = false
	Settings.apply()
	var eras: Pack
	for p: Pack in Packs.all():
		if p.id() == "hs-eras":
			eras = p
	for s in eras.sets("art"):
		if str(s.id).contains("gen"):
			Packs.set_choice(eras, "art", str(s.id))
	main.enter_game(eras.version_view(Packs.version(eras)))
	await tree.create_timer(1.0).timeout
	if what == "collection":
		main.show_collection()
		await tree.process_frame
		main.screen.browser.set_tab("MAGE")
	else:
		seed(8)
		main.start_match({"scenario": load("res://tools/concept_shots.gd").SCENE}, [false, true], false)
	await tree.create_timer(4.0).timeout
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var f0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_usec()
	await tree.create_timer(8.0).timeout
	var fps := (Engine.get_frames_drawn() - f0) / ((Time.get_ticks_usec() - t0) / 1e6)
	print("fps_probe %s%s: %.1f (%.2f ms a frame)" % [what, " reduced" if Settings.data.get("reduced_fx", false) else "", fps, 1000.0 / fps])
	print("pack_bench: done")
	return fps
