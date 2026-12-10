extends TestCase
## Card faces: the layout checks (CardLayout.problems) and the card lab, bold keywords and their boxes. (Every card
## face fitted without problems: test_card_text_auto.gd.)


## The checks find what is wrong with a card's lines: a fitted entry spoiled on purpose (at() gives the kept one).
func test_problems_are_found() -> void:
	var e := CardLayout.at("VAN_CS2_029", "en")  # Fireball
	eq(CardLayout.problems("VAN_CS2_029", "en"), [], "fitted: no problems")
	var spoil := func(text: int, name: int, lines: Array) -> void:
		e.text = text
		e.name = name
		e.lines = lines
		e.p = CardLayout._drawn(lines, text, CardLayout.LEADING_CUT)
	spoil.call(11, 12, ["Deal 6 damage. Deal 6 damage. Deal 6 damage."])
	eq(CardLayout.problems("VAN_CS2_029", "en"), ["text differs", "line too wide"], "a wrong text in one long line")
	spoil.call(11, 60, ["De", "al", "[b]6[/b]", "dam", "age."])
	eq(CardLayout.problems("VAN_CS2_029", "en"), ["name too long", "text too tall", "text too low"], "a big name, too many lines")
	CardLayout.reset()  # (fitted anew)
	eq(CardLayout.problems("VAN_CS2_029", "en"), [], "fitted again")


func test_keywords_become_bold() -> void:
	var r := CardText.rich("VAN_CS2_150", "ruRU")  # Stormpike Commando
	check(r.begins_with("[b]Боевой клич:[/b]"), r)
	check(not r.contains("  "), "spaces collapsed: " + r)
	var spans := CardLayout.spans("VAN_CS2_150", "ru")
	eq(spans[0], ["Боевой клич:", true], "the keyword span is bold")


func test_card_lab_shows_every_language_fitted() -> void:
	var lab := CardLab.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(lab)
	lab.find("VAN_CS2_029")  # Fireball
	eq(lab.ids[lab.index], "VAN_CS2_029", "found by id")
	for lang in CardLayout.LANGS:
		var panel := lab.find_child("Lang_" + lang, true, false)
		check(panel != null, "a panel for " + lang)
		check((panel.find_child("Status", true, false) as Label).text.ends_with("OK"), "%s: no problems" % lang)
		var e := CardLayout.at("VAN_CS2_029", lang, CardLab.K)
		check((panel.find_child("Sizes", true, false) as Label).text.begins_with("text %d  name %d" % [e.text, e.name]), "%s: the fitted sizes" % lang)
	check(lab.find_child("Save", true, false) == null and lab.find_child("Hand", true, false) == null, "nothing to set by hand")
	lab.free()


func test_keywords_come_from_bold_text_too() -> void:
	check(KeywordTips.keywords_of("VAN_EX1_393").has("ENRAGED"), "Amani Berserker: Enrage from its text")
	check(KeywordTips.keywords_of("VAN_EX1_170").has("POISONOUS"), "Emperor Cobra is poisonous")
	check(not KeywordTips.keywords_of("VAN_CS2_182").has("POISONOUS"), "a plain minion is not")
	var tips := KeywordTips.make("VAN_EX1_393")
	check(tips.get_child_count() == 1, "Enrage gets its box")
	tips.free()


func test_elusive_has_a_keyword_box() -> void:
	check(KeywordTips.keywords_of("VAN_NEW1_023").has("ELUSIVE"), "Faerie Dragon is Elusive")
	var tips := KeywordTips.make("VAN_NEW1_023")
	check(tips.get_child_count() >= 1, "and gets its box")
	tips.free()


## A fitted text may join its lines into one paragraph, but a line of keywords
## alone keeps its own line, as on the game's cards; a keyword that leads into its text ("Deathrattle:") joins it.
func test_a_keyword_line_keeps_its_own_line_when_fitted() -> void:
	var e := CardLayout.fit_text("[b]Taunt[/b]\n[b]Deathrattle:[/b] If you're holding a Dragon, deal 3 damage to all minions.", CardLayout.GEMS)
	eq(e.lines[0], "[b]Taunt[/b]", "Taunt alone: %s" % [e.lines])
	check(e.lines[1].begins_with("[b]Deathrattle:[/b] If"), "Deathrattle runs on: %s" % [e.lines])
	# Zilliax: its second line is bold as a whole (nested bold)
	e = CardLayout.fit_text("[b]Magnetic[/b]\n[b][b]Divine Shield[/b], [b]Taunt[/b], Lifesteal, Rush[/b]", CardLayout.GEMS)
	eq(e.lines[0], "[b]Magnetic[/b]", "Magnetic alone: %s" % [e.lines])
	check(CardLayout._spans_of("\n".join(e.lines)).all(func(x): return x[1] or x[0].strip_edges() == ""), "all of it bold: %s" % [e.lines])
	e = CardLayout.fit_text("[b]Magnetismo[/b]\n[b][b]Escudo divino[/b]\n[b]Provocar[/b]\nRobo de vida\nEmbestir[/b]", CardLayout.GEMS)
	eq(e.lines.slice(-2), ["[b]Robo de vida[/b]", "[b]Embestir[/b]"], "a keyword line inside an outer bold: %s" % [e.lines])
