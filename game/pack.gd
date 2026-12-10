class_name Pack
extends RefCounted
## One game pack (a .cardpack zip, docs/packs/format.md). Its files are read from its unpacked folder
## (user://packs/<content hash>/, Packs.unpacked_dir; desktop and Android) or straight from the zip through the
## zip's own directory, read once (the web, and a pack not unpacked yet): a file costs one seek either way.
## Packs (game/packs.gd) keeps the list.

## Where it came from: "builtin" (res://packs), "imported" (a file), "downloaded" (a server), "p2p".
var origin := "builtin"
var path := ""
var manifest := {}
## Bytes of the .cardpack file.
var size := 0
## The server a downloaded pack came from ("" for others).
var server := ""
## The version this is a view of (docs/packs/format.md §13; "" = the pack itself): version_view().
var version_id := ""
## A game's media extension packs installed on this device (docs/packs/format.md §14; Packs keeps it): their pictures,
## sounds, music, voice and ui/ looks are this pack's too (read, has, find, sets). A version view uses its pack's.
var extensions: Array = []
var _era := ""  # a version view: its version's era (an extension's `looks` of it)
var _media: Array = []  # media() of a version view, made from _media_of
var _media_of = null
var _whole: Pack  # the pack a version view is of (it reads its files)
var _dir := ""  # the unpacked folder the files are read from ("" = the zip)
var _zip: FileAccess  # the .cardpack, open while files are read from it
var _entries := {}  # path in the zip -> [its local header's offset, compressed size, size, method, CRC-32]
var _files := {}  # path -> its stored path (no directory entries; a version view's own files are in versions/<id>/)
var _json := {}  # path -> parsed value (cached)
var _content_hash := ""
var _rules_hash := ""
var _twice := false  # a file is in the zip twice

const MIB := 1024 * 1024
## docs/packs/format.md, "Size limits".
const LIMITS := {"pack": 1024 * MIB, "unpacked": 2048 * MIB, "files": 50000, "file": 16 * MIB, "image": 2 * MIB}
const TOP_FILES := ["manifest.json", "rules.json", "cards.json", "tutorial.json", "README.md", "CREDITS.md", "LICENSE.txt"]
const DIRS := ["scripts", "locales", "layout", "decks", "missions", "ui", "art", "sounds", "music", "voice"]
const PRESENTATION := ["fx", "sounds", "voice"]
const IMAGE_EXT := ["png", "jpg", "jpeg", "webp"]
const AUDIO_EXT := ["opus", "ogg", "wav", "mp3"]
## The list of an unpacked folder's files, written last (a folder without it is no unpacked pack). No pack path
## starts with a dot, so it never is one of the pack's files.
const INDEX := ".index.json"
## The folders a media extension may have (docs/packs/format.md §14).
const MEDIA_DIRS := ["art", "sounds", "music", "voice", "ui"]

static var _segment := RegEx.create_from_string("^[A-Za-z0-9_][A-Za-z0-9_.-]*$")
static var _id_re := RegEx.create_from_string("^[a-z0-9][a-z0-9._-]{0,63}$")


## The pack in a file, or null when it is not a readable zip with a manifest. folder_: its unpacked folder (Packs);
## a folder that is not whole is passed over for the zip.
static func open(p_path: String, p_origin := "builtin", folder_ := "") -> Pack:
	var p := Pack.new()
	p.path = p_path
	p.origin = p_origin
	var f := FileAccess.open(p_path, FileAccess.READ)
	p.size = f.get_length() if f else 0
	f = null
	if not (folder_ != "" and p.use_dir(folder_)) and not p._open_zip():
		return null
	var m = p.json("manifest.json")
	if not m is Dictionary:
		p.close()
		return null
	p.manifest = m
	var links = m.get("files", {})  # each picture, sound and font kept once: a path -> the file with the same bytes
	for l in links if links is Dictionary else {}:
		if p._files.has(str(links[l])) and not p._files.has(str(l)):
			p._files[str(l)] = p._files[str(links[l])]
	return p


## Reads the files from an unpacked folder from now on (its INDEX lists them); false when it is none.
func use_dir(at: String) -> bool:
	var idx = JSON.parse_string(FileAccess.get_file_as_string(at + "/" + INDEX)) if FileAccess.file_exists(at + "/" + INDEX) else null
	if not idx is Dictionary or not idx.get("files") is Array:
		return false
	_dir = at
	_zip = null
	if _files.is_empty():
		for f in idx.files:
			_files[str(f)] = str(f)
	return true


## The unpacked folder the files are read from ("" = the zip).
func folder() -> String:
	return whole()._dir


## The zip's central directory, read once.
func _open_zip() -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var entries := Pack.zip_entries(f)
	if entries.is_empty():
		return false
	_zip = f
	_entries = entries
	if _files.is_empty():
		for name: String in entries:
			if name.ends_with("/twice"):
				_twice = true
			else:
				_files[name] = name
	return true


## The files of a zip: {path: [local header offset, compressed size, size, method, CRC-32]}; {} when it is none
## (zip64 is not taken, as in the rules engine). A path in the zip twice comes again as "<path>/twice"; directory
## entries are left out.
static func zip_entries(f: FileAccess) -> Dictionary:
	var n := f.get_length()
	var from := maxi(0, n - 22 - 65535)
	f.seek(from)
	var tail := f.get_buffer(n - from)
	var eocd := -1
	for i in range(tail.size() - 22, -1, -1):
		if tail.decode_u32(i) == 0x06054b50:
			eocd = i
			break
	if eocd < 0:
		return {}
	f.seek(tail.decode_u32(eocd + 16))
	var d := f.get_buffer(tail.decode_u32(eocd + 12))
	var out := {}
	var at := 0
	for i in tail.decode_u16(eocd + 10):
		if at + 46 > d.size() or d.decode_u32(at) != 0x02014b50:
			return {}
		var len := d.decode_u16(at + 28)
		var name := d.slice(at + 46, at + 46 + len).get_string_from_utf8()
		if not name.ends_with("/"):  # (no directory entries)
			out[name + ("/twice" if out.has(name) else "")] = [d.decode_u32(at + 42), d.decode_u32(at + 20),
				d.decode_u32(at + 24), d.decode_u16(at + 10), d.decode_u32(at + 16)]
		at += 46 + len + d.decode_u16(at + 30) + d.decode_u16(at + 32)
	return out


## One file of a zip by its entry (zip_entries): one seek; empty when it can't be read.
static func zip_read(f: FileAccess, e: Array) -> PackedByteArray:
	f.seek(e[0])
	var head := f.get_buffer(30)
	if head.size() < 30 or head.decode_u32(0) != 0x04034b50:
		return PackedByteArray()
	f.seek(e[0] + 30 + head.decode_u16(26) + head.decode_u16(28))
	var data := f.get_buffer(e[1])
	if e[3] == 0:
		return data
	if e[3] != 8 or e[2] == 0:
		return PackedByteArray()
	# the raw deflate data as a gzip stream (the zip has its CRC-32 and size): Godot inflates that
	var gz := PackedByteArray([0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 0xff])
	gz.append_array(data)
	var end := PackedByteArray()
	end.resize(8)
	end.encode_u32(0, e[4])
	end.encode_u32(4, e[2])
	gz.append_array(end)
	return gz.decompress(e[2], FileAccess.COMPRESSION_GZIP)


func close() -> void:
	if _whole == null:  # (a version view reads its pack's files)
		_zip = null


## The versions of a pack with versions (manifest `versions`: [{id, build, patch, date, era, name, formats,
## rules_hash}], oldest first); [] for a one-version pack. A version view lists its pack's.
func versions() -> Array:
	var v = manifest.get("versions", [])
	return v if v is Array else []


## The version a client without a choice plays: the manifest's `default_version` ("" for a one-version pack).
func default_version() -> String:
	return str(manifest.get("default_version", "")) if not versions().is_empty() else ""


## One version of the pack as a pack of its own (format.md §13): its rules files, texts and decks come from
## versions/<id>/, the pictures, sounds and music from the shared top (its era's ui/ pictures from where the
## version's `files` names them); rules_hash() is that version's. Null when the
## pack has no such version.
func version_view(vid: String) -> Pack:
	if _whole:
		return _whole.version_view(vid)
	var v: Dictionary = {}
	for x in versions():
		if x is Dictionary and str(x.get("id", "")) == vid:
			v = x
	if v.is_empty():
		return null
	var p := Pack.new()
	p.origin = origin
	p.path = path
	p.size = size
	p.server = server
	p.version_id = vid
	p._whole = self
	var dir := "versions/%s/" % vid
	for f: String in _files:
		if f.begins_with(dir):
			p._files[f.trim_prefix(dir)] = f
		elif not f.begins_with("versions/") and not is_version_file(f):
			p._files[f] = f
	var look = v.get("files", {})  # its era's look: path in the view -> the shared file stored once
	for f in look if look is Dictionary else {}:
		if _files.has(str(look[f])):
			p._files[str(f)] = _files[str(look[f])]
	p.manifest = manifest.duplicate(true)
	p.manifest.rules_hash = str(v.get("rules_hash", ""))
	p._era = str(v.get("era", ""))
	return p


## The whole pack of a version view (itself for a pack).
func whole() -> Pack:
	return _whole if _whole else self


## A file each version of a pack has of its own (format.md §13); the others are shared.
static func is_version_file(f: String) -> bool:
	return f in ["rules.json", "cards.json", "tutorial.json"] or ["scripts/", "missions/", "locales/", "layout/", "decks/"].any(
		func(d: String): return f.begins_with(d))


func id() -> String:
	return str(manifest.get("id", ""))


func version() -> String:
	return str(manifest.get("version", ""))


## The rules hash the manifest gives (the build writes it; problems() checks it).
func rules_hash() -> String:
	return str(manifest.get("rules_hash", ""))


func builtin() -> bool:
	return origin == "builtin"


func has(file: String) -> bool:
	return not _from(file).is_empty()


## A media extension pack (manifest `kind` "media", docs/packs/format.md §14): pictures, sounds, music, voice and ui/
## looks for the game `extends_id()`, no rules.
func is_media() -> bool:
	return str(manifest.get("kind", "")) == "media"


## The game a media extension is for ("" for a game).
func extends_id() -> String:
	return str(manifest.get("extends", "")) if is_media() else ""


## The extensions this pack (a version view: its version) reads from: its pack's, but those whose `versions` range
## leaves the version out.
func media() -> Array:
	var all: Array = whole().extensions
	if version_id == "":
		return all
	if is_same(_media_of, all):
		return _media
	var ids: Array = versions().map(func(v): return str(v.get("id", "")) if v is Dictionary else "")
	var at := ids.find(version_id)
	_media_of = all  # (Packs gives a pack a new list when its extensions change)
	_media = all.filter(func(e: Pack):
		var r = e.manifest.get("versions")
		if not r is Dictionary or at < 0:
			return true
		var lo := ids.find(str(r.get("from", "")))
		var hi := ids.find(str(r.get("to", "")))
		return (lo < 0 or lo <= at) and (hi < 0 or at <= hi))
	return _media


## Where a file of this pack is: [pack, its path there] ([] when nowhere): a version's own look or its era's from the
## first extension that has it ("": the version has none), else the pack's own file, else the first extension's
## (docs/packs/format.md §14; the same as tools/pack.py with_media).
func _from(file: String) -> Array:
	var exts := media()
	if _era != "":
		for e: Pack in exts:
			var looks = e.manifest.get("looks", {})
			for key in [version_id, _era]:
				var look = looks.get(key) if looks is Dictionary else null
				if look is Dictionary and look.has(file) and (str(look[file]) == "" or e._files.has(str(look[file]))):
					return [e, str(look[file])] if str(look[file]) != "" else []
	if _files.has(file):
		return [self, file]
	for e: Pack in exts:
		if e._files.has(file):
			return [e, file]
	return []


## Drops what was read through the extensions (Packs calls it when they change).
func media_changed() -> void:
	_json = {}


## Whether a set ("art", "sound", "music") of this pack can be used here: a local set (made from the
## builder's own folder, tools/pack.py --art-set) only when its files came along.
func set_usable(kind: String, s: Dictionary) -> bool:
	if not s.get("local", false) or builtin():
		return true
	var top: String = {"art": "art", "sound": "sounds", "music": "music"}.get(kind, kind)
	var prefix := "%s/%s/" % [top, str(s.get("id", ""))]
	return ([self] + media()).any(func(p: Pack): return p._files.keys().any(func(f: String): return f.begins_with(prefix)))


func files() -> Array:
	var out := _files.keys()
	out.sort()  # code point order = UTF-8 byte order (format.md, "Hashes")
	return out


## A file of the pack or of its media extensions (_from).
func read(file: String) -> PackedByteArray:
	var at := _from(file)
	return at[0]._read_own(at[1]) if not at.is_empty() else PackedByteArray()


## A file of this pack's own (a version view: its pack's, by the stored path).
func _read_own(file: String) -> PackedByteArray:
	return whole()._stored(_files[file]) if _files.has(file) else PackedByteArray()


## A file by its stored path: from the unpacked folder (a folder that lost it: the zip from then on), else the zip.
func _stored(at: String) -> PackedByteArray:
	if _dir != "":
		var b := FileAccess.get_file_as_bytes(_dir + "/" + at)
		if not b.is_empty() or FileAccess.get_open_error() == OK:
			return b
		push_warning("%s: %s is missing in the unpacked folder: the pack is read from its zip" % [path, at])
		_dir = ""
	if _zip == null and not _open_zip():
		return PackedByteArray()
	return Pack.zip_read(_zip, _entries.get(at, [0, 0, 0, -1, 0]))


## A JSON file of the pack (parsed once; null when missing or broken).
func json(file: String) -> Variant:
	if not _json.has(file):
		var j := JSON.new()
		var bytes := read(file)
		_json[file] = j.data if not bytes.is_empty() and j.parse(bytes.get_string_from_utf8()) == OK else null
	return _json[file]


func rules() -> Dictionary:
	var r = json("rules.json")
	return r if r is Dictionary else {}


func cards() -> Array:
	var c = json("cards.json")
	return c if c is Array else []


## locales/<lang>.json ({} when the pack has no such language).
func locale(lang: String) -> Dictionary:
	var l = json("locales/%s.json" % lang)
	return l if l is Dictionary else {}


func default_locale() -> String:
	return str(manifest.get("default_locale", "en"))


## The pack's language for an interface language: itself, its base ("pt_BR" -> "pt"), else the default.
func lang_for(lang: String) -> String:
	var have: Array = manifest.get("locales", [])
	if have.has(lang):
		return lang
	for l in have:
		if str(l).get_slice("_", 0) == lang.get_slice("_", 0):
			return l
	return default_locale()


## A text of the pack's locales by its path (["tutorial", key], ["missions", "1", "intro"]) in a
## language (the interface's by default), else in the default language; "" when neither has it.
func text(path: Array, lang := "") -> String:
	for code in [lang_for(lang if lang != "" else TranslationServer.get_locale()), default_locale()]:
		var v: Variant = locale(code)
		for k in path:
			v = v.get(k) if v is Dictionary else null
		if v is String:
			return v
	return ""


## tutorial.json (docs/packs/format.md §12): {missions, unlock, hints, effect?}; {} when the pack has none.
func tutorial() -> Dictionary:
	var t = json("tutorial.json")
	return t if t is Dictionary and t.get("missions") is Array else {}


## Whether the pack has a tutorial to show (at least one mission).
func has_tutorial() -> bool:
	return not tutorial().get("missions", []).is_empty()


## The pack whose tutorial this one plays: its own; a version without one its game's (the newest earlier version that
## has one, else the first later one: Classic's, with Classic's cards); null when there is none.
func tutorial_pack() -> Pack:
	if has_tutorial():
		return self
	var ids: Array = versions().map(func(v): return str(v.get("id", "")) if v is Dictionary else "")
	var at := ids.find(version_id)
	if at < 0:
		return null
	for i in range(at - 1, -1, -1) + range(at + 1, ids.size()):
		if whole()._files.has("versions/%s/tutorial.json" % ids[i]):
			var v := version_view(ids[i])
			if v.has_tutorial():
				return v
	return null


## A {lang: text} of the manifest in a language (the default language, then any).
func text_of(by_lang: Variant, lang := "") -> String:
	if not by_lang is Dictionary or by_lang.is_empty():
		return str(by_lang) if by_lang is String else ""
	var l := lang if lang != "" else TranslationServer.get_locale()
	for k in [l, l.get_slice("_", 0), default_locale(), "en"]:
		if by_lang.has(k):
			return str(by_lang[k])
	return str(by_lang.values()[0])


## The pack's name in a language.
func title(lang := "") -> String:
	var t := text_of(manifest.get("name", {}), lang)
	return t if t != "" else id()


func description(lang := "") -> String:
	return text_of(manifest.get("description", {}), lang)


## The art, sound or music sets ("art", "sound", "music"): [{id, name?, default?, local?}], the pack's and then its
## media extensions' (a set id once).
func sets(kind: String) -> Array:
	var out := []
	for p: Pack in [self] + media():
		var s = p.manifest.get(kind + "_sets", [])
		for x in s if s is Array else []:
			if x is Dictionary and not out.any(func(y): return y.id == x.get("id")):
				out.append(x)
	return out


func default_set(kind: String) -> String:
	var all := sets(kind)
	for s in all:
		if s.get("default", false):
			return str(s.id)
	return str(all[0].id) if not all.is_empty() else ""


## A picture of the pack as a texture (null when missing or not a picture).
func texture(file: String) -> Texture2D:
	var img := image(file)
	return ImageTexture.create_from_image(img) if img else null


func image(file: String) -> Image:
	var bytes := read(file)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var err: int
	match file.get_extension().to_lower():
		"png": err = img.load_png_from_buffer(bytes)
		"webp": err = img.load_webp_from_buffer(bytes)
		_: err = img.load_jpg_from_buffer(bytes)
	return img if err == OK else null


## A sound or music file of the pack (null when missing).
func stream(file: String) -> AudioStream:
	var bytes := read(file)
	if bytes.is_empty():
		return null
	match file.get_extension().to_lower():
		"opus": return Opus.stream(bytes)
		"ogg": return AudioStreamOggVorbis.load_from_buffer(bytes)
		"wav": return AudioStreamWAV.load_from_buffer(bytes)
		"mp3":
			var s := AudioStreamMP3.new()
			s.data = bytes
			return s
	return null


## The first file of a folder named name.<one of the extensions> ("" when none).
func find(folder: String, name: String, exts: Array) -> String:
	for e in exts:
		var f := "%s/%s.%s" % [folder, name, e]
		if has(f):
			return f
	return ""


## content_hash (format.md, "Hashes"): every file, path + SHA-256 of its bytes. The rules engine's
## PackScan where there is one (one read of each file).
func content_hash() -> String:
	if _whole:  # (a version view: its pack's)
		return _whole.content_hash()
	if _content_hash == "" and ClassDB.class_exists("PackScan"):
		var s: Object = ClassDB.instantiate("PackScan")
		if path.begins_with("res://"):  # (inside the game's own files in an export)
			s.start_bytes(FileAccess.get_file_as_bytes(path))
		else:
			s.start(ProjectSettings.globalize_path(path))
		var r = JSON.parse_string(s.wait())
		_content_hash = str(r.get("content_hash", "")) if r is Dictionary else ""
	if _content_hash == "":
		var items := []
		for f in files():
			items.append([f, _read_own(f)])
		_content_hash = Pack.digest("cardpack-content/1", items)
	return _content_hash


## Known from the pack index: saves hashing the whole zip again.
func set_content_hash(h: String) -> void:
	whole()._content_hash = h


## rules_hash computed from the files (format.md, "Hashes").
func computed_rules_hash() -> String:
	if _rules_hash == "":
		var items := []
		for f in files():
			if Pack.is_rules_file(f):
				items.append([f, Pack.normalized(f, _read_own(f))])
		_rules_hash = Pack.digest("cardpack-rules/1", items)
	return _rules_hash


static func is_rules_file(f: String) -> bool:
	return f in ["rules.json", "cards.json"] or (f.begins_with("missions/") and f.ends_with(".json")) \
		or (f.begins_with("scripts/") and f.ends_with(".lua"))


## The bytes rules_hash covers: canonical JSON (cards without fx, sounds, voice), Lua with plain \n.
static func normalized(f: String, bytes: PackedByteArray) -> PackedByteArray:
	if f.ends_with(".lua"):
		var s := bytes.get_string_from_utf8().trim_prefix("﻿")
		return s.replace("\r\n", "\n").replace("\r", "\n").to_utf8_buffer()
	var j := JSON.new()
	if j.parse(bytes.get_string_from_utf8()) != OK:
		return bytes  # broken: its hash will not match the manifest's
	var v = j.data
	if f == "cards.json" and v is Array:
		for c in v:
			if c is Dictionary:
				for k in PRESENTATION:
					c.erase(k)
	return canonical(v).to_utf8_buffer()


## Canonical JSON (format.md, "Hashes"): keys sorted by code point, no spaces, whole numbers,
## only " \ and control characters escaped.
static func canonical(v: Variant) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			var keys: Array = v.keys()
			keys.sort()
			var parts := []
			for k in keys:
				parts.append(_quote(str(k)) + ":" + canonical(v[k]))
			return "{" + ",".join(parts) + "}"
		TYPE_ARRAY:
			return "[" + ",".join(v.map(canonical)) + "]"
		TYPE_STRING, TYPE_STRING_NAME:
			return _quote(str(v))
		TYPE_FLOAT, TYPE_INT:
			return str(int(v))
		TYPE_BOOL:
			return "true" if v else "false"
	return "null"


static func _quote(s: String) -> String:
	var out := "\""
	for i in s.length():
		var c := s.unicode_at(i)
		match c:
			0x22: out += "\\\""
			0x5c: out += "\\\\"
			0x08: out += "\\b"
			0x0c: out += "\\f"
			0x0a: out += "\\n"
			0x0d: out += "\\r"
			0x09: out += "\\t"
			_:
				out += ("\\u%04x" % c) if c < 0x20 else String.chr(c)
	return out + "\""


## SHA-256(tag + "\n" + Σ path + ":" + hex(SHA-256(bytes)) + "\n"), items [[path, bytes]] sorted by path.
static func digest(tag: String, items: Array) -> String:
	return digest_of(tag, items.map(func(it): return [it[0], sha256(it[1])]))


## The same of [[path, hex SHA-256 of its bytes]].
static func digest_of(tag: String, items: Array) -> String:
	items.sort_custom(func(a, b): return a[0] < b[0])
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update((tag + "\n").to_utf8_buffer())
	for it in items:
		h.update(("%s:%s\n" % [it[0], it[1]]).to_utf8_buffer())
	return h.finish().hex_encode()


static func sha256(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish().hex_encode()


## What makes this file no pack the game may use ([] = fine): the paths and sizes of
## format.md, a manifest of format 1 with an id, and a rules_hash that matches the files.
## deep=false: without reading the files (the sizes, the rules hash: the rules engine's PackScan
## checked those, PackInstall).
func problems(deep := true) -> Array:
	var out := []
	if size > LIMITS.pack:
		out.append("the file is bigger than 1 GiB")
	if _twice:
		out.append("a file is in it twice")
	if _files.size() > LIMITS.files:
		out.append("more than %d files" % LIMITS.files)
	var total := 0
	var ids := [] if _whole else versions().map(func(v): return str(v.get("id", "")) if v is Dictionary else "")
	for v in ids:
		for need in ["rules.json", "cards.json"]:
			if not has("versions/%s/%s" % [v, need]):
				out.append("version %s has no %s" % [v, need])
	for f: String in _files:
		var parts := f.split("/")
		if f.length() > 200 or Array(parts).any(func(s): return _segment.search(s) == null):
			out.append("bad path: " + f.left(80))
			continue
		if parts.size() == 1 and not TOP_FILES.has(f):
			out.append("not allowed at the top: " + f)
		elif parts[0] == "versions" and (parts.size() < 3 or not ids.has(parts[1]) or not is_version_file("/".join(parts.slice(2)))):
			out.append("not a version's file: " + f.left(80))
		elif parts.size() > 1 and parts[0] != "versions" and not DIRS.has(parts[0]):
			out.append("unknown folder: " + parts[0])
		var n := _read_own(f).size() if deep and not f.get_extension().to_lower() in IMAGE_EXT + AUDIO_EXT else 0
		total += n
		if n > LIMITS.file:
			out.append("too big: " + f)
	if total > LIMITS.unpacked:
		out.append("too big unpacked")
	if int(manifest.get("format", 0)) != 1:
		out.append("unknown format %s" % str(manifest.get("format", "?")))
	if _id_re.search(id()) == null:
		out.append("bad id")
	if is_media():
		if _id_re.search(extends_id()) == null or extends_id() == id():
			out.append("a media extension names the game it is for (extends)")
		for f: String in _files:
			if not f in ["manifest.json", "README.md", "CREDITS.md", "LICENSE.txt"] and not f.get_slice("/", 0) in MEDIA_DIRS:
				out.append("not media: " + f.left(80))
		return out
	elif manifest.has("kind") and str(manifest.kind) != "game":
		out.append("unknown kind %s" % str(manifest.kind))
	for need in ["rules.json", "cards.json"]:
		if not _files.has(need):
			out.append(need + " is missing")
	if out.is_empty() and deep and computed_rules_hash() != rules_hash():
		out.append("rules_hash does not match the files")
	return out
