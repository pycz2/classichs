class_name RankBadge
extends Control
## A rank at a glance, on one line: the rank's emblem, its number and its stars, filled and empty (Legend:
## the emblem and its place). The tooltip says it in words (ServerView.rank_text). It sizes itself to its height.

var rank := {}  # {rank, stars, legend} as the server sends it ({} = no rank: nothing shown)
var color := Palette.TEXT
var with_name := false  # also the rank's name ("Rank 5 · Sorcerer's Apprentice")
var max_width := 0.0  # wider than this with the name: "Rank 5" without it (0: no limit)
var _short := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = ServerView.rank_text(rank)
	if rank.is_empty():
		return
	var h := maxf(size.y, custom_minimum_size.y)
	var e := ServerView.RankEmblem.new()
	e.name = "Emblem"
	e.rank = rank
	e.number = false
	e.size = Vector2(h, h)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(e)
	if with_name and max_width > 0.0 and width(h) > max_width:
		_short = true
	custom_minimum_size = Vector2(width(h), h)
	size = custom_minimum_size


func _n() -> int:
	return int(rank.get("rank", 25))


## The words after the emblem: the number (and the name), or Legend and its place.
func text() -> String:
	if _n() == 0:
		var place := int(rank.get("legend")) if rank.get("legend") is float or rank.get("legend") is int else 0
		return tr("Legend") + (" %d" % place if place > 0 else "")
	var n := ServerView.rank_name(_n()) if with_name and not _short else ""
	return (tr("Rank %d") % _n() if with_name else str(_n())) + (" · " + n if n != "" else "")


func _font_size(h: float) -> int:
	return int(h * 0.62)


func width(h: float) -> float:
	var w := h + 6 + get_theme_default_font().get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(h)).x
	return w + (0.0 if _n() == 0 else 6 + ServerView.stars_needed(_n()) * h * 0.66)


func _draw() -> void:
	if rank.is_empty():
		return
	var h := size.y
	var fs := _font_size(h)
	var f := get_theme_default_font()
	var x := h + 6
	draw_string_outline(f, Vector2(x, h * 0.5 + fs * 0.36), text(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.7))
	draw_string(f, Vector2(x, h * 0.5 + fs * 0.36), text(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	if _n() == 0:
		return
	x += f.get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6
	var s := h * 0.66
	for i in ServerView.stars_needed(_n()):
		Icons.paint(self, "star_full" if i < int(rank.get("stars", 0)) else "star_empty", Rect2(Vector2(x + i * s, (h - s) / 2.0), Vector2(s, s)))
