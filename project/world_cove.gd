extends "res://world_wood.gd"
# ---------------------------------------------------------------- Tidal Cove (v0.61)
# A beach past the lighthouse, built round the tide. Room "cove" is a scrolling zone like Thornwood; "seacave" is
# an ordinary room behind it. The still ground is one baked picture (tools/bake_cove.py: keep `sea_hi` and the
# pools in step with it); the sea is drawn over it live, so low water really uncovers the flats.
#
#   Rock pools   four, two catches each a tide, with fish found nowhere else (G.TIDE_FISH)
#   Shells       two kinds a season, eight for the shell book in the Journal
#   The wreck    one find a week, at low water
#   The sea cave reached over the flats; the crescentfin's pool, a chest, and what the first lamp was for
#   The boat     mended with driftwood, it rows to the old boathouse in Brookside: the way in you earn
# Rules and tables are in g.gd ("Tidal Cove (v0.61)").

const CV := Vector2(1792, 1024)
const CV_FOOT := 176.0                       # the foot of the cliff
const CV_HEADS := [Rect2(1140, 0, 192, 280), Rect2(1636, 0, 192, 280)]
const CV_POOLS := [[Vector2(400, 700), Vector2(68, 38)], [Vector2(930, 690), Vector2(52, 38)], [Vector2(1250, 560), Vector2(68, 38)], [Vector2(1590, 480), Vector2(52, 38)]]
const CV_IN := Vector2(40, 372)              # west: the steps from Lantern Quay
const CV_SAFE := Vector2(980, 330)           # where the sea puts you if it catches you out
const CV_WRECK := Vector2(690, 668)
const CV_CAVE := Vector2(1484, 186)
const CV_BOAT := Vector2(1060, 512)
const CV_BOARD := Vector2(176, 316)
const CV_PALMS := [[Vector2(120, 268), "cv_coco1", 1.0], [Vector2(312, 246), "cv_palm1", 0.95], [Vector2(420, 282), "cv_coco0", 1.05], [Vector2(716, 256), "cv_palm0", 1.0],
	[Vector2(880, 288), "cv_coco1", 0.95], [Vector2(1086, 262), "cv_palm1", 1.05]]
const CV_BUSH := [[Vector2(48, 214), "cv_bush0"], [Vector2(222, 206), "cv_bush1"], [Vector2(560, 212), "cv_bush0"], [Vector2(640, 204), "cv_bush2"], [Vector2(990, 210), "cv_bush1"]]
const COVE_DOOR := Vector2(5330, 4396)       # the east end of Lantern Quay
# what's come down off the headlands: it breaks up the corners where rock meets water
const CV_TUMBLE := [["cv_rockB", Vector2(1150, 292), 0.9], ["cv_rockA", Vector2(1196, 302), 1.25], ["cv_rockB", Vector2(1246, 296), 0.8], ["cv_rockA", Vector2(1290, 306), 1.05], ["cv_rockB", Vector2(1338, 296), 1.3], ["cv_rockA", Vector2(1346, 246), 0.8], ["cv_rockB", Vector2(1340, 212), 0.65], ["cv_rockA", Vector2(1420, 196), 0.6], ["cv_rockB", Vector2(1588, 200), 0.7], ["cv_rockA", Vector2(1626, 232), 0.85],
	["cv_rockB", Vector2(1632, 282), 1.15], ["cv_rockA", Vector2(1676, 304), 1.2], ["cv_rockB", Vector2(1728, 294), 0.85], ["cv_rockA", Vector2(1776, 304), 1.1]]
var cove_exit := "quay"
var cv_turn := -1.0                          # the tide a moment ago, to say when it turns

func sea_hi(x: float) -> float:
	var k: float = smoothstep(0.0, 1.0, clampf((x - 1110.0) / 190.0, 0.0, 1.0))
	k = clampf(k + 0.22 * k * (1.0 - k) * (sin(x * 0.17) + 0.6 * sin(x * 0.39 + 1.0)), 0.0, 1.0)      # it nibbles at the point
	return (560.0 + 26.0 * sin(x * 0.006) + 12.0 * sin(x * 0.017 + 1.0)) * (1.0 - k) + 150.0 * k

func sea_lo(x: float) -> float: return 862.0 + 18.0 * sin(x * 0.007 + 2.0) + 10.0 * sin(x * 0.019)

# where the water's edge is now
func cove_sea(x: float) -> float: return lerpf(sea_hi(x), sea_lo(x), smoothstep(0.0, 1.0, G.tide_out()))

func cove_land(p: Vector2) -> bool:
	if p.x < 24.0 or p.x > CV.x - 24.0 or p.y < CV_FOOT + 14.0: return false
	for r in CV_HEADS: if (r as Rect2).grow(10.0).has_point(p): return false
	return true

func cove_blocked(p: Vector2) -> bool:
	if not cove_land(p) or p.y > cove_sea(p.x) - 8.0: return true
	for q in CV_POOLS: if ((p - Vector2(q[0])) / (Vector2(q[1]) + Vector2(8, 8))).length() < 1.0: return true
	if ((p - (CV_WRECK + Vector2(0, -14))) / Vector2(104, 30)).length() < 1.0: return true
	if ((p - (CV_BOAT + Vector2(0, -10))) / Vector2(56, 20)).length() < 1.0: return true
	if p.distance_to(CV_BOARD + Vector2(0, -4)) < 18.0: return true
	for t in CV_PALMS: if p.distance_to(Vector2(t[0]) + Vector2(0, -8)) < 13.0: return true
	return false

func cove_go(by: String) -> void:
	cove_exit = by
	enter_room("cove")

func cove_leave(by: String) -> void:
	cove_exit = by
	Sfx.play("door")
	travel(leave_room_now, "left" if by == "quay" else "down")

# ---------------------------------------------------------------- hooks
func vx_owns(r: String) -> bool: return r in ["cove", "seacave"] or super(r)

func vx_blocked(p: Vector2) -> bool:
	if room == "cove": return cove_blocked(p)
	if room == "seacave": return p.y < 296.0 or ((p - SC_POOL) / (SC_POOL_R + Vector2(12, 10))).length() < 1.0
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	if room == "cove": return Vector2(clampf(focus.x, 640.0, CV.x - 640.0), clampf(focus.y, 360.0, CV.y - 360.0))
	return super(focus)

func vx_node_ok(i: int) -> bool:
	if room != "cove": return true
	var p: Vector2 = WILD_NODES.cove[i]
	return p.y < cove_sea(p.x) - 14.0

func vx_node_sc(it: String) -> float:
	if room != "cove": return 1.6
	return 1.0 if it == "driftwood" else 0.75

func vx_door_out(r: String) -> Vector2:
	if r in ["cove", "seacave"]: return BOATHOUSE + Vector2(0, 54) if cove_exit == "boat" and r == "cove" else COVE_DOOR + Vector2(-40, 0)
	return super(r)

func door_face(r: String) -> Vector2:
	if r == "cove": return Vector2.DOWN if cove_exit == "boat" else Vector2.LEFT
	return super(r)

func vx_scene_enter(r: String) -> void:
	if r == "cove":
		cv_turn = -1.0
		if cove_exit == "boat": P.pos = CV_BOAT + Vector2(-78, 0); P.face = Vector2.LEFT
		else: P.pos = CV_IN + Vector2(40, 0); P.face = Vector2.RIGHT
		toast("Tidal Cove. The sea's %s." % ("out, %s" % G.tide_text() if G.tide_low() else "in, and " + G.tide_text()) , 3.0)
		G.s.flags["cove_seen"] = true
	super(r)

func vx_tick(dt: float) -> void:
	if room == "cove": cove_tick(dt)
	super(dt)

# the tide comes in at walking pace: it walks you up the beach ahead of it, and if there's no beach there, it
# carries you round to where there is
func cove_tick(dt: float) -> void:
	var out: float = G.tide_out()
	if cv_turn >= 0.98 and out < 0.98: toast("The tide's turned. The flats will be under in an hour.", 3.5); Sfx.play("splash", -6.0)
	elif cv_turn >= 0.0 and cv_turn < 0.98 and out >= 0.98: toast("Low water. The rock pools are bare, %s." % G.tide_text(), 3.5)
	cv_turn = out
	if mode != "play" or P.pos.y <= cove_sea(P.pos.x) - 8.0: return
	var up: Vector2 = P.pos + Vector2(0, -170.0 * dt)
	if not cove_land(up):
		if Tr.busy(): return
		travel(func(): P.pos = CV_SAFE; P.face = Vector2.DOWN, "fade", false)
		toast("The sea picks you up and puts you back on the beach, politely.", 3.5); Sfx.play("splash")
		return
	P.pos = up
	# round anything in the way
	for q in CV_POOLS: if ((P.pos - Vector2(q[0])) / (Vector2(q[1]) + Vector2(8, 8))).length() < 1.0: P.pos.x += signf(P.pos.x - Vector2(q[0]).x + 0.01) * 170.0 * dt

# ---------------------------------------------------------------- the valley side
func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["cove steps"] = COVE_DOOR + Vector2(-40, 0)
	return pts

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(COVE_DOOR) < 150.0: list.append({"id": "wd:cove", "pos": COVE_DOOR, "r": 80.0, "label": "Beach steps to Tidal Cove  (%s)" % G.tide_text()})

func vx_world_interact(id: String) -> bool:
	if id == "wd:cove": cove_go("quay"); return true
	return super(id)

func lx_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if not G.flag_get("cove_boat"): return
	for t in list: if String(t.id) == "lx:boathouse": t.label = "Row round to Tidal Cove  (%s)" % G.tide_text()

func lx_interact(id: String) -> bool:
	if id == "lx:boathouse" and G.flag_get("cove_boat"): cove_go("boat"); return true
	return super(id)

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	lab.call(COVE_DOOR, "Tidal Cove", Color("e0b878"))

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	if vr.grow(120).has_point(COVE_DOOR):
		up("a11_sign", COVE_DOOR + Vector2(-34, -28), 1.1)
		for i in 5:
			var st := Rect2(COVE_DOOR + Vector2(-26.0 + float(i) * 13.0, -18.0 + float(i) * 3.0), Vector2(12, 38))
			draw_rect(st, Color("3e2a18")); draw_rect(st.grow(-2.0), Color("8a5f36") if i % 2 == 0 else Color("7a522e")); draw_rect(Rect2(st.position + Vector2(2, 2), Vector2(2, 34)), Color("a97c4c"))
		var k: float = label_fade(COVE_DOOR, 160.0, 300.0)
		if k > 0.02 and P.pos.distance_to(COVE_DOOR) > 70.0: Art.otext(self, ThemeDB.fallback_font, COVE_DOOR + Vector2(-30, 44), "Tidal Cove", 13, Color(1.0, 0.88, 0.54, k))

# ---------------------------------------------------------------- what you can do there
func vx_room_target(pp: Vector2) -> Dictionary:
	var l: Array = []
	if room == "cove":
		wild_targets(l)
		l = l.filter(func(t): return String(t.id) != "r:out")
		cove_targets(l, pp)
		return pick_target(l, pp)
	if room == "seacave":
		l.append({"id": "sc:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to the cove" if cave_dry() else "Wade out through the surf  (15 energy)"})
		l.append({"id": "sc:pool", "pos": SC_POOL + Vector2(0, SC_POOL_R.y + 22.0), "r": 84.0, "label": ("Fish the still pool" if G.pool_left(9) > 0 else "The still pool  (quiet until the next tide)")})
		l.append({"id": "sc:chest", "pos": SC_CHEST + Vector2(0, 30), "r": 60.0, "label": "A sea chest" if not G.flag_get("cave_float") else "The sea chest (empty)"})
		l.append({"id": "sc:wall", "pos": SC_WALL + Vector2(0, 40), "r": 70.0, "label": "Marks on the wall"})
		return pick_target(l, pp)
	return super(pp)

func cove_targets(l: Array, pp: Vector2) -> void:
	l.append({"id": "cv:quay", "pos": CV_IN, "r": 66.0, "label": "Up the steps to Lantern Quay"})
	l.append({"id": "cv:board", "pos": CV_BOARD + Vector2(0, 26), "r": 50.0, "label": "Tide board: %s" % G.tide_text()})
	l.append({"id": "cv:boat", "pos": CV_BOAT + Vector2(0, 14), "r": 92.0, "label": "Row to the Brookside boathouse" if G.flag_get("cove_boat") else "A holed rowing boat  (%d of %d driftwood)" % [mini(G.BOAT_WOOD, int(G.s.crops.get("driftwood", 0))), G.BOAT_WOOD]})
	for i in CV_POOLS.size():
		var c: Vector2 = CV_POOLS[i][0]
		if cove_sea(c.x) < c.y + 60.0: continue
		var left: int = G.pool_left(i)
		l.append({"id": "cv:pool:%d" % i, "pos": c + (pp - c).limit_length(70.0), "r": 46.0, "label": "Fish the rock pool" if left > 0 else "This pool's quiet until the next tide"})
	if cove_sea(CV_WRECK.x) > CV_WRECK.y + 40.0:
		l.append({"id": "cv:wreck", "pos": CV_WRECK + Vector2(0, 18), "r": 100.0, "label": "Search the wreck" if G.wreck_ready() else "The wreck  (searched this week)"})
	l.append({"id": "cv:cave", "pos": CV_CAVE + Vector2(0, 26), "r": 70.0, "label": "Into the sea cave"})
	if pp.y > cove_sea(pp.x) - 58.0: l.append({"id": "cv:surf", "pos": pp + Vector2(0, 30), "r": 40.0, "label": "Fish the surf"})

func vx_interact(id: String) -> bool:
	if room == "cove": return cove_interact(id)
	if room == "seacave": return cave_interact(id)
	return super(id)

func cove_interact(id: String) -> bool:
	if id.begins_with("cv:pool:"):
		var i: int = int(id.substr(8))
		if G.pool_left(i) <= 0: toast("You've had the best of this one. The next tide fills it again.", 2.5); return true
		G.pool_use(i)
		P.face = (Vector2(CV_POOLS[i][0]) - P.pos).normalized()
		start_fish(false); fs["tide"] = true
		return true
	match id:
		"cv:quay": cove_leave("quay"); return true
		"cv:surf": P.face = Vector2.DOWN; start_fish(true); return true
		"cv:board":
			say_lines([{"who": "Tide board", "text": "LOW WATER %s. Right now it's %s." % [G.LOW_TEXT, G.tide_text()]},
				{"who": "", "text": "Under that, in Odo's hand: \"Pools, wreck and cave at LOW only. The sea always gives you back, but it doesn't ask where you wanted to go.\""}])
			return true
		"cv:boat":
			if G.flag_get("cove_boat"): cove_leave("boat"); return true
			if int(G.s.crops.get("driftwood", 0)) < G.BOAT_WOOD:
				say_lines([{"who": "", "text": "A rowing boat with a hole you could post a cat through. T.B. is painted on the stern."},
					{"who": "", "text": "The oars are sound. %s It washes up along the beach." % G.boat_mend()}]); return true
			toast(G.boat_mend(), 4.5); Sfx.play("secret", -3.0); G.save()
			return true
		"cv:wreck":
			if not G.wreck_ready(): toast("Nothing new has worked loose. Give the sea a week.", 2.5); return true
			var first: bool = not G.flag_get("wreck_seen")
			G.set_flag("wreck_seen")
			var got: Array = G.wreck_take()
			if first: say_lines([{"who": "", "text": "The Marrow Lass, by what's left of her nameboard. She came in on a dark night, looking for a lamp that wasn't lit."},
				{"who": "", "text": "The sea works something loose from her every week. (+1 %s.)" % String(got[1])}])
			else: toast("Loose this week: %s." % String(got[1]), 3.5)
			Sfx.play("secret", -4.0); G.save()
			return true
		"cv:cave": enter_room("seacave"); return true
	return false

# ---------------------------------------------------------------- the sea cave
const SC_POOL := Vector2(640, 420)
const SC_POOL_R := Vector2(128, 50)
const SC_CHEST := Vector2(900, 336)
const SC_WALL := Vector2(400, 300)

func cave_dry() -> bool: return cove_sea(CV_CAVE.x) > CV_CAVE.y + 60.0

func cave_interact(id: String) -> bool:
	match id:
		"sc:out":
			var sp: Vector2 = CV_CAVE + Vector2(0, 34)
			if not cave_dry():
				G.s.en = maxf(0.0, float(G.s.en) - 15.0); sp = CV_SAFE
				toast("Cold, loud, and over quickly. You come out up the beach.", 3.0); Sfx.play("splash")
			room_via = {"room": "cove", "pos": sp, "face": Vector2.DOWN}
			leave_room(); return true
		"sc:pool":
			if G.pool_left(9) <= 0: toast("Nothing moves. The next tide will bring something in.", 2.5); return true
			G.pool_use(9); P.face = Vector2.UP
			start_fish(false); fs["tide"] = true; fs["cave"] = true
			return true
		"sc:chest":
			if G.flag_get("cave_float"): toast("Empty but for sand.", 1.8); return true
			G.set_flag("cave_float"); G.inv_add("crops", "pearl", 1)
			say_lines([{"who": "", "text": "Rope, a rusted hook, and a green glass float wrapped in a jumper with one sleeve darned in a different blue."},
				{"who": "", "text": "The float goes on your line. (+1 pearl. Sea fish bite a little sooner, for good.)"}])
			Sfx.play("secret", -3.0); G.save(); return true
		"sc:wall":
			say_lines([{"who": "", "text": "Someone has scratched a picture above the tide line: a tower, a lamp, and boats coming in along its light. There's a mark for every boat."},
				{"who": "", "text": "Near the end the lamp is drawn dark. There's one more boat after it, on its side."},
				{"who": "", "text": "Below, newer and neater: \"Never again. Odo B.\"" if not G.flag_get("lantern_lit") else "Below, newer and neater: \"Never again. Odo B.\" And newer than that, still pale in the rock, the lamp drawn lit."}])
			return true
	return false

func vx_draw_back() -> void:
	if room != "seacave": super(); return
	cave_back()
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	# the pool, alive: rings from the drips, and light moving on it
	for i in 2:
		var rk: float = fposmod(t * 0.35 + float(i) * 0.5, 1.0); var rc: Vector2 = SC_POOL + [Vector2(-46, -6), Vector2(38, 10)][i]
		draw_polyline(_ellipse(rc, Vector2(34, 12) * rk), Color(0.80, 1.0, 0.98, 0.55 * (1.0 - rk)), 2.0)
	for i in 12:
		var q := SC_POOL + Vector2(sin(t * 0.4 + float(i) * 1.9) * 104.0, cos(t * 0.33 + float(i) * 2.7) * 34.0)
		draw_rect(Rect2((q / 2.0).floor() * 2.0, Vector2(2, 2)), Color(0.7, 1.0, 0.95, 0.35 + 0.3 * sin(t * 2.0 + float(i))))
	# the scratched picture: a tower, its light, and the boats
	var ink := Color(0.86, 0.92, 0.90, 0.62)
	var w: Vector2 = SC_WALL + Vector2(-64, -92)
	for i in 4: draw_rect(Rect2(w + Vector2(-22.0 + float(i) * 6.0, -16.0 + float(i) * 4.0), Vector2(204.0 - float(i) * 12.0, 74.0 - float(i) * 8.0)), Color(0.34, 0.42, 0.48, 0.16))
	draw_polyline(PackedVector2Array([w + Vector2(0, 40), w + Vector2(4, 8), w + Vector2(16, 8), w + Vector2(20, 40)]), ink, 2.0)
	draw_rect(Rect2(w + Vector2(5, 0), Vector2(10, 8)), ink, G.flag_get("lantern_lit"), -1.0 if G.flag_get("lantern_lit") else 2.0)
	for i in 5:
		var bp: Vector2 = w + Vector2(42.0 + float(i) * 22.0, 30.0 + float(i % 2) * 6.0)
		if i == 4: draw_polyline(PackedVector2Array([bp + Vector2(0, -6), bp + Vector2(8, 0), bp + Vector2(2, 8)]), ink, 2.0)
		else: draw_polyline(PackedVector2Array([bp, bp + Vector2(4, 6), bp + Vector2(12, 6), bp + Vector2(16, 0), bp]), ink, 2.0); draw_line(bp + Vector2(8, 0), bp + Vector2(8, -9), ink, 2.0)

func room_pieces(r: String) -> Array:
	if r == "seacave": return [["cr_chest", SC_CHEST.x, SC_CHEST.y, 1.5, true], ["cc_rock4", 330, 392, 1.8, true], ["cc_rock4", 960, 470, 1.4, true], ["cv_rockA", 300, 560, 1.3, true],
		["cv_rockB", 966, 584, 1.2, true], ["cv_drift1", 480, 548, 1.3, false], ["na_fishnet", 806, 330, 1.6, false]]
	return super(r)

# ---------------------------------------------------------------- the shell book
func journal_book_cells() -> Array:
	var out: Array = super()
	var head := "The shell book  (%d/%d)" % [G.s.get("shells", {}).size(), G.SHELLS.size()]
	for k in G.SHELLS:
		var has: bool = G.s.get("shells", {}).has(k)
		out.append({"book": head, "n": G.item_name(k) if has else "???", "c": -1, "icon": String(G.FORAGE[k].icon), "dim": not has,
			"lines": ["From Tidal Cove's beach, in %s." % String(G.SEASONS[int(G.FORAGE[k].se[0])]).to_lower() if has else "Washes up at Tidal Cove in %s." % String(G.SEASONS[int(G.FORAGE[k].se[0])]).to_lower()]})
	while out.size() % PG_PER != 0: out.append({"pad": true, "n": "", "book": head})
	return out

# ---------------------------------------------------------------- drawing
# the sea (v2.8): a tile of open water, then what's between it and the sand, in columns 4 wide hung from the tide line.
# sea_ys[i] says how far down column i each distance from the shore is reached, so the shallows keep their width round
# the point and along the headlands. It's worked out again only when the tide has moved 4 px.
const SEA_COL := 4.0
const SEA_D := [0.0, 4.0, 8.0, 14.0, 24.0, 40.0, 62.0, 92.0, 128.0, 232.0]
var sea_ys: Array = []          # one PackedFloat32Array a column
var sea_key := -9999
func sea_lay() -> void:
	var k: int = roundi(cove_sea(400.0) / 4.0)
	if k == sea_key and not sea_ys.is_empty(): return
	sea_key = k; sea_ys.clear()
	var n: int = int(CV.x / SEA_COL) + 1; var top := PackedFloat32Array()
	for i in n:
		var x: float = float(i) * SEA_COL; var y: float = maxf(cove_sea(x), CV_FOOT - 4.0)
		for r in CV_HEADS: if x > r.position.x + 4.0 and x < r.end.x - 4.0: y = maxf(y, r.end.y - 6.0)
		top.append(floorf(y / 2.0) * 2.0)
	for i in n:
		var col := PackedFloat32Array([top[i]])
		for q in range(1, SEA_D.size()):
			var d: float = SEA_D[q]; var rad: int = int(d / SEA_COL); var st: int = maxi(1, rad / 6); var y: float = top[i] + d
			for j in range(-(rad / st) * st, rad + 1, st):
				if i + j >= 0 and i + j < n: y = maxf(y, top[i + j] + sqrt(maxf(0.0, d * d - float(j * j) * 16.0)))
			col.append(maxf(roundf(y / 2.0) * 2.0, col[q - 1]))
		sea_ys.append(col)

func draw_cove_sea(o: Vector2, tms: float) -> void:
	var deep: Texture2D = Art.tex("sea_deep.png"); var rim: Texture2D = Art.tex("sea_edge.png")
	if deep == null or rim == null: return
	sea_lay()
	var bot: float = minf(o.y + 740.0, CV.y + 40.0); var drift: float = floorf(tms / 260.0); var last: int = SEA_D.size() - 1
	for i in range(maxi(0, int((o.x - 16.0) / SEA_COL)), mini(sea_ys.size(), int((o.x + 1300.0) / SEA_COL) + 1)):
		var x: float = float(i) * SEA_COL; var c: PackedFloat32Array = sea_ys[i]
		if c[0] > bot: continue
		var u: float = fposmod(x / 2.0, 256.0); var du: float = fposmod(x / 2.0 + drift, 256.0)
		var ty: float = maxf(c[7], floorf((o.y - 20.0) / 2.0) * 2.0)
		while ty < bot:                                  # open water, in pieces that never cross the tile's end
			var v0: float = fposmod(ty / 2.0, 256.0); var h: float = minf(bot - ty, (256.0 - v0) * 2.0)
			draw_texture_rect_region(deep, Rect2(x, ty, SEA_COL, h), Rect2(du, v0, 2, h / 2.0)); ty += h
		var sw: float = roundf(sin(tms / 900.0 + x * 0.012) * 2.0) * 2.0
		if c[last] - c[0] <= 236.0: draw_texture_rect_region(rim, Rect2(x, c[0] + sw, SEA_COL, 232), Rect2(u, 0, 2, 116)); continue
		for q in last:
			var h2: float = c[q + 1] - c[q]
			if h2 > 0.0 and c[q] < bot and c[q + 1] > o.y - 20.0: draw_texture_rect_region(rim, Rect2(x, c[q] + sw, SEA_COL, h2), Rect2(u, SEA_D[q] / 2.0 + (116.0 if q > 1 and h2 > (SEA_D[q + 1] - SEA_D[q]) * 1.6 else 0.0), 2, (SEA_D[q + 1] - SEA_D[q]) / 2.0))

func vx_draw_zone(f: Font) -> void:
	if room != "cove": super(f); return
	var tms := float(Time.get_ticks_msec())
	var o: Vector2 = cam.position - Vector2(640, 360)
	var winter: bool = G.season() == 3
	draw_texture_rect(Art.tex("cove_ground.png"), Rect2(Vector2.ZERO, CV), false, Color(0.90, 0.95, 1.02) if winter else Color.WHITE)
	Art.piece(self, "cv_cave", CV_CAVE, 1.3)
	draw_wild_room()
	draw_cove_sea(o, tms)
	# light in the pools while they're bare
	for q in CV_POOLS:
		var c: Vector2 = q[0]
		if cove_sea(c.x) < c.y: continue
		for i in 3:
			var ph: float = fposmod(tms / 2200.0 + float(i) * 0.37 + c.x, 1.0)
			draw_arc(c + Vector2(cos(float(i) * 2.1 + c.x) * 26.0, sin(float(i) * 2.9) * 10.0), 3.0 + ph * 9.0, 0, TAU, 12, Color(1, 1, 1, 0.26 * (1.0 - ph)), 1.2)
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for t in CV_PALMS: add.call(t[1], Vector2(t[0]) + Vector2(0, 8), t[2])
	for t in CV_BUSH: add.call(t[1], t[0], 1.0)
	add.call("a13_board", CV_BOARD, 1.6)
	add.call("a13_post", CV_IN + Vector2(4, -34), 0.9)
	add.call("cv_wreck", CV_WRECK + Vector2(0, 16), 1.0)
	for q in CV_TUMBLE: add.call(q[0], q[1], q[2])
	add.call("cv_rockA", Vector2(1376, 300), 1.2); add.call("cv_rockB", Vector2(1606, 318), 1.0); add.call("cv_rockA", Vector2(1716, 700), 1.0); add.call("cv_drift0", Vector2(334, 520), 1.1)
	var afloat: bool = G.flag_get("cove_boat")
	add.call("a13_boat", CV_BOAT + Vector2(0, 8), 1.25, Color.WHITE if afloat else Color(0.72, 0.70, 0.70))
	# crabs, out on the wet sand and off again if you come near
	for i in 4:
		var h := Vector2(300.0 + float(i) * 380.0, 760.0 + float(i % 2) * 46.0)
		if cove_sea(h.x) < h.y + 20.0: continue
		var run: float = sin(tms / 1700.0 + float(i) * 2.0) * 40.0
		var away: float = clampf(1.0 - P.pos.distance_to(h) / 150.0, 0.0, 1.0)
		var cp: Vector2 = h + Vector2(run + signf(h.x - P.pos.x) * away * 90.0, 0)
		if away < 0.92: add.call("f_i_crab", cp + Vector2(0, absf(sin(tms / 90.0)) * -2.0 * (0.3 + away)), 0.62)
	fauna_ds(ds)
	if pet_follows(): ds.append({"y": pet_pos.y, "k": "pet"})
	ds.append({"y": P.pos.y + 8.0, "k": "me"})
	up_take(ds)
	ds.sort_custom(func(a, b): return a.y < b.y)
	Art.flat = false
	for e in ds:
		match String(e.k):
			"f": e.f.call()
			"p":
				# anything standing in the sea is drawn down to the waterline, with foam where it breaks
				var wet: float = e.p.y - cove_sea(e.p.x)
				if wet <= 4.0 or String(e.nm) == "f_i_crab": Art.piece(self, e.nm, e.p, e.sc, e.mod)
				else:
					var ar: Dictionary = Art.atlas[e.nm]
					var sc2: float = float(e.sc)
					var cut: float = minf(wet * 0.4, 34.0 if String(e.nm) == "cv_wreck" else 14.0)
					var wide: float = float(ar.r[2]) * sc2
					var tall: float = float(ar.r[3]) * sc2 - cut
					draw_texture_rect_region(Art.tex(ar.f), Rect2(e.p.x - wide * 0.5, e.p.y - cut - tall, wide, tall), Rect2(ar.r[0], ar.r[1], ar.r[2], tall / sc2), e.mod)
					for i in 2:
						var fw: float = wide * (0.40 - 0.07 * float(i))
						var fy: float = e.p.y - cut + float(i) * 7.0
						var fl := PackedVector2Array()
						for k in 9: fl.append(Vector2(e.p.x + lerpf(-fw, fw, float(k) / 8.0), fy + 5.0 * sin(PI * float(k) / 8.0) + sin(tms / 500.0 + float(k)) * 1.4))
						draw_polyline(fl, Color(0.95, 0.98, 1.0, 0.7 - 0.35 * float(i)), 2.5)
			"pet":
				var ph2: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(ph2.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, tms, 1.5)
				Art.ds(self, f, pet_pos + Vector2(-40, -34), String(ph2.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"me":
				draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				draw_me(P.pos + Vector2(0, 8), tms)
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
