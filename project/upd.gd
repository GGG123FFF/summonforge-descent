extends Node
# ---------------------------------------------------------------- fetching an update (v1.6)
# GitHub's zip of the repo is 84 MB, doesn't say how long it is (so the bar sat on 0%), and the Deck build couldn't use it
# anyway. This reads the list of files with their fingerprints (update.json in the repo, written by tools/make_manifest.py;
# or GitHub's own list, which it only gives out sixty times an hour), downloads only the ones that differ, checks each
# one, and then either copies them into the project folder or, for the packed Deck build, builds a new executable beside
# the running one, makes sure it starts, and swaps them over. The old one is kept as <name>.previous.
const WORKERS := 4
const TRIES := 3
const LEAVE_OUT := ["export_presets.cfg"]

signal finished(ok: bool)

var api := "https://api.github.com/repos/%s/git/trees/%s?recursive=1"
var raw := "https://raw.githubusercontent.com/%s/%s/%s"
var repo := ""
var branch := "main"
var want := ""              # the version being fetched
var src := ""               # where the list came from: "manifest" or "api"
var step := "idle"          # idle, list, compare, fetch, pack, ok, failed
var why := ""               # the technical line, if it failed
var commit := ""
var files: Array = []       # everything in the new version: [path under project/, git sha, size]
var need: Array = []        # the ones this copy hasn't got
var bytes_all := 0
var bytes_done := 0
var i_cmp := 0
var i_next := 0
var left := 0
var stage := ""
var web: Array = []

func start(repo_: String, branch_: String, stage_dir: String, want_: String) -> void:
	repo = repo_; branch = branch_; stage = stage_dir; want = want_; commit = ""; why = ""
	_list("manifest")

func _list(from: String) -> void:
	src = from; step = "list"; files = []; need = []; bytes_all = 0; bytes_done = 0; i_cmp = 0; i_next = 0
	for h in web: h.cancel_request(); h.queue_free()
	web = []
	var h := HTTPRequest.new(); h.timeout = 40.0; h.use_threads = true; add_child(h); web.append(h)
	h.request_completed.connect(_on_list)
	var url: String = raw % [repo, branch, "update.json"] if from == "manifest" else api % [repo, branch]
	if h.request(url, PackedStringArray(["User-Agent: SummonforgeDescent"])) != OK: fail("the file list request was refused")

func fail(m: String) -> void:
	if step in ["failed", "ok"]: return
	why = m if why == "" else why + "; " + m
	if src == "manifest": call_deferred("_list", "api"); step = "between"; return      # the second place to ask
	step = "failed"
	for h in web: h.cancel_request()
	finished.emit(false)

func _on_list(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
	if step != "list": return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200: fail("file list: result %d, HTTP %d" % [result, code]); return
	var j: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY or not j.has("files" if src == "manifest" else "tree") or bool(j.get("truncated", false)): fail("the file list didn't make sense"); return
	if src == "manifest" and String(j.get("version", "")) != want: fail("the file list is for %s" % String(j.get("version", "nothing"))); return
	for e in (j.files if src == "manifest" else j.tree):
		var p: String = String(e[0]) if src == "manifest" else String(e.path)
		if src == "api":
			if String(e.type) != "blob" or not p.begins_with("project/"): continue
			p = p.substr(8)
		if p in LEAVE_OUT or p.contains("..") or p.contains(":") or p.begins_with("/"): continue
		files.append([p, String(e[1]), int(e[2])] if src == "manifest" else [p, String(e.sha), int(e.get("size", 0))])
	if files.size() < 50: fail("the file list was too short (%d)" % files.size()); return
	commit = branch if src == "manifest" else String(j.sha)
	step = "compare"

# git's own fingerprint: the word blob, the length, a nought, and the file
static func git_sha(b: PackedByteArray) -> String:
	var c := HashingContext.new(); c.start(HashingContext.HASH_SHA1)
	var head := ("blob %d" % b.size()).to_utf8_buffer(); head.append(0)
	c.update(head)
	if b.size() > 0: c.update(b)
	return c.finish().hex_encode()

func same(path: String, e: Array) -> bool:
	if not FileAccess.file_exists(path): return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or int(f.get_length()) != int(e[2]): return false
	return git_sha(f.get_buffer(f.get_length())) == String(e[1])

func _process(_d: float) -> void:
	if step == "compare":
		var t0: int = Time.get_ticks_msec()
		while i_cmp < files.size() and Time.get_ticks_msec() - t0 < 14:
			var e: Array = files[i_cmp]
			i_cmp += 1
			if same("res://" + String(e[0]), e): continue
			need.append(e); bytes_all += int(e[2])
			if same(stage.path_join(e[0]), e): bytes_done += int(e[2]); e.append("got")      # left over from a try that was cut off
		if i_cmp >= files.size(): _fetch()

func _fetch() -> void:
	step = "fetch"
	left = need.filter(func(e): return e.size() < 4).size()
	if left == 0: step = "ok"; finished.emit(true); return
	for h in web: h.queue_free()
	web = []
	for i in WORKERS:
		var h := HTTPRequest.new(); h.timeout = 60.0; h.use_threads = true; add_child(h); web.append(h)
		h.request_completed.connect(_on_file.bind(h))
		_next(h)

func _next(h: HTTPRequest) -> void:
	while i_next < need.size() and need[i_next].size() > 3: i_next += 1
	if i_next >= need.size(): h.set_meta("e", null); return
	h.set_meta("e", need[i_next]); h.set_meta("n", 0); i_next += 1
	_ask(h)

func _ask(h: HTTPRequest) -> void:
	var e: Array = h.get_meta("e")
	var parts: Array = Array(String(e[0]).split("/")).map(func(x): return String(x).uri_encode())
	if h.request(raw % [repo, commit, "project/" + "/".join(PackedStringArray(parts))], PackedStringArray(["User-Agent: SummonforgeDescent"])) != OK: fail("request refused: %s" % e[0])

func _on_file(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray, h: HTTPRequest) -> void:
	if step != "fetch": return
	var e: Array = h.get_meta("e")
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or git_sha(body) != String(e[1]):
		h.set_meta("n", int(h.get_meta("n")) + 1)
		if int(h.get_meta("n")) >= TRIES: fail("%s: result %d, HTTP %d" % [e[0], result, code]); return
		await get_tree().create_timer(1.0).timeout
		if step == "fetch": _ask(h)
		return
	var dest: String = stage.path_join(e[0])
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	var f := FileAccess.open(dest, FileAccess.WRITE)
	if f == null: fail("can't write %s (error %d)" % [dest, FileAccess.get_open_error()]); return
	f.store_buffer(body); f.close()
	bytes_done += int(e[2]); left -= 1
	if left <= 0: step = "ok"; finished.emit(true); return
	_next(h)

func pct() -> float:
	if step == "ok": return 1.0
	if step != "fetch" or bytes_all <= 0: return 0.0
	var b: float = float(bytes_done)
	for h in web: if h.has_meta("e") and h.get_meta("e") != null: b += float(mini(h.get_downloaded_bytes(), int(h.get_meta("e")[2])))
	return clampf(b / float(bytes_all), 0.0, 1.0)

func line() -> String:
	match step:
		"list", "between": return "Asking GitHub what's changed..."
		"compare": return "Comparing with what you've got... %d%%" % int(100.0 * float(i_cmp) / maxf(1.0, float(files.size())))
		"fetch": return "Downloading... %d%%   (%.1f of %.1f MB, %d file%s to go)" % [int(pct() * 100.0), pct() * float(bytes_all) / 1048576.0, float(bytes_all) / 1048576.0, left, "" if left == 1 else "s"]
	return ""

# ---------------------------------------------------------------- the packed build
# a pack with everything in it: what was downloaded, and the rest copied out of the pack that's running
func make_pack(path: String) -> String:
	var pk := PCKPacker.new()
	if pk.pck_start(path) != OK: return "can't start %s" % path
	for e in files:
		var src: String = stage.path_join(e[0])
		if not same(src, e): src = "res://" + String(e[0])
		if not FileAccess.file_exists(src): return "%s is missing" % e[0]
		if pk.add_file("res://" + String(e[0]), src) != OK: return "can't pack %s" % e[0]
	var cc: String = path + ".cfg"      # the engine looks for this and grumbles if it isn't there. No script here has a class_name
	var cf := FileAccess.open(cc, FileAccess.WRITE)
	if cf != null: cf.store_string("list=Array[Dictionary]([])\n"); cf.close(); pk.add_file("res://.godot/global_script_class_cache.cfg", cc)
	var done: bool = pk.flush() == OK
	DirAccess.remove_absolute(cc)
	if not done: return "can't finish %s" % path
	return ""

# the engine half of a packed executable: everything before the pack. 0 if it hasn't got one inside it
static func pack_at(exe: String) -> int:
	var f := FileAccess.open(exe, FileAccess.READ)
	if f == null or f.get_length() < 1000: return 0
	f.seek(f.get_length() - 12)
	var n: int = f.get_64()
	if f.get_32() != 0x43504447: return 0
	var at: int = int(f.get_length()) - 12 - n
	if at <= 0: return 0
	f.seek(at)
	return at if f.get_32() == 0x43504447 else 0

func pour(from: FileAccess, to: FileAccess, n: int) -> bool:
	while n > 0:
		var c: PackedByteArray = from.get_buffer(mini(n, 4194304))
		if c.is_empty(): return false
		to.store_buffer(c); n -= c.size()
	return true

func make_exe(old: String, pack: String, out: String) -> String:
	var at: int = pack_at(old)
	if at <= 0: return "no pack found inside %s" % old
	var a := FileAccess.open(old, FileAccess.READ)
	var b := FileAccess.open(pack, FileAccess.READ)
	var o := FileAccess.open(out, FileAccess.WRITE)
	if a == null or b == null or o == null: return "can't write %s" % out
	var n: int = at
	if not pour(a, o, n): return "can't read %s" % old
	var size: int = b.get_length()
	var head: PackedByteArray = b.get_buffer(mini(size, 4096))
	head.encode_u32(20, head.decode_u32(20) | 2)      # its offsets count from where the pack starts, not from the top of the file
	o.store_buffer(head); n = size - head.size()
	if not pour(b, o, n): return "can't read %s" % pack
	while (o.get_position() - at) % 8 != 4: o.store_8(0)
	size = int(o.get_position()) - at
	o.store_64(size); o.store_32(0x43504447)
	if o.get_error() != OK: return "ran out of room writing %s" % out
	o.close()
	return ""

# build it, try it, swap it. Returns what went wrong, or nothing
func install_exe(exe: String, want: String) -> String:
	var pack: String = stage.get_base_dir().path_join("new.pck")
	var nw: String = exe + ".new"
	var m: String = make_pack(pack)
	if m == "": m = make_exe(exe, pack, nw)
	DirAccess.remove_absolute(pack)
	if m == "":
		OS.execute("chmod", ["755", nw])
		var out: Array = []
		OS.execute(nw, ["--headless", "--quit-after", "900", "--", "--bootok"], out, true)
		if not String("\n".join(PackedStringArray(out))).contains("BOOTOK %s" % want): m = "the new build didn't start: %s" % String("\n".join(PackedStringArray(out))).right(160).strip_edges().replace("\n", " ")
	if m == "":
		DirAccess.remove_absolute(exe + ".previous")
		if DirAccess.rename_absolute(exe, exe + ".previous") != OK: m = "can't move the old build out of the way"
		elif DirAccess.rename_absolute(nw, exe) != OK: DirAccess.rename_absolute(exe + ".previous", exe); m = "can't put the new build in place"
	if m != "": DirAccess.remove_absolute(nw)
	return m
