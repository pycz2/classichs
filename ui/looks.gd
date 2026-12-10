class_name Looks
extends RefCounted
## A player's looks (0.79): the card back and the hero art (a hero skin). A deck may have its own (Deck.card_back,
## Deck.hero_skin); else the player's: on a server the account's (one back for all its sub-games, a hero art per
## class: ServerLink.me, `set_looks`), in local play this device's (Settings card_back, hero_skins). In a match each
## side shows its owner's (server/README.md, "Looks"; code play's hello): a back this version does not offer shows
## the default (CardBacks.shown), a skin this device has no picture of the base hero (skin_of).

## The hero skins of the eras (HearthstoneJSON's HERO_SKINS up to its last version), by the hero they dress. One is
## offered and shown when the active pack has its picture (Art.texture: a media pack with them).
const SKINS := {"HERO_01": ["HERO_01a"], "HERO_02": ["HERO_02a", "HERO_02b", "HERO_02c"], "HERO_03": ["HERO_03a"],
	"HERO_04": ["HERO_04a", "HERO_04b", "HERO_04c"], "HERO_05": ["HERO_05a"], "HERO_06": ["HERO_06a", "HERO_06b"],
	"HERO_07": ["HERO_07a", "HERO_07b"], "HERO_08": ["HERO_08a", "HERO_08b"], "HERO_09": ["HERO_09a", "HERO_09b"]}
## Their names in the game's languages (the cards' own, HearthstoneJSON 31761).
const NAMES := {
	"HERO_01a": {"en": "Magni Bronzebeard", "ru": "Магни Бронзобород", "de": "Magni Bronzebart", "fr": "Magni Barbe-de-Bronze", "es": "Magni Barbabronce", "pt_BR": "Magni Barbabronze", "it": "Magni Barbabronzea", "pl": "Magni Miedziobrody"},
	"HERO_02a": {"en": "Morgl the Oracle", "ru": "Оракул Моргл", "de": "Morgl das Orakel", "fr": "Morgl l'Oracle", "es": "Morgl el Oráculo", "pt_BR": "Morgl, o Oráculo", "it": "Morgl l'Oracolo", "pl": "Wieszcz Morgl"},
	"HERO_02b": {"en": "King Rastakhan", "ru": "Король Растахан", "de": "König Rastakhan", "fr": "Roi Rastakhan", "es": "Rey Rastakhan", "pt_BR": "Rei Rastakhan", "it": "Re Rastakhan", "pl": "Król Rastakan"},
	"HERO_02c": {"en": "The Thunder King", "ru": "Властелин Грома", "de": "Der Donnerkönig", "fr": "Le roi-tonnerre", "es": "El Rey del Trueno", "pt_BR": "O Rei Trovão", "it": "Re del Tuono", "pl": "Król Gromu"},
	"HERO_03a": {"en": "Maiev Shadowsong", "ru": "Майев Песнь Теней", "de": "Maiev Schattensang", "fr": "Maiev Chantelombre", "es": "Maiev Cantosombrío", "pt_BR": "Maiev Cantonegro", "it": "Maiev Cantombroso", "pl": "Maiev Pieśń Cienia"},
	"HERO_04a": {"en": "Lady Liadrin", "ru": "Леди Лиадрин", "de": "Lady Liadrin", "fr": "Dame Liadrin", "es": "Lady Liadrin", "pt_BR": "Lady Liadrin", "it": "Dama Liadrin", "pl": "Lady Liadrin"},
	"HERO_04b": {"en": "Prince Arthas", "ru": "Принц Артас", "de": "Prinz Arthas", "fr": "Prince Arthas", "es": "Príncipe Arthas", "pt_BR": "Príncipe Arthas", "it": "Principe Arthas", "pl": "Książę Arthas"},
	"HERO_04c": {"en": "Sir Annoy-O", "ru": "Сэр Раздражаль", "de": "Sir Nerv-O", "fr": "Messire Ennuy-O", "es": "Sir Plasta", "pt_BR": "Dom Azucrina", "it": "Ser Fastidion", "pl": "Sir Wkurz-ON"},
	"HERO_05a": {"en": "Alleria Windrunner", "ru": "Аллерия Ветрокрылая", "de": "Alleria Windläufer", "fr": "Alleria Coursevent", "es": "Alleria Brisaveloz", "pt_BR": "Alleria Correventos", "it": "Alleria Ventolesto", "pl": "Alleria Bieżywiatr"},
	"HERO_06a": {"en": "Lunara", "ru": "Лунара", "de": "Lunara", "fr": "Lunara", "es": "Lunara", "pt_BR": "Lunara", "it": "Lunara", "pl": "Lunara"},
	"HERO_06b": {"en": "Elise Starseeker", "ru": "Элиза Звездочет", "de": "Elise Sternensucher", "fr": "Élise Cherchétoile", "es": "Elise Buscaestelar", "pt_BR": "Elise Mirestela", "it": "Elise Cercastelle", "pl": "Eliza Astrowidząca"},
	"HERO_07a": {"en": "Nemsy Necrofizzle", "ru": "Немси Некропшик", "de": "Nemsy Nimmertot", "fr": "Nemsie Nécroflop", "es": "Nemsy Necrochispa", "pt_BR": "Nemsis Necrochispa", "it": "Nemsy Frizzatenebre", "pl": "Nomka Nekrofizia"},
	"HERO_07b": {"en": "Mecha-Jaraxxus", "ru": "Меха-Джараксус", "de": "Mecha-Jaraxxus", "fr": "Méca-Jaraxxus", "es": "Mecajaraxxus", "pt_BR": "Meca-Jaraxxus", "it": "Robo-Jaraxxus", "pl": "Mecha-Jaraxxus"},
	"HERO_08a": {"en": "Medivh", "ru": "Медив", "de": "Medivh", "fr": "Medivh", "es": "Medivh", "pt_BR": "Medivh", "it": "Medivh", "pl": "Medivh"},
	"HERO_08b": {"en": "Khadgar", "ru": "Кадгар", "de": "Khadgar", "fr": "Khadgar", "es": "Khadgar", "pt_BR": "Hadggar", "it": "Khadgar", "pl": "Khadgar"},
	"HERO_09a": {"en": "Tyrande Whisperwind", "ru": "Тиранда Шелест Ветра", "de": "Tyrande Wisperwind", "fr": "Tyrande Murmevent", "es": "Tyrande Susurravientos", "pt_BR": "Tyrande Murmuréolo", "it": "Tyrande Soffiabrezza", "pl": "Tyrande Szept Wiatru"},
	"HERO_09b": {"en": "Madame Lazul", "ru": "Мадам Лазул", "de": "Madame Lazul", "fr": "Madame Lazul", "es": "Madame Lazul", "pt_BR": "Madame Lazul", "it": "Madame Lazul", "pl": "Madame Lazul"},
}


## The skins of a hero this device can show (the active pack has their pictures).
static func skins(hero: String) -> Array:
	return SKINS.get(hero, []).filter(func(s: String) -> bool: return Art.texture(s) != null)


## What a hero's portrait shows: the skin when it is one of that hero's and this device has its picture, else the hero
## (a replaced hero, Lord Jaraxxus, keeps its own).
static func skin_of(hero: String, skin: String) -> String:
	return skin if skin != "" and SKINS.get(hero, []).has(skin) and Art.texture(skin) != null else hero


## A hero's or a skin's name in the interface language.
static func hero_name(id: String) -> String:
	if not NAMES.has(id):
		return CardText.name(id)
	var lang := TranslationServer.get_locale()
	return NAMES[id].get(lang, NAMES[id].get(lang.get_slice("_", 0), NAMES[id].en))


## The player's card back: the account's on a server (link), else this device's ("" = the default).
static func my_back(link: ServerLink = null) -> String:
	return str(link.me.get("card_back", "")) if link else str(Settings.data.get("card_back", ""))


## The player's hero art for a class ("" = the base hero): the account's on a server (link), else this device's.
static func my_skin(cls: String, link: ServerLink = null) -> String:
	var all = link.me.get("hero_skins") if link else Settings.data.get("hero_skins")
	return str(all.get(cls, "")) if all is Dictionary else ""


## What a deck shows: {back, hero}, the deck's own, else the player's (my_back, my_skin of its class).
static func of_deck(d: Deck, link: ServerLink = null) -> Dictionary:
	return {"back": d.card_back if d.card_back != "" else my_back(link),
		"hero": d.hero_skin if d.hero_skin != "" else my_skin(d.card_class(), link)}


## Keeps the player's card back: the account's on a server (link: `set_looks`), else this device's.
static func set_back(back: String, link: ServerLink = null) -> void:
	if link:
		link.me["card_back"] = back
		link.send({"t": "set_looks", "card_back": back})
	else:
		Settings.data.card_back = back
		Settings.save()


## Keeps the player's hero art for a class ("" = the base hero), on the server (link) or this device.
static func set_skin(cls: String, skin: String, link: ServerLink = null) -> void:
	var had = link.me.get("hero_skins") if link else Settings.data.get("hero_skins")
	var all: Dictionary = had.duplicate() if had is Dictionary else {}
	if skin == "":
		all.erase(cls)
	else:
		all[cls] = skin
	if link:
		link.me["hero_skins"] = all
		link.send({"t": "set_looks", "hero_skins": {cls: skin}})
	else:
		Settings.data.hero_skins = all
		Settings.save()


## Opens the grid of card backs (this version's: CardBacks) over host; none: the player's default first ("").
static func pick_back(host: Node, current: String, none := "") -> Picker:
	var ids: Array = ([""] if none != "" else []) + CardBacks.NAMES + CardBacks.era_backs()
	return Picker.open(host, TranslationServer.translate("Card back"), ids, current,
		func(ci: CanvasItem, r: Rect2, id: String): CardBacks.draw(ci, r, none if id == "" else id),
		func(id: String) -> String: return default_tip(CardBacks.label(none)) if id == "" else CardBacks.label(id), Vector2(96, 136))


## Opens the grid of a hero's portraits (the hero and the skins this device has) over host; none: as pick_back.
static func pick_hero(host: Node, hero: String, current: String, none := "") -> Picker:
	var ids: Array = ([""] if none != "" else []) + [hero] + skins(hero)
	return Picker.open(host, TranslationServer.translate("Hero portrait"), ids, current if current != "" or none != "" else hero,
		func(ci: CanvasItem, r: Rect2, id: String): Art.paint_in(ci, r, skin_of(hero, none if id == "" else id), "arch", "hero"),
		func(id: String) -> String: return default_tip(hero_name(skin_of(hero, none))) if id == "" else hero_name(id), Vector2(104, 112))


## The tip of the "the player's own" choice of a deck.
static func default_tip(name: String) -> String:
	return TranslationServer.translate("Your usual one: %s") % name


## A picture to click: a card back or a hero's portrait (paint(ci, rect, id)), its name as the tooltip (a long
## press on touch); marked: the chosen one, in a gold ring.
class Swatch:
	extends Button
	var id := ""
	var paint: Callable
	var marked := false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4)
		if paint.is_valid():
			paint.call(self, r, id)
		if marked or is_hovered():
			draw_style_box(Palette.raw_box(Color.TRANSPARENT, 8, Color(Frames.GOLD, 1.0 if marked else 0.5), 3 if marked else 2), r.grow(3))


## A window of choices in a scrolling grid (card backs, hero portraits): each drawn by paint with its name on hover,
## the current one marked; a click picks it (picked) and closes the window; Esc or a click outside closes it.
class Picker:
	extends Control
	signal picked(id: String)

	static func open(host: Node, title: String, ids: Array, current: String, paint: Callable, label: Callable, cell: Vector2) -> Picker:
		var p := Picker.new()
		p.name = "LooksPicker"
		p.z_index = 100
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.7)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed:
				p.close())
		p.add_child(dim)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(center)
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", Tactile.panel(Palette.frame(Color(0.11, 0.075, 0.045, 1.0))))
		center.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 12)
		panel.add_child(box)
		box.add_child(Palette.label(title, 26, Palette.ATTACK))
		var cols := clampi(ids.size(), 2, 6)
		var gap := 10
		var scroll := ScrollContainer.new()
		scroll.name = "Scroll"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var rows := ceili(ids.size() / float(cols))
		scroll.custom_minimum_size = Vector2(cols * (cell.x + gap) + 16, minf(rows, 3.5) * (cell.y + gap))
		box.add_child(scroll)
		var grid := GridContainer.new()
		grid.name = "Grid"
		grid.columns = cols
		grid.add_theme_constant_override("h_separation", gap)
		grid.add_theme_constant_override("v_separation", gap)
		scroll.add_child(grid)
		for id: String in ids:
			var b := Swatch.new()
			b.name = "Choice_" + (id if id != "" else "default").replace(":", "_")
			b.id = id
			b.paint = paint
			b.marked = id == current
			b.custom_minimum_size = cell
			b.tooltip_text = label.call(id)
			b.pressed.connect(func():
				p.picked.emit(id)
				p.close())
			grid.add_child(b)
		host.add_child(p)
		return p

	func close() -> void:
		if get_parent():
			get_parent().remove_child(self)
		queue_free()

	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close()
