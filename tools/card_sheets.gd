extends SceneTree
## Sheets of card faces in one language, to look over their layouts: the lower
## part of each card (name, text, gems) with the boxes outlined, 24 to a sheet.
## Needs a window (no --headless).
## Usage: godot --path . --script res://tools/card_sheets.gd -- <lang> <out dir> [--pack <file>] [--longest N]
##   [--compare N] [--hand] [card ids...]
## --pack: that .cardpack's cards; --longest: its N longest texts, each listed with the layout it gets and its
## problems at the hand's and the big view's scale (CardLayout.problems); --hand: the pack's hand-set layouts
## (CardLayout.auto off). --compare: the N tightest cards (the smallest fitted text, then name, at the big card's
## scale) each as its own picture <lang>_<id>.png: its hand-set layout on the left, the fitted one on the right, at the
## big card's scale above and the hand's below; and <lang>.json: [{id, name, hand, auto: {text, name} at both scales}].
## Its own user dir (classichs-tools/card_sheets) keeps the player's files untouched.

const K := 1.6
const COLS := 6
const ROWS := 4
const CELL := Vector2(208, 172)
## --compare: the big card's scale and the hand's; each card's picture.
const BIG := 1.9
const SMALL := 1.0
const PAIR := Vector2(2 * 120 * BIG + 30, 90 * BIG + 90 * SMALL + 30)

var lang := "en"
var out := ""
var ids: Array = []
var sheet := 0
var compare := false
var _wait := 0


func _init() -> void:
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", "classichs-tools/card_sheets")
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	lang = args[0]
	out = args[1]
	var longest := 0
	var tightest := 0
	var i := 2
	while i < args.size():
		match args[i]:
			"--pack":
				Packs.set_active(Pack.open(args[i + 1], "imported"))
				i += 1
			"--longest":
				longest = int(args[i + 1])
				i += 1
			"--compare":
				tightest = int(args[i + 1])
				compare = true
				i += 1
			"--hand":
				CardLayout.auto = false
			_:
				ids.append(args[i])
		i += 1
	if ids.is_empty():
		ids = CardDb.all_ids()
		ids.sort()
	if longest > 0:
		var loc := CardText.hs_locale(lang)
		ids.sort_custom(func(a, b): return CardText.text(a, loc).length() > CardText.text(b, loc).length())
		ids = ids.slice(0, longest)
		for id in ids:
			print("%s %d %s %s %s" % [id, CardText.text(id, loc).length(), CardLayout.at(id, lang),
				CardLayout.problems(id, lang, 1.0), CardLayout.problems(id, lang, 1.9)])
	DirAccess.make_dir_recursive_absolute(out)
	if compare:
		_pick(tightest)
		root.size = Vector2i(PAIR)
	else:
		root.size = Vector2i(int(CELL.x * COLS), int(CELL.y * ROWS))
	root.content_scale_factor = 1.0
	_fill()


## The n cards whose fitted text (then name) comes out smallest, and what each gets both ways (<lang>.json).
func _pick(n: int) -> void:
	var size := func(id: String) -> Array:
		var e := CardLayout.at(id, lang, BIG)
		return [int(e.text), int(e.name), -CardText.text(id, CardText.hs_locale(lang)).length()]
	ids = ids.filter(func(id): return CardText.text(id, CardText.hs_locale(lang)) != "" or CardText.name(id, CardText.hs_locale(lang)).length() > 16)
	ids.sort_custom(func(a, b): return size.call(a) < size.call(b))
	ids = ids.slice(0, n)
	var info := []
	for id in ids:
		var row := {"id": id, "name": CardText.name(id, CardText.hs_locale(lang)), "text": CardText.text(id, CardText.hs_locale(lang))}
		for way in [["hand", false], ["auto", true]]:
			CardLayout.auto = way[1]
			row[way[0]] = {}
			for k in [BIG, SMALL]:
				var e := CardLayout.at(id, lang, k)
				row[way[0]][str(k)] = {"text": int(e.text), "name": int(e.name), "problems": CardLayout.problems(id, lang, k)}
		info.append(row)
	CardLayout.auto = true
	var f := FileAccess.open("%s/%s.json" % [out, lang], FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "\t"))


func _fill() -> void:
	for c in root.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color("2b2118")
	bg.size = Vector2(root.size)
	root.add_child(bg)
	if compare:
		for side in 2:  # the hand-set layout, the fitted one
			for row in 2:  # the big card, the hand's
				var k := BIG if row == 0 else SMALL
				var x := 10 + side * (120 * BIG + 10) + (0.0 if row == 0 else (120 * BIG - 120 * SMALL) / 2.0)
				_card(ids[sheet], Vector2(x, 10 + row * (90 * BIG + 10)), k, side == 1)
		return
	for i in COLS * ROWS:
		var n := sheet * COLS * ROWS + i
		if n >= ids.size():
			break
		var at := Vector2(i % COLS, i / COLS) * CELL
		var label := Label.new()
		label.text = ids[n]
		label.position = at + Vector2(6, 0)
		label.add_theme_font_size_override("font_size", 13)
		root.add_child(label)
		_card(ids[n], at + Vector2(8, 20), K, CardLayout.auto)


## The card from its name banner down, at scale k, its hand-set layout or the fitted one (auto).
func _card(id: String, at: Vector2, k: float, auto: bool) -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = at
	clip.size = Vector2(CardView.SIZE.x * k, 90 * k)
	root.add_child(clip)
	var cv := CardView.make(id, k)
	cv.locale = lang
	cv.show_boxes = not compare
	cv.position = Vector2(0, -80 * k)
	clip.add_child(cv)
	cv.draw.connect(func(): CardLayout.auto = auto)  # (each draws its own way)


func _process(_d: float) -> bool:
	_wait += 1
	if _wait < 4:
		return false
	_wait = 0
	var shot := root.get_texture().get_image()
	if compare:
		shot.get_region(Rect2i(Vector2i.ZERO, Vector2i(PAIR))).save_png("%s/%s_%s.png" % [out, lang, ids[sheet]])
		sheet += 1
		if sheet >= ids.size():
			quit()
			return true
	else:
		shot.save_png("%s/%s_%02d.png" % [out, lang, sheet])
		sheet += 1
		if sheet * COLS * ROWS >= ids.size():
			quit()
			return true
	_fill()
	return false
