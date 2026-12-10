extends TestCase
## The standing decks' look from data/deck_pile.json (ui/deck_pile.gd): the file has every value and only known ones,
## its values are the ones the code had (the game looks the same), tune() redraws the decks with other values.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _teardown() -> void:
	DeckPile.tune(_file())


func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DeckPile.PATH))


func test_the_file_has_every_value_and_only_known_ones() -> void:
	var f = _file()
	check(f is Dictionary, "data/deck_pile.json is a JSON object")
	eq(f.keys().filter(func(k): return not DeckPile.DEFAULTS.has(k)), [], "no unknown keys")
	eq(DeckPile.DEFAULTS.keys().filter(func(k): return not f.has(k)), [], "no value left out")
	for k in DeckPile.DEFAULTS:
		if DeckPile.DEFAULTS[k] is String:
			check(Color.html_is_valid(f[k]), "%s is a colour: %s" % [k, f[k]])
	eq(_norm(DeckPile._over(f)), _norm(DeckPile.DEFAULTS), "the file's values are the code's")
	eq(_norm(DeckPile.V), _norm(f), "read at the start")


## (JSON's numbers are floats: the same values through JSON.)
static func _norm(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


## The values the deck had as constants before 0.81 (its shape, the niche, the colours): the same deck.
func test_the_values_draw_the_deck_as_before() -> void:
	DeckPile.tune(_file())
	var size := Vector2(96, 124)
	var card := Vector2(72, 104)
	var front := Vector2(10, 114)
	var back_w := 62.0
	var lean := 3.0
	var most := 20.0
	var p := DeckPile.new()
	eq(p.size, size, "its box")
	eq(p.position, Vector2(1166, 400), "the player's place")
	for n in [1, 2, 7, 20, 26, 27, 30, 40]:
		p.count = n
		var t := minf(most, 3.0 + n * 0.65)
		check(absf(p.thickness() - t) < 0.001, "%d cards: %s thick, was %s" % [n, p.thickness(), t])
		var top := front.y - card.y
		var r := front.x + back_w
		var q := PackedVector2Array([Vector2(front.x, top), Vector2(r, top + lean), Vector2(r, front.y - lean), front])
		eq(p.back_quad(), q, "its back")
		var w := t / 2.0
		var d := Vector2(w, w * 0.35)
		var s := p.side_quad()
		var want := [q[1], q[1] + d, q[2] + Vector2(w, -d.y), q[2]]
		for i in 4:
			check(s[i].distance_to(want[i]) < 0.001, "its strip %d: %s, was %s" % [i, s[i], want[i]])
	p.count = 0
	eq(p.thickness(), 0.0, "an empty one")
	eq(p.niche(), Rect2(front.x - 6, front.y - card.y - 6, back_w + most / 2.0 + 14, card.y + 12), "its niche")
	eq(p.mouth(), p.position + front + Vector2(back_w / 2.0, 0), "a drawn card's foot")
	eq(p.top(), p.mouth() - Vector2(card.x / 2.0, card.y), "a drawn card's corner")
	eq(p.scale, Vector2.ONE, "not mirrored")
	var colours := {"niche_fill": Color(0.03, 0.02, 0.01, 0.62), "niche_border": Color(0.02, 0.015, 0.01, 0.7),
		"niche_lip": Color(1.0, 0.9, 0.7, 0.35), "strip": Color("2a2116"), "edge_light": Color("c9b48a"),
		"edge_dark": Color("8a6d2c"), "edge_top": Color("f4ecd8"), "edge_right": Color(0.15, 0.1, 0.05),
		"edge_foot": Color(0.1, 0.07, 0.03)}
	for k in colours:
		var c := p.col(k)
		var o: Color = colours[k]
		check(absf(c.r - o.r) + absf(c.g - o.g) + absf(c.b - o.b) + absf(c.a - o.a) < 4.0 / 255.0, "%s: %s, was %s" % [k, c, o])
	var opp := DeckPile.new()
	opp.own = false
	eq(opp.position, Vector2(1166, 176), "the opponent's place")
	eq(opp.back_quad(), p.back_quad(), "the opponent's deck the same")
	var m := p._stack.material as ShaderMaterial
	if m:  # (null with reduced effects)
		eq([m.get_shader_parameter("size"), m.get_shader_parameter("place")], [size, 0.62], "the glint where it was")
		check(is_equal_approx(m.get_shader_parameter("gloss"), Tactile.GLOSS) and is_equal_approx(m.get_shader_parameter("shade"), 0.08),
			"as bright as a card's, as dark at the bottom")
	p.free()
	opp.free()


func test_tune_redraws_the_decks_live() -> void:
	var own := DeckPile.new()
	var opp := DeckPile.new()
	opp.own = false
	root().add_child(own)
	root().add_child(opp)
	own.count = 30
	opp.count = 30
	var q := own.back_quad()
	var w := own.side_quad()[1].x - own.side_quad()[0].x
	var f := _file()
	f.back_w = 50
	f.thick_max = 10
	f.glint = 0.3
	f.opp = {"pos": [1100, 150], "mirror": true, "card": [60, 90]}
	DeckPile.tune(f)
	eq(own.back_quad()[1].x, q[0].x + 50, "narrower")
	check(own.side_quad()[1].x - own.side_quad()[0].x < w, "a thinner strip")
	eq(opp.position, Vector2(1100, 150), "the opponent's moved")
	eq(opp.scale, Vector2(-1, 1), "and mirrored: its strip on the left")
	eq(opp.mouth(), Vector2(1100 + 47 + (47 - (10 + 50 / 2)), 150 + 114), "a drawn card still starts at its foot (mirrored round the niche's middle)")
	eq(opp.card, Vector2(60, 90), "its own card size")
	eq(own.card, Vector2(72, 104), "the player's stays")
	var m := own._stack.material as ShaderMaterial
	if m:
		check(is_equal_approx(m.get_shader_parameter("place"), 0.3), "the glint moved")
	DeckPile.tune({})
	eq(own.back_quad(), q, "no values: the defaults")
	eq(opp.position, Vector2(1166, 176), "the opponent's place stays its own")
	own.free()
	opp.free()
