extends "res://world_core.gd"
# ---------------------------------------------------------------- the remade valley (v0.51)
# Sits between world_core.gd and world_valley.gd and overrides core's lx_* hooks (empty stand-ins there).
# It owns the valley's land shape: water (the Hearth river down the east of the village, its waterfall,
# the bridge and the ford, the farm's duck pond), the extra paths, Brookside (the new area east of the
# river: the old boathouse, the wildflower meadow, the standing stones and Fenn's observatory on its
# hill), the Cinder Stair's ground, and the set dressing that makes each place read as made on purpose.
#
# Geometry is data: every feature is a constant here, so the tests and the screenshots can find it.

# ---------------------------------------------------------------- water
# the Hearth river: control points [centre, half-width]. It falls out of the forest edge north of
# Brookside, widens into a plunge pool, narrows under the bridge, slows past the boathouse and
# leaves under the town wall.
const RIVER := [[Vector2(2392, 1376), 30.0], [Vector2(2396, 1480), 60.0], [Vector2(2376, 1556), 40.0], [Vector2(2396, 1640), 34.0],
	[Vector2(2412, 1700), 32.0], [Vector2(2446, 1800), 42.0], [Vector2(2434, 1930), 48.0], [Vector2(2398, 2050), 38.0],
	[Vector2(2402, 2160), 40.0], [Vector2(2430, 2310), 44.0]]
const FALLS_TOP := 1366.0          # the rock lip the river spills over
const FALLS_FOOT := 1462.0         # where it hits the pool
const BRIDGE := Rect2(2334, 1678, 152, 48)     # the stone bridge on the Brookside lane: walkable over the water
const FORD := [Vector2(2364, 2166), Vector2(2394, 2158), Vector2(2424, 2164), Vector2(2452, 2160)]   # stepping stones
const FORD_R := 20.0
# the farm's duck pond, in the empty corner south of the paddocks
const DUCK_POND := Vector2(1792, 1182)
const DUCK_POND_R := Vector2(80, 44)

var fringe: Array = []          # [pos, piece, scale, solid]: the ragged edge where each clearing meets the woods
var river_pts := PackedVector2Array()
var river_hw := PackedFloat32Array()
var water_tex: ImageTexture = null

func land_init() -> void:
	if not river_pts.is_empty(): return
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Catmull-Rom through the control points, a sample every ~12px
	var n: int = RIVER.size()
	for i in n - 1:
		var p0: Vector2 = RIVER[maxi(i - 1, 0)][0]
		var p1: Vector2 = RIVER[i][0]
		var p2: Vector2 = RIVER[i + 1][0]
		var p3: Vector2 = RIVER[mini(i + 2, n - 1)][0]
		var w1: float = RIVER[i][1]
		var w2: float = RIVER[i + 1][1]
		var steps: int = maxi(2, int(p1.distance_to(p2) / 12.0))
		for s in steps:
			var t: float = float(s) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			var q: Vector2 = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			river_pts.append(q)
			river_hw.append(lerpf(w1, w2, t * t * (3.0 - 2.0 * t)))
	river_pts.append(RIVER[n - 1][0]); river_hw.append(RIVER[n - 1][1])
	build_fringe()
	# the water texture: the middle of the game's own pond art, tiled
	var a: Dictionary = Art.atlas["cl_pool"]
	var t: Texture2D = Art.tex(a.f)
	if t != null:
		var img: Image = t.get_image()
		if img != null:
			if img.is_compressed(): img.decompress()
			var r: Array = a.r
			water_tex = ImageTexture.create_from_image(img.get_region(Rect2i(int(r[0]) + 34, int(r[1]) + 34, 80, 80)))

const RIVER_BOX := Rect2(2290, 1320, 220, 1000)

# Where a clearing meets the forest the trees used to stop on a ruler line. Now a staggered row of
# trees steps out of the wood, with brambles and bushes between them, so every edge is ragged.
# Edge trees are solid; they only stand where nobody has any reason to walk.
const FRINGE_KEEP := [Vector2(230, 900), Vector2(240, 1140), Vector2(1830, 800), Vector2(1180, 1246), Vector2(306, 676), Vector2(140, 900),
	Vector2(180, 1500), Vector2(1880, 1150)]
func build_fringe() -> void:
	fringe.clear()
	var runs := [
		# [from, to, outward normal, side]: the farm's west, south and east edges, the village's west edge
		[Vector2(76, 380), Vector2(76, 1250), Vector2(-1, 0)],
		[Vector2(1872, 340), Vector2(1872, 1240), Vector2(1, 0)],
		[Vector2(76, 1420), Vector2(76, 2270), Vector2(-1, 0)],
	]
	for ri in runs.size():
		var a: Vector2 = runs[ri][0]
		var b: Vector2 = runs[ri][1]
		var nrm: Vector2 = runs[ri][2]
		var n: int = int(a.distance_to(b) / 46.0)
		for k in n + 1:
			var h: float = hash_f(ri * 131 + k, 77)
			var h2: float = hash_f(k, ri * 17 + 5)
			var p: Vector2 = a.lerp(b, float(k) / float(n)) + nrm * (h * 26.0 - 6.0) + (b - a).normalized() * (h2 - 0.5) * 20.0
			var skip := false
			for kp in FRINGE_KEEP:
				if p.distance_to(kp) < 120.0: skip = true
			var cell := cell_of(p)
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if lane_cells.has(cell + Vector2i(dx, dy)) or road_cells.has(cell + Vector2i(dx, dy)): skip = true
			if skip: continue
			if h < 0.45:
				var nm: String = ["cl_pineS", "cl_pineT", "cl_oak1", "cl_oak3", "cl_pineU"][int(h2 * 977.0) % 5]
				fringe.append([p, nm, 0.72 + h2 * 0.2, true])
			elif h < 0.75:
				fringe.append([p, "g_n_fibre2", 1.1 + h2 * 0.5, false])
			else:
				fringe.append([p, "cl_tuft", 1.3 + h2 * 0.5, false])
	# the farm's south boundary: a laid hedge along the wall, open at the gate road
	var hx: float = 96.0
	var hi := 0
	while hx < 1880.0:
		hi += 1
		var onroad := false
		for ox in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			var hc := cell_of(Vector2(hx + 63.0 + ox, 1262.0))
			for dy in range(-1, 2):
				if lane_cells.has(hc + Vector2i(0, dy)) or road_cells.has(hc + Vector2i(0, dy)): onroad = true
		if onroad or absf(hx + 63.0 - GATE_X) < 150.0: hx += 124.0; continue
		if hash_f(hi, 404) < 0.18:
			fringe.append([Vector2(hx + 63.0, 1270.0), ["cl_oak1", "cl_pineT", "cl_oak3"][hi % 3], 0.8, true])
		else:
			fringe.append([Vector2(hx + 63.0, 1276.0), "cl_hedgeH", 1.0, false])
		hx += 124.0

# signed distance to the river's edge: negative in the water
func river_d(p: Vector2) -> float:
	land_init()
	if not RIVER_BOX.grow(40).has_point(p): return 999.0
	var best := 1e9
	for i in river_pts.size() - 1:
		var a: Vector2 = river_pts[i]
		var b: Vector2 = river_pts[i + 1]
		var ab := b - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * t) - lerpf(river_hw[i], river_hw[i + 1], t)
		best = minf(best, d)
	return best

func on_ford(p: Vector2) -> bool:
	for s in FORD:
		if p.distance_to(s) < FORD_R: return true
	return false

func duck_d(p: Vector2) -> float:
	var e: Vector2 = (p - DUCK_POND) / DUCK_POND_R
	return (e.length() - 1.0) * DUCK_POND_R.y

func in_water(p: Vector2) -> bool:
	if p.y >= BAND_Y0:
		if river_d(p) < 0.0 and not BRIDGE.has_point(p) and not on_ford(p): return true
	elif duck_d(p) < 0.0: return true
	return false

# ---------------------------------------------------------------- paths
# extra lanes, laid as ordinary dirt (lane_cells) so they get the same soft fringe as every road
const FARM_LANES := [
	# round the mill and up the paddocks' west side to the meadow, the greenhouse, the pasture gate and the temple gate
	[Vector2(1196, 1236), Vector2(1262, 1190), Vector2(1280, 1060), Vector2(1280, 900), Vector2(1300, 800), Vector2(1400, 770), Vector2(1520, 772), Vector2(1660, 786), Vector2(1800, 800)],
	# from the paddock lane north to the mine pad
	[Vector2(1300, 800), Vector2(1312, 660), Vector2(1296, 470)],
	# the greenhouse's own step down to the lane
	[Vector2(1540, 640), Vector2(1528, 772)],
	# down to the duck pond's bank
	[Vector2(1660, 786), Vector2(1690, 900), Vector2(1712, 1060), Vector2(1736, 1128)],
]
const VILLAGE_LANES := [
	# east out of the ring road, over the bridge into Brookside
	[Vector2(2060, 1710), Vector2(2200, 1716), Vector2(2334, 1702)],
	# south-east corner down to the ford
	[Vector2(2060, 2130), Vector2(2210, 2152), Vector2(2344, 2164)],
]
const BROOK_LANES := [
	[Vector2(2486, 1702), Vector2(2600, 1716), Vector2(2730, 1745), Vector2(2860, 1762), Vector2(2980, 1750), Vector2(3104, 1748)],
	[Vector2(3104, 1748), Vector2(3104, 1600), Vector2(3150, 1584), Vector2(3270, 1584)],     # up the ramp to the observatory
	[Vector2(2730, 1745), Vector2(2704, 1850), Vector2(2650, 1940), Vector2(2610, 1990)],       # down to the boathouse
	[Vector2(2472, 2162), Vector2(2540, 2124), Vector2(2588, 2050), Vector2(2610, 1990)],       # the ford to the boathouse
	[Vector2(2860, 1762), Vector2(2970, 1892), Vector2(3090, 2020), Vector2(3160, 2086)],       # the woodland path to the stones
]

func lane_line(pts: Array, rad: float) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var st: int = int(a.distance_to(b) / 10.0) + 1
		for k in st + 1:
			var p: Vector2 = a.lerp(b, float(k) / float(st))
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)) + dy)
					var cc := Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)
					if p.distance_to(cc) <= rad and not in_water(cc): lane_cells[cell] = true

var paved := {}
func lx_roads() -> void:
	land_init()
	for ln in FARM_LANES: lane_line(ln, 30.0)
	for ln in VILLAGE_LANES: lane_line(ln, 32.0)
	for ln in BROOK_LANES: lane_line(ln, 30.0)
	# the village's high street is paved: gate to the square, round the well and on south to the town gate
	paved.clear()
	var main := [["gate", "plaza"], ["plaza", "board"], ["board", "wellW"], ["wellW", "wellS"], ["wellS", "wellE"], ["wellS", "south"], ["sC", "south"]]
	for e in main:
		var a: Vector2 = NODES[e[0]]
		var b: Vector2 = NODES[e[1]]
		var st: int = int(a.distance_to(b) / 10.0) + 1
		for k in st + 1:
			var p: Vector2 = a.lerp(b, float(k) / float(st))
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)) + dy)
					if p.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= 40.0: paved[cell] = true
	for pl in [[Vector2(1280, 1850), 128.0], [Vector2(1180, 1720), 92.0]]:
		var c0: Vector2 = pl[0]
		for dx in range(-5, 6):
			for dy in range(-5, 6):
				var cell := Vector2i(int(floor(c0.x / 32.0)) + dx, int(floor(c0.y / 32.0)) + dy)
				if c0.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= float(pl[1]): paved[cell] = true
	for cell in paved.keys():
		if not road_cells.has(cell) and not lane_cells.has(cell): road_cells[cell] = true
	build_fringe()

func lx_main_edge(e: Array) -> bool:
	return String(e[0]) in ["gate", "plaza", "board", "wellW", "wellS", "wellE", "south", "sC"] and String(e[1]) in ["plaza", "board", "wellW", "wellS", "wellE", "south", "door_m", "door_s"]

# ---------------------------------------------------------------- Brookside
const BROOKSIDE := Rect2(2470, 1360, 1000, 936)
const HILL := Rect2(3000, 1392, 460, 208)       # the observatory's plateau
const HILL_FACE_Y := 1600.0                     # the cliff face runs from here down 4 tiles
const HILL_RAMP_X := 3072.0                     # the ramp gap is two tiles wide from here
const OBS_AT := Vector2(3270, 1560)             # the observatory dome (bottom-centre)
const OBS_DOOR := Vector2(3270, 1590)
const OBS_SCOPE := Vector2(3150, 1500)
const STONES_C := Vector2(3240, 2120)
const BOATHOUSE := Vector2(2640, 1960)
const DOCK := Vector2(2512, 2030)

func stone_ring() -> Array:
	var out: Array = []
	for k in 8:
		var a: float = float(k) / 8.0 * TAU + 0.35
		# leave the north-west open where the woodland path comes in
		if absf(wrapf(a - (PI * 1.22), -PI, PI)) < 0.42: continue
		out.append(STONES_C + Vector2(cos(a) * 104.0, sin(a) * 64.0))
	return out

# deliberate groves (not scatter): [position, piece, scale]
const GROVES := [
	# Brookside: oaks framing the meadow, birches along the river, a pine stand behind the boathouse
	[Vector2(2560, 1460), "a11_birch", 1.0], [Vector2(2610, 1560), "a11_birch", 0.9], [Vector2(2520, 1830), "a11_birch", 0.95],
	[Vector2(2800, 1520), "a11_oak", 1.05], [Vector2(2930, 1600), "cl_oak1", 0.9], [Vector2(2700, 1600), "cl_pineT", 0.9],
	[Vector2(2860, 2010), "a11_oak", 1.0], [Vector2(3010, 2160), "cl_oak3", 0.95], [Vector2(2760, 2150), "cl_pineM", 0.9],
	[Vector2(2690, 2230), "cl_pineS", 0.95], [Vector2(2560, 2250), "cl_pineU", 0.9], [Vector2(2830, 2250), "cl_oak4", 0.9],
	[Vector2(3380, 1840), "a11_oak", 1.1], [Vector2(3300, 1920), "cl_pineT", 0.95], [Vector2(3420, 2000), "cl_pineM", 0.9],
	[Vector2(3080, 2210), "cl_pineS", 0.95], [Vector2(3390, 2230), "cl_oak1", 0.95], [Vector2(3160, 1880), "cl_oak2", 0.9],
	[Vector2(2960, 1420), "cl_pineU", 0.9], [Vector2(3000, 1460), "cl_pineT", 0.85], [Vector2(2985, 1560), "a11_pine", 0.9],
	# the village's east bank: a pair of willows-by-the-water
	[Vector2(2300, 1560), "a11_birch", 0.95], [Vector2(2296, 2010), "a11_birch", 0.9],
	# the square's shade tree, where the second fountain used to crowd the well
	[Vector2(1472, 1806), "a11_oak", 1.0],
	# the village green along the south wall
	[Vector2(600, 2250), "a11_oak", 1.0], [Vector2(1560, 2252), "a11_oak", 1.05], [Vector2(1960, 2250), "cl_oak1", 0.95],
	# the farm: a shade tree by the duck pond, and the bare south-east corner gets a copse
	[Vector2(1880, 1060), "a11_oak", 0.95], [Vector2(1620, 1250), "cl_pineT", 0.85], [Vector2(1520, 1262), "cl_oak3", 0.85],
]

func lx_forage_zones() -> Array:
	return [Rect2(2600, 1790, 460, 300), Rect2(2500, 1400, 420, 160), Rect2(3100, 1990, 300, 220)]

func lx_tree_ok(v: Vector2) -> bool:
	if v.y >= BAND_Y0 and v.x > 2260.0: return false
	if in_water(v) or (v.y >= BAND_Y0 and river_d(v) < 40.0): return false
	return duck_d(v) > 30.0

func lx_solids() -> Array:
	var s: Array = []
	# the hill's cliff face, open at the ramp; its west shoulder is boulders and trees
	s.append(Rect2(HILL.position.x, HILL_FACE_Y, HILL_RAMP_X - HILL.position.x, 120))
	s.append(Rect2(HILL_RAMP_X + 64.0, HILL_FACE_Y, HILL.end.x - HILL_RAMP_X - 64.0, 120))
	s.append(Rect2(HILL.position.x - 40.0, HILL.position.y, 44, HILL_FACE_Y - HILL.position.y + 20.0))
	# the observatory, the boathouse
	s.append(Rect2(OBS_AT.x - 64.0, OBS_AT.y - 70.0, 128, 64))
	s.append(Rect2(BOATHOUSE.x - 80.0, BOATHOUSE.y - 70.0, 160, 64))
	# the waterfall's rock lip
	s.append(Rect2(2286, FALLS_TOP - 10.0, 220, 100))
	return s

func lx_rounds() -> Array:
	var r: Array = []
	for g in GROVES: r.append([Vector2(g[0]) + Vector2(0, -6), 15.0])
	for tt in TEMPLE_TREES: r.append([Vector2(tt[0]) + Vector2(0, -6), 15.0])
	for fr in fringe:
		if bool(fr[3]): r.append([Vector2(fr[0]) + Vector2(0, -6), 14.0])
	for st in stone_ring(): r.append([st + Vector2(0, -6), 13.0])
	r.append([OBS_SCOPE + Vector2(0, -6), 14.0])
	return r

func lx_blocked(p: Vector2) -> bool:
	if in_water(p): return true
	if in_cinder(p) and p.y < 3360.0:
		if p.x < cin_x0(p.y) - 6.0 or p.x > cin_x1(p.y) + 6.0: return true
		for lp in lava_pools():
			var e: Vector2 = (p - Vector2(lp[0])) / Vector2(lp[1])
			if e.length() < 1.0: return true
		for mp in MARSH:
			var e2: Vector2 = (p - Vector2(mp[0])) / Vector2(mp[1])
			if e2.length() < 1.0: return true
	return false

# ---------------------------------------------------------------- targets
func lx_targets(list: Array, pp: Vector2) -> void:
	# fishing from the river bank and the duck pond's
	var rd: float = river_d(pp) if pp.y >= BAND_Y0 else 999.0
	if rd > -2.0 and rd < 40.0 and not BRIDGE.grow(8).has_point(pp):
		list.append({"id": "lx:fish", "pos": pp + Vector2(0, -4), "r": 30.0, "label": "Fish the river"})
	elif pp.y < BAND_Y0 and duck_d(pp) > -2.0 and duck_d(pp) < 40.0:
		list.append({"id": "lx:fish", "pos": pp + Vector2(0, -4), "r": 30.0, "label": "Fish the duck pond"})
	if pp.x > 2470.0 and pp.y >= BAND_Y0:
		if not G.flag_get("brookside_found"):
			G.s.flags["brookside_found"] = true
			toast("Brookside", 2.5)
		var oopen: bool = St.status("obs") == "done" or (St.status("obs") == "active" and St.stage_i("obs") >= 3)
		list.append({"id": "lx:obs", "pos": OBS_DOOR, "r": 64.0, "label": "Go into Fenn's observatory" if oopen else "Fenn's observatory (locked)"})
		list.append({"id": "lx:scope", "pos": OBS_SCOPE + Vector2(0, 30), "r": 56.0, "label": "Look through the old telescope"})
		list.append({"id": "lx:stones", "pos": STONES_C, "r": 70.0, "label": "The standing stones"})
		list.append({"id": "lx:boathouse", "pos": BOATHOUSE + Vector2(0, 24), "r": 70.0, "label": "The old boathouse"})

func lx_interact(id: String) -> bool:
	match id:
		"lx:fish":
			start_fish(false)
			fs["river"] = true
			return true
		"lx:obs":
			if St.status("obs") == "done" or (St.status("obs") == "active" and St.stage_i("obs") >= 3):
				enter_room("observatory"); return true
			say_lines([{"who": "", "text": "A dome of white plates, half lost in ivy, on the only hill in the valley. The door is locked."},
				{"who": "", "text": "Someone has chalked a star map across it, careful and small. It's Fenn's hand: you'd know those sevens anywhere."}])
			G.s.flags["obs_seen"] = true
			return true
		"lx:scope":
			var night: bool = float(G.s.time) >= 20.0 or float(G.s.time) < 4.0
			if night:
				say_lines([{"who": "", "text": "You put your eye to the old brass. The sky leaps closer: more stars than you knew were up there, and a smudge of light that isn't a star at all."},
					{"who": "", "text": "Whoever set this telescope here aimed it at that smudge, and never moved it again."}])
			else:
				say_lines([{"who": "", "text": "In daylight the old telescope shows you the far side of the valley in startling detail, including a crow that seems personally offended to be watched."}])
			return true
		"lx:stones":
			if not G.flag_get("stones_found"):
				G.s.flags["stones_found"] = true
				say_lines([{"who": "", "text": "Seven grey stones, taller than you, in a ring nobody tends. The grass inside it is shorter, and the mushrooms grow in a perfect circle."},
					{"who": "", "text": "Your ears pop as you step in. When you step out again, the birds have started up."}])
			else:
				toast("The stones are quiet. The mushroom ring has grown a little wider.", 2.5)
			return true
		"lx:boathouse":
			say_lines([{"who": "", "text": "A boathouse with its doors nailed shut and its jetty half in the river. Initials are carved by the latch: T.B., and a date too worn to read."},
				{"who": "", "text": "Through a gap in the boards you can see the shape of a boat under a sheet."}])
			G.s.flags["boathouse_seen"] = true
			return true
	return false

# ---------------------------------------------------------------- drawing: water
func _strip_normals(pts: PackedVector2Array) -> PackedVector2Array:
	var ns := PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, n - 1)]
		ns.append((b - a).normalized().orthogonal())
	return ns

# one band of the river between scale k0 and k1 of the half-width (k0 = -1, k1 = 1 is the full width)
func _river_band(vis: Rect2, ns: PackedVector2Array, add: float, col: Color, tex: bool = false, flow: float = 0.0) -> void:
	for i in river_pts.size() - 1:
		var a: Vector2 = river_pts[i]
		var b: Vector2 = river_pts[i + 1]
		if not vis.grow(120).has_point(a) and not vis.grow(120).has_point(b): continue
		var ha: float = river_hw[i] + add
		var hb: float = river_hw[i + 1] + add
		var q := PackedVector2Array([a + ns[i] * ha, b + ns[i + 1] * hb, b - ns[i + 1] * hb, a - ns[i] * ha])
		if tex and water_tex != null:
			var uv := PackedVector2Array()
			for v in q: uv.append(Vector2(v.x / 80.0, v.y / 80.0 - flow))
			draw_polygon(q, PackedColorArray([col, col, col, col]), uv, water_tex)
		else:
			draw_colored_polygon(q, col)

func _ellipse(c: Vector2, r: Vector2, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a: float = float(k) / float(n) * TAU
		# a little wobble so no pond is a perfect oval
		var w: float = 1.0 + 0.06 * sin(a * 3.0 + c.x * 0.01) + 0.04 * sin(a * 5.0 + c.y * 0.02)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y) * w)
	return pts

func draw_pool(c: Vector2, r: Vector2, murky: bool = false) -> void:
	var tm := float(Time.get_ticks_msec()) / 1000.0
	var winter: bool = G.season() == 3
	draw_colored_polygon(_ellipse(c, r + Vector2(12, 9)), Color(0.34, 0.29, 0.19))
	draw_colored_polygon(_ellipse(c, r + Vector2(5, 4)), Color(0.50, 0.44, 0.31))
	draw_colored_polygon(_ellipse(c, r), Color(0.20, 0.27, 0.18) if murky else Color(0.15, 0.33, 0.40))
	if water_tex != null:
		var q := _ellipse(c, r - Vector2(3, 3))
		var uv := PackedVector2Array()
		for v in q: uv.append(v / 80.0 + Vector2(tm * 0.01, 0))
		var tc := Color(0.62, 0.68, 0.42, 0.75) if murky else Color(1, 1, 1, 0.85)
		var cols := PackedColorArray()
		for v in q: cols.append(tc)
		draw_polygon(q, cols, uv, water_tex)
	if winter:
		draw_colored_polygon(_ellipse(c, r), Color(0.86, 0.92, 0.98, 0.72))
		return
	for i in 4:
		var rp := c + Vector2(cos(float(i) * 1.9 + c.x) * r.x * 0.5, sin(float(i) * 2.6 + c.y) * r.y * 0.5)
		var ph: float = fposmod(tm * 0.5 + float(i) * 0.31, 1.0)
		draw_arc(rp, 4.0 + ph * 12.0, 0, TAU, 14, Color(1, 1, 1, 0.22 * (1.0 - ph)), 1.2)

func draw_river(vis: Rect2) -> void:
	land_init()
	if not RIVER_BOX.grow(80).intersects(vis): return
	var tm := float(Time.get_ticks_msec()) / 1000.0
	var ns := _strip_normals(river_pts)
	var winter: bool = G.season() == 3
	_river_band(vis, ns, 13.0, Color(0.33, 0.28, 0.18))            # earth bank
	_river_band(vis, ns, 6.0, Color(0.52, 0.46, 0.33))             # wet sand and shingle
	_river_band(vis, ns, 0.0, Color(0.14, 0.31, 0.38))             # deep water
	_river_band(vis, ns, -3.0, Color(1, 1, 1, 0.9), true, tm * 0.12)   # the moving surface
	_river_band(vis, ns, -0.5 * 26.0, Color(0.05, 0.18, 0.24, 0.25))   # darker channel down the middle
	if winter:
		_river_band(vis, ns, 0.0, Color(0.86, 0.92, 0.98, 0.70))
		_river_band(vis, ns, -10.0, Color(0.70, 0.82, 0.92, 0.35))
	else:
		# light catching the current: short dashes drifting downstream, denser where it's narrow
		for i in range(1, river_pts.size() - 1, 2):
			var a: Vector2 = river_pts[i]
			if not vis.grow(40).has_point(a): continue
			var dir: Vector2 = (river_pts[i + 1] - river_pts[i - 1]).normalized()
			var ph: float = fposmod(tm * (0.55 + 18.0 / river_hw[i]) + float(i) * 0.173, 1.0)
			var off: float = (hash_f(i, 3) - 0.5) * river_hw[i] * 1.3
			var p0: Vector2 = a + ns[i] * off + dir * (ph * 24.0)
			draw_line(p0, p0 + dir * 9.0, Color(0.88, 0.97, 1.0, 0.55 * sin(ph * PI)), 2.0)
	draw_falls(vis, tm)
	draw_bridge(vis)
	# the ford: flat stones, with the current breaking round them
	for s in FORD:
		if not vis.grow(60).has_point(s): continue
		if not winter: draw_arc(s + Vector2(0, 4), 22.0, 0.2, PI - 0.2, 12, Color(1, 1, 1, 0.35), 2.0)
		Art.piece(self, ["e2_rock1", "e2_rock3", "e2_rock2", "e2_rock1"][FORD.find(s) % 4], s + Vector2(0, 10), 1.35, Color(0.92, 0.9, 0.86))

func draw_falls(vis: Rect2, tm: float) -> void:
	var c: Vector2 = RIVER[0][0]
	if not vis.grow(160).has_point(Vector2(c.x, FALLS_FOOT)): return
	var winter: bool = G.season() == 3
	# the rock lip: the same cliff tiles as the farm terrace, three courses tall
	var x0: float = 2286.0
	for tx in 7:
		var px: float = x0 + float(tx) * 32.0
		for r in 3:
			var nm := "cfM%d_%d" % [r, tx % 4]
			if tx == 0: nm = "cfL%d" % r
			elif tx == 6: nm = "cfR%d" % r
			Art.piece_tl(self, nm, Vector2(px, FALLS_TOP + float(r) * 32.0), Vector2(32, 32))
	# the falling water: bright streaks sliding down a darker sheet
	var fx0: float = c.x - 26.0
	var fw: float = 52.0
	var top: float = FALLS_TOP - 6.0
	var h: float = FALLS_FOOT - top
	draw_rect(Rect2(fx0, top, fw, h), Color(0.78, 0.88, 0.95, 0.9) if winter else Color(0.30, 0.55, 0.66, 0.95))
	if not winter:
		for k in 9:
			var sx: float = fx0 + 3.0 + float(k) * (fw - 6.0) / 8.0
			var ph: float = fposmod(tm * 1.6 + hash_f(k, 9), 1.0)
			var sy: float = top + ph * h
			draw_rect(Rect2(sx, sy - 10.0, 2.0, 18.0), Color(0.92, 0.98, 1.0, 0.7))
			draw_rect(Rect2(sx + 2.0, top + fposmod(ph + 0.5, 1.0) * h - 6.0, 1.0, 10.0), Color(0.8, 0.92, 1.0, 0.5))
		# white water where it lands, and mist
		for k in 10:
			var ph2: float = fposmod(tm * 0.8 + float(k) * 0.1, 1.0)
			var mp := Vector2(c.x + (hash_f(k, 4) - 0.5) * 80.0, FALLS_FOOT + 6.0 - ph2 * 26.0)
			draw_circle(mp, 6.0 + ph2 * 10.0, Color(1, 1, 1, 0.35 * (1.0 - ph2)))
	else:
		# icicles hanging off the lip
		for k in 8:
			var ix: float = fx0 - 10.0 + float(k) * 9.0
			draw_colored_polygon(PackedVector2Array([Vector2(ix, top), Vector2(ix + 6.0, top), Vector2(ix + 3.0, top + 14.0 + hash_f(k, 2) * 18.0)]), Color(0.9, 0.96, 1.0, 0.9))

func draw_bridge(vis: Rect2) -> void:
	if not vis.grow(60).intersects(BRIDGE): return
	# a timber footbridge: shadow on the water, cross-planked deck, a post-and-rail fence each side
	draw_rect(Rect2(BRIDGE.position.x + 8.0, BRIDGE.end.y, BRIDGE.size.x - 16.0, 14.0), Color(0, 0, 0, 0.30))
	draw_rect(Rect2(BRIDGE.position.x - 2.0, BRIDGE.position.y - 2.0, BRIDGE.size.x + 4.0, BRIDGE.size.y + 6.0), Color(0.26, 0.17, 0.10))
	var tx := BRIDGE.position.x
	while tx < BRIDGE.end.x:
		var ty := BRIDGE.position.y
		while ty < BRIDGE.end.y:
			Art.piece_tl(self, "ci_plank", Vector2(tx, ty), Vector2(minf(32.0, BRIDGE.end.x - tx), minf(32.0, BRIDGE.end.y - ty)), Color(1.0, 0.9, 0.76))
			ty += 32.0
		tx += 32.0
	# the north rail (the south one is drawn in front of you, in the y-sort)
	low_rail(BRIDGE.position.y + 2.0)

# a knee-high post-and-rail along one side of the bridge
func low_rail(y: float) -> void:
	var n: int = int(BRIDGE.size.x / 38.0)
	var st: float = (BRIDGE.size.x - 8.0) / float(n)
	for i in n + 1:
		var x: float = BRIDGE.position.x + 4.0 + st * float(i)
		if i < n: Art.piece_tl(self, "fp_rail", Vector2(x + 4.0, y - 20.0), Vector2(st - 8.0, 24), Color(0.92, 0.82, 0.7))
		Art.piece_tl(self, "fp_post", Vector2(x - 5.0, y - 22.0), Vector2(10, 28), Color(0.92, 0.82, 0.7))

func draw_paving(vis: Rect2) -> void:
	var tx0: int = int(floor(vis.position.x / 32.0))
	var ty0: int = int(floor(vis.position.y / 32.0))
	for tx in range(tx0, tx0 + 46):
		for ty in range(ty0, ty0 + 29):
			var cell := Vector2i(tx, ty)
			if not paved.has(cell): continue
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var hv: float = hash_f(tx, ty)
			_tile_tint("cl_cobble", at, Color(0.96, 0.9, 0.82).darkened(hv * 0.08))
			dirt_edges(cell, at, hv)

# ---------------------------------------------------------------- drawing: the ground layer
func lx_ground(vis: Rect2) -> void:
	land_init()
	var ar: String = area_of(P.pos)
	if ar == "farm":
		if vis.grow(140).has_point(DUCK_POND): draw_duck_pond()
		return
	if ar != "village": return
	draw_paving(vis)
	draw_river(vis)
	if BROOKSIDE.grow(100).intersects(vis): draw_brookside_ground(vis)

func draw_duck_pond() -> void:
	draw_pool(DUCK_POND, DUCK_POND_R)
	if G.season() != 3:
		Art.piece(self, "a13_pad0", DUCK_POND + Vector2(-30, 8), 0.8)
		Art.piece(self, "a13_pad1", DUCK_POND + Vector2(34, -6), 0.7)

func draw_brookside_ground(vis: Rect2) -> void:
	var se: int = G.season()
	# the plateau sits a shade lighter, catching more sun
	draw_rect(Rect2(HILL.position.x, HILL.position.y, HILL.size.x, HILL_FACE_Y - HILL.position.y), Color(1.0, 1.0, 0.85, 0.06))
	# the plateau's grass lip, then the cliff face below it with a ramp cut through
	for tx in int(HILL.size.x / 32.0):
		var lx: float = HILL.position.x + float(tx) * 32.0
		if lx >= HILL_RAMP_X and lx < HILL_RAMP_X + 64.0: continue
		Art.piece_tl(self, "cg%d" % (tx % 5), Vector2(lx, HILL_FACE_Y - 32.0), Vector2(32, 32))
	for tx in int(HILL.size.x / 32.0):
		var px: float = HILL.position.x + float(tx) * 32.0
		if px >= HILL_RAMP_X and px < HILL_RAMP_X + 64.0: continue
		for r in 4:
			var nm := "cfM%d_%d" % [r, tx % 4]
			if tx == 0 or px == HILL_RAMP_X + 64.0: nm = "cfL%d" % r
			elif px + 32.0 == HILL_RAMP_X or tx == int(HILL.size.x / 32.0) - 1: nm = "cfR%d" % r
			Art.piece_tl(self, nm, Vector2(px, HILL_FACE_Y + float(r) * 32.0), Vector2(32, 32))
	# wildflowers through the meadow (spring and summer), seedheads in autumn
	if se < 3:
		var mc := Vector2(2830, 1910)
		var tx0: int = int(floor(maxf(vis.position.x, 2520.0) / 32.0))
		var ty0: int = int(floor(maxf(vis.position.y, 1760.0) / 32.0))
		for tx in range(tx0, mini(tx0 + 46, int(3200.0 / 32.0))):
			for ty in range(ty0, mini(ty0 + 29, int(2100.0 / 32.0))):
				var p := Vector2(float(tx) * 32.0 + 16.0, float(ty) * 32.0 + 16.0)
				var e: float = ((p - mc) / Vector2(330, 170)).length()
				var k: float = hash_f(tx + 900, ty + 33)
				if e > 1.0 or k < 0.35 + e * 0.45 or is_dirt(Vector2i(tx, ty)): continue
				if se < 2: draw_bloom(p + Vector2(k * 10.0 - 5.0, 0), k, se)
				else: Art.piece(self, "cl_tuftb", p + Vector2(0, 10), 0.55, Color(1.0, 0.85, 0.6))
	# the mushroom ring inside the stones, and the worn grass of the ring
	draw_colored_polygon(_ellipse(STONES_C, Vector2(118, 74)), Color(0.0, 0.0, 0.0, 0.07))
	Art.piece(self, "a11_ring", STONES_C + Vector2(0, 22), 1.6)
	# lily pads on the plunge pool and the slow water by the boathouse
	if se != 3:
		for lp in [[Vector2(2350, 1460), "a13_pad0"], [Vector2(2440, 1474), "a13_pad1"], [Vector2(2470, 1930), "a13_pad0"], [Vector2(2400, 1980), "a13_pad1"]]:
			if vis.grow(60).has_point(lp[0]): Art.piece(self, lp[1], lp[0], 0.7)

# ---------------------------------------------------------------- drawing: the y-sorted set dressing
# [position, piece, scale, (optional tint)]: every one placed by hand
const FARM_DECO := [
	[Vector2(300, 640), "a12_bed0", 1.0], [Vector2(592, 604), "cl_bench", 0.9],
	[Vector2(508, 1112), "cr_barrels", 1.0], [Vector2(538, 1126), "cr_crate", 1.0], [Vector2(360, 1118), "cl_log", 1.4], [Vector2(376, 1126), "cl_log2", 1.3],
	[Vector2(118, 1046), "a12_hive0", 1.0], [Vector2(150, 1058), "a12_hive1", 1.0], [Vector2(182, 1046), "a12_hive2", 1.0],
	[Vector2(1722, 1154), "a13_reedL", 0.8], [Vector2(1864, 1210), "a13_reedS", 0.9], [Vector2(1738, 1226), "a13_reedS", 0.8],
	[Vector2(1640, 1210), "cl_bench", 0.9], [Vector2(1300, 812), "tf_lamp", 1.6], [Vector2(1846, 1124), "a13_basket", 0.9],
	[Vector2(1410, 560), "a11_flowers", 0.8], [Vector2(1650, 700), "a11_flowers", 0.7], [Vector2(1320, 690), "a11_fern2", 1.0],
]
# the Lost Temple: the forest is taking it back - saplings through the paving, ferns at the column feet,
# rubble where the walls came down (all well clear of the four circles)
const TEMPLE_TREES := [[Vector2(2200, 384), "cl_oak3", 0.8], [Vector2(3420, 600), "cl_pineT", 0.8], [Vector2(2650, 1214), "cl_oak1", 0.8], [Vector2(3264, 1232), "cl_pineS", 0.8]]
const TEMPLE_DECO := [
	[Vector2(2100, 762), "a11_fern", 1.2], [Vector2(2180, 944), "a11_fern2", 1.2], [Vector2(2880, 762), "a11_fern", 1.1], [Vector2(3220, 944), "a11_fern2", 1.2],
	[Vector2(2560, 424), "g_n_fibre2", 1.3], [Vector2(2760, 1184), "g_n_fibre2", 1.4], [Vector2(3380, 1120), "g_n_fibre2", 1.2],
	[Vector2(2560, 604), "dp_bones", 1.4, Color(0.78, 0.68, 0.82)], [Vector2(2830, 604), "dp_bones", 1.2, Color(0.78, 0.68, 0.82)], [Vector2(2660, 1004), "dp_bones", 1.3, Color(0.78, 0.68, 0.82)],
]
const VILLAGE_DECO := [
	[Vector2(1414, 1846), "cl_bench", 0.9], [Vector2(1530, 1846), "cl_bench", 0.9],
	[Vector2(760, 2270), "a12_bed0", 1.0], [Vector2(880, 2272), "a12_bed1", 1.0], [Vector2(1040, 2270), "a12_bed3", 1.0],
	[Vector2(1500, 2270), "a12_bed1", 1.0], [Vector2(1680, 2272), "a12_bed0", 1.0], [Vector2(1840, 2270), "a12_bed3", 1.0], [Vector2(2120, 2272), "a12_bed1", 1.0],
	[Vector2(1160, 2240), "cl_bench", 0.9], [Vector2(1400, 2240), "cl_bench", 0.9],
	[Vector2(2290, 1788), "cl_bench", 0.9], [Vector2(2210, 1690), "cl_lamp", 0.6], [Vector2(2330, 1650), "tf_sign2", 2.0],
	[Vector2(488, 1866), "a12_bed1", 1.0], [Vector2(484, 2098), "a12_bed0", 1.0], [Vector2(330, 2140), "cl_hedgeH", 1.0],
	[Vector2(2310, 2104), "a13_reedL", 0.8], [Vector2(2330, 1500), "a13_reedS", 0.9],
]
const BROOK_DECO := [
	[Vector2(3052, 1590), "tf_lamp", 2.0], [Vector2(3156, 1590), "tf_lamp", 2.0],
	[Vector2(3012, 1460), "cl_bigrock", 1.3], [Vector2(2996, 1540), "a11_boulder", 1.2], [Vector2(3020, 1610), "cl_bigrock2", 1.2],
	[Vector2(3396, 1566), "cl_bench", 0.9], [Vector2(3200, 1572), "a12_bed3", 0.9],
	[Vector2(2878, 1772), "a11_sign", 1.3], [Vector2(2490, 1880), "a13_reedL", 0.9], [Vector2(2366, 1612), "a13_reedS", 0.9],
	[Vector2(2560, 2054), "a11_log", 1.0], [Vector2(3100, 2050), "a11_fern", 1.2], [Vector2(3330, 2050), "a11_fern2", 1.2],
	[Vector2(2950, 1900), "a11_stump", 1.2], [Vector2(3130, 1970), "cm_mush2", 1.4], [Vector2(3340, 2190), "cm_mush6", 1.4],
	[Vector2(2690, 1430), "a11_bramble", 1.0], [Vector2(3320, 1780), "a11_bramble", 1.0],
]

func _deco(ds: Array, vis: Rect2, list: Array) -> void:
	for d in list:
		var p: Vector2 = d[0]
		if not vis.grow(160).has_point(p): continue
		ds.append({"y": p.y, "k": "ftree", "nm": String(d[1]), "p": p, "sc": float(d[2]), "mod": (d[3] if d.size() > 3 else Color.WHITE)})

func lx_ds(ds: Array, vis: Rect2) -> void:
	land_init()
	var ar: String = area_of(P.pos)
	for g in GROVES:
		var gp: Vector2 = g[0]
		if (gp.y >= BAND_Y0) != (ar == "village") or ar == "temple": continue
		if not vis.grow(200).has_point(gp): continue
		var sh: float = 0.92 + 0.08 * hash_f(int(gp.x), int(gp.y))
		ds.append({"y": gp.y, "k": "ftree", "nm": String(g[1]), "p": gp, "sc": float(g[2]), "mod": Color(sh, sh, sh)})
	for fr in fringe:
		var fp: Vector2 = fr[0]
		if (fp.y >= BAND_Y0) != (ar == "village") or ar == "temple" or not vis.grow(160).has_point(fp): continue
		var shf: float = 0.86 + 0.1 * hash_f(int(fp.x), int(fp.y) + 3)
		ds.append({"y": fp.y, "k": "ftree", "nm": String(fr[1]), "p": fp, "sc": float(fr[2]), "mod": Color(shf, shf, shf)})
	if ar == "farm":
		_deco(ds, vis, FARM_DECO)
		return
	if ar == "temple":
		_deco(ds, vis, TEMPLE_TREES)
		_deco(ds, vis, TEMPLE_DECO)
		return
	if ar != "village": return
	_deco(ds, vis, VILLAGE_DECO)
	if in_cinder(P.pos) or P.pos.y > 2200.0: _deco(ds, vis, CINDER_DECO)
	if not BROOKSIDE.grow(200).intersects(vis): return
	_deco(ds, vis, BROOK_DECO)
	# the bridge's south parapet sits in front of whoever's crossing
	if vis.grow(60).intersects(BRIDGE): ds.append({"y": BRIDGE.end.y + 2.0, "k": "lx", "w": "parapet"})
	ds.append({"y": OBS_AT.y, "k": "ftree", "nm": "ob_domedoor", "p": OBS_AT, "sc": 2.0, "mod": Color(0.96, 0.95, 0.9)})
	ds.append({"y": OBS_SCOPE.y, "k": "ftree", "nm": "ob_telemount", "p": OBS_SCOPE, "sc": 1.6, "mod": Color(0.95, 0.92, 0.86)})
	var ring: Array = stone_ring()
	for i in ring.size():
		ds.append({"y": Vector2(ring[i]).y, "k": "ftree", "nm": "g_n_pillar%d" % (i % 3), "p": ring[i], "sc": 3.0 + 0.4 * hash_f(i, 5), "mod": Color(0.66, 0.68, 0.58)})
	ds.append({"y": BOATHOUSE.y, "k": "ftree", "nm": "a10_diver", "p": BOATHOUSE, "sc": 1.0, "mod": Color(0.82, 0.8, 0.78)})
	ds.append({"y": DOCK.y - 70.0, "k": "ftree", "nm": "a12_dock", "p": DOCK, "sc": 0.8, "mod": Color(0.85, 0.82, 0.78)})
	if G.season() != 3: ds.append({"y": 2000.0, "k": "ftree", "nm": "a13_boat", "p": Vector2(2432, 2010), "sc": 0.9, "mod": Color.WHITE})

func lx_draw_ds(d: Dictionary, _f: Font) -> void:
	match String(d.get("w", "")):
		"parapet":
			low_rail(BRIDGE.end.y + 2.0)

# ---------------------------------------------------------------- the village's edges, now Brookside's
func lx_village_edges(vis: Rect2, ds: Array) -> void:
	draw_forest(Rect2(W - 72.0, BAND_Y0, 72, 2300.0 - BAND_Y0), vis, false, false, ds)
	draw_forest(Rect2(2370, 2300, W - 2370, 420), vis, false, false, ds)

# ---------------------------------------------------------------- the Cinder Stair
# The ravine walls wander instead of running ruler-straight, the floor mixes ash, basalt and scorch,
# the lava runs in proper channels into crusted pools, and the place has a story: a burnt-out camp
# by the fen mouth, dead trees, and the skull of something that died here long before the gate.
const MARSH := [[Vector2(796, 2436), Vector2(44, 22)], [Vector2(824, 2540), Vector2(34, 17)]]
const CINDER_DECO := [
	[Vector2(1086, 2414), "a11_tent", 1.2, Color(0.46, 0.38, 0.36)], [Vector2(1140, 2440), "a11_log", 1.0, Color(0.5, 0.42, 0.38)], [Vector2(1050, 2452), "cl_log1", 1.0, Color(0.45, 0.38, 0.34)],
	[Vector2(1600, 2420), "a11_web", 1.3, Color(0.5, 0.42, 0.42)], [Vector2(880, 2700), "a11_web", 1.2, Color(0.46, 0.4, 0.4)], [Vector2(1700, 2980), "a11_web", 1.2, Color(0.5, 0.42, 0.42)],
	[Vector2(980, 3236), "dp_pa51", 2.4, Color(0.86, 0.8, 0.74)],
	[Vector2(820, 2610), "cl_bigrock", 1.3, Color(0.55, 0.44, 0.42)], [Vector2(1520, 2560), "cl_bigrock2", 1.2, Color(0.55, 0.44, 0.42)], [Vector2(1200, 2780), "cl_rock2", 1.2, Color(0.52, 0.42, 0.4)],
	[Vector2(1730, 2780), "cl_bigrock", 1.4, Color(0.5, 0.4, 0.38)], [Vector2(860, 3110), "cl_bigrock2", 1.4, Color(0.5, 0.4, 0.38)], [Vector2(1620, 3260), "cl_rock2", 1.2, Color(0.52, 0.42, 0.4)],
	[Vector2(1340, 2990), "cc_rock2", 1.4, Color(0.6, 0.5, 0.48)], [Vector2(1100, 3000), "cc_rock4", 1.4, Color(0.6, 0.5, 0.48)],
	[Vector2(770, 2460), "a13_reedL", 0.9, Color(0.72, 0.7, 0.5)], [Vector2(850, 2420), "a13_reedS", 0.9, Color(0.72, 0.7, 0.5)], [Vector2(860, 2560), "a13_reedS", 0.9, Color(0.72, 0.7, 0.5)],
]

func cin_x0(y: float) -> float:
	return CIN_X0 + 14.0 + 74.0 * _vn(y / 210.0, 7)

func cin_x1(y: float) -> float:
	return CIN_X1 - 14.0 - 74.0 * _vn(y / 210.0, 19)

func lava_pools() -> Array:
	var out: Array = []
	for ln in LAVA: out.append([ln[ln.size() - 1], Vector2(36, 18)])
	return out

func lx_cinder(vis: Rect2) -> void:
	var r: Rect2 = Rect2(0, CINDER_Y0, W, H - CINDER_Y0).intersection(vis.grow(40))
	if r.size.y <= 0.0: return
	var tm: Texture2D = Art.tex("cl_mine.png")
	var tms := float(Time.get_ticks_msec())
	for ty in range(int(floor(r.position.y / 32.0)), int(ceil(r.end.y / 32.0))):
		var cy: float = float(ty) * 32.0 + 16.0
		var wl: float = cin_x0(cy)
		var wr: float = cin_x1(cy)
		for tx in range(int(floor(r.position.x / 32.0)), int(ceil(r.end.x / 32.0))):
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var c := at + Vector2(16, 16)
			var hv := hash_f(tx + 7, ty + 3)
			if c.x < wl - 16.0 or c.x > wr + 16.0 or c.y > 3360.0:
				if tm != null: draw_texture_rect_region(tm, Rect2(at, Vector2(32, 32)), Rect2(224 + 32 * (int(hv * 977.0) % 4), 352 + 32 * (int(hash_f(ty, tx) * 977.0) % 3), 32, 32), Color(0.58, 0.47, 0.45))
				continue
			# three grounds by broad noise: pale ash, dark basalt flags, and scorched earth
			var m: float = vnoise(float(tx) / 7.0 + 40.0, float(ty) / 7.0 + 9.0) + (hv - 0.5) * 0.16
			var rd := cinder_road_d(c)
			if m < 0.42: _tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(0.55, 0.49, 0.47))
			elif m < 0.68: _tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(0.44, 0.41, 0.44))
			else: _tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(0.40, 0.34, 0.32))
			if rd < 46.0:
				Art.piece_tl(self, "cl_cobble", at, Vector2(32, 32), Color(0.8, 0.7, 0.66))
			elif rd < 70.0:
				Art.piece_tl(self, "cl_cobble", at, Vector2(32, 32), Color(0.72, 0.62, 0.58, clampf((70.0 - rd) / 24.0, 0.0, 1.0) * 0.8))
				if hv < 0.2: Art.piece(self, "e2_rock%d" % (1 + int(hv * 100.0) % 3), c + Vector2(hv * 20.0 - 6.0, 12), 0.55, Color(0.62, 0.55, 0.52))
			elif hv > 0.94: Art.piece(self, "e2_rock%d" % (1 + int(hv * 1000.0) % 3), c + Vector2(0, 12), 0.6, Color(0.55, 0.48, 0.46))
		# the ravine's lip: a shadow along the foot of each wall, following its wander
		if cy < 3360.0:
			draw_rect(Rect2(wl - 18.0, float(ty) * 32.0, 10.0, 32.0), Color(0.12, 0.08, 0.07, 0.55))
			draw_rect(Rect2(wr + 8.0, float(ty) * 32.0, 10.0, 32.0), Color(0.12, 0.08, 0.07, 0.55))
	draw_rect(Rect2(CIN_X0, 3356, CIN_X1 - CIN_X0, 6), Color(0.15, 0.1, 0.09, 0.7))
	# the marsh at the fen's mouth
	for mp in MARSH:
		if vis.grow(80).has_point(mp[0]): draw_pool(mp[0], mp[1], true)
	# stone stair ledges across the road on the steep parts
	for i in CINDER_ROAD.size() - 1:
		var a: Vector2 = CINDER_ROAD[i]; var b: Vector2 = CINDER_ROAD[i + 1]
		var n := int(a.distance_to(b) / 44.0)
		var dir := (b - a).normalized()
		if absf(dir.y) < 0.75: continue
		for k in range(1, n):
			var q: Vector2 = a.lerp(b, float(k) / float(n))
			if not vis.grow(60).has_point(q): continue
			draw_line(q + Vector2(-40, 0), q + Vector2(40, 0), Color(0.2, 0.15, 0.14, 0.8), 4.0)
			draw_line(q + Vector2(-40, -3), q + Vector2(40, -3), Color(0.85, 0.76, 0.7, 0.55), 2.0)
	# lava: crusted channels with molten cores that pulse and flow, ending in pools
	var pulse := 0.75 + 0.25 * sin(tms / 420.0)
	for ln in LAVA:
		var pts: Array = ln
		if not vis.grow(160).has_point(pts[0]) and not vis.grow(160).has_point(pts[pts.size() - 1]): continue
		var pa := PackedVector2Array(pts)
		for pp in pts: draw_circle(pp, 40.0, Color(1.0, 0.4, 0.1, 0.06 * pulse))
		draw_polyline(pa, Color(0.20, 0.07, 0.04), 22.0, true)
		draw_polyline(pa, Color(0.55, 0.12, 0.03), 15.0, true)
		draw_polyline(pa, Color(1.0, 0.45 * pulse, 0.08), 9.0, true)
		draw_polyline(pa, Color(1.0, 0.86, 0.4, pulse), 3.0, true)
		# bright clots riding the current
		for k in 3:
			var ph: float = fposmod(tms / 2600.0 + float(k) / 3.0 + pts[0].x * 0.001, 1.0)
			var seg: int = mini(int(ph * float(pts.size() - 1)), pts.size() - 2)
			var lt: float = ph * float(pts.size() - 1) - float(seg)
			draw_circle(Vector2(pts[seg]).lerp(pts[seg + 1], lt), 3.5, Color(1.0, 0.95, 0.6, 0.9))
	for lp in lava_pools():
		if not vis.grow(100).has_point(lp[0]): continue
		var c0: Vector2 = lp[0]; var rr: Vector2 = lp[1]
		draw_colored_polygon(_ellipse(c0, rr + Vector2(10, 7)), Color(0.20, 0.07, 0.04))
		draw_colored_polygon(_ellipse(c0, rr), Color(0.85, 0.25 * pulse + 0.1, 0.05))
		draw_colored_polygon(_ellipse(c0 + Vector2(-4, -2), rr * 0.55), Color(1.0, 0.7, 0.25, 0.9))
		draw_circle(c0, rr.x * 1.6, Color(1.0, 0.45, 0.1, 0.08 * pulse))
	# braziers
	for bz in BRAZIERS:
		if not vis.grow(80).has_point(bz): continue
		Art.piece(self, "sw_pil", bz + Vector2(0, 8), 2.0)
		var fl := sin(tms / 90.0 + bz.x) * 2.0
		var bi2: int = BRAZIERS.find(bz)
		if G.braz_lit(bi2):
			var ec: Color = G.EL_COL[bi2]
			draw_circle(bz + Vector2(0, -60), 38.0, Color(ec.r, ec.g, ec.b, 0.16))
			draw_circle(bz + Vector2(0, -50 + fl * 0.3), 10.0, ec)
			draw_circle(bz + Vector2(0, -55 + fl), 6.0, ec.lightened(0.5))
		else:
			draw_circle(bz + Vector2(0, -48), 5.0, Color(0.35, 0.18, 0.12))
	# embers drift up out of the ravine
	for i in 30:
		var ph := fposmod(tms / 4200.0 + float(i) * 0.137, 1.0)
		var ex := CIN_X0 + fposmod(float(i) * 173.0 + sin(ph * 6.0 + float(i)) * 30.0, CIN_X1 - CIN_X0)
		var ey := 3340.0 - ph * 1100.0
		if vis.has_point(Vector2(ex, ey)): draw_circle(Vector2(ex, ey), 2.0, Color(1.0, 0.6, 0.2, 0.8 * (1.0 - ph)))
