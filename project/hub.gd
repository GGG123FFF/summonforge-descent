extends Node2D
# Title screen: Continue / New game / Options / Extras / Quit, in the web build's brass-on-teal style.
var page := "main"        # main, confirm, options, extras, controls, update
var sel := 0
var t := 0.0
var shot := ""
var frames := 0
var code_in: Array = []
var secret_msg := ""
var secret_t := 0.0
const KONAMI := ["up", "up", "down", "down", "left", "right", "left", "right", "b", "a"]

# ---- update checker: reads the live VERSION off the public GitHub repo and, if it's newer, fetches the files that
# changed (upd.gd) and puts them in place: over the project folder, or as a new executable for the packed Deck build.
# If GitHub won't give out the file list, it falls back to the zip of the whole repo. Only works while the repo is public.
const UPD_REPO := "GGG123FFF/summonforge-descent"
const UPD_BRANCH := "main"
var http_ver: HTTPRequest
var http_zip: HTTPRequest
var upd_state := "idle"   # idle, checking, uptodate, avail, downloading, extracting, done, error
var upd_remote_ver := ""
var upd_msg := ""
var upd_pct := 0.0
var upd: Node = null
var upd_base := ""
var upd_swapped := false   # a new build is in place, waiting for the game to be started again
var upd_diag := ""        # the technical line, shown on the details page

func has_game() -> bool:
	return Save.data.has("g") and bool(G.s.get("intro", false))

func items() -> Array:
	match page:
		"confirm": return [["Yes, start over", "new"], ["No, keep my save", "back"]]
		"options": return [[Mus.label(), "music"], [Sfx.label(), "sfx"], ["Window: %s" % ("fullscreen" if Save.is_fullscreen() else "windowed"), "full"], [Save.fps_label(), "fps"], [Save.descend_label(), "desc"], ["Reading and comfort", "comfort"], ["Controls", "controls"], ["Change buttons", "rebind"], [Inp.check_label(), "padcheck"], ["Updating the game", "update"], ["Back", "back"]]
		"comfort": return Save.comfort_rows() + [["Back", "options"]]
		"extras": return [["Combat arena (practice waves)", "arena"], ["Walk and art browser", "walk"], ["Credits", "credits"], ["Back", "back"]]
		"update":
			match upd_state:
				"idle": return [["Check for updates", "upd_check"], ["Show update details", "upd_diag"], ["Back", "back"]]
				"checking": return [["Back", "back"]]
				"uptodate": return [["Check again", "upd_check"], ["Show update details", "upd_diag"], ["Back", "back"]]
				"avail": return [["Download and install v%s" % upd_remote_ver, "upd_install"], ["Show update details", "upd_diag"], ["Not now", "back"]]
				"downloading", "extracting": return [["Back", "back"]]
				"done": return ([["Close the game", "quit"]] if upd_swapped else []) + [["Show update details", "upd_diag"], ["Back", "back"]]
				_: return [["Try again", "upd_check"], ["Show update details", "upd_diag"], ["Back", "back"]]
		"upddiag": return [["Copy this to the clipboard", "upd_copy"], ["Back", "updback"]]
	var out: Array = []
	if has_game(): out.append(["Continue", "cont"])
	out.append(["New game", "newq"]); out.append(["Save file %d: %s" % [Save.slot, Save.summary(Save.slot)], "slot"]); out.append(["Options", "options"]); out.append(["Extras", "extras"]); out.append(["Quit", "quit"])
	return out

func _ready() -> void:
	Art.set_sea("")
	Mus.set_zone("title", ["n_quiet"]); Sfx.beds({})
	http_ver = HTTPRequest.new(); add_child(http_ver); http_ver.request_completed.connect(_on_ver_done)
	http_zip = HTTPRequest.new(); add_child(http_zip); http_zip.request_completed.connect(_on_zip_done)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
	if shot != "": Inp.rb = -1   # screenshots never need the first-launch controller card (see world.gd's _setup_shot)
	upd = load("res://upd.gd").new(); add_child(upd); upd.finished.connect(_on_fetched)
	for a3 in OS.get_cmdline_user_args():      # dev: try the updater against a copy of the repo on this machine
		if a3.begins_with("--updbase="): upd_base = a3.substr(10); upd.api = upd_base + "/tree.json?%s%s"; upd.raw = upd_base + "/raw/%s/%s/%s"
	for a2 in OS.get_cmdline_user_args():
		if a2 == "--bootok": call_deferred("bootok"); return
		if a2 == "--texts": call_deferred("texts"); return
		if a2 == "--selftest": call_deferred("selftest"); return
		if a2 == "--updtest": call_deferred("updtest"); return
	if shot == "options": page = "options"
	if shot == "comfort": page = "comfort"
	if shot == "updating": page = "update"; upd_state = "downloading"; upd_remote_ver = "1.7.0"; upd.step = "fetch"; upd.bytes_all = 5242880; upd.bytes_done = 2150000; upd.left = 17
	if shot == "updated": page = "update"; upd_state = "done"; upd_swapped = true; upd_msg = "Version 1.7.0 is in. Close the game and start it again to play it.\n\nThe old one's still there, next to it, with .previous on the end."
	if shot == "credits": page = "credits"
	if shot == "update": page = "update"
	if shot == "upddiag": page = "upddiag"

func opt_row(id: String) -> int:
	var its := items()
	for i in its.size():
		if its[i][1] == id: return i
	return 0

func _unhandled_input(ev: InputEvent) -> void:
	if Inp.rb >= 0 or Tr.busy(): return
	if page == "credits":
		if ev.is_action_pressed("up") or ev.is_action_pressed("ui_up"): cred_y = maxf(0.0, cred_y - 60.0); cred_hold = 4.0; return
		if ev.is_action_pressed("down") or ev.is_action_pressed("ui_down"): cred_y = minf(cred_max, cred_y + 60.0); cred_hold = 4.0; return
		if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed: page = "extras"; sel = opt_row("credits")
		return
	if page == "controls":
		if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed: page = "options"; sel = opt_row("controls")
		return
	konami_feed(ev)
	var its := items()
	sel = clampi(sel, 0, its.size() - 1)
	if ev.is_action_pressed("up"): sel = (sel - 1 + its.size()) % its.size()
	elif ev.is_action_pressed("down"): sel = (sel + 1) % its.size()
	elif ev.is_action_pressed("interact") or (ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ENTER): go(its[sel][1])
	elif ev.is_action_pressed("attack") or ev.is_action_pressed("ui_cancel"):
		if page != "main": page = "main"; sel = 0
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: click_at(ev.position)

# One click presses one button. This used to carry on down the list after pressing: opening Options swaps the page, the
# rows close up, and the same click then landed where Quit had been, so the game shut itself (seen on the Deck, v1.3)
func click_at(at: Vector2) -> String:
	var its := items()
	for i in its.size():
		if row(i).has_point(at): sel = i; go(its[i][1]); return String(its[i][1])
	return ""

# Rows tighten up as the list grows so a long menu still ends above the version line. At 58px a
# fixed pitch ran the Options page off the bottom of the screen once Credits was added to it.
const MENU_X := 878.0       # the menu stands to the right, clear of the scene; the pages with a report keep the middle
const ROW_TOP := 330.0
const ROW_BOT := 678.0

# the details page puts a full-width report above the buttons, so its rows start lower down
func row_top() -> float:
	return 556.0 if page == "upddiag" else ROW_TOP

func row_pitch() -> float:
	return minf(58.0, (ROW_BOT - row_top()) / maxf(1.0, float(items().size())))

func row(i: int) -> Rect2:
	var p := row_pitch()
	return Rect2(MENU_X if page in ["main", "confirm", "options", "extras", "comfort"] else 470.0, row_top() + float(i) * p, 340, maxf(32.0, p - 8.0))

var went: Array = []       # what's been pressed, and `dry` notes it without doing it: for the checks below
var dry := false
func go(id: String) -> void:
	if went.size() < 8: went.append(id)
	if dry: return
	match id:
		"cont": Tr.scene("res://world.tscn")
		"newq":
			if has_game(): page = "confirm"; sel = 1
			else: go("new")
		"new": G.fresh(); G.save(); Tr.scene("res://world.tscn")
		"slot":
			Save.use_slot(Save.slot % Save.SLOTS + 1); G.reload(); sel = 0
		"back":
			page = "options" if page == "update" or page == "upddiag" else "main"; sel = 0
		"options": page = "options"; sel = 0
		"comfort": page = "comfort"; sel = 0
		"big_text", "shake", "calm": Save.comfort_flip(String(id))
		"extras": page = "extras"; sel = 0
		"controls": page = "controls"
		"credits": page = "credits"; cred_y = 0.0; cred_hold = 2.5
		"update":
			page = "update"; sel = 0
			if upd_state == "idle": check_update()
		"upd_check": check_update()
		"upd_install": start_install()
		"upd_diag": page = "upddiag"; sel = 0
		"upd_copy":
			DisplayServer.clipboard_set(upd_report())
			secret_msg = "Copied. Paste it wherever you are asking for help."; secret_t = 4.0
		"updback": page = "update"; sel = 0
		"padcheck": Inp.toggle_check()
		"rebind": Inp.open_binds()
		"music": Mus.cycle()
		"sfx": Sfx.cycle(); Sfx.play("coin", -4.0)
		"full": Save.toggle_fullscreen()
		"fps": Save.cycle_fps()
		"desc": Save.toggle_auto_descend()
		"arena": G.fight = {}; Tr.scene("res://combat.tscn")
		"walk": Tr.scene("res://walk.tscn")
		"quit": get_tree().quit()

# ---------------------------------------------------------------- auto-update
func check_update() -> void:
	upd_state = "checking"; upd_msg = ""
	var url := "https://raw.githubusercontent.com/%s/%s/project/g.gd" % [UPD_REPO, UPD_BRANCH]
	if upd_base != "": url = upd_base + "/raw/x/y/project/g.gd"
	if http_ver.request(url) != OK:
		upd_state = "error"; upd_msg = "Could not reach GitHub to check for updates."

func _on_ver_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		upd_state = "error"
		upd_msg = "Could not check for updates (the repo may be private, or you're offline)."
		return
	var rx := RegEx.new(); rx.compile("const VERSION := \"([0-9.]+)\"")
	var m := rx.search(body.get_string_from_utf8())
	if m == null:
		upd_state = "error"; upd_msg = "Could not read the version number from GitHub."
		return
	upd_remote_ver = m.get_string(1)
	upd_state = "avail" if ver_gt(upd_remote_ver, G.VERSION) else "uptodate"

func ver_gt(a: String, b: String) -> bool:
	var pa := a.split("."); var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var na := int(pa[i]) if i < pa.size() else 0
		var nb := int(pb[i]) if i < pb.size() else 0
		if na != nb: return na > nb
	return false

func zip_path() -> String:
	return OS.get_user_data_dir() + "/update_download.zip"

# Everything is unpacked here first. user:// is the one place every platform lets a game write,
# so a 57MB download is never thrown away because the last file would not copy.
func stage_dir() -> String:
	return OS.get_user_data_dir() + "/update/project"

# Where the update wants to land: the project folder this copy is running from.
func upd_target() -> String:
	# an exported build (the Steam Deck binary) has no real res:// folder: its "game files" are the
	# folder the executable sits in
	if OS.has_feature("template"): return OS.get_executable_path().get_base_dir()
	return ProjectSettings.globalize_path("res://")

# The folder that holds project/, run-windows.bat and run-linux.sh - where a helper script goes.
func game_root() -> String:
	return upd_target().rstrip("/").get_base_dir()

func dir_writable(d: String) -> bool:
	var probe: String = d.path_join(".sf_probe")
	var fh := FileAccess.open(probe, FileAccess.WRITE)
	if fh == null: return false
	fh.store_8(1); fh.close()
	DirAccess.remove_absolute(probe)
	return true

func upd_writable() -> bool:
	return dir_writable(upd_target())

func exported_build() -> bool:
	if OS.has_feature("template"): return true
	return not OS.has_feature("editor") and not FileAccess.file_exists(upd_target().path_join("project.godot"))

# One screen that answers "why did it not update" without anybody having to guess.
func upd_report() -> String:
	var lines: Array = []
	lines.append("Summonforge Descent v%s (%s)" % [G.VERSION, G.VERSION_DATE])
	lines.append("Platform: %s   Build: %s" % [OS.get_name(), "exported" if exported_build() else ("editor" if OS.has_feature("editor") else "project folder")])
	lines.append("Game files: %s" % upd_target())
	lines.append("  writable: %s" % ("yes" if upd_writable() else "NO"))
	lines.append("Game folder: %s" % game_root())
	lines.append("  writable: %s" % ("yes" if dir_writable(game_root()) else "NO"))
	lines.append("Staging: %s" % stage_dir())
	lines.append("Repo: %s (%s)" % [UPD_REPO, UPD_BRANCH])
	if upd_remote_ver != "": lines.append("Newest on GitHub: v%s" % upd_remote_ver)
	if upd_diag != "": lines.append("Last result: %s" % upd_diag)
	return "\n".join(lines)

func upd_why() -> String:
	if OS.has_feature("editor"): return ""
	if exported_build() and not upd_writable():
		return "The game can't write to the folder it's in, so it can't replace itself. Move it somewhere like Home or Games."
	return ""

func start_install() -> void:
	upd_state = "downloading"; upd_pct = 0.0; upd_diag = ""
	upd.start(UPD_REPO, UPD_BRANCH, stage_dir(), upd_remote_ver)

# everything that changed is in the staging folder, and every file of it has been checked
func _on_fetched(ok: bool) -> void:
	if not ok:
		upd_diag = upd.why
		if upd.step == "failed" and upd.commit == "": start_zip(); return      # no file list to be had: the long way
		upd_state = "error"; upd_msg = "The download stopped part way. Try again and it'll carry on from where it got to."; return
	upd_state = "extracting"
	for i in 3: await get_tree().process_frame      # let the screen say so first: the next part takes a few seconds
	if exported_build(): install_packed(); return
	var fails: Array = []
	var n := 0
	for e in upd.need:
		var dp: String = upd_target().path_join(e[0])
		DirAccess.make_dir_recursive_absolute(dp.get_base_dir())
		var dh := FileAccess.open(dp, FileAccess.WRITE)
		if dh == null: fails.append("%s (write error %d)" % [dp, FileAccess.get_open_error()]); continue
		dh.store_buffer(FileAccess.get_file_as_bytes(stage_dir().path_join(e[0]))); dh.close(); n += 1
	upd_applied(upd.need.size(), n, upd.files.size() - upd.need.size(), fails)

func install_packed() -> void:
	var m: String = upd.install_exe(OS.get_executable_path(), upd_remote_ver)
	upd_diag = m if m != "" else "swapped in a new build: %s" % (("%d of %d files were new (%s)" % [upd.need.size(), upd.files.size(), upd.src]) if upd.commit != "" else "from the zip (%s)" % upd.why)
	if m == "":
		wipe(stage_dir()); upd_swapped = true; upd_state = "done"
		upd_msg = "Version %s is in. Close the game and start it again to play it.\n\nThe old one's still there, next to it, with .previous on the end." % upd_remote_ver
	else:
		upd_state = "error"
		upd_msg = "Everything downloaded, but the new build couldn't be put in place. Nothing's been changed.\n%s" % m

func wipe(d: String) -> void:
	if not d.begins_with(OS.get_user_data_dir().path_join("update")): return
	var da := DirAccess.open(d)
	if da == null: return
	for f in da.get_files(): DirAccess.remove_absolute(d.path_join(f))
	for s2 in da.get_directories(): wipe(d.path_join(s2))
	DirAccess.remove_absolute(d)

# the new build is asked to say this before it's allowed to replace the old one
func bootok() -> void:
	for sc in ["world", "combat", "cards", "hub"]:
		var ps: PackedScene = load("res://%s.tscn" % sc)
		if ps == null or not ps.can_instantiate() or not (load("res://%s.gd" % sc) as GDScript).can_instantiate(): print("BOOT FAILED at %s" % sc); get_tree().quit(1); return
	if Art.tex("title_land.png") == null or not Art.atlas.has("cl_oak1"): print("BOOT FAILED at the art"); get_tree().quit(1); return
	print("BOOTOK %s" % G.VERSION); get_tree().quit(0)

func start_zip() -> void:
	upd.step = "idle"; upd_state = "downloading"
	http_zip.download_file = zip_path()
	var url := "https://github.com/%s/archive/refs/heads/%s.zip" % [UPD_REPO, UPD_BRANCH]
	if http_zip.request(url) != OK:
		upd_state = "error"; upd_msg = "Could not start the download."
		upd_diag = "HTTPRequest.request() refused the URL"

# Copy one tree over another, skipping anything already identical. That matters more than it
# sounds: an update is a handful of changed .gd files out of 1400, and Windows will not let a
# running game overwrite a .png it currently has open. Touch only what changed and the art
# files - the ones that are locked - are never opened for writing at all.
var copy_skipped := 0

func same_file(a: String, b: String) -> bool:
	if not FileAccess.file_exists(b): return false
	var ah := FileAccess.open(a, FileAccess.READ)
	var bh := FileAccess.open(b, FileAccess.READ)
	if ah == null or bh == null: return false
	if ah.get_length() != bh.get_length(): return false
	return ah.get_buffer(ah.get_length()) == bh.get_buffer(bh.get_length())

func copy_tree(src: String, dst: String, fails: Array) -> int:
	var n := 0
	var da := DirAccess.open(src)
	if da == null:
		fails.append("cannot read %s" % src)
		return 0
	DirAccess.make_dir_recursive_absolute(dst)
	for f in da.get_files():
		var sp: String = src.path_join(f)
		var dp: String = dst.path_join(f)
		if same_file(sp, dp):
			copy_skipped += 1
			continue
		var sh := FileAccess.open(sp, FileAccess.READ)
		if sh == null:
			fails.append("%s (read error %d)" % [sp, FileAccess.get_open_error()])
			continue
		var buf := sh.get_buffer(sh.get_length()); sh.close()
		var dh := FileAccess.open(dp, FileAccess.WRITE)
		if dh == null:
			fails.append("%s (write error %d)" % [dp, FileAccess.get_open_error()])
			continue
		dh.store_buffer(buf); dh.close(); n += 1
	for sub in da.get_directories():
		if sub.begins_with("."): continue
		n += copy_tree(src.path_join(sub), dst.path_join(sub), fails)
	return n

# When the game cannot overwrite its own files, it leaves a script that can, to be run with the
# game closed. Windows holds open files more tightly than Linux does, which is the usual reason.
func write_helper() -> String:
	var win: bool = OS.get_name() == "Windows"
	var name: String = "apply_update.bat" if win else "apply_update.sh"
	var body := ""
	if win:
		body = "@echo off\r\ncd /d \"%~dp0\"\r\necho Applying the Summonforge Descent update...\r\nxcopy /E /Y /I \"" + stage_dir().replace("/", "\\") + "\\*\" \"project\\\"\r\necho.\r\necho Done. Start the game with run-windows.bat.\r\npause\r\n"
	else:
		body = "#!/bin/bash\ncd \"$(dirname \"$0\")\"\necho \"Applying the Summonforge Descent update...\"\ncp -r \"" + stage_dir() + "/.\" project/\necho \"Done. Start the game with ./run-linux.sh\"\n"
	for dir in [game_root(), OS.get_user_data_dir()]:
		var path: String = dir.path_join(name)
		var fh := FileAccess.open(path, FileAccess.WRITE)
		if fh == null: continue
		fh.store_string(body); fh.close()
		if not win: OS.execute("chmod", ["+x", path])
		return path
	return ""

func _on_zip_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	http_zip.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		upd_state = "error"; upd_msg = "The download failed. Check your connection and try again."
		upd_diag = "download result %d, HTTP %d" % [result, code]
		return
	upd_state = "extracting"
	var zr := ZIPReader.new()
	if zr.open(zip_path()) != OK:
		upd_state = "error"; upd_msg = "Could not open the downloaded update."
		upd_diag = "ZIPReader could not open %s" % zip_path()
		return
	# 1. unpack into user://, which always works
	var staged := 0
	var stage_fail := ""
	for path in zr.get_files():
		if path.ends_with("/"): continue
		var idx := path.find("/project/")
		if idx < 0: continue
		var rel: String = path.substr(idx + "/project/".length())
		if rel == "": continue
		var dest: String = stage_dir().path_join(rel)
		DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
		var fh := FileAccess.open(dest, FileAccess.WRITE)
		if fh == null:
			if stage_fail == "": stage_fail = "%s (error %d)" % [dest, FileAccess.get_open_error()]
			continue
		fh.store_buffer(zr.read_file(path)); fh.close(); staged += 1
	zr.close()
	DirAccess.remove_absolute(zip_path())
	if staged == 0:
		upd_state = "error"
		if stage_fail != "":
			upd_msg = "The update downloaded but could not be unpacked. %s" % stage_fail
			upd_diag = "staging failed: %s" % stage_fail
		else:
			upd_msg = "The download had no project files in it. The repo layout may have changed."
			upd_diag = "zip contained no /project/ entries"
		return
	# 2. then put it where the game actually reads from: a new executable for the packed build, the project folder otherwise
	if exported_build():
		upd.files = []; upd.need = []; upd.stage = stage_dir()
		list_stage(stage_dir(), "")
		install_packed(); return
	var fails: Array = []
	copy_skipped = 0
	var applied: int = copy_tree(stage_dir(), upd_target(), fails)
	upd_applied(staged, applied, copy_skipped, fails)

func list_stage(d: String, rel: String) -> void:
	var da := DirAccess.open(d)
	if da == null: return
	for f in da.get_files():
		if rel + f in upd.LEAVE_OUT: continue
		var b := FileAccess.get_file_as_bytes(d.path_join(f))
		upd.files.append([rel + f, upd.git_sha(b), b.size()])
	for s2 in da.get_directories(): list_stage(d.path_join(s2), rel + s2 + "/")

func upd_applied(staged: int, applied: int, skipped: int, fails: Array) -> void:
	if fails.is_empty():
		upd_state = "done"
		if applied == 0:
			upd_msg = "You already had every file of v%s. Nothing needed changing." % upd_remote_ver
		else:
			upd_msg = "Updated to v%s. %d file%s changed, %d already matched. Restart the game to play it." % [upd_remote_ver, applied, "" if applied == 1 else "s", skipped]
		upd_diag = "copied %d changed files in place, skipped %d identical" % [applied, skipped]
		return
	# 3. and if it cannot, leave something behind that can
	var helper := write_helper()
	upd_state = "done"
	upd_diag = "staged %d, copied %d, skipped %d identical, %d would not write: %s" % [staged, applied, skipped, fails.size(), String(fails[0]) if not fails.is_empty() else "-"]
	if helper != "":
		upd_msg = "v%s is mostly in: %d of %d files updated.\n\n%d would not overwrite while the game is running - Windows locks the art files it has open.\n\nClose the game, then run:\n%s" % [upd_remote_ver, applied, applied + fails.size(), fails.size(), helper]
	else:
		upd_msg = "v%s is downloaded to:\n%s\n\nThis copy could not overwrite its own files. Copy that folder over your own project folder by hand, with the game closed." % [upd_remote_ver, stage_dir()]

func _process(d: float) -> void:
	t += d
	secret_t -= d
	if page == "credits":
		cred_hold -= d
		if cred_hold <= 0.0: cred_y = minf(cred_max, cred_y + d * 26.0)
	frames += 1
	if upd_state == "downloading": upd_pct = upd.pct()
	if shot != "" and frames == 20:
		get_viewport().get_texture().get_image().save_png("res://shot_title_%s.png" % shot); get_tree().quit(0)
	queue_redraw()

# ---- the scene behind the menu: dusk over Lanternrest (tools/bake_title.py). The pictures are baked; what moves is drawn here
const LAMPS := [Vector2(430, 517), Vector2(474, 523), Vector2(532, 523), Vector2(578, 519), Vector2(604, 497), Vector2(640, 521), Vector2(700, 525), Vector2(776, 527), Vector2(812, 511), Vector2(596, 545), Vector2(640, 563)]
const CHIMNEYS := [Vector2(445, 462), Vector2(706, 450), Vector2(790, 446)]
const ARCH := Vector2(690, 668)
const FIRE := Vector2(478, 682)
func glow(at: Vector2, r: float, c: Color, a: float) -> void:
	Art.glow(self, at, r, c, a)

func draw_scene() -> void:
	var sky := Art.tex("title_sky.png")
	var land := Art.tex("title_land.png")
	var cl := Art.tex("title_cloud.png")
	if sky == null or land == null or cl == null: draw_rect(Rect2(0, 0, 1280, 720), Color("1c2250")); return
	draw_rect(Rect2(0, 0, 1280, 720), Color("ffe2aa")); draw_texture(sky, Vector2.ZERO)
	for i in 70:
		var sp := Vector2(floorf(fmod(float(i) * 211.7, 1280.0) / 2.0) * 2.0, floorf(fmod(float(i) * 61.3 + float(i * i) * 3.1, 230.0) / 2.0) * 2.0)
		var big: bool = i % 9 == 0
		draw_rect(Rect2(sp, Vector2(4, 4) if big else Vector2(2, 2)), Color(1.0, 0.98, 0.90, clampf((0.45 + 0.4 * sin(t * (0.9 + fmod(float(i) * 0.37, 1.2)) + float(i))) * (1.0 - sp.y / 260.0), 0.0, 1.0)))
	var sh: float = fmod(t, 11.0)                       # one goes over now and then
	if sh < 0.7:
		var sa := Vector2(260.0 + 420.0 * float(int(t / 11.0) % 3), 30.0) + Vector2(420, 130) * sh
		draw_line(sa, sa - Vector2(60, 18) * minf(1.0, sh * 4.0), Color(1, 1, 0.92, 0.8 * (1.0 - sh / 0.7)), 2.0)
	for k in 3: draw_texture(cl, Vector2(floorf(fmod(t * 5.0, 768.0) / 2.0) * 2.0 - 768.0 + float(k) * 768.0, 24.0), Color(1, 1, 1, 0.62))
	draw_texture(land, Vector2.ZERO)
	# Lanternrest: the lamps breathe, and somebody always has the fire in
	for i in LAMPS.size():
		var a: float = 0.30 + 0.07 * sin(t * 2.3 + float(i) * 1.9)
		glow(LAMPS[i], 20.0, Color(1.0, 0.80, 0.44), a)
	for i in CHIMNEYS.size():
		for k in 5:
			var u: float = fposmod(t * 0.13 + float(k) * 0.2 + float(i) * 0.31, 1.0)
			draw_circle(Vector2(CHIMNEYS[i]) + Vector2(u * 26.0 + sin(t * 0.8 + float(k) * 2.0) * 3.0, -u * 54.0), 2.0 + u * 6.0, Color(0.80, 0.76, 0.88, 0.22 * (1.0 - u)))
	# home: light from the two windows across the step
	for wx in [128.0, 246.0]: glow(Vector2(wx, 566), 46.0, Color(1.0, 0.76, 0.40), 0.26 + 0.03 * sin(t * 3.1 + wx))
	for k in 5:
		var hu: float = fposmod(t * 0.11 + float(k) * 0.2, 1.0)
		draw_circle(Vector2(222.0 + hu * 34.0 + sin(t * 0.7 + float(k)) * 4.0, 424.0 - hu * 76.0), 3.0 + hu * 9.0, Color(0.80, 0.76, 0.88, 0.20 * (1.0 - hu)))
	# the way down
	var pl: float = 0.5 + 0.5 * sin(t * 1.4)
	glow(ARCH + Vector2(0, -10), 92.0, Color(0.44, 0.98, 0.92), 0.20 + 0.08 * pl)
	for k in 12:
		var au: float = fposmod(t * 0.22 + float(k) / 12.0, 1.0)
		var ap := ARCH + Vector2(sin(float(k) * 2.4 + t * 0.6) * 34.0 * (1.0 - au * 0.5), -au * 108.0)
		draw_rect(Rect2((ap / 2.0).floor() * 2.0, Vector2(2, 2) if k % 3 else Vector2(4, 4)), Color(0.72, 1.0, 0.94, 0.75 * sin(au * PI)))
	# you and your companion, with a fire going
	var fp: Vector2 = FIRE
	var tms: float = t * 1000.0
	glow(fp + Vector2(0, -8), 118.0 + 5.0 * sin(t * 7.0), Color(1.0, 0.58, 0.24), 0.36)
	for q in [Vector2(-58, 2), Vector2(66, 2)]: draw_colored_polygon(oval(fp + q, Vector2(20, 5)), Color(0.02, 0.06, 0.10, 0.38))
	Art.person(self, G.look_sheet(), fp + Vector2(-58, 2), Vector2.RIGHT, false, tms, 2.0)
	Art.totem_fight(self, fp + Vector2(66, 2), Vector2.LEFT, false, 0.0, tms, 3)
	for q in [[Vector2(-17, 5), Vector2(17, -3)], [Vector2(-17, -3), Vector2(17, 5)]]: draw_line(fp + q[0], fp + q[1], Color("2a1a18"), 10.0); draw_line(fp + q[0] + Vector2(0, -1), fp + q[1] + Vector2(0, -1), Color("7a4a2c"), 6.0)
	for lay in [[22.0, 46.0, Color("d8482c")], [16.0, 36.0, Color("ff8a34")], [10.0, 25.0, Color("ffd24e")], [5.0, 14.0, Color("fff4c0")]]:
		for x in range(-int(lay[0]), int(lay[0]), 2):          # tongues of flame, two pixels at a time
			var nx: float = float(x) / float(lay[0])
			var hh: float = float(lay[1]) * (1.0 - nx * nx) * (0.72 + 0.28 * sin(t * 9.0 + float(x) * 0.34) * cos(t * 6.3 + float(x) * 0.21))
			if hh > 2.0: draw_rect(Rect2(fp.x + float(x), fp.y - floorf(hh / 2.0) * 2.0, 2, floorf(hh / 2.0) * 2.0), lay[2])
	for k in 9:
		var et: float = fposmod(t * 0.45 + float(k) * 0.37, 1.0)
		draw_rect(Rect2(((fp + Vector2(sin(t * 1.7 + float(k) * 1.3) * 16.0, -26.0 - et * 96.0)) / 2.0).floor() * 2.0, Vector2(2, 2)), Color("ffce7a", (1.0 - et) * 0.9))
	for i in 14:                                               # fireflies over the grass
		var fl := Vector2(fposmod(float(i) * 173.0, 1240.0) + sin(t * 0.5 + float(i) * 1.7) * 34.0, 616.0 + fposmod(float(i) * 37.0, 70.0) + cos(t * 0.43 + float(i)) * 16.0)
		var fa: float = maxf(0.0, sin(t * 1.3 + float(i) * 2.1))
		draw_circle(fl, 6.0, Color(0.80, 1.0, 0.50, 0.14 * fa)); draw_rect(Rect2((fl / 2.0).floor() * 2.0, Vector2(2, 2)), Color(0.92, 1.0, 0.66, fa))

func oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 20: o.append(c + Vector2(cos(float(i) / 20.0 * TAU) * r.x, sin(float(i) / 20.0 * TAU) * r.y))
	return o

func shadow_text(f: Font, at: Vector2, s: String, al: HorizontalAlignment, w: float, sz: int, c: Color) -> void:
	draw_string_outline(f, at, s, al, w, Art.fit_sz(f, s, w, sz), 5, Color(0.05, 0.05, 0.13, 0.8 * c.a)); Art.ds(self, f, at, s, al, w, sz, c)

func _draw() -> void:
	if Art.txt_on: Art.txt.clear()
	var f := ThemeDB.fallback_font
	draw_scene()
	if not page in ["main", "confirm"]: draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.05, 0.13, 0.55))
	if not page in ["controls", "credits", "update", "upddiag"]:
		var lg := Art.tex("title_logo.png")
		if lg != null: draw_texture(lg, Vector2(56, 30.0 + roundf(sin(t * 0.8) * 1.5) * 2.0))
	if page == "controls":
		Inp.draw_controls(self, Rect2(240, 160, 800, 470)); return
	if page == "credits":
		draw_credits(f); return
	if page == "update": draw_update(f)
	if page == "upddiag": draw_upddiag(f)
	var its := items()
	var head: String = {"main": "", "confirm": "Start a new game? Your current save will be replaced.", "options": "OPTIONS", "comfort": "READING AND COMFORT", "extras": "EXTRAS", "update": "", "upddiag": ""}[page]
	var p_top: float = row_top() - 30.0 - (40.0 if head != "" else 0.0)
	var p_bot: float = (row(its.size() - 1).end.y + 18.0) if its.size() > 0 else 400.0
	var px: float = row(0).position.x - 30.0
	var panel_r := Rect2(px, p_top, 400, p_bot - p_top)
	draw_rect(panel_r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, panel_r, 0.92)
	if head != "": Art.ds(self, f, Vector2(px + 10.0, 292), head, HORIZONTAL_ALIGNMENT_CENTER, 380, 15 if page == "confirm" else 18, Art.UI_BRASS)
	for i in its.size():
		var r := row(i)
		Art.button(self, r, i == sel)
		Art.ds(self, f, r.position + Vector2(0, r.size.y * 0.5 + 7.0), its[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Art.UI_BRASS_INK if i == sel else Art.UI_INK)
		if i == sel:
			var pulse: float = 0.7 + 0.3 * sin(t * 6.0)
			for sx in [-14.0, r.size.x + 14.0]:
				var gp: Vector2 = r.position + Vector2(sx, r.size.y * 0.5)
				draw_colored_polygon(PackedVector2Array([gp + Vector2(-5, 0), gp + Vector2(0, -5), gp + Vector2(5, 0), gp + Vector2(0, 5)]), Color(Art.UI_BRASS, pulse))
	if secret_t > 0.0:
		draw_rect(Rect2(240, 640, 800, 40), Color(0, 0, 0, 0.6 * clampf(secret_t, 0.0, 1.0)))
		Art.ds(self, f, Vector2(0, 666), secret_msg, HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Color(Art.UI_BRASS, clampf(secret_t, 0.0, 1.0)))
	shadow_text(f, Vector2(0, 708), "v%s  ·  %s" % [G.VERSION, G.VERSION_DATE], HORIZONTAL_ALIGNMENT_CENTER, 1280, 13, Color(1, 0.98, 0.9, 0.85))
	if page == "main" and Save.recovered:
		shadow_text(f, Vector2(56, 254), "Your last save could not be read, so the backup copy was loaded.", HORIZONTAL_ALIGNMENT_CENTER, 938, 15, Color("ffb48a"))
	if page == "main" and has_game():
		shadow_text(f, Vector2(56, 226), "Day %d  ·  %s  ·  %d gold  ·  %d guardians down  ·  Valley Record %d%%%s" % [int(G.s.day), G.season_name(), int(G.s.gold), int(G.s.bosses), int(floor(G.valley_pct())), "  ·  The lamps are lit" if G.flag_get("ending") else ""], HORIZONTAL_ALIGNMENT_CENTER, 938, 17, Color(1, 0.98, 0.9))

# the credits roll by themselves inside the panel; up and down move them by hand
var cred_y := 0.0
var cred_max := 0.0
var cred_hold := 2.5
func credit_rows(f: Font) -> Array:
	var out: Array = []
	for ln in FileAccess.get_file_as_string("res://credits.txt").split("\n"):
		if ln.strip_edges() == "": out.append(["", false]); continue
		var big: bool = ln == ln.to_upper()
		for w in wrap_text(f, ln, 730.0, 22 if big else 16): out.append([w, big])
	return out

func draw_credits(f: Font) -> void:
	var r := Rect2(240, 150, 800, 440)
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.94)
	var rows: Array = credit_rows(f)
	cred_max = maxf(0.0, float(rows.size()) * 26.0 - 340.0)
	var y: float = 200.0 - cred_y
	for q in rows:
		if y > 180.0 and y < 552.0:
			var a: float = clampf(minf((y - 178.0) / 22.0, (554.0 - y) / 22.0), 0.0, 1.0)
			Art.ds(self, f, Vector2(240, y), q[0], HORIZONTAL_ALIGNMENT_CENTER, 800, 22 if q[1] else 16, Color(Art.UI_BRASS if q[1] else Art.UI_INK, a))
		y += 26.0
	Art.ds(self, f, Vector2(240, 576), "Up and down to scroll. Any button to go back", HORIZONTAL_ALIGNMENT_CENTER, 800, 13, Art.UI_MUTED)

func draw_update(f: Font) -> void:
	var msg_lines: int = wrap_text(f, upd_msg, 860.0, 17).size() if upd_msg != "" else 1
	var r := Rect2(190, 150, 900, maxf(196.0, 150.0 + float(msg_lines) * 22.0))
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.94)
	Art.ds(self, f, Vector2(190, 182), "UPDATING THE GAME", HORIZONTAL_ALIGNMENT_CENTER, 900, 20, Art.UI_BRASS)
	Art.ds(self, f, Vector2(190, 208), "You have version %s (%s)." % [G.VERSION, G.VERSION_DATE], HORIZONTAL_ALIGNMENT_CENTER, 900, 14, Art.UI_MUTED)
	var status := ""
	var col := Art.UI_INK
	match upd_state:
		"idle": status = "Checks GitHub for a newer version and installs it automatically."
		"checking": status = "Checking GitHub for a newer version..."
		"uptodate": status = "You're already on the latest version."
		"avail": status = "Version %s is available." % upd_remote_ver; col = Art.UI_BRASS
		"downloading": status = upd.line() if upd.step != "idle" else "Downloading everything... %.1f MB so far" % (float(http_zip.get_downloaded_bytes()) / 1048576.0)
		"extracting": status = "Putting it in place. This takes a few seconds..."
		"done": status = upd_msg; col = Art.UI_BRASS
		_: status = upd_msg; col = Color("e08a5a")
	# long diagnostics need wrapping, or the useful half of the message runs off the panel
	var y := 242.0
	for line in wrap_text(f, status, 860.0, 17):
		Art.ds(self, f, Vector2(190, y), line, HORIZONTAL_ALIGNMENT_CENTER, 900, 17, col)
		y += 22.0
	if upd_state == "downloading":                      # something that moves, so you can see it hasn't stopped
		var bar := Rect2(390, y - 8.0, 500, 14)
		draw_rect(bar.grow(3), Color("0c1a1c")); draw_rect(bar, Color("24464a"))
		if upd.step == "fetch": draw_rect(Rect2(bar.position, Vector2(bar.size.x * upd_pct, 14)), Color("e8b04a")); draw_rect(Rect2(bar.position, Vector2(bar.size.x * upd_pct, 4)), Color("ffe08a"))
		var gx: float = fposmod(t * 260.0, 560.0) - 60.0
		var x0: float = maxf(0.0, gx); var x1: float = minf(500.0, gx + 60.0)
		if x1 > x0: draw_rect(Rect2(bar.position + Vector2(x0, 0), Vector2(x1 - x0, 14)), Color(1, 1, 1, 0.16))
		y += 26.0
	if not upd_state in ["idle", "checking", "uptodate", "avail"]: return
	Art.ds(self, f, Vector2(190, y + 8.0), "Installs into: %s" % upd_target(), HORIZONTAL_ALIGNMENT_CENTER, 900, 11, Art.UI_MUTED)
	Art.ds(self, f, Vector2(190, y + 26.0), "Needs an internet connection. Your saves are kept either way.", HORIZONTAL_ALIGNMENT_CENTER, 900, 12, Art.UI_MUTED)

# Everything anybody needs in order to work out why an update did or did not land, on one
# screen, copyable. Cheaper than a conversation across three days and two time zones.
func draw_upddiag(f: Font) -> void:
	var rep: Array = upd_report().split("\n")
	var r := Rect2(130, 244, 1020, 52.0 + float(rep.size()) * 19.0)
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.95)
	Art.ds(self, f, Vector2(130, 272), "UPDATE DETAILS", HORIZONTAL_ALIGNMENT_CENTER, 1020, 18, Art.UI_BRASS)
	var y := 298.0
	for line in rep:
		var ln: String = String(line)
		var col: Color = Art.UI_INK
		if ln.contains("NO"): col = Color("e08a5a")
		elif ln.begins_with("  "): col = Art.UI_MUTED
		Art.ds(self, f, Vector2(156, y), ln, HORIZONTAL_ALIGNMENT_LEFT, 980, 13, col)
		y += 19.0

func wrap_text(f: Font, s: String, w: float, sz: int) -> Array:
	# an explicit newline in the message is a break the writer meant; honour it before wrapping
	if s.contains("\n"):
		var all: Array = []
		for part in s.split("\n"):
			if part.strip_edges() == "": all.append("")
			else: all.append_array(wrap_text(f, part, w, sz))
		return all
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var t2: String = word if line == "" else line + " " + word
		if Art.tw(f, t2, sz) > w and line != "":
			out.append(line); line = word
		else:
			line = t2
	if line != "": out.append(line)
	return out

func konami_feed(ev: InputEvent) -> void:
	var k := ""
	for a in ["up", "down", "left", "right"]:
		if ev.is_action_pressed(a): k = a
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_B: k = "b"
		elif ev.physical_keycode == KEY_A: k = "a"
	if k == "": return
	code_in.append(k)
	if code_in.size() > KONAMI.size(): code_in.pop_front()
	if code_in == KONAMI:
		code_in.clear(); secret_t = 6.0
		if has_game() and not bool(G.s.get("konami", false)):
			G.s.konami = true; G.s.gold += 77; G.save()
			secret_msg = "You found the old code! A little gift is waiting in your pocket: +77 gold."
		else:
			secret_msg = "You found the old code! Cloudwing nods approvingly."


# ---- title-screen checks. The hub had no harness of its own, and the Options page quietly grew
# past the bottom of the screen when Credits was added to it.
var t_pass := 0
var t_fail := 0
func tcheck(name: String, ok: bool) -> void:
	if ok: t_pass += 1; print("PASS  ", name)
	else: t_fail += 1; print("FAIL  ", name)

# A live end-to-end run of the updater against the real GitHub, printing what happened at every
# step. Not in the normal suite because it needs the network and moves 57MB; run it with
# --updtest when the updater itself is the thing in question.
func updtest() -> void:
	print("UPDTEST --- the report this copy would show ---")
	for line in upd_report().split("\n"): print("UPDTEST   " + String(line))
	print("UPDTEST --- checking GitHub ---")
	check_update()
	var waited := 0.0
	while upd_state == "checking" and waited < 45.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	print("UPDTEST check: state=%s remote=%s msg=%s" % [upd_state, upd_remote_ver, upd_msg])
	if upd_state != "avail" and upd_state != "uptodate":
		print("UPDTEST RESULT: FAILED at the version check"); get_tree().quit(1); return
	print("UPDTEST --- downloading and installing ---")
	start_install()
	waited = 0.0
	while (upd_state == "downloading" or upd_state == "extracting") and waited < 600.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	print("UPDTEST install: state=%s after %.0fs" % [upd_state, waited])
	for line2 in upd_msg.split("\n"): print("UPDTEST   " + String(line2))
	print("UPDTEST diag: %s" % upd_diag)
	print("UPDTEST staged g.gd present: %s" % str(FileAccess.file_exists(stage_dir().path_join("g.gd"))))
	print("UPDTEST RESULT: %s" % ("OK" if upd_state == "done" else "FAILED"))
	get_tree().quit(0 if upd_state == "done" else 1)

func selftest() -> void:
	for pg in ["main", "options", "comfort", "extras", "confirm", "update"]:
		page = pg
		var n: int = items().size()
		tcheck("%s has rows" % pg, n > 0)
		for i in n:
			var r: Rect2 = row(i)
			tcheck("%s row %d fits above the version line" % [pg, i], r.end.y <= 690.0)
			tcheck("%s row %d is tall enough to read" % [pg, i], r.size.y >= 32.0)
			tcheck("%s row %d starts on screen" % [pg, i], r.position.y >= 240.0)
		for i in range(1, n):
			tcheck("%s row %d does not overlap the one above" % [pg, i], row(i).position.y >= row(i - 1).end.y - 1.0)
		tcheck("%s label is not empty" % pg, String(items()[0][0]).strip_edges() != "")
	page = "options"
	tcheck("a long menu tightens its rows", row_pitch() < 58.0)
	page = "main"
	tcheck("a short menu keeps the full pitch", row_pitch() <= 58.0 and row_pitch() > 40.0)
	# one click, one button: every few pixels down the menu, on every page. Anything that only changes the page really
	# does it (that's what used to go wrong); anything that leaves the game or starts one is only noted down
	for pg2 in ["main", "extras", "confirm", "options", "update", "upddiag"]:
		var wrong := 0
		for y in range(240, 700, 3):
			page = pg2; sel = 0; upd_state = "uptodate"; went = []
			var want: Array = []
			for i in range(items().size() - 1, -1, -1): if row(i).has_point(Vector2(640, y)): want = [String(items()[i][1])]
			dry = want.is_empty() or not want[0] in ["options", "extras", "back", "update", "upd_diag", "updback", "controls", "credits"]
			click_at(Vector2(640, y))
			if went != want: wrong += 1
		dry = false
		tcheck("%s: a click presses the one button under it and nothing else" % pg2, wrong == 0)
	upd_state = "idle"
	page = "credits"; cred_y = 0.0
	var cr_rows: Array = credit_rows(ThemeDB.fallback_font)
	tcheck("every credits line fits its panel", cr_rows.size() > 15 and cr_rows.all(func(q): return Art.tw(ThemeDB.fallback_font, q[0], 22 if q[1] else 16) <= 760.0))
	page = "main"
	tcheck("credits text ships with the game", FileAccess.get_file_as_string("res://credits.txt").length() > 50)
	tcheck("a newer version is offered", ver_gt("0.36.0", "0.35.0") and ver_gt("1.0.0", "0.99.9"))
	tcheck("the same version is not", not ver_gt("0.36.0", "0.36.0"))
	tcheck("an older one is not", not ver_gt("0.35.0", "0.36.0"))
	tcheck("a shorter version string still compares", ver_gt("0.36", "0.35.9") and not ver_gt("0.35", "0.35.0"))
	for zp in ["summonforge-descent-main/project/g.gd", "repo-main/project/art/sfx/coin.ogg"]:
		var zi: int = zp.find("/project/")
		tcheck("zip entry maps to a file: " + zp, zi > 0 and zp.substr(zi + 9) != "")
	tcheck("a zip entry outside project/ is skipped", "repo-main/README.md".find("/project/") < 0)
	tcheck("the update target is a real path", upd_target() != "")
	# ---- the updater's own plumbing, which is what the PC copy was tripping over
	page = "update"
	for st in ["idle", "uptodate", "avail", "done", "error"]:
		upd_state = st
		var ids: Array = []
		for it in items(): ids.append(String(it[1]))
		tcheck("the %s update page offers a way to see the details" % st, ids.has("upd_diag"))
	upd_state = "idle"
	page = "upddiag"
	tcheck("the details page has rows and a way back", items().size() == 2 and String(items()[0][1]) == "upd_copy")
	var rep := upd_report()
	for want in ["Platform:", "Build:", "Game files:", "writable:", "Staging:", "Repo:"]:
		tcheck("the report states %s" % want.rstrip(":"), rep.contains(want))
	tcheck("the report names this version", rep.contains(G.VERSION))
	tcheck("the report is one line per fact, not a wall", rep.split("\n").size() >= 8)
	tcheck("staging goes somewhere always writable, not into the game folder", stage_dir().begins_with(OS.get_user_data_dir()) and not stage_dir().begins_with(upd_target()))
	tcheck("the game folder is the parent of the project folder", upd_target().rstrip("/").begins_with(game_root()))
	if OS.has_feature("template"):
		tcheck("an exported build knows it is one, and points at its own folder", exported_build() and upd_target() == OS.get_executable_path().get_base_dir())
	else:
		tcheck("a project folder build is not mistaken for an exported one", not exported_build())
	tcheck("a project folder build is writable and so needs no excuse", upd_writable() and upd_why() == "")
	# the copy-in-place walk, against real files
	var tsrc: String = OS.get_user_data_dir() + "/t_src"
	var tdst: String = OS.get_user_data_dir() + "/t_dst"
	DirAccess.make_dir_recursive_absolute(tsrc.path_join("sub"))
	for tf in [tsrc.path_join("a.gd"), tsrc.path_join("sub/b.gd")]:
		var th := FileAccess.open(tf, FileAccess.WRITE); th.store_string("x"); th.close()
	var tfails: Array = []
	copy_skipped = 0
	var tn: int = copy_tree(tsrc, tdst, tfails)
	tcheck("copying in place walks subfolders and reports no trouble", tn == 2 and tfails.is_empty() and FileAccess.file_exists(tdst.path_join("sub/b.gd")))
	# the whole Windows fix: a second run must not reopen a single file for writing
	copy_skipped = 0
	var t2fails: Array = []
	var tn2: int = copy_tree(tsrc, tdst, t2fails)
	tcheck("a file that already matches is left alone, not overwritten", tn2 == 0 and copy_skipped == 2 and t2fails.is_empty())
	var ch := FileAccess.open(tsrc.path_join("a.gd"), FileAccess.WRITE); ch.store_string("changed"); ch.close()
	copy_skipped = 0
	var t3fails: Array = []
	var tn3: int = copy_tree(tsrc, tdst, t3fails)
	tcheck("only the file that changed gets written", tn3 == 1 and copy_skipped == 1 and FileAccess.get_file_as_string(tdst.path_join("a.gd")) == "changed")
	tcheck("a file of a different length is never called identical", not same_file(tsrc.path_join("a.gd"), tsrc.path_join("sub/b.gd")))
	tcheck("a file that is not there yet is never called identical", not same_file(tsrc.path_join("a.gd"), tsrc.path_join("nothing.gd")))
	var bfails: Array = []
	tcheck("copying from a folder that is not there says so rather than claiming success", copy_tree(tsrc + "_nope", tdst, bfails) == 0 and bfails.size() == 1)
	for tf2 in ["a.gd", "sub/b.gd"]:
		DirAccess.remove_absolute(tsrc.path_join(tf2)); DirAccess.remove_absolute(tdst.path_join(tf2))
	DirAccess.remove_absolute(tsrc.path_join("sub")); DirAccess.remove_absolute(tdst.path_join("sub"))
	DirAccess.remove_absolute(tsrc); DirAccess.remove_absolute(tdst)
	# fetching only what changed (upd.gd), and building a packed copy of the game
	tcheck("a file's fingerprint is the one git gives it", upd.git_sha("hello\n".to_utf8_buffer()) == "ce013625030ba8dba906f756967f9e9ca394464a" and upd.git_sha(PackedByteArray()) == "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391")
	upd.src = "api"; upd.step = "list"; upd._on_list(HTTPRequest.RESULT_SUCCESS, 403, PackedStringArray(), PackedByteArray())
	tcheck("no file list: it says so, and tries the zip", upd.why.contains("403") and upd_state == "downloading" and http_zip.download_file != "")
	http_zip.cancel_request(); http_zip.download_file = ""; upd_state = "idle"
	var big: Array = []
	for i in 60: big.append({"path": "project/f%d.gd" % i, "type": "blob", "sha": "x", "size": 10})
	big.append({"path": "project/../../evil.sh", "type": "blob", "sha": "x", "size": 10}); big.append({"path": "README.txt", "type": "blob", "sha": "x", "size": 10})
	upd.files = []; upd.step = "list"; upd._on_list(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify({"sha": "abc", "tree": big}).to_utf8_buffer())
	tcheck("the file list: the game's own files, and nothing that climbs out of the folder", upd.step == "compare" and upd.files.size() == 60)
	var mani: Array = []
	for i in 60: mani.append(["f%d.gd" % i, "x", 10])
	mani.append(["../evil.sh", "x", 10])
	upd.src = "manifest"; upd.want = "9.9.9"; upd.files = []; upd.step = "list"; upd._on_list(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify({"version": "9.9.9", "files": mani}).to_utf8_buffer())
	tcheck("the repo's own list reads the same way", upd.step == "compare" and upd.files.size() == 60)
	upd.src = "api"; upd.step = "fetch"; upd.bytes_all = 200; upd.bytes_done = 50; upd.left = 3
	tcheck("the progress line moves with the bytes", int(upd.pct() * 100.0) == 25 and upd.line().contains("25%") and upd.line().contains("3 files"))
	upd.step = "idle"; upd.files = []; upd.commit = ""; upd.why = ""
	tcheck("a file with no pack in it is never cut up", upd.pack_at(tsrc) == 0)
	# the helper script, which is the whole fix for a copy that cannot overwrite itself
	var hp := write_helper()
	tcheck("a helper script gets written somewhere", hp != "" and FileAccess.file_exists(hp))
	if hp != "":
		var hb: String = FileAccess.get_file_as_string(hp)
		tcheck("the helper script is named for the platform", hp.ends_with(".bat" if OS.get_name() == "Windows" else ".sh"))
		tcheck("the helper script copies the staged files into the project folder", hb.contains(stage_dir().replace("/", "\\") if OS.get_name() == "Windows" else stage_dir()) and hb.contains("project"))
		tcheck("the helper script says what to do afterwards", hb.to_lower().contains("done"))
		DirAccess.remove_absolute(hp)
	page = "main"; upd_state = "idle"
	tcheck("long update messages wrap", wrap_text(ThemeDB.fallback_font, "word ".repeat(60), 860.0, 17).size() > 1)
	print("hub selftest: %d pass, %d fail" % [t_pass, t_fail])
	get_tree().quit()

func texts() -> void:      # dev: hub.tscn -- --texts: every page, at both sizes; lists what's cut off or covered (v4.9)
	set_process(false); Art.txt_on = true; Inp.rb = -1; RenderingServer.render_loop_enabled = false; var n := 0; var tn := 0
	for big in [false, true]:
		if Save.big_text() != big: Save.comfort_flip("big_text")
		for pg in ["main", "confirm", "options", "comfort", "extras", "controls", "credits", "update", "upddiag"]:
			for us in (["idle", "checking", "uptodate", "avail", "downloading", "extracting", "done", "failed"] if pg == "update" else [""]):
				page = pg; sel = 0; upd_state = us if us != "" else "idle"; upd_remote_ver = "10.10.10"; upd_msg = "The update didn't finish: the connection dropped part of the way through. Nothing has been changed. Try it again when you've a better signal, or download the zip from the link in the readme." if us in ["done", "failed"] else ""
				queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; Art.txt_faults(("L" if big else "n") + pg + " " + us); n += 1; tn += Art.txt.size()
	print("TEXTS looked at %d screens, %d pieces of writing" % [n, tn]); Art.txt_on = false
	if Save.big_text(): Save.comfort_flip("big_text")
	get_tree().quit(0)
