class_name DeckListView
extends Control
## The collection screen: all cards on the left (CollectionView), the player's
## decks on the right. A click on a deck opens it in the right panel: then a
## click on a card adds it and a click on a line removes one copy.
## The decks are the active game's: on this device (every change is saved to DeckStore at
## once), or in a game played through a server the server's (link: deck_save on every change,
## deck_delete; server/README.md, "Decks"), where "Copy local decks" copies decks of this device
## made in a game of the same rules. A new deck: a class, then from scratch or from one of the
## pack's templates (its name, mana curve and description).

signal back

## Button labels and tooltips (English keys); the translation tool reads this list.
const BUTTONS := ["New Deck", "Import Code", "Done", "Back", "Copy", "Export Code", "Delete", "Copy local decks"]
## The server's answers about decks the player is told (English keys, translated).
const SERVER_TEXTS := ["You have 1000 decks on this server: delete one first", "A deck name is at most 60 characters",
	"This deck has cards this game does not have", "Arena decks are not kept"]
## The right panel (the deck list or the open deck).
const RIGHT := Rect2(916, 66, 348, 642)

var decks: Array[Deck] = []
## The deck being edited, null while the list of decks is shown.
var editing: Deck
var browser := CollectionView.new()
var list := VBoxContainer.new()
var message: Label
var _overlay: Control
var _list_box := Control.new()
var _edit_box := Control.new()
var _deck_list := VBoxContainer.new()
var _name_edit := LineEdit.new()
## How full the open deck is, behind the "n / 30" count.
var _bar := DeckTiles.Bar.new()
var _count: Label
## The deck's mana curve above its list (as in the Arena draft).
var _curve := ManaCurve.new()
var _panel := Panel.new()
## A game with Standard and Wild: the open deck's format button, and the vines around its header (a Wild deck).
var _format_b: Button
var _vines: Control
## A phone (TouchInput.phone): the deck whose big buttons show under it (-1: none).
var opened := -1
## The open deck's looks (its card back; a click chooses its hero portrait and back: Looks).
var _looks_b := Looks.Swatch.new()
## A game played through a server: the decks are this connection's (DeckStore.link; null = this device's).
var link: ServerLink = DeckStore.link
## Decks whose first deck_save is on the way, by the ref it carries.
var _pending := {}
var _refs := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decks = DeckStore.load_all()
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	Palette.backdrop(self, "library")
	browser.name = "Cards"
	browser.changed.connect(_on_deck_changed)
	browser.whole_deck.connect(_confirm_whole_deck)
	add_child(browser)
	var title := Palette.label(tr("My Decks"), 30, Palette.ATTACK)
	title.position = Vector2(RIGHT.position.x + 4, 12)
	title.size = Vector2(RIGHT.size.x - 140, 50)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title)
	var back_b := Palette.button(tr("Back"), "Back")
	back_b.custom_minimum_size = Vector2(130, 46)
	back_b.position = Vector2(RIGHT.end.x - 130, 12)
	back_b.pressed.connect(func():
		close_deck()
		back.emit())
	add_child(back_b)
	_panel.position = RIGHT.position
	_panel.size = RIGHT.size
	_panel.add_theme_stylebox_override("panel", Tactile.panel(Palette.box(Palette.PANEL, 12, Color("6b5320"), 2)))
	add_child(_panel)
	var inner := Rect2(RIGHT.position + Vector2(12, 12), RIGHT.size - Vector2(24, 24))
	# the list of decks
	_list_box.name = "DeckListBox"
	add_child(_list_box)
	var scroll := ScrollContainer.new()
	scroll.position = inner.position
	scroll.size = Vector2(inner.size.x, 512)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_box.add_child(scroll)
	list.name = "DeckList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var buttons := HBoxContainer.new()
	var bh := 54.0 if link else 46.0  # (a server game's three buttons: smaller text in two lines)
	buttons.position = Vector2(inner.position.x, inner.end.y - bh)
	buttons.size = Vector2(inner.size.x, bh)
	buttons.add_theme_constant_override("separation", 8)
	_list_box.add_child(buttons)
	for spec in [["New Deck", _choose_hero, "new_deck"], ["Import Code", _show_import, "import"]] + ([["Copy local decks", show_copy_local, ""]] if link else []):
		var b := Palette.button(tr(spec[0]), spec[0].capitalize().replace(" ", "")) if spec[2] == "" else Icons.button(spec[2], tr(spec[0]), int(bh))
		b.name = spec[0].capitalize().replace(" ", "")
		b.custom_minimum_size = Vector2(0, bh)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14 if link else 17)
		if link:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(spec[1])
		buttons.add_child(b)
	# the open deck
	_edit_box.name = "DeckEditor"
	add_child(_edit_box)
	_name_edit.name = "DeckName"
	_name_edit.max_length = Deck.NAME_MAX
	_name_edit.position = inner.position
	_name_edit.size = Vector2(inner.size.x, 40)
	_name_edit.text_changed.connect(func(t):
		if editing:
			editing.name = t
			_save(editing))
	_edit_box.add_child(_name_edit)
	if CardDb.formats().size() > 1:  # the deck's format beside its name: a click makes it Wild, or Standard again
		_name_edit.size.x -= 48
		_vines = DeckFrames.wild(Rect2(inner.position - Vector2(8, 8), Vector2(inner.size.x + 16, 90)))
		_edit_box.add_child(_vines)
		_format_b = Icons.button("standard", tr("Standard deck"), 40)
		_format_b.name = "DeckFormat"
		_format_b.position = inner.position + Vector2(inner.size.x - 40, 0)
		_format_b.pressed.connect(func(): _confirm_format(editing))
		_edit_box.add_child(_format_b)
	_name_edit.size.x -= 40
	_looks_b.name = "DeckLooks"
	_looks_b.position = _name_edit.position + Vector2(_name_edit.size.x + 6, 0)
	_looks_b.size = Vector2(30, 40)
	_looks_b.paint = func(ci: CanvasItem, r: Rect2, _id: String):
		if editing:
			CardBacks.draw(ci, r, CardBacks.shown(Looks.of_deck(editing, link).back))
	_looks_b.tooltip_text = tr("The deck's hero portrait and card back")
	_looks_b.pressed.connect(choose_looks)
	_edit_box.add_child(_looks_b)
	_bar.position = inner.position + Vector2(0, 48)
	_bar.size = Vector2(inner.size.x, 26)
	_edit_box.add_child(_bar)
	_count = Palette.label("", 17)
	_count.name = "Count"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.position = _bar.position
	_count.size = _bar.size
	_edit_box.add_child(_count)
	_curve.name = "Curve"
	_curve.compact = true
	_curve.position = inner.position + Vector2(0, 80)
	_curve.size = Vector2(inner.size.x, 62)
	_edit_box.add_child(_curve)
	var tiles := ScrollContainer.new()
	tiles.name = "TilesScroll"
	tiles.position = inner.position + Vector2(0, 148)
	tiles.size = Vector2(inner.size.x, 364)
	tiles.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_edit_box.add_child(tiles)
	_deck_list.name = "Tiles"
	_deck_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_list.add_theme_constant_override("separation", 3)
	tiles.add_child(_deck_list)
	var done := Palette.button(tr("Done"), "Done")
	done.custom_minimum_size = Vector2(inner.size.x, 46)
	done.position = Vector2(inner.position.x, inner.end.y - 46)
	done.pressed.connect(close_deck)
	_edit_box.add_child(done)
	message = Palette.label("", 15, Palette.SELECTED)
	message.name = "Message"
	message.position = Vector2(inner.position.x, inner.position.y + 516)
	message.size = Vector2(inner.size.x, 58)
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(message)
	_show_mode()
	refresh()
	if DeckStore.last_load_error != "":
		message.text = DeckStore.last_load_error
	if link:
		link.message.connect(_on_server)


func refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for i in decks.size():
		var row := DeckTiles.DeckRow.new(decks[i])
		row.name = "Deck%d" % i
		var idx := i
		if TouchInput.phone:  # a tap opens (or folds) big buttons under the deck: small ones are too small for a finger
			row.pressed.connect(func():
				opened = -1 if opened == idx else idx
				refresh())
			list.add_child(row)
			if opened == idx:
				list.add_child(_big_actions(idx))
			continue
		row.pressed.connect(func(): edit_deck(idx))
		var acts := HBoxContainer.new()  # small buttons in the lower right corner
		acts.name = "Actions"
		acts.add_theme_constant_override("separation", 4)
		acts.alignment = BoxContainer.ALIGNMENT_END
		acts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		acts.offset_left = -DeckTiles.DeckRow.ACTIONS_W - 10
		acts.offset_right = -10
		acts.offset_top = -34
		acts.offset_bottom = -8
		row.add_child(acts)
		for spec in [["copy", "Copy", copy_deck], ["export", "Export Code", show_export], ["delete", "Delete", _confirm_delete]]:
			var b := DeckTiles.Action.new(spec[0], tr(spec[1]))
			var act: Callable = spec[2]
			b.pressed.connect(func(): act.call(idx))
			acts.add_child(b)
		list.add_child(row)
	_refresh_deck()


## A phone: the tapped deck's actions as big buttons (a sign and a label) in two rows under it.
func _big_actions(i: int) -> Control:
	var grid := GridContainer.new()
	grid.name = "Expanded%d" % i
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for spec in [["edit", "Edit", edit_deck], ["copy", "Copy", copy_deck], ["export", "Export Code", show_export],
			["delete", "Delete", _confirm_delete]]:
		var b := DeckTiles.Action.new(spec[0], tr(spec[1]), tr(spec[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var act: Callable = spec[2]
		b.pressed.connect(func(): act.call(i))
		grid.add_child(b)
	return grid


func _show_mode() -> void:
	_list_box.visible = editing == null
	_edit_box.visible = editing != null
	var cls := editing.card_class() if editing else ""
	var edge := Palette.of_class(cls) if editing else Color("6b5320")
	_panel.add_theme_stylebox_override("panel", Tactile.panel(Palette.box(Palette.PANEL, 12, edge, 3 if editing else 2)))


## Saves the decks; changed: the deck that changed (a server game: sent to the server).
func _save(changed: Deck = null) -> void:
	if link:
		if changed:
			_push(changed)
	elif not DeckStore.save_all(decks):
		message.text = tr("Could not save the decks")
	refresh()


## A new empty deck of a hero, in a format ("standard", "wild").
func new_deck(hero: String, format := "standard") -> Deck:
	var d := Deck.new()
	d.hero = hero
	d.format = format
	d.name = tr("Custom %s") % CardText.name(hero)
	decks.append(d)
	_save(d)
	edit_deck(decks.size() - 1)
	return d


## A new deck as a copy of a template (Decks.templates), open to change.
func new_from(template: Dictionary) -> Deck:
	var d: Deck = Deck.from_dict(template.deck.to_dict())
	d.name = template.name
	decks.append(d)
	_save(d)
	edit_deck(decks.size() - 1)
	return d


## Opens a deck in the right panel; the cards on the left become the ones it can use.
func edit_deck(i: int) -> void:
	if i < 0 or i >= decks.size():
		message.text = tr("Select a deck first")
		return
	editing = decks[i]
	_name_edit.text = editing.name
	message.text = ""
	(_deck_list.get_parent() as ScrollContainer).scroll_vertical = 0  # from its first card, not where the last deck was
	browser.set_deck(editing)
	_show_mode()
	_refresh_deck()


## Back to the list of decks (an empty name gets the default one back).
func close_deck() -> void:
	if editing == null:
		return
	var d := editing
	if d.name.strip_edges() == "":
		d.name = tr("Custom %s") % CardText.name(d.hero)
	editing = null
	browser.set_deck(null)
	_show_mode()
	_save(d)


func _on_deck_changed() -> void:
	message.text = ""
	_save(editing)


func remove_card(id: String) -> void:
	if editing and editing.remove(id):
		_save(editing)
	browser.show_hint("")
	browser._fill()


func _refresh_deck() -> void:
	for c in _deck_list.get_children():
		_deck_list.remove_child(c)
		c.queue_free()
	if editing == null:
		return
	for pair in editing.sorted_counts():
		var id: String = pair[0]
		var b := DeckTiles.DeckTile.new(id, pair[1])
		b.pressed.connect(func(): remove_card(id))
		_deck_list.add_child(b)
	_looks_b.queue_redraw()
	var n := editing.cards.size()
	_count.text = "%d / %d" % [n, editing.goal()]
	_curve.counts = ManaCurve.of(editing.cards)
	_bar.ratio = n / float(editing.goal())
	_count.add_theme_color_override("font_color", Palette.BUFFED if n == editing.goal() else Palette.TEXT)
	if _format_b:
		(_format_b.get_node("Icon") as IconView).kind = editing.format  # (the button draws its icon, not .icon)
		_format_b.tooltip_text = tr("Standard deck: make it Wild") if editing.format == "standard" else tr("Wild deck: make it Standard")
		_vines.visible = editing.format == "wild"


## The format button of the open deck: Make Wild (asked first: it can then not be played in Standard), or Standard
## again when every card is a Standard one.
func _confirm_format(d: Deck) -> void:
	if d == null:
		return
	if d.format == "wild":
		if d.make_standard():
			_after_format(d)
		else:
			message.text = tr("This deck has Wild cards: take them out to make it Standard")
		return
	var box := _popup(tr("Make \"%s\" Wild?") % d.name)
	var why := Palette.label(tr("A Wild deck takes every card, but it can't be played in Standard."), 18)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size.x = 420
	box.add_child(why)
	var yes := Palette.button(tr("Make Wild"), "ConfirmWild")
	yes.icon = Icons.texture("wild", 24)
	yes.pressed.connect(func():
		_close()
		d.make_wild()
		_after_format(d))
	box.add_child(yes)
	var no := Palette.button(tr("Cancel"), "Cancel")
	no.pressed.connect(_close)
	box.add_child(no)


func _after_format(d: Deck) -> void:
	message.text = ""
	_save(d)
	if editing == d:
		browser.set_deck(d)


func copy_deck(i: int) -> void:
	if i < 0 or i >= decks.size():
		message.text = tr("Select a deck first")
		return
	var d := Deck.from_dict(decks[i].to_dict())
	d.name = tr("%s (copy)") % d.name
	d.servers = {}  # a new deck (a server game: a new one there)
	decks.append(d)
	_save(d)


func delete_deck(i: int) -> void:
	if i >= 0 and i < decks.size():
		opened = -1
		if decks[i] == editing:
			close_deck()
		if link and server_id(decks[i]) > 0:
			link.send({"t": "deck_delete", "id": server_id(decks[i])})  # (a first save on the way: deleted when its id comes)
		decks.remove_at(i)
		_save()


## Imports a code (or client text); returns the error, "" on success.
func import_code(text: String) -> String:
	var r := DeckCode.decode(text)
	if r.error != "":
		return r.error  # (the import window shows it)
	decks.append(r.deck)
	_save(r.deck)
	message.text = tr("Deck imported: %s") % r.deck.name
	return ""


func export_code(i: int) -> String:
	if i < 0 or i >= decks.size():
		return ""
	var why := decks[i].validate()
	if why != "":
		message.text = why
		return ""
	return DeckCode.text(decks[i])  # (the code with the deck list as "#" lines, as the original game copies a deck)


# --- a game played through a server: the server's decks (server/README.md, "Decks") ----------

## The deck's id on the server (0 = its first save is on the way).
func server_id(d: Deck) -> int:
	return int(d.servers.get(link.url, {}).get("id", 0)) if link else 0


## Sends the deck to the server (an update by its id, or a new one with a ref).
func _push(d: Deck) -> void:
	var msg := {"t": "deck_save", "deck": {"name": d.name, "hero": d.hero, "cards": Array(d.cards), "format": d.format,
		"card_back": d.card_back, "hero_skin": d.hero_skin}}
	if server_id(d) > 0:
		msg["id"] = server_id(d)
	elif _pending.values().has(d):
		return  # its first save is on the way: the answer brings the id, then the changes follow
	else:
		_refs += 1
		msg["ref"] = str(_refs)
		_pending[msg.ref] = d
	link.send(link.with_pack(msg))


static func _same(d: Deck, sd: Dictionary) -> bool:
	return JSON.stringify([d.name, d.hero, d.cards, d.format, d.card_back, d.hero_skin]) == JSON.stringify([sd.get("name"), sd.get("hero"),
		sd.get("cards"), sd.get("format", d.format), sd.get("card_back", d.card_back), sd.get("hero_skin", d.hero_skin)])


func _on_server(msg: Dictionary) -> void:
	match msg.get("t"):
		"decks":  # (the list came after the screen opened)
			if editing == null and _pending.is_empty():
				decks = DeckStore.load_all()
				refresh()
		"deck_saved":
			var sd: Dictionary = msg.get("deck") if msg.get("deck") is Dictionary else {}
			var id := int(sd.get("id", 0))
			var r = msg.get("ref")
			var d: Deck = _pending.get(r) if r is String else null
			if r is String:
				_pending.erase(r)
				if d == null or not decks.has(d):  # deleted meanwhile
					link.send({"t": "deck_delete", "id": id})
					return
			for x in decks:
				if d == null and server_id(x) == id:
					d = x
			if d == null:
				return
			d.servers[link.url] = {"id": id, "at": int(sd.get("updated", 0))}
			if not _same(d, sd):  # changed while its first save was on the way
				_push(d)
			refresh()
		"error":
			if msg.get("code") in ["deck", "bad_name", "decks_full", "pack"]:
				if not _pending.is_empty():  # (answers come in order: the oldest new deck)
					decks.erase(_pending[_pending.keys()[0]])
					_pending.erase(_pending.keys()[0])
				message.text = Rules.tr_error(str(msg.get("text", "")))
				refresh()


## The decks of this device made in a game of the same rules as this one (a pack with the same
## rules hash, or a pack's version of them): [{pack: its decks key, deck}] (read with this game's cards: the same ones).
func local_decks() -> Array:
	var out := []
	var seen := {}
	var h := Packs.active().rules_hash()
	for p: Pack in Packs.all():
		var k := p.id() if p.versions().is_empty() and p.rules_hash() == h else ""
		for v in p.versions():
			if v is Dictionary and str(v.get("rules_hash", "")) == h:
				k = p.id() + "." + str(v.get("id", ""))
		if k != "" and not seen.has(k):
			seen[k] = true
			for d in DeckStore.load_local(k):
				out.append({"pack": k, "deck": d})
	return out


## Copies decks of this device to the server (new decks there).
func copy_local(chosen: Array) -> void:
	for d: Deck in chosen:
		var c := Deck.from_dict(d.to_dict())
		c.servers = {}
		decks.append(c)
		_push(c)
	message.text = tr("Copied: %d") % chosen.size()
	refresh()


## "Copy local decks": a tick per deck of this device in this game (any version of it), then Copy.
func show_copy_local() -> void:
	var box := _popup(tr("Copy local decks"))
	var all := local_decks()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, mini(400, 44 * maxi(1, all.size())))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "LocalDecks"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if all.is_empty():
		list.add_child(Palette.label(tr("No decks of this game on this device"), 18, Palette.MUTED))
	var ticks := []
	for i in all.size():
		var d: Deck = all[i].deck
		var cb := CheckBox.new()
		cb.name = "Local%d" % i
		cb.text = "%s  ·  %s  ·  %d / %d" % [d.name, CardText.name(d.hero), d.cards.size(), d.goal()]
		cb.add_theme_font_size_override("font_size", 18)
		list.add_child(cb)
		ticks.append([cb, d])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var ok := Palette.button(tr("Copy"), "DoCopy")
	ok.disabled = all.is_empty()
	ok.pressed.connect(func():
		var chosen := ticks.filter(func(t): return t[0].button_pressed).map(func(t): return t[1])
		_close()
		copy_local(chosen))
	row.add_child(ok)
	var no := Palette.button(tr("Cancel"), "Cancel")
	no.pressed.connect(_close)
	row.add_child(no)


# --- popups ---------------------------------------------------------------------

func _close() -> void:
	if _overlay:
		remove_child(_overlay)
		_overlay.queue_free()
		_overlay = null


## A popup window over the dimmed screen: its title, then what the caller puts in the box.
func _popup(title: String) -> VBoxContainer:
	_close()
	_overlay = Control.new()
	_overlay.name = "Popup"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Tactile.panel(Palette.frame(Color(0.11, 0.075, 0.045, 1.0))))
	center.add_child(panel)
	panel.add_child(box)
	var head := Palette.label(title, 26, Palette.ATTACK)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # (a long deck name in "Delete …?")
	head.custom_minimum_size.x = 420
	box.add_child(head)
	add_child(_overlay)
	return box


## The open deck's own hero portrait and card back (Looks): each a picture, a click opens its grid; the first choice
## of a grid is the player's usual one (the deck has none of its own).
func choose_looks() -> void:
	var d := editing
	if d == null:
		return
	var box := _popup(tr("The deck's hero portrait and card back"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var hero := Looks.Swatch.new()
	hero.name = "DeckHero"
	hero.custom_minimum_size = Vector2(120, 130)
	hero.paint = func(ci: CanvasItem, r: Rect2, _id: String): Art.paint_in(ci, r, Looks.skin_of(d.hero, Looks.of_deck(d, link).hero), "arch", "hero")
	var back := Looks.Swatch.new()
	back.name = "DeckBack"
	back.custom_minimum_size = Vector2(92, 130)
	back.paint = func(ci: CanvasItem, r: Rect2, _id: String): CardBacks.draw(ci, r, CardBacks.shown(Looks.of_deck(d, link).back))
	var names := func():
		hero.tooltip_text = Looks.hero_name(Looks.skin_of(d.hero, Looks.of_deck(d, link).hero))
		back.tooltip_text = CardBacks.label(CardBacks.shown(Looks.of_deck(d, link).back))
		for x in [hero, back, _looks_b]:
			x.queue_redraw()
	names.call()
	hero.pressed.connect(func():
		var usual := Looks.skin_of(d.hero, Looks.my_skin(d.card_class(), link))
		Looks.pick_hero(self, d.hero, d.hero_skin, usual).picked.connect(func(id: String):
			d.hero_skin = id
			_save(d)
			names.call()))
	back.pressed.connect(func():
		Looks.pick_back(self, d.card_back, CardBacks.shown(Looks.my_back(link))).picked.connect(func(id: String):
			d.card_back = id
			_save(d)
			names.call()))
	row.add_child(hero)
	row.add_child(back)
	var ok := Palette.button(tr("Done"), "LooksDone")
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(_close)
	box.add_child(ok)


func _choose_hero() -> void:
	var box := _popup(tr("Choose a hero"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for cls in Decks.classes():
		var b := TrainingSetup.HeroTile.new(cls)  # the hero's picture, name and emblem
		b.name = "Hero" + cls
		b.toggle_mode = false
		b.custom_minimum_size = Vector2(300, 132)
		b.pressed.connect(func():
			_close()
			choose_start(cls))
		grid.add_child(b)
	box.add_child(grid)
	var cancel := Palette.button(tr("Cancel"), "Cancel")
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cancel.pressed.connect(_close)
	box.add_child(cancel)


## After the class: from scratch, or a copy of one of the pack's templates of that class.
func choose_start(cls: String) -> void:
	var templates := Decks.templates(cls)
	var formats := CardDb.formats().size() > 1
	if templates.is_empty() and not formats:
		new_deck(Decks.hero(cls))
		return
	var box := _popup(tr("A new deck: %s") % CardText.name(Decks.hero(cls)))
	if formats:
		box.add_child(Palette.label(tr("From scratch"), 20, Palette.ATTACK))
	var scratch := HBoxContainer.new()  # an empty deck: in Standard or Wild (a game with both)
	scratch.add_theme_constant_override("separation", 12)
	box.add_child(scratch)
	for f in ["standard", "wild"] if formats else ["standard"]:
		var b := Palette.button(tr("From scratch") if not formats else (tr("Standard deck") if f == "standard" else tr("Wild deck")),
			"FromScratch" + ("Wild" if f == "wild" else ""))
		if formats:
			b.icon = Icons.texture(f, 28)
		b.pressed.connect(func():
			_close()
			new_deck(Decks.hero(cls), f))
		scratch.add_child(b)
	if templates.is_empty():
		return
	box.add_child(Palette.label(tr("From a template"), 20, Palette.ATTACK))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, mini(420, 110 * templates.size()))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "Templates"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for t in templates:
		list.add_child(_template_row(t))
	var cancel := Palette.button(tr("Cancel"), "Cancel")
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cancel.pressed.connect(_close)
	box.add_child(cancel)


## A template: its name, description and mana curve; a click copies it into a new deck.
func _template_row(t: Dictionary) -> Control:
	var b := Button.new()
	b.name = "Template_" + str(t.key)
	b.custom_minimum_size = Vector2(740, 100)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", Palette.box(Color(0.08, 0.06, 0.04), 10, Color("6b5320"), 1))
	b.add_theme_stylebox_override("hover", Palette.box(Color(0.16, 0.11, 0.06), 10, Color("c9a74a"), 2))
	b.add_theme_stylebox_override("pressed", Palette.box(Color(0.16, 0.11, 0.06), 10, Color("c9a74a"), 2))
	Tactile.dress(b)  # (raised, lit; the tactile look)
	b.pressed.connect(func():
		_close()
		new_from(t))
	var name_l := Palette.label(t.name, 20, Palette.ATTACK)
	name_l.position = Vector2(14, 8)
	name_l.size = Vector2(500, 28)
	name_l.clip_text = true
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(name_l)
	var desc := Palette.label(t.description, 15, Palette.MUTED)
	desc.name = "Description"
	desc.position = Vector2(14, 38)
	desc.custom_minimum_size.x = 500  # wraps in it; a long one makes the row taller (the list scrolls)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.resized.connect(func(): b.custom_minimum_size.y = maxf(100.0, desc.position.y + desc.size.y + 10))
	b.add_child(desc)
	var curve := ManaCurve.new()
	curve.compact = true
	curve.counts = ManaCurve.of(t.deck.cards)
	curve.position = Vector2(530, 12)
	curve.size = Vector2(196, 76)
	curve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(curve)
	if CardDb.formats().size() > 1:  # its format: an icon, and the vines of a Wild one
		var mark := TextureRect.new()
		mark.name = "Format_" + str(t.format)
		mark.texture = Icons.texture(t.format, 24)
		mark.tooltip_text = tr("Standard deck") if t.format == "standard" else tr("Wild deck")
		mark.position = Vector2(500, 8)
		mark.size = Vector2(24, 24)
		b.add_child(mark)
		if t.format == "wild":
			var vines: Control = DeckFrames.wild(Rect2(Vector2.ZERO, b.custom_minimum_size))
			vines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(vines)
	return b


func _confirm_delete(i: int) -> void:
	if i < 0 or i >= decks.size():
		message.text = tr("Select a deck first")
		return
	var box := _popup(tr("Delete \"%s\"?") % decks[i].name)
	var yes := Palette.button(tr("Delete"), "ConfirmDelete")
	yes.pressed.connect(func():
		_close()
		delete_deck(i))
	box.add_child(yes)
	var no := Palette.button(tr("Cancel"), "Cancel")
	no.pressed.connect(_close)
	box.add_child(no)


## A card that is a whole deck (Whizbang the Wonderful) added to a deck with other cards: it takes their place
## if the player says so.
func _confirm_whole_deck(id: String) -> void:
	var box := _popup(tr("%s is a whole deck: take the other cards out?") % CardText.name(id))
	var yes := Palette.button(tr("Take them out"), "ConfirmWholeDeck")
	yes.pressed.connect(func():
		_close()
		if editing:
			editing.cards.assign([id])
			_save(editing)
		browser.show_hint("")
		browser._fill())
	box.add_child(yes)
	var no := Palette.button(tr("Cancel"), "Cancel")
	no.pressed.connect(_close)
	box.add_child(no)


func _show_import() -> void:
	var box := _popup(tr("Paste a deck code"))
	var ed := TextEdit.new()
	ed.name = "CodeInput"
	ed.custom_minimum_size = Vector2(700, 200)
	box.add_child(ed)
	var err := Palette.label("", 18, Palette.TARGET)
	err.name = "PopupError"
	err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	err.custom_minimum_size.x = 700
	box.add_child(err)
	var ok := Palette.button(tr("Import"), "DoImport")
	ok.pressed.connect(func():
		err.text = import_code(ed.text)
		if err.text == "":
			_close())
	box.add_child(ok)
	var no := Palette.button(tr("Cancel"), "Cancel")
	no.pressed.connect(_close)
	box.add_child(no)


func show_export(i: int) -> void:
	if i < 0:
		message.text = tr("Select a deck first")
		return
	var code := export_code(i)
	if code == "":
		return
	DisplayServer.clipboard_set(code)
	var box := _popup(tr("Deck code (copied to clipboard)"))
	var ed := TextEdit.new()
	ed.name = "CodeOutput"
	ed.text = code
	ed.editable = false
	ed.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	ed.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY  # (a code has no spaces: it breaks anywhere)
	ed.custom_minimum_size = Vector2(700, 420)
	box.add_child(ed)
	var close := Palette.button(tr("Close"), "Close")
	close.pressed.connect(_close)
	box.add_child(close)
