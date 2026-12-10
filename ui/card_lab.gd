class_name CardLab
extends Control
## A tool to check how the client fits a card's name and text on the card: the card
## in all 8 languages at once, with its boxes and gems outlined, its fitted sizes
## shown and its layout problems listed.
## (A developer tool: its labels are not translated.)

signal back

## The cards' scale here: their sizes and problems are at it.
const K := 1.5

var ids: Array = []
var index := 0
var _search := LineEdit.new()
var _title := Label.new()
var _grid := GridContainer.new()
var _boxes := CheckButton.new()
var _message := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Palette.TABLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	ids = CardDb.all_ids()
	ids.sort()
	var bar := HBoxContainer.new()
	bar.position = Vector2(10, 6)
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	_search.name = "Search"
	_search.placeholder_text = "card id or name"
	_search.custom_minimum_size = Vector2(200, 34)
	_search.text_submitted.connect(find)
	bar.add_child(_search)
	for spec in [["<", func(): show_card(index - 1)], [">", func(): show_card(index + 1)],
			["Next problem", next_problem], ["Back", func(): back.emit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.name = String(spec[0]).replace(" ", "")
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(spec[1])
		bar.add_child(b)
	_boxes.text = "Boxes"
	_boxes.button_pressed = true
	_boxes.toggled.connect(func(_on): show_card(index))
	bar.add_child(_boxes)
	_title.position = Vector2(12, 44)
	add_child(_title)
	_message.position = Vector2(700, 44)
	_message.add_theme_color_override("font_color", Palette.SELECTED)
	add_child(_message)
	_grid.columns = 4
	_grid.position = Vector2(8, 70)
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 2)
	add_child(_grid)
	show_card(0)


func find(q: String) -> void:
	q = q.strip_edges().to_lower()
	for i in ids.size():
		if ids[i].to_lower() == q or CardText.name(ids[i], "enUS").to_lower().contains(q) or CardText.name(ids[i]).to_lower().contains(q):
			show_card(i)
			return
	_message.text = "not found: " + q


func show_card(i: int) -> void:
	index = posmod(i, ids.size())
	var id: String = ids[index]
	_title.text = "%s  —  %s  (%d / %d)" % [id, CardText.name(id, "enUS"), index + 1, ids.size()]
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for lang in CardLayout.LANGS:
		_grid.add_child(_panel(id, lang))


func _panel(id: String, lang: String) -> Control:
	var col := VBoxContainer.new()
	col.name = "Lang_" + lang
	col.add_theme_constant_override("separation", 1)
	col.custom_minimum_size = Vector2(310, 0)
	var e := CardLayout.at(id, lang, K)
	var top := HBoxContainer.new()
	col.add_child(top)
	var cv := CardView.make(id, K)
	cv.locale = lang
	cv.show_boxes = _boxes.button_pressed
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(cv)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 1)
	top.add_child(side)
	var pr := CardLayout.problems(id, lang, K)
	var status := Label.new()
	status.name = "Status"
	status.text = "%s  %s" % [lang, "OK" if pr.is_empty() else ", ".join(pr)]
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 124
	status.add_theme_color_override("font_color", Color("69db7c") if pr.is_empty() else Color("ff6b6b"))
	side.add_child(status)
	var info := Label.new()
	info.name = "Sizes"
	info.text = "text %d  name %d  tribe %d\n%s%s" % [e.text, e.name, e.race, "top" if e.get("valign", "") == "top" else "centre", "  tight" if e.get("tight", false) else ""]
	info.add_theme_font_size_override("font_size", 12)
	side.add_child(info)
	return col


## The next card (after the current one) with a problem in any language.
func next_problem() -> void:
	for step in range(1, ids.size() + 1):
		var i := (index + step) % ids.size()
		for lang in CardLayout.LANGS:
			if not CardLayout.problems(ids[i], lang, K).is_empty():
				show_card(i)
				return
	_message.text = "no problems left"
