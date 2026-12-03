extends TestCase
## A Combo card in the hand glows yellow instead of green once a card was played
## this turn (its Combo is on), as in the original.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func test_combo_card_glows_yellow_when_its_combo_is_on() -> void:
	# Rogue: SI:7 Agent (Combo) and Backstab
	var m := H.scene({"hero": "HERO_03", "hand": ["VAN_EX1_134", "VAN_CS2_072"]}, {"hero": "HERO_01", "board": ["VAN_CS2_182"]}, 0, [false, true])
	var g := m.game
	var v := MatchView.new()
	root().add_child(v)
	v.bind(m)
	var agent: EntityView = v._views[g.players[0].hand[0].id]
	var stab: EntityView = v._views[g.players[0].hand[1].id]
	eq(agent.glow, Palette.PLAYABLE, "no card played yet: green")
	eq(stab.glow, Palette.PLAYABLE, "an ordinary card: green")
	m.submit({"type": "play", "player": 0, "entity": stab.entity_id, "target": g.players[1].board[0].id, "pos": -1, "choice": -1})
	v.refresh()
	eq(v._views[g.players[0].hand[0].id].glow, Palette.COMBO, "after a card: the Combo is on, yellow")
	v.free()


## A Rush minion that may attack only minions now (played this turn) glows its own lighter green; next turn the usual.
func test_a_rush_minion_glows_its_own_green_while_it_may_hit_only_minions() -> void:
	var old := Packs.active()
	Packs.set_active(Pack.open(ProjectSettings.globalize_path("res://packs/eras.cardpack"), "imported").version_view("31761"))
	var m := H.scene({"hero": "HERO_01", "hand": ["GIL_155"]}, {"hero": "HERO_01", "board": ["VAN_CS2_182"]})
	var g := m.game
	var v := MatchView.new()
	root().add_child(v)
	v.bind(m)
	var wasp: int = g.players[0].hand[0].id
	m.submit({"type": "play", "player": 0, "entity": wasp, "target": -1, "pos": 0, "choice": -1})
	v.refresh()
	eq(v._views[wasp].glow, Palette.RUSH, "Redband Wasp just played: the Rush green")
	check(Palette.RUSH != Palette.PLAYABLE, "not the usual green")
	m.submit({"type": "end_turn", "player": 0})
	m.submit({"type": "end_turn", "player": 1})
	v.refresh()
	eq(v._views[wasp].glow, Palette.PLAYABLE, "its next turn: the usual green")
	v.free()
	Packs.set_active(old)
