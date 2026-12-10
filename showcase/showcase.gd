extends Control
## The effects showcase (the web export "Effects showcase", feature tag "showcase"; tools/effects_page.py embeds it in
## the owner's local page ~/ClassicHS-local/pages/effects/): one effect of showcase/effects.json at a time on a real
## table, a local Match from the effect's scenario shown by the game's MatchView, its steps played as moves; so what
## shows is the game's own code. The page says which through the address's hash:
## `#effect=<id>&card=<card id>&reduced=0|1&loop=0|1&n=<a counter: a new one plays it again>` (desktop and tests: the
## same words as command line user arguments). The effect starts again after its hold while loop is on.
## `#mode=deck&…` shows the decks in their niches instead (deck(); the page ~/ClassicHS-local/pages/deck-niche/, made by
## tools/deck_niche_page.py). There the page picks each deck's back: a message `{"deck_back": {"side": "own"|"opp",
## "back": <a CardBacks name, "" the player's own, or a picture file as a data: URL>}}` (postMessage, JSON text);
## the demo tells the page every back it has, a small picture each: `{"deck_backs": [{id, label, png}]}`.

const CATALOG := "res://showcase/effects.json"
const DECK_CARD := "VAN_CS2_120"  # what the decks of mode=deck hold
const GAP := 900  # msec before a step without its own wait
const HOLD := 2200  # msec to look after the last step
const HEROES := ["HERO_08", "HERO_01"]
## The order targets are tried in for "auto" (and after the one a step names).
const TARGETS := ["enemy_minion", "enemy_hero", "own_minion", "own_hero", "none"]

var effects := {}  # id -> its catalog entry
var order: Array = []  # the ids, in the catalog's order
var req := {}  # the request playing now: effect, card, reduced, loop, n
var subject := ""
var m: Match
var view: MatchView
var stage: Control  # a screen of its own (node effects), null at a table
var plan: Array = []  # [msec since the start, Callable], in time order
var t0 := 0
var error := ""  # why the effect could not play ("" when it did)
var _hash := "-"
var _note := Label.new()
var _deck := {}  # the deck niches' request shown now (mode=deck)
var _board := -1  # the board picture the deck niches show (MatchView.board_pick)
var _backs := {"own": "", "opp": ""}  # each deck's back the page picked ("" the player's own)
var _on_message: JavaScriptObject  # (kept: the page's messages come through it)
var _told := false  # the page has the list of backs


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for e in JSON.parse_string(FileAccess.get_file_as_string(CATALOG)).effects:
		effects[e.id] = e
		order.append(e.id)
	_note.position = Vector2(12, 8)
	_note.z_index = 200
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_note.add_theme_constant_override("outline_size", 4)
	add_child(_note)
	if not OS.has_feature("web"):
		show_request(parse("&".join(OS.get_cmdline_user_args())))
		return
	_on_message = JavaScriptBridge.create_callback(func(a: Array): message(str(a[0].data)))
	JavaScriptBridge.get_interface("window").addEventListener("message", _on_message)


## The request from the hash's words: {effect, card, reduced, loop, n} (mode=deck: deck()'s words too).
static func parse(words: String) -> Dictionary:
	var out := {"effect": "", "card": "", "reduced": false, "loop": true, "n": "", "mode": "", "own": "30", "opp": "30",
		"draw": "", "who": "own", "v": "", "area": "", "up": ""}
	for w in words.trim_prefix("#").split("&", false):
		var kv := w.split("=")
		var v := kv[1].uri_decode() if kv.size() > 1 else ""
		match kv[0]:
			"effect", "card", "n", "mode", "own", "opp", "draw", "who", "v", "area", "up":
				out[kv[0]] = v
			"reduced", "loop":
				out[kv[0]] = v == "1" or v == "true"
	return out


func show_request(r: Dictionary) -> void:
	if r.mode == "deck":
		deck(r)
	else:
		start(r)


func _process(_d: float) -> void:
	if OS.has_feature("web"):
		var h := str(JavaScriptBridge.eval("location.hash", true))
		if h != _hash:
			_hash = h
			show_request(parse(h))
	while not plan.is_empty() and Time.get_ticks_msec() - t0 >= plan[0][0]:  # (a restart sets t0 anew)
		plan.pop_front()[1].call()


## Plays an effect (the first of the catalog when the request names none it has) on the subject card the request
## names, when that card is of a type the effect takes (else the effect's own).
func start(r: Dictionary) -> void:
	req = r
	error = ""
	Settings.data.reduced_fx = bool(r.reduced)
	_clear()
	if not _deck.is_empty():  # (back from the deck niches)
		_deck = {}
		_crop("")
		DeckPile.tune(DeckPile._load())
		DeckPile.show_up(false)
	var e: Dictionary = effects.get(r.effect, effects[order[0]])
	subject = str(e.get("subject", ""))
	var want := str(r.card)
	if want != "" and want != subject:
		if CardDb.has(want) and Array(e.get("accepts", [])).has(Packs.pack_name(str(CardDb.card(want).get("type", "")))):
			subject = want
		else:
			error = "%s: not a card this effect takes (%s)" % [want, ", ".join(e.get("accepts", []))]
	t0 = Time.get_ticks_msec()
	var t := 0
	if e.has("node"):
		stage = _node(str(e.node))
		add_child(stage)
	else:
		_table(e)
		for st in e.get("steps", []):
			t += int(st.get("wait", GAP))
			plan.append([t, _step.bind(st)])
	plan.append([t + int(e.get("hold", HOLD)), func(): if req.loop: start(req)])
	_note.text = "%s%s" % [e.title, ("  ·  " + error) if error != "" else ""]
	move_child(_note, -1)


## The decks in their niches (mode=deck): the real table, each deck with `own` / `opp` cards (0…30), cropped to `area`
## ("x,y,w,h" of the 1280x720 table; the page sizes the demo to show it bigger), the decks' look from `v` (JSON in
## data/deck_pile.json's form: DeckPile.tune, live), `up=1` shows which way the backs' pictures are laid
## (DeckPile.show_up); a new `draw` (a counter) draws a card from `who`'s deck (own|opp) with the game's own animation:
## the table set again with the other player to move, who ends the turn.
func deck(r: Dictionary) -> void:
	var was := _deck
	_deck = r
	if r.v != was.get("v", "-"):
		var d = JSON.parse_string(r.v) if r.v != "" else null
		DeckPile.tune(d if d is Dictionary else DeckPile._load())
	if (r.up == "1") != DeckPile.up_mark:
		DeckPile.show_up(r.up == "1")
	_crop(r.area)
	if OS.has_feature("web") and not _told:
		_told = true
		_tell_backs()
	var draw: bool = r.draw not in ["", "0", was.get("draw", "")]
	if view == null or draw or [r.own, r.opp, r.reduced] != [was.get("own"), was.get("opp"), was.get("reduced")]:
		_deck_table(int(r.own), int(r.opp), str(r.who) if draw else "", r.reduced)


func _deck_table(own: int, opp: int, who: String, reduced: bool) -> void:
	_clear()
	error = ""
	Settings.data.reduced_fx = reduced
	var players := []
	for i in 2:
		var cards := []
		cards.resize(clampi(own if i == 0 else opp, 0, 60))
		cards.fill(DECK_CARD)
		players.append({"hero": HEROES[i], "mana": 10, "max_mana": 10, "deck": cards})
	var mover := 1 if who == "own" else 0  # (it ends the turn: the other one draws)
	m = Match.new()
	m.bot_delay = 99999.0
	error = m.setup({"scenario": {"current": mover, "players": players}}, [false, true])
	_note.text = error
	if error != "":
		m = null
		return
	view = MatchView.new()
	view.board_pick = _board  # (the same board each time: only the decks change)
	add_child(view)
	_board = view.board_pick
	view.bind(m)
	_put_backs()
	move_child(_note, -1)
	t0 = Time.get_ticks_msec()
	if who != "":
		plan.append([300, func(): if m: m.submit({"type": "end_turn", "player": mover})])


## A message of the page (JSON text): a deck's back (deck_back), or "the backs again, please" (deck_backs).
func message(text: String) -> void:
	var d = JSON.parse_string(text)
	if not d is Dictionary:
		return
	if d.get("deck_back") is Dictionary:
		set_back(str(d.deck_back.get("side", "")), str(d.deck_back.get("back", "")))
	elif d.has("deck_backs"):
		_tell_backs()


## Deck `side`'s back (own|opp): a CardBacks name ("" the player's own) or a picture file as a data: URL (png, jpg,
## webp: CardBacks.set_picture, as "upload:<side>"). False when it is neither.
func set_back(side: String, back: String) -> bool:
	if not _backs.has(side):
		return false
	if back.begins_with("data:"):
		var name := "upload:" + side
		if not CardBacks.set_picture(name, Marshalls.base64_to_raw(back.get_slice(",", 1))):
			return false
		back = name
	_backs[side] = back
	_put_backs()
	return true


func _put_backs() -> void:
	if view:
		for p in view._piles:
			p.back = _backs.own if p.own else _backs.opp


## Sends the page every back this client has, a small picture each (drawn here, as the game draws it).
func _tell_backs() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(54, 78)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var pic := CardBacks.Preview.new()
	pic.size = Vector2(vp.size)
	vp.add_child(pic)
	add_child(vp)
	var out := []
	for id in CardBacks.all():
		pic.back = id
		pic.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var png := vp.get_texture().get_image().save_png_to_buffer()
		out.append({"id": id, "label": CardBacks.label(id), "png": "data:image/png;base64," + Marshalls.raw_to_base64(png)})
	vp.queue_free()
	JavaScriptBridge.eval("parent.postMessage(%s, '*')" % JSON.stringify(JSON.stringify({"deck_backs": out})))


## Shows only `area` of the table ("x,y,w,h"; "" the whole table), filling the window.
func _crop(area: String) -> void:
	var a := area.split_floats(",")
	var r := Rect2(a[0], a[1], maxf(a[2], 40), maxf(a[3], 40)) if a.size() == 4 else Rect2(0, 0, 1280, 720)
	get_tree().root.content_scale_size = Vector2i(r.size)
	if r == Rect2(0, 0, 1280, 720):
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		size = Vector2(1280, 720)
		position = -r.position
	_note.position = r.position + Vector2(12, 8)


func _clear() -> void:
	plan.clear()
	for n in [view, stage]:
		if n:
			n.queue_free()
	view = null
	stage = null
	m = null


## The effect's table: its players with the subject card in place of $S, ten mana each, player 0 looking.
func _table(e: Dictionary) -> void:
	var players := []
	for i in 2:
		var p: Dictionary = _with_subject(e.get("p%d" % i, {}))
		p.merge({"hero": HEROES[i], "mana": 10, "max_mana": 10})
		players.append(p)
	m = Match.new()
	m.bot_delay = 99999.0  # the other side moves only when a step says so
	var why := m.setup({"scenario": {"current": 0, "players": players}}, [false, true])
	if why != "":
		error = why
		m = null
		return
	view = MatchView.new()
	add_child(view)
	view.bind(m)


func _with_subject(v: Variant) -> Variant:
	if v is String:
		return subject if v == "$S" else v
	if v is Array:
		return v.map(_with_subject)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _with_subject(v[k])
		return out
	return v


## One step: the legal move of player 0 it names, its target the first of `at` then TARGETS the game allows.
func _step(st: Dictionary) -> void:
	if m == null:
		return
	var g := m.game
	var what := str(st.get("do", ""))
	if what == "end_turn":
		m.submit({"type": "end_turn", "player": 0})
		return
	var acts := m.legal().filter(func(a): return int(a.get("player", -1)) == 0)
	match what:
		"play":
			var card := str(_with_subject(st.get("card", "$S")))
			acts = acts.filter(func(a): return a.type == "play" and g.ent(int(a.entity)) and g.ent(int(a.entity)).card_id == card)
		"attack":
			var hero := str(st.get("from", "own_minion")) == "own_hero"
			acts = acts.filter(func(a): return a.type == "attack" and (int(a.attacker) == g.players[0].hero.id) == hero)
		"power":
			acts = acts.filter(func(a): return a.type == "hero_power")
	var key := "defender" if what == "attack" else "target"
	var tries := [str(st.get("at", "auto"))] + TARGETS
	for want in tries:
		for a in acts:
			if _target_kind(g, int(a.get(key, -1))) == want:
				var r := m.submit(a)
				if not r.ok:
					_fail(str(r.error))
				return
	_fail("no legal %s for %s" % [what, subject])


func _target_kind(g: GameView, id: int) -> String:
	if id < 0:
		return "none"
	for p in 2:
		var side := "own_" if p == 0 else "enemy_"
		if g.players[p].hero.id == id:
			return side + "hero"
		if g.players[p].board.any(func(x): return x.id == id):
			return side + "minion"
	return "other"


func _fail(why: String) -> void:
	error = why
	_note.text += "  ·  " + why


## A screen of its own: the search's portal and its roulette of names, the ranked result, the card backs.
func _node(kind: String) -> Control:
	match kind:
		"search":
			var c := Portrait.new()
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var fx := SearchFx.new()
			var pr := Rect2(Vector2(535, 150), Vector2(210, 226))
			fx.position = pr.position - Vector2(90, 90)
			fx.size = pr.size + Vector2(180, 180)
			fx.around(pr.get_center() - fx.position, pr.size / 2.0)
			c.add_child(fx)
			var reel := SearchFx.Reel.new()
			reel.position = Vector2(490, 430)
			reel.size = Vector2(300, 102)
			c.add_child(reel)
			plan.append([3200, func():
				fx.found(reel.stop_on("CoinFlipper"))])
			return c
		"rank":
			var c := Control.new()
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c.ready.connect(func(): RankResult.open(c, {"result": "win", "rank": {"rank": 14, "stars": 0}, "rank_before": {"rank": 15, "stars": 3}}))
			return c
	var b := Backs.new()
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b


## The search screen's hero portrait (the portal turns round it).
class Portrait:
	extends Control

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b1510"))
		ServerView.portrait(self, Rect2(Vector2(535, 150), Vector2(210, 226)), "HERO_08")


## Every card back the game draws (the common ones and the active version's eras'), with its name.
class Backs:
	extends Control

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b1510"))
		var all: Array = CardBacks.NAMES + CardBacks.era_backs()
		for i in all.size():
			var r := Rect2(Vector2(40 + (i % 8) * 152, 40 + (i / 8) * 230), Vector2(120, 170))
			CardBacks.draw(self, r, all[i])
			draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 192), CardBacks.label(all[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14)
