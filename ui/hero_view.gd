class_name HeroView
extends EntityView
## A hero portrait with health, armor and attack.

const SIZE := Vector2(130, 130)

var e: GameView.Ent  # the live entity
var g: GameView
## What the view shows: a copy taken by sync() (see MinionView.s).
var s: GameView.Ent
## The player's hero art (a hero skin, Looks; "" = none): shown while the hero is the one it is a skin of.
var skin := ""


static func make(ent: GameView.Ent, game: GameView) -> HeroView:
	var v := HeroView.new()
	v.e = ent
	v.g = game
	v.entity_id = ent.id
	v.custom_minimum_size = SIZE
	v.size = SIZE
	v.sync()
	return v


func sync() -> void:
	var b := s
	s = e.copy()
	if b:
		if b.health() != s.health():
			pop("hp")
		if int(b.tags.get("ARMOR", 0)) != int(s.tags.get("ARMOR", 0)):
			pop("armor")
		if b.atk() != s.atk():
			pop("atk")
	queue_redraw()


## The attack it shows: its copy's (a batch's steps change it, as health and armor), not the live game's.
func shown_atk() -> int:
	return s.atk()


const PORTRAIT := Rect2(Vector2(10, 6), SIZE - Vector2(20, 14))
const FROST_AREA := Rect2(Vector2(8, 4), SIZE - Vector2(16, 10))
static var _frost_mat: ShaderMaterial
## The ice over a Frozen hero (frost.gdshader, MinionView.set_frost), null when it is not frozen.
var frost: ColorRect


static func _frost_material() -> ShaderMaterial:
	if _frost_mat == null:
		var o := FROST_AREA.position
		_frost_mat = ShaderMaterial.new()
		_frost_mat.shader = MinionView.FROST_SHADER
		_frost_mat.set_shader_parameter("size", FROST_AREA.size)
		_frost_mat.set_shader_parameter("arch", 1.0)
		_frost_mat.set_shader_parameter("center", PORTRAIT.get_center() - o)
		_frost_mat.set_shader_parameter("radii", Vector2(PORTRAIT.size.x / 2.0, PORTRAIT.size.x * 0.3))  # (Art.outline's arch)
		_frost_mat.set_shader_parameter("box", Vector4(PORTRAIT.position.x - o.x, PORTRAIT.position.y - o.y, PORTRAIT.end.x - o.x, PORTRAIT.end.y - o.y))
		_frost_mat.set_shader_parameter("hole_a", Vector3(112 - o.x, 108 - o.y, 19))  # the gems stay clear
		_frost_mat.set_shader_parameter("hole_b", Vector3(18 - o.x, 108 - o.y, 19))
		_frost_mat.set_shader_parameter("cell", 15.0)
	return _frost_mat


func _process(delta: float) -> void:
	super(delta)
	frost = MinionView.set_frost(self, frost, s != null and s.has("FROZEN"), _frost_material(), FROST_AREA)
	if s != null:
		var fx := Tactile.fx()
		shield = Wards.put(self, shield, fx and s.has("DIVINE_SHIELD"), Wards.SHIELD, PORTRAIT, true, GEMS, not s.has("DIVINE_SHIELD"))
		immune = Wards.put(self, immune, fx and s.has("IMMUNE"), Wards.IMMUNE, PORTRAIT, true, GEMS)
		shadow = Wards.put(self, shadow, fx and shadowform(), Wards.SHADOW, PORTRAIT, true, GEMS)
	_rise_to(delta, PORTRAIT.get_center())


const GEMS := [Vector3(112, 108, 19), Vector3(18, 108, 19), Vector3(112, 70, 15)]  # health, attack, armor: left clear
## Its looks (Wards), null when it has none: Divine Shield (a pack may give a hero one), Immune, Shadowform.
var shield: ColorRect
var immune: ColorRect
var shadow: ColorRect


## Its player is in Shadowform: the engine gave its Hero Power Mind Spike or Mind Shatter (Shadowform's spell sets it;
## nothing else marks it).
func shadowform() -> bool:
	var p = g.players[s.controller] if s.controller >= 0 and s.controller < g.players.size() else null
	return p != null and p.hero_power != null and str(p.hero_power.card_id).begins_with("EX1_625t")


func _draw() -> void:
	var r := PORTRAIT
	var cls: String = Decks.card_class(s.card_id) if Decks.heroes().values().has(s.card_id) else s.card().get("cardClass", "NEUTRAL")
	var outline := Art.outline("arch", r)
	_token_shadow(Art.outline("arch", r.grow(5)), r.get_center())
	var gl := shown_glow()
	if outer_mark().a > 0.0:  # under the own glow: the glows are filled shapes
		soft_glow(self, func(gr: float) -> PackedVector2Array: return Art.outline("arch", r.grow(MARK_OUT + gr * 1.3)), outer_mark())
	if gl.a > 0.0:  # drawn twice: a hero's light must stand out on the dark table
		for i in (2 if glow.a > 0.0 else 1):
			soft_glow(self, func(gr: float) -> PackedVector2Array: return Art.outline("arch", r.grow(1.0 + gr * 1.3)), gl)
	draw_colored_polygon(Art.outline("arch", r.grow(5)), Frames.GOLD.darkened(0.3))
	draw_colored_polygon(Art.outline("arch", r.grow(2)), Palette.of_class(cls).darkened(0.3))
	Art.paint_in(self, r, Looks.skin_of(s.card_id, skin), "arch", "hero")
	Tactile.light(self, outline, r)
	Frames.ring(self, outline, Frames.GOLD, 3)
	if not Tactile.fx():  # Reduced effects: the looks drawn still (else Wards' shaders)
		if shadowform():
			draw_colored_polygon(outline, Color(0.16, 0.05, 0.24, 0.42))
		if s.has("IMMUNE"):
			Frames.ring(self, Art.outline("arch", r.grow(6)), Color(0.8, 0.9, 1.0, 0.85), 3)
		if s.has("DIVINE_SHIELD"):
			draw_colored_polygon(Art.outline("arch", r.grow(3)), Color(1, 0.86, 0.3, 0.2))
			Frames.ring(self, Art.outline("arch", r.grow(3)), Color(1, 0.88, 0.4, 0.9), 3)
	if s.has("ELUSIVE"):  # spells and hero powers can't pick it (Kobold Monk): a golden haze, as on an Elusive minion
		draw_colored_polygon(outline, Color(1.0, 0.85, 0.3, 0.22))
		Frames.ring(self, Art.outline("arch", r.grow(1)), Color(1.0, 0.85, 0.35, 0.8), 2.5)
	_class_badge(cls)
	Frames.health(self, Vector2(112, 108), s.health(), 18 * bump("hp"), Frames.DAMAGED if s.damage > 0 else Color.WHITE)
	if int(s.tags.get("ARMOR", 0)) > 0:
		Frames.shield(self, Vector2(112, 70), int(s.tags.ARMOR), 15 * bump("armor"))
	var atk := shown_atk()
	if atk > 0:
		Frames.attack(self, Vector2(18, 108), atk, 18 * bump("atk"))


## The class crest under the portrait, in a round badge of the class's colour (gold rim, a soft shadow, lit from the
## upper left), so it stands out from the picture.
func _class_badge(cls: String) -> void:
	var c := Vector2(SIZE.x / 2.0, SIZE.y - 14.0)
	var col := Palette.of_class(cls)
	draw_circle(c + Vector2(1, 2), 16.5, Color(0, 0, 0, 0.35))
	draw_circle(c, 16.0, Frames.GOLD.darkened(0.25))
	draw_circle(c, 14.5, col.darkened(0.35))
	draw_circle(c + Vector2(-2, -2), 11.5, Color(col.lightened(0.12), 0.55))  # (the lamp's side a little lighter)
	draw_arc(c, 15.2, 0, TAU, 40, Frames.GOLD.lightened(0.15), 1.2, true)
	Icons.paint(self, cls if Icons.CLASSES.has(cls) else "NEUTRAL", Rect2(c - Vector2(11, 11), Vector2(22, 22)))
