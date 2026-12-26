extends "res://world_reach.gd"
# ---------------------------------------------------------------- what the valley does next (v1.1)
#   Valley works   the works board on the Square: four things everybody mends together (rules: G.WORKS)
#   Later stories  the Skerry, Brann's father's beacon, Wick in the dark, Pip's stone (words: stories.gd)
#   Vows           the vow stone in the choir (rules: G.VOWS)
#   Small days     day 4 of each season, out where the season's best looked at (G.EVENTS)
#   Lamp hooks     twelve, one for each corner of the valley
#   The pin        one thing to keep an eye on, under the goal; and villagers on the map

const WORKS_BOARD := Vector2(1126, 2782)
const LONG_TABLE := Vector2(1424, 2806)
const NAME_STONE := Vector2(6480, 3790)
const ROAD_LAMPS := [Vector2(1100, 1640), Vector2(1262, 1700), Vector2(1100, 1770), Vector2(1096, 2016), Vector2(1264, 2040), Vector2(1122, 2140), Vector2(1122, 2262)]
const ROAD_BEDS := [Vector2(1052, 1702), Vector2(1276, 1772), Vector2(1080, 2074), Vector2(1258, 2196)]
# [room, where, whose it was]
const HOOKS := [["", Vector2(330, 660), "By the farmhouse. Aldric's, so he could find the door."], ["", Vector2(1880, 2150), "On North Lane. For whoever was walking the baby."], ["", Vector2(3640, 2420), "At the ford, so you'd see the stones."],
	["", Vector2(4560, 2210), "On Fenn's hill. The observatory asked them to put it out. They didn't."], ["", Vector2(4210, 4180), "Lantern Quay. The spare."], ["", Vector2(6810, 3690), "Delvers' Landing. For the ones coming up."],
	["thorn", Vector2(620, 900), "Thornwood, by the oak. The woodcutter's."], ["cove", Vector2(250, 330), "Tidal Cove, above the tide. T.B."], ["ridge", Vector2(500, 520), "Outside the bothy."], ["ridge", Vector2(2760, 480), "By the goods line, for late baskets."],
	["hollow", Vector2(1130, 1120), "Sunken Hollow, on the south isle. Somebody used to come down here to be quiet."], ["hollow", Vector2(1760, 900), "Sunken Hollow, by the jetty."]]
const SKERRY_BELL := Vector2(760, 380)
const EV_AT := {"sunrise": Vector2(2120, 446), "firefly": Vector2(1056, 1110), "supper": LONG_TABLE + Vector2(0, 26), "sledge": Vector2(2560, 470)}

# ---------------------------------------------------------------- targets
func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.distance_to(WORKS_BOARD) < 140.0:
		var rd: bool = G.WORK_ORDER.any(func(w): return G.work_ready(w))
		list.append({"id": "wk:board", "pos": WORKS_BOARD + Vector2(0, 14), "r": 62.0, "label": "The works board%s" % ("  (one's ready!)" if rd else "")})
	if G.work_done("table") and pp.distance_to(LONG_TABLE) < 220.0: list.append({"id": "wk:table", "pos": LONG_TABLE + Vector2(clampf(pp.x - LONG_TABLE.x, -110, 110), 20), "r": 58.0, "label": "Supper at the Long Table" if supper_ready() else "The Long Table"})
	if G.flag_get("names_done") or names_up():
		if pp.distance_to(NAME_STONE) < 120.0: list.append({"id": "wk:names", "pos": NAME_STONE + Vector2(0, 14), "r": 58.0, "label": "Read the stone"})
	hook_targets(list, pp)
	ev_targets(list, pp)

func names_up() -> bool: return St.status("names") == "active" and St.stage_i("names") == 4

func hook_targets(list: Array, pp: Vector2) -> void:
	for i in HOOKS.size():
		if String(HOOKS[i][0]) == room and pp.distance_to(HOOKS[i][1]) < 90.0 and not G.flag_get("hook_%d" % i): list.append({"id": "wk:hook:%d" % i, "pos": Vector2(HOOKS[i][1]) + Vector2(0, 10), "r": 50.0, "label": "An old lamp hook"})

func ev_targets(list: Array, pp: Vector2) -> void:
	var e: Dictionary = G.ev_now()
	if e.is_empty() or String(e.room) != room or G.ev_done(): return
	var at: Vector2 = EV_AT[e.id]
	if pp.distance_to(at) < 160.0: list.append({"id": "wk:ev", "pos": at + Vector2(0, 16), "r": 84.0, "label": "%s: %s" % [e.n, String(e.act).to_lower()]})

func vx_world_interact(id: String) -> bool: return works_interact(id) or super(id)

func ridge_targets(l: Array, pp: Vector2) -> void:
	super(l, pp); hook_targets(l, pp); ev_targets(l, pp)
	if pp.distance_to(HR_BEACON) < 140.0: l.append({"id": "wk:beacon", "pos": HR_BEACON + Vector2(0, 22), "r": 66.0, "label": "The High Beacon" + ("" if G.work_done("beacon") else "  (dark)")})

func hollow_targets(l: Array, pp: Vector2) -> void:
	super(l, pp); hook_targets(l, pp); ev_targets(l, pp)

func cove_targets(l: Array, pp: Vector2) -> void:
	super(l, pp); hook_targets(l, pp)

func vx_owns(r: String) -> bool: return r == "skerry" or super(r)

func vx_room_target(pp: Vector2) -> Dictionary:
	if room == "skerry":
		var l: Array = [{"id": "sk:out", "pos": Vector2(640, 596), "r": 74.0, "label": "Back into the boat"}, {"id": "sk:bell", "pos": SKERRY_BELL + Vector2(0, 16), "r": 70.0, "label": "Ring the bell"},
			{"id": "sk:fish", "pos": Vector2(360, 460), "r": 74.0, "label": "Fish off the rocks"}]
		if int(G.s.get("skerry_wood", -1)) != int(G.s.day): l.append({"id": "sk:wood", "pos": Vector2(500, 520), "r": 56.0, "label": "Gather the driftwood"})
		return pick_target(l, pp)
	var b: Dictionary = super(pp)
	if room == "thorn":
		var l2: Array = []
		hook_targets(l2, pp)
		if not l2.is_empty() and pp.distance_to(l2[0].pos) < 50.0 and (b.is_empty() or pp.distance_to(l2[0].pos) < pp.distance_to(b.pos)): return l2[0]
	return b

func vx_blocked(p: Vector2) -> bool:
	if room == "skerry": return ((p - Vector2(640, 470)) / Vector2(300, 150)).length() > 1.0 or ((p - (SKERRY_BELL + Vector2(0, -8))) / Vector2(44, 18)).length() < 1.0
	return super(p)

func lx_rounds() -> Array:
	var r: Array = super()
	r.append([WORKS_BOARD + Vector2(0, -8), 24.0])
	if G.flag_get("names_done") or names_up(): r.append([NAME_STONE + Vector2(0, -8), 24.0])
	if G.work_done("road"): for p in ROAD_LAMPS: r.append([p + Vector2(0, -4), 10.0])
	return r

func lx_solids() -> Array:
	var s: Array = super()
	if G.work_done("table"): s.append(Rect2(LONG_TABLE + Vector2(-118, -46), Vector2(236, 46)))
	return s

func vx_interact(id: String) -> bool:
	if id.begins_with("wk:"): return works_interact(id)
	match id:
		"sk:out": reach_to("", QUAY_HULL + Vector2(-40, 24), Vector2.UP, "iris"); return true
		"sk:bell": skerry_bell(); return true
		"sk:fish": P.face = Vector2.LEFT; start_fish(true); return true
		"sk:wood": G.s["skerry_wood"] = int(G.s.day); G.inv_add("crops", "driftwood", 2); got("+2 Driftwood"); Sfx.play("plant"); return true
	var was: bool = id == "sh:fish" or id == "hr:fish"
	var ok: bool = super(id)
	if was and id == "sh:fish" and G.work_done("choir") and G.is_dark() and fs.has("wait"): fs.wait = float(fs.wait) * 0.7
	return ok

func works_interact(id: String) -> bool:
	if id.begins_with("wk:hook:"):
		var i: int = int(id.substr(8))
		var m: String = G.hook_light(i)
		Sfx.play("levelup", -8.0); fx_burst(Vector2(HOOKS[i][1]) + Vector2(8, -42), Color("ffe08a"), 12, 70.0, 50.0); G.save()
		say_lines([{"who": "", "text": String(HOOKS[i][2])}, {"who": "", "text": m}]); return true
	match id:
		"wk:board": works_menu(); return true
		"wk:table":
			if not supper_ready():
				toast("Supper's of an evening, from five. Once a week, or Marta says it stops being nice." if int(G.s.get("supper_wk", -1)) != G.week() else "You've had your supper this week. There's always bread, though.", 3.0); return true
			G.s["supper_wk"] = G.week(); G.s.time += 1.0; G.s.en = float(G.max_en())
			for n in G.NPCS: G.add_friend(n, 3)
			Sfx.play("heal")
			say_lines([{"who": "", "text": ["Someone passes you a bowl before you've sat down. It's soup. It's always soup, and it's never the same soup.", "Pip's telling the one about the ladder. Everybody knows how it ends, and everybody waits for it.", "You get the end next to Odo. He doesn't talk, and halfway through he gives you his roll.", "Bree's brought the goat. The goat has a chair."][G.week() % 4]},
				{"who": "", "text": "(Full energy. +3 friendship with everybody.)"}])
			G.save(); return true
		"wk:names":
			var l: Array = [{"who": "The stone", "text": "Two hundred and six names, in Brann's square letters and Fenn's spelling. ALDRIC. VEYRA, AND ALL HER COMPANY. A woman who only gave her name as THORN."}, {"who": "The stone", "text": {"step": "And along the bottom, a bit smaller: MIND THE STEP.", "room": "And along the bottom there's a strip nobody's touched, as deep as your hand. There's a chisel lying on it, in case."}.get(G.pk("stone"), "And along the bottom: ALL PRESENT.")}]
			if names_up(): l.append({"who": "Guildmaster Pip", "text": "The dog's in there and all. Third row. Don't tell Fenn, I had Brann slip it in."})
			say_lines(l, func():
				var t: String = St.bump("names_read")
				if t != "": toast(t, 4.0); G.save())
			return true
		"wk:beacon":
			if G.work_done("beacon"): say_lines([{"who": "", "text": "It roars, quietly. If you stand close you can read five names round the inside of the rim, with the fire going past them." if G.flag_get("rota_done") else "It roars, quietly. You can feel it on your face from here."}]); return true
			say_lines([{"who": "", "text": "A tower with a cut stair, and an iron basket on top with nothing in it but snow."},
				{"who": "", "text": "It'd take more than you to light this. There's a sheet for it on the works board, down on the Square." if not G.work_begun("beacon") else "The work's begun. The sheet's on the works board, down on the Square."}]); return true
		"wk:ev": ev_join(); return true
	return false

# ---------------------------------------------------------------- the works board
func works_menu() -> void:
	var its: Array = []
	for w in G.WORK_ORDER:
		var st: String = "done" if G.work_done(w) else ("not yet: %s" % G.work_hint(w) if not G.work_open(w) else ("not started" if not G.work_begun(w) else ("READY" if G.work_ready(w) else "under way")))
		its.append({"label": "%s  (%s)" % [G.WORKS[w].n, st], "id": w})
	its.append({"label": "Leave it", "id": "no"})
	open_menu("The works board  (%d of %d done)" % [G.works_done(), G.WORK_ORDER.size()], its, func(c):
		if String(c) != "no": call_deferred("work_menu", String(c))
		return false)

func work_menu(id: String) -> void:
	var w: Dictionary = G.WORKS[id]
	if G.work_done(id): say_lines([{"who": w.n, "text": w.d}, {"who": "", "text": "Done, and signed by everybody. %s" % w.perk}]); return
	if not G.work_open(id): say_lines([{"who": w.n, "text": w.d}, {"who": "", "text": "Somebody's pencilled in the corner: \"%s\"." % G.work_hint(id)}]); return
	if not G.work_begun(id):
		open_menu("%s, at %s" % [w.n, w.at], [{"label": "Put your name down for it", "id": "y"}, {"label": "Not yet", "id": "no"}], func(c):
			if c == "y": G.work_begin(id); Sfx.play("open"); G.s["pin"] = {"k": "work", "id": id}; G.save(); call_deferred("work_menu", id)
			return false)
		return
	if G.work_ready(id): work_done_scene(id); return
	var its: Array = []
	for i in w.shares.size():
		var sh: Dictionary = w.shares[i]
		var have: int = G.work_have(id, i)
		var can := 0
		for e in G.work_can(id, i): can += int(e[1])
		var tail: String = "done" if have >= int(sh.n) else ("%d of %d" % [have, int(sh.n)] + ("   give %d" % can if can > 0 else ""))
		its.append({"label": "%s   %s" % [String(sh.t), tail], "id": "s%d" % i})
	its.append({"label": "Pinned under your goal" if G.s.get("pin", {}).get("id", "") == id else "Pin it under your goal", "id": "pin"})
	its.append({"label": "Back", "id": "back"})
	open_menu(String(w.n), its, func(c):
		if String(c) == "back": call_deferred("works_menu"); return false
		if String(c) == "pin": G.s["pin"] = {"k": "work", "id": id}; call_deferred("work_menu", id); return false
		if not String(c).begins_with("s"): return false
		work_share(id, int(String(c).substr(1)))
		return false)

# what's about to go is always listed, and always asked about, before it goes
func work_share(id: String, i: int) -> void:
	var sh: Dictionary = G.WORKS[id].shares[i]
	if G.work_have(id, i) >= int(sh.n): toast("That share's in.", 1.6); call_deferred("work_menu", id); return
	if String(sh.k) == "floors": toast("Every Descent floor you clear counts, from the day you signed. %d of %d so far." % [G.work_have(id, i), int(sh.n)], 3.5); return
	if String(sh.k) == "swaps": toast("Trade at the fish market on Lantern Quay. %d of %d so far." % [G.work_have(id, i), int(sh.n)], 3.5); return
	var can: Array = G.work_can(id, i)
	if can.is_empty():
		toast({"crops": "Anything you've grown will do. You've none on you.", "kcrop": "It wants a crop it hasn't had yet.", "kfish": "It wants a kind of fish it hasn't had yet.", "stone": "You've no stone on you."}.get(String(sh.k), "You've none on you."), 2.5); return
	var parts: Array = []
	for e in can.slice(0, 5): parts.append("%d %s" % [int(e[1]), "stone" if String(e[0]) == "stone" else G.item_name(String(e[0])).to_lower()])
	if can.size() > 5: parts.append("%d more kinds" % (can.size() - 5))
	open_menu("Give " + ", ".join(parts) + "?", [{"label": "Give them", "id": "y"}, {"label": "Keep them", "id": "no"}], func(c):
		if c == "y":
			var n: int = G.work_give(id, i)
			Sfx.play("coin"); toast("%d in. (%d of %d)" % [n, G.work_have(id, i), int(sh.n)], 2.0); G.save()
		call_deferred("work_menu", id)
		return false)

func work_done_scene(id: String) -> void:
	var w: Dictionary = G.WORKS[id]
	travel(func():
		G.work_finish(id)
		if G.s.get("pin", {}).get("id", "") == id: G.s["pin"] = {}
		if room == "": _build_solids(); unstick()
		Sfx.play("levelup"); shake(2.0)
		var l: Array = [{"who": w.n, "text": w.done[0]}, {"who": "", "text": w.done[1]}, {"who": "", "text": "(%s +6 friendship with everybody.)" % w.perk}]
		if G.flag_get("works_all"): l.append({"who": "Elder Ashe", "text": "That's the board empty. I've never seen it empty. ...I expect somebody'll think of something."})
		say_lines(l); G.save(), "iris", false)

func supper_ready() -> bool: return float(G.s.time) >= 17.0 and float(G.s.time) < 23.0 and int(G.s.get("supper_wk", -1)) != G.week()

# ---------------------------------------------------------------- later stories
func bothy_log() -> void:
	if St.status("rota") == "active" and St.stage_i("rota") == 1:
		say_lines([{"who": "", "text": "You turn back through it, fifty years, to one page with the corner folded down."},
			{"who": "Logbook", "text": "\"Beacon dark at eight. Went up. Couldn't hold it on my own. J. PELL.\" \"Went up. Couldn't hold it. O. HARROW.\" \"Went up. E. STANNARD.\" \"Went up. W. STANNARD, his brother.\""},
			{"who": "Logbook", "text": "And under those, in all four hands at once, as if they'd passed the pencil round: \"Keeper A. BRANNOCK, present. It's a boy.\""}], func():
				var t: String = St.bump("rota_log")
				if t != "": toast(t, 4.0); G.save())
		return
	super()

func vx_scene_enter(r: String) -> void:
	super(r)
	if r == "hollow" and G.is_dark() and St.status("lilies") == "active" and St.stage_i("lilies") == 2: call_deferred("wick_night")

const WICK_AT := Vector2(980, 800)
var wick_here := false
func wick_night() -> void:
	if room != "hollow": return
	wick_here = true
	P.pos = WICK_AT + Vector2(70, 0); P.face = Vector2.LEFT; cam.position = cam_for(P.pos)
	say_lines([{"who": "", "text": {"song": "You hear him before you see him. It's the badger song. He's stopped at the end of a line, and he's waiting. So you sing the next one.", "lamps": "There's a row of little lamps, all the way in from the steps. He's at the far end of them, holding the last one.", "me": "He's standing right at the edge with his eyes shut. \"Is that you?\" he says. \"Good. I'm terrified. How are you?\""}.get(G.pk("dark"), "You hear him before you see him. He's singing, very quietly, about a badger.")}, {"who": "Wick", "text": "Oh, thank goodness. I've been here an hour. Something plopped."},
		{"who": "Wick", "text": "No, stay there. Look. Don't look at me, look at the water."}, {"who": "", "text": "It's just gone ten somewhere. All along the edge of the court the lilies are opening, one and then another and then too many to count, and every one of them's lit from the inside."},
		{"who": "Wick", "text": "..."}, {"who": "Wick", "text": "You'd never see that in the day, would you. You'd never know. You'd walk straight past it and think, that's a leaf."},
		{"who": "Wick", "text": "I'm still scared, by the way. It's just not the main thing."}], func():
			wick_here = false
			G.inv_add("crops", "moonlily", 2)
			var t: String = St.bump("wick_night")
			toast(t if t != "" else "+2 moon lilies", 4.5); G.save())

func skerry_open() -> bool: return G.flag_get("skerry_open") or (St.status("skerry") == "active" and St.stage_i("skerry") == 3)

func quay_sail() -> void:
	if not (sail_ready() and skerry_open()): super(); return
	open_menu("Odo and Tolly are casting off", [{"label": "Out along the coast", "id": "coast"}, {"label": "Round the point, to the Skerry", "id": "sk"}, {"label": "Wave them off", "id": "no"}], func(c):
		if c == "coast": call_deferred("sail_coast")
		elif c == "sk": call_deferred("sail_skerry")
		return false)

func sail_coast() -> void: super.quay_sail()

func sail_skerry() -> void:
	travel(func():
		room_via = {}; room = "skerry"; room_out = QUAY_HULL + Vector2(-40, 24); reach_by = "boat"
		P.pos = Vector2(640, 566); P.face = Vector2.UP
		G.s.time = maxf(float(G.s.time), minf(float(G.s.time) + 0.5, 21.0))
		var first: bool = not G.flag_get("skerry_seen")
		G.set_flag("skerry_seen")
		if first: say_lines([{"who": "", "text": "It's hardly an island. It's a rock with a bit of beach stuck to it, and a lot of sky."}, {"who": "Tolly", "text": "Smaller than I remember. I'd got it down as a mountain."}])
		G.save(), "iris", false)

func skerry_bell() -> void:
	Sfx.play("bell"); shake(1.5)
	fx_burst(SKERRY_BELL + Vector2(0, -44), Color("ffe6a0"), 10, 90.0, 40.0)
	if St.status("skerry") == "active":
		say_lines([{"who": "", "text": "It's a small bell, for how far it goes. It goes out over the water and it doesn't come back."}, {"who": "Tolly", "text": "That's her."},
			{"who": "", "text": "Nobody says anything for a while. Odo's got his hat off."}, {"who": "Tolly", "text": "I thought it'd sound like that night. It doesn't. It sounds like dinner."},
			{"who": "Odo", "text": "She was always rung for dinner."}, {"who": "Tolly", "text": "She was, wasn't she. She was only ever rung wrong the once."}], func():
				var t: String = St.bump("skerry_bell")
				if t != "": toast(t, 4.5); G.save())
		return
	if int(G.s.get("skbell_day", -1)) != int(G.s.day):
		G.s["skbell_day"] = int(G.s.day); G.add_friend("tolly", 3); G.add_friend("odo", 3)
		toast(["One for the Lass.", "Tolly rings it twice. \"Seconds,\" he says.", "Somewhere out in the dark a seal answers, badly."][int(G.s.day) % 3] + "  (+3 friendship with Tolly and Odo)", 3.0)
	else: toast("It rings. It'd ring all night if you let it.", 1.8)

# ---------------------------------------------------------------- vows
func vow_stone() -> void:
	var first: bool = not G.flag_get("vow_seen")
	G.set_flag("vow_seen")
	if first:
		say_lines([{"who": "", "text": "A stone the height of your chest, with two hollows in the top, worn by hands. Yours fit. You get the feeling everybody's do."},
			{"who": "The stone", "text": "SAY WHAT YOU'LL GO WITHOUT. GO DOWN. COME BACK. SAY YOU DID."}, {"who": "", "text": "(Vows make the Descent harder. Beat a guardian under them and the stone marks it. Take them off here, or at the gate.)"}], func(): call_deferred("vow_menu"))
		return
	vow_menu()

func vow_menu() -> void:
	var its: Array = []
	for v in G.VOWS: its.append({"label": "%s  %s: %s%s" % ["[kept]" if v in G.vows() else "[    ]", G.VOWS[v].n, G.VOWS[v].d.to_lower(), "   (deepest %d)" % int(G.s.vow_deep[v]) if G.s.get("vow_deep", {}).has(v) else ""], "id": v})
	if room == "choir": its.append({"label": "Trade marks  (%d)" % int(G.s.get("vow_marks", 0)), "id": "swap"})
	its.append({"label": "That's all", "id": "no"})
	var at: int = menu_sel if mode == "menu" or menu_title.begins_with("Vows") else 0
	open_menu("Vows for the Descent", its, func(c):
		if String(c) == "swap": call_deferred("vow_trade"); return false
		if G.VOWS.has(String(c)): G.vow_toggle(String(c)); G.save(); call_deferred("vow_menu")
		return false)
	menu_sel = clampi(at, 0, its.size() - 1)

func vow_trade() -> void:
	var its: Array = []
	for i in G.VOW_SWAPS.size(): its.append({"label": "%d %s   for %d mark%s" % [int(G.VOW_SWAPS[i][1]), G.item_name(String(G.VOW_SWAPS[i][0])).to_lower(), int(G.VOW_SWAPS[i][2]), "" if int(G.VOW_SWAPS[i][2]) == 1 else "s"], "id": "v%d" % i})
	if not G.flag_get("vow_heart"): its.append({"label": "The heart it kept for you   for %d marks" % G.VOW_HEART, "id": "heart"})
	if Cl.FACS.any(func(f): return Cl.missing(f).any(func(i): return String(Cl.C[i].r) == "legendary")): its.append({"label": "A legendary Summonforge card   for %d marks" % Cl.VOW_CARD, "id": "card"})
	its.append({"label": "Back", "id": "back"})
	open_menu("The stone has %d of your marks" % int(G.s.get("vow_marks", 0)), its, func(c):
		if String(c) == "back": call_deferred("vow_menu"); return false
		toast(G.vow_heart() if String(c) == "heart" else (G.vow_card() if String(c) == "card" else G.vow_buy(int(String(c).substr(1)))), 3.5); G.save(); call_deferred("vow_trade")
		return false)

# ---------------------------------------------------------------- the small days
func vx_npc_away(id: String) -> bool:
	var e: Dictionary = G.ev_now()
	if not e.is_empty() and id in e.who and not stage_on: return true
	return super(id)

func ev_join() -> void:
	var e: Dictionary = G.ev_now()
	if e.is_empty() or G.ev_done(): return
	match String(e.id):
		"sunrise":
			say_lines([{"who": "", "text": "There's a blanket down, and a flask. Ashe pats the bit of it next to him."}, {"who": "Wick", "text": "It's just there. Behind that one. No, that one. Any second."},
				{"who": "", "text": "It comes over the edge all at once, and the snow goes pink, and gold, and then just white, the way it was always going to."}, {"who": "Elder Ashe", "text": "I like to check. You'd be surprised how many people take it on trust."}], func(): ev_end(0))
		"supper":
			var best := ""
			for k in G.s.crops: if int(G.s.crops[k]) > 0 and (G.CROPS.has(G.base_id(k)) or String(k).begins_with("dish_")) and (best == "" or G.item_sell(k) < G.item_sell(best)): best = k
			if best == "": toast("You can't come empty-handed. Bring something you've grown, or cooked.", 3.0); return
			open_menu("Put your %s on the table?" % G.item_name(best).to_lower(), [{"label": "Pass it down", "id": "y"}, {"label": "Not that one", "id": "no"}], func(c):
				if c == "y":
					G.inv_take("crops", best)
					say_lines([{"who": "", "text": "It goes down the table from hand to hand, and everybody says something nice about it, and it comes back empty."}, {"who": "Marta Reed", "text": "Who grew this? No, I know who grew this. I'm asking so they can say it."}, {"who": "Brann the Smith", "text": "Good, that."}], func(): ev_end(0))
				return false)
		"firefly", "sledge":
			fs = {"fair": true, "ev": String(e.id), "phase": "reel", "t": 0.0, "need": 5, "got": 0, "round": 0, "cur": 0.0, "zone": rng.randf_range(0.25, 0.75), "zw": 0.30, "fish": "", "sea": false}
			mode = "fish"; Sfx.play("open")

func ev_end(score: int) -> void:
	var e: Dictionary = G.ev_today()
	if e.is_empty() or G.ev_done(): return
	var m: String = G.ev_finish(e, score)
	Sfx.play("levelup"); toast(m, 5.0); G.save()
	if String(e.id) == "sledge": P.pos = HR_SLED; glide_go(HR_RUN, 820.0, "sled")

func fair_press() -> void:
	if not fs.has("ev"): super(); return
	var hit: bool = absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5
	if hit: fs.got = int(fs.got) + 1; Sfx.play("coin", -4.0)
	else: Sfx.play("cancel")
	fs.round = int(fs.round) + 1
	if int(fs.round) >= 5:
		var n: int = int(fs.got)
		fs = {}; mode = "play"; ev_end(n); return
	fs.zw = maxf(0.12, 0.30 - 0.04 * float(fs.round)); fs.zone = rng.randf_range(0.2, 0.8); fs.t = 0.0

func draw_fishing(o: Vector2, f: Font) -> void:
	if fs.has("ev"):
		var fly: bool = String(fs.ev) == "firefly"
		draw_timing(o, f, ("FIREFLIES   catch %d / 5" if fly else "THE RUN   bend %d / 5") % [int(fs.round) + 1], "press Interact in the %s" % ("glow" if fly else "clear"), Color("c8f07a") if fly else Color("a8d8ff"), int(fs.got), 5)
		return
	super(o, f)

# ---------------------------------------------------------------- the pin, and people on the map
func pin_menu() -> void:
	var its: Array = []
	for w in G.WORK_ORDER: if G.work_begun(w) and not G.work_done(w): its.append({"label": "Work: %s" % G.WORKS[w].n, "id": "work|" + w})
	for sid in St.ORDER: if St.status(sid) == "active": its.append({"label": "Story: %s" % St.STORIES[sid].n, "id": "story|" + sid})
	for q in G.quay_swaps(): its.append({"label": "Swap: %s" % G.swap_text(q), "id": "swap|%d" % q})
	its.append({"label": "A dish to cook...", "id": "dishes"})
	if not G.s.get("pin", {}).is_empty(): its.append({"label": "Unpin", "id": "none"})
	its.append({"label": "Back", "id": "no"})
	open_menu("Pin something under your goal", its.slice(-14), pin_pick)

func pin_dishes() -> void:
	var its: Array = []
	for d in G.DISHES: if G.dish_unlocked(d): its.append({"label": G.DISHES[d].n, "id": "dish|" + d})
	its.append({"label": "Back", "id": "back"})
	open_menu("Pin a dish", its, pin_pick)

func pin_pick(c: String) -> bool:
	match c:
		"dishes": call_deferred("pin_dishes")
		"back": call_deferred("pin_menu")
		"none": G.s["pin"] = {}; toast("Unpinned.", 1.5)
		"no": pass
		_: G.s["pin"] = {"k": c.get_slice("|", 0), "id": c.get_slice("|", 1)}; toast("Pinned: %s" % String(G.pin_rows().get("n", "")), 2.0); G.save()
	return false

# what to do next, in three lines at most: whole sentences while they fit, then whole words
func pin_text(f: Font, t: String) -> String:
	var ok := func(q: String) -> bool: return f.get_multiline_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, 276.0, 13).y <= f.get_height(13) * 3.0 + 1.0
	if t == "" or ok.call(t): return t
	var out := ""
	for w in t.split(" "):
		if not ok.call(out + " " + w + "..."): break
		out += (" " if out != "" else "") + w
	var k: int = maxi(out.rfind(". "), out.rfind("? "))
	return out.left(k + 1) if k > out.length() / 2 else out.trim_suffix(",").trim_suffix(".") + "..."
func draw_pin(o: Vector2, f: Font) -> void:
	var p: Dictionary = G.pin_rows()
	pin_h = 0.0
	if p.is_empty(): return
	var rows: Array = p.rows
	var t: String = pin_text(f, String(p.get("t", ""))); var th: float = 0.0 if t == "" else f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, 276.0, 13).y + 4.0
	var h: float = 28.0 + float(rows.size()) * 19.0 + th; pin_h = h
	var r := Rect2(o + Vector2(970, 52), Vector2(300, h))
	Art.panel(self, r, 0.78, false)
	hs(f, o, Vector2(982, 70), String(p.n), 14, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_LEFT, 276.0)
	var y := 89.0
	if t != "":
		if Art.txt_on: Art.txt_note(self, f, o + Vector2(982, y), t, HORIZONTAL_ALIGNMENT_LEFT, 276.0, 13, 3, 1.0)
		draw_multiline_string(f, o + Vector2(982, y), t, HORIZONTAL_ALIGNMENT_LEFT, 276.0, 13, 3, Art.UI_INK); y += th
	for e in rows:
		var ok: bool = int(e[1]) >= int(e[2])
		hs(f, o, Vector2(982, y), String(e[0]), 13, Art.UI_MUTED if ok else Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, 200.0)
		hs(f, o, Vector2(1180, y), "done" if ok else "%d / %d" % [int(e[1]), int(e[2])], 13, Color("8fe08a") if ok else Art.UI_INK, HORIZONTAL_ALIGNMENT_RIGHT, 78.0); y += 19.0

# who's where, for the map: a spot in the valley, or nowhere if they're off somewhere the map doesn't show
func npc_spot(id: String) -> Vector2:
	if vx_npc_away(id):
		var e: Dictionary = G.ev_now()
		if not e.is_empty() and id in e.who: return EV_AT[e.id] if String(e.room) == "" else Vector2(-1, -1)
		return STALL_POS
	return npc_pos(id) if npcs.has(id) else Vector2(-1, -1)

func map_name(id: String) -> String: return "Dani" if id == "dani" else String(G.NPCS[id].n).trim_prefix("Elder ").trim_prefix("Guildmaster ").split(" ")[0]

func vx_map_people(o: Vector2, mr: Rect2, sc: float, f: Font, _lab: Callable) -> void:
	var away: Array = []
	var ids: Array = G.NPCS.keys(); ids.append("dani")
	var who: Array = []
	var at: Array = []
	for id in ids:
		var p: Vector2 = dani.pos if id == "dani" else npc_spot(id)
		if p.x < 0.0: away.append(map_name(id)); continue
		who.append([id, mr.position + p * sc]); at.append(mr.position + p * sc + Vector2(0, -20))
	# faces shuffle apart until each has room for a name, and a line runs back to where they really are
	for step in 40:
		for a in at.size():
			for b in range(a + 1, at.size()):
				var d: Vector2 = Vector2(at[a]) - Vector2(at[b])
				var gap := Vector2(46.0 - absf(d.x), 42.0 - absf(d.y))
				if gap.x <= 0.0 or gap.y <= 0.0: continue
				var push: Vector2 = Vector2(signf(d.x + 0.01 * float(a - b)) * gap.x * 0.26, 0) if gap.x < gap.y else Vector2(0, signf(d.y + 0.01 * float(a - b)) * gap.y * 0.26)
				at[a] = Vector2(at[a]) + push; at[b] = Vector2(at[b]) - push
		for a in at.size(): at[a] = Vector2(at[a]).clamp(mr.position + Vector2(24, 18), mr.end - Vector2(24, 30))
	for k in who.size(): draw_line(at[k], who[k][1], Color(0.96, 0.90, 0.70, 0.8), 1.5); draw_circle(who[k][1], 3.0, Art.UI_BRASS)
	for k in who.size():
		var c: Vector2 = Vector2(at[k]).round()
		var nm: String = map_name(who[k][0])
		var tw: float = Art.tw(f, nm, 12) + 6.0
		draw_circle(c, 14.0, Color(0.05, 0.09, 0.08, 0.94)); draw_arc(c, 14.0, 0, TAU, 24, Art.UI_BRASS, 1.5)
		Art.person(self, "npc_dani" if who[k][0] == "dani" else G.npc_sheet(who[k][0]), c + Vector2(0, 14), Vector2.DOWN, false, 0.0, 1.0)
		draw_rect(Rect2(c + Vector2(-tw * 0.5, 13), Vector2(tw, 15)), Color(0.04, 0.08, 0.07, 0.86))
		Art.ds(self, f, c + Vector2(-tw * 0.5 + 3.0, 25), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Art.UI_INK)
	var pp: Vector2 = room_out if room != "" else P.pos
	draw_circle(mr.position + pp * sc, 6, Color.WHITE); draw_circle(mr.position + pp * sc, 4, Color("e0384a"))
	Art.ds(self, f, Vector2(o.x + 40.0, mr.end.y + 32), "Who's where, just now. You're in red.   %s / %s: places" % [Inp.pname("row_prev"), Inp.pname("row_next")], HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 14, Art.UI_INK)
	if not away.is_empty(): Art.ds(self, f, Vector2(o.x + 40.0, mr.end.y + 52), "%s: %s." % [", ".join(PackedStringArray(away)), String(G.ev_now().get("where", "out of the valley"))], HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 14, Art.UI_BRASS)

# ---------------------------------------------------------------- drawing
func hook_draw(r: String) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var o: Vector2 = cam.position - Vector2(700, 420)
	for i in HOOKS.size():
		if String(HOOKS[i][0]) != r or not Rect2(o, Vector2(1400, 840)).has_point(HOOKS[i][1]): continue
		var lit: bool = G.flag_get("hook_%d" % i)
		var at: Vector2 = HOOKS[i][1]
		up("wk_hooklit" if lit else "wk_hook", at, 1.0)
		if lit and r != "" and G.is_dark(): halo(at + Vector2(6, -34), 74.0 + 3.0 * sin(t * 4.0 + float(i)), Color(1.0, 0.82, 0.48), 0.34)
		elif not lit and fmod(t + float(i), 3.0) < 0.35: draw_rect(Rect2(at + Vector2(7, -52), Vector2(3, 3)), Color(1.0, 0.95, 0.75))

func ev_draw(r: String) -> void:
	var e: Dictionary = G.ev_now()
	if e.is_empty() or String(e.room) != r: return
	var at: Vector2 = EV_AT[e.id]
	if absf(at.x - cam.position.x) > 900.0 or absf(at.y - cam.position.y) > 560.0: return
	var tms: float = float(Time.get_ticks_msec())
	if String(e.id) == "sunrise": draw_rect(Rect2(at + Vector2(-86, -22), Vector2(172, 40)), Color("5a2a3a")); draw_rect(Rect2(at + Vector2(-82, -18), Vector2(164, 32)), Color("a8505a")); for k in 5: draw_rect(Rect2(at + Vector2(-82, -14.0 + float(k) * 6.0), Vector2(164, 2)), Color("d88a7a"))
	if String(e.id) == "supper" and not G.work_done("table"): Art.piece(self, "wk_table", LONG_TABLE, 0.8)
	for i in e.who.size():
		var p: Vector2 = at + [Vector2(-64, -6), Vector2(58, -8), Vector2(4, -20), Vector2(-20, -52)][i] + (Vector2(0, -50) if String(e.id) == "supper" else Vector2.ZERO)
		draw_circle(p, 11, Color(0, 0, 0, 0.2)); Art.person(self, G.npc_sheet(e.who[i]), p, (P.pos - p).normalized() if P.pos.distance_to(p) < 150.0 else [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.DOWN][i], false, tms, 2.0)

func vx_draw_world_doors(vr: Rect2) -> void:
	super(vr)
	var g: Rect2 = vr.grow(150.0)
	if g.has_point(WORKS_BOARD): up("wk_board", WORKS_BOARD, 0.85)
	if G.work_done("table") and g.has_point(LONG_TABLE):
		Art.piece(self, "wk_form", LONG_TABLE + Vector2(0, -44), 0.9); Art.piece(self, "wk_table", LONG_TABLE, 1.0); Art.piece(self, "wk_form", LONG_TABLE + Vector2(0, 14), 0.9)
	if (G.flag_get("names_done") or names_up()) and g.has_point(NAME_STONE): Art.piece(self, "wk_names", NAME_STONE, 0.85)
	if G.work_done("road"):
		for i in ROAD_BEDS.size(): if g.has_point(ROAD_BEDS[i]): Art.piece(self, "a12_bed%d" % [0, 1, 3, 1][i], ROAD_BEDS[i], 0.9)
		for p in ROAD_LAMPS:
			if not g.has_point(p): continue
			Art.piece(self, "cl_lamp" if G.is_dark() else "cl_lampo", p, 0.7)
	hook_draw(""); ev_draw("")

# out in the valley the lights go on over the dusk, with everybody else's
func draw_lamp_glows(o: Vector2, k: float) -> void:
	super(o, k)
	if room != "": return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var g := Rect2(o, Vector2(1280, 720)).grow(120.0)
	var c := Color(1.0, 0.82, 0.48)
	if G.work_done("road"): for p in ROAD_LAMPS: if g.has_point(p): halo(p + Vector2(0, -74), 96.0 + 3.0 * sin(t * 3.0 + p.y), c, 0.36 * k)
	if G.work_done("table") and g.has_point(LONG_TABLE): for i in 3: halo(LONG_TABLE + Vector2(-86.0 + float(i) * 86.0, -44), 70.0, c, 0.34 * k)
	for i in HOOKS.size(): if String(HOOKS[i][0]) == "" and G.flag_get("hook_%d" % i) and g.has_point(HOOKS[i][1]): halo(Vector2(HOOKS[i][1]) + Vector2(6, -34), 78.0 + 3.0 * sin(t * 4.0 + float(i)), c, 0.38 * k)
	# and the beacon, up past the top of the farm: you can see it from the back step
	if G.work_done("beacon") and o.y < 200.0:
		var b := Vector2(1980, 96)
		halo(b, 120.0 + 6.0 * sin(t * 4.0), c, 0.42 * k); draw_rect(Rect2(b + Vector2(-3, -6), Vector2(6, 9)), Color(1.0, 0.93, 0.70, k))

func draw_ridge_lights(t: float) -> void:
	super(t); hook_draw("ridge"); ev_draw("ridge")

func vx_draw_zone(f: Font) -> void:
	super(f)
	if room == "hollow":
		hook_draw("hollow"); ev_draw("hollow")
		if wick_here:
			for i in 30:
				var q := Vector2(800.0 + fposmod(float(i) * 137.0, 510.0), 912.0 + hash_f(i, 71) * 60.0) if i % 2 == 0 else Vector2(716.0 + hash_f(i, 73) * 50.0, 600.0 + fposmod(float(i) * 61.0, 230.0))
				halo(q, 26.0 + 4.0 * sin(float(Time.get_ticks_msec()) / 700.0 + float(i)), Color(0.80, 0.84, 1.0), 0.42); Art.piece(self, "sh_moonlily", q + Vector2(0, 10), 0.9)
			Art.person(self, G.npc_sheet("wick"), WICK_AT, Vector2.DOWN, false, float(Time.get_ticks_msec()), 2.0)
	elif room in ["thorn", "cove"]: hook_draw(room)

func room_pieces(r: String) -> Array:
	if r == "skerry":
		var l: Array = [["wk_bell", SKERRY_BELL.x, SKERRY_BELL.y, 1.0, true], ["cv_rockA", 396, 396, 1.4, true], ["cv_rockB", 900, 430, 1.3, true], ["cv_rockA", 862, 356, 1.0, true], ["cv_bush1", 560, 350, 1.0, true]]
		if int(G.s.get("skerry_wood", -1)) != int(G.s.day): l.append(["cv_drift1", 500, 520, 1.4, false])
		return l
	return super(r)

func vx_draw_back() -> void:
	if room != "skerry": super(); return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	draw_sea_back()
	# the boat, with the two of them in it
	Art.piece(self, "qy_boat", Vector2(640, 676), 0.9)
	Art.person(self, G.npc_sheet("tolly"), Vector2(812, 470), (P.pos - Vector2(812, 470)).normalized(), false, t * 1000.0, 2.0)
	Art.person(self, G.npc_sheet("odo"), Vector2(850, 510), (P.pos - Vector2(850, 510)).normalized(), false, t * 1000.0, 2.0)
