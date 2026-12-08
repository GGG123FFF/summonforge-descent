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

# ---- update checker: reads the live VERSION off the public GitHub repo and, if it's newer,
# downloads the repo zip and drops its project/ files straight over this running copy. Only
# works once the repo is public (an anonymous request to a private repo just gets refused).
const UPD_REPO := "GGG123FFF/summonforge-descent"
const UPD_BRANCH := "main"
var http_ver: HTTPRequest
var http_zip: HTTPRequest
var upd_state := "idle"   # idle, checking, uptodate, avail, downloading, extracting, done, error
var upd_remote_ver := ""
var upd_msg := ""
var upd_pct := 0.0

func has_game() -> bool:
	return Save.data.has("g") and bool(G.s.get("intro", false))

func items() -> Array:
	match page:
		"confirm": return [["Yes, start over", "new"], ["No, keep my save", "back"]]
		"options": return [[Mus.label(), "music"], [Sfx.label(), "sfx"], ["Window: %s" % ("fullscreen" if Save.is_fullscreen() else "windowed"), "full"], ["Controls", "controls"], ["Set your own buttons", "rebind"], ["Updating the game", "update"], ["Credits", "credits"], ["Back", "back"]]
		"extras": return [["Combat arena (practice waves)", "arena"], ["Walk and art browser", "walk"], ["Back", "back"]]
		"update":
			match upd_state:
				"idle": return [["Check for updates", "upd_check"], ["Back", "back"]]
				"checking": return [["Back", "back"]]
				"uptodate": return [["Check again", "upd_check"], ["Back", "back"]]
				"avail": return [["Download and install v%s" % upd_remote_ver, "upd_install"], ["Not now", "back"]]
				"downloading", "extracting": return [["Back", "back"]]
				"done": return [["Back", "back"]]
				_: return [["Try again", "upd_check"], ["Back", "back"]]
	var out: Array = []
	if has_game(): out.append(["Continue", "cont"])
	out.append(["New game", "newq"]); out.append(["Save file %d: %s" % [Save.slot, Save.summary(Save.slot)], "slot"]); out.append(["Options", "options"]); out.append(["Extras", "extras"]); out.append(["Quit", "quit"])
	return out

func _ready() -> void:
	Mus.set_zone("title", ["n_quiet"])
	http_ver = HTTPRequest.new(); add_child(http_ver); http_ver.request_completed.connect(_on_ver_done)
	http_zip = HTTPRequest.new(); add_child(http_zip); http_zip.request_completed.connect(_on_zip_done)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
	if shot != "": Inp.rb = -1   # screenshots never need the first-launch controller card (see world.gd's _setup_shot)
	for a2 in OS.get_cmdline_user_args():
		if a2 == "--selftest": call_deferred("selftest"); return
	if shot == "options": page = "options"
	if shot == "update": page = "update"

func _unhandled_input(ev: InputEvent) -> void:
	if Inp.rb >= 0: return
	if page == "credits":
		if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed: page = "options"; sel = 5
		return
	if page == "controls":
		if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed: page = "options"; sel = 2
		return
	konami_feed(ev)
	var its := items()
	if ev.is_action_pressed("up"): sel = (sel - 1 + its.size()) % its.size()
	elif ev.is_action_pressed("down"): sel = (sel + 1) % its.size()
	elif ev.is_action_pressed("interact") or (ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ENTER): go(its[sel][1])
	elif ev.is_action_pressed("attack") or ev.is_action_pressed("ui_cancel"):
		if page != "main": page = "main"; sel = 0
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for i in its.size():
			if row(i).has_point(ev.position): sel = i; go(its[i][1])

# Rows tighten up as the list grows so a long menu still ends above the version line. At 58px a
# fixed pitch ran the Options page off the bottom of the screen once Credits was added to it.
const ROW_TOP := 330.0
const ROW_BOT := 678.0
func row_pitch() -> float:
	return minf(58.0, (ROW_BOT - ROW_TOP) / maxf(1.0, float(items().size())))

func row(i: int) -> Rect2:
	var p := row_pitch()
	return Rect2(470, ROW_TOP + float(i) * p, 340, maxf(32.0, p - 8.0))

func go(id: String) -> void:
	match id:
		"cont": get_tree().change_scene_to_file("res://world.tscn")
		"newq":
			if has_game(): page = "confirm"; sel = 1
			else: go("new")
		"new": G.fresh(); G.save(); get_tree().change_scene_to_file("res://world.tscn")
		"slot":
			Save.use_slot(Save.slot % Save.SLOTS + 1); G.reload(); sel = 0
		"back":
			page = "options" if page == "update" else "main"; sel = 0
		"options": page = "options"; sel = 0
		"extras": page = "extras"; sel = 0
		"controls": page = "controls"
		"credits": page = "credits"
		"update":
			page = "update"; sel = 0
			if upd_state == "idle": check_update()
		"upd_check": check_update()
		"upd_install": start_install()
		"rebind": Inp.rb = 0; Inp.rb_ms = Time.get_ticks_msec() + 500
		"music": Mus.cycle()
		"sfx": Sfx.cycle(); Sfx.play("coin", -4.0)
		"full": Save.toggle_fullscreen()
		"arena": G.fight = {}; get_tree().change_scene_to_file("res://combat.tscn")
		"walk": get_tree().change_scene_to_file("res://walk.tscn")
		"quit": get_tree().quit()

# ---------------------------------------------------------------- auto-update
func check_update() -> void:
	upd_state = "checking"; upd_msg = ""
	var url := "https://raw.githubusercontent.com/%s/%s/project/g.gd" % [UPD_REPO, UPD_BRANCH]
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

# Where the update writes. In an exported build res:// lives inside the .pck and is not writable,
# so the files would go nowhere (or next to the exe, where the running game never reads them).
# Probe it before downloading rather than failing at the end of a 57MB transfer.
func upd_target() -> String:
	return ProjectSettings.globalize_path("res://")

func upd_writable() -> bool:
	var probe: String = upd_target().path_join(".update_probe")
	var fh := FileAccess.open(probe, FileAccess.WRITE)
	if fh == null: return false
	fh.store_8(1); fh.close()
	DirAccess.remove_absolute(probe)
	return true

func upd_why() -> String:
	if OS.has_feature("editor"): return ""
	if not upd_writable():
		return "This copy cannot update itself: %s is not writable. That happens with an exported build, where the game files live inside the .pck. Download the zip and replace the folder by hand." % upd_target()
	return ""

func start_install() -> void:
	var why := upd_why()
	if why != "":
		upd_state = "error"; upd_msg = why; return
	upd_state = "downloading"; upd_pct = 0.0
	http_zip.download_file = zip_path()
	var url := "https://github.com/%s/archive/refs/heads/%s.zip" % [UPD_REPO, UPD_BRANCH]
	if http_zip.request(url) != OK:
		upd_state = "error"; upd_msg = "Could not start the download."

func _on_zip_done(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	http_zip.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		upd_state = "error"; upd_msg = "The download failed. Check your connection and try again."
		return
	upd_state = "extracting"
	var zr := ZIPReader.new()
	if zr.open(zip_path()) != OK:
		upd_state = "error"; upd_msg = "Could not open the downloaded update."
		return
	var root_dir := upd_target()
	var applied := 0
	var failed := 0
	var seen := 0
	var first_fail := ""
	for path in zr.get_files():
		if path.ends_with("/"): continue
		var idx := path.find("/project/")
		if idx < 0: continue
		var rel: String = path.substr(idx + "/project/".length())
		if rel == "": continue
		seen += 1
		var dest: String = root_dir.path_join(rel)
		DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
		var fh := FileAccess.open(dest, FileAccess.WRITE)
		if fh == null:
			failed += 1
			if first_fail == "": first_fail = "%s (error %d)" % [dest, FileAccess.get_open_error()]
			continue
		fh.store_buffer(zr.read_file(path)); fh.close(); applied += 1
	zr.close()
	DirAccess.remove_absolute(zip_path())
	if applied > 0 and failed == 0:
		upd_state = "done"; upd_msg = "Updated to v%s (%d files). Restart the game to play it." % [upd_remote_ver, applied]
	elif applied > 0:
		upd_state = "done"; upd_msg = "Updated to v%s, but %d of %d files could not be written. First: %s" % [upd_remote_ver, failed, seen, first_fail]
	elif seen == 0:
		upd_state = "error"; upd_msg = "The download had no project files in it. The repo layout may have changed."
	else:
		upd_state = "error"; upd_msg = "Could not write any of the %d files into %s. First: %s" % [seen, root_dir, first_fail]

func _process(d: float) -> void:
	t += d
	secret_t -= d
	frames += 1
	if upd_state == "downloading" and http_zip.get_body_size() > 0:
		upd_pct = float(http_zip.get_downloaded_bytes()) / float(http_zip.get_body_size())
	if shot != "" and frames == 20:
		get_viewport().get_texture().get_image().save_png("res://shot_title_%s.png" % shot); get_tree().quit(0)
	queue_redraw()

func _draw() -> void:
	var f := ThemeDB.fallback_font
	# night sky over Lanternrest: darkest overhead, a last warm band at the horizon
	for i in 12:
		draw_rect(Rect2(0, i * 40, 1280, 40), Color("05090b").lerp(Color("14303a"), float(i) / 12.0))
	for i in 60:
		var sp := Vector2(fmod(i * 211.7, 1280.0), fmod(i * 97.3, 380.0))
		draw_circle(sp, 1.0 + fmod(i * 0.37, 1.2), Color(1, 1, 0.85, 0.35 + 0.3 * sin(t * 1.5 + i)))
	# moon with a soft halo instead of a flat disc
	draw_circle(Vector2(1080, 110), 78, Color("cfe8e0", 0.05))
	draw_circle(Vector2(1080, 110), 60, Color("e8f2ea", 0.06))
	draw_circle(Vector2(1080, 110), 46, Color("f0e7d3")); draw_circle(Vector2(1098, 98), 42, Color("10262a"))
	# hills and the farm's own skyline: farmhouse, barn, windmill and a well, not the village
	draw_colored_polygon(PackedVector2Array([Vector2(0, 520), Vector2(200, 430), Vector2(420, 500), Vector2(700, 420), Vector2(980, 490), Vector2(1280, 410), Vector2(1280, 720), Vector2(0, 720)]), Color("132a1f"))
	for i in 41:
		Art.piece_tl(self, "e2_g0", Vector2(i * 32, 600), Vector2(32, 32)); Art.piece_tl(self, "e2_g0", Vector2(i * 32, 632), Vector2(32, 32))
		Art.piece_tl(self, "e2_g0", Vector2(i * 32, 664), Vector2(32, 32)); Art.piece_tl(self, "e2_g0", Vector2(i * 32, 696), Vector2(32, 32))
	for b in [["a9_cotb", 150.0, 1.3], ["a11_pine", 300.0, 1.4], ["a9_barn", 980.0, 0.95], ["a9_mill", 1180.0, 1.0], ["a11_oak", 880.0, 1.2], ["a11_pine", 60.0, 1.1]]:
		Art.piece(self, b[0], Vector2(b[1], 612), b[2], Color(0.68, 0.74, 0.92))
	# one lit window so the skyline doesn't read as one flat silhouette
	draw_rect(Rect2(140, 538, 9, 11), Color(1.0, 0.78, 0.42, 0.6 + 0.12 * sin(t * 3.0)))
	# a stand of wheat along the front of the farm, swaying gently, with the scarecrow watching over it
	for wx in range(740, 1260, 44):
		var wsw: float = sin(t * 1.1 + float(wx) * 0.06) * 2.0
		Art.piece(self, "g_c_wheat3", Vector2(float(wx) + wsw, 660.0), 1.7, Color(0.5, 0.56, 0.38))
	Art.piece_tl(self, "g_d_scare", Vector2(1120, 606), Vector2(32, 52), Color(0.45, 0.42, 0.5))
	# a soft pool of light behind the title and menu, fading to a vignette at the screen edges
	for ring in 9:
		var rr2: float = 260.0 + float(ring) * 90.0
		var ra: float = float(ring) / 9.0 * 0.16
		draw_circle(Vector2(640, 300), rr2, Color(0.01, 0.03, 0.05, ra), false, 110.0)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.05, 0.08, 0.16))
	# a faint rune-circle motif behind the title, echoing the circles you'll wake in the field
	for rr in [96.0, 86.0]:
		draw_arc(Vector2(640, 118), rr, 0, TAU, 48, Color(Art.UI_BRASS, 0.09), 1.5)
	for k in 8:
		var ta: float = float(k) / 8.0 * TAU + t * 0.15
		draw_line(Vector2(640, 118) + Vector2(cos(ta), sin(ta)) * 86.0, Vector2(640, 118) + Vector2(cos(ta), sin(ta)) * 96.0, Color(Art.UI_BRASS, 0.12), 1.5)
	# hero and totem by a fireside, tucked by the cottage so the menu never covers them
	var tms := t * 1000.0
	draw_rect(Rect2(0, 600, 1280, 120), Color(0.02, 0.05, 0.1, 0.3))
	var fp := Vector2(225, 676)
	draw_circle(fp + Vector2(5, -4), 56, Color(1, 0.55, 0.2, 0.1 + 0.025 * sin(t * 7.0)))
	draw_line(fp + Vector2(-10, 4), fp + Vector2(30, -6), Color("5a3a1c"), 6.0); draw_line(fp + Vector2(-10, -6), fp + Vector2(30, 4), Color("4a2e14"), 6.0)
	for k in 3:
		var fl: float = 18.0 + 6.0 * sin(t * 11.0 + k * 2.0)
		var fx: float = fp.x - 5.0 + k * 10.0
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 7, fp.y - 4), Vector2(fx + 7, fp.y - 4), Vector2(fx + sin(t * 8.0 + k) * 3.0, fp.y - 4 - fl)]), [Color("ff8a3c"), Color("ffd24a"), Color("ff6a2a")][k])
	for k in 4:
		var et: float = fmod(t * 0.7 + float(k) * 0.37, 1.0)
		draw_circle(fp + Vector2(-6.0 + sin(t * 2.0 + k) * 10.0, -10.0 - et * 50.0), 1.6 * (1.0 - et), Color("ffd27a", (1.0 - et) * 0.7))
	Art.person(self, G.look_sheet(), fp + Vector2(-35, 0), Vector2.RIGHT, false, tms)
	Art.totem_fight(self, fp + Vector2(75, 0), Vector2.LEFT, false, 0.0, tms, 3)
	# title, with a proper outline so it reads over any part of the scene behind it
	var ttl := "SUMMONFORGE"
	var tf := Art.f_title if Art.f_title != null else f
	for o in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2), Vector2(0, 3)]:
		draw_string(tf, Vector2(0, 120) + o, ttl, HORIZONTAL_ALIGNMENT_CENTER, 1280, 78, Color(0, 0, 0, 0.55))
	draw_string(tf, Vector2(0, 120), ttl, HORIZONTAL_ALIGNMENT_CENTER, 1280, 78, Art.UI_BRASS)
	draw_string(tf, Vector2(0, 168), "D E S C E N T", HORIZONTAL_ALIGNMENT_CENTER, 1280, 30, Color(0, 0, 0, 0.5))
	draw_string(tf, Vector2(0, 166), "D E S C E N T", HORIZONTAL_ALIGNMENT_CENTER, 1280, 30, Art.UI_INK)
	draw_line(Vector2(560, 196), Vector2(720, 196), Color(Art.UI_BRASS, 0.5), 1.0)
	draw_string(f, Vector2(0, 222), "Farm the fields of Lanternrest. Wake the rune circles. Go down.", HORIZONTAL_ALIGNMENT_CENTER, 1280, 16, Art.UI_MUTED)
	if page == "controls":
		Inp.draw_controls(self, Rect2(240, 160, 800, 470)); return
	if page == "credits":
		draw_credits(f); return
	if page == "update": draw_update(f)
	var its := items()
	var head: String = {"main": "", "confirm": "Start a new game? Your current save will be replaced.", "options": "OPTIONS", "extras": "EXTRAS", "update": ""}[page]
	var p_top: float = 300.0 - (40.0 if head != "" else 0.0)
	var p_bot: float = (row(its.size() - 1).end.y + 18.0) if its.size() > 0 else 400.0
	var panel_r := Rect2(440, p_top, 400, p_bot - p_top)
	draw_rect(panel_r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, panel_r, 0.92)
	if head != "": draw_string(f, Vector2(450, 292), head, HORIZONTAL_ALIGNMENT_CENTER, 380, 15 if page == "confirm" else 18, Art.UI_BRASS)
	for i in its.size():
		var r := row(i)
		Art.button(self, r, i == sel)
		draw_string(f, r.position + Vector2(0, r.size.y * 0.5 + 7.0), its[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Art.UI_BRASS_INK if i == sel else Art.UI_INK)
		if i == sel:
			var pulse: float = 0.7 + 0.3 * sin(t * 6.0)
			draw_circle(r.position + Vector2(-16, 25), 2.2, Color(Art.UI_BRASS, pulse))
	if secret_t > 0.0:
		draw_rect(Rect2(240, 640, 800, 40), Color(0, 0, 0, 0.6 * clampf(secret_t, 0.0, 1.0)))
		draw_string(f, Vector2(0, 666), secret_msg, HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Color(Art.UI_BRASS, clampf(secret_t, 0.0, 1.0)))
	draw_string(f, Vector2(0, 706), "v%s  ·  %s" % [G.VERSION, G.VERSION_DATE], HORIZONTAL_ALIGNMENT_CENTER, 1280, 13, Art.UI_MUTED)
	if page == "main" and Save.recovered:
		draw_string(f, Vector2(0, 690), "Your last save could not be read, so the backup copy was loaded.", HORIZONTAL_ALIGNMENT_CENTER, 1280, 13, Color("e08a5a"))
	if page == "main" and has_game():
		var fy: float = panel_r.end.y + 34.0
		draw_rect(Rect2(340, fy - 16, 600, 26), Color(0, 0, 0, 0.3))
		draw_string(f, Vector2(0, fy), "Day %d  ·  %s  ·  %d gold  ·  %d guardians down" % [int(G.s.day), G.season_name(), int(G.s.gold), int(G.s.bosses)], HORIZONTAL_ALIGNMENT_CENTER, 1280, 14, Art.UI_MUTED)

func draw_credits(f: Font) -> void:
	var r := Rect2(240, 150, 800, 440)
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.94)
	var txt := FileAccess.get_file_as_string("res://credits.txt")
	var y := 196.0
	for ln in txt.split("\n"):
		var big: bool = ln == ln.to_upper() and ln != ""
		draw_string(f, Vector2(240, y), ln, HORIZONTAL_ALIGNMENT_CENTER, 800, 22 if big else 16, Art.UI_BRASS if big else Art.UI_INK)
		y += 34.0 if big else 26.0
	draw_string(f, Vector2(240, 574), "Press any button to go back", HORIZONTAL_ALIGNMENT_CENTER, 800, 13, Art.UI_MUTED)

func draw_update(f: Font) -> void:
	var r := Rect2(190, 150, 900, 196)
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.94)
	draw_string(f, Vector2(190, 182), "UPDATING THE GAME", HORIZONTAL_ALIGNMENT_CENTER, 900, 20, Art.UI_BRASS)
	draw_string(f, Vector2(190, 208), "You have version %s (%s)." % [G.VERSION, G.VERSION_DATE], HORIZONTAL_ALIGNMENT_CENTER, 900, 14, Art.UI_MUTED)
	var status := ""
	var col := Art.UI_INK
	match upd_state:
		"idle": status = "Checks GitHub for a newer version and installs it automatically."
		"checking": status = "Checking GitHub for a newer version..."
		"uptodate": status = "You're already on the latest version."
		"avail": status = "Version %s is available." % upd_remote_ver; col = Art.UI_BRASS
		"downloading": status = "Downloading update... %d%%" % int(upd_pct * 100.0)
		"extracting": status = "Installing update files..."
		"done": status = upd_msg; col = Art.UI_BRASS
		_: status = upd_msg; col = Color("e08a5a")
	# long diagnostics need wrapping, or the useful half of the message runs off the panel
	var y := 242.0
	for line in wrap_text(f, status, 860.0, 17):
		draw_string(f, Vector2(190, y), line, HORIZONTAL_ALIGNMENT_CENTER, 900, 17, col)
		y += 22.0
	draw_string(f, Vector2(190, y + 8.0), "Installs into: %s" % upd_target(), HORIZONTAL_ALIGNMENT_CENTER, 900, 11, Art.UI_MUTED)
	draw_string(f, Vector2(190, y + 26.0), "Needs an internet connection. Your saves are kept either way.", HORIZONTAL_ALIGNMENT_CENTER, 900, 12, Art.UI_MUTED)

func wrap_text(f: Font, s: String, w: float, sz: int) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var t2: String = word if line == "" else line + " " + word
		if f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and line != "":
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

func selftest() -> void:
	for pg in ["main", "options", "extras", "confirm", "update"]:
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
	tcheck("long update messages wrap", wrap_text(ThemeDB.fallback_font, "word ".repeat(60), 860.0, 17).size() > 1)
	print("hub selftest: %d pass, %d fail" % [t_pass, t_fail])
	get_tree().quit()
