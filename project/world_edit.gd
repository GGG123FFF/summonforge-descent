extends "res://world_ear.gd"
# ---------------------------------------------------------------- the farm editor (v1.8)
# Overrides world_core's ed_* functions. The palette is one list (ed_pal, ed_i) cut into tabs. Everything you do is a
# stroke: what the farm and your purse were like before it goes on ed_undo, so any stroke can be taken back until you leave.
const ED_TABS := ["Tools", "Paths and fences", "Plants", "Stone and wood", "Ornaments"]
const ED_PLANTS := ["fern", "flowers", "tuftb", "pine", "pine2", "apple", "cherry", "pear", "oak", "bush", "bush2", "planter"]
const ED_ROUGH := ["boulder", "rock2", "rockb", "rockb2", "stump", "log", "logs"]
const ED_Y := 560.0            # top of the tray
const ED_CELL := 84.0
const ED_SHOW := 9
var ed_undo: Array = []
var ed_stroke := false         # a button's still down from the stroke that's already on ed_undo
var ed_area = null             # the first corner of an area, or null
var ed_by_mouse := false        # the mouse moved last, so it leads and the view holds still
var ed_run := 0                # steps the cursor's taken without stopping, so it can speed up
var ed_msg := ""; var ed_msg_t := 0.0
var ed_keys := {}
var ed_clicked := false

func ed_tab_of(k: String) -> int:
	if k in ["move", "erase"]: return 0
	if G.LAY.has(k): return 1
	if k in ED_PLANTS or String(dinfo(k).n).to_lower().contains("tree"): return 2
	return 3 if k in ED_ROUGH else 4

func ed_open() -> void:
	if room != "" or area_of(P.pos) != "farm":
		toast("The editor only works out on the farm.", 2.0); return
	var all: Array = ["move", "erase"]
	for k in G.LAY: all.append(k)
	for k in G.DECOR: if G.decor_known(k): all.append(k)
	ed_pal = []
	for t in ED_TABS.size(): for k in all: if ed_tab_of(k) == t: ed_pal.append(k)
	ed_i = 0; ed_hold = {}; bmove = {}; ed_dirty = false; ed_undo = []; ed_area = null; ed_stroke = false; ed_msg_t = 0.0; ed_clicked = true
	var cc := cell_of(P.pos + P.face.normalized() * 40.0)
	ed_c = Vector2(float(cc.x) * 32.0 + 16.0, float(cc.y) * 32.0 + 16.0)
	ed_mouse = get_viewport().get_mouse_position(); ed_by_mouse = false
	mode = "edit"; cam_over = true; cam_pos = ed_c; toast_t = 0.0

func ed_close() -> void:
	if not ed_hold.is_empty(): ed_put_back()
	bmove = {}; ed_area = null; ed_undo = []
	mode = "play"; cam_over = false
	unstick()
	if ed_dirty: G.save()

func ed_say(s: String) -> void: ed_msg = s; ed_msg_t = 2.2

# ---- strokes and undo
func ed_snap() -> Dictionary: return {"decor": G.s.decor.duplicate(true), "gold": int(G.s.gold), "stone": G.stone(), "bpos": G.s.get("bpos", {}).duplicate(true)}
func ed_begin() -> void:
	if ed_stroke: return
	ed_stroke = true; ed_undo.append(ed_snap())
	if ed_undo.size() > 40: ed_undo.pop_front()
func ed_drop_empty() -> void:      # a press that changed nothing isn't something to undo
	if not ed_undo.is_empty() and ed_hold.is_empty() and JSON.stringify(ed_undo.back()) == JSON.stringify(ed_snap()): ed_undo.pop_back()

func ed_take_back() -> void:
	if not ed_hold.is_empty() or not bmove.is_empty(): ed_cancel(); return
	if ed_undo.is_empty(): ed_say("Nothing to undo"); return
	var u: Dictionary = ed_undo.pop_back()
	G.s.decor = u.decor; G.s.gold = u.gold; last_gold = int(u.gold); G.stone_add(int(u.stone) - G.stone()); G.s["bpos"] = u.bpos
	_build_solids(); rebuild_fences(); ed_dirty = true; Sfx.play("cancel"); ed_say("Undone")

func ed_put_back() -> void:
	var u: Dictionary = ed_undo.pop_back(); G.s.decor = u.decor; ed_hold = {}; rebuild_fences()

func ed_cancel() -> bool:
	if not ed_hold.is_empty(): ed_put_back(); ed_say("Put back"); return true
	if not bmove.is_empty(): bmove = {}; ed_say("Left where it was"); return true
	if ed_area != null: ed_area = null; ed_say("Area cancelled"); return true
	return false

# ---- choosing
func ed_pick(i: int) -> void:
	if i == ed_i: return
	ed_cancel(); ed_msg_t = 0.0; ed_i = posmod(i, ed_pal.size()); Sfx.play("move", -4.0)

func ed_tab(t: int) -> void:
	t = posmod(t, ED_TABS.size())
	for i in ed_pal.size(): if ed_tab_of(ed_pal[i]) == t: ed_pick(i); return

func ed_copy() -> void:
	var bi := ed_nearest(40.0)
	if bi < 0: ed_say("Nothing here to copy"); return
	var i: int = ed_pal.find(G.s.decor[bi].k)
	if i < 0: ed_say("Machines come from the build menu"); return
	ed_pick(i); ed_say("Copied: %s" % dinfo(ed_pal[i]).n)

# ---- doing
func ed_place(k: String) -> void:
	var gi: Dictionary = dinfo(k); var lay: bool = G.LAY.has(k)
	var at := ed_c if lay else ed_c + Vector2(0, 14)
	var why: String = ed_why(at, k)
	if why == "" and lay and G.s.decor.size() - decor_count() >= 800: why = "That's all the fence and path one farm can take"
	if why == "" and not lay and decor_count() >= 80: why = "That's all 80 ornaments. Erase one first"
	if why == "" and not G.can_place(gi): why = "Not enough %s" % ("stone" if int(gi.get("stone", 0)) > 0 else "gold")
	if why != "":
		if not ed_stroke: ed_say(why); Sfx.play("cancel", -6.0)
		return
	ed_begin(); G.pay_place(gi); last_gold = int(G.s.gold)
	G.s.decor.append({"k": k, "x": at.x, "y": at.y}); rebuild_fences()
	ed_dirty = true; Sfx.play("rock" if gi.has("stone") else "plant", -6.0)

func ed_remove(i: int) -> void:
	var k0: String = G.s.decor[i].k
	G.refund_place(dinfo(k0)); last_gold = int(G.s.gold); G.s.decor.remove_at(i); ed_dirty = true

func ed_erase() -> void:
	var bi := ed_nearest(40.0)
	if bi < 0:
		if not ed_stroke: ed_say("Nothing here")
		return
	if G.MACHINES.has(G.s.decor[bi].k):
		if not ed_stroke: ed_say("Machines can be moved, not erased")
		return
	ed_begin(); ed_remove(bi); rebuild_fences(); Sfx.play("chop", -8.0)

# one tool picks up anything: the piece under the cursor, or the building behind it
func ed_move() -> void:
	if not bmove.is_empty(): ed_bmove(); return
	if not ed_hold.is_empty():
		var at := ed_c + Vector2(0, 14); var why: String = ed_why(at, String(ed_hold.k))
		if why != "": ed_say(why); Sfx.play("cancel", -6.0); return
		ed_hold.x = at.x; ed_hold.y = at.y; G.s.decor.append(ed_hold); ed_hold = {}; rebuild_fences(); ed_dirty = true; Sfx.play("plant", -4.0); return
	var bi := ed_nearest(40.0)
	if bi >= 0 and not G.LAY.has(G.s.decor[bi].k):
		ed_stroke = false; ed_begin(); ed_hold = G.s.decor[bi]; G.s.decor.remove_at(bi); rebuild_fences(); Sfx.play("accept", -4.0); return
	ed_bmove()

func ed_bmove() -> void:
	if bmove.is_empty():
		var best := {}; var bd := 120.0
		for b in BUILD:
			if not b.has("id") or not bld_up(b): continue
			var at := bat(b)
			var dd: float = minf(at.distance_to(ed_c), (at - Vector2(0, Art.piece_size(b.p).y * float(b.s) * 0.4)).distance_to(ed_c))
			if dd < bd: bd = dd; best = b
		if best.is_empty(): ed_say("Fences and paths can't be moved, only erased" if ed_nearest(40.0) >= 0 else "Nothing here to pick up"); return
		bmove = {"id": String(best.id), "b": best, "old": bat(best)}; Sfx.play("accept", -4.0)
	else:
		var at := (ed_c + Vector2(0, 16)).snapped(Vector2(16, 16)); var why: String = bld_why(bmove.b, at)
		if why != "": ed_say(why); Sfx.play("cancel", -6.0); return
		ed_stroke = false; ed_begin()
		if not G.s.has("bpos"): G.s.bpos = {}
		G.s.bpos[bmove.id] = [at.x, at.y]
		bmove = {}; _build_solids(); ed_dirty = true; Sfx.play("rock", -4.0)

# ---- an area: a path fills it, a fence goes round it, erase empties it
func ed_cells(k: String) -> Array:
	var a: Vector2i = cell_of(ed_area); var b: Vector2i = cell_of(ed_c); var out: Array = []
	var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y)); var hi := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if k == "fence" and x != lo.x and x != hi.x and y != lo.y and y != hi.y: continue
			out.append(Vector2(float(x) * 32.0 + 16.0, float(y) * 32.0 + 16.0))
	return out

func ed_fill(k: String) -> void:
	var keep: Vector2 = ed_c; var n := 0; var short := false; ed_stroke = false; ed_begin()
	if k == "erase":
		var cells := {}
		for c in ed_cells(k): cells[cell_of(c)] = true
		for i in range(G.s.decor.size() - 1, -1, -1):
			var d: Dictionary = G.s.decor[i]
			var at := Vector2(d.x, d.y) - (Vector2.ZERO if G.LAY.has(d.k) else Vector2(0, 14))
			if cells.has(cell_of(at)) and not G.MACHINES.has(d.k): ed_remove(i); n += 1
	else:
		var room_left: int = 800 - (G.s.decor.size() - decor_count())
		for c in ed_cells(k):
			if ed_why(c, k) != "": continue
			if n >= room_left or not G.pay_place(dinfo(k)): short = true; break
			G.s.decor.append({"k": k, "x": c.x, "y": c.y}); n += 1
		last_gold = int(G.s.gold)
	ed_c = keep; ed_area = null; rebuild_fences(); ed_dirty = ed_dirty or n > 0; ed_drop_empty()
	Sfx.play("rock" if n > 0 else "cancel", -4.0)
	ed_say(("Erased %d" % n if k == "erase" else "Laid %d%s" % [n, ", then ran out" if short else ""]) if n > 0 else ("Not enough stone" if short else "Nothing to do there"))

func ed_area_key() -> void:
	var k: String = ed_pal[ed_i]
	if ed_area != null: ed_area = null; return
	if k != "erase" and not G.LAY.has(k): ed_say("Areas are for paths, fences and erasing"); return
	ed_area = ed_c

# ---- input
func ed_key(k: int) -> bool:      # a key going down this frame
	var dn: bool = Input.is_physical_key_pressed(k); var was: bool = ed_keys.get(k, false); ed_keys[k] = dn; return dn and not was

func _unhandled_input(ev: InputEvent) -> void:
	if mode == "edit" and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var sl: Array = ed_slice(); ed_pick(sl[0] + posmod(ed_i - sl[0] + (1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), sl[1])); return
	super(ev)

func ed_tray_cell(j: int) -> Rect2: return Rect2(640.0 - ED_CELL * float(ED_SHOW) * 0.5 + float(j) * ED_CELL + 2.0, ED_Y + 44.0, ED_CELL - 4.0, 66.0)
func ed_tab_rect(t: int) -> Rect2: return Rect2(262.0 + float(t) * 152.0, ED_Y + 6.0, 148.0, 32.0)
# the slice of the open tab on show: [index of its first item, how many are in the tab, first one drawn]
func ed_slice() -> Array:
	var t: int = ed_tab_of(ed_pal[ed_i]); var a := -1; var n := 0
	for i in ed_pal.size(): if ed_tab_of(ed_pal[i]) == t: a = i if a < 0 else a; n += 1
	return [a, n, clampi(ed_i - a - ED_SHOW / 2, 0, maxi(0, n - ED_SHOW))]

func ed_click(p: Vector2) -> void:
	for t in ED_TABS.size(): if ed_tab_rect(t).has_point(p): ed_tab(t); return
	var sl: Array = ed_slice()
	for j in mini(ED_SHOW, sl[1]): if ed_tray_cell(j).has_point(p): ed_pick(sl[0] + sl[2] + j); return

# The mouse. Its place on the SCREEN says whether it moved: its place in the world changes whenever the camera does.
# While it leads, the view keeps still and slides only when the pointer is at the edge; the stick or keys take over again.
func ed_aim(on: Vector2, dt: float) -> void:
	if on.distance_to(ed_mouse) > 3.0: ed_mouse = on; ed_by_mouse = true
	if not ed_by_mouse or not Rect2(0, 0, 1280, 720).has_point(on): return
	var push := Vector2(float(on.x > 1256.0) - float(on.x < 24.0), float(on.y > 704.0) - float(on.y < 16.0))
	if push != Vector2.ZERO: cam_pos = cam_for(cam_pos + push * 620.0 * dt)
	if on.y < ED_Y:
		var mc := cell_of(cam_for(cam_pos) - Vector2(640, 360) + on); ed_c = Vector2(mc) * 32.0 + Vector2(16, 16)

func ed_tick(dt: float) -> void:
	ed_msg_t -= dt
	var on: Vector2 = get_viewport().get_mouse_position(); var tray: bool = on.y >= ED_Y and not Inp.pad_last
	ed_aim(on, dt)
	var v := Input.get_vector("left", "right", "up", "down")
	ed_rep -= dt
	if v.length() > 0.5: ed_by_mouse = false
	if v.length() <= 0.5: ed_run = 0; ed_rep = minf(ed_rep, 0.0)
	elif ed_rep <= 0.0:
		ed_run += 1; ed_rep = 0.20 if ed_run == 1 else (0.10 if ed_run < 7 else 0.045)      # a tap is one square; held, it gets going
		ed_c += Vector2(signf(v.x) if absf(v.x) > 0.4 else 0.0, signf(v.y) if absf(v.y) > 0.4 else 0.0) * 32.0
	ed_c = ed_c.clamp(Vector2(80, 340), Vector2(W - 60.0 if land(1) else FARM_X1 - 40.0, BAND_Y0 - 30.0))
	ed_c = Vector2(cell_of(ed_c)) * 32.0 + Vector2(16, 16)
	if not ed_by_mouse: cam_pos = cam_pos.lerp(ed_c + Vector2(0, 70), minf(1.0, dt * 8.0))
	var sl: Array = ed_slice()
	if Input.is_action_just_pressed("slot_next"): ed_pick(sl[0] + posmod(ed_i - sl[0] + 1, sl[1]))
	if Input.is_action_just_pressed("slot_prev"): ed_pick(sl[0] + posmod(ed_i - sl[0] - 1, sl[1]))
	if Input.is_action_just_pressed("row_next"): ed_tab(ed_tab_of(ed_pal[ed_i]) + 1)
	if Input.is_action_just_pressed("row_prev"): ed_tab(ed_tab_of(ed_pal[ed_i]) - 1)
	for q in ED_TABS.size(): if ed_key(KEY_1 + q): ed_tab(q)
	if ed_key(KEY_Z) or (Inp.pad_last and Input.is_action_just_pressed("inventory")): ed_take_back(); return
	if ed_key(KEY_C) or (Inp.pad_last and Input.is_action_just_pressed("block")): ed_copy(); return
	if Input.is_action_just_pressed("elem"): ed_area_key(); return
	if Input.is_action_just_pressed("ui_cancel") or (Inp.pad_last and Input.is_action_just_pressed("roll")) or Input.is_action_just_pressed("lock") or Input.is_action_just_pressed("restart"):
		if not ed_cancel(): ed_close()
		return
	var ml: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT); var mr: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if ml and tray:
		if not ed_clicked: ed_click(on)
		ed_clicked = true; return
	var go: bool = Input.is_action_pressed("interact") or ml; var rub: bool = Input.is_action_pressed("attack") and not ml or mr
	if not go and not rub:
		if ed_stroke and ed_hold.is_empty(): ed_drop_empty()
		ed_stroke = false; ed_clicked = false; return
	var fresh: bool = not ed_clicked; ed_clicked = true
	var k: String = ed_pal[ed_i]
	if rub:
		if fresh and ed_cancel_hold(): return
		if ed_area != null: if fresh: ed_fill("erase")
		elif not fresh and not ed_stroke: pass
		else: ed_erase()
	elif ed_area != null: if fresh: ed_fill(k)
	elif k == "move": if fresh: ed_move()
	elif fresh or ed_stroke:
		if k == "erase": ed_erase()
		else: ed_place(k)

func ed_cancel_hold() -> bool: return ed_cancel() if not ed_hold.is_empty() or not bmove.is_empty() else false

# ---- drawing
func draw_editor_world(_f: Font) -> void:
	var vis := Rect2(cam.position - Vector2(640, 360), Vector2(1280, 720))
	for x in range(int(vis.position.x / 32.0), int(vis.end.x / 32.0) + 1): draw_line(Vector2(x * 32, maxf(340.0, vis.position.y)), Vector2(x * 32, minf(vis.end.y, BAND_Y0 - 24.0)), Color(1, 1, 1, 0.10), 1.0)
	for y in range(maxi(11, int(vis.position.y / 32.0)), int(minf(vis.end.y, BAND_Y0 - 24.0) / 32.0) + 1): draw_line(Vector2(vis.position.x, y * 32), Vector2(minf(vis.end.x, W if land(1) else FARM_X1), y * 32), Color(1, 1, 1, 0.10), 1.0)

func ed_ghost(k: String, at: Vector2, tint: Color) -> void:
	var gi: Dictionary = dinfo(k)
	if G.LAY.has(k) and gi.has("tile"): Art.piece_tl(self, String(gi.tile), at - Vector2(16, 16), Vector2(32, 32), tint)
	elif G.LAY.has(k): Art.piece_tl(self, "fp_post", at + Vector2(-6, -34), Vector2(12, 50), tint)
	else: Art.piece(self, gi.p, at + Vector2(0, 14), float(gi.sc), tint)

func draw_editor_hud(o: Vector2, f: Font) -> void:
	var k: String = ed_pal[ed_i]; var why := ""; var good := Color(0.55, 1.0, 0.55, 0.95); var bad := Color(1.0, 0.45, 0.4, 0.95)
	# what would happen here, drawn over everything so a tree can't hide it
	if ed_area != null:
		var n := 0
		for c in ed_cells("erase" if k == "erase" else k):
			var ok2: bool = k == "erase" or ed_why(c, k) == ""
			if ok2: n += 1
			draw_rect(Rect2(c - Vector2(16, 16), Vector2(32, 32)), Color(1.0, 0.6, 0.3, 0.30) if k == "erase" else (Color(0.5, 1, 0.5, 0.28) if ok2 else Color(1, 0.4, 0.4, 0.28)))
		why = "" if k == "erase" else "%d here, %s" % [n, ("%d stone" % (n * int(dinfo(k).stone)) if dinfo(k).has("stone") else "%dg" % (n * int(dinfo(k).cost)))]
	elif not bmove.is_empty():
		var at3 := (ed_c + Vector2(0, 16)).snapped(Vector2(16, 16)); why = bld_why(bmove.b, at3)
		draw_rect(bld_rect(bmove.b, at3), Color(good if why == "" else bad, 0.28)); draw_rect(bld_rect(bmove.b, at3), good if why == "" else bad, false, 2.0)
		Art.piece(self, bmove.b.p, at3, float(bmove.b.s), Color(0.8, 1.0, 0.8, 0.8) if why == "" else Color(1.0, 0.6, 0.6, 0.7))
	elif not ed_hold.is_empty():
		why = ed_why(ed_c + Vector2(0, 14), String(ed_hold.k)); ed_ghost(String(ed_hold.k), ed_c, Color(0.8, 1.0, 0.8, 0.85) if why == "" else Color(1.0, 0.55, 0.55, 0.7))
	elif not k in ["move", "erase"]:
		why = ed_why(ed_c + (Vector2.ZERO if G.LAY.has(k) else Vector2(0, 14)), k)
		if why == "" and not G.can_place(dinfo(k)): why = "Not enough %s" % ("stone" if dinfo(k).has("stone") else "gold")
		ed_ghost(k, ed_c, Color(0.8, 1.0, 0.8, 0.85) if why == "" else Color(1.0, 0.55, 0.55, 0.7))
	else:
		var bi := ed_nearest(40.0)
		if bi >= 0: why = ""; var dd: Dictionary = G.s.decor[bi]; draw_arc(Vector2(dd.x, dd.y - (0.0 if G.LAY.has(dd.k) else 10.0)), 24.0, 0.0, TAU, 28, Color(1.0, 0.6, 0.3) if k == "erase" else good, 2.5)
	var tone: Color = Color(1.0, 0.65, 0.35) if k == "erase" else (good if why == "" or ed_area != null else bad)
	var cr := Rect2(ed_c - Vector2(16, 16), Vector2(32, 32)); draw_rect(cr.grow(1), Color(0, 0, 0, 0.6), false, 4.0); draw_rect(cr, tone, false, 2.0)
	var tip: String = ed_msg if ed_msg_t > 0.0 else why
	if tip != "" and (ed_msg_t > 0.0 or ed_area != null or tip != "Already done"):
		var tw3: float = Art.tw(f, tip, 15) + 22.0; var tp: Vector2 = Vector2(clampf(ed_c.x - tw3 * 0.5, o.x + 8.0, o.x + 1272.0 - tw3), ed_c.y + 26.0)
		draw_rect(Rect2(tp, Vector2(tw3, 26)), Color(0.04, 0.09, 0.09, 0.88)); Art.ds(self, f, tp + Vector2(0, 18), tip, HORIZONTAL_ALIGNMENT_CENTER, tw3, 15, Art.UI_INK)
	# the tray
	Art.panel(self, Rect2(o + Vector2(250, ED_Y), Vector2(780, 150)), 0.96, false)
	var tb: int = ed_tab_of(k)
	for t in ED_TABS.size():
		var r: Rect2 = ed_tab_rect(t); r.position += o; Art.button(self, r, t == tb)
		Art.ds(self, f, r.position + Vector2(4, 21), ED_TABS[t], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8.0, 15, Art.UI_BRASS_INK if t == tb else Art.UI_INK)
	var sl: Array = ed_slice()
	for j in mini(ED_SHOW, sl[1]):
		var i: int = sl[0] + sl[2] + j; var kk: String = ed_pal[i]; var c2: Rect2 = ed_tray_cell(j); c2.position += o
		draw_rect(c2, Color(0.95, 0.8, 0.35, 0.40) if i == ed_i else Color(0, 0, 0, 0.22))
		if i == ed_i: draw_rect(c2, Art.UI_BRASS, false, 2.0)
		var m: Vector2 = c2.get_center()
		if kk == "move":
			for a in 4: var dv: Vector2 = Vector2.from_angle(float(a) * PI * 0.5); draw_line(m, m + dv * 18.0, Art.UI_INK, 4.0); draw_colored_polygon(PackedVector2Array([m + dv * 27.0, m + dv * 16.0 + dv.orthogonal() * 8.0, m + dv * 16.0 - dv.orthogonal() * 8.0]), Art.UI_INK)
		elif kk == "erase": draw_line(m + Vector2(-16, -16), m + Vector2(16, 16), Color("ff9a5a"), 6.0); draw_line(m + Vector2(16, -16), m + Vector2(-16, 16), Color("ff9a5a"), 6.0)
		else:
			var gi: Dictionary = dinfo(kk); var dim: Color = Color.WHITE if G.can_place(gi) else Color(0.55, 0.5, 0.5, 0.75)
			if G.LAY.has(kk) and gi.has("tile"): Art.piece_tl(self, String(gi.tile), m - Vector2(20, 20), Vector2(40, 40), dim)
			elif G.LAY.has(kk): Art.piece_tl(self, "fp_post", m + Vector2(-6, -25), Vector2(12, 50), dim)
			else: var ps: Vector2 = Art.piece_size(String(gi.p)) * float(gi.sc); Art.piece(self, gi.p, Vector2(m.x, c2.end.y - 5.0), float(gi.sc) * minf(1.0, 54.0 / maxf(ps.x, ps.y)), dim)
	if sl[2] > 0: draw_colored_polygon(PackedVector2Array([o + Vector2(254, ED_Y + 77), o + Vector2(261, ED_Y + 69), o + Vector2(261, ED_Y + 85)]), Art.UI_BRASS)
	if sl[2] + ED_SHOW < sl[1]: draw_colored_polygon(PackedVector2Array([o + Vector2(1026, ED_Y + 77), o + Vector2(1019, ED_Y + 69), o + Vector2(1019, ED_Y + 85)]), Art.UI_BRASS)
	var nm: String = {"move": "Move: pieces, machines and buildings", "erase": "Erase: all the stone back, or half the gold"}.get(k, "")
	if nm == "": nm = "%s   %s" % [dinfo(k).n, G.place_cost_text(dinfo(k))]
	Art.ds(self, f, o + Vector2(264, ED_Y + 128), nm, HORIZONTAL_ALIGNMENT_LEFT, 470.0, 16, Art.UI_BRASS)
	Art.ds(self, f, o + Vector2(740, ED_Y + 128), "Ornaments %d of 80   Undo %d" % [decor_count(), ed_undo.size()], HORIZONTAL_ALIGNMENT_RIGHT, 276.0, 14, Art.UI_MUTED)
	Art.ds(self, f, o + Vector2(262, ED_Y + 145), ed_help(), HORIZONTAL_ALIGNMENT_CENTER, 756.0, 13, Art.UI_INK)

func ed_help() -> String:
	var k: String = ed_pal[ed_i]; var pad: bool = Inp.pad_last
	var g := func(a: String, kb: String) -> String: return Inp.glyph(a) if pad else kb
	var held: bool = not ed_hold.is_empty() or not bmove.is_empty()
	var does: String = "set down" if held else ("pick up" if k == "move" else ("erase" if k == "erase" else ("lay (hold)" if G.LAY.has(k) else "place")))
	if ed_area != null: return "%s do the area     %s erase the area     %s cancel" % [g.call("interact", "Click"), g.call("attack", "Right-click"), g.call("roll", "Esc")]
	if held: return "%s set down     %s put back" % [g.call("interact", "Click"), g.call("roll", "Esc")]
	return "%s %s    %s erase    %s copy    %s area    %s undo    %s pieces    %s tabs    %s done" % [g.call("interact", "Click"), does, g.call("attack", "Right-click"), g.call("block", "C"), g.call("elem", "Q"), (Inp.pname("inventory") if pad else "Z"), "%s %s" % [g.call("slot_prev", ""), g.call("slot_next", "")] if pad else "Wheel", "%s %s" % [g.call("row_prev", ""), g.call("row_next", "")] if pad else "1-5", g.call("roll", "Esc")]
