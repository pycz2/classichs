class_name CardLayout
extends RefCounted
## How each card's name, text and tribe sit on the card, per language. The client fits them itself (at(), auto): at the
## card's current size the biggest sizes whose lines fit the frame's boxes without running into a gem, the lines
## evened out, kept per card × language × size. A pack may carry hand-set layouts (layout/<lang>.json: the text size,
## the name size and the text's lines; the Classic pack's come from data/card_layout/<lang>.json, written in the card
## lab, ui/card_lab.gd): with auto off they are used where a card has one. problems() checks what a card gets.

const DIR := "res://data/card_layout"
const LANGS := ["en", "ru", "de", "fr", "es", "pt_BR", "it", "pl"]
## At card scale 1 (CardView.SIZE 120x170).
const NAME_BOX := Rect2(Vector2(6, 86), Vector2(108, 16))
const TEXT_BOX := Rect2(Vector2(12, 106), Vector2(96, 52))
## How much tighter than the font's own line height the text lines are (in sizes).
const LEADING_CUT := 0.25
## A long text's lines may come closer (a layout's "tight") before its size goes down.
const TIGHT_CUT := 0.4
## Where the stat gems sit (attack, then health, armour or durability): in the card's bottom corners,
## sticking out of the card a little, so the text box keeps its corners.
const ATTACK_AT := Vector2(10, 161)
const HEALTH_AT := Vector2(110, 161)
## The gems the text must not run into (minions, weapons, heroes): centre and radius.
## (The attack gem's sword points up to the left, out of the card: Frames.attack's blade.)
const GEMS := [[ATTACK_AT, 16.0], [HEALTH_AT, 16.0]]
const GEM_TYPES := ["MINION", "WEAPON", "HERO"]
## The rarity gem under the name (CardView: Frames.rarity, its shadow included); a minion's sits 4 higher, on its
## bent banner.
const RARITY_AT := Vector2(60, 104.5)
const RARITY_R := 5.5
## The biggest and the smallest sizes at card scale 1 (at scale k: times k, rounded): the text, the name, the tribe.
## The smallest text is the last resort of the very longest, readable on the big card.
const TEXT_MAX := 12
const TEXT_MIN := 5
const NAME_MAX := 12
const NAME_MIN := 6
const RACE_MAX := 8
const RACE_MIN := 6
## The tribe's plate goes between the stat gems: its width at most (scale 1), its margin each side.
const RACE_ROOM := 66.0
const RACE_PAD := 5.0

## Whether every card is fitted by the client (true), or a pack's hand-set layouts are used where it has them.
static var auto := true
static var _data := {}  # lang -> card id -> hand-set {text, name, lines, valign?, dy?}
static var _fitted := {}  # lang -> "card id|scale|args|auto" -> at()'s entry
## "ways|obstacles|scale|size" -> _try()'s answer: kept for good (a text fits the same in any pack).
static var _tried := {}


static func reset() -> void:
	_data = {}
	_fitted = {}


static func _lang(lang: String) -> Dictionary:
	if not _data.has(lang):
		var p := CardDb.pack()
		var d = p.json("layout/%s.json" % lang) if p else null
		_data[lang] = d.duplicate(true) if d is Dictionary else {}
	return _data[lang]


## A card's hand-set layout in a language (scale 1): text and name sizes, lines (rich lines: [b]bold[/b], [lb] for
## "["), valign ("top"; else centred), dy (a shift, px); without one, small sizes to start from.
static func of(card_id: String, lang: String) -> Dictionary:
	return _lang(lang).get(card_id, {"text": 8, "name": 10})


## How a card is drawn at card scale k (its size / CardView.SIZE): {text, name, race: font sizes at that scale,
## lines: rich lines, valign, tight (its lines closer), dy (at scale 1), p: the text's TextParagraph}.
## args: its "{0}"… in a game (a Jade card's next Golem), fitted anew. Kept: it costs nothing the next time.
static func at(card_id: String, lang: String, k := 1.0, args := []) -> Dictionary:
	k = snappedf(k, 0.01)
	var by_card: Dictionary = _fitted.get_or_add(lang, {})
	var key := "%s|%s|%s|%s" % [card_id, k, args, auto]
	if not by_card.has(key):
		var loc := CardText.hs_locale(lang)
		var rich := CardText.rich(card_id, loc, 0, args)
		var hand: Dictionary = _lang(lang).get(card_id, {}) if not auto and args.is_empty() else {}
		var e: Dictionary
		if hand.has("text"):
			e = hand.duplicate(true)
			e.text = int(int(hand.text) * k)
			e.name = int(int(hand.name) * k)
			if not hand.has("lines"):  # its own text, wrapped
				var sp := _spans_of(rich)
				e.lines = _lines_of(_build(sp, e.text, (TEXT_BOX.size.x - 4) * k), sp)
		else:
			e = fit_text(rich, obstacles(card_id), CardText.raw(card_id, loc, args).contains("[x]"), k).duplicate()
			e.name = name_size(CardText.name(card_id, loc), k)
		e.race = race_size(CardText.race(card_id, loc), k)
		if not e.has("p"):
			e.p = _drawn(e.lines, e.text, TIGHT_CUT if e.get("tight", false) else LEADING_CUT)
		by_card[key] = e
	return by_card[key]


## The biggest name size at scale k that fits the name box.
static func name_size(name: String, k := 1.0) -> int:
	var n := roundi(NAME_MAX * k)
	while n > roundi(NAME_MIN * k) and not name_fits(name, n, k):
		n -= 1
	return n


static func name_fits(name: String, size: int, k := 1.0) -> bool:
	return name_font().get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= NAME_BOX.size.x * k


## The biggest tribe size at scale k whose plate fits between the stat gems.
static func race_size(race: String, k := 1.0) -> int:
	var n := roundi(RACE_MAX * k)
	while n > roundi(RACE_MIN * k) and not race_fits(race, n, k):
		n -= 1
	return n


static func race_fits(race: String, size: int, k := 1.0) -> bool:
	return race == "" or name_font().get_string_size(race, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 2 * RACE_PAD * k <= RACE_ROOM * k


## What a card's text must keep clear of ([centre, radius] at scale 1): the stat gems of a minion, weapon or hero,
## and the rarity gem under its name.
static func obstacles(card_id: String) -> Array:
	var c := CardDb.card(card_id)
	var out: Array = GEMS.duplicate() if c.get("type") in GEM_TYPES else []
	if str(c.get("rarity", "")) != "":
		out.append([RARITY_AT - Vector2(0, 4 if c.get("type") == "MINION" else 0), RARITY_R])
	return out


## Whether a card's text fits at a size at scale k (one step over its own must not: the biggest that fits).
static func fits(card_id: String, lang: String, k: float, size: int) -> bool:
	var loc := CardText.hs_locale(lang)
	var rich := CardText.rich(card_id, loc)
	return not _try(_ways(rich, CardText.raw(card_id, loc).contains("[x]")), obstacles(card_id), k, size).is_empty()


## The biggest text size at scale k (TEXT_MAX * k down to TEXT_MIN * k) whose text fits the text box clear of the
## obstacles ([centre, radius] at scale 1: obstacles()): centred, else at the top; its lines closer together, or
## narrower so that the last one clears the gems, when only that makes it fit; with its own line breaks or, when that
## gives a bigger size, as one paragraph (the breaks were made for the original card's box; a line of keywords alone
## keeps its own: _joined()); its lines evened out (_even()).
## laid_out: its breaks were placed for the original card ("[x]"): one paragraph is tried first.
static func fit_text(rich: String, obstacles := [], laid_out := false, k := 1.0) -> Dictionary:
	var lo := roundi(TEXT_MIN * k)
	var hi := roundi(TEXT_MAX * k)
	if _plain(rich) == "":
		return {"text": hi, "lines": []}
	var ways := _ways(rich, laid_out)
	var n := clampi(_guess(ways[0], k), lo, hi)  # from a guess, up while one more fits, else down until one does
	var best := _try(ways, obstacles, k, n)
	if not best.is_empty():
		while n < hi:
			var e := _try(ways, obstacles, k, n + 1)
			if e.is_empty():
				break
			best = e
			n += 1
		return best
	while n > lo:
		n -= 1
		best = _try(ways, obstacles, k, n)
		if not best.is_empty():
			return best
	var sp := _spans_of(ways[0])  # (too long for the card)
	return {"text": lo, "valign": "top", "tight": true, "lines": _lines_of(_build(sp, lo, (TEXT_BOX.size.x - 2) * k, TIGHT_CUT), sp)}


## About the biggest size whose lines fill the text box (from the text's length in one line at size 10).
static func _guess(rich: String, k: float) -> int:
	var p := _build(_spans_of(rich), 10, -1.0)
	var long := 0.0
	for i in p.get_line_count():
		long += p.get_line_width(i) + 6.0  # (a line's ragged end)
	var line := p.get_line_size(0).y + p.line_spacing
	for s in range(roundi(TEXT_MAX * k), 0, -1):
		var lines := maxf(ceilf(long * s / 10.0 / ((TEXT_BOX.size.x - 2) * k)), p.get_line_count())
		if lines * line * s / 10.0 <= TEXT_BOX.size.y * k:
			return s
	return 0


static func _ways(rich: String, laid_out: bool) -> Array:
	var tied := _short_tie.sub(rich, "\u00a0", true)
	var ways := [tied, _joined(tied)] if _joined(tied) != tied else [tied]
	if laid_out:
		ways.reverse()
	if tied.contains("\u00a0"):  # the words a no-break space ties may part when nothing else fits ("удивительное изобретение")
		ways.append_array(ways.map(func(w: String): return w.replace("\u00a0", " ")))
	return ways


## The space after a one-letter word ("и в руку") or after a number before its short unit ("1 ед."): no break there
## while the text fits without one.
static var _short_tie := RegEx.create_from_string("(?<=^\\p{L}|[\\s(\\]]\\p{L}) |(?<=\\d) (?=\\p{L}{1,3}(?!\\p{L}))")


## The first way the text fits at a size, {} when none does: its lines evened out if any way of them fits, else as
## wrapped.
static func _try(ways: Array, obstacles: Array, k: float, size: int) -> Dictionary:
	var key := "%s|%s|%s|%s" % [ways, obstacles, k, size]
	if _tried.has(key):
		return _tried[key]
	var fit := {}
	var wrapped := []  # [paragraph, spans, tight] that fit the box (not yet the gems)
	for tight: bool in [false, true]:
		for wide: float in [TEXT_BOX.size.x - 2, TEXT_BOX.size.x - 16]:
			for way: String in ways:
				var sp := _spans_of(way)
				var p := _build(sp, size, wide * k, TIGHT_CUT if tight else LEADING_CUT)
				if _inside(p, k):
					wrapped.append([p, sp, tight])
	for even: bool in [true, false]:
		for w in wrapped:
			if not fit.is_empty():
				break
			var cut := TIGHT_CUT if w[2] else LEADING_CUT
			var lines := _lines_of(_even(w[0], w[1], size, cut) if even else w[0], w[1])
			var drawn := _drawn(lines, size, cut)
			for v in ["", "top"]:
				var e := {"text": size, "valign": v}
				if w[2]:
					e.tight = true
				if _inside(drawn, k) and _clear(drawn, e, k, obstacles):
					e.lines = lines
					e.p = drawn
					fit = e
					break
	_tried[key] = fit
	return fit


## A text's lines as drawn: a paragraph broken only at them.
static func _drawn(lines: Array, size: int, cut: float) -> TextParagraph:
	return _build(_spans_of("\n".join(lines).replace("[lb]d]", "")), size, -1.0, cut)  # (Hearthstone's German hyphenation point, as CardText.raw)


static func _inside(p: TextParagraph, k: float) -> bool:
	return height(p) <= (TEXT_BOX.size.y - 1) * k and range(p.get_line_count()).all(func(i): return p.get_line_width(i) <= TEXT_BOX.size.x * k)


static func _clear(p: TextParagraph, e: Dictionary, k: float, obstacles: Array) -> bool:
	return not _ink_rects(p, e, k).any(func(r): return _hits(r, obstacles))


## The text's lines evened out: wrapped at the narrowest width that keeps their number, so that no word is left
## alone on the last line.
static func _even(p: TextParagraph, sp: Array, size: int, cut: float) -> TextParagraph:
	var n := p.get_line_count()
	var hi := p.width
	var lo := hi / 2.0  # (even two lines need half of it; narrower ones only rewrap the lines it breaks itself)
	var best := p
	for i in 6 if n > 1 else 0:
		var mid := (lo + hi) / 2.0
		var q := _build(sp, size, mid, cut)
		if q.get_line_count() == n and range(n).all(func(j): return q.get_line_width(j) <= mid + 0.5):
			hi = mid
			best = q
		else:
			lo = mid
	return best


## The text as one paragraph, but a line of keywords alone ("Taunt", "Magnetic", "Divine Shield, Taunt") keeps its
## own line, as on the game's cards; one that leads into the next ("Deathrattle:", "Choose One -") joins it.
static func _joined(rich: String) -> String:
	var lines := rich.split("\n")
	var out := lines[0]
	var open := 0  # bold still open where a line starts (Zilliax's Spanish keywords, one a line in one bold)
	for i in range(1, lines.size()):
		var prev := "[b]".repeat(open) + lines[i - 1]
		open = maxi(prev.count("[b]") - prev.count("[/b]"), 0)
		out += ("\n" if _keywords_only(prev) else " ") + lines[i]
	return out


static func _keywords_only(line: String) -> bool:
	var sp := _spans_of(line)
	var plain := "".join(sp.map(func(x): return x[0])).strip_edges()
	return plain != "" and not plain[-1] in [":", "-", "–", "—"] \
		and sp.all(func(x): return x[1] or x[0].strip_edges() in ["", ".", ",", ";"])


## The lines a paragraph broke its spans into, as rich lines.
static func _lines_of(p: TextParagraph, sp: Array) -> Array:
	var plain := "".join(sp.map(func(x): return x[0]))
	var out := []
	for i in p.get_line_count():
		var r := p.get_line_range(i)
		while r.x < r.y and plain[r.x] in [" ", "\n"]:
			r.x += 1
		while r.y > r.x and plain[r.y - 1] in [" ", "\n"]:
			r.y -= 1
		var line := ""
		var at := 0
		for x in sp:
			var a := maxi(r.x, at)
			var b := mini(r.y, at + x[0].length())
			if b > a:
				var piece: String = x[0].substr(a - at, b - a).replace("[", "[lb]")
				line += ("[b]%s[/b]" % piece) if x[1] else piece
			at += x[0].length()
		out.append(line)
	return out


static func store(card_id: String, lang: String, entry: Dictionary) -> void:
	_lang(lang)[card_id] = entry
	_fitted.erase(lang)


## Writes one language's file of the Classic pack's source (only where the game runs from its
## source folder; tools/build_packs.sh puts it into the pack).
static func save(lang: String) -> bool:
	var f := FileAccess.open("%s/%s.json" % [DIR, lang], FileAccess.WRITE)
	if f == null:
		return false
	var data := {}
	for id in _lang(lang):  # sizes and shifts as whole numbers ("11", not "11.0")
		var e: Dictionary = _lang(lang)[id].duplicate(true)
		for k in ["text", "name", "dy"]:
			if e.has(k):
				e[k] = int(e[k])
		data[id] = e
	f.store_string(JSON.stringify(data, "\t", true))
	return true


## Kept alive here: a TextParagraph holds only the fonts' RIDs.
static var _fonts := {}


static func _font(weight: int) -> Font:
	if not _fonts.has(weight):
		_fonts[weight] = Fonts.card(weight)
	return _fonts[weight]


static func body_font() -> Font:
	return _font(500)


static func bold_font() -> Font:
	return _font(800)


static func name_font() -> Font:
	return _font(700)


## The card text as spans [[text, bold], ...], its lines (at()) joined by "\n".
static func spans(card_id: String, lang: String, args := []) -> Array:
	return _spans_of("\n".join(at(card_id, lang, 1.0, args).lines).replace("[lb]d]", ""))


static func _spans_of(rich: String) -> Array:
	var out := []
	var bold := 0  # (bold in bold: Zilliax's "<b>Magnetic</b>\n<b><b>Divine Shield</b>, … Rush</b>" is bold to its end)
	var i := 0
	while i < rich.length():
		var next := rich.find("[", i)
		if next < 0:
			next = rich.length()
		if next > i:
			out.append([rich.substr(i, next - i), bold > 0])
		if next >= rich.length():
			break
		var close := rich.find("]", next)
		match rich.substr(next + 1, close - next - 1):
			"b": bold += 1
			"/b": bold = maxi(bold - 1, 0)
			"lb": out.append(["[", bold > 0])
		i = close + 1
	return out


## The card's text at card scale k (args: its game values; its text in a game may be longer than the card's).
static func paragraph(card_id: String, lang: String, k := 1.0, args := []) -> TextParagraph:
	return at(card_id, lang, k, args).p


## Centred lines of spans at a size, wrapped at word bounds to width (< 0: only at its line breaks).
static func _build(sp: Array, size: int, width: float, cut := LEADING_CUT) -> TextParagraph:
	var p := TextParagraph.new()
	p.alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.line_spacing = -cut * size  # the font's own lines are 1.5 sizes apart
	p.break_flags = TextServer.BREAK_MANDATORY
	if width > 0:
		p.width = width
		p.break_flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_TRIM_START_EDGE_SPACES | TextServer.BREAK_TRIM_END_EDGE_SPACES
	for s in sp:
		p.add_string(s[0], bold_font() if s[1] else body_font(), size)
	return p


## From the top of the first line to the bottom of the last.
static func height(p: TextParagraph) -> float:
	var h := 0.0
	for i in p.get_line_count():
		h += p.get_line_size(i).y + (p.line_spacing if i > 0 else 0.0)
	return h


## Where each line lies on the card (scale 1): the text is centred in its box,
## or at its top (valign "top"), then moved down by dy (up if negative).
static func line_rects(card_id: String, lang: String, p: TextParagraph, k := 1.0, args := []) -> Array:
	return _line_rects(p, at(card_id, lang, k, args), k)


static func _line_rects(p: TextParagraph, e: Dictionary, k := 1.0) -> Array:
	var out := []
	var h := height(p) / k
	var top: bool = e.get("valign", "") == "top"
	var y := TEXT_BOX.position.y + (0.0 if top else maxf(0.0, (TEXT_BOX.size.y - h) / 2.0)) + float(e.get("dy", 0))
	for i in p.get_line_count():
		var sz := p.get_line_size(i) / k
		var w := p.get_line_width(i) / k
		out.append(Rect2(Vector2(TEXT_BOX.get_center().x - w / 2.0, y), Vector2(w, sz.y)))
		y += sz.y + p.line_spacing / k
	return out


## Where the letters of each line are (scale 1): from the top of the capitals
## to the bottom of the descenders, without the empty space of the line.
static func ink_rects(card_id: String, lang: String, p: TextParagraph, k := 1.0, args := []) -> Array:
	return _ink_rects(p, at(card_id, lang, k, args), k)


static func _ink_rects(p: TextParagraph, e: Dictionary, k := 1.0) -> Array:
	var size := float(int(e.text)) / k
	var out := []
	var rects := _line_rects(p, e, k)
	for i in rects.size():
		var r: Rect2 = rects[i]
		var base := r.position.y + p.get_line_ascent(i) / k
		out.append(Rect2(Vector2(r.position.x, base - 0.72 * size), Vector2(r.size.x, 0.94 * size)))
	return out


## Whether a rect (scale 1) runs into any of the obstacles ([centre, radius]).
static func _hits(r: Rect2, obstacles: Array) -> bool:
	for g in obstacles:
		var c: Vector2 = g[0]
		var near := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
		if near.distance_to(c) < g[1]:
			return true
	return false


## What is wrong with how a card is drawn at card scale k ([] = all fine): "no layout" (a pack with hand-set
## layouts, auto off), "name too long", "tribe too long" (its plate runs into the stat gems), "text differs" (the
## lines do not say what the card says), "text too tall", "text too high", "text too low" (moved out of the box),
## "line too wide", "hits a gem" (the letters run into a stat gem), "hits the rarity gem".
static func problems(card_id: String, lang: String, k := 1.0) -> Array:
	var out := []
	if not auto and not _lang(lang).is_empty() and not _lang(lang).has(card_id):
		out.append("no layout")
	var e := at(card_id, lang, k)
	var loc := CardText.hs_locale(lang)
	if not name_fits(CardText.name(card_id, loc), int(e.name), k):
		out.append("name too long")
	if not race_fits(CardText.race(card_id, loc), int(e.race), k):
		out.append("tribe too long")
	var want := _plain(CardText.rich(card_id, loc))
	if want == "":
		return out
	if _plain("\n".join(e.lines).replace("[lb]d]", "")) != want:
		out.append("text differs")
	var p: TextParagraph = e.p
	if height(p) / k > TEXT_BOX.size.y:
		out.append("text too tall")
	var rects := _line_rects(p, e, k)
	if rects[0].position.y < TEXT_BOX.position.y - 0.5:
		out.append("text too high")
	if rects[-1].end.y > TEXT_BOX.end.y + 0.5:
		out.append("text too low")
	if rects.any(func(r): return r.size.x > TEXT_BOX.size.x + 0.5):
		out.append("line too wide")
	var gems := obstacles(card_id)
	if not _clear(p, e, k, gems.filter(func(g): return g[1] != RARITY_R)):
		out.append("hits a gem")
	if not _clear(p, e, k, gems.filter(func(g): return g[1] == RARITY_R)):
		out.append("hits the rarity gem")
	return out


## The text without tags and spacing: what a layout's lines must still say.
static func _plain(rich: String) -> String:
	for t in ["[b]", "[/b]", "[i]", "[/i]", "\n", " ", " "]:
		rich = rich.replace(t, "")
	return rich.replace("[lb]", "[")
