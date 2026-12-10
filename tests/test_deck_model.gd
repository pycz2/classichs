extends TestCase

const HEARTHSIM := "AAECAR8GxwPJBLsFmQfZB/gIDI0B2AGoArUDhwSSBe0G6wfbCe0JgQr+DAA="


func _mage_deck() -> Deck:
	var d := Deck.new()
	d.name = "Test"
	d.hero = "HERO_08"
	for id in Decks.basic("MAGE"):
		d.cards.append(id)
	return d


func test_limits() -> void:
	var d := Deck.new()
	d.hero = "HERO_08"
	eq(d.add("VAN_CS2_029"), "", "fireball 1")
	eq(d.add("VAN_CS2_029"), "", "fireball 2")
	check(d.add("VAN_CS2_029") != "", "no third copy")
	eq(d.add("VAN_EX1_559"), "", "Antonidas")
	check(d.add("VAN_EX1_559") != "", "one legendary copy")
	check(d.add("VAN_CS2_108") != "", "no warrior cards in a mage deck")
	check(d.add("VAN_CS2_101t") != "", "no tokens")
	check(d.add("NOPE") != "", "unknown card")


func test_thirty_cards() -> void:
	var d := _mage_deck()
	eq(d.validate(), "", "basic deck is valid")
	check(d.add("VAN_CS2_231") != "", "no 31st card")
	d.cards.pop_back()
	check(d.validate() != "", "29 cards is not complete")


func test_dict_roundtrip_with_odd_name() -> void:
	var d := _mage_deck()
	d.name = "Огонь \"и\" лёд ✨ \\ \n" + "x".repeat(30)
	var d2 := Deck.from_dict(d.to_dict())
	eq([d2.name, d2.hero, d2.cards], [d.name, d.hero, d.cards], "same deck")
	d.name = "y".repeat(200)
	eq(Deck.from_dict(d.to_dict()).name.length(), Deck.NAME_MAX, "long name cut to the limit")


func test_code_roundtrip() -> void:
	var d := _mage_deck()
	var code := DeckCode.encode(d)
	var r := DeckCode.decode(code)
	eq(r.error, "", "decoded")
	var a: Array = r.deck.cards.duplicate()
	var b: Array = d.cards.duplicate()
	a.sort()
	b.sort()
	eq([r.deck.hero, a], [d.hero, b], "same cards and hero")


func test_code_header_is_classic_format() -> void:
	var raw := Marshalls.base64_to_raw(DeckCode.encode(_mage_deck()))
	eq([raw[0], raw[1], raw[2], raw[3]], [0, 1, 3, 1], "reserved, version, format Classic, one hero")


func test_decode_reference_structure() -> void:
	var p := DeckCode.parse(HEARTHSIM)
	eq(p.error, "", "parsed")
	eq([p.format, p.heroes, p.singles.size(), p.doubles.size()], [2, [31], 6, 12], "HearthSim example")


func test_decode_reference_deck_imports() -> void:
	var r := DeckCode.decode(HEARTHSIM)  # a real 2016 Hunter deck of Basic/Classic cards
	eq(r.error, "", "imported")
	eq([r.deck.hero, r.deck.cards.size()], ["HERO_05", 30], "Rexxar, 30 cards")


func test_decode_rejects_non_classic_cards() -> void:
	var d := DeckCode.pack(2, [31], [99999], [])
	var r := DeckCode.decode(d)
	eq(r.deck, null, "no deck")
	check(r.error.contains("99999"), r.error)


func test_decode_legacy_dbf_ids() -> void:
	var d := _mage_deck()
	var singles := []
	var doubles := []
	var counts := {}
	for id in d.cards:
		counts[id] = counts.get(id, 0) + 1
	for id in counts:
		(doubles if counts[id] == 2 else singles).append(CardDb.card(id).legacyDbfId)
	var code := DeckCode.pack(1, [637], singles, doubles)  # Wild format, original ids
	var r := DeckCode.decode(code)
	eq(r.error, "", "legacy code imported")
	eq(r.deck.cards.size(), 30, "30 cards")


func test_decode_client_text() -> void:
	var text := "### My Mage\n# Class: Mage\n# Format: Classic\n#\n# 2x (4) Fireball\n#\n%s\n#\n# To use this deck, copy it to your clipboard.\n" % DeckCode.encode(_mage_deck())
	var r := DeckCode.decode(text)
	eq(r.error, "", "client text")
	eq(r.deck.name, "My Mage", "name from ###")


func test_decode_garbage() -> void:
	for bad in ["", "   ", "hello world!", "AAAA", "AAECAQcAAAA=", "%%%%"]:
		var r := DeckCode.decode(bad)
		check(r.deck == null and r.error != "", "rejected: '%s'" % bad)


func test_store_roundtrip_and_broken_file() -> void:
	var path := "user://test_decks.json"
	DeckStore.path = path
	var d := _mage_deck()
	DeckStore.save_all([d])
	var back := DeckStore.load_all()
	eq(back.size(), 1, "one deck")
	eq(back[0].cards, d.cards, "same cards")
	DirAccess.remove_absolute("user://test_decks.bad.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	eq(DeckStore.load_all().size(), 0, "broken file gives no decks")
	check(FileAccess.file_exists("user://test_decks.bad.json"), "broken file kept aside")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute("user://test_decks.bad.json")
	DeckStore.path = DeckStore.DEFAULT_PATH



func _tmp_store(text: String) -> void:
	DeckStore.path = "user://test_store2.json"
	for p in ["user://test_store2.json", "user://test_store2.bad.json", "user://test_store2.bad1.json"]:
		DirAccess.remove_absolute(p)
	var f := FileAccess.open(DeckStore.path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _tmp_clean() -> void:
	for p in ["user://test_store2.json", "user://test_store2.bad.json", "user://test_store2.bad1.json"]:
		DirAccess.remove_absolute(p)
	DeckStore.path = DeckStore.DEFAULT_PATH
	DeckStore.last_load_error = ""


func test_store_drops_unknown_cards_and_rejects_unknown_hero() -> void:
	_tmp_store('{"version": 1, "decks": [{"name": "A", "hero": "HERO_08", "cards": ["VAN_CS2_029", "VAN_GONE"]}, {"name": "B", "hero": "HERO_99", "cards": []}]}')
	var decks := DeckStore.load_all()
	eq(decks.size(), 1, "deck with unknown hero kept aside")
	eq(decks[0].cards, ["VAN_CS2_029"] as Array[String], "unknown card dropped")
	check(DeckStore.last_load_error != "", "player is told")
	check(FileAccess.file_exists("user://test_store2.bad.json"), "copy kept")
	_tmp_clean()


func test_store_backup_not_overwritten() -> void:
	_tmp_store("{ broken")
	DeckStore.load_all()
	var f := FileAccess.open(DeckStore.path, FileAccess.WRITE)
	f.store_string("{ broken again")
	f.close()
	DeckStore.load_all()
	check(FileAccess.file_exists("user://test_store2.bad1.json"), "second backup gets a new name")
	eq(FileAccess.get_file_as_string("user://test_store2.bad.json"), "{ broken", "first backup kept")
	_tmp_clean()


func test_decode_hero_skin_uses_card_class() -> void:
	var d := _mage_deck()
	var singles := []
	var doubles := []
	for pair in d.sorted_counts():
		(doubles if pair[1] == 2 else singles).append(CardDb.card(pair[0]).dbfId)
	var r := DeckCode.decode(DeckCode.pack(3, [2828], singles, doubles))  # an unknown hero (skin)
	eq(r.error, "", "imported")
	eq(r.deck.hero, "HERO_08", "class from the cards")


func test_decode_truncated_code_message() -> void:
	var code := DeckCode.encode(_mage_deck())
	var raw := Marshalls.base64_to_raw(code)
	var cut := Marshalls.raw_to_base64(raw.slice(0, raw.size() - 3))
	var r := DeckCode.decode(cut)
	eq(r.error, str(TranslationServer.translate("This is not a deck code")), "truncated is not a deck code")


func test_decode_code_on_a_later_line() -> void:
	var r := DeckCode.decode("My great deck\n" + DeckCode.encode(_mage_deck()))
	eq(r.error, "", "code found on line 2")


func test_imported_name_limited() -> void:
	var r := DeckCode.decode("### " + "N".repeat(100) + "\n" + DeckCode.encode(_mage_deck()))
	eq(r.deck.name.length(), Deck.NAME_MAX, "name cut to the limit")


func test_no_ready_made_decks_in_a_new_list() -> void:
	DeckStore.path = "user://test_starter_decks.json"
	DirAccess.remove_absolute(DeckStore.path)
	eq(DeckStore.load_all().size(), 0, "a first run has no decks: they start from templates")
	var decks: Array[Deck] = [_mage_deck()]
	DeckStore.save_all(decks)
	eq(DeckStore.load_all().size(), 1, "saved decks are kept as they are")
	DeckStore.save_all([])
	eq(DeckStore.load_all().size(), 0, "deleting every deck leaves the list empty")
	DirAccess.remove_absolute(DeckStore.path)


## Classic's ready decks are data of its pack (decks/*.json): a name, the champion, the cards
## (the code they came from decodes to the same), a short description.
func test_templates_come_from_the_pack() -> void:
	var all := Decks.templates()
	eq(all.size(), 10, "ten Classic templates")
	var classes := {}
	for t in all:
		eq(t.deck.validate(), "", t.name)
		check(t.name != "" and t.description != "", t.key + ": a name and a description")
		classes[t.deck.card_class()] = true
	eq(classes.size(), 9, "every class has one")
	var mage := Decks.templates("MAGE")
	eq(mage.map(func(t): return t.name), ["Freeze Mage"], "one Mage template")
	for r in Decks.ready():
		var code: Deck = DeckCode.decode(str(r.code)).deck
		eq(code.sorted_counts(), Deck.from_dict({"hero": r.champion, "cards": r.cards}).sorted_counts(), r.key + ": the cards of its code")


## A deck belongs to the pack it was made in: each pack id has its own file.
func test_decks_are_per_pack() -> void:
	DeckStore.path = "user://test_per_pack_decks.json"
	var classic := Packs.active()
	var neon: Pack = Packs.all().filter(func(p: Pack): return p.id() == "neon")[0]
	eq(DeckStore.file(), "user://test_per_pack_decks.json", "Classic's file")
	eq(DeckStore.file("neon"), "user://test_per_pack_decks.neon.json", "another pack's")
	var decks: Array[Deck] = [_mage_deck()]
	DeckStore.save_all(decks)
	Packs.set_active(neon)
	eq(DeckStore.load_all().size(), 0, "Neonfall has none of Classic's decks")
	var n: Dictionary = Decks.templates()[0]
	DeckStore.save_all([n.deck])
	eq(DeckStore.count_local("neon"), 1, "its own")
	Packs.set_active(classic)
	eq(DeckStore.load_all().size(), 1, "Classic's stay")
	for f in [DeckStore.file(), DeckStore.file("neon")]:
		DirAccess.remove_absolute(f)
	DeckStore.path = DeckStore.DEFAULT_PATH


## A pack without code numbers (Neonfall): a card's number is its id's hash. The server writes the
## same code for this deck (server/tests/all/admin_players.rs NEON_CODE): codes copied from the admin
## panel import here, and the client's export imports there.
func test_neon_code_matches_the_server() -> void:
	const NEON_CODE := "AAEDAYjD6UUKj4CH6wP6+dPrA8bV57sIhMG5gQm8/fSKCbeor+UKl8ju9gvt2Y7cDeDLqZMP65OY1Q8KhJ3m0wHYivTPAuSJ76QE/vPw6gWQvKGvB9X+4s0I4Imclg6hnc3ZDp606NsOoP6R9Q4A"
	var classic := Packs.active()
	Packs.set_active(Packs.all().filter(func(p: Pack): return p.id() == "neon")[0])
	var t: Dictionary = Decks.templates().filter(func(x): return x.key == "hostile_merger")[0]
	eq(DeckCode.encode(t.deck), NEON_CODE, "the server's code")
	var r := DeckCode.decode(NEON_CODE)
	eq(r.error, "", "imported")
	eq(r.deck.sorted_counts(), t.deck.sorted_counts(), "the same cards")
	eq(r.deck.hero, t.deck.hero, "the same champion")
	Packs.set_active(classic)


## Deck sites today name some old cards by their later reprints' numbers (the 2021 Core set: code_aliases in the
## pack): the owner's Kobolds & Catacombs Paladin deck imports in 22611; export writes the era's own numbers.
func test_reprint_numbers_import_in_their_version() -> void:
	var p := _eras()
	if p == null:
		return
	Packs.set_active(p.version_view("22611"))
	var r := DeckCode.decode("AAEBAZ8FBK8EkbwCucECnOICDUanBdQF9QWrBtmuArjHApXOAvjSAvvTAtblApGgBMmgBAAA")
	eq(r.error, "", "imported")
	if r.deck:
		eq(r.deck.cards.size(), 30, "30 cards")
		check(r.deck.cards.has("VAN_CS2_188") and r.deck.cards.has("ICC_038"), "Abusive Sergeant and Righteous Protector")
		var era := DeckCode.decode("AAEBAZ8FBK8EkbwCucECnOICDUbyAacF1AX1BasG2a4CuMcC48sClc4C+NIC+9MC1uUCAA==")
		eq(era.deck.sorted_counts(), r.deck.sorted_counts(), "the same deck as with the era's numbers")
		check(not DeckCode.parse(DeckCode.encode(r.deck)).singles.has(69705), "export writes the era's number")
	_leave(p)


## A card the version has not (a later expansion's, by its own number or its reprint's) is named in the refusal.
func test_a_later_card_is_named() -> void:
	var p := _eras()
	if p == null:
		return
	Packs.set_active(p.version_view("22611"))
	# The Witchwood (23966): Glinda Crowskin by her number, Fiendish Circle by its Core reprint's (CORE_GIL_191)
	for pair in [[47295, "Glinda Crowskin"], [69734, "Fiendish Circle"]]:
		var r := DeckCode.decode(DeckCode.pack(1, [893], [pair[0]], []))
		check(r.deck == null and r.error.contains(pair[1]), "%d: %s" % [pair[0], r.error])
	var unknown := DeckCode.decode(DeckCode.pack(1, [893], [9999999], []))
	check(unknown.error.contains("9999999"), unknown.error)
	_leave(p)


func _eras() -> Pack:
	var l := Packs.all().filter(func(p: Pack): return p.id() == "hs-eras")
	check(not l.is_empty(), "Classic is built in")
	return l[0] if not l.is_empty() else null


func _leave(p: Pack) -> void:
	Packs.set_active(Packs.all()[0])
	Settings.data.get("pack_versions", {}).erase(p.id())


## Export gives the deck as the original game copies it: the deck list as "#" lines in the interface's language,
## the code on its own line; import reads the code and the name and skips every comment (ru and en).
func test_export_text_lists_the_cards_and_imports_back() -> void:
	var d := _mage_deck()
	d.name = "Frost"
	var was := TranslationServer.get_locale()
	for lang in ["en", "ru"]:
		TranslationServer.set_locale(lang)
		var lines := DeckCode.text(d).strip_edges().split("\n")
		eq(lines[0], "### Frost", lang)
		eq(lines[1], {"en": "# Class: Mage", "ru": "# Класс: Маг"}[lang], lang)
		var first: Array = d.sorted_counts()[0]
		check(lines.has("# %dx (%d) %s" % [first[1], CardDb.card(first[0]).cost, CardText.name(first[0])]), "%s: %s" % [lang, lines])
		eq(Array(lines).filter(func(l): return l.contains("x (")).size(), d.sorted_counts().size(), lang + ": a line per card")
		eq(Array(lines).filter(func(l): return not l.begins_with("#")), [DeckCode.encode(d)], lang + ": the code alone, the rest comments")
		var r := DeckCode.decode(DeckCode.text(d))
		eq([r.error, r.deck.name if r.deck else "", r.deck.sorted_counts() if r.deck else []], ["", "Frost", d.sorted_counts()], lang)
	TranslationServer.set_locale(was)
