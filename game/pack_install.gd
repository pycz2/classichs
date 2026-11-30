class_name PackInstall
extends RefCounted
## A pack being installed: it comes into a file of Packs.user_dir (a download writes it as it
## comes), the rules engine checks it and computes both hashes (rust/engine pack::check_zip_from:
## the zip, its paths and limits; one read of each file), then Packs.store puts it into place. On
## desktop and Android the check runs in a thread of its own (the GDExtension's PackScan), in the
## browser in a Web Worker (web/rules.js), the file going over to it a piece a frame. Packs.install
## waits for it; start() runs it in the background, one check at a time, so the player can leave
## the screen or play meanwhile; `jobs` lists them for the screens (PackInstallsView). A player's
## upload to a server is shown the same way (`upload`: the server tells its stages).
## On desktop and Android the stored pack is then unpacked ("unpacking", Packs.unpacks) in a thread of
## WorkerThreadPool into a folder of its own (Packs.unpacked_dir: its files as they are, and Pack.INDEX),
## which Pack reads from then on; a pack installed before (Packs.unpack_all at the start) the same way. A failed
## unpack leaves the pack read from its zip. The browser keeps the zip (one copy in its memory) and only hashes a
## built-in pack whose content hash is not known yet ("hashing", a few ms a frame).
## The stages of an upload are the server's (server/src/packs.rs STAGES).

signal changed
## Packs.install's {pack} or {error, detail?}; an upload's {pack: the server's entry} or {error, code}; a pack
## unpacked at the start: {pack, quiet: true}.
signal finished(result: Dictionary)

## Stage -> its name for people (translated where shown); "trial": the server's trial game (uploads).
const STAGES := {"receiving": "Receiving", "checking": "Checking", "trial": "Trial game", "storing": "Storing",
	"unpacking": "Unpacking", "hashing": "Checking", "done": "Done"}
## The stages a job works in, a step a frame (one job at a time).
const WORKING := ["checking", "unpacking", "hashing"]
## The browser: the file goes to the checker in pieces, as many as fit into a few ms of a frame.
const WEB_PIECE := 1 << 18
const WEB_FRAME_MS := 6

## Installs and uploads under way, in order (one check at a time: the first one checking).
static var jobs: Array[PackInstall] = []
static var _ticking := false
static var _made := 0

var title := ""
var stage := "receiving"
## Bytes of this stage done, of total (0: not known).
var done := 0
var total := 0
var result := {}
var upload := false
## The file being installed (a temp file of Packs.user_dir, moved into place).
var file := ""
var origin := ""
var extra := {}
var want_hash := ""
var _scan: Object  # PackScan
var _web_id = null
var _web_file: FileAccess
## Unpacking or hashing: the pack, the result to finish with, the zip's files and how far it got.
var pack: Pack
var _then := {}
var _zip: FileAccess
var _entries := {}
var _names: Array = []
var _at := 0
var _hashes: Array = []  # [path, hex SHA-256]
var _tmp := ""  # the folder it unpacks into ("" = only hashing)
var _task := -1  # the WorkerThreadPool task unpacking
var _bad := ""


## A job whose file comes later (a download writes `file`): received() or finish() then.
static func receiving(title_: String, origin_: String, extra_ := {}, want := "") -> PackInstall:
	var j := PackInstall.new()
	j.title = title_
	j.origin = origin_
	j.extra = extra_
	j.want_hash = want
	DirAccess.make_dir_recursive_absolute(Packs.user_dir)
	_made += 1
	j.file = "%s/incoming-%d-%d.tmp" % [Packs.user_dir, Time.get_ticks_usec(), _made]
	return j


## A job for bytes there already (a picked file, a pack from another player): they go into its file.
static func of_bytes(bytes: PackedByteArray, title_: String, origin_: String, extra_ := {}, want := "") -> PackInstall:
	var j := receiving(title_, origin_, extra_, want)
	if bytes.size() > Pack.LIMITS.pack:
		j.finish({"error": Packs.ERRORS[0]})
		return j
	var f := FileAccess.open(j.file, FileAccess.WRITE)
	if f == null:
		j.finish({"error": Packs.ERRORS[1]})
		return j
	f.store_buffer(bytes)
	f.close()
	j.received()
	return j


## Into the background: shown on every screen, checked in turn.
func start() -> PackInstall:
	if stage != "done" and not jobs.has(self):
		jobs.append(self)
		_tick_later()
	return self


## The file is all there: the check comes next.
func received() -> void:
	if stage == "done":
		return
	stage = "checking"
	done = 0
	var f := FileAccess.open(file, FileAccess.READ)
	total = f.get_length() if f else 0
	f = null
	if total > Pack.LIMITS.pack:
		finish({"error": Packs.ERRORS[0]})
		return
	changed.emit()
	_tick_later()


## A pack there already, unpacked (or only hashed: the web) in the background: Packs.unpack_all. Not started.
static func unpacking(p: Pack) -> PackInstall:
	var j := PackInstall.new()
	j.title = p.title()
	j.origin = p.origin
	j._unpack(p.whole(), {"pack": p.whole(), "quiet": true})
	return j


## Runs the check (and the unpack) to the end now, waiting (Packs.install): the result.
func run_now() -> Dictionary:
	if stage == "checking":
		if ClassDB.class_exists("PackScan"):
			if _scan == null:
				_scan = ClassDB.instantiate("PackScan")
				_scan.start(ProjectSettings.globalize_path(file))
			_checked(JSON.parse_string(_scan.wait()))
		else:
			_web_id = null
			_checked(_check_here())
	if stage in ["unpacking", "hashing"]:
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		else:
			_unpack_some(-1)
		_unpacked()
	return result


## "Checking… 45%" in the interface's language.
func text() -> String:
	var name := TranslationServer.translate(STAGES.get(stage, stage))
	return name + "…" + (" %d%%" % (100 * done / total) if total > 0 and stage != "done" else "")


func finish(r: Dictionary) -> void:
	if stage == "done":
		return
	result = r
	stage = "done"
	jobs.erase(self)
	if not upload and r.has("error"):
		DirAccess.remove_absolute(file)
	changed.emit()
	finished.emit(r)


static func _tick_later() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if not _ticking and tree:
		_ticking = true
		tree.process_frame.connect(_tick)


## Every frame: the first job that is checking, unpacking or hashing goes on (one at a time).
static func _tick() -> void:
	var next: Array = jobs.filter(func(j: PackInstall): return j.stage in WORKING and not j.upload)
	if next.is_empty():
		_ticking = false
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_tick)
		return
	next[0]._step()


func _step() -> void:
	if stage != "checking":
		if _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
			changed.emit()
			return
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		else:
			_unpack_some(WEB_FRAME_MS * 1000)
		if _at >= _names.size() or _bad != "":
			_unpacked()  # (finished: its changed)
		else:
			changed.emit()
		return
	if ClassDB.class_exists("PackScan"):
		if _scan == null:
			_scan = ClassDB.instantiate("PackScan")
			_scan.start(ProjectSettings.globalize_path(file))
		done = _scan.progress()
		var r: String = _scan.result()
		if r != "":
			_checked(JSON.parse_string(r))
			return
	elif _web() != null:
		_web_step(_web())
	else:
		_checked(_check_here())
		return
	changed.emit()


## The browser: the file goes to web/rules.js a piece at a time, then its worker checks it.
func _web_step(api: Object) -> void:
	if _web_id == null:
		_web_file = FileAccess.open(file, FileAccess.READ)
		if _web_file == null:
			_checked({"error": "cannot read the pack"})
			return
		_web_id = api.pack_begin(total)
	var t0 := Time.get_ticks_msec()
	while _web_file and Time.get_ticks_msec() - t0 < WEB_FRAME_MS:
		var piece := _web_file.get_buffer(WEB_PIECE)
		if piece.is_empty():
			_web_file = null
			api.pack_run(_web_id)
			break
		api.pack_add(_web_id, Marshalls.raw_to_base64(piece))
		done += piece.size()
	if _web_file == null:
		var r = api.pack_result(_web_id)
		if r is String and r != "":
			_checked(JSON.parse_string(r))


static func _web() -> Object:
	if not OS.has_feature("web"):
		return null
	var api = JavaScriptBridge.get_interface("ClassicRules")
	return api if api and api.pack_begin else null


## Without the rules engine (a web page without workers): the checks of game/pack.gd, at once.
func _check_here() -> Dictionary:
	var p := Pack.open(file, origin)
	if p == null:
		return {"error": "not a zip file"}
	var bad := p.problems()
	var r := {"error": bad[0]} if not bad.is_empty() else {"content_hash": p.content_hash(), "rules_hash": p.computed_rules_hash()}
	p.close()
	return r


func _checked(c: Variant) -> void:
	_scan = null
	stage = "storing"
	changed.emit()
	var r := Packs.store(file, c if c is Dictionary else {"error": "the check failed"}, origin, extra, want_hash)
	if r.get("pack") is Pack and Packs.to_unpack(r.pack):
		_unpack(r.pack.whole(), r)
	else:
		finish(r)


## Unpacks (Packs.unpacks) or only hashes the pack p, then finishes with r: in a thread of its own, else a few
## ms a frame.
func _unpack(p: Pack, r: Dictionary) -> void:
	pack = p
	_then = r
	_zip = FileAccess.open(p.path, FileAccess.READ)
	_entries = Pack.zip_entries(_zip) if _zip else {}
	_names = _entries.keys().filter(func(n: String): return not n.ends_with("/twice"))
	stage = "unpacking" if Packs.unpacks() else "hashing"
	done = 0
	total = 0
	for n in _names:
		total += int(_entries[n][2])
	if Packs.unpacks():
		_made += 1
		_tmp = "%s/unpacking-%d-%d" % [Packs.user_dir, Time.get_ticks_usec(), _made]
		DirAccess.make_dir_recursive_absolute(_tmp)
		_task = WorkerThreadPool.add_task(_unpack_some.bind(-1), false, "unpack " + p.id())
	changed.emit()
	_tick_later()


## Reads, hashes and (unpacking) writes the files from _at on, for budget_usec at most (< 0: all of them; a thread
## runs it so: Godot objects stay out of it but FileAccess, DirAccess and HashingContext).
func _unpack_some(budget_usec: int) -> void:
	var t0 := Time.get_ticks_usec()
	var made := ""
	while _at < _names.size() and _bad == "" and (budget_usec < 0 or Time.get_ticks_usec() - t0 < budget_usec):
		var name: String = _names[_at]
		var e: Array = _entries[name]
		var b := Pack.zip_read(_zip, e)
		if b.size() != int(e[2]):
			_bad = "cannot read " + name
			break
		if _tmp != "":
			var to := _tmp + "/" + name
			if to.get_base_dir() != made:
				made = to.get_base_dir()
				DirAccess.make_dir_recursive_absolute(made)
			var f := FileAccess.open(to, FileAccess.WRITE)
			if f == null or not f.store_buffer(b):
				_bad = "cannot write " + name
				break
		_hashes.append([name, Pack.sha256(b)])
		done += b.size()
		_at += 1


## The files are all there: their hash must be the pack's (when known), then the folder goes into place
## (Packs.unpacked). Anything wrong leaves the pack read from its zip.
func _unpacked() -> void:
	_zip = null
	var h := Pack.digest_of("cardpack-content/1", _hashes)
	var want := pack.whole()._content_hash
	if _bad == "" and _names.is_empty():
		_bad = "not a zip"
	if _bad == "" and want != "" and h != want:
		_bad = "its files differ from its content hash"
	if _bad == "" and _tmp != "":
		var f := FileAccess.open(_tmp + "/" + Pack.INDEX, FileAccess.WRITE)
		if f == null or not f.store_string(JSON.stringify({"content_hash": h, "files": _names})):
			_bad = "cannot write " + Pack.INDEX
	if _bad == "":
		Packs.unpacked(pack, h, _tmp)
	else:
		push_warning("%s: not unpacked (%s): read from its zip" % [pack.path, _bad])
		Packs.remove_tree(_tmp)
	_hashes = []
	_entries = {}
	finish(_then)
