extends "res://card_ui.gd"
# The card book: every Summonforge card, the ones you have and the ones you don't, and the deck for each faction.
# Opened from the pause menu, from Marta's stall after a pack, or from the card table (then it goes back there).
#   LB / RB  faction      LT / RT  page      Y  what's shown      X  clear the filters      A  in or out of the deck      B  back
const COLS := 6
const ROWS := 2
const PER := COLS * ROWS
const CW := 134.0
const CH := 206.0
const GX := 24.0
const GY := 150.0
const SIDE := Rect2(886, 60, 374, 650)
const SHOWS := [["all", "Every card"], ["own", "Cards I have"], ["miss", "Missing"], ["deck", "In this deck"], ["new", "New"]]
const TYPES := [["", "Any type"], ["unit", "Units"], ["spell", "Spells"], ["gear", "Gear"]]
const RARS := [["", "Any rarity"], ["rare", "Rare"], ["epic", "Epic"], ["legendary", "Legendary"], ["start", "Starters"]]
const SORTS := [["cost", "Sort: cost"], ["best", "Sort: strongest"], ["rar", "Sort: rarity"], ["name", "Sort: name"]]
const COSTS := [[0, "Any cost"], [1, "Costs 1"], [2, "Costs 2"], [3, "Costs 3"], [4, "Costs 4"], [5, "Costs 5"], [6, "Costs 6"], [7, "Costs 7+"]]

var fac := "ember"
var f_show := 0
var f_type := 0
var f_rar := 0
var f_sort := 0
var f_cost := 0
var f_tag := ""
var page := 0
var ids: Array = []
var msg := ""
var msg_t := 0.0
var last_card := ""
var reveal: Array = []       # a pack just opened: [{id, t}]
var reveal_n := ""
var done_t := 0.0
var shotn := ""

func _ready() -> void:
	_load_data()
	rng.randomize()
	fac = String(Cl.cg().get("f", "ember"))
	if not fac in FACS: fac = "ember"
	var a := OS.get_cmdline_user_args()
	for s in a: if s.begins_with("--shot="): shotn = s.substr(7)
	if shotn != "": _shot(); return
	refresh()
	if String(G.card_duel.get("pack", "")) != "":
		var pk: String = String(G.card_duel.pack)
		G.card_duel.erase("pack"); open_pack(pk)
	focus_on("card:0")

func opts() -> Array: return [f_show, f_cost, f_type, f_rar, f_tag, f_sort]
func filtered() -> bool: return f_cost != 0 or f_type != 0 or f_rar != 0 or f_tag != "" or f_show != 0

func matches(id: String) -> bool:
	var c: Dictionary = C[id]
	var sp: bool = c.has("r")
	match String(SHOWS[f_show][0]):
		"own": if sp and not Cl.has(id): return false
		"miss": if not sp or Cl.has(id): return false
		"deck": if sp and not Cl.in_deck(fac, id): return false
		"new": if not G.s.get("cg", {}).get("new", {}).has(id): return false
	if f_cost > 0 and clampi(int(c.c), 1, 7) != f_cost: return false
	if f_type > 0 and String(c.t) != String(TYPES[f_type][0]): return false
	if f_rar > 0 and (String(c.r) if sp else "start") != String(RARS[f_rar][0]): return false
	return f_tag == "" or f_tag in Cl.tags(id)

func refresh() -> void:
	ids = (DECKS[fac] + POOLS[fac]).filter(matches)
	var ro := {"legendary": 0, "epic": 1, "rare": 2, "": 3}
	var key: String = SORTS[f_sort][0]
	ids.sort_custom(func(a, b):
		var ca: Dictionary = C[a]; var cb: Dictionary = C[b]
		var x: Array = []
		match key:
			"cost": x = [int(ca.c) - int(cb.c)]
			"best": x = [Cl.rating(b) - Cl.rating(a), int(ca.c) - int(cb.c)]
			"rar": x = [int(ro[String(ca.get("r", ""))]) - int(ro[String(cb.get("r", ""))]), int(ca.c) - int(cb.c)]
		for v in x: if v != 0: return v < 0
		return String(ca.n) < String(cb.n))
	page = clampi(page, 0, pages() - 1)

func pages() -> int: return maxi(1, int(ceil(ids.size() / float(PER))))
func say(t: String) -> void: msg = t; msg_t = 4.0

# the tags that turn up in this faction, for the filter to step through
func fac_tags() -> Array:
	var seen := {}
	for id in DECKS[fac] + POOLS[fac]: for t in Cl.tags(id): seen[t] = 1
	return [""] + Cl.TAGS.filter(func(t): return seen.has(t))

# ------------------------------------------------------------------ input
func _process(d: float) -> void:
	t_ms += d * 1000.0
	msg_t = maxf(0.0, msg_t - d)
	for r in reveal: r.t += d
	if not Tr.busy() and shotn == "":
		var h0 := hot_at()
		# off the edge of the grid is the next page
		if String(h0.get("act", "")) == "card" and reveal.is_empty():
			var i: int = int(h0.arg)
			if Input.is_action_just_pressed("right") and i % COLS == COLS - 1 and page < pages() - 1: turn(1, i - COLS + 1); mouse_mode = false; queue_redraw(); return
			if Input.is_action_just_pressed("left") and i % COLS == 0 and page > 0: turn(-1, i + COLS - 1); mouse_mode = false; queue_redraw(); return
		nav_tick(d)
	queue_redraw()

func turn(by: int, land: int = 0) -> void:
	var to := clampi(page + by, 0, pages() - 1)
	if to == page: return
	page = to; Sfx.play("open", -6.0)
	focus_on("card:%d" % clampi(land, 0, maxi(0, mini(PER, ids.size() - page * PER) - 1)))

func _unhandled_input(ev: InputEvent) -> void:
	if Tr.busy() or shotn != "": return
	if ev is InputEventMouseMotion:
		mouse_mode = true
		for i in hot.size(): if hot[i].r.has_point(ev.position): set_focus(i)
		return
	if ev is InputEventMouseButton and ev.pressed:
		mouse_mode = true
		match ev.button_index:
			MOUSE_BUTTON_RIGHT: cancel()
			MOUSE_BUTTON_WHEEL_DOWN: turn(1)
			MOUSE_BUTTON_WHEEL_UP: turn(-1)
			MOUSE_BUTTON_LEFT:
				for i in range(hot.size() - 1, -1, -1): if hot[i].r.has_point(ev.position): set_focus(i); activate(hot[i]); return
		return
	if ev.is_action_pressed("pg_next"): turn(1); return
	if ev.is_action_pressed("pg_prev"): turn(-1); return
	if not (ev is InputEventKey or ev is InputEventJoypadButton) or not ev.is_pressed() or ev.is_echo(): return
	if ev.is_action_pressed("roll") or (ev is InputEventKey and ev.keycode == KEY_ESCAPE): cancel(); return
	if ev.is_action_pressed("interact") or (ev is InputEventKey and ev.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		mouse_mode = false
		if not hot_at().is_empty(): activate(hot_at())
		return
	if not reveal.is_empty(): return
	mouse_mode = false
	if ev.is_action_pressed("slot_next"): set_fac(FACS[posmod(FACS.find(fac) + 1, FACS.size())])
	elif ev.is_action_pressed("slot_prev"): set_fac(FACS[posmod(FACS.find(fac) - 1, FACS.size())])
	elif ev.is_action_pressed("block"): f_show = (f_show + 1) % 4; page = 0; refresh()
	elif ev.is_action_pressed("attack"): clear_f()

func clear_f() -> void:
	f_show = 0; f_cost = 0; f_type = 0; f_rar = 0; f_tag = ""; page = 0; refresh()

func set_fac(f: String) -> void:
	fac = f; page = 0
	if not f_tag in fac_tags(): f_tag = ""
	refresh(); focus_on("card:0"); Sfx.play("move", -10.0)

func cancel() -> void:
	if not reveal.is_empty(): close_reveal(); return
	leave()

func leave() -> void:
	G.save()
	Tr.scene("res://cards.tscn" if G.card_duel.has("opp") else "res://world.tscn")

func activate(h: Dictionary) -> void:
	var a: String = h.act
	match a:
		"fac": set_fac(String(h.arg))
		"f":
			match String(h.arg):
				"show": f_show = (f_show + 1) % (SHOWS.size() if not Cl.sub("new").is_empty() else 4)
				"cost": f_cost = (f_cost + 1) % COSTS.size()
				"type": f_type = (f_type + 1) % TYPES.size()
				"rar": f_rar = (f_rar + 1) % RARS.size()
				"sort": f_sort = (f_sort + 1) % SORTS.size()
				"tag":
					var tg := fac_tags()
					f_tag = String(tg[posmod(tg.find(f_tag) + 1, tg.size())])
				"clear": clear_f()
			page = 0; refresh(); Sfx.play("move", -12.0)
		"page": turn(int(h.arg))
		"card":
			var id: String = String(ids[page * PER + int(h.arg)])
			if not C[id].has("r"): say("Starter cards fill whatever your own cards don't."); return
			var was: bool = Cl.in_deck(fac, id) and not Cl.is_auto(fac)
			say(Cl.toggle(fac, id))
			Sfx.play("cancel" if not Cl.has(id) else ("dig" if not was else "swish"), -10.0)
			if String(SHOWS[f_show][0]) == "deck": refresh()
		"build":
			var k: String = String(h.arg)
			if k == "auto":
				Cl.sub("decks").erase(fac); say("Auto: fifteen of your cards, dealt fresh each game.")
			else:
				var b: Array = Cl.build(fac, k)
				Cl.set_deck(fac, b)
				say({"best": "The strongest fifteen, with room left for cheap ones.", "curve": "A bit of everything, spread evenly over the costs.", "fast": "Rush, fliers and damage. Win early.", "wall": "Guards, shields and healing. Win late.",
					"tribe": "Built round your %s." % TRIBE_N.get(String(Cl.top_tribe(fac)[0]), "strongest cards")}[k])
			Sfx.play("plant", -8.0); refresh()
		"pack": open_pack(String(h.arg))
		"close": close_reveal()
		"more": open_pack(reveal_n)
		"back": leave()
		"road": G.save(); G.card_duel = {}; Tr.scene("res://cardroad.tscn")

func open_pack(f: String) -> void:
	var got: Array = Cl.pack_open(f, rng)
	if got.is_empty(): say("There's nothing left to find in that one."); return
	reveal_n = f
	reveal = got.map(func(id): return {"id": id, "t": -0.35 * got.find(id) - 0.3})
	Sfx.play("open"); G.save(); focus_on("more:<null>" if Cl.packs(f) > 0 else "close:<null>")

func close_reveal() -> void:
	fac = String(C[reveal[0].id].f); reveal = []
	refresh(); focus_on("card:0")

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if Art.txt_on: Art.txt.clear()
	hot.clear()
	_backdrop(fac, 0.24)
	_txt("Card book", Vector2(24, 4), 260, 42, BRASS, true)
	var tot: String = "%d of %d cards" % [Cl.owned_n(), Cl.total_n()]
	_txt(tot, Vector2(214, 18), 160, 18, MUTED)
	for i in FACS.size():
		var f: String = FACS[i]
		var r := Rect2(384 + i * 111, 10, 106, 40)
		Art.button(self, r, false)
		if f == fac: draw_rect(r.grow(-4), Color(FAC_COL[f], 0.28)); draw_rect(r, FAC_COL[f], false, 3.0)
		_fit(FAC_N[f], r.position + Vector2(4, 5), 98, 19, FAC_COL[f])
		_hot(r, "fac", f)
	if not G.card_duel.has("opp"): _btn(Rect2(948, 8, 184, 44), "road", null, "Play: %s" % ("your road" if not Cl.run().is_empty() else "champions"), true, not Cl.run().is_empty(), 18)
	_btn(Rect2(1142, 8, 118, 44), "back", null, "Done")
	# the filters: each one steps on when you press it
	var chips: Array = [["show", SHOWS[f_show][1], f_show != 0], ["cost", COSTS[f_cost][1], f_cost != 0], ["type", TYPES[f_type][1], f_type != 0], ["rar", RARS[f_rar][1], f_rar != 0], ["tag", "Any ability" if f_tag == "" else Cl.TAG_N[f_tag], f_tag != ""], ["sort", SORTS[f_sort][1], false]]
	for i in chips.size():
		var r2 := Rect2(GX + i * 141, 62, 136, 38)
		Art.button(self, r2, chips[i][2])
		_fit(String(chips[i][1]), r2.position + Vector2(5, 5), 126, 17, DARK if chips[i][2] else INK)
		_hot(r2, "f", chips[i][0])
	# where you are, and how to move
	var line: String = "%d %s  ·  page %d of %d" % [ids.size(), "card" if ids.size() == 1 else "cards", page + 1, pages()]
	_txt(line, Vector2(GX + 2, 112), 330, 18, INK)
	if msg_t > 0.0: _txt(msg, Vector2(GX + 230, 112), 610, 18, Color(BRASS, minf(1.0, msg_t)), false, HORIZONTAL_ALIGNMENT_RIGHT)
	elif Inp.pad_last: _txt("%s %s faction    %s %s page    %s show    %s clear" % [Inp.glyph("slot_prev"), Inp.glyph("slot_next"), Inp.pname("row_prev"), Inp.pname("row_next"), Inp.glyph("block"), Inp.glyph("attack")], Vector2(GX + 230, 114), 610, 16, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in mini(PER, ids.size() - page * PER): _draw_cell(i)
	if ids.is_empty(): _txt("Nothing matches. %s" % ("You've found every one of these." if String(SHOWS[f_show][0]) == "miss" and f_tag == "" and f_type == 0 and f_cost == 0 and f_rar == 0 else "Clear a filter or two."), Vector2(GX, 320), 846, 20, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	if ids.is_empty() and filtered(): _btn(Rect2(GX + 343, 360, 160, 42), "f", "clear", "Clear filters")
	# pages, and packs waiting
	var py := 596.0
	if page > 0: _btn(Rect2(GX, py, 130, 40), "page", -1, "Previous", true, false, 18)
	if page < pages() - 1: _btn(Rect2(GX + 712, py, 134, 40), "page", 1, "Next page", true, false, 18)
	var x: float = GX + 146
	for pf in FACS + ["tide"]:
		if Cl.packs(pf) > 0 and x < GX + 600:
			_btn(Rect2(x, py, 180, 40), "pack", pf, "Open %s%s" % [Cl.pack_name(pf), "" if Cl.packs(pf) == 1 else " (%d)" % Cl.packs(pf)], true, true, 18); x += 188
	_draw_builds()
	_draw_side()
	if not reveal.is_empty(): hot.clear(); _draw_reveal()
	sync_focus()
	_draw_focus()
	var h := hot_at()
	if String(h.get("act", "")) == "card": last_card = String(ids[page * PER + int(h.arg)]); (func(): Cl.sub("new").erase(last_card)).call()

func _draw_cell(i: int) -> void:
	var id: String = String(ids[page * PER + i])
	var r := Rect2(GX + (i % COLS) * (CW + 8.0), GY + (i / COLS) * (CH + 14.0), CW, CH)
	var sp: bool = C[id].has("r")
	var have: bool = not sp or Cl.has(id)
	var inn: bool = sp and Cl.in_deck(fac, id)
	_draw_card(id, r, have, false, false, not have)
	if inn:
		draw_rect(r.grow(2), BRASS, false, 3.0)
		var t := Rect2(r.end.x - 66, r.position.y + 36, 60, 20)
		draw_rect(t, BRASS); _txt("In deck", t.position, 60, 15, DARK, false, HORIZONTAL_ALIGNMENT_CENTER)
	elif not have:
		var t2 := Rect2(r.position.x + CW * 0.5 - 34, r.position.y + 82, 68, 20)
		draw_rect(t2, Color(PANEL, 0.85)); _txt("Missing", t2.position, 68, 15, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	elif G.s.get("cg", {}).get("new", {}).has(id):
		var t3 := Rect2(r.end.x - 42, r.position.y + 36, 38, 20)
		draw_rect(t3, HEAL); _txt("New", t3.position, 38, 15, DARK, false, HORIZONTAL_ALIGNMENT_CENTER)
	_hot(r, "card", i)

func _draw_builds() -> void:
	_txt("Quick deck", Vector2(GX, 652), 110, 18, MUTED)
	var tt: Array = Cl.top_tribe(fac)
	var auto: bool = Cl.is_auto(fac)
	var row: Array = [["auto", "Auto"]] + Cl.BUILDS
	for i in row.size():
		var k: String = row[i][0]
		var r := Rect2(GX + 108 + i * 124, 646, 118, 42)
		var on: bool = Cl.owned(fac).size() > 0 and (k != "tribe" or int(tt[1]) >= 3)
		_btn(r, "build", k, TRIBE_N[tt[0]] if k == "tribe" and int(tt[1]) >= 3 else String(row[i][1]), on, k == "auto" and auto, 18)

func _draw_side() -> void:
	Art.panel(self, SIDE, 0.88, false)
	var x := SIDE.position.x + 16
	var w := SIDE.size.x - 32
	var h := {}
	for q in hot: if hkey(q) == fkey: h = q
	var id: String = last_card
	if String(h.get("act", "")) == "card" and page * PER + int(h.arg) < ids.size(): id = String(ids[page * PER + int(h.arg)])
	if id == "" or String(C[id].f) != fac: id = String(ids[page * PER]) if not ids.is_empty() else ""
	if id != "":
		var have: bool = not C[id].has("r") or Cl.has(id)
		var y := _card_words(id, Vector2(x, SIDE.position.y + 10), w, null, SIDE.position.y + 250)
		# what it's good for, and what else in the deck wants it
		var tg: Array = Cl.tags(id).filter(func(t): return not t in C[id].get("kw", []) and t != String(C[id].get("tribe", "")))
		if not tg.is_empty() and y < SIDE.position.y + 236: _fit("Good for: " + ", ".join(tg.map(func(t): return String(Cl.TAG_N[t]).to_lower())), Vector2(x, y), w, 15, MUTED, HORIZONTAL_ALIGNMENT_LEFT); y += 22
		var by: float = maxf(y + 4, SIDE.position.y + 262)
		if have:
			_txt("Strength", Vector2(x, by), 90, 16, MUTED)
			for i in 10: draw_rect(Rect2(x + 78 + i * 15, by + 5, 11, 12), BRASS if i < Cl.rating(id) else Color(BRASS, 0.18))
			if C[id].has("r"): _txt("%s to %s" % [Inp.glyph("interact") if Inp.pad_last else "Click", "take it out" if Cl.in_deck(fac, id) else "put it in"], Vector2(x + 236, by), w - 236, 16, BRASS, false, HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			_txt("Where to find it", Vector2(x, by), w, 18, BRASS)
			var hy := by + 24
			for l in Cl.hint(id): hy = _wrap(l, Vector2(x, hy), w, 16, INK if l == Cl.hint(id)[0] else MUTED, 2) + 2
	# the deck
	var dy := SIDE.position.y + 372
	draw_line(Vector2(x, dy - 8), Vector2(x + w, dy - 8), Color(INK, 0.16), 1.0)
	var rd: Dictionary = Cl.readout(fac)
	var auto: bool = Cl.is_auto(fac)
	_txt("%s deck" % FAC_N[fac], Vector2(x, dy), 220, 26, FAC_COL[fac], true)
	_txt(("Auto, %d of yours" if auto else "%d of 15 yours") % int(rd.n), Vector2(x + 150, dy + 7), w - 150, 17, INK, false, HORIZONTAL_ALIGNMENT_RIGHT)
	var top := 1.0
	for v in rd.curve: top = maxf(top, float(v))
	var cw: float = w / 7.0
	var base := dy + 150.0
	for i in 7:
		var bh: float = 82.0 * float(rd.curve[i]) / top
		draw_rect(Rect2(x + i * cw + 4, base - bh, cw - 8, bh), Color(FAC_COL[fac], 0.85))
		_txt("%d" % int(round(float(rd.curve[i]))), Vector2(x + i * cw, base - bh - 20), cw, 15, INK, false, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("7+" if i == 6 else str(i + 1), Vector2(x + i * cw, base + 1), cw, 15, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("%d units, %d spells, %d gear.  Average cost %.1f" % [int(round(rd.unit)), int(round(rd.spell)), int(round(rd.gear)), float(rd.avg)], Vector2(x, base + 24), w, 16, INK)
	var tk: Array = rd.tags.keys().filter(func(t): return float(rd.tags[t]) >= 1.5)
	tk.sort_custom(func(a, b): return float(rd.tags[a]) > float(rd.tags[b]) if float(rd.tags[a]) != float(rd.tags[b]) else String(a) < String(b))
	_wrap(",  ".join(tk.slice(0, 6).map(func(t): return "%s %d" % [Cl.TAG_N[t], int(round(float(rd.tags[t])))])), Vector2(x, base + 48), w, 15, MUTED, 2)
	_wrap(Cl.advice(fac), Vector2(x, base + 88), w, 16, BRASS, 2)

func _draw_reveal() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.06, 0.06, 0.94))
	_txt(Cl.pack_name(reveal_n), Vector2(0, 40), 1280, 48, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER)
	var n := reveal.size()
	for i in n:
		var e: Dictionary = reveal[i]
		var r := Rect2(640.0 - (n * 250.0 + (n - 1) * 30.0) * 0.5 + i * 280.0, 126, 250, 387)
		var k: float = clampf(e.t / 0.32, 0.0, 1.0)
		if k <= 0.0 or k < 0.5:
			# face down, turning
			var sq: float = 1.0 - k * 2.0
			var br := Rect2(r.get_center().x - r.size.x * 0.5 * sq, r.position.y, r.size.x * sq, r.size.y)
			draw_texture_rect(soft("cards/back.png"), br, false)
		else:
			if not e.has("snd"): e["snd"] = 1; Sfx.play("levelup" if String(C[e.id].r) != "rare" else "coin", -6.0)
			var g: float = 0.5 + 0.5 * sin(t_ms / 260.0 + i)
			_glow(r.grow(62), Color(RAR_COL[String(C[e.id].r)], 0.35 + 0.35 * g))
			_draw_card(e.id, r, true)
			_txt("%s %s" % [Cl.RAR_N[String(C[e.id].r)], FAC_N[String(C[e.id].f)]], Vector2(r.position.x, 530), 250, 20, RAR_COL[String(C[e.id].r)], false, HORIZONTAL_ALIGNMENT_CENTER)
	var more: int = Cl.packs(reveal_n)
	if more > 0: _btn(Rect2(420, 590, 210, 52), "close", null, "To the card book", true, false); _btn(Rect2(650, 590, 210, 52), "more", null, "Open another (%d)" % more, true, true)
	else: _btn(Rect2(530, 590, 220, 52), "close", null, "To the card book", true, true)

# ------------------------------------------------------------------ screenshots
func _shot() -> void:
	Inp.rb = -1; Inp.pad_last = true; mouse_mode = false
	G.s["cg"] = {}
	for f in FACS: for i in POOLS[f].size(): if i % 3 != 1: Cl.give(POOLS[f][i])
	G.s.cg["new"] = {}
	fac = "ember"
	Cl.set_deck("ember", Cl.build("ember", "best"))
	refresh()
	focus_on("card:3")
	match shotn:
		"miss": f_show = 2; refresh(); focus_on("card:1")
		"leg": f_rar = 3; refresh(); focus_on("card:1")
		"burrow": fac = "burrow"; f_tag = "kin"; refresh(); focus_on("card:4")
		"pack":
			Cl.pack_add("grove", 2); open_pack("grove")
			for r in reveal: r.t = 1.0
		"packs": Cl.pack_add("grove", 2); Cl.pack_add("tide"); page = 1; refresh(); focus_on("card:7")
	_shot_save("shot_cards_%s" % shotn)
