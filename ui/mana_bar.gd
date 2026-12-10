class_name ManaBar
extends Control
## Mana as crystals: full, spent, locked by Overload, this turn's only (the Coin's), not gained yet; the number beside
## them, all on a dark backing of its own (the own one stands in front of the hand: a card fanned over it never hides
## the number). The crystals are pictures (0.81: ui/icons/mana_<state>.webp, tools/gen_ui_sheets.py) drawn at the
## screen's real pixels (Icons.texture).

var mana := 0
var max_mana := 0
var locked := 0
## Overload owed: crystals locked next turn (shown as soon as the card is played).
var owed := 0
## Crystals the card under the mouse would spend: the top ones of the full crystals blink.
var preview := 0
var _t := 0.0
const LEFT := 64.0  # the first crystal's middle
const STEP := 18.0  # between the crystals
const GEM := 20  # a crystal picture's square (the crystal in it ~18 tall)


func _init() -> void:
	size = Vector2(LEFT + STEP * 9 + 14, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(m: int, mx: int, lock: int, next_lock := 0) -> void:
	if [m, mx, lock, next_lock] != [mana, max_mana, locked, owed]:
		mana = m
		max_mana = mx
		locked = lock
		owed = next_lock
		queue_redraw()


func _process(delta: float) -> void:
	if preview > 0 or owed > 0:
		_t += delta
		queue_redraw()


func set_preview(n: int) -> void:
	if n != preview:
		preview = n
		_t = 0.0
		queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_style_box(Palette.box(Color(0.07, 0.05, 0.035, 0.88), 13, Color("a8863a"), 2), Rect2(-8, 2, size.x + 8, 26))
	var s := "%d/%d" % [mana, max_mana]
	draw_string_outline(font, Vector2(0, 22), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color.BLACK)
	draw_string(font, Vector2(0, 22), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("dbe4ff"))
	for i in 10:
		var c := Vector2(LEFT + i * STEP, 15)
		if i >= max_mana:  # not gained yet (a faint empty setting), or this turn's only (the Coin's)
			_gem("mana_temp" if i < mana else "mana_slot", c, 1.0, 1.0 if i < mana else 0.3)
		elif i >= max_mana - locked:  # locked by Overload this turn
			_gem("mana_locked", c)
		elif i < mana and i >= mana - preview:  # would be spent: a gold crystal that pulses in size and glows
			var a := 0.5 + 0.5 * sin(_t * 8.0)
			draw_circle(c, 9.0 + 3.0 * a, Color(1, 0.85, 0.3, 0.12 + 0.1 * a), true, -1.0, true)
			_gem("mana_preview", c, 1.1 + 0.2 * a)
		else:
			_gem("mana_full" if i < mana else "mana_spent", c)
	var next_max := mini(10, max_mana + 1)
	for i in range(maxi(0, next_max - owed), next_max):  # locked next turn: small padlocks above, bobbing
		_gem("mana_owed", Vector2(LEFT + i * STEP, 15) + Vector2(0, -15 + 1.5 * sin(_t * 4.0 + i)), 0.6)


## A crystal's picture (ui/icons/<kind>.webp at the screen's real pixels), centred on c, k times its size.
func _gem(kind: String, c: Vector2, k := 1.0, alpha := 1.0) -> void:
	var side := GEM * k
	var tex := Icons.texture(kind, ceili(side) if k <= 1.0 else ceili(GEM * 1.3))  # (the pulse: one bigger picture shrunk)
	draw_texture_rect(tex, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(1, 1, 1, alpha))
