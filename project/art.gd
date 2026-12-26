extends Node
# the draw transform the caller is using (combat scrolls its world). Anything here that turns or
# squashes the canvas MUST build on base_xf and put base_xf back: resetting to zero throws the scroll away, and everything
# drawn after it (the fog above all) lands in the wrong place
var base_xf := Transform2D.IDENTITY
# Real art helper (autoload "Art"): atlas pieces, and composited character sheets, all loaded at runtime from res://art.
var tex_cache := {}
var atlas := {}
var n_draw := 0   # dev (--perf): sprite draws issued this frame
const DIRS := {"down": 0, "up": 1, "right": 2, "left": 3}

var f_title: Font = null
var f_body: Font = null

func _font(p: String) -> Font:
	var ff := FontFile.new()
	if ff.load_dynamic_font(p) != OK: return null
	return ff

func _ready() -> void:
	atlas = _json("res://art/atlas.json")
	# the web build's type: Barlow Semi Condensed for text, Grenze Gotisch for titles
	f_body = _font("res://art/fonts/barlow-semi-condensed-latin-500-normal.woff2")
	f_title = _font("res://art/fonts/grenze-gotisch-latin-700-normal.woff2")
	if f_body != null: ThemeDB.fallback_font = f_body

func _json(p: String) -> Dictionary:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null: return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}

func tex(file: String) -> Texture2D:
	if not tex_cache.has(file):
		var img := Image.load_from_file("res://art/" + file)
		tex_cache[file] = ImageTexture.create_from_image(img) if img else null
	return tex_cache[file]

var _skin_cache := {}
# samples a real cheek pixel straight off the hero's own sheet (idle-down frame), so a "sleeping
# in bed" drawing uses the skin tone the player actually picked instead of a guessed color
func skin_color(sheet: String) -> Color:
	if _skin_cache.has(sheet): return _skin_cache[sheet]
	var st := tex("chars/%s.png" % sheet)
	var img: Image = st.get_image() if st != null else null
	var c := Color("e8c49a")
	if img != null and img.get_width() > 15 and img.get_height() > 144:
		var p := img.get_pixel(15, 144)
		if p.a > 0.1: c = p
	_skin_cache[sheet] = c
	return c

func piece_size(name: String) -> Vector2:
	if not atlas.has(name): return Vector2(32, 32)
	var r: Array = atlas[name].r
	return Vector2(r[2], r[3])

# draw an atlas piece with its bottom-centre at `at`
# the placement audit (--audit): every piece drawn into the world is recorded with the rect it covers
var audit_on := false
var flat := true      # drawn before the things that are sorted front to back: painted on the ground, that is (v4.8)
var audit: Dictionary = {}
var audit_view := 0   # which sweep tile drew it: the farm side and the temple side draw the same ground differently
func audit_add(name: String, r: Rect2) -> void:
	if audit_on: audit["%d:%s@%d,%d" % [audit_view, name, int(r.position.x), int(r.position.y)]] = [name, r.position.x, r.position.y, r.size.x, r.size.y, audit_view, flat]

# the season outdoors (v2.5): "" indoors and wherever a season can't reach, else "s", "a" or "w". A piece with a drawing for
# the season (tools/bake_seasons.py, "w:cl_oak1" for cl_oak1) is swapped for it; the rest are drawn as they are.
var sea := ""
var _sea_maps := {"": {}}
func set_sea(k: String) -> void:
	sea = k
	if _sea_maps.has(k): return
	var m := {}
	for nm in atlas:
		if String(nm).begins_with(k + ":"): m[String(nm).substr(2)] = nm
	_sea_maps[k] = m
func sea_name(name: String) -> String:
	return _sea_maps[sea].get(name, name) if sea != "" else name

# a green tint meant for summer leaves only muddies autumn's and the snow: keep how light it is, drop the colour
func sea_mod(m: Color) -> Color:
	if sea == "s" or absf(m.r - m.g) + absf(m.g - m.b) < 0.02: return m
	var v: float = maxf(m.r, maxf(m.g, m.b)); return Color(v, v, v, m.a)

# you, behind something big enough to hide you: it thins, more the further in you are, so you don't lose yourself (v4.8). `me` is where your
# feet are, INF when there's nobody to lose. Only the things sorted front to back: nothing painted on the ground is in front of you
var me := Vector2.INF
func thin(at: Vector2, sz: Vector2) -> float:
	if me == Vector2.INF or me.y > at.y - 4.0: return 1.0
	var inn: float = minf(sz.x * 0.5 - absf(me.x - at.x), minf(me.y - (at.y - sz.y) - 10.0, at.y - me.y))
	return 1.0 if inn <= 0.0 else lerpf(1.0, 0.48, clampf(inn / 18.0, 0.0, 1.0))

func piece(ci: CanvasItem, name: String, at: Vector2, sc: float = 1.0, mod: Color = Color.WHITE) -> void:
	n_draw += 1
	if sea != "":
		var sn: String = _sea_maps[sea].get(name, name)
		if sn != name: name = sn; mod = sea_mod(mod)
	if not atlas.has(name): return
	var a: Dictionary = atlas[name]
	var t := tex(a.f)
	if t == null: return
	var r: Array = a.r
	var sz := Vector2(r[2], r[3]) * sc
	if not flat and sz.y >= 56.0 and sz.x >= 44.0: mod.a *= thin(at, sz)
	ci.draw_texture_rect_region(t, Rect2(at - Vector2(sz.x * 0.5, sz.y), sz), Rect2(r[0], r[1], r[2], r[3]), mod)
	if audit_on: audit_add(name, Rect2(at - Vector2(sz.x * 0.5, sz.y), sz))

# the swimming koi sheet (art/koi.png, 48px cells, rows face down/left/right/up, three frames a fish):
# 0 orange, 1 dark, 2 silver-blue koi; 3 red and 4 cyan dragon koi (the legendaries)
const KOI_COL := [0, 3, 6, 0, 3]
func koi(ci: CanvasItem, v: int, at: Vector2, face: Vector2, t_ms: float, sc: float = 1.0, mod: Color = Color.WHITE) -> void:
	var t := tex("koi.png")
	if t == null: return
	v = clampi(v, 0, 4)
	var row: int = 0
	if absf(face.x) > absf(face.y): row = 2 if face.x > 0.0 else 1
	else: row = 0 if face.y > 0.0 else 3
	var fr: int = [0, 1, 2, 1][int(t_ms / 170.0) % 4]
	var src := Rect2(float(KOI_COL[v] + fr) * 48.0, float((4 if v >= 3 else 0) + row) * 48.0, 48, 48)
	var sz := Vector2(48, 48) * sc
	ci.draw_texture_rect_region(t, Rect2(at - sz * 0.5, sz), src, mod)

# draw an atlas piece with its top-left at `at`, stretched to `size`
func piece_tl(ci: CanvasItem, name: String, at: Vector2, size: Vector2, mod: Color = Color.WHITE) -> void:
	n_draw += 1
	if sea != "":
		var sn: String = _sea_maps[sea].get(name, name)
		if sn != name: name = sn; mod = sea_mod(mod)
	if not atlas.has(name): return
	var a: Dictionary = atlas[name]
	var t := tex(a.f)
	if t == null: return
	var r: Array = a.r
	ci.draw_texture_rect_region(t, Rect2(at, size), Rect2(r[0], r[1], r[2], r[3]), mod)

# composited 32px-frame character sheet (10 columns, blocks of 4 direction rows): block 0 walk, 1 idle
func person(ci: CanvasItem, sheet: String, feet: Vector2, face: Vector2, moving: bool, t_ms: float, sc: float = 2.0) -> void:
	var t := tex("chars/%s.png" % sheet)
	if t == null: return
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var blk := 0 if moving else 1
	var n := 6 if moving else 4
	var fr := int(t_ms / (95.0 if moving else 220.0)) % n
	ci.draw_texture_rect_region(t, Rect2(feet + Vector2(-16.0 * sc, -29.0 * sc), Vector2(32, 32) * sc), Rect2(fr * 32, blk * 128 + d * 32, 32, 32))

# which rows a villager's sheet has. The straw-hatted ones have all seventeen; tools/bake_work.py makes four for these; the rest walk and stand
const SOME_ROWS := {"npc_marta": [6, 10, 14, 15], "npc_wick": [6, 10, 14, 15], "npc_tolly": [6, 10, 14, 15], "npc_ashe": [6, 10, 14, 15], "npc_brann": [], "npc_dani": [], "npc_sefa": [], "npc_idra": [], "npc_haddo": []}
func has_row(sheet: String, blk: int) -> bool: return blk < 2 or not SOME_ROWS.has(sheet) or blk in SOME_ROWS[sheet]

# somebody at their work: a few seconds of it, then a few seconds' rest. `blk`/`n` is the row, `off` keeps two people out of step
var work_dev := -1.0      # shots: hold them at one moment of it
func worker(ci: CanvasItem, sheet: String, feet: Vector2, face: Vector2, blk: int, n: int, t_ms: float, off: float = 0.0, wp: String = "") -> int:
	var c: float = fmod(t_ms + off * 1000.0, 6400.0) if work_dev < 0.0 else work_dev
	if c > 3300.0: person(ci, sheet, feet, face, false, t_ms); return -1
	var fr: int = mini(int(c / 137.5) % (n + 2), n - 1)
	if has_row(sheet, blk): hero_act(ci, sheet, feet, face, blk, fr, wp)
	else: person(ci, sheet, feet, face, false, t_ms)      # no such art: whatever they're holding still moves
	return fr

# one frame of an action block (Tiny Farm RPG layout: 4 direction rows per block), with an optional tool overlay sheet
func hero_act(ci: CanvasItem, sheet: String, feet: Vector2, face: Vector2, blk: int, fr: int, wp: String = "", sc: float = 2.0, tint: Color = Color.WHITE) -> void:
	var t := tex("chars/%s.png" % sheet)
	if t == null: return
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	if blk == 14: d = [0, 1, 1, 3][d]      # the stroking row goes right, right, left, left (v4.4: till then you reached left for an animal on your right)
	var dst := Rect2(feet + Vector2(-16.0 * sc, -29.0 * sc), Vector2(32, 32) * sc)
	var w: Texture2D = tex("chars/wp_%s.png" % wp) if wp != "" else null
	if w != null and d == 1: ci.draw_texture_rect_region(w, dst, Rect2(fr * 32, d * 32, 32, 32), tint)
	ci.draw_texture_rect_region(t, dst, Rect2(fr * 32, blk * 128 + d * 32, 32, 32), tint)
	if w != null and d != 1: ci.draw_texture_rect_region(w, dst, Rect2(fr * 32, d * 32, 32, 32), tint)

# Fishing rod, drawn procedurally so it always stays attached to the hero's hand instead of
# relying on a pre-baked overlay sheet. phase: cast/wait/bite/reel/catch. fr/t_ms drive the motion.
const ROD_GRIP := [Vector2(19, 20), Vector2(19, 10), Vector2(22, 18), Vector2(9, 18)]  # down/up/right/left, in 32x32 frame space

# shared geometry: the rod tip and the float, so the HUD layer (ripples, the bite alert) sits on the same point the line
# ends at. `at` is where the float landed, in the world (world_dig.gd: cast_spot). The rod leans out towards it and the
# line runs down to it, so it can only ever go the way you're facing.
func rod_points(feet: Vector2, face: Vector2, phase: String, fr: int, t_ms: float, sc: float = 2.0, at: Vector2 = Vector2.INF) -> Dictionary:
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var grip: Vector2 = feet + Vector2(-16.0, -29.0) * sc + ROD_GRIP[d] * sc
	var want: Vector2 = at if at != Vector2.INF else feet + face.normalized() * 70.0
	var out: Vector2 = (want - grip).normalized()
	# out over the water and up a little; seen end-on (facing you or away) it leans to one side so it still reads as a rod
	var lean: Vector2 = (out + Vector2(0.34 if d < 2 else 0.0, -0.62 if d != 1 else -0.15)).normalized()
	var back: Vector2 = Vector2(-out.x * 0.55, -1.0).normalized()
	var rod_len: float = (13.0 if d != 0 else 10.0) * sc
	var dirv: Vector2 = lean
	var bob: Vector2 = want
	var has_line := true
	match phase:
		"cast":
			var p: float = clampf(float(fr) / 14.0, 0.0, 1.0)
			dirv = back.slerp(lean, smoothstep(0.15, 0.55, p)).normalized()
			var fly: float = clampf((p - 0.40) / 0.52, 0.0, 1.0)
			has_line = p > 0.40
			bob = (grip + dirv * rod_len).lerp(want, fly) + Vector2(0, -sin(fly * PI) * 34.0)
		"wait":
			dirv = lean.rotated(sin(t_ms / 650.0) * 0.04); bob += Vector2(0, sin(t_ms / 650.0) * 2.0)
		"bite":
			dirv = lean.rotated(sin(t_ms / 90.0) * 0.12); bob += Vector2(sin(t_ms / 70.0) * 2.0, 3.0 + sin(t_ms / 90.0) * 3.0)
		"reel":
			dirv = lean.slerp(back, 0.28 + 0.05 * sin(t_ms / 150.0)).normalized()
			bob = want.lerp(feet, 0.22) + Vector2(sin(t_ms / 210.0) * 7.0, sin(t_ms / 130.0) * 3.0)
		"catch":
			dirv = lean.slerp(back, 0.6).normalized(); bob = grip + dirv * rod_len + Vector2(0, 16)
	return {"grip": grip, "tip": grip + dirv * rod_len, "dir": dirv, "bob": bob, "has_line": has_line}

func rod(ci: CanvasItem, feet: Vector2, face: Vector2, phase: String, fr: int, t_ms: float, sc: float = 2.0, at: Vector2 = Vector2.INF) -> void:
	var pts := rod_points(feet, face, phase, fr, t_ms, sc, at)
	var grip: Vector2 = pts.grip; var tip: Vector2 = pts.tip; var dirv: Vector2 = pts.dir
	ci.draw_line(grip - dirv * 5.0, tip, Color("3a2416"), 4.0)
	ci.draw_line(grip - dirv * 5.0, grip + dirv * 6.0, Color("6b4323"), 3.0)
	ci.draw_line(grip + dirv * 4.0, tip, Color("b07a44"), 1.6)
	if not pts.has_line: return
	var bob: Vector2 = pts.bob
	var sag: float = 0.0 if phase in ["reel", "catch"] else clampf(tip.distance_to(bob) * 0.16, 0.0, 16.0) * (0.4 if phase == "bite" else 1.0)
	var ln := PackedVector2Array()
	for i in 9:
		var u: float = float(i) / 8.0
		ln.append(tip.lerp(bob, u) + Vector2(0, sin(u * PI) * sag))
	ci.draw_polyline(ln, Color(0.92, 0.96, 1.0, 0.8), 1.2)
	ci.draw_circle(bob, 3.6, Color(0.10, 0.10, 0.18, 0.8)); ci.draw_circle(bob, 2.7, Color("d8403a")); ci.draw_circle(bob + Vector2(0, -1.3), 1.5, Color(1, 1, 1, 0.95))

# the weapon in your hand while a blow's being struck. Icons lie on the diagonal, point up and to the right, so `ang` (the
# way the weapon points) is turned an eighth. `back` slides the grip along it, for a thrust
func hand_weapon(ci: CanvasItem, k: String, hand: Vector2, ang: float, back: float = 0.0, sc: float = 1.0, mod: Color = Color.WHITE) -> void:
	var a: Dictionary = atlas.get("wi_" + k, {})
	if a.is_empty(): return
	var sz := Vector2(a.r[2], a.r[3]) * sc
	ci.draw_set_transform_matrix(base_xf * Transform2D(ang + PI * 0.25, hand + Vector2.from_angle(ang) * back))
	ci.draw_texture_rect_region(tex(a.f), Rect2(Vector2(-5.0 * sc, -sz.y + 5.0 * sc), sz), Rect2(a.r[0], a.r[1], a.r[2], a.r[3]), mod)
	ci.draw_set_transform_matrix(base_xf)

# a whole blow: `u` runs 0 to 1 through it; `wind` 0 to 1 is the hammer (or a held charge) coming up behind you first
func blow(ci: CanvasItem, k: String, at: Vector2, ang: float, u: float, dirn: float = 1.0, wide: float = 1.1, wind: float = -1.0) -> void:
	var hand: Vector2 = at + Vector2(0, -8) + Vector2.from_angle(ang) * 6.0
	var e: float = 1.0 - (1.0 - u) * (1.0 - u)
	match k:
		"spear":
			hand_weapon(ci, k, hand, ang, -26.0 * wind if wind >= 0.0 else sin(minf(1.0, u * 1.25) * PI) * 44.0 - 8.0)
		"hammer":
			if wind >= 0.0: hand_weapon(ci, k, hand, ang - (0.6 + 1.9 * wind), 0.0, 1.1)
			else: hand_weapon(ci, k, hand, ang - 2.0 + 4.0 * e, 4.0, 1.1)
		_: hand_weapon(ci, "sword", hand, ang + (-wide + 2.0 * wide * minf(1.0, e * 1.3)) * dirn, 0.0, 1.0)

# riding: horse sheet (rh_<coat>_<saddle>, 32x48 frames) under a rider sheet (hr_<look>, 32x32 frames at the top of the horse frame)
# blocks: 0 idle (2 frames), 1 walk (4), 2 run (6); rows down, up, right, left
func ride(ci: CanvasItem, look: String, horse: String, feet: Vector2, face: Vector2, moving: bool, fast: bool, t_ms: float, sc: float = 2.0) -> void:
	var th := tex("chars/%s.png" % horse)
	var tr := tex("chars/hr_%s.png" % look.substr(3))
	if th == null or tr == null: return
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var blk := (2 if fast else 1) if moving else 0
	var n: int = [2, 4, 6][blk]
	var fr := int(t_ms / [420.0, 130.0, 85.0][blk]) % n
	var o := feet + Vector2(-16.0 * sc, -41.0 * sc)
	ci.draw_texture_rect_region(th, Rect2(o, Vector2(32, 48) * sc), Rect2(fr * 32, (blk * 4 + d) * 48, 32, 48))
	ci.draw_texture_rect_region(tr, Rect2(o, Vector2(32, 32) * sc), Rect2(fr * 32, (blk * 4 + d) * 32, 32, 32))

# ---- fight sprites: monster sheets (side-on, facing right; blocks: 0 walk, 1 idle, 2 hurt, 3 death, 4 attack; one row each)
var mon_info := {}
# empty rows under the feet in each monster sheet (the slimes sit in the middle of a 32px frame), so a
# monster stands on its shadow and its hit point instead of floating a hand's width above both
var mon_pad := {}
# a soft round light: one picture instead of nine circles on top of each other (v4.3), so there are no rings in it and it costs a ninth
var glow_tx: ImageTexture = null
func glow(ci: CanvasItem, at: Vector2, r: float, c: Color, a: float) -> void:
	if a <= 0.0 or r <= 0.0: return
	if glow_tx == null:
		var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96: im.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - Vector2(x - 47.5, y - 47.5).length() / 47.0, 0.0, 1.0)))
		glow_tx = ImageTexture.create_from_image(im)
	ci.draw_texture_rect(glow_tx, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.r, c.g, c.b, minf(1.0, a)))

func mon_foot(key: String, t: Texture2D, fw: int, fh: int, n: int) -> int:
	if mon_pad.has(key): return int(mon_pad[key])
	var img: Image = t.get_image()
	var low := 0
	if img != null:
		for fr in mini(n, 4):
			for y in range(fh - 1, -1, -1):
				var hit := false
				for x in fw:
					if img.get_pixel(fr * fw + x, y).a > 0.3: hit = true; break
				if hit: low = maxi(low, y); break
	mon_pad[key] = maxi(0, fh - 1 - low) if low > 0 else 0
	return int(mon_pad[key])

func mon(ci: CanvasItem, key: String, feet: Vector2, face_x: float, state: String, prog: float, t_ms: float, tint: Color = Color.WHITE, size: float = 1.0, rim: Color = Color(0, 0, 0, 0)) -> bool:
	if mon_info.is_empty():
		mon_info = _json("res://art/mon.json")
	if not mon_info.has(key): return false
	var t := tex("mon/%s.png" % key)
	if t == null: return false
	var inf: Dictionary = mon_info[key]
	var fw: int = int(inf.fw)
	var fh: int = int(inf.fh)
	var na: Array = inf.na
	var blk := 0
	var fr := 0
	match state:
		"wind":
			# clamped: a wind-up longer than the base tell (feints, slow foes) gave a negative frame, and the
			# monster vanished for the first part of its attack
			blk = 4; fr = clampi(int(prog * float(maxi(1, int(inf.hit)))), 0, int(na[4]) - 1)      # v4.3: up to the blow, and the blow itself is "hit"
		"hit":
			blk = 4; fr = clampi(int(inf.hit) + int(prog * float(int(na[4]) - int(inf.hit))), 0, int(na[4]) - 1)
		"die":
			blk = 3; fr = clampi(int(prog * float(na[3])), 0, int(na[3]) - 1)
		"stun":
			if int(inf.up) == 4: blk = 1; fr = int(t_ms / 260.0) % int(na[1])      # (those sheets' hurt row is a red flash: too much of it for a second and a half)
			else: blk = 2; fr = int(t_ms / 120.0) % int(na[2])
		"idle":
			blk = 1; fr = int(t_ms / 200.0) % int(na[1])
		_:
			blk = 0; fr = int(t_ms / 110.0) % int(na[0])
	blk *= int(inf.up)      # the tr_ sheets have four facings to each kind of row. Until v4.3 this read them as one, so nobody in the Descent ever swung, and most of them went blank at the end of the wind-up
	var sc: float = float(inf.H5) / float(fh) * size
	var sz := Vector2(fw, fh) * sc
	var pad: float = float(mon_foot(key, t, fw, fh, int(na[0]))) * sc
	ci.draw_set_transform_matrix(base_xf * Transform2D(0.0, Vector2(-1.0 if face_x < 0.0 else 1.0, 1.0), 0.0, feet))
	if rim.a > 0.0:      # v4.3: a light edge under it (tools/bake_foe_rims.py), so a dark thing on a dark floor has a shape
		var rt := tex("mon/rim_%s.png" % key)
		if rt != null: ci.draw_texture_rect_region(rt, Rect2(Vector2(-sz.x * 0.5, -sz.y + 2.0 + pad), sz), Rect2(fr * fw, blk * fh, fw, fh), rim)
	ci.draw_texture_rect_region(t, Rect2(Vector2(-sz.x * 0.5, -sz.y + 2.0 + pad), sz), Rect2(fr * fw, blk * fh, fw, fh), tint)
	ci.draw_set_transform_matrix(base_xf)
	return true

# v4.4: how somebody in a fight is standing. Set it before hero_fight / totem_fight; both sheets have the same five kinds of row
#   pose "hurt" a flinch, "down" the collapse (down_ms since), "" whatever they're doing. step 1..3 the blow in a combo, kind the weapon
var pose := {"p": "", "down_ms": 0.0, "step": 1, "k": "sword"}
func swing_fr(n: int, u: float, step: int) -> int:      # the ten-frame sheets have two different swings in them, one after the other
	u = clampf(u, 0.0, 0.999)
	if n < 10: return int(u * float(n))
	return 6 + int(u * 4.0) if step == 2 else (1 + int(u * 9.0) if step == 3 else 1 + int(u * 5.0))
# [row block, frame] for the pose you're in. `n4` is how many frames the swing has; `arms` that the sheet has a bare-handed swing too
func fight_fr(moving: bool, swing: float, t_ms: float, na: Array, arms: bool) -> Array:
	match String(pose.p):
		"down": return [3, mini(int(float(pose.down_ms) / 150.0), int(na[3]) - 1)]
		"hurt": return [2, 2]      # the one that's a wince. The others are a white flash
	if swing > 0.0:
		var u: float = 1.0 - swing / 0.2
		if String(pose.k) != "sword" and int(na[4]) >= 10: return [5, clampi(int(maxf(0.0, u) * 6.0), 0, 5)] if arms else [4, 6]      # it's got no sword in its hand: the weapon's drawn over it
		return [4, swing_fr(int(na[4]), u, int(pose.step))]
	var blk := 0 if moving else 1
	return [blk, int(t_ms / 95.0) % maxi(1, int(na[blk]))]

# hero with sword in the sheet (block 4 = sword swing, 10 frames), used by fights
func hero_fight(ci: CanvasItem, feet: Vector2, face: Vector2, moving: bool, swing: float, t_ms: float, tint: Color = Color.WHITE, sc: float = 2.0) -> void:
	var t := tex("chars/%s.png" % G.look_sheet())
	if t == null: return
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var bf: Array = fight_fr(moving, swing, t_ms, [6, 4, 4, 4, 10], true); var blk: int = bf[0]; var fr: int = bf[1]
	ci.draw_texture_rect_region(t, Rect2(feet + Vector2(-16.0 * sc, -29.0 * sc), Vector2(32, 32) * sc), Rect2(fr * 32, blk * 128 + d * 32, 32, 32), tint)


# ---- totem hero sprites (web 'h5_*' sheets): block = 4 direction rows (down, up, right, left) per action: 0 walk, 1 idle, 2 hurt, 3 death, 4 sword
var tot_info := {}
func totem_key(i: int) -> String:
	match i:
		1: return "h5_knight%d" % clampi(1 + int(G.s.get("bosses", 0)), 1, 10)
		2: return "h5_foxmage"
		3: return "h5_warden"
	return "h5_summoner"

func totem_fight(ci: CanvasItem, feet: Vector2, face: Vector2, moving: bool, swing: float, t_ms: float, ti: int, tint: Color = Color.WHITE) -> bool:
	if tot_info.is_empty(): tot_info = _json("res://art/tot.json")
	var key := totem_key(ti)
	if not tot_info.has(key): return false
	var t := tex("tot/%s.png" % key)
	if t == null: return false
	var fw: int = int(tot_info[key].fw)
	var fh: int = int(tot_info[key].fh)
	var na: Array = tot_info[key].na
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var bf: Array = fight_fr(moving, swing, t_ms, na, false); var blk: int = bf[0]; var fr: int = bf[1]
	var sc := 2.0
	var sz := Vector2(fw, fh) * sc
	ci.draw_texture_rect_region(t, Rect2(feet + Vector2(-sz.x * 0.5, -sz.y + 3.0 * sc), sz), Rect2(fr * fw, (blk * 4 + d) * fh, fw, fh), tint)
	return true

# ---- the totem's badge (v2.4): its own shape and colour in a ring that fills with charge. While a call's running the ring
# counts it down in white. k is anything in `up` seconds left of `dur`; err shakes it
const TOT_ICON := [
	["..######....", ".#......#...", ".#..##..###.", ".#.####.#..#", ".#.####.#..#", ".#..##..#..#", ".#..##..#..#", ".#......#..#", "..######...#", "...#.......#", "....########", "............"],
	["............", ".####..####.", ".#..####..#.", ".#...##...#.", ".#...##...#.", ".#.######.#.", ".#...##...#.", ".#...##...#.", "..#..##..#..", "...#.##.#...", "....####....", ".....##....."],
	["......#.....", ".....##.....", "....###..#..", "...####.##..", "..#####.##..", "..#########.", ".##########.", ".####..####.", ".###....###.", "..##....##..", "...##..##...", "....####...."],
	[".....##.....", "....####....", "...##.###...", "..###.####..", ".####.#####.", ".##.#.#.###.", ".###.##.###.", ".####.#####.", "..###.####..", "....#.#.....", ".....##.....", ".....##....."]]
func totem_badge(ci: CanvasItem, at: Vector2, i: int, ch: float, left: float = 0.0, err: float = 0.0, held: float = 0.0) -> void:
	var c: Color = G.TOTEMS[i].col
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var full: bool = ch >= 100.0
	if err > 0.0: at.x += sin(err * 60.0) * 4.0
	if full and left <= 0.0: ci.draw_circle(at, 25.0 + 2.0 * sin(t * 4.0), Color(c, 0.28))
	ci.draw_circle(at, 21.0, Color("10201f")); ci.draw_arc(at, 19.0, 0, TAU, 32, Color(1, 1, 1, 0.14), 4.0)
	if left > 0.0: ci.draw_arc(at, 19.0, -PI / 2.0, -PI / 2.0 + TAU * left, 32, Color.WHITE, 4.0)
	elif ch > 0.5: ci.draw_arc(at, 19.0, -PI / 2.0, -PI / 2.0 + TAU * ch / 100.0, 32, Color("e05a4a") if err > 0.0 else c, 4.0)
	if held > 0.0: ci.draw_arc(at, 24.0, -PI / 2.0, -PI / 2.0 + TAU * held, 32, Color.WHITE, 2.0)
	var ic: Color = c if full or left > 0.0 else c.lerp(Color("5a6a68"), 0.55)
	for y in 12:
		for x in 12: if TOT_ICON[i][y][x] == "#": ci.draw_rect(Rect2(at + Vector2(-12 + x * 2, -12 + y * 2), Vector2(2, 2)), ic)

# ---- farm animals (ranch sheets): blocks of 4 direction rows (down, up, right, left): 0 walk, 1 idle
var an_info := {}

# pack companions (Ninja Adventure animals): two-frame strip, sit then run, drawn facing right
func pet_strip(ci: CanvasItem, key: String, feet: Vector2, face: Vector2, moving: bool, t_ms: float, sc: float, tint: Color) -> void:
	var t := tex("an/%s.png" % key)
	if t == null: return
	var fw: int = t.get_width() / 2
	var fh: int = t.get_height()
	var k: float = sc * 1.5
	var fr := (int(t_ms / 170.0) % 2) if moving else 0
	var bob: float = absf(sin(t_ms / 110.0)) * 2.0 if moving else 0.0
	var flip: bool = face.x < -0.1
	var sz := Vector2(fw, fh) * k
	var x0: float = feet.x - sz.x * 0.5
	var r := Rect2(Vector2(x0, feet.y - sz.y + 2.0 * k - bob), sz)
	if flip: r = Rect2(Vector2(x0 + sz.x, r.position.y), Vector2(-sz.x, sz.y))
	ci.draw_texture_rect_region(t, r, Rect2(fr * fw, 0, fw, fh), tint)

func animal(ci: CanvasItem, key: String, feet: Vector2, face: Vector2, moving: bool, t_ms: float, sc: float = 2.0, tint: Color = Color.WHITE, state: String = "") -> void:
	if key.begins_with("pt_"):
		pet_strip(ci, key, feet, face, moving, t_ms, sc, tint); return
	if an_info.is_empty(): an_info = _json("res://art/an.json")
	if not an_info.has(key): return
	var t := tex("an/%s.png" % key)
	if t == null: return
	var fw: int = int(an_info[key].fw)
	var na: Array = an_info[key].na
	var d := 0
	if absf(face.x) > absf(face.y): d = 2 if face.x > 0 else 3
	else: d = 0 if face.y >= 0 else 1
	var blk := 0 if moving else 1
	if not moving and state == "eat" and na.size() > 2 and int(na[2]) > 1: blk = 2
	elif not moving and state == "sleep" and na.size() > 3 and int(na[3]) > 1: blk = 3
	var n := maxi(1, int(na[blk]))
	var fr := int(t_ms / (200.0 if blk < 2 else 320.0)) % n
	var sz := Vector2(fw, fw) * sc
	ci.draw_texture_rect_region(t, Rect2(feet + Vector2(-sz.x * 0.5, -sz.y + 3.0 * sc), sz), Rect2(fr * fw, (blk * 4 + d) * fw, fw, fw), tint)

# a wild animal (tools/bake_wild.py): six blocks of four rows, one for each of these. `st` is one of them; `spd` is ms a frame
const WL_ST := ["walk", "idle", "eat", "sleep", "run", "call"]
const WL_MS := [170.0, 520.0, 420.0, 900.0, 90.0, 260.0]
func wild(ci: CanvasItem, key: String, feet: Vector2, face: Vector2, st: String, t_ms: float, sc: float = 2.0, tint: Color = Color.WHITE) -> void:
	if an_info.is_empty(): an_info = _json("res://art/an.json")
	var t := tex("an/%s.png" % key)
	if t == null or not an_info.has(key): return
	var b: int = maxi(0, WL_ST.find(st)); var fw: int = int(an_info[key].fw); var n: int = maxi(1, int(an_info[key].na[b]))
	var d: int = (2 if face.x > 0 else 3) if absf(face.x) >= absf(face.y) * 0.8 else (0 if face.y >= 0 else 1)
	var sz := Vector2(fw, fw) * sc
	ci.draw_texture_rect_region(t, Rect2((feet + Vector2(-sz.x * 0.5, -sz.y)).round(), sz), Rect2(int(t_ms / float(WL_MS[b])) % n * fw, (b * 4 + d) * fw, fw, fw), tint)

# ---- UI skin: the web build's brass-on-teal identity (panel #0b1a1c, raised #122a2d, line #2a4a4d, brass #d8b05a, ink #f0e7d3)
const UI_PANEL := Color("0b1a1c")
const UI_HI := Color("122a2d")
const UI_LINE := Color("2a4a4d")
const UI_BRASS := Color("d8b05a")
const UI_BRASS_INK := Color("1d1607")
const UI_INK := Color("f0e7d3")
const UI_MUTED := Color("9bb2ab")
const UI_HURT := Color("e0384a")
# tool tiers, the same five everywhere a tier is shown (hotbar, backpack, smith)
const TIER_N := ["Basic", "Copper", "Iron", "Gold", "Iridium"]
const TIER_COL := [Color("9a9488"), Color("d0804a"), Color("b8c4cc"), Color("f0c850"), Color("b07ae8")]
# what kind of thing an item is, shown as a coloured chip on every bag cell
const CAT_COL := {"Seed": Color("8ccf6a"), "Crop": Color("c8e070"), "Fish": Color("5aa8d8"), "Forage": Color("7ab86a"), "Animal": Color("f0e0b0"),
	"Artisan": Color("e0a060"), "Food": Color("f08a6a"), "Mineral": Color("a8b0c0"), "Material": Color("b0a088"), "Treasure": Color("d8b05a"), "Key item": Color("c890f0")}
var _sb := {}

# ---- shared feedback pieces (v0.53): the same heart, number and vignette in the valley and in every fight
# a heart: 2 = full, 1 = left half, 0 = empty. Drawn as one shape at any size so it reads at a glance.
func heart_pts(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var t: float = float(i) / 28.0 * TAU
		var x: float = 16.0 * pow(sin(t), 3)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y + 1.5) * s / 17.0)
	return pts

func heart(ci: CanvasItem, c: Vector2, s: float, fill: int, pulse: float = 0.0) -> void:
	var sc: float = s * (1.0 + 0.25 * pulse)
	ci.draw_colored_polygon(heart_pts(c + Vector2(0, 1.5), sc + 2.0), Color(0, 0, 0, 0.55))
	ci.draw_colored_polygon(heart_pts(c, sc + 1.5), Color("2a0c10"))
	ci.draw_colored_polygon(heart_pts(c, sc), Color("4a1a20"))
	if fill >= 2:
		ci.draw_colored_polygon(heart_pts(c, sc), UI_HURT.lerp(Color.WHITE, 0.6 * pulse))
		ci.draw_circle(c + Vector2(-sc * 0.38, -sc * 0.3), sc * 0.16, Color(1, 1, 1, 0.55))
	elif fill == 1:
		var half := PackedVector2Array()
		for p in heart_pts(c, sc):
			half.append(Vector2(minf(p.x, c.x), p.y))
		ci.draw_colored_polygon(half, UI_HURT)

# a row of hearts for hp half-hearts out of mx (both counted in halves, like Zelda)
func hearts(ci: CanvasItem, at: Vector2, hp: int, mx: int, s: float = 9.0, pitch: float = 22.0, pulse: float = 0.0, lost: int = -1) -> void:
	var n: int = (mx + 1) / 2
	for i in n:
		var fill: int = clampi(hp - i * 2, 0, 2)
		heart(ci, at + Vector2(i * pitch, 0), s, fill, pulse if (lost >= 0 and i == lost) else 0.0)

# a soft oval shadow under feet (a full circle reads as a hole in the floor)
func shadow(ci: CanvasItem, c: Vector2, rx: float, a: float = 0.28) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t: float = float(i) / 20.0 * TAU
		pts.append(c + Vector2(cos(t) * rx, sin(t) * rx * 0.38))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, a))

# text with a dark outline: damage numbers, combat calls, anything that floats over the world
# ---- words (v1.8). Every word the game writes goes through ds / dms, so one setting makes them all bigger, and nothing's ever
# smaller than TEXT_MIN (a capital 9 pixels tall, which a Deck's screen needs). Text never outgrows the width or the lines
# it was given: it steps back towards the size it was asked for until it fits.
const TEXT_MIN := 13
func big_sz(sz: int) -> int: return maxi(maxi(sz, TEXT_MIN), int(round(float(sz) * 1.22)) if Save.big_text() and sz < 34 else 0)

# v4.9: while this is on, every line of writing and every panel is noted in the order it's drawn, so `--texts` can find what's cut off, covered or
# off the screen. A row: [what, where, cut, how solid]; a panel is ["", where, false, 1]
var txt_on := false
var txt: Array = []
var txt_ui := 0      # where in the list the screen's own writing starts, after the world's
func txt_note(ci: CanvasItem, f: Font, pos: Vector2, t: String, al: int, w: float, z: int, lines: int, a: float) -> void:
	if a < 0.3 or t.strip_edges() == "": return
	var one: Vector2 = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z); var s: Vector2 = one if lines < 0 else f.get_multiline_string_size(t, al, w, z)
	var cut: bool = (lines < 0 and w > 0.0 and one.x > w + 1.0) or (lines > 0 and s.y > f.get_height(z) * float(lines) + 1.0)
	var x: float = pos.x
	if w > 0.0: x += 0.0 if al == HORIZONTAL_ALIGNMENT_LEFT else ((w - s.x) * (0.5 if al == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
	txt.append([t, ci.get_global_transform_with_canvas() * Rect2(x, pos.y - f.get_ascent(z) * 0.8, s.x, s.y - f.get_height(z) * 0.3), cut, a])
var txt_seen := {}
func txt_faults(what: String) -> int:      # says what's wrong with the writing on the screen, each fault once
	var t: Array = txt.slice(txt_ui); var bad_n := 0
	for i in t.size():
		if String(t[i][0]) == "": continue
		var r: Rect2 = t[i][1]; var s: String = String(t[i][0]).replace("\n", " / "); var bad := ""
		if bool(t[i][2]): bad = "CUT"
		elif not Rect2(-2, -2, 1284, 724).encloses(r): bad = "OFF"
		else:
			for j in range(i + 1, t.size()):
				var q: Rect2 = t[j][1]; var x: Vector2 = r.grow(-2).intersection(q.grow(-2)).size
				if x.x < 4.0 or x.y < 3.0 or String(t[j][0]) == String(t[i][0]): continue
				bad = "UNDER a panel" if String(t[j][0]) == "" else "OVERLAPS '%s'" % String(t[j][0]).left(40); break
		if bad == "": continue
		bad_n += 1
		if not txt_seen.has(s + bad): txt_seen[s + bad] = true; print("TEXT %-28s %s  | %s  %s" % [what, bad, s.left(150), str(Rect2i(r))])
	return bad_n
func fit_sz(f: Font, t: String, w: float, sz: int) -> int:
	var z: int = big_sz(sz)
	if w > 0.0:
		while z > sz and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: z -= 1
	return z

func tw(f: Font, t: String, sz: int) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, big_sz(sz)).x

func ds(ci: CanvasItem, f: Font, pos: Vector2, t: String, al: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, sz: int = 16, col: Color = Color.WHITE) -> void:
	var z: int = fit_sz(f, t, w, sz)
	if txt_on: txt_note(ci, f, pos, t, al, w, z, -1, col.a)
	ci.draw_string(f, pos, t, al, w, z, col)

# the size a paragraph can be drawn at in the room its line count allowed for
func para_sz(f: Font, t: String, al: int, w: float, sz: int, lines: int) -> int:
	var z: int = big_sz(sz)
	if z == sz: return sz
	var room: float = f.get_height(sz) * float(lines) if lines > 0 else INF
	while z > sz and f.get_multiline_string_size(t, al, w, z).y > room: z -= 1
	return z

func dms(ci: CanvasItem, f: Font, pos: Vector2, t: String, al: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, sz: int = 16, lines: int = -1, col: Color = Color.WHITE) -> void:
	var z: int = para_sz(f, t, al, w, sz, lines)
	if txt_on: txt_note(ci, f, pos, t, al, w, z, maxi(lines, 0), col.a)
	ci.draw_multiline_string(f, pos, t, al, w, z, lines, col)

# several paragraphs one under another, in a box: as large as the setting asks for, or as large as they'll all go in. Returns where the next would start
func paras(ci: CanvasItem, f: Font, at: Vector2, ts: Array, w: float, h: float, sz: int, gap: float, col: Color, dot: bool = false) -> float:
	var z: int = big_sz(sz)
	var tall := func(q: int) -> float:
		var s: float = -gap
		for t in ts: s += f.get_multiline_string_size(String(t), HORIZONTAL_ALIGNMENT_LEFT, w, q).y + gap
		return s
	while z > TEXT_MIN and tall.call(z) > h: z -= 1
	var y: float = at.y
	for t in ts:
		if txt_on: txt_note(ci, f, Vector2(at.x, y), String(t), HORIZONTAL_ALIGNMENT_LEFT, w, z, 0, col.a)
		if dot: ci.draw_circle(Vector2(at.x - 12.0, y - 5.0), 3.5, UI_BRASS)
		ci.draw_multiline_string(f, Vector2(at.x, y), String(t), HORIZONTAL_ALIGNMENT_LEFT, w, z, -1, col); y += f.get_multiline_string_size(String(t), HORIZONTAL_ALIGNMENT_LEFT, w, z).y + gap
	if txt_on and y - gap - at.y > h + 2.0: txt.append(["(%d paragraphs)" % ts.size(), ci.get_global_transform_with_canvas() * Rect2(at, Vector2(w, y - at.y)), true, 1.0])
	return y
func otext(ci: CanvasItem, f: Font, pos: Vector2, s: String, sz: int, col: Color, w: float = 160.0) -> void:
	var ff: Font = f_body if f_body != null else f
	sz = fit_sz(ff, s, w, sz)
	ci.draw_string_outline(ff, pos - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, 5, Color(0.05, 0.03, 0.04, col.a * 0.9))
	ds(ci, ff, pos - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, sz, col)

# a red wash in from the screen edges: getting hit, and a slower pulse when nearly out of hearts
func vignette(ci: CanvasItem, r: Rect2, col: Color, a: float) -> void:
	if Save.calm(): a *= 0.45
	if a <= 0.01: return
	var steps := 10
	for i in steps:
		var k: float = float(i) / float(steps)
		var inset: float = k * 90.0
		var c := Color(col.r, col.g, col.b, a * (1.0 - k) * 0.22)
		ci.draw_rect(Rect2(r.position.x + inset, r.position.y + inset, r.size.x - inset * 2.0, 9.0), c)
		ci.draw_rect(Rect2(r.position.x + inset, r.end.y - inset - 9.0, r.size.x - inset * 2.0, 9.0), c)
		ci.draw_rect(Rect2(r.position.x + inset, r.position.y + inset + 9.0, 9.0, r.size.y - inset * 2.0 - 18.0), c)
		ci.draw_rect(Rect2(r.end.x - inset - 9.0, r.position.y + inset + 9.0, 9.0, r.size.y - inset * 2.0 - 18.0), c)

func _box(key: String, bg: Color, border: Color, bw: int, rad: int) -> StyleBoxFlat:
	if not _sb.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = bg; s.border_color = border
		s.set_border_width_all(bw); s.set_corner_radius_all(rad)
		s.anti_aliasing = false
		_sb[key] = s
	return _sb[key]

# nine-patch frames from the Ninja Adventure UI theme, enlarged 3x with nearest filtering so the pixels stay crisp
var _nine_cache := {}

func _nine(key: String, file: String, m: Array, tint: Color, flat: bool = true) -> StyleBoxTexture:
	if _nine_cache.has(key): return _nine_cache[key]
	var img: Image = null
	if ResourceLoader.exists("res://art/ui/" + file):
		img = (load("res://art/ui/" + file) as Texture2D).get_image()
	else:
		img = Image.load_from_file("res://art/ui/" + file)
	if img == null:
		_nine_cache[key] = null; return null
	if flat:
		# the source interior has a baked light-top/dark-bottom shade that shows as a hard step when the centre is stretched, so flatten it to its average tone
		var ix0: int = int(m[0]); var iy0: int = int(m[1]); var ix1: int = img.get_width() - int(m[2]); var iy1: int = img.get_height() - int(m[3])
		var sum := Color(0, 0, 0, 0); var n := 0
		for yy in range(iy0, iy1):
			for xx in range(ix0, ix1):
				sum += img.get_pixel(xx, yy); n += 1
		# edge strips are stretched along their length too, so make each one uniform along that length (taken from its middle pixel)
		var w: int = img.get_width(); var h: int = img.get_height()
		var mx: int = (ix0 + ix1) / 2; var my: int = (iy0 + iy1) / 2
		for xx in range(0, ix0):
			var c1: Color = img.get_pixel(xx, my)
			for yy in range(iy0, iy1): img.set_pixel(xx, yy, c1)
		for xx in range(ix1, w):
			var c2: Color = img.get_pixel(xx, my)
			for yy in range(iy0, iy1): img.set_pixel(xx, yy, c2)
		for yy in range(0, iy0):
			var c3: Color = img.get_pixel(mx, yy)
			for xx in range(ix0, ix1): img.set_pixel(xx, yy, c3)
		for yy in range(iy1, h):
			var c4: Color = img.get_pixel(mx, yy)
			for xx in range(ix0, ix1): img.set_pixel(xx, yy, c4)
		if n > 0:
			var avg: Color = sum / float(n)
			for yy in range(iy0, iy1):
				for xx in range(ix0, ix1):
					img.set_pixel(xx, yy, avg)
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = m[0] * 3; sb.texture_margin_top = m[1] * 3; sb.texture_margin_right = m[2] * 3; sb.texture_margin_bottom = m[3] * 3
	sb.modulate_color = tint
	_nine_cache[key] = sb
	return sb

func panel(ci: CanvasItem, r: Rect2, alpha: float = 0.94, brass: bool = true) -> void:
	if txt_on and alpha > 0.5: txt.append(["", ci.get_global_transform_with_canvas() * r, false, alpha])
	var nb := _nine("panel%d" % int(alpha * 100), "panel_dark.png", [6, 6, 6, 6], Color(0.62, 0.78, 0.8, clampf(alpha + 0.04, 0.0, 1.0)))
	if nb != null:
		ci.draw_style_box(nb, r); return
	var s := _box("p%d%s" % [int(alpha * 100), brass], Color(UI_PANEL, alpha), UI_BRASS if brass else UI_LINE, 2, 10)
	ci.draw_style_box(s, r)
	if brass:
		ci.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(4, 4)), UI_BRASS); ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 10, 6), Vector2(4, 4)), UI_BRASS)
		ci.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 10), Vector2(4, 4)), UI_BRASS); ci.draw_rect(Rect2(r.end - Vector2(10, 10), Vector2(4, 4)), UI_BRASS)

# list row / button: raised teal, or filled brass when selected
func button(ci: CanvasItem, r: Rect2, selected: bool) -> void:
	if txt_on: txt.append(["", ci.get_global_transform_with_canvas() * r, false, 1.0])
	var nb := _nine("bsel", "btn_sel.png", [3, 3, 3, 4], Color.WHITE, false) if selected else _nine("bnorm", "panel_dark.png", [5, 5, 5, 5], Color(0.45, 0.6, 0.64, 1.0))
	if nb != null:
		ci.draw_style_box(nb, r); return
	if selected: ci.draw_style_box(_box("bs", UI_BRASS, Color("8a6a2a"), 2, 8), r)
	else: ci.draw_style_box(_box("bn", UI_HI, UI_LINE, 2, 8), r)

# small brass tag (names, prompts)
func tag(ci: CanvasItem, r: Rect2) -> void:
	if txt_on: txt.append(["", ci.get_global_transform_with_canvas() * r, false, 1.0])
	ci.draw_style_box(_box("tg", UI_BRASS, Color("8a6a2a"), 2, 6), r)

# ---- mountain cliff with timber mine-door (ported from the web build's hand-drawn pixel cliff, mtn.js)
var _mtn_tex: ImageTexture = null
var _mtn_tex2: ImageTexture = null
func _hf(x: float, w: float) -> float:
	var d: float = minf(x, w - 1.0 - x)
	var v: float = minf(52.0, 3.0 + d * 1.5)
	if x > 84.0 and x < 160.0: v += 18.0 * pow(sin((x - 84.0) / 76.0 * PI), 1.4)
	v += sin(x * 0.31) * 1.6 + sin(x * 0.11 + 2.0) * 2.2
	return roundf(v)

func mtn_cliff() -> Texture2D:
	if _mtn_tex == null: _mtn_tex = _mtn_build(true)
	return _mtn_tex

# the same cliff without the mine door: a cut trail with steps climbing the rock to the mountain pass
func mtn_trail() -> Texture2D:
	if _mtn_tex2 == null: _mtn_tex2 = _mtn_build(false)
	return _mtn_tex2

func _mtn_build(door: bool) -> ImageTexture:
	var w := 244; var h := 100; var b := 88
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var tops := PackedFloat32Array(); tops.resize(w)
	var px := func(x: int, y: int, c: Color) -> void:
		if x >= 0 and x < w and y >= 0 and y < h: img.set_pixel(x, y, c)
	# far ridge
	for x in range(10, w - 10):
		var t := roundi(float(b) - (_hf(float(x), float(w)) + 9.0 + 5.0 * sin(float(x) * 0.07 + 1.0)))
		for y in range(maxi(0, t), b):
			px.call(x, y, Color("a9b7c2") if y < t + 2 else Color("8c9ba7"))
	# cliff body
	var pal := [Color("8a7866"), Color("7b6a58"), Color("6c5c4c"), Color("7f6e5c")]
	for x in w:
		var t2: int = b - int(_hf(float(x), float(w)))
		tops[x] = float(t2)
		for y in range(t2, b):
			var yy := y + (2 if x > 120 else 0)
			var band := yy / 7; var edge := yy % 7
			var col: Color = pal[(band + (x >> 5)) % 4]
			if edge == 0: col = Color("9a8874")
			elif edge == 6: col = Color("4f4236")
			if x < 4 or x > w - 5: col = Color("5b4d40")
			px.call(x, y, col)
	for i in 70:
		var x3 := int(rng.randf() * float(w))
		var y0 := int(tops[x3]) + 4 + int(rng.randf() * 40.0)
		var l := 3 + int(rng.randf() * 5.0)
		for k in l:
			if y0 + k < b - 1: px.call(x3, y0 + k, Color("4a3e33"))
		px.call(x3 + 1, y0, Color("9a8874"))
	for i in 60:
		var x4 := int(rng.randf() * float(w))
		var y4 := int(tops[x4]) + 3 + int(rng.randf() * 48.0)
		if y4 < b - 2:
			px.call(x4, y4, Color("a89682")); px.call(x4 + 1, y4, Color("a89682"))
	# grass lip
	for x in w:
		var t5 := int(tops[x])
		px.call(x, t5 - 1, Color("58963d")); px.call(x, t5, Color("6fae4a")); px.call(x, t5 + 1, Color("6fae4a")); px.call(x, t5 + 2, Color("3f7a30"))
		if rng.randf() < 0.35:
			px.call(x, t5 + 3, Color("3f7a30"))
			if rng.randf() < 0.4: px.call(x, t5 + 4, Color("58963d"))
		if rng.randf() < 0.18: px.call(x, t5 - 2, Color("7fc055"))
	# shrubs
	for i in 16:
		var sx := 6 + int(rng.randf() * float(w - 12))
		var st := int(tops[sx]) - 2
		for a in range(-2, 3):
			for bb in range(0, 3 - int(absf(float(a)) / 2.0)):
				px.call(sx + a, st - bb, Color("3f7a30") if bb == 0 else Color("58963d"))
	var dx := 122; var dw := 30; var dh := 36; var top := b - dh
	if not door:
		var ty0: int = int(tops[dx]) + 2
		for y in range(b - 1, ty0 - 1, -1):
			var k: float = float(b - 1 - y) / float(b - 1 - ty0)
			var half: int = int(9.0 - 3.0 * k)
			for a in range(-half, half + 1):
				var edge: bool = absi(a) >= half - 1
				var col: Color = Color("4a3e33") if edge else (Color("b49a74") if ((y / 3) % 2 == 0) else Color("9a8260"))
				px.call(dx + a + int(3.0 * sin(k * 5.0)), y, col)
		for y in range(b - 1, ty0, -9):
			var k2: float = float(b - 1 - y) / float(b - 1 - ty0)
			var sx: int = dx + int(3.0 * sin(k2 * 5.0))
			for yy in 5: px.call(sx - 10 - int(3.0 * k2), y - yy, Color("6b4a2a")); px.call(sx + 10 - int(-3.0 * k2) - 6, y - yy, Color("6b4a2a"))
		for a in range(-8, 9):
			for bb in 3: px.call(dx + a + int(3.0 * sin(5.0)), ty0 - 2 - bb, Color("2a2a30") if bb < 2 else Color("6b4a2a"))
	if door:
		# adit: stone arch + timber frame
		for a in range(-3, dw + 3):
			for bb in range(-5, 0):
				px.call(dx - dw / 2 + a, top + bb, Color("5b4d40") if (a + bb) % 5 == 0 else Color("9a8874"))
		for a in dw:
			for bb in dh:
				var g: float = 8.0 + roundf(10.0 * (1.0 - float(bb) / float(dh)))
				px.call(dx - dw / 2 + a, top + bb, Color((g + 4.0) / 255.0, g / 255.0, (g - 2.0) / 255.0))
		for bb in range(-2, dh):
			for a in 4:
				var fc1: Color = Color("8a6238") if a == 0 else (Color("4a3220") if a == 3 else Color("6b4a2a"))
				px.call(dx - dw / 2 - 2 + a, top + bb, fc1)
				px.call(dx + dw / 2 - 2 + a, top + bb, fc1)
		for a in range(-2, dw + 2):
			for bb in 4:
				px.call(dx - dw / 2 + a, top - 3 + bb, Color("8a6238") if bb == 0 else (Color("4a3220") if bb == 3 else Color("6b4a2a")))
		for s in [-1, 1]:
			var lx: int = dx + s * (dw / 2 + 5)
			for bb in 4: px.call(lx, top + 8 + bb, Color("3a2a1c"))
			for a in range(-1, 2):
				for bb in 3: px.call(lx + a, top + 12 + bb, Color("ffe08a") if bb == 1 else Color("ffb347"))
		for a in range(0, dw, 6):
			for bb in 3: px.call(dx - dw / 2 + a + 1, b - 1 - bb, Color("2a1d12"))
		# rails
		for y in range(b - 1, b + 6):
			px.call(dx - 5, y, Color("7c8088")); px.call(dx + 5, y, Color("7c8088"))
			if (y & 1) == 0:
				for a in range(-7, 8): px.call(dx + a, y, Color("6b4a2a"))
	# foot: boulders + grass tufts
	for i in 12:
		var bx := 4 + int(rng.randf() * float(w - 8))
		if absi(bx - dx) < dw / 2 + 8: continue
		var r := 2 + int(rng.randf() * 3.0)
		for a in range(-r, r + 1):
			for bb in r:
				if float(a * a) / float(r * r) + float(bb * bb) / float(r * r) <= 1.0:
					px.call(bx + a, b - 1 - bb, Color("a89682") if bb >= r - 1 else (Color("6c5c4c") if a > 0 else Color("8a7866")))
	for x in w:
		if rng.randf() < 0.6:
			var hh := 1 + int(rng.randf() * 3.0)
			for k in hh: px.call(x, b - 1 - k, Color("7fc055") if k == hh - 1 else Color("58963d"))
	# ground shadow
	for y in range(b, h):
		var a2 := 0.28 * (1.0 - float(y - b) / float(h - b))
		for x in range(2, w - 2):
			var cur := img.get_pixel(x, y)
			img.set_pixel(x, y, cur.lerp(Color(0.08, 0.12, 0.04), a2))
	return ImageTexture.create_from_image(img)

# soft ground ring and three orbiting motes in the colour of the hero's chosen element
static func el_aura(ci: CanvasItem, feet: Vector2, c: Color, r: float = 20.0) -> void:
	if c.a <= 0.0: return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	ci.draw_circle(feet + Vector2(0, 2), r + 8.0, Color(c, 0.09 + 0.03 * sin(t * 3.0)))
	ci.draw_arc(feet + Vector2(0, 3), r, 0.0, TAU, 28, Color(c, 0.5), 2.0)
	for k in 3:
		var an: float = t * 1.7 + float(k) * TAU / 3.0
		var pp: Vector2 = feet + Vector2(cos(an) * (r + 2.0), sin(an) * (r + 2.0) * 0.45 - 12.0 - 5.0 * sin(t * 2.0 + float(k)))
		ci.draw_circle(pp, 2.6, Color(c, 0.9)); ci.draw_circle(pp, 5.0, Color(c, 0.2))

# ---- the hotbar (v0.54): the live row of the backpack, ten slots, drawn the same in the valley and the Descent
const HB_PITCH := 62.0
const HB_CELL := 56.0
const HB_X0 := 330.0

func hotbar_slot_at(p: Vector2, y: float) -> int:
	for i in 10:
		if Rect2(Vector2(HB_X0 + i * HB_PITCH, y), Vector2(HB_CELL, HB_CELL)).has_point(p): return i
	return -1

# a slot's contents: icon (or AUTO), tier strip, count, the 1-0 key number
func pack_cell(ci: CanvasItem, f: Font, r: Rect2, e: Dictionary, on: bool, key_n: int = -1, dim: bool = false) -> void:
	button(ci, r, on)
	var id := String(e.get("id", ""))
	if key_n >= 0: ds(ci, f, r.position + Vector2(4, 13), str((key_n + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI_BRASS_INK if on else UI_MUTED)
	if id == "": return
	var ic: Array = G.pack_icon(id)
	var mod: Color = ic[1]
	if dim: mod.a = 0.35
	var isz: float = minf(36.0, r.size.x - 18.0)
	if String(ic[0]) == "":
		ds(ci, f, r.position + Vector2(0, r.size.y * 0.5 + 5.0), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, UI_BRASS_INK if on else UI_INK)
	elif String(ic[0]) == "g_d_scare":
		piece_tl(ci, "g_d_scare", r.position + Vector2((r.size.x - isz * 0.6) * 0.5, 6), Vector2(isz * 0.6, isz), mod)
	else:
		if ic.size() > 2 and bool(ic[2]):
			# a cooked dish shown by its main ingredient sits on a plate, so it never reads as the raw crop
			var pc: Vector2 = r.position + r.size * 0.5 + Vector2(0, isz * 0.28)
			ci.draw_set_transform_matrix(base_xf * Transform2D(0.0, Vector2(1.0, 0.42), 0.0, pc))
			ci.draw_circle(Vector2.ZERO, isz * 0.52, Color(0.93, 0.92, 0.88, mod.a))
			ci.draw_arc(Vector2.ZERO, isz * 0.52, 0.0, TAU, 24, Color(0.55, 0.5, 0.45, mod.a), 2.0)
			ci.draw_circle(Vector2.ZERO, isz * 0.34, Color(0.85, 0.83, 0.78, mod.a))
			ci.draw_set_transform_matrix(base_xf)
			var dz: float = isz * 0.8
			piece_tl(ci, String(ic[0]), r.position + (r.size - Vector2(dz, dz)) * 0.5 - Vector2(0, 5), Vector2(dz, dz), mod)
		else:
			piece_tl(ci, String(ic[0]), r.position + (r.size - Vector2(isz, isz)) * 0.5 - Vector2(0, 2), Vector2(isz, isz), mod)
	if G.ns_kind(id) == "tool":
		var t: int = G.tool_tier_of(G.ns_key(id))
		if t >= 0: ci.draw_rect(Rect2(r.position + Vector2(6, r.size.y - 8), Vector2(r.size.x - 12, 4)), TIER_COL[t])
	if G.stackable(id):
		var n: int = int(e.get("n", 0))
		otext(ci, f, r.position + Vector2(r.size.x - 16, r.size.y - 4), str(n), 13, UI_INK, 30.0)

func hotbar(ci: CanvasItem, f: Font, o: Vector2, y: float, flash_i: int = -1, flash_t: float = 0.0) -> void:
	var p: Array = G.pack()
	var row: int = int(G.s.get("hb_row", 0))
	var sel: int = int(G.s.get("hb_sel", 0))
	panel(ci, Rect2(o + Vector2(HB_X0 - 44, y - 8), Vector2(10 * HB_PITCH + 82, HB_CELL + 16)), 0.86, false)
	for i in 10:
		var e: Dictionary = p[row * 10 + i]
		var on: bool = i == sel
		var r := Rect2(o + Vector2(HB_X0 + i * HB_PITCH, y), Vector2(HB_CELL, HB_CELL))
		if on: r = Rect2(r.position - Vector2(0, 5), r.size + Vector2(0, 5))   # what's in hand stands up out of the row
		pack_cell(ci, f, r, e, on, i)
		if flash_t > 0.0 and flash_i == i: ci.draw_rect(r.grow(2), Color(1, 1, 0.85, clampf(flash_t / 0.3, 0.0, 1.0)), false, 3.0)
		if on: ci.draw_rect(r.grow(1), UI_BRASS, false, 2.0)
	# the shoulder buttons at the ends, the row pips (and the triggers) at the right
	var pad: bool = Inp.pad_last
	_hb_tag(ci, f, o + Vector2(HB_X0 - 38, y + 18), "LB" if pad else "")
	_hb_tag(ci, f, o + Vector2(HB_X0 + 10 * HB_PITCH + 2, y + 18), "RB" if pad else "")
	var px: float = HB_X0 + 10 * HB_PITCH + 46
	panel(ci, Rect2(o + Vector2(px - 6, y - 8), Vector2(58, HB_CELL + 16)), 0.86, false)
	for k in 4:
		var pr := Rect2(o + Vector2(px + 4 + k * 11, y + 6), Vector2(8, 8))
		var open: bool = k < G.pack_rows()
		ci.draw_rect(pr, UI_BRASS if k == row else (UI_INK if open else Color(UI_MUTED, 0.3)))
	ds(ci, f, o + Vector2(px - 6, y + 32), "ROW %d" % (row + 1), HORIZONTAL_ALIGNMENT_CENTER, 58, 12, UI_INK)
	ds(ci, f, o + Vector2(px - 6, y + 48), "LT  RT" if pad else "Tab", HORIZONTAL_ALIGNMENT_CENTER, 58, 11, UI_MUTED)
	# the name plate over what's in hand
	var he: Dictionary = p[row * 10 + sel]
	var hid := String(he.get("id", ""))
	var nm := "Empty hand" if hid == "" else G.pack_name(hid)
	if G.ns_kind(hid) == "tool":
		var tt: int = G.tool_tier_of(G.ns_key(hid))
		if tt >= 0: nm += "  ·  " + TIER_N[tt]
	if G.stackable(hid): nm += "   x%d" % G.pack_count(hid)
	var tw: float = tw(f, nm, 14) + 22.0
	var cx: float = HB_X0 + sel * HB_PITCH + HB_CELL * 0.5
	var plx: float = clampf(cx - tw * 0.5, 8.0, 1272.0 - tw)
	panel(ci, Rect2(o + Vector2(plx, y - 40), Vector2(tw, 26)), 0.9, false)
	ds(ci, f, o + Vector2(plx, y - 22), nm, HORIZONTAL_ALIGNMENT_CENTER, tw, 14, UI_INK)

func _hb_tag(ci: CanvasItem, f: Font, at: Vector2, s: String) -> void:
	if s == "": return
	tag(ci, Rect2(at, Vector2(30, 18)))
	ds(ci, f, at + Vector2(0, 13), s, HORIZONTAL_ALIGNMENT_CENTER, 30, 11, UI_BRASS_INK)
