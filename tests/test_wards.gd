extends TestCase
## The looks of what guards or drives a minion or a hero (ui/wards.gd): Divine Shield's bubble (it pops with the hit
## that takes it), Immune's ward, Enrage's glow, an aura's ripples, Dormant's amber (it cracks off on awakening); with
## Reduced effects none of them (the views draw them still). And the marks under a minion: a given Deathrattle shows
## the skull, Inspire its own mark.

const YETI := "VAN_CS2_182"
const SQUIRE := "VAN_EX1_008"  # Argent Squire 1/1, Divine Shield
const AMANI := "VAN_EX1_393"  # Amani Berserker: Enrage +3 Attack
const RAID_LEADER := "VAN_CS2_122"  # your other minions have +1 Attack
const ANCESTRAL := "VAN_CS2_038"  # Ancestral Spirit: give a minion "Deathrattle: resummon this minion"
const SOUL := "VAN_EX1_158"  # Soul of the Forest: your minions get "Deathrattle: summon a 2/2 Treant"
const SILENCE := "VAN_EX1_332"
const MOONFIRE := "VAN_CS2_008"  # 1 damage


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _teardown() -> void:
	Settings.data.reduced_fx = false


func _view(p0: Dictionary, p1 := {"hero": "HERO_01"}) -> MatchView:
	var v := MatchView.new()
	root().add_child(v)
	v.bind(H.scene(p0, p1))
	return v


## Player 0 does a (an action), and the table plays its steps (without waiting).
func _act(v: MatchView, a: Dictionary) -> void:
	var m := v.controller
	a.player = 0
	var r := m._apply(a)
	check(r.ok, "acted: %s" % [a])
	v._begin_batch({"events": r.events, "snap": m.game.snapshot, "hist": m.game.history.size()})
	for st in MatchView.steps(r.events):
		v._step_apply(st)
	v._end_batch()


func _play(v: MatchView, card_id: String, target := -1) -> void:
	var card: GameView.Ent = v.g.players[0].hand.filter(func(e): return e.card_id == card_id)[0]
	_act(v, {"type": "play", "entity": card.id, "target": target, "pos": v.g.players[0].board.size() if card.is_minion() else -1, "choice": -1})


func _mv(v: MatchView, player: int, i := 0) -> MinionView:
	return v._views[v.g.players[player].board[i].id]


func test_divine_shield_is_a_bubble_that_pops_with_the_hit() -> void:
	var v := _view({"hero": "HERO_08", "board": [YETI]}, {"hero": "HERO_01", "board": [SQUIRE]})
	var mv := _mv(v, 1)
	mv._process(0.0)
	check(mv.shield != null and mv.shield.name == "Shield", "a shielded minion has its bubble")
	eq(mv.shield.material, Wards.material(Wards.SHIELD, MinionView.OVAL, false, MinionView.GEMS), "one material for every minion")
	var yeti := _mv(v, 0)
	yeti._process(0.0)
	eq(yeti.shield, null, "no bubble without the shield")
	_act(v, {"type": "attack", "attacker": v.g.players[0].board[0].id, "defender": v.g.players[1].board[0].id})
	eq(mv.s.has("DIVINE_SHIELD"), false, "the hit took the shield")
	mv._process(0.0)
	eq(mv.breaks, 1, "the bubble popped")
	eq(mv.shield, null, "and went")
	v.free()


func test_a_silenced_shield_goes_without_a_pop() -> void:
	var v := _view({"hero": "HERO_06", "hand": [SILENCE]}, {"hero": "HERO_01", "board": [SQUIRE]})
	var mv := _mv(v, 1)
	mv._process(0.0)
	_play(v, SILENCE, v.g.players[1].board[0].id)
	mv._process(0.0)
	eq([mv.shield, mv.breaks], [null, 0], "silenced: it fades, no pop")
	v.free()


func test_immune_shows_on_a_minion_and_a_hero() -> void:
	var v := _view({"hero": "HERO_08", "board": [YETI]})
	var mv := _mv(v, 0)
	var hv: HeroView = v._views[v.g.hero(0).id]
	mv.s.tags["IMMUNE"] = true
	hv.s.tags["IMMUNE"] = true
	mv._process(0.0)
	hv._process(0.0)
	check(mv.immune != null and hv.immune != null, "both warded")
	check(mv.immune.material != hv.immune.material, "the hero's ward fits its arch")
	mv.s.tags.erase("IMMUNE")
	hv.s.tags.erase("IMMUNE")
	mv._process(0.0)
	hv._process(0.0)
	eq([mv.immune, hv.immune, mv.breaks], [null, null, 0], "it goes (no pop)")
	v.free()


func test_a_hero_with_a_shield_has_its_bubble() -> void:
	var v := _view({"hero": "HERO_08"})
	var hv: HeroView = v._views[v.g.hero(0).id]
	hv.s.tags["DIVINE_SHIELD"] = true
	hv._process(0.0)
	check(hv.shield != null, "a hero's bubble")
	hv.s.tags.erase("DIVINE_SHIELD")
	hv._process(0.0)
	eq([hv.shield, hv.breaks], [null, 1], "popped")
	v.free()


func test_enrage_glows_while_damaged() -> void:
	var v := _view({"hero": "HERO_06", "hand": [MOONFIRE, MOONFIRE], "board": [AMANI, YETI]})
	var amani := _mv(v, 0, 0)
	var yeti := _mv(v, 0, 1)
	amani._process(0.0)
	eq(amani.enrage, null, "undamaged: no glow")
	_play(v, MOONFIRE, v.g.players[0].board[0].id)
	_play(v, MOONFIRE, v.g.players[0].board[1].id)
	amani._process(0.0)
	yeti._process(0.0)
	eq(amani.s.atk(), 5, "the engine's Enrage is on")
	check(amani.enrage != null, "damaged with Enrage: it glows")
	eq(yeti.enrage, null, "damaged without Enrage: no glow")
	eq(amani.aura, null, "Enrage is no aura")
	amani.s.damage = 0
	amani._process(0.0)
	eq(amani.enrage, null, "healed: it goes")
	v.free()


func test_an_aura_ripples_until_silenced() -> void:
	var v := _view({"hero": "HERO_06", "hand": [SILENCE], "board": [RAID_LEADER, YETI]})
	var leader := _mv(v, 0, 0)
	var yeti := _mv(v, 0, 1)
	leader._process(0.0)
	yeti._process(0.0)
	check(leader.aura != null and leader.aura.show_behind_parent, "an aura: ripples on the board under it")
	eq(yeti.aura, null, "no aura, no ripples")
	_play(v, SILENCE, v.g.players[0].board[0].id)
	leader._process(0.0)
	eq(leader.aura, null, "silenced: it goes")
	v.free()


func test_dormant_is_sealed_in_amber_that_cracks_off() -> void:
	var v := _view({"hero": "HERO_08", "board": [YETI]})
	var mv := _mv(v, 0)
	mv.s.tags["UNTOUCHABLE"] = true
	mv._process(0.0)
	check(mv.amber != null, "Dormant: amber over it")
	mv.s.tags.erase("UNTOUCHABLE")
	mv._process(0.0)
	eq([mv.amber, mv.breaks], [null, 1], "awakened: the amber cracked off")
	v.free()


func test_reduced_effects_draw_the_looks_still() -> void:
	Settings.data.reduced_fx = true
	var v := _view({"hero": "HERO_08"}, {"hero": "HERO_01", "board": [SQUIRE, RAID_LEADER]})  # (the other side's: no glow, not asleep)
	var mv := _mv(v, 1)
	var hv: HeroView = v._views[v.g.hero(0).id]
	hv.s.tags["IMMUNE"] = true
	mv.s.tags["IMMUNE"] = true
	mv._process(0.0)
	hv._process(0.0)
	_mv(v, 1, 1)._process(0.0)
	eq([mv.shield, mv.immune, hv.immune, _mv(v, 1, 1).aura], [null, null, null, null], "no shaders")
	check(not mv._animated(), "the still looks are not redrawn every frame")
	var before := GameView.Ent.new()
	before.tags = {"DIVINE_SHIELD": true}
	check(TableFx.kinds(before, GameView.Ent.new()).has("pop"), "a lost shield pops as a plain burst")
	Settings.data.reduced_fx = false
	check(not TableFx.kinds(before, GameView.Ent.new()).has("pop"), "(with the shaders the bubble itself breaks)")
	mv._process(0.0)
	check(mv.shield != null, "turned on again: the bubble")
	v.free()


func test_a_given_deathrattle_shows_the_skull_until_silenced() -> void:
	var v := _view({"hero": "HERO_07", "hand": [ANCESTRAL, SOUL, SILENCE], "mana": 10, "board": [YETI, YETI]})
	var a := _mv(v, 0, 0)
	var b := _mv(v, 0, 1)
	check(not a.marks().has("deathrattle"), "a Yeti has none")
	_play(v, ANCESTRAL, v.g.players[0].board[0].id)
	check(a.marks().has("deathrattle"), "Ancestral Spirit gives the skull: %s" % [a.marks()])
	check(not a.marks().has("enchant"), "(not the rune of a hidden effect)")
	_play(v, SOUL)
	check(b.marks().has("deathrattle"), "Soul of the Forest gives every minion the skull")
	_play(v, SILENCE, v.g.players[0].board[0].id)
	check(not a.marks().has("deathrattle"), "silenced: the skull goes")
	b.s.enchantments = [{"deathrattle": "VAN_EX1_556"}]  # a copy of a minion's own Deathrattle (Unearthed Raptor)
	check(b.marks().has("deathrattle"), "a copied Deathrattle shows the skull")
	v.free()


func test_inspire_has_its_own_mark() -> void:
	var v := _view({"hero": "HERO_08", "board": [YETI]})
	var mv := _mv(v, 0)
	var was := Rules.hooks(YETI)
	Rules._hooks[YETI] = {"on": ["hero_power"]}  # (what the engine says of an Inspire minion: it acts on its Hero Power)
	eq(mv.marks(), ["inspire"], "Inspire's mark, not the trigger's")
	Rules._hooks[YETI] = {"on": ["hero_power", "turn_end"]}
	eq(mv.marks(), ["trigger", "inspire"], "with another trigger: both")
	mv.s.silenced = true
	check(not mv.marks().has("inspire"), "silenced: it goes")
	Rules._hooks[YETI] = was
	v.free()


func test_shadowform_veils_the_hero() -> void:
	var v := _view({"hero": "HERO_09", "hand": ["VAN_EX1_625"]})
	var hv: HeroView = v._views[v.g.hero(0).id]
	var other: HeroView = v._views[v.g.hero(1).id]
	hv._process(0.0)
	eq(hv.shadow, null, "not before")
	_play(v, "VAN_EX1_625")
	hv._process(0.0)
	other._process(0.0)
	check(hv.shadow != null, "in Shadowform: the violet veil")
	eq(other.shadow, null, "not on the other hero")
	v.free()
