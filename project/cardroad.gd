extends "res://card_ui.gd"
# Two ways to play Summonforge on your own, opened from the card book: the eight Champions, and The Long Road (a small deck,
# twelve stops, wounds that carry over). The games themselves are played in cards.gd; the rules of the road are in cardlib.gd.
#   LB / RB  the other tab      A  choose      Y  your deck (on the road)      B  back
const COLX := 102.0
const MAPX := 84.0
const MAPY := 172.0
const ROWY := 112.0
const RAIL := Color("4a6664")
const FACE := {"spiderq": 0.62, "xx_flamelotus": 0.12, "dawn_champion": 0.0, "dawn_fox": 0.1, "dragon": 0.02, "lich": 0.1, "my_blade": 0.12, "bs_harvest": 0.1}     # where to look in a tall picture

var tab := "champ"
var f := "ember"
var rank := 1
var deck_on := false
var give_up := false
var msg := ""
var msg_t := 0.0
var shotn := ""

func _ready() -> void:
	_load_data()
	rng.randomize()
	f = String(Cl.cg().get("f", "ember"))
	if not f in FACS: f = "ember"
	rank = Cl.road_max()
	Cl.road_ready()
	for s in OS.get_cmdline_user_args(): if s.begins_with("--shot="): shotn = s.substr(7)
	if shotn != "": _shot(); return
	tab = String(G.card_duel.get("tab", "road" if not Cl.run().is_empty() else "champ"))
	var at: int = int(G.card_duel.get("at", -1))
	var back: bool = G.card_duel.has("tab")
	G.card_duel = {}
	home(at)
	if "--padplay" in OS.get_cmdline_user_args(): padplay(back)

# --padplay: sets out and walks the road with the A button alone, through three fights (dev only)
func padplay(back: bool) -> void:
	Inp.rb = -1; mouse_mode = false
	await get_tree().create_timer(0.8).timeout
	if not back: G.s["cg"] = {"quick": true}; set_tab("road")
	for i in 60:
		if (Cl.run().is_empty() and int(Cl.road_rec().runs) > 0) or int(Cl.run().get("wins", 0)) >= 3: print("PAD road over: ", Cl.road_rec(), " wins ", Cl.run().get("wins", 0), " deck ", Cl.run().get("deck", []).size()); get_tree().quit(); return
		await get_tree().create_timer(0.35).timeout
		print("PAD road: ", Cl.run().get("st", "front"), " on ", fkey)
		await pad(JOY_BUTTON_A)
		if Tr.busy(): return

func home(at: int = -1) -> void:
	if tab == "champ": focus_on("champ:%d" % (at if at >= 0 else mini(7, Cl.champ_n()))); return
	var r := Cl.run()
	if r.is_empty(): focus_on("new:<null>"); return
	match String(r.st):
		"map": var o := Cl.road_open(); focus_on("go:%d" % (int(r.lane) if int(r.lane) in o else int(o[0])) if not o.is_empty() else "back:<null>")
		"fight": focus_on("fight:<null>")
		"card": focus_on("card:0")
		"relic": focus_on("relic:0")
		"camp": focus_on("camp:0")
		"event": focus_on("event:0")
		"pick": focus_on("work:0")

func say(t: String) -> void: msg = t; msg_t = 4.0

func _process(d: float) -> void:
	t_ms += d * 1000.0
	msg_t = maxf(0.0, msg_t - d)
	if not Tr.busy() and shotn == "": nav_tick(d)
	queue_redraw()

func _unhandled_input(ev: InputEvent) -> void:
	if Tr.busy() or shotn != "": return
	if ev is InputEventMouseMotion:
		mouse_mode = true
		for i in hot.size(): if hot[i].r.has_point(ev.position): set_focus(i)
		return
	if ev is InputEventMouseButton and ev.pressed:
		mouse_mode = true
		if ev.button_index == MOUSE_BUTTON_RIGHT: cancel()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			for i in range(hot.size() - 1, -1, -1): if hot[i].r.has_point(ev.position): set_focus(i); activate(hot[i]); return
		return
	if not (ev is InputEventKey or ev is InputEventJoypadButton) or not ev.is_pressed() or ev.is_echo(): return
	mouse_mode = false
	if ev.is_action_pressed("roll") or (ev is InputEventKey and ev.keycode == KEY_ESCAPE): cancel()
	elif ev.is_action_pressed("interact") or (ev is InputEventKey and ev.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		if not hot_at().is_empty(): activate(hot_at())
	elif ev.is_action_pressed("slot_next") or ev.is_action_pressed("slot_prev"): set_tab("road" if tab == "champ" else "champ")
	elif ev.is_action_pressed("block") and tab == "road" and not Cl.run().is_empty() and String(Cl.run().st) != "pick": deck_on = not deck_on; home()

func set_tab(t: String) -> void: tab = t; deck_on = false; give_up = false; Sfx.play("move", -10.0); home()

func cancel() -> void:
	if give_up: give_up = false; home(); return
	if deck_on: deck_on = false; home(); return
	leave()

func leave() -> void:
	G.save(); G.card_duel = {}
	Tr.scene("res://cardbook.tscn")

func to_table(d: Dictionary) -> void:
	Cl.cg()["f"] = f
	G.card_duel = d; G.save()
	Tr.scene("res://cards.tscn")

func activate(h: Dictionary) -> void:
	var a: String = h.act
	match a:
		"tab": set_tab(String(h.arg))
		"back": cancel()
		"champ", "heroic":
			var i: int = int(h.arg)
			if i > Cl.champ_n(): say("Beat %s first." % Cl.M.bosses[Cl.champ_n()].n); Sfx.play("cancel", -10.0); return
			to_table({"champ": i, "hard": a == "heroic"})
		"fac": f = String(h.arg); Sfx.play("move", -12.0)
		"rank": rank = int(h.arg); Sfx.play("move", -12.0)
		"new":
			var pw: String = String(Cl.cg().get("pw", {}).get(f, ""))
			if not Cl.POW.has(pw): pw = String(Cl.POW.keys().filter(func(k): return String(Cl.POW[k].f) == f)[0])
			Cl.road_new(f, pw, mini(rank, Cl.road_max()), rng); step("levelup")
		"go":
			Cl.road_go(int(h.arg), rng)
			if String(Cl.run().st) == "fight": to_table({"road": 1})
			else: step("step")
		"fight": to_table({"road": 1})
		"card": Cl.road_take(int(h.arg), rng); step("dig" if int(h.arg) >= 0 else "cancel")
		"relic": Cl.road_relic(String(Cl.run().roff[int(h.arg)])); Cl.road_step(rng); step("coin")
		"camp": Cl.road_camp(int(h.arg), rng); step("heal")
		"event": Cl.road_event(int(h.arg), rng); step("accept")
		"work": Cl.road_work(int(h.arg), rng); step("hoe")
		"deck": deck_on = not deck_on; home()
		"quit": give_up = true; focus_on("stay:<null>")
		"stay": give_up = false; home()
		"over": give_up = false; Cl.road_quit(); step("cancel")

func step(s: String) -> void:
	Sfx.play(s, -8.0); G.save(); home()
	var r := Cl.run()
	if r.has("got"): say("%s joins your deck." % C[r.got].n)

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if Art.txt_on: Art.txt.clear()
	hot.clear()
	draw_rect(Rect2(0, 0, 1280, 720), FELT)
	_cover(soft("cards/ev_road.png"), Rect2(0, 0, 1280, 720), Color(0.22, 0.24, 0.25), 0.4)
	for t in [["champ", "Champions", 24.0], ["road", "The Long Road", 214.0]]:
		var on: bool = tab == t[0]
		var r := Rect2(t[2], 10, 182 if t[0] == "champ" else 210, 44)
		Art.button(self, r, on); _fit(t[1], r.position + Vector2(6, 7), r.size.x - 12, 22, DARK if on else INK); _hot(r, "tab", t[0])
	if msg_t > 0.0: _txt(msg, Vector2(440, 20), 640, 19, Color(BRASS, minf(1.0, msg_t)))
	_btn(Rect2(1110, 10, 146, 44), "back", null, "Back" if deck_on or give_up else "Card book")
	if tab == "champ": _draw_champs()
	elif Cl.run().is_empty(): _draw_new()
	else: _draw_road()
	sync_focus(); _draw_focus()

func _draw_champs() -> void:
	var n: int = Cl.champ_n()
	for i in 8:
		var b: Dictionary = Cl.M.bosses[i]
		var r := Rect2(24 + (i % 4) * 310, 70 + (i / 4) * 322, 302, 312)
		var lock: bool = i > n
		var here: bool = fkey == "champ:%d" % i or fkey == "heroic:%d" % i
		Art.panel(self, r, 0.92, here)
		var pic := Rect2(r.position + Vector2(8, 8), Vector2(286, 142))
		if C.has(b.id) and not lock: _picture(b.id, pic, Color.WHITE, FACE[b.id])
		else: _cover(soft("cards/%s.png" % b.id), pic, Color(0.2, 0.22, 0.24) if lock else Color.WHITE, FACE[b.id])
		draw_rect(pic, FAC_COL[b.f] if not lock else LINE, false, 2.0)
		if i < n: draw_rect(Rect2(pic.position + Vector2(208, 8), Vector2(70, 24)), HEAL); _txt("Beaten", pic.position + Vector2(208, 9), 70, 17, DARK, false, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(String(b.n), r.position + Vector2(14, 152), 276, 25, INK if not lock else MUTED, true)
		_txt("%s, %d life" % [FAC_N[b.f], Cl.champ_life(i, false)], r.position + Vector2(14, 184), 276, 16, FAC_COL[b.f] if not lock else MUTED)
		_icon(b.boon, Rect2(r.position + Vector2(13, 210), Vector2(26, 26)), Color.WHITE if not lock else Color(0.4, 0.4, 0.4))
		_wrap(_boon_text(b.boon, false), r.position + Vector2(46, 206), 246, 16, BRASS if not lock else MUTED, 2)
		var y: float = r.end.y - 52
		if n >= 8: _btn(Rect2(r.position.x + 12, y, 134, 42), "champ", i, "Fight again", true, false, 18); _btn(Rect2(r.position.x + 154, y, 136, 42), "heroic", i, "Heroic won" if Cl.heroic(i) else "Heroic", true, not Cl.heroic(i), 18)
		else: _btn(Rect2(r.position.x + 12, y, 278, 42), "champ", i, "Locked" if lock else ("Fight" if i == n else "Fight again"), not lock, i == n, 19)

func _draw_new() -> void:
	var r := Rect2(24, 70, 1232, 634)
	Art.panel(self, r, 0.86, false)
	_cover(soft("cards/ev_road.png"), Rect2(40, 86, 500, 602), Color.WHITE, 0.5); draw_rect(Rect2(40, 86, 500, 602), LINE, false, 2.0)
	_txt("Twelve stops, one life", Vector2(570, 88), 660, 40, BRASS, true)
	var y := _wrap("Start with a small deck and pick up cards and relics as you go. Your wounds carry over from fight to fight, and two champions stand in the way. Any card can turn up, whether you own it or not.", Vector2(570, 144), 660, 19, INK, 4) + 14
	_txt("Your deck", Vector2(570, y), 200, 18, MUTED)
	for i in FACS.size():
		var q := Rect2(570 + i * 133, y + 26, 126, 46)
		Art.button(self, q, f == FACS[i]); _fit(FAC_N[FACS[i]], q.position + Vector2(5, 9), 116, 20, DARK if f == FACS[i] else FAC_COL[FACS[i]]); _hot(q, "fac", FACS[i])
	y += 90
	var pw: String = String(Cl.cg().get("pw", {}).get(f, ""))
	if not Cl.POW.has(pw): pw = String(Cl.POW.keys().filter(func(k): return String(Cl.POW[k].f) == f)[0])
	y = _wrap("Hero power: %s. %s" % [Cl.POW[pw].n, Cl.POW[pw].x], Vector2(570, y), 660, 17, FAC_COL[f], 2) + 16
	var mx: int = Cl.road_max()
	if mx > 1:
		_txt("Rank", Vector2(570, y), 200, 18, MUTED)
		for i in mx:
			var q2 := Rect2(640 + i * 62, y - 8, 54, 42)
			Art.button(self, q2, rank == i + 1); _fit(str(i + 1), q2.position + Vector2(5, 8), 44, 20, DARK if rank == i + 1 else INK); _hot(q2, "rank", i + 1)
		y = _wrap("Each rank gives every rival 2 more life and better cards.", Vector2(570, y + 44), 660, 16, MUTED, 1) + 12
	_wrap("Each champion you beat on the way leaves you a pack. Walk the whole road for two tide packs.", Vector2(570, y), 660, 18, INK, 2)
	var rl: Dictionary = Cl.road_rec()
	if int(rl.runs) > 0: _txt("Your best so far: stop %d of %d%s." % [int(rl.best), int(Cl.M.road.rows), ", finished at rank %d" % int(rl.wins) if int(rl.wins) > 0 else ""], Vector2(570, 580), 660, 18, MUTED)
	_btn(Rect2(570, 618, 300, 60), "new", null, "Set out", true, true, 28)

func _draw_road() -> void:
	var r := Cl.run()
	# who you are and how you're doing
	var bar := Rect2(24, 66, 1232, 62)
	Art.panel(self, bar, 0.88, false)
	_txt("%s" % FAC_N[r.f], bar.position + Vector2(18, 4), 170, 26, FAC_COL[r.f], true)
	_txt("Rank %d  ·  stop %d of %d" % [int(r.rank), maxi(0, int(r.row) + 1), r.map.size()], bar.position + Vector2(18, 35), 190, 16, MUTED)
	_txt("%d" % int(r.life), bar.position + Vector2(210, 4), 60, 42, DANGER if int(r.life) <= 7 else INK, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_txt("of %d life" % int(r.max), bar.position + Vector2(278, 22), 90, 18, MUTED)
	for i in r.relics.size():
		var q := Rect2(bar.position + Vector2(386 + i * 42, 12), Vector2(38, 38))
		_icon(r.relics[i], q.grow(-3), Color(0.4, 0.4, 0.4) if r.relics[i] == "feather" and r.has("feather") else Color.WHITE)
		if not deck_on and not give_up: _hot(q, "look", r.relics[i])
	_btn(Rect2(bar.end.x - 168, bar.position.y + 10, 156, 42), "deck", null, "Close" if deck_on else "Deck: %d cards" % r.deck.size(), true, deck_on, 18)
	if give_up:
		var g := Rect2(390, 260, 500, 190)
		Art.panel(self, g, 0.97, true)
		_txt("Give up this road?", Vector2(390, 272), 500, 32, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER); _wrap("The deck and relics from this road are lost.", Vector2(430, 322), 420, 18, INK)
		hot.clear(); _btn(Rect2(414, 382, 220, 48), "stay", null, "Keep going", true, true); _btn(Rect2(646, 382, 220, 48), "over", null, "Give up"); return
	if deck_on: _grid(range(r.deck.size()), ""); return
	match String(r.st):
		"map": _draw_map()
		"card":
			_txt("Choose a card", Vector2(0, 140), 1280, 34, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER)
			var n: int = r.offer.size()
			for i in n:
				var q2 := Rect2(640.0 - (n * 236.0 + (n - 1) * 28.0) * 0.5 + i * 264.0, 190, 236, 365)
				if String(C[r.offer[i]].r) != "rare": _glow(q2.grow(50), Color(RAR_COL[String(C[r.offer[i]].r)], 0.45))
				_draw_card(r.offer[i], q2, true); _hot(q2, "card", i)
				_txt("%s %s" % [Cl.RAR_N[String(C[r.offer[i]].r)], String(C[r.offer[i]].t)], Vector2(q2.position.x, 566), 236, 18, RAR_COL[String(C[r.offer[i]].r)], false, HORIZONTAL_ALIGNMENT_CENTER)
			_btn(Rect2(530, 620, 220, 48), "card", -1, "Take none")
		"relic":
			_txt("Choose a relic", Vector2(0, 150), 1280, 34, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER)
			for i in r.roff.size(): _choice(Rect2(300, 210 + i * 118, 680, 104), "relic", i, String(Cl.M.boons[r.roff[i]].n), String(Cl.M.boons[r.roff[i]].r), r.roff[i])
		"camp": _scene("ev_camp", "Camp", "The fire is lit and nobody is following you, for once.", "camp", [["Rest", "Heal %d. You're on %d of %d." % [int(Cl.M.road.rest), int(r.life), int(r.max)], "rn_camp"], ["Train a card", "A unit gets +1/+1 for good. A spell or gear costs 1 less.", "whet"]])
		"event": var e: Dictionary = Cl.M.events[int(Cl.road_node().e)]; _scene(e.a, e.n, e.t, "event", e.o.map(func(o): return [o.n, o.d, ""]))
		"pick":
			var w: Array = {"train": ["Train a card", "A unit gets +1/+1 for good. A spell or gear costs 1 less."], "cut": ["Remove a card", "It leaves your deck for the rest of this road."], "copy": ["Copy a card", "You get a second one."]}[String(r.pick)]
			_grid(range(r.deck.size()).filter(func(i): return String(r.pick) != "train" or Cl.can_train(String(r.deck[i]))), "%s.  %s" % w)
		"fight":
			var fo: Dictionary = Cl.road_foe(rng)
			Art.panel(self, Rect2(340, 230, 600, 250), 0.92, true)
			_txt(String(fo.n), Vector2(340, 250), 600, 38, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER)
			_txt("%d life" % int(fo.life), Vector2(340, 304), 600, 20, INK, false, HORIZONTAL_ALIGNMENT_CENTER)
			_txt("This fight starts over from the beginning.", Vector2(340, 340), 600, 18, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
			_btn(Rect2(510, 400, 260, 56), "fight", null, "Fight", true, true, 26)

func _choice(q: Rect2, act: String, i: int, n: String, d: String, ic: String) -> void:
	Art.panel(self, q, 0.92, fkey == "%s:%d" % [act, i])
	var x := q.position.x + 22
	if ic != "": _icon(ic, Rect2(x, q.get_center().y - 30, 60, 60)); x += 82
	_txt(n, Vector2(x, q.position.y + 12), q.end.x - x - 16, 24, INK, true)
	_wrap(d, Vector2(x, q.position.y + 48), q.end.x - x - 18, 18, BRASS, 2)
	_hot(q, act, i)

func _scene(pic: String, n: String, t: String, act: String, opts: Array) -> void:
	var q := Rect2(60, 150, 470, 520)
	Art.panel(self, q.grow(8), 0.92, false); _cover(soft("cards/%s.png" % pic), q, Color.WHITE, 0.4)
	_txt(n, Vector2(570, 156), 660, 40, BRASS, true)
	var y := _wrap(t, Vector2(570, 214), 640, 20, INK, 5) + 24
	for i in opts.size(): _choice(Rect2(570, y + i * 122, 640, 108), act, i, opts[i][0], opts[i][1], opts[i][2])

# the deck, cheapest first, nine to a row
func _grid(ix: Array, head: String) -> void:
	var r := Cl.run()
	var o: Array = ix.duplicate()
	o.sort_custom(func(a, b): var ca: Dictionary = C[r.deck[a]]; var cb: Dictionary = C[r.deck[b]]; return int(ca.c) < int(cb.c) if int(ca.c) != int(cb.c) else (String(ca.n) < String(cb.n) if ca.n != cb.n else a < b))
	_txt(head if head != "" else "It starts again from the top when it runs out.", Vector2(30, 132), 1220, 19, BRASS if head != "" else MUTED)
	var rows: int = 2 if o.size() <= 18 else 3
	var ch: float = 262.0 if rows == 2 else 176.0
	var cw: float = minf(130.0, ch * CARD_W / CARD_H) if rows == 3 else 130.0
	if rows == 2: ch = cw * CARD_H / CARD_W
	for i in mini(o.size(), 27 if rows == 3 else 18):
		var q := Rect2(28 + (i % 9) * 137.5, 164 + (i / 9) * (ch + (24.0 if rows == 2 else 6.0)), cw, ch)
		_draw_card(String(r.deck[o[i]]), q, true); _hot(q, "work" if head != "" else "see", i if head == "" else o[i])

func _at(row: int, l: int) -> Vector2: return Vector2(MAPX + row * COLX, MAPY + l * ROWY + 40)

func _draw_map() -> void:
	var r := Cl.run()
	Art.panel(self, Rect2(24, 140, 1232, 392), 0.8, false)
	var open := Cl.road_open()
	var row: int = int(r.row)
	for i in r.map.size() - 1:
		for a in r.map[i]:
			for b in r.map[i + 1]:
				if not Cl.road_links(r.map[i], int(a.l), r.map[i + 1], int(b.l)): continue
				var walked: bool = i < row and int(r.path[i]) == int(a.l) and int(r.path[i + 1]) == int(b.l)
				var nxt: bool = (i == row and int(a.l) == int(r.lane) and int(b.l) in open)
				if walked: draw_line(_at(i, int(a.l)), _at(i + 1, int(b.l)), BRASS, 4.0)
				else: draw_dashed_line(_at(i, int(a.l)), _at(i + 1, int(b.l)), BRASS if nxt else Color(RAIL, 0.8), 3.0 if nxt else 2.0, 8.0)
	var words := ""
	for i in r.map.size():
		for n in r.map[i]:
			var l: int = int(n.l)
			var c := _at(i, l)
			var go: bool = i == row + 1 and l in open
			var here: bool = i == row and l == int(r.lane)
			var was: bool = i < row and int(r.path[i]) == l
			var boss: bool = String(n.t) == "boss"
			var lit: float = 1.0 if go or here or was or i > row else 0.35
			var rad: float = 34.0 if boss else 27.0
			if go: draw_circle(c, rad + 7.0 + 2.0 * sin(t_ms / 220.0), Color(BRASS, 0.4))
			draw_circle(c, rad + 3.0, BRASS if go or here or was else (Color("b0862f") if boss else RAIL.darkened(0.3))); draw_circle(c, rad, Color("3a2f14") if here else PANEL)
			if boss:
				var bx := Rect2(c - Vector2(24, 24), Vector2(48, 48)); _cover(soft("cards/%s.png" % Cl.M.bosses[int(n.b)].id), bx, Color(lit, lit, lit), FACE[String(Cl.M.bosses[int(n.b)].id)] * 0.8)
			else: _icon("rn_" + String(n.t), Rect2(c - Vector2(18, 18), Vector2(36, 36)), Color(lit, lit, lit))
			var nm: String = String(Cl.M.bosses[int(n.b)].n).trim_prefix("The ") if boss else String(Cl.M.road.names[n.t])
			_fit(nm, c + Vector2(-50, rad + 3), 100, 15, Color(INK if go else (BRASS if here else MUTED), lit))
			if go:
				_hot(Rect2(c - Vector2(rad + 4, rad + 4), Vector2(rad + 4, rad + 4) * 2), "go", l)
				if fkey == "go:%d" % l:
					words = {"fight": "A fight. Win and choose a card.", "elite": "A champion of another deck, with a rule of its own. Win a relic and a better card.", "camp": "Camp: heal %d, or train a card." % int(Cl.M.road.rest), "chest": "A chest: choose a relic.", "event": "Something on the road. It could go either way."}.get(String(n.t), "")
					if boss: var bo: Dictionary = Cl.M.bosses[int(n.b)]; words = "%s. %s" % [bo.n, _boon_text(bo.boon, false)]
	if fkey.begins_with("look:"): var k := fkey.substr(5); words = "%s. %s%s" % [Cl.M.boons[k].n, Cl.M.boons[k].r, " Already used." if k == "feather" and r.has("feather") else ""]
	var q := Rect2(24, 546, 1232, 78)
	Art.panel(self, q, 0.86, false)
	_wrap(words if words != "" else ("Choose your first stop." if row < 0 else "Choose your next stop."), q.position + Vector2(22, 24), 1180, 21, INK, 2)
	_btn(Rect2(24, 640, 200, 44), "quit", null, "Give up this road", true, false, 18)
	if Inp.pad_last: _txt("%s your deck      %s %s champions" % [Inp.glyph("block"), Inp.glyph("slot_prev"), Inp.glyph("slot_next")], Vector2(700, 650), 556, 17, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)

# ------------------------------------------------------------------ screenshots
func _shot() -> void:
	Inp.rb = -1; Inp.pad_last = true; mouse_mode = false
	G.s["cg"] = {"camp": 3}
	rng.seed = 5; tab = "champ" if shotn.begins_with("champ") else "road"
	if shotn == "champall": G.s.cg.camp = 8; G.s.cg["hc"] = [0, 3]
	if shotn == "new": G.s.cg["rl"] = {"wins": 2, "best": 12, "runs": 4}; rank = 3
	if not shotn in ["champ", "champall", "new"]:
		Cl.road_new("gloom", "pw_siphon", 1, rng); var r := Cl.run()
		for i in 4: r.st = "map"; Cl.road_go(int(Cl.road_open()[0]), rng)
		r.relics = ["web", "feather", "leech", "gale"]; r.life = 17; r.todo = []; r.st = "map"
		match shotn:
			"card": r.todo = [["card", 2]]; Cl.road_step(rng)
			"relic": r.todo = [["relic", 3]]; Cl.road_step(rng)
			"camp": r.st = "camp"
			"event": r.map[int(r.row)] = [{"l": int(r.lane), "t": "event", "e": 3}]; r.st = "event"
			"train": r.deck[2] = Cl.plus(r.deck[2]); r.todo = [["train", 1]]; Cl.road_step(rng)
	home()
	_shot_save("shot_cards_%s" % shotn)
