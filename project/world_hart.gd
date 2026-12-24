extends "res://world_wild.gd"
# ---------------------------------------------------------------- the Hartwood (v2.9)
# The old forest north of Thornwood and west of the Mountain Pass, and the drovers' road that joins them. 2560 x 1920.
# tools/bake_hart.py bakes the ground (a picture each for summer, autumn and winter); the shapes below must match it.
#
#     The mere       west. Frogs, a turtle, fishing. The stream runs from it under the road's bridge
#     The temple     north. Three walls and a side left open for the deer; the hart's hall is underneath, behind the ivy
#     The long lawn  east. The herd, and the offering stone: leave them something and they'll gather, and mind you less
#     The warren     south-east. Hares, and the fox who's after them
#   Ways in    the grove in Thornwood (south); the foot of the pass (east)
#   Long grass HT_FERN: stand in it and nothing sees you until you're nearly on it
#   Hidden     the mushroom ring, up behind the lawn
const HT := Vector2(2560, 1920)
const HT_AREAS := [[Vector2(1280, 1330), Vector2(340, 130)], [Vector2(1280, 1040), Vector2(460, 190)], [Vector2(1280, 640), Vector2(380, 262)], [Vector2(520, 870), Vector2(420, 270)], [Vector2(2050, 800), Vector2(380, 250)],
	[Vector2(1800, 1640), Vector2(340, 160)], [Vector2(640, 1650), Vector2(220, 130)], [Vector2(2290, 1310), Vector2(200, 120)], [Vector2(2350, 420), Vector2(170, 105)]]
const HT_WAYS := [[Vector2(640, 1660), Vector2(640, 1930)], [Vector2(640, 1640), Vector2(860, 1430)], [Vector2(860, 1430), Vector2(1180, 1330)], [Vector2(1500, 1330), Vector2(1900, 1350)], [Vector2(1900, 1350), Vector2(2570, 1300)],
	[Vector2(1500, 1290), Vector2(1800, 960)], [Vector2(2180, 1000), Vector2(2290, 1240)], [Vector2(860, 900), Vector2(1000, 960)], [Vector2(560, 1080), Vector2(600, 1580)], [Vector2(1700, 1350), Vector2(1800, 1540)], [Vector2(2210, 640), Vector2(2340, 470)]]
const HT_MERE := Vector2(460, 840)
const HT_MERE_R := Vector2(270, 132)
const HT_STREAM := [Vector2(480, 900), Vector2(700, 1060), Vector2(880, 1220), Vector2(930, 1400), Vector2(960, 1600), Vector2(1050, 1930)]
const HT_BRIDGE := Rect2(850, 1376, 156, 56)
const HT_TERR := Rect2(960, 430, 640, 402)
const HT_SOUTH := Vector2(640, 1890)
const HT_EAST := Vector2(2526, 1300)
const HT_DOOR := Vector2(1280, 520)
const HT_STONE := Vector2(1870, 890)
const HT_RING := Vector2(2380, 420)
const HT_CHEST := Vector2(2420, 372)
const HT_FERN := [[Vector2(1740, 800), Vector2(70, 60)], [Vector2(2010, 1000), Vector2(110, 34)], [Vector2(2320, 830), Vector2(60, 80)], [Vector2(1560, 1610), Vector2(70, 60)], [Vector2(1960, 1740), Vector2(100, 32)], [Vector2(900, 1100), Vector2(70, 40)], [Vector2(760, 1000), Vector2(60, 34)], [Vector2(2210, 440), Vector2(44, 40)]]
const HT_COLS := [[Vector2(1000, 566), 0], [Vector2(1000, 650), 3], [Vector2(1000, 734), 1], [Vector2(1560, 566), 1], [Vector2(1560, 650), 2], [Vector2(1560, 734), 0], [Vector2(1000, 816), 0], [Vector2(1096, 816), 1], [Vector2(1464, 816), 0], [Vector2(1560, 816), 2]]
const HT_DRUMS := [Vector2(1490, 650), Vector2(1650, 880), Vector2(1076, 700)]
const HT_STATS := [Vector2(1160, 1000), Vector2(1400, 1000), Vector2(1160, 1210), Vector2(1400, 1210)]
const HT_LOGS := [[Vector2(420, 1640), "a11_log", 1.2], [Vector2(2150, 1370), "a11_stump", 1.3], [Vector2(780, 1720), "a11_boulder", 1.1], [Vector2(1540, 1420), "a11_boulder", 1.0], [Vector2(2060, 1600), "a11_stump", 1.2], [Vector2(240, 700), "a11_log", 1.2], [Vector2(1830, 620), "a11_boulder", 1.2]]
const HART_GATE := Vector2(44, 1490)          # the west side of the foot of the pass
const TH_NORTH := Vector2(890, 40)            # the top of the grove in Thornwood
const HT_BASIN := Vector2(640, 428)           # in the hall
var ht_trees: Array = []

func ht_d(p: Vector2) -> float:
	var best := 1e9
	for a in HT_AREAS: best = minf(best, (((p - Vector2(a[0])) / Vector2(a[1])).length() - 1.0) * minf(a[1].x, a[1].y))
	for w in HT_WAYS: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - 44.0)
	return best

func ht_stream(p: Vector2) -> float:
	var best := 1e9
	for i in HT_STREAM.size() - 1: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, HT_STREAM[i], HT_STREAM[i + 1])))
	return best

func hart_water(p: Vector2) -> bool: return ((p - HT_MERE) / HT_MERE_R).length() < 0.92

func hart_blocked(p: Vector2) -> bool:
	if ht_d(p) > 0.0 or p.x > HT.x - 20.0 or p.y > HT.y - 20.0: return true
	if ((p - HT_MERE) / (HT_MERE_R + Vector2(10, 12))).length() < 1.0: return true
	if ht_stream(p) < 34.0 and not HT_BRIDGE.has_point(p): return true
	if HT_BRIDGE.grow(8).has_point(p) and not HT_BRIDGE.has_point(p) and ht_stream(p) < 62.0: return true
	# the terrace: its wall, its sides and its front, and the steps through it
	var t: Rect2 = HT_TERR
	if p.x > t.position.x - 14.0 and p.x < t.end.x + 14.0 and p.y > 370.0 and p.y < t.end.y + 38.0:
		if p.y < 514.0: return true
		if absf(p.x - t.position.x) < 14.0 or absf(p.x - t.end.x) < 14.0: return true
		if p.y > t.end.y - 14.0 and absf(p.x - 1280.0) > 80.0: return true
	if p.y > t.end.y - 14.0 and p.y < 910.0 and absf(absf(p.x - 1280.0) - 95.0) < 14.0: return true
	for c in HT_COLS: if ((p - (Vector2(c[0]) + Vector2(0, -4))) / Vector2(26, 12)).length() < 1.0: return true
	for c in HT_DRUMS: if ((p - (Vector2(c) + Vector2(0, -8))) / Vector2(44, 16)).length() < 1.0: return true
	for c in HT_STATS: if ((p - (Vector2(c) + Vector2(0, -10))) / Vector2(46, 20)).length() < 1.0: return true
	for c in HT_LOGS: if ((p - (Vector2(c[0]) + Vector2(0, -8))) / Vector2(36, 16)).length() < 1.0: return true
	if ((p - (HT_STONE + Vector2(0, -8))) / Vector2(48, 20)).length() < 1.0: return true
	return p.distance_to(HT_CHEST + Vector2(0, -8)) < 24.0

func hart_floor(p: Vector2) -> String:
	if HT_BRIDGE.has_point(p): return "wood"
	if HT_TERR.has_point(p) or absf(p.x - 1280.0) < 86.0 and p.y > 820.0 and p.y < 1120.0: return "stone"
	return "snow" if G.season() == 3 else "grass"

func hart_water_db(p: Vector2) -> float: return clampf(-minf(ht_stream(p), maxf(0.0, (((p - HT_MERE) / HT_MERE_R).length() - 1.0) * 130.0)) / 16.0, -20.0, -2.0)

func fa_cover() -> bool:
	if room != "hart": return super()
	for f in HT_FERN: if ((P.pos - Vector2(f[0])) / Vector2(f[1])).length() < 1.05: return true
	return false

func stone_set() -> bool: return int(G.s.get("lick_day", -1)) == int(G.s.day)
func fa_calm(k: String) -> float: return 0.6 if room == "hart" and k in ["doe", "buck", "hare"] and stone_set() else super(k)

# ---------------------------------------------------------------- coming and going
func vx_owns(r: String) -> bool: return r == "harthall" or r == "hart" or super(r)
func vx_blocked(p: Vector2) -> bool:
	if room == "hart": return hart_blocked(p)
	if room == "harthall": return p.y < 316.0 or ((p - HT_BASIN) / Vector2(112, 58)).length() < 1.0
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	if room == "hart": return Vector2(clampf(focus.x, 640.0, HT.x - 640.0), clampf(focus.y, 360.0, HT.y - 360.0))
	return super(focus)

func vx_door_out(r: String) -> Vector2: return THORN_DOOR + Vector2(40, 0) if r in ["hart", "harthall"] else super(r)

func vx_scene_enter(r: String) -> void:
	super(r)
	if r != "hart": return
	room_via = {}; hart = {}; hart_cd = 2.0
	if reach_by == "pass": P.pos = HT_EAST + Vector2(-40, 6); P.face = Vector2.LEFT
	elif reach_by == "hall": P.pos = HT_DOOR + Vector2(0, 36); P.face = Vector2.DOWN
	else: P.pos = HT_SOUTH + Vector2(0, -34); P.face = Vector2.UP
	if reach_by != "hall": toast("The Hartwood" if G.flag_get("hart_seen") else "The Hartwood. Something just stopped eating to look at you.", 3.0)
	G.s.flags["hart_seen"] = true

func thorn_targets(l: Array, pp: Vector2) -> void:
	super(l, pp)
	l.append({"id": "th:hart", "pos": TH_NORTH, "r": 60.0, "label": "North, up the old drovers' road" if G.flag_get("hart_seen") else "An old road, going north"})

func pass_target(pp: Vector2) -> Dictionary:
	var t: Dictionary = super(pp); var d: float = pp.distance_to(HART_GATE)
	if d < 66.0 and (t.is_empty() or d < pp.distance_to(t.pos)): return {"id": "ht:in", "pos": HART_GATE, "r": 66.0, "label": "West along the drovers' road to the Hartwood"}
	return t

func pass_interact(id: String) -> bool:
	if id == "ht:in": reach_to("hart", Vector2.ZERO, Vector2.LEFT, "left", "pass"); return true
	return super(id)

func map_at() -> Vector2: return Vector2(520, 210) if room in ["hart", "harthall"] else super()
func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if G.flag_get("hart_seen"): lab.call(Vector2(520, 210), "The Hartwood", Color("b8d890"))

# ---------------------------------------------------------------- what's there
func vx_room_target(pp: Vector2) -> Dictionary:
	var l: Array = []
	if room == "hart":
		wild_targets(l); l = l.filter(func(t): return String(t.id) != "r:out")
		l.append({"id": "ht:south", "pos": HT_SOUTH, "r": 62.0, "label": "South to Thornwood"})
		l.append({"id": "ht:east", "pos": HT_EAST, "r": 62.0, "label": "East to the Mountain Pass"})
		l.append({"id": "ht:door", "pos": HT_DOOR + Vector2(0, 8), "r": 56.0, "label": "Down through the ivy" if G.flag_get("hart_followed") else "Ivy, a yard thick"})
		l.append({"id": "ht:wall", "pos": Vector2(1450, 524), "r": 54.0, "label": "Words cut in the wall"})
		l.append({"id": "ht:stone", "pos": HT_STONE + Vector2(0, 10), "r": 66.0, "label": "The offering stone  (something's on it)" if stone_set() else "Leave something on the offering stone"})
		l.append({"id": "ht:post", "pos": Vector2(1390, 1310), "r": 48.0, "label": "Read the drovers' post"})
		l.append({"id": "ht:ring", "pos": HT_CHEST, "r": 54.0, "label": "A tin box in the ring" if not G.flag_get("ht_chest") else "The tin box"})
		var w: Vector2 = reach_water(pp)
		if w != Vector2.ZERO: l.append({"id": "ht:fish", "pos": w, "r": 50.0, "label": "Fish the mere"})
		return pick_target(l, pp)
	if room == "harthall":
		l.append({"id": "hh:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back up to the temple"})
		l.append({"id": "hh:basin", "pos": HT_BASIN, "r": 124.0, "label": "Drink from the basin" if int(G.s.get("hall_day", -1)) != int(G.s.day) else "The basin (you've drunk today)"})
		for i in 9: l.append({"id": "hh:n:%d" % i, "pos": Vector2(304 + i * 84, 300), "r": 44.0, "label": String(G.NOTES[G.NOTE_ORDER[i]].n) if G.note_done(G.NOTE_ORDER[i]) else "An empty niche"})
		l.append({"id": "hh:straw", "pos": Vector2(400, 500), "r": 70.0, "label": "Straw, trodden flat"})
		return pick_target(l, pp)
	return super(pp)

func reach_water(p: Vector2) -> Vector2:
	if room != "hart": return super(p)
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if ((q - HT_MERE) / HT_MERE_R).length() < 1.0: return q
	return Vector2.ZERO

func vx_interact(id: String) -> bool:
	match id:
		"th:hart": reach_to("hart", Vector2.ZERO, Vector2.UP, "up", "thorn"); return true
		"ht:in", "ht:south", "ht:east", "ht:door", "ht:wall", "ht:stone", "ht:post", "ht:ring", "ht:fish": return hart_interact(id)
	if id.begins_with("hh:"): return hall_interact(id)
	return super(id)

func hart_interact(id: String) -> bool:
	match id:
		"ht:south": th_exit = "farm"; reach_to("thorn", TH_NORTH + Vector2(0, 50), Vector2.DOWN, "down", "")
		"ht:east": reach_to("pass", HART_GATE + Vector2(54, 0), Vector2.RIGHT, "right", "")
		"ht:fish": P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "hart"
		"ht:door":
			if G.flag_get("hart_followed"): reach_by = "door"; enter_room("harthall")
			else: say_lines([{"who": "", "text": "Ivy, right over the doorway, as thick as your arm. You get your hand in as far as the elbow, and there's nothing behind it but cold air."}, {"who": "", "text": "It isn't cut, and it isn't torn. Something goes in and out of here without having to do either."}])
		"ht:wall": say_lines([{"who": "The wall", "text": "THREE SIDES WE BUILT. THE FOURTH IS THE WOOD."}, {"who": "", "text": "Under it there's a plan of the temple scratched in the stone. Three walls, and where the fourth ought to be somebody's drawn a line of little hoofprints."},
			{"who": "", "text": "It never fell down. It's finished."}])
		"ht:post": say_lines([{"who": "The drovers' post", "text": "SOUTH: THORNWOOD, HEARTHFIELD. EAST: THE PASS, AND A HOT DINNER. NORTH: LEAVE THEM BE."}, {"who": "", "text": "The post's been rubbed smooth on one side, at about the height of a cow."}])
		"ht:stone":
			if stone_set(): toast("They've found it. Best leave them to it.", 2.0); return true
			var f: String = stone_food()
			if f == "": say_lines([{"who": "", "text": "A flat stone with a dish worn in the top. It's been licked smooth. If you'd something from the farm or the hedge you could leave it here."}]); return true
			G.inv_take("crops", f, 1); G.s["lick_day"] = int(G.s.day); Sfx.play("plant"); G.stat_add("offerings")
			for a in fauna: if a.k in ["doe", "buck"] and P.pos.distance_to(a.pos) < 900.0 and not a.st in ["gone", "bolt"]: a.st = "idle"; a.t = 1.0
			toast("You leave the %s on the stone and back away. They'll mind you less today." % G.item_name(f).to_lower(), 3.0)
		"ht:ring":
			if G.flag_get("ht_chest"): toast("Only the lid, and a snail who's moved in.", 1.8); return true
			G.set_flag("ht_chest"); G.inv_add("crops", "amber_shard", 1); G.inv_add("crops", "geode", 2); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "A tin box in the middle of a ring of mushrooms, where nobody sensible would leave one. Two geodes, a bit of amber, and a child's drawing of a white deer. (+2 geodes, +1 amber shard.)"},
				{"who": "", "text": "On the back, in big careful letters: I SAW HIM. NOBODY BELEVES ME. BREE AGE 7."}])
		_: return false
	return true

# the least of what you've got that something would want to eat
func stone_food() -> String:
	var best := ""; var bp := 1e9
	for c in G.s.crops:
		if int(G.s.crops[c]) <= 0 or String(c).contains("*") or String(c).contains("_g"): continue
		var v: float = -1.0
		if G.CROPS.has(c): v = float(G.CROPS[c].sell)
		elif c in ["berry", "hazelnut", "leek", "dandelion", "mushroom", "crabapple", "spiceberry", "winterroot"]: v = float(G.FORAGE[c].sell)
		if v >= 0.0 and v < bp: bp = v; best = c
	return best

func hall_interact(id: String) -> bool:
	if id.begins_with("hh:n:"):
		var k: String = G.NOTE_ORDER[int(id.substr(5))]; var n: Dictionary = G.NOTES[k]
		if G.note_done(k): say_lines([{"who": "", "text": "A little stone %s. It wasn't there before. It's got the expression exactly." % String(n.n).to_lower()}])
		else: say_lines([{"who": "", "text": "An empty niche, with four small clean marks in the dust where something ought to be standing. (Fill all three notes for an animal in your field guide. %d of 9 done.)" % G.kinds_done()}])
		return true
	match id:
		"hh:out": reach_to("hart", Vector2.ZERO, Vector2.DOWN, "down", "hall")
		"hh:straw": say_lines([{"who": "", "text": "Fresh straw. Well, freshish. You put your hand flat on it, and it's warm."}, {"who": "", "text": "You go and stand somewhere else, so whoever it is can have it back."}])
		"hh:basin":
			if int(G.s.get("hall_day", -1)) == int(G.s.day): toast("You've had yours today. The rest's for them.", 2.0); return true
			G.s["hall_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 25.0 + 5.0 * float(G.kinds_done())); Sfx.play("heal"); fx_burst(HT_BASIN, Color("a4e4d4"), 14, 70.0, 50.0)
			toast("Cold enough to make your ears ring. +%d energy, and wild things will let you nearer today." % (25 + 5 * G.kinds_done()), 3.4)
		_: return false
	return true

# ---------------------------------------------------------------- the white hart
# At the two ends of the day he comes to the foot of the steps, and goes round by the mere for a drink, and home. Keep
# behind him: he waits for you, and he looks back. Come up on him too fast and he's off, and he starts again from the steps.
const HART_PATH := [Vector2(1262, 962), Vector2(1030, 990), Vector2(800, 960), Vector2(870, 1070), Vector2(1020, 1130), Vector2(1262, 1110), Vector2(1280, 950), Vector2(1280, 760), Vector2(1280, 522)]
const HART_DRINK := 2
var hart: Dictionary = {}
var hart_cd := 0.0

func hart_hour() -> bool:
	var h: float = float(G.s.time)
	return h >= 17.0 and h < 21.0 or h >= 5.0 and h < 8.0
func hart_due() -> bool: return room == "hart" and hart_hour() and G.flag_get("soft_boots") and (not G.flag_get("hart_followed") or int(G.s.day) % 2 == 0)

func hart_tick(dt: float) -> void:
	if room != "hart": hart = {}; return
	hart_cd -= dt
	if hart.is_empty():
		if hart_cd <= 0.0 and hart_due() and P.pos.distance_to(HART_PATH[0]) > 170.0: hart = {"pos": HART_PATH[0], "i": 0, "st": "look", "al": 0.0, "t": 0.0, "dir": Vector2.DOWN, "k": "hart"}
		return
	var d: float = P.pos.distance_to(hart.pos)
	if hart.st == "off":
		hart.pos += Vector2(hart.dir) * 300.0 * dt; hart.al -= dt * 1.5
		if hart.al <= 0.0: hart = {}; hart_cd = 5.0
		return
	if hart.st == "in":
		hart.al -= dt * 1.1; hart.pos.y -= 26.0 * dt
		if hart.al <= 0.0: hart = {}; hart_cd = 1e9; hart_home()
		return
	hart.al = minf(1.0, float(hart.al) + dt * 0.8); hart.t -= dt
	if not hart_hour() and d > 420.0: hart = {}; hart_cd = 4.0; return
	if mode == "play" and (d < 62.0 or (d < 150.0 and fa_v > 125.0) or (mounted >= 0 and d < 260.0)):
		hart.st = "off"; hart.dir = (Vector2(hart.pos) - P.pos).normalized(); Sfx.play("deer", -6.0)
		if not G.flag_get("hart_followed"): toast("Too close, too quick. He'll come round again.", 2.4)
		return
	if hart.t > 0.0: return
	var to: Vector2 = HART_PATH[mini(int(hart.i) + 1, HART_PATH.size() - 1)]
	if hart.st == "go":
		hart.dir = (to - Vector2(hart.pos)).normalized(); hart.pos = Vector2(hart.pos).move_toward(to, 92.0 * dt)
		if d > 360.0: hart.st = "look"; hart.dir = (P.pos - Vector2(hart.pos)).normalized(); return
		if Vector2(hart.pos).distance_to(to) < 2.0:
			hart.i = int(hart.i) + 1
			if int(hart.i) >= HART_PATH.size() - 1: hart.st = "in"; hart.dir = Vector2.UP; return
			hart.st = "drink" if int(hart.i) == HART_DRINK else "look"; hart.t = 3.2 if hart.st == "drink" else 0.9
			hart.dir = Vector2.LEFT if hart.st == "drink" else (P.pos - Vector2(hart.pos)).normalized()
	elif d < 290.0: hart.st = "go"
	else: hart.st = "look"; hart.dir = (P.pos - Vector2(hart.pos)).normalized()

func hart_home() -> void:
	if G.flag_get("hart_followed"): return
	G.set_flag("hart_followed"); Sfx.play("secret", -3.0); G.save()
	var told: Array = St.refresh()
	say_lines([{"who": "", "text": "He walks up to the ivy, and he doesn't stop, and the ivy lets him by. It swings to again behind him like a curtain."}, {"who": "", "text": "Not quite shut."}], func(): if not told.is_empty(): toast(told[0], 3.4))

func vx_tick(dt: float) -> void:
	super(dt)
	hart_tick(dt)

func find_target() -> Dictionary:
	if room == "hart" and not hart.is_empty() and hart.st == "look" and float(hart.al) > 0.7 and G.note_wanted("hart", "look") and P.pos.distance_to(hart.pos) < 300.0: return {"id": "hh:hart", "pos": hart.pos, "r": 300.0, "label": "The white hart  (looking back)"}
	return super()

func interact(t: Dictionary) -> void:
	if String(t.get("id", "")) == "hh:hart": fa_watch("hart", "look", t.pos); return
	super(t)

# ---------------------------------------------------------------- drawing
func ht_make_trees() -> void:
	for gy in range(0, 52):
		for gx in range(-1, 56):
			var h: float = hash_f(gx + 310, gy + 177)
			var p := Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 14.0, float(gy) * 40.0 + hash_f(gy + 19, gx) * 10.0)
			if ht_d(p) < 24.0 or ht_d(p + Vector2(0, -56)) < -4.0 or ht_d(p + Vector2(0, -110)) < -36.0 or ht_stream(p) < 46.0: continue
			if ((p - HT_MERE) / HT_MERE_R).length() < 1.15: continue
			var sh: float = 0.54 + 0.30 * vnoise(float(gx) / 4.0 + 7.0, float(gy) / 4.0 + 3.0)
			sh = lerpf(sh, 0.94, clampf(1.0 - (ht_d(p) - 24.0) / 70.0, 0.0, 1.0) * 0.7)
			var nm: String = ["cl_pineT", "cl_pineU", "cl_pineM", "cl_pineS"][int(h * 977.0) % 4]
			var sc: float = 0.98 + h * 0.34      # older than Thornwood, and it looks it
			if h > 0.90: nm = "a11_birch"; sc = 1.05
			elif h > 0.72: nm = ["cl_oak1", "cl_oak3", "cl_oak4", "cl_oak2"][int(h * 977.0) % 4]; sc = 0.84 + h * 0.2
			ht_trees.append([p, nm, sc, Color(sh, sh + 0.06, sh + 0.04)])

func vx_draw_zone(f: Font) -> void:
	if room != "hart": super(f); return
	var tms := float(Time.get_ticks_msec()); var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360); var vr := Rect2(o, Vector2(1280, 720)).grow(120.0); var se: int = G.season()
	draw_texture_rect(Art.tex("hart_ground%s.png" % ["", "", "_a", "_w"][se]), Rect2(Vector2.ZERO, HT), false)
	if se != 3:
		for i in 26:                             # light on the mere, and the stream getting on with it
			var a: float = hash_f(i, 3) * TAU; var q: Vector2 = HT_MERE + Vector2(cos(a), sin(a)) * HT_MERE_R * (0.2 + 0.66 * hash_f(i, 5)); var k: float = 0.5 + 0.5 * sin(t * 1.3 + float(i) * 2.1)
			if k > 0.45: draw_rect(Rect2((q + Vector2(sin(t * 0.4 + float(i)) * 8.0, 0)).round(), Vector2(8.0 + 6.0 * k, 2)), Color(0.86, 0.97, 0.94, 0.34 * k))
		for i in 34:
			var k: float = fposmod(hash_f(i, 9) + t * 0.05, 1.0) * float(HT_STREAM.size() - 1); var j: int = int(k); var q: Vector2 = Vector2(HT_STREAM[j]).lerp(HT_STREAM[mini(j + 1, HT_STREAM.size() - 1)], k - float(j)) + Vector2((hash_f(i, 11) - 0.5) * 30.0, 0)
			if vr.has_point(q) and not HT_BRIDGE.grow(6).has_point(q) and ((q - HT_MERE) / HT_MERE_R).length() > 1.0: draw_rect(Rect2(q.round(), Vector2(2, 8)), Color(0.88, 0.97, 0.96, 0.40))
		for q in [Vector2(330, 900), Vector2(600, 800), Vector2(560, 910)]: Art.piece(self, "a13_pad%d" % (int(q.x) % 2), q, 0.9)
	draw_wild_room()
	if ht_trees.is_empty(): ht_make_trees()
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.grow(260).has_point(at): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for q in ht_trees: if Rect2(o - Vector2(100, 10), Vector2(1480, 990)).has_point(q[0]): ds.append({"y": Vector2(q[0]).y, "k": "p", "nm": q[1], "p": q[0], "sc": q[2], "mod": q[3]})
	add.call("ht_wall", Vector2(1280, 500), 1.0); ds.append({"y": 501.0, "k": "p", "nm": "ht_ivyo" if G.flag_get("hart_followed") else "ht_ivy", "p": Vector2(1280 + (sin(t * 0.9) * 1.0 if se != 3 else 0.0), 500), "sc": 1.0, "mod": Color.WHITE})
	for c in HT_COLS: add.call("ht_col%d" % int(c[1]), c[0], 1.0)
	for c in HT_DRUMS: add.call("ht_drum", c, 1.0)
	for c in HT_STATS: add.call("ht_hart", c, 1.0)
	for c in HT_LOGS: add.call(c[1], c[0], c[2])
	add.call("ht_stone", HT_STONE, 1.0)
	if stone_set(): ds.append({"y": HT_STONE.y + 1.0, "k": "f", "f": func(): for i in 3: draw_circle(HT_STONE + Vector2(-10 + i * 10, -34 + (i % 2) * 4), 4.0, [Color("d8903c"), Color("b8c850"), Color("d85a4a")][i])})
	add.call("a13_post", Vector2(1390, 1290), 1.0); add.call("a11_sign", HT_SOUTH + Vector2(-74, -40), 1.2); add.call("a11_sign", HT_EAST + Vector2(-60, -44), 1.2)
	for q in [Vector2(210, 830), Vector2(250, 930), Vector2(700, 760)]: add.call("a13_reedL", q, 0.8)
	add.call("a13_reedS", Vector2(390, 1000), 1.0); add.call("a13_reedS", Vector2(640, 960), 0.9)
	if vr.has_point(HT_RING): Art.piece(self, "a11_ring", HT_RING + Vector2(20, 40), 2.6)
	add.call("cr_chest", HT_CHEST, 1.1)
	for i in HT_FERN.size():
		var fr: Array = HT_FERN[i]
		if not vr.has_point(fr[0]): continue
		for j in 11:
			var a: float = float(j) * 2.4; var q: Vector2 = Vector2(fr[0]) + Vector2(cos(a), sin(a)) * Vector2(fr[1]) * sqrt((float(j) + 0.5) / 11.0) + Vector2(0, 14)
			add.call("a11_fern" if j % 3 else "a11_fern2", q, 1.15 + 0.3 * hash_f(i, j), [Color.WHITE, Color.WHITE, Color(1.25, 0.86, 0.48), Color(0.86, 0.72, 0.60)][se])
	if not hart.is_empty(): ds.append({"y": hart.pos.y, "k": "f", "f": draw_hart.bind(tms)})
	draw_zone_sorted(ds, f, tms)
	if fa_cover() and mounted < 0: Art.otext(self, f, P.pos + Vector2(-26, -66), "Hidden", 13, Color(0.80, 1.0, 0.72, 0.85))
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	if not hart.is_empty(): halo(Vector2(hart.pos) + Vector2(0, -30), 70.0, Color(0.80, 0.88, 1.0), 0.34 * float(hart.al))
	if G.flag_get("hart_followed"): halo(HT_DOOR + Vector2(0, -60), 60.0, Color(0.70, 0.95, 0.80), 0.10 + 0.14 * night_k())
	var dk: float = night_k()
	if se != 3:
		for i in 30:
			var b := Vector2(fposmod(hash_f(i, 3) * HT.x + sin(tms / 3300.0 + float(i)) * 40.0, HT.x), fposmod(hash_f(i, 8) * HT.y + cos(tms / 4000.0 + float(i) * 1.7) * 30.0, HT.y))
			if vr.has_point(b): draw_rect(Rect2(b.round(), Vector2(3, 3)), Color(1.0, 0.95, 0.55, (0.10 + 0.40 * (0.5 + 0.5 * sin(tms / 600.0 + float(i) * 2.3))) * (0.35 + dk)))

func draw_hart(tms: float) -> void:
	var st: String = {"go": "walk", "in": "walk", "off": "run", "drink": "eat"}.get(hart.st, "idle")
	draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(1.0, 0.4), 0.0, hart.pos)); draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.18 * float(hart.al))); draw_set_transform_matrix(Art.base_xf)
	Art.wild(self, "wl_hart", Vector2(hart.pos) + Vector2(0, 3), hart.dir, st, tms, 2.4, Color(1, 1, 1, clampf(float(hart.al), 0.0, 1.0)))

func vx_draw_back() -> void:
	if room != "harthall": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	cave_back("hart")
	for i in 9:                                  # the ones you've watched all the way through, in stone
		var k: String = G.NOTE_ORDER[i]
		if G.note_done(k):
			draw_rect(Rect2(304 + i * 84 - 16, 254, 32, 5), Color(0, 0, 0, 0.35))
			draw_texture_rect_region(Art.tex("wl_stone.png"), Rect2(304 + i * 84 - 32, 194, 64, 64), Rect2(i * 32, 0, 32, 32))
	for i in 3:
		var pr: float = fposmod(t * 14.0 + float(i) * 22.0, 66.0)
		draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(1.0, 0.45), 0.0, HT_BASIN)); draw_arc(Vector2.ZERO, 8.0 + pr, 0, TAU, 26, Color(0.90, 1.0, 0.96, 0.30 * (1.0 - pr / 66.0)), 2.0); draw_set_transform_matrix(Art.base_xf)
	for i in 14: draw_rect(Rect2(Vector2(560.0 + hash_f(i, 2) * 170.0 + sin(t * 0.5 + float(i)) * 14.0, 200.0 + fposmod(hash_f(i, 5) * 240.0 + t * 9.0, 240.0)).round(), Vector2(2, 2)), Color(1.0, 0.98, 0.80, 0.30))
