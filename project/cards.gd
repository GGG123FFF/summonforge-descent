extends Node2D
# Summonforge at the card table: the web card game's core rules, played against a villager.
# Rules match the web build: 20 life, energy ramps to 10, 4 lanes a side, units are ready only with Rush,
# one Attack per turn resolves every ready unit lane by lane, Guard/Flying/Reach/Armor/Shield/Drain/Renew/Kin/Shadowstep.
# Data and art come from res://art/cards (exported from the web build). Stage 1: the five faction starter decks.

const LIFE := 20
const HAND_MAX := 8
const LANES := 4
const FACS := ["ember", "grove", "gloom", "dawn", "burrow"]
const FAC_N := {"ember": "Ember", "grove": "Grove", "gloom": "Gloom", "dawn": "Dawn", "burrow": "Burrowkin"}
const FAC_TAG := {"ember": "Hit fast. Burn the rest.", "grove": "Outgrow, then outlast.", "gloom": "Drain them dry.", "dawn": "Shield the line. Mend the wounds.", "burrow": "Stronger together."}
const FAC_COL := {"ember": Color("ec6a3f"), "grove": Color("74bb63"), "gloom": Color("ad86e4"), "dawn": Color("e4ecff"), "burrow": Color("e8b07a")}
const FAC_ICON := {"ember": "duelist", "grove": "rootwarden", "gloom": "wraith", "dawn": "dawn_paladin", "burrow": "an_fox"}
const KW_N := {"rush": "Rush", "guard": "Guard", "flying": "Flying", "reach": "Reach", "armor": "Armor", "shield": "Shield", "drain": "Drain", "renew": "Renew", "kin": "Kin", "undertow": "Shadowstep"}
const KW_T := {"rush": "Can attack the turn it is played.", "guard": "Steps in to block attacks into empty lanes next to it.",
	"flying": "Flies over the unit across and hits the hero, unless that unit has Flying or Reach.", "reach": "Blocks Flying attackers in its lane.",
	"armor": "Takes 1 less damage each time it is hit.", "shield": "The first damage it would take is ignored.", "drain": "Damage it deals also heals your hero.",
	"renew": "At the start of your turn, it heals 2 damage.", "kin": "When played, it gets +1/+1 for each other Burrowkin unit you have.",
	"undertow": "When it arrives, the enemy unit across from it goes back to its owner's hand."}
const FELT := Color("0c2627")
const PANEL := Color("081b1c")
const LINE := Color("26474a")
const INK := Color("f0e7d3")
const MUTED := Color("9bb2ab")
const BRASS := Color("d8b05a")
const DANGER := Color("f0625a")
const HEAL := Color("86d9a2")

var C := {}           # card id -> data
var DECKS := {}       # faction -> starter card ids (each appears twice-ish to make 30)
var p: Array = []     # two players: 0 = you, 1 = the villager
var turn := 0
var round_n := 0
var attacked := false
var busy := false
var over := ""        # "", "win", "loss", "draw"
var msg := ""
var mode := "pick"    # pick -> open -> play -> done
var opp_id := ""
var opp_name := "The Rival"
var my_f := "ember"
var sel := -1         # selected hand index
var inspect := {}     # {"side": s, "lane": l} or {"hand": i}
var fast := false     # tests: no waiting
var rng := RandomNumberGenerator.new()
var uidc := 0
var fx: Array = []    # floating texts {pos, text, col, t}
var t_ms := 0.0
var focus := 0        # controller focus index into hot
var hot: Array = []   # [{"r": Rect2, "act": String, "arg": Variant}]
var mouse_mode := true
var first := 0
var test_mode := false

# ------------------------------------------------------------------ setup
func _ready() -> void:
	_load_data()
	var a := OS.get_cmdline_user_args()
	test_mode = "--selftest" in a
	if test_mode:
		selftest(); get_tree().quit(0); return
	var d: Dictionary = G.card_duel
	opp_id = String(d.get("opp", ""))
	opp_name = String(G.NPCS[opp_id].n) if G.NPCS.has(opp_id) else "The Rival"
	var cg: Dictionary = G.s.get("cg", {})
	my_f = String(cg.get("f", "ember"))
	if not my_f in FACS: my_f = "ember"
	for s in a:
		if s.begins_with("--shot"): _shot(s.substr(7) if s.length() > 7 else "board"); return

func _load_data() -> void:
	var f := FileAccess.open("res://art/cards/cards.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	C = d.cards; DECKS = d.decks

func rival_f() -> String:
	return String(G.CARD_RIVALS.get(opp_id, FACS[(FACS.find(my_f) + 1) % FACS.size()]))

func build_deck(f: String) -> Array:
	var base: Array = DECKS[f]
	var out: Array = []
	var per: int = 30 / base.size()
	var extra: int = 30 - per * base.size()
	var b2: Array = base.duplicate(); _shuffle(b2)
	for i in base.size():
		for k in per + (1 if b2.find(base[i]) < extra else 0): out.append(base[i])
	_shuffle(out)
	return out

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]; a[i] = a[j]; a[j] = t

func mk_player(f: String) -> Dictionary:
	return {"f": f, "life": LIFE, "energy": 0, "max_e": 0, "deck": build_deck(f), "hand": [], "lanes": [null, null, null, null], "grave": 0, "second": false, "bonus": false, "turns": 0, "decked": false}

func start_game(f: String) -> void:
	my_f = f
	p = [mk_player(f), mk_player(rival_f())]
	round_n = 0; over = ""; attacked = false; sel = -1; inspect = {}; fx.clear()
	first = rng.randi_range(0, 1)
	p[1 - first].second = true
	draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
	mode = "open"
	msg = ("You go first." if first == 0 else "%s goes first. You get an extra card and +1 energy on your first turn." % opp_name)

func on_opening(mull: bool) -> void:
	if mode != "open": return
	mode = "play"
	if mull:
		var n: int = p[0].hand.size()
		p[0].deck = p[0].hand + p[0].deck; p[0].hand = []
		draw_cards(0, n)
	if first == 0:
		start_turn(0); msg = "Your turn. Play cards, then Attack."
	else:
		run_ai()

# ------------------------------------------------------------------ rules
func card(id: String) -> Dictionary:
	return C[id]

func new_unit(id: String) -> Dictionary:
	var c: Dictionary = C[id]
	uidc += 1
	var kw: Array = c.get("kw", []).duplicate()
	return {"uid": uidc, "id": id, "atk": int(c.a), "hp": int(c.h), "maxhp": int(c.h), "kw": kw, "ready": "rush" in kw, "shield": "shield" in kw,
		"frozen": false, "chilled": false, "hold": false, "dying": 0.0, "lunge": 0.0, "lunge_to": Vector2.ZERO, "hurt": 0.0, "born": 0.4, "gear": []}

func has(u, k: String) -> bool:
	return u != null and k in u.kw

func each_unit(s: int) -> Array:
	var out := []
	for l in LANES:
		var u = p[s].lanes[l]
		if u != null and u.hp > 0 and u.dying <= 0.0: out.append(l)
	return out

func float_at(pos: Vector2, text: String, col: Color) -> void:
	if fast: return
	fx.append({"pos": pos, "text": text, "col": col, "t": 0.0})

func deal_unit(s: int, l: int, n: int) -> int:
	var u = p[s].lanes[l]
	if u == null or n <= 0 or u.hp <= 0: return 0
	if u.shield:
		u.shield = false; float_at(slot_c(s, l), "Shield breaks", INK); return 0
	if has(u, "armor"):
		n -= 1
		if n <= 0: float_at(slot_c(s, l), "Armor", INK); return 0
	u.hp -= n; u.hurt = 0.3
	float_at(slot_c(s, l), "-%d" % n, DANGER)
	return n

func deal_hero(s: int, n: int) -> void:
	if n <= 0: return
	p[s].life -= n
	float_at(hero_c(s), "-%d" % n, DANGER)

func heal_hero(s: int, n: int) -> void:
	if n <= 0: return
	p[s].life += n
	float_at(hero_c(s), "+%d" % n, HEAL)

func heal_units(s: int, n: int, skip: int = -1) -> void:
	for l in each_unit(s):
		if l == skip: continue
		var u = p[s].lanes[l]
		var h: int = mini(n, u.maxhp - u.hp)
		if h > 0: u.hp += h; float_at(slot_c(s, l), "+%d" % h, HEAL)

func destroy(s: int, l: int) -> void:
	var u = p[s].lanes[l]
	if u != null: u.hp = 0

func draw_cards(s: int, n: int) -> void:
	for i in n:
		if p[s].deck.is_empty():
			p[s].decked = true
			msg = ("You ran out of cards" if s == 0 else "%s ran out of cards" % opp_name)
			return
		var id: String = p[s].deck.pop_back()
		if p[s].hand.size() >= HAND_MAX:
			float_at(hero_c(s), "Hand full: %s burned" % C[id].n, INK); continue
		p[s].hand.append(id)

func summon(s: int, l: int, id: String) -> void:
	if p[s].lanes[l] != null: return
	p[s].lanes[l] = new_unit(id)

func bounce(s: int, l: int) -> void:
	var u = p[s].lanes[l]
	if u == null: return
	p[s].lanes[l] = null
	if not C[u.id].has("token") and p[s].hand.size() < HAND_MAX:
		p[s].hand.append(u.id)
		for g in u.gear:
			if p[s].hand.size() < HAND_MAX: p[s].hand.append(g)
		float_at(slot_c(s, l), "Back to hand", INK)
	else:
		p[s].grave += 1

func freeze(s: int, l: int) -> void:
	var u = p[s].lanes[l]
	if u == null or u.hp <= 0: return
	u.frozen = true; float_at(slot_c(s, l), "Frozen", Color("86d6ff"))

func salvage(s: int, n: int) -> void:
	for i in n:
		if p[s].hand.size() < HAND_MAX: p[s].hand.append("spareparts")

func equip(s: int, l: int, gid: String) -> void:
	var u = p[s].lanes[l]
	if u == null: return
	var e: Dictionary = C[gid].eq
	u.atk += int(e.get("a", 0)); u.hp += int(e.get("h", 0)); u.maxhp += int(e.get("h", 0))
	var k: String = String(e.get("kw", ""))
	if k != "" and not k in u.kw: u.kw.append(k)
	if k == "shield": u.shield = true
	if int(e.get("ready", 0)) == 1: u.ready = true
	u.gear.append(gid)
	float_at(slot_c(s, l), "+%d/+%d" % [int(e.get("a", 0)), int(e.get("h", 0))], BRASS)

# where an attacker in lane l lands
func find_target(s: int, l: int) -> Dictionary:
	var o := 1 - s
	var a = p[s].lanes[l]
	var across = p[o].lanes[l]
	if across != null and across.hp <= 0: across = null
	if has(a, "flying"):
		if across != null and (has(across, "flying") or has(across, "reach")): return {"kind": "unit", "lane": l}
		return {"kind": "hero"}
	if across != null: return {"kind": "unit", "lane": l}
	var guards := []
	for x in [l - 1, l + 1]:
		if x >= 0 and x < LANES and has(p[o].lanes[x], "guard") and p[o].lanes[x].hp > 0: guards.append(x)
	if not guards.is_empty():
		guards.sort_custom(func(x, y): return p[o].lanes[x].hp > p[o].lanes[y].hp)
		return {"kind": "unit", "lane": guards[0], "guard": true}
	return {"kind": "hero"}

func start_turn(s: int) -> void:
	turn = s
	var pl: Dictionary = p[s]
	if pl.max_e < 10: pl.max_e += 1
	pl.energy = pl.max_e
	if pl.second and not pl.bonus:
		pl.bonus = true; pl.energy += 1
	for l in LANES:
		var u = pl.lanes[l]
		if u != null and u.hp > 0 and has(u, "renew") and u.hp < u.maxhp:
			var h: int = mini(2, u.maxhp - u.hp); u.hp += h; float_at(slot_c(s, l), "+%d" % h, HEAL)
	for l in LANES:
		var u = pl.lanes[l]
		if u != null:
			u.chilled = u.frozen; u.ready = not u.frozen; u.frozen = false; u.hold = false
	attacked = false
	if s == 0: round_n += 1
	pl.turns += 1
	# whoever goes first skips their first draw
	if not (pl.turns == 1 and not pl.second): draw_cards(s, 1)

func check_win() -> bool:
	if over != "": return true
	var a: bool = p[0].life <= 0 or p[0].decked
	var b: bool = p[1].life <= 0 or p[1].decked
	if not a and not b: return false
	over = "draw" if (a and b) else ("loss" if a else "win")
	mode = "done"; busy = false
	msg = {"win": "You win!", "loss": "%s wins." % opp_name, "draw": "A draw."}[over]
	if not test_mode and opp_id != "":
		reward_msg = G.card_reward(opp_id, over); G.save()
	return true

func wt(sec: float) -> void:
	if fast: return
	await get_tree().create_timer(sec).timeout

func settle() -> void:
	for guard in 20:
		var dead := []
		for s in 2:
			for l in LANES:
				var u = p[s].lanes[l]
				if u != null and u.hp <= 0: dead.append([s, l, u])
		if dead.is_empty(): return
		for d in dead: d[2].dying = 0.5
		await wt(0.5)
		for d in dead:
			p[d[0]].lanes[d[1]] = null; p[d[0]].grave += 1
			if inspect.get("side", -1) == d[0] and inspect.get("lane", -1) == d[1]: inspect = {}
		for d in dead: run_fx(d[0], d[1], C[d[2].id].get("fall", []), {})

# card effect specs from cards.json: arrive / fall / cast
func run_fx(s: int, l: int, spec: Array, tg: Dictionary) -> void:
	if spec.is_empty(): return
	var o := 1 - s
	match String(spec[0]):
		"hit":
			if tg.get("kind", "") == "hero": deal_hero(int(tg.side), int(spec[1]))
			elif tg.get("kind", "") == "unit": deal_unit(int(tg.side), int(tg.lane), int(spec[1]))
		"siphon":
			if tg.get("kind", "") == "hero": deal_hero(int(tg.side), int(spec[1]))
			elif tg.get("kind", "") == "unit": deal_unit(int(tg.side), int(tg.lane), int(spec[1]))
			heal_hero(s, int(spec[2]))
		"atk_all":
			for x in each_unit(s): p[s].lanes[x].atk += int(spec[1]); float_at(slot_c(s, x), "+%d" % int(spec[1]), BRASS)
		"dmg_enemies":
			for x in each_unit(o): deal_unit(o, x, int(spec[1]))
		"dmg_across":
			if p[o].lanes[l] != null: deal_unit(o, l, int(spec[1]))
		"freeze_across": freeze(o, l)
		"ramp_draw":
			if p[s].max_e < 10: p[s].max_e += 1; float_at(hero_c(s), "+1 max energy", BRASS)
			draw_cards(s, 1)
		"buff":
			var u = p[int(tg.side)].lanes[int(tg.lane)]
			if u != null: u.atk += int(spec[1]); u.hp += int(spec[2]); u.maxhp += int(spec[2]); float_at(slot_c(int(tg.side), int(tg.lane)), "+%d/+%d" % [int(spec[1]), int(spec[2])], BRASS)
		"heal_draw": heal_hero(s, int(spec[1])); draw_cards(s, int(spec[2]))
		"sac_draw": destroy(int(tg.side), int(tg.lane)); draw_cards(s, int(spec[1]))
		"destroy": destroy(int(tg.side), int(tg.lane))
		"bounce": bounce(int(tg.side), int(tg.lane))
		"draw": draw_cards(s, int(spec[1]))
		"heal_all": heal_hero(s, int(spec[1])); heal_units(s, int(spec[2]))
		"heal_hero": heal_hero(s, int(spec[1]))
		"heal_units": heal_units(s, int(spec[1]), l)
		"power_ready":
			var u2 = p[int(tg.side)].lanes[int(tg.lane)]
			if u2 != null: u2.atk += int(spec[1]); u2.ready = true; float_at(slot_c(int(tg.side), int(tg.lane)), "+%d power" % int(spec[1]), BRASS)
		"salvage": salvage(s, int(spec[1]))
		"salvage_draw": salvage(s, int(spec[1])); draw_cards(s, int(spec[2]))
		"critters":
			var n := 0
			for x in LANES:
				if p[s].lanes[x] == null and n < int(spec[1]): summon(s, x, "critter"); n += 1
		"summon_adj":
			for x in [l - 1, l + 1]:
				if x >= 0 and x < LANES: summon(s, x, String(spec[1]))
		"summon_here": summon(s, l, String(spec[1]))
		"dmg_hero": deal_hero(o, int(spec[1]))

# can card id be played by side s on target tg right now
func valid_targets(s: int, id: String) -> Array:
	var c: Dictionary = C[id]
	var o := 1 - s
	var out := []
	if c.t == "unit":
		for l in LANES:
			if p[s].lanes[l] == null: out.append({"kind": "lane", "side": s, "lane": l})
		return out
	match String(c.tg):
		"none": out.append({"kind": "none"})
		"enemyAny":
			for l in each_unit(o): out.append({"kind": "unit", "side": o, "lane": l})
			out.append({"kind": "hero", "side": o})
		"enemyUnit":
			for l in each_unit(o): out.append({"kind": "unit", "side": o, "lane": l})
		"friendlyUnit":
			for l in each_unit(s): out.append({"kind": "unit", "side": s, "lane": l})
	return out

func playable(s: int, i: int) -> bool:
	if i < 0 or i >= p[s].hand.size(): return false
	var id: String = p[s].hand[i]
	return int(C[id].c) <= int(p[s].energy) and not valid_targets(s, id).is_empty()

func do_play(s: int, i: int, tg: Dictionary) -> void:
	busy = true
	var id: String = p[s].hand[i]
	var c: Dictionary = C[id]
	if s == 1:
		msg = "%s plays %s" % [opp_name, c.n]
		show_card = id
		await wt(0.9)
		show_card = ""
	p[s].energy -= int(c.c)
	p[s].hand.remove_at(i)
	var who: String = "You" if s == 0 else opp_name
	if c.t == "unit":
		var l: int = int(tg.lane)
		summon(s, l, id)
		var u = p[s].lanes[l]
		if has(u, "kin"):
			var n := 0
			for x in each_unit(s):
				if x != l and C[p[s].lanes[x].id].f == "burrow": n += 1
			if n > 0: u.atk += n; u.hp += n; u.maxhp += n; float_at(slot_c(s, l), "Kin +%d/+%d" % [n, n], BRASS)
		if has(u, "undertow") and p[1 - s].lanes[l] != null: bounce(1 - s, l)
		msg = "%s summon%s %s" % [who, "" if s == 0 else "s", c.n]
		run_fx(s, l, c.get("arrive", []), {})
	else:
		p[s].grave += 1
		if c.t == "gear":
			equip(int(tg.side), int(tg.lane), id)
			msg = "%s equip%s %s" % [who, "" if s == 0 else "s", c.n]
		else:
			run_fx(s, -1, c.get("cast", []), tg)
			msg = "%s cast%s %s" % [who, "" if s == 0 else "s", c.n]
	await wt(0.45)
	await settle()
	if check_win(): return
	if s == 0: busy = false

var show_card := ""
var reward_msg := ""

func attackers(s: int) -> int:
	var n := 0
	for l in each_unit(s):
		var u = p[s].lanes[l]
		if u.ready and not u.hold and u.atk > 0: n += 1
	return n

func combat(s: int) -> bool:
	var o := 1 - s
	for l in LANES:
		var a = p[s].lanes[l]
		if a == null or not a.ready or a.hold or a.atk <= 0 or a.hp <= 0: continue
		var t := find_target(s, l)
		var an: String = C[a.id].n
		a.lunge = 0.35; a.lunge_to = hero_c(o) if t.kind == "hero" else slot_c(o, int(t.lane))
		await wt(0.18)
		if t.kind == "hero":
			deal_hero(o, int(a.atk))
			if has(a, "drain"): heal_hero(s, int(a.atk))
			msg = "%s hits %s for %d" % [an, ("you" if o == 0 else opp_name), int(a.atk)]
		else:
			var b = p[o].lanes[int(t.lane)]
			var d1 := deal_unit(o, int(t.lane), int(a.atk))
			var d2 := deal_unit(s, l, int(b.atk))
			if has(a, "drain") and d1 > 0: heal_hero(s, d1)
			if has(b, "drain") and d2 > 0: heal_hero(o, d2)
			msg = ("%s guards against %s" % [C[b.id].n, an]) if t.get("guard", false) else ("%s fights %s" % [an, C[b.id].n])
		await wt(0.36)
		await settle()
		if check_win(): return true
	return false

func on_attack() -> void:
	if busy or turn != 0 or mode != "play" or attacked or attackers(0) == 0: return
	busy = true; sel = -1
	var done := await combat(0)
	if done or over != "": return
	attacked = true; busy = false
	msg = "Attack done. Play more cards or end your turn."

func on_end() -> void:
	if busy or turn != 0 or mode != "play": return
	sel = -1; inspect = {}
	run_ai()

# ------------------------------------------------------------------ the villager's play
func unit_val(u) -> float:
	return float(C[u.id].c) * 4.0 + float(u.atk) * 2.0 + float(u.hp) + float(u.kw.size()) * 2.0

func lane_score(s: int, id: String, l: int) -> float:
	var c: Dictionary = C[id]
	var o := 1 - s
	var across = p[o].lanes[l]
	var sc := 1.0
	if across == null:
		sc += 3.0
		# keep Guards next to empty friendly lanes; push attackers where nothing blocks
		if "guard" in c.get("kw", []): sc += 1.0
	else:
		var a := int(c.a); var h := int(c.h)
		if a >= int(across.hp): sc += 4.0 + unit_val(across) * 0.2
		if h > int(across.atk): sc += 2.0
		else: sc -= 2.0
	var arr: Array = c.get("arrive", [])
	if not arr.is_empty() and (String(arr[0]) == "dmg_across" or String(arr[0]) == "freeze_across") and across != null: sc += 4.0
	if "undertow" in c.get("kw", []) and across != null: sc += 3.0 + unit_val(across) * 0.15
	return sc + rng.randf() * 0.3

func best_move(s: int) -> Dictionary:
	var o := 1 - s
	var best := {"score": 0.5}
	for i in p[s].hand.size():
		if not playable(s, i): continue
		var id: String = p[s].hand[i]
		var c: Dictionary = C[id]
		for tg in valid_targets(s, id):
			var sc := float(c.c) * 1.5
			if c.t == "unit":
				sc += lane_score(s, id, int(tg.lane))
			else:
				var spec: Array = c.get("cast", [])
				var k: String = String(spec[0]) if not spec.is_empty() else ""
				if c.t == "gear":
					var u = p[s].lanes[int(tg.lane)]
					sc += unit_val(u) * 0.2 + (3.0 if u.ready or int(c.eq.get("ready", 0)) == 1 else 1.0)
				elif k == "hit" or k == "siphon":
					var n: int = int(spec[1])
					if tg.kind == "hero": sc += (20.0 if p[o].life <= n else 0.5)
					else:
						var e = p[o].lanes[int(tg.lane)]
						sc += (unit_val(e) * 0.5 + 3.0) if (int(e.hp) <= n and not e.shield) else 0.2
				elif k == "destroy" or k == "bounce":
					sc += unit_val(p[o].lanes[int(tg.lane)]) * (0.45 if k == "destroy" else 0.3) - 2.0
				elif k == "dmg_enemies":
					var kills := 0
					for x in each_unit(o):
						if int(p[o].lanes[x].hp) <= int(spec[1]): kills += 1
					sc += kills * 4.0 - 1.0
				elif k == "buff" or k == "power_ready":
					sc += unit_val(p[s].lanes[int(tg.lane)]) * 0.15 + 2.0
				elif k == "atk_all":
					sc += each_unit(s).size() * 1.5 - 1.0
				elif k == "sac_draw":
					var u3 = p[s].lanes[int(tg.lane)]
					sc += (2.0 if int(u3.hp) <= 1 and p[s].hand.size() <= 2 else -10.0)
				elif k == "heal_draw" or k == "heal_all":
					sc += (3.0 if p[s].life < LIFE - 4 else 1.0)
				elif k == "critters":
					var empty := 0
					for x in LANES:
						if p[s].lanes[x] == null: empty += 1
					sc += (2.0 if empty >= 2 else -2.0)
				else:
					sc += 1.5   # draw, ramp, salvage
			if sc > float(best.score): best = {"score": sc, "i": i, "tg": tg}
	return best

func ai_should_hold(s: int, l: int) -> bool:
	var u = p[s].lanes[l]
	var t := find_target(s, l)
	if t.kind == "hero": return false
	var b = p[1 - s].lanes[int(t.lane)]
	var kills: bool = int(u.atk) >= int(b.hp) and not b.shield
	var dies: bool = int(b.atk) >= int(u.hp) and not u.shield
	return dies and not kills and unit_val(u) > unit_val(b)

func run_ai() -> void:
	busy = true
	turn = 1
	msg = "%s's turn" % opp_name
	await wt(0.35)
	start_turn(1)
	await wt(0.4)
	for k in 12:
		var m := best_move(1)
		if not m.has("i"): break
		await do_play(1, int(m.i), m.tg)
		if over != "": return
	for l in LANES:
		var u = p[1].lanes[l]
		if u != null and u.ready and ai_should_hold(1, l): u.hold = true
	if attackers(1) > 0:
		await wt(0.3)
		var done := await combat(1)
		if done or over != "": return
	for l in LANES:
		if p[1].lanes[l] != null: p[1].lanes[l].hold = false
	await wt(0.3)
	start_turn(0)
	busy = false
	msg = "Your turn."
	if check_win(): return

# ------------------------------------------------------------------ layout
const BX := 24.0
const SLOT_W := 196.0
const SLOT_H := 150.0
const SLOT_GAP := 10.0
const ROW_E := 74.0
const ROW_P := 266.0
const HAND_Y := 488.0
const CARD_W := 102.0
const CARD_H := 190.0
const INFO := Rect2(872, 74, 388, 400)

func slot_r(s: int, l: int) -> Rect2:
	return Rect2(BX + l * (SLOT_W + SLOT_GAP), ROW_P if s == 0 else ROW_E, SLOT_W, SLOT_H)

func slot_c(s: int, l: int) -> Vector2:
	return slot_r(s, l).get_center() if l >= 0 else hero_c(s)

func hero_r(s: int) -> Rect2:
	return Rect2(BX, 422 if s == 0 else 14, 4 * SLOT_W + 3 * SLOT_GAP, 52)

func hero_c(s: int) -> Vector2:
	return hero_r(s).position + Vector2(90, 26)

func hand_r(i: int, n: int) -> Rect2:
	var w: float = minf(CARD_W + 6.0, (4 * SLOT_W + 3 * SLOT_GAP) / float(maxi(n, 1)))
	return Rect2(BX + i * w, HAND_Y + (-12.0 if i == sel else 0.0), CARD_W, CARD_H)

func btn_r(k: String) -> Rect2:
	match k:
		"attack": return Rect2(872, 500, 186, 44)
		"end": return Rect2(1074, 500, 186, 44)
		"keep": return Rect2(872, 500, 186, 44)
		"mull": return Rect2(1074, 500, 186, 44)
		"leave": return Rect2(1130, 20, 130, 36)
		"again": return Rect2(872, 560, 186, 44)
		"back": return Rect2(1074, 560, 186, 44)
	return Rect2()

# ------------------------------------------------------------------ input
func _process(d: float) -> void:
	t_ms += d * 1000.0
	for f in fx: f.t += d
	fx = fx.filter(func(f): return f.t < 1.1)
	if not p.is_empty():
		for s in 2:
			for l in LANES:
				var u = p[s].lanes[l]
				if u == null: continue
				u.lunge = maxf(0.0, u.lunge - d); u.hurt = maxf(0.0, u.hurt - d); u.born = maxf(0.0, u.born - d)
				if u.dying > 0.0: u.dying = maxf(0.001, u.dying - d)
	queue_redraw()

func _unhandled_input(ev: InputEvent) -> void:
	if test_mode: return
	if ev is InputEventMouseMotion:
		mouse_mode = true
		for i in hot.size():
			if hot[i].r.has_point(ev.position): focus = i
		return
	if ev is InputEventMouseButton and ev.pressed:
		mouse_mode = true
		if ev.button_index == MOUSE_BUTTON_RIGHT: cancel(); return
		if ev.button_index != MOUSE_BUTTON_LEFT: return
		for i in range(hot.size() - 1, -1, -1):
			if hot[i].r.has_point(ev.position): focus = i; activate(hot[i]); return
		sel = -1
		return
	if ev.is_action_pressed("roll") or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE): cancel(); return
	if ev.is_action_pressed("interact") or (ev is InputEventKey and ev.pressed and (ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER)):
		mouse_mode = false
		if focus >= 0 and focus < hot.size(): activate(hot[focus])
		return
	for dir in [["left", Vector2.LEFT], ["right", Vector2.RIGHT], ["up", Vector2.UP], ["down", Vector2.DOWN]]:
		if ev.is_action_pressed(dir[0]):
			mouse_mode = false; move_focus(dir[1]); return

func move_focus(v: Vector2) -> void:
	if hot.is_empty(): return
	focus = clampi(focus, 0, hot.size() - 1)
	var c: Vector2 = hot[focus].r.get_center()
	var best := -1
	var bd := INF
	for i in hot.size():
		if i == focus: continue
		var dv: Vector2 = hot[i].r.get_center() - c
		var along := dv.dot(v)
		if along <= 4.0: continue
		var side := absf(dv.dot(Vector2(v.y, v.x)))
		var dist := along + side * 2.2
		if dist < bd: bd = dist; best = i
	if best >= 0: focus = best

func cancel() -> void:
	if sel >= 0: sel = -1; return
	if not inspect.is_empty(): inspect = {}; return
	if mode == "pick" or mode == "done": leave(); return

func activate(h: Dictionary) -> void:
	var a: String = h.act
	match a:
		"pick": start_game(String(h.arg)); _save_pick()
		"keep": on_opening(false)
		"mull": on_opening(true)
		"leave": leave()
		"again": mode = "pick"; reward_msg = ""
		"back": leave()
		"attack": on_attack()
		"end": on_end()
		"hand":
			var i: int = int(h.arg)
			inspect = {"hand": i}
			if busy or turn != 0 or mode != "play": return
			if sel == i: sel = -1; return
			sel = i
			if playable(0, i):
				var ts := valid_targets(0, p[0].hand[i])
				if ts.size() == 1 and ts[0].kind == "none":
					sel = -1
					do_play(0, i, ts[0])
		"slot", "hero":
			var tg := target_for(h)
			if sel >= 0 and not tg.is_empty() and not busy and turn == 0 and mode == "play":
				var i2 := sel; sel = -1; inspect = {}
				do_play(0, i2, tg); return
			if a == "slot":
				var s: int = int(h.arg[0]); var l: int = int(h.arg[1])
				var u = p[s].lanes[l]
				if u != null:
					inspect = {"side": s, "lane": l}
					# tap your own ready unit to hold it back from this Attack
					if s == 0 and sel < 0 and u.ready and not busy and turn == 0 and not attacked and mode == "play": u.hold = not u.hold

func target_for(h: Dictionary) -> Dictionary:
	if sel < 0 or sel >= p[0].hand.size() or not playable(0, sel): return {}
	for tg in valid_targets(0, p[0].hand[sel]):
		if h.act == "slot" and (tg.kind == "lane" or tg.kind == "unit") and int(tg.side) == int(h.arg[0]) and int(tg.lane) == int(h.arg[1]): return tg
		if h.act == "hero" and tg.kind == "hero" and int(tg.side) == int(h.arg): return tg
	return {}

func _save_pick() -> void:
	var cg: Dictionary = G.s.get("cg", {})
	cg["f"] = my_f
	G.s["cg"] = cg

func leave() -> void:
	G.fight_result = {"msg": reward_msg if reward_msg != "" else "You left the table."}
	G.card_duel = {}
	G.save()
	get_tree().change_scene_to_file("res://world.tscn")

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	hot.clear()
	draw_rect(Rect2(0, 0, 1280, 720), FELT)
	if mode == "pick": _draw_pick(); _draw_focus(); return
	_draw_hero(1); _draw_hero(0)
	for s in 2:
		for l in LANES: _draw_slot(s, l)
	_draw_rift()
	_draw_hand()
	_draw_info()
	_draw_buttons()
	for f in fx:
		var a: float = clampf(1.3 - f.t, 0.0, 1.0)
		var pos: Vector2 = f.pos + Vector2(0, -40.0 * f.t)
		_txt(String(f.text), pos + Vector2(-60, 0), 120, 22, Color(f.col, a), true, HORIZONTAL_ALIGNMENT_CENTER)
	if show_card != "": _draw_card(show_card, Rect2(872, 74, 168, 312), true)
	_draw_focus()

func _draw_focus() -> void:
	if mouse_mode or hot.is_empty(): return
	focus = clampi(focus, 0, hot.size() - 1)
	draw_rect(hot[focus].r.grow(3), BRASS, false, 3.0)

func _txt(t: String, at: Vector2, w: float, sz: int, col: Color, title: bool = false, al: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = Art.f_title if title else Art.f_body
	if f == null: f = ThemeDB.fallback_font
	draw_string(f, at + Vector2(0, sz), t, al, w, sz, col)

func _wrap(t: String, at: Vector2, w: float, sz: int, col: Color, max_lines: int = 8) -> float:
	var f: Font = Art.f_body if Art.f_body != null else ThemeDB.fallback_font
	var words := t.split(" ")
	var line := ""
	var y := at.y
	var n := 0
	for wd in words:
		var tryl := (line + " " + wd).strip_edges()
		if f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and line != "":
			draw_string(f, Vector2(at.x, y + sz), line, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)
			y += sz + 3; n += 1; line = wd
			if n >= max_lines: return y
		else: line = tryl
	if line != "": draw_string(f, Vector2(at.x, y + sz), line, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col); y += sz + 3
	return y

func _hot(r: Rect2, act: String, arg = null) -> void:
	hot.append({"r": r, "act": act, "arg": arg})

func _button(k: String, label: String, on: bool, primary: bool = false) -> void:
	var r := btn_r(k)
	Art.button(self, r, primary and on)
	_txt(label, r.position + Vector2(0, 8), r.size.x, 20, (Color("1d1607") if (primary and on) else (INK if on else Color(INK, 0.4))), false, HORIZONTAL_ALIGNMENT_CENTER)
	if on: _hot(r, k)

func _draw_pick() -> void:
	_txt("Summonforge", Vector2(60, 40), 600, 52, BRASS, true)
	_txt("A hand of cards with %s. They play %s." % [opp_name, FAC_N[rival_f()]], Vector2(62, 108), 900, 22, INK)
	_txt("Choose your deck.", Vector2(62, 140), 900, 20, MUTED)
	for i in FACS.size():
		var f: String = FACS[i]
		var r := Rect2(60 + i * 236, 190, 220, 330)
		Art.panel(self, r, 0.9, f == my_f)
		draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(200, 180)), Color(FAC_COL[f], 0.14))
		_draw_sprite(FAC_ICON[f], Rect2(r.position + Vector2(20, 16), Vector2(180, 170)), false, 0.0, 0)
		_txt(FAC_N[f], r.position + Vector2(0, 200), 220, 34, FAC_COL[f], true, HORIZONTAL_ALIGNMENT_CENTER)
		_wrap(FAC_TAG[f], r.position + Vector2(18, 246), 184, 17, INK, 3)
		_hot(r, "pick", f)
	_txt("Rules: put units in your four lanes, then Attack. Each unit hits the one across from it, or the hero if the lane is empty. Bring %s from 20 life to 0." % opp_name, Vector2(62, 560), 1150, 18, MUTED)
	var lr := Rect2(1100, 620, 160, 40)
	Art.button(self, lr, false); _txt("Leave", lr.position + Vector2(0, 8), lr.size.x, 20, INK, false, HORIZONTAL_ALIGNMENT_CENTER); _hot(lr, "leave")

func _draw_hero(s: int) -> void:
	var r := hero_r(s)
	var pl: Dictionary = p[s]
	Art.panel(self, r, 0.82, false)
	var name: String = "You" if s == 0 else opp_name
	_txt(name, r.position + Vector2(14, 4), 260, 18, INK)
	_txt("%s deck" % FAC_N[pl.f], r.position + Vector2(14, 26), 260, 14, FAC_COL[pl.f])
	var life_col := DANGER if int(pl.life) <= 5 else INK
	_txt("%d" % int(pl.life), r.position + Vector2(250, 4), 70, 38, life_col, true)
	_txt("life", r.position + Vector2(306, 22), 60, 14, MUTED)
	# energy pips
	var ex: float = r.position.x + 370
	_txt("%d/%d" % [int(pl.energy), int(pl.max_e)], Vector2(ex, r.position.y + 6), 60, 20, BRASS)
	for i in int(pl.max_e):
		var on := i < int(pl.energy)
		draw_rect(Rect2(ex + i * 11, r.position.y + 34, 8, 10), BRASS if on else Color(BRASS, 0.22))
	_txt("Hand %d   Deck %d" % [pl.hand.size(), pl.deck.size()], r.position + Vector2(r.size.x - 210 if s == 1 else 520, 16), 200, 15, MUTED)
	if s == 1: _hot(r, "hero", 1)
	if sel >= 0 and not target_for({"act": "hero", "arg": s}).is_empty():
		draw_rect(r.grow(2), BRASS, false, 3.0)

func _draw_slot(s: int, l: int) -> void:
	var r := slot_r(s, l)
	var u = p[s].lanes[l]
	var tgt := sel >= 0 and not target_for({"act": "slot", "arg": [s, l]}).is_empty()
	draw_rect(r, Color(PANEL, 0.45))
	draw_rect(r, (BRASS if tgt else Color(INK, 0.14)), false, 2.0 if tgt else 1.0)
	_hot(r, "slot", [s, l])
	if u == null:
		var c := r.get_center()
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), Color(BRASS, 0.35) if tgt else Color(INK, 0.15))
		return
	var col: Color = FAC_COL[C[u.id].f]
	var off := Vector2.ZERO
	if u.lunge > 0.0:
		var k: float = sin((1.0 - u.lunge / 0.35) * PI)
		off = (u.lunge_to - r.get_center()) * 0.35 * k
	if u.hurt > 0.0: off.x += sin(t_ms * 0.08) * 4.0
	var rr := Rect2(r.position + off, r.size)
	var alpha := 1.0
	if u.dying > 0.0: alpha = clampf(u.dying / 0.5, 0.0, 1.0)
	draw_rect(rr.grow(-1), Color(col.darkened(0.6), 0.85 * alpha))
	var ready_glow: bool = s == turn and u.ready and not u.hold and not attacked and mode == "play"
	draw_rect(rr, Color(BRASS if ready_glow else col.darkened(0.2), alpha), false, 2.0)
	if inspect.get("side", -1) == s and inspect.get("lane", -1) == l: draw_rect(rr.grow(2), INK, false, 2.0)
	_txt(String(C[u.id].n), rr.position + Vector2(4, 2), rr.size.x - 8, 14, Color(INK, alpha), false, HORIZONTAL_ALIGNMENT_CENTER)
	var art_r := Rect2(rr.position + Vector2(8, 20), Vector2(rr.size.x - 16, rr.size.y - 50))
	var state := 0
	if u.dying > 0.0: state = 3
	elif u.hurt > 0.0: state = 2
	elif u.lunge > 0.0: state = 1
	_draw_sprite(u.id, art_r, s == 1, float(u.uid) * 0.17, state, alpha * (0.55 if u.hold else 1.0))
	# keywords
	var kx: float = rr.position.x + 6
	for k in u.kw:
		var kt: String = KW_N.get(k, k)
		var kw: float = 40.0
		if Art.f_body != null: kw = Art.f_body.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 8.0
		if kx + kw > rr.end.x - 50: break
		draw_rect(Rect2(kx, rr.end.y - 46, kw, 15), Color(INK, 0.13))
		_txt(kt, Vector2(kx + 4, rr.end.y - 47), kw, 11, Color(INK, alpha))
		kx += kw + 3
	# power / health
	draw_rect(Rect2(rr.position.x + 6, rr.end.y - 26, 30, 22), Color(BRASS, alpha))
	_txt("%d" % int(u.atk), Vector2(rr.position.x + 6, rr.end.y - 27), 30, 17, Color("1d1607"), false, HORIZONTAL_ALIGNMENT_CENTER)
	var hurt_col: Color = DANGER if int(u.hp) < int(u.maxhp) else INK
	draw_rect(Rect2(rr.end.x - 36, rr.end.y - 26, 30, 22), Color(hurt_col, alpha))
	_txt("%d" % int(u.hp), Vector2(rr.end.x - 36, rr.end.y - 27), 30, 17, (Color.WHITE if int(u.hp) < int(u.maxhp) else PANEL), false, HORIZONTAL_ALIGNMENT_CENTER)
	if u.shield: draw_rect(rr.grow(-3), Color(INK, 0.6 * alpha), false, 2.0)
	if u.frozen or u.chilled: draw_rect(rr.grow(-1), Color(Color("86d6ff"), 0.22 * alpha))
	var chip := ""
	if u.hold: chip = "HOLD"
	elif ready_glow: chip = "READY"
	elif s == turn and not u.ready and mode == "play": chip = "ZZZ"
	if chip != "":
		var cr := Rect2(rr.get_center().x - 26, rr.position.y - 8, 52, 15)
		draw_rect(cr, BRASS if chip == "READY" else Color(MUTED, 0.9))
		_txt(chip, cr.position + Vector2(0, -1), 52, 11, PANEL, false, HORIZONTAL_ALIGNMENT_CENTER)

# draws a card's sprite: unit sheets animate (row 0 idle, 1 attack, 2 hit, 3 death); spells and gear are single pictures
func _draw_sprite(id: String, r: Rect2, flip: bool, phase: float, state: int, alpha: float = 1.0) -> void:
	var tex: Texture2D = Art.tex("cards/%s.png" % id)
	if tex == null: return
	var a: Dictionary = C[id].art
	if int(a.get("sheet", 0)) != 1:
		var ts := tex.get_size()
		var s: float = minf(r.size.x / ts.x, r.size.y / ts.y)
		var sz := ts * s
		draw_texture_rect(tex, Rect2(r.get_center() - sz * 0.5, sz), false, Color(1, 1, 1, alpha))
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
	var sh := Rect2(box.get_center().x - bw * 0.3, box.end.y - 5, bw * 0.6, 8)
	draw_rect(sh, Color(0, 0, 0, 0.28 * alpha))
	if flip or rot != 0.0:
		var pivot := Vector2(dst.get_center().x, dst.end.y)
		draw_set_transform(pivot, rot, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(dst.position - pivot, dst.size), src, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, alpha))

func _draw_rift() -> void:
	var y := 244.0
	_txt("Round %d" % maxi(round_n, 1), Vector2(BX, y - 6), 120, 20, BRASS, true)
	draw_line(Vector2(BX + 110, y + 8), Vector2(BX + 220, y + 8), Color(BRASS, 0.5), 1.0)
	_txt(msg, Vector2(BX + 230, y - 2), 600, 17, INK)

func _draw_hand() -> void:
	var h: Array = p[0].hand
	for i in h.size():
		var r := hand_r(i, h.size())
		var can := turn == 0 and not busy and mode == "play" and playable(0, i)
		_draw_card(String(h[i]), r, can, i == sel)
		_hot(r, "hand", i)

func _draw_card(id: String, r: Rect2, bright: bool, selected: bool = false) -> void:
	var c: Dictionary = C[id]
	var col: Color = FAC_COL[c.f]
	var k: float = r.size.x / CARD_W
	draw_rect(r, col.darkened(0.72))
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(col, 0.16))
	draw_rect(r, (BRASS if selected else (col if bright else col.darkened(0.45))), false, 3.0 if selected else 2.0)
	var art_r := Rect2(r.position + Vector2(5, 34 * k), Vector2(r.size.x - 10, r.size.y * 0.38))
	draw_rect(art_r, Color(0, 0, 0, 0.3))
	_draw_sprite(id, art_r.grow(-2), false, 0.0, 0, 1.0 if bright else 0.55)
	draw_circle(r.position + Vector2(13 * k, 13 * k), 11 * k, PANEL)
	draw_arc(r.position + Vector2(13 * k, 13 * k), 11 * k, 0, TAU, 20, BRASS, 1.5)
	_txt("%d" % int(c.c), r.position + Vector2(2 * k, 3 * k), 22 * k, int(14 * k), BRASS, false, HORIZONTAL_ALIGNMENT_CENTER)
	_wrap(String(c.n), r.position + Vector2(27 * k, 2 * k), r.size.x - 30 * k, int(12 * k), (INK if bright else Color(INK, 0.6)), 2)
	var ty: float = art_r.end.y + 4
	var txt: String = String(c.x)
	if c.t == "unit":
		var kws: Array = []
		for kk in c.get("kw", []): kws.append(KW_N.get(kk, kk))
		if not kws.is_empty(): txt = ", ".join(kws) + (". " + txt if txt != "" else "")
	_wrap(txt, Vector2(r.position.x + 6, ty), r.size.x - 12, int(10 * k), Color(INK, 0.9 if bright else 0.55), 5)
	if c.t == "unit":
		draw_rect(Rect2(r.position.x + 5, r.end.y - 22 * k, 24 * k, 18 * k), BRASS)
		_txt("%d" % int(c.a), Vector2(r.position.x + 5, r.end.y - 23 * k), 24 * k, int(14 * k), Color("1d1607"), false, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(r.end.x - 29 * k, r.end.y - 22 * k, 24 * k, 18 * k), INK)
		_txt("%d" % int(c.h), Vector2(r.end.x - 29 * k, r.end.y - 23 * k), 24 * k, int(14 * k), PANEL, false, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_txt(String(c.t).to_upper(), Vector2(r.position.x, r.end.y - 20 * k), r.size.x, int(10 * k), col, false, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_info() -> void:
	Art.panel(self, INFO, 0.85, false)
	var id := ""
	var u = null
	if inspect.has("hand") and int(inspect.hand) < p[0].hand.size(): id = p[0].hand[int(inspect.hand)]
	elif inspect.has("side"):
		u = p[int(inspect.side)].lanes[int(inspect.lane)]
		if u != null: id = u.id
	if mode == "open":
		_txt("Opening hand", INFO.position + Vector2(16, 12), 340, 28, BRASS, true)
		_wrap(msg, INFO.position + Vector2(16, 56), 350, 17, INK)
		_wrap("Keep these cards, or shuffle them back and draw the same number of new ones.", INFO.position + Vector2(16, 120), 350, 16, MUTED)
		return
	if mode == "done":
		_txt({"win": "Victory", "loss": "Defeat", "draw": "Draw"}[over], INFO.position + Vector2(16, 12), 340, 44, (BRASS if over == "win" else DANGER), true)
		_wrap(reward_msg if reward_msg != "" else msg, INFO.position + Vector2(16, 76), 350, 17, INK)
		return
	if id == "":
		_txt("How to play", INFO.position + Vector2(16, 12), 340, 26, BRASS, true)
		var y := _wrap("Pick a card, then a lane or a target. Units can't attack the turn they arrive unless they have Rush.", INFO.position + Vector2(16, 50), 350, 16, INK)
		y = _wrap("Attack sends every ready unit at once, lane by lane. Tap a ready unit first to hold it back.", Vector2(INFO.position.x + 16, y + 6), 350, 16, INK)
		y = _wrap("Energy grows by one each turn, up to 10.", Vector2(INFO.position.x + 16, y + 6), 350, 16, INK)
		_wrap("Controller: d-pad moves, A picks, B cancels.", Vector2(INFO.position.x + 16, y + 10), 350, 15, MUTED)
		return
	var c: Dictionary = C[id]
	_txt(String(c.n), INFO.position + Vector2(16, 10), 350, 26, FAC_COL[c.f], true)
	var sub: String = "%s %s, cost %d" % [FAC_N[c.f], String(c.t), int(c.c)]
	if u != null: sub = "%s   %d power, %d/%d health" % [FAC_N[c.f], int(u.atk), int(u.hp), int(u.maxhp)]
	elif c.t == "unit": sub += "   %d/%d" % [int(c.a), int(c.h)]
	_txt(sub, INFO.position + Vector2(16, 44), 350, 15, MUTED)
	var y2 := 72.0 + INFO.position.y
	if String(c.x) != "": y2 = _wrap(String(c.x), Vector2(INFO.position.x + 16, y2), 350, 17, INK) + 6
	var kws: Array = u.kw if u != null else c.get("kw", [])
	for k in kws:
		if KW_T.has(k):
			_txt(KW_N[k], Vector2(INFO.position.x + 16, y2), 340, 15, BRASS)
			y2 = _wrap(KW_T[k], Vector2(INFO.position.x + 16, y2 + 18), 350, 14, MUTED) + 4
	if u != null and u.hold: _wrap("Held back from this Attack. Tap it again to send it.", Vector2(INFO.position.x + 16, y2 + 4), 350, 14, BRASS)

func _draw_buttons() -> void:
	_button("leave", "Leave", true)
	if mode == "open":
		_button("keep", "Keep hand", true, true); _button("mull", "Redraw", true)
	elif mode == "done":
		_button("again", "Play again", true, true); _button("back", "Back to the valley", true)
	else:
		var my := turn == 0 and not busy
		_button("attack", "Attack", my and not attacked and attackers(0) > 0, true)
		_button("end", "End turn", my, attacked or attackers(0) == 0)

# ------------------------------------------------------------------ screenshots
func _shot(name: String) -> void:
	Inp.rb = -1   # screenshots never need the first-launch controller card
	opp_id = "brann"; opp_name = String(G.NPCS[opp_id].n)
	rng.seed = 7
	fast = true
	start_game("grove")
	on_opening(false)
	# a few turns of both sides so the board is busy
	for t in 4:
		var m := best_move(0)
		while m.has("i"):
			await do_play(0, int(m.i), m.tg)
			m = best_move(0)
		await combat(0)
		attacked = true
		await run_ai()
		if over != "": break
	busy = false; fast = false
	if name == "pick": mode = "pick"
	if name == "hand" and p[0].hand.size() > 0: sel = 0; inspect = {"hand": 0}
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shot_cards_%s.png" % name)
	get_tree().quit()

# ------------------------------------------------------------------ tests
var passes := 0
func check(n: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + n)

func put(s: int, l: int, id: String) -> Dictionary:
	p[s].lanes[l] = new_unit(id)
	return p[s].lanes[l]

func blank() -> void:
	p = [mk_player("ember"), mk_player("grove")]
	p[0].hand = []; p[1].hand = []
	over = ""; mode = "play"; turn = 0; attacked = false

func selftest() -> void:
	fast = true
	rng.seed = 3
	check("all 87 cards loaded", C.size() == 87)
	var ok_art := true
	for id in C:
		if Art.tex("cards/%s.png" % id) == null: ok_art = false; print("  no art: " + id)
	check("every card has its picture", ok_art)
	for f in FACS: check("%s deck is 30 cards" % f, build_deck(f).size() == 30)
	var every_fx := true
	for id in C:
		var c: Dictionary = C[id]
		for key in ["arrive", "fall", "cast"]:
			if c.has(key) and not String(c[key][0]) in ["hit", "siphon", "atk_all", "dmg_enemies", "dmg_across", "freeze_across", "ramp_draw", "buff", "heal_draw", "sac_draw", "destroy", "bounce", "draw", "heal_all", "heal_hero", "heal_units", "power_ready", "salvage", "salvage_draw", "critters", "summon_adj", "summon_here", "dmg_hero"]: every_fx = false; print("  unknown effect " + id)
	check("every card effect is one the table knows", every_fx)
	# combat basics
	blank()
	var a := put(0, 0, "boar"); a.ready = true
	var b := put(1, 0, "thornling")
	await combat(0); await settle()
	check("units trade damage across a lane", b.hp == 0 and a.hp == 2)
	blank()
	a = put(0, 1, "boar"); a.ready = true
	await combat(0)
	check("an empty lane lets the attacker hit the hero", p[1].life == LIFE - 3)
	blank()
	a = put(0, 1, "boar"); a.ready = true
	var g := put(1, 0, "thornling")
	await combat(0)
	check("Guard steps in for an empty lane next to it", p[1].life == LIFE and g.hp == 0)
	blank()
	a = put(0, 0, "moth"); a.ready = true
	put(1, 0, "boar")
	await combat(0)
	check("Flying goes over a unit without Reach", p[1].life == LIFE - 2)
	blank()
	a = put(0, 0, "moth"); a.ready = true
	var rch := put(1, 0, "archer")
	await combat(0); await settle()
	check("Reach blocks a flyer", p[1].life == LIFE and rch.hp == 0)
	blank()
	a = put(0, 0, "boar"); a.ready = true
	var ar := put(1, 0, "fg_dwarf")
	await combat(0)
	check("Armor takes 1 less damage", ar.hp == 0 and p[0].lanes[0].hp == 1)
	blank()
	a = put(0, 0, "boar"); a.ready = true
	var sh := put(1, 0, "dawn_hound")
	await combat(0)
	check("Shield ignores the first hit", sh.hp == 2 and not sh.shield)
	blank()
	p[0].life = 10
	a = put(0, 2, "leech"); a.ready = true
	await combat(0)
	check("Drain heals your hero", p[0].life == 12 and p[1].life == LIFE - 2)
	blank()
	a = put(0, 0, "boar"); a.ready = false
	await combat(0)
	check("a unit that just arrived doesn't attack", p[1].life == LIFE)
	blank()
	a = put(0, 0, "boar"); a.ready = true; a.hold = true
	await combat(0)
	check("a held unit stays back", p[1].life == LIFE)
	# playing cards
	blank()
	p[0].energy = 10; p[0].hand = ["witch"]
	var e := put(1, 2, "boar")
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 2})
	check("Pyre Knight burns the unit across on arrival", e.hp == 1 and p[0].energy == 7)
	blank()
	p[0].energy = 10; p[0].hand = ["inferno"]
	put(1, 0, "boar"); put(1, 1, "thornling")
	await do_play(0, 0, {"kind": "none"})
	check("Inferno clears units with 3 health or less", p[1].lanes[0] == null and p[1].lanes[1] == null)
	blank()
	p[0].energy = 10; p[0].hand = ["packleader"]
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 1})
	check("Warband Captain brings a Squire either side", p[0].lanes[0] != null and p[0].lanes[2] != null and p[0].lanes[0].id == "wolf")
	blank()
	p[0].energy = 10; p[0].hand = ["colossus"]
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 3})
	destroy(0, 3); await settle()
	check("Bone Archon leaves a Headsman behind when it falls", p[0].lanes[3] != null and p[0].lanes[3].id == "skeleton")
	blank()
	p[0].energy = 10; p[0].hand = ["sg_smokewalker"]
	put(1, 1, "stag")
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 1})
	check("Shadowstep sends the unit across back to hand", p[1].lanes[1] == null and "stag" in p[1].hand)
	blank()
	p[0].energy = 10; p[0].hand = ["an_bear"]
	put(0, 0, "an_rabbit"); put(0, 1, "dn_raptor")
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 2})
	check("Kin grows with each Burrowkin friend", p[0].lanes[2].atk == 5 and p[0].lanes[2].hp == 7)
	blank()
	p[0].energy = 10; p[0].hand = ["axe"]
	a = put(0, 0, "boar")
	await do_play(0, 0, {"kind": "unit", "side": 0, "lane": 0})
	check("Warlord's Axe gives +3/+1 and readies the unit", a.atk == 6 and a.hp == 4 and a.ready)
	blank()
	p[0].energy = 10; p[0].hand = ["tb_riptide"]
	put(1, 0, "stag")
	check("Vanishing Step needs an enemy unit", valid_targets(0, "tb_riptide").size() == 1)
	p[0].hand = ["firebrand"]
	check("Firebrand can aim at the hero", valid_targets(0, "firebrand").size() == 2)
	# turn flow
	blank()
	p[0].max_e = 9
	start_turn(0); start_turn(0)
	check("energy stops at 10", p[0].max_e == 10 and p[0].energy == 10)
	blank()
	a = put(0, 0, "dawn_acolyte"); a.hp = 1
	start_turn(0)
	check("Renew heals 2 at the start of your turn", a.hp == 3)
	blank()
	p[0].deck = []
	draw_cards(0, 1)
	check("drawing from an empty deck loses", check_win() and over == "loss")
	# whole games: the villager AI plays both sides to the end, many times, without getting stuck
	var finished := 0
	var longest := 0
	var wins := {"win": 0, "loss": 0, "draw": 0}
	for gseed in 60:
		rng.seed = 100 + gseed
		var f1: String = FACS[gseed % 5]
		var f2: String = FACS[(gseed / 5) % 5]
		p = [mk_player(f1), mk_player(f2)]
		over = ""; round_n = 0; first = gseed % 2
		p[1 - first].second = true
		draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
		mode = "play"
		var s := first
		for t in 80:
			start_turn(s)
			for k in 12:
				var m := best_move(s)
				if not m.has("i"): break
				await do_play(s, int(m.i), m.tg)
				if over != "": break
			if over != "": break
			for l in LANES:
				var u = p[s].lanes[l]
				if u != null and u.ready and ai_should_hold(s, l): u.hold = true
			await combat(s)
			for l in LANES:
				if p[s].lanes[l] != null: p[s].lanes[l].hold = false
			if over != "" or check_win(): break
			s = 1 - s
		if over != "": finished += 1; wins[over] += 1
		longest = maxi(longest, round_n)
	check("60 AI-vs-AI games all finish (%d won by side 0, %d lost, %d drawn)" % [wins.win, wins.loss, wins.draw], finished == 60)
	check("no game drags on past 40 rounds (longest %d)" % longest, longest <= 40)
	# rewards
	var gold0: int = int(G.s.gold)
	var m1: String = G.card_reward("brann", "win")
	var m2: String = G.card_reward("brann", "win")
	check("a win pays out once a day per villager", int(G.s.gold) == gold0 + G.CARD_PRIZE and m1.find("%dg" % G.CARD_PRIZE) >= 0 and m2.find("%dg" % G.CARD_PRIZE) < 0)
	check("every villager has a deck to play", G.CARD_RIVALS.size() >= 10)
