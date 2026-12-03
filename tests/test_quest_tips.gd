extends TestCase
## A Quest at the hero is public: hovering its mark shows its card and its progress, for both players, and The
## Caverns Below the minions played most so far (each with its count).


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func test_a_quest_shows_its_progress_and_the_cards_played_most() -> void:
	var old := Packs.active()
	Packs.set_active(Pack.open(ProjectSettings.globalize_path("res://packs/eras.cardpack"), "imported").version_view("31761"))
	var m := H.scene({"hero": "HERO_03", "hand": ["UNG_067", H.WISP, H.WISP, "VAN_CS2_182", "VAN_CS2_182"]})
	var g := m.game
	for c in ["UNG_067", H.WISP, H.WISP, "VAN_CS2_182"]:
		var e: GameView.Ent = g.players[0].hand.filter(func(x): return x.card_id == c)[0]
		H.play(m, e)
	var quest: GameView.Ent = g.players[0].secrets[0]
	var tips := KeywordTips.make(quest.card_id, quest)
	var box := tips.find_child("QuestProgress", true, false)
	check(box != null, "a progress box")
	check(box != null and _texts(box).has("2/5"), "2/5 (five since patch 9.0): %s" % [_texts(box) if box else []])
	eq(_leaders(tips), [[H.WISP, "×2"]], "the Wisp, played twice")
	tips.free()
	H.play(m, g.players[0].hand.filter(func(x): return x.card_id == "VAN_CS2_182")[0])
	tips = KeywordTips.make(quest.card_id, g.players[0].secrets[0])
	eq(_leaders(tips), [["VAN_CS2_182", "×2"], [H.WISP, "×2"]], "two at the top: both")
	tips.free()
	# the opponent hovers it at the hero: the same tips
	var v := MatchView.new()
	root().add_child(v)
	v.bind(m)
	var mark: EntityView = v._views[quest.id]
	v._on_hover(mark, true)
	check(v._tips != null and v._tips.find_child("QuestProgress", true, false) != null, "the match shows it at the hero")
	v.free()
	Packs.set_active(old)


static func _texts(n: Node) -> Array:
	var out := []
	for l in n.find_children("*", "Label", true, false):
		out.append(l.text)
	for l in n.find_children("*", "RichTextLabel", true, false):
		out.append(l.get_parsed_text())
	return out


static func _leaders(tips: Node) -> Array:
	var row := tips.find_child("QuestLeaders", true, false)
	if row == null:
		return []
	return row.get_children().map(func(c): return [c.get_child(0).card_id, c.get_child(1).text])
