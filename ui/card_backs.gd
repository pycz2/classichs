class_name CardBacks
extends RefCounted
## Card backs: three drawn in code and six painted ones (ui/backs/, tools/gen_card_backs.py) of no game in
## particular, and an expansion's own (ui/back_<era>.webp of a pack with versions: "era:<era>", offered in that
## era's versions and every later one). The player picks one in the settings; a pack with its own back (manifest
## `card_back`) shows that. Each is framed in code at any card size (deck piles, the opponent's hand, cards turning over).

const NAMES := ["arcane", "gold", "night", "hearth", "runes", "dragon", "grove", "forge", "tide"]
const LABELS := {"arcane": "Arcane", "gold": "Gold", "night": "Night", "hearth": "Hearth", "runes": "Runes",
	"dragon": "Dragon", "grove": "Grove", "forge": "Forge", "tide": "Tide"}
const DEFAULT := "arcane"
## The painted ones (preloaded: a texture first loaded while drawing shows white in the web build).
const PICTURES := {"hearth": preload("res://ui/backs/hearth.webp"), "runes": preload("res://ui/backs/runes.webp"),
	"dragon": preload("res://ui/backs/dragon.webp"), "grove": preload("res://ui/backs/grove.webp"),
	"forge": preload("res://ui/backs/forge.webp"), "tide": preload("res://ui/backs/tide.webp")}


## Pictures given at run time, by name (the deck niches page's own backs: "upload:own", from a file's bytes:
## set_picture()); drawn as they are, over the whole card (a picture brings its own frame).
static var extra := {}
static var _pack_tex: Texture2D
static var _pack_tex_of: Pack
static var _eras_of: Pack
static var _eras := {}  # "era:<era>" -> its picture, for _eras_of


## The expansions' backs a version offers (a version view; the active one by default): "era:<era>" of its era and
## of every era before it in its pack's versions that has a picture ui/back_<era>.webp, oldest first.
static func era_backs(p: Pack = null) -> Array:
	return _era_pictures(p if p else Packs.active()).keys()


static func _era_pictures(p: Pack) -> Dictionary:
	if p == _eras_of:
		return _eras
	_eras_of = p
	_eras = {}
	var own := (p.version_id if p.version_id != "" else p.default_version()) if p else ""
	for v in p.versions() if p else []:
		var era := str(v.get("era", "")) if v is Dictionary else ""
		if era != "" and not _eras.has("era:" + era) and p.has("ui/back_%s.webp" % era):
			_eras["era:" + era] = p.texture("ui/back_%s.webp" % era)
		if v is Dictionary and str(v.get("id", "")) == own:
			break
	return _eras


## A picture file's bytes (png, jpg or webp) as the back `name` (extra); false when they are none of these.
static func set_picture(name: String, bytes: PackedByteArray) -> bool:
	var img := Image.new()
	var head := bytes.slice(0, 12)
	var err := FAILED
	if head.slice(0, 4) == PackedByteArray([0x89, 0x50, 0x4E, 0x47]):
		err = img.load_png_from_buffer(bytes)
	elif head.slice(0, 2) == PackedByteArray([0xFF, 0xD8]):
		err = img.load_jpg_from_buffer(bytes)
	elif head.slice(8, 12).get_string_from_ascii() == "WEBP":
		err = img.load_webp_from_buffer(bytes)
	if err != OK:
		return false
	extra[name] = ImageTexture.create_from_image(img)
	return true


## Every back this client can show now: the drawn and painted ones, the active versions' expansions', the pack's own.
static func all() -> Array:
	return NAMES + era_backs() + (["pack"] if pack_texture() else [])


## A back's name for the settings; an expansion's is the set its era brought, as the pack names it.
static func label(back: String) -> String:
	if not back.begins_with("era:"):
		return TranslationServer.translate(LABELS.get(back, back))
	var p := Packs.active()
	var era := back.substr(4)
	var name := p.text(["sets", Versions.ERA_SETS.get(era, "")]) if p else ""
	return name if name != "" else era.capitalize()


## The back in use: the active pack's own ("pack"), else the one in the settings.
static func current() -> String:
	return shown(str(Settings.data.get("card_back", DEFAULT)))


## The back shown for a player's choice: the active pack's own ("pack"), else the choice when this version offers it,
## else the default (an expansion's out of its versions, one this client does not have, "").
static func shown(back: String) -> String:
	if pack_texture():
		return "pack"
	return back if NAMES.has(back) or era_backs().has(back) else DEFAULT


## The active pack's own card back picture (null when it has none).
static func pack_texture() -> Texture2D:
	var p := Packs.active()
	if _pack_tex_of != p:
		_pack_tex_of = p
		var f = p.manifest.get("card_back") if p else null
		_pack_tex = p.texture(f) if f is String else null
	return _pack_tex


## Draws the back in use (or the given one) into r.
static func draw(ci: CanvasItem, r: Rect2, back := "") -> void:
	if back == "":
		back = current()
	if extra.has(back):
		ci.draw_texture_rect(extra[back], r, false)
		return
	var k := r.size.x / 72.0  # the designs are made for a 72 px wide card
	var c := r.get_center()
	var pic: Texture2D = pack_texture() if back == "pack" else PICTURES.get(back, _era_pictures(Packs.active()).get(back))
	if pic:  # a picture (with its own painted rim) in a thin dark edge drawn over its corners
		ci.draw_texture_rect(pic, r.grow(-2 * k), false)
		ci.draw_style_box(Palette.raw_box(Color.TRANSPARENT, int(6 * k), Color("16110c"), maxi(2, int(2 * k))), r)
		return
	match back if LABELS.has(back) else DEFAULT:
		"arcane":
			_frame(ci, r, k, Color("3b2470"), Color("23154a"), Color("9b7be0"), Color("d8c8ff"))
			var star := PackedVector2Array()
			for i in 10:  # a star in a runed circle
				var a := -PI / 2.0 + i * TAU / 10.0
				star.append(c + Vector2(cos(a), sin(a)) * (16.0 if i % 2 == 0 else 7.0) * k)
			ci.draw_arc(c, 20 * k, 0, TAU, 40, Color("9b7be0"), 1.5 * k, true)
			ci.draw_arc(c, 23 * k, 0, TAU, 40, Color("9b7be0", 0.5), 1 * k, true)
			for i in 12:
				var a := i * TAU / 12.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 21.5 * k, 1.2 * k, Color("e5dbff"))
			ci.draw_colored_polygon(star, Color("d8c8ff"))
			ci.draw_circle(c, 3 * k, Color("ffffff"))
		"gold":
			_frame(ci, r, k, Color("c9a74a"), Color("8a6d2a"), Color("5a4210"), Color("fff1b8"))
			for i in 16:  # a sunburst
				var a := i * TAU / 16.0
				var d := Vector2(cos(a), sin(a))
				ci.draw_line(c + d * 10 * k, c + d * (20.0 if i % 2 == 0 else 15.0) * k, Color("fff1b8"), 2 * k, true)
			ci.draw_circle(c, 10 * k, Color("5a4210"))
			ci.draw_circle(c, 8 * k, Color("e8b830"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6) * k, c + Vector2(4, 0) * k, c + Vector2(0, 6) * k, c + Vector2(-4, 0) * k]), Color("fff1b8"))
		"night":
			_frame(ci, r, k, Color("15192e"), Color("0b0e1c"), Color("4a5578"), Color("aab4d6"))
			for i in range(1, 31):  # stars spread evenly (an R2 sequence), always in the same places
				var p := Vector2(fmod(i * 0.7548777, 1.0) - 0.5, fmod(i * 0.5698403, 1.0) - 0.5) * Vector2(46, 78)
				if p.length() > 17:  # not on the moon
					ci.draw_circle(c + p * k, (0.8 + (i % 3) * 0.4) * k, Color("dfe6ff", 0.8))
			ci.draw_circle(c, 13 * k, Color("f2eccf"))  # a crescent moon
			ci.draw_circle(c + Vector2(5, -3) * k, 11 * k, Color("0b0e1c"))


## The card's body, an inner panel and their two borders.
static func _frame(ci: CanvasItem, r: Rect2, k: float, body: Color, inner: Color, inner_edge: Color, edge: Color) -> void:
	ci.draw_style_box(Palette.raw_box(body, int(8 * k), edge, maxi(2, int(3 * k))), r)
	ci.draw_style_box(Palette.raw_box(inner, int(6 * k), inner_edge, maxi(1, int(2 * k))), r.grow(-8 * k))


## A small picture of a back, for the settings.
class Preview:
	extends Control
	var back := CardBacks.DEFAULT

	func _init() -> void:
		custom_minimum_size = Vector2(26, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		CardBacks.draw(self, Rect2(Vector2.ZERO, size), back)
