extends TestCase
## The effects showcase (showcase/showcase.gd, the owner's effects page): every effect of its catalog builds its table
## from the scenario and plays its steps as legal moves, on its own card or on one the page picks.


func _showcase() -> Node:
	var eras: Pack = Packs.all().filter(func(p): return p.id() == "hs-eras").front()
	Packs.set_active(eras)  # (the catalog's cards: every set up to Rise of Shadows; run.gd puts Classic back)
	var s: Node = load("res://showcase/showcase.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	return s


## Plays an effect at once: every step of its plan (the loop's restart is off).
func _play(s: Node, effect: String, card := "") -> void:
	s.start({"effect": effect, "card": card, "reduced": false, "loop": false, "n": ""})
	for p in s.plan.duplicate():
		p[1].call()


func test_every_effect_plays() -> void:
	var s := _showcase()
	check(s.order.size() >= 50, "the catalog: %d effects" % s.order.size())
	for id in s.order:
		_play(s, id)
		eq(s.error, "", id)
		var e: Dictionary = s.effects[id]
		if not e.has("node"):
			check(s.m != null and s.view != null, id + ": a table")
			check(CardDb.has(e.subject), id + ": its card " + e.subject)
	s.free()


func test_a_card_the_page_picks() -> void:
	var s := _showcase()
	_play(s, "death", "VAN_EX1_008")  # Argent Squire dies in place of the Wisp
	eq(s.subject, "VAN_EX1_008", "the page's card")
	eq(s.error, "", "it plays")
	_play(s, "death", "VAN_CS2_029")  # a spell can't die on the board: the effect's own card
	eq(s.subject, "VAN_CS2_231", "its own card")
	check(s.error.contains("VAN_CS2_029"), "says why: " + s.error)
	_play(s, "divine_shield", "")
	check(not Settings.data.reduced_fx, "full effects")
	s.start({"effect": "divine_shield", "card": "", "reduced": true, "loop": true, "n": "2"})
	check(Settings.data.reduced_fx, "Reduced effects asked")
	Settings.data.reduced_fx = false
	s.free()


func test_a_loop_starts_again_once() -> void:
	var s := _showcase()
	s.start({"effect": "attack_hero", "card": "", "reduced": false, "loop": true, "n": ""})
	var view: Node = s.view
	s.t0 -= 100000  # long past the hold: the steps, then one new start (it used to start again and again at once)
	s._process(0.0)
	check(s.view != view and s.plan.size() == 2, "started again, its step and hold to come: %d" % s.plan.size())
	s.free()


func test_the_hash_words() -> void:
	var r: Dictionary = load("res://showcase/showcase.gd").parse("#effect=spell_fire&card=VAN_CS2_029&reduced=1&loop=0&n=3")
	eq(r, {"effect": "spell_fire", "card": "VAN_CS2_029", "reduced": true, "loop": false, "n": "3"}, "parsed")
	eq(load("res://showcase/showcase.gd").parse("").effect, "", "nothing asked: the first effect")
