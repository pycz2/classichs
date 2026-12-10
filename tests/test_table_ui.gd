extends TestCase


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _view(p0: Dictionary, bots := [false, true], p1 := {"hero": "HERO_01"}, current := 0) -> MatchView:
	var v := MatchView.new()
	root().add_child(v)
	v.bind(H.scene(p0, p1, current, bots))
	return v


func test_right_click_own_hero_opens_emotes() -> void:
	var v := _view({"hero": "HERO_08"})
	var wheel := v.find_child("EmoteWheel", true, false) as Control
	eq(wheel.visible, false, "closed")
	v._on_right_click(v._views[v.g.hero(0).id])
	eq(wheel.visible, true, "open on right click")
	eq(wheel.find_children("Emote_*", "Button", false, false).size(), 6, "6 emotes")
	(wheel.find_child("Emote_wow", false, false) as Button).pressed.emit()
	eq(v.bubble_text(0), "Amazing.", "emote said in Jaina's own words")
	eq(wheel.visible, false, "closed after choosing")
	v.free()


func test_a_long_press_on_own_hero_opens_emotes() -> void:
	var v := _view({"hero": "HERO_08"})
	var hero: EntityView = v._views[v.g.hero(0).id]
	var t := InputEventScreenTouch.new()
	t.pressed = true
	hero._gui_input(t)
	t.pressed = false
	hero._gui_input(t)
	hero.long_press()
	eq(v.find_child("EmoteWheel", true, false).visible, false, "let go before: a tap")
	t.pressed = true
	hero._gui_input(t)
	hero.long_press()  # (what its timer calls while the finger is still there)
	eq(v.find_child("EmoteWheel", true, false).visible, true, "held: as a right click")
	v.free()


func test_menu_holds_settings_history_and_concede() -> void:
	var v := _view({"hero": "HERO_08"})
	var menu := v.find_child("GameMenu", true, false) as Control
	eq(menu.visible, false, "closed")
	(v.find_child("MenuButton", true, false) as Button).pressed.emit()
	eq(menu.visible, true, "opens from the gear")
	for n in ["SettingsButton", "Concede", "HistoryButton"]:
		check(menu.find_child(n, true, false) != null, n)
	v.free()


func test_deck_pile_shows_count_on_hover() -> void:
	var v := _view({"hero": "HERO_08", "deck": ["VAN_CS2_120", "VAN_CS2_120", "VAN_CS2_120"]})
	var pile := v.find_child("Deck0", true, false) as DeckPile
	eq(pile.count, 3, "count")
	eq(pile.hint_text(), "Cards in deck: 3\nCards in hand: 0", "exact numbers on hover: deck and hand")
	eq(pile.accessibility_name, pile.hint_text(), "its accessible name")
	var enemy := v.find_child("Deck1", true, false) as DeckPile
	check(enemy.hint_text().ends_with("Cards in hand: %d" % v.g.players[1].hand.size()), "the opponent's hand by the opponent's deck")
	v.free()


## The deck stands up in its niche, thicker with more cards (a finger held on it shows the numbers as the mouse does:
## the emulated mouse enters it, DeckPile's own hint).
func test_a_deck_stands_in_its_niche() -> void:
	DeckPile.tune(JSON.parse_string(FileAccess.get_file_as_string("res://tests/deck_pile_2d.json")))  # (the upright 2D-like look of 0.80 these numbers measure; the runner sets the file's again)
	var v := _view({"hero": "HERO_08", "deck": ["VAN_CS2_120", "VAN_CS2_120", "VAN_CS2_120"]})
	var pile := v.find_child("Deck1", true, false) as DeckPile
	pile.count = 30
	var t30 := pile.thickness()
	pile.count = 2
	check(t30 - pile.thickness() >= 12.0, "a full deck is thicker than an almost empty one: %s" % (t30 - pile.thickness()))
	pile.count = 0
	eq(pile.thickness(), 0.0, "an empty slot")
	var clock := v.find_child("Clock", true, false) as Label
	var own := v.find_child("Deck0", true, false) as DeckPile
	var q := own.quad
	var tip := own.position.y + minf(q[0].y, q[1].y)
	check(tip >= clock.position.y + clock.size.y, "the deck stays below the clock (its turn line too): %s" % tip)
	check(q[3].y - q[0].y > own.card.y * 0.9, "it stands whole, as the original's: the back about a whole card tall")
	var niche := own.opening()
	for p in q:
		check(niche.has_point(p), "in its niche in the table's right edge: %s in %s" % [p, niche])
	var end_turn := v.find_child("EndTurn", true, false) as Control
	if end_turn:
		var enemy := v.find_child("Deck1", true, false) as DeckPile
		check(enemy.position.y + enemy.opening().end.y <= end_turn.position.y, "the opponent's deck above End Turn")
		check(own.position.y + niche.position.y >= end_turn.position.y + end_turn.size.y, "the player's below it")
	v.free()


## A drawn card comes off the deck in its niche: it starts laid over the deck's top card as it is seen (its centre on
## the back's, as big, turned as it), lifts out and goes to the hand.
func test_a_drawn_card_comes_up_out_of_the_slot() -> void:
	var v := _view({"hero": "HERO_08", "deck": ["VAN_CS2_120", "VAN_CS2_120"]})
	Anim.instant = false
	var card := GameView.Ent.new()
	card.set_from(999, {"card": "VAN_CS2_120", "ctrl": 0, "zone": "HAND"})
	v.g._ents[999] = card
	v._reconcile({999: {"kind": "hand", "pos": Vector2(500, 600), "scale": 1.0, "rot": 0.0, "own": true}})
	var cv: CardView = v._views[card.id]
	var fit := v._piles[0].top_fit(cv.size)
	var mid := cv.get_transform() * (cv.size / 2.0)
	check(mid.distance_to(fit.center) < 1.0, "its centre on the back's: %s, %s" % [mid, fit.center])
	check(absf(cv.scale.y - cv.scale.x) < 0.01 and absf(cv.scale.x - fit.scale) < 0.001, "as big as the deck's card seen: %s" % cv.scale)
	eq(cv.rotation, fit.rot, "turned as the back")
	Anim.instant = true
	v.free()


## On a touchscreen the hand waits small in the corner; a tap opens it, a tap beside it closes it;
## a tap on a card never plays it; a card dragged and let go in the bottom third goes back.
func test_touch_hand_opens_and_plays_only_when_dragged_up() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_023", "VAN_CS2_182"], "deck": ["VAN_CS2_182", "VAN_CS2_182"]})  # Arcane Intellect: no target
	v.touch = true
	v.refresh()
	var spell: int = v.g.players[0].hand[0].id
	var cv: CardView = v._views[spell]
	check(cv.scale.x < 0.5 and cv.position.x > 800.0, "small, on the right: %s %s" % [cv.scale.x, cv.position])
	v._on_press(cv)
	check(v._hand_open and is_equal_approx(v._views[spell].scale.x, 0.9), "a tap opens it")
	check(v._press.is_empty(), "that press only opens the hand: no card is taken from the small hand")
	v._on_press(v._views[spell])
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	v._input(up)
	eq([v.g.players[0].hand.size(), v._sel], [2, {}], "a tap on a card only shows it")
	v._on_press(v._views[spell])
	v._start_drag()
	v._dragging = false  # (as the finger goes up)
	v._drop_at(Vector2(640, 520), spell)
	eq([v.g.players[0].hand.size(), v._sel], [2, {}], "let go in the bottom third: back, nothing chosen")
	v._on_press(v._views[spell])
	v._start_drag()
	v._dragging = false  # (as the finger goes up)
	v._drop_at(Vector2(640, 300), spell)
	eq(v.g.players[0].hand.size(), 3, "let go higher: played (2 cards drawn)")
	var tap := InputEventMouseButton.new()  # (a finger's own mouse event)
	tap.device = InputEvent.DEVICE_ID_EMULATION
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(640, 200)
	v._input(tap)
	check(not v._hand_open and v._views[v.g.players[0].hand[0].id].scale.x < 0.5, "a tap beside it closes it")
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(3, 0)
	v._input(mouse)
	check(not v.touch and v._views[v.g.players[0].hand[0].id].scale.x > 0.8, "a real mouse: the usual hand")
	v.free()


## A minion let go while the table still animates waits in its slot for its turn, not in the hand
## (it looked refused, and players dragged it again).
func test_a_minion_dropped_during_an_animation_waits_in_its_slot() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_182"], "deck": ["VAN_CS2_182"]})
	var yeti: int = v.g.players[0].hand[0].id
	v._busy = true
	v._act({"type": "play", "player": 0, "entity": yeti, "pos": 0, "target": -1, "choice": -1})
	eq([v._pending_acts.size(), v._placed], [1, {yeti: 0}], "queued, put in slot 0")
	v._busy = false
	v.refresh()
	check(v._views[yeti] is MinionView, "it stands on the board")
	v._release_orders()
	eq(v.g.players[0].board.size(), 1, "then played")
	v.free()


func test_hovered_hand_card_rises_and_others_stay() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_182", "VAN_CS2_029"]})
	var hand := v.g.players[0].hand
	var mid: CardView = v._views[hand[1].id]
	var top := func(c: CardView) -> float: return c.position.y + c.pivot_offset.y * (1.0 - c.scale.y)
	var y0: float = top.call(mid)
	v._hover_hand = hand[1].id
	v.refresh()
	check(v._views[hand[1].id] == mid, "the same view moves")
	check(top.call(mid) < y0 - 100 and mid.scale.x > 1.0, "rises and grows: %s -> %s" % [y0, top.call(mid)])
	v.free()


func test_played_minion_keeps_other_views() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120"], "board": ["VAN_CS2_182"]})
	var yeti_view = v._views[v.g.players[0].board[0].id]
	var croc: GameView.Ent = v.g.players[0].hand[0]
	v.controller.submit({"type": "play", "player": 0, "entity": croc.id, "target": -1, "pos": 1, "choice": -1})
	check(v._views[v.g.players[0].board[0].id] == yeti_view, "existing minion view kept")
	check(v._views[croc.id] is MinionView, "the card became a minion view")
	v.free()


func _drag(v: MatchView, id: int, to: Vector2) -> void:
	v._press = {"id": id, "at": Vector2(640, 650)}
	v._start_drag()
	v._drag_to(to)
	v._press = {}
	v._dragging = false
	v._drop_at(to, id)


func _center(v: MatchView, id: int) -> Vector2:
	var view: EntityView = v._views[id]
	return view.position + view.size * view.scale / 2.0


func test_drag_minion_between_two_opens_a_gap_and_plays_there() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120"], "board": ["VAN_CS2_182", "VAN_CS2_182"]})
	var board := v.g.players[0].board
	var left: GameView.Ent = board[0]
	var right: GameView.Ent = board[1]
	var x0: float = v._views[left.id].position.x
	var croc: GameView.Ent = v.g.players[0].hand[0]
	var mid := (_center(v, left.id) + _center(v, right.id)) / 2.0
	v._press = {"id": croc.id, "at": Vector2(640, 650)}
	v._start_drag()
	v._drag_to(mid)
	eq(v._gap, 1, "gap between them")
	check(v._views[left.id].position.x < x0, "left minion moves aside")
	v._press = {}
	v._dragging = false
	v._drop_at(mid, croc.id)
	eq(v.g.players[0].board.find(croc), 1, "played in the middle")
	eq(v._gap, -1, "gap closed")
	v.free()


func test_drag_attacker_onto_enemy_hero() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_CS2_182", "exhausted": false}]})
	var yeti: GameView.Ent = v.g.players[0].board[0]
	_drag(v, yeti.id, _center(v, v.g.hero(1).id))
	eq(v.g.hero(1).health(), 26, "attacked the hero")
	v.free()


func test_drag_spell_onto_target_and_back_to_hand() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_029", "VAN_CS2_029"]}, [false, false])
	var fb: GameView.Ent = v.g.players[0].hand[0]
	_drag(v, fb.id, Vector2(640, 690))
	eq(v.g.players[0].hand.size(), 2, "dropped back in the hand: nothing played")
	_drag(v, fb.id, _center(v, v.g.hero(1).id))
	eq(v.g.hero(1).health(), 24, "Fireball dropped on the enemy hero")
	v.free()


func test_history_strip_shows_played_cards_newest_first() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_182"]}, [false, false])
	for e in v.g.players[0].hand.duplicate():
		v.controller.submit({"type": "play", "player": 0, "entity": e.id, "target": -1, "pos": 0, "choice": -1})
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	eq(strip.card_at(5), "", "the turn line on top")
	eq(strip.card_at(HistoryStrip.SEP + 5), "VAN_CS2_182", "newest first")
	eq(strip.card_at(HistoryStrip.SEP + HistoryStrip.TILE + 10), "VAN_CS2_120", "then the earlier one")
	v.free()


func test_right_click_during_a_drag_cancels_it_cleanly() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_CS2_182", "exhausted": false}]})
	var yeti: GameView.Ent = v.g.players[0].board[0]
	v._press = {"id": yeti.id, "at": Vector2(640, 400)}
	v._start_drag()
	v.cancel()
	v._drag_to(Vector2(600, 200))  # the next mouse move after the right click
	eq([v._dragging, v._press, v._arrow.visible], [false, {}, false], "drag fully cancelled")
	v.free()


func test_menus_and_screens_draw_above_hand_cards() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_120", "VAN_CS2_120"]})
	v.open_settings()
	var s := v.find_child("SettingsView", true, false) as Control
	var top := 0
	for c in v._views.values():
		top = maxi(top, c.z_index)
	check(s.z_index > top + 20, "settings above the hand (z %d vs %d)" % [s.z_index, top])
	for n in ["GameMenu", "EmoteWheel", "EnemyMenu"]:
		check((v.find_child(n, true, false) as Control).z_index > top + 20, n)
	v._open_overlay("x")
	check(v._overlay.z_index > top + 20, "dimming overlays (mulligan, game over) above the hand")
	v.free()


func test_bounced_minion_becomes_a_card_where_it_stood() -> void:
	var v := _view({"hero": "HERO_08", "board": ["VAN_CS2_182"], "hand": ["VAN_EX1_049"]})
	var yeti: GameView.Ent = v.g.players[0].board[0]
	var at: Vector2 = v._center(yeti.id) if v.has_method("_center") else v._center_of(yeti.id)
	Anim.instant = false
	# Youthful Brewmaster's Battlecry returns the Yeti (applied without the animation queue)
	var events: Array = v.controller._apply({"type": "play", "player": 0, "entity": v.g.players[0].hand[0].id, "target": yeti.id, "pos": 1, "choice": -1}).events
	v._effects_now(events)
	var card: GameView.Ent = v.g.players[0].hand[0]
	var cv: Control = v._views[card.id]
	var start: Vector2 = cv.position + cv.size * cv.scale / 2.0
	Anim.instant = true
	check(start.distance_to(at) < 60.0, "the card starts at the minion's place, not at the deck: %s vs %s" % [start, at])
	v.free()


func test_turn_timer_does_not_end_a_new_turn_while_animating() -> void:
	var v := _view({"hero": "HERO_08"}, [false, false])
	v.timer_enabled = true
	v._time_left = -1.0  # the old turn's timer ran out
	v._turn_key = "old"
	v._busy = true  # the opponent's last move is still animating
	var turn := v.g.turn
	v.tick(0.1)
	v._busy = false
	eq(v.g.turn, turn, "the new turn was not ended by the old turn's timer")
	v.free()


func test_repeated_intents_do_not_rebuild_the_table() -> void:
	var v := _view({"hero": "HERO_08"}, [false, false])
	v.apply_intent({"k": "hover", "i": 1})
	var builds: int = v._layouts
	for i in 50:
		v.apply_intent({"k": "hover", "i": 1})
	eq(v._layouts, builds, "the same intent again changes nothing")
	v.free()


func test_history_strip_pops_up_once_per_tile() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_182"]}, [false, false])
	for e in v.g.players[0].hand.duplicate():
		v.controller.submit({"type": "play", "player": 0, "entity": e.id, "target": -1, "pos": 0, "choice": -1})
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	var popups := []
	for y in [HistoryStrip.SEP + 5.0, HistoryStrip.SEP + 12.0, HistoryStrip.SEP + 60.0, HistoryStrip.SEP + 62.0]:
		var ev := InputEventMouseMotion.new()
		ev.position = Vector2(10, y)
		strip._gui_input(ev)
		if not popups.has(strip.popup):
			popups.append(strip.popup)
	eq(popups.size(), 2, "one pop-up per tile")
	strip.hover(-1)
	eq(strip.popup, null, "gone when the mouse leaves")
	v.free()


## The rows of the pop-up of the newest move: [title, ["name text", …]].
func _popup_rows(v: MatchView) -> Array:
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	strip.hover(1)  # 0 is the turn line
	var rows := []
	for r in strip.popup.find_children("Effect*", "HBoxContainer", true, false):
		rows.append("%s %s" % [(r.get_child(1) as Label).text, (r.get_child(2) as Label).text])
	return [(strip.popup.find_child("Title", true, false) as Label).text, rows]


func test_history_strip_separates_turns() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120"], "deck": ["VAN_CS2_120"]}, [false, false], {"hero": "HERO_01", "hand": ["VAN_CS2_182"], "deck": ["VAN_CS2_120"]})
	var g := v.g
	v.controller.submit({"type": "play", "player": 0, "entity": g.players[0].hand[0].id, "target": -1, "pos": 0, "choice": -1})
	v.controller.submit({"type": "end_turn", "player": 0})
	v.controller.submit({"type": "play", "player": 1, "entity": g.players[1].hand[0].id, "target": -1, "pos": 0, "choice": -1})
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	eq(strip._items.map(func(it): return it[0]), [2, "VAN_CS2_182", 1, "VAN_CS2_120"], "a turn line heads each turn, newest on top")
	var ruled := v._history._list.get_children().filter(func(l: Label):
		var s := l.get_theme_stylebox("normal") as StyleBoxFlat
		return s and s.border_width_top == 2)
	eq(ruled.size(), 1, "the history panel draws a gold line where turn 2 starts")
	v.free()


func test_history_popup_lists_whom_a_move_hit() -> void:
	var v := _view({"hero": "HERO_06", "hand": ["VAN_CS2_012"]}, [false, false], {"hero": "HERO_01", "board": ["VAN_CS2_182", "VAN_EX1_029"]})
	v.controller.submit({"type": "play", "player": 0, "entity": v.g.players[0].hand[0].id, "target": v.g.hero(1).id, "pos": -1, "choice": -1})
	var p := _popup_rows(v)
	eq(p[0], "You play Swipe on Garrosh Hellscream", "who did what")
	eq(p[1], ["Garrosh Hellscream -4 Health", "Chillwind Yeti -1 Health", "Leper Gnome -1 Health", "Leper Gnome Dies",
		"Malfurion Stormrage -2 Health"], "both minions, the hero, the Deathrattle")
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	eq(strip.popup.find_children("*", "CardView", true, false).size(), 1, "the card big")
	check(strip.popup.find_children("*", "Label", true, false).any(func(l): return l.text == "Deathrattle: Leper Gnome"), "the Deathrattle is named")
	v.free()


func test_history_popup_hides_the_opponents_secret_and_draws() -> void:
	var v := _view({"hero": "HERO_08"}, [false, false], {"hero": "HERO_05", "hand": ["VAN_EX1_554", "VAN_EX1_015"], "deck": [H.WISP]}, 1)
	var g := v.g
	v.controller.submit({"type": "play", "player": 1, "entity": g.players[1].hand[0].id, "target": -1, "pos": -1, "choice": -1})
	var strip := v.find_child("HistoryStrip", true, false) as HistoryStrip
	strip.update_from(g, 0)  # hot seat shows the player to move: look as player 0
	eq(strip.card_at(HistoryStrip.SEP + 5), "", "the Secret's tile is blank")
	var p := _popup_rows(v)
	eq(p[0], "Opponent plays a Secret", "not which one")
	eq(strip.popup.find_children("*", "CardView", true, false).size(), 0, "no card shown")
	v.controller.submit({"type": "play", "player": 1, "entity": g.players[1].hand[0].id, "target": -1, "pos": 0, "choice": -1})
	strip.update_from(g, 0)
	_popup_rows(v)
	var texts := _texts(strip.popup)
	check(texts.has("Opponent draws a card") and not texts.has("Wisp"), "Novice Engineer's draw stays hidden: %s" % [texts])
	v.free()


func _texts(c: Control) -> Array:
	return c.find_children("*", "Label", true, false).map(func(l): return l.text)


func test_end_turn_turns_green_when_nothing_is_left_to_do() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120"], "mana": 2, "max_mana": 2})
	eq(v.end_turn_ready, false, "a card can still be played")
	var croc: GameView.Ent = v.g.players[0].hand[0]
	v.controller.submit({"type": "play", "player": 0, "entity": croc.id, "target": -1, "pos": 0, "choice": -1})
	eq(v.end_turn_ready, true, "no mana, no attacks, hero power too dear: end turn glows")
	v.free()


func test_used_hero_power_turns_face_down() -> void:
	var v := _view({"hero": "HERO_01"})
	var power := v.g.players[0].hero_power
	eq((v._views[power.id] as PowerView).face_down_used, false, "ready")
	v.controller.submit({"type": "hero_power", "player": 0, "target": -1})
	eq((v._views[power.id] as PowerView).face_down_used, true, "used: turned over")
	v.free()


func test_board_views_show_the_state_of_the_last_refresh() -> void:
	# The engine changes the state at once; the table shows it when the animation
	# reaches that moment (the hit), not before.
	var v := _view({"hero": "HERO_08", "board": ["VAN_CS2_182"]})
	var yeti: GameView.Ent = v.g.players[0].board[0]
	var hero := v.g.hero(0)
	yeti.damage = 2  # (the view's entity changes in place, as an update does)
	yeti.tags["DIVINE_SHIELD"] = true
	hero.damage = 5
	eq((v._views[yeti.id] as MinionView).s.health(), 5, "minion: old health shown")
	eq((v._views[yeti.id] as MinionView).s.has("DIVINE_SHIELD"), false, "minion: no shield yet")
	eq((v._views[hero.id] as HeroView).s.health(), 30, "hero: old health shown")
	v.refresh()
	eq((v._views[yeti.id] as MinionView).s.health(), 3, "minion: new health after refresh")
	eq((v._views[yeti.id] as MinionView).s.has("DIVINE_SHIELD"), true, "minion: shield after refresh")
	eq((v._views[hero.id] as HeroView).s.health(), 25, "hero: new health after refresh")
	v.free()


func test_table_effects_follow_what_changed() -> void:
	# the snapshot values of one minion between two updates
	var g := H.scene({"hero": "HERO_08", "board": ["VAN_CS2_182"]}).game
	var yeti: GameView.Ent = g.players[0].board[0]
	var before := yeti.copy()
	yeti.damage = 2
	eq(TableFx.kinds(before, yeti), ["hurt"], "damage")
	before = yeti.copy()
	yeti.damage = 0
	eq(TableFx.kinds(before, yeti), ["heal"], "healing")
	before = yeti.copy()
	yeti._atk += 1
	yeti._max_health += 1
	yeti.tags["TAUNT"] = true
	eq(TableFx.kinds(before, yeti), ["buff", "gain"], "buff and a keyword")
	before = yeti.copy()
	yeti.tags["FROZEN"] = true
	eq(TableFx.kinds(before, yeti), ["freeze"], "frozen")
	before = yeti.copy()
	yeti.silenced = true
	yeti.tags.erase("TAUNT")
	yeti.tags.erase("FROZEN")
	yeti._atk -= 1
	yeti._max_health -= 1
	eq(TableFx.kinds(before, yeti), ["silence"], "silence (losing the buff is not a debuff)")
	before = yeti.copy()
	yeti._atk = 1
	eq(TableFx.kinds(before, yeti), ["debuff"], "attack set lower")


func test_changed_numbers_pop() -> void:
	var v := _view({"hero": "HERO_08", "board": ["VAN_CS2_182"]})
	var yeti: GameView.Ent = v.g.players[0].board[0]
	var mv := v._views[yeti.id] as MinionView
	Anim.instant = false
	yeti.damage = 2
	mv.sync()
	check(mv._pops.has("hp") and not mv._pops.has("atk"), "health pops, attack stays")
	Anim.instant = true
	v.free()


func test_hovered_card_shows_the_mana_it_would_spend() -> void:
	var v := _view({"hero": "HERO_08", "mana": 5, "max_mana": 5, "hand": ["VAN_CS2_029", "VAN_CS2_032"]})  # Fireball 4, Flamestrike 7
	var hand := v.g.players[0].hand
	v._hover_hand = hand[0].id
	v.refresh()
	eq(v._mana[0].preview, 4, "Fireball: 4 crystals blink")
	v._hover_hand = hand[1].id
	v.refresh()
	eq(v._mana[0].preview, 0, "Flamestrike costs too much: nothing blinks")
	v._hover_hand = -1
	v.refresh()
	eq(v._mana[0].preview, 0, "no card under the mouse")
	v.free()


func test_press_below_the_raised_card_grabs_it() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_182", "VAN_CS2_029"]})
	var hand := v.g.players[0].hand
	v._hover_hand = hand[1].id
	v.refresh()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(640, 712)  # under the raised card, at the bottom of the screen
	v._gui_input(ev)
	eq(v._press.get("id", -1), hand[1].id, "the hovered card is pressed")
	v.free()


func test_hovered_hand_card_shows_its_keyword_boxes() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_120", "VAN_CS2_026", "VAN_CS2_029"]})  # Frost Nova: Freeze
	var nova: GameView.Ent = v.g.players[0].hand[1]
	v._hover_hand = -1
	v._show_tips(nova.card_id, Rect2(500, 400, 120, 170))  # what _track_hand_hover does
	v._on_hover(v._views[nova.id], true)  # then the raised card comes under the mouse
	check(v._tips != null and is_instance_valid(v._tips), "the keyword boxes stay")
	v.free()


func test_a_card_made_on_the_table_comes_from_its_maker() -> void:
	var v := _view({"hero": "HERO_08", "board": ["VAN_EX1_559"], "hand": ["VAN_CS2_029"]})  # Archmage Antonidas, Fireball
	var antonidas: GameView.Ent = v.g.players[0].board[0]
	var fireball: GameView.Ent = v.g.players[0].hand[0]
	var from := v._center_of(antonidas.id)
	var r := v.controller._apply({"type": "play", "player": 0, "entity": fireball.id, "target": v.g.players[1].hero.id, "pos": -1, "choice": -1})
	var made: Array = r.events.filter(func(e): return e.type == "add_to_hand")
	eq(made[0].get("by_id"), antonidas.id, "the new Fireball is Antonidas's")
	v._effects_now.call(r.events)
	check(v._views.has(made[0].entity), "it is in the hand")
	v.free()


func test_overload_shows_at_once() -> void:
	var v := _view({"hero": "HERO_02", "mana": 5, "max_mana": 5, "hand": ["VAN_EX1_238"]})  # Lightning Bolt: Overload (1)
	var bolt: GameView.Ent = v.g.players[0].hand[0]
	v.controller.submit({"type": "play", "player": 0, "entity": bolt.id, "target": v.g.players[1].hero.id, "pos": -1, "choice": -1})
	eq(v._mana[0].owed, 1, "the crystal locked next turn shows now")
	v.free()


func test_spell_damage_sparks_keep_moving() -> void:
	var g := H.scene({"hero": "HERO_08", "board": ["VAN_CS2_142"]}).game  # Kobold Geomancer: Spell Damage +1
	var mv := MinionView.make(g.players[0].board[0], g)
	check(mv._animated(), "a Spell Damage minion is redrawn every frame")
	mv.free()


func test_battlecry_minion_stands_on_the_board_while_aiming() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_189"], "board": ["VAN_CS2_182"]})  # Elven Archer: Battlecry, 1 damage
	var archer: GameView.Ent = v.g.players[0].hand[0]
	v._press = {"id": archer.id, "at": Vector2(640, 650)}
	v._start_drag()
	v._drop_at(Vector2(700, TableLayout.HAND_Y - 260), archer.id)
	eq(v._sel.get("stage", ""), "target", "now choosing the Battlecry's target")
	check(v._views[archer.id] is MinionView, "the minion stands on the board")
	check(archer.zone == "HAND", "not played yet")
	v.cancel()
	check(v._views[archer.id] is CardView, "cancelled: the card is back in the hand")
	eq(archer.zone, "HAND", "and was not played")
	v.free()


func test_history_strip_shows_burnt_cards_and_fatigue() -> void:
	var full := []
	for i in 10:
		full.append("VAN_CS2_120")
	var v := _view({"hero": "HERO_08"}, [false, false], {"hero": "HERO_01", "hand": full, "deck": ["VAN_EX1_298"]})
	v.controller.submit({"type": "end_turn", "player": 0})  # player 2's hand is full: Ragnaros burns
	v.controller.submit({"type": "end_turn", "player": 1})  # player 1's deck is empty: fatigue
	var tiles := v._strip._items.filter(func(it): return it.size() > 3)
	eq(tiles.map(func(it): return it[3]), ["fatigue", "burn"], "both have tiles, newest on top")
	eq(tiles[1][0], "VAN_EX1_298", "the burnt card is shown")
	v._strip.hover(v._strip._items.find(tiles[0]))
	check(v._strip.popup != null and (v._strip.popup.find_child("Title", true, false) as Label).text.contains("1"), "fatigue pop-up names the damage")
	v.free()


## A second right click (or a tap) anywhere but on an emote closes the emote buttons.
func test_a_second_right_click_closes_the_emotes() -> void:
	var v := _view({"hero": "HERO_08"})
	v._on_right_click(v._views[v.g.hero(0).id])
	eq(v._wheel.visible, true, "open")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = true
	ev.position = Vector2(900, 420)
	v._input(ev)
	eq(v._wheel.visible, false, "a second right click on the table closes them")
	v._on_right_click(v._views[v.g.hero(0).id])
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = Vector2(100, 300)
	v._input(ev)
	eq(v._wheel.visible, false, "and a tap")
	v.free()


## The secrets stand on a half circle over the portrait's top, close together; the mana stands
## on its own backing in front of the hand; End Turn keeps inside the window.
func test_secrets_mana_and_end_turn_places() -> void:
	var v := _view({"hero": "HERO_08", "secrets": ["VAN_EX1_289", "VAN_EX1_294", "VAN_EX1_287"]})
	var hero: Control = v._views[v.g.hero(0).id]
	var mid: Array = v.g.players[0].secrets.map(func(e):
		var s: Control = v._views[e.id]
		return s.position + s.size / 2.0)
	eq(mid.size(), 3, "three secrets")
	check(mid[1].y < mid[0].y and mid[1].y < mid[2].y, "the middle one highest: %s" % [mid])
	check(mid.all(func(p): return p.y < hero.position.y + 40.0 and absf(p.x - (hero.position.x + 65.0)) < 80.0), "over the portrait's top: %s" % [mid])
	check(mid[0].distance_to(mid[1]) < 40.0, "closer than before: %s" % mid[0].distance_to(mid[1]))
	var mana: Control = v.find_child("Mana0", true, false)
	check(mana.z_index > 9 and mana.z_index < 20, "in front of the hand, behind the risen card")
	check(mana.position.x + mana.size.x <= 1280.0, "inside the window")
	v._end_turn.text = "Ход соперника, a much longer text"
	v._end_turn.reset_size()
	check(v._end_turn.size.x > 140.0 and v._end_turn.position.x + v._end_turn.size.x <= 1272.0, "End Turn grows to the left: %s" % [v._end_turn.get_rect()])
	v.free()


func test_concede_asks_in_a_popup_window() -> void:
	var v := _view({"hero": "HERO_08"})
	v._on_concede()
	var over := v.find_child("ConcedeConfirm", true, false) as Control
	check(over != null and over.find_children("*", "PanelContainer", true, false).size() == 1, "a framed window")
	check(over.find_child("ConfirmConcede", true, false) != null and over.find_child("KeepPlaying", true, false) != null, "both answers in it")
	v.free()


## The deck stands straight up, seen in perspective: its back a quad with vertical left and right edges, the cards'
## thickness a strip on its right.
func test_the_deck_stands_straight_in_perspective() -> void:
	DeckPile.tune(JSON.parse_string(FileAccess.get_file_as_string("res://tests/deck_pile_2d.json")))  # (the upright 2D-like look of 0.80 these numbers measure; the runner sets the file's again)
	var pile := DeckPile.new()
	pile.count = 30
	var q := pile.quad  # top left, top right, bottom right, bottom left
	check(absf(q[0].x - q[3].x) < 0.01 and absf(q[1].x - q[2].x) < 0.01, "its left and right edges are vertical: %s" % [q])
	var side: Array = pile.ops["in"].filter(func(o): return o[0] == "poly")
	eq(side.size(), 1, "one strip of the cards' edges")
	var xs: Array = Array(side[0][1]).map(func(p): return p.x)
	check(xs.min() >= q[1].x - 0.01 and xs.max() > q[1].x + 5.0, "the thickness on its right: %s" % [xs])
	pile.count = 3
	var thin: Array = Array(pile.ops["in"].filter(func(o): return o[0] == "poly")[0][1]).map(func(p): return p.x)
	check(thin.max() < xs.max(), "thinner with fewer cards")
	pile.free()


## Cards drawn in one batch leave the deck one by one: the deck's count (and thickness) follows each step.
func test_the_deck_shrinks_with_each_card_drawn() -> void:
	var deck := []
	for i in 10:
		deck.append(H.WISP)
	var v := _view({"hero": "HERO_03", "hand": ["VAN_CS2_077"], "deck": deck}, [false, false])
	var pile := v.find_child("Deck0", true, false) as DeckPile
	eq(pile.count, 10, "ten")
	var m := v.controller
	var r := m._apply({"type": "play", "player": 0, "entity": m.game.players[0].hand[0].id, "target": -1, "pos": -1, "choice": -1})
	var item := {"events": r.events, "snap": m.game.snapshot, "hist": m.game.history.size()}
	var counts := []
	v._begin_batch(item)
	for st in MatchView.steps(item.events):
		v._step_apply(st)
		if st.k == "card":
			counts.append(pile.count)
	v.refresh()
	eq(pile.count, 6, "still the batch's count while it plays")
	v._end_batch()
	eq(counts, [9, 8, 7, 6], "one less with each card (Sprint: four)")
	v.free()



## Plays an action's steps through the view (each step's change and its effects); the splats of the step `k`.
func _splats_of(v: MatchView, a: Dictionary, k: String) -> Array:
	var r := v.controller._apply(a)
	var item := {"events": r.events, "snap": v.controller.game.snapshot, "hist": v.controller.game.history.size()}
	v._begin_batch(item)
	var out := []
	for st in MatchView.steps(item.events):
		var had := v._fx.get_children().size()
		v._step_fx(st, v._step_apply(st))
		if st.k == k and out.is_empty():
			out = v._fx.get_children().slice(had).filter(func(n): return n is TableFx.Splat)
	v._end_batch()
	return out


func _splat_on(v: MatchView, splats: Array, id: int) -> TableFx.Splat:
	for s: TableFx.Splat in splats:
		if (s.position + s.size / 2.0).distance_to(v._center_of(id)) < 2.0:
			return s
	return null


## Item 28: two minions fighting: a damage splat with its number on each, in the same step (at the same moment).
func test_a_fight_shows_a_damage_splat_on_both_at_once() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_CS2_182"}]}, [false, false], {"hero": "HERO_01", "board": [{"card": "VAN_CS2_179"}]})
	var me: int = v.g.players[0].board[0].id
	var foe: int = v.g.players[1].board[0].id
	var splats := _splats_of(v, {"type": "attack", "player": 0, "attacker": me, "defender": foe}, "attack")
	eq(splats.size(), 2, "two splats in the blow's step")
	eq(_splat_on(v, splats, foe).text, "-4", "the defender's: the attacker's 4")
	eq(_splat_on(v, splats, me).text, "-3", "the attacker's: the defender's 3")
	check(not _splat_on(v, splats, me).heal, "a damage splat")
	v.free()


## A shielded minion hit: a "0" splat on it in the same step as its shield pops; the other one's real damage with it.
func test_a_hit_into_a_divine_shield_shows_a_zero_splat() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_EX1_032"}]}, [false, false], {"hero": "HERO_01", "board": [{"card": "VAN_CS2_182"}]})
	var me: int = v.g.players[0].board[0].id
	var foe: int = v.g.players[1].board[0].id
	var splats := _splats_of(v, {"type": "attack", "player": 0, "attacker": me, "defender": foe}, "attack")
	eq(splats.size(), 2, "both at once")
	eq(_splat_on(v, splats, me).text, "0", "a 0 on the shielded one")
	check(not (v._views[me] as MinionView).s.has("DIVINE_SHIELD"), "its shield popped in that step")
	eq(_splat_on(v, splats, foe).text, "-4", "the real damage on the other")
	v.free()


## Every damage of one spell's step shows its splat together (Flamestrike: a shield's 0 too).
func test_an_area_spell_splats_every_minion_at_once() -> void:
	var v := _view({"hero": "HERO_08", "hand": ["VAN_CS2_032"]}, [false, false],
		{"hero": "HERO_01", "board": [{"card": "VAN_EX1_032"}, {"card": "VAN_CS2_182"}, {"card": "VAN_CS2_200"}]})
	var splats := _splats_of(v, {"type": "play", "player": 0, "entity": v.g.players[0].hand[0].id, "target": -1, "pos": -1, "choice": -1}, "hit")
	eq(splats.map(func(s): return s.text), ["0", "-4", "-4"], "one splat on each, in one step")
	v.free()


## A hero with armor takes a blow: one splat with the whole damage; armor and health go down in that same step.
func test_an_armored_hero_shows_one_number_and_changes_at_once() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_CS2_182"}]}, [false, false], {"hero": "HERO_01", "armor": 3})
	var me: int = v.g.players[0].board[0].id
	var hero: int = v.g.players[1].hero.id
	var splats := _splats_of(v, {"type": "attack", "player": 0, "attacker": me, "defender": hero}, "attack")
	eq(splats.map(func(s): return s.text), ["-4"], "one number: the whole blow")
	var s: GameView.Ent = (v._views[hero] as HeroView).s
	eq([int(s.tags.get("ARMOR", 0)), s.health()], [0, 29], "armor to 0 and health down by the rest, together")
	v.free()
	v = _view({"hero": "HERO_08", "board": [{"card": "VAN_CS2_182"}]}, [false, false], {"hero": "HERO_01", "armor": 6})
	hero = v.g.players[1].hero.id
	splats = _splats_of(v, {"type": "attack", "player": 0, "attacker": v.g.players[0].board[0].id, "defender": hero}, "attack")
	eq(splats.map(func(x): return x.text), ["-4"], "the armor took it all: its number too")
	s = (v._views[hero] as HeroView).s
	eq([int(s.tags.get("ARMOR", 0)), s.health()], [2, 30], "armor 6 to 2, health whole")
	v.free()


## Healing shows its own green splat with "+N"; with Reduced effects a splat stands still (no pop, no fade).
func test_a_heal_splat_and_a_still_one() -> void:
	var v := _view({"hero": "HERO_08", "damage": 6, "hand": ["VAN_CS2_007"]}, [false, false])
	var hero: int = v.g.players[0].hero.id
	var splats := _splats_of(v, {"type": "play", "player": 0, "entity": v.g.players[0].hand[0].id, "target": hero, "pos": -1, "choice": -1}, "hit")
	eq(splats.map(func(s): return [s.text, s.heal]), [["+6", true]], "a green +6 (Healing Touch heals 8: the hero missed 6)")
	Settings.data.reduced_fx = true
	var still := TableFx.splat(v._fx, Vector2(100, 100), "-2", false)
	still._process(0.1)
	eq([still.scale, still.modulate.a], [Vector2.ONE, 1.0], "Reduced effects: drawn still")
	Settings.data.reduced_fx = false
	var live := TableFx.splat(v._fx, Vector2(100, 100), "-2", false)
	live._process(0.01)
	check(live.scale.x != 1.0, "it pops up: %s" % live.scale)
	v.free()



## A card cast when drawn (Spider Ambush!) and one put into the hand from the deck without a draw (to_hand: Ancient
## Harbinger) leave the deck at their own steps: its count goes down then, not at the batch's end.
func test_cast_when_drawn_and_to_hand_lower_the_deck_at_their_step() -> void:
	var v := _view({"hero": "HERO_08", "deck": [H.WISP, H.WISP, H.WISP]}, [false, false])
	var pile := v.find_child("Deck0", true, false) as DeckPile
	var deck: Array = v.g._ents.values().filter(func(e): return e.zone == "DECK" and e.controller == 0).map(func(e): return e.id)
	var evs := [{"type": "draw", "player": 0, "entity": deck[0], "card": H.WISP},
		{"type": "cast_when_drawn", "player": 0, "entity": deck[0], "card": H.WISP},
		{"type": "to_hand", "player": 0, "entity": deck[1], "card": H.WISP}]
	v._begin_batch({"events": evs, "snap": v.controller.game.snapshot, "hist": v.controller.game.history.size()})
	var counts := []
	for st in MatchView.steps(evs):
		v._step_apply(st)
		counts.append([st.k, pile.count])
	eq(counts, [["topdeck", 2], ["card", 1]], "one less at each one's step")
	v._end_batch()
	v.free()



## Item 29: a Battlecry minion the player put down (dropped high, over the opponent's half) and aimed stands in its
## board slot from the start: when the target is chosen it goes nowhere else (not back to the hand) through its play
## and summon, up to its aim.
func test_a_placed_battlecry_minion_stands_in_its_slot_before_its_battlecry() -> void:
	var v := _view({"hero": "HERO_08", "board": [{"card": "VAN_NEW1_019"}], "hand": ["VAN_CS2_189", H.WISP]}, [false, false],
		{"hero": "HERO_01", "board": [{"card": "VAN_CS2_179"}]})
	var archer: int = v.g.players[0].hand[0].id
	var foe: int = v.g.players[1].board[0].id
	var slot := Vector2(TableLayout.board_x(1, 2), TableLayout.OWN_BOARD_Y) + TableLayout.MINION / 2.0
	var a := {"type": "play", "player": 0, "entity": archer, "target": foe, "pos": 1, "choice": -1}
	v._sel = {"id": archer, "actions": [a], "pos": 1, "stage": "target"}  # dropped in slot 1, waiting for its target
	v._drag_home = [archer, Vector2(560, 560), 1.0, 0.0]  # (where the drag took it from: its place in the hand)
	v._refresh()
	check(v._home_of(archer).distance_to(slot) < 2.0, "waiting in its slot: %s" % v._home_of(archer))
	Anim.instant = false
	v._sel.target = foe
	v._advance()  # the target clicked: the batch plays (up to its first pause)
	v._refresh()
	check(v._home_of(archer).distance_to(slot) < 2.0, "still in its slot as its Battlecry comes: %s (the slot %s)" % [v._home_of(archer), slot])
	Anim.instant = true
	v.free()
