class_name VersionsView
extends Control
## The Versions of a game with versions (docs/packs/format.md §13), the screen entering it opens (from the games
## library or a server's games): the versions by era, each era over its own background, each version with its date,
## what changed and a favourite star; a timeline pinned at the top shows them all in time. The list picks in one of
## three modes: play (Play this version, or a double click, enters the one chosen: a game of its own, its menu, decks
## and look; leaving it comes back here), compare (two versions in a ring: a third click drops the first chosen; Show
## the differences) and history (one version: Compare shows it and the next one). The differences: every card that
## differs between the two, as in the older on the left and as in the newer on the right, each drawn from its own
## version, the changed parts marked in red; then the cards added and removed; buttons move each end (history: the
## pair) one version. Favourites only narrows the list, the timeline and the moves to the favourite versions. Its
## long list of differences makes only the rows in view. Back leaves the differences for the Versions, a mode for
## play mode, and the Versions for where the game was chosen.

## Back from the Versions.
signal back
## Play this version: the version's view (main enters it as a game).
signal play(version: Pack)

const TIMELINE := Rect2(Vector2(36, 70), Vector2(1208, 74))
const LIST := Rect2(Vector2(36, 154), Vector2(1208, 478))
const PLAY_BAR_Y := 644.0  # the chosen version and Play this version, under the list
const DIFF := Rect2(Vector2(36, 196), Vector2(1208, 512))
const CARD := CardView.SIZE * 1.2
const HEAD_H := 46.0
const PAIR_H := 230.0  # two changed cards side by side in a row, each as in both versions
const CARDS_H := 222.0  # added or removed cards, PER_ROW in a row
const PER_ROW := 7
const PAIR_W := 596.0
const MARK := Color("ff3b30")
## The change filter's kinds (its menu's ids from 10 on): cards added, removed, or a field of Versions.FIELDS.
static var KINDS: Array = ["added", "removed"] + Versions.FIELDS.map(func(f): return f[0])

## The pack (the whole one, not a version of it).
var pack: Pack
## "choose" (the versions) or "compare" (the differences of two).
var page := "choose"
## How the list picks: "play" (the version to play), "compare" (two to compare), "history" (one, with the next).
var mode := "play"
## The version chosen to play (the last one played at first), and history mode's.
var chosen := ""
## Compare mode's two versions, in the order clicked (a third drops the first).
var picks: Array = []
## Only the favourite versions: in the list, on the timeline and when the comparison moves.
var only_favourites := false
## The versions compared (version views): the older, the newer.
var a: Pack
var b: Pack
var _views := {}  # version id -> its view (kept while the screen is open)
var _pics := {}  # era id -> its background, small (null: none)
var _diff := {}  # Versions.diff(a, b)
var _shown := {}  # the part of it the filters let through
var _class_on := {}  # the classes shown (none: every class)
var _kinds := {}  # the kinds of change shown (KINDS; none: every change)
var _query := ""
var _items: Array = []  # the list's rows: {kind: head | pairs | cards, y, h, …}
var _scroll: ScrollContainer
var _rows: Control
var _made := {}  # row index -> its node (only the rows in view)
var _list: ScrollContainer  # the versions
var _timeline: Timeline


func _ready() -> void:
	name = "Versions"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if chosen == "":
		chosen = Packs.version(pack)
	if page == "choose":
		show_list()


func _exit_tree() -> void:
	for v in _views.values():
		CardDb.forget(v)


## A version's view (the active game's own when it is the version played: its cards are loaded already).
func view(vid: String) -> Pack:
	if Packs.is_active(pack) and Packs.version(pack) == vid:
		return Packs.active()
	if not _views.has(vid):
		_views[vid] = pack.version_view(vid)
	return _views[vid]


## Every version id, oldest first.
func all_ids() -> Array:
	return pack.versions().map(func(v): return str(v.get("id", "")))


## The versions the list shows, oldest first: every one, or only the favourites.
func listed() -> Array:
	return Versions.favourites(pack) if only_favourites else all_ids()


## An icon button of the icon set (Icons.button: the icon, its tooltip and accessible name); until the set has
## it, a text button with the same tooltip.
static func tool(kind: String, tip: String, node_name: String) -> Button:
	var icons: GDScript = Icons
	var b: Button = icons.call("button", kind, tip) if icons.has_method("button") else Palette.button({"prev": "«", "next": "»"}.get(kind, tip))
	b.name = node_name
	b.tooltip_text = tip
	if b.text != "":  # (the stand-in: as wide as its words)
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 17)
	return b


## An icon of the icon set as a picture (Icons.texture); null until the set has it.
static func icon_texture(kind: String, side: int) -> Texture2D:
	var icons: GDScript = Icons
	return icons.call("texture", kind, side) if icons.has_method("texture") else null


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows = null
	_made = {}
	_list = null
	_timeline = null


## The background, a title, the tools at the right and Back.
func _base(title: String, tools: Array = []) -> void:
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	Palette.backdrop(self, "library")
	var t := Palette.label(title, 34, Palette.ATTACK)
	t.name = "Title"
	t.position = Vector2(LIST.position.x + 4, 14)
	t.size = Vector2(420, 48)
	t.clip_text = true
	add_child(t)
	var bar := HBoxContainer.new()
	bar.name = "Tools"
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.position = Vector2(LIST.position.x + 430, 14)
	bar.size = Vector2(LIST.size.x - 430, 46)
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	var back_b := tool("back", tr("Back"), "Back")
	back_b.pressed.connect(_back)
	for b in tools + [back_b]:
		bar.add_child(b)


func _back() -> void:
	if page == "compare":
		show_list()
	elif mode != "play":
		set_mode("play")
	else:
		back.emit()


## A toggle of the tools, shown on or off; pressing it calls flip (which turns the state over and rebuilds).
func _toggle(kind: String, tip: String, node_name: String, on: bool, flip: Callable) -> Button:
	var b := tool(kind, tip, node_name)
	b.toggle_mode = true
	b.button_pressed = on
	if on:  # (lit, so the mode or filter on is plain to see)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, Palette.box(Color(0.3, 0.22, 0.06, 0.96), 8, Palette.ATTACK, 2))
	b.pressed.connect(flip)
	return b


## Play, compare or history mode (compare starts with the version before the chosen one and it).
func set_mode(m: String) -> void:
	mode = m
	if m == "compare" and picks.is_empty():
		var ids := listed()
		var i := ids.find(chosen)
		if i > 0:
			picks = [ids[i - 1], chosen]
		elif i == 0 and ids.size() > 1:
			picks = [chosen, ids[1]]
	show_list()


## The versions by era over their eras' backgrounds, the timeline above them, and the mode's button under them.
func show_list() -> void:
	page = "choose"
	_clear()
	_base(tr("Versions"), [
		_toggle("star_full", tr("Favourites only"), "FavouritesOnly", only_favourites, func():
			only_favourites = not only_favourites
			show_list()),
		_toggle("compare", tr("Compare versions"), "Compare", mode == "compare", func():
			set_mode("play" if mode == "compare" else "compare")),
		_toggle("history", tr("History of changes"), "History", mode == "history", func():
			set_mode("play" if mode == "history" else "history"))])
	var ids := listed()
	var favs := Versions.favourites(pack)
	_timeline = Timeline.new()
	_timeline.name = "Timeline"
	_timeline.position = TIMELINE.position
	_timeline.size = TIMELINE.size
	_timeline.setup(pack, ids, favs)
	_timeline.span = mode == "compare"
	_timeline.picked.connect(func(vid):
		_picked(vid)
		var r: Control = _list.find_child("Version_" + vid, true, false)
		if r:
			_list.ensure_control_visible(r))
	_timeline.dragged.connect(_scroll_to_day)
	add_child(_timeline)
	var what := Palette.label("", 20, Palette.TEXT)
	what.name = "ChosenVersion"
	what.position = Vector2(160, PLAY_BAR_Y + 12)  # (right of the friends button in the corner)
	what.size = Vector2(LIST.end.x - 340 - 16 - 160, 32)
	what.clip_text = true
	add_child(what)
	var go := Palette.button({"play": tr("Play this version"), "compare": tr("Show the differences"), "history": tr("Compare")}[mode],
		{"play": "PlayVersion", "compare": "ShowDifferences", "history": "ComparePair"}[mode])
	go.position = Vector2(LIST.end.x - 340, PLAY_BAR_Y)
	go.custom_minimum_size = Vector2(340, 56)
	go.pressed.connect(_go)
	add_child(go)
	_list = ScrollContainer.new()
	_list.name = "VersionList"
	_list.position = LIST.position
	_list.size = LIST.size
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_list)
	var box := VBoxContainer.new()
	box.name = "Eras"
	box.add_theme_constant_override("separation", 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(box)
	var at: Control
	for era in Versions.eras(pack):
		var vs: Array = era.versions.filter(func(v): return ids.has(str(v.get("id", ""))))
		if vs.is_empty():
			continue
		var grid := _era_box(era, box)
		for v in vs:
			var row := VersionRow.new(pack, v)
			row.favourite = favs.has(row.id)
			row.pressed.connect(_picked.bind(row.id))
			row.star.pressed.connect(_favourite.bind(row))
			row.gui_input.connect(func(ev):  # a double click plays it
				if mode == "play" and ev is InputEventMouseButton and ev.double_click:
					play.emit(pack.version_view(row.id)))
			grid.add_child(row)
			if row.id == (chosen if mode != "compare" else str(picks[-1]) if not picks.is_empty() else ""):
				at = row
	if box.get_child_count() == 0:
		var none := Palette.label(tr("No favourite versions yet: press the star on a version to mark it"), 22, Palette.TEXT)
		none.name = "NoFavourites"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(LIST.size.x - 40, 0)
		box.add_child(none)
	_list.get_v_scroll_bar().value_changed.connect(func(_v): _update_window())
	box.resized.connect(_update_window)
	_marks()
	if at:  # the chosen one in view
		_list.ensure_control_visible.call_deferred(at)
	_update_window.call_deferred()


## An era's block: its name and dates over its own background; the grid its versions go into.
func _era_box(era: Dictionary, box: VBoxContainer) -> GridContainer:
	var panel := PanelContainer.new()
	panel.name = "EraBox_" + era.id
	panel.clip_contents = true
	panel.add_theme_stylebox_override("panel", Palette.box(Color(0.08, 0.06, 0.04, 0.9), 12, Color("6b5320"), 1))
	box.add_child(panel)
	var pic := TextureRect.new()
	pic.name = "EraPicture"
	pic.texture = era_picture(era)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.modulate = Color(0.62, 0.58, 0.55)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(pic)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var name_l := Palette.label(era.name, 26, Palette.ATTACK)
	name_l.name = "Era_" + era.id
	head.add_child(name_l)
	var dates := Palette.label(era.from if era.from == era.to else "%s – %s" % [era.from, era.to], 16, Palette.TEXT)
	dates.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(dates)
	col.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	return grid


## An era's own background: the menu picture its versions have in the game (from the pack and its media), made
## small; null without one.
func era_picture(era: Dictionary) -> Texture2D:
	if not _pics.has(era.id):
		var v := view(str(era.versions[-1].get("id", "")))
		var f := v.find("ui", "menu", Pack.IMAGE_EXT) if v else ""
		var img := v.image(f) if f != "" else null
		if img and img.get_width() > 640:
			img.resize(640, int(640.0 * img.get_height() / img.get_width()))
		_pics[era.id] = ImageTexture.create_from_image(img) if img else null
	return _pics[era.id]


func _picked(vid: String) -> void:
	if mode == "compare":
		if picks.has(vid):
			picks.erase(vid)
		else:
			picks.append(vid)
			if picks.size() > 2:
				picks.pop_front()
	else:
		chosen = vid
	_marks()


## Compare mode's versions, the older first.
func pair() -> Array:
	var ids := all_ids()
	var p := picks.duplicate()
	p.sort_custom(func(x, y): return ids.find(x) < ids.find(y))
	return p


## The rows, the timeline and the line under the list show what is chosen now.
func _marks() -> void:
	var on: Array = picks if mode == "compare" else [chosen]
	for r in find_children("Version_*", "Button", true, false):
		r.chosen = on.has(r.id)
		r.queue_redraw()
	_timeline.marks = on
	_timeline.queue_redraw()
	var what := find_child("ChosenVersion", false, false) as Label
	var go: Button = get_node_or_null(NodePath({"play": "PlayVersion", "compare": "ShowDifferences", "history": "ComparePair"}[mode]))
	match mode:
		"compare":
			var p := pair()
			what.text = tr("Pick two versions") if p.is_empty() else "%s  »  %s" % [Versions.label(pack, p[0]),
				Versions.label(pack, p[1]) if p.size() > 1 else "…"]
			go.disabled = p.size() < 2
		"history":
			var ids := listed()
			what.text = Versions.label(pack, chosen)
			go.disabled = ids.find(chosen) < 0 or ids.find(chosen) >= ids.size() - 1
		_:
			what.text = Versions.label(pack, chosen)
	what.tooltip_text = what.text


## The mode's button: play the chosen version, show the differences of the two, or of the chosen one and the next
## (with every filter off).
func _go() -> void:
	_class_on = {}
	_kinds = {}
	_query = ""
	match mode:
		"compare":
			var p := pair()
			if p.size() == 2:
				compare(view(p[0]), view(p[1]))
		"history":
			var ids := listed()
			var i := ids.find(chosen)
			if i >= 0 and i < ids.size() - 1:
				compare(view(ids[i]), view(ids[i + 1]))
		_:
			play.emit(pack.version_view(chosen))


func _favourite(row: VersionRow) -> void:
	row.favourite = not row.favourite
	Versions.set_favourite(pack, row.id, row.favourite)
	if only_favourites:
		show_list()
		return
	_timeline.setup(pack, listed(), Versions.favourites(pack))
	_timeline.queue_redraw()


## The timeline's window: the days of the versions the list shows now.
func _update_window() -> void:
	if _list == null or _timeline == null or not _list.is_inside_tree():
		return
	var top := (_list.get_child(0) as Control).global_position.y  # (measured from the list's top: a scroll moves
	var days := []  # the rows only at the next layout)
	for r in _list.find_children("Version_*", "Button", true, false):
		var y: float = r.global_position.y - top
		if y + r.size.y > _list.scroll_vertical and y < _list.scroll_vertical + _list.size.y:
			days.append(Timeline.day(r.date))
	_timeline.window = Vector2(days.min(), days.max()) if not days.is_empty() else Vector2(-1, -1)
	_timeline.queue_redraw()


## Dragging the timeline's window: the list scrolls to the first version from that day on (its era's name in view).
func _scroll_to_day(t: float) -> void:
	var rows := _list.find_children("Version_*", "Button", true, false)
	if rows.is_empty():
		return
	var to: Control = rows[-1]
	for r in rows:
		if Timeline.day(r.date) >= t:
			to = r
			break
	_list.scroll_vertical = int(to.global_position.y - (_list.get_child(0) as Control).global_position.y - 50)
	_update_window()


## Every card that differs between version views x (the older) and y.
func compare(x: Pack, y: Pack) -> void:
	a = x
	b = y
	page = "compare"
	_diff = Versions.diff(a, b)
	_clear()
	_base(tr("History of changes") if mode == "history" else tr("Compare versions"))
	var ends := HBoxContainer.new()
	ends.name = "Ends"
	ends.position = Vector2(DIFF.position.x, 74)
	ends.size = Vector2(DIFF.size.x, 54)
	ends.add_theme_constant_override("separation", 10)
	add_child(ends)
	var moves := [["FromEarlier", "prev", tr("Older version: one earlier"), 0, -1], ["FromLater", "next", tr("Older version: one later"), 0, 1],
		["ToEarlier", "prev", tr("Newer version: one earlier"), 1, -1], ["ToLater", "next", tr("Newer version: one later"), 1, 1]]
	if mode == "history":
		moves = [["PairEarlier", "prev", tr("Previous pair"), 0, -1], ["PairLater", "next", tr("Next pair"), 1, 1]]
	var half := moves.size() / 2
	for k in moves.size() + 3:
		if k == half or k == half + 2:  # the two versions, an arrow between them
			var side: Pack = a if k == half else b
			var l := Palette.label(Versions.label(pack, side.version_id) if side.version_id != "" else side.title(), 18, Palette.TEXT)
			l.name = "From" if k == half else "To"
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.tooltip_text = l.text
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			ends.add_child(l)
		elif k == half + 1:
			var arrow := Palette.label("»", 30, Palette.ATTACK)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ends.add_child(arrow)
		else:
			var m: Array = moves[k if k < half else k - 3]
			var btn := tool(m[1], m[2], m[0])
			btn.disabled = not can_move(m[3], m[4])
			btn.pressed.connect(move.bind(m[3], m[4]))
			ends.add_child(btn)
	var filters := HBoxContainer.new()
	filters.position = Vector2(DIFF.position.x, 138)
	filters.size = Vector2(DIFF.size.x, 46)
	filters.add_theme_constant_override("separation", 8)
	add_child(filters)
	filters.add_child(_kind_filter())
	var classes := {}
	for e in _diff.changed + _diff.added + _diff.removed:
		for s in ["a", "b"]:
			for c in _classes(e.get(s, {})):
				classes[c] = (b if s == "b" else a).text(["classes", c])
	for c in _class_on:
		classes.get_or_add(c, b.text(["classes", c]))
	var cls_ids := classes.keys()
	cls_ids.sort_custom(func(m, n): return str(classes[m]) < str(classes[n]))
	var crests := HBoxContainer.new()
	crests.name = "ClassFilter"
	crests.add_theme_constant_override("separation", 4)
	filters.add_child(crests)
	for c in cls_ids:
		crests.add_child(_crest(str(c), str(classes[c]) if str(classes[c]) != "" else str(c).capitalize()))
	var search := LineEdit.new()
	search.name = "Search"
	search.placeholder_text = tr("Search")
	search.text = _query
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.clear_button_enabled = true
	search.text_changed.connect(func(t):
		_query = t
		_refill())
	filters.add_child(search)
	var summary := Palette.label(tr("%d changed, %d added, %d removed") % [_diff.changed.size(), _diff.added.size(), _diff.removed.size()], 17)
	summary.name = "Summary"
	summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	filters.add_child(summary)
	_scroll = ScrollContainer.new()
	_scroll.name = "DiffList"
	_scroll.position = DIFF.position
	_scroll.size = DIFF.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_rows = Control.new()
	_rows.name = "Rows"
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_rows)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v): _fill_rows())
	_scroll.resized.connect(_fill_rows)
	_refill()


## The versions the comparison moves through: the list's (only the favourites when both ends are), else every one.
func _moves_ids() -> Array:
	var ids := listed()
	return ids if ids.has(a.version_id) and ids.has(b.version_id) else all_ids()


## Whether an end of the comparison (side 0 the older, 1 the newer; history mode: the pair) can move a version
## earlier (step -1) or later (1): the two stay apart, within the first and the last version.
func can_move(side: int, step: int) -> bool:
	var ids := _moves_ids()
	var i := ids.find(a.version_id)
	var j := ids.find(b.version_id)
	if i < 0 or j < 0:
		return false
	if mode == "history":
		i += step
		j += step
	elif side == 0:
		i += step
	else:
		j += step
	return i >= 0 and j < ids.size() and i < j


## Moves an end of the comparison (history mode: the pair) one version; the filters stay.
func move(side: int, step: int) -> void:
	if not can_move(side, step):
		return
	var ids := _moves_ids()
	var i := ids.find(a.version_id)
	var j := ids.find(b.version_id)
	if mode == "history" or side == 0:
		i += step
	if mode == "history" or side == 1:
		j += step
	compare(view(ids[i]), view(ids[j]))


## The kinds of change shown: a menu of checkboxes (any of them), with All changes and Gameplay changes only.
func _kind_filter() -> MenuButton:
	var kinds := MenuButton.new()
	kinds.name = "FieldFilter"
	kinds.flat = false
	kinds.custom_minimum_size = Vector2(230, 46)
	kinds.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kinds.tooltip_text = tr("Changes")
	var menu := kinds.get_popup()
	menu.hide_on_checkable_item_selection = false
	menu.add_theme_icon_override("unchecked", _empty_box(false))  # (Godot's own is dark on the dark panel)
	menu.add_theme_icon_override("radio_unchecked", _empty_box(true))
	menu.add_radio_check_item(tr("All changes"), 0)
	menu.add_radio_check_item(tr("Gameplay changes only"), 1)
	menu.add_separator()
	for k in KINDS.size():
		menu.add_check_item(_kind_name(KINDS[k]), 10 + k)
	menu.id_pressed.connect(func(id):
		if id == 0:
			_kinds = {}
		elif id == 1:
			_kinds = {}
			for k in Versions.GAMEPLAY:
				_kinds[k] = true
		elif _kinds.has(KINDS[id - 10]):
			_kinds.erase(KINDS[id - 10])
		else:
			_kinds[KINDS[id - 10]] = true
		_show_kinds(kinds)
		_refill())
	_show_kinds(kinds)
	return kinds


## An unchecked box (round: a radio's), outlined so it shows on the dark menu.
static func _empty_box(round: bool) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var edge := Palette.ui(Palette.MUTED)
	for y in 16:
		for x in 16:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Vector2(8, 8)) - 6.5 if round else maxf(absf(p.x - 8), absf(p.y - 8)) - 6.5
			img.set_pixel(x, y, Color(edge, clampf(1.0 - absf(d + 0.5), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _show_kinds(kinds: MenuButton) -> void:
	var gameplay := _kinds.size() == Versions.GAMEPLAY.size() and Versions.GAMEPLAY.all(func(k): return _kinds.has(k))
	var menu := kinds.get_popup()
	menu.set_item_checked(menu.get_item_index(0), _kinds.is_empty())
	menu.set_item_checked(menu.get_item_index(1), gameplay)
	for k in KINDS.size():
		menu.set_item_checked(menu.get_item_index(10 + k), _kinds.has(KINDS[k]))
	kinds.text = tr("All changes") if _kinds.is_empty() else tr("Gameplay changes only") if gameplay else ", ".join(
		KINDS.filter(func(k): return _kinds.has(k)).map(_kind_name))


func _kind_name(k: String) -> String:
	return {"added": tr("Added"), "removed": tr("Removed")}.get(k, tr(_field_name(k)))


## A class's crest in the class filter: pressing shows that class's cards (several: each of them).
func _crest(cls: String, title: String) -> Button:
	var c := Button.new()
	c.name = "Class_" + cls
	c.toggle_mode = true
	c.button_pressed = _class_on.has(cls)
	c.custom_minimum_size = Vector2(44, 44)
	c.tooltip_text = title
	c.focus_mode = Control.FOCUS_NONE
	if cls in Icons.CLASSES or Decks.hero(cls) != "":
		Icons.attach(c, cls, 34)
	else:
		c.text = title.left(2)
	c.toggled.connect(func(on):
		if on:
			_class_on[cls] = true
		else:
			_class_on.erase(cls)
		_dim_crests()
		_refill())
	c.ready.connect(_dim_crests)
	return c


## With some classes chosen, the others' crests are dimmed.
func _dim_crests() -> void:
	for c in find_children("Class_*", "Button", true, false):
		c.modulate.a = 1.0 if _class_on.is_empty() or _class_on.has(str(c.name).trim_prefix("Class_")) else 0.4


## The diff as the filters show it: {changed, added, removed}.
func shown() -> Dictionary:
	return _shown


static func _classes(c: Dictionary) -> Array:
	if c.is_empty():
		return []
	return c.get("classes") if c.get("classes") is Array else [str(c.get("class", "NEUTRAL"))]


static func _field_name(f: String) -> String:
	for x in Versions.FIELDS:
		if x[0] == f:
			return x[1]
	return f


## Filters the diff and lays out its rows anew (from the top).
func _refill() -> void:
	var q := _query.strip_edges().to_lower()
	var ok := func(e: Dictionary) -> bool:
		for s in ["a", "b"]:
			var c: Dictionary = e.get(s, {})
			if not c.is_empty() and (_class_on.is_empty() or _classes(c).any(func(x): return _class_on.has(x))) and (q == "" or str(c.name).to_lower().contains(q)):
				return true
		return false
	var want := func(k: String) -> bool: return _kinds.is_empty() or _kinds.has(k)
	_shown = {
		"changed": _diff.changed.filter(func(e): return e.fields.any(want) and ok.call(e)),
		"added": _diff.added.filter(func(e): return want.call("added") and ok.call(e)),
		"removed": _diff.removed.filter(func(e): return want.call("removed") and ok.call(e))}
	_items = []
	if not _shown.changed.is_empty():
		_add({"kind": "head", "text": tr("Changed: %d") % _shown.changed.size()}, HEAD_H)
		for i in range(0, _shown.changed.size(), 2):
			_add({"kind": "pairs", "entries": _shown.changed.slice(i, i + 2)}, PAIR_H)
	for s in [["added", tr("Added: %d"), "b"], ["removed", tr("Removed: %d"), "a"]]:
		var list: Array = _shown[s[0]]
		if not list.is_empty():
			_add({"kind": "head", "text": s[1] % list.size()}, HEAD_H)
			for i in range(0, list.size(), PER_ROW):
				_add({"kind": "cards", "entries": list.slice(i, i + PER_ROW), "side": s[2], "what": s[0].capitalize()}, CARDS_H)
	if _items.is_empty():
		_add({"kind": "head", "text": tr("The cards of these versions are the same") if _kinds.is_empty() and _class_on.is_empty() and q == "" else tr("Nothing found")}, HEAD_H)
	for n in _made.values():
		_rows.remove_child(n)
		n.queue_free()
	_made = {}
	_rows.custom_minimum_size = Vector2(DIFF.size.x - 16, _items[-1].y + _items[-1].h)
	_scroll.scroll_vertical = 0
	_fill_rows()


func _add(item: Dictionary, h: float) -> void:
	item.y = _items[-1].y + _items[-1].h if not _items.is_empty() else 0.0
	item.h = h
	_items.append(item)


## Makes the rows in view (and a little around them), frees the others.
func _fill_rows() -> void:
	if _rows == null:
		return
	var top := float(_scroll.scroll_vertical) - 250.0
	var bottom := float(_scroll.scroll_vertical) + _scroll.size.y + 250.0
	for i in _made.keys():
		if _items[i].y + _items[i].h < top or _items[i].y > bottom:
			_rows.remove_child(_made[i])
			_made[i].queue_free()
			_made.erase(i)
	for i in _items.size():  # ponytail: a scan of every row on each scroll; a binary search if lists grow to thousands
		var it: Dictionary = _items[i]
		if it.y + it.h >= top and it.y <= bottom and not _made.has(i):
			_made[i] = _make_row(i)


func _make_row(i: int) -> Control:
	var it: Dictionary = _items[i]
	var row := Control.new()
	row.name = "Row_%d" % i
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(0, it.y)
	row.size = Vector2(DIFF.size.x - 16, it.h)
	match it.kind:
		"head":
			var l := Palette.label(it.text, 24, Palette.ATTACK)
			l.position = Vector2(4, 8)
			row.add_child(l)
		"pairs":
			for k in it.entries.size():
				row.add_child(_pair(it.entries[k], Vector2(k * (PAIR_W + 12), 0)))
		"cards":
			for k in it.entries.size():
				var e: Dictionary = it.entries[k]
				var c := _card(e[it.side], a if it.side == "a" else b, [])
				c.name = "%s_%s" % [it.what, e.id]
				c.position = Vector2(k * (CARD.x + 26) + 6, 6)
				row.add_child(c)
	_rows.add_child(row)
	return row


## A changed card: as in the first version, an arrow, as in the second, and what changed.
func _pair(e: Dictionary, at: Vector2) -> Control:
	var p := Panel.new()
	p.name = "Change_" + e.id
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = at
	p.size = Vector2(PAIR_W, PAIR_H - 12)
	p.add_theme_stylebox_override("panel", Palette.box(Color(0.1, 0.07, 0.05, 0.85), 10, Color("6b5320"), 1))
	var old := _card(e.a, a, e.fields)
	old.name = "Old"
	old.position = Vector2(8, 7)
	p.add_child(old)
	var arrow := Palette.label("»", 30, Palette.ATTACK)
	arrow.position = Vector2(CARD.x + 12, CARD.y / 2.0 - 22)
	p.add_child(arrow)
	var new := _card(e.b, b, e.fields)
	new.name = "New"
	new.position = Vector2(CARD.x + 44, 7)
	p.add_child(new)
	var text := VBoxContainer.new()
	text.position = Vector2(CARD.x * 2 + 58, 10)
	text.size = Vector2(PAIR_W - CARD.x * 2 - 68, PAIR_H - 32)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(text)
	var name_l := Palette.label(str(e.b.name), 19, Palette.ATTACK)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(name_l)
	for f in e.fields:
		var line := Palette.label(_change(f, e.a, e.b), 17, Color("ff8a80"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(line)
	return p


## "Cost: 4 » 5"; a change of words or looks: its name.
func _change(f: String, x: Dictionary, y: Dictionary) -> String:
	var what := tr(_field_name(f))
	if f in ["cost", "attack", "health", "durability"]:
		var n := func(v): return "—" if v == null else str(int(v))
		return "%s: %s » %s" % [what, n.call(x.get(f)), n.call(y.get(f))]
	return what


## A card as its version has it, with the fields that changed marked.
func _card(c: Dictionary, version: Pack, fields: Array) -> CardView:
	var v := CardView.make(str(c.id), CARD.x / CardView.SIZE.x)
	v.pack = version
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if c.get("art") is String:
		v.art_id = c.art
	var m := Marks.new()
	m.fields = fields
	m.size = v.size
	v.add_child(m)
	return v


## A five-pointed star (the favourite mark): filled, or its outline (brighter when hot).
static func star(ci: CanvasItem, at: Vector2, r: float, filled: bool, hot := false) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(at + Vector2.from_angle(-PI / 2 + i * PI / 5) * (r if i % 2 == 0 else r * 0.45))
	var gold := Palette.ui(Icons.GOLD)
	if filled:
		ci.draw_colored_polygon(pts, gold)
	pts.append(pts[0])
	ci.draw_polyline(pts, gold if filled or hot else Color(gold, 0.7), 2.0, true)


## Red rings over the parts of a card that changed (on the card's own 120x170 drawing, scaled).
class Marks:
	extends Control
	var fields: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var k := size.x / CardView.SIZE.x
		var w := 2.5 * k
		var fill := Color(VersionsView.MARK, 0.16)
		for f in fields:
			match f:
				"cost":
					_ring(Vector2(17, 17) * k, 17 * k, w, fill)
				"attack":
					_ring(CardLayout.ATTACK_AT * k, 17 * k, w, fill)
				"health", "durability":
					_ring(CardLayout.HEALTH_AT * k, 17 * k, w, fill)
				"rarity":
					_ring(Vector2(60, 104.5) * k, 7 * k, w, fill)
				"name":
					_box(Rect2(CardLayout.NAME_BOX.position * k, CardLayout.NAME_BOX.size * k).grow(1.5 * k), w, fill)
				"text", "keywords", "effect":
					_box(Rect2(CardLayout.TEXT_BOX.position * k, CardLayout.TEXT_BOX.size * k).grow(2 * k), w, fill)
				"race":
					_box(Rect2(Vector2(28, 156) * k, Vector2(64, 14) * k), w, fill)
				"art":
					_box(Rect2(Vector2(16, 6) * k, Vector2(88, 86) * k), w, fill)
				"class":
					_box(Rect2(Vector2.ZERO, size).grow(-1.5 * k), w, Color.TRANSPARENT)

	func _ring(at: Vector2, r: float, w: float, fill: Color) -> void:
		draw_circle(at, r, fill)
		draw_arc(at, r, 0, TAU, 32, VersionsView.MARK, w, true)

	func _box(r: Rect2, w: float, fill: Color) -> void:
		var s := Palette.raw_box(fill, int(6 * size.x / CardView.SIZE.x), VersionsView.MARK, int(ceil(w)))
		draw_style_box(s, r)


## The timeline pinned above the list: from the first version's date to the last one's, a dot per version (the
## favourites gold, the ones the list leaves out faint); the chosen version, or compare mode's two and the time
## between them; a window over the versions the list shows now. A click on a dot picks it (hover: its name and
## date); dragging the window scrolls the list.
class Timeline:
	extends Control
	signal picked(vid: String)
	## The window dragged: its left edge is at this day now.
	signal dragged(t: float)
	const PAD := 22.0
	const HIT := 9.0
	## [{id, t (days since 1970), label, on (in the list), fav}], oldest first.
	var dots: Array = []
	## The chosen version ids (one, or compare mode's two).
	var marks: Array = []
	## Compare mode: the time between the two marks shaded.
	var span := false
	## The days of the versions the list shows (from, to); x < 0: none.
	var window := Vector2(-1, -1)
	var _t0 := 0.0
	var _t1 := 1.0
	var _drag := -1.0  # where in the window it is held (px); -1: not dragged

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = " "  # (so _get_tooltip is asked)

	func setup(p: Pack, listed: Array, favs: Array) -> void:
		dots = p.versions().map(func(v):
			var id := str(v.get("id", ""))
			return {"id": id, "t": day(str(v.get("date", ""))), "label": Versions.label(p, id), "on": listed.has(id), "fav": favs.has(id)})
		if not dots.is_empty():
			_t0 = dots[0].t
			_t1 = maxf(dots[-1].t, _t0 + 1.0)

	static func day(date: String) -> float:
		return Time.get_unix_time_from_datetime_string(date) / 86400.0 if date != "" else 0.0

	func x_of(t: float) -> float:
		return PAD + (t - _t0) / (_t1 - _t0) * (size.x - PAD * 2)

	func t_of(x: float) -> float:
		return _t0 + (x - PAD) / (size.x - PAD * 2) * (_t1 - _t0)

	## Where each dot is: dots close together stack upwards.
	func places() -> Array:
		var out := []
		var level := 0
		for d in dots:
			var x := x_of(d.t)
			level = level + 1 if not out.is_empty() and x - out[-1].x < 7.0 else 0
			out.append(Vector2(x, size.y * 0.58 - level * 7.0))
		return out

	## The dot under a point (within HIT), only the list's when only: -1 for none.
	func at(pos: Vector2, only := true) -> int:
		var best := -1
		var places := places()
		for i in dots.size():
			var dist: float = places[i].distance_to(pos)
			if dist <= HIT and (not only or dots[i].on) and (best < 0 or dist < places[best].distance_to(pos)):
				best = i
		return best

	func window_rect() -> Rect2:
		if window.x < 0:
			return Rect2()
		var x0 := x_of(window.x) - 8.0
		return Rect2(x0, 6, x_of(window.y) + 8.0 - x0, size.y - 12)

	func _get_tooltip(pos: Vector2) -> String:
		var i := at(pos, false)
		return dots[i].label if i >= 0 else ""

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_drag = -1.0
			if ev.pressed:
				var i := at(ev.position)
				if i >= 0:
					Sound.play("click")
					picked.emit(dots[i].id)
				elif window_rect().has_point(ev.position):
					_drag = ev.position.x - window_rect().position.x
			accept_event()
		elif ev is InputEventMouseMotion and _drag >= 0.0:
			dragged.emit(t_of(ev.position.x - _drag + 8.0))
			accept_event()

	func _draw() -> void:
		draw_style_box(Palette.box(Color(0.07, 0.05, 0.035, 0.88), 10, Color("6b5320"), 1), Rect2(Vector2.ZERO, size))
		var font := get_theme_font("font", "Label")
		var y := size.y * 0.58
		var muted := Palette.ui(Palette.MUTED)
		var year: int = Time.get_datetime_dict_from_unix_time(int(_t0 * 86400.0)).year + 1
		while true:  # a tick and the year at each new year
			var t := day("%d-01-01" % year)
			if t > _t1:
				break
			var x := x_of(t)
			draw_line(Vector2(x, y - 14), Vector2(x, y + 8), Color(muted, 0.6), 1.0)
			draw_string(font, Vector2(x + 4, size.y - 8), str(year), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, muted)
			year += 1
		draw_line(Vector2(PAD, y), Vector2(size.x - PAD, y), Color(muted, 0.8), 2.0)
		var places := places()
		var ids: Array = dots.map(func(d): return d.id)
		if span and marks.size() == 2 and ids.has(marks[0]) and ids.has(marks[1]):
			var xs := [places[ids.find(marks[0])].x, places[ids.find(marks[1])].x]
			draw_rect(Rect2(xs.min(), y - 6, xs.max() - xs.min(), 12), Color(Palette.ui(Icons.GOLD), 0.45))
		if window.x >= 0:
			var w := window_rect()
			draw_rect(w, Color(1, 1, 1, 0.08))
			draw_rect(w, Color(1, 1, 1, 0.55), false, 1.5)
		var gold := Palette.ui(Icons.GOLD)
		for i in dots.size():
			var d: Dictionary = dots[i]
			var c: Color = gold if d.fav else Color("d8c8a0")
			if not d.on:
				c.a = 0.25
			if marks.has(d.id):
				draw_circle(places[i], 7.5, Color("f4ffe0"))
				draw_circle(places[i], 5.5, Palette.SELECTED if Palette.CLASSIC else Palette.ATTACK)
			elif d.fav:
				VersionsView.star(self, places[i], 6.0, true)
			else:
				draw_circle(places[i], 3.5, c)


## A version in the list: what changed, its date and patch, its favourite star; the chosen one marked.
class VersionRow:
	extends Button
	var id := ""
	var date := ""
	var chosen := false
	var favourite := false:
		set(v):
			favourite = v
			if star:
				star.on = v
				star.queue_redraw()
	## The favourite star at the right: pressing it marks or unmarks the version.
	var star: Star
	var _name := ""
	var _when := ""

	func _init(p: Pack, v: Dictionary) -> void:
		id = str(v.get("id", ""))
		date = str(v.get("date", ""))
		name = "Version_" + id
		_name = p.text_of(v.get("name", id))
		_when = "  ·  ".join([date, str(v.get("patch", ""))].filter(func(s): return s != ""))
		tooltip_text = _name
		custom_minimum_size = Vector2(574, 70)
		focus_mode = Control.FOCUS_NONE
		flat = true
		pressed.connect(Sound.play.bind("click"))
		star = Star.new()
		star.name = "Star"
		star.tooltip_text = TranslationServer.translate("Favourite")
		add_child(star)
		resized.connect(func(): star.position = Vector2(size.x - 48, (size.y - 40) / 2.0))

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var edge := (Palette.SELECTED if Palette.CLASSIC else Palette.ATTACK) if chosen else (Color("c9a74a") if is_hovered() else Color("6b5320"))
		draw_style_box(Palette.box(Color(0.1, 0.07, 0.05, 0.86) if not chosen else Color(0.2, 0.15, 0.06, 0.95), 10, edge, 3 if chosen else 2), r)
		var font := get_theme_font("font", "Label")
		var mark := TranslationServer.translate("Chosen")
		var mark_w := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20 if chosen else 0.0
		var width := size.x - 32 - mark_w - 44
		var fs := 20
		while fs > 15 and font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
			fs -= 1
		DeckTiles.text(self, Vector2(16, 30), _name, fs, Color("f4ead5"), width)
		DeckTiles.text(self, Vector2(16, 56), _when, 15, Color("d8c8a0"), width)
		if chosen:  # a green pill at the right, as the library's Active mark
			var box := Rect2(Vector2(size.x - 14 - 44 - mark_w, 12), Vector2(mark_w, 23))
			var ribbon := Palette.box(Color("2f6b2a"), 8, Color("c9e88a"), 2) if Palette.CLASSIC else Palette.box(Palette.OK.darkened(0.7), 4, Palette.OK, 1)
			draw_style_box(ribbon, box)
			draw_string(font, box.position + Vector2(10, 17), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4ffe0"))


## The favourite star button: the icon set's star when it has one, else drawn here.
class Star:
	extends Button
	var on := false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(40, 40)
		size = Vector2(40, 40)
		pressed.connect(Sound.play.bind("click"))

	func _draw() -> void:
		var tex := VersionsView.icon_texture("star_full" if on else "star_empty", 28)
		if tex:
			draw_texture_rect(tex, Rect2((size - Vector2(28, 28)) / 2.0, Vector2(28, 28)), false)
		else:
			VersionsView.star(self, size / 2.0, 13.0, on, is_hovered())
