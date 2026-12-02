class_name LadderView
extends Control
## The server's public ladder of the active game (`ladder {pack, format, mode, offset}`, server/README.md):
## the tabs Ranked and Arena (Ranked: Standard or Wild in a version with both, as the queue), the player's
## own place on top, a page of 50 rows (the page around the player first; Previous and Next page through)
## with his row lit, and the Top 100 (Ranked: the Top 100 Legend). Everyone appears by his tag. The Arena's
## rows with fewer than min_runs finished runs have no place yet: they come last, under their own heading.

signal back

const MODES := [["ranked", "Ranked"], ["arena", "Arena"]]
const ROW_W := 1020.0

var link: ServerLink
var mode := "ranked"  # "ranked" or "arena"
var view := "page"  # "page" (the ladder, a page at a time) or "top" (the Top 100)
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
	var t := Palette.label(tr("Ladder"), 40, Palette.ATTACK)
	t.position = Vector2(120, 16)
	_body.add_child(t)
	var p := Packs.active()
	var sub := [p.title(Settings.language()) if p else "", Versions.label(p) if p and p.version_id != "" else ""]
	if mode == "ranked" and str(data.get("season", "")) != "":
		sub.append(tr("Season %s") % str(data.season))
	var s := Palette.label("  ·  ".join(sub.filter(func(x): return x != "")), 18, Palette.MUTED)
	s.name = "Game"
	s.position = Vector2(122, 68)
	s.size = Vector2(1040, 26)
	s.clip_text = true
	_body.add_child(s)
	var row := HBoxContainer.new()
	row.position = Vector2(120, 100)
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	for spec in MODES:
		_toggle(row, tr(spec[1]), "Tab_" + spec[0], spec[0] == mode, show_mode.bind(spec[0]))
	var formats := CardDb.formats()
	if mode == "ranked" and formats.size() > 1:
		row.add_child(Control.new())  # (a gap)
		var now := ServerView.queue_format(formats, str(link.saved().get("format", "")))
		for f in formats:
			_toggle(row, tr("Standard") if f == "standard" else tr("Wild"), "Format_" + f, f == now, func():
				link.remember({"format": f})  # (the lobby's choice too)
				ask())
	var views := HBoxContainer.new()
	views.position = Vector2(760, 100)
	views.size = Vector2(400, 46)
	views.alignment = BoxContainer.ALIGNMENT_END
	views.add_theme_constant_override("separation", 8)
	_body.add_child(views)
	_toggle(views, tr("Ladder"), "View_page", view == "page", func():
		view = "page"
		_build())
	_toggle(views, tr("Top 100 Legend") if mode == "ranked" else tr("Top 100"), "View_top", view == "top", func():
		view = "top"
		_build())
	var me_l := Palette.label(my_place_text(), 22, Palette.SELECTED)
	me_l.name = "MyPlace"
	me_l.position = Vector2(122, 154)
	me_l.size = Vector2(1040, 30)
	me_l.clip_text = true
	_body.add_child(me_l)
	var panel := Panel.new()
	panel.position = Vector2(110, 190)
	panel.size = Vector2(1060, 456)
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
	var bk := Palette.button(tr("Back"), "Back")
	bk.position = Vector2(150, 656)  # (right of the friends button, bottom left)
	bk.custom_minimum_size = Vector2(200, 52)
	bk.pressed.connect(func(): back.emit())
	_body.add_child(bk)
	if view == "page" and not data.is_empty():
		_paging()


func _toggle(parent: Control, text: String, node_name: String, on: bool, fn: Callable) -> void:
	var b := Palette.button(text, node_name)
	b.custom_minimum_size = Vector2(150, 46)
	b.modulate = Color.WHITE if on else Color(0.65, 0.65, 0.65)
	if on:
		b.add_theme_color_override("font_color", Palette.ATTACK)
	b.pressed.connect(fn)
	parent.add_child(b)


## The player's own place: his row's, or why he has none yet.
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
		return place + "  ·  " + ServerView.rank_text(me)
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


func _fill(list: VBoxContainer) -> void:
	if error != "":
		_note(list, error, "Error")
		return
	if data.is_empty():
		_note(list, tr("Loading…"), "Loading")
		return
	var rows: Array = data.get("top", []) if view == "top" else data.get("list", [])
	rows = rows.filter(func(r): return r is Dictionary)
	if rows.is_empty():
		_note(list, tr("No Legend players yet") if view == "top" and mode == "ranked" else tr("No one on this ladder yet"), "Empty")
	var unranked := false
	for r: Dictionary in rows:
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


## One player: his place, tag and rank (ranked: the emblem, "Legend 12" or "Rank 5 · stars 2 of 4"), or his
## Arena numbers; the player's own row is lit.
func _row(r: Dictionary) -> Control:
	var tag := str(r.get("tag", ""))
	var mine := tag == link.my_tag()
	var row := PanelContainer.new()
	row.name = "Row_" + tag.validate_node_name()
	row.set_meta("mine", mine)
	var st := Palette.box(Color(0.35, 0.24, 0.06, 0.92) if mine else Color(0.09, 0.06, 0.04, 0.85), 8,
		Palette.SELECTED if mine else Color("6b5320", 0.6), 2 if mine else 1)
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
		var e := ServerView.RankEmblem.new()
		e.rank = r
		e.custom_minimum_size = Vector2(44, 44)
		h.add_child(e)
		var gap := Control.new()
		gap.custom_minimum_size.x = 8
		h.add_child(gap)
		var l := Palette.label(ServerView.rank_text(r), 18, Palette.SELECTED if mine else Palette.TEXT)
		l.name = "Rank"
		l.custom_minimum_size = Vector2(cols[2][1] - 60, 44)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(l)
	return row


static func _avg(v: Variant) -> String:
	return "%.2f" % float(v) if v is float or v is int else "—"


## Previous and Next page (50 rows a page), the rows shown, and back to the player's own page.
func _paging() -> void:
	var total := int(data.get("total", 0))
	var per := maxi(1, int(data.get("page", 50)))
	var at := int(data.get("offset", 0))
	var row := HBoxContainer.new()
	row.position = Vector2(380, 656)
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var prev := Palette.button(tr("Previous page"), "Prev")
	prev.disabled = at <= 0
	prev.pressed.connect(func(): ask(maxi(0, at - per)))
	row.add_child(prev)
	var shown := Palette.label(tr("Rows %d–%d of %d") % [mini(at + 1, total), mini(at + per, total), total] if total > 0 else "", 18)
	shown.name = "Shown"
	shown.custom_minimum_size = Vector2(200, 52)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(shown)
	var next := Palette.button(tr("Next page"), "Next")
	next.disabled = at + per >= total
	next.pressed.connect(func(): ask(at + per))
	row.add_child(next)
	var mine := Palette.button(tr("My place"), "MyPage")
	mine.disabled = not data.get("me") is Dictionary
	mine.pressed.connect(func(): ask())
	row.add_child(mine)
	for b in [prev, next, mine]:
		b.custom_minimum_size = Vector2(170, 52)
