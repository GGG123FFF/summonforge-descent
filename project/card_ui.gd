extends Node2D
# What the card table (cards.gd) and the card book (cardbook.gd) share: colours, words, the way a card is drawn, and
# one list of things you can point at, worked by mouse, keys or pad. Card data and ownership are in cardlib.gd ("Cl").

const FACS := ["ember", "grove", "gloom", "dawn", "burrow"]
const FAC_N := {"ember": "Ember", "grove": "Grove", "gloom": "Gloom", "dawn": "Dawn", "burrow": "Burrowkin"}
const FAC_TAG := {"ember": "Hit fast. Burn the rest.", "grove": "Outgrow, then outlast.", "gloom": "Drain them dry.", "dawn": "Shield the line. Mend the wounds.", "burrow": "Stronger together."}
const FAC_COL := {"ember": Color("ec6a3f"), "grove": Color("74bb63"), "gloom": Color("ad86e4"), "dawn": Color("e4ecff"), "burrow": Color("e8b07a")}
const FAC_ICON := {"ember": "duelist", "grove": "rootwarden", "gloom": "wraith", "dawn": "dawn_paladin", "burrow": "an_fox"}
const KW_N := {"rush": "Rush", "guard": "Guard", "flying": "Flying", "reach": "Reach", "armor": "Armor", "shield": "Shield", "drain": "Drain", "renew": "Renew", "kin": "Kin", "undertow": "Shadowstep", "burn": "Burn", "poison": "Poison"}
const KW_T := {"rush": "Can attack the turn it is played.", "guard": "Steps in to block attacks into empty lanes next to it.",
	"flying": "Flies over the unit across and hits the hero, unless that unit has Flying or Reach.", "reach": "Blocks Flying attackers in its lane.",
	"armor": "Takes 1 less damage each time it is hit.", "shield": "The first damage it would take is ignored.", "drain": "Damage it deals also heals your hero.",
	"renew": "At the start of your turn, it heals 2 damage.", "kin": "When played, it gets +1/+1 for each other Burrowkin unit you have.",
	"undertow": "When it arrives, the enemy unit across from it goes back to its owner's hand.",
	"burn": "Units it damages catch fire: 2 damage at the start of their next turn.", "poison": "Units it damages are poisoned: 1 damage at the start of each of their turns."}
const FELT := Color("0c2627")
const PANEL := Color("081b1c")
const LINE := Color("26474a")
const INK := Color("f0e7d3")
const MUTED := Color("9bb2ab")
const BRASS := Color("d8b05a")
const DANGER := Color("f0625a")
const HEAL := Color("86d9a2")
const DARK := Color("1d1607")
const RAR_COL := {"rare": Color("5fb2f5"), "epic": Color("b98af2"), "legendary": Color("f2a63c")}
const TRIBE_N := {"dragon": "Dragonkin", "samurai": "Samurai", "beast": "Beast", "undead": "Undead"}
const CARD_W := 150.0
const CARD_H := 232.0

var C := {}           # card id -> data
var DECKS := {}       # faction -> starter card ids (topped up to 30)
var POOLS := {}       # faction -> rare/epic/legendary card ids
var POW := {}         # hero powers (pw_*)
var rng := RandomNumberGenerator.new()
var t_ms := 0.0
var hot: Array = []   # [{"r": Rect2, "act": String, "arg": Variant}] rebuilt by every _draw
var focus := 0        # index into hot
var fkey := ""        # what's focused, by name, so it stays put while the list around it changes
var fpos := Vector2.ZERO
var want := ""        # move the focus here as soon as it's on screen
var mouse_mode := true

func _load_data() -> void:
	C = Cl.C; DECKS = Cl.DECKS; POOLS = Cl.POOLS; POW = Cl.POW

func hkey(h: Dictionary) -> String: return "%s:%s" % [h.act, str(h.arg)]
func _hot(r: Rect2, act: String, arg = null) -> void: hot.append({"r": r, "act": act, "arg": arg})
func hot_at() -> Dictionary: return hot[focus] if focus >= 0 and focus < hot.size() else {}

# after drawing: the same thing stays focused; if it has gone, whatever is nearest to where it was
func sync_focus() -> void:
	if hot.is_empty(): return
	for w in [want, fkey]:
		if w == "": continue
		for i in hot.size():
			if hkey(hot[i]) == w:
				focus = i; fkey = w; fpos = hot[i].r.get_center()
				if w == want: want = ""
				return
	if fkey != "":
		var bd := INF
		for i in hot.size():
			var d: float = hot[i].r.get_center().distance_to(fpos)
			if d < bd: bd = d; focus = i
	focus = clampi(focus, 0, hot.size() - 1)
	fkey = hkey(hot[focus]); fpos = hot[focus].r.get_center()

func set_focus(i: int) -> void:
	if i == focus and fkey != "": return
	focus = i; fkey = hkey(hot[i]); fpos = hot[i].r.get_center(); want = ""

func focus_on(key: String) -> void: want = key

func move_focus(v: Vector2) -> void:
	if hot.is_empty(): return
	focus = clampi(focus, 0, hot.size() - 1)
	var r0: Rect2 = hot[focus].r
	var best := -1
	var bd := INF
	for i in hot.size():
		if i == focus: continue
		var r: Rect2 = hot[i].r
		var dv: Vector2 = r.get_center() - r0.get_center()
		if dv.dot(v) <= 4.0: continue
		# how far to its near edge, and how far out of line it is (nothing at all if the two overlap that way)
		var gap: float; var side: float
		if v.x != 0.0:
			gap = maxf(0.0, r.position.x - r0.end.x) if v.x > 0.0 else maxf(0.0, r0.position.x - r.end.x)
			side = maxf(0.0, maxf(r.position.y - r0.end.y, r0.position.y - r.end.y)) + absf(dv.y) * 0.15
		else:
			gap = maxf(0.0, r.position.y - r0.end.y) if v.y > 0.0 else maxf(0.0, r0.position.y - r.end.y)
			side = maxf(0.0, maxf(r.position.x - r0.end.x, r0.position.x - r.end.x)) + absf(dv.x) * 0.15
		if v.x != 0.0 and gap <= 0.0 and absf(dv.y) > absf(dv.x): continue
		if v.y != 0.0 and gap <= 0.0 and absf(dv.x) > absf(dv.y): continue
		var dist := gap + side * 2.4
		if dist < bd: bd = dist; best = i
	if best >= 0: set_focus(best); Sfx.play("move", -14.0)

# d-pad and stick, with a repeat while held. (Stick events come in floods, so they're read here and not as they arrive.)
var nav_held := ""
var nav_wait := 0.0
func nav_tick(d: float) -> void:
	for e in [["left", Vector2.LEFT], ["right", Vector2.RIGHT], ["up", Vector2.UP], ["down", Vector2.DOWN]]:
		if Input.is_action_just_pressed(e[0]):
			mouse_mode = false; nav_held = e[0]; nav_wait = 0.34; move_focus(e[1]); return
		if nav_held == e[0] and Input.is_action_pressed(e[0]):
			nav_wait -= d
			if nav_wait <= 0.0: nav_wait = 0.11; move_focus(e[1])
			return
	nav_held = ""

func _draw_focus() -> void:
	if hot.is_empty(): return
	if mouse_mode: return
	var r: Rect2 = hot[focus].r.grow(4)
	var a: float = 0.75 + 0.25 * sin(t_ms / 180.0)
	draw_rect(r.grow(2), Color(0, 0, 0, 0.55), false, 7.0)
	draw_rect(r, Color(1.0, 0.86, 0.5, a), false, 4.0)

func font_b() -> Font: return Art.f_body if Art.f_body != null else ThemeDB.fallback_font
func text_w(t: String, sz: int) -> float: return font_b().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func _txt(t: String, at: Vector2, w: float, sz: int, col: Color, title: bool = false, al: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = Art.f_title if title and Art.f_title != null else font_b()
	draw_string(f, at + Vector2(0, sz), t, al, w, sz, col)

# one line, made smaller until it fits
func _fit(t: String, at: Vector2, w: float, sz: int, col: Color, al: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var z := sz
	while z > 11 and text_w(t, z) > w: z -= 1
	draw_string(font_b(), at + Vector2(0, sz), t, al, w, z, col)

func lines_of(t: String, w: float, sz: int) -> Array:
	var f := font_b()
	var out: Array = []
	var line := ""
	for wd in t.split(" ", false):
		var tryl := (line + " " + wd).strip_edges()
		if line != "" and f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w: out.append(line); line = wd
		else: line = tryl
	if line != "": out.append(line)
	return out

func _wrap(t: String, at: Vector2, w: float, sz: int, col: Color, max_lines: int = 8) -> float:
	var y := at.y
	for l in lines_of(t, w, sz).slice(0, max_lines):
		draw_string(font_b(), Vector2(at.x, y + sz), l, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)
		y += sz + 3
	return y

func _btn(r: Rect2, act: String, arg, label: String, on: bool = true, primary: bool = false, sz: int = 19) -> void:
	Art.button(self, r, primary and on)
	_fit(label, r.position + Vector2(6, (r.size.y - sz) * 0.5 - 4.0), r.size.x - 12, sz, DARK if (primary and on) else (INK if on else Color(INK, 0.4)))
	if on: _hot(r, act, arg)

# draws a card's sprite: unit sheets animate (row 0 idle, 1 attack, 2 hit, 3 death); spells and gear are single pictures
func _draw_sprite(id: String, r: Rect2, flip: bool, phase: float, state: int, alpha: float = 1.0, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = Art.tex("cards/%s.png" % id)
	if tex == null: return
	var mc := Color(tint, alpha)
	var a: Dictionary = C[id].art
	if int(a.get("sheet", 0)) != 1:
		var ts := tex.get_size()
		var s: float = minf(r.size.x / ts.x, r.size.y / ts.y)
		var sz := ts * s
		draw_texture_rect(tex, Rect2(r.get_center() - sz * 0.5, sz), false, mc)
		return
	var fw: float = tex.get_width() / 5.0
	var fh: float = tex.get_height() / 4.0
	var ar: float = float(a.ar)
	var bh: float = r.size.y
	var bw: float = bh * ar
	if bw > r.size.x * 1.15: bw = r.size.x * 1.15; bh = bw / ar
	var box := Rect2(r.get_center().x - bw * 0.5, r.end.y - bh, bw, bh)
	var dw: float = bw * float(a.iw) / 100.0
	var dh: float = bh * float(a.ih) / 100.0
	var dx: float = box.position.x + bw * float(a.il) / 100.0
	var dst := Rect2(dx, box.end.y - dh, dw, dh)
	var row := 0
	var col := int(fmod(t_ms / 350.0 + phase * 3.0, 3.0))
	var fxf: int = int(a.get("fx", 0))
	var rot := 0.0
	if state == 1:
		if fxf & 1: rot = -0.15
		else: row = 1; col = 2
	elif state == 2: row = 2; col = 0
	elif state == 3:
		if fxf & 2: rot = -1.3 * (1.0 - alpha)
		else: row = 3; col = int(clampf((1.0 - alpha) * float(a.get("dead", 1)), 0.0, float(a.get("dead", 1)) - 1.0))
	var src := Rect2(col * fw, row * fh, fw, fh)
	# drop shadow
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(box.get_center().x - bw * 0.3, box.end.y - 5, bw * 0.6, 8), Color(0, 0, 0, 0.28 * alpha))
	if flip or rot != 0.0:
		var pivot := Vector2(box.get_center().x if flip else dst.get_center().x, dst.end.y)      # mirrored about where it stands, so a long spear stays on the card
		draw_set_transform(pivot, rot, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(dst.position - pivot, dst.size), src, mc)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(tex, dst, src, mc)

# a whole card. `bright` = you can play it / you own it; `text` false leaves room for a bigger picture
func _draw_card(id: String, r: Rect2, bright: bool, selected: bool = false, text: bool = true, veil: bool = false) -> void:
	var c: Dictionary = C[id]
	var col: Color = FAC_COL[c.f]
	var k: float = r.size.x / CARD_W
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, col.darkened(0.74))
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.55)), Color(col, 0.14))
	var edge: Color = RAR_COL[String(c.r)] if c.has("r") else col
	var nz: int = maxi(13, int(16 * k))
	var top: float = 38.0 * k if text else 36.0 * k
	var art_h: float = r.size.y * (0.38 if text else 0.52)
	var art_r := Rect2(r.position + Vector2(5, top), Vector2(r.size.x - 10, art_h))
	draw_rect(art_r, Color(0, 0, 0, 0.32))
	_draw_sprite(id, art_r.grow(-2), false, 0.0, 0, 0.5 if veil else (1.0 if bright else 0.6), Color(0.12, 0.16, 0.18) if veil else Color.WHITE)
	draw_rect(r, (BRASS if selected else (edge if bright else edge.darkened(0.45))), false, 4.0 if selected else (3.0 if c.has("r") else 2.0))
	var cc := r.position + Vector2(17, 18) * k
	draw_circle(cc, 14.0 * k, PANEL)
	draw_arc(cc, 14.0 * k, 0, TAU, 22, BRASS if bright else Color(BRASS, 0.5), 2.0)
	_txt("%d" % int(c.c), cc + Vector2(-14 * k, -13.0 * k), 28 * k, int(19 * k), BRASS, false, HORIZONTAL_ALIGNMENT_CENTER)
	var nw: float = r.size.x - 40 * k
	var nl: Array = lines_of(String(c.n), nw, nz)
	while nl.size() > 2 and nz > 11: nz -= 1; nl = lines_of(String(c.n), nw, nz)
	var ny: float = r.position.y + (3.0 if nl.size() > 1 else 9.0) * k
	for l in nl.slice(0, 2): draw_string(font_b(), Vector2(r.position.x + 35 * k, ny + nz), l, HORIZONTAL_ALIGNMENT_LEFT, nw, nz, INK if bright else Color(INK, 0.65)); ny += nz + 0.0
	var kws: Array = c.get("kw", []).map(func(kk): return KW_N.get(kk, kk))
	var ty: float = art_r.end.y + 4
	var foot: float = r.end.y - 27 * k
	if text:
		var txt: String = String(c.x)
		if not kws.is_empty(): txt = ", ".join(kws) + (". " + txt if txt != "" else "")
		var tz: int = maxi(12, int(14 * k))
		while tz > 11 and lines_of(txt, r.size.x - 14, tz).size() * (tz + 2) > foot - ty: tz -= 1
		for l in lines_of(txt, r.size.x - 14, tz): draw_string(font_b(), Vector2(r.position.x + 7, ty + tz), l, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, tz, Color(INK, 0.95 if bright else 0.6)); ty += tz + 2
	elif kws.is_empty() and String(c.x) != "":
		# no room for it all: the first two lines, and the side panel has the rest
		var xl: Array = lines_of(String(c.x), r.size.x - 12, 13)
		for i in mini(2, xl.size()): draw_string(font_b(), Vector2(r.position.x + 6, ty + 10 + i * 14), xl[i] + ("..." if i == 1 and xl.size() > 2 else ""), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12, 13, Color(INK, 0.85 if bright else 0.5))
	elif not kws.is_empty(): _fit(", ".join(kws), Vector2(r.position.x + 5, ty - 2), r.size.x - 10, 14, Color(INK, 0.9 if bright else 0.55))
	if c.t == "unit":
		_stat(Rect2(r.position.x + 6, foot, 32 * k, 23 * k), "%d" % int(c.a), BRASS, DARK)
		_stat(Rect2(r.end.x - 6 - 32 * k, foot, 32 * k, 23 * k), "%d" % int(c.h), INK, PANEL)
		if String(c.get("tribe", "")) != "" and k > 0.95: _fit(TRIBE_N[String(c.tribe)], Vector2(r.position.x + 38 * k, foot + 2), r.size.x - 76 * k, int(13 * k), Color(MUTED, 0.95 if bright else 0.6))
	else: _txt(String(c.t).capitalize(), Vector2(r.position.x, foot + 1), r.size.x, int(15 * k), col, false, HORIZONTAL_ALIGNMENT_CENTER)

func _stat(r: Rect2, t: String, bg: Color, ink: Color) -> void:
	draw_rect(r, bg)
	var z: int = int(r.size.y * 0.82)
	draw_string(font_b(), Vector2(r.position.x, r.position.y + r.size.y * 0.5 + z * 0.36), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, z, ink)

# the words for one card, in the side panel: name, what it is, its text, then what each keyword means. Returns the y below
func _card_words(id: String, at: Vector2, w: float, u = null, max_y: float = 9999.0) -> float:
	var c: Dictionary = C[id]
	var x := at.x
	var nz := 28
	while nz > 20 and Art.f_title != null and Art.f_title.get_string_size(String(c.n), HORIZONTAL_ALIGNMENT_LEFT, -1, nz).x > w: nz -= 1
	_txt(String(c.n), at, w, nz, FAC_COL[c.f], true)
	var sub: String = "%s%s %s" % [(Cl.RAR_N[String(c.r)] + " " if c.has("r") else ""), FAC_N[c.f], String(c.t)]
	if u != null: sub = "%s, %d power, %d of %d health" % [FAC_N[c.f], int(u.atk), int(u.hp), int(u.maxhp)]
	else: sub += (", %d/%d" % [int(c.a), int(c.h)] if c.t == "unit" else "") + ", costs %d" % int(c.c)
	if String(c.get("tribe", "")) != "": sub += ", " + TRIBE_N[String(c.tribe)]
	_fit(sub, Vector2(x, at.y + 34), w, 16, MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	var y: float = at.y + 60.0
	if String(c.x) != "": y = _wrap(String(c.x), Vector2(x, y), w, 18, INK) + 5
	for k in (u.kw if u != null else c.get("kw", [])):
		if not KW_T.has(k) or y > max_y - 34.0: continue
		var ls: Array = lines_of("%s: %s" % [KW_N[k], KW_T[k]], w, 15)
		for i in ls.size():
			draw_string(font_b(), Vector2(x, y + 15), ls[i], HORIZONTAL_ALIGNMENT_LEFT, w, 15, MUTED)
			if i == 0: draw_string(font_b(), Vector2(x, y + 15), KW_N[k] + ":", HORIZONTAL_ALIGNMENT_LEFT, w, 15, BRASS)
			y += 18
		y += 3
	return y

func _shot_save(name: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://%s.png" % name)
	get_tree().quit()
