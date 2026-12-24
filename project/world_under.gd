extends "res://world_acre.gd"
# ---------------------------------------------------------------- the Underwood (v3.5): the mushroom caves
# Down the hole in Thorn Piece. 2560 x 1920, eight chambers. tools/bake_under.py bakes the ground and every uw_* piece; UW_ROOMS and
# UW_WAYS must match it.
#     The beds        twenty-two clumps to cut with the pick, four kinds. A clump's back in three days (G.lode_ready). They sell for a
#                     bit, and the Old Mother will have them for fertiliser, which is what they're for
#     The puffballs   go past one at a walk and it goes off, and costs you some energy. Creep (hold block) and it doesn't
#     The hop         three springy caps, over the dark to a chamber you can't walk to
#     The Old Mother  asleep, mostly. One swap of each kind a day
#     The stair       up into the Winterless (world_acre.gd), which is what's really down here
const UW := Vector2(2560, 1920)
const UW_ROOMS := [[Vector2(2180, 400), Vector2(250, 160)], [Vector2(1500, 660), Vector2(420, 250)], [Vector2(2130, 1010), Vector2(270, 180)], [Vector2(690, 440), Vector2(330, 200)], [Vector2(1500, 1400), Vector2(390, 230)], [Vector2(770, 1080), Vector2(300, 210)], [Vector2(340, 1620), Vector2(230, 150)], [Vector2(2250, 1600), Vector2(200, 140)]]
const UW_WAYS := [[Vector2(2000, 480), Vector2(1800, 580), 54.0], [Vector2(1160, 560), Vector2(960, 480), 54.0], [Vector2(1800, 800), Vector2(1960, 920), 50.0], [Vector2(2060, 1140), Vector2(1800, 1300), 50.0], [Vector2(1180, 1320), Vector2(1000, 1200), 54.0], [Vector2(700, 600), Vector2(740, 920), 50.0], [Vector2(620, 1240), Vector2(440, 1520), 50.0]]
const UW_NAMES := ["the root cellar", "the lantern hall", "the puffball gallery", "the ink pool", "the deep beds", "the Old Mother", "the stair", "the far bed"]
const UW_IN := Vector2(2180, 300)
const UW_STAIR := Vector2(330, 1524)
const UW_MOTHER := Vector2(900, 1024)
const UW_CHEST := Vector2(2330, 1580)
const UW_POOL := Vector2(640, 420)
const UW_HOPS := [Vector2(1838, 1450), Vector2(1952, 1500), Vector2(2100, 1578)]
# [where, kind]
const UW_BEDS := [[Vector2(2020, 420), "palecap"], [Vector2(2340, 440), "palecap"], [Vector2(1230, 700), "palecap"], [Vector2(1420, 830), "palecap"], [Vector2(1640, 520), "velvetfoot"], [Vector2(1790, 700), "palecap"], [Vector2(1360, 520), "velvetfoot"],
	[Vector2(2300, 960), "velvetfoot"], [Vector2(2240, 1110), "velvetfoot"], [Vector2(1950, 1030), "palecap"], [Vector2(480, 500), "inkhorn"], [Vector2(560, 560), "inkhorn"], [Vector2(860, 520), "inkhorn"], [Vector2(880, 370), "inkhorn"],
	[Vector2(1190, 1440), "velvetfoot"], [Vector2(1400, 1540), "palecap"], [Vector2(1600, 1560), "velvetfoot"], [Vector2(1700, 1420), "inkhorn"], [Vector2(1420, 1270), "palecap"], [Vector2(590, 1160), "velvetfoot"], [Vector2(2200, 1660), "moonhood"], [Vector2(2310, 1680), "moonhood"]]
const UW_BIG := [[Vector2(1470, 580), 0], [Vector2(1290, 610), 2], [Vector2(1690, 790), 1], [Vector2(2080, 330), 3], [Vector2(440, 400), 1], [Vector2(930, 430), 3], [Vector2(1560, 1290), 2], [Vector2(1300, 1520), 0], [Vector2(1760, 1510), 3], [Vector2(2240, 920), 0], [Vector2(250, 1620), 3], [Vector2(430, 1690), 1], [Vector2(2170, 1540), 3], [Vector2(610, 1030), 2]]
const UW_PUFFS := [Vector2(2040, 960), Vector2(2100, 1010), Vector2(2020, 1040), Vector2(2160, 960), Vector2(2110, 1090), Vector2(2190, 1040), Vector2(1980, 1090), Vector2(2050, 900), Vector2(1880, 858)]
# what each chamber's got of its own (piece, foot, size): the cellar's all roots, the deep beds are on fallen logs
const UW_THINGS := [["uw_tiny", Vector2(2060, 500), 1.0], ["uw_tiny", Vector2(2370, 340), 0.8], ["uw_log", Vector2(2270, 510), 0.9], ["uw_tiny", Vector2(1190, 600), 0.9], ["uw_tiny", Vector2(1580, 860), 1.0], ["uw_log", Vector2(1540, 450), 0.8], ["uw_tiny", Vector2(480, 330), 0.8], ["uw_tiny", Vector2(760, 590), 0.9], ["uw_tiny", Vector2(2330, 1080), 0.9],
	["uw_log", Vector2(1330, 1330), 1.0], ["uw_log", Vector2(1500, 1600), 1.05], ["uw_log", Vector2(1690, 1270), 0.9], ["uw_log", Vector2(1640, 1480), 0.8], ["uw_tiny", Vector2(1310, 1562), 1.0], ["uw_tiny", Vector2(1810, 1340), 0.8], ["uw_tiny", Vector2(560, 1080), 1.0], ["uw_tiny", Vector2(900, 1210), 1.1], ["uw_tiny", Vector2(1020, 1120), 0.8],
	["uw_tiny", Vector2(180, 1650), 0.9], ["uw_tiny", Vector2(470, 1580), 0.8], ["uw_tiny", Vector2(2380, 1660), 1.0], ["uw_log", Vector2(2150, 1690), 0.8]]
const UW_ROOTS := [[Vector2(2070, 292), 0], [Vector2(2292, 286), 0], [Vector2(2370, 330), 1], [Vector2(2000, 336), 1], [Vector2(1390, 446), 1], [Vector2(1620, 452), 0], [Vector2(2210, 846), 1], [Vector2(560, 276), 0], [Vector2(810, 268), 1], [Vector2(1440, 1192), 0], [Vector2(1660, 1212), 1], [Vector2(690, 896), 1], [Vector2(230, 1510), 1], [Vector2(2290, 1482), 0]]
const UW_COL := {"palecap": Color("efe2cc"), "velvetfoot": Color("de7860"), "inkhorn": Color("88a4e0"), "moonhood": Color("8cf0d0")}
const UW_ART := {"palecap": "uw_pale", "velvetfoot": "uw_velvet", "inkhorn": "uw_ink", "moonhood": "uw_moon"}
const UW_BIGCOL := [Color(1.0, 0.56, 0.78), Color(0.50, 0.66, 1.0), Color(1.0, 0.78, 0.40), Color(0.44, 1.0, 0.82)]
var uw_popped := {}          # this visit

func uw_d(p: Vector2) -> float:
	var best := 1e9
	for a in UW_ROOMS: best = minf(best, (((p - Vector2(a[0])) / Vector2(a[1])).length() - 1.0) * minf(a[1].x, a[1].y))
	for w in UW_WAYS: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - float(w[2]))
	return best
func uw_room(p: Vector2) -> int:
	for i in UW_ROOMS.size(): if ((p - Vector2(UW_ROOMS[i][0])) / Vector2(UW_ROOMS[i][1])).length() < 1.0: return i
	return -1
func uw_bed(i: int) -> String: return "uw%d" % i

func under_blocked(p: Vector2) -> bool:
	if uw_d(p) > -15.0: return true
	if ((p - UW_POOL) / Vector2(162, 72)).length() < 1.0: return true
	for q in UW_BIG: if ((p - (Vector2(q[0]) + Vector2(0, -6))) / Vector2(26, 14)).length() < 1.0: return true
	for q in UW_BEDS: if ((p - (Vector2(q[0]) + Vector2(0, -8))) / Vector2(34, 16)).length() < 1.0: return true
	for q in UW_THINGS: if q[0] == "uw_log" and ((p - (Vector2(q[1]) + Vector2(0, -10))) / Vector2(62.0 * float(q[2]), 14)).length() < 1.0: return true
	if ((p - (UW_MOTHER + Vector2(0, -12))) / Vector2(112, 32)).length() < 1.0 or p.distance_to(UW_CHEST + Vector2(0, -8)) < 22.0: return true
	for q in [UW_IN, UW_STAIR]: if absf(p.y - q.y + 6.0) < 14.0 and absf(absf(p.x - q.x) - 62.0) < 20.0: return true
	return false

# ---------------------------------------------------------------- coming and going
func vx_owns(r: String) -> bool: return r == "under" or super(r)
func vx_blocked(p: Vector2) -> bool: return under_blocked(p) if room == "under" else super(p)
func vx_cam(focus: Vector2) -> Vector2: return Vector2(clampf(focus.x, 640.0, UW.x - 640.0), clampf(focus.y, 360.0, UW.y - 360.0)) if room == "under" else super(focus)
func door_out(r: String) -> Vector2: return (AC_HOLE + Vector2(0, 40) if land(4) else AC_GATE + Vector2(-50, 0)) if r == "under" else super(r)
func room_pieces(r: String) -> Array: return [] if r == "under" else super(r)
func vx_scene_enter(r: String) -> void:
	super(r)
	if r != "under": return
	uw_popped = {}; room_via = {}
	if reach_by == "vale": P.pos = UW_STAIR + Vector2(0, 46)
	else: P.pos = UW_IN + Vector2(0, 46)
	P.face = Vector2.DOWN; reach_by = ""
	if G.flag_get("under_seen"): return
	G.set_flag("under_seen")
	if not test_mode: call_deferred("say_lines", [{"who": "", "text": "The ladder gives out before the dark does. It isn't dark, though. It's teal."}, {"who": "", "text": "There are threads in the floor, thousands, and light goes along them as you put your foot down. Something further in is breathing, very slowly. It sounds like somebody who's had a good dinner."}])

func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "under": return super(pp)
	var l: Array = [{"id": "r:out", "pos": UW_IN + Vector2(0, 8), "r": 66.0, "label": "Climb up to the Long Acre"}, {"id": "uw:vale", "pos": UW_STAIR + Vector2(0, 8), "r": 66.0, "label": "Up the stair to the Winterless" if G.flag_get("vale_seen") else "A stair, going up, with daylight on it"},
		{"id": "uw:mother", "pos": UW_MOTHER + Vector2(0, 18), "r": 104.0, "label": "Talk to the Old Mother" if G.flag_get("mother_met") else "Something enormous, asleep"},
		{"id": "uw:pool", "pos": UW_POOL + Vector2(0, 78), "r": 60.0, "label": "Look in the pool"}]
	if not G.flag_get("under_box"): l.append({"id": "uw:box", "pos": UW_CHEST + Vector2(0, 10), "r": 54.0, "label": "A box, grown over"})
	l.append({"id": "uw:hop", "pos": UW_HOPS[0], "r": 56.0, "label": "Jump on the springy cap"}); l.append({"id": "uw:hop", "pos": UW_HOPS[2], "r": 56.0, "label": "Jump back across"})
	for i in UW_BEDS.size():
		if pp.distance_to(UW_BEDS[i][0]) > 90.0: continue
		l.append({"id": "uw:b%d" % i, "pos": UW_BEDS[i][0], "r": 62.0, "label": ("Cut the %s" % G.FORAGE[UW_BEDS[i][1]].n.to_lower()) if G.lode_ready(uw_bed(i)) else "Cut back  (a day or two yet)"})
	return pick_target(l, pp)

func vx_interact(id: String) -> bool:
	if not id.begins_with("uw:"): return super(id)
	if id.begins_with("uw:b") and id != "uw:box": cut_bed(int(id.substr(4))); return true
	match id:
		"uw:vale": Sfx.play("door"); travel(vale_arrive, "up")
		"uw:mother": mother()
		"uw:pool": say_lines([{"who": "", "text": "It's ink. It isn't LIKE ink. You put a finger in and write your name on your sleeve, and it takes."}, {"who": "", "text": "Whatever's falling off the inkhorns has been falling for a very long time."}])
		"uw:hop": cap_hop()
		"uw:box":
			G.set_flag("under_box"); G.inv_add("seeds", "fert_deluxe", 4); G.inv_add("crops", "ancient_coin", 1); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "You peel the threads off it, and they let you. Four bags of the best fertiliser, dry as the day they were sewn up, and a coin. (+4 deluxe fertilizer, +1 ancient coin.)"}, {"who": "Pencilled in the lid", "text": "\"She doesn't mind if you take. She minds if you run.\""}])
	return true

func cut_bed(i: int) -> void:
	var it: String = UW_BEDS[i][1]
	if not G.lode_ready(uw_bed(i)): toast("Only stalks. They'll be back in a day or two.", 1.8); return
	if not G.spend(4.0): toast("Too tired to swing a pick.", 1.6); return
	P.face = (Vector2(UW_BEDS[i][0]) - P.pos).normalized()
	start_act("break", tool_wp("pick"), func():
		var n: int = 2 if it != "moonhood" and rng.randf() < 0.3 else 1
		G.lode_take(uw_bed(i), it, n); G.stat_add("mushrooms", n); got("+%d %s" % [n, G.FORAGE[it].n], UW_COL[it]); Sfx.play("rock_break", -5.0)
		fx_burst(Vector2(UW_BEDS[i][0]) + Vector2(0, -22), UW_COL[it], 14, 80.0, 70.0)
		if not G.flag_get("seen_" + it):
			G.set_flag("seen_" + it); toast({"palecap": "Palecaps. Firm as an apple, and they taste of the smell of rain.", "velvetfoot": "Velvetfoot. The stalk's got a nap on it, like a good coat.", "inkhorn": "Inkhorns. Now your hands are blue.", "moonhood": "Moonhood. It goes on shining in your bag. You can see it through the cloth."}[it], 3.2)
		G.save())

# ---- three caps, and you're across
func cap_hop() -> void:
	mounted = -1; var there: bool = P.pos.distance_to(UW_HOPS[0]) < P.pos.distance_to(UW_HOPS[2]); var pts: Array = []
	var way: Array = [UW_HOPS[0], UW_HOPS[1], UW_HOPS[2]] if there else [UW_HOPS[2], UW_HOPS[1], UW_HOPS[0]]
	pts.append(way[0]); pts.append(way[1]); pts.append(way[2]); pts.append(Vector2(way[2]) + (Vector2(48, 20) if there else Vector2(-48, -8)))
	Sfx.play("swish", -4.0); glide_go(pts, 210.0, "hop")

# how high you are off the ground, part-way between two caps
func hop_z() -> float:
	if mode != "glide" or glide_k != "hop": return 0.0
	var best := 1e9
	for q in UW_HOPS: best = minf(best, P.pos.distance_to(q))
	return sin(clampf(best / 62.0, 0.0, 1.0) * PI * 0.5) * 46.0 + 18.0

func vx_tick(dt: float) -> void:
	super(dt)
	if room == "under" and mode == "play": puffs_tick()

func puffs_tick() -> void:
	if fa_v < 125.0 and mounted < 0: return
	for i in UW_PUFFS.size():
		if uw_popped.has(i) or P.pos.distance_to(UW_PUFFS[i]) > 50.0: continue
		uw_popped[i] = true; Sfx.play("splash", -8.0); shake(0.8); fx_burst(Vector2(UW_PUFFS[i]) + Vector2(0, -14), Color("c8b48e"), 26, 110.0, 50.0)
		G.s.en = maxf(1.0, float(G.s.en) - 6.0); got("-6 energy", Color(1.0, 0.74, 0.56))
		if uw_popped.size() == 1: toast(Inp.say("A faceful of spores. Hold {block} and go past them slowly."), 2.8)

# ---------------------------------------------------------------- the Old Mother
const MO_SWAPS := [["palecap", 3, "fert_basic", 2], ["velvetfoot", 3, "fert_quality", 1], ["inkhorn", 3, "fert_retain", 1], ["moonhood", 1, "fert_deluxe", 1]]
func mo_done(i: int) -> bool: return int(G.s.get("mo_day", {}).get(str(i), -1)) == int(G.s.day)
func mother() -> void:
	if not G.flag_get("mother_met"):
		G.set_flag("mother_met"); Sfx.play("secret", -6.0); G.save()
		say_lines([{"who": "", "text": "It's a mushroom. It's a mushroom the way a cathedral's a shed. You've got about as far as working that out when it opens one eye."}, {"who": "The Old Mother", "text": "Oh, it's a small one. Hello, small one. You walk nicely."},
			{"who": "The Old Mother", "text": "Everything that falls down up there comes down to me, in the end. Leaves. Fences. I make it into dirt. It's good dirt. You've been growing turnips in it."}, {"who": "The Old Mother", "text": "Bring me what you cut. The little ones are only my hands, I've got plenty. I'll give you the dirt back, and better."}], func(): mother_menu())
		return
	mother_menu()

func mother_menu() -> void:
	var its: Array = []
	for i in MO_SWAPS.size():
		var w: Array = MO_SWAPS[i]
		its.append({"label": "%d %s for %d %s  (%s)" % [w[1], G.FORAGE[w[0]].n.to_lower(), w[3], String(G.FERTILIZERS[w[2]].n).to_lower(), "done today" if mo_done(i) else "have %d" % G.crops_of(w[0])], "id": "w%d" % i})
	its.append({"label": "Sit with her a minute", "id": "sit"}); its.append({"label": "Goodnight", "id": "no"})
	open_menu("The Old Mother", its, func(c):
		if String(c).begins_with("w"): mother_swap(int(String(c).substr(1))); return false
		if c == "sit": say_lines([{"who": "The Old Mother", "text": ["There's a place up the stair where it never got cold. I kept it. I like to have one of everything.", "You run about so. I was a spore once. I settled down.", "Somebody used to come and read to me. He read the backs of seed packets. It was lovely.", "The threads go under your whole valley. I know when your kettle's on.", "I had a tree fall on me, once. We're very happy."][int(G.s.day) % 5]}])
		return false)

func mother_swap(i: int) -> bool:
	var w: Array = MO_SWAPS[i]
	if mo_done(i): toast("\"One of each, small one. I have to make it, you know.\"", 2.2); return false
	if G.crops_of(w[0]) < int(w[1]): Sfx.play("cancel"); toast("She wants %d %s. You've got %d." % [w[1], G.FORAGE[w[0]].n.to_lower(), G.crops_of(w[0])], 2.4); return false
	G.take_any(w[0], int(w[1])); G.inv_add("seeds", w[2], int(w[3]))
	if not G.s.has("mo_day"): G.s["mo_day"] = {}
	G.s.mo_day[str(i)] = int(G.s.day); G.stat_add("mother"); Sfx.play("success", -6.0); G.save()
	toast("She breathes in, and breathes out, and there it is. (+%d %s)" % [w[3], String(G.FERTILIZERS[w[2]].n).to_lower()], 3.0); return true

# ---------------------------------------------------------------- drawing
func vx_draw_zone(f: Font) -> void:
	if room != "under": super(f); return
	var tms := float(Time.get_ticks_msec()); var t: float = tms / 1000.0; var o: Vector2 = cam.position - Vector2(640, 360); var vr := Rect2(o, Vector2(1280, 720)).grow(120.0)
	draw_texture_rect(Art.tex("under_ground.png"), Rect2(Vector2.ZERO, UW), false)
	# light running along the floor, out from wherever you've just trodden
	for i in 5:
		var k: float = fposmod(t * 0.55 + float(i) * 0.2, 1.0); var rr: float = 20.0 + 130.0 * k; var c0 := Color(0.36, 0.94, 0.78, 0.12 * (1.0 - k)); var last := Vector2.INF
		for a in 41:
			var q: Vector2 = P.pos + Vector2(cos(float(a) * TAU / 40.0) * rr, sin(float(a) * TAU / 40.0) * rr * 0.5); var on: bool = uw_d(q) < -4.0      # along the floor, and no further than the floor goes
			if on and last != Vector2.INF: draw_line(last, q, c0, 3.0)
			last = q if on else Vector2.INF
	for q in UW_ROOTS: if vr.grow(120).has_point(q[0]): Art.piece_tl(self, "uw_roots%d" % int(q[1]), Vector2(q[0]) + Vector2(-66 if int(q[1]) == 0 else -44, -52), Vector2(132, 120) if int(q[1]) == 0 else Vector2(88, 148))
	for q in UW_BIG: if vr.grow(120).has_point(q[0]): halo(Vector2(q[0]) + Vector2(0, -4), 130.0, UW_BIGCOL[q[1]], 0.15 + 0.03 * sin(t * 1.3 + float(q[0].x)))
	halo(UW_STAIR + Vector2(0, 6), 130.0, Color(1.0, 0.95, 0.72), 0.26); halo(UW_IN + Vector2(0, 6), 100.0, Color(0.92, 0.96, 0.86), 0.16)
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float = 1.0, mod: Color = Color.WHITE): if vr.grow(220).has_point(at): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	add.call("uw_arch", UW_IN); add.call("uw_arch", UW_STAIR); add.call("uw_mother", UW_MOTHER + Vector2(0, 6))
	for q in UW_BIG: add.call("uw_big%d" % int(q[1]), q[0], 0.92)
	for i in UW_BEDS.size(): add.call(UW_ART[UW_BEDS[i][1]] if G.lode_ready(uw_bed(i)) else "uw_stump", UW_BEDS[i][0], 0.86)
	for q in UW_THINGS: add.call(q[0], q[1], q[2])
	for i in UW_PUFFS.size(): add.call("uw_puff1" if uw_popped.has(i) else "uw_puff0", Vector2(UW_PUFFS[i]) + Vector2(0, 8), 0.66 + 0.02 * sin(t * 1.6 + float(i)))
	for i in 3:
		var on: bool = mode == "glide" and glide_k == "hop" and P.pos.distance_to(UW_HOPS[i]) < 16.0
		ds.append({"y": Vector2(UW_HOPS[i]).y - 30.0, "k": "p", "nm": "uw_hop1" if on else "uw_hop0", "p": Vector2(UW_HOPS[i]) + Vector2(0, 26), "sc": 0.9, "mod": Color.WHITE})
	if not G.flag_get("under_box"): add.call("cr_chest", UW_CHEST, 1.1, Color(0.78, 0.92, 0.86))
	if mode == "glide" and glide_k == "hop":
		var z: float = hop_z(); draw_circle(P.pos + Vector2(0, 4), 12.0, Color(0, 0, 0, 0.28)); P.pos.y -= z; draw_zone_sorted(ds, f, tms); P.pos.y += z
	else: draw_zone_sorted(ds, f, tms)
	# the glow of the caps, over everything, and spores going up through it
	for q in UW_BIG: if vr.grow(160).has_point(q[0]): halo(Vector2(q[0]) + Vector2(0, -128), 96.0, UW_BIGCOL[q[1]], 0.15 + 0.03 * sin(t * 1.1 + float(q[0].y)))
	for i in UW_BEDS.size(): if UW_BEDS[i][1] == "moonhood" and G.lode_ready(uw_bed(i)) and vr.has_point(UW_BEDS[i][0]): halo(Vector2(UW_BEDS[i][0]) + Vector2(0, -26), 60.0, UW_COL.moonhood, 0.32 + 0.05 * sin(t * 2.0 + float(i)))
	for i in 54:
		var q := Vector2(hash_f(i, 3) * UW.x + sin(t * 0.6 + float(i)) * 22.0, fposmod(hash_f(i, 5) * UW.y - t * (9.0 + 9.0 * hash_f(i, 7)), UW.y))
		if vr.has_point(q) and uw_d(q) < 30.0: draw_rect(Rect2(q.round(), Vector2(3, 3)), Color(UW_BIGCOL[i % 4], 0.35 + 0.30 * sin(t * 1.4 + float(i) * 1.7)))
	# she breathes
	if vr.grow(200).has_point(UW_MOTHER): halo(UW_MOTHER + Vector2(0, -190), 230.0, Color(1.0, 0.62, 0.84), 0.09 + 0.05 * sin(t * 0.8))
