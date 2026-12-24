extends "res://world_works.gd"
# ---------------------------------------------------------------- the Old Quarry (v1.5), and where a line lands
# The quarry used to be one small room. It's a zone now, like Highland Ridge: tools/bake_quarry.py bakes the ground, and
# the shapes below have to stay in step with it. What the faces and the seam pay is in g.gd ("the Old Quarry").
#
#   Three benches, cut into a hill: the top one under the swimmer, the middle one where you come in, the pit floor.
#     Ways in    Brann's bridge off the mountain pass; the block tram up from behind the forge, once you've mended it
#     Landmark   the great crane, standing on the pit floor and seen from everywhere; the fossil in the back wall
#     Only here  bluestone, the banker bench (stone animals for the farm), the sump's own fish, the skip road
#     Hidden     the carvers' room, behind a fallen block on the top bench
#   Story        "The Eighth Stone" (stories.gd): the gap in Brookside's standing stones
#   Fishing      cast_aim(): a line always lands in the nearest open water in front of you, in every water there is

const OG := Vector2(2560, 1536)
const OG_TOP := 272.0
const OG_FACE := 150.0
const OG_L1 := [[0.0, 512.0], [768.0, 588.0], [1696.0, 528.0]]
const OG_L2 := [[0.0, 976.0], [832.0, 1016.0], [1504.0, 944.0]]
const OG_STEPS := [[448.0, 1], [2064.0, 1], [1120.0, 2], [2336.0, 2]]
const OG_IN := Vector2(56, 800)
const OG_POOL := Vector2(430, 1330)
const OG_POOL_R := Vector2(250, 84)
const OG_CRANE := Vector2(1420, 1330)        # the foot of the mast
const OG_BANKER := Vector2(600, 764)
const OG_LODGE := Vector2(2210, 756)
const OG_TRAM := Vector2(2400, 1344)
const OG_BLOCK := Vector2(2290, 306)         # the fallen block, and the draught behind it
const OG_FOSSIL := Vector2(1230, 268)
const OG_SKIP := [600.0, 1340.0]             # the two ends of the skip road
const OG_SKIP_Y := 946.0
const OG_FACES := [Vector2(740, 1158), Vector2(1290, 1200), Vector2(1760, 1128), Vector2(880, 776), Vector2(1330, 776), Vector2(1800, 716), Vector2(640, 300), Vector2(900, 300), Vector2(1620, 300)]
const OG_LODES := {"qb0": Vector2(180, 318), "qb1": Vector2(2460, 330), "qb2": Vector2(2440, 752), "qb3": Vector2(130, 1190)}
const OG_STACKS := [[Vector2(520, 716), "og_stack"], [Vector2(1560, 1420), "og_stack"], [Vector2(1660, 1416), "og_block"], [Vector2(2060, 1410), "og_bstack"], [Vector2(1016, 774), "og_block"], [Vector2(1520, 770), "og_stack"], [Vector2(320, 440), "og_block"]]
const OG_ROCKS := [Vector2(60, 440), Vector2(1180, 330), Vector2(1430, 520), Vector2(2520, 460), Vector2(200, 900), Vector2(1720, 880), Vector2(2520, 860), Vector2(820, 1420), Vector2(1080, 1450), Vector2(60, 1440), Vector2(2200, 1450), Vector2(2520, 1190)]
const OG_LAMPS := [Vector2(150, 756), Vector2(520, 800), Vector2(1220, 860), Vector2(1960, 720), Vector2(1240, 1210), Vector2(2090, 1180), Vector2(2330, 1300), Vector2(560, 440), Vector2(1960, 350)]
const OG_GARRICK := Vector2(700, 762)
const OG_NESSA := Vector2(1296, 1348)
const TRAM_DOOR := Vector2(1610, 2014)       # the yard behind the forge
const CV_ROOM_STONE := Vector2(820, 390)     # the carvers' room
const CV_ROOM_WALL := Vector2(560, 264)
const CV_ROOM_BOX := Vector2(400, 380)

var og_at := 0                               # which end the skip's standing at

func og_lip(t: Array, x: float) -> float:
	var y: float = t[0][1]
	for s in t: if x >= float(s[0]): y = float(s[1])
	return y

# ---------------------------------------------------------------- what's solid
func qy_face(i: int) -> Vector2: return OG_FACES[i]

func quarry_blocked(p: Vector2) -> bool:
	if p.x < 26.0 or p.x > OG.x - 26.0 or p.y < OG_TOP or p.y > OG.y - 58.0: return true
	var stair := false
	for s in OG_STEPS: if absf(p.x - float(s[0])) < 52.0 and absf(p.y - og_lip(OG_L1 if int(s[1]) == 1 else OG_L2, float(s[0])) - 75.0) < 100.0: stair = true
	if stair: return false
	for t in [OG_L1, OG_L2]:
		for dx in [-10.0, 10.0]:
			var l: float = og_lip(t, p.x + dx)
			if p.y > l - 16.0 and p.y < l + OG_FACE + 14.0: return true
	if p.x < 108.0 and absf(p.y - 800.0) > 24.0 and p.y > 660.0 and p.y < 980.0: return true      # the gully
	if ((p - OG_POOL) / (OG_POOL_R + Vector2(14, 12))).length() < 1.0: return true
	if ((p - (OG_CRANE + Vector2(0, -20))) / Vector2(74, 26)).length() < 1.0: return true
	if Rect2(OG_CRANE + Vector2(-112, -56), Vector2(74, 30)).has_point(p): return true             # the treadwheel
	if Rect2(OG_BANKER + Vector2(-64, -30), Vector2(128, 30)).has_point(p): return true
	if Rect2(OG_LODGE + Vector2(-78, -84), Vector2(156, 80)).has_point(p): return true
	if Rect2(OG_TRAM + Vector2(-38, -26), Vector2(76, 28)).has_point(p): return true
	if mode != "glide" and Rect2(Vector2(float(OG_SKIP[og_at]) - 38.0, OG_SKIP_Y - 20.0), Vector2(76, 26)).has_point(p): return true
	if Rect2(QY_LAIR + Vector2(-60, -70), Vector2(120, 48)).has_point(p): return true
	if not G.flag_get("carver_open") and Rect2(OG_BLOCK + Vector2(-50, -44), Vector2(100, 44)).has_point(p): return true
	for q in OG_STACKS: if Rect2(Vector2(q[0]) + Vector2(-46 if q[1] == "og_stack" else -32, -30), Vector2(92 if q[1] == "og_stack" else 64, 30)).has_point(p): return true
	for q in OG_ROCKS: if ((p - (Vector2(q) + Vector2(0, -8))) / Vector2(26, 15)).length() < 1.0: return true
	for k in OG_LODES: if ((p - (Vector2(OG_LODES[k]) + Vector2(0, -8))) / Vector2(28, 16)).length() < 1.0: return true
	for i in G.QUARRY_N: if G.quarry_ready(i) and p.distance_to(OG_FACES[i] + Vector2(0, -6)) < 24.0: return true
	if crew_in():
		for q in [OG_GARRICK, OG_NESSA]: if p.distance_to(q) < 20.0 and P.pos.distance_to(q) >= 20.0: return true
	return false

func crew_in() -> bool: return float(G.s.time) >= 8.0 and float(G.s.time) < 18.0

func vx_owns(r: String) -> bool: return r == "carvers" or super(r)

func vx_blocked(p: Vector2) -> bool:
	if room == "quarry": return quarry_blocked(p)
	if room == "carvers":
		if p.y < 312.0 or p.distance_to(CV_ROOM_BOX + Vector2(0, -8)) < 26.0: return true
		if ((p - Vector2(920, 540)) / Vector2(34, 20)).length() < 1.0: return true
		return not G.flag_get("eighth_haul") and ((p - (CV_ROOM_STONE + Vector2(0, -10))) / Vector2(34, 18)).length() < 1.0
	return super(p)

func vx_cam(focus: Vector2) -> Vector2:
	if room == "quarry": return Vector2(clampf(focus.x, 640.0, OG.x - 640.0), clampf(focus.y, 360.0, OG.y - 360.0))
	return super(focus)

# ---------------------------------------------------------------- coming and going
func door_out(r: String) -> Vector2:
	if r in ["quarry", "vault", "carvers"]: return TRAM_DOOR + Vector2(0, 50) if reach_by == "tram" else MINE_DOOR + Vector2(0, 50)
	return super(r)

func vx_pass_interact(id: String) -> bool:
	if id == "vx:quarry": reach_by = "pass"
	return super(id)

func vx_scene_enter(r: String) -> void:
	super(r)
	if r == "quarry":
		room_via = {}
		if reach_by == "tram": P.pos = OG_TRAM + Vector2(-70, 34); P.face = Vector2.LEFT
		else: P.pos = OG_IN + Vector2(94, 0); P.face = Vector2.RIGHT
		if not G.flag_get("quarry_seen"): G.set_flag("quarry_seen"); toast("The Old Quarry. Half the valley was cut out of this hole, and there's still plenty of hole.", 3.5)
		else: toast("The Old Quarry%s" % ("" if not crew_in() else ". Somebody's whistling, down by the crane."), 2.0)
	elif r == "carvers" and not G.flag_get("carvers_seen"): G.set_flag("carvers_seen"); Sfx.play("secret", -3.0)

func vx_leave() -> bool:
	if room == "vault": room_via = {}
	return super()

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["block tram"] = TRAM_DOOR + Vector2(0, 50)
	return pts

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(TRAM_DOOR) < 160.0: list.append({"id": "wd:tram", "pos": TRAM_DOOR + Vector2(0, 26), "r": 70.0, "label": "Block tram up to the Old Quarry" if G.flag_get("quarry_tram") else "The block tram  (the road's slipped)"})

func vx_world_interact(id: String) -> bool:
	if id != "wd:tram": return super(id)
	if G.flag_get("quarry_tram"): reach_go("quarry", "tram")
	else: say_lines([{"who": "", "text": "Two rails, going down into a cutting and round a corner. Forty yards in, the bank's come down across them."},
		{"who": "", "text": "Chalked on the wall: SLIPPED AT THE TOP END. MIND THE HORSE. It'd have to be put right from the quarry."}])
	return true

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	if G.flag_get("quarry_tram"): lab.call(TRAM_DOOR, "Block tram", Color("e8d8b0"))

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	if not vr.grow(140).has_point(TRAM_DOOR): return
	var o: Vector2 = TRAM_DOOR
	draw_rect(Rect2(o + Vector2(-54, -92), Vector2(108, 116)), Color("2a2622"))                      # the cutting, walled in the quarry's own stone
	for i in 5: draw_rect(Rect2(o + Vector2(-40, -86.0 + float(i) * 22.0), Vector2(80, 22)), Color("8f8068").darkened(0.78 - float(i) * 0.15))
	for i in 7:
		var y: float = -76.0 + float(i) * 15.0
		draw_rect(Rect2(o + Vector2(-24, y), Vector2(48, 6)), Color("8a6040").darkened(0.62 - float(i) * 0.09)); draw_rect(Rect2(o + Vector2(-24, y), Vector2(48, 2)), Color("b48656").darkened(0.62 - float(i) * 0.09))
	for sx in [-17.0, 13.0]:
		for i in 5: draw_rect(Rect2(o + Vector2(sx, -86.0 + float(i) * 22.0), Vector2(4, 22)), Color("ced4de").darkened(0.66 - float(i) * 0.14))
	for sx in [-54.0, 40.0]:
		for i in 6: draw_rect(Rect2(o + Vector2(sx, -94.0 + float(i) * 20.0), Vector2(14, 18)), Color("c4b698") if i % 2 == 0 else Color("b0a184")); draw_rect(Rect2(o + Vector2(sx, -94.0 + float(i) * 20.0), Vector2(14, 3)), Color("e4dac0"))
	if G.flag_get("quarry_tram"): Art.piece(self, "dp_cm_cartB", o + Vector2(0, 14), 0.9)
	else: Art.piece(self, "og_block", o + Vector2(-6, -30), 0.8, Color(0.6, 0.56, 0.52)); Art.piece(self, "cl_boulder", o + Vector2(18, -12), 0.6)
	var k: float = label_fade(o, 160.0, 300.0)
	if k > 0.02 and P.pos.distance_to(o) > 90.0: Art.otext(self, ThemeDB.fallback_font, o + Vector2(-34, 42), "Block tram", 13, Color(1.0, 0.94, 0.80, k))

# ---------------------------------------------------------------- what's there
func vx_room_target(pp: Vector2) -> Dictionary:
	var l: Array = []
	match room:
		"quarry": quarry_targets(l)
		"carvers":
			l.append({"id": "cr:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to the quarry"})
			l.append({"id": "cr:wall", "pos": CV_ROOM_WALL + Vector2(0, 60), "r": 62.0, "label": "A drawing on the wall"})
			l.append({"id": "cr:box", "pos": CV_ROOM_BOX, "r": 62.0, "label": "A mason's box" if not G.flag_get("carver_box") else "The mason's box (empty)"})
			if not G.flag_get("eighth_haul"): l.append({"id": "cr:stone", "pos": CV_ROOM_STONE, "r": 70.0, "label": "A standing stone, lying down"})
			l.append({"id": "seam:qbc:bluestone", "pos": Vector2(920, 552), "r": 66.0, "label": seam_label("qbc", "bluestone")})
		_: return super(pp)
	return pick_target(l, pp)

func seam_label(id: String, it: String) -> String:
	if it != "bluestone": return super(id, it)
	return "Work the bluestone" if G.lode_ready(id) else "The bluestone  (worked out for a day or two)"

func quarry_targets(l: Array) -> void:
	super(l)
	for t in l:
		if String(t.id) == "r:out": t.pos = OG_IN; t.r = 76.0
	for k in OG_LODES: l.append({"id": "seam:%s:bluestone" % k, "pos": OG_LODES[k], "r": 64.0, "label": seam_label(k, "bluestone")})
	l.append({"id": "og:tram", "pos": OG_TRAM + Vector2(0, 14), "r": 74.0, "label": "Block tram down to the village" if G.flag_get("quarry_tram") else "The block tram  (slipped: %d bluestone, %d stone)" % [G.TRAM_BLUE, G.TRAM_STONE]})
	l.append({"id": "og:skip", "pos": Vector2(OG_SKIP[og_at], OG_SKIP_Y - 8.0), "r": 60.0, "label": "Ride the skip"})
	l.append({"id": "og:bank", "pos": OG_BANKER + Vector2(0, 8), "r": 62.0, "label": "The banker bench"})
	l.append({"id": "og:lodge", "pos": OG_LODGE + Vector2(0, 14), "r": 66.0, "label": "The masons' lodge"})
	l.append({"id": "og:crane", "pos": OG_CRANE + Vector2(0, 12), "r": 60.0, "label": "The great crane"})
	l.append({"id": "og:swim", "pos": OG_FOSSIL + Vector2(clampf(P.pos.x - OG_FOSSIL.x, -240.0, 200.0), 14), "r": 54.0, "label": "Something in the wall"})
	l.append({"id": "og:block", "pos": OG_BLOCK + Vector2(0, 8), "r": 64.0, "label": "Behind the fallen block" if G.flag_get("carver_open") else "A fallen block, with a draught round it"})
	if crew_in():
		l.append({"id": "og:garrick", "pos": OG_GARRICK, "r": 62.0, "label": "Talk to Garrick, the foreman"}); l.append({"id": "og:nessa", "pos": OG_NESSA, "r": 62.0, "label": "Talk to Nessa, on the crane"})
	var w: Vector2 = reach_water(P.pos)
	if w != Vector2.ZERO: l.append({"id": "og:fish", "pos": w, "r": 50.0, "label": "Fish the flooded end"})

func reach_water(p: Vector2) -> Vector2:
	if room != "quarry": return super(p)
	for k in 8:
		var q: Vector2 = p + Vector2.from_angle(float(k) * TAU / 8.0 + PI * 0.5) * 46.0
		if ((q - OG_POOL) / OG_POOL_R).length() < 1.0: return q
	return Vector2.ZERO

func vx_interact(id: String) -> bool:
	if id.begins_with("seam:") and id.ends_with(":bluestone"):
		var q: PackedStringArray = id.split(":")
		if not G.lode_ready(q[1]): toast("You've had what's worth having. Give it a day or two.", 2.0); return true
		if not G.spend(4.0): toast("Too tired to swing a pick.", 1.6); return true
		start_act("break", tool_wp("pick"), func():
			G.lode_take(q[1], "bluestone"); got("+1 Bluestone", Color(0.72, 0.84, 1.0)); Sfx.play("rock_break")
			fx_burst(P.pos + P.face * 30.0 + Vector2(0, -12), Color("9cb8e8"), 12, 90.0, 60.0)
			if not G.flag_get("seen_bluestone"):
				G.set_flag("seen_bluestone")
				say_lines([{"who": "", "text": "Bluestone. It splits as clean as a loaf if you ask it properly, and not at all if you don't. Nobody'll pay you for it. There's a bench down on the middle level where they'll show you what it's for."}]))
		return true
	if room == "carvers": return carvers_interact(id)
	if room == "quarry" and id.begins_with("og:"): return dig_interact(id)
	return super(id)

func dig_interact(id: String) -> bool:
	match id:
		"og:tram":
			if G.flag_get("quarry_tram"): reach_to("", TRAM_DOOR + Vector2(0, 50), Vector2.DOWN, "right", "tram"); return true
			var m: String = G.tram_mend()
			if G.flag_get("quarry_tram"): Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": m}]); return true
		"og:skip":
			var a: float = OG_SKIP[og_at]
			og_at = 1 - og_at
			var b: float = OG_SKIP[og_at]
			Sfx.play("move", -4.0); G.stat_add("skips")
			glide_go([Vector2(a, OG_SKIP_Y - 6.0), Vector2(b, OG_SKIP_Y - 6.0), Vector2(b, OG_SKIP_Y - 44.0)], 520.0, "skip"); return true
		"og:bank": bank_menu(); return true
		"og:lodge": lodge_board(); return true
		"og:crane":
			say_lines([{"who": "", "text": "The mast was one tree. There's a wheel big enough to walk inside, and the boards in it are worn into the shape of feet."},
				{"who": "", "text": "Somebody's cut a row of marks up the mast, one for every church, bridge and doorstep it's lifted. You lose count above your own height."}]); return true
		"og:swim":
			var l: Array = [{"who": "", "text": "It's as long as three carts, and it's been swimming through this wall since before there was a hill to put a wall in."},
				{"who": "", "text": "The quarrymen cut all the way round it and left it where it was. On a block underneath, in good square letters: NOT OURS."}]
			if not G.flag_get("swimmer_seen"): G.set_flag("swimmer_seen"); G.add_friend("fenn", 5); l.append({"who": "", "text": "You make a sketch for Fenn. It takes four pages, and you only get as far as the elbow."})
			say_lines(l); return true
		"og:block":
			if G.flag_get("carver_open"): enter_room("carvers"); return true
			if not G.spend(10.0): toast("You'd need to be fresher than this to shift it.", 2.0); return true
			G.set_flag("carver_open"); Sfx.play("rock"); shake(4.0)
			say_lines([{"who": "", "text": "You get the pick handle in behind it and hang off the end. It thinks about it. Then it goes over all at once, and there's a doorway, squared and smoothed, with a step worn down in the middle."}], func():
				for t in St.refresh(): toast(String(t), 4.0)
				G.save()); return true
		"og:garrick": garrick_talk(); return true
		"og:nessa":
			var n: Array = ["You walk it. That's it, that's the job. I've walked to the coast and back in this wheel and I've never been further than that wall.", "Don't stand under the hook. Nobody ever needs telling twice, but that's because of the ones who needed telling once.",
				"See the swimmer up there? I say good morning to it. It's only manners. It was here first.", "Garrick says bluestone sings if it's sound. Garrick also says that about pies.",
				"My gran cut the sills for half of Lanternrest. She used to go round tapping them, to see how they were getting on."]
			if G.flag_get("eighth_haul"): n.append("That stone of yours went up like a feather. I've had sacks of flour argue more. I think it wanted to go.")
			if G.flag_get("land_quarry"): n.append("It's quieter since you had words with that thing in the old workings. I used to feel it turn over, through the soles of my feet.")
			say_lines([{"who": "Nessa", "text": String(n[int(G.s.day) % n.size()])}]); return true
		"og:fish":
			P.face = (reach_water(P.pos) - P.pos).normalized(); start_fish(false); fs["tide"] = true; fs["own"] = "quarry"; return true
	return false

func garrick_talk() -> void:
	if String(St.stage("eighth").get("flag", "")) == "eighth_haul":
		G.set_flag("eighth_haul")
		say_lines([{"who": "Garrick", "text": "You finished it? That's been lying in there since my great-grandad's time. We thought it was bad luck to touch it. We thought it was bad luck to MENTION it."},
			{"who": "Garrick", "text": "Brookside. That's the long way round, over the bridge, and she'll want eight of us and both horses. Right. NESSA! Get your boots on!"},
			{"who": "Garrick", "text": "She'll be stood up by tomorrow night. No charge. You don't charge for finishing a job."}], func():
			for t in St.refresh(): toast(String(t), 4.0)
			G.save())
		return
	var l: Array = ["That's a banker, that bench. No idea why. Two bluestone on it, five taps in a row, and don't rush. The stone knows when you're rushing.", "Brann's people have had their stone off us for four generations. We've had our chisels off them for five. We're a chisel up.",
		"Nine faces, and they're never the same two days running. The good stuff's up on the top bench. It would be.", "Mind the sump at the low end. There's perch in it. I don't know who told them.",
		"If you want to save your legs, take the skip. It's not dangerous. It's just loud."]
	if not G.flag_get("quarry_tram"): l.append("There used to be a tram, right down to the back of the forge. The road slipped. Three bits of bluestone and a cartload of rubble would put it right, and I'll get to it. I've been getting to it for eleven years.")
	if G.flag_get("eighth_done"): l.append("You've a mark on our board now. Means you get the first pick of the offcuts. It also means you're on the tea rota.")
	say_lines([{"who": "Garrick", "text": String(l[int(G.s.day) % l.size()])}])

func lodge_board() -> void:
	var left := 0
	for i in G.QUARRY_N: if G.quarry_ready(i): left += 1
	var cut := 0
	for k in G.CUTS: if G.flag_get("cut_" + k): cut += 1
	var rest := 0
	for k in OG_LODES: if G.lode_ready(k): rest += 1
	var l: Array = [{"who": "The tally board", "text": "FACES LEFT TODAY: %d of %d.   BLUESTONE STANDING: %d of %d.   SEAM: %s." % [left, G.QUARRY_N, rest, OG_LODES.size(), "ready" if G.seam_ready() else ("spent" if G.flag_get("quarry_charges") else "nobody's to touch it")]},
		{"who": "The tally board", "text": "CUT AT THE BANKER BY VISITORS: %d of %d patterns." % [cut, G.CUTS.size()] + ("" if cut < G.CUTS.size() else " Somebody's underlined it.")}]
	if G.flag_get("eighth_done"): l.append({"who": "", "text": "Yours is the last peg in the row. Over it there's a wheel with eight spokes, and it's still got chalk in the cuts."})
	else: l.append({"who": "", "text": "A row of pegs, and over each one a mark: a wheel with a notch, a fish, a pair of steps. There's one peg on the end with nothing over it."})
	say_lines(l)

# ---- the banker: plug and feather
func bank_menu() -> void:
	var have: int = G.crops_of("bluestone")
	var nx: String = G.cut_next()
	var its: Array = []
	if G.flag_get("carver_open") and not G.flag_get("eighth_cut") and String(St.stage("eighth").get("flag", "")) == "eighth_cut": its.append({"label": "Finish the eighth stone  (3 good taps)", "id": "eighth"})
	if nx != "": its.append({"label": "Cut a %s  (%d bluestone, have %d)" % [String(G.DECOR[nx].n).to_lower(), G.CUT_BLUE, have], "id": nx})
	else: its.append({"label": "Square a block for building  (%d bluestone, have %d)" % [G.CUT_BLUE, have], "id": "block"})
	its.append({"label": "Leave it", "id": "no"})
	open_menu("The banker bench", its, func(c):
		if c == "no": return false
		if c != "eighth" and G.crops_of("bluestone") < G.CUT_BLUE: toast("It takes %d bluestone. There's some in the rock at the far ends of the benches." % G.CUT_BLUE, 3.0); return false
		if not G.spend(4.0): toast("Too tired to hit anything you'd want to keep.", 2.0); return false
		call_deferred("wedge_start", "" if c == "block" else String(c))
		return false)

func wedge_start(job: String) -> void:
	fs = {"fair": true, "ev": "wedge", "job": job, "phase": "reel", "t": 0.0, "need": 5, "got": 0, "round": 0, "cur": 0.0, "zone": rng.randf_range(0.25, 0.75), "zw": 0.30, "fish": "", "sea": false}
	mode = "fish"; P.face = Vector2.UP; Sfx.play("open")

func fair_press() -> void:
	if String(fs.get("ev", "")) != "wedge": super(); return
	var hit: bool = absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5
	if hit: fs.got = int(fs.got) + 1; Sfx.play("rock", -4.0); fx_burst(OG_BANKER + Vector2(0, -44), Color("b8d0f4"), 6, 70.0, 40.0)
	else: Sfx.play("cancel")
	fs.round = int(fs.round) + 1
	if int(fs.round) >= 5:
		var n: int = int(fs.got)
		var job: String = String(fs.job)
		fs = {}; mode = "play"
		var m: String = G.cut_finish(job, n)
		if n >= 3: Sfx.play("levelup")
		if job == "eighth" and G.flag_get("eighth_cut"): for t in St.refresh(): m += "  " + String(t)
		toast(m, 5.0); G.save(); return
	fs.zw = maxf(0.13, 0.30 - 0.04 * float(fs.round)); fs.zone = rng.randf_range(0.2, 0.8); fs.t = 0.0

func draw_fishing(o: Vector2, f: Font) -> void:
	if String(fs.get("ev", "")) == "wedge":
		draw_timing(o, f, "PLUG AND FEATHER   tap %d / 5" % [int(fs.round) + 1], "press Interact in the blue", Color("9cc0f8"), int(fs.got), 5)
		return
	super(o, f)

func carvers_interact(id: String) -> bool:
	match id:
		"cr:out": leave_room(); return true
		"cr:wall":
			say_lines([{"who": "", "text": "A ring in red chalk, very exact, with eight marks round it. Seven have been ticked. The eighth has a question mark, and it's been gone over so often it's worn a groove."},
				{"who": "", "text": "Written along the bottom: \"FOR THE ONES WHO COME HOME LATE. SO THERE IS ALWAYS A PLACE LEFT IN THE RING.\""}]); return true
		"cr:stone":
			var l: Array = [{"who": "", "text": "It's one of the standing stones. It's the same height as the others, the same shoulders on it. It's lying on three rollers, ready to go, and it's been ready to go for about a hundred and fifty years."},
				{"who": "", "text": "There's a lamp cut in the face, and they'd only got as far as the flame."}]
			if String(St.stage("eighth").get("flag", "")) == "eighth_cut": l.append({"who": "", "text": "The banker bench is down on the middle bench. The crew would shift it that far, if you'd do the last of the cutting."})
			say_lines(l); return true
		"cr:box":
			if G.flag_get("carver_box"): toast("Red chalk dust, and a smell of tea.", 1.8); return true
			G.set_flag("carver_box"); G.inv_add("crops", "bluestone", 2); G.inv_add("crops", "geode", 2); Sfx.play("secret", -3.0); G.save()
			say_lines([{"who": "", "text": "Chisels, wrapped in a shirt. A tin cup. Two good pieces of bluestone somebody was saving. \"Back Tuesday,\" says the lid. (+2 bluestone, +2 geodes.)"}]); return true
	return false

# ---------------------------------------------------------------- the eighth stone, out in Brookside
const EIGHTH_AT := Vector2(-78, -46)
func eighth_up() -> bool: return G.flag_get("eighth_done") or (St.status("eighth") == "active" and St.stage_i("eighth") >= 5)
func eighth_waiting() -> bool: return St.status("eighth") == "active" and St.stage_i("eighth") == 5 and (float(G.s.time) >= 19.0 or float(G.s.time) < 5.0)

func lx_rounds() -> Array:
	var r: Array = super()
	if eighth_up(): r.append([STONES_C + EIGHTH_AT + Vector2(0, -6), 13.0])
	return r

# the shipping bin (v1.5): the lid comes up when you walk over to it, and goes down behind you
const BIN_AT := Vector2(560, 782)
var bin_k := 0.0
func draw_bin() -> void:
	bin_k = move_toward(bin_k, 1.0 if P.pos.distance_to(BIN_AT) < 84.0 else 0.0, 0.09)
	draw_colored_polygon(_ellipse(BIN_AT + Vector2(0, -2), Vector2(62, 11)), Color(0, 0, 0, 0.26))
	Art.piece(self, "bn_shut" if bin_k < 0.3 else ("bn_ajar" if bin_k < 0.75 else "bn_open"), BIN_AT, 1.0)

func lx_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	if vis.grow(100).has_point(BIN_AT): ds.append({"y": BIN_AT.y, "k": "lx", "w": "bin"})
	if not vis.grow(200).has_point(STONES_C): return
	if eighth_up(): ds.append({"y": STONES_C.y + EIGHTH_AT.y, "k": "ftree", "nm": "og_eighth", "p": STONES_C + EIGHTH_AT, "sc": 0.92, "mod": Color.WHITE})
	if eighth_waiting(): ds.append({"y": STONES_C.y + 26.0, "k": "lx", "w": "wrenwait"})

func lx_draw_ds(d: Dictionary, f: Font) -> void:
	if String(d.get("w", "")) == "bin": draw_bin(); return
	if String(d.get("w", "")) != "wrenwait": super(d, f); return
	var at: Vector2 = STONES_C + Vector2(58, 26)
	draw_circle(at + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
	Art.person(self, G.npc_sheet("wren"), at, (P.pos - at).normalized() if P.pos.distance_to(at) < 220.0 else Vector2.LEFT, false, float(Time.get_ticks_msec()))

func vx_npc_away(id: String) -> bool: return (id == "wren" and eighth_waiting()) or super(id)

func lx_interact(id: String) -> bool:
	if id != "lx:stones" or not eighth_up(): return super(id)
	var dark: bool = float(G.s.time) >= 19.0 or float(G.s.time) < 5.0
	if eighth_waiting():
		ring_fx()
		say_lines([{"who": "Wren", "text": "They've stood it up. Look at that. Eight. I brought a flask, I didn't know what you're supposed to bring."},
			{"who": "", "text": "The lamp you finished isn't lit. It's stone. But the dark round it's a bit less dark than it was, and then so is the next one, and the next, all the way round until it gets back to you."},
			{"who": "", "text": "It doesn't do anything. It isn't for anything. It's just eight places in a ring, and one of them was kept for whoever was late."},
			{"who": "Wren", "text": "Oh, there. Can you hear? They've come out. It's the middle of the night, and they've come out to look."},
			{"who": "", "text": "A dozen bees go through the gap where the gap isn't, one after another, like people going in to supper."}], func():
				var t: String = St.bump("eighth_night")
				if t != "": toast(t, 6.0)
				G.save())
		return true
	if dark and int(G.s.get("ring_day", -1)) != int(G.s.day):
		G.s["ring_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 30.0)
		ring_fx(); Sfx.play("heal"); toast("You sit in the ring until your feet stop hurting. The stones are as warm as a loaf. (+30 energy)", 3.5); G.save(); return true
	toast("Eight stones. There's still room in the middle." if not dark else "Still warm. Once a night's enough for anybody.", 2.5)
	return true

func ring_fx() -> void:
	for q in stone_ring() + [STONES_C + EIGHTH_AT]: fx_burst(Vector2(q) + Vector2(0, -50), Color("ffe2a0"), 8, 60.0, 50.0)

# ---------------------------------------------------------------- drawing
func vx_draw_zone(f: Font) -> void:
	if room == "quarry": draw_quarry(f); return
	super(f)

func draw_quarry(f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	var t: float = tms / 1000.0
	var o: Vector2 = cam.position - Vector2(640, 360)
	var vr := Rect2(o, Vector2(1280, 720)).grow(160.0)
	var se: int = G.season()
	draw_texture_rect(Art.tex("quarry_ground.png"), Rect2(Vector2.ZERO, OG), false, [Color.WHITE, Color(1.0, 0.99, 0.95), Color(1.0, 0.95, 0.88), Color(0.88, 0.94, 1.04)][se])
	# the sump: rings, and a glint or two
	if vr.has_point(OG_POOL):
		for i in 4:
			var ph: float = fposmod(t * 0.35 + float(i) * 0.27, 1.0)
			draw_arc(OG_POOL + Vector2(-140.0 + hash_f(i, 3) * 280.0, -30.0 + hash_f(i, 5) * 60.0), 4.0 + ph * 20.0, 0, TAU, 18, Color(0.86, 1.0, 0.98, 0.32 * (1.0 - ph)), 1.5)
	# the seam in the back wall, brighter when there's something in it
	if vr.has_point(QY_SEAM):
		var live: bool = G.seam_ready() or not G.flag_get("quarry_charges")
		var glow: float = (0.55 + 0.35 * sin(t * 2.2)) if live else 0.15
		var vein := [Vector2(-92, -156), Vector2(-46, -118), Vector2(-58, -82), Vector2(-10, -58), Vector2(12, -26), Vector2(46, -38), Vector2(78, -8)]
		glow_line(vein, live, glow, t)
	Art.piece(self, "cl_adit", QY_LAIR + Vector2(0, -26), 1.15, Color(0.94, 0.88, 0.82))
	if not G.flag_get("land_quarry"):
		for ei in 2: draw_circle(QY_LAIR + Vector2(-12.0 + float(ei) * 24.0, -82.0), 3.0, Color(1.0, 0.58, 0.24, 0.5 + 0.4 * sin(t * 1.3)))
	if G.flag_get("carver_open"):                                                                    # the doorway, and the block on its side
		draw_rect(Rect2(OG_BLOCK + Vector2(-30, -118), Vector2(60, 74)), Color("4c4238")); draw_rect(Rect2(OG_BLOCK + Vector2(-24, -110), Vector2(48, 66)), Color("16120f")); draw_rect(Rect2(OG_BLOCK + Vector2(-34, -124), Vector2(68, 10)), Color("d8ccae")); draw_rect(Rect2(OG_BLOCK + Vector2(-34, -116), Vector2(68, 3)), Color("8c7e66"))
		draw_rect(Rect2(OG_BLOCK + Vector2(-28, -46), Vector2(56, 8)), Color("c8ba9a"))
	var ds: Array = []
	var add := func(nm: String, at: Vector2, sc: float, mod: Color = Color.WHITE): if vr.has_point(at) or vr.has_point(at + Vector2(0, -200)): ds.append({"y": at.y, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
	for i in G.QUARRY_N: if vr.has_point(OG_FACES[i]): ds.append({"y": OG_FACES[i].y, "k": "f", "f": vx_draw_ds.bind({"w": "face", "i": i}, f, tms)})
	for ci in scene_cast.size(): ds.append({"y": Vector2(scene_cast[ci][1]).y, "k": "f", "f": vx_draw_ds.bind({"w": "cast", "i": ci}, f, tms)})
	for q in OG_STACKS: add.call(q[1], q[0], 1.0)
	for i in OG_ROCKS.size(): add.call("cl_boulder", OG_ROCKS[i], 0.9 + 0.2 * hash_f(i, 3), Color(1.10, 1.02, 0.92))
	for i in 46:                                     # the spoil along the near side: heaps, and gaps with scrub in them
		var hp: float = jit(i / 4, 43); var h: float = jit(i, 5); var at := Vector2(20.0 + float(i) * 56.0 + h * 26.0, 1508.0 + jit(i, 8) * 32.0)
		if hp > 0.42: add.call(["cl_boulder", "cl_bigrock", "cl_boulder"][i % 3], at, 0.7 + 0.8 * (hp - 0.35) + 0.8 * h, Color(0.94, 0.88, 0.82))
		elif h > 0.55: add.call("sh_bush", at, 0.6 + 0.3 * h, Color(0.86, 0.92, 0.74))
	add.call("og_banker", OG_BANKER, 1.0); add.call("cl_hut", OG_LODGE, 0.85, Color(1.04, 0.98, 0.90)); add.call("a13_board", OG_LODGE + Vector2(100, -4), 1.2)
	add.call("a13_post", Vector2(186, 742), 0.9); add.call("dp_cm_cartB", OG_TRAM, 1.05)
	if mode == "glide" and glide_k == "skip": ds.append({"y": P.pos.y + 9.0, "k": "p", "nm": "dp_cm_cartA", "p": P.pos + Vector2(0, 16), "sc": 1.05, "mod": Color.WHITE})
	else: add.call("dp_cm_cartA", Vector2(OG_SKIP[og_at], OG_SKIP_Y + 4.0), 1.05)
	if not G.flag_get("carver_open"): add.call("og_fallen", OG_BLOCK, 1.0)
	else: add.call("og_fallen", OG_BLOCK + Vector2(104, 4), 0.8, Color(0.94, 0.92, 0.9))
	for k in OG_LODES: if vr.has_point(OG_LODES[k]): ds.append({"y": OG_LODES[k].y, "k": "f", "f": draw_seam.bind(OG_LODES[k], k, "og_vein", Color(0.66, 0.80, 1.0))})
	# the great crane: the block on its hook goes round very slowly, and there's a shadow under it to mind
	add.call("og_crane", OG_CRANE + Vector2(53, 0), 1.0)
	if vr.has_point(OG_CRANE + Vector2(200, 0)):
		var sw: float = sin(t * 0.7) * 9.0
		var jt: Vector2 = OG_CRANE + Vector2(200, -312)
		var hk: Vector2 = OG_CRANE + Vector2(200.0 + sw, -96.0 + sin(t * 0.33) * 14.0)
		ds.append({"y": OG_CRANE.y - 30.0, "k": "f", "f": func(): draw_colored_polygon(_ellipse(Vector2(hk.x, OG_CRANE.y - 34.0), Vector2(34, 11)), Color(0, 0, 0, 0.22))})
		ds.append({"y": OG_CRANE.y - 20.0, "k": "f", "f": func():
			draw_line(jt, hk, Color("3a3028"), 2.0); draw_line(hk, hk + Vector2(-22, 20), Color("3a3028"), 1.5); draw_line(hk, hk + Vector2(22, 20), Color("3a3028"), 1.5)
			Art.piece(self, "og_block", hk + Vector2(0, 66), 0.9)})
	for q in OG_LAMPS: add.call("og_lamp", q, 0.9)
	if crew_in():
		if vr.has_point(OG_GARRICK): ds.append({"y": OG_GARRICK.y, "k": "f", "f": draw_garrick.bind(tms)})
		if vr.has_point(OG_NESSA): ds.append({"y": OG_NESSA.y, "k": "f", "f": func():
			draw_circle(OG_NESSA + Vector2(0, 2), 12, Color(0, 0, 0, 0.2)); Art.person(self, "hl_F223", OG_NESSA, (P.pos - OG_NESSA).normalized() if P.pos.distance_to(OG_NESSA) < 110.0 else Vector2.UP, P.pos.distance_to(OG_NESSA) >= 110.0, tms * 0.6)})
	draw_zone_sorted(ds, f, tms)
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
	if G.is_dark():
		for q in OG_LAMPS: if vr.has_point(q): halo(Vector2(q) + Vector2(14, -58), 78.0 + 3.0 * sin(t * 4.0 + q.x), Color(1.0, 0.80, 0.46), 0.42)
		if vr.has_point(OG_LODGE): halo(OG_LODGE + Vector2(0, -40), 90.0, Color(1.0, 0.78, 0.44), 0.22)
	var wx: int = int(G.s.get("wx", 0))
	if wx == 3 or se == 3:
		for i in (150 if wx == 3 else 26): draw_circle(o + Vector2(fposmod(hash_f(i, 2) * 1400.0 + sin(t * 0.5 + float(i)) * 40.0 - t * (40.0 if wx == 3 else 10.0), 1340.0) - 30.0, fposmod(hash_f(i, 9) * 800.0 + t * (34.0 + hash_f(i, 5) * 40.0), 780.0) - 30.0), 1.2 + hash_f(i, 17) * 1.6, Color(1, 1, 1, 0.45 + hash_f(i, 23) * 0.3))
	elif wx > 0:
		for i in 90:
			var rp: Vector2 = o + Vector2(fposmod(hash_f(i, 2) * 1400.0 - t * 190.0, 1340.0) - 30.0, fposmod(hash_f(i, 9) * 800.0 + t * 760.0, 780.0) - 30.0)
			draw_line(rp, rp + Vector2(-4, 15), Color(0.78, 0.88, 1.0, 0.34), 1.5)
	else:
		for i in 16: draw_circle(o + Vector2(fposmod(hash_f(i, 31) * 1300.0 + t * 14.0, 1300.0), fposmod(hash_f(i, 33) * 740.0 + sin(t * 0.6 + float(i)) * 18.0, 720.0)), 1.6, Color(1.0, 0.96, 0.84, 0.22 + 0.14 * sin(t + float(i))))      # stone dust in the light

# ore in the crack, a nugget at a time, with the light going along it
func glow_line(pts: Array, live: bool, glow: float, t: float) -> void:
	for pass_n in 3:
		for i in pts.size() - 1:
			for k in 7:
				var u: float = (float(k) + 0.5) / 7.0
				var n: int = i * 7 + k
				var p: Vector2 = QY_SEAM + Vector2(pts[i]).lerp(pts[i + 1], u) + Vector2(hash_f(n, 3) - 0.5, hash_f(n, 5) - 0.5) * 12.0
				var r: float = 4.0 + floorf(hash_f(n, 7) * 3.0) * 2.0
				p = (p / 2.0).floor() * 2.0
				match pass_n:
					0:
						draw_rect(Rect2(p - Vector2(r, r * 0.8) - Vector2(4, 4), Vector2(r * 2.0 + 8.0, r * 1.6 + 8.0)), Color(0.17, 0.12, 0.10, 0.55))
						if live: draw_circle(p, r * 2.6, Color(1.0, 0.72, 0.28, 0.10 * glow))
					1: draw_rect(Rect2(p - Vector2(r, r * 0.8), Vector2(r * 2.0, r * 1.6)), Color("b8762c") if live else Color("6c5a48"))
					2:
						var w: float = maxf(0.0, sin(t * 2.0 - float(n) * 0.28)) if live else 0.0
						draw_rect(Rect2(p - Vector2(r, r * 0.8), Vector2(r * 1.4, r * 0.9)), Color("eab04c").lerp(Color("fff2b8"), w) if live else Color("887660"))

func draw_garrick(tms: float) -> void:
	draw_circle(OG_GARRICK + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
	if P.pos.distance_to(OG_GARRICK) < 110.0: Art.person(self, "hl_M421", OG_GARRICK, (P.pos - OG_GARRICK).normalized(), false, tms); return
	var k: float = fposmod(tms / 1000.0, 1.6)
	Art.hero_act(self, "hl_M421", OG_GARRICK, Vector2.LEFT, 5, mini(int(k / 0.7 * 6.0), 5) if k < 0.7 else 0, tool_wp("pick"))
	if k > 0.42 and k < 0.62: for i in 4: draw_rect(Rect2(OG_GARRICK + Vector2(-44.0 - float(i) * 7.0 * (k - 0.40) * 8.0, -36.0 + hash_f(i, int(tms / 1600.0)) * 14.0 - (k - 0.42) * 40.0), Vector2(3, 3)), Color("e8dcc0"))

func vx_draw_back() -> void:
	if room != "carvers": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	cave_back()
	# the plan, in red chalk
	var c: Vector2 = CV_ROOM_WALL + Vector2(0, -36)
	draw_arc(c, 1.0, 0, TAU, 4, Color(0.74, 0.26, 0.20, 0.8), 2.0)
	for i in 40: if i % 2 == 0: draw_line(c + Vector2(cos(float(i) / 40.0 * TAU) * 58.0, sin(float(i) / 40.0 * TAU) * 24.0), c + Vector2(cos(float(i + 1) / 40.0 * TAU) * 58.0, sin(float(i + 1) / 40.0 * TAU) * 24.0), Color(0.74, 0.26, 0.20, 0.7), 1.5)
	for i in 8:
		var q: Vector2 = c + Vector2(cos(float(i) / 8.0 * TAU + 0.35) * 58.0, sin(float(i) / 8.0 * TAU + 0.35) * 24.0)
		draw_rect(Rect2(q + Vector2(-4, -11), Vector2(8, 13)), Color(0.74, 0.26, 0.20, 0.9 if i != 4 or G.flag_get("eighth_done") else 0.35), i != 4 or G.flag_get("eighth_done"), -1.0 if i != 4 or G.flag_get("eighth_done") else 1.5)
	Art.piece(self, "cr_chest", CV_ROOM_BOX + Vector2(0, 6), 1.4)
	if not G.flag_get("eighth_haul"):
		for i in 3: draw_rect(Rect2(CV_ROOM_STONE + Vector2(-40.0 + float(i) * 32.0, -4), Vector2(10, 14)), Color("8a6040")); draw_rect(Rect2(CV_ROOM_STONE + Vector2(-40.0 + float(i) * 32.0, -4), Vector2(10, 3)), Color("b48656"))
		draw_set_transform(CV_ROOM_STONE + Vector2(-44, -20), PI * 0.5, Vector2.ONE); Art.piece(self, "og_eighth", Vector2(0, 0), 1.0, Color(0.94, 0.92, 0.96)); draw_set_transform(Vector2.ZERO)
	draw_seam(Vector2(920, 552), "qbc", "og_vein", Color(0.66, 0.80, 1.0))

func room_pieces(r: String) -> Array:
	if r == "carvers": return [["og_stack", 330, 566, 0.9, true], ["og_banker", 936, 404, 0.9, true], ["cc_rock2", 720, 570, 1.2, false]]
	return super(r)

# ---------------------------------------------------------------- where a line lands (v1.5)
# The float used to hang off the end of the rod at a fixed angle, so facing down it went up over your head, and on the
# river nothing turned you to face the water at all. Now every cast looks for open water round you, turns you to it and
# puts the float there; Art.rod draws the line to that spot.
func cast_water(p: Vector2) -> bool:
	match room:
		"":
			if ((p - (POND + Vector2(0, -18))) / Vector2(94, 88)).length() < 1.0: return true
			if river_d(p) < -6.0 and not on_bridge(p, 6.0) and not on_ford(p): return true
			if p.y < BAND_Y0: return duck_d(p) < -5.0
			return p.x > HB_X0 and p.x < W and p.y > sea_y(p.x) + 8.0 and not PIER.grow(8).has_point(p) and not JETTY.grow(8).has_point(p)
		"harbour": return p.y < 424.0 and p.y > 150.0 and absf(p.x - 640.0) < 370.0 and not Rect2(598, 280, 84, 170).has_point(p) and not Rect2(550, 280, 180, 48).has_point(p) and not Rect2(396, 330, 172, 72).has_point(p)
		"isle": return ((p - Vector2(640, 470)) / Vector2(285, 145)).length() > 1.12 and Rect2(270, 160, 740, 440).has_point(p)
		"skerry": return ((p - Vector2(640, 470)) / Vector2(350, 196)).length() > 1.04 and Rect2(30, 60, 1220, 560).has_point(p)
		"pasture": return ((p - PA_POND) / (PA_POND_R - Vector2(12, 10))).length() < 1.0 and p.distance_to(PA_MILL) > 44.0
		"thorn": return th_pool_e(p) < 0.92
		"cove":
			for q in CV_POOLS: if ((p - Vector2(q[0])) / Vector2(q[1])).length() < 0.82: return true
			return p.y > cove_sea(p.x) + 10.0 and p.y < CV.y - 20.0
		"seacave": return ((p - SC_POOL) / SC_POOL_R).length() < 0.86
		"ridge": return ((p - HR_TARN) / HR_TARN_R).length() < 0.94
		"hollow": return not hollow_land(p, 10.0) and p.y > 224.0 and p.x > 70.0 and p.x < SH.x - 80.0 and p.y < SH.y - 80.0
		"quarry": return ((p - OG_POOL) / OG_POOL_R).length() < 0.94
		"hart": return hart_water(p)
		"fen": return fen_water(p)
	return false
func fen_water(_p: Vector2) -> bool: return false       # world_fen.gd
func fen_floor(_p: Vector2) -> String: return "grass"

func hart_water(_p: Vector2) -> bool: return false      # world_hart.gd

func cast_open(q: Vector2) -> bool:
	for d in [Vector2.ZERO, Vector2(11, 0), Vector2(-11, 0), Vector2(0, 9), Vector2(0, -9)]: if not cast_water(q + d): return false
	return true

# the best spot for the float from where you stand: straight ahead if there's water ahead, otherwise the nearest water
# there is, whichever way that lies. INF if you're nowhere near any
func cast_spot(from: Vector2, face: Vector2) -> Vector2:
	var best := Vector2.INF
	var bc := 1e9
	for r in [78.0, 64.0, 92.0, 50.0, 106.0, 38.0, 122.0, 140.0, 160.0, 182.0]:
		for k in 24:
			var d := Vector2.from_angle(float(k) * TAU / 24.0)
			var c: float = absf(d.angle_to(face)) * 30.0 + absf(float(r) - 74.0) * 0.9
			if c < bc and cast_open(from + d * float(r)): bc = c; best = from + d * float(r)
	return best

func start_fish(sea: bool = false) -> void:
	cast_at = cast_spot(P.pos, P.face.normalized() if P.face != Vector2.ZERO else Vector2.DOWN)
	if cast_at != Vector2.INF: P.face = (cast_at - P.pos).normalized()
	super(sea)
