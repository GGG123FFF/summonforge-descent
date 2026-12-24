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
const RIVER := [[Vector2(3384, 1933), 30.0], [Vector2(3388, 2118), 60.0], [Vector2(3368, 2254), 40.0], [Vector2(3388, 2404), 34.0],
	[Vector2(3404, 2511), 32.0], [Vector2(3438, 2690), 42.0], [Vector2(3426, 2922), 48.0], [Vector2(3390, 3137), 38.0],
	[Vector2(3394, 3333), 40.0], [Vector2(3422, 3590), 44.0],
	# v0.55: on under the wall, through the wood beside the Harbour Road, and out to sea at Lantern Quay
	[Vector2(3460, 3750), 40.0], [Vector2(3492, 3920), 42.0], [Vector2(3522, 4100), 46.0], [Vector2(3552, 4260), 54.0], [Vector2(3582, 4400), 70.0], [Vector2(3592, 4540), 90.0]]
const FALLS_TOP := 1915.0          # the rock lip the river spills over
const FALLS_FOOT := 2086.0         # where it hits the pool
const BRIDGE := Rect2(3326, 2491, 152, 48)     # the stone bridge on the Brookside lane: walkable over the water
const FORD := [Vector2(3356, 3344), Vector2(3386, 3329), Vector2(3416, 3340), Vector2(3444, 3333)]   # stepping stones
const FORD_R := 20.0
# the farm's duck pond, in the empty corner south of the paddocks
const DUCK_POND := Vector2(1792, 1182)
# v0.58: Tolly's fishing shack on the lawn east of Pond Green, with its chalkboard of where they're biting
const SHACK := Vector2(2560, 2800)
const DUCK_POND_R := Vector2(80, 44)
# v0.56: the bigger farm's east field has its own pond, fed off the hill, with reeds and pads
const EAST_POND := Vector2(2380, 1150)
const EAST_POND_R := Vector2(150, 78)

# v3.0: the same river before it gets to the village: off the mountain in the farm's north-east, down past the East Bank and
# out under the wall. (It keeps its own points, so everything about the village's river is as it was)
const UP := [[Vector2(3372, 372), 26.0], [Vector2(3376, 500), 54.0], [Vector2(3350, 640), 38.0], [Vector2(3352, 800), 34.0], [Vector2(3392, 980), 38.0], [Vector2(3436, 1160), 48.0],
	[Vector2(3410, 1330), 38.0], [Vector2(3366, 1504), 35.0], [Vector2(3358, 1660), 38.0], [Vector2(3384, 1780), 32.0], [Vector2(3384, 1846), 30.0]]
const UP_BOX := Rect2(3240, 340, 300, 1520)
const LBRIDGE := Rect2(3418, 3904, 156, 48)     # v3.1: Low Street over to the Harbour Road
const LOWER_WAY := Rect2(3170, 3894, 460, 68)
const FBRIDGE := Rect2(3276, 776, 152, 48)      # on the temple road
const FFORD := [Vector2(3338, 1506), Vector2(3366, 1498), Vector2(3394, 1507)]      # and stepping stones on the south lane
const HAY := Vector2(4110, 1330)                # the East Bank's meadow
const HAY_R := Vector2(290, 190)
var up_pts := PackedVector2Array()
var up_hw := PackedFloat32Array()
var up_ns := PackedVector2Array()

var fringe: Array = []          # [pos, piece, scale, solid]: the ragged edge where each clearing meets the woods
var river_pts := PackedVector2Array()
var river_hw := PackedFloat32Array()
var water_tex: ImageTexture = null

func land_init() -> void:
	if not river_pts.is_empty(): return
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var lo: Array = _spline(RIVER); river_pts = lo[0]; river_hw = lo[1]
	var hi: Array = _spline(UP); up_pts = hi[0]; up_hw = hi[1]; up_ns = _strip_normals(up_pts)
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

# Catmull-Rom through the control points, a sample every ~12px: [points, half-widths]
func _spline(ctl: Array) -> Array:
	var pts := PackedVector2Array(); var hw := PackedFloat32Array(); var n: int = ctl.size()
	for i in n - 1:
		var p0: Vector2 = ctl[maxi(i - 1, 0)][0]
		var p1: Vector2 = ctl[i][0]
		var p2: Vector2 = ctl[i + 1][0]
		var p3: Vector2 = ctl[mini(i + 2, n - 1)][0]
		var w1: float = ctl[i][1]
		var w2: float = ctl[i + 1][1]
		var steps: int = maxi(2, int(p1.distance_to(p2) / 12.0))
		for s in steps:
			var t: float = float(s) / float(steps)
			var t2 := t * t
			var t3 := t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
			hw.append(lerpf(w1, w2, t * t * (3.0 - 2.0 * t)))
	pts.append(ctl[n - 1][0]); hw.append(ctl[n - 1][1])
	return [pts, hw]

const RIVER_BOX := Rect2(3200, 1864, 700, 2950)

# Where a clearing meets the forest the trees used to stop on a ruler line. Now a staggered row of
# trees steps out of the wood, with brambles and bushes between them, so every edge is ragged.
# Edge trees are solid; they only stand where nobody has any reason to walk.
const FRINGE_KEEP := [Vector2(230, 900), Vector2(240, 1140), TGATE_F, FARM_GATE, Vector2(306, 676), Vector2(140, 900),
	Vector2(180, 2154), Vector2(2808, 1150)]
func build_fringe() -> void:
	fringe.clear()
	var runs := [
		# [from, to, outward normal, side]: the farm's west, south and east edges, the village's west edge
		[Vector2(76, 380), Vector2(76, 1250), Vector2(-1, 0)],
		[Vector2(FARM_X1 - 24.0, 340), Vector2(FARM_X1 - 24.0, BAND_Y0 - 50.0), Vector2(1, 0)],
		[Vector2(76, 2011), Vector2(76, 3530), Vector2(-1, 0)],
		[Vector2(76, 3660), Vector2(76, 4370), Vector2(-1, 0)], [Vector2(3164, 3660), Vector2(3164, 3860), Vector2(1, 0)], [Vector2(3164, 4150), Vector2(3164, 4370), Vector2(1, 0)],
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
				fringe.append([p, "sh_bush", 0.62 + h2 * 0.24, false])
			else:
				fringe.append([p, "cl_tuft", 1.3 + h2 * 0.5, false])
	# the farm's south boundary: a laid hedge along the wall, open at the gate road
	var hx: float = 96.0
	var hi := 0
	while hx < FARM_X1 - 16.0:
		hi += 1
		var onroad := false
		for ox in [-60.0, -30.0, 0.0, 30.0, 60.0]:
			var hc := cell_of(Vector2(hx + 63.0 + ox, BAND_Y0 - 28.0))
			for dy in range(-1, 2):
				if lane_cells.has(hc + Vector2i(0, dy)) or road_cells.has(hc + Vector2i(0, dy)): onroad = true
		if onroad or absf(hx + 63.0 - GATE_X) < 150.0 or absf(hx + 63.0 - UP[UP.size() - 1][0].x) < 104.0: hx += 124.0; continue
		if hash_f(hi * 37 + 11, 404 + hi * 5) < 0.18:
			fringe.append([Vector2(hx + 63.0, BAND_Y0 - 20.0), ["cl_oak1", "cl_pineT", "cl_oak3"][hi % 3], 0.8, true])
		else:
			fringe.append([Vector2(hx + 63.0, BAND_Y0 - 14.0), "cl_hedgeH", 1.0, false])
		hx += 124.0

# signed distance to the river's edge: negative in the water
func river_d(p: Vector2) -> float:
	land_init()
	var up: bool = p.y < BAND_Y0
	if not (UP_BOX if up else RIVER_BOX).grow(40).has_point(p): return 999.0
	var pts: PackedVector2Array = up_pts if up else river_pts
	var hw: PackedFloat32Array = up_hw if up else river_hw
	var best := 1e9
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		if absf(a.y - p.y) > 420.0: continue
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d: float = p.distance_to(a + ab * t) - lerpf(hw[i], hw[i + 1], t)
		best = minf(best, d)
	return best

func on_ford(p: Vector2) -> bool:
	for s in (FFORD if p.y < BAND_Y0 else FORD):
		if p.distance_to(s) < FORD_R: return true
	return false

func on_bridge(p: Vector2, g: float = 0.0) -> bool: return BRIDGE.grow(g).has_point(p) or FBRIDGE.grow(g).has_point(p) or LBRIDGE.grow(g).has_point(p)

func duck_d(p: Vector2) -> float:
	var e: Vector2 = (p - DUCK_POND) / DUCK_POND_R
	var e2: Vector2 = (p - EAST_POND) / EAST_POND_R
	return minf((e.length() - 1.0) * DUCK_POND_R.y, (e2.length() - 1.0) * EAST_POND_R.y)

func in_water(p: Vector2) -> bool:
	if river_d(p) < 0.0 and not on_bridge(p) and not on_ford(p): return true
	return p.y < BAND_Y0 and duck_d(p) < 0.0

# ---------------------------------------------------------------- paths
# extra lanes, laid as ordinary dirt (lane_cells) so they get the same soft fringe as every road
const FARM_LANES := [
	# v0.60: the track out of the south-west corner to Thornwood
	[Vector2(416, 1205), Vector2(416, 1450), Vector2(396, 1472), Vector2(110, 1472)],
	# round the mill and up the paddocks' west side to the meadow, the greenhouse, the pasture gate and the temple gate
	[Vector2(1196, 1236), Vector2(1262, 1190), Vector2(1280, 1060), Vector2(1280, 900), Vector2(1300, 800), Vector2(1400, 770), Vector2(1520, 772), Vector2(1660, 786), Vector2(1800, 800), Vector2(2100, 812), Vector2(2420, 790), Vector2(2700, 800), Vector2(3000, 808), Vector2(3276, 800)],
	# v3.0: over the river, and on across the East Bank to the temple road
	[Vector2(3428, 800), Vector2(3660, 786), Vector2(3920, 812), Vector2(4200, 796), Vector2(4424, 800), Vector2(4800, 800)],
	# the river lane: off the cart track, below the east pond, and over the stepping stones to the East Bank
	[Vector2(2130, 1290), Vector2(2380, 1274), Vector2(2640, 1262), Vector2(2900, 1310), Vector2(3100, 1420), Vector2(3326, 1504)],
	[Vector2(3406, 1504), Vector2(3600, 1490), Vector2(3740, 1400), Vector2(3800, 1240), Vector2(3790, 1040), Vector2(3830, 800)],
	[Vector2(3796, 1180), Vector2(3680, 1176)],
	# v0.56: the south field lane, east from the gate road along the new fields to the wood
	[Vector2(1180, 1504), Vector2(1500, 1510), Vector2(1880, 1500), Vector2(2200, 1508), Vector2(2380, 1504)],
	# and a cart track up the east side from the temple lane to the south field lane
	[Vector2(2100, 812), Vector2(2140, 1100), Vector2(2120, 1500)],
	# from the paddock lane north to the foot of the pass, and across to the cart stop
	[Vector2(1300, 800), Vector2(1312, 660), Vector2(1312, 440), Vector2(1296, 400)],
	[Vector2(1290, 432), Vector2(1424, 440)],
	# the greenhouse's own step down to the lane
	[Vector2(1540, 640), Vector2(1528, 772)],
	# down to the duck pond's bank
	[Vector2(1660, 786), Vector2(1690, 900), Vector2(1712, 1060), Vector2(1736, 1128)],
]
const VILLAGE_LANES := [
	# v3.1: Low Street on to the river and the Harbour Road, and the walk round Founders' Green
	[Vector2(2900, 3936), Vector2(3200, 3932), Vector2(3418, 3928)], [Vector2(3574, 3928), Vector2(3626, 3928)],
	[Vector2(760, 3936), Vector2(760, 4080)], [Vector2(640, 4100), Vector2(880, 4100), Vector2(940, 4210), Vector2(880, 4310), Vector2(640, 4310), Vector2(580, 4210), Vector2(640, 4100)], [Vector2(940, 4210), Vector2(1280, 4210)],
	[Vector2(1476, 4024), Vector2(1476, 4270), Vector2(2470, 4270), Vector2(2470, 3950)], [Vector2(1476, 3950), Vector2(1476, 4060)],
	# east high street on over the bridge into Brookside
	[Vector2(2900, 2500), Vector2(3105, 2520), Vector2(3326, 2515)],
	# Garden Lane's east end down to the ford
	[Vector2(2900, 3170), Vector2(3124, 3300), Vector2(3336, 3340)],
	# down from the east high street to Tolly's shack
	[Vector2(2760, 2505), Vector2(2760, 2866), Vector2(2580, 2870)],
	# the path round Pond Green
	[Vector2(2010, 2730), Vector2(2080, 2860), Vector2(2260, 2870), Vector2(2320, 2740), Vector2(2240, 2600)],
]
const BROOK_LANES := [
	[Vector2(3487, 2515), Vector2(3662, 2540), Vector2(3861, 2592), Vector2(4061, 2622), Vector2(4245, 2601), Vector2(4436, 2597)],
	[Vector2(4436, 2597), Vector2(4436, 2333), Vector2(4448, 2266), Vector2(4560, 2258), Vector2(4640, 2290), Vector2(4691, 2284)],     # up the ramp to the observatory
	[Vector2(3861, 2592), Vector2(3868, 2760), Vector2(3858, 2940), Vector2(3800, 3040), Vector2(3677, 3036)],       # down to the boathouse
	[Vector2(3465, 3337), Vector2(3570, 3269), Vector2(3643, 3137), Vector2(3677, 3036)],       # the ford to the boathouse
	[Vector2(4061, 2622), Vector2(4230, 2854), Vector2(4414, 3083), Vector2(4522, 3201)],       # the woodland path to the stones
	[Vector2(4436, 2597), Vector2(4600, 2622), Vector2(4780, 2618), Vector2(4980, 2640)],       # the Salt Road, east out of the valley (v1.6)
]

func lane_line(pts: Array, rad0: float) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var st: int = int(a.distance_to(b) / 10.0) + 1
		var ab: Vector2 = (b - a).abs()
		var sl: float = minf(ab.x, ab.y) / maxf(1.0, maxf(ab.x, ab.y))
		var rad: float = rad0 + 9.0 * smoothstep(0.0, 0.04, sl) + 4.0 * smoothstep(0.1, 0.4, sl)      # a slanting lane's laid wider, or the soft edges eat it into islands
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
	lane_line(HARBOUR_ROAD, 44.0); lane_line([Vector2(3800, 4270), Vector2(3700, 4290)], 34.0); lane_line([Vector2(5200, 4290), Vector2(5330, 4330), Vector2(5330, 4380)], 30.0)
	# the village's high street is paved: gate to the square, round the well and on south to the town gate
	paved.clear()
	var main := [["gate", "nC"], ["nC", "plaza"], ["plaza", "board"], ["board", "wellW"], ["wellW", "wellS"], ["wellS", "wellE"], ["wellS", "south"], ["sC", "south"], ["south", "og"], ["og", "low"], ["low", "lowS"]]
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
	for pl in [[WELL, 150.0], [Vector2(1180, 2350), 92.0]]:
		var c0: Vector2 = pl[0]
		for dx in range(-5, 6):
			for dy in range(-5, 6):
				var cell := Vector2i(int(floor(c0.x / 32.0)) + dx, int(floor(c0.y / 32.0)) + dy)
				if c0.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= float(pl[1]): paved[cell] = true
	for gy in range(int(LOW_Y1 / 32.0) - 3, int(LOW_Y1 / 32.0) + 10):      # and out through the Cinder Gate
		for gx in range(39, 41): paved[Vector2i(gx, gy)] = true
	# v0.57: the Square is paved edge to edge
	for sx in range(int(SQUARE.position.x / 32.0), int(SQUARE.end.x / 32.0)):
		for sy in range(int(SQUARE.position.y / 32.0), int(SQUARE.end.y / 32.0)):
			paved[Vector2i(sx, sy)] = true
	for px in range(int(PROM.position.x / 32.0), int(PROM.end.x / 32.0)):
		for py in range(int(PROM.position.y / 32.0), int(PROM.end.y / 32.0)): paved[Vector2i(px, py)] = true
	for cell in paved.keys():
		if not road_cells.has(cell) and not lane_cells.has(cell): road_cells[cell] = true
	# a lane that's been paved over can leave one square of dirt sticking out beside the stone
	for gy in range(63, 105):
		for gx in range(34, 47):
			var c0 := Vector2i(gx, gy)
			if paved.has(c0) or not (road_cells.has(c0) or lane_cells.has(c0)): continue
			var bit: Array = [c0]; var stone: bool = false; var qi: int = 0
			while qi < bit.size() and bit.size() < 7:
				for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var c2: Vector2i = bit[qi] + q
					if paved.has(c2): stone = true
					elif (road_cells.has(c2) or lane_cells.has(c2)) and not bit.has(c2): bit.append(c2)
				qi += 1
			if stone and bit.size() < 5: for c3 in bit: road_cells.erase(c3); lane_cells.erase(c3)
	build_fringe()

func lx_main_edge(e: Array) -> bool:
	return String(e[0]) in ["gate", "nC", "plaza", "board", "wellW", "wellS", "wellE", "south", "sC", "og", "low"] and String(e[1]) in ["nC", "plaza", "board", "wellW", "wellS", "wellE", "south", "door_m", "door_s", "og", "low", "lowS"]

# ---------------------------------------------------------------- Brookside
const FBARN := Vector2(3660, 1130)             # the field barn, over the river
const FBARN_YARD := Rect2(3540, 940, 270, 290)
const BROOKSIDE := Rect2(3462, 1904, 1536, 1672)
const HILL := Rect2(4276, 1961, 707, 372)       # the observatory's plateau
const HILL_FACE_Y := 2333.0                     # the cliff face runs from here down 4 tiles
const HILL_RAMP_X := 4387.0                     # the ramp gap is two tiles wide from here
const OBS_AT := Vector2(4691, 2261)             # the observatory dome (bottom-centre)
# the hill's west side: a tumble of rock and scrub where you can't get up (piece, foot, size)
const HILL_WEST := [["cl_bigrock", Vector2(4262, 1998), 1.0], ["sh_bush", Vector2(4284, 2018), 0.8], ["cl_boulder", Vector2(4250, 2046), 1.15], ["cl_boulder", Vector2(4282, 2064), 0.8], ["sh_bush", Vector2(4252, 2084), 0.95], ["cl_bigrock", Vector2(4270, 2120), 1.1], ["sh_bush", Vector2(4246, 2132), 0.75], ["cl_boulder", Vector2(4256, 2168), 1.0],
	["cl_boulder", Vector2(4284, 2186), 1.15], ["sh_bush", Vector2(4252, 2206), 0.9], ["cl_bigrock", Vector2(4268, 2244), 1.1], ["cl_boulder", Vector2(4246, 2270), 0.85], ["sh_bush", Vector2(4278, 2284), 0.95], ["cl_boulder", Vector2(4254, 2318), 1.2]]
const QUAY_SCRUB := [Vector2(3668, 3676), Vector2(3658, 3724), Vector2(3674, 3768), Vector2(3664, 3812), Vector2(3688, 3856), Vector2(3682, 3900), Vector2(3712, 3938), Vector2(3752, 3958), Vector2(3796, 3966)]      # where the wood comes down to the Harbour Road
const OBS_DOOR := Vector2(4691, 2291)
const OBS_SCOPE := Vector2(4506, 2154)
const STONES_C := Vector2(4645, 3262)
const BOATHOUSE := Vector2(3723, 2976)
const DOCK := Vector2(3527, 3101)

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
	# v0.57: shade on the village lawns between the quarters
	[Vector2(1620, 2900), "a11_oak", 1.0], [Vector2(1770, 2990), "cl_oak1", 0.95], [Vector2(1880, 2830), "a11_birch", 0.95], [Vector2(2480, 2640), "a11_birch", 0.9], [Vector2(2836, 2880), "a11_oak", 1.0], [Vector2(2500, 2990), "cl_pineT", 0.9], [Vector2(380, 2960), "a11_oak", 1.0], [Vector2(960, 2980), "cl_oak1", 0.9], [Vector2(1800, 2290), "a11_birch", 0.9], [Vector2(2580, 2330), "cl_oak1", 1.0], [Vector2(2790, 2250), "a11_oak", 0.95], [Vector2(1080, 2960), "a11_birch", 0.85], [Vector2(2000, 3000), "cl_oak3", 0.9],
	# v0.56: more of the south-east wood, and an old wild orchard of apple, cherry and pear in the north-east field
	[Vector2(2784, 1704), "cl_pineS", 0.91], 
	[Vector2(2335, 1658), "cl_oak3", 1.02], [Vector2(2657, 1738), "cl_pineT", 1.08], 
	
	[Vector2(1962, 435), "cl_apple", 1.0], [Vector2(2047, 426), "cl_cherry", 1.0],
	[Vector2(2137, 431), "cl_pear", 1.0], [Vector2(2224, 424), "cl_apple", 1.0], [Vector2(1958, 522), "cl_cherry", 1.0], [Vector2(2047, 510), "cl_pear", 1.0],
	[Vector2(2141, 522), "cl_apple", 1.0], [Vector2(2226, 517), "cl_cherry", 1.0], [Vector2(1956, 597), "cl_pear", 1.0], [Vector2(2053, 608), "cl_apple", 1.0],
	[Vector2(2141, 604), "cl_cherry", 1.0], [Vector2(2230, 599), "cl_pear", 1.0],
	# v0.56 the bigger farm: a wood in the south-east corner, a copse under the mountain, a few oaks by the east pasture
	[Vector2(2792, 1582), "a11_birch", 1.01], [Vector2(2460, 1576), "a11_birch", 1.03], [Vector2(2357, 1604), "cl_pineT", 1.01], [Vector2(2689, 1450), "cl_oak3", 0.99],
	[Vector2(2433, 1405), "cl_oak1", 0.99], [Vector2(2532, 1641), "cl_oak1", 1.07], [Vector2(2572, 1438), "cl_oak1", 0.88],
	[Vector2(2587, 1601), "a11_birch", 1.02], [Vector2(2548, 1511), "cl_oak3", 0.97], [Vector2(2705, 1547), "a11_oak", 0.9], [Vector2(2380, 1465), "a11_oak", 1.08],
	[Vector2(2454, 1668), "cl_oak1", 1.03], [Vector2(2515, 1724), "cl_pineS", 1.01], [Vector2(2600, 1699), "cl_oak3", 1.05], [Vector2(2635, 1532), "cl_pineT", 1.08],
	[Vector2(2697, 1691), "cl_oak3", 1.01], [Vector2(2511, 1462), "a11_oak", 1.05], [Vector2(2751, 1502), "a11_birch", 0.99], [Vector2(2360, 1542), "a11_birch", 1.1],
	[Vector2(2730, 1622), "a11_birch", 1.02], [Vector2(2749, 1441), "a11_oak", 0.87], [Vector2(2643, 1659), "cl_oak1", 0.92],
	[Vector2(2374, 582), "cl_oak3", 0.9], [Vector2(2434, 499), "a11_oak", 1.1], [Vector2(2531, 408), "a11_birch", 0.94], [Vector2(2533, 537), "cl_oak1", 1.05],
	[Vector2(2463, 418), "cl_oak3", 1.08], [Vector2(2249, 458), "a11_birch", 1.0], [Vector2(2477, 576), "cl_oak3", 0.95], [Vector2(2320, 557), "cl_oak3", 1.05],
	[Vector2(2587, 389), "cl_pineT", 1.09], [Vector2(2323, 465), "cl_oak1", 1.01], [Vector2(2309, 388), "cl_oak1", 0.92], [Vector2(2365, 368), "cl_pineT", 1.1],
	[Vector2(2037, 1206), "a11_oak", 0.99], [Vector2(1941, 1221), "cl_pineT", 1.01], [Vector2(2070, 1120), "a11_oak", 1.04], [Vector2(1909, 1163), "cl_oak1", 1.01],
	[Vector2(1988, 1110), "a11_oak", 1.05], [Vector2(2095, 1188), "cl_oak3", 0.99],
	# v3.0 the river meadow and the East Bank: birches down the water, a copse under the mountain, a spinney in the far
	# corner, and one very old oak with a seat round it
	[Vector2(3262, 560), "a11_birch", 1.0], [Vector2(3472, 660), "a11_birch", 0.95], [Vector2(3300, 1080), "a11_birch", 0.95], [Vector2(3532, 1210), "a11_birch", 1.0], [Vector2(3292, 1300), "a11_birch", 0.9], [Vector2(3450, 1700), "a11_birch", 1.0], [Vector2(3286, 1720), "cl_oak1", 0.95],
	[Vector2(3700, 392), "cl_pineT", 1.05], [Vector2(3752, 440), "cl_pineM", 1.0], [Vector2(3806, 388), "cl_pineU", 1.05], [Vector2(3858, 452), "cl_pineS", 1.0], [Vector2(3912, 396), "cl_pineT", 1.0], [Vector2(3790, 506), "cl_oak3", 1.0], [Vector2(3690, 500), "a11_birch", 0.95], [Vector2(3968, 440), "cl_oak1", 1.0], [Vector2(4022, 388), "cl_pineM", 1.05],
	[Vector2(4180, 610), "a11_oak", 1.45],
	[Vector2(4390, 1420), "cl_oak3", 1.0], [Vector2(4420, 1500), "cl_pineT", 1.0], [Vector2(4360, 1560), "a11_birch", 1.0], [Vector2(4300, 1620), "cl_oak1", 1.0], [Vector2(4410, 1620), "cl_pineM", 1.05], [Vector2(4350, 1690), "cl_oak4", 0.95], [Vector2(4240, 1700), "cl_pineS", 1.0], [Vector2(4160, 1660), "a11_birch", 1.0], [Vector2(4420, 1730), "cl_oak3", 1.0], [Vector2(4110, 1740), "cl_oak1", 0.95],
	[Vector2(2960, 480), "a11_oak", 1.0], [Vector2(3080, 1640), "a11_oak", 1.0], [Vector2(2920, 1700), "cl_oak1", 0.95], [Vector2(3600, 1650), "cl_oak3", 1.0], [Vector2(3790, 1700), "cl_pineT", 1.0], [Vector2(4400, 1080), "cl_oak1", 1.0], [Vector2(4330, 480), "cl_pineU", 1.0], [Vector2(4400, 420), "cl_oak3", 1.0],
	# Brookside: oaks framing the meadow, birches along the river, a pine stand behind the boathouse
	[Vector2(3600, 2083), "a11_birch", 1.0], [Vector2(3677, 2261), "a11_birch", 0.9], [Vector2(3539, 2744), "a11_birch", 0.95],
	[Vector2(3969, 2190), "a11_oak", 1.05], [Vector2(4169, 2333), "cl_oak1", 0.9], [Vector2(3815, 2333), "cl_pineT", 0.9],
	[Vector2(4061, 3065), "a11_oak", 1.0], [Vector2(4291, 3333), "cl_oak3", 0.95], [Vector2(3907, 3315), "cl_pineM", 0.9],
	[Vector2(3800, 3458), "cl_pineS", 0.95], [Vector2(3600, 3494), "cl_pineU", 0.9], [Vector2(4015, 3494), "cl_oak4", 0.9],
	[Vector2(4850, 2880), "a11_oak", 1.1], [Vector2(4737, 2904), "cl_pineT", 0.95], [Vector2(4921, 3047), "cl_pineM", 0.9],
	[Vector2(4399, 3422), "cl_pineS", 0.95], [Vector2(4875, 3458), "cl_oak1", 0.95], [Vector2(4522, 2833), "cl_oak2", 0.9],
	[Vector2(4215, 2011), "cl_pineU", 0.9], [Vector2(4276, 2083), "cl_pineT", 0.85], [Vector2(4253, 2261), "a11_pine", 0.9],
	# v3.1 Lower Town's trees
	[Vector2(200, 3800), "a11_oak", 1.05], [Vector2(250, 4180), "cl_oak1", 1.0], [Vector2(360, 4330), "a11_oak", 1.1], [Vector2(440, 4120), "a11_birch", 1.0], [Vector2(1080, 4330), "cl_oak3", 1.0], [Vector2(1110, 4060), "a11_birch", 0.95], [Vector2(180, 4040), "cl_pineT", 1.0],
	[Vector2(2200, 3780), "a11_birch", 1.0], [Vector2(2700, 3820), "a11_oak", 1.1], [Vector2(3060, 3780), "cl_oak1", 1.0], [Vector2(3080, 4130), "cl_pineT", 1.0], [Vector2(2920, 4330), "a11_oak", 1.1], [Vector2(2720, 4080), "cl_apple", 1.0], [Vector2(2820, 4120), "cl_pear", 1.0], [Vector2(2740, 4350), "cl_cherry", 1.0], [Vector2(1440, 3780), "cl_oak3", 0.9],
	# the village's east bank: a pair of willows-by-the-water
	[Vector2(3292, 2261), "a11_birch", 0.95], [Vector2(3288, 3065), "a11_birch", 0.9],
	# the square's shade tree, where the second fountain used to crowd the well
	[Vector2(1731, 2701), "a11_oak", 1.0],
	# the village green along the south wall
	[Vector2(600, 3494), "a11_oak", 1.0], [Vector2(1897, 3497), "a11_oak", 1.05], [Vector2(2652, 3494), "cl_oak1", 0.95],
	# the farm: a shade tree by the duck pond, and the bare south-east corner gets a copse
	[Vector2(2808, 1060), "a11_oak", 0.95], [Vector2(1620, 1250), "cl_pineT", 0.85], [Vector2(1520, 1262), "cl_oak3", 0.85],
]

func lx_forage_zones() -> Array:
	return [Rect2(3662, 2672, 707, 536), Rect2(3508, 1975, 645, 286), Rect2(4510, 3116, 300, 220)]

func lx_tree_ok(v: Vector2) -> bool:
	if v.y >= BAND_Y0 and v.x > 3250.0: return false
	if in_water(v) or river_d(v) < 40.0 or FBARN_YARD.has_point(v) or Rect2(4200, 700, 280, 260).has_point(v) or ((v - HAY) / HAY_R).length() < 1.0: return false
	return duck_d(v) > 30.0

func lx_solids() -> Array:
	var s: Array = []
	s.append(Rect2(5000, BAND_Y1, W - 5000, 3576 - BAND_Y1))   # v0.56: the wood east of Brookside
	s.append(Rect2(LIFT.x - 66.0, LIFT.y - 128.0, 132.0, 114.0))   # the lift shaft
	s.append(Rect2(SHACK.x - 62.0, SHACK.y - 74.0, 124.0, 58.0))   # Tolly's shack
	# the hill's cliff face, open at the ramp; its west shoulder is boulders and trees
	s.append(Rect2(HILL.position.x, HILL_FACE_Y, HILL_RAMP_X - HILL.position.x, 120))
	s.append(Rect2(HILL_RAMP_X + 64.0, HILL_FACE_Y, HILL.end.x - HILL_RAMP_X - 64.0, 120))
	s.append(Rect2(HILL.position.x - 40.0, HILL.position.y, 44, HILL_FACE_Y - HILL.position.y + 20.0))
	# the observatory, the boathouse
	s.append(Rect2(OBS_AT.x - 64.0, OBS_AT.y - 70.0, 128, 64))
	s.append(Rect2(BOATHOUSE.x - 80.0, BOATHOUSE.y - 70.0, 160, 64))
	# the waterfalls' rock lips
	s.append(Rect2(3278, FALLS_TOP - 10.0, 220, 100)); s.append(Rect2(3260, 300, 228, 106))
	s.append(Rect2(FBARN.x - 76.0, FBARN.y - 74.0, 152, 68))
	return s

func lx_rounds() -> Array:
	var r: Array = []
	for g in GROVES: r.append([Vector2(g[0]) + Vector2(0, -6), 15.0])
	r.append_array(harbour_rounds())
	for fr in fringe:
		if bool(fr[3]): r.append([Vector2(fr[0]) + Vector2(0, -6), 14.0])
	for st in stone_ring(): r.append([st + Vector2(0, -6), 13.0])
	r.append([OBS_SCOPE + Vector2(0, -6), 14.0])
	return r

func lx_blocked(p: Vector2) -> bool:
	if in_water(p): return true
	if p.y >= 3576.0 and p.x >= HB_X0 and p.x < W: return not harbour_walk(p)
	if in_cinder(p) and p.y < CIN_END:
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
	var rd: float = river_d(pp)
	if rd > -2.0 and rd < 40.0 and not on_bridge(pp, 8.0):
		list.append({"id": "lx:fish", "pos": pp + Vector2(0, -4), "r": 30.0, "label": "Fish the river"})
	elif pp.y < BAND_Y0 and duck_d(pp) > -2.0 and duck_d(pp) < 40.0:
		list.append({"id": "lx:fish", "pos": pp + Vector2(0, -4), "r": 30.0, "label": "Fish the duck pond"})
	if pp.distance_to(SHACK) < 150.0: list.append({"id": "lx:shack", "pos": SHACK + Vector2(74, 30), "r": 46.0, "label": "Read Tolly's chalkboard"})
	if pp.distance_to(FBARN) < 150.0: list.append({"id": "lx:fbarn", "pos": FBARN + Vector2(10, 20), "r": 62.0, "label": "The field barn: chest and bin" if G.flag_get("fbarn") else "The field barn  (nailed shut)"})
	if pp.distance_to(OAK_SEAT) < 120.0: list.append({"id": "lx:oak", "pos": OAK_SEAT, "r": 56.0, "label": "Sit under the old oak"})
	harbour_targets(list, pp)
	if pp.x > 3462.0 and pp.x < W and pp.y >= BAND_Y0 and pp.y < 3576.0:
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
		"lx:shack":
			shack_board(); return true
		"lx:depth":
			depth_board(); return true
		"lx:lift":
			lift_menu(); return true
		"lx:fbarn":
			fbarn_menu(); return true
		"lx:oak":
			if int(G.s.get("oak_day", -1)) == int(G.s.day): toast("You've had your sit. The tree hasn't got anywhere to be, but you have.", 2.4); return true
			G.s["oak_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 15.0); Sfx.play("heal"); G.save()
			if G.flag_get("oak_sat"): toast("You sit until you've stopped thinking about the next thing. (+15 energy)", 3.0); return true
			G.set_flag("oak_sat")
			say_lines([{"who": "", "text": "You can see all of it from here. The river, the bridge, the smoke going up from your own chimney, very small."},
				{"who": "", "text": "Somebody's cut a line of little marks in the seat, a pair of boots to every ten years. The last pair's a good size smaller than yours. (+15 energy. Once a day.)"}]); return true
		"lx:warn":
			say_lines([{"who": "", "text": "A skull on red tin, and paint under it: NO LIGHT BELOW THE COURT. EAT FIRST. TELL SOMEONE."},
				{"who": "", "text": "Someone has scratched a line of tallies beneath. The last one isn't crossed off."}]); return true
		"lx:stash":
			chest_menu(); return true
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

# the field barn: open it up once and it's a second front on the farm's own chest and shipping bin, so the far end of a farm
# this size isn't a walk home with your arms full
const OAK_SEAT := Vector2(4180, 640)
const FBARN_GOLD := 400
const FBARN_STONE := 20
func fbarn_menu() -> void:
	if not G.flag_get("fbarn"):
		say_lines([{"who": "", "text": "A good red barn with its doors nailed shut. You look through the gap. A floor you could eat off, a chest, and a bin with the same carter's mark on it as yours."},
			{"who": "", "text": "Nobody gave up on this one. They locked it and meant to come back."}], func():
				open_menu("Open up the field barn?", [{"label": "Yes  (%dg and %d stone, for new hinges and a sill)" % [FBARN_GOLD, G.build_stone(FBARN_STONE)], "id": "y"}, {"label": "Not yet", "id": "n"}], func(c):
					if c == "y": fbarn_open()
					return false)
				menu_dy = 250.0)
		return
	open_menu("The field barn", [{"label": "Storage chest (%d/%d slots)" % [G.chest_used(), G.chest_cap()], "id": "chest"}, {"label": "Ship crops (%dg)" % G.crop_worth() if G.crop_total() > 0 else "Shipping bin  (nothing to ship)", "id": "bin"}, {"label": "Done", "id": "n"}], func(c):
		if c == "chest": call_deferred("chest_menu")
		elif c == "bin": interact({"id": "bin"})
		return false)

func fbarn_open() -> bool:
	if int(G.s.gold) < FBARN_GOLD or G.stone() < G.build_stone(FBARN_STONE): Sfx.play("cancel"); toast("You need %dg and %d stone." % [FBARN_GOLD, G.build_stone(FBARN_STONE)], 2.4); return false
	G.s.gold -= FBARN_GOLD; last_gold = int(G.s.gold); G.stone_take(G.build_stone(FBARN_STONE)); G.set_flag("fbarn"); chunk_rev += 1; shake(3.0); Sfx.play("fanfare", -4.0); fx_burst(FBARN + Vector2(0, -20), Color("e8c888"), 22, 120.0, 60.0); G.save()
	toast("The doors swing. Your chest and your bin, on this side of the river.", 3.6); return true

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
var _river_ns := PackedVector2Array()
# the river segments near the view, found once per draw rather than once per band
func _river_segs(vis: Rect2) -> PackedInt32Array:
	var g: Rect2 = vis.grow(120)
	var out := PackedInt32Array()
	for i in river_pts.size() - 1:
		if g.has_point(river_pts[i]) or g.has_point(river_pts[i + 1]): out.append(i)
	return out

func _river_band(segs: PackedInt32Array, ns: PackedVector2Array, add: float, col: Color, tex: bool = false, flow: float = 0.0) -> void:
	for i in segs:
		var a: Vector2 = river_pts[i]
		var b: Vector2 = river_pts[i + 1]
		var ha: float = river_hw[i] + add
		var hb: float = river_hw[i + 1] + add
		var q := PackedVector2Array([a + ns[i] * ha, b + ns[i + 1] * hb, b - ns[i + 1] * hb, a - ns[i] * ha])
		if tex and water_tex != null:
			var uv := PackedVector2Array()
			for v in q: uv.append(Vector2(v.x / 80.0, v.y / 80.0 - flow))
			cv.draw_polygon(q, PackedColorArray([col, col, col, col]), uv, water_tex)
		else:
			cv.draw_colored_polygon(q, col)

func _ellipse(c: Vector2, r: Vector2, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a: float = float(k) / float(n) * TAU
		# a little wobble so no pond is a perfect oval
		var w: float = 1.0 + 0.06 * sin(a * 3.0 + c.x * 0.01) + 0.04 * sin(a * 5.0 + c.y * 0.02)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y) * w)
	return pts

func draw_pool(c: Vector2, r: Vector2, murky: bool = false, mild: bool = false) -> void:
	var tm := float(Time.get_ticks_msec()) / 1000.0
	var winter: bool = G.season() == 3 and not mild      # sea water doesn't freeze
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
	var up: bool = vis.get_center().y < BAND_Y0 and area_of(P.pos) == "farm"
	if not (UP_BOX if up else RIVER_BOX).grow(80).intersects(vis): return
	var lo_pts := river_pts; var lo_hw := river_hw
	if up: river_pts = up_pts; river_hw = up_hw
	draw_river_run(vis, up)
	river_pts = lo_pts; river_hw = lo_hw

func draw_river_run(vis: Rect2, up: bool) -> void:
	var tm := float(Time.get_ticks_msec()) / 1000.0
	if not up and _river_ns.is_empty(): _river_ns = _strip_normals(river_pts)
	var ns: PackedVector2Array = up_ns if up else _river_ns
	var segs := _river_segs(vis)
	var winter: bool = G.season() == 3
	# the banks and the deep water never move: they are drawn into the ground chunks
	if gs():
		_river_band(segs, ns, 13.0, Color(0.33, 0.28, 0.18))            # earth bank
		_river_band(segs, ns, 6.0, Color(0.52, 0.46, 0.33))             # wet sand and shingle
		_river_band(segs, ns, 0.0, Color(0.14, 0.31, 0.38))             # deep water
	if chunk_pass: return
	_river_band(segs, ns, -3.0, Color(1, 1, 1, 0.9), true, tm * 0.12)   # the moving surface
	_river_band(segs, ns, -0.5 * 26.0, Color(0.05, 0.18, 0.24, 0.25))   # darker channel down the middle
	if winter:
		_river_band(segs, ns, 0.0, Color(0.86, 0.92, 0.98, 0.70))
		_river_band(segs, ns, -10.0, Color(0.70, 0.82, 0.92, 0.35))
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
	if up: draw_falls(vis, tm, UP[0][0], 3266.0, 312.0, 462.0)
	else: draw_falls(vis, tm, RIVER[0][0], 3278.0, FALLS_TOP, FALLS_FOOT)
	draw_bridge(vis, FBRIDGE if up else BRIDGE)
	if not up: draw_bridge(vis, LBRIDGE)
	var stones: Array = FFORD if up else FORD
	# the ford: flat stones, with the current breaking round them
	for s in stones:
		if not vis.grow(60).has_point(s): continue
		if not winter: draw_arc(s + Vector2(0, 4), 22.0, 0.2, PI - 0.2, 12, Color(1, 1, 1, 0.35), 2.0)
		Art.piece(self, ["e2_rock1", "e2_rock3", "e2_rock2", "e2_rock1"][stones.find(s) % 4], s + Vector2(0, 10), 1.35, Color(0.92, 0.9, 0.86))

func draw_falls(vis: Rect2, tm: float, c: Vector2, x0: float, ftop: float, foot: float) -> void:
	if not vis.grow(160).has_point(Vector2(c.x, foot)): return
	var winter: bool = G.season() == 3
	# the rock lip: the same cliff tiles as the farm terrace, three courses tall
	for tx in 7:
		var px: float = x0 + float(tx) * 32.0
		for r in 3:
			var nm := "cfM%d_%d" % [r, tx % 4]
			if tx == 0: nm = "cfL%d" % r
			elif tx == 6: nm = "cfR%d" % r
			if winter and r == 0: nm = "n" + nm
			Art.piece_tl(self, nm, Vector2(px, ftop + float(r) * 32.0), Vector2(32, 32))
	# the falling water: bright streaks sliding down a darker sheet
	var fx0: float = c.x - 26.0
	var fw: float = 52.0
	var top: float = ftop - 6.0
	var h: float = foot - top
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
			var mp := Vector2(c.x + (hash_f(k, 4) - 0.5) * 80.0, foot + 6.0 - ph2 * 26.0)
			draw_circle(mp, 6.0 + ph2 * 10.0, Color(1, 1, 1, 0.35 * (1.0 - ph2)))
	else:
		# icicles hanging off the lip
		for k in 8:
			var ix: float = fx0 - 10.0 + float(k) * 9.0
			draw_colored_polygon(PackedVector2Array([Vector2(ix, top), Vector2(ix + 6.0, top), Vector2(ix + 3.0, top + 14.0 + hash_f(k, 2) * 18.0)]), Color(0.9, 0.96, 1.0, 0.9))

func draw_bridge(vis: Rect2, br: Rect2) -> void:
	if not vis.grow(60).intersects(br): return
	# a timber footbridge: shadow on the water, cross-planked deck, a post-and-rail fence each side
	draw_rect(Rect2(br.position.x + 8.0, br.end.y, br.size.x - 16.0, 14.0), Color(0, 0, 0, 0.30))
	draw_rect(Rect2(br.position.x - 2.0, br.position.y - 2.0, br.size.x + 4.0, br.size.y + 6.0), Color(0.26, 0.17, 0.10))
	var tx := br.position.x
	while tx < br.end.x:
		var ty := br.position.y
		while ty < br.end.y:
			Art.piece_tl(self, "ci_plank", Vector2(tx, ty), Vector2(minf(32.0, br.end.x - tx), minf(32.0, br.end.y - ty)), Color(1.0, 0.9, 0.76))
			ty += 32.0
		tx += 32.0
	# the north rail (the south one is drawn in front of you, in the y-sort)
	low_rail(br.position.y + 2.0, br)

# a knee-high post-and-rail along one side of the bridge
func low_rail(y: float, br: Rect2 = BRIDGE) -> void:
	var n: int = int(br.size.x / 38.0)
	var st: float = (br.size.x - 8.0) / float(n)
	for i in n + 1:
		var x: float = br.position.x + 4.0 + st * float(i)
		if i < n: Art.piece_tl(self, "fp_rail", Vector2(x + 4.0, y - 20.0), Vector2(st - 8.0, 24), Color(0.92, 0.82, 0.7))
		Art.piece_tl(self, "fp_post", Vector2(x - 5.0, y - 22.0), Vector2(10, 28), Color(0.92, 0.82, 0.7))

func draw_paving(vis: Rect2) -> void:
	var tx0: int = int(floor(vis.position.x / 32.0))
	var ty0: int = int(floor(vis.position.y / 32.0))
	for tx in range(tx0, int(ceil(vis.end.x / 32.0))):
		for ty in range(ty0, int(ceil(vis.end.y / 32.0))):
			var cell := Vector2i(tx, ty)
			if not paved.has(cell): continue
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var hv: float = hash_f(tx, ty)
			_tile_tint("cl_cobble", at, Color(0.96, 0.9, 0.82).darkened(hv * 0.08))
			dirt_edges(cell, at, hv, turf_tint(tx, ty))

# ---------------------------------------------------------------- drawing: the ground layer
func lx_ground(vis: Rect2) -> void:
	land_init()
	var ar: String = area_of(P.pos)
	if ar == "farm":
		if gd() and vis.grow(140).has_point(DUCK_POND): draw_duck_pond()
		if gd() and vis.grow(220).has_point(EAST_POND): draw_east_pond()
		if vis.end.x > UP_BOX.position.x: draw_river(vis)
		if gs() and vis.intersects(Rect2(HAY - HAY_R, HAY_R * 2.0)): draw_hay(vis)
		return
	if ar != "village": return
	if gs(): draw_paving(vis)
	draw_river(vis)
	if gs() and BROOKSIDE.grow(100).intersects(vis): draw_brookside_ground(vis)

# the East Bank's meadow: flowers in spring and summer, seedheads after
func draw_hay(vis: Rect2) -> void:
	var se: int = G.season()
	if se == 3: return
	for tx in range(int(floor(maxf(vis.position.x, HAY.x - HAY_R.x) / 32.0)), int(ceil(minf(vis.end.x, HAY.x + HAY_R.x) / 32.0))):
		for ty in range(int(floor(maxf(vis.position.y, HAY.y - HAY_R.y) / 32.0)), int(ceil(minf(vis.end.y, HAY.y + HAY_R.y) / 32.0))):
			var p := Vector2(float(tx) * 32.0 + 16.0, float(ty) * 32.0 + 16.0)
			var e: float = ((p - HAY) / HAY_R).length()
			var k: float = hash_f(tx + 311, ty + 77)
			if e > 1.0 or k < 0.25 + e * 0.45 or is_dirt(Vector2i(tx, ty)) or G.s.plots.has(G.plot_key(Vector2i(int(floor((p.x - PL.x) / PS)), int(floor((p.y - PL.y) / PS))))): continue
			if se < 2 and k < 0.94: draw_bloom(p + Vector2(k * 10.0 - 5.0, 0), k, se)
			else: Art.piece(cv, "cl_tuftb", p + Vector2(hash_f(tx, ty + 9) * 28.0 - 14.0, hash_f(ty, tx + 5) * 30.0 - 6.0), 0.6, Color(1.0, 0.95, 0.8) if se < 2 else Color(1.0, 0.85, 0.6))

func draw_duck_pond() -> void:
	draw_pool(DUCK_POND, DUCK_POND_R)
	if G.season() != 3:
		Art.piece(self, "a13_pad0", DUCK_POND + Vector2(-30, 8), 0.8)
		Art.piece(self, "a13_pad1", DUCK_POND + Vector2(34, -6), 0.7)

func draw_east_pond() -> void:
	draw_pool(EAST_POND, EAST_POND_R)
	if G.season() != 3:
		Art.piece(self, "a13_pad0", EAST_POND + Vector2(-70, 14), 0.9)
		Art.piece(self, "a13_pad1", EAST_POND + Vector2(52, -22), 0.8)
		Art.piece(self, "a13_pad0", EAST_POND + Vector2(96, 26), 0.7)

func draw_brookside_ground(vis: Rect2) -> void:
	var se: int = G.season()
	# the plateau sits a shade lighter, catching more sun
	cv.draw_rect(Rect2(HILL.position.x, HILL.position.y, HILL.size.x, HILL_FACE_Y - HILL.position.y), Color(1.0, 1.0, 0.85, 0.06))
	# the plateau's grass lip, then the cliff face below it with a ramp cut through
	for tx in int(HILL.size.x / 32.0):
		var lx: float = HILL.position.x + float(tx) * 32.0
		if lx >= HILL_RAMP_X and lx < HILL_RAMP_X + 64.0: continue
		if se != 3: Art.piece_tl(cv, "cg%d" % (tx % 5), Vector2(lx, HILL_FACE_Y - 32.0), Vector2(32, 32), turf_tint(int(lx / 32.0), int(HILL_FACE_Y / 32.0) - 1))
	for tx in int(HILL.size.x / 32.0):
		var px: float = HILL.position.x + float(tx) * 32.0
		if px >= HILL_RAMP_X and px < HILL_RAMP_X + 64.0: continue
		for r in 4:
			var nm := "cfM%d_%d" % [r, tx % 4]
			if tx == 0 or px == HILL_RAMP_X + 64.0: nm = "cfL%d" % r
			elif px + 32.0 == HILL_RAMP_X or tx == int(HILL.size.x / 32.0) - 1: nm = "cfR%d" % r
			if se == 3 and r == 0: nm = "n" + nm          # snow over the lip
			Art.piece_tl(cv, nm, Vector2(px, HILL_FACE_Y + float(r) * 32.0), Vector2(32, 32))
	# wildflowers through the meadow (spring and summer), seedheads in autumn
	if se < 3:
		var mc := Vector2(4015, 2886)
		var tx0: int = int(floor(maxf(vis.position.x, 3539.0) / 32.0))
		var ty0: int = int(floor(maxf(vis.position.y, 2618.0) / 32.0))
		for tx in range(tx0, mini(int(ceil(vis.end.x / 32.0)), int(4583.0 / 32.0))):
			for ty in range(ty0, mini(int(ceil(vis.end.y / 32.0)), int(3226.0 / 32.0))):
				var p := Vector2(float(tx) * 32.0 + 16.0, float(ty) * 32.0 + 16.0)
				var e: float = ((p - mc) / Vector2(330, 170)).length()
				var k: float = hash_f(tx + 900, ty + 33)
				if e > 1.0 or k < 0.35 + e * 0.45 or is_dirt(Vector2i(tx, ty)): continue
				if se < 2: draw_bloom(p + Vector2(k * 10.0 - 5.0, 0), k, se)
				else: Art.piece(cv, "cl_tuftb", p + Vector2(0, 10), 0.55, Color(1.0, 0.85, 0.6))
	# the mushroom ring inside the stones, and the worn grass of the ring
	cv.draw_colored_polygon(_ellipse(STONES_C, Vector2(118, 74)), Color(0.0, 0.0, 0.0, 0.07))
	Art.piece(cv, "a11_ring", STONES_C + Vector2(0, 22), 1.6)
	# lily pads on the plunge pool and the slow water by the boathouse
	if se != 3:
		for lp in [[Vector2(3342, 2083), "a13_pad0"], [Vector2(3432, 2108), "a13_pad1"], [Vector2(3462, 2922), "a13_pad0"], [Vector2(3392, 3012), "a13_pad1"]]:
			if vis.grow(60).has_point(lp[0]): Art.piece(cv, lp[1], lp[0], 0.7)

# ---------------------------------------------------------------- drawing: the y-sorted set dressing
# [position, piece, scale, (optional tint)]: every one placed by hand
const FARM_DECO := [
	[Vector2(300, 640), "a12_bed0", 1.0], [Vector2(592, 604), "cl_bench", 0.9],
	[Vector2(508, 1112), "pk_sacks", 1.2], [Vector2(538, 1126), "pk_pots", 0.8], [Vector2(360, 1118), "cl_log", 1.4], [Vector2(376, 1126), "cl_log2", 1.3],
	[Vector2(118, 1046), "a12_hive0", 1.0], [Vector2(150, 1058), "a12_hive1", 1.0], [Vector2(182, 1046), "a12_hive2", 1.0],
	[Vector2(1722, 1154), "a13_reedL", 0.8], [Vector2(1864, 1210), "a13_reedS", 0.9], [Vector2(1738, 1226), "a13_reedS", 0.8],
	[Vector2(1640, 1210), "cl_bench", 0.9], [Vector2(1300, 812), "tf_lamp", 1.6], [Vector2(1846, 1124), "a13_basket", 0.9],
	# v3.0: down the river, round the field barn, the bees by the meadow and the seat under the oak
	[Vector2(3300, 690), "a13_reedL", 0.9], [Vector2(3450, 560), "a13_reedS", 1.0], [Vector2(3462, 930), "a13_reedL", 0.9], [Vector2(3366, 1130), "a13_reedS", 0.9], [Vector2(3506, 1130), "a13_reedL", 0.85], [Vector2(3300, 1610), "a13_reedL", 0.9], [Vector2(3424, 1420), "a13_reedS", 0.9],
	[Vector2(3262, 770), "tf_lamp", 1.6], [Vector2(3442, 770), "tf_lamp", 1.6], [Vector2(3568, 1150), "pk_sacks", 1.2], [Vector2(3752, 1144), "cl_log", 1.4], [Vector2(3770, 1154), "cl_log2", 1.3],
	[Vector2(3880, 1120), "a12_hive1", 1.0], [Vector2(3912, 1132), "a12_hive0", 1.0], [Vector2(3944, 1120), "a12_hive2", 1.0], [OAK_SEAT + Vector2(0, 14), "cl_bench", 1.1], [Vector2(3876, 760), "a13_post", 1.0],
	[Vector2(1410, 560), "a11_flowers", 0.8], [Vector2(1650, 700), "a11_flowers", 0.7], [Vector2(1320, 690), "a11_fern2", 1.0],
]
# the Lost Temple: the forest is taking it back - saplings through the paving, ferns at the column feet,
# (all well clear of the four circles)
const TEMPLE_TREES := []      # world_temple.gd has them (TM_WOOD)
const TEMPLE_DECO := [
	[Vector2(6808, 736), "a11_fern", 1.1], [Vector2(6808, 1126), "a11_fern2", 1.1], [Vector2(7358, 744), "a11_fern", 1.0], [Vector2(8042, 720), "a11_fern2", 1.1],
	[Vector2(7298, 600), "a11_fern2", 1.0], [Vector2(7554, 1284), "a11_fern", 1.1],
]
const VILLAGE_DECO := [
	# v3.1 Lower Town: benches and beds on Founders' Green, the hen house and tools by the allotments, sacks outside the inn
	[Vector2(600, 4250), "cl_bench", 0.9], [Vector2(920, 4260), "cl_bench", 0.9], [Vector2(680, 4070), "a12_bed0", 1.0], [Vector2(840, 4070), "a12_bed1", 1.0], [Vector2(560, 4070), "a12_bed3", 1.0], [Vector2(980, 4070), "a12_bed3", 1.0],
	[Vector2(1770, 3892), "pk_sacks", 1.1], [Vector2(1512, 3896), "cl_bench", 0.9], [Vector2(2620, 4170), "a9_hen", 1.1], [Vector2(2560, 4190), "pk_sacks", 1.0], [Vector2(1810, 4200), "g_d_scare", 1.5], [Vector2(2130, 4200), "pk_pots", 0.9],
	[Vector2(2150, 3896), "a12_bed1", 1.0], [Vector2(1900, 3896), "a12_bed0", 1.0], [Vector2(300, 3890), "pk_pots", 0.8], [Vector2(2540, 3892), "cl_log", 1.4], [Vector2(2800, 4300), "cl_bench", 0.9],
	[Vector2(3380, 3890), "a13_reedL", 0.9], [Vector2(3600, 4010), "a13_reedS", 0.9],
	# v0.58: Tolly's shack: the hut, his drying net, pots and sacks, a bench and a bed of flowers on the picnic lawn
	[SHACK, "cl_hut", 0.85], [SHACK + Vector2(110, -6), "na_fishnet", 1.6], [SHACK + Vector2(-96, 4), "pk_sacks", 1.2], [SHACK + Vector2(-118, 16), "pk_pots", 0.8],
	[SHACK + Vector2(-150, 92), "cl_bench", 0.9], [SHACK + Vector2(-40, 120), "a12_bed1", 1.0], [SHACK + Vector2(140, 130), "a12_bed3", 1.0], [SHACK + Vector2(220, 60), "cl_bench", 0.9],
	# v0.57: benches on Pond Green and Hall Green, flower beds at the Square's corners
	[Vector2(2290, 2880), "cl_bench", 0.9], [Vector2(1960, 2580), "cl_bench", 0.9], [Vector2(560, 2900), "cl_bench", 0.9], [Vector2(820, 2930), "cl_bench", 0.9],
	[Vector2(960, 2700), "a12_bed1", 1.0], [Vector2(1520, 2700), "a12_bed0", 1.0], [Vector2(960, 2330), "a12_bed3", 1.0], [Vector2(1520, 2330), "a12_bed1", 1.0],
	[Vector2(1622, 2772), "cl_bench", 0.9], [Vector2(1841, 2772), "cl_bench", 0.9],
	[Vector2(760, 3530), "a12_bed0", 1.0], [Vector2(880, 3533), "a12_bed1", 1.0], [Vector2(1040, 3530), "a12_bed3", 1.0],
	[Vector2(1784, 3530), "a12_bed1", 1.0], [Vector2(2124, 3533), "a12_bed0", 1.0], [Vector2(2426, 3530), "a12_bed3", 1.0], [Vector2(3080, 3533), "a12_bed1", 1.0],
	[Vector2(1160, 3476), "cl_bench", 0.9], [Vector2(1595, 3476), "cl_bench", 0.9],
	[Vector2(3282, 2669), "cl_bench", 0.9], [Vector2(3124, 2493), "cl_lamp", 0.6], [Vector2(3322, 2422), "tf_sign2", 2.0],
	[Vector2(488, 2808), "a12_bed1", 1.0], [Vector2(650, 3318), "a12_bed0", 1.0],
	[Vector2(3302, 3233), "a13_reedL", 0.8], [Vector2(3322, 2154), "a13_reedS", 0.9],
]
const BROOK_DECO := [
	[Vector2(4356, 2315), "tf_lamp", 2.0], [Vector2(4516, 2315), "tf_lamp", 2.0],
	[Vector2(4295, 2083), "cl_bigrock", 1.3], [Vector2(4270, 2226), "a11_boulder", 1.2], [Vector2(4307, 2351), "cl_bigrock2", 1.2],
	[Vector2(4884, 2272), "cl_bench", 0.9], [Vector2(4583, 2283), "a12_bed3", 0.9],
	[Vector2(4089, 2640), "a11_sign", 1.3], [Vector2(3493, 2833), "a13_reedL", 0.9], [Vector2(3358, 2354), "a13_reedS", 0.9],
	[Vector2(3600, 3144), "a11_log", 1.0], [Vector2(4430, 3137), "a11_fern", 1.2], [Vector2(4783, 3137), "a11_fern2", 1.2],
	[Vector2(4199, 2869), "a11_stump", 1.2], [Vector2(4476, 2994), "cm_mush2", 1.4], [Vector2(4798, 3387), "cm_mush6", 1.4],
	[Vector2(3800, 2029), "a11_bramble", 1.0], [Vector2(4700, 2740), "a11_bramble", 1.0],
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
		if (gp.y >= BAND_Y0) != (ar == "village") or ar in ["temple", "cinder", "vale"]: continue
		if not vis.grow(200).has_point(gp): continue
		var sh: float = 0.92 + 0.08 * hash_f(int(gp.x), int(gp.y))
		ds.append({"y": gp.y, "k": "ftree", "nm": String(g[1]), "p": gp, "sc": float(g[2]), "mod": Color(sh, sh, sh)})
	for fr in fringe:
		var fp: Vector2 = fr[0]
		if (fp.y >= BAND_Y0) != (ar == "village") or ar in ["temple", "cinder", "vale"] or not vis.grow(160).has_point(fp): continue
		var shf: float = 0.86 + 0.1 * hash_f(int(fp.x), int(fp.y) + 3)
		ds.append({"y": fp.y, "k": "ftree", "nm": String(fr[1]), "p": fp, "sc": float(fr[2]), "mod": Color(shf, shf, shf)})
	if ar == "farm":
		_deco(ds, vis, FARM_DECO)
		if vis.grow(60).intersects(FBRIDGE): ds.append({"y": FBRIDGE.end.y + 2.0, "k": "lx", "w": "parapet2"})
		if vis.grow(200).has_point(FBARN): ds.append({"y": FBARN.y, "k": "ftree", "nm": "a9_barn", "p": FBARN, "sc": 1.1, "mod": Color.WHITE if G.flag_get("fbarn") else Color(0.72, 0.70, 0.68)})
		return
	if ar == "temple":
		_deco(ds, vis, TEMPLE_TREES)
		_deco(ds, vis, TEMPLE_DECO)
		return
	if ar == "cinder":
		_deco(ds, vis, CINDER_DECO)
		landing_ds(ds, vis)
		return
	if ar != "village": return
	_deco(ds, vis, VILLAGE_DECO)
	if vis.grow(60).intersects(LBRIDGE): ds.append({"y": LBRIDGE.end.y + 2.0, "k": "lx", "w": "parapet3"})
	for i in QUAY_SCRUB.size(): if vis.grow(120).has_point(QUAY_SCRUB[i]): ds.append({"y": QUAY_SCRUB[i].y, "k": "ftree", "nm": "sh_bush", "p": QUAY_SCRUB[i], "sc": 0.8 + 0.4 * hash_f(i, 17), "mod": Color(0.90, 0.94, 0.88)})
	if not BROOKSIDE.grow(200).intersects(vis): return
	for q in HILL_WEST: if vis.grow(120).has_point(q[1]): ds.append({"y": Vector2(q[1]).y, "k": "ftree", "nm": q[0], "p": q[1], "sc": q[2], "mod": Color.WHITE})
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
	if G.season() != 3: ds.append({"y": 3065.0, "k": "ftree", "nm": "a13_boat", "p": Vector2(3424, 3065), "sc": 0.9, "mod": Color.WHITE})

func lx_draw_ds(d: Dictionary, _f: Font) -> void:
	match String(d.get("w", "")):
		"parapet":
			low_rail(BRIDGE.end.y + 2.0)
		"parapet3": low_rail(LBRIDGE.end.y + 2.0, LBRIDGE)
		"parapet2": low_rail(FBRIDGE.end.y + 2.0, FBRIDGE)

# ---------------------------------------------------------------- the village's edges, now Brookside's
func lx_village_edges(vis: Rect2, ds: Array) -> void:
	draw_forest(Rect2(4978.0, BAND_Y0, W - 4978.0, 3580.0 - BAND_Y0), vis, false, false, ds)   # v0.56: the wood east of Brookside (Tidal Cove land, later)
	draw_forest(Rect2(3362, 3580, W - 3362, 420), vis, false, false, ds)

# ---------------------------------------------------------------- the Cinder Stair
# The ravine walls wander instead of running ruler-straight, the floor mixes ash, basalt and scorch,
# the lava runs in proper channels into crusted pools, and the place has a story: a burnt-out camp
# by the fen mouth, dead trees, and the skull of something that died here long before the gate.
const MARSH := [[Vector2(6236, 3716), Vector2(44, 22)], [Vector2(6264, 3820), Vector2(34, 17)]]
const CINDER_DECO := [
	# v0.59: Delvers' Landing is one tidy camp west of the road (tent, a seat by the fire, the stash), the lift
	# east of it, and nothing on the road itself
	[Vector2(6450, 3686), "a11_tent", 1.2, Color(0.96, 0.9, 0.84)],
	# three things only below the Landing, kept to the walls: a dead tree, a rockfall, and the skull of something
	# that died here long before the gate
	[Vector2(6400, 3960), "a11_web", 1.3, Color(0.42, 0.37, 0.42)], [Vector2(7090, 3990), "cl_bigrock", 1.3, Color(0.40, 0.35, 0.40)],
	[Vector2(6460, 4280), "dp_pa51", 2.0, Color(0.80, 0.76, 0.76)],
	[Vector2(6210, 3740), "a13_reedL", 0.9, Color(0.72, 0.7, 0.5)], [Vector2(6290, 3700), "a13_reedS", 0.9, Color(0.72, 0.7, 0.5)], [Vector2(6300, 3840), "a13_reedS", 0.9, Color(0.72, 0.7, 0.5)],
]

const CIN_DX := 5440.0      # lava.json and the bake tools still measure from where the ravine used to be
func cin_x0(y: float) -> float:
	return CIN_X0 + 14.0 + 74.0 * _vn(y / 210.0, 7)

func cin_x1(y: float) -> float:
	return CIN_X1 - 14.0 - 74.0 * _vn(y / 210.0, 19)

# v0.59.1: baked, animated lava (tools/bake_lava.py): four streams out of the ravine walls and the lake under the court.
# lava.json holds where each stream goes, its frames, and a solid point every 18 px along it
var lava_d: Dictionary = {}
func lava_data() -> Dictionary:
	if lava_d.is_empty(): lava_d = JSON.parse_string(FileAccess.get_file_as_string("res://art/lava.json"))
	return lava_d

func lava_solid() -> Array:
	var out: Array = []
	for st in lava_data().streams:
		for q in st.solid:
			if float(q[1]) < CIN_END: out.append([Vector2(float(q[0]) + CIN_DX, float(q[1])), 13.0])
	return out

func lava_pools() -> Array:
	var out: Array = []
	for st in lava_data().streams:
		if not (st.pool as Array).is_empty(): out.append([Vector2(float(st.pool[0]) + CIN_DX, float(st.pool[1])), Vector2(float(st.pool[2]), float(st.pool[3]))])
	return out

func draw_lava(vis: Rect2) -> void:
	var d: Dictionary = lava_data()
	var fr: int = int(float(Time.get_ticks_msec()) / 125.0) % int(d.n)
	var lw: float = float(d.lake.w); var lh: float = float(d.lake.h)
	var at := Vector2(CIN_X0 - 16.0, CIN_END - 8.0)
	var lt: Texture2D = Art.tex("lava_lake.png")
	if lt != null and vis.intersects(Rect2(at, Vector2(lw, lh) * 2.0)):
		var lf: int = fr / 2   # the lake moves at half the streams' pace
		var cols: int = int(d.lake.cols)
		cv.draw_texture_rect_region(lt, Rect2(at, Vector2(lw, lh) * 2.0), Rect2(float(lf % cols) * lw, float(lf / cols) * lh, lw, lh))
	var tx: Texture2D = Art.tex("lava_streams.png")
	if tx == null: return
	for st in d.streams:
		var w: float = float(st.w); var h: float = float(st.h)
		var r := Rect2(float(st.at[0]) + CIN_DX, float(st.at[1]), w * 2.0, h * 2.0)
		if vis.intersects(r): cv.draw_texture_rect_region(tx, r, Rect2(float(fr) * w, float(st.y), w, h))

func lx_cinder(vis: Rect2) -> void:
	var r: Rect2 = CMAP.intersection(vis.grow(40))
	if r.size.y <= 0.0: return
	var tms := float(Time.get_ticks_msec())
	if gs(): cinder_floor(r)
	if chunk_pass: return
	draw_lava(vis)
	dais_runes()
	draw_lift_shaft(vis)
	# the dark of the ruins doorway, behind its arch
	if vis.grow(80).has_point(RUINS_POS): cv.draw_rect(Rect2(RUINS_POS.x - 26.0, RUINS_POS.y - 74.0, 52, 72), Color(0.06, 0.04, 0.05))
	# the marsh at the fen's mouth
	for mp in MARSH:
		if vis.grow(80).has_point(mp[0]): draw_pool(mp[0], mp[1], true)
	# braziers
	for bz in BRAZIERS:
		if not vis.grow(80).has_point(bz): continue
		Art.piece(cv, "tf_colb", bz + Vector2(0, 8), 2.0)
		Art.piece(cv, "na_firepit", bz + Vector2(0, -34), 1.1, Color(0.62, 0.58, 0.66))
		var fl := sin(tms / 90.0 + bz.x) * 2.0
		var bi2: int = BRAZIERS.find(bz)
		var ec: Color = G.EL_COL[bi2]
		if G.braz_lit(bi2):
			cv.draw_circle(bz + Vector2(0, -56), 38.0, Color(ec.r, ec.g, ec.b, 0.16))
			cv.draw_circle(bz + Vector2(0, -54 + fl * 0.3), 10.0, ec)
			cv.draw_circle(bz + Vector2(0, -60 + fl), 6.0, ec.lightened(0.5))
		else:
			cv.draw_circle(bz + Vector2(0, -51), 7.0, Color(0.10, 0.08, 0.10))
			cv.draw_circle(bz + Vector2(0, -51), 3.5, Color(ec, 0.35 + 0.2 * sin(tms / 500.0 + bz.x)))
	# embers drift up out of the ravine
	for i in 30:
		var ph := fposmod(tms / 4200.0 + float(i) * 0.137, 1.0)
		var ex := CIN_X0 + fposmod(float(i) * 173.0 + sin(ph * 6.0 + float(i)) * 30.0, CIN_X1 - CIN_X0)
		var ey := 4580.0 - ph * 980.0
		if vis.has_point(Vector2(ex, ey)): cv.draw_rect(Rect2(floorf(ex / 2.0) * 2.0, floorf(ey / 2.0) * 2.0, 4 if i % 3 == 0 else 2, 4 if i % 3 == 0 else 2), Color(1.0, 0.78, 0.32) if ph < 0.35 else Color(0.95, 0.46, 0.16, 1.0 - ph))


# ---------------------------------------------------------------- Phase 8 (v0.55): Delvers' Landing, the Gate Court's lip, the Harbour Road and Lantern Quay
# Delvers' Landing, under the town wall: a working camp to get ready at before the Descent
const LANDING_FIRE := Vector2(6546, 3700)
const DEPTH_BOARD := Vector2(6870, 3676)
const CAMP_STASH := Vector2(6616, 3682)
# v0.59: the lift. LIFT is the bottom-centre of its stone shaft
const LIFT := Vector2(6940, 3862)
const WARN_SIGNS := [Vector2(6626, 3856), Vector2(6814, 3856)]

# the ravine: walls, floor, road, steps and dais are one baked picture (v2.6, tools/bake_cinder.py), drawn into the ground chunks
const CINDER_AT := Vector2(6016, 3584)
const CINDER_RUNES_AT := Vector2(6626, 4120)
func cinder_floor(r: Rect2) -> void:
	var t: Texture2D = Art.tex("cinder_ground.png")
	if t == null: return
	var v: Rect2 = r.grow(4.0).intersection(Rect2(CINDER_AT, t.get_size() * 2.0))
	if v.size.x <= 0.0 or v.size.y <= 0.0: return
	var a := ((v.position - CINDER_AT) / 2.0).floor(); var b := ((v.end - CINDER_AT) / 2.0).ceil()      # whole pixels, so they stay square
	cv.draw_texture_rect_region(t, Rect2(CINDER_AT + a * 2.0, (b - a) * 2.0), Rect2(a, b - a))

func in_ravine(p: Vector2) -> bool: return p.y >= CINDER_AT.y and p.x >= CINDER_AT.x and p.x < CMAP.end.x

# ---- the Harbour Road: out of Brookside through a gap in the wall, down the river's east bank to the sea
# v0.63: Lantern Quay at full size: a green, a paved quay with a stone wall, a beach under it, two piers and a
# lighthouse at the far end. Art: tools/bake_quay.py
const HARBOUR_ROAD := [Vector2(3634, 3476), Vector2(3582, 3700), Vector2(3618, 3880), Vector2(3680, 4060), Vector2(3744, 4180), Vector2(3790, 4270)]
const QUAY_LAND := Rect2(3532, 3960, 1852, 720)     # everything south of the wood (the sea takes its south)
const PROM := Rect2(3712, 4224, 1504, 96)            # the paved quay: whole tiles
const SAND_AT := Vector2(3488, 4312)                 # where quay_sand.png lies
const PIER := Rect2(3922, 4420, 60, 230)
const JETTY := Rect2(4628, 4436, 48, 170)
const LIGHTHOUSE := Vector2(5096, 4222)
const QUAY_CRANE := Vector2(4076, 4400)
const QUAY_NETS := [Vector2(4366, 4392), Vector2(4950, 4396)]
const QUAY_HALL := Vector2(4040, 4204)               # the fish market
const QUAY_LOFT := Vector2(4470, 4204)               # Odo's net loft
const QUAY_HULL := Vector2(4760, 4420)               # where his boat stands until she floats
const QUAY_PALMS := [[Vector2(5250, 4350), "cv_coco1"], [Vector2(5356, 4336), "cv_palm1"], [Vector2(5164, 4386), "cv_palm0"]]
const QUAY_TREES := [[Vector2(3860, 4098), "cl_oak1", 0.8], [Vector2(4262, 4110), "cl_oak3", 0.85], [Vector2(4660, 4092), "a11_birch", 1.0], [Vector2(4890, 4116), "cl_oak4", 0.8], [Vector2(5236, 4120), "a11_birch", 1.0]]
# [name, at, scale, solid radius]
const QUAY_DECO := [["cl_bench", Vector2(4250, 4238), 1.0, 0.0], ["cl_bench", Vector2(4760, 4238), 1.0, 0.0], ["qy_pots", Vector2(4170, 4372), 0.8, 14.0], ["qy_pots", Vector2(4584, 4380), 0.8, 14.0],
	["pk_pots", Vector2(4180, 4210), 0.9, 16.0], ["pk_sacks", Vector2(3898, 4212), 0.9, 16.0], ["pk_sacks", Vector2(4348, 4210), 1.0, 0.0], ["pk_pots", Vector2(4590, 4212), 0.9, 16.0],
	["qy_bollard", Vector2(3902, 4452), 0.8, 0.0], ["qy_bollard", Vector2(4002, 4452), 0.8, 0.0], ["qy_bollard", Vector2(4612, 4460), 0.8, 0.0], ["qy_bollard", Vector2(4692, 4460), 0.8, 0.0]]
const QUAY_LAMPS := [Vector2(3850, 4242), Vector2(4300, 4242), Vector2(4660, 4242), Vector2(4960, 4242), Vector2(5180, 4242)]

func harbour_road_d(p: Vector2) -> float:
	var best := 1e9
	for i in HARBOUR_ROAD.size() - 1:
		var a: Vector2 = HARBOUR_ROAD[i]; var b: Vector2 = HARBOUR_ROAD[i + 1]
		var t: float = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1.0), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best

# where the wood gives way to the green above the quay: ragged, not a ruler line
func quay_top(x: float) -> float:
	return 4052.0 + 20.0 * sin(x * 0.011) + 12.0 * sin(x * 0.029 + 2.0)

func on_shore(p: Vector2) -> bool:
	return QUAY_LAND.grow_individual(0, 60, 0, 0).has_point(p) and p.y > quay_top(p.x) - 52.0 and (p.x > 3700.0 or p.y > 4180.0 or harbour_road_d(p) < 60.0)

# where the sand ends and the sea begins, wandering along the shore
func sea_y(x: float) -> float:
	return 4476.0 + 22.0 * sin(x * 0.006) + 12.0 * sin(x * 0.019 + 1.0)

func harbour_walk(p: Vector2) -> bool:
	if quay_wall_blocks(p): return false
	if LOWER_WAY.has_point(p) or Rect2(3170, 3848, 280, 60).has_point(p): return true      # (the lawn north of it, too, where the first bell hangs)
	if harbour_road_d(p) < 44.0: return true
	# v3.2: the grass between the road and the river. It always looked like you could walk on it
	if p.y < 4180.0 and p.x > 3440.0 + (p.y - 3640.0) * 0.18 and harbour_road_d(p) < 124.0 and river_d(p) < 84.0: return true
	if PIER.has_point(p) or JETTY.has_point(p): return true
	if on_shore(p) and p.y < sea_y(p.x) - 10.0: return true
	return false

# the forest's floor and trees leave the road, the river and the shore clear
# cached per 16px cell: this runs for every forest tile and tree on screen, every frame
var _hole_cache := {}
func forest_hole(p: Vector2) -> bool:
	if p.x < 3150.0 and p.y > LOW_Y1: return p.y < LOW_Y1 + 150.0 + 14.0 * sin(p.x * 0.03) or (absf(p.x - 1280.0) < 74.0 and p.y < LOW_Y1 + 330.0)      # a strip of grass outside Lower Town's wall, and the way down through the trees
	if Rect2(3130, 3836, 500, 280).has_point(p): return true      # Low Street, over to the river
	if p.x < HB_X0 - 40.0 or p.y < 3516.0: return false
	var key := Vector2i(int(p.x) >> 4, int(p.y) >> 4)
	var hc = _hole_cache.get(key)
	if hc != null: return hc
	var h := false
	if harbour_road_d(p) < 96.0: h = true
	elif p.y > 3570.0 and absf(p.x - 3512.0) < 220.0 and river_d(p) < 34.0: h = true
	elif QUAY_LAND.has_point(p) and p.y > quay_top(p.x) - 40.0 and p.x < 5440.0: h = true
	else: h = p.y > sea_y(p.x) - 30.0
	_hole_cache[key] = h
	return h

# the forest's floor stops further back than its trees do, so the join is always under the front row of trunks
func forest_floor_hole(p: Vector2) -> bool:
	return in_ravine(p) or (p.x > 3150.0 and p.x < 3640.0 and p.y > 4424.0) or forest_hole(p) or (p.x > 3640.0 and forest_hole(p + Vector2(0, 80)))

# the still ground: the valley's own turf and earth, so the road reads as the same road, then the paving, the sand
# and the quay wall between them
var _hg_cache := {}
func harbour_ground(cell: Vector2i, c: Vector2) -> bool:
	var g = _hg_cache.get(cell)
	if g != null: return g
	var k: bool = not in_ravine(c) and forest_floor_hole(c) and c.y <= sea_y(c.x) + 16.0 and not (c.y > 3570.0 and absf(c.x - 3512.0) < 220.0 and river_d(c) < 4.0)
	_hg_cache[cell] = k
	return k

func harbour_floor(cr: Rect2) -> void:
	var st: Color = SEASON_TURF[G.season()]
	var win: bool = G.season() == 3
	for ty in range(int(floor(cr.position.y / 32.0)), int(ceil(cr.end.y / 32.0))):
		for tx in range(int(floor(cr.position.x / 32.0)), int(ceil(cr.end.x / 32.0))):
			var cell := Vector2i(tx, ty)
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var c := at + Vector2(16, 16)
			if not harbour_ground(cell, c): continue
			var hv := hash_f(tx, ty)
			if paved.has(cell):
				_tile_tint("cl_cobble", at, Color(0.92, 0.9, 0.88).darkened(hv * 0.08)); continue
			if lane_cells.has(cell):
				_tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(0.98, 0.8, 0.68)); dirt_edges(cell, at, hv, turf_tint(tx, ty)); continue
			var k: float = vnoise(float(tx) / 9.0, float(ty) / 9.0) * 0.72 + vnoise(float(tx) / 3.0 + 31.0, float(ty) / 3.0 + 17.0) * 0.28
			var base: Color = GRASS_LO.lerp(GRASS_HI, k)
			_tile_tint("gr0" if hv < 0.6 else "gr%d" % (1 + int(hv * 10.0) % 4), at, Color(base.r * st.r, base.g * st.g, base.b * st.b))
			if win: cv.draw_rect(Rect2(at, Vector2(32, 32)), Color(0.93, 0.96, 1.0, 0.82 + vnoise(float(tx) / 6.0 + 5.0, float(ty) / 6.0 + 9.0) * 0.12))
			elif c.y < PROM.position.y and hash_f(tx + 61, ty + 29) > 0.80:
				draw_tuft(c + Vector2(hv * 20.0 - 10.0, 10), "cl_tuftg" if hv > 0.5 else "cl_tuft", 0.55 + hv * 0.3, Color(0.9, 1.0, 0.84) if G.season() < 2 else Color(1.0, 0.9, 0.66))
	# the river's banks go back on top: the turf's laid in squares, and used to bite steps out of them
	var bank: Rect2 = cr.intersection(Rect2(3300, 3560, 420, 800))
	if bank.has_area():
		land_init()
		if _river_ns.is_empty(): _river_ns = _strip_normals(river_pts)
		var segs := _river_segs(bank)
		_river_band(segs, _river_ns, 13.0, Color(0.33, 0.28, 0.18)); _river_band(segs, _river_ns, 6.0, Color(0.52, 0.46, 0.33)); _river_band(segs, _river_ns, 0.0, Color(0.14, 0.31, 0.38))
	var sr := Rect2(SAND_AT, Vector2(1952, 256))
	if cr.intersects(sr):
		var t := Art.tex("quay_sand.png")
		var pr: Rect2 = cr.intersection(sr)
		pr = Rect2(pr.position.floor(), pr.size.ceil())
		if t != null: cv.draw_texture_rect_region(t, pr, Rect2(pr.position - SAND_AT, pr.size), Color(0.94, 0.95, 1.0) if win else Color.WHITE)
	# the quay wall, with three flights of steps down to the sand
	for i in int(PROM.size.x / 64.0) + 1:
		var wx: float = PROM.position.x + float(i) * 64.0
		if wx >= PROM.end.x or not cr.grow(64).has_point(Vector2(wx, PROM.end.y)): continue
		if not quay_steps(wx + 32.0): Art.piece_tl(cv, "qy_wall", Vector2(wx, PROM.end.y - 6.0), Vector2(64, 24))
		else:
			for k2 in 3:
				var sy: float = PROM.end.y - 6.0 + float(k2) * 9.0
				cv.draw_rect(Rect2(wx + 4.0, sy, 56, 9), [Color("c4beb0"), Color("aca69c"), Color("948e86")][k2])
				cv.draw_rect(Rect2(wx + 4.0, sy + 7.0, 56, 2), Color("5a5458"))
			for sx in [wx, wx + 56.0]: cv.draw_rect(Rect2(sx, PROM.end.y - 10.0, 8, 32), Color("8a847e")); cv.draw_rect(Rect2(sx, PROM.end.y - 10.0, 8, 4), Color("c4beb0")); cv.draw_rect(Rect2(sx, PROM.end.y + 20.0, 8, 2), Color("423c40"))

# the wall is only broken where there are steps: by each pier, and at the lighthouse end
func quay_steps(x: float) -> bool:
	for sx in [3952.0, 4400.0, 4656.0, 5104.0]: if absf(x - sx) < 36.0: return true
	return false

func quay_wall_blocks(p: Vector2) -> bool:
	return p.x > PROM.position.x - 6.0 and p.x < PROM.end.x + 6.0 and p.y > PROM.end.y - 4.0 and p.y < PROM.end.y + 18.0 and not quay_steps(clampf(floorf((p.x - PROM.position.x) / 64.0) * 64.0 + PROM.position.x + 32.0, PROM.position.x, PROM.end.x))

func lx_harbour(vis: Rect2, ds: Array) -> void:
	if not Rect2(HB_X0 - 60.0, 3480, W - HB_X0 + 60.0, H - 3480).intersects(vis): return
	var tms := float(Time.get_ticks_msec())
	var cr: Rect2 = Rect2(HB_X0 - 60.0, 3560, W - HB_X0 + 60.0, H - 3560).intersection(vis.grow(40))
	if gs(): harbour_floor(cr)
	if chunk_pass: return
	# the sea, from the shore line to the bottom of the world
	var pts := PackedVector2Array()
	var x0: float = maxf(HB_X0 - 40.0, cr.position.x - 40.0)
	var x1: float = minf(W, cr.end.x + 40.0)
	if x1 > x0 and cr.end.y > 4420.0:
		var x: float = x0
		while x <= x1:
			pts.append(Vector2(x, sea_y(x))); x += 24.0
		pts.append(Vector2(x1, H)); pts.append(Vector2(x0, H))
		cv.draw_colored_polygon(pts, Color(0.12, 0.3, 0.38))
		if water_tex != null:
			var uv := PackedVector2Array(); var cols := PackedColorArray()
			for v in pts: uv.append(v / 96.0 + Vector2(tms / 60000.0, tms / 90000.0)); cols.append(Color(0.75, 0.92, 1.0, 0.7))
			cv.draw_polygon(pts, cols, uv, water_tex)
		# surf: two foam lines that run up the shingle and back
		var fl := PackedVector2Array(); var fl2 := PackedVector2Array()
		x = x0
		while x <= x1:
			var sw: float = sin(tms / 900.0 + x * 0.02) * 4.0
			fl.append(Vector2(x, sea_y(x) + 2.0 + sw)); fl2.append(Vector2(x, sea_y(x) + 14.0 - sw * 0.6)); x += 24.0
		cv.draw_polyline(fl, Color(0.95, 0.98, 1.0, 0.75), 3.0, true)
		cv.draw_polyline(fl2, Color(0.85, 0.94, 1.0, 0.35), 2.0, true)
	# the piers: planks on piles out over the water
	for pr in [PIER, JETTY]:
		if not vis.grow(60).intersects(pr): continue
		cv.draw_rect(Rect2(pr.position.x + 6.0, pr.end.y, pr.size.x - 4.0, 10), Color(0, 0, 0, 0.25))
		for py in range(int(pr.position.y), int(pr.end.y), 12):
			cv.draw_rect(Rect2(pr.position.x, float(py), pr.size.x, 11), Color("8a5a32").lightened(hash_f(py, 7) * 0.06))
			cv.draw_rect(Rect2(pr.position.x, float(py) + 9.0, pr.size.x, 2), Color("4a2e18"))
		for side in [pr.position.x - 4.0, pr.end.x - 4.0]:
			for py2 in range(int(pr.position.y) + 30, int(pr.end.y), 60):
				cv.draw_rect(Rect2(side, float(py2), 8, 26), Color("3a2414")); cv.draw_rect(Rect2(side, float(py2), 8, 3), Color("a87848"))
	var night: bool = float(G.s.time) >= 18.5 or float(G.s.time) < 6.0
	var lit: bool = night and G.flag_get("lantern_lit")
	if lit and vis.grow(400).has_point(LIGHTHOUSE):
		# two soft beams going round, and the glow of the lamp room
		var lc: Vector2 = LIGHTHOUSE + Vector2(0, -194)
		for bk in 2:
			var ba: float = tms / 3400.0 + float(bk) * PI
			for q in 3:
				var hw: float = 0.05 + 0.035 * float(q)
				cv.draw_colored_polygon(PackedVector2Array([lc, lc + Vector2(cos(ba - hw) * 420.0, sin(ba - hw) * 200.0), lc + Vector2(cos(ba + hw) * 420.0, sin(ba + hw) * 200.0)]), Color(1.0, 0.92, 0.6, 0.085))
		cv.draw_circle(lc, 60.0, Color(1.0, 0.85, 0.4, 0.12 + 0.05 * sin(tms / 400.0)))
	# rowing boats, and Odo's once she floats
	var bob: float = sin(tms / 700.0) * 2.0
	if vis.grow(120).has_point(PIER.end): Art.piece(cv, "a13_boat", Vector2(PIER.position.x - 62.0, PIER.end.y - 40.0 + bob), 1.1)
	if vis.grow(120).has_point(Vector2(4300, 4560)): Art.piece(cv, "a13_boat", Vector2(4300, 4568 - bob), 0.95, Color(0.86, 0.92, 0.96))
	# y-sorted pieces
	var add := func(nm: String, at: Vector2, sc: float, dy: float = 0.0, mod: Color = Color.WHITE) -> void:
		if vis.grow(260).has_point(at): ds.append({"y": at.y + dy, "k": "ftree", "nm": nm, "p": at, "sc": sc, "mod": mod})
	add.call("qy_light_on" if lit else "qy_light", LIGHTHOUSE, 1.0)
	add.call("a10_market", QUAY_HALL, 1.15)
	add.call("a10_red", QUAY_LOFT, 1.15)
	add.call("qy_crane", QUAY_CRANE, 0.95)
	for qn in QUAY_NETS: add.call("qy_net", qn, 0.85)
	for qp in QUAY_PALMS: add.call(qp[1], Vector2(qp[0]) + Vector2(0, 6), 1.0, -6.0)
	for qt in QUAY_TREES: add.call(qt[1], Vector2(qt[0]) + Vector2(0, 6), qt[2], -6.0, Color.WHITE if G.season() != 3 else Color(0.88, 0.94, 1.0))
	for qd in QUAY_DECO: add.call(qd[0], qd[1], qd[2])
	for lp in QUAY_LAMPS: add.call("cl_lamp" if night else "cl_lampo", lp, 0.8)
	if G.flag_get("lass_afloat"): add.call("qy_boat", Vector2(JETTY.end.x + 104.0, JETTY.end.y + 6.0 + bob), 1.0, -40.0)
	else: add.call("qy_hull", QUAY_HULL, 0.9)
	if vis.grow(100).has_point(Vector2(3754, 3515)):
		ds.append({"y": 3515.0, "k": "ftree", "nm": "tf_sign1", "p": Vector2(3754, 3515), "sc": 2.0, "mod": Color.WHITE})
		queue_tag(Rect2(3815, 3413, 170, 22), Vector2(3769, 3433), "Harbour Road", 170)
	if vis.grow(100).has_point(Vector2(3830, 4180)): queue_tag(Rect2(3760, 4130, 170, 22), Vector2(3760, 4146), "Lantern Quay", 170)

func harbour_rounds() -> Array:
	var qr: Array = []
	for qp in QUAY_PALMS: qr.append([Vector2(qp[0]) + Vector2(0, -6), 10.0])
	for qt in QUAY_TREES: qr.append([Vector2(qt[0]) + Vector2(0, -6), 14.0])
	for qd in QUAY_DECO: if float(qd[3]) > 0.0: qr.append([Vector2(qd[1]) + Vector2(0, -8), qd[3]])
	for qn in QUAY_NETS: for ex in [-50.0, -17.0, 17.0, 50.0]: qr.append([Vector2(qn) + Vector2(ex, -6), 9.0])
	for lp in QUAY_LAMPS: qr.append([Vector2(lp) + Vector2(0, -4), 5.0])
	for lx in [-26.0, 0.0, 26.0]: qr.append([LIGHTHOUSE + Vector2(lx, -16), 20.0])
	for hx in [-104.0, -78.0, -52.0, -26.0, 0.0, 26.0, 52.0, 78.0, 104.0]: qr.append([QUAY_HALL + Vector2(hx, -24), 24.0])
	for hx in [-60.0, -30.0, 0.0, 30.0, 60.0]: qr.append([QUAY_LOFT + Vector2(hx, -24), 24.0])
	for hx in [-66.0, -33.0, 0.0, 33.0, 66.0]: if not G.flag_get("lass_afloat"): qr.append([QUAY_HULL + Vector2(hx, -14), 16.0])
	qr.append([QUAY_CRANE + Vector2(-30, -8), 16.0])
	qr.append_array([
		[LANDING_FIRE + Vector2(0, -6), 22.0], [DEPTH_BOARD + Vector2(0, -6), 18.0], [CAMP_STASH + Vector2(0, -6), 14.0],
		[LIFT + Vector2(-86, -62), 10.0], [LIFT + Vector2(86, -62), 10.0], [WARN_SIGNS[0] + Vector2(0, -4), 8.0], [WARN_SIGNS[1] + Vector2(0, -4), 8.0]])
	return qr

# Delvers' Landing: the fire, the depth board and the stash (drawn y-sorted with the rest)
func landing_ds(ds: Array, vis: Rect2) -> void:
	# the Forge Ruins door, cut into the ravine's west wall off the Gate Court
	if vis.grow(160).has_point(RUINS_POS):
		ds.append({"y": RUINS_POS.y - 2.0, "k": "ftree", "nm": "a11_arch", "p": RUINS_POS + Vector2(0, -2), "sc": 1.1, "mod": Color(0.62, 0.52, 0.5)})
		if G.flag_get("c3_done"): queue_tag(Rect2(RUINS_POS.x - 70.0, RUINS_POS.y - 150.0, 140, 22), RUINS_POS + Vector2(-70, -134), "Forge Ruins", 140)
	if not vis.grow(200).has_point(LANDING_FIRE): return
	ds.append({"y": LANDING_FIRE.y, "k": "ftree", "nm": "na_firepit", "p": LANDING_FIRE, "sc": 1.5, "mod": Color(0.85, 0.8, 0.75)})
	ds.append({"y": DEPTH_BOARD.y, "k": "ftree", "nm": "tf_board2", "p": DEPTH_BOARD, "sc": 2.0, "mod": Color.WHITE})
	ds.append({"y": CAMP_STASH.y, "k": "ftree", "nm": "cr_chest", "p": CAMP_STASH, "sc": 1.0, "mod": Color.WHITE})
	# the lift's headframe, and a skull sign either side of the stair head
	ds.append({"y": LIFT.y - 56.0, "k": "ftree", "nm": "lift_frame", "p": LIFT + Vector2(0, -56), "sc": 1.0, "mod": Color.WHITE})
	for lx2 in [-58.0, 58.0]:
		ds.append({"y": LIFT.y - 55.0, "k": "ftree", "nm": "lan_on" if lift_running() else "lan_off", "p": LIFT + Vector2(lx2, -118), "sc": 1.0, "mod": Color.WHITE})
	for ws in WARN_SIGNS:
		ds.append({"y": ws.y, "k": "ftree", "nm": "cl_signw2", "p": ws, "sc": 1.2, "mod": Color(0.7, 0.66, 0.68)})
		ds.append({"y": ws.y + 0.5, "k": "ftree", "nm": "warn_plate", "p": ws + Vector2(0, -24), "sc": 1.6, "mod": Color.WHITE})

func lift_running() -> bool:
	return not G.lift_stops().is_empty()

# the shaft and what hangs in it: a plank cage on four ropes once a guardian is down, boards and a skull till then
func draw_lift_shaft(vis: Rect2) -> void:
	if not vis.grow(200).has_point(LIFT): return
	Art.piece(cv, "lift_pit", LIFT, 1.0)
	if not lift_running():
		Art.piece(cv, "lift_boards", LIFT + Vector2(0, -28), 1.5)
		return
	var sway: float = sin(float(Time.get_ticks_msec()) / 900.0) * 1.0
	var dk: Vector2 = LIFT + Vector2(0, -28.0 + sway)
	Art.piece(cv, "lift_rail", dk + Vector2(0, -44), 1.0)
	Art.piece(cv, "lift_deck", dk, 1.0)
	for rx in [-36.0, 36.0]:
		cv.draw_line(Vector2(LIFT.x + rx * 0.8, LIFT.y - 160.0), dk + Vector2(rx, -60), Color("3a2a1c"), 4.0)
		cv.draw_line(Vector2(LIFT.x + rx * 0.8, LIFT.y - 160.0), dk + Vector2(rx, -60), Color("b89868"), 2.0)

# the runes let into the dais round the gate: dull till the gate's open, then they breathe
func dais_runes() -> void:
	if not G.s.ch1_done or room != "" or not Rect2(cam.position - Vector2(800, 520), Vector2(1600, 1040)).has_point(GATE): return
	var t: Texture2D = Art.tex("cinder_runes.png")
	if t != null: cv.draw_texture_rect(t, Rect2(CINDER_RUNES_AT, t.get_size() * 2.0), false, Color(1, 1, 1, 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) / 800.0)))

func landing_fx() -> void:
	if not Rect2(cam.position - Vector2(700, 420), Vector2(1400, 840)).has_point(LANDING_FIRE): return
	var tms := float(Time.get_ticks_msec())
	for k in 5:
		var ph: float = fposmod(tms / 700.0 + float(k) * 0.2, 1.0)
		var fp: Vector2 = LANDING_FIRE + Vector2(sin(tms / 150.0 + float(k) * 2.0) * 6.0, -14.0 - ph * 26.0)
		draw_circle(fp, 6.0 * (1.0 - ph) + 1.0, Color(1.0, 0.75 - ph * 0.5, 0.2, 0.9 * (1.0 - ph)))
	draw_circle(LANDING_FIRE + Vector2(0, -12), 46.0, Color(1.0, 0.6, 0.2, 0.08))
	if lift_running():
		for lx2 in [-58.0, 58.0]: draw_circle(LIFT + Vector2(lx2, -130), 26.0, Color(1.0, 0.8, 0.35, 0.10 + 0.03 * sin(tms / 260.0 + lx2)))

# Tolly's chalkboard: where they're biting today, by season, weather and hour, and how the catch log stands
func shack_board() -> void:
	var se: int = G.season()
	var hr: float = float(G.s.time)
	var lines: Array = [{"who": "", "text": "Tolly's chalkboard, in a careful round hand: WHERE THEY'RE BITING."}]
	var tip: String = ["Spring: the river runs high and cold. Try the ford and below the falls.", "Summer: the sea's warm. Off the end of the pier at Lantern Quay.",
		"Autumn: the ponds are fat before the frost. The mill pond on the farm, and here.", "Winter: the pasture pond freezes. Cut a hole in it."][se]
	lines.append({"who": "Tolly", "text": tip})
	if int(G.s.wx) in [1, 2]: lines.append({"who": "Tolly", "text": "Rain today! The river fish come up to it. Best day all season for the river."})
	elif hr < 9.0: lines.append({"who": "Tolly", "text": "First light: the pond fish feed at the edges. Cast close in."})
	elif hr >= 19.0: lines.append({"who": "Tolly", "text": "After dark the river's busier than the ponds. Bring a lantern."})
	lines.append({"who": "", "text": "Under it, your catch log: %d of %d kinds." % [G.s.get("catch", {}).size(), G.LOG_ORDER.size()]})
	say_lines(lines)

func harbour_targets(list: Array, pp: Vector2) -> void:
	if pp.y < 3580.0: return
	if pp.distance_to(DEPTH_BOARD) < 140.0: list.append({"id": "lx:depth", "pos": DEPTH_BOARD + Vector2(0, 30), "r": 56.0, "label": "Read the depth board"})
	if pp.distance_to(LIFT) < 170.0: list.append({"id": "lx:lift", "pos": LIFT + Vector2(0, 20), "r": 84.0, "label": "Ride the lift" if lift_running() else "The lift (boarded up)"})
	for ws in WARN_SIGNS:
		if pp.distance_to(ws) < 90.0: list.append({"id": "lx:warn", "pos": ws + Vector2(0, 14), "r": 44.0, "label": "Read the warning"})
	if pp.distance_to(CAMP_STASH) < 140.0: list.append({"id": "lx:stash", "pos": CAMP_STASH + Vector2(0, 30), "r": 56.0, "label": "Open the camp stash (your farm chest)"})

# the lift: every guardian you beat opens the stop below it. Deepest first, so A takes you back to where you were
func lift_menu() -> void:
	var stops: Array = G.lift_stops()
	if stops.is_empty():
		say_lines([{"who": "", "text": "The shaft is boarded over, with a skull nailed to the boards."},
			{"who": "", "text": "It opens when the floor 5 guardian falls: %s. After that it stops below every guardian you beat." % G.BOSSES[0].n}]); return
	var its: Array = []
	stops.reverse()
	var last: int = int(G.s.get("lift_last", 0))      # where you got off last time is the first thing offered
	if last in stops and last != int(stops[0]): stops.erase(last); stops.push_front(last)
	for fl in stops: its.append({"label": "Floor %d   ·   %s%s" % [fl, G.realm(int(fl)).n, "   (last time)" if int(fl) == last else ""], "id": "f%d" % fl})
	if G.flag_get("vow_seen"): its.append({"label": "Vows  (%d kept)" % G.vows().size(), "id": "vow"})
	its.append({"label": "Not now", "id": "no"})
	open_menu("The lift", its, func(i):
		if String(i).begins_with("f"): Sfx.play("open"); G.s["lift_last"] = int(String(i).substr(1)); go_fight("descent", int(String(i).substr(1)))
		elif i == "vow": call_deferred("vow_menu")
		return false)

func depth_board() -> void:
	var db: int = int(G.s.descent_best)
	var nb: int = (db / 5 + 1) * 5
	var lines: Array = [{"who": "", "text": "Chalked on the board in a dozen hands: who went down, how far, and who came back."}]
	if db <= 0: lines.append({"who": "", "text": "Your name isn't up yet. The first guardian waits on floor 5: %s." % G.BOSSES[0].n})
	else:
		lines.append({"who": "", "text": "Your deepest: floor %d, in %s. Next guardian: floor %d, %s." % [db, G.realm(db).n, nb, G.BOSSES[clampi(nb / 5 - 1, 0, G.BOSSES.size() - 1)].n]})
	lines.append({"who": "", "text": "Under that, in a different chalk: TODAY IT LIKES THE %s." % String(G.TOTEMS[G.tot_today()].n).to_upper()})
	lines.append({"who": "", "text": "The Old Mine, up on the farm: your deepest is floor %d." % int(G.s.mine_best)})
	lines.append({"who": "", "text": ("The lift stops at floors %s." % ", ".join(PackedStringArray(G.lift_stops().map(func(x): return str(x))))) if lift_running() else "The lift opens once the floor 5 guardian is beaten."})
	say_lines(lines)

func lx_after_world() -> void:
	landing_fx()

func on_cliff_face(p: Vector2) -> bool:
	if p.y < BAND_Y0: return river_d(p) < 12.0
	return p.y > HILL_FACE_Y - 6.0 and p.y < HILL_FACE_Y + 146.0 and p.x > HILL.position.x - 12.0 and p.x < HILL.end.x + 12.0
