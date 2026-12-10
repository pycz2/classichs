extends TestCase
## The public ladder (ui/ladder_view.gd) on `ladder` answers as the server sends them, and the tags: the
## server names everyone (the player too, in what is about him) by his tag; the login stays private.

const ME := {"user": "anna", "tag": "Moon7", "arena": null, "season": "2026-11", "rank": {}}


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _link() -> FakeLink:
	var l := FakeLink.new()
	l.url = "ws://localhost:7442"
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	l.sent.clear()
	return l


func _view(mode := "ranked") -> LadderView:
	var v := LadderView.new()
	v.link = _link()
	v.mode = mode
	root().add_child(v)
	return v


func _free(v: Control) -> void:
	var l = v.link
	v.free()
	l.free()


func _press(parent: Node, button_name: String) -> void:
	var b := parent.find_child(button_name, true, false) as BaseButton
	check(b != null and b.is_visible_in_tree() and not b.disabled, button_name + " shown and enabled")
	if b and not b.disabled:
		b.pressed.emit()


func _asked(v: LadderView) -> Dictionary:
	var a: Array = (v.link as FakeLink).of("ladder")
	return a[-1] if not a.is_empty() else {}


static func ranked_row(place: int, tag: String, rank := 5, stars := 2, legend: Variant = null) -> Dictionary:
	return {"place": float(place), "tag": tag, "rank": float(rank), "stars": float(stars), "legend": legend}


## A ranked page as the server sends it: 50 rows from offset (the player at place 57), a Top 100 Legend of two.
static func ranked(offset: int, total := 120) -> Dictionary:
	var rows := []
	for i in range(offset, mini(offset + 50, total)):
		rows.append(ranked_row(i + 1, "Moon7" if i + 1 == 57 else "P%d" % (i + 1)))
	return {"t": "ladder", "mode": "ranked", "pack": "h", "format": "standard", "season": "2026-11", "total": float(total),
		"offset": float(offset), "page": 50.0, "list": rows, "me": ranked_row(57, "Moon7"), "min_runs": 5.0,
		"top": [ranked_row(1, "Kel", 0, 0, 1.0), ranked_row(2, "Zed", 0, 0, 2.0)]}


func test_ranked_page_around_me_with_my_row_lit() -> void:
	var v := _view()
	var ask := _asked(v)
	eq([ask.get("mode"), ask.has("offset")], ["ranked", false], "the page around the player: no offset")
	check(v.find_child("Loading", true, false) != null, "loading until the answer")
	v.link.dispatch(ranked(50))
	eq(v.find_child("Rows", true, false).get_child_count(), 50, "a page of 50 rows")
	var mine := v.find_child("Row_Moon7", true, false)
	check(mine != null and mine.get_meta("mine", false), "the player's row is lit")
	eq(v.find_child("Row_P56", true, false).get_meta("mine", true), false, "another's is not")
	eq((mine.find_child("Place", true, false) as Label).text, "57")
	var pics := mine.find_children("*", "Avatar", true, false)
	eq(pics.map(func(a): return a.window), ["ladder"], "the player's picture framed for the Scoreboard (framing.json `ladder`)")
	var badge := mine.find_child("Rank", true, false) as RankBadge
	check(badge.text().contains("5") and badge.tooltip_text == ServerView.rank_text(ranked_row(57, "Moon7")), "the rank: emblem, number, stars")
	var me_text := (v.find_child("MyPlace", true, false) as Label).text
	check(me_text.contains("57"), "the own place on top: " + me_text)
	eq((v.find_child("MyRank", true, false) as RankBadge).rank, ranked_row(57, "Moon7"), "and the own rank beside it")
	check(v.find_child("LegendHead", true, false) == null and v.find_child("LegendEnd", true, false) == null, "no Legend on this page")
	check((v.find_child("Game", true, false) as Label).text.contains("2026-11"), "the season")
	_press(v, "Prev")
	eq(_asked(v).get("offset"), 0, "Previous: the page before")
	v.link.dispatch(ranked(0))
	check((v.find_child("Prev", true, false) as Button).disabled, "no page before the first")
	_press(v, "Next")
	eq(_asked(v).get("offset"), 50, "Next: the page after")
	v.link.dispatch(ranked(100))
	eq(v.find_child("Rows", true, false).get_child_count(), 20, "the last page's 20 rows")
	check((v.find_child("Next", true, false) as Button).disabled, "no page after the last")
	_press(v, "MyPage")
	check(not _asked(v).has("offset"), "My place: the page around the player again")
	_free(v)


## One list: the Legend players first under their heading, a marker where Legend ends, then the ranks.
func test_legend_first_and_where_it_ends() -> void:
	var v := _view()
	var msg := ranked(0)
	msg.me = null
	msg.list[0] = ranked_row(1, "Kel", 0, 0, 1.0)
	msg.list[1] = ranked_row(2, "Zed", 0, 0, 2.0)
	v.link.dispatch(msg)
	eq((v.find_child("MyPlace", true, false) as Label).text, tr("You are not on this ladder yet: play a ranked game"))
	check((v.find_child("MyPage", true, false) as Button).disabled, "no own page")
	check(v.find_child("View_top", true, false) == null, "no separate Top 100 Legend list")
	var rows := v.find_child("Rows", true, false)
	eq(rows.get_children().slice(0, 5).map(func(c): return str(c.name)), ["LegendHead", "Row_Kel", "Row_Zed", "LegendEnd", "Row_P3"],
		"Legend first, then the marker, then the ranks")
	eq((rows.get_child(1).find_child("Rank", true, false) as RankBadge).text(), tr("Legend") + " 1", "a Legend's number")
	eq((rows.get_child(2).find_child("Tag", true, false) as Label).text, "Zed", "by the tag")
	check((v.find_child("ToTop", true, false) as Button).disabled, "already at the top")
	_press(v, "Next")
	v.link.dispatch(ranked(50))
	_press(v, "ToTop")
	eq(_asked(v).get("offset"), 0, "To the top: the first page, the Legend players")
	msg.list = msg.list.slice(0, 2)
	msg.total = 2.0
	v.link.dispatch(msg)
	rows = v.find_child("Rows", true, false)
	eq(rows.get_children().map(func(c): return str(c.name)), ["LegendHead", "Row_Kel", "Row_Zed"], "no marker when only Legend players are on it")
	_free(v)


## Tabs with icons: Ranked and Arena on top, Standard and Wild under Ranked; My place and Back are icons.
func test_icons_for_the_tabs_my_place_and_back() -> void:
	var v := _view()
	for n in ["Tab_ranked", "Tab_arena"]:
		check((v.find_child(n, true, false) as Button).find_child("Icon", false, false) is IconView, n + " is its icon")
	for n in ["MyPage", "Back", "ToTop"]:
		var b := v.find_child(n, true, false) as Button
		check(b != null and b.text == "" and b.tooltip_text != "" and b.find_child("Icon", false, false) != null, n + ": an icon with a tooltip")
	var icon := v.find_child("Back", true, false).find_child("Icon", false, false) as Control
	check(icon.position.x > 0 and icon.position.y > 0, "Back's icon sits inside its button: %s" % icon.position)
	var got := []
	v.back.connect(func(): got.append("back"))
	_press(v, "Back")
	eq(got, ["back"])
	_free(v)


func test_arena_tab_with_rows_not_ranked_yet() -> void:
	var v := _view()
	_press(v, "Tab_arena")
	var ask := _asked(v)
	eq([ask.get("mode"), ask.has("format")], ["arena", false], "the Arena's ladder (no format)")
	v.link.dispatch(ranked(0))  # (a late answer of the other tab is not shown here)
	check(v.find_child("Loading", true, false) != null, "still waiting for the Arena's")
	var list := [{"place": 1.0, "tag": "Kel", "runs": 9.0, "avg": 7.4, "best": 12.0, "twelve": 2.0},
		{"place": 2.0, "tag": "Zed", "runs": 5.0, "avg": 3.0, "best": 5.0, "twelve": 0.0},
		{"place": null, "tag": "Moon7", "runs": 2.0, "avg": 4.5, "best": 6.0, "twelve": 0.0}]
	v.link.dispatch({"t": "arena", "state": null})
	v.link.dispatch({"t": "ladder", "mode": "arena", "pack": "h", "total": 3.0, "offset": 0.0, "page": 50.0, "list": list,
		"me": list[2], "top": list.slice(0, 2), "min_runs": 5.0})
	var rows := v.find_child("Rows", true, false)
	eq(rows.get_children().map(func(c): return str(c.name)), ["Row_Kel", "Row_Zed", "NotRanked", "Row_Moon7"],
		"the ranked ones, then those not ranked yet under their heading")
	var kel := rows.get_child(0)
	eq(["Place", "Tag", "Avg", "Best", "Twelve", "Runs"].map(func(n): return (kel.find_child(n, true, false) as Label).text),
		["1", "Kel", "7.40", "12", "2", "9"], "place, tag, average wins, best run, 12-win runs, runs")
	eq((rows.get_child(3).find_child("Place", true, false) as Label).text, "—", "no place yet")
	check(rows.get_child(3).get_meta("mine", false), "the player's row lit")
	eq((v.find_child("MyPlace", true, false) as Label).text, tr("Not ranked yet: %d more runs to rank") % 3, "how many runs to a place")
	check(v.find_child("LegendHead", true, false) == null, "no Legend in the Arena")
	_free(v)


func test_a_game_without_ranked_says_so() -> void:
	var v := _view()
	v.link.dispatch({"t": "error", "code": "ladder", "text": "This game has no ranked ladder"})
	eq((v.find_child("Error", true, false) as Label).text, tr("This game has no ranked ladder"))
	_free(v)


## A version with Standard and Wild: the ranked tab has both, as the queue (the choice is the lobby's too).
func test_format_of_a_version_with_both() -> void:
	var l := Packs.all().filter(func(x: Pack): return x.id() == "hs-eras")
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
	var v := _view()
	eq(_asked(v).get("format"), "standard", "Standard first")
	var std := v.find_child("Format_standard", true, false) as Button
	var tab := v.find_child("Tab_ranked", true, false) as Button
	check(std.find_child("Icon", false, false) is IconView and std.global_position.y > tab.global_position.y + tab.size.y - 1, "Standard and Wild under Ranked, with icons")
	_press(v, "Format_wild")
	eq(_asked(v).get("format"), "wild", "Wild asked")
	eq(v.link.saved().get("format"), "wild", "and remembered for the lobby")
	_press(v, "Tab_arena")
	check(v.find_child("Format_wild", true, false) == null and not _asked(v).has("format"), "the Arena has no format")
	_free(v)
	Packs.set_active(Packs.all()[0])
	Settings.data.pack_versions.erase(p.id())


## Ways in: the game's menu through a server, and the lobby's top bar on its tab's mode.
func test_entry_points() -> void:
	var menu := MainMenu.new()
	menu.pack = Packs.active()
	menu.through_server = true
	root().add_child(menu)
	var got := []
	menu.ladder.connect(func(): got.append("menu"))
	_press(menu, "Scoreboard")
	eq(got, ["menu"], "the game's menu has the Scoreboard")
	menu.free()
	var v := ServerView.new()
	v.link = _link()
	v.link.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	root().add_child(v)
	v.ladder.connect(func(m): got.append(m))
	_press(v, "Ladder")
	v.tab = "Arena"
	v._go("lobby")
	_press(v, "Ladder")
	eq(got, ["menu", "ranked", "arena"], "the lobby's Ladder opens on its tab")
	_free(v)


# --- tags -------------------------------------------------------------------------

func test_own_tag_is_what_the_server_names_me_by() -> void:
	var l := _link()
	eq(l.my_tag(), "Moon7")
	l.me = {"user": "anna", "tag": null}
	eq(l.my_tag(), "anna", "an older server without tags: the login")
	l.me = ME.duplicate()
	var s := l.session({"game": "g1", "mode": "casual", "you": 0, "opponent": {"user": "Bob1", "tag": "Bob1"}}, null)
	eq([s.player_name, s.remote_name], ["Moon7", "Bob1"], "the table names both by their tags")
	s.free()
	l.free()


func test_own_chat_line_is_known_by_the_tag() -> void:
	var p := ChatPanel.new()
	p.size = Vector2(400, 500)
	root().add_child(p)
	p.open(_link(), "tournaments")
	p.link.dispatch({"t": "chat_history", "channel": "tournaments", "list": [], "open": true, "closes": 0.0, "moderator": false})
	p.sending = true
	p.link.dispatch({"t": "chat_msg", "channel": "tournaments", "msg": {"id": 1.0, "from": "anna", "text": "not me", "at": 1.0}})
	check(p.sending, "a line from someone tagged like the login is not the player's")
	p.link.dispatch({"t": "chat_msg", "channel": "tournaments", "msg": {"id": 2.0, "from": "Moon7", "text": "me", "at": 2.0}})
	check(not p.sending, "the own line (by the tag) came back")
	var l := p.link
	p.free()
	l.free()


func test_tournament_me_is_the_tag() -> void:
	var t := TournamentsView.new()
	t.link = _link()
	eq(t.me(), "Moon7", "entrants, matches and the winner name the player by his tag")
	var panel := TournamentPanel.new()
	panel.link = t.link
	eq(panel.me(), "Moon7")
	panel.free()
	t.link.free()
	t.free()
