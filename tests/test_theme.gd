extends TestCase
## Pack UI themes (ui/theme.json, docs/packs/format.md "UI theme"): Classic keeps its look,
## Neonfall restyles the interface, a switch of the active pack restyles in place, and the
## client's own screens have its neutral look.


## The theme's button box under the tactile look's (Tactile.Box).
static func _button(t: Theme) -> StyleBox:
	var b := t.get_stylebox("normal", "Button")
	return (b as Tactile.Box).base if b is Tactile.Box else b


static func _pack(id: String) -> Pack:
	for p: Pack in Packs.all():
		if p.id() == id:
			return p
	return null


func test_classic_has_its_wooden_look() -> void:
	var t := Fonts.theme()
	check(Palette.CLASSIC, "Classic's theme.json is its tavern")
	eq(Palette.TEXT, Color("f4ead5"), "cream text")
	eq(Palette.ui(Color("c9a74a")), Color("c9a74a"), "gold stays gold")
	check(_button(t) is StyleBoxTexture, "wooden planks")
	eq(Fonts.end_turn(false) is StyleBoxTexture, true, "a wooden End Turn")


func test_neonfall_restyles_and_switching_back_restores() -> void:
	var t := Fonts.theme()
	var frame := Palette.frame()
	var heading := Palette.label("Games", 34, Palette.ATTACK)
	var bare := Palette.label("Games", 34, Palette.ATTACK)  # on a layer outside the root's theme
	(Engine.get_main_loop() as SceneTree).root.add_child(bare)
	var owner := Control.new()
	owner.theme = t
	owner.add_child(heading)
	(Engine.get_main_loop() as SceneTree).root.add_child(owner)
	Packs.set_active(_pack("neon"))
	check(not Palette.CLASSIC, "Neonfall has a theme")
	eq(Palette.ATTACK, Color("3ee8ff"), "the accent is neon cyan")
	var b := _button(t)
	check(b is StyleBoxFlat and (b as StyleBoxFlat).shadow_size > 0, "flat glowing buttons")
	eq(frame.border_color, Color("22d3eecc"), "an open frame restyled in place")
	eq(heading.get_theme_color("font_color"), Color("3ee8ff"), "a heading follows the theme")
	eq(bare.get_theme_color("font_color"), Color("3ee8ff"), "also outside the root's theme")
	var f := Fonts.ui()
	for ch in "AżłЖё":
		check(f.has_char(ch.unicode_at(0)), "the body font has " + ch)
	check(Fonts.title().has_char("Я".unicode_at(0)), "the title font has Cyrillic")
	Packs.set_active(_pack(Packs.CLASSIC))
	check(Palette.CLASSIC and _button(t) is StyleBoxTexture, "Classic again")
	eq(frame.border_color, Color("a8863a"), "the frame is gold again")
	eq(heading.get_theme_color("font_color"), Color("f2c200"), "the heading is gold again")
	owner.free()
	bare.free()


func test_the_shell_has_its_own_neutral_look() -> void:
	var t := Fonts.theme()
	Packs.set_shell(true)
	check(not Palette.CLASSIC, "no tavern in the client's screens")
	eq(Palette.ATTACK, Color(Palette.SHELL_THEME.colors.accent), "the client's accent")
	check(_button(t) is StyleBoxFlat, "flat buttons")
	eq(str(Palette.UI.menu.particles), "none", "no particles")
	check(Packs.picture("menu") == null and Packs.picture("board") == null, "no game's pictures")
	check(Fonts.title().has_char("Я".unicode_at(0)), "the client's title font has Cyrillic")
	var logo := TitleLogo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(logo)
	eq(logo.text, App.NAME, "the client's name")
	eq(logo.get_child_count(), 0, "a plain title: no crest, no shine")
	logo.free()
	Packs.set_shell(false)
	check(Palette.CLASSIC and Packs.picture("menu") != null, "Classic's tavern again inside the game")
	var crest := TitleLogo.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(crest)
	eq(crest.get_child_count(), 1, "Classic's crest title with its shine")
	crest.free()


## Every pack font shows every letter its game's texts use in all languages (letters a pack font lacks
## come from the client's font), and a title in such letters is written in capitals.
func test_pack_fonts_show_every_language() -> void:
	for id in [Packs.CLASSIC, "neon"]:
		var p := _pack(id)
		Packs.set_active(p)
		for kind in ["title", "body"]:
			var f := Fonts._pack_font(kind)
			if f == null:
				continue
			for lang in Locale.LANGS:
				var name := p.title(lang)
				for i in name.length():
					var c := name.unicode_at(i)
					check(c <= 32 or f.has_char(c) or f.fallbacks.any(func(b): return b.has_char(c)),
						"%s %s font shows %s of %s (%s)" % [id, kind, name[i], name, lang])
	Packs.set_active(_pack(Packs.CLASSIC))


## Players' emoji (chats, private messages): every interface font, a pack's too, ends in the bundled
## colour emoji font; the web build has no system fonts to fall back on (they were boxes there).
func test_every_interface_font_shows_emoji() -> void:
	for id in [Packs.CLASSIC, "neon"]:
		Packs.set_active(_pack(id))
		for f: Font in [Fonts.ui(), Fonts.ui(800), Fonts.card(), Fonts.title()]:
			for ch in "😀👍🏽❤️👨‍👩‍👧🇷🇺🎉":
				check(f.has_char(ch.unicode_at(0)), "%s: %s has U+%X" % [id, f, ch.unicode_at(0)])
	Packs.set_active(_pack(Packs.CLASSIC))


func test_a_title_the_pack_font_cannot_show_is_in_capitals() -> void:
	Packs.set_active(_pack(Packs.CLASSIC))
	var t := TitleLogo.new()
	t.text = "Classic Հայ"
	(Engine.get_main_loop() as SceneTree).root.add_child(t)
	eq(t.text, "CLASSIC ՀԱՅ", "Alegreya SC has no Armenian: capitals in the client's font")
	t.free()
	t = TitleLogo.new()
	t.text = "Классика 2014"
	(Engine.get_main_loop() as SceneTree).root.add_child(t)
	eq(t.text, "Классика 2014", "the title font has Cyrillic (1 and I, O and 0 apart): the name as it is")
	t.free()
