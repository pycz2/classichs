extends TestCase
## The Classic pack's hand-set layouts (data/card_layout/<lang>.json, used with CardLayout.auto off): each card
## face has its lines written out, they say what the card says, and nothing sticks out of its box or runs into the
## gems. (The fitted layouts: test_card_text_auto.gd.)


func test_every_card_face_is_laid_out_without_problems() -> void:
	CardLayout.auto = false
	var bad := []
	for id in CardDb.all_ids():
		for lang in CardLayout.LANGS:
			var pr := CardLayout.problems(id, lang).filter(func(x): return x != "hits the rarity gem")  # (set before it counted)
			if not pr.is_empty():
				bad.append("%s %s %s" % [id, lang, pr])
	CardLayout.auto = true
	eq(bad.slice(0, 10), [], "%d card faces with problems" % bad.size())


func test_problems_are_found() -> void:
	CardLayout.auto = false
	var was := CardLayout.of("VAN_CS2_029", "en").duplicate(true)  # Fireball
	CardLayout.store("VAN_CS2_029", "en", {"text": 11, "name": 12, "lines": ["Deal 6 damage. Deal 6 damage. Deal 6 damage."]})
	eq(CardLayout.problems("VAN_CS2_029", "en"), ["text differs", "line too wide"], "a wrong text in one long line")
	CardLayout.store("VAN_CS2_029", "en", {"text": 11, "name": 60, "lines": ["De", "al", "[b]6[/b]", "dam", "age."]})
	eq(CardLayout.problems("VAN_CS2_029", "en"), ["name too long", "text too tall", "text too low"], "a big name, too many lines")
	CardLayout.store("VAN_CS2_029", "en", {"text": 11, "name": 12, "lines": ["Deal 6 damage."], "dy": -30})
	eq(CardLayout.problems("VAN_CS2_029", "en"), ["text too high", "hits the rarity gem"], "moved up into the name and its rarity gem")
	CardLayout.store("VAN_CS2_029", "en", was)
	CardLayout.auto = true


func test_keywords_become_bold() -> void:
	var r := CardText.rich("VAN_CS2_150", "ruRU")  # Stormpike Commando
	check(r.begins_with("[b]Боевой клич:[/b]"), r)
	check(not r.contains("  "), "spaces collapsed: " + r)
	var spans := CardLayout.spans("VAN_CS2_150", "ru")
	eq(spans[0], ["Боевой клич:", true], "the keyword span is bold")


func test_card_lab_shows_every_language_and_changes_a_layout() -> void:
	var lab := CardLab.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(lab)
	lab.find("VAN_CS2_029")  # Fireball
	eq(lab.ids[lab.index], "VAN_CS2_029", "found by id")
	for lang in CardLayout.LANGS:
		check(lab.find_child("Lang_" + lang, true, false) != null, "a panel for " + lang)
	var was := CardLayout.of("VAN_CS2_029", "ru").duplicate(true)
	lab.change("VAN_CS2_029", "ru", "text", -1)
	eq(int(CardLayout.of("VAN_CS2_029", "ru").text), int(was.text) - 1, "smaller text")
	lab.set_lines("VAN_CS2_029", "ru", "Наносит 6 ед.\nурона.")
	eq(CardLayout.of("VAN_CS2_029", "ru").lines, ["Наносит 6 ед.", "урона."], "lines as typed")
	CardLayout.store("VAN_CS2_029", "ru", was)
	var hand := lab.find_child("Hand", true, false) as CheckButton
	hand.button_pressed = true
	check(not CardLayout.auto, "Hand-set: the hand-set layouts")
	lab.free()
	check(CardLayout.auto, "the fitting again after the lab")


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


## A fitted text (a pack without written layouts) may join its lines into one paragraph, but a line of keywords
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
