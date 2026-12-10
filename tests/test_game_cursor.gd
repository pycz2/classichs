extends TestCase
## The game's own cursor (0.79, ui/game_cursor.gd): a bronze-rimmed pointer and its states, painted (0.81); Settings'
## "System cursor" brings the system's back.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _teardown() -> void:
	Settings.data.system_cursor = false


func test_every_state_is_a_small_picture_of_its_own() -> void:
	var seen := {}
	for st in GameCursor.STATES:
		var img := GameCursor.image(st)
		eq(img.get_size(), Vector2i(GameCursor.SIZE, GameCursor.SIZE), st + " size")
		check(img.get_used_rect().size.x > 12, st + " drawn")
		var spot: Vector2 = GameCursor.STATES[st]
		check(Rect2(Vector2.ZERO, img.get_size()).has_point(spot), st + " hotspot inside")
		seen[img.get_data()] = st
	eq(seen.size(), GameCursor.STATES.size(), "the states differ")
	var tip := GameCursor.image("normal").get_pixelv(Vector2i(GameCursor.STATES.normal) + Vector2i(1, 3))
	check(tip.a > 0.5, "the pointer's tip at its hotspot")


## Readable on light and dark screens: a dark body inside a light rim.
func test_the_pointer_has_a_light_rim_and_a_dark_body() -> void:
	var img := GameCursor.image("normal")
	var lums := []
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.9:
				lums.append(c.get_luminance())
	lums.sort()
	check(lums[0] < 0.2, "a dark body: %.2f" % lums[0])
	check(lums[-1] > 0.6, "a light rim: %.2f" % lums[-1])


func test_the_state_follows_what_is_under_the_pointer() -> void:
	eq(GameCursor.state_for(null), "normal", "nothing")
	var b := Button.new()
	eq(GameCursor.state_for(b), "click", "a button")
	b.disabled = true
	eq(GameCursor.state_for(b), "normal", "a disabled one")
	var field := LineEdit.new()
	eq(GameCursor.state_for(field), "normal", "a field (it shows its own I-beam)")
	var mv := MatchView.new()
	mv._arrow.visible = false  # (as its _ready leaves it)
	var child := Control.new()
	mv.add_child(child)
	eq(GameCursor.state_for(child), "normal", "a match, nothing held")
	mv._hover_hand = 2
	eq(GameCursor.state_for(child), "click", "over a card of the hand")
	mv._hover_hand = -1
	mv._dragging = true
	eq(GameCursor.state_for(child), "drag", "a card held")
	mv._arrow.visible = true
	mv._arrow.hot = false
	eq(GameCursor.state_for(mv), "no_target", "aiming at nothing it may target")
	mv._arrow.hot = true
	eq(GameCursor.state_for(child), "target", "over a target")
	for n in [b, field, mv]:
		n.free()


func test_the_system_cursor_setting() -> void:
	check(Settings.DEFAULTS.has("system_cursor") and Settings.DEFAULTS.system_cursor == false, "off by default")
	var c := GameCursor.new()
	root().add_child(c)
	c._process(0.0)
	eq(c.state, "normal", "the game's cursor")
	Settings.data.system_cursor = true
	c._process(0.0)
	eq(c.state, "", "the system's")
	c.free()
	check(SettingsView.TOGGLES.any(func(t): return t[2] == "system_cursor"), "a switch in the settings")
