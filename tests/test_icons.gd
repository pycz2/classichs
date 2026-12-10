extends TestCase


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func test_every_class_icon_draws_inside_its_rect() -> void:
	var rect := Rect2(5, 5, 40, 40)
	var seen := {}
	for cls in Icons.CLASSES:
		var shapes := Icons.shapes(cls, rect)
		check(shapes.size() >= 4, cls)
		seen[str(shapes)] = true
		for s in shapes:
			for p in Art.points(s):
				check(rect.grow(1).has_point(p), "%s outside" % cls)
	eq(seen.size(), Icons.CLASSES.size(), "every class looks different")


func test_class_buttons_show_icons() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	for cls in Decks.classes():
		var tab := c.find_child("Tab" + cls, true, false) as Button
		check(tab.find_children("*", "IconView", false, false).size() == 1, "tab icon " + cls)
		check(tab.tooltip_text != "", "tab tooltip " + cls)
	c.free()
	var t := TrainingSetup.new()
	root().add_child(t)
	check((t.find_child("bot_MAGE", true, false) as Button).find_children("*", "IconView", false, false).size() == 1, "opponent icon")
	t.free()


## Contract 1 of 0.78.0 (docs/superpowers/plans/2026-12-02-0.78-launch.md): the kinds every screen may use.
const KINDS := ["play", "back", "close", "next", "prev", "compare", "diff", "history", "ladder", "scoreboard",
	"my_place", "ranked", "casual", "arena", "standard", "wild", "new_deck", "import", "collection", "single_player",
	"multiplayer", "training", "tutorial", "code_play", "tournament", "replays", "settings", "leave", "server_open",
	"server_add", "server_remove", "logout", "friend_add", "tag_save", "message", "report", "friends", "filter",
	"type_minion", "type_spell", "type_weapon", "type_hero", "rarity_free", "rarity_common", "rarity_rare",
	"rarity_epic", "rarity_legendary", "star_full", "star_empty"]


func test_icon_button_has_a_translated_tooltip_and_name() -> void:
	TranslationServer.set_locale("ru")
	var b := Icons.button("back", "Back")
	eq(b.text, "", "no text")
	eq(b.tooltip_text, str(TranslationServer.translate("Back")), "tooltip")
	check(b.tooltip_text != "Back", "translated")
	eq(b.accessibility_name, b.tooltip_text, "accessible name")
	eq(b.custom_minimum_size, Vector2(40, 40), "default size")
	eq(b.find_children("*", "IconView", false, false).size(), 1, "the icon")
	TranslationServer.set_locale("en")
	b.free()
	var small := Icons.button("close", "Close", 28)
	eq(small.custom_minimum_size, Vector2(28, 28), "its size")
	small.free()


## Every kind is a texture of the asked size with something drawn on it, and the kinds differ.
func test_every_kind_has_its_own_texture() -> void:
	var seen := {}
	for kind in KINDS + Icons.CLASSES:
		var t := Icons.texture(kind, 32)
		check(t != null, kind)
		if t == null:
			continue
		eq(t.get_size(), Vector2(32, 32), kind + " size")
		var img := t.get_image()
		check(img.get_used_rect().size.x > 8, kind + " drawn")
		seen[img.get_data()] = kind
	eq(seen.size(), KINDS.size() + Icons.CLASSES.size(), "every kind looks different")


## A kind nobody drew yet is a plain placeholder, never an error.
func test_unknown_kind_is_a_placeholder() -> void:
	var t := Icons.texture("no_such_kind", 24)
	check(t != null and t.get_image().get_used_rect().size.x > 4, "a placeholder texture")
	check(Icons.shapes("no_such_kind", Rect2(0, 0, 24, 24)).size() > 0, "placeholder shapes")
	eq(Icons.texture("no_such_kind", 24), t, "cached")


## A set's icon (the pack's set mark) as a texture: "set:<key>"; none when the pack has no mark for it.
func test_set_icon_texture() -> void:
	var t := Icons.texture("set:NO_SUCH_SET", 24)
	check(t != null, "a placeholder for a set without a mark")


## Found in 0.78 (the servers screen's Back): an icon button placed by its position, outside a container, has its
## icon in its middle too (its size comes outside the tree, without `resized`); a text set later moves it left.
func test_an_icon_stays_in_the_middle_of_a_button_placed_by_hand() -> void:
	var c := Control.new()
	root().add_child(c)
	var b := Icons.button("back", "Back", 52)
	b.position = Vector2(100, 100)
	c.add_child(b)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var v: Control = b.find_child("Icon", false, false)
	eq(v.position + v.size / 2.0, b.size / 2.0, "in the middle")
	b.text = "Back"
	await (Engine.get_main_loop() as SceneTree).process_frame  # (a button's new minimum size reaches it deferred)
	eq(v.position.x, 8.0, "left of a text")
	c.free()


## 0.78.1: the rank stars are raised (the lamp up and a little left, Tactile.LIGHT): each ray a lit and a shaded half,
## a glow in a full star's middle; an empty one is a socket sunk into the plate (darker in the middle, its far wall
## lit); both still read at 14 px. (Drawn in code: the fallback of the pictures; the pictures are checked at 14 and 16.)
func test_the_rank_stars_have_light_and_depth() -> void:
	var lum := func(img: Image, at: Vector2) -> float:
		var c := img.get_pixelv(Vector2i(at))
		return c.get_luminance() * c.a
	var n := 64.0
	var full := Icons._raster("star_full", 64)
	var empty := Icons._raster("star_empty", 64)
	var c := Vector2(0.5, 0.53) * n
	var up_left := c + Vector2(-0.05, -0.24) * n  # the top ray's left half (facing the lamp) and right half
	var up_right := c + Vector2(0.05, -0.24) * n
	check(lum.call(full, up_left) > lum.call(full, up_right) + 0.08, "full: the top ray's lit and shaded halves: %.2f %.2f" % [lum.call(full, up_left), lum.call(full, up_right)])
	var low_right := c + Vector2(0.59, 0.81) * 0.3 * n  # the lower right ray, away from the lamp
	var high_left := c + Vector2(-0.95, -0.31) * 0.3 * n  # the upper left ray, towards it
	check(lum.call(full, high_left) > lum.call(full, low_right) + 0.08, "full: the ray towards the lamp lighter than the one away")
	check(lum.call(full, c) > lum.call(full, up_right), "full: a glow in its middle")
	check(lum.call(empty, c) < lum.call(full, c) - 0.3, "empty: a dark socket")
	check(lum.call(empty, up_right) > lum.call(empty, up_left), "empty: sunk, its far wall lit (the other way round)")
	for s in [14, 16]:
		var f := Icons.texture("star_full", s).get_image()
		var e := Icons.texture("star_empty", s).get_image()
		check(f.get_used_rect().size.x >= s - 3 and e.get_used_rect().size.x >= s - 3, "%d px: both drawn across" % s)
		var sum := [0.0, 0.0]
		for y in s:
			for x in s:
				sum[0] += lum.call(f, Vector2(x, y))
				sum[1] += lum.call(e, Vector2(x, y))
		check(sum[0] > sum[1] * 1.5, "%d px: a full star plainly brighter than an empty one" % s)


## 0.78.1: every interface icon is raised under the lamp: the edge towards the lamp lighter than the one away, a soft
## shadow down and to the right; the tournament's own icons too. (0.80: the fallback drawn in code; the pictures have it
## in them.)
func test_icons_are_raised() -> void:
	var img := Icons._raster("pause", 64)
	var at := func(u: float, v: float) -> Color: return img.get_pixel(roundi((0.03 + 0.92 * u) * 64), roundi((0.02 + 0.92 * v) * 64))
	var top: Color = at.call(0.36, 0.23)
	var bottom: Color = at.call(0.36, 0.77)
	check(top.a > 0.9 and bottom.a > 0.9, "on the bar")
	check(top.get_luminance() > bottom.get_luminance() + 0.05, "lit at the top, shaded at the bottom: %.2f %.2f" % [top.get_luminance(), bottom.get_luminance()])
	var shadow: Color = at.call(0.47, 0.85)
	check(shadow.a > 0.05 and shadow.a < 0.6 and shadow.get_luminance() < 0.2, "a soft dark shadow down and right: " + str(shadow))
	var t := TournamentIcons.drawn("swiss", 48)
	check(t.get_used_rect().size.x > 30, "a tournament icon as a texture")
	var corner := t.get_pixel(43, 44)
	check(corner.a > 0.02 and corner.get_luminance() < 0.2, "with its shadow: " + str(corner))


## 0.79 (item 18): an icon's texture has as many pixels as the screen shows of it (the window's stretch: Retina, 4K and
## the web's devicePixelRatio included), so it is sharp at any window size; its size stays the asked one. A new scale
## redraws the textures already handed out in place (a Button.icon set before a resize gets sharp too).
func test_icons_are_drawn_at_the_real_pixel_size() -> void:
	var was := Icons.pixel_scale()
	var t := Icons.texture("settings", 40)
	var crest := Icons.texture("MAGE", 40)
	var cup := TournamentIcons.texture("swiss", 40)
	Icons.set_pixel_scale(2.0)
	for tex in [t, crest, cup]:
		eq(tex.get_size(), Vector2(40, 40), "the size stays")
		eq(tex.get_meta("pixels"), 80, "twice the pixels")  # (headless keeps the first image: get_image can't tell)
	eq(Icons.texture("settings", 40), t, "the same texture")
	eq(Icons.texture("play", 24).get_image().get_width(), 48, "a new one at the scale too")
	Icons.set_pixel_scale(1.3)
	eq(t.get_meta("pixels"), 60, "1.3 rounds up to 1.5: 60 px")
	Icons.set_pixel_scale(9.0)
	eq(t.get_meta("pixels"), 160, "at most 4x")
	Icons.set_pixel_scale(was)
	eq(t.get_meta("pixels"), 40, "back")


## The scale is the root window's stretch (the window's pixels per base screen unit), at least 1.
func test_pixel_scale_follows_the_window() -> void:
	eq(Icons.scale_of(Transform2D.IDENTITY.scaled(Vector2(2.5, 2.5))), 2.5, "a 4K window")
	eq(Icons.scale_of(Transform2D.IDENTITY.scaled(Vector2(1.125, 1.125))), 1.25, "rounded up to a quarter")
	eq(Icons.scale_of(Transform2D.IDENTITY.scaled(Vector2(0.5, 0.5))), 1.0, "a small window: 1")


## 0.80 (item I): every interface icon of the workshop (tools/icon_workshop.py ICONS, the owner's choices) has its
## picture: ui/icons/<kind>.webp, 128 px, see-through around it, the symbol across most of it; the tournament's other
## names show the same picture.
const PICTURED := ["play", "back", "close", "next", "prev", "leave", "logout", "more", "check", "cross",
	"single_player", "multiplayer", "training", "tutorial", "code_play", "tournament", "replays", "settings",
	"collection", "new_deck", "import", "export", "cards", "dice", "ranked", "casual", "arena", "standard", "wild",
	"ladder", "scoreboard", "my_place", "star_full", "star_empty", "compare", "diff", "history", "server_open",
	"server_add", "server_remove", "friends", "friend_add", "tag_save", "message", "chat", "report", "swords", "eye",
	"filter", "type_minion", "type_spell", "type_weapon", "type_hero", "rarity_free", "rarity_common", "rarity_rare",
	"rarity_epic", "rarity_legendary", "pause", "step_back", "step_fwd", "turn_back", "turn_fwd", "to_start", "to_end",
	"overview", "bracket", "double_elimination", "swiss", "round_robin", "teams", "conquest", "lhs", "bo1", "bo3",
	"bo5", "bo7", "bans", "bans2", "decks", "decklists_open", "decklists_hidden", "spectators", "no_spectators",
	"players", "join", "remove", "add_bots", "edit", "reschedule", "draft",
	# 0.81 (tools/gen_ui_sheets.py): the mana bar's crystals, the bot levels, the mouse cursor
	"mana_full", "mana_spent", "mana_slot", "mana_locked", "mana_preview", "mana_temp", "mana_owed",
	"level_easy", "level_medium", "level_hard", "level_superhard",
	"cursor_normal", "cursor_click", "cursor_drag", "cursor_target", "cursor_no_target"]


func test_every_icon_has_its_picture() -> void:
	for kind in PICTURED + Icons.CLASSES:
		var img := Icons.picture(kind)
		check(img != null, kind + " has a picture")
		if img == null:
			continue
		eq(img.get_size(), Vector2i(128, 128), kind + " 128 px")
		check(img.get_pixel(0, 0).a < 0.05 and img.get_pixel(127, 127).a < 0.05, kind + " see-through around it")
		if kind != "bo1":  # (one stud the size of the others in bo3 … bo7)
			check(img.get_used_rect().size.x >= 80 or img.get_used_rect().size.y >= 80, kind + " drawn across")
	for alias in Icons.SAME:
		eq(Icons.picture(alias), Icons.picture(Icons.SAME[alias]), alias + " shows " + Icons.SAME[alias])
	eq(TournamentIcons.texture("elimination", 32).get_image().get_data(), Icons.texture("bracket", 32).get_image().get_data(), "a tournament kind: the picture")


## The picture shrunk to the size asked at the screen's pixel scale (not the 128 px source): sharp at 24–48 px, the
## symbol still across most of it; the texture's size stays the asked one.
func test_pictures_are_shrunk_to_the_real_size() -> void:
	var was := Icons.pixel_scale()
	Icons.set_pixel_scale(1.0)
	for s in [24, 32, 48]:
		var t := Icons.texture("tournament", s)
		eq(t.get_size(), Vector2(s, s), "%d: its size" % s)
		var img := t.get_image()
		eq(img.get_width(), s, "%d: as many pixels" % s)
		check(img.get_used_rect().size.y >= s * 0.7, "%d: the symbol across it" % s)
	Icons.set_pixel_scale(was)


## A kind without a picture is still drawn (from its shapes, or the tournament's code), never empty.
func test_a_kind_without_a_picture_is_drawn_in_code() -> void:
	eq(Icons.picture("gear"), null, "no picture for gear")
	check(Icons.texture("gear", 32).get_image().get_used_rect().size.x > 16, "gear drawn from its shapes")
	eq(Icons.picture("no_such_kind"), null, "none for an unknown kind")
	check(TournamentIcons.texture("no_such_kind", 32).get_image().get_used_rect().size.x > 16, "the tournament's own drawing")
