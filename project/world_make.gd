extends "res://world_year.gd"
# v4.2: storylines used to stop, every one of them, for "bring me four of these". Seventeen times. Now most of those are something you do:
#   work   a stage, or one of its `alts`, can have a "work" ({do, say x3, fin}): three swings of the timing bar, 2 hours, 8 energy, then it's
#          paid for and the story moves on (`St.npc_act`). It uses world_tale's `hand`, with id "work". Stop halfway and nothing's spent
#   mix    the four legendary baits are made in front of you, from what somebody's gran used to say (`MIX`). Get it right first go and
#          the fish comes sooner (flag mix_<fish>). Get it wrong and they just tell you
#   picks  five more questions (world_pick PICKS: basket, dark, stone, bow, newt)

func work_go(npc: String, sid: String, k: int, w: Dictionary) -> void:
	if float(G.s.en) < 10.0: toast("You're too tired to be any use. It'll keep till tomorrow.", 2.6); return
	hand = {"id": "work", "k": 0, "h": w, "npc": npc, "sid": sid, "alt": k}; hand_next()
func hand_next() -> void:
	if String(hand.get("id", "")) != "work" or int(hand.k) < 3: super(); return
	var hd: Dictionary = hand; hand = {}
	G.s.time = minf(float(G.s.time) + 2.0, 25.5); G.spend(8.0)
	if G.NPCS.has(String(hd.npc)): G.add_friend(String(hd.npc), 10)
	Sfx.play("levelup", -3.0); tell([["", String(hd.h.fin)]], work_paid.bind(hd))
func work_paid(hd: Dictionary) -> void:
	if int(hd.alt) >= 0: super.bridge_paid(String(hd.npc), String(hd.sid), int(hd.alt)); return
	var was: int = St.stage_i(String(hd.sid)); var r: Dictionary = St.npc_act(String(hd.npc), String(hd.sid)); G.save()
	tell(r.lines, func():
		if String(r.toast) != "": toast(String(r.toast), 4.0)
		pick_after(String(hd.sid), was))

func bridge_paid(npc: String, sid: String, k: int) -> void:
	var a: Dictionary = St.stage(sid).alts[k]
	if a.has("work"): work_go(npc, sid, k, a.work)
	else: super(npc, sid, k)
func story_talk(id: String) -> void:
	var so: Dictionary = St.npc_option(id); var sid: String = String(so.get("id", "")); var on: bool = sid != "" and St.status(sid) == "active"; var was: int = St.stage_i(sid) if sid != "" else -1
	if on and St.stage(sid).has("work") and String(St.stage(sid).do) == "bring" and St.can_bring(St.stage(sid)): work_go(id, sid, -1, St.stage(sid).work); return
	super(id)
	if on and MIX.has(sid) and was == 1 and St.stage_i(sid) == 2: dlg_done = mix_start.bind(sid)

# ---- the baits. `parts` is the right order; `no` is what they say if you reach for it too soon
const MIX := {
	"leg_dawn": {"who": "Wren", "ask": "Wren's rolled her sleeves up", "clue": [["Wren", "My gran had a rule for it. \"What holds goes in before what's held. And never a flower in a cold hand.\""], ["", "There's a bowl. She's put it in front of you, not in front of her."]],
		"parts": [["egg", "The egg", "She'd say, it's only a puddle yet. But it's the right puddle."], ["warm", "Warm your hands", "You hold them round the teapot. She nods at the teapot, as if it had done something clever."], ["heads", "The dandelion heads", "They go in, and they stay yellow."]],
		"no": {"heads": "They'd go brown on you. A cold hand's a frost, if you're a dandelion.", "warm": "What for? You've nothing to hold yet. Something's got to hold it first."}},
	"leg_lion": {"who": "Odo", "ask": "Odo's got the bucket", "clue": [["Odo", "Now. Smell sinks, and oil floats. You want it all the way down, so what goes in the bottom? And the sea goes in last, because the sea always has to have the last word."]],
		"parts": [["herring", "The herring", "It goes in with a slap. The gulls have all sat down in a row to watch."], ["squid", "The squid", "There's a rainbow on it already. Odo stirs it with a boat hook."], ["sea", "A jug of sea", "He pours it himself. He does it very politely."]],
		"no": {"squid": "It'll sit on the top. You'll have the finest-smelling bucket in the valley, and not a fish'll know.", "sea": "You've made soup. Tip it out. Last word, I said."}},
	"leg_queen": {"who": "Tolly", "ask": "Tolly's got Gran's bowl", "clue": [["Tolly", "She'd sing it. \"Crack before you crush it, crush before you carp.\" Then she'd laugh till she'd to sit down. I was six. I didn't get it. I'm still not sure I get it."]],
		"parts": [["crack", "Crack the hazelnuts", "One of them goes across the room. Tolly says that one's for Gran."], ["crush", "Crush them", "It smells like a cupboard you used to be allowed in."], ["carp", "The mirror carp", "In it goes. He's humming."]],
		"no": {"crush": "With the shells on? You'd do her teeth in. She's old.", "carp": "Not YET. It's the last word of the whole song."}},
	"leg_frost": {"who": "Wick", "ask": "Wick's opened a window", "clue": [["Wick", "The cold wants to go in first. It's slow, it needs the time. Then something red, so it can be seen. And you mustn't breathe on it until you're asked."], ["", "He's holding his own breath. He's been holding it since he started talking."]],
		"parts": [["root", "The winter root", "The spoon sticks to the bowl."], ["holly", "The holly", "Two red berries, with frost on them already."], ["breathe", "Breathe", "You both do. It goes white all over, all at once."]],
		"no": {"holly": "It'll only wilt. It's got nothing cold to sit on.", "breathe": "Not yet! I said! You've melted it. It's fine. I'll open the other window."}}}
var mix := {}
func mix_start(sid: String) -> void:
	mix = {"id": sid, "i": 0, "miss": 0}; tell(MIX[sid].clue, mix_ask)
func mix_ask() -> void:
	var m: Dictionary = MIX[mix.id]; var left: Array = m.parts.slice(int(mix.i)).map(func(p): return {"label": String(p[1]), "id": "mx_" + String(p[0])}); left.shuffle()      # (mx_: or the egg gets a picture and nothing else does)
	ask(String(m.ask) + ". What's first?" if left.size() == 3 else "And then?", left, func(c): mix_put(String(c).trim_prefix("mx_")))
func mix_put(c: String) -> void:
	var m: Dictionary = MIX[mix.id]; var p: Array = m.parts[int(mix.i)]
	if c != String(p[0]): mix.miss = int(mix.miss) + 1; Sfx.play("cancel"); tell([[String(m.who), String(m.no[c])]], mix_ask); return
	mix.i = int(mix.i) + 1; Sfx.play("water", -6.0); var rows: Array = [["", String(p[2])]]
	if int(mix.i) < 2: tell(rows, mix_ask); return
	rows.append(["", String(m.parts[2][2])]); var sid: String = String(mix.id); var good: bool = int(mix.miss) == 0; mix = {}      # there's only one thing left to do by then
	if good: G.set_flag("mix_" + sid); rows.append([String(m.who), "First go. You've done this before. ...You haven't? Well, then."])
	else: rows.append([String(m.who), "There. It's not a race."])
	G.add_friend(String(St.STORIES[sid].who), 8 if good else 4); G.save()
	tell(rows, func(): Sfx.play("success", -4.0); toast(("It's come out just right: the fish won't keep you waiting.  " if good else "") + "%s: %s" % [St.STORIES[sid].n, String(St.stage(sid).get("t", ""))], 5.0))
func mixed_for(water: String) -> bool: return G.LEGENDS.keys().any(func(k): return String(G.LEGENDS[k].water) == water and G.flag_get("mix_" + String(G.LEGENDS[k].story)) and G.season() == int(G.LEGENDS[k].se) and G.crops_of("bait_" + k) > 0)
func start_fish(sea: bool = false) -> void:
	super(sea)
	if not fs.is_empty() and fs.has("wait") and not fs.has("own") and not bool(fs.get("river", false)) and not bool(fs.get("wood", false)) and not bool(fs.get("tide", false)) and mixed_for(G.water_of(bool(fs.get("sea", false)), bool(fs.get("pond", false)))): fs.wait = float(fs.wait) * 0.5

# ---- what there is to see for it
const BOW := {"amber": Color(1.0, 0.74, 0.34), "green": Color(0.42, 1.0, 0.56)}
func bow_at() -> Vector2: return Vector2(JETTY.end.x + 186.0, JETTY.end.y - 52.0 + sin(float(Time.get_ticks_msec()) / 700.0) * 2.0)
func draw_lamp_glows(o: Vector2, k: float) -> void:
	super(o, k)
	if room != "" or G.pk("bow") == "" or not G.flag_get("lass_afloat") or St.stage_i("skerry") < 2 and St.status("skerry") != "done": return
	var b: Vector2 = bow_at(); if not Rect2(o, Vector2(1280, 720)).grow(140).has_point(b): return
	var l: Array = [[b, BOW.amber]] if G.pk("bow") == "amber" else [[b, BOW.green]] if G.pk("bow") == "green" else [[b + Vector2(-15, 0), BOW.amber], [b + Vector2(9, 0), BOW.green]]
	for q in l: halo(q[0], 62.0, q[1], 0.50 * k); draw_circle(q[0], 3.0, Color(q[1]).lightened(0.4))
	for q in l: for i in 4: draw_rect(Rect2(Vector2(q[0]) + Vector2(-5.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 300.0 + float(i)), 84.0 + float(i) * 11.0), Vector2(10 - i * 2, 2)), Color(q[1], 0.34 * k))

func newt_at() -> Vector2:      # where he ended up, in whichever map that is
	if St.status("lamps") != "done": return Vector2.INF
	match G.pk("newt"):
		"fen": return FE_LAMPS[1] + Vector2(-26, 14) if room == "fen" else Vector2.INF
		"crew": return FE_PUNT_WAY[0] + Vector2(34, 8) if room == "fen" and mode != "glide" and P.pos.distance_to(FE_PUNT_A) < P.pos.distance_to(FE_PUNT_B) else Vector2.INF
		"stay": return QUAY_HALL + Vector2(118, 26) if room == "" else Vector2.INF
	return Vector2.INF
func draw_newt(p: Vector2, hat: bool) -> void:
	var t: float = float(Time.get_ticks_msec()); var w: float = sin(t / 420.0); var c := Color("5a6b3a"); var up: float = 1.0 if fmod(t, 5200.0) < 700.0 else 0.0
	if hat: Art.piece(self, "hr_basket", p + Vector2(0, 12), 0.62)
	draw_set_transform(p, 0.0, Vector2(1.5, 1.5)); p = Vector2.ZERO      # he's small, but not that small
	for i in 4: draw_rect(Rect2(p + Vector2(-8.0 - float(i) * 3.0, -4.0 + roundf(w * float(i) * 0.7)), Vector2(4, 4 - (i / 2))), c)
	draw_rect(Rect2(p + Vector2(-7, -6), Vector2(14, 6)), c); draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 2)), Color("e08a3a")); draw_rect(Rect2(p + Vector2(6, -8 - up), Vector2(7, 6)), c.lightened(0.08)); draw_rect(Rect2(p + Vector2(10, -7 - up), Vector2(2, 2)), Color("1a1a1a"))
	for q in [Vector2(-5, 0), Vector2(5, 0)]: draw_rect(Rect2(p + q, Vector2(2, 2)), c.darkened(0.25))
	if hat: draw_rect(Rect2(p + Vector2(5, -10 - up), Vector2(9, 2)), Color("24304a")); draw_rect(Rect2(p + Vector2(7, -13 - up), Vector2(5, 3)), Color("24304a"))
	draw_set_transform(Vector2.ZERO)
func draw_zone_sorted(ds: Array, f: Font, tms: float) -> void:
	var n := newt_at()
	if n != Vector2.INF and room == "fen": ds.append({"y": n.y + 30.0, "k": "f", "f": func(): draw_newt(n, false)})
	super(ds, f, tms)
func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	var n := newt_at()
	if n != Vector2.INF and vis.grow(40).has_point(n): ds.append({"y": n.y + 4.0, "k": "vx", "w": "mk_newt"})
func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("w", "")) == "mk_newt": draw_newt(newt_at(), true)
	else: super(e, f, tms)
func find_target() -> Dictionary:
	var t: Dictionary = super(); var n := newt_at()
	if n != Vector2.INF and G.pk("newt") != "crew" and P.pos.distance_to(n) < 46.0 and (t.is_empty() or P.pos.distance_to(t.pos) > P.pos.distance_to(n)): return {"id": "mk:newt", "pos": n, "r": 46.0, "label": "The newt"}
	return t
func interact(t: Dictionary) -> void:
	if String(t.get("id", "")) != "mk:newt": super(t); return
	toast({"fen": "He looks at you. He looks at the lamp. He seems to think it's his.", "stay": "He's on duty. He doesn't like to chat."}[G.pk("newt")], 2.8)

# ---- the morning you've been here a year
func year_due() -> bool: return int(G.s.day) > G.YEAR_DAYS and int(G.s.day) <= G.YEAR_DAYS + 7 and not G.flag_get("year_told") and room == "" and area_of(P.pos) == "farm" and P.pos.distance_to(HOUSE_DOOR) < 420.0 and float(G.s.time) >= 6.5 and float(G.s.time) < 12.0 and int(G.s.wx) in [0, 3] and G.fest_key() == "" and not flying and not stage_on and not fe_on()
func year_scene() -> void:
	G.set_flag("year_told")
	travel(func():
		var c: Vector2 = HOUSE_DOOR + Vector2(6, 112); mounted = -1; fe_ring(c + Vector2(0, 6), 150.0, 66.0); P.pos = c; P.face = Vector2.DOWN; P.moving = false; cam_pos = P.pos; cam.position = cam_for(P.pos)
		cs_on_done = func(): travel(func():
			stage_clear(); fade_to = 0.0; G.s.en = float(G.max_en()); G.inv_add("crops", "turnip", 1)
			for id in G.NPCS: G.add_friend(id, 5)
			G.save(); toast("A year to the day. Full energy, +5 friendship with everybody, and one washed turnip.", 5.0), "iris", false)
		run_cs(sayl(year_rows()) + [{"t": "wait", "d": 0.5}]), "iris", false)
func year_rows() -> Array:
	var r: Array = [["", "There are ten people at your gate, all trying to look as if they were just passing."], ["Marta Reed", "A year. To the day. I'd got you down for four."], ["Brann the Smith", "Days."], ["Marta Reed", "He said you'd stop. I said, did you see that hoe? And he said, \"Did you see their face?\""],
		["", "She counts five gold into Brann's hand. She does it slowly, so that everybody can enjoy it."]]
	if G.flag_get("tales_done"): r.append(["Wick", "You said once you left the tap dripping, for the company. The first week. I've thought about that tap all year."])
	elif G.flag_get("wood_shared"): r.append(["Wick", "I was warm all winter. I just thought somebody should say it out loud."])
	else: r.append(["Wick", "I was going to say something. I'd written it down. It's in my other coat."])
	if G.flag_get("wn_done"): r.append(["Guildmaster Pip", "Signed in every night since the snow. I've checked. I check first thing. I have it with my tea."])
	if G.flag_get("ending"): r.append(["Elder Ashe", "I used to stand at the top of that lane and count who was left. I came up it this morning, and I forgot to."])
	else: r.append(["Elder Ashe", "There's been a light in that window for a year. You'll not know what that looks like from the other end of the lane. I do."])
	return r + [["", "Somebody's put something on the step, behind you. Nobody saw who."], ["", "It's a turnip. It's been washed."], ["", "Odo is looking very hard at the sky."]]
func vx_tick(dt: float) -> void:
	super(dt)
	if mode == "play" and not Tr.busy() and not test_mode and shot == "" and year_due(): year_scene()
