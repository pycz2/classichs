extends TestCase
## Problem reports (docs/superpowers/specs/2026-11-26-roles-subservers-design.md §3): the window with the
## screenshot taken before it opened, the context sent with a report, the voice message's WAV and the
## reports waiting in user:// for a login.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


static func _png() -> PackedByteArray:
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color.RED)
	return img.save_png_to_buffer()


static func _clear_queue() -> void:
	for p in ServerLink.queued_reports():
		DirAccess.remove_absolute(p)


static func _link(logged_in := false) -> FakeLink:
	var l := FakeLink.new()
	l.url = "ws://localhost:7377"
	if logged_in:
		l.dispatch({"t": "auth", "ok": true, "token": "x", "me": {"user": "anna"}})
	return l


const REPORT := {"text": "The rope burned too early", "written_at": 1764000000, "context": {"game": ""}, "screen": "", "voice": ""}


func test_the_window_opens_with_the_screenshot_attached_and_removes_it() -> void:
	var v := ReportView.new(_png())
	root().add_child(v)
	var pic := v.find_child("Screenshot", true, false) as TextureRect
	check(pic != null and pic.is_visible_in_tree() and pic.texture != null, "the screenshot's preview")
	eq(v.report().screen, Marshalls.raw_to_base64(_png()), "the screenshot goes with the report")
	(v.find_child("RemoveScreenshot", true, false) as Button).pressed.emit()
	eq(v.report().screen, "", "removed")
	check(not pic.is_visible_in_tree(), "the preview is gone")
	v.free()


func test_the_text_is_cut_at_4000_characters_and_an_empty_one_cannot_go() -> void:
	var v := ReportView.new()
	root().add_child(v)
	var t := v.find_child("Text", true, false) as TextEdit
	var send := v.find_child("Send", true, false) as Button
	check(send.disabled, "nothing written: nothing to send")
	t.text = "x".repeat(4100)
	t.text_changed.emit()
	eq(t.text.length(), 4000, "cut")
	check(not send.disabled, "written: it can go")
	v.free()


const ME := {"user": "anna", "tag": "Moon7", "arena": null, "season": "2026-10",
	"rank": {"rank": 20.0, "stars": 1.0, "streak": 0.0, "legend": null}}


## main with a fake connection (report_lists: GET /reports kept for the test to answer).
static func _main(report_lists := false) -> Node:
	if Settings.data.servers.is_empty():
		Settings.data.servers = [{"url": "ws://localhost:7377", "name": "localhost"}]
	Settings.save()
	var m: Node = load("res://ui/main.tscn").instantiate()
	m.server_link = FakeLink.new()
	m.server_link.report_lists = report_lists
	root().add_child(m)
	return m


## Logged in to the server with a friend: the friends button shows.
static func _login(m: Node) -> void:
	m.show_connections()
	m.server_link.dispatch({"t": "auth", "ok": true, "token": "t", "me": ME})
	m.server_link.dispatch({"t": "friends", "list": [{"user": "bob", "tag": "Bob1", "online": true, "status": "online"}],
		"requests_in": [], "requests_out": [], "blocked": []})


## The report button where it is now (after a frame's placing).
static func _report(m: Node) -> Button:
	m.social._process(0.0)
	var c: ReportView.Corner = m.find_child("ReportCorner", false, false)
	c.place()
	return c.button


static func _match(m: Node) -> void:
	m.start_match({"decks": [{"hero": "HERO_08", "cards": Decks.basic("MAGE")}, {"hero": "HERO_01", "cards": Decks.basic("WARRIOR")}],
		"seed": 1}, [false, true])


## Nothing of the screen's under it: no button, not the friends button.
func _clear(m: Node, where: String) -> void:
	var b := _report(m)
	check(b.is_visible_in_tree(), "shown on " + where)
	var r := b.get_global_rect()
	var f: Button = m.social.button
	if m.social.visible and f.visible:
		check(not r.intersects(f.get_global_rect()), "beside the friends button on " + where)
	var screen: Node = m.watch_view if m.watch_view else m.screen
	for x in screen.find_children("*", "BaseButton", true, false):  # (placed by hand: a container's are laid out a frame later)
		if x.is_visible_in_tree() and not x.get_parent() is Container and r.intersects(x.get_global_rect()):
			check(false, "%s %s covers it on %s" % [x.name, x.get_global_rect(), where])
	check(Rect2(0, 0, 1280, 720).encloses(r), "inside the screen on " + where)


func test_the_icon_button_is_on_every_screen_beside_the_friends_button() -> void:
	var m := _main()
	var b := _report(m)
	check(b.text == "" and b.find_children("*", "IconView", false, false).size() == 1 and b.tooltip_text == tr("Report a problem"), "an icon with a tooltip")
	_clear(m, "the main menu")
	eq(b.position, Vector2(88, 672), "bottom left, right of the friends button's place")
	m.show_library()
	_clear(m, "the library")
	_match(m)
	_clear(m, "a game")
	eq(b.position, Vector2(88, 672), "no friends: in a game in the same place")
	_login(m)
	for show in [m.show_server_home, m.show_server, m.show_settings]:
		show.call()
		_clear(m, m.screen.get_script().get_global_name())
	eq(b.position, m.social.button.position + Vector2(m.social.button.size.x + 6, 0), "right of the friends button")
	m.enter_game(Packs.active())
	for show in [m.show_game_menu, m.show_collection, m.show_training_setup, m.show_replays]:
		show.call()
		_clear(m, m.screen.get_script().get_global_name())
	_match(m)
	_clear(m, "a game, logged in")
	eq(b.position, Vector2(88, 672), "in a game the same place, right of the friends button")
	m.free()


func test_it_opens_the_window_over_any_screen() -> void:
	var m := _main()
	_report(m).pressed.emit()
	var c: Node = m.find_child("ReportCorner", false, false)
	var r := c.find_child("ReportView", true, false) as ReportView
	check(r != null, "the main menu: it opens")
	eq(r.get_index() if r else -1, c.get_child(0).get_child_count() - 1, "over the button")
	r.free()
	_match(m)
	_report(m).pressed.emit()
	r = c.find_child("ReportView", true, false) as ReportView
	eq(r.game if r else "x", "", "a game not on a server: no match named")
	m.free()


func test_the_context() -> void:
	var c := ReportView.context("g42")
	var p := Packs.active()
	eq(c.version, str(ProjectSettings.get_setting("application/config/version")), "the game's version")
	check(str(c.platform).begins_with(OS.get_name()), "the platform: " + str(c.platform))
	check(RegEx.create_from_string("^\\d+x\\d+$").search(str(c.screen)) != null, "the window's size: " + str(c.screen))
	eq(c.language, "en", "the language")
	eq(c.pack, {"id": p.id(), "version": p.version(), "rules_hash": p.rules_hash()}, "the game played")
	eq(c.game, "g42", "the match")
	eq(ReportView.context().game, "", "not from a match")


func test_the_voice_goes_as_a_16_khz_mono_16_bit_wav() -> void:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 44100
	s.stereo = true
	var data := PackedByteArray()
	data.resize(44100 * 4)  # 1 s: left 1000, right 3000
	for i in 44100:
		data.encode_s16(i * 4, 1000)
		data.encode_s16(i * 4 + 2, 3000)
	s.data = data
	var w := ReportView.wav16k(s)
	eq(w.slice(0, 4).get_string_from_ascii(), "RIFF", "RIFF")
	eq(w.decode_u32(4), 36 + 32000, "the RIFF size")
	eq(w.slice(8, 16).get_string_from_ascii(), "WAVEfmt ", "WAVE fmt")
	eq([w.decode_u32(16), w.decode_u16(20), w.decode_u16(22), w.decode_u32(24), w.decode_u32(28), w.decode_u16(32), w.decode_u16(34)],
		[16, 1, 1, 16000, 32000, 2, 16], "PCM, mono, 16 kHz, 16-bit")
	eq(w.slice(36, 40).get_string_from_ascii(), "data", "data")
	eq(w.decode_u32(40), 32000, "one second of samples")
	eq(w.size(), 44 + 32000, "the file's size")
	eq(w.decode_s16(44 + 2 * 100), 2000, "both channels mixed")
	s.stereo = false
	s.mix_rate = 16000
	data = PackedByteArray()
	data.resize(70 * 16000 * 2)
	s.data = data
	eq(ReportView.wav16k(s).decode_u32(40), 60 * 32000, "cut at 60 s")


## (0.79 item 10: the recording was read whole for each sample — a minute's voice froze the game for minutes.)
func test_a_long_recording_converts_fast() -> void:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 48000
	s.stereo = true
	var data := PackedByteArray()
	data.resize(6 * 48000 * 4)
	s.data = data
	var t := Time.get_ticks_msec()
	eq(ReportView.wav16k(s).decode_u32(40), 6 * 32000, "six seconds")
	check(Time.get_ticks_msec() - t < 2000, "converted in %d ms" % (Time.get_ticks_msec() - t))


## (0.79 item 15: the browser plays a player's stream as a Web Audio sample by default, and a microphone cannot be
## one: it never played, nothing was recorded.)
func test_the_microphone_plays_as_a_stream_in_the_browser_too() -> void:
	var v := ReportView.new()
	root().add_child(v)
	(v.find_child("Record", true, false) as Button).pressed.emit()
	var mic: AudioStreamPlayer
	for c in v.get_children():
		if c is AudioStreamPlayer and c.stream is AudioStreamMicrophone:
			mic = c
	check(mic != null, "the microphone's player")
	eq(mic.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, "a stream, never a sample")
	(v.find_child("Record", true, false) as Button).pressed.emit()
	v.free()


## (0.79 item 15: AudioEffectRecord moves its data on a worker thread, and the browser's build has none: it never
## recorded. The microphone's bus has a capture now, read every frame.)
func test_the_recording_is_read_from_the_microphones_bus_every_frame() -> void:
	var v := ReportView.new()
	root().add_child(v)
	(v.find_child("Record", true, false) as Button).pressed.emit()
	check(AudioServer.get_bus_effect(AudioServer.get_bus_index(ReportView.BUS), 0) is AudioEffectCapture, "a capture on the bus")
	v._take(PackedVector2Array([Vector2(0.5, 0.5), Vector2(-1, -1), Vector2(1, 0), Vector2(2, 2)]))
	(v.find_child("Record", true, false) as Button).pressed.emit()
	check(v.voice != null, "a voice message")
	eq([v.voice.format, v.voice.stereo, v.voice.mix_rate], [AudioStreamWAV.FORMAT_16_BITS, false, int(AudioServer.get_mix_rate())], "16-bit mono at the mix rate")
	var d: PackedByteArray = v.voice.data
	check(d.size() >= 8, "the frames taken")
	eq([d.decode_s16(0), d.decode_s16(2), d.decode_s16(4), d.decode_s16(6)], [16384, -32767, 16384, 32767], "mixed to mono, clipped")
	v.free()


func test_a_voice_message_converts_over_frames_with_its_progress_then_goes() -> void:
	_clear_queue()
	var l := _link(true)
	var v := ReportView.new(PackedByteArray(), "", l)
	root().add_child(v)
	var t := v.find_child("Text", true, false) as TextEdit
	t.text = "Hello"
	t.text_changed.emit()
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 48000
	s.stereo = true
	var data := PackedByteArray()
	data.resize(20 * 48000 * 4)
	s.data = data
	v.voice = s
	(v.find_child("Send", true, false) as Button).pressed.emit()
	var bar := v.find_child("Progress", true, false) as ProgressBar
	eq([l.http.size(), bar.visible], [0, true], "not sent yet: the voice converts, its progress shown")
	eq((v.find_child("Status", true, false) as Label).text, tr("Preparing the voice message…"), "told")
	var frames := 0
	while l.http.is_empty() and frames < 2000:
		await root().get_tree().process_frame
		frames += 1
	check(frames > 1, "over several frames (%d)" % frames)
	eq(l.http.size(), 1, "then sent")
	eq(Marshalls.base64_to_raw(JSON.parse_string(l.http[0].body.get_string_from_utf8()).voice).decode_u32(40), 20 * 32000, "with the voice")
	check(bar.visible and bar.indeterminate, "sending: the bar goes on")
	l.http[0].done.call(201, '{"report": {"id": 9}}'.to_utf8_buffer())
	check(not bar.visible, "sent: no bar")
	v.free()
	l.free()
	_clear_queue()


func test_a_report_without_a_login_waits_and_goes_at_the_next_login() -> void:
	_clear_queue()
	var v := ReportView.new()
	root().add_child(v)
	var t := v.find_child("Text", true, false) as TextEdit
	t.text = "Hello"
	t.text_changed.emit()
	(v.find_child("Send", true, false) as Button).pressed.emit()
	eq(ServerLink.queued_reports().size(), 1, "kept")
	check((v.find_child("Status", true, false) as Label).text != "", "the player is told")
	v.free()
	var l := _link(true)
	eq(l.http.size(), 1, "sent at the login")
	eq(l.http[0].path, "/reports", "to /reports")
	eq(l.http[0].content_type, "application/json", "as JSON")
	eq(JSON.parse_string(l.http[0].body.get_string_from_utf8()).text, "Hello", "the report")
	l.http[0].done.call(201, '{"report": {"id": 5}}'.to_utf8_buffer())
	eq(ServerLink.queued_reports(), [], "sent: no longer kept")
	l.free()


func test_a_waiting_report_stays_on_no_answer_401_and_429_and_goes_on_a_bad_report() -> void:
	_clear_queue()
	ServerLink.queue_report(REPORT)
	for code in [0, 401, 429, 500]:
		var l := _link(true)
		eq(l.http.size(), 1, "sent at the login (%d)" % code)
		l.http[0].done.call(code, '{"error": "x", "code": "x"}'.to_utf8_buffer() if code > 0 else PackedByteArray())
		eq(ServerLink.queued_reports().size(), 1, "kept on %d" % code)
		l.free()
	var l := _link(true)
	l.http[0].done.call(400, '{"error": "empty", "code": "bad_text"}'.to_utf8_buffer())
	eq(ServerLink.queued_reports(), [], "a bad report never goes through: dropped")
	l.free()


func test_a_report_sent_while_logged_in_tells_the_answer() -> void:
	_clear_queue()
	var l := _link(true)
	var v := ReportView.new(PackedByteArray(), "g7", l)
	root().add_child(v)
	var t := v.find_child("Text", true, false) as TextEdit
	t.text = "Hello"
	t.text_changed.emit()
	(v.find_child("Send", true, false) as Button).pressed.emit()
	eq(l.http.size(), 1, "sent")
	eq(JSON.parse_string(l.http[0].body.get_string_from_utf8()).context.game, "g7", "from the match")
	l.http[0].done.call(429, '{"error": "slow down", "code": "too_many"}'.to_utf8_buffer())
	var status := (v.find_child("Status", true, false) as Label).text
	check(status.contains(tr(ServerLink.REPORT_ERRORS.too_many)), "the server's answer in the player's words: " + status)
	eq(ServerLink.queued_reports().size(), 1, "kept for later")
	(v.find_child("Send", true, false) as Button).disabled = false
	_clear_queue()
	(v.find_child("Send", true, false) as Button).pressed.emit()
	l.http[1].done.call(201, '{"report": {"id": 9}}'.to_utf8_buffer())
	eq((v.find_child("Status", true, false) as Label).text, tr("The report is sent. Thank you!"), "sent")
	eq(ServerLink.queued_reports(), [], "nothing kept")
	v.free()
	l.free()


# --- the player's reports as threads, with the admins' answers --------------------------------

const LIST := {"unread": 1, "list": [
	{"id": 5, "text": "The rope burned too early", "state": "open", "received_at": 1764000000, "last_at": 1764003600, "unread": true, "messages": 2},
	{"id": 3, "text": "A card shows the wrong art", "state": "closed", "received_at": 1763000000, "last_at": 1763000000, "unread": false, "messages": 1}]}
const THREAD := {"id": 5, "state": "open", "text": "The rope burned too early", "received_at": 1764000000, "last_at": 1764003600, "messages": [
	{"id": 1, "from": "you", "name": "anna", "text": "The rope burned too early", "at": 1764000000, "screen": true},
	{"id": 2, "from": "admin", "name": "Mod", "text": "Thanks, we will look", "at": 1764003600, "screen": false}]}


static func _gets(l: FakeLink, path: String) -> Array:
	return l.http.filter(func(h): return h.path == path and h.method == HTTPClient.METHOD_GET)


func test_the_badge_counts_the_reports_with_news() -> void:
	var m := _main(true)
	var badge := _report(m).find_child("ReportBadge", true, false) as Label
	check(badge != null and not badge.visible, "nothing new: no badge")
	_login(m)
	var l: FakeLink = m.server_link
	eq(_gets(l, "/reports").size(), 1, "the count is asked after the login")
	_gets(l, "/reports")[0].done.call(200, JSON.stringify({"list": [], "unread": 2}).to_utf8_buffer())
	check(badge.visible and badge.text == "2", "from GET /reports: " + badge.text)
	l.dispatch({"t": "reports_unread", "n": 3})
	check(badge.visible and badge.text == "3", "from the server's push: " + badge.text)
	_match(m)
	check(badge.is_visible_in_tree() and badge.text == "3", "still there in a game")
	l.dispatch({"t": "reports_unread", "n": 0})
	check(not badge.visible, "all seen")
	m.free()


func test_the_threads_list_and_one_thread() -> void:
	var l := _link(true)
	l.report_lists = true
	var v := ReportsView.new(l)
	root().add_child(v)
	_gets(l, "/reports")[0].done.call(200, JSON.stringify(LIST).to_utf8_buffer())
	var row := v.find_child("Report_5", true, false) as Button
	check(row != null and row.text.begins_with("• ") and row.text.contains(tr("Status: open")), "an unread open report: " + (row.text if row else ""))
	var old := v.find_child("Report_3", true, false) as Button
	check(old != null and not old.text.begins_with("•") and old.text.contains(tr("Status: closed")), "a closed one")
	row.pressed.emit()
	_gets(l, "/reports/5")[0].done.call(200, JSON.stringify(THREAD).to_utf8_buffer())
	check((v.find_child("State", true, false) as Label).text.contains(tr("Status: open")), "the state shown")
	eq((v.find_child("Message_1", true, false) as Label).text, "The rope burned too early", "the report first")
	eq((v.find_child("Message_2", true, false) as Label).text, "Thanks, we will look", "the admin's answer")
	eq(_gets(l, "/reports").size(), 2, "opened: the count is asked again")
	v.free()
	l.free()


func test_a_reply_goes_with_the_screenshot_unless_removed() -> void:
	var l := _link(true)
	var v := ReportsView.new(l, _png())
	root().add_child(v)
	v.show_thread(5)
	_gets(l, "/reports/5")[0].done.call(200, JSON.stringify(THREAD).to_utf8_buffer())
	(v.find_child("ReplyText", true, false) as TextEdit).text = "It happened again"
	(v.find_child("SendReply", true, false) as Button).pressed.emit()
	var posts := l.http.filter(func(h): return h.path == "/reports/5" and h.method == HTTPClient.METHOD_POST)
	eq(posts.size(), 1, "the reply is sent")
	var body = JSON.parse_string(posts[0].body.get_string_from_utf8())
	eq([body.text, body.screen, posts[0].content_type], ["It happened again", Marshalls.raw_to_base64(_png()), "application/json"], "text and screenshot")
	posts[0].done.call(400, JSON.stringify({"error": "x", "code": "bad_text"}).to_utf8_buffer())
	eq((v.find_child("Status", true, false) as Label).text, tr(ServerLink.REPORT_ERRORS.bad_text), "the server's answer")
	(v.find_child("RemoveScreenshot", true, false) as Button).pressed.emit()
	(v.find_child("SendReply", true, false) as Button).pressed.emit()
	posts = l.http.filter(func(h): return h.path == "/reports/5" and h.method == HTTPClient.METHOD_POST)
	eq(JSON.parse_string(posts[1].body.get_string_from_utf8()).screen, "", "removed: no screenshot")
	posts[1].done.call(201, JSON.stringify({"message": {"id": 3, "from": "you", "text": "It happened again"}}).to_utf8_buffer())
	eq(_gets(l, "/reports/5").size(), 2, "sent: the thread is shown again")
	v.free()
	l.free()
