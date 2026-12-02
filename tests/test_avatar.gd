extends TestCase
## Player pictures (ui/avatar.gd, 0.78): learnt from what a server says about players, kept on the device for code
## play, exchanged in code play's hello, and shown by the names in a match with the ranks of a ranked game.

const LEEROY := "VAN_EX1_116"
const RAG := "VAN_EX1_298"
const YSERA := "VAN_EX1_572"


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func test_the_list_is_classic_legendaries() -> void:
	eq(Avatar.LIST.size(), 20, "twenty pictures")
	for id in Avatar.LIST:
		eq(CardDb.card(id).get("rarity"), "LEGENDARY", id)


func test_pictures_are_learnt_from_every_shape_of_message() -> void:
	Avatar.known = {}
	Avatar.learn({"t": "friends", "list": [{"user": "Bob1", "tag": "Bob1", "avatar": LEEROY}], "requests_in": [],
		"blocked": [{"user": "Cid", "tag": "Cid", "avatar": "not a card"}]})
	Avatar.learn({"t": "chat_msg", "channel": "t:1", "msg": {"from": "Dan9", "text": "hi", "avatar": RAG}})
	Avatar.learn({"t": "tournament", "tournament": {"name": "Cup", "avatars": {"Eve": YSERA}}})
	Avatar.learn({"t": "spectating", "players": ["Fay", "Gus"], "avatars": [LEEROY, RAG]})
	Avatar.learn({"t": "auth", "me": {"user": "anna", "tag": "Moon7", "avatar": YSERA}})
	eq([Avatar.of("Bob1"), Avatar.of("Dan9"), Avatar.of("Eve"), Avatar.of("Fay"), Avatar.of("Gus"), Avatar.of("Moon7")],
		[LEEROY, RAG, YSERA, LEEROY, RAG, YSERA], "by tag")
	eq([Avatar.of("Cid"), Avatar.of("anna"), Avatar.of("Cup")], ["", "", ""], "not a picture of the list; the private name; a tournament")
	Avatar.known = {}


func test_the_device_keeps_one_picture() -> void:
	DirAccess.remove_absolute(Profile.path)
	var a := Profile.load_avatar()
	check(Avatar.valid(a), "a random one at first")
	eq(Profile.load_avatar(), a, "kept")
	Profile.save_name("Zed")
	Profile.save_avatar("nope")
	eq([Profile.load_avatar(), Profile.load_name()], [a, "Zed"], "only a picture of the list; the name stays beside it")
	Profile.save_avatar(RAG)
	eq(Profile.load_avatar(), RAG, "chosen")
	DirAccess.remove_absolute(Profile.path)


func test_the_picker_lights_the_choice() -> void:
	var got := []
	var g := Avatar.picker(LEEROY, func(id): got.append(id))
	root().add_child(g)
	eq(g.get_child_count(), 20, "every picture")
	eq((g.get_node("Avatar_" + LEEROY).get_child(0) as Avatar).selected, true, "the current one lit")
	(g.get_node("Avatar_" + RAG) as Button).pressed.emit()
	eq(got, [RAG], "picked")
	eq([(g.get_node("Avatar_" + LEEROY).get_child(0) as Avatar).selected, (g.get_node("Avatar_" + RAG).get_child(0) as Avatar).selected],
		[false, true], "the new one lit")
	g.free()


func test_code_play_exchanges_the_pictures() -> void:
	DirAccess.remove_absolute(Profile.path)
	Profile.save_avatar(YSERA)
	var tr := LoopbackTransport.pair()
	var h := NetSession.new()
	var g := NetSession.new()
	var d := Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE")})
	h.setup(tr[0], true, "Host", d)
	g.setup(tr[1], false, "Guest", d)
	g.player_avatar = RAG  # (the other device's choice)
	h.say_hello()
	g.say_hello()
	LoopbackTransport.pump(tr)
	eq([h.player_avatar, h.remote_avatar, g.remote_avatar], [YSERA, RAG, YSERA], "each side sends its own")
	for m in [h.match_, g.match_]:
		if m:
			m.free()
	for t in tr:
		t.free()
	h.free()
	g.free()
	DirAccess.remove_absolute(Profile.path)


## A ranked server game: both pictures by the names, both ranks ("Rank 20", "Legend 3") between them and the board.
func test_a_ranked_game_shows_pictures_and_ranks() -> void:
	var Fake = load("res://tests/test_server_game.gd").Fake
	var f = Fake.new()
	f.start()
	var s: ServerSession = f.link.session({"t": "match", "game": "s1", "mode": "ranked", "you": f.you, "avatar": LEEROY,
		"rank": {"rank": 20.0, "stars": 1.0, "legend": null}, "opponent": {"user": "Bob1", "tag": "Bob1", "avatar": RAG,
		"rank": {"rank": 0.0, "stars": 0.0, "legend": 3.0}}}, Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE")}))
	var v := MatchView.new()
	root().add_child(v)
	s.started.connect(func(m: Match): v.bind_online(m, s))
	f.link.dispatch(f.state(Rules.request({"op": "history", "game": f.id, "view": f.you}).history[0].events))
	check(v.controller != null, "the table opened")
	eq([v._avatars[0].card, v._avatars[1].card], [LEEROY, RAG], "mine at the bottom, the opponent's at the top")
	eq([v._avatars[0].visible, v._avatars[1].visible], [true, true], "both shown")
	eq([v._ranks[0].visible, v._ranks[1].visible], [true, true], "both ranks")
	eq([(v._ranks[0].get_child(1) as Label).text, (v._ranks[1].get_child(1) as Label).text],
		[tr("Rank %d") % 20, tr("Legend") + " 3"], "the number, not the stars")
	v.free()


func test_a_casual_game_shows_no_rank() -> void:
	var Fake = load("res://tests/test_server_game.gd").Fake
	var f = Fake.new()
	f.start()
	var s: ServerSession = f.link.session({"t": "match", "game": "s1", "mode": "casual", "you": f.you,
		"opponent": {"user": "Bob1", "tag": "Bob1"}}, Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE")}))
	var v := MatchView.new()
	root().add_child(v)
	s.started.connect(func(m: Match): v.bind_online(m, s))
	f.link.dispatch(f.state(Rules.request({"op": "history", "game": f.id, "view": f.you}).history[0].events))
	eq([v._ranks[0].visible, v._ranks[1].visible], [false, false], "no ranks")
	eq([v._avatars[0].visible, v._avatars[1].visible], [false, false], "an older server: no pictures, the names where they were")
	eq(v._names[0].position.x, 12.0, "the name in its place")
	v.free()


func test_a_chat_line_has_the_senders_picture() -> void:
	var c := ChatPanel.new()
	c.link = FakeLink.new()
	var line := c._line({"id": 1, "from": "Bob1", "text": "hi", "at": 0, "avatar": RAG})
	eq((line.get_child(0) as Avatar).card, RAG, "the picture first")
	line.free()
	c.link.free()
	c.free()
