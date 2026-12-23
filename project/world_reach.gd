extends "res://world_end.gd"
# ---------------------------------------------------------------- Highland Ridge and Sunken Hollow (v1.1)
# Two late places, each a scrolling zone like Thornwood and Tidal Cove (tools/bake_reaches.py bakes the ground; keep
# the shapes below in step with it). Rules and tables are in g.gd ("Highland Ridge and Sunken Hollow").
#
#   HIGHLAND RIDGE  above the mountain pass, on the snowline. Two terraces with a cliff between them.
#     Ways in    the goat track off the top of the pass; the goods line down to Fenn's hill, once you've mended it
#     Landmark   the Long Fall in the middle, and the High Beacon over it (a valley work: world_works.gd)
#     Only here  skysilver, snowbell and cloudberries, the tarn's fish, a bothy to rest in, a sledge
#     Hidden     a cave behind the fall
#   SUNKEN HOLLOW   under an arch at the back of the Hollow Fen. A drowned temple with a lamp at each corner of its court.
#     Ways in    the fen arch; the drowned stair up into the Lost Temple, once the choir's open
#     Landmark   the temple and its two stone keepers
#     Only here  lampglass, moon lilies and lantern caps, fish that only bite after dark, the vow stone in the choir

const HR := Vector2(3072, 1152)
const HR_TOP := 252.0
const HR_LIP := 540.0
const HR_FOOT := 726.0
const HR_STAIRS := [620.0, 2380.0]
const HR_TARN := Vector2(1530, 846)
const HR_TARN_R := Vector2(210, 84)
const HR_IN := Vector2(34, 978)
const HR_LADDER := Vector2(1100, 540)
const HR_BOTHY := Vector2(350, 470)
const HR_BEACON := Vector2(1960, 398)
const HR_LINE := Vector2(2920, 440)
const HR_SLED := Vector2(2470, 470)
const HR_FALLGAP := Vector2(1622, 744)
const HR_RUN := [Vector2(2470, 486), Vector2(2380, 520), Vector2(2380, 730), Vector2(2290, 920), Vector2(2050, 964), Vector2(1530, 1004), Vector2(900, 978), Vector2(620, 904), Vector2(300, 966), Vector2(130, 978)]
const HR_SEAMS := {"hr0": Vector2(980, 330), "hr1": Vector2(2690, 340), "hr2": Vector2(1230, 790)}
const HR_PINES := [[Vector2(110, 790), 1], [Vector2(206, 760), 0], [Vector2(420, 776), 0], [Vector2(490, 806), 1], [Vector2(790, 778), 0], [Vector2(890, 800), 1], [Vector2(1860, 790), 0], [Vector2(1950, 768), 1],
	[Vector2(2110, 776), 0], [Vector2(2560, 780), 0], [Vector2(2640, 812), 1], [Vector2(2840, 776), 0], [Vector2(2960, 830), 0], [Vector2(3020, 920), 1], [Vector2(130, 330), 0], [Vector2(214, 356), 1], [Vector2(560, 322), 1],
	[Vector2(690, 336), 0], [Vector2(1150, 316), 0], [Vector2(1340, 340), 1], [Vector2(1756, 330), 1], [Vector2(2180, 318), 0], [Vector2(2420, 330), 1], [Vector2(2580, 316), 0], [Vector2(2820, 322), 1], [Vector2(3010, 350), 0]]
const HR_ROCKS := [Vector2(40, 480), Vector2(760, 392), Vector2(1240, 490), Vector2(1700, 502), Vector2(2240, 376), Vector2(2600, 380), Vector2(700, 1050), Vector2(1330, 1064), Vector2(1880, 1050), Vector2(2480, 1060), Vector2(2880, 1010)]
const RIDGE_GATE := Vector2(1012, 372)       # the goat track, off the last bend of the pass
const LINE_DOOR := Vector2(4886, 2150)       # the goods line's lower end, on Fenn's hill

const SH := Vector2(2112, 1408)
const SH_LAND := [["e", 210, 1130, 230, 180], ["c", 360, 1080, 800, 850, 42], ["r", 780, 560, 1332, 900], ["r", 820, 330, 1292, 580], ["c", 1310, 760, 1660, 900, 38],
	["e", 1790, 960, 220, 160], ["e", 1660, 420, 190, 130], ["c", 1690, 500, 1760, 860, 36], ["e", 400, 480, 210, 140], ["e", 1056, 1180, 210, 120], ["c", 1056, 880, 1056, 1100, 38], ["c", 1810, 1080, 1810, 1196, 26]]
const SH_STONES := [Vector2(586, 556), Vector2(640, 574), Vector2(694, 590), Vector2(748, 604)]      # bare once the water drops
const SH_IN := Vector2(92, 1130)
const SH_DOOR := Vector2(1056, 436)
const SH_LAMPS := [Vector2(850, 622), Vector2(1262, 622), Vector2(1262, 856), Vector2(850, 856)]       # Ember, Tide, Gale, Stone
const SH_STATS := [Vector2(872, 536), Vector2(1240, 536)]
const SH_SEAMS := {"sh0": Vector2(1640, 330), "sh1": Vector2(370, 420), "sh2": Vector2(930, 1130)}
const SH_CARVE := Vector2(330, 1010)
const SH_PILLARS := [[Vector2(500, 960), 0], [Vector2(640, 1000), 3], [Vector2(700, 830), 1], [Vector2(820, 720), 2], [Vector2(1300, 720), 0], [Vector2(1420, 900), 1], [Vector2(1510, 770), 3], [Vector2(990, 1010), 2], [Vector2(1128, 960), 0], [Vector2(1660, 640), 1],
	[Vector2(1800, 700), 0], [Vector2(490, 400), 3], [Vector2(300, 540), 0], [Vector2(1560, 470), 2], [Vector2(1770, 370), 0]]
const SH_BUSH := [Vector2(120, 1010), Vector2(260, 1280), Vector2(420, 1200), Vector2(890, 1200), Vector2(1220, 1190), Vector2(1950, 900), Vector2(1700, 1070), Vector2(1920, 1060), Vector2(1510, 370), Vector2(1810, 440), Vector2(240, 430), Vector2(540, 520)]
const FEN_ARCH := Vector2(500, 256)
const STAIR_DOOR := Vector2(3618, 1000)      # the drowned stair, between the Lost Temple's lower circles
const CH_STAIR := Vector2(980, 330)
const CH_VOW := Vector2(640, 380)
const CH_WALL := Vector2(400, 300)

var reach_by := ""
var glide: Array = []
var glide_v := 0.0
var glide_k := ""
var sh_seq: Array = []                       # the lamps lit so far, in the order you lit them
var sh_level := 1.0                          # 1 the court's awash, 0 it's drained

# ---------------------------------------------------------------- the shapes
func ridge_blocked(p: Vector2) -> bool:
	if p.x < 26.0 or p.x > HR.x - 26.0 or p.y < HR_TOP or p.y > HR.y - 58.0: return true
	if p.y > HR_LIP and p.y < HR_FOOT:
		for sx in HR_STAIRS: if absf(p.x - float(sx)) < 52.0: return false
		return true
	if p.y <= HR_LIP:
		if absf(p.x - 1530.0) < 68.0 and absf(p.y - 424.0) > 30.0: return true
		if ((p - Vector2(1530, 330)) / Vector2(136, 56)).length() < 1.0: return true
	elif absf(p.x - HR_TARN.x) < 70.0 and p.y < HR_TARN.y: return true
	elif ((p - HR_TARN) / (HR_TARN_R + Vector2(12, 10))).length() < 1.0: return true
	if Rect2(HR_BOTHY + Vector2(-92, -96), Vector2(184, 92)).has_point(p): return true
	if ((p - (HR_BEACON + Vector2(0, -16))) / Vector2(66, 28)).length() < 1.0: return true
	if absf(p.y - (HR_LINE.y - 10.0)) < 12.0 and absf(absf(p.x - HR_LINE.x) - 40.0) < 16.0: return true
	for t in HR_PINES: if p.distance_to(Vector2(t[0]) + Vector2(0, -6)) < 14.0: return true
	for t in HR_ROCKS: if ((p - (Vector2(t) + Vector2(0, -8))) / Vector2(28, 16)).length() < 1.0: return true
	for k in HR_SEAMS: if ((p - (Vector2(HR_SEAMS[k]) + Vector2(0, -8))) / Vector2(28, 16)).length() < 1.0: return true
	return false

func hollow_land(p: Vector2, off: float) -> bool:
	for s in SH_LAND:
		match String(s[0]):
			"e": if ((p - Vector2(s[1], s[2])) / Vector2(float(s[3]) + off, float(s[4]) + off)).length() < 1.0: return true
			"r": if Rect2(s[1], s[2], s[3] - s[1], s[4] - s[2]).grow(off).has_point(p): return true
			"c": if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(s[1], s[2]), Vector2(s[3], s[4]))) < float(s[5]) + off: return true
	return G.flag_get("hollow_dry") and p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(540, 540), Vector2(800, 616))) < 26.0

func hollow_blocked(p: Vector2) -> bool:
	if p.x < 60.0 or p.x > SH.x - 70.0 or p.y > SH.y - 110.0 or not hollow_land(p, -8.0): return true
	if Rect2(906, 300, 300, 126).has_point(p): return true
	for q in SH_LAMPS: if ((p - (Vector2(q) + Vector2(0, -8))) / Vector2(26, 16)).length() < 1.0: return true
	for q in SH_STATS: if ((p - (Vector2(q) + Vector2(0, -18))) / Vector2(48, 28)).length() < 1.0: return true
	for q in SH_PILLARS: if ((p - (Vector2(q[0]) + Vector2(0, -8))) / Vector2(20, 13)).length() < 1.0: return true
	for q in SH_BUSH: if ((p - (Vector2(q) + Vector2(0, -8))) / Vector2(24, 14)).length() < 1.0: return true
	for k in SH_SEAMS: if ((p - (Vector2(SH_SEAMS[k]) + Vector2(0, -8))) / Vector2(28, 16)).length() < 1.0: return true
	return p.distance_to(SH_CARVE + Vector2(0, -8)) < 20.0

# somewhere to put a line in, from where you're standing: ZERO if there isn't
func reach_water(p: Vector2) -> Vector2:
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if room == "hollow" and not hollow_land(q, 0.0) and q.y > 210.0: return q
		if room == "ridge" and ((q - HR_TARN) / HR_TARN_R).length() < 1.0: return q
	return Vector2.ZERO

# ---------------------------------------------------------------- coming and going
func reach_go(r: String, by: String) -> void:
	reach_by = by
	enter_room(r)

# out of one of these into somewhere that isn't simply its front door
func reach_to(r: String, at: Vector2, face: Vector2, kind: String, by: String = "") -> void:
	Sfx.play("door")
	travel(func():
		reach_by = by; room_via = {}; room = r
		if r == "pass": room_out = MINE_DOOR + Vector2(0, 50); pass_init()
		elif r == "": last_area = ""
		else: room_out = door_out(r); vx_scene_enter(r)
		if at != Vector2.ZERO: P.pos = at; P.face = face
		if test_mode: npc_init()
		autosave(), kind)

func vx_owns(r: String) -> bool: return r in ["ridge", "hollow", "fallcave", "choir"] or super(r)

func vx_blocked(p: Vector2) -> bool:
	if room == "ridge": return ridge_blocked(p)
	if room == "hollow": return hollow_blocked(p)
	if room == "fallcave" or room == "choir":
		if p.y < 312.0: return true
		if room == "choir" and ((p - (CH_VOW + Vector2(0, -10))) / Vector2(40, 20)).length() < 1.0: return true
		return room == "fallcave" and ((p - Vector2(900, 372)) / Vector2(34, 20)).length() < 1.0
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	if room == "ridge": return Vector2(clampf(focus.x, 640.0, HR.x - 640.0), clampf(focus.y, 360.0, HR.y - 360.0))
	if room == "hollow": return Vector2(clampf(focus.x, 640.0, SH.x - 640.0), clampf(focus.y, 360.0, SH.y - 360.0))
	return super(focus)

func vx_node_sc(it: String) -> float:
	return 0.85 if room == "ridge" or room == "hollow" else super(it)

func vx_door_out(r: String) -> Vector2:
	match r:
		"ridge", "fallcave": return LINE_DOOR + Vector2(0, 44) if reach_by == "line" else MINE_DOOR + Vector2(0, 50)
		"hollow", "choir": return STAIR_DOOR + Vector2(0, 46) if reach_by == "stair" else FEN_DOOR + Vector2(40, 0)
	return super(r)

func vx_scene_enter(r: String) -> void:
	super(r)
	match r:
		"ridge":
			room_via = {}
			if reach_by == "line": P.pos = HR_LINE + Vector2(0, 40); P.face = Vector2.LEFT
			else: P.pos = HR_IN + Vector2(44, 0); P.face = Vector2.RIGHT
			G.s.flags["ridge_seen"] = true
			toast("Highland Ridge. %s" % ("Snow coming in sideways." if int(G.s.wx) == 3 else "You can see the whole valley from up here, and it looks like you could pick it up."), 3.0)
		"hollow":
			room_via = {}; sh_seq = []; sh_level = 0.0 if G.flag_get("hollow_dry") else 1.0
			if reach_by == "choir": P.pos = SH_DOOR + Vector2(0, 24); P.face = Vector2.DOWN
			else: P.pos = SH_IN + Vector2(44, 0); P.face = Vector2.RIGHT
			G.s.flags["hollow_seen"] = true
			if reach_by != "choir": toast("Sunken Hollow. %s" % ("Something's jumping, out in the dark." if G.is_dark() else "The water's so still it's got a sky in it."), 3.0)
		"choir":
			if reach_by == "stair": P.pos = CH_STAIR + Vector2(-10, 60); P.face = Vector2.LEFT
		"fallcave":
			if not G.flag_get("fallcave_seen"): G.set_flag("fallcave_seen"); Sfx.play("secret", -3.0)

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["goods line"] = LINE_DOOR + Vector2(0, 44); pts["drowned stair"] = STAIR_DOOR + Vector2(0, 46)
	return pts

func vx_pass_targets(list: Array) -> void:
	super(list)
	list.append({"id": "wr:ridge", "pos": RIDGE_GATE + Vector2(-34, 28), "r": 62.0, "label": "Up the goat track to Highland Ridge" if G.ridge_open() else "A goat track, up into the wind"})

func vx_pass_interact(id: String) -> bool:
	if id != "wr:ridge": return super(id)
	if not G.ridge_open():
		var l: Array = [{"who": "", "text": "The track goes up into the snow. Ten steps along it the wind takes your hat off, and you spend a while getting it back."}]
		if not G.s.elems[2]: l.append({"who": "", "text": "It isn't weather, it's a tantrum. Wake the Gale circle in the Lost Temple and it might settle."})
		else: l.append({"who": "", "text": "The wind's dropped, but the goats have it to themselves until somebody mends the quarry bridge. Brann's crew keep their ropes up here."})
		say_lines(l); return true
	reach_go("ridge", "pass")
	return true

const GOAT_TRACK := [Vector2(975, 408), Vector2(1036, 372), Vector2(1078, 318), Vector2(1140, 292), Vector2(1176, 240)]
func vx_pass_clear(q: Vector2) -> bool:
	for i in GOAT_TRACK.size() - 1: if q.distance_to(Geometry2D.get_closest_point_to_segment(q, GOAT_TRACK[i], GOAT_TRACK[i + 1])) < 58.0: return false
	return super(q)

func vx_draw_pass_ground() -> void:
	super()
	if cam.position.y > 820.0: return
	for lay in [[34.0, Color("4a3e33")], [26.0, Color("a8957a")]]:
		for i in GOAT_TRACK.size() - 1: draw_line(GOAT_TRACK[i], GOAT_TRACK[i + 1], lay[1], lay[0])
		for q in GOAT_TRACK: draw_circle(q, float(lay[0]) * 0.5, lay[1])
	for i in 70:      # snow, thicker the higher it goes
		var k: float = hash_f(i, 61) * float(GOAT_TRACK.size() - 1)
		if hash_f(i, 67) > k / 3.2: continue
		var p: Vector2 = Vector2(GOAT_TRACK[int(k)]).lerp(GOAT_TRACK[int(k) + 1], k - floorf(k)) + Vector2(hash_f(i, 63) - 0.5, hash_f(i, 65) - 0.5) * 26.0
		draw_rect(Rect2(p.round(), Vector2(4.0 + floorf(hash_f(i, 69) * 4.0) * 2.0, 4)), Color("e6eef8"))

func vx_pass_pieces(behind: Array, front: Array) -> void:
	super(behind, front)
	(behind if RIDGE_GATE.y + 40.0 < P.pos.y else front).append(["a13_post", RIDGE_GATE + Vector2(66, 40), 1.0])
	behind.append(["hr_pine1", RIDGE_GATE + Vector2(30, -66), 0.9]); behind.append(["hr_pine0", RIDGE_GATE + Vector2(196, -70), 0.9])

# the way into the hollow is at the back of an ordinary room, so it joins that room's own list
func room_target() -> Dictionary:
	var b: Dictionary = super()
	if room == "fen":
		var d: float = P.pos.distance_to(FEN_ARCH + Vector2(0, 14))
		if d < 62.0 and (b.is_empty() or d < P.pos.distance_to(b.pos)):
			return {"id": "wr:hollow", "pos": FEN_ARCH, "r": 62.0, "label": "Through the arch to Sunken Hollow" if G.hollow_open() else "An arch, full to the top with water"}
	return b

func interact(t: Dictionary) -> void:
	if String(t.get("id", "")) == "wr:hollow":
		if G.hollow_open(): reach_go("hollow", "fen")
		else: say_lines([{"who": "", "text": "Steps go down through the arch, and so does the fen. You can see six of them. There are a lot more than six."},
			{"who": "", "text": "The water's holding itself up. Wake the Tide circle in the Lost Temple and it might remember which way is down."}])
		return
	super(t)

func room_pieces(r: String) -> Array:
	if r == "fen": return super(r) + [["a11_arch", FEN_ARCH.x, FEN_ARCH.y, 1.15, false], ["sh_pil1", FEN_ARCH.x - 84.0, FEN_ARCH.y + 10.0, 1.0, true]]
	if r == "fallcave": return [["cc_rock4", 330, 392, 1.8, true], ["hr_rock", 1000, 500, 1.2, true], ["hr_rock", 300, 560, 1.0, true], ["cr_chest", 500, 340, 1.5, true]]
	if r == "choir": return [["sh_pil0", 330, 380, 1.4, true], ["sh_pil0", 950, 520, 1.4, true], ["sh_pil3", 340, 540, 1.3, true], ["sh_pil1", 820, 350, 1.2, true], ["sh_pil2", 520, 340, 1.2, true]]
	return super(r)

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(LINE_DOOR) < 160.0: list.append({"id": "wd:line", "pos": LINE_DOOR + Vector2(0, 14), "r": 74.0, "label": "Goods line up to Highland Ridge" if G.flag_get("ridge_line") else "The goods line  (the cable's gone)"})
	if pp.distance_to(STAIR_DOOR) < 160.0: list.append({"id": "wd:stair", "pos": STAIR_DOOR + Vector2(0, 14), "r": 70.0, "label": "Down the drowned stair to Sunken Hollow" if G.flag_get("hollow_stair") else "A stair, drowned four steps down"})

func vx_world_interact(id: String) -> bool:
	if id == "wd:line":
		if G.flag_get("ridge_line"): reach_go("ridge", "line")
		else: say_lines([{"who": "", "text": "A wheel on a post, and a basket with a bird's nest in it. The line it ran on went up over the trees to the ridge."}, {"who": "Fenn's note", "text": "\"Cable's gone at the TOP end. If you're ever up there with some skysilver, I'd be obliged. The walk is dreadful. F.\""}])
		return true
	if id == "wd:stair":
		if G.flag_get("hollow_stair"): reach_go("choir", "stair")
		else: say_lines([{"who": "", "text": "Worn steps, going down between the circles into black water. A long way below, very faintly, something is dripping in a big room."}, {"who": "", "text": "It would have to be opened from the other end, wherever that is."}])
		return true
	return super(id)

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if G.ridge_open(): lab.call(Vector2(1700, 210), "Highland Ridge", Color("dbe8f6"))
	if G.flag_get("ridge_line"): lab.call(LINE_DOOR, "Goods line", Color("dbe8f6"))
	if G.hollow_open(): lab.call(FEN_DOOR + Vector2(-260, 330), "Sunken Hollow", Color("7fd8c0"))
	if G.flag_get("hollow_stair"): lab.call(STAIR_DOOR, "Drowned stair", Color("7fd8c0"))

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	var f: Font = ThemeDB.fallback_font
	if vr.grow(160).has_point(LINE_DOOR):
		Art.piece(self, "hr_gantry", LINE_DOOR, 0.9)
		if G.flag_get("ridge_line"): draw_line(LINE_DOOR + Vector2(0, -96), LINE_DOOR + Vector2(420, -470), Color(0.20, 0.20, 0.26, 0.8), 2.0)
		Art.piece(self, "hr_basket", LINE_DOOR + Vector2(0, -4) if G.flag_get("ridge_line") else LINE_DOOR + Vector2(44, 12), 0.9)
		var k: float = label_fade(LINE_DOOR, 160.0, 300.0)
		if k > 0.02 and P.pos.distance_to(LINE_DOOR) > 74.0: Art.otext(self, f, LINE_DOOR + Vector2(-34, 30), "Goods line", 13, Color(0.86, 0.92, 1.0, k))
	if vr.grow(120).has_point(STAIR_DOOR):
		var o: Vector2 = STAIR_DOOR
		draw_rect(Rect2(o + Vector2(-46, -50), Vector2(92, 66)), Color("2c3036")); draw_rect(Rect2(o + Vector2(-42, -46), Vector2(84, 58)), Color("5c6468"))
		for i in 5:
			var w: float = 72.0 - float(i) * 4.0
			var wet: bool = i > 0 and not G.flag_get("hollow_stair")
			draw_rect(Rect2(o + Vector2(-w * 0.5, 0.0 - float(i) * 10.0), Vector2(w, 10)), Color("7f8a88").darkened(float(i) * 0.17)); draw_rect(Rect2(o + Vector2(-w * 0.5, 0.0 - float(i) * 10.0), Vector2(w, 2)), Color("a9b4ae").darkened(float(i) * 0.17))
			if wet: draw_rect(Rect2(o + Vector2(-w * 0.5, 0.0 - float(i) * 10.0), Vector2(w, 10)), Color(0.10, 0.28, 0.34, 0.55 + 0.08 * float(i)))
		Art.piece(self, "sh_pil1", o + Vector2(-60, 10), 0.8); Art.piece(self, "sh_pil4", o + Vector2(60, 10), 0.8)

# ---------------------------------------------------------------- what's there
func vx_room_target(pp: Vector2) -> Dictionary:
	var l: Array = []
	match room:
		"ridge":
			wild_targets(l); l = l.filter(func(t): return String(t.id) != "r:out")
			ridge_targets(l, pp)
		"hollow":
			wild_targets(l); l = l.filter(func(t): return String(t.id) != "r:out")
			hollow_targets(l, pp)
		"fallcave":
			l.append({"id": "hr:cavout", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out through the water"})
			l.append({"id": "seam:hrc:skysilver", "pos": Vector2(900, 372), "r": 74.0, "label": seam_label("hrc", "skysilver")})
			l.append({"id": "hr:chest", "pos": Vector2(500, 366), "r": 60.0, "label": "A climber's box" if not G.flag_get("fall_chest") else "The climber's box (empty)"})
			l.append({"id": "hr:names", "pos": Vector2(640, 330), "r": 66.0, "label": "Names cut in the rock"})
		"choir":
			l.append({"id": "sh:chout", "pos": Vector2(640, 596), "r": 60.0, "label": "Out to the court"})
			l.append({"id": "sh:stair", "pos": CH_STAIR, "r": 74.0, "label": "Up the drowned stair to the Lost Temple" if G.flag_get("hollow_stair") else "A stair, going up into the dark"})
			l.append({"id": "sh:vow", "pos": CH_VOW, "r": 78.0, "label": "The vow stone"})
			l.append({"id": "sh:wall", "pos": CH_WALL + Vector2(0, 30), "r": 66.0, "label": "A picture in the plaster"})
			l.append({"id": "seam:shc:lampglass", "pos": Vector2(760, 350), "r": 56.0, "label": seam_label("shc", "lampglass")})
		_: return super(pp)
	return pick_target(l, pp)

func seam_label(id: String, it: String) -> String:
	if G.lode_ready(id): return "Work the skysilver seam" if it == "skysilver" else "Lift out the lampglass"
	return "%s  (worked out for a day or two)" % ("The seam" if it == "skysilver" else "The hollow in the stone")

func ridge_targets(l: Array, pp: Vector2) -> void:
	l.append({"id": "hr:pass", "pos": HR_IN, "r": 70.0, "label": "Down the goat track to the mountain pass"})
	l.append({"id": "hr:line", "pos": HR_LINE + Vector2(0, 14), "r": 78.0, "label": "Goods line down to Fenn's hill" if G.flag_get("ridge_line") else "The goods line  (snapped: %d skysilver, %d stone)" % [G.LINE_SILVER, G.LINE_STONE]})
	l.append({"id": "hr:bothy", "pos": HR_BOTHY + Vector2(0, 14), "r": 70.0, "label": "The bothy"})
	l.append({"id": "hr:sled", "pos": HR_SLED, "r": 60.0, "label": "Take the sledge down"})
	var down: bool = G.flag_get("ridge_ladder")
	l.append({"id": "hr:ladtop", "pos": HR_LADDER + Vector2(0, -10), "r": 54.0, "label": "Climb down" if down else "Kick the ladder down"})
	l.append({"id": "hr:ladfoot", "pos": Vector2(HR_LADDER.x, HR_FOOT + 16.0), "r": 54.0, "label": "Climb up" if down else "A ladder, pulled up out of reach"})
	if pp.distance_to(HR_FALLGAP) < 60.0: l.append({"id": "hr:cave", "pos": HR_FALLGAP, "r": 46.0, "label": "Behind the fall"})
	for k in HR_SEAMS: l.append({"id": "seam:%s:skysilver" % k, "pos": HR_SEAMS[k], "r": 64.0, "label": seam_label(k, "skysilver")})
	var w: Vector2 = reach_water(pp)
	if w != Vector2.ZERO: l.append({"id": "hr:fish", "pos": w, "r": 50.0, "label": "Fish the tarn"})

func hollow_targets(l: Array, pp: Vector2) -> void:
	l.append({"id": "sh:fen", "pos": SH_IN, "r": 70.0, "label": "Up the steps to the Hollow Fen"})
	l.append({"id": "sh:carve", "pos": SH_CARVE + Vector2(0, 12), "r": 60.0, "label": "A leaning stone, with writing on it"})
	l.append({"id": "sh:door", "pos": SH_DOOR + Vector2(0, 8), "r": 66.0, "label": "Into the choir" if G.flag_get("hollow_dry") else "The temple door  (under water)"})
	for i in 4:
		if not G.flag_get("hollow_dry") and not i in sh_seq: l.append({"id": "sh:lamp:%d" % i, "pos": SH_LAMPS[i], "r": 60.0, "label": "Light the %s lamp" % String(G.EL_NAME[i])})
	for k in SH_SEAMS: l.append({"id": "seam:%s:lampglass" % k, "pos": SH_SEAMS[k], "r": 64.0, "label": seam_label(k, "lampglass")})
	var w: Vector2 = reach_water(pp)
	if w != Vector2.ZERO: l.append({"id": "sh:fish", "pos": w, "r": 50.0, "label": "Fish the dark water" if G.is_dark() else "Fish the still water  (better after dark)"})

func vx_interact(id: String) -> bool:
	if id.begins_with("seam:"):
		var q: PackedStringArray = id.split(":")
		if not G.lode_ready(q[1]): toast("You've had what's worth having. Give it a day or two.", 2.0); return true
		if not G.spend(4.0): toast("Too tired to swing a pick.", 1.6); return true
		start_act("break", tool_wp("pick"), func():
			G.lode_take(q[1], q[2]); got("+1 %s" % G.item_name(q[2]), Color(0.80, 0.92, 1.0)); Sfx.play("rock_break")
			var at: Vector2 = P.pos + P.face * 30.0 + Vector2(0, -12)
			fx_burst(at, Color("dbe8ff") if q[2] == "skysilver" else Color("8ff0d8"), 12, 90.0, 60.0)
			if not G.flag_get("seen_" + q[2]):
				G.set_flag("seen_" + q[2])
				say_lines([{"who": "", "text": "Skysilver. It's lighter than it looks, and it hums if you hold it up to the wind. Not worth much to a shopkeeper. Worth a good deal to anyone mending something."} if q[2] == "skysilver" else
					{"who": "", "text": "Lampglass, still in its leading. It's been under water for longer than anyone's been alive and there's not a scratch on it. A lamp with this in it would be seen."}]))
		return true
	match room:
		"ridge": return ridge_interact(id)
		"hollow": return hollow_interact(id)
		"fallcave", "choir": return inside_interact(id)
	return super(id)

func ridge_interact(id: String) -> bool:
	match id:
		"hr:pass": reach_to("pass", RIDGE_GATE + Vector2(-60, 40), Vector2.DOWN, "down"); return true
		"hr:line":
			if G.flag_get("ridge_line"): reach_to("", LINE_DOOR + Vector2(0, 44), Vector2.DOWN, "right"); return true
			var m: String = G.line_mend()
			if G.flag_get("ridge_line"): Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": m}]); return true
		"hr:bothy": bothy_menu(); return true
		"hr:sled":
			toast("You sit down, and the mountain does the rest.", 2.0); Sfx.play("swish")
			glide_go(HR_RUN, 760.0, "sled"); G.stat_add("sledge"); return true
		"hr:ladtop":
			if not G.flag_get("ridge_ladder"): G.set_flag("ridge_ladder"); Sfx.play("chop"); toast("It goes down in a shower of ice and stops, more or less, where a ladder should.", 3.0); G.save(); return true
			glide_go([HR_LADDER + Vector2(0, -6), Vector2(HR_LADDER.x, HR_FOOT + 12.0)], 190.0, "climb"); return true
		"hr:ladfoot":
			if not G.flag_get("ridge_ladder"): toast("The bottom rung's a good foot over your fingers. It'd have to be let down from the top.", 2.5); return true
			glide_go([Vector2(HR_LADDER.x, HR_FOOT + 6.0), HR_LADDER + Vector2(0, -10)], 170.0, "climb"); return true
		"hr:cave": enter_room("fallcave"); return true
		"hr:fish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "ridge"; return true
	return false

func bothy_menu() -> void:
	var rested: bool = int(G.s.get("bothy_day", -1)) == int(G.s.day)
	open_menu("The bothy", [{"label": "Sit by the stove" + ("  (once a day)" if rested else "  (an hour, +40 energy)"), "id": "rest"}, {"label": "Read the logbook", "id": "log"}, {"label": "Leave it", "id": "no"}], func(c):
		if c == "rest":
			if rested: toast("You've had your sit down. The stove needs a rest as well.", 2.0); return false
			G.s["bothy_day"] = int(G.s.day); G.s.time += 1.0; G.s.en = minf(float(G.max_en()), float(G.s.en) + 40.0)
			Sfx.play("heal"); toast("Somebody's left dry wood and a tin of tea. You leave the place how you found it.", 3.0)
		elif c == "log": call_deferred("bothy_log")
		return false)

func bothy_log() -> void:
	var l: Array = [{"who": "Logbook", "text": "\"Goats ate the last book. Please hang this one UP.\""},
		{"who": "Logbook", "text": "\"Beacon dark again. Went up with a match and came down with frostbite. It wants proper glass, and it wants more than one of us. B. the elder.\" That'll be Brann's father."},
		{"who": "Logbook", "text": "\"Lovely stars. Walked into the tarn. Fenn.\""}]
	if G.flag_get("work_beacon"): l.append({"who": "Logbook", "text": "The newest page is in your own writing, and all it says is \"Lit.\" Under it somebody's put a goat's footprint."})
	elif G.flag_get("ending"): l.append({"who": "Logbook", "text": "\"Saw the whole valley light up last night. Every lamp. Thought I'd died. Hadn't. The beacon's the only dark thing left up here.\" It isn't signed."})
	say_lines(l)

# carried along: down the sledge run or up the ladder
func glide_go(pts: Array, v: float, k: String) -> void:
	glide = pts.duplicate(); glide_v = v; glide_k = k; P.moving = false; w_kb = Vector2.ZERO; w_roll = 0.0
	mode = "glide"
	if soak or test_mode: P.pos = glide[glide.size() - 1]; glide = []; mode = "play"; unstick()

func vx_glide(dt: float) -> void:
	if glide.is_empty(): mode = "play"; return
	var to: Vector2 = glide[0]
	var d: Vector2 = to - P.pos
	if d.length() > 2.0: P.face = d.normalized() if glide_k == "sled" else Vector2.UP
	P.pos = P.pos.move_toward(to, glide_v * dt); P.walk += dt * 9.0; P.moving = glide_k == "climb"
	if glide_k == "sled" and rng.randf() < 0.7: fx_burst(P.pos + Vector2(0, 6), Color(0.94, 0.97, 1.0), 2, 60.0, 26.0)
	if pet_follows(): pet_pos = pet_pos.lerp(P.pos + Vector2(-26, 8), minf(1.0, dt * 6.0))
	if P.pos.distance_to(to) < 1.0: glide.remove_at(0)
	if glide.is_empty(): mode = "play"; P.moving = false; unstick()

func hollow_interact(id: String) -> bool:
	if id.begins_with("sh:lamp:"): lamp_light(int(id.substr(8))); return true
	match id:
		"sh:fen": reach_to("fen", FEN_ARCH + Vector2(0, 52), Vector2.DOWN, "down"); return true
		"sh:fish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "hollow"; return true
		"sh:carve":
			say_lines([{"who": "", "text": "The letters are so worn you have to read them with your fingers."},
				{"who": "The stone", "text": "FIRST THE FIRE THAT WAKES. THEN THE WATER THAT ANSWERS. THEN THE WIND THAT CARRIES. LAST THE STONE THAT STAYS."},
				{"who": "", "text": "Smaller, underneath: \"and wipe your feet\"."}]); return true
		"sh:door":
			if G.flag_get("hollow_dry"): reach_by = "door"; enter_room("choir"); return true
			say_lines([{"who": "", "text": "The doorway's full to the lintel, and flat as a window. There's a room on the other side of it. You can see the ceiling."}, {"who": "", "text": "Four lamps stand round the court, and not one of them's lit."}]); return true
	return false

func lamp_light(i: int) -> void:
	sh_seq.append(i)
	var at: Vector2 = Vector2(SH_LAMPS[i]) + Vector2(0, -66)
	fx_burst(at, EL_COL[i], 14, 80.0, 60.0); Sfx.play("levelup", -8.0)
	if sh_seq[sh_seq.size() - 1] != sh_seq.size() - 1:
		sh_seq = []; Sfx.play("splash"); toast("A cold breath comes up out of the water, and the lamps go out together.", 3.0); return
	if sh_seq.size() < 4: toast(["It catches. Somewhere underneath you, something turns over.", "The water shivers from one side of the court to the other.", "The flames all lean the same way."][sh_seq.size() - 1], 2.5); return
	G.set_flag("hollow_dry"); G.inv_add("crops", "lampglass", 2); shake(4.0); Sfx.play("secret")
	say_lines([{"who": "", "text": "The four flames stand up straight. Then, a long way down, somebody pulls out a plug."}, {"who": "", "text": "The court drains. There's a sun in the floor of it, in little tiles, and the temple door's just a door again. (+2 lampglass, washed up at your feet.)"}])
	G.save()

func inside_interact(id: String) -> bool:
	match id:
		"hr:cavout": leave_room(); return true
		"hr:chest":
			if G.flag_get("fall_chest"): toast("Just the lid and a smell of old rope.", 1.8); return true
			G.set_flag("fall_chest"); G.inv_add("crops", "skysilver", 2); G.inv_add("crops", "geode", 2); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "Rope, a tin cup, and a parcel tied up with a bootlace. \"For whoever's daft enough. Get down before dark.\" (+2 skysilver, +2 geodes.)"}]); return true
		"hr:names":
			say_lines([{"who": "", "text": "Names, dozens of them, cut in the rock where the spray keeps it soft. A. BRANNOCK. T.B. ODO, AGE 9. MARTA + somebody she's scratched out."},
				{"who": "", "text": "Right at the bottom, in letters a hand high: ALDRIC WAS HERE. And smaller: SO WAS HIS SISTER, FIRST."}]); return true
		"sh:chout": reach_to("hollow", Vector2.ZERO, Vector2.DOWN, "down", "choir"); return true
		"sh:stair":
			if not G.flag_get("hollow_stair"):
				G.set_flag("hollow_stair"); Sfx.play("secret", -3.0); G.save()
				toast("The last of the water runs off the steps. They come up between the circles. You've been walking over this for months.", 4.0)
			reach_to("", STAIR_DOOR + Vector2(0, 46), Vector2.DOWN, "up", "stair"); return true
		"sh:wall":
			var l: Array = [{"who": "", "text": "Four people, a lamp each, standing in a ring. There's a fifth in the middle with nothing in their hands at all, and it's the fifth one everybody's looking at."},
				{"who": "", "text": "Under it, in paint: \"FOUR TO CALL. ONE TO COME HOME.\""}]
			if G.flag_get("ending"): l.append({"who": "", "text": "You're fairly sure the fifth one wasn't smiling the last time you came."})
			say_lines(l); return true
		"sh:vow": vow_stone(); return true
	return false

func vow_stone() -> void:
	say_lines([{"who": "", "text": "A stone the height of your chest, with the top worn into the shape of two hands."}])

# ---------------------------------------------------------------- drawing
func cave_floor(tint: Color, wall: Color) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("060a10"))
	var tm: Texture2D = Art.tex("cl_mine.png")
	var fr := Rect2(256, 268, 768, 352)
	for ty in range(4, 21):
		for tx in range(4, 36):
			var cp := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var a: int = int(hash_f(tx, ty) * 977.0)
			var b: int = int(hash_f(ty, tx) * 977.0)
			if fr.has_point(cp + Vector2(16, 16)): draw_texture_rect_region(tm, Rect2(cp, Vector2(32, 32)), Rect2(352 + 32 * (a % 2), 1056 + 32 * (b % 2), 32, 32), tint)
			else:
				var dd: float = maxf(maxf(fr.position.x - cp.x - 16.0, cp.x - fr.end.x + 16.0), maxf(fr.position.y - cp.y - 16.0, cp.y - fr.end.y + 16.0))
				draw_texture_rect_region(tm, Rect2(cp, Vector2(32, 32)), Rect2(224 + 32 * (a % 4), 32 + 32 * (b % 3), 32, 32), wall.darkened(clampf(dd / 130.0, 0.0, 0.92)))

func vx_draw_back() -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	if room == "fallcave":
		cave_floor(Color(0.66, 0.78, 0.98), Color(0.58, 0.68, 0.90))
		# daylight through the water, over the way out
		for i in 4: draw_colored_polygon(PackedVector2Array([Vector2(600 - i * 16, 620), Vector2(680 + i * 16, 620), Vector2(720 + i * 40, 440 - i * 10), Vector2(560 - i * 40, 440 - i * 10)]), Color(0.70, 0.90, 1.0, 0.05 + 0.012 * sin(t * 2.0 + float(i))))
		draw_seam(Vector2(900, 386), "hrc", "hr_vein", Color(0.86, 0.93, 1.0))
		var f: Font = ThemeDB.fallback_font
		for e in [["A. BRANNOCK", Vector2(560, 250), 12], ["T.B.", Vector2(700, 236), 13], ["ODO, AGE 9", Vector2(660, 262), 11], ["ALDRIC WAS HERE", Vector2(560, 288), 16]]: Art.ds(self, f, e[1], e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, e[2], Color(0.90, 0.94, 1.0, 0.45))
		return
	if room == "choir":
		cave_floor(Color(0.62, 0.86, 0.82), Color(0.50, 0.70, 0.70))
		for i in 3: draw_circle(CH_VOW + Vector2(0, -20), 220.0 - float(i) * 60.0, Color(0.96, 0.82, 0.50, 0.035 + 0.01 * sin(t * 1.1 + float(i))))
		# the stair
		for i in 5:
			var w: float = 82.0 - float(i) * 6.0
			draw_rect(Rect2(CH_STAIR + Vector2(-w * 0.5, -float(i) * 13.0 - 6.0), Vector2(w, 13)), Color("8c9a96").darkened(float(i) * 0.15)); draw_rect(Rect2(CH_STAIR + Vector2(-w * 0.5, -float(i) * 13.0 - 6.0), Vector2(w, 3)), Color("bcc8be").darkened(float(i) * 0.15))
		# the picture: four with lamps, one without
		var w0: Vector2 = CH_WALL + Vector2(-70, -64)
		draw_rect(Rect2(w0 + Vector2(-8, -14), Vector2(158, 72)), Color(0.80, 0.78, 0.66, 0.20))
		for i in 5:
			var p: Vector2 = w0 + Vector2(10.0 + float(i) * 30.0, 14.0 + (0.0 if i == 2 else 6.0))
			var c: Color = Color(0.92, 0.88, 0.72, 0.75) if i == 2 else Color(0.74, 0.72, 0.62, 0.65)
			draw_circle(p, 5.0, c); draw_rect(Rect2(p + Vector2(-5, 6), Vector2(10, 20)), c)
			if i != 2: draw_rect(Rect2(p + Vector2(7, 8), Vector2(5, 7)), EL_COL[i if i < 2 else i - 1])
		# the vow stone, worn where the hands go
		var v: Vector2 = CH_VOW
		draw_colored_polygon(_ellipse(v + Vector2(0, 2), Vector2(44, 14)), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(v + Vector2(-32, -46), Vector2(64, 48)), Color("232c30")); draw_rect(Rect2(v + Vector2(-30, -44), Vector2(60, 44)), Color("5f706c")); draw_rect(Rect2(v + Vector2(-30, -44), Vector2(8, 44)), Color("7f928a"))
		draw_rect(Rect2(v + Vector2(-36, -56), Vector2(72, 14)), Color("232c30")); draw_rect(Rect2(v + Vector2(-34, -54), Vector2(68, 10)), Color("93a69c")); draw_rect(Rect2(v + Vector2(-34, -54), Vector2(68, 3)), Color("c2d2c4"))
		for sx in [-16.0, 16.0]: draw_colored_polygon(_ellipse(v + Vector2(sx, -49), Vector2(10, 3)), Color("50605c"))
		for i in 4: draw_rect(Rect2(v + Vector2(-23.0 + float(i) * 13.0, -28), Vector2(7, 7)), Color(EL_COL[i], 0.55 + 0.25 * sin(t * 1.6 + float(i))))
		draw_seam(Vector2(760, 352), "shc", "sh_vein", Color(0.56, 0.94, 0.84))
		return
	super()

func draw_seam(at: Vector2, id: String, nm: String, glow_c: Color) -> void:
	var live: bool = G.lode_ready(id)
	Art.piece(self, nm, at, 1.1, Color.WHITE if live else Color(0.50, 0.52, 0.56))
	if not live: return
	var tm: float = float(Time.get_ticks_msec()) / 1000.0
	draw_circle(at + Vector2(0, -26), 30.0, Color(glow_c, 0.08 + 0.05 * sin(tm * 2.0 + at.x)))
	for i in 3:
		var k: float = 0.5 + 0.5 * sin(tm * 3.0 + float(i) * 2.1 + at.x)
		draw_rect(Rect2(at + [Vector2(-12, -34), Vector2(8, -44), Vector2(16, -22)][i], Vector2(3, 3)), Color(1, 1, 1, k))

func vx_draw_zone(f: Font) -> void:
	if room == "ridge": draw_ridge(f); return
	if room == "hollow": draw_hollow(f); return
	super(f)

func draw_zone_sorted(ds: Array, f: Font, tms: float) -> void:
	if pet_follows() and glide_k != "sled": ds.append({"y": pet_pos.y, "k": "pet"})
	ds.append({"y": P.pos.y + 8.0, "k": "me"})
	ds.sort_custom(func(a, b): return a.y < b.y)
	for e in ds:
		match String(e.k):
			"p": Art.piece(self, e.nm, e.p, e.sc, e.mod)
			"f": e.f.call()
			"pet":
				var ph: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(ph.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, tms, 1.5)
				Art.ds(self, f, pet_pos + Vector2(-40, -34), String(ph.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"me":
				if mode == "glide" and glide_k == "sled": Art.piece(self, "hr_sledge", P.pos + Vector2(0, 16), 0.9)
				else: draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				draw_me(P.pos + Vector2(0, 8 if glide_k != "sled" or mode != "glide" else 2), tms)

func draw_ridge(f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vr := Rect2(o, Vector2(1280, 720)).grow(160.0)
	draw_texture_rect(Art.tex("ridge_ground.png"), Rect2(Vector2.ZERO, HR), false, Color(0.93, 0.96, 1.02) if G.season() == 3 else Color.WHITE)
	# the Long Fall
	if absf(o.x + 640.0 - 1530.0) < 760.0:
		var ar: Dictionary = Art.atlas["hr_fall"]
		var tx: Texture2D = Art.tex(ar.f)
		var off: float = floorf(fposmod(t * 150.0, 72.0))
		var y := 552.0
		while y < 730.0:
			var r0: float = fposmod(y - 552.0 - off, 72.0)
			var hh: float = maxf(1.0, minf(72.0 - r0, 730.0 - y))
			draw_texture_rect_region(tx, Rect2(1466, y, 128, hh), Rect2(float(ar.r[0]) + 32.0, float(ar.r[1]) + r0, 128, hh)); y += hh
		draw_rect(Rect2(1466, 552, 128, 5), Color(0.94, 0.98, 1.0, 0.9)); draw_rect(Rect2(1466, 552, 4, 178), Color(0.24, 0.34, 0.50, 0.55)); draw_rect(Rect2(1590, 552, 4, 178), Color(0.24, 0.34, 0.50, 0.55))
		for i in 11:
			var a: float = float(i) * 0.9 + t * 1.7
			draw_circle(Vector2(1470.0 + float(i) * 12.0, 732.0 + sin(a) * 4.0), 9.0 + 3.0 * sin(a * 1.3), Color(0.95, 0.98, 1.0, 0.75))
		for i in 3: draw_arc(Vector2(1530, 766), 60.0 + fposmod(t * 34.0 + float(i) * 40.0, 120.0), 0.2, PI - 0.2, 20, Color(1, 1, 1, 0.30 * (1.0 - fposmod(t * 34.0 + float(i) * 40.0, 120.0) / 120.0)), 2.0)
		for i in 4: draw_circle(Vector2(1530.0 + sin(t * 0.7 + float(i) * 1.6) * 70.0, 716.0 - fposmod(t * 16.0 + float(i) * 18.0, 70.0)), 26.0, Color(0.94, 0.97, 1.0, 0.07))
		for i in 8:
			var ry: float = 380.0 + fposmod(t * 46.0 + float(i) * 23.0, 170.0)
			draw_rect(Rect2(1492.0 + hash_f(i, 3) * 70.0, ry, 3, 10), Color(0.86, 0.95, 1.0, 0.45))
	Art.piece(self, "hr_bridge", Vector2(1530, 529), 1.0)
	draw_wild_room()
	Art.piece(self, "hr_ladder", Vector2(HR_LADDER.x, HR_FOOT + 6.0 if G.flag_get("ridge_ladder") else HR_LIP + 34.0), 1.36 if G.flag_get("ridge_ladder") else 0.62)
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.has_point(at + Vector2(0, -200)): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for p in HR_PINES: add.call("hr_pine%d" % int(p[1]), p[0], 1.1)
	for i in 28: add.call("hr_pine%d" % (i % 2), Vector2(30.0 + float(i) * 112.0 + hash_f(i, 5) * 40.0, 1140.0 + hash_f(i, 8) * 26.0), 1.15)
	for i in HR_ROCKS.size(): add.call("hr_rock", HR_ROCKS[i], 1.0)
	for i in 6: add.call("hr_bush", [Vector2(260, 1060), Vector2(560, 1010), Vector2(1100, 880), Vector2(1960, 1060), Vector2(2300, 1070), Vector2(2790, 850)][i], 0.9)
	add.call("a13_post", HR_IN + Vector2(30, -52), 0.9); add.call("hr_beacon", HR_BEACON, 1.0)
	add.call("cl_hut", HR_BOTHY, 0.85, Color(0.88, 0.94, 1.08)); add.call("a13_board", Vector2(HR_BOTHY.x + 130.0, HR_BOTHY.y - 6.0), 1.2)
	add.call("hr_gantry", HR_LINE, 1.1); add.call("hr_basket", HR_LINE + (Vector2(0, -4) if G.flag_get("ridge_line") else Vector2(60, 22)), 1.0)
	if mode != "glide" or glide_k != "sled": add.call("hr_sledge", HR_SLED + Vector2(0, 8), 1.0)
	for k in HR_SEAMS: if vr.has_point(HR_SEAMS[k]): ds.append({"y": HR_SEAMS[k].y, "k": "f", "f": draw_seam.bind(HR_SEAMS[k], k, "hr_vein", Color(0.86, 0.93, 1.0))})
	# the near rail of the bridge goes over your feet
	ds.append({"y": 470.0, "k": "f", "f": func():
		var br: Dictionary = Art.atlas["hr_bridge"]
		var w: float = float(br.r[2])
		draw_texture_rect_region(Art.tex(br.f), Rect2(1530.0 - w * 0.5, 529.0 - float(br.r[3]) + 112.0, w, 36), Rect2(br.r[0], float(br.r[1]) + 112.0, w, 36))})
	# goats, who live here
	for i in 3:
		var h: Vector2 = [Vector2(820, 420), Vector2(2180, 440), Vector2(1960, 880)][i]
		var ph: float = t * 0.35 + float(i) * 2.0
		var gp: Vector2 = h + Vector2(sin(ph) * 60.0, cos(ph * 0.7) * 12.0)
		var mv: bool = absf(cos(ph)) > 0.35
		if vr.has_point(gp): ds.append({"y": gp.y, "k": "f", "f": func(): Art.animal(self, ["fr_goat_blonde", "fr_billy_brown", "fr_goat_black"][i], gp, Vector2(signf(cos(ph)), 0), mv, tms, 2.0)})
	draw_zone_sorted(ds, f, tms)
	if G.flag_get("ridge_line"): draw_line(HR_LINE + Vector2(0, -120), HR_LINE + Vector2(260, -250), Color(0.20, 0.20, 0.26, 0.8), 2.0)
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	draw_ridge_lights(t)
	# what falls as rain in the valley falls as snow up here, and there's always a little of it in the air
	var wx: int = int(G.s.get("wx", 0))
	var n: int = 34 if wx == 0 else 170
	for i in n:
		var sp: float = 30.0 + hash_f(i, 5) * 40.0
		draw_circle(o + Vector2(fposmod(hash_f(i, 2) * 1400.0 + sin(t * 0.5 + float(i)) * 46.0 - t * (14.0 if wx == 0 else 60.0), 1340.0) - 30.0, fposmod(hash_f(i, 9) * 800.0 + t * sp, 780.0) - 30.0), 1.2 + hash_f(i, 17) * 1.8, Color(1, 1, 1, 0.45 + hash_f(i, 23) * 0.35))

func draw_ridge_lights(t: float) -> void:
	if G.is_dark():
		halo(HR_BOTHY + Vector2(0, -40), 84.0, Color(1.0, 0.80, 0.46), 0.26)
	if not G.flag_get("work_beacon"): return
	var b: Vector2 = HR_BEACON + Vector2(0, -236)
	var k: float = 1.0 if G.is_dark() else 0.55
	halo(b, 200.0 + 6.0 * sin(t * 5.0), Color(1.0, 0.80, 0.44), 0.26 * k)
	flame(b + Vector2(0, 14), 1.7, t)

# light on whatever's behind it: a stack of faint discs, close enough together not to show their edges
func halo(at: Vector2, r: float, c: Color, a: float) -> void:
	for i in 9: draw_circle(at, r * (1.0 - float(i) / 9.0), Color(c, a / 9.0))

# a small stacked flame in whole pixels, like the rest of the art
func flame(at: Vector2, s: float, t: float, c: Color = Color("ff8a3a")) -> void:
	for i in 9:
		var y: float = float(i)
		var w: float = (5.0 - absf(y - 2.0) * 0.72) * s
		var dx: float = roundf(sin(t * 9.0 + y * 0.9) * y * 0.22) * 2.0
		var col: Color = c if i > 5 or i == 0 else c.lerp(Color("ffe9a0"), 0.55)
		draw_rect(Rect2((at + Vector2(dx - w, -y * 4.0 * s)).round(), Vector2(w * 2.0, 4.0 * s + 1.0)), col)
		if i in [1, 2, 3]: draw_rect(Rect2((at + Vector2(dx - w * 0.45, -y * 4.0 * s)).round(), Vector2(w * 0.9, 4.0 * s + 1.0)), Color("fff6d8"))

func draw_hollow(f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vr := Rect2(o, Vector2(1280, 720)).grow(160.0)
	draw_texture_rect(Art.tex("hollow_ground.png"), Rect2(Vector2.ZERO, SH), false)
	for i in 26:      # the water breathes
		var c := Vector2(hash_f(i, 3) * SH.x, 230.0 + hash_f(i, 7) * 1000.0)
		if not vr.has_point(c) or hollow_land(c, 40.0): continue
		var ph: float = fposmod(t * 0.35 + hash_f(i, 11), 1.0)
		draw_arc(c, 6.0 + ph * 26.0, 0, TAU, 18, Color(0.72, 0.94, 0.88, 0.26 * (1.0 - ph)), 1.5)
	for i in 14:
		var q := Vector2(120.0 + hash_f(i, 21) * 1880.0, 240.0 + hash_f(i, 22) * 980.0)
		if not hollow_land(q, 22.0): Art.piece(self, "sh_pad", q + Vector2(sin(t * 0.5 + float(i)) * 3.0, 0), 1.0)
	for i in 5: Art.piece(self, "sh_boards", Vector2(1810, 1118.0 + float(i) * 21.0), 0.78)
	if G.flag_get("hollow_dry"): for q in SH_STONES: Art.piece(self, "sh_step", q, 1.0)
	# the court, awash until the lamps are lit
	sh_level = move_toward(sh_level, 0.0 if G.flag_get("hollow_dry") else 1.0, 0.006)
	if sh_level > 0.01:
		var fl := Rect2(788, 566, 536, 328)
		draw_rect(fl, Color(0.10, 0.34, 0.38, 0.62 * sh_level))
		draw_rect(Rect2(912, 424, 288, 142), Color(0.10, 0.34, 0.38, 0.62 * sh_level))
		for i in 12:
			var ph2: float = fposmod(t * 0.4 + float(i) * 0.31, 1.0)
			draw_arc(fl.position + Vector2(30.0 + hash_f(i, 31) * 476.0, 30.0 + hash_f(i, 33) * 268.0), 4.0 + ph2 * 18.0, 0, TAU, 16, Color(0.80, 1.0, 0.94, 0.30 * (1.0 - ph2) * sh_level), 1.5)
	draw_wild_room()
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.has_point(at + Vector2(0, -200)): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	add.call("sh_temple", SH_DOOR + Vector2(0, 6), 1.0)
	for i in 2: add.call("sh_stat%d" % i, SH_STATS[i], 0.86)
	for q in SH_PILLARS: add.call("sh_pil%d" % int(q[1]), q[0], 1.0)
	for q in SH_BUSH: add.call("sh_bush", q, 0.95)
	for q in SH_LAMPS: add.call("sh_lamp", q, 1.0)
	add.call("a11_arch", SH_IN + Vector2(-6, 24), 1.15, Color(0.70, 0.86, 0.84)); add.call("sh_pil4", SH_CARVE, 1.1)
	for i in 10:
		var rp: Vector2 = [Vector2(430, 1010), Vector2(480, 1040), Vector2(760, 960), Vector2(1370, 960), Vector2(1440, 960), Vector2(1580, 1010), Vector2(1470, 460), Vector2(610, 470), Vector2(860, 1080), Vector2(1270, 1120)][i]
		add.call("g_n_reed", rp + Vector2(sin(t * 0.8 + float(i)) * 1.5, 0), 1.3, Color(0.66, 0.84, 0.66))
	for k in SH_SEAMS: if vr.has_point(SH_SEAMS[k]): ds.append({"y": SH_SEAMS[k].y, "k": "f", "f": draw_seam.bind(SH_SEAMS[k], k, "sh_vein", Color(0.56, 0.94, 0.84))})
	draw_zone_sorted(ds, f, tms)
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	var dark: bool = G.is_dark()
	for i in 4:
		if not (i in sh_seq or G.flag_get("hollow_dry")): continue
		var lp: Vector2 = Vector2(SH_LAMPS[i]) + Vector2(0, -66)
		halo(lp, 100.0, EL_COL[i], 0.30 if dark else 0.14)
		flame(lp + Vector2(0, 8), 0.9, t + float(i), EL_COL[i])
	if G.flag_get("hollow_dry"): halo(SH_DOOR + Vector2(0, -30), 80.0, Color(1.0, 0.84, 0.52), 0.16)
	if not dark: return
	for i in 26:      # fireflies
		var fp := Vector2(hash_f(i, 41) * SH.x + sin(t * 0.5 + float(i) * 1.7) * 46.0, 260.0 + hash_f(i, 43) * 960.0 + cos(t * 0.43 + float(i)) * 26.0)
		if not vr.has_point(fp): continue
		var a: float = maxf(0.0, sin(t * 1.6 + float(i) * 2.3))
		draw_circle(fp, 6.0, Color(0.72, 1.0, 0.55, 0.12 * a)); draw_rect(Rect2(fp, Vector2(2, 2)), Color(0.88, 1.0, 0.66, a))
