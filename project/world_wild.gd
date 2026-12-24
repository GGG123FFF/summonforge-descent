extends "res://world_temple.gd"
# ---------------------------------------------------------------- wild things (v2.9)
# Deer, hares, foxes, crows, frogs, gulls and a turtle, wherever you'd expect one. Each belongs to a HOME: a place, a kind,
# how many, and how far they stray. Homes near you are filled, homes far off are emptied, so there are never many at once.
# What one's doing is `st`, and it's the same word the field guide (g.gd NOTES) uses:
#     walk idle eat sleep call   what they get up to when nobody's bothering them
#     alert                      heard you: stands and stares. Stand still and it'll settle, come on and it'll
#     bolt                       go, and take the rest of the herd with it. Into the trees, the water or the air
#     stalk run freeze           a fox after a hare, the last few feet of it, and the hare afterwards
#     gone                       out of sight; `t` runs down and one comes back, never where you can see it arrive
# How near you can get is `fa_near()`: standing still or creeping (hold block) helps, so does long grass, and Bree's boots.
const BEASTS := {
	"doe": {"sh": "wl_doe", "sc": 2.0, "walk": 30.0, "run": 285.0, "see": 250.0, "on": [[4.5, 10.5], [15.5, 22.0]], "do": ["eat", "eat", "eat", "idle", "walk"], "off": "sleep"},
	"buck": {"sh": "wl_buck", "sc": 2.0, "walk": 28.0, "run": 275.0, "see": 240.0, "on": [[4.5, 10.5], [15.5, 22.0]], "do": ["eat", "eat", "idle", "walk", "call"], "off": "sleep"},
	"hare": {"sh": "wl_hare", "sc": 1.6, "walk": 52.0, "run": 310.0, "see": 190.0, "on": [[4.0, 12.0], [14.5, 23.0]], "do": ["eat", "eat", "call", "walk", "idle"], "off": "gone"},
	"fox": {"sh": "wl_fox", "sc": 1.8, "walk": 44.0, "run": 270.0, "see": 215.0, "on": [[16.5, 26.0], [2.0, 7.5]], "do": ["walk", "walk", "idle", "walk"], "off": "sleep"},
	"snowfox": {"sh": "wl_snowfox", "sc": 1.8, "walk": 44.0, "run": 270.0, "see": 205.0, "on": [[5.0, 12.0], [15.0, 26.0]], "do": ["walk", "walk", "idle", "idle"], "off": "sleep"},
	"crow": {"sh": "wl_crow", "sc": 1.8, "walk": 24.0, "run": 210.0, "see": 150.0, "on": [[5.5, 20.0]], "do": ["eat", "eat", "idle", "walk", "call"], "off": "gone", "air": true},
	"gull": {"sh": "wl_gull", "sc": 2.0, "walk": 30.0, "run": 200.0, "see": 120.0, "on": [[5.5, 21.0]], "do": ["walk", "walk", "eat", "idle", "call"], "off": "gone", "air": true},
	"frog": {"sh": "wl_frog", "sc": 1.4, "walk": 26.0, "run": 130.0, "see": 92.0, "on": [[0.0, 26.0]], "do": ["idle", "idle", "walk", "call"], "off": "gone", "wet": true, "warm": true},
	"turtle": {"sh": "wl_turtle", "sc": 1.4, "walk": 9.0, "run": 9.0, "see": 80.0, "on": [[8.0, 19.5]], "do": ["idle", "idle", "walk"], "off": "gone", "wet": true, "warm": true}}
# [place, kind, how many, where, how far they stray, a flag they wait for, winter only]
const HOMES := [["", "hare", 2, Vector2(330, 1500), Vector2(200, 120)], ["", "hare", 2, Vector2(2520, 1560), Vector2(200, 130)], ["", "crow", 3, Vector2(1500, 1500), Vector2(260, 130)], ["", "fox", 1, Vector2(2560, 900), Vector2(170, 180)], ["", "doe", 3, Vector2(4110, 1330), Vector2(230, 140)], ["", "hare", 3, Vector2(3020, 1000), Vector2(180, 200)], ["", "crow", 2, Vector2(3640, 1560), Vector2(150, 80)], ["", "frog", 3, Vector2(3400, 1240), Vector2(140, 200)],
	["", "hare", 2, Vector2(6252, 1330), Vector2(170, 90)], ["", "frog", 3, Vector2(7446, 1555), Vector2(300, 110)], ["", "crow", 3, Vector2(7446, 1650), Vector2(280, 40)], ["", "buck", 1, Vector2(7060, 1560), Vector2(90, 90)],
	["", "crow", 2, Vector2(1700, 3000), Vector2(220, 160)], ["", "crow", 2, Vector2(2000, 4290), Vector2(260, 40)], ["", "hare", 1, Vector2(2850, 4180), Vector2(160, 90)], ["", "doe", 3, Vector2(4061, 2760), Vector2(240, 150)], ["", "hare", 2, Vector2(4500, 2500), Vector2(220, 160)], ["", "frog", 3, POND, Vector2(150, 140)], ["", "gull", 4, Vector2(3700, 4230), Vector2(320, 110)],
	["thorn", "doe", 2, Vector2(1130, 1420), Vector2(180, 90)], ["thorn", "buck", 1, Vector2(760, 820), Vector2(260, 130)], ["thorn", "hare", 2, Vector2(1240, 610), Vector2(130, 70)], ["thorn", "frog", 2, Vector2(380, 1040), Vector2(200, 130)],
	["glade", "doe", 1, Vector2(520, 420), Vector2(180, 120)], ["glade", "hare", 1, Vector2(800, 470), Vector2(160, 90)], ["pasture", "hare", 2, Vector2(560, 480), Vector2(240, 110)], ["orchard", "crow", 2, Vector2(640, 430), Vector2(240, 130)],
	["fen", "frog", 4, Vector2(1500, 900), Vector2(240, 150)], ["fen", "frog", 3, Vector2(960, 1180), Vector2(260, 160)], ["fen", "turtle", 1, Vector2(1950, 1290), Vector2(220, 130)], ["fen", "crow", 2, Vector2(880, 640), Vector2(170, 80)], ["fen", "hare", 1, Vector2(420, 540), Vector2(130, 70)], ["cove", "gull", 4, Vector2(700, 420), Vector2(480, 110)], ["isle", "gull", 2, Vector2(640, 470), Vector2(200, 90)],
	["ridge", "snowfox", 1, Vector2(900, 900), Vector2(420, 110)], ["ridge", "snowfox", 1, Vector2(2350, 900), Vector2(320, 110)], ["quarry", "crow", 2, Vector2(1500, 860), Vector2(320, 70)], ["pass", "crow", 2, Vector2(420, 1500), Vector2(240, 90)],
	["hart", "doe", 4, Vector2(2050, 800), Vector2(260, 150)], ["hart", "buck", 1, Vector2(2100, 720), Vector2(200, 120)], ["hart", "doe", 2, Vector2(1030, 1070), Vector2(150, 70)], ["hart", "hare", 4, Vector2(1800, 1640), Vector2(230, 90)],
	["hart", "fox", 1, Vector2(1760, 1620), Vector2(260, 100)], ["hart", "hare", 1, Vector2(2330, 440), Vector2(110, 60)], ["hart", "snowfox", 1, Vector2(2060, 860), Vector2(260, 140), "", true], ["hart", "crow", 3, Vector2(1360, 1360), Vector2(240, 80)],
	["hart", "frog", 4, Vector2(470, 860), Vector2(330, 200)], ["hart", "turtle", 1, Vector2(480, 900), Vector2(320, 180)], ["hart", "crow", 2, Vector2(620, 1650), Vector2(130, 70)]]
const FA_WET := []                       # pools cast_water doesn't know: frogs may sit anywhere there
var fauna: Array = []
var homes: Array = HOMES.duplicate()          # HOMES, and after them any that go with a feeding table on the farm
var fa_tabs := 0
var fa_place := "~"
var fa_look := 0.0
var fa_last := Vector2.ZERO
var fa_v := 0.0                               # how fast you're going, smoothed
var fa_call := 4.0

func fa_on(k: String) -> bool:
	if bool(BEASTS[k].get("warm", false)) and G.season() == 3: return false
	if bool(BEASTS[k].get("air", false)) and int(G.s.wx) == 2: return false
	var h: float = float(G.s.time)
	if h < 2.0: h += 24.0
	for w in BEASTS[k].on: if h >= float(w[0]) and h < float(w[1]): return true
	return false

func fa_solid(p: Vector2) -> bool: return blocked(p) if room == "" else room_blocked(p)
func fa_vis() -> Rect2: return Rect2(cam.position - Vector2(640, 360), Vector2(1280, 720)) if room == "" or ZONES.has(room) or room == "pass" else Rect2(0, 0, 1280, 720)
func fa_big() -> bool: return room == "" or ZONES.has(room) or room == "pass"
func fa_cover() -> bool: return false         # world_hart.gd: you're standing in long grass
func fa_calm(_k: String) -> float: return 1.0 # and whether they've had something off the stone
func creeping() -> bool: return Input.is_action_pressed("block") and mounted < 0 and not flying

func mount_mult() -> float:
	return super() * (0.5 if creeping() and room != "" and (OUT_ROOMS.has(room) or ZONES.has(room) or room == "pass") else 1.0)

# how close you can be before this one minds
func fa_near(a: Dictionary) -> float:
	var k: float = 0.36 if fa_v < 12.0 else (0.56 if fa_v < 125.0 else 1.0)
	if mounted >= 0: k *= 1.25
	if String(a.st) == "sleep": k *= 0.75
	if fa_cover(): k *= 0.35
	return maxf(float(BEASTS[a.k].see) * k * G.soft_foot() * fa_calm(a.k), 34.0)

func fa_spot(h: Array, seen_ok: bool) -> Vector2:
	var vis: Rect2 = fa_vis().grow(50)
	for i in 18:
		var r := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf())
		var p: Vector2 = Vector2(h[3]) + r * Vector2(h[4])
		if P.pos.distance_to(p) < 230.0 or (not seen_ok and vis.has_point(p)): continue
		if fa_solid(p) or fa_solid(p + Vector2(16, 0)) or fa_solid(p + Vector2(-16, 0)) or fa_solid(p + Vector2(0, -14)): continue
		if bool(BEASTS[h[1]].get("wet", false)) and not room in FA_WET and fa_water(p, 62.0) == Vector2.INF: continue
		return p
	return Vector2.INF

func fa_water(p: Vector2, r: float) -> Vector2:
	for q in [r * 0.6, r]:
		for k in 8: if cast_water(p + Vector2.from_angle(float(k) * TAU / 8.0) * q): return p + Vector2.from_angle(float(k) * TAU / 8.0) * q
	return Vector2.INF

func fa_fill(i: int, seen_ok: bool) -> void:
	var h: Array = homes[i]
	for n in int(h[2]):
		var a := {"k": h[1], "home": i, "pos": Vector2(h[3]), "st": "gone", "t": 0.0, "dir": Vector2.RIGHT if rng.randf() < 0.5 else Vector2.LEFT, "z": 0.0, "al": 1.0, "ph": rng.randf() * 9000.0, "to": Vector2.INF, "by": "", "c": 0.0, "sh": String(BEASTS[h[1]].sh) + ("b" if h[1] == "hare" and n % 3 == 1 else "")}
		var p: Vector2 = fa_spot(h, seen_ok) if fa_on(h[1]) or String(BEASTS[h[1]].off) == "sleep" else Vector2.INF
		if p != Vector2.INF: a.pos = p; fa_settle(a)
		else: a.t = rng.randf_range(6.0, 20.0)
		fauna.append(a)

func fa_enter() -> void:
	fa_place = room; fauna = []; fa_last = P.pos; fa_v = 0.0; fa_look = 0.0
	fa_homes(true)

# a feeding table on the farm has its own regulars: hares and crows, and a doe if it's early or late. The first three count
func fa_tables() -> void:
	var at: Array = []
	for dc in G.s.decor: if String(dc.k) == "feeder" and at.size() < 3: at.append(Vector2(dc.x, dc.y))
	var k: int = hash(at)
	if k == fa_tabs: return
	fa_tabs = k; homes = HOMES.duplicate(); fauna = fauna.filter(func(a): return int(a.home) < HOMES.size())
	for p in at: homes.append_array([["", "hare", 2, p + Vector2(0, 30), Vector2(110, 60)], ["", "crow", 1, p + Vector2(0, 40), Vector2(90, 50)], ["", "doe", 1, p + Vector2(0, 50), Vector2(130, 70)]])

func fa_homes(fresh: bool) -> void:
	if room == "": fa_tables()
	for i in homes.size():
		var h: Array = homes[i]
		if String(h[0]) != room: continue
		if h.size() > 6 and G.season() != 3: continue
		var d: float = P.pos.distance_to(h[3])
		var have: bool = fauna.any(func(a): return int(a.home) == i)
		if room != "" or d < 1150.0:
			if not have: fa_fill(i, fresh or not fa_big())
		elif have and d > 1500.0: fauna = fauna.filter(func(a): return int(a.home) != i)

# settle down to something
func fa_settle(a: Dictionary) -> void:
	var w: Dictionary = BEASTS[a.k]
	a.z = 0.0; a.al = 1.0; a.by = ""; a.to = Vector2.INF
	if not fa_on(a.k):
		if String(w.off) == "sleep": a.st = "sleep"; a.t = rng.randf_range(20.0, 40.0)
		else: a.st = "leave"; a.t = 6.0; fa_aim(a)
		return
	a.st = String(w.do[rng.randi() % w.do.size()]); a.t = rng.randf_range(2.5, 6.5)
	if a.st == "call": a.t = 2.4; fa_say(a)
	if String(a.k) == "fox":
		for b in fauna:
			if String(b.k) == "hare" and not String(b.st) in ["gone", "bolt", "leave"] and Vector2(b.pos).distance_to(a.pos) < 360.0: a.st = "stalk"; a.prey = b; a.t = 14.0; return
	if a.st == "walk": fa_aim(a)
	elif rng.randf() < 0.4: a.dir = Vector2(-signf(a.dir.x) if a.dir.x != 0.0 else 1.0, 0.0)

func fa_aim(a: Dictionary) -> void:
	var h: Array = homes[a.home]
	for i in 6:
		var p: Vector2 = Vector2(a.pos) + Vector2.from_angle(rng.randf() * TAU) * Vector2(rng.randf_range(50.0, 130.0), rng.randf_range(20.0, 70.0))
		if absf(p.x - h[3].x) > h[4].x * 1.15 or absf(p.y - h[3].y) > h[4].y * 1.15: p = Vector2(a.pos).lerp(h[3], 0.4)
		if not fa_solid(p) and (not bool(BEASTS[a.k].get("wet", false)) or not cast_water(p)): a.to = p; return
	a.st = "idle"

func fa_say(a: Dictionary) -> void:
	var s: String = String({"crow": "crow", "gull": "gull", "frog": "frog", "buck": "deer"}.get(a.k, ""))
	if s == "" or fa_call > 0.0 or P.pos.distance_to(a.pos) > 520.0: return
	fa_call = 3.0; Sfx.play(s, -5.0 - P.pos.distance_to(a.pos) / 40.0, 0.10)

# off it goes; `from` is what it's running from, `by` is who
func fa_bolt(a: Dictionary, from: Vector2, by: String = "you") -> void:
	if String(a.st) in ["gone", "bolt"]: return
	var d: Vector2 = Vector2(a.pos) - from
	a.st = "bolt"; a.by = by; a.t = 0.0; a.dir = (d.normalized() if d.length() > 1.0 else Vector2.RIGHT).rotated(rng.randf_range(-0.35, 0.35)); a.to = Vector2.INF
	if String(a.k) == "turtle": a.st = "sleep"; a.t = rng.randf_range(5.0, 8.0); a.by = "shut"; return
	if String(a.k) == "frog": a.to = fa_water(a.pos, 70.0)
	if String(a.k) in ["crow", "gull"]: fa_say(a); a.dir = Vector2(signf(a.dir.x) if absf(a.dir.x) > 0.1 else 1.0, -0.42).normalized()
	if String(a.k) in ["doe", "buck"]: Sfx.play("deer", -10.0, 0.10)
	if by == "herd": return
	for b in fauna: if b != a and int(b.home) == int(a.home) and Vector2(b.pos).distance_to(a.pos) < 280.0 and not String(b.k) in ["frog", "turtle"]: b.c = rng.randf_range(0.08, 0.45); b.to = from

func fa_step(a: Dictionary, dt: float) -> void:
	var w: Dictionary = BEASTS[a.k]
	a.t -= dt
	if a.st == "gone":
		if a.t > 0.0: return
		var p: Vector2 = fa_spot(homes[a.home], not fa_big()) if fa_on(a.k) or String(w.off) == "sleep" else Vector2.INF
		if p == Vector2.INF: a.t = rng.randf_range(5.0, 12.0); return
		a.pos = p; fa_settle(a)
		if not fa_big(): a.al = 0.0
		if bool(w.get("air", false)): a.st = "land"; a.z = 230.0; a.pos = p + Vector2(-260.0 * a.dir.x, 0); a.to = p; a.al = 1.0
		return
	if a.al < 1.0 and a.st != "bolt" and a.st != "leave": a.al = minf(1.0, a.al + dt * 1.6)
	if float(a.c) > 0.0:                      # somebody else in the herd's gone
		a.c -= dt
		if float(a.c) <= 0.0: fa_bolt(a, a.to if a.to != Vector2.INF else P.pos, "herd"); return
	var d: float = P.pos.distance_to(a.pos)
	match String(a.st):
		"land":
			a.pos = Vector2(a.pos).move_toward(a.to, 200.0 * dt); a.z = maxf(0.0, Vector2(a.pos).distance_to(a.to) * 0.88)
			if Vector2(a.pos).distance_to(a.to) < 2.0: fa_settle(a)
			return
		"bolt": fa_flee(a, dt, w); return
		"leave":
			a.al = maxf(0.0, a.al - dt * 0.7)
			if a.to != Vector2.INF: fa_go(a, float(w.walk) * 1.6, dt)
			if a.al <= 0.0: a.st = "gone"; a.t = rng.randf_range(10.0, 20.0)
			return
		"alert":
			a.dir = (P.pos - Vector2(a.pos)).normalized()
			if d < fa_near(a) * 0.8 or (d < fa_near(a) and a.t <= 0.0): fa_bolt(a, P.pos)
			elif a.t <= -1.4:
				fa_settle(a)
				if a.st == "sleep": a.st = "idle"; a.t = 3.0
			return
	if String(a.by) != "shut" and mode == "play" and d < fa_near(a):
		if String(a.k) in ["frog", "turtle", "crow", "gull"] or d < fa_near(a) * 0.55: fa_bolt(a, P.pos)
		else: a.st = "alert"; a.t = 1.1
		return
	match String(a.st):
		"walk":
			if a.to == Vector2.INF or not fa_go(a, float(w.walk), dt):
				fa_settle(a)
				if a.st == "walk": a.st = "idle"
		"stalk":
			var b: Dictionary = a.prey
			if String(b.st) in ["gone", "bolt"] or a.t <= 0.0: a.st = "idle"; a.t = 3.0; a.erase("prey"); return
			var q: Vector2 = Vector2(b.pos) - Vector2(a.pos); a.dir = q.normalized()
			if q.length() < 88.0: a.st = "run"; a.t = 0.55; fa_bolt(b, a.pos, "fox")
			else:
				a.to = b.pos
				if not fa_go(a, 32.0, dt): a.st = "idle"; a.t = 3.0; a.erase("prey")
			return
		"run":
			a.to = Vector2(a.pos) + a.dir * 40.0
			if not fa_go(a, 230.0, dt) or a.t <= 0.0: a.st = "idle"; a.t = 5.0; a.erase("prey")
			return
	if a.t <= 0.0:
		if a.by == "shut" and d < 90.0: a.t = 2.0; return
		fa_settle(a)

# a step towards `to`; false if something's in the way, or it's there
func fa_go(a: Dictionary, v: float, dt: float) -> bool:
	var q: Vector2 = Vector2(a.to) - Vector2(a.pos)
	if q.length() < 4.0: return false
	a.dir = q.normalized()
	var np: Vector2 = Vector2(a.pos) + a.dir * v * dt
	if fa_solid(np + a.dir * 10.0): return false
	a.pos = np; return true

func fa_flee(a: Dictionary, dt: float, w: Dictionary) -> void:
	var run: float = float(w.run)
	if bool(w.get("air", false)):
		a.z += dt * lerpf(60.0, 190.0, clampf(-a.t, 0.0, 1.0)); a.pos += a.dir * run * dt * Vector2(1.0, 0.3)
		if a.t < -3.2 or a.z > 420.0: a.st = "gone"; a.t = rng.randf_range(14.0, 30.0)
		return
	if String(a.k) == "frog":
		if a.to != Vector2.INF:
			a.dir = (Vector2(a.to) - Vector2(a.pos)).normalized(); a.pos = Vector2(a.pos).move_toward(a.to, run * dt)
			if Vector2(a.pos).distance_to(a.to) < 3.0:
				a.st = "gone"; a.t = rng.randf_range(9.0, 18.0); Sfx.play("splash", -16.0, 0.2); fx_burst(a.pos, Color("cfeaf2"), 6, 40.0, 40.0)
			return
		if a.t < -1.3:
			a.al = maxf(0.0, a.al - dt * 3.0)
			if a.al <= 0.0: a.st = "gone"; a.t = 12.0
			return
	var ok := false
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var dr: Vector2 = Vector2(a.dir).rotated(turn)
		if not fa_solid(Vector2(a.pos) + dr * 34.0) and not fa_solid(Vector2(a.pos) + dr * 16.0): a.dir = dr; ok = true; break
	a.pos += a.dir * run * dt * (1.0 if ok else 0.8)
	if not ok or a.al < 1.0:                  # in among the trees
		a.al -= dt * 3.6
		if a.al <= 0.0: a.st = "gone"; a.t = rng.randf_range(16.0, 34.0); a.al = 1.0
		return
	if a.by == "fox" and a.t < -1.0: a.st = "freeze"; a.t = 6.0; a.by = ""; return
	if a.t < -1.1 and P.pos.distance_to(a.pos) > float(w.see) * 1.5: a.st = "alert"; a.t = 0.6; a.by = ""

func vx_tick(dt: float) -> void:
	super(dt)
	fa_tick(dt)

func fa_tick(dt: float) -> void:
	if shot.begins_with("atlas"): return
	if room != fa_place or P.pos.distance_to(fa_last) > 400.0: fa_enter()
	if dt > 0.0: fa_v = lerpf(fa_v, P.pos.distance_to(fa_last) / dt, clampf(dt * 9.0, 0.0, 1.0))
	fa_last = P.pos; fa_call -= dt; fa_look -= dt
	if fa_look <= 0.0: fa_look = 0.6; fa_homes(false)
	for a in fauna: fa_step(a, dt)

# ---------------------------------------------------------------- taking a note
func fa_note(a: Dictionary) -> String:
	if float(a.al) < 0.7 or float(a.z) > 0.0: return ""
	var st: String = String(a.st)
	return st if G.note_wanted(a.k, st) else ""

func find_target() -> Dictionary:
	var t: Dictionary = super()
	if not t.is_empty() or fauna.is_empty(): return t
	var bd := 216.0
	for i in fauna.size():
		var a: Dictionary = fauna[i]; var d: float = P.pos.distance_to(a.pos)
		if d < bd and fa_note(a) != "": bd = d; t = {"id": "fa:%d" % i, "pos": a.pos, "r": 216.0, "label": "Watch the %s  (%s)" % [String(G.NOTES[a.k].n).to_lower(), G.NOTES[a.k].st[a.st][0]]}
	return t

func interact(t: Dictionary) -> void:
	if not String(t.get("id", "")).begins_with("fa:"): super(t); return
	var i: int = int(String(t.id).substr(3))
	if i < fauna.size(): fa_watch(fauna[i].k, fa_note(fauna[i]), fauna[i].pos)

func fa_watch(k: String, st: String, at: Vector2) -> void:
	if st == "" or not G.note_add(k, st): toast("Gone. It does that.", 1.4); return
	P.face = (at - P.pos).normalized(); Sfx.play("success", -8.0)
	var n: Dictionary = G.NOTES[k]
	var l: Array = [{"who": "%s, %s" % [n.n, n.st[st][0]], "text": n.st[st][1]}]
	if G.note_done(k) and k != "hart": l.append({"who": "", "text": "That's everything there is to know about the %s. Nearly." % String(n.n).to_lower()})
	if G.kinds_done() >= 9 and not G.flag_get("guide_full"):
		G.set_flag("guide_full"); G.s.bonus_en = int(G.s.get("bonus_en", 0)) + 5; G.add_friend("bree", 20); G.add_friend("wren", 10)
		l.append({"who": "", "text": "And that's all nine. You read the whole notebook through, from the first page, sitting very still, and something comes and sits down next to you to see what you're looking at. (+5 energy, for good.)"})
	var told: Array = St.refresh()
	say_lines(l, func(): toast(told[0] if not told.is_empty() else "Field guide: %d of %d" % [G.notes_n(), G.notes_total()], 3.0))
	G.save()

# ---------------------------------------------------------------- drawing
const FA_ANIM := {"walk": "walk", "leave": "walk", "stalk": "walk", "idle": "idle", "alert": "idle", "eat": "eat", "freeze": "eat", "sleep": "sleep", "call": "call", "run": "run", "bolt": "run", "land": "run"}
func draw_wild_one(a: Dictionary) -> void:
	var tms := float(Time.get_ticks_msec()) + float(a.ph)
	var p: Vector2 = a.pos; var w: Dictionary = BEASTS[a.k]
	var sz: float = float(Art.an_info.get(a.sh, {"fw": 32}).fw) * float(w.sc)
	draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(1.0, 0.4), 0.0, p))
	draw_circle(Vector2.ZERO, sz * 0.24, Color(0, 0, 0, 0.20 * float(a.al) * clampf(1.0 - float(a.z) / 260.0, 0.25, 1.0))); draw_set_transform_matrix(Art.base_xf)
	Art.wild(self, a.sh, p + Vector2(0, 3.0 - float(a.z)), a.dir, FA_ANIM.get(a.st, "idle"), tms, float(w.sc), Color(1, 1, 1, float(a.al)))
	var top: Vector2 = p + Vector2(0, -sz * (0.44 if a.k in ["crow", "turtle"] else (0.56 if a.st in ["eat", "sleep", "freeze"] else 0.80)) - float(a.z))
	if a.st == "alert":
		draw_rect(Rect2(top + Vector2(-3, -13), Vector2(6, 13)), Color("2a1c10")); draw_rect(Rect2(top + Vector2(-1, -11), Vector2(2, 6)), Color("ffe08a")); draw_rect(Rect2(top + Vector2(-1, -3), Vector2(2, 2)), Color("ffe08a"))
	elif fa_note(a) != "" and P.pos.distance_to(p) < 420.0:      # a page, for something you haven't written down
		var o: Vector2 = (top + Vector2(-6, -15.0 + roundf(sin(tms / 420.0)) * 2.0)).round()
		draw_rect(Rect2(o, Vector2(12, 14)), Color("2a1c10")); draw_rect(Rect2(o + Vector2(2, 2), Vector2(8, 10)), Color("f4e8c8"))
		for li in 3: draw_rect(Rect2(o + Vector2(4, 4 + li * 3), Vector2(4 if li < 2 else 2, 1)), Color("8a7450"))

func fauna_ds(ds: Array) -> void:
	var vr: Rect2 = fa_vis().grow(90)
	for a in fauna: if a.st != "gone" and vr.has_point(Vector2(a.pos) - Vector2(0, a.z)): ds.append({"y": a.pos.y, "k": "f", "f": draw_wild_one.bind(a)})

func lx_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	for a in fauna: if a.st != "gone" and vis.grow(90).has_point(Vector2(a.pos) - Vector2(0, a.z)): ds.append({"y": a.pos.y, "k": "lx", "t": "wild", "a": a})
func lx_draw_ds(d: Dictionary, f: Font) -> void:
	if String(d.get("t", "")) == "wild": draw_wild_one(d.a); return
	super(d, f)
func vx_room_ds(ds: Array) -> void:
	super(ds)
	for a in fauna: if a.st != "gone": ds.append({"y": a.pos.y, "k": "vx", "t": "wild", "a": a})
func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("t", "")) == "wild": draw_wild_one(e.a); return
	super(e, f, tms)
func draw_zone_sorted(ds: Array, f: Font, tms: float) -> void:
	fauna_ds(ds)
	super(ds, f, tms)

# ---------------------------------------------------------------- the guide, in the Journal's books
func vx_books(books: Array) -> void:
	super(books)
	var c: Array = []
	for k in G.NOTE_ORDER:
		var n: Dictionary = G.NOTES[k]; var got_n: int = (G.notes().get(k, []) as Array).size()
		var lines: Array = []
		for st in n.st: lines.append(("%s: %s" % [String(n.st[st][0]).left(1).to_upper() + String(n.st[st][0]).substr(1), n.st[st][1]]) if G.note_has(k, st) else "Still to see: %s." % (String(n.st[st][0]) if got_n > 0 else "?"))
		if got_n == 0: lines = ["Not seen yet. %s." % n.where]
		c.append({"n": n.n if got_n > 0 else "???", "c": -1, "animal": "wl_" + String(k), "asc": 2.6 if k in ["hare", "frog", "gull"] else 1.6, "dim": got_n == 0, "long": true, "lines": lines})
	books.append({"head": "Field guide  (%d/%d)" % [G.notes_n(), G.notes_total()], "cells": c})
