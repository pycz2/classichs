class_name MatchView
extends Control
## The game table. Everything on it is rebuilt from the game state after each
## action; effects (floating numbers, ghosts of dead minions, shake) come from events.
## Input flow: pick a card / attacker / hero power -> (Choose One) -> (position) -> (target).

signal leave
signal arena_back  # an Arena game: back to the Arena's lobby
signal lobby_back  # a game on a server: back to the server's lobby
## Tutorial: the player asked for the next mission.
signal tutorial_next(n: int)  # go on to mission n (its intro first)
signal tutorial_retry(n: int)  # play mission n again

const ENEMY_HERO := Vector2(575, 40)
const OWN_HERO := Vector2(575, 466)
const ENEMY_BOARD_Y := 188.0
const OWN_BOARD_Y := 336.0
const TOOLTIP_POS := Vector2(1035, 160)

## Fixed button texts by node name, set again when the language changes.
const LABELS := {"HistoryButton": "History", "JsonButton": "Position -> JSON", "EmoteButton": "Emote",
	"SettingsButton": "Settings"}
const EMOTES := {"greetings": "Greetings!", "well_played": "Well played!", "thanks": "Thanks.",
	"wow": "Wow!", "oops": "Oops.", "threaten": "I will destroy you!"}

## Online turn timer (seconds), as in the original game: the rope burns in the last seconds.
const TURN_SECONDS := 75.0
const ROPE_SECONDS := 15.0
const MULLIGAN_SECONDS := 45.0


## A turn timer of the active pack's rules.json `timers` (turn, fuse, mulligan), in seconds;
## the constants above are the Classic pack's.
static func timer(name: String) -> float:
	var t = Packs.active().rules().get("timers", {}).get(name) if Packs.active() else null
	return float(t) if t is float or t is int else {"turn": TURN_SECONDS, "fuse": ROPE_SECONDS, "mulligan": MULLIGAN_SECONDS}[name]
const MULLIGAN_WARN := 10.0  # the mulligan's last seconds: red numbers under the cards

var debug_mode := false
## The turn timer runs only in online games against a person.
var timer_enabled := false
## Names shown next to the heroes ("" = You/Opponent).
var player_names: Array = ["", ""]
## The players' pictures by seat (Avatar.LIST; "" = none: a bot, an older game) and, in a ranked game, their
## ranks ({rank, stars, legend}; {} = none): shown by the names.
var player_avatars: Array = ["", ""]
var player_ranks: Array = [{}, {}]
## The players' looks by seat ({back, hero}: Looks; {} = the default back and the base hero) and the board's number
## (Packs.board; -1 = one at random): a server game's, code play's, a replay's; a local game's are this device's
## (the deck's in the request, else the player's) and a bot's the defaults. Set before bind.
var looks: Array = [{}, {}]
var board_pick := -1
## Online opponent's emotes are hidden.
var muted := false
## The online session: a NetSession (peer to peer) or a ServerSession (a game server).
var session: Node
## Set for a game of the Arena: the result shows the Arena's score and leads back to it.
var arena: ArenaSession
## A game on a game server: the result leads back to the server's lobby.
var lobby := false
## The lobby button's words when it leads elsewhere (a tournament game: its page); "" = the lobby.
var lobby_label := ""
## A game watched, not played (a spectator on a server): nothing can be done on the table
## but look, and Leave; full_view: both hands face up.
var watching := false
var full_view := false
## A replay (ReplayView): nothing can be done at the table, both hands are face up, no end screen;
## replay_side is the player at the bottom. Set before the view enters the tree.
var replay := false
var replay_side := 0
## Set for a tutorial mission (hints, turn-end rules, reward screen).
var tutorial: Tutorial
var controller: Match
## What the table shows: the game after the batch of events now playing (the controller's
## game may be further on while the table still animates); refresh() catches it up.
var g: GameView:
	get:
		return _shown
var _shown := GameView.new()

var _layer := Control.new()
var _fx := Control.new()
var _views := {}
var _sel := {}
var _overlay: Control
var _tooltip: CardView
var _tips: KeywordTips
var _history: HistoryPanel
var _tracker: DeckTrackerPanel
var _end_turn: Button
var _end_halo := _Halo.new()  # a green light behind End Turn when nothing is left to do
var _mana: Array[ManaBar] = []
var _piles: Array[DeckPile] = []
var _menu: PanelContainer
var _wheel: Control
var _enemy_menu: PanelContainer
var _hover_hand := -1
## Touch play (the last input was a finger, not a mouse): the hand waits small in the corner
## until tapped open (a tap elsewhere closes it), a tap on a hand card only shows it, and a
## card is played only when dragged above PLAY_LINE (the bottom third is the hand's).
var touch := DisplayServer.is_touchscreen_available()
var _hand_open := false
var _pointer := Vector2.ZERO  # where the last mouse event (a finger's too) was, on the table
const PLAY_LINE := 480.0
var _laid_out := false
var _gap := -1
## A press on a view that may become a drag: {id, at}.
var _press := {}
var _dragging := false
## A Twinspell card held: {spell: its id, view: a ghost of its copy to come, where it stood in the hand} (_twin_ghost).
var _twin := {}
var _arrow := TargetArrow.new()
var _strip := HistoryStrip.new()
## Online: what the opponent points at.
var _opp_arrow := TargetArrow.new()
var _opp_hover := -1
var _opp_look := -1
var _last_intent := {}
var _intent_ms := 0
var _applied_intent := {}
## Full table layouts done (tests check that repeated intents cause none).
var _layouts := 0
## Nothing is left to do this turn: the End Turn button glows green.
var end_turn_ready := false
## Event batches waiting for their animation; while one plays the table is busy.
var _queue: Array = []  # [{events, snap, hist}]: the batch and the game right after it
var _busy := false
## False from a batch that changes the turn until the table has played every queued batch: the game may be in
## our turn while the table still shows the opponent's, and our side shows none of it yet (my_action()).
var _turn_played_out := true
## While a batch plays, step by step: what stands where ({board, hand, secrets: [ids, ids],
## weapon: [id, id]}); {} = everything as in g.
var _stage := {}
var _stage_events: Array = []
var _stage_at := -1  # the batch's last event the table shows
var _flying := {}  # entity id -> CardView: a played card shown big beside the table
var _placed := {}  # entity id -> board slot: a minion the player put down stands there until its summon
var _cast_arrow := TargetArrow.new()  # what a played card, a Battlecry or a hero power aims at
var _hits := {}  # source entity -> its impacts so far in the batch (the k-th plays its k-th `_hit` sound)
var _aim_card := ""  # the card the local player aims with (its `_aim` loop plays), "" for none
var _quests := {}  # Quest (or Secret) entity -> its QUEST_PROGRESS before the batch
var _gone := {}  # entity id -> where its view was when it left the table in this batch (a card moved later comes from there)
var _left := {}  # entity id -> the hand place it left in this batch, -1 none (a Twinspell copy goes there)
var _was_hidden := {}  # the batch's cards shuffled into a deck from a deck (King Togwaggle's swap): they come from the other deck
var _hand_costs := {}  # hand card id -> its cost before the batch (a cost changed without an event: the hand lights up)
var _lit_hands := {}  # player -> true: a step already lit that hand in this batch
var _sog_cards := {}  # player -> the Start of Game card shown big (the cards it shuffles in come from it)
var _orb := SpellOrb.new()  # a targeted spell while it aims: the card becomes its element's light
var _orb_card := -1  # the hand card the orb stands for (-1: none)
## The local player's orders given while the table still animates: carried out
## one by one after the animations, in order (not in the tutorial).
var _pending_acts: Array = []
var _plan_cache := {}  # {game, legal} after those orders ({} = not made yet)
var _drag_home := []  # where a dragged hand card was: [id, position, scale, rotation]
var _final_refresh := false
const BURN_SHADER := preload("res://ui/burn.gdshader")
var _ending := false  # the losing hero's portrait is shattering (the result waits)
var _hold := {}  # id -> true: views an animation moves (the layout leaves them alone)
var _mull_wait := -1  # the player whose mulligan overlay waits for the new cards
## A card that changed its id in place (bounced, transformed): new id -> where it stood.
var _moved := {}
var _from_deck := {}  # the batch's minions summoned out of a deck (_begin_batch)
var _quiet := {}
var _names: Array[Label] = []
var _avatars: Array[Avatar] = []
var _ranks: Array[HBoxContainer] = []
var _hint: Label
var _hint_timer := 0.0
var _bubbles := {}
var _rope := Fuse.new()
var _clock := Label.new()  # the match time and, in online games, the turn's time left
var _match_time := 0.0
var _turn_key := ""
var _bot_side := -1
var _time_left := 0.0
var _mulligan_count: Label  # the mulligan's last seconds ("MulliganTimer"; tick() runs every frame: no search)
## This turn's time (seconds) and whether it started short (a `turn_seconds` minion in play:
## Nozdormu). A short turn gets its usual time back when those minions leave play.
var _turn_limit := 0.0
var _short := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sound.music("battle")
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var board := TextureRect.new()  # the game's board (Classic's: on a tavern table), else the client's backdrop
	board.name = "Board"
	board.texture = Packs.board(Palette.shell_picture(), replay, board_pick)  # (of its era or an earlier one; a replay's seek keeps it)
	board_pick = Packs.board_pick
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.offset_top = -12  # its middle line meets the line between the two rows of minions
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	var lamp := Tactile.board_lamp()  # a warm lamp over the middle, the corners in a cool shadow (null: reduced effects)
	if lamp:
		add_child(lamp)
	_rope.name = "Rope"
	_rope.visible = false
	add_child(_rope)
	for c in [_layer, _fx]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_end_turn = Palette.button(tr("End Turn"), "EndTurn")
	_end_turn.custom_minimum_size = Vector2(140, 52)
	_end_turn.position = Vector2(1132, 296)  # (its middle on the rope's line: Fuse.FROM.y)
	_end_turn.pressed.connect(_on_end_turn)
	_clock.name = "Clock"
	_clock.position = Vector2(1132, 352)
	_clock.size = Vector2(140, 44)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.add_theme_font_size_override("font_size", 15)
	_clock.add_theme_color_override("font_color", Color("f4ead5"))
	_clock.add_theme_color_override("font_outline_color", Color.BLACK)
	_clock.add_theme_constant_override("outline_size", 5)
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.z_index = 5  # (over the deck below it)
	add_child(_clock)
	_end_turn.resized.connect(func():  # a longer text ("Ход соперника") widens it to the left: its right edge stays in the window
		_end_turn.position.x = 1272.0 - _end_turn.size.x
		_end_halo.position = _end_turn.position
		_end_halo.size = _end_turn.size)
	_end_halo.position = _end_turn.position
	_end_halo.size = _end_turn.custom_minimum_size
	_end_halo.visible = false
	add_child(_end_halo)  # behind the button
	add_child(_end_turn)
	if replay:
		for n: Control in [_end_turn, _end_halo, _clock]:
			n.visible = false
	for i in 2:
		var bar := ManaBar.new()
		bar.name = "Mana%d" % i
		bar.position = Vector2(984, 685) if i == 0 else Vector2(984, 9)  # (in the board's mana slots: x 976-1222, y 13-34 and 686-714)
		bar.z_index = 15  # in front of the hand's cards (0..9), behind the one risen under the mouse (20)
		_mana.append(bar)
		add_child(bar)
		var n := Palette.label("", 16)
		n.position = own_name_at() if i == 0 else Vector2(12, 8)
		n.size = Vector2(124, 24)  # (a folded chat stands right of it; a wide name ends in "…")
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_names.append(n)
		add_child(n)
		var av := Avatar.node("", 36)  # (the picture left of the name, the rank on the side towards the board)
		av.name = "Avatar%d" % i
		av.position = Vector2(12, own_name_at().y - 10 if i == 0 else 4)  # (the bottom one over the friends and report buttons)
		av.visible = false
		_avatars.append(av)
		add_child(av)
		var rk := HBoxContainer.new()
		rk.name = "Rank%d" % i
		rk.position = Vector2(52, own_name_at().y - 32 if i == 0 else 30)
		rk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rk.visible = false
		var em := ServerView.RankEmblem.new()
		em.custom_minimum_size = Vector2(28, 28)
		rk.add_child(em)
		rk.add_child(Palette.label("", 15, Palette.SELECTED))
		_ranks.append(rk)
		add_child(rk)
		var pile := DeckPile.new()
		pile.name = "Deck%d" % i
		pile.own = i == 0  # (its place: data/deck_pile.json)
		_piles.append(pile)
		add_child(pile)
	_build_menu()
	_build_emote_wheel()
	add_child(_strip)
	_strip.open_history.connect(func(): _history.visible = not _history.visible)
	add_child(_arrow)
	_cast_arrow.z_index = 65  # over the card shown big and the hand
	add_child(_cast_arrow)
	add_child(_orb)
	_opp_arrow.tint = Color("e03131")
	add_child(_opp_arrow)
	_hint = Palette.label("", 20, Palette.SELECTED)
	_hint.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))  # a dark rim and a dark haze around
	_hint.add_theme_constant_override("outline_size", 8)  # it: readable on a light board too
	_hint.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.01, 0.55))
	_hint.add_theme_constant_override("shadow_outline_size", 26)
	_hint.add_theme_constant_override("shadow_offset_y", 0)
	_hint.add_theme_constant_override("shadow_offset_x", 0)
	_hint.position = Vector2(170, 306)
	_hint.size = Vector2(940, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	_tracker = DeckTrackerPanel.new()
	_tracker.z_index = 90
	_tracker.visible = Settings.data.tracker
	add_child(_tracker)
	_history = HistoryPanel.new()
	_history.z_index = 90
	_history.visible = false
	add_child(_history)


func bind(m: Match) -> void:
	controller = m
	_take_looks(m)
	m.busy = func() -> bool: return _busy
	var fx := SceneFx.make(tutorial.mission.effect) if tutorial else null  # the pack's effect over the board
	if fx:
		add_child(fx)
		move_child(fx, 2)
	add_child(m)
	m.changed.connect(_on_changed)
	m.finished.connect(func(_w):
		_keep_replay()
		refresh())
	if player_names == ["", ""] and m.bots[0] != m.bots[1]:
		var me := m.viewer()
		player_names[me] = Profile.load_name()
		player_avatars[me] = Profile.load_avatar()
		if m.bots[1 - me]:
			_bot_side = 1 - me  # named in _side_name, so the name follows the language
	m.start()
	if m.game.phase == "MULLIGAN" and not replay:
		Sound.music("mulligan")  # the music set's mulligan track, when it has one (refresh: the battle's after it)
	refresh()
	_show_recipes()


## A local game with decks that ended is kept among the last replays (Replay.keep).
func _keep_replay() -> void:
	var m := controller
	if replay or tutorial or debug_mode or m.is_server() or m.setup_req.is_empty():
		return
	var me := 1 - m.remote if m.remote >= 0 else maxi(0, m.bots.find(false))
	var mode := "arena" if arena else ("code" if m.remote >= 0 else ("training" if m.bots.has(true) else "hotseat"))
	var r := Replay.from_match(m, [_side_name(0), _side_name(1)], mode, me, player_avatars)
	r.data.board = board_pick
	for p in 2:
		r.data.players[p].looks = looks[p]
	Replay.keep(r)


## Each side's looks (looks; a local game's: the deck's in the request, else the player's on this device, a bot's
## the defaults) on its deck pile; a network game's board (board_pick).
func _take_looks(m: Match) -> void:
	for p in 2:
		var d = m.setup_req.get("decks", [{}, {}])[p] if m.setup_req.get("decks") is Array else {}
		if looks[p].is_empty() and session == null and not replay and not m.bots[p] and d is Dictionary:
			looks[p] = d.looks if d.get("looks") is Dictionary else {"back": Looks.my_back(), "hero": Looks.my_skin(Decks.card_class(str(d.get("hero", ""))))}
		if p < _piles.size():
			_pile_of(p).back = _back(p)
	var board := get_node_or_null("Board") as TextureRect
	if board and board_pick >= 0 and board_pick != Packs.board_pick:
		board.texture = Packs.board(Palette.shell_picture(), false, board_pick)


## The card back player p's cards show (their owner's; CardBacks.shown) and the hero art (Looks.skin_of).
func _back(p: int) -> String:
	return CardBacks.shown(str(looks[p].get("back", "")))


func _skin(p: int) -> String:
	return str(looks[p].get("hero", ""))


## An online match: the session (and its transport) now live under this view.
func bind_online(m: Match, s: Node) -> void:
	session = s
	timer_enabled = true
	for n in [s, s.transport]:
		if s.transport is ChannelTransport:
			break  # an Arena game: the Arena keeps its session
		if n == null:
			continue  # a server game has no transport of its own
		if n.get_parent() and n.get_parent() != self:
			n.reparent(self)
		elif n.get_parent() == null:
			add_child(n)
	player_names[m.viewer()] = s.player_name
	player_names[m.remote] = s.remote_name
	player_avatars[m.viewer()] = s.player_avatar
	player_avatars[m.remote] = s.remote_avatar
	looks[m.viewer()] = s.player_looks
	looks[m.remote] = s.remote_looks
	if s.board >= 0:
		board_pick = s.board
	if s.get("player_rank") is Dictionary:  # (a server game: ranked ones carry both ranks)
		player_ranks[m.viewer()] = s.player_rank
		player_ranks[m.remote] = s.remote_rank
	s.emote_received.connect(func(p, id):
		if not muted:
			show_emote(p, id))
	s.failed.connect(_on_connection_lost)
	s.intent_received.connect(apply_intent)
	m.refused.connect(_on_refused)
	watching = s.get("watch") == true
	full_view = watching and s.full
	(find_child("MuteButton", true, false) as Button).visible = not watching
	if watching:
		_build_watch_bar()
		_match_time = (Time.get_ticks_msec() - int(s.get("started_ms"))) / 1000.0  # (the game ran before the watching)
	bind(m)


## The spectator's table: an eye under the gear (pressed: a banner says who plays whom)
## and a big Leave in the place of End Turn; the player's own controls (End Turn, emotes, the deck
## tracker) are gone.
func _build_watch_bar() -> void:
	var eye_b := Button.new()
	eye_b.name = "WatchEye"
	eye_b.custom_minimum_size = Vector2(42, 40)
	eye_b.position = Vector2(1236, 50)  # (under the gear, in the deck tracker's place; under the friends button: the report)
	eye_b.tooltip_text = tr("Spectator")
	eye_b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		eye_b.add_theme_stylebox_override(st, Palette.box(Color(0.1, 0.07, 0.05, 0.9 if st == "normal" else 1.0), 20, Color("c9a74a") if st != "normal" else Color("6b5320"), 2))
	Tactile.dress(eye_b)  # (raised, lit; the tactile look)
	Icons.attach(eye_b, "eye", 28)
	add_child(eye_b)
	var bar := PanelContainer.new()
	bar.name = "WatchBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.z_index = 60
	bar.visible = false
	eye_b.pressed.connect(func():
		bar.visible = not bar.visible
		_update_watch_bar())
	var st := Palette.box(Color(0.07, 0.05, 0.03, 0.88), 22, Color("c9a74a"), 2)
	st.content_margin_left = 12
	st.content_margin_right = 18
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	bar.add_theme_stylebox_override("panel", Tactile.panel(st))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	var eye := IconView.new()
	eye.kind = "eye"
	eye.custom_minimum_size = Vector2(32, 32)
	eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(eye)
	var mark := Palette.label(tr("Spectator").to_upper(), 17, Palette.ATTACK)
	mark.name = "SpectatorMark"
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(mark)
	var sep := ColorRect.new()
	sep.color = Color("c9a74a", 0.6)
	sep.custom_minimum_size = Vector2(2, 26)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sep)
	var who := Palette.label("", 22)
	who.name = "WatchTitle"
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(who)
	add_child(bar)
	var leave_b := Palette.button(tr("Leave"), "LeaveWatch")
	leave_b.custom_minimum_size = _end_turn.custom_minimum_size
	leave_b.position = _end_turn.position
	leave_b.add_theme_font_size_override("font_size", 22)
	Icons.attach(leave_b, "cross", 22)
	leave_b.pressed.connect(_leave)
	add_child(leave_b)
	for n in ["TrackerButton", "EmoteWheel"]:
		(find_child(n, true, false) as Control).visible = false
	_tracker.visible = false
	_end_turn.visible = false


## The banner's text and place: "Watching <friend> vs <opponent>", left of the eye.
func _update_watch_bar() -> void:
	var bar := find_child("WatchBar", false, false) as Control
	if bar == null or controller == null:
		return
	(bar.find_child("WatchTitle", true, false) as Label).text = tr("Watching %s vs %s") % [Profile.short(_side_name(viewer())), Profile.short(_side_name(1 - viewer()))]
	if _overlay != null:
		bar.visible = false  # (a result or a message over the table: the banner steps back)
	bar.reset_size()
	bar.position = Vector2(1180.0 - bar.size.x, 50.0 + (40.0 - bar.size.y) / 2.0)


## The server refused a move (the table showed an old state): the queue goes too.
func _on_refused(_error: String) -> void:
	_pending_acts.clear()
	_plan_cache = {}
	_placed.clear()
	show_hint(tr("You can't do that now"), 2.5)
	refresh()


func set_muted(on: bool) -> void:
	muted = on
	var b := find_child("MuteButton", true, false) as Button
	if b:
		b.set_pressed_no_signal(on)
		b.text = tr("Unmute") if on else tr("Mute")  # what a press will do
	if on and controller and _bubbles.has(1 - viewer()) and is_instance_valid(_bubbles[1 - viewer()]):
		_bubbles[1 - viewer()].queue_free()


const EMOTE_COOLDOWN_MS := 1500
var _last_emote_ms := -100000


func send_emote(id: String) -> void:
	if not EMOTES.has(id) or controller == null:
		return
	if Time.get_ticks_msec() - _last_emote_ms < EMOTE_COOLDOWN_MS:
		return  # no emote spam
	_last_emote_ms = Time.get_ticks_msec()
	show_emote(viewer(), id)
	if session:
		session.send_emote(id)


## The hero says the emote in its own words (VoiceLines) when it has them.
func show_emote(p: int, id: String) -> void:
	var hero := g.players[p].hero.card_id
	var skin := Looks.skin_of(hero, _skin(p))  # (a hero skin speaks its own lines when the media has them)
	var own := VoiceLines.text(skin, id)
	show_line(p, own if own != "" else (VoiceLines.text(hero, id) if VoiceLines.text(hero, id) != "" else tr(EMOTES[id])))
	Sound.say(skin if Sound.voice_path(skin, id) != "" else hero, id)  # the hero's recorded line, when the pack has it


## A speech bubble next to player p's hero (emotes, tutorial boss lines).
func show_line(p: int, text: String) -> void:
	if _bubbles.has(p) and is_instance_valid(_bubbles[p]):
		_bubbles[p].queue_free()
	var own := p == viewer()
	var bubble := _Bubble.new()
	var l := Palette.label(text, 20, Color("2a2118"))
	var text_width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	l.custom_minimum_size.x = minf(320.0, text_width + 8)  # set before wrapping, or the label collapses
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("outline_size", 0)
	bubble.add_child(l)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	# its right edge (and tail) just left of the hero, whatever the text's length
	var w := bubble.get_combined_minimum_size().x
	bubble.position = (OWN_HERO if own else ENEMY_HERO) + Vector2(-w - 18, 20 if own else 40)
	_bubbles[p] = bubble
	if not Anim.instant and is_inside_tree():
		bubble.pivot_offset = Vector2(160, 30)
		bubble.scale = Vector2(0.3, 0.3)
		bubble.create_tween().tween_property(bubble, "scale", Vector2.ONE, Anim.d(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var hero: EntityView = _views.get(g.hero(p).id)
		if hero:  # the hero "talks"
			hero.pivot_offset = hero.size / 2.0
			var tw := hero.create_tween()
			for i in 3:
				tw.tween_property(hero, "scale", Vector2(1.05, 0.96), Anim.d(0.09))
				tw.tween_property(hero, "scale", Vector2.ONE, Anim.d(0.09))
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_interval(2.5 if tutorial == null else 4.5)
		tw.tween_property(bubble, "modulate:a", 0.0, 0.5)
		tw.tween_callback(bubble.queue_free)


## Text of the emote bubble currently shown for player p ("" = none).
func bubble_text(p: int) -> String:
	if not _bubbles.has(p) or not is_instance_valid(_bubbles[p]) or _bubbles[p].is_queued_for_deletion():
		return ""
	return (_bubbles[p].get_child(0) as Label).text


func _on_connection_lost(reason: String) -> void:
	if controller.game.game_over:
		return
	var kind: String = session.failure_kind if session else ""
	var box := _open_overlay({"desync": tr("Out of sync"), "ended": tr("The game is over")}.get(kind, tr("Connection lost")))
	_overlay.name = "ConnectionLost"
	var why := Palette.label(reason, 20)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(why)
	if watching:
		timer_enabled = false  # (nobody's turn runs out any more)
		_centered_button(box, tr("Leave"), "LeaveWatch", _leave)
	elif arena:
		_centered_button(box, tr("Back to the Arena"), "BackToArena", _leave)
	elif lobby:
		_centered_button(box, lobby_label if lobby_label != "" else tr("Back to the lobby"), "BackToLobby", _leave)
	else:
		_centered_button(box, tr("Back to Menu"), "BackToMenuLost", _leave)


func _leave() -> void:
	if arena:
		arena_back.emit()  # the Arena's connection stays: its lobby decides what next
		return
	if lobby:
		if session and not controller.game.game_over:
			session.leave()  # leaving a running game on a server loses it
		lobby_back.emit()
		return
	if session:
		session.leave()
	leave.emit()


func _process(delta: float) -> void:
	tick(delta)
	if session:
		_send_intent()
	if not _dragging:
		_track_hand_hover()
		_aim_click_mode()
	_sync_aim()
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hint.text = ""
			_try_tutorial_hint()


## The aim loop follows the local player's arrow: the card it comes from (a targeted spell, a hero power,
## a Battlecry; not an attack) loops its `_aim` sound while the arrow shows.
func _sync_aim() -> void:
	var id := ""
	if _arrow.visible and not _sel.is_empty() and not _targets(_sel.actions).is_empty() and _sel.actions[0].type != "attack":
		var e := g.ent(_sel.id)
		id = e.card_id if e else ""
	if id != _aim_card:
		_aim_card = id
		Sound.aim_start(id)  # ("" only stops the one before)


func _stop_aim() -> void:
	_aim_card = ""
	Sound.aim_stop()


func _exit_tree() -> void:
	if _aim_card != "":
		_stop_aim()


# --- opponent intents (online) ----------------------------------------------------------

func _send_intent() -> void:
	var i := intent_at(get_local_mouse_position())
	var now := Time.get_ticks_msec()
	if i != _last_intent and now - _intent_ms > 100:
		_last_intent = i
		_intent_ms = now
		session.send_intent(i)


## What the local player points at with the mouse at m: an aim, a card of the
## hand, or anything on the table (minion, hero, hero power, weapon, Secret).
func intent_at(m: Vector2) -> Dictionary:
	if _dragging or _sel.get("stage", "") == "target":
		var over := _view_at(m)
		return {"k": "aim", "from": _sel.get("id", -1), "to": over.entity_id if over else -1,
			"x": snappedf(m.x, 8.0), "y": snappedf(m.y, 8.0)}
	if _hover_hand >= 0:
		return {"k": "hover", "i": g.players[viewer()].hand.find(g.ent(_hover_hand))}
	var over := _view_at(m)
	if over and over.get_meta("kind") != "hand":
		return {"k": "look", "id": over.entity_id}
	return {"k": "none"}


## Shows what the opponent points at: their arrow, and in red the card raised in
## their hand or whatever on the table they look at.
func apply_intent(i: Dictionary) -> void:
	if i == _applied_intent:
		return  # nothing new: a stuck or flooding peer costs nothing
	_applied_intent = i
	var hover := -1
	var look := -1
	_opp_arrow.visible = false
	match i.get("k"):
		"hover":
			hover = i.i
		"look":
			look = i.id
		"aim":
			if _views.has(i.from):
				var to: Vector2 = _center_of(i.to) if _views.has(i.to) else Vector2(i.x, 720.0 - i.y)
				_opp_arrow.aim(_center_of(i.from), to, _views.has(i.to))
	if hover != _opp_hover:
		_opp_hover = hover
		_opp_look = look
		refresh()  # the card is raised (refresh puts the glows on too)
	elif look != _opp_look:
		_opp_look = look
		_apply_glows()


# --- drag and drop ------------------------------------------------------------------

func _on_press(v: EntityView) -> void:
	if _hand_small() and _own_hand(v.entity_id):
		_hand_open = true  # the first tap opens the hand; nothing is played by it
		refresh()
		return
	if not my_action() or _overlay != null or (_busy and tutorial != null):
		return
	if _sel.get("stage", "") in ["target", "position"]:
		click_entity(v.entity_id)  # finishing a click-mode choice
		return
	_press = {"id": v.entity_id, "at": _pointer}


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_pointer = (make_input_local(ev) as InputEventMouse).position
	if ev is InputEventScreenTouch or (ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION):
		if not touch:  # (a finger's mouse events come before its touch event)
			touch = true
			refresh()
	elif ev is InputEventMouseMotion and touch:
		touch = false  # a real mouse: the usual hand
		_hand_open = false
		refresh()
	if ev is InputEventMouseButton and ev.device == InputEvent.DEVICE_ID_EMULATION and ev.pressed and _hand_open \
			and not _dragging and not _in_hand(ev.position):
		_hand_open = false  # a tap beside the open hand closes it
		refresh()
	if _wheel.visible and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			and not _wheel.get_children().any(func(b: Control): return b.get_rect().has_point(_pointer)):
		_wheel.visible = false  # a second right click (a tap) anywhere but on an emote closes them
		get_viewport().set_input_as_handled()
		return
	if _press.is_empty() or controller == null:
		return
	if ev is InputEventMouseMotion:
		var m := _pointer
		if not _dragging and m.distance_to(_press.at) > 12.0:
			_start_drag()
		if _dragging:
			_drag_to(m)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		var id: int = _press.id
		var was := _dragging
		_press = {}
		_dragging = false
		_arrow.visible = false
		if was:
			_drop_at(_pointer, id)
		elif not (touch and _own_hand(id)):  # (a tap on a hand card only shows it)
			click_entity(id)


func _start_drag() -> void:
	var id: int = _press.id
	var acts := _actions_for(id)
	if acts.is_empty():
		_press = {}
		click_entity(id)  # shows why it can't be played or attack
		return
	_dragging = true
	_sel = {"id": id, "actions": acts, "dragging": true}
	var dv: EntityView = _views.get(id)
	_drag_home = [id, dv.position, dv.scale.x, dv.rotation] if dv and dv.get_meta("kind") == "hand" else []
	_twin_ghost()
	_apply_glows()
	if not _targets(acts).is_empty():
		for t in _targets(acts):
			if _views.has(t):
				_views[t].set_glow(Palette.TARGET)


## The held Twinspell card's copy to come (the engine adds "<card>ts" to the hand as it is cast) as a ghost in the
## card's hand place: put back, it goes (_drop_twin); played, the copy takes its place (_step_apply). A soft pulse
## of its light unless Reduced effects.
func _twin_ghost() -> void:
	_drop_twin()
	var e := g.ent(_drag_home[0]) if not _drag_home.is_empty() else null
	if e == null or not CardDb.has(e.card_id + "ts"):
		return
	var cv := CardView.make(e.card_id + "ts")
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.face_up = true
	cv.pivot_offset = _views[e.id].pivot_offset
	cv.position = _drag_home[1]
	cv.scale = Vector2(_drag_home[2], _drag_home[2])
	cv.rotation = _drag_home[3]
	cv.self_modulate = CardView.GHOST_TINT
	_fx.add_child(cv)
	if Tactile.fx() and not Anim.instant:
		var tw := cv.create_tween().set_loops()
		tw.tween_property(cv, "self_modulate:a", 0.45, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(cv, "self_modulate:a", CardView.GHOST_TINT.a, 0.7).set_trans(Tween.TRANS_SINE)
	_twin = {"spell": e.id, "view": cv}


## The copy a played Twinspell card adds (its "<card>ts" in the batch) when its ghost waits for it, else -1.
func _twin_copy(ev: Dictionary) -> int:
	if ev.type != "play" or _twin.get("spell", -1) != ev.entity or not is_instance_valid(_twin.get("view")):
		return -1
	for e in _stage_events:
		if e.type == "add_to_hand" and e.player == ev.player and str(e.get("card", "")) == str(ev.get("card", "")) + "ts":
			return int(e.entity)
	return -1


func _drop_twin() -> void:
	if _twin.has("view") and is_instance_valid(_twin.view):
		_twin.view.queue_free()
	_twin = {}


func _actions_for(id: int) -> Array:
	return _legal().filter(func(a):
		match a.type:
			"play": return a.entity == id
			"attack": return a.attacker == id
			"hero_power": return id == g.players[viewer()].hero_power.id
		return false)


func _view_at(m: Vector2) -> EntityView:
	for id in _views:
		var v: EntityView = _views[id]
		if v.get_meta("kind") != "hand" and Rect2(v.position, v.size * v.scale).has_point(m):
			return v
	return null


func _drag_to(m: Vector2) -> void:
	if _sel.is_empty() or not _dragging:
		_end_drag()
		return
	var id: int = _sel.id
	var v: EntityView = _views.get(id)
	var e := g.ent(id)
	var targets := _targets(_sel.actions)
	var over := _view_at(m)
	var hot := over != null and targets.has(over.entity_id)
	if e.zone == "HAND":
		var is_minion := e.is_minion()
		var aiming := not is_minion and not targets.is_empty() and m.y < (PLAY_LINE if touch else TableLayout.HAND_Y - 40)
		if v:
			v.z_index = 50
			v.rotation = 0.0
			v.scale = Vector2(0.9, 0.9)
			v.position = m - v.pivot_offset + Vector2(0, CardView.SIZE.y * 0.45)
			v.modulate.a = 1.0
		if aiming:  # the card turns into its spell's light, where the arrow starts
			_set_orb(id, _orb_at())
			_arrow.aim(_orb_at(), m, hot)
		else:
			_set_orb(-1)
			_arrow.visible = false
		var gap := -1
		if is_minion and m.y > OWN_BOARD_Y - 40 and m.y < OWN_BOARD_Y + 150 and g.players[viewer()].board.size() < 7:
			gap = TableLayout.board_index(m.x, g.players[viewer()].board.size())
		if gap != _gap:
			_gap = gap
			refresh()
	else:
		var src: EntityView = _views.get(id)
		if src:
			_arrow.aim(src.position + src.size * src.scale / 2.0, m, hot)


func _drop_at(m: Vector2, id: int) -> void:
	var gap := _gap
	_gap = -1
	var e := g.ent(id)
	var v: EntityView = _views.get(id)
	if v and _orb_card == id:  # the spell comes out of its light: played from there, or back into the hand from there
		var k := 0.3
		v.scale = Vector2(k, k)
		v.position = _orb.position - v.pivot_offset * (1.0 - k) - v.size * k / 2.0
	_set_orb(-1)
	if v:
		v.modulate.a = 1.0
	if _sel.is_empty():
		refresh()
		return
	var over := _view_at(m)
	var targets := _targets(_sel.actions)
	if e.zone == "HAND":
		if m.y > (PLAY_LINE if touch else TableLayout.HAND_Y - 20):
			cancel()  # back into the hand
			return
		var positions := []
		for a in _sel.actions:
			if a.get("pos", -1) >= 0 and not positions.has(a.pos):
				positions.append(a.pos)
		if positions.size() > 1:
			var pos := gap if gap >= 0 else TableLayout.board_index(m.x, g.players[viewer()].board.size())
			_sel.actions = _sel.actions.filter(func(a): return a.pos == pos)
			_sel.pos = pos
		if not e.is_minion() and over and targets.has(over.entity_id):
			_sel.actions = _sel.actions.filter(func(a): return _target_of(a) == over.entity_id)
			_sel.target = over.entity_id
		_sel.erase("dragging")
		_advance()
	elif over and targets.has(over.entity_id):
		_sel.actions = _sel.actions.filter(func(a): return _target_of(a) == over.entity_id)
		_sel.target = over.entity_id
		_advance()
	elif targets.is_empty():
		_advance()  # an untargeted hero power dragged out
	else:
		cancel()


## In click mode the arrow follows the mouse from the chosen source; a minion
## waiting for its place opens a gap under the mouse.
func _aim_click_mode() -> void:
	if controller == null:
		return
	var stage: String = _sel.get("stage", "")
	var m: Vector2 = get_meta("mouse", get_local_mouse_position())  # (a shots driver sets "mouse")
	if stage == "target" and _placing() >= 0 and m.y > TableLayout.HAND_Y + 30:
		cancel()  # the arrow led back into the hand: the minion goes back, not played
		return
	if stage == "target" and _views.has(_sel.id):
		var src: EntityView = _views[_sel.id]
		var over := _view_at(m)
		var from := src.position + src.size * src.scale / 2.0
		if _aiming_spell(_sel.id):  # a spell from the hand: its light aims, not the card
			_set_orb(_sel.id, _orb_at())
			from = _orb_at()
		_arrow.aim(from, m, over != null and _targets(_sel.actions).has(over.entity_id))
	elif _arrow.visible:
		_arrow.visible = false
	if _orb_card >= 0 and stage != "target":
		_set_orb(-1)
	if stage == "position":
		var gap := TableLayout.board_index(m.x, g.players[viewer()].board.size())
		if gap != _gap:
			_gap = gap
			refresh()
	elif _gap >= 0 and not _dragging:
		_gap = -1
		refresh()


## End Turn: wood (or the theme's colours) while moves are left, glowing green (and pulsing) when none are.
func _style_end_turn() -> void:
	_end_halo.visible = end_turn_ready
	for st in [["normal", 1.0], ["hover", 1.15], ["pressed", 0.85]]:
		_end_turn.add_theme_stylebox_override(st[0], Tactile.button(Fonts.end_turn(end_turn_ready, st[1]), st[0]))
	var text := Palette.tc("end_turn.text")
	if text.a > 0.0:
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			_end_turn.add_theme_color_override(c, text)
	if _end_turn.has_meta("pulse"):
		(_end_turn.get_meta("pulse") as Tween).kill()
		_end_turn.remove_meta("pulse")
	_end_turn.modulate = Color.WHITE
	if end_turn_ready and not Anim.instant and is_inside_tree():
		var tw := _end_turn.create_tween().set_loops()
		tw.tween_property(_end_turn, "modulate", Color(1.25, 1.25, 1.25), 0.6)
		tw.tween_property(_end_turn, "modulate", Color.WHITE, 0.6)
		_end_turn.set_meta("pulse", tw)


## The hand card under the mouse rises (by slot, so a rising card never loses the hover).
func _track_hand_hover() -> void:
	if controller == null or _overlay != null or _menu.visible or find_child("SettingsView", false, false):
		return
	var hand := g.players[viewer()].hand
	var m: Vector2 = get_meta("mouse", get_local_mouse_position())  # (a shots driver sets "mouse")
	var id := -1
	if m.y > TableLayout.HAND_Y - (TableLayout.HOVER_LIFT if _hover_hand >= 0 else 10.0) and not hand.is_empty() and not _hand_small():
		var fan := TableLayout.hand(hand.size(), true)
		var best := INF
		for i in hand.size():
			var cx: float = fan[i].pos.x + CardView.SIZE.x * fan[i].scale / 2.0
			if absf(m.x - cx) < best and absf(m.x - cx) < CardView.SIZE.x * 0.7:
				best = absf(m.x - cx)
				id = hand[i].id
	if id != _hover_hand:
		_hover_hand = id
		refresh()
		var e := g.ent(id)
		if e:  # beside where the raised card ends up
			var i := hand.find(e)
			var f: Dictionary = TableLayout.hand(hand.size(), true, i)[i]
			_show_tips(e.card_id, Rect2(f.pos, CardView.SIZE * f.scale), e)  # (with what changed on it: Echo by an aura)
		elif _tooltip == null:
			_show_tips("", Rect2())


func _build_menu() -> void:
	var gear := Button.new()
	gear.name = "MenuButton"
	gear.custom_minimum_size = Vector2(40, 40)
	gear.position = Vector2(1236, 4)
	gear.tooltip_text = tr("Menu")
	gear.pressed.connect(func(): _menu.visible = not _menu.visible)
	Icons.attach(gear, "gear", 30)
	add_child(gear)
	var deck := Button.new()  # the deck tracker, under the gear (left of it covered the opponent's mana)
	deck.name = "TrackerButton"
	deck.custom_minimum_size = Vector2(40, 40)
	deck.position = gear.position + Vector2(0, 46)
	deck.tooltip_text = tr("Deck Tracker")
	deck.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		deck.add_theme_stylebox_override(st, Palette.box(Color(0.1, 0.07, 0.05, 0.9 if st == "normal" else 1.0), 20, Color("c9a74a") if st != "normal" else Color("6b5320"), 2))
	Tactile.dress(deck)  # (raised, lit; the tactile look)
	deck.pressed.connect(func():
		Settings.data.tracker = not Settings.data.tracker
		Settings.save()
		_tracker.slide(Settings.data.tracker)
		refresh())
	Icons.attach(deck, "cards", 28)
	add_child(deck)
	_menu = PanelContainer.new()
	_menu.name = "GameMenu"
	_menu.z_index = 100
	_menu.visible = false
	_menu.add_theme_stylebox_override("panel", Tactile.panel(Palette.box(Color(0.1, 0.07, 0.05, 0.95), 10, Color("c9a74a"), 2)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_menu.add_child(box)
	var items := [["History", "HistoryButton", func(): _history.visible = not _history.visible],
		["Settings", "SettingsButton", open_settings]]
	if debug_mode:
		items.append(["Position -> JSON", "JsonButton", show_json])
	if not replay:  # (a replay is left by its own bar)
		items.append(["Concede", "Concede", _on_concede])
	for it in items:
		var b := Palette.button(tr(it[0]), it[1])
		b.custom_minimum_size = Vector2(220, 42)
		var fn: Callable = it[2]
		b.pressed.connect(func():
			_menu.visible = false
			fn.call())
		box.add_child(b)
	add_child(_menu)
	_menu.position = Vector2(1036, 50)


func _build_emote_wheel() -> void:
	_wheel = Control.new()
	_wheel.name = "EmoteWheel"
	_wheel.z_index = 100
	_wheel.visible = false
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spots := [Vector2(-190, -10), Vector2(-200, 40), Vector2(-190, 90), Vector2(130, -10), Vector2(140, 40), Vector2(130, 90)]
	var ids := EMOTES.keys()
	for i in ids.size():
		var b := Button.new()
		b.name = "Emote_" + ids[i]
		b.text = tr(EMOTES[ids[i]])
		b.custom_minimum_size = Vector2(190, 40)
		b.position = OWN_HERO + spots[i]
		b.add_theme_stylebox_override("normal", Palette.box(Color("f4ead5"), 20, Color("2a2118"), 3))
		b.add_theme_stylebox_override("hover", Palette.box(Color("fff8e8"), 20, Color("c9a74a"), 3))
		Tactile.dress(b)  # (raised, lit; the tactile look)
		b.add_theme_color_override("font_color", Color("2a2118"))
		b.add_theme_color_override("font_hover_color", Color("2a2118"))
		var e: String = ids[i]
		b.pressed.connect(func():
			_wheel.visible = false
			send_emote(e))
		_wheel.add_child(b)
	add_child(_wheel)
	_enemy_menu = PanelContainer.new()
	_enemy_menu.name = "EnemyMenu"
	_enemy_menu.z_index = 100
	_enemy_menu.visible = false
	_enemy_menu.position = ENEMY_HERO + Vector2(140, 20)
	var mute := Palette.button(tr("Mute"), "MuteButton")
	mute.toggle_mode = true
	mute.visible = false
	mute.toggled.connect(func(on):
		_enemy_menu.visible = false
		set_muted(on))
	_enemy_menu.add_child(mute)
	add_child(_enemy_menu)


## Emotes may be sent (not in the tutorial, only by a human side).
func emotes_allowed() -> bool:
	return tutorial == null and not watching and not replay and controller != null and not controller.bots[viewer()]


## Right click: your hero opens the emotes, the online opponent's hero the mute option.
func _on_right_click(v: EntityView) -> void:
	var e := g.ent(v.entity_id)
	if e == null or not e.is_hero():
		cancel()
		return
	_end_drag()  # (a long press on a hero: the press is no attack)
	if e.controller == viewer():
		_wheel.visible = emotes_allowed() and not _wheel.visible
	elif session and not watching:
		_enemy_menu.visible = not _enemy_menu.visible


## Runs the turn timer (online games; local ones while Nozdormu shortens the turn): the rope
## in the last seconds, then the turn ends by itself (Match.timeout).
func tick(delta: float) -> void:
	_update_clock(delta)
	if controller == null or controller.game.game_over:
		_rope.visible = false
		return
	_reset_timer()  # a new turn gets its full time even while the table is animating
	if not _timed():
		_rope.visible = false
		return
	_time_left -= delta
	if controller.is_server() and controller.time_left() >= 0.0:
		_time_left = controller.time_left()  # the server's clock (it plays the timeout moves itself)
	var mull := controller.game.phase == "MULLIGAN"
	var roped := _time_left <= timer("fuse") and not mull
	if roped and not _rope.visible and controller.game.current == viewer() and not watching:
		Sound.say(controller.game.players[viewer()].hero.card_id, "time")  # the rope starts burning
	var was := _rope.left if _rope.visible else 0.0
	_rope.visible = roped  # the mulligan has its numbers instead
	_rope.end_x = _end_turn.position.x
	_rope.left = _time_left / timer("fuse")
	if roped and was > 0.0 and _rope.left <= 0.0:
		_rope_boom()
	var count: Label = _mulligan_count if is_instance_valid(_mulligan_count) else null
	if count:
		count.visible = mull and _time_left <= MULLIGAN_WARN and not controller.game.players[viewer()].mulliganed
		count.text = str(int(ceil(maxf(0.0, _time_left))))
	if mull and not watching and controller.game.players[viewer()].mulliganed and not controller.game.players[1 - viewer()].mulliganed and not _mulligan_waiting(viewer()):
		show_hint(tr("Waiting for the opponent…"), 0.5)  # (the mulligan screen says it while it stays)
	if _time_left > 0.0:
		return
	var me := viewer()
	if not timer_enabled and controller.game.phase != "MULLIGAN":
		me = controller.game.current  # a local game: whoever's turn it is, a bot or the other person too
	if (controller.game.phase == "MULLIGAN" and not controller.game.players[me].mulliganed) or (controller.game.phase != "MULLIGAN" and controller.game.current == me):
		_end_drag()
		_sel = {}
		controller.timeout(me)


## The rope's fire reached End Turn (the turn's time is out): a bang, the button spins over to the other side's
## turn (around its upright middle line), the table shakes.
func _rope_boom() -> void:
	Sound.play("fuse_boom" if Sound.path_for("fuse_boom") != "" else "hit_big")
	TableFx.spawn(_fx, "hurt", Vector2(_end_turn.position.x, Fuse.FROM.y), Color("ffb347"))
	if Match.shake_enabled:
		_shake(1.5)
	_set_end_side(_end_turn.get_meta("side", "own") != "own", true)


## Whether turns are timed now: online games always; local ones (training, hotseat, the debug table too) while a
## short turn runs (Nozdormu: 15 seconds a turn, whoever plays). Not in the tutorial, replays or watching.
func _timed() -> bool:
	if timer_enabled:
		return true
	return _short and not controller.is_server() and tutorial == null and not replay and not watching


## Under End Turn: the time since the match began (counting up) and, when the turn
## has a time limit, the time left in this turn (counting down, full again each turn).
func _update_clock(delta: float) -> void:
	if controller == null:
		return
	if not controller.game.game_over:
		_match_time += delta
	var timed := _timed() and not controller.game.game_over
	var t := tr("Game %s") % _mmss(_match_time)
	if timed:
		t += "\n" + tr("Turn %s") % _mmss(maxf(0.0, _time_left))
	_clock.text = t
	_clock.add_theme_color_override("font_color", Color("ff8a5b") if timed and _time_left <= timer("fuse") else Color("f4ead5"))


static func _mmss(seconds: float) -> String:
	var s := int(ceil(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _reset_timer() -> void:
	var key := "M" if controller.game.phase == "MULLIGAN" else "%d:%d" % [controller.game.turn, controller.game.current]
	var short: int = controller.game.turn_seconds if controller.game.phase != "MULLIGAN" else 0
	if key != _turn_key:
		_turn_key = key
		_short = short > 0
		_turn_limit = timer("mulligan") if controller.game.phase == "MULLIGAN" else timer("turn")
		if _short:
			_turn_limit = minf(short, _turn_limit)
		_time_left = _turn_limit
	elif _short and short <= 0:  # Nozdormu left play: the turn's usual time is back
		_short = false
		_time_left += timer("turn") - _turn_limit
		_turn_limit = timer("turn")


var _started_lines := false


## At the start the two heroes say their opening lines, one's own first.
func _start_lines() -> void:
	if _started_lines or g.players.size() < 2:
		return
	_started_lines = true
	Sound.say(g.players[viewer()].hero.card_id, "start")
	if is_inside_tree():
		get_tree().create_timer(2.6).timeout.connect(_enemy_start_line)


func _enemy_start_line() -> void:
	if not g.game_over:
		Sound.say(g.players[1 - viewer()].hero.card_id, "start")


## Shows the next tutorial hint only when nothing else is on the banner (an
## unread hint or a "Choose a target" prompt), so hints never overwrite each other.
func _try_tutorial_hint() -> void:
	if tutorial == null or _hint_timer > 0.0 or not _sel.is_empty() or g.game_over:
		return
	var hint := tutorial.next_hint(g, viewer())
	if hint != "":
		show_hint(hint, 7.0)


# --- state helpers ----------------------------------------------------------

func viewer() -> int:
	return replay_side if replay else controller.viewer()


## True when the local human may act now (and the table has shown the turn's start).
func my_action() -> bool:
	return not watching and not replay and not controller.game.game_over and not controller.bots[controller.actor()] \
		and controller.actor() == viewer() and _turn_played_out


func _legal() -> Array:
	return _planned().legal.filter(func(a): return a.player == viewer()) if my_action() else []


## The state the next order is checked against: the game after the orders still
## waiting in the queue.
func _plan() -> GameView:
	return _planned().game


func _planned() -> Dictionary:
	if _pending_acts.is_empty():
		return controller.plan([])
	if _plan_cache.is_empty():
		_plan_cache = controller.plan(_pending_acts)
	return _plan_cache


## Carries out an order now, or queues it while the table animates.
func _act(a: Dictionary) -> void:
	if a.is_empty():
		return
	_stop_aim()  # (the order goes: its effect comes next)
	var e := g.ent(a.get("entity", -1))
	var minion: bool = a.type == "play" and a.get("pos", -1) >= 0 and e != null and e.is_minion()
	if (_busy or controller.waiting() or not _pending_acts.is_empty()) and tutorial == null:
		_pending_acts.append(a)
		_plan_cache = {}
		if minion:  # it waits in its place for the table, not in the hand (it looked refused)
			_placed[e.id] = a.pos
			_drag_home = []
			var v: EntityView = _views.get(e.id)
			if v:  # (the layout waits for the table: the card goes down on its slot by hand)
				var n := g.players[viewer()].board.size()
				var at := Vector2(TableLayout.board_x(mini(a.pos, n), n + 1), OWN_BOARD_Y) + TableLayout.MINION / 2.0
				_glide(v, at - v.pivot_offset - (v.size / 2.0 - v.pivot_offset) * 0.6, 0.6)
		else:
			_return_dragged()
		_apply_glows()
		return
	if minion:
		_placed[e.id] = a.pos  # it stays where it was put while the game plays it
		_drag_home = []  # (put down: not back to the hand, also when its Battlecry's target came after the drop)
	if not controller.submit(a).get("ok", true):
		_placed.erase(a.get("entity", -1))
	_apply_glows()  # (an order sent can't be taken back: what acted stops glowing now, not when its animation or state comes)


## The orders waiting for the animations, in order; an order that is no longer
## possible (the turn ended, a target died) drops it and the rest.
func _release_orders() -> void:
	while not _pending_acts.is_empty() and not _busy and not controller.waiting():
		var a: Dictionary = _pending_acts.pop_front()
		_plan_cache = {}
		var r := controller.submit(a)
		if not r.ok:
			_pending_acts.clear()
			_placed.clear()
			refresh()
			show_hint(tr("The queued moves were cancelled: they are no longer possible"), 3.0)
	_apply_glows()


## A hand card dropped as a queued order goes back to its place until its turn comes.
## (While the table animates the layout waits, so the card is put back by hand.)
func _return_dragged() -> void:
	if _drag_home.size() == 4 and not _dragging:
		var v: EntityView = _views.get(_drag_home[0])
		if v:
			_glide(v, _drag_home[1], _drag_home[2], _drag_home[3])
		_drag_home = []
		_drop_twin()


func show_hint(text: String, seconds := 2.0) -> void:
	_hint.text = text
	_hint_timer = seconds


# --- rendering ----------------------------------------------------------------

func open_settings() -> void:
	var s := SettingsView.new()
	s.link = session.link if session is ServerSession and session.link is ServerLink else null
	s.z_index = 100
	s.back.connect(s.queue_free)
	s.language_changed.connect(relabel)
	s.art_changed.connect(func():  # card art or card back
		for v in _views.values():
			v.queue_redraw()
		for p in _piles:
			p.queue_redraw())
	add_child(s)


## Sets the fixed texts again in the current language.
func relabel() -> void:
	for n in LABELS:
		var b := find_child(n, true, false) as Button
		if b:
			b.text = tr(LABELS[n])
	set_muted(muted)  # Mute or Unmute
	for id in EMOTES:
		(_wheel.get_node("Emote_" + id) as Button).text = tr(EMOTES[id])
	_history.relabel()
	_tracker.relabel()
	if _overlay and _overlay.name != "ConnectionLost":
		_close_overlay()  # refresh() builds it again in the new language
	refresh()


func refresh() -> void:
	var t0 := Time.get_ticks_usec()
	_refresh()
	PerfLog.time("layout", t0)


func _refresh() -> void:
	if _busy and not _final_refresh:
		_apply_glows()  # the layout changes when the running animation ends
		_return_dragged()
		return
	if not _busy:
		_show(controller.game.snapshot, controller.game.history.size())
	for id in _placed.keys():  # played (or no longer playable): the game has it now
		if g.ent(id) == null or g.ent(id).zone != "HAND":
			_placed.erase(id)
	var me := viewer()
	var opp := g.opponent(me)
	var want := {}
	_layout_side(opp, false, want)
	_layout_side(me, true, want)
	_reconcile(want)
	_moved.clear()
	_quiet.clear()
	_layouts += 1
	_laid_out = true
	for i in 2:
		var p := g.players[[me, opp][i]]
		_mana[i].set_values(p.mana, p.max_mana, p.overload_locked, p.overload_owed)
		_names[i].text = Profile.short(_side_name(p.index))
		_show_player(i, p.index)
		if _stage.is_empty():  # (while a batch plays its steps count the cards leaving and coming)
			_piles[i].count = p.deck_count
		_piles[i].hand = p.hand.size()
	var hovered := g.ent(_hover_hand)  # the crystals a card would spend blink, when there is mana for it
	var price := g.cost(hovered) if hovered and hovered.zone == "HAND" else 0
	_mana[0].set_preview(price if price > 0 and price <= g.players[viewer()].mana and my_action() and g.phase == "PLAY" else 0)
	_end_turn.disabled = not (my_action() and g.phase == "PLAY" and g.pending.is_empty())
	var ready := not _end_turn.disabled and _legal().all(func(a): return a.type in ["end_turn", "concede"])
	if ready != end_turn_ready:
		end_turn_ready = ready
		_style_end_turn()
	if not _busy:  # (while a batch plays its turn step turns it: once, not back and forth with each layout)
		_set_end_side(my_action() or g.game_over)
	var concede := find_child("Concede", true, false) as Button
	if concede:
		concede.text = tr("Leave") if watching else (tr("Menu") if g.game_over else tr("Concede"))
	_update_watch_bar()
	_apply_glows()
	_history.update_from(g, me)
	_strip.update_from(g, me)
	_reset_timer()
	if _tracker.visible:
		_tracker.update_from(g, me)
	if g.phase != "MULLIGAN":
		Sound.mulligan_done()
	_refresh_overlay()
	if tutorial:
		var line := tutorial.boss_line(g)
		if line != "":
			show_line(g.opponent(me), line)
		_try_tutorial_hint()


## The player's own name: over the friends and report buttons, which are in the same corner on every screen (Social).
static func own_name_at() -> Vector2:
	return Vector2(12, Social.BUTTON.position.y - 28)


## Plate i (0 = the bottom one) shows player p's picture left of the name and, in a ranked game, the rank's
## emblem and number ("Rank 5", "Legend 12": not the stars) between the name and the board.
func _show_player(i: int, p: int) -> void:
	_avatars[i].card = str(player_avatars[p]) if Avatar.valid(player_avatars[p]) else ""
	_avatars[i].visible = _avatars[i].card != ""
	_names[i].position.x = 52.0 if _avatars[i].visible else 12.0
	_names[i].size.x = 84.0 if _avatars[i].visible else 124.0  # (the folded chat stands right of it)
	var r = player_ranks[p]
	_ranks[i].visible = r is Dictionary and not r.is_empty()
	if _ranks[i].visible:
		(_ranks[i].get_child(0) as ServerView.RankEmblem).rank = r
		_ranks[i].get_child(0).queue_redraw()
		(_ranks[i].get_child(1) as Label).text = rank_short(r)


## "Rank 5" or "Legend 12" ({rank, legend}: rank 0 = Legend, `legend` its number when known).
static func rank_short(r: Dictionary) -> String:
	if int(r.get("rank", 25)) == 0:
		var n := int(r.legend) if r.get("legend") is float or r.get("legend") is int else 0
		return TranslationServer.translate("Legend") + (" %d" % n if n > 0 else "")
	return TranslationServer.translate("Rank %d") % int(r.get("rank", 25))


func _side_name(p: int) -> String:
	if p == _bot_side and player_names[p] == "":
		return CardText.name(tutorial.mission.boss) if tutorial else tr("Bot")
	if player_names[p] == Profile.DEFAULT_NAME:
		return tr("Player")
	if player_names[p] != "":
		return player_names[p]
	if controller.bots[0] == controller.bots[1]:
		return tr("Player %d") % (p + 1)
	return tr("You") if p == viewer() else tr("Opponent")


func _slot_x(i: int, n: int) -> float:
	return TableLayout.board_x(i, n, _gap if n == g.players[viewer()].board.size() else -1)


## What should be on the table: id -> {kind, pos, scale, rot, z, own}.
func _layout_side(p: int, own: bool, want: Dictionary) -> void:
	var pl := g.players[p]
	var hero_pos := OWN_HERO if own else ENEMY_HERO
	want[pl.hero.id] = {"kind": "hero", "pos": hero_pos}
	if not pl.hero_power.has("LOCKED"):
		want[pl.hero_power.id] = {"kind": "power", "pos": hero_pos + Vector2(150, 30 if own else 42)}  # (the opponent's a little lower)
	var staged := not _stage.is_empty()
	var weapon: GameView.Ent = g.ent(_stage.weapon[p]) if staged else pl.weapon
	if weapon:
		want[weapon.id] = {"kind": "weapon", "pos": hero_pos + Vector2(-100, 30 if own else 42)}
	var secrets: Array = _ents(_stage.secrets[p]) if staged else pl.secrets
	for i in secrets.size():  # on a half circle along the portrait's round top, both sides; over the hero (z 1: a new hero comes later)
		var a := deg_to_rad(-90.0 + (i - (secrets.size() - 1) / 2.0) * 26.0)
		var at := hero_pos + Vector2(65, 66) + Vector2(cos(a) * 78.0, sin(a) * 62.0)  # (round the portrait's round top, a bit flattened: clear of the minions)
		if KeywordTips.keywords_of(secrets[i].card_id).has("QUEST"):  # a Quest: in sight of both, with its progress
			want[secrets[i].id] = {"kind": "quest", "pos": at - Vector2(24, 24), "z": 1}
		else:
			want[secrets[i].id] = {"kind": "secret", "pos": at - Vector2(18, 18), "hide": not own and not full_view, "z": 1}
	var board: Array = _ents(_stage.board[p]) if staged else pl.board.duplicate()
	var placed := _placed.duplicate() if own else {}  # minions put down: they stand in their places
	if own and _placing() >= 0:  # (one waiting for its Battlecry target too)
		placed[_placing()] = _placing_pos()
	for id in placed:
		if g.ent(id) and not board.any(func(b): return b.id == id):
			board.insert(clampi(placed[id], 0, board.size()), g.ent(id))
	var n := board.size()
	var gap := _gap if own and placed.is_empty() else -1
	for i in n:
		want[board[i].id] = {"kind": "minion", "pos": Vector2(TableLayout.board_x(i, n, gap), OWN_BOARD_Y if own else ENEMY_BOARD_Y)}
	var hand: Array = (_ents(_stage.hand[p]) if staged else pl.hand).filter(func(e): return not placed.has(e.id))
	if own and not replay and (g.phase == "MULLIGAN" or (_overlay != null and _overlay.name == "Mulligan")) and not Anim.instant:
		hand = []  # the cards are on the mulligan screen; they come down into the hand after it
	var hover := -1
	if own:
		for i in hand.size():
			if hand[i].id == _hover_hand:
				hover = i
	var fan := TableLayout.hand_small(hand.size()) if own and _hand_small() else TableLayout.hand(hand.size(), own, hover)
	if full_view and not own:
		fan = TableLayout.open_hand(hand.size())
	elif replay and not own:
		fan = TableLayout.hand_open_top(hand.size())
	for i in hand.size():
		var f: Dictionary = fan[i]
		if not own and i == _opp_hover:  # the card the opponent is looking at
			f = f.duplicate()
			f.pos += Vector2(-6, 46)
			f.scale = 0.62
			f.z = 20
		want[hand[i].id] = {"kind": "hand", "pos": f.pos, "scale": f.scale, "rot": f.rot, "z": f.z, "own": own}


func _hand_small() -> bool:
	return touch and not _hand_open and not _dragging and not watching  # (a spectator sees the hands where they are)


func _own_hand(id: int) -> bool:
	var e := g.ent(id)
	return e != null and e.zone == "HAND" and e.controller == viewer()


## Whether a point is on the open hand (its fan, the raised card too).
func _in_hand(at: Vector2) -> bool:
	var n := g.players[viewer()].hand.size()
	if n == 0:
		return false
	var fan := TableLayout.hand(n, true)
	var top := TableLayout.HAND_Y - (TableLayout.HOVER_LIFT if _hover_hand >= 0 else 30.0)
	return at.y > top and at.x > fan[0].pos.x - 40.0 and at.x < fan[n - 1].pos.x + TableLayout.CARD.x + 40.0


func _ents(ids: Array) -> Array:
	return ids.map(func(id): return g.ent(id)).filter(func(e): return e != null)


## The minion card waiting for its Battlecry target (it stands on the board), or -1.
func _placing() -> int:
	if _sel.get("stage", "") != "target":
		return -1
	var e := g.ent(_sel.get("id", -1))
	return e.id if e and e.zone == "HAND" and e.is_minion() and e.controller == viewer() else -1


func _placing_pos() -> int:
	return _sel.get("pos", _sel.actions[0].get("pos", 0) if not _sel.actions.is_empty() else 0)


func _make_view(e: GameView.Ent, spec: Dictionary) -> EntityView:
	var v: EntityView
	match spec.kind:
		"hero":
			v = HeroView.make(e, g)
		"power":
			v = PowerView.make(e, g, PowerView.Kind.POWER)
		"weapon":
			v = PowerView.make(e, g, PowerView.Kind.WEAPON)
		"secret":
			v = PowerView.make(e, g, PowerView.Kind.SECRET, spec.get("hide", false))
		"quest":
			v = PowerView.make(e, g, PowerView.Kind.QUEST)
		"minion":
			v = MinionView.make(e, g)
		"hand":
			var cv := CardView.make(e.card_id)
			cv.face_up = spec.own or replay or (full_view and e.card_id != "")
			cv.pivot_offset = Vector2(CardView.SIZE.x / 2.0, CardView.SIZE.y)
			v = cv
	v.set_meta("kind", spec.kind)
	if v is CardView:
		v.back = _back(e.controller)
	elif v is HeroView:
		v.skin = _skin(e.controller)
	v.clicked.connect(_on_press)
	v.right_clicked.connect(_on_right_click)
	v.hovered.connect(_on_hover)
	return v


## Brings the views in line with the wanted layout: new views come in from where
## they start (the deck, the card that was played), others glide to their new
## place, and views of things that left the table go away.
func _reconcile(want: Dictionary) -> void:
	var from := {}
	for id in _views.keys():
		var v: EntityView = _views[id]
		if want.has(id) and v.get_meta("kind") == want[id].kind:
			continue
		_views.erase(id)
		if want.has(id):  # the same card in a new form (a card in hand became a minion)
			from[id] = v.position + v.size * v.scale / 2.0
			_drop(v, false)
		else:
			if v.has_method("sync") and _stage.is_empty():
				v.sync()  # a dying minion fades out with its last numbers
			_drop(v, not _quiet.has(id))
	for id in want:
		var spec: Dictionary = want[id]
		var e := g.ent(id)
		var v: EntityView = _views.get(id)
		var rise := false
		if v == null:
			v = _make_view(e, spec)
			_views[id] = v
			_layer.add_child(v)
			var start: Vector2 = spec.pos
			var s0 := 1.0
			if not _laid_out:
				pass
			elif from.has(id) or _moved.has(id):  # a card that became a minion, a bounced or transformed one
				start = from.get(id, _moved.get(id)) - v.size / 2.0
				s0 = 0.9
			elif spec.kind == "hand":  # drawn from the deck: laid over the deck's top card as it is seen, it lifts off
				var pile: DeckPile = _piles[0] if spec.own else _piles[1]
				var fit := pile.top_fit(v.size)
				s0 = fit.scale
				v.rotation = fit.rot
				start = fit.center - v.pivot_offset - (v.size / 2.0 - v.pivot_offset).rotated(fit.rot) * s0
				rise = true
			else:
				s0 = 0.3
				start = spec.pos + v.size * 0.35
			v.position = start
			v.scale = Vector2(s0, s0)
			if not _stage.is_empty():
				_rewind(v)
		elif v is MinionView or v is HeroView or v is PowerView:
			if _stage.is_empty() or v is PowerView:
				v.sync()  # (while a batch plays, its steps change the numbers)
		if v is CardView:
			v.face_up = spec.own or replay or (full_view and e.card_id != "")
			if v.face_up:
				v.show_entity(e, g)
		if _hold.has(id):
			continue  # an attacker in mid-leap
		if not (_dragging and id == _press.get("id", -1)):
			v.z_index = spec.get("z", 0)
		var sc: float = spec.get("scale", 1.0)
		var pos: Vector2 = spec.pos
		if spec.kind == "hand":  # fan cards turn around their bottom centre
			pos = spec.pos + Vector2(CardView.SIZE.x * sc / 2.0, CardView.SIZE.y * sc) - v.pivot_offset
		if _dragging and id == _press.get("id", -1) and spec.kind == "hand":
			continue  # the dragged card follows the mouse
		if rise and not Anim.instant and is_inside_tree():
			v.set_meta("home", pos + v.size * sc / 2.0)  # (where it goes: _home_of)
			_draw_out(v, _piles[0] if spec.own else _piles[1], pos, sc, spec.get("rot", 0.0))
			continue
		_glide(v, pos, sc, spec.get("rot", 0.0))


## A drawn card comes out of its deck's niche: back first (the deck's back), it rises straight up out of the opening,
## turning upright; the player's own turns its face to them there; then it flies to its hand.
func _draw_out(v: CardView, pile: DeckPile, pos: Vector2, sc: float, rot: float) -> void:
	var face := v.face_up
	v.face_up = false
	v.queue_redraw()
	var s_out := maxf(v.scale.x, 0.55)
	var at := _over_niche(v, pile, s_out)
	var up := v.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	up.tween_property(v, "position", at, Anim.d(0.2))
	up.tween_property(v, "rotation", 0.0, Anim.d(0.2))
	up.tween_property(v, "scale", Vector2(s_out, s_out), Anim.d(0.2))
	up.chain()
	if face:  # turned over, edge on, to its face
		up.tween_property(v, "scale:x", 0.0, Anim.d(0.07)).set_ease(Tween.EASE_IN)
		up.chain().tween_callback(func(): v.face_up = true; v.queue_redraw())
		up.chain().tween_property(v, "scale:x", s_out, Anim.d(0.07)).set_ease(Tween.EASE_OUT)
	else:
		up.tween_interval(Anim.d(0.05))
	up.chain().tween_callback(_glide.bind(v, pos, sc, rot))
	v.set_meta("tw", up)


## Where a card (scaled s) stands upright just above its deck's niche: a drawn one on its way out, one going in (the
## node's position for that).
func _over_niche(v: Control, pile: DeckPile, s: float) -> Vector2:
	var r := pile.get_global_rect()
	var o := pile.opening()
	var half := v.size * s / 2.0
	var c := Vector2(minf(r.position.x + o.get_center().x, 1280.0 - half.x - 6.0), r.position.y + o.position.y - half.y - 8.0)
	return c - v.pivot_offset - (v.size / 2.0 - v.pivot_offset) * s


func _glide(v: Control, pos: Vector2, s := 1.0, rot := 0.0, dur := 0.3) -> void:
	v.set_meta("home", pos + v.size * s / 2.0)  # the centre it goes to (_home_of)
	if v.has_meta("tw"):
		var old: Tween = v.get_meta("tw")
		if old and old.is_valid():
			old.kill()
	if Anim.instant or not is_inside_tree() or (v.position == pos and v.scale.x == s and v.rotation == rot):
		v.position = pos
		v.scale = Vector2(s, s)
		v.rotation = rot
		return
	var tw := v.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "position", pos, Anim.d(dur))
	tw.tween_property(v, "scale", Vector2(s, s), Anim.d(dur))
	tw.tween_property(v, "rotation", rot, Anim.d(dur))
	v.set_meta("tw", tw)


## Removes a view; gone=true plays a fade (death, discard), false removes it at once.
func _drop(v: EntityView, gone: bool) -> void:
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _stage.is_empty():
		_gone[v.entity_id] = v.position + v.size * v.scale / 2.0
	if Anim.instant or not gone or not is_inside_tree():
		_layer.remove_child(v)
		v.queue_free()
		return
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 0.0, Anim.d(0.45))
	tw.tween_property(v, "scale", v.scale * 0.6, Anim.d(0.45))
	tw.tween_property(v, "position", v.position + v.size * v.scale * 0.2, Anim.d(0.45))
	tw.chain().tween_callback(v.queue_free)


func _apply_glows() -> void:
	for v in _views.values():
		v.set_glow(Color.TRANSPARENT)
	_own_glows()
	# what the online opponent points at: a red mark, over this player's own glow
	var opp := 1 - viewer()
	var looked := _opp_look
	if _opp_hover >= 0 and _opp_hover < g.players[opp].hand.size():
		looked = g.players[opp].hand[_opp_hover].id
	for id in _views:
		_views[id].set_opp_mark(id == looked)
	for a in _pending_acts:  # what waits in the queue is marked as chosen
		var id: int = {"play": a.get("entity", -1), "attack": a.get("attacker", -1),
			"hero_power": g.players[viewer()].hero_power.id}.get(a.type, -1)
		if _views.has(id):
			_views[id].set_glow(Palette.SELECTED)


## This player's glows: the chosen card and its targets, or what can be played.
func _own_glows() -> void:
	var legal := _legal()
	if not _sel.is_empty():
		var sv: EntityView = _views.get(_sel.id)
		if sv:
			sv.set_glow(Palette.SELECTED)
		var host := _fuse_host(g.ent(_sel.id), _gap)  # a Magnetic minion held left of a Mech: that Mech lights up
		if _views.has(host):
			_views[host].set_glow(Palette.COMBO)
		if _sel.get("stage", "") == "target":
			for id in _targets(_sel.actions):
				if _views.has(id):
					_views[id].set_glow(Palette.TARGET)
		return
	var plan := _plan()
	for a in legal:
		var id: int = {"play": a.get("entity", -1), "attack": a.get("attacker", -1),
			"hero_power": g.players[viewer()].hero_power.id}.get(a.type, -1)
		if _views.has(id):  # a card whose condition holds now (the engine's glow: Combo on…) yellow, else green
			var lit: bool = a.type == "play" and plan.ent(id) != null and plan.ent(id).glow
			var e := g.ent(id)  # a Rush minion that came this turn may hit only minions (the engine's only_minions_now)
			var rush: bool = a.type == "attack" and e != null and e.has("EXHAUSTED") and e.has("RUSH") and not e.has("CHARGE")
			_views[id].set_glow(Palette.COMBO if lit else Palette.RUSH if rush else Palette.PLAYABLE)


## The friendly minion a Magnetic minion put at board place gap fuses into (the one there, right of it: of its race,
## not Dormant), -1 for none.
func _fuse_host(e: GameView.Ent, gap: int) -> int:
	var board: Array = g.players[viewer()].board
	if e == null or gap < 0 or gap >= board.size() or e.zone != "HAND" or not e.has("MODULAR"):
		return -1
	var h: GameView.Ent = board[gap]
	var every := str(Packs.active().rules().get("every_race", "")) if Packs.active() else ""  # (an Amalgam: every race)
	return h.id if e.race() != "" and h.race() != "" and h.race() in [e.race(), every] and not h.has("UNTOUCHABLE") else -1


# --- input --------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if _sel.get("stage", "") == "position" and ev.position.y > OWN_BOARD_Y - 20 and ev.position.y < OWN_BOARD_Y + 140:
				click_board(_pos_from_x(ev.position.x))
			elif _views.has(_hover_hand) and ev.position.y > TableLayout.HAND_Y and _sel.is_empty():
				_on_press(_views[_hover_hand])  # below the raised card, where it was: still that card
			else:
				cancel()


func _pos_from_x(x: float) -> int:
	return TableLayout.board_index(x, g.players[viewer()].board.size())


func cancel() -> void:
	_stop_aim()
	_end_drag()
	_drop_twin()
	if not _sel.is_empty():
		_sel = {}
		refresh()


## Drops any drag in progress: the arrow hides and the card goes back to the hand.
func _end_drag() -> void:
	_set_orb(-1)
	if _dragging and _views.has(_press.get("id", -1)):
		_views[_press.id].modulate.a = 1.0
	_press = {}
	_dragging = false
	_arrow.visible = false
	_gap = -1


func click_entity(id: int) -> void:
	if not my_action() or _overlay != null:
		return
	var board := g.players[viewer()].board
	var e := g.ent(id)
	if _sel.get("stage", "") == "position" and board.has(e):
		# A click on one of your minions picks the slot on that side of it.
		var i := board.find(e)
		var right: bool = get_global_mouse_position().x > _views[id].global_position.x + _views[id].size.x / 2.0
		click_board(i + 1 if right else i)
		return
	if _sel.is_empty():
		_select(id)
	elif _sel.get("stage", "") == "target" and _targets(_sel.actions).has(id):
		_sel.actions = _sel.actions.filter(func(a): return _target_of(a) == id)
		_sel.target = id
		_advance()
	elif id == _sel.id:
		cancel()
	else:
		cancel()
		_select(id)


func click_board(pos: int) -> void:
	if _sel.get("stage", "") != "position":
		return
	_sel.actions = _sel.actions.filter(func(a): return a.pos == pos)
	_sel.pos = pos
	_advance()


func _select(id: int) -> void:
	var acts := _legal().filter(func(a):
		match a.type:
			"play": return a.entity == id
			"attack": return a.attacker == id
			"hero_power": return id == g.players[viewer()].hero_power.id
		return false)
	if acts.is_empty():
		var e := g.ent(id)
		var hero := g.players[viewer()].hero.card_id
		if e and e.zone == "HAND" and e.controller == viewer():
			var poor := g.cost(e) > g.players[viewer()].mana
			show_hint(tr("Not enough mana") if poor else tr("You can't play this card now"))
			Sound.say(hero, "error_need_mana" if poor else "error_play")
		elif e and e.controller == viewer() and (e.is_minion() or e.is_hero()):
			show_hint(tr("This character can't attack now"))
			Sound.say(hero, error_of(e))
		return
	_sel = {"id": id, "actions": acts}
	_advance()


## Why one's own minion or hero can't attack, as the hero's error line (voice kind).
static func error_of(e: GameView.Ent) -> String:
	if int(e.tags.get("ATTACKS", 0)) > 0:
		return "error_i_attacked" if e.is_hero() else "error_minion_attacked"
	if e.is_hero() and e.atk() <= 0:
		return "error_need_weapon"
	if e.is_minion() and e.has("EXHAUSTED") and not e.has("CHARGE"):
		return "error_summon_sickness"
	return "error_generic"


func _target_of(a: Dictionary) -> int:
	return a.defender if a.type == "attack" else a.target


func _targets(acts: Array) -> Array:
	var out := []
	for a in acts:
		var t := _target_of(a)
		if t >= 0 and not out.has(t):
			out.append(t)
	return out


func _advance() -> void:
	var acts: Array = _sel.actions
	if acts.is_empty():
		_sel = {}
		refresh()
		return
	var choices := []
	for a in acts:
		if a.get("choice", -1) >= 0 and not choices.has(a.choice):
			choices.append(a.choice)
	if choices.size() > 1 and not _sel.has("choice"):
		_show_choose_one(choices)
		return
	var positions := []
	for a in acts:
		if a.get("pos", -1) >= 0 and not positions.has(a.pos):
			positions.append(a.pos)
	if positions.size() > 1 and not _sel.has("pos"):
		_sel.stage = "position"
		show_hint(tr("Choose a place on the board"), 3.0)
		refresh()
		return
	if not _targets(acts).is_empty() and not _sel.has("target"):
		_sel.stage = "target"
		show_hint(tr("Choose a target"), 3.0)
		refresh()
		return
	var a: Dictionary = acts[0]
	_sel = {}
	_act(a)
	if _overlay == null:
		refresh()


func _on_end_turn() -> void:
	if _busy and tutorial != null:
		return
	if tutorial and my_action():
		var why := controller.end_turn_block(viewer())
		if why != "":
			show_hint(why, 3.0)
			return
	if my_action() and _legal().any(func(a): return a.type == "end_turn"):
		_sel = {}
		_act({"type": "end_turn", "player": viewer()})


func _on_concede() -> void:
	if g.game_over or watching:
		_leave()
		return
	var box := _open_overlay(tr("Concede the match?"), true)
	_overlay.name = "ConcedeConfirm"
	var p := viewer() if not controller.bots[viewer()] else controller.actor()
	_centered_button(box, tr("Concede"), "ConfirmConcede", func():
		_close_overlay()
		controller.submit({"type": "concede", "player": p}))
	_centered_button(box, tr("Keep playing"), "KeepPlaying", _close_overlay)


## Keyword boxes beside a big card ("" hides them).
func _show_tips(card_id: String, rect: Rect2, e: GameView.Ent = null) -> void:
	if _tips:
		_tips.queue_free()
		_tips = null
	if card_id == "":
		return
	_tips = KeywordTips.make(card_id, e)
	if _tips.get_child_count() == 0:
		_tips.free()
		_tips = null
		return
	_tips.z_index = 95
	add_child(_tips)
	_tips.beside(rect)


func _on_hover(v: EntityView, on: bool) -> void:
	var e := g.ent(v.entity_id)
	if e and e.zone == "HAND" and e.controller == viewer():
		return  # the card itself rises in the hand; _track_hand_hover shows its keyword boxes
	if _tooltip:
		_tooltip.queue_free()
		_tooltip = null
	_show_tips("", Rect2())
	if not on or _dragging or _sel.get("stage", "") == "target":
		return  # no card pop-ups while aiming
	var quest: bool = v.get_meta("kind") == "quest"  # a Quest: both players see it
	var open: bool = v is CardView and v.face_up and e != null and e.card_id != ""  # (a spectator's or a replay's open hand)
	if e == null or (e.zone == "HAND" and e.controller != viewer() and not open) or (e.zone == "SECRET" and e.controller != viewer() and not quest):
		return
	_tooltip = CardView.make(e.card_id, 1.8)
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.z_index = 70  # over the clock and the decks
	if e.zone != "SECRET":
		_tooltip.show_entity(e, g)
		_tooltip.silenced = e.silenced
	_tooltip.position = TOOLTIP_POS
	add_child(_tooltip)
	_show_tips(e.card_id, Rect2(_tooltip.position, _tooltip.size), e if e.zone == "PLAY" or quest else null)  # (a Quest: its progress)


# --- events and effects ---------------------------------------------------------

func _on_changed(events: Array) -> void:
	var t0 := Time.get_ticks_usec()
	_on_changed_now(events)
	PerfLog.time("on_changed", t0)


func _on_changed_now(events: Array) -> void:
	events = twinspells(events)
	var item := {"events": events, "snap": controller.game.snapshot, "hist": controller.game.history.size()}
	if Anim.instant or not is_inside_tree():
		_show(item.snap, item.hist)
		_effects_now(events)
		_release_orders()
		return
	_queue.append(item)
	if events.any(func(e): return e.type == "turn_start"):
		_turn_played_out = false
	if not _busy:
		_play_queue()


func _play_queue() -> void:
	_busy = true
	while not _queue.is_empty():
		await _animate(_queue.pop_front())
	_busy = false
	_turn_played_out = true
	refresh()
	_release_orders()  # the next queued order starts its own animation


## The table shows the game as it was right after a batch (its snapshot) and the history up to it.
func _show(snap: Dictionary, hist: int) -> void:
	var live := controller.game
	if not is_same(_shown.snapshot, snap):
		_shown.start_decks = live.start_decks
		_shown.update(snap)
	if _shown.history.size() != hist:
		_shown.history = live.history.slice(0, hist)


## Plays one batch as its steps, one after another (steps()): each card played, each
## hit, heal, buff, summon, death, draw… The board shows the game between the steps (the
## events tell what changed); at the end it is laid out from the game after the batch.
func _animate(item: Dictionary) -> void:
	_begin_batch(item)
	for st in steps(item.events, _aimed(item)):
		await _play_step(st)
	_end_batch()
	if item.events.any(func(e): return e.type == "game_over"):
		_shatter_losers()
	await _wait(0.15)


## The target the batch's attack was ordered at (its action in the history), -1 = not known
## (an online opponent's attack: the server sends what happened, not what was asked).
func _aimed(item: Dictionary) -> int:
	var hist: Array = controller.game.history if controller else []
	var n: int = item.get("hist", 0)
	if n < 1 or n > hist.size():
		return -1
	var a: Dictionary = hist[n - 1].get("action", {})
	return int(a.get("defender", -1)) if a.get("type", "") == "attack" else -1


## Before the steps: the table still shows the game before the batch (the lists of what stands
## where come from it); g becomes the game after it (its cards are known there).
func _begin_batch(item: Dictionary) -> void:
	var st := {"board": [], "hand": [], "secrets": [], "weapon": []}
	var ids := func(list: Array) -> Array: return list.map(func(e): return e.id)
	for p in 2:
		var pl := g.players[p]
		st.board.append(ids.call(pl.board))
		st.hand.append(ids.call(pl.hand))
		st.secrets.append(ids.call(pl.secrets))
		st.weapon.append(pl.weapon.id if pl.weapon else -1)
	_hits = {}
	_quests = {}  # a Quest's progress before the batch: when it goes up, its `_progress` sound at the end
	for e in g.players[0].secrets + g.players[1].secrets:
		_quests[e.id] = int(e.tags.get("QUEST_PROGRESS", 0))
	_from_deck = {}  # minions summoned out of a deck (Recruit, Deathlord): cards the table did not show (or showed in a deck)
	_was_hidden = {}
	var known := int(g.snapshot.get("next_id", 0))
	for ev in item.events:
		var was := g.ent(int(ev.get("entity", -1)))
		if ev.type == "summon":
			if (was == null and int(ev.entity) < known) or (was != null and was.zone == "DECK"):
				_from_deck[int(ev.entity)] = true
		elif ev.type == "to_deck" and ((was == null and int(ev.entity) < known) or (was != null and was.zone == "DECK")):
			_was_hidden[int(ev.entity)] = true
	_gone = {}
	_left = {}
	_lit_hands = {}
	_hand_costs = {}
	for p in 2:
		for e in g.players[p].hand:
			if e.card_id != "":
				_hand_costs[e.id] = g.cost(e)
	_show(item.snap, item.hist)
	for v in _views.values():  # a hero's attack: the game's after the batch (a weapon, the turn) less its buffs, which come with their steps
		if v is HeroView and g.ent(v.entity_id):
			v.s._atk = g.hero_atk(g.ent(v.entity_id))
			for ev in item.events:
				if ev.type == "buff" and int(ev.get("target", -1)) == v.entity_id and not ev.has("set_atk"):
					v.s._atk -= int(ev.get("atk", 0))
	_stage = st
	_stage_events = item.events
	_stage_at = -1
	if item.events.any(func(e): return e.type == "game_over"):
		_ending = true  # the result waits for the losing hero to shatter


## After the steps: everything as in the game after the batch.
func _end_batch() -> void:
	if _twin.has("spell") and not _own_hand(_twin.spell) and not _dragging:
		_drop_twin()  # (its spell went without a copy: countered)
	for id in _quests:
		var q := g.ent(id)
		if q and q.zone == "SECRET" and int(q.tags.get("QUEST_PROGRESS", 0)) > _quests[id]:
			Sound.play(Sound.card_sound(q.card_id, "progress"))
	_quests = {}
	_stage = {}
	_stage_events = []
	_cast_arrow.visible = false
	for id in _flying:
		_fade_card(_flying[id])
	_flying.clear()
	for p in _sog_cards:
		_fade_card(_sog_cards[p])
	_sog_cards.clear()
	_final_refresh = true
	refresh()
	_final_refresh = false
	_light_changed_hands()


## The events with each Twinspell copy (the engine adds it to the hand just before its spell's `play` event) after
## that event, made by that spell ("twin": it flies from the spell shown big to the hand place the spell left).
static func twinspells(events: Array) -> Array:
	var out := events.duplicate()
	for i in out.size() - 1:
		var a: Dictionary = out[i]
		var p: Dictionary = out[i + 1]
		var copy := str(p.get("card", "")) + "ts"
		if a.type == "add_to_hand" and p.type == "play" and p.get("kind", "") == "spell" and a.player == p.player \
				and str(a.get("card", "")) in ["", copy] and CardDb.has(copy):
			out[i] = p
			out[i + 1] = a.merged({"by": p.card, "by_id": p.entity, "twin": true})
	return out


## The batch's events as the steps the table shows one after another: [{k, evs, at}], at =
## the index of the step's last event. Simultaneous things are one step (an attack's two hits
## with a Divine Shield popping, a Flamestrike's hits, a death phase); a card's random hits are
## one step each. An attack with something on its way (a Secret, Truesilver's heal) stops
## half-way ("attack" with pause), those steps play, then "strike" lands the hits (it has no
## events when the attack came to nothing). aimed: the target the attack was ordered at (a
## Secret may change it: Misdirection, Noble Sacrifice), -1 = not known.
static func steps(events: Array, aimed := -1) -> Array:
	var out := []
	var strike := {}  # a paused attack: {at (the index of its hits or where it ends), a, d}
	var aims := {}  # a minion played with a target: it aims once it stands on the board
	var secrets := {}  # Secrets (and Quests) played: they go up to the hero when their spell is done
	var extra := false  # an extra turn begins (Time Warp): its turn step says so
	var bounced := {}  # the cards a bounce makes (the bounce step brings them in); cards cast when drawn (their own step)
	for ev in events:
		if ev.type == "return_to_hand":
			bounced[ev.get("new", -1)] = true
		elif ev.type == "cast_when_drawn":
			bounced[ev.entity] = true
	var power: int = events.find_custom(func(e): return e.type == "hero_power")
	if power >= 0:  # its effects come before it in the events
		out.append({"k": "power", "evs": [events[power]], "at": -1})
		if int(events[power].get("target", -1)) >= 0:
			out.append({"k": "aim", "src": events[power].entity, "to": events[power].target, "evs": [], "at": -1})
	var i := 0
	while i < events.size():
		var ev: Dictionary = events[i]
		var j := i + 1  # the first event after this step
		var k := ""
		if not strike.is_empty() and i == strike.at:
			var hit := func(e): return _attack_hit(e, strike.a, strike.d)
			j = _freezes(events, _run(events, i, hit), [strike.a, strike.d]) if hit.call(ev) else i
			out.append({"k": "strike", "evs": events.slice(i, j), "at": maxi(i, j) - 1, "attacker": strike.a, "defender": strike.d})
			strike = {}
			i = maxi(i, j)  # (no hits: the event here is a step of its own)
			continue
		match ev.type:
			"play":
				k = "play"
			"summon":
				k = "summon"
				j = _run(events, i, func(e): return e.type == "summon" and e.get("by_id", -1) == ev.get("by_id", -1) and ev.has("by_id"))
			"attack":
				k = "attack"
				var h := j  # the attack's hits (or its end: after_attack, the batch's end)
				while h < events.size() and not _attack_hit(events[h], ev.attacker, ev.defender) and events[h].type != "after_attack":
					h += 1
				if h > j:
					strike = {"at": h, "a": ev.attacker, "d": ev.defender}
				else:
					while j < events.size() and _attack_hit(events[j], ev.attacker, ev.defender):
						j += 1
					j = _freezes(events, j, [ev.attacker, ev.defender])
			"damage", "heal", "buff", "freeze", "silence", "divine_shield_lost", "destroy", "armor":
				k = "hit"
				var src = ev.get("by_id", ev.get("source", -2))
				if not (ev.type == "damage" and _one_by_one(ev)):
					var seen := {}
					var kinds: Array = COLD + ["heal"] if COLD.has(ev.type) else NUMBERS if NUMBERS.has(ev.type) else [ev.type]  # (a Frostbolt's hit and its freeze land together)
					j = _run(events, i, func(e):
						var t := "%s %s" % [e.type, e.get("target", e.get("player"))]
						if not kinds.has(e.type) or e.get("by_id", e.get("source", -2)) != src or (seen.has(t) and e.type != "heal"):
							return false  # (Lifesteal before patch 10.0.0.22611: a heal of the hero for each hit)
						seen[t] = true
						return true)
				else:  # a random hit's Lifesteal heal lands with it
					while j < events.size() and events[j].type == "heal" and events[j].get("by_id", events[j].get("source", -2)) == src:
						j += 1
			"transform", "take_control":
				k = "hit"
			"return_to_hand":
				k = "bounce"
			"death":
				k = "death"
				j = _run(events, i, func(e): return e.type == "death")
			"draw", "add_to_hand", "to_hand":  # (to_hand: from the deck without a draw, Ancient Harbinger)
				k = "" if bounced.has(ev.entity) else "card"
			"add_to_deck", "to_deck":  # cards shuffled into a deck (one after another, from where each comes)
				k = "shuffle"
				j = _run(events, i, func(e): return e.type in ["add_to_deck", "to_deck"])
			"hero_power_changed":  # a new Hero Power (Justicar Trueheart, Baku the Mooneater)
				k = "power_changed"
			"fuse":  # Magnetic: the played Mech goes into the one right of where it was put, never landing
				k = "fuse"
			"discard":
				k = "discard"
			"equip":
				k = "equip"
			"secret_revealed":
				k = "secret"
			"cast_when_drawn":  # from the deck to where played cards show, for both players, as a spell played
				k = "topdeck"
			"reveal", "start_of_game":  # a deck's card shown to both players, staying where it is (Seeping Oozeling,
				k = "reveal"  # Dragon's Fury; Baku the Mooneater and Genn Greymane as the game starts)
			"battlecry":  # a Battlecry repeated (Shudderwock): its card shows for a moment, an arrow to its target
				k = "replay"
			"faded":  # Echo copies go away at the end of the turn, together
				k = "fade"
				j = _run(events, i, func(e): return e.type == "faded")
			"joust":
				k = "joust"
			"after_spell":
				k = "spell_done"
			"fatigue", "burn":
				k = ev.type
			"removed_from_deck":  # cards destroyed in a deck (Gnomeferatu, Keening Banshee, Fel Reaver): they burn together
				k = "burn"
				j = _run(events, i, func(e): return e.type == "removed_from_deck")
			"mulligan_chosen":
				k = "mulligan"
				while j < events.size() and not (events[j].type == "mulligan" and events[j].player == ev.player):
					j += 1
				j = mini(j + 1, events.size())
			"turn_start":
				k = "turn"
			"extra_turn":
				extra = true
			"quest_done":
				k = "quest"
		if k == "":
			i = j
			continue
		var st := {"k": k, "evs": events.slice(i, j), "at": j - 1}
		if k == "spell_done":
			st["secret"] = secrets.has(ev.entity)
		if k == "turn" and extra:
			st["extra"] = true
			extra = false
		if k == "attack" and not strike.is_empty():
			st["pause"] = true
			st["aimed"] = aimed if aimed >= 0 else ev.defender
		out.append(st)
		if k == "play":
			if ev.get("secret", false) or ev.get("task", false):
				secrets[ev.entity] = true
			if int(ev.get("target", -1)) >= 0:
				if ev.get("kind", "") == "minion":
					aims[ev.entity] = ev.target
				else:
					out.append({"k": "aim", "src": ev.entity, "to": ev.target, "evs": [], "at": i})
		if k == "replay" and int(ev.get("target", -1)) >= 0:
			out.append({"k": "aim", "src": ev.entity, "to": ev.target, "evs": [], "at": i})
		if k == "summon":
			for e in st.evs:
				if aims.has(e.entity):
					out.append({"k": "aim", "src": e.entity, "to": aims[e.entity], "evs": [], "at": j - 1})
		i = j
	if not strike.is_empty():  # the attack ended on the way (the attacker or its target gone)
		out.append({"k": "strike", "evs": [], "at": events.size() - 1, "attacker": strike.a, "defender": strike.d})
	return out


## A spell's or a blow's damage and its freeze are one step (Frostbolt, Blizzard, Cone of Cold: hit and frozen together).
const COLD := ["damage", "freeze", "divine_shield_lost"]
## One source's buffs, armor and heals are one step too (Shapeshift, Claw, Bite: the attack and the armor go up together).
const NUMBERS := ["buff", "armor", "heal"]


## The freezes right after an attack's blow (past its after_attack), by one of its two on one of its two (Water
## Elemental): they land with it. Returns the end of the step (j when there are none).
static func _freezes(events: Array, j: int, ids: Array) -> int:
	var k := j
	while k < events.size() and events[k].type == "after_attack":
		k += 1
	var f := k
	while f < events.size() and events[f].type == "freeze" and ids.has(events[f].get("by_id", -1)) and ids.has(events[f].get("target", -1)):
		f += 1
	return f if f > k else j


## An event of an attack's blow: the two hits, a Divine Shield or armor taking one, a Lifesteal heal of a hit.
static func _attack_hit(e: Dictionary, a: int, d: int) -> bool:
	if e.has("by"):
		return false
	match e.type:
		"damage", "heal":
			return e.get("source", -1) in [a, d]
		"divine_shield_lost", "armor_lost":
			return e.get("target", -1) in [a, d]
	return false


## The end of a run of events from i on that all pass ok (the first one always belongs).
static func _run(events: Array, i: int, ok: Callable) -> int:
	ok.call(events[i])
	var j := i + 1
	while j < events.size() and ok.call(events[j]):
		j += 1
	return j


## A card that hits random targets several times (Arcane Missiles, Avenging Wrath, Mad
## Bomber…): its hits come one after another.
static func _one_by_one(ev: Dictionary) -> bool:
	var by: String = ev.get("by", "")
	if by == "":
		return false
	var cast := TableFx.named(by, "cast")
	if cast != "":
		return cast == "missiles"
	var text = CardDb.card(by).get("text", {})
	return text is Dictionary and str(text.get("enUS", "")).to_lower().contains("random")


## One step: what leads up to it (a card flying out, an arrow, a bolt), the change on the
## table, and what follows it (numbers, effects, sounds).
func _play_step(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0] if not st.evs.is_empty() else {}
	match st.k:
		"play", "topdeck":
			await _show_played(st)
		"aim":
			await _aim(st)
		"power":
			_step_sounds(st)
			await _pulse(ev.entity)
		"attack", "strike":
			if st.k == "attack":  # its own sound and line as it leaps (a strike goes on from the pause)
				var attacker := g.ent(st.get("attacker", ev.get("attacker", -1)))
				Sound.attack_start(attacker.card_id if attacker else "")
			if st.get("pause", false):
				_step_apply(st)
				var to: int = st.aimed if _views.has(st.aimed) else g.players[1 - int(ev.player)].hero.id  # (Noble Sacrifice's Defender is not there yet)
				await _lunge_half(ev.attacker, to)
				return
			var done := {"v": false}
			var land := func():
				done.v = true
				if not st.evs.is_empty():
					_step_fx(st, _step_apply(st))
			await _lunge(st.get("attacker", ev.get("attacker", -1)), st.get("defender", ev.get("defender", -1)), land)
			if not done.v and not st.evs.is_empty():
				_step_fx(st, _step_apply(st))
		"hit":
			await _hit(st)
		"death":
			var at := {}
			for e in st.evs:
				if _views.has(e.entity):
					at[e.entity] = [_center_of(e.entity), _views[e.entity].get("s")]
			_step_apply(st)  # their views fade out
			_step_sounds(st)
			for e in st.evs:
				if not at.has(e.entity):
					continue
				var mark := TableFx.named(e.card, "death")  # skull (with an unsilenced death hook), destroy, none
				var was: GameView.Ent = at[e.entity][1]
				if mark == "destroy" or _hold.has(e.entity):  # (or destroyed on its way to attack: Vaporize)
					TableFx.spawn(_fx, "destroy", at[e.entity][0])
				elif mark != "none" and Rules.hooks(e.card).has("deathrattle") and not (was and was.silenced):
					TableFx.spawn(_fx, "skull", at[e.entity][0])
				elif not e.get("minion", true):  # a weapon destroyed (an Ooze) or broken
					TableFx.spawn(_fx, "destroy", at[e.entity][0])
			await _wait(0.4)
		"summon":
			# the played minion: first the board makes room, then the big card flies into its slot and
			# becomes the minion (its Battlecry comes next); one the player put down already stands there
			var landing := {}  # entity id -> the big card that lands there
			for e in st.evs:
				var cv: CardView = _flying.get(e.entity)
				if cv:
					landing[e.entity] = cv
					_flying.erase(e.entity)
				elif _from_deck.has(e.entity):  # recruited: it comes out of its player's deck
					_moved[e.entity] = _piles[0 if e.player == viewer() else 1].top()
			_step_apply(st)
			_step_sounds(st)
			if not landing.is_empty():
				for id in landing:
					if _views.has(id):
						_views[id].modulate.a = 0.0  # (it grows in its slot unseen while the others move aside)
				await _wait(0.28)
				for id in landing:
					var cv: CardView = landing[id]
					var v = _views.get(id)
					if v == null:
						cv.queue_free()
						continue
					var to: Vector2 = _home_of(id) - cv.size / 2.0
					var tw := cv.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
					tw.tween_property(cv, "position", to, Anim.d(0.22))
					tw.parallel().tween_property(cv, "scale", Vector2(0.55, 0.55), Anim.d(0.22))
				await _wait(0.22)
				for id in landing:
					if is_instance_valid(landing[id]):
						landing[id].queue_free()
					var v = _views.get(id)
					if v:
						v.modulate.a = 1.0
						v.scale = Vector2(1.12, 1.12)
						v.create_tween().tween_property(v, "scale", Vector2.ONE, Anim.d(0.15))
			for e in st.evs:
				if not _views.has(e.entity):
					continue
				var on_play := TableFx.named(e.card, "play")
				if e.has("by") or on_play == "portal":
					TableFx.spawn(_fx, "portal", _home_of(e.entity))
				elif on_play != "none" and _stage_events.slice(st.at + 1).any(func(x): return x.get("by_id", -1) == e.entity):
					TableFx.spawn(_fx, "battlecry", _home_of(e.entity))
			await _wait(0.3)
		"bounce":
			if _views.has(ev.entity):
				TableFx.spawn(_fx, "whoosh", _center_of(ev.entity))
			_step_apply(st)
			_step_sounds(st)
			await _wait(0.35)
		"card":
			if ev.get("card", "") == GameView.COIN and not ev.get("shown", false) and ev.type == "add_to_hand":
				if _mulligan_waiting(ev.player):
					await _mulligan_coin(ev)  # beside the cards still shown
				else:
					await _coin_in(ev)
			elif ev.type == "add_to_hand" and not _views.has(ev.entity):
				_moved[ev.entity] = _hand_origin(ev)
			# (a card drawn, also by a card's effect, comes from its deck)
			_step_apply(st)
			_step_sounds(st)
			await _wait(0.22)
		"equip", "spell_done":
			var cv: CardView = _flying.get(ev.entity)
			if cv:
				_flying.erase(ev.entity)
				_gone[ev.entity] = cv.position + cv.size * cv.scale / 2.0  # (what it shuffles in later comes from here)
				if st.k == "equip" or st.get("secret", false):  # the card goes to its hero: the weapon or the Secret comes from it
					_moved[ev.entity] = cv.position + cv.size * cv.scale / 2.0
					cv.queue_free()
				else:
					_fade_card(cv)
			_step_apply(st)
			_step_sounds(st)
			await _wait(0.2)
		"secret":
			await _reveal_secret(st)
		"quest", "reveal":
			if ev.type == "start_of_game":
				await _start_of_game(st)
				return
			_step_sounds(st)
			if str(ev.card) != "":
				await _reveal(ev.card)  # (the card itself shows big: no hint over the board; a Quest fulfilled; a deck's card shown)
			_step_apply(st)
		"shuffle":
			await _shuffle(st)
		"power_changed":
			await _power_changed(st)
		"fuse":
			await _fuse(st)
		"replay":
			await _reveal(ev.card, 0.3)
			_step_apply(st)
		"fade":  # the copies turn violet and fade out of the hand
			for e in st.evs:
				if _views.has(e.entity):
					_views[e.entity].modulate = Color(CardView.ECHO, _views[e.entity].modulate.a)
			_step_apply(st)
			await _wait(0.45)
		"joust":
			await _joust(ev)
			_step_apply(st)
		"discard":
			await _discard(st)
		"fatigue":
			await _fatigue(ev)
		"burn":
			if ev.type == "removed_from_deck":
				await _burn_from_deck(st)
			else:
				await _burn(ev)
		"mulligan":
			var p: int = st.evs.back().player
			if p == _mull_wait and _overlay and _overlay.name == "Mulligan":
				await _mulligan_result(st.evs, p)
			_step_apply(st)
		"turn":
			if _mulligan_waiting(_mull_wait):
				_mulligan_down()  # the hand first, then the first turn's card
				_stage_refresh()
				await _wait(0.35)
			_step_sounds(st)
			if ev.has("turn"):
				_set_end_side(int(ev.get("player", -1)) == viewer() and not watching and not replay)
			if st.get("extra", false) and ev.has("turn"):
				_banner(tr("Extra Turn") if ev.get("player", -1) == viewer() else tr("Opponent's Extra Turn"))
			elif ev.get("player", -1) == viewer() and ev.has("turn"):
				_banner(tr("Your Turn"))
		_:
			_step_apply(st)


## The change of a step on the table, without waiting: the lists of what stands where and the
## numbers the views show. Returns what the changed minions and heroes showed before it.
func _step_apply(st: Dictionary) -> Dictionary:
	_stage_at = st.at
	var before := {}
	var moved := false
	if st.k == "mulligan":  # the new cards take the places of the replaced ones
		var p: int = st.evs.back().player
		var drawn: Array = st.evs.filter(func(e): return e.type == "draw").map(func(e): return e.entity)
		var now: Array = g.players[p].hand.map(func(e): return e.id)
		var hand := []
		for id in _stage.hand[p]:
			if now.has(id) or drawn.is_empty():
				hand.append(id)
			else:
				hand.append(drawn.pop_front())
		_stage.hand[p] = hand + drawn
		_stage_refresh()
		return before
	for ev in st.evs:
		match ev.type:
			"play", "discard", "faded":
				var at: int = _stage.hand[ev.player].find(ev.entity)
				_left[ev.entity] = at
				var copy := _twin_copy(ev) if at >= 0 else -1
				if copy >= 0:  # the ghost of the held Twinspell card becomes its copy, right where it stands
					_stage.hand[ev.player][at] = copy
					_moved[copy] = _twin.view.position + _twin.view.size * _twin.view.scale / 2.0
					_drop_twin()
				else:
					_stage.hand[ev.player].erase(ev.entity)
				moved = true
			"summon":
				_stage_insert(ev.player, ev.entity)
				_placed.erase(ev.entity)
				if _from_deck.has(ev.entity):  # (recruited)
					_deck_less(ev.player)
				moved = true
			"fuse":  # (one the player put down leaves its place)
				_placed.erase(ev.entity)
				moved = true
			"take_control":
				_stage_insert(ev.player, ev.target)
				moved = true
			"death":
				for p in 2:
					_stage.board[p].erase(ev.entity)
					if _stage.weapon[p] == ev.entity:
						_stage.weapon[p] = -1
				moved = true
			"cast_when_drawn":  # (its draw is no step of its own: it leaves the deck here)
				_deck_less(ev.player)
			"draw", "add_to_hand", "to_hand":
				if ev.type != "add_to_hand":
					_deck_less(ev.player)
				var hand: Array = _stage.hand[ev.player]
				if not hand.has(ev.entity):  # (a Twinspell copy: where its spell was)
					var at: int = _left.get(ev.get("by_id"), -1) if ev.get("twin", false) else -1
					hand.insert(at if at >= 0 else hand.size(), ev.entity)
				moved = true
			"return_to_hand":
				var n := g.ent(ev.get("new", -1))
				if n:
					if _views.has(ev.entity):
						_moved[n.id] = _center_of(ev.entity)
						_quiet[ev.entity] = true
					_stage.hand[n.controller].append(n.id)
				for p in 2:
					_stage.board[p].erase(ev.entity)
				moved = true
			"transform":
				var to: int = ev.get("to", ev.get("entity", -1))  # (a card in the hand: `entity`, a Spellstone upgrading)
				for p in 2:
					for list in [_stage.board[p], _stage.hand[p]]:
						var k: int = list.find(ev.from)
						if k >= 0:
							list[k] = to
				if _views.has(ev.from):
					_moved[to] = _center_of(ev.from)
					_quiet[ev.from] = true
				moved = true
			"equip":
				_stage.weapon[ev.player] = ev.entity
				moved = true
			"to_deck":  # a card in a hand (or a weapon) shuffled into a deck: its flight takes its place
				for p in 2:
					for list in [_stage.hand[p], _stage.board[p], _stage.secrets[p]]:
						list.erase(ev.entity)
					if _stage.weapon[p] == ev.entity:
						_stage.weapon[p] = -1
				if _views.has(ev.entity):
					_quiet[ev.entity] = true
				moved = true
			"secret_revealed", "quest_done":
				for p in 2:
					_stage.secrets[p].erase(ev.entity)
				moved = true
			"after_spell":
				if st.get("secret", false) and not _stage.secrets[ev.player].has(ev.entity):
					_stage.secrets[ev.player].append(ev.entity)
					moved = true
			"damage", "heal", "buff", "freeze", "silence", "divine_shield_lost", "armor", "armor_lost":
				var id: int = g.players[ev.player].hero.id if ev.type == "armor" else ev.get("target", -1)
				var v = _views.get(id)
				if v is MinionView or v is HeroView:
					if not before.has(id):
						before[id] = v.s.copy()
					_change(v.s, ev, 1)
					v.queue_redraw()
				elif v is CardView and ev.type == "buff":  # a card in a hand: its numbers now (green or red), a light on it, it grows a little
					if v.face_up and g.ent(id):
						v.show_entity(g.ent(id), g)
					var up: bool = int(ev.get("atk", 0)) + int(ev.get("hp", 0)) >= 0
					v.flash(Color(1.0, 0.95, 0.55) if up else Frames.DAMAGED)  # (gold: hand cards glow green when playable)
					v.pop("card")
	if moved:
		_stage_refresh()
	for id in before:  # a number that changed grows for a moment
		var v = _views.get(id)
		if v and v.s.health() != before[id].health():
			v.pop("hp")
		if v and v.s.atk() != before[id].atk():
			v.pop("atk")
		if v is HeroView and int(v.s.tags.get("ARMOR", 0)) != int(before[id].tags.get("ARMOR", 0)):
			v.pop("armor")
	return before


## Lays out the table from the step lists (the numbers stay as the steps set them).
func _stage_refresh() -> void:
	var want := {}
	var me := viewer()
	_layout_side(g.opponent(me), false, want)
	_layout_side(me, true, want)
	_reconcile(want)
	_moved.clear()
	_quiet.clear()
	_apply_glows()


## A minion arrives on player p's board: in its place among the others as the game has them
## at the end of the batch (at the right end if it is gone by then).
func _stage_insert(p: int, id: int) -> void:
	for side in 2:
		_stage.board[side].erase(id)
	var list: Array = _stage.board[p]
	var final: Array = g.players[p].board.map(func(e): return e.id)
	var k := final.find(id)
	var at := list.size()
	if k >= 0:
		at = 0
		for i in list.size():
			var f := final.find(list[i])
			if f >= 0 and f < k:
				at = i + 1
	list.insert(at, id)


## What one event does to the numbers a view shows (sign -1 takes it back).
static func _change(s: GameView.Ent, ev: Dictionary, sign: int) -> void:
	var t := int(ev.get("target", -1))
	if ev.type == "armor":
		if s.is_hero():
			s.tags["ARMOR"] = maxi(0, int(s.tags.get("ARMOR", 0)) + int(ev.amount) * sign)
		return
	if t != s.id:
		return
	match ev.type:
		"armor_lost":  # a blow the armor took whole (no damage event)
			s.tags["ARMOR"] = maxi(0, int(s.tags.get("ARMOR", 0)) - int(ev.amount) * sign)
		"damage":  # (on a hero with armor: the engine says what reached its health; the armor took its all first)
			if sign > 0 and s.is_hero():
				s.tags["ARMOR"] = 0
			s.damage += int(ev.amount) * sign
		"heal":
			s.damage = maxi(0, s.damage - int(ev.amount) * sign)
		"buff":
			if ev.has("set_atk") or ev.has("set_hp"):
				if sign > 0 and ev.get("set_atk") != null:
					s._atk = int(ev.set_atk)
				if sign > 0 and ev.get("set_hp") != null:
					s._max_health = int(ev.set_hp)
					s.damage = 0
			else:
				s._atk += int(ev.get("atk", 0)) * sign
				s._max_health += int(ev.get("hp", 0)) * sign
		"freeze":
			if sign > 0:
				s.tags["FROZEN"] = true
		"silence":
			if sign > 0:
				s.silenced = true
				for k in ["TAUNT", "DIVINE_SHIELD", "WINDFURY", "STEALTH", "CHARGE", "FROZEN"]:
					s.tags.erase(k)
		"divine_shield_lost":
			if sign > 0:
				s.tags.erase("DIVINE_SHIELD")
			else:
				s.tags["DIVINE_SHIELD"] = true


## A view made in the middle of a batch (a minion summoned) shows the game at the end of it:
## the changes of the steps still to come are taken back (they come with their steps).
func _rewind(v: EntityView) -> void:
	if not v is MinionView:
		return
	for i in range(_stage_at + 1, _stage_events.size()):
		_change(v.s, _stage_events[i], -1)
	v.queue_redraw()


## Damage, healing, buffs and the like: a bolt from the source to each target (from the card
## shown big, the minion, the hero power), then the numbers change.
func _hit(st: Dictionary) -> void:
	var shots := 0
	var missiles := {}
	var places := {}  # "hand p" / "deck p" -> the colour: an effect on cards in a hand or a deck shows there, once
	var reached := {}  # "hand p" -> the cards of that hand the step changed
	var shot := {}  # [source, target] -> true: a bolt already flies there
	for ev in st.evs:
		var t := _target_id(ev)
		var src: int = ev.get("by_id", ev.get("source", -1))
		var from = _flying[src].position + _flying[src].size * _flying[src].scale / 2.0 if _flying.has(src) \
			else (_center_of(src) if _views.has(src) and src != t else null)
		var place := _place_of(ev)
		if place != "":
			reached.get_or_add(place, []).append(t)
			if not places.has(place):
				places[place] = _fx_color(ev)
				if from != null and TableFx.named(ev.get("by", ""), "cast") != "none":
					_shoot(from, _place_center(place), places[place])  # one bolt to the hand or the deck
					shots += 1
			continue
		if ev.type == "heal" and st.evs[0].type == "damage":
			continue  # Lifesteal (Holy Fire): the hero heals as the bolt hits, no bolt of its own
		if t >= 0 and _views.has(t) and from != null and TableFx.named(ev.get("by", ""), "cast") != "none" and not shot.has([src, t]):
			shot[[src, t]] = true  # (one bolt for a buff and armor on one hero: Claw)
			_shoot(from, _center_of(t), _fx_color(ev))
			shots += 1
			missiles[Sound.card_sound(ev.get("by", ""), "missile")] = true
	for f in missiles:  # the card's own bolt sound, once a step (its impact: _step_fx)
		Sound.play(f)
	if shots > 0:
		await _wait(0.3)
	for ev in st.evs:  # a transform's smoke, a destroy mark where the minion stood
		var t := _target_id(ev)
		if _views.has(t) and ev.type in ["transform", "destroy", "take_control"] and ev.get("card", "?") != "":  # (not on a hidden card)
			TableFx.spawn(_fx, {"transform": "smoke", "destroy": "destroy", "take_control": "control"}[ev.type], _center_of(t))
	_step_fx(st, _step_apply(st))
	for place in places:
		_light_place(place, places[place], reached.get(place, []))
	await _wait(0.25 if st.evs.size() == 1 and st.evs[0].type == "damage" and _one_by_one(st.evs[0]) else 0.3)


## The entity a step's event happens to (a hero for armor), -1 for none.
func _target_id(ev: Dictionary) -> int:
	if ev.type == "armor":
		return g.players[ev.player].hero.id
	return _event_target(ev)


## After a step's change: the effects on the minions and heroes it changed, the numbers that
## fly up, its sounds, the table shaking under a heavy blow.
func _step_fx(st: Dictionary, before: Dictionary) -> void:
	var own_trigger := _step_sounds(st)
	var col_of := {}
	var hit_of := {}
	for ev in st.evs:
		var t := _target_id(ev)
		if t >= 0 and ev.has("by"):
			col_of[t] = _fx_color(ev)
			hit_of[t] = TableFx.named(ev.by, "hit")
	for id in before:
		var v = _views.get(id)
		if v == null:
			continue
		var kinds := TableFx.kinds(before[id], v.s)
		var hit: String = hit_of.get(id, "")  # the card's own hit effect (fx.hit), besides what the change shows; "none": nothing
		if hit == "none":
			kinds = []
		elif hit != "" and not kinds.is_empty() and not kinds.has(hit):
			kinds.append(hit)
		for k in kinds:
			if (k == "hurt" or k == "heal") and hit == "":
				continue  # (the splat shows it; a card's own hit effect stays)
			TableFx.spawn(_fx, k, _center_of(id), col_of.get(id, Color.TRANSPARENT) if k == "hurt" else Color.TRANSPARENT)
	var big := false
	var hero_hit := 0  # 1: a hero took damage, 2: more than 5
	for ev in st.evs:
		match ev.type:
			"damage", "armor_lost":
				var on_hero := g.ent(ev.target) != null and g.ent(ev.target).is_hero()
				var blow := _blow(ev, before.get(ev.target))
				var heavy: bool = on_hero and blow > 5
				_splat(ev.target, "-%d" % blow, false, {}, 1.5 if heavy else (1.25 if on_hero else 1.0))
				if on_hero:
					hero_hit = maxi(hero_hit, 2 if heavy else 1)
				big = big or ev.amount >= 5
			"heal":
				_splat(ev.target, "+%d" % ev.amount, true, {})
			"armor":
				_float_text(g.players[ev.player].hero.id, "+%d" % ev.amount, Palette.ARMOR, {})
			"divine_shield_lost":  # the blow the shield took: a 0, as its shield pops
				_splat(ev.target, "0", false, {})
	var went_off := {}  # minions whose own trigger or poison acted: their mark pops, with a chime
	for ev in st.evs:
		var src: int = ev.get("by_id", -1)
		if src < 0 or went_off.has(src) or not _views.get(src) is MinionView or _stage_events.any(func(e): return e.type == "play" and e.entity == src):
			continue
		var m := g.ent(src)
		if m and not m.silenced and (Rules.hooks(m.card_id).has("on") or (_views[src] as MinionView).marks().has("poison")):
			went_off[src] = true
			(_views[src] as MinionView).pop("mark")
	if went_off.keys().any(func(s): return not own_trigger.get(s, false)):
		Sound.play("trigger")  # (one with its own trigger sound played it)
	if hero_hit == 2:
		Sound.play("hit_big")
	if Match.shake_enabled and (big or hero_hit > 0):
		_shake(2.0 if hero_hit == 2 else 1.0)


## One copy of each sound of a step (an attack's impact comes here, as the attacker lands its blow),
## the lines its cards say (a minion or weapon coming into play, a death), and first the trigger of each
## card whose effect the step shows (Sound.trigger; not a spell's or a hero power's: they have their cast
## and hits). Returns those cards' entities -> true when the card has its own trigger sound.
func _step_sounds(st: Dictionary) -> Dictionary:
	var heard := {}
	var fired := {}
	var counted := {}  # the sources whose impact this step counts (once per step)
	for ev in st.evs:
		var src: int = ev.get("by_id", -1)
		var by := str(ev.get("by", ""))
		if src >= 0 and not fired.has(src) and ev.type not in ["play", "death"] and str(CardDb.card(by).get("type", "")) not in ["SPELL", "HERO_POWER"]:
			fired[src] = Sound.trigger(by)
		var nth := 1
		if src >= 0 and ev.type in Sound.HITS:
			if not counted.has(src):
				counted[src] = true
				_hits[src] = _hits.get(src, 0) + 1
			nth = _hits[src]
		var sfx := Sound.sound_for(ev, g, viewer(), nth)
		if not heard.has(sfx):
			heard[sfx] = true
			Sound.play(sfx)
		Sound.music_for(ev, g)  # a legendary's play music
		var line := Sound.line_for(ev, g)
		if not line.is_empty():
			Sound.say(line[0], line[1])
	return fired


## The arrow of a played card, a Battlecry or a hero power to its target, for a moment.
func _aim(st: Dictionary) -> void:
	var src: int = st.src
	if not _views.has(st.to) or not (_flying.has(src) or _views.has(src)):
		return
	var from: Vector2 = _flying[src].position + _flying[src].size * _flying[src].scale / 2.0 if _flying.has(src) else _center_of(src)
	_cast_arrow.aim(from, _center_of(st.to), true)
	await _wait(0.4)
	_cast_arrow.visible = false


## A card shown big goes away.
func _fade_card(cv: CardView) -> void:
	if not is_instance_valid(cv):
		return
	if Anim.instant or not is_inside_tree():
		cv.queue_free()
		return
	var tw := cv.create_tween().set_parallel()
	tw.tween_property(cv, "modulate:a", 0.0, Anim.d(0.25))
	tw.tween_property(cv, "scale", cv.scale * 1.2, Anim.d(0.25))
	tw.chain().tween_callback(cv.queue_free)


## The Coin comes for the second player whenever the mulligan ends (also when
## the opponent chose last): it spins in with a golden light over that player's
## side of the table, then goes into the hand.
func _coin_in(ev: Dictionary) -> void:
	var own: bool = ev.player == viewer()
	var e := g.ent(ev.entity)
	var cv := CardView.make(GameView.COIN, 1.3)
	if e:
		cv.show_entity(e, g)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.set_glow(Palette.SELECTED)
	cv.z_index = 110  # over the mulligan screen, if it still shows
	_fx.add_child(cv)
	cv.pivot_offset = cv.size / 2.0
	cv.position = Vector2(640, 430 if own else 150) - cv.size / 2.0
	cv.scale = Vector2(0.05, 1.0)
	var tw := cv.create_tween()
	tw.tween_property(cv, "scale", Vector2(-1.0, 1.0), Anim.d(0.2))
	tw.tween_property(cv, "scale", Vector2(1.0, 1.0), Anim.d(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play("draw")
	await _wait(0.9)
	_moved[ev.entity] = cv.position + cv.size / 2.0  # the hand's card starts from here
	cv.queue_free()


## The mulligan comes back: the new cards fly from the deck into the places of the replaced
## ones, in the order the hand has them (the engine puts the k-th new card where the k-th
## replaced card was), so the cards go down into the hand just as they stand here.
func _mulligan_result(evs: Array, p: int) -> void:
	var slots: Dictionary = _overlay.get_meta("slots", {})
	var views: Array = _overlay.get_meta("views", [])
	var replaced: Array = _overlay.get_meta("replaced", [])
	var drawn: Array = evs.filter(func(e): return e.type == "draw" and e.player == p).map(func(e): return e.entity)
	var shown := []  # [entity id, view], left to right
	var k := 0
	for old in views:
		if not replaced.has(old.entity_id):
			shown.append([old.entity_id, old])
			continue
		if k >= drawn.size():
			continue
		var e := g.ent(drawn[k])
		var cv := CardView.make(e.card_id, 1.3)
		cv.show_entity(e, g)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(cv)
		cv.global_position = _piles[0].global_position
		cv.scale = Vector2(0.4, 0.4)
		var tw := cv.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(cv, "global_position", slots.get(old.entity_id, old.global_position), Anim.d(0.45)).set_delay(Anim.d(0.12 * k))
		tw.tween_property(cv, "scale", Vector2.ONE, Anim.d(0.45)).set_delay(Anim.d(0.12 * k))
		shown.append([drawn[k], cv])
		k += 1
	_overlay.set_meta("shown", shown)
	if k > 0:
		await _wait(0.5 + 0.12 * k)
	if g.phase == "MULLIGAN":
		if controller.remote >= 0:
			# online, the opponent still chooses: the cards stay here; the Coin and the way
			# down into the hand come with the opponent's choice
			var title: Label = _overlay.get_meta("title")
			title.text = tr("Waiting for the opponent…")
			return
		_mulligan_down()  # two players at one screen: the other one chooses now


## The mulligan screen still open after the choice (online, waiting for the opponent).
func _mulligan_waiting(p: int) -> bool:
	return _mull_wait == p and _overlay != null and _overlay.name == "Mulligan" and _overlay.has_meta("shown")


## The Coin turns up beside the cards of the mulligan, spinning in with a golden light.
func _mulligan_coin(ev: Dictionary) -> void:
	ev["shown"] = true  # (not again in the batch's own turn)
	var shown: Array = _overlay.get_meta("shown", [])
	var last := Vector2(400, 250)
	for pair in shown:
		if pair[1].global_position.x > last.x:
			last = pair[1].global_position
	var cv := CardView.make(GameView.COIN, 1.3)
	cv.show_entity(g.ent(ev.entity), g)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.set_glow(Palette.SELECTED)
	_overlay.add_child(cv)
	cv.global_position = last + Vector2(CardView.SIZE.x * 1.3 + 16, 0)
	cv.pivot_offset = cv.size / 2.0
	cv.scale = Vector2(0.05, 1.0)
	var tw := cv.create_tween()
	tw.tween_property(cv, "scale", Vector2(-1.0, 1.0), Anim.d(0.2))
	tw.tween_property(cv, "scale", Vector2(1.0, 1.0), Anim.d(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sound.play("draw")
	await _wait(0.9)
	shown.append([ev.entity, cv])


## The cards of the mulligan (and the Coin) go down into the hand, in the same
## order: the hand's views start where these cards are.
func _mulligan_down() -> void:
	for pair in _overlay.get_meta("shown", []):
		var cv: CardView = pair[1]
		_moved[pair[0]] = cv.global_position - global_position + cv.size * cv.scale / 2.0
		if _views.has(pair[0]):
			var old: EntityView = _views[pair[0]]
			_views.erase(pair[0])
			_layer.remove_child(old)
			old.queue_free()
	_mull_wait = -1
	_close_overlay()


## The game is over: each losing hero's portrait bursts into shards that fly
## apart and fall, then the result shows.
## The players whose heroes lost: both on a draw.
func losers() -> Array:
	return [0, 1] if g.winner < 0 else [1 - g.winner]


## The result from the local player's side: [kind, text]; kind is "victory",
## "defeat" or "draw" (the picture). Two people at one screen get the winner's number.
func result() -> Array:
	if g.winner < 0:
		return ["draw", tr("Draw")]
	if watching:
		return ["victory", tr("%s wins") % Profile.short(_side_name(g.winner))]
	if controller.remote < 0 and controller.bots[0] == controller.bots[1]:
		return ["victory", tr("Player %d wins") % (g.winner + 1)]
	return ["victory", tr("Victory!")] if g.winner == viewer() else ["defeat", tr("Defeat")]


func _shatter_losers() -> void:
	var losers := losers()
	_ending = true
	Sound.play("hit_big")
	if Match.shake_enabled:
		_shake(2.0)
	for p in losers:
		var hero := g.players[p].hero
		var v: EntityView = _views.get(hero.id)
		if v:
			var arch := Rect2(v.position + Vector2(10, 6), HeroView.SIZE - Vector2(20, 14))
			for sh in _Shard.cut(arch, hero.card_id):
				_fx.add_child(sh)
			TableFx.spawn(_fx, "hurt", arch.get_center(), Color("ffb347"))
			v.modulate.a = 0.0
	await _wait(1.6)
	_ending = false
	if is_inside_tree():
		refresh()


## Fatigue: a dark card with a skull flies from the empty deck to the hero.
func _fatigue(ev: Dictionary) -> void:
	var own: bool = ev.player == viewer()
	var card := _Fatigue.new()
	card.amount = ev.amount
	card.text = tr("Fatigue")
	_fx.add_child(card)
	var pile: DeckPile = _piles[0] if own else _piles[1]
	# it comes out of the empty deck as a drawn card does: from where its top card would lie, up out of the niche,
	# upright (the niche's glow stays: the deck is still empty), then on to the middle
	card.pivot_offset = card.size / 2.0
	var fit := pile.top_fit(card.size)
	card.rotation = fit.rot
	card.scale = Vector2(fit.scale, fit.scale)
	card.position = fit.center - card.pivot_offset - (card.size / 2.0 - card.pivot_offset).rotated(fit.rot) * fit.scale
	var s_out := 0.66
	var mid := Vector2(560, 250)
	var tw := card.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "position", _over_niche(card, pile, s_out), Anim.d(0.2))
	tw.parallel().tween_property(card, "rotation", 0.0, Anim.d(0.2))
	tw.parallel().tween_property(card, "scale", Vector2(s_out, s_out), Anim.d(0.2))
	tw.tween_property(card, "position", mid, Anim.d(0.35))
	tw.parallel().tween_property(card, "scale", Vector2(1.3, 1.3), Anim.d(0.35))
	tw.tween_interval(Anim.d(0.55))
	tw.tween_property(card, "position", _center_of(g.players[ev.player].hero.id) - card.size / 2.0, Anim.d(0.25)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "scale", Vector2(0.4, 0.4), Anim.d(0.25))
	tw.tween_callback(card.queue_free)
	await _wait(1.35)
	TableFx.spawn(_fx, "hurt", _center_of(g.players[ev.player].hero.id), Color("845ef7"))


## A card burnt because the hand was full: it shows, then goes up in flames.
func _burn(ev: Dictionary) -> void:
	var own: bool = ev.player == viewer()
	var cv := CardView.make(ev.card, 1.2)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(cv)
	var pile: DeckPile = _piles[0] if own else _piles[1]
	_deck_less(int(ev.player))
	cv.position = pile.position
	cv.pivot_offset = cv.size / 2.0
	cv.scale = Vector2(0.5, 0.5)
	var tw := cv.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", Vector2(900, 210 if own else 120), Anim.d(0.35))
	tw.parallel().tween_property(cv, "scale", Vector2.ONE, Anim.d(0.35))
	await _wait(0.6)
	_burn_away(cv)
	show_hint(tr("Hand is full: %s burns") % CardText.name(ev.card), 1.6)
	await _wait(1.15)


## Cards destroyed in a deck: each comes up out of its deck, one after another, shows and burns away.
func _burn_from_deck(st: Dictionary) -> void:
	var n := mini(st.evs.size(), 8)  # (half of each deck, Doom!: a few show it)
	for k in n:
		var ev: Dictionary = st.evs[k]
		var p := int(ev.player)
		var pile := _pile_of(p)
		pile.count = maxi(0, pile.count - 1)
		var cv := CardView.make(str(ev.get("card", "")))
		cv.back = _back(p)
		cv.face_up = cv.card_id != ""
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.z_index = 62
		cv.pivot_offset = cv.size / 2.0
		cv.position = _pile_center(p) - cv.size / 2.0
		cv.scale = Vector2(0.5, 0.5)
		_fx.add_child(cv)
		if Anim.instant or not is_inside_tree():
			cv.queue_free()
			continue
		var tw := cv.create_tween()
		tw.tween_interval(Anim.d(0.15 * k))
		tw.tween_property(cv, "position", Vector2(900 - 110 * k, 210 if p == viewer() else 120), Anim.d(0.35)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(cv, "scale", Vector2(0.85, 0.85), Anim.d(0.35))
		tw.tween_interval(Anim.d(0.25))
		tw.tween_callback(func(): _burn_away(cv))
	if n > 0:
		await _wait(0.75 + 0.15 * (n - 1) + 1.1)


## The card burns away from its edges, with a glowing rim (not waited for).
func _burn_away(cv: CardView, seconds := 1.1) -> void:
	var burn := ShaderMaterial.new()
	burn.shader = BURN_SHADER
	burn.set_shader_parameter("noise", MinionView._smoke())
	burn.set_shader_parameter("size", cv.size)
	burn.set_shader_parameter("progress", 0.0)
	cv.material = burn
	var out := cv.create_tween()
	out.tween_method(func(v: float): burn.set_shader_parameter("progress", v), 0.0, 1.0, Anim.d(seconds))
	out.tween_callback(cv.queue_free)


## Where a card that copies one of the opponent's comes from: their hand (Mind Vision: the very
## card when it shows, else the middle of their hand), their deck (Thoughtsteal) or their class
## (Burgle: their hero); null if it copies none (the card's English text says).
func _copy_origin(ev: Dictionary) -> Variant:
	var text = CardDb.card(ev.get("by", "")).get("text", {}) if CardDb.has(ev.get("by", "")) else {}
	var en: String = str(text.get("enUS", "")).to_lower() if text is Dictionary else ""
	var foe: int = 1 - int(ev.player)
	if en.contains("opponent's class"):
		return _center_of(g.players[foe].hero.id)
	if not en.contains("cop"):
		return null
	if en.contains("opponent's deck"):
		return _piles[0 if foe == viewer() else 1].top()
	if not en.contains("opponent's hand"):
		return null
	var hand: Array = _stage.hand[foe] if not _stage.is_empty() else g.players[foe].hand.map(func(e): return e.id)
	var shown := hand.filter(func(id): return _views.has(id))
	if shown.is_empty():
		return Vector2(640, 700 if foe == viewer() else 20)
	var same := shown.filter(func(id): return _views[id] is CardView and _views[id].face_up and _views[id].card_id == ev.get("card", ""))
	return _center_of(same[0] if not same.is_empty() else shown[shown.size() / 2])


## A discarded card rises out of the hand (the opponent's comes down out of theirs) face up,
## then burns away.
func _discard(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	var own: bool = ev.player == viewer()
	var hv: EntityView = _views.get(ev.entity)
	var cv := CardView.make(ev.get("card", ""))
	cv.back = _back(int(ev.player))
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.pivot_offset = cv.size / 2.0
	cv.z_index = 60
	var start := Vector2(640, 700 if own else 20)
	var s0 := 0.6
	if hv:
		start = hv.position + hv.size * hv.scale / 2.0
		s0 = hv.scale.x
		cv.rotation = hv.rotation
		_views.erase(ev.entity)  # (the layout would fade it where it is)
		_layer.remove_child(hv)
		hv.queue_free()
	cv.face_up = own or replay or full_view
	_fx.add_child(cv)
	cv.position = start - cv.size / 2.0
	cv.scale = Vector2(s0, s0)
	_step_apply(st)  # the hand closes up
	_step_sounds(st)
	var to := start + Vector2(0, -190 if own else 170)
	var tw := cv.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", to - cv.size / 2.0, Anim.d(0.3))
	tw.tween_property(cv, "rotation", 0.0, Anim.d(0.3))
	if cv.face_up:
		tw.tween_property(cv, "scale", Vector2(1.2, 1.2), Anim.d(0.3))
	else:  # the opponent's card turns over on the way
		var flip := cv.create_tween()
		flip.tween_property(cv, "scale", Vector2(0.05, 1.2), Anim.d(0.15))
		flip.tween_callback(func(): cv.face_up = true)
		flip.tween_property(cv, "scale", Vector2(1.2, 1.2), Anim.d(0.15))
	await _wait(0.45)
	_burn_away(cv, 0.8)
	await _wait(0.55)


## The entity an event happens to (-1 for none).
static func _event_target(ev: Dictionary) -> int:
	match ev.type:
		"damage", "heal", "buff", "freeze", "silence", "destroy", "take_control", "divine_shield_lost":
			return ev.get("target", -1)
		"transform":
			return ev.get("from", -1)
		"return_to_hand":
			return ev.get("entity", -1)
	return -1


## The colour of an effect: the element of the spell, else the kind of change.
func _fx_color(ev: Dictionary) -> Color:
	var by: String = ev.get("by", "")
	if by != "" and TableFx.element(by) != "":
		return _element_color(by)
	var kind: String = {"damage": "hurt", "heal": "heal", "buff": "buff", "freeze": "freeze", "silence": "silence",
		"destroy": "destroy", "transform": "smoke", "return_to_hand": "whoosh", "take_control": "control"}.get(ev.type, "hurt")
	return TableFx.COLORS[kind]


## A bolt that flies without being waited for.
func _shoot(a: Vector2, b: Vector2, col: Color) -> void:
	var orb := _Orb.new()
	orb.color = col
	orb.position = a
	orb.scale = Vector2(0.7, 0.7)
	_fx.add_child(orb)
	var tw := orb.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(orb, "position", b, Anim.d(0.32))
	tw.tween_callback(orb.burst)


func _wait(t: float) -> void:
	if Anim.d(t) > 0.0 and is_inside_tree():
		await get_tree().create_timer(Anim.d(t)).timeout


func _center_of(id: int) -> Vector2:
	var v: EntityView = _views.get(id)
	return v.position + v.size * v.scale / 2.0 if v else Vector2(640, 330)


## Where a view is going (its centre once it has glided to its place).
func _home_of(id: int) -> Vector2:
	var v: EntityView = _views.get(id)
	return v.get_meta("home", _center_of(id)) if v else Vector2(640, 330)


## Where a played card is shown big (its centre): left of the boards, clear of the targets.
const SHOW_AT := Vector2(180, 330)


## A card is played: it leaves the hand (the opponent's turns face up as it goes, but a
## Secret) and shows big beside the table. A spell stays there while its effects play
## (spell_done takes it away), a minion goes on to its place (summon), a weapon to its hero.
func _show_played(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	var own: bool = ev.get("player", -1) == viewer()
	var e := g.ent(ev.entity)
	var card: String = ev.get("card", "")
	if card == "" and e:
		card = e.card_id
	if _placed.has(ev.entity):  # the player put it down: it stands in its place, no card shown
		_step_apply(st)
		_step_sounds(st)
		return
	var hv: EntityView = _views.get(ev.entity)
	var hidden: bool = card == "" or (not own and ev.get("secret", false))
	var cv := CardView.make(card)
	cv.back = _back(int(ev.get("player", 0)))
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.pivot_offset = cv.size / 2.0
	cv.z_index = 60
	cv.face_up = own and not hidden
	var start := Vector2(640, 700 if own else 20) if st.k == "play" else _piles[0 if own else 1].top()  # (cast when drawn)
	var s0 := 0.6
	var rot := 0.0
	if hv:
		start = hv.position + hv.size * hv.scale / 2.0
		s0 = hv.scale.x
		rot = hv.rotation
		_views.erase(ev.entity)
		_layer.remove_child(hv)
		hv.queue_free()
	_fx.add_child(cv)
	cv.position = start - cv.size / 2.0
	cv.scale = Vector2(s0, s0)
	cv.rotation = rot
	_flying[ev.entity] = cv
	_step_apply(st)  # the hand closes up
	_step_sounds(st)
	if Anim.instant or not is_inside_tree():
		cv.position = SHOW_AT - cv.size / 2.0
		cv.scale = Vector2(1.4, 1.4)
		cv.rotation = 0.0
		cv.face_up = not hidden
		return
	var tw := cv.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", SHOW_AT - cv.size / 2.0, Anim.d(0.28))
	tw.tween_property(cv, "rotation", 0.0, Anim.d(0.28))
	if own or hidden:
		tw.tween_property(cv, "scale", Vector2(1.4, 1.4), Anim.d(0.28))
	else:  # the opponent's card turns over on the way
		var flip := cv.create_tween()
		flip.tween_property(cv, "scale", Vector2(0.05, 1.05), Anim.d(0.14))
		flip.tween_callback(func(): cv.face_up = true)
		flip.tween_property(cv, "scale", Vector2(1.4, 1.4), Anim.d(0.14))
	await _wait(0.28 + 0.32)


# --- where things come from and go to ---------------------------------------------

## Where a card moved by an event comes from: its own view (a card in a hand, a weapon), the place its
## view left in this batch, else the card that did it (shown big, on the table, or where it was); null
## if none of them is known.
func _origin(ev: Dictionary) -> Variant:
	for id in [int(ev.get("entity", -1)), int(ev.get("by_id", -1))]:
		if id < 0:
			continue
		if _flying.has(id):
			return _flying[id].position + _flying[id].size * _flying[id].scale / 2.0
		if _views.has(id):
			return _center_of(id)
		if _gone.has(id):
			return _gone[id]
	return null


## Where a card added to a hand comes from: the opponent's hand, deck or class (a copy: Mind Vision,
## Thoughtsteal, Burgle), the card that made it (a spell shown big, a minion, a Hero Power, a Secret),
## else its player's hero.
func _hand_origin(ev: Dictionary) -> Vector2:
	var at = null if ev.get("twin", false) else _copy_origin(ev)
	if at == null:
		at = _origin(ev)
	return at if at != null else _center_of(g.players[int(ev.player)].hero.id)


func _pile_of(p: int) -> DeckPile:
	return _piles[0 if p == viewer() else 1]


## A card left player p's deck in a step (drawn, burnt, recruited): the deck shows one less (thinner) at once.
func _deck_less(p: int) -> void:
	var pile := _pile_of(p)
	pile.count = maxi(0, pile.count - 1)


## The centre of the top card of player p's deck.
func _pile_center(p: int) -> Vector2:
	return _pile_of(p).center()


## Where a card shuffled into a deck comes from: a card of the other deck (King Togwaggle's swap), the
## card itself or the one that did it, a Start of Game card shown big (Prince Malchezaar), else the hero
## of the player whose card did it.
func _shuffle_origin(ev: Dictionary) -> Vector2:
	var p := int(ev.player)
	if _was_hidden.has(int(ev.get("entity", -1))):
		return _pile_center(1 - p)
	var at = _origin({"entity": ev.get("entity", -1)})
	if at != null:
		return at
	if _sog_cards.has(p) and is_instance_valid(_sog_cards[p]):  # (its cards' source is the hero: the card shows instead)
		var cv: CardView = _sog_cards[p]
		return cv.position + cv.size * cv.scale / 2.0
	at = _origin({"by_id": ev.get("by_id", -1)})
	if at != null:
		return at
	var src := g.ent(int(ev.get("by_id", -1)))
	return _center_of(g.players[src.controller if src else p].hero.id)


## The flights of a shuffle step: [{from, to, card, player, leave}], card "" for a card the viewer may not see;
## leave: a minion of that card taken off the board for it (Recycle: a new card goes in), -1 none.
func _shuffle_plan(st: Dictionary) -> Array:
	var out := []
	var taken := {}
	for ev in st.evs:
		var card := HistoryText._deck_card(ev)
		var f := {"from": _shuffle_origin(ev), "to": _pile_center(int(ev.player)), "card": card, "player": int(ev.player), "leave": -1}
		for id in _stage.board[0] + _stage.board[1] if not _stage.is_empty() and ev.type == "add_to_deck" and card != "" else []:
			var e := g.ent(id)
			if not taken.has(id) and _views.get(id) is MinionView and _views[id].s.card_id == card and (e == null or e.zone != "PLAY"):
				taken[id] = true
				f.from = _center_of(id)
				f.leave = id
				break
		out.append(f)
	return out


## Cards shuffled into a deck: each flies from where it comes into that deck (either player's), one after
## another; a card hidden from the viewer flies as a card back.
func _shuffle(st: Dictionary) -> void:
	var plan := _shuffle_plan(st)
	var off := plan.filter(func(f): return f.leave >= 0)
	for f in off:  # a minion taken off the board: its flight takes its place
		for p in 2:
			_stage.board[p].erase(f.leave)
		_quiet[f.leave] = true
	if not off.is_empty():
		_stage_refresh()
	_step_apply(st)  # a card that left a hand: its flight takes its place
	_step_sounds(st)
	var n := mini(plan.size(), 12)  # (a deck swapped whole: a dozen show it)
	for k in n:
		_fly_into_deck(plan[k].card, plan[k].from, plan[k].player, 0.09 * k)
	await _wait(0.86 + 0.09 * (n - 1))  # (its flight: up to the niche, turned over, in)
	for p in _sog_cards:  # a Start of Game card whose cards are in: it goes
		_fade_card(_sog_cards[p])
	_sog_cards.clear()


## A card flies from at into player p's deck (after delay seconds); the pile grows by it.
func _fly_into_deck(card: String, at: Vector2, p: int, delay := 0.0) -> CardView:
	var cv := CardView.make(card)
	cv.back = _back(p)
	cv.face_up = card != ""
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.z_index = 62
	cv.pivot_offset = cv.size / 2.0
	cv.position = at - cv.size / 2.0
	cv.scale = Vector2(0.5, 0.5)
	cv.set_meta("to_deck", p)
	_fx.add_child(cv)
	var pile := _pile_of(p)
	if Anim.instant or not is_inside_tree():
		cv.queue_free()
		return cv
	# the draw backwards: it shows, flies to just above the niche turning upright (face down: turned over on the way),
	# then slides into the deck, lying on its top card as that is seen
	cv.modulate.a = 0.0
	var s_out := 0.55
	var over := _over_niche(cv, pile, s_out)
	var fit := pile.top_fit(cv.size)
	var into: Vector2 = fit.center - cv.pivot_offset - (cv.size / 2.0 - cv.pivot_offset).rotated(fit.rot) * fit.scale
	var tw := cv.create_tween()
	tw.tween_interval(Anim.d(delay))
	tw.tween_property(cv, "modulate:a", 1.0, Anim.d(0.08))
	tw.parallel().tween_property(cv, "scale", Vector2(0.85, 0.85), Anim.d(0.16)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", over, Anim.d(0.3)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(cv, "scale", Vector2(s_out, s_out), Anim.d(0.3))
	tw.parallel().tween_property(cv, "rotation", 0.0, Anim.d(0.3))
	if cv.face_up:  # turned over, edge on, to its back
		tw.tween_property(cv, "scale:x", 0.0, Anim.d(0.07)).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): cv.face_up = false; cv.queue_redraw())
		tw.tween_property(cv, "scale:x", s_out, Anim.d(0.07)).set_ease(Tween.EASE_OUT)
	tw.tween_property(cv, "position", into, Anim.d(0.22)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cv, "rotation", fit.rot, Anim.d(0.22))
	tw.parallel().tween_property(cv, "scale", Vector2(fit.scale, fit.scale), Anim.d(0.22))
	tw.tween_callback(func():
		pile.count += 1
		_pulse_node(pile)
		cv.queue_free())
	return cv


## A node swells for a moment (a deck taking a card, a Hero Power changing).
func _pulse_node(n: Control, by := 1.12) -> void:
	if Anim.instant or not is_inside_tree():
		return
	n.pivot_offset = n.size / 2.0
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2(by, by), Anim.d(0.09))
	tw.tween_property(n, "scale", Vector2.ONE, Anim.d(0.16))


## Where an event happens to a card in a hand or a deck ("hand p", "deck p"), "" for anything else
## (a minion, a hero). A card the view does not know is in a deck.
func _place_of(ev: Dictionary) -> String:
	var t := _target_id(ev)
	if t < 0 or ev.type in ["transform", "return_to_hand"]:
		return ""
	if _views.has(t) and _views[t].get_meta("kind") != "hand":
		return ""  # on the table now (where the game puts it later does not matter)
	var e := g.ent(t)
	if e != null and e.zone == "HAND":
		return "hand %d" % e.controller
	if e == null or e.zone == "DECK":
		var src := g.ent(int(ev.get("by_id", -1)))
		return "deck %d" % (e.controller if e else (src.controller if src else int(ev.get("player", viewer()))))
	return ""


func _place_center(place: String) -> Vector2:
	var p := int(place.get_slice(" ", 1))
	return _pile_center(p) if place.begins_with("deck") else _hand_rect(p).get_center()


## The rectangle player p's hand cards cover now.
func _hand_rect(p: int) -> Rect2:
	var ids: Array = _stage.hand[p] if not _stage.is_empty() else g.players[p].hand.map(func(e): return e.id)
	var r := Rect2()
	for id in ids:
		var v: EntityView = _views.get(id)
		if v == null:
			continue
		var vr := Rect2(v.position, v.size * v.scale)
		r = vr if r.size == Vector2.ZERO else r.merge(vr)
	if r.size == Vector2.ZERO:
		r = Rect2(Vector2(440, 600) if p == viewer() else Vector2(440, -40), Vector2(400, 110))
	return r


## An effect reached cards in a hand (each of them, ids, grows a little and shrinks back, lit) or a deck (it
## swells, a ring opens on it).
func _light_place(place: String, col: Color, ids := []) -> void:
	var p := int(place.get_slice(" ", 1))
	if place.begins_with("hand"):
		_lit_hands[p] = true
		for id in ids:
			if _views.get(id) is CardView:
				_views[id].pop("card")
				_views[id].flash(col)
	else:
		_pulse_node(_pile_of(p), 1.15)
		TableFx.spawn(_fx, "gain", _pile_center(p), col)
		TableFx.spawn(_fx, "buff", _pile_center(p), col)  # (rising sparks: what reached it shows)


## Costs that changed in a hand without an event of their own (Emperor Thaurissan, an aura): those cards
## light up and grow a little, green when cheaper, red when dearer.
func _light_changed_hands() -> void:
	for p in 2:
		if _lit_hands.has(p):
			continue
		for e in g.players[p].hand:
			if _hand_costs.has(e.id) and _hand_costs[e.id] != g.cost(e):
				_light_place("hand %d" % p, Palette.BUFFED if g.cost(e) < _hand_costs[e.id] else Frames.DAMAGED, [e.id])
	_hand_costs = {}


## A new Hero Power (Justicar Trueheart, Baku the Mooneater): a ring opens on its place and it lights up.
func _power_changed(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	_step_apply(st)
	_step_sounds(st)
	_stage_refresh()  # (the new one comes in)
	var v: EntityView = _views.get(g.players[int(ev.player)].hero_power.id)
	if v:  # (it grows into its place by itself)
		TableFx.spawn(_fx, "gain", _home_of(v.entity_id), Color(1.0, 0.85, 0.4))
		v.flash()
	await _wait(0.45)


## Whizbang the Wonderful: as the game starts its card shows big, then goes into the hero it picked (the game's
## first events; which of its decks stays hidden). It does not hold the game up: the mulligan comes under it.
func _show_recipes() -> void:
	var evs: Array = controller.game.history[0].get("events", []) if not controller.game.history.is_empty() else []
	var k := 0
	for ev in evs.filter(func(e): return e.type == "deck_recipe"):
		if Anim.instant or not is_inside_tree():
			return
		var p := int(ev.player)
		var cv := CardView.make(str(ev.card), 1.3)
		cv.name = "Recipe%d" % p
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.z_index = 120  # (over the mulligan screen)
		cv.pivot_offset = cv.size / 2.0
		cv.position = SHOW_AT + Vector2(0, 40 if p == viewer() else -40) - cv.size / 2.0
		_fx.add_child(cv)
		var hero: int = g.players[p].hero.id
		var to := _center_of(hero) - cv.size / 2.0
		cv.scale = Vector2(0.2, 0.2)
		cv.modulate.a = 0.0
		var tw := cv.create_tween()
		tw.tween_interval(Anim.d(0.3 + 0.6 * k))
		tw.tween_property(cv, "modulate:a", 1.0, Anim.d(0.1))
		tw.parallel().tween_property(cv, "scale", Vector2.ONE, Anim.d(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(Anim.d(1.0))
		tw.tween_property(cv, "position", to, Anim.d(0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(cv, "scale", Vector2(0.2, 0.2), Anim.d(0.35))
		tw.tween_callback(func():
			cv.queue_free()
			TableFx.spawn(_fx, "gain", _center_of(hero), Color(1.0, 0.85, 0.4))
			if _views.has(hero):
				_views[hero].flash()
				_pulse_node(_views[hero], 1.15))
		k += 1


## Magnetic: the played card (shown big, or the minion the player put down) flies into the Mech right of where it
## was put; that one swells with its Attack and Health and its keywords.
func _fuse(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	var host := int(ev.target)
	var src: Control = _flying.get(ev.entity)
	_flying.erase(ev.entity)
	if src == null and _views.has(ev.entity):  # put down by the player: it goes from its place (the layout lets it go)
		src = _views[ev.entity]
		_views.erase(ev.entity)
	_step_apply(st)
	var v = _views.get(host)
	if src and v and not Anim.instant and is_inside_tree():
		var c: Vector2 = src.position + src.size * src.scale / 2.0 if src.pivot_offset == Vector2.ZERO else src.position + src.size / 2.0
		src.pivot_offset = src.size / 2.0
		src.position = c - src.size / 2.0
		var tw := src.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(src, "position", _home_of(host) - src.size / 2.0, Anim.d(0.3))
		tw.tween_property(src, "scale", Vector2(0.2, 0.2), Anim.d(0.3))
		tw.tween_property(src, "modulate:a", 0.3, Anim.d(0.3))
		await _wait(0.3)
	if is_instance_valid(src):
		src.queue_free()
	var now := g.ent(host)
	if v is MinionView and now:
		var before: GameView.Ent = v.s.copy()
		for ench in now.enchantments:  # its numbers, from the game after the batch
			if int(ench.get("fuse", -1)) == int(ev.entity):
				_change(v.s, {"type": "buff", "target": host, "atk": ench.get("atk", 0), "hp": ench.get("hp", 0)}, 1)
		for k in now.tags:  # and its keywords
			if now.tags[k] is bool and now.tags[k] and not v.s.tags.has(k) and k != "EXHAUSTED":
				v.s.tags[k] = true
		v.queue_redraw()
		if v.s.atk() != before.atk():
			v.pop("atk")
		if v.s.health() != before.health():
			v.pop("hp")
		v.flash()
		_pulse_node(v, 1.15)
		if not Anim.instant and is_inside_tree():
			TableFx.spawn(_fx, "buff", _home_of(host), Palette.BUFFED)
	_step_sounds(st)
	await _wait(0.3)


## Start of Game (Baku the Mooneater, Genn Greymane, Prince Malchezaar): the card shows big; one that
## changes the Hero Power flies into it (it lights up, a new one or a cheaper one), one that shuffles
## cards in stays while they fly from it into the deck (the next step).
func _start_of_game(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	var p := int(ev.player)
	if _mulligan_waiting(_mull_wait):
		_mulligan_down()  # the hand first
		_stage_refresh()
		await _wait(0.35)
	_step_sounds(st)
	_step_apply(st)
	var cv := CardView.make(str(ev.card), 1.4)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.z_index = 60
	cv.pivot_offset = cv.size / 2.0
	cv.position = SHOW_AT - cv.size / 2.0
	cv.set_glow(Palette.SELECTED)
	_fx.add_child(cv)
	var shuffles := false  # what it does comes next: cards shuffled into its player's deck, else the Hero Power
	for e in _stage_events.slice(st.at + 1):
		if e.type in ["start_of_game", "turn_start"]:
			break
		shuffles = shuffles or (e.type == "add_to_deck" and int(e.player) == p)
	if Anim.instant or not is_inside_tree():
		if shuffles:
			_sog_cards[p] = cv
		else:
			cv.queue_free()
		return
	cv.scale = Vector2(0.2, 0.2)
	cv.create_tween().tween_property(cv, "scale", Vector2.ONE, Anim.d(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(0.9)
	if shuffles:
		_sog_cards[p] = cv  # the cards fly from it (the shuffle step); it goes at the batch's end
		return
	var power: EntityView = _views.get(g.players[p].hero_power.id)
	var to := _home_of(power.entity_id) if power else _center_of(g.players[p].hero.id)
	var tw := cv.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(cv, "position", to - cv.size / 2.0, Anim.d(0.3))
	tw.tween_property(cv, "scale", Vector2(0.25, 0.25), Anim.d(0.3))
	tw.chain().tween_callback(cv.queue_free)
	await _wait(0.3)
	TableFx.spawn(_fx, "gain", to, Color(1.0, 0.85, 0.4))
	if power:
		if power is PowerView:
			(power as PowerView).sync()  # (Genn Greymane: its cost now, green)
		power.flash()
		_pulse_node(power, 1.3)
	await _wait(0.3)


## A Joust: a card flies out of each deck to its side of the table (each labelled with whose it is), their
## costs are compared, the winner lights up and the loser darkens, then they go back into their decks.
func _joust(ev: Dictionary) -> void:
	var shown := _joust_cards(ev)
	if Anim.instant or not is_inside_tree():
		for c in shown:
			c.view.queue_free()
			c.label.queue_free()
		return
	Sound.play("draw")
	for c in shown:  # out of the deck face down, then it turns over
		var cv: CardView = c.view
		var at: Vector2 = cv.position
		cv.position = _pile_center(c.owner) - cv.size / 2.0
		cv.scale = Vector2(0.6, 0.6)
		cv.face_up = false
		var tw := cv.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(cv, "position", at, Anim.d(0.35))
		tw.parallel().tween_property(cv, "scale", Vector2.ONE, Anim.d(0.35))
		tw.tween_property(cv, "scale:x", 0.0, Anim.d(0.1))
		tw.tween_callback(func(): cv.face_up = true)
		tw.tween_property(cv, "scale:x", 1.0, Anim.d(0.12))
		c.label.modulate.a = 0.0
		c.label.create_tween().tween_property(c.label, "modulate:a", 1.0, Anim.d(0.25)).set_delay(Anim.d(0.3))
	await _wait(0.7)
	var costs := []  # each card's cost, big beside it: the higher one wins
	for c in shown:
		var cv: CardView = c.view
		var n := Palette.label(str(c.cost), 46, Color("8fc3ff"))
		n.add_theme_constant_override("outline_size", 10)
		n.size = Vector2(70, 60)
		n.position = cv.position + Vector2(-78, cv.size.y / 2.0 - 30)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.z_index = 64
		n.pivot_offset = n.size / 2.0
		n.scale = Vector2(0.3, 0.3)
		_fx.add_child(n)
		n.create_tween().tween_property(n, "scale", Vector2.ONE, Anim.d(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cv.pop("cost")
		costs.append(n)
	await _wait(0.5)
	for i in shown.size():
		var c: Dictionary = shown[i]
		var cv: CardView = c.view
		if c.won:
			cv.set_glow(Palette.SELECTED)
			cv.create_tween().tween_property(cv, "scale", Vector2(1.12, 1.12), Anim.d(0.2)).set_trans(Tween.TRANS_BACK)
			costs[i].add_theme_color_override("font_color", Palette.ATTACK)
			_pulse_node(costs[i], 1.3)
		else:
			cv.create_tween().tween_property(cv, "modulate", Color(0.42, 0.42, 0.42), Anim.d(0.2))
			costs[i].modulate = Color(0.55, 0.55, 0.55)
	await _wait(1.0)
	for n in costs:
		n.queue_free()
	for c in shown:  # back into their decks
		var cv: CardView = c.view
		c.label.queue_free()
		var tw := cv.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(cv, "position", _pile_center(c.owner) - cv.size / 2.0, Anim.d(0.32))
		tw.tween_property(cv, "scale", Vector2(0.5, 0.5), Anim.d(0.32))
		tw.chain().tween_callback(cv.queue_free)
	await _wait(0.35)


## Where the two Joust cards stand (their middle; each player's toward its own deck).
const JOUST_AT := Vector2(990, 330)


## The cards of a Joust, made and placed (not yet animated): [{view, label, owner, cost, won}], the
## jouster's first; a side that had no minion shows none.
func _joust_cards(ev: Dictionary) -> Array:
	var p := int(ev.player)
	var won := bool(ev.get("won", false))
	var out := []
	for i in 2:
		var card := str(ev.get("card" if i == 0 else "foe_card", ""))
		if card == "":
			continue
		var owner := p if i == 0 else 1 - p
		var own := owner == viewer()
		var cv := CardView.make(card)
		cv.back = _back(owner)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.z_index = 63
		cv.pivot_offset = cv.size / 2.0
		cv.position = JOUST_AT + Vector2(0, 150 if own else -150) - cv.size / 2.0
		cv.set_meta("owner", owner)
		_fx.add_child(cv)
		var name := Palette.label(Profile.short(_side_name(owner)), 20, Palette.SELECTED if own else Color("ff8787"))
		name.add_theme_constant_override("outline_size", 6)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.size = Vector2(200, 28)
		name.position = cv.position + Vector2(cv.size.x / 2.0 - 100, cv.size.y + 4 if own else -32)
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name.z_index = 63
		_fx.add_child(name)
		out.append({"view": cv, "label": name, "owner": owner, "cost": int(CardDb.card(card).get("cost", 0)), "won": won == (i == 0)})
	return out


## A Secret goes off: its card shows big over its place (turning over out of the Secret), with its reveal
## sound (the card's own, else the Secret sound), then the Secret is gone.
func _reveal_secret(st: Dictionary) -> void:
	var ev: Dictionary = st.evs[0]
	var at := _center_of(ev.entity) if _views.has(ev.entity) else _center_of(g.players[int(ev.player)].hero.id)
	_step_sounds(st)
	if str(ev.get("card", "")) != "":
		var cv := _secret_card(ev, at)
		if not Anim.instant and is_inside_tree():
			var tw := cv.create_tween()
			tw.tween_property(cv, "scale", Vector2.ONE, Anim.d(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(cv, "position", cv.get_meta("to"), Anim.d(0.22)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(cv, "scale:x", 0.0, Anim.d(0.1))
			tw.tween_callback(func(): cv.face_up = true)
			tw.tween_property(cv, "scale:x", 1.0, Anim.d(0.12))
			tw.tween_interval(Anim.d(0.9))
			tw.tween_property(cv, "modulate:a", 0.0, Anim.d(0.25))
			tw.tween_callback(cv.queue_free)
			TableFx.spawn(_fx, "gain", at, cv.glow)
			await _wait(1.3)
		else:
			cv.queue_free()
	_step_apply(st)


## The big card of a Secret going off, at the Secret (meta "to": where it grows to, kept on the table).
func _secret_card(ev: Dictionary, at: Vector2) -> CardView:
	var cv := CardView.make(str(ev.card), 1.4)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.z_index = 66
	cv.pivot_offset = cv.size / 2.0
	cv.face_up = Anim.instant or not is_inside_tree()
	var half := cv.size / 2.0
	var mid := Vector2(clampf(at.x, half.x + 8.0, 1272.0 - half.x), clampf(at.y, half.y + 8.0, 712.0 - half.y))
	cv.position = at - half
	cv.scale = Vector2(0.15, 0.15)
	cv.set_meta("to", mid - half)
	cv.set_meta("secret", int(ev.entity))
	cv.set_glow(PowerView.SECRET_COLORS.get(CardDb.card(str(ev.card)).get("cardClass", ""), Color("7048e8")))
	_fx.add_child(cv)
	if Anim.instant or not is_inside_tree():
		cv.position = mid - half
		cv.scale = Vector2.ONE
	return cv


# --- End Turn and the aiming spell ---------------------------------------------------

## The End Turn button turns over (as if around its middle line) when the turn changes sides: "End Turn"
## on the player's own turn, "Enemy Turn" on the other's.
## spin: it turns around its upright middle line instead (the rope's bang).
func _set_end_side(mine: bool, spin := false) -> void:
	var text := tr("End Turn") if mine else tr("Enemy Turn")
	var side := "own" if mine else "enemy"
	var first := not _end_turn.has_meta("side")
	if _end_turn.get_meta("side", "") == side:
		if not _end_turn.has_meta("flip"):
			_end_turn.text = text  # (the language changed)
		return
	_end_turn.set_meta("side", side)
	if _end_turn.has_meta("flip"):
		(_end_turn.get_meta("flip") as Tween).kill()
		_end_turn.remove_meta("flip")
		_end_turn.scale = Vector2.ONE
		_end_turn.self_modulate = Color.WHITE
	if first or Anim.instant or not is_inside_tree():
		_end_turn.text = text
		return
	_end_turn.pivot_offset = _end_turn.size / 2.0
	var flat := "scale:x" if spin else "scale:y"  # the axis that goes through 0, and the other one
	var wide := "scale:y" if spin else "scale:x"
	var tw := _end_turn.create_tween()
	tw.tween_property(_end_turn, flat, 0.0, Anim.d(0.14)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_end_turn, wide, 1.06, Anim.d(0.14))
	tw.parallel().tween_property(_end_turn, "self_modulate", Color(0.5, 0.5, 0.5), Anim.d(0.14))
	tw.tween_callback(func(): _end_turn.text = text)
	tw.tween_property(_end_turn, flat, 1.0, Anim.d(0.22)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_end_turn, wide, 1.0, Anim.d(0.22))
	tw.parallel().tween_property(_end_turn, "self_modulate", Color.WHITE, Anim.d(0.22))
	tw.tween_callback(func(): _end_turn.remove_meta("flip"))
	_end_turn.set_meta("flip", tw)


## A targeted spell from the hand while it aims: the card turns into its element's light where the arrow
## starts (the card itself hides); -1 ends it and the card shows again (back in the hand, or played).
func _set_orb(id: int, at := Vector2.ZERO) -> void:
	if id != _orb_card and _views.has(_orb_card):
		_views[_orb_card].modulate.a = 1.0
	_orb_card = id
	if id < 0:
		_orb.visible = false
		return
	var e := g.ent(id)
	_orb.show_at(e.card_id if e else "", at)
	if _views.has(id):
		_views[id].modulate.a = 0.0


## Whether id is a spell (not a minion) in the local player's hand: aimed, it turns into its orb.
func _aiming_spell(id: int) -> bool:
	var e := g.ent(id)
	return e != null and e.zone == "HAND" and e.controller == viewer() and not e.is_minion()


## Where the arrow of a spell aimed from the hand starts (its orb): over the player's hero.
func _orb_at() -> Vector2:
	return OWN_HERO + HeroView.SIZE / 2.0


func _element_color(card_id: String) -> Color:
	return TableFx.element_color(card_id)


## The attacker leaps at its target and back; the hit lands when it touches. One that stopped
## half-way (_lunge_half) goes on from there; with its target gone it only goes back.
func _lunge(attacker: int, defender: int, land: Callable) -> void:
	var v: EntityView = _views.get(attacker)
	if v == null:
		_hold.erase(attacker)  # (bounced or destroyed on its way)
		return
	var home: Vector2 = v.get_meta("leap_home", v.position)
	v.remove_meta("leap_home")
	v.z_index = 40
	v.raised = true  # (it rises off the board: Tactile)
	_hold[attacker] = true  # the layout leaves it to the leap back
	if _views.has(defender):
		var target := _home_of(defender) - v.size * v.scale / 2.0  # (a Defender just summoned is on its way there)
		var tw := v.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(v, "position", home.lerp(target, 0.82), Anim.d(0.22))
		await tw.finished
		if Match.shake_enabled:
			_shake()
	land.call()
	if _views.get(attacker) != v:  # killed by the hit: it fades out where it is
		_hold.erase(attacker)
		return
	var back := v.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	back.tween_property(v, "position", home, Anim.d(0.24))
	await back.finished
	_hold.erase(attacker)
	v.z_index = 0
	v.raised = false


## The attacker sets off at its target and stops half-way: something happens on its way
## (a Secret is revealed, a trigger goes off); _lunge goes on from there.
func _lunge_half(attacker: int, toward: int) -> void:
	var v: EntityView = _views.get(attacker)
	if v == null:
		return
	v.set_meta("leap_home", v.position)
	v.z_index = 40
	v.raised = true
	_hold[attacker] = true
	# not far: the rows touch, and what comes on the way (a Defender, Snakes) must show beside it
	var target := _center_of(toward) - v.size * v.scale / 2.0
	var go := minf(0.45, 90.0 / maxf(1.0, v.position.distance_to(target)))
	var tw := v.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "position", v.position.lerp(target, go), Anim.d(0.24))
	await tw.finished


## The hero power button flashes (its arrow and effects are the next steps).
func _pulse(id: int) -> void:
	var v: EntityView = _views.get(id)
	if v == null:
		return
	v.pivot_offset = v.size / 2.0
	var tw := v.create_tween()
	tw.tween_property(v, "scale", Vector2(1.3, 1.3), Anim.d(0.14))
	tw.tween_property(v, "scale", Vector2.ONE, Anim.d(0.14))
	await _wait(0.3)


## A revealed Secret shows big for a moment where played cards show (the middle of the table
## stays clear: an attack may wait there half-way).
func _reveal(card_id: String, hold := 0.8) -> void:
	var cv := CardView.make(card_id, 1.4)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.position = SHOW_AT - cv.size / 2.0
	cv.pivot_offset = cv.size / 2.0
	cv.scale = Vector2(0.2, 0.2)
	_fx.add_child(cv)
	var tw := cv.create_tween()
	tw.tween_property(cv, "scale", Vector2.ONE, Anim.d(0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(Anim.d(hold))
	tw.tween_property(cv, "modulate:a", 0.0, Anim.d(0.25))
	tw.tween_callback(cv.queue_free)
	await _wait(hold + 0.1)


func _banner(text: String) -> void:
	var l := Palette.label(text, 54, Palette.ATTACK)
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, 80)
	l.position = Vector2(0, 290)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, Anim.d(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(Anim.d(0.7))
	tw.tween_property(l, "modulate:a", 0.0, Anim.d(0.3))
	tw.tween_callback(l.queue_free)


## A shard of a shattered hero portrait: a triangle of the picture that flies off,
## spins, falls and fades.
class _Shard:
	extends Node2D
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var tex: Texture2D
	var vel := Vector2.ZERO
	var spin := 0.0
	var life := 1.5
	var _t := 0.0

	## Cuts the hero's portrait rect into jagged triangles (a grid with shaken corners), each a shard of its picture
	## framed as the portrait has it (Art.square, the "hero" window).
	static func cut(rect: Rect2, card_id: String) -> Array:
		var tex := Art.texture(card_id)
		var pic := Art.square(rect, card_id, "hero")
		var out := []
		var cols := 6
		var rows := 7
		var grid := []
		for y in rows + 1:
			var row := []
			for x in cols + 1:
				var p := Vector2(float(x) / cols, float(y) / rows)
				if x > 0 and x < cols and y > 0 and y < rows:
					p += Vector2(randf_range(-0.4, 0.4) / cols, randf_range(-0.4, 0.4) / rows)
				row.append(p)
			grid.append(row)
		var c := rect.get_center()
		for y in rows:
			for x in cols:
				var a: Vector2 = grid[y][x]
				var b: Vector2 = grid[y][x + 1]
				var d: Vector2 = grid[y + 1][x]
				var e: Vector2 = grid[y + 1][x + 1]
				for tri in [[a, b, e], [a, e, d]]:
					var sh := _Shard.new()
					var mid: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
					sh.position = rect.position + mid * rect.size
					for q in tri:
						sh.pts.append((q - mid) * rect.size)
						sh.uv.append((rect.position + q * rect.size - pic.position) / pic.size)
					sh.tex = tex
					var away := (sh.position - c).normalized()
					sh.vel = away * randf_range(140, 420) + Vector2(0, randf_range(-260, -60))
					sh.spin = randf_range(-9, 9)
					sh.life = randf_range(1.0, 1.5)
					sh.z_index = 80
					out.append(sh)
		return out

	func _process(delta: float) -> void:
		_t += delta
		vel.y += 900 * delta
		position += vel * delta
		rotation += spin * delta
		modulate.a = clampf(1.0 - _t / life, 0.0, 1.0)
		if _t >= life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if tex:
			draw_colored_polygon(pts, Color.WHITE, uv, tex)
		else:
			draw_colored_polygon(pts, Color("8a6d3b"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(1, 0.8, 0.4, 0.6), 1.0)


## The fatigue card: dark, with a skull and the damage it deals.
class _Fatigue:
	extends Control
	var amount := 1
	var text := "Fatigue"

	func _init() -> void:
		size = Vector2(100, 140)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(Palette.box(Color("1a1325"), 10, Color("6741d9"), 3), r)
		draw_style_box(Palette.box(Color("2b1d3f"), 8, Color("4c2f8a"), 1), r.grow(-7))
		var pic := Sprites.get_tex("fatigue")
		var c := Vector2(size.x / 2.0, 52)
		if pic:  # the generated picture in an arch, like a card's art
			var art := Rect2(Vector2(12, 12), Vector2(size.x - 24, 76))
			var arch := Art.outline("arch", art)
			var uv := PackedVector2Array()
			for p in arch:
				uv.append((p - art.position) / art.size)
			draw_colored_polygon(arch, Color.WHITE, uv, pic)
			Frames.ring(self, arch, Color("6741d9"), 2)
		else:  # a skull
			draw_circle(c, 22, Color("e9ecef"))
			draw_circle(c + Vector2(-8, -3), 6, Color("1a1325"))
			draw_circle(c + Vector2(8, -3), 6, Color("1a1325"))
			draw_rect(Rect2(c + Vector2(-10, 14), Vector2(20, 10)), Color("e9ecef"))
			for i in 3:
				draw_line(c + Vector2(-6 + i * 6, 15), c + Vector2(-6 + i * 6, 24), Color("1a1325"), 2)
		var f := Fonts.ui(700)
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(f, Vector2((size.x - tw) / 2.0, 100), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e5dbff"))
		Frames.attack(self, Vector2(size.x / 2.0, 122), amount, 13)


## Flames licking up a burning card.
## A speech bubble: a round-cornered cloud with a shadow and a tail pointing at
## the hero on its right.
class _Bubble:
	extends PanelContainer

	func _init() -> void:
		var st := Palette.box(Color("fbf3df"), 22, Color("2a2118"), 3)
		st.set_content_margin_all(14)
		st.content_margin_left = 18
		st.content_margin_right = 18
		st.shadow_color = Color(0, 0, 0, 0.35)
		st.shadow_size = 6
		st.shadow_offset = Vector2(2, 4)
		add_theme_stylebox_override("panel", Tactile.panel(st))

	func _draw() -> void:  # the tail, drawn over the panel's right edge
		var y := size.y * 0.62
		var tail := PackedVector2Array([Vector2(size.x - 3, y - 12), Vector2(size.x + 26, y + 16), Vector2(size.x - 3, y + 8)])
		draw_colored_polygon(tail, Color("fbf3df"))
		draw_polyline(PackedVector2Array([tail[0], tail[1], tail[2]]), Color("2a2118"), 3.0, true)


## A soft glow behind a button (EntityView.soft_glow around its rect).
class _Halo:
	extends Control
	var color := Palette.PLAYABLE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		if visible:
			queue_redraw()

	func _draw() -> void:
		EntityView.soft_glow(self, Callable(), color, Rect2(Vector2.ZERO, size), 10)


class _Orb:
	extends Control
	var color := Color.WHITE
	var _boom := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func burst() -> void:
		var tw := create_tween()
		tw.tween_property(self, "_boom", 1.0, Anim.d(0.25))
		tw.parallel().tween_property(self, "modulate:a", 0.0, Anim.d(0.25))
		tw.tween_callback(queue_free)

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var r := 14.0 + _boom * 50.0
		draw_circle(Vector2.ZERO, r * 1.6, Color(color, 0.25))
		draw_circle(Vector2.ZERO, r, color)
		draw_circle(Vector2.ZERO, r * 0.45, Color(1, 1, 1, 0.9))


## The whole batch at once (tests, a table not on the screen).
func _effects_now(events: Array) -> void:
	var old := {}
	for id in _views:
		old[id] = _views[id].position + _views[id].size / 2.0
	for ev in events:  # a card made by a card on the table (Antonidas, Ysera) comes from it, not from the deck
		if ev.type == "add_to_hand" and _views.has(ev.get("by_id", -1)) and not _views.has(ev.entity) and not _moved.has(ev.entity):
			_moved[ev.entity] = _center_of(ev.by_id)
	for ev in events:  # the new card takes the old one's place instead of dying and arriving
		var pair: Array = {"return_to_hand": [ev.get("entity", -1), ev.get("new", -1)], "transform": [ev.get("from", -1), ev.get("to", ev.get("entity", -1))]}.get(ev.type, [])
		if not pair.is_empty() and _views.has(pair[0]):
			_moved[pair[1]] = _center_of(pair[0])
			_quiet[pair[0]] = true
	var was := {}  # (the heroes' armor before: a blow's whole number)
	for id in _views:
		if _views[id] is HeroView:
			was[id] = (_views[id] as HeroView).s.copy()
	refresh()
	var big := false
	var hero_hit := 0  # 1: a hero took damage, 2: more than 5
	var heard := {}
	for ev in events:
		var sfx := Sound.sound_for(ev, g, viewer())
		if not heard.has(sfx):  # one copy of each sound per action
			heard[sfx] = true
			Sound.play(sfx)
		Sound.music_for(ev, g)  # a legendary's play music
		var line := Sound.line_for(ev, g)
		if ev.type == "attack" and g.ent(ev.attacker):
			Sound.attack_start(g.ent(ev.attacker).card_id)
		elif not line.is_empty():
			Sound.say(line[0], line[1])
		match ev.type:
			"damage", "armor_lost":
				var on_hero := g.ent(ev.target) != null and g.ent(ev.target).is_hero()
				var blow := _blow(ev, was.get(ev.target))
				was.erase(ev.target)  # (its next blow finds no armor)
				var heavy: bool = on_hero and blow > 5
				# a hero's damage shows bigger; a blow of more than 5 hits harder
				_splat(ev.target, "-%d" % blow, false, old, 1.5 if heavy else (1.25 if on_hero else 1.0))
				if on_hero:
					hero_hit = maxi(hero_hit, 2 if heavy else 1)
				big = big or ev.amount >= 5
			"heal":
				_splat(ev.target, "+%d" % ev.amount, true, old)
			"armor":
				_float_text(g.players[ev.player].hero.id, "+%d" % ev.amount, Palette.ARMOR, old)
			"divine_shield_lost":
				_splat(ev.target, "0", false, old)
			"secret_revealed":
				show_hint(tr("Secret: %s") % CardText.name(ev.card), 2.5)
			"quest_done":
				show_hint(tr("Quest completed: %s") % CardText.name(ev.card), 3.0)
	if hero_hit == 2:
		Sound.play("hit_big")
	if Match.shake_enabled and (big or hero_hit > 0):
		_shake(2.0 if hero_hit == 2 else 1.0)


## A blow's whole number: a hero's armor (as `was` had it) takes it first, the engine's damage event says the rest
## (when the armor took it all: armor_lost).
static func _blow(ev: Dictionary, was: GameView.Ent) -> int:
	if ev.type == "damage" and was != null and was.is_hero():
		return int(ev.amount) + int(was.tags.get("ARMOR", 0))
	return int(ev.amount)


## A damage (or heal) splat with its number on a minion or hero (TableFx.splat), k its size; old: where views that
## are gone stood.
func _splat(id: int, text: String, heal: bool, old: Dictionary, k := 1.0) -> void:
	if _views.has(id):
		TableFx.splat(_fx, _center_of(id), text, heal, k, _views[id])
	elif old.has(id):
		TableFx.splat(_fx, old[id], text, heal, k)


func _float_text(id: int, text: String, color: Color, old: Dictionary, font_size := 30) -> void:
	var at: Vector2
	if _views.has(id):
		at = _views[id].position + _views[id].size / 2.0
	elif old.has(id):
		at = old[id]
	else:
		return
	if not Anim.instant:
		var splash := _Orb.new()
		splash.color = Color(color, 0.85)
		splash.position = at
		_fx.add_child(splash)
		splash.burst()
	var l := Palette.label(text, font_size, color)
	l.add_theme_constant_override("outline_size", maxi(8, font_size / 4))
	l.position = at - Vector2(font_size * 0.66, font_size * 0.66)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


## The table shakes; strength 2 is a heavy blow (wider and longer). The effects over it (splats, numbers, flying
## cards: _fx) shake with it.
func _shake(strength := 1.0) -> void:
	var tw := create_tween()
	for i in int(6 * strength):
		var at := Vector2(randf_range(-8, 8), randf_range(-6, 6)) * strength
		tw.tween_property(_layer, "position", at, 0.04)
		tw.parallel().tween_property(_fx, "position", at, 0.04)
	tw.tween_property(_layer, "position", Vector2.ZERO, 0.05)
	tw.parallel().tween_property(_fx, "position", Vector2.ZERO, 0.05)


# --- overlays -------------------------------------------------------------------

func _close_overlay() -> void:
	if _overlay:
		remove_child(_overlay)
		_overlay.queue_free()
		_overlay = null
		_update_watch_bar()


## framed: a popup window (a panel in the middle) instead of the title and buttons right on the dimmed table.
func _open_overlay(title: String, framed := false) -> VBoxContainer:
	_close_overlay()
	_overlay = Control.new()
	_overlay.z_index = 100  # above the hand cards
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	if framed:
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var panel := PanelContainer.new()
		var frame := Palette.frame()
		frame.set_content_margin_all(28)
		panel.add_theme_stylebox_override("panel", Tactile.panel(frame))
		panel.add_child(box)
		center.add_child(panel)
		_overlay.add_child(center)
	else:
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_overlay.add_child(box)
	var t := Palette.label(title, 34, Palette.ATTACK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	add_child(_overlay)
	_update_watch_bar()
	return box


func _card_row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	return row


func _centered_button(box: VBoxContainer, text: String, name: String, fn: Callable) -> Button:
	var c := CenterContainer.new()
	var b := Palette.button(text, name)
	b.pressed.connect(fn)
	c.add_child(b)
	box.add_child(c)
	return b


func _refresh_overlay() -> void:
	if replay:
		_close_overlay()  # the replay's bar shows the result
		return
	if _overlay and _overlay.name == "ConnectionLost":
		return
	if g.game_over:
		if _ending:
			return  # the losing hero is still shattering; the result comes after
		if _overlay == null or _overlay.name != "GameOver":
			var res := result()
			var box := _open_overlay(res[1])
			_overlay.name = "GameOver"
			_result_look(box, res[0])
			if res[0] != "draw":
				Sound.music(res[0])  # the music set's victory or defeat jingle, when it has one
			if tutorial:
				_tutorial_result(box)
			elif arena:
				_arena_result(box)
			elif watching:
				_centered_button(box, tr("Leave"), "LeaveWatch", _leave)
			elif lobby:
				_centered_button(box, lobby_label if lobby_label != "" else tr("Back to the lobby"), "BackToLobby", _leave)
			else:
				_centered_button(box, tr("Back to Menu"), "BackToMenu", _leave)
		return
	if g.phase == "MULLIGAN" and my_action():
		if _overlay == null or _overlay.name != "Mulligan" or _mull_wait >= 0:  # (hot-seat: the next player's)
			_mull_wait = -1
			_show_mulligan()
		return
	if _mull_wait >= 0 and _overlay and _overlay.name == "Mulligan":
		return  # chosen: the new cards come in
	if g.phase == "MULLIGAN" and not watching and g.players[viewer()].mulliganed and not g.players[1 - viewer()].mulliganed:
		show_hint(tr("Waiting for the opponent…"), 2.0)  # (the turn timer keeps it on online)
	if not g.pending.is_empty() and my_action():
		if _overlay == null or _overlay.name != "Choice":
			_show_choice()
		return
	if _overlay and _overlay.name == "ConnectionLost":
		return
	if _overlay and _overlay.name in ["Mulligan", "Choice", "GameOver"]:
		_close_overlay()


## The result screen: the picture of the result (opaque: the table does not show through) behind a big title that
## grows in (the pack's ui/result_<kind> picture, if it has one).
func _result_look(box: VBoxContainer, kind: String) -> void:
	var art := TextureRect.new()
	art.name = "ResultArt"
	art.set_meta("kind", kind)
	art.texture = Packs.picture("result_" + kind)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(art)
	_overlay.move_child(art, 1)  # over the dimming, under the title and buttons
	var title := box.get_child(0) as Label
	title.name = "ResultTitle"
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_color", {"victory": Color("ffd75e"), "defeat": Color("c9d4e6"), "draw": Color("f0e2c0")}[kind])
	if Anim.instant:
		return
	art.modulate.a = 0.0
	create_tween().tween_property(art, "modulate:a", 1.0, Anim.d(0.8))
	title.pivot_offset = Vector2(640, 40)
	title.scale = Vector2(0.5, 0.5)
	create_tween().tween_property(title, "scale", Vector2.ONE, Anim.d(0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The Arena's score under the result (it may change a moment later: the game
## is counted right after it ends) and the way back to its lobby.
func _arena_result(box: VBoxContainer) -> void:
	var line := Palette.label("", 30, Palette.TEXT)
	line.name = "ArenaScore"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	var show := func():
		if not is_instance_valid(line):
			return
		line.text = tr("Arena: you %d : %d opponent") % arena.score
		if arena.over:
			line.text += "\n" + (tr("You won the Arena!") if arena.winner == 0 else tr("You lost the Arena"))
	show.call()
	arena.changed.connect(show)
	line.tree_exiting.connect(func(): if arena.changed.is_connected(show): arena.changed.disconnect(show))
	_centered_button(box, tr("Back to the Arena"), "BackToArena", _leave)


func _tutorial_result(box: VBoxContainer) -> void:
	var n := tutorial.number
	if g.winner == viewer():
		Progress.complete(n)
		var row := _card_row(box)
		row.add_child(CardView.make(tutorial.mission.reward, 1.4))
		var line := Palette.label(tutorial.mission.reward_line, 24)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(line)
		var after := Missions.next(n)
		if after > 0:
			_centered_button(box, tr("Next Mission"), "NextMission", func(): tutorial_next.emit(after))  # main shows its intro first
	else:
		_centered_button(box, tr("Try Again"), "TryAgain", func(): tutorial_retry.emit(n))
	_centered_button(box, tr("Back"), "BackToMenu", _leave)


func _show_mulligan() -> void:
	var p := controller.actor()
	_start_lines()
	var box := _open_overlay(tr("Choose cards to replace"))
	_overlay.name = "Mulligan"
	_overlay.set_meta("title", box.get_child(0))
	var row := _card_row(box)
	var marked := {}
	var views := []
	var hand := g.players[p].hand
	for i in hand.size():
		var cv := CardView.make(hand[i].card_id, 1.3)
		cv.show_entity(hand[i], g)
		cv.pivot_offset = cv.size / 2.0
		cv.clicked.connect(func(v):
			v.marked = not v.marked
			marked[v.entity_id] = v.marked
			v.queue_redraw())
		row.add_child(cv)
		views.append(cv)
		if not Anim.instant:  # the cards come out one after another
			cv.scale = Vector2(0.2, 0.2)
			cv.modulate.a = 0.0
			var tw := cv.create_tween().set_parallel()
			tw.tween_property(cv, "scale", Vector2.ONE, Anim.d(0.35)).set_delay(Anim.d(0.12 * i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(cv, "modulate:a", 1.0, Anim.d(0.2)).set_delay(Anim.d(0.12 * i))
	var count := Palette.label("", 84, Palette.OPPONENT)
	count.name = "MulliganTimer"
	_mulligan_count = count
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.add_theme_constant_override("outline_size", 14)
	count.visible = false
	var confirm := _centered_button(box, tr("Confirm"), "Confirm", func():
		var ids: Array = []
		for id in marked:
			if marked[id]:
				ids.append(id)
		ids.sort()
		if Anim.instant or not is_inside_tree():
			_close_overlay()
			controller.submit({"type": "mulligan", "player": p, "replace": ids})
			return
		var confirm := _overlay.find_child("Confirm", true, false) as Button
		confirm.disabled = true
		confirm.modulate.a = 0.0
		var slots := {}  # where each card stands, for the new ones to land in
		for cv in views:
			slots[cv.entity_id] = cv.global_position
			cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.set_meta("slots", slots)
		_overlay.set_meta("views", views)
		_overlay.set_meta("replaced", ids)
		if not ids.is_empty():  # replaced cards fly back into the deck
			for cv in views:
				if marked.get(cv.entity_id, false):
					var tw: Tween = cv.create_tween().set_parallel()
					tw.tween_property(cv, "scale", Vector2(0.3, 0.3), Anim.d(0.35))
					tw.tween_property(cv, "modulate:a", 0.0, Anim.d(0.35))
					tw.tween_property(cv, "global_position", _piles[0].global_position, Anim.d(0.35))
			await _wait(0.4)
		if _overlay == null or _overlay.name != "Mulligan" or g.players[p].mulliganed:
			return  # the timer or a lost connection got there first
		_mull_wait = p  # the overlay stays: the new cards come into it
		controller.submit({"type": "mulligan", "player": p, "replace": ids}))
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.position = Vector2(0, confirm.custom_minimum_size.y - 6)  # under Confirm, on the own portrait; out of the
	count.size = Vector2(confirm.custom_minimum_size.x, 96)  # column, so the cards and Confirm stay where they are
	confirm.add_child(count)


func _show_choice() -> void:
	var box := _open_overlay(tr("Choose a card"))
	_overlay.name = "Choice"
	var source := g.ent(int(g.pending.get("source", -1)))  # the card that asks (a Discover, an Adapt)
	Sound.play(Sound.card_sound(source.card_id if source else "", "choose"))
	var row := _card_row(box)
	for a in controller.legal().filter(func(x): return x.type == "choose" and x.player == viewer()):
		var e := g.ent(a.option)
		var cv := CardView.make(e.card_id, 1.3)
		cv.entity_id = e.id
		var act: Dictionary = a
		cv.clicked.connect(func(_v):
			_close_overlay()
			controller.submit(act))
		row.add_child(cv)


func _show_choose_one(choices: Array) -> void:
	var box := _open_overlay(tr("Choose One"))
	_overlay.name = "ChooseOne"
	var row := _card_row(box)
	var card := g.ent(_sel.id)
	Sound.play(Sound.card_sound(card.card_id, "choose"))
	var opts: Array = Rules.hooks(card.card_id).get("choose_one", [])
	for c in choices:
		var cv := CardView.make(opts[c - 1 if c > 2 else c], 1.3)  # (choice 2 is "both": a third option is 3)
		var choice: int = c
		cv.clicked.connect(func(_v):
			_close_overlay()
			_sel.choice = choice
			_sel.actions = _sel.actions.filter(func(a): return a.choice == choice)
			_advance())
		row.add_child(cv)
	_centered_button(box, tr("Cancel"), "CancelChoice", func():
		_close_overlay()
		cancel())


## Debug: the current position as JSON (also copied to the clipboard).
func show_json() -> void:
	var text := JSON.stringify(controller.dump(), "  ")
	DisplayServer.clipboard_set(text)
	var box := _open_overlay(tr("Position (copied to clipboard)"))
	_overlay.name = "Json"
	var ed := TextEdit.new()
	ed.text = text
	ed.custom_minimum_size = Vector2(900, 480)
	var c := CenterContainer.new()
	c.add_child(ed)
	box.add_child(c)
	_centered_button(box, tr("Close"), "CloseJson", _close_overlay)
