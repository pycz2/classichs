extends TestCase
## After a ranked game: the big rank screen (ui/rank_result.gd) over the lobby, a star or a rank at a time.

const ME := {"user": "anna", "tag": "Moon7", "arena": null, "season": "2026-10",
	"rank": {"rank": 20.0, "stars": 1.0, "streak": 1.0, "legend": null}}


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _lobby() -> ServerView:
	var v := ServerView.new()
	var l := FakeLink.new()
	l.url = "ws://localhost:7377"
	v.link = l
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	root().add_child(v)
	return v


func _free(v: ServerView) -> void:
	var l := v.link
	v.free()
	l.free()


static func _r(rank: int, stars: int) -> Dictionary:
	return {"rank": float(rank), "stars": float(stars)}


func test_steps_one_star_or_one_rank_at_a_time() -> void:
	var n20 := ServerView.stars_needed(20)
	eq(RankResult.steps(_r(20, 1), _r(20, 2)), [[20, 1], [20, 2]], "a star won")
	eq(RankResult.steps(_r(20, 1), _r(20, 0)), [[20, 1], [20, 0]], "a star lost")
	eq(RankResult.steps(_r(20, n20), _r(19, 1)), [[20, n20], [19, 0], [19, 1]], "up: the new rank, then its star")
	eq(RankResult.steps(_r(20, n20 - 1), _r(19, 1)), [[20, n20 - 1], [20, n20], [19, 0], [19, 1]], "a streak's two stars over a rank")
	eq(RankResult.steps(_r(19, 0), _r(20, n20 - 1)), [[19, 0], [20, n20], [20, n20 - 1]], "down: the rank below full, then a star off")
	eq(RankResult.steps(_r(1, ServerView.stars_needed(1)), _r(0, 0)), [[1, ServerView.stars_needed(1)], [0, 0]], "into Legend")
	eq(RankResult.steps(_r(25, 0), _r(25, 0)), [[25, 0]], "nothing changes (a rank that loses no stars)")
	eq(RankResult.steps({}, _r(20, 1)), [[20, 1]], "an older server sends no rank_before: the rank as it is now")


func test_ranked_game_over_opens_it_over_the_lobby_and_a_click_closes_it() -> void:
	var v := _lobby()
	v.link.dispatch({"t": "game_over", "game": "g", "result": "win", "reason": "over",
		"rank": {"rank": 20.0, "stars": 2.0, "legend": null, "streak": 2.0}, "rank_before": {"rank": 20.0, "stars": 1.0}})
	var rr := v.find_child("RankResult", true, false) as RankResult
	check(rr != null and rr.is_visible_in_tree(), "the rank screen after a ranked game")
	if rr == null:
		_free(v)
		return
	eq(rr.shown, [20, 2], "it ends on the new rank (tests skip the animation)")
	eq(rr.change_text(), tr("A star won"))
	eq((rr.find_child("Title", true, false) as Label).text, tr("Victory!"))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	rr._gui_input(ev)
	check(not is_instance_valid(rr) or rr.is_queued_for_deletion(), "a click or a tap closes it")
	v.link.dispatch({"t": "game_over", "game": "g2", "result": "loss", "reason": "over"})
	eq(v.get_children().filter(func(c): return c is RankResult and not c.is_queued_for_deletion()), [], "not after a casual game")
	_free(v)


func test_the_words_of_each_change() -> void:
	var rr := RankResult.new()
	for c in [[_r(20, 3), _r(19, 1), "Rank up!"], [_r(19, 0), _r(20, 2), "Rank lost"], [_r(1, 5), _r(0, 0), "Legend!"],
			[_r(20, 2), _r(20, 1), "A star lost"], [_r(25, 0), _r(25, 0), "Your rank stays"]]:
		rr.before = c[0]
		rr.after = c[1]
		eq(rr.change_text(), tr(c[2]), c[2])
	rr.free()
