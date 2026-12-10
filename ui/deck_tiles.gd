class_name DeckTiles
extends RefCounted
## Deck rows in the style of the original: a strip of the picture behind the
## text — the card's art in a deck list, the hero's portrait in the list of decks.


## Draws a horizontal strip of a card's picture across rect, darker on the left
## so white text there stays readable. Framed by the picture's framing for its window (framing.json `deck_row`: a
## card's row; `list`: a hero's band in the rows and tiles of decks; docs/packs/format.md §7); a picture without
## it: the band at focus (0 top … 1 bottom) across its whole width.
## ci keeps the picture it drew: the drawing holds only its RID, and Art's cache frees the pictures it drops (paging far
## through the Collection) — a row would show nothing until it is drawn again.
static func strip(ci: CanvasItem, rect: Rect2, card_id: String, focus := 0.45, window := "deck_row") -> void:
	var tex := Art.texture(card_id)
	ci.set_meta(&"strip_" + card_id, tex)
	if tex and Art.framed(card_id, window):
		Art.paint_in(ci, rect, card_id, "rect", window)
	elif tex:
		var tw := float(tex.get_width())
		var band_h := tw * rect.size.y / rect.size.x
		var y := clampf(tex.get_height() * focus - band_h / 2.0, 0.0, tex.get_height() - band_h)
		ci.draw_texture_rect_region(tex, rect, Rect2(0, y, tw, band_h))
	else:
		Art.paint(ci, rect, card_id)
	var dark := Color(0.06, 0.04, 0.02, 0.92)
	var clear := Color(0.06, 0.04, 0.02, 0.15)
	ci.draw_polygon(PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]),
		PackedColorArray([dark, clear, clear, dark]))


static func text(ci: Control, at: Vector2, s: String, size: int, col := Color("f4ead5"), width := -1.0) -> void:
	var f := ci.get_theme_font("font", "Label")
	if width > 0 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			s = s.left(-1)
		s = s.strip_edges() + "…"
	ci.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color.BLACK)
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## A card in a deck list: cost crystal, name over a strip of the card's art, copies. With preview, hovering the row
## (or holding a finger on it) shows the card big beside it with its tips, as a card in the Collection does.
class DeckTile:
	extends Button
	var card_id := ""
	var copies := 1
	var preview := false
	var _big: Control
	var _held := false

	func _notification(what: int) -> void:
		if not preview:
			return
		if what == NOTIFICATION_MOUSE_ENTER:
			show_preview()
		elif what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_EXIT_TREE:
			hide_preview()

	func _gui_input(e: InputEvent) -> void:
		if preview and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_held = e.pressed
			if not e.pressed:
				hide_preview()
			elif is_inside_tree():
				get_tree().create_timer(0.45).timeout.connect(func():
					if _held and is_instance_valid(self):
						long_press())

	## A finger held on the row: the preview (touch has no hover).
	func long_press() -> void:
		show_preview()

	## The card big beside the row (left of it when there is no room on the right), its tips beside the card.
	func show_preview() -> void:
		hide_preview()
		if not is_inside_tree():
			return
		_big = Control.new()
		_big.name = "CardPreview"
		_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_big.z_index = 60
		var cv := CardView.make(card_id, 1.6)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_big.add_child(cv)
		var r := get_global_rect()
		var w := cv.size.x * cv.scale.x
		var h := cv.size.y * cv.scale.y
		cv.position = Vector2(r.end.x + 10 if r.end.x + 10 + w < 1270 else r.position.x - w - 10, clampf(r.get_center().y - h / 2.0, 8, 712 - h))
		var tips := KeywordTips.make(card_id)
		if tips.get_child_count() > 0:
			_big.add_child(tips)
			tips.beside(Rect2(cv.position, Vector2(w, h)))
			if cv.position.x < r.position.x:  # the card left of the row: its tips further left, off the list
				tips.position.x = cv.position.x - KeywordTips.WIDTH - 8
		else:
			tips.free()
		get_viewport().add_child(_big)  # (over everything: not clipped by the list's scroll)

	func hide_preview() -> void:
		if _big and is_instance_valid(_big):
			_big.queue_free()
		_big = null

	func _init(id: String, n: int) -> void:
		card_id = id
		copies = n
		name = "Entry_" + id
		custom_minimum_size = Vector2(272, 34)
		tooltip_text = CardText.name(id)
		focus_mode = Control.FOCUS_NONE
		flat = true

	func _draw() -> void:
		var r := Rect2(Vector2(26, 2), size - Vector2(28, 4))
		draw_style_box(Palette.box(Color("1b140f"), 8, Color("6b5320"), 2), Rect2(Vector2(0, 1), size - Vector2(0, 2)))
		DeckTiles.strip(self, r, card_id)
		if is_hovered():
			draw_rect(r, Color(1, 0.9, 0.6, 0.12))
		Frames.mana(self, Vector2(17, size.y / 2.0), int(CardDb.card(card_id).get("cost", 0)), 13)
		var legendary: bool = CardDb.card(card_id).get("rarity", "") == "LEGENDARY"
		var marked := copies > 1 or legendary
		DeckTiles.text(self, Vector2(36, size.y / 2.0 + 6), CardText.name(card_id), 16, Color("f4ead5"), size.x - (78 if marked else 42))
		if marked:
			var box := Rect2(Vector2(size.x - 36, 5), Vector2(32, size.y - 10))
			draw_style_box(Palette.box(Color("2a1a08"), 6, Frames.GOLD, 2), box)
			if legendary:
				var c := box.get_center()
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(2.5, -2.5), c + Vector2(8, 0), c + Vector2(2.5, 2.5), c + Vector2(0, 8), c + Vector2(-2.5, 2.5), c + Vector2(-8, 0), c + Vector2(-2.5, -2.5)]), Color("fd7e14"))
			else:
				DeckTiles.text(self, box.position + Vector2(5, 18), "×%d" % copies, 16, Frames.GOLD)


## A deck in the list of decks: the hero's portrait behind the deck's name;
## an unfinished deck shows how full it is. The owner may put small buttons
## in the lower right corner (ACTIONS_W wide). A hero's name too long for its room slides.
class DeckRow:
	extends Button
	const ACTIONS_W := 132.0
	var deck: Deck
	var _hero: Marquee

	func _init(d: Deck) -> void:
		deck = d
		custom_minimum_size = Vector2(300, 68)
		focus_mode = Control.FOCUS_NONE
		flat = true
		_hero = Marquee.make(CardText.name(deck.hero), 14, Palette.of_class(deck.card_class()).lightened(0.5), 4)
		_hero.name = "HeroName"
		add_child(_hero)
		resized.connect(_place_hero)

	func _ready() -> void:
		_place_hero()

	## The hero's name: in the room left of the tag and the owner's buttons.
	func _place_hero() -> void:
		var f := get_theme_font("font", "Label")
		var room := size.x - 60 - ACTIONS_W - 14 - f.get_string_size(_tag(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_hero.position = Vector2(58, 36)
		_hero.size = Vector2(minf(_hero.label.get_minimum_size().x, room), 22)

	## An unfinished deck: how full it is.
	func _tag() -> String:
		return "  %d/%d" % [deck.cards.size(), Deck.SIZE] if deck.cards.size() < deck.goal() else ""

	## A game with Standard and Wild: the deck's format, shown by its icon (and the vines of a Wild deck).
	func format_tip() -> String:
		if deck.arena or CardDb.formats().size() < 2:
			return ""
		return tr("Wild deck") if deck.wild_only() else tr("Standard deck")

	## A Wild deck in a game with both formats: drawn in the ivy frame.
	func framed() -> bool:
		return format_tip() != "" and deck.wild_only()

	func _get_tooltip(_at: Vector2) -> String:
		return tooltip_text if tooltip_text != "" else format_tip()

	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var cls := deck.card_class()
		draw_style_box(Palette.box(Palette.of_class(cls).darkened(0.5), 12), r)
		DeckTiles.strip(self, r.grow(-3), deck.hero, 0.3, "list")
		Icons.paint(self, cls, Rect2(Vector2(10, 14), Vector2(40, 40)))
		DeckTiles.text(self, Vector2(60, 29), deck.name, 19, Color("f4ead5"), size.x - (104 if format_tip() != "" else 70))
		var n := deck.cards.size()
		var tag := _tag()
		if tag != "":
			DeckTiles.text(self, Vector2(_hero.position.x + 2 + _hero.size.x, 52), tag, 13, Frames.GOLD)
		if n < deck.goal():
			var bar := Rect2(Vector2(14, size.y - 8), Vector2(size.x - 28, 3))
			draw_rect(bar, Color(0, 0, 0, 0.6))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * n / deck.goal(), bar.size.y)), Frames.GOLD)
		var edge := Color("c9a74a", 0.7) if is_hovered() else Color(0, 0, 0, 0)
		draw_style_box(Palette.box(Color(0, 0, 0, 0), 12, edge, 3), r)
		if format_tip() != "":
			if framed():
				DeckFrames.wild(self, r)
			draw_texture_rect(Icons.texture(deck.format, 22), Rect2(Vector2(size.x - 32, 8), Vector2(22, 22)), false)


## How full a deck is, behind its "n / 30" count.
class Bar:
	extends Control
	var ratio := 0.0:
		set(v):
			ratio = clampf(v, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(Palette.box(Color(0, 0, 0, 0.55), 13, Color("6b5320"), 2), r)
		if ratio > 0.0:
			var fill := Color("f2c94c") if ratio >= 1.0 else Color("b8862b")
			if not Palette.CLASSIC:  # a dim bar of the theme's accent: the count stays readable on it
				fill = Palette.ATTACK.darkened(0.45 if ratio >= 1.0 else 0.65)
			draw_style_box(Palette.box(fill, 13), Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * ratio, r.size.y - 4)))


## A small square button with a drawn sign: "copy", "export", "delete", "edit" or "server" (a tick:
## a cloud, lit with a check mark while the deck is kept on the server). With a label (a phone's big buttons under a
## tapped deck): finger-sized, the sign bigger and the label under it.
class Action:
	extends Button
	var kind := ""

	func _init(k: String, tip: String, label := "") -> void:
		kind = k
		name = k.capitalize()
		tooltip_text = tip
		text = label  # (_draw draws it under the sign; the button's own text is see-through and names it)
		clip_text = true
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			add_theme_color_override(c, Color(0, 0, 0, 0))
		custom_minimum_size = Vector2(28, 26) if label == "" else Vector2(150, 74)
		size = custom_minimum_size
		focus_mode = Control.FOCUS_NONE
		flat = true
		pressed.connect(Sound.play.bind("click"))

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var red := kind == "delete"
		var edge := (Color("ff7a5c") if red else Frames.GOLD) if is_hovered() else Color("6b5320")
		draw_style_box(Palette.box(Color(0.08, 0.05, 0.03, 0.85), 6 if text == "" else 10, edge, 1 if text == "" else 2), r)
		var ink := Color("ffb4a2") if red and is_hovered() else Color("f4ead5")
		if text != "":
			var w := minf(get_theme_font("font", "Label").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, size.x - 12)
			DeckTiles.text(self, Vector2((size.x - w) / 2.0, size.y - 13), text, 17, ink, size.x - 12)
		draw_set_transform(r.get_center() if text == "" else Vector2(size.x / 2.0, 26), 0.0, Vector2.ONE * (1.0 if text == "" else 1.6))
		var c := Vector2.ZERO
		match kind:
			"server":
				var lit := button_pressed
				var col := Frames.GOLD if lit else Color(ink, 0.4)
				for p in [[c + Vector2(-4, 1), 4.0], [c + Vector2(0, -2), 5.0], [c + Vector2(5, 1), 4.0]]:
					draw_circle(p[0], p[1], col, true, -1.0, true)
				draw_rect(Rect2(c + Vector2(-8, 1), Vector2(17, 4)), col)
				if lit:
					draw_polyline(PackedVector2Array([c + Vector2(-3, 0), c + Vector2(-0.5, 3), c + Vector2(4, -3)]), Color(0.08, 0.05, 0.03), 2.0, true)
			"delete":  # a cross
				draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), ink, 2.0, true)
				draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), ink, 2.0, true)
			"copy":  # two sheets
				draw_rect(Rect2(c + Vector2(-6, -7), Vector2(9, 10)), ink, false, 1.5)
				draw_rect(Rect2(c + Vector2(-2, -3), Vector2(9, 10)), Color(0.08, 0.05, 0.03), true)
				draw_rect(Rect2(c + Vector2(-2, -3), Vector2(9, 10)), ink, false, 1.5)
			"export":  # an arrow out of a tray
				draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-6, 6), c + Vector2(6, 6), c + Vector2(6, 0)]), ink, 1.5, true)
				draw_line(c + Vector2(0, 3), c + Vector2(0, -7), ink, 1.5, true)
				draw_polyline(PackedVector2Array([c + Vector2(-3.5, -4), c + Vector2(0, -7.5), c + Vector2(3.5, -4)]), ink, 1.5, true)
			"edit":  # a pencil
				draw_line(c + Vector2(-4, 4), c + Vector2(5, -5), ink, 3.0, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 7), c + Vector2(-5.5, 2.5), c + Vector2(-2.5, 5.5)]), ink)
		draw_set_transform(Vector2.ZERO)
