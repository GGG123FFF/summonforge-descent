extends "res://world_town.gd"
# ---------------------------------------------------------------- the Hollow Fen (v3.4)
# Black water and eight islands of peat, joined up by boardwalks. 2304 x 1600. It was one screen until now.
# tools/bake_fen.py bakes the ground (three seasons) and the fn_* pieces; FE_ISLES and FE_WALKS must match it.
#
#     The lamp road   six dead lamp posts, and one by the way in that's never gone out. Take a light from any lit one and carry
#                     it to the next: walking fast blows it out, going slowly (hold block) doesn't, and wisps keep it alive.
#                     A lit lamp stays lit, and holds the mist back round it
#     The lamp house  when all six are lit, carry one last light up to it. After that the mist's thin all over, and once a
#                     day you can take a light from it down the Descent: you see further there till you next sleep
#     The punt        Odo's grandad's. Story "lamps" mends it; it goes between the way in and the lamp house
#     The arch        the way down to Sunken Hollow, on the north island. Nothing here is needed to get to it
const FE := Vector2(2304, 1600)
const FE_ISLES := [[Vector2(2050, 820), Vector2(230, 140)], [Vector2(1500, 900), Vector2(250, 150)], [Vector2(1560, 420), Vector2(220, 130)], [Vector2(960, 1180), Vector2(270, 160)], [Vector2(1950, 1290), Vector2(230, 130)], [Vector2(900, 640), Vector2(250, 150)], [Vector2(400, 480), Vector2(230, 170)], [Vector2(420, 1200), Vector2(200, 130)]]
const FE_WALKS := [[Vector2(1880, 830), Vector2(1690, 870)], [Vector2(1520, 790), Vector2(1552, 510)], [Vector2(1350, 990), Vector2(1140, 1090)], [Vector2(2030, 920), Vector2(1980, 1200)], [Vector2(1290, 830), Vector2(1090, 710)],
	[Vector2(940, 1060), Vector2(905, 760)], [Vector2(730, 1190), Vector2(590, 1200)], [Vector2(700, 590), Vector2(600, 540)], [Vector2(412, 1100), Vector2(402, 620)], [Vector2(1760, 1300), Vector2(1190, 1210)]]
const FE_IN := Vector2(2262, 830)
const FE_LAMPS := [Vector2(2130, 780), Vector2(1470, 850), Vector2(1650, 460), Vector2(1880, 1250), Vector2(1010, 1130), Vector2(850, 600), Vector2(470, 1160)]      # 0 is the one that's never gone out
const FE_HOUSE := Vector2(370, 440)
const FE_BOAT := Vector2(2030, 1290)
const FE_STONE := Vector2(860, 1150)
const FE_CHEST := Vector2(320, 1210)
const FE_PUNT_A := Vector2(1960, 716)
const FE_PUNT_B := Vector2(592, 440)
const FE_PUNT_WAY := [Vector2(1930, 640), Vector2(1850, 330), Vector2(1560, 215), Vector2(1040, 250), Vector2(690, 370), Vector2(656, 420)]
const FE_TREES := [[Vector2(1960, 910), "a11_birch", 0.9], [Vector2(1340, 860), "wa_dead", 1.1], [Vector2(1690, 960), "a11_birch", 1.0], [Vector2(1420, 380), "a11_birch", 0.9], [Vector2(1140, 1230), "wa_dead", 1.2], [Vector2(780, 1240), "a11_birch", 1.0], [Vector2(2100, 1350), "a11_birch", 0.95], [Vector2(1050, 620), "a11_birch", 0.9], [Vector2(740, 700), "wa_dead", 1.0], [Vector2(250, 520), "a11_birch", 1.0], [Vector2(520, 1260), "wa_dead", 1.1]]
const FE_WISPS := [Vector2(1790, 850), Vector2(1536, 640), Vector2(2004, 1060), Vector2(1470, 1255), Vector2(1240, 1045), Vector2(922, 910), Vector2(1190, 770), Vector2(660, 1196), Vector2(406, 960), Vector2(408, 760), Vector2(650, 566)]
var fe_fl := 0.0            # the light you're carrying: 1 is a good one, 0 is none
var fe_trees: Array = []
var fe_reeds: Array = []

func fe_land(p: Vector2) -> float:
	var best := 1e9
	for a in FE_ISLES: best = minf(best, (((p - Vector2(a[0])) / Vector2(a[1])).length() - 1.0) * minf(a[1].x, a[1].y))
	return minf(best, Vector2(maxf(0.0, 2190.0 - p.x), absf(p.y - 830.0)).length() - 62.0)
func fe_walk(p: Vector2) -> float:
	var best := 1e9
	for w in FE_WALKS: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])))
	return best
func fen_water(p: Vector2) -> bool: return Rect2(Vector2.ZERO, FE).has_point(p) and fe_land(p) > 8.0 and fe_walk(p) > 34.0

func fen_blocked(p: Vector2) -> bool:
	if p.x > FE.x - 20.0: return true
	if fe_walk(p) < 22.0: return false
	if fe_land(p) > -10.0: return true
	for q in FE_LAMPS: if ((p - (Vector2(q) + Vector2(-8, -4))) / Vector2(16, 9)).length() < 1.0: return true
	for q in FE_TREES: if ((p - (Vector2(q[0]) + Vector2(-16 if q[1] == "a11_birch" else 0, -5))) / Vector2(18, 10)).length() < 1.0: return true
	if ((p - (FE_HOUSE + Vector2(0, -14))) / Vector2(66, 24)).length() < 1.0 or ((p - (FE_BOAT + Vector2(0, -12))) / Vector2(68, 20)).length() < 1.0: return true
	if ((p - (FE_STONE + Vector2(-6, -8))) / Vector2(28, 14)).length() < 1.0 or p.distance_to(FE_CHEST + Vector2(0, -8)) < 22.0: return true
	return absf(p.y - FEN_ARCH.y + 6.0) < 14.0 and absf(absf(p.x - FEN_ARCH.x) - 44.0) < 18.0

func fen_floor(p: Vector2) -> String: return "wood" if fe_walk(p) < 28.0 and fe_land(p) > -24.0 else "snow" if G.season() == 3 else "grass"

func lamp_on(i: int) -> bool: return i == 0 or G.flag_get("fen_l%d" % i)
func fen_clear() -> bool: return G.flag_get("fen_house")
# how much a spot is out of the mist, 0 to 1
func fen_seen_k(p: Vector2) -> float:
	var k: float = clampf(1.4 - p.distance_to(P.pos) / 170.0, 0.0, 0.75)
	for i in FE_LAMPS.size(): if lamp_on(i): k = maxf(k, clampf((560.0 - p.distance_to(FE_LAMPS[i])) / 260.0, 0.0, 1.0))
	return k
func wisp_at(i: int) -> Vector2:
	var t: float = float(Time.get_ticks_msec()) / 1000.0 * 0.5 + float(i) * 1.7
	return Vector2(FE_WISPS[i]) + Vector2(cos(t) * 26.0, sin(t * 1.4) * 14.0)

# ---------------------------------------------------------------- coming and going
func vx_owns(r: String) -> bool: return r == "fen" or super(r)
func vx_blocked(p: Vector2) -> bool: return fen_blocked(p) if room == "fen" else super(p)
func vx_cam(focus: Vector2) -> Vector2: return Vector2(clampf(focus.x, 640.0, FE.x - 640.0), clampf(focus.y, 360.0, FE.y - 360.0)) if room == "fen" else super(focus)
func vx_scene_enter(r: String) -> void:
	super(r)
	fe_fl = 0.0
	if r != "fen": return
	P.pos = FE_IN + Vector2(-46, 0); P.face = Vector2.LEFT
	if G.flag_get("fen_seen"): return
	G.set_flag("fen_seen")
	if not test_mode: call_deferred("say_lines", [{"who": "", "text": "You can hear that it's big. You can't see that it's big. You can see a lamp post, and some mist."}, {"who": "", "text": "The lamp's lit. There's nobody here to have lit it."}])

# ---------------------------------------------------------------- what's there
func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "fen": return super(pp)
	var l: Array = []
	wild_targets(l); l = l.filter(func(t): return String(t.id) != "r:out")
	l.append({"id": "r:out", "pos": FE_IN, "r": 60.0, "label": "Back to the Cinder Stair"})
	for i in FE_LAMPS.size():
		if pp.distance_to(FE_LAMPS[i]) > 120.0: continue
		var lb: String = "A dead lamp"
		if lamp_on(i): lb = "Take a light from the lamp" if fe_fl <= 0.0 and not fen_clear() else "A lamp, burning"
		elif fe_fl > 0.0: lb = "Light the lamp"
		l.append({"id": "fe:l%d" % i, "pos": Vector2(FE_LAMPS[i]) + Vector2(-6, 8), "r": 58.0, "label": lb})
	l.append({"id": "fe:house", "pos": FE_HOUSE + Vector2(0, 12), "r": 66.0, "label": "Light the great lamp" if fe_fl > 0.0 and not fen_clear() else ("Take a light down with you" if fen_clear() and int(G.s.get("fen_light", -1)) != int(G.s.day) else "The lamp house")})
	l.append({"id": "fe:boat", "pos": FE_BOAT + Vector2(0, 16), "r": 64.0, "label": "A boat, upside down"})
	l.append({"id": "fe:stone", "pos": FE_STONE + Vector2(0, 14), "r": 56.0, "label": "The leaning stone"})
	l.append({"id": "fe:chest", "pos": FE_CHEST + Vector2(0, 10), "r": 54.0, "label": "The lamplighter's box"})
	for k in 2: l.append({"id": "fe:punt", "pos": FE_PUNT_B if k else FE_PUNT_A, "r": 52.0, "label": ("Punt across to the way in" if k else "Punt across to the lamp house") if G.flag_get("fen_punt") else "A punt, full of fen"})
	if not G.flag_get("fen_punt"): l.remove_at(l.size() - 1)      # there's only the one, and it isn't going anywhere
	var w: Vector2 = reach_water(pp)
	if w != Vector2.ZERO: l.append({"id": "fe:fish", "pos": w, "r": 50.0, "label": "Fish the fen"})
	return pick_target(l, pp)

func reach_water(p: Vector2) -> Vector2:
	if room != "fen": return super(p)
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if fen_water(q): return q
	return Vector2.ZERO

func vx_interact(id: String) -> bool:
	if not id.begins_with("fe:"): return super(id)
	if id.begins_with("fe:l"): fen_lamp(int(id.substr(4))); return true
	match id:
		"fe:house": lamp_house()
		"fe:fish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "fen"
		"fe:boat": say_lines([{"who": "", "text": "She's keel up in the peat and she's been there long enough to grow a lawn."}, {"who": "", "text": "There's a hole in her the size of a dinner plate. The edges go outwards. Something wanted to get out, or somebody did."}])
		"fe:stone": say_lines([{"who": "The leaning stone", "text": "KEEP TO THE LAMPS."}, {"who": "", "text": "People have pushed coins into the moss, one each. You leave them where they are. It feels like a queue."}])
		"fe:chest":
			if G.flag_get("fen_chest"): toast("Wicks, a stub of pencil, and a dead moth. You shut it again.", 2.0); return true
			G.set_flag("fen_chest"); G.inv_add("crops", "fenglass", 3); G.inv_add("crops", "ancient_coin", 1); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "A tin box, tarred shut. Wicks, three dried bunches of glasswort, a coin, and a notebook that's mostly weather. (+3 fen glasswort, +1 ancient coin.)"}, {"who": "The notebook", "text": "\"Walk, don't run. It blows out if you run. The little lights will help if you let them come up to you. I've stopped telling people that.\""}])
		"fe:punt":
			if not G.flag_get("fen_punt"): say_lines([{"who": "", "text": "A punt, sunk to the gunwales at the end of its rope. There's a newt in it who looks like he pays rent."}]); return true
			var there: bool = P.pos.distance_to(FE_PUNT_A) < P.pos.distance_to(FE_PUNT_B); var way: Array = FE_PUNT_WAY.duplicate()
			if not there: way.reverse()
			way.append(FE_PUNT_B if there else FE_PUNT_A); fe_fl = 0.0; mounted = -1; Sfx.play("splash", -6.0); glide_go(way, 340.0, "punt")
	return true

func fen_lamp(i: int) -> void:
	if lamp_on(i):
		if fen_clear(): toast("It doesn't need you any more. It's nice to look at, though.", 2.0); return
		if fe_fl > 0.0: fe_fl = 1.0; Sfx.play("fire", -8.0); toast("You trim it from the lamp. Good as new.", 1.6); return
		fe_fl = 1.0; Sfx.play("fire", -4.0)
		if not G.flag_get("fen_told"): G.set_flag("fen_told"); say_lines([{"who": "", "text": "You light a wick from the lamp and cup your hand round it. It leans back when you walk. It'd go out if you ran."}, {"who": "", "text": Inp.say("(Carry it to a dead lamp. Hold {block} to go slowly and it'll last. Out on the boards there are wisps, and it likes them.)")}])
		else: toast("Mind how you go.", 1.4)
		return
	if fe_fl <= 0.0: say_lines([{"who": "", "text": "The glass is whole. It's just out. It's got the look of something that's been waiting and has stopped mentioning it."}]); return
	G.set_flag("fen_l%d" % i); Sfx.play("fire"); fx_burst(Vector2(FE_LAMPS[i]) + Vector2(14, -48), Color("ffd070"), 16, 90.0, 60.0); fe_fl = 1.0
	var n: int = G.fen_lamps(); var told: Array = St.refresh()
	toast("It catches, and the mist gets up and moves back." if n < 6 else "That's all six. Over in the north-west there's a tower, and you can see it now.", 3.2)
	for t in told: toast(t, 4.0)
	G.save()

func lamp_house() -> void:
	if fen_clear():
		if int(G.s.get("fen_light", -1)) == int(G.s.day): toast("You've one with you already. It's warm in your pocket.", 2.0); return
		G.s["fen_light"] = int(G.s.day); Sfx.play("fire"); G.save(); toast("You take a light from the great lamp. You'll see further in the Descent and the mines till you sleep.", 3.4); return
	if G.fen_lamps() < 6: say_lines([{"who": "", "text": "A tower with a glass room on top, and nothing in the glass room but dark. The door's open. The stair's dry."}, {"who": "", "text": "On the wall, in chalk: NOT TILL THE SIX ARE LIT. (%d of 6.)" % G.fen_lamps()}]); return
	if fe_fl <= 0.0: say_lines([{"who": "", "text": "There's a lamp up there as tall as you are, trimmed and full. It only wants a light. You'll have to carry it one from the road."}]); return
	fe_fl = 0.0; G.set_flag("fen_house"); Sfx.play("success"); shake(1.5); fx_burst(FE_HOUSE + Vector2(0, -230), Color("ffe090"), 30, 150.0, 60.0); G.save()
	say_lines([{"who": "", "text": "It takes a long time to catch, and then it takes no time at all."}, {"who": "", "text": "The mist goes down like something being told it can go home. There's all of it: the islands, the boards, the water with the light lying on it. It's enormous. It's been here the whole time."},
		{"who": "", "text": "The wisps come up out of the reeds, one after another, and go round the top of the tower. You'd swear they were pleased."}], func():
			for t in St.refresh(): toast(t, 4.5)
			G.save())

func vx_tick(dt: float) -> void:
	super(dt)
	if room == "fen" and fe_fl > 0.0 and mode == "play": fen_burn(dt)

func fen_burn(dt: float) -> void:
	var use: float = 0.05 if fa_v < 12.0 else 0.075 if fa_v < 125.0 else 0.34
	if mounted >= 0: use = 0.5
	if int(G.s.wx) in [1, 2]: use *= 1.4
	for i in FE_WISPS.size(): if P.pos.distance_to(wisp_at(i)) < 110.0: use = -0.6; break
	fe_fl = minf(1.0, fe_fl - use * dt)
	if fe_fl <= 0.0: fe_fl = 0.0; Sfx.play("cancel", -6.0); toast("It's gone out. Not so fast next time.", 2.2)

# ---------------------------------------------------------------- drawing
func fe_make() -> void:
	for gy in 38:
		for gx in 50:
			var h: float = hash_f(gx + 71, gy + 313); var p := Vector2(float(gx) * 48.0 + h * 30.0, float(gy) * 44.0 + hash_f(gy, gx + 5) * 24.0); var ld: float = fe_land(p); var wk: float = fe_walk(p)
			var way: float = 1e9
			for i in FE_PUNT_WAY.size() - 1: way = minf(way, p.distance_to(Geometry2D.get_closest_point_to_segment(p, FE_PUNT_WAY[i], FE_PUNT_WAY[i + 1])))
			var rim: float = minf(minf(p.x, p.y), minf(FE.x - p.x, FE.y + 60.0 - p.y))
			if ld > 60.0 and wk > 90.0 and fe_walk(p + Vector2(0, -90)) > 60.0 and fe_land(p + Vector2(0, -110)) > 10.0 and way > 80.0 and h < (0.95 if rim < 110.0 else 0.34 if rim < 230.0 else 0.07):
				var sh: float = 0.46 + 0.22 * hash_f(gx, gy + 9); fe_trees.append([p, ["cl_pineT", "cl_pineU", "cl_pineS", "cl_pineM"][int(h * 977.0) % 4], 0.8 + h * 0.5, Color(sh, sh + 0.08, sh + 0.06)])
			elif ld > -14.0 and ld < 22.0 and wk > 60.0 and h > 0.60 and way > 60.0 and p.distance_to(Vector2(1930, 690)) > 130.0 and p.distance_to(Vector2(650, 450)) > 120.0: fe_reeds.append([p, "a13_reedL" if h > 0.86 else "a13_reedS", 0.62 + h * 0.3])

func vx_draw_zone(f: Font) -> void:
	if room != "fen": super(f); return
	var tms := float(Time.get_ticks_msec()); var t: float = tms / 1000.0; var se: int = G.season(); var o: Vector2 = cam.position - Vector2(640, 360); var vr := Rect2(o, Vector2(1280, 720)).grow(120.0)
	draw_texture_rect(Art.tex("fen_ground%s.png" % ["", "", "_a", "_w"][se]), Rect2(Vector2.ZERO, FE), false)
	if fe_trees.is_empty(): fe_make()
	if se != 3:
		for i in 60:
			var q := Vector2(hash_f(i, 3) * FE.x, hash_f(i, 5) * FE.y); var k: float = fposmod(t * 0.35 + hash_f(i, 7), 1.0)
			if vr.has_point(q) and fen_water(q): draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(1.0, 0.45), 0.0, q)); draw_arc(Vector2.ZERO, 3.0 + k * 16.0, 0, TAU, 16, Color(0.72, 0.88, 0.84, 0.20 * (1.0 - k)), 2.0); draw_set_transform_matrix(Art.base_xf)
	# each lit lamp lays its light on the water
	for i in FE_LAMPS.size(): if lamp_on(i) and vr.has_point(FE_LAMPS[i]): halo(Vector2(FE_LAMPS[i]) + Vector2(14, -6), 150.0, Color(1.0, 0.78, 0.40), 0.20 + 0.02 * sin(t * 7.0 + float(i)))
	draw_wild_room()
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.grow(200).has_point(at): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for q in fe_trees: if Rect2(o - Vector2(100, 10), Vector2(1480, 960)).has_point(q[0]): ds.append({"y": Vector2(q[0]).y, "k": "p", "nm": q[1], "p": q[0], "sc": q[2], "mod": q[3]})
	for q in fe_reeds: if vr.has_point(q[0]): add.call(q[1], Vector2(q[0]) + Vector2(sin(t * 0.8 + float(q[0].x)) * 1.5, 0), q[2], [Color(0.80, 0.90, 0.72), Color(0.80, 0.90, 0.72), Color(1.0, 0.82, 0.56), Color(0.86, 0.84, 0.80)][se])
	for q in FE_TREES: add.call(q[1], q[0], q[2])
	for i in FE_LAMPS.size(): add.call("fn_lamp1" if lamp_on(i) else "fn_lamp0", Vector2(FE_LAMPS[i]) + Vector2(8, 0), 1.0)
	add.call("fn_house1" if fen_clear() else "fn_house0", FE_HOUSE, 1.0); add.call("fn_boat", FE_BOAT, 1.0); add.call("fn_stone", FE_STONE, 1.0); add.call("cr_chest", FE_CHEST, 1.1)
	add.call("a11_arch", FEN_ARCH, 1.15); add.call("sh_pil1", FEN_ARCH + Vector2(-104, 14), 1.0); add.call("sh_pil2", FEN_ARCH + Vector2(110, 40), 1.0)
	add.call("a11_sign", FE_IN + Vector2(-60, -44), 1.1)
	if mode == "glide" and glide_k == "punt": ds.append({"y": P.pos.y + 7.0, "k": "p", "nm": "fn_punt1", "p": P.pos + Vector2(0, 20), "sc": 1.0, "mod": Color.WHITE})
	else: add.call("fn_punt1" if G.flag_get("fen_punt") else "fn_punt0", FE_PUNT_WAY[0] + Vector2(0, 26) if not G.flag_get("fen_punt") or P.pos.distance_to(FE_PUNT_A) < P.pos.distance_to(FE_PUNT_B) else Vector2(676, 440), 1.0)
	draw_zone_sorted(ds, f, tms)
	fen_mist(o, t)
	var sky: Color = sky_tint(); var dk: float = night_k()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	for i in FE_LAMPS.size(): if lamp_on(i) and vr.has_point(FE_LAMPS[i]): halo(Vector2(FE_LAMPS[i]) + Vector2(24, -44), 74.0, Color(1.0, 0.82, 0.46), 0.26 + 0.20 * dk + 0.03 * sin(t * 9.0 + float(i) * 2.0))
	if fen_clear() and vr.grow(260).has_point(FE_HOUSE): halo(FE_HOUSE + Vector2(0, -232), 190.0, Color(1.0, 0.84, 0.48), 0.24 + 0.22 * dk)
	for i in FE_WISPS.size():
		var w: Vector2 = wisp_at(i) + Vector2(0, -26)
		if fen_clear() and i % 2 == 0: var a: float = t * 0.7 + float(i); w = FE_HOUSE + Vector2(cos(a) * 74.0, -236.0 + sin(a) * 22.0)
		if not vr.has_point(w): continue
		var fl: float = 0.75 + 0.25 * sin(t * 3.1 + float(i) * 2.0); halo(w, 34.0, Color(0.56, 1.0, 0.84), 0.34 * fl); draw_circle(w, 4.0, Color(0.72, 1.0, 0.90, 0.9 * fl)); draw_circle(w + Vector2(0, -1), 2.0, Color(1, 1, 1, 0.95))
	if fe_fl > 0.0: draw_flame(t)

# the mist: banks of it, thick where no lamp reaches
func fen_mist(o: Vector2, t: float) -> void:
	if photo and "--zone=fen" in OS.get_cmdline_user_args(): return      # (dev: a sweep of the ground under it)
	var tx: Texture2D = Art.tex("fen_mist.png")
	if tx == null: return
	var top: float = (0.16 if int(G.s.wx) == 0 else 0.34) if fen_clear() else 0.74
	for lay in 2:                                    # two sheets of it, different sizes, sliding over each other: one alone sits in stripes
		var cw: float = [230.0, 340.0][lay]; var ch: float = [104.0, 168.0][lay]
		for gy in range(int(floor((o.y - 260.0) / ch)), int(ceil((o.y + 760.0) / ch))):
			for gx in range(int(floor((o.x - 660.0) / cw)), int(ceil((o.x + 1320.0) / cw))):
				var h: float = hash_f(gx + 40 + lay * 57, gy + 90); var h2: float = hash_f(gy + 11, gx + 5 + lay * 31); var sc: float = ([0.95, 1.5][lay] as float) * (0.8 + 0.5 * h2); var sz := Vector2(320.0 * sc, 128.0 * sc * (1.0 + 0.5 * h))
				var c := Vector2(float(gx) * cw + h * cw * 0.7 + sin(t * (0.22 - 0.09 * float(lay)) + h * TAU) * 46.0, float(gy) * ch + (h2 - 0.5) * ch * 0.9 + cos(t * 0.17 + h * 5.0) * 8.0)
				var a: float = top * ([0.86, 0.74][lay] as float) * (0.5 + 0.5 * h) * (1.0 - fen_seen_k(c + sz * 0.5))
				if a > 0.02: draw_texture_rect(tx, Rect2(c + (Vector2(sz.x, 0) if h2 > 0.5 else Vector2.ZERO), Vector2(-sz.x if h2 > 0.5 else sz.x, sz.y)), false, Color(1, 1, 1, a))

func draw_flame(t: float) -> void:
	var c: Vector2 = P.pos + Vector2(15.0 if P.face.x >= 0.0 else -15.0, -20.0); var k: float = 0.45 + 0.55 * fe_fl
	halo(c, 90.0 * k, Color(1.0, 0.76, 0.36), 0.34 * k)
	var lean: float = clampf(fa_v / 200.0, 0.0, 1.0) * -signf(P.face.x) * 6.0; var ht: float = (13.0 + 2.0 * sin(t * 17.0)) * k
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4.0 * k, 0), c + Vector2(lean, -ht), c + Vector2(4.0 * k, 0), c + Vector2(0, 3)]), Color("ff9a30")); draw_colored_polygon(PackedVector2Array([c + Vector2(-2.0 * k, 0), c + Vector2(lean * 0.6, -ht * 0.6), c + Vector2(2.0 * k, 0), c + Vector2(0, 2)]), Color("ffeaa0"))
	var b := Rect2((P.pos + Vector2(-24, -64)).round(), Vector2(48, 7)); draw_rect(b.grow(2), Color(0.05, 0.04, 0.05, 0.85)); draw_rect(Rect2(b.position, Vector2(b.size.x * fe_fl, b.size.y)), Color("ffb040") if fe_fl > 0.3 else Color("f0603a"))

func room_pieces(r: String) -> Array: return [] if r == "fen" else super(r)
