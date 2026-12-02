class_name SearchFx
extends ColorRect
## Searching for an opponent: a golden portal turning round the hero's portrait (search.gdshader), over the
## hero plate. found() closes it in with a flash. Its Reel is the roulette of names under it.

const SHADER := preload("res://ui/search.gdshader")
## Made-up names only (never a real player's): tag-like, so they read as tags and need no translation.
const NAMES := ["MurlocMum", "LeeroyJr", "CoinFlipper", "TopDeckTina", "NoCardsNoah", "ManaWyrmMike", "SirFacepalm",
	"OopsAllDragons", "HexMeHarder", "PyroPete", "TurnTimerTom", "MillMoth", "ChickenFeed", "ShieldSlamSam",
	"RattleDan", "ToastyLich", "SheepishMage", "BananaKing", "GnomeAlone", "WispWhisperer", "TauntTaunt",
	"FatigueFred", "LuckyCoin", "ArcaneMissy", "GreedyGoblin", "SecretSue", "MulliganMo", "FaceIsThePlace",
	"BoomBotBob", "GrumpyGolem", "OozeOrBust", "LilExorcist", "NorthshireNed", "RandomRandy", "CheapShotCharlie",
	"HoggerFan", "MoonfireMolly", "TwistingNether", "BigGameHanna", "LootHoarder"]

var found_t := 0.0  # 0 searching … 1 found


func _init() -> void:
	name = "SearchFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = SHADER


func _ready() -> void:
	material.set_shader_parameter("size", size)
	resized.connect(func(): material.set_shader_parameter("size", size))


## Where the portrait is in this rect (its centre and half size).
func around(center: Vector2, radii: Vector2) -> void:
	material.set_shader_parameter("center", center)
	material.set_shader_parameter("radii", radii)


## An opponent is found: the portal closes in on the portrait with a flash.
func found(seconds: float) -> void:
	if Anim.instant:
		found_t = 1.0
	else:
		create_tween().tween_property(self, "found_t", 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _process(_d: float) -> void:
	material.set_shader_parameter("found", found_t)


## The roulette: made-up names run down a window endlessly while the search goes on; stop_on() slows it
## quickly and stops it on the opponent's name.
class Reel:
	extends Control
	const ROW := 34.0
	const SPEED := 11.0  # rows a second
	var pos := 0.0  # the row in the window's middle (rows run down as it grows)
	var target := -1  # the row the opponent's name is on, once found
	var opponent := ""
	var left := 0.0  # seconds until it stops
	var _order := SearchFx.NAMES.duplicate()  # a new shuffle each search; the rows go round it

	func _init() -> void:
		name = "NameReel"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		_order.shuffle()

	func _process(d: float) -> void:
		if target < 0:
			pos += d * SPEED
		left = maxf(0.0, left - d)
		queue_redraw()

	## The name on a row: a made-up one, never the same twice in a row, or the opponent's on the target row.
	func name_at(i: int) -> String:
		if i == target:
			return opponent
		return _order[posmod(i, _order.size())]

	## Slows down quickly and stops on the opponent's name; returns the seconds it takes.
	func stop_on(who: String) -> float:
		opponent = who
		if Anim.instant:
			target = roundi(pos)
			pos = target
			return 0.0
		var dur := 1.5
		target = ceili(pos + SPEED * dur / 3.0)  # an ease-out cubic starts at the running speed: 3 * distance / time
		dur = 3.0 * (target - pos) / SPEED
		left = dur
		create_tween().tween_property(self, "pos", float(target), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return dur

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(Palette.box(Color(0.05, 0.03, 0.02, 0.92), 10, Color("a8863a"), 2), r)
		var f := get_theme_default_font()
		var mid := size.y / 2.0
		var first := floori(pos) - 2
		for i in range(first, first + 6):
			var y := mid + (pos - i) * ROW
			if absf(y - mid) > mid - 8:
				continue  # (the web's renderer does not clip a control's own drawing)
			var k := clampf(1.0 - absf(y - mid) / (size.y * 0.6), 0.0, 1.0)
			var fs := int(lerpf(16, 24, k))
			var s := name_at(i)
			var col := (Palette.SELECTED if i == target else Palette.TEXT)
			col.a = k
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2((size.x - w) / 2.0, y + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		for side in [0.0, 1.0]:  # gold pointers on both sides of the middle row
			var x := 10.0 if side == 0.0 else size.x - 10.0
			var dx := 9.0 if side == 0.0 else -9.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, mid - 8), Vector2(x + dx, mid), Vector2(x, mid + 8)]), Frames.GOLD)
