extends "res://world_quay.gd"
# ---------------------------------------------------------------- the ending (v1.0)
# When the fourth guardian falls chapter_check() moves to chapter 6 and `finale_ready()` holds until flag "ending".
# Then it's somewhere to go: the well in Lanternrest after dark, or Ashe at any hour ("It's done. All four of them").
# Part one, a choice (who lights the last lamp), part two, the credits over the valley, and home to bed.
# stage_all() stands the whole village in a ring for it, and for the wedding.

const FIRE_AT := Vector2(1230, 2646)      # clear of the well and the market stall
var stage_on := false
var glow := 0.0                # the lamps, at the end
var finale_step := ""          # "", "choose"

# ---- everybody, standing still for once
func stage_all(c: Vector2) -> void:
	npc_init()
	stage_on = true; G.staging = true
	var ids: Array = G.NPCS.keys()
	for i in ids.size():
		# an open ring: the near side is yours
		var a: float = deg_to_rad(118.0 + float(i) * (304.0 / float(ids.size() - 1)))
		var p: Vector2 = c + Vector2(cos(a) * 118.0, sin(a) * 84.0)
		for r in [1.0, 0.86, 1.14, 0.72]:
			p = c + Vector2(cos(a) * 118.0, sin(a) * 84.0) * r
			if not out_blocked(p): break
		npcs[ids[i]] = {"pos": p, "goal": "wellS", "at": "wellS", "path": [], "face": (c - p).normalized(), "moving": false, "mate": "", "spot": p, "spot_at": "wellS", "hold": 5.0}
	npc_bub.clear(); chat = {}
	dani.pos = c + Vector2(44, 96); dani.tgt = dani.pos; dani.face = Vector2.UP; dani.moving = false
	P.pos = c + Vector2(0, 100); P.face = Vector2.UP; P.moving = false

func stage_clear() -> void:
	stage_on = false; G.staging = false; glow = 0.0
	dani.pos = Vector2(1450, 700); dani.tgt = dani.pos
	npc_init()

func vx_npc_away(id: String) -> bool: return false if stage_on else super(id)

func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	if op.has("ashe"): ds.append({"y": Vector2(op.ashe).y, "k": "vx", "w": "opening"})
	if bool(op.get("lit", false)): ds.append({"y": HOUSE_DOOR.y + 2.0, "k": "vx", "w": "opening", "smoke": HOUSE_DOOR + Vector2(40, -262)})
	if stage_on and G.finale_fire: ds.append({"y": FIRE_AT.y + 14.0, "k": "vx", "w": "gather", "p": FIRE_AT + Vector2(0, 14), "nm": "na_firepit", "sc": 1.6})

# firelight, drawn over the dusk: and when the last lamp is lit, a good deal more of it
func draw_npc_bubbles(f: Font) -> void:
	if not op.is_empty():      # the opening: your own window lit, and Ashe's lamp
		var ol: float = 0.92 + 0.08 * sin(float(Time.get_ticks_msec()) / 210.0)
		if op.has("ashe"): for k in 16: draw_circle(Vector2(op.ashe) + Vector2(16, -18), (8.0 + float(k) * 5.6) * ol, Color(1.0, 0.80, 0.42, 0.026))
		if bool(op.get("lit", false)):
			for q in [Rect2(-90, -140, 24, 33), Rect2(58, -140, 24, 33), Rect2(-4, -128, 10, 11)]: draw_rect(Rect2(HOUSE_DOOR + q.position, q.size), Color(1.0, 0.80, 0.42, 0.50 * ol))
			for q in [-78.0, 70.0]: for k in 14: draw_circle(HOUSE_DOOR + Vector2(q, -112), (8.0 + float(k) * 5.0) * ol, Color(1.0, 0.76, 0.40, 0.020))
	if stage_on and G.finale_fire:
		var fl: float = 0.9 + 0.1 * sin(float(Time.get_ticks_msec()) / 170.0)
		for k in 7: draw_circle(FIRE_AT + Vector2(0, -8), (52.0 + float(k) * (30.0 + 34.0 * glow)) * fl, Color(1.0, 0.72 + 0.14 * glow, 0.36 + 0.2 * glow, 0.045 + 0.02 * glow))
	super(f)

# ---- the opening (v3.6.2): you walk up at dusk with the key, get a fire going, and Ashe comes up the lane with his lamp to see who's mad enough
var op := {}      # while it's on: "ashe" where he is, "af" which way he looks, "am" walking, "lit" the stove's going
const OP_UP := [Vector2(416, 1206), Vector2(376, 960), Vector2(376, 700)]
func cs_place(who: String, at: Vector2, face: Vector2, moving: bool, dt: float) -> void:
	if who == "ashe": op["ashe"] = at; op["af"] = face; op["am"] = moving; P.face = (at - P.pos).normalized() if at.distance_to(P.pos) < 260.0 else P.face
	else: super(who, at, face, moving, dt)

func start_intro() -> void:
	if G.hero_name() == "" and not test_mode and not soak: call_deferred("name_menu"); return
	G.s.intro = true
	op = {"lit": false}; G.s.time = 19.4; P.pos = OP_UP[0]; P.face = Vector2.UP
	var step: Vector2 = HOUSE_DOOR + Vector2(4, 48); var by: Vector2 = HOUSE_DOOR + Vector2(4, 128); var view: Vector2 = HOUSE_DOOR + Vector2(60, 44)
	run_cs([
		{"t": "title", "text": "logo|Chapter 1: A Bad Roof and Eleven Acres", "d": 5.0},
		{"t": "say", "who": "", "text": "The deed came in a brown envelope with a key taped inside. Eleven acres, a house with a bad roof, and a field nobody's turned in forty years."},
		{"t": "walk", "from": OP_UP[0], "to": OP_UP[1], "d": 1.9, "cam": true},
		{"t": "walk", "from": OP_UP[1], "to": OP_UP[2], "d": 2.0, "cam": true},
		{"t": "dark", "to": 1.0, "d": 1.0},
		{"t": "call", "f": func(): op = {"lit": true, "ashe": OP_UP[1], "af": Vector2.UP, "am": false}; G.s.time = 20.1; P.pos = step; P.face = Vector2.DOWN; P.moving = false; cam_pos = view},
		{"t": "dark", "to": 0.0, "d": 1.1},
		{"t": "say", "who": "", "text": "You got in at dusk. The kettle works. The bed's damp. It'll do."},
		{"t": "walk", "who": "ashe", "from": OP_UP[1], "to": by, "d": 2.2},
		{"t": "call", "f": func(): op["af"] = Vector2.UP; P.face = Vector2.DOWN},
		{"t": "say", "who": "Elder Ashe", "text": "Saw your chimney going. Nobody's lit that one since Aldric had the place, so I came up to see who was mad enough."},
		{"t": "say", "who": "Elder Ashe", "text": "Ashe. I keep the lamps in the village, which is a grand way of saying I carry oil about. Marta sells seed. Brann does anything iron."},
		{"t": "pan", "to": FARM_GATE + Vector2(0, 60), "d": 3.2},
		{"t": "say", "who": "Elder Ashe", "text": "Lanternrest's south, down the forest road. Small place. We'll all have opinions about you by Thursday."},
		{"t": "pan", "to": TGATE_F + Vector2(-60, -40), "d": 3.2},
		{"t": "say", "who": "Elder Ashe", "text": "East, over the river, there's an old temple. Some evenings it hums. I've never liked the tune."},
		{"t": "say", "who": "", "text": "He says it the way people say things they'd rather you didn't ask about."},
		{"t": "pan", "to": view, "d": 2.4},
		{"t": "say", "who": "Elder Ashe", "text": "Go and listen to it when you've the nerve. Nothing in this valley makes much sense until you do."},
		{"t": "say", "who": "Elder Ashe", "text": "Not tonight, though. Turn a bit of that field first. Something in the ground beats something in your head."},
		{"t": "walk", "who": "ashe", "from": by, "to": OP_UP[1], "d": 2.2},
		{"t": "dark", "to": 1.0, "d": 1.0},
	])
	cs_on_done = opening_done

# the first morning, however you got here (seen through or skipped)
func opening_done() -> void:
	op = {}; G.s.time = 7.0; P.pos = HOUSE_DOOR + Vector2(0, 66); P.face = Vector2.DOWN; P.moving = false
	cam_pos = P.pos; fade = 1.0; fade_to = 0.0
	call_deferred("tutorial_offer")

func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("w", "")) != "opening": super(e, f, tms); return
	if e.has("smoke"):
		for k in 6:
			var pr: float = fmod(tms / 2600.0 + float(k) / 6.0, 1.0)
			draw_circle(Vector2(e.smoke) + Vector2(sin(tms / 1100.0 + float(k)) * 8.0 * pr + pr * 14.0, -pr * 74.0), 4.0 + pr * 11.0, Color(0.78, 0.76, 0.76, (1.0 - pr) * 0.42))
		return
	var at: Vector2 = op.ashe
	draw_circle(at + Vector2(0, 2), 12, Color(0, 0, 0, 0.22)); Art.person(self, G.npc_sheet("ashe"), at + Vector2(0, 8), op.get("af", Vector2.DOWN), bool(op.get("am", false)), tms)
	Art.piece(self, "tf_lampo", at + Vector2(17, 6), 0.8)

# ---- getting there
func vx_tick(dt: float) -> void:
	super(dt)
	if test_mode or soak or mode != "play" or shot != "": return
	if finale_step == "choose": finale_choice(); return
	if not bool(G.s.intro) and G.hero_name() == "": start_intro(); return      # backing out of "What is your name?" just asks again
	if finale_ready() and room == "" and P.pos.distance_to(NODES["wellS"]) < 230.0 and (float(G.s.time) >= 18.0 or float(G.s.time) < 3.0): travel(start_ending, "iris", false)

func vx_npc_items(id: String, its: Array) -> void:
	super(id, its)
	if id == "ashe" and finale_ready(): its.insert(0, {"label": "It's done. All four of them.", "id": "finale"})

func vx_npc_pick(id: String, c: String) -> bool:
	if c == "finale": travel(start_ending, "iris", false); return true
	return super(id, c)

func says(who: String, text: String) -> Dictionary: return {"t": "say", "who": who, "text": text}

func start_ending() -> void:
	if mounted >= 0: mounted = -1
	flying = false; room = ""; room_via = {}
	G.s.time = 19.5; G.s.wx = 0
	G.finale_fire = true
	stage_all(FIRE_AT)
	cam_pos = P.pos; cam.position = cam_for(P.pos)
	var home: bool = G.married()
	var st: Array = [
		{"t": "title", "text": "Lanternrest|After dark", "d": 3.0},
		says("", "They've lit every lamp in the village. Somebody's put one in your window as well. You can just see it, up past the wall."),
		says("Elder Ashe", "Sit, if you like. This is shorter than people expect."),
		says("Elder Ashe", "Somebody rang the bell. That's the part I leave out. We were frightened of being forgotten, and we'd built a thing that couldn't forget, and one of us rang it."),
		says("Elder Ashe", "It took everyone who answered and it kept them. As cards. Aldric, holding his door. Veyra and her ship. A woman with a seed in her fist. It thought that was what we'd asked for."),
		says("Elder Ashe", "And there was one card with no number on it, and nobody could make it do anything, so I put it in my coat. That was fifty years ago."),
		says("", "He takes it out. It isn't a picture of anything. It's warm, and the thread in your palm leans towards it like a plant to a window."),
		says("Elder Ashe", "It was never a card. It's the way out. All it ever wanted was somebody who'd been to the bottom and still wanted to come home."),
		says("Wick", "I drew that once. I drew what it felt like. I thought I'd made it up."),
		says("Brann the Smith", "Well. Light it, then."),
		says("Marta Reed", "Not before he's said who's doing it. You can't just light a thing like that. There should be a bit of ceremony. I've brought a pie."),
	]
	if G.flag_get("lantern_lit"): st.insert(9, says("Odo the Harbour Master", "It'll want a lamp. A proper one. I've brought the harbour's. She can spare it for a night."))
	if G.flag_get("lass_afloat"): st.append(says("Tolly the Diver", "I came by boat. I just want that noted."))
	cs_on_done = func(): finale_step = "choose"
	run_cs(st)

func finale_choice() -> void:
	finale_step = "choose"
	var its: Array = [{"label": "I'll do it", "id": "me"}, {"label": "Ashe should. He's carried it this far", "id": "ashe"}, {"label": "All of us, together", "id": "all"}]
	if G.married(): its.insert(2, {"label": "Dani. She's the one I came home to", "id": "dani"})
	open_menu("Who lights the last lamp?", its, func(c):
		finale_step = ""
		G.s["finale_who"] = String(c)
		call_deferred("finale_two", String(c))
		return false)

const PATH_END := [Vector2(1240, 2600), Vector2(1240, 2440), Vector2(2010, 2700), Vector2(2900, 2500), Vector2(3402, 2515), Vector2(4061, 2700), Vector2(4500, 3100), Vector2(3700, 3500), Vector2(3640, 3900), Vector2(3950, 4300), Vector2(4500, 4300), Vector2(5000, 4260)]

func finale_two(who: String) -> void:
	G.set_flag("ending"); G.s.chapter = maxi(int(G.s.chapter), 6)
	var c: Vector2 = FIRE_AT
	var act: String = {"me": "You put your palm flat on the card. The thread goes in without a sound, like a stitch being finished.",
		"ashe": "You take Ashe's hand and close it round the card, and the thread goes from your palm to his. He doesn't say anything for once.",
		"dani": "Dani takes the card out of Ashe's hand, and your hand in her other one. \"Right,\" she says. \"Home time.\"",
		"all": "It takes some organising. Brann holds the card, because his hands don't shake. Everyone else holds Brann. Marta holds the pie."}.get(who, "")
	var st: Array = [
		says("", act),
		{"t": "call", "f": func(): glow = 1.0; Sfx.play("levelup", 2.0); fx_burst(c, Color("ffe08a"), 30, 150.0, 90.0); shake(3.0)},
		{"t": "flash", "d": 1.2},
		says("", "Every lamp in Lanternrest goes up at once, and then every lamp in the valley, and for a moment, a long way down, so do the ones that went out fifty years ago."),
		{"t": "call", "f": func():
			for k in 4: fx_burst(c + Vector2(cos(float(k) * TAU / 4.0), sin(float(k) * TAU / 4.0) * 0.6) * 90.0, EL_COL[k], 16, 90.0, 70.0)},
		says("", "They come up the Cinder Stair in no hurry. A king with his hands empty. A captain, and a whole ship's company behind her. A woman who stops to look at the turnips."),
		says("", "None of them stay. That was never what it was for. But each of them, going by, puts a hand on the well, the way you'd touch a doorframe on your way out."),
		says("Fenn the Curator", "I'm not going to write this one down. I don't think I'd get it right."),
		says("Bree the Stablekeeper", "The dog's wagging. She knows every one of them."),
		says("Wren the Beekeeper", "Listen. The bees are up. It's the middle of the night and the bees are up."),
		says("Guildmaster Pip", "That's everyone. I've counted. I've never once got to say that. That's everyone."),
	]
	if G.married(): st.append(says("Dani", "Come on, you. You've been to the bottom of the world and you've still got mud on my floor."))
	else: st.append(says("Dani", "You did all right, you know. For somebody who bought a farm out of a brown envelope."))
	st.append_array([
		says("Elder Ashe", "The gate'll stay open. There's always more down there, and there'll always be somebody who wants to look. But nobody's kept any more. Go down if you like. Only come back to the lamps."),
		says("Elder Ashe", "They like being remembered."),
		{"t": "title", "text": "SUMMONFORGE DESCENT|The Last Calling, answered", "d": 4.5},
		{"t": "roll", "d": 58.0, "lines": credit_lines(), "path": PATH_END},
		{"t": "title", "text": "The end|The turnips still want watering in the morning.", "d": 4.5},
	])
	cs_on_done = finale_home
	G.save()
	run_cs(st)

func credit_lines() -> Array:
	var nm: String = G.hero_name() if G.hero_name() != "" else "You"
	var d: int = int(G.s.day)
	var out: Array = ["# Summonforge Descent", "A game by Jon", "", "", "# With", "%s, who bought a farm" % nm, "Dani, who made it one", "Elder Ashe, who kept the lamps", "Marta Reed, who kept the shop", "Brann the Smith, who said very little",
		"Wick, who worried", "Tolly the Diver, who came back to the water", "Odo the Harbour Master, who lit it" if G.flag_get("lantern_lit") else "Odo the Harbour Master, who means to light it", "Fenn the Curator, who labelled the door", "Bree the Stablekeeper, and everyone who bit her",
		"Wren the Beekeeper, and the bees", "Guildmaster Pip, who counted everybody back", "", "# Your valley", "%d days, and %d of them wet" % [d, _wet_days()],
		"%d crops brought in" % G.stat("harvest"), "%d fish landed" % G.stat("fish"), "Floor %d of the Descent" % int(G.s.descent_best), "The Valley Record at %d%%" % int(floor(G.valley_pct())), "", "# Made with",
		"The Godot Engine, MIT licence", "Code written with Claude, an AI assistant from Anthropic", "Art and sound by the makers named under Credits", "in the Options menu, with thanks", "", "", "# Thank you for playing"]
	return out

func _wet_days() -> int:
	var today: int = int(G.s.day); var n := 0
	for k in range(1, today + 1):
		G.s.day = k
		if G.roll_weather() in [1, 2]: n += 1
	G.s.day = today
	return n

# home, to bed, and up to a perfectly ordinary morning
func finale_home() -> void:
	G.finale_fire = false
	stage_clear()
	toast("", 0.0)
	G.s["epilogue"] = 1
	if test_mode: room = ""; mode = "play"; return
	sleep_now()

# the wedding has the same guests
func wedding_cs() -> void:
	G.finale_fire = false
	stage_all(FIRE_AT)
	super()
	P.pos = FIRE_AT + Vector2(-16, 10); P.face = Vector2.RIGHT; dani.pos = FIRE_AT + Vector2(20, 10); dani.face = Vector2.LEFT
	cs_on_done = stage_clear
