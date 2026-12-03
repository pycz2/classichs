class_name CollectionView
extends Control
## The left half of the collection screen: all collectible cards, 8 per page, under class tabs, with search, cost,
## and type, rarity and set dropdowns (each picks any number: a card matches one of them), and in a game with
## Standard and Wild the format, all combined. The pages run on: past a class's last page comes the next class's
## first, then the neutral cards (the arrows at the sides of the cards). With a deck set it shows only the cards
## that deck can use (a Standard deck: Standard cards), and a click on a card adds it (DeckListView keeps the deck
## list on the right).

## The deck changed (a card was added): the owner saves at once.
signal changed
## Browsing (no deck): a card was clicked.
signal picked(id: String)
## A card that is a whole deck (Whizbang the Wonderful) clicked for a deck with other cards: the deck screen asks
## whether it takes their place.
signal whole_deck(id: String)

const PER_PAGE := 8
const RARITIES := [["FREE", "Basic"], ["COMMON", "Common"], ["RARE", "Rare"], ["EPIC", "Epic"], ["LEGENDARY", "Legendary"]]
const TYPES := [["MINION", "Minions"], ["SPELL", "Spells"], ["WEAPON", "Weapons"], ["HERO", "Heroes"]]
## The card area under the tabs (screen coordinates: this view sits at 0,0).
const AREA := Rect2(16, 66, 884, 642)
const CARD_SCALE := 1.32
## The cards' grid: its top in the area, and how tall it is (two rows).
const GRID_TOP := 116.0
const GRID_H := 462.0

var deck: Deck  # null = browse only
var page := 0
var tab := "DRUID"
var cost_filter := -1  # -1 = any, 7 = 7 or more
var query := ""
## The rarities shown ([] = any): FREE (Basic), COMMON, RARE, EPIC, LEGENDARY.
var rarity_filter: Array = []
## The card types shown ([] = any): MINION, SPELL, WEAPON, HERO.
var type_filter: Array = []
## The sets shown ([] = every set): sets as players know them (CardText.set_key: VANILLA:FREE is Basic).
var set_filter: Array = []
## A game with Standard and Wild: "standard" shows only Standard cards (a Standard deck: always), "wild" every card.
var format_filter := ""
## Only these cards (a Dictionary with the ids as keys); null = all.
var only: Variant = null
## Debug tools: tokens and other uncollectible cards are listed too (not heroes or hero powers).
var include_tokens := false
var _grid := GridContainer.new()
var _page_label: Label
var _prev: Button
var _next: Button
var _hint: Label
var _empty: Label
var _area := Panel.new()
var _tabs := HBoxContainer.new()
var _tips: KeywordTips
var _tooltip: CardView
## The dropdowns by filter ("type", "rarity", "set"): [the button, its codes, their names, its title].
var _drops := {}


func _ready() -> void:
	size = Vector2(AREA.end.x, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.name = "CardArea"
	_area.position = AREA.position
	_area.size = AREA.size
	add_child(_area)
	_tabs.name = "Tabs"
	_tabs.position = Vector2(AREA.position.x + 10, 10)
	_tabs.size = Vector2(AREA.size.x - 20, AREA.position.y - 10)
	_tabs.add_theme_constant_override("separation", 4)
	add_child(_tabs)
	for cls in Decks.classes_and_neutral():
		var b := Button.new()
		b.name = "Tab" + cls
		b.tooltip_text = tr("Neutral") if cls == "NEUTRAL" else CardText.name(Decks.hero(cls))
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		Icons.attach(b, cls, 34)
		var c: String = cls
		b.pressed.connect(func(): set_tab(c))
		_tabs.add_child(b)
	# row 1: search, the type, rarity and set dropdowns, Standard/Wild; row 2: the cost crystals
	var rows := VBoxContainer.new()
	rows.name = "Filters"
	rows.position = AREA.position + Vector2(14, 14)
	rows.size = Vector2(AREA.size.x - 28, 88)
	rows.add_theme_constant_override("separation", 8)
	add_child(rows)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	rows.add_child(row1)
	var search := LineEdit.new()
	search.name = "Search"
	search.placeholder_text = tr("Search")
	search.custom_minimum_size = Vector2(0, 40)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.clear_button_enabled = true
	search.text_changed.connect(func(t):
		query = t
		page = 0
		_fill())
	row1.add_child(search)
	var types := TYPES.filter(func(t): return t[0] != "HERO" or _has_heroes())
	row1.add_child(_dropdown("type", tr("Type"), types.map(func(t): return t[0]), types.map(func(t): return tr(t[1])),
		types.map(func(t): return Icons.texture("type_" + t[0].to_lower(), 24))))
	var pack_rarities: Array = Packs.active().rules().get("rarities", []).map(func(x): return x.get("id", "") if x is Dictionary else "")
	var rarities := RARITIES.filter(func(r): return pack_rarities.has(r[0]))  # (the active pack's rarities only)
	row1.add_child(_dropdown("rarity", tr("Rarity"), rarities.map(func(r): return r[0]), rarities.map(func(r): return tr(r[1])),
		rarities.map(func(r): return Icons.texture("rarity_" + r[0].to_lower(), 24))))
	var sets := set_keys()
	if sets.size() > 1:  # Basic, Classic, Curse of Naxxramas, … with the expansions' marks
		row1.add_child(_dropdown("set", tr("Set"), sets, sets.map(func(k): return CardText.term("sets", k)), sets.map(func(k): return Packs.set_mark(k))))
	if CardDb.formats().size() > 1:  # Standard or Wild cards
		var fmt := HBoxContainer.new()
		fmt.name = "FormatFilter"
		fmt.add_theme_constant_override("separation", 4)
		row1.add_child(fmt)
		var group := ButtonGroup.new()
		for f in ["standard", "wild"]:
			var b := Icons.button(f, tr("Standard cards") if f == "standard" else tr("Standard and Wild cards"), 40)
			b.name = "Format_" + f
			b.toggle_mode = true
			b.button_group = group
			b.toggled.connect(func(on):
				Icons.select(b, on)  # (the chosen one in the gold outline)
				if on and format_filter != f:
					format_filter = f
					page = 0
					_fill())
			fmt.add_child(b)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 4)
	rows.add_child(row2)
	for c in range(-1, 8):
		var b := chip("Cost%d" % c, Vector2(56 if c < 0 else 44, 40))
		b.text = tr("All") if c < 0 else ""
		if c >= 0:  # a mana crystal with the cost
			var gem := _Crystal.new()
			gem.value = c
			gem.plus = c == 7
			gem.size = Vector2(44, 40)
			gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(gem)
		var v: int = c
		b.pressed.connect(func():
			cost_filter = v
			page = 0
			_fill())
		row2.add_child(b)
	_grid.name = "Grid"
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 14)
	var card := CardView.SIZE * CARD_SCALE
	var grid_w := card.x * 4 + 24 * 3
	_grid.position = Vector2(AREA.position.x + (AREA.size.x - grid_w) / 2.0, AREA.position.y + GRID_TOP)
	add_child(_grid)
	_empty = Palette.label(tr("No cards match the filters"), 20, Palette.ARMOR)
	_empty.name = "Empty"
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.position = Vector2(AREA.position.x, AREA.position.y + 300)
	_empty.size = Vector2(AREA.size.x, 30)
	add_child(_empty)
	# the arrows at the sides of the cards, the page under them
	var mid := AREA.position.y + GRID_TOP + GRID_H / 2.0
	_prev = Icons.button("prev", tr("Previous cards"), 56)
	_prev.name = "Prev"
	_prev.custom_minimum_size = Vector2(56, 96)
	_prev.position = Vector2(AREA.position.x + 10, mid - 48)
	_prev.pressed.connect(func(): turn_page(-1))
	add_child(_prev)
	_next = Icons.button("next", tr("Next cards"), 56)
	_next.name = "Next"
	_next.custom_minimum_size = Vector2(56, 96)
	_next.position = Vector2(AREA.end.x - 66, mid - 48)
	_next.pressed.connect(func(): turn_page(1))
	add_child(_next)
	_page_label = Palette.label("", 20)
	_page_label.name = "Page"
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.position = Vector2(AREA.position.x + AREA.size.x / 2.0 - 60, AREA.end.y - 50)
	_page_label.size = Vector2(120, 42)
	add_child(_page_label)
	_hint = Palette.label("", 15, Palette.SELECTED)
	_hint.name = "Hint"
	_hint.position = Vector2(AREA.position.x + 14, AREA.end.y - 56)
	_hint.size = Vector2(300, 50)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	set_deck(deck)


## A filter's dropdown: a tick per choice (any number; none = all), with its icon; "All" clears them.
func _dropdown(kind: String, title: String, codes: Array, names: Array, icons: Array) -> MenuButton:
	var b := MenuButton.new()
	b.name = kind.capitalize() + "Filter"
	b.flat = false
	b.custom_minimum_size = Vector2(150, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.clip_text = true
	b.icon = Icons.texture("filter", 20)
	b.add_theme_font_size_override("font_size", 17)
	var look := chip("Look", Vector2.ZERO)
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, look.get_theme_stylebox("hover" if s != "normal" else "normal"))
	Tactile.dress(b)  # (raised, lit; the tactile look)
	look.free()
	var menu := b.get_popup()
	menu.hide_on_checkable_item_selection = false
	menu.add_theme_constant_override("icon_max_width", 24)
	menu.add_item(tr("All"), 0)
	menu.add_separator()
	for i in codes.size():
		if icons[i] is Texture2D:
			menu.add_icon_check_item(icons[i], names[i], i + 1)
		else:
			menu.add_check_item(names[i], i + 1)
	menu.id_pressed.connect(func(id):
		if id == 0:
			_filter_of(kind).clear()
			page = 0
			_fill()
		else:
			toggle(kind, codes[id - 1]))
	_drops[kind] = [b, codes, names, title]
	return b


func _filter_of(kind: String) -> Array:
	return {"type": type_filter, "rarity": rarity_filter, "set": set_filter}[kind]


## Ticks or unticks a choice of a dropdown ("type", "rarity", "set").
func toggle(kind: String, code: String) -> void:
	var f := _filter_of(kind)
	if f.has(code):
		f.erase(code)
	else:
		f.append(code)
	page = 0
	_fill()


## A dropdown shows its title, or what is ticked.
func _mark_drops() -> void:
	for kind in _drops:
		var d: Array = _drops[kind]
		var f := _filter_of(kind)
		var menu: PopupMenu = d[0].get_popup()
		for i in d[1].size():
			menu.set_item_checked(menu.get_item_index(i + 1), f.has(d[1][i]))
		var picked: Array = range(d[1].size()).filter(func(i): return f.has(d[1][i])).map(func(i): return d[2][i])
		d[0].text = d[3] if picked.is_empty() else ", ".join(picked)
		d[0].tooltip_text = d[3] + (": " + ", ".join(picked) if picked else "")


## The pack has collectible hero cards (Knights of the Frozen Throne's Death Knights).
static func _has_heroes() -> bool:
	return CardDb.collectible().any(func(id): return CardDb.card(id).get("type", "") == "HERO")


## Starts (a deck) or ends (null) building: only usable class tabs are shown; a Standard deck sees Standard cards.
func set_deck(d: Deck) -> void:
	deck = d
	if CardDb.formats().size() > 1:  # a Standard deck is built of Standard cards; browsing: every card
		format_filter = deck.format if deck else "wild"
		var fp := find_child("FormatFilter", true, false)
		if fp:
			(fp.get_node("Format_" + format_filter) as Button).set_pressed_no_signal(true)
			for b in fp.get_children():
				Icons.select(b, b.button_pressed)
			(fp.get_node("Format_wild") as Button).disabled = deck != null and deck.format == "standard"
	if deck:
		tab = deck.card_class()
	elif not tab in Decks.classes_and_neutral():
		tab = Decks.classes_and_neutral()[0]
	for b in _tabs.get_children():
		b.visible = (b.name as String).trim_prefix("Tab") in tabs()
	page = 0
	show_hint("")
	_fill()


## The sets of the pack's collectible cards that the pack names (locales `sets`), in the order of its
## rules.json sets, a rarity's part first (Basic before Classic).
static func set_keys() -> Array:
	var order: Array = Packs.active().rules().get("sets", [])
	var keys := {}
	for id in CardDb.collectible():
		var k := CardText.set_key(id)
		if not keys.has(k) and CardText.term("sets", k) != "":
			keys[k] = true
	var out := keys.keys()
	out.sort_custom(func(a: String, b: String):
		var ia := order.find(a.get_slice(":", 0))
		var ib := order.find(b.get_slice(":", 0))
		return ia < ib or (ia == ib and a.length() > b.length()))
	return out


func tabs() -> Array:
	return [deck.card_class(), "NEUTRAL"] if deck else Decks.classes_and_neutral()


func set_tab(cls: String) -> void:
	tab = cls
	page = 0
	_fill()


## Cards of a tab (the open one by default) matching every filter, sorted by cost and name.
func filtered(of_tab := "") -> Array:
	var out := _matching(tab if of_tab == "" else of_tab, false)
	out.sort_custom(func(a, b):
		var ca := int(CardDb.card(a).get("cost", 0))
		var cb := int(CardDb.card(b).get("cost", 0))
		return ca < cb or (ca == cb and CardText.name(a) < CardText.name(b)))
	return out


## What the search looks in (folded): the card's name and text, its English name, its tribe's and keywords' names in
## the interface's language and in English (a card of every tribe answers to each tribe's name). Kept per game and
## language.
static func search_text(id: String) -> String:
	var at := [Packs.active(), TranslationServer.get_locale()]
	if _search_of != at:
		_search_of = at
		_search = {}
	if not _search.has(id):
		var words := [CardText.name(id), CardText.text(id), CardText.name(id, "en")]
		var race: String = CardDb.card(id).get("race", "")
		var kw := KeywordTips._keywords()
		for lang in [TranslationServer.get_locale(), "en"]:
			var pl := CardText.pack_lang(CardText.hs_locale(lang))
			if race == "ALL":
				var names = CardDb.pack().locale(pl).get("races", {}) if CardDb.pack() else {}
				words.append_array(names.values() if names is Dictionary else [])
			elif race != "":
				words.append(CardText.race(id, lang))
			for k in KeywordTips.keywords_of(id):
				if kw.has(k):
					words.append(str(kw[k].name.get(pl, kw[k].name.en)))
		_search[id] = fold(" ".join(words))
	return _search[id]


static var _search := {}
static var _search_of := []
const _PLAIN := {"àáâãäåā": "a", "çćč": "c", "èéêëēę": "e", "ìíîïī": "i", "ñń": "n", "òóôõöøō": "o", "ùúûüū": "u", "ýÿ": "y",
	"śš": "s", "źżž": "z", "ł": "l", "ß": "ss", "ё": "е"}


## Lower case without accents ("Múrloc" -> "murloc", "Ёж" -> "еж"): how the search compares.
static func fold(s: String) -> String:
	s = s.to_lower()
	for from: String in _PLAIN:
		for ch in from:
			s = s.replace(ch, _PLAIN[from])
	return s


## The cards of a tab that match every filter (first_only: one is enough).
func _matching(t: String, first_only: bool) -> Array:
	var out: Array = []
	var q := fold(query.strip_edges())
	var fmt := "standard" if format_filter == "standard" and not include_tokens else ""
	for id in (CardDb.all_ids() if include_tokens else CardDb.collectible(fmt)):
		var c := CardDb.card(id)
		if include_tokens and c.get("type", "") in ["HERO", "HERO_POWER", "ENCHANTMENT"] and not (c.get("type", "") == "HERO" and c.get("collectible", false)):
			continue
		var classes: Array = c.get("classes", [])  # a multi-class card: under each of its classes, not Neutral
		if (not classes.has(t) if not classes.is_empty() else c.cardClass != t) or (only != null and not only.has(id)):
			continue
		var cost := int(c.get("cost", 0))
		if cost_filter >= 0 and (cost != cost_filter if cost_filter < 7 else cost < 7):
			continue
		if not rarity_filter.is_empty() and not rarity_filter.has(c.get("rarity", "")):
			continue
		if not type_filter.is_empty() and not type_filter.has(c.get("type", "")):
			continue
		if not set_filter.is_empty() and not set_filter.has(CardText.set_key(id)):
			continue
		if q != "" and not search_text(id).contains(q):
			continue
		out.append(id)
		if first_only:
			break
	return out


func page_count() -> int:
	return maxi(1, ceili(filtered().size() / float(PER_PAGE)))


## The nearest tab before (-1) or after (1) the open one with cards that match ("" = none).
func _neighbour(dir: int) -> String:
	var all := tabs()
	var i := all.find(tab) + dir
	while i >= 0 and i < all.size():
		if not _matching(all[i], true).is_empty():
			return all[i]
		i += dir
	return ""


## Turns pages; past the last page of a class comes the next class with cards (then the neutral ones), before the
## first the previous class's last page.
func turn_page(delta: int) -> void:
	var to := page + delta
	if to >= page_count() and _neighbour(1) != "":
		tab = _neighbour(1)
		page = 0
	elif to < 0 and _neighbour(-1) != "":
		tab = _neighbour(-1)
		page = page_count() - 1
	else:
		page = clampi(to, 0, page_count() - 1)
	_fill()


func shown_cards() -> Array:
	return _grid.get_children().map(func(c): return c.card_id)


func _fill() -> void:
	_on_hover(null, false)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var ids := filtered()
	var pages := maxi(1, ceili(ids.size() / float(PER_PAGE)))
	page = clampi(page, 0, pages - 1)
	for id in ids.slice(page * PER_PAGE, (page + 1) * PER_PAGE):
		var cv := CardView.make(id, CARD_SCALE)
		cv.clicked.connect(func(v): click_card(v.card_id))
		TouchInput.act_on_tap(cv, click_card.bind(id))  # a long press only shows it big
		cv.hovered.connect(_on_hover)
		if deck and deck.count(id) > 0:
			var badge := PanelContainer.new()  # the copies in the deck, on a dark plate inside the card's top right corner
			badge.name = "Copies"
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var st := Palette.raw_box(Color(0.1, 0.07, 0.05, 0.92), 8, Frames.GOLD, 2)
			st.content_margin_left = 7
			st.content_margin_right = 7
			badge.add_theme_stylebox_override("panel", Tactile.panel(st))
			var n := Palette.label("×%d" % deck.count(id), 18, Palette.ATTACK)
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(n)
			cv.add_child(badge)
			badge.position = Vector2(cv.size.x - badge.get_combined_minimum_size().x - 6, 8)
		_grid.add_child(cv)
	_empty.visible = ids.is_empty()
	_page_label.text = "%d / %d" % [page + 1, pages]
	_prev.disabled = page == 0 and _neighbour(-1) == ""
	_next.disabled = page >= pages - 1 and _neighbour(1) == ""
	var col := Palette.of_class(tab)
	_area.add_theme_stylebox_override("panel", Tactile.panel(Palette.box(col.darkened(0.78), 12, col.darkened(0.2), 2)))
	for b: Button in _tabs.get_children():
		var cls := (b.name as String).trim_prefix("Tab")
		var on := cls == tab
		b.custom_minimum_size = Vector2(78, 56 if on else 46)
		var st: StyleBoxFlat
		if on:  # the open tab: lit, taller, and joined to the card area under it
			st = Palette.box(col.darkened(0.78), 12, col.darkened(0.2), 2)
			st.border_width_bottom = 0
			st.expand_margin_bottom = 2
		else:
			st = Palette.box(Palette.of_class(cls).darkened(0.55), 10, Color(0, 0, 0, 0.5), 1)
			st.border_width_bottom = 0
		st.corner_radius_bottom_left = 0
		st.corner_radius_bottom_right = 0
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, st)
		Tactile.dress(b)  # (raised, lit; the tactile look)
		b.modulate = Color.WHITE if on else Color(0.75, 0.75, 0.75)
	for b in find_children("Cost*", "Button", true, false):
		b.set_pressed_no_signal(b.name == "Cost%d" % cost_filter)
	_mark_drops()


func show_hint(text: String) -> void:
	_hint.text = text


func click_card(id: String) -> void:
	if deck == null:
		picked.emit(id)
		return
	var why := deck.add(id)
	show_hint(why)
	if why != "" and Deck.recipe(id) and not deck.arena and not deck.cards.has(id):
		whole_deck.emit(id)
	_fill()
	if why == "":
		changed.emit()


## The big card beside the hovered one, with its keyword tips.
func _on_hover(v: EntityView, on: bool) -> void:
	if _tooltip:
		_tooltip.queue_free()
		_tooltip = null
	if _tips:
		_tips.queue_free()
		_tips = null
	if on:
		_tooltip = CardView.make((v as CardView).card_id, 1.9)
		_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tooltip.z_index = 50
		_tooltip.top_level = true  # screen coordinates, at full size even in a scaled-down view
		var r := v.get_global_rect()
		var x := r.end.x + 10 if r.end.x + 10 + _tooltip.size.x < 1270 else r.position.x - _tooltip.size.x - 10
		_tooltip.position = Vector2(x, clampf(r.position.y - 40, 8, 712 - _tooltip.size.y))
		add_child(_tooltip)
		_tips = KeywordTips.make(_tooltip.card_id)
		_tips.z_index = 50
		_tips.top_level = true
		if _tips.get_child_count() > 0:
			add_child(_tips)
			_tips.beside(Rect2(_tooltip.position, _tooltip.size))


## A filter button: dark when off, lit with a gold edge when on.
static func chip(id: String, min_size: Vector2) -> Button:
	var b := Button.new()
	b.name = id
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", 17)
	var off := Palette.box(Color(0.1, 0.07, 0.05, 0.85), 8, Color("6b5320"), 1)
	var hover := Palette.box(Color(0.18, 0.13, 0.08, 0.9), 8, Color("a8873a"), 1)
	var on := Palette.box(Color(0.36, 0.26, 0.1, 0.95), 8, Frames.GOLD, 2)
	for st: StyleBoxFlat in [off, hover, on]:
		st.content_margin_left = 8
		st.content_margin_right = 8
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	Tactile.dress(b)  # (raised, lit; the tactile look)
	b.add_theme_color_override("font_pressed_color", Color("fff3c4"))
	b.add_theme_color_override("font_hover_pressed_color", Color("fff3c4"))
	b.pressed.connect(Sound.play.bind("click"))
	return b


class _Crystal:
	extends Control
	var value := 0
	var plus := false

	func _draw() -> void:
		Frames.mana(self, size / 2.0, value, 15)
		if plus:
			var font := ThemeDB.fallback_font
			draw_string_outline(font, size / 2.0 + Vector2(9, -6), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color.BLACK)
			draw_string(font, size / 2.0 + Vector2(9, -6), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
