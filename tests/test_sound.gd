extends TestCase


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _sound() -> Sound:
	Settings.data = Settings.DEFAULTS.duplicate(true)
	Settings.data.language = "en"
	var s := Sound.new()
	root().add_child(s)
	return s


func _done(s: Sound) -> void:
	s.free()
	Settings.load_settings()
	Settings.data.language = "en"
	Settings.apply()


func test_every_effect_event_has_a_sound_file() -> void:
	var g := H.scene({"hero": "HERO_08", "hand": ["VAN_CS2_029"]}).game
	for type in Sound.EVENTS:
		var name: String = Sound.EVENTS[type]
		eq(Sound.path_for(name), "sounds/generated/%s.opus" % name, "file for " + type)
	for name in ["spell", "victory", "defeat", "click"]:
		check(Packs.active().has("sounds/generated/%s.opus" % name), "file " + name)
	var fireball: GameView.Ent = g.players[0].hand[0]
	eq(Sound.sound_for({"type": "play", "player": 0, "entity": fireball.id}, g, 0), "spell", "spell sound")
	eq(Sound.sound_for({"type": "game_over", "winner": 0}, g, 0), "victory", "victory")
	eq(Sound.sound_for({"type": "game_over", "winner": 0}, g, 1), "defeat", "defeat")
	eq(Sound.sound_for({"type": "draw", "player": 0}, g, 0), "", "no sound for draw")
	eq(Sound.sound_for({"type": "turn_start", "player": 0, "turn": 1}, g, 0), "turn_start", "my turn")
	eq(Sound.sound_for({"type": "turn_start", "player": 1, "turn": 2}, g, 0), "", "no 'your turn' on the opponent's")


func test_every_music_track_has_a_file() -> void:
	for name in ["menu"] + Sound.battle_tracks():
		check(Packs.active().has("music/generated/%s.opus" % name), "music file " + name)
	eq(Sound.battle_tracks().size(), 3, "three battle tracks")


func test_each_match_gets_a_battle_track_other_than_the_last() -> void:
	var s := _sound()
	var last := ""
	for i in 20:
		Sound.music("battle")
		check(s.music_file in Sound.battle_tracks(), "battle track: " + s.music_file)
		check(s.music_file != last, "%s repeats the previous match" % s.music_file)
		last = s.music_file
		Sound.music("menu")
		eq(s.music_file, "menu", "menu between matches")
	_done(s)


func test_battle_playlist_moves_on_and_menu_loops() -> void:
	var s := _sound()
	Sound.music("battle")
	for i in 10:
		var was := s.music_file
		s._music.finished.emit()
		check(s.music_file in Sound.battle_tracks() and s.music_file != was, "%s follows %s" % [s.music_file, was])
	Sound.music("menu")
	s._music.finished.emit()
	eq(s.music_file, "menu", "menu loops")
	check(s._music.playing, "menu plays again")
	_done(s)


func test_play_uses_sfx_bus_and_zero_volume_is_silent() -> void:
	var s := _sound()
	Sound.play("attack")
	var p := s.last_player()
	check(p != null and p.playing and p.bus == "SFX", "attack plays on SFX bus")
	Settings.data.sfx = 0.0
	Settings.apply()
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "sfx 0 mutes the bus")
	_done(s)


## The sounds used last stay decoded (an LRU); a music track played again is the same stream; music plays as a
## stream, never a Web Audio sample (the browser keeps every sample for good).
func test_decoded_sounds_and_tracks_are_kept_and_reused() -> void:
	var c := {}
	Lru.put(c, "a", 1, 2)
	Lru.put(c, "b", 2, 2)
	eq(Lru.get_of(c, "a"), 1, "a hit")
	Lru.put(c, "c", 3, 2)
	eq(c.keys(), ["a", "c"], "the least recently used goes")
	var s := _sound()
	var attack := s._sound(Sound.path_for("attack"))
	check(attack != null and s._sound(Sound.path_for("attack")) == attack, "a sound decodes once")
	s._start("battle_1")
	var track: AudioStream = s._music.stream
	s._start("menu")
	s._start("battle_1")
	check(track != null and s._music.stream == track, "a track played again: the same stream")
	eq(s._music.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, "music: a stream")
	eq(s._stinger.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, "a stinger: a stream")
	_done(s)


func test_without_sound_node_everything_is_silent() -> void:
	Sound.play("attack")
	Sound.music("menu")
	check(Sound.instance == null, "no node: nothing plays, nothing fails")


func test_music_sets() -> void:
	eq(Sound.path_for("menu"), "music/generated/menu.opus", "generated menu music")
	Packs.set_choice(Packs.active(), "music", "open")
	eq(Sound.path_for("menu"), "music/open/menu.opus", "open menu music")
	eq(Sound.path_for("battle_2"), "music/open/battle_2.opus", "open battle music")
	eq(Sound.path_for("attack"), "sounds/generated/attack.opus", "sounds stay the generated ones")
	for slot in ["menu", "battle_1", "battle_2", "battle_3"]:
		check(Packs.active().stream(Sound.path_for(slot)) != null, "the open track is there: " + slot)
	Packs.set_choice(Packs.active(), "music", "generated")


## The client's own screens play one neutral menu track of the client, a game's menu the game's.
func test_the_shell_plays_its_own_menu_music() -> void:
	var s := Sound.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	Packs.set_shell(true)
	Sound.music("menu")
	eq(s.music_file, "shell", "the client's menu track")
	check(s._music.stream != null and s._music.stream.resource_path == Sound.SHELL_MENU, "of the client, no pack's")
	Packs.set_shell(false)
	Sound.music("menu")
	eq(s.music_file, "menu", "a game's menu: its own")
	check(s._music.stream != null and s._music.stream.resource_path != Sound.SHELL_MENU, "the pack's")
	s.free()


func test_a_pack_brings_its_own_sounds_and_playlist() -> void:
	var neon: Pack = Packs.all().filter(func(p): return p.id() == "neon")[0]
	eq(Sound.battle_tracks(neon), ["battle_1", "battle_2"], "Neonfall has two battle tracks")
	eq(Sound.path_for("menu", neon), "music/default/menu.opus", "its menu music")
	eq(Sound.path_for("attack", neon), "sounds/default/attack.opus", "its sounds")


## A media extension of the active game (or `base`) with these files (path -> bytes) and manifest fields, attached
## to its game until _detach.
func _ext(files: Dictionary, man := {}, base: Pack = null) -> Pack:
	base = base if base else Packs.active().whole()
	var at := "user://test_sound_ext.cardpack"
	var w := ZIPPacker.new()
	w.open(at)
	var m := {"format": 1, "kind": "media", "id": "test.music", "version": "1.0.0", "extends": base.id()}
	m.merge(man, true)
	files["manifest.json"] = JSON.stringify(m).to_utf8_buffer()
	for name in files:
		w.start_file(name)
		w.write_file(files[name])
		w.close_file()
	w.close()
	var e := Pack.open(at, "imported")
	base.extensions = base.extensions + [e]
	return e


func _detach(e: Pack) -> void:
	for p: Pack in Packs.all():
		p.extensions = p.extensions.filter(func(x): return x != e)
	e.close()
	DirAccess.remove_absolute("user://test_sound_ext.cardpack")


## A short silent track.
static func _wav() -> PackedByteArray:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 8000
	var pcm := PackedByteArray()
	pcm.resize(1600)
	s.data = pcm
	s.save_to_wav("user://test_track.wav")
	var out := FileAccess.get_file_as_bytes("user://test_track.wav")
	DirAccess.remove_absolute("user://test_track.wav")
	return out


## A music set with a victory and a defeat jingle (as the original music has).
func _jingles() -> Pack:
	var files := {}
	for t in ["menu", "battle_1", "battle_2", "victory", "defeat"]:
		files["music/jingles/%s.wav" % t] = _wav()
	var e := _ext(files, {"music_sets": [{"id": "jingles"}]})
	Packs.set_choice(Packs.active(), "music", "jingles")
	return e


## The music never stops: after the result's jingle the match's own music comes back (it used to stay quiet until
## a screen asked for music, and the server's lobby, the tournaments … never do).
func test_after_the_result_jingle_the_match_music_comes_back() -> void:
	var s := _sound()
	var e := _jingles()
	Sound.music("battle")
	Sound.music("victory")
	eq(s.music_file, "victory", "the jingle")
	s._music.finished.emit()
	check(s.music_file.begins_with("battle_") and s._music.playing, "the match's music again: " + s.music_file)
	Sound.music("defeat")
	s._music.finished.emit()
	check(s.music_file.begins_with("battle_") and s._music.playing, "after a defeat too: " + s.music_file)
	Packs.set_choice(Packs.active(), "music", "generated")
	_detach(e)
	_done(s)


## A screen that is not a match's (the server's lobby, the tournaments …) after a match: the menu's music, not the
## match's (nor the silence after its jingle).
func test_a_screen_after_a_match_plays_the_menu_music() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate()
	root().add_child(m)
	var s := Sound.instance
	Packs.set_shell(false)
	Sound.music("battle")
	check(s.music_file.begins_with("battle_"), "a match")
	m._set_screen(Control.new())
	eq(s.music_file, "menu", "another screen: the menu's music")
	m.free()


## A table built again (a replay's seek) is the same match: its music goes on.
func test_the_battle_music_goes_on_when_the_table_is_built_again() -> void:
	var s := _sound()
	Sound.music("battle")
	var was := s.music_file
	Sound.music("battle")
	eq(s.music_file, was, "the same track")
	_done(s)


func _eras() -> Pack:
	return Packs.all().filter(func(p: Pack): return p.id() == "hs-eras")[0]


## A match's board: at random from the boards of its version's era and every earlier era, a new one each match.
func test_a_match_board_comes_from_its_era_or_an_earlier_one() -> void:
	var eras := _eras()
	Packs.set_active(eras.version_view("7234"))  # Goblins vs Gnomes
	eq(Packs.era_views().map(func(v: Pack): return v.version_id), ["5314", "6485", "7234"], "Classic, Naxxramas, GvG")
	var want := {}
	for vid in ["4944", "6024", "7234"]:
		want[hash(eras.version_view(vid).image("ui/board.jpg").get_data())] = vid
	var seen := {}
	for i in 60:
		seen[Packs.board()] = true
	eq(seen.size(), 3, "every era's board comes up")
	for t: Texture2D in seen:
		check(want.has(hash(t.get_image().get_data())), "one of the three")
	var last := Packs.board()
	for i in 10:
		check(Packs.board(null, true) == last, "kept for the same match's table built again")
	Packs.set_active(eras.version_view("5314"))
	var one := Packs.board()
	for i in 10:
		check(Packs.board() == one, "Classic's only")
	var media := eras.extensions
	eras.extensions = []
	Packs.set_active(eras.version_view("6024"))
	var none := ImageTexture.new()
	check(Packs.board(none) == none, "Classic without its pictures: none, what the caller gives (the client's backdrop)")
	eras.extensions = media
	Packs.set_active(Packs.all().filter(func(p): return p.id() == Packs.CLASSIC)[0])


## A version's own look in a media extension (looks.<version id>, over its era's; "": that version has none): the
## voice of its time (Patches' old line before 23180, no Succubus line from 31761 on).
func test_a_version_has_the_voice_of_its_time() -> void:
	var eras := _eras()
	var e := _ext({"voice/en/CFM_637_play.opus": _wav(), "voice/en/CFM_637_play.v-22611.opus": _wav().slice(0, 100),
			"voice/en/VAN_EX1_306_play.opus": _wav().slice(0, 200)},
		{"looks": {"22611": {"voice/en/CFM_637_play.opus": "voice/en/CFM_637_play.v-22611.opus"},
			"31761": {"voice/en/VAN_EX1_306_play.opus": ""}}}, eras)
	var at := func(vid: String, file: String) -> int: return eras.version_view(vid).read(file).size()
	eq(at.call("22611", "voice/en/CFM_637_play.opus"), 100, "Patches with Charge: his old line")
	eq(at.call("23180", "voice/en/CFM_637_play.opus"), _wav().size(), "after the nerf: the new one")
	eq(at.call("31268", "voice/en/VAN_EX1_306_play.opus"), 200, "the Succubus speaks")
	check(not eras.version_view("31761").has("voice/en/VAN_EX1_306_play.opus"), "the Felstalker has no line")
	_detach(e)


## A match's music: the battle tracks of its era and every earlier era (the media extensions' looks), one after
## another in a circle, never the same twice in a row.
func test_a_matchs_music_comes_from_its_era_and_every_earlier_one() -> void:
	var eras := _eras()
	var own := FileAccess.get_file_as_bytes(Sound.SHELL_MENU)
	var e := _ext({"music/eras/naxx_battle_1.opus": own, "music/eras/gvg_battle_2.opus": own.slice(0)},
		{"looks": {"naxx": {"music/generated/battle_1.opus": "music/eras/naxx_battle_1.opus"},
			"gvg": {"music/generated/battle_2.opus": "music/eras/gvg_battle_2.opus"}}}, eras)
	Packs.set_active(eras.version_view("5314"))
	eq(Sound.playlist().size(), 3, "Classic: its three")
	Packs.set_active(eras.version_view("6485"))
	eq(Sound.playlist().size(), 4, "Naxxramas: Classic's three and its own")
	Packs.set_active(eras.version_view("7234"))
	var all := Sound.playlist()
	eq(all.size(), 5, "GvG: and its own too")
	var s := _sound()
	var played := []
	for i in 30:
		played.append(s._next_battle())
	for i in range(1, 30):
		check(played[i] != played[i - 1], "never the same twice in a row")
	for i in 6:
		var round := played.slice(i * 5, i * 5 + 5)
		check(all.all(func(t): return round.has(t)), "every track once in each round")
	_done(s)
	_detach(e)
	Packs.set_active(Packs.all().filter(func(p): return p.id() == Packs.CLASSIC)[0])
