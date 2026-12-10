extends TestCase
## Standard and Wild (rules.json `formats`, packs/eras): the client's card lists, Wild decks marked, the deck builder's
## format filter, and Training started in a format. A game with one format shows no switch and plays as before.

const STORE := "user://test_formats_decks.json"
## Naxxramas with two formats (made up for the test): Standard = the Basic and Classic cards without Fireball.
const FORMATS := {"standard": {"sets": ["VANILLA"], "exclude": ["VAN_CS2_029"]}, "wild": {"sets": ["VANILLA", "NAXX"]}}

var _pack: Pack


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## Installs and activates the test pack, with an empty deck store.
func _setup() -> void:
	var naxx: Pack = Packs.all().filter(func(p): return p.id() == "naxx-2014")[0]
	var at := "user://test_formats_src.cardpack"
	var f := FileAccess.open(at, FileAccess.WRITE)
	f.store_buffer(Packs.bytes_of(naxx))
	f.close()
	var p := Pack.open(at)
	var rules: Dictionary = p.rules().duplicate(true)
	var man: Dictionary = p.manifest.duplicate(true)
	p.close()
	rules.formats = FORMATS
	man.id = "test.formats"
	var bytes := _repacked(at, {"rules.json": Pack.canonical(rules).to_utf8_buffer()})
	f = FileAccess.open(at, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	p = Pack.open(at)
	man.rules_hash = p.computed_rules_hash()
	p.close()
	var r := Packs.install(_repacked(at, {"manifest.json": Pack.canonical(man).to_utf8_buffer()}), "imported")
	DirAccess.remove_absolute(at)
	_pack = r.get("pack")
	check(_pack != null, "installed: " + str(r))
	Packs.set_active(_pack)
	DeckStore.path = STORE
	DeckStore.save_all([])


func _teardown() -> void:
	Packs.set_active(Packs.all().filter(func(p): return p.id() == "classic-2014")[0])
	if _pack:
		Packs.remove(Packs.find(Packs.content_hash(_pack)))
	DirAccess.remove_absolute(STORE)
	DeckStore.path = DeckStore.DEFAULT_PATH


func _repacked(src: String, change: Dictionary) -> PackedByteArray:
	var out := "user://test_formats_out.zip"
	var r := ZIPReader.new()
	r.open(src)
	var w := ZIPPacker.new()
	w.open(out)
	for name in r.get_files():
		if not change.has(name):
			w.start_file(name)
			w.write_file(r.read_file(name))
			w.close_file()
	for name in change:
		w.start_file(name)
		w.write_file(change[name])
		w.close_file()
	w.close()
	r.close()
	var bytes := FileAccess.get_file_as_bytes(out)
	DirAccess.remove_absolute(out)
	return bytes


func _deck(name: String, cards: Array) -> Deck:
	var d := Deck.new()
	d.name = name
	d.hero = Decks.hero("MAGE")
	for c in cards:
		d.cards.append(c)
	return d


func test_the_cards_and_decks_of_each_format() -> void:
	_setup()
	eq(CardDb.formats(), ["standard", "wild"], "the game's formats")
	var std := CardDb.collectible("standard")
	check(not std.has("FP1_002") and not std.has("VAN_CS2_029") and std.has("VAN_EX1_277"), "Standard: no Naxxramas card, no Fireball")
	check(CardDb.collectible("wild").has("FP1_002") and CardDb.collectible().has("VAN_CS2_029"), "Wild and no format: every card")
	var basic := Decks.basic("MAGE", "standard")
	eq([basic.size(), basic.has("VAN_CS2_029")], [30, false], "the bot's Standard deck has no Wild card")
	check(Decks.basic("MAGE").has("VAN_CS2_029"), "its Wild deck has")
	var wild := _deck("Wild", basic.slice(0, 29) + ["FP1_002"])
	check(wild.wild_only() and not _deck("Std", basic).wild_only(), "a deck with a Naxxramas card is a Wild deck")
	wild.arena = true
	check(not wild.wild_only(), "an Arena deck is no Wild deck")
	wild.arena = false
	var d := {"hero": wild.hero, "cards": Array(wild.cards)}
	eq(Rules.deck_error(d, "standard"), "This deck has cards that are not in this format", "the engine refuses it in Standard")
	eq([Rules.deck_error(d, "wild"), Rules.deck_error(d)], ["", ""], "and takes it in Wild")
	eq(Rules.validate(d, "standard"), str(TranslationServer.translate("This deck has cards that are not in this format")), "translated")
	var row := DeckTiles.DeckRow.new(wild)
	eq(row.format_tip(), tr("Wild deck"), "its tile shows Wild")
	row.free()
	_teardown()


## Contract 2: a deck has its format; a Standard deck takes only Standard cards, Make Wild is one-way, a Wild deck is
## Standard again only with Standard cards alone; the dictionary carries it.
func test_a_deck_keeps_its_format() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	var d := _deck("Std", basic.slice(0, 29))
	eq(d.format, "standard", "Standard cards: a Standard deck")
	check(d.can_add("FP1_002") != "", "a Standard deck refuses a Naxxramas card")
	eq(d.add("FP1_002"), d.can_add("FP1_002"), "not added")
	eq(d.cards.size(), 29, "still 29")
	d.make_wild()
	eq([d.format, d.wild_only()], ["wild", true], "made Wild")
	eq(d.add("FP1_002"), "", "now it takes it")
	eq(Deck.from_dict(d.to_dict()).format, "wild", "kept in its dictionary")
	eq(d.to_dict().format, "wild", "as format")
	check(not d.make_standard() and d.format == "wild", "a Wild card in it: it stays Wild")
	d.remove("FP1_002")
	check(d.make_standard() and d.format == "standard", "Standard cards alone: Standard again")
	var made := _deck("Made", basic.slice(0, 10))
	made.make_wild()
	eq(Deck.from_dict(made.to_dict()).format, "wild", "a Wild deck of Standard cards stays Wild")
	eq(Deck.from_dict({"hero": d.hero, "cards": ["FP1_002"], "format": "standard"}).format, "wild", "a Standard deck with a Wild card is Wild")
	eq(Deck.from_dict({"hero": d.hero, "cards": basic}).format, "standard", "an old deck: by its cards")
	var arena := Deck.from_dict({"hero": d.hero, "cards": ["FP1_002"], "arena": true})
	check(not arena.to_dict().has("format") and not arena.wild_only(), "an Arena deck has none")
	eq(Decks.templates().map(func(t): return t.format).filter(func(f): return f not in ["standard", "wild"]), [], "templates are marked")
	_teardown()


## An old decks file (no formats) gets each deck's format once, from its cards, and keeps it.
func test_old_decks_get_their_format_once() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	DeckStore.write(DeckStore.file(), [{"name": "S", "hero": Decks.hero("MAGE"), "cards": basic},
		{"name": "W", "hero": Decks.hero("MAGE"), "cards": ["FP1_002"]}])
	eq(DeckStore.load_all().map(func(d): return d.format), ["standard", "wild"], "by their cards")
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DeckStore.file()))
	eq(kept.decks.map(func(d): return d.get("format")), ["standard", "wild"], "written into the file")
	_teardown()


## Decks.format_of reads another pack's formats; a game with one format has Standard decks only.
func test_format_of_any_pack() -> void:
	_setup()
	var p := Packs.active()
	Packs.set_active(Packs.all().filter(func(x): return x.id() == "classic-2014")[0])
	eq([Decks.format_of(["VAN_CS2_182"], p), Decks.format_of(["VAN_CS2_182", "FP1_002"], p), Decks.format_of(["VAN_CS2_029"], p)],
		["standard", "wild", "wild"], "the test pack's Standard: no Naxxramas card, no Fireball")
	eq(Decks.format_of(["FP1_002"], Packs.active()), "standard", "one format: Standard")
	_teardown()


## The ivy of a Wild deck: drawn on a canvas item, or as a node over a rect.
func test_the_wild_frame() -> void:
	var node: Control = DeckFrames.wild(Rect2(10, 20, 300, 68))
	check(node is Control and node.position == Vector2(10, 20) and node.size == Vector2(300, 68), "a node over the rect")
	eq(node.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it takes no clicks")
	node.free()
	var row := DeckFrames.pieces(Rect2(0, 0, 300, 64))
	eq(row.slice(0, 4).map(func(p): return p[1].origin), [Vector2(3, 3), Vector2(297, 3), Vector2(297, 61), Vector2(3, 61)],
		"a corner at each corner, its stems 3 px in")
	eq(row.slice(0, 4).map(func(p): return p[0].resource_path.get_file()), ["corner_a.png", "corner_b.png", "corner_a.png", "corner_b.png"],
		"the two corner pictures by turns")
	check(row.slice(0, 4).all(func(p): return absf((p[1] * p[3].end - p[1].origin).y) <= 29.01), "a low row: each corner reaches half way down")
	var edges := row.slice(4)
	check(not edges.is_empty() and edges.all(func(p): return p[1].origin.y in [3.0, 61.0]), "edge pieces only on the long sides, on the stem's line")
	var box := DeckFrames.pieces(Rect2(0, 0, 244, 160))
	check(box.slice(4).any(func(p): return p[1].x.x == 0.0 and p[1].x.y != 0.0), "a tall box: the ivy goes down its sides too")


## A deck row wears the ivy only for a Wild deck of a game with both formats.
func test_a_wild_row_wears_the_frame() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	var std := DeckTiles.DeckRow.new(_deck("Std", basic))
	var wild := DeckTiles.DeckRow.new(_deck("Wild", basic.slice(0, 29) + ["FP1_002"]))
	eq([std.framed(), wild.framed()], [false, true], "the Wild row framed, the Standard one plain")
	std.free()
	wild.free()
	_teardown()


func test_training_in_standard_or_wild() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	DeckStore.save_all([_deck("Std", basic), _deck("Wild", basic.slice(0, 29) + ["FP1_002"])])
	var t := TrainingSetup.new()
	root().add_child(t)
	var started := []
	t.start.connect(func(deck, _bot): started.append([deck.name, t.format]))
	eq(t.format, "standard", "Standard first")
	var std_b := t.find_child("Format_standard", true, false) as Button
	var wild_b := t.find_child("Format_wild", true, false) as Button
	check(std_b != null and wild_b != null and std_b.button_pressed, "the Standard/Wild switch")
	var wild_row: DeckTiles.DeckRow = t.chooser.rows.filter(func(r): return r.deck.name == "Wild")[0]
	check(wild_row.disabled and wild_row.tooltip_text != "", "a Wild deck greyed out for Standard, with why")
	t.chooser.pick(wild_row.deck)
	eq(t.step, 1, "and refused")
	wild_b.button_pressed = true
	eq(t.format, "wild", "Wild chosen")
	check(not wild_row.disabled, "the Wild deck can be played in Wild")
	t.chooser.pick(wild_row.deck)
	t.play()
	eq(started, [["Wild", "wild"]], "started in Wild")
	t.free()
	# the menu's training starts the engine's game in the chosen format
	var m: Node = load("res://ui/main.tscn").instantiate()
	root().add_child(m)
	m.show_training_setup()
	var ts := m.screen as TrainingSetup
	eq(ts.format, "wild", "it opens in the last format chosen")
	(ts.find_child("Format_standard", true, false) as Button).button_pressed = true
	var std_row: DeckTiles.DeckRow = ts.chooser.rows.filter(func(r): return r.deck.name == "Std")[0]
	ts.chooser.pick(std_row.deck)
	ts.play()
	var v := m.screen as MatchView
	check(v != null, "the game started")
	if v:
		var snap := Rules.request({"op": "snapshot", "game": v.controller.id})
		eq(snap.get("state", {}).get("format"), "standard", "a Standard game")
		eq(v.controller.setup_req.get("format"), "standard", "kept for its replay")
	m.free()
	_teardown()


## The training screen: the Standard/Wild switch on the screen (it ran off its right edge), a deck made Wild is
## greyed out for Standard, and a Wild deck chosen before switching to Standard is not played there.
func test_training_layout_and_the_format_switch() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	var made := _deck("Made Wild", basic)
	made.make_wild()
	DeckStore.save_all([_deck("Std", basic), made])
	Settings.data.training_format = "wild"
	var t := TrainingSetup.new()
	root().add_child(t)
	var row := t.find_child("Formats", true, false) as Control
	check(row.position.x + row.size.x <= 1280 - 16 and row.get_combined_minimum_size().x <= row.size.x, "the switch fits on the screen")
	check(row.position.y + row.size.y <= t.chooser.position.y, "above the decks")
	var started := []
	t.start.connect(func(deck, _bot): started.append(deck.name))
	var made_row: DeckTiles.DeckRow = t.chooser.rows.filter(func(r): return r.deck.name == "Made Wild")[0]
	check(not made_row.disabled, "Wild: every deck")
	t.chooser.pick(made_row.deck)
	eq(t.step, 2, "chosen")
	(t.find_child("Format_standard", true, false) as Button).button_pressed = true
	check(made_row.disabled, "a deck made Wild is greyed out for Standard, though its cards are Standard")
	t.play()
	eq([started, t.step, t.deck], [[], 1, null], "not played in Standard: back to choosing a deck")
	t.free()
	_teardown()


## A new deck is made in Standard or Wild (a template: in its own, marked); Make Wild asks first and opens the deck to
## every card; a Wild deck is Standard again only without Wild cards.
func test_new_decks_in_a_format_and_make_wild() -> void:
	_setup()
	var v := DeckListView.new()
	root().add_child(v)
	(v.find_child("NewDeck", true, false) as Button).pressed.emit()
	(v.find_child("HeroMAGE", true, false) as Button).pressed.emit()
	for t in v.find_child("Templates", true, false).get_children() if v.find_child("Templates", true, false) else []:
		check(t.find_child("Format_standard", false, false) != null or t.find_child("Format_wild", false, false) != null, "a template is marked: " + t.name)
	(v.find_child("FromScratchWild", true, false) as Button).pressed.emit()
	eq(v.editing.format, "wild", "a Wild deck")
	var vines := v.find_child("WildFrame", true, false) as Control
	check(vines != null and vines.visible, "its header in vines")
	v.close_deck()
	(v.find_child("NewDeck", true, false) as Button).pressed.emit()
	(v.find_child("HeroMAGE", true, false) as Button).pressed.emit()
	(v.find_child("FromScratch", true, false) as Button).pressed.emit()
	var d := v.editing
	eq([d.format, v.browser.format_filter, vines.visible], ["standard", "standard", false], "a Standard deck: Standard cards, no vines")
	v.browser.click_card("FP1_002")
	eq(d.cards.size(), 0, "a Naxxramas card is refused")
	(v.find_child("DeckFormat", true, false) as Button).pressed.emit()
	(v.find_child("ConfirmWild", true, false) as Button).pressed.emit()
	eq([d.format, v.browser.format_filter, vines.visible], ["wild", "wild", true], "made Wild")
	eq(v.find_child("DeckFormat", true, false).get_node("Icon").kind, "wild", "its button shows the Wild mark")
	eq(DeckStore.load_all()[1].format, "wild", "and saved")
	v.browser.click_card("FP1_002")
	eq(d.cards, ["FP1_002"] as Array[String], "now it takes it")
	(v.find_child("DeckFormat", true, false) as Button).pressed.emit()
	check(d.format == "wild" and v.message.text != "", "Standard again only without Wild cards")
	v.remove_card("FP1_002")
	(v.find_child("DeckFormat", true, false) as Button).pressed.emit()
	eq(d.format, "standard", "Standard again")
	v.free()
	_teardown()


func test_the_deck_builder_filters_by_format() -> void:
	_setup()
	var c := CollectionView.new()
	root().add_child(c)
	var std := c.find_child("Format_standard", true, false) as Button
	var wild := c.find_child("Format_wild", true, false) as Button
	check(std != null and wild != null, "a Standard/Wild filter")
	eq([c.format_filter, wild.button_pressed], ["wild", true], "browsing: every card")
	c.set_tab("NEUTRAL")
	check(c.filtered().has("FP1_002"), "Naxxramas cards in Wild")
	std.button_pressed = true
	check(not c.filtered().has("FP1_002") and c.filtered().has("VAN_CS2_189"), "Standard: no Naxxramas card")
	wild.button_pressed = true
	check(c.filtered().has("FP1_002"), "Wild again")
	c.set_deck(_deck("Std", []))
	eq([c.format_filter, std.button_pressed, wild.disabled], ["standard", true, true], "a Standard deck: Standard cards only")
	c.set_tab("NEUTRAL")
	check(not c.filtered().has("FP1_002") and c.filtered().has("VAN_CS2_189"), "no Naxxramas card")
	c.set_deck(_deck("Wild", ["FP1_002"]))
	eq([c.format_filter, wild.disabled], ["wild", false], "a Wild deck: every card")
	std.button_pressed = true
	check(not c.filtered().has("FP1_002"), "it may look at Standard cards alone")
	c.free()
	_teardown()


func test_a_game_with_one_format_has_no_switch() -> void:
	_setup()
	Packs.set_active(Packs.all().filter(func(p): return p.id() == "classic-2014")[0])
	eq(CardDb.formats(), [], "Classic: one format")
	var t := TrainingSetup.new()
	root().add_child(t)
	check(t.format == "" and t.find_child("Formats", true, false) == null, "no switch")
	t.free()
	var c := CollectionView.new()
	root().add_child(c)
	check(c.find_child("FormatFilter", true, false) == null, "no format filter")
	c.free()
	check(not _deck("x", ["FP1_002"]).wild_only(), "no Wild deck")
	_teardown()


func test_a_replay_of_a_standard_game_plays_again_in_standard() -> void:
	_setup()
	var m := Match.new()
	m.bot_delay = 0.0
	var why := m.setup({"decks": [{"hero": Decks.hero("MAGE"), "cards": Decks.basic("MAGE", "standard")},
		{"hero": Decks.hero("WARRIOR"), "cards": Decks.basic("WARRIOR", "standard")}], "seed": 5, "format": "standard"}, [true, true])
	eq(why, "", "a Standard game starts")
	m.start()
	var r := Replay.from_match(m, ["Alice", "Bob"], "training", 0)
	eq(r.data.get("game_format"), "standard", "the replay keeps the format (as the server's do: game_format)")
	eq(r.setup_req().get("format"), "standard", "and asks the engine for it")
	eq(r.hash_at(r.size()), m.state_hash, "the same game again")
	eq(Rules.request({"op": "snapshot", "game": r._game}).get("state", {}).get("format"), "standard", "a Standard game")
	var old := r.data.duplicate(true)
	old.erase("game_format")
	check(not Replay.from_data(old).setup_req().has("format"), "an older replay: no format asked (every card)")
	r.drop()
	m.free()
	_teardown()


func test_the_training_format_is_remembered() -> void:
	_setup()
	var t := TrainingSetup.new()
	root().add_child(t)
	eq(t.format, "standard", "Standard first")
	(t.find_child("Format_wild", true, false) as Button).button_pressed = true
	eq(Settings.data.get("training_format"), "wild", "Wild kept in Settings")
	t.free()
	Settings.save()
	Settings.load_settings()
	eq(Settings.data.get("training_format"), "wild", "after a restart too")
	t = TrainingSetup.new()
	root().add_child(t)
	eq(t.format, "wild", "Training opens in Wild")
	check((t.find_child("Format_wild", true, false) as Button).button_pressed, "its button pressed")
	t.free()
	Settings.data.training_format = "standard"
	t = TrainingSetup.new()
	root().add_child(t)
	eq(t.format, "standard", "and Standard again")
	t.free()
	Settings.data.training_format = "wild"
	Packs.set_active(Packs.all().filter(func(p): return p.id() == "classic-2014")[0])
	t = TrainingSetup.new()
	root().add_child(t)
	eq(t.format, "", "a game with one format: none")
	t.free()
	_teardown()


## Training: the bot plays its class's basic deck, a random ready deck (of its class or of any class) or a chosen one,
## of the templates the format allows (Standard never gives a Wild one); the choice is remembered; the opponent's
## class follows the deck; the menu's training starts with it.
func test_training_bot_deck_sources() -> void:
	var eras: Pack = Packs.all().filter(func(x): return x.id() == "hs-eras")[0]
	Packs.set_active(eras.version_view("22611"))  # (Kobolds & Catacombs: Standard and Wild templates)
	DeckStore.path = STORE
	Settings.data.erase("training_bot_deck")
	var t := TrainingSetup.new()
	root().add_child(t)
	t.set_format("standard")
	eq(t.bot_source, "basic", "the basic deck first")
	t.bot_class = "MAGE"
	eq(t.bot_deck().cards, Decks.basic("MAGE", "standard"), "basic: the class's basic deck")
	var std := Decks.templates().filter(func(x): return x.format == "standard")
	var wild := Decks.templates().filter(func(x): return x.format == "wild")
	check(not std.is_empty() and not wild.is_empty(), "the test game has Standard and Wild templates")
	var cards := func(l: Array) -> Array: return l.map(func(x): return x.deck.cards)
	var menu := t.find_child("BotDeck", true, false) as OptionButton
	check(menu != null, "a choice of the bot's deck")
	var keys := range(menu.item_count).map(func(i): return str(menu.get_item_metadata(i)))
	eq(keys.slice(0, 3), ["basic", "class", "any"], "basic, a random one of the class, a random one of any class")
	var want := std.map(func(x): return "t:" + x.key)
	var got := keys.slice(3)
	want.sort()
	got.sort()
	eq(got, want, "then the Standard templates (by class), no Wild one")
	menu.select(2)
	menu.item_selected.emit(2)
	eq(t.bot_source, "any", "any ready deck")
	for i in 30:
		check(cards.call(std).has(t.bot_deck().cards), "a Standard template")
	t.set_bot_source("class")
	var warrior: Array = std.filter(func(x): return x.deck.card_class() == "WARRIOR")
	t.bot_class = "WARRIOR"
	for i in 10:
		check(cards.call(warrior).has(t.bot_deck().cards), "a Warrior template")
	var pick: Dictionary = std.filter(func(x): return x.deck.card_class() == "PRIEST")[0]
	var at := keys.find("t:" + pick.key)
	menu.select(at)
	menu.item_selected.emit(at)
	eq([t.bot_deck().cards, t.bot_deck().hero, t.bot_class], [pick.deck.cards, pick.deck.hero, "PRIEST"], "the chosen template, its class")
	check((t.find_child("bot_PRIEST", true, false) as Button).button_pressed, "its hero chosen")
	eq(Settings.data.get("training_bot_deck"), "t:" + pick.key, "remembered")
	t.set_format("wild")
	t.set_bot_source("t:" + wild[0].key)
	eq(t.bot_deck().cards, wild[0].deck.cards, "Wild: a Wild template")
	t.set_format("standard")
	eq(t.bot_deck().cards, Decks.basic(t.bot_class, "standard"), "Standard: never the Wild one")
	t.free()
	# the menu's training: the bot plays the chosen deck
	Settings.data.training_bot_deck = "t:" + pick.key
	Settings.save()  # (main reads the settings file)
	DeckStore.save_all([_deck("Std", Decks.basic("MAGE", "standard"))])
	var m: Node = load("res://ui/main.tscn").instantiate()
	root().add_child(m)
	m.show_training_setup()
	var ts := m.screen as TrainingSetup
	eq(ts.bot_source, "t:" + pick.key, "a new training screen keeps it")
	ts.chooser.pick(ts.chooser.decks[0])
	ts.play()
	var v := m.screen as MatchView
	check(v != null, "the game started")
	if v:
		var bot: Dictionary = v.controller.setup_req.decks[1]
		eq([bot.hero, bot.cards], [pick.deck.hero, Array(pick.deck.cards)], "the bot plays the chosen deck")
	m.free()
	Settings.data.erase("training_bot_deck")
	Settings.data.get("pack_versions", {}).erase(eras.id())
	_teardown()


## 0.78.1: the server lobby's deck boxes show the format as the deck choice does: a Wild deck in vines, greyed out
## (with why) while Standard is chosen, playable in Wild.
func test_the_lobby_marks_wild_decks() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	DeckStore.save_all([_deck("Std", basic), _deck("Wild", basic.slice(0, 29) + ["FP1_002"])])
	var v := ServerView.new()
	var l := FakeLink.new()
	l.url = "ws://localhost:7499"
	ServerLink.remember_for(l.url, {"format": "standard"})
	v.link = l
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	root().add_child(v)
	var wild := _box(v, "Wild")
	var std := _box(v, "Std")
	check(wild != null and wild.find_child("WildFrame", false, false) != null, "the Wild deck in vines")
	check(std != null and std.find_child("WildFrame", false, false) == null, "the Standard deck without")
	check(wild.disabled and wild.tooltip_text.contains(tr("A Wild deck: it can't be played in Standard")), "Standard: the Wild deck greyed out, with why")
	check(not std.disabled, "the Standard deck can be played")
	(v.find_child("Format_wild", true, false) as Button).pressed.emit()
	wild = _box(v, "Wild")
	check(not wild.disabled and wild.find_child("WildFrame", false, false) != null, "Wild: it can be played, still in vines")
	v.free()
	l.free()
	ServerLink.remember_for("ws://localhost:7499", {"format": null})
	_teardown()


const ME := {"user": "anna", "tag": null, "arena": null, "rank": {}}


## 0.78.1: the game modes are icon tabs everywhere (the lobby, Training, a tournament's form, the Scoreboard): no
## words (the same size in every language), a translated tooltip, the chosen one in the gold outline.
func test_mode_tabs_are_icons() -> void:
	_setup()
	ServerLink.remember_for("ws://localhost:7499", {"format": "standard", "mode": "casual", "tab": "Play"})
	for lang in ["en", "ru"]:
		TranslationServer.set_locale(lang)
		var l := FakeLink.new()
		l.url = "ws://localhost:7499"
		l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
		var s := ServerView.new()
		s.link = l
		root().add_child(s)
		_tabs(s, {"TabPlay": "Play", "TabArena": "Arena", "Mode_casual": "Casual", "Mode_ranked": "Ranked",
			"Format_standard": "Standard", "Format_wild": "Wild"}, ["TabPlay", "Mode_casual", "Format_standard"], lang)
		s.free()
		var t := TrainingSetup.new()
		Settings.data.training_format = "wild"
		root().add_child(t)
		_tabs(t, {"Format_standard": "Standard", "Format_wild": "Wild"}, ["Format_wild"], lang)
		(t.find_child("Format_standard", true, false) as Button).button_pressed = true
		_tabs(t, {"Format_standard": "Standard", "Format_wild": "Wild"}, ["Format_standard"], lang + " (switched)")
		t.free()
		var lv := LadderView.new()
		lv.link = l
		root().add_child(lv)
		_tabs(lv, {"Tab_ranked": "Ranked", "Tab_arena": "Arena", "Format_standard": "Standard", "Format_wild": "Wild"},
			["Tab_ranked", "Format_standard"], lang)
		lv.free()
		TournamentsView.cache = {}
		var tv := TournamentsView.new()
		tv.link = l
		root().add_child(tv)
		(tv.find_child("Tab_create", true, false) as Button).pressed.emit()
		(tv.find_child("mode_wild", true, false) as Button).pressed.emit()
		_tabs(tv, {"mode_standard": "Standard", "mode_wild": "Wild", "mode_arena": "Arena"}, ["mode_wild"], lang)
		tv.free()
		l.free()
	TranslationServer.set_locale("en")
	ServerLink.remember_for("ws://localhost:7499", {"format": null, "mode": null, "tab": null})
	_teardown()


static var _sizes := {}


## Each tab: an icon without words, its tooltip translated, the same size in every language; `on` ones outlined.
func _tabs(screen: Node, tips: Dictionary, on: Array, lang: String) -> void:
	for n in tips:
		var b := screen.find_child(n, true, false) as Button
		check(b != null, "%s %s: shown" % [lang, n])
		if b == null:
			continue
		check(b.text == "" and b.icon == null and b.find_child("Icon", false, false) is IconView, "%s %s: an icon, no words" % [lang, n])
		eq(b.tooltip_text, str(TranslationServer.translate(tips[n])), "%s %s: its tooltip" % [lang, n])
		eq(b.has_theme_stylebox_override("normal"), on.has(n), "%s %s: outlined when chosen" % [lang, n])
		eq(b.button_pressed, on.has(n), "%s %s: pressed when chosen" % [lang, n])
		var key: String = screen.get_script().resource_path + n
		if _sizes.has(key):
			eq(b.get_combined_minimum_size(), _sizes[key], "%s %s: the same size as in English" % [lang, n])
		_sizes[key] = b.get_combined_minimum_size()


func _box(v: ServerView, deck_name: String) -> ServerView.DeckBox:
	for b in v.find_child("Decks", true, false).get_children():
		if b is ServerView.DeckBox and b.deck.name == deck_name:
			return b
	return null


## 0.78.1: a tournament's deck picker and its decks show the format too: a Wild deck in vines, greyed out for a
## Standard tournament (shown, not hidden), playable in a Wild one.
func test_tournament_decks_mark_wild_decks() -> void:
	_setup()
	var basic := Decks.basic("MAGE", "standard")
	DeckStore.save_all([_deck("Std", basic), _deck("Wild", basic.slice(0, 29) + ["FP1_002"])])
	for mode in ["standard", "wild"]:
		TournamentsView.cache = {}
		var v := TournamentsView.new()
		var l := FakeLink.new()
		l.url = "ws://localhost:7499"
		l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
		v.link = l
		v.page_id = 7
		v.page_ms = 0
		root().add_child(v)
		var wild_deck := {"name": "Wild", "hero": Decks.hero("MAGE"), "cards": basic.slice(0, 29) + ["FP1_002"]}
		var t := {"id": 7.0, "name": "Cup", "creator": "bob", "pack": Packs.active().rules_hash(), "pack_name": "Formats",
			"format": "elimination", "series": "conquest", "best_of": 1.0, "bans": 0.0, "mode": mode,
			"start_at": float(TournamentsView.now_ms() + 3600000), "status": "open", "max_players": 8.0, "min_players": 2.0,
			"deck_reveal": false, "spectators": true, "options": {}, "matches": [],
			"entrants": [{"name": "anna", "seed": 0.0, "team": -1.0, "eliminated": false, "place": null, "points": 0.0,
				"wins": 0.0, "losses": 0.0, "decks": [wild_deck]}],
			"can": {"join": false, "leave": true, "decks": true, "edit": false, "cancel": false, "reschedule": false, "spectate": false}}
		l.dispatch({"t": "tournament", "tournament": t})
		var mine := v.find_children("*", "Button", true, false).filter(func(b): return b.get("title") == "Wild")
		check(not mine.is_empty() and mine[0].find_child("WildFrame", false, false) != null, mode + ": the deck brought in vines")
		v.pick_decks(true)
		var chips := v.find_child("DeckPicker", true, false).find_child("Decks", true, false).get_children()
		var w := chips.filter(func(c): return c.get("title") == "Wild")
		var s := chips.filter(func(c): return c.get("title") == "Std")
		check(w.size() == 1 and w[0].find_child("WildFrame", false, false) != null, mode + ": the Wild deck shown, in vines")
		check(s.size() == 1 and s[0].find_child("WildFrame", false, false) == null and not s[0].disabled, mode + ": the Standard deck playable")
		if w.size() == 1 and mode == "standard":
			check(w[0].disabled and w[0].tooltip_text.contains(tr("A Wild deck: it can't be played in Standard")), "greyed out in Standard, with why")
			eq(v.decks_for(v.page).map(func(d): return d.name), ["Std"], "and not taken")
		elif w.size() == 1:
			check(not w[0].disabled, "playable in Wild")
		v.free()
		l.free()
	_teardown()


## 0.78.1: a tournament match's deck tiles (ban, pick) show the format the server sends: a Wild deck in vines with
## its mark; a game with one format marks none. The decks sent to join carry their format (a deck made Wild).
func test_tournament_match_tiles_mark_wild_decks() -> void:
	_setup()
	var p := TournamentPanel.new()
	root().add_child(p)
	var l := FakeLink.new()
	l.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	var m := {"t": "t_match", "tournament": 7.0, "name": "Cup", "match": 31.0, "opponent": "bob", "score": [0.0, 0.0],
		"phase": "ban", "deadline": float(TournamentsView.now_ms() + 60000),
		"mine": [{"hero": "HERO_08", "name": "Fire", "state": "ok", "format": "wild"}, {"hero": "HERO_01", "name": "Axe", "state": "ok", "format": "standard"}],
		"theirs": [{"hero": "HERO_02", "state": "ok", "format": "wild"}, {"hero": "HERO_03", "state": "ok"}]}
	p.show_match(m, l)
	var t0 := p.find_child("Theirs0", true, false) as TournamentsView.DeckChip
	var t1 := p.find_child("Theirs1", true, false) as TournamentsView.DeckChip
	check(t0 != null and t0.format == "wild" and t0.find_child("WildFrame", false, false) != null, "ban: their Wild deck in vines")
	check(t1 != null and t1.format == "" and t1.find_child("WildFrame", false, false) == null, "ban: a deck of unknown format unmarked")
	m.phase = "pick"
	p.show_match(m, l)
	var m0 := p.find_child("Mine0", true, false) as TournamentsView.DeckChip
	var m1 := p.find_child("Mine1", true, false) as TournamentsView.DeckChip
	check(m0 != null and m0.format == "wild" and m0.find_child("WildFrame", false, false) != null, "pick: my Wild deck in vines")
	check(m1 != null and m1.format == "standard" and m1.find_child("WildFrame", false, false) == null, "pick: my Standard deck with its mark, no vines")
	Packs.set_active(Packs.all().filter(func(x): return x.id() == "classic-2014")[0])
	p.show_match(m, l)
	var c0 := p.find_child("Mine0", true, false) as TournamentsView.DeckChip
	check(c0 != null and c0.format == "", "a game with one format: no mark")
	p.free()
	l.free()
	Packs.set_active(_pack)
	var made := _deck("Made", Decks.basic("MAGE", "standard"))
	made.make_wild()
	TournamentsView.cache = {}
	var v := TournamentsView.new()
	var vl := FakeLink.new()
	vl.dispatch({"t": "auth", "ok": true, "token": "x", "me": ME})
	v.link = vl
	v.page_id = 7
	root().add_child(v)
	v.chosen = [made]
	v.send_decks(false)
	eq(vl.of("t_join")[0].decks[0].get("format"), "wild", "a deck made Wild says so")
	v.free()
	vl.free()
	_teardown()
