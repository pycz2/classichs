extends TestCase


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func test_markdown_to_bbcode() -> void:
	var b := ChangelogView.to_bbcode("# Title\n## [0.1.0] - 2026\n### Added\n- **bold** and `code`, [link](http://x)\n- two\ntext [b]")
	check(b.contains("[font_size=30][b]Title[/b][/font_size]"), "h1: " + b)
	check(b.contains("0.1.0[/color][/b][/font_size]  [color=") and b.contains("]2026[/color]"), "the version, its date beside: " + b)
	check(b.contains("[font_size=20][b]Added[/b][/font_size]"), "h3: " + b)
	check(b.contains("[ul]\n[b]bold[/b] and [code]code[/code], link\ntwo\n[/ul]"), "list, bold, code, link: " + b)
	check(b.contains("text [lb]b]"), "raw brackets escaped: " + b)


func test_pages_of_ten_versions_newest_first() -> void:
	var md := "# Log\n\nFormat: x\n\n## [Unreleased]\n\n"
	for i in range(23, 0, -1):
		md += "## [0.%d.0] - 2026\n\n### Added\n- item %d\n\n" % [i, i]
	var pages := ChangelogView.pages(md)
	eq(pages.map(func(p): return p.size()), [10, 10, 3], "10 per page, the empty Unreleased left out")
	check(pages[0][0].begins_with("## [0.23.0]") and pages[0][0].contains("- item 23"), "newest first: " + pages[0][0])
	check(pages[2][2].begins_with("## [0.1.0]"), "oldest last")
	eq(ChangelogView.title_of(md), "Log", "the title")
	var b := ChangelogView.to_bbcode(pages[0][0])
	check(b.contains("0.23.0") and b.contains("2026") and b.contains("[ul]") and b.contains("item 23"), "a version: " + b)


func test_menu_version_opens_changelog() -> void:
	var m := MainMenu.new()
	root().add_child(m)
	var v := m.find_child("Version", true, false) as Button
	eq(v.text, "v" + str(ProjectSettings.get_setting("application/config/version")), "version label")
	v.pressed.emit()
	var c := m.find_child("ChangelogView", true, false) as ChangelogView
	check(c != null, "changelog opened")
	var all := ChangelogView.pages(FileAccess.get_file_as_string(ChangelogView.path_for_language()))
	var newest: String = all[0][0].get_slice("]", 0).trim_prefix("## [")
	var text := c.find_child("Text", true, false) as RichTextLabel
	var next := c.find_child("Next", true, false) as Button
	var back := c.find_child("Back", true, false) as Button
	check(text.text.contains(newest) and not text.text.contains("0.1.0"), "opens at the newest 10: " + newest)
	check(back.disabled and not next.disabled, "Back is off on the newest page")
	eq(next.tooltip_text, tr("Older versions"), "Next's tooltip")
	for b: Button in [next, back, c.find_child("Close", true, false)]:
		check(b.text == "" and b.get_node_or_null("Icon") is IconView, b.name + ": the icon set's icon (Icons.button)")
	var turns := 0
	while not next.disabled and turns < 100:
		next.pressed.emit()
		turns += 1
	eq(turns, all.size() - 1, "Next pages through every older page")
	check(text.text.contains("0.1.0") and not text.text.contains(newest), "the last page has the first version")
	back.pressed.emit()
	check(not next.disabled and not text.text.contains("0.1.0"), "Back goes to newer versions")
	(c.find_child("Close", true, false) as Button).pressed.emit()
	check(c.is_queued_for_deletion(), "closed")
	m.remove_child(c)
	v.pressed.emit()
	var again := m.find_child("ChangelogView", true, false) as ChangelogView
	check((again.find_child("Text", true, false) as RichTextLabel).text.contains(newest), "reopens at the newest 10")
	c.free()
	m.free()


func test_changelog_is_in_the_web_build() -> void:
	check(FileAccess.get_file_as_string("res://export_presets.cfg").contains("CHANGELOG.md"), "export include_filter")


func test_changelog_opens_in_the_game_language() -> void:
	for pair in [["ru", "res://CHANGELOG.md"], ["en", "res://data/changelog/en.md"], ["pl", "res://data/changelog/pl.md"]]:
		Locale.set_language(pair[0])
		eq(ChangelogView.path_for_language(), pair[1], pair[0])
	Locale.set_language("en")
	var re := RegEx.create_from_string("(?m)^## .*$")
	var versions := re.search_all(FileAccess.get_file_as_string("res://CHANGELOG.md")).map(func(m): return m.get_string())
	for code in Locale.LANGS:
		if code != "ru":
			var other := re.search_all(FileAccess.get_file_as_string("res://data/changelog/%s.md" % code)).map(func(m): return m.get_string())
			eq(other, versions, code + ": every version translated")
	check(FileAccess.get_file_as_string("res://export_presets.cfg").contains("data/changelog/*.md"), "translations in the web build")


func test_web_build_is_an_installable_app() -> void:
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	check(cfg.contains("progressive_web_app/enabled=true"), "PWA on")
	for s in [144, 180, 512]:
		check(FileAccess.file_exists("res://icons/icon_%d.png" % s), "icon %d" % s)
		check(cfg.contains("icon_%dx%d=\"res://icons/icon_%d.png\"" % [s, s, s]), "manifest icon %d" % s)
