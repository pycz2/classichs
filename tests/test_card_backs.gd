extends TestCase
## Card backs (ui/card_backs.gd): the painted common ones (all nine) and an expansion's own, from its era's versions on.


func test_painted_backs_are_offered_with_names() -> void:
	for n in CardBacks.PICTURES:
		check(CardBacks.NAMES.has(n), n + " offered")
		check(CardBacks.PICTURES[n].get_width() >= 300, n + " picture")
	eq(CardBacks.PICTURES.keys(), CardBacks.NAMES, "every back painted (arcane, gold and night too since 0.81)")
	Locale.set_language("ru")
	eq(CardBacks.label("forge"), "Кузня", "a translated name")
	Locale.set_language("en")


## An expansion's back comes with its era: none in Classic's first versions, Naxxramas's from its first version on,
## every expansion's in the newest one.
func test_an_expansion_back_is_offered_from_its_era_on() -> void:
	var eras := Pack.open("res://packs/eras.cardpack")
	check(eras != null, "res://packs/eras.cardpack (tools/build_packs.sh)")
	if eras == null:
		return
	eq(CardBacks.era_backs(eras.version_view("4944")), [], "Classic: none")
	eq(CardBacks.era_backs(eras.version_view("6024")), ["era:naxx"], "Naxxramas: its own")
	var all := CardBacks.era_backs(eras.version_view(eras.default_version()))
	eq(all.size(), 15, "every expansion's in the newest version")
	eq([all[0], all[-1]], ["era:naxx", "era:dal"], "oldest first")
	eras.close()


## A chosen expansion's back is kept in the settings, but a game or version without it shows the default.
func test_an_expansion_back_out_of_its_versions_is_the_default() -> void:
	var f := FileAccess.open(Settings.path, FileAccess.WRITE)
	f.store_string('{"card_back": "era:naxx"}')
	f.close()
	Settings.load_settings()
	eq(Settings.data.card_back, "era:naxx", "kept")
	eq(CardBacks.current(), CardBacks.DEFAULT, "Classic 2014 has no expansions' backs")
	Settings.data.card_back = CardBacks.DEFAULT
	Settings.save()
