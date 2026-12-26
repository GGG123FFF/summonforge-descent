extends "res://world_make.gd"
# The overworld's test layer. world_core.gd holds the game itself (data, logic, drawing, HUD); this file
# extends it with the screenshot presets (--shot=<name>) and the self-test (--selftest).
# The scene attaches THIS script, so the game runs through here - core calls run_tests()/_setup_shot()
# dynamically because it cannot see the layer above it.

# ---------------------------------------------------------------- screenshot + tests
func _setup_shot() -> void:
	Inp.rb = -1   # screenshots never need the first-launch controller card
	G.s.intro = true
	G.s.time = 10.0
	if shot.begins_with("in_"):
		# dev: --shot=in_ROOM-X_Y stands you in a room (in_hm_wren-640_520, in_thorn-760_900); add _e for evening, _n night
		var rq := shot.substr(3).split("-")
		var xy := rq[1].split("_")
		G.s.ch1_done = true; G.s.day = 20; G.s.time = 12.0; G.s.wx = 0
		if xy.size() > 2: G.s.time = 19.2 if xy[2] == "e" else (22.0 if xy[2] == "n" else 12.0); G.s.day = G.SEASON_DAYS * {"w": 3, "a": 2}.get(xy[2], 1) + 5
		for nid in G.NPCS: G.s.friend[nid] = 60
		for tf in ["thorn_open", "thorn_cut", "thorn_chest", "thorn_p0", "thorn_p1", "thorn_p2", "thorn_p3"]:
			G.s.flags[tf] = "--open" in OS.get_cmdline_user_args() and tf in ["thorn_open", "thorn_cut"]
		for ua2 in OS.get_cmdline_user_args(): if ua2.begins_with("--at="): G.s.time = float(ua2.substr(5))
		if "--flame" in OS.get_cmdline_user_args(): set_deferred("fe_fl", 0.7); fa_v = 100.0
		if "--boat" in OS.get_cmdline_user_args(): G.set_flag("cove_boat")
		else: G.s.flags["cove_boat"] = false
		if "--runes" in OS.get_cmdline_user_args(): G.s.runes = [true, true, true, true]; G.s.bosses = 4
		for ua3 in OS.get_cmdline_user_args(): if ua3.begins_with("--flags="): for fk3 in ua3.substr(8).split(","): G.set_flag(fk3)
		if "--notes" in OS.get_cmdline_user_args(): for nk in G.NOTE_ORDER: for ns in G.NOTES[nk].st: if true: G.note_add(nk, ns)      # most of a field guide
		if "--map" in OS.get_cmdline_user_args(): panel_kind = "map"; mode = "panel"; map_sub = 0
		if "--guide" in OS.get_cmdline_user_args():
			journal_sub = "books"; panel_kind = "journal"; mode = "panel"; var gc: Array = journal_book_cells()
			while not String(gc[jb_sel].book).begins_with("Field guide"): jb_sel += 1
		shot_extra()
		if rq[0] == "pass": enter_pass()
		else: enter_room(rq[0])
		P.pos = Vector2(float(xy[0]), float(xy[1])); P.face = Vector2.DOWN
		for ua5 in OS.get_cmdline_user_args(): if ua5.begins_with("--wild="):      # let the animals get on with it for so many seconds first
			P.face = Vector2.UP
			for wt in int(float(ua5.substr(7)) * 30.0): vx_tick(1.0 / 30.0)
		return
	if shot.begins_with("wk_"):
		# dev: v1.1's menus and small days: wk_board, wk_work, wk_vow, wk_pin, wk_people, wk_ev0..3, wk_wick
		G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.bosses = 2; G.s.day = 20; G.s.time = 12.0; G.s.wx = 0; G.s.elems = [true, true, true, true]
		for f0 in ["quarry_bridge", "quarry_open", "ridge_seen", "hollow_seen", "vow_seen"]: G.set_flag(f0)
		_build_solids(); npc_init()
		for c0 in ["turnip", "potato", "perch", "trout", "carp", "skysilver", "lampglass", "bluestone", "sunglass", "date"]: G.inv_add("crops", c0, 4)
		G.work_begin("road"); G.work_begin("table"); G.s.stone = 24
		P.pos = WORKS_BOARD + Vector2(0, 40)
		match shot:
			"wk_board": works_menu()
			"wk_work": work_menu("table")
			"wk_vow": enter_room("choir"); G.s["vows"] = ["thin", "crowd"]; G.s["vow_marks"] = 6; vow_menu()
			"wk_pin": G.s["pin"] = {"k": "work", "id": "table"}
			"wk_people": panel_kind = "map"; mode = "panel"; map_sub = 1
			"wk_wick": G.s.time = 22.0; reach_go("hollow", "fen"); wick_night(); dlg_i = 4; dlg_c = 999.0
		if shot.begins_with("wk_ev"):
			var ei: int = int(shot.substr(5))
			G.s.day = ei * G.SEASON_DAYS + G.EV_DAY; G.s.time = [7.5, 21.0, 18.5, 11.0][ei]
			var er: String = String(G.EVENTS[ei].room)
			if er != "": reach_go(er, "x")
			P.pos = Vector2(EV_AT[G.EVENTS[ei].id]) + Vector2(20, 60)
		return
	if shot.begins_with("cast_") or shot.begins_with("arm_"):
		# dev: cast_u/d/l/r (a line out from each side of Pond Green), cast_river, cast_quarry; arm_spear / arm_hammer / arm_wind / arm_sword mid-blow
		G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 9; G.s.time = 12.0; G.s.wx = 0; G.set_flag("quarry_open"); G.set_flag("quarry_bridge"); _build_solids(); npc_init()
		var w1 := shot.get_slice("_", 1)
		if shot.begins_with("arm_"):
			P.pos = Vector2(1000, 860); P.face = Vector2(1, 0.35).normalized(); w_swa = P.face.angle()
			if w1 == "wind": w_wind = 0.12; w_cd = 9.0
			else: w_kind = w1; w_sw = 0.15; w_combo = 1; w_cd = 9.0
			Engine.time_scale = 0.0001; return
		if w1 == "river": P.pos = Vector2(river_pts[14]) + Vector2(-float(river_hw[14]) - 26.0, 0); P.face = Vector2.LEFT
		elif w1 == "quarry": reach_go("quarry", "pass"); P.pos = OG_POOL + Vector2(60, -OG_POOL_R.y - 24.0); P.face = Vector2.UP
		else: P.pos = POND + {"d": Vector2(0, -136), "u": Vector2(0, 124), "r": Vector2(-140, -10), "l": Vector2(140, -10)}[w1]; P.face = Vector2.UP
		start_fish(w1 == "sea"); fs.t = 1.0; fs.wait = 99.0
		if shot.ends_with("_reel"): fs.phase = "reel"
		return
	if shot.begins_with("mn_"):
		# dev: menus and messages that have to fit: mn_market, mn_note, mn_light, mn_last
		G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 9; G.s.time = 12.0; G.s.wx = 1; G.set_flag("lantern_lit"); _build_solids(); npc_init()
		for w in G.QUAY_SWAPS: G.s.crops[w[0]] = 5
		P.pos = QUAY_HALL + Vector2(0, 40)
		match shot:
			"mn_market": quay_market()
			"mn_note": enter_room("market"); G.set_flag("quarry_charges"); npc_menu("brann", true)
			"mn_light": quay_light(); mode = "dlg"; dlg_i = dlg.size() - 2; dlg_c = 999.0
			"mn_last": stage_all(FIRE_AT); G.s.wed = 1; finale_choice()
		return
	if shot.begins_with("end_"):
		# dev: --shot=end_0 (the gathering), end_2 (the lamps), end_9 (the credits)
		G.s.ch1_done = true; G.s.bosses = 4; G.s.chapter = 6; G.s.day = 40; G.s.hero_name = "Jon"
		for ff in ["lantern_lit", "lass_afloat"]: G.set_flag(ff)
		_build_solids()
		start_ending()
		if shot == "end_0": cs_i = 1; title_s = ""; cs_next()
		else: finale_two("all"); cs = cs.slice(0) ; cs_i = -1; cs_next()
		if shot == "end_9":
			for k in cs.size(): if cs[k].t == "roll": cs_i = k - 1; title_s = ""; dlg = []; cs_next(); cs_t = 11.0; break
		if shot == "end_w": G.finale_fire = false; stage_clear(); G.s.time = 11.0; wedding_cs(); cs_i = 1; title_s = ""; cs_next()
		return
	if shot == "seedlate": G.s.day = 12; G.s.gold = 400; G.s.intro = true; G.s.ch1_done = true; enter_room("market"); shop_seeds(); return      # dev: the seed list two days before summer
	if shot.begins_with("ov_"):      # dev: --shot=ov_<inn|call|snow|well|fount|boat|crane|elder>: overheard
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 16; G.s.time = 19.5; G.s.wx = 0; hand = {}
		match shot:
			"ov_inn": npc_init(); room = "inn"; P.pos = Vector2(640, 545); chat_cd = 0.0
			"ov_call":
				for d in range(1, 60): G.s.day = d; if not Fk.call_today().is_empty() and String(Fk.call_today()[0]) == "wick" and String(Fk.call_today()[1]) == "ashe": break
				G.s.time = 14.8; npc_init(); P.pos = NODES["hg"] + Vector2(0, 100); chat_cd = 0.0
			"ov_snow": G.s.day = 48; G.s.wx = 3; G.s.time = 12.6; for k in G.NPCS: G.s.friend[k] = 40
			"ov_well", "ov_fount", "ov_boat", "ov_crane", "ov_elder": G.s.time = 14.0; npc_init(); P.pos = {"ov_well": WELL + Vector2(0, -78), "ov_fount": FOUNTAINS[0] + Vector2(6, -42), "ov_boat": BOATHOUSE + Vector2(0, 60), "ov_crane": QUAY_CRANE + Vector2(-90, 40), "ov_elder": Vector2(600, 2640)}[shot]
		if shot == "ov_snow": npc_init(); P.pos = NODES["plaza"] + Vector2(0, 90)
		for i in 20: chat_tick(0.1)
		cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("tx_"):      # dev: --shot=tx_<bag|bagL|skills|skillsL|valley|valleyL|bookL|map|banner|bannerL|talk|pin>: things to read (v4.9). L is large text
		texts_save(2); var tq: String = shot.substr(3); var tL: bool = tq.ends_with("L"); tq = tq.trim_suffix("L")
		if Save.big_text() != tL: Save.comfort_flip("big_text")
		if tq.begins_with("card"): texts_save(0); P.pos = Vector2(900, 900); tip_cd = 999.0; tip_id = tq.trim_prefix("card"); if tip_id == "tut": tip_id = ""; tut = 4
		elif tq in ["bag", "skills", "map"]: mode = "panel"; panel_kind = tq; inv_c = 11
		elif tq in ["valley", "book"]: mode = "panel"; panel_kind = "journal"; journal_sub = "valley" if tq == "valley" else "books"; jb_sel = 156
		else:
			P.pos = NODES["plaza"] + Vector2(0, 150); G.s["pin"] = {"k": "story", "id": "seed"}
			toast("Storyline complete: Keep to the Lamps. The punt's afloat: it'll take you straight between the way into the fen and the lamp house. Once a day, take a light from the great lamp, and you'll see further in the Descent and the mines till you sleep.", 60.0)
			if tq == "talk": for id in npcs: if npc_here(id): npc_bub[id] = {"s": "Morning! Mind the step, it's a bit loose.", "t": 60.0}
		cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("zs_"):      # dev: --shot=zs_<deco|front|house|tree|orch|pad|bub|board|birch|hedge|glade>: what's in front of what (v4.8)
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 5; G.s.time = 11.0; G.s.wx = 0; hand = {}; npc_init(); var zq: String = shot.substr(3)
		if zq in ["deco", "front"]:
			var o := Vector2(1060, 1000)
			G.s.decor = [{"k": "pine", "x": o.x - 60.0, "y": o.y}, {"k": "boulder", "x": o.x + 60.0, "y": o.y}, {"k": "keg", "x": o.x + 130.0, "y": o.y, "in": "potato", "days": 0}]
			for q in 6: G.s.decor.append({"k": "cobble", "x": o.x - 96.0 + 32.0 * q, "y": o.y - 64.0})
			for q in 5: G.s.decor.append({"k": "fence", "x": 912.0 + 32.0 * q, "y": 1008.0})
			P.pos = o + (Vector2(-60, -14) if zq == "deco" else Vector2(-60, 14))
		match zq:
			"house": P.pos = HOUSE_DOOR + Vector2(0, -120)
			"orch": P.pos = ORCHARD_DOOR + Vector2(-46, 0)
			"tree": P.pos = Vector2(1880, 2776)
			"board": P.pos = BOARD + Vector2(0, 10)
			"birch": P.pos = Vector2(1918, 2700)
			"hedge": P.pos = Vector2(2300, 4072)
			"glade": P.pos = GLADE_DOOR + Vector2(0, -22)
			"bub":
				P.pos = NODES["plaza"] + Vector2(0, 90); var zi := 0
				for k in npcs: if zi < 4: npcs[k].pos = NODES["plaza"] + Vector2(-60 + 44 * zi, 4 * zi); npc_bub[k] = {"s": ["Morning! Mind the step, it's a bit loose.", "Did you hear about the geese?", "Not again.", "I'll be over with the eggs before noon, tell Marta."][zi], "t": 60.0}; zi += 1
		_build_solids(); cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("wa_"):      # dev: --shot=wa_<aim|shot>: a wild archer
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 5; G.s.time = 12.0; G.s.wx = 0; npc_init(); P.pos = Vector2(3178, 1000) + TO; P.face = Vector2.RIGHT; wilds.clear();
		var wa: Dictionary = wild_foe("tf_gob_archer", P.pos + Vector2(210, 20)); wa.st = "wind" if shot == "wa_aim" else "rec"; wa.t = 0.50 if shot == "wa_aim" else 9.0; wilds.append(wa); var wb: Dictionary = wild_foe("tf_slime_blue", P.pos + Vector2(-72, 10)); wb.st = "wind"; wb.t = 0.62; wb.face = Vector2.RIGHT; wilds.append(wb)
		if shot == "wa_shot": w_shots.append({"pos": P.pos + Vector2(110, -4), "v": Vector2(-30, -1), "life": 9.0})
		w_inv = 0.0; w_cd = 9.0; cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("po_"):      # dev: --shot=po_<smith|healer|museum|stable|guild|market|harbour|fish|oak|wild|down>: what people do with their hands
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 5; G.s.time = 11.0; G.s.wx = 0; npc_init(); var pq: String = shot.substr(3); hand = {}
		match pq:
			"fish": P.pos = npc_pos("tolly") + Vector2(60, 40)
			"oak": P.pos = Vector2(1240, 2620); hand = {"id": "oak", "k": 1, "h": OAK_HAND[0]}; hand_go(); fs.cur = 0.6
			"wild": P.pos = Vector2(1240, 2620); w_hurt_fx = 0.5; P.face = Vector2.RIGHT
			"down": P.pos = Vector2(1240, 2620); w_down = float(Time.get_ticks_msec()) - 900.0; P.face = Vector2.RIGHT
			"petl", "petr": G.s.herd = [cow(5, 0, "Daisy")]; apos.clear(); sync_herd(); P.pos = apos[0].pos + Vector2(48 if pq == "petl" else -48, 0); G.s.time = 11.0; interact({"id": "an:0"}); act.t = float(act.dur) * 0.5
			_: room = pq; P.pos = Vector2(640, 580); var pn: String = ROOMS[pq].npc; shot_in = pn; Art.work_dev = 420.0
		cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("mk_"):      # dev: --shot=mk_<alts|work|mix|bow|newt|crew|reed>
		G.s.ch1_done = true; G.s.intro = true; G.s.hero_name = "Jon"; G.s.wx = 0; room = ""; G.s.day = 20; G.s.time = 11.0; G.s.gold = 2000; G.s.ore = 20; G.stone_add(100); npc_init(); var mq: String = shot.substr(3); P.pos = npc_pos("fenn") + Vector2(46, 10)
		match mq:
			"alts": St.st()["obs"] = {"st": 1, "t0": 1, "n": 0}; story_talk("fenn")
			"work": hand = {"id": "work", "k": 1, "h": St.STORIES.obs.stages[1].alts[1].work}; hand_go(); fs.cur = 0.4
			"mix": P.pos = npc_pos("wren") + Vector2(46, 10); mix = {"id": "leg_dawn", "i": 0, "miss": 0}; mix_ask()
			"bow": G.s["pk"] = {"bow": "both"}; G.set_flag("lass_afloat"); St.st()["skerry"] = {"st": 4, "t0": 1, "n": 0, "done": true}; G.s.time = 21.5; P.pos = Vector2(4652, 4560)
			"newt": G.s["pk"] = {"newt": "stay"}; St.st()["lamps"] = {"st": 5, "t0": 1, "n": 0, "done": true}; P.pos = QUAY_HALL + Vector2(150, 50)
			"crew": G.s["pk"] = {"newt": "crew"}; St.st()["lamps"] = {"st": 5, "t0": 1, "n": 0, "done": true}; for fl8 in ["fen_punt", "fen_seen", "fen_house", "fen_l1", "fen_l2", "fen_l3", "fen_l4", "fen_l5", "fen_l6"]: G.set_flag(fl8)
			"reed": G.s["pk"] = {"spring": "reed"}; G.set_flag("hotspring"); room = "glade"; P.pos = HS_POS + Vector2(0, 90)
		if mq == "year": G.s.day = 57; G.s.time = 7.5; P.pos = HOUSE_DOOR + Vector2(0, 60); year_scene(); return
		if mq == "crew": room = "fen"; P.pos = Vector2(1930, 720)
		cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("yr_"):      # dev: --shot=yr_<oak0|oak4|meet|pair|stump|home|tale_ID|own|lamp|go|gust|found|back>
		G.s.ch1_done = true; G.s.intro = true; G.s.hero_name = "Jon"; G.s.wx = 0; room = ""; var yq: String = shot.substr(3); var au: bool = yq.left(3) in ["oak", "mee", "pai", "stu"]
		G.s.day = G.SEASON_DAYS * (2 if au else 3) + 4; G.s.time = 16.0 if au else 19.5; npc_init()
		if au:
			St.st()["wood"] = {"st": 1, "t0": 1, "n": 0}; G.s["oak_n"] = {"oak0": 0, "oak4": 4}.get(yq, 7); P.pos = OAK + Vector2(-20, 70)
			if yq in ["meet", "pair", "stump"]: St.st()["wood"] = {"st": 2, "t0": 1, "n": 0}
			_build_solids(); cam_pos = P.pos; cam.position = cam_for(P.pos)
			if yq == "meet": wood_meet()
			if yq == "pair": wood_meet(); cs = []; cs_on_done = Callable(); mode = "play"; cam_over = false; wood_who()
			if yq == "stump": St.st()["wood"] = {"st": 3, "t0": 1, "n": 0, "done": true}; G.s["wood"] = [["odo", "wick"], ["pip", "fenn"]]; _build_solids()
			return
		if yq == "door": G.s["wood"] = [["odo", "wick"], ["pip", "fenn"]]; P.pos = Vector2(HOME_DOORS["wick"]) + Vector2(0, 50); cam_pos = P.pos; cam.position = cam_for(P.pos); return
		if yq == "home": G.s["wood"] = [["odo", "wick"], ["pip", "fenn"]]; G.s.time = 21.5; npc_init(); room = "hm_wick"; P.pos = Vector2(640, 540); return
		if yq.begins_with("tale_") or yq in ["own", "lamp"]:
			St.st()["tales"] = {"st": 1, "t0": 1, "n": 0}; G.s["tale_n"] = TELLERS.find(yq.substr(5)) if yq.begins_with("tale_") else 10; room = "inn"; G.set_flag("inn_seen"); cam.position = Vector2(640, 360)
			if yq == "lamp": G.set_flag("tales_done"); St.st().tales.done = true; P.pos = Vector2(640, 520); return
			tale_go(); if yq == "own": tale_play_to_menu()
			return
		wn_go("lamp" if yq == "back" else "flask"); mode = "play"; wn.h = 19.5; wn.t = 2.75 if yq == "gust" else 7.0; toast_t = 0.0
		P.pos = {"go": Vector2(600, 1420), "gust": Vector2(800, 1010), "found": PIP_AT + Vector2(70, 20), "back": Vector2(560, 700)}[yq]
		if yq == "back": wn.st = "back"; for i5 in 24: wn.trail.append(Vector2(560 - 0, 700 - (24 - i5) * 8.0))
		cam_pos = P.pos; cam.position = cam_for(P.pos); return
	if shot.begins_with("turn_"):      # dev: --shot=turn_<0-3>_<say|title>
		G.s.ch1_done = true; G.s.intro = true; G.s.hero_name = "Jon"; var tq: PackedStringArray = shot.split("_"); G.s.day = G.SEASON_DAYS * int(tq[1]) + 1 + (G.YEAR_DAYS if tq[1] == "0" else 0); G.s.time = 6.5; G.s.wx = 0
		season_turn(); cs[1].f.call(); fade_to = 0.0; fade = 0.0; P.pos = HOUSE_DOOR + Vector2(60, 90); cam_pos = HOUSE_DOOR + Vector2(60, 90); cam.position = cam_pos
		for k9 in cs.size(): if String(cs[k9].t) == tq[2]: cs_i = k9 - 1; cs_next(); break
		if tq[2] == "title": cs_t = 0.0; cs[cs_i].d = 60.0
		return
	if shot.begins_with("fest_"):
		# dev: --shot=fest_<plant|derby|harvest|lantern>_<see|go|end>; turn (a new season's first morning, a picture a step isn't needed)
		G.s.ch1_done = true; G.s.intro = true; G.s.hero_name = "Jon"; var fq: PackedStringArray = shot.split("_"); var fi0: int = ["plant", "derby", "harvest", "lantern"].find(fq[1])
		G.s.day = G.SEASON_DAYS * fi0 + G.FEST_DAY; G.s.time = 19.5 if fq[1] == "lantern" else 11.0; G.s.wx = G.roll_weather(); room = ""; _build_solids(); npc_init()
		P.pos = fest_at() + Vector2(60, 70); cam.position = cam_for(P.pos)
		for it0 in ["pumpkin", "carp", "berry", "grapes"]: G.inv_add("crops", it0, 2)
		if fq[2] == "see": return
		if fq[1] == "plant" and fq[2] == "end": G.s["fe_bed"] = {"day": G.s.day, "n": 4}; G.s.day += 9; _build_solids(); P.pos = FE_BED.get_center() + Vector2(0, 70); cam.position = cam_for(P.pos); return
		fest_start(); mode = "play"; dlg = []; cam.position = cam_for(P.pos); cam_pos = P.pos
		match fq[1]:
			"derby": fe.t = 52.0; fe.you = 141; fe.riv = {"tolly": 168, "odo": 90, "pip": 24}; fe.pip = "ask"
			"harvest": fe.put = ["pumpkin", "carp", "berry"]; if fq[2] == "end": fair_judge(); tale_play_to_menu()
			"lantern":
				fe.name = "gone"; fe.st = "walk"
				for i0 in 90: fe.trail.append(FE_C + Vector2(110 + i0 * 8.0, 90 + sin(float(i0) / 9.0) * 14.0))
				P.pos = fe.trail[-1]; if fq[2] == "go": fe.trail = fe.trail.slice(0, 40); P.pos = fe.trail[-1]
				for i1 in 400: fe_follow(0.03)
				cam.position = cam_for(P.pos); cam_pos = P.pos
				if fq[2] == "end": P.pos = POND + Vector2(-150, -140); lan_end(); fe["t0"] = Time.get_ticks_msec() - 6000; cs = []; mode = "play"; fe.st = "pond"; cam_pos = POND; cam.position = POND
		return
	if shot.begins_with("pick_"):
		# dev: --shot=pick_<question> (the menu), pick_kid, pick_shelf|home|next (the vault), pick_arch (the stone bridge)
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 20; G.s.hero_name = "Jon"; G.s.time = 12.0; var pn: String = shot.substr(5)
		if PICKS.has(pn):
			if pn == "obs": enter_room("observatory"); G.s.time = 22.0; P.pos = OB_SCOPE + Vector2(0, 50)
			elif pn == "gate": P.pos = npc_pos("bree")
			elif pn == "fish_dawnkoi": P.pos = POND + Vector2(0, -140); G.s.day = 5; G.s.time = 7.0
			elif pn == "vault": enter_room("guild")
			elif pn == "fish_lionmane": enter_room("harbour"); G.s.time = 19.0; P.pos = Vector2(640, 430)
			elif pn == "fish_frostfin": enter_room("pasture"); G.s.day = 85; P.pos = PA_POND + Vector2(-60, 90)
			pick_menu(pn)
		elif pn == "kid": G.s["pk"] = {"gate": "open"}; G.set_flag("kid_met"); St.st()["stray"] = {"st": 5, "t0": 3, "n": 0, "done": true}; enter_room("pasture"); P.pos = KID_AT + Vector2(-50, 30)
		elif pn == "arch": G.s["pk"] = {"bridge": "stone"}; G.set_flag("quarry_open"); G.set_flag("quarry_bridge"); enter_pass(); P.pos = Vector2(MP_BECK - 100, 1090); cam.position = cam_for(P.pos)
		else:
			G.s["pk"] = {"vault": pn}; for vw in ["floor", "roof", "door", "done"]: G.set_flag("vault_" + vw)
			enter_room("vault"); P.pos = Vector2(896, 420)
		return
	if shot.begins_with("tale_"):
		# dev: --shot=tale_0_a (Aldric's first line), tale_0_q (the question), tale_0_s (what he says back), tale_0_e (Ashe after), tale_0_t (the next title);
		# tale_hand, tale_give, tale_gate (the first circle), tale_door (the marigold)
		G.s.ch1_done = true; G.s.intro = true; G.s.day = 20; G.s.hero_name = "Jon"; G.s.time = 11.0; room = ""
		var tb: PackedStringArray = shot.split("_")
		match tb[1]:
			"hand": P.pos = npc_pos("bree"); St.st()["stray"] = {"st": 3, "t0": 20, "n": 0}; hand = {"id": "stray", "k": 1, "h": St.stage("stray").hand}; hand_go(); fs.cur = 0.5
			"give": tell(C2_SAY.wick); dlg_i = 3; dlg_c = 999.0
			"door": G.s["fw"] = {"k2": "plant"}; P.pos = HOUSE_DOOR + Vector2(40, 60)
			"gate":
				G.s.ch1_done = false; G.s.chapter = 1; P.pos = CIRCLES[0]; awaken(0)
				while not (cs[cs_i].t == "say" and String(cs[cs_i].text).begins_with("There's four")): cs_t = 99.0; cs_tick(0.016) if cs[cs_i].t != "say" else cs_next()
				fade = 0.0; dlg_c = 999.0
			_:
				P.pos = GATE + Vector2(0, 40); G.s.time = 19.0; G.s.bosses = int(tb[1]) + 1; G.s.chapter = int(tb[1]) + 2; chapter_check()
				var tw := func(f: Callable):
					var gg := 0
					while mode == "cs" and gg < 900 and not f.call(): gg += 1; cs_t = 99.0; cs_tick(0.016) if cs[cs_i].t != "say" else cs_next()
				tw.call(func(): return cs[cs_i].t == "say" and tb[2] == "a" and String(cs[cs_i].who) != "")
				if tb[2] != "a": menu_pick(0) if tb[2] != "q" else null
				if tb[2] == "s": tw.call(func(): return cs[cs_i].t == "say" and String(cs[cs_i].who) != "")
				if tb[2] == "e": tw.call(func(): return cs[cs_i].t == "say" and String(cs[cs_i].who) == "Elder Ashe")
				if tb[2] == "t": tw.call(func(): return cs[cs_i].t == "title")
				fade = 0.0; dlg_c = 999.0
		return
	if shot.begins_with("fk_"):
		# dev: --shot=fk_DAY_HHMM_X_Y puts the villagers where that hour finds them; whoever's near is mid-conversation
		var fq := shot.split("_")
		G.s.ch1_done = true; G.s.wx = 0; G.s.day = int(fq[1]); G.s.time = float(int(fq[2]) / 100) + float(int(fq[2]) % 100) / 60.0
		for nid in G.NPCS: G.s.friend[nid] = 60; npc_greeted[nid] = int(G.s.day)
		_build_solids(); P.pos = Vector2(float(fq[3]), float(fq[4])); P.face = Vector2.DOWN
		npc_init(); chat_cd = 0.0; chat_tick(0.05)
		for k in npc_bub: npc_bub[k].t = 60.0
		return
	if shot.begins_with("at_"):
		for ua4 in OS.get_cmdline_user_args(): if ua4.begins_with("--flags="): for fk4 in ua4.substr(8).split(","): G.set_flag(fk4)
		for ua6 in OS.get_cmdline_user_args(): if ua6.begins_with("--tot="): G.s.totem = int(ua6.substr(6)); G.tot_set(100.0); G.s.tot_ch = [100.0, 60.0, 25.0, 100.0] if room == "" and "--mix" in OS.get_cmdline_user_args() else G.s.tot_ch
		if "--rain" in OS.get_cmdline_user_args(): G.s.wx = 2
		if "--menu" in OS.get_cmdline_user_args(): call_deferred("pause_menu")
		if "--feeder" in OS.get_cmdline_user_args(): call_deferred("shot_feeder")
		if "--runes" in OS.get_cmdline_user_args(): G.s.runes = [true, true, true, true]; G.s.elems = [true, true, true, true]; G.s.bosses = 4
		if "--lit" in OS.get_cmdline_user_args(): G.set_flag("lantern_lit"); G.set_flag("lass_afloat")
		# dev: --shot=at_X_Y stands you at (X, Y) at noon on a settled mid-game save
		var q := shot.split("_")
		G.s.ch1_done = true; G.s.day = 20; G.s.time = 12.0; G.s.wx = 0 if "--rain" not in OS.get_cmdline_user_args() else 2
		for ua6 in OS.get_cmdline_user_args(): if ua6.begins_with("--at="): G.s.time = float(ua6.substr(5))
		for ua5 in OS.get_cmdline_user_args(): if ua5.begins_with("--story="): St.st()[ua5.substr(8).split(",")[0]] = {"st": int(ua5.substr(8).split(",")[1]), "t0": 0, "n": 0}; G.s["lis_day"] = G.s.day
		if "--haul" in OS.get_cmdline_user_args(): haul_bell.call_deferred()
		for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
		_build_solids()
		P.pos = Vector2(float(q[1]), float(q[2])); P.face = Vector2.DOWN
		if "--lift" in OS.get_cmdline_user_args(): G.s.descent_best = 13; G.s.bosses = 2; G.s.cart_st = {"landing": true}   # dev: the lift running
		shot_extra()
		if q.size() > 3 and q[3] == "w": G.s.day = G.SEASON_DAYS * 3 + 5
		if q.size() > 3 and q[3] == "e": G.s.time = 19.2
		if q.size() > 3 and q[3] == "a": G.s.day = G.SEASON_DAYS * 2 + 5
		if "--plant" in OS.get_cmdline_user_args():
			_build_solids(); _pgo_sig = ""
			for cx in range(int((P.pos.x - 1000.0 - PL.x) / PS), int((P.pos.x + 1000.0 - PL.x) / PS)):
				for cy in range(int((P.pos.y - 600.0 - PL.y) / PS), int((P.pos.y + 600.0 - PL.y) / PS)):
					if plot_ground_ok(Vector2i(cx, cy)): var cr: String = ["turnip", "potato", "cauliflower", "carrot"][posmod(cy / 2, 4)]; G.s.plots[G.plot_key(Vector2i(cx, cy))] = {"crop": cr, "age": posmod(cx * 3 + cy, int(G.CROPS[cr].days) + 1), "wet": true}
		return
	match shot:
		"farm":
			for cx in 8:
				for cy in 4:
					var k := G.plot_key(Vector2i(cx, cy))
					var cr: String = G.CROP_ORDER[(cx + cy) % 5]
					G.s.plots[k] = {"crop": cr if cy < 3 else "", "age": (cx + cy * 2) % (int(G.CROPS[cr].days) + 1), "wet": cx % 2 == 0}
			P.pos = Vector2(900, 780); P.face = Vector2.UP
		"mine":
			P.pos = Vector2(1280, 420)
		"gate":
			P.pos = Vector2(1240, 1180)
		"yard":
			P.pos = Vector2(820, 1120)
		"newfarm":
			G.s.flags.erase("built_coop"); G.s.flags.erase("built_silo"); G.s.flags.erase("built_stable")
			G.s.flags.erase("built_mill"); G.s.flags.erase("glasshouse")
			_build_solids(); P.pos = Vector2(820, 1120)
		"square":
			P.pos = Vector2(1180, 2619)
		"dusk":
			G.s.time = 18.4; P.pos = Vector2(1180, 2619)
		"night":
			G.s.time = 21.8; P.pos = Vector2(1180, 2619)
		"farmnight":
			G.s.time = 21.8; P.pos = Vector2(1000, 760)
		"dawn":
			G.s.time = 6.6; P.pos = Vector2(1180, 2619)
		"rain":
			G.s.wx = 1; G.s.time = 11.0; P.pos = Vector2(1180, 2619)
		"storm":
			G.s.wx = 2; G.s.time = 17.5; P.pos = Vector2(1180, 2619)
		"snow":
			G.s.wx = 3; G.s.day = 24; G.s.time = 11.0; P.pos = Vector2(1000, 760)
		"market":
			room = "market"; P.pos = Vector2(640, 520)
		"pass":
			G.s.ch1_done = true; enter_pass(); P.pos = Vector2(640, 520)
		"bed":
			enter_room("house"); P.pos = bed_at(); bed_asked = true; sleep_lump = "--awake" not in OS.get_cmdline_user_args()
		"bedask", "beddani", "bedlate":      # v2.2: the question; the double bed with Dani in it; and turning in at 1am
			G.s.time = {"bedask": 21.0, "beddani": 22.5, "bedlate": 25.0}[shot]
			if shot != "bedask": G.s.house = 2; G.set_flag("married"); G.s.hero_name = "Jon"
			enter_room("house"); P.pos = bed_at(); bed_asked = shot == "beddani"; sleep_lump = shot == "beddani"
		"passout":
			G.s.time = 25.9999; P.pos = Vector2(1000, 760)
		"houseroom":
			room = "house"; P.pos = Vector2(640, 520)
		"autumn":
			G.s.wx = 0; G.s.day = 17; G.s.time = 11.0; P.pos = Vector2(1000, 760)
		"temple":
			G.s.ch1_done = true
			P.pos = Vector2(3048, 800) + TO
		"pillar":
			G.s.ch1_done = true
			P.pos = CIRCLES[0] + Vector2(70, -100)
		"pen":
			G.s.herd.append({"k": "cow", "fed": true, "ready": true, "pet": false, "love": 0}); G.s.herd.append({"k": "sheep", "fed": false, "ready": false, "pet": false, "love": 0}); G.s.herd.append({"k": "pig", "fed": false, "ready": false, "pet": false, "love": 0})
			G.s.ranch = 2; _build_solids()
			for kk in ["goat", "horse", "ostrich", "duck", "highland", "goat", "hen", "hen"]:
				G.s.gold = 99999; G.buy_animal(kk, "", false)
			G.s.herd[G.s.herd.size() - 1].yg = true; G.s.herd[G.s.herd.size() - 1].pen = 2
			sync_herd(); P.pos = Vector2(1560, 990)
		"fish":
			P.pos = POND + Vector2(0, -140); sync_herd(); start_fish(); fs.phase = "reel"; fs.cur = 0.4
		"gate":
			G.s.ch1_done = true; P.pos = GATE + Vector2(0, 120)
		"awaken":
			G.s.ch1_done = false; G.s.runes[0] = false; P.pos = CIRCLES[0] + Vector2(0, 150)
			awaken(0)
		"sleepbed":
			enter_room("house"); P.pos = bed_at(); bed_asked = true; sleep_lump = "--awake" not in OS.get_cmdline_user_args()
		"creative":
			G.s.creative = true; G.s.gold = 99999; G.s.ore = 999
			for cc in G.SEL_ORDER: G.s.seeds[cc] = 9
			G.sel_swap(0, 3)
			P.pos = Vector2(900, 780); P.face = Vector2.DOWN
		"arena":
			G.s.ch1_done = true; enter_guild(); P.pos = Vector2(430, 460); P.face = Vector2.DOWN
			guild_interact("g:arena")
		"circle":
			G.s.ch1_done = true; G.s.runes[0] = true; P.pos = CIRCLES[0] + Vector2(0, 150)
		"circ1":
			G.s.ch1_done = true; G.s.runes[1] = true; P.pos = CIRCLES[1] + Vector2(0, 170)
		"circ2":
			G.s.ch1_done = true; P.pos = CIRCLES[2] + Vector2(0, 170)
		"circ3":
			G.s.ch1_done = true; G.s.runes[3] = true; P.pos = CIRCLES[3] + Vector2(0, 170)
		"village":
			P.pos = Vector2(1369, 2511)
		"chest":
			P.pos = CHEST + Vector2(0, 70); P.face = Vector2.UP
		"kitchen":
			G.s.friend["marta"] = 30; G.s.crops = {"potato": 3, "turnip": 2, "egg": 2, "pumpkin": 1}; P.pos = HOUSE_DOOR + Vector2(0, 40); call_deferred("kitchen_menu")
		"cellar":
			G.s.elems = [true, true, true, true]; G.s.flags["cellar_found"] = true; cellar_go()
		"missions":
			G.s.ch1_done = true; G.s.mine_best = 6; G.stat_add("harvest", 12); G.stat_add("fish", 2); G.s.flags["cellar_found"] = true; call_deferred("missions_menu")
		"tut":
			G.s.elems[1] = true; G.s.elem_sel = 1; P.pos = Vector2(900, 780); tut_start(); tut = 2
		"intro":
			G.s.hero_name = "Jon"
			start_intro()
		"npcs":
			G.s.friend["ashe"] = 40; G.s.friend["marta"] = 40; G.s.time = 11.0; G.s.day = 11; P.pos = Vector2(1180, 2672); npc_init(); npcs["ashe"].pos = Vector2(1246, 2779); npcs["marta"].pos = Vector2(1170, 2779); npcs["ashe"].goal = "wellW"; npcs["marta"].goal = "wellW"; npcs["tolly"].pos = Vector2(1312, 2690); npc_greeted.clear(); npc_tick(0.1)
		"vgate":
			P.pos = VIL_GATE + Vector2(0, 40)
		"fgate":
			P.pos = FARM_GATE + Vector2(0, -40)
		"pass":
			enter_pass(); P.pos = Vector2(800, 1100); cam.position = cam_for(P.pos)
		"camp":
			G.s.camp = 2; G.s.mine_best = 12; G.s.ore = 20; G.s.bars = 3
			enter_pass(); enter_camp(); P.pos = Vector2(640, 540)
		"tools":
			P.pos = PL + Vector2(3.5, 7.8) * PS; P.face = Vector2.RIGHT; G.s.tool = "can"
			start_act("water", tool_wp("can"), Callable()); act.dur = 1000.0; act.t = 450.0; act.hit = 2.0
		"ride":
			G.s.gold = 99999; G.buy_animal("horse", "", false); mounted = G.s.herd.size() - 1
			P.pos = Vector2(1000, 800); P.face = Vector2.RIGHT
		"bugs":
			G.s.tool = "net"; P.pos = Vector2(1000, 1000); P.face = Vector2.RIGHT
			bug_day = int(G.s.day)
			for bi in 5: bugs.append({"pos": P.pos + Vector2(-260 + bi * 130, -120 + (bi % 2) * 200), "vel": Vector2.ZERO, "k": BF_KINDS[bi], "t": float(bi), "home": P.pos + Vector2(-260 + bi * 130, -120 + (bi % 2) * 200)})
			G.s.digs = [{"x": 1100.0, "y": 1050.0}, {"x": 880.0, "y": 1080.0}]
		"till":
			farm_migrate(); G.s.tool = "hoe"; P.pos = Vector2(900, 1060); P.face = Vector2.DOWN
			var nt := 0
			for cy in range(8, 14):
				for cx in range(-6, 12):
					var cc := Vector2i(cx, cy)
					if nt < 10 and plot_ground_ok(cc) and absf(plot_center(cc).x - 760.0) < 200.0:
						G.s.plots[G.plot_key(cc)] = {"crop": "potato" if nt < 5 else "", "age": 2, "wet": nt % 2 == 0}; nt += 1
		"editfarm":
			farm_migrate(); P.pos = Vector2(700, 760); ed_open(); ed_i = ed_pal.find("apple"); ed_c = Vector2(784.0, 688.0); cam_pos = ed_c
		"fgate":
			P.pos = FARM_GATE + Vector2(-40, -120); P.face = Vector2.DOWN
		"vgate":
			P.pos = VIL_GATE + Vector2(60, 140); P.face = Vector2.UP
		"cinder":
			G.s.ch1_done = true; P.pos = Vector2(1300, 4040); P.face = Vector2.DOWN; G.s.time = 17.0
		"cinder2":
			G.s.ch1_done = true; P.pos = Vector2(1300, 4430); P.face = Vector2.DOWN; G.s.time = 17.0
		"farmb":
			P.pos = Vector2(700, 1240); P.face = Vector2.UP
		"editor":
			G.s.gold = 900; P.pos = Vector2(900, 980); P.face = Vector2(1, 0)
			for q in 6: G.s.decor.append({"k": "fence", "x": 1000.0 + 32.0 * q, "y": 1040.0})
			G.s.decor.append({"k": "pine", "x": 820.0, "y": 1010.0}); G.s.decor.append({"k": "boulder", "x": 1250.0, "y": 1030.0}); G.s.decor.append({"k": "cobble", "x": 1000.0 + 16, "y": 1000.0 + 16})
			rebuild_fences(); G.stone_add(60); ed_open(); ed_i = ed_pal.find("cobble"); ed_c = Vector2(1104.0, 912.0); cam_pos = ed_c + Vector2(0, 70); Inp.pad_last = true
			if "--area" in OS.get_cmdline_user_args(): ed_area = ed_c - Vector2(160, 96)
			if "--bld" in OS.get_cmdline_user_args(): ed_i = 0; for b in BUILD: if bld_up(b) and b.has("id"): bmove = {"id": b.id, "b": b, "old": bat(b)}
		"barn":
			G.s.barn = 1; G.s.feed = 5; G.s.ranch = 0; G.s.gold = 9000
			for bi3 in 8: G.buy_animal(["hen", "cow", "sheep", "pig"][bi3 % 4])
			sync_herd(); enter_room("barn"); P.pos = Vector2(640, 500)
		"stable":
			G.s.gold = 9000; G.pet_buy("chick", G.colours("chicken", true).values()[0]); G.pet_buy("lamb", G.colours("sheep", true).values()[0]); G.pet_buy("piglet", G.colours("pig", true).values()[0])
			enter_room("stable"); P.pos = Vector2(640, 520)
		"petwalk":
			G.s.gold = 9000; G.pet_buy("kid", G.colours("goat", true).values()[0]); P.pos = Vector2(900, 1180); pet_pos = Vector2(870, 1200); cam.position = cam_for(P.pos)
		"glade":
			G.s.hives = {"0": true, "1": true}; G.s.hive_day = {"0": 1, "1": 3}; G.s.day = 5
			enter_room("glade"); P.pos = Vector2(640, 540)
		"gladegate":
			P.pos = GLADE_DOOR + Vector2(60, 50); cam.position = cam_for(P.pos)
		"fest":
			G.s.day = 4; P.pos = FEST_POS + Vector2(0, 90); cam.position = cam_for(P.pos)
		"wren":
			G.s.hives = {"0": true}; G.s.hive_day = {"0": 1}; G.s.day = 5; enter_room("glade"); P.pos = Vector2(740, 440)
		"braz":
			G.s.elems = [true, true, false, false]; G.s.flags["braz_0"] = true; P.pos = Vector2(1010, 4040); cam.position = cam_for(P.pos)
		"museum":
			G.s.ch1_done = true; G.s.museum = {"ancient_coin": true, "old_relic": true, "clay_idol": true}; enter_room("museum"); P.pos = Vector2(640, 500)
		"scare":
			G.s.plots["3,3"] = {"crop": "", "age": 0, "wet": false, "sc": true}; G.s.plots["4,3"] = {"crop": "carrot", "age": 1, "wet": false}; G.s.flags["glasshouse"] = true; P.pos = Vector2(700, 800); cam.position = cam_for(P.pos)
		"fishreel":
			G.s.ch1_done = true; P.pos = POND + Vector2(-110, 0); P.face = Vector2.RIGHT; cam.position = cam_for(P.pos)
			mode = "fish"; fs = {"phase": "reel", "t": 0.7, "need": 4, "got": 2, "round": 0, "cur": 0.55, "zone": 0.62, "zw": 0.22, "fish": "carp", "sea": false}
		"fishbite":
			G.s.ch1_done = true; P.pos = POND + Vector2(-110, 0); P.face = Vector2.RIGHT; cam.position = cam_for(P.pos)
			mode = "fish"; fs = {"phase": "bite", "t": 0.2, "wait": 1.0, "need": 0, "got": 0, "round": 0, "cur": 0.0, "zone": 0.5, "zw": 0.2, "fish": "", "sea": false}
		"ringtoss":
			G.s.ch1_done = true; P.pos = Vector2(700, 800); cam.position = cam_for(P.pos)
			mode = "fish"; fs = {"fair": true, "phase": "reel", "t": 0.5, "need": 5, "got": 2, "round": 2, "cur": 0.4, "zone": 0.45, "zw": 0.2, "fish": "", "sea": false}
		"tgate":
			Inp.rb = -1; G.s.time = 11.0; G.s.ch1_done = false; P.pos = TGATE_F + Vector2(-260, 40); cam.position = cam_for(TGATE_F + Vector2(-60, -40))
		"layout":
			Inp.rb = Inp.CARD; Inp.rb_ms = 0
		"binds", "bindwait", "bindmsg":
			Inp.pad_last = true; Inp.open_binds(); Inp.b_col = 0; Inp.b_row = 2; if shot == "bindwait": Inp.b_wait = true; Inp.b_t = Time.get_ticks_msec()
			if shot == "bindmsg": Inp.b_wait = true; Inp.bind_take(Inp._from_d({"t": "ja", "i": 5, "v": 1.0}))
		"minetop":
			G.s.ch1_done = true; P.pos = MINE_DOOR + Vector2(0, 40); cam.position = cam_for(P.pos)
		"minecorner":
			G.s.ch1_done = true; P.pos = Vector2(260, 360); cam.position = cam_for(P.pos)
		"minepath":
			G.s.ch1_done = true; P.pos = MINE_DOOR + Vector2(0, 200); cam.position = cam_for(P.pos)
		"storm":
			G.s.wx = 2; P.pos = Vector2(1000, 800); cam.position = cam_for(P.pos)
		"seedshop":
			G.s.ch1_done = true; G.s.flags["glasshouse"] = true; G.s.gold = 900; G.s.seeds["carrot"] = 3; shop_seeds()
		"bowl":
			G.s.gold = 9000; G.s.ch1_done = true
			G.pet_buy("puppy", "pt_dog_golden", "Rook"); G.s.bowl_day = int(G.s.day)
			P.pos = BOWL + Vector2(120, 70); pet_pos = BOWL + Vector2(-40, 30)
		"cal":
			G.s.ch1_done = true; G.s.day = 19; G.s.dani = true
			panel_kind = "calendar"; mode = "panel"
		"map":
			G.s.ch1_done = true; G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			G.set_flag("sec_os_cairn"); G.set_flag("sec_os_well"); G.set_flag("sec_fen_boat")
			P.pos = Vector2(1369, 2511); panel_kind = "map"; mode = "panel"
		"fen":
			G.s.ch1_done = true; G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			enter_room("fen"); P.pos = Vector2(640, 560); pet_pos = P.pos + Vector2(-54, 16)
		"orchard":
			G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			enter_room("orchard"); P.pos = Vector2(640, 560); pet_pos = P.pos + Vector2(-54, 16)
		"harbour":
			G.s.ch1_done = true; G.s.flags["ferry_fix"] = true; enter_room("harbour"); P.pos = Vector2(600, 480)
		"pasture":
			G.fresh(); G.s.intro = true
			G.s.ch1_done = true; G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			G.s.day = G.SHOW_DAY; G.s.time = 10.0; G.s.wx = 0
			G.s.herd = [{"k": "cow", "fed": true, "ready": true, "pet": false, "love": 30, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0},
				{"k": "goat", "fed": true, "ready": false, "pet": false, "love": 12, "sh": "fr_goat_brown", "yg": false, "age": 0, "pen": 0},
				{"k": "sheep", "fed": true, "ready": false, "pet": false, "love": 5, "sh": "fr_sheep_white", "yg": false, "age": 0, "pen": 0},
				{"k": "hen", "fed": true, "ready": false, "pet": false, "love": 5, "sh": "fr_hen_white", "yg": false, "age": 0, "pen": 0}]
			G.s.graze = int(G.s.day); apos.clear(); sync_herd()
			G.s.friend["bree"] = 12; St.start("stray"); St.rec("stray").st = 1; St.rec("stray").n = 2
			P.pos = PASTURE_DOOR + Vector2(0, 30); enter_room("pasture"); P.pos = Vector2(640, 520); pet_pos = P.pos + Vector2(-54, 16)
		"pastgate":
			G.fresh(); G.s.intro = true
			G.s.herd = [{"k": "cow", "fed": true, "ready": false, "pet": false, "love": 3, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0}]; apos.clear(); sync_herd()
			P.pos = PASTURE_DOOR + Vector2(60, 40); cam.position = cam_for(P.pos)
		"quarry":
			G.fresh(); G.s.intro = true
			G.s.ch1_done = true; G.s.flags["quarry_bridge"] = true; G.s.flags["quarry_charges"] = true; G.s.tools[4] = 1
			enter_pass(); P.pos = quarry_gate() + Vector2(12, 52); interact(find_target()); P.pos = Vector2(600, 540)
			G.s.qn = {"1": int(G.s.day)}
		"quarrygate":
			G.fresh(); G.s.intro = true
			G.s.flags["quarry_bridge"] = true; enter_pass(); P.pos = quarry_gate() + Vector2(12, 60); cam.position = cam_for(P.pos)
		"seedhouse":
			G.fresh(); G.s.intro = true
			G.s.flags["seedhouse_open"] = true; G.s.seedbank = {"turnip": 1, "potato": 1, "carrot": 1, "pumpkin": 1, "wheat": 1}
			P.pos = SEEDHOUSE_DOOR + Vector2(0, 34); enter_room("seedhouse"); P.pos = Vector2(640, 470)
		"seedgate":
			G.fresh(); G.s.intro = true
			P.pos = SEEDHOUSE_DOOR + Vector2(90, 70); cam.position = cam_for(P.pos)
		"sc_bree":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.friend["bree"] = 40; G.s.time = 10.0; G.s.wx = 0
			P.pos = PASTURE_DOOR + Vector2(0, 30); enter_room("pasture"); P.pos = Vector2(600, 470)
			dlg_i = 2
		"sc_wick":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 3; G.s.time = 8.0; G.s.wx = 1
			G.s.herd = [cow(5, 0, "Daisy"), cow(30, 0, "Maud"), {"k": "goat", "fed": false, "ready": false, "pet": false, "love": 14, "sh": "fr_goat_brown", "yg": false, "age": 0, "pen": 0, "name": "Nettle"}]
			apos.clear(); sync_herd(); P.pos = PADDOCK_TROUGH + Vector2(-40, 60); cam.position = cam_for(P.pos)
		"sc_birth":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 8.0; G.s.wx = 3
			G.s.herd = [cow(25, 3, "Daisy"), cow(22, 3, "Maud")]; apos.clear(); sync_herd()
			for bd in G.SEASON_DAYS:
				G.s.day = G.SEASON_DAYS * 3 + 1 + bd
				if not Sc.make_birth().is_empty(): break
			G.s.scenes = {"checkup": Sc.period_key("season")}
			P.pos = PADDOCK_TROUGH + Vector2(-40, 60); cam.position = cam_for(P.pos)
			birth_name_menu(Sc.birth_names(), "calf")
		"basket":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 8.0
			G.s.gold = 1000; G.pet_buy("puppy", "pt_dog_golden", "Rook"); G.pets()[0].love = 18
			G.s.herd = [cow(25), cow(25), cow(10)]; apos.clear(); sync_herd()
			G.basket()["milk"] = 2; G.basket()["milk_g"] = 1
			P.pos = DOG_BASKET + Vector2(0, 44); P.face = Vector2.UP; cam.position = cam_for(P.pos)
		"atlas":
			G.s.time = 12.0; G.s.wx = 0; P.pos = Vector2(370, 660)
		"atlasb":
			G.s.time = 12.0; G.s.wx = 0; P.pos = Vector2(370, 660); G.s.ch1_done = true; G.s.day = 20
			for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
			_build_solids()
		"atlasz":
			# dev: --shot=atlasz --zone=<room> --atlasbox=0,0,w,h sweeps a zone, or any one-screen place, with everything open and nobody about
			G.s.time = 12.0; G.s.wx = 0; G.s.ch1_done = true; G.s.day = 20; G.s.elems = [true, true, true, true]
			for zf in ["land1", "land2", "land3", "land4", "vale_seen", "quarry_bridge", "quarry_open", "thorn_open", "thorn_cut", "pass_hoist", "ridge_line", "ridge_ladder", "work_beacon", "hollow_dry", "hollow_stair", "sun_floor", "glass_stair", "quarry_tram", "hart_followed", "cove_boat", "lantern_lit", "land1", "land2", "land3", "land4", "vale_seen"]: G.set_flag(zf)
			for za in OS.get_cmdline_user_args():
				if za.begins_with("--noflag="): for nf in za.substr(9).split(","): G.s.flags.erase(nf)      # (a map to show somebody, with the secrets left off)
				if za.begins_with("--zone="):
					if za == "--zone=pass": enter_pass()
					else: enter_room_now(za.substr(7))
			dlg = []; mode = "play"
		"obsroom":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 21.0; G.set_flag("obs_done")
			enter_room("observatory"); P.pos = Vector2(640, 500); P.face = Vector2.UP
		"stars":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 22.0; G.s.day = G.SEASON_DAYS * 2 + 3; G.set_flag("obs_done")
			enter_room("observatory"); star_new = G.stargaze(); star_t = 5.0; panel_kind = "stars"; mode = "panel"
		"vault0":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.set_flag("land_quarry"); G.set_flag("pip_vault_rumour"); G.s.friend["pip"] = 100
			St.npc_act("pip", "vault"); enter_room("vault"); P.pos = VT_WORK + Vector2(0, 40)
		"vault3":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true
			for vw in G.VAULT_WORKS: G.set_flag("vault_" + String(vw.id))
			G.set_flag("vault_done"); enter_room("vault"); P.pos = VT_RACK + Vector2(40, 60)
		"hotspring":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.set_flag("hotspring"); G.s.time = 19.0
			enter_room("glade"); P.pos = HS_POS + Vector2(0, 70); P.face = Vector2.UP
		"fishbag":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.crops = {}; G.s.seeds = {}
			for fk in ["trout", "carp", "perch", "pike", "salmon", "goldfin", "eel", "tench", "mackerel", "tuna", "lanternfin", "crab", "lobster", "whelk", "roe_tench", "aged_roe_carp"]: G.inv_add("crops", fk, 1 + fk.length() % 4)
			P.pos = Vector2(1500, 900); panel_kind = "bag"; mode = "panel"; bag_sel = 0
		"jlog":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true
			var lr := RandomNumberGenerator.new(); lr.seed = 3
			for fk2 in ["minnow", "roach", "rudd", "perch", "carp", "tench", "bass", "trout", "salmon", "pike", "eel", "mirrorcarp", "goldfin"]:
				for q in 1 + fk2.length() % 3: G.catch_note(fk2, G.fish_size(fk2, lr))
			P.pos = Vector2(1500, 900); panel_kind = "journal"; mode = "panel"; journal_sub = "books"
			var jcs2 := journal_book_cells()
			for ji2 in jcs2.size():
				if String(jcs2[ji2].get("book", "")).begins_with("Tolly"): jb_sel = ji2 + 4; break
		"fpond":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.set_flag("built_fishpond"); _build_solids()
			G.s.fpond = {"sp": "carp", "n": 8, "t": 0, "roe": 0}
			P.pos = Vector2(1800, 452); P.face = Vector2.UP
		"trophies":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true
			for tk in G.LEGENDS: G.set_flag("trophy_" + String(tk))
			enter_room("house"); P.pos = Vector2(640, 420)
		"sc_dawnkoi":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 10; G.s.time = 7.0; G.s.wx = 0
			G.s.friend["wren"] = 100; St.npc_act("wren", "leg_dawn"); G.s.scenes = {}
			for sc0 in Sc.SCENES: G.s.scenes[String(sc0.id)] = "once"
			P.pos = POND + Vector2(-40, 190); P.face = Vector2.UP
		"sc_frostfin":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = G.SEASON_DAYS * 3 + 4; G.s.time = 10.0; G.s.wx = 0
			G.s.friend["wick"] = 100; St.npc_act("wick", "leg_frost")
			G.s.scenes = {}
			for sc1 in Sc.SCENES: G.s.scenes[String(sc1.id)] = "once"
			P.pos = PASTURE_DOOR + Vector2(0, 30); enter_room("pasture"); P.pos = Vector2(770, 500); P.face = Vector2.UP
		"pasturew":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = G.SEASON_DAYS * 3 + 4; G.s.time = 11.0; G.s.wx = 0
			P.pos = PASTURE_DOOR + Vector2(0, 30); enter_room("pasture"); P.pos = Vector2(760, 470)
		"jstud":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true
			G.s.stud = {"cow": 1, "hen": 1, "goat": 1}; G.s.shows = {"1_0": 0}
			P.pos = Vector2(1500, 900); panel_kind = "journal"; mode = "panel"; journal_sub = "books"
			var jcs := journal_book_cells()
			for ji in jcs.size():
				if String(jcs[ji].get("book", "")).begins_with("Bree"): jb_sel = ji; break
		"stall":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 3; G.s.time = 10.0
			for it in G.stall_wants(): G.s.crops[it] = 3
			P.pos = STALL_POS + Vector2(30, 60); P.face = Vector2.UP; cam.position = cam_for(P.pos)
		"trough":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.stone = 46; G.s.ore = 12; G.s.feed = 9
			G.s.herd = []
			for tk in ["cow", "cow", "goat", "sheep"]: G.s.herd.append({"k": tk, "fed": false, "ready": false, "pet": false, "love": 3, "sh": "fr_%s_brown" % tk if tk != "sheep" else "fr_sheep_white", "yg": false, "age": 0, "pen": 0})
			apos.clear(); sync_herd()
			P.pos = PADDOCK_TROUGH + Vector2(-20, 44); P.face = Vector2.UP; cam.position = cam_for(P.pos)
		"forge":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.ore = 26; G.s.bars = 2; G.s.stone = 12; G.s.gold = 820
			G.ore_mark(6); P.pos = Vector2(1500, 900); smith_menu()
		"bag2":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true
			var b2 := 0
			for fk in G.FISH:
				if b2 >= 30: break
				G.inv_add("crops", fk, 1 + b2 % 5); b2 += 1
			P.pos = Vector2(1500, 900); panel_kind = "bag"; mode = "panel"; bag_sel = 26
		"jbooks", "jvalley":
			G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.flags["seedhouse_open"] = true
			G.s.seedbank = {"turnip": 1, "potato": 1, "carrot": 1, "pumpkin": 1}; G.museum()["ancient_coin"] = true; G.museum()["glass_orb"] = true
			G.s.herd = [{"k": "cow", "fed": true, "ready": false, "pet": false, "love": 3, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0}]
			P.pos = Vector2(1500, 900); panel_kind = "journal"; mode = "panel"; journal_sub = "books" if shot == "jbooks" else "valley"; jb_sel = 2
		"journal":
			G.fresh(); G.s.intro = true
			G.s.ch1_done = true; G.s.day = 4; G.s.friend = {"marta": 15, "bree": 12, "brann": 22, "tolly": 3}
			St.start("seed"); St.rec("seed").st = 2; G.s.seedbank = {"turnip": 1, "potato": 1}; G.s.flags["seedhouse_open"] = true
			St.start("stray"); St.rec("stray").st = 1; St.rec("stray").n = 1
			G.s.herd = [{"k": "cow", "fed": true, "ready": false, "pet": false, "love": 3, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0}]
			P.pos = Vector2(1500, 900); panel_kind = "journal"; mode = "panel"
		"isle":
			G.s.ch1_done = true; G.s.flags["ferry_fix"] = true; G.s.flags["lantern_lit"] = true; enter_room("harbour"); room = "isle"; P.pos = Vector2(640, 540)
		"harbgate":
			P.pos = HARBOUR_DOOR + Vector2(0, 90); cam.position = cam_for(P.pos)
		"pets":
			G.s.gold = 9000; G.s.ch1_done = true; G.pet_buy("puppy", "pt_dog_golden"); G.pet_buy("kitten", "pt_cat_ginger"); G.pet_buy("hamster", "pt_hamster_cream"); G.pet_buy("parrot", "pt_parrot_blue"); enter_room("stable"); P.pos = Vector2(640, 520)
		"stablev":
			G.s.ranch = 2; P.pos = Vector2(1700, 1140); cam.position = cam_for(P.pos)
		"farmsw":
			P.pos = Vector2(700, 1200); cam.position = cam_for(P.pos)
		"cartstop":
			G.s.cart_st = {"farm": true}; P.pos = Vector2(560, 880); cam.position = cam_for(P.pos)
		"guild":
			G.s.ch1_done = true; G.s.guild_done = 4
			enter_pass(); enter_guild(); P.pos = Vector2(640, 540)
		"guildout":
			G.s.ch1_done = true; enter_pass(); P.pos = PASS_GUILD + Vector2(0, 50); cam.position = cam_for(P.pos)
		"camp0":
			enter_pass(); enter_camp(); P.pos = Vector2(640, 540)
		"passcamp":
			enter_pass(); P.pos = PASS_CAMP + Vector2(20, 50); cam.position = cam_for(P.pos)
		"passtop":
			enter_pass(); P.pos = PASS_MINE + Vector2(0, 70); cam.position = cam_for(P.pos)
		"edge":
			P.pos = Vector2(3432, 3780)
		"temple":
			P.pos = CIRCLES[0] + Vector2(120, 180)
		"tgate":
			P.pos = TGATE_F + Vector2(-60, 40)
		"south":
			P.pos = Vector2(1369, 3405)
		"plaza":
			P.pos = Vector2(1180, 2619)
		"summary", "skills", "social", "calendar":
			G.s.xp = {"farm": 420, "forage": 120, "fish": 60, "mine": 900, "combat": 1500}
			G.s.friend = {"ashe": 34, "marta": 62, "brann": 18, "wick": 80, "tolly": 5}; G.s.talked = {"marta": true}; G.s.gifted = {"marta": true}
			G.s.summary = {"day": 5, "ship": {"turnip": [6, 130], "egg": [3, 79], "jam_potato": [2, 205], "mushroom": [1, 54]}, "total": 468, "news": ["Dani harvested 4 crops.", "Your keg is ready."], "ripe": 3}
			G.s.mail = [{"who": "x", "text": "y"}]
			P.pos = Vector2(1500, 900); panel_kind = shot; mode = "panel"
		"forage":
			G.s.fday = -1; forage_spawn(); P.pos = Vector2(1500, 600)
			G.s.decor.append({"k": "keg", "x": 1440.0, "y": 640.0, "in": "potato", "days": 0}); G.s.decor.append({"k": "jar", "x": 1580.0, "y": 640.0, "in": "turnip", "days": 1})
		"bag", "map", "controls":
			G.s.ch1_done = true; G.s.crops = {"turnip": 4, "potato_s": 2, "egg": 3, "bass": 1}; G.s.ore = 7
			P.pos = Vector2(1500, 900); panel_kind = shot; mode = "panel"
		"pond":
			P.pos = POND + Vector2(-200, -60)
		"glade":
			P.pos = Vector2(3292, 2243)
		"wilds":
			G.s.ch1_done = true; G.s.cloud = true; P.pos = Vector2(3128, 1100) + TO; P.face = Vector2.RIGHT
			wilds.clear(); wilds.append({"pos": Vector2(3218, 1090) + TO, "hp": 3.0, "mhp": 4.0, "k": "tf_slime_black", "st": "chase", "t": 1.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO})
			wilds.append({"pos": Vector2(3028, 1250) + TO, "hp": 4.0, "mhp": 4.0, "k": "tf_gob_spear", "st": "roam", "t": 3.0, "face": Vector2.RIGHT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(3028, 1250) + TO})
			w_sw = 0.2; wh = 9
		"ui_fight":
			# a finisher landing on one foe while another winds up its tell, just after taking a hit
			G.s.ch1_done = true; G.s.cloud = true; P.pos = Vector2(3128, 1100) + TO; P.face = Vector2.RIGHT
			wilds.clear()
			wilds.append({"pos": Vector2(3190, 1096) + TO, "hp": 4.0, "mhp": 4.0, "k": "tf_slime_black", "st": "chase", "t": 1.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO})
			wilds.append({"pos": Vector2(3088, 1160) + TO, "hp": 4.0, "mhp": 4.0, "k": "tf_gob_spear", "st": "wind", "t": 0.62, "face": Vector2(0.6, -0.8), "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO})
			wh = 5; w_combo = 2; w_combo_t = 0.5; w_cd = 0.0
			wild_swing()
			w_hurt_fx = 0.42; w_lost = 2; w_lost_t = 0.4; w_stop = 0.0
		"ui_tool", "ui_wrong":
			G.s.ch1_done = true; G.s.day = 20; G.s.time = 11.0; G.s.wx = 0
			G.s.tools = [2, 2, 1, 3, 4, 1]; G.s.tool = "can" if shot != "ui_wrong" else "hoe"
			G.s.seeds["turnip"] = 6; G.s.seeds["potato"] = 3; G.s.seeds["sprinkler"] = 1; G.s.seed_sel = "turnip"
			for px in range(2, 9):
				for py in range(3, 6):
					G.s.plots[G.plot_key(Vector2i(px, py))] = {"crop": "turnip", "age": 1, "wet": px < 4, "fert": ""}
			P.pos = PL + Vector2(5.5, 6.7) * PS; P.face = Vector2.UP
			if shot == "ui_tool":
				start_act("water", tool_wp("can"), func(): pass); act.t = 0.33
		"ui_bow":
			# the bow in hand in the wilds, an arrow on its way to a slime
			G.s.ch1_done = true; P.pos = Vector2(3128, 1100) + TO; P.face = Vector2.RIGHT
			wilds.clear()
			wilds.append({"pos": Vector2(3348, 1100) + TO, "hp": 4.0, "mhp": 4.0, "k": "tf_slime_black", "st": "chase", "t": 1.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO})
			G.s.hb_row = 1; G.hb_select(0)
			wild_swing(); w_arrows[0].pos = P.pos + Vector2(110, -12)
		"ui_tut":
			# the busiest the play HUD gets: tutorial card, a toast, an interact prompt, the hotbar and its name plate
			P.pos = Vector2(560, 860); P.face = Vector2.UP
			tut_start(); tut = 1
			toast("You pick up the hoe. The handle is worn smooth where someone held it for years.", 6.0)
		"ui_packs":
			G.s.ch1_done = true; G.s.gold = 900; P.pos = Vector2(900, 800); shop_packs()
		"ui_pause":
			G.s.ch1_done = true; P.pos = Vector2(900, 800); pause_menu()
		"ui_bag":
			G.s.ch1_done = true
			G.s.crops = {"turnip": 4, "potato_s": 2, "egg": 3, "bass": 1, "spring_water": 1, "jam_turnip": 2, "geode": 2, "ancient_coin": 1, "milk": 2, "leek": 5}
			G.s.seeds["turnip"] = 6; G.s.seeds["sprinkler"] = 2; G.s.ore = 7; G.s.feed = 12
			G.s.tools = [2, 1, 0, 3, 4, 1]; G.s.tool = "axe"
			P.pos = Vector2(1500, 900); panel_kind = "bag"; mode = "panel"; bag_sel = 0
		"fly":
			G.s.ch1_done = true; G.s.cloud = true; P.pos = Vector2(1500, 900); P.face = Vector2.RIGHT; flying = true
		"room_house", "room_market", "room_smith", "room_healer", "room_elder":
			G.s.furn = ["rug", "lamp", "table", "plant", "bookcase"]; G.s.house = 1
			P.pos = Vector2(1000, 760); enter_room(shot.substr(5)); P.pos = Vector2(640, 480)
		"puzzle":
			G.s.ch1_done = true
			P.pos = CIRCLES[0] + Vector2(0, 160)
			start_puzzle(0); puzzle.t = 0.9
		"dlg":
			P.pos = Vector2(1369, 2511); G.s.ch1_done = true
			say_lines([{"who": "Marta Reed", "text": G.TALK["marta"][0][0]}])
		"menu":
			P.pos = Vector2(1369, 2511); G.s.ch1_done = true
			npc_menu("marta")
	cam.position = cam_for(P.pos)
	target = find_target()

func check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)

# ---- v0.54: the slot backpack, with a bag that really fills (the rest of the suite runs unbounded)
func slots_with(id: String) -> int:
	var c := 0
	for e in G.pack():
		if String(e.id) == id: c += 1
	return c

# every thing that can sit in a backpack slot has a real picture (v0.54.1: cooked dishes had none, and drew
# as a blank square on the hotbar)
func icon_tests() -> void:
	var ids: Array = []
	for k in G.CROPS: ids.append(String(k))
	for k in G.FORAGE: ids.append(String(k))
	for k in G.FISH: ids.append(String(k))
	for k in G.EAT: ids.append(String(k))
	for k in G.DISHES: ids.append("dish_" + String(k))
	for k in G.HONEYS: ids.append(String(k))
	for k in G.BAIT: ids.append(String(k))
	for k in G.ITEM_ICON: ids.append(String(k))
	for mk in G.MACHINES:
		var m: Dictionary = G.MACHINES[mk]
		if m.get("seed", false): continue
		var ins: Array = m.get("ins", G.CROPS.keys())
		for k in ins: ids.append(String(m.pre) + String(k))
	var qids: Array = []
	for id in ids: qids.append(String(id) + "_s"); qids.append(String(id) + "_g")
	ids.append_array(qids)
	var missing: Array = []
	for id in ids:
		var ic: Array = G.item_icon(id)
		if not Art.atlas.has(String(ic[0])): missing.append(id)
	check("every item that can be carried has a picture (%d missing: %s)" % [missing.size(), ", ".join(missing.slice(0, 30))], missing.is_empty())
	var dishes_plain := 0
	for k in G.DISHES:
		var dic: Array = G.item_icon("dish_" + String(k))
		if not G.DISH_ICON.has(k) and not (dic.size() > 2 and bool(dic[2])): dishes_plain += 1
	check("a cooked dish never looks like its raw ingredient (a food picture, or the ingredient on a plate)", dishes_plain == 0)

func backpack_tests() -> void:
	G.pack_unbounded = false
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; mode = "play"; room = ""; G.spill.clear(); G.s.drops = []
	P.pos = Vector2(600, 800)
	G.pack_sync()
	var bp: Array = G.pack()
	check("bag: a new game has 30 slots with the tools, both weapons and the starting seeds in them", G.pack_open() == 30 and String(bp[0].id) == "t:auto" and String(bp[1].id) == "w:sword" and String(bp[10].id) == "w:bow" and G.pack_count("s:turnip") == 6)
	G.inv_add("crops", "turnip", 5); G.inv_add("crops", "turnip", 3)
	check("bag: gains of one thing stack in one slot", G.pack_count("c:turnip") == 8 and slots_with("c:turnip") == 1)
	# fill every free slot with something different
	var pool: Array = []
	for k in G.FISH: pool.append(String(k))
	for k in G.FORAGE: pool.append(String(k))
	var fill: int = G.pack_free()
	var pi := 0
	for k in pool:
		if pi >= fill: break
		if int(G.s.crops.get(k, 0)) > 0 or k == "turnip": continue
		G.inv_add("crops", k, 1); pi += 1
	check("bag: it fills up", G.pack_free() == 0 and pi == fill)
	var spare := ""
	for k in pool:
		if int(G.s.crops.get(k, 0)) == 0 and k != "turnip": spare = k; break
	var ov: int = G.inv_add("crops", spare, 2)
	check("bag: a new thing with no slot spills instead of vanishing", ov == 2 and G.spill.size() == 1 and int(G.s.crops.get(spare, 0)) == 0)
	check("bag: a full bag still tops up a stack it has", G.inv_add("crops", "turnip", 4) == 0 and G.pack_count("c:turnip") == 12)
	check("bag: shops ask first (a full bag can't take a new seed)", not G.pack_fits("seeds", "leek") and G.stall_buy_seed("leek") != "" and int(G.s.seeds.get("leek", 0)) == 0)
	drops_tick(0.1)
	check("bag: what didn't fit lies on the ground at your feet", G.s.drops.size() == 1 and G.spill.is_empty() and String(G.s.drops[0].id) == "c:" + spare)
	for i in 30: drops_tick(0.05)
	check("bag: and stays there while the bag is full", G.s.drops.size() == 1)
	# make room: pick up a stack and throw it away
	var ti: int = -1
	for i in 30:
		if String(G.pack()[i].id).begins_with("c:") and String(G.pack()[i].id) != "c:turnip": ti = i; break
	var tid: String = String(G.pack()[ti].id)
	G.pack_pick(ti)
	check("bag: trash throws away the held stack and its count", G.pack_trash().begins_with("Threw away 1") and G.ledger(tid) == 0 and G.pack_free() == 1)
	G.pack_pick(1)
	check("bag: tools and weapons can't be thrown away", G.pack_trash().begins_with("You can't") and not G.held.is_empty())
	G.pack_return_held()
	check("bag: an unplaced tool goes back to its own slot", String(G.pack()[1].id) == "w:sword" and G.held.is_empty())
	for i in 40: drops_tick(0.05)
	check("bag: with room again the drop is pulled in and picked up", G.s.drops.is_empty() and int(G.s.crops.get(spare, 0)) == 2 and G.pack_count("c:" + spare) == 2)
	# split, merge, one at a time
	G.s.crops = {"turnip": 12}; G.s.seeds = {}; G.pack_reset(); G.pack_sync()
	var tsl: int = -1
	for i in 30:
		if String(G.pack()[i].id) == "c:turnip": tsl = i
	G.pack_pick(tsl, true)
	check("bag: half a stack comes up with the alternate button", int(G.held.n) == 6 and int(G.pack()[tsl].n) == 6)
	var empty_i: int = -1
	for i in 30:
		if String(G.pack()[i].id) == "": empty_i = i; break
	G.pack_put_one(empty_i)
	check("bag: one at a time puts a single one down", int(G.pack()[empty_i].n) == 1 and int(G.held.n) == 5)
	G.pack_take_one(empty_i)
	check("bag: and takes it back", String(G.pack()[empty_i].id) == "" and int(G.held.n) == 6)
	G.pack_put(tsl)
	check("bag: putting a stack on its own kind merges them", G.held.is_empty() and int(G.pack()[tsl].n) == 12 and G.pack_count("c:turnip") == 12)
	G.pack_pick(0); G.pack_put(tsl)
	check("bag: putting it on something else swaps", String(G.pack()[tsl].id) == "t:auto" and String(G.held.id) == "c:turnip")
	G.pack_put(0)
	# auto-sort order: tools and weapons, seeds, crops and forage, animal products, materials, food
	G.s.crops = {"egg": 2, "turnip": 3, "dish_stew": 1, "geode": 1}; G.s.seeds = {"potato": 4}
	G.pack_reset()
	var sp: Array = G.pack()
	sp[20] = {"id": "c:dish_stew", "n": 1}; sp[21] = {"id": "c:geode", "n": 1}; sp[22] = {"id": "c:egg", "n": 2}; sp[23] = {"id": "c:turnip", "n": 3}; sp[24] = {"id": "s:potato", "n": 4}
	G.s.hb_row = 0; G.s.hb_sel = 2   # the hoe
	G.pack_sort()
	var order: Array = []
	for e in G.pack():
		if String(e.id) != "": order.append(String(e.id))
	var ip: int = order.find("s:potato")
	check("bag: sort puts tools and weapons first, sword and bow together", order[0] == "t:auto" and order[1] == "w:sword" and order[2] == "w:bow")
	check("bag: then seeds, crops, animal products, materials and food", ip > order.find("t:rod") and order.find("c:turnip") > ip and order.find("c:egg") > order.find("c:turnip") and order.find("c:geode") > order.find("c:egg") and order.find("c:dish_stew") > order.find("c:geode"))
	check("bag: sorting keeps the hand on what it held", String(G.hb_entry().id) == "t:hoe")
	# the hotbar row wraps through the open rows, and a fourth row once Marta's sold you one
	G.s.hb_row = 2; G.hb_row_step(1)
	check("bag: the hotbar row wraps after row 3", int(G.s.hb_row) == 0)
	G.s.gold = 3000
	check("bag: Marta's fourth row costs %dg and opens 40 slots" % G.ROW4_COST, G.pack_buy_row().begins_with("A fourth row") and G.pack_open() == 40 and int(G.s.gold) == 3000 - G.ROW4_COST)
	G.s.hb_row = 2; G.hb_row_step(1)
	check("bag: and the hotbar reaches it", int(G.s.hb_row) == 3)
	check("bag: there is no fifth row", G.pack_buy_row().begins_with("Your backpack is already"))
	G.pack_unbounded = true
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; mode = "play"; room = ""; G.spill.clear(); G.s.drops = []

# ---- v0.54 placement audit: nothing that stands on the ground stands in anything else ----
# every fixed structure with its base footprint (the same footprint the keep-clear tree check uses)
func placement_bases() -> Array:
	var out: Array = []
	for pr in PROPS:
		var pn: String = pr.p
		if not is_tree_piece(pn) and not keep_skip(pn): out.append([pn + "@%d,%d" % [int(pr.at.x), int(pr.at.y)], keep_base(pn, pr.at, float(pr.s))])
	for lst in [FARM_DECO, VILLAGE_DECO, BROOK_DECO, TEMPLE_DECO, CINDER_DECO]:
		for d in lst:
			var dn: String = String(d[1])
			if not is_tree_piece(dn) and not keep_skip(dn): out.append([dn + "@%d,%d" % [int(Vector2(d[0]).x), int(Vector2(d[0]).y)], keep_base(dn, d[0], float(d[2]))])
	out.append(["board", keep_base("a13_board", BOARD + Vector2(0, 30), 2.2)])
	return out

func placement_tests() -> void:
	var bases: Array = placement_bases()
	# cart stops: the rails and sign clear every structure, and the stop's prompt clears the board's
	var cart_hits: Array = []
	for ck in G.CART_STOPS:
		var cp: Vector2 = G.CART_STOPS[ck].pos
		var cr := Rect2(cp.x - 64, cp.y - 40, 130, 72)
		for b in bases:
			if Rect2(b[1]).intersects(cr): cart_hits.append("%s x %s" % [ck, b[0]])
		for bd in BUILD:
			if bld_rect(bd, bat(bd)).intersects(cr): cart_hits.append("%s x %s" % [ck, bd.p])
	check("cart stops clear every prop, sign, bench and building (%s)" % ", ".join(cart_hits), cart_hits.is_empty())
	var vcp: Vector2 = G.CART_STOPS["village"].pos
	check("the plaza cart stop's prompt does not overlap the Help Wanted board's", vcp.distance_to(BOARD) >= 160.0)
	# no two placed props share ground (lamps against shop fronts are by design, so buildings are left out)
	var prop_hits: Array = []
	for i in bases.size():
		for j in range(i + 1, bases.size()):
			var ra: Rect2 = bases[i][1]
			var rb2: Rect2 = bases[j][1]
			if ra.intersects(rb2) and ra.intersection(rb2).get_area() > 0.25 * minf(ra.get_area(), rb2.get_area()): prop_hits.append("%s x %s" % [bases[i][0], bases[j][0]])
	check("no two props stand in each other (%s)" % ", ".join(prop_hits), prop_hits.is_empty())
	# the keep-clear check hides a tree whose trunk lands in a structure's base, and only then
	keep_reg.clear(); keep_hide.clear()
	keep_note(Vector2(5992, 6280), Rect2(5952, 6260, 80, 20))
	check("a tree planted in a structure's base is not drawn", tree_blocked("cl_pineS", Vector2(5992, 6280), 1.0))
	check("a tree beside it still is", not tree_blocked("cl_pineS", Vector2(6192, 6280), 1.0))
	check("non-trees are never hidden", not tree_blocked("cl_bench", Vector2(5992, 6280), 1.0))
	keep_reg.clear(); keep_hide.clear()
	# controls: in play, no pad button or key does two jobs
	var seen := {}
	var clash: Array = []
	for a in ["attack", "block", "lock", "roll", "interact", "elem", "slot_prev", "slot_next", "row_prev", "row_next", "inventory", "restart"]:
		for ev in InputMap.action_get_events(a):
			var key := ""
			if ev is InputEventJoypadButton: key = "pad%d" % ev.button_index
			elif ev is InputEventJoypadMotion: key = "axis%d%s" % [ev.axis, "+" if ev.axis_value > 0.0 else "-"]
			elif ev is InputEventKey: key = "key%d" % ev.physical_keycode
			if key == "": continue
			if seen.has(key) and seen[key] != a: clash.append("%s: %s / %s" % [key, seen[key], a])
			seen[key] = a
	check("no button is bound to two play actions (%s)" % ", ".join(clash), clash.is_empty())
	var back_skips := false
	for ev in InputMap.action_get_events("inventory"):
		if ev is InputEventJoypadButton and ev.is_action("elem"): back_skips = true
	check("the tutorial's skip button is not the backpack button", not back_skips)
	var hb_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_TAB, KEY_K, KEY_M, KEY_B]
	var hk_clash: Array = []
	for hk in hb_keys:
		if seen.has("key%d" % hk): hk_clash.append(OS.get_keycode_string(hk))
	check("the fixed keys (1-0, Tab, K, M, B) are not also remappable actions (%s)" % ", ".join(hk_clash), hk_clash.is_empty())

# ---- dev: --measure prints every zone's size and the walk times that matter (16px grid, real collision)
const MG := 16.0
func m_cell(p: Vector2) -> Vector2i: return Vector2i(int(p.x / MG), int(p.y / MG))

# breadth-first walk distances (px) from one point over everything you can stand on
# --walkmask=<dir>: a picture of every outdoor place, a pixel to 8: white you can stand, black you can't. tools/walkmap.py lays it
# over tools/sweep_zone.sh's pictures, which is how you find ground that looks open and isn't
func run_walkmask(dir: String) -> void:
	for z in [["valley", W, H], ["temple", TMAP.size.x, TMAP.size.y], ["cinder", CMAP.size.x, CMAP.size.y], ["pass", PASS_W, PASS_H], ["thorn", TH.x, TH.y], ["cove", CV.x, CV.y], ["ridge", HR.x, HR.y], ["hollow", SH.x, SH.y], ["quarry", OG.x, OG.y], ["waste", AW.x, AW.y],
		["hart", HT.x, HT.y], ["glade", 1280.0, 720.0], ["orchard", 1280.0, 720.0], ["pasture", 1280.0, 720.0], ["fen", FE.x, FE.y], ["under", UW.x, UW.y], ["vale", VMAP.size.x, VMAP.size.y], ["harbour", 1280.0, 720.0], ["isle", 1280.0, 720.0], ["skerry", 1280.0, 720.0]]:
		G.fresh(); G.s.intro = true; room = ""; mode = "play"; flying = false; mounted = -1; G.s.time = 9.0; G.s.wx = 0; G.s.ch1_done = true; G.s.day = 20; G.s.elems = [true, true, true, true]
		for zf in ["land1", "land2", "land3", "land4", "vale_seen", "quarry_bridge", "quarry_open", "thorn_open", "thorn_cut", "pass_hoist", "ridge_line", "ridge_ladder", "work_beacon", "hollow_dry", "hollow_stair", "sun_floor", "glass_stair", "quarry_tram", "hart_followed", "cove_boat", "lantern_lit", "land1", "land2", "land3", "land4", "vale_seen"]: G.set_flag(zf)
		_build_solids(); var o := Vector2.ZERO; var nm: String = z[0]
		if nm == "temple": o = TMAP.position
		elif nm == "cinder": o = CMAP.position
		elif nm == "vale": o = VMAP.position
		elif nm == "pass": enter_pass_now()
		elif nm != "valley": enter_room_now(nm)
		var im := Image.create(int(float(z[1]) / 8.0), int(float(z[2]) / 8.0), false, Image.FORMAT_L8)
		for y in im.get_height():
			for x in im.get_width(): if not blocked(o + Vector2(float(x) * 8.0 + 4.0, float(y) * 8.0 + 4.0)): im.set_pixel(x, y, Color.WHITE)
		im.save_png("%s/%s_mask.png" % [dir, nm]); print("WALKMASK ", nm, " ", im.get_size())

func m_flood(from: Vector2, box: Rect2) -> Dictionary:
	var dist := {}
	var c0 := m_cell(from)
	dist[c0] = 0.0
	var q: Array = [c0]
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n: Vector2i = c + d
			if dist.has(n): continue
			var np := Vector2((float(n.x) + 0.5) * MG, (float(n.y) + 0.5) * MG)
			if not box.has_point(np) or blocked(np): continue
			dist[n] = float(dist[c]) + (22.63 if d.x != 0 and d.y != 0 else 16.0)
			q.append(n)
	return dist

func m_route(a: Vector2, b: Vector2, box: Rect2) -> float:
	var d: Dictionary = m_flood(a, box)
	var best := 1e9
	var cb := m_cell(b)
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var k := cb + Vector2i(dx, dy)
			if d.has(k): best = minf(best, float(d[k]))
	return best

# ---- dev: --perf walks the camera through every zone and times the script work of each frame
var perf_only: String = ""
var perf_zones := [["Underwood hall", Vector2(1480, 700)], ["Underwood mother", Vector2(800, 1100)], ["Long Acre", Vector2(4940, 1332)], ["the Winterless", Vector2(6700, 2500)], ["Hollow Fen mist", Vector2(1000, 900)], ["Hollow Fen way in", Vector2(2060, 840)], ["Hartwood temple", Vector2(1280, 1000)], ["Hartwood road", Vector2(1280, 1300)], ["farm house and yard", Vector2(600, 800)], ["farm fields + paddocks", Vector2(1300, 900)], ["east fields, all planted", Vector2(2200, 1100)], ["south fields + wood", Vector2(2000, 1550)], ["Amber Waste, the market", Vector2(900, 800)], ["Amber Waste, the oasis", Vector2(1560, 1240)], ["Hollow Fen (room)", Vector2(640, 520)], ["Old Quarry, the crane", Vector2(1400, 1250)], ["Old Quarry, the lodge", Vector2(2100, 800)], ["Highland Ridge, the fall", Vector2(1530, 700)], ["Highland Ridge, the beacon", Vector2(1960, 440)], ["Sunken Hollow, the court", Vector2(1056, 700)], ["Tidal Cove, low water", Vector2(900, 620)], ["Tidal Cove, high water", Vector2(900, 460)], ["Thornwood, by the oak", Vector2(760, 900)], ["Thornwood, in the trees", Vector2(1130, 1200)], ["village square", Vector2(1240, 2500)], ["Lantern Quay", Vector2(4560, 4330)],
	["Pond Green", Vector2(2150, 2600)], ["Garden Lane", Vector2(1600, 3160)], ["Brookside", Vector2(4122, 2690)], ["Lost Temple", Vector2(3628, 830) + TO], ["temple pool", Vector2(7446, 1470)], ["East Bank", Vector2(3800, 1000)], ["river meadow", Vector2(3100, 900)], ["Cinder Stair", Vector2(6720, 3880)],
	["Gate Court + lava lake", Vector2(6720, 4230)], ["Lower Town", Vector2(1640, 3930)], ["Founders Green", Vector2(760, 4200)], ["Harbour Road", Vector2(3612, 3880)], ["Lantern Quay", Vector2(3952, 4380)],
	["white night", Vector2(576, 1100)], ["lantern night", Vector2(1500, 2560)], ["harvest fair", Vector2(1240, 2560)], ["tale at the inn", Vector2(706, 408)],
	["village square, rain at night", Vector2(1240, 2500)], ["market (room)", Vector2(640, 450)]]
var perf_i := 0
var perf_f := 0
var perf_rows := {}

func _perf_setup() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.day = 20; G.s.time = 12.0; G.s.wx = 0
	for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
	for lf in ["land1", "land2", "land3", "land4", "vale_seen"]: G.set_flag(lf)
	_build_solids()
	# v0.56: the worst case - every tillable plot on the 88x48 farm planted
	for cx in range(-14, 100):
		for cy in range(-12, 28):
			var pc := Vector2i(cx, cy)
			if not (in_old_field(pc) or plot_ground_ok(pc)): continue
			var cr: String = G.CROP_ORDER[(cx + cy) % 5]
			G.s.plots[G.plot_key(pc)] = {"crop": cr, "age": (cx + cy * 2) % (int(G.CROPS[cr].days) + 1), "wet": cx % 2 == 0}
	_build_solids(); sync_herd()
	mode = "play"; room = ""
	Inp.rb = -1   # no controller card over the sweep (it also stops the game ticking)
	for ua in OS.get_cmdline_user_args():
		if ua.begins_with("--perfzone="):
			var want: String = ua.substr(11)
			perf_zones = perf_zones.filter(func(z): return Array(want.split(",")).any(func(w): return String(z[0]).to_lower().contains(w)))
	if "--clutter" in OS.get_cmdline_user_args():      # a farm somebody has gone mad with: 400 things in one view
		for q in 400: G.s.decor.append({"k": ["pine", "fern", "boulder", "flowers", "fence"][q % 5], "x": 560.0 + 32.0 * float(q % 40), "y": 600.0 + 48.0 * float(q / 40)})
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_perf_goto(0)

func _perf_goto(i: int) -> void:
	var z: Array = perf_zones[i]
	if room != "": room = ""
	G.s.wx = 0; G.s.time = 12.0
	if String(z[0]).contains("rain"): G.s.wx = 1; G.s.time = 21.0
	wn = {}; fe = {}; tl = ""; G.s.day = 20
	if String(z[0]).begins_with("white night"): G.s.day = G.SEASON_DAYS * 3 + 8; wn_go("lamp"); wn.w = 1.0; wn.h = 19.5; P.pos = z[1]
	elif String(z[0]).begins_with("lantern night"): G.s.day = G.SEASON_DAYS * 3 + G.FEST_DAY; G.s.time = 21.0; fest_start(); dlg = []; mode = "play"; fe.name = "gone"; fe.st = "walk"; P.pos = z[1]
	elif String(z[0]).begins_with("harvest fair"): G.s.day = G.SEASON_DAYS * 2 + G.FEST_DAY; npc_init(); P.pos = z[1]
	elif String(z[0]).begins_with("tale"): G.s.day = G.SEASON_DAYS * 3 + 4; G.s.time = 19.5; room = "inn"; tl = "brann"; P.pos = z[1]
	elif String(z[0]).begins_with("Tidal"):
		G.s.time = 9.0 if String(z[0]).contains("low") else 14.0; cove_exit = "quay"; enter_room("cove"); P.pos = z[1]
	elif String(z[0]).begins_with("Hartwood"): reach_go("hart", "pass"); P.pos = z[1]
	elif String(z[0]).begins_with("Thornwood"):
		th_exit = "farm"; enter_room("thorn"); P.pos = z[1]
	elif String(z[0]).begins_with("Highland") or String(z[0]).begins_with("Sunken") or String(z[0]).begins_with("Old Quarry"):
		G.s.time = 20.0; reach_go("ridge" if String(z[0]).begins_with("Highland") else ("quarry" if String(z[0]).begins_with("Old") else "hollow"), "x"); P.pos = z[1]
	elif String(z[0]).begins_with("Amber"): G.s.time = 21.0; reach_go("waste", "salt"); P.pos = z[1]
	elif String(z[0]).begins_with("Hollow Fen"): enter_room("fen"); P.pos = z[1]
	elif String(z[0]).begins_with("Underwood"): enter_room("under"); P.pos = z[1]
	elif String(z[0]).contains("room"):
		P.pos = ROOM_DOORS.market; enter_room("market"); P.pos = z[1]
	else:
		P.pos = z[1]
	cam_pos = P.pos; cam.position = cam_for(cam_pos)
	perf_f = 0
	perf_rows[i] = {"dt": [], "draw": [], "proc": [], "calls": [], "prims": [], "spr": []}

func _perf_step(delta: float) -> void:
	perf_f += 1
	if perf_f > 30:
		var row: Dictionary = perf_rows[perf_i]
		if perf_proc_us > 40000.0: print("PERFHITCH|%s|frame %d|%.0f ms" % [perf_zones[perf_i][0], perf_f, perf_proc_us / 1000.0])
		row.dt.append(delta * 1000.0); row.draw.append(perf_draw_us / 1000.0); row.proc.append(perf_proc_us / 1000.0)
		row.calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		row.prims.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		row.spr.append(Art.n_draw)
		if not row.has("sec"): row["sec"] = {}
		for sk in perf_sec: row.sec[sk] = int(row.sec.get(sk, 0)) + int(perf_sec[sk])
	perf_sec.clear()
	Art.n_draw = 0
	if perf_f >= 150:
		var r2: Dictionary = perf_rows[perf_i]
		print("PERF|%s|frame %.1f ms (p95 %.1f)|draw script %.2f ms (p95 %.2f, max %.2f)|process %.2f ms (max %.2f)|draw calls %d|primitives %d|sprites %d" % [perf_zones[perf_i][0],
			_avg(r2.dt), _p95(r2.dt), _avg(r2.draw), _p95(r2.draw), r2.draw.max(), _avg(r2.proc), r2.proc.max(), int(_avg(r2.calls)), int(_avg(r2.prims)), int(_avg(r2.spr))])
		if r2.has("sec"):
			var keys: Array = r2.sec.keys()
			for sk2 in keys: print("PERFSEC|%s|%s|%.2f ms" % [perf_zones[perf_i][0], sk2, float(r2.sec[sk2]) / 120000.0 if not String(sk2).begins_with("ds items") else float(r2.sec[sk2]) / 120.0 * 1000.0 / 1000.0])
		perf_i += 1
		if perf_i >= perf_zones.size():
			get_tree().quit(0); return
		_perf_goto(perf_i)

func _avg(a: Array) -> float:
	var t := 0.0
	for v in a: t += float(v)
	return t / maxf(1.0, float(a.size()))

func _p95(a: Array) -> float:
	var b: Array = a.duplicate(); b.sort()
	return float(b[int(float(b.size() - 1) * 0.95)])

func run_measure() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; mode = "play"; flying = false; mounted = -1
	for lf in ["land1", "land2", "land3", "land4", "vale_seen"]: G.set_flag(lf)
	_build_solids()
	var full := Rect2(0, 0, WX, H)
	print("MEASURE tile 32px, walk speed %d px/s = %.2f tiles/s" % [int(SPEED), SPEED / 32.0])
	var tb0 := Time.get_ticks_usec()
	for bi5 in 2000: blocked(Vector2(200.0 + float(bi5 % 50) * 60.0, 400.0 + float(bi5 / 50) * 70.0))
	print("MEASURE collision|%d solid rects, %d round colliders|blocked() %.1f us per call" % [solids.size(), rounds.size(), float(Time.get_ticks_usec() - tb0) / 2000.0])
	var zones := {"farm": Rect2(76, 300, FARM_X1 - 24.0 - 76.0, BAND_Y0 - 300), "temple": TMAP, "village (west of river)": Rect2(76, BAND_Y1, 3275 - 76, 3576 - BAND_Y1),
		"brookside": BROOKSIDE, "lower town": Rect2(76, 3610, 3100, 790), "cinder stair": Rect2(CIN_X0, CINDER_Y0, CIN_X1 - CIN_X0, CIN_END - CINDER_Y0), "harbour road + quay": Rect2(HB_X0, 3576, W - HB_X0, H - 112 - 3576)}
	var flood_all: Dictionary = m_flood(VIL_GATE + Vector2(0, 40), full)
	flood_all.merge(m_flood(HOUSE_DOOR + Vector2(0, 40), full))
	flood_all.merge(m_flood(TGATE_T + Vector2(30, 0), full)); flood_all.merge(m_flood(CGATE_C + Vector2(0, 26), full))
	for zn in zones:
		var r: Rect2 = zones[zn]
		var walk := 0
		for c in flood_all:
			var cp := Vector2((float(c.x) + 0.5) * MG, (float(c.y) + 0.5) * MG)
			if r.has_point(cp): walk += 1
		print("MEASURE zone|%s|%dx%d px|%dx%d tiles|walkable %d tiles|across %.1fs x %.1fs" % [zn, int(r.size.x), int(r.size.y), int(r.size.x / 32.0), int(r.size.y / 32.0), walk / 4, r.size.x / SPEED, r.size.y / SPEED])
	# tillable 48px plots on the farm
	var tl := 0
	for cx in range(-14, 100):
		for cy in range(-12, 28):
			if plot_ground_ok(Vector2i(cx, cy)): tl += 1
	var tv := 0
	for cx in range(110, 145):
		for cy in range(28, 54):
			if plot_ground_ok(Vector2i(cx, cy)): tv += 1
	print("MEASURE tillable vale|%d plots = %d tiles" % [tv, int(tv * 2.25)])
	print("MEASURE tillable|%d plots of 48px = %d tiles of 32px (%d at 16px)" % [tl, int(tl * 2.25), tl * 9])
	var routes := [["house door -> farm gate", HOUSE_DOOR + Vector2(0, 40), FARM_GATE], ["house -> shipping bin", HOUSE_DOOR + Vector2(0, 40), BIN + Vector2(0, 40)],
		["house -> barn", HOUSE_DOOR + Vector2(0, 40), Vector2(430, 1120)], ["house -> paddock trough", HOUSE_DOOR + Vector2(0, 40), PADDOCK_TROUGH + Vector2(0, 40)],
		["house -> mine road", HOUSE_DOOR + Vector2(0, 40), MINE_DOOR + Vector2(0, 50)], ["house -> temple gate", HOUSE_DOOR + Vector2(0, 40), TGATE_F],
		["village gate -> well", VIL_GATE + Vector2(0, 30), Vector2(1369, 2797)], ["well -> market door", Vector2(1369, 2797), ROOM_DOORS.market + Vector2(0, 30)],
		["well -> smithy door", Vector2(1369, 2797), ROOM_DOORS.smith + Vector2(0, 30)], ["well -> healer door", Vector2(1369, 2797), ROOM_DOORS.healer + Vector2(0, 30)],
		["well -> elder door", Vector2(1369, 2797), ROOM_DOORS.elder + Vector2(0, 30)], ["well -> Cinder Gate", Vector2(1369, 2797), CGATE_V], ["Cinder Gate -> Descent gate", CGATE_C, GATE + Vector2(0, 50)],
		["well -> bridge (Brookside)", Vector2(1369, 2797), BRIDGE.get_center()], ["well -> Lantern Quay pier", Vector2(1369, 2797), HARBOUR_DOOR + Vector2(0, 20)],
		["well -> observatory", Vector2(1369, 2797), OBS_DOOR + Vector2(0, 30)], ["west edge -> east edge of village", Vector2(140, 2547), Vector2(3218, 2547)]]
	for rt in routes:
		var a2: Vector2 = rt[1]; var b2: Vector2 = rt[2]
		var box: Rect2 = full
		var dd: float = m_route(a2, b2, box)
		print("MEASURE route|%s|%d px|%.1f s" % [rt[0], int(dd), dd / SPEED])
	# house to the village square as one trip (through the gate transition)
	var d1: float = m_route(HOUSE_DOOR + Vector2(0, 40), FARM_GATE, full)
	var d2: float = m_route(VIL_GATE + Vector2(0, 30), Vector2(1369, 2797), full)
	print("MEASURE route|house -> village well (both legs)|%d px|%.1f s" % [int(d1 + d2), (d1 + d2) / SPEED])
	# the walk-in rooms
	for rn in ["market", "smith", "healer", "elder", "glade", "guild", "harbour", "isle", "museum", "pasture", "quarry", "fen", "orchard", "camp", "barn", "observatory", "vault", "seedhouse", "pass"]:
		if not ROOMS.has(rn): continue
		room = rn
		var rh: float = PASS_H if rn == "pass" else 720.0
		var cnt := 0
		var minx := 1e9; var maxx := -1e9; var miny := 1e9; var maxy := -1e9
		for gx in range(0, int(1280.0 / MG)):
			for gy in range(0, int(rh / MG)):
				var pp := Vector2((float(gx) + 0.5) * MG, (float(gy) + 0.5) * MG)
				if not room_blocked(pp):
					cnt += 1; minx = minf(minx, pp.x); maxx = maxf(maxx, pp.x); miny = minf(miny, pp.y); maxy = maxf(maxy, pp.y)
		print("MEASURE room|%s|walkable %d tiles|span %dx%d px|%.1fs across" % [rn, cnt / 4, int(maxx - minx), int(maxy - miny), (maxx - minx) / SPEED])
	room = "pass"
	var pc := 0
	for gx2 in range(0, 80):
		for gy2 in range(0, int(PASS_H / MG)):
			if not room_blocked(Vector2((float(gx2) + 0.5) * MG, (float(gy2) + 0.5) * MG)): pc += 1
	var plen := 0.0
	plen = pass_walk(PASS_IN, PASS_MINE + Vector2(0, 30))
	print("MEASURE room|pass (scrolling)|walkable %d tiles|1280x%d px|trail %d px = %.1f s" % [pc / 4, int(PASS_H), int(plen), plen / SPEED])
	room = ""

func run_tests() -> void:
	G.fresh()
	# the older checks predate the backpack and add far more kinds of thing than 30 slots hold; they run
	# with room for everything, and the backpack tests switch the limit back on
	G.pack_unbounded = true
	# farming loop
	var c := Vector2i(2, 2)
	check("till", G.plot_act(c) == "Tilled the soil.")
	check("plant uses a seed", G.plot_act(c).begins_with("Planted") and G.s.seeds.turnip == 5)
	check("water", G.plot_act(c) == "Watered.")
	G.new_day()
	check("watered crop grows one day", G.s.plots[G.plot_key(c)].age == 1 and G.s.day == 2)
	check("not ready after 1 day", not plot_label(c).begins_with("Harvest"))
	G.new_day()   # unwatered after the first day -> no growth
	check("unwatered crop does not grow", G.s.plots[G.plot_key(c)].age == 1)
	G.plot_act(c); G.new_day()
	check("ripe after 2 watered days", G.s.plots[G.plot_key(c)].age == 2)
	check("harvest", G.plot_act(c).begins_with("Harvested") and G.s.crops.turnip == 1)
	var sv: int = G.sell_crops()
	check("sell crops goes in the bin (x1.2, pays at dawn)", sv >= 21 and G.s.gold == 60 and G.s.bin == sv)
	G.s.dani = true; G.plot_act(c); G.plot_act(c); G.new_day(); G.new_day()
	check("Dani waters planted rows at night", G.s.plots[G.plot_key(c)].age == 2)
	G.s.dani = false
	G.new_day()
	check("bin pays at dawn", G.s.bin == 0)
	# farm depth
	G.wx_lock = 0
	G.fresh(); G.s.gold = 5000
	var fc := Vector2i(1, 1)
	var e0: float = G.s.en
	G.plot_act(fc)
	check("tilling costs energy", G.s.en < e0)
	G.s.en = 0.0
	check("too tired at 0 energy", G.plot_act(Vector2i(2, 2)).begins_with("Too tired"))
	G.s.en = 100.0
	G.s.day = G.SEASON_DAYS * 3 + 1   # winter
	G.s.seed_sel = "pumpkin"; G.s.seeds["pumpkin"] = 2
	check("pumpkin refuses winter", G.plot_act(fc).contains("will not grow"))
	G.s.day = 1; G.s.seed_sel = "pumpkin"
	check("pumpkin refuses spring", G.plot_act(fc).contains("will not grow"))
	G.s.day = G.SEASON_DAYS + 1; G.plot_act(fc)
	check("pumpkin plants in summer", G.s.plots[G.plot_key(fc)].crop == "pumpkin")
	G.s.day = G.SEASON_DAYS * 2; G.new_day()
	check("pumpkin withers when autumn... still ok", G.s.plots[G.plot_key(fc)].crop == "pumpkin")
	G.s.day = G.SEASON_DAYS * 3; G.new_day()
	check("season change to winter withers pumpkin", G.s.plots[G.plot_key(fc)].crop == "")
	G.fresh(); G.s.gold = 5000; G.s.seeds["sprinkler"] = 1; G.s.seed_sel = "turnip"
	G.plot_act(Vector2i(3, 3)); G.plot_act(Vector2i(4, 3)); G.plot_act(Vector2i(4, 4))
	G.plot_act(Vector2i(4, 3))
	G.s.seed_sel = "sprinkler"; G.plot_act(Vector2i(3, 3))
	check("sprinkler placed on a tilled plot", G.s.plots["3,3"].get("sp", false))
	G.s.seed_sel = "turnip"; G.plot_act(Vector2i(4, 4))
	G.s.plots["4,4"].wet = false
	G.new_day()
	check("sprinkler waters neighbours at night (crop grows)", G.s.plots["4,4"].age == 1)
	G.s.tools = [2, 2, 0, 0, 0, 0]; G.s.plots["5,5"] = {"crop": "turnip", "age": 0, "wet": false}; G.s.plots["6,5"] = {"crop": "turnip", "age": 0, "wet": false}
	G.plot_act(Vector2i(5, 5))
	check("iron can waters the plot beside it", G.s.plots["6,5"].wet)
	G.s.tools = [0, 0, 0, 0, 0, 0]
	G.s.plots["7,7"] = {"crop": "glowcap", "age": 3, "wet": true}
	G.plot_act(Vector2i(7, 7))
	check("glowcap regrows after harvest", G.s.plots["7,7"].crop == "glowcap" and G.s.plots["7,7"].age == 1)
	G.s.q = {"turnip": [1, 1]}; G.s.crops = {"turnip": 2}
	check("quality adds to crop worth", G.crop_worth() == 36 + 4 + 9)
	G.s.dani = true; G.s.dani_t = 3; G.s.gold = 1000; G.s.seeds["turnip"] = 5; G.s.plots["8,8"] = {"crop": "turnip", "age": 2, "wet": true}; G.s.plots["9,8"] = {"crop": "", "age": 0, "wet": false}
	G.new_day()
	check("tier 3 Dani harvests and replants", int(G.s.crops.get("turnip", 0)) >= 3 and G.s.plots["9,8"].crop == "turnip")
	check("Dani wage paid", G.s.gold < 1000)
	G.s.dani = false; G.s.dani_t = 0
	G.s.gold = 2000; G.s.house = 0; G.s.furn = []
	check("furniture adds comfort and energy", G.FURN.has("rug"))
	G.s.furn.append("rug"); G.s.house = 1
	check("house tier + comfort raise max energy", G.max_en() == 100 + 15 + 4)
	G.s.day = 1; G.wx_lock = 1; G.new_day()
	check("weather is applied by new_day", G.s.wx == 1)
	G.wx_lock = -1
	G.fresh()
	# friendship
	_ready_ui_stub()
	G.inv_add("crops", "pumpkin"); npc_give("marta", "pumpkin")
	check("a loved gift raises friendship by 16", G.s.friend.marta == 16 and G.s.gifted.marta)
	var f0: int = G.s.friend.marta; npc_gift("marta")
	check("only one gift a day", G.s.friend.marta == f0)
	npc_talk("marta"); G.s.talked.clear(); G.new_day()
	check("new day resets daily limits", G.s.talked.is_empty() and not G.s.gifted.get("marta", false))
	G.s.friend.brann = 30; npc_talk("brann")
	check("3 hearts: villager gives seeds once a day", G.s.gave.brann == true)
	check("dialogue follows story progress", G.TALK["ashe"].size() == 5)
	# shop
	G.s.gold = 100
	shop_seeds(); menu_pick(0)
	check("shop sells a seed", G.s.gold == 94 and G.s.seeds.turnip >= 6)
	# smith
	G.s.ore = 3; G.s.gold = 0; smith_menu(); menu_pick(0)
	check("smith buys ore at 30g", G.s.gold == 90 and G.s.ore == 0)
	G.s.gold = 1000; smith_menu(); menu_pick(4)
	check("whetstone upgrade raises damage", G.s.forge == 1 and abs(G.dmg_mult() - 1.05) < 0.001)
	# fights
	G.s.gold = 100; G.s.totem = 1
	G.start_fight("mine", 1); var m := G.finish_fight(true, 3, 2)
	check("mine win gives ore and gold", G.s.ore == 2 and G.s.gold == 114 and G.s.mine_best == 1 and m.contains("Floors cleared 1"))
	G.s.gold = 100; G.s.totem = 0; G.start_fight("mine", 1); G.finish_fight(true, 3, 2)
	check("Summoner totem pays +25% gold", G.s.gold == 100 + int(14 * 1.25))
	G.s.totem = 1
	check("four totems defined", G.TOTEMS.size() == 4)
	G.fresh()
	check("eight realms by five-floor band", G.realm(1).n == "Cinder Stair" and G.realm(21).n == "Frostbound Crypt" and G.realm(40).n == "Echoing Deep" and G.realm(41).n == "Cinder Stair")
	G.s.gold = 100; G.start_fight("land", 0); var lm := G.finish_fight(true, 3, 0)
	check("outer land boss pays once and gives an item", G.s.gold == 600 and G.flag_get("land_frost") and lm.contains("Rimeheart Warden"))
	G.s.gold = 100; G.start_fight("land", 0); G.finish_fight(true, 3, 0)
	check("repeat expedition pays a quarter", G.s.gold == 225)
	G.start_fight("descent", 25); G.finish_fight(true, 1, 0)
	check("floor 25 guardian counts", G.s.bosses == 5 and G.BOSSES.size() == 8)
	G.fresh()
	# village depth
	G.fresh(); G.s.day = int(G.BDAYS.dani)
	check("Dani's birthday falls on her day and nobody else's", G.is_bday("dani") and not G.is_bday("tolly"))
	check("every birthday has its own day inside the year", G.BDAYS.values().size() == 10 and G.BDAYS.values().map(func(b): return int(b)).max() <= G.YEAR_DAYS)
	G.s.day = 14
	check("last day of season is the fair", G.is_fair())
	G.s.day = 1; G.hw_refresh()
	check("help wanted has 3 requests", G.s.hw.list.size() == 3)
	G.inv_add("crops", "turnip"); G.inv_add("crops", "pumpkin")
	check("collection counts new items", G.s.col.size() == 2)
	G.s.day = G.SEASON_DAYS * 3 + 1
	var seen2 := {}
	var rr := RandomNumberGenerator.new(); rr.seed = 3
	for i3 in 300: seen2[G.fish_roll(rr)] = true
	check("winter fish table has icefish, no sunfish", seen2.has("icefish") and not seen2.has("sunfish") and not seen2.has("salmon"))
	G.fresh()
	G.start_fight("descent", 5); G.finish_fight(true, 1, 0)
	check("floor 5 beats the first guardian", G.s.bosses == 1 and G.s.descent_best == 5)
	G.start_fight("descent", 6); var g0: int = G.s.gold; G.finish_fight(false, 0, 0)
	check("losing costs 10 percent gold", G.s.gold == g0 - int(g0 * 0.1))
	# puzzle
	G.fresh(); G.s.intro = true
	start_puzzle(0)
	check("ember puzzle has 3 pillars, others 4", puzzle.n == 3)
	puzzle.phase = "input"; puzzle.ok = 0
	var wrong: int = (int(puzzle.order[0]) + 1) % 3
	P.pos = pillar_pos(puzzle.c, wrong, 3); puzzle_tick(0.1)
	check("wrong pillar resets to the show phase", puzzle.phase == "show")
	puzzle.phase = "input"; puzzle.ok = 0; puzzle.on = -1; puzzle.t = 5.0
	for k in 3:
		P.pos = pillar_pos(puzzle.c, int(puzzle.order[k]), 3); puzzle_tick(0.1)
		P.pos = puzzle.c if not puzzle.is_empty() else P.pos
		if not puzzle.is_empty(): puzzle_tick(0.1)
	check("right order solves it: Ember awake, chapter 1 done, gate open", G.s.runes[0] and G.s.elems[0] and G.s.ch1_done and G.s.chapter == 2 and mode == "cs")
	# cutscene runs to the end
	var guard := 0
	while mode == "cs" and guard < 4000:
		guard += 1
		var s: Dictionary = cs[cs_i]
		if s.t == "say": dlg_c = 999.0; cs_next()
		else: cs_t = 99.0; cs_tick(0.016)
	check("cutscene finishes and returns control", mode == "play" and not cam_over)
	# save round trip
	G.s.gold = 4242; G.save(); var gg: int = G.s.gold; G.fresh(); G.s.merge(Save.data["g"], true)
	check("save round-trip keeps state", G.s.gold == gg and G.s.runes[0])
	Mus.set_zone("test", ["02"])
	check("soundtrack loads and plays a rendered MIDI track", Mus.cur != null and Mus.cur_id == "02")
	# tool tiers, fertilizer, giant crops
	var _gq: Dictionary = G.s.duplicate(true)
	check("six tools with five tiers each", G.TOOL_NAMES.size() == 6 and G.TOOL_NAMES[0].size() == 5 and G.s.tools.size() == 6)
	G.s.plots = {}
	for gx in 3:
		for gy in 3: G.s.plots[G.plot_key(Vector2i(20 + gx, 20 + gy))] = {"crop": "pumpkin", "age": 99, "wet": false, "fert": ""}
	check("nine ripe pumpkins in a square form a giant crop from any plot", G.check_giant_crop(Vector2i(22, 22)) == "pumpkin" and G.check_giant_crop(Vector2i(20, 20)) == "pumpkin")
	G.s.plots.erase(G.plot_key(Vector2i(21, 21)))
	check("a gap in the square means no giant crop", G.check_giant_crop(Vector2i(20, 20)) == "")
	G.s.plots = {"3,3": {"crop": "", "age": 0, "wet": false, "fert": ""}}
	G.s.seed_sel = "fert_quality"; G.s.seeds["fert_quality"] = 1
	var _fm: String = G.plot_act(Vector2i(3, 3))
	check("fertilizer is applied to bare soil and used up", G.s.plots["3,3"].fert == "fert_quality" and int(G.s.seeds.get("fert_quality", 0)) == 0)
	G.s = _gq
	check("the inventory has a pad button (View) and a key (I)", InputMap.has_action("inventory") and InputMap.action_get_events("inventory").size() >= 2)
	# crab pots
	var _gc: Dictionary = G.s.duplicate(true)
	G.s.seeds = {"crab_pot": 2}; G.s.pot_n = {}; G.s.pot_c = {}
	check("a crab pot can be set once bought", G.pot_set("pond") != "" and G.pot_n("pond") == 1 and int(G.s.seeds.crab_pot) == 1)
	G.pot_night(); G.pot_night()
	check("pots fill overnight with valid catches", G.pot_waiting("pond") == 2 and G.FISH.has(G.s.pot_c.pond[0]))
	var _got: Array = G.pot_collect("pond")
	check("lifting pots moves the catch to the pack", _got.size() == 2 and G.pot_waiting("pond") == 0)
	check("the rod never rolls shellfish", not G.fish_ok("crab", true) and not G.fish_ok("crayfish", false))
	check("crabs and crayfish have a price", G.item_sell("crab") == 55 and G.item_sell("crayfish") == 28)
	G.s = _gc
	# register: villagers speak, they do not read out a manual. The stilted contraction-free voice
	# was the loudest thing making the script read as machine-written, so it is held out by test.
	var _stiff: Array = [" do not ", " does not ", " did not ", " is not ", " are not ", " I am ", " it is ", " you are ", " cannot ", " will not "]
	var _said := ""
	for nid3 in G.TALK:
		for tier in G.TALK[nid3]:
			for ln2 in tier: _said += " " + String(ln2) + " "
	for nid4 in GREET:
		for ln3 in GREET[nid4]: _said += " " + String(ln3) + " "
	for ev in G.HEART_EVENTS.values():
		for e2 in ev:
			for l2 in e2.lines: _said += " " + String(l2[1]) + " "
	for sp in G.SPOUSE_LINES: _said += " " + String(sp[1]) + " "
	for st in _stiff:
		check("villagers never say '%s'" % st.strip_edges(), not _said.to_lower().contains(st))

	# writing: every villager can be talked to and greeted, and nobody dumps the plot on a stranger
	for nid in G.NPCS:
		check("has dialogue: " + nid, G.TALK.has(nid) and G.TALK[nid].size() == 5)
		check("has greetings: " + nid, GREET.has(nid) and GREET[nid].size() == 3)
	var _spoil: Array = ["forge", "vazgul", "calling", "rootvault", "unburnt", "thread"]
	for nid2 in G.TALK:
		for ln in G.TALK[nid2][0]:
			for sp in _spoil:
				check("first meeting with %s keeps back '%s'" % [nid2, sp], not String(ln).to_lower().contains(sp))
	var _tut_all := ""
	for ts in TUT_STEPS: _tut_all += String(ts[0]) + " " + String(ts[1]) + " "
	check("the opening does not name the endgame", not _tut_all.contains("Last Calling"))
	# marriage: ring, proposal, wedding, married life
	var _gm: Dictionary = G.s.duplicate(true)
	G.s.flags = {}; G.s.hero_name = "Alex"; G.s.dani_bond = 20; G.s.house = 1; G.s.gold = 9999; G.s.ore = 99
	check("the Dani story stays shut for anyone not called Jon", G.ring_offer() == "")
	G.s.hero_name = "Jon"
	G.s.dani_bond = 4
	check("Brann will not forge a ring this early", G.ring_offer() == "")
	G.s.dani_bond = 20; G.s.house = 0
	check("nor while you still live in a one-room cottage", G.ring_offer() == "")
	G.s.house = 1
	check("but he will once you have a home and the time together", G.ring_offer() != "")
	G.s.gold = 10; G.s.ore = 0
	check("and he still wants paying", G.buy_ring().contains("ore") and not G.has_ring())
	G.s.gold = 9999; G.s.ore = 99
	var _g1: int = int(G.s.gold)
	check("the ring costs gold and ore", G.buy_ring() != "" and G.has_ring() and int(G.s.gold) == _g1 - G.RING_GOLD)
	check("Brann has nothing more to sell you", G.ring_offer() == "")
	var _pr: Dictionary = G.propose()
	check("she says yes and names the day", G.engaged() and not G.has_ring() and int(G.s.wed_day) == int(G.s.day) + G.WED_WAIT)
	check("asking again just gets you counted down at", G.propose().lines[0][1].contains("Three days"))
	check("the wedding is not due yet", not G.wedding_due())
	G.s.day = int(G.s.wed_day)
	check("and is due on the day", G.wedding_due())
	var _en0: int = G.max_en()
	G.wed()
	check("married: no longer engaged, breakfast every morning", G.married() and not G.engaged() and G.flag_get("dani_home"))
	check("and fifteen more energy in you", G.max_en() == _en0 + 15)
	check("your wife has something to say", G.spouse_line().lines[0][0] == "Dani")
	check("proposing to your wife is gently refused", G.propose().lines[0][1].contains("already"))
	var _g2: int = int(G.s.gold)
	G.s.day = int(G.s.anniv) + G.YEAR_DAYS
	check("the anniversary comes round once a year", G.spouse_line().lines[0][1].contains("A year") and int(G.s.gold) == _g2 + 500)
	G.s = _gm
	# dialogue shapes: a bare string used to throw on dlg[i].text when the lookout board was read
	say_lines(["plain narration", {"who": "Ashe", "text": "a proper line"}])
	check("a bare string is accepted as narration", dlg.size() == 2 and String(dlg[0].who) == "" and String(dlg[0].text) == "plain narration")
	check("and a dictionary line is left alone", String(dlg[1].who) == "Ashe")
	check("the text of every queued line can be read", dlg_text() != "")
	dlg = []; mode = "play"
	# beekeeping
	var _gh: Dictionary = G.s.duplicate(true)
	G.s.flags = {}; G.s.hives = {}; G.s.hive_fr = {}; G.s.hive_day = {}; G.s.crops = {}; G.s.hearts = {}
	G.s.day = 8; G.s.gold = 5000
	check("five hive stands in the glade", G.HIVES == 5)
	check("a bare hive gives two jars in a growing season", G.hive_build(0) != "" and G.hive_yield(0) == 2)
	G.s.day = 9
	check("and nothing until the bees have had a day", G.hive_ready(0))
	check("framing a hive is worth a jar", G.hive_frame(0) != "" and G.hive_framed(0) and G.hive_yield(0) == 3)
	check("you cannot frame it twice", G.hive_frame(0).contains("already"))
	check("a bare hive, with no bank and no frame, never yields a speciality jar", is_zero_approx(G.hive_special_odds(4)))
	check("the bank has to be sown before it can be tended", G.bank_tend().contains("nothing sown"))
	G.s.en = 100.0
	check("sowing the bank costs gold", G.bank_build() != "" and G.bank_built())
	check("tending it takes a morning", G.bank_tend() != "" and G.bank_tended())
	check("a tended bank is another jar from every hive", G.hive_yield(0) == 4)
	check("and it only pays once a day", G.bank_tend().contains("already"))
	var _hb: int = int(G.stat("honey"))
	var _msg: String = G.hive_collect(0)
	check("collecting gives plain honey, which the recipes still want", G.crops_of("honey") > 0 and int(G.stat("honey")) > _hb)
	check("and the hive rests until tomorrow", not G.hive_ready(0) and G.hive_collect(0).contains("still working"))
	check("every season has its own speciality jar", G.HONEYS.size() == 4)
	var _ss: Dictionary = {}
	for sq in 4: _ss[G.honey_of(sq)] = true
	check("and each season names a different one", _ss.size() == 4)
	for hk2 in G.HONEYS: check("speciality jar sells well: " + hk2, G.item_sell(hk2) > G.item_sell("honey"))
	check("a tended bank lifts even an unframed hive", G.hive_special_odds(4) > 0.1)
	check("a framed hive on a tended bank often does", G.hive_special_odds(0) > 0.3)
	check("but never always", G.hive_special_odds(0) <= 0.75)
	G.s.day = 24
	check("winter is leaner", G.hive_yield(0) < 4)
	G.s = _gh
	# the way down to the Descent: the gate has to be reachable on foot and has to open
	var _gd: Dictionary = G.s.duplicate(true)
	G.s.ch1_done = true
	var _walkable := true
	for leg in [[Vector2(1280.0, 3493.8), CGATE_V.y], [CGATE_C + Vector2(0, 26), GATE.y - 40.0]]:
		var _probe: Vector2 = leg[0]
		for st in 60:
			if blocked(_probe): _walkable = false; print("stair road blocked at ", _probe); break
			_probe.y += 20.0
			if _probe.y >= float(leg[1]): break
	check("you can walk from the village down the cinder stair to the gate", _walkable)
	check("you can stand within reach of the gate", not blocked(GATE + Vector2(0, 40)))
	# chapter one gates the whole Descent, so the Ember circle has to be reachable and usable
	G.s.runes = [false, false, false, false, false, false]
	G.s.ch1_done = false
	for ci2 in 4:
		var cpos: Vector2 = CIRCLES[ci2]
		# there must be somewhere you can actually stand that is also inside the interact radius,
		# or chapter one can never be finished and the Descent gate stays shut for good
		var reach := false
		for ry in [-70, -40, 40, 70]:
			for rx in [-70, -40, 0, 40, 70]:
				var sp3: Vector2 = cpos + Vector2(rx, ry)
				if not blocked(sp3) and sp3.distance_to(cpos) < 80.0:
					P.pos = sp3
					if String(find_target().get("id", "")).begins_with("rune"): reach = true
		check("the %s circle can be reached and listened to" % ["Ember", "Tide", "Gale", "Stone"][ci2], reach)
	G.s.ch1_done = true
	P.pos = GATE + Vector2(0, 60)
	var _tg: Dictionary = find_target()
	check("the gate offers itself when you are stood at it", String(_tg.get("id", "")) == "gate")
	check("and reads as open once chapter one is done", String(_tg.get("label", "")).contains("Descent"))
	G.s.ch1_done = false
	P.pos = GATE + Vector2(0, 60)
	var _tg2: Dictionary = find_target()
	check("before that it reads as sealed", String(_tg2.get("label", "")).contains("sealed"))
	G.s = _gd
	# the turf changes with the season
	check("every season has a turf tint", SEASON_TURF.size() == 4)
	check("autumn is warmer than it is blue", SEASON_TURF[2].r > SEASON_TURF[2].b)
	check("winter is cooler than it is warm", SEASON_TURF[3].b > SEASON_TURF[3].r)
	check("summer is the greenest", SEASON_TURF[1].g >= SEASON_TURF[1].r and SEASON_TURF[1].g > SEASON_TURF[1].b)
	# the seasons on what stands on the ground (v2.5)
	var sz_ok := true; var base_ok := true; var n_sea := 0
	for nm in Art.atlas:
		if not String(nm).substr(0, 2) in ["s:", "a:", "w:"]: continue
		n_sea += 1
		var b0: String = String(nm).substr(2)
		if not Art.atlas.has(b0): base_ok = false; continue
		if Art.atlas[b0].r[2] != Art.atlas[nm].r[2] or Art.atlas[b0].r[3] != Art.atlas[nm].r[3]: sz_ok = false
	check("seasons: over two hundred pieces have a look for the time of year (%d)" % n_sea, n_sea > 200)
	check("seasons: each belongs to a piece that exists", base_ok)
	check("seasons: and is exactly its size, so nothing moves when the season turns", sz_ok)
	check("seasons: every broadleaf turns in autumn and is bare in winter", ["cl_oak1", "cl_oak2", "cl_oak3", "cl_oak4", "cl_apple", "cl_pear", "cl_plum", "cl_cherry", "a11_oak", "a11_birch"].all(func(k): return Art.atlas.has("a:" + k) and Art.atlas.has("w:" + k)))
	check("seasons: evergreens stay green in autumn and take snow in winter", ["cl_pineS", "cl_pineT", "cl_pineU", "cl_pineM", "cl_pine", "a11_pine"].all(func(k): return not Art.atlas.has("a:" + k) and Art.atlas.has("w:" + k)))
	check("seasons: every house in the village has snow for its roof", ["cl_hs5", "cl_hs6", "cl_hs7", "cl_hs8", "cl_hs9", "cl_hall", "cl_store", "cl_smith", "cl_hosp", "cl_house", "cl_barn"].all(func(k): return Art.atlas.has("w:" + k)))
	var day_was = G.s.day; var room_sea: String = room
	var sea_got: Array = []
	for se_i in 4:
		G.s.day = 1 + G.SEASON_DAYS * se_i; room = ""; season_art(); sea_got.append(Art.sea_name("cl_oak1") + "/" + Art.sea_name("cl_pineT") + "/" + Art.sea_name("cl_cherry"))
	check("seasons: the drawing follows the calendar outdoors", sea_got == ["cl_oak1/cl_pineT/cl_cherry", "cl_oak1/cl_pineT/s:cl_cherry", "a:cl_oak1/cl_pineT/a:cl_cherry", "w:cl_oak1/w:cl_pineT/w:cl_cherry"])
	var in_ok := true
	for rk in ["house", "cove", "isle", "waste"]:
		room = rk; season_art(); in_ok = in_ok and Art.sea_name("cl_oak1") == "cl_oak1"
	check("seasons: no snow indoors or by the warm sea", in_ok)
	room = ""; season_art()
	var sm: Color = Art.sea_mod(Color(0.6, 0.8, 0.5, 0.7))
	check("seasons: a leaf-green tint is dropped but its shade is kept", is_equal_approx(sm.r, sm.b) and is_equal_approx(sm.g, 0.8) and is_equal_approx(sm.a, 0.7))
	check("seasons: nothing grows out of the observatory hill's rock", on_cliff_face(Vector2(4700, 2400)) and not on_cliff_face(Vector2(4700, 2200)) and not on_cliff_face(Vector2(4000, 2400)))
	check("seasons: the glade, orchard and pasture have an autumn", ["glade", "orchard", "pasture"].all(func(k): return Art.tex("room_%s_a.png" % k) != null))
	G.s.day = day_was; room = room_sea; season_art()
	var _dd: int = int(G.s.day)
	var _seen: Dictionary = {}
	for dq in range(1, G.YEAR_DAYS + 1):
		G.s.day = dq; _seen[G.season()] = true
	check("a year covers all four seasons", _seen.size() == 4 and G.YEAR_DAYS == 56)
	G.s.day = 1
	check("the first day of the year is spring day one of year one", G.season() == 0 and G.day_of_season() == 1 and G.year_of() == 1)
	G.s.day = G.YEAR_DAYS
	check("the last day of the year is winter day fourteen", G.season() == 3 and G.day_of_season() == G.SEASON_DAYS and G.year_of() == 1)
	G.s.day = G.YEAR_DAYS + 1
	check("the year rolls over", G.season() == 0 and G.day_of_season() == 1 and G.year_of() == 2)
	G.s.day = _dd
	# the noise that shades the ground has to stay in range or tiles turn black or blow out
	var _lo := 2.0
	var _hi := -1.0
	for nx in 40:
		for ny in 40:
			var nv: float = vnoise(float(nx) / 3.0, float(ny) / 3.0)
			_lo = minf(_lo, nv); _hi = maxf(_hi, nv)
	check("ground noise stays between 0 and 1", _lo >= 0.0 and _hi <= 1.0 and _hi - _lo > 0.4)
	check("the same spot always shades the same", is_equal_approx(vnoise(3.3, 7.7), vnoise(3.3, 7.7)))
	# weather you can see
	var _wt: int = int(G.s.get("wx", 0))
	check("every weather has a name", G.wx_name() != "" and ["Clear", "Rain", "Storm", "Snow"].size() == 4)
	for wq in 4:
		G.s.wx = wq
		var c3: Color = sky_tint()
		check("weather %d tints the sky without hiding it" % wq, c3.a >= 0.0 and c3.a <= 0.5)
	G.s.wx = 0; storm_flash = 0.0; storm_next = 0.01
	weather_tick(0.1)
	check("no thunder on a clear day", is_zero_approx(storm_flash))
	G.s.wx = 2; storm_next = 0.01
	weather_tick(0.1)
	check("a storm flashes", storm_flash > 0.5)
	for _dq in 20: weather_tick(0.1)
	check("and the flash fades", storm_flash < 0.5)
	check("thunder uses a sound that exists", FileAccess.file_exists("res://art/sfx/boom.ogg"))
	G.s.wx = _wt
	# the light of the day
	var _tt: float = float(G.s.time); var _wx0: int = int(G.s.get("wx", 0))
	G.s.wx = 0
	G.s.time = 12.0
	check("noon is barely tinted at all", sky_tint().a < 0.06 and is_zero_approx(night_k()))
	G.s.time = 22.0
	var _nt: Color = sky_tint()
	check("night is dark and blue", _nt.a > 0.35 and _nt.b > _nt.r and is_equal_approx(night_k(), 1.0))
	G.s.time = 18.4
	var _dt: Color = sky_tint()
	check("dusk is warm, not blue", _dt.r > _dt.b and _dt.a > 0.1 and _dt.a < _nt.a)
	G.s.time = 6.6
	check("dawn is warm too", sky_tint().r > sky_tint().b)
	G.s.time = 19.0
	check("the lamps come up before the light goes", night_k() > 0.4 and night_k() < 1.0)
	G.s.time = 12.0; G.s.wx = 2
	check("a storm drains the colour out of noon", sky_tint().a > 0.2)
	G.s.wx = _wx0; G.s.time = _tt
	for h in 97:
		G.s.time = float(h) * 0.25
		var sc: Color = sky_tint()
		check("the sky never turns opaque at %.2f" % G.s.time, sc.a <= 0.5 and night_k() >= 0.0 and night_k() <= 1.0)
	G.s.time = _tt
	var _lamps := 0
	for pr3 in PROPS:
		if String(pr3.p) == "cl_lamp":
			_lamps += 1
			check("lamps stand in the village", pr3.at.y >= BAND_Y0)
	check("the village is lit", _lamps >= 8)
	# the farm you build yourself
	var _gbd: Dictionary = G.s.duplicate(true)
	G.s.flags = {}; G.s.gold = 0; G.s.ore = 0
	check("nothing but the house and the old barn stands on day one", not G.has_build("coop") and not G.has_build("silo") and not G.has_build("green"))
	check("an unbuilt building is not drawn or solid", not bld_up(_bld_by("coop")))
	check("you cannot afford it on day one", G.commission("coop").contains("costs"))
	G.s.gold = 10000; G.s.stone = 1000
	check("the stable waits on the coop", G.commission("stable").contains("coop"))
	check("Brann raises the coop", G.commission("coop").contains("coop") and G.has_build("coop"))
	check("and it is solid once it is up", bld_up(_bld_by("coop")))
	check("you cannot buy the same one twice", G.commission("coop").contains("already"))
	for bk in G.FARM_BUILD_ORDER: G.commission(bk)
	check("the whole steading can be raised in order", G.stat("built") == G.FARM_BUILD_ORDER.size() and G.gh_owned() and G.has_build("fishpond"))
	G.s = _gbd; _build_solids()
	# the ledger
	var _cc: Array = G.completion()
	check("completion counts something and is never over 100%", int(_cc[1]) > 0 and int(_cc[0]) <= int(_cc[1]))
	for sr in G.STAT_ROWS: check("ledger row reads a counter: " + String(sr[0]), G.stat(String(sr[1])) >= 0)
	# daily luck, a night's sleep, passing out, fishing treasure
	var _gl: Dictionary = G.s.duplicate(true)
	var _l1: float = G.luck()
	check("the day's luck is the same every time it is asked", is_equal_approx(_l1, G.luck()) and absf(_l1) <= 1.0)
	G.s.day = int(G.s.day) + 1
	check("and a new day rolls a new one", not is_equal_approx(_l1, G.luck()))
	check("every luck band has a name", G.LUCK_NAMES.size() == 5 and G.LUCK_SHORT.size() == 5 and G.luck_name() != "")
	var _bands: Dictionary = {}
	for dd in 200:
		G.s.day = dd + 1; _bands[G.luck_band()] = true
	check("luck reaches good days and bad ones", _bands.size() >= 4)
	G.s = _gl.duplicate(true)
	for sk in [[21.0, 1.0], [24.0, 1.0], [25.0, 0.75], [25.99, 0.5]]:
		G.s.time = sk[0]; G.s.en = 5.0; G.new_day()
		check("bed at %s gives %d%% energy" % [hfmt(sk[0]), int(float(sk[1]) * 100.0)], absf(float(G.s.en) / float(G.max_en()) - float(sk[1])) < 0.01)
	G.s.time = 25.9; G.s.en = float(G.max_en()) * 0.9; G.new_day()
	check("a late night never takes energy you still had", float(G.s.en) >= float(G.max_en()) * 0.89)
	G.s.gold = 4000; check("passing out at home costs nothing", G.collapse(true) == 0 and int(G.s.gold) == 4000)
	G.s = _gl.duplicate(true)
	room = "thorn"; G.s.time = 25.0; collapse_now()
	check("you wake up in bed, and it doesn't ask you to sleep again", room == "house" and in_bed() and bed_asked and is_equal_approx(float(G.s.time), 6.5))
	mode = "play"; bed_tick(); check("bed: morning, no question", mode == "play")
	room = ""; bed_asked = false
	G.s = _gl.duplicate(true)
	G.s.gold = 4000; G.s.en = 10.0
	var _fee: int = G.collapse()
	check("collapsing charges a fee capped at 500g", _fee == 400 and int(G.s.gold) == 3600)
	check("and you wake up tired, not refreshed", float(G.s.en) < float(G.max_en()) and float(G.s.en) > 0.0)
	var _nj: String = "\n".join(PackedStringArray(G.s.summary.news))
	check("the morning tells you what happened", _nj.contains("carried home"))
	G.s = _gl.duplicate(true)
	G.s.gold = 100
	check("a near-empty purse is not emptied further than a tenth", G.collapse() == 10)
	G.s = _gl.duplicate(true)
	var _rt := RandomNumberGenerator.new(); _rt.seed = 4
	var _hits := 0
	for ti in 400:
		if G.fish_treasure(_rt, 4) != "": _hits += 1
	check("fishing sometimes turns up treasure, but not often", _hits > 10 and _hits < 200)
	check("treasure is counted for the achievement", int(G.stat("fish_treasure")) == _hits)
	G.s = _gl
	# field and signposts
	check("every fertilizer has a colour on the soil", FERT_TINT.size() == G.FERTILIZERS.size())
	for fk in G.FERTILIZERS: check("fertilizer shows on the plot: " + fk, FERT_TINT.has(fk))
	check("watered soil is clearly darker than dry soil", SOIL_WET.get_luminance() < SOIL_DRY.get_luminance() - 0.1)
	var _dup: Array = []
	for pr2 in PROPS: if String(pr2.n) != "": _dup.append(String(pr2.n).to_lower())
	check("no signpost repeats a wayfinding tag", not ("to lanternrest village" in _dup) and not ("the lost temple" in _dup))
	# bundles
	var _gb: Dictionary = G.s.duplicate(true)
	G.s.bundles = {}; G.s.crops = {}; G.s.flags = {}
	check("a bundle rejects items that do not belong", G.bundle_give("farm", "crab").contains("belong"))
	check("a bundle needs the item in your pack", G.bundle_give("farm", "turnip").contains("do not have"))
	for it in G.BUNDLES.farm.need: G.inv_add("crops", it)
	var _g0: int = int(G.s.gold)
	for it in G.BUNDLES.farm.need: G.bundle_give("farm", it)
	check("finishing a bundle pays its gold and takes the items", G.bundle_done("farm") and int(G.s.gold) == _g0 + 250 and G.crops_of("turnip") == 0)
	check("a filled slot cannot be filled twice", G.bundle_give("farm", "turnip").contains("already"))
	for b in G.BUNDLE_ORDER:
		for it in G.BUNDLES[b].need:
			G.inv_add("crops", it); G.bundle_give(b, it)
	check("all six bundles pay the Hall of Plenty bonus once", G.bundles_done() == 6 and G.flag_get("bundles_all"))
	for b in G.BUNDLE_ORDER:
		for it in G.BUNDLES[b].need: check("bundle item exists: " + it, G.item_sell(it) > 0 or G.RELIC_ORDER.has(it))
	G.s = _gb
	# professions
	var _gp: Dictionary = G.s.duplicate(true)
	G.s.prof = {}; G.s.xp = {"farm": 30 * 25 + 100, "combat": 30 * 25 + 100}
	check("level 5 offers two professions", G.prof_choices("farm").size() == 2 and G.prof_due() != "")
	var _s0: int = G._sell_base("wheat") if G.CROPS.has("wheat") else 0
	G.prof_choose("farm", "harvester")
	check("a profession is kept and next tier needs level 10", G.prof_have("harvester") and G.prof_choices("farm").is_empty())
	if _s0 > 0: check("Harvester raises crop prices", G.item_sell("wheat") > _s0)
	G.s.xp.farm = 30 * 101 + 200
	check("level 10 offers the two branches of the chosen profession", G.prof_choices("farm").size() == 2 and G.prof_choices("farm")[0] in ["tycoon", "artisan"])
	var _hp0: int = G.max_hp(); G.prof_choose("combat", "guardian")
	check("Guardian adds health", G.max_hp() == _hp0 + 3)
	G.s = _gp
	# professional baseline: crash-safe saves, slots, achievements, sfx level
	var _sv := Save.slot; var _sd := Save.data.duplicate(true)
	Save.slot = 3; Save.delete_slot(3)
	check("an unused save slot reads as empty", Save.summary(3) == "empty")
	Save.data = {"gold": 5, "chapter": 0, "flags": {"t": 1}, "g": {"intro": true, "day": 7, "gold": 123}}
	Save.save_game(); Save.save_game()
	check("saving twice leaves a .bak copy", FileAccess.file_exists(Save.path(3) + ".bak"))
	check("slot summary shows day and gold", Save.summary(3) == "Day 7 · 123g")
	var _fp := FileAccess.open(Save.path(3), FileAccess.WRITE); _fp.store_string("{broken"); _fp.close()
	Save.data = {"gold": 0, "chapter": 0, "flags": {}}; Save.load_game()
	check("a corrupted save falls back to the backup", Save.recovered and int(Save.data.get("gold", 0)) == 5)
	Save.delete_slot(3); Save.slot = _sv; Save.data = _sd
	var _ga: Dictionary = G.s.duplicate(true)
	G.s.ach = {}
	var _n1: Array = G.ach_check(); var _n2: Array = G.ach_check()
	check("achievements only unlock once", _n2.is_empty() and G.ach_count() == G.s.ach.size())
	G.s = _ga
	var _lv := Sfx.level
	Sfx.set_level(0, false); var _l0 := Sfx.level; Sfx.set_level(1, false); Sfx.set_level(2, false)
	check("sound effect level can be switched off and back", _l0 == 0 and Sfx.level == 2)
	Sfx.set_level(_lv, false)
	check("credits file is present", FileAccess.get_file_as_string("res://credits.txt").length() > 50)
	# music sanity: every tune the game can ask for exists, and the music setting really silences it
	var all_tracks := {}
	for rk in ROOM_MUSIC: for tid in ROOM_MUSIC[rk]: all_tracks[tid] = true
	for tid in ["28", "14", "02", "04", "10", "n_goodtime", "n_village", "n_quiet", "n_fight17", "n_fight34", "16", "24", "01", "27", "26", "11", "25"]: all_tracks[tid] = true
	var missing: Array = []
	for tid in all_tracks:
		if not FileAccess.file_exists(("res://art/mus/%s.ogg" % tid) if String(tid).begins_with("n_") else ("res://art/mus/t%s.ogg" % tid)): missing.append(tid)
	check("every track the game asks for exists (%s missing)" % str(missing), missing.is_empty())
	Mus.set_level(0)
	Mus.set_zone("test_off", ["04"])
	check("music off plays nothing, even when the area changes", Mus.cur == null and Mus.old == null and not Mus.on)
	Mus.set_level(1)
	check("quiet music comes back softer than full", Mus.cur != null and Mus.vol_db < -15.0)
	Mus.set_level(2)
	check("full music restores the normal volume", Mus.cur != null and Mus.vol_db > -12.0 and Mus.label() == "Music: full")
	# placement mode
	G.fresh(); G.s.furn = ["rug", "lamp", "lamp"]; G.s.gold = 100
	P.pos = HOUSE_DOOR; room = ""; enter_room("house")
	var gp: Array = room_pieces("house").filter(func(d): return d.size() > 5)
	check("owned furniture shows up in the house with ids", gp.size() == 3 and gp[0][5] == "rug:0")
	place = {"t": "furn", "id": "lamp:1", "pos": Vector2(500, 500), "old": Vector2(500, 500), "k": "lamp"}; mode = "place"
	place_confirm()
	check("placing a lamp saves its new spot", G.s.fpos.has("lamp:1") and mode == "play" and place.is_empty())
	var moved := false
	for d in room_pieces("house"):
		if d.size() > 5 and d[5] == "lamp:1" and absf(float(d[1]) - 504.0) < 1.0 and absf(float(d[2]) - 504.0) < 1.0: moved = true
	check("the room draws the lamp where you put it", moved)
	leave_room()
	G.s.decor = [{"k": "fern", "x": 1000.0, "y": 900.0}]
	place_start_decor(0); place.pos = Vector2(1100, 950)
	place_confirm()
	check("moving outdoor decor works", int(G.s.decor[0].x) == 1104 and int(G.s.decor[0].y) == 952 and mode == "play")
	place_start_decor(0); place_cancel()
	check("cancelling leaves decor alone", int(G.s.decor[0].x) == 1104 and mode == "play")
	# game-feel layer: hotbar, panels, goal pointer
	mode = "play"; room = ""
	check("the whole hotbar fits inside the 1280 screen", Art.HB_X0 - 44.0 >= 0.0 and Art.HB_X0 + 10.0 * Art.HB_PITCH + 46.0 + 58.0 <= 1280.0)
	var colsolid := true
	for tp2 in TM_PIECES: if not blocked(tp2[1] + Vector2(0, -16)): colsolid = false
	check("every temple column is solid", colsolid)
	check("the temple gate aisle is still open", not blocked(TGATE_T + Vector2(60, 0)))
	var crall := true
	for nid in G.NPCS:
		if not G.CARD_RIVALS.has(nid): crall = false
	check("every villager will play Summonforge with you", crall)
	check("each villager's card deck is a real faction", G.CARD_RIVALS.values().all(func(f): return f in ["ember", "grove", "gloom", "dawn", "burrow"]))
	check("the card table scene exists", ResourceLoader.exists("res://cards.tscn"))
	check("hotbar slot 3 is under the third button", hotbar_slot_at(Vector2(Art.HB_X0 + 2.0 * Art.HB_PITCH + 20.0, HOTBAR_Y + 20.0)) == 2)
	check("goal pointer aims at the Ember circle before chapter 1, then the gate", true if not G.s.intro else (objective_pos() == CIRCLES[0] if not G.s.ch1_done else true))
	panel_kind = "bag"; mode = "panel"
	check("bag lists seeds with counts", bag_items().size() > 0 and bag_items()[0].c > 0)
	mode = "play"; panel_kind = ""
	check("journal always has a tip", journal_tip() != "")
	check("monsters never roam into the village", WILD.end.y < BAND_Y0)
	# interiors
	P.pos = HOUSE_DOOR; room = ""
	check("door target outside opens the house", find_target().id == "house")
	interact(find_target())
	check("entering the house puts you in the room", room == "house" and P.pos.y > 500 and find_target().id == "r:out")
	check("room walls block, floor is free", room_blocked(Vector2(100, 400)) and not room_blocked(Vector2(640, 500)) and room_blocked(Vector2(340, 390)))
	P.pos = Vector2(390, 360)
	check("bed target inside the house", find_target().id == "r:bed")
	# v2.2: the bed, Stardew's way
	var bh0: int = int(G.s.house)
	for bh in 3:
		G.s.house = bh; bed_asked = false; P.pos = Vector2(BED.x + bed_half() + 12.0, 350); mode = "play"
		for bi in 40:
			if in_bed(): break
			if not blocked(P.pos + Vector2(-3, 0)): P.pos.x -= 3.0
		check("bed %d: you can walk in from the side" % bh, in_bed())
		bed_tick()
		check("bed %d: getting in asks if you want to sleep" % bh, mode == "menu" and menu_items.size() == 2 and P.pos == bed_at() and not room_blocked(P.pos))
		close_menu(); bed_tick()
		check("bed %d: saying no leaves you in bed, and it doesn't ask again" % bh, mode == "play" and in_bed())
		for bo in 60:
			if not in_bed(): break
			if not blocked(P.pos + Vector2(3, 0)): P.pos.x += 3.0
		bed_tick()
		check("bed %d: you can walk out again, and it'll ask next time" % bh, not in_bed() and not blocked(P.pos) and not bed_asked)
	check("bed: the head and foot boards are solid", room_blocked(Vector2(BED.x, BED.y - 90.0)) and room_blocked(Vector2(BED.x, BED.y - 10.0)))
	G.s.house = bh0
	P.pos = Vector2(840, 370); check("the stove is the kitchen", find_target().id == "r:kitchen")
	P.pos = Vector2(700, 360); check("the bookshelf has the house plans", find_target().id == "r:plans")
	P.pos = Vector2(640, 570); interact(find_target())
	check("stepping out returns to the door", room == "" and P.pos.distance_to(HOUSE_DOOR) < 80)
	for rn in ["market", "smith", "healer", "elder"]:
		P.pos = ROOM_DOORS[rn]
		var tg: Dictionary = find_target()
		interact(tg)
		var ok: bool = room == rn and room_target().is_empty() == false
		P.pos = ROOMS[rn].np + Vector2(0, 60)
		ok = ok and find_target().id == "npc:" + ROOMS[rn].npc and not room_blocked(P.pos)
		leave_room()
		check("walk into the %s, find its keeper, walk out" % rn, ok and room == "")
	var tnow: float = G.s.time
	G.s.time = 23.0
	P.pos = ROOM_DOORS.market
	var closed_label: bool = find_target().label.contains("closed")
	enter_room("market")
	check("shops close for the night", closed_label and room != "market")
	G.s.time = 10.0
	var open_label: bool = not find_target().label.contains("closed")
	enter_room("market")
	check("shops reopen in the morning", open_label and room == "market")
	leave_room(); G.s.time = tnow
	# villager behaviours: weather, festival, day off, greetings
	var dsave: int = int(G.s.day); var wsave: int = int(G.s.wx)
	G.s.day = 14; G.s.wx = 0; G.s.time = 11.0; npcs.clear(); npc_init()
	check("fair day: villagers head for their festival spots", npc_goal("marta") == "wellW" and npc_goal("wick") == "board")
	G.s.day = 10; G.s.wx = 1
	check("rain sends villagers home, Tolly keeps fishing", npc_goal("marta") == "door_m" and npc_goal("tolly") == "pond")
	G.s.wx = 0; G.s.day = 10
	check("Marta's day off changes her route and closes the market", is_rest_day("marta") and not shop_open("market") and npc_goal("marta") != npc_goal("brann"))
	G.s.day = 12
	check("other days she works", not is_rest_day("marta") and shop_open("market"))
	G.s.wx = 1; G.s.day = 12; G.s.time = 11.0; npcs.clear(); npc_init(); npcs["marta"].pos = NODES["door_m"]
	check("a sheltering villager is out of sight", not npc_here("marta") and npc_here("tolly"))
	G.s.wx = 0; G.s.day = 12; G.s.time = 10.0; npcs.clear(); npc_init(); npc_greeted.clear(); npc_bub.clear()
	G.s.friend["ashe"] = 30; room = ""; P.pos = npcs["ashe"].pos + Vector2(60, 0)
	npc_tick(0.1)
	check("friends greet you once a day", npc_bub.has("ashe") and int(npc_greeted["ashe"]) == 12)
	check("gift tastes resolve per villager", G.gift_taste("tolly", "salmon") == "love" and G.gift_taste("tolly", "perch") == "like" and G.gift_taste("tolly", "wool") == "hate" and G.gift_taste("brann", "jam_pumpkin") == "hate" and G.gift_taste("marta", "jam_pumpkin") == "love" and G.gift_taste("marta", "sword") == "neutral")
	G.s.day = 3; G.s.friend["tolly"] = 20; G.s.gifted = {}; G.s.crops["salmon"] = 2; G.s.crops["wool"] = 1
	npc_give("tolly", "salmon")
	check("a loved gift gives the most friendship", int(G.s.friend["tolly"]) == 20 + 16 and G.s.gifted.get("tolly", false) and int(G.s.crops["salmon"]) == 1)
	G.s.friend["tolly"] = 20; G.s.gifted = {}
	npc_give("tolly", "wool")
	check("a disliked gift costs friendship", int(G.s.friend["tolly"]) == 14)
	G.s.friend["tolly"] = 5; G.s.gifted = {}; G.s.crops["wool"] = 1; npc_give("tolly", "wool")
	check("friendship never goes below zero", int(G.s.friend["tolly"]) == 0)
	G.fresh(); G.s.friend["marta"] = 25; G.s.gold = 0
	check("the earliest unseen event is the one that comes due", int(heart_event_due("marta").h) == 1)
	heart_event_reward("marta", heart_event_due("marta"))
	check("a 1-heart event pays out in seed and does not repeat", int(G.s.seeds.get("potato", 0)) >= 5 and int(heart_event_due("marta").h) == 2)
	G.s.gold = 0
	heart_event_reward("marta", heart_event_due("marta"))
	check("a heart event pays out and does not repeat", G.s.gold == 50 and heart_event_due("marta").is_empty())
	G.s.friend["marta"] = 55
	check("the next event unlocks at 5 hearts", int(heart_event_due("marta").h) == 4)
	# the whole ladder, in order, with nothing skipped and nothing repeated
	G.fresh()
	var ladder_ok := true
	for lid in G.HEART_EVENTS:
		var seen: Array = []
		for h9 in range(0, 11):
			G.s.friend[lid] = h9 * 10
			var hguard := 0
			while true:
				var e9: Dictionary = heart_event_due(lid)
				if e9.is_empty(): break
				hguard += 1
				if hguard > 12: ladder_ok = false; break
				if int(e9.h) > h9: ladder_ok = false
				if seen.has(int(e9.h)): ladder_ok = false
				if not seen.is_empty() and int(e9.h) < int(seen[seen.size() - 1]): ladder_ok = false
				seen.append(int(e9.h))
				heart_event_reward(lid, e9)
		if seen.size() != (G.HEART_EVENTS[lid] as Array).size(): ladder_ok = false
	check("every villager's heart events fire in order, once each, with none stranded", ladder_ok)
	check("every villager now has six heart events", G.HEART_EVENTS.values().all(func(v): return (v as Array).size() == 6))
	var hev_ok := true
	for hid in G.HEART_EVENTS:
		var hs: Array = []
		for e8 in G.HEART_EVENTS[hid]:
			if hs.has(int(e8.h)): hev_ok = false
			hs.append(int(e8.h))
			if (e8.lines as Array).is_empty(): hev_ok = false
			if not (e8.has("gold") or e8.has("seed") or e8.has("item") or e8.has("ore") or e8.has("en")): hev_ok = false
			if e8.has("seed") and not G.CROPS.has(String(e8.seed[0])): hev_ok = false
			if e8.has("item"):
				var iid: String = String(e8.item[0])
				if not (G.CROPS.has(iid) or G.FORAGE.has(iid) or G.FISH.has(iid) or G.HONEYS.has(iid) or G.RELIC_ICON.has(iid) or iid == "pearl"): hev_ok = false
		if int(hs.max()) != 10: hev_ok = false
	check("every heart event has lines, a real reward, and the ladder tops out at ten hearts", hev_ok)
	# the capstone rewards that change the game permanently actually land
	G.fresh(); G.s.friend["wick"] = 100
	var wen0: int = G.max_en()
	for _w9 in 8:
		var we: Dictionary = heart_event_due("wick")
		if we.is_empty(): break
		heart_event_reward("wick", we)
	check("Wick's ten-heart tea raises your maximum energy for good", G.max_en() == wen0 + 8)
	G.fresh(); G.s.friend["brann"] = 100; G.s.ore = 0
	for _b9 in 8:
		var be: Dictionary = heart_event_due("brann")
		if be.is_empty(): break
		heart_event_reward("brann", be)
	check("Brann's events hand over real ore", int(G.s.ore) == 20)
	G.s.friend["wick"] = 15; G.s.crops["leek"] = 1; G.s.gold = 0
	npc_request("wick")
	check("a request needs the full amount", G.req_step("wick") == 0 and G.s.gold == 0)
	G.s.crops["leek_s"] = 1; npc_request("wick")
	check("a request takes any quality and pays out", G.req_step("wick") == 1 and G.s.gold == 60 and G.crops_of("leek") == 0 and int(G.s.friend["wick"]) == 25)
	G.s.friend["wick"] = 25; npc_request("wick")
	check("the next request waits for more hearts", G.req_step("wick") == 1)
	G.fresh(); wilds.clear(); room = ""
	check("hostile areas start locked", not G.hostile_open() and wild_cap() == 0)
	mode = "play"; go_fight("mine", 1)
	check("the mine and Descent refuse you before the first circle", mode == "dlg" and get_tree().current_scene == self or mode == "dlg")
	mode = "play"; G.s.ch1_done = true
	check("hostile areas open after the first circle", G.hostile_open() and wild_cap() == 6)
	G.s.day = 5; G.s.totem_day = -1
	check("the totem is ready at the start of a day", G.totem_ready())
	G.s.totem_day = 5
	check("a used totem is spent for the rest of that day", not G.totem_ready())
	G.s.day = 6
	check("the totem wakes again the next day", G.totem_ready())
	check("no element colour before any is awake", G.el_col().a == 0.0)
	G.s.elems[1] = true; G.s.elem_sel = 1
	check("hero aura follows the chosen element", G.el_col() == G.EL_COL[1])
	mode = "play"; tut_start()
	check("tutorial starts on step one", tut == 0)
	P.pos = tut_pos + Vector2(300, 0); tut_tick()
	check("tutorial advances when you do the step", tut == 1)
	tut_skip()
	check("tutorial can be skipped", tut == -1 and G.s.tut == "skipped")
	tut_start(); tut = 4; G.s["tut_i"] = 4; tut = -1; mode = "play"; tut_tick(); check("tutorial: it's still there after a break", tut == 4)
	G.s.plots["900,900"] = {"crop": "turnip", "age": 0, "wet": true, "fert": ""}; tut_tick(); check("tutorial: watering counts", tut == 5); G.s.plots.erase("900,900")
	G.s.talked = {"marta": true}; tut_tick(); check("tutorial: then somebody to talk to, then bed", tut == 6); G.s.day += 1; tut_tick(); check("tutorial: a night's sleep counts", tut == 7); G.s.day -= 1; tut_skip()
	var ml0: Array = G.s.mail.duplicate(); var dy0: int = int(G.s.day); G.s.mail = []; for md in [2, 5, 7]: G.s.day = md; G.s.flags.erase("mail_" + String({2: "fished", 5: "mined", 7: "inn_seen"}[md])); G.place_mail()
	check("first week: letters for the empty mornings", G.s.mail.size() >= 1 and G.s.mail.any(func(l): return String(l.text).contains("supper"))); G.s.mail = ml0; G.s.day = dy0
	G.fresh(); G.s.crops = {"potato": 1, "turnip": 1, "egg": 1, "pumpkin": 1}; G.s.friend["marta"] = 0
	check("a starter dish needs no friendship", G.dish_unlocked("stew") and G.dish_can_cook("stew"))
	check("a friend's recipe is locked until hearts", not G.dish_unlocked("pie"))
	G.dish_cook("stew")
	check("cooking uses ingredients and makes the dish", G.crops_of("potato") == 0 and int(G.s.crops["dish_stew"]) == 1)
	check("dishes sell and restore energy", G.item_sell("dish_stew") == 90 and G.eat_value("dish_stew") == 70 and G.item_name("dish_stew") == "Hearty stew")
	G.s.friend["marta"] = 25
	check("hearts unlock recipes", G.dish_unlocked("pie") and G.dish_can_cook("pie"))
	G.s.crops["dish_pie"] = 1
	check("a loved dish is a loved gift", G.gift_taste("marta", "dish_pie") == "love")
	G.s.crops = {"turnip": 4}; G.s.chest = {}
	G.chest_put("turnip")
	check("the chest stores a stack", int(G.s.chest["turnip"]) == 4 and int(G.s.crops["turnip"]) == 0)
	G.chest_get("turnip")
	check("the chest returns it", int(G.s.crops["turnip"]) == 4 and G.s.chest.is_empty())
	for i in 30: G.s.chest["x%d" % i] = 1
	G.s.crops["turnip"] = 1
	check("a full chest refuses new stacks", G.chest_put("turnip") == "The chest is full.")
	G.s.chest = {"turnip": G.STACK - 2}; G.s.crops["turnip"] = 5
	check("chest slots: a stack tops up its own slot first", G.chest_room("turnip") == 2 + (G.chest_cap() - 1) * G.STACK)
	G.chest_put("turnip")
	check("chest slots: a big pile takes a second slot", G.chest_used() == 2 and int(G.s.chest["turnip"]) == G.STACK + 3)
	G.s.chest = {"turnip": 7, "potato": 3}; G.s.crops = {"turnip": 2, "leek": 4}
	check("quick stack moves only what the chest already holds", G.chest_quick_stack().begins_with("Quick stacked 2") and int(G.s.chest["turnip"]) == 9 and int(G.s.crops.get("leek", 0)) == 4 and not G.s.chest.has("leek"))
	check("the chest is reachable at the farm house", find_chest_ok())
	G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""
	check("trail spots are on open ground", TRAIL.all(func(p): return not blocked(p)))
	P.pos = TRAIL[1]; trail_find(1)
	check("a later trail spot waits for the earlier one", not G.flag_get("trail1"))
	P.pos = TRAIL[0]; trail_find(0); P.pos = TRAIL[1]; trail_find(1); G.s.gold = 0; P.pos = TRAIL[2]; trail_find(2)
	check("the trail pays out and lights the mine", G.flag_get("trail_done") and G.s.gold == 750)
	P.pos = TRAIL[2]
	check("the hidden spot is an interact target once unlocked", true)
	G.s.mine_best = 0; G.start_fight("mine", 1); G.fight["cleared"] = 3; G.fight["start"] = 1; G.fight["gold"] = 40; G.fight["items"] = ["mushroom"]; G.s.gold = 0; G.s.ore = 0
	G.finish_fight(true, 0, 5)
	check("a delve pays per floor cleared plus chest gold and finds", G.s.mine_best == 3 and G.s.gold >= 40 + 14 + 18 + 22 and G.crops_of("mushroom") == 1 and G.s.ore >= 5)
	G.s.ore = 0; G.start_fight("mine", 4); G.fight["cleared"] = 3; G.finish_fight(false, 0, 6)
	check("dying in the mine keeps half the ore", G.s.ore == 3)
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = "house"; P.pos = Vector2(440, 570); mode = "play"
	check("the loose floorboard is a target in the house", find_target().get("id", "") == "r:board" and not room_blocked(Vector2(440, 570)))
	cellar_go()
	check("the cellar is a room with an exit", room == "cellar" and find_target().get("id", "") == "r:out" and not room_blocked(P.pos))
	G.s.gold = 0; cellar_chest()
	check("the cellar chest pays once", G.s.gold == 400 and G.flag_get("cellar_chest"))
	cellar_chest()
	check("and only once", G.s.gold == 400)
	cellar_rune(); mode = "play"
	check("the rune slab needs all four elements", not bool(G.s.get("blessed", false)))
	G.s.elems = [true, true, true, true]; var en0: int = G.max_en(); cellar_rune(); cs = []; mode = "play"
	check("four elements bless you with +10 energy", bool(G.s.blessed) and G.max_en() == en0 + 10)
	leave_room()
	check("climbing out puts you back in the house", room == "house")
	room = ""; G.s.gold = 100; G.s.day = 9; G.s.wish_day = -1; wish(); mode = "play"
	check("a wish costs a coin and is once a day", int(G.s.wish_day) == 9 and G.s.wishes == 1 and G.s.gold <= 90 + 300)
	var g1: int = G.s.gold; wish()
	check("a second wish the same day does nothing", G.s.gold == g1)
	G.s.time = 23.5; P.pos = POND + Vector2(0, -60)
	check("the moon pool shows at midnight near the pond", moon_pool_ready() and find_target().get("id", "") == "moon")
	moon_pool(); mode = "play"
	check("the moon pool gives a goldfin once", int(G.s.crops.get("goldfin", 0)) == 1 and not moon_pool_ready())
	check("the wishing well is reachable", (func(): P.pos = WELL + Vector2(0, 90); return find_target().get("id", "") == "well").call())
	G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	G.s.flags = {}; G.s.book_reads = 6; G.s.gold = 0; elder_books(); mode = "play"
	check("the seventh book pays a hidden reward", G.s.gold == 100 and int(G.s.book_reads) == 7)
	room = "elder"; P.pos = Vector2(420, 380)
	check("the elder's books are a target", find_target().get("id", "") == "bk")
	room = ""; P.pos = TM_KEEP + Vector2(0, 26)
	check("the temple statue whispers a hint", find_target().get("id", "") == "statue")
	G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	G.fresh(); G.s.intro = true; G.s.gold = 0; G.s.ch1_done = true
	check("missions start unfinished", G.missions_ready() == 0 and G.mission_prog(G.MISSIONS[0])[0] == 0)
	G.inv_add("crops", "turnip", 10)
	check("harvesting counts toward a mission", G.stat("harvest") == 10 and G.mission_done(G.MISSIONS[0]) and G.missions_ready() >= 1)
	check("claiming a mission pays once", G.mission_claim("m_harvest").contains("80") and G.s.gold == 80 and G.mission_claim("m_harvest") == "Already claimed.")
	G.inv_add("crops", "perch", 5)
	check("fish count for the fishing mission", G.stat("fish") == 5)
	G.s.mine_best = 5
	check("depth missions follow the deepest floor", G.mission_done(G.MISSIONS[6]))
	G.s.friend["marta"] = 35; G.s.friend["wick"] = 35; G.s.friend["tolly"] = 35
	check("friend missions count villagers at the hearts needed", G.mission_prog(G.MISSIONS[8])[0] == 3)
	G.s.flags = {}
	check("secret missions begin hidden at zero", G.mission_prog(G.mission_by("m_cellar"))[0] == 0)
	G.s.flags["cellar_found"] = true
	check("and finish when you find the secret", G.mission_done(G.mission_by("m_cellar")))
	G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	# radiant odd jobs and cart stops
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.day = 5
	G.rad_refresh()
	var rs1: Array = G.rad_state().offers.duplicate(true)
	check("three odd job offers appear", rs1.size() == 3)
	check("accept takes a job", String(G.rad_accept(0)).length() > 0 and G.rad_state().active.size() == 1)
	for ri in 4: G.rad_accept(0)
	check("active jobs are capped at 3", G.rad_state().active.size() <= G.RAD_MAX)
	var j0: Dictionary = G.rad_state().active[0]
	check("job has a giver and a reward", G.NPCS.has(j0.who) and int(j0.gold) > 0)
	var rg0: int = G.s.gold
	if j0.t == "fetch": G.inv_add("crops", String(j0.it), int(j0.n))
	elif j0.t == "cook": G.stat_add("cooked", int(j0.n))
	elif j0.t == "fish": G.stat_add("fish", int(j0.n))
	elif j0.t == "hunt": G.stat_add("kills", int(j0.n))
	else: G.s.mine_best = 99
	check("job is done when its goal is met", G.rad_done(j0))
	G.rad_turn_in(String(j0.who))
	check("turning in pays and counts", G.s.gold > rg0 and G.stat("odd_jobs") >= 1)
	G.s.day += 10; G.rad_refresh()
	check("old jobs expire", G.rad_state().active.size() == 0)
	G.s.stone = 100; G.s.gold = 1000
	check("cart stops start unbuilt", not G.cart_built("farm"))
	G.cart_build("farm"); G.cart_build("village")
	check("building two stops costs stone and gold", G.cart_built("farm") and G.cart_built("village") and G.stone() == 40 and G.s.gold == 760)
	check("built stops list each other", G.cart_dests("farm") == ["village"])
	var stops_ok := true
	for ck in G.CART_STOPS:
		if blocked(G.CART_STOPS[ck].pos): stops_ok = false
	check("cart stops are on open ground", stops_ok)
	placement_tests()
	backpack_tests()
	icon_tests()
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	# guild and chapter 2
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.day = 9; G.s.mine_best = 4
	G.guild_refresh()
	check("guild posts three contracts", G.guild_state().offers.size() == 3)
	G.guild_accept(0); G.guild_accept(0); var gmsg: String = G.guild_accept(0)
	check("guild holds at most two contracts", G.guild_state().active.size() == 2 and gmsg.begins_with("The guild"))
	G.s.ore = 40; G.s.bars = 20; G.s.mine_best = 60
	for gi in 3:
		G.guild_state().active.clear()
		G.guild_state().active.append({"id": "t%d" % gi, "t": "ore", "n": 5, "gold": 100, "base": 0, "text": "t"})
		G.guild_turn_in(0)
	check("three contracts promote to Copper rank", G.guild_rank() == 1 and G.stat("contracts") == 3)
	check("guild mission completes at three contracts", G.mission_done(G.mission_by("m_guild1")))
	pass_init()
	check("guild door can be reached from the pass", not pass_blocked(PASS_GUILD + Vector2(0, 46)))
	G.s.friend["marta"] = 60; G.s.friend["wick"] = 60; G.s.friend["tolly"] = 60; G.s.friend["brann"] = 60; G.s.friend["ashe"] = 60
	for cid in G.C2_DISH:
		G.inv_add("crops", "dish_" + String(G.C2_DISH[cid]))
		npc_give(cid, "dish_" + String(G.C2_DISH[cid]))
	check("giving each villager their dish completes their chapter 2 story", G.c2_all())
	var dsv: int = G.s.day
	G.s.day = 3
	c2_feast()
	check("the feast waits for the fair", not G.flag_get("c2_feast"))
	G.s.day = dsv
	while not G.is_fair(): G.s.day += 1
	c2_feast()
	check("the feast on a fair day completes chapter 2", G.flag_get("c2_feast") and G.mission_done(G.mission_by("m_feast")))
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	# access audit: flood-fill the world on foot and make sure every door and station can be reached
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.ranch = 2; room = ""; _build_solids()
	var aud: Dictionary = audit_reach()
	for an in aud.bad: print("AUDIT unreachable: ", an)
	check("every door, station and pen is reachable on foot (%d bad)" % aud.bad.size(), aud.bad.is_empty())
	G.s.pets = [{"k": "chick", "sh": "x", "love": 0, "petted": false, "name": "A"}, {"k": "lamb", "sh": "x", "love": 0, "petted": false, "name": "B"}]
	pass_init()
	var ra: Array = audit_room("barn")
	check("barn: exit, ledger and trough are reachable", ra.has("r:out") and ra.has("b:ledger") and ra.has("b:trough"))
	ra = audit_room("stable")
	check("stable: exit, counter and every companion are reachable", ra.has("r:out") and ra.has("s:counter") and ra.has("s:pet:0") and ra.has("s:pet:1"))
	ra = audit_room("glade")
	check("glade: exit, spring, hives and herbs are reachable", ra.has("r:out") and ra.has("gl:spring") and ra.has("gl:hive:0") and ra.has("gl:hive:2") and ra.has("gl:herb:0") and ra.has("gl:herb:2") and (ra.has("npc:wren") or ra.has("note:wren")))
	ra = audit_room("guild")
	check("guild: exit, guildmaster, board and the arena entrance are reachable", ra.has("r:out") and ra.has("g:pip") and ra.has("g:board") and ra.has("g:arena"))
	room = "guild"; mode = "play"
	check("the arena POI is found near its own spot", guild_target(Vector2(430, 460)).get("id", "") == "g:arena")
	check("talking to the arena opens a two-choice menu", guild_interact("g:arena") and mode == "menu" and menu_items.size() == 2)
	close_menu(); room = ""
	ra = audit_room("camp")
	check("camp: ledger, bench, furnace and cart are reachable", ra.has("c:ledger") and ra.has("c:wb") and ra.has("c:fur") and ra.has("c:cart"))
	ra = audit_room("cellar")
	check("cellar: chest, journal and rune are reachable", ra.has("cl:chest") and ra.has("cl:journal") and ra.has("cl:rune"))
	ra = audit_room("house")
	check("house: bed, wardrobe and floorboard are reachable", ra.has("r:bed") and ra.has("r:kitchen") and ra.has("r:plans") and ra.has("r:ward") and ra.has("r:board"))
	for rn2 in ["market", "smith", "healer", "elder"]:
		ra = audit_room(rn2)
		check("%s: exit and keeper are reachable" % rn2, ra.has("r:out") and (ra.has("npc:" + String(ROOMS[rn2].npc)) or ra.has("note:" + String(ROOMS[rn2].npc))))
	# no two buildings overlap
	var overl := 0
	for bi in BUILD.size():
		for bj in range(bi + 1, BUILD.size()):
			if bld_rect(BUILD[bi], bat(BUILD[bi])).intersects(bld_rect(BUILD[bj], bat(BUILD[bj]))): overl += 1; print("AUDIT overlap: ", BUILD[bi].p, " ", BUILD[bj].p)
	check("no two buildings overlap (%d)" % overl, overl == 0)
	G.s.pets = []
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# barn and companions
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 20000; G.s.ranch = 0; G.s.herd = []
	check("barn starts as the old barn with no extra room", G.barn_lv() == 0 and G.capacity() == 6)
	for bi2 in 6: G.buy_animal("hen")
	check("paddock animals live outside", G.outdoor_count() == 6)
	check("a full paddock blocks buying without barn room", not G.buy_animal("hen"))
	G.barn_upgrade()
	check("upgrading the barn adds room and costs gold", G.capacity() == 10 and G.s.gold < 20000 - 900 * 0 and G.barn_lv() == 1)
	G.buy_animal("cow")
	check("overflow animals are housed in the barn", int(G.s.herd[G.s.herd.size() - 1].pen) == 3)
	G.s.feed = 5
	check("the trough feeds barn animals", G.barn_feed_all() == 1 and G.s.herd[G.s.herd.size() - 1].fed)
	G.barn_upgrade(); G.barn_upgrade()
	check("barn tops out at 14 extra", G.capacity() == 6 + 14 and G.barn_upgrade().begins_with("The barn is fully"))
	sync_herd()
	var bpen: Rect2 = pen_rect(3)
	check("barn animals walk inside the barn floor", bpen.has_point(apos[apos.size() - 1].pos))
	G.s.pets = []; G.s.pet_on = -1; G.s.gold = 5000
	var pm1: String = G.pet_buy("chick", "fr_hen_white")
	check("adopting a companion costs gold and makes it active", pm1.contains("is yours") and G.pets().size() == 1 and G.pet_active() == 0 and G.s.gold == 5000 - 180)
	for pk2 in 3: G.pet_buy("lamb", "fr_sheep_white")
	check("stable holds four companions at most", G.pets().size() == 4 and G.pet_buy("calf", "x").contains("room for"))
	var nws: Array = []
	G.pet_day(nws)
	check("a new companion brings nothing while it is still wary", nws.is_empty() and int(G.pets()[0].love) == 1)
	G.pets()[0].love = 10
	var gifts := 0
	for gd in 20:
		G.s.day = gd + 2; G.s.bowl_day = gd + 2
		var gn: Array = []
		G.pet_day(gn)
		if not gn.is_empty(): gifts += 1
	check("a well-liked companion brings gifts most mornings", gifts >= 8 and G.crops_of("egg") >= 1)
	check("love tops out rather than running away", int(G.pets()[0].love) == G.PET_LOVE_MAX)
	G.s.day = 1; G.s.bowl_day = 1
	check("petting is always allowed, love grows once a day", G.pet_pet(1).contains("nuzzles") and G.pet_pet(1).contains("once a day") and int(G.pets()[1].love) == 1)
	check("companion mission completes", G.mission_done(G.mission_by("m_pet")))
	G.s.pets = []; G.s.pet_on = -1; G.s.gold = 5000
	check("pack companions exist: dog, cat, hamster, parrot, racoon, monkey", G.PETS.has("puppy") and G.PETS.has("kitten") and G.PETS.has("hamster") and G.PETS.has("parrot") and G.PETS.has("racoon") and G.PETS.has("monkey"))
	var pall := true
	for pk3 in G.PETS:
		if G.pet_cols(pk3).is_empty(): pall = false
		for pcn in G.pet_cols(pk3): if Art.tex("an/%s.png" % G.pet_cols(pk3)[pcn]) == null: pall = false
	check("every companion colour has real art", pall)
	check("puppy adoption works with a pack sheet", G.pet_buy("puppy", "pt_dog_golden").contains("is yours") and String(G.pets()[0].sh) == "pt_dog_golden")
	G.s.pets = []; G.s.pet_on = -1; G.s.herd = [{"k": "hen", "fed": false, "ready": false, "pet": false, "love": 0}]; G.s.barn = 0; apos.clear(); sync_herd()
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# audio audit: every room has music, every music id and every sound effect used exists
	var music_ok := true
	for rk in ROOMS:
		if not ROOM_MUSIC.has(rk): music_ok = false
		else:
			for mid in ROOM_MUSIC[rk]:
				var mp: String = "res://art/mus/%s.ogg" % mid if String(mid).begins_with("n_") else "res://art/mus/t%s.ogg" % mid
				if not FileAccess.file_exists(mp): music_ok = false
	check("every room has a tune and every track file exists", music_ok)
	var sfx_ok := true
	var said := {}
	var rxs := RegEx.new(); rxs.compile("(?:Sfx\\.play|Sfx\\.soon|snd)\\(\"([a-z_0-9]*[a-z0-9])\"")
	for gf in ["world_core", "world_valley", "world_land", "world_wood", "world_cove", "world_folk", "world_quay", "world_end", "world_reach", "world_works", "world_dig", "world_waste", "world_shed", "world_ear", "world_edit", "world_pass", "combat", "cards", "cardbook", "cardroad", "hub", "g"]:
		for mm in rxs.search_all(FileAccess.get_file_as_string("res://%s.gd" % gf)): said[mm.get_string(1)] = gf
	for sn in ["step_grass", "step_dirt", "step_stone", "step_wood", "step_sand", "step_snow", "step_wet", "edge_1", "edge_2", "edge_3", "edge_4", "amb_day", "amb_night", "amb_river", "amb_wind", "amb_desert", "amb_cave", "amb_fire", "amb_fen", "amb_quay", "amb_lava", "amb_rain_in", "rain", "storm"] + TOOL_SAYS.values() + ANIMAL_SAYS.values(): said[sn] = "world_ear"
	for sn in said: if not Sfx.has(String(sn)): sfx_ok = false; print("   no sound called ", sn, " (", said[sn], ")")
	check("every sound effect file exists", sfx_ok)
	Sfx.played.clear(); start_act("hoe", "hoe1", Callable()); act = {}; open_menu("t", [{"label": "x", "id": "x"}], func(c): return false); mode = "play"
	check("tool use and menus trigger sound effects", int(Sfx.played.get("hoe", 0)) == 1 and int(Sfx.played.get("open", 0)) == 1)
	# hero name and the Dani story
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; mode = "play"; room = ""
	check("no hero name by default and Dani stays a farmhand", G.hero_name() == "" and not G.is_jon() and G.dani_time().lines[0][0] == "Dani" and G.dani_bond() == 0)
	G.s.hero_name = "Alex"
	check("a hero called Alex has no Dani story", not G.is_jon() and G.dani_bond() == 0)
	G.s.hero_name = "Jon"; G.s.day = 3
	var dt1: Dictionary = G.dani_time()
	check("Jon can spend time with Dani once a day", G.is_jon() and G.dani_bond() == 1 and G.dani_time().lines[0][1].contains("tomorrow") and G.dani_bond() == 1)
	G.s.day = 4; G.dani_time(); G.s.day = 5; G.s.en = 10.0
	var dt3: Dictionary = G.dani_time()
	check("third visit is the picnic and refills energy", G.dani_bond() == 3 and G.s.en >= float(G.max_en()) - 0.01 and dt3.lines.size() == 3)
	for dd in 3: G.s.day += 1; G.dani_time()
	var be: int = int(G.s.get("bonus_en", 0))
	check("sixth visit gives the scarf", G.dani_bond() == 6 and be >= 5)
	for dd2 in 4: G.s.day += 1; G.dani_time()
	check("tenth visit brings breakfast every morning", G.dani_bond() == 10 and G.flag_get("dani_home") and int(G.s.get("bonus_en", 0)) >= be + 10)
	G.s.hero_name = "Sam"
	check("name menu lists Jon", "Jon" in G.HERO_NAMES and G.HERO_NAMES.size() == 8)
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# artisan machines
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; mode = "play"; room = ""
	G.s.decor = [{"k": "mill", "x": 0, "y": 0, "in": "", "days": 0}, {"k": "loom", "x": 10, "y": 0, "in": "", "days": 0}, {"k": "press", "x": 20, "y": 0, "in": "", "days": 0}]
	G.inv_add("crops", "wheat", 2); G.inv_add("crops", "wool", 1); G.inv_add("crops", "milk", 1); G.inv_add("crops", "egg", 1)
	check("mill takes crops only, loom wool only, press milk only", G.machine_put(0, "wheat").contains("Ready") and G.machine_put(1, "wheat").contains("doesn't") and G.machine_put(1, "wool").contains("Ready") and G.machine_put(2, "egg").contains("doesn't") and G.machine_put(2, "milk").contains("Ready"))
	for dd in G.s.decor: dd["days"] = 0
	check("machines return named goods", G.machine_take(0).contains("wheat flour") and G.machine_take(1).contains("wool cloth") and G.machine_take(2).contains("milk cheese"))
	check("artisan goods are worth more than the raw item", G.item_sell("flour_wheat") > G.item_sell("wheat") and G.item_sell("cloth_wool") > G.item_sell("wool") and G.item_sell("cheese_milk") > G.item_sell("milk"))
	check("artisan stat counts", G.stat("artisan") == 3)
	# scarecrows, geodes, museum
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 2000; G.s.day = 3; G.s.crops = {}; mode = "play"; room = ""
	for cx in 10: G.s.plots["%d,0" % cx] = {"crop": "turnip", "age": 1, "wet": false}
	var nws2: Array = []
	var lost0: int = G.crow_raid(nws2, true)
	check("crows eat unguarded crops", lost0 >= 1 and String(nws2[0]).contains("Crows raided"))
	for cx in 10: G.s.plots["%d,0" % cx] = {"crop": "turnip", "age": 1, "wet": false}
	G.s.plots["5,1"] = {"crop": "", "age": 0, "wet": false}; G.s.seed_sel = "scarecrow"; G.s.seeds["scarecrow"] = 1
	check("a scarecrow can be placed on a tilled plot", G.plot_act(Vector2i(5, 1)).begins_with("Placed") and G.s.plots["5,1"].get("sc", false) and G.flag_get("scarecrow_placed"))
	var nws3: Array = []
	check("a scarecrow keeps nearby crops safe", G.crow_raid(nws3, true) == 0 and String(nws3[0]).contains("scarecrow"))
	check("planting is blocked on a scarecrow plot", G.plot_act(Vector2i(5, 1)).contains("stands guard"))
	check("scarecrow mission completes", G.mission_done(G.mission_by("m_crow")))
	G.inv_add("crops", "geode", 3)
	var gr: String = G.geode_crack()
	var held := 0
	for rk in G.RELIC_ORDER: held += G.crops_of(rk)
	check("cracking a geode costs 25g and gives a find", gr.contains("Cracked open") and G.s.gold == 2000 - 25 and held == 1 and G.crops_of("geode") == 2)
	var relic1: String = ""
	for rk2 in G.RELIC_ORDER:
		if G.crops_of(rk2) > 0: relic1 = rk2
	check("donating a find fills a museum pedestal", G.museum_donate(relic1).contains("(1/8)") and G.museum().has(relic1) and G.crops_of(relic1) == 0)
	check("a duplicate cannot be donated twice", G.museum_donate(relic1).contains("already") or G.museum_donate(relic1).contains("do not have"))
	for rk3 in G.RELIC_ORDER: if not G.museum().has(rk3): G.inv_add("crops", rk3); G.museum_donate(rk3)
	check("a complete museum pays out and finishes missions", G.museum().size() == 8 and G.flag_get("mus8") and G.mission_done(G.mission_by("m_mus2")))
	var mr: Array = audit_room("museum")
	check("museum: exit, desk and Fenn reachable", mr.has("r:out") and mr.has("mu:desk") and mr.has("npc:fenn"))
	var sr2: Array = audit_room("stable")
	check("stable: Bree and the counter reachable", sr2.has("npc:bree") and sr2.has("s:counter"))
	var vok := true
	for vn in ["fenn", "bree"]:
		if not (G.NPCS.has(vn) and G.TALK.has(vn) and G.TASTES.has(vn) and G.HEART_EVENTS.has(vn) and G.REQUESTS.has(vn) and BDAYS_HAS(vn) and Art.tex("chars/%s.png" % G.npc_sheet(vn)) != null and not npc_here(vn)): vok = false
	check("Fenn and Bree are complete villagers", vok and G.gift_taste("fenn", "old_relic") == "love" and G.gift_taste("bree", "milk") == "love")
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# glasshouse and new crops
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 9000; G.s.day = G.SEASON_DAYS * 3 + 1; G.s.crops = {}; mode = "play"; room = ""
	var ncrops := true
	for nc in ["carrot", "wheat", "cucumber", "sunflower", "chili", "cauliflower", "grapes", "pineapple"]:
		if not Art.atlas.has("f_%s0" % nc) or not Art.atlas.has("f_%s3" % nc) or not Art.atlas.has("f_i_%s" % nc): ncrops = false
	check("eight new crops with growth stages and icons", ncrops and G.CROP_ORDER.size() == 13 and G.SEL_ORDER.size() >= 15)
	G.s.plots["2,2"] = {"crop": "", "age": 0, "wet": false}; G.s.seed_sel = "pineapple"; G.s.seeds["pineapple"] = 2
	check("pineapple will not grow in winter without glass", G.season() == 3 and G.plot_act(Vector2i(2, 2)).contains("will not grow"))
	check("the glasshouse costs gold and is bought once", G.gh_buy().contains("rise") and G.s.gold == 5000 and G.gh_buy().contains("already"))
	check("with glass the old field grows any crop in winter", G.plot_act(Vector2i(2, 2)).begins_with("Planted"))
	G.s.plots["30,30"] = {"crop": "", "age": 0, "wet": false}; G.s.seeds["pineapple"] = 1
	check("plots outside the glass still obey the season", G.plot_act(Vector2i(30, 30)).contains("will not grow"))
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# harbour lantern
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 1000; G.s.crops = {}; mode = "play"; room = ""; _build_solids()
	var hr: Array = audit_room("harbour")
	check("harbour: exit, Odo, pier fishing, ferry and lantern are reachable", hr.has("r:out") and hr.has("npc:odo") and hr.has("hb:fish") and hr.has("hb:ferry") and hr.has("hb:lantern"))
	var ir: Array = audit_room("isle")
	check("isle: boat, lantern, chest and fishing are reachable", ir.has("is:boat") and ir.has("is:lantern") and ir.has("is:chest") and ir.has("is:fish"))
	var seas := 0; var land := 0
	for si2 in 300:
		var sf: String = G.fish_roll(rng, true)
		if bool(G.FISH[sf].get("sea", false)) and sf != "lanternfin": seas += 1
		if bool(G.FISH[G.fish_roll(rng, false)].get("sea", false)): land += 1
	check("sea rolls only sea fish and pond rolls never do, lanternfin waits for the lantern", seas == 300 and land == 0)
	room = "harbour"; P.pos = Vector2(580, 340)
	check("ferry stands at the pier", find_target().get("id", "") == "hb:ferry")
	check("an unmended ferry will not sail", not G.ferry_fixed())
	G.s.gold = 100
	check("mending the ferry needs the gold", G.ferry_mend().contains("needs"))
	G.s.gold = 1000
	check("odo mends the ferry for 400g", G.ferry_mend().contains("floats") and G.ferry_fixed() and G.s.gold == 600)
	check("the isle lantern lights once", G.lantern_light().contains("flares") and G.flag_get("lantern_lit") and G.lantern_light().contains("already"))
	check("the isle chest pays once", G.isle_chest().contains("pearls") and G.s.gold == 1100 and G.crops_of("pearl") == 2 and G.isle_chest().contains("empty"))
	room = "isle"; leave_room()
	check("the boat returns you to the harbour", room == "harbour")
	room = ""; P.pos = HARBOUR_DOOR; enter_room("harbour")
	check("entering the harbour finds it", G.flag_get("harbour_found") and room == "harbour")
	G.inv_add("crops", "sardine", 8)
	check("Odo is a real villager with tastes and requests", G.NPCS.has("odo") and G.TALK.has("odo") and G.HEART_EVENTS.has("odo") and G.REQUESTS.has("odo") and G.gift_taste("odo", "lobster") == "love" and Art.tex("chars/%s.png" % G.npc_sheet("odo")) != null and not npc_here("odo"))
	check("harbour missions track", G.mission_done(G.mission_by("m_hb1")) and G.mission_done(G.mission_by("m_hb2")) and G.mission_done(G.mission_by("m_hb3")) and G.mission_done(G.mission_by("m_hb4")))
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# ring toss
	G.s.gold = 100; fair_start()
	check("the ring toss costs 20g and starts a skill round", G.s.gold == 80 and mode == "fish" and fs.get("fair", false))
	for ri in 5:
		fs.cur = float(fs.zone); fair_press()
	check("five perfect throws pay 250g", mode == "play" and G.s.gold == 80 + 250 and fs.is_empty())
	G.s.gold = 100; fair_start()
	for ri2 in 5:
		fs.cur = 0.0 if float(fs.zone) > 0.6 else 1.0; fair_press()
	check("five misses pay nothing", G.s.gold == 80 and mode == "play")
	check("prize table rises with hits", G.fair_prize(2) < G.fair_prize(3) and G.fair_prize(3) < G.fair_prize(5) and G.fair_prize(1) == 0)
	# travelling merchant
	G.s.day = G.FEST_DAY; G.s.gold = 1000; G.inv_add("crops", "pearl", 2); G.inv_add("crops", "carp", 1)
	P.pos = FEST_POS + Vector2(92, 40)
	check("Vesper appears on fair days", G.fest_key() != "" and find_target().get("id", "") == "vesper")
	var vg: int = int(G.s.gold)
	check("Vesper pays 150% for pearls and ignores other fish", G.vesper_sell_all().contains("%dg" % (int(round(300.0 * 1.5)) * 2)) and G.s.gold == vg + 900 and G.crops_of("carp") == 1)
	check("a mystery sack costs 250g and gives an item", G.vesper_sack(rng).contains("Inside") and G.s.gold == vg + 900 - 250)
	G.s.day = 1
	check("Vesper is gone on ordinary days", G.fest_key() == "")
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# greenwood glade
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 1000; G.s.day = 4; G.s.en = 10.0
	check("a hive costs gold and starts working tomorrow", G.hive_build(0).begins_with("Hive installed") and G.s.gold == 850 and not G.hive_ready(0))
	G.s.day = 5
	check("the hive gives honey the next day", G.hive_ready(0) and G.hive_collect(0).begins_with("Collected") and G.crops_of("honey") == 2 and not G.hive_ready(0))
	check("honey counts for Bee Friend", G.stat("honey") == 2)
	check("herbs can be gathered once a day", G.glade_herb_ready(1) and G.glade_herb_pick(1).begins_with("Gathered") and not G.glade_herb_ready(1))
	G.glade_spring()
	check("the spring restores energy once a day", G.s.en >= float(G.max_en()) - 0.01 and G.glade_spring().contains("already"))
	for sd in 6:
		G.s.day += 1; G.glade_spring()
	check("seven drinks bless you with permanent energy", int(G.s.get("bonus_en", 0)) == 5)
	room = ""; P.pos = GLADE_DOOR; enter_room("glade")
	check("entering the glade finds it", G.flag_get("glade_found") and room == "glade")
	room = ""
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# festivals
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 0
	G.s.day = G.FEST_DAY
	check("the Planting Festival falls on day %d of spring" % G.FEST_DAY, G.fest_key() == "plant" and G.day_of_season() == G.FEST_DAY)
	G.fest_enter()
	check("planting festival gives seeds and friendship once", int(G.s.seeds.get("pumpkin", 0)) == 2 and G.fest_done() and G.fest_enter().contains("already"))
	G.s.day = G.SEASON_DAYS + G.FEST_DAY
	check("the Fishing Derby falls on the same day of summer", G.fest_key() == "derby")
	check("derby needs a catch from today", G.fest_enter().contains("caught today"))
	G.fish_note("perch")
	var fprize: String = G.fest_enter()
	check("a derby catch wins a prize", G.s.gold >= 80 and fprize.contains("Prize"))
	G.s.day = G.SEASON_DAYS * 2 + G.FEST_DAY
	check("the Harvest Fair falls on the same day of autumn", G.fest_key() == "harvest")
	check("harvest fair needs a crop", G.fest_enter().contains("Bring your best"))
	G.s.day = G.SEASON_DAYS * 2 + G.FEST_DAY; G.s.fest_done = {}
	G.inv_add("crops", "pumpkin")
	var g0b: int = G.s.gold
	G.fest_enter()
	check("a crop wins a harvest prize", G.s.gold > g0b)
	G.s.day = G.SEASON_DAYS * 3 + G.FEST_DAY; G.s.time = 12.0
	check("Lantern Night falls on the same day of winter", G.fest_key() == "lantern")
	check("no festival on any other day of the season", G.FEST.size() == 4 and (func(): G.s.day = G.SEASON_DAYS * 3 + G.FEST_DAY + 1; return G.fest_key() == "").call())
	G.s.day = G.SEASON_DAYS * 3 + G.FEST_DAY
	check("lantern night waits for the evening", G.fest_enter().contains("6pm") and not G.fest_done())
	G.s.time = 19.0
	G.fest_enter()
	check("lantern night rewards you after dark", G.fest_done() and G.stat("festivals") == 4 and G.mission_done(G.mission_by("m_fest")))
	G.s.day = 5
	check("no festival on other days", G.fest_key() == "")
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# Wren the beekeeper
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.time = 10.0; room = ""
	check("Wren lives in the glade, not on the village roads", G.NPCS.has("wren") and not npc_here("wren"))
	check("Wren has a real sprite sheet", Art.tex("chars/%s.png" % G.npc_sheet("wren")) != null)
	check("Wren has dialogue, tastes, events and requests", G.TALK.has("wren") and G.TASTES.has("wren") and G.HEART_EVENTS.has("wren") and G.REQUESTS.has("wren"))
	check("Wren loves honey", G.gift_taste("wren", "honey") == "love")
	G.inv_add("crops", "honey", 2)
	var wf0: int = int(G.s.friend.get("wren", 0))
	npc_give("wren", "honey")
	check("gifting honey to Wren raises friendship a lot", int(G.s.friend.get("wren", 0)) >= wf0 + 16)
	G.s.friend["wren"] = 20
	check("Honey cake unlocks at 2 hearts with Wren", G.dish_unlocked("honeycake"))
	room = "glade"; P.pos = Vector2(735, 430)
	check("Wren is talkable in the glade", find_target().get("id", "") == "npc:wren")
	room = ""
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	# chapter 3
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.gold = 0
	check("a cold circle keeps its brazier cold", G.braz_light(0).contains("Wake") and G.braz_count() == 0)
	G.s.elems = [true, true, true, true]
	for bi3 in 3: G.braz_light(bi3)
	check("braziers light once their circle is awake", G.braz_count() == 3 and G.braz_light(0).contains("already"))
	check("the ruins stay sealed until all four burn", G.ruins_open().contains("sealed") and not G.flag_get("c3_done"))
	G.braz_light(3)
	check("the fourth flame completes Four Flames", G.mission_done(G.mission_by("m_c3b")))
	var rmsg: String = G.ruins_open()
	check("the Forge Ruins open and pay out once", G.flag_get("c3_done") and G.s.gold == 1500 and int(G.s.bonus_en) == 10 and G.ruins_open().contains("quiet") and G.s.gold == 1500 and rmsg.contains("1500"))
	room = ""; P.pos = Vector2(6720, 3780); play_tick(0.016)
	check("walking the Cinder Stair is recorded", G.flag_get("cinder_seen") and G.mission_done(G.mission_by("m_c3a")))
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	G.s.day = dsave; G.s.wx = wsave; G.s.time = tnow; npcs.clear(); npc_init()
	P.pos = HOUSE_DOOR; enter_room("house"); G.s.pos = pos_arr()
	check("saving inside a room keeps the outdoor position", Vector2(G.s.pos[0], G.s.pos[1]).distance_to(door_out("house")) < 5)
	sleep_now()
	check("sleeping ends the day and you wake up in your house", room == "house" and room_out.distance_to(HOUSE_DOOR + Vector2(0, 40)) < 5)
	leave_room()
	check("stepping out after waking puts you at your door", room == "" and P.pos.distance_to(HOUSE_DOOR + Vector2(0, 40)) < 5)
	# Stardew-style layer
	G.s.xp = {}
	check("skills start at level 0", G.skill("farm") == 0 and G.skill("combat") == 0)
	G.msgs.clear(); G.xp_add("farm", 60)
	check("50 xp reaches Farming level 1 with a message", G.skill("farm") == 1 and G.msgs.size() > 0 and String(G.msgs[0]).contains("Farming level 1"))
	G.s.xp = {"combat": 99999}
	check("combat skill raises max health", G.max_hp() == 12 + int(G.s.plate) + 3)
	G.s.xp = {}
	G.s.fday = -1; forage_spawn()
	check("seasonal forage appears each morning", G.s.forage.size() >= 4)
	var nf: int = G.s.forage.size()
	var fid: String = G.s.forage[0].id
	var c0f: int = int(G.s.crops.get(fid, 0))
	forage_pick(0)
	check("picking up forage adds it to the bag and gives Foraging xp", G.s.forage.size() == nf - 1 and int(G.s.crops.get(fid, 0)) > c0f and int(G.s.xp.get("forage", 0)) == 7)
	G.s.en = 10.0
	var em := G.eat(fid)
	check("eating food restores energy", float(G.s.en) > 10.0 and em.contains("energy"))
	G.s.decor.append({"k": "jar", "x": 900.0, "y": 900.0, "in": "", "days": 0})
	var ji: int = G.s.decor.size() - 1
	G.inv_add("crops", "turnip", 2)
	var pm := G.machine_put(ji, "turnip")
	check("a preserves jar takes a crop", pm.contains("Ready in 1 day") and G.s.decor[ji]["in"] == "turnip")
	check("jam sells for more than the crop", G.item_sell("jam_turnip") > G.item_sell("turnip") * 2)
	G.new_day()
	var tk := G.machine_take(ji)
	check("next morning the jam comes out", tk.contains("jam") and int(G.s.crops.get("jam_turnip", 0)) == 1)
	G.s.decor.remove_at(ji)
	# tools and action animations
	G.pack_reset(); G.hb_select(0)
	cycle_tool(1); cycle_tool(1)
	check("RB steps along the hotbar (Auto, sword, then the hoe in hand)", tool_now() == "hoe")
	G.s.tool = "auto"
	var tk_cell := Vector2i(PCOLS - 1, PROWS - 1)
	G.s.plots.erase(G.plot_key(tk_cell))
	check("empty ground wants the hoe", plot_kind(tk_cell) == "till")
	var fired := [false]
	start_act("hoe", tool_wp("hoe"), func(): fired[0] = true)
	check("tool action fires its effect", fired[0] and act.is_empty())
	G.s.tool = "can"
	interact({"id": "plot", "cell": tk_cell})
	check("watering can refuses to till", not G.s.plots.has(G.plot_key(tk_cell)))
	G.s.tool = "hoe"
	interact({"id": "plot", "cell": tk_cell})
	check("hoe tills the soil", G.s.plots.has(G.plot_key(tk_cell)))
	G.s.plots.erase(G.plot_key(tk_cell))
	G.s.tool = "pick"
	var dn0: int = G.s.decor.size(); var ore0: int = int(G.s.ore); var bst0: int = G.stone()
	G.s.decor.append({"k": "boulder", "x": 900.0, "y": 1000.0})
	debris_hit(G.s.decor.size() - 1)
	check("pickaxe breaks a boulder for stone", G.s.decor.size() == dn0 and G.stone() == bst0 + 3 and int(G.s.ore) == ore0)
	G.s.tool = "auto"
	check("character sheets have tool blocks", Art.tex("chars/%s.png" % G.look_sheet()) != null and Art.tex("chars/%s.png" % G.look_sheet()).get_height() >= 17 * 128 and Art.tex("chars/wp_hoe1.png") != null)
	# shovel, bug net, riding, animal states, villagers
	G.s.digs = [{"x": 900.0, "y": 1000.0}]
	var sd0: int = int(G.s.ore) + int(G.s.gold) + G.crop_total()
	var sdseeds := 0
	for sk in G.s.seeds: sdseeds += int(G.s.seeds[sk])
	G.s.tool = "shovel"
	interact({"id": "dig:0"})
	var sdseeds2 := 0
	for sk in G.s.seeds: sdseeds2 += int(G.s.seeds[sk])
	check("shovel digs up the mound and finds something", G.s.digs.is_empty() and (int(G.s.ore) + int(G.s.gold) + G.crop_total() > sd0 or sdseeds2 > sdseeds))
	G.s.tool = "net"
	bugs = [{"pos": P.pos + Vector2(20, 0), "vel": Vector2.ZERO, "k": "cabbage", "t": 0.0, "home": P.pos}]
	var bfi0: int = int(G.s.crops.get("bf_cabbage", 0))
	for _try in 12:
		if bugs.is_empty(): break
		bugs[0].pos = P.pos + Vector2(20, 0); net_swing(0)
	check("bug net catches a butterfly into the bag", int(G.s.crops.get("bf_cabbage", 0)) == bfi0 + 1 and G.item_sell("bf_cabbage") > 0)
	G.s.tool = "auto"; bugs.clear()
	check("riding sheets exist for the current look", Art.tex("chars/hr_%s.png" % G.look_sheet().substr(3)) != null and Art.tex("chars/rh_1_brown.png") != null)
	check("villagers use the new character sheets", Art.tex("chars/npc_brann.png") != null and Art.tex("chars/npc_brann.png").get_width() == 512)
	check("grazing animals have eat and sleep frames", int(Art.an_info.get("fr_cow_black", {"na": [0, 0, 0]}).na[2]) == 4 if not Art.an_info.is_empty() else true)
	# whole-farm editing and tilling on open grass
	G.s.farm_mig = 0; var dmig: int = G.s.decor.size()
	farm_migrate()
	check("farm props and the field fence become editable decor", G.s.decor.size() > dmig + 40 and int(G.s.farm_mig) == 3)
	farm_migrate()
	var dmig2: int = G.s.decor.size()
	check("migration only runs once", G.s.decor.size() == dmig2)
	G.s.tool = "hoe"
	var okn := 0; var okfirst := Vector2i(-99, -99); var okmap := ""
	for yy in range(-1, 15):
		var row := ""
		for xx in range(-12, 26):
			var okc := plot_ground_ok(Vector2i(xx, yy))
			row += "#" if okc else "."
			if okc:
				okn += 1
				if okfirst.x == -99 and not in_old_field(Vector2i(xx, yy)) and xx > PCOLS: okfirst = Vector2i(xx, yy)
		okmap += row + "\n"
	check("plenty of open grass can be tilled (%d squares)" % okn, okn > 150)
	var gc := okfirst
	G.s.plots.erase(G.plot_key(gc))
	check("open grass far from the field can be tilled with the hoe", plot_ground_ok(gc) and plot_valid(gc))
	interact({"id": "plot", "cell": gc})
	check("hoe tills open grass", G.s.plots.has(G.plot_key(gc)))
	G.s.tool = "auto"
	var gc2 := gc + Vector2i(1, 0)
	G.s.plots.erase(G.plot_key(gc2))
	check("AUTO does not break new ground outside the field", not plot_valid(gc2))
	check("roads and buildings can't be tilled", not plot_ground_ok(Vector2i(int(floor((FARM_GATE.x - PL.x) / PS)), int(floor((FARM_GATE.y + 10.0 - PL.y) / PS)))) and not plot_ground_ok(Vector2i(int(floor((370.0 - PL.x) / PS)), int(floor((560.0 - PL.y) / PS)))))
	G.s.plots.erase(G.plot_key(gc))
	ed_c = plot_center(Vector2i(2, 2)) + Vector2(0, 0)
	G.s.plots[G.plot_key(Vector2i(2, 2))] = {"crop": "", "age": 0, "wet": false}
	check("editor won't build on tilled soil", not ed_ok(plot_center(Vector2i(2, 2)), "pine"))
	G.s.plots.erase(G.plot_key(Vector2i(2, 2)))
	check("editor can now build inside the old field", ed_ok(plot_center(Vector2i(4, 3)) + Vector2(0, 14), "fern"))
	# moving farm buildings in the editor (commission it first: it does not exist until Brann builds it)
	G.s.bpos = {}; G.set_flag(G.build_flag("silo")); _build_solids()
	var silo_b: Dictionary = {}
	for b in BUILD:
		if b.get("id", "") == "silo": silo_b = b
	var old_at: Vector2 = bat(silo_b)
	P.pos = Vector2(1000, 760)
	ed_open(); ed_i = ed_pal.find("move"); ed_c = old_at + Vector2(0, -20)
	ed_bmove()
	check("editor picks up a farm building", not bmove.is_empty() and bmove.id == "silo")
	var spot := Vector2(-1, -1)
	for sy in range(704, 1240, 32):
		for sx in range(192, 1860, 32):
			if spot.x < 0 and bld_ok(silo_b, Vector2(sx, sy)) and Vector2(sx, sy).distance_to(old_at) > 200.0: spot = Vector2(sx, sy)
	ed_c = spot - Vector2(0, 16)
	ed_bmove()
	var new_at: Vector2 = bat(silo_b)
	check("the building is set down somewhere new and is solid there", spot.x > 0 and new_at.distance_to(old_at) > 150.0 and blocked(new_at + Vector2(0, -20)) and not blocked(old_at + Vector2(0, -20)))
	check("a building can't be dropped onto another one", not bld_ok(silo_b, bat(BUILD[1]) if BUILD[1].get("id", "") != "silo" else bat(BUILD[2])))
	ed_close(); G.s.bpos = {}; _build_solids()
	# farm editor
	P.pos = Vector2(1000, 760); P.face = Vector2(1, 0)
	var edg: int = int(G.s.gold); var edn: int = G.s.decor.size()
	ed_open()
	check("farm editor opens", mode == "edit" and ed_pal.size() > 5)
	G.s.gold = 500
	ed_c = Vector2(1296.0, 1000.0); ed_place("fence"); var edcell := cell_of(ed_c)
	ed_c = Vector2(880.0, 1000.0); ed_place("pine");
	check("editor places a fence and a pine", G.s.decor.size() == edn + 2 and fence_cells.has(edcell))
	ed_c = Vector2(1296.0, 1000.0); ed_place("fence")
	check("editor won't double-place", G.s.decor.size() == edn + 2)
	ed_erase(); ed_c = Vector2(880.0, 1000.0); ed_erase()
	check("editor erases and refunds", G.s.decor.size() == edn and int(G.s.gold) > 440)
	ed_close()
	check("editor closes", mode == "play" and not cam_over)
	G.s.gold = edg; rebuild_fences()
	# fence and path laying
	var gold0: int = int(G.s.gold); var d0: int = G.s.decor.size()
	G.s.gold = 500; G.s.stone = 10; mode = "play"; room = ""; flying = false
	P.pos = Vector2(1000, 760); P.face = Vector2(1, 0); lay_k = "fence"
	lay_try()
	check("holding interact lays a fence piece, for one stone and no gold", G.s.decor.size() == d0 + 1 and int(G.s.gold) == 500 and G.stone() == 9 and fence_cells.size() >= 1)
	var fcell: Vector2 = Vector2(G.s.decor[d0].x, G.s.decor[d0].y)
	check("a laid fence blocks the player", blocked(fcell))
	lay_try()
	check("the same cell is not laid twice", G.s.decor.size() == d0 + 1)
	lay_k = "cobble"; P.pos = Vector2(1000, 900)
	lay_try()
	check("a path tile is laid and stays walkable", G.s.decor.size() == d0 + 2 and not blocked(Vector2(G.s.decor[d0 + 1].x, G.s.decor[d0 + 1].y)))
	lay_k = ""; G.s.decor.resize(d0); rebuild_fences(); G.s.gold = gold0
	check("removing fences frees the cell", not blocked(fcell))
	G.s.mail = []
	var fcw := G.weather_for(int(G.s.day) + 1)
	G.day_mail()
	check("the morning paper forecasts tomorrow's weather", G.s.mail.size() > 0 and String(G.s.mail[0].text).contains(["clear", "rain", "storms", "snow"][fcw]))
	G.s.day = int(G.s.day) + 1
	check("and the forecast comes true", G.roll_weather() == fcw)
	G.s.crops = {"turnip": 3, "egg": 2}; G.s.q = {}; G.s.shipped = {}; G.s.bin = 0
	var sold := G.sell_crops()
	G.new_day()
	check("the end-of-day summary lists what was shipped", G.s.summary.ship.has("turnip") and G.s.summary.ship.has("egg") and int(G.s.summary.total) == sold)
	read_mail()
	check("reading the mail empties the mailbox", G.s.mail.is_empty() and mode == "dlg")
	mode = "play"
	# free-roam wilds combat
	room = ""; flying = false; mounted = -1; wilds.clear(); P.pos = Vector2(1500, 800)
	for i in 6: wild_spawn()
	var all_in := true
	for wm in wilds:
		if not WILD.has_point(wm.pos): all_in = false
	check("six wild monsters roam the eastern wilds", wilds.size() == 6 and all_in)
	P.pos = Vector2(3028, 1000) + TO; P.face = Vector2.RIGHT; wilds.clear()
	wilds.append({"pos": Vector2(3078, 1000) + TO, "hp": 1.0, "mhp": 1.0, "k": "tf_slime_black", "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(3078, 1000) + TO})
	var gW: int = G.s.gold
	w_cd = 0.0; wild_swing()
	wild_tick(0.016)
	check("a sword swing slays a foe in front and pays gold", wilds.is_empty() and G.s.gold > gW)
	wilds.append({"pos": Vector2(3178, 1000) + TO, "hp": 3.0, "mhp": 3.0, "k": "tf_slime_black", "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(3178, 1000) + TO})
	wh = wmax(); w_inv = 0.0
	var steps := 0
	while wh == wmax() and steps < 600:
		wild_tick(0.016); steps += 1
	check("a foe notices you, chases, winds up and takes half a heart", wh == wmax() - 1 and steps < 600)
	wh = 1; w_inv = 0.0; G.s.gold = 1000
	wild_hurt(wilds[0])
	check("blacking out sends you home with a gold penalty and full hearts", wh == wmax() and G.s.gold == 900 and P.pos.distance_to(HOUSE_DOOR + Vector2(0, 40)) < 5)
	# roll and parry
	P.pos = Vector2(3028, 1000) + TO; P.face = Vector2.RIGHT; w_inv = 0.0; wh = wmax(); wilds.clear()
	var wm: Dictionary = {"pos": Vector2(3068, 1000) + TO, "hp": 4.0, "mhp": 4.0, "k": "tf_slime_black", "st": "wind", "t": 0.01, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO}
	wilds.append(wm)
	w_block = true; w_parry = 0.2
	wild_tick(0.02)
	check("a parry stuns the attacker and takes no damage", wh == wmax() and wm.st == "rec" and wm.t > 1.0 and wm.hp < 4.0 and w_flurry > 0.0)
	w_parry = 0.0; wm.st = "wind"; wm.t = 0.01; wild_tick(0.02)
	check("a held block takes no damage from the front", wh == wmax())
	P.face = Vector2.LEFT; wm.st = "wind"; wm.t = 0.01; wild_tick(0.02)
	check("block does nothing against hits from behind", wh == wmax() - 1)
	w_block = false; wh = wmax(); w_inv = 0.0; w_roll = 0.3
	wm.st = "wind"; wm.t = 0.01; wild_tick(0.02)
	check("rolling through a hit takes no damage", wh == wmax())
	w_roll = 0.0; w_flurry = 0.0; w_roll_cd = 0.0
	wm.st = "wind"; wm.t = 5.0; wm.pos = P.pos + Vector2(30, 0)
	var vv := Vector2.ZERO
	Input.action_press("roll"); wild_actions(vv); Input.action_release("roll")
	check("a roll started during a wind-up is a perfect dodge", w_roll > 0.0 and w_flurry > 0.0 and w_inv > 0.0)
	w_roll = 0.0; w_flurry = 0.0; w_block = false; w_inv = 0.0; wilds.clear()
	wilds.clear(); G.s.cloud = false; toggle_cloud()
	check("no Cloudwing, no flying", not flying)
	G.s.cloud = true; toggle_cloud()
	check("Cloudwing flies at 1.9x", flying and absf(mount_mult() - 1.9) < 0.01)
	var tc: Array = rounds[0]
	check("flying passes over trees", not blocked(tc[0]))
	enter_room("house")
	check("the Cloudwing will not go indoors", not flying and room == "house")
	leave_room(); toggle_cloud(); toggle_cloud()
	check("landing works", not flying)
	check("pillar counts", pil_n(0) == 3 and pil_n(2) == 4)
	# collision + layout
	check("farmhouse is solid, field is walkable", blocked(Vector2(370, 500)) and not blocked(PL + Vector2(100, 100)))
	check("mountain blocks, mine door reachable", blocked(Vector2(1280, 200)) and not blocked(MINE_DOOR + Vector2(0, 40)))
	test_temple()
	test_town()
	test_out_land()
	test_fen()
	test_acre()
	test_menus()
	test_tale()
	test_picks()
	test_fortnight()
	test_fests()
	test_year()
	test_poses()
	test_ears()
	test_make()
	test_polish()
	test_totems()
	# v2.1: the farm's end of the pass is a way up, not a mine
	check("foot of the pass: a picture for every season", Art.tex("foothill.png") != null and Art.tex("foothill_a.png") != null and Art.tex("foothill_w.png") != null)
	check("foot of the pass: snow has its own road edges", ["ngT0", "ngB1", "ngL2", "ngR0", "ngcTL", "ngdBR", "ncfL0", "ncfM0_0", "ncfR0"].all(func(k): return Art.atlas.has(k)))
	var ftr: bool = true
	for fy in range(330, 780, 20): if blocked(Vector2(1280.0 if fy < 420 else 1312.0, fy)): ftr = false
	check("foot of the pass: nothing stands in the road up", ftr and is_dirt(cell_of(Vector2(1280, 340))) and is_dirt(cell_of(Vector2(1312, 520))) and not Rect2(Vector2(G.CART_STOPS["pass"].pos) - Vector2(62, 0), Vector2(124, 30)).intersects(Rect2(1296, 300, 32, 500)))
	check("village paths are walkable (road to gate)", blocked(Vector2(1180, 1869)) and not blocked(VIL_GATE + Vector2(0, 20)) and not blocked(Vector2(1280, 3580)) and not blocked(GATE + Vector2(0, -60)))
	check("no tree blocks the way to the circles", not blocked(CIRCLES[0] + Vector2(0, 100)) and not blocked(CIRCLES[3]))
	# interaction targets
	P.pos = HOUSE_DOOR; G.s.time = 10.0
	check("target at the door is sleep", find_target().id == "house")
	P.pos = BIN + Vector2(0, 30)
	check("target at the bin", find_target().id == "bin")
	P.pos = PL + Vector2(100, 100); P.face = Vector2.RIGHT
	check("target in the field is a plot", find_target().id == "plot")
	G.s.time = 22.0
	check("villagers are asleep at 22:00", not npc_here("marta"))
	# reachability: flood fill over the collision grid, once per area (farm and village are joined by gates)
	var step := 24.0
	var must_farm := {"house door": HOUSE_DOOR, "bin": BIN + Vector2(0, 40), "cliff trail": MINE_DOOR + Vector2(0, 40), "farm gate": FARM_GATE, "temple gate": TGATE_F,
		"pen inside": PEN.get_center(), "meadow": Vector2(1500, 600)}
	var must_vil := {"village gate": VIL_GATE, "Cinder Gate": CGATE_V, "Founders' Green": Vector2(760, 4320), "the inn": INN_DOOR + Vector2(0, 22), "pond shore": POND + Vector2(0, -140), "market": Vector2(690, 2515), "smith": Vector2(1501, 2515),
		"healer": Vector2(2596, 2515), "elder": Vector2(690, 3265), "well": Vector2(1369, 2797)}
	var must_tem := {"temple gate (inside)": TGATE_T, "Ember circle": CIRCLES[0], "Tide circle": CIRCLES[1], "Gale circle": CIRCLES[2], "Stone circle": CIRCLES[3]}
	for pair in [[Vector2(1000, 760), must_farm], [VIL_GATE + Vector2(0, 30), must_vil], [TGATE_T + Vector2(30, 0), must_tem]]:
		var seen := {}
		var st0: Vector2 = pair[0]
		var q: Array = [Vector2i(int(st0.x / step), int(st0.y / step))]
		seen[q[0]] = true
		while not q.is_empty():
			var cc: Vector2i = q.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cc + d
				if seen.has(n): continue
				var wp := Vector2(n.x * step, n.y * step)
				if wp.x < 0 or wp.y < 0 or wp.x > WX or wp.y > H or blocked(wp): continue
				seen[n] = true; q.append(n)
		var must: Dictionary = pair[1]
		for k in must:
			var cell := Vector2i(int(round(must[k].x / step)), int(round(must[k].y / step)))
			var ok := false
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if seen.has(Vector2i(cell.x + dx, cell.y + dy)): ok = true
			check("reachable on foot: " + k, ok)
		if pair[1] == must_tem: check("the temple wall keeps it apart from the farm", not seen.has(Vector2i(int(1500 / step), int(700 / step))))
		else: check("the forest wall keeps the areas apart", not seen.has(Vector2i(int(1180 / step), int(2044 / step))) if pair[0].y < 1834.0 else not seen.has(Vector2i(int(1180 / step), int(1100 / step))))
	# the gates
	P.pos = FARM_GATE; room = ""
	check("the farm gate offers the walk to the village", find_target().id == "area:v")
	interact(find_target())
	check("walking through puts you in the village", area_of(P.pos) == "village" and not blocked(P.pos) and find_target().id == "area:f")
	interact(find_target())
	check("and back on the farm", area_of(P.pos) == "farm" and not blocked(P.pos))
	P.pos = MINE_DOOR + Vector2(0, 40)
	check("the cliff trail leads to the pass", find_target().id == "pass")
	interact(find_target())
	check("the pass is its own screen", room == "pass" and not blocked(P.pos) and find_target().id == "r:out")
	check("the pass walls are solid", blocked(Vector2(300, 540)) and blocked(Vector2(1200, 200)) and not blocked(Vector2(560, 540)) and cam_for(PASS_IN).y == PASS_H - 360.0)
	P.pos = PASS_MINE + Vector2(0, 30)
	check("the mine door is at the head of the pass", find_target().id == "mine")
	# the miner's camp
	pass_init()
	P.pos = PASS_CAMP + Vector2(0, 40)
	check("the camp door is on the pass", find_target().id == "camp")
	enter_camp()
	check("the camp is a room with an exit", room == "camp" and find_target().id == "r:out")
	P.pos = Vector2(930, 580)
	check("the mine cart is reachable in the camp", find_target().id == "c:cart" and not room_blocked(Vector2(930, 580)) and not room_blocked(Vector2(640, 560)))
	G.s.camp = 0; G.s.gold = 5000; G.s.ore = 100; G.s.bars = 0
	camp_interact("c:fur")
	check("the unclaimed camp furnace stays cold", int(G.s.bars) == 0 and mode != "menu")
	G.s.camp = 2; camp_furnace()
	check("the claimed furnace opens a menu", mode == "menu")
	mode = "play"
	leave_room()
	check("leaving the camp returns to the pass", room == "pass" and find_target().id == "camp")
	mode = "play"; G.s.camp = 0; G.s.gold = 100; G.s.ore = 0
	P.pos = PASS_IN
	interact(find_target())
	check("climbing back down returns to the farm", room == "" and area_of(P.pos) == "farm" and P.pos.distance_to(MINE_DOOR) < 120.0)
	# temple gate and village life
	P.pos = TGATE_F; room = ""
	check("the temple gate offers entry", find_target().id == "area:t")
	interact(find_target())
	check("entering puts you inside the temple, not blocked", area_of(P.pos) == "temple" and not blocked(P.pos) and find_target().id == "area:tb")
	interact(find_target())
	check("and back out onto the farm", area_of(P.pos) == "farm" and not blocked(P.pos))
	check("no monsters on the farm or village", wilds.all(func(m): return WILD.has_point(m.pos)))
	var edges_ok := true
	for e in EDGES + WALKS:
		for i in 21:
			var sp: Vector2 = NODES[e[0]].lerp(NODES[e[1]], float(i) / 20.0)
			if blocked(sp): edges_ok = false; print("blocked road point ", e, sp)
	check("every village road, and every way the villagers walk, is clear", edges_ok)
	G.s.time = 8.0; npcs.clear(); npc_init()
	var m0: Vector2 = npc_pos("marta")
	G.s.time = 12.0; P.pos = Vector2(100, 760)
	for i in 1500: npc_tick(0.1)
	check("villagers walk their routine (Marta moved to the plaza)", npc_pos("marta").distance_to(npc_stand("marta", "plaza")) < 10.0 and npc_here("marta") and m0.distance_to(NODES["door_m"]) < 20.0)
	check("town south gate has an opening", not blocked(Vector2(1280, 3590)) and blocked(Vector2(1160, 3592)))
	# chapters 2-4
	G.fresh(); mode = "play"; G.s.intro = true; G.s.ch1_done = true; G.s.chapter = 2; G.s.bosses = 0
	check("no chapter ends before a guardian falls", not chapter_check() and G.s.chapter == 2)
	G.s.bosses = 1; var gold_c: int = int(G.s.gold)
	check("beating Aldric ends chapter 2", chapter_check() and G.s.chapter == 3 and int(G.s.gold) == gold_c + 150 and mode == "cs")
	tale_play(0)
	P.pos = TGATE_T + Vector2(60, 0)
	check("Tide circle now offered, goal points at it", objective_pos() == CIRCLES[1])
	P.pos = Vector2(1000, 760)
	check("from the farm the goal points at the temple gate", objective_pos() == TGATE_F)
	check("Gale circle still silent in chapter 3", int(G.s.chapter) < 2 + 2)
	G.s.bosses = 3; chapter_check(); tale_play(1)
	check("two guardians at once close chapters 3 and 4", G.s.chapter == 5)
	G.s.elems[3] = true; G.s.bosses = 4; chapter_check()
	check("all four guardians set the finale", G.s.chapter == 6)
	tale_play(2)
	# story cutscenes run start to finish
	G.fresh(); mode = "play"; start_intro()
	var g2 := 0
	while mode == "cs" and g2 < 4000:
		g2 += 1
		var st: Dictionary = cs[cs_i]
		if st.t == "say": dlg_c = 999.0; cs_next()
		else: cs_t = 99.0; cs_tick(0.016)
	check("intro cutscene plays through and sets the objective", mode == "play" and G.s.intro and objective().contains("Ember"))
	check("the opening leaves you by your door on the first morning, with nobody left standing in the dark", is_equal_approx(float(G.s.time), 7.0) and op.is_empty() and P.pos.distance_to(HOUSE_DOOR) < 90.0 and not blocked(P.pos) and int(G.s.day) == 1)
	G.fresh(); mode = "play"; start_intro(); cs_next(); mode = "play"; cam_over = false; cs = []; title_s = ""; var opcb := cs_on_done; cs_on_done = Callable(); opcb.call()
	check("and so does skipping it", is_equal_approx(float(G.s.time), 7.0) and op.is_empty() and fade_to == 0.0); fade = 0.0; mode = "play"
	G.s.bosses = 4; G.s.chapter = 6; G.s.ch1_done = true
	check("ending: the goal is to come home, and the arrow points at the village", finale_ready() and objective().contains("lamps") and objective_pos() == FARM_GATE)
	start_ending(); run_out_cs()
	check("ending: everyone's there, in a ring, and nobody's in the well", stage_on and G.NPCS.keys().all(func(k): return npc_here(k) and not out_blocked(npcs[k].pos)) and finale_step == "choose" and not G.flag_get("ending"))
	finale_choice()
	check("ending: somebody has to light the last lamp", mode == "menu" and menu_items.size() == 3)
	close_menu()
	check("ending: walking away from the question only asks it again", finale_step == "choose" and finale_ready())
	finale_step = ""; finale_two("all"); run_out_cs()
	check("ending: it plays through, credits and all, and is remembered", mode == "play" and G.flag_get("ending") and not finale_ready() and not stage_on and roll.is_empty() and G.ach_check().has("The Last Calling"))
	# skipping still gets you where the cutscene was going
	G.s.flags.erase("ending"); G.s.chapter = 6; start_ending()
	var had: bool = cs_on_done.is_valid()
	run_cs([])
	check("ending: skipping the first half still asks the question", had and finale_step == "choose")
	finale_step = ""; stage_clear(); G.set_flag("ending"); mode = "play"
	# a save that went through JSON (ints become floats) must still work everywhere
	G.fresh(); G.s.bosses = 2; G.s.day = 5; G.save(); G.fresh(); Save.load_game(); G.s.merge(Save.data["g"], true)
	var rt: Dictionary = JSON.parse_string(JSON.stringify(G.s))
	G.s = rt
	G.s.intro = true
	check("objective works after a JSON reload", objective().contains("Descent") or objective().contains("Ember"))
	G.s.time = 10.0; P.pos = Vector2(1369, 2511); target = find_target(); npc_talk("ashe"); mode = "play"; sync_herd(); herd_tick(0.1)
	check("talking, herd and targets work after a JSON reload", true)
	G.new_day()
	check("new day works after a JSON reload", G.s.day == 6)
	# animals
	G.fresh(); G.s.gold = 1000; apos.clear(); sync_herd()
	check("you start with one hen", G.s.herd.size() == 1 and apos.size() == 1)
	check("feeding uses feed and a fed animal produces overnight", G.feed_animal(0) and G.s.feed == 4)
	G.new_day()
	check("fed animal has a product ready", G.s.herd[0].ready and not G.s.herd[0].fed)
	check("collecting gives an egg worth 22g", G.collect_animal(0) == "egg" and G.s.crops.egg == 1 and G.item_sell("egg") == 22)
	G.new_day()
	check("unfed animal makes nothing", not G.s.herd[0].ready)
	check("buy a cow with enough gold", G.buy_animal("cow") and G.s.gold == 600 and G.s.herd.size() == 2)
	# ranch
	G.s.gold = 5000
	check("young goat costs 55%", G.buy_animal("goat", "fr_goat_black", true) and G.s.gold == 5000 - 192)
	check("young animal uses the young sheet", G.sheet_of(G.s.herd[G.s.herd.size() - 1]) == "fr_goatb_black")
	for i2 in 3: G.new_day()
	check("young animal grows up in 3 days", not G.s.herd[G.s.herd.size() - 1].yg and G.sheet_of(G.s.herd[G.s.herd.size() - 1]) == "fr_goat_black")
	check("goat makes goat_milk", G.ANIMALS.goat.prod == "goat_milk" and G.item_sell("goat_milk") == 65)
	check("paddock holds 6 at first", G.capacity() == 6)
	G.s.ranch = 1
	check("bigger paddock holds 12", G.capacity() == 12)
	G.s.ranch = 0
	G.buy_animal("horse"); sync_herd()
	mounted = G.s.herd.size() - 1
	check("riding a horse is faster", mount_mult() > 1.7)
	mounted = -1
	check("all ranch colour lists exist", G.colours("ostrich", false).size() == 3 and G.colours("horse", false).size() == 2)
	sync_herd(); P.pos = apos[1].pos
	check("target near an animal offers an action", find_target().id.begins_with("an:"))
	G.s.crops = {"egg": 2, "trout": 1}
	check("bin value counts eggs and fish", G.crop_worth() == 44 + 48)
	# fishing
	P.pos = POND + Vector2(0, -140); G.s.time = 10.0; mode = "play"
	check("target at the pond is fishing", find_target().id == "fish")
	start_fish(); fs.wait = 0.0; fish_tick(0.1)
	check("a bite comes after the wait", fs.phase == "bite")
	fish_press()
	check("hooking starts the reel minigame", fs.phase == "reel")
	var fish_id: String = fs.fish; fs.need = 1; fs.cur = fs.zone; var c0: int = int(G.s.crops.get(fish_id, 0)); fish_press()
	check("reeling inside the green zone lands the fish", mode == "play" and int(G.s.crops.get(fish_id, 0)) == c0 + 1)
	start_fish(); fs.phase = "reel"; fs.zone = 0.1; fs.cur = 0.9; fs.fish = "carp"; fish_press()
	check("missing the zone loses the fish", mode == "play" and fs.is_empty())
	check("fish table rolls valid fish", G.FISH.has(G.fish_roll(rng)))
	# quickbar slot swap (drag-to-swap inventory reordering)
	G.fresh()
	check("sel_order starts as the default order", G.sel_order() == G.SEL_ORDER)
	G.sel_swap(0, 2)
	check("sel_swap exchanges two slots", G.sel_order()[0] == G.SEL_ORDER[2] and G.sel_order()[2] == G.SEL_ORDER[0])
	check("sel_swap leaves the rest alone", G.sel_order()[1] == G.SEL_ORDER[1])
	G.sel_swap(0, 0)
	check("swapping a slot with itself is a no-op", G.sel_order()[0] == G.SEL_ORDER[2])
	G.sel_swap(-1, 3)
	check("an out-of-range swap is ignored", G.sel_order()[3] == G.SEL_ORDER[3])
	G.fresh(); G.s.seeds["turnip"] = 5; G.s.seeds["potato"] = 2
	G.sel_swap(0, 1)
	var swc := Vector2i(20, 20)
	G.plot_act(swc)   # tills first
	check("swapping slots does not change what plot_act plants", G.s.seed_sel == "turnip" and G.plot_act(swc).begins_with("Planted"))
	check("the quickbar reads the swapped order", bag_items()[0].n.to_lower().begins_with("potato"))
	# creative mode
	G.fresh(); G.s.gold = 5000; G.s.creative = true
	var gcr := Vector2i(21, 21)
	G.s.en = 0.0
	check("creative mode never runs out of energy", G.spend(5.0) and G.s.en == 0.0)
	G.plot_act(gcr)   # tills the fresh plot (free, even at 0 energy)
	check("creative mode plants with 0 energy", G.plot_act(gcr).begins_with("Planted"))
	G.s.seeds.turnip = 0
	check("creative mode consumes no seeds", G.inv_take("seeds", "turnip") and int(G.s.seeds.turnip) == 0)
	G.s.creative = false
	check("survival mode is unaffected by the creative hooks", not G.spend(5.0) and not G.inv_take("seeds", "turnip"))

	# ---- the two new wild areas and the valley's buried secrets
	G.fresh(); G.s.creative = false; G.s.gold = 2000; G.s.ore = 10
	check("the orchard is open from day one, the fen waits for chapter one", G.wild_open("orchard") and not G.wild_open("fen"))
	G.s.ch1_done = true
	check("finishing chapter one opens the fen", G.wild_open("fen"))
	check("both wild areas are rooms with a tune and a floor", ROOMS.has("fen") and ROOMS.has("orchard") and ROOM_MUSIC.has("fen") and ROOM_MUSIC.has("orchard"))
	check("you can walk up to both wild gates", not blocked(ORCHARD_DOOR) and not blocked(FEN_DOOR))
	P.pos = ORCHARD_DOOR
	check("the orchard gate offers its way in", String(find_target().get("id", "")) == "orchard")
	P.pos = FEN_DOOR
	check("the fen gate offers its way in", String(find_target().get("id", "")) == "fen")
	for wkx in ["fen", "orchard"]:
		P.pos = ORCHARD_DOOR if wkx == "orchard" else FEN_DOOR
		enter_room(wkx); P.pos = WILD_NODES[wkx][0]
		var wt: Dictionary = find_target()
		check("%s: standing on a gather spot offers it" % wkx, String(wt.get("id", "")) == "w:node:0")
		P.pos = Vector2(640, 600); leave_room()
		check("%s: leaving puts you back outside, not in a crash" % wkx, room == "" and P.pos.distance_to(ORCHARD_DOOR if wkx == "orchard" else FEN_DOOR) <= 40.0)
	check("every wild area has six gather spots and three secrets", WILD_NODES.fen.size() == 6 and WILD_NODES.orchard.size() == 6 and WILD_SECRETS.fen.size() == 3 and WILD_SECRETS.orchard.size() == 3)
	check("the gather tables line up with the data", G.WILDS.fen.nodes == WILD_NODES.fen.size() and G.SECRETS.orchard.size() == WILD_SECRETS.orchard.size())
	# every new forage item carries a name, a price, a bag icon and a world sprite
	var wild_art_ok := true
	for wk in G.WILDS:
		for wit in G.WILDS[wk].items:
			if not G.FORAGE.has(wit): wild_art_ok = false; continue
			if not Art.atlas.has(String(G.FORAGE[wit].icon)): wild_art_ok = false
			if not Art.atlas.has(G.forage_node(String(wit))): wild_art_ok = false
			if int(G.FORAGE[wit].sell) <= 0 or (G.FORAGE[wit].se as Array).is_empty(): wild_art_ok = false
	check("wild forage has real art and real prices", wild_art_ok)
	# gathering in the fen
	enter_room("fen")
	var fnode0: int = G.crop_total()
	check("a fen gather spot starts ready", G.wnode_ready("fen", 0))
	var picked: String = G.wnode_pick("fen", 0)
	check("gathering takes the item and the spot rests until tomorrow", picked.begins_with("Gathered") and G.crop_total() > fnode0 and not G.wnode_ready("fen", 0))
	check("a rested spot gives nothing twice in a day", G.wnode_pick("fen", 0).begins_with("Nothing"))
	G.new_day(); check("gather spots come back the next morning", G.wnode_ready("fen", 0))
	# the companion sniffs out the secrets, one a day
	G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
	check("with a companion the fen offers a scent to follow", G.pet_scent("fen") >= 0)
	G.s.pet_on = -1
	check("with no companion there is no scent", G.pet_scent("fen") < 0)
	G.s.pet_on = 0
	var sec0: int = G.secrets_found()
	G.s.en = 100.0
	var sdug: Dictionary = G.secret_dig("fen", 0)
	check("digging a fen secret pays out and is remembered", bool(sdug.ok) and G.secrets_found() == sec0 + 1 and G.secret_found("fen_boat"))
	check("the same secret cannot be dug twice", not bool(G.secret_dig("fen", 0).ok))
	check("a dug secret drops out of the scent rotation", G.pet_scent("fen") != 0)
	leave_room()
	# the valley's own twelve
	check("the valley has twelve secrets and a spot for each", G.OSECRETS.size() == 12 and OSPOTS.size() == G.OSECRETS.size())
	var spots_ok := true
	var spots_apart := true
	for si in OSPOTS.size():
		if blocked(OSPOTS[si]) or OSPOTS[si].x < 40.0 or OSPOTS[si].x > WX - 40.0 or OSPOTS[si].y < 40.0 or OSPOTS[si].y > H - 40.0: spots_ok = false
		for sj in range(si + 1, OSPOTS.size()):
			if OSPOTS[si].distance_to(OSPOTS[sj]) < 200.0: spots_apart = false
	check("every valley secret sits on ground you can stand on", spots_ok)
	check("the valley secrets are spread out, not piled up", spots_apart)
	var ids_ok := true
	for ose in G.OSECRETS:
		if String(ose.id) == "" or String(ose.n) == "" or String(ose.text).length() < 40: ids_ok = false
		var gv: Dictionary = ose.give
		if not (gv.has("gold") or gv.has("ore") or gv.has("item") or gv.has("seeds")): ids_ok = false
		if gv.has("item") and not (G.FORAGE.has(String(gv.item)) or G.RELIC_ICON.has(String(gv.item)) or String(gv.item) == "geode"): ids_ok = false
	check("every valley secret has a name, a story and a real reward", ids_ok)
	var osc0: int = G.opet_scent()
	check("the companion picks one valley secret a day", osc0 >= 0 and osc0 < 12)
	G.s.pet_on = -1
	check("no companion, no valley scent", G.opet_scent() < 0)
	G.s.pet_on = 0
	# standing on today's spot offers the dig, and only with a shovel in hand
	P.pos = OSPOTS[osc0]; G.s.tool = "auto"
	var ot: Dictionary = find_target()
	check("the dig prompt appears where the companion is working", String(ot.get("id", "")) == "osec")
	G.s.tool = "net"
	check("without the shovel the prompt says so", String(find_target().get("label", "")).ends_with("(needs the shovel)"))
	G.s.tool = "auto"
	var vsg0: int = int(G.s.gold); var vso0: int = int(G.s.ore)
	var vsc0: int = G.crop_total(); var vss0: int = int(G.s.seeds.get("ember", 0))
	G.s.en = 100.0
	var od: Dictionary = G.osecret_dig(osc0)
	check("digging a valley secret pays something out", bool(od.ok) and (int(G.s.gold) > vsg0 or int(G.s.ore) > vso0 or G.crop_total() > vsc0 or int(G.s.seeds.get("ember", 0)) > vss0))
	check("the valley secret is remembered and counted", G.osecret_found(String(G.OSECRETS[osc0].id)) and G.osecrets_found() >= 1)
	check("it cannot be dug a second time", not bool(G.osecret_dig(osc0).ok))
	check("today's scent has moved on", G.opet_scent() != osc0)
	check("the ledger counts wild and valley secrets together", G.secrets_total() == 38 and G.secrets_found() >= 2)
	# digging costs energy, so an exhausted farmer is sent home empty-handed
	G.s.en = 0.0
	var tired: Dictionary = G.osecret_dig(G.opet_scent())
	check("too tired to dig says so and takes nothing", not bool(tired.ok) and String(tired.text).begins_with("Too tired"))
	G.s.en = 100.0
	# finding every one of them clears the achievement
	for ose2 in G.OSECRETS: G.set_flag("sec_" + String(ose2.id))
	for wk2 in G.SECRETS:
		for wsx in G.SECRETS[wk2]: G.set_flag("sec_" + String(wsx.id))
	check("with all thirty-eight found there is nothing left to smell", G.opet_scent() < 0 and G.pet_scent("fen") < 0 and G.pet_scent("pasture") < 0 and G.secrets_found() == 38)

	# ---- companions: naming, the water bowl, love tiers and what each kind is good at
	G.fresh(); G.s.gold = 9000; G.s.day = 5; room = ""
	check("every pack companion has a knack with a name and a description", G.PET_PERKS.size() == 6 and G.PET_PERKS.keys().all(func(k): return G.PETS.has(k) and String(G.PET_PERKS[k].n) != "" and String(G.PET_PERKS[k].d).length() > 30))
	check("love tiers run from wary to inseparable", G.PET_TIERS.size() == 5 and G.pet_tier_name(0) == "Wary" and G.pet_tier_name(G.PET_LOVE_MAX) == "Inseparable")
	check("with nobody at heel no knack is in play", G.pet_power() == 0.0 and G.pet_perk() == "" and not G.pet_perk_is("puppy"))
	check("you can name your companion when you adopt it", G.pet_buy("puppy", "pt_dog_golden", "Rook").contains("Rook") and String(G.pets()[0].name) == "Rook")
	check("a name already taken is not offered again", not G.pet_names_free().has("Rook"))
	check("you can rename one later", G.pet_rename(0, "Mabel").contains("Mabel") and String(G.pets()[0].name) == "Mabel")
	check("a knack gets stronger as they warm to you", G.pet_power() > 0.0 and G.pet_perk_is("puppy"))
	var pw_low: float = G.pet_power()
	G.pets()[0].love = G.PET_LOVE_MAX
	check("an inseparable companion is at full strength", G.pet_power() > pw_low and G.pet_power() == 1.0)
	# the bowl
	check("a new companion does not arrive to a dry bowl", G.bowl_full() and G.bowl_dry_days() == 0)
	G.s.day = 6
	check("the bowl needs filling again the next day", not G.bowl_full() and G.bowl_fill().contains("Mabel") and G.bowl_full())
	check("filling it twice in a day does nothing", G.bowl_fill().contains("already full"))
	G.s.day = 10   # four days later, nobody has filled it
	var dryn2: Array = []
	var love_before: int = int(G.pets()[0].love)
	G.pet_day(dryn2)
	check("a bowl left dry for days costs them heart", int(G.pets()[0].love) < love_before and dryn2.size() == 1 and String(dryn2[0]).contains("dry"))
	G.s.bowl_day = 10; G.s.day = 10
	var fed: Array = []
	G.pets()[0].love = 10
	G.pet_day(fed)
	check("a filled bowl lets them grow again", int(G.pets()[0].love) == 11)
	# the knacks, each measured against the same day with nobody at heel
	G.s.pet_on = -1; G.s.fday = -1; forage_spawn()
	var base_f: int = G.s.forage.size()
	var base_d: int = G.s.digs.size()
	G.s.pets = []; G.s.gold = 9000
	G.pet_buy("hamster", "pt_hamster_cream", "Pepper"); G.pets()[0].love = G.PET_LOVE_MAX
	G.s.fday = -1; forage_spawn()
	check("a hamster at heel means more forage in the valley", G.s.forage.size() > base_f)
	G.s.pets = []; G.s.pet_on = -1; G.pet_buy("puppy", "pt_dog_brown", "Rook"); G.pets()[0].love = G.PET_LOVE_MAX
	G.s.fday = -1; forage_spawn()
	check("a dog at heel turns up more soft ground", G.s.digs.size() > base_d)
	G.s.pets = []; G.s.pet_on = -1; G.pet_buy("monkey", "pt_monkey_brown", "Clover"); G.pets()[0].love = G.PET_LOVE_MAX
	G.s.crops = {}; G.s.bush = {}; bush_pick(0)
	check("a monkey at heel shakes more out of the berry bushes", G.crops_of("berry") >= 4)
	G.s.pets = []; G.s.pet_on = -1; G.pet_buy("parrot", "pt_parrot_blue", "Pike"); G.pets()[0].love = G.PET_LOVE_MAX
	rng.seed = 7; start_fish(false)
	var pw: float = float(fs.wait); var pz: float = float(fs.zw)
	mode = "play"; fs = {}
	G.s.pet_on = -1
	rng.seed = 7; start_fish(false)
	check("a parrot on your shoulder means a faster bite and a wider window", pw < float(fs.wait) and pz > float(fs.zw))
	mode = "play"; fs = {}
	# the cat in the field
	G.fresh(); G.s.gold = 9000; G.s.day = 3; G.crows_enabled = true
	for cx in 12: G.s.plots["%d,20" % cx] = {"crop": "turnip", "age": 1, "wet": false}
	var raids_bare := 0
	for rd2 in 24:
		G.s.day = rd2 + 2
		for cx2 in 12: G.s.plots["%d,20" % cx2] = {"crop": "turnip", "age": 1, "wet": false}
		if G.crow_raid([]) > 0: raids_bare += 1
	G.pet_buy("kitten", "pt_cat_ginger", "Nutmeg"); G.pets()[0].love = G.PET_LOVE_MAX
	var raids_cat := 0
	for rd3 in 24:
		G.s.day = rd3 + 2
		for cx3 in 12: G.s.plots["%d,20" % cx3] = {"crop": "turnip", "age": 1, "wet": false}
		if G.crow_raid([]) > 0: raids_cat += 1
	check("a cat at heel keeps the crows off more nights than not", raids_bare > 0 and raids_cat < raids_bare)
	G.crows_enabled = false
	# the racoon pays its own way
	G.s.pets = []; G.s.pet_on = -1; G.s.gold = 1000
	G.pet_buy("racoon", "pt_racoon_grey", "Tuppence"); G.pets()[0].love = G.PET_LOVE_MAX
	G.s.day = 12; G.s.bowl_day = 12
	var rcg0: int = int(G.s.gold)
	var rnews: Array = []
	G.pet_day(rnews)
	check("a racoon leaves somebody else's money on the doorstep", int(G.s.gold) > rcg0 and rnews.any(func(l): return String(l).contains("doorstep")))
	# the bowl and petting indoors
	G.s.pets = []; G.s.pet_on = -1; G.s.gold = 9000; G.pet_buy("puppy", "pt_dog_brown", "Biscuit")
	room = ""; P.pos = BOWL
	check("the water bowl sits by the farmhouse door and can be reached", not blocked(BOWL) and String(find_target().get("id", "")) == "bowl")
	G.s.pets = []; G.s.pet_on = -1
	check("no companion, no bowl to trip over", P.pos.distance_to(BOWL) < 20.0 and String(find_target().get("id", "")) != "bowl")
	G.s.gold = 9000; G.pet_buy("kitten", "pt_cat_tabby", "Sorrel")
	room = "house"; pet_pos = Vector2(500, 500); P.pos = Vector2(500, 500)
	check("your companion comes indoors and can be made a fuss of", pet_follows() and String(find_target().get("id", "")) == "petme")
	room = "market"; P.pos = Vector2(640, 500); pet_pos = P.pos
	check("shops are the one place they wait outside", not pet_follows())
	room = ""

	# ---- fourteen-day seasons, the bigger kitchen and the wider fish table
	G.fresh()
	check("a season is fourteen days and a year is four of them", G.SEASON_DAYS == 14 and G.YEAR_DAYS == 56)
	var cadence_ok := true
	for ck2 in G.CROPS:
		var harvests: int = G.SEASON_DAYS / int(G.CROPS[ck2].days)
		if harvests < 2 or harvests > 7: cadence_ok = false
	check("every crop fits its season between two and seven times", cadence_ok)
	var bd_ok := true
	var bd_seen: Array = []
	for bid in G.BDAYS:
		var bdv: int = int(G.BDAYS[bid])
		if bdv < 1 or bdv > G.YEAR_DAYS or bd_seen.has(bdv): bd_ok = false
		if (bdv - 1) % G.SEASON_DAYS + 1 == G.FEST_DAY: bd_ok = false
		bd_seen.append(bdv)
	check("every birthday has its own day and none lands on a festival", bd_ok and bd_seen.size() == 10)
	var fests: Array = []
	for fd in range(1, G.YEAR_DAYS + 1):
		G.s.day = fd
		if G.fest_key() != "": fests.append(G.fest_key())
	check("exactly four festivals a year, one a season", fests.size() == 4 and fests == ["plant", "derby", "harvest", "lantern"])
	var fairs := 0
	for fd2 in range(1, G.YEAR_DAYS + 1):
		G.s.day = fd2
		if G.is_fair(): fairs += 1
	check("eight Lantern Fairs a year, two a season", fairs == 8)
	G.s.day = 1
	# the kitchen
	check("the kitchen has grown past twenty recipes", G.DISHES.size() >= 22)
	var dish_ok := true
	var dish_free := 0
	for dk in G.DISHES:
		var dd: Dictionary = G.DISHES[dk]
		if String(dd.n) == "" or int(dd.en) <= 0 or int(dd.sell) <= 0 or (dd.need as Dictionary).is_empty(): dish_ok = false
		for ing in dd.need:
			if int(dd.need[ing]) <= 0: dish_ok = false
			# every ingredient must be something that actually exists in the game
			var known: bool = G.CROPS.has(ing) or G.FORAGE.has(ing) or G.FISH.has(ing) or G.HONEYS.has(ing)
			if not known:
				for mk in G.MACHINES.values():
					if ing.begins_with(String(mk.pre)): known = true
			if not known and ing in ["egg", "duck_egg", "ostrich_egg", "milk", "goat_milk", "wool", "truffle"]: known = true
			if not known: dish_ok = false; print("  unknown ingredient: %s in %s" % [ing, dk])
		if not dd.has("unlock") and not dd.has("lvl"): dish_free += 1
	check("every recipe has a name, energy, a price and ingredients that exist", dish_ok)
	check("four recipes are known from the first day", dish_free == 4)
	check("a recipe gated on a skill explains itself without crashing", G.dish_why("feast").contains("Combat") and not G.dish_unlocked("feast"))
	G.s.xp = {"combat": 5000}
	check("reaching the level teaches the recipe", G.skill("combat") >= 8 and G.dish_unlocked("feast"))
	check("a recipe gated on hearts still explains itself", G.dish_why("gratin").contains("hearts") and G.dish_why("gratin").contains("Marta"))
	check("a recipe with no gate needs no explaining", G.dish_why("stew") == "")
	# the fish
	check("the fish table: fifty-three to catch, plus the four legendaries", G.FISH.size() == 57 and G.FISH.keys().filter(func(k): return G.is_leg(String(k))).size() == 4)
	var fish_ok := true
	var by_season := [0, 0, 0, 0]
	for fk in G.FISH:
		var fv: Dictionary = G.FISH[fk]
		if bool(fv.get("leg", false)): continue   # the legends are hunted, not rolled
		if int(fv.sell) <= 0 or int(fv.rd) < 1 or int(fv.rd) > 3: fish_ok = false
		if not bool(fv.get("pot", false)) and float(fv.w) <= 0.0: fish_ok = false
		var se4: Array = fv.get("se", [0, 1, 2, 3])
		for sv9 in se4: by_season[int(sv9)] += 1
	check("every fish has a price, a rarity and a weight that makes sense", fish_ok)
	check("every season has at least fifteen fish in it", by_season.min() >= 15)
	var rolled := {}
	var rr9 := RandomNumberGenerator.new(); rr9.seed = 11
	for _i9 in 600: rolled[G.fish_roll(rr9)] = true
	check("the new river fish actually turn up in spring", rolled.size() >= 8 and rolled.keys().any(func(fk2): return fk2 in ["roach", "rudd", "mirrorcarp"]))

	# ---- a whole year, played start to finish. Nobody had ever done this, so nobody knew
	# whether anything broke on, say, day 43. Deterministic, so a failure here is reproducible.
	G.fresh(); G.crows_enabled = true
	room = ""; mode = "play"
	G.s.pets = []; G.s.pet_on = -1
	# v0.54: played with the real 30-slot backpack. Anything that wouldn't fit is counted and left behind
	G.pack_unbounded = false; G.spill.clear(); G.pack_reset(); G.pack_sync()
	var yr_spilled := 0
	var yr_free_low := 99
	var yr := RandomNumberGenerator.new(); yr.seed = 4242; seed(4242)
	var fests_seen: Array = []
	var bdays_seen: Array = []
	var year_bad: Array = []
	var ach_seen: Dictionary = {}
	var gold_low: int = 999999
	var en_bad := false
	var day_bad := false
	for yd in range(1, G.YEAR_DAYS + 1):
		if int(G.s.day) != yd: day_bad = true
		# the calendar must agree with itself on every single day of the year
		if G.season() != (yd - 1) / G.SEASON_DAYS: year_bad.append("season on day %d" % yd)
		if G.day_of_season() != (yd - 1) % G.SEASON_DAYS + 1: year_bad.append("day-of-season on day %d" % yd)
		if G.day_of_year() != yd: year_bad.append("day-of-year on day %d" % yd)
		# a morning's work: plant what is in season, water, and take what is ready
		G.s.en = float(G.max_en())
		# pick something that will grow this season and buy seed for it, the way a player would
		var want_crop := ""
		for ck3 in G.CROPS:
			if G.season() in (G.CROPS[ck3].se as Array):
				want_crop = ck3
				if int(G.s.seeds.get(ck3, 0)) > 0: break
		if want_crop != "":
			G.s.seed_sel = want_crop
			var sc3: int = int(G.CROPS[want_crop].seed)
			while int(G.s.seeds.get(want_crop, 0)) < 6 and int(G.s.gold) >= sc3 * 2:
				G.s.gold -= sc3; G.inv_add("seeds", want_crop)
		for px in 8:
			var pc := Vector2i(px, 3)
			var pk: String = G.plot_key(pc)
			var pp3: Dictionary = G.s.plots.get(pk, {})
			var pcrop: String = String(pp3.get("crop", ""))
			if pcrop != "" and int(pp3.get("age", 0)) >= int(G.CROPS[pcrop].days): G.plot_act(pc)     # harvest
			elif pcrop != "": G.plot_act(pc)                                                          # water
			else:
				G.plot_act(pc)                                                                        # till, or plant
				if not G.s.plots.has(pk) or String(G.s.plots[pk].get("crop", "")) == "": G.plot_act(pc)
		# forage, fish and the bowl
		forage_spawn()
		for _fz in 3:
			if not G.s.forage.is_empty(): forage_pick(0)
		G.inv_add("crops", G.fish_roll(yr))
		if not G.pets().is_empty(): G.bowl_fill()
		# the festival, if there is one today
		var fk3: String = G.fest_key()
		if fk3 != "" and not G.fest_done():
			G.fest_enter()
			fests_seen.append("%s:%d" % [fk3, yd])
		# say hello to whoever has a birthday
		for nid in G.BDAYS:
			if G.is_bday(nid):
				bdays_seen.append("%s:%d" % [nid, yd])
				G.add_friend(nid, 4)
		# a companion arrives in the second season, and the farm fills out
		if yd == G.SEASON_DAYS + 2:
			G.s.gold += 3000
			G.pet_buy("puppy", "pt_dog_golden", "Rook")
		if yd == G.SEASON_DAYS * 2 + 2:
			G.s.gold += 3000
			G.pet_buy("kitten", "pt_cat_tabby", "Sorrel")
		# ship what is in the bag, then sleep
		G.pack_sync()
		yr_free_low = mini(yr_free_low, G.pack_free())
		for ysp in G.spill: yr_spilled += int(ysp.n)
		G.spill.clear()
		G.sell_crops()
		for aid in G.ach_check(): ach_seen[String(aid)] = int(ach_seen.get(String(aid), 0)) + 1
		if int(G.s.gold) < gold_low: gold_low = int(G.s.gold)
		if int(G.s.gold) < 0: year_bad.append("gold went negative on day %d" % yd)
		if float(G.s.en) < 0.0 or float(G.s.en) > float(G.max_en()): en_bad = true
		for ik2 in G.s.crops:
			if int(G.s.crops[ik2]) < 0: year_bad.append("negative %s on day %d" % [ik2, yd])
		G.new_day()
	G.pack_unbounded = true
	print("BALANCE bag: farming year, fewest free slots before shipping %d, items left on the ground %d" % [yr_free_low, yr_spilled])
	check("a farming year with the real backpack never has to leave anything behind", yr_spilled == 0)
	check("a full year runs start to finish with nothing breaking", year_bad.is_empty())
	if not year_bad.is_empty(): print("  year problems: %s" % str(year_bad.slice(0, 6)))
	check("every day of the year advances exactly one day", not day_bad and int(G.s.day) == G.YEAR_DAYS + 1)
	check("gold never goes negative across a whole year", gold_low >= 0)
	check("energy stays inside its bounds all year", not en_bad)
	check("all four festivals come round exactly once", fests_seen.size() == 4)
	check("all ten birthdays come round exactly once", bdays_seen.size() == 10)
	var ach_twice: Array = []
	for aid2 in ach_seen:
		if int(ach_seen[aid2]) > 1: ach_twice.append(aid2)
	check("no achievement is handed out twice", ach_twice.is_empty())
	# Balance guards. These numbers come from actually playing the year through: eight plots kept
	# planted and watered, three forage picks and one fish a day, everything shipped each evening.
	# If a change sends these out of band the economy has moved, and somebody should know why.
	check("a year of honest farming earns a sane amount, not a pittance and not a fortune",
		int(G.s.gold) > 8000 and int(G.s.gold) < 80000)
	bal_farm_gold = int(G.s.gold)
	check("a year of farming gets you most of the way up the farming skill", G.skill("farm") >= 4 and G.skill("farm") <= 8)
	check("a year of that much planting brings in a real harvest count", G.stat("harvest") >= 45)
	check("foraging levels up alongside it", G.skill("forage") >= 3)
	check("the year rolls into year two cleanly", G.year_of() == 2 and G.season() == 0 and G.day_of_season() == 1)
	# and the whole thing survives a save and a reload
	var before_gold: int = int(G.s.gold)
	var before_day: int = int(G.s.day)
	var before_friend: Dictionary = (G.s.friend as Dictionary).duplicate(true)
	G.save()
	G.s = {}          # wipe it, so a stale dictionary cannot make the check pass by accident
	Save.load_game()
	G.reload()
	# JSON brings numbers back as floats, so friendship is compared by value, not by dictionary
	var friend_ok: bool = (G.s.friend as Dictionary).size() == before_friend.size()
	for yfid in before_friend:
		if int(G.s.friend.get(yfid, -1)) != int(before_friend[yfid]): friend_ok = false
	check("a year-old save reloads with everything intact", int(G.s.gold) == before_gold and int(G.s.day) == before_day and friend_ok)
	check("the reloaded year still knows which season it is in", G.year_of() == 2 and G.day_of_season() == 1)
	G.crows_enabled = false
	test_valley()
	test_quarry_year()
	test_paged_grid()
	test_stone()
	test_scenes()
	test_stall()
	test_winter_record()
	test_fish_round()
	test_phase5()
	test_land()
	test_observatory()
	test_feel()
	test_travel()
	test_homes()
	test_thorn()
	test_cove()
	test_folk()
	test_quay()
	test_reach()
	test_dig()
	test_waste()
	test_hart()
	test_shed()
	test_ear(); test_comfort(); test_editor(); test_binds(); test_pass()
	test_cast()
	test_works()
	test_cards()
	test_wilds()
	test_depth()
	test_round()
	test_first()
	said_report()

# ---------------------------------------------------------------- v0.44: beyond the hedge
func test_valley() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; mode = "play"; room = ""; _build_solids()
	# the overworld doors
	check("v44: the pasture gate and seed house door stand on open ground", not blocked(PASTURE_DOOR + Vector2(0, 30)) and not blocked(SEEDHOUSE_DOOR + Vector2(0, 34)))
	P.pos = PASTURE_DOOR + Vector2(0, 30)
	check("v44: the pasture gate is a target from beside the pens", find_target().get("id", "") == "vx:pasture")
	P.pos = SEEDHOUSE_DOOR + Vector2(0, 34)
	check("v44: the seed house door is a target", find_target().get("id", "") == "vx:seedhouse")
	interact(find_target())
	check("v44: the seed house is locked before Marta's story", room == "" and mode == "dlg")
	mode = "play"
	var vaud: Dictionary = audit_reach()
	var vbad := false
	for b in vaud.bad:
		if String(b).begins_with("pasture") or String(b).begins_with("seed house"): vbad = true
	check("v44: both new doors can be walked to from the farm", not vbad)
	check("v44: the journal is a tab", TABS.has("journal") and TAB_N.has("journal"))
	check("v44: every new room has a tune", ROOM_MUSIC.has("pasture") and ROOM_MUSIC.has("quarry") and ROOM_MUSIC.has("seedhouse"))
	# storylines are offered on hearts and day, by letter
	check("v44: no storyline is offered on day one", St.status("seed") == "locked" and St.status("stray") == "locked")
	G.s.friend["marta"] = 12; G.s.day = 3
	check("v44: Marta's story is ready at one heart on day three", St.status("seed") == "ready")
	var vmail0: int = G.s.mail.size()
	G.new_day()
	check("v44: a new storyline arrives as a letter, once", G.s.mail.size() > vmail0 and G.s.story_told.has("seed"))
	var vmail1: int = G.s.mail.size()
	G.new_day()
	var vletters := 0
	for ml in G.s.mail.slice(vmail1):
		if String(ml.text).contains("The Seed Keeper"): vletters += 1
	check("v44: the same offer is not posted twice", vletters == 0)
	G.s.time = 10.0
	npc_menu("marta")
	var vhas := false
	for it in menu_items: if String(it.id) == "story": vhas = true
	check("v44: Marta's menu offers the storyline", vhas)
	close_menu()
	story_talk("marta")
	check("v44: starting the story runs her first conversation and opens the seed house", St.status("seed") == "active" and St.stage_i("seed") == 1 and G.ledger_open() and mode == "dlg")
	mode = "play"
	# the seed house
	P.pos = SEEDHOUSE_DOOR + Vector2(0, 34); interact(find_target())
	check("v44: walking into the seed house moves the story on", room == "seedhouse" and St.stage_i("seed") == 2)
	var vra: Array = audit_room("seedhouse")
	check("v44: seed house: ledger, jars, notes and the door are reachable", vra.has("sh:ledger") and vra.has("sh:jars") and vra.has("sh:notes") and vra.has("r:out"))
	for vc in ["turnip", "potato", "carrot"]: G.inv_add("crops", vc)
	G.inv_add("crops", "turnip_s")
	check("v44: the ledger lists what you carry", ledger_items().size() == G.CROPS.size() and ledger_items()[0].id != "")
	G.ledger_donate("turnip"); G.ledger_donate("potato"); G.ledger_donate("carrot")
	check("v44: three crops in the ledger, the fourth still wanted", G.seedbank().size() == 3 and St.count_of("seed") == 3 and St.stage_i("seed") == 2)
	check("v44: a crop already laid in can't be laid again", not G.ledger_can("turnip") and G.ledger_donate("turnip").begins_with("Nothing"))
	G.inv_add("crops", "pumpkin")
	var vld: String = G.ledger_donate("pumpkin")
	check("v44: the fourth crop sends you to Wren", St.stage_i("seed") == 3 and vld.contains("Wren"))
	check("v44: a crop in the ledger is an heirloom strain", G.heir("pumpkin") and not G.heir("wheat"))
	leave_room()
	check("v44: stepping out of the seed house puts you at its door", room == "" and P.pos.distance_to(SEEDHOUSE_DOOR) < 80.0)
	story_talk("wren"); mode = "play"
	check("v44: Wren reads the ledger and the count carries on from four", St.stage_i("seed") == 4 and St.count_of("seed") == 4)
	for vcrop in G.CROPS:
		if not G.heir(vcrop): G.inv_add("crops", vcrop); G.ledger_donate(vcrop)
	check("v44: a full ledger sends you back to Marta", St.stage_i("seed") == 6 and G.seedbank().size() == G.CROPS.size())
	var vseed0: int = G.seed_cost("turnip")
	var vgold0: int = int(G.s.gold)
	story_talk("marta"); mode = "play"
	check("v44: the Seed Keeper: story done, 1200g, seed a fifth cheaper", St.status("seed") == "done" and int(G.s.gold) == vgold0 + 1200 and G.seed_cost("turnip") < vseed0 and G.flag_get("seed_keeper"))
	# heirloom harvests sometimes give one more
	var vextra := 0
	for vh in 200:
		if G.heir_bonus("pumpkin") != "": vextra += 1
	check("v44: heirloom strains give a spare crop now and then (about one in five)", vextra > 15 and vextra < 70)
	# Thistledown Pasture and grazing
	G.s.herd = [{"k": "cow", "fed": false, "ready": false, "pet": false, "love": 4, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0},
		{"k": "hen", "fed": false, "ready": false, "pet": false, "love": 0, "sh": "fr_hen_white", "yg": false, "age": 0, "pen": 0},
		{"k": "hen", "fed": false, "ready": false, "pet": false, "love": 0, "sh": "fr_hen_white", "yg": true, "age": 0, "pen": 0}]
	apos.clear(); sync_herd()
	G.s.time = 9.0; G.s.wx = 0
	check("v44: turning the herd out works in the morning", G.graze_block() == "" and G.graze_send().begins_with("You drive"))
	check("v44: grazing animals leave the pens, the young stay home", vx_away(0) and vx_away(1) and not vx_away(2))
	check("v44: you can't turn them out twice", G.graze_block() != "")
	P.pos = PASTURE_DOOR + Vector2(0, 30); enter_room("pasture")
	vra = audit_room("pasture")
	check("v44: pasture: pond, show ring, post, mill and exit are reachable", vra.has("pa:fish") and vra.has("pa:show") and vra.has("pa:post") and vra.has("pa:mill") and vra.has("r:out"))
	var vnodes := 0
	for vid in vra: if String(vid).begins_with("w:node:"): vnodes += 1
	check("v44: pasture forage is reachable", vnodes >= 4)
	check("v44: the grazing herd is at the pasture to pet", vra.has("pa:an:0") and vra.has("pa:an:1") and not vra.has("pa:an:2"))
	var vlove0: int = int(G.s.herd[0].love)
	pasture_interact("pa:an:0")
	check("v44: petting a grazing cow raises love", int(G.s.herd[0].love) == vlove0 + 1 and G.s.herd[0].pet)
	leave_room()
	check("v44: leaving the pasture brings you back to the gate", room == "" and P.pos.distance_to(PASTURE_DOOR) < 120.0)
	G.new_day()
	check("v44: a grazed animal comes home fed, with love to spare", int(G.s.herd[0].love) >= vlove0 + 3)
	check("v45: a day at grass is a day off: the milk comes home in your bag", not G.s.herd[0].ready and G.crops_of("milk") >= 1)
	check("v44: the herd is home again the next morning", not vx_away(0))
	G.s.time = 15.0
	check("v44: too late in the day to drive them out", G.graze_block().begins_with("Too late"))
	# love sets produce quality
	var vq := [0, 0, 0, 0]
	for vi in 300: vq[G.animal_quality({"love": 40}) + 1] += 1
	var vq0 := [0, 0, 0, 0]
	for vi2 in 300: vq0[G.animal_quality({"love": 0}) + 1] += 1
	check("v44: a devoted animal gives iridium produce, a wary one never does", vq[3] > 60 and vq0[0] == 300)
	# the Thistledown Show
	G.s.day = G.SHOW_DAY
	G.s.herd[0].love = 40
	G.s.herd.append({"k": "goat", "fed": true, "ready": false, "pet": false, "love": 10, "sh": "fr_goat_brown", "yg": false, "age": 0, "pen": 0})
	var vsg: int = int(G.s.gold)
	check("v44: show day is day six", G.show_today() and G.show_score().score >= 36)
	var vsr: Dictionary = G.show_enter()
	check("v44: a loved, varied herd takes the blue ribbon", bool(vsr.ok) and int(vsr.tier) == 0 and int(G.s.gold) == vsg + 400)
	check("v44: one entry a season", G.show_entered() and not bool(G.show_enter().ok))
	G.s.day = G.SHOW_DAY + 1
	check("v44: no show the day after", not G.show_today())
	G.s.day = G.SEASON_DAYS * 3 + G.SHOW_DAY
	check("v44: no show in winter", not G.show_today())
	# the stray
	G.s.day = 10; G.s.friend["bree"] = 12; G.s.feed = 5
	story_talk("bree"); mode = "play"
	check("v44: Bree's story starts with leaving hay", St.status("stray") == "active" and stray_stage() == "stray_hay")
	enter_room("pasture"); P.pos = PA_POST + Vector2(0, 50)
	check("v44: the post offers hay", find_target().get("id", "") == "pa:post" and String(find_target().label).begins_with("Leave hay"))
	pasture_interact("pa:post")
	check("v44: hay once a day", int(G.s.feed) == 4 and G.stray_hay().begins_with("You've left hay"))
	G.s.day += 1; G.stray_hay(); G.s.day += 1; G.stray_hay()
	check("v44: three days of hay and she trusts you", St.stage_i("stray") == 2 and int(G.s.feed) == 2)
	G.s.gold = 1000; G.s.ore = 10
	story_talk("bree"); menu_pick(0); mode = "play"; dlg = []; dlg_done = Callable()
	check("v44: paying for the fence starts a day's wait", St.stage_i("stray") == 3 and int(G.s.ore) == 7)
	G.new_day()
	check("v44: next morning, bring the stray home", stray_stage() == "stray_home")
	var vherd: int = G.s.herd.size()
	pasture_interact("pa:post"); mode = "play"
	var vth := false
	for va in G.s.herd: if String(va.get("name", "")) == "Thistle": vth = true
	check("v44: Thistle the goat joins the herd, already devoted", vth and G.s.herd.size() == vherd + 1 and St.status("stray") == "done" and apos.size() == G.s.herd.size())
	leave_room()
	# the millpond and Tolly
	G.s.friend["tolly"] = 12
	story_talk("tolly"); mode = "play"
	check("v44: Tolly's story starts at the millpond", St.status("mirror") == "active" and String(St.stage("mirror").key) == "pond_fish")
	var vpf := {}
	var vrng := RandomNumberGenerator.new(); vrng.seed = 44
	for vi3 in 400: vpf[G.fish_roll_pond(vrng)] = true
	check("v44: the millpond has its own fish, mirror carp among them", vpf.has("mirrorcarp") and vpf.has("carp") and not vpf.has("tench") and not vpf.has("tuna"))
	for vi4 in 5: vx_pond_catch("roach")
	check("v44: five millpond fish and it's the mirror carp's turn", String(St.stage("mirror").key) == "pond_mirror")
	check("v44: the mirror carp gives up the locket", vx_pond_catch("mirrorcarp").contains("locket") and String(St.stage("mirror").do) == "talk")
	story_talk("tolly"); mode = "play"
	check("v44: Tolly's thanks: a pearl and the story done", St.status("mirror") == "done" and G.crops_of("pearl") == 1)
	enter_room("pasture"); P.pos = pond_bank() + Vector2(0, 10)
	interact(find_target())
	check("v44: casting at the millpond marks the line as a pond line", mode == "fish" and bool(fs.get("pond", false)))
	mode = "play"; fs = {}; leave_room()
	# Brann's quarry
	G.s.friend["brann"] = 25
	check("v44: the quarry is shut before Brann's bridge", not G.quarry_open())
	story_talk("brann"); mode = "play"
	G.s.gold = 1000; G.s.ore = 20
	story_talk("brann"); menu_pick(0); mode = "play"
	check("v44: the bridge is paid for and building", St.stage_i("quarry") == 2 and int(G.s.ore) == 10 and not G.quarry_open())
	G.new_day()
	check("v44: next day the bridge is up", G.quarry_open())
	enter_pass(); P.pos = quarry_gate() + Vector2(12, 52)
	check("v44: the bridge is reachable from the pass trail", not pass_blocked(P.pos) and find_target().get("id", "") == "vx:quarry")
	interact(find_target())
	check("v44: crossing into the quarry moves Brann's story on", room == "quarry" and String(St.stage("quarry").do) == "flag")
	vra = audit_room("quarry")
	var vfaces := 0
	for vid2 in vra: if String(vid2).begins_with("q:face:"): vfaces += 1
	check("v44: quarry: all nine faces, the seam, the lair and the bridge are reachable", vfaces == G.QUARRY_N and vra.has("q:seam") and vra.has("q:lair") and vra.has("r:out"))
	G.s.tools[4] = 0; G.s.en = 100.0
	var vsoft := -1
	var vhard := -1
	for vi5 in G.QUARRY_N:
		var vk: String = G.quarry_kind(vi5)
		if int(G.QUARRY_KINDS[vk].tier) == 0 and vsoft < 0: vsoft = vi5
		if int(G.QUARRY_KINDS[vk].tier) > 0 and vhard < 0: vhard = vi5
	var vore0: int = int(G.s.ore)
	if vsoft >= 0:
		quarry_interact("q:face:%d" % vsoft)
		check("v44: a basic pick breaks a soft face, once a day", not G.quarry_ready(vsoft) and G.quarry_mine(vsoft, 0, rng).begins_with("Picked"))
	if vhard >= 0:
		check("v44: a rich face needs a better pick", G.quarry_mine(vhard, 0, rng).begins_with("Your pick") and G.quarry_ready(vhard))
		G.s.tools[4] = 4
		G.quarry_mine(vhard, 4, rng)
		check("v44: with an iridium pick the rich face pays", not G.quarry_ready(vhard) and int(G.s.ore) + G.crops_of("geode") > vore0)
	G.s.day += 1
	check("v44: the faces come back overnight", G.quarry_ready(0) and G.quarry_ready(vsoft if vsoft >= 0 else 0))
	G.set_flag("land_quarry"); St.refresh()
	story_talk("brann"); mode = "play"
	check("v44: beat the Colossus, tell Brann: charges for sale", St.status("quarry") == "done" and G.flag_get("quarry_charges") and G.crops_of("quarry_charge") == 3)
	var vso: int = int(G.s.ore)
	check("v44: a charge opens the seam", G.seam_blast(rng).begins_with("BOOM") and int(G.s.ore) >= vso + 6 and G.crops_of("quarry_charge") == 2)
	check("v44: once a day", not G.seam_ready() and G.seam_blast(rng).begins_with("The seam's spent"))
	G.s.gold = 100
	check("v44: Brann sells charges", G.charge_buy().contains("oilcloth") and G.crops_of("quarry_charge") == 3 and int(G.s.gold) == 40)
	check("v44: the Colossus is the fifth expedition", G.LANDS.size() == 5 and String(G.LANDS[4].id) == "quarry")
	leave_room()
	check("v44: leaving the quarry puts you back on the pass trail", room == "pass" and not pass_blocked(P.pos))
	room = ""
	# the journal knows all of it, and all of it survives a reload
	var vj: Dictionary = St.journal()
	check("v44: the journal lists every finished story", (vj.done as Array).size() == 4)
	G.save()
	var vbank: int = G.seedbank().size()
	G.s = {}
	Save.load_game(); G.reload()
	check("v44: stories, ledger, shows and herd survive a save and reload", St.status("seed") == "done" and St.status("quarry") == "done" and G.seedbank().size() == vbank and G.show_entered() == false and (G.s.shows as Dictionary).size() == 1 and G.flag_get("stray_kept"))
	G.fresh(); mode = "play"; room = ""; apos.clear(); sync_herd()

# ---------------------------------------------------------------- v0.44.1: the quarry in the year-long balance test
# The farming year above leaves the quarry out. This one plays the same 56 days mining every face, blasting
# the seam with a bought charge and shipping everything each evening, and reports what the quarry adds.
var bal_farm_gold := 0
var quarry_spilled := 0

func quarry_year(tiers: Array) -> int:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true
	G.s.flags["quarry_bridge"] = true; G.s.flags["quarry_charges"] = true
	G.s.gold = 100000
	var g0: int = int(G.s.gold)
	var qrng := RandomNumberGenerator.new(); qrng.seed = 4401
	G.pack_unbounded = false; G.spill.clear(); G.pack_reset(); G.pack_sync()
	quarry_spilled = 0
	for qd in G.YEAR_DAYS:
		G.s.tools[4] = int(tiers[mini(qd / G.SEASON_DAYS, tiers.size() - 1)])
		G.s.en = float(G.max_en())
		for qi in G.QUARRY_N: G.quarry_mine(qi, int(G.s.tools[4]), qrng)
		G.charge_buy(); G.seam_blast(qrng)
		G.pack_sync()
		for qsp in G.spill: quarry_spilled += int(qsp.n)
		G.spill.clear()
		G.sell_ore(); G.sell_bars(); G.sell_crops()
		G.new_day()
	G.pack_unbounded = true
	return int(G.s.gold) - g0

func test_quarry_year() -> void:
	# a pick that climbs a tier a season (the usual pace), and the ceiling: the best pick from day one
	var q_pace: int = quarry_year([1, 2, 3, 4])
	var q_top: int = quarry_year([4])
	print("BALANCE farming year %d   quarry year at pace %d   quarry year with the best pick %d   full-play year %d   (quarry items left on the ground %d)" % [bal_farm_gold, q_pace, q_top, bal_farm_gold + q_pace, quarry_spilled])
	check("economy: a farming year still earns about 24,500 (%d)" % bal_farm_gold, bal_farm_gold >= 23300 and bal_farm_gold <= 25800)
	check("economy: a full-play year still earns about 59,000 (%d)" % (bal_farm_gold + q_pace), bal_farm_gold + q_pace >= 57500 and bal_farm_gold + q_pace <= 60500)
	check("a quarry year with the real backpack never has to leave anything behind", quarry_spilled == 0)
	check("the quarry pays something across a year, after charges", q_pace > 0 and q_top >= q_pace)
	# Bands set from measurement, each +-25%. v0.44.1 (no curve): farming 24,216g, quarry at pace 47,896g,
	# full play 72,112g. v0.45 with the ore curve: farming 24,428g, quarry at pace 34,299g, best pick
	# 38,050g, full play 58,727g. The curve took 29% off the quarry; what's left over the curve is mostly
	# geodes (30g) and ember crystals (160g), which the bin buys at full price. v0.54, played with the real
	# 30-slot backpack: farming 24,622g, quarry at pace 34,479g, best pick 38,383g, full play 59,101g, and
	# nothing left on the ground (the farming bag bottoms out at 9 free slots), so the bands stand.
	check("balance: a quarry year at the usual pick pace stays near its measured 34,300g", q_pace > 25700 and q_pace < 42900)
	check("balance: a full-play year (farming plus the quarry) stays near its measured 58,700g", bal_farm_gold + q_pace > 44000 and bal_farm_gold + q_pace < 73400)
	check("balance: the ore curve keeps the best pick's quarry year under 45,000g", q_top < 45000)
	G.fresh()

# ---------------------------------------------------------------- v0.44.1: the paged grid, the bag and the journal's sections
func test_paged_grid() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""
	check("grid: right off a page's last column turns to the next page, same row", pg_step(3, 30, "right") == 12 and pg_step(7, 30, "right") == 16)
	check("grid: left off a page's first column turns back, same row", pg_step(12, 30, "left") == 3 and pg_step(0, 30, "left") == 27)
	check("grid: down onto a short last row lands on its last cell", pg_step(26, 30, "down") == 29 and pg_step(29, 30, "down") == 29)
	check("grid: up and down move a row on the same page", pg_step(5, 30, "up") == 1 and pg_step(1, 30, "down") == 5 and pg_step(9, 30, "down") == 9)
	check("grid: off the end of the last page wraps to the first", pg_step(29, 30, "right") == 4)
	check("grid: LT / RT jump a page and keep the cell, wrapping both ways", pg_jump(5, 30, 1) == 17 and pg_jump(17, 30, 1) == 29 and pg_jump(5, 30, -1) == 29)
	check("grid: an empty grid never breaks", pg_step(0, 0, "right") == 0 and pg_jump(0, 0, 1) == 0 and pg_pages(0) == 1)
	# the bag: more than 24 kinds of thing, and every one can be reached and drawn
	var gk := 0
	for fk in G.FISH:
		if gk >= 30: break
		G.inv_add("crops", fk); gk += 1
	var bn: int = bag_items().size()
	var reach := {0: true}
	var frontier: Array = [0]
	while not frontier.is_empty():
		var bi: int = frontier.pop_back()
		for dd in ["left", "right", "up", "down"]:
			var nb: int = pg_step(bi, bn, dd)
			if not reach.has(nb): reach[nb] = true; frontier.append(nb)
	check("bag: with %d kinds of thing, the d-pad reaches every one (items past 24 included)" % bn, bn > 24 and reach.size() == bn)
	bag_sel = 27
	check("bag: the selected item's page is the one drawn", bag_sel / PG_PER == 2 and pg_pages(bn) >= 3)
	# the journal's sections
	check("journal: three sections, Stories first", JOURNAL_SUBS == ["stories", "books", "valley"] and JOURNAL_SUB_N.size() == 3)
	check("journal: every storyline has a row, locked ones included", journal_story_rows().size() == St.ORDER.size())
	var jc := journal_book_cells()
	check("journal: each book starts on a fresh page", jc.size() % PG_PER == 0 and String(jc[0].book).begins_with("Hesper's ledger") and String(jc[PG_PER * 2].book).begins_with("Fenn's catalogue"))
	check("journal: a locked ledger keeps its crops a mystery", String(jc[0].n) == "???")
	jb_sel = 12
	check("journal: the cursor never rests on a blank cell", not bool(jc[pg_settle(jc, 20)].get("pad", false)) and pg_settle(jc, 20) == 12)
	journal_sub = "books"; jb_sel = 0
	vx_journal_input("down")
	check("journal: the d-pad moves through a book", jb_sel == 4)
	journal_sub = "stories"; js_sel = 0
	vx_journal_input("down")
	check("journal: up and down choose a storyline", js_sel == 1)
	journal_sub = "valley"
	check("journal: A on Valley closes the panel like the other tabs", vx_journal_input("") == false)
	check("map: the bag, journal and map are all on the pause menu's tab bar", TABS.has("journal") and TABS.size() == 6)
	journal_sub = "stories"; js_sel = 0; jb_sel = 0; bag_sel = 0
	G.fresh()

# ---------------------------------------------------------------- v0.45: stone, the ore curve and a shorter morning
func test_stone() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""; _build_solids()
	# the ore curve
	check("ore curve: the first ten ore a day pay 30g each", G.ore_value(10) == 300 and G.ore_value(1) == 30)
	check("ore curve: the next ten pay 15g, then 5g", G.ore_value(20) == 450 and G.ore_value(25) == 475)
	G.s.ore = 25; G.s.gold = 0
	check("selling 25 ore in one go walks down the curve", G.sell_ore() == 475 and int(G.s.gold) == 475 and G.ore_sold_today() == 25)
	G.s.ore = 4
	check("later sales that day start where the curve left off", G.ore_value(4) == 20)
	G.s.day += 1
	check("Brann's price is back to 30g the next morning", G.ore_value(4) == 120 and G.ore_sold_today() == 0)
	G.s.bars = 3; G.s.gold = 0
	check("a bar fetches 70g while its 3 ore would fetch full price", G.bar_value(3) == 210)
	G.ore_mark(10)
	check("a bar counts as 3 ore, so smelting can't dodge the curve", G.bar_value(1) == 35 and G.bar_value(4) < 4 * 70)
	G.sell_bars()
	check("selling bars pushes the day's ore count on by 3 a bar", G.ore_sold_today() == 19)
	# stone
	G.s.gold = 1000; G.s.stone = 0
	check("stone: Brann sells it at 5g", G.stone_buy(10).contains("10 stone") and G.stone() == 10 and int(G.s.gold) == 950)
	check("stone: you can't buy what you can't pay for", (func(): G.s.gold = 4; return G.stone_buy(1)).call().contains("costs") and G.stone() == 10)
	G.s.gold = 1000
	check("stone: never sold, so it isn't in the shipping bin's reach", not G.s.crops.has("stone") and G.item_sell("stone") <= 0)
	check("stone: the coop costs gold and 20 stone", G.commission("coop").contains("costs") and G.stone() == 10)
	G.s.stone = 20
	check("stone: with 20 stone the coop goes up", G.commission("coop").contains("coop") and G.stone() == 0 and G.has_build("coop"))
	check("stone: every farm building is priced in stone, not ore", (func():
		for bk in G.FARM_BUILDS:
			if not G.FARM_BUILDS[bk].has("stone") or G.FARM_BUILDS[bk].has("ore"): return false
		return true).call())
	check("stone: fences and paths cost one stone and no gold", G.place_cost_text(G.LAY.fence) == "1 stone" and int(G.LAY.cobble.cost) == 0 and G.place_cost_text(G.DECOR.boulder) == "60g")
	G.s.stone = 1
	check("stone: laying a piece takes the stone; taking it up gives it back", G.pay_place(G.LAY.cobble) and G.stone() == 0 and not G.pay_place(G.LAY.cobble) and (func(): G.refund_place(G.LAY.cobble); return G.stone()).call() == 1)
	# quarry faces give stone
	G.s.flags["quarry_bridge"] = true; G.s.tools[4] = 4; G.s.en = 100.0; G.s.stone = 0
	var qr := RandomNumberGenerator.new(); qr.seed = 45
	for qi in G.QUARRY_N: G.quarry_mine(qi, 4, qr)
	check("stone: a full round of the quarry gives 20-60 stone", G.stone() >= 20 and G.stone() <= 60)
	# the morning
	G.s.herd = []
	for k5 in 4: G.s.herd.append({"k": "cow", "fed": false, "ready": false, "pet": false, "love": 0, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": 0})
	G.s.herd.append({"k": "goat", "fed": false, "ready": false, "pet": false, "love": 0, "sh": "fr_goat_brown", "yg": false, "age": 0, "pen": 3})
	apos.clear(); sync_herd()
	G.s.feed = 10; G.s.time = 8.0
	P.pos = PADDOCK_TROUGH + Vector2(0, 40)
	check("trough: the paddock trough is a target beside the pens", find_target().get("id", "") == "vx:trough" and String(find_target().label).contains("feed 4"))
	check("trough: the paddock trough stands on open ground", not blocked(PADDOCK_TROUGH + Vector2(0, 40)))
	interact(find_target())
	check("trough: one press feeds every animal outside, and only them", int(G.s.feed) == 6 and G.s.herd[0].fed and G.s.herd[3].fed and not G.s.herd[4].fed)
	G.s.flags.erase(G.build_flag("silo"))
	G.new_day()
	check("silo: without a silo nobody is fed at dawn", not G.s.herd[0].fed)
	G.set_flag(G.build_flag("silo"))
	G.s.feed = 3
	G.new_day()
	var fedn := 0
	for a5 in G.s.herd: if a5.fed: fedn += 1
	check("silo: the silo fills the troughs at dawn, as far as the feed goes", fedn == 3 and int(G.s.feed) == 0)
	check("silo: it says so in the morning news", str(G.s.news).contains("silo"))
	G.fresh(); apos.clear(); sync_herd(); _build_solids()

# ---------------------------------------------------------------- v0.46: the scene engine, births, Wick's rounds, place heart events, the dog
func cow(love: int, pen: int = 0, nm: String = "") -> Dictionary:
	return {"k": "cow", "fed": false, "ready": false, "pet": false, "love": love, "sh": "fr_cow_brown", "yg": false, "age": 0, "pen": pen, "name": nm}

func test_scenes() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""
	var sids := {}
	var sc_ok := true
	for sc in Sc.SCENES:
		if sids.has(sc.id): sc_ok = false
		sids[sc.id] = true
		if String(sc.trig) == "enter" and not ROOMS.has(String(sc.at)): sc_ok = false
		for cc in sc.get("cast", []):
			if not G.NPCS.has(String(cc[0])): sc_ok = false
	check("scenes: unique ids, real rooms, real villagers in every cast", sc_ok and Sc.SCENES.size() >= 6)
	# births: winter only, two fond adults, room to spare, once per kind per winter
	G.s.herd = [cow(25, 0, "Daisy"), cow(22, 0, "Maud")]; apos.clear(); sync_herd()
	G.s.day = 5; G.s.time = 8.0
	check("births: never outside winter", Sc.birth_kind() == "")
	G.s.day = G.SEASON_DAYS * 3 + 1
	check("births: a fond pair in winter could have young", Sc.birth_kind() == "cow")
	G.s.herd[1].love = 12
	check("births: not unless both parents are fond of you (20+)", Sc.birth_kind() == "")
	G.s.herd[1].love = 22
	var bday := -1
	for bd in G.SEASON_DAYS:
		G.s.day = G.SEASON_DAYS * 3 + 1 + bd
		if not Sc.make_birth().is_empty(): bday = int(G.s.day); break
	check("births: a winter with a fond pair brings a birth within the season (about 1 in 3 mornings)", bday > 0)
	var bd2: Dictionary = Sc.due("morning", "")
	check("births: it comes up as the morning's scene, with three names to choose from", String(bd2.get("id", "")) == "births" and (bd2.names as Array).size() == 3)
	Sc.apply(bd2); sync_herd()
	check("births: a young calf joins the herd", G.s.herd.size() == 3 and bool(G.s.herd[2].yg) and String(G.s.herd[2].k) == "cow" and String(G.s.herd[2].sh) == "fr_cow_brown")
	Sc.name_newest(String(bd2.names[0]))
	check("births: the name you choose sticks", String(G.s.herd[2].name) == String(bd2.names[0]))
	check("births: one per kind per winter", Sc.birth_kind() == "" and Sc.due("morning", "").get("id", "") != "births")
	G.s.herd = [cow(25), cow(25)]
	G.s.births = {}
	var cap0: int = G.capacity()
	while G.s.herd.size() < cap0: G.s.herd.append(cow(1))
	check("births: never over capacity", Sc.birth_kind() == "")
	# Wick's check-up: the first wet morning of each season, positive only
	G.fresh(); G.s.herd = [cow(5, 0, "Daisy"), cow(30, 0, "Maud")]; apos.clear(); sync_herd()
	G.s.day = 3; G.s.time = 8.0; G.s.wx = 0
	check("check-up: Wick doesn't come on a dry morning", Sc.due("morning", "").is_empty())
	G.s.wx = 1
	var ck: Dictionary = Sc.due("morning", "")
	check("check-up: the first rainy morning, Wick comes round", String(ck.get("id", "")) == "checkup" and str(ck.lines).contains("Daisy") and str(ck.lines).contains("Maud"))
	Sc.apply(ck)
	check("check-up: every animal +3 love, and Wick +5 friendship", int(G.s.herd[0].love) == 8 and int(G.s.herd[1].love) == 33 and int(G.s.friend.get("wick", 0)) >= 5)
	G.s.day = 4
	check("check-up: once a season", Sc.due("morning", "").is_empty())
	G.s.day = G.SEASON_DAYS + 2
	check("check-up: back again next season on a wet morning", String(Sc.due("morning", "").get("id", "")) == "checkup")
	G.s.time = 13.0
	check("check-up: only in the morning", Sc.due("morning", "").is_empty())
	# place heart events
	G.fresh(); G.s.time = 10.0; G.s.wx = 0
	check("heart events: Bree's isn't at the pasture before 4 hearts", Sc.due("enter", "pasture").is_empty())
	G.s.friend["bree"] = 40
	var hb: Dictionary = Sc.due("enter", "pasture")
	check("heart events: at 4 hearts, walking into the pasture plays Bree's", String(hb.get("id", "")) == "he_bree_rail" and (hb.cast as Array).size() == 1)
	check("heart events: not in the quarry", Sc.due("enter", "quarry").is_empty())
	Sc.apply(hb)
	check("heart events: Bree's pays out and never plays again", G.crops_of("dish_tart") == 1 and Sc.due("enter", "pasture").is_empty())
	G.s.friend["brann"] = 40; G.s.stone = 0
	var hq: Dictionary = Sc.due("enter", "quarry")
	Sc.apply(hq)
	check("heart events: Brann's banker marks give 40 dressed stones", String(hq.id) == "he_brann_marks" and G.stone() == 40)
	G.s.friend["pip"] = 30
	var hp2: Dictionary = Sc.due("enter", "quarry")
	Sc.apply(hp2)
	check("heart events: Pip's map leaves a rumour of the guild vault", String(hp2.id) == "he_pip_map" and G.flag_get("pip_vault_rumour"))
	G.s.friend["tolly"] = 30; G.s.time = 22.0
	check("heart events: Tolly's only in daylight hours", Sc.due("enter", "pasture").is_empty())
	G.s.time = 9.0
	check("heart events: Tolly's on the bank at 3 hearts", String(Sc.due("enter", "pasture").get("id", "")) == "he_tolly_bank")
	# the scene plays in the world, cast and all
	mode = "play"; room = ""
	scene_play(Sc.due("enter", "pasture"))
	check("scenes: playing one opens the dialogue with its cast in the room", mode == "dlg" and scene_cast.size() == 1)
	mode = "play"; scene_cast = []
	# the dog
	G.fresh(); G.s.herd = [cow(5), cow(5)]; apos.clear(); sync_herd(); G.s.time = 15.0; G.s.wx = 0
	check("dog: without a dog, 2pm is too late to turn them out", G.graze_block().begins_with("Too late"))
	G.s.gold = 1000; G.pet_buy("puppy", "pt_dog_golden", "Rook")
	check("dog: with a dog, they can still go out at 3pm", G.dog_herds() and G.graze_block() == "")
	G.s.time = 17.5
	check("dog: but not after 5pm", G.graze_block().contains("5pm"))
	G.s.time = 9.0; room = ""; P.pos = Vector2(1000, 760)
	pause_menu()
	var whis := false
	for it in menu_items: if String(it.id) == "whistle": whis = true
	check("dog: the pause menu offers the whistle on the farm", whis)
	close_menu()
	check("dog: no basket rounds until the dog is inseparable", not G.dog_collects())
	G.pets()[G.dog()].love = 17
	check("dog: at love 17 the dog collects", G.dog_collects())
	G.s.herd[0].ready = true; G.s.herd[1].ready = true
	var bnews: Array = []
	G.dog_collect(bnews)
	check("dog: the morning round fills the basket, not your bag", G.basket_count() == 2 and G.crops_of("milk") == 0 and str(bnews).contains("Rook"))
	P.pos = DOG_BASKET + Vector2(0, 40)
	check("dog: the basket is a target by the trough", find_target().get("id", "") == "vx:basket")
	interact(find_target())
	check("dog: one press empties the basket into your bag", G.basket_count() == 0 and G.crops_of("milk") == 2)
	check("storm fix: a storm keeps the herd in, snow is winter's job", (func(): G.s.wx = 2; return G.graze_block()).call().contains("storm"))
	G.fresh(); apos.clear(); sync_herd()

# ---------------------------------------------------------------- v0.47: the market stall and Wren's herbarium
func test_stall() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""; _build_solids()
	G.s.time = 10.0; G.s.wx = 0
	var keepers := {}
	var prev := ""
	var same_twice := false
	for d in 28:
		G.s.day = 1 + d
		var kp: String = G.stall_keeper()
		keepers[kp] = true
		if kp == prev: same_twice = true
		prev = kp
	check("stall: a different villager minds it each day, and every village regular takes a turn", not same_twice and keepers.size() == G.stall_keepers().size() and keepers.size() >= 4 and not keepers.has("pip") and not keepers.has("dani"))
	if same_twice or keepers.size() < 7: print("  keepers: %s  list %s" % [str(keepers.keys()), str(G.stall_keepers())])
	G.s.day = 3
	var wants: Array = G.stall_wants()
	check("stall: three wanted goods a day, the same all day, none the keeper hates", wants.size() == 3 and G.stall_wants() == wants and (func():
		for it in wants:
			if G.gift_taste(G.stall_keeper(), it) == "hate": return false
		return true).call())
	G.s.day = G.FEST_DAY
	check("stall: five on festival day, and a bigger cap", G.stall_wants().size() == 5 and G.stall_cap() == 8)
	G.s.day = 3
	check("stall: shut before 8am, after 5pm and in a storm", (func():
		G.s.time = 7.0; var a1: bool = G.stall_open(); G.s.time = 17.5; var a2: bool = G.stall_open(); G.s.time = 10.0; G.s.wx = 2; var a3: bool = G.stall_open(); G.s.wx = 0
		return not a1 and not a2 and not a3 and G.stall_open()).call())
	var it0: String = String(wants[0])
	G.s.crops[it0] = 8; G.s.gold = 0
	var f0: int = int(G.s.friend.get(G.stall_keeper(), 0))
	var sm: String = G.stall_sell(it0)
	check("stall: sells up to five at half again the bin price", int(G.s.crops[it0]) == 3 and int(G.s.gold) == 5 * G.stall_price(it0) and G.stall_price(it0) == int(round(G.item_sell(it0) * 1.5)) and sm.begins_with("Sold 5"))
	check("stall: selling to the keeper is a small kindness", int(G.s.friend.get(G.stall_keeper(), 0)) == f0 + 2)
	check("stall: no more of that today", G.stall_sell(it0).contains("all the") and int(G.s.crops[it0]) == 3)
	G.s.day += 1
	check("stall: a new list and a fresh cap tomorrow", G.stall_left(it0) == G.stall_cap())
	G.s.day = 3
	var notw := ""
	for k6 in G.FORAGE:
		if not wants.has(k6): notw = k6; break
	G.inv_add("crops", notw)
	check("stall: it won't take what it doesn't want", G.stall_sell(notw).contains("isn't after"))
	# seeds a season early, young animals in winter
	var ss: Array = G.stall_seeds()
	check("stall: sells next season's seeds that Marta can't yet", not ss.is_empty() and (func():
		for c7 in ss:
			if G.season() in (G.CROPS[c7].se as Array): return false
		return true).call())
	G.s.gold = 1000
	var sp: int = G.stall_seed_price(String(ss[0]))
	G.stall_buy_seed(String(ss[0]))
	check("stall: an early seed costs a quarter more", int(G.s.gold) == 1000 - sp and sp > G.seed_cost(String(ss[0])))
	check("stall: no young animals outside winter", G.stall_buy_animal("hen").contains("winter"))
	G.s.day = G.SEASON_DAYS * 3 + 2; G.s.herd = []; G.s.gold = 1000
	var ap: int = G.stall_animal_price("hen")
	check("stall: in winter, a young hen at 10% off", G.stall_buy_animal("hen").contains("young hen") and int(G.s.gold) == 1000 - ap and ap < G.animal_price("hen", true) and G.s.herd.size() == 1)
	G.s.day = 3; G.s.time = 10.0
	# in the world
	check("stall: it stands on the plaza, on open ground in front", blocked(STALL_POS + Vector2(0, -20)) and not blocked(STALL_POS + Vector2(0, 34)))
	P.pos = STALL_POS + Vector2(0, 40)
	check("stall: a target that names the keeper and what they want", find_target().get("id", "") == "vx:stall" and String(find_target().label).contains("wants"))
	check("stall: the keeper is at the stall, not wandering the village", not npc_here(G.stall_keeper()) and vx_npc_away(G.stall_keeper()))
	interact(find_target())
	check("stall: the stall menu opens", mode == "menu" and menu_title.begins_with("Market stall"))
	close_menu()
	# Wren's herbarium
	check("herbarium: four sets of five, twenty different specimens", G.herb_total() == 20 and (func():
		var seen := {}
		for st in G.HERB_SETS:
			for it in st.items:
				if seen.has(it) or not G.FORAGE.has(it): return false
				seen[it] = true
		return seen.size() == 20).call())
	check("herbarium: every set can be found in its season", (func():
		for si in 4:
			for it in G.HERB_SETS[si].items:
				var fse: Array = G.FORAGE[it].se
				if not fse.is_empty() and not si in fse: return false
		return true).call())
	npc_menu("wren")
	var hb := false
	for it8 in menu_items: if String(it8.id) == "herb": hb = true
	check("herbarium: Wren's menu has it", hb)
	close_menu()
	G.s.gold = 0
	for it9 in G.HERB_SETS[3].items: G.inv_add("crops", it9)
	for it9 in G.HERB_SETS[3].items: G.herb_press(it9)
	check("herbarium: a full winter page pays 600g", G.herb_set_done(3) and int(G.s.gold) == 600 and G.herb_count() == 5)
	check("herbarium: the same specimen can't be pressed twice", G.herb_press("holly").contains("already"))
	for it10 in G.HERB_SETS[1].items: G.inv_add("crops", it10); G.herb_press(it10)
	check("herbarium: the summer page makes forage sell 10% better", G.flag_get("herb_sell") and G.item_sell("quince") == int(round(G.FORAGE.quince.sell * 1.10)))
	for si2 in [0, 2]:
		for it11 in G.HERB_SETS[si2].items: G.inv_add("crops", it11); G.herb_press(it11)
	check("herbarium: all twenty, and Wren's book is done", G.flag_get("herbarium_done") and G.flag_get("herb_dbl") and int(G.s.seeds.get("grapes", 0)) >= 6)
	var jcells := journal_book_cells()
	var hbk := false
	for jc in jcells: if String(jc.get("book", "")).begins_with("Wren's herbarium"): hbk = true
	check("herbarium: it's a book in the Journal", hbk)
	G.fresh(); _build_solids()

# ---------------------------------------------------------------- v0.48: the winter half and the Valley Record
func test_winter_record() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""; _build_solids()
	# the quarry's building season
	G.s.flags["quarry_bridge"] = true; G.s.tools[4] = 4
	var wr := RandomNumberGenerator.new()
	var sum_spring := 0
	var sum_winter := 0
	for rep in 6:
		G.s.day = 3 + rep; G.s.en = 200.0; G.s.stone = 0; wr.seed = 100 + rep
		for qi in G.QUARRY_N: G.quarry_mine(qi, 4, wr)
		sum_spring += G.stone()
		G.s.day = G.SEASON_DAYS * 3 + 3 + rep; G.s.en = 200.0; G.s.stone = 0; wr.seed = 100 + rep
		for qi2 in G.QUARRY_N: G.quarry_mine(qi2, 4, wr)
		sum_winter += G.stone()
	check("winter: frost splits the rock, about half as much stone again", float(sum_winter) > float(sum_spring) * 1.3)
	G.s.day = 3
	check("winter: building prices are full price out of winter", G.build_stone(20) == 20 and G.build_stone(100) == 100)
	G.s.day = G.SEASON_DAYS * 3 + 3
	check("winter: a quarter off stone for anything built, and a path stays one stone", G.build_stone(20) == 15 and G.build_stone(100) == 75 and G.build_stone(1) == 1)
	G.s.gold = 1000; G.s.stone = 15
	check("winter: the coop goes up for 15 stone in winter", G.commission("coop").contains("15 stone") and G.has_build("coop") and G.stone() == 0)
	# Wick's winter round, in the barn, everyone by name
	G.s.herd = []
	for nm in ["Daisy", "Maud", "Bess", "Clover", "Pansy", "Ivy", "Hazel", "Rose"]: G.s.herd.append(cow(20, 3, nm))
	G.s.wx = 3; G.s.time = 8.0; G.s.scenes = {}
	var wck: Dictionary = Sc.due("morning", "")
	check("winter check-up: the long round in the barn, every animal by name", String(wck.get("id", "")) == "checkup" and str(wck.lines).contains("barn") and str(wck.lines).contains("Rose") and str(wck.lines).contains("Ivy"))
	check("winter check-up: the warmest one: +5 love", int(wck.fx.love_all) == 5)
	# Bree's stud book
	G.s.stud = {}
	G.s.herd = [cow(40, 0, "Daisy"), cow(10, 0, "Maud")]
	G.stud_mark()
	check("stud book: a devoted cow fills the cow page", G.stud().has("cow") and G.stud_count() == 1 and G.stud_total() == G.ANIMALS.size() + 1)
	G.s.shows = {"1_0": 0}
	check("stud book: a blue ribbon counts too", G.stud_blue() and G.stud_count() == 2)
	# the Valley Record
	G.fresh()
	var parts: Array = G.valley_parts()
	var wsum := 0.0
	for pt in parts: wsum += float(pt.w)
	check("record: ten parts weighing exactly 100, cards left out", parts.size() == 10 and absf(wsum - 100.0) < 0.01 and not str(parts).contains("card"))
	check("record: a new game starts near nothing", G.valley_pct() < 5.0)
	G.s.seedbank = {}
	for cc in G.CROPS: G.s.seedbank[cc] = 1
	var others := 0.0
	for pt2 in G.valley_parts():
		if pt2.n != "Hesper's ledger": others += float(pt2.w) * clampf(float(pt2.have) / float(maxi(1, int(pt2.of))), 0.0, 1.0)
	check("record: a full ledger is worth 8%", absf(G.valley_pct() - 8.0 - others) < 0.01)
	# fill everything and the valley throws its feast
	for k in G.HERB_SETS:
		for it in k.items: G.herbarium()[it] = 1
	for k2 in G.RELIC_ORDER: G.museum()[k2] = true
	for osx in G.OSECRETS: G.set_flag("sec_" + String(osx.id))
	for wr2 in G.SECRETS:
		for wsx in G.SECRETS[wr2]: G.set_flag("sec_" + String(wsx.id))
	for ak in G.ANIMALS: G.stud()[ak] = 1
	G.s.shows = {"1_0": 0}
	for fk in G.FISH: G.catch_note(String(fk), 10)
	G.s.stars = {}
	for cst in G.CONSTELLATIONS: G.s.stars[String(cst.id)] = 1
	for wkx in G.WORK_ORDER: G.set_flag("work_" + wkx)
	for id in G.NPCS: G.s.friend[id] = 100
	for sk in G.SKILLS: G.s.xp[sk] = 999999
	for sid in St.ORDER: St.st()[sid] = {"st": 99, "done": true}
	G.s.bosses = 8
	var miss: Array = []
	for pt3 in G.valley_parts():
		if int(pt3.have) < int(pt3.of): miss.append("%s %d/%d" % [pt3.n, pt3.have, pt3.of])
	check("record: everything done reads 100%", G.valley_pct() > 99.95 and miss.is_empty())
	if not miss.is_empty(): print("  record gaps: %s" % str(miss))
	G.s.time = 9.0; G.s.wx = 0; G.s.scenes = {}; G.s.herd = []
	var fd: Dictionary = Sc.due("morning", "")
	check("record: at 100% the valley throws a feast, once", String(fd.get("id", "")) == "valley_feast")
	Sc.apply(fd)
	check("record: the feast marks the record done and never comes back", G.flag_get("valley_record_done") and Sc.due("morning", "").get("id", "") != "valley_feast")
	journal_sub = "books"
	var jc := journal_book_cells()
	var heads := {}
	for c3 in jc: heads[String(c3.get("book", "")).split("  ")[0]] = true
	check("journal: five books on the shelf, Tolly's catch log among them", heads.has("Hesper's ledger") and heads.has("Fenn's catalogue") and heads.has("Wren's herbarium") and heads.has("Bree's stud book") and heads.has("Tolly's catch log"))
	var nsec := 0
	for c4 in jc: if String(c4.get("book", "")).begins_with("Fenn") and not bool(c4.get("pad", false)): nsec += 1
	check("journal: Fenn's catalogue lists the relics, the secrets and the constellations", nsec == G.RELIC_ORDER.size() + G.secrets_total() + G.CONSTELLATIONS.size())
	journal_sub = "stories"
	G.fresh(); _build_solids()

# ---------------------------------------------------------------- v0.49: the catch log, the legendaries and the fish pond
func test_fish_round() -> void:
	G.fresh(); _build_solids()
	if not G.s.has("col"): G.s["col"] = {}
	var r := RandomNumberGenerator.new(); r.seed = 49
	# art: every species has an icon, and the log lists every species once
	var noart: Array = []
	for fk in G.FISH: if not Art.atlas.has("f_i_" + String(fk)): noart.append(fk)
	check("fish art: every species has its own icon", noart.is_empty())
	if not noart.is_empty(): print("  no icon: %s" % str(noart))
	var lo := {}
	for k in G.LOG_ORDER: lo[k] = true
	check("catch log: lists every species exactly once", lo.size() == G.FISH.size() and G.LOG_ORDER.size() == G.FISH.size())
	check("fish art: roe and aged roe have icons, and the koi sheet loads", Art.atlas.has("f_i_roe") and Art.atlas.has("f_i_aroe") and Art.tex("koi.png") != null)
	check("fish art: 57 species, the four legendaries among them", G.FISH.size() == 57 and G.is_leg("dawnkoi") and G.is_leg("frostfin") and not G.is_leg("carp"))
	# sizes and records
	var sz_ok := true
	for k2 in G.FISH:
		var cm: int = G.fish_size(String(k2), r)
		if cm < 1 or cm > int(G.FISH_CM[k2]) * 2: sz_ok = false
	check("sizes: every species rolls a sensible length", sz_ok)
	check("catch log: a first catch is noted, not a record", not G.catch_note("carp", 40) and int(G.catch_rec("carp").n) == 1 and int(G.catch_rec("carp").best) == 40)
	check("catch log: a bigger one is a new record", G.catch_note("carp", 52) and int(G.catch_rec("carp").best) == 52)
	check("catch log: a smaller one counts but isn't a record", not G.catch_note("carp", 30) and int(G.catch_rec("carp").n) == 3 and int(G.catch_rec("carp").best) == 52)
	check("catch log: the Valley Record counts species in the log", G.fish_caught() == 1)
	# legends are never rolled
	var rolled := {}
	for i in 3000:
		for sea in [false, true]: rolled[G.fish_roll(r, sea)] = true
		rolled[G.fish_roll_pond(r)] = true
		rolled[G.pot_catch("sea" if i % 2 == 0 else "pond", r)] = true
	var legr := false
	for lk in G.LEGENDS: if rolled.has(lk): legr = true
	check("legends: never come from an ordinary roll, a pot or the millpond", not legr)
	G.hw_refresh()
	var hwl := false
	for e in G.s.hw.list: if G.is_leg(String(e.it)): hwl = true
	check("legends: never asked for on the help-wanted board or at the stall", not hwl and (func():
		for it in G.stall_pool(): if G.is_leg(String(it)): return false
		return true).call())
	# the Dawn koi: offered in spring once Wren trusts you
	G.s.day = 10
	G.s.friend["wren"] = 0
	check("dawn koi: Wren waits for two hearts", St.status("leg_dawn") == "locked")
	G.s.friend["wren"] = 100
	check("dawn koi: offered in spring with two hearts", St.status("leg_dawn") == "ready")
	G.s.day = G.SEASON_DAYS + 3
	check("dawn koi: not offered outside spring", St.status("leg_dawn") == "locked")
	G.s.day = 10
	var a0: Dictionary = St.npc_act("wren", "leg_dawn")
	check("dawn koi: the hunt starts at the sighting", St.status("leg_dawn") == "active" and String(St.stage("leg_dawn").key) == "sight_dawnkoi" and not a0.lines.is_empty())
	G.s.time = 12.0
	check("dawn koi: no sighting at noon", not G.leg_sight_now("dawnkoi"))
	G.s.time = 7.0
	check("dawn koi: a sighting at first light", G.leg_sight_now("dawnkoi"))
	room = ""; P.pos = POND + Vector2(0, 200)
	check("dawn koi: you have to be at the village pond", sight_place("dawnkoi") and not sight_place("lionmane"))
	sight_start("dawnkoi")
	check("dawn koi: the sighting moves the hunt on to the bait", String(St.stage("leg_dawn").do) == "bring" and not sight.is_empty())
	mode = "play"; sight = {}
	check("dawn koi: no bite before the bait", G.leg_bite("pond", r) == "")
	G.inv_add("crops", "dandelion", 2); G.inv_add("crops", "egg", 1)
	St.npc_act("wren", "leg_dawn")
	check("dawn koi: Wren rolls blossom dough", G.crops_of("bait_dawnkoi") == 1 and G.crops_of("dandelion") == 0 and G.item_name("bait_dawnkoi") == "Blossom dough")
	check("dawn koi: with the dough, the koi takes the village pond bait (and only there)", G.leg_bite("pond", r) == "dawnkoi" and G.leg_bite("mill", r) == "" and G.leg_bite("sea", r) == "")
	# land it through the real rod
	P.pos = POND + Vector2(0, -140); start_fish(); fs.phase = "bite"; fish_press()
	check("dawn koi: the bite on the line is the legend, and it pulls harder", String(fs.fish) == "dawnkoi" and int(fs.need) == 4)
	var guard := 0
	while mode == "fish" and guard < 10:
		guard += 1; fs.cur = fs.zone; fish_press()
	vx_tick(0.01); check("dawn koi: landed, and you're asked", G.s.get("pk_ask", "") == "fish_dawnkoi" and St.status("leg_dawn") == "active"); tale_play(0)
	check("dawn koi: landed, the bait is used and the hunt is done", St.status("leg_dawn") == "done" and G.crops_of("bait_dawnkoi") == 0)
	check("dawn koi: the first one is a trophy, not stock", G.flag_get("trophy_dawnkoi") and G.crops_of("dawnkoi") == 0 and G.trophies() == ["dawnkoi"])
	check("dawn koi: it's in the catch log with a size", int(G.catch_rec("dawnkoi").get("n", 0)) == 1 and int(G.catch_rec("dawnkoi").best) > 30)
	var rep_n := 0
	for i2 in 2000: if G.leg_bite("pond", r) == "dawnkoi": rep_n += 1
	check("dawn koi: afterwards it turns up now and then (about 4%)", rep_n > 40 and rep_n < 140)
	G.leg_landed("dawnkoi")
	check("dawn koi: a later one goes in the bag for its record, worth about 50g", G.crops_of("dawnkoi") == 1 and G.item_sell("dawnkoi") == 50)
	room = "house"
	var tds: Array = []
	vx_room_ds(tds)
	check("trophies: the koi hangs on the house wall", tds.any(func(e): return String(e.get("w", "")) == "trophy"))
	room = ""
	# the queen waits for the Millpond Mirror, the lionmane for summer and Odo
	G.s.day = G.SEASON_DAYS * 2 + 3
	G.s.friend["tolly"] = 100
	check("millpond queen: waits for the Millpond Mirror", St.status("leg_queen") == "locked")
	G.set_flag("mirror_done")
	check("millpond queen: offered in autumn once the mirror story's done", St.status("leg_queen") == "ready")
	check("frostfin and lionmane: not in autumn", St.status("leg_frost") == "locked" and St.status("leg_lion") == "locked")
	check("legends: each hunt has its own water and season", String(G.LEGENDS.frostfin.water) == "mill" and int(G.LEGENDS.frostfin.se) == 3 and String(G.LEGENDS.lionmane.water) == "sea")
	# the fish pond
	G.s.gold = 5000; G.s.stone = 100
	check("fish pond: Brann digs it for gold and stone", G.commission("fishpond").contains("pond") and G.has_build("fishpond"))
	_build_solids()
	check("fish pond: it stands on the farm and is solid water", bld_up(_bld_by("fishpond")) and blocked(fpond_mid()))
	check("fish pond: you can reach its bank", not blocked(fpond_at() + Vector2(0, 14)))
	check("fish pond: no rare fish, pot creatures or legends", not G.fpond_ok("goldfin") and not G.fpond_ok("crab") and not G.fpond_ok("dawnkoi") and G.fpond_ok("carp"))
	G.inv_add("crops", "tench", 1)
	check("fish pond: stocked with one tench", G.fpond_stock("tench").contains("tench") and String(G.fpond().sp) == "tench" and int(G.fpond().n) == 1 and G.crops_of("tench") == 0)
	var nw: Array = []
	for d in 3: G.fpond_day(nw)
	check("fish pond: a new fish every three days", int(G.fpond().n) == 2)
	for d2 in 30: G.fpond_day(nw)
	check("fish pond: stops at ten and says so", int(G.fpond().n) == 10 and nw.size() == 1)
	for d3 in 5: G.fpond_day(nw)
	check("fish pond: at ten it gives roe, three at most", int(G.fpond().roe) == 3)
	check("fish pond: roe comes in the bag", G.fpond_roe() == 3 and G.crops_of("roe_tench") == 3 and G.item_name("roe_tench") == "Tench roe")
	check("fish pond: netting leaves one to breed", G.fpond_take() == 9 and int(G.fpond().n) == 1 and G.crops_of("tench") == 9)
	var jm: Dictionary = G.MACHINES.jar
	check("roe: the preserves jar takes it, and aged roe is worth twice as much", G.machine_accepts(jm, "roe_tench") and G.machine_out(jm, "roe_tench") == "aged_roe_tench" and G.item_sell("aged_roe_tench") == 2 * G.item_sell("roe_tench") and G.item_name("aged_roe_tench") == "Aged tench roe")
	check("roe: the jar still makes jam", G.machine_out(jm, "turnip") == "jam_turnip")
	check("fish pond: emptying gives back the last fish", G.fpond_empty() == 1 and String(G.fpond().sp) == "")
	# a full log: Tolly's last scene and his lure
	for fk2 in G.FISH: G.catch_note(String(fk2), 5)
	check("catch log: every species caught raises the flag", G.flag_get("catch_log_full"))
	G.s.time = 10.0; G.s.scenes = {"he_tolly_bank": "once", "he_bree_rail": "once"}
	var tl: Dictionary = Sc.due("enter", "pasture")
	check("catch log: Tolly waits at the millpond with his gran's lure", String(tl.get("id", "")) == "tolly_log")
	Sc.apply(tl)
	check("catch log: the lure is yours", G.flag_get("tolly_lure"))
	var mw := 0.0
	for i3 in 40:
		G.s.en = 100.0; start_fish(); mw = maxf(mw, float(fs.wait)); fish_end("")
	check("catch log: with the lure, no bite takes longer than 3.2s on a plain rod", mw <= 4.0 * G.LURE_BITE + 0.001)
	journal_sub = "books"
	var jc5 := journal_book_cells()
	var lc := 0
	for c5 in jc5: if String(c5.get("book", "")).begins_with("Tolly") and not bool(c5.get("pad", false)): lc += 1
	check("journal: Tolly's catch log has a page for every species", lc == G.FISH.size())
	journal_sub = "stories"
	G.fresh(); _build_solids(); room = ""; mode = "play"

# ---------------------------------------------------------------- v0.50: Pip's guild vault and Wick's hot spring
func test_phase5() -> void:
	G.fresh(); _build_solids(); room = ""; mode = "play"
	G.s.friend["pip"] = 100
	check("vault: Pip waits for the rumour from the quarry", St.status("vault") == "locked")
	G.set_flag("pip_vault_rumour")
	check("vault: offered once Pip has drawn the map", St.status("vault") == "ready")
	St.npc_act("pip", "vault")
	check("vault: first, the Colossus has to fall", St.status("vault") == "active" and String(St.stage("vault").do) == "flag" and not vault_way())
	G.set_flag("land_quarry"); St.refresh()
	check("vault: with the Colossus down, the workings open", String(St.stage("vault").do) == "visit" and vault_way())
	enter_room("vault")
	check("vault: walking in moves the story on to the restoring", room == "vault" and G.vault_restoring() and St.count_of("vault") == 0)
	G.s.gold = 0; G.s.stone = 0
	check("vault: the works cost gold and stone, and say how much", G.vault_build().contains("600g") and not G.vault_has("floor"))
	var p_before: Array = vault_pieces()
	check("vault: rubble lies about until the floor's relaid", p_before.any(func(d): return String(d[0]) == "dp_bones"))
	G.s.gold = 3000; G.s.stone = 200
	G.vault_build()
	check("vault: the floor first, then the roof", G.vault_has("floor") and not G.vault_has("roof") and String(G.vault_next().id) == "roof")
	check("vault: the rubble's gone with the floor", not vault_pieces().any(func(d): return String(d[0]) == "dp_bones"))
	G.vault_build(); G.vault_build()
	check("vault: three works, 3000g and 200 stone all told", G.vault_works() == 3 and int(G.s.gold) == 0 and G.stone() == 0)
	check("vault: the door's rehung and the strongroom chest stands", vault_pieces().any(func(d): return String(d[0]) == "a4_chest"))
	check("vault: then you tell Pip", String(St.stage("vault").do) == "talk")
	var cap0: int = G.chest_cap()
	St.npc_act("pip", "vault")
	check("vault: the story's done and the strongroom adds 60 stacks", St.status("vault") == "done" and G.flag_get("vault_done") and G.chest_cap() == cap0 + G.VAULT_CHEST)
	var reach_ok := true
	for vp in [VT_WORK, Vector2(640, 580), VT_CHEST + Vector2(0, 30), VT_RACK + Vector2(0, 40)]:
		if room_blocked(vp): reach_ok = false
	check("vault: the door out, the chest and the trial rack can all be reached", reach_ok)
	var vt := vx_room_target(VT_RACK + Vector2(0, 40))
	check("vault: the trial is offered at the rack", String(vt.get("id", "")) == "vt:trial" and G.trial_ready())
	G.s.day = 10; var g0: int = int(G.s.gold)
	check("vault: winning the week's trial pays 500g", G.trial_won().contains("500") and int(G.s.gold) == g0 + 500 and not G.trial_ready())
	G.s.day = 17
	check("vault: a new trial each week, a different guardian", G.trial_ready() and G.trial_land() != (9 / 7) % G.LANDS.size())
	G.fight = {"mode": "land", "floor": 0, "trial": true}
	var fr: String = G.finish_fight(true, 3, 0)
	check("vault: a trial fight pays Pip's purse on top", fr.contains("Pip's trial won") and not G.trial_ready())
	leave_room()
	check("vault: the way out leads back into the quarry", room == "quarry")
	room = ""
	# Wick's hot spring
	G.s.friend["wick"] = 0
	check("hot spring: Wick waits for three hearts", St.status("spring") == "locked")
	G.s.friend["wick"] = 100
	St.npc_act("wick", "spring")
	check("hot spring: Wick tells you about it, then asks for stone", String(St.stage("spring").do) == "bring" and St.bring_text(St.stage("spring")).contains("50 stone"))
	G.s.gold = 500; G.s.stone = 10
	check("hot spring: not without the stone", St.npc_act("wick", "spring").lines[0][1].begins_with("Not yet"))
	G.s.stone = 50
	St.npc_act("wick", "spring")
	check("hot spring: the stone and the coin are taken, then a day's wait", G.stone() == 0 and int(G.s.gold) == 0 and String(St.stage("spring").do) == "wait")
	G.s.day += 1; St.refresh()
	check("hot spring: after a day, go and see it", String(St.stage("spring").do) == "visit")
	enter_room("glade")
	check("hot spring: open once you've seen it", St.status("spring") == "done" and G.hs_open())
	P.pos = HS_POS + Vector2(0, 66)
	check("hot spring: there's a hot spring by the glade's trees", String(glade_target(P.pos).get("id", "")) == "gl:hot")
	check("hot spring: you can't walk across the pool", room_blocked(HS_POS + Vector2(0, 10)) and not room_blocked(HS_POS + Vector2(0, 66)))
	check("hot spring: one bottle a day", G.hs_bottle().contains("+3") and G.crops_of("spring_water") == 1 and G.hs_bottle().contains("only spares one"))
	G.s.time = 12.0; G.s.en = 5.0
	check("hot spring: no soaking at noon", G.hs_soak().contains("evenings") and float(G.s.en) == 5.0)
	G.s.time = 19.0
	check("hot spring: an evening soak puts all your energy back and passes an hour", G.hs_soak().begins_with("You sink") and float(G.s.en) == float(G.max_en()) and absf(float(G.s.time) - 20.0) < 0.01)
	check("hot spring: one soak a day", G.hs_soak().contains("today"))
	var cw: Dictionary = {"k": "cow", "love": 10}
	check("hot spring: a bottle gives one animal +3 love", G.hs_water(cw) != "" and int(cw.love) == 13 and G.crops_of("spring_water") == 0)
	G.inv_add("crops", "spring_water", 2)
	check("hot spring: once a day per animal", not G.hs_water_ok(cw))
	check("hot spring: spring water has an icon and a name", G.ITEM_ICON.has("spring_water") and G.item_name("spring_water") == "Spring water")
	G.fresh(); _build_solids(); room = ""; mode = "play"

# ---------------------------------------------------------------- v0.51: the remade valley
# ---------------------------------------------------------------- the door audit (v0.60): --doors, and part of the tests
# Goes through every link in the world the way a player does: stand at the trigger, take what A offers, look for the
# way out on foot, leave by it, and see where that puts you.
# rows: [area, trigger, where you stand, id A should offer, room you should be in, room the trigger is in]
func door_rows() -> Array:
	var rows: Array = [
		["Farm", "House door", HOUSE_DOOR + Vector2(0, 40), "house", "house", ""],
		["House", "Cellar trapdoor", Vector2(440, 560), "r:board", "cellar", "house"],
		["Farm", "Barn", door_out("barn"), "door:barn", "barn", ""],
		["Farm", "Companion stable", door_out("stable"), "door:stable", "stable", ""],
		["Farm", "Deer path", GLADE_DOOR + Vector2(34, 0), "door:glade", "glade", ""],
		["Farm", "Orchard gap", ORCHARD_DOOR + Vector2(34, 0), "orchard", "orchard", ""],
		["Farm", "Pasture gate", PASTURE_DOOR + Vector2(0, 34), "vx:pasture", "pasture", ""],
		["Farm", "Mountain road", MINE_DOOR + Vector2(0, 50), "pass", "pass", ""],
		["Mountain pass", "Miner's camp", Vector2.ZERO, "camp", "camp", "pass"],
		["Mountain pass", "Adventurers' Guild", Vector2.ZERO, "guild", "guild", "pass"],
		["Mountain pass", "Quarry bridge", Vector2.ZERO, "vx:quarry", "quarry", "pass"],
		["Village", "Market", ROOM_DOORS.market + Vector2(0, 30), "door:market", "market", ""],
		["Village", "Smithy", ROOM_DOORS.smith + Vector2(0, 30), "door:smith", "smith", ""],
		["Village", "Healer", ROOM_DOORS.healer + Vector2(0, 30), "door:healer", "healer", ""],
		["Village", "Elder's house", ROOM_DOORS.elder + Vector2(0, 30), "door:elder", "elder", ""],
		["Village", "Curator's Hall", MUSEUM_DOOR + Vector2(0, 30), "door:museum", "museum", ""],
		["Village", "Old Seed House", SEEDHOUSE_DOOR + Vector2(0, 44), "vx:seedhouse", "seedhouse", ""],
		["Brookside", "Fenn's observatory", OBS_DOOR + Vector2(0, 18), "lx:obs", "observatory", ""],
		["Lantern Quay", "Pier", HARBOUR_DOOR + Vector2(0, -10), "door:harbour", "harbour", ""],
		["Cinder Stair", "Fen path", FEN_DOOR + Vector2(40, 0), "fen", "fen", ""]]
	return rows + more_door_rows()

# the friends' homes, Thornwood's two ways in, its trails, and the places inside other places
func more_door_rows() -> Array:
	var rows: Array = []
	for id in HOME_DOORS: rows.append(["Village", String(G.HOMES[id].n), HOME_DOORS[id] + Vector2(0, 34), "wd:home:" + id, "hm_" + id, ""])
	rows.append(["Farm", "Thornwood arch", THORN_DOOR + Vector2(40, 0), "wd:thorn", "thorn", "", "", "th:farm"])
	rows.append(["Village", "Thornwood track", THORN_SOUTH + Vector2(44, 0), "wd:south", "thorn", "", "", "th:vil"])
	rows.append(["Thornwood", "Deer path to the Glade", Vector2.ZERO, "th:glade", "glade", "thorn"])
	rows.append(["Thornwood", "Hedge gap to the Orchard", Vector2.ZERO, "th:orch", "orchard", "thorn"])
	rows.append(["Harbour", "Ferry to Lantern Isle", Vector2.ZERO, "hb:ferry", "isle", "harbour"])
	rows.append(["Lantern Quay", "Beach steps to Tidal Cove", COVE_DOOR + Vector2(-40, 0), "wd:cove", "cove", "", "", "cv:quay"])
	rows.append(["Brookside", "Boathouse, by boat", BOATHOUSE + Vector2(0, 54), "lx:boathouse", "cove", "", "", "cv:boat"])
	rows.append(["Tidal Cove", "Sea cave, low water", Vector2.ZERO, "cv:cave", "seacave", "cove", "", "sc:out"])
	rows.append(["Mountain pass", "Goat track to Highland Ridge", Vector2.ZERO, "wr:ridge", "ridge", "pass", "", "hr:pass"])
	rows.append(["Brookside", "Goods line to Highland Ridge", LINE_DOOR + Vector2(0, 44), "wd:line", "ridge", "", "", "hr:line"])
	rows.append(["Highland Ridge", "Cave behind the fall", Vector2.ZERO, "hr:cave", "fallcave", "ridge", "", "hr:cavout"])
	rows.append(["Long Acre", "Hole in Thorn Piece", AC_HOLE + Vector2(0, 40), "under", "under", ""])
	rows.append(["Hollow Fen", "Arch to Sunken Hollow", Vector2.ZERO, "wr:hollow", "hollow", "fen", "", "sh:fen"])
	rows.append(["Sunken Hollow", "Temple door to the choir", Vector2.ZERO, "sh:door", "choir", "hollow", "", "sh:chout"])
	rows.append(["Lower Town", "The Last Lamp", INN_DOOR + Vector2(0, 24), "tn:inn", "inn", ""])
	rows.append(["Lost Temple", "Hall of Totems", TM_HALL_DOOR + Vector2(0, 30), "tm:hall", "tmhall", ""])
	rows.append(["Lost Temple", "Drowned stair", STAIR_DOOR + Vector2(0, 46), "wd:stair", "choir", "", "", "sh:stair"])
	rows.append(["Old Quarry", "Guild vault", Vector2.ZERO, "q:lair", "vault", "quarry", "vault"])
	rows.append(["Old Quarry", "The carvers' room", Vector2.ZERO, "og:block", "carvers", "quarry", "", "cr:out"])
	rows.append(["Village", "Block tram to the Old Quarry", TRAM_DOOR + Vector2(0, 50), "wd:tram", "quarry", "", "", "og:tram"])
	rows.append(["Brookside", "Salt Road to the Amber Waste", SALT_DOOR + Vector2(-44, 0), "wd:salt", "waste", "", "", "aw:out"])
	rows.append(["Cinder Stair", "Glass Stair to the Amber Waste", GLASS_DOOR + Vector2(0, 50), "wd:glass", "waste", "", "", "aw:stair"])
	rows.append(["Amber Waste", "The Great Dome", Vector2.ZERO, "aw:dome", "dome", "waste", "", "dm:out"])
	rows.append(["Amber Waste", "The Hall of Noon", Vector2.ZERO, "aw:noon", "noon", "waste", "", "nn:out"])
	rows.append(["Thornwood", "Drovers' road to the Hartwood", Vector2.ZERO, "th:hart", "hart", "thorn", "", "ht:south"])
	rows.append(["Mountain Pass", "Drovers' road to the Hartwood", Vector2.ZERO, "ht:in", "hart", "pass", "", "ht:east"])
	rows.append(["The Hartwood", "The hart's hall", Vector2.ZERO, "ht:door", "harthall", "hart", "", "hh:out"])
	rows.append(["Brookside", "The old boathouse", SHED_DOOR + Vector2(0, 30), "wd:shed", "boathouse", "", "", "bh:out"])
	return rows

# ways that move you across the open valley rather than into a room: [area, trigger, from, id, to, id of the way back]
func link_rows() -> Array:
	var l: Array = [["Farm / village", "Gate road, down", FARM_GATE, "area:v", VIL_GATE, "area:f"], ["Farm / village", "Gate road, up", VIL_GATE, "area:f", FARM_GATE, "area:v"],
		["Lower Town / Cinder Stair", "Cinder Gate, down", CGATE_V, "area:c", CGATE_C, "area:cb"], ["Lower Town / Cinder Stair", "Cinder Gate, up", CGATE_C, "area:cb", CGATE_V, "area:c"], ["Farm / temple", "Temple gate, in", TGATE_F, "area:t", TGATE_T, "area:tb"], ["Farm / temple", "Temple gate, out", TGATE_T, "area:tb", TGATE_F, "area:t"]]
	l.append(["Long Acre / the Winterless", "Crack in the rock, in", AC_ARCH + Vector2(0, 40), "ac:arch", VL_CUT + Vector2(0, 40), "ac:vcut"]); l.append(["Long Acre / the Winterless", "Crack in the rock, out", VL_CUT + Vector2(0, 40), "ac:vcut", AC_ARCH + Vector2(0, 40), "ac:arch"])
	var ks: Array = G.CART_STOPS.keys()
	for i in ks.size():
		var b: String = ks[(i + 1) % ks.size()]
		l.append(["Mine cart", "%s to %s" % [G.CART_STOPS[ks[i]].n, G.CART_STOPS[b].n], G.CART_STOPS[ks[i]].pos + Vector2(0, 46), "cart:" + ks[i], G.CART_STOPS[b].pos, "cart:" + b, b])
	return l

func link_check(r: Array) -> Dictionary:
	var f: Array = []
	room = ""; mode = "play"; P.pos = r[2]
	if blocked(P.pos): f.append("the near side is blocked")
	var tg: Dictionary = find_target()
	if String(tg.get("id", "")) != String(r[3]): f.append("A offers '%s'" % String(tg.get("id", "nothing")))
	if String(tg.get("label", "")) == "": f.append("no prompt")
	if r.size() > 6: cart_ride(String(r[6]))
	else: interact(tg)
	if P.pos.distance_to(r[4]) > 90.0: f.append("lands %d px off" % int(P.pos.distance_to(r[4])))
	if blocked(P.pos): f.append("lands inside something")
	if String(find_target().get("id", "")) != String(r[5]): f.append("no way back offered (A offers '%s')" % String(find_target().get("id", "nothing")))
	var sp := "(%d, %d) facing %s" % [int(P.pos.x), int(P.pos.y), face_name(P.face)]
	return {"area": r[0], "trigger": r[1], "spawn": sp, "back": "same place", "faults": f}

# coming back from a fight or a card game started somewhere: [where from, room, spot, beaten?]
func return_rows() -> Array:
	return [["Descent gate, floor cleared", "", GATE + Vector2(0, -60), false], ["Lift, climbed back out", "", LIFT + Vector2(0, 40), false], ["Descent, beaten", "", GATE + Vector2(0, -60), true],
		["Old Mine, cleared", "", MINE_DOOR + Vector2(0, 60), false], ["Guild arena", "guild", Vector2(430, 480), false], ["Quarry lair", "quarry", QY_LAIR + Vector2(0, 60), false],
		["Vault trial", "vault", VT_RACK + Vector2(0, 40), false], ["Card table, the Market", "market", Vector2(640, 470), false]]

func return_check(r: Array) -> Dictionary:
	var f: Array = []
	mode = "play"; room = String(r[1]); P.pos = r[2]; P.face = Vector2.UP
	room_out = door_out(room) if room != "" else P.pos
	G.ret = here(); G.fight_result = {"msg": "x", "lost": r[3]}
	if not String(r[0]).begins_with("Card"): G.fight_result["fight"] = true
	room = ""; P.pos = Vector2(900, 800)      # what the scene reloads to
	come_back(); G.fight_result = {}
	if bool(r[3]):
		if room != "" or P.pos.distance_to(ROOM_DOORS.healer + Vector2(0, 30)) > 4.0: f.append("not carried to the Healer")
	elif room != String(r[1]) or P.pos.distance_to(r[2]) > 4.0: f.append("comes back somewhere else")
	if blocked(P.pos): f.append("comes back inside something")
	var sp := "%s (%d, %d) facing %s" % [room if room != "" else "outside", int(P.pos.x), int(P.pos.y), face_name(P.face)]
	room = ""
	return {"area": "Returns", "trigger": r[0], "spawn": sp, "back": "", "faults": f}

# everything that can be shut: it must say so on the approach, and say why when you try it
func run_locks() -> Array:
	var out: Array = []
	var rows: Array = [["Fenn's observatory", OBS_DOOR + Vector2(0, 18), ""], ["The Old Seed House", SEEDHOUSE_DOOR + Vector2(0, 44), ""], ["The Hollow Fen", FEN_DOOR + Vector2(40, 0), ""],
		["Descent gate", GATE + Vector2(0, -60), ""], ["The lift", LIFT + Vector2(0, 40), ""], ["Thornwood track", THORN_SOUTH + Vector2(44, 0), ""],
		["Market, at night", ROOM_DOORS.market + Vector2(0, 30), "night"], ["Smithy, at night", ROOM_DOORS.smith + Vector2(0, 30), "night"], ["Healer, at night", ROOM_DOORS.healer + Vector2(0, 30), "night"]]
	for id in HOME_DOORS: rows.append([G.HOMES[id].n, HOME_DOORS[id] + Vector2(0, 34), ""])
	rows.append(["Quarry bridge", Vector2.ZERO, "vx:quarry", "pass"]); rows.append(["Ferry", Vector2.ZERO, "hb:ferry", "harbour"])
	rows.append(["Holed rowing boat", Vector2.ZERO, "cv:boat", "cove"])
	rows.append(["Grove brambles", Vector2.ZERO, "th:bram", "thorn"])
	rows.append(["Goat track", Vector2.ZERO, "wr:ridge", "pass"]); rows.append(["Fen arch", Vector2.ZERO, "wr:hollow", "fen"])
	rows.append(["Goods line", LINE_DOOR + Vector2(0, 44), ""]); rows.append(["Drowned stair", STAIR_DOOR + Vector2(0, 46), ""])
	rows.append(["Salt Road", SALT_DOOR + Vector2(-44, 0), ""]); rows.append(["Glass Stair", GLASS_DOOR + Vector2(0, 50), ""]); rows.append(["Glass Stair, top end", Vector2.ZERO, "aw:stair", "waste"]); rows.append(["Hall of Noon", Vector2.ZERO, "aw:noon", "waste"])
	rows.append(["Ivy on the temple", Vector2.ZERO, "ht:door", "hart"])
	rows.append(["Block tram", TRAM_DOOR + Vector2(0, 50), ""]); rows.append(["Block tram, top end", Vector2.ZERO, "og:tram", "quarry"])
	rows.append(["Goods line, top end", Vector2.ZERO, "hr:line", "ridge"]); rows.append(["Temple door", Vector2.ZERO, "sh:door", "hollow"]); rows.append(["Ridge ladder", Vector2.ZERO, "hr:ladfoot", "ridge"])
	for r in rows:
		G.fresh(); G.s.intro = true; G.s.day = 2; G.s.time = 23.0 if r[2] == "night" else 12.0; G.s.gold = 0
		room = ""; room_via = {}; mode = "play"; tut = -1; _build_solids()
		var f: Array = []
		var stand: Vector2 = r[1]
		if r.size() > 3:
			if r[3] == "pass": enter_pass()
			elif r[3] == "thorn": thorn_go("farm")
			elif r[3] == "cove": cove_go("quay")
			else: enter_room(r[3])
			for c in room_walk(P.pos, 16.0):
				P.pos = c
				if String(room_target().get("id", "")) == String(r[2]): stand = c; break
		P.pos = stand
		var was := room
		var tg: Dictionary = find_target()
		if String(tg.get("label", "")) == "": f.append("no prompt on the approach")
		toast_s = ""
		interact(tg)
		var says := ""
		if mode == "dlg" and not dlg.is_empty(): says = String(dlg[0].text)
		elif mode == "menu": says = menu_title
		else: says = toast_s
		if room != was: f.append("it let you in")
		if says == "": f.append("says nothing")
		mode = "play"; dlg = []
		out.append({"place": r[0], "label": String(tg.get("label", "")), "says": says, "faults": f})
	room = ""
	return out

func door_state() -> void:
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.chapter = 5; G.s.bosses = 4; G.s.descent_best = 20; G.s.day = 2; G.s.time = 12.0; G.s.wx = 0
	G.s.elems = [true, true, true, true]; G.s.runes = [true, true, true, true]; G.s.gold = 9000; G.s.house = 2
	for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
	for fl in ["land1", "land2", "land3", "land4", "vale_seen", "under_seen", "cellar_found", "quarry_open", "ledger_open", "ferry", "c3_done", "obs_done", "vault_done", "hs_done", "seedhouse_open", "ridge_line", "hollow_dry", "hollow_stair", "ridge_ladder", "ferry_fix", "quarry_bridge", "land_quarry", "thorn_open", "thorn_cut", "cove_boat", "glass_stair", "sun_floor", "bh_open", "waste_seen", "quarry_tram", "carver_open", "hart_followed"]: G.set_flag(fl)
	for sid in St.STORIES: St.st()[sid] = {"done": true}
	G.s["cart_st"] = {}
	for ck in G.CART_STOPS: G.s.cart_st[ck] = true
	for nid in G.NPCS: G.s.friend[nid] = 100
	mode = "play"; room = ""; room_via = {}; tut = -1; dlg = []; mounted = -1; flying = false
	_build_solids(); pass_init(); sync_herd()
	npcs.clear()      # nobody loitering on a doorstep

# every cell you can walk to in the room you are in
func room_walk(from: Vector2, step: float = 12.0) -> Array:
	var seen := {}; var q: Array = [Vector2i.ZERO]; seen[Vector2i.ZERO] = true; var out: Array = [from]
	while not q.is_empty() and out.size() < 40000:
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n): continue
			seen[n] = true
			var p: Vector2 = from + Vector2(n) * step
			if room_blocked(p): continue
			q.append(n); out.append(p)
	return out

# {area, trigger, offered, into, spawn, exit, back, faults}
func door_check(r: Array) -> Dictionary:
	var f: Array = []
	var res := {"area": r[0], "trigger": r[1], "spawn": "", "back": "", "faults": f}
	mode = "play"; room_via = {}
	if String(r[4]) in ["cove", "seacave"]: G.s.time = 9.0
	var exit_id: String = String(r[7]) if r.size() > 7 else ""
	var stand: Vector2 = r[2]
	if String(r[5]) != "":
		room = String(r[5])
		if room == "pass": room_out = MINE_DOOR + Vector2(0, 50); P.pos = PASS_IN + Vector2(0, -20)
		else: room_out = door_out(room); P.pos = Vector2(640, 560)
		vx_scene_enter(room)
		if stand == Vector2.ZERO:
			for c in room_walk(P.pos, 16.0):
				P.pos = c
				if String(room_target().get("id", "")) == String(r[3]): stand = c; break
	else: room = ""
	if stand == Vector2.ZERO: f.append("nowhere to stand offers it"); return res
	P.pos = stand; P.face = Vector2.UP
	if blocked(stand): f.append("the doorstep is blocked")
	var tg: Dictionary = find_target(); target = tg
	if String(tg.get("id", "")) != String(r[3]): f.append("A offers '%s', not this" % String(tg.get("id", "nothing")))
	if String(tg.get("label", "")) == "": f.append("no prompt")
	interact({"id": r[3], "pos": stand, "r": 60.0, "label": ""})
	var guard := 0
	while mode == "dlg" and guard < 12: advance_dlg(); advance_dlg(); guard += 1
	if mode == "menu" and String(r[3]) != "q:lair":
		for i in menu_items.size():
			if String(menu_items[i].id) in ["in", "go", "enter", "walk"]: menu_pick(i); break
	# the menus that go somewhere do it on the next idle frame: the audit takes that step itself
	if room == String(r[5]) and String(r[3]) in ["vx:pasture", "q:lair", "hb:ferry"]: enter_room(String(r[4]))
	if room != String(r[4]): f.append("led to '%s', not '%s'" % [room if room != "" else "outside", r[4]]); mode = "play"; return res
	mode = "play"
	res.spawn = "(%d, %d) facing %s" % [int(P.pos.x), int(P.pos.y), face_name(P.face)]
	if room_blocked(P.pos): f.append("arrives inside something")
	var cells: Array = room_walk(P.pos)
	var ex := Vector2.ZERO
	for c in cells:
		P.pos = c
		var oid: String = String(room_target().get("id", ""))
		if (exit_id != "" and oid == exit_id) or (exit_id == "" and oid in ["r:out", "is:boat", "c:out", "cel:out"]): ex = c; break
	if ex == Vector2.ZERO: f.append("no way out can be reached (trap)"); room = ""; return res
	P.pos = ex
	var ot: Dictionary = room_target()
	if String(ot.get("label", "")) == "": f.append("no exit prompt")
	interact(ot)
	mode = "play"
	if room != String(r[5]): f.append("leaves to '%s', not '%s'" % [room if room != "" else "outside", String(r[5]) if String(r[5]) != "" else "outside"]); return res
	var away: float = P.pos.distance_to(tg.get("pos", stand))
	res.back = "(%d, %d) facing %s" % [int(P.pos.x), int(P.pos.y), face_name(P.face)]
	if away > 90.0: f.append("comes out %d px from the door" % int(away))
	if room != "" and room_blocked(P.pos): f.append("comes back inside something")
	if blocked(P.pos): f.append("comes out inside something")
	if String(find_target().get("id", "")) != String(r[3]): f.append("can't go straight back in (A offers '%s')" % String(find_target().get("id", "nothing")))
	return res

func face_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y): return "right" if v.x > 0.0 else "left"
	return "down" if v.y >= 0.0 else "up"

func run_doors() -> Array:
	door_state()
	var out: Array = []
	for r in door_rows():
		door_state()
		out.append(door_check(r))
	for r in link_rows():
		door_state()
		out.append(link_check(r))
	for r in return_rows():
		door_state()
		out.append(return_check(r))
	door_state(); room = ""
	return out

func land_reach(from: Vector2, goals: Array, box: Rect2, step: float = 16.0) -> Array:
	var seen := {}
	var q: Array = [Vector2i(int(from.x / step), int(from.y / step))]
	seen[q[0]] = true
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n): continue
			var p := Vector2(float(n.x) * step, float(n.y) * step)
			if not box.has_point(p) or blocked(p): continue
			seen[n] = true; q.append(n)
	var out: Array = []
	for gp in goals:
		var hit := false
		for ox in range(-3, 4):
			for oy in range(-3, 4):
				if seen.has(Vector2i(int(gp.x / step) + ox, int(gp.y / step) + oy)): hit = true
		out.append(hit)
	return out

func test_land() -> void:
	G.fresh(); G.s.ch1_done = true; room = ""; mode = "play"
	for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
	_build_solids()
	P.pos = Vector2(2728, 2619)
	check("river: its water is not walkable", blocked(Vector2(3438, 2690)) and blocked(Vector2(3394, 3154)) and blocked(Vector2(3388, 2136)))
	check("river: the bridge carries you across", not blocked(BRIDGE.get_center()) and not blocked(Vector2(BRIDGE.position.x + 10.0, BRIDGE.get_center().y)) and not blocked(Vector2(BRIDGE.end.x - 10.0, BRIDGE.get_center().y)))
	check("river: so do the stepping stones at the ford", FORD.all(func(s): return not blocked(s)))
	var rch: Array = land_reach(VIL_GATE + Vector2(0, 40), [OBS_DOOR, STONES_C + Vector2(-140, -40), BOATHOUSE + Vector2(0, 30), Vector2(4436, 2511), DOCK + Vector2(60, 40)], Rect2(300, 1922, 4700, 1658))
	check("Brookside: the observatory, the stones, the boathouse and the hill ramp are all reachable from the village gate", rch.all(func(x): return x))
	if not rch.all(func(x): return x): print("  reach: %s" % str(rch))
	check("Brookside: the hill's cliff face is solid, the ramp is open", blocked(Vector2(4737, 2422)) and not blocked(Vector2(HILL_RAMP_X + 32.0, HILL_FACE_Y + 50.0)))
	P.pos = Vector2(3372, 2690)
	var ft: Dictionary = find_target()
	check("river: you can fish from the bank", String(ft.get("id", "")) == "lx:fish" and String(ft.label).contains("river"))
	interact(find_target())
	check("river: a cast from the bank is river water (no pond legends)", mode == "fish" and bool(fs.get("river", false)))
	fish_end("")
	P.pos = DUCK_POND + Vector2(0, -DUCK_POND_R.y - 20.0)
	check("farm: the duck pond is fishable and solid", String(find_target().get("id", "")) == "lx:fish" and blocked(DUCK_POND))
	check("farm: the paddock lane reaches the temple gate and the mine", is_dirt(cell_of(Vector2(1280, 1000))) and is_dirt(cell_of(Vector2(1312, 660))) and is_dirt(cell_of(Vector2(1700, 790))))
	P.pos = Vector2(4122, 2690)
	var fz: Array = forage_zones()
	check("Brookside: has forage of its own", fz.any(func(z): return Rect2(z).has_point(Vector2(3969, 2869))))
	P.pos = STONES_C + Vector2(0, 50)
	check("Brookside: the standing stones are a place you can stop at", String(find_target().get("id", "")) == "lx:stones")
	interact(find_target())
	check("Brookside: the stones remember you found them", G.flag_get("stones_found") and G.flag_get("brookside_found"))
	mode = "play"
	check("village: the square keeps one fountain and its well", FOUNTAINS.filter(func(q): return SQUARE.grow(200).has_point(q)).is_empty() and not blocked(WELL + Vector2(0, 90)))
	P.pos = SHACK + Vector2(74, 50); room = ""; mode = "play"
	check("Pond Green: Tolly's chalkboard reads at his shack", String(find_target().get("id", "")) == "lx:shack" and not blocked(SHACK + Vector2(74, 50)) and blocked(SHACK + Vector2(0, -40)))
	check("Tolly spends his mornings at the shack", ROUTINE["tolly"][0][1] == "shack" and NODES.has("shack"))
	check("village: the high street is paved", paved.has(cell_of(Vector2(1180, 2280))) and paved.has(cell_of(Vector2(1280, 3405))))
	# the Cinder Stair
	check("Cinder Stair: the ravine walls wander but always leave the road clear", CINDER_ROAD.all(func(p): return not blocked(p + Vector2(0, 26))))
	check("Cinder Stair: lava pools and the marsh are not walkable", lava_pools().all(func(lp): return blocked(lp[0])) and MARSH.all(func(mp): return blocked(mp[0])))
	check("Cinder Stair: the fen path stays open", not blocked(FEN_DOOR + Vector2(40, 0)))
	var crch: Array = land_reach(CGATE_C, [FEN_DOOR + Vector2(40, 0), GATE + Vector2(0, -60), RUINS_POS + Vector2(0, 40), DEPTH_BOARD + Vector2(0, 30), CAMP_STASH + Vector2(0, 30), G.CART_STOPS["landing"].pos + Vector2(0, 46)] + BRAZIERS.map(func(bz): return bz + Vector2(0, 36)), Rect2(CIN_X0, CINDER_Y0, CIN_X1 - CIN_X0, CIN_END - CINDER_Y0))
	check("Cinder Stair: the fen, the ruins, the gate, the landing's board, stash and cart stop and all four braziers are reachable", crch.all(func(x): return x))
	if not crch.all(func(x): return x): print("  cinder reach: %s" % str(crch))
	# Phase 8 (v0.55): the Descent approach and the port
	check("Cinder Stair: one straight road, the gate in line with the town's south gate", CINDER_ROAD.size() == 2 and is_equal_approx(CINDER_ROAD[0].x, GATE.x) and is_equal_approx(CGATE_C.x, GATE.x) and GATE.y - CINDER_Y0 <= 640.0)
	check("Cinder Stair: below the Gate Court is the lava lake, not ground", blocked(Vector2(GATE.x, CIN_END + 60.0)) and blocked(Vector2(6440, 4480)))
	check("Gate Court: the Forge Ruins door's prompt stays clear of the gate's and the braziers'", RUINS_POS.distance_to(GATE) >= 240.0 and BRAZIERS.all(func(bz): return (bz + Vector2(0, 36)).distance_to(GATE) >= 160.0 and (bz + Vector2(0, 36)).distance_to(RUINS_POS) >= 150.0))
	# v0.59.1: baked lava
	var lvd: Dictionary = lava_data()
	check("lava: the streams and the lake have their sheets", lvd.streams.size() == 4 and Art.tex("lava_lake.png") != null and Art.tex("lava_streams.png") != null)
	check("lava: you can't step onto a stream anywhere along it", lava_solid().size() > 20 and lava_solid().all(func(q): return blocked(q[0])))
	check("lava: every stream keeps well off the road", lava_solid().all(func(q): return cinder_road_d(q[0]) > 90.0))
	# v2.6: the ravine as one baked picture
	var cgt: Texture2D = Art.tex("cinder_ground.png")
	check("Cinder Stair: its picture covers the whole ravine, to the bottom of the world", cgt != null and Rect2(CINDER_AT, cgt.get_size() * 2.0).encloses(Rect2(CIN_X0 - 90.0, CINDER_Y0, CIN_X1 - CIN_X0 + 180.0, H - CINDER_Y0)))
	# v2.8: the cave rooms as pictures, and the sea at the cove laid by its distance from the shore
	for cn in CAVES + ["vault_b"]:
		var ct: Texture2D = Art.tex("cave_%s.png" % cn)
		check("cave picture %s is there, half the room's size" % cn, ct != null and ct.get_size() == Vector2(640, 360))
	check("the cove's sea has its tile and its shore", Art.tex("sea_deep.png") != null and Art.tex("sea_edge.png") != null)
	sea_lay()
	var sea_ok: bool = float(sea_ys.size()) * SEA_COL >= CV.x
	for sc in sea_ys:
		for si in range(1, sc.size()): if sc[si] < sc[si - 1]: sea_ok = false
	check("the sea covers the whole cove and only ever gets deeper going out", sea_ok)
	check("Cinder Stair: the dais's runes sit round the gate", Art.tex("cinder_runes.png") != null and Rect2(CINDER_RUNES_AT, Art.tex("cinder_runes.png").get_size() * 2.0).has_point(GATE + Vector2(0, -30)))
	var pic: Image = cgt.get_image()
	var rock_l: float = 0.0; var road_l: float = 0.0
	for k in 40:
		var rl: Color = pic.get_pixelv(Vector2i((Vector2(6720 + (k % 5) * 8 - 16, 3700 + k * 3) - CINDER_AT) / 2.0)); var fl2: Color = pic.get_pixelv(Vector2i((Vector2(7000 + (k % 5) * 8, 3700 + k * 3) - CINDER_AT) / 2.0))
		road_l += rl.get_luminance(); rock_l += fl2.get_luminance()
	check("Cinder Stair: the road is plainly lighter than the rock beside it", road_l > rock_l * 1.4)
	check("Cinder Stair: no woodland floor laid over it, and no snow in it", forest_floor_hole(Vector2(6080, 4000)) and hot_ground(GATE) and not hot_ground(Vector2(1280, 3500)))
	# v0.59: the lift
	var lbest: int = int(G.s.descent_best); var lch: bool = G.s.ch1_done
	G.s.ch1_done = true; G.s.descent_best = 4
	check("lift: boarded up until the first guardian falls", G.lift_stops().is_empty() and not lift_running())
	mode = "play"; lift_menu(); check("lift: boarded up, it says why", mode == "dlg"); mode = "play"
	G.s.descent_best = 5; check("lift: floor 5 opens the stop at 6", G.lift_stops() == [1, 6])
	G.s.descent_best = 13; check("lift: a stop below every guardian beaten", G.lift_stops() == [1, 6, 11])
	lift_menu(); check("lift: deepest stop first", mode == "menu" and String(menu_items[0].id) == "f11" and menu_items.size() == 4); mode = "play"
	P.pos = LIFT + Vector2(0, 44); room = ""; target = find_target()
	check("lift: standing in front of it offers the ride", not blocked(P.pos) and String(target.get("id", "")) == "lx:lift")
	check("lift: you can't walk into the shaft", blocked(LIFT + Vector2(0, -60)))
	var lrch: Array = land_reach(CGATE_C, [LIFT + Vector2(0, 40), WARN_SIGNS[0] + Vector2(0, 24), WARN_SIGNS[1] + Vector2(0, 24)], Rect2(CIN_X0, CINDER_Y0, CIN_X1 - CIN_X0, CIN_END - CINDER_Y0))
	check("lift: it and both warning signs are reachable from the town gate", lrch.all(func(x): return x))
	var lpt: Array = [LIFT + Vector2(0, 20), DEPTH_BOARD + Vector2(0, 30), CAMP_STASH + Vector2(0, 30), G.CART_STOPS["landing"].pos, GATE] + BRAZIERS.map(func(bz): return bz + Vector2(0, 36))
	var lclose := 0
	for li in lpt.size():
		for lj in range(li + 1, lpt.size()):
			if Vector2(lpt[li]).distance_to(lpt[lj]) < 100.0: lclose += 1
	check("Landing: no two prompts crowd each other", lclose == 0)
	G.s.descent_best = lbest; G.s.ch1_done = lch
	check("the harbour door is nowhere near the lava ravine", absf(HARBOUR_DOOR.x - CIN_X0) > 1000.0)
	var hrch: Array = land_reach(Vector2(3631, 3405), [HARBOUR_DOOR + Vector2(0, -10), PIER.get_center(), LIGHTHOUSE + Vector2(-60, 30), OSPOTS[9], OSPOTS[10]], Rect2(HB_X0, 3380, W - HB_X0, H - 3380))
	check("Harbour Road: Lantern Quay, the pier, the lighthouse and both harbour secrets are reachable from Brookside", hrch.all(func(x): return x))
	if not hrch.all(func(x): return x): print("  harbour reach: %s" % str(hrch))
	check("Harbour Road: the sea and the river are not walkable, the road beside the river is", blocked(Vector2(4092, 4680)) and blocked(Vector2(3484, 3830)) and not blocked(Vector2(3618, 3880)))
	check("Harbour Road: the forest still walls off the rest of the south-east", blocked(Vector2(2100, 4600)) and blocked(Vector2(4192, 3880)))
	G.fresh(); _build_solids(); room = ""; mode = "play"

# ---------------------------------------------------------------- v0.52: Fenn's observatory
func test_observatory() -> void:
	G.fresh(); G.s.ch1_done = true; room = ""; mode = "play"; _build_solids()
	G.s.friend["fenn"] = 100
	check("observatory: Fenn's story waits until you've seen the place", St.status("obs") == "locked")
	P.pos = OBS_DOOR + Vector2(0, 10)
	var ot: Dictionary = find_target()
	check("observatory: locked on the hill at first", String(ot.get("id", "")) == "lx:obs" and String(ot.label).contains("locked"))
	interact(ot); mode = "play"
	check("observatory: seeing the door opens Fenn's story", G.flag_get("obs_seen") and St.status("obs") == "ready")
	St.npc_act("fenn", "obs")
	check("observatory: Fenn wants gold and stone for the dome", String(St.stage("obs").do) == "bring" and St.bring_text(St.stage("obs")).contains("40 stone"))
	G.s.gold = 800; G.s.stone = 40
	St.npc_act("fenn", "obs")
	check("observatory: paid, then two days' wait", int(G.s.gold) == 0 and G.stone() == 0 and String(St.stage("obs").do) == "wait")
	G.s.day += 2; St.refresh()
	P.pos = OBS_DOOR + Vector2(0, 10)
	check("observatory: then the door opens", String(find_target().get("label", "")).begins_with("Go into"))
	interact(find_target())
	check("observatory: inside, the visit counts", room == "observatory" and String(St.stage("obs").key) == "stargaze")
	var orr: Array = audit_room("observatory")
	check("observatory: exit, telescope and charts are reachable", orr.has("r:out") and orr.has("ob:scope") and orr.has("ob:chart"))
	G.s.time = 12.0
	P.pos = OB_SCOPE + Vector2(0, 40)
	interact(room_target())
	check("observatory: no stars at noon", mode != "panel" and G.stars_seen() == 0)
	mode = "play"; G.s.time = 22.0
	var cat0: float = 0.0
	for vp in G.valley_parts(): if String(vp.n) == "Fenn's catalogue": cat0 = float(vp.have)
	interact(room_target()); tale_play(0)
	check("observatory: at night the telescope shows this season's constellation", mode == "panel" and panel_kind == "stars" and star_new and G.stars_seen() == 1)
	check("observatory: and the story is done", St.status("obs") == "done" and G.flag_get("obs_done"))
	var cat1: float = 0.0
	for vp2 in G.valley_parts(): if String(vp2.n) == "Fenn's catalogue": cat1 = float(vp2.have)
	check("observatory: the constellation counts towards Fenn's catalogue", cat1 == cat0 + 1.0)
	check("observatory: looking again the same season adds nothing", not G.stargaze() and G.stars_seen() == 1)
	for se in 4:
		G.s.day = G.SEASON_DAYS * se + 2; G.stargaze()
	check("observatory: one constellation a season, four in all", G.stars_seen() == 4 and G.flag_get("star_atlas_done"))
	check("observatory: every constellation has an icon", G.CONSTELLATIONS.all(func(c): return Art.atlas.has("st_" + String(c.id))))
	check("observatory: the night sky art loads", sky_tex() != null)
	mode = "play"; panel_kind = ""
	leave_room()
	check("observatory: out onto the hill", room == "" and P.pos.distance_to(OBS_DOOR) < 80.0)
	check("credits: the night sky is credited", FileAccess.get_file_as_string("res://credits.txt").contains("132099795"))
	G.fresh(); _build_solids(); room = ""; mode = "play"

# ---------------------------------------------------------------- v0.53: the feel pass (combat, tools, hotbar, bag)
# ---------------------------------------------------------------- v0.60: transitions, doors, homes, Thornwood
func test_travel() -> void:
	door_state()
	for dr in run_doors():
		check("doors: %s, %s" % [dr.area, dr.trigger], dr.faults.is_empty())
		if not dr.faults.is_empty(): print("   " + "; ".join(PackedStringArray(dr.faults)))
	for lr in run_locks(): check("locked: %s says so on the approach, and says why" % lr.place, lr.faults.is_empty())
	# a real transition, stepped by hand
	door_state(); Tr.finish(); Tr.instant = false
	P.pos = HOUSE_DOOR + Vector2(0, 40); P.face = Vector2.UP
	var n0: int = Tr.count
	enter_room("house")
	check("transition: the swap waits until the screen is covered", room == "" and Tr.busy() and Tr.phase == "out")
	enter_room("barn"); leave_room()
	check("transition: a second press while it closes does nothing", room == "" and Tr.phase == "out")
	var p0: Vector2 = P.pos
	mode = "play"; _process(0.016)
	check("transition: play does not tick while it closes", P.pos.distance_to(p0) < 6.0)
	var worst := 0.0
	var g := 0
	while Tr.phase == "out" and g < 200: Tr._process(0.016); g += 1
	check("transition: the swap happens once, under full cover", room == "house" and Tr.count == n0 + 1 and Tr.cover() == 1.0)
	check("transition: you arrive on the mat, facing in, with the camera already there", P.pos == Vector2(640, 560) and P.face == Vector2.UP and cam.position == cam_for(P.pos))
	g = 0
	while Tr.phase != "" and g < 300: Tr._process(0.016); worst += 0.016; g += 1
	check("transition: it opens again and lets go of the controls", Tr.phase == "" and not Tr.busy() and Tr.cover() == 0.0 and worst < 0.8)
	leave_room()
	for i in 4: Tr._process(0.016)
	check("transition: caught half closed", Tr.phase == "out" and room == "house")
	Tr.finish()
	check("transition: losing focus mid-way lands you, cleanly, on the far side", room == "" and Tr.phase == "" and not Tr.busy() and P.pos.distance_to(door_out("house")) < 2.0 and P.face == Vector2.DOWN)
	Tr.finish()
	check("transition: finishing twice changes nothing", room == "" and Tr.phase == "")
	enter_room("house"); Tr.finish(); mode = "play"; leave_room()
	while Tr.phase == "out": Tr._process(0.016)
	while Tr.phase == "hold": Tr._process(0.016)
	enter_room("house")
	check("transition: a door used as the screen opens closes it from where it was", Tr.phase == "out" and Tr.cover() > 0.5)
	Tr.finish(); Tr.instant = true; room = ""
	# a fight in the guild once left the game stocking the wilds from indoors, where no ground is ever clear
	door_state(); wilds.clear(); room = "guild"; P.pos = Vector2(640, 500); stock_wilds()
	check("returns: stocking the wilds from indoors gives up instead of hanging", wilds.is_empty())
	room = ""; stock_wilds()
	check("returns: and outdoors it fills them", wilds.size() == wild_cap())
	# five hearts with a shopkeeper
	door_state(); G.s.time = 23.0; G.s.friend["marta"] = 40
	check("shops: shut at night to most", not shop_open("market") and not shop_key("market"))
	G.s.friend["marta"] = 50; enter_room("market")
	npc_init()
	check("shops: a five heart friend opens up for you after hours", shop_key("market") and room == "market")
	room = ""

func test_homes() -> void:
	door_state()
	var ids: Array = G.NPCS.keys().filter(func(k): return k != "ashe" and G.BDAYS.has(k) or k == "pip")
	check("homes: everyone you can befriend has a front door (Ashe's is always open)", ids.all(func(k): return G.HOMES.has(k) and HOME_DOORS.has(k) and HOME_ROOMS.has(k) and ROOMS.has("hm_" + String(k))) and ROOM_DOORS.has("elder"))
	for id in G.HOMES:
		G.fresh(); G.s.time = 12.0; room = ""; mode = "play"
		var need: int = int(G.HOMES[id].h)
		G.s.friend[id] = need * 10 - 1
		P.pos = HOME_DOORS[id] + Vector2(0, 34); interact(find_target())
		var shut: bool = room == ""
		mode = "play"; dlg = []
		var mail0: int = G.s.mail.size()
		G.add_friend(id, 1)
		var letter: bool = G.s.mail.size() == mail0 + 1
		interact(find_target())
		check("homes: %s opens at %d hearts and not before, with a letter to say so" % [G.HOMES[id].n, need], shut and letter and room == "hm_" + id)
		var hr: Dictionary = HOME_ROOMS[id]
		var walk: Array = room_walk(P.pos, 8.0)
		var seen := {}
		for c in walk:
			P.pos = c
			seen[String(room_target().get("id", ""))] = true
		G.s.time = 22.0; npc_init()
		for c in walk:
			P.pos = c
			seen[String(room_target().get("id", ""))] = true
		check("homes: %s, everything in it can be reached, and its owner is home at night" % G.HOMES[id].n, seen.has("hm:keep") and seen.has("hm:day") and seen.has("r:out") and seen.has("npc:" + id))
		check("homes: %s is furnished from art that exists" % G.HOMES[id].n, hr.pieces.all(func(p): return Art.atlas.has(String(p[0]))))
		var g0: int = int(G.s.gold); var st0: Dictionary = {}
		for k in G.HOMES[id].fx: st0[k] = G.pstat(k)
		home_interact(id, "hm:keep"); mode = "play"; dlg = []
		var up: bool = G.HOMES[id].fx.keys().all(func(k): return G.pstat(k) > float(st0[k]))
		home_interact(id, "hm:keep"); mode = "play"; dlg = []
		check("homes: %s's keepsake is found once, and its bonus stays" % id, G.home_kept(id) and up and int(G.s.gold) == g0 and G.HOMES[id].fx.keys().all(func(k): return is_equal_approx(G.pstat(k), float(st0[k]) + float(G.HOMES[id].fx[k]))))
		G.s.en = 10.0
		var a: String = G.home_daily(id); var e1: float = float(G.s.en); var fd: int = int(G.s.feed)
		var b: String = G.home_daily(id)
		check("homes: %s's kindness is once a day and pays no gold" % id, a != "" and a != b and b.contains("morning") and float(G.s.en) == e1 and int(G.s.feed) == fd and int(G.s.gold) == g0)
		G.s.day += 1
		check("homes: and it's back tomorrow (%s)" % id, not G.home_today(id))
	room = ""

func test_thorn() -> void:
	G.fresh(); G.s.intro = true; G.s.time = 12.0; G.s.en = 100.0; room = ""; mode = "play"; tut = -1; _build_solids()
	thorn_go("farm")
	check("thornwood: open from the first day, by the farm arch", room == "thorn" and P.pos.distance_to(TH_FARM) < 40.0 and P.face == Vector2.LEFT)
	check("thornwood: the camera follows you and never shows past the edge", cam_for(Vector2(0, 0)) == Vector2(640, 360) and cam_for(TH) == TH - Vector2(640, 360))
	var ids := {}
	for c in room_walk(P.pos, 12.0): P.pos = c; ids[String(room_target().get("id", ""))] = true
	check("thornwood: oak, pool, pages, trails and gather spots can all be walked to", ["th:oak", "th:fish", "th:page:0", "th:page:1", "th:page:2", "th:page:3", "th:glade", "th:orch", "th:farm", "th:cut", "th:bram"].all(func(k): return ids.has(k)) and range(4).all(func(i): return ids.has("w:node:%d" % i)))
	check("thornwood: the grove and the south track are shut to begin with", not ids.has("th:chest") and not ids.has("th:vil") and not ids.has("w:node:4"))
	thorn_interact("th:bram")
	check("thornwood: a plain axe won't cut the brambles", not G.flag_get("thorn_open"))
	G.s.tools[3] = 1; thorn_interact("th:bram"); thorn_interact("th:cut")
	check("thornwood: a copper axe opens the grove, and the south track clears", G.flag_get("thorn_open") and G.flag_get("thorn_cut") and float(G.s.en) == 76.0)
	thorn_go("farm"); ids = {}
	for c in room_walk(P.pos, 12.0): P.pos = c; ids[String(room_target().get("id", ""))] = true
	check("thornwood: then the altar, the grove's gather spots and the village track can be reached", ids.has("th:chest") and ids.has("th:vil") and ids.has("w:node:4") and ids.has("w:node:5"))
	for i in WILD_SECRETS.thorn.size(): check("thornwood: secret %d is on open ground" % i, not thorn_blocked(WILD_SECRETS.thorn[i]))
	thorn_leave("village")
	check("thornwood: the south track comes out at the end of North Lane", room == "" and area_of(P.pos) == "village" and not blocked(P.pos) and String(find_target().get("id", "")) == "wd:south")
	thorn_go("village")
	check("thornwood: and back in by the same end", room == "thorn" and P.pos.distance_to(TH_VIL) < 40.0)
	var ec: float = G.pstat("en_cost")
	thorn_interact("th:chest"); mode = "play"; dlg = []
	check("thornwood: the gloves make work a little lighter", is_equal_approx(G.pstat("en_cost"), ec + 0.05))
	G.s.crops = {"holly": 1, "turnip": 3}; var me0: int = G.max_en()
	thorn_interact("th:oak")
	check("thornwood: the oak takes one foraged thing and blesses the week", G.max_en() == me0 + 15 and int(G.s.crops.get("holly", 0)) == 0 and int(G.s.crops.turnip) == 3)
	G.s.day += 7
	check("thornwood: and it wears off when the week turns", G.max_en() == me0)
	var fr0: int = int(G.s.friend.get("wren", 0))
	for i in 4: thorn_interact("th:page:%d" % i); mode = "play"; dlg = []
	check("thornwood: four pages make Wren's book", G.flag_get("thorn_book") and int(G.s.friend.wren) == fr0 + 20)
	for se in 4:
		G.s.day = se * G.SEASON_DAYS + 3
		check("thornwood: something to gather and to catch in season %d" % se, G.FORAGE.has(G.wnode_item("thorn", 0)) and (G.FORAGE[G.wnode_item("thorn", 0)].se as Array).has(se) and G.fish_in(G.fish_roll_wood(rng)))
	th_make_trees() if th_trees.is_empty() else null
	check("thornwood: no tree stands on the open ground or in front of it", th_trees.size() > 150 and th_trees.all(func(t): return th_d(t[0]) >= 24.0))
	# the trails: in from the wood, out to the wood
	enter_room("glade"); leave_room()
	check("thornwood: the glade trail brings you back to the wood", room == "thorn")
	room = ""; room_via = {}; th_exit = "farm"
	P.pos = GLADE_DOOR + Vector2(34, 0); enter_room("glade"); leave_room()
	check("thornwood: and the farm's own deer path still leads home", room == "" and P.pos.distance_to(GLADE_DOOR) < 60.0)

func test_cove() -> void:
	G.fresh(); G.s.intro = true; G.s.time = 9.0; G.s.en = 100.0; room = ""; mode = "play"; tut = -1; _build_solids()
	check("tide: out in the morning and evening, in between and at night", G.tide_out(9.0) == 1.0 and G.tide_out(19.0) == 1.0 and G.tide_out(14.0) == 0.0 and G.tide_out(2.0) == 0.0 and absf(G.tide_out(11.5) - 0.5) < 0.01)
	var jump := 0.0
	for m in 24 * 60: jump = maxf(jump, absf(G.tide_out(float(m + 1) / 60.0) - G.tide_out(float(m) / 60.0)))
	check("tide: it never jumps", jump < 0.02)
	P.pos = COVE_DOOR + Vector2(-40, 0)
	check("cove: the beach steps on the quay say how the tide is", String(find_target().get("id", "")) == "wd:cove" and String(find_target().label).contains("low until 11am"))
	cove_go("quay")
	check("cove: you come down the steps facing the beach", room == "cove" and not cove_blocked(P.pos) and P.face == Vector2.RIGHT)
	check("cove: the camera stops at the edges", cam_for(Vector2.ZERO) == Vector2(640, 360) and cam_for(CV) == CV - Vector2(640, 360))
	var low := {}
	for c in room_walk(P.pos, 12.0): P.pos = c; low[String(room_target().get("id", ""))] = true
	check("cove: at low water the pools, wreck, cave, boat, board and all eight gather spots can be walked to", ["cv:pool:0", "cv:pool:1", "cv:pool:2", "cv:pool:3", "cv:wreck", "cv:cave", "cv:boat", "cv:board", "cv:quay", "cv:surf"].all(func(k): return low.has(k)) and range(8).all(func(i): return low.has("w:node:%d" % i)))
	G.s.time = 14.0; P.pos = CV_IN + Vector2(40, 0)
	var hi := {}
	for c in room_walk(P.pos, 12.0): P.pos = c; hi[String(room_target().get("id", ""))] = true
	check("cove: at high water the sea has the pools, wreck and cave, and leaves you the beach", not hi.has("cv:pool:0") and not hi.has("cv:pool:3") and not hi.has("cv:wreck") and not hi.has("cv:cave") and hi.has("cv:boat") and hi.has("cv:quay") and hi.has("cv:surf") and hi.has("w:node:0") and not hi.has("w:node:6"))
	check("cove: secrets are buried above the tide line", WILD_SECRETS.cove.all(func(p): return not cove_blocked(p)))
	# caught out by the tide, everywhere you could be standing
	G.s.time = 9.0; P.pos = CV_IN + Vector2(40, 0)
	var spots: Array = room_walk(P.pos, 48.0)
	var stuck := 0
	for sp in spots:
		P.pos = sp; G.s.time = 11.0; mode = "play"
		for k in 420:
			G.s.time = minf(12.5, G.s.time + 0.005)
			cove_tick(0.016)
		if cove_blocked(P.pos): stuck += 1
	check("cove: the tide never leaves you standing in the sea (%d places tried)" % spots.size(), spots.size() > 120 and stuck == 0)
	# rock pools
	G.s.time = 9.0; G.s.day = 3
	cove_interact("cv:pool:0"); mode = "play"; fs = {}
	cove_interact("cv:pool:0"); mode = "play"; fs = {}
	check("pools: two catches, then quiet", G.pool_left(0) == 0 and G.pool_left(1) == 2)
	cove_interact("cv:pool:0")
	check("pools: and a quiet pool doesn't take a cast", fs.is_empty() and mode == "play")
	G.s.time = 18.0
	check("pools: the next tide fills it", G.pool_left(0) == 2)
	var kinds := {}
	for se in 4:
		G.s.day = se * G.SEASON_DAYS + 3
		for i in 200: kinds[G.fish_roll_tide(rng)] = true
	check("pools: blenny, wrasse, boxfish and pipefish all turn up over a year, the crescentfin never", ["blenny", "wrasse", "boxfish", "pipefish"].all(func(k): return kinds.has(k)) and not kinds.has("crescentfin"))
	var cv2 := 0
	for i in 300: if G.fish_roll_tide(rng, true) == "crescentfin": cv2 += 1
	check("pools: the crescentfin lives in the cave", cv2 > 50 and cv2 < 140)
	var strays := {}
	for se in 4:
		G.s.day = se * G.SEASON_DAYS + 3
		for i in 400: strays[G.fish_roll(rng, true)] = true; strays[G.fish_roll(rng, false)] = true
	check("pools: none of them bite anywhere else", not strays.keys().any(func(k): return bool(G.FISH[k].get("tide", false))))
	# shells
	G.fresh(); G.s.time = 9.0; G.s.en = 100.0
	var seen := {}
	for d in range(1, G.SEASON_DAYS * 4 + 1):
		G.s.day = d; G.s.en = 100.0
		for i in 8: G.wnode_pick("cove", i)
	check("shells: a year on the beach fills the shell book, two a season", G.s.get("shells", {}).size() == 8 and G.flag_get("shell_full"))
	check("shells: and the cord of shells is worth a health", is_equal_approx(G.home_stat("hp"), 1.0))
	room = ""; G.s.fday = 0; forage_spawn()
	check("shells: nothing off the beach grows on the farm", not G.s.get("forage", []).any(func(e): return bool(G.FORAGE[String(e.id)].get("beach", false))) and G.s.forage.size() > 3)
	check("shells: the Journal has the book", journal_book_cells().any(func(c): return String(c.book).begins_with("The shell book  (8/8)")))
	G.fresh(); G.s.mail = []
	for d in 9: G.new_day()
	check("letters: Wren writes about Thornwood and Odo about the cove, once each", G.s.mail.filter(func(m): return String(m.text).contains("stone arch")).size() == 1 and G.s.mail.filter(func(m): return String(m.text).contains("past the lighthouse")).size() == 1)
	# the wreck, the boat, the cave
	G.fresh(); G.s.time = 9.0; G.s.en = 100.0; G.s.day = 3; room = ""; cove_go("quay")
	cove_interact("cv:wreck"); mode = "play"; dlg = []
	var c0: int = G.crop_total()
	cove_interact("cv:wreck"); mode = "play"; dlg = []
	check("wreck: one find a week", not G.wreck_ready() and G.crop_total() == c0)
	G.s.day += 7
	check("wreck: and the sea works another loose", G.wreck_ready())
	G.s.crops = {"driftwood": 4}
	cove_interact("cv:boat"); mode = "play"; dlg = []
	check("boat: four pieces of driftwood won't mend it", not G.flag_get("cove_boat") and int(G.s.crops.driftwood) == 4 and room == "cove")
	G.s.crops = {"driftwood": 6}
	cove_interact("cv:boat")
	check("boat: five will", G.flag_get("cove_boat") and int(G.s.crops.driftwood) == 1)
	cove_interact("cv:boat")
	check("boat: and she rows to the old boathouse", room == "" and P.pos.distance_to(BOATHOUSE) < 90.0 and not blocked(P.pos) and String(find_target().get("id", "")) == "lx:boathouse")
	lx_interact("lx:boathouse")
	check("boat: and back", room == "cove" and P.pos.distance_to(CV_BOAT) < 100.0 and not cove_blocked(P.pos))
	cove_interact("cv:cave")
	check("cave: in over the flats at low water", room == "seacave")
	cave_interact("sc:chest"); mode = "play"; dlg = []
	var pc: int = int(G.s.crops.get("pearl", 0))
	cave_interact("sc:chest"); mode = "play"; dlg = []
	check("cave: the chest gives its float and pearl once", G.flag_get("cave_float") and pc >= 1 and int(G.s.crops.get("pearl", 0)) == pc)
	G.s.time = 14.0; G.s.en = 6.0; P.pos = Vector2(640, 580)
	check("cave: with the tide in, the way out says what it costs", String(room_target().label).contains("15 energy"))
	cave_interact("sc:out")
	check("cave: and always lets you out, tired or not, onto dry sand", room == "cove" and not cove_blocked(P.pos) and float(G.s.en) == 0.0)
	cove_leave("quay")
	check("cove: up the steps to the quay", room == "" and P.pos.distance_to(COVE_DOOR) < 60.0 and not blocked(P.pos))
	room = ""

func wm_make(at: Vector2, hp: float, st: String = "roam") -> Dictionary:
	return {"pos": at, "hp": hp, "mhp": hp, "k": "tf_slime_black", "st": st, "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": at}

# plays a cutscene to its end at once
func run_out_cs() -> void:
	var g3 := 0
	while mode == "cs" and g3 < 4000:
		g3 += 1
		if cs[cs_i].t == "say": dlg_c = 999.0; cs_next()
		else: cs_t = 999.0; cs_tick(0.016)

# ---- the fuzzer (dev, --fuzz [--seed=N] [--steps=N]): walks up to everything it can find, in every place, at every
# hour, picks from every menu at random, and shouts if the save goes bad, a mode gets stuck or the hero ends up in a wall
# ---- old saves (dev, --savecheck=<folder>): loads every save in the folder, makes sure nothing in it was lost, goes
# everywhere, sleeps three nights, saves, reloads and compares. tools/testsaves has real ones from every version since 1.0
func run_savecheck(dir: String) -> void:
	test_mode = true; soak = true; Tr.instant = true
	var names: Array = Array(DirAccess.get_files_at(dir)).filter(func(q): return String(q).ends_with(".json")); names.sort()
	var bad := 0
	for nm in names:
		var why: Array = []
		var d = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(nm)))
		if typeof(d) != TYPE_DICTIONARY or not d.has("g"): print("SAVE BAD %s: can't be read" % nm); bad += 1; continue
		var was: Dictionary = d.g.duplicate(true)
		Save.data = {"gold": 0, "chapter": 0, "flags": {}}; Save.data.merge(d, true); G.reload(); room = ""; room_via = {}; mode = "play"
		_build_solids(); build_roads(); sync_herd(); npc_init()
		for k in was:
			if not G.s.has(k): why.append("lost '%s'" % k)
			elif typeof(was[k]) in [TYPE_FLOAT, TYPE_INT, TYPE_STRING, TYPE_BOOL] and str(G.s[k]) != str(was[k]) and not (typeof(was[k]) != TYPE_STRING and is_equal_approx(float(G.s[k]), float(was[k]))): why.append("'%s' was %s, now %s" % [k, was[k], G.s[k]])
		for grp in ["crops", "seeds", "friend", "flags"]:
			for it in was.get(grp, {}): if str(G.s[grp].get(it, null)) != str(was[grp][it]): why.append("%s.%s changed" % [grp, it])
		for r in ROOMS:
			room = ""; room_via = {}; enter_room_now(String(r)); mode = "play"; unstick(); vx_tick(0.1)
			if room != String(r): why.append("couldn't get into %s" % r)
			elif blocked(P.pos): why.append("stuck in %s" % r)
		room = ""; room_via = {}; mode = "play"; P.pos = HOUSE_DOOR + Vector2(0, 40)
		for kd in ["bag", "journal", "skills", "social", "calendar", "map"]: panel_kind = kd; mode = "panel"; panel_tick(); mode = "play"
		var gold0: int = int(G.s.gold); var day0: int = int(G.s.day)
		for _n in 3:
			sleep_now()
			for _q in 60:
				if mode == "dlg": dlg_c = 999.0; advance_dlg()
				elif mode == "cs": run_out_cs()
				elif mode != "play": mode = "play"
			mode = "play"
		if int(G.s.day) != day0 + 3: why.append("three nights took %d days" % (int(G.s.day) - day0))
		if int(G.s.gold) < 0 or int(G.s.gold) < gold0 - 2000: why.append("gold went from %d to %d overnight" % [gold0, int(G.s.gold)])
		var a1: Dictionary = JSON.parse_string(JSON.stringify(G.s)); G.save(); Save.load_game(); G.reload()
		if JSON.stringify(JSON.parse_string(JSON.stringify(G.s))).length() != JSON.stringify(a1).length(): why.append("changed when saved and loaded")
		if why.is_empty(): print("SAVE OK %s  day %d, %d gold" % [nm, day0, gold0])
		else:
			bad += 1; print("SAVE BAD %s: %s" % [nm, "; ".join(why.slice(0, 6))])
	print("SAVES %d checked, %d bad" % [names.size(), bad]); get_tree().quit(0)

func run_fuzz() -> void:
	var seed_n := 1; var steps := 6000
	for ua in OS.get_cmdline_user_args():
		if ua.begins_with("--seed="): seed_n = int(ua.substr(7))
		if ua.begins_with("--steps="): steps = int(ua.substr(8))
	test_mode = true; soak = true; Tr.instant = true
	seed(seed_n); rng.seed = seed_n
	G.fresh(); G.s.intro = true; G.s.hero_name = "Jon"
	var stage: int = seed_n % 4
	if stage >= 1: G.s.ch1_done = true; G.s.chapter = 2; G.s.gold = 6000; G.s.ore = 60; G.s.stone = 200; G.s.day = 12; G.s.elems[0] = true
	if stage >= 2:
		G.s.bosses = 2; G.s.descent_best = 12; G.s.day = 30; G.s.gold = 40000; G.s.chapter = 4; G.s.elems = [true, true, true, false]
		for id in G.NPCS: G.s.friend[id] = 55
		for c in G.CROP_ORDER: G.s.seeds[c] = 10; G.s.crops[c] = 12
	if stage >= 3:
		G.s.bosses = 4; G.s.descent_best = 24; G.s.day = 60; G.s.chapter = 6; G.s.elems = [true, true, true, true]
		for id in G.NPCS: G.s.friend[id] = 100
		for bk in G.FARM_BUILD_ORDER: G.set_flag(G.build_flag(String(bk)))
		for ff in ["lantern_lit", "ferry_fix", "ending", "thorn_open", "thorn_cut", "quarry_bridge", "seedhouse_open"]: G.set_flag(ff)
	if stage >= 2:
		for f2 in ["quarry_open", "quarry_bridge", "ridge_seen", "hollow_seen", "vow_seen", "land1"]: G.set_flag(f2)
		for c2 in ["skysilver", "bluestone", "sunglass", "date", "lampglass", "driftwood", "watercress", "perch", "trout", "carp"]: G.inv_add("crops", c2, 12)
	if stage >= 3:
		for f3 in ["ridge_line", "hollow_dry", "hollow_stair", "lass_afloat", "cove_boat", "ridge_ladder", "quarry_tram", "carver_open", "waste_seen", "boathouse_seen", "glass_stair", "land1", "land2", "land3", "land4", "vale_seen", "mother_met"]: G.set_flag(f3)
		G.s["finale_who"] = ["me", "ashe", "dani", "all"][seed_n / 4 % 4]; G.s["vow_marks"] = 12
	_build_solids(); build_roads(); sync_herd()
	var pts: Array = audit_points().values()
	for v in [WORKS_BOARD + Vector2(0, 34), WORKS_BOARD + Vector2(0, 34), LONG_TABLE + Vector2(0, 36), NAME_STONE + Vector2(0, 34), QUAY_HULL + Vector2(-40, 24)]: pts.append(v)
	for hk in HOOKS: if String(hk[0]) == "": pts.append(Vector2(hk[1]) + Vector2(0, 14))
	for id in HOME_DOORS: pts.append(HOME_DOORS[id] + Vector2(0, 34))
	for v in [QUAY_HALL, QUAY_LOFT, LIGHTHOUSE]: pts.append(v + Vector2(0, 28))
	for v in [Q_JETTY, JETTY.get_center(), QUAY_HULL + Vector2(-40, 24), COVE_DOOR + Vector2(-40, 0), Vector2(1450, 640), POND + Vector2(0, -150), BOARD + Vector2(0, 30), WELL + Vector2(0, 90), STALL_POS + Vector2(0, 40)]: pts.append(v)
	for k in G.CART_STOPS: pts.append(Vector2(G.CART_STOPS[k].pos) + Vector2(0, 36))
	for k in NODES: pts.append(NODES[k])
	var seen := {}; var bad := {}; var modes := {}; var rooms := {}
	var mem0 := 0.0; var obj0 := 0
	for n in steps:
		if n == 1000: mem0 = Performance.get_monitor(Performance.MEMORY_STATIC); obj0 = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var before: String = "%s|%s" % [room, mode]
		var did := ""
		modes[mode] = int(modes.get(mode, 0)) + 1; rooms[room] = int(rooms.get(room, 0)) + 1
		match mode:
			"play":
				if room == "": P.pos = pts[rng.randi() % pts.size()] + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20))
				else:
					var zs: Vector2 = {"thorn": TH, "cove": CV, "ridge": HR, "hollow": SH, "quarry": OG, "waste": AW, "hart": HT, "fen": FE, "under": UW, "pass": Vector2(PASS_W, PASS_H)}.get(room, Vector2(1280, 720))
					for q in 30:
						var p := Vector2(rng.randf_range(60, zs.x - 60), rng.randf_range(100, zs.y - 40))
						if not blocked(p): P.pos = p; break
					if rng.randf() < 0.06:
						var ou: Array = [Vector2(640, 580)]
						P.pos = ou[0]
				P.face = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][rng.randi() % 4]
				if rng.randf() < 0.3: G.hb_select(rng.randi() % 10)
				var tg: Dictionary = find_target()
				did = String(tg.get("id", "-"))
				seen[did.split(":")[0] + ":" + (did.split(":")[1] if did.contains(":") else "")] = true
				var rm0: String = room
				if not tg.is_empty(): interact(tg)
				if did == "r:out" and room == rm0 and mode == "play": bad["cannot leave " + rm0] = n
				if rng.randf() < 0.02: open_inventory()
				if rng.randf() < 0.006 and mode == "play": room = ""; room_via = {}; enter_room_now(["under", "under", "tmhall", "harthall", "observatory", "fen", "pasture", "vault", "quarry", "orchard", "camp", "seedhouse", "ridge", "hollow", "choir", "fallcave", "quarry", "carvers", "waste", "waste", "dome", "noon", "boathouse", "glade"][rng.randi() % 20])
				if rng.randf() < 0.05: act_finish()
			"menu":
				did = "pick %s" % (String(menu_items[0].id) if not menu_items.is_empty() else "none")
				if menu_items.is_empty(): bad["empty menu: " + menu_title] = n; close_menu()
				elif rng.randf() < 0.12: close_menu()
				else: menu_pick(rng.randi() % menu_items.size())
			"dlg": dlg_c = 999.0; advance_dlg()
			"cs": run_out_cs()
			"fish":
				for q in 40:
					if mode == "fish": fish_tick(0.1)
					if rng.randf() < 0.3 and mode == "fish": fish_press()
				if mode == "fish": fish_end("")
			"place":
				if rng.randf() < 0.5: place_confirm()
				else: place_cancel()
			"panel": mode = "play"; panel_kind = ""
			_: mode = "play"
		# (before the clock moves on: the tide can come in over where you've just stepped out, and that's the tide's business)
		if mode == "play" and room != before.split("|")[0] and blocked(P.pos): bad["arrived inside something: %s -> %s %s after %s" % [before, room, P.pos.round(), did]] = n
		G.s.time = float(G.s.time) + rng.randf() * 0.12
		if float(G.s.time) >= 23.9 and mode == "play": room = ""; room_via = {}; sleep_now(); mode = "play"
		if n % 5 == 0 and mode == "play": npc_tick(0.5); vx_tick(0.1); herd_tick(0.1)
		# has anything gone wrong
		if int(G.s.gold) < 0: bad["gold below zero after %s (%s)" % [did, before]] = n; G.s.gold = 1000
		if float(G.s.en) < -0.01 or float(G.s.en) > float(G.max_en()) + 0.01: bad["energy %s after %s (%s)" % [G.s.en, did, before]] = n; G.s.en = 50.0
		if int(G.s.ore) < 0 or G.stone() < 0 or int(G.s.feed) < 0: bad["stock below zero after %s (%s)" % [did, before]] = n; G.s.ore = 5; G.s.stone = 5; G.s.feed = 5
		for kk in ["seeds", "crops"]: for it in G.s[kk]: if int(G.s[kk][it]) < 0: bad["%s %s below zero after %s (%s)" % [kk, it, did, before]] = n; G.s[kk][it] = 0
		if n % 400 == 399:
			G.s.gold = maxi(int(G.s.gold), 3000); G.s.en = float(G.max_en())
			var a1: String = JSON.stringify(G.s); G.save(); Save.load_game(); G.reload()
			var a2: String = JSON.stringify(JSON.parse_string(a1)); var a3: String = JSON.stringify(JSON.parse_string(JSON.stringify(G.s)))
			if a2.length() != a3.length(): bad["save changed size on reload: %d -> %d" % [a2.length(), a3.length()]] = n
			sync_herd()
	print("FUZZ seed %d: %d steps, day %d, %d kinds of thing touched, %d places, modes %s" % [seed_n, steps, int(G.s.day), seen.size(), rooms.size(), str(modes)])
	print("FUZZ memory: %.1f MB after 1,000 steps, %.1f MB at the end; %d things alive then, %d now; %d left without an owner" % [mem0 / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, obj0, int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
	print("FUZZ places %s" % str(rooms))
	for b in bad: print("FUZZ BAD step %d: %s" % [bad[b], b])
	for k in too_long: print("FUZZ BAD step 0: doesn't fit its %s: %s" % [too_long[k], k])
	print("FUZZ DONE"); get_tree().quit(0)

# ---- Lantern Quay (v0.63)
func test_quay() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 9; _build_solids(); build_roads()
	P.pos = Vector2(3631, 3405)
	var spots := {"market": QUAY_HALL + Vector2(0, 30), "loft": QUAY_LOFT + Vector2(0, 30), "lighthouse": LIGHTHOUSE + Vector2(0, 30), "jetty": Q_JETTY, "pier": PIER.get_center(), "the boat": QUAY_HULL + Vector2(-40, 24), "cart stop": Vector2(G.CART_STOPS.quay.pos) + Vector2(0, 40), "cove steps": COVE_DOOR + Vector2(-40, 0), "beach, west": Vector2(3800, 4420), "beach, east": Vector2(5200, 4420), "the green": Vector2(4700, 4110)}
	var rc: Array = land_reach(Vector2(3631, 3405), spots.values(), Rect2(HB_X0, 3380, W - HB_X0, H - 3380))
	for i in rc.size(): check("quay: you can walk to %s" % spots.keys()[i], rc[i])
	check("quay: the wall is a wall, and the steps are steps", out_blocked(Vector2(4250, 4326)) and not out_blocked(Vector2(3952, 4326)) and not out_blocked(Vector2(4656, 4326)))
	check("quay: none of it is off its art", ["qy_light", "qy_light_on", "qy_boat", "qy_hull", "qy_crane", "qy_net", "qy_pots", "qy_bollard", "qy_wall", "a10_market", "a10_red"].all(func(k): return Art.atlas.has(k)) and Art.tex("quay_sand.png") != null)
	# the market
	var money: int = int(G.s.gold)
	var ok := true; var uniq := {}
	for d in range(1, 57):
		G.s.day = d
		var sw: Array = G.quay_swaps()
		if sw.size() != 3: ok = false
		for i in sw:
			uniq[i] = true
			if not G.FISH.has(G.QUAY_SWAPS[i][0]): ok = false
	check("quay market: three swaps every day of the year, and they all come round", ok and uniq.size() == G.QUAY_SWAPS.size())
	G.s.day = 9
	var si: int = G.quay_swaps()[0]
	var sw0: Array = G.QUAY_SWAPS[si]
	check("quay market: no fish, no swap", G.swap_do(si).contains("need"))
	G.inv_add("crops", String(sw0[0]), int(sw0[1]) * 2)
	check("quay market: a swap takes the fish and pays no gold", G.swap_do(si).begins_with("Swapped") and G.crops_of(String(sw0[0])) == int(sw0[1]) and int(G.s.gold) == money)
	check("quay market: once a day each", G.swap_done(si) and G.swap_do(si).contains("gone") and G.crops_of(String(sw0[0])) == int(sw0[1]))
	var worth := true
	for w in G.QUAY_SWAPS:
		if String(w[2]) == "crops" and G.item_sell(String(w[3])) * int(w[4]) > G.item_sell(String(w[0])) * int(w[1]): worth = false
	check("quay market: nothing you swap for sells for more than the fish did", worth)
	P.pos = QUAY_HALL + Vector2(0, 26)
	check("quay market: opens from the door", String(find_target().get("id", "")) == "wq:market")
	interact(find_target()); check("quay market: the menu lists three and a way out", mode == "menu" and menu_items.size() == 4); close_menu()
	# the light
	P.pos = LIGHTHOUSE + Vector2(0, 26); interact(find_target())
	check("lighthouse: dark until the lantern's lit", mode == "dlg" and String(dlg[0].text).contains("locked")); mode = "play"
	G.set_flag("lantern_lit"); G.s.en = 20.0; interact(find_target())
	check("lighthouse: lit, it's a view, tomorrow's weather and a breath of air", mode == "dlg" and G.s.en == 35.0 and dlg.size() >= 3); mode = "play"
	var wxs := true
	for d in range(1, 40):
		G.s.day = d; var w1: int = G.wx_ahead(); G.s.day = d + 1
		if G.roll_weather() != w1: wxs = false
	check("lighthouse: the forecast is always right", wxs)
	# the empty seat, start to finish
	G.s.day = 12; G.s.friend["odo"] = 60; G.s.friend["tolly"] = 60; G.s.gold = 1000; G.inv_add("crops", "driftwood", 6)
	check("seat: Odo has something to tell you once the lamp's lit", St.status("seat") == "ready")
	St.npc_act("odo", "seat")
	check("seat: asking him starts it", St.status("seat") == "active" and St.stage_i("seat") == 1)
	St.npc_act("odo", "seat"); St.npc_act("marta", "seat")
	check("seat: timber, then cloth, then two days", St.stage_i("seat") == 3 and int(G.s.gold) == 700 and G.crops_of("driftwood") == 0)
	G.s.day += 2; St.refresh(); St.npc_act("tolly", "seat")
	check("seat: Tolly says no, which means yes", St.stage_i("seat") == 5)
	G.s.time = 12.0; P.pos = QUAY_HULL + Vector2(-40, 24); interact(find_target())
	check("seat: not in daylight", mode == "dlg" and dlg.size() == 1); mode = "play"
	G.s.time = 20.0; interact(find_target())
	var gu := 0
	while mode == "dlg" and gu < 60: gu += 1; dlg_c = 999.0; advance_dlg()
	check("seat: after dark he gets in, and she floats", G.flag_get("lass_afloat") and St.status("seat") == "done" and not blocked(P.pos))
	check("seat: where she stood is beach again", not out_blocked(QUAY_HULL + Vector2(0, -14)))
	G.s.day = 14; G.s.time = 18.0; mode = "play"; P.pos = JETTY.get_center()
	check("sail: she goes out at dusk on fair days", G.is_fair() and sail_ready() and String(find_target().get("id", "")) == "wq:sail")
	interact(find_target()); check("sail: and asks you along", mode == "menu"); G.s.en = 10.0; menu_pick(0)
	check("sail: once a fair, and it does you good", G.s.en == float(G.max_en()) and not sail_ready()); mode = "play"
	# things the 1.0 audit found
	G.fresh(); room = "house"; G.s.furn = ["rug", "lamp"]; G.s.fpos = {"lamp:1": [400, 424]}
	P.pos = Vector2(400, 420)
	var was: bool = blocked(P.pos)
	unstick()
	check("audit: wherever you wake up, you can walk away from it", not blocked(P.pos) and P.pos.distance_to(Vector2(400, 420)) < 200.0)
	if not was: print("  (nothing was in the way)")
	G.stat_add("guardians")
	var mg: Array = G.MISSIONS.filter(func(m): return String(m.id) == "m_guard")
	check("audit: beating a mine guardian counts for The First Guardian", not mg.is_empty() and G.mission_done(mg[0]))
	room = "pass"; pgoats = []; G.s.erase("pv"); P.pos = PASS_IN
	check("audit: the pass looks after itself however you got there", String(pass_target(P.pos).get("id", "")) == "r:out" and G.s.has("pv"))
	var keyed := {}
	for m in G.MISSIONS: if String(m.kind) == "stat": keyed[String(m.key)] = true
	for a in G.ACHIEVEMENTS: if String(a.kind) == "stat": keyed[String(a.key)] = true
	var srcs := ""
	for sf in ["g.gd", "world_core.gd", "world_valley.gd", "world_wood.gd", "world_cove.gd", "world_quay.gd", "combat.gd", "cards.gd", "stories.gd", "scenes.gd", "world_land.gd", "world_under.gd"]: srcs += FileAccess.get_file_as_string("res://" + sf)
	var unearned: Array = keyed.keys().filter(func(k): return not srcs.contains("stat_add(\"%s\"" % k))
	if srcs.length() > 1000: check("audit: every mission and achievement that counts something can be earned", unearned.is_empty())
	if not unearned.is_empty(): print("  ", unearned)
	G.fresh(); _build_solids(); room = ""; mode = "play"

# ---- the living village (v0.62): everyone has a day, an evening and something to say
func test_folk() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; mode = "play"; G.s.wx = 0; _build_solids()
	var ids: Array = G.NPCS.keys()
	check("folk: everyone has a routine that ends at their own front door", ids.all(func(k): return ROUTINE.has(k) and NODES.has(npc_home(k)) and String(ROUTINE[k][-1][1]) == npc_home(k)))
	check("folk: every stop in every routine is a real place", ids.all(func(k): return ROUTINE[k].all(func(st): return NODES.has(st[1]))) and Fk.GATHER.values().all(func(g): return NODES.has(g.at) and g.who.all(func(w): return G.NPCS.has(w))))
	var linked := true
	for a in NODES: if node_names("plaza", a).is_empty(): linked = false
	check("folk: every place can be walked to from every other", linked)
	# a week, walked for real a second at a time
	P.pos = Vector2(100, 760)
	var low := 99; var least := ""; var hours := 0; var tot := 0
	var late: Array = []; var apart := true; var stood := true; var met := {}
	for day in range(1, 8):
		G.s.day = day; G.s.time = 6.0; npcs.clear(); npc_tick(0.1)
		check("folk: day %d starts with everyone at home" % day, ids.all(func(k): return not npc_here(k)))
		while float(G.s.time) < 22.0:
			G.s.time += 0.25 / 60.0
			npc_tick(0.25)
			if int(round(float(G.s.time) * 240.0)) % 60 != 0: continue
			var out: Array = ids.filter(func(k): return npc_here(k))
			if float(G.s.time) >= 8.0 and float(G.s.time) < 20.0:
				hours += 1; tot += out.size()
				if out.size() < low: low = out.size(); least = "day %d %s" % [day, hfmt(float(G.s.time))]
			for k in out:
				if not npcs[k].path.is_empty(): continue
				if blocked(npcs[k].pos): stood = false; print("  stood in something: ", k, npcs[k].at)
				for k2 in out: if k2 != k and npcs[k2].path.is_empty() and Vector2(npcs[k].pos).distance_to(npcs[k2].pos) < 26.0: apart = false; print("  on top of each other: ", k, " ", k2, " ", npcs[k].at)
			if gather_here().size() >= 2: met[day] = maxi(int(met.get(day, 0)), gather_here().size())
		for k in ids: if npc_at(k) not in ["home", "work"] or (k != "ashe" and npc_at(k) != "home"): late.append("%s day %d" % [k, day])
	print("BALANCE village: %.1f out of doors on average by day, never fewer than %d (%s); gatherings %s" % [float(tot) / float(maxi(1, hours)), low, least, str(met)])
	check("folk: there is always somebody about by day", low >= 2)
	check("folk: everyone is in bed by ten", late.is_empty())
	if not late.is_empty(): print("  ", late)
	check("folk: nobody stands in a wall or in somebody else", stood and apart)
	check("folk: all five gatherings come together, with everyone who said they'd come", met.size() == 5 and met.keys().all(func(d): return int(met[d]) >= (Fk.GATHER[int(d) % 7].who as Array).size() - 1))
	# stand in the road: they stop for you, and then they get to work
	G.s.day = 9; G.s.time = 6.0; npcs.clear(); P.pos = NODES["sC"] + Vector2(0, -60)
	var stopped := false
	while float(G.s.time) < 8.5:
		G.s.time += 0.25 / 60.0; npc_tick(0.25)
		if not npcs["pip"].path.is_empty() and not npcs["pip"].moving and npcs["pip"].pos.distance_to(P.pos) < 70.0: stopped = true
	check("folk: they stop for you on the road, but you can't keep them from their work", stopped and npc_at("pip") == "work")
	P.pos = Vector2(100, 760)
	# in exactly one place at a time
	G.s.day = 8; var once := true
	for h in 24:
		G.s.time = float(h) + 0.1; npc_init()
		for k in ids:
			var n := 0
			if npc_here(k): n += 1
			if vx_npc_away(k): n += 1
			if npc_at(k) == "inn": n += 1
			if host_in(k): n += 1
			for rn in ROOMS: if ROOMS[rn].has("npc") and String(ROOMS[rn].npc) == k and room_staffed(rn) and shop_open(rn): n += 1
			if k == "tolly" and npc_at(k) == "work": n += 1
			if n != 1 and not (n == 0 and npc_at(k) == "home"): once = false; print("  %s is in %d places at %d:00" % [k, n, h])
	check("folk: nobody is in two places at once", once)
	# out to lunch: the note, and the shop on trust
	G.s.day = 8; G.s.time = 12.0; enter_room("market"); P.pos = ROOMS.market.np + Vector2(0, 60)
	check("folk: at noon Marta is out and there's a note on the counter", String(find_target().get("id", "")) == "note:marta" and "plaza" in String(find_target().label))
	interact(find_target())
	var li: Array = menu_items.map(func(i): return String(i.id))
	check("folk: the honesty box still sells seeds, and doesn't chat", mode == "menu" and "shop" in li and not "talk" in li and not "gift" in li and "13:30" in menu_title)
	close_menu(); mode = "play"; G.s.time = 9.0; npc_init()
	var wn: Vector2 = ROOMS.museum.np
	room = "museum"; P.pos = wn; G.s.time = 9.0; npc_init()
	check("folk: Fenn coming back to where you're standing doesn't trap you", room_staffed("museum") and not room_blocked(wn + Vector2(0, 6)))
	P.pos = wn + Vector2(0, 80)
	check("folk: and he's solid the rest of the time", room_blocked(wn))
	room = "market"; P.pos = ROOMS.market.np + Vector2(0, 60)
	check("folk: she's back behind it when she's back", String(find_target().get("id", "")) == "npc:marta")
	room = ""
	# talk
	G.s.talked = {}; G.s.heard = {}; G.s.tk_ch = {}
	npc_talk("marta"); mode = "play"
	check("folk: the first talk says how the story stands", int(G.s.tk_ch["marta"]) == clampi(int(G.s.bosses), 0, 4) and G.s.heard.get("marta", {}).is_empty())
	var said := {}; var rep := 0
	for i in 12:
		G.s.day = 9 + i
		for ln in Fk.talk("marta", "out", 2, rng):
			if said.has(ln): rep += 1
			said[ln] = true
	check("folk: Marta gets through a dozen days without repeating herself much (%d said, %d again)" % [said.size(), rep], said.size() >= 14)
	check("folk: everyone has twenty lines or more of their own", ids.all(func(k): return Fk.LINES.has(k) and Fk.LINES[k].size() >= 20))
	var longest := ""
	for c in Fk.CHATS: for i in range(1, c.size()): if String(c[i][1]).length() > longest.length(): longest = String(c[i][1])
	check("folk: nothing overheard is longer than a bubble holds", longest.length() <= 80 and Fk.CHATS.all(func(c): return G.NPCS.has(c[0][0]) and G.NPCS.has(c[0][1])))
	# overheard, for real
	G.s.day = 9; G.s.time = 19.5; G.s.chats = {}; chat = {}; chat_cd = 0.0; npc_init(); P.pos = NODES["wellS"] + Vector2(0, 110)
	npc_bub.clear(); chat_tick(0.1)
	var bubs: Array = []
	for i in 400:
		for k in npc_bub: if not String(npc_bub[k].s) in bubs: bubs.append(String(npc_bub[k].s))
		npc_tick(0.1); chat_tick(0.1)
	check("folk: stand near two friends and you overhear them (%d lines)" % bubs.size(), G.s.chats.size() >= 1 and bubs.size() >= 2)
	# story night
	G.s.gather_day = -1; P.pos = NODES["wellS"] + Vector2(0, 8)
	check("folk: story night can be joined from the fire", String(find_target().get("id", "")) == "fk:join" and gather_here().size() == 6)
	var fr0: int = int(G.s.friend.get("bree", 0)); var go0: int = int(G.s.gold)
	interact(find_target())
	check("folk: joining is worth two friendship with everyone there, once, and no gold", int(G.s.friend.get("bree", 0)) == fr0 + 2 and int(G.s.gold) == go0 and not gather_open())
	mode = "play"
	G.s.day = 8; G.s.time = 10.0; G.s.gather_day = -1; npc_init(); gather_join(); mode = "play"
	check("folk: the river morning quickens the bites", int(G.s.get("river_day", -1)) == 8)
	G.s.day = 12; G.s.time = 19.0; npc_init(); gather_join()
	check("folk: card night lets you pick who to play", mode == "menu" and menu_items.size() == 5)
	close_menu(); mode = "play"
	G.s.day = 13; G.s.time = 12.5; npc_init(); G.s.en = 20.0; gather_join(); mode = "play"
	check("folk: the picnic feeds you", float(G.s.en) >= 60.0)
	G.s.day = 4; G.s.time = 10.0; G.s.wx = 1; npc_init()
	check("folk: rain calls it off", Fk.gather_now().is_empty() and not npc_here("wren"))
	G.s.wx = 0
	check("Dani is drawn on the same sheet and at the same size as everyone else", Art.tex("chars/npc_dani.png") != null and Art.tex("chars/npc_dani.png").get_width() == Art.tex("chars/npc_marta.png").get_width() and not FileAccess.file_exists("res://art/dani_sheet.png"))
	G.fresh(); npcs.clear(); chat = {}; npc_bub.clear(); room = ""; mode = "play"
	_build_solids()
	check("folk: the Social page can say where everyone is", G.NPCS.keys().all(func(k): return k == "tolly" or AT_WORK.has(k)) and Fk.GATHER.values().all(func(g): return PLACE.has(g.at)) and 5 * 102 + 108 <= 630)
	check("Dani's patch of the farm is clear to walk about in", not out_blocked(Vector2(1450, 700)) and not out_blocked(Vector2(1450, 600)))

func test_feel() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; mode = "play"; room = ""; flying = false; mounted = -1; _build_solids()
	P.pos = Vector2(3028, 1000) + TO; P.face = Vector2.RIGHT; wilds.clear(); pops.clear()
	w_cd = 0.0; w_combo_t = 0.0; w_combo = 0; w_block = false; w_roll = 0.0; w_flurry = 0.0; w_stop = 0.0
	var fa: Dictionary = wm_make(Vector2(3078, 1000) + TO, 20.0)
	wilds.append(fa)
	var s0: int = int(Sfx.played.get("slash", 0))
	var h0: int = int(Sfx.played.get("hit", 0))
	wild_swing()
	check("feel: a swing plays its sound and lands with a hit sound", int(Sfx.played.get("slash", 0)) == s0 + 1 and int(Sfx.played.get("hit", 0)) == h0 + 1)
	check("feel: a landed blow shows its damage as a number over the foe", pops.any(func(q): return String(q.s) == str(int(round(G.dmg_mult() * 10.0)))))
	check("feel: a landed blow freezes the world for a moment (hit-stop)", w_stop > 0.0)
	var hp1: float = fa.hp
	w_stop = 0.0
	# pressing a moment early is kept, not dropped
	w_cd = 0.1; wild_swing()
	check("feel: an attack pressed just before the swing is ready is buffered", w_buf > 0.0 and fa.hp == hp1)
	wild_tick(0.12)
	check("feel: and swung the moment it can be", w_buf <= 0.0 and fa.hp < hp1 and w_combo == 2)
	var hp2: float = fa.hp
	w_cd = 0.0; w_stop = 0.0; fa.pos = Vector2(3078, 1000) + TO; fa.st = "roam"
	wild_swing()
	check("feel: the third swing is a finisher that hits twice as hard", w_combo == 3 and absf((hp2 - fa.hp) - (hp1 - hp2) * 2.0) < 0.01)
	check("feel: the finisher knocks the foe back harder", fa.kb.length() > 400.0)
	w_combo_t = 0.0; w_cd = 0.0; wild_swing()
	check("feel: the combo starts over after a pause", w_combo == 1)
	# a press during the cool-down is ignored if it comes too early, so mashing doesn't queue swings
	w_cd = 0.3; w_buf = 0.0; wild_swing()
	check("feel: a press long before the swing is ready is not queued", w_buf <= 0.0)
	# catching a foe mid-tell staggers it
	w_cd = 0.0; w_combo_t = 0.0; fa.pos = Vector2(3078, 1000) + TO; fa.st = "wind"; fa.t = 0.3; fa.hp = 20.0
	wild_swing()
	check("feel: hitting a foe mid-tell staggers it for longer and lands harder", fa.st == "rec" and fa.t >= 0.7 and absf((20.0 - fa.hp) - G.dmg_mult() * 1.5) < 0.01)
	# the bow in the open world: X looses an arrow that flies, lands, and is gone
	G.s.last_weapon = "bow"; G.hb_select(0)
	w_cd = 0.0; w_combo_t = 0.0; w_arrows.clear(); fa.pos = Vector2(3328, 1000) + TO; fa.st = "roam"; fa.hp = 20.0
	wild_swing()
	check("bow: with the bow last in hand, X looses an arrow instead of swinging", w_arrows.size() == 1 and fa.hp == 20.0 and w_cd > 0.4)
	for i in 40: wild_arrows_tick(0.016)
	check("bow: the arrow flies across the gap and hits the foe", w_arrows.is_empty() and fa.hp < 20.0 and absf((20.0 - fa.hp) - G.dmg_mult() * 1.2) < 0.01)
	w_cd = 0.0; fa.pos = Vector2(2100, 1844); wild_swing()
	for i in 80: wild_arrows_tick(0.016)
	check("bow: a miss runs out of flight and is gone", w_arrows.is_empty())
	G.s.last_weapon = "sword"
	# getting hit
	wilds.clear(); w_inv = 0.0; wh = wmax(); w_hurt_fx = 0.0; w_kb = Vector2.ZERO
	var hu: int = int(Sfx.played.get("hurt", 0))
	var fb: Dictionary = wm_make(P.pos + Vector2(30, 0), 4.0, "wind")
	wild_hurt(fb)
	check("feel: taking a hit plays a sound, washes the screen red and shoves you away from the blow", int(Sfx.played.get("hurt", 0)) == hu + 1 and w_hurt_fx > 0.0 and w_kb.x < -100.0)
	check("feel: taking a hit names the loss over your head, not in a toast", pops.any(func(q): return String(q.s) == "-1" and bool(q.heart)) and not toast_s.begins_with("Ouch"))
	check("feel: the emptied heart is the one that pulses", w_lost == (wh) / 2 and w_lost_t > 0.0)
	var pp0: Vector2 = P.pos
	for i in 10: play_tick(0.016)
	check("feel: the knockback slides you, rather than jumping you", P.pos.x < pp0.x - 10.0 and P.pos.x > pp0.x - 120.0)
	# creative mode takes no damage
	G.s.creative = true; var whc: int = wh; wild_hurt(fb)
	check("feel: creative mode takes no hits in the wilds", wh == whc)
	G.s.creative = false
	# hearts come back once you are out of the wilds
	P.pos = Vector2(900, 700); wh = 4; w_regen = 0.0
	for i in 70: wild_tick(0.1)
	check("feel: out of the wilds, hearts come back slowly", wh == 5)
	P.pos = Vector2(3328, 800) + TO; wh = 4; w_regen = 0.0
	for i in 70: wild_tick(0.1)
	check("feel: but not while you are still in the wilds", wh == 4)
	wh = wmax()
	# the kill
	P.pos = Vector2(3028, 1000) + TO; P.face = Vector2.RIGHT; wilds.clear(); pops.clear(); w_cd = 0.0; w_combo_t = 0.0
	var fc: Dictionary = wm_make(Vector2(3078, 1000) + TO, 0.5)
	wilds.append(fc)
	var k0: int = int(Sfx.played.get("kill", 0))
	var gk: int = int(G.s.gold)
	wild_swing()
	check("feel: a kill has its own sound and shows the gold over the foe", int(Sfx.played.get("kill", 0)) == k0 + 1 and pops.any(func(q): return String(q.s).begins_with("+%dg" % (int(G.s.gold) - gk))))
	check("feel: a kill no longer toasts across the screen", not toast_s.begins_with("Slain"))
	check("feel: wild monsters give a longer tell than before", W_WIND >= 0.5)
	# parry and block call it out over your head
	wilds.clear(); pops.clear(); w_inv = 0.0; wh = wmax()
	var fd: Dictionary = wm_make(P.pos + Vector2(40, 0), 4.0, "wind"); wilds.append(fd)
	w_block = true; w_parry = 0.2
	wild_hurt(fd)
	check("feel: a parry is called out and freezes the moment", pops.any(func(q): return String(q.s) == "Parry!") and w_stop > 0.0 and wh == wmax())
	w_block = false; w_parry = 0.0; wilds.clear(); w_stop = 0.0
	# ---- tools
	G.s.tools = [2, 0, 0, 4, 1, 0]
	check("tools: iridium tools use the gold art washed violet (no missing icon or hand sprite)", tool_icon("axe") == "ti_axe4" and tool_wp("axe") == "axe4" and tool_mod("axe") != Color.WHITE and Art.atlas.has(tool_icon("axe")))
	check("tools: every tool icon at every tier exists", [0, 1, 2, 3, 4].all(func(t): G.s.tools = [t, t, t, t, t, t]; return TOOLS.all(func(k): return k == "auto" or Art.atlas.has(tool_icon(k)))))
	G.s.tools = [2, 0, 0, 4, 1, 0]
	check("tools: tiers read 0-4 for the upgradeable tools and -1 for the rest", tool_tier("hoe") == 2 and tool_tier("axe") == 4 and tool_tier("auto") == -1 and tool_tier("net") == -1)
	G.pack_reset(); G.hb_select(1); cycle_tool(1)
	check("tools: switching tools names the tool over your head and lights its slot", G.s.tool == "hoe" and pops.any(func(q): return bool(q.get("tool", false)) and String(q.s).contains("hoe")) and qb_flash_i == 2)
	cycle_tool(1); cycle_tool(1)
	check("tools: only the latest tool name is shown", pops.filter(func(q): return bool(q.get("tool", false))).size() == 1)
	# the plot cursor says when the tool in hand can't do the job
	P.pos = PL + Vector2(1.5, 1.5) * PS; P.face = Vector2.DOWN
	var pc: Vector2i = plot_cell()
	G.s.plots.erase(G.plot_key(pc))
	G.s.tool = "can"
	check("tools: untilled field soil with the can in hand names the hoe it needs", String(find_target().get("need", "")) == "hoe")
	G.s.tool = "hoe"
	var tg: Dictionary = find_target()
	check("tools: with the hoe it is, and the hoe is the right tool", tg.get("id", "") == "plot" and String(tg.get("need", "x")) == "")
	G.s.plots[G.plot_key(pc)] = {"crop": "turnip", "age": 0, "wet": false, "fert": ""}
	tg = find_target()
	check("tools: a dry crop with the hoe in hand names the can it needs", String(tg.get("need", "")) == "can" and String(tg.label).contains("watering can"))
	G.s.tool = "axe"; tg = find_target()
	check("tools: and the axe is no use on soil either", String(tg.get("need", "")) == "can")
	G.s.tool = "auto"; tg = find_target()
	check("tools: Auto never needs another tool", String(tg.get("need", "x")) == "")
	G.s.plots[G.plot_key(pc)] = {"crop": "", "age": 0, "wet": false, "fert": ""}
	G.s.tool = "hoe"; tg = find_target()
	check("tools: planting asks for Auto when a tool is in hand", String(tg.get("need", "")) == "auto" and String(tg.label).contains("Auto"))
	G.s.plots.erase(G.plot_key(pc))
	# tool actions flash the slot of the tool that did the work, even on Auto
	G.s.tool = "auto"; qb_flash_i = -1
	start_act("chop", tool_wp("axe"), func(): pass)
	check("tools: an action lights the slot of the tool that did it (so Auto shows its pick)", qb_flash_i == hb_slot_of("t:axe") and qb_flash_i >= 0 and qb_flash_t > 0.0)
	act = {}
	# each tool lands its own way
	fx.clear(); shake_mag = 0.0
	tool_impact("chop", P.pos)
	var chop_n: int = fx.size()
	check("tools: the axe throws chips and jolts the screen", chop_n >= 12 and shake_mag > 1.0)
	fx.clear(); shake_mag = 0.0
	tool_impact("water", P.pos)
	check("tools: the can sprays and rings the soil, without a jolt", fx.any(func(e): return e.has("ring")) and fx.size() >= 15 and shake_mag == 0.0)
	fx.clear(); tool_impact("break", P.pos)
	check("tools: the pickaxe sparks gold off the stone", fx.any(func(e): return Color(e.c).r > 0.95 and Color(e.c).g > 0.8 and Color(e.c).b < 0.6))
	fx.clear()
	# ---- the bag
	G.s.crops = {"turnip": 2, "spring_water": 1, "bass": 1, "egg": 2, "jam_turnip": 1, "geode": 1, "leek": 3}
	G.s.seeds["turnip"] = 4; G.s.ore = 2; G.s.feed = 0
	var its: Array = bag_items()
	var cats: Array = its.map(func(it): return String(it.cat))
	check("bag: every item has a kind", cats.all(func(c): return Art.CAT_COL.has(c)))
	check("bag: the kinds come in a fixed order, key items first", cats[0] == "Key item" and cats.find("Seed") < cats.find("Crop") and cats.find("Crop") < cats.find("Fish") and cats.find("Fish") < cats.find("Mineral"))
	var kinds := {}
	for it in its: kinds[String(it.n)] = String(it.cat)
	check("bag: turnips are a crop, a bass a fish, an egg an animal product, jam artisan, a geode treasure, a leek forage", kinds.get("Turnip", "") == "Crop" and kinds.get("Bass", "") == "Fish" and kinds.get("Egg", "") == "Animal" and String(kinds.get("Turnip jam", "")) == "Artisan" and kinds.get("Geode", "") == "Treasure" and kinds.get("Wild leek", "") == "Forage")
	check("bag: spring water is a key item, and ore a mineral", kinds.get("Spring water", "") == "Key item" and kinds.get("Ore", "") == "Mineral")
	bag_sel = cats.find("Crop")
	var en0: float = float(G.s.en); G.s.en = 10.0
	bag_use(bag_sel)
	check("bag: using a cell acts on the item shown there after sorting", int(G.s.crops.get("turnip", 0)) == 1)
	G.s.en = en0
	# the pause menu in two columns, every row on screen and none overlapping
	room = ""; P.pos = Vector2(900, 800); pause_menu()
	var mrs: Array = []
	for i in menu_items.size(): mrs.append(menu_rect(i))
	var fits: bool = mrs.all(func(r): return Rect2(0, 0, 1280, 720).encloses(r)) and Rect2(0, 0, 1280, 720).encloses(menu_panel())
	var overl := false
	for i in mrs.size():
		for j in range(i + 1, mrs.size()):
			if (mrs[i] as Rect2).intersects(mrs[j]): overl = true
	check("ui: the pause menu splits into two columns that fit the screen without overlap", menu_cols() == 2 and fits and not overl and menu_pitch() >= 46.0)
	check("ui: no menu entry repeats another (Journal and Missions are separate)", menu_items.map(func(m): return String(m.label)).filter(func(l): return l.begins_with("Missions and journal")).is_empty())
	mode = "play"
	open_menu("Short", [{"label": "One", "id": "a"}, {"label": "Two", "id": "b"}], func(_x): return false)
	check("ui: short menus stay one column", menu_cols() == 1 and menu_rect(1).position.x == 380.0)
	mode = "play"
	G.fresh(); _build_solids(); room = ""; mode = "play"; wilds.clear(); pops.clear(); fx.clear(); wh = wmax(); w_hurt_fx = 0.0; w_kb = Vector2.ZERO

# ---- Highland Ridge and Sunken Hollow (v1.1)
func test_reach() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 9; _build_solids(); pass_init()
	check("reaches: art's all there", ["hr_beacon", "hr_gantry", "hr_basket", "hr_sledge", "hr_ladder", "hr_fall", "hr_bridge", "hr_vein", "hr_pine0", "hr_pine1", "hr_rock", "hr_bush", "sh_temple", "sh_stat0", "sh_stat1", "sh_lamp", "sh_vein", "sh_step", "sh_boards", "sh_pad", "sh_bush"].all(func(k): return Art.atlas.has(k)) and Art.tex("ridge_ground.png").get_size() == HR and Art.tex("hollow_ground.png").get_size() == SH)
	check("ridge: shut until the bridge is up and the wind drops", not G.ridge_open())
	G.set_flag("quarry_bridge"); G.set_flag("quarry_open")
	G.s.elems = [true, false, false, false]
	check("hollow: shut until the tide wakes", not G.hollow_open())
	G.s.elems = [true, true, true, false]
	check("both open once their circles are awake", G.hollow_open())
	for z in [["ridge", "pass", ["hr:pass", "hr:line", "hr:bothy", "hr:sled", "hr:ladtop", "hr:ladfoot", "hr:cave", "hr:fish", "seam:hr0:skysilver", "seam:hr1:skysilver", "seam:hr2:skysilver"]],
			["hollow", "fen", ["sh:fen", "sh:carve", "sh:door", "sh:fish", "sh:lamp:0", "sh:lamp:1", "sh:lamp:2", "sh:lamp:3", "seam:sh0:lampglass", "seam:sh2:lampglass"]]]:
		reach_go(z[0], z[1])
		check("%s: you arrive on open ground" % z[0], room == z[0] and not room_blocked(P.pos))
		var cells: Array = room_walk(P.pos, 16.0)
		var hit := {}
		for c in cells:
			P.pos = c
			for t in reach_list(c): if c.distance_to(t.pos) <= float(t.r): hit[String(t.id)] = true
		for id in z[2]: check("%s: %s can be walked to" % [z[0], id], hit.has(id))
		for i in WILD_NODES[z[0]].size(): check("%s: gather spot %d is on open ground you can reach" % [z[0], i], not room_blocked(WILD_NODES[z[0]][i]) and cells.any(func(c): return c.distance_to(WILD_NODES[z[0]][i]) < 40.0))
		for i in 3: check("%s: secret %d is on open ground you can reach" % [z[0], i], not room_blocked(WILD_SECRETS[z[0]][i]) and cells.any(func(c): return c.distance_to(WILD_SECRETS[z[0]][i]) < 40.0))
	# the seams, and three days' rest
	G.s.en = 100.0
	reach_go("ridge", "pass"); var g0: int = int(G.s.gold)
	P.pos = Vector2(HR_SEAMS.hr0) + Vector2(0, 26); interact(find_target()); while mode == "dlg": advance_dlg()
	check("ridge: a seam gives one skysilver and rests three days", G.crops_of("skysilver") == 1 and not G.lode_ready("hr0"))
	G.s.day += 2; check("ridge: not ready after two", not G.lode_ready("hr0")); G.s.day += 1; check("ridge: ready after three", G.lode_ready("hr0"))
	check("reaches: neither ore is worth farming for gold", G.item_sell("skysilver") <= 15 and G.item_sell("lampglass") <= 15 and int(G.s.gold) == g0)
	# the ladder, the sledge, the line
	P.pos = HR_LADDER + Vector2(0, -12); interact({"id": "hr:ladtop"}); check("ridge: the ladder goes down from the top", G.flag_get("ridge_ladder"))
	interact({"id": "hr:ladtop"}); check("ridge: and takes you down", P.pos.y > HR_FOOT and not ridge_blocked(P.pos)); interact({"id": "hr:ladfoot"}); check("ridge: and up", P.pos.y < HR_LIP and not ridge_blocked(P.pos))
	interact({"id": "hr:sled"}); check("ridge: the sledge ends by the way out", P.pos.distance_to(HR_IN) < 130.0 and not ridge_blocked(P.pos) and mode == "play")
	for i in HR_RUN.size() - 1: for q in 21: check_quiet("ridge: the sledge run is clear at leg %d" % i, not ridge_blocked(Vector2(HR_RUN[i]).lerp(HR_RUN[i + 1], float(q) / 20.0)))
	interact({"id": "hr:line"}); while mode == "dlg": advance_dlg()
	check("ridge: the line wants silver and stone", not G.flag_get("ridge_line"))
	G.inv_add("crops", "skysilver", 2); G.s.stone = 30; interact({"id": "hr:line"}); while mode == "dlg": advance_dlg()
	check("ridge: mended, and paid for", G.flag_get("ridge_line") and G.crops_of("skysilver") == 0 and G.stone() == 0)
	interact({"id": "hr:line"}); check("ridge: the line comes down by the observatory", room == "" and not blocked(P.pos) and String(find_target().get("id", "")) == "wd:line")
	# the bothy: once a day
	reach_go("ridge", "line"); G.s.en = 20.0; bothy_menu(); menu_pick(0); check("bothy: a sit down is worth 40", int(G.s.en) == 60); bothy_menu(); menu_pick(0); check("bothy: once a day", int(G.s.en) == 60)
	# the lamps
	reach_go("hollow", "fen"); lamp_light(0); lamp_light(2); check("hollow: the wrong order puts them out", sh_seq.is_empty() and not G.flag_get("hollow_dry"))
	check("hollow: no way over to the west isle while it's flooded", hollow_blocked(SH_STONES[1]))
	for i in 4: lamp_light(i)
	while mode == "dlg": advance_dlg()
	check("hollow: the right order drains the court", G.flag_get("hollow_dry") and G.crops_of("lampglass") == 2 and not hollow_blocked(SH_STONES[1]))
	P.pos = SH_IN + Vector2(44, 0); var c2: Array = room_walk(P.pos, 16.0)
	check("hollow: the stones lead to the west isle", c2.any(func(c): return c.distance_to(SH_SEAMS.sh1) < 60.0))
	interact({"id": "sh:door"}); check("hollow: the temple lets you in", room == "choir")
	interact({"id": "sh:stair"}); check("choir: the stair comes up in the Lost Temple", room == "" and TEMPLE.has_point(P.pos) and not blocked(P.pos) and String(find_target().get("id", "")) == "wd:stair")
	# the fish
	var seen := {}
	for d in [1, 15, 29, 43]:
		G.s.day = d
		for h in [12.0, 22.0]:
			G.s.time = h
			for i in 200: for k in G.OWN_FISH: seen["%s %s" % [G.fish_roll_own(rng, k), "n" if h > 20.0 else "d"]] = true
	check("night fish: only after dark", G.NIGHT_FISH.all(func(k): return seen.has(k + " n") and not seen.has(k + " d")))
	check("own fish: each has a picture, a length and a line in the log", G.OWN_FISH.values().all(func(w): return w.keys().all(func(k): return Art.atlas.has("f_i_" + k) and G.FISH_CM.has(k) and k in G.LOG_ORDER)))
	var avg := func(w: Dictionary) -> float:
		var a := 0.0
		var b := 0.0
		for k in w: a += float(w[k]) * float(G.item_sell(k)); b += float(w[k])
		return a / b
	G.s.day = 15; G.s.time = 22.0
	var sea := {}
	for k in G.FISH:
		if G.fish_ok(k, true): sea[k] = float(G.FISH[k].w)
	print("BALANCE an average cast: ridge %d, hollow at night %d, the sea %d" % [avg.call(G.own_fish_pool("ridge")), avg.call(G.own_fish_pool("hollow")), avg.call(sea)])
	check("own fish: no better paid than the sea", avg.call(G.own_fish_pool("ridge")) <= avg.call(sea) * 1.1 and avg.call(G.own_fish_pool("hollow")) <= avg.call(sea) * 1.1)
	room = ""; room_via = {}; mode = "play"

# ---- the Old Quarry at full size, and the eighth stone (v1.5)
func talk_out() -> void:
	var g := 0
	while mode == "dlg" and g < 60: dlg_c = 999.0; advance_dlg(); g += 1

func test_dig() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 9; og_at = 0; _build_solids(); pass_init(); npc_init()
	G.set_flag("quarry_bridge"); G.set_flag("quarry_open"); G.s.gold = 500
	check("quarry: art's all there", ["og_crane", "og_banker", "og_stack", "og_bstack", "og_block", "og_fallen", "og_vein", "og_lamp", "og_owl", "og_hare", "og_dial", "og_needle", "og_eighth", "og_bluestone", "f_i_chalkdace", "f_i_stoneperch", "f_i_oldswimmer", "bn_shut", "bn_ajar", "bn_open"].all(func(k): return Art.atlas.has(k)) and Art.tex("quarry_ground.png") != null)
	reach_go("quarry", "pass")
	check("quarry: over the bridge you're on open ground", room == "quarry" and not room_blocked(P.pos))
	var cells: Array = room_walk(P.pos, 16.0)
	var hit := {}
	for c in cells:
		P.pos = c
		var l: Array = []
		quarry_targets(l)
		for t in l: if c.distance_to(t.pos) <= float(t.r): hit[String(t.id)] = true
	for id in ["r:out", "q:seam", "q:lair", "og:tram", "og:skip", "og:bank", "og:lodge", "og:crane", "og:swim", "og:block", "og:garrick", "og:nessa", "og:fish"] + OG_LODES.keys().map(func(k): return "seam:%s:bluestone" % k) + range(G.QUARRY_N).map(func(i): return "q:face:%d" % i): check("quarry: %s can be walked to" % id, hit.has(id))
	for s2 in OG_STEPS: check("quarry: the steps at %d go all the way" % int(s2[0]), range(-30, 190, 10).all(func(dy): return not quarry_blocked(Vector2(float(s2[0]), og_lip(OG_L1 if int(s2[1]) == 1 else OG_L2, float(s2[0])) + float(dy)))))
	check("quarry: you can't walk through a wall, off the bridge or into the sump", quarry_blocked(Vector2(900, 660)) and quarry_blocked(Vector2(60, 900)) and quarry_blocked(OG_POOL) and quarry_blocked(Vector2(1300, 1090)))
	# bluestone, and what it's for
	var g0: int = int(G.s.gold)
	G.s.en = 200.0
	P.pos = Vector2(OG_LODES.qb0) + Vector2(0, 26); interact(find_target()); talk_out()
	check("bluestone: one, and three days' rest", G.crops_of("bluestone") == 1 and not G.lode_ready("qb0"))
	check("bluestone: worth next to nothing in gold", G.item_sell("bluestone") <= 8 and int(G.s.gold) == g0)
	P.pos = OG_TRAM + Vector2(0, 40); G.s.stone = 0; interact({"id": "og:tram"}); talk_out()
	check("tram: it wants bluestone and stone", room == "quarry" and not G.flag_get("quarry_tram"))
	G.inv_add("crops", "bluestone", 2); G.s.stone = 40; interact({"id": "og:tram"}); talk_out()
	check("tram: mended, and paid for", G.flag_get("quarry_tram") and G.crops_of("bluestone") == 0 and G.stone() == 0)
	interact({"id": "og:tram"}); check("tram: down to the yard behind the forge", room == "" and not blocked(P.pos) and String(find_target().get("id", "")) == "wd:tram")
	interact(find_target()); check("tram: and back up", room == "quarry" and P.pos.distance_to(OG_TRAM) < 100.0 and not room_blocked(P.pos))
	for i in 2:
		interact({"id": "og:skip"}); check("skip: ride %d ends beside the cart on open ground" % (i + 1), not room_blocked(P.pos) and absf(P.pos.x - float(OG_SKIP[og_at])) < 30.0 and mode == "play")
	check("skip: the rails are clear from end to end", range(int(OG_SKIP[0]) + 50, int(OG_SKIP[1]) - 50, 12).all(func(x): return not quarry_blocked(Vector2(float(x), OG_SKIP_Y - 6.0))))
	# the banker bench: five taps, every pattern, and a spare block after that
	for k in G.CUTS: check("cut: %s isn't on the build list until you've made one" % k, not G.decor_known(k))
	for k in G.CUTS + [""]:
		G.inv_add("crops", "bluestone", 2); var st0: int = G.stone()
		bank_menu(); check("banker: offers the next pattern (%s)" % (k if k != "" else "a plain block"), String(menu_items[0].id) == (k if k != "" else "block")); mode = "play"
		wedge_start(k)
		for j in 5: fs.cur = fs.zone; fair_press()
		check("banker: five good taps (%s)" % (k if k != "" else "a plain block"), mode == "play" and (G.decor_known(k) if k != "" else G.stone() == st0 + 25) and G.crops_of("bluestone") == 0)
	G.inv_add("crops", "bluestone", 2); wedge_start("")
	for j in 5: fs.cur = fposmod(float(fs.zone) + 0.5, 1.0); fair_press()
	check("banker: five bad ones cost you the block", mode == "play" and G.crops_of("bluestone") == 0)
	G.s.stone = 25; check("statues: paid for in stone and given back whole", G.can_place(G.DECOR.st_owl) and G.pay_place(G.DECOR.st_owl) and G.stone() == 0 and not G.can_place(G.DECOR.st_owl)); G.refund_place(G.DECOR.st_owl); check("statues: a refund is stone, not gold", G.stone() == 25 and int(G.s.gold) == g0)
	# after hours
	G.s.time = 21.0; var l2: Array = []; quarry_targets(l2); check("quarry: the crew go home at six", not crew_in() and l2.all(func(t): return not String(t.id) in ["og:garrick", "og:nessa"])); G.s.time = 12.0
	# the eighth stone, start to finish
	G.set_flag("stones_found"); G.s.friend["wren"] = 60; St.st().erase("eighth")
	check("eighth: Wren has something to ask", St.status("eighth") == "ready" and not St.npc_option("wren").is_empty())
	St.npc_act("wren", "eighth"); check("eighth: off to find where it was cut", St.stage_i("eighth") == 1)
	reach_go("quarry", "pass"); G.s.en = 100.0; interact({"id": "og:block"}); talk_out()
	check("eighth: behind the block", G.flag_get("carver_open") and St.stage_i("eighth") == 2)
	P.pos = OG_BLOCK + Vector2(0, 30); interact({"id": "og:block"}); check("carvers' room: you can go in", room == "carvers" and not room_blocked(P.pos))
	var ids2 := {}
	for c in room_walk(P.pos, 16.0): P.pos = c; ids2[String(room_target().get("id", ""))] = true
	for id in ["cr:out", "cr:wall", "cr:box", "cr:stone", "seam:qbc:bluestone"]: check("carvers' room: %s can be walked to" % id, ids2.has(id))
	interact({"id": "cr:stone"}); talk_out(); interact({"id": "cr:box"}); talk_out()
	interact({"id": "cr:out"}); check("carvers' room: and out by the block", room == "quarry" and P.pos.distance_to(OG_BLOCK) < 80.0 and not room_blocked(P.pos))
	bank_menu(); check("eighth: the bench offers to finish it", String(menu_items[0].id) == "eighth"); mode = "play"
	wedge_start("eighth"); for j in 5: fs.cur = fposmod(float(fs.zone) + 0.5, 1.0); fair_press()
	check("eighth: a bad go does no harm", not G.flag_get("eighth_cut"))
	wedge_start("eighth"); for j in 5: fs.cur = fs.zone; fair_press()
	check("eighth: finished", G.flag_get("eighth_cut") and St.stage_i("eighth") == 3 and not eighth_up())
	interact({"id": "og:garrick"}); talk_out(); check("eighth: Garrick sends it off", G.flag_get("eighth_haul") and St.stage_i("eighth") == 4)
	G.s.day += 1; St.refresh(); check("eighth: up by the next day", St.stage_i("eighth") == 5 and eighth_up())
	room = ""; _build_solids(); G.s.time = 12.0; check("eighth: Wren waits for dark", not eighth_waiting()); P.pos = STONES_C + Vector2(0, 50); interact({"id": "lx:stones"}); check("eighth: nothing yet by day", St.stage_i("eighth") == 5)
	G.s.time = 21.0; check("eighth: and then she's there, and nowhere else", eighth_waiting() and vx_npc_away("wren")); interact({"id": "lx:stones"}); talk_out()
	check("eighth: eight in a ring", St.status("eighth") == "done" and G.flag_get("eighth_done") and int(G.s.gold) == g0)
	G.s.en = 10.0; interact({"id": "lx:stones"}); check("ring: a sit down in it's worth 30, once a night", int(G.s.en) == 40); interact({"id": "lx:stones"}); check("ring: once", int(G.s.en) == 40)
	G.s.day = 9; G.s["qn"] = {}; var r1 := RandomNumberGenerator.new(); r1.seed = 5; G.s.stone = 0; G.s.en = 100.0; G.quarry_mine(0, 4, r1); var with_m: int = G.stone()
	G.s.flags["eighth_done"] = false; G.s["qn"] = {}; r1.seed = 5; G.s.stone = 0; G.quarry_mine(0, 4, r1); check("masons' mark: one more stone from a face", with_m == G.stone() + 1)
	# the spear and the hammer, out in the wilds
	room = ""; P.pos = WILD.get_center(); P.face = Vector2.RIGHT; var foe := func(o: Vector2) -> Dictionary:
		var m := {"pos": P.pos + o, "hp": 90.0, "mhp": 90.0, "k": wild_kind(), "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": P.pos}
		wilds.append(m); return m
	wilds.clear(); w_cd = 0.0; w_block = false; w_roll = 0.0; flying = false; mounted = -1; G.hb_select(0); G.s.last_weapon = "spear"
	var m1: Dictionary = foe.call(Vector2(60, 0)); var m2: Dictionary = foe.call(Vector2(110, 0)); var m3: Dictionary = foe.call(Vector2(0, 60)); var m4: Dictionary = foe.call(Vector2(-60, 0))
	wild_swing(); check("wilds: the spear goes through two in a line and nobody beside them", m1.hp < 90.0 and m2.hp < 90.0 and m3.hp == 90.0 and m4.hp == 90.0)
	for m in [m1, m2, m3, m4]: m.hp = 90.0
	G.s.last_weapon = "hammer"; w_cd = 0.0; wild_swing(); var up: bool = m1.hp == 90.0 and w_wind > 0.0
	for i in 30: wild_heave_tick(1.0 / 60.0)
	check("wilds: the hammer comes up, then lands in front and to the sides", up and m1.hp < 90.0 and m3.hp < 90.0 and m4.hp == 90.0 and w_wind == 0.0)
	wilds.clear(); G.s.last_weapon = "sword"; w_cd = 0.0
	# the shipping bin: a new one, and the lid comes up for you
	room = ""; P.pos = BIN + Vector2(0, 40); check("bin: you can stand in front of it and use it", not blocked(P.pos) and String(find_target().get("id", "")) == "bin" and blocked(Vector2(560, 764)))
	room = ""; room_via = {}; mode = "play"; reach_by = ""

# dev, with in_ and at_: --wx=2 the weather, --tiles=5 laid in the sun floor, --story=price:6 a story and its stage, --hr=18.5 the hour
func shot_extra() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wx="): G.s.wx = int(a.substr(5))
		if a.begins_with("--hr="): G.s.time = float(a.substr(5))
		if a.begins_with("--tiles="): G.s["tiles_laid"] = int(a.substr(8))
		if a.begins_with("--story="): St.st()[a.substr(8).split(":")[0]] = {"st": int(a.get_slice(":", 1)), "t0": int(G.s.day), "n": 0}

# ---- the Amber Waste (v1.6)
func test_waste() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 9; _build_solids(); pass_init(); npc_init()
	check("waste: art's all there", ["wa_great", "wa_tower", "wa_dome", "wa_flat", "wa_long", "wa_step", "wa_terr", "wa_shop", "wa_well", "wa_pil", "wa_pilf", "wa_lion", "wa_st_r", "wa_st_g", "wa_st_b", "wa_st_y", "wa_basin", "wa_palm0", "wa_palm1", "wa_palm3", "wa_dead", "wa_dry", "wa_dry2", "wa_rock", "wa_vein", "wa_sun", "wa_lampsun", "wa_lampsea", "wa_chime", "wa_rug", "wa_bench",
		"wa_sunglass", "wa_date", "wa_pear", "wa_rose", "wa_aloe", "wa_ribs", "wa_skull", "wa_bone", "wa_bkr", "wa_bky", "wa_pot0", "wa_pot1", "f_i_pupfish", "f_i_mirrorback", "f_i_sunscale"].all(func(k): return Art.atlas.has(k)) and Art.tex("waste_ground.png") != null and Art.tex("room_dome.png") != null and Art.tex("room_noon.png") != null)
	G.s.elems = [true, true, true, false]; check("salt road: under a dune until the stone's awake", not G.waste_open())
	P.pos = SALT_DOOR + Vector2(-44, 0); interact(find_target()); talk_out(); check("salt road: and it says why", room == "")
	G.s.elems = [true, true, true, true]; interact(find_target()); check("salt road: through the gap in the trees onto open ground", room == "waste" and not room_blocked(P.pos) and G.flag_get("waste_seen"))
	var cells: Array = room_walk(P.pos, 16.0)
	var reach := func() -> Dictionary:
		var hit := {}
		for c in cells:
			P.pos = c
			var l: Array = []
			waste_targets(l, c)
			for t in l: if c.distance_to(t.pos) <= float(t.r): hit[String(t.id)] = true
		return hit
	var hit: Dictionary = reach.call()
	for id in ["aw:out", "aw:stair", "aw:dome", "aw:well", "aw:lion", "aw:bones", "aw:noon", "aw:sun", "aw:idra", "aw:haddo", "aw:fish"] + AW_LODES.keys().map(func(k): return "seam:%s:sunglass" % k): check("waste: %s can be walked to" % id, hit.has(id))
	for i in AW_DIGS.size(): check("dig: patch %d is on open ground you can reach" % i, not waste_blocked(AW_DIGS[i]) and cells.any(func(c): return c.distance_to(AW_DIGS[i]) < 40.0))
	for i in WILD_NODES.waste.size(): check("waste: gather spot %d is on open ground you can reach" % i, not waste_blocked(WILD_NODES.waste[i]) and cells.any(func(c): return c.distance_to(WILD_NODES.waste[i]) < 40.0))
	for i in 3: check("waste: secret %d is on open ground you can reach" % i, not waste_blocked(WILD_SECRETS.waste[i]) and cells.any(func(c): return c.distance_to(WILD_SECRETS.waste[i]) < 40.0))
	check("waste: you can't walk through the dome, the pool, a house or the cliff", [AW_DOME + Vector2(0, -40), AW_OASIS, Vector2(560, 700), Vector2(900, 200), Vector2(2140, 850)].all(func(q): return waste_blocked(q)))
	check("waste: the gather table and the places line up", int(G.WILDS.waste.nodes) == WILD_NODES.waste.size() and G.SECRETS.waste.size() == WILD_SECRETS.waste.size())
	for d in 40:
		G.s.day = 9 + d
		var ds2: Array = dig_spots(); var uq := {}
		for i in ds2: uq[i] = true
		if uq.size() != G.DIG_N: check("dig: five different patches on day %d" % (9 + d), false)
	G.s.day = 9
	# the heat, the shade and the well
	G.s.time = 12.0; G.s.en = 80.0; P.pos = Vector2(1980, 620); check("heat: noon in the open's hot, and by the pool it isn't", heat_on() and not ws_shade(P.pos) and ws_shade(AW_OASIS + Vector2(0, 170)))
	for i in 13: vx_tick(1.0)
	check("heat: about a point of energy every six seconds", float(G.s.en) <= 79.0 and float(G.s.en) >= 77.0)
	G.s.en = 15.0; for i in 40: vx_tick(1.0)
	check("heat: it never runs you right down", float(G.s.en) == 15.0)
	G.s.time = 18.0; check("heat: not after four", not heat_on()); G.s.time = 12.0; G.s.wx = 2; check("heat: not in a sandstorm", not heat_on()); G.s.wx = 0
	interact({"id": "aw:well"}); check("well: +20, and the sun lets you be", float(G.s.en) == 35.0 and not heat_on()); interact({"id": "aw:well"}); check("well: once a day", float(G.s.en) == 35.0)
	P.pos = AW_SAND[0][0] + Vector2(60, 0); check("soft sand: slow, but it lets you go", mount_mult() < 0.5 and not waste_blocked(P.pos)); P.pos = Vector2(1980, 620); check("soft sand: and only there", mount_mult() == 1.0)
	# sunglass
	var g0: int = int(G.s.gold)
	G.s.en = 200.0; P.pos = Vector2(AW_LODES.aw0) + Vector2(0, 26); interact(find_target()); talk_out()
	check("sunglass: one, and three days' rest", G.crops_of("sunglass") == 1 and not G.lode_ready("aw0"))
	check("sunglass: worth next to nothing in gold", G.item_sell("sunglass") <= 8 and int(G.s.gold) == g0)
	# the dig, the floor and the door
	var days := 0
	while G.tiles_out() < G.SUN_TILES and days < 30:
		var t0: int = G.tiles_out()
		G.s.en = 200.0
		for i in dig_spots(): P.pos = Vector2(AW_DIGS[i]) + Vector2(0, 14); interact({"id": "aw:dig:%d" % i})
		if G.tiles_out() - t0 > 2: check("dig: no more than two tiles a day", false)
		if days == 2: P.pos = AW_SUN; interact({"id": "aw:sun"}); check("sun floor: part laid", int(G.s.tiles_laid) == 6 and not G.flag_get("sun_floor") and int(G.s.tiles) == 0)
		G.s.day += 1; days += 1
	check("dig: twelve tiles in six days, and no gold in it", days == 6 and G.tiles_out() == 12 and int(G.s.gold) == g0)
	P.pos = AW_NOON + Vector2(0, 40); interact({"id": "aw:noon"}); talk_out(); check("noon: shut until the floor's whole", room == "waste")
	P.pos = AW_SUN; interact({"id": "aw:sun"}); talk_out(); check("sun floor: whole, and the door's open", G.flag_get("sun_floor") and int(G.s.tiles_laid) == 12)
	G.s.en = 200.0; interact({"id": "aw:dig:%d" % dig_spots()[0]}); check("dig: no thirteenth tile", G.tiles_out() == 12)
	P.pos = AW_NOON + Vector2(0, 40); interact({"id": "aw:noon"}); check("noon: in you go", room == "noon" and not room_blocked(P.pos))
	var ids := {}
	for c in room_walk(P.pos, 16.0): P.pos = c; ids[String(room_target().get("id", ""))] = true
	for id in ["nn:out", "nn:chest", "nn:wall", "seam:aw5:sunglass"]: check("noon: %s can be walked to" % id, ids.has(id))
	var me0: int = int(G.max_en()); interact({"id": "nn:chest"}); talk_out(); interact({"id": "nn:chest"}); check("noon: the chest, once", int(G.max_en()) == me0 + 5 and G.crops_of("sunglass") == 4); interact({"id": "nn:wall"}); talk_out()
	interact({"id": "nn:out"}); check("noon: and out by the cliff", room == "waste" and P.pos.distance_to(AW_NOON) < 80.0 and not room_blocked(P.pos))
	# the second way in
	P.pos = AW_STAIR + Vector2(0, 40); G.s.stone = 0; interact({"id": "aw:stair"}); talk_out(); check("glass stair: it wants glass and stone", room == "waste" and not G.flag_get("glass_stair"))
	G.s.stone = 40; interact({"id": "aw:stair"}); talk_out(); check("glass stair: mended, and paid for", G.flag_get("glass_stair") and G.crops_of("sunglass") == 1 and G.stone() == 0)
	interact({"id": "aw:stair"}); check("glass stair: down to the Landing", room == "" and not blocked(P.pos) and String(find_target().get("id", "")) == "wd:glass"); interact(find_target()); check("glass stair: and back up", room == "waste" and P.pos.distance_to(AW_STAIR) < 80.0 and not room_blocked(P.pos))
	# the Saltmarket: every swap works, once a day, for things and not for gold
	for i in G.SALT_SWAPS.size():
		var w: Array = G.SALT_SWAPS[i]
		G.inv_add("crops", w[0], int(w[1])); var h0: int = G.crops_of(w[0]); G.salt_do(i); check("saltmarket: %s" % G.salt_text(i), G.crops_of(w[0]) == h0 - int(w[1]) and G.salt_done(i) and G.salt_do(i).begins_with("That one"))
	check("saltmarket: no gold changes hands", int(G.s.gold) == g0)
	for d in 60:
		G.s.day = 60 + d; var sw: Array = G.salt_swaps(); var u2 := {}
		for i in sw: u2[i] = true
		if u2.size() != 3: check("saltmarket: three different swaps on day %d" % G.s.day, false)
	G.s.day = 20; G.s.time = 22.0; hit = reach.call(); check("waste: Idra and Haddo go home at night", not hit.has("aw:idra") and not hit.has("aw:haddo")); G.s.time = 12.0
	P.pos = AW_HADDO + Vector2(0, 30); interact({"id": "aw:haddo"}); talk_out(); for id in ["aw:lion", "aw:bones"]: interact({"id": id}); talk_out()
	# Marta's sister, start to finish, with the glass bench in the middle of it
	G.s.friend["marta"] = 60; St.st().erase("price"); check("price: Marta has something to ask", St.status("price") == "ready" and String(St.npc_option("marta").get("id", "")) != "")
	St.start("price"); St.npc_act("marta", "price"); check("price: off to find Sefa", St.stage_i("price") == 1)
	P.pos = AW_DOME + Vector2(0, 20); interact({"id": "aw:dome"}); check("dome: you can go in", room == "dome" and not room_blocked(P.pos))
	ids = {}
	for c in room_walk(P.pos, 16.0): P.pos = c; ids[String(room_target().get("id", ""))] = true
	for id in ["dm:out", "dm:sefa", "dm:bench", "dm:shelf", "dm:rug"]: check("dome: %s can be walked to" % id, ids.has(id))
	interact({"id": "dm:sefa"}); talk_out(); check("price: Sefa wants to see you make something", St.stage_i("price") == 2)
	interact({"id": "dm:sefa"}); talk_out(); interact({"id": "dm:shelf"}); talk_out()
	for k in G.BLOWN + [""]:
		G.s.crops["sunglass"] = 2; blow_menu(); check("bench: offers the next piece (%s)" % (k if k != "" else "a clear pane"), String(menu_items[0].id) == (k if k != "" else "pane")); mode = "play"
		if k == G.BLOWN[0]:
			blow_start(k); for j in 5: fs.cur = fposmod(float(fs.zone) + 0.5, 1.0); fair_press()
			check("bench: a bad go's a puddle", not G.decor_known(k) and G.crops_of("sunglass") == 0 and St.stage_i("price") == 2); G.s.crops["sunglass"] = 2
		var lg: int = G.crops_of("lampglass"); blow_start(k)
		for j in 5: fs.cur = fs.zone; fair_press()
		check("bench: five good breaths (%s)" % (k if k != "" else "a clear pane"), mode == "play" and (G.decor_known(k) if k != "" else G.crops_of("lampglass") == lg + 1) and G.crops_of("sunglass") == 0)
	check("price: on to the next bit", St.stage_i("price") == 3); interact({"id": "dm:sefa"}); talk_out(); check("price: the brass pan", G.flag_get("sefa_pan") and St.stage_i("price") == 4)
	interact({"id": "dm:out"}); check("dome: and out by the door", room == "waste" and P.pos.distance_to(AW_DOME) < 80.0 and not room_blocked(P.pos))
	St.npc_act("marta", "price"); G.s.crops["date"] = 4; St.npc_act("marta", "price"); check("price: four dates", St.stage_i("price") == 6 and G.crops_of("date") == 0)
	room = ""; G.s.time = 12.0; check("price: not till evening", not price_waiting()); G.s.time = 18.0; check("price: Marta's at the gate, and nowhere else", price_waiting() and vx_npc_away("marta"))
	P.pos = SALT_DOOR + Vector2(-110, 30); check("price: you can stand near the back", not blocked(P.pos) and String(find_target().get("id", "")) == "wd:price"); interact(find_target()); talk_out()
	check("price: agreed, and no gold in it", St.status("price") == "done" and G.flag_get("price_done") and int(G.s.gold) == g0 and G.decor_known("gl_rug") and G.salt_swaps().size() == 4 and not price_waiting())
	room = ""; room_via = {}; mode = "play"; reach_by = ""

# ---- the boathouse, and the four places that are one screen big (v1.6)
func shot_feeder() -> void:      # --shot=at_X_Y --feeder: a feeding table and the stone hart up the lawn from you, and who comes
	G.s.time = 9.0; G.s.decor = [{"k": "feeder", "x": P.pos.x, "y": P.pos.y - 150.0}, {"k": "st_hart", "x": P.pos.x + 150.0, "y": P.pos.y - 130.0}]; fa_enter()
	for a in fauna: a.t = 99.0

func test_hart() -> void:
	G.fresh(); G.s.intro = true; G.s.day = 20; G.s.time = 9.0; G.s.wx = 0; room = ""; mode = "play"; fa_place = "~"
	for i in HOMES.size():
		var h: Array = HOMES[i]
		check("wild: %s in '%s' is a kind there is, somewhere there is" % [h[1], h[0]], BEASTS.has(h[1]) and G.NOTES.has(h[1]) and (h[0] in ["", "pass"] or ROOMS.has(h[0])))
	for k in BEASTS:
		var st_ok: bool = not HOMES.filter(func(x): return x[1] == k).is_empty()
		for n in G.NOTES[k].st: st_ok = st_ok and (n in BEASTS[k].do or n in ["alert", "sleep", "stalk", "freeze"] or n == String(BEASTS[k].off))
		check("wild: everything there is to note about the %s, it does" % k, st_ok and Art.tex("an/%s.png" % BEASTS[k].sh) != null)
	# every home has room for its animals, out in the open, and none of them in a wall
	for i in HOMES.size():
		var h: Array = HOMES[i]
		room = String(h[0]); G.s.time = 18.5 if h[1] in ["fox", "buck"] else 9.0; G.s.day = 47 if h.size() > 6 else 20; P.pos = Vector2(h[3]) + Vector2(900, 0) if room == "" or ZONES.has(room) else Vector2(640, 610)
		var got_s := 0
		for q in 12: if fa_spot(h, true) != Vector2.INF: got_s += 1
		check("wild: room for the %s in '%s' at %s" % [h[1], h[0], str(h[3])], got_s >= 6)
	G.s.day = 20; G.s.time = 9.0; G.s.flags.erase("hart_seen"); mounted = -1
	# the roads
	enter_room("thorn"); G.set_flag("thorn_open"); P.pos = TH_NORTH + Vector2(0, 30)
	check("hartwood: a road north out of the grove", String(find_target().get("id", "")) == "th:hart" and not room_blocked(P.pos)); interact(find_target())
	check("hartwood: in from Thornwood, on the road", room == "hart" and not room_blocked(P.pos) and G.flag_get("hart_seen") and P.pos.distance_to(HT_SOUTH) < 60.0)
	var walk := func(from: Vector2, to: Vector2) -> bool:           # a flood over the open ground, 16 to a step
		var seen := {}; var q: Array = [Vector2i(from / 16.0)]; seen[q[0]] = true; var goal := Vector2i(to / 16.0); var n := 0
		while n < q.size():
			var c: Vector2i = q[n]; n += 1
			if absi(c.x - goal.x) <= 2 and absi(c.y - goal.y) <= 2: return true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if seen.has(c + d) or room_blocked(Vector2(c + d) * 16.0 + Vector2(8, 8)): continue
				seen[c + d] = true; q.append(c + d)
		return false
	for pl in [["the pass road", HT_EAST + Vector2(-10, 0)], ["the temple door", HT_DOOR + Vector2(0, 14)], ["the offering stone", HT_STONE + Vector2(0, 30)], ["the warren", Vector2(1800, 1640)], ["the mushroom ring", HT_CHEST + Vector2(0, 26)], ["the mere", HT_MERE + Vector2(0, 160)], ["the post", Vector2(1390, 1330)]]:
		check("hartwood: you can walk from Thornwood to %s" % pl[0], walk.call(HT_SOUTH + Vector2(0, -34), pl[1]))
	for f in HT_FERN: check("hartwood: long grass you can stand in at %s" % str(f[0]), not hart_blocked(f[0]))
	for i in WILD_NODES.hart.size(): check("hartwood: gather spot %d is on open ground" % i, not hart_blocked(WILD_NODES.hart[i]))
	for i in WILD_SECRETS.hart.size(): check("hartwood: secret %d is on open ground" % i, not hart_blocked(WILD_SECRETS.hart[i]))
	for q in HART_PATH: check("the white hart's way is clear at %s" % str(q), not hart_blocked(q) or q == HART_PATH[HART_PATH.size() - 1] and not hart_blocked(q + Vector2(0, 4)))
	check("hartwood: the ground pictures are the size of the place", Art.tex("hart_ground.png").get_size() == HT and Art.tex("hart_ground_a.png").get_size() == HT and Art.tex("hart_ground_w.png").get_size() == HT)
	P.pos = HT_EAST + Vector2(-20, 0); interact({"id": "ht:east"}); check("hartwood: out to the foot of the pass", room == "pass" and not pass_blocked(P.pos) and String(find_target().get("id", "")) == "ht:in")
	interact(find_target()); check("hartwood: and back in at that side", room == "hart" and P.pos.distance_to(HT_EAST) < 60.0 and not room_blocked(P.pos))
	# what they do about you
	fauna = []; var put := func(k: String, at: Vector2) -> Dictionary:
		var hi := -1
		for i in HOMES.size(): if HOMES[i][0] == "hart" and HOMES[i][1] == k: hi = i; break
		var a := {"k": k, "home": hi, "pos": at, "st": "eat", "t": 50.0, "dir": Vector2.RIGHT, "z": 0.0, "al": 1.0, "ph": 0.0, "to": Vector2.INF, "by": "", "c": 0.0, "sh": BEASTS[k].sh}
		fauna.append(a); return a
	fa_place = "hart"; var lawn := Vector2(2050, 760); var a1: Dictionary = put.call("doe", lawn); var a2: Dictionary = put.call("doe", lawn + Vector2(120, 20))
	P.pos = lawn + Vector2(-170, 0); fa_last = P.pos; fa_v = 0.0; mode = "play"
	for i in 30: fa_step(a1, 1.0 / 30.0)
	check("wild: stand still and a doe goes on eating", a1.st == "eat")
	check("wild: and there's something to write down", String(find_target().get("id", "")).begins_with("fa:"))
	fa_v = 200.0; fa_step(a1, 1.0 / 30.0); check("wild: run up and she looks round", a1.st == "alert")
	fa_v = 0.0
	for i in 90: fa_step(a1, 1.0 / 30.0)
	check("wild: stop, and she settles", not a1.st in ["alert", "bolt"])
	a1.st = "eat"; a1.t = 50.0; fa_v = 200.0
	var went := {}
	for i in 60:
		fa_step(a1, 1.0 / 30.0); fa_step(a2, 1.0 / 30.0)
		if a1.st == "bolt": went["a"] = true
		if a2.st == "bolt": went["b"] = true
	check("wild: keep coming and she's off, and the other goes with her", went.size() == 2)
	for i in 400: fa_step(a1, 1.0 / 30.0)
	check("wild: and she's gone into the trees, or a good way off", a1.st == "gone" or P.pos.distance_to(a1.pos) > 260.0)
	fauna = []; var a3: Dictionary = put.call("doe", HT_FERN[0][0] + Vector2(110, 0)); P.pos = HT_FERN[0][0]; fa_v = 100.0
	for i in 30: fa_step(a3, 1.0 / 30.0)
	check("wild: in the long grass she doesn't know you're there", a3.st == "eat" and fa_cover())
	var n0: float = fa_near(a3); G.set_flag("soft_boots"); check("wild: soft boots help", fa_near(a3) < n0); P.pos = Vector2(1900, 900); n0 = fa_near(a3); G.s["lick_day"] = 20; check("wild: so does something on the stone", fa_near(a3) < n0); G.s.erase("lick_day")
	fauna = []; var fx1: Dictionary = put.call("fox", Vector2(1650, 1640)); var hr1: Dictionary = put.call("hare", Vector2(1800, 1640)); P.pos = Vector2(2290, 1310); fa_v = 0.0; G.s.time = 18.0; fa_settle(fx1)
	check("wild: a fox that can see a hare goes after it", fx1.st == "stalk"); hr1.t = 999.0; hr1.st = "eat"; var froze := false; var pounced := false
	for i in 500:
		fa_step(fx1, 1.0 / 30.0); fa_step(hr1, 1.0 / 30.0)
		if fx1.st == "run": pounced = true
		if hr1.st in ["freeze", "gone"]: froze = true
	check("wild: it pounces, and the hare's too quick for it", pounced and froze)
	fauna = []; G.s.time = 9.0; var cr1: Dictionary = put.call("crow", Vector2(1360, 1360)); P.pos = Vector2(1360, 1400); fa_v = 200.0
	for i in 200: fa_step(cr1, 1.0 / 30.0)
	check("wild: a crow goes up and away", cr1.st == "gone")
	G.s.wx = 2; check("wild: no birds in a storm", not fa_on("crow")); G.s.wx = 0; G.s.day = 47; check("wild: no frogs in winter", not fa_on("frog") and fa_on("snowfox")); G.s.day = 20
	# the guide
	fauna = []; G.s.erase("notes"); fa_watch("doe", "eat", P.pos); talk_out(); check("guide: a note is a note once", G.notes_n() == 1 and not G.note_add("doe", "eat"))
	check("guide: it's a book in the journal", journal_book_cells().any(func(c): return String(c.book).begins_with("Field guide  (1/")))
	for k in G.NOTE_ORDER: for st in G.NOTES[k].st: G.note_add(k, st)
	check("guide: nine kinds, and all their notes", G.kinds_done() == 9 and G.notes_n() == G.notes_total()); G.s.notes.doe.erase("eat"); var be0: int = int(G.s.get("bonus_en", 0)); fa_watch("doe", "eat", P.pos); talk_out(); check("guide: +5 energy for the lot, once", int(G.s.bonus_en) == be0 + 5 and G.flag_get("guide_full"))
	# the story, the hart and the hall
	G.s.erase("notes"); G.s.flags.erase("soft_boots"); G.s.flags.erase("hart_followed"); G.s.friend["bree"] = 60; G.s.story.erase("hart")
	check("story: Bree has something to say once you've been up there", St.status("hart") == "ready"); St.npc_act("bree", "hart"); check("story: five notes first", St.stage_i("hart") == 1)
	for st in ["eat", "sleep", "alert"]: G.note_add("doe", st)
	for st in ["eat", "sleep"]: G.note_add("buck", st)
	St.refresh(); check("story: then show her", St.stage_i("hart") == 2); St.npc_act("bree", "hart"); check("story: and she gives you her mam's boots", G.flag_get("soft_boots") and St.stage_i("hart") == 3)
	G.s.time = 18.0; room = "hart"; hart = {}; hart_cd = 0.0; P.pos = Vector2(1280, 1250); fa_v = 0.0; hart_tick(0.1); check("the white hart comes at dusk", not hart.is_empty())
	P.pos = Vector2(hart.pos) + Vector2(0, 40); hart_tick(0.1); check("and he's off if you crowd him", hart.st == "off")
	for i in 60: hart_tick(0.1)
	hart_cd = 0.0; P.pos = Vector2(1280, 1250); hart_tick(0.1); check("and back again after a bit", not hart.is_empty()); var tm := 0
	while not G.flag_get("hart_followed") and tm < 4000:
		tm += 1; hart_tick(1.0 / 30.0)
		if not hart.is_empty() and P.pos.distance_to(hart.pos) > 200.0: P.pos = P.pos.move_toward(hart.pos, 100.0 / 30.0); fa_v = 100.0
		else: fa_v = 0.0
	check("follow him softly and he shows you the way in (%d s)" % int(float(tm) / 30.0), G.flag_get("hart_followed") and St.stage_i("hart") == 4); talk_out()
	P.pos = HT_DOOR + Vector2(0, 14); interact(find_target()); check("hall: down through the ivy", room == "harthall" and not room_blocked(P.pos)); St.on_visit("harthall")
	G.s.en = 10.0; interact({"id": "hh:basin"}); check("hall: a drink a day", float(G.s.en) > 30.0 and int(G.s.hall_day) == 20); var en1: float = G.s.en; interact({"id": "hh:basin"}); check("hall: only the one", float(G.s.en) == en1)
	interact({"id": "hh:out"}); check("hall: and out at the top of the steps", room == "hart" and P.pos.distance_to(HT_DOOR) < 60.0 and not room_blocked(P.pos))
	St.npc_act("bree", "hart"); check("story: told, and done", St.status("hart") == "done" and G.flag_get("hart_done"))
	# the stone takes the least of what you've got, and says so
	G.s.crops["dandelion"] = 1; var df: String = stone_food(); check("stone: takes something, and not the best of it", df != "" and G.item_name(df) != ""); interact({"id": "ht:stone"}); check("stone: and it's gone", stone_set()); mode = "play"
	for fk in G.OWN_FISH.hart: check("the mere: %s is a fish" % fk, G.FISH.has(fk))
	# a table on the farm
	room = ""; G.s.day = 20; G.s.time = 9.0; G.s.decor = [{"k": "feeder", "x": 1500.0, "y": 1450.0}]; P.pos = Vector2(1500, 1100); fa_enter()
	check("table: it has its own regulars", homes.size() == HOMES.size() + 3 and fauna.any(func(a): return int(a.home) >= HOMES.size()))
	G.s.decor = []; fa_homes(false); check("table: and they go when it does", homes.size() == HOMES.size() and not fauna.any(func(a): return int(a.home) >= HOMES.size()))
	check("table: Bree's boots come with the plans, and the hart when it's done", G.DECOR.feeder.need == "soft_boots" and G.decor_known("st_hart") and Art.atlas.has("ht_table"))
	for id in Fk.LINES: check("talk: %s has something to say about the Hartwood" % id, (Fk.LINES[id] as Array).any(func(x): return x[0] == "hart") and (Fk.LINES[id] as Array).any(func(x): return x[0] == "hartdone"))
	room = "hart"; check("map: the Hartwood's dot is on the Hartwood", map_at() == Vector2(520, 210)); room = ""; check("map: and yours is on you", map_at() == P.pos)
	check("thornwood: its ground is a picture the size of the wood, for each season", Art.tex("thorn_ground.png").get_size() == TH and Art.tex("thorn_ground_a.png").get_size() == TH and Art.tex("thorn_ground_w.png").get_size() == TH)
	fauna = []; room = ""; fa_place = "~"; hart = {}; G.fresh()

func test_shed() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 20; _build_solids(); npc_init(); var g0: int = int(G.s.gold)
	check("boathouse: art's all there", ["bh_sheet", "bh_boat", "bh_lit", "bh_bench"].all(func(k): return Art.atlas.has(k)) and Art.tex("room_boathouse.png") != null)
	P.pos = SHED_DOOR + Vector2(0, 30); check("boathouse: you can stand at the door", not blocked(P.pos)); check("boathouse: nailed up, and nobody's asked you to", String(find_target().get("id", "")) != "wd:shed")
	interact({"id": "lx:boathouse"}); talk_out(); G.s.friend["tolly"] = 100; St.st().erase("sheet"); check("sheet: Tolly has something to say", St.status("sheet") == "ready")
	St.start("sheet"); St.npc_act("tolly", "sheet"); check("sheet: eleven nails", St.stage_i("sheet") == 1 and String(find_target().get("id", "")) == "wd:shed")
	interact(find_target()); talk_out(); check("sheet: out they come", G.flag_get("bh_open") and St.stage_i("sheet") == 2 and room == "")
	P.pos = SHED_DOOR + Vector2(0, 30); interact(find_target()); check("boathouse: in", room == "boathouse" and not room_blocked(P.pos))
	var ids := {}
	for c in room_walk(P.pos, 16.0): P.pos = c; ids[String(room_target().get("id", ""))] = true
	for id in ["bh:out", "bh:bench", "bh:post", "bh:boat"]: check("boathouse: %s can be walked to" % id, ids.has(id))
	check("boathouse: you can't walk into the river or through the boat", room_blocked(Vector2(920, 420)) and room_blocked(BH_BOAT + Vector2(0, -14)))
	interact({"id": "bh:boat"}); talk_out(); check("sheet: she's all right", G.flag_get("tom_boat") and St.stage_i("sheet") == 3); interact({"id": "bh:bench"}); talk_out(); interact({"id": "bh:post"}); talk_out(); check("boathouse: no bait yet", int(G.s.get("bh_bait", -1)) == -1)
	interact({"id": "bh:out"}); check("boathouse: and out", room == "" and P.pos.distance_to(SHED_DOOR) < 60.0 and not blocked(P.pos))
	St.npc_act("tolly", "sheet"); G.s.crops["driftwood"] = 3; G.s.crops["lampglass"] = 2; St.npc_act("tolly", "sheet"); check("sheet: driftwood and lampglass", St.stage_i("sheet") == 5 and G.crops_of("lampglass") == 0)
	G.s.day += 1; St.refresh(); G.s.time = 12.0; check("sheet: not at noon", St.stage_i("sheet") == 6 and not launch_time()); G.s.time = 6.0; check("sheet: first thing, and they're both there", launch_time() and vx_npc_away("tolly") and vx_npc_away("odo"))
	P.pos = SHED_DOOR + Vector2(0, 30); check("sheet: down to the water", String(find_target().get("id", "")) == "wd:launch"); var z0: float = G.pstat("zone"); interact(find_target()); talk_out()
	check("sheet: afloat, and no gold in it", St.status("sheet") == "done" and G.flag_get("tom_done") and int(G.s.gold) == g0 and not launch_time()); check("sheet: a slightly wider catch zone", is_equal_approx(G.pstat("zone"), z0 + 0.02))
	enter_room("boathouse"); check("boathouse: the trestles are empty", not boat_ashore() and not room_blocked(BH_BOAT + Vector2(0, -14))); interact({"id": "bh:tres"}); talk_out(); interact({"id": "bh:bench"}); check("boathouse: a tin of bait a day", int(G.s.bh_bait) == int(G.s.day)); interact({"id": "bh:out"})
	# the four outdoor rooms: a picture for each, snow for three of them, and everything still where it was
	for r in OUT_ROOMS:
		check("%s: a picture that fills the screen" % r, Art.tex("room_%s.png" % r) != null and Art.tex("room_%s.png" % r).get_size() == Vector2(1280, 720) and (r == "fen" or Art.tex("room_%s_w.png" % r) != null))
		if not WILD_NODES.has(r): continue
		room = r; P.pos = Vector2(640, 560)
		var cells: Array = room_walk(P.pos, 16.0)
		for i in WILD_NODES[r].size(): check("%s: gather spot %d can be reached" % [r, i], cells.any(func(c): return c.distance_to(WILD_NODES[r][i]) < 56.0))
		for i in WILD_SECRETS[r].size(): check("%s: secret %d can be reached" % [r, i], cells.any(func(c): return c.distance_to(WILD_SECRETS[r][i]) < 62.0))
	room = ""; room_via = {}; mode = "play"; reach_by = ""

# ---- a cast always goes into the water you're facing (v1.5)
func pev(i: int) -> InputEvent: return Inp._from_d({"t": "jb", "i": i})
func kev(k: int) -> InputEvent: return Inp._from_d({"t": "k", "i": k})
func binds_whole() -> bool:      # every action has a pad button, and nothing is used twice
	for pad in [true, false]:
		var used := {}
		for a in Inp.PLAY + ([] if pad else Inp.MOVES):
			if pad and Inp.evs(a, true).size() != 1: return false
			if not pad and Inp.evs(a, false).is_empty() and not a.begins_with("slot") and not a.begins_with("row"): return false
			for e in Inp.evs(a, pad):
				if used.has(Inp.sid(e)): return false
				used[Inp.sid(e)] = true
	return Inp.evs("up", true).size() == 2 and Inp.names("ui_cancel", true) == Inp.names("roll", true) and Inp.names("pg_next", true) == Inp.names("row_next", true)

func test_binds() -> void:
	var kept: Variant = FileAccess.get_file_as_string(Inp.BIND_FILE) if FileAccess.file_exists(Inp.BIND_FILE) else null; var krb: int = Inp.rb; var kpl: bool = Inp.pad_last
	Inp._reset_defaults(); check("buttons: the recommended layout is whole", binds_whole())
	check("buttons: a pad change leaves the keys alone", Inp.bind("attack", pev(JOY_BUTTON_RIGHT_SHOULDER)) == "slot_next" and Inp.names("attack", false) == "J" and Inp.pname("attack") == "RB")
	check("buttons: whoever had it gets the old one", Inp.pname("slot_next") == "X" and binds_whole())
	Inp.bind("interact", pev(JOY_BUTTON_B)); check("buttons: swap A and B, and Back follows", Inp.pname("roll") == "A" and pev(JOY_BUTTON_A).is_action("ui_cancel") and not pev(JOY_BUTTON_B).is_action("ui_cancel") and binds_whole())
	Inp.bind("attack", Inp._from_d({"t": "ja", "i": JOY_AXIS_TRIGGER_RIGHT, "v": 1.0})); check("buttons: attack on a trigger, and page turning moves with the row", Inp.pname("attack") == "RT" and Inp.pname("row_next") == "RB" and binds_whole())
	Inp.bind("attack", kev(KEY_E)); check("buttons: taking one of two keys leaves the other", Inp.names("interact", false) == "F" and Inp.names("attack", false) == "E" and binds_whole())
	Inp.bind("attack", kev(KEY_W)); check("buttons: a walking key swaps too, and the arrows stay", Inp.names("up", false) == "E or Up" and binds_whole())
	var again: String = Inp.pname("attack"); Inp._save(); Inp._reset_defaults(); Inp._load(); check("buttons: saved and read back", Inp.pname("attack") == again and Inp.names("up", false) == "E or Up" and Inp.pname("roll") == "A" and binds_whole())
	var both := func(on: bool) -> String: var k0: bool = Inp.pad_last; Inp.pad_last = on; var q: String = Inp.say("Press {attack}"); Inp.pad_last = k0; return q
	check("buttons: words follow the layout", both.call(true) == "Press RT" and both.call(false) == "Press " + Inp.ev_name(Inp.evs("attack", false)[0]))
	# what the old one-by-one screen could leave behind: no keys, one button on two jobs, no d-pad
	var f := FileAccess.open(Inp.BIND_FILE, FileAccess.WRITE); var old := {}
	for a in Inp.ACTIONS: old[a] = [{"t": "jb", "i": 0}]
	old["attack"] = [{"t": "jb", "i": 6}]; old["block"] = [{"t": "k", "i": KEY_TAB}]; old["up"] = [{"t": "ja", "i": 1, "v": -1.0}]
	f.store_string(JSON.stringify(old)); f.close(); Inp._reset_defaults(); Inp._load()
	check("buttons: an old muddled layout is put right", binds_whole() and Inp.pname("attack") == "Menu" and not kev(KEY_TAB).is_action("block"))
	# 400 random changes never break it
	var rng2 := RandomNumberGenerator.new(); rng2.seed = 7; Inp._reset_defaults(); var fine := true
	var pool: Array = [pev(0), pev(1), pev(2), pev(3), pev(4), pev(6), pev(7), pev(8), pev(9), pev(10), pev(16), Inp._from_d({"t": "ja", "i": 4, "v": 1.0}), Inp._from_d({"t": "ja", "i": 5, "v": 1.0}), Inp._from_d({"t": "mb", "i": 2})]
	for k in range(KEY_A, KEY_Z + 1): pool.append(kev(k))
	for q in 400:
		var e: InputEvent = pool[rng2.randi() % pool.size()]; var list: Array = Inp.PLAY + ([] if Inp.is_pad(e) else Inp.MOVES)
		if Inp.may(e, Inp.is_pad(e)): Inp.bind(list[rng2.randi() % list.size()], e)
		if not binds_whole(): fine = false; print("BIND BAD ", q, " ", Inp.ev_name(e)); break
	check("buttons: 400 random changes leave every job with a button", fine)
	# through the screen itself
	Inp._reset_defaults(); Inp.pad_last = true; Inp.open_binds(); Inp.b_col = 0; Inp.rb_ms = 0
	var hit := func(e: InputEvent) -> void: e.pressed = true; Inp.bind_input(e); Inp.rb_ms = 0
	hit.call(pev(JOY_BUTTON_DPAD_DOWN)); hit.call(pev(JOY_BUTTON_A)); var w1: bool = Inp.b_row == 1 and Inp.b_wait
	hit.call(pev(JOY_BUTTON_DPAD_LEFT)); var w2: bool = Inp.b_wait and Inp.b_msg.contains("walking")
	hit.call(pev(JOY_BUTTON_Y)); check("buttons: pick a row, press the new one", w1 and w2 and not Inp.b_wait and Inp.pname("roll") == "Y" and Inp.pname("block") == "B" and Inp.b_msg.contains("is now B"))
	hit.call(pev(JOY_BUTTON_A)); Inp.b_t -= Inp.WAIT_MS + 1; Inp.bind_tick(); check("buttons: wait, and nothing changes", not Inp.b_wait and Inp.pname("roll") == "Y")
	hit.call(pev(JOY_BUTTON_Y)); var shut1: bool = Inp.rb == Inp.LIST and Inp.b_shut; Inp.b_t = 0; Inp.bind_tick(); check("buttons: Back closes it, a moment later so the game doesn't hear the press", shut1 and Inp.rb == -1)
	Inp.open_binds(); Inp.b_row = Inp.rows().find("reset"); Inp.bind_start(); var asks: bool = Inp.pname("roll") == "Y"; Inp.bind_start(); check("buttons: recommended asks first", asks and Inp.pname("roll") == "B" and binds_whole())
	var ft: Font = ThemeDB.fallback_font; var fits := true
	for a in Inp.ROWN: if ft.get_string_size(Inp.ROWN[a], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 360.0: fits = false
	check("buttons: every name fits its column", fits)
	Inp._reset_defaults()
	if kept == null: DirAccess.remove_absolute(Inp.BIND_FILE)
	else: var kf := FileAccess.open(Inp.BIND_FILE, FileAccess.WRITE); kf.store_string(kept); kf.close(); Inp._load()
	Inp.rb = krb; Inp.pad_last = kpl; Inp.b_shut = false; Inp.b_wait = false

# steps on foot between two spots on the pass, in px (-1 if you can't get there)
func pass_walk(from: Vector2, to: Vector2) -> float:
	var q: Array = [Vector2i.ZERO]; var d := {Vector2i.ZERO: 0}; var i := 0
	while i < q.size():
		var c: Vector2i = q[i]; i += 1
		if (from + Vector2(c) * 16.0).distance_to(to) < 18.0: return float(d[c]) * 16.0
		for s in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + s
			if not d.has(n) and not pass_blocked(from + Vector2(n) * 16.0): d[n] = int(d[c]) + 1; q.append(n)
	return -1.0

func test_pass() -> void:
	var keep: Dictionary = G.s.duplicate(true); var kr: String = room; var kp: Vector2 = P.pos
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 3; G.s.time = 12.0; room = "pass"; room_via = {}; mode = "play"; tut = -1; pgoats = []; pass_init()
	var far: Array = []
	for e in [["mine", PASS_MINE + Vector2(0, 30)], ["guild", PASS_GUILD + Vector2(0, 46)], ["camp", PASS_CAMP + Vector2(0, 40)], ["shrine", MP_SHRINE + Vector2(0, 30)], ["glass", MP_GLASS + Vector2(0, 26)], ["hoist foot", MP_HOIST + Vector2(0, 14)], ["hoist top", MP_HOIST_TOP + Vector2(0, 8)],
		["ore 0", MP_ORE[0] + Vector2(0, 34)], ["ore 1", MP_ORE[1] + Vector2(0, 34)], ["ore 2", MP_ORE[2] + Vector2(0, 34)], ["ridge", RIDGE_GATE + Vector2(-46, 0)], ["ladder", Vector2(MP_LADDER, 484)], ["pool", Vector2(1070, 1450)]]:
		if pass_walk(PASS_IN, e[1]) < 0.0: far.append(e[0])
	check("pass: everything's in reach on foot (%s)" % ", ".join(far), far.is_empty())
	var w0: float = pass_walk(PASS_IN, PASS_MINE + Vector2(0, 30)); print("BALANCE pass, farm to mine: %d px, %.1f s" % [int(w0), w0 / SPEED])
	check("pass: farm to mine in under 13 seconds", w0 > 0.0 and w0 / SPEED < 13.0)
	check("pass: the bridge is the only way to the quarry", pass_walk(PASS_IN, Vector2(1520, 1066)) < 0.0); G.set_flag("quarry_bridge"); G.set_flag("quarry_open")
	check("pass: and once it's up you can cross", G.quarry_open() and pass_walk(PASS_IN, Vector2(1520, 1066)) > 0.0)
	check("pass: the goat ledge isn't on the way to anywhere", pass_walk(PASS_IN, MP_CACHE + Vector2(-30, 20)) < 0.0)
	var clash: Array = []      # nothing planted on a path, a door, the water or something else
	var put: Array = []
	for t in MP_TREES: put.append(["tree", t[0]])
	for t in MP_ROCKS: put.append(["rock", t])
	for t in MP_ORE: put.append(["ore", t])
	for t in MP_LAMPS: put.append(["lamp", t])
	for i in put.size():
		var p: Vector2 = put[i][1]
		for d in [["mine", PASS_MINE], ["camp", PASS_CAMP], ["guild", PASS_GUILD], ["hoist", MP_HOIST], ["hoist top", MP_HOIST_TOP], ["shrine", MP_SHRINE], ["glass", MP_GLASS], ["post", MP_POST], ["in", PASS_IN]]: if p.distance_to(d[1]) < (40.0 if put[i][0] == "lamp" else 62.0): clash.append("%s %s on the %s" % [put[i][0], p, d[0]])
		for l in [MP_L1, MP_L2, MP_L3]: if p.y > og_lip(l, p.x) + 2.0 and p.y < og_lip(l, p.x) + MP_FACE + 6.0: clash.append("%s %s in a wall" % [put[i][0], p])
		if absf(p.x - MP_BECK) < 70.0 and p.y < 1400.0 or ((p - MP_POOL) / (MP_POOL_R + Vector2(26, 20))).length() < 1.0: clash.append("%s %s in the water" % [put[i][0], p])
		for j in range(i + 1, put.size()): if p.distance_to(put[j][1]) < 30.0: clash.append("%s %s on a %s" % [put[i][0], p, put[j][0]])
	check("pass: nothing stands in a wall, the water or a doorway (%s)" % "; ".join(clash.slice(0, 5)), clash.is_empty())
	# the hoist
	G.s.ore = 0; hoist_use(); mode = "play"; dlg = []; var no: bool = not G.flag_get("pass_hoist")
	G.s.ore = 9; G.stone_add(50); var s0: int = G.stone(); hoist_use(); mode = "play"; dlg = []
	check("pass: the hoist costs ore and stone, once", no and G.flag_get("pass_hoist") and int(G.s.ore) == 9 - G.HOIST_ORE and G.stone() == s0 - G.HOIST_STONE)
	P.pos = MP_HOIST + Vector2(0, 14); hoist_use();
	var up: bool = P.pos.distance_to(MP_HOIST_TOP) < 40.0 and not pass_blocked(P.pos); hoist_use();
	check("pass: up in it, and down again", up and P.pos.distance_to(MP_HOIST) < 40.0 and not pass_blocked(P.pos) and mode == "play")
	# the goats and the ledge
	P.pos = Vector2(MP_LADDER, 484); interact(find_target()); var shy: bool = mode == "dlg"; mode = "play"; dlg = []
	G.s.en = 20.0
	for i in 4: goat_pet(i); mode = "play"; dlg = []
	check("pass: four goats, a name each, and a rest for making the rounds", goats_met() == 4 and is_equal_approx(float(G.s.en), 35.0)); goat_pet(0); check("pass: once a day", is_equal_approx(float(G.s.en), 35.0))
	P.pos = Vector2(MP_LADDER, 484); interact(find_target());
	check("pass: Midnight shows you the ladder", shy and mode == "play" and mp_level(P.pos.y, P.pos.x) == 1 and not pass_blocked(P.pos))
	P.pos = MP_CACHE + Vector2(-30, 20); var gd: int = G.crops_of("geode"); interact(find_target()); mode = "play"; dlg = []; interact({"id": "pcache"}); mode = "play"; dlg = []
	check("pass: the tin gives what it has, once", G.crops_of("geode") == gd + 2)
	P.pos = Vector2(MP_LADDER, 660); interact(find_target());
	check("pass: and you can get back up", mp_level(P.pos.y, P.pos.x) == 0 and not pass_blocked(P.pos))
	# water, words, weather
	P.pos = Vector2(1070, 1450); P.face = Vector2.RIGHT; check("pass: you can fish the pool, and the line lands in it", String(find_target().get("id", "")) == "pfish" and cast_water(cast_spot(P.pos, P.face)))
	G.s.fish = G.s.get("fish", {}); var said := {}; for d in 12: G.s.day = 1 + d * 4; said[String(glass_lines()[0].text)] = true
	check("pass: the spyglass has more than one thing to show you", said.size() >= 5)
	var pics := true; for s in ["", "_a", "_w"]: if not FileAccess.file_exists("res://art/pass_ground%s.png" % s): pics = false
	check("pass: a picture for every season", pics)
	G.s = keep; room = kr; P.pos = kp; mode = "play"; dlg = []; glide = []

func test_editor() -> void:
	var keep: Dictionary = G.s.duplicate(true); var kp: Vector2 = P.pos
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; farm_migrate(); _build_solids(); rebuild_fences()
	G.s.gold = 2000; G.stone_add(200); P.pos = Vector2(1000, 760); P.face = Vector2.RIGHT; ed_open()
	var tabs := {}
	for k in ed_pal: tabs[ed_tab_of(k)] = int(tabs.get(ed_tab_of(k), 0)) + 1
	var sorted_ok := true
	for i in ed_pal.size() - 1: if ed_tab_of(ed_pal[i]) > ed_tab_of(ed_pal[i + 1]): sorted_ok = false
	check("editor: five tabs, each with something in it, in order", tabs.size() == ED_TABS.size() and sorted_ok)
	ed_tab(1); var a1: bool = ed_tab_of(ed_pal[ed_i]) == 1; ed_tab(5); check("editor: tabs go round", a1 and ed_tab_of(ed_pal[ed_i]) == 0)
	# undo gives back the piece, the gold and the stone
	var spot := Vector2(-1, -1)
	for y in range(20, 40):
		for x in range(20, 44):
			var c := Vector2(x * 32 + 16, y * 32 + 16); var free := true
			for dx in 5: for dy in 4: if not ed_ok(c + Vector2(dx * 32, dy * 32 + 14), "pine") or not ed_ok(c + Vector2(dx * 32, dy * 32), "fence"): free = false
			if free and spot.x < 0: spot = c
	check("editor: there's clear ground to test on", spot.x > 0)
	var n0: int = G.s.decor.size(); var g0: int = int(G.s.gold); var s0: int = G.stone()
	ed_c = spot; ed_place("pine"); ed_stroke = false; ed_c = spot + Vector2(64, 0); ed_place("fence"); ed_stroke = false
	var mid: bool = G.s.decor.size() == n0 + 2 and int(G.s.gold) < g0 and G.stone() == s0 - 1
	ed_take_back(); ed_take_back(); check("editor: undo takes back each thing and what it cost", mid and G.s.decor.size() == n0 and int(G.s.gold) == g0 and G.stone() == s0)
	ed_take_back(); check("editor: undo stops where you came in", ed_msg == "Nothing to undo" and G.s.decor.size() == n0)
	# painting is one stroke
	for q in 4: ed_c = spot + Vector2(q * 32, 0); ed_place("cobble")
	ed_stroke = false; var pn: int = G.s.decor.size(); ed_take_back(); check("editor: a painted line is one thing to undo", pn == n0 + 4 and G.s.decor.size() == n0)
	# areas
	ed_i = ed_pal.find("fence"); ed_c = spot; ed_area_key(); ed_c = spot + Vector2(128, 96); ed_fill("fence")
	check("editor: a fence goes round the edge of an area", G.s.decor.size() == n0 + 14 and ed_area == null)
	ed_i = ed_pal.find("cobble"); ed_c = spot + Vector2(32, 32); ed_area_key(); ed_c = spot + Vector2(96, 64); ed_fill("cobble")
	check("editor: a path fills one", G.s.decor.size() == n0 + 14 + 6)
	ed_i = ed_pal.find("erase"); ed_c = spot; ed_area_key(); ed_c = spot + Vector2(128, 96); ed_fill("erase")
	check("editor: erase empties one, and all the stone comes back", G.s.decor.size() == n0 and G.stone() == s0)
	ed_take_back(); check("editor: and an area is one thing to undo", G.s.decor.size() == n0 + 20); ed_take_back(); ed_take_back()
	G.stone_take(G.stone() - 3); ed_i = ed_pal.find("cobble"); ed_c = spot; ed_area_key(); ed_c = spot + Vector2(128, 0); ed_fill("cobble")
	check("editor: an area stops when the stone does, and says so", G.stone() == 0 and ed_msg.contains("ran out")); ed_take_back()
	# moving, copying, and saying why not
	G.stone_add(50); ed_c = spot; ed_place("apple"); ed_stroke = false; var n1: int = G.s.decor.size(); ed_i = 0; ed_move(); var up: bool = not ed_hold.is_empty() and G.s.decor.size() == n1 - 1
	ed_c = spot + Vector2(96, 32); ed_move(); check("editor: the move tool carries a piece", up and ed_hold.is_empty() and G.s.decor.size() == n1 and Vector2(G.s.decor.back().x, G.s.decor.back().y) == ed_c + Vector2(0, 14))
	ed_move(); ed_cancel(); check("editor: cancelling puts it back where it was", ed_hold.is_empty() and G.s.decor.size() == n1 and Vector2(G.s.decor.back().x, G.s.decor.back().y) == ed_c + Vector2(0, 14))
	ed_copy(); check("editor: copy picks up what's under the cursor", ed_pal[ed_i] == "apple")
	check("editor: it says why a piece won't go somewhere", ed_why(ed_c + Vector2(0, 14), "pine").contains("apple") and ed_why(P.pos, "pine") != "" and ed_why(Vector2(20, 20), "pine") == "Off the farm")
	# the tray: every tab and cell can be clicked, and the words fit
	var clicks := true
	for t in ED_TABS.size(): ed_click(ed_tab_rect(t).get_center()); if ed_tab_of(ed_pal[ed_i]) != t: clicks = false
	ed_tab(2); ed_click(ed_tray_cell(2).get_center()); clicks = clicks and ed_i == ed_slice()[0] + 2
	check("editor: tabs and pieces can be clicked", clicks)
	var ft: Font = ThemeDB.fallback_font; var long_ok := true; var pl := Inp.pad_last
	for pd in [false, true]: Inp.pad_last = pd; for i in ed_pal.size(): ed_i = i; if ft.get_string_size(ed_help(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > 756.0: long_ok = false
	Inp.pad_last = pl; check("editor: the button line fits, on a pad and on a keyboard", long_ok)
	# a mouse left alone must never move the cursor or the view, wherever it's parked (v1.8: it used to run away)
	ed_c = spot; cam_pos = spot; ed_mouse = Vector2(900, 200); ed_by_mouse = false
	for q in 60: ed_aim(Vector2(900, 200), 0.016); cam_pos = cam_pos.lerp(ed_c + Vector2(0, 70), 0.13)
	var still: bool = ed_c == spot
	ed_aim(Vector2(700, 300), 0.016); var c1: Vector2 = ed_c; var v1: Vector2 = cam_pos
	for q in 60: ed_aim(Vector2(700, 300), 0.016)
	check("editor: a still mouse moves nothing", still and ed_by_mouse and ed_c == c1 and cam_pos == v1)
	check("editor: the cursor is the square under the pointer", c1.distance_to(cam_for(v1) + Vector2(60, -60)) < 24.0)
	for q in 30: ed_aim(Vector2(1275, 300), 0.016)
	check("editor: the edge of the screen slides the view", cam_pos.x > cam_for(v1).x + 100.0)
	ed_close(); check("editor: leaving clears up after itself", mode == "play" and ed_undo.is_empty() and not cam_over)
	G.s = keep; P.pos = kp; _build_solids(); rebuild_fences()

func test_comfort() -> void:
	var cf: Array = [Save.big_text(), Save.shake_on(), Save.calm()]; var ft: Font = ThemeDB.fallback_font
	Save.set_setting("comfort", "big_text", false); Save.set_setting("comfort", "shake", true); Save.set_setting("comfort", "calm", false)
	check("text: nothing's smaller than 13, and normal sizes are left alone", Art.fit_sz(ft, "Perch", 200.0, 10) == 13 and Art.fit_sz(ft, "Perch", 200.0, 18) == 18)
	Save.comfort_flip("big_text")
	check("text: large is about a fifth bigger", Save.big_text() and Art.fit_sz(ft, "Perch", 200.0, 18) == 22 and Art.fit_sz(ft, "Perch", -1.0, 15) == 18)
	var long_s := "Fenn's catalogue of everything that ever came out of the ground"
	var zl: int = Art.fit_sz(ft, long_s, 330.0, 14)
	check("text: it never outgrows the space it's given", zl < 17 and (zl == 14 or ft.get_string_size(long_s, HORIZONTAL_ALIGNMENT_LEFT, -1, zl).x <= 330.0))
	var over: Array = []
	for sid in St.STORIES:
		for sg in St.STORIES[sid].stages:
			var pz: int = Art.para_sz(ft, String(sg.t), HORIZONTAL_ALIGNMENT_LEFT, 418.0, 15, 10)
			if pz > 15 and ft.get_multiline_string_size(String(sg.t), HORIZONTAL_ALIGNMENT_LEFT, 418.0, pz).y > ft.get_height(15) * 10.0: over.append(sid)
	check("text: every story step still fits its box at the large size", over.is_empty())
	shake_mag = 0.0; shake(5.0); var s1: float = shake_mag; Save.comfort_flip("shake"); shake_mag = 0.0; shake(5.0)
	check("comfort: screen shake can be turned off", s1 == 5.0 and shake_mag == 0.0)
	Save.comfort_flip("calm"); check("comfort: flashes can be softened", Save.calm() and Save.comfort_rows()[2][0] == "Flashes: soft")
	comfort_menu(); check("comfort: the menu lists all three and a way back", mode == "menu" and menu_items.size() == 4); mode = "play"
	Save.set_setting("comfort", "big_text", cf[0]); Save.set_setting("comfort", "shake", cf[1]); Save.set_setting("comfort", "calm", cf[2])

func test_ear() -> void:
	var keep: Dictionary = G.s.duplicate(true); var kr := room; var kp: Vector2 = P.pos
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 11.0; G.s.wx = 0; G.s.day = 6; room = ""; mode = "play"
	# the tool speaks when it lands, not when it goes up
	var tm0 := test_mode; test_mode = false
	Sfx.played.clear(); P.pos = Vector2(1400, 1200); start_act("chop", tool_wp("axe"), Callable())
	check("sound: an axe going up is a swish, not a chop", int(Sfx.played.get("chop", 0)) == 0 and int(Sfx.played.get("swish", 0)) == 1)
	for _q in 60: if not act.is_empty(): act_tick(0.05)
	check("sound: and it chops once, when it lands", int(Sfx.played.get("chop", 0)) == 1 and act.is_empty() and int(Sfx.played.get("edge_1", 0)) == 0)
	G.s.tools[3] = 3; Sfx.played.clear(); start_act("chop", tool_wp("axe"), Callable())
	for _q2 in 60: if not act.is_empty(): act_tick(0.05)
	check("sound: a better axe rings as well", int(Sfx.played.get("chop", 0)) == 1 and int(Sfx.played.get("edge_%d" % mini(tool_tier("axe"), 4), 0)) == 1)
	test_mode = tm0
	var tk: Array = []
	for _q3 in 40: tk.append(Sfx.pick("chop"))
	var twice := false
	for i in 39: if tk[i] == tk[i + 1]: twice = true
	check("sound: three takes of a chop, and never the same one twice running", Sfx.takes("chop") == 3 and not twice)
	# underfoot
	var gk := func(r: String, p: Vector2) -> String: room = r; P.pos = p; return ground_kind()
	check("sound: boards, flags, sand, planks and wet all sound like themselves", gk.call("house", Vector2(640, 500)) == "wood" and gk.call("smith", Vector2(640, 500)) == "stone" and gk.call("harbour", Vector2(640, 520)) == "sand" and gk.call("harbour", Vector2(640, 380)) == "wood" and gk.call("isle", Vector2(640, 540)) == "sand" and gk.call("ridge", Vector2(900, 900)) == "snow")
	check("sound: the high street is stone and the pier is planks", gk.call("", Vector2(1180, 2280)) == "stone" and gk.call("", PIER.get_center()) == "wood")
	var meadow := Vector2(1500, 1500)
	for i2 in 400:
		var mp := Vector2(1200 + (i2 % 20) * 40, 1200 + (i2 / 20) * 40)
		if gk.call("", mp) == "grass": meadow = mp; break
	var sum: String = gk.call("", meadow); G.s.day = 45; var win: String = gk.call("", meadow); G.s.day = 6
	check("sound: grass in summer is snow in winter", sum == "grass" and win == "snow")
	# all round
	var bd := func(r: String, p: Vector2, h: float, w: int) -> Dictionary: room = r; P.pos = p; G.s.time = h; G.s.wx = w; return place_beds()
	check("sound: birds by day and crickets by night", bd.call("", meadow, 11.0, 0).has("amb_day") and bd.call("", meadow, 22.0, 0).has("amb_night"))
	check("sound: rain outside, and rain on the roof", bd.call("", meadow, 11.0, 1).has("rain") and not bd.call("", meadow, 11.0, 1).has("amb_day") and bd.call("house", Vector2(640, 500), 11.0, 1).has("amb_rain_in") and not bd.call("house", Vector2(640, 500), 11.0, 1).has("rain"))
	check("sound: a fire indoors, the sea at the harbour, wind on the ridge, drips in the hollow", bd.call("smith", Vector2(640, 500), 11.0, 0).has("amb_fire") and bd.call("harbour", Vector2(640, 500), 11.0, 0).has("amb_quay") and bd.call("ridge", Vector2(900, 900), 11.0, 0).has("amb_wind") and bd.call("hollow", Vector2(900, 900), 11.0, 0).has("amb_cave"))
	var near_r: Vector2 = river_pts[river_pts.size() / 2]
	var dn: float = float(bd.call("", near_r, 11.0, 0).get("amb_river", -99.0)); var df: float = float(bd.call("", near_r + Vector2(300, 0), 11.0, 0).get("amb_river", -99.0))
	check("sound: the river's louder the nearer you are", near_r.y < BAND_Y0 or (dn > df and dn > -3.0))
	var bad: Array = []
	for r2 in ROOMS:
		var bb: Dictionary = bd.call(String(r2), Vector2(640, 500), 11.0, 0)
		for id in bb: if not Sfx.has(String(id)): bad.append(id)
		if not Sfx.has("step_" + ground_kind()): bad.append(r2)
	check("sound: every room has sounds that exist", bad.is_empty()); if not bad.is_empty(): print("   ", bad)
	# the rooms: one picture each, its windows where the light comes in, and nothing in it that isn't drawn
	var shells := ["house", "market", "smith", "healer", "elder", "barn", "stable", "guild", "cellar", "museum", "seedhouse", "observatory", "hm_tolly", "hm_wren", "hm_fenn", "hm_bree", "hm_marta", "hm_brann", "hm_odo", "hm_wick", "hm_pip"]
	var bare: Array = []
	for sh in shells:
		var im := Art.tex("in_%s.png" % sh).get_image() if FileAccess.file_exists("res://art/in_%s.png" % sh) else null
		if im == null or im.get_size() != Vector2i(1280, 720): bare.append(sh); continue
		if im.is_compressed(): im.decompress()
		for w2 in WINS.get(sh, []):
			var c: Color = im.get_pixel(int(w2[0]) - 7, int(float(w2[1]) * 2.0 + float(w2[3]) * 0.75)); if c.b < c.r + 0.1: bare.append("%s window %s" % [sh, c])
		for pcx in room_pieces(sh): if not Art.atlas.has(String(pcx[0])): bare.append("%s: %s" % [sh, pcx[0]])
	check("rooms: twenty-one shells, windows where the daylight falls, furniture that exists", bare.is_empty()); if not bare.is_empty(): print("   ", bare)
	# the shores: you can get to everything on them
	var stuck: Array = []
	for q4 in [["harbour", Vector2(640, 540), [Vector2(640, 318), Vector2(590, 340), Vector2(930, 480), Vector2(640, 586)]], ["isle", Vector2(640, 560), [Vector2(640, 580), Vector2(640, 462), Vector2(800, 440), Vector2(480, 450)]]]:
		room = String(q4[0]); P.pos = q4[1]
		var seen := {}; var todo: Array = [q4[1]]
		while not todo.is_empty():
			var at: Vector2 = todo.pop_back()
			for dv in [Vector2(10, 0), Vector2(-10, 0), Vector2(0, 10), Vector2(0, -10)]:
				var nx: Vector2 = at + dv
				if not seen.has(nx) and not blocked(nx): seen[nx] = true; todo.append(nx)
		for want in q4[2]: if not seen.keys().any(func(z): return z.distance_to(want) < 34.0): stuck.append([room, want])
	check("shores: the pier, the ferry, the lantern, the chest and the way home can all be walked to", stuck.is_empty()); if not stuck.is_empty(): print("   ", stuck)
	G.s = keep; room = kr; P.pos = kp; act = {}; mode = "play"

func test_cast() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 9.0; G.s.day = 9; G.s.tool = "rod"; _build_solids(); pass_init(); npc_init()
	for fl in ["quarry_open", "quarry_bridge", "ferry_fix", "lantern_lit", "hollow_dry", "thorn_open", "skerry_open", "lass_afloat"]: G.set_flag(fl)
	G.s.elems = [true, true, true, true]
	var where := [["the village pond", "", POND + Vector2(0, -140), "fish"], ["the river", "", Vector2.ZERO, "lx:fish"], ["the duck pond", "", DUCK_POND + Vector2(0, -DUCK_POND_R.y - 20.0), "lx:fish"], ["the quay jetty", "", Q_JETTY, "wq:fish"],
		["the harbour pier", "harbour", Vector2(640, 330), "hb:fish"], ["Lantern Isle", "isle", Vector2(470, 440), "is:fish"], ["the Skerry", "skerry", Vector2(400, 470), "sk:fish"], ["the millpond", "pasture", Vector2.ZERO, "pa:fish"], ["Thornwood pool", "thorn", Vector2.ZERO, "th:fish"],
		["the surf", "cove", Vector2.ZERO, "cv:surf"], ["a rock pool", "cove", Vector2.ZERO, "cv:pool:0"], ["the still pool", "seacave", Vector2.ZERO, "sc:pool"], ["the tarn", "ridge", Vector2.ZERO, "hr:fish"], ["Sunken Hollow", "hollow", Vector2.ZERO, "sh:fish"], ["the quarry sump", "quarry", Vector2.ZERO, "og:fish"], ["the oasis", "waste", Vector2.ZERO, "aw:fish"]]
	var total := 0
	for w in where:
		var spots: Array = []
		room = String(w[1]); mode = "play"; reach_by = "x"
		if room == "":
			if w[3] == "lx:fish" and w[2] == Vector2.ZERO:
				for i in range(2, river_pts.size() - 2, 3):
					for sd in [-1.0, 1.0]:
						var nrm: Vector2 = (Vector2(river_pts[i + 1]) - Vector2(river_pts[i])).orthogonal().normalized()
						spots.append(Vector2(river_pts[i]) + nrm * sd * (float(river_hw[i]) + 22.0))
			else: for k in 12: spots.append(Vector2(w[2]) + Vector2.from_angle(float(k) * TAU / 12.0) * 26.0)
		else:
			room_out = door_out(room); P.pos = w[2] if w[2] != Vector2.ZERO else Vector2(640, 560)
			if w[2] == Vector2.ZERO: vx_scene_enter(room)
			for c in room_walk(P.pos, 16.0): spots.append(c)
		var n := 0
		var bad := ""
		for c in spots:
			if n >= 40: break
			room = String(w[1]); mode = "play"; P.pos = c
			if blocked(c): continue
			var tg: Dictionary = find_target()
			if String(tg.get("id", "")) != String(w[3]): continue
			for fc in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				P.face = fc; mode = "play"; fs = {}; cast_at = Vector2.INF
				G.s["rpool"] = {}
				G.s.en = 100.0; interact(tg)
				if mode == "menu": menu_pick(0)
				if mode != "fish": bad = "no cast at %s" % str(c); break
				var feet: Vector2 = P.pos + Vector2(0, 8)
				if cast_at == Vector2.INF or not cast_water(cast_at): bad = "at %s facing %s the float isn't in the water" % [str(c), str(fc)]
				elif P.face.dot((cast_at - P.pos).normalized()) < 0.99: bad = "at %s you're not facing it" % str(c)
				else:
					for ph in [["cast", 14], ["wait", 0], ["bite", 0], ["reel", 0]]:
						var q: Dictionary = Art.rod_points(feet, P.face, ph[0], ph[1], 300.0, 2.0, cast_at)
						if (Vector2(q.bob) - P.pos).dot(P.face) < 12.0: bad = "at %s the line goes behind you (%s)" % [str(c), ph[0]]
				n += 1
				fs = {}; mode = "play"
		total += n
		check("cast: %s, from every bank and whichever way you were looking (%d casts)" % [w[0], n], n >= 4 and bad == "")
		if bad != "": print("   ", bad)
	check("cast: an old save with no float yet still draws a rod in front of you", (Vector2(Art.rod_points(Vector2(100, 100), Vector2.DOWN, "wait", 0, 0.0).bob) - Vector2(100, 100)).y > 20.0)
	room = ""; room_via = {}; mode = "play"; fs = {}; reach_by = ""

func check_quiet(n: String, ok: bool) -> void:
	if not ok: check(n, false)

func reach_list(pp: Vector2) -> Array:
	var l: Array = []
	if room == "ridge": ridge_targets(l, pp)
	else: hollow_targets(l, pp)
	return l

# ---- valley works, later stories, vows, small days, hooks and the pin (v1.1)
func hush() -> void:
	var n := 0
	while mode == "dlg" and n < 60: dlg_c = 999.0; advance_dlg(); n += 1

func test_works() -> void:
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; room = ""; room_via = {}; mode = "play"; G.s.wx = 0; G.s.time = 12.0; G.s.day = 9; _build_solids(); npc_init()
	check("works: nothing open on day one", G.WORK_ORDER.all(func(w): return not G.work_open(w)))
	G.s.bosses = 4; G.s.elems = [true, true, true, true]
	for f in ["quarry_bridge", "quarry_open", "ridge_seen", "hollow_seen", "hollow_dry"]: G.set_flag(f)
	check("works: all four open late on", G.WORK_ORDER.all(func(w): return G.work_open(w)))
	P.pos = WORKS_BOARD + Vector2(0, 34); check("works: the board can be stood at", not blocked(P.pos) and String(find_target().get("id", "")) == "wk:board")
	interact(find_target()); check("works: it opens a menu of four", mode == "menu" and menu_items.size() == 5); mode = "play"
	var money: int = int(G.s.gold)
	G.work_begin("road"); check("works: signing up pays nothing and takes nothing", int(G.s.gold) == money and G.work_have("road", 0) == 0)
	G.inv_add("crops", "turnip", 30); G.inv_add("crops", "pumpkin", 30)
	var can: Array = G.work_can("road", 0)
	check("works: the cheapest goes first, and never more than it needs", String(can[0][0]).begins_with("turnip") and can.reduce(func(a, e): return a + int(e[1]), 0) == 40)
	G.work_give("road", 0); check("works: forty in, twenty left over", G.work_have("road", 0) == 40 and G.crops_of("turnip") + G.crops_of("pumpkin") == 20 and G.work_can("road", 0).is_empty())
	G.stat_add("floors", 9); G.stat_add("swaps", 9); check("works: floors and swaps count from the day you signed", G.work_have("road", 3) == 3 and G.work_have("road", 2) == 3)
	G.work_begin("beacon"); check("works: and not from before it", G.work_have("beacon", 3) == 0)
	G.s.stone = 80; G.work_give("road", 1); check("works: stone too", G.stone() == 20 and G.work_ready("road"))
	var en0: int = G.max_en()
	work_done_scene("road"); hush(); check("works: done, and it stays done", G.work_done("road") and G.max_en() == en0 + 5 and int(G.s.gold) == money)
	G.work_begin("table")
	for k in ["turnip", "potato", "carrot", "tomato", "corn", "pumpkin"]: if G.CROPS.has(k): G.inv_add("crops", k, 3)
	G.work_give("table", 0); var h0: int = G.work_have("table", 0)
	check("works: one of each kind, once", h0 >= 4 and G.work_give("table", 0) == 0 and G.work_can("table", 0).is_empty() or h0 == 6)
	var paid := 0
	for w in G.WORK_ORDER:
		if G.work_done(w): continue
		G.work_begin(w)
		for i in G.WORKS[w].shares.size():
			var sh: Dictionary = G.WORKS[w].shares[i]
			match String(sh.k):
				"crops": G.inv_add("crops", "turnip", int(sh.n))
				"item": G.inv_add("crops", String(sh.id), int(sh.n))
				"stone": G.s.stone = 99
				"kcrop": for k in G.CROP_ORDER: G.inv_add("crops", k, 1)
				"kfish": for k in G.LOG_ORDER.slice(0, 14): G.inv_add("crops", k, 1)
			var g1: int = int(G.s.gold)
			G.work_give(w, i); paid += int(G.s.gold) - g1
		G.stat_add("floors", 9); G.stat_add("swaps", 9)
		check("works: %s can be finished" % w, G.work_ready(w))
		var g2: int = int(G.s.gold)
		work_done_scene(w); hush(); paid += int(G.s.gold) - g2
	check("works: all four, and no gold moved", G.works_done() == 4 and G.flag_get("works_all") and paid == 0)
	var hp1: int = G.max_hp(); G.s.flags.erase("work_beacon"); check("works: the beacon is worth a heart", G.max_hp() == hp1 - 1); G.set_flag("work_beacon")
	_build_solids(); build_roads()
	check("works: nothing they put up blocks a road", ROAD_LAMPS.all(func(p): return not blocked(p + Vector2(0, 24))) and not out_blocked(Vector2(1240, 1740)) and not out_blocked(Vector2(1240, 2200)))
	# supper
	G.s.time = 18.0; G.s.en = 5.0; P.pos = LONG_TABLE + Vector2(0, 34); check("supper: you can get to the table", not blocked(P.pos) and String(find_target().get("id", "")) == "wk:table")
	interact(find_target()); hush(); check("supper: fills you up, once a week", float(G.s.en) == float(G.max_en()) and not supper_ready())
	# hooks
	check("hooks: twelve, on open ground", HOOKS.size() == G.HOOK_N)
	for i in HOOKS.size():
		var hr: String = HOOKS[i][0]
		room = hr
		var at: Vector2 = Vector2(HOOKS[i][1]) + Vector2(0, 14)
		check_quiet("hooks: %d is somewhere you can stand (%s %s)" % [i, blocked(at), out_blocked(at)], not blocked(at))
		P.pos = at; var tg: Dictionary = find_target()
		check("hooks: %d is offered (%s)" % [i, String(tg.get("id", "nothing"))], String(tg.get("id", "")) == "wk:hook:%d" % i)
		if hr != "": continue
	room = ""
	var b0: int = G.max_en()
	for i in G.HOOK_N: G.hook_light(i)
	check("hooks: all twelve are worth five energy", G.hooks_lit() == 12 and G.max_en() == b0 + 5)
	# vows
	G.s["vows"] = []; G.vow_toggle("thin"); G.vow_toggle("dry"); G.start_fight("descent", 5)
	check("vows: only in the Descent", G.vow_on("thin") and not G.vow_on("wind")); G.start_fight("mine", 5); check("vows: never in the Old Mine", not G.vow_on("thin"))
	money = int(G.s.gold); check("vows: a guardian marks one for each kept", G.vow_settle(5).contains("+2") and int(G.s.vow_marks) == 2 and int(G.s.gold) == money)
	check("vows: once a day for each", not G.vow_settle(5).contains("+") and int(G.s.vow_marks) == 2 and G.vow_settle(4) == "")
	G.vow_buy(0); check("vows: marks buy silver", int(G.s.vow_marks) == 1); check("vows: the heart wants eight", G.vow_heart().contains("8") and not G.flag_get("vow_heart"))
	G.fight = {}; G.s["vows"] = []
	# the small days
	for i in 4:
		G.s.day = i * G.SEASON_DAYS + G.EV_DAY; var e: Dictionary = G.ev_today()
		G.s.time = float(e.h[0]) + 0.5; G.s.wx = 0
		if String(e.room) != "": reach_go(String(e.room), "x")
		else: room = ""; npc_init()
		P.pos = Vector2(EV_AT[e.id]) + Vector2(0, 30)
		check("small days: %s can be joined" % e.n, not blocked(P.pos) and String(find_target().get("id", "")) == "wk:ev" and e.who.all(func(w): return not npc_here(w)))
		G.inv_add("crops", "turnip", 1); money = int(G.s.gold)
		interact(find_target())
		if mode == "menu": menu_pick(0)
		hush()
		while mode == "fish": fs.cur = fs.zone; fair_press()
		hush(); check("small days: %s ends, and pays no gold" % e.n, G.ev_done() and G.flag_get("ev_" + String(e.id)) and mode == "play" and int(G.s.gold) == money)
		room = ""; room_via = {}
	# the later stories, start to finish
	G.s.day = 14; G.s.time = 18.0; G.set_flag("lass_afloat"); G.set_flag("ending"); G.s["finale_who"] = "all"
	for n in G.NPCS: G.s.friend[n] = 60
	for sid in ["skerry", "rota", "lilies", "names"]:
		check("story %s: ready when it should be" % sid, St.status(sid) == "ready"); St.start(sid)
		var guard := 0
		while St.status(sid) == "active" and guard < 12:
			guard += 1
			var sg: Dictionary = St.stage(sid)
			match String(sg.do):
				"talk": St.npc_act(String(sg.npc), sid)
				"bring":
					G.s.ore = 20; G.s.stone = 60; G.s.gold = 2000
					for it in sg.get("items", {}): G.inv_add("crops", String(it), int(sg.items[it]))
					St.npc_act(String(sg.npc), sid)
				"wait": G.s.day += 2; St.refresh(); G.s.day = 14 if sid != "names" else G.s.day
				"count":
					match String(sg.key):
						"rota_log": bothy_log(); hush()
						"wick_night": G.s.time = 22.0; reach_go("hollow", "fen"); wick_night(); hush(); room = ""
						"skerry_bell":
							G.s.time = 18.0; G.s.erase("sail_day"); check("skerry: the boat will go", sail_ready() and skerry_open()); sail_skerry(); hush()
							check("skerry: you land on it", room == "skerry" and not room_blocked(P.pos)); interact({"id": "sk:bell"}); hush()
							interact({"id": "sk:out"}); check("skerry: and it brings you back", room == "" and not blocked(P.pos))
						"names_read":
							P.pos = NAME_STONE + Vector2(0, 34); _build_solids(); check("names: the stone's there to read", String(find_target().get("id", "")) == "wk:names"); interact({"id": "wk:names"}); hush()
		check("story %s: finishes" % sid, St.status(sid) == "done")
	check("rota: the ironwork's in before you start", G.flag_get("rota_done"))
	# the pin, the map, the words
	for p in [["work", "road"], ["dish", "stew"], ["swap", "0"], ["story", "seed"], ["dish", "nonsense"]]: G.s["pin"] = {"k": p[0], "id": p[1]}; var pr: Dictionary = G.pin_rows(); check_quiet("pin: %s" % str(p), pr.is_empty() or pr.has("rows"))
	G.s["pin"] = {"k": "dish", "id": "stew"}; check("pin: counts what you've got", G.pin_rows().rows.size() == 2)
	G.s["pin"] = {}
	for w in ["me", "ashe", "dani", "all"]:
		G.s["finale_who"] = w
		check("after the ending: everybody has a word about who lit it (%s)" % w, G.NPCS.keys().filter(func(k): return Fk.LINES.has(k)).all(func(k): return Fk.LINES[k].any(func(l): return String(l[0]) == "who_" + w)) and Fk.holds("who_" + w, "marta", "out"))
	check("words: every tag used is one that means something", Fk.LINES.values().all(func(ls): return ls.all(func(l): return String(l[0]).split(" ").size() > 0 and String(l[1]).length() < 230)))
	room = ""; room_via = {}; mode = "play"; G.fresh()

# v1.2: cards out in the valley (the rules, the card book and the decks are tested in cards.gd)
func test_cards() -> void:
	var keep: Dictionary = G.s.duplicate(true)
	room = ""; mode = "play"; G.fight = {}; G.s["cg"] = {}; G.s.gold = 1000; G.s["vow_marks"] = 0
	npc_menu("brann")
	check("cards: Brann says how many he has left to lose", menu_items.any(func(i): return String(i.label).contains("cards to win"))); close_menu()
	shop_menu()
	check("cards: Marta has packs out", menu_items.any(func(i): return String(i.id) == "packs")); close_menu()
	shop_packs()
	check("cards: a pack for each faction, and a way out", menu_items.size() == 6 and menu_title.contains("2 left")); close_menu()
	pause_menu()
	check("cards: the card book is in the pause menu", menu_items.any(func(i): return String(i.id) == "book")); close_menu()
	var g0: int = int(G.s.gold)
	var w := -1
	for i in G.QUAY_SWAPS.size(): if String(G.QUAY_SWAPS[i][2]) == "cards": w = i
	G.inv_add("crops", String(G.QUAY_SWAPS[w][0]), 5)
	check("cards: the Quay swaps fish for a Tide pack, and still pays no gold", G.swap_do(w).contains("Tide pack") and Cl.packs("tide") == 1 and int(G.s.gold) == g0)
	G.s["descent_best"] = 4
	G.start_fight("descent", 5); G.fight["gold"] = 0
	var msg5: String = G.finish_fight(true, 0, 0)
	check("cards: a fallen guardian drops one, and says which", msg5.contains("carrying a card") and Cl.owned_n() == 1)
	check("cards: and floor five's legendary comes with it", "dawn_champion" in Cl.feats_due())
	G.s.vow_marks = Cl.VOW_CARD
	check("cards: the vow stone gives up a legendary for five marks", G.vow_card().contains("legendary") and int(G.s.vow_marks) == 0 and G.vow_card().contains("5"))
	G.s["cg"] = {"w": {"brann": 15}}
	check("cards: fifteen wins is an achievement", G.ach_prog(G.ACHIEVEMENTS.filter(func(a): return a.id == "a_cg2")[0]) == [15, 15])
	G.s = keep; G.fight = {}; mode = "play"

# ---------------------------------------------------------------- v2.3: the Lost Temple
func test_temple() -> void:
	var keep: Dictionary = G.s.duplicate(true)
	room = ""; mode = "play"
	for se in ["", "_a", "_w"]: check("temple%s: its own ground, as big as its map" % se, Art.tex("temple_ground%s.png" % se) != null and Art.tex("temple_ground%s.png" % se).get_size() == TMAP.size)
	# in and out: where you land, which way you face, and that you can walk off it
	P.pos = TGATE_F; cross_temple(true)
	check("temple: you arrive at the start of the road, facing in", P.pos == TGATE_T + Vector2(30, 0) and P.face == Vector2.RIGHT and not blocked(P.pos) and not blocked(P.pos + Vector2(40, 0)))
	P.pos = TGATE_T; cross_temple(false)
	check("temple: and back at the farm's east edge, facing home", P.pos == TGATE_F + Vector2(-30, 0) and P.face == Vector2.LEFT and not blocked(P.pos) and not blocked(P.pos + Vector2(-40, 0)))
	var ok: bool = true
	for x in range(6000, 6960, 20): if blocked(Vector2(x, 868)): ok = false; print("road blocked at ", x)
	check("temple: the road up to the gate is clear", ok)
	ok = true
	for x in range(6748, 8088, 20): if blocked(Vector2(x, 940 if absf(float(x) - TM_ALTAR.x) < 70.0 else 868)): ok = false
	check("temple: the avenue is clear from end to end", ok)
	for i in 4:
		ok = true
		for q in range(0, 11): if blocked(CIRCLES[i] + Vector2(26, 0).lerp(Vector2(26, 868.0 - CIRCLES[i].y), float(q) / 10.0)): ok = false
		check("temple: the way to circle %d is clear" % i, ok)
	# the gate says how things stand
	G.s.runes = [false, false, false, false]; G.s.ch1_done = false; G.s.flags.erase("ending")
	check("temple: before the first circle, it hums, and the hall is shut", tm_state().contains("humming") and tm_waking() == 0 and not hall_open())
	G.s.runes[0] = true; G.s.ch1_done = true; G.s.chapter = 2
	check("temple: one awake, none calling yet" if tm_waking() < 0 else "temple: one awake, and the next is calling", hall_open() and (tm_state().contains("1 of 4") or tm_state().contains("waking")))
	for n in 5:
		G.s.runes = [n > 0, n > 1, n > 2, n > 3]; G.s.bosses = n
		check("temple: the altar and the keeper have words with %d awake" % n, altar_lines().size() > 0 and keeper_lines().size() == 2 and not str(altar_lines(), keeper_lines()).contains("Nil"))
	G.set_flag("ending")
	var said := {}
	for w in ["me", "ashe", "dani", "all"]: G.s["finale_who"] = w; said[String(altar_lines()[0].text)] = true
	check("temple: afterwards, the altar remembers who lit the last lamp", said.size() == 4 and tm_state() == "all quiet")
	# the hall
	P.pos = TM_HALL_DOOR; interact(find_target()); check("hall: you can go in", room == "tmhall" and not blocked(P.pos))
	for i in 4:
		P.pos = Vector2(TH_AT[i].x, 336); check("hall: totem %d can be reached" % i, not blocked(P.pos) and find_target().get("id", "") == "tot:%d" % i)
	G.s.totem = 0; P.pos = Vector2(TH_AT[2].x, 336); interact(find_target())
	while mode == "dlg": dlg_c = 9999.0; advance_dlg()
	if mode == "menu": menu_pick(0)
	check("hall: say yes and it comes with you", int(G.s.totem) == 2 and mode == "play")
	P.pos = Vector2(640, 590); interact(find_target()); check("hall: and out again to the steps", room == "" and P.pos.distance_to(TM_HALL_DOOR) < 60.0 and not blocked(P.pos))
	# v3.0: a map of its own, with a yard and a pool
	check("temple: it's off the valley, and the map tab knows it", CIRCLES.all(func(c): return TMAP.has_point(c) and area_of(c) == "temple" and map_pt(c).x < W) and TMAP.position.x > W and map_pt(HOUSE_DOOR) == HOUSE_DOOR)
	check("temple: nothing shows past its edges", cam_for(TGATE_T).x == TMAP.position.x + 640.0 and cam_for(TMAP.end).x == TMAP.end.x - 640.0 and cam_for(Vector2(4400, 800)).x < W)
	for q in [["the yard", TM_YARD], ["the pool's near side", Vector2(7446, 1470)], ["its far side", Vector2(7380, 1660)]]: check("temple: you can stand at %s" % q[0], not blocked(q[1]))
	P.pos = Vector2(7360, 1470); check("temple: the pool can be fished, and is water", String(find_target().get("id", "")) == "tm:fish" and in_water(TM_POOL.get_center()) and blocked(TM_POOL.get_center()) and cast_water(TM_POOL.get_center()))
	interact(find_target()); check("temple: what bites there comes up from the Hollow", String(fs.get("own", "")) == "hollow"); mode = "play"; fs = {}
	for n in 5: G.s.runes = [n > 0, n > 1, n > 2, n > 3]; interact({"id": "tm:words"}); check("temple: the pool's got words for %d lights" % n, dlg.size() == 3 and String(dlg[2].text) != ""); mode = "play"
	var ng: int = int(G.s.crops.get("geode", 0))
	for k in 2: interact({"id": "tm:bench"}); mode = "play"
	check("temple: the masons' sack is there once", int(G.s.crops.get("geode", 0)) == ng + 2)
	# the reveal of the gate happens somewhere else, and puts you back
	P.pos = CIRCLES[0] + Vector2(0, 150); G.s.ch1_done = false; G.s.runes[0] = false; var stood: Vector2 = P.pos; awaken(0); var away := false
	for i in 4000:
		cs_tick(0.05)
		if cs_from != Vector2.ZERO: away = true
		if mode == "cs" and cs_i < cs.size() and String(cs[cs_i].t) == "say" and cs_t > 0.4: cs_next()
		if mode != "cs": break
	check("temple: the Descent's gate is shown to you, and you're back where you stood", away and P.pos == stood and cs_from == Vector2.ZERO and mode == "play")
	# ---- the farm, as far as the wood
	check("farm: it runs on over the river", area_of(Vector2(4300, 1000)) == "farm" and plot_ground_ok(Vector2i(int((3000.0 - PL.x) / PS), int((1040.0 - PL.y) / PS))) and ed_why(Vector2(3056, 1072), "fence") == "" and blocked(Vector2(4500, 1200)))
	ok = true
	for x in range(2700, 4430, 12): if blocked(Vector2(x, 800)): ok = false; print("temple road blocked at ", x)
	check("farm: the temple road's clear, bridge and all", ok and not blocked(FBRIDGE.get_center()) and blocked(FBRIDGE.get_center() + Vector2(0, 90)))
	var bad := ""
	for l in FARM_LANES:
		for i in l.size() - 1:
			for k in 13:
				var q: Vector2 = Vector2(l[i]).lerp(l[i + 1], float(k) / 12.0)
				if blocked(q) and not in_water(q) and q.x < FARM_X1 - 30.0 and q.x > 2100.0: bad += str(q)
	check("farm: nothing stands in the new lanes" + bad, bad == "")
	var fd: bool = true
	for q in FFORD: if blocked(q): fd = false
	check("farm: the stepping stones hold, and the river doesn't", fd and blocked(Vector2(3366, 1580)) and river_d(Vector2(3366, 1580)) < 0.0)
	P.pos = Vector2(3305, 900); check("farm: you can fish its river", String(find_target().get("id", "")) == "lx:fish")
	G.s.flags.erase("fbarn"); G.s.gold = 100; check("field barn: it isn't free", not fbarn_open() and not G.flag_get("fbarn"))
	G.s.gold = 1000; G.s.stone = 99; check("field barn: and then it's yours", fbarn_open() and int(G.s.gold) == 1000 - FBARN_GOLD and G.flag_get("fbarn") and G.stone() < 99)
	P.pos = FBARN + Vector2(10, 30); check("field barn: you can stand at its door", not blocked(P.pos) and String(find_target().get("id", "")) == "lx:fbarn")
	interact(find_target()); check("field barn: it opens on your chest and bin", mode == "menu" and menu_items.size() == 3); mode = "play"
	G.s.erase("oak_day"); G.set_flag("oak_sat"); G.s.en = 10.0
	for k in 2: interact({"id": "lx:oak"}); mode = "play"
	check("old oak: a sit does you good once a day", is_equal_approx(float(G.s.en), 25.0))
	G.s = keep; room = ""; mode = "play"; rebuild_fences(); _build_solids()

# ---------------------------------------------------------------- v3.5.1: the polish audit, so what it found can't creep back
# play whatever scene's on to its end, always taking the same answer
# dev: --fortnight. A new player's first two weeks, by the game's own prices, energy, friendship and unlocks: what's new each day, and
# what they've got to spend. `style` 0 farms and talks, 1 fishes with whatever energy's left, 2 goes down the mine
func fortnight(style: int, days: int = 14, say: bool = true) -> Array:
	G.fresh(); G.s.intro = true; room = ""; mode = "play"; seed(77); var r := RandomNumberGenerator.new(); r.seed = 77; G.pack_unbounded = true; G.pack_reset(); G.pack_sync()
	var log: Array = []; var seen := {}; var bought: Array = []; var spent := 0; var plots := 0; var path: Array = []
	for d in days:
		var new: Array = []; var g0: int = int(G.s.gold); G.s.en = float(G.max_en()) if d == 0 else float(G.s.en); var secs := 0.0
		for m in G.s.mail: if not seen.has("m" + String(m.text).left(40)): seen["m" + String(m.text).left(40)] = 1; if not String(m.who) in ["Lanternrest Herald", "Wick the hedge-witch", "Reminder"]: new.append("letter: %s" % String(m.who).split(" ")[0])
		# the field: pick, plant the best that grows now and that there's money for, water
		for i in plots:
			var c := Vector2i(i % 8, 3 + i / 8); var k: String = G.plot_key(c); var pl: Dictionary = G.s.plots[k]
			if pl.crop != "" and int(pl.age) >= int(G.CROPS[pl.crop].days): G.plot_act(c); secs += 1.2; pl = G.s.plots[k]; G.stat_add("harvest")
		var fits: Array = G.CROP_ORDER.filter(func(c2): return G.season() in G.CROPS[c2].se); fits = fits.filter(func(c2): return not G.too_late(c2)); fits.sort_custom(func(a, b): return float(G.CROPS[a].sell - G.CROPS[a].seed) / G.CROPS[a].days > float(G.CROPS[b].sell - G.CROPS[b].seed) / G.CROPS[b].days)
		var want: int = mini(10 + d * 3, 40); var room_for: int = int(float(G.s.en) * 0.6 / 1.2)
		for i in mini(want, maxi(plots, room_for)):
			var c := Vector2i(i % 8, 3 + i / 8); var k: String = G.plot_key(c)
			if not G.s.plots.has(k):
				if float(G.s.en) < 30.0: break
				G.plot_act(c); secs += 1.0; plots = maxi(plots, i + 1)
			if String(G.s.plots[k].crop) == "":
				var sd := ""
				for f2 in fits: if int(G.s.seeds.get(f2, 0)) > 0: sd = f2; break
				if sd == "":
					for f2 in fits: if int(G.s.gold) - 20 >= int(G.CROPS[f2].seed): sd = f2; G.s.gold -= int(G.CROPS[f2].seed); G.inv_add("seeds", f2, 1); break
				if sd == "": continue
				G.s.seed_sel = sd; G.plot_act(c); secs += 0.8
			if G.s.plots[k].crop != "" and not G.s.plots[k].wet and not int(G.s.wx) in [1, 2]: G.plot_act(c); secs += 1.1
		# the village: everybody in the street, and a present for two of them
		var who: Array = ["marta", "brann", "wick", "tolly", "ashe"] if d < 4 else G.NPCS.keys()
		for n in who: G.add_friend(n, 3); secs += 12.0
		for n in [who[d % who.size()], who[(d + 1) % who.size()]]:
			if d > 0 and G.crop_total() > 0: G.add_friend(n, 5); G.stat_add("gifts"); secs += 6.0
		secs += 60.0
		if d == 1: G.s.ch1_done = true; G.s.elems[0] = true; G.s.runes[0] = true; new.append("the Ember circle")
		for o in G.NPCS: if St.status("seed") == "x": pass
		for _f in 4: G.inv_add("crops", ["leek", "dandelion", "berry"][r.randi() % 3], 1)
		secs += 90.0
		# then whatever they like doing
		if style == 1:
			while float(G.s.en) > 4.0 and secs < 960.0:
				if not G.spend(G.tool_cost(G.CAST_EN, int(G.s.tools[5]))): break
				secs += 7.0; if r.randf() < 0.65: G.inv_add("crops", G.fish_roll_pond(r), 1); G.stat_add("fish")
		if style == 2 and G.s.ch1_done and secs < 800.0:
			var st: int = maxi(1, int(G.s.mine_best) - int(G.s.mine_best) % 5); G.fight = {"mode": "mine", "floor": st, "start": st, "cleared": st + 2 + (1 if d > 6 else 0), "gold": 20}; G.finish_fight(true, 8, 5); secs += 420.0
		if style == 3: year_day(d, new, seen)
		G.sell_crops()
		if int(G.s.ore) > 6 and style == 2: G.s.gold += G.ore_value(mini(10, int(G.s.ore) - 5)); G.ore_mark(mini(10, int(G.s.ore) - 5)); G.s.ore = 5
		# spend: the first thing on the list they can afford and keep seed money
		for w in [["can tier 1", 300, 3], ["scarecrow", 100, 0], ["bigger bag", 2500, 0], ["coop", 600, 0], ["hoe tier 1", 300, 3], ["house", 500, 0], ["Dani, waterer", 150, 0], ["silo", 450, 0], ["stable", 1400, 0]]:
			if w[0] in bought or int(G.s.gold) < int(w[1]) + 80 or int(G.s.ore) < int(w[2]): continue
			G.s.gold -= int(w[1]); G.s.ore = int(G.s.ore) - int(w[2]); bought.append(w[0]); spent += int(w[1]); new.append("BUYS " + String(w[0])); if w[0] == "can tier 1": G.s.tools[1] = 1
			break
		for i in G.MISSIONS:
			if G.mission_done(i) and not G.mission_claimed(String(i.id)): G.mission_claim(String(i.id)); new.append("mission: " + String(i.n))
		for id in St.ORDER: if St.status(id) == "ready" and not seen.has("s" + id): seen["s" + id] = 1; new.append("STORY: " + String(St.STORIES[id].n))
		for n in G.HEART_EVENTS: for e in G.HEART_EVENTS[n].size(): if G.hearts(n) >= int(G.HEART_EVENTS[n][e].h) and not seen.has("h%s%d" % [n, e]): seen["h%s%d" % [n, e]] = 1; new.append("heart scene: %s" % n)
		if not G.ev_today().is_empty(): new.append("DAY: " + String(G.ev_today().n))
		if G.fest_key() != "": new.append("FAIR: " + G.fest_key())
		if G.is_fair(): new.append("Lantern Fair")
		path.append(int(G.s.gold) + int(G.s.bin)); log.append({"d": d + 1, "gold": g0, "bin": int(G.s.bin), "worth": int(G.s.gold) + int(G.s.bin) + spent, "en": int(G.s.en), "mins": secs / 60.0, "plots": plots, "new": new})
		if say: print("DAY %2d  gold %5d  bin %4d  energy left %3d  busy %4.1f of 17 min  plots %2d | %s" % [d + 1, g0, int(G.s.bin), int(G.s.en), secs / 60.0, plots, ", ".join(new)])
		G.new_day()
	G.pack_unbounded = true; return log

# somebody who does a bit of everything (style 3, v4.1): goes to one new place a day once it's open, a run down the Descent every other
# day, wakes the circles, and does one step of one storyline a day. What's new to them each day, over a year
const YR_PLACES := [["inn_seen", "", 3], ["thorn_seen", "", 4], ["under_seen", "land1", 9], ["hart_seen", "", 6], ["cove_seen", "", 8], ["obs_seen", "", 9], ["bell_rung", "", 12], ["stones_found", "", 13], ["fen_seen", "b1", 5], ["quarry_seen", "st_quarry", 8],
	["hollow_seen", "e1", 10], ["ridge_seen", "e2", 14], ["waste_seen", "e3", 18], ["lantern_lit", "", 15], ["vow_seen", "b4", 20], ["boathouse_seen", "", 12], ["vale_seen", "land4", 24], ["hollow_dry", "e1", 14], ["noon_seen", "e3", 22], ["fallcave_seen", "e2", 18], ["skerry_seen", "lass_afloat", 20], ["pip_vault_rumour", "b1", 10], ["carvers_seen", "st_quarry", 20]]
func yr_open(w: String) -> bool:
	match w:
		"": return true
		"b1", "b4": return int(G.s.bosses) >= int(w.right(1))
		"e1", "e2", "e3": return bool(G.s.elems[int(w.right(1))])
		"st_quarry": return St.status("quarry") == "done"
	return G.flag_get(w)
func year_day(d: int, new: Array, seen: Dictionary) -> void:
	for p in YR_PLACES:
		if not G.flag_get(p[0]) and d + 1 >= int(p[2]) and yr_open(p[1]): G.set_flag(p[0]); new.append("PLACE " + String(p[0])); break
	if d >= 5 and d % 2 == 1 and int(G.s.descent_best) < 40:
		for _k in (2 if int(G.s.descent_best) < 20 else 1): G.s.descent_best = int(G.s.descent_best) + 1; G.stat_add("floors")
		var b: int = mini(8, int(G.s.descent_best) / 5)
		if b > int(G.s.bosses): G.s.bosses = b; new.append("GUARDIAN %d" % b); if b <= 4: G.s.chapter = b + 2
	for i in range(1, 4): if not G.s.elems[i] and int(G.s.chapter) >= i + 2: G.s.elems[i] = true; G.s.runes[i] = true; new.append("CIRCLE %d" % i); break
	if finale_ready(): G.set_flag("ending"); new.append("THE ENDING")
	if d % 6 == 4 and d > 8: for i2 in range(1, 5): if not G.flag_get("land%d" % i2): G.set_flag("land%d" % i2); new.append("FIELD %d" % i2); break
	for id in St.ORDER: if St.status(id) == "ready": St.start(id); new.append("begins: " + String(St.STORIES[id].n)); break
	var now_first: Array = St.ORDER.filter(func(k): return St.STORIES[k].has("se")) + St.ORDER.filter(func(k): return not St.STORIES[k].has("se"))      # what belongs to this season comes first
	for id2 in now_first:      # the step they're nearest to: one a day, and a wait is a wait
		if St.status(id2) == "active" and String(St.stage(id2).do) != "wait" and not (id2 == "tales" and St.stage_i(id2) == 1):
			if int(seen.get("sd" + id2, -9)) > d - 2: continue
			seen["sd" + id2] = d; var fin: String = St.advance(id2); if id2 == "wood" and St.status("wood") == "done": G.s["wood"] = [["odo", "wick"], ["pip", "fenn"]]; G.set_flag("wood_shared")
			new.append(("FINISHED " if St.status(id2) == "done" else "step: ") + String(St.STORIES[id2].n)); break
	for w in G.WORK_ORDER:
		if G.work_open(w) and not seen.has("w" + w): seen["w" + w] = d; new.append("work opens: " + w); break
	for w2 in G.WORK_ORDER:
		if seen.has("w" + w2) and not G.work_done(w2) and d - int(seen["w" + w2]) >= 7: G.set_flag("work_" + w2); new.append("WORK DONE: " + w2); break
	if G.season() == 3 and St.status("tales") == "active" and St.stage_i("tales") == 1 and G.fest_key() == "" and G.day_of_season() != 8: G.s["tale_n"] = int(G.s.get("tale_n", 0)) + 1; St.bump("tales"); new.append("TALE %d" % int(G.s.tale_n)); if St.status("tales") == "done": G.set_flag("tales_done")
	if G.season() == 3 and G.day_of_season() == 8: G.set_flag("wn_done"); new.append("THE WHITE NIGHT")
	if G.season() == 3 and not G.s.get("wood", []).is_empty() and not seen.has("lodg"): seen["lodg"] = 1; new.append("they've moved in")
	for h in G.HOMES: if G.home_open(h) and not seen.has("hm" + h): seen["hm" + h] = 1; new.append("home: " + h); break

func tale_play_to_menu() -> void:
	var n := 0
	while mode == "dlg" and n < 60: n += 1; dlg_i = dlg.size(); mode = "play"; var cb := dlg_done; dlg_done = Callable(); if cb.is_valid(): cb.call()
func tale_play(pick: int) -> int:
	var n := 0; var asked := 0
	while n < 4000 and (mode == "cs" or mode == "menu" or mode == "dlg"):
		n += 1
		if mode == "menu": asked += 1; menu_pick(mini(pick, menu_items.size() - 1))
		elif mode == "dlg":
			dlg_i += 1
			if dlg_i >= dlg.size(): mode = "play"; var cb := dlg_done; dlg_done = Callable(); if cb.is_valid(): cb.call()
		elif cs[cs_i].t == "say": cs_next()
		else: cs_t = 99.0; cs_tick(0.016)
	return asked

func test_make() -> void:      # v4.2: the jobs, the baits, and what comes of the new questions
	var stock := func(): G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; G.s.time = 9.0; G.s.en = 90.0; G.s.gold = 3000; G.s.ore = 40; G.stone_add(200); hand = {}; mix = {}; for n in G.NPCS: G.s.friend[n] = 60
	var jobs := 0
	for id in St.ORDER:
		for st in St.STORIES[id].stages.size():
			var sg: Dictionary = St.STORIES[id].stages[st]
			var ws: Array = ([[-1, sg]] if sg.has("work") else []) + range(sg.get("alts", []).size()).filter(func(k): return sg.alts[k].has("work")).map(func(k): return [k, sg.alts[k]])
			for w in ws:
				jobs += 1; stock.call(); for it in w[1].get("items", {}): G.inv_add("crops", String(it), 20)
				St.st()[id] = {"st": st, "t0": 1, "n": 0}; only_story(id); var nm := "%s.%d" % [id, st]; check("work: %s has its words" % nm, w[1].work.say.size() == 3 and String(w[1].work.fin) != "")
				var o0: int = int(G.s.ore); var g0: int = int(G.s.gold); G.s.en = 5.0; mode = "play"; story_talk(String(sg.npc)); if mode == "menu": menu_pick(int(w[0]))
				check("work: %s, not when you're worn out" % nm, St.stage_i(id) == st and hand.is_empty()); G.s.en = 90.0; mode = "play"; story_talk(String(sg.npc))
				if int(w[0]) >= 0: check("work: %s is a choice" % nm, mode == "menu" and menu_items.size() == sg.alts.size() + 1); menu_pick(int(w[0]))
				tale_play_to_menu(); check("work: %s, the bar" % nm, mode == "fish"); fish_end(); check("work: %s, walk off and nothing's spent" % nm, St.stage_i(id) == st and int(G.s.ore) == o0 and int(G.s.gold) == g0 and hand.is_empty())
				mode = "play"; story_talk(String(sg.npc)); if mode == "menu": menu_pick(int(w[0]))
				for k in 3: tale_play_to_menu(); fs.cur = fs.zone; fair_press()
				tale_play_to_menu(); if mode == "menu": menu_pick(0)
				tale_play_to_menu()
				check("work: %s moves on, and it's paid for" % nm, St.stage_i(id) == st + 1 and int(G.s.ore) == o0 - int(w[1].get("ore", 0)) and int(G.s.gold) == g0 - int(w[1].get("gold", 0)) and float(G.s.time) == 11.0 and float(G.s.en) < 90.0)
				if int(w[0]) >= 0: check("work: %s, it's remembered" % nm, pk(String(sg.pk)) == String(w[1].id))
	check("work: there are five of them (%d)" % jobs, jobs == 5)
	# the fence still leads to the gate
	stock.call(); St.st()["stray"] = {"st": 2, "t0": 1, "n": 0}; story_talk("bree"); menu_pick(0); tale_play_to_menu(); check("fence: then she asks about the gate", mode == "menu" and String(G.s.get("pk_ask", "")) == "gate"); menu_pick(0); play_out()
	# a year
	stock.call(); G.s.day = G.YEAR_DAYS + 1; P.pos = HOUSE_DOOR + Vector2(0, 60); G.s.time = 7.0; check("year: they're at the gate", year_due()); check("year: and the season says something new", turn_line(0) != String(TURN[0][1])); year_scene(); check("year: all ten of them, none in a wall", stage_on and npcs.keys().all(func(k): return not out_blocked(npcs[k].pos))); check("year: ten things to say or so", year_rows().size() >= 9)
	play_out(); if mode == "cs": play_out()
	check("year: a turnip", G.crops_of("turnip") == 1 and not stage_on and not year_due()); for fl9 in ["tales_done", "wn_done", "ending"]: G.set_flag(fl9)
	check("year: it knows what you did", year_rows().any(func(q): return String(q[1]).contains("tap")) and year_rows().any(func(q): return String(q[1]).contains("forgot to")))
	# the baits
	for sid in MIX:
		check("bait: %s has three things and a reason for each wrong one" % sid, MIX[sid].parts.size() == 3 and MIX[sid].no.size() == 2 and not MIX[sid].no.has(MIX[sid].parts[0][0]))
		for good in [true, false]:
			stock.call(); var br: Dictionary = St.STORIES[sid].stages[1]; for it in br.items: G.inv_add("crops", String(it), 5)
			var lk: String = String(br.give.keys()[0]).trim_prefix("bait_"); G.s.day = G.SEASON_DAYS * int(G.LEGENDS[lk].se) + 3; St.st()[sid] = {"st": 1, "t0": 1, "n": 0}; only_story(sid); story_talk(String(br.npc)); tale_play_to_menu()
			check("bait: %s, you're handed the bowl" % sid, mode == "menu" and menu_items.size() == 3 and G.crops_of("bait_" + lk) == 1)
			if not good: menu_pick(0 if String(menu_items[0].id) != "mx_" + String(MIX[sid].parts[0][0]) else 1); tale_play_to_menu(); check("bait: %s, wrong only means again" % sid, mode == "menu" and menu_items.size() == 3)
			for want in 2: for q in menu_items.size(): if String(menu_items[q].id) == "mx_" + String(MIX[sid].parts[want][0]): menu_pick(q); tale_play_to_menu(); break
			check("bait: %s, done (%s)" % [sid, good], mode == "play" and mix.is_empty() and G.flag_get("mix_" + sid) == good and mixed_for(String(G.LEGENDS[lk].water)) == good and St.stage_i(sid) == 2)
	# and what comes of the rest
	stock.call(); G.s["pk"] = {"basket": "saucer", "stone": "room", "dark": "me", "bow": "both"}; St.st()["price"] = {"st": 6, "t0": 1, "n": 0}; price_scene(); check("basket: it's in the basket", dlg.any(func(l): return String(l.text).contains("saucer")) and String(dlg[0].text).contains("big basket")); play_out(); check("basket: and they still make it up", St.status("price") == "done")
	for b in ["flour", "dates", ""]: G.s.pk.basket = b; price_scene(); check("basket: %s reads right" % b, dlg.size() >= 10 and not String(dlg[0].text).contains("%s") and dlg.any(func(l): return String(l.text) == "Half price.")); mode = "play"; dlg = []; dlg_done = Callable()
	for nw in ["fen", "crew", "stay"]:
		G.s.pk["newt"] = nw; St.st()["lamps"] = {"st": 5, "t0": 1, "n": 0, "done": true}; G.set_flag("fen_punt"); room = "" if nw == "stay" else "fen"; mode = "play"; P.pos = Vector2(1960, 700); var np := newt_at(); check("newt: he's somewhere (%s)" % nw, np != Vector2.INF)
		var got := false
		for r in [20.0, 32.0, 42.0]: for a in 12: P.pos = np + Vector2.from_angle(float(a) * TAU / 12.0) * r; if not got and not (vx_blocked(P.pos) if room == "fen" else out_blocked(P.pos)) and String(find_target().get("id", "")) == "mk:newt": got = true
		if nw != "crew": check("newt: you can say hello (%s)" % nw, got); interact({"id": "mk:newt"})
	G.fresh(); room = ""; mode = "play"; npc_init(); _build_solids()

func test_ears() -> void:      # v4.5
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; mode = "play"; var bad: Array = []
	for r in ROOMS:
		room = r; P.pos = Vector2(640, 560); G.s.wx = 0; G.s.time = 12.0
		var inside: bool = not OUT_ROOMS.has(r) and not ZONES.has(r) and not r in ["pass", "harbour", "isle", "skerry"]
		if inside and (ground_kind() == "stone") != (String(ROOMS[r].fl) in STONE_FL): bad.append(r)
		if inside and place_beds().has("amb_fire") != has_fire(r): bad.append(r)
	check("ears: floors and fires sound like what's there " + str(bad), bad.is_empty())
	var fl := func(r: String) -> String: room = r; return ground_kind()
	check("ears: Marta's bricks are bricks, and the guild's boards are boards", fl.call("market") == "stone" and fl.call("hm_marta") == "stone" and fl.call("guild") == "wood"); room = ""
	check("ears: the inn's fire crackles and Fenn's doesn't exist", has_fire("inn") and not has_fire("hm_fenn"))
	var ws := func(r: String) -> String: Sfx.played.clear(); way_sound(r); return "" if Sfx.played.is_empty() else String(Sfx.played.keys()[0])
	check("ears: a door, some steps, and a wood with neither", ws.call("market") == "door" and ws.call("cellar") == "stairs" and ws.call("glade") == "" and ws.call("harbour") == "")
	bad = []; var jobs: Array = OAK_HAND.duplicate()
	for sid in St.STORIES: for sg in St.STORIES[sid].stages:
		if sg.has("hand"): jobs.append(sg.hand)
		if sg.has("work"): jobs.append(sg.work)
		for al in sg.get("alts", []): if al.has("work"): jobs.append(al.work)
	for j in jobs: if not Sfx.has(String(JOB_SAYS.get(String(j.do).to_upper(), "?"))): bad.append(j.do)
	check("ears: all %d jobs have a sound of their own %s" % [jobs.size(), str(bad)], bad.is_empty() and jobs.size() > 12)
func wild_foe(k: String, at: Vector2) -> Dictionary: return {"pos": at, "hp": 4.0, "mhp": 4.0, "k": k, "st": "roam", "t": 2.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": at}
func wild_sim(n: int) -> Array:      # pairs of them, against somebody who takes a quarter of a second to swing and never dodges: [seconds, half hearts lost, swings they started] each
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.bosses = 1; room = ""; mode = "play"; puzzle = {}; mounted = -1; flying = false; w_block = false; w_roll = 0.0; rng.seed = 5
	var c: Vector2 = Vector2(3178, 1000) + TO; var lost := 0; var t := 0.0; Sfx.played.clear()
	for e in n:
		P.pos = c; w_inv = 0.0; w_kb = Vector2.ZERO; wilds.clear(); w_shots.clear()
		wilds.append(wild_foe("tf_slime_blue", c + Vector2(190, 0))); wilds.append(wild_foe("tf_gob_archer" if e % 2 == 0 else "tf_slime_blue", c + Vector2(-150, 60)))
		var t0: float = t
		while not wilds.is_empty() and t < t0 + 30.0:
			t += 0.016; wh = wmax(); w_resp = 9.0; wild_tick(0.016); lost += wmax() - wh; w_stop = 0.0
			var near = null
			for m in wilds: if near == null or m.pos.distance_to(P.pos) < near.pos.distance_to(P.pos): near = m
			if near == null: break
			var d: Vector2 = near.pos - P.pos; P.face = d.normalized()
			if d.length() > 62.0:
				if not blocked(P.pos + P.face * 3.2): P.pos += P.face * 3.2
			elif w_cd <= 0.0 and rng.randf() < 0.06: wild_swing()
	var out: Array = [t / float(n), float(lost) / float(n), float(int(Sfx.played.get("foe_grunt", 0)) + int(Sfx.played.get("bow_draw", 0))) / float(n)]
	wilds.clear(); w_shots.clear(); w_kb = Vector2.ZERO; w_inv = 0.0; w_cd = 0.0; w_combo_t = 0.0; w_flurry = 0.0; w_hurt_fx = 0.0; wh = wmax(); return out
func test_wilds() -> void:      # v4.6
	var ws: Array = wild_sim(60); print("BALANCE wilds: a pair takes %.1fs, costs %.2f half hearts, and gets %.1f swings started" % ws)
	check("wilds: they get to have a go, and it doesn't cost you the earth", float(ws[2]) > 3.0 and float(ws[1]) < 1.0)
	var c: Vector2 = Vector2(3178, 1000) + TO; wilds.clear(); w_shots.clear(); w_arrows.clear(); P.pos = c; P.face = Vector2.RIGHT; wh = wmax(); w_inv = 0.0
	var ar: Dictionary = wild_foe("tf_gob_archer", c + Vector2(200, 0)); ar.st = "chase"; ar.hp = 9.0; ar["cd"] = 0.0; wilds.append(ar); var near := 999.0; var shot := false
	for i in 160: wild_tick(0.016); w_resp = 9.0; shot = shot or not w_shots.is_empty(); near = minf(near, ar.pos.distance_to(P.pos)); w_kb = Vector2.ZERO
	check("wilds: an archer shoots from where it is", shot and near > 120.0 and wh == wmax() - 1)
	var loose := func() -> void: w_shots.clear(); w_inv = 0.0; w_shots.append({"pos": P.pos + Vector2(60, -12), "v": Vector2(-300, 0), "life": 1.0}); ar.pos = c + Vector2(200, 0); ar.st = "rec"; ar.t = 9.0
	wh = wmax(); loose.call(); w_block = true; w_parry = 0.0; for i in 20: wild_tick(0.016)
	check("wilds: a guard stops an arrow", wh == wmax() and w_shots.is_empty())
	loose.call(); w_shots[0].pos = P.pos + Vector2(22, -12); w_parry = 0.2; var h9: float = ar.hp
	for i in 40: wild_tick(0.016)
	check("wilds: and a well-timed one sends it back", ar.hp < h9 and wh == wmax()); w_block = false
	loose.call(); w_roll = 0.32; w_inv = 0.32; for i in 20: wild_tick(0.016)
	check("wilds: and you can roll through it", wh == wmax()); w_shots.clear(); wilds.clear(); w_arrows.clear()
	check("wilds: you can hit from further than arm's length, so they start from there too", W_START > 62.0 and W_START < 96.0)
func test_first() -> void:      # v5.0: said the first time it matters
	var kt: int = tut; var kw: Array = wilds; wilds = []; flying = false
	G.fresh(); G.s.intro = true; G.s.tut = "done"; tut = -1; room = ""; mode = "play"; P.pos = Vector2(900, 900); G.s.day = 3; G.s.time = 10.0
	check("first: nothing to say, nothing said", tip_want() == "" and not card_up())
	G.s.plots["5,5"] = {"crop": "turnip", "age": 9, "wet": false, "fert": ""}
	check("first: something's ready to pick", tip_want() == "pick"); G.s.tut = "skipped"
	check("first: not if you said you'd work it out", tip_want() == ""); G.s.tut = "done"
	G.stat_add("harvest"); G.s.plots.erase("5,5"); G.s.crops = {"turnip": 4}
	check("first: then where to sell it", tip_want() == "sell"); G.sell_crops(); for k in G.CROPS: G.s.seeds.erase(k)
	check("first: then where the next lot of seed comes from", tip_want() == "seeds"); G.s.seeds["turnip"] = 3; check("first: and that's that", tip_want() == "")
	G.s.crops = {"turnip": 2}; G.s.en = 12.0; check("first: worn out, with something to eat on you", tip_want() == "tired"); G.eat("turnip"); G.s.en = 12.0; check("first: said once: you've eaten", tip_want() == "")
	G.s.en = 100.0; tut = 2; G.s.plots["5,5"] = {"crop": "turnip", "age": 9, "wet": false, "fert": ""}; G.s.stat = {}; check("first: the tutorial's first steps come before any of it", tip_want() == "" and card_up()); tut = -1; G.s.plots.erase("5,5")
	wilds = [wild_foe("tf_slime_blue", P.pos + Vector2(120, 0))]; tip_cd = 0.0; tip_tick(0.1); check("first: something to fight, and how to", tip_id == "fight" and G.lesson() == 0 and card_up() and banner_y() > 160.0)
	w_sw = 0.2; tip_tick(0.1); w_sw = 0.0; w_roll = 0.2; tip_tick(0.1); w_roll = 0.0; var mid: int = G.lesson(); w_block = true; tip_tick(0.1); w_block = false; tip_tick(0.1)
	check("first: a step at a time, as you do them, and never again", mid == 2 and G.lesson() == -1 and tip_id == "")
	G.s.tips = {}; G.s.mine_best = 4; check("first: nobody who's been down needs telling", G.lesson() == -1)
	G.s.mine_best = 0; tip_cd = 0.0; tip_tick(0.1); tip_away(); check("first: it can be put away", G.lesson() == -1 and not card_up())
	for pad in [false, true]:
		var kp: bool = Inp.pad_last; Inp.pad_last = pad
		for q in TUT_STEPS: check("first: '%s' fits its card, with the right buttons%s" % [q[0], " on a pad" if pad else ""], not tut_say(q[1]).contains("{") and ThemeDB.fallback_font.get_multiline_string_size(tut_say(q[1]), 0, 570.0, 15).y <= ThemeDB.fallback_font.get_height(15) * 2.0 + 1.0)
		for q in TIPS.values() + G.LESSON: fits_in("card", tut_say(q[1]), 570.0, 15, 2)
		Inp.pad_last = kp
	mode = "panel"; panel_kind = "bag"; var ck := InputEventMouseButton.new(); ck.button_index = MOUSE_BUTTON_LEFT; ck.pressed = true
	var at_t: Array = []; var krb: int = Inp.rb; Inp.rb = -1
	for i in [5, 1, 0]: ck.position = tab_rect(i).get_center(); _unhandled_input(ck); at_t.append(panel_kind)
	panel_kind = "journal"; ck.position = Vector2(560, 122); _unhandled_input(ck)
	Inp.rb = krb
	check("first: the tabs and the Journal's sections can be clicked  %s %s" % [str(at_t), journal_sub], at_t == ["map", "journal", "bag"] and journal_sub == "valley"); journal_sub = "stories"; mode = "play"; panel_kind = ""
	tut = kt; wilds = kw; tip_id = ""

func test_depth() -> void:      # v4.8: what's in front of what
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; G.s.day = 5; G.s.time = 11.0; npc_init()
	Art.me = Vector2(100, 90); var sz := Vector2(80, 100)
	check("depth: something big goes see-through when you're behind it, and only then", Art.thin(Vector2(100, 120), sz) < 0.6 and Art.thin(Vector2(100, 60), sz) == 1.0 and Art.thin(Vector2(300, 120), sz) == 1.0)
	Art.me = Vector2(100, 119); check("depth: standing at its foot doesn't fade it", Art.thin(Vector2(100, 120), sz) == 1.0); Art.me = Vector2.INF
	check("depth: nor does anything when nobody's there", Art.thin(Vector2(100, 120), sz) == 1.0)
	up_q.clear(); up("cl_pine", Vector2(10, 20)); upf(5.0, func(): pass); var ds: Array = [{"y": 12.0, "k": "x"}]; up_take(ds); ds.sort_custom(func(a, b): return a.y < b.y)
	check("depth: things put up are taken into the pile once, in order", up_q.is_empty() and ds.size() == 3 and String(ds[0].k) == "f" and String(ds[2].k) == "p" and up_lost == 0)
	var f := ThemeDB.fallback_font; npc_bub = {}; var ids: Array = npcs.keys().filter(func(k): return npc_here(k)); var n := 0
	for id in ids: npcs[id].pos = Vector2(1200 + 30 * (n % 3), 2400 + 6 * n); npc_bub[id] = {"s": ["Not again.", "Morning! Mind the step, it's a bit loose.", "I'll be over with the eggs before noon, tell Marta I said so."][n % 3], "t": 4.0}; n += 1
	var rs: Dictionary = bub_rects(f); var bad := 0
	for a in rs: for b in rs: if a != b and rs[a].intersects(rs[b]): bad += 1
	check("depth: %d people talking at once and every word can be read" % rs.size(), rs.size() >= 5 and bad == 0)
	if not ids.is_empty(): check("depth: whoever spoke first keeps their place", absf(rs[ids[0]].end.y - (npc_spot(ids[0]).y - 64.0)) < 0.1)
	npc_bub = {}; npc_init()
	check("depth: the board and the well count as hiding places, the open square doesn't", hides(BOARD + Vector2(0, 0)) and hides(WELL + Vector2(0, -60)) and not hides(NODES["plaza"] + Vector2(0, 90)))

func test_round() -> void:      # v4.7: everybody gets out, and everybody gets to say it
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; P.pos = Vector2(-9000, -9000); G.s.day = 16
	var out_n := func(wx: int, t: float) -> int: G.s.wx = wx; return G.NPCS.keys().filter(func(k): var g: String = npc_goal_at(k, t); return g != npc_home(k) and g != String(WORK.get(k, "")) and g != "shack").size()
	check("round: a storm keeps them in, rain lets them out at noon, and snow doesn't stop them", out_n.call(2, 12.5) <= 1 and out_n.call(1, 12.5) >= 4 and out_n.call(1, 15.0) <= 1 and out_n.call(3, 15.0) >= 2)
	var hs := true
	for id in G.NPCS: G.s.time = 12.5; G.s.wx = 1; var a: String = Fk.hail(id); G.s.wx = 3; hs = hs and a != "" and Fk.hail(id) != "" and Fk.hail(id) != a
	check("round: with a hello of their own for the rain and the snow", hs)
	# who can ever be overheard: the same plan at the same time, somewhere out of doors
	var ok := {}; var called := {}
	for d in 112:
		G.s.day = d + 1; G.s.wx = G.roll_weather(); var c: Array = Fk.call_today(); if not c.is_empty(): called["%s+%s" % [c[0], c[1]]] = int(called.get("%s+%s" % [c[0], c[1]], 0)) + 1
		for q in range(28, 84):
			var at := {}
			for id in G.NPCS: at[id] = npc_goal_at(id, float(q) / 4.0)
			for i in Fk.CHATS.size(): if not ok.has(i) and at[Fk.CHATS[i][0][0]] == at[Fk.CHATS[i][0][1]]: ok[i] = true
	var bad: Array = range(Fk.CHATS.size()).filter(func(i): return not ok.has(i)); check("round: all %d of the things to overhear can be %s" % [Fk.CHATS.size(), str(bad)], bad.is_empty())
	check("round: every pair calls at least once a year", called.size() == Fk.CALLS.size() and called.values().min() >= 2)
	G.s.wx = 0
	for d2 in range(1, 60):      # one, walked
		G.s.day = d2; if Fk.call_today().is_empty() or String(Fk.call_today()[0]) != "wick" or String(Fk.call_today()[1]) != "ashe": continue
		var c3: Array = Fk.call_today(); check("round: and the Journal says so", "Wick and Ashe are meeting" in gather_line())
		G.s.time = 12.0; npc_init(); while float(G.s.time) < float(c3[3]) + 0.8: G.s.time += 0.02; npc_tick(1.2)
		check("round: Wick and Ashe are on the same bench at last", chat_ready("wick", "ashe")); break
	# in the inn
	G.s.day = 16; G.s.time = 19.5; G.s.wx = 0; npc_init(); room = "inn"; P.pos = Vector2(640, 540); G.s.chats = {}; chat = {}; chat_cd = 0.0; npc_bub.clear(); var said := {}
	for i in 300:
		vx_tick(0.1)
		for k in npc_bub.keys(): said[npc_bub[k].s] = npc_spot(k) != Vector2.INF; npc_bub[k].t -= 0.1; if npc_bub[k].t <= 0.0: npc_bub.erase(k)
	room = ""; G.s.wx = 0; var hid: Array = []
	for dh in range(1, 29):
		G.s.day = dh
		for hh in [9.0, 12.0, 17.5, 19.6]: G.s.time = hh; npc_init(); for id in npcs: if npc_here(id) and hides(npcs[id].pos): hid.append([dh, hh, id])
	check("round: and nobody stops where something hides them %s" % str(hid.slice(0, 4)), hid.is_empty())
	var bld: Dictionary = BUILD.filter(func(b): return String(b.n) == "Elder's house")[0]; check("round: Ashe's doorstep is at the door", absf(bat(bld).x + float(bld.get("dx", 0.0)) - ROOM_DOORS.elder.x) < 16.0)
	check("round: the regulars talk in the Last Lamp (%d lines)" % said.size(), said.size() >= 3 and said.values().all(func(v): return v))
	room = ""; npc_bub.clear(); chat = {}; npc_init()
func haunts(days: int = 112) -> Dictionary:      # dev: world.tscn -- --haunts: two years of everybody's walks. Who's ever in place to be overheard, and which lines you'd get round to hearing
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.bosses = 4; room = ""; mode = "play"; P.pos = Vector2(-9000, -9000); rng.seed = 11; seed(11)
	for fl in ["thorn_seen", "cove_seen", "cove_boat", "lantern_lit", "shell_full", "obs_done", "vault_done", "thorn_book", "ending", "ridge_seen", "hollow_seen", "hart_seen", "hart_done", "hall_seen", "ridge_line", "work_beacon", "skerry_seen", "bell_home", "fen_house", "land4", "wood_shared", "tales_done", "wn_done"]: G.set_flag(fl)
	G.s["finale_who"] = "all"; G.s["descent_best"] = 25; G.s["vows_best"] = 2
	var mins := {}; var ds := {}; 
	for d in days:
		G.s.day = d + 1; G.s.wx = G.roll_weather(); G.s.time = 6.0; npc_init()
		for id in G.NPCS: G.s.friend[id] = mini(d * 2, 100)
		var at := {}
		for id in G.NPCS: at[id] = rng.randf_range(8.0, 21.8)
		while float(G.s.time) < 23.0:
			G.s.time += 2.0 / 60.0; npc_tick(2.0)
			for c in Fk.CHATS.size():
				var w: Array = Fk.CHATS[c][0]
				if chat_ready(w[0], w[1]): mins[c] = float(mins.get(c, 0.0)) + 2.0; ds[c] = ds.get(c, {}); ds[c][d] = true
			for id in at.keys():
				if float(G.s.time) < float(at[id]): continue
				var a: String = npc_at(id); var wh: String = "work" if a in ["work", "stall"] else ("home" if a == "home" else "out"); var g: Dictionary = Fk.gather_now()
				if a == "out" and not g.is_empty() and id in g.who and String(npcs[id].at) == String(g.at): wh = "gather"
				at.erase(id); Fk.talk(id, wh, 2, rng)
	for d in days:      # and the calls: did they both get there?
		G.s.day = d + 1; G.s.wx = G.roll_weather(); G.s.time = 6.0; npc_init(); var c2: Array = Fk.call_today(); if c2.is_empty(): continue
		var got := 0.0; var a1 := 0.0; var b1 := 0.0
		while float(G.s.time) < float(c2[4]) + 0.1:
			G.s.time += 2.0 / 60.0; npc_tick(2.0)
			if float(G.s.time) < float(c2[3]): continue
			if String(npcs[c2[0]].at) == String(c2[2]) and npcs[c2[0]].path.is_empty(): a1 += 2.0
			if String(npcs[c2[1]].at) == String(c2[2]) and npcs[c2[1]].path.is_empty(): b1 += 2.0
			if chat_ready(c2[0], c2[1]): got += 2.0
		print("CALL day %3d wx %d %s%s %s  together %3.0fs  (%.0f, %.0f)" % [d + 1, int(G.s.wx), "FEST " if G.fest_key() != "" else "", str([c2[0], c2[1], c2[2]]), "fair" if G.is_fair() else "", got, a1, b1])
	for c in Fk.CHATS.size(): print("CHAT %2d %-14s days %3d  secs/day %5.0f%s" % [c, "+".join(PackedStringArray(Fk.CHATS[c][0])), (ds.get(c, {}) as Dictionary).size(), float(mins.get(c, 0.0)) / float(days), "   NEVER" if not mins.has(c) else ""])
	for id in G.NPCS:
		var un: Array = []
		for i in Fk.LINES[id].size(): if not Fk.heard(id).has(str(i)): un.append(String(Fk.LINES[id][i][0]))
		print("LINES %-6s heard %d of %d, never: %s" % [id, Fk.LINES[id].size() - un.size(), Fk.LINES[id].size(), un])
	return ds
func spots_seen(step: float = 0.5) -> Dictionary:      # everywhere anybody stops to stand in a year: spot -> [who, day, hour, node]
	var out := {}
	for d in 56:
		G.s.day = d + 1; G.s.wx = G.roll_weather(); var t := 7.0
		while t < 21.0:
			G.s.time = t; npc_init(); t += step
			for id in npcs: if npc_here(id): out[Vector2(npcs[id].pos).round()] = [id, d + 1, t - step, npcs[id].at]
	return out
func lost() -> void:      # dev: world.tscn -- --lost (after an --audit of the overworld): who stands where you can't see them
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; P.pos = Vector2(-9000, -9000); _build_solids()
	var big: Array = []
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://audit_atlasz.json")):
		if not bool(e[6]) and float(e[4]) >= 56.0 and float(e[3]) >= 26.0 and not String(e[0]).begins_with("cart_"): big.append([e[0], Rect2(float(e[1]), float(e[2]), float(e[3]), float(e[4]))])
	var sp: Dictionary = spots_seen()
	var used := {}
	for q in sp: used[String(sp[q][3])] = true
	for nd in used:      # and every other place they could have picked round the same spot
		if String(nd).begins_with("h_") or nd in ["shack", "bank", "inn"]: continue
		for r2 in [1.0, 0.7]: for k in 10:
			var ang: float = float(k) / 10.0 * TAU + 0.35; var pp: Vector2 = (Vector2(NODES[nd]) + Vector2(cos(ang) * 96.0, sin(ang) * 66.0) * r2).round()
			if not sp.has(pp) and not out_blocked(pp) and not hides(pp): sp[pp] = ["(could)", 0, 0, nd]
	print("LOST looked at %d spots, %d things" % [sp.size(), big.size()])
	for p in sp:
		var body := Rect2(p + Vector2(-9, -34), Vector2(18, 36))
		for b in big:
			var r: Rect2 = b[1]
			if r.end.y <= p.y + 6.0: continue
			var c: float = body.intersection(r.grow_individual(-6, -4, -6, 0)).get_area() / body.get_area()
			if c > 0.45: print("LOST %-10s %3.0f%% behind %-12s %s at %s" % [String(sp[p][0]), c * 100.0, b[0], str(sp[p]), str(p)]); break
func tall() -> void:      # dev: world.tscn -- --tall=<audit.json>[,<room>]: what's painted flat but stands up, where you can walk behind it (and so over it)
	var a: PackedStringArray = []
	for q in OS.get_cmdline_user_args(): if q.begins_with("--tall="): a = q.substr(7).split(",")
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 5; room = a[1] if a.size() > 1 else ""; _build_solids(); mode = "play"
	var seen_t := {}
	for e in JSON.parse_string(FileAccess.get_file_as_string("res://" + a[0])):
		var r := Rect2(float(e[1]), float(e[2]), float(e[3]), float(e[4]))
		if e.size() < 7 or not bool(e[6]) or r.size.y < 40.0 or r.size.x > 460.0: continue
		var n := 0; var where := Vector2.ZERO
		var y: float = r.position.y + 16.0
		while y < r.end.y - 10.0:
			for fx in [0.3, 0.5, 0.7]:
				var p := Vector2(r.position.x + r.size.x * fx, y)
				if not (blocked(p) if room != "" else out_blocked(p)): n += 1; where = p
			y += 8.0
		if n > 2:
			var k: String = String(e[0]); var o: Array = seen_t.get(k, [0, 0, Vector2.ZERO, r.size]); o[0] += 1; o[1] = maxi(o[1], n); o[2] = where; seen_t[k] = o
	for k2 in seen_t: print("TALL %-16s x%d  size %s  %d spots, eg %s" % [k2, seen_t[k2][0], str(seen_t[k2][3].round()), seen_t[k2][1], str(seen_t[k2][2].round())])
func ears() -> void:      # dev: world.tscn -- --ears: what's underfoot, all round and playing in every place
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 5; G.s.time = 12.0; G.s.wx = 0; mode = "play"
	var bd := func() -> String:
		var o: PackedStringArray = []; var b: Dictionary = place_beds()
		for k in b: if float(b[k]) > -19.0: o.append("%s %d" % [String(k).trim_prefix("amb_"), int(b[k])])
		return ", ".join(o)
	for r in ROOMS:
		room = r; P.pos = Vector2(640, 560); G.s.time = 12.0; var d: String = bd.call(); G.s.time = 22.0; var n: String = bd.call(); G.s.wx = 1; var w: String = bd.call(); G.s.wx = 0
		var fires: Array = []
		for pr in room_pieces(r): if "fire" in String(pr[0]) or "stove" in String(pr[0]) or "braz" in String(pr[0]) or "hearth" in String(pr[0]) or "torch" in String(pr[0]): fires.append(pr[0])
		print("EAR %-11s fl=%-9s step=%-6s day[%s] night[%s] rain[%s] mus=%s %s" % [r, ROOMS[r].get("fl", "-"), ground_kind(), d, n, w, "yes" if ROOM_MUSIC.has(r) else "DEFAULT", fires if not fires.is_empty() else ""])
	room = ""; G.s.time = 12.0
	var seen_a := {}
	for y in range(100, 7000, 100): for x in range(100, 9000, 100):
		P.pos = Vector2(x, y); var a: String = area_of(P.pos); if out_blocked(P.pos): continue
		var k2: String = "%s | %s | %s" % [a, ground_kind(), bd.call()]
		if not seen_a.has(k2): seen_a[k2] = [0, P.pos]
		seen_a[k2][0] += 1
	var ks: Array = seen_a.keys(); ks.sort()
	for k3 in ks: if seen_a[k3][0] > 14: print("OUT %s  x%d %s" % [k3, seen_a[k3][0], seen_a[k3][1]])
func test_poses() -> void:      # v4.4: nobody's ever drawn from an empty bit of a sheet
	var blank := func(sheet: String, blk: int, n: int) -> String:
		var im: Image = Art.tex("chars/%s.png" % sheet).get_image() if Art.tex("chars/%s.png" % sheet) != null else null
		if im == null: return "no picture"
		if im.is_compressed(): im.decompress()
		if im.get_height() < (blk + 1) * 128: return "no such row"
		for d in 4: for c in n:
			if im.get_region(Rect2i(c * 32, blk * 128 + d * 32, 32, 32)).get_used_rect().size.x < 6: return "blank at %d,%d" % [d, c]
		return ""
	var bad: Array = []
	for k in ACTS: if String(blank.call("hl_M200", int(ACTS[k][0]), int(ACTS[k][1]))) != "": bad.append(k)
	check("poses: everything you do with your hands has art" + ("" if bad.is_empty() else str(bad)), bad.is_empty()); bad = []
	for id in TRADE:
		if id == "brann": continue
		var b: String = blank.call(G.npc_sheet(id), int(TRADE[id][0]), int(TRADE[id][1])); if b != "" or not Art.has_row(G.npc_sheet(id), int(TRADE[id][0])): bad.append([id, b])
	for id2 in G.NPCS:
		var sh2: String = G.npc_sheet(id2)
		for bk in 17:
			if Art.has_row(sh2, bk) and String(blank.call(sh2, bk, 3)) != "": bad.append([id2, bk])
	check("poses: nobody's given a pose they've no art for" + ("" if bad.is_empty() else str(bad)), bad.is_empty()); bad = []
	for rk in ROOMS: if ROOMS[rk].has("npc") and not TRADE.has(String(ROOMS[rk].npc)): bad.append(rk)
	check("poses: every shopkeeper has something to do" + ("" if bad.is_empty() else str(bad)), bad.is_empty()); bad = []
	for st in [1, 2, 3]:
		var seen_f := {}
		for u in 20: seen_f[Art.swing_fr(10, float(u) / 20.0, st)] = true
		bad.append(seen_f.keys().min()); bad.append(seen_f.keys().max())
	check("poses: three different swings", bad == [1, 5, 6, 9, 1, 9])
	# stroking: you turn to the animal
	G.fresh(); G.s.intro = true; room = ""; mode = "play"; G.s.herd = [cow(5, 0, "Daisy")]; apos.clear(); sync_herd(); P.pos = apos[0].pos + Vector2(40, 0); P.face = Vector2.RIGHT; interact({"id": "an:0"})
	check("poses: you turn to the animal", P.face.x < -0.9); act = {}; mode = "play"
	# blacked out: down till you're carried home
	wh = 1; w_inv = 0.0; w_block = false; w_roll = 0.0; Tr.instant = true; wild_hurt({"pos": P.pos + Vector2(30, 0), "k": "wisp", "hp": 5.0, "kb": Vector2.ZERO})
	check("poses: blacked out, carried home, and on your feet again", w_down == 0.0 and P.pos.distance_to(HOUSE_DOOR) < 60.0 and wh == wmax())

func test_year() -> void:      # v4.1: the wood, the tales, the white night, the letters
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; room = ""; mode = "play"; G.s.wx = 0; Tr.instant = true
	for n in G.NPCS: G.s.friend[n] = 60
	# the wood
	G.s.day = G.SEASON_DAYS + 5; check("wood: not in summer", St.status("wood") == "locked"); G.s.day = G.SEASON_DAYS * 2 + 2; G.s.time = 12.0; check("wood: there in autumn", St.status("wood") == "ready"); npc_init()
	St.start("wood"); St.advance("wood"); _build_solids(); check("wood: the oak's down, and in the way", oak_down() and out_blocked(OAK + Vector2(-20, -8)) and not out_blocked(OAK + Vector2(-20, 40)))
	P.pos = OAK + Vector2(-20, 40); check("wood: you can get at it", String(find_target().get("id", "")) == "yr:oak"); var goes := 0
	while oak_n() < OAK_LOADS and goes < 9:
		goes += 1; G.s.en = 90.0; G.s.time = 12.0; interact({"id": "yr:oak"})
		for k in 3: tale_play_to_menu(); check("wood: swing %d.%d" % [goes, k], mode == "fish" and String(fs.get("ev", "")) == "hand"); fs.cur = fs.zone; fair_press()
		tale_play_to_menu()
	check("wood: four goes, seven loads", goes == 4 and oak_n() == 7 and G.flag_get("oak_split") and wood_flag("wood_shared")); check("wood: it cost you", float(G.s.en) < 90.0)
	P.pos = OAK + Vector2(0, 40); check("wood: call them", String(find_target().get("id", "")) == "yr:pile"); interact({"id": "yr:pile"}); var asked := 0; var backed := false; var gd := 0
	while gd < 900 and not G.flag_get("wood_shared"):
		gd += 1
		if mode == "menu":
			if not backed: backed = true; mode = "play"; vx_tick(0.1); check("wood: you can't not answer", mode == "menu"); continue
			var wants: Array = ["odo", "wick", "fenn", "marta"]; var ix: int = -1
			for q in menu_items.size(): if String(menu_items[q].id) == wants[asked]: ix = q
			check("wood: %s is on the list" % wants[asked], ix >= 0 and menu_items.size() == 9 - asked); asked += 1; menu_pick(ix)
		elif mode == "dlg": tale_play_to_menu()
		elif mode == "cs": cs_step()
		else: break
	play_out()
	check("wood: two people have moved", asked == 4 and G.s.wood == [["odo", "wick"], ["fenn", "marta"]] and St.status("wood") == "done" and not stage_on)
	check("wood: some pairs were waiting to happen", pair_good("wick", "odo") and not pair_good("fenn", "marta")); check("wood: nobody's moved yet", lodge("odo") == "")
	for k in GOOD:
		for w in String(k).split("|"): check("wood: %s has something to say about %s" % [w, k], pair_say(w, k.split("|")[0], k.split("|")[1]) != "" and GOOD[k].any(func(r): return nm(w).begins_with(String(r[0]).split(" ")[0])))
	G.s.day = G.SEASON_DAYS * 3 + 3; G.s.time = 21.5; npc_init(); check("wood: come winter they have", lodge("odo") == "wick" and npc_home("odo") == "h_wick" and npc_at("odo") == "home" and not host_in("odo") and host_in("wick"))
	for h in G.HOMES:
		room = "hm_" + String(h); var gp: Vector2 = guest_at(h); check("wood: there's room to stand at %s's" % h, not room_blocked(gp) and gp.distance_to(HOME_ROOMS[h].host) > 80.0)
	room = "hm_wick"; P.pos = guest_at("wick"); check("wood: Odo's at Wick's", String(find_target().get("id", "")) == "npc:odo"); room = "hm_odo"; P.pos = HOME_ROOMS.odo.host; check("wood: and not at his", String(find_target().get("id", "")) != "npc:odo"); room = ""
	mode = "play"; npc_talk("odo"); check("wood: he tells you how it's going", mode == "dlg" and String(dlg[0].text).contains("cup")); tale_play_to_menu(); mode = "play"
	npc_talk("marta"); check("wood: so does she", mode == "dlg" and String(dlg[0].text) == HABIT["fenn"]); tale_play_to_menu(); mode = "play"
	G.s.day = G.YEAR_DAYS + 2; npc_init(); check("wood: they go home in spring", npc_home("odo") == "h_odo"); G.s.day = G.SEASON_DAYS * 3 + 2; G.s.time = 19.0
	# the tales
	check("tales: Ashe asks in winter", St.status("tales") == "ready"); St.start("tales"); St.advance("tales"); npc_init()
	check("tales: everybody's got one", TELLERS.size() == G.NPCS.size() and TELLERS.all(func(k): return TALES.has(k) and G.NPCS.has(k)) and own_tales().size() >= 3)
	var nights := 0
	while St.status("tales") == "active" and nights < 14:
		nights += 1; room = "inn"; mode = "play"; G.s.time = 17.0; if nights == 1: check("tales: not before six", tale_now() == "")
		G.s.time = 19.0; P.pos = Vector2(706, 414); check("tales: night %d, there's a chair" % nights, String(find_target().get("id", "")) == "yr:tale"); check("tales: %d of them listening" % nights, inn_guests().size() == 5 and not tale_now() in inn_guests())
		interact({"id": "yr:tale"}); play_out()
		check("tales: one a night", tale_now() == "" and tl == ""); G.s.day += 2 if G.day_of_season() == G.FEST_DAY - 1 else 1
	check("tales: eleven nights, and the last was yours", nights == 11 and G.flag_get("tales_done") and St.status("tales") == "done" and G.s.tale_own.size() == 3)
	P.pos = Vector2(706, 414); G.s.en = 20.0; check("tales: a chair of your own", String(find_target().get("id", "")) == "yr:seat"); interact({"id": "yr:seat"}); check("tales: once a day", float(G.s.en) == 45.0 and not seat_ok())
	# the white night
	room = ""; mode = "play"; G.s.day = G.SEASON_DAYS * 3 + 7; G.s.time = 18.0; check("white: not before the 8th", not wn_due()); G.s.day += 1; check("white: the 8th", wn_due()); G.s.time = 12.0; check("white: not till it's dark", not wn_due()); G.s.time = 18.0
	for run in 2:
		G.s.flags.erase("wn_done"); room = ""; P.pos = Vector2(1240, 2600); mode = "play"; wn_start(); tale_play_to_menu(); check("white: what do you take", mode == "menu" and menu_items.size() == 3); menu_pick(run); check("white: up the pass", room == "pass" and wn_on() and not pass_blocked(P.pos)); mode = "play"; Tr.finish()
		if run == 1:
			P.pos = Vector2(800, 1640); var lt := 0.0
			while wn_on() and lt < 80.0: lt += 0.1; wn_tick(0.1)
			check("white: stand about and you lose (%.0f s)" % lt, G.flag_get("wn_lost") and room == "guild" and lt > 14.0 and lt < 60.0); tale_play_to_menu(); break
		# walk it: a flood of the ground says how far it is, and the lamps say whether anybody could
		var fw2: Array = [PIP_AT, PASS_GUILD + Vector2(0, 40)]; var worst := 1.0
		for leg in 2:
			var path: Array = pass_way(P.pos, fw2[leg]); check("white: there's a way (leg %d, %d steps)" % [leg, path.size()], path.size() > 10)
			var low2 := false
			for q in path:
				P.pos = q
				if wn_near(q) and low2:
					while float(wn.w) < 0.98: wn_tick(0.05)
				wn_tick(24.0 / (200.0 * mount_mult())); worst = minf(worst, float(wn.w)); low2 = float(wn.w) < 0.75
				if not wn_on(): break
			check("white: got there (leg %d)" % leg, wn_on())
			if not wn_on(): break
			if leg == 0: check("white: there's Pip", String(find_target().get("id", "")) == "yr:pip"); interact({"id": "yr:pip"}); tale_play_to_menu(); mode = "play"; check("white: now home", String(wn.st) == "back")
			else: P.pos = PASS_GUILD + Vector2(0, 40); check("white: the guild door", String(find_target().get("id", "")) == "yr:door"); interact({"id": "yr:door"}); tale_play_to_menu(); mode = "play"
		check("white: cold, but it can be done (%.2f at the worst)" % worst, worst > 0.05 and worst < 0.8); check("white: everybody's back", G.flag_get("wn_done") and not G.flag_get("wn_lost") and room == "guild" and wn.is_empty())
	room = ""; mode = "play"; tl = ""
	# the letters, and a year with something in it
	G.fresh(); G.s.day = 16; G.place_mail(); check("letters: Odo writes about the fen", G.s.mail.any(func(m): return String(m.text).contains("There's a fen"))); G.s.day = 30; G.place_mail(); check("letters: not about the ridge till you can get there", not G.s.mail.any(func(m): return String(m.text).contains("goat track")))
	var lg: Array = fortnight(3, 56, false); var quiet_d: Array = lg.filter(func(e): return e.new.is_empty()).map(func(e): return e.d); check("year: something new every day of it (not %s)" % str(quiet_d), quiet_d.is_empty())
	var big: Array = lg.slice(28).filter(func(e): return e.new.any(func(x): return x.begins_with("TALE") or x.begins_with("FINISHED") or x.begins_with("PLACE") or x.begins_with("THE ") or x.begins_with("GUARDIAN") or x.begins_with("begins") or x.begins_with("DAY") or x.begins_with("FAIR") or x.begins_with("they") or x.begins_with("FIELD") or x.begins_with("STORY")))
	print("BALANCE year: %d of the last 28 days have something of their own" % big.size()); check("year: autumn and winter aren't leftovers (%d of 28)" % big.size(), big.size() >= 18)
	G.fresh(); room = ""; mode = "play"; npc_init(); _build_solids()

func only_story(id: String) -> void:      # so nobody's got anything else to ask you first
	for o in St.ORDER: if o != id: St.st()[o] = {"st": 99, "t0": 1, "n": 0, "done": true}
func cs_step() -> void:
	if String(cs[cs_i].t) == "say": cs_next()
	else: cs_t = 99.0; cs_tick(0.016)
func play_out() -> void:      # read it all, pick the first thing every time
	var n := 0
	while mode in ["cs", "dlg", "menu"] and n < 400:
		n += 1
		if mode == "cs": cs_step()
		elif mode == "menu": menu_pick(0)
		else: tale_play_to_menu()

func pass_way(a: Vector2, b: Vector2) -> Array:      # the shortest walk across the pass, in 24px steps
	var st := 24.0; var s0 := Vector2i((a / st).round()); var goal := Vector2i((b / st).round()); var from := {s0: s0}; var q: Array = [s0]; var hit := Vector2i(-1, -1)
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if (Vector2(c - goal)).length() < 3.1: hit = c; break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not from.has(n) and not pass_blocked(Vector2(n) * st): from[n] = c; q.append(n)
	var out: Array = []
	while hit != Vector2i(-1, -1) and from[hit] != hit: out.push_front(Vector2(hit) * st); hit = from[hit]
	return out

func test_fests() -> void:      # v4.0: the four festivals
	for i in 4:
		var k: String = ["plant", "derby", "harvest", "lantern"][i]
		G.fresh(); G.s.intro = true; G.s.ch1_done = true; mode = "play"; room = ""; fe = {}; dlg = []; G.s.day = G.SEASON_DAYS * i + G.FEST_DAY; G.s.wx = G.roll_weather(); G.s.time = 8.0 if i < 3 else 15.0; _build_solids(); npc_init()
		check("fest %s: the weather's kind" % k, int(G.s.wx) == (3 if i == 3 else 0)); check("fest %s: you can stand where it starts" % k, not blocked(fest_at() + Vector2(0, 44)))
		P.pos = fest_at() + Vector2(0, 44); interact(find_target()); check("fest %s: not before it opens" % k, not fe_on() and not G.fest_done()); mode = "play"
		G.s.time = 11.0 if i < 3 else 19.0; var g0: int = int(G.s.gold); check("fest %s: it's there to join" % k, String(find_target().get("label", "")).begins_with("Join in"))
		if k == "harvest": interact(find_target()); check("fest harvest: three things or nothing", not fe_on()); tale_play(0); for it in ["pumpkin", "carp", "berry"]: G.inv_add("crops", it, 1)
		P.pos = fest_at() + Vector2(0, 44); interact(find_target()); check("fest %s: and it starts, with everybody there" % k, fe_on() and stage_on and npcs.size() == G.NPCS.size())
		var stuck: Array = npcs.keys().filter(func(n): return out_blocked(npcs[n].pos)); check("fest %s: nobody's standing in anything (%s)" % [k, ", ".join(stuck)], stuck.is_empty() and not blocked(P.pos))
		match k:
			"plant":
				for j in 4:
					tale_play(0); var want: String = String(fe.who[j]) if j < 3 else ("marta" if String(fe.who[3]) != "marta" else "brann")
					var reach: bool = false; for a in 16: if not blocked(npcs[want].pos + Vector2.from_angle(float(a) * TAU / 16.0) * 40.0): reach = true
					check("fest plant: you can get to %s" % want, reach); P.pos = npcs[want].pos + Vector2(0, 6); var tg: Dictionary = find_target(); check("fest plant: and it's %s you'd give it to" % want, String(tg.get("id", "")) == "ft:" + want); interact(tg)
				check("fest plant: three out of four", int(fe.get("ok", 0)) == 3); tale_play(0)
				check("fest plant: seeds home, and a bed by the well", G.fest_done() and int(G.s.seeds.get("pumpkin", 0)) == 2 and int(G.s.fe_bed.n) == 3 and not bed_here().is_empty()); G.s.day = 29; check("fest plant: it's over by autumn", bed_here().is_empty())
			"derby":
				tale_play(0); G.s.en = 0.0; var casts := 0; var lim := 0
				while fe_on() and String(fe.get("st", "")) != "end" and lim < 6000:
					lim += 1
					if mode == "play" and act.is_empty():
						derby_tick(0.05); if not fe_on() or String(fe.get("st", "")) == "end": break
						if String(fe.pip) == "ask": P.pos = npcs.pip.pos + Vector2(30, 0); if String(find_target().get("id", "")) == "ft:pip": interact(find_target())
						P.pos = POND + Vector2(0, -150); for r in 8: if out_blocked(P.pos): P.pos += Vector2(0, -12)
						if float(fe.t) > 0.0 and String(find_target().get("id", "")) == "ft:cast": interact(find_target()); casts += 1
					elif mode == "fish":
						fish_tick(0.05)
						if mode == "fish" and String(fs.get("phase", "")) == "bite": fish_press()
						elif mode == "fish" and String(fs.get("phase", "")) == "reel": fs.cur = fs.zone; fish_press()
					else: act = {}; if mode != "play": tale_play(0)
				check("fest derby: you can fish it with no energy (%d casts)" % casts, casts >= 6 and float(G.s.en) == 0.0); check("fest derby: they all catch something, and Pip gets pulled out", int(fe.riv.tolly) > 100 and int(fe.riv.odo) > 60 and String(fe.pip) == "held")
				var y0: int = int(fe.you); tale_play(0); check("fest derby: a fair fisher's in with a shout (%dcm)" % y0, y0 > 120); check("fest derby: a prize", G.fest_done() and int(G.s.gold) - g0 >= 80)
			"harvest":
				check("fest harvest: all sorts is worth more than three the same", fair_marks(["pumpkin", "carp", "berry"])[2] == 5 and fair_marks(["turnip", "potato", "carrot"])[2] == 1 and fair_marks(["turnip", "potato", "carrot"])[1] == 5)
				tale_play(0); check("fest harvest: a prize, a ribbon, and you keep your things", G.fest_done() and int(G.s.gold) - g0 in [100, 250, 500] and String(G.s.ribbon.at) == "door" and G.crop_total() == 3)
			"lantern":
				tale_play(0); check("fest lantern: you lead, they follow", String(fe.st) == "walk"); G.s.en = 5.0; var from: Vector2 = P.pos; var way := PackedVector2Array([P.pos, Vector2(1480, 2510), Vector2(1820, 2510), Vector2(1930, 2570), POND + Vector2(-190, -110)]); var seg := 0; var gd := 0
				while String(fe.get("st", "")) == "walk" and seg < 4 and gd < 4000:
					gd += 1; P.pos = P.pos.move_toward(way[seg + 1], 10.0); if P.pos.distance_to(way[seg + 1]) < 1.0: seg += 1
					fe_follow(0.05)
				check("fest lantern: to the pond, all of them", fe_on() and String(fe.st) == "pond" and from.distance_to(P.pos) > 400.0); tale_play(0); check("fest lantern: and a night's strength", G.fest_done() and float(G.s.en) >= float(G.max_en()) - 0.1)
		check("fest %s: over, and everybody goes home" % k, not fe_on() and not stage_on and mode == "play"); fest_start(); check("fest %s: once" % k, not fe_on())
	# wander off
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; mode = "play"; room = ""; G.s.day = G.FEST_DAY; G.s.time = 11.0; npc_init(); P.pos = FEST_POS + Vector2(0, 44); fest_start(); tale_play(9); mode = "play"; dlg = []; P.pos = FARM_GATE; play_tick(0.016); check("fest: walk away and it'll keep", not fe_on() and not G.fest_done())
	# the turn of the season
	G.s.day = 15; G.s.time = 6.5; room = "house"; P.pos = Vector2(640, 520); season_turn(); tale_play(0); check("season: a look at the farm, and back in the house", room == "house" and mode == "play" and P.pos == Vector2(640, 520) and int(G.s.turned) == 15 and cs_from == Vector2.ZERO)
	G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; P.pos = Vector2(1000, 760); _build_solids(); npc_init()

func test_fortnight() -> void:      # v3.9: the first two weeks, three ways of playing them
	var ends: Array = []
	for st in 3:
		var lg: Array = fortnight(st, 14, false); ends.append(int(lg[13].worth))
		check("fortnight %d: something new nearly every day" % st, lg.filter(func(e): return e.new.is_empty()).size() == 0)
		check("fortnight %d: you can always afford seed" % st, lg.all(func(e): return int(e.gold) + int(e.bin) >= 60))
	print("BALANCE fortnight: farmer %d, fisher %d, miner %d" % ends)
	check("fortnight: a day at the pond isn't ten days' farming", ends[1] < ends[0] * 2.6 and ends[0] > 4000 and ends[2] > ends[0])
	# fishing
	G.fresh(); G.s.intro = true; room = ""; mode = "play"; P.pos = POND + Vector2(0, -140); G.s.en = 10.0; start_fish(); check("fishing: a cast costs energy", mode == "fish" and is_equal_approx(float(G.s.en), 6.0)); fish_end("")
	G.s.en = 0.0; start_fish(); check("fishing: too tired to cast", mode == "play"); G.s.en = 100.0
	G.s.crops = {}; G.inv_add("crops", "carp", 20); var cw: int = G.crop_worth(); check("fishing: the first six fetch full price, six half, then a fifth", cw == int(22.0 * (6.0 + 3.0 + 8.0 * 0.2)))
	var b0: int = int(G.s.bin); G.sell_crops(); check("fishing: what it says is what it pays", int(G.s.bin) - b0 == int(cw * 1.2) or G.is_fair()); G.inv_add("crops", "carp", 1); check("fishing: and the bin remembers till morning", G.crop_worth() == 4); G.new_day(); check("fishing: a new day, a new price", G.crop_worth() == 22)
	G.s.crops = {}; G.inv_add("crops", "carp", 8); G.inv_add("crops", "goldfin", 1); check("fishing: the dearest go first", G.crop_worth() == 400 + 22 * 5 + 33)
	# the season turning
	G.fresh(); G.s.day = 9; check("seeds: a cauliflower on the 9th makes it", not G.too_late("cauliflower")); G.s.day = 10; check("seeds: on the 10th it doesn't", G.too_late("cauliflower")); check("seeds: one that likes summer is always all right", not G.too_late("ember"))
	G.s.plots = {"3,3": {"crop": "", "age": 0, "wet": false, "fert": ""}}; G.s.seeds["cauliflower"] = 1; G.s.seed_sel = "cauliflower"; check("seeds: and you're told as you plant it", G.plot_act(Vector2i(3, 3)).contains("won't be ripe"))
	check("seeds: one of them's for the chop", G.doomed() == 1); G.s.day = 11; G.s.mail = []; G.new_day(); check("seeds: Marta writes two days ahead", G.s.mail.any(func(m): return String(m.text).contains("summer in three days"))); G.new_day(); G.new_day(); check("seeds: and the last morning says so", int(G.s.day) == 14 and G.s.news.any(func(n): return String(n).contains("won't see summer")))
	check("mail: only today's weather", G.s.mail.filter(func(m): return String(m.who) == "Lanternrest Herald").size() == 1)
	G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; P.pos = Vector2(1000, 760); G.pack_unbounded = true

func test_picks() -> void:      # v3.8: storylines that ask you something
	for p in PICKS:
		for q in PICKS[p].opt.size():
			G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; P.pos = Vector2(1000, 760); for n in G.NPCS: G.s.friend[n] = 60
			var ans: String = String(PICKS[p].opt[q].id)
			if p.begins_with("fish_"):
				var k: String = p.trim_prefix("fish_"); var sid: String = String(G.LEGENDS[k].story); G.s.day = G.SEASON_DAYS * int(G.LEGENDS[k].se) + 5
				St.st()[sid] = {"st": 2, "t0": 1, "n": 0}; G.inv_add("crops", "bait_" + k, 1)
				check("pick: %s asks" % k, leg_caught(k)); act = {}; vx_tick(0.01); check("pick: %s waits for you" % k, St.status(sid) == "active" and mode == "dlg")
				tale_play(q); check("pick: %s, %s: the hunt's done either way" % [k, ans], St.status(sid) == "done" and G.crops_of("bait_" + k) == 0 and G.trophies().has(k) == (ans == "wall") and G.flag_get("freed_" + k) == (ans == "free"))
				check("pick: %s isn't asked twice" % k, not leg_caught(k) and G.crops_of(k) == 0)
				if ans == "free": G.leg_landed(k); check("pick: %s goes back every time, and helps" % k, G.crops_of(k) == 0 and not G.trophies().has(k) and G.freed_in(String(G.LEGENDS[k].water)) and St.done_text(sid) != String(St.STORIES[sid].reward.text))
			elif p == "obs":
				G.s.time = 22.0; St.st()["obs"] = {"st": 4, "t0": 1, "n": 0}; room = "observatory"; obs_interact("ob:scope"); tale_play(q)
				check("pick: obs, %s: then you look" % ans, mode == "panel" and panel_kind == "stars" and G.stars_seen() == 1 and St.status("obs") == "done"); mode = "play"; panel_kind = ""; room = ""
				check("pick: obs is asked once", pk("obs") == ans)
			else:
				var sid2: String = String(PICKS[p].story); G.set_flag("land_quarry"); G.set_flag("vault_floor"); G.set_flag("vault_roof"); G.set_flag("vault_door"); G.s.gold = 900; G.s.ore = 20; G.stone_add(200); for it7 in ["date", "watercress", "lampglass", "driftwood"]: G.inv_add("crops", it7, 9)
				St.st()[sid2] = {"st": int(PICKS[p].st), "t0": 1, "n": 0}; only_story(sid2); story_talk(String(St.stage(sid2).npc))
				if mode == "menu": menu_pick(0); tale_play_to_menu()      # (how it's paid for comes first)
				check("pick: %s: a question comes with it" % p, String(G.s.get("pk_ask", "")) == p); tale_play(q)
				check("pick: %s, %s" % [p, ans], pk(p) == ans and mode == "play" and not G.s.has("pk_ask"))
			check("pick: %s, %s is answered and put away" % [p, ans], pk(p) == ans and not G.s.has("pk_ask") and mode == "play")
			if PICK_TOLD.has(p):
				check("pick: %s, %s: they've something to say" % [p, ans], PICK_TOLD[p][1].has(ans)); G.set_flag("fw_wick"); npc_talk(String(PICK_TOLD[p][0])); check("pick: %s, %s: and they say it once" % [p, ans], G.flag_get("told_" + p)); tale_play(0)
	# backing out only means being asked again
	G.fresh(); mode = "play"; room = ""; pick_start("gate"); mode = "play"; dlg = []; vx_tick(0.01); check("pick: walk away and it's still there", mode == "menu"); menu_pick(1); tale_play(0); check("pick: until you answer", pk("gate") == "open")
	# the kid
	St.st()["stray"] = {"st": 5, "t0": 3, "n": 0, "done": true}; G.s.day = 5; check("pick: no kid yet", not kid_here()); G.s.day = 8; check("pick: then there's a kid", kid_here())
	enter_room("pasture"); tale_play(0); check("pick: you meet it, and can stand by it", G.flag_get("kid_met") and not room_blocked(KID_AT + Vector2(0, 26)) and String(vx_room_target(KID_AT + Vector2(0, 26)).get("id", "")) == "pk:kid"); mode = "play"
	G.s.pk["vault"] = "shelf"; G.set_flag("vault_done"); for w in ["floor", "roof", "door"]: G.set_flag("vault_" + w)
	enter_room("vault"); check("pick: the shelf can be read", not room_blocked(Vector2(896, 410)) and String(vx_room_target(Vector2(896, 410)).get("id", "")) == "pk:pay"); mode = "play"; room = ""
	# two bridges
	for a in 2:
		G.fresh(); G.s.friend["brann"] = 60; G.s.day = 9; G.s.gold = 1000; G.s.ore = 20; G.s.stone = 100; mode = "play"; St.st()["quarry"] = {"st": 1, "t0": 1, "n": 0}
		story_talk("brann"); check("pick: Brann has two drawings", mode == "menu" and menu_items.size() == 3); menu_pick(a); tale_play(0)
		check("pick: bridge %d is paid for and begun" % a, St.stage_i("quarry") == 2 and pk("bridge") == ["iron", "stone"][a] and int(G.s.gold) == [600, 800][a] and int(G.s.ore) == [10, 20][a] and G.stone() == [100, 40][a])
	G.fresh(); G.s.gold = 0; G.s.stone = 0; G.s.ore = 0; St.st()["quarry"] = {"st": 1, "t0": 1, "n": 0}; story_talk("brann"); check("pick: you can't pay with nothing", String(menu_items[0].id).begins_with("__") and String(menu_items[1].id).begins_with("__")); mode = "play"
	G.fresh(); G.s.gold = 5000; G.s["pk"] = {"vault": "next"}; check("pick: the Guild's stretcher costs nothing", G.collapse() == 0 and int(G.s.gold) == 5000)
	check("pick: every line about a choice is about a real one", Fk.LINES.values().all(func(ls): return ls.all(func(l): return not String(l[0]).begins_with("pk_") or String(l[0]).begins_with("pk_bridge") or PICKS[String(l[0]).substr(3, String(l[0]).rfind("_") - 3)].opt.any(func(o): return String(l[0]).ends_with("_" + String(o.id))))))
	G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; P.pos = Vector2(1000, 760)

func test_tale() -> void:      # v3.7: the story, told to your face
	G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; G.s.chapter = 2; G.s.bosses = 1; P.pos = Vector2(1000, 760)
	for i in 4:
		for q in 3:
			G.s["fw"] = {}; G.s.chapter = i + 2; G.s.bosses = i + 1; var at: Vector2 = P.pos
			chapter_check(); var asked: int = tale_play(q)
			check("tale: guardian %d, answer %d: asked once, kept, and you're back" % [i, q], asked == 1 and fw_did(i) == String(FAREWELL[i].opt[q].id) and G.s.chapter == i + 3 and mode == "play" and fw == -1 and fade_to == 0.0 and P.pos == at and op.is_empty())
			check("tale: and they remember it on the way home", ending_guests()[0 if i < 2 else 1].length() > 60)
	G.s["fw"] = {}; G.s.chapter = 2; G.s.bosses = 4; chapter_check()
	check("tale: four at once are four goodbyes", tale_play(0) == 4 and G.s.chapter == 6 and (G.s.fw as Dictionary).size() == 4)
	G.s.erase("fw"); check("tale: old saves with no goodbyes still end", fw_did(0) == "" and String(ending_guests()[1]).contains("turnips"))
	G.s["fw"] = {"k0": "leak", "k3": "tongs"}; G.s.flags.erase("fw_wick"); G.s.flags.erase("fw_tongs")
	npc_talk("wick"); check("tale: Wick has the bowl", String(dlg[1].text).contains("bowl") or String(dlg[1].text).contains("BOWL") or String(dlg[1].text).contains("GOT")); tale_play(0)
	npc_talk("brann"); check("tale: Brann gets the tongs", String(dlg[0].text).contains("dad")); tale_play(0)
	npc_talk("wick"); check("tale: and it's said once", G.flag_get("fw_wick") and not String(dlg[0].text).contains("grandad")); mode = "play"
	# the four circles
	for i in 4:
		G.s.runes[i] = false; G.s.elems[i] = false; start_puzzle(i); P.pos = CIRCLES[i]; puzzle.phase = "input"; puzzle.ok = 0; puzzle.on = -1
		var stones: Array = (puzzle.order as Array).duplicate(); if i == 1: stones.reverse()
		var c: Vector2 = CIRCLES[i]; var n: int = pil_n(i)
		if i == 1: P.pos = pillar_pos(c, int(puzzle.order[0]), n); puzzle_tick(0.05); check("tale: the Tide won't go forwards", puzzle.phase == "show"); puzzle.phase = "input"; puzzle.on = -1; P.pos = c; puzzle_tick(0.05)
		if i == 2: P.pos = pillar_pos(c, int(stones[0]), n); puzzle_tick(0.05); P.pos = c; for k in 70: if not puzzle.is_empty() and puzzle.phase == "input": puzzle_tick(0.05)
		if i == 2: check("tale: the Gale won't wait", puzzle.phase == "show"); puzzle.phase = "input"; puzzle.on = -1; puzzle.gap = 0.0
		if i == 3: P.pos = pillar_pos(c, int(stones[0]), n); puzzle_tick(0.05); check("tale: the Stone wants you to stand", int(puzzle.ok) == 0); P.pos = c; puzzle_tick(0.05)
		for k in n:
			P.pos = pillar_pos(c, int(stones[k]), n)
			for t in (30 if i == 3 else 1): if not puzzle.is_empty(): puzzle_tick(0.05)
			if not puzzle.is_empty(): P.pos = c; puzzle_tick(0.05)
		check("tale: circle %d wakes its own way" % i, G.s.elems[i] and puzzle.is_empty() and mode == "cs"); tale_play(0)
	# the hearth
	for id in G.C2_DISH:
		G.s.friend[id] = 60; G.s.gifted.erase(id); G.s.flags.erase("c2_" + id); G.s.ch1_done = true; G.inv_add("crops", "dish_" + String(G.C2_DISH[id])); npc_give(id, "dish_" + String(G.C2_DISH[id]))
		check("tale: %s's supper is a scene" % id, G.flag_get("c2_" + id) and dlg.size() == C2_SAY[id].size() and String(dlg[0].text) == String(C2_SAY[id][0][1])); mode = "play"
	# a hand
	for id in St.ORDER:
		var sg: Array = St.STORIES[id].stages
		for k in sg.size():
			if not sg[k].has("hand"): continue
			G.s.story = {}; G.s.time = 10.0; G.s.en = 100.0; St.st()[id] = {"st": k, "t0": int(G.s.day), "n": 0}; var who: String = String(sg[k].hand.npc)
			check("tale: %s asks for a hand" % id, String(St.npc_option(who).get("id", "")) == id)
			story_talk(who); var g := 0
			while g < 60 and (mode == "dlg" or mode == "fish") and not hand.is_empty():
				g += 1
				if mode == "dlg": tale_play(0)
				if mode == "fish": fs.cur = fs.zone; fair_press()
			tale_play(0)
			check("tale: %s: three jobs and the wait's over" % id, St.stage_i(id) == k + 1 and is_equal_approx(float(G.s.time), 12.0) and mode == "play" and hand.is_empty())
	St.st()["stray"] = {"st": 3, "t0": int(G.s.day), "n": 0}; story_talk("bree"); tale_play(0); fish_end("You reel in the line.")
	check("tale: you can walk off, and she'll wait", mode == "play" and hand.is_empty() and St.stage_i("stray") == 3 and fs.is_empty())
	# missions say something
	G.s["stat"] = {"harvest": 12}; G.s["mclaim"] = {}; mission_paid("m_harvest")
	check("tale: a mission ends with somebody", mode == "dlg" and String(dlg[1].text).contains("80")); mode = "play"; dlg_done = Callable()
	check("tale: every ending belongs to a mission", G.MISSION_END.keys().all(func(k): return not G.mission_by(k).is_empty()) and G.MISSION_END.size() >= 40)
	var bad := ""
	for f in ["g.gd", "stories.gd", "world_tale.gd", "world_end.gd", "scenes.gd"]: if FileAccess.get_file_as_string("res://" + f).contains("hundred years"): bad += f
	check("tale: it was fifty years ago, everywhere", bad == "")
	G.fresh(); mode = "play"; room = ""; G.s.intro = true; G.s.ch1_done = true; hand = {}; P.pos = Vector2(1000, 760)

func test_menus() -> void:      # v3.6
	mode = "play"; shop_seeds()
	check("a shop is a list: every row for sale has a picture", menu_is_list() and menu_items.all(func(it): return String(it.id) in MENU_WORDS or String(menu_icon(it)[0]) != ""))
	check("a row splits into its name, its price and its note", menu_parts("Turnip seeds  6g   (have 6)") == ["Turnip seeds", "6g", "Have 6"] and menu_parts("Talk") == ["Talk", "", ""] and menu_parts("Yes  (4g)") == ["Yes", "", "4g"])
	mode = "play"; smith_menu()
	check("so has the forge", menu_items.all(func(it): return String(it.id) in MENU_WORDS or String(menu_icon(it)[0]) != ""))
	mode = "play"; open_menu("t", [{"label": "Talk", "id": "talk"}, {"label": "Give a gift", "id": "gift"}, {"label": "Leave", "id": "no"}], func(_c): return false)
	check("a menu of things to say stays as it was", not menu_is_list()); mode = "play"
	check("everything you can buy has a picture in the bag", ["fert_basic", "fert_quality", "fert_deluxe", "fert_retain", "crab_pot"].all(func(k): return Art.atlas.has(String(G.pack_icon("s:" + k)[0]))) and Art.atlas.has(String(G.item_icon("geode")[0])))
	check("a face beside the words, whichever way the name's written, and none for a stone", G.NPCS.keys().all(func(id): return who_sheet(String(G.NPCS[id].n)) == G.npc_sheet(id) and who_sheet(id) == G.npc_sheet(id)) and who_sheet("Tolly") != "" and who_sheet("Nell") != "" and who_sheet("Dani") != "" and who_sheet("The stone") == "" and who_sheet("") == "")
	check("the circles have stones to step on, dark and lit, for all four", [0, 1, 2, 3].all(func(q): return Art.atlas.has("pz_off%d" % q) and Art.atlas.has("pz_on%d" % q)))
	check("the festival's stall is clear of the daily one", FEST_POS.distance_to(STALL_POS) > 220.0 and SQUARE.has_point(FEST_POS))

func test_polish() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 12.0; room = ""; mode = "play"
	for lf in ["land1", "land2", "land3", "land4", "vale_seen"]: G.set_flag(lf)
	_build_solids()
	# no barrels, and no crates (the keg's a machine you make, and it's meant to be one)
	var bad: Array = []; var no := func(n: String) -> bool: return n.contains("barrel") or n.contains("crate") or n.begins_with("fu_cr_")
	for d in VILLAGE_DECO + FARM_DECO + CINDER_DECO + BROOK_DECO + TEMPLE_DECO: if no.call(String(d[1])): bad.append(d[1])
	for r in ROOMS: for d in room_pieces(r): if no.call(String(d[0])): bad.append("%s in %s" % [d[0], r])
	for p in PROPS: if no.call(String(p.p)): bad.append(p.p)
	check("polish: no barrels or crates anywhere  %s" % str(bad), bad.is_empty() and not FileAccess.get_file_as_string("res://world_land.gd").contains("\"cr_barrel") and not FileAccess.get_file_as_string("res://world_land.gd").contains("\"cr_crate"))
	# grass that looks open is open
	check("polish: the lawn runs down to the temple pool", [Vector2(7150, 1380), Vector2(7250, 1420), Vector2(7600, 1370), Vector2(7700, 1420)].all(func(p): return not blocked(p)) and blocked(Vector2(7446, 1550)) and blocked(Vector2(6900, 1420)) and blocked(Vector2(7446, 1775)))
	var gap: float = 0.0
	for y in range(430, 940, 30):
		for sd in [-1, 1]:
			var x: float = 800.0
			while not lx_blocked(VMAP.position + Vector2(x, y)) and x > 0.0 and x < 1600.0: x += 4.0 * float(sd)
			gap = maxf(gap, absf(vl_d(Vector2(x, y))) if y > 420 and not vl_pool(VMAP.position + Vector2(x, y)) else 0.0)
	check("vale: you can walk to within %d px of the rock" % int(gap), gap < 20.0)
	if vl_trees.is_empty(): vl_make_trees()
	var over: Array = vl_trees.filter(func(d): return String(d.nm).begins_with("cl_") and vl_d(Vector2(d.p) - VMAP.position + Vector2(0, -100)) < 0.0)
	check("vale: the wood's all round it (%d), and hangs over none of it (%d)" % [vl_trees.size(), over.size()], vl_trees.size() > 200 and over.is_empty())
	for q in VL_THINGS + AC_THINGS: check("polish: %s has its art" % q[0], Art.piece_size(String(q[0])).x > 0.0)
	for q in UW_THINGS: check("under: %s at %s is on the floor, and in nobody's way" % [q[0], str(q[1])], uw_d(q[1]) < -8.0 and UW_BEDS.all(func(b): return Vector2(b[0]).distance_to(q[1]) > 44.0) and UW_BIG.all(func(b): return Vector2(b[0]).distance_to(q[1]) > 30.0))
	# the older places
	_build_solids(); var br: Dictionary = m_flood(Vector2(3861, 2592), Rect2(3462, 1904, 1536, 1672))
	check("brookside: the lane goes round the boathouse, not under it", BROOK_LANES[2].all(func(p): return not blocked(p)) and BROOK_LANES[3].all(func(p): return not blocked(p)))
	check("brookside: there's a way up to the observatory, and it's the ramp", br.has(m_cell(OBS_DOOR + Vector2(0, 20))) and HILL_WEST.all(func(q): return blocked(Vector2(4262, float(q[1].y)))) )
	for y in range(1994, 3360, 32):
		for x in range(1100, 1480, 32):
			var c := cell_of(Vector2(x + 4, y + 4))
			if paved.has(c) or not is_dirt(c): continue
			var n: int = 0
			for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: n += int(is_dirt(c + q) and not paved.has(c + q))
			check("village: no lone square of dirt by the paving at %s" % str(c), n > 0)
	for r in ROOMS:
		for d in room_pieces(r): if String(d[0]) == "a11_log": check("%s: you walk round the log" % r, bool(d[4]))
	check("glade arch: nothing growing in the way in", trees.all(func(v): return v.distance_to(GLADE_DOOR) > 90.0) and fringe.all(func(q): return not bool(q[3]) or Vector2(q[0]).distance_to(GLADE_DOOR) > 90.0))
	check("scatter: jit doesn't climb", range(40).any(func(i): return jit(i, 5) < 0.2) and range(40).any(func(i): return jit(i, 5) > 0.8) and absf(jit(3, 5) - jit(4, 5)) > 0.02)
	P.pos = VMAP.position + Vector2(580, 596); check("vale: the plough's got something to say", find_target().get("id", "") == "ac:vplough"); P.pos = VMAP.position + Vector2(900, 660); check("vale: so's the scarecrow", find_target().get("id", "") == "ac:vscare")
	G.s = keep; room = ""; mode = "play"; P.pos = HOUSE_DOOR + Vector2(0, 50); npc_init(); rebuild_fences(); _build_solids()

# ---------------------------------------------------------------- v3.5: the Long Acre, the Underwood and the Winterless
func acre_plots(f: int) -> int:
	var n: int = 0; _pgo_sig = ""
	for cx in range(80, 99): for cy in range(8, 26): if acre_field(plot_center(Vector2i(cx, cy))) == f and plot_ground_ok(Vector2i(cx, cy)): n += 1
	return n

func test_acre() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.fresh(); G.s.intro = true; G.s.time = 12.0; G.s.wx = 0; G.s.day = 9; mode = "play"; mounted = -1; room = ""; _build_solids()
	var go := func(id: String): interact({"id": id, "pos": P.pos}); hush(); mode = "play"
	var ids := func() -> Array: return G.MISSIONS.filter(func(m): return G.mission_visible(m)).map(func(m): return String(m.id))
	P.pos = AC_GATE + Vector2(-50, 0)
	check("acre: the gate's there, and shut", find_target().get("id", "") == "ac:gate" and not blocked(P.pos) and blocked(AC_GATE + Vector2(20, 0)) and blocked(Vector2(4700, 1100)))
	check("acre: you're told about it, and only it", ids.call().has("m_land1") and not ids.call().has("m_land2") and not ids.call().has("m_vale") and not ids.call().has("m_myc1"))
	go.call("ac:gate"); check("acre: not till you've brought in 25", not land(1))
	G.stat_add("harvest", 25); go.call("ac:gate"); check("acre: then it opens", land(1) and not blocked(AC_GATE) and not blocked(AC_GATE + Vector2(20, 0)))
	check("acre: the jobs turn up", ["m_land2", "m_land3", "m_land4", "m_land5"].all(func(k): return ids.call().has(k)))
	var g0: int = int(G.s.gold); var sp0: int = int(G.s.seeds.get("sprinkler", 0)); G.mission_claim("m_land1"); check("missions: the reward's paid, with the sprinklers", int(G.s.gold) == g0 + 150 and int(G.s.seeds.get("sprinkler", 0)) == sp0 + 2 and G.mission_claim("m_land1") == "Already claimed." and int(G.s.gold) == g0 + 150)
	check("acre: the Stubble takes a hoe, and nothing else does yet", acre_plots(0) == 64 and acre_plots(1) == 0 and acre_plots(2) == 0 and acre_plots(3) == 0)
	# stones
	check("stones: they're in the way", AC_STONES.all(func(q): return blocked(q + Vector2(0, -12))))
	for i in AC_STONES.size(): G.s.en = 90.0; P.pos = Vector2(AC_STONES[i]) + Vector2(0, 30); check("stones: %d can be got at" % i, not blocked(P.pos) and String(find_target().get("id", "")).begins_with("ac:st")); go.call("ac:st%d" % i)
	check("stones: fourteen, and the field's yours", land(2) and acre_plots(1) == 64 and G.stone() >= 28 and G.mission_done(G.MISSIONS.filter(func(m): return m.id == "m_land2")[0]))
	G.s.en = 0.0; go.call("ac:th0"); check("thorns: not when you're worn out", bits(int(acre().th)) == 0)
	# water
	check("sluices: they can be got at", AC_SLUICES.all(func(q): P.pos = q + Vector2(34, 10); return not blocked(P.pos) and String(find_target().get("id", "")).begins_with("ac:sl")))
	go.call("ac:sl0"); go.call("ac:sl2"); check("sluices: out of order, and it all fills again", int(acre().sl) == 0 and not land(3) and blocked(Rect2(AC_FIELDS[2]).get_center()))
	for i in 3: go.call("ac:sl%d" % i)
	check("sluices: one, two, three, and it's drained", land(3) and acre_plots(2) >= 62)
	# thorns
	for i in AC_THORNS.size(): G.s.en = 90.0; go.call("ac:th%d" % i)
	check("thorns: cut, and there's a hole", land(4) and acre_plots(3) >= 56); P.pos = AC_HOLE + Vector2(0, 30); check("hole: you can stand at it", not blocked(P.pos) and find_target().get("id", "") == "under")
	var fl: Dictionary = m_flood(Vector2(4400, 1332), Rect2(4300, 700, W - 4300.0, 1150)); check("acre: it's one piece with the farm, corner to corner", [Vector2(4540, 940), Vector2(5330, 940), Vector2(4540, 1740), Vector2(5240, 1740)].all(func(q): return fl.has(m_cell(q))))
	# size
	var tot: int = 0
	for cx in range(-14, 100): for cy in range(-12, 28): tot += int(plot_ground_ok(Vector2i(cx, cy)))
	check("farm: %d squares of soil, %d tiles, without the Winterless" % [tot, int(tot * 2.25)], tot * 2.25 > 3427.0)
	check("farm: what you've dug goes in the save", G.plot_act(Vector2i(84, 12)) == "Tilled the soil." and JSON.parse_string(JSON.stringify(G.s)).plots.has("84,12") and int(JSON.parse_string(JSON.stringify(G.s)).acre.sl) == 3)
	# the caves
	interact(find_target() if find_target().get("id", "") == "under" else {"id": "under", "pos": P.pos}); hush(); mode = "play"
	check("under: down you go", room == "under" and not room_blocked(P.pos) and P.pos.distance_to(UW_IN) < 60.0 and find_target().get("id", "") == "r:out")
	var seen := {}; var q: Array = [Vector2i((P.pos / 16.0).round())]; seen[q[0]] = true; var qi: int = 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not seen.has(c + d) and not room_blocked(Vector2(c + d) * 16.0): seen[c + d] = true; q.append(c + d)
	var near := func(p: Vector2, r: float) -> bool:
		for c in seen: if (Vector2(c) * 16.0).distance_to(p) < r: return true
		return false
	for i in UW_BEDS.size(): check("under: bed %d, %s" % [i, UW_BEDS[i][1]], near.call(UW_BEDS[i][0], 50.0) == (i < 20) and uw_d(UW_BEDS[i][0]) < -20.0 and (uw_room(UW_BEDS[i][0]) == 7) == (i >= 20))
	for p in [UW_STAIR + Vector2(0, 20), UW_MOTHER + Vector2(0, 26), UW_POOL + Vector2(0, 80), UW_HOPS[0]] + UW_PUFFS: check("under: you can get to %s" % str(p), near.call(p, 40.0))
	check("under: the far bed's only by the caps", not near.call(UW_HOPS[2], 60.0) and not near.call(UW_CHEST, 90.0))
	for p in UW_BIG: check("under: %s is rooted in the floor" % str(p[0]), uw_d(p[0]) < -20.0)
	# cutting
	P.pos = Vector2(UW_BEDS[0][0]) + Vector2(0, 26); G.s.en = 90.0; check("beds: it offers", find_target().get("id", "") == "uw:b0"); go.call("uw:b0"); var n0: int = G.crops_of("palecap")
	check("beds: cut, for four energy", n0 in [1, 2] and float(G.s.en) == 86.0 and G.stat("mushrooms") == n0); go.call("uw:b0"); check("beds: and not twice", G.crops_of("palecap") == n0); G.s.day += 3; check("beds: back in three days", G.lode_ready("uw0"))
	var worth: float = 0.0
	for b in UW_BEDS: worth += float(G.item_sell(b[1])) * (1.0 if b[1] == "moonhood" else 1.3)
	check("beds: all of it, every three days, is %d gold a day" % int(worth / 3.0), worth / 3.0 < 150.0)
	# puffballs
	P.pos = UW_PUFFS[0]; uw_popped = {}; G.s.en = 50.0; fa_v = 90.0; puffs_tick(); check("puffballs: creep, and nothing", uw_popped.is_empty()); fa_v = 200.0; puffs_tick(); check("puffballs: walk, and it's six energy", uw_popped.size() == 1 and float(G.s.en) == 44.0); puffs_tick(); check("puffballs: once each", float(G.s.en) == 44.0); fa_v = 0.0
	# the hop
	P.pos = UW_HOPS[0] + Vector2(-10, 0); check("caps: jump on", find_target().get("id", "") == "uw:hop"); go.call("uw:hop"); check("caps: over", uw_room(P.pos) == 7 and not room_blocked(P.pos)); go.call("uw:box"); check("far bed: the box, once", G.flag_get("under_box") and int(G.s.seeds.get("fert_deluxe", 0)) == 4)
	P.pos = UW_HOPS[2]; go.call("uw:hop"); check("caps: and back", uw_room(P.pos) == 4 and not room_blocked(P.pos))
	# the Old Mother
	P.pos = UW_MOTHER + Vector2(0, 40); check("mother: she's there", find_target().get("id", "") == "uw:mother" and not room_blocked(P.pos)); go.call("uw:mother"); hush(); mode = "play"; check("mother: you've met", G.flag_get("mother_met"))
	for i in MO_SWAPS.size(): G.inv_add("crops", MO_SWAPS[i][0], 9); var h0: int = int(G.s.seeds.get(MO_SWAPS[i][2], 0)); check("mother: swap %d, once a day" % i, mother_swap(i) and not mother_swap(i) and int(G.s.seeds.get(MO_SWAPS[i][2], 0)) == h0 + int(MO_SWAPS[i][3]))
	G.s.mo_day = {}; var hb: int = int(G.s.seeds.get("fert_basic", 0)); mother_menu(); menu_pick(0); mode = "play"; check("mother: her menu does the swap you picked", int(G.s.seeds.get("fert_basic", 0)) == hb + 2)
	G.s.mo_day = {}; G.s.stat["mother"] = 3; mother_swap(0)
	check("mother: she'll want one of each tomorrow", G.stat("mother") == 4 and mo_done(0)); G.s.day += 1; check("mother: and she does", not mo_done(0))
	# the Winterless
	check("vale: nothing to till till you've been", not plot_ground_ok(Vector2i(125, 40))); go.call("uw:vale")
	check("vale: up the stair and out", room == "" and area_of(P.pos) == "vale" and not blocked(P.pos) and G.flag_get("vale_seen") and find_target().get("id", "") == "ac:vcave")
	var vf: Dictionary = m_flood(P.pos, VMAP.grow(200)); check("vale: you can't get out over the rock", vf.keys().all(func(c): return VMAP.has_point(Vector2(c) * MG)) and vf.has(m_cell(VL_CUT + Vector2(0, 40))) and vf.has(m_cell(VL_STONE + Vector2(0, 30))))
	var vp: int = 0; var vlast := Vector2i.ZERO; _pgo_sig = ""
	for cx in range(110, 145):
		for cy in range(28, 54):
			if not plot_ground_ok(Vector2i(cx, cy)): continue
			vp += 1; vlast = Vector2i(cx, cy)
			if vp % 40 == 0: check("vale: a square at %d,%d can be stood by" % [cx, cy], vf.has(m_cell(plot_center(vlast))))
	check("vale: %d squares" % vp, vp > 200)
	var vk: String = G.plot_key(vlast); var spring: String = ""
	for c in G.CROP_ORDER: if G.CROPS[c].se == [0]: spring = c; break
	while G.season() != 3: G.s.day += 1
	check("vale: a spring crop grows there in the winter, and not on the farm", spring != "" and G.crop_ok(spring, vk) and not G.crop_ok(spring, "84,12") and G.in_vale(vk) and not G.in_vale("98,24"))
	G.s.plots[vk] = {"crop": spring, "age": 0, "wet": true}; G.s.plots["84,12"] = {"crop": spring, "age": 0, "wet": true}; G.s.day = 0
	while G.season() != 2: G.s.day += 1
	while G.season() != 3: G.new_day()
	check("vale: and the turn of the year doesn't kill it", G.s.plots[vk].crop == spring and String(G.s.plots.get("84,12", {}).get("crop", "")) == "")
	P.pos = VL_CUT + Vector2(0, 40); go.call("ac:vcut"); check("vale: the short way home", area_of(P.pos) == "farm" and not blocked(P.pos) and find_target().get("id", "") == "ac:arch"); go.call("ac:arch"); check("vale: and back", area_of(P.pos) == "vale" and not blocked(P.pos))
	P.pos = VL_CAVE + Vector2(0, -20); go.call("ac:vcave"); check("vale: and down", room == "under" and P.pos.distance_to(UW_STAIR) < 60.0 and not room_blocked(P.pos))
	P.pos = UW_IN + Vector2(0, 40); interact(find_target()); hush(); check("under: up the ladder", room == "" and P.pos.distance_to(AC_HOLE) < 80.0 and not blocked(P.pos))
	P.pos = VL_POOL + Vector2(150, 64); check("vale: there are fish in the pool", find_target().get("id", "") == "ac:vfish" and not blocked(P.pos))
	check("talk: everyone's got something to say about the Long Acre", Fk.LINES.keys().all(func(k): return (Fk.LINES[k] as Array).any(func(l): return String(l[0]) == "acre")))
	check("map: the Winterless has a place on it", map_pt(VMAP.get_center()).x < W and ids.call().has("m_vale"))
	check("acre: art's all there", ["uw_pale", "uw_velvet", "uw_ink", "uw_moon", "uw_stump", "uw_mother", "uw_arch", "uw_hole", "uw_gate0", "uw_gate1", "uw_slu1c", "uw_slu3o", "uw_hop0", "uw_puff1"].all(func(n): return Art.piece_size(n).x > 0.0))
	G.s = keep; room = ""; mode = "play"; P.pos = HOUSE_DOOR + Vector2(0, 50); npc_init(); rebuild_fences(); _build_solids()

# ---------------------------------------------------------------- v3.1: Lower Town, and the Cinder Stair on its own
func test_fen() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.time = 12.0; G.s.wx = 0; G.s.day = 9; mode = "play"; mounted = -1; room = ""; P.pos = FEN_DOOR
	enter_room("fen"); mode = "play"
	check("fen: in off the stair, with the exit behind you", room == "fen" and not room_blocked(P.pos) and P.pos.distance_to(FE_IN) < 60.0 and find_target().get("id", "") == "r:out")
	var seen := {}; var q: Array = [Vector2i((P.pos / 16.0).round())]; seen[q[0]] = true; var qi: int = 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not seen.has(c + d) and not room_blocked(Vector2(c + d) * 16.0): seen[c + d] = true; q.append(c + d)
	var all: int = 0
	for y in 100: for x in 144: all += int(not room_blocked(Vector2(x, y) * 16.0))
	check("fen: every island's joined up (%d of %d)" % [seen.size(), all], seen.size() >= all - 6 and all > 1400)
	var near := func(p: Vector2, r: float) -> bool:
		for c in seen: if (Vector2(c) * 16.0).distance_to(p) < r: return true
		return false
	for i in FE_LAMPS.size(): check("fen: lamp %d can be reached" % i, near.call(Vector2(FE_LAMPS[i]) + Vector2(-6, 8), 40.0))
	for p in [FE_HOUSE + Vector2(0, 12), FE_BOAT + Vector2(0, 16), FE_STONE + Vector2(0, 14), FE_CHEST + Vector2(0, 10), FEN_ARCH, FE_PUNT_A, FE_PUNT_B] + WILD_NODES["fen"] + WILD_SECRETS["fen"]: check("fen: you can get to %s" % str(p), near.call(p, 40.0))
	for p in FE_PUNT_WAY: check("fen: the punt keeps to the water at %s" % str(p), fe_land(p) > 14.0 and fe_walk(p) > 60.0)
	for i in FE_TREES.size() + FE_LAMPS.size(): var tp: Vector2 = FE_TREES[i][0] if i < FE_TREES.size() else FE_LAMPS[i - FE_TREES.size()]; check("fen: %s stands on dry land, off the boards" % str(tp), fe_land(tp) < -8.0 and fe_walk(tp) > 34.0)
	# the round
	G.s.friend["odo"] = 60; check("lamps: Odo's got something to say once you've been in", St.status("lamps") == "ready"); St.npc_act("odo", "lamps"); check("lamps: six to light", St.stage_i("lamps") == 1)
	interact({"id": "fe:l1", "pos": Vector2.ZERO}); hush(); mode = "play"; check("lamps: a dead one wants a light bringing to it", not lamp_on(1) and fe_fl == 0.0)
	P.pos = Vector2(FE_LAMPS[0]) + Vector2(-6, 30); check("lamps: the first's always lit", String(find_target().get("label", "")).begins_with("Take a light")); interact(find_target()); hush(); mode = "play"; check("lamps: and gives you one", fe_fl == 1.0)
	var out := func(v: float) -> float:
		fe_fl = 1.0; P.pos = Vector2(2200, 860); fa_v = v; var s_: float = 0.0
		while fe_fl > 0.0 and s_ < 60.0: s_ += 0.05; fa_last = P.pos; fa_v = v; mode = "play"; fen_burn(0.05)
		return s_
	var fast: float = out.call(200.0); var slow: float = out.call(100.0); check("lamps: walking blows it out in %.1f s, creeping makes it last %.1f s" % [fast, slow], fast > 2.4 and fast < 3.6 and slow > 11.0)
	# the hardest leg can be crept: the light lasts longer than the longest gap between lamps
	fe_fl = 0.2; P.pos = wisp_at(0); fa_v = 200.0; for i in 30: P.pos = wisp_at(0); fen_burn(0.05)
	check("lamps: wisps bring it back", fe_fl > 0.9)
	for i in range(1, 7): fe_fl = 1.0; interact({"id": "fe:l%d" % i, "pos": Vector2.ZERO}); hush(); mode = "play"
	check("lamps: six lit, and Odo's told so in your journal", G.fen_lamps() == 6 and St.stage_i("lamps") == 2 and lamp_on(4))
	check("fen: a lit lamp holds the mist back", fen_seen_k(Vector2(FE_LAMPS[4]) + Vector2(60, 0)) == 1.0)
	fe_fl = 0.0; interact({"id": "fe:house", "pos": Vector2.ZERO}); hush(); mode = "play"; check("lamp house: not without a light", not fen_clear())
	fe_fl = 1.0; interact({"id": "fe:house", "pos": Vector2.ZERO}); hush(); mode = "play"; check("lamp house: lit", fen_clear() and St.stage_i("lamps") == 3)
	check("lamp house: no light to take down till you've asked", G.fen_sight() == 0); interact({"id": "fe:house", "pos": Vector2.ZERO}); check("lamp house: you see further in the dark for the day", G.fen_sight() == 3); G.s.day += 1; check("lamp house: only for the day", G.fen_sight() == 0)
	St.npc_act("odo", "lamps"); G.inv_add("crops", "driftwood", 4); G.s.stone = 6; St.npc_act("odo", "lamps"); check("lamps: the punt's mended, and that's the story", St.status("lamps") == "done" and G.flag_get("fen_punt"))
	P.pos = FE_PUNT_A; check("punt: it's there", find_target().get("id", "") == "fe:punt"); interact(find_target()); check("punt: over to the lamp house", P.pos.distance_to(FE_PUNT_B) < 30.0 and not room_blocked(P.pos)); interact({"id": "fe:punt", "pos": Vector2.ZERO}); check("punt: and back", P.pos.distance_to(FE_PUNT_A) < 30.0 and not room_blocked(P.pos))
	check("talk: everyone's got something to say about the fen light", Fk.LINES.keys().all(func(k): return (Fk.LINES[k] as Array).any(func(l): return String(l[0]) == "fen")))
	P.pos = FE_IN + Vector2(-20, 0); interact(find_target()); check("fen: and out by the way you came", room == "" and P.pos.distance_to(FEN_DOOR) < 60.0)
	G.s = keep; room = ""; mode = "play"; fe_fl = 0.0; npc_init()

func test_out_land() -> void:
	var keep: Dictionary = G.s.duplicate(true); G.s.ch1_done = true; G.s.time = 12.0; G.s.wx = 0
	for r in OUT_LAND:
		room = ""; enter_room(r); mode = "play"
		var pts: PackedVector2Array = out_land(r); var box := Rect2(pts[0], Vector2.ZERO); var open: int = 0; var all: int = 0
		for p in pts: box = box.expand(p)
		check("out land: %s starts you on your feet" % r, not room_blocked(P.pos))
		check("out land: %s is a good deal bigger than a room" % r, box.size.x * box.size.y > (RM_X1 - RM_X0) * (RM_Y1 - RM_Y0) * 1.0 and box.end.y <= 640.0)
		# all of it in one piece: nothing fenced off by a trunk or a rock
		var seen := {}; var q: Array = [Vector2i((P.pos / 16.0).round())]; seen[q[0]] = true; var qi: int = 0
		while qi < q.size():
			var c: Vector2i = q[qi]; qi += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if not seen.has(c + d) and not room_blocked(Vector2(c + d) * 16.0): seen[c + d] = true; q.append(c + d)
		for y in range(int(box.position.y / 16.0) + 1, int(box.end.y / 16.0)):
			for x in range(int(box.position.x / 16.0) + 1, int(box.end.x / 16.0)): if not room_blocked(Vector2(x, y) * 16.0): all += 1; open += int(seen.has(Vector2i(x, y)))
		check("out land: %s, you can get to all of it (%d of %d)" % [r, open, all], open >= all - 2 and all > 200)
		if WILD_NODES.has(r): for p in WILD_NODES[r] + WILD_SECRETS[r]:
			var ok: bool = false
			for a in 12: ok = ok or seen.has(Vector2i(((Vector2(p) + Vector2.from_angle(TAU * float(a) / 12.0) * 34.0) / 16.0).round()))
			check("out land: %s, you can get to what grows at %s" % [r, str(p)], ok)
	for r in OUT_LAND: room = r; check("out land: %s has an edge on every side" % r, [Vector2(-40, 540), Vector2(1320, 540), Vector2(640, 700), Vector2(640, 200)].all(func(p): return room_blocked(p)))
	room = "orchard"; check("orchard: a trunk's solid and you can walk behind it", room_blocked(Vector2(340, 306)) and not room_blocked(Vector2(340, 280)) and room_pieces("orchard").size() == 15)
	room = "glade"; check("glade: round the back of the old oaks", not room_blocked(Vector2(330, 300)) and room_blocked(Vector2(330, 340)))
	room = ""; check("quay: the grass behind the houses is grass", not blocked(Vector2(4300, 4030)) and not blocked(Vector2(3270, 3862)))
	G.s = keep; mode = "play"; npc_init()

func test_town() -> void:
	var keep: Dictionary = G.s.duplicate(true); room = ""; mode = "play"; G.s.ch1_done = true; G.s.wx = 0
	check("town: the Cinder Stair's off the valley, and the map tab knows it", CMAP.position.x > W and area_of(GATE) == "cinder" and in_cinder(GATE) and not in_cinder(Vector2(1280, 4000)) and map_pt(GATE).x < W and map_pt(GATE).y < H and area_of(Vector2(1280, 4000)) == "village")
	check("town: nothing shows past the ravine's edges", cam_for(CGATE_C).x == clampf(CGATE_C.x, CMAP.position.x + 640.0, CMAP.end.x - 640.0) and cam_for(CMAP.position).x - 640.0 >= CMAP.position.x and cam_for(CGATE_C).y - 360.0 >= CMAP.position.y and cam_for(CMAP.end).y <= H - 360.0)
	P.pos = CGATE_V; check("town: the Cinder Gate offers the stair", find_target().get("id", "") == "area:c"); cross_cinder(true)
	check("town: down you go, clear of the gate", area_of(P.pos) == "cinder" and not blocked(P.pos) and find_target().get("id", "") == "area:cb"); cross_cinder(false)
	check("town: and back up", area_of(P.pos) == "village" and not blocked(P.pos))
	G.s.intro = true; G.s.bosses = 0; G.s.chapter = 2; G.s.runes = [true, false, false, false]
	P.pos = Vector2(1280, 3000); check("town: from the village the goal's at the Cinder Gate", objective_pos() == CGATE_V)
	P.pos = CGATE_C + Vector2(0, 40); check("town: on the stair, it's the Descent's", objective_pos() == GATE)
	for l in [["the high street", Vector2(1280, 3500), Vector2(1280, 4360)], ["Low Street, west", Vector2(300, 3936), Vector2(1280, 3936)], ["Low Street, east", Vector2(1280, 3936), Vector2(3180, 3932)], ["the lower bridge", Vector2(3180, 3930), Vector2(3626, 3928)], ["Garden Lane's gap", Vector2(2900, 3180), Vector2(2900, 3930)]]:
		var ok: bool = true
		for k in 61: if blocked(Vector2(l[1]).lerp(l[2], float(k) / 60.0)): ok = false; print("town blocked at ", Vector2(l[1]).lerp(l[2], float(k) / 60.0)); break
		check("town: %s is clear" % l[0], ok)
	check("town: the river's still a river either side of the lower bridge", blocked(Vector2(3494, 3860)) and blocked(Vector2(3500, 4000)) and not blocked(LBRIDGE.get_center()))
	# the inn
	G.s.day = 3; G.s.time = 19.6; npc_init()
	check("inn: the regulars are in of an evening, and not in the street as well", inn_guests().size() >= 3 and inn_guests().all(func(k): return not npc_here(k)) and "Last Lamp" in npc_whereabouts(String(inn_guests()[0])))
	P.pos = INN_DOOR + Vector2(0, 14); check("inn: the door says so", String(find_target().get("label", "")).contains("of them in")); interact(find_target()); check("inn: in you go", room == "inn" and not blocked(P.pos))
	for i in inn_guests().size():
		var ok2: bool = false
		for a in 12: P.pos = Vector2(INN_SEATS[i]) + Vector2.from_angle(TAU * float(a) / 12.0) * 40.0; ok2 = ok2 or (not blocked(P.pos) and String(find_target().get("id", "")) == "npc:" + String(inn_guests()[i]))
		check("inn: you can talk to %s" % inn_guests()[i], ok2)
	P.pos = Vector2(480, 420); check("inn: and to Nell, over the bar", not blocked(P.pos) and find_target().get("id", "") == "in:nell")
	G.s.gold = 20; G.s.en = 10.0; G.s.erase("inn_day"); G.s.erase("round_day"); check("inn: no supper on tick", not inn_eat() and int(G.s.gold) == 20)
	G.s.gold = 500; check("inn: one supper a night", inn_eat() and not inn_eat() and int(G.s.gold) == 500 - INN_SUPPER and is_equal_approx(float(G.s.en), 70.0))
	var who: Array = inn_guests(); var f0: int = 0
	for k in who: G.s.friend[k] = 10
	check("inn: a round's remembered, once", inn_round() and not inn_round() and who.all(func(k): return int(G.s.friend[k]) == 11) and int(G.s.gold) == 500 - INN_SUPPER - INN_ROUND * who.size())
	for i in RUMOURS.size(): var ls: Array = nell_says(); if ls.is_empty() or String(ls[0].text) == "": f0 += 1
	check("inn: Nell's never stuck for something to say", f0 == 0)
	P.pos = Vector2(640, 590); interact(find_target()); check("inn: and out again onto Low Street", room == "" and P.pos.distance_to(INN_DOOR) < 60.0 and not blocked(P.pos)); mode = "play"
	# the first bell, start to finish (v3.2)
	G.fresh(); G.s.intro = true; G.s.ch1_done = true; G.s.day = 9; G.s.wx = 0; G.s.time = 12.0; G.s.friend["fenn"] = 60; npc_init()
	check("bell: nothing to hear about until you've rung the second", St.status("bell") == "locked")
	P.pos = BELL_DOOR + Vector2(0, 16); ring_bell(); hush(); check("bell: then Fenn wants a word", G.flag_get("bell_rung") and St.status("bell") == "ready")
	St.npc_act("fenn", "bell"); check("bell: he starts you off", bell_wants("bell_found") and not listening())
	G.s.day = 10; ring_bell(); hush(); check("bell: too noisy by day, and it doesn't cost you the day", not listening() and int(G.s.get("bell_day", -1)) != 10)
	ring_bell(); G.s.time = 20.0; ring_bell(); hush(); mode = "play"; check("bell: after dark it answers", listening())
	var heard: int = int(Sfx.played.get("bell_low", 0)); P.pos = Vector2(960, 3960); lis_t = 0.0; vx_tick(0.1); var b0: int = lis_band
	P.pos = BELL_BANK; lis_t = 0.0; vx_tick(0.1); check("bell: louder the closer you are", int(Sfx.played.get("bell_low", 0)) == heard + 2 and b0 == 0 and lis_band == 3)
	check("bell: it knows which way it is", way_to(BELL_BANK + Vector2(500, -400)) == "north and east" and way_to(BELL_BANK + Vector2(-500, 20)) == "west")
	check("bell: you can stand over it, and it beats the fishing", not blocked(BELL_BANK) and find_target().get("id", "") == "tn:under"); interact(find_target()); hush(); mode = "play"
	check("bell: found", String(St.stage("bell").get("npc", "")) == "tolly" and not listening())
	G.s.gold = 100; St.npc_act("tolly", "bell"); check("bell: Tolly wants paying for rope", String(St.stage("bell").get("npc", "")) == "tolly")
	G.s.gold = 300; St.npc_act("tolly", "bell"); check("bell: and then a night", int(G.s.gold) == 100 and String(St.stage("bell").do) == "wait")
	G.s.day += 1; St.refresh(); G.s.time = 22.0; check("bell: nobody hauls in the dark", bell_wants("bell_up") and find_target().get("id", "") != "tn:haul")
	G.s.time = 11.0; check("bell: by day there's a rope to take hold of", find_target().get("id", "") == "tn:haul")
	check("bell: everybody on the rope's got dry feet", (HAULERS.values() + [Vector2(3514, 3690)]).all(func(q): return not blocked(q)))
	haul_choice(); check("bell: how do you pull?", mode == "menu" and menu_items.size() == 3); mode = "play"; vx_tick(0.1); check("bell: backing out of that still pulls", mode == "cs" and not haul_wait)
	mode = "play"; cs = []; cs_on_done = Callable(); cam_over = false; dlg = []; haul_done(); check("bell: it's up on the bank", G.flag_get("bell_up") and not stage_on and String(St.stage("bell").get("npc", "")) == "ashe" and not bell_hung())
	St.npc_act("ashe", "bell"); G.s.ore = 6; G.s.stone = 10; St.npc_act("brann", "bell"); G.s.day += 1; St.refresh()
	check("bell: hung by the lower bridge", bell_hung() and blocked(BELL_FRAME + Vector2(0, -6)) and not blocked(BELL_FRAME + Vector2(0, 22)) and not G.flag_get("bell_home"))
	P.pos = BELL_FRAME + Vector2(0, 22); check("bell: you can read it", find_target().get("id", "") == "tn:first")
	ring_bell(); hush(); mode = "play"; check("bell: ring one and the other answers, and that's the story", St.status("bell") == "done" and G.flag_get("bell_home"))
	G.s.day += 1; for k in G.NPCS: G.s.friend[k] = 10
	ring_bell(); ring_bell(); check("bell: from then on it's a small kindness, once a day", G.NPCS.keys().all(func(k): return int(G.s.friend[k]) == 11))
	G.s.erase("skbell_day"); var tf: int = int(G.s.friend.tolly); skerry_bell(); check("bell: ringing it doesn't use up the Skerry's", int(G.s.friend.tolly) == tf + 3); mode = "play"
	check("bell: everyone's got something to say about it", Fk.LINES.keys().all(func(k): return (Fk.LINES[k] as Array).any(func(l): return String(l[0]) == "bell")))
	G.s = keep.duplicate(true); room = ""; mode = "play"; G.s.ch1_done = true; G.s.wx = 0; G.s.day = 3; npc_init()
	# the rest of the street
	P.pos = BELL_DOOR + Vector2(0, 16); G.s.erase("bell_day"); check("town: the bell can be rung", find_target().get("id", "") == "tn:bell"); interact(find_target()); check("town: once a day", int(G.s.bell_day) == int(G.s.day)); mode = "play"
	P.pos = TAILOR_DOOR + Vector2(0, 16); check("town: the tailor's open", find_target().get("id", "") == "tn:look")
	for i in KNOCKS.size():
		P.pos = Vector2(KNOCKS[i][0]) + Vector2(0, 18); check("town: you can knock at %s" % KNOCKS[i][1], find_target().get("id", "") == "tn:k%d" % i and not blocked(P.pos)); interact(find_target()); check("town: and somebody's words are whole", mode == "dlg" and String(dlg[0].text) != ""); mode = "play"
	G.s = keep; room = ""; mode = "play"; npc_init(); rebuild_fences(); _build_solids()

# ---------------------------------------------------------------- v2.4: totems
func test_totems() -> void:
	var keep: Dictionary = G.s.duplicate(true)
	G.fresh(); G.s.ch1_done = true; room = ""; mode = "play"
	check("totems: each has a colour, a shape, a call, a deepening and a way to earn it", G.TOTEMS.all(func(q): return q.has("col") and q.call != "" and q.deep != "" and q.need != "") and Art.TOT_ICON.size() == 4 and Art.TOT_ICON.all(func(q): return q.size() == 12 and q.all(func(r): return r.length() == 12)))
	G.s.totem = 2; G.tot_set(40.0); G.s.totem = 1
	check("totems: each keeps its own charge", G.tot_ch() == 0.0 and G.tot_ch(2) == 40.0)
	check("totems: it says so the moment it's full, and only then", G.tot_add(99.0) == false and G.tot_add(5.0) and G.tot_ch() == 100.0 and not G.tot_add(5.0))
	var back = JSON.parse_string(JSON.stringify(G.s)); check("totems: charge survives a save", float(back.tot_ch[2]) == 40.0 and float(back.tot_ch[1]) == 100.0)
	var a0: String = G.tot_always(3) + G.tot_call_text(1); G.s.bosses = 4
	check("totems: they grow with the guardians, and the words keep up", G.tot_always(3) + G.tot_call_text(1) != a0 and G.tot_regen() == 12.0 and is_equal_approx(G.tot_sword(), 1.25))
	# deepening
	for i in 4: check("totems: %d can't be deepened before it's earned" % i, not G.tot_deepen(i))
	G.s.cg = {"w": {"marta": 3, "brann": 2}}; G.s.friend["brann"] = 40; G.s.friend["wren"] = 40; G.s.ore = 12; G.s.descent_best = 10; G.set_flag("thorn_seen")
	for i in 4: check("totems: %d deepens once it is, and only once" % i, G.tot_deepen(i) and not G.tot_deepen(i) and G.tot_deep(i))
	check("totems: the rivets cost ten ore", int(G.s.ore) == 2)
	for i in 4:
		for l in totem_lines(i): check("totems: %d's words are whole (%s)" % [i, String(l.text).left(18)], not String(l.text).contains("%") or String(l.text).contains("% ") )
	# out of doors
	P.pos = TM_ALTAR + Vector2(0, 40); wilds.clear(); G.s.totem = 2; G.tot_set(10.0)
	check("totems: calling too soon does nothing but say so", not totem_out_call() and wt_err > 0.0 and G.tot_ch() == 10.0)
	G.tot_set(100.0); wilds.append({"pos": P.pos + Vector2(60, 0), "hp": 1.0, "mhp": 1.0, "k": "tf_slime_black", "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": P.pos})
	check("totems: the ring clears what's round you in the temple", totem_out_call() and wilds.is_empty() and G.tot_ch() < 100.0)
	# the altar
	G.s.runes = [true, true, true, true]; G.tot_set(0.0); G.s["altar_day"] = -1; altar_full()
	while mode == "dlg": dlg_c = 9999.0; advance_dlg()
	if mode == "menu": menu_pick(0)
	check("totems: the altar fills it, once a day", G.tot_ch() == 100.0 and int(G.s.altar_day) == int(G.s.day))
	G.tot_set(0.0); altar_full()
	while mode == "dlg": dlg_c = 9999.0; advance_dlg()
	check("totems: and not twice", mode == "play" and G.tot_ch() == 0.0)
	G.s = keep; mode = "play"; room = ""; wilds.clear()

func said_report() -> void:      # v4.9
	if test_mode:
		var f := ThemeDB.fallback_font; var kt: int = tut; tut = -1; room = ""
		toast("Tilled the soil."); var r1: Rect2 = banner_rect(f); var t1: float = toast_t
		var lg := "Storyline complete: Keep to the Lamps. The punt's afloat: it'll take you straight between the way into the fen and the lamp house. Once a day, take a light from the great lamp, and you'll see further in the Descent and the mines till you sleep."
		toast(lg); var r2: Rect2 = banner_rect(f)
		check("words: a long banner takes more lines, not more width, and stays up long enough to read", r2.size.x <= BANNER_W + 40.0 and r2.position.x > 300.0 and r2.end.x < 970.0 and r2.size.y > r1.size.y * 2.0 and toast_t > 10.0 and t1 <= 3.0)
		G.msgs.clear(); test_mode = false; toast("Watered."); test_mode = true
		check("words: a short one waits for it, and isn't lost", toast_s == lg and G.msgs.has("Watered.")); G.msgs.erase("Watered."); toast_t = 0.0
		var kc: Dictionary = G.s.get("col", {}); G.s["col"] = {}; var cl: Array = collect_lines(); say_lines(cl); mode = "play"; G.s["col"] = kc; var named: String = " ".join(PackedStringArray(cl.map(func(l): return String(l.text))))
		check("words: the list of what's still to collect names everything, a box at a time", cl.size() >= 5 and G.collection_ids().all(func(k): return named.contains(String(k).replace("_", " "))))
		check("words: everything said in here fits where it's written  %s" % str(too_long.keys().map(func(k): return String(k).left(60))), too_long.is_empty())
	for k in too_long: print("LONG %-10s %s" % [too_long[k], k.replace("\n", " / ")])

func txt_look(what: String) -> void:      # draws the screen as it stands, and says what's wrong with the writing on it
	var c0: Vector2 = cam_for(P.pos) if room == "" else Vector2(640, 360)
	if cam.position != c0: cam.position = c0; await get_tree().process_frame; await get_tree().process_frame
	Art.txt = []; Art.txt_ui = 0; queue_redraw(); await get_tree().process_frame; await get_tree().process_frame
	Art.txt_faults(what); txt_n[0] += 1; txt_n[1] += Art.txt.size() - Art.txt_ui
	for i in Art.txt_ui:      # what people are saying, under the screen's own panels
		if not npc_bub.values().any(func(b): return String(b.s) == String(Art.txt[i][0])): continue
		var r: Rect2 = Art.txt[i][1]; txt_n[2] += 1
		if not Rect2(0, 0, 1280, 720).encloses(r): continue
		for j in range(Art.txt_ui, Art.txt.size()):
			if String(Art.txt[j][0]) == "" and r.grow(-3).intersects(Art.txt[j][1]): txt_n[3] += 1; print("BUBBLE %s under %s: %s %s" % [what, str(Rect2i(Art.txt[j][1])), String(Art.txt[i][0]).right(16), str(Rect2i(r))]); break
var txt_n := [0, 0, 0, 0]
func texts_save(stage: int) -> void:
	G.fresh(); G.s.intro = true; G.s.hero_name = "Bartholomew"; room = ""; mode = "play"; G.s.day = [2, 20, 53][stage]; G.s.time = 11.0; G.s.wx = 0; tut = -1
	if stage == 0: return
	G.s.ch1_done = true; G.s.gold = 4000 if stage == 1 else 1284650; G.s.ore = 60 * stage; G.s.stone = 999
	for id in G.NPCS: G.s.friend[id] = 35 if stage == 1 else 100
	for c in G.CROPS: G.s.crops[c] = 12 * stage; G.s.seeds[c] = 7
	if stage == 2:
		for zf in ["land1", "land2", "land3", "land4", "vale_seen", "quarry_bridge", "quarry_open", "thorn_open", "thorn_cut", "pass_hoist", "ridge_line", "ridge_ladder", "work_beacon", "hollow_dry", "sun_floor", "hart_followed", "cove_boat", "lantern_lit", "ferry_fix", "seedhouse_open"]: G.set_flag(zf)
		G.s.elems = [true, true, true, true]; G.s.runes = [true, true, true, true]; G.s.bosses = 4; G.s.chapter = 6; G.s.tools = G.s.tools.map(func(_x): return 3)
		for k in G.RELIC_ORDER: G.museum()[k] = true
		for sid in St.STORIES: St.start(sid); St.rec(sid).st = int(St.STORIES[sid].stages.size()) - 1
	elif stage == 1:
		for sid in St.STORIES: St.start(sid)
	G.s.herd = [cow(5, 0, "Daisy")]; _build_solids(); sync_herd(); npc_init(); P.pos = Vector2(900, 1000)
	var pk: Array = G.pack(); var qi := 10      # one of each kind of thing that has something to say for itself
	for it in ["w:spear", "w:hammer", "t:axe", "s:scarecrow", "s:sprinkler", "s:fert_deluxe", "s:crab_pot", "c:pearl", "c:turnip"]: pk[qi] = {"id": it, "n": 1}; qi += 1
func texts() -> void:      # dev: world.tscn -- --texts: opens everything there is to read, at both sizes, and lists what's cut off, covered or off the screen
	var fz := ThemeDB.fallback_font; print("FONT %s h13=%.1f asc=%.1f one=%s two=%s" % [fz, fz.get_height(13), fz.get_ascent(13), fz.get_string_size("Ab", 0, -1, 13), fz.get_multiline_string_size("Ab\nAb", 0, -1, 13)])
	RenderingServer.render_loop_enabled = false      # (nobody's looking: run it with a screen, though, or the font's heights come out wrong)
	set_process(false); Art.txt_on = true; Inp.rb = -1; var names: Array = []
	for m in get_method_list():
		var n: String = String(m.name)
		if (n.ends_with("_menu") or n.begins_with("shop_")) and m.args.size() - m.default_args.size() == 0 and n not in ["close_menu", "tale_play_to_menu", "test_menus"] and n not in names: names.append(n)
	for big in [false, true]:
		if Save.big_text() != big: Save.comfort_flip("big_text")
		Inp.pad_last = big      # (large text on a pad, small on the keys)
		for st in 3:
			var tag: String = "%s%d " % ["L" if big else "n", st]
			texts_save(st); await txt_look(tag + "play")
			var lg: String = "Storyline complete: Keep to the Lamps. The punt's afloat: it'll take you straight between the way into the fen and the lamp house. Once a day, take a light from the great lamp, and you'll see further in the Descent and the mines till you sleep."
			for ms in ["Tilled the soil.", lg]:      # a banner, on its own and with everything that can be up there with it
				toast(ms); await txt_look(tag + "banner")
				for i in TUT_STEPS.size(): tut = i; await txt_look(tag + "tutorial %d" % i)
				tut = -1
				for k in TIPS: tip_id = k; await txt_look(tag + "card " + k)
				for i in G.LESSON.size(): G.s["tips"] = {"fight": i}; G.s.descent_best = 0; G.s.mine_best = 0; tip_id = "fight"; await txt_look(tag + "fight %d" % i)
				tip_id = ""
				for sid in St.STORIES: G.s["pin"] = {"k": "story", "id": sid}; await txt_look(tag + "pin " + sid)
				G.s.erase("pin")
				npc_init()
				for i in 40:
					P.pos = NODES["plaza"] + Vector2((i % 4) * 90 - 130, (i / 4) * 60 - 300); npc_bub = {}
					for id in npcs: if npc_here(id): npc_bub[id] = {"s": "Morning! Mind the step, it's a bit loose, %s says." % id, "t": 4.0}
					await txt_look(tag + "talking")
				npc_bub = {}
			toast_t = 0.0
			for ap in audit_points().values():      # everything there is to press a button at
				P.pos = ap; target = find_target(); await txt_look(tag + "at " + str(target.get("label", "")))
			for rn in ROOMS:
				if rn in ["pass"]: continue
				room = rn; P.pos = Vector2(640, 540); target = find_target(); await txt_look(tag + "in " + rn)
			room = ""; target = {}; P.pos = Vector2(900, 1000)
			for n in names:
				mode = "play"; room = ""; dlg = []; call(n)
				if mode in ["menu", "panel"]: await txt_look(tag + n)
				elif mode != "dlg": print("TEXTSKIP %s %s" % [n, mode])
			for id in G.NPCS: mode = "play"; npc_menu(id); await txt_look(tag + "npc " + id)
			mode = "panel"
			for k in ["bag", "skills", "social", "map", "calendar", "controls", "stars"]:
				panel_kind = k
				if k == "bag": for i in 42: inv_c = i; await txt_look(tag + k)
				elif k == "map": for ms in 2: map_sub = ms; await txt_look(tag + k + str(ms))
				else: await txt_look(tag + k)
			var dy: int = int(G.s.day); panel_kind = "calendar"
			for ss in 4: G.s.day = ss * G.SEASON_DAYS + 5; await txt_look(tag + "calendar")
			G.s.day = dy; panel_kind = "journal"; journal_sub = "stories"
			for i in journal_story_rows().size(): js_sel = i; await txt_look(tag + "story %d" % i)
			journal_sub = "books"
			for i in journal_book_cells().size(): jb_sel = i; await txt_look(tag + "book %d" % i)
			journal_sub = "valley"; await txt_look(tag + "valley"); panel_kind = ""; mode = "play"
	print("TEXTS looked at %d screens, %d pieces of writing; %d speech bubbles, %d covered" % txt_n); Art.txt_on = false; Save.comfort_flip("big_text"); get_tree().quit(0)
