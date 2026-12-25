extends "res://world_fen.gd"
# ---------------------------------------------------------------- the Long Acre and the Winterless (v3.5)
# More farm. Two places, both out of doors (room == ""), both ground you can till:
#     The Long Acre     the wood east of the farm, below the temple road, was a field once. Behind a gate at its west side; four
#                       pieces of 8 x 8 plots, each opened by a job. G.MISSIONS m_land1..5 are the jobs, and pay for them.
#                         land1 the Stubble (NW)      25 crops brought in, and it's yours with the gate
#                         land2 Stony Piece (NE)      fourteen boulders to break with the pick
#                         land3 the Wet Field (SW)    under water: three sluices to lift, in the order of their notches
#                         land4 Thorn Piece (SE)      twelve thorns to cut. There's a hole under one of them (world_under.gd)
#     The Winterless    a map of its own (VMAP), walled in by rock, at the far end of the mushroom caves. It's always spring there:
#                       spring crops grow in it all year (G.in_vale). Once you've been in there's a way straight back to the Long Acre
# tools/bake_under.py bakes the vale's ground and the pieces; vl_d and VL_PATH must match it. The fields sit on the plot grid
const AC := Rect2(4516, 908, 868, 848)
const AC_FIELDS := [Rect2(4528, 924, 384, 384), Rect2(4960, 924, 384, 384), Rect2(4528, 1356, 384, 384), Rect2(4960, 1356, 384, 384)]
const AC_NAMES := ["the Stubble", "Stony Piece", "the Wet Field", "Thorn Piece"]
const AC_GATE := Vector2(4500, 1332)
const AC_STONES := [Vector2(5010, 980), Vector2(5120, 960), Vector2(5236, 990), Vector2(5310, 1060), Vector2(5060, 1066), Vector2(5170, 1056), Vector2(5000, 1150), Vector2(5110, 1160), Vector2(5230, 1130), Vector2(5318, 1190), Vector2(5046, 1244), Vector2(5160, 1262), Vector2(5262, 1250), Vector2(5320, 1290)]
const AC_THORNS := [Vector2(5010, 1410), Vector2(5130, 1400), Vector2(5250, 1420), Vector2(5320, 1480), Vector2(5060, 1500), Vector2(5180, 1510), Vector2(5010, 1590), Vector2(5130, 1610), Vector2(5250, 1590), Vector2(5050, 1700), Vector2(5170, 1712), Vector2(5310, 1690)]
const AC_SLUICES := [Vector2(4938, 1690), Vector2(4938, 1420), Vector2(4938, 1560)]      # in the order they want lifting: one notch, two, three
const AC_HOLE := Vector2(5310, 1700)
const AC_ARCH := Vector2(5296, 906)
# by the headland down the east side, where nobody ploughs: what's been left standing (piece, foot, size, solid)
const AC_THINGS := [["po_hay", Vector2(5398, 1130), 0.74], ["po_hay", Vector2(5408, 1184), 0.56], ["po_plough", Vector2(5398, 1560), 0.7], ["cl_oak1", Vector2(5424, 1000), 0.85], ["cl_oak3", Vector2(5420, 1420), 0.9], ["a11_birch", Vector2(5430, 1690), 0.8]]
const AC_SIGN := Vector2(4456, 1290)
const VL_CAVE := Vector2(5952 + 1320, 1888 + 1130)
const VL_CUT := Vector2(5952 + 1120, 1888 + 262)
const VL_STONE := Vector2(5952 + 560, 1888 + 360)
const VL_PATH := [Vector2(1320, 1180), Vector2(1320, 1010), Vector2(1296, 940), Vector2(500, 940), Vector2(440, 440)]
const VL_POOL := Vector2(5952 + 330, 1888 + 330)
const VL_TREES := [[Vector2(700, 262), "cl_cherry", 1.0], [Vector2(900, 250), "cl_apple", 1.0], [Vector2(1330, 420), "cl_cherry", 1.0], [Vector2(1360, 700), "cl_apple", 1.0], [Vector2(250, 640), "cl_cherry", 1.05], [Vector2(300, 860), "a11_birch", 1.0], [Vector2(1120, 1040), "a11_birch", 0.95], [Vector2(640, 1050), "cl_cherry", 1.0], [Vector2(1390, 560), "cl_cherry", 0.9], [Vector2(216, 760), "cl_apple", 0.9], [Vector2(860, 1056), "cl_cherry", 0.95], [Vector2(990, 246), "cl_cherry", 0.9]]
# whoever had it last (piece, foot, size, how far round it's solid)
const VL_THINGS := [["po_plough", Vector2(580, 560), 1.0, 14.0], ["g_d_scare", Vector2(900, 620), 1.5, 8.0], ["cl_bench", Vector2(600, 300), 0.95, 0.0], ["po_hay", Vector2(1352, 850), 1.0, 26.0], ["po_hay", Vector2(1392, 890), 0.75, 20.0], ["a13_reedL", Vector2(196, 400), 0.8, 0.0], ["a13_reedS", Vector2(240, 424), 0.9, 0.0], ["a13_reedS", Vector2(452, 260), 0.8, 0.0], ["a13_reedL", Vector2(486, 300), 0.7, 0.0], ["a12_bed0", Vector2(690, 306), 0.8, 0.0], ["a12_bed3", Vector2(1210, 266), 0.9, 0.0], ["a11_stump", Vector2(330, 940), 1.1, 8.0], ["a11_log", Vector2(1000, 1062), 0.9, 0.0]]
var vl_trees: Array = []

func acre() -> Dictionary:
	if not G.s.has("acre"): G.s["acre"] = {"st": 0, "th": 0, "sl": 0}
	return G.s.acre
func land(i: int) -> bool: return G.flag_get("land%d" % i)
func acre_field(p: Vector2) -> int:
	for i in 4: if Rect2(AC_FIELDS[i]).has_point(p): return i
	return -1
func bits(n: int) -> int:
	var c := 0
	while n > 0: c += n & 1; n >>= 1
	return c

# ---------------------------------------------------------------- where you can stand, and what you can till
func lx_solids() -> Array:
	var s: Array = super()
	s.append(Rect2(FARM_X1, 300, W - FARM_X1, AC.position.y - 300.0) if not G.flag_get("vale_seen") else Rect2(FARM_X1, 300, W - FARM_X1, AC.position.y - 340.0))
	if G.flag_get("vale_seen"): s.append(Rect2(FARM_X1, 860, AC_ARCH.x - 24.0 - FARM_X1, 48)); s.append(Rect2(AC_ARCH.x + 24.0, 860, W - AC_ARCH.x - 24.0, 48))
	s.append(Rect2(FARM_X1, AC.end.y, W - FARM_X1, BAND_Y0 - AC.end.y))
	if not land(1): s.append(Rect2(FARM_X1, AC.position.y - 8.0, W - FARM_X1, AC.size.y + 16.0))
	else:
		s.append(Rect2(FARM_X1, AC.position.y, 26, AC_GATE.y - 44.0 - AC.position.y)); s.append(Rect2(FARM_X1, AC_GATE.y + 44.0, 26, AC.end.y - AC_GATE.y - 44.0))
		if not land(3): s.append(ac_flood().grow(-12.0))
		for q in AC_SLUICES: s.append(Rect2(Vector2(q) + Vector2(-14, -14), Vector2(28, 8)))
	# the rock round the vale: too high to fly out of
	var b: Rect2 = VMAP
	s.append(Rect2(b.position.x - 80.0, b.position.y - 60.0, b.size.x + 160.0, 90)); s.append(Rect2(b.position.x - 80.0, b.end.y - 14.0, b.size.x + 160.0, 90))
	s.append(Rect2(b.position.x - 80.0, b.position.y, 100, b.size.y)); s.append(Rect2(b.end.x - 20.0, b.position.y, 100, b.size.y))
	return s

func lx_rounds() -> Array:
	var r: Array = super()
	if land(1):
		for i in AC_STONES.size(): if not land(2) and not (int(acre().st) >> i) & 1: r.append([Vector2(AC_STONES[i]) + Vector2(0, -12), 18.0])
		for i in AC_THORNS.size(): if not land(4) and not (int(acre().th) >> i) & 1: r.append([Vector2(AC_THORNS[i]) + Vector2(0, -12), 22.0])
	for q in VL_TREES: r.append([VMAP.position + Vector2(q[0]) + Vector2(-16 if q[1] == "a11_birch" else 0, -6), 10.0])
	r.append([VL_STONE + Vector2(0, -8), 16.0])
	for a in [[GLADE_DOOR + Vector2(0, -6), 1.6], [THORN_DOOR + Vector2(8, 30), 1.35], [RUINS_POS + Vector2(0, -2), 1.1]]:      # the old arches: you go through them, not through the legs
		for sd in [-1.0, 1.0]: r.append([Vector2(a[0]) + Vector2(38.0 * float(a[1]) * sd, -8.0), 5.0])
	for q in VL_THINGS: if float(q[3]) > 0.0: r.append([VMAP.position + Vector2(q[1]) + Vector2(0, -8), float(q[3])])
	return r

# how far outside the vale's grass: the same shape the baker cuts, near enough
func vl_d(q: Vector2) -> float:
	var u := Vector2(absf(q.x - 800.0) / 640.0, absf(q.y - 640.0) / 440.0)
	var d: float = (pow(pow(u.x, 4.0) + pow(u.y, 4.0), 0.25) - 1.0) * 440.0
	return minf(d, maxf(absf(q.x - 1320.0) - 46.0, absf(q.y - 1040.0) - 114.0))
func vl_pool(p: Vector2) -> bool: return ((p - VL_POOL) / Vector2(158, 82)).length() < 1.0
func vl_path(q: Vector2) -> float:
	var best := 1e9
	for i in VL_PATH.size() - 1: best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, VL_PATH[i], VL_PATH[i + 1])))
	return best

func lx_blocked(p: Vector2) -> bool:
	if area_of(p) == "vale": return vl_d(p - VMAP.position) > -11.0 or vl_pool(p)
	return super(p)
func in_water(p: Vector2) -> bool:
	if area_of(p) == "vale": return vl_pool(p)
	return super(p)
func cast_water(p: Vector2) -> bool: return vl_pool(p) if room == "" and area_of(p) == "vale" else super(p)

func _plot_ground_ok(c: Vector2i) -> bool:
	var p: Vector2 = plot_center(c)
	if room == "" and area_of(p) == "vale":
		if not G.flag_get("vale_seen") or vl_path(p - VMAP.position) < 46.0 or p.distance_to(VL_CUT) < 90.0 or p.distance_to(VL_CAVE) < 90.0: return false
		for q in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 20), Vector2(20, 20)]: if blocked(p + q): return false
		return acre_decor_ok(p)
	if room != "" or p.x < FARM_X1 or area_of(p) != "farm": return super(c)
	var f: int = acre_field(p)
	if f < 0 or not land(f + 1): return false
	for q in [Vector2(-18, -18), Vector2(18, -18), Vector2(-18, 18), Vector2(18, 18)]: if blocked(p + q): return false
	return not (land(4) and p.distance_to(AC_HOLE + Vector2(0, -20)) < 62.0) and acre_decor_ok(p)

func acre_decor_ok(p: Vector2) -> bool:
	for d in G.s.decor:
		var o: Vector2 = (Vector2(d.x, d.y) - p).abs()
		if o.x < 40.0 and o.y < 40.0 and (not G.LAY.has(d.k) or G.LAY[d.k].has("tile")): return false
	return true

# ---- the wood stops at the acre: no floor or trees of it inside, and none close enough below to hang over the bottom row
func in_acre(p: Vector2) -> bool: return p.x > FARM_X1 + 8.0 and p.x < W + 60.0 and p.y > AC.position.y - 6.0 and p.y < BAND_Y0 + 2.0
func forest_hole(p: Vector2) -> bool: return in_acre(p) or (G.flag_get("vale_seen") and absf(p.x - AC_ARCH.x) < 176.0 and p.y > 850.0 and p.y < AC.position.y) or super(p)
# cart ruts, not a road: a road's a square wide each way, and the lanes between the fields are only a square and a half
const AC_RUTS := [[Vector2(4404, 826), Vector2(4404, 1326)], [Vector2(4404, 1332), Vector2(5350, 1332)], [Vector2(4936, 930), Vector2(4936, 1744)]]
func draw_ruts(vis: Rect2) -> void:
	var c: Color = [Color("b98a4a"), Color("b98a4a"), Color("a87a40"), Color("b9b4b0")][G.season()]
	for r in AC_RUTS:
		var a: Vector2 = r[0]; var b: Vector2 = r[1]; var up: bool = a.x == b.x; var n: int = int(a.distance_to(b) / 8.0)
		for i in n:
			var p: Vector2 = a.lerp(b, float(i) / float(n)).round()
			if not vis.grow(30).has_point(p): continue
			for sd in [-1.0, 1.0]:
				var h: float = hash_f(i + int(a.x), int(sd) + 7 + int(a.y))
				if h < 0.10: continue
				var w: float = 6.0 + 4.0 * h; var off: float = sd * 11.0 + roundf(sin(float(i) * 0.31) * 2.0)
				var q := Rect2(p + (Vector2(off - w * 0.5, 0) if up else Vector2(0, off - w * 0.5)), Vector2(w, 8) if up else Vector2(8, w))
				cv.draw_rect(q, c.darkened(0.16 * hash_f(i, 11))); cv.draw_rect(Rect2(q.position, Vector2(2, 8) if up else Vector2(8, 2)), c.darkened(0.34))

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["the Long Acre's gate"] = AC_GATE + Vector2(-50, 0)
	if land(1): pts["the Stubble"] = Vector2(4700, 1100); pts["the sluices"] = Vector2(AC_SLUICES[1]) + Vector2(36, 12)
	if land(4): pts["the hole"] = AC_HOLE + Vector2(0, 34)
	if G.flag_get("vale_seen"): pts["the Winterless"] = VL_CUT + Vector2(0, 44); pts["the Winterless, its pool"] = VL_POOL + Vector2(120, 80)
	return pts

# ---------------------------------------------------------------- what you can do there
func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	var ar: String = area_of(pp)
	if ar == "vale":
		list.append({"id": "ac:vcave", "pos": VL_CAVE, "r": 74.0, "label": "Back down into the Underwood"})
		list.append({"id": "ac:vcut", "pos": VL_CUT + Vector2(0, 10), "r": 74.0, "label": "Through the rock to the Long Acre"})
		list.append({"id": "ac:vplough", "pos": VMAP.position + Vector2(580, 566), "r": 48.0, "label": "A plough, left in the ground"})
		list.append({"id": "ac:vscare", "pos": VMAP.position + Vector2(900, 630), "r": 46.0, "label": "A scarecrow"})
		list.append({"id": "ac:vstone", "pos": VL_STONE + Vector2(0, 8), "r": 56.0, "label": "A stone with writing on it"})
		if vl_pool(pp + (VL_POOL - pp).normalized() * 40.0): list.append({"id": "ac:vfish", "pos": pp, "r": 30.0, "label": "Fish the pool"})
		return
	if ar != "farm" or pp.x < 4300.0: return
	if not land(1): list.append({"id": "ac:gate", "pos": AC_GATE + Vector2(-34, 0), "r": 78.0, "label": "Open the gate" if G.stat("harvest") >= 25 else "A gate, grown shut"}); return
	list.append({"id": "ac:sign", "pos": AC_SIGN, "r": 44.0, "label": "The Long Acre"})
	if G.flag_get("vale_seen"): list.append({"id": "ac:arch", "pos": AC_ARCH + Vector2(0, 14), "r": 64.0, "label": "Through the rock to the Winterless"})
	if land(4): list.append({"id": "under", "pos": AC_HOLE + Vector2(0, -10), "r": 66.0, "label": "Climb down the hole"})
	else:
		for i in AC_THORNS.size(): if not (int(acre().th) >> i) & 1: list.append({"id": "ac:th%d" % i, "pos": AC_THORNS[i], "r": 58.0, "label": "Cut the thorns  (%d left)" % (AC_THORNS.size() - bits(int(acre().th)))})
	if not land(2):
		for i in AC_STONES.size(): if not (int(acre().st) >> i) & 1: list.append({"id": "ac:st%d" % i, "pos": AC_STONES[i], "r": 56.0, "label": "Break the boulder  (%d left)" % (AC_STONES.size() - bits(int(acre().st)))})
	if not land(3):
		for i in 3: list.append({"id": "ac:sl%d" % i, "pos": Vector2(AC_SLUICES[i]) + Vector2(10, 6), "r": 52.0, "label": "The sluice's up" if i < int(acre().sl) else "Lift the sluice with %s" % ["one notch", "two notches", "three notches"][i]})

func vx_world_interact(id: String) -> bool:
	if id == "under": enter_room("under"); return true
	if not id.begins_with("ac:"): return super(id)
	if id.begins_with("ac:st"): acre_hit(id, "st", AC_STONES, 2, "pick"); return true
	if id.begins_with("ac:th"): acre_hit(id, "th", AC_THORNS, 4, "sickle"); return true
	if id.begins_with("ac:sl"): sluice(int(id.substr(5))); return true
	match id:
		"ac:gate": acre_gate()
		"ac:sign": say_lines([{"who": "The gatepost", "text": "THE LONG ACRE. Four pieces, sixty-four squares apiece."}, {"who": "", "text": acre_state()}])
		"ac:vcave": reach_go("under", "vale")
		"ac:vplough": say_lines([{"who": "", "text": "Whoever it was stopped halfway along a row and never came back to it. The handles are worn to the shape of somebody's hands. They were smaller than yours."}])
		"ac:vscare": say_lines([{"who": "", "text": "There aren't any crows here. There's never been a crow here. Somebody made him for the company."}, {"who": "", "text": "He's got a seed packet folded in his top pocket, soft as cloth. It's been read a great many times."}])
		"ac:vfish": start_fish(false); fs["river"] = true
		"ac:vcut": travel(vale_cross.bind(false), "down")
		"ac:arch": travel(vale_cross.bind(true), "up")
		"ac:vstone": say_lines([{"who": "The stone", "text": "WE COULD NOT GET THE SNOW TO COME IN. WE TRIED LEAVING THE DOOR OPEN."}, {"who": "", "text": "It's cut neatly, by somebody with the time. Under it, smaller: PLANT WHAT YOU LIKE. IT THINKS IT'S SPRING."}])
	return true

func acre_state() -> String:
	var l: Array = []
	for i in 4: if not land(i + 1): l.append([" ", "Stony Piece wants its boulders broken", "the Wet Field wants draining, by the notches", "Thorn Piece wants cutting back"][i])
	return "All four pieces are clear. It goes on for longer than you remember, every time." if l.is_empty() else "What's left: %s." % "; ".join(l)

func acre_gate() -> void:
	if G.stat("harvest") < 25:
		say_lines([{"who": "", "text": "Five bars, and a hundred years of bramble holding them shut. There's ground behind it. You can see where the furrows were."}, {"who": "A slate on the gate", "text": "NOT TILL YOU'VE BROUGHT IN TWENTY-FIVE. It eats people who can't finish a row."}, {"who": "", "text": "(%d of 25 crops harvested.)" % G.stat("harvest")}]); return
	G.set_flag("land1"); acre(); Sfx.play("door"); shake(1.0); fx_burst(AC_GATE + Vector2(0, -10), Color("7c9a4c"), 20, 110.0, 60.0); acre_changed(); G.save()
	say_lines([{"who": "", "text": "It comes open all at once, the way things do when they've made their point."}, {"who": "", "text": "It's a field. It's FOUR fields. The near one's only stubble and it'll take a hoe today. The other three have had visitors: boulders, a pond that isn't a pond, and thorns."}, {"who": "", "text": "(New missions: the Long Acre. They're in your missions list, and they pay.)"}])

func acre_changed() -> void:
	_build_solids(); chunk_rev += 1; chunk_dirty_at(Rect2(FARM_X1 - 60.0, 760, W - FARM_X1 + 60.0, BAND_Y0 - 760.0)); _pgo_sig = ""

func acre_hit(id: String, k: String, at: Array, fl: int, tool: String) -> void:
	var i: int = int(id.substr(5))
	if (int(acre()[k]) >> i) & 1: return
	if not G.spend(3.0): toast("Too tired. It'll still be here tomorrow. It's good at that.", 1.8); return
	P.face = (Vector2(at[i]) - P.pos).normalized()
	start_act("break" if k == "st" else "harvest", tool_wp(tool), func():
		acre()[k] = int(acre()[k]) | (1 << i)
		if k == "st": G.stone_add(2); got("+2 Stone", Color(0.86, 0.84, 0.80)); Sfx.play("rock_break"); fx_burst(Vector2(at[i]) + Vector2(0, -16), Color("b0a698"), 14, 100.0, 60.0)
		else: Sfx.play("swish"); fx_burst(Vector2(at[i]) + Vector2(0, -16), Color("5f8a3c"), 14, 100.0, 60.0)
		if k == "th" and i % 3 == 0: G.inv_add("crops", "berry"); got("+1 %s" % G.FORAGE["berry"].n, Color(0.80, 0.70, 1.0))
		if bits(int(acre()[k])) >= at.size():
			G.set_flag("land%d" % fl); Sfx.play("success")
			if fl == 2: toast("That's the last of them. Stony Piece will take a hoe.", 3.6)
			else: say_lines([{"who": "", "text": "The last of the thorns comes away, and so does what was under it."}, {"who": "", "text": "A hole, with a ladder in it. The ladder's roots, and they've grown that way on purpose. There's a warm smell coming up: bread, and rain."}])
		acre_changed(); G.save())

func sluice(i: int) -> void:
	var n: int = int(acre().sl)
	if i < n: toast("That one's up, and staying up.", 1.6); return
	if i > n:
		acre().sl = 0; acre_changed(); Sfx.play("splash"); shake(1.0); G.save()
		say_lines([{"who": "", "text": "It comes up, and the field above it lets go all at once. Every board bangs down. The water's back where it was, looking innocent."}, {"who": "Cut in the frame", "text": "ONE, THEN TWO, THEN THREE. COUNT THE NOTCHES."}]); return
	acre().sl = n + 1; Sfx.play("splash", -4.0); fx_burst(Vector2(AC_SLUICES[i]) + Vector2(10, 0), Color("9cd0e0"), 16, 90.0, 50.0)
	if n + 1 >= 3: G.set_flag("land3"); Sfx.play("success"); toast("The last of it goes off down the ditch. The Wet Field's a field: black, and flat, and good.", 4.0)
	else: toast(["", "The water drops by a foot. Something in it swears.", "Half the field's showing. Two notches down, one board to go."][n + 1], 3.0)
	acre_changed(); G.save()

func vale_cross(into: bool) -> void:
	P.pos = VL_CUT + Vector2(0, 40) if into else AC_ARCH + Vector2(0, 40); P.face = Vector2.DOWN; last_area = area_of(P.pos)
	toast("The Winterless" if into else "The Long Acre", 2.0); autosave()

# up out of the caves (world_under.gd)
func vale_arrive() -> void:
	room = ""; room_via = {}; P.pos = VL_CAVE + Vector2(0, -40); P.face = Vector2.UP; last_area = "vale"
	if G.flag_get("vale_seen"): toast("The Winterless", 2.0); return
	G.set_flag("vale_seen"); acre_changed(); Sfx.play("secret"); G.save()
	if test_mode: return
	call_deferred("say_lines", [{"who": "", "text": "Daylight, and then a great deal of it."}, {"who": "", "text": "Rock all the way round, higher than a church, and in the middle of it: grass. A fall coming down into a pool that goes nowhere. %s" % ("It's the middle of winter. There's blossom." if G.season() == 3 else "Every flower that's out is a spring one.")},
		{"who": "", "text": "It takes a hoe like butter. Spring crops will grow here all year round. (And there's a crack in the far wall, with a draught in it that smells of your own farm.)"}])

# ---------------------------------------------------------------- drawing
func ac_flood() -> Rect2:
	var n: int = int(acre().sl); var r: Rect2 = Rect2(AC_FIELDS[2]).grow(4)
	return Rect2(r.position, r.size - Vector2(96.0 * float(n), 40.0 * float(n)))

func lx_ground(vis: Rect2) -> void:
	super(vis)
	if gs() and area_of(P.pos) == "farm" and vis.end.x > 4380.0: draw_ruts(vis)
	if gd() and area_of(P.pos) == "farm" and not land(3) and vis.grow(60).intersects(ac_flood()): draw_flood(ac_flood())

func draw_flood(r: Rect2) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0; var ice: bool = G.season() == 3
	for k in 3:
		var pts := PackedVector2Array(); var g: Rect2 = r.grow([0.0, -7.0, -40.0][k])
		if g.size.x < 60.0: continue
		for i in 56:
			var a: float = float(i) / 56.0 * TAU; var c := Vector2(cos(a), sin(a)); var sq: float = 1.0 / pow(pow(absf(c.x), 5.0) + pow(absf(c.y), 5.0), 0.2)
			pts.append(g.get_center() + c * sq * g.size * 0.5 * (0.985 + 0.03 * hash_f(i, 40 + k)))
		draw_colored_polygon(pts, ([Color("54452e"), Color("4c8492"), Color("3a6c80")] if not ice else [Color("6a7480"), Color("b4ccd8"), Color("a4c0d0")])[k])
	if ice: return
	for i in 26:
		var q: Vector2 = r.position + Vector2(hash_f(i, 3), hash_f(i, 5)) * (r.size - Vector2(70, 60)) + Vector2(30, 30)
		var s: float = 0.5 + 0.5 * sin(t * 0.9 + float(i) * 2.1)
		if s > 0.4: draw_rect(Rect2(q.round(), Vector2(8.0 + 12.0 * s, 2)), Color(0.86, 0.97, 1.0, 0.36 * s))

func lx_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	var ar: String = area_of(P.pos); var big: Rect2 = vis.grow(180)
	var add := func(nm: String, p: Vector2, sc: float = 1.0, mod: Color = Color.WHITE): if big.has_point(p): ds.append({"y": p.y, "k": "ftree", "nm": nm, "p": p, "sc": sc, "mod": mod})
	if ar == "vale":
		var c := Color(0.96, 0.98, 0.96)
		if vl_trees.is_empty(): vl_make_trees()
		var gr := Rect2(view_o.x - 100.0, view_o.y - 8.0, 1480.0, 920.0)
		for d in vl_trees: if gr.has_point(d.p): ds.append(d)
		for q in VL_THINGS: add.call(q[0], VMAP.position + Vector2(q[1]), q[2])
		for q in VL_TREES: add.call(q[1], VMAP.position + Vector2(q[0]), q[2], c)
		add.call("uw_arch", VL_CUT, 1.0); ds.append({"y": VL_CAVE.y - 60.0, "k": "ftree", "nm": "uw_hole", "p": VL_CAVE + Vector2(0, 30), "sc": 1.0, "mod": Color.WHITE}); add.call("sh_pil1", VL_STONE, 1.0)
		return
	if ar != "farm" or not big.intersects(Rect2(FARM_X1 - 60.0, 760, W - FARM_X1 + 60.0, 1100)): return
	# its own edges: a row of trees between it and the farm, and a hedge along the bottom
	for i in 45:                                     # close enough that each one hides the last one's foot
		var h: float = hash_f(i, 63); var p := Vector2(4482.0 + 26.0 * hash_f(i, 61), 922.0 + 19.0 * float(i) + 6.0 * h)
		if absf(p.y - AC_GATE.y - 6.0) < 62.0: continue
		var by: bool = false
		for fr in fringe: if absf(float(fr[0].y) - p.y) < 26.0 and absf(float(fr[0].x) - p.x) < 70.0 and bool(fr[3]): by = true
		if by or i % 4 != 1: add.call("sh_bush", p, 0.70 + 0.30 * h, Color(0.94, 0.96, 0.94))
		else: add.call(["cl_pineS", "cl_oak2", "cl_pineT", "cl_oak3"][int(h * 97.0) % 4], p, 0.62 + 0.16 * h, Color(0.92, 0.94, 0.92))
	for i in 42:                                     # and down the far side, where the farm stops
		var h2: float = hash_f(i, 67); var hp := Vector2(5422.0 + 16.0 * h2, 930.0 + 20.0 * float(i) + 6.0 * h2)
		if AC_THINGS.any(func(q): return absf(float(q[1].y) - 18.0 - hp.y) < 40.0): continue
		add.call("sh_bush", hp, 0.70 + 0.26 * hash_f(i, 69), Color(0.94, 0.96, 0.94))
	for q in AC_THINGS: add.call(q[0], q[1], q[2])
	for i in 8: add.call("cl_hedgeH", Vector2(4530.0 + 124.0 * float(i), 1820), 1.0)
	for i in 3: add.call("cl_hedgeH", Vector2(4546.0 + 124.0 * float(i), 904), 1.0)
	add.call("a11_sign", AC_SIGN, 1.0); add.call("uw_gate1" if land(1) else "uw_gate0", AC_GATE + (Vector2(52, -34) if land(1) else Vector2(-14, 34)))
	if G.flag_get("vale_seen"): add.call("po_crack", AC_ARCH + Vector2(0, 4), 1.0)
	if not land(1):
		for i in 9: add.call("a11_bramble", Vector2(4516.0 + 40.0 * hash_f(i, 71), 1240.0 + 24.0 * float(i)), 0.9)
	if not land(2):
		for i in AC_STONES.size(): if not (int(acre().st) >> i) & 1: add.call("cl_boulder", AC_STONES[i], 0.8 + 0.3 * hash_f(i, 81))
	if not land(4):
		for i in AC_THORNS.size(): if not (int(acre().th) >> i) & 1: add.call("a11_bramble", AC_THORNS[i], 1.0 + 0.3 * hash_f(i, 83))
	if land(4): ds.append({"y": AC_HOLE.y - 40.0, "k": "ftree", "nm": "uw_hole", "p": AC_HOLE + Vector2(0, 14), "sc": 1.0, "mod": Color.WHITE})
	if not land(3):
		var f: Rect2 = ac_flood()
		if G.season() != 3:
			for i in 9: add.call("a13_reedS" if i % 3 else "a13_reedL", f.position + Vector2(10.0 + hash_f(i, 91) * (f.size.x - 30.0), f.size.y - 6.0) if i < 5 else f.position + Vector2(8, 50.0 + 66.0 * float(i - 5)), 0.7)
	for i in 3: add.call("uw_slu%d%s" % [i + 1, "o" if land(3) or i < int(acre().sl) else "c"], AC_SLUICES[i])

# the wood on top of the rock: never where its crowns would hang over ground you use, or stand in front of the back wall
func vl_make_trees() -> void:
	for gy in range(-1, 36):
		for gx in range(-1, 35):
			var h: float = hash_f(gx + 310, gy + 533); var q := Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 14.0, float(gy) * 40.0 + hash_f(gy + 23, gx) * 10.0); var d: float = vl_d(q)
			if d < 44.0 or vl_d(q + Vector2(0, 104)) < 8.0: continue
			if (q - Vector2(1320, 1150)).length() < 96.0: continue
			var near: bool = false
			for o in [Vector2(-34, -62), Vector2(34, -62), Vector2(-34, -108), Vector2(34, -108), Vector2(0, -150)]: if vl_d(q + o) < (4.0 if o.y > -140.0 else -14.0): near = true
			var sh: float = lerpf(0.94, 0.62 + 0.22 * vnoise(float(gx) / 4.0 + 5.0, float(gy) / 4.0 + 9.0), clampf((d - 40.0) / 130.0, 0.0, 1.0)); var nm: String = ["cl_pineT", "cl_pineU", "cl_oak3", "cl_pineS", "cl_oak1"][int(h * 977.0) % 5]; var sc: float = 0.86 + h * 0.30
			if near: nm = ["sh_bush", "a11_fern2", "sh_bush", "a11_fern"][int(h * 977.0) % 4]; sc = 0.9 + h * 0.4      # low things, along the near side
			elif h > 0.90: nm = "cl_cherry"; sc = 1.1
			vl_trees.append({"y": VMAP.position.y + q.y, "k": "ftree", "nm": nm, "p": VMAP.position + q, "sc": sc, "mod": Color(sh, sh + 0.04, sh + 0.02)})

func draw_vale_floor(vis: Rect2) -> void:
	draw_rect(vis, Color("142a1c")); var r: Rect2 = vis.intersection(VMAP)
	draw_texture_rect_region(Art.tex("vale_ground.png"), r, Rect2(r.position - VMAP.position, r.size))
	var t: float = float(Time.get_ticks_msec()) / 1000.0; var top: Vector2 = VMAP.position + Vector2(330, 134)
	if not vis.grow(200).has_point(VL_POOL): return
	Art.piece(self, "a13_pad0", VL_POOL + Vector2(-84, 34), 0.8); Art.piece(self, "a13_pad1", VL_POOL + Vector2(70, 46), 0.75); Art.piece(self, "a13_pad0", VL_POOL + Vector2(104, 8), 0.6)
	for i in 16: draw_rect(Rect2((top + Vector2(-26.0 + 52.0 * hash_f(i, 3), fposmod(t * (120.0 + 60.0 * hash_f(i, 9)) + hash_f(i, 5) * 150.0, 150.0))).round(), Vector2(2, 14)), Color(1, 1, 1, 0.42))
	for i in 9: var k: float = fposmod(t * 0.9 + hash_f(i, 21), 1.0); draw_circle(top + Vector2(-34.0 + 68.0 * hash_f(i, 23), 156.0 + 8.0 * k), 3.0 + 6.0 * k, Color(1, 1, 1, 0.34 * (1.0 - k)))
	for i in 10:
		var s: float = 0.5 + 0.5 * sin(t * 0.8 + float(i) * 2.3)
		if s > 0.5: draw_rect(Rect2((VL_POOL + Vector2(-110.0 + 220.0 * hash_f(i, 31), -10.0 + 60.0 * hash_f(i, 33))).round(), Vector2(8.0 + 10.0 * s, 2)), Color(0.86, 0.98, 1.0, 0.34 * s))

# petals, always
func draw_petals(o: Vector2) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	for i in 26:
		var q: Vector2 = o + Vector2(fposmod(hash_f(i, 3) * 1300.0 + t * (16.0 + 14.0 * hash_f(i, 5)) + 20.0 * sin(t + float(i)), 1300.0), fposmod(hash_f(i, 7) * 740.0 + t * (18.0 + 16.0 * hash_f(i, 9)), 740.0))
		if vl_d(q - VMAP.position) < 0.0: draw_rect(Rect2(q.round(), Vector2(4, 2) if sin(t * 3.0 + float(i)) > 0.0 else Vector2(2, 4)), Color(1.0, 0.84, 0.90, 0.85))

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if land(1): lab.call(Vector2(4960, 1360), "Long Acre", Color("d8c880"))
	if G.flag_get("vale_seen"): lab.call(map_pt(VMAP.get_center()), "The Winterless", Color("f0b8cc"))
