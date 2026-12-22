extends "res://world_land.gd"
# ---------------------------------------------------------------- beyond the hedge (v0.44)
# The valley's three new places, plus the storyline journal. Core calls in through the vx_* hooks
# (empty stand-ins in world_core.gd); everything here overrides them. world.gd sits on top of this.
#
#   Thistledown Pasture  north of the pens. Turn the herd out to graze (no hay, extra love), fish the
#                        millpond, forage, dig secrets, enter the Thistledown Show (day 6, Bree judges),
#                        and win over the stray goat.
#   The Old Quarry       off the mountain pass, over Brann's rebuilt bridge. Nine faces that reshuffle
#                        every night (pick tier gates the rich ones), the glowing seam you open with
#                        Brann's charges, and the Quarry Colossus asleep in the old workings.
#   The Old Seed House   the west end of the village. Hesper's ledger: lay one of every crop in it and that crop
#                        grows as an heirloom strain for good.
#
# Data and rules live in g.gd ("beyond the hedge") and stories.gd; this file is places, drawing and input.

const PASTURE_DOOR := Vector2(1480, 748)
const SEEDHOUSE_DOOR := Vector2(190, 2060)   # v0.57: the west end of North Lane
const PADDOCK_TROUGH := Vector2(1680, 1046)   # v0.45: between the paddocks, one press feeds everyone outside
const DOG_BASKET := Vector2(1612, 1050)       # v0.46: where the dog leaves the morning's produce
const STALL_POS := Vector2(1400, 2690)        # v0.57: the south edge of the Square (foot of the counter)        # v0.47: the market stall on the village plaza (foot of the counter)
const VX_ROOMS := ["pasture", "quarry", "seedhouse", "vault", "observatory"]

# pasture layout (room coordinates: the floor runs x 256-1024, y 140-620)
const PA_POND := Vector2(800, 320)
const PA_POND_R := Vector2(150, 72)
const PA_MILL := Vector2(664, 286)
const PA_RING := Vector2(430, 392)
const PA_RING_R := Vector2(104, 56)
const PA_POST := Vector2(960, 548)
const PA_GRAZE := Rect2(330, 470, 560, 90)
const PA_LO := Color(0.56, 0.72, 0.40)
const PA_HI := Color(0.96, 1.02, 0.70)

# quarry layout
const QY_SEAM := Vector2(912, 250)
const QY_LAIR := Vector2(930, 470)
const QY_LO := Color(0.58, 0.54, 0.48)
const QY_HI := Color(0.90, 0.84, 0.74)

# seed house layout
const SH_DESK := Vector2(640, 352)
const SH_JARS := Vector2(372, 300)
const SH_NOTES := Vector2(910, 300)

func vx_owns(r: String) -> bool:
	return r in VX_ROOMS

# ---------------------------------------------------------------- the overworld side
func _build_solids() -> void:
	super()
	# the seed house itself: the door is at its foot, the walls are solid
	solids.append(Rect2(SEEDHOUSE_DOOR.x - 62.0, SEEDHOUSE_DOOR.y - 74.0, 124.0, 58.0))
	solids.append(Rect2(STALL_POS.x - 58.0, STALL_POS.y - 44.0, 116.0, 36.0))

# the reach audit (selftest) walks to these too
func audit_points() -> Dictionary:
	var pts: Dictionary = super()
	pts["pasture gate"] = PASTURE_DOOR + Vector2(0, 30)
	pts["seed house door"] = SEEDHOUSE_DOOR + Vector2(0, 34)
	return pts

func quarry_gate() -> Vector2:
	return pass_side(7, 1.0, PASS_HW + 40.0)

func vx_world_targets(list: Array, pp: Vector2) -> void:
	if pp.distance_to(STALL_POS) < 150.0:
		var sl := "Market stall (open 8am to 5pm)"
		if G.stall_open():
			var wn: Array = []
			for it in G.stall_wants(): wn.append(G.item_name(it).to_lower())
			sl = "Stall: %s wants %s" % [String(G.NPCS[G.stall_keeper()].n).split(" ")[0], ", ".join(wn)]
		list.append({"id": "vx:stall", "pos": STALL_POS + Vector2(0, 30), "r": 70.0, "label": sl})
	if pp.distance_to(DOG_BASKET) < 120.0 and G.basket_count() > 0:
		list.append({"id": "vx:basket", "pos": DOG_BASKET, "r": 52.0, "label": "Produce basket: take %d thing%s %s gathered" % [G.basket_count(), "" if G.basket_count() == 1 else "s", G.dog_name()]})
	if pp.distance_to(PADDOCK_TROUGH) < 140.0 and not G.s.herd.is_empty():
		var hungry := 0
		for i in G.s.herd.size():
			var a: Dictionary = G.s.herd[i]
			if int(a.get("pen", 0)) != 3 and not a.fed and not vx_away(i): hungry += 1
		list.append({"id": "vx:trough", "pos": PADDOCK_TROUGH, "r": 64.0,
			"label": ("Paddock trough: feed %d animal%s  (%d feed)" % [hungry, "" if hungry == 1 else "s", int(G.s.feed)]) if hungry > 0 else "Paddock trough (everyone's fed)"})
	if pp.distance_to(PASTURE_DOOR) < 140.0:
		var lbl := "Thistledown Pasture"
		if G.grazing_today() and float(G.s.time) < 18.0: lbl = "Thistledown Pasture (the herd is out at grass)"
		list.append({"id": "vx:pasture", "pos": PASTURE_DOOR, "r": 80.0, "label": lbl})
	if G.has_build("fishpond") and pp.distance_to(fpond_at()) < 170.0:
		var fp: Dictionary = G.fpond()
		var fl := "Fish pond: stock it with a fish from your bag"
		if String(fp.sp) != "":
			fl = "Fish pond: %d %s%s" % [int(fp.n), G.item_name(String(fp.sp)).to_lower(), ("  (%d roe ready)" % int(fp.roe)) if int(fp.roe) > 0 else ""]
		list.append({"id": "vx:fpond", "pos": fpond_at() + Vector2(0, 14), "r": 90.0, "label": fl})
	if pp.distance_to(SEEDHOUSE_DOOR) < 140.0:
		list.append({"id": "vx:seedhouse", "pos": SEEDHOUSE_DOOR + Vector2(0, 14), "r": 70.0,
			"label": "The Old Seed House" if G.ledger_open() else "The Old Seed House (locked)"})

func vx_world_interact(id: String) -> bool:
	match id:
		"vx:stall":
			if not G.stall_open(): toast("The stall's shut. It opens 8am to 5pm, and not in a storm.", 2.5); return true
			stall_menu(); return true
		"vx:basket":
			var bn: int = G.basket_take()
			toast("Took %d thing%s from the basket. Good dog." % [bn, "" if bn == 1 else "s"], 2.0)
			Sfx.play("harvest", -6.0); G.save(); return true
		"vx:trough":
			if int(G.s.feed) <= 0: toast("No feed. Craft it at the kitchen or buy it from Marta.", 2.2); return true
			var n: int = G.paddock_feed_all()
			toast("Fed %d animal%s at the trough." % [n, "" if n == 1 else "s"] if n > 0 else "Everyone outside is already fed.", 2.0)
			if n > 0: Sfx.play("plant", -6.0)
			G.save(); return true
		"vx:pasture": pasture_gate_menu(); return true
		"vx:fpond": fpond_menu(); return true
		"vx:seedhouse":
			if not G.ledger_open():
				say_lines([{"who": "", "text": "A low stone house, ivy to the eaves. The door is locked and the windows are dark with dust."},
					{"who": "", "text": "Through the glass: shelves of jars, and a big book open on a desk. Marta might know who kept it."}])
				return true
			enter_room("seedhouse"); return true
	return false

# ---------------------------------------------------------------- the fish pond (v0.49)
# which swimming koi stands for a species in the pond: 0 orange, 1 dark, 2 silver
const KOI_OF := {"carp": 0, "rudd": 0, "salmon": 0, "trout": 0, "sunfish": 0, "gurnard": 0,
	"pike": 1, "tench": 1, "eel": 1, "burbot": 1, "perch": 1, "bass": 1, "pollack": 1, "seabass": 1}

func fpond_at() -> Vector2:
	return bat(_bld_by("fishpond"))

# the water's middle, for the fish swimming in it
func fpond_mid() -> Vector2:
	var b: Dictionary = _bld_by("fishpond")
	return fpond_at() + Vector2(0, -Art.piece_size(String(b.p)).y * float(b.s) * 0.5)

func fpond_menu() -> void:
	var fp: Dictionary = G.fpond()
	var its: Array = []
	if String(fp.sp) == "":
		for k in G.LOG_ORDER:
			if G.fpond_ok(k) and G.crops_of(k) > 0:
				its.append({"label": "Stock it with %s  (have %d)" % [G.item_name(k).to_lower(), G.crops_of(k)], "id": "stock:" + k})
		if its.is_empty(): toast("Catch a fish and bring it here to stock the pond. Any common river or sea fish will do.", 3.0); return
	else:
		var nm: String = G.item_name(String(fp.sp)).to_lower()
		if int(fp.n) > 1: its.append({"label": "Net %d %s  (one stays to breed)" % [int(fp.n) - 1, nm], "id": "take"})
		if int(fp.roe) > 0: its.append({"label": "Collect %d %s roe" % [int(fp.roe), nm], "id": "roe"})
		its.append({"label": "Empty the pond and start again", "id": "empty"})
	its.append({"label": "Back", "id": "back"})
	var title := "Fish pond" if String(fp.sp) == "" else "Fish pond: %d/%d %s, a new fish every %d days%s" % [int(fp.n), G.FPOND_MAX, G.item_name(String(fp.sp)).to_lower(), G.FPOND_DAYS, ", roe daily" if int(fp.n) >= G.FPOND_MAX else ""]
	open_menu(title, its, func(c):
		var cs := String(c)
		if cs.begins_with("stock:"): toast(G.fpond_stock(cs.substr(6)), 3.0)
		elif cs == "take": toast("Netted %d." % G.fpond_take(), 2.0)
		elif cs == "roe": toast("Collected %d roe. The preserves jar will age it." % G.fpond_roe(), 2.5)
		elif cs == "empty": toast("You net all %d and the pond is empty again." % G.fpond_empty(), 2.5)
		if cs != "back": G.save()
		return false)

# ---------------------------------------------------------------- legendary sightings (v0.49)
var sight: Dictionary = {}     # {"k": legend, "ms": when it began}
const SIGHT_LINES := {
	"dawnkoi": [["", "The pond is still and grey. Then, for a heartbeat, something the colour of sunrise turns just under the surface."],
		["", "A koi, longer than your arm. It seems to look straight at you, then sinks without a ripple."]],
	"lionmane": [["", "Under the harbour lamps, a shape drifts past the end of the pier: striped, slow, trailing spines like a mane."],
		["", "Odo wasn't making it up."]],
	"millqueen": [["", "Leaves turn on the millpond. Under them, something red and enormous coils past the old wheel, whiskers trailing like weed."],
		["", "Tolly's gran's queen. She's real."]],
	"frostfin": [["", "Through the ice hole: a pale blue glow, then a fin like cut glass, turning slowly in the dark water."],
		["", "It doesn't hurry. Nothing under the ice ever does."]],
}

func sight_place(k: String) -> bool:
	match String(G.LEGENDS[k].water):
		"pond": return room == "" and P.pos.distance_to(POND) < 320.0
		"sea": return room == "harbour"
		"mill": return room == "pasture" and P.pos.distance_to(PA_POND) < 320.0
	return false

func sight_tick() -> void:
	if not sight.is_empty(): return
	for k in G.LEGENDS:
		if G.leg_sight_now(String(k)) and sight_place(String(k)):
			sight_start(String(k)); return

func sight_start(k: String) -> void:
	sight = {"k": k, "ms": Time.get_ticks_msec()}
	var lines: Array = []
	for ln in SIGHT_LINES[k]: lines.append({"who": String(ln[0]), "text": String(ln[1])})
	var r: String = St.bump("sight_" + k)
	if r != "": lines.append({"who": "", "text": r})
	G.save()
	say_lines(lines, func(): sight = {})

# where the sighted legend is in its water, and which way it faces
func sight_pose(k: String, ms: float) -> Array:
	var q: float = fmod(ms / 6000.0, 1.0)
	match k:
		"dawnkoi": return [POND + Vector2(-110.0 + 220.0 * q, 10.0 * sin(q * TAU)), Vector2.RIGHT]
		"lionmane": return [Vector2(330.0 + 320.0 * q, 250.0 + 12.0 * sin(q * TAU)), Vector2.RIGHT]
		"millqueen": return [PA_POND + Vector2(130.0 - 260.0 * q, 8.0 * sin(q * TAU)), Vector2.LEFT]
		"frostfin": return [pond_bank() + Vector2(-10.0 + 20.0 * sin(q * TAU), -42.0), Vector2.RIGHT if cos(q * TAU) > 0.0 else Vector2.LEFT]
	return [Vector2.ZERO, Vector2.RIGHT]

func draw_sight() -> void:
	if sight.is_empty(): return
	var k: String = String(sight.k)
	var ms: float = float(Time.get_ticks_msec() - int(sight.ms))
	var pose: Array = sight_pose(k, ms)
	var fade: float = clampf(ms / 400.0, 0.0, 1.0)
	var L: Dictionary = G.LEGENDS[k]
	match k:
		"lionmane":
			# a dark shape under the water, not a clear look
			Art.koi(self, 1, pose[0], pose[1], ms, 2.0, Color(0.05, 0.08, 0.12, 0.55 * fade))
		"frostfin":
			Art.koi(self, int(L.koi), pose[0], pose[1], ms, 0.7, Color(1, 1, 1, 0.85 * fade))
		_:
			Art.koi(self, int(L.koi), pose[0], pose[1], ms, 1.6, Color(1, 1, 1, 0.8 * fade))

# the field gate by the pens: walk through, or drive the herd out first
func pasture_gate_menu() -> void:
	var its: Array = [{"label": "Go through to the pasture", "id": "go"}]
	if not G.s.herd.is_empty():
		var b: String = G.graze_block()
		its.append({"label": "Turn the herd out to graze" if b == "" else "Turn the herd out  (%s)" % b, "id": "graze"})
	its.append({"label": "Back", "id": "back"})
	open_menu("Thistledown Pasture", its, func(c):
		if c == "go": call_deferred("enter_room", "pasture")
		elif c == "graze":
			var msg: String = G.graze_send()
			toast(msg, 3.5)
			if G.grazing_today(): Sfx.play("open", -4.0)
			G.save()
		return false)

func vx_draw_world_doors(vr: Rect2) -> void:
	var f := ThemeDB.fallback_font
	if vr.has_point(PASTURE_DOOR):
		# a field gate in a hawthorn hedge, with the pasture's name burned into the board
		for hx in 9:
			if hx == 4: continue
			var hp := PASTURE_DOOR + Vector2(-152.0 + float(hx) * 38.0, -4.0)
			Art.piece(self, "cl_tuft", hp + Vector2(0, 2), 1.1, Color(0.62, 0.80, 0.46))
		Art.piece(self, "fp_post", PASTURE_DOOR + Vector2(-26, 4), 1.0)
		Art.piece(self, "fp_post", PASTURE_DOOR + Vector2(26, 4), 1.0)
		var open: bool = G.grazing_today() and float(G.s.time) < 18.0
		if open:
			draw_line(PASTURE_DOOR + Vector2(26, -26), PASTURE_DOOR + Vector2(50, -6), Color("8a6a40"), 4.0)
			draw_line(PASTURE_DOOR + Vector2(26, -14), PASTURE_DOOR + Vector2(50, 6), Color("8a6a40"), 4.0)
		else:
			for gy in 3:
				draw_line(PASTURE_DOOR + Vector2(-22, -30.0 + gy * 11.0), PASTURE_DOOR + Vector2(22, -30.0 + gy * 11.0), Color("8a6a40"), 4.0)
		Art.piece(self, "a11_sign", PASTURE_DOOR + Vector2(-70, 10), 0.9)
		draw_string(f, PASTURE_DOOR + Vector2(-90, -58), "Thistledown Pasture", HORIZONTAL_ALIGNMENT_CENTER, 180, 13, Color("ffe08a"))
	if vr.has_point(SEEDHOUSE_DOOR):
		draw_string(f, SEEDHOUSE_DOOR + Vector2(-80, -150), "The Old Seed House", HORIZONTAL_ALIGNMENT_CENTER, 160, 13, Color("ffe08a") if G.ledger_open() else Color("c8c0a8"))

# the seed house stands in the y-sort with trees and buildings, so you can walk behind its eaves
func vx_world_ds(ds: Array, vis: Rect2) -> void:
	if G.has_build("fishpond") and vis.grow(120).has_point(fpond_at()) and String(G.fpond().sp) != "":
		ds.append({"y": fpond_at().y - 399.0, "k": "vx", "w": "fpond"})
	if not sight.is_empty() and room == "": ds.append({"y": POND.y - 399.0, "k": "vx", "w": "sight"})
	if vis.grow(120).has_point(STALL_POS):
		if G.stall_open() and not G.staging: ds.append({"y": STALL_POS.y + 4.0, "k": "npc_at", "id": G.stall_keeper(), "p": STALL_POS + Vector2(-84, 4)})
		ds.append({"y": STALL_POS.y, "k": "ftree", "nm": "f_stall", "p": STALL_POS, "sc": 2.0, "mod": Color.WHITE if G.stall_open() else Color(0.75, 0.72, 0.68)})
	if G.basket_count() > 0 and vis.grow(80).has_point(DOG_BASKET): ds.append({"y": DOG_BASKET.y, "k": "ftree", "nm": "a13_basket", "p": DOG_BASKET + Vector2(0, 2), "sc": 1.1, "mod": Color.WHITE})
	if vis.grow(80).has_point(PADDOCK_TROUGH): ds.append({"y": PADDOCK_TROUGH.y, "k": "vxtrough"})
	if vis.grow(160).has_point(SEEDHOUSE_DOOR):
		ds.append({"y": SEEDHOUSE_DOOR.y - 2.0, "k": "ftree", "nm": "cl_hut", "p": SEEDHOUSE_DOOR + Vector2(0, -2), "sc": 0.85, "mod": Color(1, 1, 1) if G.ledger_open() else Color(0.86, 0.84, 0.80)})
		for gi in 3:
			ds.append({"y": SEEDHOUSE_DOOR.y + 20.0, "k": "ftree", "nm": "cl_tuftg", "p": SEEDHOUSE_DOOR + Vector2(-70.0 + gi * 64.0 + (40.0 if gi == 1 else 0.0), 24), "sc": 0.8, "mod": Color(0.9, 0.96, 0.78)})

func vx_draw_trough() -> void:
	var t := PADDOCK_TROUGH
	draw_circle(t + Vector2(0, 4), 30, Color(0, 0, 0, 0.18))
	for lx in [-30.0, 26.0]: draw_rect(Rect2(t + Vector2(lx, -10), Vector2(4, 14)), Color("5a4226"))
	draw_colored_polygon(PackedVector2Array([t + Vector2(-36, -26), t + Vector2(36, -26), t + Vector2(30, -6), t + Vector2(-30, -6)]), Color("8a6a40"))
	draw_rect(Rect2(t + Vector2(-32, -26), Vector2(64, 5)), Color("3a2a18"))
	if int(G.s.feed) > 0:
		for hk in 11: draw_line(t + Vector2(-28.0 + float(hk) * 5.4, -24), t + Vector2(-30.0 + float(hk) * 5.8, -30.0 - float(hk % 3)), Color("d8b860"), 2.0)
	draw_line(t + Vector2(-34, -16), t + Vector2(34, -16), Color("6a4e2c"), 1.5)
	Art.piece(self, "tf_feed", t + Vector2(46, 4), 1.0)

func vx_map_labels(lab: Callable) -> void:
	lab.call(PASTURE_DOOR, "Thistledown", Color("a8d070"))
	lab.call(SEEDHOUSE_DOOR, "Seed House", Color("d0b070") if G.ledger_open() else Art.UI_MUTED)

# the herd is away at grass from when you turn them out until the evening
func vx_away(i: int) -> bool:
	if i == mounted or i >= G.s.herd.size(): return false
	if bool(G.s.herd[i].get("yg", false)): return false
	return G.grazing_today() and float(G.s.time) < 18.0

# ---------------------------------------------------------------- the mountain pass: the quarry bridge
func vx_pass_targets(list: Array) -> void:
	var qg := quarry_gate()
	if G.quarry_open(): list.append({"id": "vx:quarry", "pos": qg, "r": 90.0, "label": "Cross the bridge to the Old Quarry"})
	else: list.append({"id": "vx:quarry", "pos": qg, "r": 90.0, "label": "A fallen bridge over a gully"})

func vx_pass_interact(id: String) -> bool:
	if id != "vx:quarry": return false
	if not G.quarry_open():
		var lines: Array = [{"who": "", "text": "Rotten rope and half a plank, hanging over a gully. On the far side, cut stone steps lead up to a quarry."}]
		if St.status("quarry") == "active" and St.stage_i("quarry") == 2: lines.append({"who": "", "text": "Brann's crew are hard at it. \"Tomorrow!\" one of them shouts."})
		elif St.status("quarry") != "done": lines.append({"who": "", "text": "Brann the smith would know who built it."})
		say_lines(lines)
		return true
	enter_room("quarry")
	return true

func vx_pass_pieces(behind: Array, front: Array) -> void:
	var qg := quarry_gate()
	(behind if qg.y < P.pos.y else front).append(["cl_adit", qg + Vector2(-6, -6), 1.0])
	(behind if qg.y + 30.0 < P.pos.y else front).append(["a11_sign" if G.quarry_open() else "cl_signw2", qg + Vector2(44, 24), 0.9])

# ---------------------------------------------------------------- rooms: shared plumbing
func vx_door_out(r: String) -> Vector2:
	match r:
		"seedhouse": return SEEDHOUSE_DOOR + Vector2(0, 44)
		"observatory": return OBS_DOOR + Vector2(0, 18)      # 40 was over the edge of the hill: you came out inside the cliff
		"pasture": return PASTURE_DOOR + Vector2(0, 34)
	return P.pos

func vx_leave() -> bool:
	if room == "quarry":
		room = "pass"; P.pos = quarry_gate() + Vector2(12, 52); P.face = Vector2.DOWN
		if pass_blocked(P.pos): P.pos = PASS_PTS[7]
		return true
	if room == "vault":
		room = "quarry"; P.pos = QY_LAIR + Vector2(0, 70); P.face = Vector2.DOWN
		return true
	return false   # every other room here lets you out where vx_door_out says

func vx_room_target(pp: Vector2) -> Dictionary:
	var list: Array = []
	match room:
		"pasture": pasture_targets(list)
		"quarry": quarry_targets(list)
		"seedhouse": seedhouse_targets(list)
		"vault": vault_targets(list)
		"observatory": obs_targets(list)
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return room_pet_target(pp, best)

func vx_interact(id: String) -> bool:
	match room:
		"pasture": return pasture_interact(id)
		"quarry": return quarry_interact(id)
		"seedhouse": return seedhouse_interact(id)
		"vault": return vault_interact(id)
		"observatory": return obs_interact(id)
	return false

func vx_blocked(p: Vector2) -> bool:
	match room:
		"pasture":
			var e: Vector2 = (p - PA_POND) / (PA_POND_R + Vector2(10, 8))
			if e.length() < 1.0: return true
			if p.distance_to(PA_MILL + Vector2(0, -6)) < 30.0: return true
			if p.distance_to(PA_POST) < 14.0: return true
		"quarry":
			if p.y < 268.0: return true
			for i in G.QUARRY_N:
				if G.quarry_ready(i) and p.distance_to(qy_face(i) + Vector2(0, -6)) < 24.0: return true
			if p.distance_to(QY_LAIR + Vector2(0, -34)) < 52.0: return true
	return false

func vx_draw_back() -> void:
	match room:
		"pasture": draw_pasture_back()
		"quarry": draw_quarry_back()
		"seedhouse": draw_seedhouse_back()
		"vault": draw_vault_back()
		"observatory": draw_obs_back()

func vx_room_ds(ds: Array) -> void:
	if not sight.is_empty(): ds.append({"y": -1000.0, "k": "vx", "w": "sight"})
	if room == "house":
		var tr: Array = G.trophies()
		for ti in tr.size(): ds.append({"y": 200.0, "k": "vx", "w": "trophy", "i": ti, "id": String(tr[ti])})
	if room == "pasture":
		for i in G.s.herd.size():
			if vx_away(i): ds.append({"y": graze_at(i).pos.y, "k": "vx", "w": "graze", "i": i})
		ds.append({"y": PA_POST.y, "k": "vx", "w": "post"})
		if stray_here(): ds.append({"y": stray_pos().y, "k": "vx", "w": "stray"})
		if G.show_today(): ds.append({"y": PA_RING.y - PA_RING_R.y + 6.0, "k": "vx", "w": "bree"})
	elif room == "quarry":
		for i in G.QUARRY_N: ds.append({"y": qy_face(i).y, "k": "vx", "w": "face", "i": i})
	for ci in scene_cast.size(): ds.append({"y": Vector2(scene_cast[ci][1]).y, "k": "vx", "w": "cast", "i": ci})

const TROPHY_X := [360.0, 610.0, 700.0, 940.0]
func vx_draw_ds(e: Dictionary, _f: Font, tms: float) -> void:
	match String(e.get("w", "")):
		"sight": draw_sight()
		"fpond":
			var fp: Dictionary = G.fpond()
			var c := fpond_mid()
			var kv: int = int(KOI_OF.get(String(fp.sp), 2))
			for fi in mini(int(fp.n), G.FPOND_MAX):
				var ph: float = tms / (5200.0 + float(fi) * 410.0) * TAU + float(fi) * 1.9
				var rr := Vector2(28.0 + float(fi % 3) * 8.0, 14.0 + float(fi % 2) * 6.0)
				var at := c + Vector2(cos(ph) * rr.x, sin(ph) * rr.y)
				var fc := Vector2(-sin(ph) * rr.x, cos(ph) * rr.y)
				Art.koi(self, kv, at, fc, tms + float(fi) * 137.0, 0.62, Color(1, 1, 1, 0.9))
		"trophy":
			var tx: float = float(TROPHY_X[int(e.i) % TROPHY_X.size()])
			Art.piece(self, "fu_pt_wave", Vector2(tx, 224), 2.4)
			Art.piece(self, "f_i_" + String(e.id), Vector2(tx, 210), 1.15)
		"graze":
			var gi: int = int(e.i)
			if gi >= G.s.herd.size(): return
			var a: Dictionary = G.s.herd[gi]
			var g: Dictionary = graze_at(gi)
			draw_circle(g.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
			Art.animal(self, G.sheet_of(a), g.pos + Vector2(0, 6), g.face, g.moving, tms + float(gi) * 300.0, float(G.ANIMALS[a.k].sc) * 0.9)
			if a.ready: draw_circle(g.pos + Vector2(0, -44), 5.0, Color(1.0, 0.9, 0.4, 0.8 + 0.2 * sin(tms * 0.006)))
		"stray":
			var sp := stray_pos()
			draw_circle(sp + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
			var near: bool = P.pos.distance_to(sp) < 150.0
			Art.animal(self, "fr_goat_blonde", sp + Vector2(0, 6), (P.pos - sp).normalized() if near else Vector2.LEFT, false, tms, float(G.ANIMALS["goat"].sc) * 0.9)
		"post":
			Art.piece(self, "fp_post", PA_POST + Vector2(0, 4), 1.2)
			if int(G.s.get("stray_hay_day", -1)) == int(G.s.day):
				for hk in 9:
					draw_line(PA_POST + Vector2(-16.0 + float(hk) * 4.0, 6), PA_POST + Vector2(-20.0 + float(hk) * 5.0, -4.0 + sin(float(hk)) * 3.0), Color("d8b860"), 2.0)
		"bree":
			Art.person(self, G.npc_sheet("bree"), PA_RING + Vector2(0, -PA_RING_R.y + 10.0), Vector2.DOWN, false, tms)
		"cast":
			var cc: Array = scene_cast[int(e.i)]
			var cp: Vector2 = cc[1]
			draw_circle(cp + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
			Art.person(self, G.npc_sheet(String(cc[0])), cp, (P.pos - cp).normalized() if P.pos.distance_to(cp) < 200.0 else Vector2.DOWN, false, tms)
		"face":
			var fi: int = int(e.i)
			var fp := qy_face(fi)
			if not G.quarry_ready(fi):
				Art.piece(self, "cc_rock%d" % (fi % 6), fp + Vector2(0, 4), 1.1, Color(0.80, 0.76, 0.70))
				return
			var k: String = G.quarry_kind(fi)
			var qk: Dictionary = G.QUARRY_KINDS[k]
			draw_circle(fp + Vector2(0, 4), 22, Color(0, 0, 0, 0.22))
			Art.piece(self, "%s%d" % [String(qk.node), fi % 3], fp + Vector2(0, 8), 0.95)
			if int(qk.tier) > int(G.s.tools[4]):
				# a face your pick can't take yet wears a faint red hatch, so you can see what to upgrade for
				draw_arc(fp + Vector2(0, -16), 26, 0, TAU, 20, Color(0.9, 0.3, 0.2, 0.35), 2.0)

# ---------------------------------------------------------------- Thistledown Pasture
func graze_at(i: int) -> Dictionary:
	var hx: float = hash_f(i * 13 + 5, 71)
	var hy: float = hash_f(i * 7 + 3, 73)
	var base := Vector2(PA_GRAZE.position.x + hx * PA_GRAZE.size.x, PA_GRAZE.position.y + hy * PA_GRAZE.size.y)
	var t: float = float(Time.get_ticks_msec()) / 1000.0 * 0.22 + hx * 6.3
	var pos := base + Vector2(sin(t) * 46.0, sin(t * 0.7 + 1.3) * 16.0)
	var vel := Vector2(cos(t) * 46.0, 0.7 * cos(t * 0.7 + 1.3) * 16.0)
	var moving: bool = vel.length() > 26.0
	return {"pos": pos, "face": vel.normalized() if moving else (Vector2.LEFT if vel.x < 0.0 else Vector2.RIGHT), "moving": moving}

func stray_stage() -> String:
	if St.status("stray") != "active": return ""
	return String(St.stage("stray").get("key", ""))

# she keeps her distance at first, and comes in closer the more hay you leave
func stray_here() -> bool:
	var k := stray_stage()
	if k == "stray_home": return true
	if St.status("stray") == "active" and St.stage_i("stray") >= 2: return true
	return k == "stray_hay" and St.count_of("stray") > 0

func stray_pos() -> Vector2:
	if stray_stage() == "stray_home" or St.stage_i("stray") >= 2: return PA_POST + Vector2(-46, 10)
	return Vector2(990, 230).lerp(PA_POST + Vector2(-60, -30), clampf(float(St.count_of("stray")) / 3.0, 0.0, 1.0))

func pond_bank() -> Vector2:
	return PA_POND + Vector2(-30, PA_POND_R.y + 30.0)

func pasture_targets(list: Array) -> void:
	wild_targets(list)   # forage, today's secret, and the way out
	list.append({"id": "pa:fish", "pos": pond_bank(), "r": 80.0, "label": "Fish through the ice hole" if G.season() == 3 else "Fish the millpond"})
	list.append({"id": "pa:mill", "pos": PA_MILL + Vector2(0, 30), "r": 50.0, "label": "The old mill wheel"})
	var sl := "The show ring  (next show: day %d)" % G.SHOW_DAY
	if G.season() == 3: sl = "The show ring  (no shows in winter)"
	elif G.show_today(): sl = "Thistledown Show: you've shown this season" if G.show_entered() else "Thistledown Show: enter your herd!"
	list.append({"id": "pa:show", "pos": PA_RING, "r": 100.0, "label": sl})
	var pk := stray_stage()
	var pl := "An old post, gnawed at the bottom"
	if pk == "stray_hay": pl = "Leave hay by the old post  (%d feed)" % int(G.s.feed)
	elif pk == "stray_home": pl = "Lead the stray home"
	list.append({"id": "pa:post", "pos": PA_POST, "r": 64.0, "label": pl})
	if stray_here() and pk != "stray_home": list.append({"id": "pa:stray", "pos": stray_pos(), "r": 50.0, "label": "The stray goat (she watches you)"})
	for i in G.s.herd.size():
		if not vx_away(i): continue
		var a: Dictionary = G.s.herd[i]
		var nm: String = String(a.get("name", a.k))
		var lbl := "Collect %s from %s" % [G.ANIMALS[a.k].verb, nm] if a.ready else ("Pet %s" % nm if not a.pet else "%s is grazing, %s" % [nm, G.love_band(a).split(" (")[0]])
		list.append({"id": "pa:an:%d" % i, "pos": graze_at(i).pos, "r": 54.0, "label": lbl})

func pasture_interact(id: String) -> bool:
	if id.begins_with("pa:an:"):
		var i: int = int(id.substr(6))
		if i >= G.s.herd.size(): return true
		var a: Dictionary = G.s.herd[i]
		var nm: String = String(a.get("name", a.k))
		if a.ready:
			var p := G.collect_animal(i)
			toast("Got %s (%dg)." % [G.item_name(p), G.item_sell(p)], 2.0)
		elif not a.pet:
			a.pet = true; a.love = int(a.love) + 1
			toast("%s leans into your hand, smelling of clover." % nm, 2.0)
		else:
			toast("%s is %s." % [nm, G.love_band(a)], 2.4)
		G.save(); return true
	match id:
		"pa:fish":
			P.face = Vector2.UP
			start_fish(false); fs["pond"] = true
			return true
		"pa:mill":
			var ml: Array = [{"who": "", "text": "The wheel hasn't turned in years. Moss on every paddle, and the race has silted up."}]
			if St.status("mirror") == "active": ml.append({"who": "", "text": "Tolly's gran stood here when the locket went in. The water below is dark and slow, and something big turns in it."})
			elif G.flag_get("mirror_done"): ml.append({"who": "", "text": "Somebody has tied a ribbon round the axle. Tolly, probably."})
			say_lines(ml); return true
		"pa:show": show_menu(); return true
		"pa:post":
			var pk := stray_stage()
			if pk == "stray_hay": toast(G.stray_hay(), 3.5); G.save(); return true
			if pk == "stray_home":
				var r: String = St.bump("stray_home")
				sync_herd()
				say_lines([{"who": "", "text": "You open the new gate. She looks at you for a long moment, then walks through it on her own, as if it were her idea."},
					{"who": "", "text": "You decide to call her Thistle."}, {"who": "", "text": r if r != "" else "Thistle has joined your herd."}])
				G.save(); return true
			toast("An old fence post. Something has been chewing it.", 2.0); return true
		"pa:stray":
			toast("She skitters back a few steps. Don't chase her. Leave the hay and let her come to you." if stray_stage() == "stray_hay" else "She watches you, chewing.", 3.0)
			return true
	return false

func show_menu() -> void:
	if G.season() == 3:
		say_lines([{"who": "", "text": "The show ring is frozen hard. Bree holds the Thistledown Show on day %d of spring, summer and autumn." % G.SHOW_DAY}]); return
	if not G.show_today():
		var past: Dictionary = G.s.get("shows", {})
		var rib := ""
		if past.has(G.show_key()): rib = " You took a %s ribbon this season." % G.SHOW_RIBBON[int(past[G.show_key()])]
		var sc: Dictionary = G.show_score()
		say_lines([{"who": "", "text": "A ring of hurdles, trodden flat. Bree judges the Thistledown Show here on day %d of the season.%s" % [G.SHOW_DAY, rib]},
			{"who": "", "text": "Bree scores your best-loved animal and how many kinds you keep. Your herd today would score %d (blue at 36, red at 20)." % int(sc.score)}])
		return
	if G.show_entered():
		say_lines([{"who": "Bree", "text": "You've had your turn this season. Come and watch the others, they're terrible."}]); return
	var sc2: Dictionary = G.show_score()
	open_menu("Thistledown Show  (your herd scores %d)" % int(sc2.score), [{"label": "Enter the show", "id": "in"}, {"label": "Not yet", "id": "no"}], func(c):
		if c == "in": call_deferred("show_run")
		return false)

func show_run() -> void:
	var r: Dictionary = G.show_enter()
	if not bool(r.ok): say_lines([{"who": "Bree", "text": String(r.text)}]); return
	var lead: String = ["Now that is an animal somebody loves. Best in show.", "Lovely condition. A second, and close.", "Healthy enough. Bring me a happier herd next time."][int(r.tier)]
	say_lines([{"who": "Bree", "text": lead}, {"who": "", "text": String(r.text)}])
	Sfx.play("levelup", -6.0)
	G.save()

func vx_pond_catch(fish: String) -> String:
	var out := ""
	var m1: String = St.bump("pond_fish")
	if fish == "mirrorcarp":
		var m2: String = St.bump("pond_mirror")
		if m2 != "": out += "  Something rattles inside it. A locket!"
	elif m1 != "": out += "  (" + m1 + ")"
	return out

func draw_pasture_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var winter_pond: bool = G.season() == 3
	draw_rect(Rect2(0, 0, 1280, 720), Color("10180a"))
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 5.0 + 21.0, float(ty) / 5.0 + 7.0) * 0.75 + vnoise(float(tx) / 1.6, float(ty) / 1.6) * 0.25
			var gc: Color = PA_LO.lerp(PA_HI, dk)
			if winter_pond: gc = gc.lerp(Color(1.25, 1.3, 1.35), 0.7)   # snow lies on the pasture as it does on the farm
			_tile_tint("gr%d" % (int(hash_f(tx * 3 + 11, ty * 5 + 1) * 977.0) % 5), at, gc)
	# a hedge along the back and the fell rising beyond it
	draw_rect(Rect2(256, 140, 768, 56), Color(0.30, 0.42, 0.26))
	for hx in 20:
		Art.piece(self, "cl_tuft", Vector2(268.0 + float(hx) * 40.0, 196.0 + hash_f(hx, 3) * 6.0), 1.3, Color(0.52, 0.70, 0.40))
	# the millpond: a dark bed, the water, a bright rim and slow rings where the fish rise
	var pts := PackedVector2Array()
	var rim := PackedVector2Array()
	for k in 33:
		var a: float = float(k) / 32.0 * TAU
		var wob: float = 1.0 + 0.04 * sin(a * 3.0 + 1.0)
		pts.append(PA_POND + Vector2(cos(a) * PA_POND_R.x, sin(a) * PA_POND_R.y) * wob)
		rim.append(PA_POND + Vector2(cos(a) * (PA_POND_R.x + 8.0), sin(a) * (PA_POND_R.y + 6.0)) * 1.0)
	draw_colored_polygon(rim, Color(0.42, 0.36, 0.24))
	var frozen: bool = G.season() == 3
	draw_colored_polygon(pts, Color(0.78, 0.86, 0.90) if frozen else Color(0.18, 0.32, 0.36))
	if frozen:
		# cracks in the ice, and the hole you fish through
		for ck in 7:
			var a0 := PA_POND + Vector2((hash_f(ck, 81) - 0.5) * 220.0, (hash_f(ck, 83) - 0.5) * 90.0)
			draw_line(a0, a0 + Vector2((hash_f(ck, 85) - 0.5) * 60.0, (hash_f(ck, 87) - 0.5) * 24.0), Color(0.62, 0.72, 0.78), 1.5)
		var ih := pond_bank() + Vector2(0, -42)
		draw_colored_polygon(_oval(ih, Vector2(22, 11)), Color(0.12, 0.22, 0.26))
		draw_arc(ih, 23, 0, TAU, 20, Color(0.95, 0.98, 1.0), 2.0)
	for ri in (0 if frozen else 3):
		var rp := PA_POND + Vector2((hash_f(ri, 5) - 0.5) * 180.0, (hash_f(ri, 9) - 0.5) * 70.0)
		var ph: float = fmod(tms * 0.4 + float(ri) * 0.33, 1.0)
		draw_arc(rp, 6.0 + ph * 22.0, 0, TAU, 18, Color(0.75, 0.88, 0.90, 0.35 * (1.0 - ph)), 1.5)
	for li in (0 if frozen else 5):
		var lp := PA_POND + Vector2(-90.0 + float(li) * 46.0, 20.0 + sin(float(li) * 2.1) * 24.0)
		draw_circle(lp, 7.0, Color(0.36, 0.56, 0.30))
		draw_line(lp, lp + Vector2(6, -2), Color(0.18, 0.32, 0.36), 2.0)
	if not frozen: draw_rect(Rect2(PA_POND.x - PA_POND_R.x * 0.6, PA_POND.y - 8.0, PA_POND_R.x * 1.2, 3), Color(1, 1, 1, 0.08 + 0.04 * sin(tms)))
	for rd in 6:
		Art.piece(self, "a13_reedL" if rd % 2 == 0 else "a13_reedS", PA_POND + Vector2(PA_POND_R.x * (0.55 + 0.08 * float(rd % 3)), -10.0 + float(rd) * 9.0), 0.7)
	# the show ring: a trodden oval and a ring of hurdles
	draw_colored_polygon(_oval(PA_RING, PA_RING_R), Color(0.62, 0.54, 0.36, 0.55))
	for hk in 14:
		var ha: float = float(hk) / 14.0 * TAU
		if absf(ha - PI * 0.5) < 0.3: continue   # the gap you walk in by
		Art.piece(self, "fp_post", PA_RING + Vector2(cos(ha) * PA_RING_R.x, sin(ha) * PA_RING_R.y + 8.0), 0.7)
	if G.show_today():
		# bunting between three poles, and a table for the ribbons
		var poles := [PA_RING + Vector2(-PA_RING_R.x - 10.0, -PA_RING_R.y - 10.0), PA_RING + Vector2(0, -PA_RING_R.y - 24.0), PA_RING + Vector2(PA_RING_R.x + 10.0, -PA_RING_R.y - 10.0)]
		for pi in 3: draw_line(poles[pi], poles[pi] + Vector2(0, -40), Color("6a4a26"), 3.0)
		for seg in 2:
			var a0: Vector2 = poles[seg] + Vector2(0, -38)
			var a1: Vector2 = poles[seg + 1] + Vector2(0, -38)
			for fl in 7:
				var q: float = (float(fl) + 0.5) / 7.0
				var fp := a0.lerp(a1, q) + Vector2(0, sin(q * PI) * 10.0)
				var cols := [Color("3a6ad0"), Color("d04a3a"), Color("f0f0e8")]
				draw_colored_polygon(PackedVector2Array([fp + Vector2(-5, 0), fp + Vector2(5, 0), fp + Vector2(0, 9)]), cols[fl % 3])
	# a few wildflowers in the grass
	for u in 40:
		var up := Vector2(270.0 + hash_f(u, 51) * 740.0, 230.0 + hash_f(u, 53) * 370.0)
		if ((up - PA_POND) / (PA_POND_R + Vector2(20, 20))).length() < 1.0: continue
		if ((up - PA_RING) / PA_RING_R).length() < 1.1: continue
		Art.piece(self, "cl_tuftg", up, 0.5 + hash_f(u, 55) * 0.4, Color(0.86, 0.96, 0.66))
		if hash_f(u, 57) < 0.4: draw_circle(up + Vector2(4, -10), 2.5, [Color("f0e070"), Color("e8a0c8"), Color("f8f8f0")][u % 3])

func _oval(c: Vector2, r: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 24:
		var a: float = float(k) / 24.0 * TAU
		out.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return out

# ---------------------------------------------------------------- The Old Quarry
func qy_face(i: int) -> Vector2:
	var row: int = 2 - i / 3     # the deep faces, where the gold and obsidian turn up, are at the back
	var col: int = i % 3
	return Vector2(360.0 + float(col) * 170.0 + float(row % 2) * 44.0, 310.0 + float(row) * 96.0)

func quarry_targets(list: Array) -> void:
	list.append({"id": "r:out", "pos": Vector2(640, 600), "r": 70.0, "label": "Back over the bridge to the pass"})
	var tier: int = int(G.s.tools[4])
	for i in G.QUARRY_N:
		var fp := qy_face(i)
		if not G.quarry_ready(i):
			list.append({"id": "q:face:%d" % i, "pos": fp, "r": 50.0, "label": "Rubble (picked clean today)"}); continue
		var qk: Dictionary = G.QUARRY_KINDS[G.quarry_kind(i)]
		var lbl := "Mine the %s" % String(qk.n)
		if int(qk.tier) > tier: lbl = "A %s  (needs a %s)" % [String(qk.n), String(G.TOOL_NAMES[4][int(qk.tier)]).to_lower()]
		list.append({"id": "q:face:%d" % i, "pos": fp, "r": 54.0, "label": lbl})
	var sl := "The seam glows in the rock"
	if G.flag_get("quarry_charges"):
		sl = "Set a charge in the seam  (%d charges)" % G.crops_of("quarry_charge") if G.seam_ready() else "The seam is spent for today"
	list.append({"id": "q:seam", "pos": QY_SEAM + Vector2(0, 40), "r": 70.0, "label": sl})
	var won: bool = G.flag_get("land_quarry")
	list.append({"id": "q:lair", "pos": QY_LAIR, "r": 84.0, "label": "Face the Quarry Colossus again" if won else "Something sleeps in the old workings"})

func quarry_interact(id: String) -> bool:
	if id.begins_with("q:face:"):
		var i: int = int(id.substr(7))
		var msg: String = G.quarry_mine(i, int(G.s.tools[4]), rng)
		toast(msg, 2.6)
		if not msg.begins_with("Your pick") and not msg.begins_with("Too tired") and not msg.begins_with("Picked"): Sfx.play("rock", -3.0)
		G.save(); return true
	match id:
		"q:seam":
			if not G.flag_get("quarry_charges"):
				say_lines([{"who": "", "text": "A seam of something bright runs through the back wall, warm to the touch. Your pick won't even mark it."},
					{"who": "", "text": "Brann's grandfather worked this. He'd know how to open it."}])
				return true
			var r: String = G.seam_blast(rng)
			toast(r, 4.0)
			if r.begins_with("BOOM"): Sfx.play("storm", -6.0); shake_mag = 8.0
			G.save(); return true
		"q:lair":
			var won: bool = G.flag_get("land_quarry")
			var its: Array = [{"label": "Wake it" if not won else "Wake it again", "id": "fight"}, {"label": "Leave it be", "id": "no"}]
			if vault_way(): its.insert(0, {"label": "Go through the old workings to the guild vault", "id": "vault"})
			open_menu("The Quarry Colossus" if won else "Something sleeps here", its, func(c):
				if c == "fight": call_deferred("quarry_fight")
				elif c == "vault": call_deferred("enter_room", "vault")
				return false)
			return true
	return false

# ---------------------------------------------------------------- Pip's guild vault (v0.50)
# room layout: the strongroom door in the middle of the back wall, the trial rack to the left
const VT_DOOR := Vector2(640, 300)
const VT_CHEST := Vector2(640, 392)
const VT_RACK := Vector2(352, 336)
const VT_WORK := Vector2(640, 470)

# the way through opens once the Colossus is down and Pip has asked you to look
func vault_way() -> bool:
	if not G.flag_get("land_quarry"): return false
	return St.status("vault") == "done" or (St.status("vault") == "active" and St.stage_i("vault") >= 1)

func vault_pieces() -> Array:
	var a: Array = [["pk_sacks", 950, 566, 1.9, true], ["pk_pots", 316, 570, 1.2, true], ["dp_pa37", VT_RACK.x, VT_RACK.y, 1.7, true]]
	if not G.vault_has("floor"):
		a.append(["dp_bones", 440, 440, 1.7, true]); a.append(["dp_bones", 830, 480, 1.5, true]); a.append(["dp_rub", 560, 540, 1.3, true])
	# the roof: broken stumps until it's shored, then sound columns
	for cx in [470.0, 810.0]:
		a.append(["dp_pa00" if G.vault_has("roof") else "dp_pil_b", cx, 376, 1.8 if G.vault_has("roof") else 1.2, true])
	if G.vault_has("door"): a.append(["a4_chest", VT_CHEST.x, VT_CHEST.y, 0.85, true])
	return a

func vault_targets(list: Array) -> void:
	list.append({"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Back through the workings to the quarry"})
	var w: Dictionary = G.vault_next()
	if not w.is_empty():
		var lbl := "%s  (%dg, %d stone%s)" % [String(w.n), int(w.gold), G.build_stone(int(w.stone)), ", winter price" if G.season() == 3 else ""]
		if not G.vault_restoring(): lbl = "The vault, as the guild left it"
		list.append({"id": "vt:work", "pos": VT_WORK, "r": 90.0, "label": lbl})
	if G.vault_has("door"):
		list.append({"id": "vt:chest", "pos": VT_CHEST + Vector2(0, 30), "r": 70.0, "label": "The guild strongroom (your storage, %d/%d slots)" % [G.chest_used(), G.chest_cap()]})
	if G.flag_get("vault_done"):
		list.append({"id": "vt:trial", "pos": VT_RACK + Vector2(0, 40), "r": 70.0,
			"label": ("Pip's trial: %s  (+%dg)" % [String(G.LANDS[G.trial_land()].boss), G.TRIAL_GOLD]) if G.trial_ready() else "Pip's trial (done this week)"})

func vault_interact(id: String) -> bool:
	match id:
		"vt:work":
			if not G.vault_restoring():
				say_lines([{"who": "", "text": "Dust, fallen roof and a door off its hinges. Whatever the guild kept here, it's been a long time."}])
				return true
			var w: Dictionary = G.vault_next()
			open_menu(String(w.n), [{"label": "Pay %dg and %d stone" % [int(w.gold), G.build_stone(int(w.stone))], "id": "go"}, {"label": "Not yet", "id": "no"}], func(c):
				if c == "go":
					toast(G.vault_build(), 3.5); Sfx.play("rock", -4.0); G.save()
				return false)
			return true
		"vt:chest": chest_menu(); return true
		"vt:trial":
			if not G.trial_ready(): toast("You've had this week's trial. Pip sets a new one each week.", 2.5); return true
			var L: Dictionary = G.LANDS[G.trial_land()]
			open_menu("Pip's trial: %s" % String(L.boss), [{"label": "Fight it (win: +%dg)" % G.TRIAL_GOLD, "id": "go"}, {"label": "Not this week", "id": "no"}], func(c):
				if c == "go": call_deferred("vault_trial")
				return false)
			return true
	return false

func vault_trial() -> void:
	room = "quarry"; P.pos = QY_LAIR + Vector2(0, 70); P.face = Vector2.UP; room_out = door_out("quarry")
	go_fight("land", G.trial_land())
	G.fight["trial"] = true

func draw_vault_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("0a0908"))
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 4.0 + 7.0, float(ty) / 4.0 + 19.0) * 0.7 + vnoise(float(tx) / 1.5, float(ty) / 1.5) * 0.3
			var lo := Color(0.30, 0.28, 0.30) if ty < 5 else Color(0.40, 0.37, 0.36)
			var hi := Color(0.50, 0.46, 0.46) if ty < 5 else Color(0.70, 0.64, 0.60)
			if ty >= 5 and not G.vault_has("floor"): hi = hi.lerp(Color(0.52, 0.44, 0.34), 0.5)   # earth and grit before the floor's relaid
			_tile_tint("ci_sbrick" if hash_f(tx, ty * 7) < 0.6 else "ci_sbrick2", at, lo.lerp(hi, dk))
	# the back wall's foot and a line of shadow under it
	draw_rect(Rect2(256, 296, 768, 6), Color(0.10, 0.09, 0.09))
	for cx in [300.0, 980.0]: Art.piece(self, "dp_pa00", Vector2(cx, 300), 2.0)
	# the strongroom door, shut until it's rehung
	Art.piece(self, "dp_pa15" if G.vault_has("door") else "dp_pa10", VT_DOOR, 2.0)
	Art.piece(self, "dp_pa51", Vector2(860, 300), 1.3)   # the guild's old trophy
	# lamplight: the roof work brings the hanging lamps back
	var lamps: Array = [Vector2(470, 250), Vector2(810, 250)] if G.vault_has("roof") else [Vector2(640, 520)]
	for lp in lamps:
		var fl: float = 0.85 + 0.15 * sin(tms * 7.0 + lp.x)
		for gr in 4: draw_circle(lp, 150.0 - float(gr) * 32.0, Color(1.0, 0.72, 0.36, 0.035 * fl))
		if G.vault_has("roof"): Art.piece(self, "dp_pa56", lp + Vector2(0, 30), 1.1)
	if not G.vault_has("roof"):
		# daylight through the broken roof
		draw_colored_polygon(PackedVector2Array([Vector2(600, 140), Vector2(700, 140), Vector2(760, 600), Vector2(560, 600)]), Color(0.9, 0.86, 0.7, 0.06))

# ---------------------------------------------------------------- Fenn's observatory (v0.52)
const OB_SCOPE := Vector2(640, 372)
const OB_CHART := Vector2(392, 262)
var night_tex: Texture2D = null

func obs_targets(list: Array) -> void:
	list.append({"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Out onto the hill"})
	var c: Dictionary = G.constellation_now()
	var lbl := "Look through the great telescope (%s tonight)" % String(c.n) if G.night_now() else "The great telescope (come back after dark)"
	list.append({"id": "ob:scope", "pos": OB_SCOPE + Vector2(0, 40), "r": 80.0, "label": lbl})
	list.append({"id": "ob:chart", "pos": OB_CHART + Vector2(0, 80), "r": 70.0, "label": "Fenn's star charts (%d/%d)" % [G.stars_seen(), G.CONSTELLATIONS.size()]})

func obs_interact(id: String) -> bool:
	match id:
		"ob:scope":
			if not G.night_now():
				toast("The shutter's closed in daylight. Come back after 8pm.", 2.5); return true
			star_new = G.stargaze()
			star_t = 0.0
			G.save()
			panel_kind = "stars"; mode = "panel"
			return true
		"ob:chart":
			var lines: Array = []
			for c in G.CONSTELLATIONS:
				var seen: bool = G.s.get("stars", {}).has(String(c.id))
				lines.append({"who": "", "text": ("%s (%s): %s" % [String(c.n), String(G.SEASONS[int(c.se)]), String(c.text)]) if seen else "A blank space on the chart, marked %s in Fenn's hand." % String(G.SEASONS[int(c.se)]).to_lower()})
			say_lines(lines)
			return true
	return false

var star_new := false
var star_t := 0.0
func sky_tex() -> Texture2D:
	if night_tex == null: night_tex = Art.tex("night_sky.png")
	return night_tex

func draw_obs_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("0b0d14"))
	# the floor, then the dome's curved wall with the shutter slit in the middle
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			if ty < 5: _tile_tint("ci_sbrick" if (tx + ty) % 3 else "ci_sbrick2", at, Color(0.46, 0.46, 0.56))
			else: _tile_tint("ci_parq" if (tx + ty) % 2 else "ci_parq2", at, Color(0.92, 0.88, 0.82))
	var slit := Rect2(512, 140, 256, 156)
	if G.night_now():
		var t := sky_tex()
		if t != null: draw_texture_rect_region(t, slit, Rect2(240, 0, 128, 78))
		for k in 6:
			var sp := slit.position + Vector2(20.0 + float(k) * 40.0, 18.0 + 30.0 * hash_f(k, 7))
			draw_circle(sp, 1.5 + 0.8 * sin(tms * 2.0 + float(k)), Color(1, 1, 1, 0.8))
	else:
		draw_rect(slit, Color(0.62, 0.64, 0.68))
		for k in 6: draw_rect(Rect2(slit.position.x, slit.position.y + 8.0 + float(k) * 25.0, slit.size.x, 3), Color(0.48, 0.5, 0.55))
	draw_rect(Rect2(slit.position.x - 6.0, slit.position.y, 6, slit.size.y), Color(0.78, 0.8, 0.84))
	draw_rect(Rect2(slit.end.x, slit.position.y, 6, slit.size.y), Color(0.78, 0.8, 0.84))
	draw_rect(Rect2(256, 296, 768, 6), Color(0.1, 0.1, 0.14))
	Art.piece(self, "ob_chart", OB_CHART + Vector2(0, 40), 0.9)
	# moonlight down the middle at night, lamp warmth by day
	if G.night_now(): draw_colored_polygon(PackedVector2Array([Vector2(512, 300), Vector2(768, 300), Vector2(820, 600), Vector2(460, 600)]), Color(0.6, 0.7, 1.0, 0.07))
	else: draw_circle(Vector2(920, 420), 180, Color(1.0, 0.8, 0.5, 0.05))

func vx_draw_panel(o: Vector2, f: Font) -> void:
	if panel_kind != "stars": return
	star_t += get_process_delta_time()
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var t := sky_tex()
	draw_rect(Rect2(o, Vector2(1280, 720)), Color("0d1b33"))
	if t != null: draw_texture_rect(t, Rect2(o + Vector2(0, -12), Vector2(1288, 642)), false)
	# the eyepiece: everything outside a soft circle falls away
	var c: Dictionary = G.constellation_now()
	var k: float = clampf(star_t / 1.6, 0.0, 1.0)
	for li in c.lines:
		var a: Vector2 = o + Vector2(c.pts[li[0]]); var b: Vector2 = o + Vector2(c.pts[li[1]])
		draw_line(a, a.lerp(b, k), Color(0.6, 0.85, 1.0, 0.55), 2.0)
	for pi in c.pts.size():
		var p: Vector2 = o + Vector2(c.pts[pi])
		var tw: float = 0.75 + 0.25 * sin(tms * 3.0 + float(pi) * 1.7)
		draw_circle(p, 7.0, Color(0.7, 0.85, 1.0, 0.18 * tw))
		draw_circle(p, 3.0, Color(1, 1, 1, tw))
	Art.panel(self, Rect2(o + Vector2(290, 560), Vector2(700, 120)))
	hs(f, o, Vector2(290, 600), String(c.n) + ("   (new to Fenn's catalogue)" if star_new else ""), 24, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 700.0)
	hs(f, o, Vector2(310, 634), String(c.text), 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 660.0)
	hs(f, o, Vector2(0, 708), "Press any button to look away", 13, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1280.0)

func quarry_fight() -> void:
	go_fight("land", 4)

func draw_quarry_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("12100c"))
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 4.0 + 31.0, float(ty) / 4.0 + 13.0) * 0.7 + vnoise(float(tx) / 1.5, float(ty) / 1.5) * 0.3
			_tile_tint("ci_stone" if hash_f(tx, ty * 3) < 0.7 else "ci_stone2", at, QY_LO.lerp(QY_HI, dk))
	# the cut face at the back: stepped benches of stone, each a shade darker
	for b in 4:
		var by: float = 140.0 + float(b) * 30.0
		draw_rect(Rect2(256, by, 768, 32), Color(0.36, 0.32, 0.28).lerp(Color(0.52, 0.47, 0.40), float(b) / 3.0))
		draw_rect(Rect2(256, by + 28.0, 768, 4), Color(0.22, 0.19, 0.16))
		for cx in 16:
			if hash_f(cx, b + 40) < 0.5: draw_line(Vector2(260.0 + float(cx) * 48.0 + hash_f(cx, b) * 20.0, by + 4.0), Vector2(262.0 + float(cx) * 48.0 + hash_f(cx, b) * 20.0, by + 26.0), Color(0.22, 0.19, 0.16, 0.6), 2.0)
	# the seam: a vein of light in the back wall, brighter when it's ready to blast
	var live: bool = G.seam_ready() or not G.flag_get("quarry_charges")
	var glow: float = (0.55 + 0.35 * sin(tms * 2.2)) if live else 0.15
	var vein := PackedVector2Array([QY_SEAM + Vector2(-70, -80), QY_SEAM + Vector2(-38, -54), QY_SEAM + Vector2(-46, -30), QY_SEAM + Vector2(-8, -12), QY_SEAM + Vector2(12, 8), QY_SEAM + Vector2(40, 2), QY_SEAM + Vector2(70, 14)])
	draw_polyline(vein, Color(1.0, 0.74, 0.30, glow * 0.4), 14.0)
	draw_polyline(vein, Color(1.0, 0.86, 0.46, glow), 5.0)
	draw_polyline(vein, Color(1.0, 0.98, 0.84, glow), 2.0)
	# the old workings where the Colossus sleeps: a black adit with a cart and some timbers
	Art.piece(self, "cl_adit", QY_LAIR + Vector2(0, -6), 1.15, Color(0.82, 0.76, 0.70))
	if not G.flag_get("land_quarry"):
		for ei in 2:
			draw_circle(QY_LAIR + Vector2(-12.0 + float(ei) * 24.0, -62.0), 3.0, Color(1.0, 0.58, 0.24, 0.5 + 0.4 * sin(tms * 1.3)))
	Art.piece(self, "dp_cm_cartA", QY_LAIR + Vector2(-84, 30), 1.0)
	Art.piece(self, "pk_sacks", Vector2(300, 600), 1.2)
	Art.piece(self, "pk_pots", Vector2(1000, 590), 0.8)
	# loose stone underfoot
	for u in 50:
		var up := Vector2(270.0 + hash_f(u, 61) * 740.0, 280.0 + hash_f(u, 63) * 320.0)
		draw_rect(Rect2(up, Vector2(3 + hash_f(u, 65) * 4.0, 2 + hash_f(u, 67) * 3.0)), Color(0.36, 0.32, 0.27, 0.8))
	# Brann's new bridge, at the way you came in
	for pl in 7:
		draw_rect(Rect2(604, 572.0 + float(pl) * 7.0, 72, 5), Color("8a6a40"))
	draw_line(Vector2(602, 570), Vector2(602, 620), Color("5a4226"), 3.0)
	draw_line(Vector2(678, 570), Vector2(678, 620), Color("5a4226"), 3.0)

# ---------------------------------------------------------------- The Old Seed House
func room_pieces(r: String) -> Array:
	if r == "vault": return vault_pieces()
	if r == "observatory": return [["ob_telebig", OB_SCOPE.x, OB_SCOPE.y, 2.4, true], ["cr_shelfL", 920, 312, 1.6, true], ["cr_shelfS", 1000, 306, 1.6, true]]
	if r != "seedhouse": return super(r)
	return [
		["cr_shelfL", 340, 270, 1.6, true], ["cr_shelfS", 440, 262, 1.6, true],
		["cr_shelfL", 940, 270, 1.6, true], ["fu_shelf_bk", 840, 262, 2.0, true],
		["fu_desk_l", SH_DESK.x, SH_DESK.y, 2.2, true], ["fu_lamp1", SH_DESK.x + 76.0, SH_DESK.y - 6.0, 1.6, false],
		["fu_potsh", 330, 470, 1.6, true], ["pk_sacks", 960, 470, 1.0, true],
		["fu_books1", 760, 520, 1.4, false]]

func seedhouse_targets(list: Array) -> void:
	list.append({"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step outside"})
	list.append({"id": "sh:ledger", "pos": SH_DESK + Vector2(0, 44), "r": 80.0, "label": "Hesper's ledger  (%d/%d crops)" % [G.seedbank().size(), G.CROPS.size()]})
	list.append({"id": "sh:jars", "pos": SH_JARS + Vector2(0, 36), "r": 80.0, "label": "The seed jars"})
	list.append({"id": "sh:notes", "pos": SH_NOTES + Vector2(0, 36), "r": 80.0, "label": "Hesper's notebooks"})

func seedhouse_interact(id: String) -> bool:
	match id:
		"sh:ledger": ledger_menu(); return true
		"sh:jars":
			var hs2: Array = []
			for c in G.CROP_ORDER:
				if G.heir(c): hs2.append(String(c).capitalize())
			say_lines([{"who": "", "text": "Rows of stoppered jars, each with a label in a small careful hand."},
				{"who": "", "text": ("Heirloom strains so far: %s." % ", ".join(hs2)) if not hs2.is_empty() else "Most of them are empty. Hesper's ledger says what goes in them."}])
			return true
		"sh:notes":
			var tips: Array = ["\"Keep back the best of every crop, and the next year's will be kinder to you.\"",
				"\"Spring sorts the patient from the hasty. Summer sorts the watered from the dry.\"",
				"\"An heirloom strain will now and then give you one more than you planted for, and finer more often.\"",
				"\"The ledger wants one of each. Quality doesn't matter. Honesty does.\""]
			say_lines([{"who": "", "text": "Hesper's notebooks, damp at the corners."}, {"who": "Hesper's hand", "text": tips[int(G.s.day) % tips.size()]}])
			return true
	return false

func ledger_items() -> Array:
	var its: Array = []
	for c in G.CROP_ORDER:
		if G.heir(c): continue
		var have: int = G.crops_of(c)
		its.append({"label": ("Lay in %s  (have %d)" % [String(c).capitalize(), have]) if have > 0 else "%s  (none in your bag)" % String(c).capitalize(), "id": c if have > 0 else "__none"})
	if its.is_empty(): its.append({"label": "Every page is full.", "id": "__none"})
	return its

func ledger_menu() -> void:
	paged_menu("Hesper's ledger  (%d/%d)" % [G.seedbank().size(), G.CROPS.size()], ledger_items, func(c):
		if c == "__none": return
		var msg: String = G.ledger_donate(String(c))
		toast(msg, 4.0)
		Sfx.play("coin", -6.0)
		G.save())

func draw_seedhouse_back() -> void:
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			if ty < 4:
				Art.piece_tl(self, "ci_wt%d" % ty, at, Vector2(32, 32))
			else:
				var fk2: float = vnoise(float(tx) / 5.0 + 12.0, float(ty) / 5.0 + 4.0)
				_tile_tint("ci_parq", at, FLOOR_LO.lerp(FLOOR_HI, fk2) * Color(0.94, 0.90, 0.84))
	# bunches of drying seed heads hung from the beam
	for bx in 9:
		var hp := Vector2(330.0 + float(bx) * 76.0, 150.0)
		draw_line(hp, hp + Vector2(0, 26), Color("6a4a26"), 1.5)
		for k in 4:
			draw_circle(hp + Vector2(-5.0 + float(k) * 3.5, 30.0 + float(k % 2) * 5.0), 3.0, [Color("c8a040"), Color("a87838"), Color("d8c070")][(bx + k) % 3])
	# dust in the light from the door
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for m in 18:
		var mp := Vector2(560.0 + hash_f(m, 3) * 160.0, 300.0 + fmod(hash_f(m, 7) * 260.0 + tms * 6.0, 260.0))
		draw_circle(mp, 1.2, Color(1.0, 0.94, 0.74, 0.35))
	# jars on the shelves, filled as the ledger fills
	var nfill: int = G.seedbank().size()
	for j in 13:
		var shelf: int = j / 7
		var jp := Vector2(316.0 + float(j % 7) * 18.0 + (0.0 if shelf == 0 else 600.0), 214.0)
		draw_rect(Rect2(jp, Vector2(12, 16)), Color(0.80, 0.86, 0.84, 0.55))
		if j < nfill: draw_rect(Rect2(jp + Vector2(1, 6), Vector2(10, 9)), [Color("c8a040"), Color("8a6a30"), Color("6a8a40")][j % 3])
		draw_rect(Rect2(jp + Vector2(2, -3), Vector2(8, 3)), Color("6a4a26"))

# ---------------------------------------------------------------- the journal tab
# Three sections, turned with LT / RT: Stories (every storyline, a page of seven at a time), Books (the
# villagers' collection books on the paged grid) and Valley (what's on around the valley this season).
const JS_PER := 7
var js_sel := 0      # selected storyline in Stories
var jb_sel := 0      # selected cell in Books

func journal_story_rows() -> Array:
	var j: Dictionary = St.journal()
	var out: Array = []
	for e in j.active: out.append({"n": String(e.n), "state": "Under way", "sub": String(e.step), "t": String(e.t), "sys": String(e.sys)})
	for e2 in j.ready:
		var lk: bool = bool(e2.get("locked", false))
		out.append({"n": String(e2.n), "state": "Locked" if lk else "Waiting for you", "sub": "", "t": String(e2.t), "sys": String(e2.sys), "dim": lk})
	for e3 in j.done: out.append({"n": String(e3.n), "state": "Finished", "sub": "", "t": String(e3.t), "sys": String(e3.sys)})
	return out

# the books, each starting on a fresh page; blank "pad" cells fill out a book's last page
func journal_book_cells() -> Array:
	var books: Array = []
	var ledger: Array = []
	var open: bool = G.ledger_open()
	for c in G.CROP_ORDER:
		var got: bool = G.heir(c)
		ledger.append({"n": String(c).capitalize() if (open or got) else "???", "c": -1, "icon": "f_i_" + String(c) if Art.atlas.has("f_i_" + String(c)) else "", "dim": not got,
			"lines": ["Laid in the ledger. It grows as an heirloom strain: now and then a spare crop, and finer more often." if got else ("Not laid in yet. Bring one to the Old Seed House." if open else "The Old Seed House is locked. Marta might know why.")]})
	books.append({"head": "Hesper's ledger  (%d/%d)" % [G.seedbank().size(), G.CROPS.size()], "cells": ledger})
	var cat: Array = []
	for k in G.RELIC_ORDER:
		var has: bool = G.museum().has(k)
		cat.append({"n": G.item_name(k) if has else "???", "c": -1, "icon": String(G.RELIC_ICON.get(k, "")), "dim": not has,
			"lines": ["On show in Fenn's museum." if has else "Not found yet. Crack geodes at Brann's, or dig where your companion sniffs."]})
	var nrel := 0
	for k2 in G.RELIC_ORDER: if G.museum().has(k2): nrel += 1
	# the valley's buried secrets: the farm's and village's, then the wild rooms'
	for osx in G.OSECRETS:
		var fo: bool = G.osecret_found(String(osx.id))
		cat.append({"n": String(osx.n).capitalize() if fo else "???", "c": -1, "icon": "tf_mound", "dim": not fo,
			"lines": [String(osx.text) if fo else "Buried somewhere: %s." % String(osx.get("where", "out in the valley"))]})
	for wr in G.SECRETS:
		for wsx in G.SECRETS[wr]:
			var fw: bool = G.secret_found(String(wsx.id))
			cat.append({"n": String(wsx.n).capitalize() if fw else "???", "c": -1, "icon": "tf_mound", "dim": not fw,
				"lines": [String(wsx.text) if fw else "Buried somewhere in %s." % String(G.WILDS.get(wr, {}).get("n", "the wilds"))]})
	for cst in G.CONSTELLATIONS:
		var fs2: bool = G.s.get("stars", {}).has(String(cst.id))
		cat.append({"n": String(cst.n) if fs2 else "???", "c": -1, "icon": "st_" + String(cst.id), "dim": not fs2,
			"lines": [String(cst.text) if fs2 else "A %s constellation, seen from Fenn's observatory after dark." % String(G.SEASONS[int(cst.se)]).to_lower()]})
	books.append({"head": "Fenn's catalogue  (%d/%d)" % [nrel + G.secrets_found() + G.stars_seen(), G.RELIC_ORDER.size() + G.secrets_total() + G.CONSTELLATIONS.size()], "cells": cat})
	# Bree's stud book: one of every kind raised to devoted, and a blue ribbon
	var studc: Array = []
	for ak in G.ANIMALS:
		var raised: bool = G.stud().has(String(ak))
		studc.append({"n": String(ak).capitalize() if raised else "???", "c": -1, "animal": String(G.ANIMALS[ak].sheet), "asc": float(G.ANIMALS[ak].sc), "dim": not raised,
			"lines": ["Raised to devoted (iridium produce)." if raised else "Raise one to devoted: love 32. Grazing, petting and Wick's rounds all help."]})
	studc.append({"n": "Blue ribbon" if G.stud_blue() else "???", "c": -1, "icon": "", "dim": not G.stud_blue(),
		"lines": ["Best in show at the Thistledown Show." if G.stud_blue() else "Win the blue ribbon at the Thistledown Show (day %d, spring to autumn)." % G.SHOW_DAY]})
	books.append({"head": "Bree's stud book  (%d/%d)" % [G.stud_count(), G.stud_total()], "cells": studc})
	# Tolly's catch log: every species, how many and your biggest
	var logc: Array = []
	for fk in G.LOG_ORDER:
		var cr: Dictionary = G.catch_rec(String(fk))
		var cgot: bool = not cr.is_empty()
		var leg: bool = G.is_leg(String(fk))
		var hint := "Not caught yet."
		if leg: hint = "A legend. %s has heard of it." % String(G.NPCS[String(St.STORIES[String(G.LEGENDS[fk].story)].who)].n)
		elif bool(G.FISH[fk].get("tide", false)): hint = "Not caught yet. Only in the still pool of the sea cave, past Tidal Cove." if fk == "crescentfin" else "Not caught yet. The tarn on Highland Ridge%s." % (", mostly when it's snowing" if fk == "skyfin" else "") if G.OWN_FISH.ridge.has(fk) else "Not caught yet. Sunken Hollow%s." % (", after dark" if fk in G.NIGHT_FISH else "") if G.OWN_FISH.hollow.has(fk) else "Not caught yet. Tidal Cove's rock pools, at low water."
		elif bool(G.FISH[fk].get("pot", false)): hint = "Not caught yet. Crab pots only."
		elif G.FISH[fk].has("se"):
			var sn: Array = []
			for si in G.FISH[fk].se: sn.append(String(G.SEASONS[int(si)]).to_lower())
			hint = "Not caught yet. In season: %s." % ", ".join(sn)
		logc.append({"n": G.item_name(String(fk)) if cgot else "???", "c": int(cr.get("n", 0)) if cgot else -1, "icon": "f_i_" + String(fk), "dim": not cgot,
			"lines": (["Caught %d. Biggest: %dcm." % [int(cr.n), int(cr.best)], ("Sells for %dg.%s" % [G.item_sell(String(fk)), "   A pale one, too." if G.s.get("pale", {}).has(String(fk)) else ""]) if not leg else ("Mounted at home." if G.flag_get("trophy_" + String(fk)) else "")] if cgot else [hint])})
	books.append({"head": "Tolly's catch log  (%d/%d)" % [G.fish_caught(), G.FISH.size()], "cells": logc})
	var herb: Array = []
	for st in G.HERB_SETS:
		for it in st.items:
			var got: bool = G.herbarium().has(it)
			var ic: String = String(G.FORAGE[it].get("icon", "")) if G.FORAGE.has(it) else ""
			herb.append({"n": G.item_name(it), "c": -1, "icon": ic, "dim": not got,
				"lines": ["%s page." % String(st.n), "Pressed in Wren's herbarium." if got else "Not pressed yet. Bring one to Wren.", "Finishing the page: %s." % String(st.d)]})
	books.append({"head": "Wren's herbarium  (%d/%d)" % [G.herb_count(), G.herb_total()], "cells": herb})
	var out: Array = []
	for b in books:
		for c2 in b.cells:
			var cc: Dictionary = c2
			cc["book"] = b.head
			out.append(cc)
		while out.size() % PG_PER != 0: out.append({"pad": true, "n": "", "book": b.head})
	return out

func vx_journal_input(dir: String) -> bool:
	match journal_sub:
		"stories":
			var n: int = journal_story_rows().size()
			if dir == "down": js_sel = mini(js_sel + 1, maxi(0, n - 1)); return true
			if dir == "up": js_sel = maxi(js_sel - 1, 0); return true
			if dir == "right": js_sel = mini(js_sel + JS_PER, maxi(0, n - 1)); return true
			if dir == "left": js_sel = maxi(js_sel - JS_PER, 0); return true
		"books":
			var cells := journal_book_cells()
			if dir != "": jb_sel = pg_settle(cells, pg_step(jb_sel, cells.size(), dir)); return true
	return false   # A on a section with nothing to pick closes the panel, as on the other tabs

func vx_draw_journal(o: Vector2, f: Font) -> void:
	var r := Rect2(o + Vector2(190, 90), Vector2(900, 540))
	Art.panel(self, r, 0.97)
	# the section strip
	for k in JOURNAL_SUBS.size():
		var sk: String = JOURNAL_SUBS[k]
		var tr := Rect2(o + Vector2(214.0 + float(k) * 150.0, 106), Vector2(140, 32))
		Art.button(self, tr, sk == journal_sub)
		draw_string(f, tr.position + Vector2(0, 22), JOURNAL_SUB_N[sk], HORIZONTAL_ALIGNMENT_CENTER, 140, 15, Art.UI_BRASS_INK if sk == journal_sub else Art.UI_INK)
	hs(f, o, Vector2(674, 128), "LT / RT: next section", 14, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 392.0)
	match journal_sub:
		"stories": draw_journal_stories(o, f)
		"books":
			var cells := journal_book_cells()
			jb_sel = pg_settle(cells, jb_sel)
			pg_draw(o, f, cells, jb_sel, Vector2(214, 156), String(cells[jb_sel].get("book", "")))
		"valley": draw_journal_valley(o, f)

func draw_journal_stories(o: Vector2, f: Font) -> void:
	var rows := journal_story_rows()
	if rows.is_empty():
		hs(f, o, Vector2(190, 320), "No storylines yet. Get to know the villagers.", 18, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
		return
	js_sel = clampi(js_sel, 0, rows.size() - 1)
	var p: int = js_sel / JS_PER
	for l in JS_PER:
		var i: int = p * JS_PER + l
		if i >= rows.size(): break
		var e: Dictionary = rows[i]
		var rr := Rect2(o + Vector2(214, 156.0 + float(l) * 52.0), Vector2(420, 46))
		Art.button(self, rr, i == js_sel)
		var ink: Color = Art.UI_BRASS_INK if i == js_sel else (Art.UI_MUTED if bool(e.get("dim", false)) else Art.UI_INK)
		draw_string(f, rr.position + Vector2(14, 20), String(e.n), HORIZONTAL_ALIGNMENT_LEFT, 260, 15, ink)
		var sub_ink: Color = Art.UI_BRASS_INK if i == js_sel else (Art.UI_BRASS if e.state == "Under way" else Art.UI_MUTED)
		draw_string(f, rr.position + Vector2(14, 39), String(e.state), HORIZONTAL_ALIGNMENT_LEFT, 260, 14, sub_ink)
		draw_string(f, rr.position + Vector2(260, 39), String(e.sys), HORIZONTAL_ALIGNMENT_RIGHT, 146, 14, Art.UI_BRASS_INK if i == js_sel else Art.UI_MUTED)
	# the selected storyline, in full
	var sel: Dictionary = rows[js_sel]
	var dr := Rect2(o + Vector2(650, 156), Vector2(416, 360))
	draw_rect(dr, Color(0, 0, 0, 0.18)); draw_rect(dr, Art.UI_LINE, false, 1.5)
	draw_multiline_string(f, dr.position + Vector2(16, 32), String(sel.n), HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 32.0, 18, 2, Art.UI_BRASS)
	var sub: String = String(sel.state) + (("   ·   " + String(sel.sub)) if String(sel.sub) != "" else "")
	draw_string(f, dr.position + Vector2(16, 64), sub, HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 32.0, 14, Art.UI_MUTED)
	draw_multiline_string(f, dr.position + Vector2(16, 98), String(sel.t), HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 32.0, 15, 10, Art.UI_INK)
	var pages: int = maxi(1, (rows.size() + JS_PER - 1) / JS_PER)
	hs(f, o, Vector2(214, 544), "Page %d of %d%s" % [p + 1, pages, "     Up / down to choose, left / right for a page" if pages > 1 else "     Up / down to choose"], 14, Art.UI_MUTED)

func draw_journal_valley(o: Vector2, f: Font) -> void:
	# the Valley Record: one percentage and where it comes from
	var pct: float = G.valley_pct()
	hs(f, o, Vector2(214, 172), "Valley Record", 18, Art.UI_BRASS)
	hs(f, o, Vector2(214, 172), "%d%%" % int(floor(pct)), 24, Art.UI_BRASS_INK if pct >= 99.95 else Art.UI_INK, HORIZONTAL_ALIGNMENT_RIGHT, 380.0)
	draw_rect(Rect2(o + Vector2(214, 182), Vector2(380, 10)), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(o + Vector2(214, 182), Vector2(380.0 * pct / 100.0, 10)), Art.UI_BRASS)
	var py: float = 216.0
	for part in G.valley_parts():
		var fr: float = clampf(float(part.have) / float(maxi(1, int(part.of))), 0.0, 1.0)
		hs(f, o, Vector2(214, py), String(part.n), 14, Art.UI_INK)
		hs(f, o, Vector2(214, py), "%d / %d" % [int(part.have), int(part.of)], 14, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 300.0)
		draw_rect(Rect2(o + Vector2(524, py - 10), Vector2(70, 8)), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(o + Vector2(524, py - 10), Vector2(70.0 * fr, 8)), Art.UI_BRASS if fr >= 1.0 else Art.UI_LINE)
		py += 26.0
	if G.flag_get("valley_record_done"):
		draw_multiline_string(f, o + Vector2(214, py + 10), "Complete. Now: ribbons every season, the biggest catch of every fish, and the deepest floor of the Descent.", HORIZONTAL_ALIGNMENT_LEFT, 380, 14, 3, Art.UI_BRASS)
	var lines: Array = []
	if G.season() == 3: lines.append("Thistledown Show: back in spring.")
	elif G.show_today(): lines.append("Thistledown Show: TODAY, at the pasture." if not G.show_entered() else "Thistledown Show: you've shown this season.")
	elif G.day_of_season() < G.SHOW_DAY: lines.append("Thistledown Show: day %d (in %d days)." % [G.SHOW_DAY, G.SHOW_DAY - G.day_of_season()])
	else: lines.append("Thistledown Show: next season, day %d." % G.SHOW_DAY)
	var shows: Dictionary = G.s.get("shows", {})
	var ribs := [0, 0, 0]
	for sk in shows: ribs[clampi(int(shows[sk]), 0, 2)] += 1
	if not shows.is_empty(): lines.append("Ribbons won: %d blue, %d red, %d white." % ribs)
	if G.ledger_open(): lines.append("Hesper's ledger: %d of %d crops laid in." % [G.seedbank().size(), G.CROPS.size()])
	if not G.s.herd.is_empty(): lines.append("The herd: out at grass today." if G.grazing_today() else "The herd: at home. Turn them out at the pasture gate before 2pm.")
	if G.quarry_open(): lines.append("The quarry: %d of %d faces still standing today." % [_faces_left(), G.QUARRY_N])
	if G.flag_get("quarry_charges"): lines.append("The seam: %s.   Charges: %d." % ["glowing" if G.seam_ready() else "spent for today", G.crops_of("quarry_charge")])
	if G.stall_open():
		var wn2: Array = []
		for it in G.stall_wants(): wn2.append(G.item_name(it).to_lower())
		lines.append("The market stall: %s is minding it today and wants %s." % [String(G.NPCS[G.stall_keeper()].n).split(" ")[0], ", ".join(wn2)])
	else: lines.append("The market stall: open 8am to 5pm, minded by a different villager each day.")
	if gather_line() != "": lines.append(gather_line())
	var ev: Dictionary = G.EVENTS[G.season()]
	if G.day_of_season() <= G.EV_DAY and not G.ev_done() and (String(ev.room) == "" or (G.ridge_open() if String(ev.room) == "ridge" else G.hollow_open())): lines.append("%s: %s, %s." % [ev.n, "TODAY" if G.day_of_season() == G.EV_DAY else "day %d" % G.EV_DAY, ev.where])
	var wl: Array = G.WORK_ORDER.filter(func(w): return G.work_begun(w) and not G.work_done(w)).map(func(w): return G.WORKS[w].n)
	if not wl.is_empty(): lines.append("On the works board: %s." % ", ".join(PackedStringArray(wl)))
	lines.append("Lamp hooks: %d of %d.   Pale ones: %d kinds." % [G.hooks_lit(), G.HOOK_N, G.s.get("pale", {}).size()])
	lines.append("Secrets turned over: %d of %d." % [G.secrets_found(), G.secrets_total()])
	# the season's happenings, in the right-hand column
	hs(f, o, Vector2(630, 172), "This season", 18, Art.UI_BRASS)
	var y: float = 206.0
	for ln in lines:
		draw_circle(o + Vector2(636, y - 5), 3.5, Art.UI_BRASS)
		draw_multiline_string(f, o + Vector2(648, y), String(ln), HORIZONTAL_ALIGNMENT_LEFT, 418.0, 14, 3, Art.UI_INK)
		y += 18.0 * float(mini(3, 1 + int(f.get_string_size(String(ln), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 418.0))) + 10.0

func gather_line() -> String: return ""      # world_folk.gd

func _faces_left() -> int:
	var n := 0
	for i in G.QUARRY_N:
		if G.quarry_ready(i): n += 1
	return n

# ---------------------------------------------------------------- scenes (v0.46): playing what Sc says is due
var scene_cast: Array = []      # [[npc, pos]] drawn in the room while a scene plays
var scene_hour := -1

func vx_scene_enter(r: String) -> void:
	if shot != "" and not shot.begins_with("sc_"): return
	scene_play(Sc.due("enter", r))

# the first quiet moment of a morning plays what's due (births, Wick's rounds), one scene at a time;
# then, as each hour turns, anything hour-triggered
func vx_tick(_dt: float) -> void:
	if mode != "play" or test_mode or soak: return
	if shot != "" and not shot.begins_with("sc_"): return   # screenshots stay as posed
	var d: Dictionary = Sc.due("morning", room)
	if d.is_empty() and int(G.s.time) != scene_hour:
		scene_hour = int(G.s.time)
		d = Sc.due("hour", room)
	if not d.is_empty(): scene_play(d); return
	sight_tick()

func scene_play(d: Dictionary) -> void:
	if d.is_empty(): return
	scene_cast = (d.get("cast", []) as Array).duplicate()
	var lines: Array = []
	for ln in d.lines: lines.append({"who": String(ln[0]), "text": String(ln[1])})
	var got: Array = Sc.apply(d)
	sync_herd()
	if not got.is_empty(): lines.append({"who": "", "text": "(%s)" % ", ".join(got)})
	say_lines(lines, func():
		scene_cast = []
		if d.has("names"): call_deferred("birth_name_menu", d.names, String(d.get("young", "young one"))))

func birth_name_menu(names: Array, young: String) -> void:
	var its: Array = []
	for nm in names: its.append({"label": String(nm), "id": String(nm)})
	open_menu("Name the %s" % young, its, func(c):
		Sc.name_newest(String(c))
		apos.clear(); sync_herd()
		toast("Welcome to the farm, %s." % String(c), 2.5)
		G.save()
		return false)

# ---------------------------------------------------------------- the daily stall (v0.47)
# the keeper minds the stall in opening hours, so they aren't also wandering the village
func vx_npc_away(id: String) -> bool:
	return G.stall_open() and id == G.stall_keeper()

func stall_menu() -> void:
	var kid: String = G.stall_keeper()
	var kn: String = String(G.NPCS[kid].n).split(" ")[0]
	var its: Array = []
	for it in G.stall_wants():
		var have: int = int(G.s.crops.get(it, 0))
		var left: int = G.stall_left(it)
		var lab := "Sell %s  %dg each   (have %d, %s)" % [G.item_name(it).to_lower(), G.stall_price(it), have, ("wants %d more" % left) if left > 0 else "had enough today"]
		its.append({"label": lab, "id": "sell:" + it})
	for c in G.stall_seeds():
		its.append({"label": "%s seeds for next season  %dg   (have %d)" % [String(c).capitalize(), G.stall_seed_price(c), int(G.s.seeds.get(c, 0))], "id": "seed:" + c})
	if G.season() == 3:
		for k in G.STALL_ANIMALS: its.append({"label": "A young %s for spring  %dg" % [k, G.stall_animal_price(k)], "id": "anim:" + k})
	its.append({"label": "Talk to %s" % kn, "id": "talk"})
	its.append({"label": "Done", "id": "done"})
	var fest: String = "  (festival market!)" if G.fest_key() != "" else ""
	open_menu("Market stall, minded by %s%s   Gold %d" % [kn, fest, int(G.s.gold)], its, func(c):
		var cs := String(c)
		if cs == "done": return false
		if cs == "talk": call_deferred("npc_menu", kid); return false
		if cs.begins_with("sell:"): toast(G.stall_sell(cs.substr(5)), 2.6)
		elif cs.begins_with("seed:"): toast(G.stall_buy_seed(cs.substr(5)), 2.0)
		elif cs.begins_with("anim:"): toast(G.stall_buy_animal(cs.substr(5)), 2.6); sync_herd()
		G.save()
		call_deferred("stall_menu")
		return false)

# ---------------------------------------------------------------- Wren's herbarium (v0.47)
func vx_npc_items(id: String, its: Array) -> void:
	if id == "wren": its.insert(1, {"label": "Wren's herbarium  (%d/%d pressed)" % [G.herb_count(), G.herb_total()], "id": "herb"})

func vx_npc_pick(id: String, c: String) -> bool:
	if c == "herb" and id == "wren": call_deferred("herb_menu"); return true
	return false

func herb_items() -> Array:
	var out: Array = []
	for it in G.herb_wants():
		if G.crops_of(it) > 0: out.append({"label": "Press a %s  (%s page)" % [G.item_name(it).to_lower(), String(G.HERB_SETS[G.herb_set_of(it)].n).to_lower()], "id": it})
	if out.is_empty(): out.append({"label": "You've nothing the herbarium needs. (The Journal's Books show what's missing.)", "id": "__none"})
	return out

func herb_menu() -> void:
	paged_menu("Wren's herbarium  (%d/%d)" % [G.herb_count(), G.herb_total()], herb_items, func(c):
		if c == "__none": return
		toast(G.herb_press(String(c)), 4.0)
		Sfx.play("plant", -6.0)
		G.save())
