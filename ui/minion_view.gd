class_name MinionView
extends EntityView
## A minion on the board: an oval portrait with its attack gem and health drop,
## and animated marks for its effects (Taunt, Divine Shield, Windfury, Stealth,
## Frozen, sleep, triggers, Deathrattle, auras, Enrage, Spell Damage, Silence).

const SIZE := Vector2(96, 116)
const OVAL := Rect2(Vector2(12, 8), Vector2(72, 92))
const SLEEP_Z := Color("69f07a")  # a sleeping minion's green z's (as in the original)

var e: GameView.Ent  # the live entity
var g: GameView
## What the view shows: a copy taken by sync() (the table syncs its views when an
## animation reaches the moment of the change, e.g. the hit, not before).
var s: GameView.Ent
var _current := -1
var _t := 0.0


static func make(ent: GameView.Ent, game: GameView) -> MinionView:
	var v := MinionView.new()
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
		if b.atk() != s.atk():
			pop("atk")
		if b.health() != s.health():
			pop("hp")
	_current = g.current
	queue_redraw()


func _animated() -> bool:
	var h := Rules.hooks(s.art())
	return glow.a > 0.0 or s.silenced or s.spellpower() > 0 or s.has("ELUSIVE") or s.has("FOE_SPELLPROOF") or s.has("WINDFURY") or s.has("STEALTH") or _sleeping() \
		or (not s.silenced and h.has("on"))


func _sleeping() -> bool:
	return s.has("EXHAUSTED") and not s.has("CHARGE") and not s.has("RUSH") and s.controller == _current  # (Rush: it may attack minions)


func _process(delta: float) -> void:
	super(delta)
	_show_arcane(s != null and s.spellpower() > 0 and not s.silenced)
	frost = set_frost(self, frost, s != null and s.has("FROZEN"), _frost_material(), FROST_AREA)
	_put_wards()
	_rise_to(delta, OVAL.get_center())
	if s and _animated():
		_t += delta
		queue_redraw()


const FROST_SHADER := preload("res://ui/frost.gdshader")
const FROST_AREA := Rect2(Vector2(10, 6), Vector2(76, 96))  # the oval and a little around it
static var _frost_mat: ShaderMaterial  # one for all: each minion's seed and progress are its rect's colour
## The ice over a Frozen minion (frost.gdshader), null when it is not frozen.
var frost: ColorRect


static func _frost_material() -> ShaderMaterial:
	if _frost_mat == null:
		_frost_mat = ShaderMaterial.new()
		_frost_mat.shader = FROST_SHADER
		_frost_mat.set_shader_parameter("size", FROST_AREA.size)
		_frost_mat.set_shader_parameter("center", OVAL.get_center() - FROST_AREA.position)
		_frost_mat.set_shader_parameter("radii", OVAL.size / 2.0)
		_frost_mat.set_shader_parameter("hole_a", Vector3(16 - FROST_AREA.position.x, 98 - FROST_AREA.position.y, 16))  # the gems stay clear
		_frost_mat.set_shader_parameter("hole_b", Vector3(80 - FROST_AREA.position.x, 98 - FROST_AREA.position.y, 16))
	return _frost_mat


## Frozen: ice crystals spread over the portrait in area of view v (and melt away when it thaws); returns
## the frost now on it (cur when nothing changes, null once it melts).
static func set_frost(v: Control, cur: ColorRect, on: bool, mat: ShaderMaterial, area: Rect2) -> ColorRect:
	if on == (cur != null):
		return cur
	var slow := not Anim.instant and v.is_inside_tree()
	if not on:
		if slow:
			var tw := cur.create_tween()
			tw.tween_property(cur, "color:a", 0.0, Anim.d(0.4))
			tw.tween_callback(cur.queue_free)
		else:
			cur.queue_free()
		return null
	var r := ColorRect.new()
	r.name = "Frost"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = area.position
	r.size = area.size
	r.material = mat
	r.color = Color(randf(), 1, 1, 0.0 if slow else 1.0)
	r.set_meta("at", area.position)  # (it rises with a lifted token)
	v.add_child(r)
	if slow:
		r.create_tween().tween_property(r, "color:a", 1.0, Anim.d(0.45)).set_trans(Tween.TRANS_SINE)
	return r


const ARCANE_SHADER := preload("res://ui/arcane.gdshader")
const ARCANE_PAD := 16.0  # the sparkles drift this far out of the view
static var _arcane_mat: ShaderMaterial  # one for all: each minion's seed is its rect's colour
var _arcane: ColorRect


## Spell Damage: an arcane glow and sparkles around the portrait (arcane.gdshader).
func _show_arcane(on: bool) -> void:
	if on == (_arcane != null):
		return
	if not on:
		_arcane.queue_free()
		_arcane = null
		return
	if _arcane_mat == null:
		_arcane_mat = ShaderMaterial.new()
		_arcane_mat.shader = ARCANE_SHADER
		_arcane_mat.set_shader_parameter("size", SIZE + Vector2.ONE * ARCANE_PAD * 2.0)
		_arcane_mat.set_shader_parameter("center", OVAL.get_center() + Vector2.ONE * ARCANE_PAD)
		_arcane_mat.set_shader_parameter("radii", OVAL.size / 2.0)
	_arcane = ColorRect.new()
	_arcane.name = "Arcane"
	_arcane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arcane.position = -Vector2.ONE * ARCANE_PAD
	_arcane.size = SIZE + Vector2.ONE * ARCANE_PAD * 2.0
	_arcane.color = Color(randf(), 1, 1, 1)
	_arcane.material = _arcane_mat
	_arcane.set_meta("at", _arcane.position)
	add_child(_arcane)


const GEMS := [Vector3(16, 98, 16), Vector3(80, 98, 16)]  # the stat gems, left clear of the looks over the portrait
## Its looks (Wards), null when it has none: Divine Shield, Immune, Enrage, an aura, Dormant.
var shield: ColorRect
var immune: ColorRect
var enrage: ColorRect
var aura: ColorRect
var amber: ColorRect


func _put_wards() -> void:
	if s == null:
		return
	var fx := Tactile.fx()
	shield = Wards.put(self, shield, fx and s.has("DIVINE_SHIELD"), Wards.SHIELD, OVAL, false, GEMS, not s.has("DIVINE_SHIELD") and not s.silenced)
	immune = Wards.put(self, immune, fx and s.has("IMMUNE") and not s.has("UNTOUCHABLE"), Wards.IMMUNE, OVAL, false, GEMS)
	enrage = Wards.put(self, enrage, fx and enraged(), Wards.ENRAGE, OVAL, false, GEMS)
	aura = Wards.put(self, aura, fx and has_aura(), Wards.AURA, OVAL, false, [], false, aura_color())
	amber = Wards.put(self, amber, fx and s.has("UNTOUCHABLE"), Wards.AMBER, OVAL, false, GEMS, not s.has("UNTOUCHABLE") and not s.silenced)


## Enrage is on: its card's Enrage (an effect while damaged) and it is damaged, not silenced.
func enraged() -> bool:
	return not s.silenced and s.damage > 0 and KeywordTips.keywords_of(s.card_id).has("ENRAGED")


## It gives others an ongoing effect (the engine's aura hooks, or a cost aura of an AURA card), not silenced; Enrage's
## own aura (on itself while damaged) is not one.
func has_aura() -> bool:
	if s.silenced:
		return false
	var h := Rules.hooks(s.art())
	return (h.has("aura") or (h.has("cost_mod") and s.card().get("mechanics", []).has("AURA"))) \
		and not KeywordTips.keywords_of(s.card_id).has("ENRAGED")  # (asked every frame: the cheap checks first)


## An aura's ripples: its class's colour, a warm gold for a neutral minion.
func aura_color() -> Color:
	var cls: String = s.card().get("cardClass", "NEUTRAL")
	return Color(1.0, 0.8, 0.5) if cls == "NEUTRAL" else Palette.of_class(cls).lightened(0.35)


func _draw() -> void:
	var c := s.card()
	var h := Rules.hooks(s.art())
	var oval := Art.outline("oval", OVAL)
	var center := OVAL.get_center()
	_token_shadow(Art.outline("oval", OVAL.grow(2)), center)
	var gl := shown_glow()
	if gl.a > 0.0:  # always outside everything else on it
		var taunt := s.has("TAUNT")
		var reach := _reach()
		if outer_mark().a > 0.0:  # under the own glow: the glows are filled shapes
			soft_glow(self, func(gr: float) -> PackedVector2Array:
				return _scaled(taunt_shield(), center, 1.0 + (gr + MARK_OUT) / 44.0) if taunt else Art.outline("oval", OVAL.grow(reach + MARK_OUT + gr)), outer_mark())
		soft_glow(self, func(gr: float) -> PackedVector2Array:
			return _scaled(taunt_shield(), center, 1.0 + gr / 44.0) if taunt else Art.outline("oval", OVAL.grow(reach + gr)), gl)
	if s.has("WINDFURY"):
		_wind(false)  # the half of the swirl behind the card
	if s.has("TAUNT"):  # a stone and iron shield behind the portrait
		if not Sprites.draw(self, "taunt_shield", TAUNT_RECT.get_center(), TAUNT_RECT.size.x):
			var shield := taunt_shield()
			draw_colored_polygon(shield, Color("7d7f7d"))
			Frames.ring(self, shield, Color("3b3d3b"), 3)
	draw_colored_polygon(Art.outline("oval", OVAL.grow(3)), Color("2a2118"))
	Art.paint_in(self, OVAL, s.art(), "oval")
	Tactile.light(self, oval, OVAL)
	if s.silenced:
		draw_colored_polygon(oval, Color(0.45, 0.35, 0.5, 0.18))
	if s.has("STEALTH"):  # drifting smoke: two layers of noise moving apart; the portrait shows faintly
		var uv := _oval_uv(oval)
		draw_colored_polygon(oval, Color(0.1, 0.09, 0.16, 0.3))
		draw_colored_polygon(oval, Color(0.62, 0.58, 0.75, 0.5), _shift(uv, Vector2(_t * 0.05, _t * 0.02)), _smoke())
		draw_colored_polygon(oval, Color(0.4, 0.38, 0.52, 0.4), _shift(uv, Vector2(-_t * 0.03, 0.4 + _t * 0.04)), _smoke())
	if s.has("ELUSIVE") or s.has("FOE_SPELLPROOF"):  # a shimmering golden haze: spells and hero powers can't pick it (the enemy's: Shimmering Courser)
		var uv := _oval_uv(oval)
		draw_colored_polygon(oval, Color(1.0, 0.85, 0.3, 0.28 + 0.08 * sin(_t * 2.5)), _shift(uv, Vector2(_t * 0.06, -_t * 0.03)), _smoke())
		draw_colored_polygon(oval, Color(1.0, 0.95, 0.6, 0.18), _shift(uv, Vector2(-_t * 0.04, 0.5 + _t * 0.05)), _smoke())
		Frames.ring(self, Art.outline("oval", OVAL.grow(1)), Color(1.0, 0.85, 0.35, 0.55 + 0.3 * sin(_t * 3.0)), 2.5)
	var edge := Frames.GOLD if c.get("rarity", "") == "LEGENDARY" else Color("8a7a5c")
	Frames.ring(self, oval, edge, 3)
	if s.silenced:
		_silence_ribbons()
	if c.get("rarity", "") == "LEGENDARY":
		Frames.crest_around(self, OVAL.grow(2), 15, PI + PI / 6.0, TAU - PI / 6.0)  # around the top quarter of the oval
	var still := not Tactile.fx()  # Reduced effects: the looks drawn still (else Wards' shaders)
	if s.has("UNTOUCHABLE"):  # Dormant: sealed in dark amber, its numbers dimmed
		_dormant(oval, center, still)
		return
	if still:
		_still_wards()
	if s.has("WINDFURY"):
		_wind(true)  # the half of the swirl in front of the card
	var marks := marks()
	for i in marks.size():
		_draw_icon(marks[i], Vector2(48 + (i - (marks.size() - 1) / 2.0) * 18, 98))
	if _sleeping():
		var font := ThemeDB.fallback_font
		for i in 3:
			var ph := fmod(_t * 0.6 + i / 3.0, 1.0)
			var p := Vector2(60 + ph * 16, 50 - ph * 40)
			var fs := 12 + i * 3
			draw_string_outline(font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 1.0 - ph))
			draw_string(font, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(SLEEP_Z, 1.0 - ph))
	var base_atk := int(c.get("attack", 0))
	var base_hp := int(c.get("health", 0))
	Frames.attack(self, Vector2(16, 98), s.atk(), 15 * bump("atk"), Frames.BUFFED if s.atk() > base_atk else Color.WHITE)
	var hp_color := Color.WHITE
	if s.damage > 0:
		hp_color = Frames.DAMAGED
	elif s.max_health() > base_hp:
		hp_color = Frames.BUFFED
	Frames.health(self, Vector2(80, 98), s.health(), 15 * bump("hp"), hp_color)


## The small status marks under the portrait, left to right.
func marks() -> Array:
	var h := {} if s.silenced else Rules.hooks(s.art())
	var out := []
	if h.has("deathrattle") or given_hooks(s).any(func(x): return x.has("deathrattle")):  # its card's, or given to it
		out.append("deathrattle")
	if s.has("LIFESTEAL"):  # (Knights of the Frozen Throne; Frost Lich Jaina's aura too)
		out.append("lifesteal")
	var c := s.card()
	var text = c.get("text", {})
	var poisonous: bool = s.has("POISONOUS") or c.get("mechanics", []).has("POISONOUS") \
		or (text is Dictionary and str(text.get("enUS", "")).contains("Destroy any minion damaged by this minion"))  # (Classic's words)
	var on: Array = h.get("on", [])
	if not s.silenced and poisonous:
		out.append("poison")
	elif on.any(func(ev): return ev != "hero_power"):
		out.append("trigger")
	if on.has("hero_power"):  # Inspire: it acts after its hero's Hero Power
		out.append("inspire")
	if s.silenced:
		out.append("silenced")
	if hidden_effects(s):
		out.append("enchant")
	return out


## The looks drawn still (Reduced effects): Enrage's red rim, an aura's faint ring, Immune's silver-blue ward, Divine
## Shield's golden bubble.
func _still_wards() -> void:
	if enraged():
		Frames.ring(self, Art.outline("oval", OVAL.grow(-2)), Color(0.95, 0.2, 0.12, 0.7), 3)
	if has_aura():
		Frames.ring(self, Art.outline("oval", OVAL.grow(9)), Color(aura_color(), 0.45), 2)
	if s.has("IMMUNE"):
		var halo := Art.outline("oval", OVAL.grow(9))
		draw_colored_polygon(halo, Color(0.75, 0.88, 1.0, 0.1))
		Frames.ring(self, halo, Color(0.8, 0.9, 1.0, 0.85), 2.5)
	if s.has("DIVINE_SHIELD"):
		draw_colored_polygon(Art.outline("oval", OVAL.grow(4)), Color(1, 0.86, 0.3, 0.2))
		Frames.ring(self, Art.outline("oval", OVAL.grow(4)), Color(1, 0.88, 0.4, 0.9), 3)


## A Dormant minion (Sherazin's seed, Nether Portal, Prince Taldaram…): sealed in dark amber (Wards; still: a dark amber
## tint), its numbers dimmed, its word under it.
func _dormant(oval: PackedVector2Array, center: Vector2, still: bool) -> void:
	if still:
		draw_colored_polygon(oval, Color(0.3, 0.13, 0.02, 0.5))
		Frames.ring(self, Art.outline("oval", OVAL.grow(-1)), Color(0.95, 0.6, 0.2, 0.6), 2)
	for g in [[Vector2(16, 98), s.atk(), true], [Vector2(80, 98), s.health(), false]]:
		if g[2]:
			Frames.attack(self, g[0], g[1], 15, Color(0.8, 0.76, 0.7))
		else:
			Frames.health(self, g[0], g[1], 15, Color(0.8, 0.76, 0.7))
	var font := ThemeDB.fallback_font
	var word := KeywordTips.name_of("UNTOUCHABLE")
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var at := Vector2(center.x - w / 2.0, OVAL.end.y + 24)  # (under its gems)
	draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.8, 0.5))


## Where the Taunt shield picture goes (behind the oval, a little wider and longer).
const TAUNT_RECT := Rect2(Vector2(2, 1), Vector2(92, 114))


## The Taunt shield's outline (for the glow and when there is no picture): a flat
## top, straight sides, then curving in to a point under the portrait.
static func taunt_shield() -> PackedVector2Array:
	var r := TAUNT_RECT
	var out := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	var side := r.position.y + r.size.y * 0.42
	for i in 13:  # the right side down to the point, then the left side up
		var t := i / 12.0
		out.append(Vector2(lerpf(r.end.x, r.get_center().x, t * t), lerpf(side, r.end.y, sin(t * PI / 2.0))))
	for i in range(11, -1, -1):
		var t := i / 12.0
		out.append(Vector2(lerpf(r.position.x, r.get_center().x, t * t), lerpf(side, r.end.y, sin(t * PI / 2.0))))
	return out


static func _scaled(pts: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * k)
	return out


## How far out of the oval the effects on it reach (the glow starts there).
func _reach() -> float:
	if s.has("IMMUNE"):
		return 12.0
	if has_aura():
		return 9.0
	if s.has("DIVINE_SHIELD"):
		return 6.0
	return 3.0


## Silence: glowing magenta ribbons wound around the portrait, slowly turning.
func _silence_ribbons() -> void:
	var c := OVAL.get_center()
	for k in 3:  # three soft wisps sweeping across the portrait at different slants
		var tilt := Transform2D(-0.6 + k * 0.55 + 0.12 * sin(_t * 0.8 + k * 2.0), Vector2.ZERO)
		var rx := 46.0 - k * 4.0
		var ry := 20.0 + k * 6.0
		var start := _t * (0.7 + 0.15 * k) + k * 2.1
		var pts := PackedVector2Array()
		var n := 22
		for i in n:  # about half an ellipse, wavering a little
			var a := start + i * 0.15
			var wob := 1.0 + 0.06 * sin(a * 3.0 + _t * 2.0)
			pts.append(c + tilt * Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
		for i in n - 1:  # thin at both ends, widest in the middle
			var f := sin(PI * i / float(n - 1))
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.2, 0.7, 0.25 * f), 10.0 * f + 1.0, true)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.45, 0.85, 0.65 * f), 4.0 * f + 0.5, true)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.9, 0.98, 0.95 * f), 1.5 * f + 0.3, true)


## Windfury: two gusts on a tilted orbit (like a planet's, at 45 degrees), passing
## behind the card and in front of it.
func _wind(front: bool) -> void:
	var c := OVAL.get_center()
	var tilt := Transform2D(-PI / 4.0, Vector2.ZERO)
	for k in 2:
		for i in 9:
			var a0 := _t * 2.5 + k * PI + i * 0.12
			var a1 := a0 + 0.13
			if (sin(a0) > 0.0) != front:  # the lower half of the orbit is nearer the viewer
				continue
			var p0 := c + tilt * Vector2(cos(a0) * 54, sin(a0) * 18)
			var p1 := c + tilt * Vector2(cos(a1) * 54, sin(a1) * 18)
			var depth := 0.6 + 0.4 * sin(a0)
			draw_line(p0, p1, Color(0.88, 0.96, 1.0, (0.15 + i * 0.09) * depth), 2.0 + 2.5 * depth, true)


## Texture coordinates for a shape: its bounding box mapped to 0..1.
static func _oval_uv(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append((p - OVAL.position) / OVAL.size)
	return out


static func _shift(uv: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in uv:
		out.append(p + by)
	return out


static var _smoke_tex: NoiseTexture2D


## A soft seamless noise for the Stealth smoke (made once).
static func _smoke() -> Texture2D:
	if _smoke_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_PERLIN
		n.frequency = 0.012
		n.fractal_octaves = 4
		_smoke_tex = NoiseTexture2D.new()
		_smoke_tex.width = 128
		_smoke_tex.height = 128
		_smoke_tex.seamless = true
		_smoke_tex.noise = n
	return _smoke_tex


## Small status marks under the portrait (vector: the font has no symbol glyphs).
func _draw_icon(kind: String, at: Vector2) -> void:
	var w: float = {"trigger": 9.0, "poison": 14.0}.get(kind, 16.0)
	var bob := bump("mark") if kind in ["trigger", "poison", "inspire"] else 1.0 + 0.08 * sin(_t * 4.0)  # still; they pop when they go off
	if Sprites.draw(self, kind, at + Vector2(0, -1), w * bob):
		return
	var pulse := bump("mark") if kind in ["trigger", "poison", "inspire"] else 1.0 + 0.12 * sin(_t * 4.0)
	draw_set_transform(at, 0.0, Vector2(1.4, 1.4) * pulse)
	var c := Vector2.ZERO
	match kind:
		"deathrattle":
			draw_circle(c, 6, Color.BLACK)
			draw_circle(c, 5, Color("f1f3f5"))
			draw_circle(c + Vector2(-2, -1), 1.4, Color.BLACK)
			draw_circle(c + Vector2(2, -1), 1.4, Color.BLACK)
		"trigger":
			var bolt := PackedVector2Array([c + Vector2(1, -7), c + Vector2(-4, 1), c + Vector2(0, 1), c + Vector2(-1, 7), c + Vector2(4, -1), c + Vector2(0, -1)])
			draw_colored_polygon(bolt, Color("ffd43b"))
			draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color.BLACK, 1.0)
		"lifesteal":  # a red drop: the damage it deals heals its hero
			var drop := PackedVector2Array([c + Vector2(0, -7)])
			for i in 13:
				var ang := PI * i / 12.0
				drop.append(c + Vector2(cos(ang) * 4.5, 1.5 + sin(ang) * 4.5) * Vector2(-1, 1))
			draw_colored_polygon(drop, Color("e03131"))
			draw_polyline(drop + PackedVector2Array([drop[0]]), Color.BLACK, 1.0)
			draw_circle(c + Vector2(-1.5, 1.5), 1.2, Color(1, 1, 1, 0.7))
		"silenced":
			draw_arc(c, 5, 0, TAU, 16, Color("ff6b6b"), 2.0)
			draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), Color("ff6b6b"), 2.0)
		"inspire":  # a Hero Power's round gold-rimmed emblem with a spark in it, lit from the upper left
			draw_circle(c, 6, Color.BLACK)
			draw_circle(c, 5.2, Color("e0b040"))
			draw_circle(c, 4.0, Color("1d3f8a"))
			draw_circle(c + Vector2(-1.2, -1.4), 2.2, Color(0.45, 0.65, 1.0, 0.45))
			var r := 3.4
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(0.8, -0.8), c + Vector2(r, 0), c + Vector2(0.8, 0.8),
				c + Vector2(0, r), c + Vector2(-0.8, 0.8), c + Vector2(-r, 0), c + Vector2(-0.8, -0.8)]), Color("fff3bf"))
			draw_arc(c, 5.2, PI * 1.05, PI * 1.6, 8, Color(1, 0.97, 0.85, 0.8), 1.0, true)
		"enchant":  # a violet rune: something cast on it acts later (Corruption…)
			draw_circle(c, 6, Color.BLACK)
			draw_circle(c, 5, Color("7048e8"))
			var r := 4.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(1.1, -1.1), c + Vector2(r, 0), c + Vector2(1.1, 1.1),
				c + Vector2(0, r), c + Vector2(-1.1, 1.1), c + Vector2(-r, 0), c + Vector2(-1.1, -1.1)]), Color("f3f0ff"))
	draw_set_transform(Vector2.ZERO)


## Something cast on the minion acts later and shows nowhere else (Corruption, Shadow Madness…):
## an enchantment with hooks. (Buffs show in its numbers, keywords in their looks.)
## (A given Deathrattle alone shows as the skull.)
static func hidden_effects(m: GameView.Ent) -> bool:
	return not m.silenced and m.enchantments.any(func(x): return x is Dictionary and x.has("hooks") and Rules.hooks(str(x.hooks)).keys() != ["deathrattle"])


## The hook sets its enchantments gave it (a Deathrattle: Soul of the Forest, Ancestral Spirit; a copy of a minion's own
## Deathrattle: `{deathrattle: card}`; a fused Magnetic minion's), as the engine's summaries. (Silence takes them away.)
static func given_hooks(m: GameView.Ent) -> Array:
	var out := []
	for x in m.enchantments:
		if x is Dictionary and x.has("hooks"):
			out.append(Rules.hooks(str(x.hooks)))
		elif x is Dictionary and x.has("deathrattle"):
			out.append({"deathrattle": true})
	return out
