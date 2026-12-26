extends "res://card_ui.gd"
# Summonforge at the card table: the web card game's core rules, played against a villager.
# Rules match the web build: 20 life, energy ramps to 10, 4 lanes a side, units are ready only with Rush,
# one Attack per turn resolves every ready unit lane by lane, Guard/Flying/Reach/Armor/Shield/Drain/Renew/Kin/Shadowstep.
# Data and art come from res://art/cards (exported from the web build). Stage 1: the five faction starter decks.

const LIFE := 20
const HAND_MAX := 8
const LANES := 4
const MAX_SPECIAL := 15
const BLOCKS := 2            # times a game you can swap two of your lanes when you're attacked (web v86)
const RIFT_FROM := 11        # from this turn of your own on, the Rift takes life at the start of it (web v87)
const POWERS := {"ember": ["pw_kindle", "pw_warcry", "pw_firestarter", "pw_bloodlust", "pw_spray", "pw_bounty", "pw_zap"], "grove": ["pw_overgrowth", "pw_frostbite", "pw_sprout", "pw_deeproots"],
	"dawn": ["pw_mend", "pw_ward", "pw_rally", "pw_blessing", "pw_reinforce", "pw_overclocked", "pw_tinker"], "gloom": ["pw_siphon", "pw_plague", "pw_raise", "pw_darkpact", "pw_undertow", "pw_insight"],
	"burrow": ["pw_warren", "pw_pack", "pw_forage", "pw_bond"]}
var my_pw := ""
var champ := -1        # one of the eight champions (Cl.M.bosses), or -1
var hard := false
var road := false      # a stop on The Long Road
var foe := {}          # who's at that stop: Cl.road_foe()
var p: Array = []     # two players: 0 = you, 1 = the villager
var turn := 0
var round_n := 0
var attacked := false
var busy := false
var over := ""        # "", "win", "loss", "draw"
var msg := "":
	set(v):
		msg = v
		if v != "" and not hush and (logl.is_empty() or logl[-1] != v): logl.append(v)
		if logl.size() > 30: logl = logl.slice(-30)
var hush := false     # a line for now only: prompts and reminders don't belong in the log
var logl: Array = []  # what has happened, newest last
func tip(t: String) -> void: hush = true; msg = t; hush = false
var mode := "pick"    # pick -> open -> play -> done
var opp_id := ""
var opp_name := "The Rival"
var my_f := "ember"
var sel := -1         # selected hand index
var inspect := {}     # {"side": s, "lane": l} or {"hand": i}
var fast := false     # tests: no waiting
var uidc := 0
var fx: Array = []    # floating texts {pos, text, col, t}
var first := 0
var test_mode := false

# ------------------------------------------------------------------ setup
func _ready() -> void:
	_load_data()
	var a := OS.get_cmdline_user_args()
	test_mode = "--selftest" in a
	if test_mode:
		await selftest(); get_tree().quit(0); return
	for arg in a:
		if arg.begins_with("--cardsim"):
			test_mode = true
			await cardsim(int(arg.substr(10)) if arg.length() > 10 else 4000, a)
			get_tree().quit(0); return
		if arg.begins_with("--roadsim"):
			test_mode = true
			await roadsim(int(arg.substr(10)) if arg.length() > 10 else 20)
			get_tree().quit(0); return
		if arg.begins_with("--powersim"):
			test_mode = true
			await powersim(arg.substr(11) if arg.length() > 11 else "", 1000)
			get_tree().quit(0); return
	var d: Dictionary = G.card_duel
	opp_id = String(d.get("opp", ""))
	opp_name = String(G.NPCS[opp_id].n) if G.NPCS.has(opp_id) else "The Rival"
	champ = int(d.get("champ", -1)); hard = bool(d.get("hard", false)); road = d.has("road")
	if champ >= 0: opp_name = String(Cl.M.bosses[champ].n)
	var cg: Dictionary = G.s.get("cg", {})
	my_f = String(cg.get("f", "ember"))
	if not my_f in FACS: my_f = "ember"
	my_pw = String(cg.get("pw", {}).get(my_f, POWERS[my_f][0]))
	if "--padplay" in a: padplay(); return
	if road: start_road(); return
	for s in a:
		if s.begins_with("--shot"): _shot(s.substr(7) if s.length() > 7 else "board"); return

func rival_f() -> String:
	if champ >= 0: return String(Cl.M.bosses[champ].f)
	if road: return String(foe.f)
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

# ---- always-on effects a player carries into a game: a champion's own rule, or relics from The Long Road
func pcost(s: int) -> int: return maxi(0, int(POW[p[s].pw].c) - (1 if "thrift" in p[s].boons else 0))
func free_lane(s: int) -> int:
	for l in [1, 2, 0, 3]: if p[s].lanes[l] == null: return l
	return -1
func best_unit(s: int, bare: bool = false) -> int:
	var b := -1
	for l in each_unit(s): if (not bare or not p[s].lanes[l].shield) and (b < 0 or unit_val(p[s].lanes[l]) > unit_val(p[s].lanes[b])): b = l
	return b
func shield_up(u: Dictionary) -> void:
	u.shield = true
	if not "shield" in u.kw: u.kw.append("shield")

func boon_start(s: int) -> void:
	var b: Array = p[s].boons
	if "spark" in b: p[s].max_e += 1
	if "scout" in b: draw_cards(s, 1)
	if "litter" in b: for i in 2: if free_lane(s) >= 0: summon(s, free_lane(s), "critter")

func boon_turn(s: int) -> void:
	var b: Array = p[s].boons
	if b.is_empty(): return
	var bs: Dictionary = p[s].bs
	var t: int = int(p[s].turns)
	bs.erase("first"); bs.erase("fell")
	if "web" in b and t % 3 == 0 and free_lane(s) >= 0: summon(s, free_lane(s), "spiderling"); float_at(hero_c(s), "Silk Spinner", BRASS)
	if "bulwark" in b and t % 2 == 0:
		var l := best_unit(s, true)
		if l >= 0: shield_up(p[s].lanes[l]); float_at(slot_c(s, l), "Shield", BRASS)
	if "gale" in b and t % 4 == 0:
		var l2 := best_unit(1 - s)
		if l2 >= 0: bounce(1 - s, l2, s); float_at(hero_c(s), "Moonlit Edge", BRASS)
	if "harvest" in b and not bs.has("harv") and int(p[s].life) <= 15 and not each_unit(s).is_empty():
		bs["harv"] = true; float_at(hero_c(s), "Harvest Crown", BRASS)
		for l3 in each_unit(s): var u = p[s].lanes[l3]; u.atk += 2; u.hp += 2; u.maxhp += 2; float_at(slot_c(s, l3), "+2/+2", BRASS)
	if "leech" in b and each_unit(s).size() >= 3: heal_hero(s, 1)

func boon_summon(s: int, u: Dictionary) -> void:
	var b: Array = p[s].boons
	if b.is_empty(): return
	var bs: Dictionary = p[s].bs
	if "kindled" in b and not bs.has("first"): bs["first"] = true; u.atk += 1
	if "vanguard" in b and not bs.has("van"): bs["van"] = true; shield_up(u)
	if "padded" in b and int(C[u.id].c) <= 2: u.hp += 1; u.maxhp += 1

# a road deck starts again when it runs out: everything that isn't in hand or on the table
func reloop(pl: Dictionary) -> void:
	var out: Array = pl.loop.duplicate()
	for id in pl.hand: out.erase(id)
	for u in pl.lanes: if u != null: out.erase(u.id)
	_shuffle(out); pl.deck = out

# what a champion or a stop on the road changes about the game about to start
func _mode_setup() -> void:
	if champ >= 0:
		var b: Dictionary = Cl.M.bosses[champ]
		p[1] = mk_player(String(b.f), b.sp.slice(0, 15 if hard else 6 + champ * 2), String(b.pw)); p[1].second = first == 0; p[1].boons = [String(b.boon)]; p[1].life = Cl.champ_life(champ, hard); p[1].blk = BLOCKS - 1
	elif road:
		var r: Dictionary = Cl.run()
		p[1] = mk_player(String(foe.f), foe.sp, String(foe.pw)); p[1].second = first == 0; p[1].boons = foe.boons.duplicate(); p[1].life = int(foe.life)
		p[0].deck = r.deck.duplicate(); _shuffle(p[0].deck); p[0]["loop"] = r.deck.duplicate(); p[0].life = int(r.life)
		p[0].boons = r.relics.filter(func(x): return x != "feather" or not r.has("feather"))

func start_road() -> void:
	foe = Cl.road_foe(rng); opp_name = String(foe.n)
	my_f = String(Cl.run().f); my_pw = String(Cl.run().pw)
	start_game(my_f); focus_on("keep:<null>")

func _mode_over() -> void:
	var out: Array = Cl.road_over(over == "win", int(p[0].life), p[0].bs.has("feather"), rng) if road else (Cl.champ_won(champ, hard) if over == "win" else ["%s wins this one." % opp_name])
	if champ >= 0: prizes = Cl.last_prizes.duplicate() if over == "win" else []
	if over != "draw" or champ >= 0: out.append_array(Cl.mastery(my_f, (1 if road else 3) if over == "win" else 1))
	reward_msg = "\n".join(out)
	if not test_mode:
		snd({"win": "success", "loss": "over", "draw": "accept"}[over], -4.0)
		focus_on("back:<null>" if road else "again:<null>"); G.save()

func _gold(r: Rect2) -> void:
	for q in [[2, Color("5b3c0d"), 6.0], [2, Color("d9a93f"), 3.0], [0, Color("ffe9a6"), 1.0]]: draw_rect(r.grow(q[0]), q[1], false, q[2])

func _boon_list(b: Array, mine: bool, at: Vector2, w: float, max_y: float) -> float:
	var y := at.y
	var sm: bool = b.size() > 4
	for k in b:
		if y > max_y - 24.0: break
		_icon(k, Rect2(at.x, y, 24, 24)); y = _wrap(_boon_text(k, mine), Vector2(at.x + 32, y), w - 32, 15 if sm else 17, INK, 1 if b.size() > 8 else 2) + (3 if sm else 7)
	return y

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]; a[i] = a[j]; a[j] = t

func mk_player(f: String, specials: Array = [], pw: String = "") -> Dictionary:
	return {"f": f, "life": LIFE, "energy": 0, "max_e": 0, "deck": build_deck(f, specials), "hand": [], "lanes": [null, null, null, null], "grave": 0, "second": false, "bonus": false, "turns": 0, "decked": false,
		"pw": (pw if pw != "" else POWERS[f][0]), "pw_used": false, "pact": false, "bty": false, "boons": [], "bs": {}, "blk": 0}

func owned_specials(f: String) -> Array: return Cl.owned(f)

# a villager brings more of their good cards as you become friends: 4 at first, up to 15
func rival_specials(f: String) -> Array:
	var pool: Array = POOLS.get(f, []).duplicate()
	_shuffle(pool)
	pool = Cl.cap_leg(pool)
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
	p = [mk_player(f, Cl.deck_for(f, rng), my_pw), mk_player(rf, rival_specials(rf), rival_pw(rf))]
	round_n = 0; over = ""; attacked = false; sel = -1; inspect = {}; fx.clear(); logl.clear(); prizes = []; last_prize = ""; reward_msg = ""; ask = ""; end_ask = false; hand_seen = 0
	first = rng.randi_range(0, 1)
	p[1 - first].second = true
	_mode_setup()
	draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
	boon_start(0); boon_start(1)
	mode = "open"; snd("open")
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
		u.shield = false; float_at(slot_c(s, l), "Shield breaks", INK); snd("rock"); return 0
	if has(u, "armor"):
		n -= 1
		if n <= 0: float_at(slot_c(s, l), "Armor", INK); return 0
	u.hp -= n; u.hurt = 0.3; snd("hit")
	float_at(slot_c(s, l), "-%d" % n, DANGER)
	return n

func deal_hero(s: int, n: int) -> void:
	if n <= 0: return
	p[s].life -= n; hero_hurt[s] = 0.35; snd("hurt" if s == 0 else "slash", -6.0)
	float_at(hero_c(s), "-%d" % n, DANGER)

func heal_hero(s: int, n: int) -> void:
	if n <= 0: return
	p[s].life += n; snd("heal", -12.0)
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
		if p[s].deck.is_empty() and p[s].has("loop"): reloop(p[s])
		if p[s].deck.is_empty() and p[s].has("loop"): return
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
	boon_summon(s, u)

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
	u.frozen = true; snd("water", -10.0); float_at(slot_c(s, l), "Frozen", Color("86d6ff"))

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
	if "whet" in p[s].boons: u.atk += 1
	u.gear.append(gid)
	float_at(slot_c(s, l), "+%d/+%d" % [int(e.get("a", 0)), int(e.get("h", 0))], BRASS)

# where an attacker in lane l lands
func find_target(s: int, l: int) -> Dictionary: return find_in(p[s].lanes, p[1 - s].lanes, l)

func find_in(mine: Array, theirs: Array, l: int) -> Dictionary:
	var a = mine[l]
	var across = theirs[l]
	if across != null and across.hp <= 0: across = null
	if has(a, "flying"):
		if across != null and (has(across, "flying") or has(across, "reach")): return {"kind": "unit", "lane": l}
		return {"kind": "hero"}
	if across != null: return {"kind": "unit", "lane": l}
	var guards := []
	for x in [l - 1, l + 1]:
		if x >= 0 and x < LANES and has(theirs[x], "guard") and theirs[x].hp > 0: guards.append(x)
	if not guards.is_empty():
		guards.sort_custom(func(x, y): return theirs[x].hp > theirs[y].hp)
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
	if s == 0: round_n += 1; snd("accept", -12.0)
	pl.turns += 1
	boon_turn(s)
	if rift_dmg(s) > 0: deal_hero(s, rift_dmg(s)); msg = "The Rift takes %d life from %s." % [rift_dmg(s), "you" if s == 0 else opp_name]
	# whoever goes first skips their first draw
	if not (pl.turns == 1 and not pl.second): draw_cards(s, 1)

# Long games end on the table, not by running out of cards. Counted from each player's own turns, so whoever went second
# isn't hurried. Off on The Long Road and against champions, where life totals differ.
func rift_on() -> bool: return not road and champ < 0
func rift_age(s: int) -> int: return int(p[s].turns) - (0 if p[s].second else 1) - RIFT_FROM
func rift_dmg(s: int) -> int: return 1 + rift_age(s) / 2 if rift_on() and rift_age(s) >= 0 else 0

func check_win() -> bool:
	if over != "": return true
	for s in 2:
		if int(p[s].life) <= 0 and "feather" in p[s].boons and not p[s].bs.has("feather"):
			p[s].bs["feather"] = true; p[s].life = 10; float_at(hero_c(s), "Phoenix Feather!", HEAL); msg = "The Phoenix Feather burns bright."
	var a: bool = p[0].life <= 0 or p[0].decked
	var b: bool = p[1].life <= 0 or p[1].decked
	if not a and not b: return false
	over = "draw" if (a and b) else ("loss" if a else "win")
	mode = "done"; busy = false
	msg = {"win": "You win!", "loss": "%s wins." % opp_name, "draw": "A draw."}[over]
	if champ >= 0 or road:
		_mode_over()
	elif not test_mode and opp_id != "":
		reward_msg = G.card_reward(opp_id, over)
		for t in Cl.mastery(my_f, 3 if over == "win" else 1): reward_msg += "\n" + t
		if over == "win":
			reward_msg += "\n" + win_card(String(p[1].f))
			# card night: whoever you beat puts a second card on the table
			if bool(G.card_duel.get("night", false)) and not Cl.missing(String(p[1].f)).is_empty(): win_card(String(p[1].f)); reward_msg += "\nIt's card night, so there's a second: %s." % C[last_prize].n
		G.card_duel["night"] = false
		var due: Array = Cl.feats_due()
		for id in due: reward_msg += "\nAnd a legendary: %s (%s)." % [C[id].n, Cl.feat_text(id).to_lower()]; prizes.push_front(id)
		snd({"win": "success", "loss": "over", "draw": "accept"}[over], -4.0)
		focus_on("again:<null>")
		G.save()
	return true

func wt(sec: float) -> void:
	if fast: return
	await get_tree().create_timer(sec * (0.5 if quick() else 1.0)).timeout

func settle() -> void:
	for guard in 20:
		var dead := []
		for s in 2:
			for l in LANES:
				var u = p[s].lanes[l]
				if u != null and u.hp <= 0: dead.append([s, l, u])
		if dead.is_empty(): return
		for d in dead: d[2].dying = 0.5
		snd("kill", -10.0)
		await wt(0.5)
		for d in dead:
			p[d[0]].lanes[d[1]] = null; p[d[0]].grave += 1
			if inspect.get("side", -1) == d[0] and inspect.get("lane", -1) == d[1]: inspect = {}
		for d in dead:
			var pl: Dictionary = p[d[0]]
			if pl.pw == "pw_darkpact" and not pl.pact:
				pl.pact = true; deal_hero(1 - d[0], 1)
			run_fx(d[0], d[1], C[d[2].id].get("fall", []), {}, d[2])
			if "risen" in pl.boons and pl.lanes[d[1]] == null and String(d[2].id) != "thrall" and not pl.bs.has("fell"): pl.bs["fell"] = true; summon(d[0], d[1], "thrall")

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
		"dmg_enemies_kw":
			for x in each_unit(o): if has(p[o].lanes[x], String(spec[1])): deal_unit(o, x, int(spec[2]))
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
	return int(pw.pas) == 0 and not p[s].pw_used and int(p[s].energy) >= pcost(s) and not power_targets(s).is_empty()

func do_power(s: int, tg: Dictionary) -> void:
	busy = true
	var id: String = p[s].pw
	var pw: Dictionary = POW[id]
	p[s].energy -= pcost(s); p[s].pw_used = true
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
	snd("dig" if c.t == "unit" else ("hoe" if c.t == "gear" else "magic"), -9.0)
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
		hush = s == 1; msg = "%s summon%s %s" % [who, "" if s == 0 else "s", c.n]; hush = false
		run_fx(s, l, c.get("arrive", []), {})
	else:
		p[s].grave += 1
		if c.t == "gear":
			equip(int(tg.side), int(tg.lane), id)
			hush = s == 1; msg = "%s equip%s %s" % [who, "" if s == 0 else "s", c.n]; hush = false
		else:
			splash = {"id": id, "t": 0.42 if quick() else 0.65, "d": 0.42 if quick() else 0.65}
			run_fx(s, -1, c.get("cast", []), tg)
			if "forge" in p[s].boons: deal_hero(1 - s, 1)
			hush = s == 1; msg = "%s cast%s %s" % [who, "" if s == 0 else "s", c.n]; hush = false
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

# ------------------------------------------------------------------ the block (web v86, "the Step")
# Once the attack is declared, the other side may swap one pair of neighbouring lanes. Twice a game.
signal stepped
var steps_on := true         # the older tests set the table up by hand and want it left alone
var step := {}               # {opts, sel, f}: it's your choice, now
func blocks_left(s: int) -> int: return maxi(0, BLOCKS - int(p[s].get("blk", 0)))
func swap_lanes(s: int, k: int) -> void:
	var t = p[s].lanes[k]; p[s].lanes[k] = p[s].lanes[k + 1]; p[s].lanes[k + 1] = t

# what every attacker would hit as things stand
func aim_key(s: int) -> String:
	var out := ""
	for l in LANES:
		var a = p[s].lanes[l]
		if a == null or not a.ready or a.hold or a.atk <= 0 or a.hp <= 0: continue
		var t := find_target(s, l)
		out += "h," if t.kind == "hero" else "%d," % int(p[1 - s].lanes[int(t.lane)].uid)
	return out

# only swaps that change what somebody hits are offered, and a frozen unit can't be moved
func step_options(s: int) -> Array:
	var o := 1 - s
	var out: Array = []
	if not steps_on or blocks_left(o) < 1 or attackers(s) == 0: return out
	var base := aim_key(s)
	for k in LANES - 1:
		var x = p[o].lanes[k]; var y = p[o].lanes[k + 1]
		if (x == null and y == null) or (x != null and x.frozen) or (y != null and y.frozen): continue
		swap_lanes(o, k)
		if aim_key(s) != base: out.append(k)
		swap_lanes(o, k)
	return out

# how the attack would leave things for the side being attacked: bigger is better for them
func step_worth(s: int) -> float:
	var o := 1 - s
	var fc := forecast(s)
	if int(fc.hero) >= int(p[o].life): return -100000.0
	var v: float = -1.6 * float(fc.hero)
	for k in fc.u:
		var u = p[int(k.split(":")[0])].lanes[int(k.split(":")[1])]
		var w: float = unit_val(u) if fc.u[k][1] else float(fc.u[k][0])
		v += -w if int(k.split(":")[0]) == o else w
	return v

func step_pick(s: int, opts: Array) -> int:
	if not fast and champ < 0 and rng.randf() < 0.35: return -1      # they don't always see it
	var best := -1
	var bv: float = step_worth(s) + 0.5
	for k in opts:
		swap_lanes(1 - s, k); var v := step_worth(s); swap_lanes(1 - s, k)
		if v > bv: bv = v; best = k
	return best

# is it won whatever they do about it?
func sure_win(s: int) -> bool:
	var o := 1 - s
	if int(forecast(s).hero) < int(p[o].life): return false
	for k in step_options(s):
		swap_lanes(o, k); var n: int = int(forecast(s).hero); swap_lanes(o, k)
		if n < int(p[o].life): return false
	return true

func step_sel(k: int) -> void:
	if step.is_empty() or not k in step.opts: return
	if int(step.sel) >= 0: swap_lanes(0, int(step.sel))
	step.sel = -1 if int(step.sel) == k else k
	if int(step.sel) >= 0: swap_lanes(0, int(step.sel))
	snd("move", -8.0)

func step_done() -> void:
	if step.is_empty(): return
	if int(step.sel) >= 0: swap_lanes(0, int(step.sel))      # back as it was: step_phase does it for real
	stepped.emit()

func step_phase(s: int) -> void:
	var o := 1 - s
	var opts := step_options(s)
	if opts.is_empty(): return
	var k := -1
	if o == 1 or fast: k = step_pick(s, opts)
	else:
		step = {"opts": opts, "sel": -1}; inspect = {}; sel = -1; snd("open", -8.0)
		tip("%s attacks. You can swap two of your lanes first." % opp_name); focus_on("stepgo:<null>")
		await stepped
		k = int(step.sel); step = {}
		if over != "" or mode != "play": return
	if k < 0: return
	p[o].blk = int(p[o].get("blk", 0)) + 1
	swap_lanes(o, k); snd("move", -6.0)
	msg = "%s lanes %d and %d." % [("You swap" if o == 0 else opp_name + " swaps"), k + 1, k + 2]
	for l in [k, k + 1]: if p[o].lanes[l] != null: float_at(slot_c(o, l), "Swap", BRASS)
	await wt(0.6)

func combat(s: int) -> bool:
	var o := 1 - s
	await step_phase(s)
	if over != "": return true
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
	tip("Attack done. Play more cards or end your turn.")
	focus_on("end:<null>" if not playable_any(0) else "hand:0")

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
				if tg.get("kind", "") == "hero": v += (60.0 if p[o].life <= n else 0.6 + n * 0.3 + (1.5 if p[o].life <= 8 else 0.0))
				elif tu != null: v += (unit_val(tu) * 0.5 + 3.0) if (int(tu.hp) <= n and not tu.shield) else n * 0.3
				if k == "siphon": v += 0.8
			"dmg_enemies", "dmg_enemies_across":
				var n2: int = int(op[1])
				for x in each_unit(o):
					var e = p[o].lanes[x]
					var dmg: int = int(op[2]) if (k == "dmg_enemies_across" and x == l) else n2
					v += (unit_val(e) * 0.3 + 2.0) if (int(e.hp) <= dmg and not e.shield) else 0.4
				v -= 0.5
			"dmg_enemies_kw":
				for x in each_unit(o):
					var fe = p[o].lanes[x]
					if has(fe, String(op[1])): v += (unit_val(fe) * 0.3 + 2.0) if (int(fe.hp) <= int(op[2]) and not fe.shield) else 0.8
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
	var lethal: bool = sure_win(1)      # nobody hangs back from the winning blow
	for l in LANES:
		var u = p[1].lanes[l]
		if u != null and u.ready and not lethal and ai_should_hold(1, l): u.hold = true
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
const ROW_E := 70.0
const ROW_P := 256.0
const HAND_Y := 480.0
const INFO := Rect2(872, 70, 388, 334)
var ask := ""                   # "forfeit": the one question the table ever asks
var end_ask := false            # you pressed End turn with units still ready
var slide: Array = []           # hand slots still sliding in: [index, seconds left]
var hand_seen := 0
var hero_hurt := [0.0, 0.0]
var prizes: Array = []          # cards won with this game

func slot_r(s: int, l: int) -> Rect2:
	return Rect2(BX + l * (SLOT_W + SLOT_GAP), ROW_P if s == 0 else ROW_E, SLOT_W, SLOT_H)

func slot_c(s: int, l: int) -> Vector2:
	return slot_r(s, l).get_center() if l >= 0 else hero_c(s)

func hero_r(s: int) -> Rect2:
	return Rect2(BX, 412 if s == 0 else 10, 4 * SLOT_W + 3 * SLOT_GAP, 54)

func hero_c(s: int) -> Vector2:
	return hero_r(s).position + Vector2(244, 34)

func hand_r(i: int, n: int) -> Rect2:
	var step: float = minf(CARD_W + 5.0, (1232.0 - CARD_W) / float(maxi(n - 1, 1)))
	return Rect2(BX + i * step, HAND_Y + (-10.0 if i == sel else 0.0), CARD_W, CARD_H)

func btn_r(k: String) -> Rect2:
	match k:
		"stepgo": return Rect2(872, 412, 388, 54)
		"attack", "keep": return Rect2(872, 412, 190, 54)
		"end", "mull": return Rect2(1070, 412, 190, 54)
		"leave": return Rect2(1120, 12, 140, 48)
		"speed": return Rect2(872, 12, 236, 48)
	return Rect2()

func quick() -> bool: return bool(G.s.get("cg", {}).get("quick", false))
func snd(id: String, db: float = -8.0) -> void:
	if not fast: Sfx.play(id, db)

# ------------------------------------------------------------------ what an attack would do, before you commit to it
func _soft(u: Dictionary, n: int) -> int:
	if n <= 0 or u.hp <= 0: return 0
	if u.shield: u.shield = false; return 0
	if "armor" in u.kw: n -= 1
	if n <= 0: return 0
	u.hp -= n
	return n

# plays side s's attack out on copies. {"hero": damage to the other hero, "u": {"side:lane": [damage, dies]}}
# assume = as if every unit that isn't frozen could go (what's coming at you next turn)
func forecast(s: int, assume: bool = false) -> Dictionary:
	var o := 1 - s
	var ln: Array = [[], []]
	for q in 2:
		for l in LANES: ln[q].append(null if p[q].lanes[l] == null else p[q].lanes[l].duplicate())
	var out := {"hero": 0, "u": {}}
	for l in LANES:
		var a = ln[s][l]
		if a == null or a.hp <= 0 or a.atk <= 0 or (a.frozen if assume else (a.hold or not a.ready)): continue
		var t := find_in(ln[s], ln[o], l)
		if t.kind == "hero": out.hero += atk_of(a, s); continue
		var tl: int = int(t.lane)
		var b = ln[o][tl]
		var d1 := _soft(b, atk_of(a, s)); var d2 := _soft(a, atk_of(b, o))
		for e in [[o, tl, d1, b], [s, l, d2, a]]:
			var k := "%d:%d" % [e[0], e[1]]
			var was: int = int(out.u[k][0]) if out.u.has(k) else 0
			out.u[k] = [was + int(e[2]), e[3].hp <= 0]
		if b.hp <= 0: ln[o][tl] = null
		if a.hp <= 0: ln[s][l] = null
	return out

# why a card or a power can't be used just now, in words ("" = it can)
func why_not(i: int) -> String:
	if mode != "play" or over != "": return ""
	if turn != 0: return "Wait for your turn."
	if i == -2:
		var pw: Dictionary = POW[p[0].pw]
		if int(pw.pas) == 1: return "That power is always on. Nothing to press."
		if p[0].pw_used: return "You've used your power this turn."
		if int(p[0].energy) < pcost(0): return "%s needs %d energy. You have %d." % [pw.n, pcost(0), int(p[0].energy)]
		return "" if can_power(0) else ("No room: your lanes are full." if String(pw.tg) == "myLane" else "Nothing for %s to aim at." % pw.n)
	var c: Dictionary = C[p[0].hand[i]]
	if int(c.c) > int(p[0].energy): return "%s needs %d energy. You have %d." % [c.n, int(c.c), int(p[0].energy)]
	if not valid_targets(0, p[0].hand[i]).is_empty(): return ""
	return "Your lanes are full." if c.t == "unit" else ("You need a unit for that." if String(c.tg).begins_with("friendly") else "There's no enemy unit to aim at.")

# ------------------------------------------------------------------ input
func _process(d: float) -> void:
	if not splash.is_empty():
		splash.t -= d
		if splash.t <= 0.0: splash = {}
	t_ms += d * 1000.0
	for f in fx: f.t += d
	fx = fx.filter(func(f): return f.t < 1.2)
	for s in 2: hero_hurt[s] = maxf(0.0, hero_hurt[s] - d)
	if not p.is_empty():
		for s in 2:
			for l in LANES:
				var u = p[s].lanes[l]
				if u == null: continue
				u.lunge = maxf(0.0, u.lunge - d); u.hurt = maxf(0.0, u.hurt - d); u.born = maxf(0.0, u.born - d)
				if u.dying > 0.0: u.dying = maxf(0.001, u.dying - d)
		var hn: int = p[0].hand.size()
		if hn > hand_seen:
			for i in range(hand_seen, hn): slide.append([i, 0.28 + 0.07 * (i - hand_seen)])
			snd("move", -10.0)
		hand_seen = hn
	for e in slide: e[1] -= d
	slide = slide.filter(func(e): return e[1] > 0.0)
	if not test_mode and not Tr.busy(): nav_tick(d)
	queue_redraw()

func _unhandled_input(ev: InputEvent) -> void:
	if test_mode or Tr.busy(): return
	if ev is InputEventMouseMotion:
		mouse_mode = true
		for i in hot.size():
			if hot[i].r.has_point(ev.position): set_focus(i)
		return
	if ev is InputEventMouseButton and ev.pressed:
		mouse_mode = true
		if ev.button_index == MOUSE_BUTTON_RIGHT: cancel(); return
		if ev.button_index != MOUSE_BUTTON_LEFT: return
		for i in range(hot.size() - 1, -1, -1):
			if hot[i].r.has_point(ev.position): set_focus(i); activate(hot[i]); return
		sel = -1
		return
	if not (ev is InputEventKey or ev is InputEventJoypadButton) or not ev.is_pressed() or ev.is_echo(): return
	if ev.is_action_pressed("roll") or (ev is InputEventKey and ev.keycode == KEY_ESCAPE): cancel(); return
	if ev.is_action_pressed("interact") or (ev is InputEventKey and ev.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		mouse_mode = false
		if not hot_at().is_empty(): activate(hot_at())
		return
	if ask != "": return
	# shortcuts only ever move the pointer: nothing is played, attacked or ended by a stray press
	if ev.is_action_pressed("restart"): mouse_mode = false; focus_on("leave:<null>"); return
	if not step.is_empty():
		if ev.is_action_pressed("attack"): mouse_mode = false; focus_on("stepgo:<null>")
		elif ev.is_action_pressed("slot_prev") or ev.is_action_pressed("slot_next"):
			mouse_mode = false
			var hs := hot_at(); var si: int = step.opts.find(int(hs.arg)) if String(hs.get("act", "")) == "step" else (0 if ev.is_action_pressed("slot_prev") else -1)
			focus_on("step:%d" % int(step.opts[posmod(si + (1 if ev.is_action_pressed("slot_next") else -1), step.opts.size())]))
		return
	if mode == "play":
		if ev.is_action_pressed("attack"): mouse_mode = false; focus_on("attack:<null>" if attackers(0) > 0 and not attacked else "end:<null>")
		elif ev.is_action_pressed("block"): mouse_mode = false; focus_on("power:<null>")
		elif ev.is_action_pressed("slot_prev") or ev.is_action_pressed("slot_next"):
			mouse_mode = false
			var n: int = p[0].hand.size()
			if n == 0: return
			var h := hot_at()
			var i: int = int(h.arg) if String(h.get("act", "")) == "hand" else (0 if ev.is_action_pressed("slot_prev") else -1)
			focus_on("hand:%d" % posmod(i + (1 if ev.is_action_pressed("slot_next") else -1), n))
	elif mode == "pick" and (ev.is_action_pressed("slot_prev") or ev.is_action_pressed("slot_next")):
		mouse_mode = false
		choose_f(FACS[posmod(FACS.find(my_f) + (1 if ev.is_action_pressed("slot_next") else -1), FACS.size())])

func choose_f(f: String) -> void:
	my_f = f
	my_pw = String(Cl.cg().get("pw", {}).get(my_f, POWERS[my_f][0]))

func cancel() -> void:
	if ask != "": ask = ""; return
	if not step.is_empty():
		if int(step.sel) >= 0: step_sel(int(step.sel))
		focus_on("stepgo:<null>"); return
	if sel != -1:
		focus_on("power:<null>" if sel == -2 else "hand:%d" % sel)
		sel = -1; return
	if not inspect.is_empty(): inspect = {}; return
	if mode == "pick" or mode == "done": leave()

# where the pointer goes once a card is picked up: the best place for it, so A and A plays it
func aim() -> void:
	var ts: Array = power_targets(0) if sel == -2 else valid_targets(0, p[0].hand[sel])
	if ts.is_empty(): return
	var id: String = "" if sel == -2 else String(p[0].hand[sel])
	var best: Dictionary = ts[0]
	var bv := -INF
	for tg in ts:
		var v := 0.0
		if tg.kind == "lane": v = lane_score(0, id, int(tg.lane)) if id != "" else (2.0 if p[1].lanes[int(tg.lane)] != null else 1.0)
		elif id != "" and C[id].t == "spell": v = ops_value(0, -1, C[id].get("cast", []), tg)
		elif tg.kind == "unit": v = unit_val(p[int(tg.side)].lanes[int(tg.lane)])
		if v > bv: bv = v; best = tg
	focus_on("hero:%d" % int(best.side) if best.kind == "hero" else "slot:[%d, %d]" % [int(best.side), int(best.lane)])

func activate(h: Dictionary) -> void:
	var a: String = h.act
	if a != "end": end_ask = false
	if not step.is_empty() and a in ["slot", "hand", "hero", "power", "attack", "end"]: return
	match a:
		"pick":
			if my_f == String(h.arg): focus_on("play:<null>")
			else: choose_f(String(h.arg))
		"play": start_game(my_f); _save_pick(); focus_on("keep:<null>")
		"setpw": my_pw = String(h.arg); _save_pick()
		"edit":
			_save_pick(); G.save()
			Tr.scene("res://cardbook.tscn")
		"speed": Cl.cg()["quick"] = not quick()
		"power":
			if sel == -2: sel = -1; return
			var w := why_not(-2)
			if w != "": tip(w); snd("cancel", -12.0); return
			if busy or turn != 0 or mode != "play" or not can_power(0): return
			var pts := power_targets(0)
			if pts.size() == 1 and pts[0].kind == "none": sel = -1; do_power(0, pts[0])
			else: sel = -2; aim()
		"keep": on_opening(false); focus_on("hand:0")
		"mull": on_opening(true); focus_on("hand:0")
		"leave":
			if mode == "play" and over == "": ask = "forfeit"; focus_on("stay:<null>")
			else: leave()
		"stay": ask = ""; focus_on("end:<null>")
		"forfeit": ask = ""; forfeit()
		"again": start_game(my_f); focus_on("keep:<null>")
		"deck": mode = "pick"; reward_msg = ""; focus_on("play:<null>")
		"back": leave()
		"attack": on_attack()
		"step": step_sel(int(h.arg))
		"stepgo": step_done()
		"end":
			if not busy and turn == 0 and mode == "play" and not attacked and attackers(0) > 0 and not end_ask:
				end_ask = true; tip("%d of your units can still attack. End turn again to pass." % attackers(0) if attackers(0) > 1 else "One of your units can still attack. End turn again to pass.")
				return
			end_ask = false
			on_end()
		"hand":
			var i: int = int(h.arg)
			inspect = {"hand": i}
			if busy or turn != 0 or mode != "play": return
			if sel == i: sel = -1; return
			var w2 := why_not(i)
			if w2 != "": sel = -1; tip(w2); snd("cancel", -12.0); return
			sel = i
			var ts := valid_targets(0, p[0].hand[i])
			if ts.size() == 1 and ts[0].kind == "none":
				sel = -1
				do_play(0, i, ts[0])
			else:
				tip("Choose a lane for %s." % C[p[0].hand[i]].n if ts[0].kind == "lane" else "Choose a target for %s." % C[p[0].hand[i]].n)
				aim()
		"slot", "hero":
			var tg := target_for(h)
			if sel != -1 and not tg.is_empty() and not busy and turn == 0 and mode == "play":
				var i2 := sel; sel = -1; inspect = {}
				if i2 == -2: do_power(0, tg)
				else:
					focus_on("hand:%d" % clampi(i2, 0, maxi(0, p[0].hand.size() - 2)))
					do_play(0, i2, tg)
				return
			if a == "slot":
				var s: int = int(h.arg[0]); var l: int = int(h.arg[1])
				var u = p[s].lanes[l]
				if u != null:
					inspect = {"side": s, "lane": l}
					# press your own ready unit to hold it back from this Attack
					if s == 0 and sel == -1 and u.ready and not busy and turn == 0 and not attacked and mode == "play":
						u.hold = not u.hold
						tip("%s stays back this turn." % C[u.id].n if u.hold else "%s will attack." % C[u.id].n)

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

# a win takes a card off the villager's own list, new to you while there are any left
func win_card(f: String) -> String:
	var pick: String = Cl.win_from(opp_id, f, rng)
	if pick == "":
		G.s.gold = int(G.s.gold) + 25
		return "You already own every %s card, so they pay 25g instead." % FAC_N[f]
	last_prize = pick; prizes.append(pick)
	return "New card for your %s deck: %s (%s)." % [FAC_N[f], C[pick].n, String(C[pick].r)]

var last_prize := ""

func _save_pick() -> void:
	var cg: Dictionary = Cl.cg()
	cg["f"] = my_f
	Cl.sub("pw")[my_f] = my_pw

# walking away from a game in play loses it
func forfeit() -> void:
	if over != "" or mode != "play": return
	over = "loss"; mode = "done"; busy = false; sel = -1
	msg = "You forfeit the game."
	if champ >= 0 or road: leave(); return
	if not test_mode and opp_id != "":
		G.card_reward(opp_id, "loss"); G.save()
	reward_msg = "You left the game to %s. It counts as a loss." % opp_name
	leave()

func leave() -> void:
	if test_mode: return
	if champ >= 0 or road:
		G.card_duel = {"tab": "road" if road else "champ", "at": champ}; G.save(); Tr.scene("res://cardroad.tscn"); return
	G.fight_result = {"msg": reward_msg.split("\n")[0] if reward_msg != "" else "You left the table."}
	G.card_duel = {}
	G.save()
	Tr.scene("res://world.tscn")

# ------------------------------------------------------------------ drawing
func _draw() -> void:
	if Art.txt_on: Art.txt.clear()
	hot.clear()
	_backdrop(my_f if mode == "pick" or p.size() < 2 else String(p[1].f), 0.26 if mode == "pick" else 0.42)
	if mode == "pick": _draw_pick(); sync_focus(); _draw_focus(); return
	var fc: Dictionary = {}
	if mode == "play" and turn == 0 and not busy and not attacked and String(hot_prev) == "attack:<null>" and attackers(0) > 0: fc = forecast(0)
	elif not step.is_empty(): fc = forecast(1)
	_draw_hero(1, fc); _draw_hero(0, fc)
	for s in 2:
		for l in LANES: _draw_slot(s, l, fc)
	_draw_rift()
	_draw_step()
	_draw_hand()
	_draw_info()
	_draw_buttons()
	_draw_splash()
	var seen := {}
	for f in fx:
		var a: float = clampf(1.4 - f.t * 1.1, 0.0, 1.0)
		var key := str(f.pos)
		seen[key] = int(seen.get(key, 0)) + 1
		var pos: Vector2 = f.pos + Vector2(0, -34.0 * f.t + 26.0 * (int(seen[key]) - 1) - 14.0)
		for o in [Vector2(2, 2), Vector2(-1, 1)]: _txt(String(f.text), pos + Vector2(-110, 0) + o, 220, 26, Color(0, 0, 0, a * 0.8), true, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(String(f.text), pos + Vector2(-110, 0), 220, 26, Color(f.col, a), true, HORIZONTAL_ALIGNMENT_CENTER)
	if show_card != "":
		draw_rect(INFO, Color(PANEL, 0.7))
		_draw_card(show_card, Rect2(INFO.position.x + 94, INFO.position.y + 12, 200, 309), true)
	if mode == "done": hot.clear(); _draw_done()
	if ask != "": hot.clear(); _draw_ask()
	sync_focus(); hot_prev = fkey
	_draw_focus()
var hot_prev := ""

# a spell's picture, large, for a moment as it's cast
var splash := {}
func _draw_splash() -> void:
	if splash.is_empty(): return
	var a: float = clampf(splash.t / 0.3, 0.0, 1.0)
	var grow: float = 1.0 - pow(1.0 - clampf((splash.d - splash.t) / 0.16, 0.0, 1.0), 2.0)
	var sz := Vector2(252, 280) * (0.72 + 0.28 * grow + 0.05 * (1.0 - a))
	var r := Rect2(Vector2(BX + 2 * SLOT_W + 1.5 * SLOT_GAP, 238) - sz * 0.5, sz)
	var col: Color = FAC_COL[C[splash.id].f]
	_glow(r.grow(90), Color(col, 0.55 * a))
	_picture(splash.id, r, Color(1, 1, 1, a), 0.5)
	draw_rect(Rect2(r.position.x, r.end.y - 36, r.size.x, 36), Color(PANEL, 0.82 * a))
	_txt(String(C[splash.id].n), Vector2(r.position.x, r.end.y - 34), r.size.x, 23, Color(BRASS, a), true, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(r, Color(col, a), false, 3.0)

func _button(k: String, label: String, on: bool, primary: bool = false) -> void: _btn(btn_r(k), k, null, label, on, primary, 21)

func _draw_pick() -> void:
	var cg: Dictionary = G.s.get("cg", {})
	_txt("Summonforge", Vector2(40, 8), 600, 50, BRASS, true)
	var sh: String = G.npc_sheet(opp_id) if G.NPCS.has(opp_id) else ""
	if sh != "":
		draw_set_transform(Vector2(1196, 118), 0.0, Vector2(2.4, 2.4)); Art.person(self, sh, Vector2.ZERO, Vector2.DOWN, false, t_ms); draw_set_transform(Vector2.ZERO)
	var rf := rival_f()
	if champ >= 0:
		var bq: Dictionary = Cl.M.bosses[champ]
		_cover(soft("cards/%s.png" % bq.id), Rect2(1150, 10, 92, 72), Color.WHITE, 0.2); draw_rect(Rect2(1150, 10, 92, 72), BRASS, false, 2.0)
		_txt("%s plays %s, on %d life." % [opp_name, FAC_N[rf], Cl.champ_life(champ, hard)], Vector2(334, 18), 800, 21, INK)
		_txt(_boon_text(String(bq.boon), false), Vector2(334, 46), 800, 18, BRASS)
	else: _txt("A game with %s, who plays %s." % [opp_name, FAC_N[rf]], Vector2(334, 18), 800, 21, INK)
	var w: int = int(cg.get("w", {}).get(opp_id, 0)); var lo: int = int(cg.get("l", {}).get(opp_id, 0))
	var left: int = Cl.missing(rf).size()
	if champ < 0: _txt("%s  Beat them and you win %s %s card%s" % ["Won %d, lost %d." % [w, lo] if w + lo > 0 else "Your first game together.", "an" if rf == "ember" else "a", FAC_N[rf], " (%d still to find)." % left if left > 0 else ", though you have them all."], Vector2(334, 46), 800, 17, MUTED)
	for i in FACS.size():
		var f: String = FACS[i]
		var r := Rect2(40 + i * 242, 88, 232, 232)
		var on: bool = f == my_f
		Art.panel(self, r, 0.9, on)
		var pic := Rect2(r.position + Vector2(8, 8), Vector2(216, 128))
		_cover(Art.tex("cards/bg_%s.png" % f), pic, Color.WHITE if on else Color(0.62, 0.64, 0.66), 0.7)
		draw_rect(Rect2(pic.position + Vector2(0, 88), Vector2(216, 40)), Color(0, 0, 0, 0.3))
		_draw_sprite(FAC_ICON[f], Rect2(r.position + Vector2(26, 12), Vector2(180, 122)), false, 0.0, 0, 1.0 if on else 0.75)
		if on: draw_rect(r.grow(2), FAC_COL[f], false, 4.0)
		_txt(FAC_N[f], r.position + Vector2(0, 134), 232, 30, FAC_COL[f], true, HORIZONTAL_ALIGNMENT_CENTER)
		_fit(FAC_TAG[f], r.position + Vector2(8, 170), 216, 16, INK)
		_fit("%d of %d cards  ·  Level %d" % [owned_specials(f).size(), POOLS[f].size(), Cl.mast_lv(f)], r.position + Vector2(8, 196), 216, 16, BRASS)
		draw_rect(Rect2(r.position + Vector2(20, 219), Vector2(192, 5)), Color(INK, 0.16)); draw_rect(Rect2(r.position + Vector2(20, 219), Vector2(192 * Cl.mast_part(f), 5)), BRASS)
		if Cl.mast_lv(f) >= 4: _gold(r)
		_hot(r, "pick", f)
	# every hero power for this deck, side by side
	if not POWERS[my_f].has(my_pw): my_pw = POWERS[my_f][0]
	_txt("Hero power", Vector2(42, 326), 300, 18, MUTED)
	var opts: Array = POWERS[my_f]
	var pwd: float = (1202.0 - 8.0 * (opts.size() - 1)) / opts.size()
	for i in opts.size():
		var q: Dictionary = POW[opts[i]]
		var pr := Rect2(40 + i * (pwd + 8.0), 352, pwd, 44)
		Art.button(self, pr, opts[i] == my_pw)
		_fit(String(q.n), pr.position + Vector2(5, 8), pwd - 10, 19, DARK if opts[i] == my_pw else INK)
		_hot(pr, "setpw", opts[i])
	var look: String = String(hot_at_prev_arg("setpw", my_pw))
	var pw: Dictionary = POW[look]
	_wrap("%s: %s" % [("%d energy" % int(pw.c)) if int(pw.pas) == 0 else "Free", String(pw.x)], Vector2(42, 402), 1190, 18, FAC_COL[my_f], 1)
	# the deck itself
	var dr := Rect2(40, 436, 860, 190)
	Art.panel(self, dr, 0.85, false)
	var rd: Dictionary = Cl.readout(my_f)
	var auto: bool = Cl.is_auto(my_f)
	var own: int = owned_specials(my_f).size()
	_txt("Your %s deck" % FAC_N[my_f], dr.position + Vector2(18, 8), 400, 26, FAC_COL[my_f], true)
	var line: String = "Thirty starter cards. Win some better ones." if own == 0 else ("Auto: %s, and starters for the rest." % ("all %d of your cards" % own if own <= 15 else "15 of your %d cards, dealt fresh each game" % own) if auto else "Your own list: %d of your cards, and starters for the rest." % int(rd.n))
	_wrap(line, dr.position + Vector2(18, 44), 470, 17, INK, 2)
	_wrap(Cl.advice(my_f), dr.position + Vector2(18, 90), 470, 17, MUTED, 2)
	_txt("%d units, %d spells, %d gear.  Average cost %.1f" % [int(round(rd.unit)), int(round(rd.spell)), int(round(rd.gear)), float(rd.avg)], dr.position + Vector2(18, 150), 470, 16, MUTED)
	_curve(rd.curve, Rect2(dr.position + Vector2(520, 20), Vector2(316, 150)), FAC_COL[my_f])
	_btn(Rect2(920, 436, 322, 90), "play", null, "Play", true, true, 32)
	var np: int = Cl.packs()
	_btn(Rect2(920, 536, 322, 42), "edit", null, "Card book" + ("  (%d pack%s to open)" % [np, "" if np == 1 else "s"] if np > 0 else ""))
	_btn(Rect2(920, 584, 157, 42), "speed", null, "Speed: %s" % ("fast" if quick() else "normal"), true, false, 17)
	_btn(Rect2(1085, 584, 157, 42), "leave", null, "Leave")
	_wrap("Put units in your four lanes, then Attack. Each one hits whatever is across from it, or the hero if that lane is empty. Take %s from %d life to 0.  %s" % [opp_name, 20 if champ < 0 else Cl.champ_life(champ, hard), Cl.mast_next(my_f)], Vector2(42, 642), 1190, 17, MUTED, 2)

# the argument of whatever's focused, if it's that kind of button; otherwise what's chosen
func hot_at_prev_arg(act: String, other): return fkey.substr(act.length() + 1) if fkey.begins_with(act + ":") and POWERS[my_f].has(fkey.substr(act.length() + 1)) else other

func _curve(cv: Array, r: Rect2, col: Color) -> void:
	var top := 1.0
	for v in cv: top = maxf(top, float(v))
	var w: float = r.size.x / 7.0
	for i in 7:
		var h: float = (r.size.y - 44.0) * float(cv[i]) / top
		var x: float = r.position.x + i * w
		draw_rect(Rect2(x + 4, r.end.y - 22 - h, w - 8, h), Color(col, 0.85))
		_txt("%d" % int(round(float(cv[i]))), Vector2(x, r.end.y - 42 - h), w, 15, INK, false, HORIZONTAL_ALIGNMENT_CENTER)
		_txt("7+" if i == 6 else str(i + 1), Vector2(x, r.end.y - 20), w, 16, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(r.position.x, r.end.y - 21), Vector2(r.end.x, r.end.y - 21), Color(INK, 0.3), 1.0)

func _aimed(act: String, arg) -> bool: return sel != -1 and not busy and not target_for({"act": act, "arg": arg}).is_empty()
func _pulse() -> float: return 0.6 + 0.4 * sin(t_ms / 160.0)

func _draw_hero(s: int, fc: Dictionary) -> void:
	var r := hero_r(s)
	var pl: Dictionary = p[s]
	if hero_hurt[s] > 0.0: r.position.x += sin(t_ms * 0.09) * 5.0 * hero_hurt[s] / 0.35
	Art.panel(self, r, 0.82, false)
	if hero_hurt[s] > 0.0: draw_rect(r, Color(DANGER, 0.45 * hero_hurt[s] / 0.35))
	_fit("You" if s == 0 else opp_name, r.position + Vector2(14, 4), 196, 20, INK, HORIZONTAL_ALIGNMENT_LEFT)
	if pl.boons.is_empty(): _txt("%s deck" % FAC_N[pl.f], r.position + Vector2(14, 28), 196, 15, FAC_COL[pl.f])
	elif pl.boons.size() == 1: _icon(pl.boons[0], Rect2(r.position + Vector2(13, 28), Vector2(20, 20))); _txt(String(Cl.M.boons[pl.boons[0]].n), r.position + Vector2(38, 28), 180, 15, BRASS)
	else: for i in pl.boons.size(): _icon(pl.boons[i], Rect2(r.position + Vector2(13 + i * minf(24.0, 192.0 / pl.boons.size()), 27), Vector2(22, 22)))
	if s == 0 and Cl.mast_lv(pl.f) >= 4: _gold(r)
	var life_col := DANGER if int(pl.life) <= 5 else INK
	_txt("%d" % maxi(0, int(pl.life)), r.position + Vector2(212, 0), 64, 42, life_col, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_txt("life", r.position + Vector2(282, 5), 60, 16, MUTED)
	if s == 1 and not fc.is_empty() and int(fc.hero) > 0:
		var kills: bool = sure_win(0)
		_txt("wins the game" if kills else "-%d" % int(fc.hero), r.position + Vector2(282, 27), 100, 17, HEAL if kills else BRASS)
	elif s == 0 and not step.is_empty():
		if int(fc.hero) > 0: _txt("-%d" % int(fc.hero), r.position + Vector2(282, 27), 100, 17, DANGER)
	elif s == 0 and turn == 0 and mode == "play":
		var inc: int = int(forecast(1, true).hero)
		if inc > 0: _txt("%d incoming" % inc, r.position + Vector2(282, 27), 100, 16, DANGER if inc >= int(pl.life) else MUTED)
	# energy pips
	var ex: float = r.position.x + 384
	_txt("%d/%d" % [int(pl.energy), int(pl.max_e)], Vector2(ex, r.position.y + 4), 70, 22, BRASS)
	_txt("energy", Vector2(ex + 54, r.position.y + 10), 60, 14, MUTED)
	for i in maxi(int(pl.max_e), int(pl.energy)): draw_rect(Rect2(ex + i * 11, r.position.y + 33, 8, 11), BRASS if i < int(pl.energy) else Color(BRASS, 0.22))
	_txt("Hand %d" % pl.hand.size(), r.position + Vector2(516, 6), 80, 16, DANGER if s == 0 and pl.hand.size() >= HAND_MAX else MUTED)
	_txt("Deck %d" % pl.deck.size(), r.position + Vector2(516, 27), 90, 16, DANGER if pl.deck.size() <= 3 else MUTED)
	var pw: Dictionary = POW[pl.pw]
	var br := Rect2(r.position.x + 594, r.position.y + 6, 212, 42)
	var on: bool = s == 0 and turn == 0 and not busy and mode == "play" and can_power(0)
	if s == 1 or (s == 0 and (_aimed("hero", 0) or not pl.boons.is_empty())): _hot(Rect2(r.position, Vector2(586, r.size.y)), "hero", s)
	Art.button(self, br, s == 0 and sel == -2)
	if on and sel != -2: draw_rect(br, BRASS, false, 2.0)
	var used: bool = pl.pw_used or int(pw.pas) == 1
	_fit("%s %s" % [pw.n, ("(always on)" if int(pw.pas) == 1 else ("(used)" if pl.pw_used else "(%d)" % pcost(s)))], br.position + Vector2(6, 8), br.size.x - 12, 18, DARK if s == 0 and sel == -2 else (BRASS if on else (Color(INK, 0.6) if used else INK)))
	_hot(br, "power" if s == 0 else "rpower")
	if _aimed("hero", s): draw_rect(Rect2(r.position, Vector2(586, r.size.y)).grow(1), Color(BRASS, _pulse()), false, 4.0)

func _draw_slot(s: int, l: int, fc: Dictionary) -> void:
	var r := slot_r(s, l)
	var u = p[s].lanes[l]
	var tgt := _aimed("slot", [s, l])
	draw_rect(r, Color(PANEL, 0.62))
	if tgt: draw_rect(r, Color(BRASS, 0.13 * _pulse()))
	draw_rect(r, Color(INK, 0.2), false, 1.0)
	_hot(r, "slot", [s, l])
	if u == null:
		var c := r.get_center()
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), Color(BRASS, 0.8) if tgt else Color(INK, 0.15))
		if tgt: draw_rect(r.grow(1), Color(BRASS, _pulse()), false, 3.0)
		return
	var col: Color = FAC_COL[C[u.id].f]
	var off := Vector2.ZERO
	if u.lunge > 0.0:
		var k: float = sin((1.0 - u.lunge / 0.35) * PI)
		off = (u.lunge_to - r.get_center()) * 0.35 * k
	if u.hurt > 0.0: off.x += sin(t_ms * 0.08) * 4.0
	if u.born > 0.0: off.y += (40.0 if s == 0 else -40.0) * pow(u.born / 0.4, 2.0)
	var rr := Rect2(r.position + off, r.size)
	var alpha := 1.0
	if u.dying > 0.0: alpha = clampf(u.dying / 0.5, 0.0, 1.0)
	elif u.born > 0.0: alpha = 1.0 - u.born / 0.5
	draw_rect(rr.grow(-1), Color(col.darkened(0.82), 0.94 * alpha))
	var painted: bool = is_picture(u.id)
	if painted:
		var pc: float = 0.5 if u.hold else 1.0
		_picture(u.id, rr.grow(-1), Color(pc, pc * (0.6 if u.hurt > 0.0 else 1.0), pc * (0.55 if u.hurt > 0.0 else 1.0), alpha), 0.22)
		draw_rect(Rect2(rr.position, Vector2(rr.size.x, 26)), Color(0.02, 0.05, 0.06, 0.6 * alpha)); draw_rect(Rect2(rr.position.x, rr.end.y - 32, rr.size.x, 32), Color(0.02, 0.05, 0.06, 0.5 * alpha))
	else: _glow(rr.grow(-1), Color(col, 0.5 * alpha))
	var live: bool = mode == "play" and u.dying <= 0.0
	var ready_glow: bool = live and s == turn and u.ready and not u.hold and not attacked and int(u.atk) > 0
	draw_rect(rr, Color(BRASS if ready_glow else col.darkened(0.2), alpha), false, 3.0 if ready_glow else 2.0)
	_fit(String(C[u.id].n), rr.position + Vector2(6, 5), rr.size.x - 12 - (14 if C[u.id].has("r") else 0), 16, Color(INK, alpha))
	var art_r := Rect2(rr.position + Vector2(6, 22), Vector2(rr.size.x - 12, rr.size.y - 40))      # as big as the lane allows; the keywords go over its feet
	var state := 0
	if u.dying > 0.0: state = 3
	elif u.hurt > 0.0: state = 2
	elif u.lunge > 0.0: state = 1
	if not painted: _draw_sprite(u.id, art_r, s == 1, float(u.uid) * 0.17, state, alpha * (0.55 if u.hold else 1.0), Color(1.0, 0.55, 0.5) if u.hurt > 0.0 else Color.WHITE)
	# keywords along the foot, between the two numbers; what doesn't fit is counted
	var kws: Array = u.kw.filter(func(k): return k != "shield" or u.shield)
	var kx: float = rr.position.x + 42
	for i in kws.size():
		var kt: String = KW_N.get(kws[i], kws[i])
		var kw: float = text_w(kt, 13) + 8.0
		if kx + kw > rr.end.x - (42 if i == kws.size() - 1 else 62): _txt("+%d" % (kws.size() - i), Vector2(kx, rr.end.y - 25), 24, 13, Color(BRASS, alpha)); break
		draw_rect(Rect2(kx, rr.end.y - 24, kw, 18), Color(0.02, 0.08, 0.08, 0.86 * alpha))
		_txt(kt, Vector2(kx + 4, rr.end.y - 24), kw, 13, Color(INK, alpha))
		kx += kw + 3
	_stat(Rect2(rr.position.x + 5, rr.end.y - 28, 34, 24), "%d" % atk_of(u, s), Color(BRASS if int(u.atk) <= int(C[u.id].a) else HEAL, alpha), DARK)
	var hurt: bool = int(u.hp) < int(u.maxhp)
	_stat(Rect2(rr.end.x - 39, rr.end.y - 28, 34, 24), "%d" % maxi(0, int(u.hp)), Color(DANGER if hurt else (HEAL if int(u.maxhp) > int(C[u.id].h) else INK), alpha), Color.WHITE if hurt else PANEL)
	if u.shield: draw_rect(rr.grow(-4), Color(0.75, 0.92, 1.0, 0.75 * alpha), false, 3.0)
	if C[u.id].has("r"): draw_rect(Rect2(rr.end.x - 14, rr.position.y + 5, 9, 9), Color(RAR_COL[String(C[u.id].r)], alpha))
	var sy: float = rr.position.y + 28
	for st in [["burn", "Burning", Color("ec6a3f")], ["poison", "Poisoned", Color("74bb63")]]:
		if u[st[0]]:
			var sw: float = text_w(st[1], 13) + 10
			draw_rect(Rect2(rr.position.x + 5, sy, sw, 18), Color(st[2], 0.92 * alpha))
			_txt(st[1], Vector2(rr.position.x + 10, sy), sw, 13, PANEL)
			sy += 20
	if u.frozen or u.chilled: draw_rect(rr.grow(-1), Color(0.53, 0.84, 1.0, 0.24 * alpha))
	if not u.gear.is_empty() and live:
		for i in mini(3, u.gear.size()): _draw_sprite(String(u.gear[-1 - i]), Rect2(rr.end.x - 30, rr.position.y + 48 + i * 25, 24, 24), false, 0.0, 0, alpha)
	var chip := ""
	var cc: Color = Color(MUTED, 0.95)
	if live and s == 0 and turn == 0 and not attacked:
		if u.hold: chip = "Held back"
		elif ready_glow:
			var t := find_target(0, l)
			chip = "Hits the hero" if t.kind == "hero" else ("Guard blocks" if t.get("guard", false) else "Fights"); cc = BRASS
		elif u.chilled and not u.ready: chip = "Frozen"; cc = Color("86d6ff")
		elif not u.ready: chip = "Next turn"
	elif live and (u.frozen or (u.chilled and not u.ready)): chip = "Frozen"; cc = Color("86d6ff")
	if chip != "":
		var cw: float = text_w(chip, 14) + 14
		var cr := Rect2(rr.end.x - cw - 6.0, rr.position.y + 27, cw, 19)      # (v3.6.1: under the name. Sat on the edge above it, it ran into the line between the lanes)
		draw_rect(cr, cc); _txt(chip, cr.position + Vector2(7, 0), cw, 14, PANEL)
	# what the attack would do to it, while the pointer's on Attack
	var fk := "%d:%d" % [s, l]
	if not fc.is_empty() and fc.u.has(fk):
		var e: Array = fc.u[fk]
		var t2: String = "Falls" if e[1] else ("-%d" % int(e[0]) if int(e[0]) > 0 else "No harm")
		var tw: float = text_w(t2, 20) + 18
		var tr := Rect2(rr.get_center().x - tw * 0.5, rr.get_center().y - 14, tw, 28)
		draw_rect(tr, Color(PANEL, 0.9)); draw_rect(tr, DANGER if e[1] else BRASS, false, 2.0)
		_txt(t2, tr.position + Vector2(9, 1), tw, 20, DANGER if e[1] else INK)
	if tgt: draw_rect(rr.grow(1), Color(BRASS, _pulse()), false, 4.0)

func _draw_rift() -> void:
	var y := 226.0
	_txt("Round %d" % maxi(round_n, 1), Vector2(BX, y - 3), 120, 22, BRASS, true)
	var right: float = BX + 814.0
	if mode == "play" and p.size() == 2:
		# blocks left, theirs then yours, and how long until the Rift
		var bt := "Blocks  you %d  them %d" % [blocks_left(0), blocks_left(1)]
		var bw: float = text_w(bt, 15) + 14.0
		_txt(bt, Vector2(right - bw, y + 1), bw, 15, MUTED); right -= bw + 8.0
		if rift_on() and rift_age(0) >= -3:
			var rt := ("Rift  -%d a turn" % rift_dmg(0)) if rift_dmg(0) > 0 else "Rift in %d" % -rift_age(0)
			var rw: float = text_w(rt, 15) + 16.0
			draw_rect(Rect2(right - rw, y - 1, rw, 22), Color("ec6a3f", 0.9 if rift_dmg(0) > 0 else 0.35)); _txt(rt, Vector2(right - rw + 8, y + 1), rw, 15, PANEL if rift_dmg(0) > 0 else INK); right -= rw + 8.0
	_fit(msg, Vector2(BX + 112, y - 1), right - BX - 116.0, 18, INK, HORIZONTAL_ALIGNMENT_LEFT)

# two arrows between each pair of your lanes that can be swapped
func _draw_step() -> void:
	if step.is_empty(): return
	for k in step.opts:
		var c: Vector2 = (slot_c(0, k) + slot_c(0, k + 1)) * 0.5
		var on: bool = int(step.sel) == int(k)
		var fo: bool = fkey == "step:%d" % int(k)
		draw_circle(c + Vector2(0, 2), 25.0, Color(0, 0, 0, 0.5)); draw_circle(c, 24.0, BRASS if on else PANEL); draw_arc(c, 24.0, 0, TAU, 32, BRASS, 4.0 if fo else 2.5, true)
		var ic: Color = DARK if on else BRASS
		for d in [[-1.0, -6.0], [1.0, 6.0]]:
			draw_line(c + Vector2(-11, d[1]), c + Vector2(11, d[1]), ic, 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(15.0 * d[0], d[1]), c + Vector2(7.0 * d[0], d[1] - 6.0), c + Vector2(7.0 * d[0], d[1] + 6.0)]), ic)
		_hot(Rect2(c - Vector2(26, 26), Vector2(52, 52)), "step", int(k))

func _draw_hand() -> void:
	var h: Array = p[0].hand
	if h.is_empty() and mode == "play": _txt("Your hand is empty. You draw a card at the start of your turn.", Vector2(BX, 570), 1232, 18, Color(MUTED, 0.8), false, HORIZONTAL_ALIGNMENT_CENTER)
	for i in h.size():
		var r := hand_r(i, h.size())
		for e in slide: if int(e[0]) == i: r.position += Vector2(160, 40) * pow(clampf(e[1] / 0.3, 0.0, 1.0), 2.0)
		var can: bool = (turn == 0 and not busy and mode == "play" and playable(0, i)) or mode == "open"
		_draw_card(String(h[i]), r, can, i == sel)
		if can and i != sel and mode == "play": draw_rect(r.grow(2), Color(BRASS, 0.55), false, 2.0)
		_hot(r, "hand", i)

# the side panel reads out whatever the pointer is on; with nothing to read, what has happened lately
func _draw_info() -> void:
	Art.panel(self, INFO, 0.85, false)
	var at := INFO.position + Vector2(16, 10)
	var w := INFO.size.x - 32
	var h := {}
	for x in hot: if hkey(x) == fkey: h = x
	var act: String = String(h.get("act", ""))
	if not step.is_empty() and act in ["step", "stepgo", ""]:
		_txt("%s attacks" % opp_name, at, w, 28, DANGER, true)
		var hit: int = int(forecast(1).hero)
		var fall := 0
		var fs := forecast(1)
		for k in fs.u: if String(k).begins_with("0:") and fs.u[k][1]: fall += 1
		var sy := _wrap("Swap two neighbouring lanes, or stand as you are. You have %d %s left this game." % [blocks_left(0), "block" if blocks_left(0) == 1 else "blocks"], at + Vector2(0, 44), w, 17, INK) + 10
		sy = _wrap(("%d damage gets to you." % hit) if hit > 0 else "Nothing gets to you.", Vector2(at.x, sy), w, 20, DANGER if hit > 0 else HEAL) + 4
		if fall > 0: sy = _wrap("You lose %d %s." % [fall, "unit" if fall == 1 else "units"], Vector2(at.x, sy), w, 18, DANGER) + 4
		_wrap("Pick an arrow to try a swap. Pick it again to put it back.", Vector2(at.x, sy + 8), w, 16, MUTED)
		return
	if act == "hand" and int(h.arg) < p[0].hand.size():
		var i: int = int(h.arg)
		var y := _card_words(String(p[0].hand[i]), at, w, null, INFO.end.y - 30)
		var wn := why_not(i)
		if wn != "" and turn == 0 and not busy: _wrap(wn, Vector2(at.x, maxf(y + 2, INFO.end.y - 32)), w, 16, DANGER, 1)
		return
	if act == "slot" and p[int(h.arg[0])].lanes[int(h.arg[1])] != null:
		var s: int = int(h.arg[0])
		var u = p[s].lanes[int(h.arg[1])]
		var y2 := _card_words(u.id, at, w, u, INFO.end.y - 40)
		var notes: Array = []
		if not u.gear.is_empty(): notes.append(["Wearing " + ", ".join(u.gear.map(func(g): return String(C[g].n))) + ".", INK])
		if u.burn: notes.append(["Burning: takes 2 damage when its turn starts.", Color("ec6a3f")])
		if u.poison: notes.append(["Poisoned: takes 1 damage each time its turn starts.", Color("74bb63")])
		if u.frozen: notes.append(["Frozen: it will miss its next attack.", Color("86d6ff")])
		if s == 0 and turn == 0 and not attacked and u.ready and mode == "play": notes.append([("Press again to send it in." if u.hold else "Press to hold it back from this attack."), BRASS])
		for n in notes: if y2 < INFO.end.y - 22: y2 = _wrap(n[0], Vector2(at.x, y2), w, 15, n[1], 2)
		return
	if act == "hero" and not p[int(h.arg)].boons.is_empty() or (act in ["power", "rpower"] and not p[0 if act == "power" else 1].boons.is_empty()):
		var bs: int = int(h.arg) if act == "hero" else (0 if act == "power" else 1)
		var by := at.y
		if act != "hero":
			var bp: Dictionary = POW[p[bs].pw]
			_txt(String(bp.n), at, w, 24, FAC_COL[p[bs].f], true); by = _wrap("%s%s" % ["" if int(bp.pas) == 1 else "%d energy. " % pcost(bs), String(bp.x)], at + Vector2(0, 32), w, 16, INK) + 8
		_boon_list(p[bs].boons, bs == 0, Vector2(at.x, by), w, INFO.end.y - 14)
		return
	if act == "power" or act == "rpower":
		var ps: int = 0 if act == "power" else 1
		var pw: Dictionary = POW[p[ps].pw]
		_txt(String(pw.n), at, w, 28, FAC_COL[p[ps].f], true)
		_txt("%s hero power%s" % [("Your" if ps == 0 else opp_name + "'s"), ("" if int(pw.pas) == 1 else ", %d energy, once a turn" % pcost(ps))], at + Vector2(0, 36), w, 16, MUTED)
		var y3 := _wrap(String(pw.x), at + Vector2(0, 66), w, 18, INK)
		if ps == 0 and why_not(-2) != "" and int(pw.pas) == 0: _wrap(why_not(-2), Vector2(at.x, y3 + 10), w, 16, DANGER)
		return
	if mode == "open":
		_txt("Opening hand", at, w, 28, BRASS, true)
		var y4 := _wrap(msg, at + Vector2(0, 44), w, 18, INK)
		if not p[1].boons.is_empty(): y4 = _boon_list(p[1].boons, false, Vector2(at.x, y4 + 8), w, INFO.end.y - 90)
		_wrap("Keep these cards, or put them back once and draw the same number again.", Vector2(at.x, y4 + 10), w, 17, MUTED)
		return
	if round_n <= 1 and act != "hero":
		_txt("How to play", at, w, 28, BRASS, true)
		var y := at.y + 40
		for t in ["Pick a card, then a lane or a target. New units wait a turn before they attack, unless they have Rush.", "Attack sends every ready unit at once, lane by lane. Press a ready unit first to hold it back.", "When you're attacked you can swap two neighbouring lanes, twice a game. So can they.", "Energy refills and grows by one each turn, up to 10.",
			"%s and %s step through your hand. %s jumps to Attack, %s to your power." % [Inp.glyph("slot_prev"), Inp.glyph("slot_next"), Inp.glyph("attack"), Inp.glyph("block")] if Inp.pad_last else "Right-click or Esc puts a card back."]:
			y = _wrap(t, Vector2(at.x, y), w, 17, INK if y < INFO.position.y + 210 else MUTED) + 7
		return
	_txt("So far", at, w, 28, BRASS, true)
	var ly := INFO.end.y - 40.0
	for i in range(logl.size() - 1, -1, -1):
		var ls: Array = lines_of(String(logl[i]), w, 16)
		if ly - (ls.size() - 1) * 19.0 < INFO.position.y + 46: break
		for q in range(ls.size() - 1, -1, -1):
			_txt(ls[q], Vector2(at.x, ly), w, 16, Color(BRASS, 0.9) if String(logl[i]).ends_with("turn.") or String(logl[i]).ends_with("turn") else (INK if i >= logl.size() - 4 else Color(MUTED, 0.95))); ly -= 19.0
		ly -= 5.0

func _draw_buttons() -> void:
	_button("leave", "Leave" if mode != "play" else "Forfeit", true)
	_btn(btn_r("speed"), "speed", null, "Speed: %s" % ("fast" if quick() else "normal"), true, false, 18)
	if mode == "open":
		_button("keep", "Keep hand", true, true); _button("mull", "Redraw", true)
	elif not step.is_empty(): _button("stepgo", "Stand as you are" if int(step.sel) < 0 else "Swap lanes %d and %d" % [int(step.sel) + 1, int(step.sel) + 2], true, true)
	elif mode == "play":
		var my := turn == 0 and not busy
		var n := attackers(0)
		var can: bool = my and not attacked and n > 0
		_button("attack", "Attack with %d" % n if can else ("Attacked" if attacked and turn == 0 else "Attack"), can, true)
		_button("end", "End turn" if turn == 0 else "Their turn", my, not can)

func _draw_done() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.06, 0.06, 0.78))
	var show: Array = prizes.slice(0, 3)
	var r := Rect2(240, 70, 800, 580)
	Art.panel(self, r, 0.97, true)
	_txt({"win": "Victory", "loss": "Defeat", "draw": "A draw"}[over], Vector2(r.position.x, 82), 800, 62, (BRASS if over == "win" else (DANGER if over == "loss" else INK)), true, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 164.0
	for part in (reward_msg if reward_msg != "" else msg).split("\n"):
		for l in lines_of(part, 700, 19): _txt(l, Vector2(290, y), 700, 19, INK, false, HORIZONTAL_ALIGNMENT_CENTER); y += 25
	if not show.is_empty():
		var ch: float = minf(300.0, 560.0 - y)
		var cw: float = ch * CARD_W / CARD_H
		var x0: float = 640.0 - (cw * show.size() + 20.0 * (show.size() - 1)) * 0.5
		for i in show.size():
			var cr := Rect2(x0 + i * (cw + 20.0), y + 12, cw, ch)
			var g: float = 0.5 + 0.5 * sin(t_ms / 300.0 + i)
			_glow(cr.grow(44), Color(RAR_COL[String(C[show[i]].r)], 0.35 + 0.35 * g))
			_draw_card(show[i], cr, true)
	else:
		_txt("Round %d.  You %d life, %s %d." % [round_n, maxi(0, int(p[0].life)), opp_name, maxi(0, int(p[1].life))], Vector2(290, y + 16), 700, 18, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
		if over == "loss": _wrap("The next road starts fresh, with a new deck and new stops." if road else "Change your deck or your hero power and try again: there's no limit on games, and a loss costs nothing.", Vector2(400, y + 60), 480, 18, MUTED)
	for b in ([["back", "Back to the road", 520.0, true]] if road else [["again", "Play again", 268.0, true], ["deck", "Change deck", 520.0, false], ["back", "Champions" if champ >= 0 else "Back to the valley", 772.0, false]]): _btn(Rect2(b[2], 588, 240, 48), b[0], null, b[1], true, b[3])

func _draw_ask() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.06, 0.06, 0.7))
	var r := Rect2(390, 250, 500, 200)
	Art.panel(self, r, 0.98, true)
	_txt("Leave this fight?" if road else "Forfeit this game?", Vector2(390, 262), 500, 34, BRASS, true, HORIZONTAL_ALIGNMENT_CENTER)
	_wrap("This fight starts over from the beginning when you come back." if road else (("You can take on %s again whenever you like." if champ >= 0 else "It counts as a loss to %s. You can play them again whenever you like.") % opp_name), Vector2(420, 314), 440, 18, INK)
	_btn(Rect2(414, 384, 220, 48), "stay", null, "Keep playing", true, true); _btn(Rect2(646, 384, 220, 48), "forfeit", null, "Forfeit")

# ------------------------------------------------------------------ screenshots
func texts_every() -> void:      # dev: --shot=every --texts: every card there is, held and in a lane, read in the side panel
	Art.txt_on = true; mode = "play"; turn = 0; round_n = 4; p[0].energy = 10; var n := 0; busy = false
	for id in C:
		p[0].hand = [id]; hand_seen = 1; focus_on("hand:0"); await get_tree().process_frame; await txt_look("held " + id); n += 1
		if C[id].t == "unit":
			for l in LANES: p[0].lanes[l] = null
			put(0, 0, id).born = 0.0; var u = p[0].lanes[0]; u.burn = true; u.poison = true; u.frozen = true; u.ready = true; equip(0, 0, "bow"); equip(0, 0, "oakshield"); fx.clear()
			focus_on("slot:[0, 0]"); await get_tree().process_frame; await txt_look("lane " + id); n += 1
	for f in FACS:
		for pw in POWERS[f]: p[0].f = f; p[0].pw = pw; focus_on("power:<null>"); await get_tree().process_frame; await txt_look("power " + pw); n += 1
	print("TEXTS every: %d looks" % n); get_tree().quit()

func _shot(name: String) -> void:
	Inp.rb = -1   # screenshots never need the first-launch controller card
	opp_id = "brann"; opp_name = String(G.NPCS[opp_id].n)
	rng.seed = 7
	fast = true
	var own := {}
	for id in POOLS["grove"].slice(0, 30): own[id] = 1
	G.s["cg"] = {"own": own}
	choose_f("grove")
	mouse_mode = false; focus_on("play:<null>")
	if name in ["cpick", "copen", "cboard"]: champ = 5; opp_name = String(Cl.M.bosses[5].n); G.s.cg["mx"] = {"grove": 31, "ember": 8}
	if name in ["rboard", "rdone"]:
		Cl.road_new("grove", "pw_overgrowth", 1, rng); var r := Cl.run()
		r.relics = ["web", "bulwark", "leech", "forge", "thrift"]; r.map[0][0] = {"l": 0, "t": "elite", "f": "ember", "pw": "pw_kindle", "bn": "kindled"}; r.row = 0; r.lane = 0; r.path = [0]; r.st = "fight"; r.deck = ["spiderq", "kraken", "phoenix", "gv_oakwarden", "my_hare", "c_golem", "thornling", "archer", "boar", "gl_moss"]
		road = true; foe = Cl.road_foe(rng); opp_name = String(foe.n); G.s.cg["mx"] = {"grove": 31}
	if name in ["pick", "cpick"]: fast = false; _shot_save("shot_cards_" + name); return
	start_game("grove")
	if name in ["open", "copen"]: fast = false; focus_on("hand:2" if name == "open" else "keep:<null>"); _shot_save("shot_cards_" + name); return
	if name == "rboard":
		mode = "play"; turn = 0; round_n = 4; p[0].energy = 8; p[0].max_e = 8; p[0].hand = ["spiderq", "kraken", "phoenix", "my_hare", "c_golem"]
		for e in [[0, 1, "gl_moss"], [0, 2, "my_shogun"], [1, 1, "dragon"], [1, 2, "my_serpent"]]: put(e[0], e[1], e[2]).born = 0.0
		fast = false; hand_seen = 5; focus_on("rpower:<null>"); _shot_save("shot_cards_rboard"); return
	if name == "rdone":
		mode = "play"; p[1].life = 0; test_mode = true; check_win(); test_mode = false; fast = false; _shot_save("shot_cards_rdone"); return
	if name == "every": texts_every(); return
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
	busy = false; fast = false; hand_seen = p[0].hand.size()
	if name in ["attack", "unit", "hit", "rival"]:
		for e in [[0, 0, "gv_titan"], [0, 1, "griffin"], [0, 3, "gr_satyr1"], [1, 0, "sg_oni"], [1, 2, "lg_mummy"], [1, 3, "hound"]]:
			p[e[0]].lanes[e[1]] = new_unit(e[2]); p[e[0]].lanes[e[1]].born = 0.0; p[e[0]].lanes[e[1]].ready = true
		p[1].lanes[2].burn = true; p[1].lanes[2].frozen = true; p[0].lanes[3].hp = 2; attacked = false
		equip(0, 0, "bow"); equip(0, 0, "oakshield"); fx.clear()
	match name:
		"board": focus_on("end:<null>")
		"hand": focus_on("hand:2")
		"attack":
			focus_on("attack:<null>"); hot_prev = "attack:<null>"
		"aim": p[0].energy = 10; for i in p[0].hand.size(): if C[p[0].hand[i]].t == "gear" or C[p[0].hand[i]].t == "unit": activate({"act": "hand", "arg": i}); break
		"unit": for l in LANES: if p[0].lanes[l] != null: focus_on("slot:[0, %d]" % l)
		"rival": show_card = "my_dragon"; msg = "%s plays %s" % [opp_name, C[show_card].n]; focus_on("end:<null>")
		"hit": deal_unit(1, 1, 3); deal_hero(1, 4); float_at(slot_c(1, 1), "Burning", Color("ec6a3f")); deal_hero(0, 2)
		"ask": activate({"act": "leave", "arg": null})
		"block", "blocked":
			steps_on = true; turn = 1; busy = true; round_n = 9
			for l in LANES: p[0].lanes[l] = null; p[1].lanes[l] = null
			for e in [[0, 0, "gv_titan"], [0, 1, "wolf"], [0, 2, "dq_mossback"], [1, 0, "sg_oni"], [1, 1, "dq_rex"], [1, 3, "hound"]]: put(e[0], e[1], e[2]).born = 0.0; p[e[0]].lanes[e[1]].ready = true
			for s in 2: p[s].turns = 9
			fx.clear(); combat(1)
			if name == "blocked": step_sel(int(step.opts[-1])); focus_on("step:%d" % int(step.opts[-1]))
		"new": p[0].hand = ["dq_highherd", "dq_winterbow", "dq_moonpetal", "dq_hollow", "dq_palefur"]; hand_seen = 5; focus_on("hand:1")
		"done": test_mode = true; p[1].life = 0; prizes = ["fp_bear", "fp_hart"]; over = "win"; mode = "done"; reward_msg = "You beat Brann the Smith at Summonforge.  +60g\nNew card for your Ember deck: %s." % C["fp_bear"].n; focus_on("again:<null>")
	if name == "hit": await get_tree().create_timer(0.02).timeout
	_shot_save("shot_cards_%s" % name)

# --padplay: a whole game through real pad events and nothing else, at the speed a person would see (dev only)
func padplay() -> void:
	Inp.rb = -1; rng.randomize()
	if road: start_road()
	else: opp_id = "wren"; opp_name = String(G.NPCS[opp_id].n); G.s["cg"] = {"quick": true}
	await get_tree().create_timer(1.0).timeout
	if not road: focus_on("play:<null>"); await frames()
	if not road: await pad(JOY_BUTTON_A)
	print("PAD opening: ", mode)
	await pad(JOY_BUTTON_A)
	var presses := 0; var idle := 0
	while mode != "done" and presses < 1500 and idle < 600:
		if busy or turn != 0: idle += 1; await get_tree().create_timer(0.05).timeout; continue
		idle = 0
		var i := -1
		for k in p[0].hand.size(): if playable(0, k): i = k; break
		var goal: String = "hand:%d" % i if i >= 0 else ""
		if goal == "": await pad(JOY_BUTTON_X); presses += 1
		else:
			for t in 10:
				if fkey == goal: break
				await pad(JOY_BUTTON_RIGHT_SHOULDER); presses += 1
		await pad(JOY_BUTTON_A); presses += 1
		if sel >= 0: await pad(JOY_BUTTON_A); presses += 1
	print("PAD finished: %s, %s, round %d, %d presses, waited %d" % [mode, over, round_n, presses, idle])
	await get_tree().create_timer(0.5).timeout
	print("PAD end screen: ", hot.map(func(h): return h.act), " pointer on ", fkey)
	if road: await pad(JOY_BUTTON_A); return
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

# --cardsim=<games> [--simseed=n] [--simout=path]: every faction against every other with random collections and powers.
# Writes, per card: decks it was in, wins, times drawn, wins when drawn, times played, wins when played, and how often it
# was still in hand at the end after two or more turns when there was the energy for it.
func cardsim(n: int, a: PackedStringArray) -> void:
	fast = true
	var sd := 1
	var out := "/tmp/cardsim.json"
	for x in a:
		if x.begins_with("--simseed="): sd = int(x.substr(10))
		if x.begins_with("--simout="): out = x.substr(9)
		if x.begins_with("--simskip="): for f in FACS: POOLS[f] = POOLS[f].filter(func(id): return not String(id).begins_with(x.substr(10)))      # leave a batch of cards out: what are they doing to the balance?
	var st := {}
	var mu := {}
	var rounds := 0; var firsts := 0; var done := 0; var decked := 0; var long := 0
	for g in n:
		rng.seed = sd * 1000003 + g
		var fs: Array = [FACS[g % 5], FACS[(g / 5) % 5]]
		p = []
		for s in 2:
			var sp: Array = POOLS[fs[s]].duplicate(); _shuffle(sp)
			p.append(mk_player(fs[s], sp.slice(0, 15 if g % 2 == 0 else 8), POWERS[fs[s]][rng.randi_range(0, POWERS[fs[s]].size() - 1)]))
		over = ""; round_n = 0; first = (g / 25) % 2
		p[1 - first].second = true
		var decks: Array = [{}, {}]
		var drawn: Array = [{}, {}]
		var played: Array = [{}, {}]
		var idle: Array = [{}, {}]
		for s in 2: for id in p[s].deck: decks[s][id] = true
		draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
		mode = "play"
		var s2 := first
		for t in 80:
			start_turn(s2)
			await settle()
			if check_win(): break
			for id in p[s2].hand: drawn[s2][id] = true
			for k in 14:
				var m := best_move(s2)
				if not m.has("i"): break
				played[s2][p[s2].hand[int(m.i)]] = true
				await do_play(s2, int(m.i), m.tg)
				if over != "": break
				for id in p[s2].hand: drawn[s2][id] = true
			if over != "": break
			for id in p[s2].hand:
				if int(C[id].c) <= int(p[s2].max_e): idle[s2][id] = int(idle[s2].get(id, 0)) + 1
			var ptg := ai_power_target(s2)
			if not ptg.is_empty(): await do_power(s2, ptg)
			if over != "": break
			for l in LANES:
				var u = p[s2].lanes[l]
				if u != null and u.ready and ai_should_hold(s2, l): u.hold = true
			await combat(s2)
			for l in LANES: if p[s2].lanes[l] != null: p[s2].lanes[l].hold = false
			if over != "" or check_win(): break
			s2 = 1 - s2
		if over == "": long += 1; continue
		done += 1; rounds += round_n
		if p[0].decked or p[1].decked: decked += 1
		var w: Array = [1.0 if over == "win" else (0.5 if over == "draw" else 0.0)]
		w.append(1.0 - float(w[0]))
		firsts += 1 if w[first] == 1.0 else 0
		if fs[0] != fs[1]:
			for s in 2:
				var mk: String = "%s v %s" % [fs[s], fs[1 - s]]
				if not mu.has(mk): mu[mk] = [0, 0.0]
				mu[mk][0] += 1; mu[mk][1] += w[s]
		for s in 2:
			for id in decks[s]:
				if not st.has(id): st[id] = [0, 0.0, 0, 0.0, 0, 0.0, 0]
				var r: Array = st[id]
				r[0] += 1; r[1] += w[s]
				if drawn[s].has(id): r[2] += 1; r[3] += w[s]
				if played[s].has(id): r[4] += 1; r[5] += w[s]
				if int(idle[s].get(id, 0)) >= 2 and not played[s].has(id): r[6] += 1
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"cards": st, "match": mu, "games": done, "rounds": rounds, "first": firsts, "decked": decked, "unfinished": long}))
	print("CARDSIM games %d, mean rounds %.1f, first player wins %.1f%%, decked out %.2f%%, unfinished %d" % [done, float(rounds) / done, 100.0 * firsts / done, 100.0 * decked / done, long])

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

# the rules tests below count on these numbers, so a re-tune of the real cards can't break them
const TEST_STATS := {"duelist": {"a": 3, "h": 3, "kw": []}, "thornling": {"a": 1, "h": 3, "kw": ["guard"]}, "boar": {"a": 3, "h": 3, "kw": []}, "archer": {"a": 2, "h": 3, "kw": ["reach"]}, "stag": {"a": 4, "h": 4, "kw": []}, "priest": {"a": 2, "h": 5, "kw": []}, "bat": {"a": 2, "h": 3, "kw": ["flying", "drain"]}, "wraith": {"a": 3, "h": 3, "kw": ["drain", "shield"]}, "dawn_acolyte": {"a": 1, "h": 3, "kw": ["renew"]}, "dn_raptor": {"a": 2, "h": 2, "kw": ["rush"]}, "an_fox": {"a": 3, "h": 2, "kw": ["rush", "kin"]}, "an_rabbit": {"a": 1, "h": 2, "kw": ["kin"]}, "an_bear": {"a": 3, "h": 5, "kw": ["kin"]}}
func selftest() -> void:
	fast = true; steps_on = false
	var real := {}
	for id in TEST_STATS: real[id] = C[id].duplicate(); C[id] = C[id].duplicate(); for k in TEST_STATS[id]: C[id][k] = TEST_STATS[id][k]
	rng.seed = 3
	check("all 544 cards loaded (5 starter decks, 454 specials, tokens)", C.size() == 544)
	var npool := 0
	for f in FACS: npool += POOLS[f].size()
	check("454 specials to win from the villagers", npool == 454)
	check("28 hero powers", POW.size() == 28)
	var ok_art := true
	for id in C:
		if Art.tex("cards/%s.png" % id) == null: ok_art = false; print("  no art: " + id)
	check("every card has its picture", ok_art)
	for f in FACS: check("%s deck is 30 cards" % f, build_deck(f).size() == 30)
	var every_fx := true
	var known: Array = ["hit", "siphon", "atk_all", "dmg_enemies", "dmg_enemies_kw", "dmg_enemies_across", "dmg_across", "dmg_toughest", "freeze_across", "freeze_enemies", "status_across", "status_enemies", "cure", "ramp_draw", "max_energy", "buff", "buff_others", "buff_burrow_others", "buff_kw", "tribe_buff", "kw_others", "ready_others", "heal_draw", "sac_draw", "destroy", "destroy_across", "destroy_across_hp_le", "destroy_best_atk_le", "bounce", "bounce_best", "bounce_enemies_atk_le", "repair", "draw", "heal_all", "heal_hero", "heal_units", "power_ready", "salvage", "salvage_draw", "critters", "summon_adj", "summon_adj_one", "summon_here", "reborn", "dmg_hero"]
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
	check("Reach blocks a flyer", p[1].life == LIFE and rch.hp == int(C.archer.h) - 2)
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
	# 300 games each is good to about three points; --powersim plays 1000 (v1.2: all 28 land between 53% and 63%)
	check("every hero power is worth having and none runs away with it (lowest %s %.0f%%, highest %s %.0f%%)" % [lo_n, lo, hi_n, hi], lo >= 49.0 and hi <= 67.0)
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
	for id in real: C[id] = real[id]
	Cl._tags.clear()
	await selftest_v12()
	await selftest_art()
	await selftest_v14()
	await selftest_v20()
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

# ---- v1.2: the whole life of a card, from finding it to playing it
# every button on the screen can be reached with the d-pad, from the first one and from the last
func reach_all(n: Node) -> bool:
	for start in [0, n.hot.size() - 1]:
		var seen := {start: true}
		var q: Array = [start]
		while not q.is_empty():
			var at: int = q.pop_back()
			for v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				n.focus = at; n.fkey = n.hkey(n.hot[at])
				n.move_focus(v)
				if not seen.has(n.focus): seen[n.focus] = true; q.append(n.focus)
		if seen.size() < n.hot.size():
			for i in n.hot.size(): if not seen.has(i): print("  can't reach %s" % n.hkey(n.hot[i]))
			return false
	return true

func frames(n: int = 2) -> void: for i in n: await get_tree().process_frame

# every card has a picture of its own, and the frames, backdrops and card back are there
func selftest_art() -> void:
	var gone: Array = []
	var seen := {}
	var twins: Array = []
	var tall := true
	for id in C:
		var tex: Texture2D = Art.tex("cards/%s.png" % id)
		if tex == null: gone.append(id); continue
		var img: Image = tex.get_image()
		var hx: int = hash(img.get_data())
		if seen.has(hx): twins.append([id, seen[hx]])
		seen[hx] = id
		var a: Dictionary = C[id].art
		if int(a.get("sheet", 0)) == 1 and (img.get_width() % 5 != 0 or img.get_height() % 4 != 0 or float(a.get("ar", 0)) <= 0.0): tall = false; print("  odd sheet: ", id)
	check("all %d cards have a picture" % C.size(), gone.is_empty())
	if not twins.is_empty(): print("  same picture: ", twins)
	check("no two cards share a picture", twins.is_empty())
	check("the unit sheets cut into five by four", tall)
	var kit: Array = ["back"]
	for f in FACS: kit += ["frame_" + f, "bg_" + f]
	check("the frames, table backdrops and card back load", kit.all(func(k): return soft("cards/%s.png" % k) != null))
	# a cast spell shows its picture for a moment, then gets out of the way
	blank(); mode = "play"; turn = 0
	p[0].hand = ["sacredtext"]; p[0].energy = 9
	await do_play(0, 0, {"kind": "none"})
	var shown: bool = String(splash.get("id", "")) == "sacredtext"
	for i in 12: _process(0.1)
	check("a spell's picture appears as it's cast and clears itself", shown and splash.is_empty())
	# names fit their title bars, at both sizes a card is drawn
	var long: Array = []
	for id in C:
		for w in [CARD_W, 134.0]:
			var nz: int = maxi(12, int(15 * w / CARD_W)); var nw: float = w * 0.575
			while nz > 10 and (lines_of(String(C[id].n), nw, nz).size() > 2 or lines_of(String(C[id].n), nw, nz).any(func(l): return text_w(l, nz) > nw)): nz -= 1
			if lines_of(String(C[id].n), nw, nz).size() > 2: long.append(C[id].n)
	if not long.is_empty(): print("  too long: ", long)
	check("every name fits its title bar", long.is_empty())
	# off-theme cards stay out
	check("no beach, boxing or sci-fi names", C.values().all(func(c): return not ["Jet Ski", "Volleyball", "Lifeguard", "Biotech", "Surfer", "King Jab", "Sheriff", "Texas"].any(func(b): return String(c.n).contains(b))))

func selftest_v12() -> void:
	var cg0 = G.s.get("cg", {}).duplicate(true)
	# the cards themselves: words that match what they do, and nobody outclassed
	var words := true
	for id in C:
		for hk in ["arrive", "fall", "cast"]:
			for op in C[id].get(hk, []):
				for v in op.slice(1):
					if (v is float or v is int) and int(v) > 1 and int(v) != 99 and String(C[id].x).find(str(int(v))) < 0 and String(C[id].x).findn({2: "two"}.get(int(v), "?")) < 0: words = false; print("  %s: does %s, says %s" % [C[id].n, str(op), C[id].x])
			if C[id].has(hk) and hk != "cast" and String(C[id].x).find(hk.capitalize()) < 0: words = false; print("  no %s in the words: %s" % [hk, id])
	check("every card's words give the numbers it really uses", words)
	var rk := {"": 0, "rare": 1, "epic": 2, "legendary": 3}
	var out: Array = []
	for f in FACS:
		var us: Array = (DECKS[f] + POOLS[f]).filter(func(id): return C[id].t == "unit")
		for x in us:
			for y in us:
				var a: Dictionary = C[x]; var b: Dictionary = C[y]
				if x == y or rk[String(b.get("r", ""))] > rk[String(a.get("r", ""))] or b.c > a.c or b.a < a.a or b.h < a.h or not (a.kw as Array).all(func(k): return k in b.kw): continue
				var ea := str([a.get("arrive"), a.get("fall")])
				if ea == str([null, null]) or ea == str([b.get("arrive"), b.get("fall")]): out.append("%s by %s" % [a.n, b.n])
	if not out.is_empty(): print("  outclassed: ", out)
	# web v87 gave each faction its own keywords, and left some units a shade behind a neighbour. That's the web's to settle; this holds the line
	check("no more units outclassed by a neighbour than the web game has (%d)" % out.size(), out.size() <= 51)
	check("every keyword has a name and an explanation", C.values().all(func(c): return c.get("kw", []).all(func(k): return KW_N.has(k) and KW_T.has(k))))
	check("every card has a strength from 1 to 10", C.keys().all(func(id): return C[id].has("token") or (C[id].has("s") and int(C[id].s) >= 1 and int(C[id].s) <= 10)))
	# the forecast shown on Attack is what happens
	var plain: Array = C.keys().filter(func(id): return C[id].t == "unit" and not C[id].has("fall"))
	var same := 0
	for g in 300:
		blank(); rng.seed = 900 + g
		for s in 2: for l in LANES: if rng.randf() < 0.75:
			var u := put(s, l, plain[rng.randi_range(0, plain.size() - 1)])
			u.ready = rng.randf() < 0.8; u.hp = rng.randi_range(1, int(u.hp))
		p[0].life = 500; p[1].life = 500; p[0].pw = "pw_warcry"; p[1].pw = "pw_warcry"
		var fc := forecast(0)
		var alive := {}
		for s in 2: for l in LANES: if p[s].lanes[l] != null: alive["%d:%d" % [s, l]] = p[s].lanes[l]
		var dr: int = 0
		await combat(0)
		var ok := true
		for k in alive:
			var fell: bool = int(alive[k].hp) <= 0
			if fell != (fc.u.has(k) and bool(fc.u[k][1])): ok = false
		var lost: int = 500 - int(p[1].life)
		for k in alive: if String(k).begins_with("1:") and has(alive[k], "drain"): dr = 1
		if dr == 0 and lost != int(fc.hero): ok = false
		if ok: same += 1
	check("the attack forecast matches the real thing, 300 boards out of 300 (%d)" % same, same == 300)
	# playing with a pad, through the same presses a player makes
	for sig in [["pick", "pick"], ["open", "open"], ["play", "play"], ["ask", "play"], ["done", "done"]]:
		G.s["cg"] = {"packs": {"ember": 1}}; opp_id = ""; opp_name = "Brann"
		start_game("dawn"); mode = "play"; turn = 0
		if sig[0] == "ask": ask = "forfeit"
		for l in 3: put(0, l, "boar"); put(1, l + 1, "boar")
		mode = sig[1]; over = "win" if mode == "done" else ""
		want = ""; fkey = ""; await frames()
		check("pad: every button can be reached (%s, %d of them)" % [sig[0], hot.size()], hot.size() >= 2 and reach_all(self))
	ask = ""; over = ""
	blank(); mouse_mode = false
	p[0].hand = ["firebrand", "boar", "inferno"]; p[0].energy = 3; put(1, 2, "boar")
	await frames(); activate({"act": "hand", "arg": 0}); await frames()
	check("pad: picking up a card moves the pointer to a target for it", sel == 0 and String(hot_at().act) in ["slot", "hero"] and not target_for(hot_at()).is_empty())
	cancel(); await frames()
	check("pad: B puts it back, with the pointer on the card", sel == -1 and hkey(hot_at()) == "hand:0")
	activate({"act": "hand", "arg": 1}); await frames(); activate(hot_at()); await frames()
	check("pad: A, then A again, plays a unit", each_unit(0).size() == 1 and p[0].energy == 1 and p[0].hand.size() == 2)
	activate({"act": "hand", "arg": 1})
	check("a card you can't play says why", sel == -1 and msg.contains("needs 5 energy"))
	blank(); p[0].pw = "pw_mend"; p[0].energy = 2; p[0].life = 10
	activate({"act": "power", "arg": null}); await frames()
	check("Mend can be aimed at your own hero", sel == -2 and hot.any(func(h): return h.act == "hero" and int(h.arg) == 0 and not target_for(h).is_empty()))
	activate({"act": "hero", "arg": 0}); await frames()
	check("and heals it", p[0].life == 12)
	blank(); var rdy := put(0, 0, "boar"); rdy.ready = true
	activate({"act": "end", "arg": null})
	check("End turn asks once if you've an attack in hand", end_ask and turn == 0 and msg.contains("still attack"))
	activate({"act": "attack", "arg": null}); await frames()
	check("and forgets about it if you attack after all", not end_ask and p[1].life == LIFE - 3)
	blank(); opp_id = "brann"; G.s["cg"] = {}
	activate({"act": "leave", "arg": null})
	check("Leave mid-game asks before it costs you the game", ask == "forfeit" and over == "")
	activate({"act": "forfeit", "arg": null})
	check("a forfeit is a loss, and only one", over == "loss" and mode == "done")
	opp_id = ""
	blank(); p[0].pw = "pw_darkpact"; start_turn(0); put(0, 0, "boar"); destroy(0, 0); await settle(); start_turn(1); put(0, 1, "boar"); destroy(0, 1); await settle()
	check("Dark Pact pays once a round, whoever's turn it is", p[1].life == LIFE - 1)
	# finding cards
	var legs: Array = C.keys().filter(func(id): return String(C[id].get("r", "")) == "legendary")
	check("each of the %d legendaries has a place of its own in the valley" % legs.size(), legs.size() == 66 and legs.all(func(id): return Cl.FEATS.has(id)) and Cl.FEATS.size() == 66)
	var hints := true
	for f in FACS: for id in DECKS[f] + POOLS[f]:
		var h: Array = Cl.hint(id)
		if h.is_empty() or String(h[0]).length() < 12 or str(h).contains("<null>"): hints = false; print("  no hint: ", id)
	check("every card says where to find it", hints)
	var sts := true
	for id in Cl.FEATS: if String(Cl.FEATS[id][0]) == "story" and not St.STORIES.has(Cl.FEATS[id][1]): sts = false
	check("and the stories it points to exist", sts)
	var keep: Dictionary = G.s.duplicate(true)
	G.s["cg"] = {}; G.s["descent_best"] = 11; G.s["mine_best"] = 0
	var due: Array = Cl.feats_due()
	check("clearing floor 10 pays out the cards for floors 5 and 10, once", "em_demon" in due and "dawn_champion" in due and not "lich" in due and Cl.feats_due().is_empty())
	G.s["cg"] = {}; G.s.gold = 1000
	check("a pack costs %dg and Marta puts out %d a day" % [Cl.PACK_COST, Cl.PACK_DAY], Cl.pack_buy("grove") == "" and Cl.pack_buy("grove") == "" and Cl.pack_buy("ember").contains("today") and int(G.s.gold) == 1000 - 2 * Cl.PACK_COST and Cl.packs("grove") == 2)
	var n0: int = Cl.owned_n()
	var got: Array = Cl.pack_open("grove", rng) + Cl.pack_open("grove", rng)
	check("two packs hold six cards you didn't have, none legendary", got.size() == 6 and Cl.owned_n() == n0 + 6 and got.all(func(id): return C[id].f == "grove" and C[id].r != "legendary") and Cl.pack_open("grove", rng).is_empty())
	Cl.pack_add("tide", 200); while not Cl.pack_open("tide", rng).is_empty(): pass
	check("packs alone find every rare and epic, and then stop", Cl.owned_n() == 454 - 66 and Cl.pack_pool("tide").is_empty() and Cl.pack_buy("ember").contains("every"))
	G.s["cg"] = {}
	var w1: Array = []
	for k in 30: w1.append(Cl.win_from("brann", "ember", rng))
	check("beating Brann wins from Brann's own list first", w1.filter(func(id): return C[id].r != "legendary").all(func(id): return Cl._home[id] == "brann"))
	G.s["cg"] = {}
	check("a guardian drops one card a day", Cl.guardian_card(rng) != "" and Cl.guardian_card(rng) == "")
	# decks
	G.s["cg"] = {}
	for id in POOLS["gloom"]: Cl.give(id)
	check("auto takes fifteen", Cl.is_auto("gloom") and Cl.deck_for("gloom", rng).size() == 15)
	var bok := true
	for f in FACS:
		for id in POOLS[f]: Cl.give(id)
		for b in Cl.BUILDS:
			var d: Array = Cl.build(f, b[0])
			var uq := {}
			for id in d: uq[id] = 1
			if d.size() != 15 or uq.size() != 15 or not d.all(func(id): return C[id].f == f): bok = false
			Cl.set_deck(f, d)
			var rd: Dictionary = Cl.readout(f)
			var sm := 0.0
			for v in rd.curve: sm += float(v)
			if absf(sm - 30.0) > 0.01 or absf(float(rd.unit) + float(rd.spell) + float(rd.gear) - 30.0) > 0.01 or Cl.advice(f) == "": bok = false
	check("quick decks: five kinds for each faction, fifteen cards each, and the read-out adds up to thirty", bok)
	var dk: Array = Cl.picks("gloom")
	check("your own list is what goes to the table", Cl.deck_for("gloom", rng) == dk)
	check("a sixteenth card won't go in", Cl.toggle("gloom", POOLS["gloom"].filter(func(id): return not id in dk)[0]).contains("fifteen") and Cl.picks("gloom").size() == 15)
	check("taking one out works", Cl.toggle("gloom", dk[0]).contains("out") and Cl.picks("gloom").size() == 14 and not Cl.in_deck("gloom", dk[0]))
	# a deck somebody has thought about should beat a random one
	var fast0 := fast; fast = true
	var won := 0
	for g in 200:
		var f: String = FACS[g % 5]
		rng.seed = 4000 + g
		var rnd: Array = POOLS[f].duplicate(); _shuffle(rnd)
		p = [mk_player(f, Cl.build(f, "best"), POWERS[f][0]), mk_player(f, rnd.slice(0, 15), POWERS[f][0])]
		if await play_out(g % 2) == "win": won += 1
	fast = fast0
	check("the Strongest quick deck beats random ones (%d%% of 200)" % (won / 2), won >= 110)
	# the card book
	G.s["cg"] = {}
	for id in POOLS["ember"].slice(0, 40): Cl.give(id)
	Cl.pack_add("ember", 2)
	var bk: Node = load("res://cardbook.tscn").instantiate()
	add_child(bk); await frames(3)
	check("card book: opens on your faction, twelve to a page", bk.hot.size() > 25 and bk.ids.size() == 119)
	var pads := true
	for pg in [0, 4, 9]:
		bk.page = pg; bk.refresh(); bk.want = ""; await frames()
		if not reach_all(bk): pads = false
	check("card book: every button can be reached on every page", pads)
	var fok := true
	for sh in bk.SHOWS.size(): for ty in bk.TYPES.size(): for ra in bk.RARS.size():
		bk.f_show = sh; bk.f_type = ty; bk.f_rar = ra; bk.refresh()
		if not bk.ids.all(bk.matches): fok = false
	bk.clear_f(); bk.f_show = 2; bk.refresh()
	check("card book: the filters agree with themselves; Missing shows the 60 you haven't got", fok and bk.ids.size() == 60)
	bk.f_tag = "samurai"; bk.refresh()
	check("card book: filtering by tribe", not bk.ids.is_empty() and bk.ids.all(func(id): return C[id].tribe == "samurai"))
	bk.clear_f(); bk.f_sort = 1; bk.refresh()
	check("card book: strongest first", range(1, bk.ids.size()).all(func(i): return Cl.rating(bk.ids[i - 1]) >= Cl.rating(bk.ids[i])))
	for fx2 in FACS: bk.set_fac(fx2); await frames()
	bk.open_pack("ember"); await frames(3)
	check("card book: a pack opens onto its own screen", bk.reveal.size() == 3 and bk.hot.size() == 2 and Cl.packs("ember") == 1)
	bk.queue_free()
	G.s = keep; G.s["cg"] = cg0; opp_id = ""

# --roadsim=N: walks The Long Road N times a faction at rank 1, choosing sensibly, and fights each champion N times
func roadsim(n: int) -> void:
	fast = true; rng.randomize(); road = true
	for ff in FACS:
		var won := 0; var where := {}
		for w in n:
			G.s["cg"] = {}
			Cl.road_new(ff, POWERS[ff][w % POWERS[ff].size()], 1, rng)
			while not Cl.run().is_empty():
				var r := Cl.run()
				var hurt: bool = int(r.life) < int(r.max) * 0.65
				match String(r.st):
					"map":
						var o: Array = Cl.road_open()
						var val := func(l): var nd: Dictionary = r.map[int(r.row) + 1].filter(func(q): return int(q.l) == int(l))[0]; return {"camp": 5.0 if hurt else 1.0, "chest": 4.0, "event": 2.0, "elite": 0.0 if hurt else 3.0, "fight": 1.5, "boss": 1.0}[String(nd.t)]
						o.shuffle(); o.sort_custom(func(a, b): return val.call(a) > val.call(b)); Cl.road_go(o[0], rng)
					"fight": foe = Cl.road_foe(rng); my_f = ff; my_pw = String(r.pw); start_game(ff); await play_on()
					"card":
						var b := 0
						for i in r.offer.size(): if Cl.rating(r.offer[i]) > Cl.rating(r.offer[b]): b = i
						Cl.road_take(b, rng)
					"relic": Cl.road_relic(r.roff[0]); Cl.road_step(rng)
					"camp": Cl.road_camp(0 if hurt else 1, rng)
					"event": Cl.road_event(1 if int(r.life) < 8 else 0, rng)
					"pick": var ok: Array = range(r.deck.size()).filter(func(i): return r.pick != "train" or Cl.can_train(r.deck[i])); Cl.road_work(ok[rng.randi_range(0, ok.size() - 1)], rng)
			if int(Cl.road_rec().wins) > 0: won += 1
			else: where[int(Cl.road_rec().best)] = int(where.get(int(Cl.road_rec().best), 0)) + 1
		print("%s: %d of %d roads walked; the rest ended after stop %s" % [ff, won, n, where])
	road = false; G.s["cg"] = {}
	for i in 8:
		var w2 := 0
		champ = i
		for k in n:
			my_f = FACS[k % 5]; start_game(my_f); p[0].deck = build_deck(my_f, Cl.mix(POOLS[my_f], rng)); p[0].hand = []; draw_cards(0, 4 if first == 0 else 5); await play_on()
			if over == "win": w2 += 1
		print("%s: beaten %d of %d" % [Cl.M.bosses[i].n, w2, n])

# 1.4: champions and their rules, relics, mastery, The Long Road, moving pictures
# v2.0: the block, the Rift, four legendaries a deck, and the sixteen new ones (web v85 to v88)
func selftest_v20() -> void:
	steps_on = true; champ = -1; road = false
	blank(); p[0].turns = 3; p[1].turns = 3
	# their 5/5 comes down lane 1 at a 3/4; the 1/9 wall is next door
	var a := put(1, 0, "oak"); a.ready = true; a.kw = []; a.atk = 5; a.hp = 5
	var w := put(0, 0, "boar"); var g := put(0, 1, "oak"); g.kw = []; g.atk = 1; g.hp = 9
	check("block: swaps that change what's hit are offered", step_options(1) == [0])
	g.frozen = true; check("block: a frozen unit can't be moved", step_options(1).is_empty()); g.frozen = false
	p[0].blk = BLOCKS; check("block: twice a game", step_options(1).is_empty() and blocks_left(0) == 0); p[0].blk = 0
	var pick := step_pick(1, step_options(1)); check("block: the wall steps in front of the boar", pick == 0 and p[0].lanes[0] == w)
	await combat(1); check("block: and takes the blow", p[0].lanes[1] == w and w.hp == int(C.boar.h) and p[0].lanes[0] == g and g.hp == 4 and int(p[0].blk) == 1)
	# your choice, on the screen
	blank(); p[0].turns = 3; p[1].turns = 3; a = put(1, 0, "wolf"); a.ready = true; g = put(0, 1, "oak"); g.kw = []; fast = false; turn = 1; busy = true; var life: int = p[0].life
	test_mode = false; combat(1); await frames(2)
	var asked: bool = not step.is_empty() and step.opts == [0]; queue_redraw(); await frames(2)
	var hots: Array = hot.map(func(h): return hkey(h)); check("block: you're asked, with an arrow for each swap", asked and "step:0" in hots and "stepgo:<null>" in hots)
	activate({"act": "attack", "arg": null}); activate({"act": "step", "arg": 0}); var tried: bool = p[0].lanes[0] == g; activate({"act": "step", "arg": 0}); var back: bool = p[0].lanes[1] == g
	activate({"act": "step", "arg": 0}); activate({"act": "stepgo", "arg": null})
	for i in 100000:
		if p[1].lanes[0] == null: break
		await get_tree().process_frame
	check("block: try it, put it back, then mean it", tried and back and step.is_empty() and p[0].life == life and p[0].lanes[0] == g and int(p[0].blk) == 1)
	fast = true; test_mode = true; busy = false
	# the winning blow has to be won whatever they do
	blank(); p[0].turns = 3; p[1].turns = 3; a = put(0, 0, "wolf"); a.ready = true; p[1].life = 2; check("block: nothing in the way is a sure win", sure_win(0)); put(1, 1, "wolf"); check("block: something that could step in isn't", int(forecast(0).hero) >= 2 and not sure_win(0))
	# the Rift
	blank(); p[0].second = false; p[1].second = true
	p[0].turns = RIFT_FROM; p[1].turns = RIFT_FROM - 1; check("rift: shut until then", rift_dmg(0) == 0 and rift_dmg(1) == 0 and rift_age(0) == -1)
	p[0].turns = RIFT_FROM + 1; p[1].turns = RIFT_FROM; check("rift: one life, and one more every two turns", rift_dmg(0) == 1 and rift_dmg(1) == 1); p[0].turns += 2; check("rift: it grows", rift_dmg(0) == 2)
	blank(); p[0].turns = RIFT_FROM; var l0: int = p[0].life; start_turn(0); check("rift: it takes it when your turn starts", p[0].life == l0 - 1)
	road = true; check("rift: not on the road", rift_dmg(0) == 0); road = false; champ = 0; check("rift: or against a champion", rift_dmg(0) == 0); champ = -1
	# four legendaries
	var kcg: Variant = G.s.get("cg", {}).duplicate(true); G.s["cg"] = {}; var rg := RandomNumberGenerator.new(); rg.seed = 5
	for id in POOLS.grove: Cl.give(id)
	var leg := func(ids: Array) -> int: return ids.filter(func(id): return String(C[id].get("r", "")) == "legendary").size()
	var many := 0
	for i in 30: many = maxi(many, leg.call(Cl.deck_for("grove", rg)))
	check("decks: four legendaries at most, however it's made", many <= Cl.MAX_LEG and Cl.BUILDS.all(func(b): return leg.call(Cl.build("grove", b[0])) <= Cl.MAX_LEG and Cl.build("grove", b[0]).size() == MAX_SPECIAL))
	Cl.set_deck("grove", []); var said := ""
	for id in POOLS.grove.filter(func(id): return String(C[id].r) == "legendary").slice(0, 5): said = Cl.toggle("grove", id)
	check("decks: the fifth is turned away, in words", said.contains("up to 4") and leg.call(Cl.picks("grove")) == 4); G.s["cg"] = kcg
	# the new cards do what they say
	blank(); p[0].energy = 10; p[0].hand = ["dq_winterbow"]; var fl := put(1, 0, "bat"); fl.hp = 5; var gr := put(1, 1, "boar"); await do_play(0, 0, {"kind": "lane", "side": 0, "lane": 3})
	check("new cards: Winterbow shoots what flies, and nothing else", fl.hp == 2 and gr.hp == int(C.boar.h))
	var dq: Array = C.keys().filter(func(id): return String(id).begins_with("dq_")); check("new cards: sixteen, each with a picture that moves", dq.size() == 16 and dq.all(func(id): return int(C[id].art.sheet) == 1 and Cl.FEATS.has(id) and Cl.feat_text(id) != ""))
	blank(); steps_on = false

func selftest_v14() -> void:
	var keep: Dictionary = G.s.get("cg", {}).duplicate(true)
	var give_b := func(s: int, b: Array): p[s].boons = b; p[s].bs = {}
	# each always-on effect does what it says, for whoever holds it
	blank(); give_b.call(1, ["web"]); p[1].turns = 2; start_turn(1); check("Silk Spinner: a Spiderling every third turn", p[1].lanes.any(func(u): return u != null and u.id == "spiderling"))
	p[1].turns = 3; var n0: int = each_unit(1).size(); start_turn(1); check("and not on the fourth", each_unit(1).size() == n0)
	blank(); give_b.call(0, ["kindled"]); start_turn(0); summon(0, 0, "imp"); summon(0, 1, "imp"); check("Kindled Petal: the first unit each turn has +1 power", p[0].lanes[0].atk == p[0].lanes[1].atk + 1)
	start_turn(0); summon(0, 2, "imp"); check("and again next turn", p[0].lanes[2].atk == p[0].lanes[0].atk)
	blank(); give_b.call(1, ["bulwark"]); put(1, 0, "imp"); put(1, 1, "titan"); p[1].turns = 1; start_turn(1); check("Gilded Buckler: a Shield for the best unit every second turn", p[1].lanes[1].shield and not p[1].lanes[0].shield)
	blank(); give_b.call(1, ["litter"]); boon_start(1); check("Fox Lantern: two Critters to start", p[1].lanes.filter(func(u): return u != null and u.id == "critter").size() == 2)
	blank(); give_b.call(0, ["forge"]); p[0].energy = 9; p[0].hand = ["rites"]; put(0, 0, "imp"); var l0: int = p[1].life
	await do_play(0, 0, valid_targets(0, "rites")[0]); check("Forge Scale: a spell burns the rival for 1", p[1].life <= l0 - 1)
	blank(); give_b.call(0, ["risen"]); put(0, 0, "imp").hp = 0; put(0, 1, "imp").hp = 0; await settle(); check("Grave Bell: the first to fall leaves a Thrall, once a round", p[0].lanes.filter(func(u): return u != null and u.id == "thrall").size() == 1)
	blank(); give_b.call(1, ["gale"]); put(0, 0, "imp"); put(0, 2, "titan"); p[1].turns = 3; start_turn(1); check("Moonlit Edge: the strongest goes back to hand on the fourth turn", p[0].lanes[2] == null and "titan" in p[0].hand and p[0].lanes[0] != null)
	blank(); give_b.call(1, ["harvest"]); var hu := put(1, 0, "imp"); p[1].life = 16; start_turn(1); var h1: int = hu.atk; p[1].life = 15; start_turn(1); var h2: int = hu.atk; start_turn(1); check("Harvest Crown: once, at 15 life or less, +2/+2", h1 == int(C["imp"].a) and h2 == h1 + 2 and hu.atk == h2)
	blank(); give_b.call(0, ["thrift"]); check("Focus Stone: the power costs 1 less", pcost(0) == int(POW[p[0].pw].c) - 1); p[0].energy = pcost(0); check("and can be paid for", can_power(0) or power_targets(0).is_empty())
	blank(); give_b.call(0, ["spark", "scout"]); boon_start(0); start_turn(0); check("Storm in a Jar and Scout's Notes", p[0].max_e == 2 and p[0].hand.size() >= 1)
	blank(); give_b.call(0, ["vanguard", "padded"]); summon(0, 0, "imp"); summon(0, 1, "imp"); summon(0, 2, "titan"); check("Vanguard Shield and Padded Vests", p[0].lanes[0].shield and not p[0].lanes[1].shield and p[0].lanes[1].hp == int(C["imp"].h) + 1 and p[0].lanes[2].hp == int(C["titan"].h))
	blank(); give_b.call(0, ["whet"]); put(0, 0, "imp"); equip(0, 0, "blade"); check("Whetstone: gear gives 1 more power", p[0].lanes[0].atk == int(C["imp"].a) + int(C["blade"].eq.a) + 1)
	blank(); give_b.call(0, ["leech"]); for i in 3: put(0, i, "imp")
	p[0].life = 9; start_turn(0); check("Blood Charm: 1 life with three units", p[0].life == 10)
	blank(); give_b.call(0, ["feather"]); p[0].life = -2; check("Phoenix Feather: back on 10 life", not check_win() and p[0].life == 10); p[0].life = 0; check("but only once", check_win() and over == "loss")
	blank(); p[0].deck = []; p[0]["loop"] = ["imp", "imp", "titan"]; p[0].hand = ["imp"]; draw_cards(0, 2); check("a road deck starts again when it runs out", p[0].hand.size() == 3 and p[0].hand.count("titan") == 1 and not p[0].decked); draw_cards(0, 1); check("with nothing left it just stops", p[0].hand.size() == 3 and not p[0].decked)
	# trained cards
	var tp: String = Cl.plus("imp"); check("a trained unit has +1/+1", int(C[tp].a) == int(C["imp"].a) + 1 and int(C[tp].h) == int(C["imp"].h) + 1 and img(tp) == "imp")
	check("a trained spell costs 1 less, and nothing trains twice", int(C[Cl.plus("inferno")].c) == int(C["inferno"].c) - 1 and not Cl.can_train(tp) and Cl.plus(tp) == tp)
	check("trained cards never reach the collection", FACS.all(func(f): return not POOLS[f].any(func(id): return String(id).ends_with("_p"))))
	# the data
	check("eight champions, each with a deck of its own faction", Cl.M.bosses.size() == 8 and Cl.M.bosses.all(func(b): return b.sp.size() >= 11 and b.sp.all(func(id): return C.has(id) and C[id].f == b.f) and POWERS[b.f].has(b.pw) and Cl.M.boons[b.boon].has("x")))
	check("every relic, stop and event has its words and picture", Cl.M.boons.keys().all(func(k): return k in Cl.M.icons and String(Cl.M.boons[k].r) != "") and Cl.M.events.all(func(e): return soft("cards/%s.png" % e.a) != null and e.o.size() == 2) and not JSON.stringify(Cl.M.events).to_lower().contains("gold"))
	check("the painted legendaries move, ten frames each", Cl.M.live.size() == 18 and Cl.M.live.all(func(id): return C.has(id) and C[id].r == "legendary" and soft("cards/live/%s.webp" % id) != null and soft("cards/live/%s.webp" % id).get_width() == 2240))
	# champions: a whole game each, and what the wins pay
	G.s["cg"] = {}
	var g0: int = int(G.s.gold)
	for i in 8:
		champ = i; my_f = FACS[i % 5]; my_pw = POWERS[my_f][0]; opp_name = String(Cl.M.bosses[i].n)
		start_game(my_f); check("%s: the right deck, life and rule" % opp_name, p[1].f == Cl.M.bosses[i].f and p[1].life == Cl.champ_life(i, false) and p[1].boons == [Cl.M.bosses[i].boon] and String(Cl.M.bosses[i].sp[0]) in p[1].deck + p[1].hand)
		await play_on(); check("and the game finishes", over != "")
	G.s["cg"] = {}
	for i in 8: Cl.champ_won(i, false)
	check("beating all eight pays ten packs and seven cards, no gold", Cl.champ_n() == 8 and Cl.packs() == 10 and Cl.owned_n() == 7 and int(G.s.gold) == g0)
	Cl.champ_won(3, false); Cl.champ_won(3, true); Cl.champ_won(3, true); check("a replay pays nothing, Heroic pays once", Cl.packs() == 11 and Cl.heroic(3) and not Cl.heroic(2))
	champ = -1
	# mastery
	G.s["cg"] = {}
	var said: Array = []
	for i in 20: said.append_array(Cl.mastery("grove", 3))
	check("mastery climbs to level 5 and pays on the way", Cl.mast_lv("grove") == 5 and said.size() == 4 and Cl.packs("grove") == 2 and Cl.owned("grove").size() == 1 and C[Cl.owned("grove")[0]].r == "epic")
	check("other decks keep their own level", Cl.mast_lv("ember") == 1 and Cl.mast_part("ember") == 0.0 and Cl.mast_next("grove").contains("top"))
	# the road, walked start to finish many times
	var ends := {}; var stops := {}; var bad := 0; var fights := 0
	road = true
	for w in 40:
		G.s["cg"] = {}
		Cl.road_new(FACS[w % 5], POWERS[FACS[w % 5]][w % 3], 1 + w % 2, rng)
		if Cl.run().deck.size() != 12 or Cl.run().map.size() != 12: bad += 1
		for guard in 120:
			if Cl.run().is_empty(): break
			# as it would come back from a save file
			if guard % 7 == 3: G.s.cg = JSON.parse_string(JSON.stringify(G.s.cg)); Cl.road_ready()
			var r := Cl.run()
			stops[r.st] = 1
			match String(r.st):
				"map":
					var o: Array = Cl.road_open()
					if o.is_empty(): bad += 1; break
					Cl.road_go(o[rng.randi_range(0, o.size() - 1)], rng)
				"fight":
					foe = Cl.road_foe(rng); opp_name = String(foe.n); my_f = String(r.f); my_pw = String(r.pw); fights += 1
					start_game(my_f)
					if p[0].life != int(r.life) or p[1].life != int(foe.life) or p[0].deck.size() + p[0].hand.size() != r.deck.size(): bad += 1
					await play_on()
					if over == "": bad += 1; break
				"card": Cl.road_take(rng.randi_range(-1, r.offer.size() - 1), rng)
				"relic": Cl.road_relic(r.roff[0]); Cl.road_step(rng)
				"camp": Cl.road_camp(w % 2, rng)
				"event": Cl.road_event(rng.randi_range(0, 1), rng)
				"pick":
					var ok: Array = range(r.deck.size()).filter(func(i): return r.pick != "train" or Cl.can_train(r.deck[i]))
					Cl.road_work(ok[0], rng)
		if not Cl.run().is_empty(): bad += 1
		var e: String = "end" if int(Cl.road_rec().wins) > 0 else str(int(Cl.road_rec().best))
		ends[e] = int(ends.get(e, 0)) + 1
	check("forty roads walked without a dead end (%d fights, every kind of stop)" % fights, bad == 0 and stops.size() == 7)
	print("  roads ended at ", ends)
	check("the road never pays gold", int(G.s.gold) == g0)
	road = false
	# the new screen: everything on it can be reached and pressed
	G.s["cg"] = {"camp": 8}
	var rd: Node = load("res://cardroad.tscn").instantiate()
	get_tree().root.add_child(rd); rd.set_process(false); await frames(3)
	check("champions: sixteen fights to choose from, all in reach", rd.hot.filter(func(h): return h.act in ["champ", "heroic"]).size() == 16 and reach_all(rd))
	rd.set_tab("road"); rd.queue_redraw(); await frames(3)
	check("the road's front page is all in reach", reach_all(rd))
	rd.activate({"act": "new", "arg": null}); rd.queue_redraw(); await frames(3)
	check("setting out draws the map with a first stop to choose", rd.hot.filter(func(h): return h.act == "go").size() == 3 and reach_all(rd))
	var rr := Cl.run()
	for st in [["card", 1], ["relic", 3], ["train", 1], ["cut", 1], ["copy", 1]]:
		rr.st = "map"; rr.todo = [st.duplicate()]; Cl.road_step(rng); rd.home(); rd.queue_redraw(); await frames(3)
		check("road: %s can be chosen and is all in reach" % st[0], reach_all(rd) and rd.hot.any(func(h): return h.act in ["card", "relic", "work"]))
	rr.st = "map"; rr.todo = []; rd.activate({"act": "quit", "arg": null}); rd.queue_redraw(); await frames(3); check("giving up asks first", rd.hot.size() == 2 and not Cl.run().is_empty())
	rd.queue_free(); await frames(2)
	G.s["cg"] = keep

# plays the game that's been dealt, both sides by the rival's own brain
func play_on() -> void:
	mode = "play"
	var s := first
	for t in 120:
		start_turn(s); await settle()
		if check_win(): return
		for k in 12:
			var m := best_move(s)
			if not m.has("i"): break
			await do_play(s, int(m.i), m.tg)
			if over != "": return
		var ptg := ai_power_target(s)
		if not ptg.is_empty(): await do_power(s, ptg)
		if over != "": return
		for l in LANES: if p[s].lanes[l] != null and p[s].lanes[l].ready and ai_should_hold(s, l): p[s].lanes[l].hold = true
		await combat(s)
		for l in LANES: if p[s].lanes[l] != null: p[s].lanes[l].hold = false
		if over != "" or check_win(): return
		s = 1 - s

func play_out(who_first: int) -> String:
	over = ""; round_n = 0; first = who_first; mode = "play"
	p[1 - first].second = true
	draw_cards(0, 4 if first == 0 else 5); draw_cards(1, 4 if first == 1 else 5)
	var s := first
	for t in 80:
		start_turn(s); await settle()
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
		for l in LANES: if p[s].lanes[l] != null and p[s].lanes[l].ready and ai_should_hold(s, l): p[s].lanes[l].hold = true
		await combat(s)
		for l in LANES: if p[s].lanes[l] != null: p[s].lanes[l].hold = false
		if over != "" or check_win(): break
		s = 1 - s
	return over
