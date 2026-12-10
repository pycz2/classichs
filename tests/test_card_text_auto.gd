extends TestCase
## The client fits every card's name, text and tribe itself (CardLayout.at, CardLayout.auto): at the card's size the
## biggest sizes that fit the frame's boxes, the lines evened out, cached. Every card of every pack and every version,
## in each of the 8 languages, at the hand's scale and the big card's: nothing sticks out or runs into a gem, no text
## below the readable minimum, and each size the biggest that fits (one step bigger would not).

const EXPANSIONS := "res://build/packs"  # tools/build_packs.sh (./run_tests.sh builds them)
const SCALES := [1.0, 1.9]  # the hand's card, the big card (the collection's; the match's is 1.8)
const FIREBALL := "VAN_CS2_029"
const ICE_BLOCK := "VAN_EX1_295"

static var _views: Array = []  # every pack, a pack with versions as each of its versions


func _auto(on: bool) -> bool:
	var was := CardLayout.auto
	CardLayout.auto = on
	return was


func test_a_short_text_gets_the_biggest_size_and_a_long_one_the_biggest_that_fits() -> void:
	var was := _auto(true)
	for k: float in SCALES:
		var short := CardLayout.at(FIREBALL, "en", k)
		eq(int(short.text), roundi(CardLayout.TEXT_MAX * k), "Fireball x%s: the biggest text size" % k)
		eq(int(short.name), roundi(CardLayout.NAME_MAX * k), "Fireball x%s: the biggest name size" % k)
		var long := CardLayout.at(ICE_BLOCK, "en", k)
		check(int(long.text) < int(short.text), "Ice Block x%s is smaller: %s" % [k, long])
		check(CardLayout.fits(ICE_BLOCK, "en", k, int(long.text)), "it fits at its size")
		check(not CardLayout.fits(ICE_BLOCK, "en", k, int(long.text) + 1), "one step bigger does not")
	check(int(CardLayout.at(ICE_BLOCK, "en", 1.9).text) > int(CardLayout.at(ICE_BLOCK, "en", 1.0).text), "a bigger card, bigger text")
	_auto(was)


func test_the_fitting_is_kept_per_card_language_and_size() -> void:
	var was := _auto(true)
	var a := CardLayout.at(ICE_BLOCK, "ru", 1.5)
	check(is_same(a, CardLayout.at(ICE_BLOCK, "ru", 1.5)), "the same entry the second time")
	check(not is_same(a, CardLayout.at(ICE_BLOCK, "ru", 1.9)), "another size, another entry")
	check(is_same(CardLayout.paragraph(ICE_BLOCK, "ru", 1.5), CardLayout.paragraph(ICE_BLOCK, "ru", 1.5)), "its paragraph is kept too")
	_auto(was)


## Its lines are evened out: no word alone on the last line when the same number of lines can share it.
func test_lines_are_even() -> void:
	var rich := "Your minions with Taunt have +2 Health."
	var e := CardLayout.fit_text(rich)
	var sp := CardLayout._spans_of(rich)
	var greedy := CardLayout._lines_of(CardLayout._build(sp, int(e.text), CardLayout.TEXT_BOX.size.x - 2, CardLayout.LEADING_CUT), sp)
	check(not greedy[-1].contains(" "), "(the test's text leaves a word alone when wrapped as wide as it goes: %s)" % [greedy])
	eq(e.lines.size(), greedy.size(), "the same number of lines: %s" % [e.lines])
	check(e.lines[-1].contains(" "), "the last line has company: %s" % [e.lines])


## Words a no-break space ties stay together, but may part when nothing else fits.
func test_words_tied_by_a_no_break_space_may_part() -> void:
	eq(CardLayout._ways("призывает удивительное\u00a0изобретение.", false), ["призывает удивительное\u00a0изобретение.",
		"призывает удивительное изобретение."], "kept together first")


## A one-letter word goes with the next one, a number with its short unit: neither is left at a line's end.
func test_short_words_stay_with_the_next() -> void:
	var tied: String = CardLayout._ways("оружие теряет 1 ед. прочности и в руку.", false)[0]
	eq(tied, "оружие теряет 1 ед. прочности и в руку.", "tied")


func test_the_text_keeps_clear_of_the_rarity_gem() -> void:
	var obs := CardLayout.obstacles(ICE_BLOCK)  # an Epic spell: its rarity gem, no stat gems
	eq(obs.size(), 1, "one gem: %s" % [obs])
	check(obs[0][0].y > CardLayout.TEXT_BOX.position.y - obs[0][1], "it reaches into the text box")
	eq(CardLayout.obstacles("VAN_CS2_182").size(), 3, "a minion: its stat gems and its rarity gem")


func test_hand_set_layouts_are_used_when_auto_is_off() -> void:
	var was := _auto(false)
	var hand := CardLayout.of(ICE_BLOCK, "en")
	var e := CardLayout.at(ICE_BLOCK, "en", 1.9)
	eq(int(e.text), int(int(hand.text) * 1.9), "the hand-set size, scaled")
	eq(e.lines, hand.lines, "its own lines")
	_auto(true)
	check(not is_same(e, CardLayout.at(ICE_BLOCK, "en", 1.9)), "the fitted one apart")
	_auto(was)


func test_every_face_fits_en() -> void:
	_sweep("en")


func test_every_face_fits_ru() -> void:
	_sweep("ru")


func test_every_face_fits_de() -> void:
	_sweep("de")


func test_every_face_fits_fr() -> void:
	_sweep("fr")


func test_every_face_fits_es() -> void:
	_sweep("es")


func test_every_face_fits_pt_br() -> void:
	_sweep("pt_BR")


func test_every_face_fits_it() -> void:
	_sweep("it")


func test_every_face_fits_pl() -> void:
	_sweep("pl")


func _every_view() -> Array:
	if _views.is_empty():
		var packs: Array = Packs.all().filter(func(p: Pack): return p.builtin())
		var have := packs.map(func(p: Pack): return p.id())
		for f in DirAccess.get_files_at(ProjectSettings.globalize_path(EXPANSIONS)):
			var p := Pack.open(ProjectSettings.globalize_path(EXPANSIONS) + "/" + f, "imported") if f.ends_with(".cardpack") else null
			if p and not have.has(p.id()):
				packs.append(p)
		for p: Pack in packs:
			_views.append_array([p] if p.versions().is_empty() else p.versions().map(func(v): return p.version_view(str(v.id))))
	return _views


func _sweep(lang: String) -> void:
	var was := _auto(true)
	var views := _every_view()
	check(views.size() >= 70, "every pack and version: %d" % views.size())
	var loc := CardText.hs_locale(lang)
	var bad := []
	var n := 0
	var seen := {}  # one check for a face many versions share
	for v: Pack in views:
		CardDb.begin(v)
		for id in CardDb.all_ids():
			var c := CardDb.card(id)
			var key := "%s|%s|%s|%s|%s|%s" % [id, c.get("text", {}).get(loc, ""), c.get("name", {}).get(loc, ""), c.get("race"), c.get("type"), c.get("rarity")]
			if seen.has(key):
				continue
			seen[key] = true
			n += 1
			for k: float in SCALES:
				var why := CardLayout.problems(id, lang, k)
				var e := CardLayout.at(id, lang, k)
				if int(e.text) < roundi(CardLayout.TEXT_MIN * k):
					why.append("text %d below the minimum" % e.text)
				if int(e.text) < roundi(CardLayout.TEXT_MAX * k) and CardLayout.fits(id, lang, k, int(e.text) + 1):
					why.append("text %d: a bigger one fits" % e.text)
				if int(e.name) < roundi(CardLayout.NAME_MAX * k) and CardLayout.name_fits(CardText.name(id, loc), int(e.name) + 1, k):
					why.append("name %d: a bigger one fits" % e.name)
				if not why.is_empty():
					bad.append("%s %s %s x%s %s" % [v.id(), v.version_id, id, k, why])
		CardDb.end()
	_auto(was)
	check(n > 1000, "%s: %d faces" % [lang, n])
	eq(bad.slice(0, 10), [], "%s: %d of %d faces with problems" % [lang, bad.size(), n])
