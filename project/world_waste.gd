extends "res://world_dig.gd"
# ---------------------------------------------------------------- the Amber Waste (v1.6)
# East of Brookside, past the end of the trees. A zone like the others: tools/bake_waste.py bakes the ground and the
# sprites, tools/bake_rooms.py the two insides; the shapes below have to stay in step with them. Tables are in g.gd.
#
#     Ways in    the Salt Road, once the Stone circle's awake; the Glass Stair up from Delvers' Landing, once it's mended
#     Landmark   the Great Dome, over the Saltmarket
#     Only here  sunglass, dates and the rest, the oasis's own fish, Sefa's glass bench, the dig
#     Hidden     the Hall of Noon, behind the cliff. The sun floor opens it
#     The sun    it wears you down between ten and four, out of the shade. The well sees you right for the day
#   Story        "A Price Agreed" (stories.gd): Marta's sister

const AW := Vector2(2816, 1664)
const AW_TOP := 288.0
const AW_IN := Vector2(40, 960)
const AW_DOME := Vector2(900, 560)
const AW_SQ := Vector2(900, 860)
const AW_OASIS := Vector2(1560, 1080)
const AW_OASIS_R := Vector2(270, 112)
const AW_SUN := Vector2(2330, 500)
const AW_NOON := Vector2(2330, 262)
const AW_STAIR := Vector2(2620, 1440)
const AW_WELL := Vector2(1040, 940)
const AW_LION := Vector2(330, 400)
const AW_BONES := Vector2(640, 1450)
const AW_LODES := {"aw0": Vector2(180, 330), "aw1": Vector2(1290, 330), "aw2": Vector2(2700, 720), "aw3": Vector2(300, 1500), "aw4": Vector2(1290, 1440)}
const AW_SAND := [[Vector2(1290, 1430), Vector2(130, 62)], [Vector2(420, 1210), Vector2(96, 44)]]      # soft going
const AW_DIGS := [Vector2(2090, 900), Vector2(2180, 980), Vector2(2100, 1010), Vector2(2290, 900), Vector2(2280, 990), Vector2(2380, 900), Vector2(2460, 960), Vector2(2400, 1020), Vector2(2340, 1080), Vector2(2200, 890), Vector2(2560, 1100)]
const AW_WALLS := [[2030, 836, 2150, 860], [2190, 836, 2250, 860], [2030, 846, 2042, 974], [2238, 846, 2250, 914], [2320, 830, 2520, 854], [2320, 840, 2332, 944], [2508, 840, 2520, 1024], [2060, 1050, 2180, 1074], [2230, 1050, 2300, 1074], [2400, 1064, 2520, 1088]]
# houses and stalls: [piece, foot, size, half the width of what's solid, how deep it is]
const AW_HOUSES := [["wa_long", Vector2(560, 730), 1.0, 90.0, 60.0], ["wa_dome", Vector2(420, 800), 1.0, 42.0, 40.0], ["wa_flat", Vector2(560, 1060), 1.0, 60.0, 50.0], ["wa_tower", Vector2(1210, 740), 1.0, 40.0, 40.0], ["wa_shop", Vector2(1420, 780), 1.0, 60.0, 60.0],
	["wa_step", Vector2(1060, 1180), 1.0, 60.0, 60.0], ["wa_terr", Vector2(430, 1030), 0.9, 54.0, 50.0], ["wa_dome", Vector2(2700, 1180), 1.0, 42.0, 40.0]]
const AW_STALLS := [["wa_st_r", Vector2(720, 800)], ["wa_st_y", Vector2(1080, 800)], ["wa_st_b", Vector2(690, 960)], ["wa_st_g", Vector2(1120, 860)]]
const AW_BITS := [["wa_bkr", Vector2(766, 806), 1.0], ["wa_bky", Vector2(1036, 806), 1.0], ["wa_pot0", Vector2(640, 966), 1.0], ["wa_pot1", Vector2(800, 580), 1.0], ["wa_pot1", Vector2(1000, 580), 1.0], ["wa_pil", Vector2(2170, 440), 1.2], ["wa_pil", Vector2(2490, 440), 1.2], ["wa_pil", Vector2(2170, 620), 1.2], ["wa_pil", Vector2(2490, 620), 1.2],
	["wa_basin", Vector2(1280, 960), 1.0], ["wa_pilf", Vector2(2620, 940), 1.1], ["wa_skull", Vector2(1100, 1500), 1.0], ["wa_bone", Vector2(1840, 1500), 1.0]]
const AW_PALMS := [[Vector2(1290, 1010), 0], [Vector2(1330, 1190), 3], [Vector2(1480, 1246), 1], [Vector2(1790, 1210), 3], [Vector2(1856, 1040), 0], [Vector2(1440, 950), 1], [Vector2(1700, 956), 3], [Vector2(330, 880), 0], [Vector2(660, 700), 1], [Vector2(1300, 690), 0], [Vector2(2640, 1200), 1], [Vector2(740, 1130), 0]]
const AW_ROCKS := [Vector2(90, 620), Vector2(700, 340), Vector2(1080, 320), Vector2(1660, 420), Vector2(1840, 330), Vector2(2080, 680), Vector2(2680, 440), Vector2(2760, 1010), Vector2(2100, 1520), Vector2(1560, 1540), Vector2(900, 1560), Vector2(120, 1340), Vector2(2420, 1570), Vector2(1780, 560)]
const AW_BUSH := [Vector2(240, 760), Vector2(700, 520), Vector2(1140, 420), Vector2(1560, 640), Vector2(1980, 1240), Vector2(2240, 1200), Vector2(860, 1420), Vector2(520, 1330), Vector2(2480, 1340), Vector2(1700, 1470), Vector2(2580, 640), Vector2(180, 1080)]
const AW_LAMPS := [Vector2(770, 650), Vector2(1030, 650), Vector2(640, 890), Vector2(1170, 960), Vector2(800, 1010), Vector2(1370, 880)]
const AW_IDRA := Vector2(772, 850)
const AW_HADDO := Vector2(2280, 1130)
const DM_SEFA := Vector2(906, 400)
const DM_BENCH := Vector2(800, 408)
const NN_CHEST := Vector2(420, 384)
const NN_SEAM := Vector2(910, 430)
const SALT_DOOR := Vector2(4968, 2640)      # the end of the trees, east of Brookside
const GLASS_DOOR := Vector2(7000, 3990)     # Delvers' Landing

var heat_t := 0.0
var heat_said := -1

func bazaar_in() -> bool: return float(G.s.time) >= 7.0 and float(G.s.time) < 20.0
func haddo_in() -> bool: return float(G.s.time) >= 7.0 and float(G.s.time) < 18.0

# five of the soft patches are worth trying on any one day
func dig_spots() -> Array:
	var ix: Array = range(AW_DIGS.size())
	var out: Array = []
	for i in G.DIG_N: out.append(ix.pop_at(int(hash_f(int(G.s.day) * 3 + i, 41) * 997.0) % ix.size()))
	return out

# ---------------------------------------------------------------- what's solid
func aw_oval(p: Vector2, c: Vector2, r: Vector2) -> bool: return ((p - c) / r).length() < 1.0

func waste_blocked(p: Vector2) -> bool:
	if p.x < 26.0 or p.x > AW.x - 26.0 or p.y < AW_TOP or p.y > AW.y - 70.0: return true
	if aw_oval(p, AW_OASIS, AW_OASIS_R + Vector2(12, 10)): return true
	if Rect2(AW_DOME + Vector2(-188, -100), Vector2(376, 96)).has_point(p): return true
	for h in AW_HOUSES: if Rect2(Vector2(h[1]) + Vector2(-float(h[3]) - 8.0, -float(h[4])), Vector2(float(h[3]) * 2.0 + 16.0, float(h[4]))).has_point(p): return true
	for h in AW_STALLS: if Rect2(Vector2(h[1]) + Vector2(-38, -32), Vector2(76, 32)).has_point(p): return true
	for w in AW_WALLS: if Rect2(float(w[0]) - 8.0, float(w[1]) - 2.0, float(w[2]) - float(w[0]) + 16.0, float(w[3]) - float(w[1]) + 6.0).has_point(p): return true
	if aw_oval(p, AW_WELL + Vector2(0, -14), Vector2(38, 24)) or aw_oval(p, AW_LION + Vector2(0, -14), Vector2(76, 32)) or aw_oval(p, AW_BONES + Vector2(0, -8), Vector2(40, 16)): return true
	for b in AW_BITS: if aw_oval(p, Vector2(b[1]) + Vector2(0, -6), Vector2(24 if String(b[0]) != "wa_basin" else 38, 14)): return true
	for b in AW_PALMS: if aw_oval(p, Vector2(b[0]) + Vector2(0, -6), Vector2(20 if int(b[1]) < 3 else 44, 13)): return true
	for q in AW_ROCKS: if aw_oval(p, Vector2(q) + Vector2(0, -8), Vector2(32, 17)): return true
	for k in AW_LODES: if aw_oval(p, Vector2(AW_LODES[k]) + Vector2(0, -8), Vector2(30, 17)): return true
	if bazaar_in() and p.distance_to(AW_IDRA) < 20.0 and P.pos.distance_to(AW_IDRA) >= 20.0: return true
	return haddo_in() and p.distance_to(AW_HADDO) < 20.0 and P.pos.distance_to(AW_HADDO) >= 20.0

func in_soft(p: Vector2) -> bool:
	for q in AW_SAND: if aw_oval(p, q[0], q[1]): return true
	return false

func mount_mult() -> float: return super() * (0.42 if room == "waste" and in_soft(P.pos) else 1.0)

func vx_owns(r: String) -> bool: return r in ["waste", "dome", "noon"] or super(r)

func vx_blocked(p: Vector2) -> bool:
	match room:
		"waste": return waste_blocked(p)
		"dome": return p.y < 316.0 or Rect2(DM_BENCH + Vector2(-58, -34), Vector2(116, 34)).has_point(p) or (p.distance_to(DM_SEFA) < 20.0 and P.pos.distance_to(DM_SEFA) >= 20.0)
		"noon": return p.y < 316.0 or p.distance_to(NN_CHEST + Vector2(0, -8)) < 26.0 or aw_oval(p, NN_SEAM + Vector2(0, -8), Vector2(32, 18))
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	if room == "waste": return Vector2(clampf(focus.x, 640.0, AW.x - 640.0), clampf(focus.y, 360.0, AW.y - 360.0))
	return super(focus)

func vx_node_sc(it: String) -> float: return 0.95 if room == "waste" else super(it)

# ---------------------------------------------------------------- coming and going
func door_out(r: String) -> Vector2:
	if r in ["waste", "dome", "noon"]: return GLASS_DOOR + Vector2(0, 50) if reach_by == "glass" else SALT_DOOR + Vector2(-44, 0)
	return super(r)

func vx_scene_enter(r: String) -> void:
	super(r)
	if r == "waste":
		room_via = {}
		if reach_by == "glass": P.pos = AW_STAIR + Vector2(0, 40); P.face = Vector2.DOWN
		else: P.pos = AW_IN + Vector2(56, 0); P.face = Vector2.RIGHT
		if not G.flag_get("waste_seen"): G.set_flag("waste_seen"); toast("The Amber Waste. The road just stops, and there's all this.", 3.5)
		else: toast("The Amber Waste%s" % (". The wind's got up, and it's brought the sand with it." if int(G.s.wx) == 2 else (". The sand's gone cold, and it's all stars." if G.is_dark() else "")), 2.0)
	elif r == "noon" and not G.flag_get("noon_seen"): G.set_flag("noon_seen"); Sfx.play("secret", -3.0)

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["salt road"] = SALT_DOOR + Vector2(-44, 0); pts["glass stair"] = GLASS_DOOR + Vector2(0, 50)
	return pts

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(SALT_DOOR) < 160.0:
		if price_waiting(): list.append({"id": "wd:price", "pos": SALT_DOOR + Vector2(-110, 30), "r": 76.0, "label": "Stand near the back"})
		list.append({"id": "wd:salt", "pos": SALT_DOOR + Vector2(-20, 0), "r": 70.0, "label": "The Salt Road, east to the Amber Waste" if G.waste_open() else "The Salt Road  (under a dune)"})
	if pp.distance_to(GLASS_DOOR) < 160.0: list.append({"id": "wd:glass", "pos": GLASS_DOOR + Vector2(0, 16), "r": 70.0, "label": "Up the Glass Stair to the Amber Waste" if G.flag_get("glass_stair") else "A stair of black glass, broken off"})

func vx_world_interact(id: String) -> bool:
	match id:
		"wd:salt":
			if G.waste_open(): reach_go("waste", "salt")
			else: say_lines([{"who": "", "text": "Two pillars, a milestone, and then a dune, right across the road and up into the trees. It's humming. You can feel it in your back teeth."},
				{"who": "", "text": "Sand doesn't do that by itself. Wake the Stone circle in the Lost Temple, and the ground might remember to stay down."}])
			return true
		"wd:glass":
			if G.flag_get("glass_stair"): reach_go("waste", "glass")
			else: say_lines([{"who": "", "text": "Something hot went through here once, and left the rock run smooth like the inside of a bottle. There are steps in it. About nine. Then there's a drop, with a draught coming down it that smells of dust and dates."},
				{"who": "", "text": "It'd have to be mended from the top, wherever the top is."}])
			return true
		"wd:price": price_scene(); return true
	return super(id)

# a gap in the wood east of Brookside, for the road: no trunks in it or just below it, but the wood's own floor
func salt_gap(p: Vector2) -> bool: return p.x > 4970.0 and p.x < 5250.0 and p.y > SALT_DOOR.y - 58.0 and p.y < SALT_DOOR.y + 168.0
func forest_hole(p: Vector2) -> bool: return salt_gap(p) or super(p)
func forest_floor_hole(p: Vector2) -> bool: return false if salt_gap(p) or salt_gap(p + Vector2(0, 80)) else super(p)

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if G.waste_open(): lab.call(SALT_DOOR, "Salt Road", Color("ffd890"))
	if G.flag_get("glass_stair"): lab.call(GLASS_DOOR, "Glass Stair", Color("ffd890"))

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	var f: Font = ThemeDB.fallback_font
	if vr.grow(260).has_point(SALT_DOOR):
		var o: Vector2 = SALT_DOOR
		# the road runs on through a gap in the trees, and turns to sand on the way
		for i in 68:
			var x: float = -268.0 + float(i) * 8.0
			var k: float = clampf((x + 268.0) / 300.0, 0.0, 1.0)
			var h: float = lerpf(20.0, 78.0, k) + (hash_f(i, 71) - 0.5) * 14.0
			var top: float = roundf((-h * 0.5 + sin(x * 0.021) * 7.0 - 8.0) / 2.0) * 2.0
			if hash_f(i, 79) > k * 2.2 + 0.1: continue
			var fade: float = clampf((250.0 - x) / 200.0, 0.0, 1.0)      # it goes in under the trees, and it's gone
			h = maxf(8.0, h * smoothstep(0.0, 1.0, fade))
			if fade < 0.5 and hash_f(i, 87) > fade * 1.7 + 0.15: continue
			top = roundf((-h * 0.5 + sin(x * 0.021) * 7.0 - 8.0) / 2.0) * 2.0
			draw_rect(Rect2(o + Vector2(x, top + h - 2.0), Vector2(8, 5)), Color(0.30, 0.22, 0.12, 0.45))
			draw_rect(Rect2(o + Vector2(x, top), Vector2(8, h)), Color("dcae6e").darkened(0.13 * floorf(clampf((x - 90.0 + 150.0 * (hash_f(i, 89) - 0.5)) / 60.0, 0.0, 2.0))))
			for q in 3: if hash_f(i, 73 + q) > 0.45: draw_rect(Rect2(o + Vector2(x, top + 6.0 + floorf(hash_f(i, 77 + q) * (h - 14.0) / 2.0) * 2.0), Vector2(16, 2)), Color("f2cd8c") if q < 2 else Color("bc8a50"))
		for i in 26:                 # and it gets into the grass
			var gp := Vector2(-250.0 + hash_f(i, 81) * 330.0, (hash_f(i, 83) - 0.5) * 150.0)
			draw_rect(Rect2((o + gp).round(), Vector2(4.0 + floorf(hash_f(i, 85) * 6.0) * 2.0, 4)), Color(0.90, 0.72, 0.44, 0.55))
		if not G.waste_open():
			for lay in [[Vector2(40, 34), Vector2(96, 52), Color("a87848")], [Vector2(46, 20), Vector2(94, 52), Color("dca868")], [Vector2(56, 2), Vector2(70, 34), Color("f0c888")]]: draw_colored_polygon(_ellipse(o + Vector2(lay[0]), lay[1]), lay[2])
		if not G.waste_open() or P.pos.distance_to(o) > 74.0:
			var k: float = label_fade(o, 160.0, 300.0)
			if k > 0.02: Art.otext(self, f, o + Vector2(-72, 62), "Salt Road", 13, Color(1.0, 0.90, 0.66, k))
	if vr.grow(140).has_point(GLASS_DOOR):
		var o: Vector2 = GLASS_DOOR
		var lit: bool = G.flag_get("glass_stair")
		var t: float = float(Time.get_ticks_msec()) / 1000.0
		draw_rect(Rect2(o + Vector2(-48, -56), Vector2(96, 74)), Color("1c1420")); draw_rect(Rect2(o + Vector2(-44, -52), Vector2(88, 66)), Color("3a2a34"))
		for i in 6:
			var w: float = 76.0 - float(i) * 4.0
			var c: Color = (Color("e89838") if lit else Color("5a4448")).darkened(float(i) * 0.14)
			draw_rect(Rect2(o + Vector2(-w * 0.5, 2.0 - float(i) * 9.0), Vector2(w, 9)), c); draw_rect(Rect2(o + Vector2(-w * 0.5, 2.0 - float(i) * 9.0), Vector2(w, 2)), (Color("ffe8a0") if lit else Color("8a7478")).darkened(float(i) * 0.12))
			if lit: draw_rect(Rect2(o + Vector2(-w * 0.5 + fposmod(t * 26.0 + float(i) * 23.0, w - 10.0), 2.0 - float(i) * 9.0), Vector2(8, 2)), Color(1, 1, 0.9, 0.7))
		if not lit: for i in 3: draw_colored_polygon(PackedVector2Array([o + Vector2(-30.0 + float(i) * 24.0, -18), o + Vector2(-20.0 + float(i) * 24.0, -40), o + Vector2(-8.0 + float(i) * 24.0, -16)]), Color("120c14"))
		for sx in [-52.0, 40.0]: for i in 4: draw_rect(Rect2(o + Vector2(sx, -58.0 + float(i) * 19.0), Vector2(12, 17)), Color("4a3640") if i % 2 == 0 else Color("40303a")); draw_rect(Rect2(o + Vector2(sx, -58.0 + float(i) * 19.0), Vector2(12, 3)), Color("e8a048") if lit else Color("7a626a"))
		if lit: halo(o + Vector2(0, -20), 84.0, Color(1.0, 0.66, 0.26), 0.20 + 0.03 * sin(t * 2.0))
		var k: float = label_fade(o, 160.0, 300.0)
		if k > 0.02 and P.pos.distance_to(o) > 74.0: Art.otext(self, f, o + Vector2(-34, 36), "Glass Stair", 13, Color(1.0, 0.90, 0.66, k))

# ---------------------------------------------------------------- what's there
func vx_room_target(pp: Vector2) -> Dictionary:
	var l: Array = []
	match room:
		"waste":
			wild_targets(l); l = l.filter(func(t): return String(t.id) != "r:out")
			waste_targets(l, pp)
		"dome":
			l.append({"id": "dm:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to the Saltmarket"})
			l.append({"id": "dm:sefa", "pos": DM_SEFA + Vector2(0, 8), "r": 58.0, "label": "Talk to Sefa, the glassblower"})
			l.append({"id": "dm:bench", "pos": DM_BENCH + Vector2(-10, 8), "r": 62.0, "label": "The glass bench"})
			l.append({"id": "dm:shelf", "pos": Vector2(400, 340), "r": 64.0, "label": "A shelf of glass"})
			l.append({"id": "dm:rug", "pos": Vector2(470, 500), "r": 60.0, "label": "Sit down in the cool"})
		"noon":
			l.append({"id": "nn:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out into the sun"})
			l.append({"id": "nn:chest", "pos": NN_CHEST, "r": 60.0, "label": "A stone chest" if not G.flag_get("noon_chest") else "The stone chest (empty)"})
			l.append({"id": "nn:wall", "pos": Vector2(640, 330), "r": 70.0, "label": "The picture on the wall"})
			l.append({"id": "seam:aw5:sunglass", "pos": NN_SEAM, "r": 66.0, "label": seam_label("aw5", "sunglass")})
		_: return super(pp)
	return pick_target(l, pp)

func seam_label(id: String, it: String) -> String:
	if it != "sunglass": return super(id, it)
	return "Lift out the sunglass" if G.lode_ready(id) else "Sunglass  (worked out for a day or two)"

func waste_targets(l: Array, pp: Vector2) -> void:
	l.append({"id": "aw:out", "pos": AW_IN, "r": 76.0, "label": "The Salt Road, back to Brookside"})
	l.append({"id": "aw:stair", "pos": AW_STAIR + Vector2(0, 14), "r": 70.0, "label": "Down the Glass Stair to Delvers' Landing" if G.flag_get("glass_stair") else "The Glass Stair  (broken: %d sunglass, %d stone)" % [G.STAIR_GLASS, G.STAIR_STONE]})
	l.append({"id": "aw:dome", "pos": AW_DOME + Vector2(0, 14), "r": 66.0, "label": "The Great Dome"})
	l.append({"id": "aw:well", "pos": AW_WELL + Vector2(0, 8), "r": 60.0, "label": "Drink from the well" if int(G.s.get("well_day", -1)) != int(G.s.day) else "The well  (you've had your fill)"})
	l.append({"id": "aw:lion", "pos": AW_LION + Vector2(0, 14), "r": 82.0, "label": "The stone lion"})
	l.append({"id": "aw:bones", "pos": AW_BONES + Vector2(0, 6), "r": 60.0, "label": "Some very big bones"})
	if G.flag_get("sun_floor"): l.append({"id": "aw:noon", "pos": AW_NOON + Vector2(0, 40), "r": 66.0, "label": "The door in the cliff"})
	else: l.append({"id": "aw:noon", "pos": AW_NOON + Vector2(0, 40), "r": 66.0, "label": "A door with no handle"})
	if pp.distance_to(AW_SUN) < 160.0:
		var n: int = int(G.s.get("tiles", 0))
		l.append({"id": "aw:sun", "pos": AW_SUN + (pp - AW_SUN).limit_length(100.0), "r": 40.0, "label": "The sun floor" if G.flag_get("sun_floor") else ("Lay %d tile%s in the floor" % [n, "" if n == 1 else "s"] if n > 0 else "An old floor, with its tiles gone  (%d of %d)" % [int(G.s.get("tiles_laid", 0)), G.SUN_TILES])})
	for i in dig_spots(): if not G.dig_done(i): l.append({"id": "aw:dig:%d" % i, "pos": AW_DIGS[i], "r": 50.0, "label": "Brush away the sand"})
	for k in AW_LODES: l.append({"id": "seam:%s:sunglass" % k, "pos": AW_LODES[k], "r": 64.0, "label": seam_label(k, "sunglass")})
	if bazaar_in(): l.append({"id": "aw:idra", "pos": AW_IDRA, "r": 62.0, "label": "Trade with Idra, at the Saltmarket"})
	if haddo_in(): l.append({"id": "aw:haddo", "pos": AW_HADDO, "r": 62.0, "label": "Talk to Haddo, at the dig"})
	var w: Vector2 = reach_water(pp)
	if w != Vector2.ZERO: l.append({"id": "aw:fish", "pos": w, "r": 50.0, "label": "Fish the oasis"})

func reach_water(p: Vector2) -> Vector2:
	if room != "waste": return super(p)
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if aw_oval(q, AW_OASIS, AW_OASIS_R): return q
	return Vector2.ZERO

func cast_water(p: Vector2) -> bool:
	if room == "waste": return aw_oval(p, AW_OASIS, AW_OASIS_R * 0.90)
	return super(p)

func vx_interact(id: String) -> bool:
	if id.begins_with("seam:") and id.ends_with(":sunglass"):
		var q: PackedStringArray = id.split(":")
		if not G.lode_ready(q[1]): toast("You've had what's worth having. Give it a day or two.", 2.0); return true
		if not G.spend(4.0): toast("Too tired to swing a pick.", 1.6); return true
		start_act("break", tool_wp("pick"), func():
			G.lode_take(q[1], "sunglass"); got("+1 Sunglass", Color(1.0, 0.86, 0.50)); Sfx.play("rock_break")
			fx_burst(P.pos + P.face * 30.0 + Vector2(0, -12), Color("ffc860"), 12, 90.0, 60.0)
			if not G.flag_get("seen_sunglass"):
				G.set_flag("seen_sunglass")
				say_lines([{"who": "", "text": "Sunglass. Sand that got so hot it forgot what it was. It's warm, and it stays warm. There's a woman in the big dome who can make it remember something else."}]))
		return true
	match room:
		"waste": return waste_interact(id)
		"dome": return dome_interact(id)
		"noon": return noon_interact(id)
	return super(id)

func waste_interact(id: String) -> bool:
	if id.begins_with("aw:dig:"):
		var i: int = int(id.substr(7))
		var r: Dictionary = G.dig_brush(i)
		if String(r.k) == "": toast(String(r.text), 1.8); return true
		P.face = (Vector2(AW_DIGS[i]) - P.pos).normalized() if P.pos.distance_to(AW_DIGS[i]) > 6.0 else Vector2.DOWN
		fx_burst(AW_DIGS[i], Color("f0cc90"), 16, 90.0, 60.0); Sfx.play("secret" if String(r.k) == "tile" else "hoe", -5.0)
		toast(String(r.text), 3.0); G.save(); return true
	match id:
		"aw:out": reach_to("", SALT_DOOR + Vector2(-44, 0), Vector2.LEFT, "left", "salt"); return true
		"aw:stair":
			if G.flag_get("glass_stair"): reach_to("", GLASS_DOOR + Vector2(0, 50), Vector2.DOWN, "down", "glass"); return true
			var m: String = G.stair_mend()
			if G.flag_get("glass_stair"): Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": m}]); return true
		"aw:dome": enter_room("dome"); return true
		"aw:well":
			if int(G.s.get("well_day", -1)) == int(G.s.day): toast("You slosh when you walk as it is.", 1.8); return true
			G.s["well_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 20.0); Sfx.play("water"); G.save()
			toast("So cold it hurts your teeth. The sun can do what it likes. (+20 energy, and the heat won't tire you today)", 3.5); return true
		"aw:lion":
			say_lines([{"who": "", "text": "He's lain down so long the sand's come up to his elbows. There's a dip worn between his paws, the size of somebody sitting."},
				{"who": "", "text": "He's looking straight across at the cliff, over the top of everything. Whatever's behind that door, he's still minding it." if not G.flag_get("noon_seen") else "He's still looking at the cliff. But he looks more like someone who's been told he can stop."}]); return true
		"aw:bones": say_lines([{"who": "", "text": "Ribs you could stable a horse in. Somebody's hung a hammock between two of them."}, {"who": "", "text": "It's a good hammock. You don't stay long. It feels like being swallowed very slowly by someone who's sorry about it."}]); return true
		"aw:noon":
			if G.flag_get("sun_floor"): enter_room("noon"); return true
			say_lines([{"who": "", "text": "A door, cut flat into the cliff, and no handle, hinge or keyhole on it. There's a round hole at the top, about as big as a plate."},
				{"who": "", "text": "It lines up with that old floor in front of it. If the floor were as bright as it must have been, noon would go straight in."}]); return true
		"aw:sun": sun_floor(); return true
		"aw:idra": salt_market(); return true
		"aw:haddo": haddo_talk(); return true
		"aw:fish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "waste"; return true
	return false

func sun_floor() -> void:
	if G.flag_get("sun_floor"): toast("It's got a face. It looks pleased to see you, or to see anybody.", 2.5); return
	if int(G.s.get("tiles", 0)) <= 0:
		say_lines([{"who": "", "text": "A round floor, twelve rays and a middle, and every bit of colour gone out of it. You can see the shapes the tiles left."},
			{"who": "", "text": "They'll not have gone far. There's a street buried over to the south, where somebody's put pegs in."}]); return
	var n: int = G.tiles_lay()
	Sfx.play("plant"); fx_burst(P.pos, Color("ffd070"), 14, 80.0, 60.0)
	if not G.flag_get("sun_floor"): toast("You bed %d tile%s in. %d of %d. It's starting to look at you." % [n, "" if n == 1 else "s", int(G.s.tiles_laid), G.SUN_TILES], 3.5); G.save(); return
	Sfx.play("secret", -2.0); shake(4.0)
	for i in 5: fx_burst(AW_SUN + Vector2.from_angle(float(i) * TAU / 5.0) * 80.0, Color("ffe8a0"), 12, 120.0, 80.0)
	say_lines([{"who": "", "text": "The last tile goes in with a click you feel in your knees. The whole floor lights up, ray by ray, the way a cat stretches."},
		{"who": "", "text": "A bar of sunshine as thick as a tree goes over your head and in at the hole over the door. Behind the cliff something heavy says \"oh\", and moves out of the way."}])
	G.save()

func salt_market() -> void:
	var its: Array = []
	for i in G.salt_swaps():
		var w: Array = G.SALT_SWAPS[i]
		var tx: String = G.salt_text(i)
		its.append({"label": "%s   (%s)" % [tx, "done for today" if G.salt_done(i) else "you have %d" % G.crops_of(String(w[0]))], "id": "s%d" % i})
	its.append({"label": "Ask Idra how things are", "id": "chat"}); its.append({"label": "Leave", "id": "no"})
	open_menu("The Saltmarket. No money changes hands", its, func(c):
		if String(c) == "chat":
			var l: Array = ["Salt goes west, flour comes east, and gossip goes both ways for nothing. I'm in the wrong business.", "Don't walk about at noon. Mad dogs do that. We had a mad dog. Lovely dog. He sat in the shade like everybody else.",
				"You want Sefa, she's in the big one with the green hat on. Knock, but don't expect her to look round. If she looks round, the glass falls off.", "See the soft bits, out past the pool? You'll not sink. You'll just wish you'd gone round.",
				"I'll take your sunglass if you're overloaded. I sell it to a man who says he can hear the sea in it. He's thinking of shells. I've not told him."]
			if G.flag_get("price_done"): l.append("Two loads of flour this week, and a note in with it that only said 'EAT'. Sefa's had it framed.")
			if G.flag_get("noon_seen"): l.append("You got the sun floor going! My grandmother used to say it'd smile at you. I thought she'd had too much sun.")
			say_lines([{"who": "Idra", "text": String(l[int(G.s.day) % l.size()])}]); return false
		if not String(c).begins_with("s"): return false
		var i: int = int(String(c).substr(1))
		var w: Array = G.SALT_SWAPS[i]
		if String(w[2]) == "seeds" and not bag_ok("seeds", String(w[3]), int(w[4])): return false
		var did: bool = not G.salt_done(i) and G.crops_of(String(w[0])) >= int(w[1])
		toast(G.salt_do(i), 3.0)
		if did: Sfx.play("coin", -4.0); G.save()
		call_deferred("salt_market")
		return false)

func haddo_talk() -> void:
	var left := 0
	for i in dig_spots(): if not G.dig_done(i): left += 1
	var l: Array = [{"who": "Haddo", "text": ["It's a street! That's a doorstep. Somebody swept that doorstep. I've swept it as well, and I felt very close to them.", "Brush, don't dig. If it's been down there a thousand years it can wait while you get your hands under it.", "The wind buries it every night and I peg it out every morning. We've come to respect each other.",
		"Everybody wants to find a crown. I found a spoon. You can do something with a spoon."][int(G.s.day) % 4]}]
	if not G.flag_get("sun_floor"): l.append({"who": "Haddo", "text": "The orange tiles go up at the round floor, north of here. That's %d you've turned up, out of %d. %s" % [G.tiles_out(), G.SUN_TILES, "I've pegged %d soft patch%s for you today." % [left, "" if left == 1 else "es"] if left > 0 else "Nothing more today. The wind'll have shifted it by morning."]})
	else: l.append({"who": "Haddo", "text": "I went and stood on it, at noon, with my shoes off. I'm not going to write that part up."})
	say_lines(l)

func dome_interact(id: String) -> bool:
	match id:
		"dm:out": leave_room(); return true
		"dm:sefa": sefa_talk(); return true
		"dm:bench": blow_menu(); return true
		"dm:shelf":
			var n := 0
			for k in G.BLOWN: if G.flag_get("blown_" + k): n += 1
			say_lines([{"who": "", "text": "Bottles, beads, lamps, a glass onion. At the end there's a row of things that went wrong, each with a label in very small writing: TOO COLD. TOO PROUD. SNEEZED."},
				{"who": "", "text": "Next to them she's cleared a space with your name on it. %d of %d so far." % [n, G.BLOWN.size()] if n > 0 else "There's one gap on the good shelf. It's been dusted."}]); return true
		"dm:rug":
			if int(G.s.get("dome_day", -1)) == int(G.s.day): toast("If you sit down again you'll be here till Thursday.", 2.0); return true
			G.s["dome_day"] = int(G.s.day); G.s.time += 0.5; G.s.en = minf(float(G.max_en()), float(G.s.en) + 25.0); Sfx.play("heal"); G.save()
			toast("Mint tea in a glass you can see your fingers through. Half an hour goes by and doesn't mention it. (+25 energy)", 3.5); return true
	return false

func sefa_talk() -> void:
	var sg: String = String(St.stage("price").get("flag", ""))
	var step := func(fl: String, ls: Array):
		G.set_flag(fl)
		say_lines(ls.map(func(x): return {"who": String(x[0]), "text": String(x[1])}), func():
			for t in St.refresh(): toast(String(t), 5.0)
			G.save())
	if sg == "sefa_told":
		step.call("sefa_told", [["Sefa", "Mind the pipe, it's hot. Marta sent you. Don't look like that, you've got flour on your sleeve, and nobody round here has flour."], ["Sefa", "She said half price. I said give it him. We shouted so loud the poor man left without any."], ["", "She turns the glass, and turns it, and doesn't look at you."],
			["Sefa", "I'll not talk about it to somebody who's just walked in. There's a bench. Make something. Then we'll see what sort of person she's sending."]]); return
	if sg == "sefa_pan":
		step.call("sefa_pan", [["Sefa", "Hm. Wall's even. You didn't rush the neck. You've had to stand next to something hot and be patient, then."], ["Sefa", "Here. It's off the shop scales. I took it so she'd have to come and get it. Eleven years I've been listening for that door."], ["", "A brass pan, with three little chains, polished until the marks have gone."],
			["Sefa", "I'm not saying I was wrong. You can tell her I'm not saying she was, either."]]); return
	if sg == "blown_any" and not G.flag_get("blown_any"): say_lines([{"who": "Sefa", "text": "Two bits of sunglass, five breaths. Go when it glows. Not before it glows, everyone goes before it glows."}]); return
	var l: Array = ["Breathe out. That's all it is. Everything I've got in this room is somebody breathing out.", "I came for a week. The light was good. The light's still good.", "Sunglass wants to be warm. You only have to give it a shape to be warm in.",
		"The dome's older than the sand. They built it round, so the wind would have nothing to hold on to. I think about that."]
	if G.flag_get("price_done"): l = ["Marta writes every week. It's a list of what I should be eating. I've pinned them up.", "I sent her a jar with a bee in the glass. She says it's impractical. She says it's on the counter.", "Do you know what that man did, the one with the flour? He came back in spring and paid full price. She only told me last week. Eleven years!"] + l
	say_lines([{"who": "Sefa", "text": String(l[int(G.s.day) % l.size()])}])

# ---- the glass bench: five breaths
func blow_menu() -> void:
	var have: int = G.crops_of("sunglass")
	var nx: String = G.blow_next()
	var its: Array = []
	if nx != "": its.append({"label": "Blow %s  (%d sunglass, have %d)" % [{"gl_sun": "a sunglass lamp", "gl_sea": "an oasis lamp", "gl_chime": "a set of chimes"}[nx], G.BLOW_GLASS, have], "id": nx})
	else: its.append({"label": "Blow a clear pane  (%d sunglass, have %d)" % [G.BLOW_GLASS, have], "id": "pane"})
	its.append({"label": "Leave it", "id": "no"})
	open_menu("Sefa's bench", its, func(c):
		if c == "no": return false
		if G.crops_of("sunglass") < G.BLOW_GLASS: toast("It takes %d sunglass. Look for a glow in the red rock, out at the edges." % G.BLOW_GLASS, 3.0); return false
		if not G.spend(4.0): toast("You've not the breath for it. Come back when you're rested.", 2.0); return false
		call_deferred("blow_start", "" if c == "pane" else String(c))
		return false)

func blow_start(job: String) -> void:
	fs = {"fair": true, "ev": "glass", "job": job, "phase": "reel", "t": 0.0, "need": 5, "got": 0, "round": 0, "cur": 0.0, "zone": rng.randf_range(0.25, 0.75), "zw": 0.30, "fish": "", "sea": false}
	mode = "fish"; P.face = Vector2.UP; Sfx.play("fire", -6.0)

func fair_press() -> void:
	if String(fs.get("ev", "")) != "glass": super(); return
	var hit: bool = absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5
	if hit: fs.got = int(fs.got) + 1; Sfx.play("water", -8.0, 0.2); fx_burst(DM_BENCH + Vector2(0, -50), Color("ffc860"), 6, 60.0, 50.0)
	else: Sfx.play("cancel")
	fs.round = int(fs.round) + 1
	if int(fs.round) >= 5:
		var n: int = int(fs.got)
		var job: String = String(fs.job)
		fs = {}; mode = "play"
		var m: String = G.blow_finish(job, n)
		if n >= 3: Sfx.play("levelup")
		for t in St.refresh(): m += "  " + String(t)
		toast(m, 5.0); G.save(); return
	fs.zw = maxf(0.13, 0.30 - 0.04 * float(fs.round)); fs.zone = rng.randf_range(0.2, 0.8); fs.t = 0.0

func draw_fishing(o: Vector2, f: Font) -> void:
	if String(fs.get("ev", "")) == "glass":
		draw_timing(o, f, "BLOWING GLASS   breath %d / 5" % [int(fs.round) + 1], "press Interact when it glows", Color("ffb048"), int(fs.got), 5); return
	super(o, f)

func noon_interact(id: String) -> bool:
	match id:
		"nn:out": leave_room(); return true
		"nn:wall":
			say_lines([{"who": "", "text": "It goes all the way round. People carrying lamps, hundreds of them, walking in from the sand towards a little valley with a wall of hills round it. There's a woman at the front, holding hers up."},
				{"who": "", "text": "Behind them it's all green. Fields and orchards, right up to a dome. It wasn't always like this. They didn't leave because it was sand. It's sand because they left, and took the light somewhere it was needed more."},
				{"who": "", "text": "The last person in the line has turned round to look back. Whoever painted it has given her your hat. It's probably just a hat."}]); return true
		"nn:chest":
			if G.flag_get("noon_chest"): toast("Just the smell of warm stone.", 1.8); return true
			G.set_flag("noon_chest"); G.inv_add("crops", "sunglass", 3); G.inv_add("crops", "geode", 2); G.s.bonus_en = int(G.s.get("bonus_en", 0)) + 5; Sfx.play("levelup"); G.save()
			say_lines([{"who": "", "text": "Three pieces of sunglass, wrapped in linen, two geodes, and a dish of dates that have turned to leather. You eat one anyway."},
				{"who": "", "text": "It's like swallowing an afternoon. It goes all the way down and stays there. (+5 energy, for good. +3 sunglass, +2 geodes.)"}]); return true
	return false

# ---------------------------------------------------------------- the end of the road, of an evening
func price_waiting() -> bool: return St.status("price") == "active" and String(St.stage("price").get("key", "")) == "price_eve" and float(G.s.time) >= 17.0 and float(G.s.time) < 22.0

func price_scene() -> void:
	say_lines([{"who": "", "text": "Marta's got her good hat on. %s, and she's stopped with her toes exactly where the grass stops." % ("She's got the big basket on her arm" if G.pk("basket") in ["flour", "saucer"] else "She's holding four dates in a clean cloth")},
		{"who": "", "text": "It's a long time before anybody comes. Then somebody does, walking down the middle of the road with her sleeves rolled up."},
		{"who": "Sefa", "text": "You've got old."}, {"who": "Marta", "text": "You've got thin. I've brought dates."}, {"who": "Sefa", "text": "I LIVE where dates come from, Marta."}, ] + {"flour": [{"who": "Marta", "text": "There's a bag of flour under them."}, {"who": "", "text": "Sefa puts her hand in the basket. She leaves it there for quite a long time."}],
			"saucer": [{"who": "Marta", "text": "There's a saucer under them."}, {"who": "Sefa", "text": "What do I want with a... You weighed things on THIS?"}, {"who": "Marta", "text": "Eleven years. It comes out a bit heavy. Nobody's ever complained."}]}.get(G.pk("basket"), [{"who": "Marta", "text": "...Well, I didn't know what else to bring."}]) + [
		{"who": "", "text": "Sefa takes two. She looks at them, and gives one back."}, {"who": "Sefa", "text": "Half price."}, {"who": "Marta", "text": "No. No, have it. That's what you said, isn't it? Give it him."},
		{"who": "", "text": "You were asked to stand near the back. You go a bit further back than that."}], func():
			var t: String = St.bump("price_eve")
			if t != "": toast(t, 6.0)
			G.save())

func vx_npc_away(id: String) -> bool: return (id == "marta" and price_waiting()) or super(id)

func lx_rounds() -> Array:
	var r: Array = super()
	for y in [-46.0, 62.0]: r.append([SALT_DOOR + Vector2(-24, y - 6.0), 14.0])
	return r

func lx_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	if not vis.grow(200).has_point(SALT_DOOR): return
	for y in [-46.0, 62.0]: ds.append({"y": SALT_DOOR.y + y, "k": "ftree", "nm": "wa_pil", "p": SALT_DOOR + Vector2(-24, y), "sc": 1.2, "mod": Color.WHITE})
	ds.append({"y": SALT_DOOR.y - 44.0, "k": "ftree", "nm": "a13_post", "p": SALT_DOOR + Vector2(-96, -44), "sc": 0.9, "mod": Color.WHITE})
	if price_waiting(): ds.append({"y": SALT_DOOR.y + 20.0, "k": "lx", "w": "price"})

func lx_draw_ds(d: Dictionary, f: Font) -> void:
	if String(d.get("w", "")) != "price": super(d, f); return
	var tms := float(Time.get_ticks_msec())
	for w in [[G.npc_sheet("marta"), Vector2(-74, 20), Vector2.RIGHT]]:
		var at: Vector2 = SALT_DOOR + Vector2(w[1])
		draw_circle(at + Vector2(0, 2), 12, Color(0, 0, 0, 0.2)); Art.person(self, w[0], at, w[2], false, tms)

# ---------------------------------------------------------------- the heat
func ws_shade(p: Vector2) -> bool:
	if p.y < 400.0 or aw_oval(p, AW_OASIS, AW_OASIS_R + Vector2(110, 80)) or Rect2(AW_DOME + Vector2(-210, -40), Vector2(420, 110)).has_point(p): return true
	for h in AW_HOUSES: if p.distance_to(h[1]) < 110.0: return true
	for h in AW_STALLS: if p.distance_to(h[1]) < 80.0: return true
	for b in AW_PALMS: if p.distance_to(b[0]) < 80.0: return true
	return false

func heat_on() -> bool:
	return room == "waste" and float(G.s.time) >= 10.0 and float(G.s.time) < 16.0 and int(G.s.wx) in [0, 1] and int(G.s.get("well_day", -1)) != int(G.s.day)

func vx_tick(dt: float) -> void:
	super(dt)
	if mode != "play" or not heat_on() or ws_shade(P.pos): return
	heat_t += dt
	if heat_t < 6.0: return
	heat_t = 0.0
	if float(G.s.en) > 15.0: G.s.en = float(G.s.en) - 1.0
	if heat_said != int(G.s.day): heat_said = int(G.s.day); toast("It's hot enough to notice. Keep to the shade, or have a drink at the well.", 3.0)

# ---------------------------------------------------------------- drawing
func vx_draw_zone(f: Font) -> void:
	if room == "waste": draw_waste(f); return
	super(f)

func draw_waste(f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vr := Rect2(o, Vector2(1280, 720)).grow(160.0)
	var se: int = G.season()
	draw_texture_rect(Art.tex("waste_ground.png"), Rect2(Vector2.ZERO, AW), false, [Color.WHITE, Color(1.0, 0.98, 0.94), Color(1.0, 0.94, 0.88), Color(0.94, 0.95, 1.0)][se])
	# glints on the pool
	if vr.grow(200).has_point(AW_OASIS):
		for i in 5:
			var ph: float = fposmod(t * 0.3 + float(i) * 0.23, 1.0)
			draw_arc(AW_OASIS + Vector2(-190.0 + hash_f(i, 3) * 380.0, -50.0 + hash_f(i, 5) * 100.0), 4.0 + ph * 18.0, 0, TAU, 18, Color(0.90, 1.0, 0.96, 0.34 * (1.0 - ph)), 1.5)
	# the soft sand goes round, slowly
	for q in AW_SAND:
		if not vr.grow(100).has_point(q[0]): continue
		draw_colored_polygon(_ellipse(q[0], q[1]), Color(0.60, 0.38, 0.24, 0.26))
		for i in 4:
			var u: float = fposmod(float(i) / 4.0 - t * 0.06, 1.0)
			var el: PackedVector2Array = _ellipse(q[0], Vector2(q[1]) * u); el.append(el[0])
			draw_polyline(el, Color(0.46, 0.28, 0.20, 0.42 * sin(u * PI)), 3.0); draw_polyline(_shift(el, Vector2(0, 3)), Color(1.0, 0.90, 0.68, 0.40 * sin(u * PI)), 2.0)
	# the sun floor, ray by ray
	if vr.grow(160).has_point(AW_SUN):
		var laid: int = int(G.s.get("tiles_laid", 0))
		if G.flag_get("sun_floor"):
			Art.piece(self, "wa_sun", AW_SUN + Vector2(0, 95), 1.0)
			if not G.is_dark():
				for i in 3: draw_colored_polygon(PackedVector2Array([AW_SUN + Vector2(-60.0 + float(i) * 16.0, 0), AW_SUN + Vector2(60.0 - float(i) * 16.0, 0), AW_NOON + Vector2(14, -80), AW_NOON + Vector2(-14, -80)]), Color(1.0, 0.92, 0.60, 0.05 + 0.012 * sin(t * 1.4 + float(i))))
		elif laid > 0:
			var a: Dictionary = Art.atlas["wa_sun"]
			for i in laid:
				var pts := PackedVector2Array([AW_SUN]); var uv := PackedVector2Array([Vector2(0.5, 0.5)])
				for k in 5:
					var d: Vector2 = Vector2.from_angle((float(i * 5 % 12) + float(k) * 0.25) * TAU / 12.0)
					pts.append(AW_SUN + d * Vector2(125, 90)); uv.append(Vector2(0.5, 0.5) + d * 0.473)
				for k in uv.size(): uv[k] = (Vector2(a.r[0], a.r[1]) + uv[k] * Vector2(a.r[2], a.r[3])) / Vector2(Art.tex(a.f).get_size())
				draw_colored_polygon(pts, Color.WHITE, uv, Art.tex(a.f))
	draw_noon_door(t)
	for i in dig_spots():
		if G.dig_done(i) or not vr.has_point(AW_DIGS[i]): continue
		var d: Vector2 = AW_DIGS[i]
		draw_colored_polygon(_ellipse(d, Vector2(26, 13)), Color(0.50, 0.32, 0.22, 0.34)); draw_colored_polygon(_ellipse(d + Vector2(0, -2), Vector2(20, 9)), Color("f2cf96"))
		for sx in [-24.0, 24.0]: draw_rect(Rect2(d + Vector2(sx - 1.0, -14), Vector2(3, 14)), Color("7a5236")); draw_rect(Rect2(d + Vector2(sx - 1.0, -14), Vector2(8, 5)), Color("d8503c"))
		var gk: float = 0.5 + 0.5 * sin(t * 2.4 + float(i)); draw_rect(Rect2(d + Vector2(-3, -5), Vector2(5, 3)), Color(1.0, 0.72, 0.34, gk))
	draw_wild_room()
	draw_glass_stair(t)
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.has_point(at + Vector2(0, -200)): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	var sh := func(at: Vector2, r: Vector2): if vr.grow(120).has_point(at): draw_colored_polygon(_ellipse(at + Vector2(10, 0), r), Color(0.34, 0.16, 0.20, 0.24))
	sh.call(AW_DOME + Vector2(14, -10), Vector2(206, 26)); add.call("wa_great", AW_DOME, 1.0)
	for h in AW_HOUSES: sh.call(Vector2(h[1]) + Vector2(6, -8), Vector2(float(h[3]) + 14.0, 16)); add.call(h[0], h[1], h[2])
	for h in AW_STALLS: sh.call(h[1], Vector2(40, 10)); add.call(h[0], h[1], 1.15)
	for h in AW_BITS: sh.call(Vector2(h[1]) + Vector2(-4, -2), Vector2(18, 6)); add.call(h[0], h[1], h[2])
	for h in AW_PALMS: sh.call(Vector2(h[0]) + Vector2(2, -4), Vector2(34 if int(h[1]) < 3 else 60, 13)); add.call("wa_palm%d" % int(h[1]), h[0], 1.25)
	for i in 30:                                     # the last dune, along the near side: rock and dry scrub in drifts
		var q := Vector2(20.0 + float(i) * 96.0 + 60.0 * jit(i, 91), AW.y - 34.0 + 22.0 * jit(i, 93))
		if jit(i / 3, 95) > 0.25: add.call("wa_rock", q, 0.7 + 0.9 * jit(i, 97) * jit(i, 97))
		if jit(i, 99) > 0.5: add.call("wa_rock", q + Vector2(44, 10), 0.6)
	for i in AW_ROCKS.size(): sh.call(Vector2(AW_ROCKS[i]) + Vector2(0, -4), Vector2(34, 10)); add.call("wa_rock", AW_ROCKS[i], 1.0 + 0.3 * hash_f(i, 3))
	for i in AW_BUSH.size(): add.call(["wa_dead", "wa_dry", "wa_dry2", "wa_dead"][i % 4], AW_BUSH[i], 1.0)
	add.call("wa_well", AW_WELL, 1.3); sh.call(AW_WELL, Vector2(36, 10))
	sh.call(AW_LION, Vector2(80, 16)); add.call("wa_lion", AW_LION, 1.9); add.call("wa_ribs", AW_BONES, 2.4); add.call("wa_skull", AW_BONES + Vector2(74, 14), 1.6)
	for k in AW_LODES: if vr.has_point(AW_LODES[k]): ds.append({"y": AW_LODES[k].y, "k": "f", "f": draw_seam.bind(AW_LODES[k], k, "wa_vein", Color(1.0, 0.80, 0.40))})
	for q in AW_LAMPS: add.call("wa_lampsun", q, 0.85)
	for i in scene_cast.size(): ds.append({"y": Vector2(scene_cast[i][1]).y, "k": "f", "f": vx_draw_ds.bind({"w": "cast", "i": i}, f, tms)})
	var who := func(sheet: String, at: Vector2, face: Vector2): if vr.has_point(at): ds.append({"y": at.y, "k": "f", "f": func():
		draw_circle(at + Vector2(0, 2), 12, Color(0, 0, 0, 0.2)); Art.person(self, sheet, at, (P.pos - at).normalized() if P.pos.distance_to(at) < 120.0 else face, false, tms)})
	if bazaar_in(): who.call("npc_idra", AW_IDRA, Vector2.DOWN)
	if haddo_in(): who.call("npc_haddo", AW_HADDO, Vector2.UP)
	# two ostriches, on business of their own
	for i in 2:
		var a: float = t * (0.10 + 0.03 * float(i)) + float(i) * 2.4
		var at: Vector2 = [Vector2(1560, 1400), Vector2(1960, 700)][i] + Vector2(sin(a) * 210.0, sin(a * 1.7) * 44.0)
		var v := Vector2(cos(a), 0.0)
		var go: bool = absf(cos(a)) > 0.35
		if vr.has_point(at): ds.append({"y": at.y, "k": "f", "f": func(): draw_circle(at + Vector2(0, 2), 14, Color(0, 0, 0, 0.18)); Art.animal(self, ["fr_ost_brown", "fr_ost_black"][i], at + Vector2(0, 6), v.normalized() if absf(v.x) > 0.02 else Vector2.RIGHT, go, tms, 2.0)})
	draw_zone_sorted(ds, f, tms)
	var sky: Color = sky_tint()
	if int(G.s.wx) in [1, 3]: sky.a *= 0.5
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	if night_k() > 0.0: draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.10, 0.12, 0.44, 0.20 * night_k()))      # a clear, cold sort of dark
	if G.is_dark():
		for q in AW_LAMPS: if vr.has_point(q): halo(Vector2(q) + Vector2(0, -50), 86.0 + 3.0 * sin(t * 4.0 + q.x), Color(1.0, 0.76, 0.40), 0.42)
		if vr.grow(80).has_point(AW_DOME): halo(AW_DOME + Vector2(0, -24), 120.0, Color(1.0, 0.80, 0.46), 0.30)
		for k in AW_LODES: if vr.has_point(AW_LODES[k]) and G.lode_ready(k): halo(Vector2(AW_LODES[k]) + Vector2(0, -26), 60.0, Color(1.0, 0.72, 0.30), 0.30)
		for h in AW_HOUSES: if vr.has_point(h[1]): halo(Vector2(h[1]) + Vector2(0, -20), 54.0, Color(1.0, 0.78, 0.44), 0.16)
	if int(G.s.wx) == 2:                                            # a sandstorm: you can still see where you're going
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.80, 0.54, 0.30, 0.26))
		for i in 110:
			var sp: Vector2 = o + Vector2(fposmod(hash_f(i, 2) * 1400.0 + t * (520.0 + hash_f(i, 4) * 300.0), 1420.0) - 70.0, fposmod(hash_f(i, 9) * 760.0 + t * 40.0 + sin(t + float(i)) * 10.0, 760.0) - 20.0)
			draw_line(sp, sp + Vector2(26.0 + hash_f(i, 6) * 26.0, 2), Color(1.0, 0.86, 0.60, 0.22 + hash_f(i, 8) * 0.22), 2.0)
	else:
		for i in 20:
			var sp: Vector2 = o + Vector2(fposmod(hash_f(i, 31) * 1300.0 + t * (30.0 + 20.0 * hash_f(i, 35)), 1300.0), fposmod(hash_f(i, 33) * 740.0 + sin(t * 0.7 + float(i)) * 16.0, 720.0))
			draw_line(sp, sp + Vector2(7, 0), Color(1.0, 0.95, 0.80, 0.24 + 0.14 * sin(t + float(i))), 1.5)
	if heat_on() and not ws_shade(P.pos):
		for i in 4: draw_rect(Rect2(o, Vector2(1280, 720)).grow(-float(i) * 14.0), Color(1.0, 0.70, 0.24, 0.10 - 0.02 * float(i)), false, 14.0)

func _shift(p: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var q := PackedVector2Array()
	for v in p: q.append(v + d)
	return q

func draw_noon_door(t: float) -> void:
	var o: Vector2 = AW_NOON
	var open: bool = G.flag_get("sun_floor")
	draw_rect(Rect2(o + Vector2(-48, -112), Vector2(96, 114)), Color("3a1c24"))
	for sx in [-44.0, 28.0]: for i in 6: draw_rect(Rect2(o + Vector2(sx, -92.0 + float(i) * 15.5), Vector2(16, 14)), Color("ecc890") if i % 2 == 0 else Color("dcb47c")); draw_rect(Rect2(o + Vector2(sx, -92.0 + float(i) * 15.5), Vector2(16, 3)), Color("fff0cc"))
	draw_rect(Rect2(o + Vector2(-52, -110), Vector2(104, 18)), Color("ecc890")); draw_rect(Rect2(o + Vector2(-52, -110), Vector2(104, 4)), Color("fff0cc")); draw_rect(Rect2(o + Vector2(-52, -95), Vector2(104, 3)), Color("a87850"))
	if open:
		draw_rect(Rect2(o + Vector2(-28, -92), Vector2(56, 94)), Color("5a2c1c")); draw_rect(Rect2(o + Vector2(-20, -84), Vector2(40, 86)), Color("c87028")); draw_rect(Rect2(o + Vector2(-12, -74), Vector2(24, 76)), Color("ffc860"))
		draw_rect(Rect2(o + Vector2(-20, 2), Vector2(40, 10)), Color(1.0, 0.86, 0.50, 0.5 + 0.1 * sin(t * 2.0)))
	else: draw_rect(Rect2(o + Vector2(-28, -92), Vector2(56, 94)), Color("b88858")); draw_rect(Rect2(o + Vector2(-28, -92), Vector2(56, 3)), Color("7a5038")); draw_rect(Rect2(o + Vector2(-1, -56), Vector2(2, 56)), Color("7a5038"))
	draw_circle(o + Vector2(0, -80), 11.0, Color("7a5038")); draw_circle(o + Vector2(0, -80), 8.0, Color("ffe08a") if open else Color("2a1418"))

func draw_glass_stair(t: float) -> void:
	var o: Vector2 = AW_STAIR
	var ok: bool = G.flag_get("glass_stair")
	draw_colored_polygon(_ellipse(o + Vector2(0, -16), Vector2(74, 50)), Color(0.50, 0.32, 0.22, 0.4))
	draw_rect(Rect2(o + Vector2(-50, -58), Vector2(100, 76)), Color("6a3a2c")); draw_rect(Rect2(o + Vector2(-44, -52), Vector2(88, 66)), Color("2c1418"))
	for i in 6:
		var w: float = 78.0 - float(i) * 5.0
		if not ok and i in [2, 3, 5]: continue
		draw_rect(Rect2(o + Vector2(-w * 0.5, 4.0 - float(i) * 10.0), Vector2(w, 10)), Color("e89838").darkened(float(i) * 0.15)); draw_rect(Rect2(o + Vector2(-w * 0.5, 4.0 - float(i) * 10.0), Vector2(w, 2)), Color("ffeab0").darkened(float(i) * 0.12))
	for sx in [-56.0, 44.0]: draw_rect(Rect2(o + Vector2(sx - 2.0, -62), Vector2(16, 80)), Color("5a2c28"))
	for sx in [-56.0, 44.0]: for i in 4: draw_rect(Rect2(o + Vector2(sx, -60.0 + float(i) * 19.0), Vector2(12, 17)), Color("d8a86c") if i % 2 == 0 else Color("c89458")); draw_rect(Rect2(o + Vector2(sx, -60.0 + float(i) * 19.0), Vector2(12, 3)), Color("ffe8bc"))
	if ok: halo(o + Vector2(0, -24), 70.0, Color(1.0, 0.70, 0.30), 0.16 + 0.03 * sin(t * 2.0))

func vx_draw_back() -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	if room == "dome":
		draw_texture(Art.tex("room_dome.png"), Vector2.ZERO)
		for q in [Vector2(330, 330), Vector2(950, 330)]: halo(q + Vector2(0, -60), 90.0, Color(1.0, 0.80, 0.44), 0.20 + 0.02 * sin(t * 4.0 + q.x))
		flame(Vector2(986, 322), 1.5, t); halo(Vector2(982, 306), 66.0, Color(1.0, 0.56, 0.20), 0.34 + 0.05 * sin(t * 5.0))
		return
	if room == "noon":
		draw_texture(Art.tex("room_noon.png"), Vector2.ZERO)
		for i in 4: draw_colored_polygon(PackedVector2Array([Vector2(626 - i * 5, 130), Vector2(654 + i * 5, 130), Vector2(730 + i * 26, 560), Vector2(550 - i * 26, 560)]), Color(1.0, 0.90, 0.56, 0.055 + 0.01 * sin(t * 1.2 + float(i))))
		for i in 18: draw_circle(Vector2(560.0 + hash_f(i, 3) * 160.0, 560.0 - fposmod(t * (8.0 + hash_f(i, 5) * 10.0) + hash_f(i, 7) * 400.0, 400.0)), 1.6, Color(1, 0.96, 0.78, 0.5))
		Art.piece(self, "cr_chest", NN_CHEST + Vector2(0, 6), 1.4)
		draw_seam(NN_SEAM, "aw5", "wa_vein", Color(1.0, 0.80, 0.40))
		return
	super()

func room_pieces(r: String) -> Array:
	if r == "dome": return [["wa_bench", DM_BENCH.x, DM_BENCH.y, 1.15, true], ["wa_pot0", 1000, 560, 1.4, false], ["wa_lampsea", 300, 420, 1.0, false], ["wa_lampsun", 960, 540, 1.0, false]]
	if r == "noon": return [["wa_pil", 360, 540, 1.4, false], ["wa_pil", 920, 560, 1.4, false], ["wa_pil", 520, 340, 1.4, false], ["wa_pil", 760, 340, 1.4, false]]
	return super(r)
