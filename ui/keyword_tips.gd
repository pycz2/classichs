class_name KeywordTips
extends VBoxContainer
## Small parchment boxes beside a big card, one per keyword on it, explaining
## what the keyword does (the active pack's locales `mechanics`, in the interface language),
## then small cards of what the card can bring into the game (CardDb.related).

const WIDTH := 210.0
## The related cards' size: two in a row fill WIDTH.
const RELATED_SCALE := 0.85
## More related cards than this turn on a wheel (Wheel).
const RELATED_SHOWN := 6

static var _data := {}  # client mechanic name -> {name: {lang: text}, text: {lang: tip}}
## The cards whose scripts put these hidden enchantments on (g.enchant {hooks}): the Changes box
## names them with their text. ponytail: the Classic pack's; another pack's show the hook's name.
const ENCH_SOURCES := {"ench:corruption": "VAN_CS2_063", "ench:shadow_madness": "VAN_EX1_334",
	"ench:power_overwhelming": "VAN_EX1_316", "ench:ancestral_spirit": "VAN_CS2_038", "ench:soul_of_the_forest": "VAN_EX1_158",
	"ench:blessing_of_wisdom": "VAN_EX1_363", "ench:nightmare": "VAN_DREAM_05", "ench:conceal": "VAN_EX1_128",
	"ench:headcrack": "VAN_EX1_137", "ench:commanding_shout": "VAN_NEW1_036", "ench:transcendence": "TU4f_006"}


## Keywords whose box shows only when the card's text names them in bold: patch 11.0 (The Witchwood) took the word
## Enrage off the cards' texts ("Has +3 Attack while damaged"), which keep the keyword for its damaged look. ponytail:
## only Enrage; the other hook keywords keep their boxes (Fatespinner's Choose One, which its text does not name).
const TEXT_ONLY := ["ENRAGED"]


static func reset() -> void:
	_data = {}


static func _keywords() -> Dictionary:
	var p := Packs.active()
	if _data.is_empty() and p:
		for lang in p.manifest.get("locales", []):
			var mech = p.locale(lang).get("mechanics", {})
			for name in mech if mech is Dictionary else {}:
				var e: Dictionary = _data.get_or_add(Packs.client_name(name), {"name": {}, "text": {}})
				if mech[name].has("name"):
					e.name[lang] = mech[name].name
				if mech[name].has("tip"):
					e.text[lang] = mech[name].tip
		for k in _data:  # the client falls back to English: the pack's default language is it
			for f in ["name", "text"]:
				if not _data[k][f].has("en"):
					_data[k][f].en = _data[k][f].get(p.default_locale(), "")
	return _data


## The card's keywords: its mechanics, and keywords written in bold in its text
## (the Classic data lists no mechanic for Enrage). POISONOUS marks "Destroy any
## minion damaged by this minion" (it has no keyword box).
static func keywords_of(card_id: String) -> Array:
	var c := CardDb.card(card_id)
	var out: Array = c.get("mechanics", []).duplicate()
	var en: String = c.get("text", {}).get("enUS", "") if c.get("text") is Dictionary else ""
	var kw := _keywords()
	for k in kw:
		if not out.has(k) and en.contains("<b>" + String(kw[k].name.en)):
			out.append(k)
	if en.contains("Destroy any minion damaged by this minion"):
		out.append("POISONOUS")
	return out


## What changed on a minion compared with its card: buffs (with the card that
## gave them), auras, set values, gained keywords, Silence.
static func changes(e: GameView.Ent) -> Array:
	var out := []
	if e == null:
		return out
	var tr := func(k: String) -> String: return TranslationServer.translate(k)
	var src := func(d: Dictionary) -> String:  # (a Magnetic minion fused in: its card, when it has hooks)
		var by := str(d.get("src", d.get("hooks", "") if d.has("fuse") else ""))
		return (" — " + CardText.name(by)) if by != "" else ""
	for ench in e.enchantments:
		var line := ""
		if ench.has("set_atk"):
			line = tr.call("Attack set to %d") % ench.set_atk
		if ench.has("set_hp"):
			line = (line + ", " if line != "" else "") + tr.call("Health set to %d") % ench.set_hp
		if line == "" and (int(ench.get("atk", 0)) != 0 or int(ench.get("hp", 0)) != 0):
			line = "%+d/%+d" % [int(ench.get("atk", 0)), int(ench.get("hp", 0))]
		if line == "" and ench.has("hooks"):  # a hidden effect: the card that cast it, and what it does
			var by: String = ENCH_SOURCES.get(ench.hooks, "")
			line = "%s: %s" % [CardText.name(by), CardText.text(by)] if CardDb.has(by) \
				else str(ench.hooks).trim_prefix("ench:").capitalize()
		if line != "":
			if ench.get("eot", false):
				line += " (%s)" % tr.call("this turn")
			out.append(line + src.call(ench))
	for card in e.aura.get("src", {}):
		var v: Array = e.aura.src[card]
		out.append("%+d/%+d — %s (%s)" % [v[0], v[1], CardText.name(card), tr.call("aura")])
	var base: Array = e.card().get("mechanics", [])
	var kw := _keywords()
	var lang := TranslationServer.get_locale()
	for k in ["TAUNT", "CHARGE", "DIVINE_SHIELD", "STEALTH", "WINDFURY", "IMMUNE", "LIFESTEAL", "POISONOUS", "RUSH", "ECHO"]:
		if e.has(k) and not base.has(k) and kw.has(k):
			out.append(kw[k].name.get(lang, kw[k].name.en))
	if e.has("FROZEN"):
		out.append(tr.call("Frozen"))
	if e.silenced:
		out.append(tr.call("Silenced"))
	return out


## A mechanic's name (client name: "UNTOUCHABLE") in the player's language, from the active pack ("" if it has none).
static func name_of(m: String) -> String:
	var kw := _keywords()
	return str(kw[m].name.get(TranslationServer.get_locale(), kw[m].name.en)) if kw.has(m) else ""


static func make(card_id: String, e: GameView.Ent = null) -> KeywordTips:
	var tips := KeywordTips.new()
	tips.name = "KeywordTips"
	tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tips.add_theme_constant_override("separation", 6)
	var lang := TranslationServer.get_locale()
	var kw := _keywords()
	var quest := _quest_box(e)
	if quest:
		tips.add_child(quest)
	var lines := changes(e)
	if not lines.is_empty():
		tips.add_child(_box("Changes", TranslationServer.translate("Changes"), "\n".join(lines), Color("dcefd2")))
	var ms := keywords_of(card_id)
	if e and e.has("ECHO") and not ms.has("ECHO"):  # (a hand card under Glinda Crowskin's aura)
		ms.append("ECHO")
	var en: String = str(CardDb.card(card_id).get("text", {}).get("enUS", "")) if CardDb.card(card_id).get("text") is Dictionary else ""
	for m in ms:
		if TEXT_ONLY.has(m) and kw.has(m) and not en.contains("<b>" + String(kw[m].name.en)):
			continue
		if kw.has(m):
			tips.add_child(_box("Title" + m, kw[m].name.get(lang, kw[m].name.en), kw[m].text.get(lang, kw[m].text.en), Color("efe0bd")))
	if tips.get_child_count() > WHEEL_AFTER:
		var boxes := tips.get_children()
		for b in boxes:
			tips.remove_child(b)
		tips.add_child(_Wheel.new(boxes))
	var related := CardDb.related(card_id)
	if related.size() > RELATED_SHOWN:
		tips.add_child(Wheel.new(related))
	elif not related.is_empty():
		var grid := GridContainer.new()
		grid.name = "Related"
		grid.columns = 2
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_theme_constant_override("h_separation", int(WIDTH - 2 * CardView.SIZE.x * RELATED_SCALE))
		grid.add_theme_constant_override("v_separation", 6)
		for id: String in related:
			var cv := CardView.make(id, RELATED_SCALE)
			cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(cv)
		tips.add_child(grid)
	return tips


## A Quest's progress ("2/4", public as the Quest is) and, for one that counts cards (The Caverns Below: its tags
## "<NAME>_<card id>": how many of each were played), the cards counted most, each with its count. null for others.
static func _quest_box(e: GameView.Ent) -> PanelContainer:
	var total := int(e.tags.get("QUEST_PROGRESS_TOTAL", 0)) if e else 0
	if total <= 0:
		return null
	var box := _box("QuestProgress", TranslationServer.translate("Quest progress"), "%d/%d" % [int(e.tags.get("QUEST_PROGRESS", 0)), total], Color("f6d9a8"))
	box.name = "QuestProgress"
	var counts := {}
	for k in e.tags:
		var id := str(k).substr(str(k).find("_") + 1)
		if str(k).contains("_") and CardDb.has(id) and int(e.tags[k]) > 0:
			counts[id] = int(e.tags[k])
	if counts.is_empty():
		return box
	var most: int = counts.values().max()
	var grid := GridContainer.new()
	grid.name = "QuestLeaders"
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ids := counts.keys().filter(func(id): return counts[id] == most)
	ids.sort()
	for id: String in ids:
		var cell := VBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cv := CardView.make(id, 0.7)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cv)
		var n := Label.new()
		n.text = "×%d" % most
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_font_size_override("font_size", 16)
		n.add_theme_color_override("font_color", Color("2a1a08"))
		cell.add_child(n)
		grid.add_child(cell)
	box.get_child(0).add_child(grid)
	return box


static func _box(title_name: String, title_text: String, body: String, color: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = title_name if title_name == "Changes" else "Box"
	var st := Palette.box(color, 10, Color("8a6d3b"), 2)
	st.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel", Tactile.panel(st))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	var title := Label.new()
	title.name = title_name
	title.text = title_text
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("2a1a08"))
	col.add_child(title)
	var text := Label.new()
	text.text = body
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = WIDTH - 16
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_color", Color("3b2a14"))
	col.add_child(text)
	return box


## More boxes than this go round in a wheel: a window as tall as the first ones, the column
## moving up through it endlessly (the first box comes again from below after the last).
const WHEEL_AFTER := 6


class _Wheel:
	extends Control
	const SPEED := 28.0  # px a second
	const SEP := 6
	const SHADOW := 24.0  # a box's shadow reaches this far out (Tactile.Box's panel: 14 px blur, 7 down)
	var reel := VBoxContainer.new()
	## Cuts the reel off above and below the window; wider than it by the boxes' shadows on both sides (a clip at
	## the window's own sides would cut them: pieces of the relief cut off).
	var window := Control.new()
	var _loop := 0.0  # one round: the boxes' height with their gaps

	func _init(boxes: Array) -> void:
		name = "Wheel"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.position.x = -SHADOW
		reel.position.x = SHADOW
		reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reel.add_theme_constant_override("separation", SEP)
		for b: Control in boxes:
			reel.add_child(b)
		for b: Control in boxes:  # the second round follows the first
			reel.add_child(b.duplicate())
		window.add_child(reel)
		add_child(window)

	func _ready() -> void:  # (in the tree: the wrapped texts have their heights)
		var h := 0.0
		for i in reel.get_child_count():
			var bh: float = (reel.get_child(i) as Control).get_combined_minimum_size().y + SEP
			if i < WHEEL_AFTER:
				h += bh
			if i < reel.get_child_count() / 2:
				_loop += bh
		custom_minimum_size = Vector2(WIDTH, h - SEP)
		window.size = Vector2(WIDTH + 2 * SHADOW, h - SEP)

	func _process(delta: float) -> void:
		if _loop > 0.0 and not Anim.instant:
			reel.position.y = -fposmod(-reel.position.y + SPEED * delta, _loop)


## Places the boxes beside rect (right of it, or left when there is no room), on the screen.
func beside(rect: Rect2) -> void:
	var x := rect.end.x + 8 if rect.end.x + 8 + WIDTH < 1280 else rect.position.x - WIDTH - 8
	position = Vector2(x, maxf(8, minf(rect.position.y + 6, 712 - get_combined_minimum_size().y)))


## The related cards on a wheel seen from the side, two in a row: the rows go up, flatten and darken as they
## turn away, and come back from below, endlessly.
class Wheel extends Control:
	const STEP := PI / 3.0  # between two rows
	const SPEED := 0.3  # rows a second
	var turn := 0.0

	func _init(ids: Array) -> void:
		name = "Related"
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(WIDTH, CardView.SIZE.y * RELATED_SCALE * 2.5)
		for id: String in ids:
			var cv := CardView.make(id, RELATED_SCALE)
			cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.pivot_offset = cv.size / 2.0
			add_child(cv)
		_place()

	func _process(delta: float) -> void:
		turn += delta * SPEED
		_place()

	func _place() -> void:
		var rows := ceili(get_child_count() / 2.0)
		var card := CardView.SIZE * RELATED_SCALE
		var mid := custom_minimum_size.y / 2.0
		for i in get_child_count():
			var cv := get_child(i) as Control
			var a := (fposmod(floori(i / 2.0) - turn + rows / 2.0, rows) - rows / 2.0) * STEP  # 0: the row in front
			cv.visible = absf(a) < PI / 2.0
			cv.scale = Vector2(1.0, maxf(0.01, cos(a)))
			cv.position = Vector2((i % 2) * (WIDTH - card.x), mid + (mid - card.y * cv.scale.y / 2.0) * sin(a) - card.y / 2.0)  # inside the wheel's box
			cv.modulate = Color.WHITE.darkened(0.7 * (1.0 - cos(a)))
