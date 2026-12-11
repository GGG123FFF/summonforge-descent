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
var DECKS := {}       # faction -> starter card ids (topped up to 30)
var POOLS := {}       # faction -> rare/epic/legendary card ids (you win these from villagers)
var POW := {}         # hero powers (pw_*)
const MAX_SPECIAL := 15
const POWERS := {"ember": ["pw_kindle", "pw_warcry", "pw_firestarter", "pw_bloodlust", "pw_spray", "pw_bounty", "pw_zap"], "grove": ["pw_overgrowth", "pw_frostbite", "pw_sprout", "pw_deeproots"],
	"dawn": ["pw_mend", "pw_ward", "pw_rally", "pw_blessing", "pw_reinforce", "pw_overclocked", "pw_tinker"], "gloom": ["pw_siphon", "pw_plague", "pw_raise", "pw_darkpact", "pw_undertow", "pw_insight"],
	"burrow": ["pw_warren", "pw_pack", "pw_forage", "pw_bond"]}
const RAR_COL := {"rare": Color("5fb2f5"), "epic": Color("b98af2"), "legendary": Color("f2a63c")}
const TRIBE_N := {"dragon": "Dragonkin", "samurai": "Samurai", "beast": "Beast", "undead": "Undead"}
var my_pw := ""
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
	for arg in a:
		if arg.begins_with("--powersim"):
			test_mode = true
			await powersim(arg.substr(11) if arg.length() > 11 else "", 1000)
			get_tree().quit(0); return
	var d: Dictionary = G.card_duel
	opp_id = String(d.get("opp", ""))
	opp_name = String(G.NPCS[opp_id].n) if G.NPCS.has(opp_id) else "The Rival"
	var cg: Dictionary = G.s.get("cg", {})
	my_f = String(cg.get("f", "ember"))
	if not my_f in FACS: my_f = "ember"
	my_pw = String(cg.get("pw", {}).get(my_f, POWERS[my_f][0]))
	for s in a:
		if s.begins_with("--shot"): _shot(s.substr(7) if s.length() > 7 else "board"); return

func _load_data() -> void:
	var f := FileAccess.open("res://art/cards/cards.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	C = d.cards; DECKS = d.decks; POOLS = d.pools; POW = d.powers

func rival_f() -> String:
	return String(G.CARD_RIVALS.get(opp_id, FACS[(FACS.find(my_f) + 1) % FACS.size()]))

# your specials go in once each (up to 15), and the starter cards fill the rest to 30, as in the web build
func build_deck(f: String, specials: Array = []) -> Array:
	var sp: Array = []
	for id in specials:
		if C.has(id) and not id in sp: sp.append(id)
	_shuffle(sp)
	sp = sp.slice(0, MAX_SPECIAL)
	var base: Array = DECKS[f]
	var out: Array = sp.duplicate()
	var per: int = (30 - sp.size()) / base.size()
	var extra: int = (30 - sp.size()) - per * base.size()
	var b2: Array = base.duplicate(); _shuffle(b2)
	for i in base.size():
		for k in per + (1 if b2.find(base[i]) < extra else 0): out.append(base[i])
	_shuffle(out)
	return out

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]; a[i] = a[j]; a[j] = t

func mk_player(f: String, specials: Array = [], pw: String = "") -> Dictionary:
	return {"f": f, "life": LIFE, "energy": 0, "max_e": 0, "deck": build_deck(f, specials), "hand": [], "lanes": [null, null, null, null], "grave": 0, "second": false, "bonus": false, "turns": 0, "decked": false,
		"pw": (pw if pw != "" else POWERS[f][0]), "pw_used": false, "pact": false, "bty": false}

func owned_specials(f: String) -> Array:
	var own: Dictionary = G.s.get("cg", {}).get("own", {})
	var out := []
	for id in POOLS.get(f, []):
		if own.has(id): out.append(id)
	return out

# a villager brings more of their good cards as you become friends: 4 at first, up to 15
func rival_specials(f: String) -> Array:
	var pool: Array = POOLS.get(f, []).duplicate()
	_shuffle(pool)
	var n: int = 4
	if opp_id != "" and G.NPCS.has(opp_id): n = clampi(4 + G.hearts(opp_id), 4, MAX_SPECIAL)
	return pool.slice(0, n)

func rival_pw(f: String) -> String:
	var opts: Array = POWERS[f]
	return opts[abs(hash(opp_id)) % opts.size()] if opp_id != "" else opts[0]

func start_game(f: String) -> void:
	my_f = f
	var rf := rival_f()
	if not POWERS[f].has(my_pw): my_pw = POWERS[f][0]
	p = [mk_player(f, owned_specials(f), my_pw), mk_player(rf, rival_specials(rf), rival_pw(rf))]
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
		"frozen": false, "chilled": false, "hold": false, "dying": 0.0, "lunge": 0.0, "lunge_to": Vector2.ZERO, "hurt": 0.0, "born": 0.4, "gear": [],
		"burn": false, "poison": false, "reborn": false}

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
	var u := new_unit(id)
	p[s].lanes[l] = u
	# always-on powers that shape a unit as it arrives
	if p[s].pw == "pw_deeproots" and has(u, "guard"): u.hp += 1; u.maxhp += 1
	if p[s].pw == "pw_bond" and has(u, "kin"): u.hp += 1; u.maxhp += 1

func bounce(s: int, l: int, by: int = -1) -> void:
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

func set_status(s: int, l: int, k: String) -> void:
	var u = p[s].lanes[l]
	if u == null or u.hp <= 0 or u[k]: return
	u[k] = true
	float_at(slot_c(s, l), "Burning" if k == "burn" else "Poisoned", Color("ec6a3f") if k == "burn" else Color("74bb63"))

# power with always-on bonuses (Bloodlust: Rush units hit 1 harder)
func atk_of(u, s: int) -> int:
	return int(u.atk) + (1 if p[s].pw == "pw_bloodlust" and has(u, "rush") else 0)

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
	if gid == "spareparts" and p[s].pw == "pw_overclocked": u.atk += 1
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
	pl.pw_used = false; pl.pact = false; pl.bty = false
	for l in LANES:
		var u = pl.lanes[l]
		if u == null or u.hp <= 0: continue
		if u.burn: u.burn = false; deal_unit(s, l, 2)
		if u.poison: deal_unit(s, l, 1)
		if u.hp > 0 and has(u, "renew") and u.hp < u.maxhp:
			var h: int = mini(2, u.maxhp - u.hp); u.hp += h; float_at(slot_c(s, l), "+%d" % h, HEAL)
	if pl.pw == "pw_blessing":
		var bl := -1
		for x in each_unit(s):
			var bu = pl.lanes[x]
			if bu.hp < bu.maxhp and (bl < 0 or bu.maxhp - bu.hp > pl.lanes[bl].maxhp - pl.lanes[bl].hp): bl = x
		if bl >= 0:
			var bh: int = mini(1, pl.lanes[bl].maxhp - pl.lanes[bl].hp); pl.lanes[bl].hp += bh; float_at(slot_c(s, bl), "+%d" % bh, HEAL)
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
		reward_msg = G.card_reward(opp_id, over)
		if over == "win": reward_msg += "\n" + win_card(String(p[1].f))
		G.save()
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
		for d in dead:
			var pl: Dictionary = p[d[0]]
			if pl.pw == "pw_darkpact" and not pl.pact:
				pl.pact = true; deal_hero(1 - d[0], 1)
			run_fx(d[0], d[1], C[d[2].id].get("fall", []), {}, d[2])

# card effects from cards.json: arrive / fall / cast are lists of ops, translated from the web build's code
func run_fx(s: int, l: int, ops: Array, tg: Dictionary, dead_u = null) -> void:
	for op in ops: run_op(s, l, op, tg, dead_u)

func tribe_of(u) -> String:
	return String(C[u.id].get("tribe", "")) if u != null else ""

func run_op(s: int, l: int, spec: Array, tg: Dictionary, dead_u = null) -> void:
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
		"dmg_enemies_across":
			for x in each_unit(o): deal_unit(o, x, int(spec[2]) if x == l else int(spec[1]))
		"dmg_across":
			if l >= 0 and p[o].lanes[l] != null: deal_unit(o, l, int(spec[1]))
		"dmg_toughest":
			var bl := -1
			for x in each_unit(o):
				if bl < 0 or p[o].lanes[x].hp > p[o].lanes[bl].hp: bl = x
			if bl >= 0: deal_unit(o, bl, int(spec[1]))
		"freeze_across": if l >= 0: freeze(o, l)
		"freeze_enemies":
			for x in each_unit(o): freeze(o, x)
		"status_across": if l >= 0: set_status(o, l, String(spec[1]))
		"status_enemies":
			for x in each_unit(o): set_status(o, x, String(spec[1]))
		"cure":
			for x in each_unit(s):
				var cu = p[s].lanes[x]
				if cu.burn or cu.poison: cu.burn = false; cu.poison = false; float_at(slot_c(s, x), "Cured", HEAL)
		"ramp_draw":
			if p[s].max_e < 10: p[s].max_e += 1; float_at(hero_c(s), "+1 max energy", BRASS)
			draw_cards(s, 1)
		"max_energy":
			if p[s].max_e < 10: p[s].max_e += 1; float_at(hero_c(s), "+1 max energy", BRASS)
		"buff":
			var u = p[int(tg.side)].lanes[int(tg.lane)]
			if u != null: u.atk += int(spec[1]); u.hp += int(spec[2]); u.maxhp += int(spec[2]); float_at(slot_c(int(tg.side), int(tg.lane)), "+%d/+%d" % [int(spec[1]), int(spec[2])], BRASS)
		"buff_others":
			for x in each_unit(s):
				if x == l: continue
				var bu = p[s].lanes[x]
				bu.atk += int(spec[1]); bu.hp += int(spec[2]); bu.maxhp += int(spec[2]); float_at(slot_c(s, x), "+%d/+%d" % [int(spec[1]), int(spec[2])], BRASS)
		"buff_burrow_others":
			for x in each_unit(s):
				var wu = p[s].lanes[x]
				if x == l or C[wu.id].f != "burrow": continue
				wu.atk += int(spec[1]); wu.hp += int(spec[2]); wu.maxhp += int(spec[2]); float_at(slot_c(s, x), "+%d/+%d" % [int(spec[1]), int(spec[2])], BRASS)
		"buff_kw":
			for x in each_unit(s):
				var ku = p[s].lanes[x]
				if not has(ku, String(spec[1])): continue
				ku.atk += int(spec[2]); ku.hp += int(spec[3]); ku.maxhp += int(spec[3])
				if String(spec[4]) == "shield": ku.shield = true
				float_at(slot_c(s, x), "+%d/+%d" % [int(spec[2]), int(spec[3])], BRASS)
		"tribe_buff":
			for x in each_unit(s):
				var tu = p[s].lanes[x]
				if tribe_of(tu) != String(spec[1]): continue
				tu.atk += int(spec[2]); tu.hp += int(spec[3]); tu.maxhp += int(spec[3])
				match String(spec[4]):
					"ready": tu.ready = true; tu.frozen = false
					"shield": tu.shield = true
					"drain": if not "drain" in tu.kw: tu.kw.append("drain")
				float_at(slot_c(s, x), "+%d/+%d" % [int(spec[2]), int(spec[3])], BRASS)
		"kw_others":
			var k: String = String(spec[1])
			for x in each_unit(s):
				var gu = p[s].lanes[x]
				if x == l or k in gu.kw: continue
				gu.kw.append(k)
				if k == "shield": gu.shield = true
				float_at(slot_c(s, x), KW_N.get(k, k), BRASS)
		"ready_others":
			for x in each_unit(s):
				if x != l: p[s].lanes[x].ready = true
		"heal_draw": heal_hero(s, int(spec[1])); draw_cards(s, int(spec[2]))
		"sac_draw": destroy(int(tg.side), int(tg.lane)); draw_cards(s, int(spec[1]))
		"destroy": destroy(int(tg.side), int(tg.lane))
		"destroy_across": if l >= 0 and p[o].lanes[l] != null: destroy(o, l)
		"destroy_across_hp_le":
			if l >= 0 and p[o].lanes[l] != null and int(p[o].lanes[l].hp) <= int(spec[1]): destroy(o, l)
		"destroy_best_atk_le":
			var dl := -1
			for x in each_unit(o):
				if int(p[o].lanes[x].atk) <= int(spec[1]) and (dl < 0 or unit_val(p[o].lanes[x]) > unit_val(p[o].lanes[dl])): dl = x
			if dl >= 0: destroy(o, dl)
		"bounce": bounce(int(tg.side), int(tg.lane), s)
		"bounce_best":
			var bb := -1
			for x in each_unit(o):
				if bb < 0 or unit_val(p[o].lanes[x]) > unit_val(p[o].lanes[bb]): bb = x
			if bb >= 0: bounce(o, bb, s)
		"bounce_enemies_atk_le":
			for x in each_unit(o):
				if int(p[o].lanes[x].atk) <= int(spec[1]): bounce(o, x, s)
		"repair":
			var ru = p[int(tg.side)].lanes[int(tg.lane)]
			if ru != null:
				ru.hp = ru.maxhp
				if not "armor" in ru.kw: ru.kw.append("armor")
				float_at(slot_c(int(tg.side), int(tg.lane)), "Repaired, Armor", HEAL)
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
		"summon_adj_one":
			for x in [l - 1, l + 1]:
				if x >= 0 and x < LANES and p[s].lanes[x] == null: summon(s, x, String(spec[1])); break
		"summon_here": if l >= 0: summon(s, l, String(spec[1]))
		"reborn":
			# the Phoenix rises once from its own ashes
			if dead_u != null and not dead_u.reborn and l >= 0 and p[s].lanes[l] == null:
				summon(s, l, String(dead_u.id))
				var nu = p[s].lanes[l]
				if nu != null: nu.reborn = true; float_at(slot_c(s, l), "Reborn", HEAL)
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
		"friendlyAny":
			for l in each_unit(s): out.append({"kind": "unit", "side": s, "lane": l})
			out.append({"kind": "hero", "side": s})
		"myLane":
			for l in LANES:
				if p[s].lanes[l] == null: out.append({"kind": "lane", "side": s, "lane": l})
	return out

# ---- hero powers: once a turn, for energy; some are always on (pas)
func power_targets(s: int) -> Array:
	var pw: Dictionary = POW[p[s].pw]
	if int(pw.pas) == 1: return []
	var out := []
	var o := 1 - s
	match String(pw.tg):
		"none": out = [{"kind": "none"}]
		"enemyAny":
			for l in each_unit(o): out.append({"kind": "unit", "side": o, "lane": l})
			out.append({"kind": "hero", "side": o})
		"enemyUnit":
			for l in each_unit(o):
				if p[s].pw == "pw_undertow" and int(p[o].lanes[l].atk) > 2: continue
				out.append({"kind": "unit", "side": o, "lane": l})
		"friendlyUnit":
			for l in each_unit(s): out.append({"kind": "unit", "side": s, "lane": l})
		"friendlyAny":
			for l in each_unit(s): out.append({"kind": "unit", "side": s, "lane": l})
			out.append({"kind": "hero", "side": s})
		"myLane":
			for l in LANES:
				if p[s].lanes[l] == null: out.append({"kind": "lane", "side": s, "lane": l})
	return out

func can_power(s: int) -> bool:
	var pw: Dictionary = POW[p[s].pw]
	return int(pw.pas) == 0 and not p[s].pw_used and int(p[s].energy) >= int(pw.c) and not power_targets(s).is_empty()

func do_power(s: int, tg: Dictionary) -> void:
	busy = true
	var id: String = p[s].pw
	var pw: Dictionary = POW[id]
	p[s].energy -= int(pw.c); p[s].pw_used = true
	msg = "%s use%s %s" % [("You" if s == 0 else opp_name), ("" if s == 0 else "s"), pw.n]
	if s == 1: await wt(0.5)
	var u = null
	if tg.get("kind", "") == "unit": u = p[int(tg.side)].lanes[int(tg.lane)]
	match id:
		"pw_kindle": run_op(s, -1, ["hit", 2 if tg.kind == "hero" else 1], tg)
		"pw_zap": run_op(s, -1, ["hit", 2], tg)
		"pw_warcry":
			u.atk += 1
			if not u.chilled: u.ready = true
			float_at(slot_c(s, int(tg.lane)), "+1 power", BRASS)
		"pw_firestarter": set_status(int(tg.side), int(tg.lane), "burn")
		"pw_plague": set_status(int(tg.side), int(tg.lane), "poison")
		"pw_overgrowth": u.hp += 2; u.maxhp += 2; float_at(slot_c(s, int(tg.lane)), "+0/+2", BRASS)
		"pw_frostbite": freeze(int(tg.side), int(tg.lane))
		"pw_sprout": summon(s, int(tg.lane), "sapling")
		"pw_raise": summon(s, int(tg.lane), "thrall")
		"pw_warren":
			summon(s, int(tg.lane), "critter")
			var cu = p[s].lanes[int(tg.lane)]
			var kn := 0
			for x in each_unit(s):
				if x != int(tg.lane) and C[p[s].lanes[x].id].f == "burrow": kn += 1
			if cu != null and kn > 0: cu.atk += kn; cu.hp += kn; cu.maxhp += kn; float_at(slot_c(s, int(tg.lane)), "Kin +%d/+%d" % [kn, kn], BRASS)
		"pw_mend":
			if tg.kind == "hero": heal_hero(s, 2)
			else:
				var h: int = mini(3, int(u.maxhp) - int(u.hp)); u.hp += h; float_at(slot_c(s, int(tg.lane)), ("+%d" % h) if h > 0 else "Full health", HEAL)
		"pw_ward":
			u.shield = true
			if not "shield" in u.kw: u.kw.append("shield")
			float_at(slot_c(s, int(tg.lane)), "Shield", INK)
		"pw_reinforce":
			if not "armor" in u.kw: u.kw.append("armor")
			float_at(slot_c(s, int(tg.lane)), "Armor", INK)
		"pw_rally": run_op(s, -1, ["buff_others", 0, 1], {})
		"pw_tinker": salvage(s, 1)
		"pw_siphon": deal_hero(1 - s, 1); heal_hero(s, 1)
		"pw_undertow": bounce(int(tg.side), int(tg.lane), s)
		"pw_spray": deal_unit(int(tg.side), int(tg.lane), 1); freeze(int(tg.side), int(tg.lane))
		"pw_insight": heal_units(s, 1); heal_hero(s, 1)
		"pw_pack": u.atk += 1; u.hp += 1; u.maxhp += 1; float_at(slot_c(s, int(tg.lane)), "+1/+1", BRASS)
		"pw_forage":
			heal_hero(s, 2)
			if each_unit(s).size() >= 3: draw_cards(s, 1)
	await wt(0.35)
	await settle()
	if check_win(): return
	if s == 0: busy = false

# the villager's pick for its power: worth using, and where
func ai_power_target(s: int) -> Dictionary:
	if not can_power(s): return {}
	var ts := power_targets(s)
	var o := 1 - s
	var id: String = p[s].pw
	var best := {}
	var bv := 0.5
	for tg in ts:
		var v := 0.0
		var u = p[int(tg.side)].lanes[int(tg.lane)] if tg.get("kind", "") == "unit" else null
		match id:
			"pw_kindle", "pw_zap", "pw_spray":
				var dz: int = 2 if id == "pw_zap" else 1
				if u != null: v = (unit_val(u) * 0.5 + 3.0) if (int(u.hp) <= dz and not u.shield) else 1.0
				else: v = 20.0 if p[o].life <= 2 else 1.6
			"pw_firestarter", "pw_plague":
				v = (0.0 if (u.burn or u.poison) else 1.0 + unit_val(u) * 0.1)
			"pw_frostbite": v = (unit_val(u) * 0.15 + 1.0) if u.ready or int(u.atk) >= 3 else 0.6
			"pw_undertow": v = unit_val(u) * 0.2
			"pw_warcry": v = 2.0 + float(u.atk) * 0.2 if not u.ready else 1.0
			"pw_overgrowth", "pw_pack", "pw_ward", "pw_reinforce": v = 1.0 + unit_val(u) * 0.1
			"pw_insight":
				v = (1.0 if p[s].life < LIFE else 0.0)
				for x in each_unit(s):
					if p[s].lanes[x].hp < p[s].lanes[x].maxhp: v += 0.8
			"pw_mend":
				if u != null: v = float(mini(3, int(u.maxhp) - int(u.hp)))
				else: v = 1.5 if p[s].life < LIFE else 0.0
			_: v = 1.5
		if v > bv: bv = v; best = tg
	return best

func playable_any(s: int) -> bool:
	for i in p[s].hand.size():
		if playable(s, i): return true
	return false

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
		var aa := atk_of(a, s)
		if t.kind == "hero":
			deal_hero(o, aa)
			if has(a, "drain"): heal_hero(s, aa)
			msg = "%s hits %s for %d" % [an, ("you" if o == 0 else opp_name), aa]
		else:
			var b = p[o].lanes[int(t.lane)]
			var d1 := deal_unit(o, int(t.lane), aa)
			var d2 := deal_unit(s, l, atk_of(b, o))
			if has(a, "drain") and d1 > 0: heal_hero(s, d1)
			if has(b, "drain") and d2 > 0: heal_hero(o, d2)
			if d1 > 0:
				if has(a, "burn"): set_status(o, int(t.lane), "burn")
				if has(a, "poison"): set_status(o, int(t.lane), "poison")
			if d2 > 0:
				if has(b, "burn"): set_status(s, l, "burn")
				if has(b, "poison"): set_status(s, l, "poison")
			# Bushido: the first enemy your units cut down in a fight each turn draws you a card
			if b.hp <= 0 and p[s].pw == "pw_bounty" and not p[s].bty:
				p[s].bty = true; draw_cards(s, 1); float_at(hero_c(s), "Bushido: +1 card", BRASS)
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

# what an effect is worth to side s right now (the villager's play choice)
func ops_value(s: int, l: int, ops: Array, tg: Dictionary) -> float:
	var o := 1 - s
	var v := 0.0
	var tu = null
	if tg.get("kind", "") == "unit": tu = p[int(tg.side)].lanes[int(tg.lane)]
	var across = p[o].lanes[l] if l >= 0 else null
	var empty := 0
	for x in LANES:
		if p[s].lanes[x] == null: empty += 1
	for op in ops:
		var k: String = String(op[0])
		match k:
			"hit", "siphon":
				var n: int = int(op[1])
				if tg.get("kind", "") == "hero": v += (20.0 if p[o].life <= n else 0.6 + n * 0.3)
				elif tu != null: v += (unit_val(tu) * 0.5 + 3.0) if (int(tu.hp) <= n and not tu.shield) else n * 0.3
				if k == "siphon": v += 0.8
			"dmg_enemies", "dmg_enemies_across":
				var n2: int = int(op[1])
				for x in each_unit(o):
					var e = p[o].lanes[x]
					var dmg: int = int(op[2]) if (k == "dmg_enemies_across" and x == l) else n2
					v += (unit_val(e) * 0.3 + 2.0) if (int(e.hp) <= dmg and not e.shield) else 0.4
				v -= 0.5
			"dmg_across":
				if across != null: v += (unit_val(across) * 0.5 + 3.0) if (int(across.hp) <= int(op[1]) and not across.shield) else int(op[1]) * 0.4
			"dmg_toughest": v += (2.0 if not each_unit(o).is_empty() else 0.0)
			"freeze_across": if across != null: v += 1.0 + float(across.atk) * 0.3
			"freeze_enemies": v += each_unit(o).size() * 1.2
			"status_across": if across != null and not across[String(op[1])]: v += 1.5
			"status_enemies":
				for x in each_unit(o):
					if not p[o].lanes[x][String(op[1])]: v += 1.2
			"cure":
				for x in each_unit(s):
					if p[s].lanes[x].burn or p[s].lanes[x].poison: v += 2.0
			"ramp_draw": v += (2.0 if p[s].max_e < 10 else 0.0) + 1.0
			"max_energy": v += (2.0 if p[s].max_e < 9 else 0.0)
			"buff", "power_ready": if tu != null: v += unit_val(tu) * 0.15 + 2.0
			"buff_others", "kw_others", "ready_others":
				for x in each_unit(s):
					if x != l: v += 1.3
			"buff_burrow_others":
				for x in each_unit(s):
					if x != l and C[p[s].lanes[x].id].f == "burrow": v += 1.5
			"buff_kw":
				for x in each_unit(s):
					if has(p[s].lanes[x], String(op[1])): v += 2.0
			"tribe_buff":
				for x in each_unit(s):
					if tribe_of(p[s].lanes[x]) == String(op[1]): v += 2.5
				v -= 1.0
			"heal_hero": v += minf(float(op[1]), float(LIFE + 5 - int(p[s].life))) * 0.3
			"heal_units":
				for x in each_unit(s):
					v += minf(float(op[1]), float(int(p[s].lanes[x].maxhp) - int(p[s].lanes[x].hp))) * 0.3
			"heal_draw", "heal_all": v += (2.5 if p[s].life < LIFE - 4 else 1.0) + 1.0
			"draw", "salvage_draw": v += (0.0 if p[s].hand.size() >= 7 else 1.4 * float(op[-1]))
			"salvage": v += 0.8 * float(op[1])
			"sac_draw": v += (2.0 if tu != null and int(tu.hp) <= 1 and p[s].hand.size() <= 2 else -10.0)
			"destroy": if tu != null: v += unit_val(tu) * 0.45 - 2.0
			"bounce": if tu != null: v += unit_val(tu) * 0.3 - 2.0
			"destroy_across": if across != null: v += unit_val(across) * 0.45
			"destroy_across_hp_le": if across != null and int(across.hp) <= int(op[1]): v += unit_val(across) * 0.45
			"destroy_best_atk_le", "bounce_best", "bounce_enemies_atk_le": v += (3.0 if not each_unit(o).is_empty() else 0.0)
			"repair": if tu != null: v += float(int(tu.maxhp) - int(tu.hp)) * 0.5 + 1.0
			"critters", "summon_adj", "summon_adj_one": v += minf(float(empty), 2.0) * 1.5
			"summon_here", "reborn": v += 1.5
			"dmg_hero": v += (20.0 if p[o].life <= int(op[1]) else float(op[1]) * 0.5)
			"atk_all": v += each_unit(s).size() * 1.5 - 1.0
	return v

func lane_score(s: int, id: String, l: int) -> float:
	var c: Dictionary = C[id]
	var o := 1 - s
	var across = p[o].lanes[l]
	var sc := 1.0
	if across == null:
		sc += 3.0
		if "guard" in c.get("kw", []): sc += 1.0
	else:
		var a := int(c.a); var h := int(c.h)
		if a >= int(across.hp): sc += 4.0 + unit_val(across) * 0.2
		if h > int(across.atk): sc += 2.0
		else: sc -= 2.0
	sc += ops_value(s, l, c.get("arrive", []), {})
	if "undertow" in c.get("kw", []) and across != null: sc += 3.0 + unit_val(across) * 0.15
	return sc + rng.randf() * 0.3

func best_move(s: int) -> Dictionary:
	var best := {"score": 0.5}
	for i in p[s].hand.size():
		if not playable(s, i): continue
		var id: String = p[s].hand[i]
		var c: Dictionary = C[id]
		for tg in valid_targets(s, id):
			var sc := float(c.c) * 1.5
			if c.t == "unit":
				sc += lane_score(s, id, int(tg.lane))
			elif c.t == "gear":
				var u = p[s].lanes[int(tg.lane)]
				sc += unit_val(u) * 0.2 + (3.0 if u.ready or int(c.eq.get("ready", 0)) == 1 else 1.0)
			else:
				sc += ops_value(s, -1, c.get("cast", []), tg)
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
	await settle()
	if check_win(): return
	await wt(0.4)
	for k in 12:
		var m := best_move(1)
		if not m.has("i"): break
		await do_play(1, int(m.i), m.tg)
		if over != "": return
	var ptg := ai_power_target(1)
	if not ptg.is_empty():
		await do_power(1, ptg)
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
	await settle()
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
	if sel != -1: sel = -1; return
	if not inspect.is_empty(): inspect = {}; return
	if mode == "pick" or mode == "done": leave(); return

func activate(h: Dictionary) -> void:
	var a: String = h.act
	match a:
		"pick":
			if my_f == String(h.arg): start_game(my_f); _save_pick()
			else:
				my_f = String(h.arg)
				my_pw = String(G.s.get("cg", {}).get("pw", {}).get(my_f, POWERS[my_f][0]))
		"play": start_game(my_f); _save_pick()
		"cyclepw":
			var opts: Array = POWERS[my_f]
			my_pw = opts[(opts.find(my_pw) + 1) % opts.size()]
		"power":
			inspect = {"pw": 0}
			if busy or turn != 0 or mode != "play" or not can_power(0): return
			if sel == -2: sel = -1; return
			var pts := power_targets(0)
			if pts.size() == 1 and pts[0].kind == "none": do_power(0, pts[0])
			else: sel = -2
		"keep": on_opening(false)
		"mull": on_opening(true)
		"leave": leave()
		"again": mode = "pick"; reward_msg = ""
		"back": leave()
		"attack": on_attack()
		"rpower": inspect = {"pw": 1}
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
			if sel != -1 and not tg.is_empty() and not busy and turn == 0 and mode == "play":
				var i2 := sel; sel = -1; inspect = {}
				if i2 == -2: do_power(0, tg)
				else: do_play(0, i2, tg)
				return
			if a == "slot":
				var s: int = int(h.arg[0]); var l: int = int(h.arg[1])
				var u = p[s].lanes[l]
				if u != null:
					inspect = {"side": s, "lane": l}
					# tap your own ready unit to hold it back from this Attack
					if s == 0 and sel < 0 and u.ready and not busy and turn == 0 and not attacked and mode == "play": u.hold = not u.hold

func target_for(h: Dictionary) -> Dictionary:
	var ts: Array = []
	if sel == -2:
		if not can_power(0): return {}
		ts = power_targets(0)
	elif sel < 0 or sel >= p[0].hand.size() or not playable(0, sel): return {}
	else: ts = valid_targets(0, p[0].hand[sel])
	for tg in ts:
		if h.act == "slot" and (tg.kind == "lane" or tg.kind == "unit") and int(tg.side) == int(h.arg[0]) and int(tg.lane) == int(h.arg[1]): return tg
		if h.act == "hero" and tg.kind == "hero" and int(tg.side) == int(h.arg): return tg
	return {}

# a win takes one of the villager's cards: mostly rares, sometimes better, and new to you where possible
func win_card(f: String) -> String:
	var cg: Dictionary = G.s.get("cg", {})
	if not cg.has("own"): cg["own"] = {}
	G.s["cg"] = cg
	var x := rng.randf()
	var want: String = "rare" if x < 0.70 else ("epic" if x < 0.95 else "legendary")
	var fresh := []
	var any_new := []
	for id in POOLS[f]:
		if cg.own.has(id): continue
		any_new.append(id)
		if String(C[id].r) == want: fresh.append(id)
	var pick: String = ""
	if not fresh.is_empty(): pick = fresh[rng.randi_range(0, fresh.size() - 1)]
	elif not any_new.is_empty(): pick = any_new[rng.randi_range(0, any_new.size() - 1)]
	if pick == "":
		G.s.gold = int(G.s.gold) + 25
		return "You already own every %s card, so they pay 25g instead." % FAC_N[f]
	cg.own[pick] = 1
	last_prize = pick
	return "New card for your %s deck: %s (%s)." % [FAC_N[f], C[pick].n, String(C[pick].r)]

var last_prize := ""

func _save_pick() -> void:
	var cg: Dictionary = G.s.get("cg", {})
	cg["f"] = my_f
	var pws: Dictionary = cg.get("pw", {})
	pws[my_f] = my_pw
	cg["pw"] = pws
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
	_txt("Summonforge", Vector2(60, 26), 600, 52, BRASS, true)
	_txt("A hand of cards with %s. They play %s." % [opp_name, FAC_N[rival_f()]], Vector2(62, 92), 900, 22, INK)
	_txt("Choose your deck and your hero power.", Vector2(62, 122), 900, 18, MUTED)
	for i in FACS.size():
		var f: String = FACS[i]
		var r := Rect2(60 + i * 236, 160, 220, 300)
		Art.panel(self, r, 0.9, f == my_f)
		if f == my_f: draw_rect(r.grow(3), FAC_COL[f], false, 3.0)
		draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(200, 160)), Color(FAC_COL[f], 0.14))
		_draw_sprite(FAC_ICON[f], Rect2(r.position + Vector2(20, 16), Vector2(180, 150)), false, 0.0, 0)
		_txt(FAC_N[f], r.position + Vector2(0, 176), 220, 32, FAC_COL[f], true, HORIZONTAL_ALIGNMENT_CENTER)
		_wrap(FAC_TAG[f], r.position + Vector2(18, 218), 184, 16, INK, 2)
		_txt("Your cards  %d / %d" % [owned_specials(f).size(), POOLS[f].size()], r.position + Vector2(0, 266), 220, 15, BRASS, false, HORIZONTAL_ALIGNMENT_CENTER)
		_hot(r, "pick", f)
	# hero power for the chosen deck
	if not POWERS[my_f].has(my_pw): my_pw = POWERS[my_f][0]
	var pw: Dictionary = POW[my_pw]
	var pr := Rect2(60, 478, 760, 78)
	Art.panel(self, pr, 0.85, false)
	_txt("Hero power", pr.position + Vector2(16, 6), 200, 15, MUTED)
	_txt("%s%s" % [pw.n, ("" if int(pw.pas) == 1 else "   (%d energy)" % int(pw.c))], pr.position + Vector2(16, 24), 360, 22, FAC_COL[my_f], true)
	_wrap(String(pw.x), pr.position + Vector2(16, 52), 540, 15, INK, 1)
	var cr := Rect2(pr.end.x - 190, pr.position.y + 18, 174, 42)
	Art.button(self, cr, false); _txt("Change power", cr.position + Vector2(0, 9), cr.size.x, 19, INK, false, HORIZONTAL_ALIGNMENT_CENTER); _hot(cr, "cyclepw")
	var plr := Rect2(850, 478, 210, 78)
	Art.button(self, plr, true); _txt("Play", plr.position + Vector2(0, 20), plr.size.x, 28, Color("1d1607"), true, HORIZONTAL_ALIGNMENT_CENTER); _hot(plr, "play")
	var lr := Rect2(1080, 478, 160, 78)
	Art.button(self, lr, false); _txt("Leave", lr.position + Vector2(0, 24), lr.size.x, 20, INK, false, HORIZONTAL_ALIGNMENT_CENTER); _hot(lr, "leave")
	_wrap("Put units in your four lanes, then Attack. Each unit hits the one across from it, or the hero if the lane is empty. Bring %s from 20 life to 0. Beat a villager and you win one of their cards for your deck." % opp_name, Vector2(62, 580), 1150, 17, MUTED, 3)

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
	_txt("Hand %d   Deck %d" % [pl.hand.size(), pl.deck.size()], r.position + Vector2(500, 16), 140, 15, MUTED)
	var pw: Dictionary = POW[pl.pw]
	var br := Rect2(r.position.x + 640, r.position.y + 7, 166, 38)
	var on: bool = s == 0 and turn == 0 and not busy and mode == "play" and can_power(0)
	Art.button(self, br, on and sel == -2)
	var lab: String = "%s %s" % [pw.n, ("(always on)" if int(pw.pas) == 1 else "(%d)" % int(pw.c))]
	var used: bool = pl.pw_used or int(pw.pas) == 1
	_txt(lab, br.position + Vector2(0, 9), br.size.x, 15, (BRASS if on else (Color(INK, 0.5) if used else INK)), false, HORIZONTAL_ALIGNMENT_CENTER)
	if s == 0: _hot(br, "power")
	else: _hot(br, "rpower")
	if s == 1: _hot(Rect2(r.position, Vector2(630, r.size.y)), "hero", 1)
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
	if C[u.id].has("r"): draw_rect(Rect2(rr.end.x - 12, rr.position.y + 4, 8, 8), RAR_COL[String(C[u.id].r)])
	var sy: float = rr.position.y + 22
	for st in [["burn", "Burning", Color("ec6a3f")], ["poison", "Poison", Color("74bb63")]]:
		if u[st[0]]:
			draw_rect(Rect2(rr.position.x + 4, sy, 58, 15), Color(st[2], 0.85))
			_txt(st[1], Vector2(rr.position.x + 4, sy - 1), 58, 11, PANEL, false, HORIZONTAL_ALIGNMENT_CENTER)
			sy += 17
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
	var edge: Color = RAR_COL[String(c.r)] if c.has("r") else col
	draw_rect(r, (BRASS if selected else (edge if bright else edge.darkened(0.45))), false, 3.0 if selected or c.has("r") else 2.0)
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
		var yy := _wrap(reward_msg if reward_msg != "" else msg, INFO.position + Vector2(16, 76), 350, 17, INK)
		if over == "win" and last_prize != "": _draw_card(last_prize, Rect2(INFO.position.x + 120, yy + 10, 150, 279) if yy < 250 else Rect2(INFO.position.x + 140, yy + 6, 110, 205), true)
		return
	if inspect.has("pw"):
		var ps: int = int(inspect.pw)
		var pw: Dictionary = POW[p[ps].pw]
		_txt(String(pw.n), INFO.position + Vector2(16, 10), 350, 26, FAC_COL[p[ps].f], true)
		_txt("%s hero power%s" % [("Your" if ps == 0 else opp_name + "'s"), ("" if int(pw.pas) == 1 else ", %d energy, once a turn" % int(pw.c))], INFO.position + Vector2(16, 44), 350, 15, MUTED)
		_wrap(String(pw.x), INFO.position + Vector2(16, 72), 350, 17, INK)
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
	var sub: String = "%s%s %s, cost %d" % [(String(c.r).capitalize() + " " if c.has("r") else ""), FAC_N[c.f], String(c.t), int(c.c)]
	if String(c.get("tribe", "")) != "": sub += ", " + TRIBE_N[String(c.tribe)]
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
	if u != null and u.burn: y2 = _wrap("Burning: takes 2 damage at the start of its next turn.", Vector2(INFO.position.x + 16, y2 + 2), 350, 14, Color("ec6a3f"))
	if u != null and u.poison: y2 = _wrap("Poisoned: takes 1 damage at the start of each of its turns.", Vector2(INFO.position.x + 16, y2 + 2), 350, 14, Color("74bb63"))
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
	var own := {}
	for id in POOLS["grove"].slice(0, 30): own[id] = 1
	G.s["cg"] = {"own": own}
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

# ------------------------------------------------------------------ balance tool (dev only)
# --powersim=<faction>: each of that faction's powers against no power at all, in mirror matches,
# both sides using the villager AI and 10 random specials. Prints the win rate the power adds.
func sim_game(f: String, pw_a: String, pw_b: String, gseed: int) -> String:
	rng.seed = 5000 + gseed
	var sp1: Array = POOLS[f].duplicate(); _shuffle(sp1)
	var sp2: Array = POOLS[f].duplicate(); _shuffle(sp2)
	p = [mk_player(f, sp1.slice(0, 10), pw_a), mk_player(f, sp2.slice(0, 10), pw_b)]
	over = ""; round_n = 0; first = gseed % 2
	p[1 - first].second = true
	draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
	mode = "play"
	var s := first
	for t in 80:
		start_turn(s)
		await settle()
		if check_win(): break
		for k in 12:
			var m := best_move(s)
			if not m.has("i"): break
			await do_play(s, int(m.i), m.tg)
			if over != "": break
		if over != "": break
		var ptg := ai_power_target(s)
		if not ptg.is_empty(): await do_power(s, ptg)
		if over != "": break
		for l in LANES:
			var u = p[s].lanes[l]
			if u != null and u.ready and ai_should_hold(s, l): u.hold = true
		await combat(s)
		for l in LANES:
			if p[s].lanes[l] != null: p[s].lanes[l].hold = false
		if over != "" or check_win(): break
		s = 1 - s
	return over

var decked_losses := 0
func powersim(only: String, n: int) -> void:
	fast = true
	POW["pw_none"] = {"n": "None", "f": "", "c": 99, "tg": "none", "x": "", "pas": 1}
	var all := {}
	for f in FACS:
		if only != "" and f != only: continue
		all["pw_none@" + f] = f
		for pw in POWERS[f]: all[pw] = f
	if only == "" or only == "extra":
		for pw in ["pw_insight", "pw_tinker", "pw_spray"]: all[pw + "@x"] = ("ember" if pw != "pw_spray" else "gloom")
	for key in all:
		var pw: String = String(key).split("@")[0]
		var f: String = all[key]
		var w := 0
		for g in n:
			var r := await sim_game(f, pw, "pw_none", g)
			if r == "loss" and p[0].decked: decked_losses += 1
			if r == "win": w += 1
			elif r == "draw": w += 0
		print("SIM %s %s %.1f%%   decked-out losses %d" % [f, pw, 100.0 * w / n, decked_losses])
		decked_losses = 0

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
	check("all 528 cards loaded (5 starter decks, 438 specials, tokens)", C.size() == 528)
	var npool := 0
	for f in FACS: npool += POOLS[f].size()
	check("438 specials to win from the villagers", npool == 438)
	check("28 hero powers", POW.size() == 28)
	var ok_art := true
	for id in C:
		if Art.tex("cards/%s.png" % id) == null: ok_art = false; print("  no art: " + id)
	check("every card has its picture", ok_art)
	for f in FACS: check("%s deck is 30 cards" % f, build_deck(f).size() == 30)
	var every_fx := true
	var known: Array = ["hit", "siphon", "atk_all", "dmg_enemies", "dmg_enemies_across", "dmg_across", "dmg_toughest", "freeze_across", "freeze_enemies", "status_across", "status_enemies", "cure", "ramp_draw", "max_energy", "buff", "buff_others", "buff_burrow_others", "buff_kw", "tribe_buff", "kw_others", "ready_others", "heal_draw", "sac_draw", "destroy", "destroy_across", "destroy_across_hp_le", "destroy_best_atk_le", "bounce", "bounce_best", "bounce_enemies_atk_le", "repair", "draw", "heal_all", "heal_hero", "heal_units", "power_ready", "salvage", "salvage_draw", "critters", "summon_adj", "summon_adj_one", "summon_here", "reborn", "dmg_hero"]
	for id in C:
		var c: Dictionary = C[id]
		for key in ["arrive", "fall", "cast"]:
			if not c.has(key): continue
			for op in c[key]:
				if not String(op[0]) in known: every_fx = false; print("  unknown effect %s in %s" % [String(op[0]), id])
				if String(op[0]).begins_with("summon") and not C.has(String(op[-1])): every_fx = false; print("  summons a missing card: " + id)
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
	# stage 2: statuses, keywords, tribes, rebirth, powers, specials
	blank()
	a = put(0, 0, "boar"); a.burn = true
	start_turn(0)
	check("Burning deals 2 at the start of its turn, once", a.hp == 1 and not a.burn)
	blank()
	a = put(0, 0, "an_bear"); a.poison = true
	start_turn(0); start_turn(0)
	check("Poison deals 1 every turn", a.hp == int(C.an_bear.h) - 2 and a.poison)
	var burner := ""
	for id in C:
		if C[id].t == "unit" and "burn" in C[id].get("kw", []) and int(C[id].a) >= 1: burner = id; break
	blank()
	a = put(0, 0, burner); a.ready = true
	b = put(1, 0, "an_bear")
	await combat(0)
	check("a Burn unit sets what it hits Burning (%s)" % C[burner].n, b.burn)
	blank()
	p[0].energy = 10; p[0].hand = ["wildfire"]
	put(1, 0, "an_bear"); put(1, 2, "stag")
	await do_play(0, 0, {"kind": "none"})
	check("Wildfire: 1 damage and Burning on every enemy", p[1].lanes[0].burn and p[1].lanes[2].burn and p[1].lanes[0].hp == int(C.an_bear.h) - 1)
	blank()
	put(0, 0, "phoenix"); destroy(0, 0); await settle()
	check("the Phoenix rises once", p[0].lanes[0] != null and p[0].lanes[0].reborn)
	destroy(0, 0); await settle()
	check("and stays down the second time", p[0].lanes[0] == null)
	blank()
	p[0].energy = 10; p[0].hand = ["tb_callwild"]
	var bst := put(0, 0, "an_bear"); var nb := put(0, 1, "dawn_paladin")
	await do_play(0, 0, {"kind": "none"})
	check("Call of the Wild only lifts Beasts", bst.atk > int(C.an_bear.a) and nb.atk == int(C.dawn_paladin.a) and bst.ready)
	blank()
	p[0].energy = 10; p[0].hand = ["c_shogun"]
	var o1 := put(0, 0, "boar"); var o2 := put(0, 2, "thornling")
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 1})
	check("a lord's Arrive buffs the others but not itself", o1.atk > int(C.boar.a) and o2.atk > int(C.thornling.a) and p[0].lanes[1].atk == int(C.c_shogun.a))
	blank()
	p[0].energy = 10; p[0].hand = ["lg_demon"]
	put(1, 3, "stag")
	await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 3})
	check("an Arrive that destroys the unit across", p[1].lanes[3] == null)
	blank()
	p[0].pw = "pw_kindle"; p[0].energy = 2
	check("Kindle can aim at the enemy hero", can_power(0))
	await do_power(0, {"kind": "hero", "side": 1})
	check("Kindle: 2 damage to the hero for 2 energy, once a turn", p[1].life == LIFE - 2 and p[0].energy == 0 and not can_power(0))
	blank()
	p[0].pw = "pw_bloodlust"
	a = put(0, 1, "c_ronin") if C.c_ronin.get("kw", []).has("rush") else put(0, 1, "hound")
	a.ready = true
	var base_atk: int = int(a.atk)
	await combat(0)
	check("Bloodlust: Rush units hit 1 harder", p[1].life == LIFE - base_atk - (1 if has(a, "rush") else 0))
	check("an always-on power can't be used", not can_power(0))
	blank()
	p[0].pw = "pw_deeproots"
	summon(0, 0, "thornling")
	check("Deep Roots: Guard units arrive with +0/+1", p[0].lanes[0].hp == int(C.thornling.h) + 1)
	blank()
	p[0].pw = "pw_darkpact"; p[0].deck = ["boar", "boar"]
	put(0, 0, "boar"); put(0, 1, "boar")
	destroy(0, 0); destroy(0, 1); await settle()
	check("Dark Pact: the first fall each turn hits the enemy hero for 1, and draws nothing", p[1].life == LIFE - 1 and p[0].hand.is_empty())
	blank()
	p[0].pw = "pw_bounty"; p[0].deck = ["boar", "boar"]
	a = put(0, 0, "an_bear"); a.ready = true; a.atk = 9
	put(1, 0, "boar"); var gg := put(1, 1, "boar"); gg.atk = 9
	var df := put(0, 1, "thornling")
	await combat(0)
	check("Bushido: your attacker cutting one down draws a card", p[0].hand.size() == 1)
	blank()
	p[0].pw = "pw_blessing"
	a = put(0, 0, "stag"); a.hp = 1
	var b2 := put(0, 1, "stag"); b2.hp = 3
	start_turn(0)
	check("Blessing: the most damaged unit heals 1 each turn", a.hp == 2 and b2.hp == 3)
	blank()
	p[0].pw = "pw_bond"
	summon(0, 0, "an_bear"); summon(0, 1, "an_rabbit")
	check("Burrow Bond only helps units with Kin", p[0].lanes[0].hp == int(C.an_bear.h) + 1 and ("kin" in C.an_rabbit.get("kw", []) or p[0].lanes[1].hp == int(C.an_rabbit.h)))
	blank()
	p[0].pw = "pw_warren"; p[0].energy = 2
	put(0, 0, "an_rabbit"); put(0, 1, "an_bear")
	await do_power(0, {"kind": "lane", "side": 0, "lane": 3})
	check("Call the Burrow: the Critter grows with Kin", p[0].lanes[3].atk == 3 and p[0].lanes[3].hp == 3)
	blank()
	p[0].pw = "pw_zap"; p[0].energy = 2
	e = put(1, 0, "stag")
	await do_power(0, {"kind": "unit", "side": 1, "lane": 0})
	check("Zap: 2 damage to an enemy unit", e.hp == int(C.stag.h) - 2)
	blank()
	p[0].pw = "pw_insight"; p[0].energy = 2; p[0].life = 15
	a = put(0, 0, "stag"); a.hp = 1
	await do_power(0, {"kind": "none"})
	check("Meditation: your units and hero heal 1, no card drawn", a.hp == 2 and p[0].life == 16 and p[0].hand.is_empty())
	blank()
	p[0].pw = "pw_undertow"; p[0].energy = 5
	put(1, 0, "stag"); put(1, 1, "rat")
	check("Smoke Step only reaches units with 2 or less power", power_targets(0).size() == (1 if int(C.stag.a) > 2 else 2))
	var spec_deck := build_deck("ember", POOLS["ember"].slice(0, 20))
	var nspec := 0
	for id in spec_deck:
		if C[id].has("r"): nspec += 1
	check("a deck takes at most 15 specials and still has 30 cards", spec_deck.size() == 30 and nspec == 15)
	# balance: every power should be worth having, and none should run away with it (300 mirror games each vs no power)
	POW["pw_none"] = {"n": "None", "f": "", "c": 99, "tg": "none", "x": "", "pas": 1}
	var lo := 100.0
	var hi := 0.0
	var lo_n := ""
	var hi_n := ""
	for f in FACS:
		for pw in POWERS[f]:
			var w := 0
			for gi in 300:
				if await sim_game(f, pw, "pw_none", gi) == "win": w += 1
			var rate := 100.0 * w / 300.0
			if rate < lo: lo = rate; lo_n = pw
			if rate > hi: hi = rate; hi_n = pw
	POW.erase("pw_none")
	check("every hero power wins 50-64%% of mirror games against no power (lowest %s %.0f%%, highest %s %.0f%%)" % [lo_n, lo, hi_n, hi], lo >= 50.0 and hi <= 64.0)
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
	for gseed in 120:
		rng.seed = 100 + gseed
		var f1: String = FACS[gseed % 5]
		var f2: String = FACS[(gseed / 5) % 5]
		var sp1: Array = POOLS[f1].duplicate(); _shuffle(sp1)
		var sp2: Array = POOLS[f2].duplicate(); _shuffle(sp2)
		p = [mk_player(f1, sp1.slice(0, 15), POWERS[f1][gseed % POWERS[f1].size()]), mk_player(f2, sp2.slice(0, 15), POWERS[f2][(gseed / 3) % POWERS[f2].size()])]
		over = ""; round_n = 0; first = gseed % 2
		p[1 - first].second = true
		draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
		mode = "play"
		var s := first
		for t in 80:
			start_turn(s)
			await settle()
			if check_win(): break
			for k in 12:
				var m := best_move(s)
				if not m.has("i"): break
				await do_play(s, int(m.i), m.tg)
				if over != "": break
			if over != "": break
			var ptg := ai_power_target(s)
			if not ptg.is_empty(): await do_power(s, ptg)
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
	check("120 AI-vs-AI games with specials and powers all finish (%d won by side 0, %d lost, %d drawn)" % [wins.win, wins.loss, wins.draw], finished == 120)
	check("no game drags on past 40 rounds (longest %d)" % longest, longest <= 40)
	# rewards
	var gold0: int = int(G.s.gold)
	var m1: String = G.card_reward("brann", "win")
	var m2: String = G.card_reward("brann", "win")
	check("a win pays out once a day per villager", int(G.s.gold) == gold0 + G.CARD_PRIZE and m1.find("%dg" % G.CARD_PRIZE) >= 0 and m2.find("%dg" % G.CARD_PRIZE) < 0)
	check("every villager has a deck to play", G.CARD_RIVALS.size() >= 10)
	G.s["cg"] = {"own": {}}
	var got := {}
	var counts := {"rare": 0, "epic": 0, "legendary": 0}
	for k in 40:
		win_card("grove")
		got[last_prize] = 1; counts[String(C[last_prize].r)] += 1
	check("a win adds a new card each time (40 wins, %d different)" % got.size(), got.size() == 40 and owned_specials("grove").size() == 40)
	check("prizes are mostly rares (%d rare, %d epic, %d legendary)" % [counts.rare, counts.epic, counts.legendary], counts.rare > counts.epic and counts.epic >= counts.legendary)
	var dk := build_deck("grove", owned_specials("grove"))
	var won_in := 0
	for id in dk:
		if C[id].has("r"): won_in += 1
	check("cards you win go into your deck (up to 15)", won_in == 15)
	G.s["cg"] = {"own": {}}
