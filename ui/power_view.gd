class_name PowerView
extends EntityView
## Hero power button, weapon, secret or quest icon next to a hero.

enum Kind { POWER, WEAPON, SECRET, QUEST }

const QUEST_RING := Color("f08c00")  # a Quest's amber rim (both players see it, with its progress)

const SECRET_COLORS := {"MAGE": Color("9b4dff"), "HUNTER": Color("2fb344"), "PALADIN": Color("f2c230")}

var e: GameView.Ent  # the live entity
var g: GameView
## What the view shows: a copy taken by sync() (see MinionView.s).
var s: GameView.Ent
var _cost := 0
var _active := false
var kind := Kind.POWER
var face_down := false  # an enemy Secret: show "?" only
## A used hero power lies face down (it turns over when used and again when ready).
var face_down_used := false


static func make(ent: GameView.Ent, game: GameView, k: Kind, hide := false) -> PowerView:
	var v := PowerView.new()
	v.e = ent
	v.g = game
	v.kind = k
	v.face_down = hide
	v.entity_id = ent.id
	var sz := Vector2(36, 36) if k == Kind.SECRET else (Vector2(48, 48) if k == Kind.QUEST else Vector2(76, 76))
	v.custom_minimum_size = sz
	v.size = sz
	v.s = ent.copy()
	v._cost = game.cost(ent)
	v._active = ent.controller == game.current
	return v


func _process(delta: float) -> void:
	super(delta)
	_rise_to(delta, size / 2.0)


func _draw() -> void:
	var c := size / 2
	var r := size.x / 2 - 4
	if kind == Kind.POWER or kind == Kind.WEAPON:
		_token_shadow(Art.outline("circle", Rect2(c - Vector2(r + 3, r + 3), Vector2(r + 3, r + 3) * 2.0)), c)
	var gl := shown_glow()
	if outer_mark().a > 0.0:  # under the own glow: the glows are filled shapes
		var ro := r + MARK_OUT
		soft_glow(self, func(gr: float) -> PackedVector2Array: return Art.outline("circle", Rect2(c - Vector2(ro, ro) - Vector2(gr, gr), Vector2(ro, ro) * 2 + Vector2(gr, gr) * 2)), outer_mark())
	if gl.a > 0:
		soft_glow(self, func(gr: float) -> PackedVector2Array: return Art.outline("circle", Rect2(c - Vector2(r, r) - Vector2(gr, gr), Vector2(r, r) * 2 + Vector2(gr, gr) * 2)), gl)
	var cls: String = s.card().get("cardClass", "NEUTRAL")
	var art := Rect2(c - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72)
	match kind:
		Kind.SECRET:  # a round gem in the class's colour (the opponent sees it too, with a "?")
			var col: Color = SECRET_COLORS.get(cls, Color("7048e8"))
			draw_circle(c + Vector2(0, 2), r + 2, Color(0, 0, 0, 0.45))
			draw_circle(c, r + 1.5, Frames.GOLD.darkened(0.2))
			draw_circle(c, r - 0.5, col.darkened(0.4))
			draw_circle(c + Vector2(0, -r * 0.1), r * 0.8, col)
			draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.28, Color(1, 1, 1, 0.55))
			var font := ThemeDB.fallback_font
			draw_string_outline(font, Vector2(c.x - 5, c.y + 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 3, Color.BLACK)
			draw_string(font, Vector2(c.x - 5, c.y + 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		Kind.QUEST:  # the card's picture in an amber ring, its progress under it ("2/4")
			draw_circle(c + Vector2(0, 2), r + 3, Color(0, 0, 0, 0.45))
			draw_circle(c, r + 2, QUEST_RING.darkened(0.35))
			Art.paint_in(self, art, s.card_id, "circle")
			Frames.ring(self, Art.outline("circle", art), QUEST_RING, 3)
			var total := int(s.tags.get("QUEST_PROGRESS_TOTAL", 0))
			if total > 0:
				var text := "%d/%d" % [int(s.tags.get("QUEST_PROGRESS", 0)), total]
				var font := ThemeDB.fallback_font
				var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				var at := Vector2(c.x - w / 2.0, size.y - 3)  # on the ring's bottom (under it, it lay on the hero's portrait)
				draw_rect(Rect2(at + Vector2(-4, -12), Vector2(w + 8, 16)), Color(0, 0, 0, 0.65))
				draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color.BLACK)
				draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd8a8"))
		Kind.POWER:
			draw_circle(c, r + 3, Frames.GOLD.darkened(0.3))
			if face_down_used:  # the back: dark stone with the class crest
				draw_circle(c, r, Color("2a2118"))
				var cls_icon: String = cls if Icons.CLASSES.has(cls) else "NEUTRAL"
				Icons.paint(self, cls_icon, Rect2(c - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2))
				draw_circle(c, r, Color(0, 0, 0, 0.35))
				Frames.ring(self, Art.outline("circle", art), Frames.GOLD.darkened(0.4), 3)
			else:
				Art.paint_in(self, art, s.card_id, "circle")
				Tactile.light(self, Art.outline("circle", art), art)
				Frames.ring(self, Art.outline("circle", art), Frames.GOLD, 3)
				if not CardDb.passive_power(s.card_id):  # (a passive one cannot be used: no cost)
					Frames.mana(self, Vector2(c.x, 9), _cost, 11 * bump("cost"), cost_color())
		Kind.WEAPON:
			draw_circle(c, r + 3, Color("3b2f22"))
			if face_down_used:  # sheathed: not its owner's turn, it can't be used now
				draw_circle(c, r, Color("2a2118"))
				Sprites.draw(self, "sword", c, r * 0.55, PI / 4.0, Color(0.6, 0.55, 0.5))
				draw_circle(c, r, Color(0, 0, 0, 0.3))
				Frames.ring(self, Art.outline("circle", art), Frames.GOLD.darkened(0.45), 3)
				return
			Art.paint_in(self, art, s.card_id, "circle")
			Tactile.light(self, Art.outline("circle", art), art)
			var c0 := s.card()
			var legendary: bool = c0.get("rarity", "") == "LEGENDARY"  # (Kobolds & Catacombs: one per class) as a minion's
			Frames.ring(self, Art.outline("circle", art), Frames.GOLD if legendary else Color("8a7a5c"), 3)
			if legendary:
				Frames.crest_around(self, art.grow(2), 9, PI + PI / 6.0, TAU - PI / 6.0)
			Frames.attack(self, Vector2(12, size.y - 12), s.atk(), 12 * bump("atk"), Frames.stat_color(s.atk(), int(c0.get("attack", 0))))
			var dur := int(s.tags.get("DURABILITY", 0))
			Frames.shield(self, Vector2(size.x - 12, size.y - 12), dur, 11 * bump("hp"), Frames.durability_color(dur, c0), "durability")


## The Hero Power's cost against its card's: green when cheaper, red when dearer.
func cost_color() -> Color:
	return Frames.cost_color(_cost, int(s.card().get("cost", 0)))


## Turns the hero power over when it becomes used or ready again (a flip animation).
func sync() -> void:
	var b := s
	s = e.copy()
	if b and kind == Kind.WEAPON:
		if b.atk() != s.atk():
			pop("atk")
		if int(b.tags.get("DURABILITY", 0)) != int(s.tags.get("DURABILITY", 0)):
			pop("hp")
	var was := _cost
	_cost = g.cost(e)
	if b and kind == Kind.POWER and (was != _cost or b.card_id != s.card_id):
		pop("cost")  # a Hero Power made cheaper or dearer (Genn Greymane), or a new one: it lights up
		flash(Color(0.55, 1.0, 0.6) if _cost < was else (Color(1.0, 0.5, 0.45) if _cost > was else Color(1.0, 0.9, 0.45)))
	_active = e.controller == g.current
	queue_redraw()
	if kind == Kind.SECRET or kind == Kind.QUEST:
		return
	var used := e.has("USED") if kind == Kind.POWER else not _active  # a weapon turns over off its turn
	if used == face_down_used:
		return
	if Anim.instant or not is_inside_tree():
		face_down_used = used
		queue_redraw()
		return
	pivot_offset = size / 2.0
	var tw := create_tween()
	tw.tween_property(self, "scale:x", 0.0, Anim.d(0.14))
	tw.tween_callback(func():
		face_down_used = used
		queue_redraw())
	tw.tween_property(self, "scale:x", 1.0, Anim.d(0.14))
