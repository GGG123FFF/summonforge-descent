extends "res://world_edit.gd"
# ---------------------------------------------------------------- the Mountain Pass (v2.0)
# Four terraces up the side of the mountain, one screen wide and two and a half high. tools/bake_pass.py bakes the ground
# (a picture each for summer, autumn and winter); the shapes below have to stay in step with it.
#
#     The head    snow. The Old Mine, the spyglass, the footbridge, the goat track to Highland Ridge, the top of the hoist
#     The shelf   the Miner's Camp and the wayside shrine; over the water, the goat ledge
#     The yard    the Adventurers' Guild, and Brann's bridge to the Old Quarry
#     The foot    where you come in from the farm. The plunge pool, the bottom of the hoist
#   Landmark   the Three Steps, one fall over all three walls: you can hear it from the gate and see it from everywhere
#   Shortcut   the miners' hoist, foot to head, once you've mended it
#   Hidden     the goat ledge, down a ladder on the far side of the footbridge
const MP_BACK := 304.0
const MP_FACE := 128.0
const MP_L1 := [[0.0, 512.0], [256.0, 480.0], [704.0, 512.0], [1056.0, 480.0], [1408.0, 512.0]]
const MP_L2 := [[0.0, 800.0], [320.0, 832.0], [832.0, 800.0], [1152.0, 832.0], [1440.0, 800.0]]
const MP_L3 := [[0.0, 1184.0], [448.0, 1152.0], [736.0, 1184.0], [1120.0, 1216.0], [1408.0, 1184.0]]
const MP_STEPS := [[560.0, 1], [1000.0, 2], [576.0, 3]]
const MP_BECK := 1290.0
const MP_POOL := Vector2(1290, 1440)
const MP_POOL_R := Vector2(190, 78)
const MP_ORE := [Vector2(210, 1370), Vector2(1150, 668), Vector2(1000, 348)]
const MP_SHRINE := Vector2(780, 690)
const MP_GLASS := Vector2(160, 424)
const MP_HOIST := Vector2(1090, 1352)        # its foot
const MP_HOIST_TOP := Vector2(1090, 446)
const MP_LADDER := 1490.0
const MP_CACHE := Vector2(1540, 690)
const MP_POST := Vector2(710, 1630)
const MP_TREES := [[Vector2(60, 1400), 0], [Vector2(150, 1420), 1], [Vector2(330, 1376), 1], [Vector2(420, 1420), 0], [Vector2(50, 1590), 1], [Vector2(170, 1610), 0], [Vector2(330, 1560), 0], [Vector2(420, 1650), 1], [Vector2(790, 1390), 0], [Vector2(880, 1370), 1],
	[Vector2(960, 1590), 0], [Vector2(1080, 1640), 1], [Vector2(1220, 1600), 0], [Vector2(1340, 1670), 1], [Vector2(1470, 1660), 0], [Vector2(1550, 1380), 0], [Vector2(1580, 1450), 1],
	[Vector2(50, 1010), 0], [Vector2(420, 1000), 1], [Vector2(700, 996), 0], [Vector2(860, 976), 1], [Vector2(1160, 1000), 0], [Vector2(1420, 984), 1], [Vector2(1500, 1150), 0], [Vector2(900, 1160), 1],
	[Vector2(330, 660), 0], [Vector2(400, 790), 1], [Vector2(480, 808), 0], [Vector2(930, 680), 1], [Vector2(1390, 690), 0], [Vector2(50, 350), 1], [Vector2(330, 350), 0], [Vector2(410, 336), 1], [Vector2(640, 340), 0], [Vector2(1160, 344), 1], [Vector2(1420, 340), 0], [Vector2(1500, 330), 1]]
const MP_ROCKS := [Vector2(60, 780), Vector2(280, 1600), Vector2(850, 1650), Vector2(1140, 1530), Vector2(790, 1150), Vector2(1130, 1150), Vector2(470, 640), Vector2(900, 480), Vector2(300, 460), Vector2(1370, 470), Vector2(1430, 1610)]
const MP_LAMPS := [Vector2(700, 1500), Vector2(480, 1320), Vector2(670, 1130), Vector2(380, 1070), Vector2(1104, 950), Vector2(890, 780), Vector2(250, 666), Vector2(660, 460), Vector2(720, 330), Vector2(1200, 1040)]
const GOATS := [["Biscuit", "fr_goat_blonde", Vector2(400, 1500)], ["The Dean", "fr_billy_brown", Vector2(900, 1090)], ["Marmalade", "fr_goat_brown", Vector2(350, 740)], ["Midnight", "fr_goat_black", Vector2(1450, 420)]]
var pgoats: Array = []

func mp_level(y: float, x: float) -> int:      # 0 the head .. 3 the foot
	return 0 if y < og_lip(MP_L1, x) else (1 if y < og_lip(MP_L2, x) else (2 if y < og_lip(MP_L3, x) else 3))

# ---------------------------------------------------------------- what's solid
func pass_blocked(p: Vector2) -> bool:
	if p.x < 26.0 or p.x > PASS_W - 26.0 or p.y < MP_BACK or p.y > PASS_H - 40.0: return true
	for s in MP_STEPS:
		var t: float = og_lip([MP_L1, MP_L2, MP_L3][int(s[1]) - 1], s[0])
		if absf(p.x - float(s[0])) < 52.0 and p.y > t - 24.0 and p.y < t + MP_FACE + 24.0: return false
	for l in [MP_L1, MP_L2, MP_L3]:
		for dx in [-10.0, 10.0]:
			var y: float = og_lip(l, p.x + dx)
			if p.y > y - 14.0 and p.y < y + MP_FACE + 14.0: return true
	if p.y > PASS_H - 90.0 and absf(p.x - 640.0) > 60.0: return true
	if absf(p.x - MP_BECK) < 58.0 and p.y < MP_POOL.y:                       # the beck, and its two bridges
		var top: bool = p.y > 384.0 and p.y < 424.0
		var mid: bool = G.quarry_open() and p.y > 1044.0 and p.y < 1088.0
		if not top and not mid: return true
	if ((p - MP_POOL) / (MP_POOL_R + Vector2(14, 12))).length() < 1.0: return true
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(1400, 1470), Vector2(1640, 1560))) < 46.0: return true
	if Rect2(PASS_GUILD + Vector2(-98, -80), Vector2(196, 82)).has_point(p): return true
	if ((p - (MP_SHRINE + Vector2(0, -8))) / Vector2(34, 16)).length() < 1.0: return true
	if ((p - (MP_GLASS + Vector2(0, -6))) / Vector2(24, 12)).length() < 1.0 or p.distance_to(MP_POST + Vector2(0, -4)) < 12.0: return true
	for h in [MP_HOIST, MP_HOIST_TOP]: if absf(p.y - (h.y - 14.0)) < 12.0 and absf(absf(p.x - h.x) - 44.0) < 14.0: return true
	for t in MP_TREES: if p.distance_to(Vector2(t[0]) + Vector2(0, -6)) < 14.0: return true
	for t in MP_ROCKS: if ((p - (Vector2(t) + Vector2(0, -8))) / Vector2(28, 16)).length() < 1.0: return true
	for t in MP_ORE: if ((p - (Vector2(t) + Vector2(0, -8))) / Vector2(30, 16)).length() < 1.0: return true
	for t in MP_LAMPS: if p.distance_to(Vector2(t) + Vector2(0, -2)) < 8.0: return true
	return p.distance_to(MP_CACHE + Vector2(0, -8)) < 22.0

func pass_floor(p: Vector2) -> String:
	if absf(p.x - MP_BECK) < 74.0 and p.y < 1100.0: return "wood"
	for s in MP_STEPS: if absf(p.x - float(s[0])) < 56.0 and absf(p.y - og_lip([MP_L1, MP_L2, MP_L3][int(s[1]) - 1], s[0]) - 64.0) < 80.0: return "stone"
	var k: int = mp_level(p.y, p.x)
	return "snow" if k == 0 or G.season() == 3 else ("dirt" if k == 1 else "grass")

func pass_water_db(p: Vector2) -> float: return clampf(-absf(p.x - MP_BECK) / 60.0, -13.0, 0.0)

# ---------------------------------------------------------------- the goats
func pass_init() -> void:
	pgoats = []
	for i in GOATS.size(): pgoats.append({"pos": GOATS[i][2], "home": GOATS[i][2], "dir": Vector2.RIGHT, "t": 1.0 + float(i), "mv": false, "k": GOATS[i][1]})
	if goats_met() >= GOATS.size(): pgoats[3].home = Vector2(1460, 460); pgoats[3].pos = pgoats[3].home      # she's waiting for you at the ladder
	if not G.s.has("pv"): G.s.pv = [-1, -1, -1]

func goats_met() -> int:
	var n := 0
	for i in GOATS.size(): if G.flag_get("goat_%d" % i): n += 1
	return n

func pass_tick(dt: float) -> void:
	for g in pgoats:
		g.t -= dt
		if g.t <= 0.0:
			g.mv = not g.mv
			g.t = rng.randf_range(0.8, 2.2) if g.mv else rng.randf_range(1.5, 4.0)
			g.dir = Vector2.from_angle(rng.randf() * TAU)
		if g.mv:
			var np: Vector2 = g.pos + g.dir * 38.0 * dt
			if not pass_blocked(np + g.dir * 16.0) and not pass_blocked(np) and np.distance_to(g.home) < 90.0 and np.distance_to(P.pos) > 40.0: g.pos = np
			else: g.dir = -g.dir

func goat_pet(i: int) -> void:
	var nm: String = GOATS[i][0]
	var d: Dictionary = G.s.get("goat_day", {})
	if int(d.get("day", -1)) != int(G.s.day): d = {"day": int(G.s.day), "got": []}
	Sfx.play("sheep", -4.0, 0.12)
	if not G.flag_get("goat_%d" % i):
		G.set_flag("goat_%d" % i)
		var l: Array = [["This one has a bell on, and a name on the bell: BISCUIT. It lets you read it, and then it eats your cuff."], ["A very old billy with a very long face. Somebody at the guild's hung a card round his neck: \"THE DEAN. DO NOT ARGUE WITH HIM, HE ENJOYS IT.\""],
			["She's the colour of toast, and she's standing in your way on purpose. The bell says MARMALADE."], ["Black all over, and not a sound from her. You nearly walked past. The bell says MIDNIGHT, and it's been packed with wool so it doesn't ring."]][i]
		var out: Array = [{"who": "", "text": l[0]}]
		if goats_met() == GOATS.size():
			G.set_flag("goats_met")
			out.append({"who": "", "text": "That's all four. At the head of the pass, on the far side of the footbridge, Midnight's gone to stand by the edge. She looks down, and then she looks at you."})
			pass_init()
		say_lines(out)
	else: toast([["Biscuit leans on your leg until you both nearly fall over.", "Biscuit's bell needs a polish. You give it one."], ["The Dean considers you, and finds you adequate.", "You tell the Dean about your day. He's heard worse."],
		["Marmalade will move when she's ready.", "Marmalade has eaten something with a label on it."], ["Midnight puts her nose in your palm, and it's very cold.", "You don't hear Midnight arrive. You never do."]][i][int(G.s.day) % 2], 2.4)
	if not i in d.got.map(func(x): return int(x)):
		d.got.append(i)
		if d.got.size() == GOATS.size():
			G.s.en = minf(float(G.max_en()), float(G.s.en) + 15.0); got("+15 energy", Color(0.80, 1.0, 0.72)); Sfx.play("heal", -4.0)
	G.s["goat_day"] = d
	fx_burst(pgoats[i].pos + Vector2(0, -34), Color("ff9ab0"), 5, 40.0, 40.0)

# ---------------------------------------------------------------- what's there
func pass_target(pp: Vector2) -> Dictionary:
	if pgoats.is_empty() or not G.s.has("pv"): pass_init()
	var l: Array = [{"id": "r:out", "pos": PASS_IN, "r": 70.0, "label": "Back down to the farm"}, {"id": "mine", "pos": PASS_MINE + Vector2(0, 8), "r": 80.0, "label": "Enter the Old Mine"},
		{"id": "camp", "pos": PASS_CAMP + Vector2(0, 14), "r": 70.0, "label": "Enter the Miner's Camp"}, {"id": "guild", "pos": PASS_GUILD + Vector2(-2, 16), "r": 74.0, "label": "Enter the Adventurers' Guild"},
		{"id": "pshrine", "pos": MP_SHRINE + Vector2(0, 8), "r": 60.0, "label": "Rest at the wayside shrine" if int(G.s.get("shrine", -1)) != int(G.s.day) else "The wayside shrine (rested today)"},
		{"id": "plook", "pos": MP_GLASS + Vector2(0, 8), "r": 60.0, "label": "Look through the spyglass"}, {"id": "ppost", "pos": MP_POST, "r": 52.0, "label": "Read the fingerpost"},
		{"id": "vx:quarry", "pos": Vector2(1560, 1066) if G.quarry_open() else Vector2(1214, 1066), "r": 62.0, "label": "On to the Old Quarry" if G.quarry_open() else "A fallen bridge over the beck"},
		{"id": "wr:ridge", "pos": RIDGE_GATE, "r": 60.0, "label": "Up the goat track to Highland Ridge" if G.ridge_open() else "A goat track, up into the wind"},
		{"id": "phoist", "pos": MP_HOIST, "r": 58.0, "label": "Ride the hoist to the head of the pass" if G.flag_get("pass_hoist") else "The miners' hoist  (needs %d ore, %d stone)" % [G.HOIST_ORE, G.HOIST_STONE]},
		{"id": "phoist", "pos": MP_HOIST_TOP, "r": 58.0, "label": "Ride the hoist down to the foot" if G.flag_get("pass_hoist") else "The miners' hoist  (needs %d ore, %d stone)" % [G.HOIST_ORE, G.HOIST_STONE]}]
	for i in 3: l.append({"id": "pore:%d" % i, "pos": MP_ORE[i], "r": 60.0, "label": "Mine the ore vein" if int(G.s.pv[i]) != int(G.s.day) else "Ore vein (picked clean today)"})
	for i in pgoats.size(): l.append({"id": "pgoat:%d" % i, "pos": pgoats[i].pos, "r": 50.0, "label": "Pet %s" % GOATS[i][0] if G.flag_get("goat_%d" % i) else "Say hello to the goat"})
	if pp.x > 1340.0:
		if pp.y < 540.0: l.append({"id": "pladtop", "pos": Vector2(MP_LADDER, 494), "r": 44.0, "label": "Climb down to the goat ledge" if goats_met() == GOATS.size() else "A ladder, over the edge"})
		elif pp.y < 840.0:
			l.append({"id": "pladfoot", "pos": Vector2(MP_LADDER, 656), "r": 44.0, "label": "Climb back up"})
			l.append({"id": "pcache", "pos": MP_CACHE, "r": 52.0, "label": "A tin box, under the overhang" if not G.flag_get("pass_cache") else "The tin box"})
	var w: Vector2 = reach_water(pp)
	if w != Vector2.ZERO: l.append({"id": "pfish", "pos": w, "r": 50.0, "label": "Fish the plunge pool"})
	return pick_target(l, pp)

func reach_water(p: Vector2) -> Vector2:
	if room != "pass": return super(p)
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if ((q - MP_POOL) / MP_POOL_R).length() < 1.0: return q
	return Vector2.ZERO

func cast_water(p: Vector2) -> bool:
	if room == "pass": return ((p - MP_POOL) / MP_POOL_R).length() < 0.92 and p.y > 1366.0
	return super(p)

func pass_interact(id: String) -> bool:
	if vx_pass_interact(id): return true
	if id.begins_with("pore:"):
		var oi: int = int(id.substr(5))
		if int(G.s.pv[oi]) == int(G.s.day): toast("Nothing left in this vein today.", 1.6); return true
		if not G.spend(3.0): toast("Too tired to swing a pick.", 1.6); return true
		start_act("break", tool_wp("pick"), func():
			var n: int = 1 + (1 if rng.randf() < 0.4 + 0.05 * float(G.skill("mine")) else 0) + int(G.pstat("ore"))
			G.s.ore += n; G.s.pv[oi] = int(G.s.day); G.xp_add("mine", 4); got("+%d ore" % n, Color(1.0, 0.86, 0.50))
			fx_burst(Vector2(MP_ORE[oi]) + Vector2(0, -20), Color("d8b060"), 12, 90.0, 60.0))
		return true
	if id.begins_with("pgoat:"): goat_pet(int(id.substr(6))); return true
	match id:
		"pshrine":
			if int(G.s.get("shrine", -1)) == int(G.s.day): toast("The shrine is quiet. You have already rested here today.", 2.2)
			else:
				G.s.shrine = int(G.s.day); G.s.en = float(G.max_en()); Sfx.play("heal"); fx_burst(MP_SHRINE + Vector2(0, -50), Color("ffe2a0"), 14, 60.0, 60.0)
				toast("You kneel at the shrine. Your strength returns.", 2.6)
		"camp": enter_camp()
		"guild":
			if not bool(G.s.get("ch1_done", false)): toast("The guild door is barred. \"Come back when you have proved yourself,\" says a note.", 2.6)
			else: enter_guild()
		"plook": say_lines(glass_lines())
		"ppost": say_lines([{"who": "The fingerpost", "text": "WEST: DROVERS' ROAD, THE HARTWOOD. UP THE STEPS: ADVENTURERS' GUILD. OLD QUARRY%s. UP AGAIN: MINERS' CAMP. TOP: OLD MINE%s." % ["" if G.quarry_open() else " (BRIDGE OUT)", ", HIGHLAND RIDGE" if G.ridge_open() else ""]},
			{"who": "", "text": "The bottom arm just says GOATS, and it points in every direction, because somebody's left the nail loose."}])
		"phoist": hoist_use()
		"pfish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false)
		"pladtop":
			if goats_met() < GOATS.size() and not G.flag_get("pass_ledge"): say_lines([{"who": "", "text": "An old iron ladder, going over the edge and down behind the water. It'd hold a goat. You're not sure about you."}, {"who": "", "text": "You'd want somebody who knows the way to go first."}])
			else: G.set_flag("pass_ledge"); glide_go([Vector2(MP_LADDER, 500), Vector2(MP_LADDER, 662)], 170.0, "climb")
		"pladfoot": glide_go([Vector2(MP_LADDER, 650), Vector2(MP_LADDER, 484)], 170.0, "climb")
		"pcache":
			if G.flag_get("pass_cache"): toast("You put the photograph back where it was, out of the wet.", 2.4); return true
			G.set_flag("pass_cache"); G.inv_add("crops", "geode", 2); G.inv_add("crops", "bluestone", 1); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "A miner's dinner tin. There are two geodes in it, a bit of bluestone, and a photograph: six people and a goat, squinting, in front of the Old Mine. (+2 geodes, +1 bluestone.)"},
				{"who": "", "text": "On the back: \"LAST SHIFT. EVERYBODY OUT, EVERYBODY SAFE. MIDNIGHT FOUND THE WAY.\" It's sixty years old. It's the same goat."}])
		_: return false
	return true

func hoist_use() -> void:
	if not G.flag_get("pass_hoist"):
		var m: String = G.hoist_mend()
		if G.flag_get("pass_hoist"): Sfx.play("secret", -3.0); G.save()
		say_lines([{"who": "", "text": m}]); return
	var up: bool = P.pos.y > 1000.0
	Sfx.play("move", -4.0); G.stat_add("hoists")
	var a: Vector2 = MP_HOIST if up else MP_HOIST_TOP
	var b: Vector2 = MP_HOIST_TOP if up else MP_HOIST
	glide_go([a + Vector2(0, -8), b + Vector2(0, -8), b + Vector2(0, 14)], 430.0, "hoist")

# what you can see from up here depends on when you look, and on what you've done about it
func glass_lines() -> Array:
	var v: Array = []
	var hr: float = float(G.s.time)
	if G.is_dark():
		v = ["Lanternrest, all lit up. You count the windows, and then you count them again to make sure the one that's yours is still there.", "The lighthouse goes round. Every time it gets to the mountain it does the inside of your eye.", "Something with a lamp is walking along the Cinder Stair, very slowly. It stops. The lamp goes out."]
	else:
		v = ["Hearthfield, small as a quilt. You can see where you missed a bit.", "Tolly's down on the bank by the shack. He's not fishing, he's just holding the rod so nobody asks.", "Somebody's put washing out in Garden Lane, and somebody else's goat has noticed.", "Marta's sweeping the step of the Market. She stops, looks straight up at you, and waves the broom.", "The river comes out from under the wall, goes all the way round the village as if it's looking for something, and gives up and goes to the sea.", "Out past Brookside the trees just stop, and there's a line of yellow. You'd always thought that was the sky."]
		if hr < 9.0: v.append("The whole valley's under mist, with chimneys sticking out of it.")
		if G.season() == 2: v.append("The orchard's gone the colour of a fox.")
		if G.season() == 3: v.append("It's all white, right down to the sea, apart from one line of footprints, and they're yours.")
	if G.flag_get("lass_afloat"): v.append("There's a sail out past the pier. That's the Marrow Lass. He's got her going round in circles, for the fun of it.")
	if G.flag_get("work_beacon"): v.append("If you swing it all the way round you get the High Beacon, so close you could warm your hands on it.")
	if G.flag_get("work_road"): v.append("You can follow the Lamp Road all the way from your gate to the Square with one finger.")
	if G.flag_get("ending"): v.append("Four lights in the Lost Temple, all awake, and none of them asking for anything.")
	var n: int = int(G.s.get("glass_n", 0)); G.s["glass_n"] = n + 1
	var out: Array = [{"who": "", "text": String(v[(int(G.s.day) * 3 + n) % v.size()])}]
	if n == 0: out.append({"who": "", "text": "Scratched into the brass: THE MINE BREATHES AT NIGHT. DO NOT ANSWER IT."})
	return out

# ---------------------------------------------------------------- drawing
func draw_fall(x: float, y0: float, y1: float, w: float, t: float) -> void:
	var ar: Dictionary = Art.atlas["hr_fall"]
	var tx: Texture2D = Art.tex(ar.f)
	var off: float = floorf(fposmod(t * 170.0, 72.0))
	var y := y0
	while y < y1:
		var r0: float = fposmod(y - y0 - off, 72.0)
		var hh: float = maxf(1.0, minf(72.0 - r0, y1 - y))
		draw_texture_rect_region(tx, Rect2(x - w * 0.5, y, w, hh), Rect2(float(ar.r[0]) + 48.0, float(ar.r[1]) + r0, w, hh)); y += hh
	draw_rect(Rect2(x - w * 0.5, y0, w, 5), Color(0.94, 0.98, 1.0, 0.9))
	for sx in [x - w * 0.5, x + w * 0.5 - 4.0]: draw_rect(Rect2(sx, y0, 4, y1 - y0), Color(0.20, 0.28, 0.42, 0.5))
	var n: int = int(w / 11.0) + 1
	for i in n:
		var a: float = float(i) * 0.9 + t * 1.7 + y0
		draw_circle(Vector2(x - w * 0.5 + 4.0 + float(i) * (w - 8.0) / float(n - 1), y1 + 2.0 + sin(a) * 4.0), 8.0 + 3.0 * sin(a * 1.3), Color(0.95, 0.98, 1.0, 0.75))
	for i in 3: draw_circle(Vector2(x + sin(t * 0.7 + float(i) * 1.6) * 44.0, y1 - 14.0 - fposmod(t * 16.0 + float(i) * 22.0, 66.0)), 22.0, Color(0.94, 0.97, 1.0, 0.07))

func draw_pass(f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vr := Rect2(o, Vector2(1280, 720)).grow(160.0)
	var se: int = G.season()
	draw_texture_rect(Art.tex("pass_ground%s.png" % ["", "", "_a", "_w"][se]), Rect2(0, 0, PASS_W, PASS_H), false)
	# the Three Steps, and the water between them going somewhere
	for y in [[132.0, 300.0], [472.0, 614.0], [824.0, 966.0], [1208.0, 1372.0]]: if vr.intersects(Rect2(1200, y[0], 180, y[1] - y[0])): draw_fall(MP_BECK, y[0], y[1], 92.0, t)
	for i in 18:
		var ry: float = 310.0 + fposmod(hash_f(i, 3) * 1000.0 + t * 52.0, 900.0)
		var k: int = mp_level(ry, MP_BECK)
		var wt: float = og_lip([MP_L1, MP_L2, MP_L3][mini(k, 2)], MP_BECK)
		var ft: float = 300.0 if k == 0 else og_lip([MP_L1, MP_L2][mini(k - 1, 1)], MP_BECK) + MP_FACE + 8.0
		if ry < wt - 14.0 and ry > ft and not (k == 0 and absf(ry - 402.0) < 38.0): draw_rect(Rect2(MP_BECK - 34.0 + floorf(hash_f(i, 7) * 34.0) * 2.0, floorf(ry), 3, 10), Color(0.86, 0.95, 1.0, 0.42))
	for i in 3:
		var pr: float = fposmod(t * 30.0 + float(i) * 40.0, 120.0)
		draw_arc(MP_POOL + Vector2(0, -50), 50.0 + pr, 0.25, PI - 0.25, 20, Color(1, 1, 1, 0.28 * (1.0 - pr / 120.0)), 2.0)
	if G.quarry_open() and G.pk("bridge") == "stone": Art.piece(self, "hr_bridge", Vector2(MP_BECK, 1136), 0.7)
	else: Art.piece(self, "mp_bridge" if G.quarry_open() else "mp_broken", Vector2(MP_BECK, 1106), 1.0)
	# the hoist's rope, and the ladder
	draw_line(MP_HOIST_TOP + Vector2(0, -92), MP_HOIST + Vector2(0, -92), Color(0.16, 0.14, 0.16, 0.75), 2.0)
	Art.piece(self, "hr_ladder", Vector2(MP_LADDER, 648), 1.0)
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.has_point(at + Vector2(0, -240)): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for q in MP_TREES:
		var k: int = mp_level(q[0].y, q[0].x)
		add.call("hr_pine%d" % int(q[1]) if k == 0 or se == 3 or (k == 1 and hash_f(int(q[0].x), 7) < 0.5) else "a11_pine", q[0], 0.86 if int(q[1]) == 1 else 1.0)
	for i in 15: if absf(50.0 + float(i) * 110.0 - 640.0) > 96.0: add.call("hr_pine%d" % (i % 2) if se == 3 else "a11_pine", Vector2(50.0 + float(i) * 110.0 + hash_f(i, 5) * 30.0, 1750.0 + hash_f(i, 8) * 40.0), 1.1)
	for i in MP_ROCKS.size(): add.call("hr_rock" if mp_level(MP_ROCKS[i].y, MP_ROCKS[i].x) == 0 or se == 3 else "cl_boulder", MP_ROCKS[i], 0.9 + 0.2 * hash_f(i, 3))
	add.call("cl_adit", PASS_MINE + Vector2(0, -8), 1.7, Color(0.92, 0.94, 1.02)); add.call("cl_adit", PASS_CAMP, 1.2)
	add.call("cl_hall", PASS_GUILD, 0.5); add.call("mp_banner", PASS_GUILD + Vector2(-124, 6), 1.0); add.call("mp_banner", PASS_GUILD + Vector2(126, 6), 1.0)
	add.call("a11_shrine", MP_SHRINE, 1.8); add.call("mp_glass", MP_GLASS, 0.9); add.call("a13_post", MP_POST, 1.0); add.call("a13_post", Vector2(1510, 366), 0.9); add.call("a13_post", Vector2(96, 1452), 0.9); add.call("a13_post", Vector2(1420, 1040), 0.9)
	add.call("dp_cm_cartA", Vector2(866, 356), 1.0); add.call("cr_chest", MP_CACHE, 1.1)
	for i in 3: if vr.has_point(MP_ORE[i]): ds.append({"y": MP_ORE[i].y, "k": "f", "f": func():
		var live: bool = int(G.s.pv[i]) != int(G.s.day)
		Art.piece(self, "cl_gold" if live else "cl_rock", MP_ORE[i], 2.0)
		if live: for sp in [Vector2(-10, -22), Vector2(8, -30), Vector2(14, -14)]: draw_rect(Rect2(MP_ORE[i] + sp, Vector2(4, 4)), Color(1.0, 0.94, 0.70, 0.5 + 0.5 * sin(t * 3.0 + sp.x + float(i))))})
	for h in [MP_HOIST, MP_HOIST_TOP]: add.call("hr_gantry", h, 0.95)
	var riding: bool = mode == "glide" and glide_k == "hoist"
	if riding: ds.append({"y": P.pos.y + 20.0, "k": "p", "nm": "hr_basket", "p": P.pos + Vector2(0, 18), "sc": 1.0, "mod": Color.WHITE})
	else: add.call("hr_basket", (MP_HOIST if P.pos.y > 900.0 else MP_HOIST_TOP) + (Vector2(0, -2) if G.flag_get("pass_hoist") else Vector2(62, 14)), 0.9)
	for q in MP_LAMPS: add.call("og_lamp", q, 0.9)
	for g in pgoats: if vr.has_point(g.pos): ds.append({"y": g.pos.y, "k": "f", "f": func(): draw_circle(g.pos + Vector2(0, -1), 12, Color(0, 0, 0, 0.18)); Art.animal(self, g.k, g.pos, g.dir, g.mv, tms, 2.0)})
	draw_zone_sorted(ds, f, tms)
	# an eagle on the wind coming up the face
	var e := Vector2(800.0 + 520.0 * sin(t * 0.31), 190.0 + 60.0 * sin(t * 0.47))
	if vr.has_point(e) and int(G.s.wx) != 2:
		var wv: float = 6.0 * sin(t * 3.0)
		draw_polyline(PackedVector2Array([e + Vector2(-18, -wv), e + Vector2(-6, -4), e, e + Vector2(6, -4), e + Vector2(18, -wv)]), Color("2a2622"), 3.0)
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	halo(PASS_MINE + Vector2(0, -50), 70.0, Color(1.0, 0.70, 0.36), 0.30 if G.is_dark() else 0.12)
	if G.is_dark():
		for q in MP_LAMPS: if vr.has_point(q): halo(Vector2(q) + Vector2(14, -58), 78.0 + 3.0 * sin(t * 4.0 + q.x), Color(1.0, 0.80, 0.46), 0.42)
		if vr.has_point(PASS_GUILD): halo(PASS_GUILD + Vector2(0, -50), 110.0, Color(1.0, 0.78, 0.44), 0.26)
		halo(PASS_CAMP + Vector2(0, -40), 70.0, Color(1.0, 0.74, 0.40), 0.24); halo(MP_SHRINE + Vector2(0, -40), 60.0, Color(0.72, 0.86, 1.0), 0.22)
	# rain at the foot is snow at the head
	var wx: int = int(G.s.get("wx", 0))
	for i in (190 if wx > 0 else 40):
		var q: Vector2 = o + Vector2(hash_f(i, 2) * 1340.0 - 30.0, fposmod(hash_f(i, 9) * 800.0 + t * (34.0 + hash_f(i, 5) * 40.0), 780.0) - 30.0)
		if se == 3 or wx == 3 or q.y < 620.0 + hash_f(i, 4) * 160.0: draw_circle(q + Vector2(sin(t * 0.5 + float(i)) * 26.0, 0), 1.2 + hash_f(i, 17) * 1.7, Color(1, 1, 1, 0.45 + hash_f(i, 23) * 0.3))
	if (wx == 1 or wx == 2) and se != 3:
		for i in 110:
			var rp: Vector2 = o + Vector2(fposmod(hash_f(i, 2) * 1400.0 - t * 190.0, 1340.0) - 30.0, fposmod(hash_f(i, 9) * 800.0 + t * 760.0, 780.0) - 30.0)
			if rp.y > 700.0 + hash_f(i, 6) * 120.0: draw_line(rp, rp + Vector2(-4, 15), Color(0.78, 0.88, 1.0, 0.34), 1.5)
