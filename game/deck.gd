class_name Deck
extends RefCounted
## A player's deck: name, hero and 30 card ids. The deck-building rules are the engine's.

const SIZE := 30
const NAME_MAX := 60

var name := ""
var hero := "HERO_08"
var cards: Array[String] = []
## An Arena deck: drafted, so any number of copies of a card.
var arena := false
## The deck's format in a game with Standard and Wild (contract 2): "standard" or "wild". A deck is made in one;
## a Standard deck takes only Standard cards (a card out of Standard makes it Wild: an old deck, an imported code),
## make_wild() is one-way, and a Wild deck becomes Standard again only when every card is Standard (make_standard).
var format: String:
	get:
		return "wild" if _wild or (not arena and Decks.format_of(cards, Packs.active()) == "wild") else "standard"
	set(v):
		_wild = v == "wild"
var _wild := false
## The servers it is kept on too: server url -> {id: the server's deck id, at: its time there
## when this copy last matched it} (DeckListView keeps them in sync).
var servers := {}
## The deck's own card back and hero art (Looks; "" = the player's: the account's on a server, else this device's).
var card_back := ""
var hero_skin := ""


func card_class() -> String:
	return Decks.card_class(hero)


## A card that stands for a whole deck (the pack's rules.json `deck_recipes`: Whizbang the Wonderful): it goes alone.
static func recipe(id: String) -> bool:
	var p := Packs.active()
	return p != null and p.rules().get("deck_recipes", {}).has(id)


## A Wild deck in a game with both formats (an Arena deck never is).
func wild_only() -> bool:
	return not arena and format == "wild" and CardDb.formats().has("wild")


## A Standard deck becomes Wild.
func make_wild() -> void:
	_wild = true


## A Wild deck becomes Standard, only when every card is a Standard one (false: it stays Wild).
func make_standard() -> bool:
	_wild = false
	return format == "standard"


## The number of cards of the finished deck: 1 for a recipe card alone, else SIZE.
func goal() -> int:
	return 1 if not arena and cards.size() == 1 and recipe(cards[0]) else SIZE


func count(id: String) -> int:
	return cards.count(id)


## Why id can't be added ("" = it can): the engine's deck rules.
func can_add(id: String) -> String:
	if not CardDb.has(id):  # (the engine drops unknown ids from a deck it reads)
		return TranslationServer.translate("This card can't be put in a deck")
	if not arena and format == "standard" and Decks.format_of([id], Packs.active()) == "wild":
		return TranslationServer.translate("This card is not in Standard: make the deck Wild to add it")
	var why := Rules.deck_error({"hero": hero, "cards": Array(cards) + [id], "arena": arena})
	return "" if why.begins_with("A deck needs exactly 30 cards") else Rules.tr_error(why)


func add(id: String) -> String:
	var why := can_add(id)
	if why == "":
		cards.append(id)
	return why


func remove(id: String) -> bool:
	var i := cards.find(id)
	if i < 0:
		return false
	cards.remove_at(i)
	return true


## Why the deck can't be played ("" = it is complete and legal), from the engine.
func validate() -> String:
	return Rules.validate({"hero": hero, "cards": Array(cards), "arena": arena})


## [card id, copies] sorted by cost, then name.
func sorted_counts() -> Array:
	var seen := {}
	for id in cards:
		seen[id] = seen.get(id, 0) + 1
	var out: Array = []
	for id in seen:
		out.append([id, seen[id]])
	out.sort_custom(func(a, b):
		var ca := int(CardDb.card(a[0]).get("cost", 0))
		var cb := int(CardDb.card(b[0]).get("cost", 0))
		return ca < cb or (ca == cb and CardText.name(a[0]) < CardText.name(b[0])))
	return out


func to_dict() -> Dictionary:
	var d := {"name": name, "hero": hero, "cards": cards.duplicate(), "format": format}
	if arena:
		d["arena"] = true
		d.erase("format")
	if not servers.is_empty():
		d["servers"] = servers.duplicate(true)
	for k in ["card_back", "hero_skin"]:
		if get(k) != "":
			d[k] = get(k)
	return d


## The deck as a server takes it to play (queue, invite): no notes of this device (servers), no format (the game's
## format decides; deck_save sends it).
func to_message() -> Dictionary:
	var d := to_dict()
	d.erase("servers")
	d.erase("format")
	return d


## A deck from saved data; unknown fields are ignored. Card ids that no longer
## exist are dropped (they could never be played); a bad structure or an
## unknown hero gives null.
static func from_dict(d: Variant) -> Deck:
	if not d is Dictionary or not d.get("hero") is String or not d.get("cards") is Array:
		return null
	if not Decks.heroes().values().has(d.hero):
		return null
	var deck := Deck.new()
	deck.name = str(d.get("name", "")).left(NAME_MAX)
	deck.hero = d.hero
	deck.arena = d.get("arena", false) == true
	deck._wild = d.get("format") == "wild"  # (none: an old deck, its cards say which)
	for k in ["card_back", "hero_skin"]:
		if d.get(k) is String and d[k].length() <= 40:
			deck.set(k, d[k])
	var on = d.get("servers")
	if on is Dictionary:
		for url in on:
			if on[url] is Dictionary and int(on[url].get("id", 0)) > 0:
				deck.servers[str(url)] = {"id": int(on[url].id), "at": int(on[url].get("at", 0))}
	for id in d.cards:
		if not id is String:
			return null
		if CardDb.has(id):
			deck.cards.append(id)
	return deck
