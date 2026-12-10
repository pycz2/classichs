extends TestCase
## The effects showcase (showcase/showcase.gd, the owner's effects page): every effect of its catalog builds its table
## from the scenario and plays its steps as legal moves, on its own card or on one the page picks.


func _showcase() -> Node:
	var eras: Pack = Packs.all().filter(func(p): return p.id() == "hs-eras").front()
	Packs.set_active(eras)  # (the catalog's cards: every set up to Rise of Shadows; run.gd puts Classic back)
	var s: Node = load("res://showcase/showcase.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	return s


## Plays an effect at once: every step of its plan (the loop's restart is off).
func _play(s: Node, effect: String, card := "") -> void:
	s.start({"effect": effect, "card": card, "reduced": false, "loop": false, "n": ""})
	for p in s.plan.duplicate():
		p[1].call()


func test_every_effect_plays() -> void:
	var s := _showcase()
	check(s.order.size() >= 50, "the catalog: %d effects" % s.order.size())
	for id in s.order:
		_play(s, id)
		eq(s.error, "", id)
		var e: Dictionary = s.effects[id]
		if not e.has("node"):
			check(s.m != null and s.view != null, id + ": a table")
			check(CardDb.has(e.subject), id + ": its card " + e.subject)
	s.free()


func test_a_card_the_page_picks() -> void:
	var s := _showcase()
	_play(s, "death", "VAN_EX1_008")  # Argent Squire dies in place of the Wisp
	eq(s.subject, "VAN_EX1_008", "the page's card")
	eq(s.error, "", "it plays")
	_play(s, "death", "VAN_CS2_029")  # a spell can't die on the board: the effect's own card
	eq(s.subject, "VAN_CS2_231", "its own card")
	check(s.error.contains("VAN_CS2_029"), "says why: " + s.error)
	_play(s, "divine_shield", "")
	check(not Settings.data.reduced_fx, "full effects")
	s.start({"effect": "divine_shield", "card": "", "reduced": true, "loop": true, "n": "2"})
	check(Settings.data.reduced_fx, "Reduced effects asked")
	Settings.data.reduced_fx = false
	s.free()


func test_a_loop_starts_again_once() -> void:
	var s := _showcase()
	s.start({"effect": "attack_hero", "card": "", "reduced": false, "loop": true, "n": ""})
	var view: Node = s.view
	s.t0 -= 100000  # long past the hold: the steps, then one new start (it used to start again and again at once)
	s._process(0.0)
	check(s.view != view and s.plan.size() == 2, "started again, its step and hold to come: %d" % s.plan.size())
	s.free()


func test_the_hash_words() -> void:
	var r: Dictionary = load("res://showcase/showcase.gd").parse("#effect=spell_fire&card=VAN_CS2_029&reduced=1&loop=0&n=3")
	for k in ["effect", "card", "reduced", "loop", "n"]:
		eq(r[k], {"effect": "spell_fire", "card": "VAN_CS2_029", "reduced": true, "loop": false, "n": "3"}[k], "parsed: " + k)
	eq(load("res://showcase/showcase.gd").parse("").effect, "", "nothing asked: the first effect")


## mode=deck (the deck-niche page): the real table with decks of the asked counts, cropped to the niches, the decks'
## look from the page's values (live, no new table), a card drawn from a deck by the game's own end of turn.
func test_the_deck_niches() -> void:
	var s := _showcase()
	var root := (Engine.get_main_loop() as SceneTree).root
	var look := JSON.stringify({"own": {"yaw": 20}, "opp": {"pos": [1150, 170]}}).uri_encode()
	var words := "#mode=deck&own=12&opp=5&area=1040,120,240,480&v=" + look
	s.show_request(s.parse(words))
	eq(s.error, "", "a table")
	var view: MatchView = s.view
	eq([view._piles[0].count, view._piles[1].count], [12, 5], "the asked counts")
	eq(root.content_scale_size, Vector2i(240, 480), "the window shows the niches only")
	eq(s.position, Vector2(-1040, -120), "the table moved under it")
	eq(float(view._piles[0].v.yaw), 20.0, "the page's values")
	eq(view._piles[1].position, Vector2(1150, 170), "the opponent's own place")
	s.show_request(s.parse(words.replace(look, JSON.stringify({"own": {"yaw": 40}}).uri_encode()) + "&up=1"))
	check(s.view == view, "new values: the same table")
	eq(float(view._piles[0].v.yaw), 40.0, "redrawn with them")
	eq(DeckPile.up_mark, true, "the backs' way up shown")
	s.show_request(s.parse(words + "&draw=1&who=opp"))
	check(s.view != view and s.plan.size() == 1, "a draw: the table again, its end of turn to come")
	for p in s.plan.duplicate():
		p[1].call()
	eq(s.m.game.players[1].deck_count, 4, "the opponent drew")
	eq(s.m.game.players[1].hand.size(), 1, "into the hand")
	s.start({"effect": "divine_shield", "card": "", "reduced": false, "loop": false, "n": ""})
	eq(root.content_scale_size, Vector2i(1280, 720), "an effect: the whole table again")
	eq(DeckPile.V.own.yaw, DeckPile._load().own.yaw, "the game's own look")
	eq(DeckPile.up_mark, false, "no way-up marks")
	s.free()


## The deck-niche page picks each deck's back: one the game has by name, or a picture file's bytes (a data: URL),
## kept over a new table (a draw).
func test_the_page_picks_the_decks_backs() -> void:
	var s := _showcase()
	s.show_request(s.parse("#mode=deck&own=10&opp=10"))
	var img := Image.create(8, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 0))
	var url := "data:image/png;base64," + Marshalls.raw_to_base64(img.save_png_to_buffer())
	s.message(JSON.stringify({"deck_back": {"side": "own", "back": url}}))
	s.message(JSON.stringify({"deck_back": {"side": "opp", "back": "runes"}}))
	var own: DeckPile = s.view._piles[0]
	eq([own.back, s.view._piles[1].back], ["upload:own", "runes"], "each deck its own")
	var tex: Texture2D = CardBacks.extra["upload:own"]
	eq([tex.get_width(), tex.get_height(), tex.get_image().get_pixel(4, 6)], [8, 12, Color(1, 0, 0)], "the file's picture")
	eq(own._paint.back, "upload:own", "the deck paints it")
	check(not s.set_back("own", "data:image/png;base64,AAAA"), "not a picture: refused")
	check(CardBacks.all().has("runes") and CardBacks.all().has("arcane"), "the page is offered every back")
	s.show_request(s.parse("#mode=deck&own=10&opp=10&draw=1&who=own"))
	eq(s.view._piles[0].back, "upload:own", "a new table keeps the picks")
	s.message(JSON.stringify({"deck_back": {"side": "own", "back": ""}}))
	eq(s.view._piles[0].back, "", "the player's own again")
	CardBacks.extra.clear()
	s.free()
