extends TestCase
## Finding an opponent on a server: the portal around the hero (ui/search.gdshader) and the roulette of made-up
## names that stops on the opponent's tag (ui/search_fx.gd).

const ME := {"user": "anna", "tag": "Moon7", "arena": null, "season": "2026-10", "rank": {}}


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _searching() -> ServerView:
	var v := ServerView.new()
	var l := FakeLink.new()
	l.url = "ws://localhost:7377"
	v.link = l
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	root().add_child(v)
	(v.find_child("Queue_casual", true, false) as Button).pressed.emit()
	return v


func _free(v: ServerView) -> void:
	var l := v.link
	v.free()
	l.free()


func test_made_up_names_look_like_tags() -> void:
	var re := RegEx.create_from_string("^[A-Za-z0-9]{3,16}$")
	for n in SearchFx.NAMES:
		check(re.search(n) != null, n + " is tag-like")
	var r := SearchFx.Reel.new()
	for i in 200:
		check(r.name_at(i) in SearchFx.NAMES and r.name_at(i) != r.name_at(i + 1), "a made-up name, never twice in a row")
	r.free()


func test_the_portal_and_the_roulette_while_searching() -> void:
	var v := _searching()
	eq(v.queued, "casual")
	var fx := v.find_child("HeroPlate", true, false).find_child("SearchFx", true, false) as SearchFx
	check(fx != null and (fx.material as ShaderMaterial).shader == SearchFx.SHADER, "the shader around the hero")
	var reel := v.find_child("NameReel", true, false) as SearchFx.Reel
	check(reel != null and reel.is_visible_in_tree(), "the roulette of names")
	var at := reel.pos
	reel._process(0.5)
	check(reel.pos > at, "it runs while searching")
	eq(v.search_left(), 0.0, "nothing to wait for before a match")
	v.link.dispatch({"t": "match", "game": "g", "mode": "casual", "opponent": {"user": "Bob1", "tag": "Bob1"}, "you": 0.0})
	eq(reel.name_at(reel.target), "Bob1", "the opponent's tag on the row it stops on")
	eq([reel.pos, fx.found_t], [float(reel.target), 1.0], "stopped (tests skip the slowing down); the portal closed in")
	eq(v.queued, "", "the search is over")
	eq((v.find_child("QueueTime", true, false) as Label).text, tr("Opponent found!"))
	check((v.find_child("Unqueue", true, false) as BaseButton).disabled, "no Cancel once found")
	_free(v)


func test_it_slows_down_to_the_opponent() -> void:
	Anim.instant = false
	var r := SearchFx.Reel.new()
	root().add_child(r)
	r.pos = 7.3
	var s := r.stop_on("Zed")
	Anim.instant = true
	check(s > 0.5 and s < 2.5, "a quick stop: %f s" % s)
	check(r.target > 7, "on a row still to come")
	eq([r.name_at(r.target), r.left], ["Zed", s])
	r.free()
