extends TestCase
## Echo (The Witchwood): a card played gives a copy that may be played again this turn (for its Cost), shown as a
## ghost in the hand, gone at the end of the turn; the debug scenarios have one for every Echo card.

const ANGLER := "GIL_678"  # Ghost Light Angler: 2 Mana 2/2, Echo


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _eras() -> Pack:
	var old := Packs.active()
	Packs.set_active(Pack.open(ProjectSettings.globalize_path("res://packs/eras.cardpack"), "imported").version_view("31761"))
	return old


func test_an_echo_card_gives_a_ghostly_copy_for_this_turn() -> void:
	var old := _eras()
	var m := H.scene({"hero": "HERO_01", "hand": [ANGLER], "mana": 5, "max_mana": 5})
	var v := MatchView.new()
	root().add_child(v)
	v.bind(m)
	var g := m.game
	H.play(m, g.players[0].hand[0])
	v.refresh()
	eq(g.players[0].hand.map(func(e): return e.card_id), [ANGLER], "a copy in the hand")
	eq(g.players[0].mana, 3, "the first cost 2")
	var copy: GameView.Ent = g.players[0].hand[0]
	var cv: CardView = v._views[copy.id]
	check(copy.has("GHOSTLY") and cv.ghost != null and cv.echo, "it looks like a ghost, with the Echo mark")
	check(cv.self_modulate.a < 0.9 and cv.self_modulate.b > cv.self_modulate.r, "see-through and pale blue")
	H.play(m, copy)
	eq(g.players[0].mana, 1, "the copy costs 2 too")
	eq(g.players[0].board.size(), 2, "two Anglers")
	eq(g.players[0].hand.size(), 1, "and a new copy")
	H.end_turn(m)
	eq(g.players[0].hand.size(), 0, "gone at the end of the turn")
	v.free()
	Packs.set_active(old)


func test_the_debug_scenarios_have_an_echo_one() -> void:
	var old := _eras()
	var tests := CardScenarios.generic(ANGLER)
	var echo: Array = tests.filter(func(t): return t.kind == "echo")
	check(not echo.is_empty(), "an Echo scenario")
	if not echo.is_empty():
		var m := Match.new()
		m.bot_delay = 0.0
		eq(m.setup({"scenario": echo[0].scene}, [false, false]), "", "it builds")
		for step in echo[0].steps:
			check(m.submit(CardTests.action(m, step)).ok, "step %s" % [step])
		eq(m.game.players[0].board.filter(func(e): return e.card_id == ANGLER).size(), 2, "played twice: the card and its copy")
		check(m.game.players[0].hand.size() == 1 and m.game.players[0].hand[0].has("GHOSTLY"), "a ghost copy waits in the hand")
		m.free()
	Packs.set_active(old)
