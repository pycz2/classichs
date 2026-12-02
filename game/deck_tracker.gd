class_name DeckTracker
extends RefCounted
## Deck tracker data: the starting deck with the cards left and the chance to
## draw each one next, and what the opponent played (public information only).


static func _counts(ids: Array) -> Array:
	var d := Deck.new()
	d.cards.assign(ids)
	return d.sorted_counts()


## The deck's cards the view knows: its list, and the known cards shuffled into it later (shuffled_in).
static func _deck_ids(g: GameView, p: int) -> Array:
	var listed := {}
	for e in g.players[p].deck:
		listed[e.id] = true
	var known := _shuffled(g, p)
	return g.players[p].deck.map(func(e): return e.card_id) + known.keys().filter(func(id): return not listed.has(id)).map(func(id): return known[id])


## Entity id -> card of the cards shuffled into player p's deck that are still there and that the viewer knows
## (its event names the card: a card it saw; the engine leaves the name out of one it could not know).
static func _shuffled(g: GameView, p: int) -> Dictionary:
	var out := {}
	for entry in g.history:
		for ev in entry.get("events", []):
			if ev.type in ["to_deck", "add_to_deck"] and int(ev.get("player", -1)) == p:
				var c := HistoryText._deck_card(ev)
				out[int(ev.entity)] = c
	for id in out.keys():
		var e := g.ent(id)
		if out[id] == "" or (e != null and (e.zone != "DECK" or e.controller != p)):
			out.erase(id)  # hidden, or no longer in that deck (drawn, played, moved)
	return out


## The known cards shuffled into player p's deck that are still there (the opponent's deck too).
static func shuffled_in(g: GameView, p: int) -> Array:
	return _shuffled(g, p).values()


## [{card, total, left, chance}] for the starting deck (cards put into the deck
## later count too, the known ones); chance = copies left / cards in the deck (the next draw).
static func deck_view(g: GameView, p: int) -> Array:
	var n: int = maxi(g.players[p].deck.size(), g.players[p].deck_count)
	var left := {}
	for r in _counts(_deck_ids(g, p)):
		left[r[0]] = r[1]
	var start: Array = g.start_decks[p] if not g.start_decks[p].is_empty() else _deck_ids(g, p)
	var out := []
	var seen := {}
	for r in _counts(start + _deck_ids(g, p)):
		if seen.has(r[0]):
			continue
		seen[r[0]] = true
		var total: int = start.count(r[0])
		var l: int = left.get(r[0], 0)
		out.append({"card": r[0], "total": maxi(total, l), "left": l, "chance": float(l) / n if n > 0 else 0.0})
	return out


## Card ids the opponent of viewer played, in order; "" = a Secret not revealed yet.
static func opponent_played(g: GameView, viewer: int) -> Array:
	var out := []
	for entry in g.history:
		for ev in entry.events:
			if ev.type == "play" and ev.get("player", -1) == 1 - viewer:
				var e := g.ent(ev.entity)
				out.append("" if ev.get("secret", false) and e and e.zone == "SECRET" else ev.card)
	return out


## [{card, count}] the opponent played, in the order first played; each hidden
## Secret ("") is a row of its own.
static func opponent_counts(g: GameView, viewer: int) -> Array:
	var out := []
	var rows := {}
	for c in opponent_played(g, viewer):
		if rows.has(c):
			rows[c].count += 1
			continue
		var r := {"card": c, "count": 1}
		out.append(r)
		if c != "":
			rows[c] = r
	return out
