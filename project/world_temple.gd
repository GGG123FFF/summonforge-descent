extends "res://world_pass.gd"
# ---------------------------------------------------------------- the Lost Temple (v2.3)
# tools/bake_temple.py bakes the ground (a picture a season for the whole map), the ruins and the hall's inside. The shapes below have to stay in step with it. The four circles, their pillars and their puzzles are still in
# world_core.gd; the drowned stair is in world_reach.gd.
# v3.0: a map of its own (TMAP in world_core), at the end of the temple road, east out of the farm. It's still "out of doors"
# (room == ""), a long way past the valley's edge, so everything that works in the open works here.
#     The road   in from the west, through the wood
#     The yard   the masons' yard, down a path off the road, and the keeper they never finished
#     Outside   a forecourt: two keepers, a wall with a light in it for every circle that's awake
#     Inside    circles in the corners, each with a channel cut to the altar in the middle. Wake one and it runs with light
#               the Hall of Totems at the top of the steps, the drowned stair at the foot, the keepers' court at the far end
#     The pool   out of the open south side: still water, with a light in it for each circle that's awake, and fish from the Hollow

const COURT := Rect2(2556 + 3828, 696, 268, 262)
const TM_ALTAR := Vector2(7446, 896)
const TM_HALL := Vector2(7446, 512)
const TM_HALL_DOOR := Vector2(7446, 534)
const TM_KEEP := Vector2(8136, 872)
const TM_DISCS := Vector2(6492, 743)       # the first light in the forecourt wall; 26 apart
const TM_PIECES := [["tm_keep0", Vector2(7266, 588)], ["tm_keep2", Vector2(7626, 588)], ["tm_keep1", TM_KEEP],
	["tm_pil0", Vector2(6788, 728)], ["tm_pil1", Vector2(6784, 1120)], ["tm_pil2", Vector2(7334, 736)], ["tm_pil4", Vector2(7564, 750)], ["tm_pil3", Vector2(8020, 712)],
	["tm_pil1", Vector2(7998, 1060)], ["tm_pil0", Vector2(8180, 1246)], ["tm_pil3", Vector2(6786, 1270)], ["tm_pil2", Vector2(7528, 1276)]]
const TM_POOL := Rect2(7216, 1500, 460, 110)      # the still pool
const TM_YARD := Vector2(6252, 1330)
const TM_ROUGH := Vector2(6330, 1290)
const TM_ROAD_PIECES := [["tm_keep0", Vector2(4452, 738)], ["tm_pil0", Vector2(4446, 902)]]      # on the farm, either side of the temple road
const TM_POOL_PIECES := [["tm_pil0", Vector2(7150, 1480)], ["tm_pil3", Vector2(7744, 1486)], ["tm_pil1", Vector2(7150, 1668)], ["tm_pil4", Vector2(7746, 1672)], ["tm_keep2", Vector2(7790, 1600)],
	["tm_pil2", Vector2(7040, 1580)], ["tm_pil1", Vector2(7470, 1690)], ["og_stack", Vector2(6170, 1300)], ["og_banker", Vector2(6232, 1420)], ["og_stack", Vector2(6400, 1390)], ["tm_pil2", Vector2(6120, 1390)], ["tm_rough", TM_ROUGH]]
const TM_FARM_PIECES := [["tm_keep0", Vector2(6438, 810)], ["tm_keep1", Vector2(6630, 810)]]
const TM_LAMPS := [[Vector2(6908, 804), 0], [Vector2(7228, 804), 0], [Vector2(7664, 804), 1], [Vector2(7968, 804), 1], [Vector2(7664, 956), 2], [Vector2(7968, 956), 2], [Vector2(6908, 956), 3], [Vector2(7228, 956), 3]]
const TM_FLAMES := [Vector2(8064, 822), Vector2(8208, 822), Vector2(8064, 956), Vector2(8208, 956)]     # one for each guardian you've laid to rest
const TM_WOOD := [[Vector2(6774, 512), "cl_oak3", 0.8], [Vector2(8224, 620), "cl_pineT", 0.8], [Vector2(7388, 1292), "cl_oak1", 0.8], [Vector2(8220, 1150), "cl_pineS", 0.8]]
const TH_AT := [Vector2(400, 262), Vector2(560, 262), Vector2(720, 262), Vector2(880, 262)]

func tm_awake() -> int: return G.s.runes.count(true)
# the circle that's calling you now, or -1
func tm_waking() -> int:
	for i in 4:
		if not G.s.runes[i] and circle_ready(i): return i
	return -1
func circle_ready(i: int) -> bool:
	if i == 0: return not G.s.ch1_done
	return bool(G.s.ch1_done) and int(G.s.chapter) - 2 == i
func hall_open() -> bool: return tm_awake() > 0

func tm_state() -> String:
	if G.flag_get("ending"): return "all quiet"
	var w: int = tm_waking()
	if w == 0: return "something's humming"
	if w > 0: return "the %s circle's waking" % G.EL_NAME[w]
	return "%d of 4 circles awake" % tm_awake()

# ---- what's solid
func lx_solids() -> Array:
	var s: Array = super()
	s.append(Rect2(COURT.position.x + 6.0, 712, COURT.size.x, 86)); s.append(Rect2(6450, 944, 92, 8)); s.append(Rect2(6576, 940, 80, 12))
	s.append(Rect2(TEMPLE.position.x, 360, TEMPLE.size.x, 78))
	s.append(Rect2(TM_HALL.x - 172.0, 438, 334, 68))
	s.append(TM_POOL.grow(2))
	for q in TM_ROAD_PIECES: s.append(Rect2(q[1].x - 26.0, q[1].y - 40.0, 52, 28))
	for q in TM_POOL_PIECES: if not String(q[0]).begins_with("tm_pil"): s.append(Rect2(q[1].x - 40.0, q[1].y - 34.0, 80, 24))
	s.append(Rect2(TM_ALTAR.x - 40.0, TM_ALTAR.y - 58.0, 80, 46))
	for q in TM_PIECES: if String(q[0]).begins_with("tm_keep"): s.append(Rect2(q[1].x - 26.0, q[1].y - 40.0, 52, 28))
	return s

func lx_rounds() -> Array:
	var r: Array = super()
	for q in TM_PIECES: if not String(q[0]).begins_with("tm_keep"): r.append([q[1] + Vector2(0, -8), 11.0])
	for q in TM_POOL_PIECES: if String(q[0]).begins_with("tm_pil"): r.append([q[1] + Vector2(0, -8), 11.0])
	for q in TM_LAMPS: r.append([q[0] + Vector2(0, -6), 9.0])
	for q in TM_FLAMES: r.append([q + Vector2(0, -8), 10.0])
	for q in TM_WOOD: r.append([q[0] + Vector2(0, -6), 15.0])
	return r

# how far outside anywhere you can walk (tools/bake_temple.py shades the wood by the same shapes)
const TM_WAYS := [[Vector2(5892, 860), Vector2(6182, 876), 62.0], [Vector2(6182, 876), Vector2(6382, 868), 62.0], [Vector2(6192, 880), Vector2(6174, 1080), 54.0], [Vector2(6174, 1080), Vector2(6222, 1260), 54.0], [Vector2(7446, 1260), Vector2(7446, 1440), 54.0]]
func tm_d(p: Vector2) -> float:
	var q: Vector2 = p - Vector2(6652, 360)
	var best: float = maxf(maxf(64.0 - q.x, q.x - 1612.0), maxf(78.0 - q.y, q.y - 982.0))
	best = minf(best, maxf(maxf(-280.0 - q.x, q.x - 160.0), maxf(300.0 - q.y, q.y - 584.0)))
	for w in TM_WAYS: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - float(w[2]))
	best = minf(best, (((p - TM_YARD) / Vector2(220, 140)).length() - 1.0) * 140.0)
	return minf(best, (((p - Vector2(7446, 1555)) / Vector2(440, 180)).length() - 1.0) * 180.0)

# v3.5.1: the grass between the four circles and the pool, and round the pool, looked open and wasn't. It is now, up to the trees
var _lawn := {}
func tm_lawn(p: Vector2) -> bool:
	if not Rect2(6940, 1326, 1010, 440).has_point(p): return false
	if not (Rect2(6980, 1326, 930, 130).has_point(p) or ((p - Vector2(7446, 1555)) / Vector2(520, 206)).length() < 1.0): return false
	var c := Vector2i(int(p.x) >> 3, int(p.y) >> 3)
	if not _lawn.has(c):
		if tm_trees.is_empty(): tm_make_trees()
		var ok: bool = true
		for d in tm_trees: if absf(d.p.x - p.x) < 40.0 and p.y > d.p.y - 74.0 and p.y < d.p.y + 20.0: ok = false; break
		_lawn[c] = ok
	return _lawn[c]

func lx_blocked(p: Vector2) -> bool:
	if p.x >= TMAP.position.x - 200.0 and p.y < BAND_Y0: return p.x < TMAP.position.x + 24.0 or (tm_d(p) > -14.0 and not tm_lawn(p))
	return super(p)
func in_water(p: Vector2) -> bool: return TM_POOL.has_point(p) if p.x > TMAP.position.x - 200.0 and p.y < BAND_Y0 else super(p)
func cast_water(p: Vector2) -> bool: return TM_POOL.grow(-6).has_point(p) if room == "" and p.x > TMAP.position.x - 200.0 else super(p)

# the temple road goes on into the trees at the farm's east edge
func forest_hole(p: Vector2) -> bool: return (p.x > FARM_X1 - 20.0 and p.x < FARM_X1 + 340.0 and p.y > 744.0 and p.y < 890.0) or super(p)

func farm_migrate() -> void:
	super()
	if int(G.s.get("farm_mig", 0)) < 3: G.s.farm_mig = 3; rebuild_fences(); _build_solids()

# ---- the ground
func tm_pic(n: String) -> Texture2D: return Art.tex("%s%s.png" % [n, ["", "", "_a", "_w"][G.season()]])

func draw_temple_floor(vis: Rect2) -> void:
	draw_rect(vis, Color("16241a"))
	var r: Rect2 = vis.intersection(TMAP)
	draw_texture_rect_region(tm_pic("temple_ground"), r, Rect2(r.position - TMAP.position, r.size))
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	for i in 4: draw_channel(i, t)
	if G.flag_get("ending") or tm_awake() == 4:
		halo(TM_ALTAR + Vector2(0, -34), 150.0, Color(1.0, 0.86, 0.52), 0.16 + 0.03 * sin(t * 1.3))
	if vis.grow(80).intersects(TM_POOL): draw_still(t)

# the still pool: nothing moves on it but the lights, one for each circle, standing in the water as if they were a long way down
func draw_still(t: float) -> void:
	var ice: bool = G.season() == 3
	for i in 4:
		var c: Vector2 = TM_POOL.position + Vector2(70.0 + 106.7 * float(i), 55)
		if G.s.runes[i]:
			var col: Color = EL_COL[i]
			for k in 5: draw_rect(Rect2(c.x - 15.0 + 3.0 * float(k) + roundf(sin(t * 0.9 + float(k + i) * 1.3) * 2.0), c.y - 38.0 + 15.0 * float(k), 30.0 - 6.0 * float(k), 4), Color(col, (0.20 if ice else 0.42) * (1.0 - 0.14 * float(k))))
			halo(c + Vector2(0, -20), 44.0, col, 0.16 + 0.03 * sin(t * 1.1 + float(i)))
		elif circle_ready(i): halo(c + Vector2(0, -20), 34.0, EL_COL[i], 0.08 + 0.08 * sin(t * 2.2))
	if ice: return
	for i in 14:
		var k: float = 0.5 + 0.5 * sin(t * 0.8 + float(i) * 2.3)
		if k > 0.55: draw_rect(Rect2((TM_POOL.position + Vector2(24.0 + hash_f(i, 3) * 400.0, 14.0 + hash_f(i, 5) * 82.0)).round(), Vector2(10.0 + 8.0 * k, 2)), Color(0.80, 0.95, 1.0, 0.26 * k))
	for q in [Vector2(40, 84), Vector2(414, 26), Vector2(372, 92)]: Art.piece(self, "a13_pad%d" % (int(q.x) % 2), TM_POOL.position + q, 0.8)

# the wood round it, worked out once
var tm_trees: Array = []
func tm_make_trees() -> void:
	for gy in range(-1, 50):
		for gx in range(-1, 56):
			var h: float = hash_f(gx + 710, gy + 233)
			var p: Vector2 = TMAP.position + Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 14.0, float(gy) * 40.0 + hash_f(gy + 23, gx) * 10.0)
			var d: float = tm_d(p)
			if d < 26.0 or tm_d(p + Vector2(0, -56)) < -4.0 or tm_d(p + Vector2(0, -110)) < -36.0: continue
			if p.x > 6652.0 and p.x < 8280.0 and p.y > 340.0 and p.y < 500.0: continue      # the north wall stands clear
			if Rect2(6360, 660, 320, 460).has_point(p) or (absf(p.x - 6684.0) < 52.0 and p.y > 350.0 and p.y < 1360.0): continue
			var sh: float = lerpf(0.50 + 0.30 * vnoise(float(gx) / 4.0 + 5.0, float(gy) / 4.0 + 9.0), 0.90, clampf(1.0 - (d - 26.0) / 70.0, 0.0, 1.0) * 0.7)
			var nm: String = ["cl_pineT", "cl_pineU", "cl_pineM", "cl_pineS"][int(h * 977.0) % 4]
			var sc: float = 0.92 + h * 0.32
			if h > 0.93: nm = "a11_birch"; sc = 1.0
			elif h > 0.66: nm = ["cl_oak1", "cl_oak3", "cl_oak4", "cl_oak2"][int(h * 977.0) % 4]; sc = 0.80 + h * 0.22
			tm_trees.append({"y": p.y, "k": "ftree", "nm": nm, "p": p, "sc": sc, "mod": Color(sh, sh + 0.06, sh + 0.06)})

# each circle's channel, from its sill to the altar. Dark, then breathing while the circle's calling, then running
func chan_path(i: int) -> PackedVector2Array:
	var c: Vector2 = CIRCLES[i]
	var up: bool = c.y < 868.0
	var y: float = 854.0 if up else 882.0
	return PackedVector2Array([Vector2(c.x, c.y + (114.0 if up else -114.0)), Vector2(c.x, y), Vector2(TM_ALTAR.x + (-62.0 if c.x < TM_ALTAR.x else 62.0), y)])

func draw_channel(i: int, t: float) -> void:
	var on: bool = G.s.runes[i]
	var calls: bool = not on and circle_ready(i)
	if not on and not calls: return
	var q: PackedVector2Array = chan_path(i)
	var c: Color = EL_COL[i]
	if calls:
		draw_polyline(q, Color(c, 0.16 + 0.14 * sin(t * 2.2)), 6.0); return
	draw_polyline(q, Color(c, 0.12), 20.0); draw_polyline(q, Color(c.darkened(0.12), 0.85), 8.0); draw_polyline(q, Color(c.lightened(0.45), 0.8), 3.0)
	var l1: float = q[0].distance_to(q[1]); var lt: float = l1 + q[1].distance_to(q[2])
	for k in 6:
		var d: float = fposmod(t * 70.0 + float(k) * lt / 6.0, lt)
		var p: Vector2 = q[0].lerp(q[1], d / l1) if d < l1 else q[1].lerp(q[2], (d - l1) / (lt - l1))
		draw_rect(Rect2((p - Vector2(3, 3)).round(), Vector2(6, 6)), Color(1, 1, 1, 0.75))

func draw_temple_wall(vis: Rect2, _f: Font, inside: bool, ds: Array) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var big: Rect2 = vis.grow(200)
	if not inside:
		for q in TM_ROAD_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
		return
	for q in TM_FARM_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
	if big.has_point(COURT.get_center()):
		for i in 4:                       # the wall's four lights: which circles have answered, read from the lane
			var at: Vector2 = TM_DISCS + Vector2(26.0 * float(i), 0)
			if G.s.runes[i]: draw_circle(at, 8.0, EL_COL[i]); draw_circle(at, 4.0, EL_COL[i].lightened(0.6)); draw_circle(at, 17.0, Color(EL_COL[i], 0.14))
			elif circle_ready(i): draw_circle(at, 8.0, Color(EL_COL[i], 0.24 + 0.20 * sin(t * 2.2)))
	if tm_trees.is_empty(): tm_make_trees()
	var tr: Rect2 = Rect2(vis.position + Vector2(0, 60), vis.size + Vector2(0, 130))
	for d in tm_trees: if tr.has_point(d.p): ds.append(d)
	for q in TM_POOL_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
	for q in TM_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
	for q in TM_LAMPS: if big.has_point(q[0]): ds.append({"y": q[0].y, "k": "lx", "t": "tmlamp", "p": q[0], "c": EL_COL[q[1]], "on": bool(G.s.runes[q[1]])})
	for i in 4: if big.has_point(TM_FLAMES[i]): ds.append({"y": TM_FLAMES[i].y, "k": "lx", "t": "tmlamp", "p": TM_FLAMES[i], "c": Color("ffb050"), "on": int(G.s.bosses) > i, "low": true})
	if big.has_point(TM_ALTAR): ds.append({"y": TM_ALTAR.y, "k": "lx", "t": "tmaltar"})
	if vis.grow(320).has_point(TM_HALL): ds.append({"y": TM_HALL.y, "k": "lx", "t": "tmhall"})

func _tm_ds(ds: Array, nm: String, p: Vector2) -> void: ds.append({"y": p.y, "k": "ftree", "nm": nm, "p": p, "sc": 1.0, "mod": Color(0.86, 0.84, 0.88)})

func _deco(ds: Array, vis: Rect2, list: Array) -> void: super(ds, vis, TM_WOOD if list == TEMPLE_TREES else list)

func lx_draw_ds(d: Dictionary, f: Font) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	match String(d.get("t", "")):
		"tmlamp":
			var p: Vector2 = d.p
			draw_colored_polygon(_ellipse(p + Vector2(0, -2), Vector2(18, 6)), Color(0, 0, 0, 0.3))
			var top: float = -62.0
			if d.has("low"): Art.piece(self, "tm_pil2", p, 1.0); top = -30.0
			else: Art.piece(self, "tm_lamp", p, 1.0)
			if d.on: halo(p + Vector2(0, top - 8.0), 58.0, d.c, 0.22 + 0.10 * night_k() + 0.02 * sin(t * 5.0 + p.x)); flame(p + Vector2(0, top), 0.8, t + p.x, d.c)
		"tmaltar":
			var n: int = tm_awake()
			Art.piece(self, "tf_altar%d" % mini(5, n + (1 if n == 4 else 0)), TM_ALTAR, 2.4)
		"tmhall":
			Art.piece(self, "tm_hall", TM_HALL, 1.0)
			if hall_open():
				draw_rect(Rect2(TM_HALL + Vector2(-20, -110), Vector2(44, 72)), Color(1.0, 0.72, 0.36, 0.20 + 0.03 * sin(t * 3.0)))
				halo(TM_HALL + Vector2(2, -66), 60.0, Color(1.0, 0.74, 0.40), 0.20 + 0.10 * night_k())
			for i in 4:                   # and four small lights over its door
				var at: Vector2 = TM_HALL + Vector2(-31.0 + 22.0 * float(i), -137)
				draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Color("26203a")); draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), EL_COL[i] if G.s.runes[i] else Color("4a4060"))
		_: super(d, f)

# ---- what you can do there
func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	for q in list:
		if String(q.id) == "area:t": q.label = "East, to the Lost Temple  (%s)" % tm_state()
	if area_of(pp) != "temple": return
	if pp.distance_to(TM_ROUGH) < 220.0: list.append({"id": "tm:rough", "pos": TM_ROUGH + Vector2(0, 8), "r": 70.0, "label": "The one they never finished"}); list.append({"id": "tm:bench", "pos": Vector2(6232, 1424), "r": 62.0, "label": "The masons' bench" if G.flag_get("tm_bench") else "The masons' bench  (something's under it)"})
	if TM_POOL.grow(160).has_point(pp):
		list.append({"id": "tm:words", "pos": Vector2(7790, 1604), "r": 72.0, "label": "The keeper by the pool"})
		var e: Vector2 = pp.clamp(TM_POOL.position, TM_POOL.end)
		if pp.distance_to(e) < 46.0: list.append({"id": "tm:fish", "pos": pp.lerp(e, 0.5), "r": 40.0, "label": "Fish the still pool"})
	if pp.distance_to(TM_ALTAR) < 200.0: list.append({"id": "tm:altar", "pos": TM_ALTAR + Vector2(0, -14), "r": 78.0, "label": "The altar"})
	if pp.distance_to(TM_HALL_DOOR) < 200.0: list.append({"id": "tm:hall", "pos": TM_HALL_DOOR, "r": 62.0, "label": "Go up into the Hall of Totems" if hall_open() else "A door, shut"})

func vx_world_interact(id: String) -> bool:
	match id:
		"tm:hall":
			if hall_open(): enter_room("tmhall")
			else: say_lines([{"who": "", "text": "There's no handle and no lock. There are four little windows over it, all dark, and you'd swear it's waiting for one of them."}])
			return true
		"tm:altar": altar_full(); return true
		"tm:fish":
			P.face = (P.pos.clamp(TM_POOL.position, TM_POOL.end) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "hollow"; return true
		"tm:rough": say_lines([{"who": "", "text": "A plinth, a pair of knees and the tip of a wing. The chisel marks go up as far as the lap and stop in the middle of a stroke."},
			{"who": "", "text": "Four keepers were ordered and three were delivered. " + ("The fourth's still here, waiting for somebody to come back from their dinner." if not G.flag_get("ending") else "Somebody's left a chisel on the plinth since you were last here. It's a new one. It's got Brann's mark on it.")}]); return true
		"tm:bench":
			if G.flag_get("tm_bench"): toast("A bench, a mallet with no head, and a head with no mallet.", 2.0); return true
			G.set_flag("tm_bench"); G.inv_add("crops", "geode", 2); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "Under the bench there's a sack with two geodes in it and a note, folded small. (+2 geodes.)"}, {"who": "The note", "text": "GONE HOME. THE HUMMING'S GOT INTO MY TEETH. WHOEVER FINISHES HIM CAN HAVE THESE."}]); return true
		"tm:words": say_lines([{"who": "", "text": "This one's looking down, into the water. There's a line cut round the rim in front of it."}, {"who": "The rim", "text": "WHAT WAKES ABOVE SHINES BELOW."},
			{"who": "", "text": ["You look. It's only dark, and a very long way down.", "One light's standing in the water, perfectly still. You wave a hand over it and it doesn't mind.", "Two lights are standing in the water, side by side.", "Three lights, and a gap where you'd put another.", "Four lights in a row. They're the only things in the pool that aren't upside down."][tm_awake()]}]); return true
	return super(id)

func statue_whisper() -> void:
	var l: Array = keeper_lines()
	super()
	dlg = l + dlg

func vx_scene_enter(r: String) -> void:
	super(r)
	if r != "tmhall": return
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	if G.flag_get("hall_seen"): return
	G.set_flag("hall_seen"); Sfx.play("secret", -3.0)
	if not test_mode: call_deferred("say_lines", [{"who": "", "text": "Four alcoves, and somebody standing in each of them. None of them breathes, and all of them look up."}, {"who": "", "text": "One nods at you, the way you'd nod at someone you see every day. It's been walking with you all along."}])

func altar_lines() -> Array:
	var n: int = tm_awake()
	if G.flag_get("ending"):
		var who: String = {"me": "The four channels run in and don't run out. In the middle, small and steady, is the flame you lit at the well. It must have been the same one all along.",
			"ashe": "The four channels run in and don't run out. There's a walking stick's worth of scratches at the edge, just at the height Ashe leans. He's been to see it. He'll say he was passing.",
			"dani": "The four channels run in and don't run out. Somebody's left a daisy on the corner of the stone, and there's only one person in the valley who does that.",
			"all": "The four channels run in and don't run out. The edge of the stone's covered in handprints, a whole village of them, and one paw."}.get(String(G.s.get("finale_who", "me")), "The four channels run in and don't run out.")
		return [{"who": "", "text": who}]
	if n == 0: return [{"who": "", "text": "Four channels are cut in the paving, one from each corner, and they all stop here. They're bone dry. They don't look as if they were ever meant for water."}]
	var l: Array = [{"who": "", "text": "%s in the stone, and the stone's warm where it comes in. %s" % [["", "One channel's running with light", "Two channels are running with light", "Three channels are running with light", "All four are running with light"][n], "Nothing's asking for anything, for once." if n == 4 else "The rest are dark."]}]
	var w: int = tm_waking()
	if w > 0: l.append({"who": "", "text": "The %s channel keeps nearly catching. It's as if it's trying to remember how." % G.EL_NAME[w]})
	elif n < 4: l.append({"who": "", "text": "%s's got the next one's name down there. %s'll have to be asked." % [["Aldric", "Aldric", "Veyra"][n], "She" if n == 2 else "He"] if n != 3 else "Thornmother has the last one's name down there. She'll have to be asked."})
	return l

func keeper_lines() -> Array:
	var b: int = clampi(int(G.s.bosses), 0, 4)
	var l: Array = [{"who": "", "text": "It's looking down the avenue, past you, at the gate. Four stones stand round it, with a name cut in each: ALDRIC. VEYRA. THORNMOTHER. VAZGUL."}]
	if G.flag_get("ending"): l.append({"who": "", "text": "All four are lit. Somebody's crossed out the word GUARDIAN under each of them, very neatly, and written RESTING."})
	elif b == 0: l.append({"who": "", "text": "They're cold. It looks like the sort of place where you'd light a candle for somebody, once they'd stopped."})
	else: l.append({"who": "", "text": "%s burning. Whoever they were before they were guardians, somebody meant them to be remembered here." % ["", "Aldric's is", "Aldric's and Veyra's are", "Three of them are", "All four of them are"][b]})
	return l

# ================================================================ the Hall of Totems
func vx_owns(r: String) -> bool: return r == "tmhall" or super(r)
func vx_blocked(p: Vector2) -> bool: return p.y < 316.0 if room == "tmhall" else super(p)
func vx_door_out(r: String) -> Vector2: return TM_HALL_DOOR + Vector2(0, 30) if r == "tmhall" else super(r)

func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "tmhall": return super(pp)
	var l: Array = [{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to the temple"}]
	for i in G.TOTEMS.size(): l.append({"id": "tot:%d" % i, "pos": Vector2(TH_AT[i].x, 332), "r": 62.0, "label": String(G.TOTEMS[i].n) + ("  (with you)" if int(G.s.get("totem", 0)) == i else "") + ("  the Descent's today" if G.tot_today() == i else "")})
	return pick_target(l, pp)

func vx_interact(id: String) -> bool:
	if not id.begins_with("tot:"): return super(id)
	totem_ask(int(id.substr(4))); return true

# ---- choosing, reading and deepening a totem: the same talk in the hall and from the pause menu (v2.4)
func totem_menu() -> void:
	var its: Array = []
	for i in G.TOTEMS.size(): its.append({"label": "%s%s   %d%%" % [G.TOTEMS[i].n, ("  (with you)" if G.tot_i() == i else "") + ("  the Descent's today" if G.tot_today() == i else ""), int(G.tot_ch(i))], "id": str(i)})
	its.append({"label": "Done", "id": "done"})
	open_menu("Your totem", its, func(c):
		if c == "done": return false
		totem_ask(int(c)); return false)

func totem_lines(i: int) -> Array:
	var n: String = G.TOTEMS[i].n
	var l: Array = [{"who": n, "text": "Always: " + G.tot_always(i)}, {"who": n, "text": "%s, when it's charged (%s): %s" % [G.TOTEMS[i].call, Inp.totem_how(), G.tot_call_text(i)]}]
	if G.tot_today() == i: l.append({"who": n, "text": "The Descent leans its way today. It starts your first floor charged, and fills half as fast again down there. Tomorrow it'll be another's turn."})
	if G.tot_deep(i): l.append({"who": n, "text": G.TOTEMS[i].deep})
	elif G.tot_deep_ok(i): l.append({"who": n, "text": "It's ready to be deepened. " + ("Do it here." if room == "tmhall" else "Go and see it in the Hall of Totems.")})
	else: l.append({"who": n, "text": "It could go deeper. %s, then come to the Hall of Totems." % G.TOTEMS[i].need})
	return l

func totem_ask(i: int) -> void:
	say_lines(totem_lines(i), func():
		var its: Array = []
		if room == "tmhall" and not G.tot_deep(i) and G.tot_deep_ok(i): its.append({"label": "Deepen it" + ("  (10 ore)" if i == 1 else ""), "id": "deep"})
		if G.tot_i() != i: its.append({"label": "Walk with it", "id": "y"})
		if its.is_empty(): return
		its.append({"label": "Not now", "id": "n"})
		open_menu(String(G.TOTEMS[i].n), its, func(c):
			var at: Vector2 = Vector2(TH_AT[i].x, 250) if room == "tmhall" else P.pos + Vector2(0, -20)
			if c == "deep" and G.tot_deepen(i): fx_burst(at, G.TOTEMS[i].col, 30, 120.0, 80.0); Sfx.play("fanfare", -4.0); say_lines([{"who": String(G.TOTEMS[i].n), "text": G.TOTEMS[i].deep}])
			if c == "y": G.s.totem = i; fx_burst(at, G.TOTEMS[i].col, 18, 90.0, 60.0); Sfx.play("levelup", -4.0); G.save(); toast("The %s walks with you." % G.TOTEMS[i].n, 2.2)
			return false)
		menu_dy = 300.0)

# ---- calling it out of doors, against what roams the temple
var wt_t := 0.0          # seconds the shield or the spirits have left
var wt_shot := 0.0
var wt_err := 0.0

func wild_kill(m: Dictionary) -> void:
	super(m)
	if G.tot_add(G.TOT_KILL * 2.0): pop(P.pos + Vector2(0, -78), "%s is ready" % G.TOTEMS[G.tot_i()].call, G.TOTEMS[G.tot_i()].col, 17); Sfx.play("power", -8.0)

func totem_out() -> bool: return room == "" and not flying and mounted < 0 and (area_of(P.pos) == "temple" or wh < wmax())

func wild_actions(v: Vector2) -> void:
	super(v)
	var dt: float = get_process_delta_time()
	wt_err = maxf(0.0, wt_err - dt)
	if wt_t > 0.0: wt_t -= dt; totem_out_tick(dt)
	if Inp.totem_tick(dt) == "call" and totem_out(): totem_out_call()

func totem_out_call() -> bool:
	var i: int = G.tot_i()
	var c: Color = G.TOTEMS[i].col
	if wt_t > 0.0 or G.tot_ch() < 100.0:
		wt_err = 0.4; Sfx.play("cancel", -6.0); pop(P.pos + Vector2(0, -60), "Still running" if wt_t > 0.0 else "%d%% charged. Fight to fill it" % int(G.tot_ch()), Color("ffb0a0"), 15); return false
	G.tot_set(0.0); wt_shot = 0.0
	pop(P.pos + Vector2(0, -74), String(G.TOTEMS[i].call) + "!", c, 22); fx_burst(P.pos, c, 26, 150.0, 60.0); shake(5.0); Sfx.play("levelup", -4.0)
	fx.append({"p": P.pos, "v": Vector2.ZERO, "t": 0.0, "life": 0.45, "c": Color(c, 0.9), "s": 0.0, "ring": minf(G.tot_reach(i), 230.0)})
	if i < 2: wt_t = G.tot_dur(i)
	if i == 1: w_inv = maxf(w_inv, G.tot_dur(1))
	for m in wilds.duplicate():
		var d: float = m.pos.distance_to(P.pos)
		if i == 2 and d <= G.tot_reach(2): m.hp -= G.tot_hit(2) * G.dmg_mult(); m.hurt = 0.3; m.kb = (m.pos - P.pos).normalized() * 300.0
		if i == 3 and d <= G.tot_reach(3): m.st = "rec"; m.t = G.tot_dur(3)
		if m.hp <= 0.0: wild_kill(m); wilds.erase(m)
	wh = mini(wmax(), wh + G.tot_mend(i)); return true

func totem_out_tick(dt: float) -> void:
	wt_shot -= dt
	if G.tot_i() != 0 or wt_shot > 0.0: return
	wt_shot = 0.5
	var best = null
	for m in wilds: if m.pos.distance_to(P.pos) < 320.0 and (best == null or m.pos.distance_to(P.pos) < best.pos.distance_to(P.pos)): best = m
	if best == null: return
	best.hp -= G.tot_hit(0) * G.dmg_mult(); best.hurt = 0.2; fx_burst(best.pos + Vector2(0, -10), G.TOTEMS[0].col, 7, 80.0, 20.0)
	if best.hp <= 0.0: wild_kill(best); wilds.erase(best)

func draw_wild_hearts(o: Vector2) -> void:
	super(o)
	if not totem_out(): return
	var i: int = G.tot_i()
	Art.totem_badge(self, o + Vector2(36, 176), i, G.tot_ch(), clampf(wt_t / maxf(0.1, G.tot_dur(i)), 0.0, 1.0), wt_err, Inp.totem_held())
	var tx: String = "%s: %s" % [Inp.totem_how(), G.TOTEMS[i].call]
	if G.tot_ch() >= 100.0 and wt_t <= 0.0: Art.otext(self, ThemeDB.fallback_font, o + Vector2(68.0 + Art.tw(ThemeDB.fallback_font, tx, 16) * 0.5, 182), tx, 16, G.TOTEMS[i].col, 260.0)

# with all four circles awake, the altar fills your totem up, once a day
func altar_full() -> void:
	say_lines(altar_lines(), func():
		if tm_awake() < 4 or G.tot_ch() >= 100.0 or int(G.s.get("altar_day", -1)) == int(G.s.day): return
		open_menu("Rest a hand on the altar?", [{"label": "Yes  (charges the %s, once a day)" % G.TOTEMS[G.tot_i()].n, "id": "y"}, {"label": "No", "id": "n"}], func(c):
			if c == "y": G.s["altar_day"] = int(G.s.day); G.tot_set(100.0); G.save(); fx_burst(TM_ALTAR + Vector2(0, -30), G.TOTEMS[G.tot_i()].col, 26, 120.0, 60.0); Sfx.play("power", -4.0); toast("It goes up your arm like warm water. %s is ready." % G.TOTEMS[G.tot_i()].call, 3.0)
			return false)
		menu_dy = 300.0)

func vx_draw_back() -> void:
	if room != "tmhall": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	draw_texture(Art.tex("room_totems.png"), Vector2.ZERO)
	var me: int = int(G.s.get("totem", 0))
	for i in 4:
		var on: bool = i == me
		var c: Color = G.TOTEMS[i].tint
		halo(TH_AT[i] + Vector2(0, -50), 72.0, c, (0.34 if on else 0.10) + 0.03 * sin(t * 2.0 + float(i)))
		draw_set_transform(TH_AT[i] + Vector2(0, -8), 0.0, Vector2(1.5, 1.5))
		Art.totem_fight(self, Vector2.ZERO, Vector2.DOWN, false, 0.0, t * 1000.0 + float(i) * 300.0, i, Color.WHITE if on else Color(0.62, 0.58, 0.74))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var a: float = PI * (0.75 + 0.5 * float(i)) if i < 2 else PI * (1.75 + 0.5 * float(i - 2))
		Art.totem_badge(self, Vector2(TH_AT[i].x, 292), i, G.tot_ch(i))
		if G.tot_deep(i): for k in 3: draw_circle(TH_AT[i] + Vector2(-14 + 14 * k, -104), 3.0, G.TOTEMS[i].col)
		if on: draw_circle(Vector2(640, 444) + Vector2(cos(a) * 148.0, sin(a) * 82.0), 6.0, c)
	halo(Vector2(640, 440), 200.0, G.TOTEMS[me].tint, 0.10 + 0.02 * sin(t * 1.4))

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if hall_open(): lab.call(TM_HALL, "Hall of Totems", Color("d8c8f0"))

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["temple altar"] = TM_ALTAR + Vector2(0, 24); pts["hall of totems"] = TM_HALL_DOOR + Vector2(0, 30); pts["temple keeper"] = TM_KEEP + Vector2(0, 24); pts["temple gate, arriving on the farm"] = TGATE_F + Vector2(-30, 0)
	pts["masons' yard"] = TM_YARD; pts["still pool, north"] = Vector2(7446, 1470); pts["still pool, south"] = Vector2(7380, 1660); pts["field barn"] = FBARN + Vector2(10, 24); pts["old oak"] = OAK_SEAT + Vector2(0, 24); pts["river meadow"] = Vector2(3050, 1000)
	return pts
