extends "res://world_waste.gd"
# ---------------------------------------------------------------- the old boathouse, inside (v1.6)
# Brookside. T.B. is Tolly, and it's his lad as well. Story "Under the Sheet" (stories.gd). The picture's from
# tools/bake_rooms.py, which also draws the Glade, the orchard, the pasture and the fen (world_core.gd, world_valley.gd).
const SHED_DOOR := BOATHOUSE + Vector2(-66, 26)
const BH_BOAT := Vector2(580, 470)
const BH_BENCH := Vector2(400, 336)
const BH_AFLOAT := Vector2(3428, 2960)      # in the river, just up from the dock

func launch_time() -> bool: return St.status("sheet") == "active" and String(St.stage("sheet").get("key", "")) == "tom_launch" and float(G.s.time) >= 5.0 and float(G.s.time) < 10.0
func boat_ashore() -> bool: return not G.flag_get("tom_done") and not launch_time()

func vx_owns(r: String) -> bool: return r == "boathouse" or super(r)

func vx_blocked(p: Vector2) -> bool:
	if room != "boathouse": return super(p)
	if p.y < 316.0 or (p.x > 838.0 and p.y < 488.0): return true
	if Rect2(BH_BENCH + Vector2(-76, -40), Vector2(152, 40)).has_point(p): return true
	return boat_ashore() and Rect2(BH_BOAT + Vector2(-92, -40), Vector2(184, 42)).has_point(p)

func door_out(r: String) -> Vector2: return SHED_DOOR + Vector2(0, 30) if r == "boathouse" else super(r)

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["boathouse door"] = SHED_DOOR + Vector2(0, 30)
	return pts

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(SHED_DOOR) > 160.0: return
	if launch_time(): list.append({"id": "wd:launch", "pos": SHED_DOOR + Vector2(0, 20), "r": 120.0, "label": "Go down to the water"}); return
	if G.flag_get("bh_open"): list.append({"id": "wd:shed", "pos": SHED_DOOR, "r": 52.0, "label": "Into the old boathouse"})
	elif String(St.stage("sheet").get("flag", "")) == "bh_open": list.append({"id": "wd:shed", "pos": SHED_DOOR, "r": 52.0, "label": "Draw the nails"})

func vx_world_interact(id: String) -> bool:
	match id:
		"wd:shed":
			if G.flag_get("bh_open"): enter_room("boathouse"); return true
			G.set_flag("bh_open"); Sfx.play("chop"); shake(2.0)
			say_lines([{"who": "", "text": "You count them out. They've gone in straight, every one, by somebody who was being very careful not to think about anything but nails."},
				{"who": "", "text": "Nine. Ten. The last one's bent over at the top, where he missed."}], func():
					for t in St.refresh(): toast(String(t), 4.0)
					G.save())
			return true
		"wd:launch":
			say_lines([{"who": "", "text": "It's barely light. Tolly's in up to his knees with a hand on her bow. Odo's got the other end, and a flask."},
				{"who": "", "text": "She goes in off the slip backwards, and hardly makes a sound. She doesn't leak. She sits there as if she'd only been waiting for somebody to ask."},
				{"who": "Tolly", "text": "Right, then. She's wet. He said I could know when she was wet."},
				{"who": "", "text": "You hold the lamp in under the seat. It's red paint, done by somebody lying on his back, and the letters get bigger as they go along."},
				{"who": "", "text": "BIGGER THAN DAD'S"}, {"who": "", "text": "Nobody says anything. Then Tolly laughs. It sounds like it's been under a sheet as well."},
				{"who": "Tolly", "text": "She's not, you know. She's four foot shorter. ...He'd have argued."}, {"who": "Odo", "text": "I'd have backed him."}], func():
					var t: String = St.bump("tom_launch")
					if t != "": toast(t, 6.0)
					G.save())
			return true
	return super(id)

func vx_npc_away(id: String) -> bool: return (id in ["tolly", "odo"] and launch_time()) or super(id)

func lx_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	if not vis.grow(240).has_point(BOATHOUSE): return
	if launch_time() or G.flag_get("tom_done"): ds.append({"y": BH_AFLOAT.y - 20.0, "k": "lx", "w": "tomboat"})
	if launch_time(): ds.append({"y": SHED_DOOR.y + 40.0, "k": "lx", "w": "launch"})

func lx_draw_ds(d: Dictionary, f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	match String(d.get("w", "")):
		"tomboat":
			var b: Vector2 = BH_AFLOAT + Vector2(0, sin(tms / 900.0) * 2.0)
			draw_colored_polygon(_ellipse(BH_AFLOAT + Vector2(2, -8), Vector2(48, 9)), Color(0.02, 0.10, 0.16, 0.34))
			Art.piece(self, "bh_lit", b, 0.5)
			if G.is_dark(): halo(b + Vector2(46, -56), 52.0, Color(0.56, 1.0, 0.86), 0.34)
		"launch":
			for w in [["tolly", SHED_DOOR + Vector2(-26, 34)], ["odo", SHED_DOOR + Vector2(22, 42)]]:
				draw_circle(Vector2(w[1]) + Vector2(0, 2), 12, Color(0, 0, 0, 0.2)); Art.person(self, G.npc_sheet(w[0]), w[1], Vector2.LEFT, false, tms)
		_: super(d, f)

func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "boathouse": return super(pp)
	var l: Array = [{"id": "bh:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to Brookside"},
		{"id": "bh:bench", "pos": BH_BENCH + Vector2(0, 14), "r": 66.0, "label": "Tolly's bench"},
		{"id": "bh:post", "pos": Vector2(850, 500), "r": 60.0, "label": "Marks on the doorpost"}]
	if boat_ashore(): l.append({"id": "bh:boat", "pos": BH_BOAT + Vector2(clampf(pp.x - BH_BOAT.x, -80.0, 80.0), -8), "r": 62.0, "label": "Lift the sheet" if not G.flag_get("tom_boat") else "The little boat"})
	else: l.append({"id": "bh:tres", "pos": BH_BOAT, "r": 60.0, "label": "Two empty trestles"})
	return pick_target(l, pp)

func vx_interact(id: String) -> bool:
	if not id.begins_with("bh:"): return super(id)
	match id:
		"bh:out": leave_room()
		"bh:tres": say_lines([{"who": "", "text": "Four clean feet on a dusty floor, and a smell of pitch. The sheet's been folded, corners to corners, and put on the shelf."}])
		"bh:post": say_lines([{"who": "", "text": "Pencil lines, with a year by each. The bottom one's about as high as your knee. They go up a couple of inches at a time, and there are five of them."},
			{"who": "", "text": "Right at the top, a foot over your head, there's another one in the same pencil. It says ME WHEN IM OLD."}])
		"bh:bench":
			if not G.flag_get("tom_done"): say_lines([{"who": "", "text": "A bench under the window. There's a caulking iron laid down with its handle towards you, and a very small hammer next to a big one."}]); return true
			if int(G.s.get("bh_bait", -1)) == int(G.s.day): toast("You've had today's tin.", 1.8); return true
			G.s["bh_bait"] = int(G.s.day); Sfx.play("open"); G.save(); toast("A tin of bait, with your name on the lid in Tolly's round hand. Bites come quicker until you sleep.", 3.5)
		"bh:boat":
			if G.flag_get("tom_boat"): say_lines([{"who": "", "text": "She's about as long as you are tall, and yellow, and somebody's sanded every single edge so there'd be no splinters."}]); return true
			G.set_flag("tom_boat"); Sfx.play("open")
			say_lines([{"who": "", "text": "The sheet comes off all of a piece, with a great soft cough of dust."},
				{"who": "", "text": "She's yellow. She's got two seats, a big one and a small one, and a pair of oars about as long as your arm. She's all there but the last lick of varnish."},
				{"who": "", "text": "There's paint inside as well, right up under the big seat, where you'd only see it if you lay down in the bottom. Red. You can make out a B. You leave the rest. It doesn't feel like it's yours to read first."}], func():
					for t in St.refresh(): toast(String(t), 4.0)
					G.save())
	return true

func vx_draw_back() -> void:
	if room != "boathouse": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	draw_texture(Art.tex("room_boathouse.png"), Vector2.ZERO)
	for i in 9:                    # light off the river, on the boards and the wall
		var a: float = 0.05 + 0.04 * sin(t * 1.3 + float(i) * 1.7)
		draw_rect(Rect2(690.0 + hash_f(i, 3) * 130.0 + sin(t * 0.8 + float(i)) * 8.0, 196.0 + hash_f(i, 5) * 250.0, 26.0 + hash_f(i, 7) * 30.0, 3), Color(0.80, 0.96, 1.0, a))
		draw_rect(Rect2(870.0 + hash_f(i, 9) * 130.0, 282.0 + hash_f(i, 11) * 170.0 + sin(t + float(i)) * 2.0, 12, 2), Color(0.86, 1.0, 1.0, 0.30 + 0.25 * sin(t * 1.7 + float(i))))
	if G.is_dark(): draw_rect(Rect2(858, 172, 166, 294), Color(0.02, 0.04, 0.16, 0.62)); draw_rect(Rect2(358, 198, 84, 46), Color(0.02, 0.04, 0.16, 0.62))

func room_pieces(r: String) -> Array:
	if r != "boathouse": return super(r)
	var a: Array = [["bh_bench", BH_BENCH.x, BH_BENCH.y, 1.0, false], ["wa_pot0", 300, 420, 1.3, false], ["cv_drift1", 320, 560, 1.4, false]]
	if boat_ashore(): a.append(["bh_boat" if G.flag_get("tom_boat") else "bh_sheet", BH_BOAT.x, BH_BOAT.y, 1.0, false])
	return a

# ---- Sefa, in the dome, stands in among the furniture like anybody else would
func vx_room_ds(ds: Array) -> void:
	super(ds)
	if room == "dome": ds.append({"y": DM_SEFA.y + 8.0, "k": "vx", "w": "sefa"})

func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("w", "")) != "sefa": super(e, f, tms); return
	draw_circle(DM_SEFA + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
	Art.person(self, "npc_sefa", DM_SEFA + Vector2(0, 8), (P.pos - DM_SEFA).normalized() if P.pos.distance_to(DM_SEFA) < 120.0 else Vector2.LEFT, false, tms)
