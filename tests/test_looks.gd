extends TestCase
## Looks (ui/looks.gd, 0.79): a card back and a hero art per deck, else the player's (the account's on a server, the
## device's in local play), else the defaults; each side's own in a match, the same board on both tables.

const PICS := "user://test_looks_art"


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## A player's picture folder with Jaina and Medivh (her skin): the folder's set chosen for the game.
func _with_medivh() -> String:
	DirAccess.make_dir_recursive_absolute(PICS + "/skins")
	for id in ["HERO_08", "HERO_08a"]:
		var f := FileAccess.open("%s/skins/%s.jpg" % [PICS, id], FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes("res://art/cards/HERO_08.jpg"))
		f.close()
	var was := Art.root
	Art.root = PICS
	Art.reset()
	Packs.set_choice(Packs.active(), "art", "skins")
	return was


func _without_medivh(was: String) -> void:
	Packs.set_choice(Packs.active(), "art", "generated")
	Art.root = was
	Art.reset()
	for f in ["/skins/HERO_08.jpg", "/skins/HERO_08a.jpg", "/skins", ""]:
		DirAccess.remove_absolute(PICS + f)


## A skin dresses only its own hero, and only when this device has its picture: else the base hero (a replaced hero,
## Lord Jaraxxus, keeps its own).
func test_a_skin_shows_only_with_its_picture_and_on_its_hero() -> void:
	eq([Looks.skin_of("HERO_08", "HERO_08a"), Looks.skins("HERO_08")], ["HERO_08", []], "no picture: the base hero")
	var was := _with_medivh()
	eq([Looks.skin_of("HERO_08", "HERO_08a"), Looks.skins("HERO_08")], ["HERO_08a", ["HERO_08a"]], "with its picture")
	eq(Looks.skin_of("HERO_01", "HERO_08a"), "HERO_01", "not another hero's")
	eq(Looks.skin_of("EX1_323h", "HERO_08a"), "EX1_323h", "not a replaced hero")
	eq(Looks.skin_of("HERO_08", "../x"), "HERO_08", "not an unknown one")
	Locale.set_language("ru")
	eq(Looks.hero_name("HERO_08a"), "Медив", "named in the language")
	Locale.set_language("en")
	_without_medivh(was)


## The deck's own first, then the player's (a server's account, else this device), then the defaults.
func test_a_decks_own_then_the_players_then_the_default() -> void:
	var d := Deck.from_dict({"name": "", "hero": "HERO_08", "cards": []})
	Settings.data.card_back = "forge"
	Settings.data.hero_skins = {"MAGE": "HERO_08b"}
	eq(Looks.of_deck(d), {"back": "forge", "hero": "HERO_08b"}, "this device's")
	var link := FakeLink.new()
	link.me = {"card_back": "tide", "hero_skins": {"MAGE": "HERO_08a"}}
	eq(Looks.of_deck(d, link), {"back": "tide", "hero": "HERO_08a"}, "the account's on a server")
	d = Deck.from_dict({"name": "", "hero": "HERO_08", "cards": [], "card_back": "era:naxx", "hero_skin": "HERO_08a"})
	eq(Looks.of_deck(d, link), {"back": "era:naxx", "hero": "HERO_08a"}, "the deck's own")
	eq([d.to_dict().card_back, d.to_message().hero_skin], ["era:naxx", "HERO_08a"], "kept with the deck, sent with it")
	eq(CardBacks.shown("era:nope"), CardBacks.DEFAULT, "an expansion's back this version does not offer: the default")
	eq(CardBacks.shown("no such"), CardBacks.DEFAULT, "an unknown one too")
	link.me = {}
	eq(Looks.of_deck(Deck.from_dict({"name": "", "hero": "HERO_08", "cards": []}), link), {"back": "", "hero": ""}, "none: the defaults")
	Settings.data.card_back = CardBacks.DEFAULT
	Settings.data.hero_skins = {}
	link.free()


## A server game: each side's deck and cards show their owner's back (mine also on the other table), my hero my
## skin, and the board is the server's number: two tables of one game show the same.
func test_each_side_shows_its_owners_looks_and_both_tables_one_board() -> void:
	var was := _with_medivh()
	var Fake = load("res://tests/test_server_game.gd").Fake
	var tables := []
	for side in 2:
		var f = Fake.new()
		f.start()
		var mine := {"back": "forge", "hero": "HERO_08a"}
		var theirs := {"back": "tide", "hero": ""}
		var s: ServerSession = f.link.session({"t": "match", "game": "s1", "mode": "casual", "you": f.you, "looks": mine, "board": 7.0,
			"opponent": {"user": "Bob1", "tag": "Bob1", "looks": theirs}}, Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE")}))
		var v := MatchView.new()
		root().add_child(v)
		s.started.connect(func(m: Match): v.bind_online(m, s))
		f.link.dispatch(f.state(Rules.request({"op": "history", "game": f.id, "view": f.you}).history[0].events))
		check(v.controller != null, "the table opened")
		eq([v._piles[0].back, v._piles[1].back], ["forge", "tide"], "my deck my back, the opponent's his")
		var hands := {0: [], 1: []}
		var heroes := {}
		for id in v._views:
			var x = v._views[id]
			if x is CardView and x.get_meta("kind") == "hand":
				hands[0 if v.g.ent(id).controller == f.you else 1].append(x.back)
			elif x is HeroView:
				heroes[x.e.controller] = Looks.skin_of(x.s.card_id, x.skin)
		check(not hands[1].is_empty() and hands[1].all(func(b): return b == "tide"), "his hand his back: %s" % [hands[1]])
		check(hands[0].all(func(b): return b == "forge"), "mine mine")
		eq([heroes[f.you], heroes[1 - f.you]], ["HERO_08a", "HERO_01"], "my skin; his none")
		eq(v.board_pick, 7, "the server's board")
		tables.append(v)
	eq(tables[0].get_node("Board").texture, tables[1].get_node("Board").texture, "both tables: the same board")
	for v in tables:
		v.free()
	_without_medivh(was)


## Code play: each side sends its looks in the hello; the board is the game's seed (the same on both sides).
func test_code_play_exchanges_the_looks_and_shares_the_board() -> void:
	var tr := LoopbackTransport.pair()
	var h := NetSession.new()
	var g := NetSession.new()
	var d := Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE")})
	var other := Deck.from_dict({"name": "", "hero": "HERO_08", "cards": Decks.basic("MAGE"), "card_back": "tide"})
	h.setup(tr[0], true, "Host", d)
	g.setup(tr[1], false, "Guest", other)
	h.say_hello()
	g.say_hello()
	LoopbackTransport.pump(tr)
	eq([h.remote_looks.back, g.remote_looks.back], ["tide", Settings.data.card_back], "each side sends its own")
	check(h.board >= 0 and h.board == g.board, "one board: %d %d" % [h.board, g.board])
	for m in [h.match_, g.match_]:
		if m:
			m.free()
	for t in tr:
		t.free()
	h.free()
	g.free()


## A replay keeps both sides' looks and the board, and shows them again.
func test_a_replay_keeps_the_looks_and_the_board() -> void:
	var m := Match.new()
	var req := {"decks": [{"hero": "HERO_08", "cards": Decks.basic("MAGE"), "looks": {"back": "forge", "hero": ""}},
		{"hero": "HERO_01", "cards": Decks.basic("WARRIOR")}], "seed": 5}
	eq(m.setup(req, [false, true]), "", "a local game")
	var v := MatchView.new()
	root().add_child(v)
	v.bind(m)
	eq([v._piles[0].back, v._piles[1].back], ["forge", CardBacks.DEFAULT], "mine from the deck, the bot's the default")
	m.game.game_over = true
	var r := Replay.from_match(m, ["a", "b"], "training", 0)
	r.data.board = v.board_pick
	for p in 2:
		r.data.players[p].looks = v.looks[p]
	r = Replay.from_data(JSON.parse_string(JSON.stringify(r.data)))
	eq([r.looks(0).back, r.board()], ["forge", v.board_pick], "kept")
	var w := MatchView.new()
	w.replay = true
	w.looks = [r.looks(0), r.looks(1)]
	w.board_pick = r.board()
	root().add_child(w)
	eq(w.get_node("Board").texture, v.get_node("Board").texture, "the same board")
	v.free()
	w.free()
