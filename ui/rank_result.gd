class_name RankResult
extends Control
## After a ranked game (a win or a loss), over the lobby: a big screen with the rank's emblem and its stars,
## the change played a star or a rank at a time (a won star drops in with a burst, a lost one shakes and breaks,
## the emblem turns over to the next rank, Legend glows). It comes after the victory/defeat screen (the game's
## `game_over` carries `rank` and `rank_before`); a click or a tap skips the animation, the next one closes it.

signal closed

const STEP := 0.55  # seconds a star takes
const STAR := 62.0  # a star's size

var result := ""  # the game's: "win", "loss" or "draw"
var before := {}  # {rank, stars} before the game ({} from an older server: no animation)
var after := {}  # {rank, stars, legend} after it
var shown := []  # [rank, stars] on the screen now
var done := false
var _emblem: ServerView.RankEmblem
var _name: Label
var _change: Label
var _hint: Label
var _tween: Tween
var _pop := -1  # the star being won or lost (-1: none)
var _won := true
var _pop_t := 0.0  # its animation, 0 … 1
var _flash := 0.0  # the emblem's light as the rank changes, 1 … 0
var _t := 0.0


## Opens over parent for a ranked game's game_over.
static func open(parent: Control, msg: Dictionary) -> RankResult:
	var r := RankResult.new()
	r.name = "RankResult"
	r.result = str(msg.get("result", ""))
	r.after = msg.rank
	r.before = msg.get("rank_before") if msg.get("rank_before") is Dictionary else {}
	parent.add_child(r)
	return r


## The way from one rank to another, a star or a rank at a time: [[rank, stars], …] from before to after.
## Up: the stars fill, then the next rank with none; down: the stars empty, then the rank below, full.
static func steps(b: Dictionary, a: Dictionary) -> Array:
	var r1 := int(a.get("rank", 25))
	var s1 := 0 if r1 == 0 else int(a.get("stars", 0))
	if b.is_empty():
		return [[r1, s1]]
	var r := int(b.get("rank", 25))
	var s := 0 if r == 0 else int(b.get("stars", 0))
	var out := [[r, s]]
	while (r != r1 or s != s1) and out.size() < 200:
		if r == r1:
			s += 1 if s1 > s else -1
		elif r1 < r:  # up (Legend is 0, the top)
			if s < ServerView.stars_needed(r):
				s += 1
			else:
				r -= 1
				s = 0
		elif s > 0:
			s -= 1
		else:
			r += 1
			s = ServerView.stars_needed(r)
		out.append([r, s])
	return out


## What happened, in words.
func change_text() -> String:
	var b := before if not before.is_empty() else after
	var rb := int(b.get("rank", 25))
	var ra := int(after.get("rank", 25))
	if ra == 0 and rb != 0:
		return tr("Legend!")
	if ra != rb:
		return tr("Rank up!") if ra < rb else tr("Rank lost")
	var sb := int(b.get("stars", 0))
	var sa := int(after.get("stars", 0))
	if sa == sb or ra == 0:
		return tr("Your rank stays")
	return tr("A star won") if sa > sb else tr("A star lost")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.0, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var title := _line({"win": tr("Victory!"), "loss": tr("Defeat"), "draw": tr("Draw")}.get(result, ""), 46, Palette.ATTACK, 36)
	title.name = "Title"
	_change = _line(change_text(), 30, Palette.SELECTED, 104)
	_change.name = "Change"
	_change.modulate.a = 0.0
	_emblem = ServerView.RankEmblem.new()
	_emblem.name = "Emblem"
	_emblem.size = Vector2(250, 250)
	_emblem.position = Vector2(640 - 125, 170)
	_emblem.pivot_offset = _emblem.size / 2.0
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_emblem)
	_name = _line("", 30, Palette.TEXT, 432)
	_name.name = "RankName"
	_hint = _line(tr("Click or tap to continue"), 20, Palette.MUTED, 640)
	_hint.modulate.a = 0.0
	var st := steps(before, after)
	_show(st[0])
	if Anim.instant or st.size() < 2:
		_finish()
		return
	_tween = create_tween()
	_tween.tween_interval(0.8)
	for i in range(1, st.size()):
		var was: Array = st[i - 1]
		var now: Array = st[i]
		if now[0] != was[0]:  # the emblem turns over to the next rank
			_tween.tween_property(_emblem, "scale:x", 0.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_tween.tween_callback(func():
				_show(now)
				_flash = 1.0
				Sound.play("secret" if now[0] < was[0] else "hit_big"))
			_tween.tween_property(_emblem, "scale:x", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_tween.tween_property(self, "_flash", 0.0, 0.45)
		else:  # a star won or lost
			var won: bool = now[1] > was[1]
			_tween.tween_callback(func():
				_won = won
				_pop = now[1] - 1 if won else was[1] - 1
				_show(now if won else was)
				Sound.play("heal" if won else "shield"))
			_tween.tween_property(self, "_pop_t", 1.0, STEP).from(0.0)
			_tween.tween_callback(func():
				_pop = -1
				_show(now))
		_tween.tween_interval(0.12)
	_tween.tween_callback(_finish)


func _line(text: String, font_size: int, col: Color, y: float) -> Label:
	var l := Palette.label(text, font_size, col)
	l.position = Vector2(0, y)
	l.size = Vector2(1280, font_size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


## Puts a rank and its stars on the screen.
func _show(rs: Array) -> void:
	shown = rs
	var r := {"rank": rs[0], "stars": rs[1]}
	if rs[0] == 0:
		r["legend"] = after.get("legend") if int(after.get("rank", 25)) == 0 else null
	_emblem.rank = r
	_emblem.queue_redraw()
	var n := ServerView.rank_name(rs[0]) if rs[0] != 0 else ""
	var place := int(r.legend) if r.get("legend") is float or r.get("legend") is int else 0
	_name.text = (tr("Legend") + (" %d" % place if place > 0 else "")) if rs[0] == 0 else tr("Rank %d") % rs[0] + (" · " + n if n != "" else "")
	queue_redraw()


func _finish() -> void:
	if _tween:
		_tween.kill()
	_pop = -1
	_flash = 0.0
	_emblem.scale = Vector2.ONE
	_show(steps({}, after)[0])
	done = true
	if Anim.instant:
		_change.modulate.a = 1.0
		_hint.modulate.a = 1.0
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(_change, "modulate:a", 1.0, 0.3)
	tw.tween_property(_hint, "modulate:a", 1.0, 0.6).set_delay(0.4)


func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed) and not (ev is InputEventScreenTouch and ev.pressed):
		return
	accept_event()
	if not done:
		_finish()  # the first click skips the animation
		return
	closed.emit()
	queue_free()


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	var c := _emblem.position + _emblem.size / 2.0
	if shown.is_empty():
		return
	if shown[0] == 0:  # Legend: a slow orange glow behind the emblem
		for i in 5:
			draw_circle(c, 150 + i * 12 + sin(_t * 2.0) * 6, Color(1, 0.6, 0.1, 0.07))
	if _flash > 0.0:
		for i in 6:
			draw_circle(c, 135 + i * 16 * (2.0 - _flash), Color(1, 0.85, 0.4, 0.12 * _flash))
	if shown[0] == 0:
		return
	var need := ServerView.stars_needed(shown[0])
	var x0 := 640 - (need * (STAR + 10) - 10) / 2.0
	for i in need:
		var sc := Vector2(x0 + i * (STAR + 10) + STAR / 2.0, 530)
		var full: bool = i < shown[1]
		var sz := STAR
		if i == _pop and _won:  # it drops in, big, with a ring of light
			var k := ease(_pop_t, 0.3)
			sz = STAR * lerpf(2.4, 1.0, k)
			draw_arc(sc, STAR * (0.5 + 1.4 * _pop_t), 0, TAU, 40, Color(1, 0.9, 0.5, 1.0 - _pop_t), 5, true)
			for j in 8:
				var a := TAU * j / 8.0 + 0.3
				draw_line(sc + Vector2.from_angle(a) * STAR * (0.4 + _pop_t), sc + Vector2.from_angle(a) * STAR * (0.6 + 1.3 * _pop_t),
					Color(1, 0.85, 0.4, 1.0 - _pop_t), 3, true)
		elif i == _pop:  # it shakes, cracks and shrinks away, the empty place under it
			Icons.paint(self, "star_empty", Rect2(sc - Vector2(STAR, STAR) / 2.0, Vector2(STAR, STAR)))
			sz = STAR * (1.0 - ease(_pop_t, 2.0))
			sc += Vector2(sin(_t * 70.0), cos(_t * 55.0)) * 5.0 * (1.0 - _pop_t)
			for j in 6:
				var a := TAU * j / 6.0
				draw_line(sc + Vector2.from_angle(a) * STAR * 0.2, sc + Vector2.from_angle(a) * STAR * (0.3 + _pop_t), Color(0.9, 0.2, 0.1, 1.0 - _pop_t), 3, true)
		Icons.paint(self, "star_full" if full or i == _pop else "star_empty", Rect2(sc - Vector2(sz, sz) / 2.0, Vector2(sz, sz)))
