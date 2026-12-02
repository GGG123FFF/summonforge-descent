extends Node2D
# Title screen: Continue / New game / Options / Extras / Quit, in the web build's brass-on-teal style.
var page := "main"        # main, confirm, options, extras, controls
var sel := 0
var t := 0.0
var shot := ""
var frames := 0
var code_in: Array = []
var secret_msg := ""
var secret_t := 0.0
const KONAMI := ["up", "up", "down", "down", "left", "right", "left", "right", "b", "a"]

func has_game() -> bool:
	return Save.data.has("g") and bool(G.s.get("intro", false))

func items() -> Array:
	match page:
		"confirm": return [["Yes, start over", "new"], ["No, keep my save", "back"]]
		"options": return [["Music: %s" % ("on" if Mus.on else "off"), "music"], ["Window: %s" % ("fullscreen" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "windowed"), "full"], ["Controls", "controls"], ["Set your own buttons", "rebind"], ["Updating the game", "update"], ["Back", "back"]]
		"extras": return [["Combat arena (practice waves)", "arena"], ["Walk and art browser", "walk"], ["Back", "back"]]
	var out: Array = []
	if has_game(): out.append(["Continue", "cont"])
	out.append(["New game", "newq"]); out.append(["Options", "options"]); out.append(["Extras", "extras"]); out.append(["Quit", "quit"])
	return out

func _ready() -> void:
	Mus.set_zone("title", ["28"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
	if shot == "options": page = "options"
	if shot == "update": page = "update"

func _unhandled_input(ev: InputEvent) -> void:
	if Inp.rb >= 0: return
	if page == "controls" or page == "update":
		if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed: page = "options"; sel = (2 if page == "controls" else 4)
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

func row(i: int) -> Rect2:
	return Rect2(470, 330 + i * 58, 340, 50)

func go(id: String) -> void:
	match id:
		"cont": get_tree().change_scene_to_file("res://world.tscn")
		"newq":
			if has_game(): page = "confirm"; sel = 1
			else: go("new")
		"new": G.fresh(); G.save(); get_tree().change_scene_to_file("res://world.tscn")
		"back": page = "main"; sel = 0
		"options": page = "options"; sel = 0
		"extras": page = "extras"; sel = 0
		"controls": page = "controls"
		"update": page = "update"
		"rebind": Inp.rb = 0; Inp.rb_ms = Time.get_ticks_msec() + 500
		"music": Mus.toggle()
		"full": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"arena": G.fight = {}; get_tree().change_scene_to_file("res://combat.tscn")
		"walk": get_tree().change_scene_to_file("res://walk.tscn")
		"quit": get_tree().quit()

func _process(d: float) -> void:
	t += d
	secret_t -= d
	frames += 1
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
	# Cloudwing crossing the sky
	var cx := fmod(t * 70.0, 1700.0) - 200.0
	Art.piece(self, "zb_cw%d" % (int(t * 11.0) % 19), Vector2(cx, 190 + sin(t * 2.0) * 10.0), 1.2, Color(1, 1, 1, 0.9))
	# hills and the village skyline
	draw_colored_polygon(PackedVector2Array([Vector2(0, 520), Vector2(200, 430), Vector2(420, 500), Vector2(700, 420), Vector2(980, 490), Vector2(1280, 410), Vector2(1280, 720), Vector2(0, 720)]), Color("132a1f"))
	for i in 41:
		Art.piece_tl(self, "e2_g0", Vector2(i * 32, 600), Vector2(32, 32)); Art.piece_tl(self, "e2_g0", Vector2(i * 32, 632), Vector2(32, 32))
		Art.piece_tl(self, "e2_g0", Vector2(i * 32, 664), Vector2(32, 32)); Art.piece_tl(self, "e2_g0", Vector2(i * 32, 696), Vector2(32, 32))
	for b in [["a9_cotb", 150.0, 1.3], ["a11_pine", 300.0, 1.4], ["a10_market", 1020.0, 1.1], ["a9_mill", 1180.0, 1.0], ["a11_oak", 880.0, 1.2], ["a11_pine", 60.0, 1.1]]:
		Art.piece(self, b[0], Vector2(b[1], 612), b[2], Color(0.68, 0.74, 0.92))
	# one lit window so the skyline doesn't read as one flat silhouette
	draw_rect(Rect2(140, 538, 9, 11), Color(1.0, 0.78, 0.42, 0.6 + 0.12 * sin(t * 3.0)))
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
	if page == "update":
		draw_update(f); return
	var its := items()
	var head: String = {"main": "", "confirm": "Start a new game? Your current save will be replaced.", "options": "OPTIONS", "extras": "EXTRAS"}[page]
	var panel_r := Rect2(440, 300 - (40 if head != "" else 0), 400, 52 + its.size() * 58 + (40 if head != "" else 0))
	draw_rect(panel_r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, panel_r, 0.92)
	if head != "": draw_string(f, Vector2(450, 292), head, HORIZONTAL_ALIGNMENT_CENTER, 380, 15 if page == "confirm" else 18, Art.UI_BRASS)
	for i in its.size():
		var r := row(i)
		Art.button(self, r, i == sel)
		draw_string(f, r.position + Vector2(0, 32), its[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Art.UI_BRASS_INK if i == sel else Art.UI_INK)
		if i == sel:
			var pulse: float = 0.7 + 0.3 * sin(t * 6.0)
			draw_circle(r.position + Vector2(-16, 25), 2.2, Color(Art.UI_BRASS, pulse))
	if secret_t > 0.0:
		draw_rect(Rect2(240, 640, 800, 40), Color(0, 0, 0, 0.6 * clampf(secret_t, 0.0, 1.0)))
		draw_string(f, Vector2(0, 666), secret_msg, HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Color(Art.UI_BRASS, clampf(secret_t, 0.0, 1.0)))
	draw_string(f, Vector2(0, 706), "v%s  ·  %s" % [G.VERSION, G.VERSION_DATE], HORIZONTAL_ALIGNMENT_CENTER, 1280, 13, Art.UI_MUTED)
	if page == "main" and has_game():
		var fy: float = panel_r.end.y + 34.0
		draw_rect(Rect2(340, fy - 16, 600, 26), Color(0, 0, 0, 0.3))
		draw_string(f, Vector2(0, fy), "Day %d  ·  %s  ·  %d gold  ·  %d guardians down" % [int(G.s.day), G.season_name(), int(G.s.gold), int(G.s.bosses)], HORIZONTAL_ALIGNMENT_CENTER, 1280, 14, Art.UI_MUTED)

func draw_update(f: Font) -> void:
	var r := Rect2(220, 240, 840, 400)
	draw_rect(r.grow(10), Color(0, 0, 0, 0.18))
	Art.panel(self, r, 0.94)
	draw_string(f, Vector2(220, 282), "UPDATING THE GAME", HORIZONTAL_ALIGNMENT_CENTER, 840, 20, Art.UI_BRASS)
	var txt := "You have version %s (%s).\n\nTo update on a PC or Steam Deck:\n1. Download the newest game zip.\n2. Close the game, then unzip it over your old game folder (replace files).\n3. Start the game. Your save is kept.\n\nYour save lives outside the game folder:\n%s\n\nBack that folder up before a big update if you like.\nPress any button to go back." % [G.VERSION, G.VERSION_DATE, OS.get_user_data_dir()]
	draw_multiline_string(f, Vector2(250, 322), txt, HORIZONTAL_ALIGNMENT_LEFT, 780, 17, -1, Art.UI_INK)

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
