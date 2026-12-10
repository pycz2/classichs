class_name Avatar
extends Control
## A player's picture (0.78): one of the classic legendaries of LIST (the same ids as the server's
## db::AVATARS), that card's art from the player's own art set (Art.paint_in: its framing) in a round gold
## frame. A server keeps only the card id and sends it with the players it names (`avatar` beside the tag,
## `avatars` {tag: id}, or `avatars` beside a `players` list); learn() keeps them by tag (ServerLink calls it
## for every message), so a screen that knows a player only by his tag draws his picture. A player not known
## (an older server) keeps the letter on a coloured disc (TournamentBracket.avatar).

const LIST := [
	"VAN_EX1_116", "VAN_EX1_298", "VAN_EX1_572", "VAN_EX1_561", "VAN_NEW1_030", "VAN_EX1_563", "VAN_EX1_562",
	"VAN_EX1_016", "VAN_EX1_110", "VAN_EX1_014", "VAN_EX1_012", "VAN_NEW1_024", "VAN_EX1_614", "VAN_EX1_323",
	"VAN_EX1_383", "VAN_EX1_350", "VAN_EX1_613", "VAN_EX1_559", "VAN_EX1_414", "VAN_NEW1_040",
]
const NAME_KEYS := ["tag", "with", "from", "user", "name"]

## tag -> card id: every player a server named with his picture.
static var known := {}

var who := ""
## The card id; "" = the one known for `who`.
var card := "":
	set(v):
		card = v
		queue_redraw()
var selected := false
## The framing window of the picture (framing.json: `avatar`; `ladder` in the Scoreboard's rows).
var window := "avatar"


static func valid(id: Variant) -> bool:
	return id is String and LIST.has(id)


static func of(tag: String) -> String:
	return known.get(tag, "")


## Keeps the pictures a server message names (a few levels deep: lists of players, a tournament's map).
static func learn(v: Variant, depth := 0) -> void:
	if depth > 3:
		return
	if v is Array:
		for x in v:
			if x is Dictionary or x is Array:
				learn(x, depth + 1)
		return
	if not v is Dictionary:
		return
	if valid(v.get("avatar")):
		for k in NAME_KEYS:
			if v.get(k) is String and v[k] != "":
				known[v[k]] = v.avatar
				break
	var many = v.get("avatars")
	if many is Dictionary:
		for t in many:
			if valid(many[t]):
				known[str(t)] = many[t]
	elif many is Array and v.get("players") is Array and many.size() == v.players.size():
		for i in many.size():
			if valid(many[i]) and v.players[i] is String:
				known[v.players[i]] = many[i]
	for x in v.values():
		if x is Dictionary or x is Array:
			learn(x, depth + 1)


## The picture: the card's art in a circle of radius r around c (framed for the window), a dark rim and a gold ring.
static func paint(ci: CanvasItem, c: Vector2, r: float, id: String, p_window := "avatar") -> void:
	ci.draw_circle(c, r + 2, Color(0, 0, 0, 0.6))
	Art.paint_in(ci, Rect2(c - Vector2(r, r), Vector2(r, r) * 2), id, "circle", p_window)
	ci.draw_arc(c, r, 0, TAU, 40, Color("c9a74a"), maxf(1.5, r * 0.09), true)


## A Control showing a player's picture (`id`: his card id when known here, else the one learnt for `who`).
static func node(p_who: String, side := 36.0, id := "") -> Avatar:
	var a := Avatar.new()
	a.who = p_who
	a.card = id if valid(id) else ""
	a.custom_minimum_size = Vector2(side, side)
	a.size = a.custom_minimum_size
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a


## The player's own picture on a server (`me.avatar`) and Change, which opens the pictures to choose from: a click
## sends `set_avatar` (the server answers with `me`). Hidden on a server without pictures.
static func profile_row(link: ServerLink) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "MyAvatar"
	box.visible = valid(link.me.get("avatar"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var mine := node(str(link.me.get("tag", "")), 56, str(link.me.get("avatar", "")))
	mine.name = "Picture"
	row.add_child(mine)
	var b := Palette.button(TranslationServer.translate("Change picture"), "AvatarChange")
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 17)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(b)
	var grid := picker(mine.card, func(id: String):
		link.send({"t": "set_avatar", "avatar": id})
		link.me["avatar"] = id
		known[str(link.me.get("tag", ""))] = id
		mine.card = id, 46.0)
	grid.visible = false
	box.add_child(grid)
	b.pressed.connect(func(): grid.visible = not grid.visible)
	return box


## The pictures to choose from: a grid of LIST, the current one lit; a click lights it and calls pick(id).
static func picker(current: String, pick: Callable, side := 52.0, columns := 5) -> GridContainer:
	var g := GridContainer.new()
	g.name = "AvatarPicker"
	g.columns = columns
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for id: String in LIST:
		var b := Button.new()
		b.name = "Avatar_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(side, side)
		b.tooltip_text = CardText.name(id)
		var a := node("", side, id)
		a.selected = id == current
		b.add_child(a)
		b.pressed.connect(func():
			Sound.play("click")
			for x in g.get_children():
				var o := x.get_child(0) as Avatar
				o.selected = o.card == id
				o.queue_redraw()
			pick.call(id))
		g.add_child(b)
	return g


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 3
	if card != "":
		paint(self, c, r, card, window)
	else:
		TournamentBracket.avatar(self, c, r, who)
	if selected:
		draw_arc(c, r + 1, 0, TAU, 40, Palette.SELECTED, 3.0, true)
