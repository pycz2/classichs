class_name Decks
extends RefCounted
## The active pack's classes and champions (rules.json `classes`), and the ready decks
## a player starts with (Basic decks; a pack's own decks/*.json).

static var _heroes := {}  # class -> champion card id, in the pack's order


static func reset() -> void:
	_heroes = {}


## class -> champion card id of every playable class.
static func heroes() -> Dictionary:
	if _heroes.is_empty() and Packs.active():
		for c in Packs.active().rules().get("classes", []):
			if c is Dictionary and c.has("champion") and c.get("playable", true):
				_heroes[str(c.id)] = str(c.champion)
	return _heroes


## The playable classes in the pack's order.
static func classes() -> Array:
	return heroes().keys()


## The playable classes and the neutral one(s) (collection tabs).
static func classes_and_neutral() -> Array:
	var out := classes()
	for c in Packs.active().rules().get("classes", []) if Packs.active() else []:
		if c is Dictionary and c.get("neutral", false):
			out.append(str(c.id))
	return out


static func hero(card_class: String) -> String:
	return heroes().get(card_class, "")


static func card_class(hero_id: String) -> String:
	var c = heroes().find_key(hero_id)
	return c if c != null else ""


## Neutral cards that fill a class deck, in priority order (rules.json constructed.starter_core).
static func neutral_core() -> Array:
	return Packs.active().rules().get("modes", {}).get("constructed", {}).get("starter_core", [])


## The format of a deck of these cards in a game (contract 2): "standard" when every card is one of its Standard
## cards (rules.json `formats`; a game with one format: always), else "wild".
static func format_of(cards: Array, pack: Pack) -> String:
	if pack == null or pack == Packs.active():
		return "wild" if CardDb.wild_only(cards) else "standard"
	var formats: Dictionary = pack.rules().get("formats", {})
	if not formats.has("wild") or not formats.get("standard") is Dictionary:
		return "standard"
	var sets: Array = formats.standard.get("sets", pack.rules().get("modes", {}).get("constructed", {}).get("sets", ["VANILLA"]))
	var out_of: Array = formats.standard.get("exclude", [])
	var std := {}
	for c in pack.cards():
		if c is Dictionary and c.get("collectible", false) and sets.has(c.get("set", "")) and not out_of.has(c.get("id")):
			std[c.id] = true
	return "wild" if cards.any(func(id): return not std.has(id)) else "standard"


## Two copies of every Basic card of the class (of a format's cards: "standard" leaves out the Hall of Fame),
## then neutral core cards up to 30; a pack without Basic cards gives its own ready deck of that champion.
static func basic(card_class: String, format := "") -> Array:
	var deck: Array = []
	for id in CardDb.collectible(format):
		var c := CardDb.card(id)
		if c.cardClass == card_class and c.get("rarity", "") == "FREE":
			deck.append_array([id, id])
	for id in neutral_core():
		for i in 2:
			if deck.size() < 30:
				deck.append(id)
	if deck.size() < 30:
		for d in ready():
			if d.champion == hero(card_class):
				return d.cards.duplicate()
	return deck


## The pack's deck templates (decks/*.json), of one class or all: [{key, name, description, deck, format}];
## a new deck may start as a copy of one (DeckListView) and takes its format (its cards': format_of). The name: the pack's `decks` term of the
## file name, else the file's `name`; the description: its `description` ({lang: text} or a text).
static func templates(card_class := "") -> Array:
	var out := []
	for r in ready():
		var d := Deck.from_dict({"name": "", "hero": r.champion, "cards": r.cards})
		if d == null or (card_class != "" and d.card_class() != card_class):
			continue
		d.name = CardText.term("decks", r.key)
		if d.name == "":
			d.name = str(r.get("name", r.key))
		out.append({"key": r.key, "name": d.name, "deck": d, "format": d.format,
			"description": Packs.active().text_of(r.get("description", ""), Settings.language())})
	return out


## The pack's ready decks (decks/*.json, by file name): [{name, champion, cards, code?, key}].
static func ready() -> Array:
	var p := Packs.active()
	var out := []
	for f in p.files() if p else []:
		if f.begins_with("decks/") and f.ends_with(".json"):
			var d = p.json(f)
			if d is Dictionary and d.get("cards") is Array and d.has("champion"):
				var e: Dictionary = d.duplicate()
				e.key = f.get_file().get_basename()
				out.append(e)
	return out
