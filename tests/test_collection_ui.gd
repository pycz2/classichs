extends TestCase

const TEST_STORE := "user://test_ui_decks.json"


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _store_reset() -> void:
	DeckStore.path = TEST_STORE
	if FileAccess.file_exists(TEST_STORE):
		DirAccess.remove_absolute(TEST_STORE)
	DeckStore.save_all([])  # an empty list (a missing file means the first run with starter decks)


func _store_restore() -> void:
	if FileAccess.file_exists(TEST_STORE):
		DirAccess.remove_absolute(TEST_STORE)
	DeckStore.path = DeckStore.DEFAULT_PATH


func test_browse_pages_tabs_cost_and_search() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	eq(c.shown_cards().size(), 8, "8 per page")
	var first := c.shown_cards()
	c.turn_page(1)
	check(c.shown_cards() != first, "next page")
	c.set_tab("MAGE")
	check(c.shown_cards().all(func(id): return CardDb.card(id).cardClass == "MAGE"), "mage tab")
	c.cost_filter = 7
	c.turn_page(0)
	check(c.shown_cards().all(func(id): return CardDb.card(id).cost >= 7), "7+ filter")
	c.cost_filter = -1
	c.set_tab("NEUTRAL")
	c.query = "yeti"
	c.turn_page(0)
	eq(c.shown_cards(), ["VAN_CS2_182"], "search")
	c.free()


## The search finds cards by tribe and keyword too, by their names in the interface's language and in English, in any
## case, without accents, by a part of a word.
func test_search_by_tribe_and_keyword() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	c.set_tab("NEUTRAL")
	var old := TranslationServer.get_locale()
	var finds := func(q: String, id: String) -> bool:
		c.query = q
		return c.filtered().has(id)
	for lang in ["en", "ru"]:
		TranslationServer.set_locale(lang)
		for q in ["murloc", "MURL", "múrloc"] + (["Мурлок", "мурл"] if lang == "ru" else []):
			check(finds.call(q, "VAN_CS2_168"), "%s: \"%s\" finds Murloc Raider" % [lang, q])
		for q in ["taunt", "Tau"] + (["Провокация", "провок"] if lang == "ru" else []):
			check(finds.call(q, "VAN_CS2_179"), "%s: \"%s\" finds a Taunt minion" % [lang, q])
		check(finds.call("deathr", "VAN_EX1_556"), lang + ": a Deathrattle minion by a part of the word")
		check(not finds.call("taunt", "VAN_CS2_182"), lang + ": not a minion without Taunt")
		check(finds.call("yeti", "VAN_CS2_182"), lang + ": still by the name")
	TranslationServer.set_locale("en")
	check(not finds.call("Мурлок", "VAN_CS2_168"), "en: not by another language's name")
	TranslationServer.set_locale(old)
	c.free()


## A deck row with preview: the card big beside it (and its tips) while hovered or held (a long press), gone after.
func test_a_deck_row_previews_its_card() -> void:
	var t := DeckTiles.DeckTile.new("VAN_EX1_556", 1)
	t.preview = true
	t.position = Vector2(960, 200)
	t.size = Vector2(280, 34)
	root().add_child(t)
	t.notification(Control.NOTIFICATION_MOUSE_ENTER)
	var big := t._big  # (its own: another test's may still be going)
	check(big != null and big.get_parent() == t.get_viewport(), "hovered: the card big, over everything")
	if big:
		var cv: CardView = big.find_children("*", "CardView", true, false)[0]
		eq(cv.card_id, "VAN_EX1_556", "that card")
		check(cv.get_global_rect().end.x <= t.get_global_rect().position.x, "left of a row at the right")
		check(big.find_children("*", "KeywordTips", true, false).size() > 0, "with its tips (Deathrattle)")
	t.notification(Control.NOTIFICATION_MOUSE_EXIT)
	check(big == null or big.is_queued_for_deletion(), "gone when the mouse leaves")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	t._gui_input(press)
	t.long_press()
	big = t._big
	check(big != null and is_instance_valid(big), "a long press shows it too")
	t.free()
	check(not is_instance_valid(big) or big.is_queued_for_deletion(), "and it goes with the row")


func test_builder_add_limits_and_remove() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	var d := v.new_deck("HERO_08")
	var c := v.browser
	eq(c.tabs(), ["MAGE", "NEUTRAL"], "only the deck class and neutral")
	check(not (c.find_child("TabDRUID", true, false) as Button).visible, "other class tabs hidden")
	c.click_card("VAN_CS2_029")
	c.click_card("VAN_CS2_029")
	c.click_card("VAN_CS2_029")
	eq(d.count("VAN_CS2_029"), 2, "two copies")
	check(c._hint.text != "", "hint for the third copy")
	v.remove_card("VAN_CS2_029")
	eq(d.count("VAN_CS2_029"), 1, "removed one")
	v.close_deck()
	eq(c.tabs().size(), 10, "every class tab again when browsing")
	check((c.find_child("TabDRUID", true, false) as Button).visible, "class tabs back")
	v.free()
	_store_restore()


## The deck being built shows its mana curve above its list, as the Arena draft does.
func test_builder_shows_the_mana_curve() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v.new_deck("HERO_08")
	var curve := v.find_child("Curve", true, false) as ManaCurve
	check(curve != null and curve.is_visible_in_tree(), "a curve in the editor")
	eq(curve.counts, [0, 0, 0, 0, 0, 0, 0, 0], "an empty deck")
	v.browser.click_card("VAN_CS2_029")  # Fireball, 4
	v.browser.click_card("VAN_CS2_029")
	v.browser.click_card("VAN_CS2_024")  # Frostbolt, 2
	eq(curve.counts, [0, 0, 1, 0, 2, 0, 0, 0], "costs 2 and 4")
	v.remove_card("VAN_CS2_029")
	eq(curve.counts[4], 1, "and back")
	v.free()
	_store_restore()


func test_deck_list_new_import_export_delete_persist() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	var d := v.new_deck("HERO_08")
	eq(v.decks.size(), 1, "new deck")
	eq(v.editing, d, "editor opened")
	for id in Decks.basic("MAGE"):
		d.add(id)
	v.close_deck()
	var code := v.export_code(0)
	eq(code, DeckCode.text(d), "export: the code with the deck list")
	eq(v.import_code(code), "", "import ok")
	eq(v.decks.size(), 2, "imported")
	check(v.import_code("garbage") != "", "bad code rejected")
	eq(v.decks.size(), 2, "nothing added for garbage")
	v.delete_deck(0)
	eq(v.decks.size(), 1, "deleted")
	v.free()
	eq(DeckStore.load_all().size(), 1, "saved to the store")
	_store_restore()


func test_export_incomplete_deck_refused() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v.new_deck("HERO_01")
	v.close_deck()
	eq(v.export_code(0), "", "no code for 0/30")
	check(v.message.text != "", "reason shown")
	v.free()
	_store_restore()


func test_training_with_saved_deck_and_incomplete_deck() -> void:
	_store_reset()
	var full := Deck.new()
	full.hero = "HERO_09"
	full.name = "Priest"
	for id in Decks.basic("PRIEST"):
		full.add(id)
	var half := Deck.new()
	half.hero = "HERO_01"
	half.name = "Half"
	half.add("VAN_CS2_108")
	DeckStore.save_all([full, half])
	var t := TrainingSetup.new()
	root().add_child(t)
	var started := []
	t.start.connect(func(deck, bot): started.append(deck))
	var half_row: DeckTiles.DeckRow = t.chooser.rows[1]  # the incomplete one (saved decks come first)
	check(half_row.disabled, "incomplete deck greyed out")
	check(half_row.tooltip_text != "", "reason shown")
	t.chooser.pick(half_row.deck)
	t.play()
	eq(t.step, 1, "incomplete deck refused")
	eq(started.size(), 0, "nothing started")
	t.chooser.rows[0].pressed.emit()
	t.play()
	eq(started.size(), 1, "saved deck starts")
	eq(started[0].name, "Priest", "the saved deck")
	t.free()
	_store_restore()



func test_import_error_visible_in_popup() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v._show_import()
	(v.find_child("CodeInput", true, false) as TextEdit).text = "garbage"
	(v.find_child("DoImport", true, false) as Button).pressed.emit()
	var err := v.find_child("PopupError", true, false) as Label
	check(err != null and err.text != "", "error shown inside the popup")
	check(v.find_child("Popup", true, false).find_children("*", "PanelContainer", true, false).size() == 1, "a popup window: on a panel")
	(v.find_child("Cancel", true, false) as Button).pressed.emit()
	eq(v.message.text, "", "the error went with its window")
	v.free()
	_store_restore()


func test_deck_opens_at_its_first_card_and_the_code_wraps() -> void:
	var v := _two_decks()
	v.edit_deck(0)
	var scroll := v.find_child("TilesScroll", true, false) as ScrollContainer
	scroll.scroll_vertical = 300
	v.close_deck()
	v.edit_deck(1)
	eq(scroll.scroll_vertical, 0, "the next deck from its first card")
	v.close_deck()
	v.show_export(0)
	var out := v.find_child("CodeOutput", true, false) as TextEdit
	check(out.wrap_mode == TextEdit.LINE_WRAPPING_BOUNDARY and not out.editable, "the code wraps in a read-only field")
	v.free()
	_store_restore()


func test_damaged_store_message_shown() -> void:
	_store_reset()
	var f := FileAccess.open(TEST_STORE, FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	var v := DeckListView.new()
	root().add_child(v)
	check(v.message.text != "", "player is told about the damaged file")
	v.free()
	DirAccess.remove_absolute("user://test_ui_decks.bad.json")
	DeckStore.last_load_error = ""
	_store_restore()


func test_builder_saves_every_change() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v.new_deck("HERO_08")
	v.browser.click_card("VAN_CS2_029")
	eq(DeckStore.load_all()[0].cards, ["VAN_CS2_029"] as Array[String], "saved without pressing Done")
	v.free()
	_store_restore()


func test_empty_name_falls_back_on_done() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	var d := v.new_deck("HERO_08")
	d.name = "   "
	v.close_deck()
	check(d.name.strip_edges() != "", "default name restored")
	v.free()
	_store_restore()


## The rarity dropdown: any number of rarities ticked (with their icons), "All" clears them.
func test_rarity_filter() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	c.set_tab("NEUTRAL")
	var drop := c.find_child("RarityFilter", true, false) as MenuButton
	var menu := drop.get_popup()
	eq(range(menu.item_count).map(func(i): return menu.get_item_text(i)), ["All", "", "Basic", "Common", "Rare", "Epic", "Legendary"], "Classic's rarities")
	check(menu.get_item_icon(menu.get_item_index(5)) != null, "each with its icon")
	menu.id_pressed.emit(5)  # Legendary
	var cards := c.filtered()
	check(not cards.is_empty() and cards.all(func(id): return CardDb.card(id).get("rarity") == "LEGENDARY"), "only legendaries")
	check(menu.is_item_checked(menu.get_item_index(5)), "ticked")
	eq(drop.text, "Legendary", "the dropdown says what is ticked")
	menu.id_pressed.emit(4)  # and Epic
	check(c.filtered().size() > cards.size() and c.filtered().all(func(id): return CardDb.card(id).get("rarity") in ["EPIC", "LEGENDARY"]), "epic and legendary")
	eq(drop.text, "Epic, Legendary", "both")
	menu.id_pressed.emit(5)
	eq(c.rarity_filter, ["EPIC"], "a second tick takes it off")
	menu.id_pressed.emit(0)
	eq([c.rarity_filter, drop.text], [[], "Rarity"], "All clears them")
	c.free()


func test_deck_rows_tiles_and_fill_bar() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v.new_deck("HERO_08")
	var c := v.browser
	c.click_card("VAN_CS2_029")
	c.click_card("VAN_CS2_029")
	var tile := v.find_child("Entry_VAN_CS2_029", true, false)
	check(tile is DeckTiles.DeckTile and tile.copies == 2, "a tile with two copies")
	eq(v._bar.ratio, 2.0 / 30.0, "the bar shows 2 of 30")
	eq(v._count.text, "2 / 30", "the count")
	(v.find_child("Done", true, false) as Button).pressed.emit()
	eq(v.editing, null, "Done goes back to the list")
	var row := v.find_child("Deck0", true, false)
	check(row is DeckTiles.DeckRow, "the deck shows as a row with its hero")
	(row as Button).pressed.emit()
	eq(v.editing, v.decks[0], "a click on a row opens the deck")
	v.free()
	_store_restore()


func _two_decks() -> DeckListView:
	_store_reset()
	var full := Deck.new()
	full.hero = "HERO_08"
	full.name = "Mage"
	for id in Decks.basic("MAGE"):
		full.add(id)
	var half := Deck.new()
	half.hero = "HERO_01"
	half.name = "Half"
	half.add("VAN_CS2_108")
	DeckStore.save_all([full, half])
	var v := DeckListView.new()
	root().add_child(v)
	return v


func test_one_screen_shows_cards_and_decks() -> void:
	var v := _two_decks()
	eq(v.browser.shown_cards().size(), 8, "the cards on the left")
	eq(v.list.get_child_count(), 2, "the decks on the right")
	check(v._list_box.visible and not v._edit_box.visible, "the list, not an open deck")
	check(v.find_child("NewDeck", true, false) != null and v.find_child("ImportCode", true, false) != null, "new and import buttons")
	var backs := []
	v.back.connect(func(): backs.append(1))
	(v.find_child("Back", true, false) as Button).pressed.emit()
	eq(backs.size(), 1, "one Back to the menu")
	v.browser.click_card("VAN_CS2_029")
	eq(v.decks[0].cards.size(), 30, "browsing adds nothing")
	v.free()
	_store_restore()


## Hero pictures in the list of decks never vanish: paging far through the Collection loads more pictures than the
## cache keeps (Art.TEXTURES_KEPT), and a row keeps the pictures it drew, so they are not freed under its drawing.
func test_deck_rows_keep_their_hero_pictures_while_paging() -> void:
	var v := _two_decks()
	await root().get_tree().process_frame
	await root().get_tree().process_frame
	var drawn: WeakRef = weakref(Art.texture("HERO_08"))
	check(drawn.get_ref() != null, "the Mage deck's hero has a picture")
	var ids := CardDb.collectible()
	check(ids.size() > Art.TEXTURES_KEPT, "more cards than the cache keeps")
	for i in 2:
		for id in ids:  # (as paging through every card does)
			Art.texture(id)
	check(drawn.get_ref() != null, "the row still has the picture it drew")
	v.free()
	_store_restore()


func test_open_deck_in_right_panel_add_remove_saves() -> void:
	var v := _two_decks()
	(v.find_child("Deck1", true, false) as Button).pressed.emit()
	var d := v.decks[1]
	eq(v.editing, d, "the deck is open")
	check(v._edit_box.visible and not v._list_box.visible, "the right panel shows the deck")
	eq((v.find_child("DeckName", true, false) as LineEdit).text, "Half", "its name")
	eq(v.browser.tab, "WARRIOR", "the cards of its class")
	check(v.browser.shown_cards().all(func(id): return CardDb.card(id).cardClass == "WARRIOR"), "only its class")
	var id: String = v.browser.shown_cards()[0]
	(v.browser._grid.get_child(0) as CardView).clicked.emit(v.browser._grid.get_child(0))
	eq(d.count(id), 1 + int(id == "VAN_CS2_108"), "a click on a card adds it")
	eq(v._count.text, "%d / 30" % d.cards.size(), "the count follows")
	eq(DeckStore.load_all()[1].cards.size(), d.cards.size(), "saved at once")
	(v.find_child("Entry_VAN_CS2_108", true, false) as Button).pressed.emit()
	eq(d.count("VAN_CS2_108"), int(id == "VAN_CS2_108"), "a click on a line removes one copy")
	eq(DeckStore.load_all()[1].cards.size(), d.cards.size(), "the removal is saved")
	var name_edit := v.find_child("DeckName", true, false) as LineEdit
	name_edit.text = "Renamed"
	name_edit.text_changed.emit("Renamed")
	eq(DeckStore.load_all()[1].name, "Renamed", "the new name is saved")
	v.free()
	_store_restore()


func test_inline_delete_copy_export() -> void:
	var v := _two_decks()
	(v.find_child("Deck0", true, false).find_child("Copy", true, false) as Button).pressed.emit()
	eq(v.decks.size(), 3, "duplicated")
	eq(v.decks[2].cards, v.decks[0].cards, "the same cards")
	eq(DeckStore.load_all().size(), 3, "the copy is saved")
	(v.find_child("Deck0", true, false).find_child("Export", true, false) as Button).pressed.emit()
	var out := v.find_child("CodeOutput", true, false) as TextEdit
	check(out != null and out.text == DeckCode.text(v.decks[0]), "the code in a popup")
	v._close()
	(v.find_child("Deck1", true, false).find_child("Export", true, false) as Button).pressed.emit()
	check(v.find_child("CodeOutput", true, false) == null, "no code for an unfinished deck")
	check(v.message.text != "", "the reason is shown")
	(v.find_child("Deck1", true, false).find_child("Delete", true, false) as Button).pressed.emit()
	eq(v.decks.size(), 3, "asks first")
	(v.find_child("ConfirmDelete", true, false) as Button).pressed.emit()
	eq(v.decks.size(), 2, "deleted after the confirm")
	eq(v.decks[1].name, "Mage (copy)", "the right one")
	eq(DeckStore.load_all().size(), 2, "the deletion is saved")
	v.free()
	_store_restore()


## A phone: the decks drop their small buttons; a tap opens big ones under the deck (Edit, Copy, Export Code, Delete,
## which still asks first), a second tap or a tap on another deck folds them. A big screen keeps the small buttons.
func test_phone_deck_list_big_buttons_under_a_tapped_deck() -> void:
	TouchInput.phone = true
	var v := _two_decks()
	var row := func(i: int) -> Button: return v.find_child("Deck%d" % i, true, false)
	check(row.call(0).find_child("Actions", true, false) == null, "no small buttons")
	row.call(0).pressed.emit()
	eq(v.editing, null, "a tap does not open the deck")
	var big := v.find_child("Expanded0", true, false)
	check(big != null, "big buttons under the deck")
	for n in ["Edit", "Copy", "Export", "Delete"]:
		var b := big.find_child(n, true, false) as Button if big else null
		check(b != null and b.custom_minimum_size.y >= 44 and b.text != "", n + ": big, with a label")
	row.call(1).pressed.emit()
	check(v.find_child("Expanded0", true, false) == null and v.find_child("Expanded1", true, false) != null, "another deck: it moves there")
	row.call(1).pressed.emit()
	check(v.find_child("Expanded1", true, false) == null, "a second tap folds")
	row.call(0).pressed.emit()
	(v.find_child("Expanded0", true, false).find_child("Copy", true, false) as Button).pressed.emit()
	eq(v.decks.size(), 3, "Copy")
	(v.find_child("Expanded0", true, false).find_child("Export", true, false) as Button).pressed.emit()
	var out := v.find_child("CodeOutput", true, false) as TextEdit
	check(out != null and out.text == DeckCode.text(v.decks[0]), "Export Code: the code in a popup")
	v._close()
	(v.find_child("Expanded0", true, false).find_child("Delete", true, false) as Button).pressed.emit()
	eq(v.decks.size(), 3, "Delete asks first")
	(v.find_child("Cancel", true, false) as Button).pressed.emit()
	(v.find_child("Expanded0", true, false).find_child("Edit", true, false) as Button).pressed.emit()
	eq(v.editing, v.decks[0], "Edit opens the deck")
	v.free()
	TouchInput.phone = false
	v = _two_decks()
	check(v.find_child("Deck0", true, false).find_child("Actions", true, false) != null, "a big screen: the small buttons")
	(v.find_child("Deck0", true, false) as Button).pressed.emit()
	eq(v.editing, v.decks[0], "and a click opens the deck")
	v.free()
	_store_restore()


func test_filters_combine() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	(c.find_child("TabNEUTRAL", true, false) as Button).pressed.emit()
	(c.find_child("Cost4", true, false) as Button).pressed.emit()
	c.toggle("rarity", "RARE")
	c.toggle("type", "MINION")
	var cards := c.filtered()
	check(not cards.is_empty(), "some neutral rare 4-cost minions")
	for id in cards:
		var card := CardDb.card(id)
		check(card.cardClass == "NEUTRAL" and card.cost == 4 and card.rarity == "RARE" and card.type == "MINION", id)
	eq(c.shown_cards(), cards.slice(0, 8), "the grid shows them")
	var search := c.find_child("Search", true, false) as LineEdit
	var first := CardText.name(cards[0])
	search.text_changed.emit(first)
	check(c.filtered().has(cards[0]) and c.filtered().size() <= cards.size(), "search narrows the rest")
	search.text_changed.emit("zzzz")
	eq(c.shown_cards(), [], "nothing matches")
	check(c._empty.visible, "and it says so")
	search.text_changed.emit("")
	c.toggle("type", "MINION")
	eq(c.type_filter, [], "a second tick takes the type off")
	var types := (c.find_child("TypeFilter", true, false) as MenuButton).get_popup()
	types.id_pressed.emit(3)  # Weapons
	c.set_tab("WARRIOR")  # (no neutral weapon in Classic)
	(c.find_child("Cost-1", true, false) as Button).pressed.emit()
	c.toggle("rarity", "RARE")
	check(not c.filtered().is_empty() and c.filtered().all(func(id): return CardDb.card(id).type == "WEAPON"), "weapons only")
	check(types.is_item_checked(types.get_item_index(3)) and not types.is_item_checked(types.get_item_index(1)), "the ticked type is ticked, the others not")
	types.id_pressed.emit(2)  # and Spells
	check(c.filtered().any(func(id): return CardDb.card(id).type == "SPELL") and c.filtered().all(func(id): return CardDb.card(id).type in ["WEAPON", "SPELL"]), "weapons and spells")
	c.free()


## The pages run on from class to class, then to the neutral cards; the arrows are at the sides of the cards.
func test_pager_moves_pages() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	var prev := c.find_child("Prev", true, false) as Button
	var next := c.find_child("Next", true, false) as Button
	var grid := c.find_child("Grid", true, false) as Control
	var card_w := CardView.SIZE.x * CollectionView.CARD_SCALE * 4 + 72
	check(prev.position.x + prev.size.x <= grid.position.x and next.position.x >= grid.position.x + card_w, "left and right of the cards")
	check(prev.position.y > grid.position.y and prev.position.y + prev.size.y < grid.position.y + CollectionView.GRID_H, "beside them, not under")
	eq(c.tab, "DRUID", "the first class")
	check(prev.disabled and not next.disabled, "at the very first page")
	c.set_tab("NEUTRAL")
	var n := c.page_count()
	check(n > 2, "several pages")
	check(not prev.disabled, "before the neutral cards come the last class's")
	var first := c.shown_cards()
	next.pressed.emit()
	eq(c.page, 1, "next page")
	check(c.shown_cards() != first, "other cards")
	eq((c.find_child("Page", true, false) as Label).text, "2 / %d" % n, "the page indicator")
	prev.pressed.emit()
	eq(c.shown_cards(), first, "back")
	prev.pressed.emit()
	eq([c.tab, c.page], ["WARRIOR", c.page_count() - 1], "past the first neutral page: the last class's last page")
	next.pressed.emit()
	eq([c.tab, c.page], ["NEUTRAL", 0], "and on to the neutral ones")
	c.turn_page(99)
	eq(c.page, n - 1, "stops at the last page")
	check(next.disabled, "next is off at the very end")
	(c.find_child("Cost7", true, false) as Button).pressed.emit()
	eq(c.page, 0, "a filter goes back to the first page")
	(c.find_child("Cost-1", true, false) as Button).pressed.emit()
	c.set_tab("DRUID")
	c.turn_page(c.page_count() - 1)
	c.turn_page(1)
	eq([c.tab, c.page], ["HUNTER", 0], "Druid's last page, then Hunter's first")
	c.free()


## Building a deck, the pages go from its class's cards on to the neutral ones and back.
func test_deck_pages_run_on_to_the_neutral_cards() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	v.new_deck("HERO_08")
	var c := v.browser
	eq(c.tab, "MAGE", "its class")
	c.turn_page(c.page_count() - 1)
	c.turn_page(1)
	eq([c.tab, c.page], ["NEUTRAL", 0], "then the neutral cards")
	c.turn_page(-1)
	eq([c.tab, c.page], ["MAGE", c.page_count() - 1], "and back")
	check(not (c.find_child("Prev", true, false) as Button).disabled, "more before")
	c.turn_page(-99)
	check((c.find_child("Prev", true, false) as Button).disabled, "none before its class's first page")
	v.free()
	_store_restore()


## A new deck: a class, then from scratch or a copy of one of the pack's templates (its name,
## mana curve and description shown).
func test_new_deck_from_scratch_or_a_template() -> void:
	_store_reset()
	var v := DeckListView.new()
	root().add_child(v)
	(v.find_child("NewDeck", true, false) as Button).pressed.emit()
	(v.find_child("HeroMAGE", true, false) as Button).pressed.emit()
	var t := v.find_child("Template_08_freeze_mage", true, false) as Button
	check(t != null and v.find_child("FromScratch", true, false) != null, "from scratch or a template")
	eq(v.find_child("Templates", true, false).get_child_count(), 1, "the class's templates only")
	check(t.find_children("*", "ManaCurve", true, false).size() == 1, "its mana curve")
	var labels: Array = t.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(labels.has("Freeze Mage") and labels.any(func(x): return x.begins_with("Freeze everything")), "its name and description: %s" % [labels])
	t.pressed.emit()
	eq(v.decks.map(func(d): return d.name), ["Freeze Mage"], "a copy of it")
	eq(v.editing, v.decks[0], "open to change")
	eq(v.decks[0].sorted_counts(), Decks.templates("MAGE")[0].deck.sorted_counts(), "its cards")
	eq(v.decks[0].validate(), "", "ready to play")
	v.close_deck()
	(v.find_child("NewDeck", true, false) as Button).pressed.emit()
	(v.find_child("HeroWARRIOR", true, false) as Button).pressed.emit()
	(v.find_child("FromScratch", true, false) as Button).pressed.emit()
	eq([v.decks.size(), v.editing.cards.size(), v.editing.hero], [2, 0, "HERO_01"], "an empty one")
	v.close_deck()
	Decks.templates("MAGE")[0].deck.cards.clear()
	eq(Decks.templates("MAGE")[0].deck.cards.size(), 30, "the template stays as it was")
	v.free()
	eq(DeckStore.load_all().size(), 2, "saved")
	_store_restore()


## The collection filters by set (the pack's set names: Classic's Basic and Classic, Naxxramas's
## too), and the packs after Classic mark each card with its set.
func test_set_filter_and_set_marks() -> void:
	var c := CollectionView.new()
	root().add_child(c)
	var pick := (c.find_child("SetFilter", true, false) as MenuButton).get_popup()
	eq(range(pick.item_count).map(func(i): return pick.get_item_text(i)), ["All", "", "Basic", "Classic"], "Classic's sets")
	c.set_tab("NEUTRAL")
	pick.id_pressed.emit(1)
	check(not c.shown_cards().is_empty() and c.shown_cards().all(func(id): return CardDb.card(id).get("rarity") == "FREE"), "Basic: the free cards")
	pick.id_pressed.emit(1)
	pick.id_pressed.emit(2)
	check(c.shown_cards().all(func(id): return CardDb.card(id).get("rarity") != "FREE"), "Classic: the others")
	eq(Packs.set_mark(CardText.set_key("VAN_CS2_182")), null, "Classic marks no card")
	c.free()
	var naxx: Pack = Packs.all().filter(func(p): return p.id() == "naxx-2014")[0]
	Packs.set_active(naxx)
	c = CollectionView.new()
	root().add_child(c)
	pick = (c.find_child("SetFilter", true, false) as MenuButton).get_popup()
	eq(range(pick.item_count).map(func(i): return pick.get_item_text(i)), ["All", "", "Basic", "Classic", "Curse of Naxxramas"], "Naxxramas's sets")
	check(pick.get_item_icon(pick.get_item_index(3)) != null, "with the expansion's mark")
	c.set_tab("NEUTRAL")
	pick.id_pressed.emit(3)
	check(not c.shown_cards().is_empty() and c.shown_cards().all(func(id: String): return id.begins_with("FP1_")), "its own cards")
	eq(CardText.set_key("FP1_001"), "NAXX", "a Naxxramas card")
	eq(CardText.set_key("VAN_CS2_182"), "VANILLA:FREE", "a Basic card")
	check(Packs.set_mark("NAXX") != null and Packs.set_mark("VANILLA:FREE") != null, "marks of every set")
	var tips := KeywordTips.make("FP1_001")
	check(tips.find_child("SetMark", true, false) == null, "the big card's tips name no set (0.78.1: the filter does)")
	tips.free()
	c.free()
	Packs.set_active(Packs.all().filter(func(p): return p.id() == Packs.CLASSIC)[0])
