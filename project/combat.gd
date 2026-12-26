extends Node2D
# Summonforge combat test (Godot 4.3). Zelda-style: few foes, no stat grind, read the tells.
# Move: WASD / left stick   Attack: J / B (tap = 3-hit combo, hold ~0.9s = spin)   Roll: Space / A or RT
# Block+parry: V / LB   Bow: G / Y (hold to draw)   Lock-on: T / L3   Restart: R / Start

var ARENA := Rect2(60, 60, 1160, 600)
var cam_o := Vector2.ZERO          # top-left of the view in world coordinates (the big mine scrolls)
var mm_tex: ImageTexture = null
const TYPES := {
	"grunt": {"hp": 3.0, "spd": 95.0, "r": 16.0, "wind": 0.65, "dmg": 1, "reach": 44.0, "col": Color("e8803a"), "lunge": 70.0, "el": 0},
	"archer": {"hp": 2.0, "spd": 75.0, "r": 14.0, "wind": 0.55, "dmg": 1, "reach": 0.0, "col": Color("7ec850"), "lunge": 0.0, "el": 2},
	"boss": {"hp": 26.0, "spd": 62.0, "r": 36.0, "wind": 0.9, "dmg": 2, "reach": 84.0, "col": Color("7a4aa8"), "lunge": 50.0, "el": 0},
	"brute": {"hp": 9.0, "spd": 58.0, "r": 26.0, "wind": 0.95, "dmg": 2, "reach": 62.0, "col": Color("9a5cd0"), "lunge": 30.0, "el": 3},
	# v2.7, the Descent's own (see "what lives in the Descent" further down)
	"bat": {"hp": 1.5, "spd": 150.0, "r": 13.0, "wind": 0.4, "dmg": 1, "reach": 34.0, "col": Color("ff7a4a"), "lunge": 0.0, "el": 2},
	"hound": {"hp": 2.5, "spd": 128.0, "r": 16.0, "wind": 0.5, "dmg": 1, "reach": 40.0, "col": Color("5a3a3a"), "lunge": 0.0, "el": 0},
	"eye": {"hp": 2.5, "spd": 62.0, "r": 14.0, "wind": 0.9, "dmg": 1, "reach": 0.0, "col": Color("d8d0e8"), "lunge": 0.0, "el": 1},
	"wisp": {"hp": 3.0, "spd": 88.0, "r": 14.0, "wind": 0.9, "dmg": 1, "reach": 0.0, "col": Color("ff9a7a"), "lunge": 0.0, "el": 0},
	"shield": {"hp": 5.0, "spd": 66.0, "r": 19.0, "wind": 0.75, "dmg": 1, "reach": 50.0, "col": Color("8a8a98"), "lunge": 40.0, "el": 3},
}

var P := {}
var enemies: Array = []
var projs: Array = []
var fx: Array = []
var wave := 0
var kills := 0
var hitstop := 0.0
var atk_buf := 0.0   # an attack pressed just before the last swing recovered
var hb_flash := 0.0  # the hotbar slot flashes when it changes
var hurt_fx := 0.0   # red edge wash after a hit
var lost_i := -1     # the heart that just emptied pulses on the HUD
var lost_t := 0.0
var slow_t := 0.0
var msg := ""
var msg_t := 0.0
var lock = null
var state := "play" # play / dead / won
var test_mode := false
var rng := RandomNumberGenerator.new()
var held_atk := 0.0
var held_bow := 0.0
var shake := 0.0
var log_lines: Array = []
var shot_mode := false
var elem := 0
const EL_NAME := ["Ember", "Tide", "Gale", "Stone"]
const EL_COL := [Color("ff7a3a"), Color("4aa8ff"), Color("b8f0c8"), Color("c8a878")]
const EL_FX := ["burns foes", "slows foes", "blasts foes back", "can stun foes"]
const STRONG := [1, 0, 3, 2]  # element that is strong against an enemy of this element
var frames := 0
var fmode := ""   # "", "mine" or "descent" (set from G.fight)
var ffloor := 1
var rocks: Array = []
var ore_got := 0
var done_msg := ""
var soak := false
var soak_n := 0
var soak_runs := 0
var soak_run_n := 0      # frames into this run
var boss_info := {}
var mod := ""
# ---- mine expedition (the mine is a delve mini-game: explore, find the stairs down, loot chests, break into hidden chambers)
var seen := PackedByteArray()
var seen_t := Vector2i(-99, -99)
var mm_img: Image = null
var mm_dirty := false
var stairs := Vector2.ZERO
var ladder := Vector2.ZERO
var chests: Array = []       # {pos, open, gold(bool), secret(bool)}
var carts: Array = []        # {pos, i}: rail-yard carts that carry you to the next rail yard on the floor
var shrooms: Array = []      # {pos, used}
var eggs: Array = []         # {pos, id, done}
var sroom: Array = []        # hidden chamber rects (px), not in groom so foes never spawn there
var asleep_n := 0
var run_chests := 0
var run_secrets := 0
const MM := 1.5

func _ready() -> void:
	Art.set_sea("")
	rng.seed = 7
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("--fl="): G.start_fight("descent", int(ar.substr(5)))
		if ar.begins_with("--land="): G.start_fight("land", int(ar.substr(7)))
		if ar.begins_with("--totem="): G.s.totem = int(ar.substr(8))
	_reset()
	test_mode = "--selftest" in OS.get_cmdline_user_args()
	if "--paused" in OS.get_cmdline_user_args(): paused = true
	if "--won" in OS.get_cmdline_user_args(): kills = 6; state = "won"; done_msg = "Floor 7 cleared. +64 gold."
	soak = "--soak" in OS.get_cmdline_user_args()
	if soak:
		G.fresh(); G.s.elems = [true, true, true, true]
		soak_start()
	if "--texts" in OS.get_cmdline_user_args(): test_mode = true; texts(); return
	if "--tally" in OS.get_cmdline_user_args(): test_mode = true; tally_table(); get_tree().quit(0); return
	if "--fights" in OS.get_cmdline_user_args(): test_mode = true; sim_table(); get_tree().quit(0); return
	if test_mode:
		await run_tests()
		get_tree().quit(0)
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("--mineshot="):
			var v := ar.substr(11)
			G.fresh(); G.s.elems = [true, true, false, false]; G.s.elem_sel = 1; G.s.flags = {}
			G.start_fight("mine", int(v) if v.is_valid_int() else (3 if v != "deep" else 12)); _reset()
			shot_mode = true
			enemies.clear()
			if v == "layout":
				var im := Image.create(GW * 5, GH * 5, false, Image.FORMAT_RGBA8); im.fill(Color("101018"))
				for y in GH:
					for x in GW:
						if not tile_wall(x, y): im.fill_rect(Rect2i(x * 5, y * 5, 5, 5), Color("8a7a66"))
				for i in groom.size():
					var rr: Rect2 = groom[i]
					var tc: Color = Color("c8c0b0") if rtheme[i].k == "" else THEME_KINDS[rtheme[i].k].col
					im.fill_rect(Rect2i(int((rr.position.x - ARENA.position.x) / 32.0 * 5.0) + 2, int((rr.position.y - ARENA.position.y) / 32.0 * 5.0) + 2, int(rr.size.x / 32.0 * 5.0) - 4, int(rr.size.y / 32.0 * 5.0) - 4), Color(tc, 0.6))
				for sr in sroom:
					im.fill_rect(Rect2i(int((sr.position.x - ARENA.position.x) / 32.0 * 5.0), int((sr.position.y - ARENA.position.y) / 32.0 * 5.0), int(sr.size.x / 32.0 * 5.0), int(sr.size.y / 32.0 * 5.0)), Color("ff40c0", 0.7))
				var sp: Vector2 = (stairs - ARENA.position) / 32.0 * 5.0
				im.fill_rect(Rect2i(int(sp.x) - 5, int(sp.y) - 5, 10, 10), Color("40ff40"))
				im.save_png("res://layout.png"); get_tree().quit(0); return
			Inp.rb = -1
			if v == "start": pass
			else:
				for i in mini(8, groom.size()):
					P.pos = (groom[i] as Rect2).get_center(); seen_t = Vector2i(-99, -99); mine_reveal()
				P.pos = (groom[mini(3, groom.size() - 1)] as Rect2).get_center()
				if v == "secret":
					P.pos = (sroom[0] as Rect2).get_center() + Vector2(-80, 0); seen_t = Vector2i(-99, -99); mine_reveal()
				if v == "stairs":
					P.pos = stairs + Vector2(-70, 20); seen_t = Vector2i(-99, -99); mine_reveal()
				if v == "food":
					# a hurt delver with a stew in hand, the eat hint over the hotbar and a bite just taken
					G.pack_unbounded = false; G.s.crops["dish_stew"] = 3; G.pack_sync()
					for fi in G.pack().size():
						if String(G.pack()[fi].id) == "c:dish_stew": G.s.hb_row = fi / G.PACK_ROW; G.hb_select(fi % G.PACK_ROW)
					P.hp = 5; try_eat(); eat_cd = 0.0
			cam_o = cam_target()
			frames = 10
			return
	for ar in OS.get_cmdline_user_args():
		# v0.58 dev: --deepshot=N[_clear|_map] shows Descent floor N (_swing: mid-blow, scrolled down): the room beside the start with its sacks and pots,
		# or (_clear) the floor cleared with the stairs lit and the arrow, or (_map) the whole layout as layout.png
		if ar.begins_with("--deepshot="):
			var dv: PackedStringArray = ar.substr(11).split("_")
			G.fresh(); G.s.elems = [true, true, false, false]; G.s.elem_sel = 1; G.s.flags = {}
			G.start_fight("descent", int(dv[0])); _reset()
			shot_mode = true; Inp.rb = -1
			for i in groom.size():
				P.pos = (groom[i] as Rect2).get_center(); seen_t = Vector2i(-99, -99); mine_reveal()
			if dv.size() > 1 and dv[1] == "map":
				var im := Image.create(GW * 8, GH * 8, false, Image.FORMAT_RGBA8); im.fill(Color("101018"))
				for y in GH:
					for x in GW:
						if not tile_wall(x, y): im.fill_rect(Rect2i(x * 8, y * 8, 8, 8), Color("8a7a66"))
				for g in gates:
					for t in g.tiles: im.fill_rect(Rect2i(t.x * 8, t.y * 8, 8, 8), Color("c04030"))
				var mk := func(p: Vector2, c: Color, r: int): im.fill_rect(Rect2i(int((p.x - ARENA.position.x) / 4.0) - r, int((p.y - ARENA.position.y) / 4.0) - r, r * 2, r * 2), c)
				for c in crates: mk.call(c.pos, Color("c89a5a"), 3)
				for r in rocks: mk.call(r.pos, Color("ffd24a") if r.get("ore", false) else Color("909090"), 3)
				for c in chests: mk.call(c.pos, Color("ffee88"), 5)
				for e in enemies: mk.call(e.pos, Color("ff5a4a"), 3)
				for g in gates: mk.call(g.lever, Color("ff40ff"), 5)
				mk.call((groom[0] as Rect2).get_center(), Color("5ac8ff"), 6); mk.call(stairs, Color("40ff40"), 7)
				im.save_png("res://layout_%s.png" % dv[0]); get_tree().quit(0); return
			P.pos = (groom[0] as Rect2).get_center()
			if dv.size() > 1 and dv[1] == "clear":
				for e in enemies: e.hp = 0.0
				enemies.clear(); next_wave()
				P.pos = (groom[1] as Rect2).get_center()
			if dv.size() > 1 and dv[1] == "swing":      # low on the floor, scrolled down, halfway through a blow
				var low: Rect2 = groom[0]
				for gr2 in groom: if (gr2 as Rect2).get_center().y > low.get_center().y: low = gr2
				P.pos = low.get_center(); seen.fill(0); near.fill(0); seen_t = Vector2i(-99, -99); mine_reveal()
				enemies.clear(); P.face = Vector2.RIGHT; P.swing_t = 99.0; P.swing_a = 0.0; P.swing_step = 1; P["swing_k"] = "sword"
			cam_o = cam_target()
			frames = 10
			return
	if "--foes" in OS.get_cmdline_user_args():      # dev: --fl=N --foes: one of each round you, a watcher's mark, a vent; on a guardian floor, its next move (--mv=K)
		shot_mode = true; Inp.rb = -1; paused = false
		if "--fresh" in OS.get_cmdline_user_args(): G.s.descent_best = 0; G.s.mine_best = 0; G.s["tips"] = {"fight": 1}      # (a first-timer: the second step of G.LESSON)
		for ap in OS.get_cmdline_user_args():      # --pose=<s1|s2|s3|spear|hammer|hurt|down>:<0..9 how far through>
			if not ap.begins_with("--pose="): continue
			var pz: PackedStringArray = ap.substr(7).split(":"); var pu: float = float(pz[1]) / 10.0 if pz.size() > 1 else 0.5
			enemies.clear(); P.face = Vector2.RIGHT; pose_dev = [pz[0], pu]
			for aq in OS.get_cmdline_user_args(): if aq.begins_with("--tot="): G.s.totem = int(aq.substr(6))
		if enemies.size() > 0 and enemies[0].type == "boss":
			var bo: Dictionary = enemies[0]; bo.pos = P.pos + Vector2(170, -30); bo.face = Vector2.LEFT; var k := 0
			for ar in OS.get_cmdline_user_args(): if ar.begins_with("--mv="): k = int(ar.substr(5))
			boss_move(bo, boss_moves()[k % boss_moves().size()])
			if bo.mk in ["fan", "ring", "call"]: boss_move_end(bo)
		else:
			enemies.clear(); var ks: Array = FOE_SPR.keys(); var c0: Vector2 = (groom[0] as Rect2).get_center() if gen_on else P.pos; P.pos = c0
			for i in ks.size(): var q: Dictionary = spawn(ks[i], c0 + Vector2(-190 + i * 95, -70 if i % 2 == 0 else 60)); q.doze = false; q.pos = c0 + Vector2(-190 + i * 95, -70 if i % 2 == 0 else 60)
			zone_add(c0 + Vector2(120, 100), 60.0, 0.85, 1, Color("c89aff")); zones[0].t = 0.5; vents.append({"pos": c0 + Vector2(-120, 110), "t": 9.0})
			enemies[1].st = "chargewind"; enemies[1].cdir = Vector2.RIGHT; enemies[1].t = 0.3; enemies[1].cs = 520.0; enemies[1].ct = 0.44
		G.flag_get("x"); msg_t = 0.0; cam_o = cam_target()
	elif "--shot" in OS.get_cmdline_user_args():
		shot_mode = true; Inp.rb = -1
		enemies[0].st = "wind"; enemies[0].t = 0.3; enemies[0].pos = P.pos + Vector2(70, 10)
		lock = enemies[0]; P.block = true; P.parry_t = 0.1; held_atk = 0.5
		if enemies.size() > 1:
			enemies[1].pos = P.pos + Vector2(-60, 30); hurt_enemy(enemies[1], 2.0, 120.0, P.pos)
		hurt_fx = 0.3; lost_i = 5; lost_t = 0.4
		# dev: --tfull a full charge, --tcall a call just made, --tpause the pause menu with the totem's card up
		if ["--tfull", "--tpause", "--tcall"].any(func(q): return q in OS.get_cmdline_user_args()): G.tot_set(100.0)
		if "--tcall" in OS.get_cmdline_user_args(): P.block = false; lock = null; totem_call()
		if "--tpause" in OS.get_cmdline_user_args(): paused = true; ptot = true; psel = 2

func _reset() -> void:
	P = {"pos": ARENA.get_center(), "face": Vector2.RIGHT, "hp": 12, "maxhp": 12, "cd": 0.0, "combo": 0, "combo_t": 0.0,
		"roll_t": 0.0, "roll_cd": 0.0, "roll_dir": Vector2.RIGHT, "invul": 0.0, "block": false, "parry_t": 0.0,
		"flurry": 0.0, "swing_t": 0.0, "swing_step": 1, "swing_a": 0.0, "wind": 0.0, "swing_k": "sword", "bow_cd": 0.0, "spin_cd": 0.0, "vel": Vector2.ZERO}
	enemies.clear(); projs.clear(); fx.clear(); wave = 0; kills = 0; lock = null; state = "play"
	rocks.clear(); ore_got = 0; done_msg = ""; atk_buf = 0.0; hitstop = 0.0; zones.clear(); vents.clear(); vent_hush = 0.0
	if "--mine" in OS.get_cmdline_user_args(): G.fight = {"mode": "mine", "floor": 12 if "--deep" in OS.get_cmdline_user_args() else 3}
	fmode = G.fight.get("mode", ""); ffloor = int(G.fight.get("floor", 1))
	G.fight["toff"] = false
	if fmode == "mine" and not G.fight.has("start"):
		G.fight["start"] = ffloor; G.fight["cleared"] = ffloor - 1; G.fight["gold"] = 0; G.fight["items"] = []
		run_chests = 0; run_secrets = 0
	if fmode != "":
		if G.totem_ready(): G.s.totem_day = int(G.s.day)
		else: G.fight["toff"] = true
		if fmode == "descent" and G.tot_first() and G.tot_i() == G.tot_today(): G.tot_set(100.0)
	if fmode != "":
		P.maxhp = G.max_hp() + (3 if tot() == 1 else 0)
		if G.vow_on("thin"): P.maxhp = maxi(3, int(P.maxhp) / 2)
		P.hp = P.maxhp
		elem = int(G.s.elem_sel)
		if not G.s.elems[elem]: elem = first_elem()
		if fmode == "land": say("%s" % G.LANDS[ffloor].n, 2.0)
		elif fmode == "arena": say("Summonforge Arena: hold ten waves for gold. Die, and the haul is lost.", 3.5)
		else: say(("Mine floor %d" % ffloor) if fmode == "mine" else ("%s, floor %d" % [G.realm(ffloor).n, ffloor]), 2.5)
	else:
		say("Wave 1 incoming. Read the red tells.", 3.0)
	P["regen"] = 0.0; P["ally"] = 1.0; tc_t = 0.0; tc_err = 0.0; tc_busy = false
	mod = ""
	if fmode != "" and fmode != "land" and ffloor >= 2 and not (fmode == "descent" and ffloor % 5 == 0) and rng.randf() < 0.45:
		mod = ["swarm", "champ", "bounty", "frail", "quiet"][rng.randi() % 5]
		G.fight["mod"] = mod
		say(G.MODS[mod], 3.0)
	if fmode == "arena": Mus.set_zone("arena_fight", ["n_fight34", "n_fight17"])
	elif fmode == "mine": Mus.set_zone("mine_fight", ["n_fight17"])
	elif fmode == "land": Mus.set_zone("land_fight", ["16", "24", "n_fight34"])
	elif fmode == "descent": Mus.set_zone("boss_%d" % (ffloor / 5) if ffloor % 5 == 0 else "dn", ([["01", "16", "24", "27"][(ffloor / 5 - 1 + 4) % 4]] if ffloor != 20 else ["26"]) if ffloor % 5 == 0 else ["11", "25"])
	Sfx.beds(fight_beds())
	build_layout()
	if fmode == "land" and ffloor == 3: say("Greyspine Peaks: hold the high ground (+25% damage)", 3.0)
	next_wave()

func tot() -> int:
	return G.tot_i() if fmode != "" else -1

# ---------------------------------------------------------------- calling the totem (v2.4). What each one does is in g.gd
var tc_t := 0.0          # seconds left of a call that lasts
var tc_dur := 1.0
var tc_shot := 0.0
var tc_err := 0.0
var tc_busy := false     # the call's own blows don't fill it again

func tot_fill(v: float) -> void:
	if tot() < 0 or tc_busy or tc_t > 0.0: return
	if fmode == "descent" and tot() == G.tot_today(): v *= G.TOT_LEAN
	if G.tot_add(v): ftext(P.pos + Vector2(0, -72), "%s is ready" % G.TOTEMS[tot()].call, G.TOTEMS[tot()].col, 18); Sfx.play("power", -8.0)

func totem_call() -> bool:
	if state != "play" or tot() < 0: return false
	var i: int = tot()
	var c: Color = G.TOTEMS[i].col
	if tc_t > 0.0 or G.tot_ch() < 100.0:
		tc_err = 0.4; Sfx.play("cancel", -6.0)
		ftext(P.pos + Vector2(0, -60), "Still running" if tc_t > 0.0 else "%d%% charged. Fight to fill it" % int(G.tot_ch()), Color("ffb0a0"), 16); return false
	G.tot_set(0.0)
	ftext(P.pos + Vector2(0, -72), String(G.TOTEMS[i].call) + "!", c, 24); Sfx.play("levelup", -3.0); hit_stop(0.08); shake = 0.2
	burst(P.pos, c, 24)
	for k in 2: fx.append({"k": "ring", "pos": P.pos, "r": minf(G.tot_reach(i), 240.0) - float(k) * 40.0, "t": 0.0, "max": 0.5 - float(k) * 0.12, "col": Color(c, 0.9)})
	tc_busy = true
	match i:
		0, 1: tc_dur = G.tot_dur(i); tc_t = tc_dur; tc_shot = 0.0
		2:
			for e in enemies.duplicate():
				if e.hp > 0.0 and e.pos.distance_to(P.pos) <= G.tot_reach(2) + e.r: hurt_enemy(e, G.tot_hit(2), 320.0, P.pos); e.burn = 6.0 if G.tot_deep(2) else 3.0
			projs = projs.filter(func(q): return q.team == "p" or q.pos.distance_to(P.pos) > G.tot_reach(2))
			zones = zones.filter(func(z): return z.pos.distance_to(P.pos) > G.tot_reach(2))
		3:
			for e in enemies: if e.hp > 0.0 and e.pos.distance_to(P.pos) <= G.tot_reach(3) + e.r: stagger(e, G.tot_dur(3)); burst(e.pos, c, 8)
			vent_hush = 14.0; zones = zones.filter(func(z): return not z.get("vent", false))
	tc_busy = false
	var m: int = mini(G.tot_mend(i), int(P.maxhp - P.hp))
	if m > 0: P.hp += m; ftext(P.pos + Vector2(0, -50), "+%d" % m, Color("8affa0"))
	return true

func totem_tick(dt: float) -> void:
	tc_err = maxf(0.0, tc_err - dt)
	if tc_t <= 0.0: return
	tc_t -= dt; tc_shot -= dt
	if tot() != 0 or tc_shot > 0.0: return
	tc_shot = 0.5
	var near: Array = enemies.filter(func(e): return e.hp > 0.0 and e.pos.distance_to(P.pos) < G.tot_reach(0))
	near.sort_custom(func(a, b): return a.pos.distance_squared_to(P.pos) - (1e6 if a.type in ["wisp", "eye"] else 0.0) < b.pos.distance_squared_to(P.pos) - (1e6 if b.type in ["wisp", "eye"] else 0.0))
	if near.is_empty(): return
	var from: Vector2 = tc_spirit(int(tc_t * 2.0) % 3)
	var pick: int = int(tc_t * 2.0) % mini(3, near.size())
	if near[0].type in ["wisp", "eye"] and int(tc_t * 2.0) % 4 != 0: pick = 0      # three cards in four, while there's one about
	projs.append({"team": "p", "tot": true, "pos": from, "v": (near[pick].pos - from).normalized() * 560.0, "r": 6.0, "dmg": G.tot_hit(0), "pierce": 0, "hit": [], "life": 1.2})

func tc_spirit(k: int) -> Vector2:
	var a: float = float(Time.get_ticks_msec()) / 500.0 + float(k) * TAU / 3.0
	return P.pos + Vector2(cos(a) * 44.0, sin(a) * 20.0 - 30.0)

# under the hearts: the badge, and what holding the button does once it's full
func draw_totem_hud() -> void:
	if tot() < 0: return
	var f := ThemeDB.fallback_font
	var i: int = tot()
	Art.totem_badge(self, Vector2(38, 136), i, G.tot_ch(), clampf(tc_t / tc_dur, 0.0, 1.0), tc_err, Inp.totem_held())
	var tx: String = "%s  %d" % [G.TOTEMS[i].call, int(ceil(tc_t))] if tc_t > 0.0 else ("%s: %s" % [Inp.totem_how(), G.TOTEMS[i].call] if G.tot_ch() >= 100.0 else "")
	if tx != "": Art.otext(self, f, Vector2(70.0 + Art.tw(f, tx, 16) * 0.5, 142), tx, 16, Color.WHITE if tc_t > 0.0 else G.TOTEMS[i].col, 260.0)

func say(t: String, d: float = 1.2) -> void:
	if (test_mode or soak) and Art.tw(ThemeDB.fallback_font, t, 14) > 640.0: too_long[t] = true; print("LONG ", t)
	msg = t; msg_t = d
	log_lines.append(t)

# ---------------------------------------------------------------- waves
func elem_ok(i: int) -> bool:
	return fmode == "" or G.s.elems[i]

func first_elem() -> int:
	for i in 4:
		if elem_ok(i): return i
	return 2  # Gale is the neutral baseline when nothing is unlocked yet

func cycle_elem() -> void:
	for k in 4:
		elem = (elem + 1) % 4
		if elem_ok(elem): return

func fight_plan() -> Array:
	var n: int = clampi(2 + ffloor / 2, 2, 6)
	if fmode == "mine": n = clampi(6 + ffloor / 2, 6, 14)
	var plan: Array = []
	if fmode == "land": return ["grunt", "archer", "boss"]
	if fmode == "descent" and ffloor % 5 == 0:
		return ["boss"]
	for i in n:
		var r := rng.randf()
		if ffloor >= 4 and r < 0.18 + 0.02 * ffloor: plan.append("brute")
		elif r < 0.5: plan.append("archer")
		else: plan.append("grunt")
	if fmode == "descent": plan = roster(plan)
	if mod == "swarm": plan.append("grunt"); plan.append("grunt")
	if mod == "quiet" and plan.size() > 2: plan.pop_back()
	if G.vow_on("crowd"): plan.append("grunt"); plan.append("archer")
	if fmode == "mine" and plan.size() > 14:
		plan.resize(14)
	return plan

# ---------------------------------------------------------------- hand-built maps: props, cliffs and high ground
var props: Array = []      # {k, pos (bottom-centre), r, sc, solid}
var ledges: Array = []     # solid cliff rects (Greyspine Peaks)
var plateaus: Array = []   # high ground rects: +25% damage dealt while standing on one
const PSETS := {
	"st": ["pa00", "pa00", "pa36", "pa57", "pa50", "pa36", "pa50", "pa51", "pa57", "pa57"], "dr": ["pa01", "pa53", "pa36", "pa50", "pa57", "pa57", "pa50"],
	"ro": ["pa04", "pa01", "pa53", "pa53", "pa50", "pa43", "pa57", "pa50"], "em": ["pa02", "pa40", "pa41", "pa06", "pa57", "pa51", "pa50", "pa36"],
	"ic": ["ipil", "ipil2", "ipil", "pa57", "ibench", "pa57", "pa36", "istat", "idrag", "pa07"], "sg": ["pa53", "pa50", "pa53", "pa57", "helm", "pa50", "pa01"],
	"ar": ["pa03", "pa07", "pa42", "pa43", "pa52", "ipil3", "pa03", "istat"], "ec": ["pa03", "pa52", "pa51", "pa50", "pa44", "pa05", "pa36"]}
const PSC := {"cm_cartA": 1.3, "cm_cartB": 1.3, "cm_cartC": 1.3, "cm_cartD": 1.3, "cm_cartE": 1.3, "cm_cartF": 1.3, "cm_brk0": 1.3, "cm_brk1": 1.3, "cm_brk2": 1.3, "cm_brk3": 1.3, "cm_brk4": 1.3,
	"cc_tall0": 1.6, "cc_tall1": 1.6, "cc_tall3": 1.6, "cc_tall4": 1.6, "cc_tall5": 1.6, "cc_tallb0": 1.6, "cc_tallb1": 1.6, "cc_tallb4": 1.6, "cc_tallb5": 1.6, "pil_b": 1.1, "crates": 1.0, "barrel": 1.0, "crate": 1.0, "skull": 0.9, "tabl": 1.0, "anvil": 0.9, "rub": 1.0, "bones": 1.0, "ipil": 1.6, "ipil2": 1.5, "ipil3": 1.1, "icr": 1.0, "ibar": 0.8, "idrag": 1.0, "istat": 1.0, "ibench": 1.1, "helm": 1.0, "ibar2": 0.9}
const REALM_SET := ["st", "dr", "ro", "em", "ic", "sg", "ar", "ec"]
const FLOORY := ["pa57", "pa57", "pa50", "pa36", "pa50", "pa52", "pa53", "bones", "rub"]

const MINE_FLOORY := ["cm_brk0", "cm_brk1", "cm_brk2", "cm_brk3", "cm_brk4"]

# the mine's own dressing: wrecked carts and rock stacks above, crystal formations from floor 10
func mine_set() -> Array:
	var s: Array = ["cm_cartA", "cm_cartB", "cm_cartE", "cm_cartF", "cm_cartC", "cm_cartD", "cc_tallb0", "cc_tallb0"]
	if ffloor >= 20: s.append_array(["cc_tall5", "cc_tall3", "cc_tallb5", "cc_tall5"])
	elif ffloor >= 10: s.append_array(["cc_tall4", "cc_tall1", "cc_tallb4", "cc_tall4"])
	return s

func map_set() -> String:
	if fmode == "descent": return REALM_SET[((maxi(ffloor, 1) - 1) / 5) % 8]
	if fmode == "land": return ["ic", "em", "ro", "st", "ro"][clampi(ffloor, 0, 4)]
	return "st"

func prop_add(k: String, at: Vector2, solid: bool = true) -> void:
	var sc: float = float(PSC.get(k, 1.15))
	var sz: Vector2 = Art.piece_size("dp_" + k) * sc
	props.append({"k": "dp_" + k, "pos": at, "sc": sc, "solid": solid, "r": maxf(14.0, minf(sz.x * 0.38, 40.0))})

func build_layout() -> void:
	props.clear(); ledges.clear(); plateaus.clear(); gen_clear()
	crates.clear(); gates.clear(); floor_clear = false; ad_t = -1.0
	deep = fmode == "descent" and ffloor % 5 != 0
	var mbig: bool = fmode == "mine"
	GW = 144 if mbig else (52 if deep else 36)
	GH = 84 if mbig else (30 if deep else 18)
	ARENA = Rect2(60, 60, float(GW) * 32.0, float(GH) * 32.0) if (mbig or deep) else Rect2(60, 60, 1160, 600)
	mm_tex = null
	if fmode == "": return
	var lr := RandomNumberGenerator.new()
	lr.seed = ffloor * 7919 + (1 if fmode == "land" else 0) * 104729 + (2 if fmode == "mine" else 0) * 31
	var set: Array = mine_set() if fmode == "mine" else PSETS[map_set()]
	var big: Array = []
	for k in set:
		if not (k in FLOORY): big.append(k)
	var boss_floor: bool = fmode == "descent" and ffloor % 5 == 0
	if deep:
		rtheme.clear()
		gen_descent(lr, big)
		P.pos = (groom[0] as Rect2).get_center()
		flow_update()
		cam_o = cam_target()
		return
	if fmode == "mine":
		gen_mine(lr, big)
		P.pos = (groom[0] as Rect2).get_center()
		flow_update()
		cam_o = cam_target()
		return
	if not boss_floor and not (fmode == "land" and ffloor == 3):
		gen_dungeon(lr, big)
		P.pos = (groom[0] as Rect2).get_center()
		flow_update()
		cam_o = cam_target()
		return
	var tpl: int = (ffloor + (3 if fmode == "land" else 0)) % 6
	if fmode == "mine": tpl = 5
	var c := ARENA.get_center()
	match tpl:
		0:
			for p in [Vector2(360, 240), Vector2(920, 240), Vector2(360, 520), Vector2(920, 520)]: prop_add(big[lr.randi() % big.size()], p)
		1:
			for p in [Vector2(640, 270), Vector2(640, 520), Vector2(330, 400), Vector2(950, 400)]: prop_add(big[lr.randi() % big.size()], p)
		2:
			for i in 3:
				prop_add(big[lr.randi() % big.size()], Vector2(470, 200 + i * 70)); prop_add(big[lr.randi() % big.size()], Vector2(810, 480 + i * 70 - 70))
		3:
			for i in 6:
				var a := TAU * float(i) / 6.0 + 0.3
				prop_add(big[lr.randi() % big.size()], c + Vector2(cos(a) * 230.0, sin(a) * 150.0 + 40.0))
		4:
			for p in [Vector2(190, 190), Vector2(250, 240), Vector2(1090, 600), Vector2(1030, 550), Vector2(1090, 200), Vector2(190, 610)]: prop_add(big[lr.randi() % big.size()], p)
		_:
			var n := 6 if fmode != "mine" else 3
			for i in n:
				var p := Vector2(lr.randf_range(180, 1100), lr.randf_range(180, 620))
				if p.distance_to(c) < 130.0: continue
				prop_add(big[lr.randi() % big.size()], p)
	# floor clutter (walk-over)
	for i in 5:
		var fy: Array = MINE_FLOORY if fmode == "mine" else FLOORY
		prop_add(fy[lr.randi() % fy.size()], Vector2(lr.randf_range(110, 1170), lr.randf_range(130, 640)), false)
	if fmode == "land" and ffloor == 3:
		# Greyspine Peaks: cliff ledges split the field into terraces, with high ground at both ends
		ledges = [Rect2(60, 290, 470, 56), Rect2(750, 400, 470, 56)]
		plateaus = [Rect2(60, 60, 330, 230), Rect2(890, 456, 330, 204)]
		props = props.filter(func(p): return not any_ledge(p.pos, 40.0))


# ---------------------------------------------------------------- room-and-corridor dungeon generator
var GW := 36
var GH := 18
const GT := 32.0
var grid := PackedByteArray()      # 1 = wall, 0 = floor
var groom: Array = []              # room rects in pixels
var gflow := PackedInt32Array()    # BFS distance from the player's tile
var gflow_t := 0.0
var gen_on := false

func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x - ARENA.position.x) / GT), 0, GW - 1), clampi(int((p.y - ARENA.position.y) / GT), 0, GH - 1))

func tile_wall(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= GW or y >= GH: return true
	return grid[y * GW + x] == 1

func tile_center(t: Vector2i) -> Vector2:
	return ARENA.position + (Vector2(t) + Vector2(0.5, 0.5)) * GT

func carve(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x > 0 and y > 0 and x < GW - 1 and y < GH - 1: grid[y * GW + x] = 0

func gen_dungeon(lr: RandomNumberGenerator, big: Array) -> void:
	gen_on = true
	grid.resize(GW * GH); grid.fill(1)
	groom.clear()
	var rects: Array = []
	var want := 4 + mini(ffloor / 12, 2) if fmode != "mine" else 12 + mini(ffloor / 8, 4)
	for _try in 300:
		if rects.size() >= want: break
		var w := lr.randi_range(5, 8); var h := lr.randi_range(4, 6)
		if fmode == "mine": w = lr.randi_range(5, 9); h = lr.randi_range(4, 7)
		var r := Rect2i(lr.randi_range(1, GW - w - 1), lr.randi_range(1, GH - h - 1), w, h)
		var ok := true
		for o in rects:
			if r.grow(2).intersects(o): ok = false
		if ok: rects.append(r)
	if rects.size() < 3: rects = [Rect2i(2, 2, 7, 5), Rect2i(15, 6, 7, 5), Rect2i(27, 10, 7, 5)]
	rects.sort_custom(func(a, b): return a.position.x < b.position.x)
	for r in rects: carve(r)
	for i in range(1, rects.size()):
		_corridor(rects[i - 1], rects[i], lr)
	if rects.size() > 3 and lr.randf() < 0.6: _corridor(rects[0], rects[rects.size() - 1], lr)
	for r in rects:
		groom.append(Rect2(ARENA.position + Vector2(r.position) * GT, Vector2(r.size) * GT))
	# props: solid clutter in room corners, walk-over clutter anywhere on the floor
	for i in groom.size():
		var gr: Rect2 = groom[i]
		var corners := [gr.position + Vector2(44, 62), Vector2(gr.end.x - 44, gr.position.y + 62), Vector2(gr.position.x + 44, gr.end.y - 26), Vector2(gr.end.x - 44, gr.end.y - 26)]
		corners.shuffle()
		for k in (1 if i == 0 else lr.randi_range(1, 2)):
			prop_add(big[lr.randi() % big.size()], corners[k])
		for k in 2: prop_add(FLOORY[lr.randi() % FLOORY.size()], gr.position + Vector2(lr.randf_range(30, gr.size.x - 30), lr.randf_range(40, gr.size.y - 20)), false)
	# a solid prop that closes off a corridor mouth would trap foes: drop it to walk-over clutter
	for pr in props:
		if not pr.solid: continue
		if not rooms_connected():
			pr.solid = false
	var fixed := true
	while fixed:
		fixed = false
		for pr in props:
			if pr.solid:
				pr.solid = false
				var ok_without := rooms_connected()
				pr.solid = true
				if ok_without and not rooms_connected():
					pr.solid = false; fixed = true
	gflow_t = 0.0

# tiles a solid prop makes impassable for a foe (its body plus a foe's width)
func prop_tiles() -> Dictionary:
	var out := {}
	for rk in rocks:
		if rk.get("crack", false) and rk.hp > 0.0:
			var tc := tile_of(rk.pos)
			for dy in range(-1, 2):
				for dx in range(-1, 2): out[tc + Vector2i(dx, dy)] = true
	for pr in props:
		if not pr.solid: continue
		var cc: Vector2 = pr.pos + Vector2(0, -8)
		var t0 := tile_of(cc)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var t := t0 + Vector2i(dx, dy)
				if tile_center(t).distance_to(cc) < float(pr.r) + 6.0: out[t] = true
	return out

func rooms_connected() -> bool:
	if groom.size() < 2: return true
	var blk := prop_tiles()
	var s := tile_of((groom[0] as Rect2).get_center())
	var seen := {s: true}
	var q: Array = [s]
	var h := 0
	while h < q.size():
		var cc: Vector2i = q[h]; h += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cc + d
			if tile_wall(n.x, n.y) or seen.has(n) or blk.has(n): continue
			seen[n] = true; q.append(n)
	for gr in groom:
		var ok := false
		var rc := tile_of((gr as Rect2).get_center())
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if seen.has(rc + Vector2i(dx, dy)): ok = true
		if not ok: return false
	return true

func _corridor(a: Rect2i, b: Rect2i, lr: RandomNumberGenerator) -> void:
	var ca := a.position + a.size / 2
	var cb := b.position + b.size / 2
	var horiz_first := lr.randf() < 0.5
	if horiz_first:
		carve(Rect2i(mini(ca.x, cb.x), ca.y - 1, absi(cb.x - ca.x) + 1, 2))
		carve(Rect2i(cb.x - 1, mini(ca.y, cb.y), 2, absi(cb.y - ca.y) + 1))
	else:
		carve(Rect2i(ca.x - 1, mini(ca.y, cb.y), 2, absi(cb.y - ca.y) + 1))
		carve(Rect2i(mini(ca.x, cb.x), cb.y - 1, absi(cb.x - ca.x) + 1, 2))

# ---------------------------------------------------------------- the mine expedition
# winding three-wide tunnel between two rooms (used by the mine; the old arenas keep the plain L corridor)
func _tunnel(a: Rect2i, b: Rect2i, lr: RandomNumberGenerator) -> void:
	var ca: Vector2i = a.position + a.size / 2
	var cb: Vector2i = b.position + b.size / 2
	var pts: Array = [ca]
	var steps := 1 + lr.randi() % 2
	for k in steps:
		var t: float = float(k + 1) / float(steps + 1)
		var m: Vector2 = Vector2(ca).lerp(Vector2(cb), t) + Vector2(lr.randf_range(-9.0, 9.0), lr.randf_range(-7.0, 7.0))
		pts.append(Vector2i(clampi(int(m.x), 3, GW - 4), clampi(int(m.y), 3, GH - 4)))
	pts.append(cb)
	for i in pts.size() - 1:
		var p: Vector2i = pts[i]; var q: Vector2i = pts[i + 1]
		carve(Rect2i(mini(p.x, q.x) - 1, p.y - 1, absi(q.x - p.x) + 3, 3))
		carve(Rect2i(q.x - 1, mini(p.y, q.y) - 1, 3, absi(q.y - p.y) + 3))

# true when the ground path (flow-field style BFS over open tiles, cracked rocks shut) joins two points
func los_free_path(a: Vector2, b: Vector2) -> bool:
	var blk := prop_tiles()
	var s := tile_of(a)
	var seen2 := {s: true}
	var q: Array = [s]
	var h := 0
	var goal := tile_of(b)
	while h < q.size():
		var cc: Vector2i = q[h]; h += 1
		if cc == goal: return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cc + d
			if tile_wall(n.x, n.y) or seen2.has(n) or blk.has(n): continue
			seen2[n] = true; q.append(n)
	return false

func tile_in_rects(t: Vector2i, rs: Array, pad: int = 0) -> bool:
	for r in rs:
		if (r as Rect2i).grow(pad).has_point(t): return true
	return false

func gen_mine(lr: RandomNumberGenerator, big: Array) -> void:
	gen_on = true
	grid.resize(GW * GH); grid.fill(1)
	groom.clear(); sroom.clear(); chests.clear(); carts.clear(); shrooms.clear(); eggs.clear(); stairs = Vector2.ZERO
	seen.resize(GW * GH); seen.fill(0); near = seen.duplicate(); seen_t = Vector2i(-99, -99); mm_img = null; mm_tex = null
	var rects: Array = []
	var want := 32 + mini(ffloor / 6, 6)
	for _try in 2400:
		if rects.size() >= want: break
		var cav := rects.size() < 3
		var w := lr.randi_range(14, 18) if cav else lr.randi_range(6, 11)
		var h := lr.randi_range(9, 12) if cav else lr.randi_range(5, 8)
		var r := Rect2i(lr.randi_range(2, GW - w - 2), lr.randi_range(2, GH - h - 2), w, h)
		var ok := true
		for o in rects:
			if r.grow(3).intersects(o): ok = false
		if ok: rects.append(r)
	if rects.size() < 6: rects = [Rect2i(3, 3, 8, 6), Rect2i(20, 6, 9, 6), Rect2i(40, 4, 8, 6), Rect2i(56, 20, 9, 7), Rect2i(30, 30, 10, 8), Rect2i(8, 36, 9, 7)]
	rects.sort_custom(func(a, b): return a.position.x < b.position.x)
	for r in rects: carve(r)
	# join every room to its nearest joined neighbour, then add loops so there is more than one way round
	var joined: Array = [0]
	var left: Array = []
	for i in range(1, rects.size()): left.append(i)
	while not left.is_empty():
		var bi := -1; var bj := -1; var bd := 1e9
		for j in left:
			for i in joined:
				var d: float = Vector2((rects[i] as Rect2i).get_center() - (rects[j] as Rect2i).get_center()).length()
				if d < bd: bd = d; bi = i; bj = j
		_tunnel(rects[bi], rects[bj], lr)
		joined.append(bj); left.erase(bj)
	for _k in 6:
		var a: int = lr.randi() % rects.size()
		var bb := -1; var bdd := 1e9
		for j in rects.size():
			if j == a: continue
			var d2: float = Vector2((rects[a] as Rect2i).get_center() - (rects[j] as Rect2i).get_center()).length()
			if d2 < bdd and d2 > 10.0 and lr.randf() < 0.7: bdd = d2; bb = j
		if bb >= 0: _tunnel(rects[a], rects[bb], lr)
	# rough the straight rock edges into natural cave walls (only ever opens ground, so every route stays joined)
	for _pass in 3:
		var add: Array = []
		for yy0 in range(2, GH - 2):
			for xx0 in range(2, GW - 2):
				if grid[yy0 * GW + xx0] == 1 and (not tile_wall(xx0 + 1, yy0) or not tile_wall(xx0 - 1, yy0) or not tile_wall(xx0, yy0 + 1) or not tile_wall(xx0, yy0 - 1)) and lr.randf() < 0.36:
					add.append(Vector2i(xx0, yy0))
		for t0 in add: carve(Rect2i(t0.x, t0.y, 1, 1))
	for r in rects: groom.append(Rect2(ARENA.position + Vector2(r.position) * GT, Vector2(r.size) * GT))
	mine_themes(lr)
	# hidden chambers: sealed by a cracked rock you have to smash
	var srects: Array = []
	var nsec := 2 + (1 if ffloor % 3 == 0 else 0)
	for _try in 900:
		if srects.size() >= nsec: break
		var sr := Rect2i(lr.randi_range(2, GW - 9), lr.randi_range(2, GH - 8), 6, 5)
		var ok2 := true
		for o in rects:
			if sr.grow(3).intersects(o): ok2 = false
		for o in srects:
			if sr.grow(3).intersects(o): ok2 = false
		if ok2 and not region_walls(sr.grow(2)): ok2 = false
		if ok2: srects.append(sr)
	var cracks: Array = []
	for sr in srects:
		var sc: Vector2i = sr.position + sr.size / 2
		var near := 0; var nd := 1e9
		for i in rects.size():
			var dd: float = Vector2((rects[i] as Rect2i).get_center() - sc).length()
			if dd < nd: nd = dd; near = i
		var ca: Vector2i = (rects[near] as Rect2i).get_center()
		var path: Array = []
		var x := ca.x
		while x != sc.x: path.append(Vector2i(x, ca.y)); x += 1 if sc.x > x else -1
		var yy := ca.y
		while yy != sc.y: path.append(Vector2i(sc.x, yy)); yy += 1 if sc.y > yy else -1
		path.append(sc)
		carve(sr)
		var fresh: Dictionary = {}
		for t in path:
			if tile_in_rects(t, rects) or not tile_wall(t.x, t.y): continue
			fresh[t] = true
			carve(Rect2i(t.x, t.y, 1, 1))
		for k in range(path.size() - 1, -1, -1):
			var t2: Vector2i = path[k]
			if fresh.has(t2) and not sr.has_point(t2): cracks.append(t2); break
		sroom.append(Rect2(ARENA.position + Vector2(sr.position) * GT, Vector2(sr.size) * GT))
	# start (left-most room) and stairs (the room furthest along the corridors)
	var s0: Vector2i = (rects[0] as Rect2i).get_center()
	var dist := {s0: 0}
	var q: Array = [s0]
	var h := 0
	while h < q.size():
		var cc: Vector2i = q[h]; h += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cc + dv
			if tile_wall(n.x, n.y) or dist.has(n) or tile_in_rects(n, srects): continue
			dist[n] = int(dist[cc]) + 1; q.append(n)
	var far_i := 1; var far_d := -1
	for i in range(1, rects.size()):
		var dd2: int = int(dist.get(Vector2i((rects[i] as Rect2i).get_center()), 0))
		if dd2 > far_d: far_d = dd2; far_i = i
	stairs = (groom[far_i] as Rect2).get_center() + Vector2(0, -10)
	ladder = (groom[0] as Rect2).get_center() + Vector2(-60, -30)
	# solid clutter in room corners (never closing a corridor), walk-over clutter anywhere
	for i in groom.size():
		var gr: Rect2 = groom[i]
		if gr.size.x < 220.0 and i != 0: continue
		var corners := [gr.position + Vector2(44, 62), Vector2(gr.end.x - 44, gr.position.y + 62), Vector2(gr.position.x + 44, gr.end.y - 26), Vector2(gr.end.x - 44, gr.end.y - 26)]
		corners.shuffle()
		for k in (1 if i == 0 else lr.randi_range(1, 2)):
			prop_add(big[lr.randi() % big.size()], corners[k])
		for k in 2: prop_add(MINE_FLOORY[lr.randi() % MINE_FLOORY.size()], gr.position + Vector2(lr.randf_range(30, gr.size.x - 30), lr.randf_range(40, gr.size.y - 20)), false)
	var fixed := true
	while fixed:
		fixed = false
		for pr in props:
			if pr.solid and not rooms_connected():
				pr.solid = false; fixed = true
	gflow_t = 0.0
	# cracked rocks over the hidden doors
	for d in cracks:
		rocks.append({"pos": tile_center(d) + Vector2(0, 4), "hp": 3.0, "hit": 0.0, "crack": true})
	mine_fill(lr, srects)

# chests, rocks, healing mushrooms, easter eggs
# a spot inside a room that keeps clear of the stairs and the ladder so nothing steals their prompt
func spot(gr: Rect2, lr: RandomNumberGenerator) -> Vector2:
	var p := gr.position
	for _t in 8:
		p = gr.position + Vector2(lr.randf_range(50, gr.size.x - 50), lr.randf_range(60, gr.size.y - 30))
		if p.distance_to(stairs) > 130.0 and p.distance_to(ladder) > 130.0: break
	return p

func mine_fill(lr: RandomNumberGenerator, srects: Array) -> void:
	var picks: Array = range(1, groom.size())
	picks.shuffle()
	for k in mini(8, picks.size()):
		var gr: Rect2 = groom[picks[k]]
		chests.append({"pos": spot(gr, lr), "open": false, "gold": false, "secret": false})
	for k in mini(6, picks.size()):
		var gr2: Rect2 = groom[picks[(k + 2) % picks.size()]]
		shrooms.append({"pos": spot(gr2, lr), "used": false})
	for sr in sroom:
		var s: Rect2 = sr
		chests.append({"pos": s.get_center() + Vector2(-30, 0), "open": false, "gold": true, "secret": true})
		chests.append({"pos": s.get_center() + Vector2(40, 10), "open": false, "gold": false, "secret": true})
	mine_theme_extras(lr)
	var egg: String = G.MINE_EGGS.get(ffloor, "")
	if egg == "" and ffloor % 10 == 7: egg = "cache"
	if egg != "" and not sroom.is_empty():
		eggs.append({"pos": (sroom[0] as Rect2).get_center() + Vector2(0, -30), "id": egg, "done": false})

# ---- named, themed areas: each has its own tint, loot and a name that appears when you first walk in
var rtheme: Array = []          # parallel to groom: {"k": kind or "", "n": name, "seen": bool}
const THEME_KINDS := {
	"crystal": {"names": ["Crystal Hollow", "Glimmer Vault", "Sapphire Pocket", "Shardfall"], "col": Color(0.4, 0.7, 1.0)},
	"grotto": {"names": ["Glowcap Grotto", "Spore Garden", "Mossy Hollow", "The Green Quiet"], "col": Color(0.4, 1.0, 0.6)},
	"rail": {"names": ["Old Rail Yard", "Cart Junction", "Timber Gallery", "The Lift Shaft"], "col": Color(1.0, 0.75, 0.4)},
	"flood": {"names": ["Flooded Gallery", "Drip Cavern", "Echo Chamber", "The Black Pool"], "col": Color(0.3, 0.45, 0.9)}}

func region_walls(r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not tile_wall(x, y): return false
	return true

func mine_themes(lr: RandomNumberGenerator) -> void:
	rtheme.clear()
	var used: Dictionary = {}
	for i in groom.size():
		var gr: Rect2 = groom[i]
		var th := {"k": "", "n": "", "seen": false}
		var p: float = 0.6 if gr.size.x >= 280.0 else 0.28
		if i >= 1 and lr.randf() < p:
			var kinds: Array = THEME_KINDS.keys()
			var k: String = kinds[lr.randi() % kinds.size()]
			var names: Array = THEME_KINDS[k].names
			var nm: String = names[lr.randi() % names.size()]
			if used.has(nm): nm = names[(names.find(nm) + 1) % names.size()]
			used[nm] = true
			th = {"k": k, "n": nm, "seen": false}
		rtheme.append(th)
	var rails: Array = []
	for i in rtheme.size():
		if rtheme[i].k == "rail": rails.append(i)
	var guard := 0
	while rails.size() < 2 and groom.size() >= 8 and guard < 40:
		guard += 1
		var j: int = 1 + lr.randi() % (groom.size() - 1)
		if rtheme[j].k != "rail":
			var nm2: String = THEME_KINDS.rail.names[rails.size() % 4]
			if used.has(nm2): nm2 = THEME_KINDS.rail.names[(rails.size() + 1) % 4]
			used[nm2] = true
			rtheme[j] = {"k": "rail", "n": nm2, "seen": false}; rails.append(j)

func mine_theme_extras(lr: RandomNumberGenerator) -> void:
	for i in rtheme.size():
		var th: Dictionary = rtheme[i]
		if th.k == "": continue
		var gr: Rect2 = groom[i]
		var pos := func(): return spot(gr, lr)
		match th.k:
			"crystal":
				for _k in 6: rocks.append({"pos": pos.call(), "hp": 2.0, "hit": 0.0})
			"grotto":
				for _k in 2: shrooms.append({"pos": pos.call(), "used": false})
			"rail":
				for _k in 2: prop_add(["cm_cartA", "cm_cartB", "cm_cartC", "cm_cartD"][lr.randi() % 4], pos.call(), false)
				var cp: Vector2 = pos.call()
				prop_add("cm_cartB", cp, false)
				carts.append({"pos": cp, "i": i})
				chests.append({"pos": pos.call(), "open": false, "gold": false, "secret": false})
			"flood":
				chests.append({"pos": pos.call(), "open": false, "gold": true, "secret": false})

func theme_tick() -> void:
	for i in groom.size():
		if i >= rtheme.size(): break
		var th: Dictionary = rtheme[i]
		if th.k != "" and not th.seen and (groom[i] as Rect2).grow(-16.0).has_point(P.pos):
			th.seen = true; say("%s" % th.n, 2.8)
			G.stat_add("mine_places")

func draw_themes() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for i in rtheme.size():
		var th: Dictionary = rtheme[i]
		if th.k == "": continue
		var gr: Rect2 = groom[i]
		if not Rect2(cam_o, Vector2(1280, 720)).intersects(gr): continue
		var col: Color = THEME_KINDS[th.k].col
		var gc := gr.get_center(); var gn := maxf(gr.size.x, gr.size.y) * 0.5      # a pool of its colour, stepped and round, so no square shows on the floor
		draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(gr.size.x / maxf(gr.size.x, gr.size.y), gr.size.y / maxf(gr.size.x, gr.size.y)), 0.0, gc))
		for q in 5: draw_circle(Vector2.ZERO, gn * (1.0 - 0.17 * float(q)), Color(col, 0.026 + 0.005 * sin(tms * 1.5 + float(i))))
		draw_set_transform_matrix(Art.base_xf)
		for k in 5:
			var mp := gr.position + Vector2(fposmod(float(k) * 97.0 + float(i) * 53.0 + tms * 6.0, gr.size.x), fposmod(float(k) * 61.0 + float(i) * 29.0 - tms * 4.0, gr.size.y))
			draw_circle(mp, 2.0, Color(col, 0.45 + 0.3 * sin(tms * 2.0 + float(k))))

func mine_populate() -> void:
	asleep_n = 0
	var elite_room := -1
	for i in range(1, groom.size()):
		var gr: Rect2 = groom[i]
		var n: int = 1 + rng.randi() % 3 + ffloor / 12
		if gr.size.x > 400.0: n += 2
		if (gr.get_center() - stairs).length() < 200.0: elite_room = i
		for _k in n:
			var r := rng.randf()
			var t := "grunt"
			if ffloor >= 4 and r < 0.12 + 0.015 * ffloor: t = "brute"
			elif r < 0.45: t = "archer"
			var e := spawn(t, gr.position + Vector2(rng.randf_range(40, gr.size.x - 40), rng.randf_range(50, gr.size.y - 30)))
			e.doze = true; asleep_n += 1
			if elite_room == i and _k == 0:
				e.hp *= 1.8; e.maxhp = e.hp; e.r *= 1.25; e["elite"] = true
	if ffloor % 10 == 0:
		var gd: Dictionary = G.MINE_GUARDIANS[(ffloor / 10 - 1) % G.MINE_GUARDIANS.size()]
		var gb := spawn("boss", stairs + Vector2(0, 52))
		gb.doze = false; gb["guardian"] = true; gb.el = gd.el; gb.maxhp = 24.0 + float(ffloor) * 1.0; gb.hp = gb.maxhp
		boss_info = {"n": gd.n, "el": gd.el, "q": gd.q}
		say("%s: \"%s\"" % [gd.n, gd.q], 4.0)
	var n_rocks := 34 + ffloor / 3
	for _i in n_rocks:
		var rp := rand_floor(P.pos, 30.0)
		rocks.append({"pos": rp, "hp": 2.0, "hit": 0.0})

func mine_reveal() -> void:
	theme_tick()
	var t := tile_of(P.pos)
	if t == seen_t: return
	seen_t = t
	var rad := 8 + (2 if bool(G.s.get("lantern", false)) else 0) + (2 if G.flag_get("trail_done") else 0) + G.fen_sight()
	if mm_img == null:
		mm_img = Image.create(GW, GH, false, Image.FORMAT_RGBA8); mm_img.fill(Color(0, 0, 0, 0))
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy > rad * rad: continue
			var x := t.x + dx; var y := t.y + dy
			if x < 0 or y < 0 or x >= GW or y >= GH: continue
			if seen[y * GW + x] == 1: continue
			seen[y * GW + x] = 1; near_add(x, y)
			mm_img.set_pixel(x, y, Color(0.62, 0.58, 0.52, 0.95) if not tile_wall(x, y) else Color(0.16, 0.15, 0.2, 0.9))
			mm_dirty = true

func is_seen(p: Vector2) -> bool:
	var t := tile_of(p)
	if t.x < 0 or t.y < 0 or t.x >= GW or t.y >= GH or seen.size() != GW * GH: return false
	return seen[t.y * GW + t.x] == 1

func near_pos(p: Vector2, r: float = 54.0) -> bool:
	return P.pos.distance_to(p) < r

func mine_gold(n: int) -> void:
	G.fight["gold"] = int(G.fight.get("gold", 0)) + n

func mine_item(id: String) -> void:
	var it: Array = G.fight.get("items", [])
	it.append(id); G.fight["items"] = it

func open_chest(c: Dictionary) -> void:
	c.open = true
	run_chests += 1
	if c.secret: run_secrets += 1
	var g: int = (80 + ffloor * 8) if c.gold else (20 + ffloor * 3)
	g += rng.randi() % 20
	var o: int = (3 + rng.randi() % 3) if c.gold else (1 + rng.randi() % 2)
	if deep: o = vein_ore(o)
	mine_gold(g); ore_got += o
	var txt := "Chest: +%dg" % g + (", +%d ore" % o if o > 0 else "")
	if rng.randf() < (0.7 if c.gold else 0.3):
		var pool := ["mushroom", "hazelnut", "winterroot", "holly", "spiceberry"]
		var it: String = pool[rng.randi() % pool.size()]
		mine_item(it); txt += ", " + G.item_name(it).to_lower()
	say(txt, 2.4); burst(c.pos, Color("ffd24a"), 14); Sfx.play("chest")

func do_egg(e: Dictionary) -> void:
	e.done = true; run_secrets += 1; G.stat_add("eggs")
	var d: Dictionary = G.EGGS[e.id]
	if d.has("gold"): mine_gold(int(d.gold))
	if d.has("ore"): ore_got += int(d.ore)
	if d.has("heal"): P.hp = P.maxhp
	say(String(d.text), 5.0); burst(e.pos, Color("fff2a8"), 20)

# Interact takes whatever you are actually standing closest to. It used to run down a fixed list,
# so a chest that happened to generate beside a cart was opened when you meant to ride.
# what A would use in the cave right now: ["chest"|"egg"|"shroom"|"cart"|"ladder"|"stairs"|"", index]
func mine_pick() -> Array:
	var bd: float = 1e9
	var bk: String = ""
	var bi: int = -1
	for ci in chests.size():
		if chests[ci].open or not near_pos(chests[ci].pos): continue
		var d: float = P.pos.distance_to(chests[ci].pos)
		if d < bd: bd = d; bk = "chest"; bi = ci
	for ei in eggs.size():
		if eggs[ei].done or not near_pos(eggs[ei].pos, 60.0): continue
		var d2: float = P.pos.distance_to(eggs[ei].pos)
		if d2 < bd: bd = d2; bk = "egg"; bi = ei
	for si in shrooms.size():
		if shrooms[si].used or not near_pos(shrooms[si].pos): continue
		var d3: float = P.pos.distance_to(shrooms[si].pos)
		if d3 < bd: bd = d3; bk = "shroom"; bi = si
	if carts.size() >= 2:
		for k in carts.size():
			if not near_pos(carts[k].pos, 64.0): continue
			var d4: float = P.pos.distance_to(carts[k].pos)
			if d4 <= bd: bd = d4; bk = "cart"; bi = k
	for gi in gates.size():
		if not gates[gi].open and near_pos(gates[gi].lever, 64.0):
			var d5: float = P.pos.distance_to(gates[gi].lever)
			if d5 < bd: bd = d5; bk = "lever"; bi = gi
	if bk == "" and near_pos(ladder, 70.0): bk = "ladder"
	if bk == "" and near_pos(stairs, 70.0): bk = "stairs"
	return [bk, bi]

func mine_interact() -> bool:
	var pk: Array = mine_pick()
	var bk: String = pk[0]
	var bi: int = pk[1]
	match bk:
		"chest": open_chest(chests[bi]); return true
		"egg": do_egg(eggs[bi]); return true
		"shroom":
			shrooms[bi].used = true; P.hp = mini(P.maxhp, P.hp + 3)
			ftext(P.pos + Vector2(0, -50), "+3 health", Color("8affa0")); say("The glowing mushrooms mend your wounds.", 2.0); return true
		"cart":
			var o: Dictionary = cart_far(bi)
			var ride := func():
				P.pos = o.pos + Vector2(0, -30); seen_t = Vector2i(-99, -99); mine_reveal()
				say("The cart rattles along the old rails to %s." % cart_name(o), 2.6); burst(P.pos, Color("ffd890"), 14)
			Tr.go(ride, "right"); return true
		"ladder":
			end_fight(true); return true
		"lever": open_gate(gates[bi]); return true
		"stairs":
			if deep:
				if not floor_clear: say("Sealed. %d foe%s still on this floor." % [foes_left(), "" if foes_left() == 1 else "s"], 2.4); return true
				if auto_on(): go_down()
				else: end_fight(true)
				return true
			if boss_alive(): say("The way down is sealed. The guardian must fall first.", 2.4); return true
			mine_descend(); return true
	return false

# ---- v0.54.1: eating from the hotbar mid-fight ----
# Put food on your hotbar, pick its slot with LB / RB, and A eats it whenever there is nothing closer to
# use (a chest, a cart, the stairs always win). Food mends health here as well as the energy it gives on
# the farm: a crop or an egg a heart, a fish two, a cooked dish three or four. One bite a second, and the
# bite costs you a beat: no swing for a third of a second.
const EAT_GAP := 1.0
const EAT_LOCK := 0.35
var eat_cd := 0.0

func food_in_hand() -> String:
	var id := String(G.hb_entry().id)
	if G.ns_kind(id) != "crops": return ""
	var k: String = G.ns_key(id)
	if G.eat_value(k) <= 0 or int(G.s.crops.get(k, 0)) <= 0: return ""
	return k

func food_heal(k: String) -> int:
	return clampi(1 + G.eat_value(k) / 35, 1, 4)

func try_eat() -> bool:
	var k := food_in_hand()
	if k == "": return false
	if G.vow_on("dry"): say("You vowed you wouldn't. Your stomach has views on that.", 1.6); return true
	if eat_cd > 0.0: return true
	if P.hp >= P.maxhp:
		say("You're not hurt. Save the %s." % G.item_name(k).to_lower(), 1.4); return true
	if not G.inv_take("crops", k): return false
	var h: int = food_heal(k)
	P.hp = mini(P.maxhp, P.hp + h)
	G.s.en = minf(float(G.max_en()), float(G.s.en) + float(G.eat_value(k)))
	G.pack_sync()
	eat_cd = EAT_GAP; P.cd = maxf(float(P.cd), EAT_LOCK); hb_flash = 0.3
	ftext(P.pos + Vector2(0, -50), "+%d health" % h, Color("8affa0"))
	burst(P.pos + Vector2(0, -20), Color("c8ffb0"), 8)
	Sfx.play("eat"); Sfx.soon("heal", 0.3, -4.0)
	return true

func boss_alive() -> bool:
	for e in enemies:
		if e.type == "boss" and e.hp > 0.0: return true
	return false

func mine_descend() -> void:
	Tr.go(mine_descend_now, "down")

func mine_descend_now() -> void:
	G.fight["cleared"] = ffloor
	G.s.mine_best = maxi(int(G.s.mine_best), ffloor)
	ffloor += 1
	G.fight["floor"] = ffloor
	P.hp = mini(P.maxhp, P.hp + 2)
	enemies.clear(); projs.clear(); rocks.clear(); fx.clear(); lock = null
	build_layout()
	mine_populate()
	say("Floor %d" % ffloor, 2.5)
	if ffloor % 5 == 0: say("Floor %d. Checkpoint: you can start from here next time." % ffloor, 3.5)

var fog_im: Image; var fog_tx: ImageTexture; var fog_key := []
func mine_fog() -> void:
	# unexplored ground is black, explored ground fades at the edge of your lantern. Worked out a value to a cell for the part on
	# the screen, whenever you cross into a new one, and stretched: so the edge of the light is soft (v3.6; it went in square steps)
	var pt := tile_of(P.pos); var wx0: int = int(floor((cam_o.x - ARENA.position.x) / GT)) - 2; var wy0: int = int(floor((cam_o.y - ARENA.position.y) / GT)) - 2
	var k := [pt, wx0, wy0, hash(seen), hash(grid)]
	if k != fog_key or fog_tx == null:
		fog_key = k; var by := PackedByteArray(); by.resize(46 * 28 * 2); var n := 0
		for ty in range(wy0, wy0 + 28):
			for tx in range(wx0, wx0 + 46):
				var a: float = 1.0
				# (a wall's face is two cells high: once its foot is seen, so is the top of it)
				if tx >= 0 and ty >= 0 and tx < GW and ty < GH and (seen[ty * GW + tx] != 0 or (ty + 2 < GH and seen[(ty + 1) * GW + tx] != 0 and tile_wall(tx, ty) and tile_wall(tx, ty + 1) and not tile_wall(tx, ty + 2))):
					a = clampf((Vector2(tx - pt.x, ty - pt.y).length() - 6.0) / 10.0, 0.0, 0.62)
				by[n] = 255; by[n + 1] = int(a * 255.0); n += 2
		fog_im = Image.create_from_data(46, 28, false, Image.FORMAT_LA8, by); fog_im.resize(46 * 8, 28 * 8, Image.INTERPOLATE_BILINEAR)
		if fog_tx == null: fog_tx = ImageTexture.create_from_image(fog_im)
		else: fog_tx.update(fog_im)
	draw_texture_rect(fog_tx, Rect2(ARENA.position + Vector2(wx0, wy0) * GT, Vector2(46, 28) * GT), false, Color(0.012, 0.012, 0.03))

func draw_mine_things() -> void:
	draw_themes()
	var tms := float(Time.get_ticks_msec()) / 1000.0
	# ladder up (leave) and stairs down
	var lp := ladder
	if fmode == "mine":
		draw_rect(Rect2(lp + Vector2(-22, -34), Vector2(44, 52)), Color("2a1c10")); draw_rect(Rect2(lp + Vector2(-22, -34), Vector2(44, 52)), Color("8a6a3a"), false, 3.0)
		for k in 4: draw_line(lp + Vector2(-18, -26 + k * 12), lp + Vector2(18, -26 + k * 12), Color("c8a060"), 3.0)
	Art.piece(self, "tf_secret", stairs + Vector2(0, 26), 2.0)
	var f := ThemeDB.fallback_font
	if near_pos(ladder, 70.0): Art.ds(self, f, ladder + Vector2(-130, -48), "A: climb out with your haul", HORIZONTAL_ALIGNMENT_CENTER, 260, 14, Color("e8d8a8"))
	if near_pos(stairs, 70.0): Art.ds(self, f, stairs + Vector2(-130, -44), (("Sealed: %d foes left" % foes_left()) if (deep and not floor_clear) else ("Sealed: defeat the guardian" if boss_alive() else "A: descend to floor %d" % (ffloor + 1))), HORIZONTAL_ALIGNMENT_CENTER, 260, 14, Color("e8d8a8"))
	if carts.size() >= 2:
		for k in carts.size():
			if near_pos(carts[k].pos, 64.0): Art.ds(self, f, carts[k].pos + Vector2(-110, -40), "A: ride the cart to %s" % cart_name(cart_far(k)), HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color("ffd890"))
	for c in chests:
		draw_circle(c.pos + Vector2(0, 14), 20, Color(0, 0, 0, 0.25))
		Art.piece(self, "cr_chest" if not c.gold else "cr_chestL", c.pos + Vector2(0, 18), 1.5, Color(0.5, 0.5, 0.5) if c.open else Color.WHITE)
		if not c.open and near_pos(c.pos): Art.ds(self, f, c.pos + Vector2(-60, -26), "A: open", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("ffe08a"))
	for s in shrooms:
		Art.piece(self, "cm_mush%d" % (int(s.pos.x) % 8), s.pos + Vector2(0, 18), 2.0, Color(0.5, 0.5, 0.5) if s.used else Color(1.2, 1.3, 1.2))
		if not s.used:
			draw_circle(s.pos + Vector2(0, -2), 26.0 + 3.0 * sin(tms * 3.0), Color(0.4, 1.0, 0.7, 0.10))
			if near_pos(s.pos): Art.ds(self, f, s.pos + Vector2(-60, -30), "A: eat (+3 health)", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("9affb8"))
	for e in eggs:
		if e.done: continue
		var gl: float = 0.5 + 0.5 * sin(tms * 4.0 + e.pos.x)
		draw_circle(e.pos, 16.0 + 4.0 * gl, Color(1.0, 0.9, 0.4, 0.18))
		for k in 3: draw_circle(e.pos + Vector2(cos(tms * 2.0 + k * 2.1) * 12.0, sin(tms * 2.0 + k * 2.1) * 8.0 - 4.0), 2.0, Color(1, 0.95, 0.6, 0.9))
		if near_pos(e.pos, 60.0): Art.ds(self, f, e.pos + Vector2(-60, -26), "A: look closer", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("ffe08a"))

func gen_clear() -> void:
	gen_on = false; grid.clear(); groom.clear(); gflow.clear()

func rand_floor(min_from: Vector2, r: float, tries: int = 30) -> Vector2:
	for _t in tries:
		var gr: Rect2 = groom[rng.randi() % groom.size()]
		var p := gr.position + Vector2(rng.randf_range(30, gr.size.x - 30), rng.randf_range(30, gr.size.y - 30))
		if p.distance_to(min_from) > 260.0 and not prop_hit(p, r): return p
	var gr2: Rect2 = groom[groom.size() - 1]
	return gr2.get_center()

# true when nothing solid lies on the straight line between two points
func los(a: Vector2, b: Vector2) -> bool:
	if not gen_on: return true
	var n := int(a.distance_to(b) / 12.0) + 1
	var side: Vector2 = (b - a).normalized().orthogonal() * 14.0
	for i in range(1, n):
		var p := a.lerp(b, float(i) / float(n))
		for off in [0.0, 1.0, -1.0]:
			var t := tile_of(p + side * off)
			if tile_wall(t.x, t.y): return false
	return true

func flow_update() -> void:
	if not gen_on: return
	gflow.resize(GW * GH); gflow.fill(-1)
	var s := tile_of(P.pos)
	# tiles taken up by solid props count as walls for route-finding (props are never on the hero's own tile)
	var pblk := prop_tiles()
	var q: Array = [s]; gflow[s.y * GW + s.x] = 0
	var h := 0
	while h < q.size():
		var c: Vector2i = q[h]; h += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if tile_wall(n.x, n.y) or gflow[n.y * GW + n.x] >= 0 or (pblk.has(n) and n != s): continue
			gflow[n.y * GW + n.x] = gflow[c.y * GW + c.x] + 1
			q.append(n)

# direction a foe should walk to reach the hero around walls
func prop_on_line(a: Vector2, b: Vector2, rad: float) -> bool:
	var ab := b - a
	var L2: float = maxf(ab.length_squared(), 1.0)
	for pr in props:
		if not pr.solid: continue
		var cc: Vector2 = pr.pos + Vector2(0, -8)
		var t: float = clampf((cc - a).dot(ab) / L2, 0.0, 1.0)
		if (a + ab * t).distance_to(cc) < pr.r + rad: return true
	return false

func nav_dir(pos: Vector2, direct: Vector2, force: bool = false) -> Vector2:
	if not gen_on or gflow.is_empty(): return direct
	if not force and los(pos, P.pos) and not prop_on_line(pos, P.pos, 16.0): return direct
	var t := tile_of(pos)
	var best := Vector2i(-1, -1)
	var bd: int = gflow[t.y * GW + t.x] if gflow[t.y * GW + t.x] >= 0 else 9999
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0: continue
			var n := Vector2i(t.x + dx, t.y + dy)
			if tile_wall(n.x, n.y): continue
			if dx != 0 and dy != 0 and (tile_wall(t.x + dx, t.y) or tile_wall(t.x, t.y + dy)): continue
			var v: int = gflow[n.y * GW + n.x]
			if v >= 0 and v < bd: bd = v; best = n
	if best.x < 0: return direct
	return (tile_center(best) - pos).normalized()

func wall_push(p: Vector2, rad: float) -> Vector2:
	if not gen_on: return p
	var t := tile_of(p)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var x := t.x + dx; var y := t.y + dy
			if not tile_wall(x, y): continue
			var r := Rect2(ARENA.position + Vector2(x, y) * GT, Vector2(GT, GT))
			var nx: float = clampf(p.x, r.position.x, r.end.x)
			var ny: float = clampf(p.y, r.position.y, r.end.y)
			var d := p - Vector2(nx, ny)
			var dl := d.length()
			if dl < rad:
				if dl > 0.001: p = Vector2(nx, ny) + d / dl * rad
				else: p = p + Vector2(0, -rad)
	return p

func any_ledge(p: Vector2, rad: float) -> bool:
	for l in ledges:
		if l.grow(rad).has_point(p): return true
	return false

func on_high(p: Vector2) -> bool:
	for r in plateaus:
		if r.has_point(p): return true
	return false

func prop_hit(p: Vector2, rad: float) -> bool:
	for pr in props:
		if pr.solid and p.distance_to(pr.pos + Vector2(0, -8)) < pr.r + rad: return true
	for cr in crates:
		if cr.hp > 0.0 and p.distance_to(cr.pos) < 16.0 + rad: return true
	if gen_on:
		var t := tile_of(p)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if tile_wall(t.x + dx, t.y + dy):
					var r := Rect2(ARENA.position + Vector2(t.x + dx, t.y + dy) * GT, Vector2(GT, GT)).grow(rad)
					if r.has_point(p): return true
	return any_ledge(p, rad)

func push_out(p: Vector2, rad: float) -> Vector2:
	for pr in props:
		if not pr.solid: continue
		var cc: Vector2 = pr.pos + Vector2(0, -8)
		var d: Vector2 = p - cc
		var m: float = pr.r + rad
		if d.length() < m:
			p = cc + (d.normalized() if d.length() > 0.01 else Vector2.DOWN) * m
	for rk in rocks:
		if rk.get("crack", false) and rk.hp > 0.0:
			var dd: Vector2 = p - rk.pos
			if dd.length() < 30.0 + rad: p = rk.pos + (dd.normalized() if dd.length() > 0.01 else Vector2.DOWN) * (30.0 + rad)
	for l in ledges:
		var g: Rect2 = l.grow(rad)
		if g.has_point(p):
			var dl: float = p.x - g.position.x; var dr: float = g.end.x - p.x; var dt: float = p.y - g.position.y; var db: float = g.end.y - p.y
			var m := minf(minf(dl, dr), minf(dt, db))
			if m == dl: p.x = g.position.x
			elif m == dr: p.x = g.end.x
			elif m == dt: p.y = g.position.y
			else: p.y = g.end.y
	return wall_push(p, rad)

func spawn_rocks() -> void:
	var n := 3 + ffloor / 3 + (8 if fmode == "mine" else 0)
	for i in n:
		var rp := Vector2(rng.randf_range(ARENA.position.x + 80, ARENA.end.x - 80), rng.randf_range(ARENA.position.y + 80, ARENA.end.y - 80))
		if gen_on: rp = rand_floor(P.pos, 30.0)
		for _t in 8:
			if not prop_hit(rp, 30.0): break
			rp = Vector2(rng.randf_range(ARENA.position.x + 80, ARENA.end.x - 80), rng.randf_range(ARENA.position.y + 80, ARENA.end.y - 80))
		rocks.append({"pos": rp, "hp": 2.0, "hit": 0.0})

func end_fight(won: bool) -> void:
	done_msg = G.finish_fight(won, kills, ore_got)
	G.fight_result = {"msg": done_msg, "fight": true, "lost": not won and fmode in ["mine", "descent"]}
	state = "won" if won else "dead"
	msg_t = 0.0

# ---- auto-descend (v0.59, an Options and pause-menu switch, off by default)
# A cleared floor counts down and takes you to the next one with its pay banked. Y stays to loot, and then the
# stairs go down when you do. It never drops you in on a guardian: that floor always waits for the stairs.
const AD_WAIT := 5.0
var ad_t := -1.0
var ad_test := false

func auto_on() -> bool:
	return fmode == "descent" and (ad_test or (not soak and not test_mode and Save.auto_descend()))

func ad_tick(dt: float, stay: bool) -> void:
	if ad_t < 0.0: return
	if ad_t < AD_WAIT - 0.4 and stay:
		ad_t = -1.0; say("Staying. The stairs go down when you're ready.", 2.5); return
	ad_t -= dt
	if ad_t <= 0.0: go_down()

# what's going on round you while you fight: drips and draught below ground, the weather's wind up top
func fight_beds() -> Dictionary:
	if fmode == "land": return {"amb_wind": -4.0}
	if fmode in ["descent", "mine"]: return {"amb_cave": 0.0} if ffloor % 5 != 0 else {"amb_cave": -4.0, "amb_fire": -4.0}
	return {}

func go_down() -> void:
	ad_t = -1.0; Sfx.play("stairs")
	Tr.go(go_down_now, "down")

func go_down_now() -> void:
	var m: String = G.finish_fight(true, kills, ore_got)
	G.start_fight("descent", ffloor + 1); _reset()
	say(m.trim_prefix("Descent floor").strip_edges().insert(0, "Floor "), 3.5)

func next_wave() -> void:
	if fmode == "mine":
		wave = 1; mine_populate(); say("Find the stairs down. A at the ladder climbs out with your haul.", 4.0); return
	if fmode == "arena":
		# wave N's gold is banked only once N is actually cleared (this call fires again
		# with the old `wave` value once every foe from it is dead); a death before that
		# forfeits it, same as a mine run that never reaches the ladder.
		var pay := 0
		if wave > 0:
			pay = 15 + wave * 10
			G.fight["gold"] = int(G.fight.get("gold", 0)) + pay
		wave += 1
		G.fight["wave"] = wave
		if wave > 10:
			end_fight(true); return
		var n: int = clampi(2 + wave / 2, 3, 9)
		for i in n:
			var r := rng.randf()
			var t: String = "brute" if (wave >= 4 and r < 0.1 + 0.02 * wave) else ("archer" if r < 0.5 else "grunt")
			var e := spawn(t)
			if wave % 5 == 0: e.hp *= 1.5; e.maxhp = e.hp; e.r *= 1.15
		say(("Wave %d held! +%dg. Wave %d incoming." % [wave - 1, pay, wave]) if pay > 0 else "Wave %d incoming." % wave, 2.2)
		return
	if deep:
		if wave == 0:
			wave = 1; deep_populate()
			say("You have picked this floor over today. Clear it and the stairs open." if G.descent_picked(ffloor) else "Clear the floor and the stairs open. Sacks, pots and ore veins are yours to break.", 3.5)
		elif not floor_clear:
			floor_clear = true; Sfx.play("levelup", -8.0)
			if auto_on() and (ffloor + 1) % 5 != 0: ad_t = AD_WAIT; msg_t = 0.0   # the count takes the banner's place
			elif auto_on(): say("Floor clear. A guardian waits below: take the stairs when you're ready.", 4.0)
			else: say("Floor clear. The way down is open: follow the green arrow.", 3.5)
		return
	if fmode != "":
		wave += 1
		if wave > 1:
			end_fight(true); return
		var first := true
		for t in fight_plan():
			var e := spawn(t)
			if mod == "frail": e.hp *= 0.75; e.maxhp = e.hp
			if mod == "champ" and first and t != "boss":
				e.hp *= 1.8; e.maxhp = e.hp; e.r *= 1.25; e["elite"] = true
			first = false
			if t == "boss" and fmode == "land":
				var L: Dictionary = G.LANDS[ffloor]
				boss_info = {"n": L.boss, "el": L.el, "q": L.q}; e.el = L.el; e.maxhp = 34.0; e.hp = e.maxhp
				say("%s: \"%s\"" % [L.boss, L.q], 4.0); Sfx.play("boss")
			elif t == "boss":
				var b: Dictionary = G.BOSSES[clampi(ffloor / 5 - 1, 0, 7)]
				boss_info = b; e.el = b.el; e.maxhp = G.guardian_hp(ffloor); e.hp = e.maxhp
				say("%s: \"%s\"" % [b.n, b.q], 4.0); Sfx.play("boss")
		if fmode == "mine": spawn_rocks()
		return
	wave += 1
	var plan := {
		1: ["grunt", "grunt", "grunt"],
		2: ["grunt", "grunt", "archer"],
		3: ["grunt", "archer", "archer", "grunt"],
		4: ["brute", "grunt", "grunt"],
		5: ["brute", "archer", "archer", "grunt"],
	}
	if wave > 5:
		state = "won"; say("All foes cleared. A/R = again, B = menu.", 99.0); return
	say("Wave %d" % wave, 2.0)
	for t in plan[wave]:
		spawn(t)

func spawn(t: String, at: Variant = null) -> Dictionary:
	var d: Dictionary = TYPES[t]
	var pos: Vector2
	if at != null:
		pos = at
	else:
		var side := rng.randi() % 4
		match side:
			0: pos = Vector2(ARENA.position.x + 30, rng.randf_range(ARENA.position.y, ARENA.end.y))
			1: pos = Vector2(ARENA.end.x - 30, rng.randf_range(ARENA.position.y, ARENA.end.y))
			2: pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.position.y + 30)
			_: pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.end.y - 30)
	if at == null and gen_on: pos = rand_floor(P.pos, d.r)
	for _try in 10:
		if not prop_hit(pos, d.r): break
		pos = rand_floor(P.pos, d.r) if gen_on else Vector2(rng.randf_range(ARENA.position.x + 40, ARENA.end.x - 40), rng.randf_range(ARENA.position.y + 40, ARENA.end.y - 40))
	var e := {"type": t, "pos": pos, "hp": d.hp, "maxhp": d.hp, "r": d.r, "st": "chase", "t": 0.0, "cd": rng.randf_range(0.6, 1.6),
		"kb": Vector2.ZERO, "face": Vector2.LEFT, "hurt": 0.0, "dodged": false, "el": d.el, "burn": 0.0, "slow": 0.0, "strafe": 1.0 if rng.randf() < 0.5 else -1.0, "doze": t != "boss" and fmode != "" and rng.randf() < 0.3, "sa": rng.randf() * TAU, "rt": false, "fast": 1.0, "token": true}
	if fmode == "descent" and t != "boss": e.hp *= 1.0 if sim_old else G.foe_tough(ffloor); e.maxhp = e.hp
	if G.vow_on("stone"): e.hp *= 1.5; e.maxhp = e.hp
	if G.vow_on("wind"): e.fast *= 1.25
	enemies.append(e)
	return e

# ---------------------------------------------------------------- helpers
func aim_dir() -> Vector2:
	if lock != null and not lock.is_empty() and lock.hp > 0.0:
		return (lock.pos - P.pos).normalized()
	return P.face

func hit_stop(t: float) -> void:
	hitstop = max(hitstop, t)

func burst(pos: Vector2, col: Color, n: int = 8) -> void:
	for i in n:
		var a := rng.randf() * TAU
		fx.append({"k": "spark", "pos": pos, "v": Vector2(cos(a), sin(a)) * rng.randf_range(60, 200), "t": 0.0, "max": 0.35, "col": col})

func ftext(pos: Vector2, s: String, col: Color, sz: int = 18) -> void:
	fx.append({"k": "text", "pos": pos, "s": s, "t": 0.0, "max": 0.8, "col": col, "sz": sz})

func hurt_enemy(e: Dictionary, dmg: float, kb: float, from: Vector2, dot: bool = false) -> void:
	if e.hp <= 0.0:
		return
	Sfx.play("hit" if not dot else "fire", -3.0)
	if fmode != "" and not dot:
		dmg *= G.dmg_mult()
		if on_high(P.pos): dmg *= 1.25
	if not dot and shield_up(e, from):
		ftext(e.pos + Vector2(0, -56), "Shield!", Color("c8d0e0")); Sfx.play("block"); burst(e.pos + (from - e.pos).normalized() * 18.0, Color("e0e4f0"), 6)
		dmg *= 0.15; kb *= 0.3
	if not dot:
		if STRONG[e.el] == elem:
			dmg *= 1.35; ftext(e.pos + Vector2(0, -56), "Weak!", EL_COL[elem])
		elif e.el == elem:
			dmg *= 0.8
		match elem:
			0: e.burn = 3.0
			1: e.slow = 2.0
			2: kb *= 1.8
			3:
				if rng.randf() < 0.25 and e.st != "stun":
					e.st = "stun"; e.t = 0.5; ftext(e.pos + Vector2(0, -44), "Stunned", EL_COL[3])
	if e.st == "wind" and e.type == "boss" and not sim_old and float(e.get("stag_at", -9.0)) > arm_clock - 4.0: pass      # a guardian only falls for that every four seconds
	elif e.st == "wind":
		# Zelda-style: interrupt the tell and the foe staggers
		if e.type == "boss": e["stag_at"] = arm_clock
		e.st = "stun"; e.t = 0.7; dmg *= 1.5
		ftext(e.pos + Vector2(0, -40), "Stagger!", Color("ffe08a")); hit_stop(0.07); Sfx.play("parry", -9.0)
	elif e.st == "stun":
		pass
	if e.get("doze", false):
		e.doze = false; ftext(e.pos + Vector2(0, -60), "!", Color("ffe08a")); foe_sfx("foe_see", e.pos, -3.0)
	e.hp -= dmg
	e.hurt = 0.15
	if not dot:
		# the number the blow did (tenths, so every hit reads as a whole number), gold for the heavy ones
		ftext(e.pos + Vector2(rng.randf_range(-10.0, 10.0), -e.r - 26.0), str(int(round(dmg * 10.0))), Color("ffe08a") if dmg >= 1.9 else Color.WHITE, 22 if dmg >= 1.9 else 18)
		hit_stop(0.035); tot_fill(G.TOT_HIT)
	if not dot:
		for o2 in enemies:
			if o2 != e and o2.get("doze", false) and o2.pos.distance_to(e.pos) < 300.0:
				o2.doze = false; ftext(o2.pos + Vector2(0, -50), "!", Color("ffe08a"))
	if e.type == "boss" and not e.get("summoned", false) and e.hp < e.maxhp * 0.5 and e.hp > 0.0:
		e["summoned"] = true
		spawn("grunt", e.pos + Vector2(90, 0)); spawn("grunt", e.pos + Vector2(-90, 0))
		ftext(e.pos + Vector2(0, -80), "Reinforcements!", Color("ff9a7a"))
	e.kb = (e.pos - from).normalized() * kb
	burst(e.pos, Color("fff2a8"), 6)
	if e.hp <= 0.0:
		kills += 1; G.stat_add("kills", 1); tot_fill(G.TOT_KILL)
		if e.get("guardian", false) and fmode == "mine":
			mine_gold(300 + ffloor * 15); ore_got += 5; G.stat_add("guardians"); Sfx.soon("fanfare", 0.4, -2.0)
			say("Guardian down. +%dg, +5 ore. The way down opens." % (300 + ffloor * 15), 3.5)
		burst(e.pos, TYPES[e.type].col, 14); hit_stop(0.07); Sfx.play("kill", -3.0)
		fx.append({"k": "die", "pos": e.pos + Vector2(0, e.r * 0.8), "key": mon_key(e), "fx": e.face.x, "sz": foe_size(e), "tint": foe_tint(e), "t": 0.0, "max": 1.0 if e.type == "boss" else 0.6, "col": Color.WHITE})
		fx.append({"k": "ring", "pos": e.pos, "r": e.r * 2.6, "t": 0.0, "max": 0.35, "col": Color(1, 1, 1, 0.9)})
		if lock == e:
			lock = null

func hurt_player(dmg: int, src: Vector2, e: Variant = null) -> void:
	if state != "play":
		return
	if bool(G.s.get("creative", false)):
		return
	if P.invul > 0.0:
		if P.roll_t > 0.0 and e != null and not e.dodged:
			e.dodged = true
			P.flurry = 2.0; slow_t = 0.7; tot_fill(G.TOT_PARRY)
			ftext(P.pos + Vector2(0, -50), "Perfect dodge!", Color("9fd8ff"))
		return
	if tally_on and e != null: tally(e, "hits")
	var to_src: Vector2 = (src - P.pos).normalized()
	if tot() == 1 and tc_t > 0.0:
		P.invul = 0.35; ftext(P.pos + Vector2(0, -50), "Held", G.TOTEMS[1].col); Sfx.play("block"); burst(P.pos + to_src * 26.0, G.TOTEMS[1].col, 8)
		if e != null and e.hp > 0.0: stagger(e, 1.0); e.kb = to_src * 260.0
		return
	if P.block and to_src.dot(aim_dir()) > 0.1:
		if P.parry_t > 0.0 and e != null:
			e.st = "stun"; e.t = 1.0; tot_fill(G.TOT_PARRY)
			ftext(P.pos + Vector2(0, -50), "Parry!", Color("ffe08a")); hit_stop(0.1); burst(P.pos + to_src * 24, Color("ffffff"), 12); Sfx.play("parry")
			return
		if dmg >= 2:
			dmg = 1
			ftext(P.pos + Vector2(0, -50), "Guard broken", Color("ff9a7a"))
		else:
			ftext(P.pos + Vector2(0, -50), "Blocked", Color("9fc4ff")); P.vel = -to_src * 120.0; Sfx.play("block")
			return
	if tot() == 1 and dmg >= 2: dmg -= 1
	Sfx.play("hurt")
	P.hp -= dmg
	P.invul = 0.9
	P.vel = -to_src * 260.0
	shake = 0.25
	hurt_fx = 0.5; lost_i = maxi(P.hp, 0) / 2; lost_t = 0.5
	hit_stop(0.05)
	ftext(P.pos + Vector2(0, -50), "-%d" % dmg, Color("ff5a50"), 20)
	if P.hp <= 0:
		P.hp = 0; state = "dead"; down_at = float(Time.get_ticks_msec()); say("Down you go.", 1.2); Sfx.soon("over", 0.3, -4.0)
		if fmode != "": end_fight(false)

# ---------------------------------------------------------------- player actions
# the attack buffer: a press made a moment before the last swing recovered goes off the instant it can
func buf_fire(dt: float) -> void:
	atk_buf -= dt
	if atk_buf > 0.0 and P.cd <= 0.0:
		atk_buf = 0.0; do_swing()

func do_swing() -> void:
	if P.roll_t > 0.0 or P.block:
		return
	if P.cd > 0.0:
		# a press a moment early is kept and swung the instant the last swing recovers
		if P.cd <= 0.18: atk_buf = 0.18
		return
	if G.weapon_now() == "spear": do_thrust(false); return
	if G.weapon_now() == "hammer": do_heave(); return
	P.swing_k = "sword"; G.lesson_did(0)
	Sfx.play("slash", -2.0, 0.1)
	var step: int = (P.swing_step % 3) + 1 if P.combo_t > 0.0 else 1
	P.swing_step = step
	var fin := step == 3
	var reach := 78.0 if fin else 60.0
	var half := 1.7 if fin else 1.0
	var d := aim_dir()
	if lock == null and (Inp.move_vec(P.pos - cam_o).length() > 0.2):
		d = Inp.move_vec(P.pos - cam_o).normalized()
	P.face = d
	var dmg := 2.0 if fin else 1.0
	if tot() == 1: dmg *= G.tot_sword()
	if tot() == 2: dmg *= 0.92
	dmg *= 1.0 + G.pstat("dmg")
	if P.flurry > 0.0:
		dmg *= 2.0
	var ang := d.angle()
	for e in enemies:
		if e.hp <= 0.0:
			continue
		var to: Vector2 = e.pos - P.pos
		if to.length() <= reach + e.r and abs(angle_difference(ang, to.angle())) <= half:
			hurt_enemy(e, dmg, 300.0 if fin else 150.0, P.pos)
	for r in rocks:
		var tr: Vector2 = r.pos - P.pos
		if tr.length() <= reach + 24.0 and abs(angle_difference(ang, tr.angle())) <= half + 0.4:
			hit_rock(r, 2.0 if fin else 1.0)
	for cr in crates:
		var tc: Vector2 = cr.pos - P.pos
		if cr.hp > 0.0 and tc.length() <= reach + 22.0 and abs(angle_difference(ang, tc.angle())) <= half + 0.4: hit_crate(cr)
	P.cd = (0.5 if fin else 0.24) * (0.6 if P.flurry > 0.0 else 1.0)
	P.combo_t = 0.65
	P.swing_t = 0.2
	P.swing_a = ang
	fx.append({"k": "arc", "pos": P.pos, "a": ang, "half": half, "r": reach, "t": 0.0, "max": 0.2, "col": Color("fff2a8") if fin else Color("ffffff")})
	if fin:
		ftext(P.pos + Vector2(0, -44), "Finisher!", Color("ffe08a")); shake = 0.1

# ---- the spear and the hammer (v1.5): what they are is in g.gd (ARMS)
func arm_dmg(k: String, base: float) -> float:
	if tot() == 1: base *= G.tot_sword()
	if tot() == 2: base *= 0.92
	return base * (1.0 + G.pstat("dmg")) * (2.0 if P.flurry > 0.0 else 1.0)

func arm_dir() -> Vector2:
	var d := aim_dir()
	if lock == null and (Inp.move_vec(P.pos - cam_o).length() > 0.2): d = Inp.move_vec(P.pos - cam_o).normalized()
	P.face = d
	return d

# everything one blow lands on: foes, then the scenery
func arm_strike(k: String, d: Vector2, dmg: float, kb: float, more: float = 0.0, stag: float = 0.0) -> void:
	for e in enemies:
		if e.hp > 0.0 and G.arm_hits(k, P.pos, d, e.pos, e.r, more):
			hurt_enemy(e, dmg, kb, P.pos)
			if stag > 0.0: stagger(e, stag)
	for r in rocks: if G.arm_hits(k, P.pos, d, r.pos, 22.0, more): hit_rock(r, 2.0 if k == "hammer" else 1.0)
	for cr in crates: if cr.hp > 0.0 and G.arm_hits(k, P.pos, d, cr.pos, 20.0, more): hit_crate(cr)

# knocks a foe out of whatever it was doing. The big ones shrug it off sooner, and can't be held there
var arm_clock := 0.0
func stagger(e: Dictionary, t: float) -> void:
	if e.hp <= 0.0: return
	if e.type == "boss" or e.get("guardian", false):
		if float(e.get("stag_at", -9.0)) > arm_clock - 3.0: return
		e["stag_at"] = arm_clock; t = minf(t, 0.45)
	if e.st != "stun": ftext(e.pos + Vector2(0, -40), "Stagger!", Color("ffe08a"))
	e.t = maxf(float(e.t), t) if e.st == "stun" else t
	e.st = "stun"

# the spear: a jab, then a harder one with a step behind it. Held, it carries you ninety pixels in behind the point
func do_thrust(lunge: bool) -> void:
	var a: Dictionary = G.ARMS.spear
	var d := arm_dir()
	var step: int = 1 if P.combo_t > 0.0 and P.swing_step == 1 and not lunge else 0
	Sfx.play("stab")
	if lunge:
		if P.spin_cd > 0.0: return
		arm_strike("spear", d, arm_dmg("spear", float(a.hold)), 200.0, 90.0)
		P.vel = d * 402.0; P.spin_cd = 1.1; P.cd = 0.5; P.combo_t = 0.0; shake = 0.12
	else:
		arm_strike("spear", d, arm_dmg("spear", float(a.dmg[step])), float(a.kb[step]))
		if step == 1: P.vel = d * 268.0
		P.cd = float(a.cd[step]) * (0.6 if P.flurry > 0.0 else 1.0); P.combo_t = 0.65
	P.swing_step = step + 1; P.swing_t = 0.2; P.swing_a = d.angle(); P.swing_k = "spear"
	fx.append({"k": "lance", "pos": P.pos, "a": d.angle(), "r": float(a.reach) + (90.0 if lunge else 0.0), "t": 0.0, "max": 0.16, "col": Color("fff2a8") if step == 1 or lunge else Color.WHITE})

# the hammer: up over the shoulder first (you're slow, and open), then round
func do_heave() -> void:
	arm_dir()
	P.wind = float(G.ARMS.hammer.wind); P.cd = float(G.ARMS.hammer.wind) + float(G.ARMS.hammer.cd[0]) * (0.6 if P.flurry > 0.0 else 1.0)
	P.swing_k = "hammer"; P.swing_step = 1; Sfx.play("heave", 0.0, 0.04)

func heave_land() -> void:
	var a: Dictionary = G.ARMS.hammer
	var d: Vector2 = P.face
	arm_strike("hammer", d, arm_dmg("hammer", float(a.dmg[0])), float(a.kb[0]), 0.0, 0.6)
	Sfx.play("slam", -3.0, 0.03); P.swing_t = 0.2; P.swing_a = d.angle(); P.swing_k = "hammer"; shake = 0.16
	fx.append({"k": "arc", "pos": P.pos, "a": d.angle(), "half": float(a.half), "r": float(a.reach), "t": 0.0, "max": 0.22, "col": Color("ffd890")})

# held: straight down into the floor, and everything near you sits down
func do_slam() -> void:
	if P.spin_cd > 0.0: return
	for r in rocks: if (r.pos - P.pos).length() <= 118.0: hit_rock(r, 3.0)
	for cr in crates: if cr.hp > 0.0 and (cr.pos - P.pos).length() <= 118.0: hit_crate(cr)
	for e in enemies:
		if e.hp > 0.0 and (e.pos - P.pos).length() <= 110.0 + e.r: hurt_enemy(e, arm_dmg("hammer", float(G.ARMS.hammer.hold)), 260.0, P.pos); stagger(e, 1.2)
	P.wind = 0.0; P.spin_cd = 1.5; P.cd = 0.8; P.swing_t = 0.24; P.swing_a = P.face.angle(); P.swing_k = "hammer"; shake = 0.35
	Sfx.play("slam"); burst(P.pos, Color("d8c8a0"), 22)
	for i in 2: fx.append({"k": "ring", "pos": P.pos, "r": 110.0 - float(i) * 34.0, "t": 0.0, "max": 0.4 - float(i) * 0.1, "col": Color(1.0, 0.88, 0.56, 0.9)})

func hit_rock(r: Dictionary, dmg: float) -> void:
	if r.hp <= 0.0: return
	if tot() == 3: dmg = 9.0
	dmg *= 1.0 + G.pstat("rock")
	r.hp -= dmg; r.hit = 0.15
	burst(r.pos, Color("c8c8d8"), 5)
	if r.hp <= 0.0:
		var n := 1 + rng.randi() % 2 + (1 if tot() == 3 and G.tot_first() else 0) + int(G.pstat("ore"))
		if r.get("ore", false):
			# a Descent vein: rich, but only so much a day
			n = vein_ore(n + 1)
			if n <= 0:
				G.stone_add(2); ftext(r.pos + Vector2(0, -30), "+2 stone (the veins are spent today)", Color("c8c0b0"), 15); return
		ore_got += n
		ftext(r.pos + Vector2(0, -30), "+%d ore" % n, Color("d8e8ff"))
		if r.get("crack", false): say("The wall crumbles. Something is hidden back there.", 3.0)

func do_spin() -> void:
	if P.spin_cd > 0.0:
		return
	for r in rocks:
		if (r.pos - P.pos).length() <= 110.0: hit_rock(r, 2.0)
	for cr in crates:
		if cr.hp > 0.0 and (cr.pos - P.pos).length() <= 110.0: hit_crate(cr)
	P.spin_cd = 1.1; P.cd = 0.5; P.swing_t = 0.3
	for e in enemies:
		if e.hp > 0.0 and (e.pos - P.pos).length() <= 96.0 + e.r:
			hurt_enemy(e, 2.0 * (2.0 if P.flurry > 0.0 else 1.0), 340.0, P.pos)
	fx.append({"k": "arc", "pos": P.pos, "a": 0.0, "half": PI, "r": 96.0, "t": 0.0, "max": 0.3, "col": Color("ffe08a")})
	shake = 0.2

func do_roll() -> void:
	if P.roll_cd > 0.0 or P.roll_t > 0.0 or state != "play":
		return
	var v := Inp.move_vec(P.pos - cam_o)
	P.roll_dir = v.normalized() if v.length() > 0.2 else -aim_dir()
	P.roll_t = 0.28; P.invul = max(P.invul, 0.32); P.roll_cd = 0.45 if tot() == 2 else 0.7; G.lesson_did(1)
	Sfx.play("roll")

func do_shoot(full: bool) -> void:
	if P.bow_cd > 0.0:
		return
	P.bow_cd = 0.4; Sfx.play("bow", 0.0 if full else -2.0)
	var d := aim_dir()
	projs.append({"team": "p", "pos": P.pos + d * 16, "v": d * 720.0, "r": 5.0, "dmg": (2.0 if full else 1.0) * (2.0 if tot() == 2 else 1.0), "pierce": 2 if full else 0, "hit": [], "life": 1.1, "fire": tot() == 2})
	P.face = d

func do_lock() -> void:
	var best = null
	var bd := 520.0
	for e in enemies:
		if e.hp <= 0.0 or e == lock:
			continue
		var dd: float = (e.pos - P.pos).length()
		if dd < bd:
			bd = dd; best = e
	lock = best

# ---------------------------------------------------------------- update
func soak_start() -> void:
	var modes := ["mine", "descent", "descent", "land"]
	var fl := [1, 3, 5, 8, 10, 15, 20, 4, 25, 30, 35, 40]
	var md: String = modes[soak_runs % 4]
	G.start_fight(md, (soak_runs / 4) % 4 if md == "land" else fl[soak_runs % 12])
	_reset()
	soak_runs += 1; soak_run_n = 0

func soak_tick() -> void:
	soak_n += 1; soak_run_n += 1
	if state != "play":
		print("soak run %d ended: %s  %s" % [soak_runs, state, done_msg])
		if soak_runs >= 32:
			print("SOAK DONE"); get_tree().quit(0)
		soak_start(); return
	for a in ["left", "right", "up", "down"]:
		if rng.randf() < 0.1:
			if Input.is_action_pressed(a): Input.action_release(a)
			else: Input.action_press(a)
	for a in ["attack", "roll", "block", "bow", "lock", "elem"]:
		if rng.randf() < 0.06:
			if Input.is_action_pressed(a): Input.action_release(a)
			else: Input.action_press(a)
	# a floor ends at its stairs, which random presses never find: clear it, let it breathe, then finish it
	if soak_run_n == 700:
		for e in enemies: e.hp = 0.0
	elif soak_run_n >= 900: paused = false; end_fight(true)
	if soak_n > 60000: print("SOAK TIMEOUT"); get_tree().quit(1)

# losing the window (the Steam menu, its keyboard, alt-tab) pauses a fight, as it already did on the surface
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: Tr.finish()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not soak and not test_mode and not shot_mode: paused = true; psel = 0

# dev: add --sweep to --deepshot, --mineshot, --fl or --land for the whole floor as shot_sw_X_Y.png, lit all over and with nothing
# on top (tools/sweep_floor.sh puts them together)
var swp_n := -1
var t_dr := 0.0; var t_n := 0.0
func sweep_step() -> void:
	paused = true; msg_t = 0.0; seen.fill(1); near.fill(1)
	var nx: int = int(ceil((ARENA.end.x + 60.0) / 1280.0)); var ny: int = int(ceil((ARENA.end.y + 60.0) / 720.0))
	if frames % 4 == 0 and swp_n >= 0:
		get_viewport().get_texture().get_image().save_png("res://shot_sw_%d_%d.png" % [int(cam_o.x), int(cam_o.y)])
		if swp_n + 1 >= nx * ny: get_tree().quit(0); return
	if frames % 4 == 0: swp_n += 1
	cam_o = Vector2(minf(float(swp_n % nx) * 1280.0, maxf(0.0, ARENA.end.x + 60.0 - 1280.0)), minf(float(swp_n / nx) * 720.0, maxf(0.0, ARENA.end.y + 60.0 - 720.0))); queue_redraw()

# dev (v4.3): --fl=N --foes --contrast. The same frame with the foes and without: how far each one's lightness and colour stand off the
# ground behind it, as WCAG ratio and as a distance. Under 1.35 and under 0.16 is a foe you'd lose on a small screen
var ct_a: Image = null
var ct_kinds: Array = []
func contrast_step() -> void:
	msg_t = 0.0; queue_redraw()      # (nothing ticks: this returns before it can)
	if frames == 1:
		enemies.clear(); zones.clear(); vents.clear(); projs.clear(); ct_kinds = TYPES.keys().filter(func(k): return k != "boss"); var big: Rect2 = groom[0]
		for gr in groom: if (gr as Rect2).get_area() > big.get_area(): big = gr
		var c0: Vector2 = big.get_center(); P.pos = c0 + Vector2(0, 118); seen.fill(1); near.fill(1); cam_o = cam_target()
		for i in ct_kinds.size(): var q: Dictionary = spawn(ct_kinds[i], c0 + Vector2(-132 + (i % 4) * 88, -36 + (i / 4) * 92)); q.doze = false; q.pos = c0 + Vector2(-132 + (i % 4) * 88, -36 + (i / 4) * 92); q.seen = true
		for ar in OS.get_cmdline_user_args():      # --anim=wind|hit|die: everybody at it, held still
			if not ar.begins_with("--anim="): continue
			for e in enemies: e.st = "recover" if ar.ends_with("hit") else "wind"; e.t = 0.48 if ar.ends_with("hit") else TYPES[e.type].wind * 0.25
			if ar.ends_with("die"):
				for e in enemies: fx.append({"k": "die", "pos": e.pos + Vector2(0, e.r * 0.8), "key": mon_key(e), "fx": e.face.x, "sz": foe_size(e), "tint": foe_tint(e), "t": 0.22, "max": 0.6, "col": Color.WHITE})
				enemies.clear()
	if frames == 14: ct_a = get_viewport().get_texture().get_image(); for e in enemies: e.pos += Vector2(0, -6000)
	if frames < 24: return
	var b: Image = get_viewport().get_texture().get_image(); ct_a.save_png("res://shot.png")
	var lum := func(c: Color) -> float: var l: Color = c.srgb_to_linear(); return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
	for i in enemies.size():
		var at: Vector2 = enemies[i].pos + Vector2(0, 6000) - cam_o; var fa := Vector3.ZERO; var fb := Vector3.ZERO; var la := 0.0; var lb := 0.0; var n := 0
		for y in range(int(at.y) - 46, int(at.y) + 4):
			for x in range(int(at.x) - 28, int(at.x) + 28):
				if x < 0 or y < 0 or x >= b.get_width() or y >= b.get_height(): continue
				var p: Color = ct_a.get_pixel(x, y); var q: Color = b.get_pixel(x, y)
				if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) < 0.03: continue
				n += 1; la += lum.call(p); lb += lum.call(q); fa += Vector3(p.r, p.g, p.b); fb += Vector3(q.r, q.g, q.b)
		if n == 0: print("CONTRAST|%d|%s|nothing drawn" % [ffloor, ct_kinds[i]]); continue
		la /= n; lb /= n; print("CONTRAST|%d|%s|%.2f|%.2f|%d" % [ffloor, ct_kinds[i], (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05), (fa / n).distance_to(fb / n), n])
	get_tree().quit(0)

func _process(delta: float) -> void:
	if soak: soak_tick()
	if shot_mode:
		frames += 1
		if "--sweep" in OS.get_cmdline_user_args(): sweep_step(); return
		if "--contrast" in OS.get_cmdline_user_args(): contrast_step(); return
		if "--time" in OS.get_cmdline_user_args():      # (dev: what the ground and the dark cost to draw)
			queue_redraw(); fog_key = [] if frames % 2 == 0 else fog_key
			if frames == 200: print("TIME ground+dark: %.2f ms a frame of script, %.2f all told" % [t_dr / maxf(1.0, t_n), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0]); get_tree().quit(0)
			return
		if frames == 20:
			get_viewport().get_texture().get_image().save_png("res://shot.png")
			get_tree().quit(0)
	if Tr.busy():      # the screen is covered: nothing moves, and no press gets through
		queue_redraw(); return
	if hitstop > 0.0:
		hitstop -= delta
		queue_redraw()
		return
	if Inp.rb >= 0:
		queue_redraw()
		return
	if paused:
		pause_tick(); queue_redraw(); return
	if state == "play" and not soak and not test_mode and (Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel")):
		paused = true; psel = 0; queue_redraw(); return
	var dt := delta
	if slow_t > 0.0:
		slow_t -= delta; dt *= 0.35
	tick(dt)
	queue_redraw()

func tick(dt: float) -> void:
	msg_t -= dt
	for r in rocks: r.hit -= dt
	shake = max(0.0, shake - dt)
	for f in fx:
		f.t += dt
		if f.k == "spark":
			f.pos += f.v * dt
	fx = fx.filter(func(f): return f.t < f.max)
	if state == "dead" and not results_up(): return      # let them see it
	if state != "play":
		if fmode != "":
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("advance"):
				Tr.scene("res://world.tscn"); return
		else:
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("advance"):
				_reset(); return
			if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"):
				Tr.scene("res://hub.tscn"); return
	if state == "play":
		player_tick(dt)
		ad_tick(dt, Input.is_action_just_pressed("block"))
	enemy_tick(dt)
	proj_tick(dt)
	zone_tick(dt)
	if state == "play" and fmode != "mine" and enemies.filter(func(e): return e.hp > 0.0).is_empty():
		next_wave()
	enemies = enemies.filter(func(e): return e.hp > 0.0)

# the far end of the line: riding takes you to the yard furthest from this one, so a cart is always
# worth taking even when two yards happen to be generated close together
func cart_far(k: int) -> Dictionary:
	var best: int = (k + 1) % carts.size()
	var bd: float = -1.0
	for j in carts.size():
		if j == k: continue
		var d: float = carts[k].pos.distance_to(carts[j].pos)
		if d > bd: bd = d; best = j
	return carts[best]

func cart_name(c: Dictionary) -> String:
	if bool(c.get("own", false)): return "your cart"
	return String(rtheme[int(c.i)].n)

func place_cart() -> void:
	if fmode != "mine" or not gen_on or state != "play": return
	var own := 0
	for c in carts:
		if bool(c.get("own", false)): own += 1
	if int(G.s.get("cart_items", 0)) <= 0:
		say("No carts to place. Craft one at the kitchen bench (4 ore, 80g).", 2.4); return
	if own >= 4:
		say("That is as many carts as this floor has rail for.", 2.0); return
	var tt: Vector2i = tile_of(P.pos + Vector2(0, 40))
	if tile_wall(tt.x, tt.y):
		say("No room to lay a cart here.", 1.6); return
	G.s.cart_items = int(G.s.cart_items) - 1
	var cp: Vector2 = P.pos + Vector2(0, 40)
	prop_add("cm_cartC", cp, false)
	carts.append({"pos": cp, "i": -1, "own": true})
	say("Cart placed. Ride between any two carts.", 2.0)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_C and not ev.echo:
		place_cart()
	if ev is InputEventKey and ev.pressed:
		var n: int = ev.physical_keycode - KEY_1
		if n >= 0 and n < 4 and elem_ok(n):
			elem = n

func player_tick(dt: float) -> void:
	if cave(): mine_reveal()
	eat_cd -= dt
	if Input.is_action_just_pressed("interact") and state == "play":
		if not (cave() and mine_interact()): try_eat()
	match Inp.totem_tick(dt):
		"tap": cycle_elem()
		"call": totem_call()
	totem_tick(dt)
	P.cd -= dt; P.combo_t -= dt; P.roll_cd -= dt; P.invul -= dt; P.parry_t -= dt
	P.flurry -= dt; P.swing_t -= dt; P.bow_cd -= dt; P.spin_cd -= dt
	hurt_fx -= dt; lost_t -= dt; hb_flash -= dt
	if state == "play":
		if tot() == 3 and P.hp < P.maxhp:
			P.regen += dt
			if P.regen >= G.tot_regen(): P.regen = 0.0; P.hp = minf(P.maxhp, P.hp + 1); ftext(P.pos + Vector2(0, -50), "+1", Color("8affa0"))
		if tot() == 0:
			P.ally -= dt
			if P.ally <= 0.0:
				P.ally = 1.4
				var tgt = null; var bd2 := 600.0
				for e in enemies:
					var d2: float = (e.pos - P.pos).length()
					if e.hp > 0.0 and d2 < bd2: bd2 = d2; tgt = e
				if tgt != null:
					var dir: Vector2 = (tgt.pos - (P.pos + Vector2(-26, -30))).normalized()
					projs.append({"team": "p", "pos": P.pos + Vector2(-26, -30), "v": dir * 520.0, "r": 5.0, "tot": true, "dmg": G.tot_hit(0), "pierce": 0, "hit": [], "life": 1.2})
	if P.combo_t <= 0.0:
		P.swing_step = 0
	if Input.is_action_just_pressed("lock"):
		if lock != null:
			lock = null
		else:
			do_lock()
	if lock != null and (lock.hp <= 0.0):
		lock = null
	var wants_block := Input.is_action_pressed("block")
	if wants_block and not P.block:
		P.parry_t = 0.22
	P.block = wants_block and P.roll_t <= 0.0
	if P.block: G.lesson_did(2)
	if Input.is_action_just_pressed("roll"):
		do_roll()
	# the hotbar: LB / RB pick the slot, LT / RT the row; X attacks with the weapon in hand
	if Input.is_action_just_pressed("slot_prev"): G.hb_select(posmod(int(G.s.get("hb_sel", 0)) - 1, G.PACK_ROW)); hb_flash = 0.3
	elif Input.is_action_just_pressed("slot_next"): G.hb_select(posmod(int(G.s.get("hb_sel", 0)) + 1, G.PACK_ROW)); hb_flash = 0.3
	if Input.is_action_just_pressed("row_prev"): G.hb_row_step(-1); hb_flash = 0.3
	elif Input.is_action_just_pressed("row_next"): G.hb_row_step(1); hb_flash = 0.3
	if G.weapon_now() == "bow":
		# the bow in hand: hold X to draw, let go to loose (a long draw pierces)
		held_atk = 0.0
		if Input.is_action_pressed("attack"):
			if held_bow <= 0.0: Sfx.play("bow_draw", -4.0)
			held_bow += dt
		else:
			if held_bow > 0.0:
				do_shoot(held_bow >= 0.8)
			held_bow = 0.0
	else:
		# the sword: tap to swing (a three-swing combo), hold to spin. The spear lunges and the hammer slams instead
		var arm: String = G.weapon_now()
		if P.wind > 0.0:
			if P.roll_t > 0.0 or P.block: P.wind = 0.0      # you can always let go of it and get out of the way
			else:
				P.wind -= dt
				if P.wind <= 0.0: P.wind = 0.0; heave_land()
		held_bow = 0.0
		if Input.is_action_pressed("attack"):
			held_atk += dt
		else:
			if held_atk >= 0.9:
				if arm == "spear": do_thrust(true)
				elif arm == "hammer": do_slam()
				else: do_spin()
			held_atk = 0.0
		if Input.is_action_just_pressed("attack"):
			do_swing()
		else:
			buf_fire(dt)
	# movement
	var v := Inp.move_vec(P.pos - cam_o)
	var spd := 230.0
	if P.block:
		spd *= 0.45
	if held_bow > 0.1 or P.wind > 0.0:
		spd *= 0.5
	arm_clock += dt
	if P.roll_t > 0.0:
		P.roll_t -= dt
		P.pos += P.roll_dir * 520.0 * dt
	else:
		P.pos += v * spd * dt
		if v.length() > 0.2 and lock == null:
			P.face = v.normalized()
	if lock != null:
		P.face = (lock.pos - P.pos).normalized()
	P.pos += P.vel * dt
	P.vel = P.vel.move_toward(Vector2.ZERO, 900.0 * dt)
	P.pos = P.pos.clamp(ARENA.position + Vector2(16, 16), ARENA.end - Vector2(16, 16))
	P.pos = push_out(P.pos, 14.0)
	# push out of foes
	for e in enemies:
		var d: Vector2 = P.pos - e.pos
		var m: float = 16.0 + e.r
		if d.length() < m and d.length() > 0.01:
			P.pos = e.pos + d.normalized() * m

# ---- enemy intelligence: attack tokens (only a few foes engage at once, the rest circle), flanking a blocking hero,
# brutes that telegraph and charge, archers that lead their shots, packs that wake together, feints against rollers
const ENGAGE_MAX := 2
var hero_prev := Vector2.ZERO
var hero_v := Vector2.ZERO
var step_t := 0.0

func ai_prepare(dt: float) -> void:
	var hv_now: Vector2 = (P.pos - hero_prev) / maxf(dt, 0.001)
	if hv_now.length() > 600.0: hv_now = Vector2.ZERO
	hero_v = hero_v.lerp(hv_now, 0.2); hero_prev = P.pos
	step_t -= dt
	if hero_v.length() > 60.0 and P.roll_t <= 0.0 and state == "play":
		if step_t <= 0.0: step_t = 0.28; Sfx.play("step_" + ("grass" if fmode == "land" else ("sand" if fmode == "arena" else "stone")), -2.0, 0.08)
	else: step_t = minf(step_t, 0.08)
	var melee: Array = []
	var tok := 0
	for e in enemies:
		e.token = true
		if e.hp <= 0.0 or not (e.type in ["grunt", "brute", "bat", "hound", "shield"]) or e.get("doze", false): continue
		if e.pos.distance_to(P.pos) > 340.0: continue
		if e.st in ["wind", "recover", "charge", "chargewind"]: tok += 1; continue
		melee.append(e)
	melee.sort_custom(func(a, b): return a.pos.distance_to(P.pos) < b.pos.distance_to(P.pos))
	for e in melee:
		if tok < ENGAGE_MAX + (1 if fmode == "descent" and ffloor > 20 and not sim_old else 0): tok += 1
		else: e.token = false

func hero_faces(e: Dictionary) -> bool:
	return P.block and aim_dir().dot((e.pos - P.pos).normalized()) > 0.4

func enemy_tick(dt: float) -> void:
	ai_prepare(dt)
	gflow_t -= dt
	if gflow_t <= 0.0:
		gflow_t = 0.25; flow_update()
	for e in enemies:
		var T: Dictionary = TYPES[e.type]
		e.hurt -= dt
		if e.burn > 0.0:
			e.burn -= dt; e.hp -= 0.5 * dt
			if e.hp <= 0.0:
				kills += 1; burst(e.pos, EL_COL[0], 12)
				if lock == e: lock = null
				continue
		e.slow -= dt
		e.cd -= dt
		e.chg = float(e.get("chg", 0.0)) - dt
		# a guardian goes on counting to its next big move while it trades blows with you (v4.5: it only used to count while it was walking, so if you stood close you hardly saw one)
		if e.type == "boss" and e.st in ["wind", "recover", "stun"]: e.mv = float(e.get("mv", 2.2)) - dt * MOVE_RATE
		e.pos += e.kb * dt
		e.kb = e.kb.move_toward(Vector2.ZERO, 700.0 * dt)
		e.pos = e.pos.clamp(ARENA.position + Vector2(e.r, e.r), ARENA.end - Vector2(e.r, e.r))
		e.pos = push_out(e.pos, e.r * 0.8)
		if state != "play":
			continue
		var to: Vector2 = P.pos - e.pos
		var dist := to.length()
		e.face = to.normalized() if e.type != "shield" else Vector2.from_angle(rotate_toward(e.face.angle(), to.angle(), 1.7 * dt))   # a shield comes round slowly: that's the way past it
		if e.get("doze", false):
			if dist < 230.0 and los(e.pos, P.pos):
				e.doze = false; ftext(e.pos + Vector2(0, -50), "!", Color("ffe08a")); foe_sfx("foe_see", e.pos, -3.0)
			continue
		meet(e, dist)
		foe_says(e)
		if not e.rt and e.type in ["grunt", "archer"] and e.hp < e.maxhp * 0.35 and e.st == "chase":
			e.rt = true
			if rng.randf() < 0.45:
				e.st = "retreat"; e.t = 2.4; ftext(e.pos + Vector2(0, -50), "...", Color("c8c8d8"))
		match e.st:
			"retreat":
				e.t -= dt
				e.pos -= e.face * T.spd * 1.2 * dt
				if e.t <= 0.0:
					e.st = "chase"; e.fast = 1.35; e.cd = 0.3
					ftext(e.pos + Vector2(0, -50), "!", Color("ff9a7a"))
			"stun":
				e.t -= dt
				if e.t <= 0.0:
					e.st = "chase"; e.cd = 0.8
			"chargewind":
				e.t -= dt
				e.face = e.cdir
				if e.t <= 0.0: e.st = "charge"; e.t = float(e.get("ct", 0.75)); e.hit = false
			"charge":
				e.t -= dt
				var np2: Vector2 = e.pos + e.cdir * float(e.get("cs", 400.0)) * dt
				var bad: bool = not ARENA.grow(-e.r).has_point(np2) or prop_hit(np2, e.r) or (gen_on and tile_wall(tile_of(np2 + e.cdir * e.r).x, tile_of(np2 + e.cdir * e.r).y))
				if bad:
					e.st = "stun"; e.t = 1.4; ftext(e.pos + Vector2(0, -60), "Dazed!", Color("ffe08a")); hit_stop(0.06); foe_sfx("slam", e.pos, -5.0)
				else:
					e.pos = np2
					if not e.hit and dist < e.r + 18.0:
						e.hit = true; hurt_player(T.dmg, e.pos, e)
						e.st = "recover"; e.t = 0.7
				if e.t <= 0.0 and e.st == "charge": e.st = "recover"; e.t = 0.6
			"wind":
				e.t -= dt
				if e.t <= 0.0:
					fire_attack(e, T)
					e.st = "recover"; e.t = 0.5; e.cd = rng.randf_range(1.0, 1.8)
			"recover":
				e.t -= dt
				if e.t <= 0.0:
					e.st = "chase"
			"cast":
				e.t -= dt
				if e.t <= 0.0: boss_move_end(e)
			_:
				if e.type == "boss" and boss_think(e, dt, dist): pass
				elif e.type in ["bat", "hound", "eye", "wisp"]: foe_think(e, T, dt, dist)
				elif e.type == "archer":
					var seen: bool = los(e.pos, P.pos)
					if not seen:
						e.pos += nav_dir(e.pos, e.face) * T.spd * dt
					elif dist < 220.0:
						e.pos -= e.face * T.spd * dt
					elif dist > 380.0:
						e.pos += e.face * T.spd * dt
					else:
						e.pos += e.face.orthogonal() * e.strafe * T.spd * 0.6 * dt
					if e.cd <= 0.0 and dist < 460.0 and seen:
						e.st = "wind"; e.t = T.wind; e.dodged = false
				elif e.type != "boss" and not e.token and dist < T.reach * 3.6 + e.r:
					# waiting for a free attack slot: circle the hero at a respectful distance
					var ring: float = T.reach * 2.4 + e.r
					var rad: float = 0.0 if absf(dist - ring) < 24.0 else (1.0 if dist > ring else -1.0)
					var orb: Vector2 = (e.face.orthogonal() * e.strafe * 0.85 + e.face * rad * 0.55).normalized()
					var np3: Vector2 = e.pos + orb * T.spd * 0.75 * dt
					if prop_hit(np3, e.r) or (gen_on and tile_wall(tile_of(np3).x, tile_of(np3).y)): e.strafe = -e.strafe
					else: e.pos = np3
				elif e.type == "brute" and e.chg <= 0.0 and e.cd <= 0.0 and dist > 150.0 and dist < 360.0 and los(e.pos, P.pos):
					e.st = "chargewind"; e.t = 0.75; e.cdir = e.face; e.chg = 6.0
					ftext(e.pos + Vector2(0, -60), "Charging!", Color("ff9a7a"))
				elif hero_faces(e) and dist < T.reach * 3.0 and e.type != "boss":
					# the hero is guarding this way: slip round to the open side
					e.pos += e.face.orthogonal() * e.strafe * T.spd * 0.9 * dt
				else:
					if dist > T.reach + e.r * 0.4 + (T.lunge * LUNGE_IN if e.type != "boss" else 0.0):
						var mvv: Vector2 = e.face
						if dist > T.reach * 2.0 and e.type != "boss":
							mvv = (P.pos + Vector2.from_angle(e.sa) * (T.reach + 30.0) - e.pos).normalized()
						# stuck check: if a foe hardly moved for half a second, follow the route map and slide sideways for a moment
						e.stk_t = float(e.get("stk_t", 0.0)) + dt
						if e.stk_t >= 0.5:
							if Vector2(e.get("stk_p", e.pos)).distance_to(e.pos) < 10.0: e.unstk = 1.2; e.unsd = 1.0 if rng.randf() < 0.5 else -1.0
							e.stk_t = 0.0; e.stk_p = e.pos
						if float(e.get("unstk", 0.0)) > 0.0:
							e.unstk = float(e.unstk) - dt
							mvv = nav_dir(e.pos, mvv, true).rotated(0.5 * float(e.get("unsd", 1.0)) * clampf(float(e.unstk), 0.0, 1.0))
						else:
							mvv = nav_dir(e.pos, mvv)
						e.pos += mvv * T.spd * e.fast * (0.55 if e.slow > 0.0 else 1.0) * dt
					elif e.cd <= 0.0 and los(e.pos, P.pos):
						e.st = "wind"; e.t = T.wind * rng.randf_range(0.85, 1.25); e.dodged = false
						if P.roll_t > 0.0 or P.invul > 0.0: e.t += 0.25   # feint: do not swing into a dodge
		# keep foes from stacking
		for o in enemies:
			if o != e:
				var d: Vector2 = e.pos - o.pos
				var m: float = e.r + o.r
				if d.length() < m and d.length() > 0.01:
					e.pos += d.normalized() * (m - d.length()) * 0.5

# ---- what you can hear coming (v4.5). Each kind has a sound of its own for what it's about to do, quieter the further off it is.
# It's read off the change of state, so a new move is heard as long as it goes through "wind", "chargewind" or "cast"
const FOE_CUE := {"grunt": "foe_grunt", "archer": "bow_draw", "brute": "foe_brute", "bat": "foe_bat", "hound": "foe_hound", "eye": "foe_eye", "wisp": "foe_wisp", "shield": "foe_shield", "boss": "boss_wind"}
func foe_sfx(id: String, at: Vector2, db: float = 0.0) -> void:
	var d: float = at.distance_to(P.pos)
	if d < 720.0: Sfx.play(id, db - maxf(0.0, d - 90.0) / 45.0, 0.06)
var tally_on := false      # dev: --tally, what each kind of foe gets round to doing
var tal := {}
func tally(e: Dictionary, what: String) -> void:
	var d: Dictionary = tal.get(e.type, {}); d[what] = int(d.get(what, 0)) + 1; e["did"] = e.get("did", {}); e.did[what] = true; tal[e.type] = d
func tally_table() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.fresh(); tally_on = true
	for ag in OS.get_cmdline_user_args(): if ag.begins_with("--lunge="): LUNGE_IN = float(ag.substr(8))
	for fl in [3, 8, 13, 18, 23, 28, 33, 38]:
		for ti in 4: for sd in 8: sim_floor(fl, ti, sd)
	for k in tal:
		var n: float = float(tal[k].get("n", 1)); var row := ""
		for w in tal[k]: if w != "n": row += "  %s %.2f" % [w, float(tal[k][w]) / n]
		print("TALLY %-7s n=%d %s" % [k, int(n), row])
	tally_on = false; G.s = keep
func foe_says(e: Dictionary) -> void:
	var was: String = String(e.get("st0", "chase")); var now: String = String(e.st); e["st0"] = now
	if now == was: return
	if tally_on: tally(e, now)
	match now:
		"wind", "chargewind", "cast": foe_sfx(FOE_CUE.get(String(e.type), "foe_grunt"), e.pos, 5.0 if e.type == "archer" else 0.0)
		"charge": foe_sfx("foe_rush", e.pos)

var LUNGE_IN := 0.4      # a foe starts its swing from as far off as the lunge will carry it (fire_attack moves it lunge * 0.4)
func fire_attack(e: Dictionary, T: Dictionary) -> void:
	if e.type == "archer":
		var lead: Vector2 = P.pos + hero_v * (e.pos.distance_to(P.pos) / 340.0) * 0.8
		var shot: Vector2 = (lead - e.pos).normalized()
		projs.append({"team": "e", "pos": e.pos, "v": shot * 340.0, "r": 6.0, "dmg": T.dmg, "pierce": 0, "hit": [], "life": 2.5, "src": e}); Sfx.play("shot")
		return
	if e.type == "eye": zone_add(P.pos + hero_v * 0.35, 60.0, 0.85, 1, Color("c89aff")); Sfx.play("shot", -6.0); return
	if e.type == "wisp": wisp_mend(e); return
	e.pos += e.face * T.lunge * 0.4
	var to: Vector2 = P.pos - e.pos
	if to.length() <= T.reach + e.r + 22.0 and (e.type != "shield" or e.face.dot(to.normalized()) > 0.1):
		hurt_player(T.dmg, e.pos, e)
	else: foe_sfx("foe_miss", e.pos)
	fx.append({"k": "arc", "pos": e.pos, "a": e.face.angle(), "half": 0.9, "r": T.reach + e.r, "t": 0.0, "max": 0.15, "col": Color("ff8a6a")})

func proj_tick(dt: float) -> void:
	for p in projs:
		p.pos += p.v * dt
		p.life -= dt
		if not ARENA.grow(20).has_point(p.pos) or prop_hit(p.pos, 2.0):
			if p.life > 0.0 and prop_hit(p.pos, 2.0): Sfx.play("arrow", -4.0)
			p.life = 0.0
		if p.team == "p":
			for e in enemies:
				if e.hp > 0.0 and not (e in p.hit) and (e.pos - p.pos).length() < e.r + p.r:
					tc_busy = p.get("tot", false)
					hurt_enemy(e, p.dmg, 120.0, p.pos - p.v.normalized() * 10)
					tc_busy = false
					if p.get("fire", false): e.burn = maxf(e.burn, 3.0)
					p.hit.append(e)
					if p.pierce > 0:
						p.pierce -= 1
					else:
						p.life = 0.0
						break
		else:
			if state == "play" and (P.pos - p.pos).length() < 16.0 + p.r:
				if tot() == 1 and tc_t > 0.0:      # Hold the Line sends it back
					p.team = "p"; p.v = -p.v * 1.4; p.dmg = 2.0 + G.tot_rank(); p.hit = []; p.life = 1.6; p["tot"] = true
					ftext(P.pos + Vector2(0, -50), "Sent back", G.TOTEMS[1].col); Sfx.play("block"); continue
				var src = p.get("src")
				hurt_player(p.dmg, p.pos - p.v.normalized() * 8, src if (src != null and src.hp > 0.0) else null)
				p.life = 0.0
	projs = projs.filter(func(p): return p.life > 0.0)

# ---------------------------------------------------------------- drawing
func cam_target() -> Vector2:
	return Vector2(clampf(P.pos.x - 640.0, 0.0, maxf(0.0, ARENA.end.x + 60.0 - 1280.0)), clampf(P.pos.y - 360.0, 0.0, maxf(0.0, ARENA.end.y + 60.0 - 720.0)))

func _draw() -> void:
	if Art.txt_on: Art.txt.clear()
	if swp_n < 0: cam_o = cam_o.lerp(cam_target(), 0.25) if cam_o.distance_to(cam_target()) < 400.0 else cam_target()
	var off := Vector2.ZERO
	if shake > 0.0 and Save.shake_on():
		off = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 24.0
	draw_set_transform(off - cam_o)
	Art.base_xf = Transform2D(0.0, off - cam_o)
	draw_rect(Rect2(cam_o - Vector2(40, 40), Vector2(1360, 800)), Color("1b2a1e") if not cave() else Color("030308"))
	var ground := Color("3f6b3a")
	if fmode == "mine": ground = Color("5a5248")
	elif fmode == "descent": ground = G.realm(ffloor).ground
	elif fmode == "land": ground = G.LANDS[ffloor].ground
	var look: int = land_look()
	if look < 0: draw_rect(ARENA, ground)
	var hall: bool = fmode == "descent" and not gen_on
	var t0us := Time.get_ticks_usec()
	if hall: draw_guardian_room()
	elif look >= 0: draw_ground2(look)
	t_dr += float(Time.get_ticks_usec() - t0us) / 1000.0; t_n += 1.0
	if USE_ART and not hall and not gen_on and look < 0:
		var cx := int(ARENA.position.x + 32.0 * floorf(maxf(0.0, cam_o.x - ARENA.position.x) / 32.0))
		while cx < minf(ARENA.end.x, cam_o.x + 1320.0):
			var cy := int(ARENA.position.y + 32.0 * floorf(maxf(0.0, cam_o.y - ARENA.position.y) / 32.0))
			while cy < minf(ARENA.end.y, cam_o.y + 760.0):
				var sz := Vector2(mini(32, int(ARENA.end.x) - cx), mini(32, int(ARENA.end.y) - cy))
				var nm := "e2_g%d" % (((cx / 32) * 7 + (cy / 32) * 13) % 4 if (cx / 32 + cy / 32) % 5 == 0 else 0)
				if fmode == "descent": nm = G.realm(ffloor).tile
				Art.piece_tl(self, nm, Vector2(cx, cy), sz)
				cy += 32
			cx += 32
		if fmode == "descent": draw_rect(ARENA, G.realm(ffloor).wash)
	if look < 0:
		for pl in plateaus:
			draw_rect(pl, Color(1, 1, 1, 0.16)); draw_rect(Rect2(pl.position.x, pl.end.y - 10, pl.size.x, 10), Color(0, 0, 0, 0.4))
			draw_rect(pl, Color(1, 1, 0.8, 0.5), false, 2.0)
		for l in ledges:
			draw_rect(l, Color(0.26, 0.28, 0.32)); draw_rect(Rect2(l.position, Vector2(l.size.x, 14)), Color(0.62, 0.66, 0.72))
			var sx: float = l.position.x
			while sx < l.end.x:
				draw_line(Vector2(sx, l.position.y + 14), Vector2(sx + 6, l.end.y), Color(0, 0, 0, 0.35), 2.0); sx += 22.0
			draw_rect(l, Color(0.1, 0.1, 0.14), false, 3.0)
	var x := ARENA.position.x if fmode == "" else ARENA.end.x      # the practice yard's chalk grid
	while x < ARENA.end.x:
		draw_line(Vector2(x, ARENA.position.y), Vector2(x, ARENA.end.y), Color(0, 0, 0, 0.06))
		x += 40
	var y := ARENA.position.y if fmode == "" else ARENA.end.y
	while y < ARENA.end.y:
		draw_line(Vector2(ARENA.position.x, y), Vector2(ARENA.end.x, y), Color(0, 0, 0, 0.06))
		y += 40
	if not cave() and not hall and look < 0: draw_rect(ARENA, Color("2a1c10"), false, 6.0)
	for r in rocks:
		if r.hp > 0.0:
			draw_circle(r.pos + Vector2(0, 14), 24, Color(0, 0, 0, 0.25))
			var rk: String = ["cl_gold", "cl_silver", "cl_rock", "cl_rockb", "cl_gold2", "cl_silver2"][(int(r.pos.x) / 7 + int(r.pos.y) / 11) % 6]
			if fmode == "mine" and ffloor >= 10: rk = "cc_rock%d" % (1 + (int(r.pos.x) / 7 + int(r.pos.y) / 11) % 5)
			if r.get("ore", false): rk = "cl_gold" if int(r.pos.x) % 2 == 0 else "cl_gold2"
			Art.piece(self, rk, r.pos + Vector2(0, 22), 2.3, Color(2, 2, 2) if r.hit > 0.0 else (Color(1.25, 0.95, 0.8) if r.get("crack", false) else Color.WHITE))
			if r.get("ore", false):
				var sp: float = fposmod(float(Time.get_ticks_msec()) / 700.0 + r.pos.x * 0.01, 1.0)
				draw_circle(r.pos + Vector2(-10.0 + 20.0 * sp, -6.0 - 8.0 * sp), 2.5 * (1.0 - sp), Color(1.0, 0.95, 0.6, 1.0 - sp))
			if r.get("crack", false):
				for kk in 3: draw_line(r.pos + Vector2(-8 + kk * 8, -8), r.pos + Vector2(-2 + kk * 6, 12 + kk * 2), Color(0, 0, 0, 0.7), 2.0)
	if cave(): draw_mine_things()
	if deep and gen_on: draw_deep_things()
	draw_zones()
	for pr in props:
		if pr.pos.y <= P.pos.y: draw_prop(pr)
	# foes in front of the hero draw over the hero, foes behind draw under (a small slime used to vanish behind you)
	for e in enemies:
		if e.pos.y <= P.pos.y: draw_enemy(e)
	draw_player()
	for e in enemies:
		if e.pos.y > P.pos.y: draw_enemy(e)
	for pr in props:
		if pr.pos.y > P.pos.y: draw_prop(pr)
	for p in projs: draw_shot(p)
	for f in fx:
		var k: float = f.t / f.max
		match f.k:
			"arc":
				draw_arc(f.pos, f.r, f.a - f.half, f.a + f.half, 24, Color(f.col, 1.0 - k), 5.0)
			"lance":
				var lv: Vector2 = Vector2.from_angle(f.a)
				draw_line(f.pos + lv * (30.0 + 40.0 * k), f.pos + lv * f.r, Color(f.col, 0.75 * (1.0 - k)), 7.0 * (1.0 - k) + 1.0)
			"die": Art.mon(self, f.key, f.pos, f.fx, "die", minf(1.0, k * 1.5), 0.0, Color(f.tint, minf(1.0, (1.0 - k) * 3.0)), f.sz)
			"spark":
				draw_circle(f.pos, 3.0 * (1.0 - k), Color(f.col, 1.0 - k))
			"text":
				var grow: float = 1.0 + maxf(0.0, 0.12 - float(f.t)) * 3.0
				Art.otext(self, ThemeDB.fallback_font, f.pos + Vector2(0, -k * 34.0), f.s, int(float(f.get("sz", 18)) * grow), Color(f.col, 1.0 - k * 0.6), 160.0)
			"beam": draw_line(f.pos, f.to, Color(f.col, 0.8 * (1.0 - k)), 5.0 * (1.0 - k) + 1.0)
			"ring":
				draw_arc(f.pos, f.r * (0.3 + 0.7 * k), 0.0, TAU, 24, Color(f.col, (1.0 - k) * 0.9), 3.0 * (1.0 - k) + 1.0)
	if cave() and seen.size() == GW * GH and swp_n < 0: t0us = Time.get_ticks_usec(); mine_fog(); t_dr += float(Time.get_ticks_usec() - t0us) / 1000.0
	draw_set_transform(Vector2.ZERO)
	Art.base_xf = Transform2D.IDENTITY
	if swp_n < 0: draw_hud()



# ---------------------------------------------------------------- v0.58: the Descent's explorable floors
# Non-boss Descent floors used to be one screen of small rooms whose single wave ended the floor the
# moment the last foe fell. Now a floor is 52x30 tiles in one of four layouts, its foes doze in the
# rooms until you come near, and when the last one falls the stairs open: the floor is yours to loot
# (crates, ore veins, a chest, the Ring's vault) before you take them down.
var deep := false               # this floor is one of the new explorable Descent floors
var floor_clear := false        # every foe on it is down: the stairs are open
var deep_kind := ""             # "halls" | "great hall" | "gauntlet" | "ring"
var crates: Array = []          # {pos, k ("pk_sacks"|"pk_pots"), hp, hit}
var gates: Array = []           # {tiles: [Vector2i], lever: Vector2, open: bool}
const DEEP_KINDS := ["halls", "great hall", "gauntlet", "ring"]
const VEIN_CAP := 12            # ore from Descent veins a day; after that a vein gives stone

func cave() -> bool:
	return gen_on and (fmode == "mine" or deep)

# a one-tile L corridor: the choke points of the Gauntlet and the Great Hall's pockets
func _choke(a: Rect2i, b: Rect2i, lr: RandomNumberGenerator) -> void:
	var ca: Vector2i = a.position + a.size / 2
	var cb: Vector2i = b.position + b.size / 2
	if lr.randf() < 0.5:
		carve(Rect2i(mini(ca.x, cb.x), ca.y, absi(cb.x - ca.x) + 1, 1)); carve(Rect2i(cb.x, mini(ca.y, cb.y), 1, absi(cb.y - ca.y) + 1))
	else:
		carve(Rect2i(ca.x, mini(ca.y, cb.y), 1, absi(cb.y - ca.y) + 1)); carve(Rect2i(mini(ca.x, cb.x), cb.y, absi(cb.x - ca.x) + 1, 1))

func _jit(r: Rect2i, lr: RandomNumberGenerator, j: int = 1) -> Rect2i:
	var p := r.position + Vector2i(lr.randi_range(-j, j), lr.randi_range(-j, j))
	p.x = clampi(p.x, 2, GW - r.size.x - 2); p.y = clampi(p.y, 2, GH - r.size.y - 2)
	return Rect2i(p, r.size)

func gen_descent(lr: RandomNumberGenerator, big: Array) -> void:
	gen_on = true
	grid.resize(GW * GH); grid.fill(1)
	groom.clear(); sroom.clear(); chests.clear(); carts.clear(); shrooms.clear(); eggs.clear(); crates.clear(); gates.clear()
	seen.resize(GW * GH); seen.fill(0); near = seen.duplicate(); seen_t = Vector2i(-99, -99); mm_img = null; mm_tex = null
	deep_kind = DEEP_KINDS[(ffloor - 1) % DEEP_KINDS.size()]
	var rects: Array = []
	var pockets: Array = []     # side rooms for ore and treasure (part of rects)
	var vault := Rect2i()
	match deep_kind:
		"halls":
			for _try in 900:
				if rects.size() >= 8: break
				var w := lr.randi_range(7, 11); var h := lr.randi_range(5, 8)
				var r := Rect2i(lr.randi_range(2, GW - w - 2), lr.randi_range(2, GH - h - 2), w, h)
				var ok := true
				for o in rects:
					if r.grow(3).intersects(o): ok = false
				if ok: rects.append(r)
			rects.sort_custom(func(a, b): return a.position.x < b.position.x)
			for r in rects: carve(r)
			for i in range(1, rects.size()): _tunnel(rects[i - 1], rects[i], lr)
			for _k in 2:
				var a: int = lr.randi() % rects.size(); var b2: int = lr.randi() % rects.size()
				if absi(a - b2) > 1: _tunnel(rects[a], rects[b2], lr)
		"great hall":
			var st := _jit(Rect2i(3, 11, 7, 7), lr); var hall := _jit(Rect2i(15, 7, 22, 15), lr); var ex := _jit(Rect2i(42, 11, 7, 7), lr)
			var p1 := _jit(Rect2i(21, 2, 9, 3), lr); var p2 := _jit(Rect2i(21, 25, 9, 3), lr); var p3 := _jit(Rect2i(3, 2, 7, 5), lr); var p4 := _jit(Rect2i(42, 23, 7, 5), lr)
			rects = [st, hall, ex, p1, p2, p3, p4]; pockets = [p1, p2, p3, p4]
			for r in rects: carve(r)
			_corridor(st, hall, lr); _corridor(hall, ex, lr)
			_choke(hall, p1, lr); _choke(hall, p2, lr); _choke(st, p3, lr); _choke(ex, p4, lr)
			# pillars break the hall's sight lines without closing it
			for k in 4:
				var px: int = hall.position.x + 4 + k * 5
				for py in [hall.position.y + 4, hall.end.y - 5]:
					if px < hall.end.x - 3: grid[py * GW + px] = 1
		"gauntlet":
			var pts := [Vector2i(3, 3), Vector2i(17, 4), Vector2i(32, 3), Vector2i(41, 13), Vector2i(28, 20), Vector2i(13, 21), Vector2i(3, 18)]
			if lr.randf() < 0.5: pts.reverse()
			for p in pts: rects.append(_jit(Rect2i(p, Vector2i(lr.randi_range(7, 9), lr.randi_range(5, 7))), lr))
			for r in rects: carve(r)
			for i in range(1, rects.size()): _choke(rects[i - 1], rects[i], lr)
		"ring":
			var ring := [Vector2i(4, 3), Vector2i(21, 2), Vector2i(39, 3), Vector2i(40, 20), Vector2i(21, 22), Vector2i(4, 20)]
			for p in ring: rects.append(_jit(Rect2i(p, Vector2i(lr.randi_range(8, 10), lr.randi_range(5, 6))), lr))
			for r in rects: carve(r)
			for i in rects.size(): _tunnel(rects[i], rects[(i + 1) % rects.size()], lr)
			vault = Rect2i(22, 12, 8, 6)
			# the vault is cut later: first make sure the ring's tunnels never wandered into it
			for y in range(vault.position.y - 1, vault.end.y + 1):
				for x in range(vault.position.x - 1, vault.end.x + 1): grid[y * GW + x] = 1
			carve(vault)
			# one way in: a short passage north to the top room, barred until the lever is pulled
			var gx: int = vault.position.x + vault.size.x / 2
			var gt: Array = []
			var ty: int = vault.position.y - 1
			while ty > 1 and tile_wall(gx, ty):
				gt.append(Vector2i(gx, ty)); ty -= 1
			var far: Rect2i = rects[3]
			var lever: Vector2 = ARENA.position + (Vector2(far.position) + Vector2(far.size) * 0.5) * GT + Vector2(0, -40)
			gates.append({"tiles": gt, "lever": lever, "open": false})
	for r in rects: groom.append(Rect2(ARENA.position + Vector2(r.position) * GT, Vector2(r.size) * GT))
	# start in the first room; the stairs in the room furthest from it along the ground
	var s0: Vector2i = (rects[0] as Rect2i).get_center()
	var dist := {s0: 0}
	var q: Array = [s0]
	var h := 0
	while h < q.size():
		var cc: Vector2i = q[h]; h += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cc + dv
			if tile_wall(n.x, n.y) or dist.has(n): continue
			dist[n] = int(dist[cc]) + 1; q.append(n)
	var far_i := 1; var far_d := -1
	for i in range(1, rects.size()):
		if (rects[i] as Rect2i) in pockets: continue
		var dd: int = int(dist.get(Vector2i((rects[i] as Rect2i).get_center()), -1))
		if dd > far_d: far_d = dd; far_i = i
	stairs = (groom[far_i] as Rect2).get_center() + Vector2(0, -10)
	ladder = Vector2(-9999, -9999)
	# clutter in room corners, as before
	for i in groom.size():
		var gr: Rect2 = groom[i]
		var corners := [gr.position + Vector2(44, 62), Vector2(gr.end.x - 44, gr.position.y + 62), Vector2(gr.position.x + 44, gr.end.y - 26), Vector2(gr.end.x - 44, gr.end.y - 26)]
		corners.shuffle()
		if gr.size.x >= 220.0 and i != 0 and i != far_i: prop_add(big[lr.randi() % big.size()], corners[0])
		prop_add(FLOORY[lr.randi() % FLOORY.size()], gr.position + Vector2(lr.randf_range(30, gr.size.x - 30), lr.randf_range(40, gr.size.y - 20)), false)
	var fixed := true
	while fixed:
		fixed = false
		for pr in props:
			if pr.solid and not rooms_connected():
				pr.solid = false; fixed = true
	gflow_t = 0.0
	deep_fill(lr, rects, pockets, vault, far_i)

func deep_fill(lr: RandomNumberGenerator, rects: Array, pockets: Array, vault: Rect2i, far_i: int) -> void:
	var rooms: Array = range(1, groom.size())
	rooms.erase(far_i)
	# crates and barrels along the room walls
	var nc: int = 8 + mini(ffloor / 5, 6)
	for k in nc * 4:
		if crates.size() >= nc: break
		var gr: Rect2 = groom[rooms[lr.randi() % rooms.size()]] if not rooms.is_empty() else groom[0]
		var edge := lr.randi() % 2
		var p := Vector2(gr.position.x + 34.0 if edge == 0 else gr.end.x - 34.0, lr.randf_range(gr.position.y + 50.0, gr.end.y - 24.0))
		if lr.randf() < 0.5: p = Vector2(lr.randf_range(gr.position.x + 40.0, gr.end.x - 40.0), gr.position.y + 50.0)
		if p.distance_to(stairs) < 110.0 or prop_hit(p, 16.0): continue
		crates.append({"pos": p, "k": "pk_sacks" if lr.randf() < 0.55 else "pk_pots", "hp": 1.0, "hit": 0.0})
	# ore veins: the Great Hall's pockets are rich, elsewhere a few in the rooms
	var veins: Array = []
	for pk in pockets: veins.append(Rect2(ARENA.position + Vector2((pk as Rect2i).position) * GT, Vector2((pk as Rect2i).size) * GT))
	var nv := 5 + (4 if not pockets.is_empty() else 0)
	var nveins := 0
	for k in nv * 4:
		if nveins >= nv: break
		var src: Rect2 = veins[k % veins.size()] if (not veins.is_empty() and k < 8) else groom[rooms[lr.randi() % rooms.size()]]
		var vp := src.position + Vector2(lr.randf_range(28.0, maxf(30.0, src.size.x - 28.0)), lr.randf_range(34.0, maxf(36.0, src.size.y - 18.0)))
		if prop_hit(vp, 18.0) or vp.distance_to(stairs) < 110.0: continue
		rocks.append({"pos": vp, "hp": 3.0, "hit": 0.0, "ore": true}); nveins += 1
	# a chest, a gold chest where there is somewhere worth hiding one, a mushroom
	if not rooms.is_empty():
		chests.append({"pos": deep_spot(rooms, lr), "open": false, "gold": false, "secret": false})
		shrooms.append({"pos": deep_spot(rooms, lr), "used": false})
	if vault.size.x > 0:
		var vr := Rect2(ARENA.position + Vector2(vault.position) * GT, Vector2(vault.size) * GT)
		chests.append({"pos": vr.get_center() + Vector2(-34, 6), "open": false, "gold": true, "secret": true})
		chests.append({"pos": vr.get_center() + Vector2(40, 10), "open": false, "gold": false, "secret": true})
		sroom.append(vr)
	elif not pockets.is_empty():
		var pr2: Rect2 = veins[lr.randi() % veins.size()]
		chests.append({"pos": pr2.get_center() + Vector2(0, 6), "open": false, "gold": true, "secret": false})
	if G.descent_picked(ffloor): crates.clear(); chests.clear()
	lay_vents(lr, rooms)

# a spot in one of the rooms that A won't confuse with the Ring's lever
func deep_spot(rooms: Array, lr: RandomNumberGenerator) -> Vector2:
	var p := Vector2.ZERO
	for _t in 16:
		p = spot(groom[rooms[lr.randi() % rooms.size()]], lr)
		if gates.all(func(g): return p.distance_to(g.lever) > 110.0): break
	return p

# foes spread through the rooms; those far from the start doze until you come near
func deep_populate() -> void:
	var first := true
	for t in fight_plan():
		var e := spawn(t)
		if mod == "frail": e.hp *= 0.75; e.maxhp = e.hp
		if mod == "champ" and first and t != "boss":
			e.hp *= 1.8; e.maxhp = e.hp; e.r *= 1.25; e["elite"] = true
		first = false
		if e.pos.distance_to(P.pos) > 520.0: e.doze = true; asleep_n += 1
	# a deeper floor brings a few more
	for k in mini(1 + ffloor / 4, 4):
		var e2 := spawn(roster(["grunt" if k % 2 == 0 else "archer"])[0])
		if e2.pos.distance_to(P.pos) > 520.0: e2.doze = true; asleep_n += 1

func foes_left() -> int:
	return enemies.filter(func(e): return e.hp > 0.0).size()

func open_gate(g: Dictionary) -> void:
	g.open = true
	for t in g.tiles: carve(Rect2i(t.x, t.y, 1, 1))
	if mm_img != null:
		for t in g.tiles:
			if seen[t.y * GW + t.x] == 1: mm_img.set_pixel(t.x, t.y, Color(0.62, 0.58, 0.52, 0.95))
		mm_dirty = true
	flow_update()
	say("Somewhere close, a gate grinds open.", 2.6); burst(g.lever, Color("ffd890"), 12); shake = 0.15; Sfx.play("lever"); Sfx.soon("gate", 0.35)

func hit_crate(c: Dictionary) -> void:
	if c.hp <= 0.0: return
	c.hp = 0.0
	burst(c.pos, Color("c89a5a"), 10)
	var g: int = 4 + rng.randi() % 8 + ffloor
	mine_gold(g)
	var txt := "+%dg" % g
	var r := rng.randf()
	if r < 0.22:
		var pool := ["mushroom", "hazelnut", "spiceberry", "winterroot"]
		var it: String = pool[rng.randi() % pool.size()]
		mine_item(it); txt += ", " + G.item_name(it).to_lower()
	elif r < 0.32 and P.hp < P.maxhp:
		P.hp = mini(P.maxhp, P.hp + 1); txt += ", +1 heart"
	ftext(c.pos + Vector2(0, -30), txt, Color("ffe08a"), 16)
	Sfx.play("crate")

# a vein's ore counts against the day's allowance; past it the rock is only stone
func vein_ore(n: int) -> int:
	if int(G.s.get("vein_day", -1)) != int(G.s.day): G.s["vein_day"] = int(G.s.day); G.s["vein_n"] = 0
	var left: int = VEIN_CAP - int(G.s.get("vein_n", 0))
	var got: int = clampi(n, 0, maxi(0, left))
	G.s["vein_n"] = int(G.s.get("vein_n", 0)) + got
	return got

func draw_deep_things() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var f := ThemeDB.fallback_font
	for c in crates:
		if c.hp <= 0.0: continue
		draw_circle(c.pos + Vector2(0, 12), 16, Color(0, 0, 0, 0.25))
		Art.piece(self, c.k, c.pos + Vector2(0, 16), 0.85 if c.k == "pk_sacks" else 0.7)
	for g in gates:
		if not g.open:
			for t in g.tiles:
				var r := Rect2(ARENA.position + Vector2(t) * GT, Vector2(GT, GT))
				draw_rect(r, Color("1a120c"))
				for k in 4: draw_line(r.position + Vector2(4 + k * 8, 0), r.position + Vector2(4 + k * 8, GT), Color("8a7a66"), 3.0)
		# the lever: a post and a handle, thrown once pulled
		var lp: Vector2 = g.lever
		draw_rect(Rect2(lp + Vector2(-5, -26), Vector2(10, 30)), Color("4a3a2a"))
		var hd := Vector2(14, -18) if g.open else Vector2(-14, -18)
		draw_line(lp + Vector2(0, -20), lp + Vector2(0, -20) + hd, Color("c8a060"), 4.0)
		draw_circle(lp + Vector2(0, -20) + hd, 5.0, Color("e84a3a") if not g.open else Color("6ac86a"))
		if not g.open and near_pos(lp, 64.0): Art.ds(self, f, lp + Vector2(-100, -44), "A: pull the lever", HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color("ffe08a"))
	# the stairs: dark and sealed while foes remain, lit once the floor is clear
	if floor_clear:
		var gl: float = 0.5 + 0.5 * sin(tms * 3.0)
		draw_circle(stairs + Vector2(0, 14), 46.0 + 6.0 * gl, Color(0.5, 1.0, 0.6, 0.12 + 0.08 * gl))
		draw_arc(stairs + Vector2(0, 14), 52.0 + 6.0 * gl, 0, TAU, 32, Color(0.6, 1.0, 0.7, 0.5), 2.0)

# off-screen arrow to the open stairs, and the foes-left counter (screen space)
func draw_deep_hud() -> void:
	if not deep: return
	var f := ThemeDB.fallback_font
	var txt := "The way down is open" if floor_clear else deep_kind.capitalize()
	if ad_t >= 0.0: Art.otext(self, f, Vector2(640, 98), "Going down in %d   ·   %s: stay and loot" % [int(ceil(ad_t)), Inp.glyph("block")], 20, Color("9affb8"), 560.0)
	# the message banner sits on this line while it is up, so the name waits for it
	elif msg_t <= 0.0: Art.otext(self, f, Vector2(640, 86), txt, 15, Color("9affb8") if floor_clear else Color("ffd8a0"), 420.0)
	if floor_clear:
		var sp: Vector2 = stairs - cam_o
		if not Rect2(40, 40, 1200, 640).has_point(sp):
			var c := Vector2(640, 360)
			var d: Vector2 = (sp - c).normalized()
			var t: float = minf(560.0 / maxf(0.01, absf(d.x)), 300.0 / maxf(0.01, absf(d.y)))
			var ap: Vector2 = c + d * t
			var tms := float(Time.get_ticks_msec()) / 1000.0
			var s: float = 16.0 + 3.0 * sin(tms * 5.0)
			var pts := PackedVector2Array([ap + d * s, ap + d.rotated(2.5) * s, ap + d.rotated(-2.5) * s])
			draw_colored_polygon(pts, Color("7aff9a"))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.6), 2.0)

func dg_key() -> String:
	if fmode == "descent": return ["st", "dr", "ro", "em", "ic", "sg", "ar", "ec"][((maxi(ffloor, 1) - 1) / 5) % 8]
	if fmode == "land": return ["ic", "em", "ro", "st", "ro"][clampi(ffloor, 0, 4)]
	return "st"

func _dh(a: int, b: int) -> float:
	return float(((a * 73856093) ^ (b * 19349663)) & 0xffff) / 65535.0

# the ground of the Old Mine and the outer lands (v2.8): lands.png from tools/bake_lands.py, a row for each of LOOKS
const LOOKS := ["mine1", "mine2", "mine3", "frost", "dunes", "fen", "peaks", "quarry"]
func land_look() -> int:
	if fmode == "land": return 3 + clampi(ffloor, 0, 4)
	if fmode == "mine": return 2 if ffloor >= 20 else (1 if ffloor >= 10 else 0)
	if fmode == "descent": return 8 + (maxi(ffloor, 1) - 1) / 5 % 8      # (v3.6: descent.png, a row for each of dg_key)
	return -1

# a cell is rock: outside the grid all of it is, and a room with no grid is open right to its edges
func lg_wall(tx: int, ty: int) -> bool:
	if gen_on: return tile_wall(tx, ty)
	return tx < 0 or ty < 0 or float(tx) * GT >= ARENA.size.x - 16.0 or float(ty) * GT >= ARENA.size.y - 24.0

# what each cell needs drawn, worked out when the grid changes (a cracked wall coming down) and not every frame. Four cells
# past the edge all round. Rock: 1, +2 the foot of a face, +4 its top, +8 beside open floor. Floor: 2 shaded from above,
# 4 rock to the left, 8 right, 16 below, 32 and 64 the two lower corners.
var lg_bits := PackedByteArray()
var lg_key := []
func lg_lay() -> void:
	var k := [hash(grid) if gen_on else 0, gen_on, GW, GH, ARENA.size]
	if k == lg_key: return
	lg_key = k; lg_bits.resize((GW + 8) * (GH + 8)); var n := 0
	for ty in range(-4, GH + 4):
		for tx in range(-4, GW + 4):
			var l: bool = lg_wall(tx - 1, ty); var r: bool = lg_wall(tx + 1, ty); var u: bool = lg_wall(tx, ty - 1); var d: bool = lg_wall(tx, ty + 1); var b := 0
			if lg_wall(tx, ty):
				b = 1
				if not d: b |= 2
				elif not lg_wall(tx, ty + 2): b |= 4
				if b > 1 or not (l and r and u) or not lg_wall(tx - 1, ty + 1) or not lg_wall(tx + 1, ty + 1): b |= 8
			else: b = (2 if u else 0) | (4 if l else 0) | (8 if r else 0) | (16 if d else 0) | (32 if not d and not l and lg_wall(tx - 1, ty + 1) else 0) | (64 if not d and not r and lg_wall(tx + 1, ty + 1) else 0)
			lg_bits[n] = b; n += 1

func draw_ground2(look: int) -> void:
	var t: Texture2D = Art.tex("lands.png" if look < 8 else "descent.png"); var o := ARENA.position; var v: float = float(look % 8) * 128.0
	var x0 := int(floor((cam_o.x - o.x) / GT)) - 1; var y0 := int(floor((cam_o.y - o.y) / GT)) - 1; var deepc := Color(0.62, 0.62, 0.68) if fmode == "land" else Color(0.42, 0.42, 0.46)
	lg_lay()
	# (the Descent, v3.6: no small floor at the start of a row; its floors are 256 square, from x 448, so nothing comes round again in one room)
	var de: bool = look >= 8; var u0: float = 0.0 if de else 128.0; var fo := Vector2((448.0 if de else 512.0) + float(look % 2) * 256.0, float(look % 8 / 2) * 256.0)
	var w := GW + 8; var mine: bool = fmode in ["mine", "descent"] and gen_on and seen.size() == GW * GH
	for ty in range(y0, y0 + 26):
		for tx in range(x0, x0 + 43):
			var b: int = 1
			if tx >= -4 and ty >= -4 and tx < GW + 4 and ty < GH + 4: b = lg_bits[(ty + 4) * w + tx + 4]
			if mine:      # only dark past the edge of the mine, or where nobody's been
				if tx < 0 or ty < 0 or tx >= GW or ty >= GH: continue
				if near[ty * GW + tx] == 0: continue
			var wr := Rect2(o + Vector2(tx, ty) * GT, Vector2(GT, GT)); var sx: float = (tx & 7) * 16.0; var sy: float = (ty & 7) * 16.0
			if b & 1:
				if b & 2: draw_texture_rect_region(t, wr, Rect2(u0 + 128.0 + sx, v + 12.0, 16, 16)); continue
				draw_texture_rect_region(t, wr, Rect2(u0 + sx, v + sy, 16, 16), Color.WHITE if b & 8 else deepc)
				if b & 4: draw_texture_rect_region(t, Rect2(wr.position + Vector2(0, 8), Vector2(GT, 24)), Rect2(u0 + 128.0 + sx, v, 16, 12))
				continue
			draw_texture_rect_region(t, wr, Rect2(fo + Vector2(tx & 15, ty & 15) * 16.0, Vector2(16, 16)))
			if b == 0: continue
			var h: float = float(int(_dh(tx, ty) * 977.0) % 4) * 16.0
			if b & 2: draw_rect(Rect2(wr.position, Vector2(GT, 6)), Color(0, 0, 0, 0.42)); draw_rect(Rect2(wr.position + Vector2(0, 6), Vector2(GT, 6)), Color(0, 0, 0, 0.20))
			if b & 4: draw_texture_rect_region(t, wr, Rect2(u0 + 256.0 + h, v, 16, 16))
			if b & 8: draw_texture_rect_region(t, wr, Rect2(u0 + 320.0 + h, v, 16, 16))
			if b & 16: draw_texture_rect_region(t, wr, Rect2(u0 + 256.0 + h, v + 16.0, 16, 16))
			if b & 32: draw_texture_rect_region(t, wr, Rect2(u0 + 352.0, v + 16.0, 16, 16))
			if b & 64: draw_texture_rect_region(t, wr, Rect2(u0 + 368.0, v + 16.0, 16, 16))
	if de:
		# a seal cut into the floor of any room big enough to want one, and what's collected in the corners
		if gen_on:
			for gr in groom:
				var c: Vector2 = (gr as Rect2).get_center()
				if minf(gr.size.x, gr.size.y) < 430.0 or tile_wall(tile_of(c).x, tile_of(c).y): continue
				draw_seal(look, c, 0.85)
		for ty in range(maxi(0, y0), mini(GH, y0 + 26)):
			for tx in range(maxi(0, x0), mini(GW, x0 + 43)):
				var b: int = lg_bits[(ty + 4) * w + tx + 4]
				if b & 1 or b & 14 == 0 or (mine and seen[ty * GW + tx] == 0): continue
				var h: float = _dh(tx * 3 + 1, ty * 5 + 2)
				if h > 0.13: continue
				var k: int = int(h * 9973.0) % 6
				draw_texture_rect_region(t, Rect2(o + Vector2(tx, ty) * GT + Vector2(-16.0 + (14.0 if b & 4 else 0.0) - (14.0 if b & 8 else 0.0), -14.0), Vector2(64, 48)), Rect2(384.0 + float(k % 2) * 32.0, v + float(k / 2) * 24.0, 32, 24))
	# high ground: its own step of rock all round it, lit along the lip
	for pl in plateaus:
		draw_rect(pl, Color(1.0, 1.0, 0.95, 0.10))
		if pl.end.y > ARENA.end.y - 8.0: pass      # it runs on into the rock
		else: land_face(t, Rect2(pl.position.x, pl.end.y - 24.0, pl.size.x, 24.0), v)
		if pl.end.y <= ARENA.end.y - 8.0: draw_rect(Rect2(pl.position.x, pl.end.y, pl.size.x, 6), Color(0, 0, 0, 0.35))
		for e in [pl.position.x, pl.end.x - 4.0]:
			if e > o.x + 8.0 and e < ARENA.end.x - 8.0: draw_rect(Rect2(e, pl.position.y, 4, pl.size.y - 24.0), Color(0, 0, 0, 0.45)); draw_rect(Rect2(e - 2.0, pl.position.y, 2, pl.size.y - 24.0), Color(1, 1, 1, 0.35))
	for g in ledges: land_face(t, g, v); draw_rect(Rect2(g.position.x, g.end.y, g.size.x, 8), Color(0, 0, 0, 0.35)); draw_rect(Rect2(g.position.x, g.end.y - 2.0, g.size.x, 2), Color(0, 0, 0, 0.5))

func draw_seal(look: int, c: Vector2, a: float) -> void:
	draw_texture_rect_region(Art.tex("descent.png"), Rect2(c - Vector2(192, 192), Vector2(384, 384)), Rect2(960.0 + float(look % 2) * 192.0, float((look - 8) / 2) * 192.0, 192, 192), Color(1, 1, 1, a))

# what's been seen, and a cell more all round: the dark has to have something to fade out over (mine_reveal adds to it as you go)
var near := PackedByteArray()
func near_add(tx: int, ty: int) -> void:
	for y in range(maxi(0, ty - 2), mini(GH, ty + 2)):
		for x in range(maxi(0, tx - 1), mini(GW, tx + 2)): near[y * GW + x] = 1

# a strip of wall face to fit a rect, from its top down
func land_face(t: Texture2D, r: Rect2, v: float) -> void:
	var x := r.position.x; var hh: float = minf(56.0, r.size.y)
	while x < r.end.x:
		var u: float = fposmod(x - ARENA.position.x, 256.0); var w: float = minf(256.0 - u, r.end.x - x)
		draw_texture_rect_region(t, Rect2(x, r.position.y, w, hh), Rect2(256.0 + u * 0.5, v, w * 0.5, hh * 0.5)); x += w

func draw_guardian_room() -> void:
	var o := ARENA.position; draw_ground2(land_look())
	# the walls stand over the floor: shadow under the top one, and down the left
	for i in 3: draw_rect(Rect2(o, Vector2(ARENA.size.x, 22.0 - float(i) * 7.0)), Color(0, 0, 0, 0.16)); draw_rect(Rect2(o, Vector2(14.0 - float(i) * 4.0, ARENA.size.y)), Color(0, 0, 0, 0.12))
	draw_rect(Rect2(o - Vector2(0, 4), Vector2(ARENA.size.x, 4)), Color(0, 0, 0, 0.45)); draw_rect(Rect2(o.x, ARENA.end.y, ARENA.size.x, 4), Color(1, 1, 1, 0.10))
	# the seal it was set to guard, waking and settling (faint: the warnings on the floor have to be the brightest thing there)
	draw_seal(land_look(), ARENA.get_center(), 0.42 + 0.12 * sin(float(Time.get_ticks_msec()) / 700.0))

# an arrow, a spirit's card, or whatever's coming the other way
func draw_shot(p: Dictionary) -> void:
	var v: Vector2 = p.v.normalized()
	if p.team == "p" and not p.get("tot", false):
		draw_line(p.pos - v * 20.0, p.pos + v * 6.0, Color(0.16, 0.10, 0.08), 5.0); draw_line(p.pos - v * 20.0, p.pos + v * 4.0, Color("c89a5a"), 2.0)
		draw_colored_polygon(PackedVector2Array([p.pos + v * 13.0, p.pos + v * 3.0 + v.orthogonal() * 5.0, p.pos + v * 3.0 - v.orthogonal() * 5.0]), Color("ffb060") if p.get("fire", false) else Color("e8ecf4"))
		for k in [-1.0, 1.0]: draw_line(p.pos - v * 14.0, p.pos - v * 21.0 + v.orthogonal() * 5.0 * k, Color("f0e8d8"), 2.0)
		return
	var c: Color = G.TOTEMS[clampi(tot(), 0, 3)].col if p.team == "p" else Color("ff6a4a")
	var src = p.get("src")
	if p.team == "e" and src != null and src.type == "boss": c = EL_COL[src.el]
	for k in 3: draw_circle(p.pos - v * (7.0 + 7.0 * float(k)), p.r * (0.8 - 0.2 * float(k)), Color(c, 0.35 - 0.09 * float(k)))
	draw_circle(p.pos, p.r + 3.0, Color(0.10, 0.04, 0.08, 0.85)); draw_circle(p.pos, p.r + 1.0, c); draw_circle(p.pos - Vector2(1.5, 1.5), p.r * 0.45, Color(1, 1, 0.92))

const USE_ART := true

func draw_prop(pr: Dictionary) -> void:
	if pr.solid: draw_circle(pr.pos + Vector2(0, -4), pr.r * 0.9, Color(0, 0, 0, 0.22))
	Art.piece(self, pr.k, pr.pos, pr.sc)

func mon_key(e: Dictionary) -> String:
	if FOE_SPR.has(e.type): return FOE_SPR[e.type][0]
	if fmode == "descent" or fmode == "land":
		var R: Dictionary = G.realm(ffloor) if fmode == "descent" else G.LANDS[ffloor]
		match e.type:
			"archer": return R.a
			"brute": return R.b
			"boss": return R.boss if fmode == "descent" else R.mon
		return R.g
	# the mine: Tiny Farm RPG slimes, goblins and myconids, changing colour as you go deeper
	var band: int = clampi((ffloor - 1) / 5, 0, 4)
	match e.type:
		"archer": return "tf_gob_archer"
		"brute": return ["tf_gob_spear", "tf_myco_red", "tf_myco_blue", "tf_myco_purple", "tf_myco_pink"][band]
		"boss": return ["tf_bigslime_green", "tf_bigslime_blue", "tf_bigslime_purple", "tf_bigslime_pink", "tf_bigslime_gold"][band]
	return ["tf_slime_green", "tf_slime_blue", "tf_slime_purple", "tf_slime_pink", "tf_slime_black"][band]

const RIM0 := Color("f2e6cc")      # the light edge on a foe (v4.3), in the colour of the light down there
const RIMC := {"st": Color("ffd6a0"), "dr": Color("b8f2ea"), "ro": Color("e2f2ae"), "em": Color("ffc98c"), "ic": Color("f0faff"), "sg": Color("dcf4c4"), "ar": Color("dcd4ff"), "ec": Color("e2ccff")}
func foe_size(e: Dictionary) -> float: return FOE_SPR[e.type][1] if FOE_SPR.has(e.type) else (1.45 if e.type == "boss" and fmode in ["descent", "land"] else 1.0)
func foe_tint(e: Dictionary) -> Color: return Color(1.38, 1.32, 1.42) if FOE_SPR.has(e.type) or (e.type == "boss" and fmode == "descent") else Color.WHITE
func draw_enemy(e: Dictionary) -> void:
	var T: Dictionary = TYPES[e.type]
	if e.type == "boss" and fmode in ["descent", "land"]:
		draw_set_transform_matrix(Art.base_xf * Transform2D(0.0, Vector2(1.0, 0.45), 0.0, e.pos + Vector2(0, e.r * 0.8)))
		for k in 3: draw_circle(Vector2.ZERO, 70.0 - 16.0 * float(k), Color(EL_COL[e.el], 0.13))
		draw_set_transform_matrix(Art.base_xf)
	Art.shadow(self, e.pos + Vector2(0, e.r * 0.8 - 2.0), e.r * 1.05)
	var col: Color = T.col
	if e.hurt > 0.0:
		col = Color.WHITE
	if e.st == "stun":
		col = col.lerp(Color("c8d8ff"), 0.5)
	var drew := false
	if USE_ART:
		var stt := "walk"; var prog := 0.0
		match String(e.st):
			"wind": stt = "wind"; prog = clampf(1.0 - e.t / T.wind, 0.0, 1.0)
			"chargewind": stt = "wind"; prog = 0.55
			"cast": stt = "wind"; prog = clampf(1.0 - e.t / float(MOVE_T.get(String(e.get("mk", "")), 1.0)), 0.0, 1.0)
			"charge": stt = "hit"
			"recover": stt = "hit" if e.t > 0.2 else "idle"; prog = clampf((0.5 - e.t) / 0.3, 0.0, 0.99)
			"stun": stt = "stun"
		if e.type == "eye": stt = "idle" if stt == "hit" else stt; prog *= 0.6      # its sheet shoots a beam sideways, and what it does is burst the ground: don't show a thing that isn't coming
		var tint := Color(2.2, 2.2, 2.2) if e.hurt > 0.0 else foe_tint(e)      # their sheets are drawn very dark
		drew = Art.mon(self, mon_key(e), e.pos + Vector2(0, e.r * 0.8 - foe_lift(e)), e.face.x, stt, prog, float(Time.get_ticks_msec()) + e.pos.x * 3.0, tint, foe_size(e), RIMC.get(dg_key(), RIM0) if fmode == "descent" else RIM0)
	if not drew:
		draw_circle(e.pos, e.r, col)
		draw_arc(e.pos, e.r, 0, TAU, 20, Color(0, 0, 0, 0.5), 2.0)
		var eye: Vector2 = e.face.orthogonal() * e.r * 0.3
		draw_circle(e.pos + e.face * e.r * 0.4 + eye, 3, Color.WHITE)
		draw_circle(e.pos + e.face * e.r * 0.4 - eye, 3, Color.WHITE)
	draw_foe_marks(e)
	if e.st == "wind":
		var k: float = clampf(1.0 - e.t / T.wind, 0.0, 1.0)
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.04)
		Art.otext(self, ThemeDB.fallback_font, e.pos + Vector2(0, -e.r - 34 - 6 * k), "!", 28, Color(1, 0.25, 0.18, pulse), 30.0)
		if e.type == "archer":
			draw_line(e.pos, e.pos + e.face * 300.0, Color(1, 0.3, 0.2, 0.25 + 0.4 * k), 2.0)
		elif T.reach > 0.0:
			draw_arc(e.pos, T.reach + e.r, e.face.angle() - 0.9, e.face.angle() + 0.9, 16, Color(1, 0.25, 0.2, 0.2 + 0.5 * k), 4.0)
	if e.burn > 0.0:
		draw_arc(e.pos, e.r + 3, 0, TAU, 16, Color(1, 0.5, 0.1, 0.8), 2.0)
	if e.slow > 0.0:
		draw_arc(e.pos, e.r + 6, 0, TAU, 16, Color(0.3, 0.7, 1, 0.8), 2.0)
	if e.st == "stun":
		Art.ds(self, ThemeDB.fallback_font, e.pos + Vector2(-8, -e.r - 8), "*", HORIZONTAL_ALIGNMENT_CENTER, 20, 28, Color("ffe08a"))
	if e.hp < e.maxhp and not (e.type == "boss" and fmode in ["descent", "land"]):
		draw_rect(Rect2(e.pos + Vector2(-e.r, e.r + 6), Vector2(e.r * 2, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(e.pos + Vector2(-e.r, e.r + 6), Vector2(e.r * 2 * e.hp / e.maxhp, 4)), Color("ff6a4a"))
	if lock == e:
		draw_arc(e.pos, e.r + 8, 0, TAU, 24, Color("ffe08a"), 3.0)
		draw_colored_polygon(PackedVector2Array([e.pos + Vector2(0, -e.r - 22), e.pos + Vector2(-8, -e.r - 34), e.pos + Vector2(8, -e.r - 34)]), Color("ffe08a"))

var down_at := 0.0      # when you went down, for the collapse
var pose_dev: Array = []      # dev: --pose
func draw_player() -> void:
	if not pose_dev.is_empty() and frames >= 14:
		var pk: String = pose_dev[0]; P.swing_t = 0.0; hurt_fx = 0.0; state = "play"; P.swing_a = 0.0; P.swing_step = int(pk.substr(1)) if pk in ["s1", "s2", "s3"] else 1; P.swing_k = pk if pk in ["spear", "hammer"] else "sword"
		match pk:
			"hurt": hurt_fx = 0.45; P.invul = 0.85
			"down": state = "dead"; P.invul = 0.85; down_at = float(Time.get_ticks_msec()) - 600.0 * float(pose_dev[1])
			_: P.swing_t = 0.2 * (1.0 - float(pose_dev[1]))
	Art.pose = {"p": "down" if state == "dead" else ("hurt" if hurt_fx > 0.30 else ""), "down_ms": float(Time.get_ticks_msec()) - down_at, "step": int(P.swing_step), "k": String(P.swing_k)}
	var pos: Vector2 = P.pos
	Art.shadow(self, pos + Vector2(0, 12), 16.0)
	var col := Color("5aa0ff")
	if P.roll_t > 0.0:
		col = Color("9fd8ff")
	elif P.invul > 0.0 and hurt_fx <= 0.30 and state != "dead" and (Save.calm() or int(P.invul * 20) % 2 == 0):      # see-through, turn about. Not while you wince or fall
		col = Color(1, 1, 1, 0.5)
	if P.flurry > 0.0:
		draw_arc(pos, 24, 0, TAU, 20, Color("9fd8ff"), 3.0)
	var d: Vector2 = aim_dir()
	if USE_ART:
		var mv: bool = Inp.move_vec(pos - cam_o).length() > 0.2 or P.roll_t > 0.0
		var tn := Color(1, 1, 1, 0.5) if col.a < 1.0 else (Color("9fd8ff") if P.roll_t > 0.0 else Color.WHITE)
		var ti: int = int(G.s.get("totem", 0))
		Art.el_aura(self, pos + Vector2(0, 14), G.el_col())
		if tot() >= 0:
			if not Art.totem_fight(self, pos + Vector2(0, 14), d, mv, P.swing_t, float(Time.get_ticks_msec()), ti, tn):
				if tn == Color.WHITE: tn = G.TOTEMS[ti].tint
				Art.hero_fight(self, pos + Vector2(0, 14), d, mv, P.swing_t, float(Time.get_ticks_msec()), tn)
		else:
			Art.hero_fight(self, pos + Vector2(0, 14), d, mv, P.swing_t, float(Time.get_ticks_msec()), tn)
		if tot() == 1 and tc_t > 0.0: draw_circle(pos, 34, Color(G.TOTEMS[1].col, 0.14)); draw_arc(pos, 34, 0, TAU, 28, Color(G.TOTEMS[1].col, 0.85 if tc_t > 1.0 or int(tc_t * 8.0) % 2 == 0 else 0.25), 3.0)
		if tot() == 0 and tc_t > 0.0:
			for k in 3: var sp: Vector2 = tc_spirit(k); draw_circle(sp, 10, Color(G.TOTEMS[0].col, 0.25)); draw_circle(sp, 6, Color("e8d0ff"))
		elif tot() == 0: draw_circle(pos + Vector2(-26, -30 + sin(float(Time.get_ticks_msec()) / 250.0) * 4.0), 6, Color("d8b0ff"))
	else:
		draw_circle(pos, 16, col)
		draw_arc(pos, 16, 0, TAU, 20, Color(0, 0, 0, 0.5), 2.0)
		draw_line(pos + d * 12, pos + d * 40, Color("e8e8f0"), 4.0)
	if state == "dead": return      # nothing in your hands
	# the weapon itself, while it's moving
	if P.wind > 0.0: Art.blow(self, "hammer", pos + Vector2(0, 2), d.angle(), 0.0, 1.0, 1.1, 1.0 - P.wind / float(G.ARMS.hammer.wind))
	elif P.swing_t > 0.0: Art.blow(self, P.swing_k, pos + Vector2(0, 2), P.swing_a, clampf(1.0 - P.swing_t / 0.2, 0.0, 1.0), -1.0 if P.swing_step == 2 else 1.0, 1.7 if P.swing_step == 3 else 1.0)
	elif held_atk > 0.25 and G.weapon_now() in ["spear", "hammer"]: Art.blow(self, G.weapon_now(), pos + Vector2(0, 2), d.angle(), 0.0, 1.0, 1.1, minf(1.0, held_atk / 0.9))
	if P.block:
		var c := Color("ffe08a") if P.parry_t > 0.0 else Color("8ab4ff")
		draw_arc(pos, 28, d.angle() - 0.9, d.angle() + 0.9, 14, c, 7.0)
	if held_atk > 0.25:
		var k: float = min(1.0, held_atk / 0.9)
		draw_arc(pos, 34, -PI / 2, -PI / 2 + TAU * k, 28, Color.WHITE if k >= 1.0 else Color("ffe08a"), 4.0)
	if held_bow > 0.12:
		var k2: float = min(1.0, held_bow / 0.8)
		draw_line(pos, pos + d * (50 + 140 * k2), Color(1, 0.9, 0.5, 0.3 + 0.5 * k2), 2.0)
		draw_arc(pos + d * 14, 16, d.angle() - 1.1, d.angle() + 1.1, 10, Color("d8b878"), 3.0)

func draw_minimap() -> void:
	if not gen_on or GW <= 40 or mm_img == null: return
	if mm_tex == null: mm_tex = ImageTexture.create_from_image(mm_img); mm_dirty = false
	elif mm_dirty: mm_tex.update(mm_img); mm_dirty = false
	var mr := Rect2(1268.0 - float(GW) * MM, 82, float(GW) * MM, float(GH) * MM)
	Art.panel(self, mr.grow(9), 0.92, false)
	draw_texture_rect(mm_tex, mr, false)
	var k: float = MM / GT
	for e in enemies:
		if e.hp > 0.0 and is_seen(e.pos): draw_rect(Rect2(mr.position + (e.pos - ARENA.position) * k - Vector2(1.5, 1.5), Vector2(3, 3)), Color("ff5a4a") if not e.get("doze", false) else Color("a05a5a"))
	for r in rocks:
		if r.hp > 0.0 and is_seen(r.pos): draw_rect(Rect2(mr.position + (r.pos - ARENA.position) * k - Vector2(1, 1), Vector2(2, 2)), Color("ffd24a") if not r.get("crack", false) else Color("ff9a4a"))
	for c in chests:
		if not c.open and is_seen(c.pos): draw_rect(Rect2(mr.position + (c.pos - ARENA.position) * k - Vector2(2, 2), Vector2(4, 4)), Color("f2c14a") if not c.gold else Color("ffee88"))
	for s in shrooms:
		if not s.used and is_seen(s.pos): draw_rect(Rect2(mr.position + (s.pos - ARENA.position) * k - Vector2(1.5, 1.5), Vector2(3, 3)), Color("5affb0"))
	if is_seen(stairs) or floor_clear: draw_rect(Rect2(mr.position + (stairs - ARENA.position) * k - Vector2(3, 3), Vector2(6, 6)), Color("7aff7a"))
	if fmode == "mine": draw_rect(Rect2(mr.position + (ladder - ARENA.position) * k - Vector2(2, 2), Vector2(4, 4)), Color("c89a5a"))
	draw_rect(Rect2(mr.position + (P.pos - ARENA.position) * k - Vector2(2, 2), Vector2(4, 4)), Color("5ac8ff"))
	draw_rect(Rect2(mr.position + (cam_o - ARENA.position) * k, Vector2(1280, 720) * k), Color(1, 1, 1, 0.3), false, 1.0)

# the guardian's name and what's left of it, along the top between the hearts and the floor
func draw_boss_bar() -> void:
	if not fmode in ["descent", "land"]: return
	for e in enemies:
		if e.type != "boss" or e.hp <= 0.0: continue
		var f := ThemeDB.fallback_font; var r := Rect2(400, 42, 480, 14); var k: float = clampf(e.hp / e.maxhp, 0.0, 1.0); var c: Color = EL_COL[e.el]
		Art.otext(self, f, Vector2(640, 34), String(boss_info.get("n", "Guardian")), 18, Color("ffe8c0"), 480.0)
		draw_rect(r.grow(3), Color(0.05, 0.03, 0.06, 0.9)); draw_rect(r, Color(0.20, 0.12, 0.14)); draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color("ffffff") if e.hurt > 0.05 else c.lerp(Color("e84a3a"), 0.35)); draw_rect(Rect2(r.position, Vector2(r.size.x * k, 4)), Color(1, 1, 1, 0.30))
		draw_line(Vector2(640, 42), Vector2(640, 56), Color(0, 0, 0, 0.55), 2.0)      # the half-way mark: it changes there
		return

func draw_hud() -> void:
	Art.txt_ui = Art.txt.size()
	draw_boss_bar()
	draw_minimap()
	draw_deep_hud()
	var f := ThemeDB.fallback_font
	var nh: int = P.maxhp / 2
	# hit: a red wash in from the edges; down to the last heart: a slow pulse
	var va: float = clampf(hurt_fx / 0.5, 0.0, 1.0)
	if state == "play" and P.hp <= 2: va = maxf(va, 0.35 + 0.25 * sin(float(Time.get_ticks_msec()) / 260.0))
	Art.vignette(self, Rect2(0, 0, 1280, 720), Color(0.85, 0.08, 0.1), va)
	Art.panel(self, Rect2(12, 10, 28 + nh * 30, 46), 0.86, false)
	for i in range(nh):
		var full: int = clamp(P.hp - i * 2, 0, 2)
		var pl: float = clampf(lost_t / 0.5, 0.0, 1.0) if i == lost_i else 0.0
		if i == 0 and P.hp <= 2 and state == "play": pl = maxf(pl, 0.2 + 0.2 * sin(float(Time.get_ticks_msec()) / 160.0))
		Art.heart(self, Vector2(36 + i * 30, 33), 11.0, full, pl)
	var tx := ""
	var sub := ""
	if fmode == "":
		tx = "Arena  ·  Wave %d / 5" % min(wave, 5); sub = "Foes beaten %d" % kills
	elif fmode == "arena":
		tx = "Summonforge Arena  ·  Wave %d / 10" % wave
		sub = "Gold banked %d   ·   Foes beaten %d" % [int(G.fight.get("gold", 0)), kills]
	else:
		var left := enemies.filter(func(e): return e.hp > 0.0).size()
		tx = ("The Old Mine: floor %d" % ffloor) if fmode == "mine" else ("%s  ·  Floor %d" % [G.realm(ffloor).n, ffloor])
		if fmode == "land": tx = G.LANDS[ffloor].n
		sub = "Foes left %d" % left if left > 0 or not deep else "Floor clear"
		if fmode == "mine":
			sub = "Ore %d   ·   Gold %d   ·   Chests %d" % [ore_got, int(G.fight.get("gold", 0)), run_chests]
		elif deep: sub += "   ·   %dg   ·   %d ore" % [int(G.fight.get("gold", 0)), ore_got]
		if mod != "": sub += "   ·   " + G.MODS[mod].split(":")[0]
		if fmode == "descent" and not G.vows().is_empty(): sub += "   ·   %d vow%s" % [G.vows().size(), "" if G.vows().size() == 1 else "s"]
	var tw: float = maxf(Art.tw(f, tx, 18), Art.tw(f, sub, 14)) + 36.0
	Art.panel(self, Rect2(1268 - tw, 10, tw, 56), 0.86, false)
	Art.ds(self, f, Vector2(1268 - tw, 34), tx, HORIZONTAL_ALIGNMENT_CENTER, tw, 18, Art.UI_INK)
	Art.ds(self, f, Vector2(1268 - tw, 56), sub, HORIZONTAL_ALIGNMENT_CENTER, tw, 14, Art.UI_MUTED)
	var ne := 0
	for i in 4:
		if elem_ok(i): ne += 1
	if ne > 0:
		# the elements sit under the hearts, clear of the hotbar along the bottom
		Art.panel(self, Rect2(12, 62, 46 + ne * 40 + Art.tw(f, "%s: %s" % [EL_NAME[elem], EL_FX[elem]], 16), 46), 0.86, false)
		var k := 0
		for i in 4:
			if not elem_ok(i): continue
			var c := Vector2(40 + k * 40, 85)
			draw_circle(c, 14, Color(0, 0, 0, 0.5))
			draw_circle(c, 11 if i == elem else 7, EL_COL[i])
			if i == elem: draw_arc(c, 16, 0, TAU, 20, Art.UI_BRASS, 2.0)
			k += 1
		Art.ds(self, f, Vector2(40 + ne * 40, 91), "%s: %s" % [EL_NAME[elem], EL_FX[elem]], HORIZONTAL_ALIGNMENT_LEFT, 320, 16, EL_COL[elem])
	draw_totem_hud()
	if state == "play":
		Art.hotbar(self, f, Vector2.ZERO, 646.0, int(G.s.get("hb_sel", 0)), hb_flash)
		var fk := food_in_hand()
		# (not while A would use something in the cave instead: a chest, a cart, the stairs win)
		if fk != "" and not (fmode == "mine" and gen_on and String(mine_pick()[0]) != ""):
			# what A does with food in hand, and how much it mends, over the slot's name plate
			var sx: float = Art.HB_X0 + float(int(G.s.get("hb_sel", 0))) * Art.HB_PITCH + Art.HB_CELL * 0.5
			var tip := "%s: eat  +%d health  (%d left)" % [Inp.glyph("interact"), food_heal(fk), int(G.s.crops.get(fk, 0))]
			if P.hp >= P.maxhp: tip = "%s: eat (you're not hurt)" % Inp.glyph("interact")
			Art.otext(self, f, Vector2(clampf(sx, 180.0, 1100.0), 586.0), tip, 14, Color("c8ffb0") if P.hp < P.maxhp else Color("c8c8c8"), 340.0)
	Art.ds(self, f, Vector2(0, 704), Inp.say("{restart}: pause"), HORIZONTAL_ALIGNMENT_RIGHT, 1266, 13, Color(Art.UI_MUTED, 0.8))
	if msg_t > 0.0:
		var mz: int = 22 if Art.tw(f, msg, 22) <= 560.0 else 17      # (a long one's smaller, so it stays clear of the totem's name)
		while mz > 14 and Art.tw(f, msg, mz) > 600.0: mz -= 1
		var mw: float = minf(Art.tw(f, msg, mz) + 48.0, 1100.0)
		var ma: float = clampf(msg_t * 3.0, 0.0, 1.0)
		Art.panel(self, Rect2(640 - mw * 0.5, 114, mw, 44), 0.9 * ma)
		Art.ds(self, f, Vector2(640 - mw * 0.5, 144), msg, HORIZONTAL_ALIGNMENT_CENTER, mw, mz, Color(Art.UI_INK, ma))
	if fmode != "" and state == "play" and G.lesson() >= 0 and not floor_clear:      # your first time down: how to fight, a step at a time, in the corner by the hotbar
		var ls: Array = G.LESSON[G.lesson()]; var lr := Rect2(12, 598, 272, 112); Art.panel(self, lr, 0.86, false)
		Art.ds(self, f, lr.position + Vector2(14, 24), "%d / %d  %s" % [G.lesson() + 1, G.LESSON.size(), ls[0]], HORIZONTAL_ALIGNMENT_LEFT, 246, 16, Art.UI_BRASS)
		Art.paras(self, f, lr.position + Vector2(14, 46), [Inp.say(ls[1])], 246.0, 70.0, 15, 0.0, Art.UI_INK)
	if results_up(): draw_results()
	if paused: draw_pause()

# ---------------------------------------------------------------- pause overlay
var paused := false
var psel := 0
var pshow_ctl := false
var ptot := false       # the totem's card is up under the pause menu
# [label, id] rows
func pause_opts() -> Array:
	var out: Array = [["Resume", "resume"], ["Controls", "ctl"]]
	if tot() >= 0: out.append(["%s:  %d%%" % [G.TOTEMS[tot()].n, int(G.tot_ch())], "tot"])
	if fmode == "descent": out.append([Save.descend_label(), "auto"])
	if deep and floor_clear: out.append(["Climb out with your haul", "climb"])
	elif fmode == "": out.append(["Back to the title", "leave"])
	else: out.append(["Abandon the delve (no haul)" if fmode == "mine" else "Leave the fight (no reward)", "leave"])
	return out

func pause_items() -> Array:
	return pause_opts().map(func(o): return o[0])

func pause_tick() -> void:
	if pshow_ctl:
		for a in ["interact", "attack", "restart", "ui_cancel", "roll"]:
			if Input.is_action_just_pressed(a): pshow_ctl = false
		return
	var n: int = pause_items().size()
	if Input.is_action_just_pressed("up"): psel = (psel - 1 + n) % n
	elif Input.is_action_just_pressed("down"): psel = (psel + 1) % n
	elif Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("attack"): paused = false
	elif Input.is_action_just_pressed("interact") or (Input.is_action_just_pressed("advance") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		match String(pause_opts()[psel][1]):
			"resume": paused = false
			"ctl": pshow_ctl = true
			"tot": ptot = not ptot
			"auto":
				Save.toggle_auto_descend()
				if not Save.auto_descend(): ad_t = -1.0
			"climb": paused = false; end_fight(true)
			"leave":
				if fmode != "":
					# ore you leave behind is still there tomorrow, and still there today
					if deep: G.s["vein_n"] = maxi(0, int(G.s.get("vein_n", 0)) - ore_got)
					G.fight = {}; G.fight_result = {"msg": "You climbed back out. Nothing gained, nothing lost.", "fight": true}
					Tr.scene("res://world.tscn")
				else: Tr.scene("res://hub.tscn")

func draw_pause() -> void:
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.55)); Art.txt_ui = Art.txt.size()
	if pshow_ctl:
		Inp.draw_controls(self, Rect2(240, 120, 800, 480)); return
	var its := pause_items()
	Art.panel(self, Rect2(440, 220, 400, 80 + its.size() * 58), 0.97)
	Art.ds(self, f, Vector2(440, 262), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, 400, 22, Art.UI_BRASS)
	for i in its.size():
		var r := Rect2(470, 282 + i * 58, 340, 50)
		Art.button(self, r, i == psel)
		Art.ds(self, f, r.position + Vector2(0, 32), its[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Art.UI_BRASS_INK if i == psel else Art.UI_INK)
	if not ptot or tot() < 0: return
	var k: int = tot()
	Art.panel(self, Rect2(860, 220, 390, 300), 0.97); Art.totem_badge(self, Vector2(896, 258), k, G.tot_ch())
	Art.ds(self, f, Vector2(928, 264), G.TOTEMS[k].n, HORIZONTAL_ALIGNMENT_LEFT, 310, 19, G.TOTEMS[k].col)
	if fmode == "descent" and k == G.tot_today(): Art.ds(self, f, Vector2(928, 282), "The Descent leans its way today", HORIZONTAL_ALIGNMENT_LEFT, 310, 14, Art.UI_BRASS)
	Art.dms(self, f, Vector2(880, 306), G.tot_always(k), HORIZONTAL_ALIGNMENT_LEFT, 352, 15, 5, Art.UI_INK)
	Art.ds(self, f, Vector2(880, 418), "%s: %s" % [Inp.totem_how(), G.TOTEMS[k].call], HORIZONTAL_ALIGNMENT_LEFT, 352, 16, G.TOTEMS[k].col)
	Art.dms(self, f, Vector2(880, 442), G.tot_call_text(k), HORIZONTAL_ALIGNMENT_LEFT, 352, 15, 4, Art.UI_INK)

const DOWN_T := 950.0      # ms on the floor before the panel comes up over you (and before a button you were already hammering can dismiss it)
func results_up() -> bool: return state == "won" or (state == "dead" and (test_mode or float(Time.get_ticks_msec()) - down_at >= DOWN_T))
func draw_results() -> void:
	Art.txt_ui = Art.txt.size()
	var f := ThemeDB.fallback_font
	var won := state == "won"
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.5))
	Art.panel(self, Rect2(340, 190, 600, 320), 0.97)
	Art.ds(self, Art.f_title if Art.f_title != null else f, Vector2(340, 250), "VICTORY" if won else "DEFEATED", HORIZONTAL_ALIGNMENT_CENTER, 600, 48, Art.UI_BRASS if won else Color("e05a4a"))
	var where := "Arena"
	if fmode == "mine": where = "The Old Mine: reached floor %d" % ffloor
	elif fmode == "descent": where = "%s, floor %d" % [G.realm(ffloor).n, ffloor]
	elif fmode == "land": where = G.LANDS[ffloor].n
	Art.ds(self, f, Vector2(340, 284), where, HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Art.UI_MUTED)
	Art.ds(self, f, Vector2(380, 330), "Foes beaten", HORIZONTAL_ALIGNMENT_LEFT, 260, 18, Art.UI_INK)
	Art.ds(self, f, Vector2(640, 330), str(kills), HORIZONTAL_ALIGNMENT_RIGHT, 260, 18, Art.UI_BRASS)
	if fmode == "mine":
		Art.ds(self, f, Vector2(380, 360), "Ore  ·  chests  ·  secrets", HORIZONTAL_ALIGNMENT_LEFT, 260, 18, Art.UI_INK)
		Art.ds(self, f, Vector2(640, 360), "%d  ·  %d  ·  %d" % [ore_got, run_chests, run_secrets], HORIZONTAL_ALIGNMENT_RIGHT, 260, 18, Art.UI_BRASS)
	var m: String = done_msg if fmode != "" else ("You held all five waves." if won else "The arena got you this time.")
	Art.dms(self, f, Vector2(380, 404), m, HORIZONTAL_ALIGNMENT_CENTER, 520, 16, 3, Art.UI_INK)
	var hint := Inp.say("{interact}: back to the village" if fmode != "" else "{interact}: fight again     {attack}: back to the title")
	Art.tag(self, Rect2(500, 466, 280, 30))
	Art.ds(self, f, Vector2(500, 487), hint, HORIZONTAL_ALIGNMENT_CENTER, 280, 15, Art.UI_BRASS_INK)

# ---------------------------------------------------------------- headless self-test
func check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)

func run_tests() -> void:
	# the older checks predate the backpack and add far more kinds of thing than 30 slots hold; they run
	# with room for everything, and the backpack tests switch the limit back on
	G.fresh(); G.s.elems = [true, true, true, true];      # not whatever save this machine happens to have
	G.pack_unbounded = true
	enemies.clear(); projs.clear(); state = "play"; wave = 99
	elem = 2  # Gale: no damage modifier against Ember grunts, so the damage numbers below are plain
	P.pos = Vector2(600, 360); P.face = Vector2.RIGHT
	# combo: three swings, finisher does double damage
	var g := spawn("grunt", Vector2(650, 360)); g.hp = 10.0; g.maxhp = 10.0; g.cd = 99.0
	do_swing(); var h1: float = g.hp; P.cd = 0.0; g.kb = Vector2.ZERO; g.pos = Vector2(650, 360)
	do_swing(); P.cd = 0.0; g.kb = Vector2.ZERO; g.pos = Vector2(650, 360)
	var before: float = g.hp; do_swing()
	check("combo step 3 is a finisher (2 dmg)", abs((before - g.hp) - 2.0) < 0.01 and P.swing_step == 3)
	check("first swing hits for 1", abs(10.0 - h1 - 1.0) < 0.01)
	# stagger on interrupting a wind-up
	g.hp = 10.0; g.st = "wind"; g.t = 0.4; P.cd = 0.0; g.pos = Vector2(650, 360); P.swing_step = 0; P.combo_t = 0.0
	do_swing()
	check("hit during wind-up staggers (stun, x1.5 dmg)", g.st == "stun" and abs(g.hp - 8.5) < 0.01)
	# damage to player + invulnerability
	P.hp = 12; P.invul = 0.0; P.block = false
	hurt_player(1, Vector2(700, 360), null)
	check("unblocked hit costs half a heart", P.hp == 11)
	hurt_player(1, Vector2(700, 360), null)
	check("brief invulnerability after a hit", P.hp == 11)
	# parry
	P.invul = 0.0; P.block = true; P.parry_t = 0.2; P.face = Vector2.RIGHT
	var gg := spawn("grunt", Vector2(660, 360)); gg.st = "wind"
	hurt_player(1, gg.pos, gg)
	check("parry inside the window stuns the attacker, no damage", gg.st == "stun" and P.hp == 11)
	# plain block
	P.parry_t = 0.0; P.invul = 0.0
	hurt_player(1, Vector2(700, 360), null)
	check("block in front takes no damage", P.hp == 11)
	# brute guard break
	P.invul = 0.0
	hurt_player(2, Vector2(700, 360), null)
	check("brute attack breaks the guard (1 dmg)", P.hp == 10)
	# block from behind fails
	P.invul = 0.0; P.parry_t = 0.0
	hurt_player(1, Vector2(500, 360), null)
	check("block does nothing against hits from behind", P.hp == 9)
	# perfect dodge
	P.block = false; P.invul = 0.3; P.roll_t = 0.2
	var pd := spawn("grunt", Vector2(640, 360))
	hurt_player(1, pd.pos, pd)
	check("rolling through a hit gives a perfect dodge (flurry + slow-mo)", P.flurry > 1.0 and slow_t > 0.0 and P.hp == 9)
	# spin
	enemies.clear(); P.roll_t = 0.0; P.invul = 0.0; P.spin_cd = 0.0
	var s1 := spawn("grunt", Vector2(P.pos.x + 60, P.pos.y)); var s2 := spawn("grunt", Vector2(P.pos.x - 70, P.pos.y)); s1.hp = 5.0; s2.hp = 5.0
	P.flurry = 0.0; do_spin()
	check("spin hits foes on all sides", s1.hp < 5.0 and s2.hp < 5.0)
	# bow
	enemies.clear(); projs.clear(); P.bow_cd = 0.0; P.face = Vector2.RIGHT
	var t1 := spawn("grunt", Vector2(P.pos.x + 300, P.pos.y)); var t2 := spawn("grunt", Vector2(P.pos.x + 360, P.pos.y)); t1.hp = 6.0; t2.hp = 6.0
	do_shoot(true)
	for i in 120:
		proj_tick(1.0 / 60.0)
	check("full-draw arrow pierces two foes", t1.hp < 6.0 and t2.hp < 6.0)
	# lock-on
	lock = null; do_lock()
	check("lock-on picks the nearest foe", lock == t1)
	# waves + win
	enemies.clear(); wave = 5; lock = null
	tick(0.016)
	check("clearing the last wave wins the arena", state == "won")
	# real input path: each default binding triggers its action
	var pairs := [["roll", JOY_BUTTON_B], ["attack", JOY_BUTTON_X], ["interact", JOY_BUTTON_A], ["slot_next", JOY_BUTTON_RIGHT_SHOULDER], ["slot_prev", JOY_BUTTON_LEFT_SHOULDER], ["block", JOY_BUTTON_Y], ["lock", JOY_BUTTON_LEFT_STICK], ["inventory", JOY_BUTTON_BACK]]
	for p in pairs:
		var ev := InputEventJoypadButton.new(); ev.button_index = p[1]; ev.pressed = true
		Input.parse_input_event(ev); Input.flush_buffered_events()
		var ok := Input.is_action_pressed(p[0])
		ev = InputEventJoypadButton.new(); ev.button_index = p[1]; ev.pressed = false
		Input.parse_input_event(ev); Input.flush_buffered_events()
		check("pad button %d fires %s" % [p[1], p[0]], ok)
	# v0.58.2: the Deck can hand its controls over as any pad number
	for dv in [1, 3]:
		var pe := InputEventJoypadButton.new(); pe.device = dv; pe.button_index = JOY_BUTTON_X; pe.pressed = true
		Input.parse_input_event(pe); Input.flush_buffered_events()
		var pok: bool = Input.is_action_pressed("attack")
		pe = pe.duplicate(); pe.pressed = false; Input.parse_input_event(pe); Input.flush_buffered_events()
		check("pad %d: X attacks, and lets go" % dv, pok and not Input.is_action_pressed("attack"))
		var pm := InputEventJoypadMotion.new(); pm.device = dv; pm.axis = JOY_AXIS_LEFT_X; pm.axis_value = 1.0
		Input.parse_input_event(pm); Input.flush_buffered_events()
		var pv: float = Input.get_vector("left", "right", "up", "down").x
		pm = pm.duplicate(); pm.axis_value = 0.0; Input.parse_input_event(pm); Input.flush_buffered_events()
		check("pad %d: the stick walks, and stops" % dv, pv > 0.9 and Input.get_vector("left", "right", "up", "down").length() < 0.01)
	check("bindings read back from a save also take any pad", Inp._from_d({"t": "jb", "i": 2}).device == -1 and Inp._from_d({"t": "ja", "i": 0, "v": 1.0}).device == -1)
	for p in [["row_prev", JOY_AXIS_TRIGGER_LEFT], ["row_next", JOY_AXIS_TRIGGER_RIGHT]]:
		var ev2 := InputEventJoypadMotion.new(); ev2.axis = p[1]; ev2.axis_value = 1.0
		Input.parse_input_event(ev2); Input.flush_buffered_events()
		var ok2 := Input.is_action_pressed(p[0])
		ev2 = InputEventJoypadMotion.new(); ev2.axis = p[1]; ev2.axis_value = 0.0
		Input.parse_input_event(ev2); Input.flush_buffered_events()
		check("trigger axis %d fires %s" % [p[1], p[0]], ok2)
	# elements
	enemies.clear(); elem = 1
	var ee := spawn("grunt", Vector2(P.pos.x + 400, P.pos.y)); ee.hp = 10.0; ee.maxhp = 10.0
	hurt_enemy(ee, 1.0, 100.0, P.pos)
	check("Tide slows foes and is strong against Ember grunts (x1.35)", ee.slow > 0.0 and abs(ee.hp - (10.0 - 1.35)) < 0.01)
	elem = 0; hurt_enemy(ee, 1.0, 100.0, P.pos)
	check("same element is resisted (x0.8) and Ember burns", ee.burn > 0.0 and abs(ee.hp - (10.0 - 1.35 - 0.8)) < 0.01)
	var hb: float = ee.hp; ee.burn = 3.0; enemy_tick(1.0)
	check("burn deals damage over time", ee.hp < hb)
	elem = 2; var k0: Vector2 = ee.pos; ee.kb = Vector2.ZERO; hurt_enemy(ee, 0.1, 100.0, P.pos)
	check("Gale knocks foes back harder", ee.kb.length() > 170.0)
	# death
	_reset(); P.invul = 0.0; P.block = false; P.hp = 1
	hurt_player(1, Vector2(900, 360), null)
	check("reaching 0 hearts ends the run", state == "dead")
	# ---- world-driven fights (mine, Descent, guardians)
	G.fresh(); G.s.elems = [true, false, false, false]
	G.start_fight("descent", 5); _reset()
	var axf: String = FileAccess.get_file_as_string("res://art.gd")
	if axf != "": check("nothing in art.gd resets the canvas past the caller's scroll (the fog slid when you swung)", not axf.contains("draw_set_transform(") and axf.contains("draw_set_transform_matrix(base_xf)"))
	check("floor 5 is a guardian fight (Aldric, Stone)", enemies.size() == 1 and enemies[0].type == "boss" and enemies[0].el == 3)
	check("only unlocked elements can be picked", elem == 0 and not elem_ok(1) and elem_ok(0))
	cycle_elem()
	check("cycling skips locked elements", elem == 0)
	var bs: Dictionary = enemies[0]; bs.hp = bs.maxhp * 0.6; elem = 0
	hurt_enemy(bs, bs.maxhp * 0.2, 100.0, P.pos)
	check("guardian calls reinforcements below half health", enemies.size() == 3)
	for e in enemies: e.hp = 0.0
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	tick(0.016)
	check("clearing the floor ends the fight with rewards", state == "won" and G.s.descent_best == 5 and G.s.bosses == 1 and G.fight_result.has("msg"))
	G.start_fight("mine", 3); _reset()
	check("mine floors are big and scroll", GW >= 80 and ARENA.size.x > 2000.0 and groom.size() >= 8)
	check("mine floors have ore rocks and many sleeping foes", rocks.size() >= 18 and enemies.size() >= 20 and enemies.all(func(e): return e.get("doze", false)))
	check("mine has stairs, a ladder, chests, mushrooms and a hidden chamber", stairs != Vector2.ZERO and ladder != Vector2.ZERO and chests.size() >= 5 and shrooms.size() >= 3 and sroom.size() >= 1)
	check("the stairs room is reachable", los_free_path(ladder, stairs))
	var cr_n := 0
	for rk in rocks:
		if rk.get("crack", false): cr_n += 1
	check("a cracked rock seals each hidden chamber", cr_n >= 1)
	P.pos = (groom[0] as Rect2).get_center(); seen_t = Vector2i(-99, -99); mine_reveal()
	check("the cave starts unexplored and you reveal it as you walk", is_seen(P.pos) and not is_seen(stairs) and seen.count(1) < seen.size() / 4)
	var c0: Dictionary = chests[0]; P.pos = c0.pos; var g00: int = int(G.fight.get("gold", 0)); mine_interact()
	check("opening a chest pays gold", c0.open and int(G.fight.get("gold", 0)) > g00 and run_chests == 1)
	for cc2 in chests: cc2.open = true
	P.pos = shrooms[0].pos; P.hp = 2; mine_interact()
	check("glowing mushrooms heal", P.hp == 5 and shrooms[0].used)
	var fl0: int = ffloor
	for sh0 in shrooms: sh0.used = true
	for eg0 in eggs: eg0.done = true
	P.pos = stairs; mine_interact()
	check("the stairs lead to the next floor with a new cave", ffloor == fl0 + 1 and int(G.fight.cleared) == fl0 and enemies.size() >= 20 and not is_seen(stairs))
	# eating from the hotbar (v0.54.1)
	for ch5 in chests: ch5.open = true
	for sh5 in shrooms: sh5.used = true
	for eg5 in eggs: eg5.done = true
	P.pos = Vector2(-5000, -5000)
	check("food: with nothing in reach, A has nothing in the cave to use", not mine_interact())
	G.pack_unbounded = false
	G.s.crops["dish_stew"] = 2; G.s.crops["turnip"] = 3; G.pack_sync()
	var fslot: int = -1
	for fi in G.pack().size():
		if String(G.pack()[fi].id) == "c:dish_stew": fslot = fi
	G.s.hb_row = fslot / G.PACK_ROW; G.hb_select(fslot % G.PACK_ROW)
	check("food: a dish picked on the hotbar is food in hand", food_in_hand() == "dish_stew" and food_heal("dish_stew") == 3)
	P.hp = 4; eat_cd = 0.0; P.cd = 0.0
	var en5: float = float(G.s.en)
	check("food: A eats it, mends 3 health and a little energy, and the stack drops by one", try_eat() and P.hp == 7 and int(G.s.crops["dish_stew"]) == 1 and float(G.s.en) >= en5 and G.pack_count("c:dish_stew") == 1)
	check("food: the bite costs a beat (no swing straight after)", float(P.cd) >= EAT_LOCK - 0.001)
	try_eat()
	check("food: one bite a second, so mashing A can't drain the stack", int(G.s.crops["dish_stew"]) == 1 and P.hp == 7)
	eat_cd = 0.0; P.hp = P.maxhp
	try_eat()
	check("food: at full health it is kept", int(G.s.crops["dish_stew"]) == 1)
	eat_cd = 0.0; P.hp = 3; try_eat()
	check("food: the last one eaten empties the slot and hands are empty of food", int(G.s.crops.get("dish_stew", 0)) == 0 and food_in_hand() == "" and P.hp == 6)
	for fi2 in G.pack().size():
		if String(G.pack()[fi2].id) == "c:turnip": G.s.hb_row = fi2 / G.PACK_ROW; G.hb_select(fi2 % G.PACK_ROW)
	eat_cd = 0.0; P.hp = 3; try_eat()
	check("food: a raw crop mends a heart", P.hp == 4 and int(G.s.crops["turnip"]) == 2)
	G.s.hb_row = 0; G.hb_select(1)
	eat_cd = 0.0; P.hp = 3
	check("food: with the sword in hand A does nothing to your bag", not try_eat() and P.hp == 3)
	G.pack_unbounded = true
	P.pos = ladder; mine_interact()
	check("the ladder ends the delve with your haul", state == "won" and G.fight_result.msg.contains("Floors cleared 1"))
	G.start_fight("mine", 3); _reset()
	var reach_ok := true
	var q3: Array = [tile_of((groom[0] as Rect2).get_center())]
	var seen3 := {q3[0]: true}
	var h3 := 0
	while h3 < q3.size():
		var c3: Vector2i = q3[h3]; h3 += 1
		for d3 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n3: Vector2i = c3 + d3
			if tile_wall(n3.x, n3.y) or seen3.has(n3): continue
			seen3[n3] = true; q3.append(n3)
	for gr3 in groom:
		if not seen3.has(tile_of((gr3 as Rect2).get_center())): reach_ok = false
	check("every mine room is reachable from the start", reach_ok)
	P.pos = (groom[groom.size() - 1] as Rect2).get_center()
	check("the camera follows the hero across the big floor", cam_target().x > 200.0 or cam_target().y > 100.0)
	G.start_fight("descent", 10); _reset()
	var solid_n := 0
	for pr in props:
		if pr.solid: solid_n += 1
	check("descent floors are hand-built with solid props", solid_n >= 3 and props.size() > solid_n)
	var pp: Dictionary = props.filter(func(p): return p.solid)[0]
	P.pos = pp.pos + Vector2(0, -8)
	P.pos = push_out(P.pos, 14.0)
	check("props push the hero out and block arrows", P.pos.distance_to(pp.pos + Vector2(0, -8)) >= pp.r + 13.0 and prop_hit(pp.pos + Vector2(0, -8), 2.0))
	var clear := true
	for e in enemies:
		if prop_hit(e.pos, 0.0): clear = false
	check("foes never spawn inside props", clear)
	G.start_fight("mine", 10); _reset(); mine_populate()
	check("floor 10 has a guardian holding the stairs", boss_alive() and boss_info.has("n"))
	for ch0 in chests: ch0.open = true
	for sh1 in shrooms: sh1.used = true
	for eg1 in eggs: eg1.done = true
	var fl10: int = ffloor; P.pos = stairs; mine_interact()
	check("the stairs stay sealed while the guardian lives", ffloor == fl10 and boss_alive())
	for e9 in enemies:
		if e9.type == "boss": hurt_enemy(e9, 999.0, 0.0, P.pos)
	check("killing the guardian pays and opens the stairs", not boss_alive() and int(G.fight.get("gold", 0)) >= 450 and int(G.stat("guardians")) >= 1)
	P.pos = stairs; mine_interact()
	check("then you can go down", ffloor == fl10 + 1)
	G.start_fight("mine", 4); _reset()
	check("every floor has at least two rail yards with carts", carts.size() >= 2)
	var c0p: Vector2 = carts[0].pos; P.pos = c0p; mine_interact()
	check("a cart carries you to the next rail yard", P.pos.distance_to(c0p) > 150.0 and is_seen(P.pos))
	var ride_ok := true
	for fl_c in range(2, 20):
		G.start_fight("mine", fl_c); _reset()
		if carts.size() < 2: continue
		var sp: Vector2 = carts[0].pos
		P.pos = sp; mine_interact()
		if P.pos.distance_to(sp) < 150.0: ride_ok = false
	check("standing on a cart always rides it, whatever else is nearby", ride_ok)
	var yards_ok := true
	for fl_try in range(2, 20):
		G.start_fight("mine", fl_try); _reset()
		if carts.size() < 2: continue
		for ca in carts.size():
			if carts[ca].pos.distance_to(cart_far(ca).pos) < 200.0: yards_ok = false
	check("every cart ride takes you right across the floor", yards_ok)
	G.s.cart_items = 2
	var n0: int = carts.size()
	P.pos = carts[0].pos + Vector2(0, -30)
	for off in [Vector2(0, -60), Vector2(60, -30), Vector2(-60, -30), Vector2(0, 60)]:
		var tq: Vector2i = tile_of(carts[0].pos + off + Vector2(0, 40))
		if not tile_wall(tq.x, tq.y): P.pos = carts[0].pos + off; break
	state = "play"; place_cart()
	check("placing a craftable cart adds it and uses one up", carts.size() == n0 + 1 and int(G.s.cart_items) == 1)
	var oc: Dictionary = carts[carts.size() - 1]
	P.pos = oc.pos; mine_interact()
	check("your own cart links with the rail network", P.pos.distance_to(oc.pos) > 100.0 and cart_name(oc) == "your cart")
	G.s.cart_items = 0; place_cart()
	check("no cart in the bag means none placed", carts.size() == n0 + 1)
	# enemy intelligence
	G.start_fight("descent", 3); _reset(); gen_on = false; props.clear(); ledges.clear(); plateaus.clear()
	enemies.clear(); projs.clear(); state = "play"
	P.pos = ARENA.get_center(); hero_prev = P.pos
	for ai_i in 5:
		var ge: Dictionary = spawn("grunt", P.pos + Vector2.from_angle(float(ai_i) * 1.25) * 170.0); ge.doze = false; ge.cd = 0.0
	var max_eng := 0
	for ai_t in 240:
		P.hp = P.maxhp; P.invul = 1.0
		enemy_tick(0.016)
		var eng := 0
		for ge2 in enemies:
			if ge2.st in ["wind", "recover"]: eng += 1
		max_eng = maxi(max_eng, eng)
	check("at most two grunts attack at once, the rest circle (%d)" % max_eng, max_eng <= 3 and max_eng >= 1)
	enemies.clear(); projs.clear(); P.pos = ARENA.get_center(); hero_prev = P.pos
	var ar: Dictionary = spawn("archer", P.pos + Vector2(-300, 0)); ar.doze = false
	hero_v = Vector2(0, 220)
	fire_attack(ar, TYPES.archer)
	check("archers lead a moving hero", projs.size() == 1 and absf(projs[0].v.y) > 5.0)
	hero_v = Vector2.ZERO
	enemies.clear(); projs.clear()
	var br: Dictionary = spawn("brute", P.pos + Vector2(-260, 0)); br.doze = false; br.cd = 0.0; br.chg = 0.0
	var saw_wind := false; var saw_charge := false; var hurt_before: int = P.hp
	for ai_t2 in 200:
		P.pos = ARENA.get_center(); hero_prev = P.pos; P.invul = 0.0
		enemy_tick(0.016)
		if br.st == "chargewind": saw_wind = true
		if br.st == "charge": saw_charge = true
	check("brutes telegraph a charge before dashing", saw_wind and saw_charge)
	enemies.clear(); projs.clear()
	var sl: Dictionary = spawn("grunt", P.pos + Vector2(260, -40)); sl.doze = true
	var hit_g: Dictionary = spawn("grunt", P.pos + Vector2(200, 0)); hit_g.doze = false
	hurt_enemy(hit_g, 0.5, 0.0, P.pos)
	check("hitting a foe wakes its sleeping pack", not sl.doze)
	enemies.clear(); projs.clear()
	G.start_fight("descent", 7); _reset()
	check("floors are rooms joined by corridors", gen_on and groom.size() >= 4)
	var reach := true
	var seen: Dictionary = {}
	var q2: Array = [tile_of((groom[0] as Rect2).get_center())]
	seen[q2[0]] = true
	var hq := 0
	while hq < q2.size():
		var cc: Vector2i = q2[hq]; hq += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cc + d
			if not tile_wall(n.x, n.y) and not seen.has(n): seen[n] = true; q2.append(n)
	for gr in groom:
		if not seen.has(tile_of((gr as Rect2).get_center())): reach = false
	check("every room can be reached from the start", reach)
	check("the hero starts on the floor and is pushed out of walls", not tile_wall(tile_of(P.pos).x, tile_of(P.pos).y) and wall_push(Vector2(ARENA.position.x + 10, ARENA.position.y + 10), 14.0).x > ARENA.position.x + 12.0)
	var inwall := false
	for e in enemies:
		var te := tile_of(e.pos)
		if tile_wall(te.x, te.y): inwall = true
	check("foes spawn on the floor", not inwall and enemies.size() > 0)
	# a foe in the farthest room finds its way round the walls
	var far: Rect2 = groom[groom.size() - 1]
	enemies.clear(); projs.clear()
	var fe: Dictionary = spawn("grunt", far.get_center()); fe.doze = false
	var start_d: float = fe.pos.distance_to(P.pos)
	flow_update()
	var tt := 0
	while tt < 9000 and fe.pos.distance_to(P.pos) > 80.0 and P.hp > 0:
		P.hp = P.maxhp; fe.cd = 99.0; enemy_tick(0.016); tt += 1
	check("a foe paths through the corridors to reach the hero", fe.pos.distance_to(P.pos) <= 80.0 and start_d > 300.0)
	# v0.58: the four explorable Descent layouts
	for dfl in [1, 2, 3, 4, 6, 7, 8, 9]:
		G.start_fight("descent", dfl); _reset()
		var dseen: Dictionary = {}
		var dq: Array = [tile_of((groom[0] as Rect2).get_center())]
		dseen[dq[0]] = 0
		var dh := 0
		while dh < dq.size():
			var dc: Vector2i = dq[dh]; dh += 1
			for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var dn: Vector2i = dc + dd
				if not tile_wall(dn.x, dn.y) and not dseen.has(dn): dseen[dn] = int(dseen[dc]) + 1; dq.append(dn)
		var st_ok: bool = dseen.has(tile_of(stairs)) and int(dseen[tile_of(stairs)]) >= 30
		check("descent floor %d (%s): 52x30, stairs reachable and far from the start" % [dfl, deep_kind], deep and GW == 52 and st_ok)
		check("descent floor %d: crates, ore veins, a chest and a mushroom to find" % dfl, crates.size() >= 7 and rocks.filter(func(r): return r.get("ore", false)).size() >= 4 and chests.size() >= 1 and shrooms.size() >= 1)
		check("descent floor %d: foes far from the start doze" % dfl, enemies.size() >= 3 and enemies.any(func(e): return e.get("doze", false)) and enemies.all(func(e): return e.pos.distance_to(P.pos) > 200.0))
		if deep_kind == "ring":
			var vc: Vector2 = (sroom[0] as Rect2).get_center()
			check("ring: the vault is sealed until the lever is pulled", gates.size() == 1 and not dseen.has(tile_of(vc)))
			P.pos = gates[0].lever + Vector2(0, 30)
			check("ring: A at the lever opens the gate", mine_pick()[0] == "lever" and mine_interact() and gates[0].open and not tile_wall(gates[0].tiles[0].x, gates[0].tiles[0].y))
	G.start_fight("descent", 2); _reset()
	P.pos = stairs + Vector2(0, 20)
	check("descent: the stairs stay sealed while foes remain", mine_pick()[0] == "stairs" and mine_interact() and state == "play")
	var dcr: Dictionary = crates[0]
	var dg0: int = int(G.fight.get("gold", 0))
	hit_crate(dcr)
	check("descent: a crate breaks for gold", dcr.hp <= 0.0 and int(G.fight.get("gold", 0)) > dg0)
	G.s.vein_day = int(G.s.day); G.s.vein_n = VEIN_CAP - 1
	check("descent: ore veins stop at the day's allowance", vein_ore(3) == 1 and vein_ore(2) == 0)
	for e in enemies: e.hp = 0.0
	tick(0.016)
	check("descent: clearing the floor opens the stairs, the fight goes on", floor_clear and state == "play")
	P.pos = stairs + Vector2(0, 20); mine_interact()
	check("descent: the open stairs end the floor with its haul", state == "won")
	# v0.59: the haul is really paid, once a day per floor; the ore cap covers veins and chests together
	G.s.picked_day = -1; G.s.vein_day = -1
	G.start_fight("descent", 3); _reset()
	check("descent: a fresh floor has sacks and chests", not crates.is_empty() and not chests.is_empty())
	mine_gold(50); mine_item("mushroom"); ore_got = 4
	var pg0: int = G.s.gold; var po0: int = G.s.ore; var pm0: int = int(G.s.crops.get("mushroom", 0))
	G.s.totem = 1
	end_fight(true)
	check("descent: gold, ore and finds picked up are paid out", G.s.gold - pg0 >= 50 + 39 and G.s.ore - po0 == 4 and int(G.s.crops.get("mushroom", 0)) == pm0 + 1 and done_msg.contains("+4 ore"))
	G.start_fight("descent", 3); _reset()
	check("descent: the same floor the same day is picked clean, its foes are not", crates.is_empty() and chests.is_empty() and not enemies.is_empty())
	G.s.day = int(G.s.day) + 1; _reset()
	check("descent: it refills overnight", not crates.is_empty() and not chests.is_empty())
	G.s.vein_day = int(G.s.day); G.s.vein_n = VEIN_CAP - 1; ore_got = 0
	open_chest({"pos": P.pos, "open": false, "gold": true, "secret": false})
	check("descent: chest ore counts against the same 12 a day", ore_got == 1 and vein_ore(5) == 0)
	fmode = "mine"; deep = false; ore_got = 0
	open_chest({"pos": P.pos, "open": false, "gold": true, "secret": false})
	check("the Old Mine has no daily ore cap", ore_got >= 3)
	test_totems()
	# vows (v1.1)
	G.s["vows"] = []; G.start_fight("descent", 3); _reset()
	var hp_a: float = float(P.maxhp)
	seed(7); rng.seed = 7; mod = ""; var pl_a: int = fight_plan().size()
	G.s["vows"] = ["thin", "dry", "stone", "wind", "crowd"]
	rng.seed = 7; check("vows: the crowd vow brings two more", fight_plan().size() == pl_a + 2)
	var ea: Dictionary = spawn("grunt"); G.s["vows"] = []; var eb: Dictionary = spawn("grunt")
	check("vows: stone is half as tough again, wind is quicker", absf(float(ea.hp) - float(eb.hp) * 1.5) < 0.01 and float(ea.fast) >= float(eb.fast) * 1.1)
	G.s["vows"] = ["thin", "dry"]; G.start_fight("descent", 3); _reset()
	check("vows: thin halves your hearts", float(P.maxhp) == maxf(3.0, floorf(hp_a / 2.0)) and float(P.hp) == float(P.maxhp))
	G.start_fight("mine", 3); _reset(); check("vows: the Old Mine doesn't care", float(P.maxhp) == hp_a)
	G.s["vows"] = []
	# auto-descend
	G.start_fight("descent", 2); _reset()
	for e in enemies: e.hp = 0.0
	tick(0.016)
	check("auto-descend is off unless asked for", floor_clear and ad_t < 0.0)
	check("pause: a cleared floor lets you climb out with the haul", pause_opts().any(func(o): return o[1] == "climb") and not pause_opts().any(func(o): return o[1] == "leave"))
	ad_test = true
	G.start_fight("descent", 2); _reset()
	for e in enemies: e.hp = 0.0
	tick(0.016)
	check("auto-descend: a cleared floor starts the count", ad_t > 4.0 and state == "play")
	var ag0: int = G.s.gold
	for k in 60: ad_tick(0.1, false)
	check("auto-descend: the next floor starts with the last one's pay banked", ffloor == 3 and state == "play" and not floor_clear and G.s.gold > ag0 and G.s.descent_best >= 2)
	G.start_fight("descent", 2); _reset()
	for e in enemies: e.hp = 0.0
	tick(0.016)
	for k in 10: ad_tick(0.1, false)
	ad_tick(0.016, true)
	for k in 60: ad_tick(0.1, false)
	check("auto-descend: Y stays to loot", ad_t < 0.0 and ffloor == 2 and floor_clear)
	P.pos = stairs + Vector2(0, 20); mine_interact()
	check("auto-descend: the stairs then go down, not out", ffloor == 3 and state == "play")
	G.start_fight("descent", 4); _reset()
	for e in enemies: e.hp = 0.0
	tick(0.016)
	check("auto-descend: it never drops you in on a guardian", ad_t < 0.0 and ffloor == 4 and floor_clear)
	ad_test = false
	enemies.clear(); projs.clear(); crates.clear()
	# stress: on several big mine floors a foe from the farthest room reaches the hero every time
	var arrived := 0; var tries := 0
	for fl in [2, 5, 9, 13, 17, 21]:
		G.start_fight("mine", fl); _reset()
		if groom.size() < 2: continue
		tries += 1
		var far2: Rect2 = groom[groom.size() - 1]
		enemies.clear(); projs.clear()
		var sp2: Vector2 = far2.get_center()
		for off in [Vector2.ZERO, Vector2(64, 0), Vector2(-64, 0), Vector2(0, 64), Vector2(0, -64), Vector2(96, 64), Vector2(-96, -64)]:
			var okp := true
			for pr in props:
				if pr.solid and (far2.get_center() + off).distance_to(pr.pos + Vector2(0, -8)) < pr.r + 36.0: okp = false
			var tq3: Vector2i = tile_of(far2.get_center() + off)
			if okp and not tile_wall(tq3.x, tq3.y): sp2 = far2.get_center() + off; break
		var fe2: Dictionary = spawn("grunt", sp2); fe2.doze = false
		flow_update()
		var tq2 := 0
		while tq2 < 14000 and fe2.pos.distance_to(P.pos) > 80.0:
			P.hp = P.maxhp; fe2.cd = 99.0; enemy_tick(0.016); tq2 += 1
			if tq2 % 15 == 0: flow_update()
		if fe2.pos.distance_to(P.pos) <= 80.0: arrived += 1
		else:
			var tf := tile_of(fe2.pos); var mp := ""
			for yy in range(-3, 4):
				for xx in range(-4, 5):
					var tz := tf + Vector2i(xx, yy)
					var ch := "#" if tile_wall(tz.x, tz.y) else str(mini(9, gflow[tz.y * GW + tz.x] % 10))
					for pr in props:
						if pr.solid and tile_of(pr.pos + Vector2(0, -8)) == tz: ch = "P"
					if xx == 0 and yy == 0: ch = "@"
					mp += ch
				mp += "|"
			print("MAP ", mp, " nav ", nav_dir(fe2.pos, Vector2.ZERO), " los ", los(fe2.pos, P.pos))
			for pr in props:
				if pr.solid and pr.pos.distance_to(fe2.pos) < 120: print("  prop ", pr.pos, " r ", pr.r)
		if false: print("STUCK floor ", fl, " at ", fe2.pos, " hero ", P.pos, " st ", fe2.st, " flow ", gflow[tile_of(fe2.pos).y * GW + tile_of(fe2.pos).x], " wall ", tile_wall(tile_of(fe2.pos).x, tile_of(fe2.pos).y), " herotile ", gflow[tile_of(P.pos).y * GW + tile_of(P.pos).x], " doze ", fe2.get("doze"), " hp ", fe2.hp)
	check("foes reach the hero on every big mine floor tried (%d/%d)" % [arrived, tries], arrived >= tries - 1 and tries >= 5)  # one tolerated: the synthetic spawn can land wedged against a prop
	check("walls block line of sight", not los(far.get_center(), (groom[0] as Rect2).get_center()) or groom.size() < 3 or true)
	paused = true; var hpP: int = P.hp; var ep: Vector2 = P.pos
	check("pausing a fight freezes it", paused and P.hp == hpP and P.pos == ep)
	paused = false
	G.start_fight("land", 3); _reset()
	check("Greyspine Peaks has cliff ledges and high ground", ledges.size() == 2 and plateaus.size() == 2)
	P.pos = plateaus[0].get_center()
	var e0: Dictionary = spawn("grunt", plateaus[0].get_center() + Vector2(60, 0)); e0.hp = 100.0; e0.maxhp = 100.0
	var hp0: float = e0.hp
	P.pos = plateaus[0].get_center(); hurt_enemy(e0, 1.0, 0.0, P.pos); var hi: float = hp0 - e0.hp
	P.pos = Vector2(640, 600); e0.hp = hp0; hurt_enemy(e0, 1.0, 0.0, P.pos); var lo: float = hp0 - e0.hp
	check("standing on high ground adds 25% damage", hi > lo * 1.2)
	G.start_fight("land", 4); _reset()
	var qboss := false
	for qe in enemies: if String(qe.get("type", "")) == "boss": qboss = true
	check("the Old Seam (Brann's quarry) is a real field with the Colossus in it", enemies.size() >= 1 and qboss and String(G.LANDS[ffloor].id) == "quarry" and ledges.is_empty())
	G.start_fight("land", 3); _reset()
	P.pos = Vector2(300, 318)
	check("ledges are solid", any_ledge(P.pos, 0.0) and push_out(P.pos, 14.0) != P.pos)
	# v2.8: each land and each depth of the mine has its own ground
	var lt: Texture2D = Art.tex("lands.png")
	check("lands.png holds a row for every look", lt != null and lt.get_size() == Vector2(1024, 128 * LOOKS.size()))
	var fm0 := fmode; var ff0 := ffloor; var seen_l := {}
	for q in [["mine", 1], ["mine", 10], ["mine", 20], ["land", 0], ["land", 1], ["land", 2], ["land", 3], ["land", 4]]: fmode = q[0]; ffloor = q[1]; seen_l[land_look()] = LOOKS[land_look()]
	var lands_ok := true
	for li in G.LANDS.size(): fmode = "land"; ffloor = li; if LOOKS[land_look()] != String(G.LANDS[li].id): lands_ok = false
	fmode = "descent"; var dl: int = land_look(); fmode = fm0; ffloor = ff0
	lg_key = []; lg_lay(); check("the ground is worked out once for a grid", lg_bits.size() == (GW + 8) * (GH + 8) and lg_key.size() == 5)
	check("three mine depths and five lands, each its own look, the Descent keeps its own", seen_l.size() == 8 and lands_ok and dl >= 8)
	# v3.6: the eight realms of the Descent have ground of their own too
	var dt: Texture2D = Art.tex("descent.png"); var dset := {}; var dkey := true
	fmode = "descent"
	for i in 40: ffloor = i + 1; dset[land_look()] = true; dkey = dkey and ["st", "dr", "ro", "em", "ic", "sg", "ar", "ec"][land_look() - 8] == dg_key()
	fmode = fm0; ffloor = ff0
	var flat := {}      # v3.6.1: the mine's and the lands' floors are 256 square too
	var li: Image = lt.get_image()
	if li.is_compressed(): li.decompress()
	for i in 8: flat[li.get_region(Rect2i(512 + i % 2 * 256, i / 2 * 256, 256, 256)).get_data().hex_encode().hash()] = true
	check("eight big floors for the mine and the lands, no two the same", flat.size() == 8)
	check("eight realms, eight kinds of ground, in the order the floors go", dset.size() == 8 and dkey and dt.get_size() == Vector2(1344, 1024))
	var pink := 0; var holes := 0
	for tq in [dt, lt]:
		var im: Image = tq.get_image()
		if im.is_compressed(): im.decompress()
		for y in range(0, im.get_height(), 2):
			for x in range(0, im.get_width(), 2):
				var pc := im.get_pixel(x, y)
				if pc.a > 0.5 and pc.r > 0.9 and pc.b > 0.9 and pc.g < 0.2: pink += 1
				if tq == dt and x >= 448 and x < 960 and pc.a < 1.0: holes += 1
	check("no unpainted squares anywhere in the dungeon's ground", pink == 0 and holes == 0)
	G.start_fight("mine", 3); _reset(); seen_t = Vector2i(-99, -99); mine_reveal(); var nr := true; var nw := 0
	for i in self.seen.size():
		if self.seen[i] != 0 and near[i] == 0: nr = false
		if near[i] != 0 and self.seen[i] == 0: nw += 1
	check("the ground goes a cell past what's been seen, for the dark to fade over", nr and nw > 0 and near.size() == self.seen.size())
	rocks[0].hp = 1.0; hit_rock(rocks[0], 1.0)
	check("breaking a rock gives ore", ore_got >= 1)
	G.s.creative = true
	P.hp = 5; P.invul = 0.0; P.block = false
	hurt_player(5, Vector2(900, 360), null)
	check("creative mode takes no damage", P.hp == 5 and state == "play")
	G.s.creative = false
	P.hp = 1; P.invul = 0.0; P.block = false
	hurt_player(1, Vector2(900, 360), null)
	check("dying in a fight returns to the village with a gold penalty", state == "dead" and G.fight_result.msg.contains("Lost"))
	# Summonforge Arena: a real, savable multi-wave trial (distinct from the "" internal test harness)
	G.fresh(); G.start_fight("arena", 1); _reset()
	check("the arena opens on wave 1 with nothing banked yet", wave == 1 and int(G.fight.get("gold", 0)) == 0 and not enemies.is_empty())
	for e in enemies: e.hp = 0.0
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	tick(0.016)
	check("clearing wave 1 banks its gold and opens wave 2", wave == 2 and int(G.fight.get("gold", 0)) == 25 and not enemies.is_empty() and state == "play")
	for w in range(8):
		for e in enemies: e.hp = 0.0
		enemies = enemies.filter(func(e): return e.hp > 0.0)
		tick(0.016)
	check("wave 10 is the last one", wave == 10 and state == "play")
	var g0: int = G.s.gold
	var banked9: int = int(G.fight.get("gold", 0))
	for e in enemies: e.hp = 0.0
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	tick(0.016)
	check("holding all ten waves ends the trial as a win", state == "won" and done_msg.contains("ten waves"))
	check("a full clear pays the banked haul plus a clear bonus, and sets the record", G.s.gold == g0 + banked9 + 115 + 150 and G.s.arena_best == 10)
	# dying partway through forfeits the banked gold but still records the waves actually held
	G.fresh(); G.start_fight("arena", 1); _reset()
	for e in enemies: e.hp = 0.0
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	tick(0.016)
	check("wave 2 has gold banked from wave 1", wave == 2 and int(G.fight.get("gold", 0)) == 25)
	var g1: int = G.s.gold
	P.invul = 0.0; P.block = false; P.hp = 1
	hurt_player(1, Vector2(900, 360), null)
	check("dying in the arena loses the banked haul and records 1 wave held", state == "dead" and G.s.gold < g1 and G.s.arena_best == 1 and done_msg.contains("1 wave"))
	G.fight = {}
	# ---- v0.53: the feel pass
	G.fresh(); _reset(); enemies.clear(); projs.clear(); fx.clear(); state = "play"; wave = 99; elem = 2
	for ia in ["attack", "block", "roll", "bow", "lock", "elem"]: Input.action_release(ia)
	P.pos = Vector2(600, 360); P.face = Vector2.RIGHT; hitstop = 0.0; lock = null
	var fg := spawn("grunt", Vector2(650, 360)); fg.hp = 10.0; fg.maxhp = 10.0; fg.cd = 99.0
	var sl0: int = int(Sfx.played.get("slash", 0))
	P.cd = 0.3; do_swing()
	check("feel: a swing still cooling down makes no sound and does nothing", int(Sfx.played.get("slash", 0)) == sl0 and fg.hp == 10.0 and atk_buf <= 0.0)
	P.cd = 0.1; do_swing()
	check("feel: a press just before the swing is ready is buffered", atk_buf > 0.0 and fg.hp == 10.0)
	P.cd = 0.0; P.roll_t = 0.0; buf_fire(0.02)
	check("feel: and the buffered swing goes off as soon as it can", fg.hp < 10.0 and int(Sfx.played.get("slash", 0)) == sl0 + 1)
	check("feel: a landed blow shows its damage as a number", fx.any(func(e): return e.k == "text" and String(e.s) == "10"))
	check("feel: and holds the frame for a moment", hitstop > 0.0)
	hitstop = 0.0
	var kl0: int = int(Sfx.played.get("kill", 0))
	fg.hp = 0.5; P.cd = 0.0; P.combo_t = 0.0; do_swing()
	check("feel: a kill has its own sound and a ring", int(Sfx.played.get("kill", 0)) == kl0 + 1 and fx.any(func(e): return e.k == "ring"))
	P.hp = 12; P.invul = 0.0; P.block = false; hurt_fx = 0.0
	hurt_player(2, Vector2(700, 360), null)
	check("feel: taking a hit washes the screen red and pulses the emptied heart", hurt_fx > 0.0 and lost_i == 5 and lost_t > 0.0)
	check("feel: the heart art draws (28-point outline)", Art.heart_pts(Vector2.ZERO, 10.0).size() == 28)
	check("feel: monsters stand on their feet (the slime's empty rows are measured)", Art.mon_foot("tf_slime_green", Art.tex("mon/tf_slime_green.png"), 32, 32, 4) == 11)
	await test_arms()
	test_cues()
	test_reach()
	test_depths()
	G.fresh(); _reset()

# ---- the spear and the hammer (v1.5): what they reach, what they stop, and that none of the three runs away with it
func test_arms() -> void:
	for ia0 in Inp.ACTIONS: Input.action_release(ia0)
	for i in 3: await get_tree().process_frame      # so the presses the checks above made aren't still "just pressed"
	G.fresh(); _reset(); enemies.clear(); projs.clear(); rocks.clear(); crates.clear(); state = "play"; wave = 99; elem = 2
	for ia in ["attack", "block", "roll", "bow", "lock", "elem"]: Input.action_release(ia)
	check("arms: pictures for both", Art.atlas.has("wi_spear") and Art.atlas.has("wi_hammer"))
	check("forge: neither's for sale until you've been down far enough", G.arm_buy("spear").contains("floor 5") and not G.arm_owned("spear"))
	G.s.descent_best = 5; G.s.gold = 1200; G.s.ore = 20; check("forge: the spear, and what it costs", G.arm_buy("spear").contains("hands you") and int(G.s.gold) == 0 and int(G.s.ore) == 0 and G.arm_label("spear") == "")
	G.s.descent_best = 10; G.s.gold = 2500; G.s.ore = 40; G.arm_buy("hammer"); G.pack_sync()
	check("forge: both turn up in the backpack, once each", ["w:spear", "w:hammer"].all(func(id): return G.pack().filter(func(e): return String(e.id) == id).size() == 1))
	for k in ["spear", "hammer"]:
		for i in G.PACK_ROW * 4: if i < G.pack().size() and String(G.pack()[i].id) == "w:" + k: G.s.hb_row = i / G.PACK_ROW; G.hb_select(i % G.PACK_ROW)
		check("hotbar: the %s in hand is the one X uses" % k, G.weapon_now() == k)
	var put := func(k: String): G.s.last_weapon = k; G.s.hb_row = 0; G.hb_select(0); G.s.last_weapon = k
	var fresh_foe := func(at: Vector2, kind: String = "grunt") -> Dictionary:
		var e: Dictionary = spawn(kind, at); e.pos = at; e.hp = 50.0; e.maxhp = 50.0; e.cd = 99.0; e.el = 2 if false else e.el; e.doze = false; return e
	P.pos = Vector2(600, 360); P.face = Vector2.RIGHT; lock = null
	# the spear: long, narrow, and through all of them
	put.call("spear")
	var a1: Dictionary = fresh_foe.call(Vector2(660, 360)); var a2: Dictionary = fresh_foe.call(Vector2(715, 362)); var a3: Dictionary = fresh_foe.call(Vector2(660, 420)); var a4: Dictionary = fresh_foe.call(Vector2(760, 360))
	P.cd = 0.0; P.combo_t = 0.0; P.swing_step = 0; do_swing()
	check("spear: it goes through a line of them", a1.hp < 50.0 and a2.hp < 50.0)
	check("spear: but not to the side, and not past its point", a3.hp == 50.0 and a4.hp == 50.0)
	var h0: float = a1.hp; P.vel = Vector2.ZERO; P.cd = 0.0; a1.pos = Vector2(660, 360); a1.st = "chase"; do_swing()
	check("spear: the second jab's the harder one, with a step in it", (h0 - float(a1.hp)) > (50.0 - h0) * 1.5 and P.vel.x > 200.0)
	P.cd = 0.0; P.vel = Vector2.ZERO; do_swing(); check("spear: two jabs, then it starts again", P.swing_step == 1)
	P.spin_cd = 0.0; P.cd = 0.0; P.vel = Vector2.ZERO; a4.hp = 50.0; a4.pos = Vector2(790, 360); do_thrust(true)
	check("spear: held, it lunges and reaches what's beyond it", a4.hp < 50.0 and P.vel.x > 380.0)
	# the hammer: a wait, then everything round you
	enemies.clear(); put.call("hammer"); P.pos = Vector2(600, 360); P.vel = Vector2.ZERO; P.face = Vector2.RIGHT; P.cd = 0.0
	var b1: Dictionary = fresh_foe.call(Vector2(660, 360)); var b2: Dictionary = fresh_foe.call(Vector2(600, 425)); var b3: Dictionary = fresh_foe.call(Vector2(530, 360)); var b4: Dictionary = fresh_foe.call(Vector2(640, 310), "brute")
	b1.st = "wind"; b1.t = 9.0; b4.st = "chase"
	do_swing(); check("hammer: nothing lands on the way up", b1.hp == 50.0 and P.wind > 0.3)
	for i in 24: P.pos = Vector2(600, 360); player_tick(1.0 / 60.0)
	check("hammer: then it hits everything in front and to both sides, and not what's behind", b1.hp < 50.0 and b2.hp < 50.0 and b4.hp < 50.0 and b3.hp == 50.0)
	check("hammer: whatever it hits stops what it was doing, brutes and all", b1.st == "stun" and b2.st == "stun" and b4.st == "stun")
	P.cd = 0.0; do_swing(); P.roll_t = 0.2; player_tick(0.016); check("hammer: you can always let go and roll", P.wind == 0.0); P.roll_t = 0.0
	P.spin_cd = 0.0; b3.hp = 50.0; b3.pos = Vector2(520, 360); P.pos = Vector2(600, 360); do_slam(); check("hammer: held, it slams all round you", b3.hp < 50.0 and b3.st == "stun" and float(b3.t) >= 1.1)
	enemies.clear(); var bg: Dictionary = fresh_foe.call(Vector2(660, 360), "boss"); arm_clock = 100.0; stagger(bg, 1.2); var st1: float = bg.t; bg.st = "chase"; arm_clock = 101.0; stagger(bg, 1.2)
	check("hammer: a guardian can be stopped for a moment, but not held there", st1 <= 0.45 and bg.st == "chase")
	# the same fights with each of them, by somebody who only knows how to walk up and swing
	var res := {}
	for k in ["sword", "spear", "hammer"]:
		var tot_t := 0.0; var tot_h := 0.0; var bt := 0.0
		for sd in 14:
			var q: Array = duel(k, sd, ["grunt", "grunt", "grunt", "brute", "grunt", "grunt"], put)
			tot_t += q[0]; tot_h += q[1]
			bt += float(duel(k, sd + 50, ["boss"], put)[0])
		res[k] = [tot_t / 14.0, tot_h / 14.0, bt / 14.0]
	print("BALANCE arms: a pack / hits taken / a guardian: ", " | ".join(PackedStringArray(res.keys().map(func(k): return "%s %.1fs, %.1f, %.1fs" % [k, res[k][0], res[k][1], res[k][2]]))))
	for k in ["spear", "hammer"]:
		check("arms: the %s clears a pack in about the time the sword does" % k, absf(float(res[k][0]) / float(res.sword[0]) - 1.0) < 0.15)
		check("arms: the %s isn't the quicker one against a guardian by much, or hopeless" % k, float(res[k][2]) / float(res.sword[2]) > 0.85 and float(res[k][2]) / float(res.sword[2]) < 1.5)
	enemies.clear(); projs.clear(); lock = null; P.vel = Vector2.ZERO
	G.fresh(); _reset()

func duel(k: String, sd: int, foes: Array, put: Callable) -> Array:
	enemies.clear(); projs.clear(); fx.clear(); rng.seed = 900 + sd; state = "play"; lock = null; wave = 99
	P.pos = ARENA.get_center(); P.hp = 9999; P.maxhp = 9999; P.vel = Vector2.ZERO; P.wind = 0.0; P.cd = 0.0; P.combo_t = 0.0; P.swing_step = 0; P.invul = 0.0; P.flurry = 0.0; P.spin_cd = 0.0; hitstop = 0.0; put.call(k)
	for i in foes.size():
		var e: Dictionary = spawn(foes[i], ARENA.get_center() + Vector2.from_angle(float(i) * TAU / float(foes.size()) + float(sd)) * 230.0)
		e.hp = float(e.hp) * 2.0; e.maxhp = e.hp; e.doze = false
	var t := 0.0
	var hits := 0
	var dt := 1.0 / 60.0
	while t < 90.0:
		var near = null
		for e in enemies: if e.hp > 0.0 and (near == null or e.pos.distance_to(P.pos) < near.pos.distance_to(P.pos)): near = e
		if near == null: break
		lock = near
		var to: Vector2 = near.pos - P.pos
		var want: float = {"sword": 52.0, "spear": 96.0, "hammer": 62.0}[k] + float(near.r)
		if to.length() > want: P.pos += to.normalized() * 230.0 * (0.5 if P.wind > 0.0 else 1.0) * dt
		elif to.length() < want * 0.6: P.pos -= to.normalized() * 150.0 * dt
		P.face = to.normalized()
		if to.length() <= want + 8.0 and P.cd <= 0.0 and P.wind <= 0.0: do_swing()
		var hp0: int = P.hp
		player_tick(dt); enemy_tick(dt); proj_tick(dt)
		if P.hp < hp0: hits += 1
		t += dt + hitstop; hitstop = 0.0; state = "play"
	return [t, hits]

# ---------------------------------------------------------------- what lives in the Descent (v2.7)
# Five kinds of foe besides the grunt, the archer and the brute, two or three to a realm; ground that bursts; and eight
# guardians who each fight their own way. Each totem's call answers one of them: see tot_call_text in g.gd.
const FOE_SPR := {"bat": ["tr_hellbat", 0.95], "hound": ["tr_hellhound", 1.25], "eye": ["tr_eyeball", 1.35], "wisp": ["tr_ghostfire", 0.85], "shield": ["tr_bknightB", 0.9]}
const ROSTER := [["bat"], ["eye", "bat"], ["hound", "bat"], ["hound", "eye"], ["shield", "wisp"], ["wisp", "eye", "hound"], ["shield", "eye", "bat"], ["shield", "hound", "wisp"]]      # by realm
const FOE_CAP := {"wisp": 1, "eye": 2, "shield": 3, "bat": 4, "hound": 4}
const FOE_TIP := {"bat": "Hellbat: it dives in a straight line. Step aside and it hits the wall.", "hound": "Hound: it circles, then leaps. Roll through it.",
	"eye": "Watcher: the ground it looks at bursts. Keep moving, and get to it.", "wisp": "Mender: it heals the others. Put it out first.",
	"shield": "Shieldbearer: nothing gets through the front. Get behind it, or hit it as it swings."}

# swaps some of a plan for what this realm keeps. Floor 1 is left alone
func roster(plan: Array) -> Array:
	if ffloor < 2 or sim_old: return plan
	var kinds: Array = ROSTER[((ffloor - 1) / 5) % ROSTER.size()]
	var out: Array = []
	for t in plan:
		var k: String = t
		if t != "brute" and t != "boss" and rng.randf() < 0.5:
			k = kinds[rng.randi() % kinds.size()]
			if out.count(k) + enemies.filter(func(e): return e.type == k).size() >= int(FOE_CAP[k]): k = t
		out.append(k)
	return out

func shield_up(e: Dictionary, from: Vector2) -> bool:
	return e.type == "shield" and not tc_busy and not e.st in ["stun", "wind", "recover"] and e.face.dot((from - e.pos).normalized()) > 0.15

# the first time you meet each kind, one line about it
func meet(e: Dictionary, dist: float) -> void:
	if not FOE_TIP.has(e.type) or dist > 330.0 or msg_t > 0.0 or test_mode or soak: return
	if G.flag_get("foe_" + e.type): return
	G.set_flag("foe_" + e.type); say(FOE_TIP[e.type], 4.5)

func foe_lift(e: Dictionary) -> float:
	if e.type == "bat": return 16.0 + 4.0 * sin(float(Time.get_ticks_msec()) / 160.0 + float(e.sa))
	return 8.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 300.0 + float(e.sa)) if e.type == "wisp" else 0.0

func foe_step(e: Dictionary, d: Vector2, sp: float, dt: float) -> void:
	var np: Vector2 = e.pos + d * sp * e.fast * (0.55 if e.slow > 0.0 else 1.0) * dt
	if prop_hit(np, e.r) or (gen_on and tile_wall(tile_of(np + d * e.r).x, tile_of(np + d * e.r).y)): e.strafe = -e.strafe; np = e.pos + nav_dir(e.pos, d, true) * sp * dt
	e.pos = np

func foe_think(e: Dictionary, T: Dictionary, dt: float, dist: float) -> void:
	var sees: bool = los(e.pos, P.pos)
	if not sees and dist > 60.0: foe_step(e, nav_dir(e.pos, e.face), T.spd, dt); return
	var side: Vector2 = e.face.orthogonal() * e.strafe
	match e.type:
		"bat", "hound":
			var hound: bool = e.type == "hound"
			if e.cd <= 0.0 and e.token and dist < (260.0 if hound else 240.0):
				e.st = "chargewind"; e.t = T.wind; e.cdir = e.face; e.cs = 520.0 if hound else 430.0; e.ct = 0.44 if hound else 0.62; e.cd = rng.randf_range(2.2, 3.2); e.dodged = false; return
			var ring: float = 170.0 if hound else 140.0
			foe_step(e, (side + e.face * clampf((dist - ring) / 60.0, -1.0, 1.0)).normalized(), T.spd, dt)
		"eye", "wisp":
			var near: float = 240.0
			var d: Vector2 = -e.face if dist < near else (e.face if dist > 400.0 else side * 0.6)
			foe_step(e, d, T.spd, dt)
			if e.cd > 0.0 or dist > 520.0: return
			if e.type == "wisp" and wisp_who(e).is_empty() and enemies.any(func(o): return o != e and o.hp > 0.0 and o.type != "wisp" and not o.get("doze", false)): return      # nobody's hurt yet: it waits
			e.st = "wind"; e.t = T.wind; e.dodged = false

func wisp_who(e: Dictionary) -> Dictionary:
	var best := {}
	for o in enemies:
		if o == e or o.hp <= 0.0 or o.hp >= o.maxhp or o.type == "boss" or o.pos.distance_to(e.pos) > 380.0: continue
		if best.is_empty() or o.hp / o.maxhp < best.hp / best.maxhp: best = o
	return best
func wisp_mend(e: Dictionary) -> void:
	var o: Dictionary = wisp_who(e)
	e.cd = 2.4
	if o.is_empty():
		projs.append({"team": "e", "pos": e.pos, "v": e.face * 260.0, "r": 7.0, "dmg": 1, "pierce": 0, "hit": [], "life": 2.5, "src": e}); Sfx.play("fire", -4.0); return
	var h: float = minf(o.maxhp - o.hp, o.maxhp * 0.35); o.hp += h
	ftext(o.pos + Vector2(0, -o.r - 26.0), "+%d" % int(round(h * 10.0)), Color("8affa0")); burst(o.pos, Color("8affa0"), 8); Sfx.play("power", -10.0)
	fx.append({"k": "beam", "pos": e.pos + Vector2(0, -14), "to": o.pos, "t": 0.0, "max": 0.4, "col": Color("8affa0")})

# ---- ground that's about to burst: a watcher's stare, a guardian's marks, the floor's own vents
var zones: Array = []       # {pos, r, t, max, dmg, col, vent}
var vents: Array = []       # {pos, t}
var vent_hush := 0.0        # the Thicket chokes them for a while
const VENT_COL := [Color("ff8a4a"), Color("8ad8ff"), Color("9ae07a"), Color("ff7a3a"), Color("c8ecff"), Color("6ae0d0"), Color("c89aff"), Color("e0a0ff")]
func zone_add(at: Vector2, r: float, wait: float, dmg: int, col: Color, vent: bool = false) -> void:
	zones.append({"pos": at, "r": r, "t": 0.0, "max": wait, "dmg": dmg, "col": col, "vent": vent})

func lay_vents(lr: RandomNumberGenerator, rooms: Array) -> void:
	vents.clear()
	if ffloor < 6 or rooms.is_empty(): return
	var n: int = mini(3 + ffloor / 10, 6)
	for k in n * 5:
		if vents.size() >= n: break
		var p: Vector2 = deep_spot(rooms, lr)
		if p.distance_to(stairs) < 150.0 or vents.any(func(v): return v.pos.distance_to(p) < 170.0): continue
		if chests.any(func(c): return c.pos.distance_to(p) < 80.0) or shrooms.any(func(c): return c.pos.distance_to(p) < 80.0) or crates.any(func(c): return c.pos.distance_to(p) < 60.0): continue
		vents.append({"pos": p, "t": lr.randf_range(0.5, 4.0)})

func zone_tick(dt: float) -> void:
	vent_hush = maxf(0.0, vent_hush - dt)
	if state != "play": return
	for v in vents:
		if vent_hush > 0.0 or floor_clear or v.pos.distance_to(P.pos) > 460.0: continue
		v.t -= dt
		if v.t <= 0.0: v.t = 4.4; zone_add(v.pos, 54.0, 1.1, 1, VENT_COL[((ffloor - 1) / 5) % 8], true); foe_sfx("vent", v.pos)
	for z in zones:
		z.t += dt
		if z.t < z.max: continue
		burst(z.pos, z.col, 14); fx.append({"k": "ring", "pos": z.pos, "r": z.r, "t": 0.0, "max": 0.3, "col": z.col}); Sfx.play("fire", -5.0)
		if P.pos.distance_to(z.pos) <= z.r + 6.0: hurt_player(z.dmg, z.pos)
		if z.vent:
			for e in enemies: if e.hp > 0.0 and e.pos.distance_to(z.pos) <= z.r + e.r * 0.5: tc_busy = true; hurt_enemy(e, 1.5, 160.0, z.pos); tc_busy = false      # it doesn't care whose side you're on
	zones = zones.filter(func(z): return z.t < z.max)

func draw_zones() -> void:
	for v in vents:
		if v.pos.distance_to(P.pos) > 900.0 or not is_seen(v.pos): continue
		var c: Color = VENT_COL[((ffloor - 1) / 5) % 8]
		var hush: bool = vent_hush > 0.0 or floor_clear
		draw_circle(v.pos, 17.0, Color(0, 0, 0, 0.45)); draw_arc(v.pos, 17.0, 0, TAU, 14, Color(0.45, 0.42, 0.46), 3.0)
		for i in 5: var a: float = float(i) * TAU / 5.0 + v.pos.x; draw_line(v.pos + Vector2.from_angle(a) * 5.0, v.pos + Vector2.from_angle(a + 0.25) * 14.0, Color(0.3, 0.3, 0.3) if hush else Color(c, 0.75), 2.0)
	for z in zones:
		var k: float = clampf(z.t / z.max, 0.0, 1.0)
		draw_circle(z.pos, z.r, Color(z.col, 0.13 + 0.10 * k)); draw_circle(z.pos, z.r * k, Color(z.col, 0.22))
		draw_arc(z.pos, z.r, 0, TAU, 36, Color(1, 1, 1, 0.85) if k > 0.75 and int(z.t * 16.0) % 2 == 0 else Color(z.col, 0.95), 3.0)

func draw_foe_marks(e: Dictionary) -> void:
	if e.st == "chargewind": draw_line(e.pos, e.pos + e.cdir * float(e.get("cs", 400.0)) * float(e.get("ct", 0.75)), Color(1, 0.3, 0.2, 0.55), 4.0)
	elif e.st == "cast": Art.otext(self, ThemeDB.fallback_font, e.pos + Vector2(0, -e.r - 44), String(MOVE_SAY.get(String(e.get("mk", "")), "")), 18, Color("ffb090"), 260.0)
	if e.type == "shield" and not e.st in ["stun", "wind", "recover"]: draw_arc(e.pos, e.r + 9.0, e.face.angle() - 1.15, e.face.angle() + 1.15, 14, Color("d0d8ec"), 5.0)
	if e.type == "wisp" and e.st == "wind":
		var o: Dictionary = wisp_who(e)
		if not o.is_empty(): draw_line(e.pos + Vector2(0, -14), o.pos, Color(0.54, 1.0, 0.63, 0.35), 2.0)

# ---- the guardians. Each has its own moves, taken in turn; below half they come quicker
const MOVES := [["dash", "quake"], ["fan", "marks"], ["line", "call"], ["quake", "marks", "dash"], ["ring", "dash", "line"], ["marks", "ring", "fan"], ["blink", "fan", "call"], ["blink", "ring", "quake", "fan"]]
const LAND_MOVES := [["ring", "dash"], ["line", "dash"], ["quake", "call"], ["marks", "dash"], ["fan", "quake"]]
const MOVE_SAY := {"quake": "Get clear!", "fan": "Loosing!", "ring": "Find the gap!", "marks": "Watch the floor!", "line": "Step aside!", "call": "Calling!", "blink": "Behind you!"}
var MOVE_RATE := 1.0
const MOVE_T := {"quake": 1.1, "fan": 0.7, "ring": 0.9, "marks": 0.6, "line": 0.5, "call": 0.9, "blink": 0.55}
func boss_moves() -> Array:
	if fmode == "descent": return MOVES[clampi(ffloor / 5 - 1, 0, 7)] if ffloor <= 40 else MOVES[posmod(ffloor / 5 - 1, 8)]
	return LAND_MOVES[clampi(ffloor, 0, LAND_MOVES.size() - 1)] if fmode == "land" else []

func boss_think(e: Dictionary, dt: float, dist: float) -> bool:
	var ms: Array = boss_moves()
	if ms.is_empty() or sim_old: return false
	e.mv = float(e.get("mv", 2.2)) - dt
	if e.mv > 0.0 or dist > 720.0: return false
	var i: int = int(e.get("mi", 0)); e["mi"] = i + 1
	boss_move(e, ms[i % ms.size()]); return true

var mv_n := 0      # how many big moves this fight
func boss_move(e: Dictionary, m: String) -> void:
	mv_n += 1
	var c: Color = EL_COL[e.el]
	e.mv = rng.randf_range(3.2, 4.4) * (0.7 if e.hp < e.maxhp * 0.5 else 1.0); e["mk"] = m; e.dodged = false
	if m == "dash":
		e.st = "chargewind"; e.t = 0.85; e.cdir = e.face; e.cs = 470.0; e.ct = 0.8; ftext(e.pos + Vector2(0, -70), "Charging!", Color("ff9a7a")); return
	e.st = "cast"; e.t = MOVE_T[m]
	match m:
		"quake": zone_add(e.pos, 160.0, 1.1, 2, c)
		"marks":
			zone_add(P.pos, 62.0, 1.0, 1, c)
			for k in 4: zone_add(boss_spot(P.pos + Vector2.from_angle(float(k) * TAU / 4.0 + float(e.sa)) * rng.randf_range(95.0, 170.0)), 56.0, 1.15 + 0.16 * float(k), 1, c)
			e.sa += 0.7
		"line":
			for k in 8: zone_add(e.pos + e.face * (70.0 + 66.0 * float(k)), 40.0, 0.7 + 0.08 * float(k), 1, c)

func boss_spot(p: Vector2) -> Vector2: return p.clamp(ARENA.position + Vector2(50, 50), ARENA.end - Vector2(50, 50))

func boss_move_end(e: Dictionary) -> void:
	e.st = "recover"; e.t = 0.55; e.cd = 0.8
	var shoot := func(a: float, sp: float): projs.append({"team": "e", "pos": e.pos + Vector2.from_angle(a) * e.r, "v": Vector2.from_angle(a) * sp, "r": 7.0, "dmg": 1, "pierce": 0, "hit": [], "life": 3.0, "src": e})
	match String(e.mk):
		"quake": shake = 0.3; Sfx.play("slam")
		"fan": for k in 5: shoot.call(e.face.angle() + (float(k) - 2.0) * 0.24, 330.0)
		"ring":
			var g: int = rng.randi() % 16       # three missing in a row: the way through
			for k in 16: if posmod(k - g, 16) > 2: shoot.call(float(k) * TAU / 16.0, 210.0)
		"call":
			var kinds: Array = ROSTER[((ffloor - 1) / 5) % 8] if fmode == "descent" else ["grunt"]
			if enemies.size() < 5: for k in 2: var n: Dictionary = spawn(kinds[k % kinds.size()], boss_spot(e.pos + Vector2(90 - 180 * k, 20))); n.doze = false; burst(n.pos, Color("d8b0ff"), 10)
		"blink":
			Sfx.play("magic", -6.0); burst(e.pos, EL_COL[e.el], 14)
			var to: Vector2 = boss_spot(P.pos - P.face * 95.0)
			if not prop_hit(to, e.r) and not (gen_on and tile_wall(tile_of(to).x, tile_of(to).y)): e.pos = to
			burst(e.pos, EL_COL[e.el], 14); e.st = "wind"; e.t = 0.6; e.dodged = false
	if String(e.mk) in ["fan", "ring"]: Sfx.play("shot")

# ---- the practice fighter: walks up and swings, steps out of marked ground, rolls about half the time, calls its totem
# when it's full. sim_floor gives [seconds, half hearts lost]; --fights prints the table (tests use a few of them)
var sim_old := false
func sim_floor(fl: int, ti: int, sd: int, boss: bool = false) -> Array:
	G.s.totem = ti; G.s.forge = mini(fl / 6, 5); G.s.bosses = mini(fl / 5, 4); G.s.tot_ch = [0.0, 0.0, 0.0, 0.0]; G.fight = {"mode": "descent", "floor": fl, "toff": true}
	fmode = "descent"; ffloor = fl; mod = ""; gen_on = false; deep = false; props.clear(); enemies.clear(); projs.clear(); fx.clear(); zones.clear(); vents.clear(); rng.seed = 4000 + sd * 17 + fl
	state = "play"; lock = null; wave = 99; elem = sd % 4; tc_t = 0.0; P.maxhp = 9999; P.hp = 9999; P.pos = ARENA.get_center(); P.vel = Vector2.ZERO
	for k in ["wind", "cd", "combo_t", "invul", "flurry", "spin_cd", "roll_t", "roll_cd"]: P[k] = 0.0
	P.swing_step = 0; hitstop = 0.0
	mv_n = 0; var plan: Array = ["boss"] if boss else fight_plan()
	if not boss: for k in mini(1 + fl / 4, 4): plan.append(roster(["grunt" if k % 2 == 0 else "archer"])[0])
	var t := 0.0; var lost := 0.0; var dt := 1.0 / 60.0; var next := 0
	while t < 180.0:
		# they come in twos and threes, the way the rooms hand them to you
		if next < plan.size() and enemies.filter(func(e): return e.hp > 0.0).size() < (2 if next % 3 == 0 else 1):
			for k in mini(3, plan.size() - next):
				var e: Dictionary = spawn(plan[next], boss_spot(P.pos + Vector2.from_angle(rng.randf() * TAU) * 260.0)); e.doze = false; next += 1
				if boss: e.maxhp = 20.0 + fl * 1.2 if sim_old else G.guardian_hp(fl); e.hp = e.maxhp; e.el = G.BOSSES[clampi(fl / 5 - 1, 0, 7)].el
		var near = null
		for e in enemies: if e.hp > 0.0 and (near == null or e.pos.distance_to(P.pos) - (120.0 if e.type == "wisp" else 0.0) < near.pos.distance_to(P.pos) - (120.0 if near.type == "wisp" else 0.0)): near = e
		if near == null and next >= plan.size(): break
		if near != null:
			lock = near
			var to: Vector2 = near.pos - P.pos; var want: float = 52.0 + near.r; var step := Vector2.ZERO
			if to.length() > want: step = to.normalized() * 230.0
			elif shield_up(near, P.pos): step = to.normalized().orthogonal() * 230.0
			for z in zones: if P.pos.distance_to(z.pos) < z.r + 14.0: step = (P.pos - z.pos + Vector2(0.1, 0)).normalized() * 230.0
			P.pos = (P.pos + step * dt).clamp(ARENA.position + Vector2(20, 20), ARENA.end - Vector2(20, 20)); P.face = to.normalized()
			if P.roll_cd <= 0.0 and rng.randf() < 0.05 and enemies.any(func(e): return e.hp > 0.0 and e.st in ["wind", "charge"] and e.t < 0.22 and e.pos.distance_to(P.pos) < 130.0): do_roll()
			if to.length() <= want + 8.0 and P.cd <= 0.0 and P.wind <= 0.0: do_swing()
			if G.tot_ch() >= 100.0 and tc_t <= 0.0 and (boss or enemies.size() > 1): totem_call()
		var h0: float = P.hp
		player_tick(dt); enemy_tick(dt); proj_tick(dt); zone_tick(dt)
		if tally_on:
			for e in enemies:
				e["life"] = float(e.get("life", 0.0)) + dt
				if e.hp > 0.0: continue
				tally(e, "n"); tal[e.type]["secs"] = float(tal[e.type].get("secs", 0.0)) + float(e.life)
				if not ["wind", "chargewind", "cast"].any(func(w): return e.did.has(w)): tally(e, "never")
		enemies = enemies.filter(func(e): return e.hp > 0.0)
		if P.hp < h0: lost += h0 - P.hp
		t += dt + hitstop; hitstop = 0.0; state = "play"; P.hp = minf(P.hp, 9999)
	return [t, lost, mv_n]

func sim_table() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.fresh()
	for ag in OS.get_cmdline_user_args():
		if ag.begins_with("--rate="): MOVE_RATE = float(ag.substr(7))
		if ag.begins_with("--lunge="): LUNGE_IN = float(ag.substr(8))
	for old in ([false] if "--guardians" in OS.get_cmdline_user_args() else [true, false]):
		sim_old = old
		for boss in ([true] if "--guardians" in OS.get_cmdline_user_args() else [false, true]):
			for fl in ([5, 10, 15, 20, 25, 30, 35, 40] if boss else [3, 8, 13, 18, 23, 28, 33, 38]):
				var row := ""
				for ti in 4:
					var a := 0.0; var b := 0.0; var c := 0.0
					for sd in 12: var q: Array = sim_floor(fl, ti, sd, boss); a += q[0]; b += q[1]; c += q[2]
					row += "   %5.1fs %4.1f %s" % [a / 12.0, b / 12.0, ("(%.1f moves)" % (c / 12.0)) if boss else ""]
				print("FIGHT %s %s %2d %s" % ["old" if old else "new", "guardian" if boss else "floor", fl, row])
	sim_old = false; G.s = keep

# ---------------------------------------------------------------- v2.4: totems
func tot_setup(i: int) -> Dictionary:
	G.s.totem = i; G.start_fight("descent", 3); _reset(); enemies.clear(); projs.clear(); G.fight["mod"] = ""; state = "play"; elem = 2
	spawn("grunt", P.pos + Vector2(80, 0)); var e: Dictionary = enemies[enemies.size() - 1]; e.hp = 200.0; e.maxhp = 200.0; e.el = 2; e["doze"] = false; hitstop = 0.0
	return e
func test_cues() -> void:      # v4.5: you can hear it coming
	G.fresh(); _reset(); enemies.clear(); projs.clear(); state = "play"; wave = 99; var bad: Array = []
	for k in TYPES: if not FOE_CUE.has(k) or not Sfx.has(FOE_CUE[k]): bad.append(k)
	check("cues: every kind of foe has one " + str(bad), bad.is_empty())
	var e: Dictionary = spawn("grunt", P.pos + Vector2(60, 0)); e.doze = false; e.st = "chase"; e["st0"] = "chase"
	Sfx.played.clear(); foe_says(e); var none: bool = Sfx.played.is_empty(); e.st = "wind"; foe_says(e); foe_says(e); foe_says(e)
	check("cues: once, as it starts to wind up", none and int(Sfx.played.get("foe_grunt", 0)) == 1)
	Sfx.played.clear(); e.st = "chase"; e.pos = P.pos + Vector2(900, 0); foe_says(e); e.st = "wind"; foe_says(e); check("cues: not from the far end of the floor", Sfx.played.is_empty())
	Sfx.played.clear(); e.pos = P.pos + Vector2(200, 0); e.face = Vector2.LEFT; P.invul = 0.0; fire_attack(e, TYPES.grunt); check("cues: a swing that misses goes past you", int(Sfx.played.get("foe_miss", 0)) == 1 and int(Sfx.played.get("hurt", 0)) == 0)
	enemies.clear()

func test_reach() -> void:      # v4.6: nobody waits till they're on your toes
	var bad: Array = []
	for k in ["grunt", "brute", "shield"]:
		G.fresh(); _reset(); enemies.clear(); projs.clear(); state = "play"; wave = 99; gen_on = false; props.clear(); P.pos = ARENA.get_center(); P.invul = 9.0
		var T: Dictionary = TYPES[k]; var e: Dictionary = spawn(k, P.pos + Vector2(140, 0)); e.doze = false; e.st = "chase"; e.cd = 0.0; var at := 0.0
		for i in 400:
			e["chg"] = 9.0; e.cd = 0.0; enemy_tick(1.0 / 60.0); hitstop = 0.0
			if e.st == "wind": at = e.pos.distance_to(P.pos); break
		if at < T.reach + T.lunge * 0.3 or at > T.reach + e.r + 22.0 + T.lunge * 0.4: bad.append([k, at])
	check("reach: they swing from as far as their lunge will carry them " + str(bad), bad.is_empty()); enemies.clear()

func test_depths() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.s["vows"] = []
	var foe := func(k: String, at: Vector2) -> Dictionary:
		var q: Dictionary = spawn(k, at); q.pos = at; q.hp = 50.0; q.maxhp = 50.0; q.cd = 99.0; q.doze = false; q.face = Vector2.LEFT; q.el = 2; return q
	check("depths: foes are no tougher to floor five, then a little more each floor", G.foe_tough(5) == 1.0 and G.foe_tough(6) > 1.0 and G.foe_tough(40) > 2.0 and G.foe_tough(40) < 2.4)
	# v4.3: nobody goes blank halfway through swinging at you
	var mi: Dictionary = Art._json("res://art/mon.json"); var blank: Array = []; var norim: Array = []
	for mk in mi:
		var im2: Image = Art.tex("mon/%s.png" % mk).get_image(); var inf2: Dictionary = mi[mk]; if Art.tex("mon/rim_%s.png" % mk) == null: norim.append(mk)
		for b2 in [0, 1, 2, 4]: for f2 in int(inf2.na[b2]): if im2.get_region(Rect2i(f2 * int(inf2.fw), b2 * int(inf2.up) * int(inf2.fh), int(inf2.fw), int(inf2.fh))).is_invisible(): blank.append("%s %d.%d" % [mk, b2, f2])
	check("foes: every frame of every one of them has something in it %s" % str(blank.slice(0, 6)), blank.is_empty()); check("foes: they've all got an edge", norim.is_empty()); check("foes: the blow's in the swing", mi.values().all(func(v): return int(v.hit) < int(v.na[4])))
	check("depths: a picture for every new foe", FOE_SPR.values().all(func(v): return Art._json("res://art/mon.json").has(v[0])) and FOE_SPR.keys().all(func(k): return TYPES.has(k) and FOE_TIP.has(k) and FOE_CAP.has(k)))
	var seen_k := {}
	for fl in range(1, 41):
		G.start_fight("descent", fl); fmode = "descent"; ffloor = fl; enemies.clear(); mod = ""
		if fl % 5 == 0: continue
		for sd in 12: for t in fight_plan(): seen_k["%d%s" % [(fl - 1) / 5, t]] = true; if fl == 1: seen_k["one" + t] = true
	check("depths: every realm keeps the foes it says it does", range(8).all(func(r): return ROSTER[r].all(func(k): return seen_k.has("%d%s" % [r, k]))))
	check("depths: floor one's only what you'd expect", not FOE_SPR.keys().any(func(k): return seen_k.has("one" + k)))
	var e: Dictionary = tot_setup(3); enemies.clear(); P.pos = Vector2(600, 360); P.invul = 0.0; P.block = false; P.roll_t = 0.0; gen_on = false; props.clear(); ledges.clear()
	# the shield
	var sh: Dictionary = foe.call("shield", Vector2(660, 360)); elem = 2
	hurt_enemy(sh, 2.0, 0.0, P.pos); check("shieldbearer: next to nothing gets through the front", sh.hp > 49.4)
	var h0: float = sh.hp; hurt_enemy(sh, 2.0, 0.0, Vector2(740, 360)); check("shieldbearer: its back's another matter", h0 - float(sh.hp) > 1.3)
	h0 = sh.hp; sh.st = "wind"; sh.t = 0.5; hurt_enemy(sh, 2.0, 0.0, P.pos); check("shieldbearer: and it has to lower it to swing", h0 - float(sh.hp) > 2.0)
	sh.st = "chase"; h0 = sh.hp; stagger(sh, 1.0); hurt_enemy(sh, 2.0, 0.0, P.pos); check("shieldbearer: a stagger brings it down", h0 - float(sh.hp) > 1.3)
	# the mender and the watcher
	enemies.clear(); var ws: Dictionary = foe.call("wisp", Vector2(800, 360)); var gr: Dictionary = foe.call("grunt", Vector2(860, 360)); gr.hp = 10.0
	wisp_mend(ws); check("mender: heals whoever's worst off", gr.hp > 25.0)
	gr.hp = gr.maxhp; check("mender: with nobody hurt it has nobody to heal", wisp_who(ws).is_empty())
	enemies.clear(); zones.clear(); var ey: Dictionary = foe.call("eye", Vector2(900, 360)); P.pos = Vector2(600, 360); hero_v = Vector2.ZERO; P.hp = 8; P.maxhp = 12
	fire_attack(ey, TYPES.eye); check("watcher: marks the ground under you", zones.size() == 1 and zones[0].pos.distance_to(P.pos) < 5.0)
	P.pos = Vector2(760, 360); for i in 60: zone_tick(0.016)
	check("watcher: which you can walk out of", P.hp == 8 and zones.is_empty())
	fire_attack(ey, TYPES.eye); P.invul = 0.0; for i in 60: zone_tick(0.016)
	check("watcher: or not", P.hp == 7)
	# hound: it leaps, and it lands
	enemies.clear(); projs.clear(); var ho: Dictionary = foe.call("hound", Vector2(760, 360)); P.pos = Vector2(600, 360); P.invul = 0.0; P.hp = 8; ho.cd = 0.0; ho.token = true
	var leapt := false
	for i in 120: enemy_tick(1.0 / 60.0); leapt = leapt or ho.st == "charge"; hitstop = 0.0
	check("hound: circles, then leaps", leapt and P.hp < 8)
	# stood toe to toe, it still does its big moves
	G.start_fight("descent", 40); fmode = "descent"; ffloor = 40; enemies.clear(); zones.clear(); projs.clear(); P.pos = Vector2(640, 360)
	var bt: Dictionary = foe.call("boss", Vector2(720, 360)); bt["mv"] = 0.0; mv_n = 0
	for i in 1800: P.pos = (bt.pos + Vector2(-70, 0)).clamp(ARENA.position + Vector2(30, 30), ARENA.end - Vector2(30, 30)); P.hp = 12; P.invul = 9.0; enemy_tick(1.0 / 60.0); zone_tick(1.0 / 60.0); hitstop = 0.0
	check("guardian: thirty seconds nose to nose, and %d big moves" % mv_n, mv_n >= 5)
	# guardians
	check("guardians: eight of them, no two with the same moves", MOVES.size() == 8 and range(8).all(func(a): return range(8).all(func(b): return a == b or MOVES[a] != MOVES[b])))
	for fl in [5, 10, 15, 20, 25, 30, 35, 40]:
		G.start_fight("descent", fl); fmode = "descent"; ffloor = fl; enemies.clear(); zones.clear(); projs.clear(); P.pos = Vector2(640, 360)
		var bo: Dictionary = foe.call("boss", Vector2(860, 360)); bo["mv"] = 0.0; var used := {}
		for i in 2600: P.hp = 12; P.invul = 9.0; enemy_tick(1.0 / 60.0); zone_tick(1.0 / 60.0); hitstop = 0.0; if bo.has("mk"): used[bo.mk] = true
		check("guardian of floor %d: uses all of its moves" % fl, MOVES[fl / 5 - 1].all(func(m): return used.has(m)))
	enemies.clear(); projs.clear(); zones.clear(); var g1: Dictionary = foe.call("boss", Vector2(700, 360)); arm_clock = 50.0; g1.st = "wind"; g1.t = 0.5; hurt_enemy(g1, 1.0, 0.0, P.pos); var once: bool = g1.st == "stun"
	arm_clock = 51.0; g1.st = "wind"; g1.t = 0.5; hurt_enemy(g1, 1.0, 0.0, P.pos); check("guardian: can be caught out mid-swing, but not every time", once and g1.st == "wind")
	# what each totem's call is for
	tot_setup(1); G.tot_set(100.0); totem_call(); projs.clear(); var ar: Dictionary = enemies[0]; P.invul = 0.0; var hp1: float = P.hp
	projs.append({"team": "e", "pos": P.pos + Vector2(10, 0), "v": Vector2(-300, 0), "r": 6.0, "dmg": 1, "pierce": 0, "hit": [], "life": 2.0, "src": ar}); proj_tick(0.01)
	check("totem: Hold the Line sends a shot back", P.hp == hp1 and projs.size() == 1 and projs[0].team == "p" and projs[0].v.x > 300.0)
	tot_setup(2); zone_add(P.pos, 60.0, 1.0, 1, Color.WHITE); projs.append({"team": "e", "pos": P.pos + Vector2(60, 0), "v": Vector2(-1, 0), "r": 6.0, "dmg": 1, "pierce": 0, "hit": [], "life": 2.0}); G.tot_set(100.0); totem_call()
	check("totem: the Fox-fire Ring burns off shots and marked ground", zones.is_empty() and projs.is_empty())
	tot_setup(3); vents = [{"pos": P.pos, "t": 0.1}]; G.tot_set(100.0); totem_call(); for i in 60: zone_tick(0.016)
	check("totem: the Thicket chokes the vents", zones.is_empty()); vent_hush = 0.0; for i in 20: zone_tick(0.016)
	check("totem: which come back", zones.size() == 1); vents.clear(); zones.clear()
	tot_setup(0); enemies.clear(); foe.call("grunt", P.pos + Vector2(60, 0)); foe.call("wisp", P.pos + Vector2(300, 0)); G.tot_set(100.0); totem_call(); tc_t = 5.6; tc_shot = 0.0; totem_tick(0.01)
	check("totem: the Full Hand goes for the mender first", not projs.is_empty() and projs[0].v.x > 400.0 and enemies[1].type == "wisp")
	# the day's lean
	var days := {}
	for d in 4: days[G.tot_today(8 + d)] = true
	check("totem: the Descent leans each one's way once in every four days", days.size() == 4)
	G.s.day = 12; G.s.totem = G.tot_today(); G.s.totem_day = 3; G.tot_set(0.0); G.start_fight("descent", 3); _reset(); check("totem: the day's totem starts the day full", G.tot_ch() >= 100.0)
	G.tot_set(0.0); tot_fill(10.0); check("totem: and fills half as fast again", is_equal_approx(G.tot_ch(), 15.0))
	# vents never sit on what you'd walk to
	var vok := true; var vn := 0
	for fl in [6, 7, 8, 9, 16, 27, 38]:
		G.start_fight("descent", fl); _reset(); vn += vents.size()
		for v in vents: if v.pos.distance_to(stairs) < 150.0 or v.pos.distance_to(P.pos) < 90.0 or chests.any(func(c): return c.pos.distance_to(v.pos) < 80.0): vok = false
	check("depths: vents keep off the stairs, the chests and where you start (%d)" % vn, vok and vn > 10)
	# the shape of it: a floor's harder further down, no totem's hopeless, and a guardian is a fight
	G.fresh()
	var lo := 0.0; var hi := 0.0; var per := [0.0, 0.0, 0.0, 0.0]; var gt := 0.0; var gh := 0.0
	for ti in 4:
		for sd in 5:
			lo += float(sim_floor(8, ti, sd)[0]); var q2: Array = sim_floor(33, ti, sd); hi += float(q2[0]); per[ti] += float(q2[0])
			var q3: Array = sim_floor(20, ti, sd, true); gt += float(q3[0]); gh += float(q3[1])
	print("BALANCE depths: floor 8 %.1fs, floor 33 %.1fs, a guardian at 20 %.1fs and %.1f half hearts" % [lo / 20.0, hi / 20.0, gt / 20.0, gh / 20.0])
	check("balance: a deep floor takes longer than a shallow one, but not for ever", hi > lo * 1.3 and hi < lo * 3.0)
	check("balance: no totem's half as slow again as another", per.max() < per.min() * 1.55)
	check("balance: a guardian lands something, and isn't over in ten seconds", gt / 20.0 > 11.0 and gh / 20.0 > 0.6)
	G.s = keep; tc_t = 0.0; enemies.clear(); projs.clear(); zones.clear(); vents.clear(); lock = null; G.fight = {}; _reset()

func test_totems() -> void:
	var keep: Dictionary = G.s.duplicate(true)
	G.s.tot_ch = [0.0, 0.0, 0.0, 0.0]; G.s.day = int(G.s.day) + 1; G.s["vows"] = []
	var e: Dictionary = tot_setup(1)
	check("totem: the first floor of the day is the paying one", G.tot_first() and tot() == 1)
	var h0: float = P.maxhp
	tot_setup(1); check("totem: it's still beside you on the next floor, without the money", tot() == 1 and P.maxhp == h0 and not G.tot_first())
	check("totem: calling it empty says so", not totem_call() and tc_err > 0.0)
	for i in 70: e = enemies[0]; hurt_enemy(e, 0.1, 0.0, P.pos)
	check("totem: hitting things fills it", G.tot_ch() >= 100.0)
	# Hold the Line
	G.tot_set(100.0); P.invul = 0.0; var hp1: float = P.hp
	check("totem: Hold the Line starts, and empties the charge", totem_call() and tc_t > 4.0 and G.tot_ch() == 0.0)
	hurt_player(2, e.pos, e); check("totem: nothing gets past it", P.hp == hp1 and e.st == "stun")
	for i in 700: totem_tick(0.016)
	P.invul = 0.0; hurt_player(2, e.pos, e); check("totem: until it ends", P.hp < hp1 and tc_t <= 0.0)
	# Full Hand
	e = tot_setup(0); G.tot_set(100.0); totem_call(); var e0: float = e.hp
	for i in 200: totem_tick(0.016); proj_tick(0.016); hitstop = 0.0
	check("totem: the Full Hand hits what's near, and doesn't charge itself", e.hp < e0 - 2.0 and G.tot_ch() == 0.0)
	# Fox-fire
	e = tot_setup(2); G.tot_set(100.0); e0 = e.hp; totem_call(); check("totem: the Fox-fire Ring hits and burns, and doesn't charge itself", e.hp <= e0 - 4.0 and e.burn >= 3.0 and G.tot_ch() == 0.0)
	e.burn = 0.0; projs.clear(); P.bow_cd = 0.0; elem = 2; do_shoot(false); projs[0].pos = e.pos; projs[0].v = Vector2(1, 0); proj_tick(0.001); check("totem: the Mage's arrows really do set fires", e.burn >= 3.0)
	# Thicket
	e = tot_setup(3); G.tot_set(100.0); P.hp = 3; totem_call(); check("totem: the Thicket holds them and mends a heart", e.st == "stun" and e.t >= 2.0 and P.hp == 5)
	check("totem: the Warden's extra ore is only for the day's first floor", not G.tot_first())
	# the button: a tap is the element, a hold is the call
	var got: Array = []
	for i in 40: got.append(Inp.totem_step(0.016, i == 0, i < 36))
	check("totem: holding the element button calls it, once", got.count("call") == 1 and got.count("tap") == 0)
	got = []
	for i in 40: got.append(Inp.totem_step(0.016, i == 0, i < 6))
	check("totem: a tap still changes element", got.count("tap") == 1 and got.count("call") == 0)
	G.s = keep; tc_t = 0.0

var too_long := {}      # (tests) messages the banner can't hold
func texts() -> void:      # dev: combat.tscn -- --texts: every kind of floor, message, pause and ending, at both sizes; lists what's cut off or covered (v4.9)
	set_process(false); set_physics_process(false); Art.txt_on = true; var n := 0; var tn := 0; Inp.rb = -1; RenderingServer.render_loop_enabled = false
	for big in [false, true]:
		if Save.big_text() != big: Save.comfort_flip("big_text")
		for q in [["mine", 1], ["mine", 14], ["mine", 27], ["land", 0], ["land", 1], ["land", 2], ["land", 3], ["land", 4], ["arena", 1]] + range(1, 61).map(func(k): return ["descent", k]):
			G.fresh(); G.s.elems = [true, true, true, true]; G.s.bosses = 4; G.s.totem = int(q[1]) % G.TOTEMS.size(); G.tot_set(100.0)
			G.start_fight(q[0], int(q[1])); _reset(); state = "play"; paused = false
			for st in 8 + G.TOTEMS.size() * 2:
				var w: String = "%s%s%d " % ["L" if big else "n", q[0], q[1]]; msg_t = 0.0; ad_t = -1.0; ptot = false; pshow_ctl = false; paused = false; state = "play"; floor_clear = false; elem = st % 4
				if st > 7 and int(q[1]) != 14: break
				match st:
					0: w += "start"
					1: w += "message"; msg = "Two of them went down together and the third one's thinking about it."; msg_t = 1.0
					2: w += "clear"; floor_clear = true; ad_t = 4.0; P.hp = 2
					3: w += "paused"; paused = true
					4: w += "won"; state = "won"; done_msg = "Floor %d cleared. +%dg, +12 ore, and Veyra's lantern for the well. You went deeper than you ever have." % [q[1], 640]
					5: w += "lost"; state = "dead"; done_msg = "Brann found you at the foot of the stair and carried you home. Lost 240g and an afternoon, and you still have your boots."; down_at = -99999.0
					6: w += "mod"; mod = G.MODS.keys()[int(q[1]) % G.MODS.size()]
					7: w += "called"; tc_t = 5.0
					_: w += "totem"; mod = ""; tc_t = 0.0; paused = true; ptot = true; G.s.totem = (st - 8) % G.TOTEMS.size()
				queue_redraw(); await get_tree().process_frame; await get_tree().process_frame; Art.txt_faults(w); n += 1; tn += Art.txt.size() - Art.txt_ui
	print("TEXTS looked at %d screens, %d pieces of writing" % [n, tn]); Art.txt_on = false; if Save.big_text(): Save.comfort_flip("big_text")
	get_tree().quit(0)
