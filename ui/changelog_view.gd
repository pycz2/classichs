class_name ChangelogView
extends Control
## The game's change history (CHANGELOG.md) in a window, 10 versions a page: it opens at the
## newest ones, Next goes to older versions, Back to newer ones.

const PATH := "res://CHANGELOG.md"  # the original (Russian)
const TRANSLATED := "res://data/changelog/%s.md"
const PER_PAGE := 10


## The change history in the interface language (the original if there is no translation).
static func path_for_language() -> String:
	var code := TranslationServer.get_locale()
	var path := TRANSLATED % code
	return path if code != "ru" and FileAccess.file_exists(path) else PATH
const HEADING_SIZES := [30, 24, 20]

var _pages: Array
var _page := 0
var _text: RichTextLabel
var _count: Label
var _next: Button
var _back: Button


func _ready() -> void:
	name = "ChangelogView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var md := FileAccess.get_file_as_string(path_for_language())
	_pages = pages(md)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	var style := Palette.frame(Color(0.11, 0.075, 0.045, 0.96), 14, true)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140
	panel.offset_right = -140
	panel.offset_top = 40
	panel.offset_bottom = -40
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Palette.label(title_of(md), 28, Palette.ATTACK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _icon_button("close", tr("Close"), "Close")
	close.pressed.connect(queue_free)
	head.add_child(close)
	_text = RichTextLabel.new()
	_text.name = "Text"
	_text.bbcode_enabled = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("normal_font_size", 17)
	_text.add_theme_constant_override("line_separation", 3)
	box.add_child(_text)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 18)
	box.add_child(foot)
	_back = _icon_button("prev", tr("Newer versions"), "Back")
	_back.pressed.connect(_turn.bind(-1))
	foot.add_child(_back)
	_count = Palette.label("", 18, Palette.MUTED)
	foot.add_child(_count)
	_next = _icon_button("next", tr("Older versions"), "Next")
	_next.pressed.connect(_turn.bind(1))
	foot.add_child(_next)
	_show()


func _turn(by: int) -> void:
	_page = clampi(_page + by, 0, _pages.size() - 1)
	_show()


func _show() -> void:
	var page: Array = _pages[_page] if _pages else []
	_text.text = ("\n[hr color=#%s]\n" % Palette.MUTED.to_html(false)).join(page.map(to_bbcode))
	_text.scroll_to_line(0)
	_count.text = "%d / %d" % [_page + 1, maxi(1, _pages.size())]
	_back.disabled = _page == 0
	_next.disabled = _page >= _pages.size() - 1


## An icon button with its tooltip (contract 1: Icons.button); a text button until Icons has it.
static func _icon_button(kind: String, tip: String, node_name: String) -> Button:
	var b: Button
	var icons: Script = Icons
	if Icons.new().has_method("button"):
		b = icons.call("button", kind, tip)
	else:
		b = Palette.button(tip)
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 16)
	b.name = node_name
	b.tooltip_text = tip
	return b


## The history's versions ("## " sections, newest first), PER_PAGE to a page; a version with
## nothing under it (an empty Unreleased) is left out.
static func pages(md: String) -> Array:
	var versions := []
	for part in ("\n" + md).split("\n## ").slice(1):
		var lines := part.strip_edges().split("\n", true, 1)
		if lines.size() > 1 and lines[1].strip_edges() != "":
			versions.append("## " + part.strip_edges())
	var out := []
	for i in range(0, versions.size(), PER_PAGE):
		out.append(versions.slice(i, i + PER_PAGE))
	return out


## The history's title: its "# " line.
static func title_of(md: String) -> String:
	for line in md.split("\n"):
		if line.begins_with("# "):
			return line.substr(2).strip_edges()
	return ""


## The Markdown subset the changelog uses: headings, "- " lists, **bold**, `code`, links. A version's
## heading "## [x.y.z] - date" shows the version large and the date beside it.
static func to_bbcode(md: String) -> String:
	var link := RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)")
	var bold := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	var code := RegEx.create_from_string("`(.+?)`")
	var version := RegEx.create_from_string("^## \\[(.*?)\\](?: - (.*))?$")
	var out := PackedStringArray()
	var listing := false
	for line in md.split("\n", false):
		var v := version.search(line)
		if listing and not line.begins_with("- "):
			out.append("[/ul]")
			listing = false
		if v:
			out.append("[font_size=28][b][color=#%s]%s[/color][/b][/font_size]  [color=#%s]%s[/color]" % [
				Palette.ATTACK.to_html(false), v.get_string(1), Palette.MUTED.to_html(false), v.get_string(2)])
			continue
		line = link.sub(line, "$1", true).replace("[", "[lb]")
		line = code.sub(bold.sub(line, "[b]$1[/b]", true), "[code]$1[/code]", true)
		var level := 0
		while level < line.length() and line[level] == "#":
			level += 1
		if level > 0:
			line = "[font_size=%d][b]%s[/b][/font_size]" % [HEADING_SIZES[mini(level, 3) - 1], line.substr(level).strip_edges()]
		elif line.begins_with("- "):
			if not listing:
				out.append("[ul]")
				listing = true
			line = line.substr(2)
		out.append(line)
	if listing:
		out.append("[/ul]")
	return "\n".join(out)
