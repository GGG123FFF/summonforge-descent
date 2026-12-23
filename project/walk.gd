extends Node2D
# Foundation test: walk around, check controls, and browse the extracted art (F3 / Start / Y toggles the art browser).
var pos := Vector2(640, 360)
var face := Vector2.RIGHT
var trees: Array = []
var art_on := false
var art_files: Array = []
var art_page := 0
var tex_cache := {}
const PER := 15

func _ready() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 14:
		trees.append(Vector2(rng.randf_range(80, 1200), rng.randf_range(90, 640)))
	var f := FileAccess.open("res://art/manifest.json", FileAccess.READ)
	if f:
		var m = JSON.parse_string(f.get_as_text())
		if typeof(m) == TYPE_ARRAY:
			art_files = m.filter(func(e): return e.w >= 16 and e.h >= 16)
	if "--selftest" in OS.get_cmdline_user_args():
		run_selftest(); get_tree().quit(0)
	if "--shot" in OS.get_cmdline_user_args():
		art_on = true; art_page = 6; Inp.rb = -1
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://shot.png"); get_tree().quit(0)

func _unhandled_input(ev: InputEvent) -> void:
	if Tr.busy(): return
	if not art_on and Inp.rb < 0 and (ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("attack")):
		Tr.scene("res://hub.tscn"); return
	if (ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_F3) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
		art_on = not art_on
	if art_on and ev.is_action_pressed("right"): art_page = (art_page + 1) % maxi(1, ceili(art_files.size() / float(PER)))
	if art_on and ev.is_action_pressed("left"): art_page = (art_page - 1 + ceili(art_files.size() / float(PER))) % maxi(1, ceili(art_files.size() / float(PER)))

func _process(dt: float) -> void:
	if not art_on:
		var v: Vector2 = Inp.move_vec(pos)
		pos += v * 220.0 * dt
		if v.length() > 0.2: face = v.normalized()
		for t in trees:
			var d: Vector2 = pos - t
			if d.length() < 38.0 and d.length() > 0.01: pos = t + d.normalized() * 38.0
		pos = pos.clamp(Vector2(30, 60), Vector2(1250, 660))
	queue_redraw()

func tex(file: String) -> Texture2D:
	if not tex_cache.has(file):
		var img := Image.load_from_file("res://art/" + file)
		tex_cache[file] = ImageTexture.create_from_image(img) if img else null
	return tex_cache[file]

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("3f6b3a"))
	for t in trees:
		draw_circle(t + Vector2(0, 6), 26, Color(0, 0, 0, 0.2)); draw_circle(t, 22, Color("2d5a2a")); draw_circle(t + Vector2(-5, -5), 12, Color("3f7a38"))
	draw_circle(pos + Vector2(0, 10), 14, Color(0, 0, 0, 0.25)); draw_circle(pos, 15, Color("5aa0ff"))
	draw_line(pos + face * 10, pos + face * 30, Color.WHITE, 4.0)
	var f := ThemeDB.fallback_font
	Art.ds(self, f, Vector2(20, 30), "Foundation test. Walk: stick / WASD / hold LEFT CLICK or touch (walks toward pointer).  F3 / Start = art browser (%d sheets).  Esc / B = menu" % art_files.size(), HORIZONTAL_ALIGNMENT_LEFT, 1240, 16, Color.WHITE)
	if art_on:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.08, 0.06, 0.05, 0.97))
		Art.ds(self, f, Vector2(20, 30), "Art browser  page %d   (left/right = page, F3/Start = back)" % (art_page + 1), HORIZONTAL_ALIGNMENT_LEFT, 1240, 18, Color("ffe08a"))
		for i in PER:
			var idx := art_page * PER + i
			if idx >= art_files.size(): break
			var e: Dictionary = art_files[idx]
			var cx := 20 + (i % 5) * 250; var cy := 50 + (i / 5) * 215
			draw_rect(Rect2(cx, cy, 236, 200), Color(0.18, 0.14, 0.1))
			var t := tex(e.file)
			if t:
				var sc: float = minf(224.0 / e.w, 160.0 / e.h)
				draw_texture_rect(t, Rect2(cx + 6, cy + 6, e.w * sc, e.h * sc), false)
			Art.ds(self, f, Vector2(cx + 6, cy + 190), "%s  %dx%d" % [e.var if e.var != "" else e.source, e.w, e.h], HORIZONTAL_ALIGNMENT_LEFT, 226, 12, Color(1, 1, 1, 0.8))

func run_selftest() -> void:
	Save.data.gold = 42; Save.set_flag("t", true)
	Save.data.gold = 0; Save.load_game()
	print(("PASS  " if Save.data.gold == 42 and Save.flag("t") else "FAIL  ") + "save round-trip")
	for a in Inp.ACTIONS:
		print(("PASS  " if InputMap.has_action(a) and InputMap.action_get_events(a).size() > 0 else "FAIL  ") + "action bound: " + a)
	print(("PASS  " if art_files.size() > 100 else "FAIL  ") + "art manifest loaded (%d sheets)" % art_files.size())
	var ok := true
	for i in 20:
		var img := Image.load_from_file("res://art/" + art_files[i * 7].file)
		ok = ok and img != null and img.get_width() > 0
	print(("PASS  " if ok else "FAIL  ") + "sample sheets load")
