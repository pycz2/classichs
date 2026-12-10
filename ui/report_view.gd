class_name ReportView
extends Control
## "Report a problem" (docs/superpowers/specs/2026-11-26-roles-subservers-design.md §3): what happened in
## words, the screenshot taken before the window opened (removable) and a voice message. It goes to the
## server the player is logged in to (POST /reports), else waits in user:// till the next login
## (ServerLink.queue_report).

const MAX_TEXT := 4000
const MAX_VOICE := 60.0  # seconds
## The voice goes as a WAV, 16-bit PCM, mono, 16 kHz (the server makes it Ogg Opus).
const VOICE_RATE := 16000
const BUS := "Record"  # the microphone's bus: recorded, not heard

var screen := PackedByteArray()  # the screenshot (PNG); empty: removed
var game := ""  # the match it is sent from
var link: ServerLink  # the connection it goes through (null or logged out: it waits)
var voice: AudioStreamWAV  # the recording as recorded (16-bit, any rate, mono or stereo)
var _recording := -1.0  # seconds recorded so far; -1: not recording
var _mic: AudioStreamPlayer
var _pcm := PackedByteArray()  # the recording so far: 16-bit mono at the mix rate
var _player: AudioStreamPlayer
var _text: TextEdit
var _pic: TextureRect
var _status: Label
var _progress: ProgressBar  # converting the voice, then sending
var _voice_label: Label
var _send: Button


func _init(png := PackedByteArray(), game_id := "", l: ServerLink = null) -> void:
	screen = png
	game = game_id
	link = l


## Opens the window over parent with a screenshot of what the player sees (taken after the frame that
## hid the menu which opened it; headless: at once). l: the match's connection (else a logged-in one).
static func open(parent: Node, game_id := "", l: ServerLink = null) -> void:
	if l == null:
		for x in parent.get_tree().get_nodes_in_group(ServerLink.GROUP):
			if x is ServerLink and x.logged_in():
				l = x
				break
	var show := func(): parent.add_child(ReportView.new(screenshot(parent.get_viewport()), game_id, l))
	if DisplayServer.get_name() == "headless":
		show.call()
	else:
		RenderingServer.frame_post_draw.connect(show, CONNECT_ONE_SHOT)


## The screen as a PNG (at most 1920 wide: a picture over 4 MB is refused); empty when there is none.
static func screenshot(vp: Viewport) -> PackedByteArray:
	if vp == null or DisplayServer.get_name() == "headless":  # (no picture there)
		return PackedByteArray()
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty():
		return PackedByteArray()
	if img.get_width() > 1920:
		img.resize(1920, img.get_height() * 1920 / img.get_width())
	return img.save_png_to_buffer()


## What the server keeps with a report: the client, the window, the language, the game played, the match.
static func context(game_id := "") -> Dictionary:
	var platform := OS.get_name()
	for f in ["web_android", "web_ios", "web_macos", "web_windows", "web_linuxbsd"]:  # the browser's system
		if OS.has_feature(f):
			platform += " " + f
	var w := DisplayServer.window_get_size()
	var p := Packs.active()
	return {"version": str(ProjectSettings.get_setting("application/config/version")), "platform": platform,
		"screen": "%dx%d" % [w.x, w.y], "language": TranslationServer.get_locale(),
		"pack": {"id": p.id(), "version": p.version(), "rules_hash": p.rules_hash()} if p else {}, "game": game_id}


## A recording as the server takes it: a WAV, 16-bit PCM, mono, 16 kHz, at most 60 s (the channels
## mixed, the rate changed by linear interpolation). The recording is 16-bit (_take's).
static func wav16k(s: AudioStreamWAV) -> PackedByteArray:
	var w := Wav16k.new(s)
	w.run(INF)
	return w.out


## wav16k in steps: the window converts a long recording a few milliseconds a frame (the game goes on,
## the progress shows).
class Wav16k:
	var out := PackedByteArray()
	var done := 0  # samples written
	var n := 0  # samples in all
	var _d: PackedByteArray  # (read once: AudioStreamWAV.data copies the whole recording on every read)
	var _ch := 1
	var _frames := 0
	var _step := 1.0

	func _init(s: AudioStreamWAV) -> void:
		_d = s.data
		_ch = 2 if s.stereo else 1
		_frames = _d.size() / (2 * _ch)
		_step = float(s.mix_rate) / VOICE_RATE
		n = mini(int(_frames / _step), int(MAX_VOICE) * VOICE_RATE)
		out.resize(44 + n * 2)
		out.encode_u32(0, 0x46464952)  # "RIFF"
		out.encode_u32(4, 36 + n * 2)
		out.encode_u32(8, 0x45564157)  # "WAVE"
		out.encode_u32(12, 0x20746d66)  # "fmt "
		out.encode_u32(16, 16)
		out.encode_u16(20, 1)  # PCM
		out.encode_u16(22, 1)  # mono
		out.encode_u32(24, VOICE_RATE)
		out.encode_u32(28, VOICE_RATE * 2)
		out.encode_u16(32, 2)
		out.encode_u16(34, 16)
		out.encode_u32(36, 0x61746164)  # "data"
		out.encode_u32(40, n * 2)

	## Converts for about ms milliseconds; true when the whole recording is done.
	func run(ms: float) -> bool:
		var until := Time.get_ticks_usec() + ms * 1000.0
		while done < n:
			var last := mini(done + 4000, n)
			for i in range(done, last):
				var at := i * _step
				var a := int(at)
				var b := mini(a + 1, _frames - 1)
				var k := at - a
				var v := 0.0
				for c in _ch:
					v += lerpf(_d.decode_s16((a * _ch + c) * 2), _d.decode_s16((b * _ch + c) * 2), k)
				out.encode_s16(44 + i * 2, clampi(roundi(v / _ch), -32768, 32767))
			done = last
			if Time.get_ticks_usec() >= until:
				break
		return done >= n


## The player's reports with news on the logged-in connections (their reports_unread).
static func unread(tree: SceneTree) -> int:
	var n := 0
	for x in tree.get_nodes_in_group(ServerLink.GROUP):
		if x is ServerLink and x.logged_in():
			n += x.reports_unread
	return n


## The count of the player's reports with news, in the top right corner of a button ("Report a problem",
## "My reports"); hidden at 0.
class Badge:
	extends Label

	func _ready() -> void:
		name = "ReportBadge"
		add_theme_font_size_override("font_size", 14)
		add_theme_stylebox_override("normal", Palette.box(Palette.HEALTH, 10))
		horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		position += Vector2(-14, -8)
		for x in get_tree().get_nodes_in_group(ServerLink.GROUP):
			x.reports_unread_changed.connect(refresh)
		get_tree().node_added.connect(_on_added)  # a connection made later (the corner's badge stays for good)
		refresh()

	func _on_added(n: Node) -> void:
		if n is ServerLink and not n.reports_unread_changed.is_connected(refresh):
			n.reports_unread_changed.connect(refresh)

	func refresh() -> void:
		if not is_inside_tree():  # (its screen is gone, not freed yet)
			return
		var n := ReportView.unread(get_tree())
		text = str(n)
		visible = n > 0


## "Report a problem" as an icon over every screen, right of the friends button (main owns it, over the friends
## overlay), in the same place on every screen, with friends or without. The window opens over it too.
class Corner:
	extends CanvasLayer
	var social: Social
	var button := Button.new()
	var _root := Control.new()

	func _init(s: Social) -> void:
		social = s

	func _ready() -> void:
		name = "ReportCorner"
		layer = social.layer
		_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.theme = Fonts.theme()
		add_child(_root)
		button.name = "ReportButton"
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)  # (no text: the icon sets its height, not a line)
		button.tooltip_text = tr("Report a problem")
		button.pressed.connect(open)
		Icons.attach(button, "report", 28)
		button.add_child(Badge.new())  # the reports with an answer not seen yet
		_root.add_child(button)
		place()

	## Right of the friends button, always there (without friends too: it never moves).
	func place() -> void:
		button.size = Vector2(Social.BUTTON.size.y, Social.BUTTON.size.y)
		button.position = Vector2(Social.BUTTON.end.x + 6, Social.BUTTON.position.y)

	## A game's report names the server's match and goes through its connection.
	func open() -> void:
		Sound.play("click")
		var s = social.screen.session if is_instance_valid(social.screen) and social.screen is MatchView else null
		var srv := s as ServerSession
		ReportView.open(_root, srv.game if srv else "", srv.link if srv and srv.link is ServerLink else null)


## The report as POST /reports takes it (wav: the voice converted already, else converted here).
func report(wav := PackedByteArray()) -> Dictionary:
	if wav.is_empty() and voice:
		wav = wav16k(voice)
	return {"text": _text.text.strip_edges(), "written_at": int(Time.get_unix_time_from_system()), "context": context(game),
		"screen": Marshalls.raw_to_base64(screen) if not screen.is_empty() else "", "voice": Marshalls.raw_to_base64(wav) if not wav.is_empty() else ""}


func _ready() -> void:
	name = "ReportView"
	z_index = 200  # (over the match's menus and cards)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	var style := Palette.box(Palette.TABLE, 12)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", Tactile.panel(style))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 200
	panel.offset_right = -200
	panel.offset_top = 50
	panel.offset_bottom = -50
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(Palette.label(tr("Report a problem"), 26, Palette.ATTACK))
	_text = TextEdit.new()
	_text.name = "Text"
	_text.placeholder_text = tr("What happened? What did you expect?")
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.text_changed.connect(_on_text)
	box.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var shot := VBoxContainer.new()
	shot.name = "ScreenshotBox"
	row.add_child(shot)
	_pic = TextureRect.new()
	_pic.name = "Screenshot"
	_pic.custom_minimum_size = Vector2(192, 108)
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var img := Image.new()
	if not screen.is_empty() and img.load_png_from_buffer(screen) == OK:
		_pic.texture = ImageTexture.create_from_image(img)
	shot.add_child(_pic)
	var remove := _button("Remove", "RemoveScreenshot", func():
		screen = PackedByteArray()
		shot.visible = false)
	shot.add_child(remove)
	shot.visible = not screen.is_empty()
	var vbox := VBoxContainer.new()
	row.add_child(vbox)
	_voice_label = Palette.label("", 18)
	_voice_label.name = "VoiceTime"
	vbox.add_child(_voice_label)
	var vrow := HBoxContainer.new()
	vbox.add_child(vrow)
	vrow.add_child(_button("Record", "Record", _on_record))
	vrow.add_child(_button("Play", "PlayVoice", func():
		if voice:
			_player.stream = voice
			_player.play()))
	vrow.add_child(_button("Remove", "RemoveVoice", func():
		_player.stop()
		voice = null
		_refresh_voice()))
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_status = Palette.label("", 17)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_progress = ProgressBar.new()
	_progress.name = "Progress"
	_progress.visible = false
	box.add_child(_progress)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_send = Palette.button(tr("Send"), "Send")
	_send.pressed.connect(_on_send)
	_send.disabled = true
	buttons.add_child(_send)
	var cancel := Palette.button(tr("Cancel"), "Cancel")
	cancel.pressed.connect(queue_free)
	buttons.add_child(cancel)
	if link and link.logged_in():  # the reports sent before, with the admins' answers
		var mine := Palette.button(tr("My reports"), "MyReports")
		mine.pressed.connect(func(): add_child(ReportsView.new(link, screen)))
		buttons.add_child(mine)
		mine.add_child(Badge.new())
	_refresh_voice()


func _button(text: String, node_name: String, fn: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = tr(text)
	b.pressed.connect(fn)
	return b


func _on_text() -> void:
	if _text.text.length() > MAX_TEXT:
		_text.text = _text.text.left(MAX_TEXT)
		_text.set_caret_line(_text.get_line_count() - 1)
		_text.set_caret_column(_text.get_line(_text.get_line_count() - 1).length())
	if _send.text != tr("Sending…"):
		_send.disabled = _text.text.strip_edges() == ""


# --- the voice message ---------------------------------------------------------------------

func _on_record() -> void:
	if _recording >= 0.0:
		_stop_recording()
		return
	_player.stop()
	if OS.get_name() == "Android":
		OS.request_permission("RECORD_AUDIO")
	var bus := AudioServer.get_bus_index(BUS)
	if bus == -1:
		bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus, BUS)
		AudioServer.set_bus_mute(bus, true)  # (the player does not hear himself)
		var cap := AudioEffectCapture.new()  # (read every frame: AudioEffectRecord needs threads, the browser's build has none)
		cap.buffer_length = 2.0
		AudioServer.add_bus_effect(bus, cap)
	if _mic == null:
		_mic = AudioStreamPlayer.new()
		_mic.stream = AudioStreamMicrophone.new()  # (the browser asks for the microphone here)
		_mic.playback_type = AudioServer.PLAYBACK_TYPE_STREAM  # (the browser's default, a Web Audio sample, plays no microphone)
		_mic.bus = BUS
		add_child(_mic)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectCapture).clear_buffer()
	_pcm = PackedByteArray()
	_mic.play()
	voice = null
	_recording = 0.0
	_refresh_voice()


func _stop_recording() -> void:
	_take()
	_mic.stop()
	voice = null
	if not _pcm.is_empty():
		voice = AudioStreamWAV.new()
		voice.format = AudioStreamWAV.FORMAT_16_BITS
		voice.mix_rate = int(AudioServer.get_mix_rate())
		voice.data = _pcm
	_recording = -1.0
	_refresh_voice()


func _process(delta: float) -> void:
	if _recording < 0.0:
		return
	_recording += delta
	_take()
	if _recording >= MAX_VOICE:
		_stop_recording()
	else:
		_refresh_voice()


## The microphone's frames captured since the last call (or the ones given) join the recording, mixed to mono.
func _take(frames := PackedVector2Array()) -> void:
	if frames.is_empty():
		var cap := AudioServer.get_bus_effect(AudioServer.get_bus_index(BUS), 0) as AudioEffectCapture
		frames = cap.get_buffer(cap.get_frames_available())
	var at := _pcm.size()
	_pcm.resize(at + frames.size() * 2)
	for i in frames.size():
		_pcm.encode_s16(at + i * 2, clampi(roundi((frames[i].x + frames[i].y) * 0.5 * 32767.0), -32768, 32767))


func _exit_tree() -> void:
	if _recording >= 0.0:
		_stop_recording()


static func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


func _refresh_voice() -> void:
	var rec := find_child("Record", true, false) as Button
	if _recording >= 0.0:
		rec.text = tr("Stop")
		_voice_label.text = tr("Recording: %s of %s") % [_clock(_recording), _clock(MAX_VOICE)]
	elif voice:
		rec.text = tr("Record again")
		_voice_label.text = tr("Voice message: %s") % _clock(voice.get_length())
	else:
		rec.text = tr("Record")
		_voice_label.text = tr("A voice message (up to a minute)")
	(find_child("PlayVoice", true, false) as Button).visible = voice != null
	(find_child("RemoveVoice", true, false) as Button).visible = voice != null


# --- sending -------------------------------------------------------------------------------

func _on_send() -> void:
	if _recording >= 0.0:
		_stop_recording()
	_send.disabled = true
	_send.text = tr("Sending…")
	var wav := PackedByteArray()
	if voice:  # a minute's voice takes a while to convert: a few milliseconds a frame, the game goes on
		_status.text = tr("Preparing the voice message…")
		_progress.visible = true
		var w := Wav16k.new(voice)
		while not w.run(8.0):
			_progress.value = 100.0 * w.done / w.n
			await get_tree().process_frame
			if not is_inside_tree():  # (the window was closed)
				return
		wav = w.out
	var r := report(wav)
	if link and link.logged_in():
		_status.text = tr("Sending…") + " " + String.humanize_size(str(r.screen).length() + str(r.voice).length())
		_progress.visible = true
		_progress.indeterminate = true  # (the upload goes on in the background: its bytes are not told)
		link.send_report(r, _on_sent)
	else:
		_send.text = tr("Send")
		_progress.visible = false
		ServerLink.queue_report(r)
		_done(tr("You are not logged in to a server: the report is saved and will be sent after the next login"))


func _on_sent(res: Dictionary) -> void:
	_send.text = tr("Send")
	_progress.visible = false
	if res.has("id"):
		_done(tr("The report is sent. Thank you!"))
	elif res.get("kept", false):
		_done(str(res.error) + "\n" + tr("The report is saved and will be sent after the next login"))
	else:
		_status.text = str(res.error)
		_send.disabled = false  # (the player may fix it: a shorter text, no screenshot)


## Sent or saved: the window can only be closed.
func _done(text: String) -> void:
	_status.text = text
	_send.disabled = true
	(find_child("Cancel", true, false) as Button).text = tr("Close")
