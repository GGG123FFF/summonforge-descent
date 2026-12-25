extends "res://world_shed.gd"
# ---------------------------------------------------------------- what you can hear (v1.7)
# Three questions, each answered in one place: what are your feet on (ground_kind), what's going on round you (place_beds),
# and what did that tool just hit (tool_sound). The sounds themselves are made by tools/bake_sfx.py and played by sfx.gd.
const STONE_FL := ["ci_stone", "ci_sbrick", "ci_brick"]      # ROOMS[r].fl: the floors that ring. Read off the room, so a new one can't be forgotten (v4.5)
const FIRE_ROOMS := ["camp", "dome"]      # fires in the picture. Anywhere else, it's whether there's a fu_fire or a fu_stove standing in it
const CAVE_ROOMS := ["cellar", "camp", "vault", "carvers", "noon", "choir", "tmhall", "fallcave", "seacave", "harthall"]
const ANIMAL_SAYS := {"hen": "hen", "duck": "duck", "sheep": "sheep", "goat": "sheep", "pig": "pig", "cow": "cow", "highland": "cow"}
var ear_t := 0.0
var call_t := 6.0

# ---- underfoot
func ground_kind() -> String:
	var p: Vector2 = P.pos
	var snow: bool = G.season() == 3
	match room:
		"":
			if on_bridge(p, 6.0) or PIER.grow(8).has_point(p) or JETTY.grow(8).has_point(p): return "wood"
			if on_ford(p): return "wet"
			if in_cinder(p): return "stone"
			if area_of(p) == "vale": return "dirt" if G.s.plots.has(G.plot_key(Vector2i(int((p.x - PL.x) / PS), int((p.y - PL.y) / PS)))) else "grass"
			if p.x > HB_X0 and p.y > sea_y(p.x) - 90.0: return "sand"
			if paved.has(cell_of(p)) or (area_of(p) == "temple" and p.x > 6370.0 and p.y < 1360.0): return "stone"
			if snow: return "snow"
			return "dirt" if is_dirt(cell_of(p)) or G.s.plots.has(G.plot_key(Vector2i(int((p.x - PL.x) / PS), int((p.y - PL.y) / PS)))) else "grass"
		"waste": return "stone" if aw_oval(p, AW_SQ, Vector2(300, 150)) or aw_oval(p, AW_SUN, Vector2(150, 110)) else ("grass" if aw_oval(p, AW_OASIS, AW_OASIS_R + Vector2(60, 40)) else "sand")
		"cove": return "wet" if p.y > cove_sea(p.x) - 26.0 else "sand"
		"harbour": return "wood" if p.y < 440.0 else "sand"
		"isle", "skerry": return "sand"
		"ridge": return "snow"
		"pass": return pass_floor(p)
		"hollow", "quarry": return "stone"
		"under": return "dirt"
		"thorn": return "snow" if snow else ("dirt" if zone_dirt.has(Vector2i((p / 32.0).floor())) else "grass")
		"hart": return hart_floor(p)
		"glade", "orchard", "pasture": return "snow" if snow else "grass"
		"fen": return fen_floor(p)
	return "stone" if String(ROOMS[room].get("fl", "")) in STONE_FL else "wood"

func has_fire(r: String) -> bool: return FIRE_ROOMS.has(r) or room_pieces(r).any(func(a): return String(a[0]) in ["fu_fire", "fu_stove"])
# going in or out: a door if it's got one, steps down if it's a cave, and nothing at all for a wood or a beach
func way_sound(r: String) -> void:
	if CAVE_ROOMS.has(r): Sfx.play("stairs", -4.0)
	elif not (OUT_ROOMS.has(r) or ZONES.has(r) or r in ["pass", "harbour", "isle", "skerry"]): Sfx.play("door")

func foot_sound() -> void: Sfx.play("step_" + ground_kind(), 0.0 if mounted < 0 else 3.0, 0.08)

func pass_floor(_p: Vector2) -> String: return "stone"      # world_pass.gd
func hart_floor(_p: Vector2) -> String: return "grass"      # world_hart.gd
func hart_water_db(_p: Vector2) -> float: return -20.0
func pass_water_db(_p: Vector2) -> float: return -20.0

# ---- all round: every loop that ought to be going here, and how loud
func place_beds() -> Dictionary:
	var b := {}
	var hr: float = float(G.s.time)
	var wx: int = int(G.s.wx)
	var dark: bool = hr >= 20.0 or hr < 5.0
	var cold: bool = G.season() == 3
	var inside: bool = room != "" and not OUT_ROOMS.has(room) and not ZONES.has(room) and not room in ["pass", "harbour", "isle", "skerry"]
	var live := func(db: float) -> void:            # birds or crickets; neither in the rain, or in winter
		if wx == 1 or wx == 2: return
		if cold: b["amb_wind"] = db - 6.0
		elif dark: b["amb_night"] = db
		else: b["amb_day"] = db
	if inside:
		if has_fire(room): b["amb_fire"] = -2.0
		if CAVE_ROOMS.has(room): b["amb_cave"] = 0.0
		elif wx == 1 or wx == 2: b["amb_rain_in"] = 0.0 if wx == 1 else 3.0
		if room in ["boathouse", "seacave", "fallcave"]: b["amb_river"] = -6.0
		return b
	if room != "waste" and room != "hollow" and room != "under":
		if wx == 1: b["rain"] = 0.0
		elif wx == 2: b["storm"] = 0.0
	match room:
		"waste": b["amb_desert"] = 5.0 if wx == 2 else 0.0
		"ridge": b["amb_wind"] = 2.0
		"pass": b["amb_wind"] = lerpf(-3.0, -12.0, clampf(P.pos.y / 1500.0, 0.0, 1.0)); b["amb_river"] = pass_water_db(P.pos)
		"quarry": b["amb_wind"] = -5.0
		"hart": live.call(0.0); b["amb_river"] = hart_water_db(P.pos)
		"hollow", "under": b["amb_cave"] = 0.0
		"fen": b["amb_fen"] = 0.0
		"harbour", "isle", "skerry": b["amb_quay"] = 0.0
		"cove": b["amb_quay"] = clampf(-(cove_sea(P.pos.x) - P.pos.y) / 40.0, -14.0, 0.0)
		"":
			if in_cinder(P.pos): b["amb_lava"] = 0.0; return b
			if area_of(P.pos) == "vale":
				if wx == 0 or wx == 3: b["amb_night" if dark else "amb_day"] = 0.0
				b["amb_river"] = clampf(-P.pos.distance_to(VMAP.position + Vector2(330, 330)) / 50.0, -18.0, 0.0); return b
			live.call(-3.0 if area_of(P.pos) == "village" else 0.0)
			var rd: float = river_d(P.pos)
			if rd < 420.0: b["amb_river"] = clampf(-rd / 22.0, -20.0, 0.0)
			if P.pos.x > HB_X0:
				var sd: float = sea_y(P.pos.x) - P.pos.y
				if sd < 620.0: b["amb_quay"] = clampf(-sd / 30.0, -20.0, 0.0)
		_: live.call(0.0)
	return b

func ear_tick(dt: float) -> void:
	ear_t -= dt
	if ear_t <= 0.0: ear_t = 0.4; Sfx.beds(place_beds())
	# somebody in the paddock has something to say, if you're near enough to hear it
	call_t -= dt
	if call_t > 0.0 or not (room == "" or room == "barn"): return
	call_t = rng.randf_range(7.0, 18.0)
	var near: Array = []
	for i in mini(apos.size(), G.s.herd.size()):
		if (int(G.s.herd[i].get("pen", 0)) == 3) == (room == "barn") and Vector2(apos[i].pos).distance_to(P.pos) < 380.0 and not vx_away(i): near.append(i)
	if near.is_empty() or G.is_dark(): return
	var k: int = near[rng.randi() % near.size()]
	animal_says(k, -4.0 - Vector2(apos[k].pos).distance_to(P.pos) / 40.0)

func animal_says(i: int, db: float = 0.0) -> void:
	if i < 0 or i >= G.s.herd.size(): return
	var s: String = String(ANIMAL_SAYS.get(String(G.s.herd[i].k), ""))
	if s != "": Sfx.play(s, db, 0.10)

# ---- the tool lands: what it hit, and over it the ring of whatever the tool's made of
const TOOL_SAYS := {"hoe": "hoe", "water": "water", "harvest": "harvest", "sickle": "harvest", "plant": "plant", "pick": "plant", "chop": "chop", "axe": "chop", "break": "rock", "pickaxe": "rock", "dig": "dig", "swish": "swish", "catch": "catch"}
const EDGED := ["hoe", "harvest", "chop", "break", "dig", "sickle", "axe", "pickaxe"]
func tool_sound(k: String) -> void:
	if k == "pet":
		var id: String = String(target.get("id", ""))
		if id.begins_with("an:") or id.begins_with("animal:"): animal_says(int(id.get_slice(":", 1)))
		Sfx.play("heal", -6.0); return
	Sfx.play(String(TOOL_SAYS.get(k, "swish")))
	if EDGED.has(k):
		var tier: int = tool_tier(String(ACT_TOOL[k]))
		if tier > 0: Sfx.play("edge_%d" % mini(tier, 4), 0.0, 0.02)

func tool_windup(k: String) -> void:
	if EDGED.has(k) or k == "swish": Sfx.play("swish", -9.0, 0.12)
