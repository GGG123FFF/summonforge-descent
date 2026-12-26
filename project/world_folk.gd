extends "res://world_cove.gd"
# ---------------------------------------------------------------- the living village (v0.62)
# What the villagers do when they meet: conversations you can overhear, and one gathering most days of the week that
# you can join in with. Their walks, routines and whereabouts are in world_core.gd ("npc helpers"); every word they
# say, and the week's plan (Fk.GATHER), is in folk.gd.

const FK_HEAR := 230.0                       # close enough to overhear
const FK_PROPS := {"story": [["na_firepit", Vector2(0, 14), 1.6]], "cards": [["fu_tbl_card", Vector2(16, 18), 2.0]],
	"picnic": [["fu_rug_rr", Vector2(0, 38), 2.0], ["a13_basket", Vector2(4, 6), 1.3]], "garden": [["a13_basket", Vector2(-34, 34), 1.4]], "river": []}
var chat := {}                               # the exchange going on now: {who, lines, i, t}
var chat_cd := 6.0

func vx_tick(dt: float) -> void:
	super(dt)
	if room == "" and mode == "play": chat_tick(dt)

# ---- overheard
func chat_ready(a: String, b: String) -> bool:
	if not (npcs.has(a) and npcs.has(b)) or not (npc_here(a) and npc_here(b)): return false
	return npcs[a].path.is_empty() and npcs[b].path.is_empty() and String(npcs[a].at) == String(npcs[b].at)

# something they haven't said before if there is anything; the same exchange never twice in a week
func chat_pick() -> int:
	var seen: Dictionary = G.s.get("chats", {})
	var best := -1
	var bd := 1e9
	for i in Fk.CHATS.size():
		var w: Array = Fk.CHATS[i][0]
		if Fk.CHAT_NEED.has(i) and not Fk.holds(String(Fk.CHAT_NEED[i]), String(w[0]), "inn" if room == "inn" else "out"): continue
		if not chat_ready(w[0], w[1]): continue
		var d: float = P.pos.distance_to((npc_spot(w[0]) + npc_spot(w[1])) * 0.5)
		var last: int = int(seen.get(str(i), -99))
		if d > FK_HEAR or int(G.s.day) - last < 7: continue
		var score: float = float(maxi(last, 0)) * 1000.0 + d
		if score < bd: bd = score; best = i
	return best

func chat_tick(dt: float) -> void:
	if chat.is_empty():
		chat_cd -= dt
		if chat_cd > 0.0: return
		chat_cd = 1.5
		var i := chat_pick()
		if i < 0: return
		if not G.s.has("chats"): G.s["chats"] = {}
		G.s.chats[str(i)] = int(G.s.day)
		chat = {"who": Fk.CHATS[i][0], "lines": Fk.CHATS[i].slice(1), "i": -1, "t": 0.0}
	chat.t -= dt
	if chat.t > 0.0: return
	chat.i += 1
	# someone's been called away, or you've wandered off: the rest of it wasn't for you
	if int(chat.i) >= chat.lines.size() or not chat_ready(chat.who[0], chat.who[1]) or P.pos.distance_to(npc_spot(chat.who[0])) > FK_HEAR * 1.6:
		chat = {}; chat_cd = 22.0; return
	var ln: Array = chat.lines[chat.i]
	var hold: float = 1.7 + float(String(ln[1]).length()) * 0.05
	npc_bub.erase(chat.who[1 - int(ln[0])])
	npc_bub[chat.who[int(ln[0])]] = {"s": String(ln[1]), "t": hold}
	chat.t = hold + 0.15

# ---- gatherings
func gather_here() -> Array:
	var g: Dictionary = Fk.gather_now()
	if g.is_empty(): return []
	return (g.who as Array).filter(func(id): return npcs.has(id) and npc_here(id) and npcs[id].path.is_empty() and String(npcs[id].at) == String(g.at))

func gather_open() -> bool: return not Fk.joined() and gather_here().size() >= 2

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	var g: Dictionary = Fk.gather_now()
	if g.is_empty() or pp.distance_to(NODES[g.at]) > 150.0 or not gather_open(): return
	list.append({"id": "fk:join", "pos": NODES[g.at], "r": 74.0, "label": "%s: %s" % [g.n, String(g.join).to_lower()]})

func vx_world_interact(id: String) -> bool:
	if id == "fk:join": gather_join(); return true
	return super(id)

func vx_npc_items(id: String, its: Array) -> void:
	super(id, its)
	if room == "" and gather_open() and id in gather_here(): its.insert(1, {"label": "%s: %s" % [Fk.gather_now().n, String(Fk.gather_now().join).to_lower()], "id": "join"})

func vx_npc_pick(id: String, c: String) -> bool:
	if c == "join": call_deferred("gather_join"); return true
	return super(id, c)

func names_of(ids: Array) -> String:
	var ns: Array = ids.map(func(k): return npc_short(k))
	return ns[0] if ns.size() == 1 else "%s and %s" % [", ".join(ns.slice(0, -1)), ns[-1]]

# once a day, and everyone there likes you a little better for it
func gather_join() -> void:
	if not gather_open(): return
	var g: Dictionary = Fk.gather_now()
	var here_ids: Array = gather_here()
	if String(g.id) == "cards":
		var its: Array = here_ids.map(func(k): return {"label": "Sit down opposite %s" % npc_short(k), "id": k})
		its.append({"label": "Just watch", "id": "no"})
		open_menu("Card night: beat somebody and win two cards. Who will you play?", its, func(c):
			if c == "no": return false
			gather_done(here_ids); G.save(); call_deferred("card_table", String(c), true)
			return false)
		return
	gather_done(here_ids)
	var who: String = names_of(here_ids)
	var lines: Array = []
	match String(g.id):
		"story":
			var t: Array = Fk.tale()
			lines = [{"who": "", "text": "Somebody shuffles up to make room. %s." % String(t[0])}, {"who": "Elder Ashe" if "ashe" in here_ids else G.NPCS[here_ids[0]].n, "text": t[1]}, {"who": "", "text": t[2]}]
		"river":
			G.s["river_day"] = int(G.s.day)
			lines = [{"who": "", "text": "You stand in the row with %s. Nobody says much. That seems to be the point of it." % who},
				{"who": "", "text": "(They show you where the fish lie. Bites come quicker for the rest of today.)"}]
		"garden":
			var crops: Array = G.CROP_ORDER.filter(func(c): return G.season() in (G.CROPS[c].se as Array))
			var cr: String = String(crops[(int(G.s.day) * 7) % crops.size()]) if not crops.is_empty() else "turnip"
			G.inv_add("seeds", cr, 3)
			lines = [{"who": "", "text": "You weed the lane-side beds with %s until your knees complain." % who}, {"who": "", "text": "(They send you off with 3 %s seeds.)" % G.item_name(cr).to_lower()}]
		"picnic":
			G.s.en = minf(float(G.s.en) + 40.0, float(G.max_en()))
			lines = [{"who": "", "text": "There is far too much food. %s have clearly planned for you." % who}, {"who": "", "text": "(+40 energy, and a sit-down you didn't know you needed.)"}]
	lines.append({"who": "", "text": "(+2 friendship with %s.)" % who})
	Sfx.play("plant", -6.0)
	say_lines(lines)
	G.save()

func gather_done(ids: Array) -> void:
	G.s["gather_day"] = int(G.s.day)
	for k in ids: G.add_friend(k, 2)

# what's on, in the Journal's happenings
func gather_line() -> String:
	var g: Dictionary = Fk.gather_today()
	var cl: Array = Fk.call_today(); var also: String = "" if cl.is_empty() else "%s and %s are meeting %s, about %s." % [npc_short(cl[0]), npc_short(cl[1]), PLACE[cl[2]], hfmt(float(cl[3]) + (1.5 if String(cl[2]) == "qmid" else 0.5))]
	if not g.is_empty(): return "%s: TODAY, %s to %s, %s.%s" % [g.n, hfmt(float(g.t[0])), hfmt(float(g.t[1])), PLACE[g.at], "" if also == "" else " " + also]
	if also != "": return also
	return "In the village: something on most days. River morning, story night, the garden, card night, and a picnic over in Brookside."

# ---- drawing: what's brought out for it goes away again afterwards
func vx_world_ds(ds: Array, vis: Rect2) -> void:
	super(ds, vis)
	var g: Dictionary = Fk.gather_now()
	if g.is_empty() or not vis.grow(160).has_point(NODES[g.at]) or gather_here().is_empty(): return
	var c: Vector2 = NODES[g.at]
	for i in FK_PROPS[g.id].size():
		var pr: Array = FK_PROPS[g.id][i]
		ds.append({"y": c.y - 80.0 if String(pr[0]).begins_with("fu_rug") else c.y + Vector2(pr[1]).y, "k": "vx", "w": "gather", "p": c + Vector2(pr[1]), "nm": pr[0], "sc": pr[2]})

func vx_draw_ds(e: Dictionary, f: Font, tms: float) -> void:
	if String(e.get("w", "")) != "gather": super(e, f, tms); return
	if String(e.nm) == "na_firepit":
		var fl: float = 0.5 + 0.5 * sin(tms / 140.0) * sin(tms / 330.0)
		draw_circle(Vector2(e.p) + Vector2(0, -20), 78.0 + fl * 8.0, Color(1.0, 0.6, 0.2, 0.07 + 0.03 * fl))
		draw_circle(Vector2(e.p) + Vector2(0, -20), 44.0 + fl * 5.0, Color(1.0, 0.65, 0.25, 0.10 + 0.04 * fl))
	Art.piece(self, String(e.nm), e.p, float(e.sc))
