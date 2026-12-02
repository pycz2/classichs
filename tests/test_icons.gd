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
