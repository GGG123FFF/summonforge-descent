extends "res://world_pass.gd"
# ---------------------------------------------------------------- the Lost Temple (v2.3)
# tools/bake_temple.py bakes the ground (a picture a season), the forecourt on the farm's side, the ruins and the hall's
# inside. The shapes below have to stay in step with it. The four circles, their pillars and their puzzles are still in
# world_core.gd; the drowned stair is in world_reach.gd.
#     Outside   a forecourt off the east lane: two keepers, a wall with a light in it for every circle that's awake
#     Inside    circles in the corners, each with a channel cut to the altar in the middle. Wake one and it runs with light
#               the Hall of Totems at the top of the steps, the drowned stair at the foot, the keepers' court at the far end

const TM_AT := Vector2(2824, 300)          # where the ground picture goes
const TM_GATE_AT := Vector2(2548, 620)
const COURT := Rect2(2556, 636, 268, 262)  # the forecourt: nothing of yours can be built on it
const TM_ALTAR := Vector2(3618, 836)
const TM_HALL := Vector2(3618, 452)
const TM_HALL_DOOR := Vector2(3618, 474)
const TM_KEEP := Vector2(4308, 812)
const TM_DISCS := Vector2(2664, 683)       # the first light in the forecourt wall; 26 apart
const TM_PIECES := [["tm_keep0", Vector2(3438, 528)], ["tm_keep2", Vector2(3798, 528)], ["tm_keep1", TM_KEEP],
	["tm_pil0", Vector2(2960, 668)], ["tm_pil1", Vector2(2956, 1060)], ["tm_pil2", Vector2(3506, 676)], ["tm_pil4", Vector2(3736, 690)], ["tm_pil3", Vector2(4192, 652)],
	["tm_pil1", Vector2(4170, 1000)], ["tm_pil0", Vector2(4352, 1186)], ["tm_pil3", Vector2(2958, 1210)], ["tm_pil2", Vector2(3700, 1216)]]
const TM_FARM_PIECES := [["tm_keep0", Vector2(2610, 750)], ["tm_keep1", Vector2(2802, 750)]]
const TM_LAMPS := [[Vector2(3080, 744), 0], [Vector2(3400, 744), 0], [Vector2(3836, 744), 1], [Vector2(4140, 744), 1], [Vector2(3836, 896), 2], [Vector2(4140, 896), 2], [Vector2(3080, 896), 3], [Vector2(3400, 896), 3]]
const TM_FLAMES := [Vector2(4236, 762), Vector2(4380, 762), Vector2(4236, 896), Vector2(4380, 896)]     # one for each guardian you've laid to rest
const TM_WOOD := [[Vector2(2946, 452), "cl_oak3", 0.8], [Vector2(4396, 560), "cl_pineT", 0.8], [Vector2(3560, 1232), "cl_oak1", 0.8], [Vector2(4392, 1090), "cl_pineS", 0.8]]
const TH_AT := [Vector2(400, 262), Vector2(560, 262), Vector2(720, 262), Vector2(880, 262)]

func tm_awake() -> int: return G.s.runes.count(true)
# the circle that's calling you now, or -1
func tm_waking() -> int:
	for i in 4:
		if not G.s.runes[i] and circle_ready(i): return i
	return -1
func circle_ready(i: int) -> bool:
	if i == 0: return not G.s.ch1_done
	return bool(G.s.ch1_done) and int(G.s.chapter) - 2 == i
func hall_open() -> bool: return tm_awake() > 0

func tm_state() -> String:
	if G.flag_get("ending"): return "all quiet"
	var w: int = tm_waking()
	if w == 0: return "something's humming"
	if w > 0: return "the %s circle's waking" % G.EL_NAME[w]
	return "%d of 4 circles awake" % tm_awake()

# ---- what's solid
func lx_solids() -> Array:
	var s: Array = super()
	s.append(Rect2(COURT.position.x + 6.0, 652, COURT.size.x, 86)); s.append(Rect2(2622, 884, 92, 8)); s.append(Rect2(2748, 880, 80, 12))
	s.append(Rect2(TEMPLE.position.x, 300, TEMPLE.size.x, 78))
	s.append(Rect2(TM_HALL.x - 172.0, 378, 334, 68))
	s.append(Rect2(TM_ALTAR.x - 40.0, TM_ALTAR.y - 58.0, 80, 46))
	for q in TM_PIECES: if String(q[0]).begins_with("tm_keep"): s.append(Rect2(q[1].x - 26.0, q[1].y - 40.0, 52, 28))
	return s

func lx_rounds() -> Array:
	var r: Array = super()
	for q in TM_PIECES: if not String(q[0]).begins_with("tm_keep"): r.append([q[1] + Vector2(0, -8), 11.0])
	for q in TM_LAMPS: r.append([q[0] + Vector2(0, -6), 9.0])
	for q in TM_FLAMES: r.append([q + Vector2(0, -8), 10.0])
	for q in TM_WOOD: r.append([q[0] + Vector2(0, -6), 15.0])
	return r

func lx_tree_ok(v: Vector2) -> bool: return super(v) and not Rect2(2480, 610, 344, 400).has_point(v)
# the wood stands back from the gate, on both sides of the wall
func forest_trees_in(r: Rect2, cr: Rect2, hedge_top: bool, lane: bool, lane_y0: float, lane_y1: float, ds: Array) -> void:
	var mine: Array = []
	super(r, cr, hedge_top, lane, lane_y0, lane_y1, mine)
	for d in mine: if not Rect2(2560, 660, 420, 330).has_point(d.p): ds.append(d)
func build_fringe() -> void:
	super()
	fringe = fringe.filter(func(q): return not Rect2(2540, 620, 300, 400).has_point(q[0]))

func ed_why(ctr: Vector2, k: String) -> String: return "That's the temple's ground" if COURT.grow(16).has_point(ctr) else super(ctr, k)
func bld_why(b: Dictionary, at: Vector2) -> String: return "That's the temple's ground" if bld_rect(b, at).intersects(COURT.grow(16)) else super(b, at)

# anything a save already had standing in the forecourt: placed pieces are paid back, and a building shuffles west of it
func farm_migrate() -> void:
	super()
	if int(G.s.get("farm_mig", 0)) >= 2: return
	G.s.farm_mig = 2
	var n := 0
	for i in range(G.s.decor.size() - 1, -1, -1):
		var d: Dictionary = G.s.decor[i]
		if COURT.grow(8).has_point(Vector2(d.x, d.y)): G.refund_place(dinfo(d.k)); G.s.decor.remove_at(i); n += 1
	for b in BUILD:
		if not b.has("id") or not bld_up(b): continue
		var br: Rect2 = bld_rect(b, bat(b))
		if br.intersects(COURT) and area_of(bat(b)) == "farm": G.s.bpos[String(b.id)] = [bat(b).x - (br.end.x - COURT.position.x) - 24.0, bat(b).y]; n += 1
	if n > 0: G.s.mail.append({"who": "Elder Ashe", "text": "They've come up through the grass at the end of your east lane. Two keepers and a bit of wall. I'm sorry about your things: what was standing there has been moved, or paid for."})
	rebuild_fences(); _build_solids()

# ---- the ground
func tm_pic(n: String) -> Texture2D: return Art.tex("%s%s.png" % [n, ["", "", "_a", "_w"][G.season()]])

func draw_temple_floor_still(vis: Rect2, _tm: Texture2D) -> void:
	if vis.intersects(Rect2(TM_AT, Vector2(1624, 990))): cv.draw_texture(tm_pic("temple_ground"), TM_AT)

func draw_temple_wall_tiles(vis: Rect2) -> void:
	if not vis.intersects(Rect2(TM_GATE_AT.x, 300, 416, 990)): return
	if area_of(P.pos) == "farm": cv.draw_texture(tm_pic("temple_gate"), TM_GATE_AT)
	else:
		cv.draw_texture_rect_region(tm_pic("temple_ground"), Rect2(TM_AT, Vector2(64, 990)), Rect2(0, 0, 64, 990))      # the wood's floor runs a tile over it
		cv.draw_texture_rect_region(tm_pic("temple_gate"), Rect2(TM_GATE_AT, Vector2(276, 420)), Rect2(0, 0, 276, 420))

func draw_temple_floor(vis: Rect2) -> void:
	if gs(): draw_temple_floor_still(vis, null)
	if chunk_pass: return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	for i in 4: draw_channel(i, t)
	if G.flag_get("ending") or tm_awake() == 4:
		halo(TM_ALTAR + Vector2(0, -34), 150.0, Color(1.0, 0.86, 0.52), 0.16 + 0.03 * sin(t * 1.3))

# each circle's channel, from its sill to the altar. Dark, then breathing while the circle's calling, then running
func chan_path(i: int) -> PackedVector2Array:
	var c: Vector2 = CIRCLES[i]
	var up: bool = c.y < 808.0
	var y: float = 794.0 if up else 822.0
	return PackedVector2Array([Vector2(c.x, c.y + (114.0 if up else -114.0)), Vector2(c.x, y), Vector2(TM_ALTAR.x + (-62.0 if c.x < TM_ALTAR.x else 62.0), y)])

func draw_channel(i: int, t: float) -> void:
	var on: bool = G.s.runes[i]
	var calls: bool = not on and circle_ready(i)
	if not on and not calls: return
	var q: PackedVector2Array = chan_path(i)
	var c: Color = EL_COL[i]
	if calls:
		draw_polyline(q, Color(c, 0.16 + 0.14 * sin(t * 2.2)), 6.0); return
	draw_polyline(q, Color(c, 0.12), 20.0); draw_polyline(q, Color(c.darkened(0.12), 0.85), 8.0); draw_polyline(q, Color(c.lightened(0.45), 0.8), 3.0)
	var l1: float = q[0].distance_to(q[1]); var lt: float = l1 + q[1].distance_to(q[2])
	for k in 6:
		var d: float = fposmod(t * 70.0 + float(k) * lt / 6.0, lt)
		var p: Vector2 = q[0].lerp(q[1], d / l1) if d < l1 else q[1].lerp(q[2], (d - l1) / (lt - l1))
		draw_rect(Rect2((p - Vector2(3, 3)).round(), Vector2(6, 6)), Color(1, 1, 1, 0.75))

func draw_temple_wall(vis: Rect2, _f: Font, inside: bool, ds: Array) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	if gs(): draw_temple_wall_tiles(vis)
	var big: Rect2 = vis.grow(200)
	for q in TM_FARM_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
	if big.has_point(COURT.get_center()):
		for i in 4:                       # the wall's four lights: which circles have answered, read from the lane
			var at: Vector2 = TM_DISCS + Vector2(26.0 * float(i), 0)
			if G.s.runes[i]: draw_circle(at, 8.0, EL_COL[i]); draw_circle(at, 4.0, EL_COL[i].lightened(0.6)); draw_circle(at, 17.0, Color(EL_COL[i], 0.14))
			elif circle_ready(i): draw_circle(at, 8.0, Color(EL_COL[i], 0.24 + 0.20 * sin(t * 2.2)))
	if not inside: return
	for q in TM_PIECES: if big.has_point(q[1]): _tm_ds(ds, q[0], q[1])
	for q in TM_LAMPS: if big.has_point(q[0]): ds.append({"y": q[0].y, "k": "lx", "t": "tmlamp", "p": q[0], "c": EL_COL[q[1]], "on": bool(G.s.runes[q[1]])})
	for i in 4: if big.has_point(TM_FLAMES[i]): ds.append({"y": TM_FLAMES[i].y, "k": "lx", "t": "tmlamp", "p": TM_FLAMES[i], "c": Color("ffb050"), "on": int(G.s.bosses) > i, "low": true})
	if big.has_point(TM_ALTAR): ds.append({"y": TM_ALTAR.y, "k": "lx", "t": "tmaltar"})
	if vis.grow(320).has_point(TM_HALL): ds.append({"y": TM_HALL.y, "k": "lx", "t": "tmhall"})

func _tm_ds(ds: Array, nm: String, p: Vector2) -> void: ds.append({"y": p.y, "k": "ftree", "nm": nm, "p": p, "sc": 1.0, "mod": Color(0.86, 0.84, 0.88)})

func _deco(ds: Array, vis: Rect2, list: Array) -> void: super(ds, vis, TM_WOOD if list == TEMPLE_TREES else list)

func lx_draw_ds(d: Dictionary, f: Font) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	match String(d.get("t", "")):
		"tmlamp":
			var p: Vector2 = d.p
			draw_colored_polygon(_ellipse(p + Vector2(0, -2), Vector2(18, 6)), Color(0, 0, 0, 0.3))
			var top: float = -62.0
			if d.has("low"): Art.piece(self, "tm_pil2", p, 1.0); top = -30.0
			else: Art.piece(self, "tm_lamp", p, 1.0)
			if d.on: halo(p + Vector2(0, top - 8.0), 58.0, d.c, 0.22 + 0.10 * night_k() + 0.02 * sin(t * 5.0 + p.x)); flame(p + Vector2(0, top), 0.8, t + p.x, d.c)
		"tmaltar":
			var n: int = tm_awake()
			Art.piece(self, "tf_altar%d" % mini(5, n + (1 if n == 4 else 0)), TM_ALTAR, 2.4)
		"tmhall":
			Art.piece(self, "tm_hall", TM_HALL, 1.0)
			if hall_open():
				draw_rect(Rect2(TM_HALL + Vector2(-20, -110), Vector2(44, 72)), Color(1.0, 0.72, 0.36, 0.20 + 0.03 * sin(t * 3.0)))
				halo(TM_HALL + Vector2(2, -66), 60.0, Color(1.0, 0.74, 0.40), 0.20 + 0.10 * night_k())
			for i in 4:                   # and four small lights over its door
				var at: Vector2 = TM_HALL + Vector2(-31.0 + 22.0 * float(i), -137)
				draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Color("26203a")); draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), EL_COL[i] if G.s.runes[i] else Color("4a4060"))
		_: super(d, f)

# ---- what you can do there
func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	for q in list:
		if String(q.id) == "area:t": q.label = "Enter the Lost Temple  (%s)" % tm_state()
	if area_of(pp) != "temple": return
	if pp.distance_to(TM_ALTAR) < 200.0: list.append({"id": "tm:altar", "pos": TM_ALTAR + Vector2(0, -14), "r": 78.0, "label": "The altar"})
	if pp.distance_to(TM_HALL_DOOR) < 200.0: list.append({"id": "tm:hall", "pos": TM_HALL_DOOR, "r": 62.0, "label": "Go up into the Hall of Totems" if hall_open() else "A door, shut"})

func vx_world_interact(id: String) -> bool:
	match id:
		"tm:hall":
			if hall_open(): enter_room("tmhall")
			else: say_lines([{"who": "", "text": "There's no handle and no lock. There are four little windows over it, all dark, and you'd swear it's waiting for one of them."}])
			return true
		"tm:altar": altar_full(); return true
	return super(id)

func statue_whisper() -> void:
	var l: Array = keeper_lines()
	super()
	dlg = l + dlg

func vx_scene_enter(r: String) -> void:
	super(r)
	if r != "tmhall": return
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	if G.flag_get("hall_seen"): return
	G.set_flag("hall_seen"); Sfx.play("secret", -3.0)
	if not test_mode: call_deferred("say_lines", [{"who": "", "text": "Four alcoves, and somebody standing in each of them. None of them breathes, and all of them look up."}, {"who": "", "text": "One nods at you, the way you'd nod at someone you see every day. It's been walking with you all along."}])

func altar_lines() -> Array:
	var n: int = tm_awake()
	if G.flag_get("ending"):
		var who: String = {"me": "The four channels run in and don't run out. In the middle, small and steady, is the flame you lit at the well. It must have been the same one all along.",
			"ashe": "The four channels run in and don't run out. There's a walking stick's worth of scratches at the edge, just at the height Ashe leans. He's been to see it. He'll say he was passing.",
			"dani": "The four channels run in and don't run out. Somebody's left a daisy on the corner of the stone, and there's only one person in the valley who does that.",
			"all": "The four channels run in and don't run out. The edge of the stone's covered in handprints, a whole village of them, and one paw."}.get(String(G.s.get("finale_who", "me")), "The four channels run in and don't run out.")
		return [{"who": "", "text": who}]
	if n == 0: return [{"who": "", "text": "Four channels are cut in the paving, one from each corner, and they all stop here. They're bone dry. They don't look as if they were ever meant for water."}]
	var l: Array = [{"who": "", "text": "%s in the stone, and the stone's warm where it comes in. %s" % [["", "One channel's running with light", "Two channels are running with light", "Three channels are running with light", "All four are running with light"][n], "Nothing's asking for anything, for once." if n == 4 else "The rest are dark."]}]
	var w: int = tm_waking()
	if w > 0: l.append({"who": "", "text": "The %s channel keeps nearly catching. It's as if it's trying to remember how." % G.EL_NAME[w]})
	elif n < 4: l.append({"who": "", "text": "%s has the next one's name down there. He'll have to be asked." % ["Aldric", "Aldric", "Veyra", "Thornmother"][n] if n != 3 else "Thornmother has the last one's name down there. She'll have to be asked."})
	return l

func keeper_lines() -> Array:
	var b: int = clampi(int(G.s.bosses), 0, 4)
	var l: Array = [{"who": "", "text": "It's looking down the avenue, past you, at the gate. Four stones stand round it, with a name cut in each: ALDRIC. VEYRA. THORNMOTHER. VAZGUL."}]
	if G.flag_get("ending"): l.append({"who": "", "text": "All four are lit. Somebody's crossed out the word GUARDIAN under each of them, very neatly, and written RESTING."})
	elif b == 0: l.append({"who": "", "text": "They're cold. It looks like the sort of place where you'd light a candle for somebody, once they'd stopped."})
	else: l.append({"who": "", "text": "%s burning. Whoever they were before they were guardians, somebody meant them to be remembered here." % ["", "Aldric's is", "Aldric's and Veyra's are", "Three of them are", "All four of them are"][b]})
	return l

# ================================================================ the Hall of Totems
func vx_owns(r: String) -> bool: return r == "tmhall" or super(r)
func vx_blocked(p: Vector2) -> bool: return p.y < 316.0 if room == "tmhall" else super(p)
func vx_door_out(r: String) -> Vector2: return TM_HALL_DOOR + Vector2(0, 30) if r == "tmhall" else super(r)

func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "tmhall": return super(pp)
	var l: Array = [{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to the temple"}]
	for i in G.TOTEMS.size(): l.append({"id": "tot:%d" % i, "pos": Vector2(TH_AT[i].x, 332), "r": 62.0, "label": String(G.TOTEMS[i].n) + ("  (with you)" if int(G.s.get("totem", 0)) == i else "") + ("  the Descent's today" if G.tot_today() == i else "")})
	return pick_target(l, pp)

func vx_interact(id: String) -> bool:
	if not id.begins_with("tot:"): return super(id)
	totem_ask(int(id.substr(4))); return true

# ---- choosing, reading and deepening a totem: the same talk in the hall and from the pause menu (v2.4)
func totem_menu() -> void:
	var its: Array = []
	for i in G.TOTEMS.size(): its.append({"label": "%s%s   %d%%" % [G.TOTEMS[i].n, ("  (with you)" if G.tot_i() == i else "") + ("  the Descent's today" if G.tot_today() == i else ""), int(G.tot_ch(i))], "id": str(i)})
	its.append({"label": "Done", "id": "done"})
	open_menu("Your totem", its, func(c):
		if c == "done": return false
		totem_ask(int(c)); return false)

func totem_lines(i: int) -> Array:
	var n: String = G.TOTEMS[i].n
	var l: Array = [{"who": n, "text": "Always: " + G.tot_always(i)}, {"who": n, "text": "%s, when it's charged (%s): %s" % [G.TOTEMS[i].call, Inp.totem_how(), G.tot_call_text(i)]}]
	if G.tot_today() == i: l.append({"who": n, "text": "The Descent leans its way today. It starts your first floor charged, and fills half as fast again down there. Tomorrow it'll be another's turn."})
	if G.tot_deep(i): l.append({"who": n, "text": G.TOTEMS[i].deep})
	elif G.tot_deep_ok(i): l.append({"who": n, "text": "It's ready to be deepened. " + ("Do it here." if room == "tmhall" else "Go and see it in the Hall of Totems.")})
	else: l.append({"who": n, "text": "It could go deeper. %s, then come to the Hall of Totems." % G.TOTEMS[i].need})
	return l

func totem_ask(i: int) -> void:
	say_lines(totem_lines(i), func():
		var its: Array = []
		if room == "tmhall" and not G.tot_deep(i) and G.tot_deep_ok(i): its.append({"label": "Deepen it" + ("  (10 ore)" if i == 1 else ""), "id": "deep"})
		if G.tot_i() != i: its.append({"label": "Walk with it", "id": "y"})
		if its.is_empty(): return
		its.append({"label": "Not now", "id": "n"})
		open_menu(String(G.TOTEMS[i].n), its, func(c):
			var at: Vector2 = Vector2(TH_AT[i].x, 250) if room == "tmhall" else P.pos + Vector2(0, -20)
			if c == "deep" and G.tot_deepen(i): fx_burst(at, G.TOTEMS[i].col, 30, 120.0, 80.0); Sfx.play("fanfare", -4.0); say_lines([{"who": String(G.TOTEMS[i].n), "text": G.TOTEMS[i].deep}])
			if c == "y": G.s.totem = i; fx_burst(at, G.TOTEMS[i].col, 18, 90.0, 60.0); Sfx.play("levelup", -4.0); G.save(); toast("The %s walks with you." % G.TOTEMS[i].n, 2.2)
			return false)
		menu_dy = 300.0)

# ---- calling it out of doors, against what roams the temple
var wt_t := 0.0          # seconds the shield or the spirits have left
var wt_shot := 0.0
var wt_err := 0.0

func wild_kill(m: Dictionary) -> void:
	super(m)
	if G.tot_add(G.TOT_KILL * 2.0): pop(P.pos + Vector2(0, -78), "%s is ready" % G.TOTEMS[G.tot_i()].call, G.TOTEMS[G.tot_i()].col, 17); Sfx.play("power", -8.0)

func totem_out() -> bool: return room == "" and not flying and mounted < 0 and (area_of(P.pos) == "temple" or wh < wmax())

func wild_actions(v: Vector2) -> void:
	super(v)
	var dt: float = get_process_delta_time()
	wt_err = maxf(0.0, wt_err - dt)
	if wt_t > 0.0: wt_t -= dt; totem_out_tick(dt)
	if Inp.totem_tick(dt) == "call" and totem_out(): totem_out_call()

func totem_out_call() -> bool:
	var i: int = G.tot_i()
	var c: Color = G.TOTEMS[i].col
	if wt_t > 0.0 or G.tot_ch() < 100.0:
		wt_err = 0.4; Sfx.play("cancel", -6.0); pop(P.pos + Vector2(0, -60), "Still running" if wt_t > 0.0 else "%d%% charged. Fight to fill it" % int(G.tot_ch()), Color("ffb0a0"), 15); return false
	G.tot_set(0.0); wt_shot = 0.0
	pop(P.pos + Vector2(0, -74), String(G.TOTEMS[i].call) + "!", c, 22); fx_burst(P.pos, c, 26, 150.0, 60.0); shake(5.0); Sfx.play("levelup", -4.0)
	fx.append({"p": P.pos, "v": Vector2.ZERO, "t": 0.0, "life": 0.45, "c": Color(c, 0.9), "s": 0.0, "ring": minf(G.tot_reach(i), 230.0)})
	if i < 2: wt_t = G.tot_dur(i)
	if i == 1: w_inv = maxf(w_inv, G.tot_dur(1))
	for m in wilds.duplicate():
		var d: float = m.pos.distance_to(P.pos)
		if i == 2 and d <= G.tot_reach(2): m.hp -= G.tot_hit(2) * G.dmg_mult(); m.hurt = 0.3; m.kb = (m.pos - P.pos).normalized() * 300.0
		if i == 3 and d <= G.tot_reach(3): m.st = "rec"; m.t = G.tot_dur(3)
		if m.hp <= 0.0: wild_kill(m); wilds.erase(m)
	wh = mini(wmax(), wh + G.tot_mend(i)); return true

func totem_out_tick(dt: float) -> void:
	wt_shot -= dt
	if G.tot_i() != 0 or wt_shot > 0.0: return
	wt_shot = 0.5
	var best = null
	for m in wilds: if m.pos.distance_to(P.pos) < 320.0 and (best == null or m.pos.distance_to(P.pos) < best.pos.distance_to(P.pos)): best = m
	if best == null: return
	best.hp -= G.tot_hit(0) * G.dmg_mult(); best.hurt = 0.2; fx_burst(best.pos + Vector2(0, -10), G.TOTEMS[0].col, 7, 80.0, 20.0)
	if best.hp <= 0.0: wild_kill(best); wilds.erase(best)

func draw_wild_hearts(o: Vector2) -> void:
	super(o)
	if not totem_out(): return
	var i: int = G.tot_i()
	Art.totem_badge(self, o + Vector2(36, 176), i, G.tot_ch(), clampf(wt_t / maxf(0.1, G.tot_dur(i)), 0.0, 1.0), wt_err, Inp.totem_held())
	var tx: String = "%s: %s" % [Inp.totem_how(), G.TOTEMS[i].call]
	if G.tot_ch() >= 100.0 and wt_t <= 0.0: Art.otext(self, ThemeDB.fallback_font, o + Vector2(68.0 + Art.tw(ThemeDB.fallback_font, tx, 16) * 0.5, 182), tx, 16, G.TOTEMS[i].col, 260.0)

# with all four circles awake, the altar fills your totem up, once a day
func altar_full() -> void:
	say_lines(altar_lines(), func():
		if tm_awake() < 4 or G.tot_ch() >= 100.0 or int(G.s.get("altar_day", -1)) == int(G.s.day): return
		open_menu("Rest a hand on the altar?", [{"label": "Yes  (charges the %s, once a day)" % G.TOTEMS[G.tot_i()].n, "id": "y"}, {"label": "No", "id": "n"}], func(c):
			if c == "y": G.s["altar_day"] = int(G.s.day); G.tot_set(100.0); G.save(); fx_burst(TM_ALTAR + Vector2(0, -30), G.TOTEMS[G.tot_i()].col, 26, 120.0, 60.0); Sfx.play("power", -4.0); toast("It goes up your arm like warm water. %s is ready." % G.TOTEMS[G.tot_i()].call, 3.0)
			return false)
		menu_dy = 300.0)

func vx_draw_back() -> void:
	if room != "tmhall": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	draw_texture(Art.tex("room_totems.png"), Vector2.ZERO)
	var me: int = int(G.s.get("totem", 0))
	for i in 4:
		var on: bool = i == me
		var c: Color = G.TOTEMS[i].tint
		halo(TH_AT[i] + Vector2(0, -50), 72.0, c, (0.34 if on else 0.10) + 0.03 * sin(t * 2.0 + float(i)))
		draw_set_transform(TH_AT[i] + Vector2(0, -8), 0.0, Vector2(1.5, 1.5))
		Art.totem_fight(self, Vector2.ZERO, Vector2.DOWN, false, 0.0, t * 1000.0 + float(i) * 300.0, i, Color.WHITE if on else Color(0.62, 0.58, 0.74))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var a: float = PI * (0.75 + 0.5 * float(i)) if i < 2 else PI * (1.75 + 0.5 * float(i - 2))
		Art.totem_badge(self, Vector2(TH_AT[i].x, 292), i, G.tot_ch(i))
		if G.tot_deep(i): for k in 3: draw_circle(TH_AT[i] + Vector2(-14 + 14 * k, -104), 3.0, G.TOTEMS[i].col)
		if on: draw_circle(Vector2(640, 444) + Vector2(cos(a) * 148.0, sin(a) * 82.0), 6.0, c)
	halo(Vector2(640, 440), 200.0, G.TOTEMS[me].tint, 0.10 + 0.02 * sin(t * 1.4))

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if hall_open(): lab.call(TM_HALL, "Hall of Totems", Color("d8c8f0"))

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["temple altar"] = TM_ALTAR + Vector2(0, 24); pts["hall of totems"] = TM_HALL_DOOR + Vector2(0, 30); pts["temple keeper"] = TM_KEEP + Vector2(0, 24); pts["temple gate, arriving on the farm"] = TGATE_F + Vector2(-30, 0)
	return pts
