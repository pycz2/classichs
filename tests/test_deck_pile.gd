extends TestCase
## The standing decks (ui/deck_pile.gd, 0.81: a box in perspective) and their look from data/deck_pile.json: the file
## has each deck's full set and only known keys, equal to the code's; the corners are projected towards each deck's
## vanishing point; the back's picture covers the whole face (a homography); what is behind the frame is clipped to the
## opening; the back turns; tune() redraws live; the hint shows after its delay, with icons.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _teardown() -> void:
	DeckPile.tune(_file())
	DeckPile.show_up(false)


func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DeckPile.PATH))


## The 2D-like look of 0.80 (tests/deck_pile_2d.json): the geometry the tests below measure.
func _flat() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/deck_pile_2d.json"))


func _pile(d := {}, n := 30) -> DeckPile:
	var f := _flat()
	f.own.merge(d, true)
	DeckPile.tune(f)
	var p := DeckPile.new()
	p.count = n
	return p


## (JSON's numbers are floats: the same values through JSON.)
static func _norm(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


func test_the_file_has_each_decks_values_and_only_known_ones() -> void:
	var f = _file()
	check(f is Dictionary, "data/deck_pile.json is a JSON object")
	eq(f.keys(), ["own", "opp"], "the player's deck and the opponent's")
	for side in DeckPile.KEYS:
		var one: Dictionary = f[side]
		eq(one.keys().filter(func(k): return not DeckPile.DEFAULTS.has(k)), [], side + ": no unknown keys")
		eq(DeckPile.DEFAULTS.keys().filter(func(k): return not one.has(k)), [], side + ": its full set")
		for k in DeckPile.DEFAULTS:
			if DeckPile.DEFAULTS[k] is String:
				check(Color.html_is_valid(one[k]), "%s.%s is a colour: %s" % [side, k, one[k]])
	eq(_norm(DeckPile._over(f)), _norm(DeckPile._over({})), "the file's values are the code's")
	eq(_norm(DeckPile.V), _norm(f), "read at the start")
	eq(DeckPile._over({}).opp.pos, DeckPile.OPP.pos, "the opponent's place its own")


## The 0.80 values (tests/deck_pile_2d.json) still stand the deck as the 2D deck before 0.81 stood (its back and the cards' edges on its right, within
## 2.5 px), in its niche, the strip thinner with fewer cards.
func test_the_2d_look_still_stands_as_before() -> void:
	var p := _pile()
	eq(p.position, Vector2(1166, 400), "the player's place")
	eq(p.size, Vector2(96, 124), "its box")
	var was := [Vector2(10, 10), Vector2(72, 13), Vector2(72, 111), Vector2(10, 114)]
	for i in 4:
		check(p.quad[i].distance_to(was[i]) < 4.0, "its back's corner %d: %s, was %s" % [i, p.quad[i], was[i]])
	var right: Array = p.ops["in"].filter(func(o): return o[0] == "poly")
	eq(right.size(), 1, "one strip of cards' edges seen: %s" % [right])
	var xs: Array = Array(right[0][1]).map(func(q): return q.x)
	check(absf(xs.max() - 82.0) < 2.0, "the strip as wide as before: %s" % [xs])
	for q in Array(p.quad) + Array(right[0][1]):
		check(p.opening().has_point(q), "in its niche: %s" % q)
	p.count = 3
	var thin: Array = Array(p.ops["in"].filter(func(o): return o[0] == "poly")[0][1]).map(func(q): return q.x)
	check(thin.max() < xs.max() - 5.0, "thinner with fewer cards: %s" % [thin])
	p.count = 0
	eq(p.thickness(), 0.0, "an empty one")
	eq(p.ops["in"].size() + p.face["in"].size(), 0, "nothing drawn but the niche")
	var opp := DeckPile.new()
	opp.own = false
	eq(opp.position, Vector2(1166, 176), "the opponent's place")
	eq(opp.quad, p.quad, "the opponent's deck the same")
	p.free()
	opp.free()


## Points on the frame's face are seen where they are; deeper ones go towards the deck's vanishing point (eye), the
## more the shorter the focal; the corners are the box's turned and moved.
func test_the_corners_are_projected_towards_the_vanishing_point() -> void:
	var p := _pile({"yaw": 0, "pitch": 0, "roll": 0, "at": [40, 60], "depth": 0, "eye": [10, -20], "focal": 400})
	var e := Vector2(50, 40)
	eq(p.project(Vector3(5, 7, 0)), Vector2(5, 7), "on the frame's face: as it is")
	var deep := p.project(Vector3(5, 7, 100))
	check(deep.distance_to(e + (Vector2(5, 7) - e) * 0.8) < 0.001, "100 deep, focal 400: 4/5 of the way from the vanishing point: %s" % deep)
	eq(p.quad, PackedVector2Array([Vector2(4, 8), Vector2(76, 8), Vector2(76, 112), Vector2(4, 112)]), "straight on the face: the card as it is")
	var far := p.corner(36, 52, 20)
	eq(far, Vector3(76, 112, 20), "its last card's corner 20 deep (30 cards)")
	var p2 := _pile({"yaw": 30, "pitch": 0, "roll": 0, "at": [40, 60], "depth": 0, "eye": [0, 0], "focal": 400})
	check(p2.corner(36, 0, 0).z > 0.0 and p2.corner(-36, 0, 0).z < 0.0, "yaw +: the right edge away, the left nearer")
	check(p2.quad[2].y - p2.quad[1].y < p2.quad[3].y - p2.quad[0].y, "the farther edge shorter: %s" % [p2.quad])
	var p3 := _pile({"yaw": 0, "pitch": 0, "roll": 90, "at": [40, 60], "depth": 0, "eye": [0, 0], "focal": 400})
	check(p3.quad[0].distance_to(Vector2(40 + 52, 60 - 36)) < 0.01, "roll 90: lying on its side, its top left corner at the top right: %s" % [p3.quad])
	var p4 := _pile({"yaw": 0, "pitch": 0, "roll": 0, "at": [40, 60], "depth": 10, "eye": [0, -300], "focal": 300}, 30)
	var top_seen := false
	for o in p4.ops["in"]:
		if o[0] == "poly" and Array(o[1]).all(func(q): return q.y <= p4.quad[0].y + 0.01):
			top_seen = true
	check(top_seen, "the eye moved up: the deck's top edge shows")
	for x in [p, p2, p3, p4]:
		x.free()


## The back's picture covers the whole face: its corners go to the card's corners (the shader's mapping), every point
## of the face to a point of the card, the parts drawn (before and behind the frame) are the whole face.
func test_the_back_covers_the_whole_face() -> void:
	for d in [{"yaw": 35, "pitch": -20, "roll": 10, "depth": 30}, {"yaw": -50, "pitch": 25, "roll": 0, "eye": [-60, 80], "focal": 160},
			{"yaw": 0, "pitch": 0, "roll": 90, "card": [72, 104]}]:
		var p := _pile(d)
		var unit := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in 4:
			check(p.on_card(p.quad[i]).distance_to(unit[i]) < 0.001, "%s: corner %d on the card's corner: %s" % [d, i, p.on_card(p.quad[i])])
		var mid := p.on_back(Vector2(0.5, 0.5))
		check(p.on_card(mid).distance_to(Vector2(0.5, 0.5)) < 0.001, "the middle on the middle")
		var whole := absf(DeckPile._area(p.quad))
		var drawn := absf(DeckPile._area(p.face["in"])) + absf(DeckPile._area(p.face.out))
		check(absf(drawn - whole) < 0.5, "%s: the back drawn whole: %s of %s" % [d, drawn, whole])
		for uv in [Vector2(0.1, 0.9), Vector2(0.7, 0.2), Vector2(0.99, 0.5)]:
			check(p.on_card(p.on_back(uv)).distance_to(uv) < 0.001, "a point of the card and back")
		p.free()


## card_radius rounds the cards' corners in perspective: the back's corner pixel outside the radius is not drawn (a
## point within it is), the cards' edges follow the rounded outline (no sharp corner pokes out past the back), the
## shader takes the radius (its antialiased edge); 0 draws the sharp card as before.
func test_the_cards_corners_round() -> void:
	var sharp := _pile({"yaw": 20, "pitch": -10, "card_radius": 0})
	eq(sharp.rim().size(), 4, "sharp: just the four corners")
	var p := _pile({"yaw": 20, "pitch": -10, "card_radius": 12})
	eq(p.rim().size(), 20, "rounded: five points a corner")
	var faces := Array(p.face["in"])
	check(faces.size() >= 20, "the back drawn as the rounded outline: %d points" % faces.size())
	var corner := p.on_back(Vector2(1.0, 1.0) / p.card)  # 1 px in from the top left corner, outside the radius
	var inside := p.on_back(Vector2(12.0, 12.0) / p.card)
	check(not Geometry2D.is_point_in_polygon(corner, p.face["in"]), "the corner pixel outside the radius: not drawn")
	check(Geometry2D.is_point_in_polygon(inside, p.face["in"]), "within it: drawn")
	check(Geometry2D.is_point_in_polygon(corner, sharp.face["in"]), "a sharp card draws its corner")
	var tip := p.quad[1]  # the sharp top right corner: the strip of a turned deck starts there when it is sharp
	for o in p.ops["in"]:
		for q in (Array(o[1]) if o[0] == "poly" else [o[1], o[2]]):
			check(q.distance_to(tip) > 2.0, "no edge reaches the sharp corner: %s" % q)
	eq(p._mat.get_shader_parameter("radius"), 12.0, "the shader rounds its face")
	eq(p._mat.get_shader_parameter("card_px"), p.card, "in the card's px")
	sharp.free()
	p.free()


## What is behind the frame's face is drawn in the layer clipped to the opening; what stands out before it is drawn
## over the frame; a deck turned half out of its niche has both.
func test_the_frame_hides_what_is_outside_the_opening() -> void:
	var inside := _pile({"yaw": 50, "depth": 0, "at": [10, 62], "opening": [20, 4, 70, 116]})
	eq(inside.ops.out.size() + inside.face.out.size(), 0, "by default all of the deck is in its niche: only the opening shows it (never a part through the frame)")
	check(inside.face["in"].size() >= 3, "its back, clipped to the opening: %s" % [inside.face["in"]])
	inside.free()
	var p := _pile({"yaw": 50, "depth": 0, "at": [10, 62], "opening": [20, 4, 70, 116], "pop_out": true})
	check(p._hole.clip_children == CanvasItem.CLIP_CHILDREN_ONLY, "the opening clips")
	for c in [p._niche, p._inner, p._face_in]:
		check(c.get_parent() == p._hole, "%s in the opening's clip" % c.name)
	for c in [p._outer, p._face_out]:
		check(c.get_parent() == p and c.get_index() > p._hole.get_index(), "%s over the frame" % c.name)
	check(p.face["in"].size() >= 3 and p.face.out.size() >= 3, "half behind the frame, half before it: %s / %s" % [p.face["in"], p.face.out])
	for q in p.face.out:
		check(q.x <= p.at.x + 0.01, "the left half (nearer) before the frame: %s" % q)
	var parts := DeckPile.cut([Vector3(0, 0, -10), Vector3(10, 0, 10), Vector3(10, 10, 10), Vector3(0, 10, -10)])
	eq(parts[0].size(), 4, "cut at the frame's face: the part before")
	check(parts[1].all(func(q): return q.z >= 0.0), "and the part behind")
	var deep := _pile({"yaw": 0, "depth": 30})
	eq(deep.ops.out.size() + deep.face.out.size(), 0, "a deck all in its niche: all clipped to the opening")
	p.free()
	deep.free()


## The back's picture turns (0/90/180/270) and mirrors: the shader's turn, its own frame (turned: the card's height
## wide); a drawn card starts as the card's shape whichever way the picture lies (top_quad); the way-up mark.
func test_the_back_turns_and_shows_its_way_up() -> void:
	for t in [0, 90, 180, 270]:
		var p := _pile({"back_turn": t, "back_mirror": t == 180})
		eq(p._mat.get_shader_parameter("turn"), t / 90, "turn %d" % t)
		eq(p._mat.get_shader_parameter("flip"), t == 180, "mirrored")
		var tq := p.top_quad()
		eq(tq[0], p.get_transform() * p.quad[0], "%d: the card's top left first" % t)
		var tex := Vector2(p._tex.size)
		check((tex.x > tex.y) == (t % 180 == 90), "%d: its picture's frame %s" % [t, tex])
		var fit := p.top_fit(CardView.SIZE)
		check(absf(fit.rot) < 0.15, "%d: a drawn card starts upright as the card stands: %s" % [t, rad_to_deg(fit.rot)])
		p.free()
	DeckPile.show_up(true)
	eq(DeckPile.up_mark, true, "the page's switch")


func test_tune_redraws_the_decks_live() -> void:
	var own := _pile()
	var opp := DeckPile.new()
	opp.own = false
	opp.count = 30
	root().add_child(own)
	root().add_child(opp)
	DeckPile.tune(_flat())
	var q := own.quad
	var f := _flat()
	f.own.yaw = 30
	f.own.glint = 0.3
	f.opp = {"pos": [1100, 150], "card": [60, 90], "back_turn": 90}
	DeckPile.tune(f)
	check(own.quad[2].y - own.quad[1].y < q[2].y - q[1].y, "turned away: its right edge shorter")
	eq(opp.position, Vector2(1100, 150), "the opponent's moved")
	eq(opp.card, Vector2(60, 90), "its own card size")
	eq(own.card, Vector2(72, 104), "the player's stays")
	eq(opp.v.yaw, DeckPile.DEFAULTS.yaw, "nothing of the player's deck goes to the opponent's")
	check(is_equal_approx(own._mat.get_shader_parameter("place"), 0.3), "the glint moved")
	eq(opp._mat.get_shader_parameter("turn"), 1, "the opponent's back turned")
	DeckPile.tune(_flat())
	eq(own.quad, q, "the values again: the same")
	DeckPile.tune({})
	eq(opp.position, Vector2(DeckPile.OPP.pos[0], DeckPile.OPP.pos[1]), "no values: the opponent's place stays its own")
	own.free()
	opp.free()


## The numbers show on hover after the deck's delay, as icons with numbers (the words: its accessible name), and go
## after its hold.
func test_the_hint_shows_after_its_delay_with_icons() -> void:
	var p := _pile({"hint_delay": 0.05, "hint_hold": 0.15}, 12)
	p.hand = 4
	root().add_child(p)
	eq(p.accessibility_name, "Cards in deck: 12\nCards in hand: 4", "the words")
	eq(p.tooltip_text, "", "no tooltip of the engine's over it")
	p._hovered(true)
	check(p._hint == null or not p._hint.visible, "not at once")
	await root().get_tree().create_timer(0.1).timeout
	check(p._hint != null and p._hint.visible, "after its delay")
	check(p._hint.find_child("deck_count", true, false) is TextureRect and p._hint.find_child("hand_count", true, false) is TextureRect, "two icons")
	var texts: Array = p._hint.find_children("*", "Label", true, false).map(func(l): return l.text)
	eq(texts, ["12", "4"], "and the numbers")
	check(p._hint.get_global_rect().end.x <= p.get_global_rect().position.x + p.opening().position.x, "on the deck's left")
	p.count = 11
	eq(p._hint.find_children("*", "Label", true, false)[0].text, "11", "follows the count")
	await root().get_tree().create_timer(0.2).timeout
	check(not p._hint.visible, "gone after its hold")
	p._hovered(true)
	p._hovered(false)
	await root().get_tree().create_timer(0.1).timeout
	check(not p._hint.visible, "the mouse left before the delay: none")
	p.free()
