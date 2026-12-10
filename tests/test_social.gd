extends TestCase
## The friends overlay over every screen (ui/social.gd), owned by main with the
## server connection: shown only when logged in, unread badges, chats, invites.

const ME := {"user": "anna", "tag": "Moon7", "arena": null, "season": "2026-10",
	"rank": {"rank": 20.0, "stars": 1.0, "streak": 0.0, "legend": null}}
const FRIENDS := {"t": "friends", "list": [{"user": "bob", "tag": "Bob1", "online": true, "status": "online"},
		{"user": "cid", "tag": null, "online": false, "status": "offline"}],
	"requests_in": [{"user": "dan", "tag": "Dan9"}], "requests_out": [], "blocked": []}


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## main with a fake connection, in the server mode (logged in unless told otherwise).
func _main(logged_in := true) -> Node:
	if Settings.data.servers.is_empty():  # one server (none by default)
		Settings.data.servers = [{"url": "ws://localhost:7377", "name": "localhost"}]
	Settings.save()  # main reads the settings
	var m: Node = load("res://ui/main.tscn").instantiate()
	m.server_link = FakeLink.new()
	root().add_child(m)
	m.show_connections()
	if logged_in:
		_login(m)
	return m


func _login(m: Node) -> void:
	m.server_link.dispatch({"t": "auth", "ok": true, "token": "t", "me": ME})
	m.server_link.dispatch(FRIENDS)
	m.social._process(0.0)


func _sent(m: Node, t: String) -> Array:
	return (m.server_link as FakeLink).of(t)


func test_shown_only_when_logged_in_and_on_every_screen() -> void:
	var m := _main(false)
	var s: Social = m.social
	s._process(0.0)
	eq(s.visible, false, "hidden before login")
	_login(m)
	eq(s.visible, true, "shown after login")
	eq(s.button.text, "1", "one friend online")
	eq(s.button.position, Vector2(12, 672), "bottom left")
	var report: Button = m.find_child("ReportButton", true, false)
	m.show_server_home()
	m.enter_game(Packs.active())
	for show in [m.show_collection, m.show_settings, m.show_training_setup, m.show_server, m.show_game_menu, m.show_server_home]:
		show.call()
		s._process(0.0)
		check(m.social == s and s.visible, "still there on " + str(m.screen.get_class()))
		eq([s.button.position, report.position], [Vector2(12, 672), Vector2(88, 672)], "the same place, Report right of Friends")
	var v: MatchView = m.start_match({"decks": [{"hero": "HERO_08", "cards": Decks.basic("MAGE")}, {"hero": "HERO_01", "cards": Decks.basic("WARRIOR")}], "seed": 1}, [false, true])
	eq([s.in_match, s.button.position, report.position], [true, Vector2(12, 672), Vector2(88, 672)], "in a game too")
	var name_r := Rect2(v._names[0].position, v._names[0].size)
	var pic: Control = v._avatars[0]
	var left := pic.position.x if pic.visible else name_r.position.x  # (the picture left of the name, when there is one)
	check(name_r.end.y <= 672.0 and left == 12.0, "the player's name over them: %s" % name_r)
	check(not pic.visible or Rect2(pic.position, pic.size).end.y <= 672.0, "and the picture: %s" % Rect2(pic.position, pic.size))
	check(not v._ranks[0].visible or v._ranks[0].position.y + 28.0 <= name_r.position.y + 1.0, "the rank over the name")
	m.show_server()
	eq(s.in_match, false, "back to the corner")
	m.show_menu()
	s._process(0.0)
	eq(s.visible, false, "no friends outside the server mode")
	m.show_library()
	s._process(0.0)
	eq(s.visible, false, "nor without a server")
	m.show_connections()
	_login(m)
	m.server_link.dispatch({"t": "logged_out"})
	m.server_link.token = ""
	s._process(0.0)
	eq([s.visible, s.friends.list.size()], [false, 0], "logout hides and clears it")
	m.free()


func test_panel_lists_friends_requests_and_adds_by_tag() -> void:
	var m := _main()
	var s: Social = m.social
	s.button.pressed.emit()
	eq(s.panel_open, true, "the button opens the panel")
	eq(_sent(m, "friends").size(), 2, "fresh presence on opening")
	var list := s.find_child("FriendList", true, false)
	check(list.find_child("Friend_bob", false, false) != null and list.find_child("Friend_cid", false, false) != null, "friends listed")
	var rows := list.get_children().filter(func(c): return c is Social.FriendRow and c.kind == "friend")
	eq(rows.map(func(r): return r.user), ["bob", "cid"], "online first")
	(list.find_child("Friend_dan", false, false).find_child("Accept", true, false) as Button).pressed.emit()
	eq(_sent(m, "friend_accept"), [{"t": "friend_accept", "user": "dan"}], "accept a request")
	var tag := s.find_child("FriendTag", true, false) as LineEdit
	tag.text = "eve#Star5"
	tag.text_submitted.emit(tag.text)
	eq(_sent(m, "friend_add"), [{"t": "friend_add", "tag": "Star5"}], "Enter adds by tag")
	check((list.find_child("Friend_cid", false, false).find_child("Invite", true, false) as Button).disabled, "no invite to an offline friend")
	s._catcher.gui_input.emit(_click())
	eq(s.panel_open, false, "a click beside closes it")
	m.free()


## A saved tag shows at once: the server's `me` reaches the panel and the server's home (not only the lobby).
func test_a_saved_tag_shows_in_the_panel() -> void:
	var m := _main()
	var s: Social = m.social
	m.server_link.dispatch({"t": "auth", "ok": true, "token": "t", "me": {"user": "anna", "tag": null}})
	m.show_server_home()
	s.button.pressed.emit()
	check(s.find_child("TagEdit", true, false) != null, "no tag yet: the field")
	m.server_link.dispatch({"t": "me", "me": {"user": "anna", "tag": "Moon7"}})
	eq(m.server_link.me.get("tag"), "Moon7", "the connection keeps the new profile")
	eq(s.find_child("Me", true, false).text, "anna", "the panel shows the login")
	check(s.find_child("TagEdit", true, false) == null, "and does not ask again")
	check(s._list.get_children().any(func(c): return c is HBoxContainer and c.get_child(0) is Label and c.get_child(0).text.contains("Moon7")),
		"and the tag others see")
	eq(m.screen.find_child("PlayerName", true, false).text, "anna  ·  " + tr("Your tag: %s") % "Moon7", "the server's home: the login and the tag")
	m.free()


## Toasts: a long one wraps (nothing cut), the × closes it, and they show without a login too.
func test_toasts_wrap_close_and_show_offline() -> void:
	var m := _main(false)
	var s: Social = m.social
	s._process(0.0)
	s.toast("The server has no replay of this game — Could not load the game file of The Witchwood 2018: it is not on this device")
	s._process(0.0)
	eq([s._toast.visible, s.visible], [true, true], "shown without a login")
	check(s._toast.size.y > 60.0, "a long one is taller: %s" % s._toast.size)
	eq(s._toast.position.y + s._toast.size.y, 612.0, "standing over the friends and report buttons")
	(s._toast.find_child("CloseToast", false, false) as Button).pressed.emit()
	eq(s._toast.visible, false, "× closes it")
	m.free()


func _click() -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


func test_presence_pushes_and_older_statuses() -> void:
	var m := _main()
	var s: Social = m.social
	m.server_link.dispatch({"t": "presence", "user": "cid", "online": true, "status": "searching"})
	eq([s.status.cid, s.online_count(), s.button.text], ["searching", 2, "2"], "a push updates the presence")
	m.server_link.dispatch({"t": "presence", "user": "bob", "online": true, "status": "in_game"})
	eq(s.status_text("bob"), tr("In a game"))
	eq([Social.presence("game"), Social.presence("queue"), Social.presence(null, true), Social.presence(null, false)],
		["in_game", "searching", "online", "offline"], "an older server's words")
	m.free()


## A friend is online now or was last online then (the server's `last_seen`; a friend leaving now: just now); coming
## online or going offline is no pop-up; a message to an offline friend goes as to an online one.
func test_last_online_no_presence_pop_ups_and_messages_to_offline_friends() -> void:
	var m := _main()
	var s: Social = m.social
	var now := int(Time.get_unix_time_from_system())
	m.server_link.dispatch({"t": "friends", "list": [{"user": "bob", "tag": "Bob1", "online": true, "status": "online"},
		{"user": "cid", "tag": "Cid", "online": false, "status": "offline", "last_seen": now - 600},
		{"user": "dan", "tag": "Dan", "online": false, "status": "offline"}], "requests_in": [], "requests_out": [], "blocked": []})
	eq(s.status_text("bob"), tr("Online"), "online now")
	eq(s.status_text("cid"), tr("Last online %s") % (tr("%d min ago") % 10), "when not: when they last were")
	eq(s.status_text("dan"), tr("Offline"), "an older server says nothing more")
	s._toast.visible = false  # (the login's friend request)
	m.server_link.dispatch({"t": "presence", "user": "bob", "online": false, "status": "offline", "last_seen": now})
	eq(s.status_text("bob"), tr("Last online %s") % tr("just now"), "gone offline")
	m.server_link.dispatch({"t": "presence", "user": "cid", "online": true, "status": "online"})
	m.server_link.dispatch({"t": "presence", "user": "dan", "online": false, "status": "offline"})
	eq(s.status_text("dan"), tr("Last online %s") % tr("just now"), "an older server's push: now")
	eq(s._toast.visible, false, "no pop-up when friends come and go")
	check(s.open_chats.is_empty(), "nor a chat")
	var w := s.open_chat("bob", true)
	eq(w.input.placeholder_text, tr("Offline: they will read it when they log in"), "the chat says where the message goes")
	w.input.text_submitted.emit("see you")
	eq(_sent(m, "msg"), [{"t": "msg", "to": "bob", "text": "see you"}], "sent to the offline friend")
	m.server_link.dispatch({"t": "presence", "user": "bob", "online": true, "status": "online"})
	eq(w.input.placeholder_text, tr("Write a message, Enter sends"), "online again")
	eq([Social.ago(now - 30, now), Social.ago(now - 7200, now), Social.ago(now - 3 * 86400, now)],
		[tr("just now"), tr("%d h ago") % 2, tr("%d d ago") % 3], "how long ago")
	eq(Social.ago(now - 90 * 86400, now), Time.get_date_string_from_unix_time(now - 90 * 86400), "a date after a month")
	m.free()


## A message outside a game opens the chat by itself; in a game it is a badge and a toast.
func test_unread_badge_and_chats() -> void:
	var m := _main()
	var s: Social = m.social
	m.server_link.dispatch({"t": "chats", "list": [{"with": "bob", "tag": "Bob1", "online": true, "status": "online",
		"last": {"from": "bob", "text": "hi", "at": 1.0}, "unread": 2.0}]})
	eq([m.server_link.has_chats, s.unread_total(), s.button.unread], [true, 2, 3], "unread from the server (and a request)")
	m.server_link.dispatch({"t": "msg", "from": "cid", "text": "hello", "at": 2.0})
	var w: Social.ChatWindow = s.find_child("Chat_cid", true, false)
	check(w != null, "the chat opened by itself")
	eq(_sent(m, "history"), [{"t": "history", "with": "cid"}], "its history asked")
	eq(s.unread.get("cid"), 1, "unread until looked at")
	m.start_match({"decks": [{"hero": "HERO_08", "cards": Decks.basic("MAGE")}, {"hero": "HERO_01", "cards": Decks.basic("WARRIOR")}], "seed": 1}, [false, true])
	check(s.minimized.has("cid"), "open chats fold when a game starts")
	m.server_link.dispatch({"t": "msg", "from": "bob", "text": "gg 👍🏽🔥", "at": 3.0})
	check(s.find_child("Chat_bob", true, false) == null, "no window pops up in a game")
	eq(s.button.unread, 5, "the badge counts")
	check(s._toast.visible and s._toast.text.contains("bob: gg 👍🏽🔥"), "a toast: " + s._toast.text)
	s._toast.pressed.emit()
	w = s.find_child("Chat_bob", true, false)
	check(w != null, "the toast opens the chat")
	eq(s.unread.get("bob", 0), 0, "and reads it")
	eq(_sent(m, "read"), [{"t": "read", "with": "bob"}], "read sent (the server knows chats)")
	w.input.text_submitted.emit("see you 👨‍👩‍👧 🇷🇺 ❤️")
	eq(_sent(m, "msg"), [{"t": "msg", "to": "bob", "text": "see you 👨‍👩‍👧 🇷🇺 ❤️"}], "Enter sends (emoji as they are)")
	eq(s.chats.bob.back().text, "see you 👨‍👩‍👧 🇷🇺 ❤️", "shown at once")
	check(w.find_child("ChatLines", true, false).get_child(1).find_children("*", "Label", true, false)[0].text == "see you 👨‍👩‍👧 🇷🇺 ❤️", "the bubble keeps the emoji")
	eq(s.chats.bob.back().from, "Moon7", "by the own tag, as the server's history names it (the login is private)")
	eq(w.find_child("ChatLines", true, false).get_child_count(), 2, "both lines in the window")
	s.minimize_chat("bob")
	eq(w.size.y, 40.0, "minimized to its header")
	s.close_chat("bob")
	eq(s.open_chats, ["cid"] as Array[String], "closed")
	m.free()


## The server's lobby has the quick way to the Collection, and the Collection's Back comes back to the lobby.
func test_the_lobby_opens_the_collection_and_comes_back() -> void:
	var m := _main()
	m.enter_game(Packs.active())
	m.show_server()
	(m.screen.find_child("Collection", true, false) as Button).pressed.emit()
	check(m.screen is DeckListView, "the Collection")
	(m.screen as DeckListView).back.emit()
	check(m.screen is ServerView and (m.screen as ServerView).stage == "lobby", "back in the lobby")
	m.free()


## An invite can be accepted from any screen; the game starts in main with the deck sent.
func test_invite_from_anywhere_starts_the_game() -> void:
	var m := _main()
	var s: Social = m.social
	m.show_collection()
	m.server_link.dispatch({"t": "invite", "from": "bob"})
	var dlg := s.find_child("InviteDialog", true, false)
	check(dlg != null, "the invite over the collection")
	(dlg.find_child("InviteAccept", true, false) as Button).pressed.emit()
	var acc := _sent(m, "invite_accept")
	eq([acc.size(), acc[0].from], [1, "bob"], "accepted")
	eq(m.server_link.game_deck.hero, acc[0].deck.hero, "the game uses the deck sent")
	m.server_link.dispatch({"t": "match", "game": "g7", "mode": "friendly", "opponent": {"user": "bob", "tag": "Bob1"}, "you": 1.0})
	check(not m.screen is MatchView, "the table waits for the server's first state")
	FakeLink.engine_game("e7")
	m.server_link.dispatch(FakeLink.state("g7", "e7", 1))
	var v := m.screen as MatchView
	check(v != null and v.lobby, "the server's game on the table, back to the lobby after it")
	eq([v.controller.viewer(), v.controller.is_server(), v.player_names[0]], [1, true, "bob"], "seat 1 against bob, the server decides")
	eq(v.controller.game.players[0].hand.map(func(e): return e.card_id).filter(func(c): return c != ""), [], "the opponent's hand stays hidden")
	eq(v.controller.game.start_decks[1], m.server_link.game_deck.cards, "the own deck for the tracker")
	v.controller.submit({"type": "mulligan", "player": 1, "replace": []})
	eq(_sent(m, "act"), [{"t": "act", "game": "g7", "action": {"type": "mulligan", "player": 1, "replace": []}}], "a move goes to the server")
	m.server_link.dispatch({"t": "match", "game": "g8", "rejoin": true, "mode": "casual", "you": 0.0, "opponent": {"user": "cid", "tag": null}})
	m.server_link.dispatch(FakeLink.state("g8", "e7", 0))
	check(m.screen != v and m.screen is MatchView and m.screen.controller.viewer() == 0, "a rejoined game opens its table")
	Rules.request({"op": "drop", "game": "e7"})
	m.free()


## A saved session connects and logs in again when the server mode opens, without asking.
func test_main_resumes_a_saved_session() -> void:
	Settings.data.servers = [{"url": "ws://saved:7377", "name": "saved"}]
	Settings.save()  # main reads the settings
	ServerLink.remember_for("ws://saved:7377", {"token": "saved"})
	var m := _main(false)
	var l: FakeLink = m.server_link
	eq([l.url, l.resuming], ["ws://saved:7377", true], "the saved server, resuming")
	l.opened.emit()
	eq(l.of("resume"), [{"t": "resume", "token": "saved"}], "the token sent")
	l.dispatch({"t": "auth", "ok": true, "token": "saved", "me": ME})
	m.social._process(0.0)
	eq(m.social.visible, true, "logged in: the overlay is there")
	eq(l.of("friends").size(), 1, "the friends asked")
	m.free()


## A refused saved session is forgotten without a word.
func test_refused_session_is_silent() -> void:
	Settings.data.servers = [{"url": "ws://saved:7377", "name": "saved"}]
	Settings.save()  # main reads the settings
	ServerLink.remember_for("ws://saved:7377", {"token": "old"})
	var m := _main(false)
	m.server_link.opened.emit()
	m.server_link.dispatch({"t": "error", "code": "bad_token", "text": "The session expired: log in again"})
	eq([m.social._toast.visible, m.server_link.saved().get("token")], [false, null], "no toast, token gone")
	m.server_link.dispatch({"t": "error", "code": "not_found", "text": "No such player"})
	eq(m.social._toast.visible, true, "other errors show off the lobby")
	m.free()


## D12: an invite to a game in another pack: one the player has is switched to on Accept; one
## the player lacks is downloaded first (the button says so), then the deck and the answer.
## Neonfall's wide font and a long name: the title still fits one line (a second one ran into the game line).
func test_invite_title_fits_one_line() -> void:
	var m := _main()
	var classic := Packs.active()
	for p in Packs.all():
		if p.builtin() and p.id() != Packs.CLASSIC:
			Packs.set_active(p)
	m.server_link.dispatch({"t": "invite", "from": "Abcdefghijklmnopqrst"})
	var title := m.social.find_child("InviteTitle", true, false) as Label
	var fs := title.get_theme_font_size("font_size")
	check(title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= 480, "fits one line")
	Packs.set_active(classic)
	m.free()


## §3: the invite's deck window has the way to the Collection; the invite steps aside while the Collection is open
## and comes back with the screen the player was on.
func test_invite_deck_window_opens_the_collection_and_comes_back() -> void:
	var m := _main()
	var s: Social = m.social
	m.show_server()
	m.server_link.dispatch({"t": "invite", "from": "bob"})
	s._choose_invite_deck()
	var edit := s.find_child("DeckDialog", true, false).find_child("EditDecks", true, false) as Button
	edit.pressed.emit()
	check(m.screen is DeckListView, "the Collection")
	check(s._dialog == null or s._dialog.is_queued_for_deletion(), "the invite steps aside")
	(m.screen as DeckListView).back.emit()
	check(m.screen is ServerView, "back where the player was")
	check(s._dialog != null and not s._dialog.is_queued_for_deletion() and s._dialog.find_child("InviteAccept", true, false) != null, "the invite again")
	m.free()


## §3: the tournament's deck choice has the way to the Collection, and Back comes to the same tournament.
func test_tournament_deck_choice_opens_the_collection_and_comes_back() -> void:
	var m := _main()
	var t: TournamentsView = m.show_tournaments(7)
	t.link.dispatch({"t": "tournament", "tournament": {"id": 7, "name": "Cup", "status": "open", "pack": t.game_hash(),
		"format": "elimination", "series": "conquest", "best_of": 1, "mode": "standard", "start_at": TournamentsView.now_ms() + 3600000,
		"entrants": [], "matches": [], "max_players": 8, "min_players": 2, "creator": "x", "can": {"join": true}}})
	t.pick_decks(false)
	var edit := t.find_child("DeckPicker", true, false).find_child("EditDecks", true, false) as Button
	check(edit != null and edit.get_node_or_null("Icon") is IconView, "the Collection's icon button")
	edit.pressed.emit()
	check(m.screen is DeckListView, "the Collection")
	(m.screen as DeckListView).back.emit()
	check(m.screen is TournamentsView and (m.screen as TournamentsView).page_id == 7, "back to the same tournament")
	m.free()


func test_invite_in_another_game() -> void:
	var m := _main()
	var s: Social = m.social
	var classic := Packs.active()
	var neon: Pack = null
	for p in Packs.all():
		if p.builtin() and p.id() != Packs.CLASSIC:
			neon = p
	var entry := {"id": neon.id(), "name": {"en": "Neonfall"}, "version": "1", "rules_hash": neon.rules_hash(),
		"content_hash": Packs.content_hash(neon), "size": 1000, "url": "/packs/x.cardpack"}
	m.server_link.dispatch({"t": "invite", "from": "bob", "pack": entry})
	var dlg := s.find_child("InviteDialog", true, false)
	check((dlg.find_child("InviteGame", true, false) as Label).text.contains("Neonfall"), "the game is named")

	eq((dlg.find_child("InviteAccept", true, false) as Button).text, tr("Accept"), "the player has it")
	(dlg.find_child("InviteAccept", true, false) as Button).pressed.emit()
	eq(Packs.active(), neon, "accepting switches to the invite's game")
	var acc := _sent(m, "invite_accept")
	if acc.is_empty():  # no deck of this game yet: chosen first
		check(s.find_child("InviteChooseDeck", true, false) != null, "the deck is asked for")
	else:
		eq(acc[0].pack, neon.rules_hash(), "the answer names the game")
	Packs.set_active(classic)
	# A game the player does not have: Download and play, then the server's file.
	var other := entry.duplicate()
	other.rules_hash = "f".repeat(64)
	other.content_hash = "e".repeat(64)
	m.server_link.dispatch({"t": "invite", "from": "cid", "pack": other})
	dlg = s._dialog  # the one before is freed at the end of the frame
	eq((dlg.find_child("InviteAccept", true, false) as Button).text, tr("Download and play"), "consent to the download")
	(dlg.find_child("InviteAccept", true, false) as Button).pressed.emit()
	var get: Array = (m.server_link as FakeLink).http
	eq(get.back().path, "/packs/%s.cardpack" % other.content_hash, "downloaded from the server")
	eq(_sent(m, "invite_accept").size(), acc.size(), "not accepted before the game is here")
	get.back().done.call(404, PackedByteArray())
	check(s._dialog != null and s._dialog != dlg, "a failed download asks again")
	(s._dialog.find_child("InviteDecline", true, false) as Button).pressed.emit()
	eq(_sent(m, "invite_decline").back().from, "cid", "declined")
	eq(Packs.active(), classic, "the game stays")
	m.free()


## 0.79 (item 8): friendly games in the versions of a game (sub-games). The server's entry names the pack (its default
## version on top); the invite's `rules` names the version and `format` the mode the inviter chose.
func _eras_versions() -> Array:
	var l := Packs.all().filter(func(x: Pack): return x.id() == "hs-eras")
	if l.is_empty():
		return []
	var p: Pack = l[0]
	var other := ""
	var one := ""
	for x in p.versions():
		if str(x.id) != p.default_version() and x.get("formats", []).size() > 1:
			other = str(x.id)
		if one == "" and x.get("formats", []).size() < 2:
			one = str(x.id)
	# the pack, its default version, another one with Standard and Wild, one with one mode, the version played before
	return [p, p.version_view(p.default_version()), p.version_view(other), p.version_view(one), Packs.version(p)]


func _eras_entry(v: Array) -> Dictionary:
	var top: Pack = v[1]
	return {"id": top.id(), "name": {"en": "Classic"}, "version": "1", "rules_hash": top.rules_hash(), "content_hash": Packs.content_hash(v[0]),
		"size": 1000, "url": "/packs/x.cardpack", "versions": [{"id": top.version_id, "rules_hash": top.rules_hash()},
		{"id": v[2].version_id, "rules_hash": v[2].rules_hash(), "formats": ["standard", "wild"]}]}


## Decks on this device for a version: a Wild-only one (the first, remembered) and a Standard one.
func _version_decks(view: Pack) -> void:
	Packs.set_active(view)
	var std_ids := CardDb.collectible("standard")
	var old := ""  # a neutral card out of Standard
	for id in CardDb.collectible("wild"):
		if old == "" and not std_ids.has(id) and CardDb.card(id).cardClass == "NEUTRAL" and CardDb.card(id).get("rarity", "") != "LEGENDARY":
			old = id
	var cards := Decks.basic("MAGE", "standard").slice(0, 28) + [old, old]
	var wild := Deck.from_dict({"name": "Wild one", "hero": Decks.hero("MAGE"), "cards": cards})
	var std := Deck.from_dict({"name": "Standard one", "hero": Decks.hero("WARRIOR"), "cards": Decks.basic("WARRIOR", "standard")})
	check(wild.wild_only() and not std.wild_only(), "a Wild deck and a Standard one")
	DeckStore.write(DeckStore.file(DeckStore.key(view)), [wild.to_dict(), std.to_dict()])


func _drop_versions(v: Array, classic: Pack, m: Node) -> void:
	DeckStore.delete_for(v[0].id(), v[0].versions())
	if v[4] != "":
		Packs.set_active(v[0].version_view(v[4]))
	Packs.set_active(classic)
	m.free()


func test_friendly_invite_in_the_same_sub_game_just_works() -> void:
	var v := _eras_versions()
	check(not v.is_empty(), "Classic is built in")
	if v.is_empty():
		return
	var classic := Packs.active()
	var m := _main()
	var s: Social = m.social
	_version_decks(v[2])
	m.server_link.dispatch({"t": "invite", "from": "bob", "pack": _eras_entry(v), "rules": v[2].rules_hash(), "format": "wild"})
	eq(Social.invite_game(s._invite), "", "the game the player is in")
	(s._dialog.find_child("InviteAccept", true, false) as Button).pressed.emit()
	var acc := _sent(m, "invite_accept")
	eq(acc.map(func(a): return a.pack), [v[2].rules_hash()], "accepted in the version played")
	eq(Packs.active().rules_hash(), v[2].rules_hash(), "no switch")
	_drop_versions(v, classic, m)


func test_friendly_invite_from_another_sub_game_asks_to_switch() -> void:
	var v := _eras_versions()
	if v.is_empty():
		return
	var classic := Packs.active()
	var m := _main()
	var s: Social = m.social
	_version_decks(v[2])
	Packs.set_active(v[1])  # the player is in the default version, the friend in the other one
	m.server_link.dispatch({"t": "invite", "from": "bob", "pack": _eras_entry(v), "rules": v[2].rules_hash(), "format": "standard"})
	var line := s._dialog.find_child("InviteGame", true, false) as Label
	eq(line.text, tr("%s is in %s: switch to it to play?") % ["bob", Versions.label(v[0], v[2].version_id)], "the question")
	eq((s._dialog.find_child("InviteMode", true, false) as Label).text, tr("Mode: %s") % tr("Standard"), "the inviter's mode")
	(s._dialog.find_child("InviteAccept", true, false) as Button).pressed.emit()
	eq(Packs.active().rules_hash(), v[2].rules_hash(), "switched to the friend's version")
	eq(_sent(m, "invite_accept"), [], "a Standard game: the remembered Wild deck is not taken")
	var chooser := s._root.find_child("DeckDialog", true, false)
	check(chooser != null, "the deck is chosen")
	var dc := chooser.get_child(0) as DeckChooser
	eq(dc.format, "standard", "of the mode")
	dc.chosen.emit(dc.decks.filter(func(d): return d.name == "Standard one")[0])
	(s._dialog.find_child("InviteAccept", true, false) as Button).pressed.emit()
	var acc := _sent(m, "invite_accept")
	eq([acc.size(), acc[-1].pack, acc[-1].deck.hero], [1, v[2].rules_hash(), Decks.hero("WARRIOR")], "accepted with a Standard deck")
	_drop_versions(v, classic, m)


func test_the_challenger_picks_the_mode() -> void:
	var v := _eras_versions()
	if v.is_empty():
		return
	var classic := Packs.active()
	var m := _main()
	var s: Social = m.social
	m.server_link.dispatch({"t": "packs", "server": [_eras_entry(v)], "mine": []})
	_version_decks(v[2])
	s.invite("bob")
	eq(_sent(m, "invite"), [], "not yet: the mode first")
	var dlg := s._root.find_child("ModeDialog", true, false)
	check(dlg != null and dlg.find_child("Mode_standard", true, false) != null, "Standard and Wild offered")
	(dlg.find_child("Mode_wild", true, false) as Button).pressed.emit()
	var inv := _sent(m, "invite")
	eq([inv.size(), inv[-1].get("format"), inv[-1].get("pack")], [1, "wild", v[2].rules_hash()], "the mode and the version sent")
	# Standard: the remembered Wild deck does not fit: a Standard one is chosen first
	s.invite("bob")
	(s._root.find_child("ModeDialog", true, false).find_child("Mode_standard", true, false) as Button).pressed.emit()
	eq(_sent(m, "invite").size(), 1, "not with a Wild deck")
	var dc := s._root.find_child("DeckDialog", true, false).get_child(0) as DeckChooser
	eq(dc.format, "standard")
	dc.chosen.emit(dc.decks.filter(func(d): return d.name == "Standard one")[0])
	inv = _sent(m, "invite")
	eq([inv.size(), inv[-1].format, inv[-1].deck.hero], [2, "standard", Decks.hero("WARRIOR")], "sent with the Standard deck")
	# a version with one mode: sent at once, without one
	Packs.set_active(v[3])
	m.server_link.dispatch({"t": "packs", "server": [{"id": v[0].id(), "rules_hash": v[1].rules_hash(), "content_hash": "x",
		"versions": [{"id": v[3].version_id, "rules_hash": v[3].rules_hash()}]}], "mine": []})
	DeckStore.write(DeckStore.file(DeckStore.key(v[3])), [Deck.from_dict({"name": "Basic", "hero": Decks.hero("MAGE"), "cards": Decks.basic("MAGE")}).to_dict()])
	s.invite("bob")
	check(_sent(m, "invite").size() == 3 and not _sent(m, "invite")[-1].has("format"), "one mode: no question")
	_drop_versions(v, classic, m)
