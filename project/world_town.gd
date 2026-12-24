extends "res://world_hart.gd"
# ---------------------------------------------------------------- Lower Town (v3.1)
# The land is in world_core (BUILD, NODES, EDGES, VIL_GARDENS) and world_land (VILLAGE_LANES, VILLAGE_DECO, GROVES, LBRIDGE).
# This is what there is to do in it:
#     The Last Lamp    the inn. Supper, a round for the house, what people are saying, and whoever's in of an evening: anyone
#                      whose routine says "inn" (world_core ROUTINE) is sat at a table in here, not stood in the street
#     The Bell House   ring it, once a day
#     The tailor       change how you look
#     Three cottages   knock
const INN_DOOR := Vector2(1640, 3902)
const BELL_DOOR := Vector2(960, 3896)
const TAILOR_DOOR := Vector2(2038, 3894)
const NELL := Vector2(470, 352)
const INN_SEATS := [Vector2(630, 480), Vector2(802, 484), Vector2(478, 506), Vector2(972, 530), Vector2(330, 500)]
const INN_SUPPER := 30
const INN_ROUND := 15
const SUPPERS := [["leek and potato pie", "It's mostly leek. You don't mind."], ["mutton stew", "It's been on since yesterday, and it's the better for it."], ["trout with butter", "Tolly caught it. He'd like you to know that."],
	["onion soup", "It's got a bit of toast floating in it, like a raft."], ["bread, cheese and pickle", "The pickle goes right up your nose."], ["mushroom dumplings", "Nell counts them out. Then she gives you one more."], ["apple crumble", "It's a pudding. Nell says supper's whatever you have at suppertime."]]
# [door, who, what they say, one a day, and after dark]
const KNOCKS := [[Vector2(420, 3900), "The blue door", ["\"If it's about the hen, she came to us.\"", "Somebody's playing the same four notes on a whistle, over and over. They nearly had it that time.", "\"Mam says we're not in!\"", "A small boy opens it, looks at your boots, says \"wow\" and shuts it again."], "There's a candle in the window and somebody reading aloud. You leave them to it."],
	[Vector2(660, 3900), "The green door", ["\"Is it the coal? ...You're not the coal.\"", "\"I'd ask you in but I've just done the floor.\"", "Nobody answers. A curtain moves, and then a cat looks at you from underneath it.", "\"You're the one from the farm! I had one of your turnips. It was a turnip, all right.\""], "It's dark, and somebody inside's snoring like a saw."],
	[Vector2(2420, 3900), "The cottage by the allotments", ["\"Take a marrow. Please. I've got eleven.\" You get away without one.", "\"Slugs,\" says the old man, before you've said a word. \"Slugs,\" you agree.", "He's round the back. You can hear him being polite to a bean.", "\"My wife planted that rose. It does what it likes. So did she.\""], "The lamp's out. There's a pair of muddy boots on the step, side by side."]]
# [flag or "", what Nell's heard while it isn't done]
const RUMOURS := [["fbarn", "\"That red barn over your river. It was never empty, you know. They locked it with the good hinges still on.\""], ["tm_bench", "\"There were masons up at the temple once. Left in the middle of a morning. Left their tools, and what was under the bench.\""],
	["hart_seen", "\"You can get to the pass through Thornwood, if you've an axe. Nobody goes. There's a wood in between that likes being left alone.\""], ["hall_seen", "\"The door up at the temple's got no handle. My gran said it opens when you've woken something, and not before.\""],
	["oak_sat", "\"There's a seat under the big oak on your far bank. My mam and dad did their courting on it. Sit on the left, the right's got a nail.\""], ["cove_seen", "\"When the tide's right out you can walk further along that beach than you'd think. Watch the clock.\""], ["ridge_seen", "\"Goats' road off the top of the pass. If it's blowing, it's not the goats' fault.\""]]
var town_sip := 0

func town_door(r: String) -> Vector2: return INN_DOOR + Vector2(0, 22) if r == "inn" else Vector2.ZERO
func door_out(r: String) -> Vector2: return town_door(r) if r == "inn" else super(r)
func vx_owns(r: String) -> bool: return r == "inn" or super(r)
func vx_blocked(p: Vector2) -> bool:
	if room != "inn": return super(p)
	return p.y < 316.0 or Rect2(372, 330, 216, 74).has_point(p)

# ---- who's in
func npc_at(id: String) -> String:
	if npcs.is_empty(): npc_init()
	if npcs.has(id) and npcs[id].path.is_empty() and String(npcs[id].at) == "inn" and not vx_npc_away(id): return "inn"
	return super(id)
func npc_stand(id: String, node: String) -> Vector2: return NODES["inn"] if node == "inn" else super(id, node)
func npc_whereabouts(id: String) -> String: return PLACE["inn"] if npc_at(id) == "inn" else super(id)
func inn_guests() -> Array: return G.NPCS.keys().filter(func(k): return npc_at(k) == "inn").slice(0, INN_SEATS.size())

# ---- out of doors
func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if pp.y < 3700.0 or pp.y > 4100.0 or pp.x > 3000.0: return
	if pp.distance_to(INN_DOOR) < 160.0:
		var n: int = inn_guests().size()
		list.append({"id": "tn:inn", "pos": INN_DOOR, "r": 62.0, "label": "Into the Last Lamp" + ("" if n == 0 else "  (%s's in)" % npc_short(inn_guests()[0]) if n == 1 else "  (%d of them in)" % n)})
	if pp.distance_to(BELL_DOOR) < 160.0: list.append({"id": "tn:bell", "pos": BELL_DOOR, "r": 60.0, "label": "The bell rope"})
	if pp.distance_to(TAILOR_DOOR) < 160.0: list.append({"id": "tn:look", "pos": TAILOR_DOOR, "r": 60.0, "label": "The tailor: change how you look"})
	for i in KNOCKS.size(): if pp.distance_to(KNOCKS[i][0]) < 120.0: list.append({"id": "tn:k%d" % i, "pos": KNOCKS[i][0], "r": 54.0, "label": "Knock"})

func vx_world_interact(id: String) -> bool:
	if not id.begins_with("tn:"): return super(id)
	match id:
		"tn:inn": enter_room("inn")
		"tn:look": look_menu()
		"tn:bell": ring_bell()
		_:
			var k: Array = KNOCKS[int(id.substr(4))]
			Sfx.play("move", -2.0)
			say_lines([{"who": String(k[1]), "text": String(k[3]) if G.is_dark() else String(k[2][int(G.s.day) % (k[2] as Array).size()])}])
	return true

func ring_bell() -> void:
	if int(G.s.get("bell_day", -1)) == int(G.s.day): toast("Once a day's plenty. People set their dinners by it.", 2.0); return
	G.s["bell_day"] = int(G.s.day); Sfx.play("bell"); shake(1.5)
	for id in G.NPCS: if npc_here(id) and P.pos.distance_to(npc_pos(id)) < 700.0: npc_bub[id] = {"s": "Was that the bell?", "t": 2.6}
	if G.flag_get("bell_rung"): toast("It goes out over the roofs, and comes back off the mountain a good while after.", 3.0); return
	G.set_flag("bell_rung")
	say_lines([{"who": "", "text": "The rope's worn thin at the height of a hand, and thinner still a foot below that, where the children get it."},
		{"who": "", "text": "This is the second bell. They lost the first one in the river, bringing it over the ford. There's a line cut in the stone by the door: LISTEN FOR THE OTHER."},
		{"who": "", "text": "You ring it. You listen. It's only an echo. It's nearly certainly only an echo."}])

# ---- in the Last Lamp
func vx_room_target(pp: Vector2) -> Dictionary:
	if room != "inn": return super(pp)
	var l: Array = [{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back out to Low Street"}, {"id": "in:nell", "pos": Vector2(480, 412), "r": 96.0, "label": "Talk to Nell, behind the bar"}, {"id": "in:fire", "pos": Vector2(760, 322), "r": 58.0, "label": "The fire"}]
	var gs_: Array = inn_guests()
	for i in gs_.size(): l.append({"id": "npc:" + String(gs_[i]), "pos": INN_SEATS[i], "r": 62.0, "label": "Talk to %s" % G.NPCS[gs_[i]].n})
	return pick_target(l, pp)

func vx_interact(id: String) -> bool:
	match id:
		"in:nell": nell_menu(); return true
		"in:fire": say_lines([{"who": "", "text": "Over the fire there's a lamp on a hook, unlit, with a brass plate under it: THE LAST ONE THEY FOUND."}, {"who": "", "text": "There's a chair on either side. One's worn, and the other's very worn."}]); return true
	return super(id)

func nell_menu() -> void:
	var s: Array = SUPPERS[int(G.s.day) % SUPPERS.size()]; var fed: bool = int(G.s.get("inn_day", -1)) == int(G.s.day); var gs_: Array = inn_guests(); var stood: bool = int(G.s.get("round_day", -1)) == int(G.s.day)
	var its: Array = [{"label": "Supper: %s  (%dg, +60 energy)" % [s[0], INN_SUPPER] if not fed else "Supper  (you've had yours)", "id": "eat"}]
	if not gs_.is_empty(): its.append({"label": "A round for the house  (%dg for %d)" % [INN_ROUND * gs_.size(), gs_.size()] if not stood else "A round for the house  (you've stood one tonight)", "id": "round"})
	its.append({"label": "What are people saying?", "id": "say"}); its.append({"label": "Nothing, thanks", "id": "no"})
	open_menu("Nell, at the Last Lamp", its, func(c):
		if c == "eat": inn_eat()
		elif c == "round": inn_round()
		elif c == "say": say_lines(nell_says())
		return false)

func inn_eat() -> bool:
	if int(G.s.get("inn_day", -1)) == int(G.s.day): toast("\"One supper a night,\" says Nell. \"I'm not carrying you home.\"", 2.4); return false
	if int(G.s.gold) < INN_SUPPER: Sfx.play("cancel"); toast("It's %dg. Nell pretends to be looking for something under the bar." % INN_SUPPER, 2.4); return false
	var s: Array = SUPPERS[int(G.s.day) % SUPPERS.size()]
	G.s.gold -= INN_SUPPER; last_gold = int(G.s.gold); G.s["inn_day"] = int(G.s.day); G.s.en = minf(float(G.max_en()), float(G.s.en) + 60.0); Sfx.play("eat"); G.save()
	toast("%s. %s (+60 energy)" % [String(s[0]).capitalize(), s[1]], 3.6); return true

func inn_round() -> bool:
	var gs_: Array = inn_guests(); var n: int = INN_ROUND * gs_.size()
	if gs_.is_empty(): return false
	if int(G.s.get("round_day", -1)) == int(G.s.day): toast("They've still got the last one.", 2.0); return false
	if int(G.s.gold) < n: Sfx.play("cancel"); toast("That's %dg, and you haven't got it." % n, 2.0); return false
	G.s.gold -= n; last_gold = int(G.s.gold); G.s["round_day"] = int(G.s.day)
	for k in gs_: G.add_friend(k, 1)
	Sfx.play("success", -6.0); G.save(); toast("Everybody lifts one in your direction. (+1 friendship with %s)" % names_of(gs_), 3.4); return true

func nell_says() -> Array:
	var todo: Array = RUMOURS.filter(func(r): return not G.flag_get(String(r[0]))); town_sip += 1
	var l: Array = []
	if not todo.is_empty(): l.append({"who": "Nell", "text": String(todo[(int(G.s.day) + town_sip) % todo.size()][1])})
	else: l.append({"who": "Nell", "text": "\"You've been everywhere I've heard of. It's getting so I have to ask you.\""})
	if gather_line() != "": l.append({"who": "Nell", "text": "\"%s\"" % gather_line()})
	return l

func vx_scene_enter(r: String) -> void:
	super(r)
	if r != "inn" or G.flag_get("inn_seen"): return
	G.set_flag("inn_seen")
	if not test_mode: call_deferred("say_lines", [{"who": "", "text": "Low beams, a good fire, and a bar with one elbow-shaped dip in it."}, {"who": "Nell", "text": "You'll be the farm. Sit anywhere that hasn't got somebody in it. They start coming in about six."}])

func room_pieces(r: String) -> Array:
	if r != "inn": return super(r)
	return [["fu_shelf_silv", 420, 318, 2.0, false], ["fu_barrel", 530, 320, 2.0, false], ["fu_barrel", 566, 322, 2.0, false], ["fu_ctr_dk", 424, 402, 2.0, false], ["fu_ctr_dk", 520, 402, 2.0, false], ["fu_piano", 940, 344, 2.0, true],
		["fu_rug_rr", 760, 452, 3.0, false], ["fu_fire", 760, 322, 2.0, false], ["fu_arm_br", 706, 390, 2.0, false], ["fu_arm_br", 816, 390, 2.0, false], ["fu_tbl_round", 716, 510, 2.0, true], ["fu_tbl_card", 900, 540, 2.0, true], ["fu_tbl_round", 400, 540, 2.0, true], ["fu_stool", 330, 550, 2.0, false], ["fu_stool", 470, 556, 2.0, false], ["fu_pl_big", 296, 590, 2.0, false]]

func vx_draw_back() -> void:
	if room != "inn": super(); return
	draw_inside("inn")
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	halo(Vector2(760, 296), 150.0, Color(1.0, 0.70, 0.34), 0.16 + 0.03 * sin(t * 9.0) * sin(t * 3.1))

func vx_room_ds(ds: Array) -> void:
	super(ds)
	if room != "inn": return
	ds.append({"y": NELL.y, "k": "vx", "w": "nell"})
	var gs_: Array = inn_guests()
	for i in gs_.size(): ds.append({"y": Vector2(INN_SEATS[i]).y + 8.0, "k": "vx", "w": "guest", "id": gs_[i], "p": INN_SEATS[i]})

func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	match String(e.get("w", "")):
		"nell": Art.person(self, "hl_F312", NELL + Vector2(0, 8), (P.pos - NELL).normalized() if P.pos.distance_to(NELL) < 160.0 else Vector2.DOWN, false, tms)
		"guest":
			var p: Vector2 = e.p
			draw_circle(p + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
			Art.person(self, G.npc_sheet(String(e.id)), p + Vector2(0, 8), (P.pos - p).normalized() if P.pos.distance_to(p) < 110.0 else (Vector2(716, 500) - p).normalized(), false, tms)
		_: super(e, f, tms)

func vx_map_labels(lab: Callable) -> void:
	super(lab)
	lab.call(INN_DOOR, "The Last Lamp", Color("ffd890"))

func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["the Last Lamp"] = INN_DOOR + Vector2(0, 22); pts["the Bell House"] = BELL_DOOR + Vector2(0, 24); pts["the tailor's"] = TAILOR_DOOR + Vector2(0, 24); pts["the Cinder Gate"] = CGATE_V; pts["Founders' Green"] = Vector2(760, 4320); pts["the lower bridge"] = LBRIDGE.get_center()
	for i in KNOCKS.size(): pts["cottage %d" % i] = Vector2(KNOCKS[i][0]) + Vector2(0, 24)
	return pts
