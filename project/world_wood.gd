extends "res://world_valley.gd"
# ---------------------------------------------------------------- friends' homes and Thornwood (v0.60)
# Two things live here, both plugged in through the same vx_* hooks world_valley.gd uses:
#
#   Friends' homes   everyone in the valley who can be befriended has a front door. It opens at G.HOMES[id].h
#                    hearts; the approach label says whose it is and how far off you are. Rules, keepsakes and
#                    daily kindnesses are in g.gd ("friends' homes"); the rooms and doors are here.
#   Thornwood        the wood west of the farm: a scrolling zone with its own coordinates and camera, like the
#                    mountain pass. Trails lead on to the Greenwood Glade and the Old Orchard, and a track you
#                    clear from the inside comes out by the Old Seed House, so farm and village join up twice.
# world.gd (tests and screenshots) sits on top of this.

# ---- the doors: where each front door is, which way the art puts it
const HOME_DOORS := {
	"tolly": Vector2(2560, 2806), "fenn": Vector2(471, 2064), "marta": Vector2(1890, 2064), "bree": Vector2(2424, 2064),
	"wren": Vector2(404, 3114), "brann": Vector2(844, 3114), "odo": Vector2(1751, 3114), "wick": Vector2(2132, 3114), "pip": Vector2(2630, 3114)}

# wall colour, what stands in the room, the keepsake and the daily kindness. Feet on the floor from y 322 down
const HOME_ROOMS := {
	"tolly": {"wall": Color(0.80, 0.92, 0.94), "keep": Vector2(640, 344), "day": Vector2(884, 344), "host": Vector2(760, 470), "pieces": [
		["fu_bed_b", 340, 410, 2.0, true], ["fu_pt_wave", 480, 246, 2.0, false], ["na_fishnet", 640, 238, 2.4, false], ["fu_lowbk", 640, 330, 2.0, true],
		["fu_stove", 800, 334, 2.0, true], ["fu_trunk_r", 896, 332, 2.0, true], ["fu_rug_sb", 560, 500, 3.0, false],
		["fu_tbl_round", 900, 520, 2.0, true], ["fu_stool", 830, 530, 2.0, false], ["fu_lamp1", 440, 330, 2.0, true]]},
	"wren": {"wall": Color(0.90, 1.00, 0.82), "keep": Vector2(480, 344), "day": Vector2(800, 344), "host": Vector2(720, 470), "pieces": [
		["fu_bed_g", 340, 410, 2.0, true], ["fu_desk", 480, 330, 2.0, true], ["fu_pt_mead", 480, 236, 2.0, false], ["fu_pl_big", 566, 326, 2.0, false], ["fu_fire", 660, 332, 2.0, true],
		["fu_jarsh", 800, 330, 2.0, true], ["fu_pl_leaf", 890, 326, 2.0, false], ["fu_pl_flow", 940, 334, 2.0, false], ["fu_pl_daisy", 976, 352, 2.0, false],
		["fu_rug_sg", 600, 510, 3.0, false], ["fu_arm_br", 900, 480, 2.0, true], ["fu_pl_palm", 316, 560, 2.0, false]]},
	"fenn": {"wall": Color(0.92, 0.88, 1.00), "keep": Vector2(640, 344), "day": Vector2(860, 474), "host": Vector2(740, 500), "pieces": [
		["fu_books1", 370, 330, 2.0, true], ["fu_books2", 480, 330, 2.0, true], ["fu_desk_l", 640, 330, 2.0, true], ["fu_pt_star", 640, 236, 2.0, false], ["fu_books3", 800, 330, 2.0, true],
		["fu_clock", 890, 328, 2.0, true], ["fu_bed_fp", 960, 420, 2.0, true], ["fu_rug_sp", 560, 510, 3.0, false], ["fu_tbl_pale", 850, 460, 0.0, false],
		["fu_tbl_card", 850, 460, 1.6, true], ["fu_skull", 330, 370, 1.6, false], ["fu_candle", 316, 560, 1.8, false]]},
	"bree": {"wall": Color(1.02, 0.94, 0.80), "keep": Vector2(640, 344), "day": Vector2(900, 354), "host": Vector2(540, 480), "pieces": [
		["fu_bed_fy", 340, 410, 2.0, true], ["fu_ward", 420, 326, 2.0, true], ["fu_cork", 640, 246, 2.2, false], ["fu_ctr_lt", 640, 326, 2.0, true], ["fu_pt_land", 500, 240, 2.0, false],
		["fu_stove", 790, 334, 2.0, true], ["tf_feed", 900, 336, 2.0, true], ["fu_rug_rg", 620, 510, 3.0, false], ["fu_sofa_br", 890, 500, 2.0, true], ["fu_teddy", 330, 560, 2.0, false]]},
	"marta": {"wall": Color(1.04, 0.92, 0.78), "keep": Vector2(480, 344), "day": Vector2(800, 344), "host": Vector2(720, 460), "pieces": [
		["fu_dbed_r", 350, 410, 2.0, true], ["fu_desk", 480, 330, 2.0, true], ["fu_pt_sun", 480, 236, 2.0, false], ["fu_cupb", 580, 328, 2.0, true], ["fu_potsh", 680, 328, 2.0, true],
		["fu_stove", 800, 334, 2.0, true], ["fu_pl_red", 880, 328, 2.0, false], ["fu_shelf_dk", 950, 326, 1.8, true],
		["fu_rug_rr", 560, 510, 3.0, false], ["fu_tbl_feast", 890, 510, 2.0, true], ["fu_chair_b", 810, 516, 2.0, false]]},
	"brann": {"wall": Color(0.98, 0.88, 0.80), "keep": Vector2(500, 344), "day": Vector2(850, 354), "host": Vector2(720, 470), "pieces": [
		["fu_bed_r", 340, 410, 2.0, true], ["fu_weapons", 500, 250, 1.8, false], ["fu_lowbk", 500, 328, 2.0, true], ["fu_fire", 660, 332, 2.0, true], ["fu_antler", 660, 236, 2.0, false],
		["fu_armour", 770, 328, 2.0, true], ["fu_anvil", 850, 336, 2.4, true], ["fu_armour2", 930, 328, 2.0, true], ["fu_rug_bear", 600, 510, 3.0, false],
		["fu_tbl_long", 900, 510, 2.0, true], ["fu_stool", 826, 518, 2.0, false]]},
	"odo": {"wall": Color(0.84, 0.94, 1.02), "keep": Vector2(640, 344), "day": Vector2(810, 344), "host": Vector2(720, 480), "pieces": [
		["fu_bed_fb", 340, 410, 2.0, true], ["fu_shelf_bk", 450, 326, 2.0, true], ["fu_pt_wave", 450, 236, 2.0, false], ["fu_desk_l", 640, 330, 2.0, true], ["na_fishnet", 640, 236, 2.2, false],
		["fu_wclock", 760, 226, 2.0, false], ["fu_shelf_silv", 810, 326, 2.0, true], ["fu_fire", 930, 332, 2.0, true], ["fu_rug_sb", 560, 510, 3.0, false],
		["fu_arm_bl", 900, 470, 2.0, true], ["fu_trunk_r", 950, 560, 2.0, true]]},
	"wick": {"wall": Color(0.92, 1.00, 0.94), "keep": Vector2(500, 344), "day": Vector2(780, 344), "host": Vector2(700, 470), "pieces": [
		["fu_bed_b", 340, 410, 2.0, true], ["fu_jarsh", 450, 328, 2.0, true], ["fu_jarsh", 552, 328, 2.0, true], ["fu_fire", 668, 332, 2.0, true], ["fu_pt_mtn", 668, 232, 2.0, false],
		["fu_ctr_dk", 780, 326, 2.0, true], ["fu_potsh", 900, 328, 2.0, true], ["fu_pl_cact", 976, 334, 2.0, false], ["fu_rug_rt", 580, 510, 3.0, false],
		["fu_tbl_pale", 890, 500, 2.0, true], ["fu_pl_leaf", 316, 560, 2.0, false]]},
	"pip": {"wall": Color(0.94, 0.92, 0.84), "keep": Vector2(480, 344), "day": Vector2(700, 344), "host": Vector2(600, 470), "pieces": [
		["fu_bed_g", 340, 410, 2.0, true], ["fu_armour2", 480, 330, 2.2, true], ["fu_cork", 640, 246, 2.2, false], ["fu_cork", 744, 246, 2.2, false], ["fu_lowbk", 690, 328, 2.0, true],
		["fu_weapons", 480, 236, 1.6, false], ["fu_trunk_g", 860, 332, 2.0, true], ["fu_lamp2", 950, 330, 2.0, true], ["fu_rug_so", 600, 510, 3.0, false],
		["fu_tbl_card", 900, 510, 2.0, true], ["fu_stool", 826, 518, 2.0, false]]}}

func home_id(r: String) -> String: return r.substr(3) if r.begins_with("hm_") else ""

func vx_owns(r: String) -> bool:
	return r == "thorn" or r.begins_with("hm_") or super(r)

# is the owner in? Shopkeepers go home when the shop shuts, everyone else when they come in off the street
func host_in(id: String) -> bool:
	if bool(G.NPCS[id].get("indoor", false)): return float(G.s.time) >= 21.0 or float(G.s.time) < 6.5
	return not npc_here(id) and not vx_npc_away(id)

func home_label(id: String) -> String:
	var h: Dictionary = G.HOMES[id]
	if G.home_open(id): return "Go into %s%s" % [h.n, "" if G.home_kept(id) else "  (you're welcome here now)"]
	return "%s, locked  (opens at %d hearts, you have %d)" % [h.n, int(h.h), G.hearts(id)]

func home_knock(id: String) -> void:
	if G.home_open(id): enter_room("hm_" + id); return
	var nm: String = String(G.NPCS[id].n)
	Sfx.play("cancel")
	var need: int = int(G.HOMES[id].h)
	say_lines([{"who": "", "text": "%s. You knock, but you don't know %s well enough to be let in yet." % [G.HOMES[id].n, nm]},
		{"who": "", "text": "At %d hearts the door's yours to use. You have %d. Talk to them, bring a gift, or take on a request." % [need, G.hearts(id)]}])

# ---------------------------------------------------------------- Thornwood: the lie of the land
const TH := Vector2(1536, 1664)
const TH_FARM := Vector2(1452, 910)          # east: back to the farm
const TH_VIL := Vector2(760, 1600)           # south: the track to the Seed House, once cleared
const TH_GLADE := Vector2(86, 706)           # west: the deer path
const TH_ORCH := Vector2(1452, 520)          # north-east: the orchard's back gap
const TH_OAK := Vector2(760, 760)            # the hollow oak, seen from every clearing
const TH_POOL := Vector2(380, 1040)
const TH_POOL_R := Vector2(150, 78)
const TH_BRAM := Vector2(760, 420)           # brambles over the way to the grove
const TH_CHEST := Vector2(760, 170)
const TH_CUT := Vector2(760, 1520)           # the fallen tree over the south track
const TH_PAGES := [Vector2(980, 860), Vector2(230, 760), Vector2(1200, 540), Vector2(1010, 1470)]
const TH_AREAS := [[Vector2(760, 800), Vector2(330, 210)], [Vector2(1340, 900), Vector2(150, 100)], [Vector2(400, 1050), Vector2(290, 180)],
	[Vector2(1240, 600), Vector2(170, 105)], [Vector2(1130, 1420), Vector2(220, 125)], [Vector2(470, 1420), Vector2(170, 95)],
	[Vector2(290, 720), Vector2(160, 95)], [Vector2(760, 220), Vector2(250, 118)]]
const TH_WAYS := [[Vector2(1200, 900), Vector2(1500, 910)], [Vector2(1000, 850), Vector2(1240, 900)], [Vector2(760, 640), Vector2(760, 300)],
	[Vector2(400, 730), Vector2(520, 780)], [Vector2(40, 706), Vector2(200, 712)], [Vector2(290, 780), Vector2(330, 920)], [Vector2(600, 960), Vector2(560, 1010)],
	[Vector2(400, 1180), Vector2(450, 1380)], [Vector2(560, 1440), Vector2(760, 1480)], [Vector2(760, 1480), Vector2(980, 1440)], [Vector2(760, 1480), Vector2(760, 1640)],
	[Vector2(1230, 1360), Vector2(1330, 960)], [Vector2(1260, 640), Vector2(1310, 860)], [Vector2(1330, 560), Vector2(1500, 520)]]
const TH_HW := 42.0
const THORN_DOOR := Vector2(112, 1476)       # the farm's south-west corner
const THORN_SOUTH := Vector2(104, 2146)      # the west end of North Lane
var th_exit := "farm"
var th_vp: SubViewport = null
var th_sig := ""
var th_trees: Array = []

# how far outside the open ground a point is (negative inside)
func th_d(p: Vector2) -> float:
	var best := 1e9
	for a in TH_AREAS:
		var e: Vector2 = (p - Vector2(a[0])) / Vector2(a[1])
		best = minf(best, (e.length() - 1.0) * minf(a[1].x, a[1].y))
	for w in TH_WAYS: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - TH_HW)
	return best

func th_pool_e(p: Vector2) -> float: return ((p - TH_POOL) / TH_POOL_R).length()

func thorn_blocked(p: Vector2) -> bool:
	if th_d(p) > 0.0: return true
	if th_pool_e(p) < 1.08: return true
	if ((p - (TH_OAK + Vector2(0, -10))) / Vector2(66, 34)).length() < 1.0: return true
	if p.distance_to(TH_CHEST + Vector2(0, -8)) < 30.0: return true
	if not G.flag_get("thorn_open") and absf(p.y - TH_BRAM.y + 14.0) < 26.0: return true
	if not G.flag_get("thorn_cut") and p.y > TH_CUT.y - 24.0 and absf(p.x - TH_CUT.x) < 90.0: return true
	return false

func vx_blocked(p: Vector2) -> bool:
	if room == "thorn": return thorn_blocked(p)
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	return Vector2(clampf(focus.x, 640.0, TH.x - 640.0), clampf(focus.y, 360.0, TH.y - 360.0))

# ---------------------------------------------------------------- coming and going
func vx_door_out(r: String) -> Vector2:
	if r == "thorn": return THORN_SOUTH + Vector2(44, 0) if th_exit == "village" else THORN_DOOR + Vector2(40, 0)
	if HOME_DOORS.has(home_id(r)): return HOME_DOORS[home_id(r)] + Vector2(0, 34)
	return super(r)

func vx_scene_enter(r: String) -> void:
	if r == "thorn":
		if th_exit == "village": P.pos = TH_VIL + Vector2(0, -34); P.face = Vector2.UP
		else: P.pos = TH_FARM + Vector2(-34, 0); P.face = Vector2.LEFT
		toast("Thornwood" if G.flag_get("thorn_seen") else "Thornwood. The farm goes quiet behind you.", 2.5)
		G.s.flags["thorn_seen"] = true
	super(r)

# the wood has two doors and remembers which one you used
func thorn_go(by: String) -> void:
	th_exit = by
	enter_room("thorn")

func thorn_leave(by: String) -> void:
	th_exit = by
	Sfx.play("door")
	travel(leave_room_now, "right" if by == "farm" else "down")

# ---------------------------------------------------------------- the valley side
func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	for id in HOME_DOORS: pts["%s's door" % id] = HOME_DOORS[id] + Vector2(0, 34)
	pts["thornwood gap"] = THORN_DOOR + Vector2(40, 0)
	pts["thornwood track"] = THORN_SOUTH + Vector2(44, 0)
	return pts

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	for id in HOME_DOORS:
		if pp.distance_to(HOME_DOORS[id]) < 130.0:
			list.append({"id": "wd:home:" + id, "pos": HOME_DOORS[id] + Vector2(0, 14), "r": 54.0, "label": home_label(id)})
	if pp.distance_to(THORN_DOOR) < 160.0: list.append({"id": "wd:thorn", "pos": THORN_DOOR, "r": 80.0, "label": "Into Thornwood"})
	if pp.distance_to(THORN_SOUTH) < 160.0:
		list.append({"id": "wd:south", "pos": THORN_SOUTH, "r": 80.0, "label": "The track into Thornwood" if G.flag_get("thorn_cut") else "A track, blocked by a fallen tree on the far side"})

func vx_world_interact(id: String) -> bool:
	if id.begins_with("wd:home:"): home_knock(id.substr(8)); return true
	match id:
		"wd:thorn": thorn_go("farm"); return true
		"wd:south":
			if G.flag_get("thorn_cut"): thorn_go("village")
			else: toast("There's a tree down across it, further in. You'd have to clear it from the Thornwood side.", 3.0); Sfx.play("cancel")
			return true
	return super(id)

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	lab.call(THORN_DOOR, "Thornwood", Color("8ad06a"))
	if G.flag_get("thorn_cut"): lab.call(THORN_SOUTH, "Thornwood track", Color("8ad06a"))
	for id in HOME_DOORS:
		if G.home_open(id): lab.call(HOME_DOORS[id], String(G.NPCS[id].n).split(" ")[0] + "'s", Color("d0b070"))

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	var f := ThemeDB.fallback_font
	for id in HOME_DOORS:
		var d: Vector2 = HOME_DOORS[id]
		if not vr.has_point(d): continue
		var k: float = label_fade(d, 110.0, 200.0)
		if k <= 0.02 or P.pos.distance_to(d + Vector2(0, 30)) < 58.0: continue      # on the doorstep the prompt says it
		var op: bool = G.home_open(id)
		Art.otext(self, f, d + Vector2(0, 58), String(G.HOMES[id].n) if op else "%s  (%d hearts)" % [G.HOMES[id].n, int(G.HOMES[id].h)], 13, Color(1.0, 0.92, 0.66, k) if op else Color(0.86, 0.86, 0.86, k * 0.9))
	if vr.has_point(THORN_DOOR):
		Art.piece(self, "a11_arch", THORN_DOOR + Vector2(8, 30), 1.35)
		var k2: float = label_fade(THORN_DOOR, 160.0, 300.0)
		if k2 > 0.02: Art.otext(self, f, THORN_DOOR + Vector2(20, 50), "Thornwood", 13, Color(1.0, 0.88, 0.54, k2))
	if vr.has_point(THORN_SOUTH):
		Art.piece(self, "a11_sign", THORN_SOUTH + Vector2(6, -26), 1.1)
		if not G.flag_get("thorn_cut"): Art.piece(self, "a11_log", THORN_SOUTH + Vector2(-22, 18), 0.9)

# ---------------------------------------------------------------- targets inside
func pick_target(list: Array, pp: Vector2) -> Dictionary:
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return room_pet_target(pp, best)

func vx_room_target(pp: Vector2) -> Dictionary:
	var hid := home_id(room)
	if hid != "":
		var l: Array = [{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step outside"}]
		var hr: Dictionary = HOME_ROOMS[hid]
		var h: Dictionary = G.HOMES[hid]
		l.append({"id": "hm:keep", "pos": hr.keep, "r": 62.0, "label": String(h.keep) if G.home_kept(hid) else "Look closer: %s" % String(h.keep).to_lower()})
		l.append({"id": "hm:day", "pos": hr.day, "r": 62.0, "label": "%s%s" % [h.day, "  (done for today)" if G.home_today(hid) else ""]})
		if host_in(hid): l.append({"id": "npc:" + hid, "pos": hr.host, "r": 70.0, "label": "Talk to %s" % G.NPCS[hid].n})
		return pick_target(l, pp)
	if room == "thorn":
		var l2: Array = []
		wild_targets(l2)
		l2 = l2.filter(func(t): return String(t.id) != "r:out")
		thorn_targets(l2, pp)
		return pick_target(l2, pp)
	return super(pp)

func thorn_targets(l: Array, pp: Vector2) -> void:
	l.append({"id": "th:farm", "pos": TH_FARM + Vector2(14, 0), "r": 62.0, "label": "Back to the farm"})
	l.append({"id": "th:glade", "pos": TH_GLADE, "r": 62.0, "label": "The deer path to the Greenwood Glade"})
	l.append({"id": "th:orch", "pos": TH_ORCH, "r": 62.0, "label": "Through the hedge to the Old Orchard"})
	if G.flag_get("thorn_cut"): l.append({"id": "th:vil", "pos": TH_VIL + Vector2(0, 14), "r": 62.0, "label": "Down to North Lane and the village"})
	else: l.append({"id": "th:cut", "pos": TH_CUT + Vector2(0, -34), "r": 66.0, "label": "Clear the fallen tree  (12 energy)"})
	if not G.flag_get("thorn_open"):
		l.append({"id": "th:bram", "pos": TH_BRAM + Vector2(0, 30), "r": 66.0, "label": "Cut back the brambles  (12 energy)" if int(G.s.tools[3]) >= 1 else "Old brambles, thick as your wrist  (needs a copper axe)"})
	else: l.append({"id": "th:chest", "pos": TH_CHEST + Vector2(0, 32), "r": 62.0, "label": "The altar in the grove" if G.flag_get("thorn_chest") else "Something is laid on the altar"})
	var ow: bool = int(G.s.get("oak_week", -1)) == G.week()
	l.append({"id": "th:oak", "pos": TH_OAK + Vector2(0, 42), "r": 74.0, "label": "The hollow oak  (blessed until the week turns)" if ow else "The hollow oak: leave something you foraged"})
	for i in TH_PAGES.size():
		if not G.flag_get("thorn_p%d" % i): l.append({"id": "th:page:%d" % i, "pos": TH_PAGES[i], "r": 54.0, "label": "A page, caught in the grass"})
	var e: float = th_pool_e(pp)
	if e < 1.55: l.append({"id": "th:fish", "pos": pp + Vector2(0, -6), "r": 40.0, "label": "Fish the shaded pool" if G.season() != 3 else "Fish through the ice"})

func vx_interact(id: String) -> bool:
	var hid := home_id(room)
	if hid != "": return home_interact(hid, id)
	if room == "thorn": return thorn_interact(id)
	return super(id)

func home_interact(hid: String, id: String) -> bool:
	var h: Dictionary = G.HOMES[hid]
	match id:
		"hm:keep":
			var ls: Array = []
			for t in h.text: ls.append({"who": "", "text": String(t)})
			if not G.home_kept(hid):
				var got: Array = G.home_keepsake(hid)
				ls.append({"who": "", "text": "(+%s. %s)" % [got[0], got[1]]})
				Sfx.play("secret", -3.0); G.save()
			else: ls.append({"who": "", "text": "(%s)" % String(h.perk)})
			say_lines(ls)
			return true
		"hm:day":
			var was: bool = G.home_today(hid)
			toast(G.home_daily(hid), 4.0)
			if was: Sfx.play("cancel")
			else: Sfx.play("harvest", -5.0); G.save()
			return true
	return false

# the cheapest thing you foraged, for the oak (it isn't proud)
func oak_gift() -> String:
	var best := ""
	for k in G.s.crops:
		if int(G.s.crops[k]) <= 0 or not G.FORAGE.has(k): continue
		if best == "" or G.item_sell(k) < G.item_sell(best): best = String(k)
	return best

func thorn_interact(id: String) -> bool:
	if id.begins_with("th:page:"):
		var n: int = G.thorn_page(int(id.substr(8)))
		var txt: Array = ["\"The oak was hollow when my grandmother was small. She says it was hollow when hers was.\"",
			"\"Third day of rain. The pool is up over the reeds, and the eels are walking to the river, pleased with themselves.\"",
			"\"There's a stone in the grove past the brambles. Nobody put it there. I asked everybody.\"",
			"\"If I lose this book I shall say the wood wanted it back.\""]
		var ls: Array = [{"who": "A page in Wren's hand", "text": txt[int(id.substr(8))]}]
		if n >= G.THORN_PAGES: ls.append({"who": "", "text": "That's all four. You press them flat and leave them on Wren's step. (+2 hearts with Wren, and a better chance of picking two when you forage, for good.)"})
		else: ls.append({"who": "", "text": "(Page %d of %d)" % [n, G.THORN_PAGES]})
		say_lines(ls); Sfx.play("secret", -4.0); G.save()
		return true
	match id:
		"th:farm": thorn_leave("farm"); return true
		"th:vil": thorn_leave("village"); return true
		"th:glade": enter_room("glade"); return true
		"th:orch": enter_room("orchard"); return true
		"th:cut":
			if not G.spend(12.0): toast("Too tired. Sleep, or eat something, and come back.", 2.2); return true
			G.set_flag("thorn_cut"); Sfx.play("rock", -3.0)
			fx_burst(TH_CUT, Color("8a6a40"), 16, 90.0, 60.0)
			toast("The trunk rolls aside. The south track is open: it comes out by the Old Seed House.", 4.0); G.save()
			return true
		"th:bram":
			if int(G.s.tools[3]) < 1: toast("Your axe skids off. Brann could put a copper edge on it.", 2.8); Sfx.play("cancel"); return true
			if not G.spend(12.0): toast("Too tired. Sleep, or eat something, and come back.", 2.2); return true
			G.set_flag("thorn_open"); Sfx.play("rock", -3.0)
			fx_burst(TH_BRAM, Color("4f7c38"), 18, 90.0, 60.0)
			toast("The brambles come away. There's a grove behind them.", 3.5); G.save()
			return true
		"th:chest":
			if G.flag_get("thorn_chest"):
				say_lines([{"who": "", "text": "The stone is warm, even in the shade. Your hands ache less than they did."}]); return true
			G.set_flag("thorn_chest"); G.inv_add("crops", "ancient_coin", 1)
			say_lines([{"who": "", "text": "A pair of old gloves on an altar, folded as if someone meant to come straight back. There's a coin in the left one."},
				{"who": "", "text": "They fit. (+1 %s. Everything you do costs 5%% less energy, for good.)" % G.item_name("ancient_coin").to_lower()}])
			Sfx.play("secret", -3.0); G.save()
			return true
		"th:oak":
			if int(G.s.get("oak_week", -1)) == G.week(): toast("The oak has what it wants this week. You feel well.", 2.5); return true
			var g := oak_gift()
			if g == "":
				say_lines([{"who": "", "text": "An oak older than the valley's name, hollow enough to stand in. Inside, people have left berries, mushrooms, a sprig of holly."},
					{"who": "", "text": "Bring something you foraged and leave it here: the wood looks after you for the rest of the week."}]); return true
			G.inv_take("crops", g, 1)
			G.s["oak_week"] = G.week()
			G.s.en = minf(float(G.max_en()), float(G.s.en) + 15.0)
			toast("You leave the %s in the hollow. +15 maximum energy until the week turns." % G.item_name(g).to_lower(), 4.0)
			Sfx.play("spell", -6.0); G.save()
			return true
		"th:fish":
			P.face = (TH_POOL - P.pos).normalized()
			start_fish(false); fs["wood"] = true
			return true
	return false

# ---------------------------------------------------------------- drawing: homes
func room_pieces(r: String) -> Array:
	if home_id(r) != "": return HOME_ROOMS[home_id(r)].pieces.filter(func(p): return float(p[3]) > 0.0)
	return super(r)

func vx_draw_back() -> void:
	var hid := home_id(room)
	if hid == "": super(); return
	var wall: Color = HOME_ROOMS[hid].wall
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			if ty < 4: _tile_tint("ci_wt%d" % ty, at, wall)
			else:
				var fk: float = vnoise(float(tx) / 5.0 + float(hid.length()) * 3.0, float(ty) / 5.0 + 6.0)
				_tile_tint(String(ROOMS[room].fl), at, FLOOR_LO.lerp(FLOOR_HI, fk))
	for wx in [340.0, 940.0]: Art.piece_tl(self, "fu_T_win", Vector2(wx - 32.0, 172), Vector2(64, 64))
	# the keepsake glints until you've looked
	if not G.home_kept(hid):
		var tk: float = float(Time.get_ticks_msec()) / 1000.0
		var kp: Vector2 = HOME_ROOMS[hid].keep
		draw_circle(kp + Vector2(0, 2), 20.0 + 3.0 * sin(tk * 2.4), Color(1.0, 0.90, 0.55, 0.20))

func vx_room_ds(ds: Array) -> void:
	super(ds)
	var hid := home_id(room)
	if hid != "" and host_in(hid): ds.append({"y": Vector2(HOME_ROOMS[hid].host).y + 8.0, "k": "vx", "w": "host", "id": hid})

func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("w", "")) == "host":
		var hp: Vector2 = HOME_ROOMS[e.id].host
		draw_circle(hp + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
		Art.person(self, G.npc_sheet(String(e.id)), hp + Vector2(0, 8), Vector2.DOWN, false, tms)
		return
	super(e, f, tms)

# ---------------------------------------------------------------- drawing: Thornwood
# the ground never changes within a season, so it is drawn once into a texture (like the valley's ground chunks)
func thorn_ground_ready() -> void:
	var fsx: float = get_viewport().get_final_transform().get_scale().x if get_viewport() != null else 1.0
	var sc: float = clampf(snappedf(fsx, 0.25), 1.0, 2.0)
	var sig := "%d|%.2f" % [G.season(), sc]
	if th_vp != null and sig == th_sig: return
	if th_vp != null: th_vp.queue_free()
	th_sig = sig
	th_vp = SubViewport.new()
	th_vp.size = Vector2i(TH * sc)
	th_vp.disable_3d = true
	th_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	th_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n: Node2D = preload("res://wood_ground.gd").new()
	n.set("w", self); n.scale = Vector2(sc, sc)
	th_vp.add_child(n); add_child(th_vp)

func draw_thorn_ground(n: CanvasItem) -> void:
	cv = n; zone_on = true
	if zone_dirt.is_empty(): th_lay_paths()
	var st: Color = SEASON_TURF[G.season()]
	for ty in int(TH.y / 32.0):
		for tx in int(TH.x / 32.0):
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var c := at + Vector2(16, 16)
			var h: float = hash_f(tx + 71, ty + 29)
			var d: float = th_d(c)
			var k: float = vnoise(float(tx) / 8.0 + 3.0, float(ty) / 8.0 + 8.0) * 0.7 + vnoise(float(tx) / 3.0, float(ty) / 3.0) * 0.3
			var base: Color = GRASS_LO.lerp(GRASS_HI, k) * Color(0.86, 0.94, 0.86)
			# the light goes as the trees close in
			base = base.lerp(Color(0.58, 0.70, 0.58), smoothstep(10.0, 330.0, d))
			_tile_tint("gr0" if h < 0.6 else "gr%d" % (1 + int(h * 10.0) % 4), at, Color(base.r * st.r, base.g * st.g, base.b * st.b))
			if G.season() == 3: n.draw_rect(Rect2(at, Vector2(32, 32)), Color(0.93, 0.96, 1.0, 0.66 + k * 0.16 - 0.20 * smoothstep(10.0, 330.0, d)))
			if d > -26.0 and h > 0.70: Art.piece(n, "cl_tuft" if h > 0.8 else "cl_tuftg", c + Vector2(hash_f(ty, tx + 3) * 26.0 - 13.0, 4.0 + hash_f(tx, ty + 9) * 22.0), 0.75 + h * 0.2, Color(0.72, 0.88, 0.72))
			elif d > 6.0 and h < 0.10: Art.piece(n, "a11_fern" if h < 0.05 else "a11_fern2", c + Vector2(0, 14), 1.1, Color(0.74, 0.86, 0.74))
			elif d <= -30.0 and h > 0.93: Art.piece(n, "cl_tuftg", c + Vector2(0, 12), 0.7)
	# trodden paths: the valley's own earth tiles and grassy edges
	for cell in zone_dirt:
		var at2 := Vector2(cell) * 32.0
		var h2: float = hash_f(cell.x + 71, cell.y + 29)
		_tile_tint("sd%d" % (int(h2 * 10.0) % 4), at2, Color(0.96, 0.78, 0.66))
		dirt_edges(cell, at2, h2, Color(0.90 * st.r, 0.98 * st.g, 0.88 * st.b))
	zone_on = false
	# reeds round the pool (its water is drawn live)
	for i in 15:
		var an2: float = TAU * float(i) / 15.0 + 0.2
		if i % 5 == 2: continue
		Art.piece(n, "a13_reedS" if i % 3 == 0 else "cl_tuft", TH_POOL + Vector2(cos(an2), sin(an2)) * TH_POOL_R * 1.10 + Vector2(0, 14), 0.8 if i % 3 == 0 else 0.9)
	# the oak's own ring of shade and mushrooms
	Art.piece(n, "a11_ring", TH_OAK + Vector2(150, 70), 1.3)
	if G.season() != 3:
		Art.piece(n, "a11_flowers", Vector2(620, 900), 1.1); Art.piece(n, "a11_flowers", Vector2(1180, 1500), 1.1); Art.piece(n, "a11_flowers", Vector2(880, 270), 1.1)
	cv = self

# which cells the paths cover: two wide, wandering a little, along every way and across the clearings
const TH_PATHS := [[Vector2(1536, 910), Vector2(1240, 900), Vector2(1000, 860), Vector2(850, 850), Vector2(690, 850), Vector2(520, 780), Vector2(400, 730), Vector2(290, 716), Vector2(0, 706)],
	[Vector2(690, 850), Vector2(610, 960), Vector2(580, 1080), Vector2(540, 1160), Vector2(410, 1190), Vector2(450, 1390), Vector2(560, 1440), Vector2(760, 1480), Vector2(980, 1440), Vector2(1230, 1360), Vector2(1330, 960), Vector2(1330, 900)],
	[Vector2(760, 1480), Vector2(760, 1664)], [Vector2(1320, 900), Vector2(1300, 760), Vector2(1250, 640), Vector2(1330, 550), Vector2(1536, 520)],
	[Vector2(850, 850), Vector2(900, 700), Vector2(860, 590), Vector2(770, 540), Vector2(760, 220)]]
func th_lay_paths() -> void:
	for ln in TH_PATHS:
		for i in ln.size() - 1:
			var a: Vector2 = ln[i]
			var b: Vector2 = ln[i + 1]
			var steps: int = maxi(1, int(a.distance_to(b) / 8.0))
			for k in steps + 1:
				var p: Vector2 = a.lerp(b, float(k) / float(steps))
				p += Vector2(sin(p.y * 0.017) * 9.0, sin(p.x * 0.015) * 9.0)
				for o in [Vector2(-15, -15), Vector2(15, -15), Vector2(-15, 15), Vector2(15, 15)]:
					var c := Vector2i(int(floor((p.x + o.x) / 32.0)), int(floor((p.y + o.y) / 32.0)))
					if th_pool_e(Vector2(c) * 32.0 + Vector2(16, 16)) > 1.2: zone_dirt[c] = true

# the trees: a wall round every clearing, kept back where they'd stand between you and the ground you walk on
func th_make_trees() -> void:
	for gy in range(0, 46):
		for gx in range(-1, 34):
			var h: float = hash_f(gx + 210, gy + 77)
			var p := Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 14.0, float(gy) * 40.0 + hash_f(gy + 9, gx) * 10.0)
			if th_d(p) < 24.0 or th_d(p + Vector2(0, -56)) < -4.0 or th_d(p + Vector2(0, -110)) < -36.0: continue
			var sh: float = 0.56 + 0.30 * vnoise(float(gx) / 4.0 + 2.0, float(gy) / 4.0 + 5.0)
			var edge: float = clampf(1.0 - (th_d(p) - 24.0) / 70.0, 0.0, 1.0)
			sh = lerpf(sh, 0.92, edge * 0.7)
			var nm: String = ["cl_pineS", "cl_pineT", "cl_pineU", "cl_pineM"][int(h * 977.0) % 4]
			var sc: float = 0.85 + h * 0.3
			if h > 0.93: nm = "a11_birch"; sc = 0.95
			elif h > 0.60: nm = ["cl_oak1", "cl_oak3", "cl_oak4", "cl_oak2"][int(h * 977.0) % 4]; sc = 0.72 + h * 0.2
			th_trees.append([p, nm, sc, Color(sh, sh + 0.08, sh + 0.02)])

func vx_draw_zone(f: Font) -> void:
	thorn_ground_ready()
	var tms := float(Time.get_ticks_msec())
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vis := Rect2(o, Vector2(1280, 720)).grow(40)
	draw_rect(vis, Color("23382a"))
	draw_texture_rect(th_vp.get_texture(), Rect2(Vector2.ZERO, TH), false)
	draw_pool(TH_POOL, TH_POOL_R)
	if G.season() != 3:
		Art.piece(self, "a13_pad0", TH_POOL + Vector2(-60, 10), 1.0); Art.piece(self, "a13_pad1", TH_POOL + Vector2(66, 34), 0.9)
	draw_wild_room()
	if th_trees.is_empty(): th_make_trees()
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE):
		if Rect2(o - Vector2(200, 20), Vector2(1680, 1080)).has_point(at): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for t in th_trees:
		if Rect2(o - Vector2(90, 10), Vector2(1460, 930)).has_point(t[0]): ds.append({"y": Vector2(t[0]).y, "k": "p", "nm": t[1], "p": t[0], "sc": t[2], "mod": t[3]})
	add.call("a11_oak", TH_OAK + Vector2(0, 22), 2.1)
	add.call("a11_arch", TH_FARM + Vector2(16, 30), 1.2)
	add.call("a11_sign", Vector2(1290, 862), 1.2)
	add.call("a11_sign", TH_GLADE + Vector2(80, -44), 1.1)
	add.call("a13_archR", TH_ORCH + Vector2(6, 26), 1.0)
	add.call("a11_log", Vector2(540, 1500), 1.1); add.call("a11_boulder", Vector2(1300, 1370), 1.0); add.call("a11_stump", Vector2(1100, 580), 1.2)
	add.call("a11_stump", Vector2(410, 660), 1.1)
	if not G.flag_get("thorn_cut"): add.call("a11_log", TH_CUT + Vector2(0, 10), 1.7)
	if not G.flag_get("thorn_open"):
		for bx in [-42.0, 0.0, 42.0]: add.call("a11_bramble", TH_BRAM + Vector2(bx, 6.0 + absf(bx) * 0.1), 1.0)
	add.call("tf_altar3" if G.flag_get("thorn_chest") else "tf_altar0", TH_CHEST + Vector2(0, 14), 1.6)
	for sx in [-1.0, 1.0]: add.call("a11_shrine", TH_CHEST + Vector2(sx * 110.0, 30.0), 1.5)
	for i in TH_PAGES.size():
		if not G.flag_get("thorn_p%d" % i): ds.append({"y": Vector2(TH_PAGES[i]).y, "k": "page", "p": TH_PAGES[i]})
	if pet_follows(): ds.append({"y": pet_pos.y, "k": "pet"})
	ds.append({"y": P.pos.y + 8.0, "k": "me"})
	ds.sort_custom(func(a, b): return a.y < b.y)
	for e in ds:
		match String(e.k):
			"p": Art.piece(self, e.nm, e.p, e.sc, e.mod)
			"page":
				var bob: float = 2.0 * sin(tms / 500.0)
				draw_circle(e.p + Vector2(0, 2), 15.0, Color(1.0, 0.95, 0.7, 0.22 + 0.08 * sin(tms / 400.0)))
				draw_rect(Rect2(e.p + Vector2(-8, -16.0 + bob), Vector2(16, 19)), Color("3a2c1a"))
				draw_rect(Rect2(e.p + Vector2(-6, -14.0 + bob), Vector2(12, 15)), Color("f0e4c4"))
				for li in 4: draw_rect(Rect2(e.p + Vector2(-4, -12.0 + bob + float(li) * 3.0), Vector2(8.0 - float(li % 2) * 3.0, 1)), Color("8a7858"))
			"pet":
				var ph: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(ph.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, tms, 1.5)
				draw_string(f, pet_pos + Vector2(-40, -34), String(ph.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"me":
				draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				draw_me(P.pos + Vector2(0, 8), tms)
	# evening comes under the trees too, and the fireflies with it
	var dk: float = night_k()
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	for i in 26:
		var bx2: float = fposmod(hash_f(i, 3) * TH.x + sin(tms / 3300.0 + float(i)) * 40.0, TH.x)
		var by2: float = fposmod(hash_f(i, 8) * TH.y + cos(tms / 4000.0 + float(i) * 1.7) * 30.0, TH.y)
		draw_circle(Vector2(bx2, by2), 2.0, Color(1.0, 0.95, 0.55, (0.12 + 0.35 * (0.5 + 0.5 * sin(tms / 600.0 + float(i) * 2.3))) * (0.45 + dk)))
