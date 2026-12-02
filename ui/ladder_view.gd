class_name LadderView
extends Control
## The Scoreboard: the server's public ladder of the active game (`ladder {pack, format, mode, offset}`,
## server/README.md). Tabs Ranked and Arena; under Ranked, Standard and Wild in a version with both (as the
## queue). The player's own place on top, a page of 50 rows (the page around the player first; Previous, Next,
## To the top and My place page through) with his row lit. Ranked is one list: the Legend players first under
## their heading, a marker where Legend ends, then the ranks (emblem, number, stars). Everyone appears by his
## tag. The Arena's rows with fewer than min_runs finished runs have no place yet: they come last, under their
## own heading.

signal back

const MODES := [["ranked", "Ranked"], ["arena", "Arena"]]
const ROW_W := 1020.0

var link: ServerLink
var mode := "ranked"  # "ranked" or "arena"
var data := {}  # the last `ladder` answer of this mode ({} while it comes)
var error := ""  # the server's refusal (a version without ranked, say)
var _body := Control.new()


func _ready() -> void:
	name = "LadderView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	Palette.backdrop(self, "library")
	_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_body)
	link.message.connect(_on_message)
	show_mode(mode)


func show_mode(m: String) -> void:
	mode = m
	ask()


## Asks for a page: offset -1 = the page around the player (the first one when he is not on the ladder).
func ask(offset := -1) -> void:
	var msg := link.with_pack({"t": "ladder", "mode": mode})
	var f := ServerView.queue_format(CardDb.formats(), str(link.saved().get("format", "")))
	if mode == "ranked" and f != "":
		msg["format"] = f
	if offset >= 0:
		msg["offset"] = offset
	link.send(msg)
	data = {}
	error = ""
	_build()


func _on_message(msg: Dictionary) -> void:
	match msg.get("t"):
		"ladder":
			if str(msg.get("mode", "ranked")) == mode:
				data = msg
				_build()
		"error":
			if str(msg.get("code", "")) in ["ladder", "format"]:
				error = tr(str(msg.get("text", msg.code)))  # (the known ones come translated: Social.SERVER_TEXTS)
				_build()


func _build() -> void:
	for c in _body.get_children():  # freed later: a pressed button may still be in its signal
		_body.remove_child(c)
		c.queue_free()
	var t := Palette.label(tr("Scoreboard"), 40, Palette.ATTACK)
	t.position = Vector2(120, 16)
	_body.add_child(t)
	var p := Packs.active()
	var sub := [p.title(Settings.language()) if p else "", Versions.label(p) if p and p.version_id != "" else ""]
	if mode == "ranked" and str(data.get("season", "")) != "":
		sub.append(tr("Season %s") % str(data.season))
	var s := Palette.label("  ·  ".join(sub.filter(func(x): return x != "")), 18, Palette.MUTED)
	s.name = "Game"
	s.position = Vector2(122, 66)
	s.size = Vector2(1040, 26)
	s.clip_text = true
	_body.add_child(s)
	var row := HBoxContainer.new()
	row.position = Vector2(120, 96)
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	for spec in MODES:
		_toggle(row, tr(spec[1]), spec[0], "Tab_" + spec[0], spec[0] == mode, show_mode.bind(spec[0]), Vector2(190, 48))
	var formats := CardDb.formats()
	if mode == "ranked" and formats.size() > 1:  # under Ranked
		var under := HBoxContainer.new()
		under.position = Vector2(134, 148)
		under.add_theme_constant_override("separation", 6)
		_body.add_child(under)
		var now := ServerView.queue_format(formats, str(link.saved().get("format", "")))
		for f in formats:
			_toggle(under, tr("Standard") if f == "standard" else tr("Wild"), f, "Format_" + f, f == now, func():
				link.remember({"format": f})  # (the lobby's choice too)
				ask(), Vector2(156, 38))
	var me_l := Palette.label(my_place_text(), 22, Palette.SELECTED)
	me_l.name = "MyPlace"
	me_l.position = Vector2(560, 100)
	me_l.size = Vector2(600, 40)
	me_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	me_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	me_l.clip_text = true
	me_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_body.add_child(me_l)
	var me = data.get("me")
	if mode == "ranked" and me is Dictionary:  # the own rank under the own place
		var b := RankBadge.new()
		b.name = "MyRank"
		b.rank = me
		b.with_name = true
		b.color = Palette.SELECTED
		b.custom_minimum_size.y = 34
		_body.add_child(b)
		b.position = Vector2(1160 - b.size.x, 148)
	var panel := Panel.new()
	panel.position = Vector2(110, 192)
	panel.size = Vector2(1060, 454)
	panel.add_theme_stylebox_override("panel", Palette.frame())
	_body.add_child(panel)
	_body.add_child(_header())
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(120, 236)
	scroll.size = Vector2(ROW_W + 20, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "Rows"
	list.custom_minimum_size.x = ROW_W
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	_fill(list)
	var mine := list.get_children().filter(func(c): return c.get_meta("mine", false))
	if not mine.is_empty():  # the player's row in sight (once the list is laid out)
		get_tree().process_frame.connect(func():
			if is_instance_valid(scroll) and is_instance_valid(mine[0]):
				scroll.ensure_control_visible(mine[0]), CONNECT_ONE_SHOT)
	var bk := Icons.button("back", "Back", 52)
	bk.name = "Back"
	bk.position = Vector2(150, 656)  # (right of the friends button, bottom left)
	bk.pressed.connect(func(): back.emit())
	_body.add_child(bk)
	_paging()


## A tab: its icon and its word, lit when chosen.
func _toggle(parent: Control, text: String, icon: String, node_name: String, on: bool, fn: Callable, sz: Vector2) -> void:
	var b := Palette.button(text, node_name)
	b.icon = Icons.texture(icon, int(sz.y * 0.62))
	b.custom_minimum_size = sz
	b.toggle_mode = true
	b.button_pressed = on
	b.modulate = Color.WHITE if on else Color(0.65, 0.65, 0.65)
	if on:
		b.add_theme_color_override("font_color", Palette.ATTACK)
	b.pressed.connect(fn)
	parent.add_child(b)


## The player's own place: his row's, or why he has none yet (ranked: his rank is drawn beside it).
func my_place_text() -> String:
	if data.is_empty():
		return ""
	var me = data.get("me")
	if not me is Dictionary:
		return tr("You are not on this ladder yet: play a ranked game") if mode == "ranked" else tr("You are not on this ladder yet: finish an Arena run")
	if me.get("place") == null:
		return tr("Not ranked yet: %d more runs to rank") % maxi(1, int(data.get("min_runs", 5)) - int(me.get("runs", 0)))
	var place := tr("Your place: %d") % int(me.place)
	if mode == "ranked":
		return place
	return place + "  ·  " + tr("Average wins") + " " + _avg(me.get("avg"))


func _columns() -> Array:
	if mode == "ranked":
		return [["Place", 110], ["Player", 420], ["Rank", 470]]
	return [["Place", 110], ["Player", 300], ["Average wins", 160], ["Best run", 140], ["12-win runs", 180], ["Runs", 100]]


func _header() -> Control:
	var h := HBoxContainer.new()
	h.name = "Columns"
	h.position = Vector2(132, 202)
	h.add_theme_constant_override("separation", 0)
	for c in _columns():
		var l := Palette.label(tr(c[0]), 16, Palette.MUTED)
		l.custom_minimum_size.x = c[1]
		l.clip_text = true
		h.add_child(l)
	return h


static func _legend(r: Dictionary) -> bool:
	return int(r.get("rank", 25)) == 0


func _fill(list: VBoxContainer) -> void:
	if error != "":
		_note(list, error, "Error")
		return
	if data.is_empty():
		_note(list, tr("Loading…"), "Loading")
		return
	var rows: Array = data.get("list", []).filter(func(r): return r is Dictionary)
	if rows.is_empty():
		_note(list, tr("No one on this ladder yet"), "Empty")
	var unranked := false
	for i in rows.size():
		var r: Dictionary = rows[i]
		if mode == "ranked" and _legend(r) and (i == 0 or not _legend(rows[i - 1])):
			_band(list, tr("Legend"), "LegendHead", Color("ff9f1a"))
		if mode == "ranked" and not _legend(r) and i > 0 and _legend(rows[i - 1]):
			_band(list, tr("Legend ends here: the ranks follow"), "LegendEnd", Palette.MUTED)
		if r.get("place") == null and not unranked:
			unranked = true
			var n := _note(list, tr("Not ranked yet: fewer than %d finished runs") % int(data.get("min_runs", 5)), "NotRanked")
			n.add_theme_color_override("font_color", Palette.ATTACK)
		list.add_child(_row(r))


func _note(list: Control, text: String, node_name: String) -> Label:
	var l := Palette.label(text, 18, Palette.MUTED)
	l.name = node_name
	l.custom_minimum_size = Vector2(ROW_W, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	list.add_child(l)
	return l


## A heading across the list: a line in the colour with the words in its middle (where Legend begins and ends).
func _band(list: Control, text: String, node_name: String, col: Color) -> void:
	var l := _note(list, text, node_name)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 20)
	l.draw.connect(func():
		var w := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40
		var y := l.size.y / 2.0
		l.draw_line(Vector2(20, y), Vector2((l.size.x - w) / 2.0, y), col, 2)
		l.draw_line(Vector2((l.size.x + w) / 2.0, y), Vector2(l.size.x - 20, y), col, 2))


## One player: his place, tag and rank (ranked: the emblem, the number or Legend's place, the stars), or his
## Arena numbers; the player's own row is lit, a Legend's has an orange edge.
func _row(r: Dictionary) -> Control:
	var tag := str(r.get("tag", ""))
	var mine := tag == link.my_tag()
	var row := PanelContainer.new()
	row.name = "Row_" + tag.validate_node_name()
	row.set_meta("mine", mine)
	var edge := Palette.SELECTED if mine else (Color("ff9f1a", 0.7) if mode == "ranked" and _legend(r) else Color("6b5320", 0.6))
	var st := Palette.box(Color(0.35, 0.24, 0.06, 0.92) if mine else Color(0.09, 0.06, 0.04, 0.85), 8, edge, 2 if mine else 1)
	st.content_margin_left = 12
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	row.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	row.add_child(h)
	var cols := _columns()
	var place = r.get("place")
	var cells: Array = [str(int(place)) if place != null else "—", tag]
	if mode == "arena":
		cells += [_avg(r.get("avg")), str(int(r.get("best", 0))), str(int(r.get("twelve", 0))), str(int(r.get("runs", 0)))]
	for i in cells.size():
		var l := Palette.label(cells[i], 20, Palette.SELECTED if mine else (Palette.ATTACK if i == 1 else Palette.TEXT))
		l.name = ["Place", "Tag", "Avg", "Best", "Twelve", "Runs"][i]
		l.custom_minimum_size = Vector2(cols[i][1] - 12 if i == 0 else cols[i][1] - (44 if i == 1 else 0), 44)
		if i == 1:  # the player's picture before the tag
			var av := Avatar.node(tag, 40, str(r.get("avatar", "")))
			av.custom_minimum_size.x = 44
			h.add_child(av)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		h.add_child(l)
	if mode == "ranked":
		var b := RankBadge.new()
		b.name = "Rank"
		b.rank = r
		b.color = Palette.SELECTED if mine else Palette.TEXT
		b.with_name = true
		b.max_width = cols[2][1] - 24.0
		b.custom_minimum_size.y = 40
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	return row


static func _avg(v: Variant) -> String:
	return "%.2f" % float(v) if v is float or v is int else "—"


## Previous and Next page (50 rows a page) and the rows shown, To the top (ranked: the Legend players) and
## back to the player's own page.
func _paging() -> void:
	var total := int(data.get("total", 0))
	var per := maxi(1, int(data.get("page", 50)))
	var at := int(data.get("offset", 0))
	var row := HBoxContainer.new()
	row.position = Vector2(380, 656)
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var prev := Icons.button("prev", "Previous page", 52)
	prev.name = "Prev"
	prev.disabled = data.is_empty() or at <= 0
	prev.pressed.connect(func(): ask(maxi(0, at - per)))
	row.add_child(prev)
	var shown := Palette.label(tr("Rows %d–%d of %d") % [mini(at + 1, total), mini(at + per, total), total] if total > 0 else "", 18)
	shown.name = "Shown"
	shown.custom_minimum_size = Vector2(220, 52)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(shown)
	var next := Icons.button("next", "Next page", 52)
	next.name = "Next"
	next.disabled = data.is_empty() or at + per >= total
	next.pressed.connect(func(): ask(at + per))
	row.add_child(next)
	row.add_child(Control.new())  # (a gap)
	var top := Icons.button("to_start", "To the top", 52)
	top.name = "ToTop"
	top.disabled = data.is_empty() or at <= 0
	top.pressed.connect(func(): ask(0))
	row.add_child(top)
	var mine := Icons.button("my_place", "My place", 52)
	mine.name = "MyPage"
	mine.disabled = not data.get("me") is Dictionary
	mine.pressed.connect(func(): ask())
	row.add_child(mine)
