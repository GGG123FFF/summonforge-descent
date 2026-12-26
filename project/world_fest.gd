extends "res://world_pick.gd"
# v4.0: the four festivals, played instead of read. Day 11 of each season (G.FEST_DAY), all in one state, `fe`:
#   plant    the Seed Swap: four packets, four people, and nobody'll tell you who
#   derby    ninety seconds at Pond Green against Tolly, Odo and Pip
#   harvest  three things on a table for three judges who want different things
#   lantern  a name on a lantern, and the walk to the pond with everybody behind you
# G.fest_enter() is still the short way (the year sims use it) and still pays spring and winter. Prizes are what they always were.

const FE_C := Vector2(1240, 2510)            # who stands round what
const FE_BED := Rect2(1366, 2386, 104, 56)   # the bed the Seed Swap plants: it's there till autumn
const FE_TABLE := Vector2(1396, 2452)
const FE_BOARD := POND + Vector2(-236, -96)  # the derby's board, on the bank
const DERBY_T := 90.0
var fe := {}

func fe_on() -> bool: return not fe.is_empty()
func fest_at() -> Vector2: return FE_BOARD + Vector2(0, 30) if G.fest_key() == "derby" else FEST_POS
func fest_open() -> bool: var k := G.fest_key(); return k != "" and (float(G.s.time) >= 18.0 and float(G.s.time) < 24.0 if k == "lantern" else float(G.s.time) >= 9.0 and float(G.s.time) < 20.0)

# everybody turns out for it
func npc_goal_at(id: String, t: float) -> String:
	var k := G.fest_key()
	if k == "lantern" and t >= 17.5 and t < 23.0: return String(FAIR_SPOT[id])
	if k == "derby" and t >= 9.0 and t < 17.0: return "pond"
	if k in ["plant", "harvest"] and t >= 9.0 and t < 17.0: return String(FAIR_SPOT[id])
	return super(id, t)

func fe_ring(c: Vector2, rx: float, ry: float) -> void:
	npc_init(); stage_on = true; G.staging = true
	var ids: Array = G.NPCS.keys()
	for i in ids.size():
		var a: float = deg_to_rad(100.0 + float(i) * 340.0 / float(ids.size() - 1)); var p: Vector2 = c
		for r in [1.0, 0.86, 1.14, 0.74, 1.28]:
			p = c + Vector2(cos(a) * rx, sin(a) * ry) * r
			if not out_blocked(p) and p.distance_to(FEST_POS) > 60.0: break
		npcs[ids[i]] = {"pos": p, "goal": "wellS", "at": "wellS", "path": [], "face": (c - p).normalized(), "moving": false, "mate": "", "spot": p, "spot_at": "wellS", "hold": 5.0}
	npc_bub.clear(); chat = {}

func npc_tick(dt: float) -> void:
	if fe_on() and stage_on:
		if String(fe.k) == "lantern" and String(fe.get("st", "")) == "walk": fe_follow(dt)
		else: for id in npcs: if npcs[id].pos.distance_to(P.pos) < 90.0: npcs[id].face = (P.pos - npcs[id].pos).normalized()
		return
	super(dt)

func _build_solids() -> void:
	super()
	if not bed_here().is_empty(): solids.append(FE_BED)

func fe_end() -> void:
	fe = {}; stage_clear(); fade_to = 0.0; G.save()

func interact(t: Dictionary) -> void:
	var id: String = String(t.get("id", ""))
	if id == "fest": fest_start(); return
	if id.begins_with("ft:"): fe_do(id.substr(3)); return
	super(t)

func find_target() -> Dictionary:
	if fe_on() and room == "":
		match String(fe.k):
			"plant":
				var best := {}; var bd := 62.0
				for n in npcs:
					var dd: float = npcs[n].pos.distance_to(P.pos)
					if dd < bd: bd = dd; best = {"id": "ft:" + n, "pos": npcs[n].pos, "r": 62.0, "label": "Give the packet to %s" % String(n).capitalize()}
				return best
			"derby":
				if String(fe.get("pip", "")) == "ask" and P.pos.distance_to(npcs.pip.pos) < 110.0: return {"id": "ft:pip", "pos": npcs.pip.pos, "r": 110.0, "label": "Grab hold of Pip"}
				if P.pos.distance_to(POND) < 330.0 and cast_spot(P.pos, (POND - P.pos).normalized()) != Vector2.INF: return {"id": "ft:cast", "pos": P.pos, "r": 90.0, "label": "Cast"}
				return {}
		return {}
	var t: Dictionary = super()
	if room == "" and G.fest_key() != "" and P.pos.distance_to(fest_at()) < 90.0 and String(t.get("id", "")) != "vesper":
		var nm: String = String(G.FEST[G.fest_key()].n)
		return {"id": "fest", "pos": fest_at(), "r": 90.0, "label": "%s (you've been)" % nm if G.fest_done() else ("Join in: %s" % nm if fest_open() else "%s  (from %s)" % [nm, "6pm" if G.fest_key() == "lantern" else "9am"])}
	return t

func fest_start() -> void:
	var k := G.fest_key()
	if G.fest_done(): toast("You've had your go. Next season's won't be long.", 2.4); return
	if not fest_open(): toast("Not yet. It starts at %s." % ("6pm, once it's dark" if k == "lantern" else "9am"), 2.4); return
	call("fe_" + k)

func fe_do(what: String) -> void:
	match String(fe.k):
		"plant": swap_give(what)
		"derby":
			if what == "pip": derby_pip()
			else: P.face = (POND - P.pos).normalized(); var e0: float = float(G.s.en); G.s.en = maxf(e0, 20.0); start_fish(); G.s.en = e0      # it's a holiday: no energy

# ---- spring: the Seed Swap
const SWAP := {
	"marta": ["Whoever gets this one is going to weigh it first.", "Two ounces. And a bit. ...What? It's a good packet."],
	"brann": ["This wants to go in deep. Somebody who'll hit the ground as if it owed them money.", "How deep? ...No. I'll do it till it stops me."],
	"wick": ["This needs water every single day. It's for somebody who'll forget, and then worry about it all night.", "Oh no. Oh, that's a lot of responsibility. I'll sit up with it."],
	"tolly": ["This likes its feet wet.", "Watercress. I'll put it by the step. It'll be the only one of us that's meant to be damp."],
	"ashe": ["Fifty years before this one flowers. Give it to somebody who's good at waiting.", "Fifty? I can do fifty. I've done fifty. ...I'll want somebody to have it after."],
	"fenn": ["This one's no use at all without a label.", "I've a label. I've several labels. I've a label for the labels."],
	"bree": ["Something's going to eat this before it flowers. Somebody who won't mind that.", "Ooh, who d'you think? The goat? It'll be the goat."],
	"odo": ["Salt won't hurt it, and nor will wind. Somebody whose windowsill rattles.", "That'll be the back bedroom. It could do with something in it that isn't a barometer."],
	"wren": ["That's not a seed for a person. It's for forty thousand of them.", "Borage. They'll be drunk by June. Thank you."],
	"pip": ["It dies right back to nothing, and you think that's it. And then it comes up. Somebody who counts everybody in.", "It comes back? Every time? ...I'll put it by the door, where I can see it."]}
const SWAP_NO := ["That's kind. I don't think it's meant for me. But I'll look after it.", "For me? Are you sure? ...No, no. I'll find it a pot.", "I'll take it. I'm not saying you're right."]
func fe_plant() -> void:
	var who: Array = SWAP.keys(); who.shuffle()
	fe = {"k": "plant", "i": 0, "who": who.slice(0, 4), "ok": 0, "had": []}; fe_ring(FE_C, 206.0, 112.0); P.pos = FE_C + Vector2(0, 92)
	tell([["Elder Ashe", "Everybody brings a packet, and nobody says what's in it. You hand each one on to whoever ought to have it."], ["Elder Ashe", "There's something written on the front. That's all the help you get. Aldric gave me cress four years running."], ["", swap_line()]])
func swap_line() -> String: return "The %s packet says: \"%s\"" % [["first", "second", "third", "last"][int(fe.i)], SWAP[fe.who[int(fe.i)]][0]]
func swap_give(id: String) -> void:
	var right: bool = String(fe.who[int(fe.i)]) == id; var nm: String = String(G.NPCS[id].n)
	if right: fe.ok = int(fe.ok) + 1; Sfx.play("accept", -4.0); fx_burst(npcs[id].pos + Vector2(0, -20), Color("ffd070"), 12, 60.0, 50.0)
	G.add_friend(id, 4 if right else 1)
	fe.i = int(fe.i) + 1; var rows: Array = [[nm, SWAP[id][1] if right else SWAP_NO[int(fe.i) % 3]]]
	if int(fe.i) < 4: rows.append(["", swap_line()]); tell(rows); return
	tell(rows, swap_end)
func swap_end() -> void:
	var n: int = int(fe.ok); G.s["fe_bed"] = {"day": int(G.s.day), "n": n}; _build_solids(); G.fest_enter()
	run_cs([{"t": "pan", "to": FE_BED.get_center() + Vector2(0, 40), "d": 1.2}] + sayl([
		["", ["Nobody's got what they were meant to have, and they've all swapped among themselves already, behind the well.", "One of them went to the right door. The other three are being passed about behind the well.", "Two out of four. Ashe says that's better than he's ever done.", "Three out of four. The other one's having a lovely time, by the look of it.", "Four out of four. It goes a bit quiet. You've only been here a season, and you know who they are."][n]],
		["", "What's left over goes into the bed by the well, all in together. Nobody writes down what."], ["Marta Reed", "And that's yours. You've to walk past it all summer."]]) + [{"t": "title", "text": "The Planting Festival|Seeds to take home, and everybody's a little friendlier", "d": 3.6}])
	cs_on_done = fe_end

# ---- summer: the Fishing Derby
func fe_derby() -> void:
	fe_ring(POND + Vector2(0, 6), 262.0, 178.0)
	for w in [["tolly", Vector2(-196, 40)], ["odo", Vector2(196, 40)], ["pip", Vector2(120, -138)]]:
		var p: Vector2 = POND + w[1]
		for r in 8: if out_blocked(p): p += Vector2(w[1]).normalized() * 12.0
		npcs[w[0]].pos = p; npcs[w[0]].face = (POND - p).normalized()
	var r2 := RandomNumberGenerator.new(); r2.randomize()
	fe = {"k": "derby", "t": -3.0, "you": 0, "n": 0, "riv": {"tolly": 0, "odo": 0, "pip": 0}, "plan": [], "pip": ""}
	for w in [["tolly", 9.0, 30], ["odo", 11.0, 26], ["pip", 14.0, 13]]:
		var tt: float = r2.randf_range(4.0, 8.0)
		while tt < DERBY_T - 1.0: fe.plan.append([tt, w[0], int(float(w[2]) * r2.randf_range(0.7, 1.3))]); tt += float(w[1]) * r2.randf_range(0.8, 1.25)
	fe.plan.sort_custom(func(a, b): return a[0] < b[0])
	P.pos = POND + Vector2(0, -150)
	for r in 8: if out_blocked(P.pos): P.pos += Vector2(0, -12)
	P.face = Vector2.DOWN; G.catches_n = 0
	tell([["Tolly the Diver", "Ninety seconds. Every fish counts, and we go by the length. I've won this eleven years."], ["Odo the Harbour Master", "Nine."], ["Tolly the Diver", "Eleven. Two of them you were in the pond."], ["", "(Fish from anywhere round the pond. It costs no energy today, and you keep what you catch.)"]])

func derby_tick(dt: float) -> void:
	if not (mode == "play" or mode == "fish"): return
	var t0: float = float(fe.t); fe.t = t0 + dt
	if t0 < 0.0 and float(fe.t) >= 0.0: toast("GO!", 1.2); Sfx.play("bell", -4.0)
	if G.catches_n > int(fe.n): fe.n = G.catches_n; fe.you = int(fe.you) + G.catch_cm
	while not fe.plan.is_empty() and float(fe.plan[0][0]) <= float(fe.t):
		var c: Array = fe.plan.pop_front()
		if String(fe.pip) == "ask" and c[1] == "pip": continue
		fe.riv[c[1]] = int(fe.riv[c[1]]) + int(c[2]); fx_burst(npcs[c[1]].pos + Vector2(0, -30), Color("8fd0ff"), 6, 40.0, 40.0)
	if String(fe.pip) == "" and float(fe.t) > 48.0: fe.pip = "ask"; Sfx.play("splash", -2.0); toast("Pip: \"It's got me! It's GOT me!\"", 3.0)
	if String(fe.pip) == "ask" and float(fe.t) > 66.0: fe.pip = "wet"; toast("There's a splash. Pip comes up holding a lily pad.", 3.0)
	if float(fe.t) >= DERBY_T and act.is_empty():
		if mode == "fish": fs = {}; mode = "play"
		derby_end()
func derby_pip() -> void:
	fe.pip = "held"; fe.riv.pip = int(fe.riv.pip) + 88; fe.t = float(fe.t) + 4.0; G.add_friend("pip", 12); shake(3.0); Sfx.play("heave", -2.0)
	toast("You get Pip round the middle and pull. It's a pike. It's nearly as long as Pip.", 3.5)
func derby_end() -> void:
	Sfx.play("bell", -2.0); var y: int = int(fe.you); var rk: Array = [["you", y]]
	for r in fe.riv: rk.append([r, int(fe.riv[r])])
	rk.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[0] == "you")); var pl := 0
	for i in rk.size(): if rk[i][0] == "you": pl = i
	var prize: int = [400, 200, 80, 80][pl]; G.s.gold += prize; G.fest_mark(); var win: String = String(rk[0][0])
	var rows: Array = [["", "Everybody lays theirs out along the grass. %s" % ", ".join(rk.map(func(e): return "%s, %dcm" % ["You" if e[0] == "you" else String(G.NPCS[e[0]].n).split(" ")[0], e[1]]))]]
	if win == "you": rows += [["Tolly the Diver", "Well, that's... that's a very good pond. I taught you that. I want that written down."], ["Odo the Harbour Master", "Nine years."]]
	elif win == "tolly": rows += [["Tolly the Diver", "Twelve."], ["Odo the Harbour Master", "TEN."]]
	elif win == "odo": rows += [["Odo the Harbour Master", "I'd like everybody to look at that. I'd like it looked at."], ["Tolly the Diver", "I'll be underneath your boat tonight, Odo. I'm only saying."]]
	else: rows += [["Guildmaster Pip", "I won? I WON? I didn't even let go of it on purpose!"]]
	if String(fe.pip) == "held": rows.append(["Guildmaster Pip", "I'd have been in. I'd have been right in. You lost four seconds on me."])
	elif String(fe.pip) == "wet": rows.append(["", "Somebody's put a blanket round Pip. Pip is still holding the lily pad."])
	fe["st"] = "end"
	run_cs(sayl(rows) + [{"t": "title", "text": "The Fishing Derby|%s, and %dg" % [["First", "Second", "Third", "Last, but you turned up"][pl], prize], "d": 3.6}]); cs_on_done = fe_end

# ---- autumn: the Harvest Fair
func fair_kind(it: String) -> String:
	if G.CROPS.has(G.crop_base(it)): return "crop"
	if G.FISH.has(it): return "fish"
	if G.FORAGE.has(it): return "wild"
	return "dish" if it.begins_with("dish_") else "made"
func fe_harvest() -> void:
	var its: Array = G.s.crops.keys().filter(func(k): return int(G.s.crops[k]) > 0 and G.gift_giftable(k))
	if its.size() < 3: say_lines([{"who": "Marta Reed", "text": "It's three things on a table. You've brought %s. Go and see what you've got, we're here till eight." % ["nothing", "one", "two"][its.size()]}]); return
	fe = {"k": "harvest", "put": []}; fe_ring(FE_C, 206.0, 112.0); P.pos = FE_TABLE + Vector2(0, 58)
	for w in [["marta", -84], ["ashe", 0], ["wick", 84]]: npcs[w[0]].pos = FE_TABLE + Vector2(w[1], -52); npcs[w[0]].face = Vector2.DOWN
	tell([["Marta Reed", "Three things, any three. I'm looking for one that'd sell."], ["Elder Ashe", "I'm looking for something Aldric would've known the name of. It was all roots and flour, in his day."], ["Wick", "I just like it when they're not all the same sort of thing. That's nutrition. I think that's nutrition."]], fair_pick)
func fair_pick() -> void:
	var its: Array = []
	for k in G.s.crops: if int(G.s.crops[k]) > 0 and G.gift_giftable(k) and not k in fe.put: its.append({"label": "%s  %dg" % [G.item_name(k), G.item_sell(k)], "id": k})
	its.sort_custom(func(a, b): return G.item_sell(a.id) > G.item_sell(b.id)); its = its.slice(0, 16)
	open_menu("On the table: %s" % ("nothing yet" if fe.put.is_empty() else " and ".join(fe.put.map(func(k): return G.item_name(k).to_lower()))), its, func(c):
		fe.put.append(String(c)); Sfx.play("accept", -6.0)
		if fe.put.size() < 3: fair_pick()
		else: fair_judge()
		return false)
	quiet = true
const OLD_CROPS := ["turnip", "potato", "carrot", "wheat", "pumpkin"]
func fair_marks(put: Array) -> Array:
	var top := 0; var old := 0; var kinds := {}
	for k in put: top = maxi(top, G.item_sell(k)); old += 1 if G.crop_base(k) in OLD_CROPS else 0; kinds[fair_kind(k)] = 1
	return [5 if top >= 100 else 4 if top >= 70 else 3 if top >= 45 else 2 if top >= 25 else 1, [1, 4, 5, 5][old], [0, 1, 4, 5][kinds.size()]]
func fair_judge() -> void:
	var m: Array = fair_marks(fe.put); var tot: int = int(m[0]) + int(m[1]) + int(m[2]); var tier: int = 0 if tot >= 12 else 1 if tot >= 8 else 2; var prize: int = [500, 250, 100][tier]
	var pick := func(a: Array, v: int): return a[2 if v >= 4 else 1 if v >= 3 else 0]
	var rows: Array = [["Marta Reed", "%s  (%d out of 5)" % [pick.call(["I'd have to give it away. I'd have to give something away WITH it.", "It'd go. By the Thursday.", "I'd put that in the window. I'd put it in the window and not sell it."], m[0]), m[0]]],
		["Elder Ashe", "%s  (%d out of 5)" % [pick.call(["He'd have walked round that twice. He'd have asked you if it was a hat.", "He'd have had a guess.", "Oh, he'd have known that. He'd have said, that's a proper one, that is, and he'd have eaten it raw."], m[1]), m[1]]],
		["Wick", "%s  (%d out of 5)" % [pick.call(["It's three of the same sort of thing. It's fine. I have that a lot.", "That's a start.", "That's a whole meal. That's more than I've had since Tuesday."], m[2]), m[2]]]]
	tell(rows, func(): fe["prize"] = prize; fe["tier"] = tier; open_menu("%d out of 15. That's %s. Where's the ribbon going?" % [tot, ["the blue one", "the red one", "the green one"][tier]], [
		{"label": "On your own front door", "id": "door"}, {"label": "Give it to Marta. She enters every year", "id": "marta"}, {"label": "On the scarecrow", "id": "crow"}], func(c): fair_end(String(c)); return false); asking = "fest")
func fair_end(c: String) -> void:
	var prize: int = int(fe.prize); G.s.gold += prize; G.fest_mark(); G.s["ribbon"] = {"at": c, "tier": int(fe.tier)}
	var rows: Array = {"door": [["", "It looks well, on the door. You go out twice after dark to see if it's still there."]],
		"marta": [["Marta Reed", "Don't be daft. I'm a judge. I can't have a..."], ["", "She's got it on. She doesn't take it off to serve."], ["Marta Reed", "Nineteen years I've stood behind that table."]],
		"crow": [["Elder Ashe", "On the scarecrow."], ["Elder Ashe", "Well. It's been out in all weathers. It's never once complained. I've judged worse people."]]}[c]
	if c == "marta": G.add_friend("marta", 15)
	run_cs(sayl(rows) + [{"t": "title", "text": "The Harvest Fair|%dg, and you can keep the marrow somebody left" % prize, "d": 3.6}]); cs_on_done = fe_end

# ---- winter: Lantern Night
func fe_lantern() -> void:
	G.s.time = maxf(float(G.s.time), 21.0); fe = {"k": "lantern", "st": "name", "trail": []}; fe_ring(FE_C, 190.0, 104.0); P.pos = FE_C + Vector2(0, 92)
	tell([["Elder Ashe", "One each. There's a pen on a string. You put a name on it, and you don't have to say whose."], ["", "The paper's thin enough to see your fingers through. The pen's been chewed by somebody. By the time you've all got your coats on, it's gone nine."]], lan_ask)
func lan_ask() -> void:
	open_menu("Who's it for?", [{"label": "Somebody who's gone", "id": "gone"}, {"label": "Somebody who's here", "id": "here"}, {"label": "Whoever has the house after you", "id": "next"}], func(c):
		fe["name"] = String(c); G.s["lan_name"] = String(c); fe["st"] = "walk"
		tell([["Elder Ashe", "Now you go in front. It's always the newest one goes in front. That way the rest of us remember how."], ["", "(Walk your lantern east, to Pond Green. They'll follow you.)"]]); return false)
	asking = "fest"
func night_k() -> float: return 1.0 if fe_on() and String(fe.k) == "lantern" else super()
func draw_goal_arrow(o: Vector2, f: Font) -> void: if not fe_on(): super(o, f)
func banner_y() -> float: return 160.0 if fe_on() and String(fe.k) == "plant" and int(fe.i) < 4 else super()
func fe_follow(dt: float) -> void:
	var tr: Array = fe.trail
	if tr.is_empty() or P.pos.distance_to(tr[-1]) > 8.0: tr.append(P.pos)
	if tr.size() > 90: tr.pop_front()
	var i := 0
	for id in ["ashe", "marta", "wick", "brann", "tolly", "odo", "bree", "wren", "pip", "fenn"]:
		i += 1; var n: Dictionary = npcs[id]; var ix: int = tr.size() - 1 - i * 5; var to: Vector2 = tr[ix] + Vector2(0, 7.0 if i % 2 == 0 else -7.0) if ix >= 0 else n.pos
		var d: Vector2 = to - n.pos; var st: float = minf(d.length(), 215.0 * dt); n.moving = d.length() > 3.0
		if n.moving: n.pos += d.normalized() * st; n.face = d.normalized()
	if mode == "play" and P.pos.distance_to(POND) < 235.0: lan_end()
func lan_end() -> void:
	fe["st"] = "pond"; fe["t0"] = Time.get_ticks_msec(); var at: Vector2 = POND + Vector2(0, 6)
	var ids: Array = npcs.keys()
	for i in ids.size():
		var a: float = deg_to_rad(205.0 + float(i) * 130.0 / float(ids.size() - 1)); var p: Vector2 = at + Vector2(cos(a) * 214.0, sin(a) * 158.0)
		for r in 6: if out_blocked(p): p += Vector2(cos(a), sin(a)) * 12.0
		npcs[ids[i]].pos = p; npcs[ids[i]].face = (at - p).normalized(); npcs[ids[i]].moving = false
	var rows: Array = [["", "Nobody says when. Marta opens her hands, and hers goes up."], ["", "Then it's all of them, over the ice, in no sort of order. You'd half thought they'd fall."], ["Odo the Harbour Master", "I've put three on mine. Is that allowed?"], ["Marta Reed", "It's a big lantern, Odo."]]
	match String(fe.name):
		"gone": rows += [["Elder Ashe", "I saw who you'd got."], ["", "You turned it round for him, before it went. He read it. He nodded, as if you'd introduced them."]]
		"here":
			var bf := "ashe"
			for n in G.NPCS: if int(G.s.friend.get(n, 0)) > int(G.s.friend.get(bf, 0)): bf = n
			rows += [[String(G.NPCS[bf].n), "That's got my name on it."], ["", "It's too late to pretend it's somebody else's."], [String(G.NPCS[bf].n), "They're meant to be for... No. No, leave it. Look at it go, though."]]; G.add_friend(bf, 10)
		_: rows += [["", "You've written: whoever's got the house after me."], ["Elder Ashe", "Aldric wrote that. One year. It was the year before."], ["Elder Ashe", "So it got here, then. Took its time."]]
	rows.append(["", "You all stay till nobody can tell which ones are lanterns."]); G.fest_enter()
	run_cs([{"t": "pan", "to": POND, "d": 1.4}, {"t": "call", "f": func(): fe["t0"] = Time.get_ticks_msec(); Sfx.play("bell_low", -10.0)}, {"t": "wait", "d": 1.2}] + sayl(rows) + [{"t": "title", "text": "Lantern Night|You wake up tomorrow with all your strength", "d": 3.8}]); cs_on_done = fe_end

# ---- keeping it going, and what if you wander off
func play_tick(dt: float) -> void:
	super(dt)
	if fe_on() and String(fe.k) == "derby" and mode == "play": derby_tick(dt)
	if fe_on() and mode == "play" and (room != "" or P.pos.distance_to(POND if String(fe.k) == "derby" else FE_C) > (1500.0 if String(fe.k) == "lantern" else 560.0)):
		fe_end(); toast("You leave them to it. It'll keep, if you're back before it's over.", 3.0)
func fish_tick(dt: float) -> void:
	super(dt)
	if fe_on() and String(fe.k) == "derby": derby_tick(dt)
	if fe_on() and String(fe.k) == "derby": G.s.time += dt / 60.0

# ---- a new season, first thing
const TURN := [["Spring", "Somebody's left the gate open, and the whole field's come up green while nobody was looking."], ["Summer", "It's warm before you've got your boots on. There's a bee in the kitchen, and it seems to know where it's going."],
	["Autumn", "The light's gone the colour of tea. Everything that's going to be ready is ready, all at once."], ["Winter", "It's so quiet you can hear the chimney. There's one set of prints across the yard already, and they're a hen's."]]
func vx_tick(dt: float) -> void:
	super(dt)
	if mode == "play" and not fe_on() and not Tr.busy() and G.day_of_season() == 1 and int(G.s.day) > 1 and int(G.s.get("turned", 0)) != int(G.s.day) and float(G.s.time) < 10.0 and not test_mode and not soak and (shot == "" or shot == "turn"): season_turn()
const TURN2 := [["The gate's shut. You shut it. You know which way it sticks by now.", "There are more birds than last year. You find you've started counting."], ["The bee's back in the kitchen. It might be a different bee. It goes straight to the same window.", "You're up before the heat, and so is everybody else. Somebody waves from the lane, and you know who by the hat."],
	["Everything's ready at once, and this year you've got the baskets out already.", "You can smell apples from the back step. You didn't know that was coming, last year. This year you were waiting for it."], ["There's a hen's prints across the yard again. She takes the same way every time.", "It's so quiet you can hear next door's chimney, and there isn't a next door."]]
func turn_line(se: int) -> String:
	var yr: int = (int(G.s.day) - 1) / G.YEAR_DAYS + 1
	return String(TURN[se][1]) if yr < 2 else String(TURN2[se][yr % 2])
func season_turn() -> void:
	G.s["turned"] = int(G.s.day); var se: int = G.season(); var ret_room: String = room; var ret: Vector2 = P.pos; var ret_out: Vector2 = room_out
	run_cs([{"t": "dark", "to": 1.0, "d": 0.6}, {"t": "call", "f": func(): room = ""; cs_from = ret; P.pos = HOUSE_DOOR + Vector2(0, 60); cam_pos = HOUSE_DOOR + Vector2(330, 420); chunk_rev += 1}, {"t": "dark", "to": 0.0, "d": 0.9},
		{"t": "pan", "to": HOUSE_DOOR + Vector2(60, 90), "d": 3.0}, {"t": "say", "who": "", "text": turn_line(se)}, {"t": "title", "text": "%s|Year %d" % [TURN[se][0], (int(G.s.day) - 1) / G.YEAR_DAYS + 1], "d": 2.8}, {"t": "dark", "to": 1.0, "d": 0.6}])
	cs_on_done = func(): room = ret_room; room_out = ret_out; cs_from = Vector2.ZERO; P.pos = ret; cam_pos = ret; fade_to = 0.0; G.save()

# ---- what it looks like
const FE_COL := {"plant": ["8fd05a", "f6e08a", "f3a6c0", "fdf6e6"], "derby": ["4a90d8", "f4f0e4", "e8604a", "f4f0e4"], "harvest": ["e07a2a", "f0c040", "9a3a2a", "f2e2b8"], "lantern": ["ffd070", "ffb050", "ffe8a8", "ff9a5a"]}
func fe_poles() -> Array:
	if G.fest_key() == "derby": return [[POND + Vector2(-250, -128), POND + Vector2(-84, -186)], [POND + Vector2(-84, -186), POND + Vector2(96, -186)], [POND + Vector2(96, -186), POND + Vector2(258, -128)]]
	return [[Vector2(1004, 2362), Vector2(1176, 2350)], [Vector2(1296, 2350), Vector2(1478, 2362)], [Vector2(1004, 2362), Vector2(1004, 2520)], [Vector2(1478, 2362), Vector2(1478, 2540)]]
const FE_DRESS := {
	"plant": [["a11_flowers", Vector2(1040, 2420), 0.8], ["hr_basket", Vector2(1024, 2486), 0.7], ["f_sunflower3", Vector2(1168, 2368), 1.5], ["f_sunflower3", Vector2(1306, 2368), 1.5], ["tf_flower", Vector2(1466, 2578), 1.3], ["tf_flower", Vector2(1022, 2650), 1.3], ["hr_basket", Vector2(1320, 2660), 0.6]],
	"derby": [["hr_basket", Vector2(1960, 2590), 0.6], ["qy_pots", Vector2(2394, 2578), 0.7]],
	"harvest": [["po_hay", Vector2(1040, 2428), 0.7], ["g_c_pumpkin3", Vector2(1082, 2440), 1.4], ["g_c_pumpkin3", Vector2(1018, 2470), 1.1], ["f_sunflower3", Vector2(1168, 2368), 1.6], ["f_sunflower3", Vector2(1306, 2368), 1.6], ["g_c_pumpkin3", Vector2(1462, 2580), 1.3], ["pk_sacks", Vector2(1020, 2650), 0.9], ["g_c_pumpkin3", Vector2(1326, 2662), 1.1]],
	"lantern": [["tf_lampo", Vector2(1110, 2420), 1.3], ["tf_lampo", Vector2(1390, 2420), 1.3], ["tf_lampo", Vector2(1016, 2600), 1.3], ["tf_lampo", Vector2(1470, 2600), 1.3], ["tf_lampo", Vector2(1640, 2560), 1.3], ["tf_lampo", Vector2(1800, 2540), 1.3], ["tf_lampo", Vector2(1930, 2610), 1.3]]}
func bed_here() -> Dictionary:
	var b: Dictionary = G.s.get("fe_bed", {})
	return b if not b.is_empty() and int(G.s.day) - int(b.day) < G.SEASON_DAYS * 2 - G.FEST_DAY + 1 else {}

func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	var k := G.fest_key(); var big := vis.grow(140.0)
	if k != "":
		for d in FE_DRESS[k]: if big.has_point(d[1]): ds.append({"y": Vector2(d[1]).y, "k": "ftree", "nm": d[0], "p": d[1], "sc": d[2], "mod": Color.WHITE})
		for i in fe_poles().size(): if big.has_point(fe_poles()[i][0]): ds.append({"y": Vector2(fe_poles()[i][0]).y + 1.0, "k": "vx", "w": "fe_bunt", "i": i})
		if k == "derby" and big.has_point(FE_BOARD): ds.append({"y": FE_BOARD.y, "k": "ftree", "nm": "wk_board", "p": FE_BOARD, "sc": 0.9, "mod": Color.WHITE})
		if k == "harvest" and big.has_point(FE_TABLE): ds.append({"y": FE_TABLE.y, "k": "vx", "w": "fe_table"})
	if not bed_here().is_empty() and big.has_point(FE_BED.position): ds.append({"y": FE_BED.end.y - 8.0, "k": "vx", "w": "fe_bed"})
	var rb: Dictionary = G.s.get("ribbon", {})
	if String(rb.get("at", "")) == "door" and vis.has_point(HOUSE_DOOR): ds.append({"y": HOUSE_DOOR.y + 1.0, "k": "vx", "w": "fe_rib"})

# a paper lantern, by hand: there isn't one in any of the packs
func lan(at: Vector2, sc: float = 1.0, k: float = 1.0) -> void:
	var w := 5.0 * sc; var h := 13.0 * sc; var fl: float = 0.92 + 0.08 * sin(float(Time.get_ticks_msec()) / 130.0 + at.x)
	draw_rect(Rect2(at + Vector2(-w - 1.0, -h - 1.0), Vector2(w * 2.0 + 2.0, h + 2.0)), Color(0.36, 0.20, 0.10, k)); draw_rect(Rect2(at + Vector2(-w, -h), Vector2(w * 2.0, h)), Color(1.0, 0.74 * fl, 0.34, k))
	draw_rect(Rect2(at + Vector2(-w * 0.55, -h * 0.72), Vector2(w * 1.1, h * 0.6)), Color(1.0, 0.92 * fl, 0.62, k)); draw_rect(Rect2(at + Vector2(-w * 0.6, -h - 3.0 * sc), Vector2(w * 1.2, 2.0 * sc)), Color(0.46, 0.27, 0.13, k)); draw_rect(Rect2(at + Vector2(-w * 0.7, 0), Vector2(w * 1.4, 2.0 * sc)), Color(0.46, 0.27, 0.13, k))
func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	match String(e.get("w", "")):
		"fe_bunt":
			var k := G.fest_key(); var a: Vector2 = fe_poles()[int(e.i)][0]; var b: Vector2 = fe_poles()[int(e.i)][1]; var up := Vector2(0, -74)
			for p in [a, b]: draw_rect(Rect2(p + Vector2(-2, -76), Vector2(4, 76)), Color("5a3e26")); draw_rect(Rect2(p + Vector2(-2, -76), Vector2(1, 76)), Color("8a6440"))
			var n: int = maxi(3, int(a.distance_to(b) / (30.0 if k == "lantern" else 17.0))); var last: Vector2 = a + up
			for i in n + 1:
				var q: float = float(i) / float(n); var pt: Vector2 = (a + up).lerp(b + up, q) + Vector2(0, sin(q * PI) * 20.0); draw_line(last, pt, Color("4a3524"), 1.5); last = pt
				if i == 0 or i == n: continue
				var col := Color(String(FE_COL[k][i % 4])); var sw: float = sin(tms / 520.0 + float(i)) * 1.5
				if k == "lantern": draw_circle(pt + Vector2(sw, 9), 6.0, col); draw_circle(pt + Vector2(sw, 9), 3.0, Color("fff6d8")); draw_rect(Rect2(pt + Vector2(sw - 2.0, 2), Vector2(4, 2)), Color("6a4a2a"))
				else: draw_colored_polygon(PackedVector2Array([pt + Vector2(-6, 0), pt + Vector2(6, 0), pt + Vector2(sw, 13)]), col.darkened(0.25)); draw_colored_polygon(PackedVector2Array([pt + Vector2(-5, 0), pt + Vector2(5, 0), pt + Vector2(sw, 11)]), col)
		"fe_table":
			Art.piece(self, "wk_table", FE_TABLE, 0.8); var put: Array = fe.get("put", [])
			for i in 3:
				var at: Vector2 = FE_TABLE + Vector2(-52 + i * 52, -26)
				if i < put.size(): item_spr(String(put[i]), at, 1.1)
				elif not fe_on(): Art.piece(self, ["g_c_pumpkin3", "g_i_sunflower", "g_c_pumpkin2"][i], at + Vector2(0, 2), 1.0)
		"fe_bed":
			var r := FE_BED; draw_rect(r, Color("6b4a30")); draw_rect(r.grow(-4), Color("4e3524"))
			for i in 4: draw_rect(Rect2(r.position + Vector2(8, 10 + i * 11), Vector2(r.size.x - 16, 3)), Color("5f4230"))
			var b: Dictionary = bed_here(); var age: int = int(G.s.day) - int(b.day); var st: int = clampi(age / 2, 0, 3); var rr := RandomNumberGenerator.new(); rr.seed = int(b.day)
			for i in 6 + int(b.n) * 4:
				var at: Vector2 = r.position + Vector2(12.0 + rr.randf() * (r.size.x - 24.0), 16.0 + float(i % 4) * 11.0); var kk: int = rr.randi() % 3
				if kk == 0 or st < 2: Art.piece(self, "f_sunflower%d" % st, at, 0.9)
				else: Art.piece(self, "fu_pl_daisy" if kk == 1 else "tf_flower", at, 0.7, [Color.WHITE, Color(1.0, 0.7, 0.85), Color(1.0, 0.85, 0.4)][i % 3])
		"fe_rib":
			var c := HOUSE_DOOR + Vector2(0, -44); var col := Color(["3a6ad0", "c8402e", "4a9a4a"][int(G.s.ribbon.tier)])
			draw_rect(Rect2(c + Vector2(-5, 4), Vector2(4, 13)), col.darkened(0.2)); draw_rect(Rect2(c + Vector2(1, 4), Vector2(4, 11)), col.darkened(0.2)); draw_circle(c, 7.0, col.darkened(0.25)); draw_circle(c, 5.5, col); draw_circle(c, 2.6, Color("fdf6e6"))
		_: super(e, f, tms)

func item_spr(k: String, at: Vector2, sc: float) -> void:
	var ic: Variant = G.item_icon(k)
	if typeof(ic) == TYPE_ARRAY and ic.size() > 0: Art.piece(self, String(ic[0]), at, sc, ic[1] if ic.size() > 1 and typeof(ic[1]) == TYPE_COLOR else Color.WHITE)

func fe_lans() -> Array:      # every lantern there is to see tonight: [where, how bright]
	var out: Array = []
	if not fe_on() or String(fe.k) != "lantern": return out
	if String(fe.st) != "pond":
		for id in npcs: out.append([npcs[id].pos + Vector2(13, -8), 1.0])
		if String(fe.st) == "walk": out.append([P.pos + Vector2(14, -8), 1.3])
	else:
		var t: float = float(Time.get_ticks_msec() - int(fe.t0)) / 1000.0
		for i in 11:      # up, each at its own pace, and smaller as they go
			var k: float = maxf(0.0, t - float((i * 7) % 11) * 0.55); var th: float = deg_to_rad(205.0 + float(i % 10) * 14.4)
			var from: Vector2 = POND + Vector2(cos(th) * 200.0, -90.0 + absf(cos(th)) * 40.0) if i < 10 else P.pos + Vector2(12, -14)
			out.append([from + Vector2(sin(k * 0.5 + float(i) * 1.7) * 12.0 * minf(k, 3.0) + k * 3.0, -k * (15.0 + float(i % 4) * 3.0)), maxf(0.35, 1.25 - k * 0.045)])
	return out
func draw_lamp_glows(o: Vector2, k: float) -> void:
	if G.fest_key() == "lantern" and room == "" and (fe_on() or float(G.s.time) >= 20.0): draw_rect(Rect2(o - Vector2(20, 20), Vector2(1320, 760)), Color(0.02, 0.03, 0.11, 0.44 if fe_on() else 0.28))      # they put the lamps out for it
	super(o, k)
	if G.fest_key() != "lantern": return
	var pts: Array = fe_lans()
	for d in FE_DRESS.lantern: pts.append([Vector2(d[1]) + Vector2(0, -40), 0.9])
	for w in fe_poles(): for i in 4: pts.append([Vector2(w[0]).lerp(w[1], (float(i) + 0.5) / 4.0) + Vector2(0, -52), 0.8])
	if fe_on() and String(fe.get("st", "")) == "pond":      # and the ice has them as well, upside down
		for p in fe_lans(): var ry: float = POND.y - 60.0 + (POND.y - 90.0 - float(p[0].y)) * 0.55; if absf(ry - POND.y) < 120.0: Art.glow(self, Vector2(lerpf(POND.x, p[0].x, 0.55), ry), 30.0, Color(1.0, 0.78, 0.42), 0.34 * k)
	for p in pts:
		if not Rect2(o - Vector2(90, 90), Vector2(1460, 900)).has_point(p[0]): continue
		Art.glow(self, p[0], 76.0 * float(p[1]), Color(1.0, 0.80, 0.42), 0.29 * k)
		draw_circle(p[0], 4.0, Color(1.0, 0.95, 0.74, 0.7 * k))

func draw_hud(o: Vector2, f: Font) -> void:
	if fe_on() and String(fe.k) == "lantern" and not photo: for p in fe_lans(): lan(Vector2(p[0]) + Vector2(0, 6), float(p[1]) * 0.8)
	super(o, f)
	if not fe_on() or photo or not (mode == "play" or mode == "fish"): return
	if String(fe.k) == "plant" and int(fe.i) < 4:
		var r := Rect2(o + Vector2(320, 86), Vector2(640, 62)); Art.panel(self, r, 0.92)
		Art.ds(self, f, r.position + Vector2(0, 22), "Packet %d of 4: who's it for?" % (int(fe.i) + 1), HORIZONTAL_ALIGNMENT_CENTER, 640, 15, Art.UI_BRASS)
		Art.dms(self, f, r.position + Vector2(16, 44), String(SWAP[fe.who[int(fe.i)]][0]), HORIZONTAL_ALIGNMENT_CENTER, 608, 14, 2, Art.UI_INK)
	if String(fe.k) == "derby":
		var r2 := Rect2(o + Vector2(1030, 86), Vector2(226, 142)); Art.panel(self, r2, 0.92); var left: int = int(ceil(DERBY_T - maxf(0.0, float(fe.t))))
		Art.ds(self, f, r2.position + Vector2(16, 26), "The Derby", HORIZONTAL_ALIGNMENT_LEFT, 120, 16, Art.UI_BRASS); Art.ds(self, f, r2.position + Vector2(110, 26), "%d:%02d" % [left / 60, left % 60], HORIZONTAL_ALIGNMENT_RIGHT, 100, 18, Color("ff8a6a") if left <= 10 else Art.UI_INK)
		var rk: Array = [["You", int(fe.you)], ["Tolly", int(fe.riv.tolly)], ["Odo", int(fe.riv.odo)], ["Pip", int(fe.riv.pip)]]; rk.sort_custom(func(a, b): return a[1] > b[1])
		for i in 4: Art.ds(self, f, r2.position + Vector2(16, 52 + i * 22), "%d  %s" % [i + 1, rk[i][0]], HORIZONTAL_ALIGNMENT_LEFT, 120, 15, Color("ffd98a") if rk[i][0] == "You" else Art.UI_INK); Art.ds(self, f, r2.position + Vector2(110, 52 + i * 22), "%dcm" % rk[i][1], HORIZONTAL_ALIGNMENT_RIGHT, 100, 15, Color("ffd98a") if rk[i][0] == "You" else Art.UI_INK)
