extends "res://world_folk.gd"
# ---------------------------------------------------------------- Lantern Quay (v0.63)
# The land itself (road, green, paved quay, beach, piers, buildings) is in world_land.gd ("the Harbour Road"); the
# art is baked by tools/bake_quay.py. Here: what you do there.
#   The fish market   three swaps a day, fish for things the farm uses, never gold (G.QUAY_SWAPS)
#   The lighthouse    climb it once lit: tomorrow's weather, the tide, and who's about
#   Odo's boat        the storyline "seat" (stories.gd); afterwards she goes out at dusk on fair days
#   The jetty         sea fishing without going out along the pier

const Q_JETTY := Vector2(4652, 4580)

func quay_near(pp: Vector2) -> bool: return pp.x > HB_X0 and pp.y > 3990.0

func vx_world_targets(list: Array, pp: Vector2) -> void:
	super(list, pp)
	if not quay_near(pp): return
	var hr: float = float(G.s.time)
	if pp.distance_to(QUAY_HALL) < 130.0: list.append({"id": "wq:market", "pos": QUAY_HALL + Vector2(0, 22), "r": 84.0, "label": "The fish market: swap your catch" if hr >= 7.0 and hr < 19.0 else "The fish market (open 7am to 7pm)"})
	if pp.distance_to(QUAY_LOFT) < 110.0: list.append({"id": "wq:loft", "pos": QUAY_LOFT + Vector2(0, 20), "r": 56.0, "label": "Odo's net loft"})
	if pp.distance_to(LIGHTHOUSE) < 120.0: list.append({"id": "wq:light", "pos": LIGHTHOUSE + Vector2(0, 20), "r": 60.0, "label": "Climb the lighthouse" if G.flag_get("lantern_lit") else "The Harbour Lantern (dark)"})
	if pp.distance_to(Q_JETTY) < 80.0: list.append({"id": "wq:fish", "pos": Q_JETTY, "r": 46.0, "label": "Fish off the jetty"})
	if G.flag_get("lass_afloat"):
		if pp.distance_to(JETTY.get_center()) < 90.0: list.append({"id": "wq:sail", "pos": JETTY.get_center() + Vector2(0, -20), "r": 50.0, "label": "The Second Chance" + (": going out now" if sail_ready() else "")})
	elif pp.distance_to(QUAY_HULL) < 150.0: list.append({"id": "wq:hull", "pos": QUAY_HULL + Vector2(-40, 16), "r": 84.0, "label": "A boat on trestles"})

func vx_world_interact(id: String) -> bool:
	match id:
		"wq:market": quay_market(); return true
		"wq:loft": quay_loft(); return true
		"wq:light": quay_light(); return true
		"wq:fish":
			if tool_now() != "auto" and tool_now() != "rod": toast("Switch to the fishing rod or Auto to fish.", 1.6)
			else: P.face = Vector2.DOWN; fish_choice("sea", func(): start_fish(true))
			return true
		"wq:hull": quay_hull(); return true
		"wq:sail": quay_sail(); return true
	return super(id)

# ---- the market
func quay_market() -> void:
	var hr: float = float(G.s.time)
	if hr < 7.0 or hr >= 19.0: toast("Shuttered, and hosed down. It opens at seven.", 2.5); return
	var its: Array = []
	for i in G.quay_swaps():
		var w: Array = G.QUAY_SWAPS[i]
		var tx: String = G.swap_text(i)
		its.append({"label": "%s   (%s)" % [tx.substr(0, 1).to_upper() + tx.substr(1), "done for today" if G.swap_done(i) else "you have %d" % G.crops_of(String(w[0]))], "id": "s%d" % i})
	its.append({"label": "Leave", "id": "no"})
	open_menu("The fish market. No money changes hands", its, func(c):
		if not String(c).begins_with("s"): return false
		var i: int = int(String(c).substr(1))
		var w: Array = G.QUAY_SWAPS[i]
		if String(w[2]) in ["seeds", "crops"] and not bag_ok(String(w[2]), G.quay_seed() if String(w[3]) == "*" else String(w[3]), int(w[4])): return false
		var did: bool = not G.swap_done(i) and G.crops_of(String(w[0])) >= int(w[1])
		toast(G.swap_do(i), 3.0)
		if did: Sfx.play("coin", -4.0); G.save()
		call_deferred("quay_market")
		return false)

# ---- the lighthouse: what you can see from the top
func quay_light() -> void:
	if not G.flag_get("lantern_lit"):
		say_lines([{"who": "", "text": "The door's locked and the lamp room is dark. Odo has the key, but the flame it wants is out on Lantern Isle."}]); return
	var wx: String = ["clear", "rain", "a storm", "snow"][clampi(G.wx_ahead(), 0, 3)]
	var lines: Array = [{"who": "", "text": "Ninety-one steps. From the gallery you can see the whole valley laid out, down to the smoke from your own chimney."},
		{"who": "", "text": "The sky over the sea says tomorrow will be %s. Down at Tidal Cove the tide's %s." % [wx, G.tide_text()]}]
	var out: Array = G.NPCS.keys().filter(func(k): return npc_here(k))
	if not out.is_empty():
		var bits: Array = out.slice(0, 4).map(func(k): return "%s %s" % [npc_short(k), npc_whereabouts(k)])
		lines.append({"who": "", "text": "You can pick people out by their hats: %s." % ", ".join(bits)})
	if int(G.s.get("light_day", -1)) != int(G.s.day):
		G.s["light_day"] = int(G.s.day)
		G.s.en = minf(float(G.max_en()), float(G.s.en) + 15.0)
		lines.append({"who": "", "text": "The wind up here blows the day out of you. (+15 energy)"})
	travel(func(): pass, "fade", false)
	say_lines(lines); G.save()

# ---- Odo's boat
func seat_stage() -> int: return St.stage_i("seat") if St.status("seed") != "" and St.status("seat") == "active" else -1

func quay_loft() -> void:
	var ln := "Nets to the rafters, sorted by size of hole. A kettle, two mugs, and a cushion on the second chair that nobody's allowed to move."
	if G.flag_get("lass_afloat"): ln = "Nets to the rafters. The second mug's been used, and there's a wet cushion drying by the stove."
	elif seat_stage() >= 3: ln = "Sailcloth all over the floor, cream with a red stripe. Odo has pinned a drawing of a boat to the wall, and he's drawn two people in it."
	say_lines([{"who": "", "text": ln}])

func quay_hull() -> void:
	var st: int = seat_stage()
	if st >= 5:
		var t: float = float(G.s.time)
		if t < 19.0 or t >= 24.0: say_lines([{"who": "", "text": "She's painted, rigged and off her trestles by a hand's width. Tolly said after dark."}]); return
		seat_scene(); return
	var ln := "A tubby little boat, up on trestles. The top planks aren't on yet. Somebody has been sanding the same bit of her for a very long time."
	if st >= 3: ln = "The last planks are on, and she's had her first coat of blue. There's a sail half laced to the mast."
	elif st >= 2: ln = "The last planks are on. You can smell the driftwood in her."
	var out: Array = [{"who": "", "text": ln}]
	if st < 0 and not G.flag_get("lantern_lit"): out.append({"who": "", "text": "There's a name pencilled on the bow and rubbed out again."})
	elif st < 0: out.append({"who": "", "text": "There's a name pencilled on the bow and rubbed out again. Odo might tell you, if you know him well enough. (3 hearts)"})
	say_lines(out)

func seat_scene() -> void:
	say_lines([{"who": "", "text": "Odo has hung lanterns down the forestay. He's holding the rope with both hands, as if she might leave without him."},
		{"who": "", "text": "Tolly comes along the quay with a cushion under his arm. He looks at the boat for a while. Then he looks at the lighthouse."},
		{"who": "Tolly", "text": "It's lit."}, {"who": "Odo", "text": "It's lit. It's been lit every night since. I go up and check."},
		{"who": "Tolly", "text": "I know you do. I can see you from the pond."},
		{"who": "", "text": "He puts the cushion down on the left. Then, a foot at a time, he gets in."},
		{"who": "Tolly", "text": "Well? Are you two coming, or am I to row her myself?"},
		{"who": "", "text": "Odo has painted the name back on. The Second Chance."}], func():
			travel(func():
				var m: String = St.bump("seat_night")
				_build_solids(); chunk_rev += 1
				P.pos = JETTY.get_center(); P.face = Vector2.LEFT
				if m != "": toast(m, 6.0)
				G.save(), "iris", false))

func sail_ready() -> bool:
	return G.flag_get("lass_afloat") and G.is_fair() and float(G.s.time) >= 17.0 and float(G.s.time) < 21.0 and int(G.s.get("sail_day", -1)) != int(G.s.day) and int(G.s.wx) != 2

const SAILS := [
	["Out past the point the water goes flat and the whole sky's in it. Nobody says anything for a good long while.", "Tolly", "There. That's the noise I missed. It isn't one."],
	["A seal follows you for half a mile, looking politely the other way whenever you turn round.", "Odo", "That's Regret's cousin."],
	["From here Lanternrest is eleven lights and a smudge. You find your own and can't stop looking at it.", "Tolly", "Everybody does that, first time. Second time too."],
	["Odo lets you take the tiller. The Second Chance goes round in a slow and dignified circle.", "Odo", "Very good. Now do it on purpose."],
	["You drop a lantern on a cork float over the place where the Marrow Lass struck. It burns longer than it ought to.", "Tolly", "Goodnight, old girl."]]

func quay_sail() -> void:
	if not sail_ready():
		say_lines([{"who": "", "text": "The Second Chance, tied up and pleased with herself. There are three cushions in her now. She goes out at dusk on fair days, 5pm to 9pm, if it isn't blowing."}]); return
	open_menu("Odo and Tolly are casting off", [{"label": "Get in", "id": "go"}, {"label": "Wave them off", "id": "no"}], func(c):
		if c != "go": return false
		var k: int = int(G.s.get("sail_n", 0))
		var sl: Array = SAILS[k % SAILS.size()]
		G.s["sail_n"] = k + 1; G.s["sail_day"] = int(G.s.day)
		travel(func():
			G.s.time = maxf(float(G.s.time), minf(float(G.s.time) + 1.5, 21.0))
			G.s.en = float(G.max_en()); G.add_friend("odo", 4); G.add_friend("tolly", 4)
			say_lines([{"who": "", "text": sl[0]}, {"who": sl[1], "text": sl[2]}, {"who": "", "text": "(Rested through: full energy. +4 friendship with Odo and Tolly.)"}])
			G.save(), "iris", false)
		return false)
