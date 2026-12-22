extends Node
# Autoload "Cl": everything about Summonforge cards that isn't the game at the table: the card data, what you own,
# where each missing card comes from, packs, decks and the quick builds. The table (cards.gd) and the card book
# (cardbook.gd) both read from here. Ownership lives in G.s.cg:
#   own {id: 1}   new {id: 1} not looked at yet   decks {faction: [ids]} your own picks (no entry = auto)
#   packs {faction or "tide": n} unopened   pw {faction: power}   w / l {villager: n}   f last deck played   quick fast animations

const FACS := ["ember", "grove", "gloom", "dawn", "burrow"]
const FAC_N := {"ember": "Ember", "grove": "Grove", "gloom": "Gloom", "dawn": "Dawn", "burrow": "Burrowkin"}
const MAX_SPECIAL := 15
const DECK_SIZE := 30
const PACK_N := 3
const PACK_COST := 180
const PACK_DAY := 2          # packs Marta puts out each day
const VOW_CARD := 5          # marks for a legendary off the vow stone
const RAR_ORDER := {"legendary": 0, "epic": 1, "rare": 2}
const RAR_N := {"rare": "Rare", "epic": "Epic", "legendary": "Legendary"}
const KW_N := {"rush": "Rush", "guard": "Guard", "flying": "Flying", "reach": "Reach", "armor": "Armor", "shield": "Shield", "drain": "Drain", "renew": "Renew", "kin": "Kin", "undertow": "Shadowstep", "burn": "Burn", "poison": "Poison"}
const TRIBE_N := {"dragon": "Dragonkin", "samurai": "Samurai", "beast": "Beast", "undead": "Undead"}
const TAG_N := {"rush": "Rush", "guard": "Guard", "flying": "Flying", "reach": "Reach", "armor": "Armor", "shield": "Shield", "drain": "Drain", "renew": "Renew", "kin": "Kin", "undertow": "Shadowstep",
	"burn": "Burn", "poison": "Poison", "freeze": "Freeze", "draw": "Draw", "heal": "Heal", "damage": "Damage", "removal": "Removal", "team": "Team boost", "summon": "Summons", "parts": "Spare Parts", "energy": "Energy",
	"dragon": "Dragonkin", "samurai": "Samurai", "beast": "Beast", "undead": "Undead"}
const TAGS := ["rush", "guard", "flying", "reach", "armor", "shield", "drain", "renew", "kin", "undertow", "burn", "poison", "freeze", "draw", "heal", "damage", "removal", "team", "summon", "parts", "dragon", "samurai", "beast", "undead"]
# what each effect op counts as
const OP_TAG := {"hit": "damage", "siphon": "damage", "dmg_enemies": "damage", "dmg_enemies_across": "damage", "dmg_across": "damage", "dmg_toughest": "damage", "dmg_hero": "damage",
	"freeze_across": "freeze", "freeze_enemies": "freeze", "ramp_draw": "draw", "heal_draw": "draw", "sac_draw": "draw", "draw": "draw", "salvage_draw": "parts", "salvage": "parts", "max_energy": "energy",
	"heal_all": "heal", "heal_hero": "heal", "heal_units": "heal", "repair": "heal", "cure": "heal", "destroy": "removal", "destroy_across": "removal", "destroy_across_hp_le": "removal", "destroy_best_atk_le": "removal",
	"bounce": "removal", "bounce_best": "removal", "bounce_enemies_atk_le": "removal", "atk_all": "team", "buff_others": "team", "buff_burrow_others": "team", "buff_kw": "team", "tribe_buff": "team", "kw_others": "team", "ready_others": "team",
	"critters": "summon", "summon_adj": "summon", "summon_adj_one": "summon", "summon_here": "summon", "reborn": "summon"}

# the fifty legendaries: one place in the valley each. A feat pays out the moment it's true, so nothing already done is lost.
#   stat key goal | flag key | floor n | mine n | heart who n | story id | beat who n | wins n | circles n | arena n | owned faction n
const FEATS := {
	"phoenix": ["beat", "brann", 5], "dragon": ["floor", "", 40], "c_shogun": ["heart", "pip", 4], "em_demon": ["floor", "", 10], "dh_archmage": ["story", "mirror", 1], "dh_vael": ["stat", "built", 5],
	"fp_phoenixknight": ["flag", "ending", 1], "fp_treant": ["stat", "harvest", 200], "fp_warmaster": ["arena", "", 5], "fm_dragon": ["floor", "", 25], "gl_moss": ["mine", "", 20], "ap_amon": ["beat", "pip", 5],
	"my_shogun": ["wins", "", 25], "my_dragon": ["circles", "", 4], "tb_icelord": ["flag", "ev_sledge", 1], "tb_ancient": ["owned", "ember", 40],
	"spiderq": ["flag", "thorn_book", 1], "c_golem": ["beat", "wren", 5], "gv_oakwarden": ["beat", "wick", 5],
	"lich": ["floor", "", 15], "c_kitsune": ["flag", "ev_firefly", 1], "c_witchqueen": ["beat", "fenn", 5], "gl_countess": ["heart", "fenn", 4], "gl_dragon": ["floor", "", 30], "fp_lichlord": ["mine", "", 30],
	"fp_abyssal": ["stat", "festivals", 2], "kraken": ["heart", "tolly", 4], "fm_demonlord": ["floor", "", 35], "dk_archdemon": ["floor", "", 20], "my_reaper": ["story", "names", 1], "my_wraith": ["flag", "hollow_dry", 1],
	"my_blade": ["beat", "tolly", 5], "tb_frostqueen": ["flag", "ev_sunrise", 1], "lg_demon": ["stat", "kills", 150],
	"dawn_priestess": ["heart", "ashe", 4], "dawn_champion": ["floor", "", 5], "dw_jinn": ["story", "skerry", 1], "dw_saint": ["story", "leg_dawn", 1], "fp_goldpal": ["beat", "ashe", 5], "fp_colossus": ["flag", "work_road", 1],
	"fp_sunking": ["flag", "work_beacon", 1], "xx_harmony": ["beat", "odo", 5], "dw_queen": ["stat", "hooks", 6], "my_kraken": ["stat", "swaps", 10], "my_serpent": ["flag", "work_choir", 1], "lm_magister": ["stat", "donated", 10],
	"an_lion": ["beat", "marta", 5], "bk_lilyknight": ["story", "lilies", 1], "my_hare": ["heart", "bree", 4], "my_knight": ["beat", "bree", 5]}
const FEAT_T := {"built": "Commission all five farm buildings", "harvest": "Harvest 200 crops", "ending": "Finish the story", "ev_sledge": "Run the Sledge Race on Highland Ridge (Winter 4)", "thorn_book": "Find the four torn pages in Thornwood",
	"ev_firefly": "Join Firefly Night in Sunken Hollow (Summer 4)", "festivals": "Join two festivals", "hollow_dry": "Drain the court in Sunken Hollow", "ev_sunrise": "See First Light on Highland Ridge (Spring 4)", "kills": "Defeat 150 foes",
	"work_road": "Finish the Lamp Road", "work_beacon": "Light the High Beacon", "hooks": "Hang lamps on six old hooks", "swaps": "Make ten swaps at Lantern Quay's fish market", "work_choir": "Restore the Drowned Choir", "donated": "Donate ten things to the museum"}

var C := {}
var DECKS := {}
var POOLS := {}
var POW := {}
var _tags := {}
var _home := {}       # card id -> the villager whose list it's on

func _ready() -> void:
	var f := FileAccess.open("res://art/cards/cards.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	C = d.cards; DECKS = d.decks; POOLS = d.pools; POW = d.powers
	for fc in FACS:
		var rv: Array = rivals(fc)
		for r in ["rare", "epic"]:
			var ids: Array = POOLS[fc].filter(func(id): return String(C[id].r) == r)
			for i in ids.size(): _home[ids[i]] = rv[i % rv.size()]

func cg() -> Dictionary:
	if not G.s.has("cg"): G.s["cg"] = {}
	return G.s.cg

func sub(k: String) -> Dictionary:
	var c := cg()
	if not c.has(k): c[k] = {}
	return c[k]

func has(id: String) -> bool: return G.s.get("cg", {}).get("own", {}).has(id)
func owned(f: String) -> Array: return POOLS.get(f, []).filter(func(id): return has(id))
func missing(f: String) -> Array: return POOLS.get(f, []).filter(func(id): return not has(id))
func owned_n() -> int:
	var n := 0
	for f in FACS: n += owned(f).size()
	return n
func total_n() -> int:
	var n := 0
	for f in FACS: n += POOLS[f].size()
	return n
func wins() -> int:
	var n := 0
	for v in G.s.get("cg", {}).get("w", {}).values(): n += int(v)
	return n
func rivals(f: String) -> Array: return G.CARD_RIVALS.keys().filter(func(k): return String(G.CARD_RIVALS[k]) == f)
func rival_n(id: String) -> String: return String(G.NPCS[id].n).split(" ")[0] if id != "ashe" else "Ashe"

func give(id: String) -> void:
	if has(id): return
	sub("own")[id] = 1
	sub("new")[id] = 1

func left_with(npc: String) -> int: return missing(String(G.CARD_RIVALS.get(npc, "ember"))).filter(func(id): return String(_home.get(id, "")) == npc).size()

func card_line(id: String) -> String: return "%s (%s %s)" % [C[id].n, RAR_N[String(C[id].r)].to_lower(), FAC_N[String(C[id].f)]]

# ---- where a card comes from
func feat_at(id: String) -> Array:       # [have, need]
	var ft: Array = FEATS[id]
	var goal: int = int(ft[2])
	var have := 0
	match String(ft[0]):
		"beat": have = int(G.s.get("cg", {}).get("w", {}).get(ft[1], 0))
		"heart": have = G.hearts(String(ft[1]))
		"floor": have = int(G.s.get("descent_best", 0))
		"mine": have = int(G.s.get("mine_best", 0))
		"stat": have = G.stat(String(ft[1]))
		"flag": have = 1 if G.flag_get(String(ft[1])) else 0
		"story": have = 1 if St.status(String(ft[1])) == "done" else 0
		"wins": have = wins()
		"circles": have = (G.s.elems as Array).count(true)
		"arena": have = int(G.s.get("arena_best", 0))
		"owned": have = owned(String(ft[1])).size()
	return [mini(have, goal), goal]

func feat_text(id: String) -> String:
	var ft: Array = FEATS[id]
	match String(ft[0]):
		"beat": return "Beat %s at cards five times" % rival_n(String(ft[1]))
		"heart": return "Reach %d hearts with %s" % [int(ft[2]), rival_n(String(ft[1]))]
		"floor": return "Clear floor %d of the Descent" % int(ft[2])
		"mine": return "Reach floor %d of the Old Mine" % int(ft[2])
		"story": return "Finish the story \"%s\"" % St.STORIES[ft[1]].n
		"wins": return "Win %d games of Summonforge" % int(ft[2])
		"circles": return "Wake all four elemental circles"
		"arena": return "Hold five waves of the Arena"
		"owned": return "Collect %d %s cards" % [int(ft[2]), FAC_N[ft[1]]]
	return String(FEAT_T[ft[1]])

# one or two plain lines: how to get this card
func hint(id: String) -> Array:
	var c: Dictionary = C[id]
	var f: String = c.f
	if not c.has("r"): return ["A starter card. Every %s deck has it." % FAC_N[f]]
	if String(c.r) == "legendary":
		var p := feat_at(id)
		var t := feat_text(id) + ("." if int(p[1]) == 1 else ".  %d of %d" % [int(p[0]), int(p[1])])
		return [t, "Or a lucky win against %s, or %d marks at the vow stone." % [" or ".join(rivals(f).map(func(k): return rival_n(k))), VOW_CARD]]
	var out: Array = ["Win it from %s at the card table." % rival_n(String(_home[id])), "Or from a pack: Marta's stall, or the Quay fish market."]
	if String(c.r) == "epic": out[1] = "Or from a pack at Marta's or the Quay, or a Descent guardian."
	return out

# every feat that has come true and hasn't paid yet: gives the cards and returns their ids
func feats_due() -> Array:
	var out: Array = []
	for id in FEATS:
		if has(id): continue
		var p := feat_at(id)
		if int(p[0]) >= int(p[1]): give(id); out.append(id)
	return out

func won_text(ids: Array) -> String:
	if ids.is_empty(): return ""
	if ids.size() == 1: return "New Summonforge card: %s. It's in your card book." % card_line(ids[0])
	return "%d new Summonforge cards, %s among them. They're in your card book." % [ids.size(), C[ids[0]].n]

# ---- winning, packs and the rest
func pick_from(ids: Array, want: String, rng: RandomNumberGenerator) -> String:
	var best: Array = ids.filter(func(id): return String(C[id].r) == want)
	if best.is_empty(): best = ids
	return "" if best.is_empty() else String(best[rng.randi_range(0, best.size() - 1)])

# beating a villager wins one of the cards on their list; when that's empty, one of their neighbour's
func win_from(opp: String, f: String, rng: RandomNumberGenerator) -> String:
	var miss := missing(f)
	if miss.is_empty(): return ""
	var x := rng.randf()
	var want: String = "rare" if x < 0.70 else ("epic" if x < 0.95 else "legendary")
	var pick := ""
	if want == "legendary":
		var leg: Array = miss.filter(func(id): return String(C[id].r) == "legendary")
		if not leg.is_empty(): pick = String(leg[rng.randi_range(0, leg.size() - 1)])
		else: want = "epic"
	if pick == "":
		var plain: Array = miss.filter(func(id): return String(C[id].r) != "legendary")
		var mine: Array = plain.filter(func(id): return String(_home.get(id, "")) == opp)
		pick = pick_from(mine if not mine.is_empty() else plain, want, rng)
	if pick == "": pick = pick_from(miss, "legendary", rng)
	give(pick)
	return pick

func packs(f: String = "") -> int:
	var pk: Dictionary = G.s.get("cg", {}).get("packs", {})
	if f != "": return int(pk.get(f, 0))
	var n := 0
	for v in pk.values(): n += int(v)
	return n
func pack_name(f: String) -> String: return "Tide pack" if f == "tide" else "%s pack" % FAC_N[f]
func pack_add(f: String, n: int = 1) -> void: sub("packs")[f] = packs(f) + n
func pack_left() -> int:
	return PACK_DAY - (int(cg().get("pack_n", 0)) if int(cg().get("pack_day", -1)) == int(G.s.day) else 0)

# rares and epics you haven't got: packs never hold a card you own
func pack_pool(f: String) -> Array:
	var out: Array = []
	for fc in (FACS if f == "tide" else [f]): out.append_array(missing(fc).filter(func(id): return String(C[id].r) != "legendary"))
	return out

func pack_buy(f: String) -> String:
	if pack_pool(f).size() <= packs(f) * PACK_N: return "You've every %s card a pack could hold." % FAC_N[f]
	if pack_left() <= 0: return "That's all the packs Marta has put out today."
	if int(G.s.gold) < PACK_COST: return "A pack is %dg. You have %dg." % [PACK_COST, int(G.s.gold)]
	G.s.gold = int(G.s.gold) - PACK_COST
	if int(cg().get("pack_day", -1)) != int(G.s.day): cg()["pack_day"] = int(G.s.day); cg()["pack_n"] = 0
	cg().pack_n = int(cg().pack_n) + 1
	pack_add(f)
	return ""

func pack_open(f: String, rng: RandomNumberGenerator) -> Array:
	if packs(f) <= 0: return []
	pack_add(f, -1)
	var out: Array = []
	for i in PACK_N:
		var pool := pack_pool(f)
		if pool.is_empty(): break
		var id := pick_from(pool, "epic" if rng.randf() < (0.45 if i == PACK_N - 1 else 0.15) else "rare", rng)
		give(id); out.append(id)
	return out

# a guardian in the Descent drops an epic, once a day
func guardian_card(rng: RandomNumberGenerator) -> String:
	if int(cg().get("guard_day", -1)) == int(G.s.day): return ""
	var pool: Array = pack_pool("tide")
	if pool.is_empty(): return ""
	cg()["guard_day"] = int(G.s.day)
	var id := pick_from(pool, "epic", rng); give(id)
	return id

func vow_card(rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for f in FACS: pool.append_array(missing(f).filter(func(id): return String(C[id].r) == "legendary"))
	if pool.is_empty(): return ""
	var id := String(pool[rng.randi_range(0, pool.size() - 1)]); give(id)
	return id

# ---- decks
func tags(id: String) -> Array:
	if _tags.has(id): return _tags[id]
	var c: Dictionary = C[id]
	var out: Array = c.get("kw", []).duplicate()
	if c.t == "gear" and c.eq.has("kw") and not c.eq.kw in out: out.append(String(c.eq.kw))
	for hk in ["arrive", "fall", "cast"]:
		for op in c.get(hk, []):
			var t: String = OP_TAG.get(String(op[0]), "")
			if String(op[0]) in ["status_across", "status_enemies", "kw_others"]: t = String(op[1])
			if t != "" and not t in out: out.append(t)
			if String(op[0]) in ["ramp_draw", "salvage_draw"] and not "draw" in out: out.append("draw")
			if String(op[0]) in ["siphon", "heal_draw"] and not "heal" in out: out.append("heal")
	var tr: String = String(c.get("tribe", ""))
	if tr != "": out.append(tr)
	_tags[id] = out
	return out

# how strong a card has proved over sixty thousand test games (see tools/cardart/strength.py), 1 to 10
func rating(id: String) -> int: return int(C[id].get("s", 5))

func is_auto(f: String) -> bool: return not (G.s.get("cg", {}).get("decks", {}).get(f, null) is Array)
func picks(f: String) -> Array:
	var d = G.s.get("cg", {}).get("decks", {}).get(f, null)
	if not d is Array: return []
	return (d as Array).filter(func(id): return has(String(id)) and C.has(String(id)) and String(C[id].f) == f).slice(0, MAX_SPECIAL)

# what goes to the table: your own picks, or fifteen of what you own
func deck_for(f: String, rng: RandomNumberGenerator) -> Array:
	if not is_auto(f): return picks(f)
	var o := owned(f)
	for i in range(o.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = o[i]; o[i] = o[j]; o[j] = t
	return o.slice(0, MAX_SPECIAL)

func in_deck(f: String, id: String) -> bool:
	return id in picks(f) if not is_auto(f) else (has(id) and owned(f).size() <= MAX_SPECIAL)

func set_deck(f: String, ids: Array) -> void: sub("decks")[f] = ids.slice(0, MAX_SPECIAL)

# puts a card in or takes it out; says what happened if it couldn't
func toggle(f: String, id: String) -> String:
	if not has(id): return "You haven't got that one yet."
	var d: Array = picks(f)
	if is_auto(f):
		# with fifteen or fewer they're all in already, so picking one takes it out; with more, you're starting your own list
		d = owned(f) if owned(f).size() <= MAX_SPECIAL else []
	if id in d: d.erase(id); set_deck(f, d); return "%s is out." % C[id].n
	if d.size() >= MAX_SPECIAL: return "That's fifteen already. Take one out first."
	d.append(id); set_deck(f, d)
	return "%s is in.  %d of %d" % [C[id].n, d.size(), MAX_SPECIAL]

const BUILDS := [["best", "Strongest"], ["curve", "Balanced"], ["fast", "Fast"], ["wall", "Wall"], ["tribe", "Tribe"]]
# the tribe you have most of in this faction: [tribe, how many]
func top_tribe(f: String) -> Array:
	var n := {}
	for id in owned(f):
		var t: String = String(C[id].get("tribe", ""))
		if t != "": n[t] = int(n.get(t, 0)) + 1
	var best := ["", 0]
	for t in n: if int(n[t]) > int(best[1]): best = [t, int(n[t])]
	return best

func build_score(id: String, kind: String, tribe: String) -> float:
	var c: Dictionary = C[id]
	var tg := tags(id)
	var v: float = float(rating(id))
	match kind:
		"fast":
			v += (3.0 if "rush" in tg else 0.0) + (2.0 if "flying" in tg else 0.0) + (1.5 if "damage" in tg else 0.0) + (1.0 if "burn" in tg else 0.0) + (1.0 if "team" in tg else 0.0) - maxf(0.0, float(c.c) - 3.0) * 1.3
			if c.t == "unit": v += float(c.a) - float(c.c)
		"wall":
			v += (3.5 if "guard" in tg else 0.0) + (2.0 if "armor" in tg or "shield" in tg else 0.0) + (1.5 if "heal" in tg or "renew" in tg or "drain" in tg else 0.0) + (1.0 if "removal" in tg or "freeze" in tg else 0.0)
			if c.t == "unit": v += (float(c.h) - float(c.c)) * 0.6
		"tribe": v += (6.0 if tribe in tg else 0.0) + (4.0 if _rite(id) == tribe else 0.0)
	return v

func _rite(id: String) -> String:
	for op in C[id].get("cast", []) + C[id].get("arrive", []): if String(op[0]) == "tribe_buff": return String(op[1])
	return ""

func build(f: String, kind: String) -> Array:
	var tribe: String = String(top_tribe(f)[0])
	var o := owned(f)
	o.sort_custom(func(a, b):
		var x := build_score(a, kind, tribe); var y := build_score(b, kind, tribe)
		return x > y if x != y else String(a) < String(b))
	# room at each cost, so a quick build is never all sevens: cost 1, 2, 3, 4, 5, 6, 7 and up
	var room: Array = {"best": [3, 4, 4, 4, 3, 3, 3], "curve": [2, 3, 3, 3, 2, 1, 1], "fast": [4, 5, 5, 3, 1, 1, 0], "wall": [2, 4, 4, 4, 3, 2, 2], "tribe": [3, 5, 5, 4, 3, 2, 2]}[kind]
	var out: Array = []
	var used := [0, 0, 0, 0, 0, 0, 0]
	for pass_n in 2:
		for id in o:
			if out.size() >= MAX_SPECIAL: break
			var b: int = clampi(int(C[id].c), 1, 7) - 1
			if id in out or (pass_n == 0 and int(used[b]) >= int(room[b])): continue
			out.append(id); used[b] += 1
	return out

# the thirty cards as numbers: {curve [7], n specials, units, spells, gear, avg, tags {tag: n}, power}
func readout(f: String) -> Dictionary:
	var sp: Array = picks(f) if not is_auto(f) else owned(f)
	var w: float = 1.0 if sp.size() <= MAX_SPECIAL else float(MAX_SPECIAL) / float(sp.size())
	var n: int = mini(sp.size(), MAX_SPECIAL)
	var base: Array = DECKS[f]
	var bw: float = float(DECK_SIZE - n) / float(base.size())
	var r := {"curve": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "n": n, "unit": 0.0, "spell": 0.0, "gear": 0.0, "avg": 0.0, "tags": {}, "power": 0.0}
	for part in [[sp, w], [base, bw]]:
		for id in part[0]:
			var c: Dictionary = C[id]
			var q: float = part[1]
			r.curve[clampi(int(c.c), 1, 7) - 1] += q
			r[String(c.t)] += q; r.avg += float(c.c) * q / DECK_SIZE; r.power += float(rating(id)) * q / DECK_SIZE
			for t in tags(id): r.tags[t] = float(r.tags.get(t, 0.0)) + q
	return r

# one thing worth knowing about the deck as it stands
func advice(f: String) -> String:
	var r := readout(f)
	var sp: Array = picks(f)
	if not is_auto(f):
		for id in sp:
			var t := _rite(id)
			if t != "" and float(r.tags.get(t, 0.0)) < 6.0: return "%s wants more %s: you have about %d." % [C[id].n, TRIBE_N[t], int(round(float(r.tags.get(t, 0.0))))]
			if id == "sg_mist" and float(r.tags.get("undertow", 0.0)) < 5.0: return "Veil of Mist wants more Shadowstep units."
		if sp.size() < mini(MAX_SPECIAL, owned(f).size()): return "Room for %d more of your cards." % (mini(MAX_SPECIAL, owned(f).size()) - sp.size())
	if float(r.curve[0]) + float(r.curve[1]) < 7.0: return "Slow to start: few cards cost 1 or 2."
	if float(r.curve[5]) + float(r.curve[6]) > 7.0: return "Top-heavy: a lot of cards cost 6 or more."
	if float(r.unit) < 16.0: return "Thin on units: lanes may stand empty."
	if float(r.avg) < 2.4: return "Cheap and quick. It runs out of steam late on."
	return "Well balanced: something to play on every turn."
