extends TestCase
## The game server screen and the connection, on messages as the Rust server
## sends them (server/src/ws.rs): a tag and an Arena run may be null, rank 0 is Legend.

const ME := {"user": "anna", "tag": null, "arena": null, "season": "2026-10",
	"rank": {"rank": 25.0, "stars": 1.0, "streak": 1.0, "legend": null}}
const RUN := {"heroes": ["HERO_01", "HERO_08", "HERO_06"], "hero": "", "cards": [], "offer": [], "done": false, "wins": 0.0, "losses": 0.0}


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _view(logged_in := false) -> ServerView:
	var v := ServerView.new()
	var l := FakeLink.new()
	l.url = "ws://localhost:7377"
	v.link = l
	if logged_in:
		l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	root().add_child(v)
	return v


func _free(v: ServerView) -> void:
	var l := v.link
	v.free()
	l.free()


func _press(parent: Node, button_name: String) -> void:
	var b := parent.find_child(button_name, true, false) as Button
	check(b != null and b.is_visible_in_tree() and not b.disabled, button_name + " shown")
	if b:
		b.pressed.emit()


## 0.78.1: the top bar's tabs and icons stay clear of the bar's lower line; the game's name takes the room up to the
## player's name; "Choose a deck" on a raised plate.
func test_the_lobby_top_bar_and_heading() -> void:
	var v := _view(true)
	var bar := v.find_child("TopBar", true, false) as Control
	for n in ["TabPlay", "TabArena", "Ladder", "Logout"]:
		var b := v.find_child(n, true, false) as Control
		check(b.get_global_rect().end.y <= bar.get_global_rect().end.y - 10, "%s clear of the line under it (its shadow too): %s" % [n, b.get_global_rect()])
	var game := v.find_child("GameName", true, false) as Control
	var who := v.find_child("PlayerName", true, false) as Label
	var text_x := who.get_global_rect().end.x - who.get_theme_font("font").get_string_size(who.text, HORIZONTAL_ALIGNMENT_LEFT, -1, who.get_theme_font_size("font_size")).x
	text_x = minf(text_x, (v.find_child("RankLine", true, false) as Control).get_global_rect().position.x)  # (the rank under the name)
	check(game.get_global_rect().end.x >= text_x - 40, "the game's name reaches the player's name and rank: %s, %s" % [game.get_global_rect().end.x, text_x])
	check(game.get_global_rect().end.x <= text_x - 8, "and stays clear of it")
	var head := v.find_child("DeckHead", true, false) as Panel
	check(head != null and head.get_theme_stylebox("panel") is Tactile.Box, "Choose a deck on a raised plate")
	_free(v)


func test_null_tag_and_arena_after_login() -> void:
	var v := _view()
	eq(v.stage, "login", "an open connection without a session: log in")
	eq((v.find_child("Password", true, false) as LineEdit).virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_PASSWORD,
		"a phone's keyboard and password manager see a password field")
	v.link.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	eq(v.stage, "lobby")
	var who := v.find_child("PlayerName", true, false) as Label
	eq(who.text, "anna", "no <null> tag")
	var badge := v.find_child("RankLine", true, false) as RankBadge
	check(badge.text() == "25" and badge.tooltip_text.contains("25"), "the rank under the tag: the emblem, the number and the stars")
	check(badge.get_global_rect().end.x <= who.get_global_rect().end.x + 1 and badge.position.y > who.position.y, "right under the tag")
	# the top right: the Scoreboard and Log out are icons; the name, the rank, the picture and the icons apart
	var pic := v.find_child("PlayerAvatar", true, false) as Control
	var lad := v.find_child("Ladder", true, false) as Button
	var out := v.find_child("Logout", true, false) as Button
	for b: Button in [lad, out]:
		check(b.text == "" and b.get_node_or_null("Icon") is IconView and b.tooltip_text != "", b.name + ": an icon with its tooltip")
	var row: Array[Rect2] = [who.get_global_rect(), Rect2(pic.global_position, Vector2(50, 50)), lad.get_global_rect(), out.get_global_rect()]
	check(badge.get_global_rect().end.x + 6 <= row[1].position.x and who.get_global_rect().end.x + 6 <= row[1].position.x, "the rank and the name clear of the picture")
	for i in range(1, row.size() - 1):
		check(row[i].end.x + 4 <= row[i + 1].position.x, "apart: %s, %s" % [row[i], row[i + 1]])
	check(out.get_global_rect().end.x <= 1280, "on the screen")
	eq(v.arena, {})
	v.link.dispatch({"t": "arena", "state": null})
	eq(v.arena, {})
	_free(v)


func test_invite_key_field_when_the_server_wants_one() -> void:
	var v := _view()
	var l := v.link as FakeLink
	eq(l.of("signup_info").size(), 1, "the login form asks whether a key is needed")
	var key := v.find_child("InviteKey", true, false) as LineEdit
	check(not key.is_visible_in_tree(), "no key field on an open server")
	(v.find_child("User", true, false) as LineEdit).text = "anna"
	(v.find_child("Password", true, false) as LineEdit).text = "password123"
	_press(v, "Register")
	eq(l.of("register")[-1].has("key"), false, "no key sent to an open server (an older one refuses the field)")
	l.dispatch({"t": "signup_info", "invite_only": true})
	key = v.find_child("InviteKey", true, false) as LineEdit
	check(key.is_visible_in_tree(), "the key field")
	check((v.find_child("InviteKeyNote", true, false) as Label).is_visible_in_tree(), "with its hint")
	eq((v.find_child("User", true, false) as LineEdit).text, "anna", "what was typed stays")
	eq((v.find_child("Password", true, false) as LineEdit).text, "password123")
	_press(v, "Register")
	eq(l.of("register").size(), 1, "no register without a key")
	eq(v._status.text, tr("Registration on this server needs an invite key"))
	key.text = " 1b4e28ba-2fa1-4d3b-a3f5-ef19b5a7633b "
	_press(v, "Register")
	eq(l.of("register")[-1].get("key"), "1b4e28ba-2fa1-4d3b-a3f5-ef19b5a7633b")
	_press(v, "Login")
	eq(l.of("login")[-1].has("key"), false, "logging in needs no key")
	l.dispatch({"t": "error", "code": "invite_invalid", "text": "This invite key is not valid"})
	eq(v._status.text, tr("This invite key is unknown, used up or revoked"), "the player's language")
	Locale.set_language("ru")
	l.dispatch({"t": "error", "code": "bad_login", "text": "Wrong name or password"})
	eq(v._status.text, "Неверное имя или пароль", "a wrong password in Russian")
	l.dispatch({"t": "error", "code": "taken", "text": "This name is taken"})
	eq(v._status.text, "Это имя уже занято", "a taken name in Russian")
	Locale.set_language("en")
	_free(v)


func test_older_server_without_invite_keys() -> void:
	var v := _view()
	v.link.dispatch({"t": "error", "code": "bad_request", "text": "unknown variant `signup_info`"})
	eq(v._status.text, "", "the refused question is not shown")
	eq(v.link.invite_only, false)
	# invite-only turned on after the form was made: the refusal brings the field
	v.link.dispatch({"t": "error", "code": "invite_required", "text": "Registration needs an invite key"})
	check((v.find_child("InviteKey", true, false) as LineEdit).is_visible_in_tree(), "the key field")
	eq(v._status.text, tr("Registration on this server needs an invite key"))
	_free(v)


func test_player_label() -> void:
	eq(ServerView.player_label({"user": "anna", "tag": null}), "anna")
	eq(ServerView.player_label({"user": "Moon7", "tag": "Moon7"}), "Moon7", "another player: his tag (the server sends it as his name too)")
	eq(ServerView.player_label({"user": "anna", "tag": "Moon7"}), "Moon7", "the own one: the tag others see")
	eq(ServerView.account_label({"user": "anna", "tag": "Moon7"}), "anna  ·  " + tr("Your tag: %s") % "Moon7", "the account: the login and the tag")
	eq(ServerView.account_label({"user": "anna", "tag": null}), "anna")


func test_arena_run_from_login_and_after_games() -> void:
	var v := _view()
	var me := ME.duplicate(true)
	me.arena = {"heroes": ["HERO_01", "HERO_02", "HERO_03"], "hero": "HERO_01", "cards": [], "offer": [], "done": false, "wins": 2.0, "losses": 1.0}
	v.link.dispatch({"t": "auth", "ok": true, "token": "x", "me": me})
	eq(v.arena.get("hero"), "HERO_01")
	v.link.dispatch({"t": "game_over", "game": "g", "result": "win", "reason": "over", "arena": {"wins": 3.0, "losses": 1.0, "over": false}})
	eq(int(v.arena.wins), 3)
	eq(v.arena.get("hero"), "HERO_01")
	v.link.dispatch({"t": "game_over", "game": "g2", "result": "loss", "reason": "over", "arena": {"wins": 3.0, "losses": 3.0, "over": true}})
	eq(v.arena.get("status"), "over")
	v.link.dispatch({"t": "me", "me": ME})  # the run is gone on the server
	eq(v.arena.get("status"), "over", "the last result stays")
	eq(int(v.arena.losses), 3)
	_free(v)


func test_rank_text_legend() -> void:
	var v := _view()
	check(v.rank_text({"rank": 0.0, "stars": 0.0, "legend": 42.0}).ends_with(" 42"), v.rank_text({"rank": 0.0, "legend": 42.0}))
	eq(v.rank_text({"rank": 0.0, "stars": 0.0, "legend": null}), tr("Legend"))
	check(v.rank_text({"rank": 18.0, "stars": 2.0, "legend": null}).contains("18"), "rank 18")
	eq([ServerView.stars_needed(25), ServerView.stars_needed(16), ServerView.stars_needed(11), ServerView.stars_needed(3)], [2, 3, 4, 5])
	_free(v)


## The owner's local media may carry the real rank emblems (ui/rank_<n>.webp, 0 = Legend): every emblem (the badge,
## the Scoreboard, the result screen, the match's plate) draws that picture; without one, the drawn emblem.
func test_a_rank_emblem_is_the_packs_picture_when_it_has_one() -> void:
	var base := Packs.active().whole()
	eq(ServerView.RankEmblem.picture(30), "", "no picture: the drawn emblem")
	var at := "user://test_rank_ext.cardpack"
	var w := ZIPPacker.new()
	w.open(at)
	var files := {"manifest.json": JSON.stringify({"format": 1, "kind": "media", "id": "test.ranks", "version": "1.0.0",
			"extends": base.id()}), "ui/rank_30.webp": "x"}
	for f in files:
		w.start_file(f)
		w.write_file(str(files[f]).to_utf8_buffer())
		w.close_file()
	w.close()
	var e := Pack.open(at, "imported")
	base.extensions = base.extensions + [e]
	eq(ServerView.RankEmblem.picture(30), "ui/rank_30.webp", "rank 30's own picture")
	eq(ServerView.RankEmblem.picture(29), "", "(only what the pack has)")
	base.extensions = base.extensions.filter(func(x): return x != e)
	e.close()
	DirAccess.remove_absolute(at)


## MatchView.bind_online moves the game's session under itself: it must still get the game's
## messages; a freed session's are dropped.
func test_session_gets_messages_after_reparent() -> void:
	var l := FakeLink.new()
	l.me = {"user": "anna"}
	var s := l.session({"t": "match", "game": "g1", "mode": "casual", "opponent": {"user": "bob", "tag": "Bob1"}, "you": 0}, null)
	l.add_child(s)
	root().add_child(l)
	var other := Node.new()
	root().add_child(other)
	s.reparent(other)
	var got := []
	s.started.connect(func(m): got.append(m))
	FakeLink.engine_game("e1")
	l.dispatch(FakeLink.state("g1", "e1", 0))
	eq(got.size(), 1, "the first state reaches the session: the game starts")
	eq([s.you, s.remote_name, s.mode], [0, "bob", "casual"], "seat, opponent and mode from the match")
	l.dispatch(FakeLink.state("g2", "e1", 0))
	eq(got.size(), 1, "another game's state is not this one's")
	other.free()
	l.dispatch(FakeLink.state("g1", "e1", 0))  # a freed session: dropped
	Rules.request({"op": "drop", "game": "e1"})
	l.free()


## The draft (0.78): an offered card shows the match's tips on hover; the picked one flies into its row of the deck
## list, which shows when it lands; another game version's run (an Arena run per version) is not this screen's.
func test_arena_draft_tips_and_the_pick_flying_into_the_deck() -> void:
	var v := _view(true)
	_press(v, "TabArena")
	var draft := RUN.duplicate(true)
	draft.hero = "HERO_08"
	draft.offer = ["VAN_CS2_231", "VAN_CS2_189", "VAN_CS2_172"]
	v.link.dispatch({"t": "arena", "state": draft})
	var offer := v.find_child("Offer1", true, false) as CardView
	offer.hovered.emit(offer, true)
	check(v._tips != null and v._tips.get_child_count() > 0, "Elven Archer's Battlecry explained beside it")
	offer.hovered.emit(offer, false)
	check(v._tips == null, "gone with the pointer")
	var other := draft.duplicate(true)
	other.hero = "HERO_01"
	other.pack = "another version"
	v.link.dispatch({"t": "arena", "state": other})
	eq(v.arena.get("hero"), "HERO_08", "another version's run is not shown here")
	Anim.instant = false
	offer.clicked.emit(offer)
	draft.cards = ["VAN_CS2_189"]
	draft.offer = ["VAN_CS2_231", "VAN_CS2_172", "VAN_CS2_182"]
	v.link.dispatch({"t": "arena", "state": draft})
	var ghost := v.find_child("PickedCard", false, false)
	var row := v.find_child("Entry_VAN_CS2_189", true, false) as Control
	check(ghost != null and row != null, "the picked card flies to its row")
	eq(row.modulate.a, 0.0, "the row shows when the card lands")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and (is_instance_valid(ghost) or row.modulate != Color.WHITE):
		await (Engine.get_main_loop() as SceneTree).process_frame
	Anim.instant = true
	check(not is_instance_valid(ghost), "landed")
	eq(row.modulate, Color.WHITE, "the row is there")
	_free(v)


## The server's run has no "status": a run with heroes is active (heroes, then the draft, then the games).
func test_arena_tab_shows_the_run() -> void:
	var v := _view(true)
	_press(v, "TabArena")
	eq(v.link.saved().get("tab"), "Arena", "the tab is remembered")
	check(v.find_child("Ticket", true, false) != null, "no run: the ticket")
	_press(v, "ArenaStart")
	eq((v.link as FakeLink).of("arena_start").size(), 1, "Enter the Arena")
	v.link.dispatch({"t": "arena", "state": RUN})
	check(v.find_child("ArenaStart", true, false) == null, "no start button during a run")
	_press(v, "Hero_1")
	eq((v.link as FakeLink).of("arena_hero"), [{"t": "arena_hero", "i": 1}], "a hero")
	var draft := RUN.duplicate(true)
	draft.hero = "HERO_08"
	draft.offer = ["VAN_CS2_231", "VAN_CS2_189", "VAN_CS2_172"]
	draft.cards = ["VAN_CS2_231"]
	v.link.dispatch({"t": "arena", "state": draft})
	var offer := v.find_child("Offer2", true, false) as CardView
	check(offer != null, "three cards to choose from")
	offer.clicked.emit(offer)
	eq((v.link as FakeLink).of("arena_pick"), [{"t": "arena_pick", "i": 2}], "a pick")
	eq((v.find_child("ArenaDeck", true, false) as VBoxContainer).get_child_count(), 1, "the deck list")
	check((v.find_child("ArenaDeck", true, false) as VBoxContainer).get_child(0).preview, "its rows show the card on hover")
	draft.done = true
	draft.offer = []
	draft.wins = 4.0
	draft.losses = 1.0
	v.link.dispatch({"t": "arena", "state": draft})
	var rec := v.find_child("Record", true, false)
	eq([rec.wins, rec.losses], [4, 1], "the record of the run")
	_press(v, "ArenaQueue")
	eq(v.queued, "arena", "searching")
	check(v.link.game_deck.arena and v.link.game_deck.hero == "HERO_08", "the Arena deck goes to the game")
	check(v.find_child("QueueTime", true, false) != null, "the search time")
	for n in ["TabPlay", "TabArena", "Logout", "Back", "GamesButton", "ArenaRetire"]:
		var b := v.find_child(n, true, false) as BaseButton
		check(b == null or b.disabled, "%s waits while searching" % n)
	check(not (v.find_child("Unqueue", true, false) as BaseButton).disabled, "Cancel works")
	_press(v, "Unqueue")
	eq(v.queued, "", "cancelled")
	check(not (v.find_child("Logout", true, false) as BaseButton).disabled, "everything works again")
	_press(v, "ArenaRetire")
	eq((v.link as FakeLink).of("arena_retire").size(), 0, "the first press only asks")
	_press(v, "ArenaRetire")
	eq((v.link as FakeLink).of("arena_retire").size(), 1, "the second retires")
	v.link.dispatch({"t": "arena", "state": null})
	check(v.find_child("ArenaStart", true, false) != null, "the ticket again without a run")
	_free(v)


## Play: the deck boxes, casual or ranked, one click to search; the deck and the mode are remembered.
func test_play_remembers_the_deck_and_the_mode() -> void:
	var v := _view(true)
	eq(v.tab, "Play")
	var grid := v.find_child("Decks", true, false)
	check(grid.get_child_count() >= 9, "a box per finished deck")
	var box: ServerView.DeckBox = grid.get_child(2)
	box.pressed.emit()
	eq(v.deck.name, box.deck.name, "the chosen deck")
	_press(v, "Mode_ranked")
	check(v.find_child("RankInfo", true, false) != null, "ranked shows the medal and the stars")
	var again := _view(true)
	eq([again.deck.name, again.deck.hero, again.mode], [box.deck.name, box.deck.hero, "ranked"], "remembered for the next time")
	_free(again)
	_press(v, "Queue_ranked")
	var q: Array = (v.link as FakeLink).of("queue")
	eq(q.size(), 1, "one click searches")
	eq([q[0].mode, q[0].deck.hero], ["ranked", box.deck.hero], "with the mode and the deck")
	check(not q[0].has("format"), "a game with one format: none sent")
	check(v.find_child("Version", true, false) == null and v.find_child("Format_standard", true, false) == null,
		"no version or mode to choose in a one-version game")
	eq(v.link.game_deck, v.deck, "the game will use that deck")
	(v.find_child("QueueTime", true, false) as Label).text = ""
	v._process(1.5)
	check((v.find_child("QueueTime", true, false) as Label).text.ends_with("0:01"), "the search time runs")
	v.link.dispatch({"t": "match", "game": "g", "mode": "ranked", "opponent": {"user": "bob", "tag": null}, "you": 0.0})
	eq(v.queued, "", "a match ends the search")
	_free(v)


func test_queue_format() -> void:
	eq(ServerView.queue_format([], "wild"), "", "one format: none sent")
	eq(ServerView.queue_format(["standard", "wild"], ""), "standard", "Standard first")
	eq(ServerView.queue_format(["standard", "wild"], "wild"), "wild", "the chosen one")
	eq(ServerView.queue_format(["standard", "wild"], "odd"), "standard", "an unknown one: Standard")


## A pack with versions (Hearthstone 2014–2019): its versions on the server; a version entered, its mode chosen on Play.
func test_play_chooses_the_mode_of_the_version() -> void:
	var l := Packs.all().filter(func(x: Pack): return x.id() == "hs-eras")  # Classic, built in
	check(not l.is_empty(), "Classic is built in")
	if l.is_empty():
		return
	var p: Pack = l[0]
	var two := ""
	for x in p.versions():
		if x.get("formats", []).size() > 1:
			two = str(x.id)
	Packs.set_active(p)
	Packs.set_version(p, two)
	var view := Packs.active()
	var entry := {"id": p.id(), "rules_hash": p.rules_hash(), "content_hash": "x", "versions": [{"id": two, "rules_hash": view.rules_hash()}]}
	eq(ServerLink.entry_rules(entry), [p.rules_hash(), view.rules_hash()], "a server entry plays its own rules and its versions'")
	var v := _view(true)
	v.link.dispatch({"t": "packs", "server": [entry], "mine": []})
	eq(v.link.server_pack_for(view, false), entry, "a version of a server pack is played here")
	check(v.find_child("Version", true, false) == null, "no version to choose: it is chosen before entering the game")
	_press(v, "Format_wild")
	eq(v.game_format, "wild", "Wild chosen")
	eq(v.link.saved().get("format"), "wild", "and remembered")
	var me: Array = v.link.of("me")
	check(not me.is_empty() and me[-1].get("format") == "wild" and me[-1].get("pack") == view.rules_hash(), "the rank in that version and mode: " + str(me))
	check(v._choice_text().ends_with(tr("Wild")), "the search line names the version and the mode")
	_free(v)
	Packs.set_active(Packs.all()[0])
	Settings.data.pack_versions.erase(p.id())


## The session: saved on login under its server, sent again by itself, forgotten on logout or refusal.
func test_session_is_saved_resumed_and_forgotten() -> void:
	var l := FakeLink.new()
	l.url = "ws://one"
	l.dispatch({"t": "auth", "ok": true, "token": "tok1", "me": ME})
	eq(ServerLink.saved_for("ws://one").get("token"), "tok1", "saved under the server")
	eq(ServerLink.saved_all().servers.keys(), ["ws://one"], "keyed by the address")
	eq(l.of("chats").size(), 1, "asks for the chats once")
	l.dispatch({"t": "error", "code": "bad_request", "text": "unknown variant `chats`"})
	eq([l.has_chats, l.of("packs").size()], [false, 0], "an older server: no chats (nor packs)")
	l.log_out()
	eq(l.of("logout").size(), 1, "logout sent")
	eq(ServerLink.saved_for("ws://one").get("token"), null, "logout forgets the session")
	ServerLink.remember_for("ws://one", {"token": "tok2"})
	var r := FakeLink.new()
	r.open_and_resume("ws://two")
	eq(r.resuming, false, "another server: no resume")
	r.open_and_resume("ws://one")
	eq(r.resuming, true, "the saved server: resume")
	r.opened.emit()
	eq(r.of("resume"), [{"t": "resume", "token": "tok2"}], "the token goes on opening")
	r.dispatch({"t": "chats", "list": []})
	r.dispatch({"t": "error", "code": "bad_token", "text": "The session expired: log in again"})
	eq([r.resuming, ServerLink.saved_for("ws://one").get("token")], [false, null], "a refused session is forgotten")
	l.free()
	r.free()


## A view opened while the saved session is being resumed waits, then shows the lobby.
func test_view_waits_for_the_resume() -> void:
	ServerLink.remember_for("ws://test", {"token": "tok"})
	var v := ServerView.new()
	var l := FakeLink.new()
	l.url = "ws://test"
	l.up = false
	v.link = l
	root().add_child(v)
	eq([v.stage, l.resuming], ["connecting", true], "connecting with the saved session")
	l.up = true
	l.opened.emit()
	eq(l.of("resume").size(), 1, "resume sent")
	l.dispatch({"t": "auth", "ok": true, "token": "tok", "me": ME})
	eq(v.stage, "lobby", "logged in again without the password")
	_press(v, "Logout")
	eq(v.stage, "login", "logout shows the login")
	eq(l.saved().get("token"), null, "and forgets the session")
	_free(v)
