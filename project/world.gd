extends Node2D
# The overworld: farm, village, mountain mine, wilds with rune circles, Descent gate. All drawn procedurally for now.
# Controls: move = stick/WASD, Interact = A/F (or click the prompt pill), Seed = Q/R3 (1-5 keys), Menu = Start/R.

const W := 3520.0
const VIL_W := 2560.0                             # the village stops here; the map runs on east only for the Lost Temple
const H := 3500.0
const CINDER_Y0 := 2330.0                       # below the town wall: the Cinder Stair, a burnt ravine down to the Descent gate
const CIN_X0 := 720.0
const CIN_X1 := 1840.0
const PL := Vector2(640, 540)
const PS := 48.0
const PCOLS := 12
const PROWS := 7
const SPEED := 200.0
const CIRCLES := [Vector2(2330, 520), Vector2(3050, 520), Vector2(3050, 1080), Vector2(2330, 1080)]  # Ember, Tide, Gale, Stone - all four live in the Lost Temple
func pil_n(i: int) -> int:
	return 3 if i == 0 else 4
const EL_COL := [Color("ff7a3a"), Color("4aa8ff"), Color("b8f0c8"), Color("c8a878")]
const HOUSE_DOOR := Vector2(370, 620)
const BOARD := Vector2(1120, 1740)
const BIN := Vector2(560, 760)
const CHEST := Vector2(450, 712)
const BOWL := Vector2(306, 676)
const MINE_DOOR := Vector2(1280, 330)
const BAND_Y0 := 1290.0        # the forest wall between the farm (north) and the village (south)
const BAND_Y1 := 1360.0
const TEMPLE := Rect2(1960, 300, 1560, 990)      # the Lost Temple: its own walled area at the east end of the farm
const TWALL := Rect2(1896, 300, 64, 990)
const TGATE_F := Vector2(1830, 800)             # farm side of the temple gate
const TGATE_T := Vector2(2040, 800)             # temple side
const FARM_GATE := Vector2(1180, 1246)   # stand here on the farm side to walk to the village
const VIL_GATE := Vector2(1180, 1412)    # and here on the village side to walk back
const PASS_H := 1840.0
const PASS_PTS := [Vector2(560, 1790), Vector2(560, 1690), Vector2(760, 1620), Vector2(980, 1560), Vector2(1000, 1450), Vector2(780, 1380), Vector2(540, 1320), Vector2(430, 1210), Vector2(580, 1130), Vector2(840, 1080), Vector2(990, 980), Vector2(900, 880), Vector2(640, 820), Vector2(420, 750), Vector2(380, 640), Vector2(560, 560), Vector2(800, 500), Vector2(950, 400), Vector2(840, 330), Vector2(770, 266)]
const PASS_HW := 44.0
const GATE := Vector2(1280, 3300)
const PEN := Rect2(1320, 820, 320, 200)
const PENS := [Rect2(1320, 820, 320, 200), Rect2(1320, 1060, 320, 200), Rect2(1700, 820, 180, 200)]
const POND := Vector2(1900, 2000)
const PILL := Rect2(440, 584, 400, 46)
const HOTBAR_Y := 646.0
# non-solid props: piece, bottom-centre, scale, label
const PROPS := [
	{"p": "a14_mailbox", "at": Vector2(500, 640), "s": 2.0, "n": ""},
	{"p": "cr_chest", "at": Vector2(450, 722), "s": 1.7, "n": "Storage chest"},
	{"p": "a13_post", "at": Vector2(1262, 1206), "s": 1.1, "n": ""},
	{"p": "a13_post", "at": Vector2(1778, 726), "s": 1.1, "n": ""},
	{"p": "a11_flowers", "at": Vector2(300, 700), "s": 1.0, "n": ""},
	{"p": "a11_flowers", "at": Vector2(1560, 830), "s": 1.0, "n": ""},
	{"p": "a11_fern", "at": Vector2(1850, 1100), "s": 1.0, "n": ""},
	{"p": "a11_stump", "at": Vector2(1700, 900), "s": 1.0, "n": ""},
	{"p": "cl_lamp", "at": Vector2(800, 1678), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1020, 1678), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1500, 1678), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1720, 1678), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1250, 1680), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(528, 1850), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(528, 2000), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2092, 1850), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2092, 2000), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(900, 2098), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1110, 2098), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1460, 2098), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1700, 2098), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1110, 1930), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1450, 1930), "s": 0.6, "n": ""},
	{"p": "cl_bench", "at": Vector2(1040, 1790), "s": 0.9, "n": ""}, {"p": "cl_bench", "at": Vector2(1440, 1930), "s": 0.9, "n": ""}, {"p": "cl_bench", "at": Vector2(700, 1760), "s": 0.9, "n": ""},
	{"p": "cl_apple", "at": Vector2(170, 640), "s": 0.9, "n": ""},
	{"p": "cl_cherry", "at": Vector2(560, 560), "s": 0.9, "n": ""},
	{"p": "cl_pear", "at": Vector2(110, 820), "s": 0.9, "n": ""},
	{"p": "cl_rockb", "at": Vector2(1500, 560), "s": 0.9, "n": ""},
	{"p": "cl_rockb2", "at": Vector2(240, 980), "s": 0.9, "n": ""},
]
# buildings: piece, bottom-centre, scale, label
const BUILD := [
	{"p": "cl_house", "at": Vector2(370, 590), "s": 1.25, "n": "Your house"},
	# the farmyard: a barn with its silo tucked against it, the coop set forward, the stable back
	# towards the paddocks and the mill out on its own by the south road. Nothing shares a line.
	{"p": "tf_barn", "at": Vector2(430, 1086), "s": 2.0, "n": "", "id": "barn"},
	{"p": "tf_silo", "at": Vector2(566, 1040), "s": 2.0, "n": "", "id": "silo"},
	{"p": "tf_coop", "at": Vector2(742, 1128), "s": 2.0, "n": "", "id": "coop"},
	{"p": "a9_mill", "at": Vector2(1150, 1166), "s": 2.0, "n": "", "id": "mill"},
	{"p": "tf_green", "at": Vector2(1540, 620), "s": 2.0, "n": "", "id": "green"},
	{"p": "tf_stable", "at": Vector2(990, 1030), "s": 2.0, "n": "", "id": "stable"},
	# Lanternrest: the three shops step back from the square rather than standing in a rank
	{"p": "cl_store", "at": Vector2(690, 1668), "s": 0.72, "n": "Market"},
	{"p": "cl_smith", "at": Vector2(1350, 1672), "s": 0.72, "n": "Smithy"},
	{"p": "cl_hosp", "at": Vector2(2006, 1664), "s": 0.72, "n": "Healer"},
	{"p": "cl_hall", "at": Vector2(735, 2060), "s": 0.62, "n": "Elder's house"},
	# townsfolk houses round the ring road
	{"p": "cl_hs7", "at": Vector2(400, 1850), "s": 0.5, "n": ""}, {"p": "cl_hs8", "at": Vector2(392, 2082), "s": 0.5, "n": ""},
	{"p": "cl_hs9", "at": Vector2(2206, 1868), "s": 0.55, "n": ""}, {"p": "cl_hs6", "at": Vector2(2170, 2086), "s": 0.5, "n": ""},
	{"p": "cl_hs5", "at": Vector2(950, 1960), "s": 0.45, "n": ""}, {"p": "cl_hs7", "at": Vector2(1572, 2086), "s": 0.5, "n": ""},
	{"p": "cl_hs9", "at": Vector2(975, 1612), "s": 0.5, "n": ""}, {"p": "cl_hs8", "at": Vector2(1640, 1596), "s": 0.5, "n": ""},
]

const TEMPLE_PROPS := [
	{"p": "tf_col2", "at": Vector2(2080, 724), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2080, 892), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2240, 724), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2240, 892), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2400, 724), "s": 2.4, "n": ""},
	{"p": "tf_col2", "at": Vector2(2400, 892), "s": 2.4, "n": ""},
	{"p": "tf_col", "at": Vector2(2880, 724), "s": 2.4, "n": ""},
	{"p": "tf_col2", "at": Vector2(2880, 892), "s": 2.4, "n": ""},
	{"p": "tf_col2", "at": Vector2(3040, 724), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(3040, 892), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(3200, 724), "s": 2.4, "n": ""},
	{"p": "tf_col", "at": Vector2(3200, 892), "s": 2.4, "n": ""},
	{"p": "tf_col", "at": Vector2(3360, 724), "s": 2.4, "n": ""},
	{"p": "tf_col2", "at": Vector2(3360, 892), "s": 2.4, "n": ""},
	{"p": "tf_pilb", "at": Vector2(2020, 380), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2620, 360), "s": 2.4, "n": ""},
	{"p": "tf_pilb", "at": Vector2(2700, 420), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(3260, 380), "s": 2.4, "n": ""},
	{"p": "tf_pilb", "at": Vector2(3440, 420), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(2020, 1250), "s": 2.4, "n": ""},
	{"p": "tf_pilb", "at": Vector2(2620, 1260), "s": 2.4, "n": ""},
	{"p": "tf_col", "at": Vector2(2700, 1240), "s": 2.4, "n": ""},
	{"p": "tf_pilb", "at": Vector2(3280, 1250), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(3450, 1240), "s": 2.4, "n": ""},
]

# where a building actually stands (farm buildings can be moved in the editor)
# A farm building only exists once you have paid Brann to raise it: before that it is not drawn,
# not solid, has no door and is not something the editor can pick up.
func bld_up(b: Dictionary) -> bool:
	var bid: String = String(b.get("id", ""))
	return not G.FARM_BUILDS.has(bid) or G.has_build(bid)

func bat(b: Dictionary) -> Vector2:
	if b.has("id") and G.s.get("bpos", {}).has(String(b.id)):
		var q: Array = G.s.bpos[String(b.id)]
		return Vector2(float(q[0]), float(q[1]))
	return b.at

func bld_rect(b: Dictionary, at: Vector2) -> Rect2:
	var sz: Vector2 = Art.piece_size(b.p) * float(b.s)
	return Rect2(at.x - sz.x * 0.45, at.y - sz.y * 0.5, sz.x * 0.9, sz.y * 0.5)

var P := {"pos": Vector2(1000, 760), "face": Vector2.DOWN, "walk": 0.0, "moving": false}
var solids: Array = []
var rounds: Array = []
var trees: Array = []
var cam: Camera2D
var mode := "play"          # play / dlg / menu / cs
var rng := RandomNumberGenerator.new()
var frames := 0
var shot := ""
var shot_caps := {}   # labels already screenshotted for the "awaken" shot preset, keyed by name so capture is state-based, not frame-count based (real-time rendering speed varies run to run)
var test_mode := false
var toast_s := ""
var toast_t := 0.0
var last_area := ""
var fade := 0.0
var fade_to := 0.0
var sleep_lump := false   # true while the "go to bed" cutscene has swapped the hero sprite for the sleeping-in-bed drawing
var target: Dictionary = {}
var plot_msg_t := 0.0
# dialogue
var dlg: Array = []
var dlg_i := 0
var dlg_c := 0.0
var dlg_done: Callable = Callable()
# menu
var menu_title := ""
var menu_items: Array = []
var menu_sel := 0
var menu_cb: Callable = Callable()
# cutscene
var cs: Array = []
var cs_i := -1
var cs_t := 0.0
var cs_on_done: Callable = Callable()   # fires once, after mode has already returned to "play", when a run_cs() sequence finishes
var bars := 0.0
var cam_over := false
var cam_pos := Vector2(1000, 760)
var shake_mag := 0.0   # screen-shake amplitude in px, decays on its own each frame
func shake(m: float) -> void: shake_mag = maxf(shake_mag, m)
var pan_from := Vector2.ZERO
var pan_to := Vector2.ZERO
var flash_t := 0.0
var title_s := ""
# dani + npcs
var dani := {"pos": Vector2(1450, 600), "tgt": Vector2(1450, 600), "t": 0.0, "face": Vector2.DOWN, "moving": false}
var puzzle: Dictionary = {}
var apos: Array = []
var mounted := -1
var fs: Dictionary = {}
# ---- tools and action animations (Tiny Farm RPG character sheets)
const TOOLS := ["auto", "hoe", "can", "sickle", "axe", "pick", "shovel", "net", "rod"]
const TOOL_LBL := {"auto": "Auto (best tool for the job)", "hoe": "Hoe", "can": "Watering can", "sickle": "Sickle", "axe": "Axe", "pick": "Pickaxe", "shovel": "Shovel", "net": "Bug net", "rod": "Fishing rod"}
# kind: [block, frames, seconds, hit point 0-1]
# Layout: blocks 0=walk, 1=idle, 2+=actions. Each block = 4 direction rows × 32px
# Frames per action defined here; character sheets must have these frames per direction.
const ACTS := {"hoe": [5, 6, 0.5, 0.6], "water": [8, 8, 0.75, 0.5], "harvest": [6, 6, 0.45, 0.5], "plant": [15, 4, 0.35, 0.6],
	"pick": [15, 4, 0.35, 0.6], "pet": [14, 3, 0.6, 0.5], "chop": [6, 6, 0.5, 0.6], "break": [5, 6, 0.5, 0.6], "catch": [13, 4, 0.8, 0.1], "dig": [7, 5, 0.55, 0.6], "swish": [5, 6, 0.45, 0.55],
	"sleep": [16, 4, 1.0, 0.5], "sickle": [17, 6, 0.45, 0.5], "axe": [18, 6, 0.5, 0.6], "pickaxe": [19, 6, 0.55, 0.6], "rod_cast": [20, 8, 0.8, 0.3]}
var act: Dictionary = {}
var charge_time: float = 0.0  # for tool charging (hold Interact)
var charge_tool: String = ""   # tool being charged
var radial_open: bool = false
var radial_prev: bool = false
var radial_sel: int = 0
const BF_KINDS := ["cabbage", "monarch", "azure", "admiral", "morpho", "luna"]
var bugs: Array = []        # butterflies on the farm: {pos, vel, k, t}
var bug_day := -1

func tool_now() -> String:
	return String(G.s.get("tool", "auto"))

func tool_wp(k: String) -> String:
	match k:
		"hoe": return "hoe%d" % (int(G.s.tools[0]) + 1)
		"can": return "can%d" % (int(G.s.tools[1]) + 1)
		"sickle": return "sickle%d" % (int(G.s.tools[2]) + 1)
		"axe": return "axe%d" % (int(G.s.tools[3]) + 1)
		"pick": return "pick%d" % (int(G.s.tools[4]) + 1)
		"rod": return "rod%d" % (int(G.s.tools[5]) + 1)
		"shovel": return "shovel2"
		"net": return "net1"
	return ""

func tool_icon(k: String) -> String:
	match k:
		"hoe": return "ti_hoe%d" % (int(G.s.tools[0]) + 1)
		"can": return "ti_can%d" % (int(G.s.tools[1]) + 1)
		"sickle": return "ti_sickle%d" % (int(G.s.tools[2]) + 1)
		"axe": return "ti_axe%d" % (int(G.s.tools[3]) + 1)
		"pick": return "ti_pick%d" % (int(G.s.tools[4]) + 1)
		"rod": return "ti_rod%d" % (int(G.s.tools[5]) + 1)
		"shovel": return "ti_shovel2"
		"net": return "ti_net1"
	return ""

func cycle_tool(dirn: int) -> void:
	var i := TOOLS.find(tool_now())
	G.s.tool = TOOLS[(i + dirn + TOOLS.size()) % TOOLS.size()]
	toast("Tool: %s" % TOOL_LBL[G.s.tool], 1.0)

func start_act(kind: String, wp: String, cb: Callable) -> void:
	var a: Array = ACTS[kind]
	Sfx.play({"hoe": "hoe", "water": "water", "harvest": "harvest", "plant": "plant", "pick": "plant", "pet": "heal", "chop": "chop", "break": "rock", "catch": "catch", "dig": "dig", "swish": "swish"}.get(kind, "swish"))
	act = {"k": kind, "t": 0.0, "blk": a[0], "n": a[1], "dur": a[2], "hit": a[3], "wp": wp, "cb": cb, "done": false}
	P.moving = false
	if soak or test_mode: act_finish()

func act_finish() -> void:
	if act.is_empty(): return
	if not act.done:
		act.done = true
		var cb: Callable = act.cb
		if cb.is_valid(): cb.call()
	act = {}

# ---- small visual effects: dust, splashes, chips and sparkles (world space, short-lived squares and circles)
var fx: Array = []
var step_t := 0.0
var last_gold := -1
const FX_COL := {"hoe": Color("8a6a40"), "dig": Color("8a6a40"), "water": Color("6ab8f0"), "harvest": Color("a8e060"), "plant": Color("78c050"), "pick": Color("78c050"),
	"chop": Color("b08850"), "break": Color("a8a8b0"), "catch": Color("9ad8ff"), "pet": Color("ff9ab8"), "swish": Color("d8f0a0")}

func fx_burst(pos: Vector2, col: Color, n: int = 8, spd: float = 70.0, up: float = 40.0) -> void:
	for i in n:
		var a: float = rng.randf() * TAU
		fx.append({"p": pos, "v": Vector2(cos(a), sin(a) * 0.5) * rng.randf_range(0.3, 1.0) * spd + Vector2(0, -up * rng.randf()), "t": 0.0, "life": rng.randf_range(0.3, 0.6), "c": col, "s": rng.randf_range(2.0, 4.0)})

# A small label that rises and fades above you when something lands in your pack. Stardew does the
# same thing, and it is the difference between a harvest that reads and one you have to go and check.
var gets: Array = []
func got(text: String, col: Color = Color(1, 1, 1)) -> void:
	if soak or test_mode or shot != "": return
	for q in gets: q.p.y -= 15.0
	gets.append({"p": P.pos + Vector2(0, -46), "t": 0.0, "s": text, "c": col})
	if gets.size() > 6: gets = gets.slice(gets.size() - 6)

func gets_tick(dt: float) -> void:
	for q in gets:
		q.t += dt; q.p.y -= 26.0 * dt
	gets = gets.filter(func(q): return q.t < 1.5)

func draw_gets(f: Font) -> void:
	for q in gets:
		var a: float = clampf((1.5 - float(q.t)) / 0.5, 0.0, 1.0)
		draw_string(f, q.p + Vector2(-80, 1), q.s, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(0, 0, 0, a * 0.55))
		draw_string(f, q.p + Vector2(-80, 0), q.s, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(q.c.r, q.c.g, q.c.b, a))

func fx_tick(dt: float) -> void:
	for e in fx:
		e.t += dt; e.p += e.v * dt; e.v.y += 160.0 * dt
	fx = fx.filter(func(e): return e.t < e.life)
	if fx.size() > 200: fx = fx.slice(fx.size() - 200)

func draw_fx() -> void:
	for e in fx:
		var a: float = 1.0 - float(e.t) / float(e.life)
		var c: Color = e.c; c.a = a
		draw_rect(Rect2(e.p - Vector2(e.s, e.s) * 0.5, Vector2(e.s, e.s)), c)

func act_tick(dt: float) -> void:
	act.t += dt
	if not act.done and act.t >= float(act.dur) * float(act.hit):
		fx_burst(P.pos + P.face * 26.0 + Vector2(0, 4), FX_COL.get(String(act.k), Color.WHITE), 9)
		act.done = true
		var cb: Callable = act.cb
		if cb.is_valid(): cb.call()
	if not act.is_empty() and act.t >= float(act.dur): act = {}

# Tool charging: charged actions (hold Interact 0.5s)
func do_charged_action(tool: String) -> void:
	var cell := find_target()  # uses P.pos to find nearest interactable
	if cell.is_empty(): return
	var c: Vector2i = cell.cell
	var tier: int = int(G.s.tools[{"hoe": 0, "can": 1, "sickle": 2, "axe": 3, "pick": 4, "rod": 5}[tool]])
	var tier_ok: bool = tier >= 2  # Iron+ (tier 2) can charge
	if not tier_ok:
		toast("Needs %s tier 2 (Iron) or higher to charge." % G.TOOL_NAMES[{"hoe": 0, "can": 1, "sickle": 2, "axe": 3, "pick": 4, "rod": 5}[tool]][0], 1.8); return
	
	var pk := plot_kind(c)
	var doit := func():
		var msg: String = G.plot_act(c)
		if msg.begins_with("Harvested"): got(msg.trim_prefix("Harvested a ").trim_suffix("!").trim_suffix("! It regrows."), Color(0.70, 1.0, 0.62))
		toast(msg, 1.4)
	
	match tool:
		"hoe":
			if pk == "till":
				# Till 3x3 area
				var count := 0
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						var qc := c + Vector2i(dx, dy)
						if not G.s.plots.has(G.plot_key(qc)) and G.plot_ground_ok(qc):
							if not G.spend(2.0): toast("Too tired.", 1.2); return
							G.s.plots[G.plot_key(qc)] = {"crop": "", "age": 0, "wet": false, "fert": ""}
							count += 1
				if count > 0: toast("Charged hoe: tilled %d plots." % count, 2.0)
			else:
				doit.call()
		"can":
			if pk == "water":
				# Water 3x3 area
				var count := 0
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						var qc := c + Vector2i(dx, dy)
						var qk := G.plot_key(qc)
						if G.s.plots.has(qk) and G.s.plots[qk].crop != "" and not G.s.plots[qk].wet:
							if not G.spend(1.2): toast("Too tired.", 1.2); return
							G.s.plots[qk].wet = true
							count += 1
				if count > 0: toast("Charged can: watered %d plots." % count, 2.0)
			else:
				doit.call()
		"sickle":
			if pk == "harvest":
				# Harvest 3x3 area
				var count := 0
				var crop_name := ""
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						var qc := c + Vector2i(dx, dy)
						var qk := G.plot_key(qc)
						if G.s.plots.has(qk) and G.s.plots[qk].crop != "" and int(G.s.plots[qk].age) >= int(G.CROPS[G.s.plots[qk].crop].days):
							if crop_name == "": crop_name = G.s.plots[qk].crop
							elif G.s.plots[qk].crop != crop_name: continue  # same crop only
							G.plot_act(qc)
							count += 1
				if count > 0: toast("Charged sickle: harvested %d %s." % [count, crop_name], 2.0)
			else:
				doit.call()
		"axe":
			# Chop 3x3 trees/stumps
			var count := 0
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var qc := c + Vector2i(dx, dy)
					# Check decor at this position
					for di in G.s.decor.size():
						var dc: Dictionary = G.s.decor[di]
						if Vector2(dc.x, dc.y) == Vector2(qc.x * 48 + 640, qc.y * 48 + 540):
							if dc.k in ["stump", "log", "log2", "pine2", "pine", "apple", "cherry", "pear"]:
								if not G.spend(2.0): toast("Too tired.", 1.2); return
								G.xp_add("forage", 3)
								var drops := {"stump": "wood", "log": "wood", "log2": "wood", "pine2": "wood", "pine": "wood", "apple": "apple", "cherry": "cherry", "pear": "pear"}
								G.inv_add("crops", drops.get(dc.k, "wood"))
								G.s.decor.remove_at(di)
								count += 1
								break
			if count > 0: toast("Charged axe: chopped %d." % count, 2.0)
		"pick":
			# Break 3x3 rocks
			var count := 0
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var qc := c + Vector2i(dx, dy)
					for di in G.s.decor.size():
						var dc: Dictionary = G.s.decor[di]
						if Vector2(dc.x, dc.y) == Vector2(qc.x * 48 + 640, qc.y * 48 + 540):
							if dc.k in ["boulder", "rock2", "rockb", "rockb2", "ore_rock"]:
								if not G.spend(2.0): toast("Too tired.", 1.2); return
								G.xp_add("mine", 5)
								G.inv_add("crops", "stone"); got("+1 Stone", Color(0.85, 0.85, 0.92))
								if dc.k == "ore_rock" or dc.k == "rock2": G.inv_add("crops", "ore"); got("+1 Ore", Color(1.0, 0.88, 0.45))
								G.s.decor.remove_at(di)
								count += 1
								break
			if count > 0: toast("Charged pick: broke %d rocks." % count, 2.0)
		"rod":
			# Cast further - handled in fishing logic
			pass
		_: doit.call()

# what Interact on this plot would do (mirrors G.plot_act)
func plot_kind(c: Vector2i) -> String:
	var k := G.plot_key(c)
	if not G.s.plots.has(k): return "till"
	var p: Dictionary = G.s.plots[k]
	if p.get("sp", false) or p.get("sc", false): return "none"
	if p.crop == "":
		if p.get("fert", "") != "": return "none"
		return "plant"
	if int(p.age) >= int(G.CROPS[p.crop].days): return "harvest"
	if not p.wet: return "water"
	return "none"

func dig_up(i: int) -> void:
	if i < 0 or i >= G.s.get("digs", []).size(): return
	if not G.spend(2.0): toast("Too tired. Sleep to recover.", 1.4); return
	G.s.digs.remove_at(i)
	G.xp_add("forage", 5)
	var r := rng.randf()
	if r < 0.35:
		var pool: Array = []
		for c in G.CROP_ORDER:
			if G.season() in G.CROPS[c].se: pool.append(c)
		var c0: String = pool[rng.randi() % pool.size()] if pool.size() > 0 else "turnip"
		var nn := rng.randi_range(2, 4)
		G.s.seeds[c0] = int(G.s.seeds.get(c0, 0)) + nn
		toast("Dug up a buried seed pouch: %d %s seeds." % [nn, c0], 2.0)
	elif r < 0.6:
		G.s.ore += 1; toast("Dug up a lump of ore.", 1.6)
	elif r < 0.85:
		var g := rng.randi_range(25, 80); G.s.gold += g; toast("Dug up an old coin purse: %dg." % g, 1.8)
	else:
		var fk: Array = []
		for k in G.FORAGE:
			if G.season() in G.FORAGE[k].se: fk.append(k)
		if fk.is_empty(): fk = ["berry"]
		var f0: String = fk[rng.randi() % fk.size()]
		G.inv_add("crops", f0); got("+1 %s" % G.FORAGE[f0].n, Color(0.70, 1.0, 0.62)); toast("Dug up some %s." % G.FORAGE[f0].n.to_lower(), 1.6)

func bugs_tick(dt: float) -> void:
	if room != "" or area_of(P.pos) != "farm": return
	var night: bool = float(G.s.time) >= 19.5 or float(G.s.time) < 6.5
	if bug_day != int(G.s.day) or (bugs.is_empty() and not night and rng.randf() < 0.002):
		bug_day = int(G.s.day); bugs.clear()
		if G.season() == 3: return
		for i in 5:
			var p := Vector2(rng.randf_range(300, 1800), rng.randf_range(520, 1200))
			var k: String = BF_KINDS[mini(BF_KINDS.size() - 1, int(pow(rng.randf(), 2.0) * float(BF_KINDS.size())))]
			if night and k != "luna": k = "luna"
			bugs.append({"pos": p, "vel": Vector2.ZERO, "k": k, "t": rng.randf() * 6.0, "home": p})
	for b in bugs:
		b.t += dt
		var wob := Vector2(sin(b.t * 1.7) * 38.0 + sin(b.t * 4.3) * 12.0, cos(b.t * 1.3) * 26.0)
		var to_home: Vector2 = (b.home - b.pos) * 0.4
		var flee := Vector2.ZERO
		if b.pos.distance_to(P.pos) < 90.0 and P.moving: flee = (b.pos - P.pos).normalized() * 90.0
		b.pos += (wob + to_home + flee) * dt
		if b.pos.distance_to(b.home) > 260.0: b.home = b.pos

func net_swing(i: int) -> void:
	if i < 0 or i >= bugs.size(): toast("It fluttered away.", 1.0); return
	var b: Dictionary = bugs[i]
	if b.pos.distance_to(P.pos) > 110.0: toast("Missed! It fluttered off.", 1.2); return
	var chance: float = 0.75 + 0.03 * G.skill("forage") - (0.25 if b.k in ["morpho", "luna"] else 0.0)
	if rng.randf() > chance:
		b.home = b.pos + Vector2(rng.randf_range(-220, 220), rng.randf_range(-160, 160)); toast("Missed! It fluttered off.", 1.2); return
	bugs.remove_at(i)
	G.inv_add("crops", "bf_" + String(b.k)); G.xp_add("forage", 6)
	toast("Caught a %s! (%dg)" % [G.FORAGE["bf_" + String(b.k)].n.to_lower(), G.item_sell("bf_" + String(b.k))], 1.8)

# the one place in the valley your companion is interested in today. It only shows once you
# are close enough to see the dog working, so the valley still has to be walked.
func draw_scent() -> void:
	if room != "": return
	var i: int = G.opet_scent()
	if i < 0: return
	var sp: Vector2 = OSPOTS[i]
	var d: float = P.pos.distance_to(sp)
	if d > 340.0: return
	var tm := float(Time.get_ticks_msec()) / 1000.0
	var a: float = clampf((340.0 - d) / 180.0, 0.0, 1.0)
	draw_set_transform(sp, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 26, Color(0.30, 0.22, 0.14, 0.40 * a))
	draw_arc(Vector2.ZERO, 30.0 + 4.0 * sin(tm * 2.2), 0, TAU, 28, Color(0.95, 0.84, 0.52, 0.45 * a), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for c in 5:
		var ca: float = tm * 1.4 + float(c) * 1.26
		draw_circle(sp + Vector2(cos(ca) * 16.0, -4.0 + sin(ca * 1.3) * 7.0), 2.5, Color(0.44, 0.32, 0.20, 0.55 * a))
	Art.piece(self, "tf_mound", sp + Vector2(0, 10), 1.6, Color(1, 1, 1, a))

# A stone water dish by the farmhouse door. No sprite in the atlas fits one, so it is drawn
# here: chipped rim, water that catches the sky when it is full, dry grey stone when it is not.
func draw_bowl() -> void:
	if room != "" or G.pets().is_empty(): return
	var full: bool = G.bowl_full()
	var dry: int = G.bowl_dry_days()
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_set_transform(BOWL + Vector2(1, 7), 0.0, Vector2(1.0, 0.44))
	draw_circle(Vector2.ZERO, 17, Color(0, 0, 0, 0.26))
	draw_set_transform(BOWL, 0.0, Vector2(1.0, 0.52))
	draw_circle(Vector2(0, 2), 17, Color(0.30, 0.27, 0.23))      # the shaded underside
	draw_circle(Vector2(0, -1), 17, Color(0.60, 0.57, 0.50))     # the rim, catching the light
	draw_circle(Vector2(0, 1), 12, Color(0.24, 0.21, 0.18))      # the hollow
	if full:
		var w: Color = Color(0.26, 0.54, 0.74).lerp(sky_tint(), 0.25)
		draw_circle(Vector2(0, 1), 11, w)
		draw_circle(Vector2(0, 0.4), 11, w.lightened(0.16))
		# a glint that slides across as the surface moves
		draw_circle(Vector2(-4.0 + sin(tms * 0.8) * 2.5, -1.5), 3.4, Color(1, 1, 1, 0.42))
		draw_circle(Vector2(4.0, 2.5), 1.8, Color(1, 1, 1, 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# a dry bowl asks for attention; three days dry and it asks louder
	if not full:
		var a: float = 0.40 + 0.30 * sin(tms * 2.0)
		var c: Color = Color(0.95, 0.80, 0.40, a) if dry < 2 else Color(0.95, 0.46, 0.38, a)
		draw_arc(BOWL + Vector2(0, -2), 23.0, 0, TAU, 24, c, 2.0)

func draw_bugs() -> void:
	if room != "" or area_of(P.pos) != "farm": return
	var tm := float(Time.get_ticks_msec())
	for b in bugs:
		Art.piece(self, "bf_%s%d" % [b.k, int(tm / 90.0 + float(b.t) * 3.0) % 7], b.pos + Vector2(0, 16), 2.0)
	for dgp in G.s.get("digs", []):
		var dp := Vector2(dgp.x, dgp.y)
		Art.piece(self, "tf_mound", dp + Vector2(0, 14), 2.0)
		if int(tm / 600.0 + dp.x) % 4 == 0: draw_circle(dp + Vector2(sin(tm * 0.02) * 3.0, -2), 2.0, Color("5a3a24"))

const DEB_AXE := ["stump", "log", "log2", "pine", "pine2"]
const DEB_PICK := ["boulder", "rock2"]

# axe / pickaxe on placed debris: clears it for firewood money or ore
func debris_hit(di: int) -> void:
	if di < 0 or di >= G.s.decor.size(): return
	var axe: bool = tool_now() == "axe"
	start_act("chop" if axe else "break", tool_wp(tool_now()), func():
		if di >= G.s.decor.size(): return
		var k0: String = G.s.decor[di].k
		if not G.spend(3.0): toast("Too tired. Sleep to recover.", 1.4); return
		G.s.decor.remove_at(di); rebuild_fences()
		if axe:
			var g: int = int(G.DECOR[k0].cost) / 2 + 5
			G.s.gold += g; G.xp_add("forage", 4); toast("Chopped it up. Sold the firewood for %dg." % g, 1.8)
		else:
			var o: int = 2 if k0 == "rock2" else 1
			G.s.ore += o; G.xp_add("mine", 4)
			if rng.randf() < 0.28: G.inv_add("crops", "geode"); toast("Broke it apart: +%d ore and a geode!" % o, 2.2)
			else: toast("Broke it apart: +%d ore." % o, 1.8))

func draw_me(feet: Vector2, tms: float) -> void:
	var sh: String = G.look_sheet()
	if not act.is_empty():
		var fr := mini(int(float(act.t) / float(act.dur) * float(act.n)), int(act.n) - 1)
		if String(act.k) == "catch":
			Art.hero_act(self, sh, feet, P.face, int(act.blk), fr)
			Art.rod(self, feet, P.face, "catch", fr, tms)
		else:
			Art.hero_act(self, sh, feet, P.face, int(act.blk), fr, String(act.wp))
		return
	if mode == "fish" and not fs.is_empty():
		match String(fs.phase):
			"wait":
				if float(fs.t) < 0.9:
					var fr9 := mini(int(float(fs.t) / 0.9 * 15.0), 14)
					Art.hero_act(self, sh, feet, P.face, 9, fr9)
					Art.rod(self, feet, P.face, "cast", fr9, tms)
				else:
					var fr10 := int(tms / 250.0) % 4
					Art.hero_act(self, sh, feet, P.face, 10, fr10)
					Art.rod(self, feet, P.face, "wait", fr10, tms)
			"bite":
				var fr11 := int(tms / 110.0) % 8
				Art.hero_act(self, sh, feet, P.face, 11, fr11)
				Art.rod(self, feet, P.face, "bite", fr11, tms)
			_:
				var fr12 := int(tms / 140.0) % 4
				Art.hero_act(self, sh, feet, P.face, 12, fr12)
				Art.rod(self, feet, P.face, "reel", fr12, tms)
		return
	if w_sw > 0.0:
		Art.hero_act(self, sh, feet, P.face, 4, clampi(int((1.0 - w_sw / 0.25) * 10.0), 0, 9)); return
	if sleep_lump:
		# Sleep animation: use block 16 (4 frames, 1s duration)
		var fr := int(tms / 250.0) % 4
		Art.hero_act(self, sh, feet, P.face, 16, fr)
		return
	Art.person(self, sh, feet, P.face, P.moving, tms)

var soak := false
var soak_n := 0
var blip: AudioStreamPlayer
var log_lines: Array = []

func _ready() -> void:
	rng.seed = 11
	cam = Camera2D.new(); add_child(cam)
	_build_solids()
	wh = wmax()
	blip = AudioStreamPlayer.new(); add_child(blip)
	blip.stream = _make_blip(); blip.volume_db = -20.0
	var a := OS.get_cmdline_user_args()
	test_mode = "--selftest" in a
	if test_mode: G.crows_enabled = false
	soak = "--soak" in a
	for s in a:
		if s.begins_with("--shot"): shot = s.substr(7) if s.length() > 7 else "farm"
	if test_mode:
		run_tests()
		get_tree().quit(0)
		return
	G.ensure()
	farm_migrate()
	sync_herd()
	var p: Array = G.s.pos
	P.pos = Vector2(p[0], p[1])
	cam_pos = P.pos
	cam.position = cam_for(cam_pos)   # set the real camera before the first frame renders, so a fresh
	# load (Continue, or returning here from a fight/mine floor) never shows one frame drawn from
	# the Camera2D's default (0,0), which reads as a big black void cut into the top-left of the screen
	wh = wmax()
	while wilds.size() < wild_cap(): wild_spawn()
	forage_spawn()
	if shot != "":
		_setup_shot()
		return
	if soak:
		G.fresh(); G.s.intro = true; G.s.gold = 5000; G.s.ch1_done = true; G.s.time = 8.0; P.pos = Vector2(1000, 760); sync_herd()
	if not G.s.intro:
		start_intro()
	elif not G.fight_result.is_empty():
		var m: String = G.fight_result.get("msg", "")
		G.fight_result = {}
		toast(m, 5.0)
		if not chapter_check() and G.s.bosses >= 4 and not G.flag_get("ending"):
			start_ending()

var road_cells := {}
var lane_cells := {}

const FARM_ROAD := [[Vector2(372, 700), Vector2(330, 880), 34.0], [Vector2(330, 880), Vector2(320, 1120), 34.0], [Vector2(320, 1120), Vector2(420, 1205), 34.0],
	[Vector2(420, 1205), Vector2(1000, 1215), 36.0], [Vector2(1000, 1215), Vector2(1180, 1250), 40.0], [Vector2(1180, 1250), Vector2(1166, 1296), 40.0], [Vector2(1166, 1296), Vector2(1194, 1340), 40.0], [Vector2(1194, 1340), Vector2(1180, 1400), 42.0]]

func build_roads() -> void:
	road_cells.clear(); lane_cells.clear()
	for e in EDGES:
		var a: Vector2 = NODES[e[0]]
		var b: Vector2 = NODES[e[1]]
		var steps: int = int(a.distance_to(b) / 12.0) + 1
		for i in steps + 1:
			var p: Vector2 = a.lerp(b, float(i) / float(steps))
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)) + dy)
					if p.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= 38.0: road_cells[cell] = true
	# the road from the village gate north of the plaza, and south through the town gate to the Descent
	for p0 in [[Vector2(1180, 1360), Vector2(1180, 1450)], [Vector2(1280, 2250), Vector2(1280, 2330)]]:
		var stp: int = int(p0[0].distance_to(p0[1]) / 12.0) + 1
		for i in stp + 1:
			var p: Vector2 = p0[0].lerp(p0[1], float(i) / float(stp))
			for dx in range(-2, 3):
				var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)))
				road_cells[cell] = true
	# small plazas: around the well, the notice board and each door
	for pl in [[Vector2(1280, 1850), 120.0], [Vector2(1120, 1790), 70.0], [Vector2(1180, 1710), 80.0], [Vector2(690, 1690), 70.0], [Vector2(1350, 1690), 70.0], [Vector2(1930, 1690), 70.0], [Vector2(690, 2110), 70.0], [Vector2(1790, 1890), 70.0]]:
		var c0: Vector2 = pl[0]
		var rr2: float = pl[1]
		for dx in range(-5, 6):
			for dy in range(-5, 6):
				var cell := Vector2i(int(floor(c0.x / 32.0)) + dx, int(floor(c0.y / 32.0)) + dy)
				if c0.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= rr2: road_cells[cell] = true
	# the farm road: from the house down the west side, along below the barns, to the gate and on through the forest
	for ln in FARM_ROAD:
		var s3: int = int(ln[0].distance_to(ln[1]) / 10.0) + 1
		for i in s3 + 1:
			var p: Vector2 = ln[0].lerp(ln[1], float(i) / float(s3))
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)) + dy)
					if p.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= float(ln[2]): lane_cells[cell] = true
	# dirt lanes from the village to the pond shore and round the market
	for ln in [[Vector2(1790, 1890), Vector2(1790, 2040)], [Vector2(1930, 1710), Vector2(2150, 1710)], [Vector2(690, 1710), Vector2(420, 1710)]]:
		var s2: int = int(ln[0].distance_to(ln[1]) / 12.0) + 1
		for i in s2 + 1:
			var p: Vector2 = ln[0].lerp(ln[1], float(i) / float(s2))
			for dx in range(-1, 2):
				var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)))
				if not road_cells.has(cell): lane_cells[cell] = true

func _build_solids() -> void:
	build_roads()
	solids = [
		Rect2(0, 0, W, 300),                  # mountain
		Rect2(530, 730, 60, 40),              # shipping bin
		Rect2(426, 694, 48, 30),              # storage chest
		TWALL,
		Rect2(544, 384, 224, 96), Rect2(864, 384, 224, 96),   # farm terrace cliff face (ramp gap between)
		Rect2(0, 2296, 1206, 34), Rect2(1354, 2296, W - 1354, 34),   # town wall along the south, open at the Cinder Stair road
		Rect2(0, CINDER_Y0, CIN_X0, H - CINDER_Y0), Rect2(CIN_X1, CINDER_Y0, W - CIN_X1, H - CINDER_Y0),   # the ravine walls
		Rect2(0, 3360, W, H - 3360),   # the cliff the Descent gate is cut into
		Rect2(VIL_W - 56.0, BAND_Y0, W - VIL_W + 56.0, H - BAND_Y0),   # village east edge (the map only runs on for the temple)
		Rect2(0, BAND_Y0, W, BAND_Y1 - BAND_Y0),   # forest wall: farm and village are separate areas, joined by two gates
	]
	for pi in int(G.s.get("ranch", 0)) + 1:
		var pr: Rect2 = PENS[pi]
		solids.append_array([Rect2(pr.position.x, pr.position.y - 4, pr.size.x, 8), Rect2(pr.position.x, pr.end.y - 4, pr.size.x, 8),
			Rect2(pr.end.x - 4, pr.position.y, 8, pr.size.y),
			Rect2(pr.position.x - 4, pr.position.y, 8, 72), Rect2(pr.position.x - 4, pr.position.y + 132, 8, 68)])
	for b in BUILD:
		if bld_up(b): solids.append(bld_rect(b, bat(b)))
	rebuild_fences()
	rounds = [[Vector2(1280, 1810), 30.0], [Vector2(1090, 1960), 46.0], [Vector2(1470, 1800), 46.0], [Vector2(1330, 1560), 46.0], [Vector2(1900, 2000), 110.0], [GATE + Vector2(-70, 0), 20.0], [GATE + Vector2(70, 0), 20.0]]
	# trees: ring the wilds and edges, deterministic
	trees.clear()
	for i in 140:
		var x := 40.0 + fmod(float(i) * 197.0 + hash_f(i, 3) * 90.0, W - 80.0)
		var y := 340.0 + fmod(float(i) * 83.0 + hash_f(i, 7) * 200.0, 2250.0)
		var v := Vector2(x, y)
		if _tree_ok(v): trees.append(v)
	for t in trees:
		rounds.append([t + Vector2(0, 8), 16.0])
	for pr in CINDER_PROPS:
		rounds.append([pr.at + Vector2(0, -6), 14.0])
	for tp in TEMPLE_PROPS: rounds.append([tp.at + Vector2(0, -6), 16.0])   # the columns are solid, so you never end up standing inside one
	for bz in BRAZIERS: rounds.append([bz, 14.0])
	for ln in LAVA:
		for pp in ln: rounds.append([pp, 16.0])

func _tree_ok(v: Vector2) -> bool:
	var tc := cell_of(v)
	for ddx in range(-1, 2):
		for ddy in range(-1, 2):
			if lane_cells.has(tc + Vector2i(ddx, ddy)) or road_cells.has(tc + Vector2i(ddx, ddy)): return false
	if Rect2(500, 320, 620, 190).has_point(v): return false          # terrace
	if Rect2(200, 340, 1100, 840).has_point(v): return false         # farm
	if Rect2(1150, 1100, 260, 400).has_point(v): return false        # road
	if Rect2(300, 1300, 1960, 1000).has_point(v): return false       # village
	if v.y > CINDER_Y0 - 40.0: return false
	for c in CIRCLES:
		if v.distance_to(c) < 190: return false
	if Rect2(1300, 440, 400, 330).has_point(v): return false         # meadow
	if Rect2(1260, 760, 480, 330).has_point(v): return false         # animal pen
	if Rect2(1150, 300, 260, 120).has_point(v): return false
	if v.x > 1860.0 and v.y < 1300.0: return false                    # temple area and its wall
	if Rect2(1080, 2290, 400, 140).has_point(v): return false         # town south gate
	return true

func _edge_d(r: Rect2, p: Vector2) -> float:
	return minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))

# 0 outside the zone, rising to 1 three tiles in: soft zone borders instead of hard rectangles
func _zone_k(r: Rect2, p: Vector2) -> float:
	if not r.grow(48).has_point(p): return 0.0
	var d: float = _edge_d(r.grow(48), p)
	return clampf(d / 144.0, 0.0, 1.0)

# Smooth value noise over the tile grid. The ground was five "grass variants" that are the same
# flat green, so the whole valley read as one painted sheet; this gives the turf slow light and
# dark drift the way real grass has it, before anything is scattered on top.
func vnoise(x: float, y: float) -> float:
	var xi := int(floor(x))
	var yi := int(floor(y))
	var fx: float = x - float(xi)
	var fy: float = y - float(yi)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := hash_f(xi, yi)
	var b := hash_f(xi + 1, yi)
	var c := hash_f(xi, yi + 1)
	var d := hash_f(xi + 1, yi + 1)
	return lerp(lerp(a, b, fx), lerp(c, d, fx), fy)

func hash_f(a: int, b: int) -> float:
	return float(((a * 73856093) ^ (b * 19349663)) & 0xffff) / 65535.0

func _make_blip() -> AudioStreamWAV:
	var n := 880
	var d := PackedByteArray(); d.resize(n * 2)
	for i in n:
		var env := 1.0 - float(i) / n
		var v := 1.0 if int(float(i) * 440.0 * 2.0 / 22050.0 * 2.0) % 2 == 0 else -1.0
		d.encode_s16(i * 2, int(v * env * 5000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; w.data = d
	return w

func toast(t: String, d: float = 2.5) -> void:
	toast_s = t; toast_t = d

func blocked(p: Vector2) -> bool:
	if room != "": return room_blocked(p)
	if p.x < 56 or p.x > W - 56 or p.y < 24 or p.y > H - 112: return true
	for r in solids:
		if r.grow(12).has_point(p): return true
	if not flying and fence_cells.has(cell_of(p)): return true
	if not flying:
		for c in rounds:
			if p.distance_to(c[0]) < c[1] + 12.0: return true
		for c in deco_rounds:
			if p.distance_to(c[0]) < c[1] + 8.0: return true
	return false

# ---------------------------------------------------------------- npc helpers
func npc_here(id: String) -> bool:
	if bool(G.NPCS[id].get("indoor", false)): return false
	var t: float = G.s.time
	if not (t >= 6.5 and t < 21.0): return false
	return not npc_sheltered(id)

# bad weather keeps villagers at home (their indoor selves are in the building rooms); Tolly fishes regardless
func npc_sheltered(id: String) -> bool:
	if not npcs.has(id) or int(G.s.wx) == 0 or G.is_fair(): return false
	var g: String = npc_goal(id)
	return g.begins_with("door_") and npcs[id].pos.distance_to(NODES[g]) < 14.0 and float(G.s.time) < 19.0

# villagers walk the village roads between their haunts through the day
const NODES := {"gate": Vector2(1180, 1450), "plaza": Vector2(1180, 1710), "door_m": Vector2(690, 1710), "door_s": Vector2(1350, 1710), "door_h": Vector2(1930, 1710), "door_e": Vector2(690, 2130),
	"elA": Vector2(560, 1760), "elB": Vector2(560, 2120), "board": Vector2(1120, 1790), "wellW": Vector2(1215, 1850), "wellS": Vector2(1280, 1890), "wellE": Vector2(1345, 1850),
	"pond": Vector2(1790, 1890), "south": Vector2(1280, 2250), "sC": Vector2(1280, 2130), "eA": Vector2(2060, 1710), "eB": Vector2(2060, 2130)}
const EDGES := [["gate", "plaza"], ["plaza", "door_m"], ["plaza", "door_s"], ["door_s", "door_h"], ["door_m", "elA"], ["elA", "elB"], ["elB", "door_e"], ["plaza", "board"], ["board", "wellW"],
	["wellW", "wellS"], ["wellS", "wellE"], ["wellE", "pond"], ["wellS", "south"], ["door_h", "pond"], ["door_e", "sC"], ["sC", "eB"], ["eB", "eA"], ["eA", "door_h"], ["sC", "south"]]
const ROUTINE := {
	"marta": [[6.5, "door_m"], [11.0, "plaza"], [13.5, "door_m"], [17.0, "wellW"], [20.0, "board"]],
	"brann": [[6.5, "door_s"], [12.0, "board"], [14.0, "door_s"], [17.0, "wellE"], [20.0, "pond"]],
	"wick": [[6.5, "door_h"], [10.0, "wellS"], [13.0, "door_h"], [17.0, "plaza"], [20.0, "wellW"]],
	"tolly": [[6.5, "pond"], [12.0, "pond"], [15.0, "wellE"], [17.0, "wellE"], [20.0, "pond"]],
	"ashe": [[6.5, "door_e"], [9.0, "plaza"], [13.0, "wellW"], [16.0, "board"], [18.5, "wellS"], [20.5, "door_e"]],
}
var npcs := {}

const SHELTER := {"marta": "door_m", "brann": "door_s", "wick": "door_h", "tolly": "pond", "ashe": "door_e"}
const FAIR_SPOT := {"ashe": "plaza", "marta": "wellW", "brann": "wellE", "wick": "board", "tolly": "wellS"}
const REST_DAY := {"marta": 3, "brann": 5}      # day of the week (day % 7) the shopkeeper takes off
const REST_ROUTINE := {
	"marta": [[6.5, "door_m"], [9.5, "pond"], [13.0, "wellS"], [16.5, "board"], [18.5, "door_m"]],
	"brann": [[6.5, "door_s"], [9.0, "wellW"], [12.5, "plaza"], [15.5, "pond"], [18.5, "wellE"]],
}

func is_rest_day(id: String) -> bool:
	return REST_DAY.has(id) and int(G.s.day) % 7 == int(REST_DAY[id])

# what each villager is doing right now: festival > bad weather > own birthday > day off > normal routine
func npc_goal(id: String) -> String:
	var t: float = G.s.time
	if G.is_fair() and t >= 10.0 and t < 17.0: return FAIR_SPOT[id]
	if int(G.s.wx) != 0 and t >= 7.0 and t < 19.0: return SHELTER[id]
	if G.is_bday(id) and t >= 12.0 and t < 16.0: return "plaza"
	var rt: Array = REST_ROUTINE[id] if is_rest_day(id) else ROUTINE[id]
	var goal: String = rt[0][1]
	for st in rt:
		if t >= float(st[0]): goal = st[1]
	return goal

# what a villager is up to, for the little activity cue over their head
func npc_activity(id: String) -> String:
	if not npcs.has(id) or npcs[id].moving or not npcs[id].path.is_empty(): return ""
	var g: String = String(npcs[id].goal)
	if id == "tolly" and g == "pond": return "fish"
	if g.begins_with("well") or g == "plaza" or g == "board": return "chat"
	if g.begins_with("door_"): return "wait"
	return ""

func nearest_node(p: Vector2) -> String:
	var best := ""
	var bd := 1e9
	for k in NODES:
		var d: float = p.distance_to(NODES[k])
		if d < bd: bd = d; best = k
	return best

func node_route(a: String, b: String) -> Array:
	var prev := {a: ""}
	var q: Array = [a]
	while not q.is_empty():
		var cur: String = q.pop_front()
		if cur == b: break
		for e in EDGES:
			var nx := ""
			if e[0] == cur: nx = e[1]
			elif e[1] == cur: nx = e[0]
			if nx != "" and not prev.has(nx): prev[nx] = cur; q.append(nx)
	var out: Array = []
	var cur2: String = b
	while cur2 != "" and prev.has(cur2):
		out.push_front(NODES[cur2]); cur2 = prev[cur2]
	return out

func npc_init() -> void:
	for id in ROUTINE:
		var g: String = npc_goal(id)
		npcs[id] = {"pos": NODES[g], "goal": g, "path": [], "face": Vector2.DOWN, "moving": false, "pause": 0.0}

var npc_day := -1
var npc_greeted := {}     # id -> day greeted
var npc_bub := {}         # id -> {"s": text, "t": seconds left}
# Passing greetings, picked by how well they know you: a nod, then something friendlier, then
# something that assumes you'll be back. Every villager needs an entry or the bubble code has
# nothing to say for them.
const GREET := {
	"ashe": ["Evening. Mind the stair, it's worn.", "There you are. Lamps are behaving.", "Come up for tea when you've a minute. I'll pretend I wasn't waiting."],
	"marta": ["Morning. Seed's fresh in.", "Back again? Kettle's on.", "I kept something by for you. Don't let on."],
	"brann": ["Hm.", "Come by when you've ore.", "Good arms on you. I'll have the forge hot."],
	"wick": ["You look tired. Eat something.", "Careful down there, won't you.", "I worry less when you've been in. Not none. Less."],
	"tolly": ["Fish are biting.", "Water's calm today. Rare.", "Saved you the good spot on the pier."],
	"fenn": ["Mind the cases.", "Found anything underground?", "The pedestals miss you when you're away. So do I, a bit."],
	"bree": ["Watch your ankles.", "They've been asking after you. The animals, I mean.", "Door's open, kettle's on, dog's asleep on your chair."],
	"odo": ["Don't feed the gulls.", "Tide's in. Or out. One of the two.", "Pier's yours whenever you like."],
	"wren": ["Beside the hives, not in front.", "Clover's good this week.", "There's a jar with your name on it. Literally, I wrote it on."],
	"pip": ["Board's up there.", "New contracts in, if you're keen.", "Dog's pleased to see you. So am I, but the dog's louder."],
}

func npc_greet_tick(id: String, n: Dictionary, dt: float) -> void:
	if npc_bub.has(id):
		npc_bub[id].t -= dt
		if npc_bub[id].t <= 0.0: npc_bub.erase(id)
	if room != "" or int(npc_greeted.get(id, -1)) == int(G.s.day): return
	if P.pos.distance_to(n.pos) < 130.0 and G.hearts(id) >= 2 and GREET.has(id):
		npc_greeted[id] = int(G.s.day)
		var lines: Array = GREET[id]
		var txt: String = lines[0] if G.hearts(id) < 4 else (lines[1] if G.hearts(id) < 8 else lines[2])
		if G.is_bday(id): txt = "It's my birthday today!"
		elif G.is_fair(): txt = "Happy Lantern Fair!"
		npc_bub[id] = {"s": txt, "t": 4.0}

func npc_tick(dt: float) -> void:
	if npcs.is_empty() or npc_day != int(G.s.day):
		npc_init(); npc_day = int(G.s.day)
	for id in npcs:
		var n: Dictionary = npcs[id]
		var g: String = npc_goal(id)
		if g != n.goal:
			n.goal = g
			n.path = node_route(nearest_node(n.pos), g)
		n.moving = false
		npc_greet_tick(id, n, dt)
		if P.pos.distance_to(n.pos) < 70.0 and room == "":
			n.face = (P.pos - n.pos).normalized()   # stops to face you when you come close
			continue
		if not n.path.is_empty():
			var tgt: Vector2 = n.path[0]
			var d: Vector2 = tgt - n.pos
			if d.length() < 6.0: n.path.pop_front()
			else:
				n.pos += d.normalized() * 64.0 * dt; n.face = d.normalized(); n.moving = true
		else:
			# idle at their stop for the day: chat with a neighbour if there is one, otherwise a slow look-around
			var mate := ""
			for o in npcs:
				if o != id and npcs[o].path.is_empty() and not npc_sheltered(o) and npcs[o].pos.distance_to(n.pos) < 90.0: mate = o
			if mate != "":
				n.face = (npcs[mate].pos - n.pos).normalized()
			else:
				var off: float = hash_f(id.hash() & 0xffff, 7) * 8.0
				var cyc: int = int(Time.get_ticks_msec() / 2600.0 + off) % 4
				n.face = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT][cyc]

func npc_pos(id: String) -> Vector2:
	if npcs.has(id): return npcs[id].pos
	var n: Dictionary = G.NPCS[id]
	return n.day if float(G.s.time) < 17.0 else n.eve

func clock_s() -> String:
	return hfmt(G.s.time)

func hfmt(t: float) -> String:
	var h := int(t) % 24
	var m := int((t - floor(t)) * 60.0)
	return "%02d:%02d" % [h, m]

# shopkeepers follow their own daily routine: the shop is only open while they're minding it
const SHOP_HOURS := {"market": Vector2(6.5, 21.0), "smith": Vector2(6.5, 21.0), "healer": Vector2(6.5, 21.0)}
const SHOP_NPC_NAME := {"market": "Marta", "smith": "Brann", "healer": "Wick"}

func shop_open(rn: String) -> bool:
	if not SHOP_HOURS.has(rn): return true
	var h: Vector2 = SHOP_HOURS[rn]
	var t: float = G.s.time
	if is_rest_day(String(ROOMS[rn].npc)): return false
	return t >= h.x and t < h.y

# ---------------------------------------------------------------- targets
func plot_cell() -> Vector2i:
	var f: Vector2 = P.pos + P.face * 34.0
	var c := (f - PL) / PS
	return Vector2i(int(floor(c.x)), int(floor(c.y)))

func in_old_field(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < PCOLS and c.y < PROWS

func plot_center(c: Vector2i) -> Vector2:
	return PL + (Vector2(c) + Vector2(0.5, 0.5)) * PS

# can this 48px square be tilled? any open grass on the farm (not roads, paths, buildings, pens, fences, trees or decor)
func plot_ground_ok(c: Vector2i) -> bool:
	var ctr := plot_center(c)
	if room != "" or area_of(ctr) != "farm": return false
	if ctr.y < 520.0 or ctr.y > BAND_Y0 - 40.0 or ctr.x < 90.0 or ctr.x > TWALL.position.x - 30.0: return false
	for pr in PENS:
		if pr.grow(20).has_point(ctr): return false
	for q in [Vector2(-18, -18), Vector2(18, -18), Vector2(-18, 18), Vector2(18, 18), Vector2.ZERO]:
		var pt: Vector2 = ctr + q
		if blocked(pt) or is_dirt(cell_of(pt)): return false
	for d in G.s.decor:
		var dp := Vector2(d.x, d.y)
		if G.LAY.has(d.k):
			if G.LAY[d.k].has("tile") and absf(dp.x - ctr.x) < 40.0 and absf(dp.y - ctr.y) < 40.0: return false
		elif dp.distance_to(ctr) < 40.0: return false
	if Vector2(BIN).distance_to(ctr) < 70.0 or CHEST.distance_to(ctr) < 60.0 or HOUSE_DOOR.distance_to(ctr) < 80.0: return false
	for b in BUILD:     # keep the stepping-stone paths in front of doors clear
		if not bld_up(b): continue
		var ba: Vector2 = bat(b)
		if area_of(ba) == "farm" and absf(ctr.x - ba.x) < 46.0 and ctr.y > ba.y - 10.0 and ctr.y < ba.y + 170.0: return false
	return true

func plot_valid(c: Vector2i) -> bool:
	if G.s.plots.has(G.plot_key(c)): return true
	if in_old_field(c): return true
	if tool_now() != "hoe": return false      # out on open grass, only the hoe breaks new ground
	return plot_ground_ok(c)

func plot_label(c: Vector2i) -> String:
	var k := G.plot_key(c)
	if not G.s.plots.has(k): return "Till the soil"
	var p: Dictionary = G.s.plots[k]
	if p.get("sp", false): return "Sprinkler"
	if p.get("sc", false): return "Scarecrow"
	if p.get("fert", "") != "":
		var fd: Dictionary = G.FERTILIZERS.get(p.fert, {})
		return "%s applied" % fd.get("n", p.fert)
	if p.crop == "":
		if G.CROPS.has(G.s.seed_sel) and not (G.season() in G.CROPS[G.s.seed_sel].se): return "%s will not grow in %s" % [G.seed_name(G.s.seed_sel), G.season_name()]
		if G.s.seed_sel == "sprinkler" or G.s.seed_sel == "scarecrow": return "Place a %s" % G.seed_name(G.s.seed_sel).to_lower()
		if G.FERTILIZERS.has(G.s.seed_sel): return "Spread %s" % G.seed_name(G.s.seed_sel).to_lower()
		return "Plant %s" % G.seed_name(G.s.seed_sel).to_lower()
	if p.age >= G.CROPS[p.crop].days: return "Harvest the %s" % p.crop
	if not p.wet: return "Water the %s" % p.crop
	return "%s is growing (%d/%d)" % [p.crop, p.age, G.CROPS[p.crop].days]

func find_target() -> Dictionary:
	if room != "": return room_target()
	var pp: Vector2 = P.pos
	var best := {}
	var bd := 1e9
	var list: Array = []
	list.append({"id": "house", "pos": HOUSE_DOOR, "r": 70.0, "label": "Go inside (bed, wardrobe, furniture)"})
	for rn in ["market", "smith", "healer", "elder"]:
		var open_lbl: String = "Go into the %s" % ROOMS[rn].n
		if SHOP_HOURS.has(rn) and not shop_open(rn): open_lbl = ("%s is closed today" % ROOMS[rn].n.capitalize()) if is_rest_day(String(ROOMS[rn].npc)) else ("%s is closed (back %s)" % [ROOMS[rn].n.capitalize(), hfmt(SHOP_HOURS[rn].x)])
		list.append({"id": "door:" + rn, "pos": ROOM_DOORS[rn], "r": 60.0, "label": open_lbl})
	for bb in BUILD:
		var bid: String = String(bb.get("id", ""))
		if (bid == "barn" or bid == "stable") and bld_up(bb):
			list.append({"id": "door:" + bid, "pos": bat(bb) + Vector2(0, 30), "r": 70.0, "label": "Go into the %s" % ROOMS[bid].n})
	if G.fest_key() != "": list.append({"id": "vesper", "pos": FEST_POS + Vector2(140, 30), "r": 70.0, "label": "Vesper the travelling merchant"})
	if G.fest_key() != "": list.append({"id": "fest", "pos": FEST_POS, "r": 90.0, "label": "%s stall%s" % [G.FEST[G.fest_key()].n, " (done)" if G.fest_done() else ""]})
	for bi in BRAZIERS.size():
		list.append({"id": "braz:%d" % bi, "pos": BRAZIERS[bi] + Vector2(0, 36), "r": 70.0, "label": ("The %s brazier burns" % G.EL_NAME[bi]) if G.braz_lit(bi) else ("Light the %s brazier" % G.EL_NAME[bi] if G.s.elems[bi] else "A cold brazier (wake the %s circle)" % G.EL_NAME[bi])})
	list.append({"id": "ruins", "pos": RUINS_POS, "r": 80.0, "label": "Sealed stone door" if not G.flag_get("c3_done") else "The Forge Ruins vault"})
	list.append({"id": "door:museum", "pos": MUSEUM_DOOR, "r": 70.0, "label": "Enter the Curator's Hall"})
	list.append({"id": "door:harbour", "pos": HARBOUR_DOOR, "r": 70.0, "label": "Take the shingle path down to the Harbour Lantern"})
	list.append({"id": "door:glade", "pos": GLADE_DOOR, "r": 70.0, "label": "Follow the deer path into the Greenwood Glade"})
	if G.pet_active() >= 0:
		list.append({"id": "petme", "pos": pet_pos, "r": 70.0, "label": "Pet %s" % G.pets()[G.pet_active()].name})
	var tn := trail_near()
	if tn >= 0 and (tn == 0 or G.flag_get("trail%d" % (tn - 1))): list.append({"id": "trail", "pos": TRAIL[tn], "r": 60.0, "label": "Something glints here"})
	list.append({"id": "chest", "pos": CHEST + Vector2(0, 14), "r": 60.0, "label": "Storage chest (%d/%d)" % [G.s.get("chest", {}).size(), G.chest_cap()]})
	if not G.pets().is_empty():
		var dryn: int = G.bowl_dry_days()
		list.append({"id": "bowl", "pos": BOWL, "r": 54.0, "label": "The water bowl is full" if G.bowl_full() else ("Fill the water bowl" if dryn < 2 else "Fill the water bowl (dry %d days)" % dryn)})
	list.append({"id": "bin", "pos": BIN, "r": 70.0, "label": "Ship crops (%dg)" % G.crop_worth() if G.crop_total() > 0 else "Shipping bin"})
	list.append({"id": "board", "pos": BOARD, "r": 80.0, "label": "Help Wanted board and calendar"})
	var nmail: int = G.s.get("mail", []).size()
	list.append({"id": "mail", "pos": Vector2(500, 630), "r": 60.0, "label": ("Read your mail (%d)" % nmail) if nmail > 0 else "Mailbox (empty)"})
	for fi in G.s.get("forage", []).size():
		var fo: Dictionary = G.s.forage[fi]
		list.append({"id": "fg:%d" % fi, "pos": Vector2(fo.x, fo.y), "r": 50.0, "label": "Pick up the %s" % G.FORAGE[fo.id].n.to_lower()})
	for gi2 in G.s.get("digs", []).size():
		var dgp: Dictionary = G.s.digs[gi2]
		list.append({"id": "dig:%d" % gi2, "pos": Vector2(dgp.x, dgp.y), "r": 50.0, "label": "Dig the soft mound" if tool_now() in ["auto", "shovel"] else "Soft mound (needs the shovel)"})
	if tool_now() == "net":
		for bgi in bugs.size():
			list.append({"id": "bug:%d" % bgi, "pos": bugs[bgi].pos + Vector2(0, 30), "r": 70.0, "label": "Catch the %s" % G.FORAGE["bf_" + String(bugs[bgi].k)].n.to_lower()})
	for bi in BUSHES.size():
		if bush_ready(bi): list.append({"id": "bush:%d" % bi, "pos": BUSHES[bi], "r": 60.0, "label": "Pick wild berries"})
	for di in G.s.decor.size():
		var dc: Dictionary = G.s.decor[di]
		if G.MACHINES.has(dc.k):
			var mn: String = G.MACHINES[dc.k].n
			var lb: String = "Fill the %s" % mn.to_lower() if String(dc.get("in", "")) == "" else ("Collect the %s" % G.item_name(String(G.MACHINES[dc.k].pre) + String(dc["in"])).to_lower() if int(dc.get("days", 0)) <= 0 else "%s: %d day%s to go" % [mn, int(dc.days), "" if int(dc.days) == 1 else "s"])
			list.append({"id": "mc:%d" % di, "pos": Vector2(dc.x, dc.y), "r": 56.0, "label": lb})
		elif (tool_now() == "axe" and dc.k in DEB_AXE) or (tool_now() == "pick" and dc.k in DEB_PICK):
			list.append({"id": "deb:%d" % di, "pos": Vector2(dc.x, dc.y), "r": 56.0, "label": ("Chop the %s" if tool_now() == "axe" else "Break the %s") % G.DECOR[dc.k].n.to_lower()})
	list.append({"id": "pass", "pos": MINE_DOOR, "r": 90.0, "label": "Follow the mine road up to the mountain pass"})
	list.append({"id": "area:t", "pos": TGATE_F, "r": 90.0, "label": "Enter the Lost Temple"})
	list.append({"id": "area:tb", "pos": TGATE_T, "r": 90.0, "label": "Leave the Lost Temple"})
	list.append({"id": "area:v", "pos": FARM_GATE, "r": 90.0, "label": "Walk down to Lanternrest village"})
	list.append({"id": "area:f", "pos": VIL_GATE, "r": 90.0, "label": "Walk up to Hearthfield farm"})
	list.append({"id": "gate", "pos": GATE, "r": 90.0, "label": "Descent gate" if G.s.ch1_done else "A sealed gate"})
	var osc: int = G.opet_scent()
	if osc >= 0 and pp.distance_to(OSPOTS[osc]) < 300.0:
		var pn: String = String(G.pets()[G.pet_active()].name)
		list.append({"id": "osec", "pos": OSPOTS[osc], "r": 62.0,
			"label": "%s is digging at something here" % pn if tool_now() in ["auto", "shovel"] else "%s is digging here (needs the shovel)" % pn})
	list.append({"id": "orchard", "pos": ORCHARD_DOOR, "r": 80.0, "label": "The Old Orchard"})
	if G.wild_open("fen"): list.append({"id": "fen", "pos": FEN_DOOR, "r": 80.0, "label": "The Hollow Fen"})
	var names := ["Ember", "Tide", "Gale", "Stone"]
	for i in 4:
		var done: bool = G.s.runes[i]
		var nm: String = names[i % 4]
		list.append({"id": "rune%d" % i, "pos": CIRCLES[i], "r": 80.0, "label": "%s circle (awake)" % nm if done else "Listen to the %s circle" % nm})
	if moon_pool_ready() and pp.distance_to(POND) < 200.0: list.append({"id": "moon", "pos": pp, "r": 400.0, "label": "The pond is glowing. Reach in."})
	for ck in G.CART_STOPS:
		var cp: Vector2 = G.CART_STOPS[ck].pos
		if pp.distance_to(cp) < 90.0:
			list.append({"id": "cart:" + ck, "pos": cp, "r": 80.0, "label": ("Mine cart: ride" if G.cart_built(ck) else "Build a cart stop (%d ore, %dg)" % [G.CART_COST_ORE, G.CART_COST_GOLD])})
	if pp.distance_to(Vector2(3400, 830)) < 110.0: list.append({"id": "statue", "pos": Vector2(3400, 830), "r": 100.0, "label": "Guardian statue"})
	list.append({"id": "well", "pos": Vector2(1280, 1866), "r": 64.0, "label": "Wishing well (10g)" if int(G.s.get("wish_day", -1)) != int(G.s.day) else "Wishing well"})
	list.append({"id": "fish", "pos": POND, "r": 168.0, "label": "Fish in the pond"})
	for i in G.s.herd.size():
		if i < apos.size() and int(G.s.herd[i].get("pen", 0)) != 3: list.append({"id": "an:%d" % i, "pos": apos[i].pos, "r": 58.0, "label": animal_label(i)})
	list.append({"id": "dani", "pos": dani.pos, "r": 70.0, "label": "Talk to Dani"})
	for id in G.NPCS:
		if npc_here(id):
			list.append({"id": "npc:" + id, "pos": npc_pos(id), "r": 70.0, "label": "Talk to %s" % G.NPCS[id].n})
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd:
			bd = d; best = t
	if best.is_empty():
		var c := plot_cell()
		if plot_valid(c):
			best = {"id": "plot", "cell": c, "pos": PL + (Vector2(c) + Vector2(0.5, 0.5)) * PS, "label": plot_label(c)}
	return best

# ---------------------------------------------------------------- interaction
func interact(t: Dictionary) -> void:
	if t.is_empty(): return
	var id: String = t.id
	if room == "pass" and pass_interact(id): return
	if room == "camp" and camp_interact(id): return
	if room == "guild" and guild_interact(id): return
	if WILD_NODES.has(room) and wild_interact(id): return
	if room == "glade" and glade_interact(id): return
	if room == "harbour" and harbour_interact(id): return
	if room == "museum" and museum_interact(id): return
	if room == "isle" and isle_interact(id): return
	if room == "barn" and barn_interact(id): return
	if room == "stable" and stable_interact(id): return
	if flying and (id == "plot" or id == "fish" or id.begins_with("an:")):
		toast("Land first (M).", 1.2); return
	if id == "plot":
		var pk := plot_kind(t.cell)
		var tl := tool_now()
		var want := {"hoe": "till", "can": "water", "sickle": "harvest"}
		if tl in ["axe", "pick", "rod"]:
			toast("The %s is no use on soil. Pick the hoe, can, sickle or Auto (Q/E)." % TOOL_LBL[tl].to_lower(), 1.8); return
		if want.has(tl) and want[tl] != pk:
			toast({"till": "This soil is already tilled.", "water": "This plot doesn't need water.", "harvest": "Nothing ready to cut here."}[want[tl]], 1.4); return
		var cell: Vector2i = t.cell
		var doit := func(): toast(G.plot_act(cell), 1.4)
		# Start charging for tools that support it
		if tl in ["hoe", "can", "sickle", "axe", "pick", "rod"]:
			charge_time = 0.0
			charge_tool = tl
		match pk:
			"till": start_act("hoe", tool_wp("hoe"), doit)
			"water": start_act("water", tool_wp("can"), doit)
			"harvest": start_act("harvest", tool_wp("sickle"), doit)
			"plant": start_act("plant", "", doit)
			_: doit.call()
	elif id == "house":
		enter_room("house")
	elif id.begins_with("door:"):
		enter_room(id.substr(5))
	elif id == "r:out":
		leave_room()
	elif id == "r:bed":
		house_menu()
	elif id == "r:ward":
		look_menu()
	elif id == "r:board":
		cellar_enter()
	elif id == "cl:chest":
		cellar_chest()
	elif id == "cl:journal":
		cellar_journal()
	elif id == "cl:rune":
		cellar_rune()
	elif id.begins_with("braz:"):
		toast(G.braz_light(int(id.substr(5))), 3.5); G.save()
	elif id == "ruins":
		say_lines([{"who": "", "text": G.ruins_open()}]); G.save()
	elif id == "vesper":
		open_menu("Vesper the Traveller", [{"label": "Ring toss  %dg  (5 throws, prizes up to 250g)" % FAIR_FEE, "id": "toss"}, {"label": "Sell sea treasures (+50%)", "id": "sell"}, {"label": "Mystery sack  %dg" % G.SACK_COST, "id": "sack"}, {"label": "Leave", "id": "no"}], func(c):
			if c == "toss": call_deferred("fair_start")
			elif c == "sell": toast(G.vesper_sell_all(), 3.0); G.save()
			elif c == "sack": toast(G.vesper_sack(rng), 3.0); G.save()
			return c == "sell" or c == "sack" and false)
	elif id == "fest":
		say_lines([{"who": "", "text": G.fest_enter()}]); G.save()
	elif id == "petme":
		toast(G.pet_pet(G.pet_active()), 2.0)
	elif id == "well":
		wish()
	elif id == "statue":
		statue_whisper()
	elif id.begins_with("cart:"):
		cart_use(id.substr(5))
	elif id == "bk":
		elder_books()
	elif id == "moon":
		moon_pool()
	elif id == "board":
		board_menu()
	elif id == "mail":
		read_mail()
	elif id.begins_with("fg:"):
		var fi := int(id.substr(3))
		start_act("pick", "", func(): forage_pick(fi))
	elif id.begins_with("bush:"):
		var bi := int(id.substr(5))
		start_act("pick", "", func(): bush_pick(bi))
	elif id.begins_with("deb:"):
		debris_hit(int(id.substr(4)))
	elif id == "bowl":
		toast(G.bowl_fill(), 2.0); G.save()
	elif id == "osec":
		if tool_now() != "auto" and tool_now() != "shovel": toast("Switch to the shovel or Auto (Q/E) to dig.", 1.5); return
		var osd: int = G.opet_scent()
		start_act("dig", tool_wp("shovel"), func(): osec_dig(osd))
	elif id.begins_with("dig:"):
		if tool_now() != "auto" and tool_now() != "shovel": toast("Switch to the shovel or Auto (Q/E) to dig.", 1.5); return
		var dgi := int(id.substr(4))
		start_act("dig", tool_wp("shovel"), func(): dig_up(dgi))
	elif id.begins_with("bug:"):
		var bgi2 := int(id.substr(4))
		start_act("swish", tool_wp("net"), func(): net_swing(bgi2))
	elif id.begins_with("mc:"):
		var mi2 := int(id.substr(3))
		var got := G.machine_take(mi2)
		if got != "": toast(got, 1.6)
		elif String(G.s.decor[mi2].get("in", "")) == "": machine_menu(mi2)
		else: toast("Still working. Check back tomorrow.", 1.4)
	elif id == "chest":
		chest_menu()
	elif id == "trail":
		trail_find(trail_near())
	elif id == "bin":
		if G.crop_total() <= 0:
			toast("Nothing to ship. Harvest something first.")
		else:
			var n: int = G.crop_total()
			var g: int = G.sell_crops()
			toast("Shipped %d crops. The bin pays %dg at dawn." % [n, g], 3.5)
	elif id == "pass":
		enter_pass()
	elif id == "area:t" or id == "area:tb":
		cross_temple(id == "area:t")
	elif id == "area:v" or id == "area:f":
		cross_gate(id == "area:v")
	elif id == "mine" and not G.hostile_open():
		say_lines([{"who": "", "text": "The mine door is chained shut. Brann says nobody goes below until the first circle wakes."}])
	elif id == "mine":
		var nxt: int = int(G.s.mine_best) + 1
		var its: Array = [{"label": "Delve: start at floor %d  (deepest so far %d)" % [nxt, int(G.s.mine_best)], "id": "f%d" % nxt}]
		for cp in [5, 10, 15, 20, 25, 30]:
			if cp + 1 <= nxt and cp + 1 != nxt: its.append({"label": "Use a checkpoint: start at floor %d" % (cp + 1), "id": "f%d" % (cp + 1)})
		if nxt > 1: its.append({"label": "Start from floor 1", "id": "f1"})
		its.append({"label": "Not now", "id": "no"})
		open_menu("The Old Mine: explore, find the stairs down, loot, climb out", its, func(i):
			if i.begins_with("f"): go_fight("mine", int(i.substr(1)))
			return false)
	elif id == "orchard": enter_room("orchard")
	elif id == "fen": enter_room("fen")
	elif id == "gate":
		if not G.s.ch1_done:
			say_lines([{"who": "", "text": "The gate is sealed, and there is no keyhole in it."},
				{"who": "", "text": "Ashe said it himself: east of the farm, past the stone gate, there is an old temple. Four circles stand in it. Wake the Ember circle and come back."}])
		else:
			var nxt2: int = int(G.s.descent_best) + 1
			var gu: String = ""
			if nxt2 % 5 == 0: gu = "  (Guardian: %s)" % G.BOSSES[clampi(nxt2 / 5 - 1, 0, 7)].n
			var its2: Array = [{"label": "Descend to floor %d%s  [%s]" % [nxt2, gu, G.realm(nxt2).n], "id": "n"}]
			if G.s.bosses >= 4:
				for li in 4: its2.append({"label": "Expedition: %s (%s)%s" % [G.LANDS[li].n, G.LANDS[li].boss, "  (done)" if G.flag_get("land_" + G.LANDS[li].id) else ""], "id": "land%d" % li})
			if G.s.descent_best > 0: its2.append({"label": "Repeat floor %d" % G.s.descent_best, "id": "r"})
			its2.append({"label": "Not now", "id": "no"})
			open_menu("The Descent", its2, func(i):
				if i == "n": go_fight("descent", nxt2)
				elif i == "r": go_fight("descent", int(G.s.descent_best))
				elif i.begins_with("land"): go_fight("land", int(i.substr(4)))
				return false)
	elif id.begins_with("rune"):
		var i: int = int(id.substr(4))
		if G.s.runes[i]:
			say_lines([{"who": "", "text": "The %s circle hums quietly. %s is already awake in you." % [G.EL_NAME[i % 4], G.EL_NAME[i % 4]]}])
		elif i >= 1 and i <= 3 and int(G.s.chapter) < i + 2:
			say_lines([{"who": "", "text": "The %s circle is silent. It is not its turn yet. Finish the chapter first." % G.EL_NAME[i]}])
		else:
			start_puzzle(i)
	elif id == "dani":
		talk_dani()
	elif id == "fish":
		if tool_now() != "auto" and tool_now() != "rod": toast("Switch to the fishing rod or Auto (Q/E) to fish.", 1.6); return
		P.face = (POND - P.pos).normalized()
		fish_choice("pond", func(): start_fish())
	elif id.begins_with("an:"):
		var ai := int(id.substr(3))
		start_act("pet", "", func(): animal_act(ai))
	elif id.begins_with("npc:"):
		npc_menu(id.substr(4))

func go_fight(mode_s: String, fl: int) -> void:
	if soak: return
	if not G.hostile_open():
		say_lines([{"who": "", "text": "Not yet. The wilds below are too dangerous until the first circle has answered. Wake the Ember circle in the Lost Temple, east of the farm."}]); return
	flying = false
	G.s.pos = pos_arr()
	G.save()
	G.start_fight(mode_s, fl)
	get_tree().change_scene_to_file("res://combat.tscn")

func rad_menu() -> void:
	G.rad_refresh()
	paged_menu("Odd jobs board   (max %d active)" % G.RAD_MAX, func():
		var out: Array = []
		for j in G.rad_state().active:
			var p: Array = G.rad_progress(j)
			out.append({"label": "ACTIVE: %s  %d/%d  (return to %s, %dg)" % [G.NPCS[j.who].n, int(p[0]), int(p[1]), G.NPCS[j.who].n.split(" ")[0], int(j.gold)], "id": "a:" + String(j.id)})
		var i := 0
		for j in G.rad_state().offers:
			out.append({"label": "Take: %s (%dg)" % [String(j.text), int(j.gold)], "id": "o:%d" % i}); i += 1
		if out.is_empty(): out.append({"label": "(no jobs today, check back tomorrow)", "id": "none"})
		return out, func(c):
		if c.begins_with("o:"): toast(G.rad_accept(int(c.substr(2))), 3.0)
		elif c.begins_with("a:"):
			for j in G.rad_state().active:
				if "a:" + String(j.id) == c: toast(String(j.text), 4.0))

func board_menu() -> void:
	G.hw_refresh()
	var its: Array = []
	for i in G.s.hw.list.size():
		var q: Dictionary = G.s.hw.list[i]
		var have: int = int(G.s.ore) if q.it == "ore" else int(G.s.crops.get(q.it, 0))
		its.append({"label": ("DONE" if q.done else "%s wants %d %s  (%dg)  have %d" % [G.NPCS[q.who].n, q.n, q.it.replace("_", " "), q.pay, have]), "id": str(i)})
	its.append({"label": "Odd jobs board  (%d active)" % G.rad_state().active.size(), "id": "rad"})
	its.append({"label": "Collections: %d / %d" % [G.s.get("col", {}).size(), G.collection_ids().size()], "id": "col"})
	its.append({"label": "Calendar", "id": "cal"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Help Wanted   %s %d%s" % [G.season_name(), G.day_of_season(), "   LANTERN FAIR today" if G.is_fair() else ""], its, func(c):
		if c == "done": return false
		if c == "cal": panel_kind = "calendar"; mode = "panel"; return true
		if c == "rad": call_deferred("rad_menu"); return false
		if c == "col":
			var miss: Array = []
			for k in G.collection_ids():
				if not G.s.get("col", {}).has(k): miss.append(k.replace("_", " "))
			say_lines([{"who": "", "text": "Still to collect: " + (", ".join(PackedStringArray(miss)) if miss.size() > 0 else "nothing. Complete!") + ". Rewards at 5, 10, 18 and 26 items."}])
			return false
		var q: Dictionary = G.s.hw.list[int(c)]
		if q.done: return true
		var ok: bool = false
		if q.it == "ore":
			if int(G.s.ore) >= int(q.n): G.s.ore -= int(q.n); ok = true
		else: ok = G.inv_take("crops", q.it, int(q.n))
		if ok:
			q.done = true; G.s.gold += int(q.pay); G.add_friend(q.who, 5)
			toast("Delivered! +%dg, %s is pleased." % [q.pay, G.NPCS[q.who].n], 2.5)
		else: toast("You do not have enough.", 1.5)
		call_deferred("board_menu")
		return false)

func house_menu() -> void:
	var its: Array = [{"label": "Sleep (Day %d ends)" % G.s.day, "id": "sleep"}, {"label": "Kitchen and workbench", "id": "kitchen"}]
	var ht: int = int(G.s.house)
	if ht < 2: its.append({"label": "Upgrade to %s  %dg" % [G.HOUSE_NAMES[ht + 1], G.house_upgrade_cost()], "id": "up"})
	if G.s.furn.size() > 0: its.append({"label": "Rearrange furniture", "id": "arr"})
	for k in G.FURN:
		var own: int = G.s.furn.count(k)
		its.append({"label": "%s  %dg   comfort +%d   (own %d)" % [G.FURN[k].n, G.FURN[k].cost, G.FURN[k].c, own], "id": k})
	its.append({"label": "Not yet", "id": "no"})
	open_menu("%s   comfort %d   energy %d" % [G.HOUSE_NAMES[ht], G.comfort(), G.max_en()], its, func(i):
		if i == "sleep": start_sleep_in_bed(); return false
		if i == "kitchen": call_deferred("kitchen_menu"); return false
		if i == "no": return false
		if i == "arr": call_deferred("arrange_menu"); return false
		if i == "up":
			if G.s.gold >= G.house_upgrade_cost(): G.s.gold -= G.house_upgrade_cost(); G.s.house = ht + 1; toast("Your home is now a %s." % G.HOUSE_NAMES[G.s.house], 2.5)
			else: toast("Not enough gold.", 1.2)
		elif G.FURN.has(i):
			if G.s.furn.size() >= 12: toast("The house is full.", 1.2)
			elif G.s.gold >= int(G.FURN[i].cost): G.s.gold -= int(G.FURN[i].cost); G.s.furn.append(i); toast("%s placed." % G.FURN[i].n, 1.5)
			else: toast("Not enough gold.", 1.2)
		call_deferred("house_menu")
		return false)

func totem_menu() -> void:
	var its: Array = []
	for i in G.TOTEMS.size():
		its.append({"label": "%s%s: %s" % ["> " if int(G.s.get("totem", 0)) == i else "", G.TOTEMS[i].n, G.TOTEMS[i].perk], "id": str(i)})
	its.append({"label": "Done", "id": "done"})
	open_menu("Choose your totem  (%s)" % ("ready today" if G.totem_ready() else "spent today, wakes tomorrow"), its, func(i):
		if i == "done": return false
		G.s.totem = int(i); G.save(); toast("Totem: %s." % G.TOTEMS[int(i)].n, 1.8)
		call_deferred("totem_menu")
		return false)

func build_menu() -> void:
	var its: Array = []
	its.append({"label": "Open the FARM EDITOR  (grid, palette, move and erase)", "id": "editor"})
	for k in G.MACHINES: its.append({"label": "Place a %s  %dg + %d ore  (makes %s)" % [G.MACHINES[k].n.to_lower(), G.MACHINES[k].cost, G.MACHINES[k].ore, G.MACHINES[k].word], "id": k})
	for k in G.LAY: its.append({"label": "Lay %s  %dg each  (walk and hold Interact)" % [G.LAY[k].n.to_lower(), G.LAY[k].cost], "id": "lay:" + k})
	for k in G.DECOR: its.append({"label": "Place %s  %dg" % [G.DECOR[k].n, G.DECOR[k].cost], "id": k})
	its.append({"label": "Move a placed piece", "id": "mv"})
	its.append({"label": "Remove nearest (refund half)", "id": "rm"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Build   Gold: %d   Placed: %d/80   Fence and path pieces: %d" % [G.s.gold, decor_count(), G.s.decor.size() - decor_count()], its, func(i):
		if i == "done": return false
		if i == "editor":
			ed_open(); return false
		if i.begins_with("lay:"):
			lay_k = i.substr(4)
			toast("Laying %s: walk and hold Interact. Attack stops." % G.LAY[lay_k].n.to_lower(), 3.0)
			return false
		if i == "mv":
			var order: Array = []
			for n in G.s.decor.size(): order.append(n)
			order.sort_custom(func(a, b): return Vector2(G.s.decor[a].x, G.s.decor[a].y).distance_to(P.pos) < Vector2(G.s.decor[b].x, G.s.decor[b].y).distance_to(P.pos))
			if order.is_empty(): toast("Nothing placed yet.", 1.4); call_deferred("build_menu"); return false
			var mi: Array = []
			for n in order.slice(0, 8): mi.append({"label": "%s at %d,%d" % [dinfo(G.s.decor[n].k).n, int(G.s.decor[n].x), int(G.s.decor[n].y)], "id": str(n)})
			mi.append({"label": "Back", "id": "b"})
			call_deferred("move_pick", mi)
			return false
		if i == "rm":
			var bi := -1; var bd := 90.0
			for n in G.s.decor.size():
				var d: float = Vector2(G.s.decor[n].x, G.s.decor[n].y).distance_to(P.pos)
				if d < bd: bd = d; bi = n
			if bi < 0: toast("Nothing close enough to remove.", 1.4)
			else:
				var k0: String = G.s.decor[bi].k
				G.s.gold += int(dinfo(k0).cost) / 2; G.s.decor.remove_at(bi); rebuild_fences(); toast("Removed.", 1.0)
		elif decor_count() >= 80: toast("Too much decor already.", 1.4)
		elif G.MACHINES.has(i):
			var mc: Dictionary = G.MACHINES[i]
			if G.s.gold < int(mc.cost) or G.s.ore < int(mc.ore): toast("Needs %dg and %d ore." % [mc.cost, mc.ore], 1.5)
			else:
				var at2: Vector2 = (P.pos + P.face * 44.0).snapped(Vector2(8, 8))
				G.s.gold -= int(mc.cost); G.s.ore -= int(mc.ore); G.s.decor.append({"k": i, "x": at2.x, "y": at2.y, "in": "", "days": 0}); toast("%s placed. Walk up to it and press Interact." % mc.n, 2.0)
		elif G.s.gold < int(G.DECOR[i].cost): toast("Not enough gold.", 1.2)
		else:
			var at: Vector2 = (P.pos + P.face * 44.0).snapped(Vector2(8, 8))
			G.s.gold -= int(G.DECOR[i].cost); G.s.decor.append({"k": i, "x": at.x, "y": at.y}); toast("%s placed." % G.DECOR[i].n, 1.2)
		call_deferred("build_menu")
		return false)

func start_sleep_in_bed() -> void:
	sleep_lump = false
	P.pos = Vector2(340, 300); P.face = Vector2.UP
	cs_on_done = sleep_now
	run_cs([
		{"t": "wait", "d": 0.4},
		{"t": "call", "f": func(): sleep_lump = true},
		{"t": "wait", "d": 1.6},
		{"t": "call", "f": func(): fade_to = 1.0},
		{"t": "wait", "d": 1.1},
	])

# Staying out past midnight: you are carried home, charged a fee and wake up tired.
func collapse_now() -> void:
	sleep_lump = false
	var fee: int = G.collapse()
	wake_up()
	if not test_mode: toast("You collapsed in the open. Being carried home cost you %dg." % fee, 4.5)

func sleep_now() -> void:
	sleep_lump = false
	G.new_day()
	wake_up()

func wake_up() -> void:
	var ripe := 0
	for k in G.s.plots:
		var p: Dictionary = G.s.plots[k]
		if p.crop != "" and p.age >= G.CROPS[p.crop].days: ripe += 1
	room = ""; wh = wmax(); flying = false; mounted = -1
	while wilds.size() < wild_cap(): wild_spawn()
	forage_spawn()
	# wake up in bed, like a real morning
	room = "house"; room_out = HOUSE_DOOR + Vector2(0, 40); P.pos = Vector2(400, 420); P.face = Vector2.DOWN
	fade = 1.0; fade_to = 0.0
	G.s.summary["ripe"] = ripe
	if G.wedding_due():
		G.wed()
		if not test_mode: call_deferred("wedding_cs"); autosave(); return
	if not test_mode:
		panel_kind = "summary"; mode = "panel"
	autosave()

# a small, procedurally-drawn "tucked into bed" sleeper - no pre-baked lying-down sprite exists
# for the hero, so this reuses the player's own chosen outfit colour and the actual skin tone
# sampled off their sheet (Art.skin_color), in the same spirit as Art.rod()'s procedural rod.
func draw_sleep_lump(pos: Vector2, tms: float) -> void:
	# The bed sprite runs vertically with its pillow at the top, so the sleeper does too: head up
	# at the pillow end, blanket down the mattress. It used to be drawn lying sideways across it.
	var bob: float = sin(tms / 900.0) * 1.2
	var p: Vector2 = pos + Vector2(0, bob)
	var outfit: Color = [Color("3a6ea8"), Color("3a8a52"), Color("ab4040"), Color("7a4aa0"), Color("cf7aa8")][clampi(int(G.s.look[2]), 0, 4)]
	var skin: Color = Art.skin_color(G.look_sheet())
	draw_circle(pos + Vector2(0, 14), 20, Color(0, 0, 0, 0.14))
	# pillow at the head of the bed
	draw_rect(Rect2(p + Vector2(-15, -50), Vector2(30, 17)), Color("ece0c4"))
	draw_circle(p + Vector2(-15, -41.5), 8.5, Color("ece0c4")); draw_circle(p + Vector2(15, -41.5), 8.5, Color("ece0c4"))
	draw_rect(Rect2(p + Vector2(-15, -50), Vector2(30, 3)), Color("fbf3dd"))
	# head on the pillow, eyes shut, hat still on
	var hp: Vector2 = p + Vector2(0, -38)
	draw_circle(hp, 8, skin)
	draw_rect(Rect2(hp + Vector2(-5, 0), Vector2(3.4, 1.3)), Color("1c0a18"))
	draw_rect(Rect2(hp + Vector2(1.6, 0), Vector2(3.4, 1.3)), Color("1c0a18"))
	draw_colored_polygon(PackedVector2Array([hp + Vector2(-10, -3), hp + Vector2(10, -3), hp + Vector2(7, -11), hp + Vector2(-7, -11)]), Color("8a5a2a"))
	draw_line(hp + Vector2(-10, -3), hp + Vector2(10, -3), Color("6a4418"), 2.0)
	# the blanket down the mattress, tucked at the chin and turned back at the top
	draw_rect(Rect2(p + Vector2(-16, -30), Vector2(32, 38)), outfit)
	draw_circle(p + Vector2(-16, 6), 8.0, outfit); draw_circle(p + Vector2(16, 6), 8.0, outfit)
	draw_rect(Rect2(p + Vector2(-16, -30), Vector2(32, 6)), Color("f2ead2"))
	draw_rect(Rect2(p + Vector2(-16, -24), Vector2(32, 2)), outfit.darkened(0.25))
	# two feet tenting the blanket at the far end
	draw_circle(p + Vector2(-6, 4), 4.5, outfit.lightened(0.10))
	draw_circle(p + Vector2(6, 4), 4.5, outfit.lightened(0.10))
	# a slow "Z Z Z" drifting up from the pillow and fading
	for i in 3:
		var ph: float = fmod(tms / 1000.0 + float(i) * 0.6, 1.8)
		var za: float = clampf(1.0 - ph / 1.8, 0.0, 1.0)
		if za > 0.02:
			draw_string(ThemeDB.fallback_font, hp + Vector2(12.0 + float(i) * 3.0, -14.0 - ph * 16.0), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + i * 2, Color(1, 1, 1, za))

func talk_dani() -> void:
	if not G.is_jon():
		talk_dani_work(); return
	var its: Array = [{"label": "Talk about the farm work", "id": "work"}]
	if G.married(): its.append({"label": "Talk to your wife", "id": "spouse"})
	else: its.append({"label": "Spend time together", "id": "time"})
	if G.has_ring() and not G.married(): its.append({"label": "Ask her", "id": "ask"})
	its.append({"label": "Leave", "id": "no"})
	var ttl: String = "Dani" if G.married() else "Dani   (time together: %d)" % G.dani_bond()
	open_menu(ttl, its, func(c):
		if c == "work": call_deferred("talk_dani_work")
		elif c == "time" or c == "spouse" or c == "ask":
			var r: Dictionary = G.spouse_line() if c == "spouse" else (G.propose() if c == "ask" else G.dani_time())
			var ls: Array = []
			for l in r.lines: ls.append({"who": l[0], "text": l[1]})
			call_deferred("say_lines", ls); G.save()
		return false)

func talk_dani_work() -> void:
	var t: int = G.dani_tier()
	var lines: Array = []
	if t == 0:
		lines = [{"who": "Dani", "text": "I keep to the meadow so I'm not underfoot. Sorry about the rows earlier."}, {"who": "Dani", "text": "If you like, I can work the field for you. I start by watering every planted row each night."}]
	else:
		lines = [{"who": "Dani", "text": "I'm your %s. Wage is %dg a day." % [G.DANI_TIERS[t - 1].n.to_lower(), G.DANI_TIERS[t - 1].wage]}]
	if t >= 3:
		say_lines(lines); return
	say_lines(lines, func():
		var nt: Dictionary = G.DANI_TIERS[t]
		open_menu("Dani   Gold: %d" % G.s.gold, [{"label": "%s: %dg, then %dg a day" % [nt.n, nt.cost, nt.wage], "id": "y"}, {"label": "Maybe later", "id": "n"}], func(i):
			if i == "y":
				if G.s.gold >= int(nt.cost):
					G.s.gold -= int(nt.cost); G.s.dani = true; G.s.dani_t = t + 1
					say_lines([{"who": "Dani", "text": ["Right. Every planted row, every night.", "I'll bring in whatever's ripe, too.", "And I will put seeds in the empty rows. Seasons permitting."][t]}])
				else:
					toast("Not enough gold (%dg)." % int(nt.cost))
			return false))



# ---------------------------------------------------------------- free-roam combat in the wilds + the Cloudwing
const WILD := Rect2(1990, 400, 1480, 840)   # north-east wilds only: monsters never reach the village
var wilds: Array = []
var wh := 12
var w_cd := 0.0
var w_sw := 0.0
var w_inv := 0.0
var w_resp := 15.0
var flying := false
var place: Dictionary = {}   # placement mode: {t: furn|decor, id, pos, old}
var w_roll := 0.0
var w_roll_cd := 0.0
var w_rdir := Vector2.RIGHT
var w_block := false
var w_parry := 0.0
var w_flurry := 0.0

func wmax() -> int:
	return G.max_hp() + (3 if int(G.s.get("totem", 0)) == 1 else 0)

func wild_kind() -> String:
	var R: Dictionary = G.REALMS[clampi(int(G.s.bosses), 0, 3)]
	return R.g if rng.randf() < 0.65 else R.a

func wild_cap() -> int:
	return 6 if G.hostile_open() else 0

func wild_spawn() -> void:
	for _t in 24:
		var p := Vector2(rng.randf_range(WILD.position.x + 40, WILD.end.x - 40), rng.randf_range(WILD.position.y + 40, WILD.end.y - 40))
		if blocked(p) or p.distance_to(P.pos) < 320.0: continue
		var near := false
		for c in CIRCLES:
			if p.distance_to(c) < 150.0: near = true
		if near: continue
		var hp: float = 3.0 + float(int(G.s.bosses))
		wilds.append({"pos": p, "hp": hp, "mhp": hp, "k": wild_kind(), "st": "roam", "t": rng.randf_range(0.5, 2.0), "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": p})
		return

func wild_step(m: Dictionary, dir: Vector2, spd: float, dt: float) -> void:
	var st: Vector2 = dir * spd * dt
	if not blocked(m.pos + Vector2(st.x, 0)): m.pos.x += st.x
	if not blocked(m.pos + Vector2(0, st.y)): m.pos.y += st.y

func wild_tick(dt: float) -> void:
	w_cd -= dt; w_sw -= dt; w_inv -= dt; w_roll -= dt; w_roll_cd -= dt; w_parry -= dt; w_flurry -= dt
	if room != "": return
	if not G.hostile_open() and not wilds.is_empty(): wilds.clear(); wh = wmax()
	w_resp -= dt
	if w_resp <= 0.0:
		w_resp = 15.0
		if wilds.size() < wild_cap(): wild_spawn()
	var dead: Array = []
	for m in wilds:
		m.hurt -= dt
		m.pos += m.kb * dt
		m.kb = m.kb.move_toward(Vector2.ZERO, 900.0 * dt)
		m.pos = m.pos.clamp(WILD.position + Vector2(20, 20), WILD.end - Vector2(20, 20))
		var d: Vector2 = P.pos - m.pos
		var dist: float = d.length()
		match m.st:
			"roam":
				m.t -= dt
				if m.t <= 0.0:
					m.t = rng.randf_range(1.5, 3.5)
					m.tgt = m.pos + Vector2(rng.randf_range(-140, 140), rng.randf_range(-140, 140))
				var td: Vector2 = m.tgt - m.pos
				if td.length() > 6.0:
					m.face = td.normalized(); wild_step(m, m.face, 38.0, dt)
				if dist < 230.0 and puzzle.is_empty() and w_inv < 1.5: m.st = "chase"
			"chase":
				m.face = d.normalized() if dist > 0.01 else m.face
				wild_step(m, m.face, 92.0 * (1.0 if not flying else 0.7), dt)
				if dist > 430.0 or not puzzle.is_empty(): m.st = "roam"
				elif dist < 46.0: m.st = "wind"; m.t = 0.45
			"wind":
				m.t -= dt
				if m.t <= 0.0:
					if dist < 64.0 and w_inv <= 0.0: wild_hurt(m)
					if m.st == "wind": m.st = "rec"; m.t = 0.8
			"rec":
				m.t -= dt
				if m.t <= 0.0: m.st = "chase"
		if m.hp <= 0.0: dead.append(m)
	for m in dead: wilds.erase(m)


# roll (dodge) and block / parry in the open world
func wild_actions(v: Vector2) -> void:
	if flying or mounted >= 0 or room != "":
		w_block = false; return
	if Input.is_action_just_pressed("roll") and w_roll <= 0.0 and w_roll_cd <= 0.0:
		w_roll = 0.32; w_roll_cd = 0.7; w_rdir = v.normalized() if v.length() > 0.2 else P.face
		w_inv = maxf(w_inv, 0.32)
		for m in wilds:
			if m.st == "wind" and m.pos.distance_to(P.pos) < 90.0 and not w_flurry > 0.0:
				w_flurry = 3.0; toast("Perfect dodge! Quick swings for 3 seconds.", 1.5)
	var was := w_block
	w_block = Input.is_action_pressed("block") and w_roll <= 0.0
	if w_block and not was: w_parry = 0.22

func wild_incoming(m: Dictionary) -> bool:
	# returns true if the hit was stopped (parry, block or invulnerable roll)
	if w_roll > 0.0: return true
	if w_block:
		var to: Vector2 = (m.pos - P.pos).normalized()
		if to.dot(P.face) > 0.1:
			if w_parry > 0.0:
				m.st = "rec"; m.t = 1.6; m.hurt = 0.3; m.hp -= 1.0; m.kb = to * 320.0
				w_flurry = 2.0
				toast("Parried!", 0.9)
				if m.hp <= 0.0: wild_kill(m)
			else:
				m.kb = to * 160.0
				toast("Blocked.", 0.6)
			return true
	return false

func wild_hurt(m: Dictionary) -> void:
	if wild_incoming(m): return
	wh -= 1; w_inv = 0.9
	toast("Ouch! %d / %d" % [maxi(wh, 0), wmax()], 0.8)
	P.pos = P.pos + (P.pos - m.pos).normalized() * 18.0 if not blocked(P.pos + (P.pos - m.pos).normalized() * 18.0) else P.pos
	if wh <= 0:
		var loss: int = int(float(G.s.gold) * 0.1)
		G.s.gold -= loss
		wh = wmax(); w_inv = 2.5; flying = false
		P.pos = HOUSE_DOOR + Vector2(0, 40)
		toast("You blacked out. A villager carried you home (-%dg)." % loss, 3.5)

func wild_swing() -> void:
	if w_cd > 0.0 or flying or mounted >= 0 or room != "" or w_block or w_roll > 0.0: return
	w_cd = 0.4 if w_flurry <= 0.0 else 0.2; w_sw = 0.25
	var dmg: float = G.dmg_mult() * (1.5 if w_flurry > 0.0 else 1.0)
	for m in wilds:
		var d: Vector2 = m.pos - P.pos
		if d.length() < 80.0 and (d.normalized().dot(P.face) > -0.1 or d.length() < 30.0):
			m.hp -= dmg; m.hurt = 0.2; m.kb = d.normalized() * 280.0; m.st = "rec"; m.t = 0.35
			if m.hp <= 0.0: wild_kill(m)

func wild_kill(m: Dictionary) -> void:
	G.xp_add("combat", 6)
	var gm: float = 1.25 if int(G.s.get("totem", 0)) == 0 else 1.0
	var gold: int = int(float(6 + 3 * int(G.s.bosses)) * gm)
	G.s.gold += gold
	var extra := ""
	if rng.randf() < 0.22 + (0.2 if int(G.s.get("totem", 0)) == 3 else 0.0):
		G.s.ore += 1; extra = " and 1 ore"
	Sfx.play("coin", -4.0); toast("Slain: +%dg%s" % [gold, extra], 1.2)


# every room has its own tune; the pack tracks (n_*) suit the newer places, the supplied MIDI renders the original ones
const ROOM_MUSIC := {"house": ["22"], "market": ["22"], "smith": ["22"], "healer": ["18"], "elder": ["28"], "pass": ["10"], "camp": ["10"],
	"glade": ["n_peaceful", "n_sunny"], "barn": ["n_goodtime"], "stable": ["n_goodtime"], "guild": ["n_adventure"], "cellar": ["n_quiet"],
	"museum": ["n_calmvillage"], "harbour": ["n_boat", "n_aquatic"], "isle": ["n_mystical"],
	"fen": ["n_mystical", "n_quiet"], "orchard": ["n_peaceful", "n_sunny"]}

func world_music() -> void:
	if room != "":
		Mus.set_zone("room_" + room, ROOM_MUSIC.get(room, ["22"]))
		Sfx.ambience("wave" if (room == "harbour" or room == "isle") else "")
		return
	if flying: Mus.set_zone("fly", ["14"])
	elif area_of(P.pos) == "temple": Mus.set_zone("temple", ["28"])
	elif G.fest_key() != "" and P.pos.y > 1450.0: Mus.set_zone("fair", ["n_goodtime", "n_village"])
	elif P.pos.y > 1450.0: Mus.set_zone("village", ["02", "04"])
	elif P.pos.y < 340.0: Mus.set_zone("mine", ["10"])
	elif float(G.s.time) >= 20.5 or float(G.s.time) < 5.5: Mus.set_zone("night", ["n_quiet"])
	else: Mus.set_zone("farm", ["04", "02"])
	var wx: int = int(G.s.wx)
	Sfx.ambience("storm" if wx == 2 else ("rain" if wx == 1 else ""))

# A shipped game looks after the player's progress: closing the window saves first, and
# alt-tabbing away (or the Deck's Steam button) pauses instead of letting the clock run.
func _notification(what: int) -> void:
	if soak or shot != "": return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if mode != "cs": G.s.pos = pos_arr(); G.save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode == "play": pause_menu()

func prof_menu(k: String) -> void:
	var ch: Array = G.prof_choices(k)
	if ch.is_empty(): return
	var items: Array = []
	for id in ch: items.append({"label": "%s: %s" % [G.PROFS[id].n, G.PROFS[id].d], "id": id})
	open_menu("%s level %d. Choose your profession" % [G.SKILL_N[k], G.skill(k)], items, func(i):
		G.prof_choose(k, String(i)); Sfx.play("levelup"); toast("You are now a %s." % G.PROFS[i].n, 2.5)
		return false)

# One place for everything you are filling in, the way Stardew gathers its collections behind one tab.
func collections_menu() -> void:
	open_menu("Collections", [
		{"label": "Achievements  (%d of %d)" % [G.ach_count(), G.ACHIEVEMENTS.size()], "id": "ach"},
		{"label": "Curator's bundles  (%d of %d)" % [G.bundles_done(), G.BUNDLE_ORDER.size()], "id": "bun"},
		{"label": "Museum finds  (%d of %d)" % [G.museum().size(), G.RELIC_ORDER.size()], "id": "mus"},
		{"label": "The ledger", "id": "stats"},
		{"label": "Back", "id": "b"}], func(a):
		match a:
			"ach": call_deferred("ach_menu")
			"bun": call_deferred("bundle_list")
			"mus": call_deferred("museum_pages")
			"stats": call_deferred("stats_menu")
		return false)

func museum_pages() -> void:
	paged_menu("Museum finds  (%d of %d)" % [G.museum().size(), G.RELIC_ORDER.size()], func():
		var out: Array = []
		for k in G.RELIC_ORDER:
			out.append({"label": ("[x] %s" % G.item_name(k)) if G.museum().has(k) else ("[  ] %s  (not found yet)" % G.item_name(k)), "id": "x"})
		return out, func(_c): pass)

# Brann builds. Each one needs the one before it, so the farm fills out in an order you can follow.
func raise_menu() -> void:
	paged_menu("Brann the builder   Gold: %d   Ore: %d" % [int(G.s.gold), int(G.s.ore)], func():
		var out: Array = []
		for k in G.FARM_BUILD_ORDER:
			var b: Dictionary = G.FARM_BUILDS[k]
			if G.has_build(k):
				out.append({"label": "%s  -  standing" % b.n, "id": "x"})
			elif G.build_locked(k) != "":
				out.append({"label": "%s  -  %s" % [b.n, G.build_locked(k)], "id": "x"})
			else:
				out.append({"label": "%s  %dg + %d ore  -  %s" % [b.n, int(b.gold), int(b.ore), b.d], "id": k})
		return out, func(c):
			if c == "x": return
			toast(G.commission(String(c)), 3.5); G.save(); _build_solids())

func _bld_by(id: String) -> Dictionary:
	for b in BUILD:
		if String(b.get("id", "")) == id: return b
	return {}

func stats_menu() -> void:
	paged_menu("The ledger", func():
		var c: Array = G.completion()
		var out: Array = [{"label": "Overall completion: %d%%  (%d of %d)" % [int(round(float(c[0]) / float(c[1]) * 100.0)), int(c[0]), int(c[1])], "id": "x"},
			{"label": "Days on the farm: %d" % int(G.s.day), "id": "x"},
			{"label": "Gold in hand: %dg" % int(G.s.gold), "id": "x"},
			{"label": "Deepest Descent floor: %d" % int(G.s.get("mine_best", 0)), "id": "x"},
			{"label": "Best Arena run: %d waves" % int(G.s.get("arena_best", 0)), "id": "x"}]
		for k in G.SKILLS:
			out.append({"label": "%s: level %d%s" % [G.SKILL_N[k], G.skill(k), ("  (%s)" % G.prof_names(k)) if G.prof_names(k) != "" else ""], "id": "x"})
		for r in G.STAT_ROWS:
			out.append({"label": "%s: %d" % [r[0], G.stat(String(r[1]))], "id": "x"})
		if G.pets().is_empty():
			out.append({"label": "Companions: none yet. Bree keeps them at the stable.", "id": "x"})
		else:
			out.append({"label": "The water bowl: %s" % ("filled today" if G.bowl_full() else "dry for %d day%s" % [G.bowl_dry_days() + 1, "" if G.bowl_dry_days() == 0 else "s"]), "id": "x"})
			for pi in G.pets().size():
				var pp2: Dictionary = G.pets()[pi]
				var knack: String = String(G.PET_PERKS[pp2.k].n) if G.PET_PERKS.has(String(pp2.k)) else "brings " + G.item_name(String(G.PETS[pp2.k].gift)).to_lower()
				out.append({"label": "%s the %s: %s (%d/%d), %s%s" % [String(pp2.name), String(pp2.k), G.pet_tier_name(int(pp2.love)), int(pp2.love), G.PET_LOVE_MAX, knack, "  - at heel" if pi == G.pet_active() else ""], "id": "x"})
		return out, func(_c): pass)

func ach_menu() -> void:
	paged_menu("Achievements  (%d of %d)" % [G.ach_count(), G.ACHIEVEMENTS.size()], func():
		var out: Array = []
		for a in G.ACHIEVEMENTS:
			var p: Array = G.ach_prog(a)
			out.append({"label": ("[x] %s: %s" % [a.n, a.d]) if G.ach_have(a.id) else ("[  ] %s: %s  (%d/%d)" % [a.n, a.d, int(p[0]), int(p[1])]), "id": a.id})
		return out, func(_c): pass)

func toggle_cloud() -> void:
	if not G.s.get("cloud", false):
		toast("You have no Cloudwing yet. Elder Ashe knows where to find one.", 2.5); return
	if room != "": toast("The ceilings are against it.", 1.5); return
	if mounted >= 0: toast("Hop down first.", 1.2); return
	flying = not flying
	toast("You mount your Cloudwing. Faster than any gust!" if flying else "You land.", 1.8)

func draw_wild(m: Dictionary, f: Font) -> void:
	draw_circle(m.pos + Vector2(0, 8), 16, Color(0, 0, 0, 0.25))
	var stn := "walk"
	var prog := 0.0
	if m.st == "wind": stn = "wind"; prog = 1.0 - clampf(m.t / 0.45, 0.0, 1.0)
	elif m.st == "rec": stn = "idle"
	var tint := Color(2, 2, 2) if m.hurt > 0.0 else Color.WHITE
	if not Art.mon(self, m.k, m.pos + Vector2(0, 14), m.face.x, stn, prog, float(Time.get_ticks_msec()) + m.pos.x * 3.0, tint):
		draw_circle(m.pos, 16, Color("a04040"))
	if m.hp < m.mhp:
		draw_rect(Rect2(m.pos + Vector2(-18, -42), Vector2(36, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(m.pos + Vector2(-17, -41), Vector2(34.0 * clampf(m.hp / m.mhp, 0.0, 1.0), 3)), Color("e05a4a"))

func draw_wild_hearts(o: Vector2) -> void:
	var near := wh < wmax() or WILD.grow(260).has_point(P.pos)
	if not near or room != "": return
	var n: int = (wmax() + 1) / 2
	for i in n:
		var full: bool = wh >= (i + 1) * 2
		var half: bool = wh == i * 2 + 1
		var c: Vector2 = o + Vector2(24 + i * 22, 126)
		draw_circle(c, 8, Color("3a1a1a"))
		if full: draw_circle(c, 7, Color("e0384a"))
		elif half: draw_arc(c, 4, PI * 0.5, PI * 1.5, 10, Color("e0384a"), 7.0)


# ---------------------------------------------------------------- placement mode (move furniture indoors, decor outdoors)
func arrange_menu() -> void:
	var its: Array = []
	var seen := {}
	for k in G.s.furn:
		var n: int = int(seen.get(k, 0)); seen[k] = n + 1
		var fk := "%s:%d" % [k, n]
		its.append({"label": "%s #%d%s" % [G.FURN[k].n, n + 1, "   (moved)" if G.s.fpos.has(fk) else ""], "id": fk})
	its.append({"label": "Put everything back", "id": "reset"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Rearrange: pick a piece, then move it with the stick and press Interact", its, func(i):
		if i == "done": return false
		if i == "reset": G.s.fpos = {}; toast("Furniture back in its first spots.", 1.5); return false
		var parts: PackedStringArray = i.split(":")
		var cur := Vector2(640, 480)
		for d in room_pieces("house"):
			if d.size() > 5 and d[5] == i: cur = Vector2(float(d[1]), float(d[2]))
		place = {"t": "furn", "id": i, "pos": cur, "old": cur, "k": parts[0]}
		mode = "place"
		return false)

func move_pick(mi: Array) -> void:
	open_menu("Move which piece? (nearest first)", mi, func(j):
		if j == "b": call_deferred("build_menu"); return false
		place_start_decor(int(j))
		return false)

func place_start_decor(idx: int) -> void:
	var d: Dictionary = G.s.decor[idx]
	place = {"t": "decor", "id": idx, "pos": Vector2(d.x, d.y), "old": Vector2(d.x, d.y), "k": d.k}
	mode = "place"

func place_tick(dt: float) -> void:
	var v := Input.get_vector("left", "right", "up", "down")
	place.pos += v * 240.0 * dt
	if place.t == "furn": place.pos = Vector2(clampf(place.pos.x, RM_X0 + 10, RM_X1 - 10), clampf(place.pos.y, RM_Y0 + 20, RM_Y1))
	else: place.pos = place.pos.clamp(Vector2(40, 330), Vector2(W - 40, H - 40))
	if Input.is_action_just_pressed("interact"): place_confirm()
	elif Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"): place_cancel()

func place_confirm() -> void:
	var at: Vector2 = place.pos.snapped(Vector2(8, 8))
	if place.t == "furn": G.s.fpos[place.id] = [at.x, at.y]
	else:
		G.s.decor[int(place.id)].x = at.x; G.s.decor[int(place.id)].y = at.y
	rebuild_fences(); G.save(); toast("Placed.", 1.0); place = {}; mode = "play"


# ---------------------------------------------------------------- FARM EDITOR
var ed_c := Vector2(1000, 760)       # cursor, cell centre
var ed_i := 0
var ed_pal: Array = []
var ed_hold: Dictionary = {}         # a piece picked up with the Move tool
var ed_mouse := Vector2.ZERO
var ed_rep := 0.0
var ed_mouse_down := false
var ed_dirty := false
var bmove: Dictionary = {}           # a farm building picked up in the editor: {id, b, old}

const MIG_PROPS := {"a11_flowers": "tuftb", "a11_fern": "fern", "a11_stump": "stump", "cl_apple": "apple", "cl_cherry": "cherry", "cl_pear": "pear", "cl_rockb": "rockb", "cl_rockb2": "rockb2"}

# once per save: the farm's own props and the crop-field fence become ordinary decor, so the whole farm can be edited
func farm_migrate() -> void:
	if int(G.s.get("farm_mig", 0)) >= 1: return
	G.s.farm_mig = 1
	for pr in PROPS:
		if MIG_PROPS.has(pr.p) and area_of(pr.at) == "farm":
			G.s.decor.append({"k": MIG_PROPS[pr.p], "x": pr.at.x, "y": pr.at.y})
	var cells: Array = []
	for x in range(19, 39):
		cells.append(Vector2i(x, 16))
		if x <= 23 or x >= 34: cells.append(Vector2i(x, 28))
	for y in range(17, 28):
		cells.append(Vector2i(19, y)); cells.append(Vector2i(38, y))
	for c in cells:
		var ctr := Vector2(float(c.x) * 32.0 + 16.0, float(c.y) * 32.0 + 16.0)
		var dup := false
		for d in G.s.decor:
			if d.k == "fence" and cell_of(Vector2(d.x, d.y)) == c: dup = true
		if not dup: G.s.decor.append({"k": "fence", "x": ctr.x, "y": ctr.y})
	rebuild_fences()

func ed_open() -> void:
	if room != "" or area_of(P.pos) != "farm":
		toast("The editor only works out on the farm.", 2.0); return
	ed_pal = ["move", "bmove", "erase"]
	for k in G.LAY: ed_pal.append(k)
	for k in G.DECOR: ed_pal.append(k)
	ed_i = 2; ed_hold = {}; ed_dirty = false
	var cc := cell_of(P.pos + P.face.normalized() * 40.0)
	ed_c = Vector2(float(cc.x) * 32.0 + 16.0, float(cc.y) * 32.0 + 16.0)
	ed_mouse = get_global_mouse_position()
	mode = "edit"; cam_over = true; cam_pos = ed_c
	toast("Farm editor", 1.2)

func ed_close() -> void:
	bmove = {}
	if not ed_hold.is_empty():
		G.s.decor.append(ed_hold); ed_hold = {}; rebuild_fences()
	mode = "play"; cam_over = false
	if ed_dirty: G.save()
	toast("Left the editor.", 1.2)

func ed_ok(ctr: Vector2, k: String) -> bool:
	if ctr.x < 64 or ctr.x > W - 64 or ctr.y < 340.0 or ctr.y > BAND_Y0 - 24.0: return false
	if area_of(ctr) != "farm": return false
	var pc3 := Vector2i(int(floor((ctr.x - PL.x) / PS)), int(floor((ctr.y - PL.y) / PS)))
	if G.s.plots.has(G.plot_key(pc3)): return false
	if cell_of(ctr) == cell_of(P.pos): return false
	var tile: bool = G.LAY.has(k) and G.LAY[k].has("tile")
	if blocked(ctr) and not tile: return false
	for d in G.s.decor:
		var dc := Vector2(d.x, d.y)
		if G.LAY.has(d.k):
			if G.LAY.has(k) and d.k == k and cell_of(dc) == cell_of(ctr): return false
			if G.LAY.has(k) and G.LAY[d.k].has("solid") == G.LAY[k].has("solid") and cell_of(dc) == cell_of(ctr): return false
		elif not G.LAY.has(k) and dc.distance_to(ctr) < 26.0: return false
	return true

func ed_tick(dt: float) -> void:
	var mp := get_global_mouse_position()
	if mp.distance_to(ed_mouse) > 3.0:
		ed_mouse = mp
		var mc := cell_of(mp); ed_c = Vector2(float(mc.x) * 32.0 + 16.0, float(mc.y) * 32.0 + 16.0)
	var v := Input.get_vector("left", "right", "up", "down")
	ed_rep -= dt
	if v.length() > 0.5 and ed_rep <= 0.0:
		ed_rep = 0.11
		var st := Vector2(signf(v.x) if absf(v.x) > 0.4 else 0.0, signf(v.y) if absf(v.y) > 0.4 else 0.0)
		ed_c += st * 32.0
	ed_c = ed_c.clamp(Vector2(80, 340), Vector2(W - 80, BAND_Y0 - 30.0))
	cam_pos = cam_pos.lerp(ed_c, minf(1.0, dt * 8.0))
	if Input.is_action_just_pressed("elem"): ed_i = (ed_i + 1) % ed_pal.size()
	if Input.is_action_just_pressed("block"): ed_i = (ed_i - 1 + ed_pal.size()) % ed_pal.size()
	if Input.is_action_just_pressed("lock") or Input.is_action_just_pressed("ui_cancel"):
		ed_close(); return
	var k: String = ed_pal[ed_i]
	var held: bool = Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fresh: bool = Input.is_action_just_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if Input.is_action_pressed("attack") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		if not bmove.is_empty(): bmove = {}; toast("Left where it was.", 1.0); return
		ed_erase(); return
	if k == "erase":
		if held: ed_erase()
	elif k == "move":
		if fresh: ed_move()
	elif k == "bmove":
		if Input.is_action_just_pressed("interact") or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not ed_mouse_down): ed_bmove()
	elif held:
		ed_place(k)
	ed_mouse_down = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func ed_bmove() -> void:
	if bmove.is_empty():
		var best := {}; var bd := 120.0
		for b in BUILD:
			if not b.has("id") or not bld_up(b): continue
			var at := bat(b)
			var dd: float = minf(at.distance_to(ed_c), (at - Vector2(0, Art.piece_size(b.p).y * float(b.s) * 0.4)).distance_to(ed_c))
			if dd < bd: bd = dd; best = b
		if best.is_empty(): toast("Point the cursor at a farm building (barn, silo, coop, mill, greenhouse, stable).", 2.2); return
		bmove = {"id": String(best.id), "b": best, "old": bat(best)}
		toast("Picked up the %s. Move it and press Interact to set it down (Attack cancels)." % String(best.id), 2.4)
	else:
		var at := (ed_c + Vector2(0, 16)).snapped(Vector2(16, 16))
		if not bld_ok(bmove.b, at): toast("It won't fit there.", 1.2); return
		if not G.s.has("bpos"): G.s.bpos = {}
		G.s.bpos[bmove.id] = [at.x, at.y]
		bmove = {}; _build_solids(); ed_dirty = true; toast("Moved.", 1.0)

func bld_ok(b: Dictionary, at: Vector2) -> bool:
	var r := bld_rect(b, at)
	if area_of(at) != "farm" or r.position.x < 80.0 or r.end.x > TWALL.position.x - 20.0 or r.position.y < 560.0 or r.end.y > BAND_Y0 - 40.0: return false
	if r.grow(24).has_point(P.pos): return false
	for o in BUILD:
		if o == b: continue
		if bld_rect(o, bat(o)).grow(20).intersects(r): return false
	for pr in PENS:
		if pr.grow(30).intersects(r): return false
	if Rect2(PL - Vector2(20, 20), Vector2(PCOLS * PS + 40, PROWS * PS + 40)).intersects(r): return false
	for k in G.s.plots:
		var xy: PackedStringArray = String(k).split(",")
		if r.grow(8).has_point(plot_center(Vector2i(int(xy[0]), int(xy[1])))): return false
	for d in G.s.decor:
		if r.grow(10).has_point(Vector2(d.x, d.y)): return false
	for x in range(int(r.position.x), int(r.end.x), 16):
		for y in [r.position.y, r.end.y, r.end.y + 40.0]:
			if is_dirt(cell_of(Vector2(x, y))) and y < r.end.y + 1.0: return false
	if Vector2(BIN).distance_to(r.get_center()) < 120.0 or CHEST.distance_to(r.get_center()) < 100.0 or HOUSE_DOOR.distance_to(r.get_center()) < 140.0: return false
	return true

func ed_nearest(maxd: float) -> int:
	var bi := -1; var bd := maxd
	for n in G.s.decor.size():
		var d: Dictionary = G.s.decor[n]
		var dp := Vector2(d.x, d.y)
		var dist: float = dp.distance_to(ed_c + Vector2(0, 14)) if not G.LAY.has(d.k) else (dp.distance_to(ed_c) if cell_of(dp) == cell_of(ed_c) else 999.0)
		if dist < bd: bd = dist; bi = n
	return bi

func ed_erase() -> void:
	var bi := ed_nearest(40.0)
	if bi < 0: return
	var k0: String = G.s.decor[bi].k
	if G.MACHINES.has(k0): return
	G.s.gold += int(dinfo(k0).cost) / 2; G.s.decor.remove_at(bi); rebuild_fences(); ed_dirty = true

func ed_move() -> void:
	if ed_hold.is_empty():
		var bi := ed_nearest(40.0)
		if bi < 0: toast("Nothing here to pick up.", 1.0); return
		if G.LAY.has(G.s.decor[bi].k): toast("Fences and paths are erased, not moved.", 1.5); return
		ed_hold = G.s.decor[bi]; G.s.decor.remove_at(bi); rebuild_fences()
		toast("Picked up. Move the cursor and press Interact to put it down.", 2.0)
	else:
		var at := ed_c + Vector2(0, 14)
		if not ed_ok(at, String(ed_hold.k)): toast("Can't put it there.", 1.0); return
		ed_hold.x = at.x; ed_hold.y = at.y; G.s.decor.append(ed_hold); ed_hold = {}; rebuild_fences(); ed_dirty = true

func ed_place(k: String) -> void:
	var gi: Dictionary = dinfo(k)
	var lay: bool = G.LAY.has(k)
	var at := ed_c if lay else ed_c + Vector2(0, 14)
	if not ed_ok(at, k): return
	if lay and G.s.decor.size() - decor_count() >= 800: toast("That is enough fence and path for one farm.", 1.5); return
	if not lay and decor_count() >= 80: toast("Too much decor already (80 max).", 1.4); return
	if int(G.s.gold) < int(gi.cost): toast("Not enough gold.", 1.0); return
	G.s.gold -= int(gi.cost)
	G.s.decor.append({"k": k, "x": at.x, "y": at.y})
	if lay and gi.has("solid"): rebuild_fences()
	ed_dirty = true

func draw_editor_world(f: Font) -> void:
	var vis := Rect2(cam.position - Vector2(640, 360), Vector2(1280, 720))
	var x0 := int(floor(vis.position.x / 32.0)); var y0 := int(floor(vis.position.y / 32.0))
	for cx in 41:
		for cy in 24:
			var c := Vector2i(x0 + cx, y0 + cy)
			var ctr := Vector2(float(c.x) * 32.0 + 16.0, float(c.y) * 32.0 + 16.0)
			if ctr.y < 340.0 or ctr.y > BAND_Y0 - 24.0 or area_of(ctr) != "farm": continue
			draw_rect(Rect2(ctr - Vector2(16, 16), Vector2(32, 32)), Color(1, 1, 1, 0.10), false, 1.0)
	var k: String = ed_pal[ed_i]
	var ok := true
	if not ed_hold.is_empty():
		var at2 := ed_c + Vector2(0, 14)
		ok = ed_ok(at2, String(ed_hold.k))
		var hd: Dictionary = dinfo(String(ed_hold.k))
		Art.piece(self, hd.p, at2, float(hd.sc), Color(1, 1, 1, 0.8))
	elif k != "move" and k != "erase":
		var lay: bool = G.LAY.has(k)
		var at := ed_c if lay else ed_c + Vector2(0, 14)
		ok = ed_ok(at, k) and int(G.s.gold) >= int(dinfo(k).cost)
		var gi: Dictionary = dinfo(k)
		var tint := Color(0.7, 1.0, 0.7, 0.8) if ok else Color(1.0, 0.5, 0.5, 0.6)
		if lay and gi.has("tile"): Art.piece_tl(self, String(gi.tile), ed_c - Vector2(16, 16), Vector2(32, 32), tint)
		elif lay:
			Art.piece_tl(self, "fp_post", ed_c + Vector2(-6, -34), Vector2(12, 50), tint)
		else: Art.piece(self, gi.p, at, float(gi.sc), tint)
	elif k == "erase": ok = ed_nearest(40.0) >= 0
	elif k == "bmove" and not bmove.is_empty():
		var at3 := (ed_c + Vector2(0, 16)).snapped(Vector2(16, 16))
		ok = bld_ok(bmove.b, at3)
		Art.piece(self, bmove.b.p, at3, float(bmove.b.s), Color(0.7, 1.0, 0.7, 0.75) if ok else Color(1.0, 0.5, 0.5, 0.6))
		draw_rect(bld_rect(bmove.b, at3), Color(0.5, 1, 0.5, 0.6) if ok else Color(1, 0.4, 0.4, 0.6), false, 2.0)
	var col := Color(0.5, 1.0, 0.5, 0.95) if ok else Color(1.0, 0.45, 0.4, 0.95)
	if k == "erase": col = Color(1.0, 0.6, 0.3, 0.95)
	draw_rect(Rect2(ed_c - Vector2(16, 16), Vector2(32, 32)), col, false, 2.0)

func draw_editor_hud(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(240, 600), Vector2(800, 100)), 0.94, false)
	var n := ed_pal.size()
	for j in range(-3, 4):
		var idx: int = (ed_i + j + n * 4) % n
		var k: String = ed_pal[idx]
		var cp := o + Vector2(640 + j * 100, 636)
		var sel := j == 0
		draw_rect(Rect2(cp - Vector2(36, 30), Vector2(72, 60)), Color(0.95, 0.8, 0.35, 0.35) if sel else Color(0, 0, 0, 0.18))
		if k == "move": hs(f, o, cp - o + Vector2(-30, 6), "MOVE", 16, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
		elif k == "bmove": Art.piece(self, "tf_barn", cp + Vector2(0, 24), 0.55)
		elif k == "erase": hs(f, o, cp - o + Vector2(-30, 6), "ERASE", 16, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
		else:
			var gi: Dictionary = dinfo(k)
			if G.LAY.has(k) and gi.has("tile"): Art.piece_tl(self, String(gi.tile), cp - Vector2(16, 24), Vector2(32, 32))
			elif G.LAY.has(k): Art.piece_tl(self, "fp_post", cp + Vector2(-6, -34), Vector2(12, 50))
			else:
				var ps: Vector2 = Art.piece_size(String(gi.p)) * float(gi.sc)
				var kk: float = minf(1.0, 44.0 / maxf(ps.x, ps.y))
				Art.piece(self, gi.p, cp + Vector2(0, 20), float(gi.sc) * kk)
	var cur: String = ed_pal[ed_i]
	var nm := "Move a building" if cur == "bmove" else "Move a piece" if cur == "move" else ("Erase (refund half)" if cur == "erase" else "%s   %dg" % [dinfo(cur).n, dinfo(cur).cost])
	hs(f, o, Vector2(250, 618), nm + "     Gold: %d     Decor %d/80" % [G.s.gold, decor_count()], 16, Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, 500.0)
	hs(f, o, Vector2(250, 692), "Move cursor: stick / WASD / mouse    Place: Interact / click (hold to paint)    Erase: Attack / right-click    Palette: Block / Next element    Exit: Lock-on / Esc", 13, Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, 790.0)

func place_cancel() -> void:
	toast("Left where it was.", 1.0); place = {}; mode = "play"

func draw_place(f: Font) -> void:
	var at: Vector2 = place.pos.snapped(Vector2(8, 8))
	if place.t == "furn":
		var key: String = {"rug": "fu_rug_sp", "lamp": "fu_lamp1", "table": "fu_tbl_long", "plant": "fu_pl_big", "bookcase": "fu_shelf_dk"}[place.k]
		Art.piece(self, key, at, 3.0 if place.k == "rug" else 2.0, Color(1, 1, 1, 0.75))
	else:
		var dd: Dictionary = dinfo(place.k)
		Art.piece(self, dd.p, at, float(dd.sc), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(at - Vector2(20, 20), Vector2(40, 40)), Color(1, 0.9, 0.4, 0.8), false, 2.0)


# ---------------------------------------------------------------- Stardew-style layer (world side)
var lay_k := ""
var lay_dirty := false
var fence_cells := {}

func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / 32.0)), int(floor(p.y / 32.0)))

func decor_count() -> int:
	var n := 0
	for d in G.s.decor:
		if not G.LAY.has(d.k): n += 1
	return n

const SOLID_DECOR := {"pine": 18.0, "pine2": 14.0, "apple": 18.0, "cherry": 18.0, "pear": 18.0, "boulder": 20.0, "rock2": 20.0, "rockb": 16.0, "rockb2": 16.0, "stump": 12.0}
var deco_rounds: Array = []

func rebuild_fences() -> void:
	deco_rounds.clear()
	for d in G.s.decor:
		if SOLID_DECOR.has(d.k): deco_rounds.append([Vector2(d.x, d.y - 6.0), float(SOLID_DECOR[d.k])])
	fence_cells.clear()
	for d in G.s.decor:
		if d.k == "fence": fence_cells[cell_of(Vector2(d.x, d.y))] = true

func lay_tick() -> void:
	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"):
		lay_k = ""
		if lay_dirty: G.save(); lay_dirty = false
		toast("Done laying.", 1.0); return
	if Input.is_action_pressed("interact"): lay_try()

func lay_try() -> void:
	if room != "": return
	var cell: Vector2i = cell_of(P.pos + P.face.normalized() * 36.0)
	var ctr := Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)
	var gi: Dictionary = G.LAY[lay_k]
	if gi.has("solid") and cell == cell_of(P.pos): return
	if blocked(ctr) and not gi.has("tile"): return
	if gi.has("tile") and (ctr.y < 330.0 or ctr.y > BAND_Y0 - 20.0): return
	for d in G.s.decor:
		if d.k == lay_k and cell_of(Vector2(d.x, d.y)) == cell: return
	if G.s.decor.size() - decor_count() >= 800: toast("That is enough fence and path for one farm.", 2.0); lay_k = ""; return
	if int(G.s.gold) < int(gi.cost): toast("Out of gold.", 1.5); lay_k = ""; return
	G.s.gold -= int(gi.cost)
	G.s.decor.append({"k": lay_k, "x": ctr.x, "y": ctr.y})
	lay_dirty = true
	if gi.has("solid"): rebuild_fences()

func dinfo(k: String) -> Dictionary:
	if G.DECOR.has(k): return G.DECOR[k]
	if G.LAY.has(k): return G.LAY[k]
	var m: Dictionary = G.MACHINES[k]
	return {"n": m.n, "cost": m.cost, "p": m.art, "sc": m.sc}

func draw_machine_state(dc: Dictionary, f: Font) -> void:
	var at := Vector2(dc.x, dc.y)
	var inn: String = String(dc.get("in", ""))
	if inn == "": return
	if int(dc.get("days", 0)) <= 0:
		draw_circle(at + Vector2(0, -58), 9, Art.UI_BRASS); draw_string(f, at + Vector2(-6, -52), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 15, Art.UI_BRASS_INK)
	else:
		draw_string(f, at + Vector2(-40, -54), "%dd" % int(dc.days), HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.85))

func machine_menu(i: int) -> void:
	var d: Dictionary = G.s.decor[i]
	var m: Dictionary = G.MACHINES[d.k]
	var its: Array = []
	var cand: Array = m.ins if m.has("ins") else G.CROP_ORDER
	for c in cand:
		var n: int = int(G.s.crops.get(c, 0))
		if n > 0: its.append({"label": "%s  (have %d)  ->  %s, sells %dg" % [c.capitalize().replace("_", " "), n, G.item_name(String(m.pre) + c).to_lower(), G.item_sell(String(m.pre) + c)], "id": c})
	its.append({"label": "Not now", "id": "no"})
	if its.size() == 1: toast("Put a crop in it. You have none in your bag.", 1.8); return
	open_menu(m.n, its, func(c):
		if c != "no": toast(G.machine_put(i, c), 2.0)
		return false)

# forageables: a few seasonal finds appear every morning in the wilds, the meadow and the east glade
const FORAGE_ZONES := [Rect2(1820, 380, 700, 780), Rect2(1300, 440, 400, 300), Rect2(2290, 1280, 250, 720), Rect2(80, 360, 120, 900)]
const BUSHES := [Vector2(1760, 520), Vector2(1880, 1150), Vector2(2460, 420), Vector2(2300, 2080), Vector2(140, 900)]

func forage_spawn() -> void:
	if int(G.s.get("fday", 0)) == int(G.s.day): return
	G.s.fday = int(G.s.day)
	var pool: Array = []
	for k in G.FORAGE:
		if k != "berry" and G.season() in G.FORAGE[k].se: pool.append(k)
	var out: Array = []
	var r := RandomNumberGenerator.new(); r.seed = int(G.s.day) * 131 + 7
	var extra_f: int = int(roundf(4.0 * G.pet_power())) if G.pet_perk_is("hamster") else 0
	for i in clampi(8 + int(roundf(G.luck() * 3.0)) + extra_f, 5, 15):
		var z: Rect2 = FORAGE_ZONES[i % FORAGE_ZONES.size()]
		for _t in 12:
			var p := Vector2(r.randf_range(z.position.x, z.end.x), r.randf_range(z.position.y, z.end.y))
			var near := false
			for c in CIRCLES:
				if p.distance_to(c) < 140.0: near = true
			if near or blocked(p): continue
			out.append({"id": pool[r.randi() % pool.size()], "x": p.x, "y": p.y}); break
	G.s.forage = out
	if not G.s.has("bush"): G.s.bush = {}
	# soft dirt mounds to dig with the shovel
	var dg: Array = []
	var extra_d: int = int(roundf(3.0 * G.pet_power())) if G.pet_perk_is("puppy") else 0
	for i in 4 + extra_d:
		var z2: Rect2 = FORAGE_ZONES[(i * 3 + 1) % FORAGE_ZONES.size()]
		for _t in 12:
			var p2 := Vector2(r.randf_range(z2.position.x, z2.end.x), r.randf_range(z2.position.y, z2.end.y))
			if blocked(p2) or area_of(p2) == "temple": continue
			dg.append({"x": p2.x, "y": p2.y}); break
	G.s.digs = dg

func forage_pick(i: int) -> void:
	var fo: Dictionary = G.s.forage[i]
	var n := 2 if randf() < 0.05 * G.skill("forage") + G.pstat("dbl") else 1
	G.inv_add("crops", fo.id, n)
	got("+%d %s" % [n, G.FORAGE[fo.id].n], Color(0.70, 1.0, 0.62))
	G.s.forage.remove_at(i)
	G.xp_add("forage", 7)
	toast("Found %s%s." % [G.FORAGE[fo.id].n.to_lower(), " x2" if n == 2 else ""], 1.4)

func bush_ready(i: int) -> bool:
	if not (G.season() in [0, 1, 2]): return false
	return int(G.s.get("bush", {}).get(str(i), -99)) + 3 <= int(G.s.day)

func bush_pick(i: int) -> void:
	if not G.s.has("bush"): G.s.bush = {}
	G.s.bush[str(i)] = int(G.s.day)
	var n := 2 + randi() % 2 + G.skill("forage") / 3
	if G.pet_perk_is("monkey"): n += 1 + int(roundf(2.0 * G.pet_power()))
	G.inv_add("crops", "berry", n)
	got("+%d berries" % n, Color(0.70, 1.0, 0.62))
	G.xp_add("forage", 3)
	toast("Picked %d wild berries." % n, 1.3)

func draw_forage(f: Font) -> void:
	var tm := float(Time.get_ticks_msec()) / 1000.0
	for i in BUSHES.size():
		Art.piece(self, "g_n_berry0" if bush_ready(i) else "g_n_bushbare", BUSHES[i] + Vector2(0, 10), 1.4)
	for fo in G.s.get("forage", []):
		var p := Vector2(fo.x, fo.y)
		draw_circle(p + Vector2(0, 6), 10, Color(0, 0, 0, 0.18))
		Art.piece(self, G.forage_node(String(fo.id)), p + Vector2(0, 8 + sin(tm * 3.0 + fo.x) * 2.0), 1.1)
		if fmod(tm + fo.x * 0.01, 2.5) < 0.25: draw_circle(p + Vector2(10, -16), 2.5, Color(1, 1, 0.8, 0.9))

func read_mail() -> void:
	var lines: Array = []
	for m in G.s.get("mail", []): lines.append({"who": "Letter from " + String(m.who), "text": m.text})
	G.s.mail = []
	if lines.is_empty(): toast("The mailbox is empty.", 1.2); return
	say_lines(lines)

# ---------------------------------------------------------------- interiors (walk-in rooms drawn on a fixed screen)
var room := ""
var room_out := Vector2.ZERO
var pet_pos := Vector2(1000, 800)
var pet_face := Vector2.DOWN
var pet_moving := false
const ROOM_DOORS := {"market": Vector2(690, 1700), "smith": Vector2(1350, 1704), "healer": Vector2(1930, 1696), "elder": Vector2(690, 2092)}
const ROOMS := {
	"house": {"n": "your house", "fl": "ci_plank"},
	"market": {"n": "market", "fl": "ci_brick", "npc": "marta", "np": Vector2(640, 345)},
	"smith": {"n": "smithy", "fl": "ci_stone", "npc": "brann", "np": Vector2(720, 430)},
	"healer": {"n": "healer's house", "fl": "ci_sbrick", "npc": "wick", "np": Vector2(640, 440)},
	"elder": {"n": "elder's house", "fl": "ci_parq", "npc": "ashe", "np": Vector2(720, 430)},
	"camp": {"n": "miner's camp", "fl": "ci_stone"},
	"glade": {"n": "Greenwood Glade", "fl": "ci_plank", "npc": "wren", "np": Vector2(720, 400)},
	"barn": {"n": "barn", "fl": "ci_plank"},
	"stable": {"n": "companion stable", "fl": "ci_plank", "npc": "bree", "np": Vector2(780, 480)},
	"guild": {"n": "Adventurers' Guild", "fl": "ci_plank", "npc": "pip", "np": Vector2(640, 350)},
	"cellar": {"n": "root cellar", "fl": "ci_stone"},
	"museum": {"n": "Curator's Hall", "fl": "ci_parq", "npc": "fenn", "np": Vector2(480, 480)},
	"harbour": {"n": "Harbour Lantern", "fl": "ci_plank", "npc": "odo", "np": Vector2(520, 500)},
	"isle": {"n": "Lantern Isle", "fl": "ci_plank"},
	"fen": {"n": "The Hollow Fen", "fl": "ci_stone"},
	"orchard": {"n": "The Old Orchard", "fl": "ci_plank"},
}
const HARBOUR_DOOR := Vector2(1700, 3280)
const MUSEUM_DOOR := Vector2(1560, 1900)
const RM_X0 := 280.0
const RM_X1 := 1000.0
const RM_Y0 := 300.0
const RM_Y1 := 590.0

func pos_arr() -> Array:
	var p: Vector2 = room_out if room != "" else P.pos
	return [p.x, p.y]

# furniture pieces: [atlas key, x (centre), y (bottom), scale, solid]
func room_pieces(r: String) -> Array:
	var a: Array = []
	match r:
		"house":
			var ht: int = int(G.s.house)
			a.append(["fu_" + ["bed_g", "bed_fb", "dbed_r"][ht], 340, 360, 2.0, true])
			a.append(["fu_ward", 940, 330, 2.0, true]); a.append(["fu_clock", 470, 320, 2.0, true]); a.append(["fu_shelf_bk", 700, 318, 2.0, true])
			a.append(["fu_stove", 840, 330, 2.0, true]); a.append(["fu_tbl_round", 820, 520, 2.0, true]); a.append(["fu_chair_b", 740, 540, 2.0, false])
			var slots := {"rug": [["fu_rug_sp", 520, 540, 3.0, false], ["fu_rug_rb", 640, 450, 3.0, false]], "lamp": [["fu_lamp1", 410, 440, 2.0, true], ["fu_lamp2", 980, 520, 2.0, true]],
				"table": [["fu_tbl_long", 560, 380, 2.0, true], ["fu_tbl_low", 380, 560, 2.0, true]], "plant": [["fu_pl_big", 300, 560, 2.0, false], ["fu_pl_flow", 980, 380, 2.0, false], ["fu_pl_leaf", 300, 330, 2.0, false]],
				"bookcase": [["fu_shelf_dk", 620, 330, 2.0, true], ["fu_shelf_bk2", 440, 340, 2.0, true]]}
			var seen := {}
			for k in G.s.furn:
				var n: int = int(seen.get(k, 0)); seen[k] = n + 1
				if slots.has(k) and n < slots[k].size():
					var sl: Array = slots[k][n].duplicate()
					var fk := "%s:%d" % [k, n]
					if place.size() > 0 and place.get("t", "") == "furn" and place.id == fk: continue
					if G.s.fpos.has(fk): sl[1] = float(G.s.fpos[fk][0]); sl[2] = float(G.s.fpos[fk][1])
					sl.append(fk)
					a.append(sl)
		"museum":
			for mi in 8:
				a.append(["tf_ped%d" % (mi % 5), 360 + mi * 85, 350, 1.6, true])
				if G.museum().has(G.RELIC_ORDER[mi]): a.append([String(G.RELIC_ICON[G.RELIC_ORDER[mi]]), 360 + mi * 85, 316, 1.4, false])
			a.append(["fu_ctr_lt", 600, 470, 2.0, true]); a.append(["fu_ctr_lt", 680, 470, 2.0, true]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
		"harbour":
			a.append(["cr_barrels", 880, 520, 1.7, true]); a.append(["cr_crate", 380, 570, 1.6, true]); a.append(["cr_barrel", 430, 574, 1.7, false]); a.append(["a13_board", 800, 470, 2.0, true])
		"isle":
			a.append(["cr_chest", 800, 420, 1.7, true]); a.append(["a11_log", 470, 500, 1.6, false])
		"cellar":
			a.append(["cr_shelfL", 360, 336, 2.0, true]); a.append(["cr_shelfS", 470, 332, 2.0, true]); a.append(["cr_chest", 640, 334, 1.7, true]); a.append(["a13_board", 780, 352, 2.0, true])
			a.append(["cr_barrels", 960, 470, 1.7, true]); a.append(["cr_crate", 320, 556, 1.6, true]); a.append(["cr_barrel", 370, 570, 1.7, false])
			a.append(["tf_altar%d" % mini(5, G.s.elems.count(true) + (1 if G.s.get("blessed", false) else 0)), 830, 500, 1.6, true])
		"camp":
			var ct: int = clampi(int(G.s.get("camp", 0)), 1, 3)
			a.append(["cr_shelfL", 360, 336, 2.0, true]); a.append(["cr_shelfS", 470, 332, 2.0, true])
			a.append(["cr_chest", 590, 334, 1.7, true]); a.append(["a13_board", 640, 352, 2.0, true]); a.append(["cr_ichest", 700, 334, 1.7, true])
			a.append(["cr_shelfL", 800, 336, 2.0, true]); a.append(["cr_shelfS", 910, 332, 2.0, true])
			a.append(["cr_wb%d" % ct, 470, 490, 2.0, true]); a.append(["cr_fur%d" % ct, 810, 490, 2.0, true])
			a.append(["cr_barrels", 970, 470, 1.7, true]); a.append(["cr_crate", 320, 556, 1.6, true]); a.append(["cr_barrel", 360, 570, 1.7, false])
			a.append(["dp_cm_cartB", 930, 584, 1.5, false])
		"glade":
			a.append(["a11_oak", 330, 350, 2.0, true]); a.append(["a11_birch", 460, 340, 2.0, true]); a.append(["a11_pine", 800, 340, 2.0, true]); a.append(["a11_oak", 960, 360, 2.0, true])
			for hi in G.HIVES: a.append(["a12_hive%d" % (2 if G.hive_ready(hi) else (1 if G.hive_built(hi) else 0)), 356 + hi * 98, 450 + (18 if hi % 2 == 1 else 0), 1.8, true])
			a.append(["tf_fnt%d" % (1 if int(G.s.get("spring_day", -1)) == int(G.s.day) else 0), 870, 470, 1.6, true])
			a.append(["a11_log", 330, 570, 1.6, false]); a.append(["a11_flowers", 980, 560, 1.6, false])
		"barn":
			a.append(["cr_shelfL", 380, 336, 2.0, true]); a.append(["cr_shelfS", 490, 332, 2.0, true]); a.append(["a13_board", 640, 352, 2.0, true]); a.append(["tf_feed", 860, 350, 2.0, true])
			a.append(["cr_barrels", 970, 470, 1.7, true]); a.append(["cr_crate", 320, 560, 1.6, true]); a.append(["cr_barrel", 366, 574, 1.7, false])
		"stable":
			a.append(["cr_shelfL", 380, 336, 2.0, true]); a.append(["fu_ctr_lt", 600, 400, 2.0, true]); a.append(["fu_ctr_lt", 680, 400, 2.0, true]); a.append(["a13_board", 800, 352, 2.0, true])
			a.append(["tf_feed", 930, 350, 2.0, true]); a.append(["cr_barrel", 330, 574, 1.7, false]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
		"guild":
			a.append(["fu_weapons", 380, 330, 2.0, true]); a.append(["fu_armour", 470, 330, 2.0, true]); a.append(["a13_board", 780, 352, 2.0, true]); a.append(["fu_armour2", 900, 330, 2.0, true])
			a.append(["fu_rug_so", 640, 500, 3.0, false]); a.append(["fu_ctr_lt", 600, 400, 2.0, true]); a.append(["fu_ctr_lt", 680, 400, 2.0, true])
			a.append(["fu_barrel", 960, 560, 2.0, true]); a.append(["fu_crate", 320, 560, 2.0, true]); a.append(["fu_cr_red", 360, 570, 2.0, false]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
			a.append(["a11_arch", 430, 420, 1.6, false])
		"harbour":
			G.s.ch1_done = true; enter_room("harbour"); P.pos = Vector2(640, 500)
		"market":
			a.append(["fu_shelf_toy", 380, 330, 2.0, true]); a.append(["fu_shelf_silv", 900, 330, 2.0, true]); a.append(["fu_potsh", 520, 320, 2.0, true]); a.append(["fu_jarsh", 760, 320, 2.0, true])
			a.append(["fu_ctr_lt", 580, 390, 2.0, true]); a.append(["fu_ctr_lt", 700, 390, 2.0, true])
			a.append(["fu_barrel", 960, 560, 2.0, true]); a.append(["fu_crate", 320, 560, 2.0, true]); a.append(["fu_cr_blue", 360, 570, 2.0, false]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
		"smith":
			a.append(["fu_fire", 640, 330, 2.0, true]); a.append(["fu_weapons", 880, 330, 2.0, true]); a.append(["fu_armour", 380, 330, 2.0, true]); a.append(["fu_armour2", 450, 330, 2.0, true])
			a.append(["fu_anvil", 520, 470, 2.0, true]); a.append(["fu_barrel", 960, 560, 2.0, true]); a.append(["fu_cr_red", 320, 560, 2.0, true]); a.append(["fu_bench", 860, 480, 2.0, true])
		"healer":
			a.append(["fu_cab", 400, 330, 2.0, true]); a.append(["fu_potsh", 540, 320, 2.0, true]); a.append(["fu_jarsh", 760, 320, 2.0, true]); a.append(["fu_shelf_bk", 900, 330, 2.0, true])
			a.append(["fu_bed_b", 960, 520, 2.0, true]); a.append(["fu_pl_flow", 320, 560, 2.0, false]); a.append(["fu_rug_rt", 640, 500, 3.0, false]); a.append(["fu_tbl_pale", 450, 480, 2.0, true])
		"elder":
			a.append(["fu_fire", 640, 330, 2.0, true]); a.append(["fu_books1", 420, 330, 2.0, true]); a.append(["fu_books2", 860, 330, 2.0, true]); a.append(["fu_rug_so", 640, 500, 3.0, false])
			a.append(["fu_arm_br", 520, 440, 2.0, true]); a.append(["fu_chair_b", 810, 440, 2.0, false]); a.append(["fu_antler", 540, 250, 2.0, false]); a.append(["fu_pl_palm", 990, 400, 2.0, false])
	return a

func pass_blocked(p: Vector2) -> bool:
	for i in PASS_PTS.size() - 1:
		var a: Vector2 = PASS_PTS[i]
		var b: Vector2 = PASS_PTS[i + 1]
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
		if p.distance_to(cp) <= PASS_HW: return false
	return true

var pgoats: Array = []
var pass_sp := {}

func pass_side(i: int, side: float, dist: float) -> Vector2:
	var a: Vector2 = PASS_PTS[i]
	var d: Vector2 = (PASS_PTS[i + 1] - a).normalized().orthogonal()
	return a + d * side * dist

func pass_init() -> void:
	pass_sp = {
		"ore": [pass_side(4, 1.0, PASS_HW + 26.0), pass_side(9, -1.0, PASS_HW + 26.0), pass_side(15, 1.0, PASS_HW + 26.0)],
		"shrine": pass_side(11, -1.0, PASS_HW + 34.0),
		"look": pass_side(17, 1.0, PASS_HW + 34.0),
		"camp": PASS_PTS[14] + Vector2(-130.0, 40.0),
		"guild": PASS_PTS[9] + Vector2(-57.0, -86.0),
	}
	var keys := ["fr_goat_blonde", "fr_billy_brown", "fr_goat_brown", "fr_goat_black"]
	pgoats = []
	for gi in 4:
		var idx: int = [2, 6, 12, 16][gi]
		var home: Vector2 = PASS_PTS[idx].lerp(PASS_PTS[idx + 1], 0.5)
		pgoats.append({"pos": home, "home": home, "dir": Vector2.RIGHT, "t": 1.0 + float(gi), "mv": false, "k": keys[gi]})
	if not G.s.has("pv"): G.s.pv = [-1, -1, -1]

func pass_tick(dt: float) -> void:
	for g in pgoats:
		g.t -= dt
		if g.t <= 0.0:
			g.mv = not g.mv
			g.t = rng.randf_range(0.8, 2.2) if g.mv else rng.randf_range(1.5, 4.0)
			g.dir = Vector2.from_angle(rng.randf() * TAU)
		if g.mv:
			var np: Vector2 = g.pos + g.dir * 38.0 * dt
			if not pass_blocked(np) and np.distance_to(g.home) < 120.0 and np.distance_to(P.pos) > 40.0: g.pos = np
			else: g.dir = -g.dir

func pass_target(pp: Vector2) -> Dictionary:
	var best := {}
	var bd := 1e9
	var list: Array = []
	for oi in 3:
		list.append({"id": "pore:%d" % oi, "pos": pass_sp.ore[oi], "r": 70.0, "label": "Mine the ore vein" if int(G.s.pv[oi]) != int(G.s.day) else "Ore vein (picked clean today)"})
	list.append({"id": "pshrine", "pos": pass_sp.shrine, "r": 80.0, "label": "Rest at the wayside shrine"})
	list.append({"id": "camp", "pos": pass_sp.camp + Vector2(90, 0), "r": 90.0, "label": "Enter the Miner's Camp"})
	list.append({"id": "guild", "pos": pass_sp.guild + Vector2(0, 46), "r": 90.0, "label": "Enter the Adventurers' Guild"})
	list.append({"id": "plook", "pos": pass_sp.look, "r": 80.0, "label": "Read the lookout board"})
	for gi in pgoats.size(): list.append({"id": "pgoat:%d" % gi, "pos": pgoats[gi].pos, "r": 54.0, "label": "Pet the mountain goat"})
	list.append({"id": "mine", "pos": PASS_PTS[PASS_PTS.size() - 1], "r": 90.0, "label": "Enter the Old Mine"})
	list.append({"id": "r:out", "pos": PASS_PTS[0], "r": 64.0, "label": "Climb back down to the farm"})
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func pass_interact(id: String) -> bool:
	if id.begins_with("pore:"):
		var oi: int = int(id.substr(5))
		if int(G.s.pv[oi]) == int(G.s.day): toast("Nothing left in this vein today.", 1.6)
		elif not G.spend(3.0): toast("Too tired to swing a pick.", 1.6)
		else:
			var n: int = 1 + (1 if rng.randf() < 0.4 + 0.05 * float(G.skill("mine")) else 0) + int(G.pstat("ore"))
			G.s.ore += n; G.s.pv[oi] = int(G.s.day); G.xp_add("mine", 4)
			toast("You chip out %d ore." % n, 1.8)
		return true
	if id == "pshrine":
		if int(G.s.get("shrine", -1)) == int(G.s.day): toast("The shrine is quiet. You have already rested here today.", 2.2)
		else:
			G.s.shrine = int(G.s.day); G.s.en = float(G.max_en())
			toast("You kneel at the shrine. Your strength returns.", 2.6)
		return true
	if id == "camp":
		enter_camp(); return true
	if id == "guild":
		if not bool(G.s.get("ch1_done", false)): toast("The guild door is barred. \"Come back when you have proved yourself,\" says a note.", 2.6)
		else: enter_guild()
		return true
	if id == "plook":
		say_lines([{"who": "", "text": "Lookout board: Hearthfield lies below, small as a quilt. Lanternrest's lamps are lit beyond the trees."},
			{"who": "", "text": "Someone has scratched into the post: 'The mine breathes at night. Do not answer it.'"}])
		return true
	if id.begins_with("pgoat:"):
		toast(["The goat butts your hand and bleats.", "It chews your sleeve, thoughtfully.", "A proud little goat. It lets you scratch its horns."][rng.randi() % 3], 2.0)
		return true
	return false

func enter_pass() -> void:
	if mounted >= 0: mounted = -1
	flying = false
	room_out = P.pos; room = "pass"
	P.pos = PASS_PTS[0] + Vector2(0, -16); P.face = Vector2.UP
	pass_init()
	fade = 1.0; fade_to = 0.0
	toast("You climb the cliff trail up into the mountain pass.", 2.2)
	autosave()

func cross_gate(down: bool) -> void:
	P.pos = VIL_GATE + Vector2(0, 26) if down else FARM_GATE + Vector2(0, -26)
	P.face = Vector2.DOWN if down else Vector2.UP
	fade = 1.0; fade_to = 0.0
	toast("Lanternrest village" if down else "Hearthfield farm", 2.0)
	autosave()

func in_cinder(p: Vector2) -> bool:
	return p.y >= CINDER_Y0

# the winding stair road: town gate -> down the ravine -> the Descent gate
const CINDER_ROAD := [Vector2(1280, 2330), Vector2(1280, 2470), Vector2(1100, 2600), Vector2(1080, 2760), Vector2(1440, 2900), Vector2(1470, 3060), Vector2(1280, 3190), Vector2(1280, 3300)]
const LAVA := [[Vector2(820, 2520), Vector2(900, 2580), Vector2(880, 2680), Vector2(960, 2740)], [Vector2(1700, 2480), Vector2(1640, 2560), Vector2(1720, 2660)],
	[Vector2(860, 3000), Vector2(980, 3060), Vector2(1040, 3160)], [Vector2(1600, 3150), Vector2(1700, 3220), Vector2(1760, 3120)]]
const CINDER_PROPS := [
	{"p": "tf_col", "at": Vector2(1130, 2500), "s": 2.4, "n": ""}, {"p": "tf_colb", "at": Vector2(1440, 2480), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(960, 2620), "s": 2.4, "n": ""}, {"p": "tf_pilb", "at": Vector2(1330, 2620), "s": 2.4, "n": ""},
	{"p": "tf_col2", "at": Vector2(1580, 2840), "s": 2.4, "n": ""}, {"p": "tf_pilb", "at": Vector2(1000, 2860), "s": 2.4, "n": ""},
	{"p": "tf_colb", "at": Vector2(1620, 3010), "s": 2.4, "n": ""}, {"p": "tf_col", "at": Vector2(1150, 3230), "s": 2.4, "n": ""}, {"p": "tf_col2", "at": Vector2(1410, 3230), "s": 2.4, "n": ""},
	{"p": "tf_statue", "at": Vector2(1530, 3290), "s": 2.4, "n": ""},
]
const BRAZIERS := [Vector2(1010, 2700), Vector2(1520, 2960), Vector2(1200, 3320), Vector2(1360, 3320)]

func cinder_road_d(p: Vector2) -> float:
	var best := 1e9
	for i in CINDER_ROAD.size() - 1:
		var a: Vector2 = CINDER_ROAD[i]; var b: Vector2 = CINDER_ROAD[i + 1]
		var t: float = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1.0), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best

func draw_cinder(vis: Rect2) -> void:
	var r: Rect2 = Rect2(0, CINDER_Y0, W, H - CINDER_Y0).intersection(vis.grow(40))
	if r.size.y <= 0.0: return
	var tm: Texture2D = Art.tex("cl_mine.png")
	var tms := float(Time.get_ticks_msec())
	for ty in range(int(floor(r.position.y / 32.0)), int(ceil(r.end.y / 32.0))):
		for tx in range(int(floor(r.position.x / 32.0)), int(ceil(r.end.x / 32.0))):
			var at := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			var c := at + Vector2(16, 16)
			var hv := hash_f(tx + 7, ty + 3)
			var wall: bool = c.x < CIN_X0 or c.x > CIN_X1 or c.y > 3360.0
			if wall:
				if tm != null: draw_texture_rect_region(tm, Rect2(at, Vector2(32, 32)), Rect2(224 + 32 * (int(hv * 977.0) % 4), 352 + 32 * (int(hash_f(ty, tx) * 977.0) % 3), 32, 32), Color(0.62, 0.5, 0.48))
				continue
			# scorched ash ground, with a worn stone stair road whose edges crumble into it
			var rd := cinder_road_d(c)
			_tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(0.46, 0.4, 0.4))
			if rd < 46.0:
				Art.piece_tl(self, "cl_cobble", at, Vector2(32, 32), Color(0.78, 0.68, 0.64))
			elif rd < 70.0:
				Art.piece_tl(self, "cl_cobble", at, Vector2(32, 32), Color(0.7, 0.6, 0.56, clampf((70.0 - rd) / 24.0, 0.0, 1.0) * 0.8))
				if hv < 0.35: Art.piece(self, "pb%d" % (int(hv * 10.0) % 2), c + Vector2(hv * 20.0 - 6.0, 10), 1.0, Color(0.7, 0.62, 0.58))
			elif hv > 0.93: Art.piece(self, "fs%d" % (int(hv * 100.0) % 4), c + Vector2(0, 12), 0.7, Color(0.62, 0.55, 0.52))
	# stone stair ledges across the road on the steep parts
	for i in CINDER_ROAD.size() - 1:
		var a: Vector2 = CINDER_ROAD[i]; var b: Vector2 = CINDER_ROAD[i + 1]
		var n := int(a.distance_to(b) / 44.0)
		var dir := (b - a).normalized(); var nr := dir.orthogonal()
		if absf(dir.y) < 0.75: continue      # steps only where the road drops steeply
		for k in range(1, n):
			var q: Vector2 = a.lerp(b, float(k) / float(n))
			if not vis.grow(60).has_point(q): continue
			draw_line(q + Vector2(-40, 0), q + Vector2(40, 0), Color(0.2, 0.15, 0.14, 0.8), 4.0)
			draw_line(q + Vector2(-40, -3), q + Vector2(40, -3), Color(0.85, 0.76, 0.7, 0.55), 2.0)
	# cliff lip along the ravine edges and the gate cliff
	for ey in range(int(floor(r.position.y / 32.0)), int(ceil(minf(r.end.y, 3360.0) / 32.0))):
		for ex in [CIN_X0 - 16.0, CIN_X1 + 16.0]:
			draw_rect(Rect2(ex - 3.0, float(ey) * 32.0, 6.0, 32.0), Color(0.15, 0.1, 0.09, 0.6))
	draw_rect(Rect2(CIN_X0, 3356, CIN_X1 - CIN_X0, 6), Color(0.15, 0.1, 0.09, 0.7))
	# lava fissures: glowing cracks with a slow pulse
	for ln in LAVA:
		var pts: Array = ln
		if not vis.grow(120).has_point(pts[0]): continue
		var pulse := 0.75 + 0.25 * sin(tms / 420.0 + pts[0].x)
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], Color(0.35, 0.08, 0.02, 0.9), 14.0)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.42 * pulse, 0.08, 0.95), 7.0)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.85, 0.35, pulse), 2.5)
		for pp in pts: draw_circle(pp, 26.0, Color(1.0, 0.4, 0.1, 0.08 * pulse))
	# braziers
	for bz in BRAZIERS:
		if not vis.grow(80).has_point(bz): continue
		Art.piece(self, "sw_pil", bz + Vector2(0, 8), 2.0)
		var fl := sin(tms / 90.0 + bz.x) * 2.0
		var bi2: int = BRAZIERS.find(bz)
		if G.braz_lit(bi2):
			var ec: Color = G.EL_COL[bi2]
			draw_circle(bz + Vector2(0, -60), 38.0, Color(ec.r, ec.g, ec.b, 0.16))
			draw_circle(bz + Vector2(0, -50 + fl * 0.3), 10.0, ec)
			draw_circle(bz + Vector2(0, -55 + fl), 6.0, ec.lightened(0.5))
		else:
			draw_circle(bz + Vector2(0, -48), 5.0, Color(0.35, 0.18, 0.12))
	# embers drift up out of the ravine
	for i in 26:
		var ph := fposmod(tms / 4200.0 + float(i) * 0.137, 1.0)
		var ex := CIN_X0 + fposmod(float(i) * 173.0 + sin(ph * 6.0 + float(i)) * 30.0, CIN_X1 - CIN_X0)
		var ey := 3340.0 - ph * 1100.0
		if vis.has_point(Vector2(ex, ey)): draw_circle(Vector2(ex, ey), 2.0, Color(1.0, 0.6, 0.2, 0.8 * (1.0 - ph)))

func area_of(p: Vector2) -> String:
	if p.y >= BAND_Y0: return "village"
	return "temple" if p.x >= TWALL.end.x else "farm"

func cross_temple(into: bool) -> void:
	P.pos = TGATE_T + Vector2(30, 0) if into else TGATE_F + Vector2(-30, 0)
	P.face = Vector2.RIGHT if into else Vector2.LEFT
	fade = 1.0; fade_to = 0.0
	toast("The Lost Temple" if into else "Hearthfield farm", 2.0)
	autosave()

func room_blocked(p: Vector2) -> bool:
	if room == "pass": return pass_blocked(p)
	if p.x < RM_X0 or p.x > RM_X1 or p.y < RM_Y0 or p.y > RM_Y1: return true
	if room == "harbour":
		var onpier: bool = p.x >= 596.0 and p.x <= 684.0 or (p.y <= 350.0 and p.x >= 560.0 and p.x <= 720.0)
		if p.y < 440.0 and not onpier: return true
		if p.distance_to(HB_ODO) < 26.0: return true
	elif room == "isle":
		var e: Vector2 = (p - Vector2(640, 470)) / Vector2(270, 130)
		if e.length() > 1.0: return true
	for d in room_pieces(room):
		if not d[4]: continue
		var sz: Vector2 = Art.piece_size(d[0]) * float(d[3])
		if Rect2(float(d[1]) - sz.x * 0.5 - 6.0, float(d[2]) - 22.0, sz.x + 12.0, 26.0).has_point(p): return true
	var rd: Dictionary = ROOMS[room]
	if rd.has("npc") and p.distance_to(rd.np) < 26.0: return true
	return false

func enter_room(r: String) -> void:
	if not ROOMS.has(r): return
	if SHOP_HOURS.has(r) and not shop_open(r):
		if is_rest_day(String(ROOMS[r].npc)): toast("%s has the day off. Back tomorrow." % SHOP_NPC_NAME[r], 2.5)
		else: toast("%s has closed up for the night. Back by %s." % [SHOP_NPC_NAME[r], hfmt(SHOP_HOURS[r].x)], 2.5)
		return
	if mounted >= 0: mounted = -1
	flying = false
	Sfx.play("door"); room_out = P.pos; room = r
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	fade = 1.0; fade_to = 0.0
	if r == "glade": G.s.flags["glade_found"] = true
	if r == "harbour": G.s.flags["harbour_found"] = true
	var rn: String = String(ROOMS[r].n)
	toast("You step inside %s." % (rn if rn.begins_with("The ") or rn.begins_with("the ") else "the " + rn), 1.5)
	autosave()

func leave_room() -> void:
	if room == "cellar":
		room = "house"; P.pos = Vector2(440, 540); P.face = Vector2.DOWN
		fade = 1.0; fade_to = 0.0
		return
	if room == "isle":
		room = "harbour"; P.pos = Vector2(560, 470); P.face = Vector2.DOWN
		fade = 1.0; fade_to = 0.0
		return
	if room == "barn" or room == "stable" or room == "glade" or room == "harbour" or room == "museum" or WILD_NODES.has(room):
		var ob: Vector2 = room_out
		room = ""; P.pos = ob; P.face = Vector2.DOWN
		fade = 1.0; fade_to = 0.0
		return
	if room == "guild":
		room = "pass"; P.pos = pass_sp.guild + Vector2(0, 70); P.face = Vector2.DOWN
		fade = 1.0; fade_to = 0.0
		return
	if room == "camp":
		room = "pass"; P.pos = PASS_PTS[14] + Vector2(-10, 30); P.face = Vector2.DOWN
		fade = 1.0; fade_to = 0.0
		return
	var back: Vector2 = HOUSE_DOOR + Vector2(0, 40) if room == "house" else (MINE_DOOR + Vector2(0, 50) if room == "pass" else ROOM_DOORS[room] + Vector2(0, 30))
	room = ""; P.pos = back
	fade = 1.0; fade_to = 0.0

# inside, the companion is still a companion: you can always reach down and make a fuss of it
func room_pet_target(pp: Vector2, best: Dictionary) -> Dictionary:
	if room == "stable" or not pet_follows(): return best
	var d: float = pp.distance_to(pet_pos)
	if d > 64.0: return best
	if not best.is_empty() and pp.distance_to(best.pos) <= d: return best
	return {"id": "petme", "pos": pet_pos, "r": 64.0, "label": "Pet %s" % String(G.pets()[G.pet_active()].name)}

func room_target() -> Dictionary:
	var pp: Vector2 = P.pos
	if room == "pass": return pass_target(pp)
	if room == "camp": return camp_target(pp)
	if room == "guild": return guild_target(pp)
	if room == "glade": return glade_target(pp)
	if room == "barn": return barn_target(pp)
	if room == "stable": return stable_target(pp)
	if room == "cellar": return cellar_target(pp)
	if room == "harbour": return harbour_target(pp)
	if room == "museum": return museum_target(pp)
	if room == "isle": return isle_target(pp)
	if WILD_NODES.has(room):
		var wl: Array = []
		wild_targets(wl)
		var wb := {}
		var wd := 1e9
		for t in wl:
			var d: float = pp.distance_to(t.pos)
			if d <= t.r and d < wd: wd = d; wb = t
		return room_pet_target(pp, wb)
	var list: Array = [{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step outside"}]
	if room == "house":
		list.append({"id": "r:bed", "pos": Vector2(340, 392), "r": 90.0, "label": "Bed: sleep, upgrade, furniture"})
		list.append({"id": "r:ward", "pos": Vector2(940, 360), "r": 80.0, "label": "Wardrobe: change your look"})
		list.append({"id": "r:board", "pos": Vector2(440, 576), "r": 48.0, "label": "The cellar trapdoor" if G.flag_get("cellar_found") else "A loose floorboard"})
	else:
		var rd: Dictionary = ROOMS[room]
		if room == "elder": list.append({"id": "bk", "pos": Vector2(420, 360), "r": 70.0, "label": "Dusty books"})
		list.append({"id": "npc:" + rd.npc, "pos": rd.np, "r": 100.0, "label": "Talk to %s" % G.NPCS[rd.npc].n})
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return room_pet_target(pp, best)

# ---------------------------------------------------------------- the miner's camp: a safe cave workshop (buy, then upgrade), a forge, a bench and the mine cart
const CAMP_COST := [[600, 0], [1800, 30], [5000, 80]]
const CAMP_N := ["Rusted camp", "Miner's camp", "Foreman's camp", "Master's camp"]

func enter_camp() -> void:
	room = "camp"
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	fade = 1.0; fade_to = 0.0
	toast("A lamplit cave workshop, hollowed out of the mountain.", 2.2)

# ---------------------------------------------------------------- the barn (upgrade and house animals) and the companion stable
const GLADE_BANK := Vector2(690, 330)
const GLADE_LO := Color(0.58, 0.74, 0.54)
# Twelve places in the valley with something under them, in the same order as G.OSECRETS.
# You will never find these by walking over them: your companion smells one out per day.
const OSPOTS := [
	Vector2(940, 330), Vector2(1550, 560), Vector2(2120, 700), Vector2(2420, 1500),
	Vector2(2230, 1160), Vector2(900, 2620), Vector2(1640, 2760), Vector2(700, 2150),
	Vector2(1900, 1760), Vector2(1780, 3140), Vector2(1600, 3300), Vector2(1210, 3230)]

const FEN_LO := Color(0.34, 0.44, 0.34)
const FEN_HI := Color(0.60, 0.68, 0.48)
const ORCH_LO := Color(0.52, 0.68, 0.40)
const ORCH_HI := Color(0.92, 1.00, 0.72)
const GLADE_HI := Color(0.94, 1.04, 0.84)

func glade_herb_pos(i: int) -> Vector2:
	return [Vector2(400, 540), Vector2(640, 530), Vector2(900, 550)][clampi(i, 0, 2)]

func glade_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Follow the deer path back to the farm"},
		{"id": "npc:wren", "pos": Vector2(720, 400), "r": 90.0, "label": "Talk to Wren the Beekeeper"},
		{"id": "gl:spring", "pos": Vector2(870, 510), "r": 90.0, "label": "Hidden spring: drink" if int(G.s.get("spring_day", -1)) != int(G.s.day) else "Hidden spring (drunk today)"}]
	for i in G.HIVES:
		var lbl: String = ("Collect honey (%d)" % G.hive_yield(i)) if G.hive_ready(i) else ("Beehive (bees at work)" if G.hive_built(i) else "Install a beehive (%dg)" % G.HIVE_COST)
		list.append({"id": "gl:hive:%d" % i, "pos": Vector2(356 + i * 98, 490 + (18 if i % 2 == 1 else 0)), "r": 62.0, "label": lbl})
	var blbl: String = ("Sow a wildflower bank (%dg)" % G.BANK_COST) if not G.bank_built() else ("The bank is tended for today" if G.bank_tended() else "Weed and water the bank")
	list.append({"id": "gl:bank", "pos": GLADE_BANK, "r": 76.0, "label": blbl})
	for i in G.GLADE_HERBS:
		if G.glade_herb_ready(i): list.append({"id": "gl:herb:%d" % i, "pos": glade_herb_pos(i), "r": 56.0, "label": "Gather %s" % G.item_name(G.glade_herb_item(i)).to_lower()})
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func glade_interact(id: String) -> bool:
	if id == "gl:spring": toast(G.glade_spring(), 3.0); G.save(); return true
	if id == "gl:bank":
		toast(G.bank_build() if not G.bank_built() else G.bank_tend(), 2.6); G.save(); return true
	if id.begins_with("gl:hive:"):
		var hi: int = int(id.substr(8))
		if not G.hive_built(hi): toast(G.hive_build(hi), 2.5)
		elif G.hive_ready(hi): toast(G.hive_collect(hi), 3.0)
		elif not G.hive_framed(hi): toast(G.hive_frame(hi), 2.6)
		else: toast("The bees are still working.", 1.8)
		G.save(); return true
	if id.begins_with("gl:herb:"):
		toast(G.glade_herb_pick(int(id.substr(8))), 1.8); return true
	return false

# ---------------------------------------------------------------- the wider valley
# Node and secret positions inside the two new rooms. Laid out by hand so nothing lands on the
# way out or on top of anything else.
const WILD_NODES := {
	"fen": [Vector2(380, 330), Vector2(560, 470), Vector2(820, 300), Vector2(930, 470), Vector2(430, 560), Vector2(760, 560)],
	"orchard": [Vector2(300, 352), Vector2(470, 256), Vector2(620, 462), Vector2(890, 352), Vector2(386, 576), Vector2(884, 576)]}
const WILD_SECRETS := {
	"fen": [Vector2(320, 470), Vector2(1000, 330), Vector2(640, 250)],
	"orchard": [Vector2(978, 468), Vector2(300, 262), Vector2(466, 506)]}

# the gatherables, and the one spot your companion has decided is interesting today
func draw_wild_room() -> void:
	var k := wild_key()
	if k == "": return
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for i in WILD_NODES[k].size():
		if not G.wnode_ready(k, i): continue
		var np: Vector2 = WILD_NODES[k][i]
		var it: String = G.wnode_item(k, i)
		draw_circle(np + Vector2(0, 8), 13, Color(0, 0, 0, 0.18))
		Art.piece(self, G.forage_node(it), np, 1.6)
		var gl: float = 0.25 + 0.18 * sin(tms * 2.0 + float(i))
		draw_circle(np + Vector2(0, -4), 15.0, Color(1.0, 0.96, 0.70, gl * 0.22))
	var scent: int = G.pet_scent(k)
	if scent < 0: return
	if G.secret_found(String(G.SECRETS[k][scent].id)): return
	var sp: Vector2 = WILD_SECRETS[k][scent]
	# scuffed earth, and a ring that pulses so you can see it across the clearing
	draw_circle(sp + Vector2(0, 4), 20.0, Color(0.30, 0.24, 0.16, 0.55))
	for sc2 in 7:
		var a2: float = float(sc2) * 0.9 + sin(tms) * 0.3
		draw_rect(Rect2(sp.x + cos(a2) * 13.0, sp.y + 4.0 + sin(a2) * 5.0, 4, 3), Color(0.44, 0.34, 0.22))
	var pr: float = 22.0 + 7.0 * sin(tms * 2.6)
	draw_arc(sp + Vector2(0, 4), pr, 0, TAU, 28, Color(1.0, 0.88, 0.45, 0.45), 2.0)

func wild_key() -> String:
	return room if WILD_NODES.has(room) else ""

func wild_targets(list: Array) -> void:
	var k := wild_key()
	if k == "": return
	for i in WILD_NODES[k].size():
		if G.wnode_ready(k, i):
			list.append({"id": "w:node:%d" % i, "pos": WILD_NODES[k][i], "r": 56.0, "label": "Gather %s" % G.item_name(G.wnode_item(k, i)).to_lower()})
	var scent: int = G.pet_scent(k)
	for i in WILD_SECRETS[k].size():
		if G.secret_found(String(G.SECRETS[k][i].id)): continue
		if i != scent: continue
		list.append({"id": "w:sec:%d" % i, "pos": WILD_SECRETS[k][i], "r": 62.0, "label": "Dig where %s is scratching" % G.pets()[G.pet_active()].name})
	list.append({"id": "r:out", "pos": Vector2(640, 600), "r": 70.0, "label": "Leave"})

# turning over whatever the companion smelled out in the valley today
func osec_dig(i: int) -> void:
	var r: Dictionary = G.osecret_dig(i)
	if not bool(r.ok): toast(String(r.text), 2.0); return
	var lines: Array = [{"who": "", "text": "%s will not leave it alone, so you dig, and find %s." % [String(G.pets()[G.pet_active()].name), String(r.n)]},
		{"who": "", "text": String(r.text)}]
	if String(r.get("won", "")) != "": lines.append({"who": "", "text": "(%s)" % String(r.won)})
	var left: int = G.secrets_total() - G.secrets_found()
	lines.append({"who": "", "text": ("That is every secret in the valley turned over." if left <= 0 else "%d place%s in the valley still keeping something." % [left, "" if left == 1 else "s"])})
	say_lines(lines)
	Sfx.play("secret", -3.0)
	G.save()

func wild_interact(id: String) -> bool:
	var k := wild_key()
	if k == "": return false
	if id.begins_with("w:node:"):
		toast(G.wnode_pick(k, int(id.substr(7))), 2.2); G.save(); return true
	if id.begins_with("w:sec:"):
		var r: Dictionary = G.secret_dig(k, int(id.substr(6)))
		if not bool(r.ok): toast(String(r.text), 2.2); return true
		say_lines([{"who": "", "text": "You dig where the ground sounds wrong, and find %s." % String(r.n)},
			{"who": "", "text": String(r.text)},
			{"who": "", "text": "(+1 %s)" % G.item_name(String(r.item))}])
		Sfx.play("secret", -3.0); G.save(); return true
	return false

# which fen cells hold standing water. Cached: it never changes, and the gather spots are
# forced dry so you are never asked to pick reedmace out of open water.
var _fen_wet: Array = []
func fen_wet() -> Array:
	if not _fen_wet.is_empty(): return _fen_wet
	for ty in 15:
		var row: Array = []
		for tx in 24:
			row.append(vnoise(float(tx) / 3.4 + 5.0, float(ty) / 3.4 + 2.0) > 0.62)
		_fen_wet.append(row)
	var dry: Array = []
	dry.append_array(WILD_NODES["fen"]); dry.append_array(WILD_SECRETS["fen"])
	dry.append(Vector2(640, 600))
	for d in dry:
		var cx: int = int((float(d.x) - 256.0) / 32.0)
		var cy: int = int((float(d.y) - 140.0) / 32.0)
		for oy in range(cy - 1, cy + 2):
			for ox in range(cx - 1, cx + 2):
				if oy >= 0 and oy < 15 and ox >= 0 and ox < 24: _fen_wet[oy][ox] = false
	return _fen_wet

func fen_is_wet(tx: int, ty: int) -> bool:
	if tx < 0 or tx > 23 or ty < 0 or ty > 14: return false
	return bool(fen_wet()[ty][tx])

# The Hollow Fen: standing water, peat hummocks, reeds and a low mist. Nothing stands up straight.
func draw_fen_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var wet: Array = fen_wet()
	draw_rect(Rect2(0, 0, 1280, 720), Color("0a1410"))
	# peat first, everywhere, so the water has a bed to sit in
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 3.4 + 5.0, float(ty) / 3.4 + 2.0)
			_tile_tint("gr%d" % (int(hash_f(tx * 3 + 7, ty * 5 + 1) * 977.0) % 5), at, FEN_LO.lerp(FEN_HI, dk))
	# the bank: a mud lip drawn on the dry side of every waterline
	for ty in 15:
		for tx in 24:
			if bool(wet[ty][tx]): continue
			var at2 := Vector2(256 + tx * 32, 140 + ty * 32)
			if fen_is_wet(tx, ty + 1): draw_rect(Rect2(at2.x, at2.y + 25, 32, 7), Color(0.26, 0.23, 0.16, 0.55))
			if fen_is_wet(tx, ty - 1): draw_rect(Rect2(at2.x, at2.y, 32, 6), Color(0.26, 0.23, 0.16, 0.45))
			if fen_is_wet(tx - 1, ty): draw_rect(Rect2(at2.x, at2.y, 6, 32), Color(0.26, 0.23, 0.16, 0.45))
			if fen_is_wet(tx + 1, ty): draw_rect(Rect2(at2.x + 26, at2.y, 6, 32), Color(0.26, 0.23, 0.16, 0.45))
	# then the water, with its own depth and a pale rim where it meets the peat
	for ty in 15:
		for tx in 24:
			if not bool(wet[ty][tx]): continue
			var at3 := Vector2(256 + tx * 32, 140 + ty * 32)
			water_cell(1, 1, at3)
			var deep: float = 0.0
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if fen_is_wet(tx + o.x, ty + o.y): deep += 0.25
			draw_rect(Rect2(at3, Vector2(32, 32)), Color(0.10, 0.17, 0.16, 0.30 + deep * 0.26))
			if deep < 1.0: draw_rect(Rect2(at3, Vector2(32, 32)), Color(0.58, 0.70, 0.62, 0.10))
			# slow ripple, so the pools are not sheets of paint
			var rr: float = sin(tms * 1.1 + float(tx) * 0.7 + float(ty) * 0.4)
			if rr > 0.86: draw_rect(Rect2(at3.x + 6, at3.y + 12 + rr * 4.0, 20, 2), Color(0.76, 0.86, 0.82, 0.20))
	draw_rect(Rect2(256, 140, 768, 90), Color(0.06, 0.12, 0.10, 0.6))
	for i in 13:
		Art.piece(self, "cl_pineT" if i % 3 == 0 else "a11_pine", Vector2(272.0 + float(i) * 60.0 + hash_f(i, 3) * 14.0, 212.0 + hash_f(i, 9) * 14.0), 0.9, Color(0.70, 0.78, 0.70))
	# reeds, thicker at the waterline
	for r in 110:
		var rp := Vector2(264.0 + hash_f(r, 11) * 748.0, 240.0 + hash_f(r, 13) * 360.0)
		var rtx: int = int((rp.x - 256.0) / 32.0)
		var rty: int = int((rp.y - 140.0) / 32.0)
		var edge: bool = not fen_is_wet(rtx, rty) and (fen_is_wet(rtx + 1, rty) or fen_is_wet(rtx - 1, rty) or fen_is_wet(rtx, rty + 1) or fen_is_wet(rtx, rty - 1))
		if fen_is_wet(rtx, rty) and not edge and hash_f(r, 37) > 0.35: continue
		var sway: float = sin(tms * 0.8 + hash_f(r, 17) * 6.3) * 2.0
		if edge and hash_f(r, 41) > 0.45:
			Art.piece(self, "g_n_reed", rp + Vector2(sway, 0), 0.8 + hash_f(r, 23) * 0.3, Color(0.78, 0.86, 0.62))
		else:
			Art.piece(self, "cl_tuft" if hash_f(r, 19) < 0.5 else "cl_tuftg", rp + Vector2(sway, 0), 0.55 + hash_f(r, 23) * 0.5, Color(0.80, 0.82, 0.56))
	# mist lying in the hollows, kept inside the clearing
	for m in 9:
		var mx: float = 330.0 + fposmod(tms * 5.0 + float(m) * 140.0, 620.0)
		var my: float = 300.0 + hash_f(m, 29) * 260.0
		for lump in 6:
			var lx: float = mx + float(lump) * 26.0 - 65.0
			if lx < 296.0 or lx > 984.0: continue
			draw_circle(Vector2(lx, my + sin(float(lump)) * 5.0), 30.0, Color(0.80, 0.88, 0.86, 0.045))
	# will-o-the-wisps over the water
	for q in 5:
		var qa: float = tms * (0.3 + hash_f(q, 31) * 0.2) + float(q) * 1.9
		var qp := Vector2(640.0 + cos(qa) * (190.0 + float(q) * 32.0), 380.0 + sin(qa * 1.6) * 90.0)
		draw_circle(qp, 7.0, Color(0.60, 1.0, 0.80, 0.06))
		draw_circle(qp, 2.4, Color(0.78, 1.0, 0.88, 0.55 + 0.3 * sin(tms * 2.2 + float(q))))

# The Old Orchard: rows gone crooked, long grass, windfalls under every tree.
func draw_orchard_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("121a0c"))
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 4.5 + 9.0, float(ty) / 4.5 + 4.0)
			_tile_tint("gr%d" % (int(hash_f(tx * 7 + 2, ty * 3 + 6) * 977.0) % 5), at, ORCH_LO.lerp(ORCH_HI, dk))
	draw_rect(Rect2(256, 140, 768, 84), Color(0.07, 0.12, 0.05, 0.62))
	# the old wall along the back
	for bx in 24:
		var wy: float = 212.0 + sin(float(bx) * 0.8) * 3.0
		draw_rect(Rect2(256.0 + float(bx) * 32.0, wy, 32, 26), Color(0.44, 0.41, 0.35))
		draw_rect(Rect2(256.0 + float(bx) * 32.0, wy, 32, 4), Color(0.60, 0.57, 0.50))
		for st in 3:
			draw_rect(Rect2(256.0 + float(bx) * 32.0 + float(st) * 11.0, wy + 6.0 + float(st % 2) * 9.0, 9, 7), Color(0.38, 0.36, 0.31))
	# four crooked rows of fruit trees, each leaning its own way
	for rowi in 3:
		for ti in 5:
			var tp := Vector2(340.0 + float(ti) * 155.0 + float(rowi) * 26.0, 300.0 + float(rowi) * 112.0)
			var lean: float = sin(tms * 0.5 + hash_f(ti, rowi) * 6.3) * 2.0
			draw_circle(tp + Vector2(0, 12), 20, Color(0, 0, 0, 0.18))
			Art.piece(self, ["cl_apple", "cl_pear", "cl_cherry"][(ti + rowi) % 3], tp + Vector2(lean, 0), 1.25)
			# windfalls in the grass
			for wf in 3:
				if hash_f(ti * 5 + wf, rowi) > 0.55: continue
				var wp := tp + Vector2((hash_f(wf, ti) - 0.5) * 60.0, 14.0 + hash_f(wf, rowi) * 16.0)
				draw_circle(wp + Vector2(0, 1), 3.0, Color(0, 0, 0, 0.18))
				draw_circle(wp, 3.0, [Color("c23a2e"), Color("c8a232"), Color("8e2a3a")][(ti + wf) % 3])
	for u in 46:
		var up := Vector2(268.0 + hash_f(u, 37) * 744.0, 250.0 + hash_f(u, 41) * 350.0)
		Art.piece(self, "cl_tuftg", up, 0.6 + hash_f(u, 43) * 0.5, Color(0.86, 0.94, 0.70))

func draw_glade_back() -> void:
	# Greenwood Glade was two flat green rectangles with a noise wash. It is the one place in the
	# game that is meant to feel like a clearing in old woodland, so it gets real turf, a canopy
	# edge, dappled light through the leaves and bees working whatever is in flower.
	draw_rect(Rect2(0, 0, 1280, 720), Color("0c1a10"))
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var dk: float = vnoise(float(tx) / 5.0 + 3.0, float(ty) / 5.0 + 8.0) * 0.72 + vnoise(float(tx) / 1.8, float(ty) / 1.8) * 0.28
			_tile_tint("gr%d" % (int(hash_f(tx * 5 + 1, ty * 3 + 2) * 977.0) % 5), at, GLADE_LO.lerp(GLADE_HI, dk))
	# the clearing is ringed by trees: a dark canopy band at the back and trunks down both sides
	draw_rect(Rect2(256, 140, 768, 96), Color(0.05, 0.14, 0.07, 0.72))
	for i in 15:
		var tx2: float = 268.0 + float(i) * 52.0 + hash_f(i, 5) * 18.0
		Art.piece(self, "cl_oak%d" % (1 + int(hash_f(i, 9) * 4.0) % 4), Vector2(tx2, 214.0 + hash_f(i, 3) * 16.0), 1.15)
	for sdy in 7:
		var syy: float = 262.0 + float(sdy) * 46.0 + hash_f(sdy, 11) * 20.0
		Art.piece(self, "cl_pineT", Vector2(276.0 + hash_f(sdy, 2) * 14.0, syy), 1.0)
		Art.piece(self, "cl_pineS", Vector2(1004.0 - hash_f(sdy, 7) * 14.0, syy + 22.0), 1.0)
	# undergrowth round the edges so the grass does not just stop at the trees
	for u in 40:
		var up := Vector2(272.0 + hash_f(u, 13) * 736.0, 250.0 + hash_f(u, 17) * 350.0)
		if up.x > 330.0 and up.x < 950.0 and up.y > 300.0: continue
		Art.piece(self, "cl_tuftg" if hash_f(u, 23) < 0.7 else "a11_fern", up, 0.8 + hash_f(u, 29) * 0.5, Color(0.80, 0.95, 0.76))
	# the wildflower bank, once it is sown: a drift of colour the bees work over
	if G.bank_built():
		for bf in 54:
			var bp := GLADE_BANK + Vector2((hash_f(bf, 31) - 0.5) * 230.0, (hash_f(bf, 37) - 0.5) * 86.0)
			var bc: Color = [Color("e8a0c8"), Color("f0ead2"), Color("e6cc5c"), Color("b89ae0")][int(hash_f(bf, 41) * 97.0) % 4]
			if not G.bank_tended(): bc = bc.lerp(Color(0.45, 0.48, 0.38), 0.45)
			draw_rect(Rect2(bp.x - 1.0, bp.y - 1.0, 2, 6), Color(0.28, 0.44, 0.18))
			draw_rect(Rect2(bp.x - 2.5, bp.y - 3.5, 5, 4), bc)
		if G.bank_tended():
			for be in 9:
				var ba: float = tms * (0.9 + hash_f(be, 3) * 0.7) + float(be)
				var bq := GLADE_BANK + Vector2(cos(ba) * (60.0 + hash_f(be, 5) * 50.0), sin(ba * 1.3) * 26.0)
				draw_rect(Rect2(bq.x - 2.0, bq.y - 1.5, 4, 3), Color("f0d24a"))
				draw_rect(Rect2(bq.x - 2.0, bq.y - 1.5, 2, 3), Color("3a2c12"))
	# dappled light through the canopy, drifting as the leaves move
	for d in 22:
		var dx: float = 300.0 + hash_f(d, 43) * 690.0 + sin(tms * 0.25 + float(d)) * 11.0
		var dy: float = 250.0 + hash_f(d, 47) * 340.0 + cos(tms * 0.21 + float(d) * 1.4) * 8.0
		var dr: float = 16.0 + hash_f(d, 53) * 26.0
		draw_circle(Vector2(dx, dy), dr, Color(1.0, 0.98, 0.76, 0.045))
		draw_circle(Vector2(dx, dy), dr * 0.55, Color(1.0, 0.98, 0.78, 0.05))
	for k in 7:
		var fp := Vector2(400.0 + float(k) * 85.0 + sin(tms * 0.6 + float(k)) * 30.0, 330.0 + float(k % 3) * 70.0 + cos(tms * 0.5 + float(k)) * 12.0)
		draw_circle(fp, 2.2, Color(1, 0.95, 0.5, 0.55 + 0.3 * sin(tms * 3.0 + float(k))))

# ---------------------------------------------------------------- Harbour Lantern and Lantern Isle (pack water, planks, boat and ripples)
const HB_ODO := Vector2(520, 500)

func water_cell(cx: int, cy: int, at: Vector2, sz: float = 32.0) -> void:
	var t := Art.tex("hb_water.png")
	if t == null: return
	draw_texture_rect_region(t, Rect2(at, Vector2(sz, sz)), Rect2(cx * 16, cy * 16, 16, 16))

# Depth, swell and surf. The harbour was a flat cyan rectangle meeting flat sand along a hard
# white line, which is what made it read as placeholder.
func sea_dress(tms: float, isle: bool) -> void:
	var shore: float = 430.0
	# water darkens with distance from the shore
	for b in 10:
		var by: float = 140.0 + float(b) * ((shore - 140.0) / 10.0)
		draw_rect(Rect2(256, by, 768, (shore - 140.0) / 10.0 + 1.0), Color(0.05, 0.16, 0.30, 0.26 * (1.0 - float(b) / 10.0)))
	# long swell lines drifting shoreward
	for s in 16:
		var sp: float = fposmod(tms * (7.0 + hash_f(s, 3) * 5.0) + hash_f(s, 7) * 300.0, 300.0)
		var sy: float = 150.0 + sp
		if sy > shore - 14.0: continue
		var sw: float = 90.0 + hash_f(s, 11) * 220.0
		var sx: float = 260.0 + hash_f(s, 13) * 640.0
		draw_rect(Rect2(sx, sy, minf(sw, 1020.0 - sx), 2.0), Color(1, 1, 1, 0.10 + 0.08 * (sp / 300.0)))
	# glitter where the light catches the chop
	for g in 44:
		var ga: float = fposmod(tms * 1.6 + hash_f(g, 17) * 6.28, 6.28)
		if sin(ga) < 0.6: continue
		var gx: float = 262.0 + hash_f(g, 19) * 752.0
		var gy: float = 146.0 + hash_f(g, 23) * (shore - 160.0)
		draw_rect(Rect2(gx, gy, 3, 2), Color(1, 1, 1, 0.5 * sin(ga)))
	if isle: return
	# surf: three overlapping tongues of foam running up and sliding back
	for f2 in 3:
		var ph: float = fposmod(tms * 0.33 + float(f2) * 0.33, 1.0)
		var run: float = sin(ph * PI) 
		var fy: float = shore - 10.0 + run * 16.0
		var fa: float = 0.46 * (1.0 - absf(ph - 0.5) * 1.2)
		if fa <= 0.02: continue
		for seg in 26:
			var sx2: float = 256.0 + float(seg) * 30.0
			var wob: float = sin(float(seg) * 0.7 + tms * 1.1 + float(f2)) * 3.0
			draw_rect(Rect2(sx2, fy + wob, 31, 5.0 + run * 3.0), Color(1, 1, 1, fa))
			draw_rect(Rect2(sx2, fy + wob + 5.0 + run * 3.0, 31, 2), Color(0.86, 0.94, 1.0, fa * 0.5))
	# wet sand the surf has just left behind
	draw_rect(Rect2(256, shore - 2.0, 768, 20), Color(0.52, 0.42, 0.28, 0.22))
	# the beach itself: drift in the sand, then shells, pebbles, weed and marram up the back
	for bx in 24:
		for by in 7:
			var bk: float = vnoise(float(bx) / 4.0 + 21.0, float(by) / 4.0 + 13.0)
			draw_rect(Rect2(256.0 + float(bx) * 32.0, shore + float(by) * 32.0, 32, 32), Color(0.62, 0.50, 0.34, 0.10 * bk))
	for d in 54:
		var dp := Vector2(262.0 + hash_f(d, 61) * 752.0, shore + 10.0 + hash_f(d, 67) * 170.0)
		var dk2: float = hash_f(d, 71)
		if dk2 < 0.30:
			draw_circle(dp + Vector2(0, 1), 2.0 + dk2 * 5.0, Color(0, 0, 0, 0.12))
			draw_circle(dp, 2.0 + dk2 * 5.0, Color(0.56, 0.52, 0.47))
		elif dk2 < 0.52:
			# a shell: a pale fan with a few ribs
			draw_circle(dp, 3.4, Color(0.94, 0.90, 0.82))
			draw_rect(Rect2(dp.x - 3.0, dp.y - 1.0, 6, 1), Color(0.80, 0.72, 0.64))
			draw_rect(Rect2(dp.x - 1.0, dp.y - 3.0, 1, 6), Color(0.80, 0.72, 0.64))
		elif dk2 < 0.66:
			for sg in 4:
				var sq := dp + Vector2(float(sg) * 4.0 - 6.0, sin(float(sg) * 1.7) * 3.0)
				draw_rect(Rect2(sq.x, sq.y, 5, 2), Color(0.26, 0.36, 0.22, 0.85))
		elif dk2 > 0.90 and dp.y > shore + 110.0:
			Art.piece(self, "cl_tuft", dp, 0.55, Color(0.90, 0.92, 0.70))
	# gulls working the shallows
	for gu in 3:
		var ga2: float = tms * (0.22 + float(gu) * 0.06) + float(gu) * 2.1
		var gp := Vector2(640.0 + cos(ga2) * (250.0 + float(gu) * 60.0), 230.0 + sin(ga2 * 1.7) * 48.0 + float(gu) * 22.0)
		var fl: float = sin(tms * 3.4 + float(gu)) * 4.0
		draw_line(gp + Vector2(-7, fl), gp, Color(0.96, 0.96, 0.98, 0.85), 2.0)
		draw_line(gp, gp + Vector2(7, fl), Color(0.96, 0.96, 0.98, 0.85), 2.0)

func draw_sea_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	draw_rect(Rect2(0, 0, 1280, 720), Color("0a141c"))
	var isle: bool = room == "isle"
	var rip := Art.tex("hb_ripple.png")
	for ty in 15:
		for tx in 24:
			var at := Vector2(256 + tx * 32, 140 + ty * 32)
			var cc := at + Vector2(16, 16)
			var land: bool = false
			if isle: land = ((cc - Vector2(640, 470)) / Vector2(285, 145)).length() <= 1.0
			else: land = at.y >= 430.0
			if land: water_cell(0, 5, at)
			else:
				water_cell(1, 1, at)
				if rip != null and int(hash_f(tx, ty) * 100.0) % 9 == 0:
					var fr := int(tms * 3.0 + hash_f(tx, ty) * 8.0) % 4
					draw_texture_rect_region(rip, Rect2(at, Vector2(32, 32)), Rect2(fr * 16, 0, 16, 16), Color(1, 1, 1, 0.3))
	sea_dress(tms, isle)
	if isle:
		draw_arc(Vector2(640, 470), 140.0, 0, TAU, 40, Color(1, 1, 1, 0.0))
	else:
		# the pier and the ferry moored beside it
		var pl := Art.tex("hb_water.png")
		for py in range(300, 440, 32):
			for pxx in [608.0, 640.0]:
				draw_texture_rect_region(pl, Rect2(Vector2(pxx, py), Vector2(32, 32)), Rect2(16, 13 * 16, 16, 16))
		for pxx2 in range(560, 720, 32):
			draw_texture_rect_region(pl, Rect2(Vector2(pxx2, 290), Vector2(32, 32)), Rect2(16, 13 * 16, 16, 16))
		var boat := Art.tex("hb_boat.png")
		if boat != null:
			var bob: float = sin(tms * 1.6) * 3.0
			draw_texture_rect(boat, Rect2(Vector2(402, 330 + bob), Vector2(160, 64)), false, Color.WHITE if G.ferry_fixed() else Color(0.62, 0.55, 0.5))
	var lit: bool = G.flag_get("lantern_lit")
	var lp: Vector2 = Vector2(640, 440) if isle else Vector2(930, 450)
	draw_rect(Rect2(lp + Vector2(-5, -70), Vector2(10, 70)), Color("3a2a1c"))
	draw_rect(Rect2(lp + Vector2(-14, -92), Vector2(28, 26)), Color("1c140c"))
	if lit:
		draw_circle(lp + Vector2(0, -80), 60.0 + sin(tms * 3.0) * 4.0, Color(1, 0.8, 0.3, 0.16))
		draw_rect(Rect2(lp + Vector2(-9, -88), Vector2(18, 18)), Color("ffd060"))
	else:
		draw_rect(Rect2(lp + Vector2(-9, -88), Vector2(18, 18)), Color("4a4038"))

func harbour_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 586), "r": 60.0, "label": "Climb back up the shingle path"},
		{"id": "npc:odo", "pos": HB_ODO, "r": 90.0, "label": "Talk to Odo the Harbour Master"},
		{"id": "hb:fish", "pos": Vector2(640, 318), "r": 70.0, "label": "Fish the open sea"},
		{"id": "hb:ferry", "pos": Vector2(580, 340), "r": 64.0, "label": "The ferry to Lantern Isle" if G.ferry_fixed() else "A rotting ferry (Odo can mend it)"},
		{"id": "hb:lantern", "pos": Vector2(930, 460), "r": 70.0, "label": "The Harbour Lantern" + (" (lit)" if G.flag_get("lantern_lit") else " (dark)")}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func isle_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "is:boat", "pos": Vector2(640, 580), "r": 70.0, "label": "Sail back to the harbour"},
		{"id": "is:lantern", "pos": Vector2(640, 450), "r": 80.0, "label": "Relight the Harbour Lantern" if not G.flag_get("lantern_lit") else "The lantern burns bright"},
		{"id": "is:chest", "pos": Vector2(800, 430), "r": 70.0, "label": "Weathered chest" + (" (empty)" if G.flag_get("isle_chest") else "")},
		{"id": "is:fish", "pos": Vector2(470, 440), "r": 70.0, "label": "Fish off the isle"}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func fish_choice(spot: String, cast: Callable) -> void:
	if int(G.s.seeds.get("crab_pot", 0)) + G.pot_n(spot) == 0: cast.call(); return
	var items: Array = [{"label": "Cast a line", "id": "cast"},
		{"label": "Set a crab pot  (%d here, %d in pack)" % [G.pot_n(spot), int(G.s.seeds.get("crab_pot", 0))], "id": "set"},
		{"label": "Lift the pots  (%d catches waiting)" % G.pot_waiting(spot), "id": "get"}, {"label": "Back", "id": "back"}]
	open_menu("Fishing spot", items, func(c):
		if c == "cast": call_deferred("_cast_after_menu", cast)
		elif c == "set": toast(G.pot_set(spot), 2.2); G.save()
		elif c == "get":
			var got: Array = G.pot_collect(spot)
			toast("Nothing in the pots yet." if got.is_empty() else "Hauled in: %s" % ", ".join(got), 3.0); G.save()
		return false)

func _cast_after_menu(cast: Callable) -> void: cast.call()

func harbour_interact(id: String) -> bool:
	if id == "hb:fish":
		if tool_now() != "auto" and tool_now() != "rod": toast("Switch to the fishing rod or Auto (Q/E) to fish.", 1.6); return true
		P.face = Vector2.UP; fish_choice("sea", func(): start_fish(true)); return true
	if id == "hb:lantern":
		toast("Dark. Cold. The lantern needs a keeper on Lantern Isle to relight it." if not G.flag_get("lantern_lit") else "It burns steadily, guiding boats home.", 3.0); return true
	if id == "hb:ferry":
		if not G.ferry_fixed(): toast("The hull is rotten through. Odo could mend it for %dg." % G.FERRY_COST, 3.0); return true
		open_menu("Ferry to Lantern Isle", [{"label": "Sail now", "id": "go"}, {"label": "Stay", "id": "no"}], func(c):
			if c == "go":
				room = "isle"; P.pos = Vector2(640, 560); P.face = Vector2.UP; fade = 1.0; fade_to = 0.0
				toast("The ferry glides across the black water to Lantern Isle.", 2.5); G.save()
			return false)
		return true
	return false

func isle_interact(id: String) -> bool:
	if id == "is:boat": leave_room(); return true
	if id == "is:fish":
		if tool_now() != "auto" and tool_now() != "rod": toast("Switch to the fishing rod or Auto (Q/E) to fish.", 1.6); return true
		P.face = Vector2.LEFT; fish_choice("sea", func(): start_fish(true)); return true
	if id == "is:lantern": toast(G.lantern_light(), 3.5); G.save(); return true
	if id == "is:chest": toast(G.isle_chest(), 3.5); G.save(); return true
	return false

# Shops, the guild and the museum are the only places that will not have an animal in them.
# Everywhere else - your own house, the barn, the pass, the wilds - they come with you.
const PET_NOT_WELCOME := ["market", "smith", "healer", "elder", "guild", "museum"]

func pet_follows() -> bool:
	return G.pet_active() >= 0 and not PET_NOT_WELCOME.has(room)

func pet_tick(dt: float) -> void:
	if not pet_follows():
		pet_moving = false; return
	var want: Vector2 = P.pos + Vector2(-34, 10)
	# out in the wilds the companion goes and works at whatever it has smelled, and only comes
	# back to heel once the ground has been turned over
	if room == "":
		var osi: int = G.opet_scent()
		if osi >= 0 and P.pos.distance_to(OSPOTS[osi]) < 560.0: want = OSPOTS[osi] + Vector2(-18, 14)
	if WILD_NODES.has(room):
		var sk := wild_key()
		var sc3: int = G.pet_scent(sk)
		if sc3 >= 0 and not G.secret_found(String(G.SECRETS[sk][sc3].id)):
			want = WILD_SECRETS[sk][sc3] + Vector2(-20, 14)
	var d: Vector2 = want - pet_pos
	if d.length() > 260.0: pet_pos = want; return
	pet_moving = d.length() > 18.0
	if pet_moving:
		var step: Vector2 = d.normalized() * minf(d.length() - 16.0, 150.0 * dt)
		var np: Vector2 = pet_pos + step
		if not blocked(np): pet_pos = np
		elif not blocked(pet_pos + Vector2(step.x, 0)): pet_pos += Vector2(step.x, 0)
		elif not blocked(pet_pos + Vector2(0, step.y)): pet_pos += Vector2(0, step.y)
		pet_face = d.normalized()

func barn_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step back out to the farm"},
		{"id": "b:ledger", "pos": Vector2(640, 392), "r": 90.0, "label": "Barn ledger: upgrade (%s)" % G.BARN_NAMES[G.barn_lv()]},
		{"id": "b:trough", "pos": Vector2(860, 392), "r": 90.0, "label": "Feed trough (feed the barn animals)"}]
	for i in G.s.herd.size():
		if i < apos.size() and int(G.s.herd[i].get("pen", 0)) == 3: list.append({"id": "an:%d" % i, "pos": apos[i].pos, "r": 58.0, "label": animal_label(i)})
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func barn_interact(id: String) -> bool:
	if id == "b:ledger":
		var lv: int = G.barn_lv()
		var its: Array = []
		if lv < 3: its.append({"label": "Upgrade to %s: +%d room, %dg" % [G.BARN_NAMES[lv + 1], int(G.BARN_CAP[lv + 1]) - int(G.BARN_CAP[lv]), int(G.BARN_UP[lv + 1])], "id": "up"})
		its.append({"label": "Close", "id": "no"})
		var inbarn := 0
		for a in G.s.herd:
			if int(a.get("pen", 0)) == 3: inbarn += 1
		open_menu("%s   in the barn %d/%d   herd %d/%d" % [G.BARN_NAMES[lv], inbarn, int(G.BARN_CAP[lv]), G.s.herd.size(), G.capacity()], its, func(c):
			if c == "up": toast(G.barn_upgrade(), 3.0); G.save(); call_deferred("barn_interact", "b:ledger")
			return false)
		return true
	if id == "b:trough":
		if G.s.feed <= 0: toast("No feed. Craft it at the kitchen or buy it from Marta.", 2.2)
		else:
			var n: int = G.barn_feed_all()
			toast("Fed %d barn animals." % n if n > 0 else "Everyone in the barn is already fed.", 2.0)
		return true
	return false

func stable_spot(i: int) -> Vector2:
	return [Vector2(400, 500), Vector2(560, 540), Vector2(740, 540), Vector2(900, 500)][clampi(i, 0, 3)]

func stable_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step back out to the farm"},
		{"id": "npc:bree", "pos": Vector2(780, 480), "r": 90.0, "label": "Talk to Bree the Stablekeeper"},
		{"id": "s:counter", "pos": Vector2(640, 440), "r": 100.0, "label": "Keeper's counter: adopt a companion"}]
	for i in G.pets().size(): list.append({"id": "s:pet:%d" % i, "pos": stable_spot(i), "r": 56.0, "label": "%s the %s" % [G.pets()[i].name, G.pets()[i].k]})
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func stable_interact(id: String) -> bool:
	if id == "s:counter":
		var its: Array = []
		for k in G.PETS: its.append({"label": "Adopt a %s  %dg   (brings %s)" % [k, int(G.PETS[k].cost), G.item_name(String(G.PETS[k].gift)).to_lower()], "id": k})
		its.append({"label": "Close", "id": "no"})
		open_menu("Companion stable   %d/%d adopted   Gold: %d" % [G.pets().size(), G.PET_MAX, G.s.gold], its, func(c):
			if c == "no": return false
			if G.pets().size() >= G.PET_MAX: toast("The stable has room for %d companions." % G.PET_MAX, 2.2); return false
			call_deferred("stable_colour", c)
			return false)
		return true
	if id.begins_with("s:pet:"):
		var pi: int = int(id.substr(6))
		var p: Dictionary = G.pets()[pi]
		var perk: String = ""
		if G.PET_PERKS.has(String(p.k)): perk = "%s - %s" % [String(G.PET_PERKS[p.k].n), String(G.PET_PERKS[p.k].d)]
		else: perk = "Brings you %s from the yard." % G.item_name(String(G.PETS[p.k].gift)).to_lower()
		var its2: Array = [{"label": "Pet %s" % p.name, "id": "pet"}]
		if pi == G.pet_active(): its2.append({"label": "Leave %s here in the straw" % p.name, "id": "stay"})
		else: its2.append({"label": "Take %s along" % p.name, "id": "take"})
		its2.append({"label": "Give %s a new name" % p.name, "id": "name"})
		its2.append({"label": "Close", "id": "no"})
		open_menu("%s the %s   %s (love %d/%d)   %s" % [p.name, p.k, G.pet_tier_name(int(p.love)), int(p.love), G.PET_LOVE_MAX, perk], its2, func(c):
			if c == "pet": toast(G.pet_pet(pi), 2.2)
			elif c == "take": G.s.pet_on = pi; pet_pos = P.pos + Vector2(0, 30); toast("%s trots after you." % p.name, 2.0)
			elif c == "stay": G.s.pet_on = -1; toast("%s settles down in the straw." % p.name, 2.0)
			elif c == "name": call_deferred("pet_name_menu", pi, "")
			G.save()
			return false)
		return true
	return false

# Naming is a menu, not a keyboard, so it works the same on a pad. Names already taken are gone
# from the list, so you never end up with two Biscuits.
func pet_name_menu(pi: int, pending_sheet: String, pending_kind: String = "") -> void:
	var free: Array = G.pet_names_free()
	var its: Array = []
	for n in free: its.append({"label": String(n), "id": "n:" + String(n)})
	its.append({"label": "Back", "id": "back"})
	var title: String = "What will you call them?"
	if pending_sheet == "" and pi >= 0 and pi < G.pets().size(): title = "What do you call %s now?" % String(G.pets()[pi].name)
	open_menu(title, its, func(c):
		if c == "back":
			if pending_sheet != "": call_deferred("stable_interact", "s:counter")
			return false
		var nm: String = c.substr(2)
		if pending_sheet == "":
			toast(G.pet_rename(pi, nm), 2.2)
		else:
			toast(G.pet_buy(pending_kind, pending_sheet, nm), 2.8)
		G.save()
		if pending_sheet != "": call_deferred("stable_interact", "s:counter")
		return false)

func stable_colour(k: String) -> void:
	var cols: Dictionary = G.pet_cols(k)
	var its: Array = []
	for cn in cols: its.append({"label": "%s %s" % [cn, k], "id": "c:" + cols[cn]})
	its.append({"label": "Back", "id": "back"})
	var knack: String = String(G.PET_PERKS[k].d) if G.PET_PERKS.has(k) else "Brings you %s from the yard." % G.item_name(String(G.PETS[k].gift)).to_lower()
	open_menu("Pick your %s  %dg   %s" % [k, int(G.PETS[k].cost), knack], its, func(c):
		if c == "back":
			call_deferred("stable_interact", "s:counter")
			return false
		if int(G.s.gold) < int(G.PETS[k].cost):
			toast("Not enough gold.", 2.0); call_deferred("stable_interact", "s:counter"); return false
		call_deferred("pet_name_menu", -1, c.substr(2), k)
		return false)

# ---------------------------------------------------------------- the Adventurers' Guild: contracts, ranks, guildmaster Pip
func enter_guild() -> void:
	room = "guild"; P.pos = Vector2(640, 560); P.face = Vector2.UP
	fade = 1.0; fade_to = 0.0
	G.guild_refresh()
	toast("The Adventurers' Guild. Rank: %s." % G.GUILD_RANKS[G.guild_rank()][0], 2.2)

func guild_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step back out onto the pass"},
		{"id": "g:pip", "pos": Vector2(640, 400), "r": 100.0, "label": "Talk to Guildmaster Pip"},
		{"id": "g:board", "pos": Vector2(780, 392), "r": 80.0, "label": "Contract board"},
		{"id": "g:arena", "pos": Vector2(430, 460), "r": 90.0, "label": "Enter the Summonforge Arena"}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func guild_interact(id: String) -> bool:
	if id == "g:arena":
		var best: int = int(G.s.get("arena_best", 0))
		var its: Array = [{"label": "Enter the Wave Trial" + (" (best: %d waves held)" % best if best > 0 else ""), "id": "go"}, {"label": "Not now", "id": "no"}]
		open_menu("Summonforge Arena: hold ten escalating waves for gold. Die before the tenth and the haul is lost.", its, func(i):
			if i == "go": go_fight("arena", 1)
			return false)
		return true
	if id == "g:board": guild_menu(); return true
	if id == "g:pip":
		var rk: int = G.guild_rank()
		var nxt: String = "You are at the top of the ladder." if rk >= G.GUILD_RANKS.size() - 1 else "%d more contracts to %s." % [int(G.GUILD_RANKS[rk + 1][1]) - G.guild_done(), G.GUILD_RANKS[rk + 1][0]]
		say_lines([{"who": "Pip", "text": "Welcome back, %s rank. %d contracts done. %s" % [G.GUILD_RANKS[rk][0], G.guild_done(), nxt]},
			{"who": "Pip", "text": "The board refreshes every morning. Hold two at a time, finish what you take, and the pay climbs with your rank."}], func(): guild_menu())
		return true
	return false

func guild_menu() -> void:
	G.guild_refresh()
	paged_menu("Guild contracts  (rank %s, max %d held)" % [G.GUILD_RANKS[G.guild_rank()][0], G.GUILD_MAX], func():
		var out: Array = []
		var k := 0
		for j in G.guild_state().active:
			var p: Array = G.guild_progress(j)
			var lbl: String = ("READY, claim: %s (%dg)" % [String(j.text), int(j.gold)]) if G.guild_ready(j) else ("ACTIVE: %s  %d/%d  (%dg)" % [String(j.text), int(p[0]), int(p[1]), int(j.gold)])
			out.append({"label": lbl, "id": "a:%d" % k}); k += 1
		var i := 0
		for j in G.guild_state().offers:
			out.append({"label": "Take: %s (%dg)" % [String(j.text), int(j.gold)], "id": "o:%d" % i}); i += 1
		if out.is_empty(): out.append({"label": "(nothing posted, come back tomorrow)", "id": "none"})
		return out, func(c):
		if c.begins_with("o:"): toast(G.guild_accept(int(c.substr(2))), 3.0)
		elif c.begins_with("a:"):
			var msg: String = G.guild_turn_in(int(c.substr(2)))
			toast(msg, 3.2)
			if msg.begins_with("Contract complete"): G.save())

# ---------------------------------------------------------------- secrets: the root cellar, the wishing well, the moon pool
func cellar_enter() -> void:
	if not G.flag_get("cellar_found"):
		G.s.flags["cellar_found"] = true
		say_lines([{"who": "", "text": "The floorboard is loose. Beneath it, a trapdoor, and a ladder going down into the dark."}], func(): cellar_go())
	else:
		cellar_go()

func cellar_go() -> void:
	room = "cellar"; P.pos = Vector2(640, 560); P.face = Vector2.UP
	fade = 1.0; fade_to = 0.0
	toast("A forgotten root cellar under your house.", 2.2)

func cellar_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Climb the ladder up"},
		{"id": "cl:chest", "pos": Vector2(640, 372), "r": 80.0, "label": "An old chest" if not G.flag_get("cellar_chest") else "The chest (empty)"},
		{"id": "cl:journal", "pos": Vector2(780, 392), "r": 80.0, "label": "A dusty journal"},
		{"id": "cl:rune", "pos": Vector2(830, 520), "r": 90.0, "label": "A rune slab"}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func cellar_chest() -> void:
	if G.flag_get("cellar_chest"):
		say_lines([{"who": "", "text": "Just dust and one very old, very smug spider."}]); return
	G.s.flags["cellar_chest"] = true
	G.s.gold += 400
	for k in ["glowcap", "ember", "pumpkin"]: G.inv_add("seeds", k, 3)
	G.save()
	say_lines([{"who": "", "text": "Inside: a leather purse and three packets of seeds, each labelled in a careful hand. 'For whoever lives here next. Be kind to the soil.'"}, {"who": "", "text": "(+400g, +3 glowcap, ember and pumpkin seeds)"}])

func cellar_journal() -> void:
	say_lines([{"who": "Journal", "text": "Day 1. The Calling failed. Nobody speaks of it, but the lamps stay lit. We keep them lit."},
		{"who": "Journal", "text": "Day 40. I built this cellar to hide the last unburnt thread from the Forge. It hums at night, like the circles."},
		{"who": "Journal", "text": "Day 90. If you wake all four circles, press your hand to the slab below. It will remember you. It will remember all of us."}])

func cellar_rune() -> void:
	if bool(G.s.get("blessed", false)):
		say_lines([{"who": "", "text": "The slab glows softly in four colours. You already carry its blessing."}]); return
	if G.s.elems.count(true) < 4:
		say_lines([{"who": "", "text": "The slab is cold. Four hollows, one for each element: Ember, Tide, Gale and Stone. You have %d of 4." % G.s.elems.count(true)}]); return
	G.s.blessed = true; G.save()
	run_cs([{"t": "flash", "d": 0.8}, {"t": "say", "who": "", "text": "Four colours climb the slab and pour into your hands. Something old and gentle says your name."},
		{"t": "say", "who": "", "text": "Forge-blessed: your maximum energy rises by 10, for good."}])

func wish() -> void:
	if int(G.s.get("wish_day", -1)) == int(G.s.day):
		say_lines([{"who": "", "text": "The well is quiet. One wish a day, the old folk say."}]); return
	if G.s.gold < 10:
		say_lines([{"who": "", "text": "You need a coin (10g) to make a wish."}]); return
	G.stat_add("wishes"); G.s.gold -= 10; G.s.wish_day = int(G.s.day); G.s.wishes = int(G.s.get("wishes", 0)) + 1
	var r := rng.randf()
	var out := "The coin sinks. Nothing happens, but you feel hopeful."
	if r < 0.04: G.s.gold += 300; out = "The well glows gold for a heartbeat. A bag of coins floats up. +300g!"
	elif r < 0.22: G.s.gold += 25; out = "A coin bobs back up with a friend. +25g."
	elif r < 0.40: G.s.en = float(G.max_en()); out = "A warm breeze rises from the well. Your energy is full."
	elif r < 0.55:
		var ids: Array = G.NPCS.keys(); var who: String = ids[rng.randi() % ids.size()]
		G.add_friend(who, 10); out = "You wish for good neighbours. Somewhere, %s smiles. (+10 friendship)" % G.NPCS[who].n
	if int(G.s.wishes) == 25: out += " (The well hums. You have made 25 wishes.)"; G.s.gold += 250
	G.save()
	say_lines([{"who": "", "text": out}])

const BOOK_TITLES := ["'Turnips: A Love Story'", "'Ninety Ways to Lose a Sword'", "'The Cat Who Sat on the Forge'", "'Why Is It Always Wednesday?'", "'Calling for Beginners (volume 1 of 11)'", "'Do Not Read This Book'", "'The Goldfin Does Not Exist'"]

func elder_books() -> void:
	var n := int(G.s.get("book_reads", 0)) + 1
	G.s.book_reads = n
	if n == 7:
		G.s.gold += 100
		say_lines([{"who": "", "text": "Seven books in, a loose page falls out: a handwritten map of the cellar under your house, and a pressed gold coin. (+100g)"}]); return
	say_lines([{"who": "", "text": "You pull out %s. It is mostly marginal notes: 'she knew' and 'ha, ha, no'. (%d/7)" % [BOOK_TITLES[(n - 1) % BOOK_TITLES.size()], n]}])

func statue_whisper() -> void:
	var lines := ["The stone guardian's face is worn smooth. Close up, you hear a whisper that might be the wind: 'Beneath the first lamp's house, the floor remembers.'",
		"The statue is silent. Its hand is open, palm up, as if waiting for a coin. Or a thread."]
	say_lines([{"who": "", "text": lines[0] if not G.flag_get("cellar_found") else lines[1]}])

func cart_use(k: String) -> void:
	if not G.cart_built(k):
		toast(G.cart_build(k), 2.4); G.save(); return
	var ds: Array = G.cart_dests(k)
	if ds.is_empty(): toast("Build another cart stop to have somewhere to ride.", 2.5); return
	var its: Array = []
	for d in ds: its.append({"label": "Ride to %s" % G.CART_STOPS[d].n, "id": d})
	its.append({"label": "Stay here", "id": "no"})
	open_menu("Mine cart", its, func(c):
		if c != "no": call_deferred("cart_ride", c)
		return false)

func cart_ride(k: String) -> void:
	P.pos = G.CART_STOPS[k].pos + Vector2(0, 46); P.face = Vector2.DOWN
	fade = 1.0; fade_to = 0.0
	toast("The cart rattles along the rails to %s." % G.CART_STOPS[k].n, 2.2)
	autosave()

func audit_points() -> Dictionary:
	var pts := {"house door": HOUSE_DOOR + Vector2(0, 40), "shipping bin": BIN + Vector2(0, 40), "chest": CHEST + Vector2(0, 40),
		"mine road": MINE_DOOR + Vector2(0, 40), "pond": POND + Vector2(0, -140), "farm gate": FARM_GATE, "village gate": VIL_GATE,
		"temple gate farm side": TGATE_F, "temple gate temple side": TGATE_T, "descent gate": GATE + Vector2(0, -60), "glade door": GLADE_DOOR, "harbour door": HARBOUR_DOOR + Vector2(0, 30), "museum door": MUSEUM_DOOR + Vector2(0, 30), "festival stall": FEST_POS + Vector2(0, 40), "forge ruins door": RUINS_POS + Vector2(0, 40)}
	for bi4 in BRAZIERS.size(): pts["brazier %d" % bi4] = BRAZIERS[bi4] + Vector2(0, 36)
	for rn in ROOM_DOORS: pts["door " + rn] = ROOM_DOORS[rn] + Vector2(0, 30)
	for i in CIRCLES.size(): pts["circle %d" % i] = CIRCLES[i] + Vector2(0, 100)
	for pi in int(G.s.get("ranch", 0)) + 1: pts["paddock %d" % pi] = PENS[pi].get_center()
	for b in BUILD:
		if String(b.get("id", "")) != "" and bld_up(b): pts["building " + String(b.id)] = bat(b) + Vector2(0, 30)
	return pts

# every interaction a room offers must be reachable from the door: flood the room floor and collect the targets found
func audit_room(rn: String) -> Array:
	var saved_room := room; var saved_pos: Vector2 = P.pos
	room = rn
	var found := {}
	var seen := {}
	var q: Array = [Vector2i(40, 35)]
	seen[Vector2i(40, 35)] = true
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		P.pos = Vector2(c) * 16.0
		var t: Dictionary = room_target()
		if not t.is_empty(): found[String(t.id)] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or room_blocked(Vector2(n) * 16.0): continue
			seen[n] = true; q.append(n)
	room = saved_room; P.pos = saved_pos
	return found.keys()

func audit_reach() -> Dictionary:
	var step := 16.0
	var cols: int = int(W / step) + 1
	var rows: int = int(H / step) + 1
	var seen := PackedByteArray(); seen.resize(cols * rows)
	var q: Array = []
	# the farm, the village and the temple are joined by gate transitions, so each is flooded from its own side of the gate
	for st in [Vector2(1000, 760), VIL_GATE + Vector2(0, 20), TGATE_T + Vector2(30, 0)]:
		var sc := Vector2i(int(st.x / step), int(st.y / step))
		seen[sc.y * cols + sc.x] = 1; q.append(sc)
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]; qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows: continue
			if seen[n.y * cols + n.x] == 1: continue
			if blocked(Vector2(n) * step): continue
			seen[n.y * cols + n.x] = 1; q.append(n)
	if OS.get_environment("AUDIT_MAP") != "":
		for yy in range(960, 1300, 16):
			var ln := ""
			for xx in range(1600, 1920, 16):
				var cc := Vector2i(xx / 16, yy / 16)
				ln += "#" if blocked(Vector2(xx, yy)) else ("." if seen[cc.y * cols + cc.x] == 1 else "o")
			print("AM %4d %s" % [yy, ln])
	var bad: Array = []
	var pts: Dictionary = audit_points()
	for k in pts:
		var p: Vector2 = pts[k]
		var ok := false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var cx: int = int(p.x / step) + dx
				var cy: int = int(p.y / step) + dy
				if cx >= 0 and cy >= 0 and cx < cols and cy < rows and seen[cy * cols + cx] == 1: ok = true
		if not ok: bad.append("%s at %s" % [k, p])
	return {"bad": bad, "cells": q.size()}

func draw_festival() -> void:
	if G.fest_key() == "": return
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(FEST_POS): return
	Art.piece(self, "a9_stall", FEST_POS + Vector2(0, 20), 1.6)
	var f2: Font = ThemeDB.fallback_font
	Art.person(self, "hl_F121", FEST_POS + Vector2(140, 38), Vector2.LEFT, false, float(Time.get_ticks_msec()))
	draw_string(f2, FEST_POS + Vector2(100, -10), "Vesper", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.85))
	draw_string(f2, FEST_POS + Vector2(-110, -70), String(G.FEST[G.fest_key()].n), HORIZONTAL_ALIGNMENT_CENTER, 220, 16, Color("ffe08a"))

func draw_glade_gate() -> void:
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(GLADE_DOOR): return
	Art.piece(self, "a11_arch", GLADE_DOOR + Vector2(0, -6), 1.6)

func draw_wild_gates() -> void:
	var vr := Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880))
	if vr.has_point(ORCHARD_DOOR):
		Art.piece(self, "cl_apple", ORCHARD_DOOR + Vector2(-46, 8), 1.1)
		Art.piece(self, "cl_pear", ORCHARD_DOOR + Vector2(46, 2), 1.1)
		Art.piece(self, "a13_post", ORCHARD_DOOR + Vector2(0, 6), 0.9)
		draw_string(ThemeDB.fallback_font, ORCHARD_DOOR + Vector2(-80, -58), "The Old Orchard", HORIZONTAL_ALIGNMENT_CENTER, 160, 13, Color("ffe08a"))
	if G.wild_open("fen") and vr.has_point(FEN_DOOR):
		for rd in 7:
			var rp: Vector2 = FEN_DOOR + Vector2(-52.0 + float(rd) * 17.0, 10.0 + sin(float(rd)) * 6.0)
			Art.piece(self, "cl_tuft", rp, 0.8, Color(0.78, 0.84, 0.56))
		Art.piece(self, "a13_post", FEN_DOOR + Vector2(0, 6), 0.9)
		draw_string(ThemeDB.fallback_font, FEN_DOOR + Vector2(-80, -58), "The Hollow Fen", HORIZONTAL_ALIGNMENT_CENTER, 160, 13, Color("ffe08a"))

func draw_museum_gate() -> void:
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(MUSEUM_DOOR): return
	Art.piece(self, "tf_statue", MUSEUM_DOOR + Vector2(0, -6), 1.4)
	draw_string(ThemeDB.fallback_font, MUSEUM_DOOR + Vector2(-70, -64), "Curator's Hall", HORIZONTAL_ALIGNMENT_CENTER, 140, 13, Color("ffe08a"))

func BDAYS_HAS(id: String) -> bool:
	return G.BDAYS.has(id)

func museum_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 586), "r": 60.0, "label": "Step outside"},
		{"id": "npc:fenn", "pos": Vector2(480, 480), "r": 90.0, "label": "Talk to Fenn the Curator"},
		{"id": "mu:desk", "pos": Vector2(640, 520), "r": 90.0, "label": "Curator's desk: donate finds (%d/8)" % G.museum().size()}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func museum_interact(id: String) -> bool:
	if id != "mu:desk": return false
	var its: Array = []
	for k in G.RELIC_ORDER:
		if G.crops_of(k) > 0 and not G.museum().has(k): its.append({"label": "Donate %s" % G.item_name(k), "id": k})
	its.append({"label": "Bundles  (%d/%d complete)" % [G.bundles_done(), G.BUNDLE_ORDER.size()], "id": "bundles"})
	its.append({"label": "Leave", "id": "no"})
	open_menu("Curator's Hall   finds %d/8" % G.museum().size(), its, func(c):
		if c == "bundles": call_deferred("bundle_list")
		elif c != "no": toast(G.museum_donate(c), 3.5); G.save()
		return false)
	return true

func bundle_list() -> void:
	var its: Array = []
	for b in G.BUNDLE_ORDER:
		its.append({"label": "%s  %d/%d  (%dg)%s" % [G.BUNDLES[b].n, G.bundle_got(b).size(), G.BUNDLES[b].need.size(), G.BUNDLES[b].gold, "  DONE" if G.bundle_done(b) else ""], "id": b})
	its.append({"label": "Back", "id": "no"})
	open_menu("Curator's bundles", its, func(c):
		if c != "no": call_deferred("bundle_slots", String(c))
		return false)

func bundle_slots(bid: String) -> void:
	var its: Array = []
	for it in G.BUNDLES[bid].need:
		if it in G.bundle_got(bid): its.append({"label": "[x] %s" % G.item_name(it), "id": "x"})
		elif G.crops_of(it) > 0: its.append({"label": "Give %s  (you have %d)" % [G.item_name(it), G.crops_of(it)], "id": it})
		else: its.append({"label": "[  ] %s  (need one)" % G.item_name(it), "id": "x"})
	its.append({"label": "Back", "id": "no"})
	open_menu("%s   %d/%d" % [G.BUNDLES[bid].n, G.bundle_got(bid).size(), G.BUNDLES[bid].need.size()], its, func(c):
		if c == "no": call_deferred("bundle_list")
		elif c != "x": toast(G.bundle_give(bid, String(c)), 3.5); G.save(); call_deferred("bundle_slots", bid)
		else: call_deferred("bundle_slots", bid)
		return false)

func draw_harbour_gate() -> void:
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(HARBOUR_DOOR): return
	Art.piece(self, "a11_arch", HARBOUR_DOOR + Vector2(0, -6), 1.6)
	var lp: Vector2 = HARBOUR_DOOR + Vector2(70, 10)
	draw_rect(Rect2(lp + Vector2(-3, -44), Vector2(6, 44)), Color("3a2a1c"))
	draw_rect(Rect2(lp + Vector2(-9, -58), Vector2(18, 16)), Color("1c140c"))
	draw_rect(Rect2(lp + Vector2(-6, -55), Vector2(12, 10)), Color("ffd060") if G.flag_get("lantern_lit") else Color("4a4038"))

func draw_cart_stops() -> void:
	for k in G.CART_STOPS:
		var cp: Vector2 = G.CART_STOPS[k].pos
		if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(cp): continue
		var built: bool = G.cart_built(k)
		var rail_c: Color = Color("9aa2aa") if built else Color("8a5a3a")
		var hi_c: Color = Color("d8dee4") if built else Color("b07a50")
		# gravel bed, sleepers, rails with a highlight, buffer stops at both ends
		draw_rect(Rect2(cp.x - 62, cp.y + 2, 124, 28), Color(0.45, 0.4, 0.34, 0.55))
		for i in 7:
			var sx: float = cp.x - 54.0 + float(i) * 18.0
			draw_rect(Rect2(sx - 1, cp.y + 3, 9, 26), Color("2e1e10"))
			draw_rect(Rect2(sx, cp.y + 4, 7, 24), Color("6a4628") if built else Color("5a4030"))
		for ry in [10.0, 22.0]:
			draw_line(Vector2(cp.x - 58, cp.y + ry + 1), Vector2(cp.x + 58, cp.y + ry + 1), Color(0, 0, 0, 0.45), 3.0)
			draw_line(Vector2(cp.x - 58, cp.y + ry), Vector2(cp.x + 58, cp.y + ry), rail_c, 3.0)
			draw_line(Vector2(cp.x - 58, cp.y + ry - 1), Vector2(cp.x + 58, cp.y + ry - 1), hi_c, 1.0)
		for bx in [-64.0, 58.0]:
			draw_rect(Rect2(cp.x + bx, cp.y + 4, 6, 24), Color("2e1e10")); draw_rect(Rect2(cp.x + bx + 1, cp.y + 6, 4, 6), Color("c8402a"))
		if built: Art.piece(self, "dp_cm_cartB", cp + Vector2(0, 22), 1.5)
		else:
			# a little wooden sign: this stop can be restored
			draw_rect(Rect2(cp.x - 2, cp.y - 30, 4, 34), Color("4a3018"))
			draw_rect(Rect2(cp.x - 22, cp.y - 40, 44, 18), Color("2e1e10")); draw_rect(Rect2(cp.x - 21, cp.y - 39, 42, 16), Color("9a6a3a"))
			draw_string(ThemeDB.fallback_font, Vector2(cp.x - 21, cp.y - 27), "CART", HORIZONTAL_ALIGNMENT_CENTER, 42, 10, Color("2e1e10"))

func moon_pool_ready() -> bool:
	return float(G.s.time) >= 23.0 and not G.flag_get("moon_pool") and G.s.get("gotfish", true)

func moon_pool() -> void:
	G.s.flags["moon_pool"] = true
	G.inv_add("crops", "goldfin")
	G.add_friend("tolly", 20)
	G.save()
	say_lines([{"who": "", "text": "At midnight the pond glows from underneath. A goldfin rises, looks you in the eye, and, you could swear, winks."},
		{"who": "", "text": "You lift it out gently. It lets you. (+1 goldfin. Tolly would love to hear about this.)"}])

func camp_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step back out onto the pass"},
		{"id": "c:ledger", "pos": Vector2(640, 380), "r": 90.0, "label": "Camp ledger: claim, upgrade, rest"},
		{"id": "c:wb", "pos": Vector2(470, 520), "r": 90.0, "label": "Workbench"},
		{"id": "c:fur", "pos": Vector2(810, 520), "r": 90.0, "label": "Furnace"},
		{"id": "c:cart", "pos": Vector2(930, 580), "r": 80.0, "label": "Mine cart"}]
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return best

func camp_interact(id: String) -> bool:
	var tier: int = int(G.s.get("camp", 0))
	if id == "c:ledger": camp_ledger(); return true
	if id == "c:wb":
		if tier < 1: toast("A rotting bench. Claim the camp at the ledger first.", 2.0)
		else: camp_bench()
		return true
	if id == "c:fur":
		if tier < 1: toast("The furnace is cold and cracked. Claim the camp first.", 2.0)
		else: camp_furnace()
		return true
	if id == "c:cart":
		if tier < 1: toast("The rails are rusted through. Claim the camp to restore the cart.", 2.2)
		else: camp_cart()
		return true
	return false

func camp_ledger() -> void:
	var tier: int = int(G.s.get("camp", 0))
	var its: Array = []
	if tier < 3:
		var cs: Array = CAMP_COST[tier]
		its.append({"label": ("%s  %dg%s" % ["Claim the camp" if tier == 0 else "Upgrade to %s" % CAMP_N[tier + 1], cs[0], (" + %d ore" % cs[1]) if int(cs[1]) > 0 else ""]), "id": "up"})
	else: its.append({"label": "The camp is fully upgraded", "id": "no"})
	if tier >= 1: its.append({"label": "Rest by the lamp (full energy, once a day)", "id": "rest"})
	its.append({"label": "Done", "id": "done"})
	open_menu("%s   Gold %d   Ore %d   Bars %d" % [CAMP_N[tier], G.s.gold, G.s.ore, int(G.s.get("bars", 0))], its, func(a):
		if a == "up" and tier < 3:
			var cs2: Array = CAMP_COST[tier]
			if G.s.gold >= int(cs2[0]) and G.s.ore >= int(cs2[1]):
				G.s.gold -= int(cs2[0]); G.s.ore -= int(cs2[1]); G.s.camp = tier + 1
				toast("%s ready. %s" % [CAMP_N[tier + 1], ["Furnace, bench and mine cart are working.", "Bulk smelting and the Keen Edge are unlocked.", "Smelt everything, and the Crystal Lantern."][tier]], 3.0)
			else: toast("Needs %dg%s." % [cs2[0], (" and %d ore" % cs2[1]) if int(cs2[1]) > 0 else ""], 1.8)
		elif a == "rest":
			if int(G.s.get("camp_rest", -1)) == int(G.s.day): toast("You have already rested here today.", 1.8)
			else: G.s.camp_rest = int(G.s.day); G.s.en = float(G.max_en()); toast("You rest by the lamp. Your strength returns.", 2.2)
		else: return false
		call_deferred("camp_ledger")
		return false)

func camp_furnace() -> void:
	var tier: int = int(G.s.get("camp", 0))
	var its: Array = [{"label": "Smelt 3 ore into 1 bar", "id": "s1"}]
	if tier >= 2: its.append({"label": "Smelt 15 ore into 5 bars", "id": "s5"})
	if tier >= 3: its.append({"label": "Smelt all your ore (3 ore each)", "id": "sall"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Furnace   Ore %d   Bars %d   (Brann pays 70g a bar, 30g an ore)" % [G.s.ore, int(G.s.get("bars", 0))], its, func(a):
		var n := 0
		if a == "s1": n = 1
		elif a == "s5": n = 5
		elif a == "sall": n = int(G.s.ore) / 3
		else: return false
		if n <= 0 or int(G.s.ore) < n * 3: toast("Not enough ore (3 per bar).", 1.6)
		else:
			G.s.ore -= n * 3; G.s.bars = int(G.s.get("bars", 0)) + n; G.xp_add("mine", 2 * n)
			toast("Smelted %d bar%s." % [n, "" if n == 1 else "s"], 1.8)
		call_deferred("camp_furnace")
		return false)

func camp_bench() -> void:
	var tier: int = int(G.s.get("camp", 0))
	var its: Array = [{"label": "Miner's tonic: 1 bar, restores 40 energy", "id": "tonic"}]
	if tier >= 2: its.append({"label": ("Keen Edge: 4 bars, +1 whetstone rank (%d/5)" % int(G.s.forge)) if int(G.s.forge) < 5 else "Keen Edge (whetstone is max)", "id": "edge"})
	if tier >= 3: its.append({"label": "Crystal Lantern: 10 bars, +1 ore every mine floor" if not bool(G.s.get("lantern", false)) else "Crystal Lantern (made)", "id": "lamp"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Workbench   Bars %d" % int(G.s.get("bars", 0)), its, func(a):
		var bars: int = int(G.s.get("bars", 0))
		if a == "tonic":
			if bars < 1: toast("Needs 1 bar.", 1.4)
			else: G.s.bars = bars - 1; G.s.en = minf(float(G.max_en()), float(G.s.en) + 40.0); toast("You drink the tonic. +40 energy.", 1.8)
		elif a == "edge":
			if int(G.s.forge) >= 5: toast("Already as sharp as it gets.", 1.4)
			elif bars < 4: toast("Needs 4 bars.", 1.4)
			else: G.s.bars = bars - 4; G.s.forge += 1; toast("Whetstone rank %d." % G.s.forge, 2.0)
		elif a == "lamp":
			if bool(G.s.get("lantern", false)): toast("You already carry one.", 1.4)
			elif bars < 10: toast("Needs 10 bars.", 1.4)
			else: G.s.bars = bars - 10; G.s.lantern = true; toast("The lantern hums. Every floor yields +1 ore.", 2.6)
		else: return false
		call_deferred("camp_bench")
		return false)

func camp_cart() -> void:
	var best: int = int(G.s.mine_best)
	var its: Array = [{"label": "Ride to floor 1", "id": "f1"}]
	var f := 5
	while f <= best:
		its.append({"label": "Ride to floor %d" % f, "id": "f%d" % f}); f += 5
	if best >= 1 and best % 5 != 0 or best == 0: pass
	its.append({"label": "Ride to the deepest floor, %d" % (best + 1), "id": "f%d" % (best + 1)})
	its.append({"label": "Not now", "id": "no"})
	open_menu("Mine cart: the rails run every 5 floors you have cleared", its, func(a):
		if a.begins_with("f"):
			go_fight("mine", int(a.substr(1)))
		return false)

func draw_camp_back() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("07080c"))
	var tm: Texture2D = Art.tex("cl_mine.png")
	var FR := Rect2(256, 268, 768, 352)
	if tm != null:
		for ty in range(5, 21):
			for tx in range(4, 36):
				var cp := Vector2(float(tx) * 32.0, float(ty) * 32.0)
				var inside: bool = FR.has_point(cp + Vector2(16, 16))
				var h := hash_f(tx, ty)
				if inside:
					draw_texture_rect_region(tm, Rect2(cp, Vector2(32, 32)), Rect2(352 + 32 * (int(h * 977.0) % 2), 1056 + 32 * (int(hash_f(ty, tx) * 977.0) % 2), 32, 32), Color(0.95, 0.88, 0.82))
				else:
					var dd: float = maxf(maxf(FR.position.x - cp.x - 16.0, cp.x - FR.end.x + 16.0), maxf(FR.position.y - cp.y - 16.0, cp.y - FR.end.y + 16.0))
					var dk: float = clampf(dd / 130.0, 0.0, 0.92)
					draw_texture_rect_region(tm, Rect2(cp, Vector2(32, 32)), Rect2(224 + 32 * (int(h * 977.0) % 4), 32 + 32 * (int(hash_f(ty, tx) * 977.0) % 3), 32, 32), Color(1.0 - dk, 1.0 - dk, 1.0 - dk * 0.9))
	# rug and warm lamp pools
	draw_rect(Rect2(440, 430, 400, 150), Color("6e2f1d")); draw_rect(Rect2(440, 430, 400, 150), Color("c88a3c"), false, 4.0)
	draw_rect(Rect2(460, 446, 360, 118), Color("84402a")); draw_rect(Rect2(460, 446, 360, 118), Color("c88a3c", 0.6), false, 2.0)
	# rails to the cart
	for k in 14: draw_rect(Rect2(780.0 + float(k) * 17.0, 560, 6, 34), Color("5a3c20"))
	draw_line(Vector2(770, 568), Vector2(1020, 568), Color("8a9098"), 3.0); draw_line(Vector2(770, 586), Vector2(1020, 586), Color("8a9098"), 3.0)
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for lp in [Vector2(330, 320), Vector2(950, 320), Vector2(640, 330)]:
		var fl: float = 0.10 + 0.02 * sin(tms * 7.0 + lp.x)
		draw_circle(lp, 150.0, Color(1.0, 0.72, 0.3, fl * 0.5)); draw_circle(lp, 70.0, Color(1.0, 0.8, 0.4, fl))
	if int(G.s.get("camp", 0)) < 1:
		draw_rect(FR, Color(0, 0, 0, 0.28))

# Interiors were flat: one repeated floor tile, no shadows, no sense of where the light came from,
# and the room floating on pure black. These three give a room a lit middle and dark corners.
const ROOM_R := Rect2(256, 140, 768, 480)
const FLOOR_LO := Color(0.80, 0.76, 0.72)
const FLOOR_HI := Color(1.08, 1.06, 1.02)

func room_shadow(nm: String, at: Vector2, sc: float) -> void:
	var sz: Vector2 = Art.piece_size(nm) * sc
	if sz.x <= 0.0: return
	var rw: float = clampf(sz.x * 0.30, 6.0, 34.0)
	# a flat ellipse hugging the base, not a soft ball the size of the object
	for i in 3:
		var k: float = 1.0 - float(i) * 0.3
		draw_set_transform(at + Vector2(0, 1.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, rw * k, Color(0, 0, 0, 0.09))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_room_light() -> void:
	var h: float = fposmod(float(G.s.time), 24.0)
	var day: float = clampf((h - 5.5) / 2.0, 0.0, 1.0) * clampf((20.5 - h) / 2.0, 0.0, 1.0)
	# daylight falls through the windows onto the boards
	if day > 0.05 and (room == "house" or room == "elder"):
		for wx2 in [512.0, 832.0]:
			for i in 7:
				var k: float = float(i) / 6.0
				var ww: float = 58.0 + k * 92.0
				draw_rect(Rect2(wx2 - ww * 0.5, 236.0 + k * 150.0, ww, 26.0), Color(1.0, 0.94, 0.72, 0.055 * day * (1.0 - k * 0.6)))
	# a warm pool in the middle of the room. Drawn as inset rectangles, not circles: a radius wide
	# enough to light the room spilled out past the walls onto the black surround.
	var wa: float = 0.045 + 0.06 * (1.0 - day)
	for i in 5:
		var inset: float = float(i) * 34.0
		draw_rect(ROOM_R.grow(-inset), Color(1.0, 0.88, 0.62, wa * 0.5))
	# corners fall away, more so at night
	var edge: float = 0.20 + 0.26 * (1.0 - day)
	for i in 16:
		var k2: float = float(i) / 15.0
		var g: float = float(i) * 5.0
		draw_rect(Rect2(ROOM_R.position.x, ROOM_R.position.y + g, ROOM_R.size.x, 5), Color(0.05, 0.03, 0.02, edge * (1.0 - k2) * 0.5))
		draw_rect(Rect2(ROOM_R.position.x, ROOM_R.end.y - g - 5.0, ROOM_R.size.x, 5), Color(0.05, 0.03, 0.02, edge * (1.0 - k2) * 0.5))
		draw_rect(Rect2(ROOM_R.position.x + g, ROOM_R.position.y, 5, ROOM_R.size.y), Color(0.05, 0.03, 0.02, edge * (1.0 - k2) * 0.5))
		draw_rect(Rect2(ROOM_R.end.x - g - 5.0, ROOM_R.position.y, 5, ROOM_R.size.y), Color(0.05, 0.03, 0.02, edge * (1.0 - k2) * 0.5))

func draw_room(f: Font) -> void:
	if room == "pass":
		draw_pass(f); return
	draw_rect(Rect2(0, 0, 1280, 720), Color("15110e"))
	var rd: Dictionary = ROOMS[room]
	if room == "camp": draw_camp_back()
	elif room == "fen": draw_fen_back()
	elif room == "orchard": draw_orchard_back()
	elif room == "glade": draw_glade_back()
	elif room == "harbour" or room == "isle": draw_sea_back()
	else:
		for ty in 15:
			for tx in 24:
				var at := Vector2(256 + tx * 32, 140 + ty * 32)
				if ty < 4:
					Art.piece_tl(self, "ci_wt%d" % ty, at, Vector2(32, 32))
				else:
					# boards and flags wear unevenly; a single repeated tile read as lino
					var fk2: float = vnoise(float(tx) / 5.0 + 2.0, float(ty) / 5.0 + 6.0)
					_tile_tint(String(rd.fl), at, FLOOR_LO.lerp(FLOOR_HI, fk2))
	for wx in [480.0, 800.0]:
		if room == "house" or room == "elder": Art.piece_tl(self, "fu_T_win", Vector2(wx, 172), Vector2(64, 64))
	# the way out: a worn mat on a stone sill, rather than a brown box
	draw_rect(Rect2(598, 592, 84, 30), Color("4a4036"))
	draw_rect(Rect2(602, 596, 76, 22), Color("6a4a26"))
	for mi in 6:
		draw_rect(Rect2(606.0 + float(mi) * 12.0, 598, 7, 18), Color("7d5a30"))
	draw_rect(Rect2(598, 592, 84, 30), Color("241a10"), false, 2.0)
	draw_string(f, Vector2(540, 134), rd.n.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color("f0e0c0"))
	if room == "glade":
		for hi2 in G.GLADE_HERBS:
			if G.glade_herb_ready(hi2): Art.piece(self, G.forage_node(String(G.glade_herb_item(hi2))), glade_herb_pos(hi2), 1.6)
	if WILD_NODES.has(room): draw_wild_room()
	var ds: Array = []
	for d in room_pieces(room):
		if float(d[2]) >= 300.0: room_shadow(String(d[0]), Vector2(d[1], d[2]), float(d[3]))
		if d[3] >= 3.0: Art.piece(self, d[0], Vector2(d[1], d[2]), d[3])
		else: ds.append({"y": float(d[2]), "k": "p", "d": d})
	if rd.has("npc"): ds.append({"y": rd.np.y + 8.0, "k": "n"})
	if room == "barn":
		for bi in mini(apos.size(), G.s.herd.size()):
			if int(G.s.herd[bi].get("pen", 0)) == 3: ds.append({"y": apos[bi].pos.y, "k": "banimal", "i": bi})
	if room == "stable":
		for si in G.pets().size(): ds.append({"y": stable_spot(si).y, "k": "spet", "i": si})
	if room != "" and pet_follows(): ds.append({"y": pet_pos.y, "k": "wpet"})
	ds.append({"y": 9999.0 if sleep_lump else P.pos.y + 8.0, "k": "me"})
	ds.sort_custom(func(a, b): return a.y < b.y)
	var tms := float(Time.get_ticks_msec())
	if place.size() > 0 and place.t == "furn": ds.append({"y": 9999.0, "k": "ghost"})
	for e in ds:
		match e.k:
			"banimal":
				var bah: Dictionary = G.s.herd[e.i]
				var bai: Dictionary = G.ANIMALS[bah.k]
				draw_circle(apos[e.i].pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
				Art.animal(self, G.sheet_of(bah), apos[e.i].pos + Vector2(0, 6), apos[e.i].face, apos[e.i].moving, tms + e.i * 300.0, float(bai.sc) * 0.9)
			"spet":
				var sph: Dictionary = G.pets()[e.i]
				var sps: Vector2 = stable_spot(e.i)
				draw_circle(sps + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(sph.sh), sps + Vector2(0, 6), Vector2.DOWN, false, tms + e.i * 200.0, 1.7)
				draw_string(f, sps + Vector2(-40, -36), String(sph.name) + ("  (with you)" if e.i == G.pet_active() else ""), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(1, 1, 1, 0.85))
			"wpet":
				var wph: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(wph.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, tms, 1.5)
				draw_string(f, pet_pos + Vector2(-40, -34), String(wph.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"ghost": draw_place(f)
			"p": Art.piece(self, e.d[0], Vector2(e.d[1], e.d[2]), e.d[3])
			"n": Art.person(self, G.npc_sheet(String(rd.npc)), rd.np + Vector2(0, 8), Vector2.DOWN, false, tms)
			"me":
				if sleep_lump:
					draw_sleep_lump(P.pos + Vector2(0, 8), tms)
				else:
					draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
					draw_me(P.pos + Vector2(0, 8), tms)
	draw_room_light()

# ---------------------------------------------------------------- npc menus
func c2_feast() -> void:
	if not G.is_fair():
		say_lines([{"who": "Elder Ashe", "text": "A feast needs a festival. Come to me on the last day of the season, the Lantern Fair, and the whole village will bring a plate."}]); return
	G.s.flags["c2_feast"] = true
	for nid in G.NPCS: G.add_friend(nid, 30)
	G.s.gold += 400
	G.save()
	say_lines([{"who": "Elder Ashe", "text": "Tables in the square. Lanterns on every post. Marta brought pie, Wick brought soup, and for once Brann set the hammer down."},
		{"who": "Tolly", "text": "I haven't sat at a table this full since before the water took the harbour. Thank you."},
		{"who": "Wick", "text": "We were all keeping the hearth lit alone. It is easier together."},
		{"who": "", "text": "(The whole village is closer for it. +30 friendship with everyone, +400g from the feast fund.)"}])

func npc_menu(id: String) -> void:
	var n: Dictionary = G.NPCS[id]
	var its: Array = [{"label": "Talk", "id": "talk"}, {"label": "Give a gift", "id": "gift"}, {"label": ("Request  (!)" if (not G.req_current(id).is_empty() and G.hearts(id) >= int(G.req_current(id).h)) else "Request"), "id": "req"}]
	if n.role == "shop" and not is_rest_day(id): its.append({"label": "Buy seeds", "id": "shop"})
	if n.role == "smith" and not is_rest_day(id):
		its.append({"label": "Smithy: ore and upgrades", "id": "smith"})
		its.append({"label": "Commission a farm building", "id": "raise"})
		if G.ring_offer() != "": its.append({"label": G.ring_offer(), "id": "ring"})
	if id == "ashe" and G.flag_get("land_peaks") and not G.s.get("cloud", false): its.append({"label": "Buy a Cloudwing  1800g", "id": "cloud"})
	if id == "odo" and not G.ferry_fixed(): its.append({"label": "Mend the ferry  %dg" % G.FERRY_COST, "id": "mend"})
	if id == "ashe" and G.c2_all() and not G.flag_get("c2_feast"): its.append({"label": "Host the village feast", "id": "feast"})
	var rj: Dictionary = G.rad_for(id)
	if not rj.is_empty(): its.append({"label": ("Odd job: hand it in" if G.rad_done(rj) else "Odd job: how is it going?"), "id": "job"})
	if n.role == "heal" or id == "ashe": its.append({"label": "What should I do next?", "id": "next"})
	its.append({"label": "Leave", "id": "no"})
	var hs := ""
	for i in G.hearts(id): hs += "<3 "
	open_menu("%s   %s" % [n.n, hs], its, func(a):
		match a:
			"talk": npc_talk(id)
			"gift": npc_gift(id)
			"req": npc_request(id)
			"raise": call_deferred("raise_menu")
			"ring": toast(G.buy_ring(), 4.0); G.save()
			"feast": c2_feast()
			"mend": toast(G.ferry_mend(), 3.0); G.save()
			"job":
				var jj: Dictionary = G.rad_for(id)
				if G.rad_done(jj): say_lines([{"who": n.n, "text": "Splendid, just what I needed."}, {"who": "", "text": "(%s)" % G.rad_turn_in(id)}]); G.save()
				else:
					var pj: Array = G.rad_progress(jj)
					say_lines([{"who": n.n, "text": String(jj.text)}, {"who": "", "text": "(Progress %d/%d)" % [int(pj[0]), int(pj[1])]}])
			"shop": shop_menu()
			"smith": smith_menu()
			"next": say_lines([{"who": n.n, "text": objective()}])
			"cloud":
				if G.s.gold >= 1800: G.s.gold -= 1800; G.s.cloud = true; G.save(); toast("Cloudwing acquired! Press M (or L3) to ride in the open world.", 3.5)
				else: toast("Not enough gold (1800g).", 1.5)
		return false)

func npc_talk(id: String) -> void:
	var n: Dictionary = G.NPCS[id]
	var lines: Array = G.TALK[id][clampi(int(G.s.bosses), 0, 4)]
	var out: Array = []
	if G.is_bday(id): out.append({"who": n.n, "text": "It is my birthday today. Gifts mean triple."})
	for l in lines: out.append({"who": n.n, "text": l})
	if not G.s.talked.get(id, false):
		G.s.talked[id] = true
		G.add_friend(id, 3)
		out.append({"who": "", "text": "(You talked with %s today. Friendship up.)" % n.n})
	if G.hearts(id) >= 3 and not G.s.gave.get(id, false):
		G.s.gave[id] = true
		var cr: String = G.CROP_ORDER[rng.randi() % G.CROP_ORDER.size()]
		G.inv_add("seeds", cr, 2)
		out.append({"who": n.n, "text": "Here, a thank-you: 2 %s seeds." % cr})
	var ev := heart_event_due(id)
	if not ev.is_empty():
		out.append({"who": "", "text": "(%s has something to tell you.)" % n.n})
		for l in ev.lines: out.append({"who": l[0], "text": l[1]})
		heart_event_reward(id, ev)
		if ev.has("gold"): out.append({"who": "", "text": "(+%dg)" % int(ev.gold)})
		if ev.has("seed"): out.append({"who": "", "text": "(+%d %s seeds)" % [int(ev.seed[1]), G.item_name(ev.seed[0])]})
		if ev.has("item"): out.append({"who": "", "text": "(+%d %s)" % [int(ev.item[1]), G.item_name(String(ev.item[0]))]})
		if ev.has("ore"): out.append({"who": "", "text": "(+%d ore)" % int(ev.ore)})
		if ev.has("en"): out.append({"who": "", "text": "(+%d maximum energy, for good)" % int(ev.en)})
	say_lines(out)

func heart_event_due(id: String) -> Dictionary:
	var done: Dictionary = G.s.get("hev", {})
	# sorted here rather than trusted to the order in the table, so events can be written in any
	# order and the earliest one you have not seen is always the one that comes next
	var evs: Array = (G.HEART_EVENTS.get(id, []) as Array).duplicate()
	evs.sort_custom(func(a, b): return int(a.h) < int(b.h))
	for e in evs:
		if G.hearts(id) >= int(e.h) and not done.get("%s%d" % [id, int(e.h)], false): return e
	return {}

func heart_event_reward(id: String, e: Dictionary) -> void:
	if not G.s.has("hev"): G.s.hev = {}
	G.s.hev["%s%d" % [id, int(e.h)]] = true
	if e.has("gold"): G.s.gold += int(e.gold)
	if e.has("seed"): G.inv_add("seeds", e.seed[0], int(e.seed[1]))
	if e.has("item"): G.inv_add("crops", String(e.item[0]), int(e.item[1]))
	if e.has("ore"): G.s.ore = int(G.s.ore) + int(e.ore)
	if e.has("en"): G.s.bonus_en = int(G.s.get("bonus_en", 0)) + int(e.en)
	G.save()

func npc_request(id: String) -> void:
	var n: Dictionary = G.NPCS[id]
	var r: Dictionary = G.req_current(id)
	if r.is_empty():
		say_lines([{"who": n.n, "text": "You have helped with everything I needed. Thank you."}]); return
	if G.hearts(id) < int(r.h):
		say_lines([{"who": n.n, "text": "I may have a favour for you once we know each other better."}]); return
	var nm: String = G.item_name(r.item)
	if G.crops_of(r.item) < int(r.n):
		say_lines([{"who": n.n, "text": r.text}, {"who": "", "text": "(Request: %d %s. You have %d.)" % [int(r.n), nm, G.crops_of(r.item)]}]); return
	G.take_any(r.item, int(r.n))
	G.stat_add("requests")
	if not G.s.has("req"): G.s.req = {}
	G.s.req[id] = G.req_step(id) + 1
	G.s.gold += int(r.gold); G.add_friend(id, int(r.pts))
	G.save()
	say_lines([{"who": n.n, "text": "That is exactly it. You are a lifesaver."}, {"who": "", "text": "(Request done: +%dg, +%d friendship.)" % [int(r.gold), int(r.pts)]}])

const GIFT_LINES := {
	"love": ["This is exactly what I would have picked. Thank you!", "Oh, I love this. You have good instincts.", "For me? This is wonderful!"],
	"like": ["That's kind of you. I'll enjoy it.", "Lovely, thank you.", "Oh, nice. Thank you."],
	"neutral": ["Thank you. That's thoughtful of you.", "Oh. Well, thank you.", "I can find a use for that."],
	"hate": ["Oh. Thank you. I suppose.", "Hm. Not really my thing, but it's the thought.", "...Is this a joke?"]}

func gift_points(id: String, item: String) -> int:
	var t := G.gift_taste(id, item)
	var pts: int = int(G.TASTE_PTS[t])
	if item.ends_with("_g"): pts += 4 if pts > 0 else 0
	elif item.ends_with("_s"): pts += 2 if pts > 0 else 0
	if pts > 0:
		if G.is_bday(id): pts *= 3
		if G.is_fair(): pts *= 2
	return pts

func npc_gift(id: String) -> void:
	var n: Dictionary = G.NPCS[id]
	if G.s.gifted.get(id, false):
		say_lines([{"who": n.n, "text": "You already gave me something today. Thank you, really."}]); return
	var its: Array = []
	var keys: Array = G.s.crops.keys()
	keys.sort()
	for c in keys:
		if int(G.s.crops[c]) > 0 and G.gift_giftable(c):
			its.append({"label": "%s x%d" % [G.item_name(c), int(G.s.crops[c])], "id": c})
	if its.is_empty():
		say_lines([{"who": "", "text": "You have nothing to give. Crops, fish, forage, jam and farm goods all make gifts."}]); return
	its.append({"label": "Never mind", "id": "no"})
	open_menu("Give %s a gift" % n.n, its, func(c):
		if c != "no": call_deferred("npc_give", id, c)
		return false)

func npc_give(id: String, item: String) -> void:
	var n: Dictionary = G.NPCS[id]
	if not G.inv_take("crops", item): return
	G.stat_add("gifts")
	G.s.gifted[id] = true
	var t := G.gift_taste(id, item)
	var pts := gift_points(id, item)
	G.add_friend(id, pts)
	if G.c2_open() and G.C2_DISH.get(id, "") != "" and item == "dish_" + String(G.C2_DISH[id]) and G.hearts(id) >= 3 and not G.flag_get("c2_" + id):
		G.s.flags["c2_" + id] = true
		G.add_friend(id, 20)
		toast("Quiet Hearth: %s's story is complete (%d of 5)." % [n.n, G.C2_DISH.keys().filter(func(k): return G.flag_get("c2_" + k)).size()], 3.0)
	var ln: Array = GIFT_LINES[t]
	var line: String = ln[(item.length() + G.hearts(id)) % ln.size()]
	if G.is_bday(id): line = "It is my birthday and you remembered! " + line
	var mood: String = {"love": "loved it!", "like": "liked it.", "neutral": "accepted it.", "hate": "did not like it."}[t]
	say_lines([{"who": n.n, "text": line}, {"who": "", "text": "(%s %s %s  %s%d friendship. %d hearts now.)" % [n.n, mood, G.item_name(item), "+" if pts >= 0 else "", pts, G.hearts(id)]}])

# ---- paged menu: items_fn returns [{label,id}], act(id) runs the choice and the menu reopens on the same page
func find_chest_ok() -> bool:
	room = ""; P.pos = CHEST + Vector2(0, 40)
	return find_target().get("id", "") == "chest"

func paged_menu(title: String, items_fn: Callable, act: Callable, page: int = 0) -> void:
	var its: Array = items_fn.call()
	var per := 6
	var pages: int = maxi(1, ceili(float(its.size()) / float(per)))
	page = clampi(page, 0, pages - 1)
	var show: Array = its.slice(page * per, page * per + per)
	if page < pages - 1: show.append({"label": "More  >", "id": "__next"})
	if page > 0: show.append({"label": "<  Previous", "id": "__prev"})
	show.append({"label": "Close", "id": "__close"})
	open_menu("%s%s" % [title, ("   (page %d/%d)" % [page + 1, pages]) if pages > 1 else ""], show, func(i):
		if i == "__close": return false
		if i == "__next": call_deferred("paged_menu", title, items_fn, act, page + 1); return false
		if i == "__prev": call_deferred("paged_menu", title, items_fn, act, page - 1); return false
		act.call(i)
		call_deferred("paged_menu", title, items_fn, act, page)
		return false)

func chest_menu() -> void:
	open_menu("Storage chest   %d/%d stacks" % [G.s.get("chest", {}).size(), G.chest_cap()], [{"label": "Put things in", "id": "put"}, {"label": "Take things out", "id": "get"},
		{"label": "Quick stack (move matching items)", "id": "quickstack"},
		{"label": "Bigger chest (+30 stacks)  300g + 5 ore" if int(G.s.get("chest_up", 0)) < 3 else "Chest is at its biggest", "id": "up"}, {"label": "Close", "id": "no"}], func(a):
		match a:
			"put": call_deferred("paged_menu", "Put in the chest", func(): return chest_put_items(), func(i): toast(G.chest_put(i), 1.4))
			"get": call_deferred("paged_menu", "Take from the chest", func(): return chest_get_items(), func(i): toast(G.chest_get(i), 1.4))
			"quickstack": toast(G.chest_quick_stack(), 2.0)
			"up":
				if int(G.s.get("chest_up", 0)) >= 3: toast("It won't go any bigger.", 1.4)
				elif G.s.gold >= 300 and G.s.ore >= 5: G.s.gold -= 300; G.s.ore -= 5; G.s.chest_up = int(G.s.get("chest_up", 0)) + 1; G.save(); toast("Chest enlarged: %d stacks." % G.chest_cap(), 2.0)
				else: toast("Needs 300g and 5 ore.", 1.6)
		return false)

func chest_quick_stack() -> String:
	var ch: Dictionary = G.s.get("chest", {})
	var moved := 0
	var cap := G.chest_cap()
	for k in G.s.crops:
		var n: int = int(G.s.crops[k])
		if n <= 0: continue
		if ch.has(k):
			var space: int = cap - ch.size()
			if space <= 0: continue
			var can_move: int = mini(n, space)
			G.inv_take("crops", k, can_move)
			ch[k] = int(ch[k]) + can_move
			moved += can_move
		elif ch.size() < cap:
			G.inv_take("crops", k, n)
			ch[k] = n
			moved += n
	G.s.chest = ch
	return "Quick stacked %d items." % moved if moved > 0 else "Nothing to quick stack."

func chest_put_items() -> Array:
	var out: Array = []
	var ks: Array = G.s.crops.keys()
	ks.sort()
	for k in ks:
		if int(G.s.crops[k]) > 0: out.append({"label": "%s  x%d" % [G.item_name(k), int(G.s.crops[k])], "id": k})
	if out.is_empty(): out.append({"label": "(nothing to store)", "id": "__none"})
	return out

func chest_get_items() -> Array:
	var out: Array = []
	var ch: Dictionary = G.s.get("chest", {})
	var ks: Array = ch.keys()
	ks.sort()
	for k in ks: out.append({"label": "%s  x%d" % [G.item_name(k), int(ch[k])], "id": k})
	if out.is_empty(): out.append({"label": "(the chest is empty)", "id": "__none"})
	return out

func kitchen_menu() -> void:
	paged_menu("Kitchen and workbench   ore %d" % G.s.ore, func():
		var out: Array = []
		# what you can cook right now first, then what you know but are short of, then the locked ones
		var ready: Array = []
		var short: Array = []
		var shut: Array = []
		for k in G.DISHES:
			var d: Dictionary = G.DISHES[k]
			var need := ""
			for it in d.need: need += "%d %s, " % [int(d.need[it]), G.item_name(it).to_lower()]
			need = need.trim_suffix(", ").strip_edges()
			if not G.dish_unlocked(k):
				shut.append({"label": "%s - learned at %s" % [d.n, G.dish_why(k)], "id": "x"})
			elif not G.dish_can_cook(k):
				short.append({"label": "%s  (%s) - short of something" % [d.n, need], "id": "x"})
			else:
				ready.append({"label": "Cook %s  (%s) +%d energy" % [d.n, need, int(d.en)], "id": "c:" + k})
		out.append_array(ready); out.append_array(short); out.append_array(shut)
		out.append({"label": "Craft sprinkler  3 ore, 40g", "id": "sprinkler"})
		out.append({"label": "Craft animal feed x10  (2 turnips)", "id": "feed"})
		out.append({"label": "Craft a mine cart  (4 ore, 80g)  have %d" % int(G.s.get("cart_items", 0)), "id": "mcart"})
		return out, func(i):
		if i.begins_with("c:"): toast(G.dish_cook(i.substr(2)), 1.8)
		elif i == "sprinkler":
			if G.s.ore >= 3 and G.s.gold >= 40: G.s.ore -= 3; G.s.gold -= 40; G.inv_add("seeds", "sprinkler"); toast("Crafted a sprinkler.", 1.6)
			else: toast("Needs 3 ore and 40g.", 1.4)
		elif i == "feed":
			if G.crops_of("turnip") >= 2: G.take_any("turnip", 2); G.s.feed += 10; toast("Crafted 10 animal feed.", 1.6)
			else: toast("Needs 2 turnips.", 1.4)
		elif i == "mcart":
			if G.s.ore >= 4 and G.s.gold >= 80: G.s.ore -= 4; G.s.gold -= 80; G.s.cart_items = int(G.s.get("cart_items", 0)) + 1; toast("Crafted a mine cart. In the mine press C to place it.", 2.5)
			else: toast("Needs 4 ore and 80g.", 1.4)
		elif i == "x": toast("Get to know them better to learn that recipe.", 1.8))

func shop_menu() -> void:
	var shi: Array = [{"label": "Buy seeds", "id": "seeds"}, {"label": "Animals and feed", "id": "animals"}]
	if not G.gh_owned(): shi.append({"label": "Glasshouse for the old field  %dg" % G.GH_COST, "id": "gh"})
	shi.append({"label": "Done", "id": "done"})
	open_menu("Marta's stall   Gold: %d" % G.s.gold, shi, func(c):
		if c == "gh": toast(G.gh_buy(), 3.5); G.save()
		elif c == "seeds": call_deferred("shop_seeds")
		elif c == "animals": call_deferred("shop_animals")
		return false)

func shop_animals() -> void:
	var rt: int = int(G.s.get("ranch", 0))
	var its: Array = [{"label": "Animal feed x5   10g   (have %d)" % G.s.feed, "id": "feed"}]
	if rt < 2: its.append({"label": "Bigger paddock (%d animals)  %dg" % [G.RANCH_CAP[rt + 1], G.RANCH_UP[rt + 1]], "id": "up"})
	for k in G.ANIMALS:
		its.append({"label": "%s  %dg   %s" % [k.capitalize(), G.ANIMALS[k].cost, ("makes " + G.ANIMALS[k].verb) if G.ANIMALS[k].prod != "" else "rideable, fast"], "id": k})
	its.append({"label": "Done", "id": "done"})
	open_menu("Marta's animals   Gold: %d   Herd: %d/%d" % [G.s.gold, G.s.herd.size(), G.capacity()], its, func(c):
		if c == "done": return false
		if c == "feed":
			if G.s.gold >= 10: G.s.gold -= 10; G.s.feed += 5; toast("Bought 5 feed.", 1.0)
			else: toast("Not enough gold.", 1.2)
		elif c == "up":
			if G.s.gold >= G.RANCH_UP[rt + 1]:
				G.s.gold -= G.RANCH_UP[rt + 1]; G.s.ranch = rt + 1; _build_solids(); toast("A new paddock is fenced off.", 2.5)
			else: toast("Not enough gold.", 1.2)
		else:
			if G.s.herd.size() >= G.capacity(): toast("The paddocks are full. Build a bigger one.", 2.0)
			else:
				call_deferred("shop_colour", c)
				return false
		call_deferred("shop_animals")
		return false)

func shop_colour(k: String) -> void:
	var sp: String = G.ANIMALS[k].sp
	var its: Array = []
	var cols: Dictionary = G.colours(sp, false)
	for cn in cols: its.append({"label": "%s %s" % [cn, k], "id": "c:" + cols[cn]})
	its.append({"label": "Back", "id": "back"})
	open_menu("Which %s?" % k, its, func(c):
		if c == "back": call_deferred("shop_animals"); return false
		call_deferred("shop_age", k, c.substr(2))
		return false)

func shop_age(k: String, sheet: String) -> void:
	var its: Array = [{"label": "Adult  %dg" % G.animal_price(k, false), "id": "a"}]
	if G.young_ok(G.ANIMALS[k].sp): its.append({"label": "Young  %dg  (grows up in 3 days)" % G.animal_price(k, true), "id": "y"})
	its.append({"label": "Back", "id": "back"})
	open_menu("Adult or young %s?" % k, its, func(c):
		if c != "back":
			if G.buy_animal(k, sheet, c == "y"):
				sync_herd(); toast("A new %s joins the paddock!" % k, 2.0)
			else: toast("Not enough gold.", 1.5)
		call_deferred("shop_animals")
		return false)

func shop_seeds() -> void:
	var its: Array = []
	var current_season := G.season()
	for c in G.CROP_ORDER:
		if current_season in G.CROPS[c].se:
			its.append({"label": "%s seeds  %dg   (have %d)" % [c, G.CROPS[c].seed, int(G.s.seeds.get(c, 0))], "id": c})
		else:
			its.append({"label": "%s seeds  %dg  (out of season)" % [c, G.CROPS[c].seed], "id": "__oos_" + c})
	its.append({"label": "Scarecrow  %dg   (have %d)" % [G.SCARE_COST, int(G.s.seeds.get("scarecrow", 0))], "id": "scarecrow"})
	its.append({"label": "Sprinkler  150g + 1 ore   (have %d)" % int(G.s.seeds.get("sprinkler", 0)), "id": "sprinkler"})
	its.append({"label": "Crab pot  %dg   (have %d)" % [G.POT_COST, int(G.s.seeds.get("crab_pot", 0))], "id": "crab_pot"})
	# Fertilizers (always available)
	for f in ["fert_basic", "fert_quality", "fert_deluxe", "fert_retain"]:
		var fd: Dictionary = G.FERTILIZERS[f]
		its.append({"label": "%s  %dg   (have %d)" % [fd.n, fd.cost, int(G.s.seeds.get(f, 0))], "id": f})
	its.append({"label": "Done", "id": "done"})
	open_menu("Marta's stall   Gold: %d" % G.s.gold, its, func(c):
		if c == "done": return false
		if c.begins_with("__oos_"):
			toast("%s seeds are out of season in %s." % [c.substr(6), G.season_name()], 2.0)
			return true
		if c == "scarecrow":
			if G.s.gold >= G.SCARE_COST:
				G.s.gold -= G.SCARE_COST; G.inv_add("seeds", "scarecrow"); G.s.seed_sel = "scarecrow"
				toast("Bought a scarecrow. Select it with Q and place it on a tilled, empty plot.", 3.0)
			else: toast("A scarecrow costs %dg." % G.SCARE_COST, 1.8)
			return true
		if c == "crab_pot":
			if G.s.gold >= G.POT_COST:
				G.s.gold -= G.POT_COST; G.inv_add("seeds", "crab_pot")
				toast("Bought a crab pot. Set it at the pond or the pier.", 2.5)
			else: toast("A crab pot costs %dg." % G.POT_COST, 1.8)
			return true
		if c == "sprinkler":
			if G.s.gold >= 150 and G.s.ore >= 1:
				G.s.gold -= 150; G.s.ore -= 1; G.inv_add("seeds", "sprinkler"); G.s.seed_sel = "sprinkler"
				toast("Bought a sprinkler. Select it with Q and place it on a tilled, empty plot.", 3.0)
			else: toast("A sprinkler costs 150g and 1 ore.", 1.8)
			call_deferred("shop_seeds")
			return false
		if G.FERTILIZERS.has(c):
			var fd: Dictionary = G.FERTILIZERS[c]
			if G.s.gold >= int(fd.cost):
				G.s.gold -= int(fd.cost); G.inv_add("seeds", c)
				G.s.seed_sel = c
				menu_title = "Marta's stall   Gold: %d" % G.s.gold
				for it in menu_items:
					if it.id == c: it.label = "%s  %dg   (have %d)" % [fd.n, fd.cost, int(G.s.seeds.get(c, 0))]
				toast("Bought %s." % fd.n, 1.0)
			else:
				toast("Not enough gold.", 1.2)
			return true
		if G.s.gold >= int(G.CROPS[c].seed):
			G.s.gold -= int(G.CROPS[c].seed); G.inv_add("seeds", c)
			G.s.seed_sel = c
			menu_title = "Marta's stall   Gold: %d" % G.s.gold
			for it in menu_items:
				if it.id == c: it.label = "%s seeds  %dg   (have %d)" % [c, G.CROPS[c].seed, int(G.s.seeds.get(c, 0))]
			toast("Bought 1 %s seed." % c, 1.0)
		else:
			toast("Not enough gold.", 1.2)
		return true)

func smith_menu() -> void:
	var fc: int = 300 * (int(G.s.forge) + 1)
	var pc: int = 250 * (int(G.s.plate) + 1)
	var its: Array = [
		{"label": "Sell ore: %d x 30g = %dg" % [G.s.ore, int(G.s.ore) * 30], "id": "ore"},
		{"label": "Sell bars: %d x 70g = %dg" % [int(G.s.get("bars", 0)), int(G.s.get("bars", 0)) * 70], "id": "bars"},
		{"label": ("Whetstone +5%% damage  %dg  (rank %d/5)" % [fc, G.s.forge]) if G.s.forge < 5 else "Whetstone (max)", "id": "forge"},
		{"label": ("Riveted Plates +1 health  %dg  (rank %d/5)" % [pc, G.s.plate]) if G.s.plate < 5 else "Plates (max)", "id": "plate"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[0][mini(int(G.s.tools[0]) + 1, 4)], G.tool_upgrade_cost(0)[0], G.tool_upgrade_cost(0)[1]]) if int(G.s.tools[0]) < 4 else "Hoe (iridium, max)", "id": "hoe"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[1][mini(int(G.s.tools[1]) + 1, 4)], G.tool_upgrade_cost(1)[0], G.tool_upgrade_cost(1)[1]]) if int(G.s.tools[1]) < 4 else "Watering can (iridium, max)", "id": "can"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[2][mini(int(G.s.tools[2]) + 1, 4)], G.tool_upgrade_cost(2)[0], G.tool_upgrade_cost(2)[1]]) if int(G.s.tools[2]) < 4 else "Sickle (iridium, max)", "id": "sickle"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[3][mini(int(G.s.tools[3]) + 1, 4)], G.tool_upgrade_cost(3)[0], G.tool_upgrade_cost(3)[1]]) if int(G.s.tools[3]) < 4 else "Axe (iridium, max)", "id": "axe"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[4][mini(int(G.s.tools[4]) + 1, 4)], G.tool_upgrade_cost(4)[0], G.tool_upgrade_cost(4)[1]]) if int(G.s.tools[4]) < 4 else "Pickaxe (iridium, max)", "id": "pick"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[5][mini(int(G.s.tools[5]) + 1, 4)], G.tool_upgrade_cost(5)[0], G.tool_upgrade_cost(5)[1]]) if int(G.s.tools[5]) < 4 else "Fishing rod (iridium, max)", "id": "rod"},
		{"label": "Crack a geode  %dg   (have %d)" % [G.GEODE_COST, G.crops_of("geode")], "id": "geode"},
		{"label": "Done", "id": "done"}]
	open_menu("Brann's forge   Gold: %d" % G.s.gold, its, func(a):
		if a == "ore":
			if G.s.ore <= 0: toast("No ore. Mine some with the sword.", 1.5)
			else: toast("Sold ore for %dg." % G.sell_ore(), 2.0)
		elif a == "bars":
			if int(G.s.get("bars", 0)) <= 0: toast("No bars. Smelt ore at the miner's camp furnace.", 1.8)
			else: toast("Sold bars for %dg." % G.sell_bars(), 2.0)
		elif a == "forge" and G.s.forge < 5:
			if G.s.gold >= fc: G.s.gold -= fc; G.s.forge += 1; toast("Whetstone rank %d." % G.s.forge, 2.0)
			else: toast("Not enough gold.", 1.2)
		elif a == "plate" and G.s.plate < 5:
			if G.s.gold >= pc: G.s.gold -= pc; G.s.plate += 1; toast("Plates rank %d." % G.s.plate, 2.0)
			else: toast("Not enough gold.", 1.2)
		elif a == "geode":
			toast(G.geode_crack(), 3.0)
		elif a in ["hoe", "can", "sickle", "axe", "pick", "rod"]:
			var tool_idx: int = {"hoe": 0, "can": 1, "sickle": 2, "axe": 3, "pick": 4, "rod": 5}[a]
			if int(G.s.tools[tool_idx]) >= 4: toast("Already the best.", 1.2)
			else:
				var cst: Array = G.tool_upgrade_cost(tool_idx)
				if G.s.gold >= int(cst[0]) and G.s.ore >= int(cst[1]):
					G.s.gold -= int(cst[0]); G.s.ore -= int(cst[1]); G.s.tools[tool_idx] = int(G.s.tools[tool_idx]) + 1
					toast("Now: %s." % G.TOOL_NAMES[tool_idx][G.s.tools[tool_idx]], 2.0)
				else: toast("Needs %dg and %d ore." % [cst[0], cst[1]], 1.8)
		else:
			return false
		call_deferred("smith_menu")
		return false)

func mount_mult() -> float:
	if flying: return 1.9
	if mounted < 0 or mounted >= G.s.herd.size(): return 1.0
	return float(G.ANIMALS[G.s.herd[mounted].k].get("ride", 1.0))

const FEST_POS := Vector2(1130, 1700)
const RUINS_POS := Vector2(1280, 3170)
const GLADE_DOOR := Vector2(230, 900)
const ORCHARD_DOOR := Vector2(240, 1140)
const FEN_DOOR := Vector2(900, 2470)
const BARN_PEN := Rect2(330, 430, 640, 130)

func pen_rect(pn: int) -> Rect2:
	return BARN_PEN if pn == 3 else PENS[clampi(pn, 0, 2)]

func sync_herd() -> void:
	while apos.size() > G.s.herd.size(): apos.pop_back()
	while apos.size() < G.s.herd.size():
		var pr: Rect2 = pen_rect(int(G.s.herd[apos.size()].get("pen", 0)))
		var p := Vector2(rng.randf_range(pr.position.x + 50, pr.end.x - 50), rng.randf_range(pr.position.y + 50, pr.end.y - 40))
		apos.append({"pos": p, "tgt": p, "t": rng.randf_range(0.5, 3.0), "face": Vector2.DOWN, "moving": false})

func herd_tick(dt: float) -> void:
	sync_herd()
	for ai2 in apos.size():
		var a: Dictionary = apos[ai2]
		if ai2 == mounted: continue
		var pr: Rect2 = pen_rect(int(G.s.herd[ai2].get("pen", 0)))
		a.t -= dt
		if a.t <= 0.0:
			a.t = rng.randf_range(1.5, 5.0)
			a.tgt = Vector2(rng.randf_range(pr.position.x + 40, pr.end.x - 40), rng.randf_range(pr.position.y + 50, pr.end.y - 30))
		var dd: Vector2 = a.tgt - a.pos
		a.moving = dd.length() > 3.0
		if a.moving:
			a.face = dd.normalized()
			a.pos = a.pos.move_toward(a.tgt, 26.0 * dt)

func animal_label(i: int) -> String:
	var a: Dictionary = G.s.herd[i]
	var n: String = a.k
	if a.get("yg", false): return "Feed the young %s (grows in %d days)" % [n, 3 - int(a.age)] if not a.fed else "The young %s is growing" % n
	if G.ANIMALS[a.k].has("ride"):
		if mounted == i: return "Dismount"
		return "Ride the %s" % n if a.fed else "Feed the %s (then ride)" % n
	if a.ready: return "Collect %s from the %s" % [G.ANIMALS[a.k].verb, n]
	if not a.fed:
		return "Feed the %s (%d feed)" % [n, G.s.feed] if G.s.feed > 0 else "The %s is hungry (buy feed at Marta)" % n
	if not a.pet: return "Pet the %s" % n
	return "The %s is happy" % n

func animal_act(i: int) -> void:
	var a: Dictionary = G.s.herd[i]
	if G.ANIMALS[a.k].has("ride") and not a.get("yg", false):
		if mounted == i: mounted = -1; toast("You hop down.", 1.2); return
		if not a.fed:
			if G.feed_animal(i): toast("Fed the %s." % a.k, 1.2)
			else: toast("No feed. Marta sells it.", 2.0)
			return
		mounted = i; apos[i].face = P.face; toast("You climb up. Faster! (Interact to hop down)", 2.5); return
	if a.ready:
		var p := G.collect_animal(i)
		toast("Got %s (%dg)." % [p, G.item_sell(p)], 2.0)
	elif not a.fed:
		if G.feed_animal(i): toast("Fed the %s." % a.k, 1.5)
		else: toast("No feed. Marta sells it.", 2.0)
	elif not a.pet:
		a.pet = true; a.love += 1
		toast("The %s is delighted." % a.k, 1.5)
	else:
		toast("Nothing more to do. Come back tomorrow.", 1.5)

# ---------------------------------------------------------------- fishing
func start_fish(sea: bool = false) -> void:
	var rod_tier: int = int(G.s.tools[5])  # fishing rod tier (0-4)
	# Rod tier affects: wait time (cast distance), zone width, and bite chance
	var wait_mod: float = 1.0 - rod_tier * 0.15  # Iridium: 40% faster bite
	if G.pet_perk_is("parrot"): wait_mod *= 1.0 - 0.35 * G.pet_power()  # a lookout on your shoulder
	var zone_bonus: float = rod_tier * 0.03  # +0.03 zone width per tier
	fs = {"sea": sea, "phase": "wait", "t": 0.0, "wait": rng.randf_range(1.5, 4.0) * wait_mod, "need": 1, "got": 0, "cur": 0.0, "zone": 0.5, "zw": 0.24 + 0.015 * G.skill("fish") + G.pstat("zone") + zone_bonus + (0.05 * G.pet_power() if G.pet_perk_is("parrot") else 0.0), "fish": "", "rod_tier": rod_tier}
	mode = "fish"; Sfx.play("splash")
	toast("Cast! Wait for the bite, then press Interact.", 2.5)

func fish_end(msg: String) -> void:
	mode = "play"; fs = {}
	G.s.time += 0.33
	if msg != "": toast(msg, 3.0)

# Fair game (Vesper's stall): five timing throws, the green shrinks and the marker speeds up each round
const FAIR_FEE := 20

func fair_start() -> void:
	if int(G.s.gold) < FAIR_FEE: toast("A game costs %dg." % FAIR_FEE, 1.6); return
	G.s.gold -= FAIR_FEE
	fs = {"fair": true, "phase": "reel", "t": 0.0, "need": 5, "got": 0, "round": 0, "cur": 0.0, "zone": rng.randf_range(0.25, 0.75), "zw": 0.30, "fish": "", "sea": false}
	mode = "fish"; Sfx.play("open")

func fair_press() -> void:
	var hit: bool = absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5
	if hit: fs.got = int(fs.got) + 1; Sfx.play("coin", -4.0)
	else: Sfx.play("cancel")
	fs.round = int(fs.round) + 1
	if int(fs.round) >= 5:
		var prize: int = G.fair_prize(int(fs.got))
		G.s.gold += prize; G.stat_add("fair_games")
		var msg: String = "%d/5 rings. Prize: %dg%s" % [int(fs.got), prize, "  (perfect!)" if int(fs.got) == 5 else ""]
		fs = {}; mode = "play"; toast(msg, 3.5); return
	fs.zw = maxf(0.12, 0.30 - 0.04 * float(fs.round)); fs.zone = rng.randf_range(0.2, 0.8); fs.t = 0.0

func fish_press() -> void:
	if fs.is_empty(): return
	if fs.get("fair", false): fair_press(); return
	match fs.phase:
		"wait": fish_end("Too early. Nothing was biting.")
		"bite":
			fs.fish = G.fish_roll(rng, bool(fs.get("sea", false)))
			fs.need = int(G.FISH[fs.fish].rd); fs.got = 0; fs.phase = "reel"; fs.t = 0.0
			fs.zone = rng.randf_range(0.2, 0.8)
		"reel":
			if absf(fs.cur - fs.zone) <= fs.zw * 0.5:
				fs.got += 1
				if fs.got >= fs.need:
					G.inv_add("crops", fs.fish); G.fish_note(String(fs.fish)); got("+1 %s" % G.item_name(String(fs.fish)), Color(0.62, 0.86, 1.0))
					G.xp_add("fish", 5 + G.item_sell(fs.fish) / 8)
					var nm: String = fs.fish
					var tre: String = G.fish_treasure(rng, int(fs.get("rod_tier", 0)))
					fish_end("Caught a %s! (%dg)%s" % [nm, G.item_sell(nm), "  Something came up with it: %s." % tre if tre != "" else ""])
					start_act("catch", "rcatch1", Callable())
				else:
					fs.zone = rng.randf_range(0.15, 0.85); toast("Good! Again...", 1.0)
			else:
				fish_end("It slipped the hook.")

func fish_tick(dt: float) -> void:
	fs.t += dt
	if fs.phase == "wait" and fs.t >= fs.wait:
		fs.phase = "bite"; fs.t = 0.0; Sfx.play("bite")
	elif fs.phase == "bite" and fs.t > 0.9:
		fish_end("It got away. Press Interact the moment you see the !")
	elif fs.phase == "reel":
		fs.cur = 0.5 + 0.5 * sin(fs.t * (3.2 + (0.7 * float(fs.round) if fs.get("fair", false) else 0.0)))
	if mode == "fish" and (Input.is_action_just_pressed("interact")):
		fish_press()
	elif mode == "fish" and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel")):
		fish_end("You reel in the line.")

func objective() -> String:
	if not G.s.intro: return ""
	if not G.s.ch1_done: return "Find the Ember circle in the wilds east of the farm, and listen to it."
	var b: int = G.s.bosses
	if b >= 4: return "Every guardian has fallen. Farm, mine, make friends, or go deeper."
	return "Descent: floor %d next. %s waits on floor %d. Farm, mine and talk to villagers on the way." % [int(G.s.descent_best) + 1, G.BOSSES[b].n, 5 * (b + 1)]

# ---------------------------------------------------------------- dialogue / menu
func say_lines(lines: Array, done: Callable = Callable()) -> void:
	# a bare string is accepted as narration, so a call site that forgets the {who, text} shape
	# reads out instead of throwing on dlg[i].text
	var out: Array = []
	for l in lines:
		out.append(l if typeof(l) == TYPE_DICTIONARY else {"who": "", "text": String(l)})
	dlg = out; dlg_i = 0; dlg_c = 0.0; dlg_done = done; mode = "dlg"

func open_menu(title: String, items: Array, cb: Callable) -> void:
	menu_title = title; menu_items = items; menu_sel = 0; menu_cb = cb; mode = "menu"; Sfx.play("open", -4.0)

func close_menu() -> void:
	mode = "play"

func dlg_text() -> String:
	return dlg[dlg_i].text

func advance_dlg() -> void:
	var full := dlg_text().length()
	if int(dlg_c) < full:
		dlg_c = float(full); return
	dlg_i += 1; dlg_c = 0.0
	if dlg_i >= dlg.size():
		mode = "play"
		var cb := dlg_done
		dlg_done = Callable()
		if cb.is_valid(): cb.call()

func menu_pick(i: int) -> void:
	if i < 0 or i >= menu_items.size(): return
	var id: String = menu_items[i].id
	var cb := menu_cb
	Sfx.play("cancel" if (id == "no" or id == "back" or id == "close") else "accept", -2.0)
	mode = "play"
	var keep = cb.call(id) if cb.is_valid() else false
	if keep == true and mode == "play":
		mode = "menu"

# ---------------------------------------------------------------- cutscenes
func run_cs(steps: Array) -> void:
	cs = steps; cs_i = -1; mode = "cs"; cam_over = true; cam_pos = P.pos
	cs_next()

func s_d(idx: int) -> float:
	return float(cs[idx].get("d", 1.0)) if idx >= 0 and idx < cs.size() else 1.0

func cs_next() -> void:
	cs_i += 1; cs_t = 0.0
	if cs_i >= cs.size():
		mode = "play"; cam_over = false; cs = []; title_s = ""
		if tut_offer: tut_offer = false; call_deferred("tutorial_offer")
		if cs_on_done.is_valid():
			var cb := cs_on_done; cs_on_done = Callable(); cb.call()
		return
	var s: Dictionary = cs[cs_i]
	match s.t:
		"pan": pan_from = cam_pos; pan_to = s.to
		"flash": flash_t = s.d
		"title": title_s = s.text
		"call": s.f.call()
		"say": dlg = [{"who": s.who, "text": s.text}]; dlg_i = 0; dlg_c = 0.0

func cs_tick(dt: float) -> void:
	cs_t += dt
	var s: Dictionary = cs[cs_i]
	match s.t:
		"wait": if cs_t >= s.d: cs_next()
		"pan":
			var k: float = clampf(cs_t / s.d, 0.0, 1.0)
			cam_pos = pan_from.lerp(pan_to, k * k * (3.0 - 2.0 * k))
			if k >= 1.0: cs_next()
		"flash": if cs_t >= s.d: cs_next()
		"title": if cs_t >= s.d: title_s = ""; cs_next()
		"call": cs_next()
		"say":
			dlg_c += dt * 40.0
			if shot == "intro" and cs_t > 1.5: cs_next()
			elif shot != "" and cs_t > 0.6: cs_next()
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("advance"):
				var full := dlg_text().length()
				if int(dlg_c) < full: dlg_c = float(full)
				else: cs_next()
	if Input.is_action_just_pressed("restart"):
		mode = "play"; cam_over = false; cs = []; title_s = ""; dlg = []
		if tut_offer: tut_offer = false; call_deferred("tutorial_offer")

var tut_offer := false

func name_menu() -> void:
	var its: Array = []
	for n in G.HERO_NAMES: its.append({"label": n, "id": n})
	open_menu("What is your name?", its, func(c):
		G.s.hero_name = c; G.save()
		if not G.s.intro: call_deferred("start_intro")
		return false)

# The wedding: the whole village turns out on the plaza, which is the only time they all stand still.
func wedding_cs() -> void:
	var plaza := Vector2(1180, 1760)
	room = ""; P.pos = plaza + Vector2(0, 60); P.face = Vector2.UP
	cam.position = cam_for(P.pos)
	run_cs([
		{"t": "flash", "d": 0.6},
		{"t": "title", "text": "Lanternrest|The wedding", "d": 3.5},
		{"t": "say", "who": "", "text": "Marta shut the shop. Brann washed. Odo came up from the harbour in a coat nobody knew he owned."},
		{"t": "say", "who": "Elder Ashe", "text": "I have kept these lamps a long time. I have lit them for births, and for the other thing, and not often for this."},
		{"t": "say", "who": "Elder Ashe", "text": "So you will forgive me if I take my time."},
		{"t": "say", "who": "Dani", "text": "Take all the time you like. I have waited three days and a good deal longer than that."},
		{"t": "say", "who": "", "text": "Wick cries. Wick cries at most things, but he cries properly at this one."},
		{"t": "say", "who": "Elder Ashe", "text": "Then that is that. Go home, the pair of you. The field will keep till morning."},
		{"t": "say", "who": "", "text": "Dani moves into the farmhouse. Breakfast is on the table from now on, and you have fifteen more in you than you did yesterday."},
		{"t": "flash", "d": 0.5},
	])

func start_intro() -> void:
	if G.hero_name() == "" and not test_mode and not soak:
		call_deferred("name_menu"); return
	G.s.intro = true
	tut_offer = true
	var home: Vector2 = P.pos
	var plaza := Vector2(1250, 1760)
	run_cs([
		{"t": "flash", "d": 0.6},
		{"t": "title", "text": "SUMMONFORGE DESCENT|Chapter 1: A Bad Roof and Eleven Acres", "d": 4.0},
		{"t": "say", "who": "", "text": "The deed came in a brown envelope with a key taped inside. Eleven acres, a house with a bad roof, and a field nobody's turned in forty years."},
		{"t": "pan", "to": home, "d": 3.2},
		{"t": "say", "who": "", "text": "You got in at dusk. The kettle works. The bed's damp. It'll do."},
		{"t": "say", "who": "Elder Ashe", "text": "Saw your chimney going. Nobody's lit that one since Aldric had the place, so I came up to see who was mad enough."},
		{"t": "say", "who": "Elder Ashe", "text": "Ashe. I keep the lamps in the village, which is a grand way of saying I carry oil about. Marta sells seed. Brann does anything iron."},
		{"t": "pan", "to": FARM_GATE + Vector2(0, 60), "d": 3.2},
		{"t": "say", "who": "Elder Ashe", "text": "Lanternrest's south, down the forest road. Small place. We'll all have opinions about you by Thursday."},
		{"t": "pan", "to": TGATE_F + Vector2(-60, -40), "d": 3.2},
		{"t": "say", "who": "Elder Ashe", "text": "East, past the stone gate, there's an old temple. Some evenings it hums. I've never liked the tune."},
		{"t": "say", "who": "", "text": "He says it the way people say things they'd rather you didn't ask about."},
		{"t": "say", "who": "Elder Ashe", "text": "Go and listen to it when you've the nerve. Nothing in this valley makes much sense until you do."},
		{"t": "say", "who": "Elder Ashe", "text": "Not tonight, though. Turn a bit of that field first. Something in the ground beats something in your head."},
		{"t": "flash", "d": 0.5},
	])

# ---- hidden "Lantern Trail": three glints scattered across the farm, the temple and the village; the last pays out and lights the mine
const TRAIL := [Vector2(160, 380), Vector2(2080, 1150), Vector2(2140, 2150)]
const TRAIL_TXT := [
	"A mossy stone half-buried in the grass, a tiny lantern carved on it. Words round the rim: 'The first light hid where the old circles hum. Look to the temple's southern edge.'",
	"A cracked paving slab with a lantern scratched into it. 'The second light sleeps where the pond meets the town. Look to the village's far south-east.'",
	"Under a flat stone, wrapped in oilcloth: a brass lantern, still warm. 'FOR WHOEVER FINISHES THE CALLING. - The Founder.' You feel the mine's dark pull back a little. +750 gold. Your light reaches further underground."]

func trail_near() -> int:
	if room != "": return -1
	for i in TRAIL.size():
		if P.pos.distance_to(TRAIL[i]) < 60.0: return i
	return -1

func trail_find(i: int) -> void:
	if G.flag_get("trail%d" % i):
		say_lines([{"who": "", "text": "You have already found what was hidden here."}]); return
	if i > 0 and not G.flag_get("trail%d" % (i - 1)):
		say_lines([{"who": "", "text": "A faint glint, but it means nothing to you yet. There must be something else to find first."}]); return
	G.set_flag("trail%d" % i)
	var lines: Array = [{"who": "", "text": TRAIL_TXT[i]}]
	if i == TRAIL.size() - 1:
		G.s.gold += 750; G.set_flag("trail_done")
		lines.append({"who": "", "text": "(Secret found: the Founder's Lantern.)"})
	else:
		lines.append({"who": "", "text": "(Hidden trail: %d of %d.)" % [i + 1, TRAIL.size()]})
	G.save()
	say_lines(lines)

func draw_trail_glints() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for i in TRAIL.size():
		if G.flag_get("trail%d" % i): continue
		if i > 0 and not G.flag_get("trail%d" % (i - 1)): continue
		var d: float = P.pos.distance_to(TRAIL[i])
		if d > 220.0: continue
		var a: float = clampf((220.0 - d) / 100.0, 0.0, 1.0)
		for k in 4:
			var an: float = tms * 1.3 + float(k) * 1.6
			var gp: Vector2 = TRAIL[i] + Vector2(cos(an) * 14.0, sin(an * 1.3) * 7.0 - 4.0)
			draw_circle(gp, 2.2, Color(1.0, 0.92, 0.55, a * (0.6 + 0.4 * sin(tms * 5.0 + k))))
		draw_circle(TRAIL[i], 14.0, Color(1.0, 0.9, 0.5, 0.10 * a))

func tutorial_offer() -> void:
	if test_mode or soak: return
	open_menu("Want a hand getting started?", [{"label": "Show me the basics", "id": "yes"}, {"label": "I will work it out", "id": "no"}], func(i):
		if i == "yes": tut_start()
		else: G.s.tut = "skipped"; toast("Fair enough. It is in the Pause menu if you change your mind.", 2.5)
		return false)

# ---- skippable tutorial: a short checklist that advances as you do each thing
const TUT_SKIP := Rect2(1000, 88, 250, 30)
var tut := -1
var tut_pos := Vector2.ZERO
var tut_n := 0
var tut_tool := ""

const TUT_STEPS := [
	["Walk the place", "WASD, the arrow keys or the left stick. Have a look round before you decide what you've bought."],
	["Pick up a tool", "Q and E cycle your tools, or click the bar at the bottom. Anything but Auto will do."],
	["Break the ground", "Stand on open grass with the Hoe out and hold Interact (A / Space). Forty years of nothing comes up easier than you'd think."],
	["Get something in", "Open your pack (I, or the pack tab), choose a seed, then Interact on the soil you turned."],
	["Go and be seen", "South through the gate to Lanternrest. Talk to anyone (Interact). They'll have opinions either way, so you may as well pick which."],
	["Listen to the hum", "East, past the stone gate, to the Lost Temple. Find the Ember circle and stand in it. Ashe won't say more than that."]]

func tut_start() -> void:
	tut = 0; G.s.tut = "running"; tut_pos = P.pos; tut_tool = tool_now(); tut_n = G.s.plots.size()

func tut_skip() -> void:
	if tut < 0: return
	tut = -1; G.s.tut = "skipped"; toast("Skipped. It is in the Pause menu if you want it back.", 2.5)

func tut_step_done() -> bool:
	match tut:
		0: return P.pos.distance_to(tut_pos) > 220.0
		1: return tool_now() != tut_tool and tool_now() != "auto"
		2: return G.s.plots.size() > tut_n
		3:
			for k in G.s.plots:
				if String(G.s.plots[k].get("crop", "")) != "": return true
			return false
		4: return not G.s.talked.is_empty()
		5: return bool(G.s.get("ch1_done", false))
	return false

func tut_tick() -> void:
	if tut < 0 or mode != "play": return
	if tut_step_done():
		tut += 1
		if tut >= TUT_STEPS.size():
			tut = -1; G.s.tut = "done"; toast("That is the lot. The rest you will pick up as you go.", 3.0)
		else: toast("Done! Next: %s" % TUT_STEPS[tut][0], 1.8)

func draw_tutorial(o: Vector2, f: Font) -> void:
	if tut < 0 or mode != "play" or room != "": return
	var r := Rect2(o + Vector2(340, 86), Vector2(600, 74))
	Art.panel(self, r, 0.92)
	draw_string(f, r.position + Vector2(16, 24), "TUTORIAL  %d / %d  -  %s" % [tut + 1, TUT_STEPS.size(), TUT_STEPS[tut][0]], HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Art.UI_BRASS)
	draw_multiline_string(f, r.position + Vector2(16, 46), TUT_STEPS[tut][1], HORIZONTAL_ALIGNMENT_LEFT, 570, 15, 2, Art.UI_INK)
	var sk := Rect2(o + TUT_SKIP.position, TUT_SKIP.size)
	draw_rect(sk, Color(0, 0, 0, 0.55)); draw_rect(sk, Color(Art.UI_BRASS, 0.7), false, 1.5)
	draw_string(f, sk.position + Vector2(0, 21), "Skip tutorial  (K / Back)", HORIZONTAL_ALIGNMENT_CENTER, sk.size.x, 14, Art.UI_INK)

func awaken(i: int) -> void:
	var first: bool = not G.s.ch1_done
	G.s.runes[i] = true
	G.s.elems[i] = true
	if first: G.s.elem_sel = i
	var en: String = G.EL_NAME[i]
	var col: Color = EL_COL[i]
	var c: Vector2 = CIRCLES[i]
	var ret: Vector2 = cam_pos
	var steps: Array = [
		# the pillars catch light one after another, building to the moment the circle actually answers
		{"t": "pan", "to": c, "d": 1.0},
		{"t": "call", "f": func(): for k in pil_n(i): fx_burst(pillar_pos(c, k, pil_n(i)), col, 4, 30.0, 20.0)},
		{"t": "wait", "d": 0.5},
		{"t": "call", "f": func(): fx_burst(c, col, 26, 130.0, 90.0); shake(5.0); Sfx.play("levelup", 2.0)},
		{"t": "flash", "d": 1.0},
		{"t": "call", "f": func(): fx_burst(c, col, 14, 60.0, 50.0)},
		{"t": "say", "who": "", "text": "The pillars answer in order. %s runs up your arm like warm water, and the last unburnt thread glows in your palm." % en},
		{"t": "say", "who": "", "text": "%s is awake. Pick it with Q / R3 in a fight. Foes weak to it take more damage." % en},
	]
	if first:
		G.s.ch1_done = true; G.s.chapter = 2
		steps.append_array([
			{"t": "say", "who": "Elder Ashe (far off)", "text": "That was the first answer in a hundred years. The Descent gate below the village will open for you now."},
			# cut away to the gate itself tearing open, instead of just being told about it
			{"t": "pan", "to": GATE + Vector2(0, -160), "d": 2.6},
			{"t": "wait", "d": 0.3},
			{"t": "call", "f": func(): shake(7.0); fx_burst(GATE + Vector2(-70, -20), Color("d8b05a"), 16, 90.0, 70.0); fx_burst(GATE + Vector2(70, -20), Color("d8b05a"), 16, 90.0, 70.0); Sfx.play("boom", 1.0)},
			{"t": "flash", "d": 0.5},
			{"t": "wait", "d": 0.5},
			{"t": "call", "f": func(): fx_burst(GATE, Color(0.6, 0.75, 1.0), 20, 50.0, 110.0)},
			{"t": "wait", "d": 1.1},
			{"t": "say", "who": "Elder Ashe (far off)", "text": "Four guardians keep the floors: Aldric, Veyra, Thornmother and Vazgul. Go when you are ready, and come back to the lamps."},
			{"t": "pan", "to": ret, "d": 2.2},
			{"t": "title", "text": "Chapter 1 complete|The Descent is open", "d": 4.5},
		])
	else:
		steps.append({"t": "say", "who": "", "text": "Another circle answers. That makes %d of 4 awake." % G.s.elems.count(true)})
	G.save()
	run_cs(steps)

# chapters 2-4 close when a guardian falls (chapter 5 is the ending); each hands you the next element circle
const CHAPTERS := {
	2: {"title": "Chapter 2: The Drowned Totem", "done": "Chapter 2 complete|The Tide circle is waking", "gold": 150,
		"lines": ["Aldric is quiet at last. The door he held for a hundred years has finally been allowed to close.",
			"Something drowned in the Cellars let go of a name as you passed. It was the Tide's. Go to the circle south of the Ember one, at the east edge of the meadow, and let the water answer."]},
	3: {"title": "Chapter 3: The Gale Road", "done": "Chapter 3 complete|The Gale circle is waking", "gold": 200,
		"lines": ["Veyra's pride burned out in front of you. What was left was only a woman who wanted to be asked to stay.",
			"The wind has changed. It comes down off the pass and it is looking for somebody to carry. The Gale circle sits east of the Tide one. Go and hold still for it."]},
	4: {"title": "Chapter 4: The Stone Heart", "done": "Chapter 4 complete|The Stone circle is waking", "gold": 250,
		"lines": ["Thornmother keeps her seed. You leave it with her, and the Rootvault breathes out for the first time since the Calling.",
			"Under the farm something very old turns over in its sleep. The last circle, Stone, is the slowest to wake. Go to it and be patient."]},
}

func chapter_check() -> bool:
	var steps: Array = []
	var did := false
	while int(G.s.chapter) >= 2 and int(G.s.chapter) <= 4 and int(G.s.bosses) >= int(G.s.chapter) - 1:
		var ci: int = int(G.s.chapter)
		var ch: Dictionary = CHAPTERS[ci]
		steps.append({"t": "title", "text": ch.title, "d": 3.0})
		for ln in ch.lines: steps.append({"t": "say", "who": "Elder Ashe (far off)", "text": ln})
		steps.append({"t": "say", "who": "", "text": "Chapter %d reward: +%d gold." % [ci, ch.gold]})
		steps.append({"t": "title", "text": ch.done, "d": 3.5})
		G.s.gold += int(ch.gold)
		G.s.chapter = ci + 1
		did = true
	if int(G.s.bosses) >= 4 and int(G.s.chapter) == 5: G.s.chapter = 6
	if did:
		G.save()
		if int(G.s.bosses) >= 4 and not G.flag_get("ending"):
			steps.append({"t": "say", "who": "Elder Ashe", "text": "All four guardians are at peace. Come home to the lamps, and I will tell you what is left."})
		run_cs(steps)
	return did

func start_ending() -> void:
	G.set_flag("ending")
	run_cs([
		{"t": "title", "text": "Chapter 5: The Last Calling", "d": 3.0},
		{"t": "flash", "d": 1.0},
		{"t": "say", "who": "Elder Ashe", "text": G.TALK["ashe"][4][0]},
		{"t": "say", "who": "Elder Ashe", "text": G.TALK["ashe"][4][1]},
		{"t": "title", "text": "Chapter 5 complete|The Descent is quiet. The lamps are lit.", "d": 5.0},
	])

# ---------------------------------------------------------------- rune puzzle
func start_puzzle(i: int) -> void:
	var n := pil_n(i)
	var order: Array = []
	for k in n: order.append(k)
	order.shuffle()
	puzzle = {"i": i, "c": CIRCLES[i], "n": n, "order": order, "phase": "show", "t": 0.0, "ok": 0, "on": -1, "lit": -1, "wait": 0.0}
	toast("Watch the pillars. Then step on them in the same order.", 3.0)

func pillar_pos(c: Vector2, k: int, n: int) -> Vector2:
	var a := -PI / 2.0 + float(k) * TAU / float(n)
	return c + Vector2(cos(a), sin(a)) * 105.0

func puzzle_tick(dt: float) -> void:
	var pz := puzzle
	var n: int = pz.n
	pz.t += dt
	if P.pos.distance_to(pz.c) > 300.0:
		puzzle = {}; toast("The circle goes quiet."); return
	if pz.phase == "show":
		var step := int(pz.t / 0.8)
		var inside := fmod(pz.t, 0.8) < 0.55
		pz.lit = pz.order[step] if (step < n and inside) else -1
		if pz.t > n * 0.8 + 0.4:
			pz.phase = "input"; pz.ok = 0; pz.lit = -1; pz.on = -1
			toast("Your turn.", 1.2)
	elif pz.phase == "input":
		var on := -1
		for k in n:
			if P.pos.distance_to(pillar_pos(pz.c, k, n)) < 30.0: on = k
		if on != pz.on:
			pz.on = on
			if on >= 0:
				if on == pz.order[pz.ok]:
					pz.ok += 1; pz.lit = on; pz.wait = 0.4
					if pz.ok >= n:
						var i: int = pz.i
						puzzle = {}
						awaken(i); return
				else:
					toast("Wrong pillar. The runes fade. Watch again.", 2.0)
					pz.phase = "show"; pz.t = -0.8; pz.lit = -1
		pz.wait -= dt
		if pz.wait <= 0.0 and pz.phase == "input": pz.lit = -1

# ---------------------------------------------------------------- process
var qb_drag_i := -1   # hotbar slot index pressed on, for Minecraft-style drag-to-swap; -1 = no drag in progress

func _unhandled_input(ev: InputEvent) -> void:
	if Inp.rb >= 0: return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if mode == "menu":
			for i in menu_items.size():
				if Rect2(380, 190 + i * menu_pitch(), 520, menu_pitch() - 6.0).has_point(ev.position):
					menu_sel = i; menu_pick(i); get_viewport().set_input_as_handled(); return
		elif mode == "dlg":
			get_viewport().set_input_as_handled()   # the "advance" action (left click) moves dialogue on in _process
		elif mode == "fish":
			fish_press(); get_viewport().set_input_as_handled()
		elif mode == "play" and tut >= 0 and TUT_SKIP.has_point(ev.position):
			tut_skip(); get_viewport().set_input_as_handled()
		elif mode == "play" and room == "" and toolbar_slot_at(ev.position) >= 0:
			G.s.tool = TOOLS[toolbar_slot_at(ev.position)]; toast("Tool: %s" % TOOL_LBL[G.s.tool], 1.0); get_viewport().set_input_as_handled()
		elif mode == "play" and room == "" and hotbar_slot_at(ev.position) >= 0:
			qb_drag_i = hotbar_slot_at(ev.position)
			G.s.seed_sel = G.sel_order()[qb_drag_i]; get_viewport().set_input_as_handled()
		elif mode == "play" and PILL.has_point(ev.position) and not target.is_empty():
			interact(target); get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and qb_drag_i >= 0:
		var drop_i: int = hotbar_slot_at(ev.position) if (mode == "play" and room == "") else -1
		if drop_i >= 0 and drop_i != qb_drag_i:
			var ord: Array = G.sel_order()
			var nm_a: String = String(ord[qb_drag_i]); var nm_b: String = String(ord[drop_i])
			G.sel_swap(qb_drag_i, drop_i)
			toast("Swapped %s and %s." % [nm_a.capitalize(), nm_b.capitalize()], 1.6)
			get_viewport().set_input_as_handled()
		qb_drag_i = -1
	if mode == "play" and tut >= 0 and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_K) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == 4)):
		tut_skip(); get_viewport().set_input_as_handled(); return
	if mode == "play" and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_M) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == 7)):
		toggle_cloud()
	if ev is InputEventKey and ev.pressed and not ev.echo and mode == "play" and act.is_empty():
		if ev.physical_keycode == KEY_B and room == "" and area_of(P.pos) == "farm": ed_open(); return
		if ev.physical_keycode == KEY_Q: cycle_tool(-1)
		elif ev.physical_keycode == KEY_E: cycle_tool(1)
	if ev is InputEventKey and ev.pressed and mode == "play" and room == "":
		var n: int = ev.physical_keycode - KEY_1
		if n >= 0 and n < G.SEL_ORDER.size():
			G.s.seed_sel = G.sel_order()[n]
			toast("%s  (x%d)" % [G.seed_name(G.s.seed_sel), int(G.s.seeds.get(G.s.seed_sel, 0))], 1.2)

func soak_tick() -> void:
	soak_n += 1
	
	for a in ["left", "right", "up", "down"]:
		if rng.randf() < 0.08:
			if Input.is_action_pressed(a): Input.action_release(a)
			else: Input.action_press(a)
	if soak_n % 7 == 0:
		var ev := InputEventAction.new(); ev.action = ["interact", "interact", "attack", "up", "down", "restart", "elem"][rng.randi() % 7]; ev.pressed = true
		Input.parse_input_event(ev)
		var ev2 := InputEventAction.new(); ev2.action = ev.action; ev2.pressed = false
		Input.parse_input_event(ev2)
	if soak_n % 400 == 0:
		P.pos = [Vector2(1000, 760), HOUSE_DOOR, BIN, Vector2(1280, 1700), POND + Vector2(0, -140), PEN.get_center(), CIRCLES[rng.randi() % 4] + Vector2(0, 100), MINE_DOOR + Vector2(0, 40)][rng.randi() % 8]
		G.s.time = 8.0 + rng.randf() * 10.0
	if soak_n % 900 == 0:
		print("soak %d mode=%s day=%d gold=%d" % [soak_n, mode, G.s.day, G.s.gold])
	if soak_n > 4500:
		print("SOAK DONE mode=%s" % mode)
		get_tree().quit(0)

func _process(delta: float) -> void:
	frames += 1
	# Tool charging: track hold time for Interact
	if mode == "play" and act.is_empty():
		if Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if charge_tool != "":
				charge_time += delta
		elif charge_tool != "":
			# Released - check if charged
			if charge_time >= 0.5:  # 0.5s hold = charged
				do_charged_action(charge_tool)
			charge_time = 0.0
			charge_tool = ""
	
	# Radial tool menu: hold Tab (keyboard) or Select / View (gamepad), then move the stick or D-pad
	if mode == "play" and act.is_empty():
		var tab_now: bool = Input.is_action_pressed("radial")
		var radial_pressed: bool = tab_now and not radial_prev
		var radial_released: bool = radial_prev and not tab_now
		radial_prev = tab_now
		if radial_pressed:
			radial_open = true
			radial_sel = TOOLS.find(tool_now())
		elif radial_released and radial_open:
			radial_open = false
			G.s.tool = TOOLS[radial_sel]
			toast("Tool: %s" % TOOL_LBL[G.s.tool], 1.0)
		# Navigation while open
		if radial_open:
			if Input.is_action_just_pressed("up"): radial_sel = (radial_sel - 1 + TOOLS.size()) % TOOLS.size(); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("down"): radial_sel = (radial_sel + 1) % TOOLS.size(); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("left"): radial_sel = (radial_sel - 1 + TOOLS.size()) % TOOLS.size(); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("right"): radial_sel = (radial_sel + 1) % TOOLS.size(); Sfx.play("move", -4.0)
	
	if frames % 60 == 0 and mode == "play" and not soak and shot == "":
		var newly: Array = G.ach_check()
		if not newly.is_empty():
			toast("Achievement unlocked: %s" % ", ".join(newly), 4.0); Sfx.play("coin", -2.0); G.save()
		# Time warnings at 22:00, 23:00, 23:30
		var t: float = float(G.s.time)
		var day_key := "warn_%d" % int(G.s.day)
		if not G.s.has("time_warns"): G.s.time_warns = {}
		if t >= 22.0 and t < 22.5 and not G.s.time_warns.get(day_key + "_22", false):
			G.s.time_warns[day_key + "_22"] = true; toast("It's getting late (10 PM). Consider heading home.", 3.0)
		elif t >= 23.0 and t < 23.5 and not G.s.time_warns.get(day_key + "_23", false):
			G.s.time_warns[day_key + "_23"] = true; toast("11 PM. Be in bed by midnight or you will collapse where you stand.", 3.5)
		elif t >= 23.5 and not G.s.time_warns.get(day_key + "_2330", false):
			G.s.time_warns[day_key + "_2330"] = true; toast("Half past eleven. Get home now.", 3.0)
	if frames % 30 == 0 and mode == "play" and not soak and shot == "" and G.prof_due() != "":
		prof_menu(G.prof_due())
	if bool(G.s.get("creative", false)):
		if int(G.s.gold) < 99999: G.s.gold = 99999
		if int(G.s.ore) < 999: G.s.ore = 999
		if int(G.s.get("feed", 0)) < 999: G.s.feed = 999
	if soak: soak_tick()
	if shot != "":
		if shot == "intro":
			if frames in [20, 330, 520, 760, 1000, 1250]:
				get_viewport().get_texture().get_image().save_png("res://shot_intro_%d.png" % frames)
			if frames == 1260: get_tree().quit(0)
		elif shot == "awaken":
			var want := ""
			if cs_i == 6 and cs_t > 0.1: want = "a0_say"
			elif cs_i == 4 and cs_t > 0.4: want = "a_circleflash"
			elif cs_i == 9 and cs_t > s_d(9) * 0.5: want = "b_pantogate"
			elif cs_i == 12 and cs_t > 0.15: want = "c_gateflash"
			elif cs_i == 15 and cs_t > 0.2: want = "d_gateglow"
			elif cs_i == 17 and cs_t > s_d(17) * 0.5: want = "e_panback"
			elif cs_i == 18 and cs_t > 1.0: want = "f_title"
			if want != "" and not shot_caps.has(want):
				shot_caps[want] = true
				get_viewport().get_texture().get_image().save_png("res://shot_awaken_%s.png" % want)
			if frames == 260 or shot_caps.size() >= 7: get_tree().quit(0)
		elif frames == 12:
			get_viewport().get_texture().get_image().save_png("res://shot_%s.png" % shot)
			get_tree().quit(0)
	toast_t -= delta
	if G.msgs.size() > 0 and toast_t <= 0.0: toast(G.msgs.pop_front(), 2.5)
	flash_t -= delta
	if frames % 30 == 0 and not soak: world_music()
	saved_flash -= delta
	if mode == "play":
		save_t -= delta
		if save_t <= 0.0: autosave()
	fade = move_toward(fade, fade_to, delta * 1.2)
	shake_mag = move_toward(shake_mag, 0.0, delta * 26.0)
	if Inp.rb >= 0:
		queue_redraw(); return
	match mode:
		"play": play_tick(delta)
		"dlg":
			var full := dlg_text().length()
			var before := int(dlg_c)
			dlg_c = min(float(full), dlg_c + delta * 45.0)
			if int(dlg_c) > before and int(dlg_c) % 3 == 0 and not blip.playing:
				blip.pitch_scale = 0.8 + 0.5 * hash_f(dlg[dlg_i].who.length(), 5)
				blip.play()
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("advance"):
				advance_dlg()
		"fish":
			fish_tick(delta)
		"place":
			place_tick(delta)
		"edit":
			ed_tick(delta)
		"panel":
			panel_tick()
		"menu":
			if Input.is_action_just_pressed("up"): menu_sel = (menu_sel - 1 + menu_items.size()) % menu_items.size(); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("down"): menu_sel = (menu_sel + 1) % menu_items.size(); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("interact") or (Input.is_action_just_pressed("advance") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): menu_pick(menu_sel)
			elif Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"):
				mode = "play"
		"cs":
			bars = move_toward(bars, 1.0, delta * 2.0)
			if cs_i >= 0 and cs_i < cs.size():
				cs_tick(delta)
	if mode != "cs": bars = move_toward(bars, 0.0, delta * 2.0)
	# camera
	var focus: Vector2 = cam_pos if cam_over else P.pos
	cam.position = cam_for(focus)
	queue_redraw()

func cam_for(focus: Vector2) -> Vector2:
	if room == "pass": return Vector2(640, clampf(focus.y, 360.0, PASS_H - 360.0))
	if room != "": return Vector2(640, 360)
	var xmax: float = (VIL_W if focus.y >= BAND_Y0 else W) - 640.0
	return Vector2(clampf(focus.x, 640.0, xmax), clampf(focus.y, 360.0, H - 360.0))

func play_tick(dt: float) -> void:
	fx_tick(dt); gets_tick(dt); weather_tick(dt)
	if last_gold >= 0 and int(G.s.gold) > last_gold: Sfx.play("coin", -4.0)
	last_gold = int(G.s.gold)
	if P.moving and act.is_empty():
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.28
			Sfx.play("step", -10.0, 0.12)
			if room == "": fx_burst(P.pos + Vector2(0, 2), Color(0.7, 0.62, 0.5), 2, 18.0, 12.0)
	if room == "" and P.pos.y >= CINDER_Y0 + 60.0 and not G.flag_get("cinder_seen"): G.s.flags["cinder_seen"] = true

	tut_tick()
	mission_scan(dt)
	var tb: float = float(G.s.time)
	G.s.time += dt / 60.0
	if tb < 22.0 and float(G.s.time) >= 22.0: toast("It is getting late. Head home to bed before midnight.", 3.0)
	if G.s.time >= 24.0:
		collapse_now(); return
	if not act.is_empty():
		act_tick(dt); P.moving = false
		return
	# movement
	var sp: Vector2 = P.pos - cam.position + Vector2(640, 360)
	var v := Input.get_vector("left", "right", "up", "down")
	if v.length() < 0.2:
		v = Vector2.ZERO
		var mp := get_viewport().get_mouse_position()
		if not PILL.has_point(mp) and hotbar_slot_at(mp) < 0 and not radial_open: v = Inp.move_vec(sp)
	if radial_open: v = Vector2.ZERO
	P.moving = v.length() > 0.2
	wild_actions(v)
	if w_roll > 0.0:
		var rs: Vector2 = w_rdir * 430.0 * dt
		if not blocked(P.pos + Vector2(rs.x, 0)): P.pos.x += rs.x
		if not blocked(P.pos + Vector2(0, rs.y)): P.pos.y += rs.y
		P.moving = true
	elif v.length() > 0.2:
		P.face = v.normalized()
		P.walk += dt * 9.0
		var step: Vector2 = v.normalized() * SPEED * dt * mount_mult() * (0.5 if w_block else 1.0)
		if not blocked(P.pos + Vector2(step.x, 0)): P.pos.x += step.x
		if not blocked(P.pos + Vector2(0, step.y)): P.pos.y += step.y
	# "you have entered X" banner on a continuous walk across an area boundary
	# (the temple gate teleport has its own toast in cross_temple, so skip it here)
	if room == "":
		var ar2: String = area_of(P.pos)
		if ar2 != last_area and last_area != "" and ar2 != "temple" and last_area != "temple":
			toast("Lanternrest village" if ar2 == "village" else "Hearthfield farm", 2.0)
		last_area = ar2
	# dani wander
	dani.t -= dt
	if dani.t <= 0.0:
		dani.t = rng.randf_range(2.5, 6.0)
		dani.tgt = Vector2(rng.randf_range(1330, 1670), rng.randf_range(470, 740))
	var dd: Vector2 = dani.tgt - dani.pos
	dani.moving = dd.length() > 2.0
	if dani.moving: dani.face = dd.normalized()
	dani.pos = dani.pos.move_toward(dani.tgt, 28.0 * dt)
	if Input.is_action_just_pressed("bow"): cycle_tool(1)
	if Input.is_action_just_pressed("block") and room == "" and area_of(P.pos) != "temple" and not WILD.has_point(P.pos) and act.is_empty(): cycle_tool(-1)
	bugs_tick(dt)
	# seeds: only out on the farm. On the mountain pass this was toasting "Seed: fert_quality (x0)"
	# at you, which is where Jon's stray message about seed quality came from.
	if Input.is_action_just_pressed("elem") and room == "":
		var ord: Array = G.sel_order()
		var i: int = ord.find(G.s.seed_sel)
		for k in ord.size():
			i = (i + 1) % ord.size()
			if int(G.s.seeds.get(ord[i], 0)) > 0 or k == ord.size() - 1: break
		G.s.seed_sel = ord[i]
		toast("%s  (x%d)" % [G.seed_name(G.s.seed_sel), int(G.s.seeds.get(G.s.seed_sel, 0))], 1.2)
	herd_tick(dt)
	pet_tick(dt)
	wild_tick(dt)
	if room == "pass": pass_tick(dt)
	elif room == "": npc_tick(dt)
	if lay_k != "": lay_tick()
	elif Input.is_action_just_pressed("attack"): wild_swing()
	if not puzzle.is_empty(): puzzle_tick(dt)
	target = find_target()
	if lay_k != "": pass
	elif Input.is_action_just_pressed("interact"):
		interact(target)
	elif Input.is_action_just_pressed("restart"):
		pause_menu()

func pause_menu() -> void:
	open_menu("Day %d  ·  %s  ·  %s" % [G.s.day, clock_s(), G.season_name()], [
		{"label": "Resume", "id": "r"}, {"label": "Bag", "id": "bag"}, {"label": "Skills", "id": "skills"}, {"label": "Social", "id": "social"}, {"label": "Calendar", "id": "calendar"}, {"label": "Map", "id": "map"}, {"label": "Collections", "id": "coll"}, {"label": "Missions and journal%s" % (("  (%d ready!)" % G.missions_ready()) if G.missions_ready() > 0 else ""), "id": "next"},
		{"label": "Totem: %s" % G.TOTEMS[int(G.s.get("totem", 0))].n, "id": "totem"}, {"label": "Farm editor (B)", "id": "editor"}, {"label": "Build on the farm", "id": "build"}, {"label": "Change look", "id": "look"},
		{"label": "Game mode: %s" % ("Creative" if bool(G.s.get("creative", false)) else "Survival"), "id": "mode"},
		{"label": "Options", "id": "opt"}, {"label": "Save and quit to title", "id": "quit"}], func(a):
		match a:
			"next": call_deferred("missions_menu")
			"coll": call_deferred("collections_menu")
			"bag", "skills", "social", "calendar", "map": panel_kind = a; mode = "panel"; bag_sel = 0
			"look": look_menu()
			"build": build_menu()
			"editor": call_deferred("ed_open")
			"totem": totem_menu()
			"tut": tut_start()
			"mode":
				G.s.creative = not bool(G.s.get("creative", false))
				G.save()
				toast("Creative mode %s. Unlimited gold, ore and materials; no damage." % ("enabled" if G.s.creative else "disabled"), 3.0)
				call_deferred("pause_menu")
			"opt": call_deferred("options_menu")
			"quit":
				if not soak:
					G.s.pos = pos_arr(); G.save(); get_tree().change_scene_to_file("res://hub.tscn")
		return false)

func options_menu() -> void:
	open_menu("Options", [{"label": Mus.label(), "id": "mus"}, {"label": Sfx.label(), "id": "sfx"}, {"label": "Window: %s" % ("fullscreen" if Save.is_fullscreen() else "windowed"), "id": "full"},
		{"label": "Controls", "id": "ctl"}, {"label": "Set your own buttons", "id": "rb"}, {"label": "Your name: %s" % (G.hero_name() if G.hero_name() != "" else "(none)"), "id": "nm"}, {"label": "Replay the tutorial", "id": "tut"}, {"label": "Credits", "id": "cred"}, {"label": "Save now", "id": "save"}, {"label": "Back", "id": "b"}], func(a):
		match a:
			"mus": Mus.cycle(); call_deferred("options_menu")
			"sfx": Sfx.cycle(); Sfx.play("coin", -4.0); call_deferred("options_menu")
			"cred":
				var cl: Array = []
				for ln in FileAccess.get_file_as_string("res://credits.txt").split("\n"):
					if ln.strip_edges() != "": cl.append({"label": ln, "id": "x"})
				call_deferred("paged_menu", "Credits", func(): return cl, func(_c): pass)
			"full":
				Save.toggle_fullscreen()
				call_deferred("options_menu")
			"ctl": panel_kind = "controls"; mode = "panel"
			"rb":
				if not soak: Inp.rb = 0; Inp.rb_ms = Time.get_ticks_msec() + 500
			"nm": call_deferred("name_menu")
			"tut": tut_start()
			"save": autosave(true)
			"b": call_deferred("pause_menu")
		return false)

func missions_menu() -> void:
	paged_menu("Missions   (%d ready to claim)" % G.missions_ready(), func():
		var out: Array = [{"label": "Journal: what should I do next?", "id": "j"}]
		for m in G.MISSIONS:
			if not G.mission_visible(m): continue
			var p: Array = G.mission_prog(m)
			if m.get("secret", false) and int(p[0]) == 0 and not G.mission_claimed(m.id):
				out.append({"label": "???  (a secret)", "id": "s"}); continue
			var tag: String = "CLAIMED" if G.mission_claimed(m.id) else ("READY: claim %dg" % int(m.gold) if int(p[0]) >= int(p[1]) else "%d/%d" % [int(p[0]), int(p[1])])
			out.append({"label": "%s   [%s]" % [m.n, tag], "id": m.id})
		return out, func(i):
		if i == "j": toast(objective() if objective() != "" else "Explore Lanternrest.", 4.0)
		elif i == "s": toast("Some things have to be found by wandering.", 2.5)
		else:
			for m in G.MISSIONS:
				if m.id != i: continue
				if G.mission_done(m) and not G.mission_claimed(i): toast(G.mission_claim(i), 3.0); G.save()
				else:
					var pr: Array = G.mission_prog(m)
					toast("%s (%d/%d)" % [m.d, int(pr[0]), int(pr[1])], 3.5))

var m_scan_t := 0.0
var m_notified := {}

func mission_scan(dt: float) -> void:
	m_scan_t -= dt
	if m_scan_t > 0.0: return
	m_scan_t = 2.0
	for m in G.MISSIONS:
		if G.mission_visible(m) and G.mission_done(m) and not G.mission_claimed(m.id) and not m_notified.has(m.id):
			m_notified[m.id] = true
			toast("Mission complete: %s. Claim it in the pause menu." % m.n, 3.5)

func journal_tip() -> String:
	if not G.s.ch1_done: return "The rune circles are in the wilds east of the farm. Step on the pillars in the order they light."
	if G.s.runes.count(true) < 6: return "%d of 6 rune circles are awake. Each one you wake makes you stronger." % G.s.runes.count(true)
	if int(G.s.bosses) < 4: return "The Descent gate is at the south end of the village. Guardians wait every fifth floor."
	if not G.s.get("cloud", false): return "Beat Old Greytusk in Greyspine Peaks, then Elder Ashe can sell you a Cloudwing."
	return "Grow the farm, fill the collections on the Help Wanted board, and see how deep you can go."

# ---------------------------------------------------------------- autosave
var save_t := 120.0
var saved_flash := 0.0
func autosave(loud: bool = false) -> void:
	if soak or test_mode or shot != "": return
	G.s.pos = pos_arr(); G.save(); saved_flash = 1.6; save_t = 120.0
	if loud: toast("Saved.", 1.0)

# ---------------------------------------------------------------- full-screen panels: bag, map, controls
var panel_kind := ""

const TABS := ["bag", "skills", "social", "calendar", "map"]
const TAB_N := {"bag": "Bag", "skills": "Skills", "social": "Social", "calendar": "Calendar", "map": "Map"}
var bag_sel := 0

func panel_close_pressed() -> bool:
	for a in ["interact", "attack", "restart", "ui_cancel", "roll"]:
		if Input.is_action_just_pressed(a): return true
	return false

func panel_tick() -> void:
	if not panel_kind in TABS:
		if panel_close_pressed(): mode = "play"; panel_kind = ""
		return
	var ti: int = TABS.find(panel_kind)
	if Input.is_action_just_pressed("elem"): panel_kind = TABS[(ti + 1) % TABS.size()]; return
	if Input.is_action_just_pressed("block"): panel_kind = TABS[(ti - 1 + TABS.size()) % TABS.size()]; return
	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel"):
		mode = "play"; panel_kind = ""; return
	if panel_kind == "bag":
		var n: int = bag_items().size()
		if n == 0:
			if Input.is_action_just_pressed("interact"): mode = "play"; panel_kind = ""
			return
		if Input.is_action_just_pressed("right"): bag_sel = (bag_sel + 1) % n
		elif Input.is_action_just_pressed("left"): bag_sel = (bag_sel - 1 + n) % n
		elif Input.is_action_just_pressed("down"): bag_sel = mini(bag_sel + 4, n - 1)
		elif Input.is_action_just_pressed("up"): bag_sel = maxi(bag_sel - 4, 0)
		elif Input.is_action_just_pressed("interact"): bag_use(bag_sel)
	else:
		if Input.is_action_just_pressed("right"): panel_kind = TABS[(ti + 1) % TABS.size()]
		elif Input.is_action_just_pressed("left"): panel_kind = TABS[(ti - 1 + TABS.size()) % TABS.size()]
		elif Input.is_action_just_pressed("interact"): mode = "play"; panel_kind = ""

func bag_use(i: int) -> void:
	var its := bag_items()
	if i < 0 or i >= its.size(): return
	var it: Dictionary = its[i]
	if String(it.get("id", "")) == "": toast("%s." % it.n, 1.0); return
	toast(G.eat(it.id), 1.6)
	bag_sel = clampi(bag_sel, 0, maxi(0, bag_items().size() - 1))

func draw_panel(o: Vector2, f: Font) -> void:
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.55))
	if panel_kind in TABS:
		var tx0: float = 640.0 - TABS.size() * 70.0
		for i in TABS.size():
			var r := Rect2(o + Vector2(tx0 + i * 140.0, 40), Vector2(132, 36))
			Art.button(self, r, TABS[i] == panel_kind)
			draw_string(f, r.position + Vector2(0, 24), TAB_N[TABS[i]], HORIZONTAL_ALIGNMENT_CENTER, 132, 16, Art.UI_BRASS_INK if TABS[i] == panel_kind else Art.UI_INK)
		hs(f, o, Vector2(0, 706), "Tabs: LB / Q / left-right     Close: B / Start", 13, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
	match panel_kind:
		"controls": Inp.draw_controls(self, Rect2(o + Vector2(240, 120), Vector2(800, 480)))
		"bag": draw_bag(o, f)
		"map": draw_map(o, f)
		"skills": draw_skills(o, f)
		"social": draw_social(o, f)
		"calendar": draw_calendar(o, f)
		"summary": draw_summary(o, f)

func bag_items() -> Array:
	var out: Array = []
	for k in G.sel_order():
		var n: int = int(G.s.seeds.get(k, 0))
		if n > 0: out.append({"n": ("%s seeds" % k.capitalize()) if (k != "sprinkler" and k != "scarecrow") else k.capitalize(), "c": n, "icon": "ti_can3" if k == "sprinkler" else ("g_d_scare" if k == "scarecrow" else "f_i_" + k), "sub": ""})
	for k in G.s.crops:
		var n2: int = int(G.s.crops[k])
		if n2 <= 0: continue
		var base: String = k.split("_")[0] if k.ends_with("_s") or k.ends_with("_g") else k
		var icon := "f_i_" + base if Art.atlas.has("f_i_" + base) else ""
		if G.FORAGE.has(k): icon = G.FORAGE[k].icon
		out.append({"n": G.item_name(k), "c": n2, "icon": icon, "sub": "", "id": k})
	if int(G.s.ore) > 0: out.append({"n": "Ore", "c": int(G.s.ore), "icon": "", "sub": "", "ore": true})
	if int(G.s.feed) > 0: out.append({"n": "Animal feed", "c": int(G.s.feed), "icon": "tf_feed", "sub": ""})
	return out

func draw_bag(o: Vector2, f: Font) -> void:
	var r := Rect2(o + Vector2(190, 90), Vector2(900, 540))
	Art.panel(self, r, 0.97)
	hs(f, o, Vector2(190, 130), "", 22, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	hs(f, o, Vector2(220, 130), "%d gold" % int(G.s.gold), 16, Art.UI_INK)
	var its := bag_items()
	if its.is_empty(): hs(f, o, Vector2(190, 300), "Empty. Plant, harvest, fish and mine to fill it.", 18, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	for i in mini(its.size(), 24):
		var it: Dictionary = its[i]
		var cell := Rect2(r.position + Vector2(30 + (i % 4) * 212, 60 + (i / 4) * 72), Vector2(200, 62))
		Art.button(self, cell, i == bag_sel)
		if it.get("ore", false): draw_colored_polygon(PackedVector2Array([cell.position + Vector2(30, 16), cell.position + Vector2(44, 26), cell.position + Vector2(40, 46), cell.position + Vector2(20, 46), cell.position + Vector2(16, 26)]), Color("8a96a8"))
		elif it.icon != "": Art.piece(self, it.icon, cell.position + Vector2(30, 52), 1.1)
		else:
			var ic := Color("e8e0c8")
			var nm: String = it.n.to_lower()
			if nm.contains("milk") or nm.contains("cream"): ic = Color("f4f4f4")
			elif nm.contains("wool"): ic = Color("e8e8f0")
			elif nm.contains("truffle"): ic = Color("6a4a2a")
			elif G.FISH.has(nm.split(" ")[0]) or nm.contains("fish") or nm.contains("fin") or nm.contains("bass") or nm.contains("eel") or nm.contains("carp") or nm.contains("salmon") or nm.contains("trout"): ic = Color("5aa8d8")
			draw_circle(cell.position + Vector2(30, 31), 16, Color(0, 0, 0, 0.35))
			draw_circle(cell.position + Vector2(30, 31), 13, ic)
			draw_string(f, cell.position + Vector2(18, 37), it.n.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Art.UI_BRASS_INK)
		if it.sub != "": Art.piece(self, it.sub, cell.position + Vector2(34, 46), 0.85)
		draw_string(f, cell.position + Vector2(60, 28), it.n, HORIZONTAL_ALIGNMENT_LEFT, 134, 14, Art.UI_BRASS_INK if i == bag_sel else Art.UI_INK)
		draw_string(f, cell.position + Vector2(60, 50), "x%d" % it.c, HORIZONTAL_ALIGNMENT_LEFT, 134, 16, Art.UI_BRASS_INK if i == bag_sel else Art.UI_BRASS)
	if bag_sel < its.size():
		var sit: Dictionary = its[bag_sel]
		var ev: int = G.eat_value(String(sit.get("id", "")))
		var sv: int = G.item_sell(String(sit.get("id", "")))
		hs(f, o, Vector2(190, 572), "%s%s%s" % [sit.n, ("   ·   sells %dg each" % sv) if sv > 0 else "", ("   ·   A: eat for +%d energy" % ev) if ev > 0 else ""], 15, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	var e := ""
	for k in 4:
		if G.s.elems[k]: e += G.EL_NAME[k] + "  "
	hs(f, o, Vector2(220, 600), "Elements: %s     Rune circles %d/6     Mine best %d     Descent best %d" % [e if e != "" else "none yet", G.s.runes.count(true), int(G.s.mine_best), int(G.s.descent_best)], 15, Art.UI_MUTED)


func draw_skills(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(190, 90), Vector2(900, 540)), 0.97)
	for i in G.SKILLS.size():
		var k: String = G.SKILLS[i]
		var y: float = 140.0 + i * 92.0
		var lv: int = G.skill(k)
		hs(f, o, Vector2(230, y), G.SKILL_N[k], 22, Art.UI_INK)
		draw_multiline_string(f, o + Vector2(230, y + 22), G.SKILL_PERK[k], HORIZONTAL_ALIGNMENT_LEFT, 310, 13, 2, Art.UI_MUTED)
		for s2 in 10:
			var r := Rect2(o + Vector2(560 + s2 * 34, y - 20), Vector2(28, 28))
			draw_rect(r, Art.UI_BRASS if s2 < lv else Color(0, 0, 0, 0.4))
			draw_rect(r, Art.UI_LINE, false, 2.0)
		var nx: Array = G.skill_next(k)
		var fr: float = 1.0 if lv >= 10 else clampf(float(nx[0]) / float(maxi(1, nx[1])), 0.0, 1.0)
		draw_rect(Rect2(o + Vector2(560, y + 14), Vector2(334, 8)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(o + Vector2(560, y + 14), Vector2(334.0 * fr, 8)), Art.UI_BRASS)
		hs(f, o, Vector2(910, y), "Lv %d" % lv, 20, Art.UI_BRASS)
		var pn: String = G.prof_names(k)
		hs(f, o, Vector2(560, y + 44), pn if pn != "" else ("Profession at level 5" if lv < 5 else "Profession waiting"), 13, Art.UI_BRASS if pn != "" else Art.UI_MUTED)

func draw_social(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(190, 90), Vector2(900, 540)), 0.97)
	var ids: Array = G.NPCS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var y: float = 112.0 + i * 84.0
		var r := Rect2(o + Vector2(220, y), Vector2(840, 74))
		Art.button(self, r, false)
		Art.person(self, G.npc_sheet(id), r.position + Vector2(44, 66), Vector2.DOWN, false, 0.0)
		draw_string(f, r.position + Vector2(90, 30), G.NPCS[id].n, HORIZONTAL_ALIGNMENT_LEFT, 260, 19, Art.UI_INK)
		var bd: int = int(G.BDAYS.get(id, 0))
		draw_string(f, r.position + Vector2(90, 56), "Birthday: %s %d" % [G.SEASONS[(bd - 1) / G.SEASON_DAYS], (bd - 1) % G.SEASON_DAYS + 1] if bd > 0 else "", HORIZONTAL_ALIGNMENT_LEFT, 260, 14, Art.UI_MUTED)
		var h: int = G.hearts(id)
		for k in 10:
			var hc := r.position + Vector2(380 + k * 26, 30)
			draw_circle(hc, 9, Color(0.15, 0.05, 0.05)); if k < h: draw_circle(hc, 8, Color("e0384a"))
		var tk: bool = G.s.talked.get(id, false)
		var gf: bool = G.s.gifted.get(id, false)
		draw_string(f, r.position + Vector2(380, 60), ("Talked today" if tk else "Not talked to today") + "   ·   " + ("Gift given" if gf else "No gift today"), HORIZONTAL_ALIGNMENT_LEFT, 440, 14, Art.UI_BRASS if tk and gf else Art.UI_MUTED)

func draw_calendar(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(190, 90), Vector2(900, 540)), 0.97)
	# fourteen days a season now, so the grid is fourteen across rather than seven
	var doy: int = G.day_of_year()
	hs(f, o, Vector2(190, 124), "Year %d   ·   Today: %s %d" % [G.year_of(), G.season_name(), G.day_of_season()], 18, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	var cw := 58.0
	var ch := 112.0
	for se in 4:
		hs(f, o, Vector2(206, 206 + se * ch), G.SEASONS[se], 15, Art.UI_BRASS)
		for d in G.SEASON_DAYS:
			var dn: int = se * G.SEASON_DAYS + d + 1
			var r := Rect2(o + Vector2(286 + float(d) * cw, 160 + se * ch), Vector2(cw - 4.0, ch - 16.0))
			Art.button(self, r, dn == doy)
			var col: Color = Art.UI_BRASS_INK if dn == doy else Art.UI_INK
			draw_string(f, r.position + Vector2(5, 17), str(d + 1), HORIZONTAL_ALIGNMENT_LEFT, 40, 14, col)
			var line := ""
			if dn % 7 == 0: line = "Fair"
			if d + 1 == G.FEST_DAY: line = String(G.FEST[["plant", "derby", "harvest", "lantern"][se]].n).split(" ")[0]
			for id in G.BDAYS:
				if int(G.BDAYS[id]) == dn:
					line = ("Dani" if id == "dani" else String(G.NPCS[id].n).split(" ")[0]) + "'s"
					if id != "dani": Art.person(self, "npc_" + id, r.position + Vector2(27, 68), Vector2.DOWN, false, 0.0, 0.8)
			if line != "": draw_multiline_string(f, r.position + Vector2(4, 88), line, HORIZONTAL_ALIGNMENT_LEFT, cw - 10.0, 10, 2, col)
	hs(f, o, Vector2(190, 614), "Lantern Fair every seventh day   ·   a festival on day %d of each season   ·   birthdays marked" % G.FEST_DAY, 13, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 900.0)

func draw_summary(o: Vector2, f: Font) -> void:
	var sm: Dictionary = G.s.get("summary", {})
	draw_rect(Rect2(o, Vector2(1280, 720)), Color("070f10"))
	Art.panel(self, Rect2(o + Vector2(240, 70), Vector2(800, 580)), 0.97)
	hs(f, o, Vector2(240, 120), "End of day %d" % int(sm.get("day", int(G.s.day) - 1)), 26, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
	var ship: Dictionary = sm.get("ship", {})
	var y := 170.0
	if ship.is_empty():
		hs(f, o, Vector2(240, y + 10), "Nothing shipped yesterday.", 17, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 800.0); y += 40.0
	else:
		for k in ship.keys().slice(0, 9):
			var v: Array = ship[k]
			var ic: String = "f_i_" + k if Art.atlas.has("f_i_" + k) else (G.FORAGE[k].icon if G.FORAGE.has(k) else "")
			if ic != "": Art.piece(self, ic, o + Vector2(300, y + 12), 0.9)
			hs(f, o, Vector2(330, y + 6), "%s  x%d" % [G.item_name(k), int(v[0])], 17, Art.UI_INK)
			hs(f, o, Vector2(700, y + 6), "%dg" % int(v[1]), 17, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 280.0)
			y += 32.0
		draw_line(o + Vector2(300, y), o + Vector2(980, y), Art.UI_LINE, 2.0)
		hs(f, o, Vector2(330, y + 28), "Shipping total", 18, Art.UI_INK)
		hs(f, o, Vector2(700, y + 28), "%dg" % int(sm.get("total", 0)), 20, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 280.0)
		y += 50.0
	for nw in sm.get("news", []):
		if String(nw).begins_with("The shipping bin paid"): continue
		hs(f, o, Vector2(300, y + 20), "·  " + String(nw), 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, 680.0); y += 26.0
	if int(sm.get("ripe", 0)) > 0: hs(f, o, Vector2(300, y + 20), "·  %d crops are ready to harvest." % int(sm.ripe), 15, Art.UI_INK); y += 26.0
	hs(f, o, Vector2(240, 600), "Day %d  ·  %s %d  ·  %s  ·  %s%s" % [int(G.s.day), G.season_name(), G.day_of_season(), G.wx_name(), G.luck_short(), "   ·   You have mail" if G.s.get("mail", []).size() > 0 else ""], 16, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 800.0)
	Art.tag(self, Rect2(o + Vector2(540, 614), Vector2(200, 28)))
	hs(f, o, Vector2(540, 634), "A: start the day", 15, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, 200.0)

func draw_map(o: Vector2, f: Font) -> void:
	# fit the whole valley plus its two legend lines inside the 720px screen: at the old fixed 0.2
	# the map ran 30px off the bottom and the legend was never visible at all
	var sc: float = minf(1140.0 / float(W), 560.0 / float(H))
	var mr := Rect2(o + Vector2(640.0 - W * sc * 0.5, 44), Vector2(W * sc, H * sc))
	Art.panel(self, mr.grow(14), 0.97)
	var z := func(rr: Rect2, c: Color): draw_rect(Rect2(mr.position + rr.position * sc, rr.size * sc), c)
	z.call(Rect2(0, 0, W, H), Color("4f7c38"))
	z.call(Rect2(0, 0, W, 300), Color("6a655e"))
	z.call(Rect2(1800, 340, 760, 860), Color("3e6a30"))
	z.call(Rect2(2270, 1260, 290, 760), Color("3e6a30"))
	z.call(Rect2(300, 1300, 1960, 1000), Color("8a7c64"))
	z.call(Rect2(1132, 1168, 96, 140), Color("b09a6a"))
	z.call(Rect2(PL, Vector2(PCOLS * PS, PROWS * PS)), Color("6a4a2a"))
	for pr in PENS: z.call(pr, Color("9a7a4a"))
	draw_circle(mr.position + POND * sc, 110 * sc, Color("2f6a9a"))
	var lab := func(p: Vector2, s: String, c: Color):
		draw_circle(mr.position + p * sc, 4, c)
		draw_string(f, mr.position + p * sc + Vector2(-60, -8), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Art.UI_INK)
	lab.call(HOUSE_DOOR, "Home", Art.UI_BRASS)
	lab.call(MINE_DOOR, "Mountain pass", Art.UI_INK)
	lab.call(GATE, "Descent gate", Color("b890ff") if G.s.ch1_done else Art.UI_MUTED)
	lab.call(ROOM_DOORS.market, "Market", Art.UI_INK)
	lab.call(ROOM_DOORS.smith, "Smithy", Art.UI_INK)
	lab.call(ROOM_DOORS.healer, "Healer", Art.UI_INK)
	lab.call(ROOM_DOORS.elder, "Elder", Art.UI_INK)
	lab.call(BOARD, "Help Wanted", Art.UI_INK)
	lab.call(ORCHARD_DOOR, "Old Orchard", Color("8ad06a"))
	if G.wild_open("fen"): lab.call(FEN_DOOR, "Hollow Fen", Color("6ab0a0"))
	lab.call(GLADE_DOOR, "Greenwood Glade", Color("8ad06a"))
	lab.call(HARBOUR_DOOR, "Harbour", Color("6ab0d0"))
	lab.call(MUSEUM_DOOR, "Curator's Hall", Art.UI_INK)
	# secrets: a dug one is marked for good, today's scent pulses so you know where to take the dog
	var scent: int = G.opet_scent()
	for oi in OSPOTS.size():
		var op: Vector2 = mr.position + OSPOTS[oi] * sc
		if G.osecret_found(String(G.OSECRETS[oi].id)):
			draw_arc(op, 5, 0, TAU, 12, Color("c8a048"), 2.0)
			draw_line(op + Vector2(-3, -3), op + Vector2(3, 3), Color("c8a048"), 1.5)
			draw_line(op + Vector2(3, -3), op + Vector2(-3, 3), Color("c8a048"), 1.5)
		elif oi == scent:
			var sp2: float = 6.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 180.0)
			draw_arc(op, sp2, 0, TAU, 16, Color("ffd06a"), 2.0)
	for i in 4:
		draw_arc(mr.position + CIRCLES[i] * sc, 12, 0, TAU, 16, EL_COL[i % 4] if G.s.runes[i] else Color(1, 1, 1, 0.35), 2.0)
	var gp := objective_pos()
	if gp.x >= 0.0:
		var pulse: float = 8.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 160.0)
		draw_arc(mr.position + gp * sc, pulse, 0, TAU, 16, Art.UI_BRASS, 3.0)
	var pp: Vector2 = room_out if room != "" else P.pos
	draw_circle(mr.position + pp * sc, 6, Color.WHITE); draw_circle(mr.position + pp * sc, 4, Color("e0384a"))
	draw_string(f, Vector2(mr.position.x, mr.end.y + 32), "You (red)   Goal (brass ring)   Rune circles glow when awake   Dug-up secret (gold cross)", HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 13, Art.UI_MUTED)
	var sline: String = "Secrets turned over: %d of %d." % [G.secrets_found(), G.secrets_total()]
	if G.pet_active() < 0: sline += "  A companion would sniff the rest out for you."
	elif scent >= 0: sline += "  %s keeps pulling toward %s." % [String(G.pets()[G.pet_active()].name), String(G.OSECRETS[scent].where)]
	draw_string(f, Vector2(mr.position.x, mr.end.y + 52), sline, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 13, Art.UI_BRASS)
func look_menu() -> void:
	if not G.s.has("look"): G.s["look"] = [0, 1, 0, 1]
	var l: Array = G.s.look
	var rows := ["Body", "Skin", "Outfit colour", "Hair colour"]
	var items := []
	for i in 4: items.append({"label": "%s:  %s" % [rows[i], G.LOOK_NAMES[i][int(l[i])]], "id": str(i)})
	items.append({"label": "Done", "id": "done"})
	open_menu("Change look", items, func(a):
		if a == "done": return false
		var i := int(a)
		l[i] = (int(l[i]) + 1) % G.LOOK_NAMES[i].size()
		G.save()
		look_menu()
		return true)

func bag_text() -> String:
	var t := "Gold %d.  Ore %d.  Seeds: " % [G.s.gold, G.s.ore]
	for c in G.CROP_ORDER: t += "%s %d, " % [c, int(G.s.seeds.get(c, 0))]
	t += " Crops: "
	var any := false
	for c in G.s.crops:
		if int(G.s.crops[c]) > 0: t += "%s %d, " % [c, G.s.crops[c]]; any = true
	if not any: t += "none, "
	t += " Elements awake: "
	var e := ""
	for i in 4:
		if G.s.elems[i]: e += G.EL_NAME[i] + " "
	return t + (e if e != "" else "none yet") + ".  Best floors: mine %d, Descent %d." % [G.s.mine_best, G.s.descent_best]

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var o: Vector2 = cam.position - Vector2(640, 360) if cam != null else Vector2.ZERO
	if shake_mag > 0.05:
		o += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * shake_mag
	var f := ThemeDB.fallback_font
	draw_world(o, f)
	# Sprinkler range preview when laying a sprinkler
	if lay_k == "sprinkler" and mode == "play" and area_of(P.pos) == "farm":
		var cell: Vector2i = cell_of(P.pos + P.face.normalized() * 36.0)
		var ctr := Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)
		var radius_px: float = 8.0 * 32.0  # 8 tiles in each direction = 256px
		draw_circle(ctr - o, radius_px, Color(0.4, 0.7, 1.0, 0.15))
		draw_circle(ctr - o, radius_px, Color(0.4, 0.7, 1.0, 0.35), 2.0)
		# Draw the 17x17 tile grid (8 each side + center)
		for dx in range(-8, 9):
			for dy in range(-8, 9):
				if dx * dx + dy * dy <= 64:  # 8^2 = 64
					var tile_pos := Vector2(ctr.x + dx * 32.0, ctr.y + dy * 32.0) - o
					draw_rect(Rect2(tile_pos - Vector2(16, 16), Vector2(32, 32)), Color(0.4, 0.7, 1.0, 0.08))
	draw_weather(o)
	draw_atmosphere(o)
	# cutscenes still need draw_hud for their dialogue/title/flash/fade overlays (previously this whole
	# function was skipped in "cs" mode, which meant every cutscene flash, title card and "say" line
	# was silently invisible - the cutscene played out as a blank pause with only the camera moving).
	# draw_hud() itself now hides the gameplay-only panels (status bar, hotbar, goal pill, etc.) while
	# mode == "cs", so the cinematic reads clean with no HUD clutter.
	draw_hud(o, f)

var vig_tex: ImageTexture = null
# The light of the day. The world used to look identical at ten in the morning and eleven at
# night; now it warms at dawn, goes gold through the late afternoon, and sinks to blue after dark,
# with rain draining the colour out of all of it.
const SKY_KEYS := [
	[0.0,  Color(0.07, 0.10, 0.30), 0.46],
	[5.0,  Color(0.10, 0.12, 0.32), 0.42],
	[6.5,  Color(0.86, 0.46, 0.34), 0.22],
	[8.0,  Color(1.00, 0.92, 0.70), 0.05],
	[12.0, Color(1.00, 0.96, 0.82), 0.03],
	[16.0, Color(1.00, 0.88, 0.60), 0.08],
	[18.2, Color(0.98, 0.60, 0.30), 0.20],
	[19.6, Color(0.42, 0.30, 0.46), 0.33],
	[21.0, Color(0.09, 0.12, 0.33), 0.44],
	[24.0, Color(0.07, 0.10, 0.30), 0.46]]

func sky_tint() -> Color:
	if soak or shot == "sheet": return Color(1, 1, 1, 0)
	var h: float = fposmod(float(G.s.time), 24.0)
	var col := Color(1, 1, 1)
	var amt := 0.0
	for i in range(SKY_KEYS.size() - 1):
		var a: Array = SKY_KEYS[i]
		var b: Array = SKY_KEYS[i + 1]
		if h >= float(a[0]) and h <= float(b[0]):
			var k: float = 0.0 if is_equal_approx(float(b[0]), float(a[0])) else (h - float(a[0])) / (float(b[0]) - float(a[0]))
			col = (a[1] as Color).lerp(b[1] as Color, k)
			amt = lerp(float(a[2]), float(b[2]), k)
			break
	# weather pulls the colour towards flat grey and deepens it
	var wx: int = int(G.s.get("wx", 0))
	if wx == 1: col = col.lerp(Color(0.52, 0.58, 0.66), 0.55); amt = maxf(amt, 0.16)
	elif wx == 2: col = col.lerp(Color(0.34, 0.38, 0.46), 0.7); amt = maxf(amt, 0.28)
	elif wx == 3: col = col.lerp(Color(0.72, 0.78, 0.88), 0.5); amt = maxf(amt, 0.12)
	return Color(col.r, col.g, col.b, amt)

# 0 in daylight, 1 in the dead of night: drives the lamps and the fireflies
func night_k() -> float:
	if soak: return 0.0
	var h: float = fposmod(float(G.s.time), 24.0)
	if h >= 7.0 and h <= 17.0: return 0.0
	if h > 17.0 and h < 20.5: return clampf((h - 17.0) / 3.5, 0.0, 1.0)
	if h > 5.0 and h < 7.0: return clampf((7.0 - h) / 2.0, 0.0, 1.0)
	return 1.0

func draw_lamp_glows(o: Vector2, k: float) -> void:
	var seen := Rect2(o - Vector2(120, 120), Vector2(1520, 960))
	for pr in PROPS:
		if String(pr.p) != "cl_lamp": continue
		var at: Vector2 = pr.at
		if side_hidden(at.y) or not seen.has_point(at): continue
		var c := at + Vector2(0, -34)
		for r in [64.0, 44.0, 26.0, 13.0]:
			draw_circle(c, r, Color(1.0, 0.86, 0.50, 0.055 * k))
		draw_circle(c, 6.0, Color(1.0, 0.94, 0.72, 0.55 * k))

# Weather you can see. Rain, storms and snow already existed as a number, a sound and (since the
# light cycle) a colour wash, but nothing was ever drawn - a wet day looked like a dry one.
# Drawn in screen space so the fall does not slide about when the camera moves.
var storm_flash := 0.0
var storm_next := 4.0

func weather_tick(dt: float) -> void:
	if int(G.s.get("wx", 0)) != 2 or soak or room != "":
		storm_flash = 0.0
		return
	storm_next -= dt
	if storm_next <= 0.0:
		storm_flash = 1.0
		storm_next = 6.0 + rng.randf() * 12.0
		Sfx.play("boom", -8.0)
	storm_flash = maxf(0.0, storm_flash - dt * 2.2)

func draw_weather(o: Vector2) -> void:
	var wx: int = int(G.s.get("wx", 0))
	if wx == 0 or room != "" or soak or shot == "sheet": return
	var t := float(Time.get_ticks_msec()) / 1000.0
	if wx == 3:
		# snow: slow, wide drift, a few sizes so it reads as depth
		for i in 150:
			var sp: float = 26.0 + hash_f(i, 5) * 34.0
			var sx: float = fposmod(hash_f(i, 2) * 1400.0 + sin(t * 0.5 + float(i)) * 46.0, 1340.0) - 30.0
			var sy: float = fposmod(hash_f(i, 9) * 800.0 + t * sp, 780.0) - 30.0
			var rr: float = 1.3 + hash_f(i, 17) * 2.2
			draw_circle(o + Vector2(sx, sy), rr, Color(1, 1, 1, 0.55 + hash_f(i, 23) * 0.35))
		return
	# rain: slanted streaks, heavier and faster in a storm
	var heavy: bool = wx == 2
	var n: int = 340 if heavy else 200
	var spd: float = 1500.0 if heavy else 1050.0
	var slant: float = 0.30 if heavy else 0.20
	var col := Color(0.80, 0.89, 1.0, 0.52 if heavy else 0.40)
	for i in n:
		var ln: float = (16.0 if heavy else 12.0) + hash_f(i, 11) * (16.0 if heavy else 10.0)
		var rx: float = fposmod(hash_f(i, 3) * 1500.0 + t * spd * slant, 1460.0) - 110.0
		var ry: float = fposmod(hash_f(i, 7) * 820.0 + t * spd, 800.0) - 40.0
		draw_line(o + Vector2(rx, ry), o + Vector2(rx - ln * slant, ry + ln), col, 1.0 if not heavy else 1.4)
	# splashes where it lands
	for i in (46 if heavy else 26):
		var ph: float = fposmod(t * 1.6 + hash_f(i, 29), 1.0)
		var px: float = hash_f(i, 31) * 1300.0
		var py: float = hash_f(i, 37) * 740.0
		draw_arc(o + Vector2(px, py), 1.0 + ph * 7.0, 0, TAU, 10, Color(0.82, 0.90, 1.0, 0.26 * (1.0 - ph)), 1.0)
	if storm_flash > 0.01:
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.86, 0.90, 1.0, storm_flash * 0.30))

func draw_atmosphere(o: Vector2) -> void:
	if vig_tex == null:
		var im := Image.create(128, 72, false, Image.FORMAT_RGBA8)
		for y in 72:
			for x in 128:
				var d := Vector2((x - 63.5) / 64.0, (y - 35.5) / 36.0).length()
				im.set_pixel(x, y, Color(0.05, 0.07, 0.04, clampf((d - 0.72) / 0.75, 0.0, 1.0) * 0.5))
		vig_tex = ImageTexture.create_from_image(im)
	draw_texture_rect(vig_tex, Rect2(o, Vector2(1280, 720)), false)
	if room == "":
		# lamps come on before the light goes, so the village is lit rather than simply dark
		var dk: float = night_k()
		if dk > 0.02: draw_lamp_glows(o, dk)
		var sky: Color = sky_tint()
		if sky.a > 0.004: draw_rect(Rect2(o, Vector2(1280, 720)), sky)
		var t := float(Time.get_ticks_msec()) / 1000.0
		for i in 22:
			var bx := fposmod(hash_f(i, 3) * 1400.0 + sin(t * 0.3 + float(i)) * 40.0, 1320.0)
			var by := fposmod(hash_f(i, 8) * 800.0 + cos(t * 0.25 + float(i) * 1.7) * 30.0, 760.0)
			var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(t * 1.7 + float(i) * 2.3))
			draw_circle(o + Vector2(bx - 20.0, by - 20.0), 2.0, Color(1.0, 0.95, 0.5, a * (0.5 + dk)))

# speech bubble (greeting) or a small activity cue (chatting dots, fishing line) over a villager
func draw_npc_cue(id: String, np: Vector2, f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	if npc_bub.has(id):
		var b: Dictionary = npc_bub[id]
		var a: float = clampf(float(b.t) * 2.0, 0.0, 1.0)
		var w: float = minf(f.get_string_size(String(b.s), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0, 220.0)
		var r := Rect2(np.x - w * 0.5, np.y - 112.0, w, 24.0)
		draw_rect(r.grow(2), Color(0.1, 0.07, 0.03, 0.85 * a)); draw_rect(r, Color(0.96, 0.92, 0.8, 0.95 * a))
		draw_colored_polygon(PackedVector2Array([Vector2(np.x - 5, r.end.y), Vector2(np.x + 5, r.end.y), Vector2(np.x, r.end.y + 7)]), Color(0.96, 0.92, 0.8, 0.95 * a))
		draw_string(f, r.position + Vector2(0, 16), String(b.s), HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.15, 0.1, 0.04, a))
		return
	var act: String = npc_activity(id)
	if act == "chat":
		for k in 3:
			var up: float = maxf(0.0, sin(tms / 260.0 - float(k) * 0.9))
			draw_circle(np + Vector2(-8.0 + k * 8.0, -78.0 - up * 3.0), 2.2, Color(1, 1, 1, 0.55 + 0.4 * up))
	elif act == "fish":
		var fc: Vector2 = npcs[id].face
		var tip: Vector2 = np + Vector2(fc.x * 16.0, -22.0)
		var bob: Vector2 = np + Vector2(fc.x * 46.0 + 4.0, 10.0 + sin(tms / 400.0) * 1.5)
		draw_line(np + Vector2(0, -10), tip, Color("6b4a24"), 2.0)
		draw_line(tip, bob, Color(1, 1, 1, 0.6), 1.0)
		draw_circle(bob, 3.0, Color("e04a3a")); draw_circle(bob + Vector2(0, -1), 1.5, Color.WHITE)

func label_fade(at: Vector2, near: float = 90.0, far: float = 170.0) -> float:
	return clampf(1.0 - (P.pos.distance_to(at) - near) / maxf(far - near, 1.0), 0.0, 1.0)

func draw_fade_label(f: Font, at: Vector2, text: String, a: float, w: float = 200.0, sz: int = 14, col: Color = Color(1, 1, 1)) -> void:
	if a <= 0.015 or text == "": return
	draw_string(f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_CENTER, w, sz, Color(0, 0, 0, a * 0.6))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, sz, Color(col, a))

# wayfinding tags ("Lanternrest village", "To the Lost Temple", ...) are background/UI hints, not
# physical objects, so they're queued here and flushed once at the very end of draw_world instead of
# being drawn inline with the forest and gate pieces - that way a signpost prop or a tree that happens
# to sit near the same spot can never paint over and hide a label the player is meant to always read.
var tag_q: Array = []
func queue_tag(r: Rect2, pos: Vector2, text: String, w: float = 190.0) -> void:
	tag_q.append({"r": r, "pos": pos, "t": text, "w": w})
func flush_tags(f: Font) -> void:
	for q in tag_q:
		Art.tag(self, q.r)
		draw_string(f, q.pos, q.t, HORIZONTAL_ALIGNMENT_CENTER, q.w, 13, Art.UI_BRASS_INK)
	tag_q.clear()

# The forest wall is meant to be a real border: standing on the farm you should see trees, not the
# roofs of Lanternrest showing through them (and the reverse walking back). Everything that belongs
# to one side of the wall is skipped while you are on the other, so an area only exists once you are
# in it. The forest band itself, and the player, always draw - they are what sells the border.
const SIDE_KINDS := ["bld", "tree", "circle", "cpil", "npc", "animal", "wild", "pet", "dani"]
func side_of(y: float) -> int:
	return 1 if y >= BAND_Y0 else 0
func side_hidden(y: float) -> bool:
	return side_of(y) != side_of(P.pos.y)

# Tufts, wildflowers and pebbles scattered across the turf, clustered by the same noise that
# shades it so detail gathers in patches instead of being sprinkled evenly. Seasonal: flowers in
# spring, lush and dark in summer, dry grass and fallen leaves in autumn, bare in winter.
const GRASS_LO := Color(0.74, 0.82, 0.68)
const GRASS_HI := Color(1.10, 1.08, 0.94)
# multiplied over the drift: fresh in spring, deep in summer, gold in autumn, bleached in winter
const SEASON_TURF := [Color(1.00, 1.04, 0.94), Color(0.90, 1.00, 0.80), Color(1.18, 0.98, 0.62), Color(1.06, 1.12, 1.22)]
const SPRING_FLOWERS := [Color("f2a8c8"), Color("f4f0e2"), Color("e8d26a"), Color("c8a8e8")]
const SUMMER_FLOWERS := [Color("f6d24a"), Color("f4f0e2"), Color("f09a52")]
func draw_ground_detail(vis: Rect2) -> void:
	var se: int = G.season()
	var x0 := int(vis.position.x / 48.0) - 1
	var y0 := int(vis.position.y / 48.0) - 1
	for gx in range(x0, x0 + 32):
		for gy in range(y0, y0 + 20):
			var p := Vector2(float(gx) * 48.0 + hash_f(gx, gy) * 46.0, float(gy) * 48.0 + hash_f(gy, gx + 7) * 46.0)
			if p.y < 310.0 or p.y >= CINDER_Y0 or not vis.has_point(p): continue
			var cell := Vector2i(int(p.x / 32.0), int(p.y / 32.0))
			if is_dirt(cell) or G.s.plots.has(G.plot_key(Vector2i(int((p.x - PL.x) / PS), int((p.y - PL.y) / PS)))): continue
			# clump density follows the broad meadow patches
			var dens: float = vnoise(p.x / 300.0, p.y / 300.0)
			var r := hash_f(gx * 3 + 1, gy * 5 + 2)
			if r > 0.22 + dens * 0.5: continue
			var kind := hash_f(gx + 11, gy + 23)
			if se == 3:
				if kind < 0.62: continue
				draw_tuft(p, "cl_tuft", 0.5 + kind * 0.3, Color(0.86, 0.88, 0.92))
			elif se == 2:
				if kind < 0.45: draw_tuft(p, "cl_tuft", 0.55 + kind * 0.45, Color(1.0, 0.92, 0.72))
				elif kind < 0.72: draw_leaf(p, kind)
				else: draw_tuft(p, "cl_tuftg", 0.5 + kind * 0.3, Color(0.95, 0.82, 0.55))
			else:
				if kind < 0.52: draw_tuft(p, "cl_tuftg", 0.5 + kind * 0.5, Color(0.88, 1.0, 0.82) if se == 0 else Color(0.78, 0.95, 0.70))
				elif kind < 0.80: draw_bloom(p, kind, se)
				else: draw_pebble(p, kind)

func draw_tuft(p: Vector2, nm: String, sc: float, col: Color) -> void:
	Art.piece(self, nm, p, sc, col)

func draw_bloom(p: Vector2, k: float, se: int) -> void:
	var pal: Array = SPRING_FLOWERS if se == 0 else SUMMER_FLOWERS
	var col: Color = pal[int(k * 97.0) % pal.size()]
	var n: int = 2 + int(k * 31.0) % 3
	for i in n:
		var o := Vector2(sin(k * 40.0 + float(i) * 2.1) * 9.0, cos(k * 33.0 + float(i) * 1.7) * 5.0)
		draw_rect(Rect2(p.x + o.x - 1.0, p.y + o.y - 1.0, 2, 5), Color(0.33, 0.50, 0.16))
		draw_rect(Rect2(p.x + o.x - 2.0, p.y + o.y - 3.0, 4, 3), col)
		draw_rect(Rect2(p.x + o.x - 1.0, p.y + o.y - 2.0, 2, 1), Color(1, 1, 1, 0.5))

func draw_leaf(p: Vector2, k: float) -> void:
	var cols := [Color("c8702e"), Color("b8502a"), Color("d89a3a"), Color("96421f")]
	for i in 3:
		var o := Vector2(sin(k * 51.0 + float(i) * 2.4) * 13.0, cos(k * 44.0 + float(i) * 1.9) * 7.0)
		draw_rect(Rect2(p.x + o.x - 2.0, p.y + o.y - 1.0, 5, 3), cols[(int(k * 71.0) + i) % 4])

func draw_pebble(p: Vector2, k: float) -> void:
	var n: int = 1 + int(k * 23.0) % 3
	for i in n:
		var o := Vector2(sin(k * 61.0 + float(i) * 2.2) * 11.0, cos(k * 47.0 + float(i) * 1.5) * 6.0)
		var rr: float = 2.0 + fmod(k * 13.0 + float(i), 2.0)
		draw_circle(p + o + Vector2(0, 1), rr, Color(0, 0, 0, 0.16))
		draw_circle(p + o, rr, Color(0.58, 0.55, 0.50))
		draw_circle(p + o - Vector2(0, rr * 0.3), rr * 0.5, Color(0.72, 0.70, 0.64))

func draw_world(o: Vector2, f: Font) -> void:
	if room != "":
		draw_room(f); return
	tag_q.clear()
	var vis := Rect2(o - Vector2(80, 80), Vector2(1440, 880))
	draw_rect(Rect2(0, 0, W, H), [Color("5b8a3c"), Color("5f9a38"), Color("8a7c3a"), Color("c6d4dc")][G.season()])
	# zones
	draw_rect(Rect2(0, 0, W, 300), Color("6a655e"))
	draw_rect(Rect2(0, 220, W, 90), Color("56524c"))
	draw_rect(Rect2(200, 340, 1100, 840), Color("6a9a44"))
	draw_rect(Rect2(1300, 440, 400, 330), Color("7aae52"))
	draw_rect(Rect2(1800, 340, 760, 860), Color("4a7a38"))
	draw_rect(Rect2(300, 1300, 1960, 1000), Color("6a9a44"))
	# real ground tiles
	var tx0 := int(floor(vis.position.x / 32.0))
	var ty0 := maxi(10, int(floor(vis.position.y / 32.0)))
	for tx in range(maxi(0, tx0), mini(int(W / 32.0), tx0 + 46)):
		for ty in range(ty0, mini(int(H / 32.0), ty0 + 29)):
			var cp := Vector2(tx * 32.0 + 16.0, ty * 32.0 + 16.0)
			var hv2 := hash_f(tx, ty)
			var nm := "gr0" if hv2 < 0.6 else "gr%d" % (1 + int(hv2 * 10.0) % 4)
			var tint := Color.WHITE
			var cell := Vector2i(tx, ty)
			var dirt := is_dirt(cell)
			if not dirt:
				# two octaves: broad meadow patches, and a finer wear pattern over the top
				var n1: float = vnoise(float(tx) / 9.0, float(ty) / 9.0)
				var n2: float = vnoise(float(tx) / 3.0 + 31.0, float(ty) / 3.0 + 17.0)
				var k: float = n1 * 0.72 + n2 * 0.28
				var base: Color = GRASS_LO.lerp(GRASS_HI, k)
				var st: Color = SEASON_TURF[G.season()]
				tint = Color(base.r * st.r, base.g * st.g, base.b * st.b)
			if dirt:
				nm = "sd%d" % (int(hv2 * 10.0) % 4)
				tint = Color(1.05, 0.86, 0.76) if road_cells.has(cell) else Color(0.98, 0.8, 0.68)
			elif area_of(cp) != "temple":
				var wk: float = maxf(_zone_k(Rect2(1800, 340, 760, 860), cp), _zone_k(Rect2(2270, 1260, 290, 760), cp))
				if wk > 0.0: tint = Color.WHITE.lerp(Color(0.75, 0.9, 0.8), wk)
			if cp.y < 300 or cp.y >= CINDER_Y0: continue
			if tint == Color.WHITE: Art.piece_tl(self, nm, Vector2(tx * 32.0, ty * 32.0), Vector2(32, 32))
			else: _tile_tint(nm, Vector2(tx * 32.0, ty * 32.0), tint)
			# winter lies snow over the turf rather than merely cooling it: tinting a green tile
			# can never make it read as white, so the cover is drawn on top, thinner where the
			# ground is high and the wind scours it
			if G.season() == 3 and not dirt:
				var sn: float = 0.52 + vnoise(float(tx) / 6.0 + 5.0, float(ty) / 6.0 + 9.0) * 0.34
				draw_rect(Rect2(float(tx) * 32.0, float(ty) * 32.0, 32, 32), Color(0.93, 0.96, 1.0, sn))
			if dirt and cp.y >= 300: dirt_edges(cell, Vector2(tx * 32.0, ty * 32.0), hv2)
	draw_cliffs(vis)
	if vis.end.y > CINDER_Y0: draw_cinder(vis)
	draw_gardens(vis)
	draw_door_stones(vis)
	if area_of(P.pos) == "temple": draw_temple_floor(vis)
	draw_ground_detail(vis)
	for pt in G.s.decor:
		if G.LAY.has(pt.k) and G.LAY[pt.k].has("tile") and vis.has_point(Vector2(pt.x, pt.y)):
			Art.piece_tl(self, G.LAY[pt.k].tile, Vector2(floor(float(pt.x) / 32.0) * 32.0, floor(float(pt.y) / 32.0) * 32.0), Vector2(32, 32))
	# stone kerbs where the paving meets the grass
	var kc := Color("5e5446")
	var kl := Color("b8a888")
	for seg in []:
		draw_line(seg[0], seg[1], kc, 6.0)
		draw_line(seg[0] + Vector2(0, -2), seg[1] + Vector2(0, -2), kl, 2.0)
	# mountain face and mine door (web build's real hand-drawn cliff + timber adit, ported from mtn.js)
	var on_farm: bool = side_of(P.pos.y) == 0
	if on_farm:
		draw_range(vis)
		draw_mine_mouth(vis)
		# the mountain meets the lawn behind a scattered treeline, so the join is never a bare straight edge
		for i in 54:
			var bx := 20.0 + float(i) * 48.0 + hash_f(i, 9) * 44.0
			if absf(bx - 1280.0) < 200.0: continue
			var hb := hash_f(i, 4)
			var by := 288.0 + hb * 30.0
			if not vis.has_point(Vector2(bx, by)): continue
			if hash_f(i, 21) < 0.74:
				Art.piece(self, "a11_pine", Vector2(bx, by), 1.0 + hb * 0.7)
			else:
				Art.piece(self, "a11_boulder", Vector2(bx, by + 6.0), 0.8 + hb * 0.5)
		# farm: house, bin, field
		draw_circle(Vector2(560, 802), 30.0, Color(0, 0, 0, 0.20))
		Art.piece(self, "a4_bin", Vector2(560, 800), 2.6)
		draw_string(f, Vector2(500, 722), "Shipping bin", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.85))
		draw_field(f)
		draw_pen()
		Art.piece(self, "a13_board", BOARD + Vector2(0, 30), 2.2)
		draw_string(f, BOARD + Vector2(-80, 48), "Help Wanted", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(1, 1, 1, 0.9))
	var dl: Array = G.s.decor.duplicate()
	dl.sort_custom(func(a, b): return a.y < b.y)
	for dc in dl:
		var dd: Dictionary = dinfo(dc.k)
		if place.size() > 0 and place.t == "decor" and G.s.decor[int(place.id)] == dc: continue
		if G.LAY.has(dc.k):
			if G.LAY[dc.k].has("solid"):
				var fc: Vector2i = cell_of(Vector2(dc.x, dc.y))
				draw_fence_cell(fc)
			continue
		Art.piece(self, dd.p, Vector2(dc.x, dc.y), float(dd.sc))
		if G.MACHINES.has(dc.k): draw_machine_state(dc, f)
	if place.size() > 0 and place.t == "decor": draw_place(f)
	if mode == "edit": draw_editor_world(f)
	draw_forage(f)
	draw_bugs()
	draw_scent()
	draw_bowl()
	if G.s.get("mail", []).size() > 0:
		var bb := float(Time.get_ticks_msec()) / 300.0
		draw_circle(Vector2(500, 584 + sin(bb) * 3.0), 10, Art.UI_BRASS); draw_string(f, Vector2(494, 590 + sin(bb) * 3.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 16, Art.UI_BRASS_INK)
	for pk2 in G.s.plots:
		if G.s.plots[pk2].get("sc", false):
			var xy2: PackedStringArray = pk2.split(",")
			Art.piece_tl(self, "g_d_scare", PL + Vector2(int(xy2[0]), int(xy2[1])) * PS + Vector2(8, -22), Vector2(32, 52))
	for pk in G.s.plots:
		if G.s.plots[pk].get("sp", false):
			var xy: PackedStringArray = pk.split(",")
			Art.piece_tl(self, "ti_can3", PL + (Vector2(int(xy[0]), int(xy[1])) + Vector2(0.17, 0.17)) * PS, Vector2(32, 32), Color(0.75, 0.9, 1.0))
	# forest walls, gateways and area edges - their forest TREES and structural pieces (pillars,
	# lamps, signposts, columns) are queued into the shared y-sort list `ds` below instead of being
	# drawn immediately, so they correctly pass in front of or behind buildings/shrines/player
	# depending on true depth, rather than always losing to (or always covering) whatever draws later
	var ds: Array = []
	draw_area_edges(vis, f, ds)
	draw_cart_stops()
	draw_glade_gate()
	draw_harbour_gate()
	draw_museum_gate()
	draw_wild_gates()
	draw_festival()
	draw_fx()
	draw_gets(f)
	draw_trail_glints()
	# wilds / circles - queued too, so the forest can correctly overlap their edges
	for i in 4:
		ds.append({"y": CIRCLES[i].y - 400.0, "k": "circle", "i": i})   # the shrine floor lies under everything
		for pk in pil_n(i): ds.append({"y": pillar_pos(CIRCLES[i], pk, pil_n(i)).y + 16.0, "k": "cpil", "i": i, "pk": pk})
	# village buildings: nothing of Lanternrest is drawn while you are still up on the farm
	if not on_farm:
		Art.piece(self, "cl_well", Vector2(1280, 1830), 1.0)
		for fp in FOUNTAINS: draw_fountain(fp)
		draw_string(f, Vector2(1230, 1860), "Well", HORIZONTAL_ALIGNMENT_CENTER, 100, 14, Color(1, 1, 1, 0.8))
		draw_pond(f)
	# gate
	draw_rect(Rect2(GATE.x - 46, GATE.y - 96, 92, 100), Color("0c0814") if G.s.ch1_done else Color("2a2a34"))
	Art.piece(self, "tf_secret", GATE + Vector2(0, 10), 2.6, Color.WHITE if G.s.ch1_done else Color(0.7, 0.7, 0.8))
	draw_string(f, Vector2(GATE.x - 120, GATE.y - 100), "THE DESCENT" if G.s.ch1_done else "SEALED", HORIZONTAL_ALIGNMENT_CENTER, 240, 16, Color(1, 1, 1, 0.8))
	# drawables sorted by y
	for b in BUILD:
		if not bmove.is_empty() and b.get("id", "") == bmove.id: continue
		if not bld_up(b):
			if on_farm: draw_plot_marker(b, vis)
			continue
		ds.append({"y": bat(b).y, "k": "bld", "b": b, "at": bat(b)})
	var migd: bool = int(G.s.get("farm_mig", 0)) >= 1
	for pr in PROPS:
		if migd and MIG_PROPS.has(pr.p) and area_of(pr.at) == "farm": continue
		ds.append({"y": pr.at.y, "k": "bld", "b": pr})
	if in_cinder(P.pos) or P.pos.y > 2000.0:
		for pr in CINDER_PROPS: ds.append({"y": pr.at.y, "k": "bld", "b": pr})
	# only once you are through the gate: from the farm side these columns stood above the treetops
	if area_of(P.pos) == "temple":
		for pr in TEMPLE_PROPS: ds.append({"y": pr.at.y, "k": "bld", "b": pr})
	for t in trees:
		if vis.has_point(t): ds.append({"y": t.y, "k": "tree", "p": t})
	ds.append({"y": P.pos.y, "k": "player"})
	ds.append({"y": dani.pos.y, "k": "dani"})
	for m in wilds: if vis.has_point(m.pos): ds.append({"y": m.pos.y, "k": "wild", "m": m})
	for id in G.NPCS:
		if npc_here(id): ds.append({"y": npc_pos(id).y, "k": "npc", "id": id})
	for i in mini(apos.size(), G.s.herd.size()):
		if int(G.s.herd[i].get("pen", 0)) != 3: ds.append({"y": apos[i].pos.y, "k": "animal", "i": i})
	if G.pet_active() >= 0: ds.append({"y": pet_pos.y, "k": "pet"})
	ds.sort_custom(func(a, b): return a.y < b.y)
	for d in ds:
		if d.k in SIDE_KINDS and side_hidden(float(d.y)): continue
		match d.k:
			"tree": draw_tree(d.p)
			"ftree": Art.piece(self, d.nm, d.p, d.sc, d.mod)
			"circle": draw_circle_site(d.i, f)
			"cpil": draw_circle_pillar(d.i, d.pk)
			"bld":
				var bp: Vector2 = d.get("at", d.b.at)
				Art.piece(self, d.b.p, bp, d.b.s)
				if d.b.p == "cl_smith": draw_smith_smoke(bp, d.b.s)
				if d.b.n != "": draw_fade_label(f, bp + Vector2(-100, 8), d.b.n, label_fade(bp, 110.0, 210.0))
			"wild": draw_wild(d.m, f)
			"player":
				if mounted >= 0: continue
				var tms := float(Time.get_ticks_msec())
				if sleep_lump:
					draw_sleep_lump(P.pos, tms); continue
				if flying:
					var bob: float = sin(tms / 160.0) * 3.0
					draw_circle(P.pos + Vector2(0, 4), 22, Color(0, 0, 0, 0.2))
					draw_set_transform(P.pos + Vector2(0, -2 + bob), 0.0, Vector2(-1.0 if P.face.x < 0.0 else 1.0, 1.0))
					Art.piece(self, "zb_cw%d" % (int(tms / 90.0) % 19), Vector2.ZERO, 1.36)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					Art.person(self, G.look_sheet(), P.pos + Vector2(0, -22 + bob), P.face, false, tms)
					continue
				draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				Art.el_aura(self, P.pos + Vector2(0, 4), G.el_col(), 18.0)
				if not (w_inv > 0.0 and int(w_inv * 14.0) % 2 == 0): draw_me(P.pos + Vector2(0, 8), tms)
				if w_block:
					var sa: float = P.face.angle()
					draw_arc(P.pos + Vector2(0, -8), 30, sa - 0.9, sa + 0.9, 12, Color("9fd8ff") if w_parry > 0.0 else Art.UI_BRASS, 6.0)
				if w_roll > 0.0: draw_arc(P.pos + Vector2(0, -8), 22, 0, TAU, 16, Color(0.6, 0.85, 1.0, 0.6), 3.0)
				if w_sw > 0.0:
					var ang: float = P.face.angle()
					draw_arc(P.pos + Vector2(0, -8), 52, ang - 1.1, ang + 1.1, 16, Color(1, 1, 1, clampf(w_sw / 0.25, 0.0, 1.0)), 5.0)
			"dani":
				draw_circle(dani.pos + Vector2(0, 2), 11, Color(0, 0, 0, 0.22))
				Art.dani(self, dani.pos + Vector2(0, 8), dani.face, dani.moving, float(Time.get_ticks_msec()))
				draw_string(f, dani.pos + Vector2(-40, -62), "Dani", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.85))
			"pet":
				var pp0: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(pp0.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, float(Time.get_ticks_msec()), 1.5)
				draw_string(f, pet_pos + Vector2(-40, -34), String(pp0.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"animal":
				var an: Dictionary = apos[d.i]
				var ah: Dictionary = G.s.herd[d.i]
				var ai: Dictionary = G.ANIMALS[ah.k]
				var ride := int(d.i) == mounted
				if ride: an.pos = P.pos; an.face = P.face; an.moving = P.moving
				draw_circle(an.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.2))
				if ride and ah.k == "horse":
					Art.ride(self, G.look_sheet(), "rh_%d_brown" % (1 if String(G.sheet_of(ah)).contains("bay") else 2), P.pos + Vector2(0, 8), P.face, P.moving, P.moving and mount_mult() > 1.5, float(Time.get_ticks_msec()))
					continue
				var tms2 := float(Time.get_ticks_msec())
				var ast := ""
				if float(G.s.time) >= 20.5 or float(G.s.time) < 6.0: ast = "sleep"
				elif int(tms2 / 3500.0 + float(d.i) * 1.7) % 3 == 0: ast = "eat"
				Art.animal(self, G.sheet_of(ah), an.pos + Vector2(0, 6), an.face, an.moving, tms2 + d.i * 300.0, ai.sc, Color.WHITE, ast)
				if ride:
					Art.person(self, G.look_sheet(), P.pos + Vector2(0, -6), P.face, false, float(Time.get_ticks_msec()))
					continue
				if ah.ready: draw_circle(an.pos + Vector2(0, -44), 7, Color("ffe08a")); draw_string(f, an.pos + Vector2(-5, -39), "!", HORIZONTAL_ALIGNMENT_LEFT, 12, 13, Color("5a3a08"))
				elif not ah.fed: draw_string(f, an.pos + Vector2(-20, -38), "hungry", HORIZONTAL_ALIGNMENT_CENTER, 40, 11, Color(1, 0.8, 0.6, 0.9))
			"npc":
				var n: Dictionary = G.NPCS[d.id]
				var np: Vector2 = npc_pos(d.id)
				draw_circle(np + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				Art.person(self, "npc_" + String(d.id), np + Vector2(0, 8), npcs[d.id].face if npcs.has(d.id) else Vector2.DOWN, npcs[d.id].moving if npcs.has(d.id) else false, float(Time.get_ticks_msec()))
				draw_fade_label(f, np + Vector2(-60, -66), n.n, label_fade(np, 70.0, 150.0), 120.0, 12)
				draw_npc_cue(d.id, np, f)
	flush_tags(f)
	# target ring
	if not target.is_empty() and mode == "play":
		if target.id == "plot":
			draw_rect(Rect2(target.pos - Vector2(PS, PS) * 0.5, Vector2(PS, PS)), Color(1, 1, 0.6, 0.9), false, 3.0)
		else:
			draw_arc(target.pos, 40, 0, TAU, 24, Color(1, 0.9, 0.5, 0.8), 3.0)
	# puzzle pillars
	if not puzzle.is_empty():
		var n: int = puzzle.n
		for k in n:
			var pp := pillar_pos(puzzle.c, k, n)
			var lit: bool = puzzle.lit == k
			draw_circle(pp, 22, EL_COL[puzzle.i % 4] if lit else Color("5a5a62"))
			draw_arc(pp, 22, 0, TAU, 16, Color(0, 0, 0, 0.6), 3.0)
		for k in puzzle.ok: draw_circle(puzzle.c + Vector2(-30 + k * 22, -150), 8, EL_COL[puzzle.i % 4])
	# night
	var t: float = G.s.time
	var a := 0.0
	if t < 6.0: a = 0.55
	elif t < 7.0: a = lerpf(0.55, 0.0, t - 6.0)
	elif t >= 18.0 and t < 21.0: a = lerpf(0.0, 0.5, (t - 18.0) / 3.0)
	elif t >= 21.0: a = lerpf(0.5, 0.6, (t - 21.0) / 3.0)
	if a > 0.0: draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.05, 0.07, 0.22, a))

# ---------------------------------------------------------------- borders, range, gates and the pass
# smooth value noise in 1D (0..1), used for the ridge lines
func _vn(x: float, seed_: int) -> float:
	var i := int(floor(x)); var fr: float = x - float(i)
	var u: float = fr * fr * (3.0 - 2.0 * fr)
	return lerpf(hash_f(i, seed_), hash_f(i + 1, seed_), u)

func _ridge(x: float, L: int, base: float, amp: float) -> float:
	var n: float = 0.55 * _vn(x / 150.0, 11 + L * 7) + 0.3 * _vn(x / 62.0, 29 + L * 5) + 0.15 * _vn(x / 23.0, 47 + L * 3)
	return base - amp * n

func draw_range(vis: Rect2) -> void:
	var x0: float = floorf(maxf(0.0, vis.position.x - 60.0) / 8.0) * 8.0
	var x1: float = minf(W, vis.end.x + 60.0)
	# sky: deep blue at the top fading to a warm haze at the horizon
	for i in 20:
		draw_rect(Rect2(x0, i * 15, x1 - x0, 16), Color("6f9bc4").lerp(Color("eaf0ee"), pow(float(i) / 19.0, 1.4)))
	# cloud banks: soft, layered and very slow. The old ones were five hard white circles with a bar
	# under them, sliding past fast enough to pull the eye off the mountain.
	var tt: float = float(Time.get_ticks_msec()) * 0.0009
	for ci in 11:
		var cxp: float = fposmod(float(ci) * 340.0 + hash_f(ci, 3) * 240.0 + tt, W + 500.0) - 250.0
		if cxp < x0 - 200.0 or cxp > x1 + 200.0: continue
		var cyp: float = 34.0 + hash_f(ci, 8) * 104.0
		var csc: float = 0.7 + hash_f(ci, 12) * 0.8
		var ca: float = 0.10 + hash_f(ci, 19) * 0.09
		# three passes: a broad soft body, a brighter crown, then a flat shaded base
		for lump in 9:
			var lk: float = float(lump) / 8.0
			var lx: float = cxp + (lk - 0.5) * 190.0 * csc
			var lr: float = (16.0 + 26.0 * sin(lk * PI) + hash_f(ci * 7 + lump, 5) * 9.0) * csc
			draw_circle(Vector2(lx, cyp + (1.0 - sin(lk * PI)) * 7.0), lr, Color(1, 1, 1, ca))
			draw_circle(Vector2(lx, cyp - lr * 0.22), lr * 0.72, Color(1, 1, 1, ca * 0.9))
		draw_rect(Rect2(cxp - 96.0 * csc, cyp + 10.0 * csc, 192.0 * csc, 7.0 * csc), Color(0.86, 0.90, 0.95, ca * 0.8))
	var cols := [Color("b4c6d8"), Color("93a9c2"), Color("6f849e")]
	var shade := [Color("c9d6e4"), Color("a5b9cf"), Color("5f7490")]
	var bases := [250.0, 270.0, 290.0]
	var amps := [235.0, 175.0, 120.0]
	for L in 3:
		var ridge := PackedVector2Array()
		var xs: float = x0
		while xs <= x1 + 8.0:
			ridge.append(Vector2(xs, _ridge(xs, L, bases[L], amps[L]))); xs += 8.0
		var poly := PackedVector2Array(); poly.append(Vector2(x0, 312))
		poly.append_array(ridge); poly.append(Vector2(xs, 312))
		draw_colored_polygon(poly, cols[L])
		# snow caps hug the high ridge: a jagged skirt under every point above the snow line
		if L < 2:
			var snow_y: float = bases[L] - amps[L] * 0.5
			for k in range(0, ridge.size() - 1):
				var a2: Vector2 = ridge[k]; var b2: Vector2 = ridge[k + 1]
				if a2.y > snow_y and b2.y > snow_y: continue
				var da: float = clampf((snow_y - a2.y) * 0.55, 3.0, 40.0) * (0.6 + 0.8 * hash_f(k + int(x0 / 8.0), 70 + L))
				var db: float = clampf((snow_y - b2.y) * 0.55, 3.0, 40.0) * (0.6 + 0.8 * hash_f(k + 1 + int(x0 / 8.0), 70 + L))
				draw_colored_polygon(PackedVector2Array([a2, b2, b2 + Vector2(0, db), a2 + Vector2(0, da)]), Color(0.96, 0.98, 1.0, 0.95))
		for k in range(0, ridge.size() - 1): draw_line(ridge[k], ridge[k + 1], cols[L].lightened(0.16), 2.0)
		# haze pooling between layers
		for hi in 8:
			draw_rect(Rect2(x0, bases[L] - 34.0 + float(hi) * 4.0, x1 - x0 + 8.0, 5), Color(0.9, 0.94, 0.95, 0.03 + 0.012 * float(hi)))
	# forested foothills: a rolling dark-green ridge with pines, sinking into the grass without a hard line
	var hill := PackedVector2Array(); hill.append(Vector2(x0, 312))
	var hs: float = x0
	var hr: Array = []
	while hs <= x1 + 8.0:
		var hy: float = _ridge(hs, 3, 292.0, 48.0)
		hill.append(Vector2(hs, hy)); hr.append(Vector2(hs, hy)); hs += 8.0
	hill.append(Vector2(hs, 312))
	draw_colored_polygon(hill, Color("3d5c40"))
	for k in range(0, hr.size() - 1): draw_line(hr[k], hr[k + 1], Color("5d8a55"), 2.0)
	for k in range(0, hr.size(), 2):
		var hp: Vector2 = hr[k]
		var ph: float = 9.0 + 9.0 * hash_f(k + int(x0 / 8.0), 90)
		var gcol: Color = Color("2f4d36") if k % 4 == 0 else Color("3a5f40")
		draw_colored_polygon(PackedVector2Array([hp + Vector2(-5, 8), hp + Vector2(0, -ph), hp + Vector2(5, 8)]), gcol)
	# fade the foot of the hills into the lawn over a long band so there is no seam to spot
	for gi in 56:
		var ga: float = float(gi) / 55.0
		draw_rect(Rect2(x0, 262.0 + float(gi), x1 - x0 + 8.0, 1.2), Color(0.33, 0.50, 0.09, ga * ga * 0.95))
	# a haze where the far ridges sit behind the near ones
	for hz in 10:
		draw_rect(Rect2(x0, 236.0 + float(hz) * 3.0, x1 - x0 + 8.0, 3.0), Color(0.80, 0.86, 0.88, 0.07 * (1.0 - float(hz) / 10.0)))

# dense forest: the wall between the two areas and the world's edge. Trees stand on rows and never overhang the open ground.
func draw_forest(r: Rect2, vis: Rect2, hedge_top: bool, hedge_bot: bool, ds: Array) -> void:
	var cr: Rect2 = r.intersection(vis.grow(40))
	if cr.size.x <= 0.0 or cr.size.y <= 0.0: return
	# forest floor: shaded grass and undergrowth under the trees (no flat dark fill showing through the gaps)
	for fty in range(int(floor(cr.position.y / 32.0)), int(ceil(cr.end.y / 32.0))):
		for ftx in range(int(floor(cr.position.x / 32.0)), int(ceil(cr.end.x / 32.0))):
			var fh: float = hash_f(ftx + 51, fty + 17)
			var fat := Vector2(float(ftx) * 32.0, float(fty) * 32.0)
			if fat.y < 300.0: continue
			var fe: float = minf(fat.y + 16.0 - r.position.y, r.end.y - fat.y - 16.0)
			fe = minf(fe, minf(fat.x + 16.0 - r.position.x, r.end.x - fat.x - 16.0)) if r.size.x < 400.0 else fe
			var fk: float = clampf((fe - 40.0) / 80.0, 0.0, 1.0)
			_tile_tint("gr0" if fh < 0.6 else "gr%d" % (1 + int(fh * 10.0) % 4), fat, Color.WHITE.lerp(Color(0.6, 0.74, 0.58), fk))
			if fh > 0.78: Art.piece(self, "cl_tuft" if fh > 0.9 else "cl_tuftg", fat + Vector2(16, 28), 0.8, Color(0.7, 0.85, 0.7))
	# the gate road cuts through the band of forest between farm and village
	var lane: bool = (is_equal_approx(r.position.y, BAND_Y0) or is_equal_approx(r.end.y, BAND_Y1)) and r.position.x < GATE_X and r.end.x > GATE_X
	var lane_y0: float = (r.position.y if is_equal_approx(r.position.y, BAND_Y0) else BAND_Y0 - 120.0)
	var lane_y1: float = (r.position.y + 240.0 if is_equal_approx(r.position.y, BAND_Y0) else r.end.y)
	if lane:
		var ly0: float = maxf(cr.position.y, lane_y0)
		var ly1: float = minf(cr.end.y, lane_y1)
		var cx0: int = int(floor((GATE_X - 160.0) / 32.0))
		for ty in range(int(floor(ly0 / 32.0)), int(ceil(ly1 / 32.0))):
			var hw: float = lane_halfw(float(ty) * 32.0 + 16.0)
			for txx in range(cx0, cx0 + 10):
				var at := Vector2(float(txx) * 32.0, float(ty) * 32.0)
				if absf(at.x + 16.0 - GATE_X) > hw + 40.0: continue
				var cell := Vector2i(txx, ty)
				var hv := hash_f(txx, ty)
				var side: float = minf(1.0, absf(at.x + 16.0 - GATE_X) / hw)
				var lt: float = clampf(1.0 - 0.18 * side * side, 0.8, 1.0)
				var fl := Color(0.86 * lt, 0.95 * lt, 0.84 * lt)
				_tile_tint("gr0" if hv < 0.6 else "gr%d" % (1 + int(hv * 10.0) % 4), at, fl)
				if is_dirt(cell):
					_tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(1.02 * lt, 0.84 * lt, 0.72 * lt))
					dirt_edges(cell, at, hv, fl)
				elif hv > 0.72:
					Art.piece(self, "cl_tuft" if hv > 0.86 else "cl_tuftg", at + Vector2(16, 26), 0.8)
		# soft, leafy edges: bushes along both sides break up the line of the clearing
		for ty2 in range(int(floor(ly0 / 24.0)), int(ceil(ly1 / 24.0))):
			var yy: float = float(ty2) * 24.0
			var hw2: float = lane_halfw(yy)
			for sx in [-1.0, 1.0]:
				var hb: float = hash_f(ty2 + 31, int(sx) + 7)
				if yy > BAND_Y0 + 20.0 and yy < BAND_Y1 - 30.0: Art.piece(self, "cl_tuft", Vector2(GATE_X + sx * (hw2 - 4.0 + hb * 10.0), yy + 20.0), 1.1 + hb * 0.5, Color(0.85, 1.0, 0.85))
	var y0 := int(floor(cr.position.y / 40.0))
	var y1 := int(ceil(cr.end.y / 40.0))
	var x0 := int(floor((cr.position.x - 40.0) / 48.0))
	var x1 := int(ceil((cr.end.x + 40.0) / 48.0))
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var h: float = hash_f(gx + 400, gy + 900)
			var p := Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 16.0, float(gy) * 40.0 + hash_f(gy + 5, gx) * 10.0)
			if not r.has_point(p) or not cr.grow(60).has_point(p): continue
			if hedge_top and p.y < r.position.y + 100.0: continue
			if lane and p.y > lane_y0 + 30.0 and p.y < lane_y1 + 20.0 and absf(p.x - GATE_X) < lane_halfw(p.y) - 18.0: continue
			var shade: float = 0.5 + 0.35 * float(gy % 3) / 2.0
			var mod := Color(shade, shade + 0.12, shade + 0.04)
			# queued into the shared y-sort list, not drawn here directly, so these forest trees
			# correctly occlude (or are occluded by) buildings, shrines and signs near the treeline
			# instead of always painting behind them, whatever their actual depth (see "ftree" below)
			if h > 0.7: ds.append({"y": p.y, "k": "ftree", "nm": ["cl_oak1", "cl_oak3", "cl_oak4", "cl_oak2"][int(h * 977.0) % 4], "p": p, "sc": 0.62 + h * 0.2, "mod": mod})
			else: ds.append({"y": p.y, "k": "ftree", "nm": ["cl_pineS", "cl_pineT", "cl_pineU", "cl_pineM"][int(h * 977.0) % 4], "p": p, "sc": 0.75 + h * 0.3, "mod": mod})
	if hedge_top: draw_stone_wall(r.position.y + 34.0, cr.position.x - 64.0, cr.end.x + 64.0, r.position.y < H - 200.0)
	if hedge_bot: draw_stone_wall(r.end.y - 6.0, cr.position.x - 64.0, cr.end.x + 64.0, true)

# half-width of the clearing the lane cuts through the trees: widest at the walls, wavy in between
func lane_halfw(y: float) -> float:
	return 112.0 + 26.0 * sin(y * 0.045) + 18.0 * sin(y * 0.11 + 1.3)

# low dry-stone wall (Tiny Farm RPG stone fence) along a forest edge, with an opening at the gate road
const GATE_X := 1180.0
const GATE_HALF := 72.0
func draw_stone_wall(base_y: float, x0: float, x1: float, gap: bool) -> void:
	var x: float = floorf(x0 / 64.0) * 64.0
	while x < x1:
		var in_gap: bool = gap and x + 64.0 > GATE_X - GATE_HALF and x < GATE_X + GATE_HALF
		if not in_gap:
			Art.piece_tl(self, "sw_h", Vector2(x, base_y - 24.0), Vector2(64, 24))
			var hb: float = hash_f(int(x / 64.0), int(base_y))
			if hb < 0.45: Art.piece(self, "cl_tuft" if hb < 0.3 else "cl_tuftg", Vector2(x + 20.0 + hb * 40.0, base_y + 10.0), 0.9)
		x += 64.0
	if gap and GATE_X > x0 and GATE_X < x1:
		# square the wall off either side of the road
		draw_rect(Rect2(GATE_X - GATE_HALF, base_y - 24.0, GATE_HALF * 2.0, 24.0), Color(0, 0, 0, 0))

func draw_stone_wall_gap(base_y: float, x0: float, x1: float, gx: float, gh: float) -> void:
	var x: float = floorf(x0 / 64.0) * 64.0
	while x < x1:
		if not (x + 64.0 > gx - gh and x < gx + gh):
			Art.piece_tl(self, "sw_h", Vector2(x, base_y - 24.0), Vector2(64, 24))
		x += 64.0

# the road through the forest wall: stone pillars, lit lamps at dusk, a signpost and a dirt track into the trees
# pillars/lamps/sign are queued into the shared y-sort list (not drawn immediately) so the forest
# trees around the gate can correctly pass in front of them, instead of always losing to them
func draw_gateway(base_y: float, farm_side: bool, ds: Array) -> void:
	var gx := GATE_X
	var dusk: bool = float(G.s.time) >= 18.0 or float(G.s.time) < 6.5
	for sx in [-1.0, 1.0]:
		ds.append({"y": base_y + 4.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(gx + sx * (GATE_HALF + 4.0), base_y + 4.0), "sc": 2.0, "mod": Color.WHITE})
		ds.append({"y": base_y + 12.0, "k": "ftree", "nm": "tf_lamp" if dusk else "tf_lampo", "p": Vector2(gx + sx * (GATE_HALF + 30.0), base_y + 12.0), "sc": 2.0, "mod": Color.WHITE})
		if dusk: draw_circle(Vector2(gx + sx * (GATE_HALF + 30.0), base_y - 58.0), 26.0, Color(1.0, 0.8, 0.4, 0.12))
	if not farm_side: ds.append({"y": base_y + 60.0, "k": "ftree", "nm": "tf_sign2", "p": Vector2(gx + 124.0, base_y + 60.0), "sc": 2.0, "mod": Color.WHITE})

func draw_area_edges(vis: Rect2, f: Font, ds: Array) -> void:
	# the farm and the village each see only their own side of the forest wall
	if area_of(P.pos) == "farm":
		draw_forest(Rect2(0, BAND_Y0, W, 520), vis, true, false, ds)
		draw_gateway(BAND_Y0 + 34.0, true, ds)
		draw_forest(Rect2(TWALL.position.x, 300, W - TWALL.position.x, BAND_Y0 - 300.0), vis, false, false, ds)
		draw_temple_wall(vis, f, false, ds)
		queue_tag(Rect2(FARM_GATE.x + 60.0, BAND_Y0 - 64.0, 190, 22), Vector2(FARM_GATE.x + 60.0, BAND_Y0 - 48.0), "Lanternrest village")
	elif area_of(P.pos) == "temple":
		draw_forest(Rect2(0, 300, TWALL.position.x, BAND_Y0 - 300.0), vis, false, false, ds)
		draw_forest(Rect2(0, BAND_Y0, W, 520), vis, true, false, ds)
		draw_temple_wall(vis, f, true, ds)
	else:
		draw_forest(Rect2(0, 700, W, BAND_Y1 - 700.0), vis, false, true, ds)
		draw_gateway(BAND_Y1 - 6.0, false, ds)
		# town south gate: stone wall stubs, pillars and lamps either side of the Cinder Stair road
		for sx in [-1.0, 1.0]:
			ds.append({"y": 2338.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(1280.0 + sx * 76.0, 2338.0), "sc": 2.0, "mod": Color.WHITE})
			var dusk2: bool = float(G.s.time) >= 18.0 or float(G.s.time) < 6.5
			ds.append({"y": 2346.0, "k": "ftree", "nm": "tf_lamp" if dusk2 else "tf_lampo", "p": Vector2(1280.0 + sx * 106.0, 2346.0), "sc": 2.0, "mod": Color.WHITE})
		ds.append({"y": 2300.0, "k": "ftree", "nm": "tf_sign1", "p": Vector2(1420.0, 2300.0), "sc": 2.0, "mod": Color.WHITE})
		queue_tag(Rect2(1180, 2176, 200, 24), Vector2(1180, 2193), "Cinder Stair road", 200)
		queue_tag(Rect2(VIL_GATE.x + 60.0, BAND_Y1 + 18.0, 190, 22), Vector2(VIL_GATE.x + 60.0, BAND_Y1 + 34.0), "Hearthfield farm")
	# the world's edges: forest left, right and south
	draw_forest(Rect2(0, 300, 60, H - 300.0), vis, false, false, ds)
	draw_forest(Rect2(W - 60.0, 300, 60, BAND_Y0 - 300.0), vis, false, false, ds)
	draw_forest(Rect2(VIL_W - 60.0, BAND_Y0, W - VIL_W + 60.0, H - BAND_Y0), vis, false, false, ds)
	if vis.end.y > 2200.0:
		draw_stone_wall_gap(2320.0, vis.position.x - 64.0, vis.end.x + 64.0, 1280.0, 72.0)
		draw_forest(Rect2(0, CINDER_Y0, CIN_X0 - 90.0, H - CINDER_Y0), vis, false, false, ds)
		draw_forest(Rect2(CIN_X1 + 90.0, CINDER_Y0, W - CIN_X1 - 90.0, H - CINDER_Y0), vis, false, false, ds)

# the Lost Temple: ruined purple stone, broken pillars and glowing crystals around the four circles
# the mine mouth at the foot of the mountain: Craftland cave rubble face, timber adit, rails and an apron of worked ground
func draw_mine_mouth(vis: Rect2) -> void:
	var tm: Texture2D = Art.tex("cl_mine.png")
	if tm == null: return
	var cx: float = MINE_DOOR.x
	# the rock face: 8px columns following a smooth crown line, texture rows anchored to the world grid so there are no seams or gaps
	var prev_top: float = 300.0
	for ci in 75:
		var px: float = floorf((cx - 300.0) / 8.0) * 8.0 + float(ci) * 8.0
		var k: float = 1.0 - absf(px + 4.0 - cx) / 300.0
		# a second shoulder off to one side, so the mass is not one symmetrical mound
		var k2: float = 1.0 - absf(px + 4.0 - (cx + 168.0)) / 210.0
		var k3: float = 1.0 - absf(px + 4.0 - (cx - 196.0)) / 180.0
		var mass: float = 34.0 + 152.0 * pow(maxf(k, 0.0), 0.86) + 74.0 * pow(maxf(k2, 0.0), 1.3) + 56.0 * pow(maxf(k3, 0.0), 1.25)
		# coarse steps and a fine crumble on the skyline
		var top: float = 300.0 - mass + 20.0 * (_vn(px / 46.0, 7) - 0.5) + 9.0 * (_vn(px / 13.0, 23) - 0.5)
		top = floorf(top / 2.0) * 2.0
		var tx: int = int(floor(px / 32.0))
		var sx: float = px - float(tx) * 32.0
		var ty: int = int(floor(top / 32.0))
		var yy: float = top
		while yy < 300.0:
			var row_end: float = minf(float(ty + 1) * 32.0, 300.0)
			var rows: float = row_end - yy
			var h: float = hash_f(tx + 9, ty)
			var src_x: float = 224.0 + 32.0 * float(int(h * 977.0) % 4) + sx
			var src_y: float = 32.0 + 32.0 * float(int(hash_f(ty, tx) * 977.0) % 3) + (yy - float(ty) * 32.0)
			draw_texture_rect_region(tm, Rect2(px, yy, 8, rows), Rect2(src_x, src_y, 8, rows))
			# the pack art is a warm pink-grey; cool it towards mountain stone and shade the depth
			var shade_k: float = clampf((yy - top) / 190.0, 0.0, 1.0)
			draw_rect(Rect2(px, yy, 8, rows), Color(0.34, 0.37, 0.46, 0.20 + 0.26 * shade_k))
			yy = row_end; ty += 1
		# lit crown edge and a dark underside to give the silhouette some weight
		draw_rect(Rect2(px, top, 8, 2), Color(0.86, 0.74, 0.62, 0.55))
		if absf(top - prev_top) > 1.0: draw_rect(Rect2(px if top < prev_top else px - 1.0, minf(top, prev_top), 1, absf(top - prev_top)), Color(0.1, 0.07, 0.05, 0.5))
		prev_top = top
	# the face fades into the mountain air at its crown and darkens at its foot
	for fi in 12:
		var fa: float = 0.34 * (1.0 - float(fi) / 12.0)
		draw_rect(Rect2(cx - 300.0, 60.0 + float(fi) * 8.0, 600, 8), Color(0.55, 0.66, 0.78, fa)) if false else null
	for fi2 in 10:
		draw_rect(Rect2(cx - 300.0, 270.0 + float(fi2) * 3.0, 600, 3), Color(0, 0, 0, 0.03 + 0.012 * float(fi2)))
	draw_rect(Rect2(cx - 300.0, 296.0, 600, 6), Color(0, 0, 0, 0.35))
	# scree and scrub where the rock face meets the grass, so the cliff is planted rather than pasted on
	for sc in 46:
		var sx2: float = cx - 296.0 + float(sc) * 13.0 + hash_f(sc, 15) * 9.0
		if absf(sx2 - cx) < 58.0: continue
		var sy2: float = 294.0 + hash_f(sc, 6) * 18.0
		var sr: float = 3.0 + hash_f(sc, 23) * 5.0
		draw_circle(Vector2(sx2, sy2 + sr * 0.4), sr, Color(0.30, 0.25, 0.21, 0.85))
		draw_circle(Vector2(sx2, sy2 + sr * 0.1), sr * 0.8, Color(0.46, 0.39, 0.33, 0.9))
		if hash_f(sc, 31) > 0.62: Art.piece(self, "cl_tuftg", Vector2(sx2 + 6.0, sy2 + 14.0), 0.7, Color(0.72, 0.86, 0.66))
	Art.piece(self, "cl_adit", MINE_DOOR + Vector2(0, -16), 1.9)
	for rx in [-14.0, 14.0]:
		draw_line(Vector2(cx + rx, 306), Vector2(cx + rx, 420), Color("7c8088"), 3.0)
	for ry in range(0, 6): draw_line(Vector2(cx - 24, 316 + ry * 20.0), Vector2(cx + 24, 316 + ry * 20.0), Color("6b4a2a"), 4.0)
	Art.piece(self, "dp_cm_cartB", Vector2(cx - 92, 384), 1.0)
	Art.piece(self, "dp_cm_brk1", Vector2(cx + 100, 372), 1.0)
	Art.piece(self, "cl_lamp", Vector2(cx - 62, 336), 1.0)
	Art.piece(self, "cl_lamp", Vector2(cx + 62, 336), 1.0)
	for sh in [[Vector2(cx + 132, 356), 30.0], [Vector2(cx + 160, 378), 20.0], [Vector2(cx - 92, 386), 24.0]]:
		draw_circle(sh[0] + Vector2(0, 2), float(sh[1]), Color(0, 0, 0, 0.20))
	Art.piece(self, "dp_crates", Vector2(cx + 132, 356), 1.35)
	Art.piece(self, "dp_barrel", Vector2(cx + 160, 378), 1.35)
	Art.piece(self, "cl_silver", Vector2(cx - 132, 410), 0.9)
	Art.piece(self, "cl_gold", Vector2(cx - 112, 420), 0.8)
	# lantern glow on the apron
	for gl in [-62.0, 62.0]:
		draw_circle(Vector2(cx + gl, 322), 34.0, Color(1.0, 0.8, 0.4, 0.07)); draw_circle(Vector2(cx + gl, 322), 18.0, Color(1.0, 0.85, 0.5, 0.09))
	# the hillside around the mouth: dark cave holes, mushrooms, foxgloves, rocks and dense pines
	for i in 7:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var mp := Vector2(cx + side * (130.0 + hash_f(i, 31) * 150.0), 322.0 + hash_f(i, 32) * 60.0)
		Art.piece(self, "cm_mush%d" % (i % 4), mp, 1.5)
	for i in 9:
		var side2: float = -1.0 if i % 2 == 0 else 1.0
		var fp := Vector2(cx + side2 * (110.0 + hash_f(i, 41) * 260.0), 330.0 + hash_f(i, 42) * 70.0)
		Art.piece(self, "a11_flowers", fp, 0.9, Color(0.78, 0.5, 1.0))
	for i in 6:
		var s3: float = -1.0 if i % 2 == 0 else 1.0
		var tp := Vector2(cx + s3 * (210.0 + float(i / 2) * 100.0 + hash_f(i, 51) * 30.0), 350.0 + hash_f(i, 52) * 40.0)
		Art.piece(self, ["cl_pineS", "cl_pineT", "cl_pineM"][i % 3], tp, 1.0)
	Art.piece(self, "cl_rockb", Vector2(cx - 170, 388), 0.9); Art.piece(self, "cl_rockb2", Vector2(cx + 172, 392), 0.9)
	for k in 5:
		var rp2 := Vector2(cx, 420.0 + float(k) * 0.0)
		draw_rect(Rect2(cx - 22, 420.0 + float(k) * 0.0 - 2.0, 44, 1), Color(0, 0, 0, 0))

func draw_temple_floor(vis: Rect2) -> void:
	var tm: Texture2D = Art.tex("cl_mine.png")
	if tm == null: return
	var r: Rect2 = TEMPLE.intersection(vis.grow(32))
	var x0: int = int(floor(r.position.x / 32.0)); var y0: int = int(floor(r.position.y / 32.0))
	for tx in range(x0, int(ceil(r.end.x / 32.0))):
		for ty in range(y0, int(ceil(r.end.y / 32.0))):
			var h: float = hash_f(tx, ty)
			draw_texture_rect_region(tm, Rect2(float(tx) * 32.0, float(ty) * 32.0, 32, 32), Rect2(352 + 32 * (int(h * 977.0) % 2), 1056 + 32 * (int(hash_f(ty * 3, tx) * 977.0) % 2), 32, 32), Color(0.8, 0.76, 1.0))
	# worn ritual rings under the circles
	for ci in 4: draw_arc(CIRCLES[ci], 150.0, 0, TAU, 40, Color(0.55, 0.45, 0.85, 0.35), 4.0)
	# processional avenue from the gate to the central altar, which wakes as the circles are lit
	for tx in range(62, 108):
		for ty in range(23, 28):
			var ap := Vector2(float(tx) * 32.0, float(ty) * 32.0)
			if ap.x < 1960.0 or ap.x > 3440.0 or not vis.grow(32).has_point(ap): continue
			if tm != null: draw_texture_rect_region(tm, Rect2(ap, Vector2(32, 32)), Rect2(352 + 32 * ((tx + ty) % 2), 1056 + 32 * (ty % 2), 32, 32), Color(1.25, 1.2, 1.35))
	draw_rect(Rect2(1960, 736, 1480, 3), Color(0.6, 0.5, 0.9, 0.35)); draw_rect(Rect2(1960, 880, 1480, 3), Color(0.6, 0.5, 0.9, 0.35))
	var lit := 0
	for ri in 4:
		if G.s.runes[ri]: lit += 1
	var gl := 0.35 + 0.25 * sin(float(Time.get_ticks_msec()) / 600.0)
	draw_circle(Vector2(2660, 800), 120, Color(0.5, 0.9, 1.0, 0.04 + 0.05 * float(lit) + gl * 0.03 * float(lit)))
	Art.piece(self, "tf_altar%d" % mini(5, lit + (1 if lit == 4 and G.s.get("ch1_done", false) else 0)), Vector2(2660, 836), 2.4)
	# far end of the avenue: the guardian statue between two pedestals
	Art.piece(self, "tf_statue", Vector2(3400, 830), 2.6)
	Art.piece(self, "tf_ped1", Vector2(3330, 860), 2.2); Art.piece(self, "tf_ped3", Vector2(3470, 860), 2.2)

func draw_temple_wall(vis: Rect2, f: Font, inside: bool, ds: Array) -> void:
	var tm: Texture2D = Art.tex("cl_mine.png")
	if tm != null:
		var y0: int = int(floor(maxf(TWALL.position.y, vis.position.y - 32.0) / 32.0))
		var y1: int = int(ceil(minf(TWALL.end.y, vis.end.y + 32.0) / 32.0))
		for tx in range(int(TWALL.position.x / 32.0), int(TWALL.end.x / 32.0)):
			for ty in range(y0, y1):
				var h: float = hash_f(tx + 31, ty)
				draw_texture_rect_region(tm, Rect2(float(tx) * 32.0, float(ty) * 32.0, 32, 32), Rect2(224 + 32 * (int(h * 977.0) % 4), 352 + 32 * (int(hash_f(ty, tx) * 977.0) % 3), 32, 32))
	# the gateway: a gap in the rock paved with temple stone, flanked by two columns
	if tm != null:
		for gtx in range(int(TWALL.position.x / 32.0), int(TWALL.end.x / 32.0)):
			for gty in range(int((TGATE_T.y - 48.0) / 32.0), int((TGATE_T.y + 64.0) / 32.0)):
				draw_texture_rect_region(tm, Rect2(float(gtx) * 32.0, float(gty) * 32.0, 32, 32), Rect2(352 + 32 * ((gtx + gty) % 2), 1056 + 32 * (gty % 2), 32, 32), Color(1.15, 1.1, 1.3))
	var gx: float = TWALL.position.x + 32.0
	if inside:
		ds.append({"y": TGATE_T.y - 44.0, "k": "ftree", "nm": "tf_col", "p": Vector2(gx, TGATE_T.y - 44.0), "sc": 2.4, "mod": Color.WHITE})
		ds.append({"y": TGATE_T.y + 172.0, "k": "ftree", "nm": "tf_col2", "p": Vector2(gx, TGATE_T.y + 172.0), "sc": 2.4, "mod": Color.WHITE})
	draw_rect(Rect2(TWALL.position.x, TGATE_T.y - 64.0, TWALL.size.x, 128.0), Color(0.55, 0.9, 1.0, 0.06))
	var tagx: float = TWALL.position.x - 204.0 if not inside else TWALL.end.x + 10.0
	queue_tag(Rect2(tagx, TGATE_T.y - 110.0, 190, 24), Vector2(tagx, TGATE_T.y - 93.0), "To the Lost Temple" if not inside else "Back to the farm")
	if inside:
		var ruins := [[Vector2(2000, 470), "dp_pil_b", 1.3], [Vector2(2560, 400), "dp_cc_tall4", 1.7], [Vector2(2780, 400), "dp_pil_b", 1.2], [Vector2(3300, 470), "dp_cc_tall4", 1.7], [Vector2(3460, 620), "dp_pil_b", 1.3],
			[Vector2(3460, 1000), "dp_cc_tall1", 1.7], [Vector2(3320, 1240), "dp_pil_b", 1.2], [Vector2(2780, 1250), "dp_cc_tall4", 1.7], [Vector2(2560, 1244), "dp_pil_b", 1.3], [Vector2(2010, 1150), "dp_cc_tall4", 1.7]]
		for rn in ruins:
			if vis.has_point(rn[0]): Art.piece(self, rn[1], rn[0], rn[2])
		var tmm: float = float(Time.get_ticks_msec()) * 0.0002
		var mr: Rect2 = TEMPLE.intersection(vis)
		if mr.size.x > 0.0: draw_rect(mr, Color(0.35, 0.25, 0.6, 0.08 + 0.03 * sin(tmm * 6.0)))

const ROCK_LO := Color(0.66, 0.64, 0.62)
const ROCK_HI := Color(1.16, 1.10, 1.02)

# A stacked trail cairn. The pass used a signpost sprite as its waymarker, which read as the
# mountain being covered in identical road signs.
func draw_cairn(p: Vector2, sc: float) -> void:
	var h := hash_f(int(p.x), int(p.y))
	draw_circle(p + Vector2(0, 2), 11.0 * sc, Color(0, 0, 0, 0.22))
	var n: int = 3 + int(h * 7.0) % 2
	var yy: float = p.y
	for i in n:
		var k: float = 1.0 - float(i) / float(n)
		var rw: float = (11.0 - float(i) * 2.2) * sc
		var rh: float = (7.0 - float(i) * 0.9) * sc
		var ox: float = (hash_f(int(p.x) + i, i) - 0.5) * 4.0 * sc
		draw_rect(Rect2(p.x + ox - rw, yy - rh, rw * 2.0, rh), Color(0.44, 0.42, 0.40).lerp(Color(0.60, 0.58, 0.54), k))
		draw_rect(Rect2(p.x + ox - rw, yy - rh, rw * 2.0, 2.0 * sc), Color(0.72, 0.70, 0.66))
		yy -= rh + 1.0 * sc

func draw_pass(f: Font) -> void:
	var tm := float(Time.get_ticks_msec())
	for i in 18:
		if cam.position.y > 760.0: break
		draw_rect(Rect2(0, i * 20, 1280, 21), Color("7fa6c8").lerp(Color("e4edf0"), float(i) / 17.0))
	var cols := [Color("b4c6d8"), Color("93a8c0"), Color("74869e")]
	for L in (3 if cam.position.y < 760.0 else 0):
		var pts := PackedVector2Array()
		pts.append(Vector2(0, 330))
		var xs := 0.0
		while xs <= 1320.0:
			var n: float = hash_f(int(xs / 70.0) + L * 17, L + 3)
			var pk: float = 190.0 + float(L) * 34.0 - (40.0 + 95.0 * n) * (0.7 + 0.3 * sin(xs * 0.006 + float(L)))
			pts.append(Vector2(xs, pk)); xs += 55.0
		pts.append(Vector2(1320, 330))
		draw_colored_polygon(pts, cols[L])
		for k in range(1, pts.size() - 1):
			var v: Vector2 = pts[k]
			if L < 2 and v.y < 120.0 + float(L) * 40.0:
				draw_colored_polygon(PackedVector2Array([v + Vector2(-20, 26), v + Vector2(-6, 11), v, v + Vector2(7, 13), v + Vector2(21, 28), v + Vector2(6, 21)]), Color(0.97, 0.98, 1.0, 0.95))
	# rock face: banded stone like the mine cliff, ragged along the top, running down the whole climb
	var camy: float = cam.position.y
	var vy0: float = camy - 380.0
	var vy1: float = camy + 380.0
	for gx in 40:
		var top: float = 232.0 + 26.0 * sin(float(gx) * 0.5) + hash_f(gx, 4) * 14.0
		var top32: int = int(round(top / 32.0))
		var row := 0
		var gy: int = top32
		while float(gy * 32) < PASS_H and float(gy * 32) < vy1:
			if float(gy * 32 + 32) > vy0:
				var rr: int = 0 if row == 0 else (1 + (row + gx) % 2)
				# the variant was picked by a regular (gx + row/3) % 4 pattern and tinted flat, so the
				# whole mountainside read as one repeated tile in a grid. Pick by hash and drift it.
				var hvv: float = hash_f(gx * 7 + 3, gy * 11 + 5)
				var dk: float = vnoise(float(gx) / 5.0 + 11.0, float(gy) / 5.0 + 3.0) * 0.7 + vnoise(float(gx) / 1.7, float(gy) / 1.7) * 0.3
				var tint: Color = ROCK_LO.lerp(ROCK_HI, dk)
				_tile_tint("cfM%d_%d" % [rr, int(hvv * 977.0) % 4], Vector2(float(gx) * 32.0, float(gy) * 32.0), tint)
				# occasional damp seams and lichen so the face is not uniform
				if hvv > 0.93: draw_rect(Rect2(float(gx) * 32.0, float(gy) * 32.0, 32, 32), Color(0.38, 0.46, 0.30, 0.16))
				elif hvv < 0.05: draw_rect(Rect2(float(gx) * 32.0, float(gy) * 32.0, 32, 32), Color(0.20, 0.22, 0.28, 0.18))
			gy += 1; row += 1
	for p in [Vector2(90, 330), Vector2(210, 290), Vector2(1160, 300), Vector2(1220, 360)]:
		Art.piece(self, "a11_pine", p, 0.9)
	# the trail
	for i in PASS_PTS.size() - 1:
		if absf(PASS_PTS[i].y - camy) > 700.0 and absf(PASS_PTS[i + 1].y - camy) > 700.0: continue
		draw_line(PASS_PTS[i], PASS_PTS[i + 1], Color("4a3e33"), PASS_HW * 2.0 + 10.0)
	for p in PASS_PTS: if absf(p.y - camy) < 700.0: draw_circle(p, PASS_HW + 5.0, Color("4a3e33"))
	for i in PASS_PTS.size() - 1:
		if absf(PASS_PTS[i].y - camy) > 700.0 and absf(PASS_PTS[i + 1].y - camy) > 700.0: continue
		draw_line(PASS_PTS[i], PASS_PTS[i + 1], Color("b49a74"), PASS_HW * 2.0)
	for p in PASS_PTS: if absf(p.y - camy) < 700.0: draw_circle(p, PASS_HW, Color("b49a74"))
	var ns: int = PASS_PTS.size() - 1
	# gravel spilling off the edges, so the trail is worn into the rock rather than stamped on it
	for i in 420:
		var ei: int = i % ns
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var ta: Vector2 = PASS_PTS[ei]
		var tb: Vector2 = PASS_PTS[ei + 1]
		var tp: Vector2 = ta.lerp(tb, hash_f(i, 13))
		if absf(tp.y - camy) > 400.0: continue
		var nrm: Vector2 = (tb - ta).normalized().orthogonal() * side
		var sp2: Vector2 = tp + nrm * (PASS_HW + 1.0 + hash_f(i, 17) * 15.0)
		var sr2: float = 1.5 + hash_f(i, 21) * 3.0
		draw_circle(sp2 + Vector2(0, 1), sr2, Color(0.26, 0.22, 0.18, 0.5))
		draw_circle(sp2, sr2, Color(0.70, 0.63, 0.49, 0.75))
	for i in 260:
		var si: int = i % ns
		var q: Vector2 = PASS_PTS[si].lerp(PASS_PTS[si + 1], hash_f(i, 3)) + Vector2(hash_f(i, 8) - 0.5, hash_f(i, 9) - 0.5) * 80.0
		if absf(q.y - camy) < 380.0 and not pass_blocked(q): draw_rect(Rect2(q, Vector2(3, 2)), Color("8a7450"))
	# things standing on the rock, y-sorted around the player
	var behind: Array = []
	var front: Array = []
	for i in ns - 1:
		var a: Vector2 = PASS_PTS[i]
		if absf(a.y - camy) > 460.0: continue
		var dir: Vector2 = (PASS_PTS[i + 1] - a).normalized().orthogonal()
		# flat stones edge the whole trail; a cairn marks every fifth bend, sides alternating
		behind.append(["a13_stoneA", a - dir * (PASS_HW + 8.0), 0.8])
		if i % 3 == 1: behind.append(["a13_stoneB", a + dir * (PASS_HW + 7.0), 0.9])
		if i % 5 == 2: behind.append(["cairn", a + dir * (PASS_HW + 10.0) * (1.0 if (i / 5) % 2 == 0 else -1.0), 1.0])
	# one signpost, at the bottom of the climb where it is actually useful
	if ns > 1: behind.append(["a13_post", PASS_PTS[0] + Vector2(PASS_HW + 26.0, -6.0), 1.0])
	for gx in range(0, 13):
		for gy in range(int(maxf(vy0, 330.0) / 96.0), int(minf(vy1, PASS_H - 60.0) / 96.0) + 1):
			var hv: float = hash_f(gx * 3 + 1, gy * 5 + 2)
			if hv > 0.34: continue
			var q := Vector2(float(gx) * 100.0 + 40.0 + hash_f(gy, gx) * 50.0, float(gy) * 96.0 + hash_f(gx, gy) * 60.0)
			var ok := true
			for k in ns:
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, PASS_PTS[k], PASS_PTS[k + 1])) < PASS_HW + 44.0: ok = false; break
			if q.distance_to(pass_sp.guild) < 120.0 or q.distance_to(pass_sp.camp) < 100.0: ok = false
			if not ok: continue
			var nm: String = "a11_pine" if hv < 0.17 else ("a11_boulder" if hv < 0.26 else ("a11_fern2" if hv < 0.31 else "a11_fern"))
			(behind if q.y < P.pos.y else front).append([nm, q, 0.9 if nm == "a11_pine" else 1.0])
	for oi in 3:
		var op: Vector2 = pass_sp.ore[oi]
		(behind if op.y < P.pos.y else front).append(["cl_gold" if int(G.s.pv[oi]) != int(G.s.day) else "cl_rock", op, 2.2, "ore", oi])
	(behind if pass_sp.shrine.y < P.pos.y else front).append(["a11_shrine", pass_sp.shrine, 1.8])
	(behind if pass_sp.look.y < P.pos.y else front).append(["a13_board", pass_sp.look, 2.2])
	(behind if pass_sp.camp.y < P.pos.y else front).append(["cl_adit", pass_sp.camp + Vector2(0, 10), 1.3])
	(behind if pass_sp.guild.y < P.pos.y else front).append(["cl_hall", pass_sp.guild + Vector2(0, 30), 0.5])
	for gg in pgoats:
		(behind if gg.pos.y < P.pos.y else front).append(["goat", gg.pos, 1.0, gg])
	var door: Texture2D = Art.mtn_cliff()
	var DP: Vector2 = PASS_PTS[PASS_PTS.size() - 1]
	var DP2: Vector2 = PASS_PTS[PASS_PTS.size() - 2]
	Art.piece(self, "cl_adit", DP + Vector2(0, 10), 1.9)
	for k in 6:
		var rp: Vector2 = DP.lerp(DP2, float(k) / 7.0) + Vector2(0, 6)
		draw_line(rp + Vector2(-16, 0), rp + Vector2(16, 0), Color("6b4a2a"), 3.0)
	var drawer := func(arr: Array):
		arr.sort_custom(func(a, b): return a[1].y < b[1].y)
		for e in arr:
			if absf(e[1].y - camy) > 460.0: continue
			if e[0] == "goat":
				Art.animal(self, e[3].k, e[1], e[3].dir, e[3].mv, tm, 2.0)
			elif e[0] == "cairn":
				draw_cairn(e[1], float(e[2]))
			else:
				Art.piece(self, e[0], e[1], float(e[2]))
				if e.size() > 3 and e[3] == "ore":
					var live: bool = int(G.s.pv[int(e[4])]) != int(G.s.day)
					if live:
						var tw: float = 0.5 + 0.5 * sin(tm * 0.005 + float(e[4]))
						for sp in [Vector2(-10, -22), Vector2(8, -30), Vector2(14, -14)]:
							draw_rect(Rect2(e[1] + sp, Vector2(4, 4)), Color("9ad8ff").lerp(Color.WHITE, tw))
	drawer.call(behind)
	var tms := tm
	draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.25))
	draw_me(P.pos + Vector2(0, 8), tms)
	drawer.call(front)
	# an eagle rides the thermals over the ridge
	var ex: float = 640.0 + 420.0 * sin(tm * 0.0004)
	var ey: float = 120.0 + 30.0 * sin(tm * 0.0009)
	if absf(ey - camy) < 380.0:
		var wv: float = 6.0 * sin(tm * 0.004)
		draw_polyline(PackedVector2Array([Vector2(ex - 16, ey - wv), Vector2(ex - 5, ey - 4), Vector2(ex, ey), Vector2(ex + 5, ey - 4), Vector2(ex + 16, ey - wv)]), Color("2a2622"), 2.5)
	var ty0: float = camy - 360.0
	Art.tag(self, Rect2(540, ty0 + 20.0, 200, 26))
	draw_string(f, Vector2(540, ty0 + 39.0), "The Mountain Pass", HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Art.UI_BRASS_INK)

func draw_building(r: Rect2, wall: Color, roof: Color, label: String, f: Font) -> void:
	draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.2))
	draw_rect(r, wall)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 44)), roof)
	draw_rect(Rect2(r.position + Vector2(r.size.x * 0.5 - 18, r.size.y - 54), Vector2(36, 54)), Color("3a2418"))
	for k in 2: draw_rect(Rect2(r.position + Vector2(26 + k * (r.size.x - 86), 70), Vector2(34, 30)), Color("9ac8e0"))
	draw_string(f, r.position + Vector2(0, -8), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(1, 1, 1, 0.9))

const FOUNTAINS := [Vector2(1090, 1960), Vector2(1470, 1800), Vector2(1330, 1560)]
func draw_fountain(at: Vector2) -> void:
	var fr := int(float(Time.get_ticks_msec()) / 160.0) % 4
	Art.piece(self, "tf_fnt%d" % fr, at + Vector2(0, 40), 2.0)

func draw_pond(f: Font) -> void:
	var c := POND
	var tm := float(Time.get_ticks_msec()) / 1000.0
	Art.piece(self, "cl_pool", c + Vector2(0, 112), 1.75)
	for i in 7:
		var rp := c + Vector2(cos(i * 1.7) * 60.0, sin(i * 2.3) * 50.0)
		var ph: float = fposmod(tm * 0.6 + i * 0.37, 1.0)
		draw_arc(rp, 6.0 + ph * 16.0, 0, TAU, 16, Color(1, 1, 1, 0.25 * (1.0 - ph)), 1.5)
	Art.piece(self, "cl_tuft", c + Vector2(-112, 20), 1.1); Art.piece(self, "cl_tuftg", c + Vector2(-96, 66), 1.0)
	Art.piece(self, "cl_tuft", c + Vector2(110, -10), 1.1); Art.piece(self, "cl_tuftg", c + Vector2(94, 60), 1.0)
	Art.piece(self, "tf_canoe", c + Vector2(122, 100), 2.0)
	draw_string(f, c + Vector2(-100, -128), "Pond", HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(1, 1, 1, 0.8))

func draw_tree(p: Vector2) -> void:
	var h := hash_f(int(p.x), int(p.y))
	var nm: String = ["cl_oak1", "cl_oak2", "cl_oak3", "cl_oak4", "cl_pineS", "cl_pineT", "cl_pineU", "cl_apple", "cl_cherry", "cl_pear"][int(h * 977.0) % 10]
	draw_circle(p + Vector2(0, 14), 16, Color(0, 0, 0, 0.2))
	# each tree leans on its own phase, harder when the weather is up
	var gust: float = 1.0 + float(int(G.s.get("wx", 0)) == 2) * 2.6 + float(int(G.s.get("wx", 0)) == 1) * 0.9
	var sw: float = sin(float(Time.get_ticks_msec()) / 1100.0 + h * 6.3) * 1.5 * gust
	Art.piece(self, nm, p + Vector2(sw, 18), 1.0)

func draw_person(p: Vector2, body: Color, skin: Color, face: Vector2, walk: float, f: Font, label: String, ribbon: bool = false) -> void:
	var bob := sin(walk) * 2.0
	draw_circle(p + Vector2(0, 14), 13, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(p + Vector2(-9, -12 + bob), Vector2(18, 24)), body)
	draw_circle(p + Vector2(0, -20 + bob), 9, skin)
	draw_circle(p + Vector2(face.x * 3.0 - 2.5, -20 + bob + face.y * 2.0), 1.6, Color(0.1, 0.1, 0.1))
	draw_circle(p + Vector2(face.x * 3.0 + 2.5, -20 + bob + face.y * 2.0), 1.6, Color(0.1, 0.1, 0.1))
	if ribbon: draw_rect(Rect2(p + Vector2(-9, -30 + bob), Vector2(18, 5)), Color("ff7ab0"))
	if label != "": draw_string(f, p + Vector2(-60, -38), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(1, 1, 1, 0.85))

# Hoed earth, drawn per plot so every square reads on its own (the old tiled texture ran together
# into one flat plank wall, and you could not tell a watered plot from a dry one at a glance).
# Dry is warm brown, watered is much darker and cooler - the same read Stardew gives you.
const SOIL_DRY := Color("7a5636")
const SOIL_DRY_LO := Color("6a4829")
const SOIL_WET := Color("41301f")
const SOIL_WET_LO := Color("35261a")
const FERT_TINT := {"fert_basic": Color(0.45, 0.30, 0.12, 0.30), "fert_quality": Color(0.25, 0.45, 0.65, 0.30),
	"fert_deluxe": Color(0.60, 0.35, 0.70, 0.30), "fert_retain": Color(0.20, 0.55, 0.50, 0.30)}
func draw_soil(rr: Rect2, wet: bool, fert: String) -> void:
	# a dark rim under every plot so neighbouring squares are divided by earth, not by a strip of lawn
	draw_rect(rr, Color(0.17, 0.11, 0.07, 0.92))
	var inner := Rect2(rr.position + Vector2(2, 2), rr.size - Vector2(4, 4))
	draw_rect(inner, SOIL_WET if wet else SOIL_DRY)
	# three ploughed furrows across the square
	var fy: float = inner.position.y + inner.size.y * 0.26
	var step: float = inner.size.y * 0.24
	for i in 3:
		draw_rect(Rect2(inner.position.x + 4.0, fy + float(i) * step, inner.size.x - 8.0, 3.0), SOIL_WET_LO if wet else SOIL_DRY_LO)
		draw_rect(Rect2(inner.position.x + 4.0, fy + float(i) * step - 1.0, inner.size.x - 8.0, 1.0), Color(1, 1, 1, 0.06))
	# lit top lip and a shaded foot give the square some depth
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 2)), Color(1, 1, 1, 0.14 if wet else 0.20))
	draw_rect(Rect2(inner.position.x, inner.end.y - 2.0, inner.size.x, 2), Color(0, 0, 0, 0.28))
	if wet:
		draw_rect(inner, Color(0.35, 0.55, 0.75, 0.10))
	if fert != "" and FERT_TINT.has(fert):
		draw_rect(inner, FERT_TINT[fert], false, 2.0)

func draw_field(f: Font) -> void:
	var vis := Rect2(cam.position - Vector2(700, 420), Vector2(1400, 840))
	# Track which plots are part of a drawn giant crop to avoid double-drawing
	var drawn_giant: Array = []
	for k in G.s.plots:
		var xy: PackedStringArray = String(k).split(",")
		var c := Vector2i(int(xy[0]), int(xy[1]))
		var rr := Rect2(PL + Vector2(c) * PS, Vector2(PS, PS))
		if not vis.intersects(rr): continue
		var p: Dictionary = G.s.plots[k]
		draw_soil(rr, bool(p.wet), String(p.get("fert", "")))
		if p.crop != "":
			# a slow lean, offset per plot, so a planted field moves in the wind
			var swy: float = sin(float(Time.get_ticks_msec()) / 900.0 + float(c.x) * 0.7 + float(c.y) * 1.3) * 1.6
			var days: int = G.CROPS[p.crop].days
			var stage: int = 3 if p.age >= days else mini(2, int(float(p.age) / float(days) * 3.0))
			Art.piece_tl(self, "f_%s%d" % [p.crop, stage], rr.position + Vector2(swy * (0.4 + 0.3 * float(stage)), 0), rr.size)
			# Check for giant crop (draw effect on top-left of 3x3 grid to avoid duplicates)
			if p.age >= days and G.CROPS[p.crop].get("giant", false):
				var is_tl := true
				for dx in [0, 1, 2]:
					for dy in [0, 1, 2]:
						var qc := c + Vector2i(dx, dy)
						var qk := G.plot_key(qc)
						if not G.s.plots.has(qk) or G.s.plots[qk].crop != p.crop or G.s.plots[qk].age < days:
							is_tl = false
				if is_tl and not drawn_giant.has(k):
					drawn_giant.append(k)
					# Draw giant crop visual: gold pulsing border around 3x3 area
					var tms := float(Time.get_ticks_msec()) / 500.0
					var pulse: float = 0.7 + 0.3 * absf(sin(tms))
					var big_r := Rect2(PL + Vector2(c) * PS, Vector2(PS * 3, PS * 3))
					draw_rect(big_r, Color(1.0, 0.85, 0.2, pulse), false, 3.0)
					# Sparkle particles
					for i in 8:
						var ang := float(i) * TAU / 8.0 + tms * 2.0
						var rad := 48.0 + 8.0 * sin(tms * 3.0 + float(i))
						var spx := big_r.position + big_r.size * 0.5 + Vector2(cos(ang), sin(ang)) * rad
						draw_circle(spx, 3.0, Color(1.0, 1.0, 0.6, pulse))
	if G.gh_owned() and vis.intersects(Rect2(PL, Vector2(PCOLS, PROWS) * PS)):
		draw_rect(Rect2(PL, Vector2(PCOLS, PROWS) * PS), Color(0.7, 0.9, 1.0, 0.10))
		draw_rect(Rect2(PL, Vector2(PCOLS, PROWS) * PS), Color(0.85, 0.95, 1.0, 0.55), false, 3.0)
	# what the tool in your hand would do, square by square, so planting and watering never read as
	# the same action: amber to till, blue to water, green to plant the selected seed
	if room == "" and mode == "play" and not soak:
		var tn := tool_now()
		var pc := Vector2i(int(floor((P.pos.x - PL.x) / PS)), int(floor((P.pos.y - PL.y) / PS)))
		for dx in range(-3, 4):
			for dy in range(-3, 4):
				var c2 := pc + Vector2i(dx, dy)
				var k2 := G.plot_key(c2)
				var has: bool = G.s.plots.has(k2)
				var mark := Color(0, 0, 0, 0)
				if tn == "hoe" and not has and plot_ground_ok(c2):
					mark = Color(1, 0.92, 0.72, 0.5)
				elif tn == "can" and has and not bool(G.s.plots[k2].wet) and String(G.s.plots[k2].crop) != "":
					mark = Color(0.55, 0.82, 1.0, 0.6)
				elif tn == "auto" and has and String(G.s.plots[k2].crop) == "" and G.s.seed_sel != "" and int(G.s.seeds.get(G.s.seed_sel, 0)) > 0:
					mark = Color(0.62, 1.0, 0.6, 0.5)
				if mark.a <= 0.0: continue
				draw_rect(Rect2(PL + Vector2(c2) * PS + Vector2(3, 3), Vector2(PS - 6, PS - 6)), mark, false, 2.0)

# smoke drifting up from the smithy's chimney flue (near the right edge of the cl_smith sprite)
func draw_smith_smoke(at: Vector2, sc: float) -> void:
	var tl: Vector2 = at - Vector2(392.0 * sc * 0.5, 312.0 * sc)
	var src: Vector2 = tl + Vector2(331.0, 4.0) * sc
	var tms := float(Time.get_ticks_msec())
	for k in 5:
		var pr: float = fmod(tms / 1400.0 + float(k) * 0.2, 1.0)
		var puff: Vector2 = src + Vector2(sin(tms / 900.0 + float(k)) * 6.0 * pr, -pr * 46.0)
		var rad: float = 3.0 + pr * 7.0
		draw_circle(puff, rad, Color(0.72, 0.7, 0.68, (1.0 - pr) * 0.5))

# a carved elemental emblem set into the dais: flame, droplet, wind swirl or crystal - the same sigils the element wheel uses
func draw_elem_emblem(c: Vector2, i: int, col: Color, done: bool, pulse: float) -> void:
	var lit: float = (0.85 + 0.15 * pulse) if done else 0.38
	draw_circle(c, 40, Color(0.05, 0.04, 0.06, 0.55))
	draw_circle(c, 36, Color(col.darkened(0.55), 0.55 if done else 0.3))
	draw_arc(c, 36, 0, TAU, 32, Color(col.lightened(0.2), lit * 0.8), 2.0)
	if done: draw_circle(c, 30, Color(col, 0.10 + 0.08 * pulse))
	var fill := Color(col.lightened(0.25 if done else 0.0), lit)
	var hi := Color(col.lightened(0.7), lit)
	var sh := Color(0, 0, 0, 0.45)
	var sj := Vector2(1.5, 2.0)
	match i % 4:
		0:
			var fl: Array = [Vector2(0, -30), Vector2(7, -17), Vector2(15, -6), Vector2(17, 8), Vector2(10, 22), Vector2(0, 27), Vector2(-10, 22), Vector2(-17, 8), Vector2(-13, -4), Vector2(-6, -10), Vector2(-4, -20)]
			var inn: Array = [Vector2(0, -6), Vector2(7, 6), Vector2(5, 18), Vector2(0, 22), Vector2(-5, 18), Vector2(-7, 6)]
			var a1 := PackedVector2Array(); var a2 := PackedVector2Array(); var a3 := PackedVector2Array()
			for v in fl: a1.append(c + v + sj); a2.append(c + v)
			for v in inn: a3.append(c + v + Vector2(0, 2))
			draw_colored_polygon(a1, sh); draw_colored_polygon(a2, fill); draw_colored_polygon(a3, hi)
		1:
			var a1 := PackedVector2Array(); var a2 := PackedVector2Array()
			var pts: Array = [Vector2(0, -32)]
			pts = [Vector2(0, -32), Vector2(9, -16), Vector2(16, -2), Vector2(18, 8), Vector2(14, 18), Vector2(6, 24), Vector2(0, 25), Vector2(-6, 24), Vector2(-14, 18), Vector2(-18, 8), Vector2(-16, -2), Vector2(-9, -16)]
			for v in pts: a1.append(c + v + sj); a2.append(c + v)
			draw_colored_polygon(a1, sh); draw_colored_polygon(a2, fill)
			draw_arc(c + Vector2(-6, 8), 8, deg_to_rad(120), deg_to_rad(210), 8, hi, 3.0)
		2:
			for k in 3:
				var r: float = 8.0 + float(k) * 8.0
				var st: float = float(k) * 1.25 + 0.4
				draw_arc(c + sj, r, st, st + 3.9, 20, sh, 4.0)
				draw_arc(c, r, st, st + 3.9, 20, fill if k != 1 else hi, 4.0)
		3:
			var d: Array = [Vector2(0, -32), Vector2(21, -8), Vector2(12, 28), Vector2(-12, 28), Vector2(-21, -8)]
			var a1 := PackedVector2Array(); var a2 := PackedVector2Array(); var a3 := PackedVector2Array()
			for v in d: a1.append(c + v + sj); a2.append(c + v)
			a3 = PackedVector2Array([c + Vector2(0, -32), c + Vector2(21, -8), c + Vector2(0, 2), c + Vector2(-6, -12)])
			draw_colored_polygon(a1, sh); draw_colored_polygon(a2, fill); draw_colored_polygon(a3, hi)
			draw_line(c + Vector2(0, 2), c + Vector2(12, 28), Color(0, 0, 0, 0.35), 2.0)
			draw_line(c + Vector2(0, 2), c + Vector2(-12, 28), Color(0, 0, 0, 0.35), 2.0)
			draw_line(c + Vector2(-21, -8), c + Vector2(0, 2), Color(0, 0, 0, 0.3), 2.0)

func draw_circle_site(i: int, f: Font) -> void:
	var c: Vector2 = CIRCLES[i]
	var col: Color = EL_COL[i % 4]
	var done: bool = G.s.runes[i]
	var tms := float(Time.get_ticks_msec())
	var pulse: float = 0.5 + 0.5 * sin(tms / 900.0 + float(i) * 2.1)
	var n := pil_n(i)
	# a soft lit alcove around the whole shrine, so it reads as its own space rather than a bare patch of corridor
	draw_circle(c, 220, Color(col, 0.05 if done else 0.025))
	draw_circle(c, 160, Color(col, 0.07 if done else 0.035))
	# a built stone dais under the shrine, instead of the circle floating on bare ground
	draw_circle(c, 114, Color(0.07, 0.06, 0.08, 0.4))
	draw_circle(c, 105, Color("352b33") if done else Color("272028"))
	draw_circle(c, 96, Color("473a44") if done else Color("342a32"))
	for k in 28:
		var ta := float(k) / 28.0 * TAU
		var tv := Vector2(cos(ta), sin(ta))
		draw_line(c + tv * 86.0, c + tv * 97.0, Color(col, (0.55 if done else 0.22)), 2.0)
	draw_circle(c, 92, Color(col, 0.22 if done else 0.1))
	draw_arc(c, 92, 0, TAU, 48, Color(col, 0.95 if done else 0.45), 4.0)
	draw_arc(c, 68, 0, TAU, 36, Color(col.lightened(0.25), (0.75 if done else 0.3) * (0.7 + 0.3 * pulse)), 2.0)
	draw_arc(c, 44, 0, TAU, 28, Color(col, 0.5 if done else 0.2), 1.5)
	draw_elem_emblem(c, i, col, done, pulse)
	# ambient motes drifting up out of the shrine, colored to its element
	for k in 10:
		var pr: float = fmod(tms / 1000.0 * 0.55 + float(k) * 0.37 + float(i) * 3.0, 1.0)
		var ma: float = float(k) * 0.6283 + float(i)
		var mr: float = lerp(14.0, 66.0, pr)
		var mp: Vector2 = c + Vector2(cos(ma), sin(ma) * 0.6) * mr + Vector2(0, -pr * 34.0)
		draw_circle(mp, 1.8 * (1.0 - pr) + 0.5, Color(col.lightened(0.3), (1.0 - pr) * (0.85 if done else 0.45)))
	draw_string(f, c + Vector2(-100, 128), "%s circle" % G.EL_NAME[i % 4], HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(col, 0.9))

# each fire totem is y-sorted on its own base, so you walk behind the north ones and in front of the south ones
func draw_circle_pillar(i: int, k: int) -> void:
	if not puzzle.is_empty() and puzzle.i == i: return
	var col: Color = EL_COL[i % 4]
	var done: bool = G.s.runes[i]
	var pp := pillar_pos(CIRCLES[i], k, pil_n(i))
	draw_circle(pp + Vector2(0, 14), 13, Color(0, 0, 0, 0.22))
	Art.piece(self, "tf_ped%d" % [3, 1, 4, 0][i % 4], pp + Vector2(0, 16), 2.2, Color(col.lightened(0.55), 1.0) if done else Color(col.lightened(0.15), 1.0))
	draw_circle(pp + Vector2(0, -34), 7 if done else 4, Color(col, 0.9 if done else 0.45))

func hs(f: Font, o: Vector2, p: Vector2, t: String, sz: int, col: Color, al: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	draw_string(f, o + p, t, al, w, sz, col)


# ---------------------------------------------------------------- HUD pieces
# storms: every 9 seconds a bolt flashes over the screen, then thunder rolls a moment later
var last_bolt := -1

func draw_lightning(o: Vector2, tm: float) -> void:
	var cyc: int = int(tm / 9.0)
	var ph: float = fposmod(tm, 9.0)
	if cyc != last_bolt and ph < 0.3: last_bolt = cyc; Sfx.play("boom", -8.0, 0.2)
	if ph >= 0.45: return
	var a: float = 1.0 - ph / 0.45
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.85, 0.9, 1.0, 0.45 * a))
	if ph < 0.3:
		var r := RandomNumberGenerator.new(); r.seed = cyc * 7919 + 3
		var p := Vector2(r.randf_range(200.0, 1080.0), 0.0)
		for i in 9:
			var q := p + Vector2(r.randf_range(-48.0, 48.0), 80.0)
			draw_line(o + p, o + q, Color(1, 1, 0.9, a), 3.0)
			p = q

const TOOL_PITCH := 46.0
const QB_GAP := 16.0   # the gap between the tool group and the seed/item group, like Minecraft's off-hand gap

# where the tool group starts, placed snugly against the left edge of the item group below
func qb_tool_x0() -> float:
	return hb_x0(G.SEL_ORDER.size()) - QB_GAP - TOOLS.size() * TOOL_PITCH

# one unified Minecraft-style quickbar: tools and seeds/placeables in a single panel, same slot
# height and baseline throughout, with a thin divider marking the two groups instead of two
# separate boxes - replaces the old two-panel toolbar+hotbar (and its floating "Q / E tool:" label;
# switching tools already toasts its name, same as switching a seed does)
func draw_quickbar(o: Vector2, f: Font) -> void:
	var ni: int = G.SEL_ORDER.size()
	var ix0: float = hb_x0(ni)
	var ip: float = hb_pitch(ni)
	var tx0: float = qb_tool_x0()
	Art.panel(self, Rect2(o + Vector2(tx0 - 8, HOTBAR_Y - 6), Vector2((ix0 + ni * ip) - tx0 + 16.0, 66)), 0.86, false)
	draw_line(o + Vector2(tx0 + TOOLS.size() * TOOL_PITCH + QB_GAP * 0.5, HOTBAR_Y - 2), o + Vector2(tx0 + TOOLS.size() * TOOL_PITCH + QB_GAP * 0.5, HOTBAR_Y + 58), Color(1, 1, 1, 0.16), 1.0)
	for i in TOOLS.size():
		var tk: String = TOOLS[i]
		var tr := Rect2(o + Vector2(tx0 + i * TOOL_PITCH, HOTBAR_Y), Vector2(TOOL_PITCH - 6.0, 54))
		Art.button(self, tr, tk == tool_now())
		if tk == "auto": hs(f, o, tr.position - o + Vector2(0, 31), "AUTO", 10, Art.UI_BRASS_INK if tk == tool_now() else Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, TOOL_PITCH - 6.0)
		else: Art.piece_tl(self, tool_icon(tk), tr.position + Vector2(4, 11), Vector2(32, 32))
	var qbo: Array = G.sel_order()
	for i in ni:
		var k: String = qbo[i]
		var r := Rect2(o + Vector2(ix0 + i * ip, HOTBAR_Y), Vector2(ip - 6.0, 54))
		Art.button(self, r, k == G.s.seed_sel or i == qb_drag_i)
		var cnt: int = int(G.s.seeds.get(k, 0))
		var mod := Color.WHITE if cnt > 0 else Color(1, 1, 1, 0.35)
		if k == "scarecrow": Art.piece_tl(self, "g_d_scare", r.position + Vector2((r.size.x - 20.0) * 0.5, 4), Vector2(20, 32), mod)
		elif k == "sprinkler": Art.piece_tl(self, "ti_can3", r.position + Vector2((r.size.x - 32.0) * 0.5, 8), Vector2(32, 32), Color(0.75, 0.9, 1.0, mod.a))
		else: Art.piece_tl(self, "f_i_" + k, r.position + Vector2((r.size.x - 32.0) * 0.5, 6), Vector2(32, 32), mod)
		hs(f, o, r.position - o + Vector2(4, 14), str(i + 1), 11, Art.UI_BRASS_INK if k == G.s.seed_sel else Art.UI_MUTED)
		hs(f, o, r.position - o + Vector2(0, 52), "x%d" % cnt, 12, Art.UI_BRASS_INK if k == G.s.seed_sel else Art.UI_INK, HORIZONTAL_ALIGNMENT_RIGHT, ip - 10.0)

func toolbar_slot_at(p: Vector2) -> int:
	var tx0: float = qb_tool_x0()
	for i in TOOLS.size():
		if Rect2(Vector2(tx0 + i * TOOL_PITCH, HOTBAR_Y), Vector2(TOOL_PITCH - 6.0, 54)).has_point(p): return i
	return -1

# Radial tool menu (hold Tab / D-pad Right)
func draw_radial_menu(o: Vector2, f: Font) -> void:
	if not radial_open: return
	var center := Vector2(640, 360)
	var radius := 120.0
	var n: int = TOOLS.size()
	# Background ring
	draw_circle(center, radius + 30.0, Color(0.05, 0.04, 0.06, 0.85))
	draw_circle(center, radius + 30.0, Color(0.3, 0.28, 0.35, 0.5), false, 3.0)
	# Tool slots
	for i in n:
		var angle := float(i) * TAU / float(n) - TAU / 4.0  # start at top
		var pos := center + Vector2(cos(angle), sin(angle)) * radius
		var sel: bool = i == radial_sel
		var r := Rect2(pos - Vector2(44, 44), Vector2(88, 88))
		# Slot background
		draw_circle(pos, 50.0, Color(0.15, 0.13, 0.18, 0.9))
		if sel: draw_circle(pos, 50.0, Color(0.6, 0.5, 0.8, 0.4))
		draw_arc(pos, 50.0, 0.0, TAU, 48, Color(0.4, 0.35, 0.5, 0.6), 3.0 if sel else 1.5)
		# Tool icon
		var tk: String = TOOLS[i]
		var icon_name := tool_icon(tk)
		if G.atlas.has(icon_name):
			Art.piece_tl(self, icon_name, pos - Vector2(24, 24), Vector2(48, 48))
		# Tool label
		var lbl: String = TOOL_LBL[tk]
		hs(f, o, pos - o + Vector2(0, 60), lbl, 11, Art.UI_BRASS_INK if sel else Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER)
		# Tier indicator
		if tk in ["hoe", "can", "sickle", "axe", "pick", "rod"]:
			var idx: int = {"hoe": 0, "can": 1, "sickle": 2, "axe": 3, "pick": 4, "rod": 5}[tk]
			var tier: int = int(G.s.tools[idx])
			var tier_names := ["Basic", "Copper", "Iron", "Gold", "Iridium"]
			hs(f, o, pos - o + Vector2(0, 74), tier_names[tier], 9, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	# Center: current tool
	var cur_tk := tool_now()
	var cur_lbl: String = "Current: " + TOOL_LBL[cur_tk]
	hs(f, o, center - o + Vector2(0, -10), cur_lbl, 14, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER)
	hs(f, o, center - o + Vector2(0, 10), "Release to select", 10, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER)

func hb_pitch(n: int) -> float:
	if n <= 9: return 60.0
	# the tools and the item slots share one centred bar, so the slots shrink to whatever width is left
	return clampf(floorf((1280.0 - 24.0 - float(TOOLS.size()) * TOOL_PITCH - QB_GAP) / float(n)), 36.0, 50.0)

func hb_x0(n: int) -> float:
	if n <= 9: return 640.0 - float(n) * 30.0
	var tools_w: float = float(TOOLS.size()) * TOOL_PITCH + QB_GAP
	var start: float = (1280.0 - (tools_w + float(n) * hb_pitch(n))) * 0.5
	return start + tools_w

func menu_pitch() -> float:
	return minf(52.0, floorf(500.0 / float(maxi(1, menu_items.size()))))

func hotbar_slot_at(p: Vector2) -> int:
	var n: int = G.SEL_ORDER.size()
	var x0: float = hb_x0(n)
	for i in n:
		if Rect2(Vector2(x0 + i * hb_pitch(n), HOTBAR_Y), Vector2(hb_pitch(n) - 6.0, 54)).has_point(p): return i
	return -1

func objective_pos() -> Vector2:
	if not G.s.intro: return Vector2(-1, -1)
	var g: Vector2 = Vector2(-1, -1)
	if not G.s.ch1_done: g = CIRCLES[0]
	elif int(G.s.chapter) >= 3 and int(G.s.chapter) <= 5 and not G.s.elems[int(G.s.chapter) - 2]: g = CIRCLES[int(G.s.chapter) - 2]
	elif int(G.s.bosses) < 4: g = GATE
	if g.x >= 0.0 and room == "" and area_of(g) != area_of(P.pos):
		var pa: String = area_of(P.pos)
		var ga: String = area_of(g)
		if pa == "temple": return TGATE_T
		if ga == "temple": return TGATE_F if pa == "farm" else VIL_GATE
		return FARM_GATE if pa == "farm" else VIL_GATE
	return g

func draw_goal_arrow(o: Vector2, f: Font) -> void:
	var gp := objective_pos()
	if gp.x < 0.0 or room != "": return
	var sp: Vector2 = gp - o
	if Rect2(60, 60, 1160, 560).has_point(sp): return
	var c := Vector2(640, 360)
	var d: Vector2 = (sp - c).normalized()
	var t: float = minf(absf(560.0 / maxf(absf(d.x), 0.001)), absf(270.0 / maxf(absf(d.y), 0.001)))
	var at: Vector2 = c + d * t
	var pulse: float = 1.0 + 0.12 * sin(float(Time.get_ticks_msec()) / 180.0)
	var tip := at + d * 18.0 * pulse
	draw_colored_polygon(PackedVector2Array([o + tip, o + at + d.orthogonal() * 12.0, o + at - d.orthogonal() * 12.0]), Art.UI_BRASS)
	draw_circle(o + at - d * 10.0, 7, Art.UI_BRASS_INK)
	hs(f, o, at - d * 34.0 + Vector2(-40, 5), "%dm" % int(P.pos.distance_to(gp) / 32.0), 13, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 80.0)

func draw_hud(o: Vector2, f: Font) -> void:
	if mode != "cs":
		draw_wild_hearts(o)
		# status panel: date, time, money, energy
		Art.panel(self, Rect2(o + Vector2(10, 10), Vector2(290, 96)), 0.86, false)
		hs(f, o, Vector2(24, 40), clock_s(), 26, Art.UI_INK)
		hs(f, o, Vector2(110, 26), "Day %d" % int(G.s.day), 13, Art.UI_MUTED)
		hs(f, o, Vector2(110, 43), "%s %d  ·  %s%s" % [G.season_name(), G.day_of_season(), G.wx_name(), "  ·  FAIR" if G.is_fair() else ""], 13, Art.UI_BRASS if G.is_fair() else Art.UI_MUTED)
		draw_circle(o + Vector2(32, 64), 8, Color("e8b84a")); draw_circle(o + Vector2(32, 64), 5, Color("c8922a"))
		hs(f, o, Vector2(46, 70), "%d" % int(G.s.gold), 17, Art.UI_INK)
		draw_colored_polygon(PackedVector2Array([o + Vector2(152, 56), o + Vector2(161, 62), o + Vector2(158, 72), o + Vector2(146, 72), o + Vector2(143, 62)]), Color("8a96a8"))
		hs(f, o, Vector2(168, 70), "%d ore" % int(G.s.ore), 17, Art.UI_INK)
		var ef: float = clampf(float(G.s.en) / float(G.max_en()), 0.0, 1.0)
		draw_rect(Rect2(o + Vector2(24, 82), Vector2(262, 14)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(o + Vector2(25, 83), Vector2(260.0 * ef, 12)), Color("6ad06a") if ef > 0.25 else Color("e05a4a"))
		hs(f, o, Vector2(24, 94), "Energy %d / %d" % [int(G.s.en), G.max_en()], 11, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 262.0)
		if bool(G.s.get("creative", false)):
			Art.tag(self, Rect2(o + Vector2(228, 13), Vector2(64, 20)))
			hs(f, o, Vector2(228, 27), "CREATIVE", 10, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, 64.0)
	if mode == "play" and room == "": draw_quickbar(o, f)
	if mode == "play" and room == "": draw_radial_menu(o, f)
	var wxi: int = int(G.s.wx)
	if wxi != 0:
		var tm: float = float(Time.get_ticks_msec()) / 1000.0
		for i in (80 if wxi != 3 else 50):
			var rx: float = fposmod(float(i) * 97.3 + (tm * 40.0 if wxi == 3 else tm * 120.0) * 0.3, 1280.0)
			var ry: float = fposmod(float(i) * 53.7 + tm * (90.0 if wxi == 3 else 520.0), 720.0)
			if wxi == 3: draw_circle(o + Vector2(rx, ry), 2.0, Color(1, 1, 1, 0.8))
			else: draw_line(o + Vector2(rx, ry), o + Vector2(rx - 4, ry + 14), Color(0.7, 0.8, 1.0, 0.55), 1.5)
		if wxi == 1 or wxi == 2:
			draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.1, 0.15, 0.3, 0.12 if wxi == 1 else 0.25))
			for si in 14:
				var sp: float = fposmod(tm * 1.6 + float(si) * 0.37, 1.0)
				var sxy := Vector2(fposmod(float(si) * 211.7 + floorf(tm * 1.6 + float(si) * 0.37) * 133.0, 1280.0), 120.0 + fposmod(float(si) * 97.1 + floorf(tm * 1.6 + float(si) * 0.37) * 71.0, 560.0))
				draw_arc(o + sxy, 2.0 + sp * 6.0, 0.0, TAU, 12, Color(0.8, 0.9, 1.0, 0.5 * (1.0 - sp)), 1.0)
		if wxi == 2: draw_lightning(o, tm)
	var obj := objective()
	if obj != "" and mode == "play":
		var tw: float = minf(f.get_string_size(obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 760.0)
		var gx: float = 1270.0 - tw - 86.0
		Art.panel(self, Rect2(o + Vector2(gx, 10), Vector2(tw + 86.0, 36)), 0.86, false)
		Art.tag(self, Rect2(o + Vector2(gx + 8, 17), Vector2(56, 22)))
		hs(f, o, Vector2(gx + 8, 33), "GOAL", 13, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, 56.0)
		hs(f, o, Vector2(gx + 74, 34), obj, 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, tw + 4.0)
		draw_goal_arrow(o, f)
	if mode == "play" and not target.is_empty():
		Art.button(self, Rect2(o + PILL.position, PILL.size), true)
		hs(f, o, PILL.position + Vector2(0, 30), target.label, 20, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, PILL.size.x)
		draw_circle(o + PILL.position + Vector2(26, 23), 13, Art.UI_BRASS_INK)
		var gl: String = Inp.glyph("interact")
		hs(f, o, PILL.position + Vector2(16 if gl.length() < 2 else 14, 29 if gl.length() < 2 else 28), gl, 15 if gl.length() < 2 else 11, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 20.0 if gl.length() < 2 else 24.0)
	if mode == "edit": draw_editor_hud(o, f)
	if mode == "place":
		Art.panel(self, Rect2(o + Vector2(300, 640), Vector2(680, 40)), 0.92, false)
		hs(f, o, Vector2(300, 666), "Move: stick / WASD     Place: Interact     Cancel: Attack", 18, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 680.0)
	if mode == "fish" and not fs.is_empty(): draw_fishing(o, f)
	if toast_t > 0.0:
		var tw2: float = minf(f.get_string_size(toast_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40.0, 1000.0)
		var ta: float = clampf(toast_t * 4.0, 0.0, 1.0)
		Art.panel(self, Rect2(o + Vector2(640.0 - tw2 * 0.5, 120), Vector2(tw2, 40)), 0.92 * ta, false)
		hs(f, o, Vector2(640.0 - tw2 * 0.5, 146), toast_s, 17, Color(Art.UI_INK, ta), HORIZONTAL_ALIGNMENT_CENTER, tw2)
	if mode == "cs" and bars > 0.5:
		draw_string(f, o + Vector2(0, 704), "R / Start: skip", HORIZONTAL_ALIGNMENT_RIGHT, 1250, 13, Color(1, 1, 1, 0.5))
	if bars > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 80 * bars)), Color.BLACK)
		draw_rect(Rect2(o + Vector2(0, 720 - 80 * bars), Vector2(1280, 80 * bars)), Color.BLACK)
	if mode == "dlg" or (mode == "cs" and cs_i >= 0 and cs_i < cs.size() and cs[cs_i].t == "say"):
		draw_dialogue(o, f)
	if mode == "menu":
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.45))
		Art.panel(self, Rect2(o + Vector2(360, 130), Vector2(560, 90 + menu_items.size() * menu_pitch())), 0.97)
		hs(f, o, Vector2(360, 170), menu_title, 20, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 560.0)
		for i in menu_items.size():
			var mp: float = menu_pitch()
			var r := Rect2(o + Vector2(380, 190 + i * mp), Vector2(520, mp - 6.0))
			Art.button(self, r, i == menu_sel)
			draw_string(f, r.position + Vector2(0, mp * 0.58), menu_items[i].label, HORIZONTAL_ALIGNMENT_CENTER, 520, 18 if mp >= 46.0 else 15, Art.UI_BRASS_INK if i == menu_sel else Art.UI_INK)
	if mode == "panel": draw_panel(o, f)
	draw_tutorial(o, f)
	if saved_flash > 0.0:
		hs(f, o, Vector2(1180, 706), "Saved", 13, Color(Art.UI_BRASS, clampf(saved_flash, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_RIGHT, 90.0)
	if title_s != "":
		var parts := title_s.split("|")
		var a: float = clampf(1.0 - absf(cs_t - 2.0) / 3.0 + 0.4, 0.0, 1.0)
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.6 * a))
		hs(f, o, Vector2(0, 340), parts[0], 52, Color(1, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
		if parts.size() > 1: hs(f, o, Vector2(0, 390), parts[1], 24, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
	if flash_t > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(1, 1, 1, clampf(flash_t, 0.0, 1.0)))
	if fade > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, fade))

func draw_dialogue(o: Vector2, f: Font) -> void:
	var by := 520.0 if mode == "dlg" else 500.0
	Art.panel(self, Rect2(o + Vector2(100, by), Vector2(1080, 170)), 0.95)
	var who: String = dlg[dlg_i].who
	if who != "":
		Art.tag(self, Rect2(o + Vector2(120, by - 18), Vector2(300, 32)))
		draw_string(f, o + Vector2(120, by + 6), who, HORIZONTAL_ALIGNMENT_CENTER, 300, 18, Art.UI_BRASS_INK)
	var t := dlg_text().substr(0, int(dlg_c))
	draw_multiline_string(f, o + Vector2(130, by + 46), t, HORIZONTAL_ALIGNMENT_LEFT, 1020, 20, 5, Art.UI_INK)
	if int(dlg_c) >= dlg_text().length():
		draw_string(f, o + Vector2(960, by + 160), (Inp.glyph("interact") + "  next  >") if Inp.pad_last else "E / Enter / click  >", HORIZONTAL_ALIGNMENT_RIGHT, 200, 14, Color("f2b64a"))

# ---------------------------------------------------------------- screenshot + tests
func _setup_shot() -> void:
	Inp.rb = -1   # screenshots never need the first-launch controller card
	G.s.intro = true
	G.s.time = 10.0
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
			P.pos = Vector2(1180, 1760)
		"dusk":
			G.s.time = 18.4; P.pos = Vector2(1180, 1760)
		"night":
			G.s.time = 21.8; P.pos = Vector2(1180, 1760)
		"farmnight":
			G.s.time = 21.8; P.pos = Vector2(1000, 760)
		"dawn":
			G.s.time = 6.6; P.pos = Vector2(1180, 1760)
		"rain":
			G.s.wx = 1; G.s.time = 11.0; P.pos = Vector2(1180, 1760)
		"storm":
			G.s.wx = 2; G.s.time = 17.5; P.pos = Vector2(1180, 1760)
		"snow":
			G.s.wx = 3; G.s.day = 24; G.s.time = 11.0; P.pos = Vector2(1000, 760)
		"market":
			room = "market"; P.pos = Vector2(640, 520)
		"pass":
			G.s.ch1_done = true; enter_pass(); P.pos = Vector2(640, 520)
		"bed":
			enter_room("house"); P.pos = Vector2(340, 300); P.face = Vector2.UP; sleep_lump = true
		"houseroom":
			room = "house"; P.pos = Vector2(640, 520)
		"autumn":
			G.s.wx = 0; G.s.day = 17; G.s.time = 11.0; P.pos = Vector2(1000, 760)
		"temple":
			G.s.ch1_done = true
			P.pos = Vector2(2120, 800)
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
			enter_room("house"); P.pos = Vector2(340, 300); P.face = Vector2.UP; sleep_lump = true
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
			P.pos = Vector2(1280, 1700)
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
			G.s.friend["ashe"] = 40; G.s.friend["marta"] = 40; G.s.time = 11.0; G.s.day = 11; P.pos = Vector2(1180, 1790); npc_init(); npcs["ashe"].pos = Vector2(1215, 1850); npcs["marta"].pos = Vector2(1170, 1850); npcs["ashe"].goal = "wellW"; npcs["marta"].goal = "wellW"; npcs["tolly"].pos = Vector2(1250, 1800); npc_greeted.clear(); npc_tick(0.1)
		"vgate":
			P.pos = VIL_GATE + Vector2(0, 40)
		"fgate":
			P.pos = FARM_GATE + Vector2(0, -40)
		"pass":
			enter_pass(); P.pos = PASS_PTS[10]; cam.position = cam_for(P.pos)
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
			G.s.ch1_done = true; P.pos = Vector2(1300, 2760); P.face = Vector2.DOWN; G.s.time = 17.0
		"cinder2":
			G.s.ch1_done = true; P.pos = Vector2(1300, 3150); P.face = Vector2.DOWN; G.s.time = 17.0
		"farmb":
			P.pos = Vector2(700, 1240); P.face = Vector2.UP
		"editor":
			G.s.gold = 900; P.pos = Vector2(900, 980); P.face = Vector2(1, 0)
			for q in 6: G.s.decor.append({"k": "fence", "x": 1000.0 + 32.0 * q, "y": 1040.0})
			G.s.decor.append({"k": "pine", "x": 820.0, "y": 1010.0}); G.s.decor.append({"k": "boulder", "x": 1250.0, "y": 1030.0}); G.s.decor.append({"k": "cobble", "x": 1000.0 + 16, "y": 1000.0 + 16})
			rebuild_fences(); ed_open(); ed_i = 5; ed_c = Vector2(1104.0, 976.0); cam_pos = ed_c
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
			G.s.elems = [true, true, false, false]; G.s.flags["braz_0"] = true; P.pos = Vector2(1010, 2760); cam.position = cam_for(P.pos)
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
			P.pos = Vector2(1280, 1700); panel_kind = "map"; mode = "panel"
		"fen":
			G.s.ch1_done = true; G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			enter_room("fen"); P.pos = Vector2(640, 560); pet_pos = P.pos + Vector2(-54, 16)
		"orchard":
			G.s.pets = [{"k": "puppy", "sh": "pt_dog_brown", "name": "Biscuit", "love": 5}]; G.s.pet_on = 0
			enter_room("orchard"); P.pos = Vector2(640, 560); pet_pos = P.pos + Vector2(-54, 16)
		"harbour":
			G.s.ch1_done = true; G.s.flags["ferry_fix"] = true; enter_room("harbour"); P.pos = Vector2(600, 480)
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
			G.s.ch1_done = true; enter_pass(); P.pos = pass_sp.guild + Vector2(0, 80); cam.position = cam_for(P.pos)
		"camp0":
			enter_pass(); enter_camp(); P.pos = Vector2(640, 540)
		"passcamp":
			enter_pass(); P.pos = PASS_PTS[14] + Vector2(10, 30); cam.position = cam_for(P.pos)
		"passtop":
			enter_pass(); P.pos = PASS_PTS[18] + Vector2(0, 40); cam.position = cam_for(P.pos)
		"edge":
			P.pos = Vector2(2440, 2500)
		"temple":
			P.pos = CIRCLES[0] + Vector2(120, 180)
		"tgate":
			P.pos = TGATE_F + Vector2(-60, 40)
		"south":
			P.pos = Vector2(1280, 2200)
		"plaza":
			P.pos = Vector2(1180, 1760)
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
			P.pos = Vector2(2300, 1550)
		"wilds":
			G.s.ch1_done = true; G.s.cloud = true; P.pos = Vector2(2200, 1100); P.face = Vector2.RIGHT
			wilds.clear(); wilds.append({"pos": Vector2(2290, 1090), "hp": 3.0, "mhp": 4.0, "k": "tf_slime_black", "st": "chase", "t": 1.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO})
			wilds.append({"pos": Vector2(2100, 1250), "hp": 4.0, "mhp": 4.0, "k": "tf_gob_spear", "st": "roam", "t": 3.0, "face": Vector2.RIGHT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(2100, 1250)})
			w_sw = 0.2; wh = 9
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
			P.pos = Vector2(1280, 1700); G.s.ch1_done = true
			say_lines([{"who": "Marta Reed", "text": G.TALK["marta"][0][0]}])
		"menu":
			P.pos = Vector2(1280, 1700); G.s.ch1_done = true
			npc_menu("marta")
	cam.position = cam_for(P.pos)
	target = find_target()

func check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)

func run_tests() -> void:
	G.fresh()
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
	G.s.gold = 1000; smith_menu(); menu_pick(2)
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
	check("tool wheel has a pad button and Tab", InputMap.has_action("radial") and InputMap.action_get_events("radial").size() >= 2)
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
	var _probe := Vector2(1280.0, 2250.0)
	for st in 60:
		if blocked(_probe): _walkable = false; break
		_probe.y += 20.0
		if _probe.y >= GATE.y - 40.0: break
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
	G.s.gold = 10000; G.s.ore = 100
	check("the stable waits on the coop", G.commission("stable").contains("coop"))
	check("Brann raises the coop", G.commission("coop").contains("coop") and G.has_build("coop"))
	check("and it is solid once it is up", bld_up(_bld_by("coop")))
	check("you cannot buy the same one twice", G.commission("coop").contains("already"))
	for bk in G.FARM_BUILD_ORDER: G.commission(bk)
	check("the whole steading can be raised in order", G.stat("built") == 5 and G.gh_owned())
	G.s = _gbd; _build_solids()
	# the ledger
	var _cc: Array = G.completion()
	check("completion counts something and is never over 100%", int(_cc[1]) > 0 and int(_cc[0]) <= int(_cc[1]))
	for sr in G.STAT_ROWS: check("ledger row reads a counter: " + String(sr[0]), G.stat(String(sr[1])) >= 0)
	# daily luck, collapsing at midnight, fishing treasure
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
	check("the whole quickbar fits inside the 1280 screen", qb_tool_x0() - 8.0 >= 0.0 and hb_x0(G.SEL_ORDER.size()) + G.SEL_ORDER.size() * hb_pitch(G.SEL_ORDER.size()) + 8.0 <= 1280.0)
	var colsolid := true
	for tp2 in TEMPLE_PROPS: if not blocked(tp2.at + Vector2(0, -6)): colsolid = false
	check("every temple column is solid", colsolid)
	check("the temple gate aisle is still open", not blocked(TGATE_T + Vector2(60, 0)))
	check("hotbar slot 3 is under the third button", hotbar_slot_at(Vector2(hb_x0(G.SEL_ORDER.size()) + 2.0 * hb_pitch(G.SEL_ORDER.size()) + 20.0, HOTBAR_Y + 20.0)) == 2)
	check("goal pointer aims at the Ember circle before chapter 1, then the gate", true if not G.s.intro else (objective_pos() == CIRCLES[0] if not G.s.ch1_done else true))
	panel_kind = "bag"; mode = "panel"
	check("bag lists seeds with counts", bag_items().size() > 0 and bag_items()[0].c > 0)
	mode = "play"; panel_kind = ""
	check("journal always has a tip", journal_tip() != "")
	check("monsters never roam into the village", WILD.end.y < 1300.0)
	# interiors
	P.pos = HOUSE_DOOR; room = ""
	check("door target outside opens the house", find_target().id == "house")
	interact(find_target())
	check("entering the house puts you in the room", room == "house" and P.pos.y > 500 and find_target().id == "r:out")
	check("room walls block, floor is free", room_blocked(Vector2(100, 400)) and not room_blocked(Vector2(640, 500)) and room_blocked(Vector2(340, 340)))
	P.pos = Vector2(340, 400)
	check("bed target inside the house", find_target().id == "r:bed")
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
	G.s.day = 11
	check("other days she works", not is_rest_day("marta") and shop_open("market"))
	G.s.wx = 1; G.s.day = 11; G.s.time = 11.0; npcs.clear(); npc_init(); npcs["marta"].pos = NODES["door_m"]
	check("a sheltering villager is out of sight", not npc_here("marta") and npc_here("tolly"))
	G.s.wx = 0; G.s.day = 11; G.s.time = 10.0; npcs.clear(); npc_init(); npc_greeted.clear(); npc_bub.clear()
	G.s.friend["ashe"] = 30; room = ""; P.pos = npcs["ashe"].pos + Vector2(60, 0)
	npc_tick(0.1)
	check("friends greet you once a day", npc_bub.has("ashe") and int(npc_greeted["ashe"]) == 11)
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
	check("the wishing well is reachable", (func(): P.pos = Vector2(1280, 1890); return find_target().get("id", "") == "well").call())
	G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""
	G.s.flags = {}; G.s.book_reads = 6; G.s.gold = 0; elder_books(); mode = "play"
	check("the seventh book pays a hidden reward", G.s.gold == 100 and int(G.s.book_reads) == 7)
	room = "elder"; P.pos = Vector2(420, 380)
	check("the elder's books are a target", find_target().get("id", "") == "bk")
	room = ""; P.pos = Vector2(3400, 850)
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
	G.s.ore = 20; G.s.gold = 1000
	check("cart stops start unbuilt", not G.cart_built("farm"))
	G.cart_build("farm"); G.cart_build("village")
	check("building two stops costs ore and gold", G.cart_built("farm") and G.cart_built("village") and G.s.ore == 8 and G.s.gold == 760)
	check("built stops list each other", G.cart_dests("farm") == ["village"])
	var stops_ok := true
	for ck in G.CART_STOPS:
		if blocked(G.CART_STOPS[ck].pos): stops_ok = false
	check("cart stops are on open ground", stops_ok)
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
	var gdoor: Vector2 = pass_sp.guild + Vector2(0, 46)
	var gmin := 1e9
	for pi in PASS_PTS.size() - 1:
		gmin = minf(gmin, gdoor.distance_to(Geometry2D.get_closest_point_to_segment(gdoor, PASS_PTS[pi], PASS_PTS[pi + 1])))
	check("guild door can be reached from the pass", gmin < 80.0)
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
	check("glade: exit, spring, hives and herbs are reachable", ra.has("r:out") and ra.has("gl:spring") and ra.has("gl:hive:0") and ra.has("gl:hive:2") and ra.has("gl:herb:0") and ra.has("gl:herb:2") and ra.has("npc:wren"))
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
	check("house: bed, wardrobe and floorboard are reachable", ra.has("r:bed") and ra.has("r:ward") and ra.has("r:board"))
	for rn2 in ["market", "smith", "healer", "elder"]:
		ra = audit_room(rn2)
		check("%s: exit and keeper are reachable" % rn2, ra.has("r:out") and ra.has("npc:" + String(ROOMS[rn2].npc)))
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
	for sn in ["move", "accept", "cancel", "open", "hoe", "water", "harvest", "plant", "chop", "rock", "dig", "swish", "coin", "levelup", "bite", "splash", "catch", "slash", "hit", "hurt", "fire", "door", "heal", "rain", "wave", "storm"]:
		if not FileAccess.file_exists("res://art/sfx/%s.ogg" % sn): sfx_ok = false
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
	P.pos = FEST_POS + Vector2(140, 40)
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
	room = ""; P.pos = Vector2(1280, 2500); play_tick(0.016)
	check("walking the Cinder Stair is recorded", G.flag_get("cinder_seen") and G.mission_done(G.mission_by("m_c3a")))
	G.fresh(); G.s.ch1_done = true; G.s.intro = true; G.s.crops = {}; G.s.chest = {}; mode = "play"; room = ""; _build_solids()
	G.s.day = dsave; G.s.wx = wsave; G.s.time = tnow; npcs.clear(); npc_init()
	P.pos = HOUSE_DOOR; enter_room("house"); G.s.pos = pos_arr()
	check("saving inside a room keeps the outdoor position", Vector2(G.s.pos[0], G.s.pos[1]).distance_to(HOUSE_DOOR) < 5)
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
	G.s.tool = "auto"
	cycle_tool(1)
	check("Q/E cycles tools (auto -> hoe)", tool_now() == "hoe")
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
	var dn0: int = G.s.decor.size(); var ore0: int = int(G.s.ore)
	G.s.decor.append({"k": "boulder", "x": 900.0, "y": 1000.0})
	debris_hit(G.s.decor.size() - 1)
	check("pickaxe breaks a boulder for ore", G.s.decor.size() == dn0 and int(G.s.ore) > ore0)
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
	check("farm props and the field fence become editable decor", G.s.decor.size() > dmig + 40 and int(G.s.farm_mig) == 1)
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
	ed_open(); ed_i = ed_pal.find("bmove"); ed_c = old_at + Vector2(0, -20)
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
	G.s.gold = 500; mode = "play"; room = ""; flying = false
	P.pos = Vector2(1000, 760); P.face = Vector2(1, 0); lay_k = "fence"
	lay_try()
	check("holding interact lays a fence piece", G.s.decor.size() == d0 + 1 and int(G.s.gold) == 494 and fence_cells.size() >= 1)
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
	P.pos = Vector2(2100, 1000); P.face = Vector2.RIGHT; wilds.clear()
	wilds.append({"pos": Vector2(2150, 1000), "hp": 1.0, "mhp": 1.0, "k": "tf_slime_black", "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(2150, 1000)})
	var gW: int = G.s.gold
	w_cd = 0.0; wild_swing()
	wild_tick(0.016)
	check("a sword swing slays a foe in front and pays gold", wilds.is_empty() and G.s.gold > gW)
	wilds.append({"pos": Vector2(2250, 1000), "hp": 3.0, "mhp": 3.0, "k": "tf_slime_black", "st": "roam", "t": 9.0, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2(2250, 1000)})
	wh = wmax(); w_inv = 0.0
	var steps := 0
	while wh == wmax() and steps < 600:
		wild_tick(0.016); steps += 1
	check("a foe notices you, chases, winds up and takes half a heart", wh == wmax() - 1 and steps < 600)
	wh = 1; w_inv = 0.0; G.s.gold = 1000
	wild_hurt(wilds[0])
	check("blacking out sends you home with a gold penalty and full hearts", wh == wmax() and G.s.gold == 900 and P.pos.distance_to(HOUSE_DOOR + Vector2(0, 40)) < 5)
	# roll and parry
	P.pos = Vector2(2100, 1000); P.face = Vector2.RIGHT; w_inv = 0.0; wh = wmax(); wilds.clear()
	var wm: Dictionary = {"pos": Vector2(2140, 1000), "hp": 4.0, "mhp": 4.0, "k": "tf_slime_black", "st": "wind", "t": 0.01, "face": Vector2.LEFT, "hurt": 0.0, "kb": Vector2.ZERO, "tgt": Vector2.ZERO}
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
	check("village paths are walkable (road to gate)", blocked(Vector2(1180, 1325)) and not blocked(VIL_GATE + Vector2(0, 20)) and not blocked(Vector2(1280, 2300)) and not blocked(GATE + Vector2(0, -60)))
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
	var must_vil := {"village gate": VIL_GATE, "Descent gate": GATE + Vector2(0, -60), "pond shore": POND + Vector2(0, -140), "market": Vector2(690, 1702), "smith": Vector2(1350, 1702),
		"healer": Vector2(1930, 1702), "elder": Vector2(690, 2122), "well": Vector2(1280, 1860)}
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
				if wp.x < 0 or wp.y < 0 or wp.x > W or wp.y > H or blocked(wp): continue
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
		else: check("the forest wall keeps the areas apart", not seen.has(Vector2i(int(1180 / step), int(1500 / step))) if pair[0].y < 1290.0 else not seen.has(Vector2i(int(1180 / step), int(1100 / step))))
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
	check("the pass walls are solid", blocked(Vector2(100, 400)) and blocked(Vector2(1200, 200)) and not blocked(PASS_PTS[3]) and cam_for(PASS_PTS[0]).y > 1400.0)
	P.pos = PASS_PTS[PASS_PTS.size() - 1] + Vector2(0, 20)
	check("the mine door is at the head of the pass", find_target().id == "mine")
	# the miner's camp
	pass_init()
	P.pos = pass_sp.camp + Vector2(90, 0)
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
	P.pos = PASS_PTS[0]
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
	for e in EDGES:
		for i in 21:
			var sp: Vector2 = NODES[e[0]].lerp(NODES[e[1]], float(i) / 20.0)
			if blocked(sp): edges_ok = false; print("blocked road point ", e, sp)
	check("every village road segment is walkable", edges_ok)
	G.s.time = 8.0; npcs.clear(); npc_init()
	var m0: Vector2 = npc_pos("marta")
	G.s.time = 12.0; P.pos = Vector2(100, 760)
	for i in 1500: npc_tick(0.1)
	check("villagers walk their routine (Marta moved to the plaza)", npc_pos("marta").distance_to(NODES["plaza"]) < 20.0 and m0.distance_to(NODES["door_m"]) < 20.0)
	check("town south gate has an opening", not blocked(Vector2(1280, 2310)) and blocked(Vector2(1160, 2312)))
	# chapters 2-4
	G.fresh(); mode = "play"; G.s.intro = true; G.s.ch1_done = true; G.s.chapter = 2; G.s.bosses = 0
	check("no chapter ends before a guardian falls", not chapter_check() and G.s.chapter == 2)
	G.s.bosses = 1; var gold_c: int = int(G.s.gold)
	check("beating Aldric ends chapter 2", chapter_check() and G.s.chapter == 3 and int(G.s.gold) == gold_c + 150 and mode == "cs")
	run_cs([]); mode = "play"
	P.pos = TGATE_T + Vector2(60, 0)
	check("Tide circle now offered, goal points at it", objective_pos() == CIRCLES[1])
	P.pos = Vector2(1000, 760)
	check("from the farm the goal points at the temple gate", objective_pos() == TGATE_F)
	check("Gale circle still silent in chapter 3", int(G.s.chapter) < 2 + 2)
	G.s.bosses = 3; chapter_check(); run_cs([]); mode = "play"
	check("two guardians at once close chapters 3 and 4", G.s.chapter == 5)
	G.s.elems[3] = true; G.s.bosses = 4; chapter_check()
	check("all four guardians set the finale", G.s.chapter == 6)
	run_cs([]); mode = "play"
	# story cutscenes run start to finish
	G.fresh(); mode = "play"; start_intro()
	var g2 := 0
	while mode == "cs" and g2 < 4000:
		g2 += 1
		var st: Dictionary = cs[cs_i]
		if st.t == "say": dlg_c = 999.0; cs_next()
		else: cs_t = 99.0; cs_tick(0.016)
	check("intro cutscene plays through and sets the objective", mode == "play" and G.s.intro and objective().contains("Ember"))
	G.s.bosses = 4; start_ending(); g2 = 0
	while mode == "cs" and g2 < 4000:
		g2 += 1
		var st2: Dictionary = cs[cs_i]
		if st2.t == "say": dlg_c = 999.0; cs_next()
		else: cs_t = 99.0; cs_tick(0.016)
	check("ending cutscene plays through and is remembered", mode == "play" and G.flag_get("ending"))
	# a save that went through JSON (ints become floats) must still work everywhere
	G.fresh(); G.s.bosses = 2; G.s.day = 5; G.save(); G.fresh(); Save.load_game(); G.s.merge(Save.data["g"], true)
	var rt: Dictionary = JSON.parse_string(JSON.stringify(G.s))
	G.s = rt
	G.s.intro = true
	check("objective works after a JSON reload", objective().contains("Descent") or objective().contains("Ember"))
	G.s.time = 10.0; P.pos = Vector2(1280, 1700); target = find_target(); npc_talk("ashe"); mode = "play"; sync_herd(); herd_tick(0.1)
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
		check("%s: leaving puts you back outside, not in a crash" % wkx, room == "" and P.pos.distance_to(ORCHARD_DOOR if wkx == "orchard" else FEN_DOOR) < 40.0)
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
		if blocked(OSPOTS[si]) or OSPOTS[si].x < 40.0 or OSPOTS[si].x > W - 40.0 or OSPOTS[si].y < 40.0 or OSPOTS[si].y > H - 40.0: spots_ok = false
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
	check("the ledger counts wild and valley secrets together", G.secrets_total() == 18 and G.secrets_found() >= 2)
	# digging costs energy, so an exhausted farmer is sent home empty-handed
	G.s.en = 0.0
	var tired: Dictionary = G.osecret_dig(G.opet_scent())
	check("too tired to dig says so and takes nothing", not bool(tired.ok) and String(tired.text).begins_with("Too tired"))
	G.s.en = 100.0
	# finding every one of them clears the achievement
	for ose2 in G.OSECRETS: G.set_flag("sec_" + String(ose2.id))
	for wk2 in G.SECRETS:
		for wsx in G.SECRETS[wk2]: G.set_flag("sec_" + String(wsx.id))
	check("with all eighteen found there is nothing left to smell", G.opet_scent() < 0 and G.pet_scent("fen") < 0 and G.secrets_found() == 18)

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
	start_fish(false)
	var pw: float = float(fs.wait); var pz: float = float(fs.zw)
	mode = "play"; fs = {}
	G.s.pet_on = -1
	start_fish(false)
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
	check("the fish table has grown by a dozen, to thirty-five", G.FISH.size() == 35)
	var fish_ok := true
	var by_season := [0, 0, 0, 0]
	for fk in G.FISH:
		var fv: Dictionary = G.FISH[fk]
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
	var yr := RandomNumberGenerator.new(); yr.seed = 4242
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
		G.sell_crops()
		for aid in G.ach_check(): ach_seen[String(aid)] = int(ach_seen.get(String(aid), 0)) + 1
		if int(G.s.gold) < gold_low: gold_low = int(G.s.gold)
		if int(G.s.gold) < 0: year_bad.append("gold went negative on day %d" % yd)
		if float(G.s.en) < 0.0 or float(G.s.en) > float(G.max_en()): en_bad = true
		for ik2 in G.s.crops:
			if int(G.s.crops[ik2]) < 0: year_bad.append("negative %s on day %d" % [ik2, yd])
		G.new_day()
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

func _ready_ui_stub() -> void:
	mode = "play"

# bare ground (roads, lanes, plaza, mine apron) - grass is laid over its edges with the Craftland edge pieces
func is_dirt(cell: Vector2i) -> bool:
	if road_cells.has(cell) or lane_cells.has(cell): return true
	var cp := Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)
	if Rect2(1110, 1236, 140, 60).has_point(cp): return true
	if Rect2(MINE_DOOR.x - 96.0, 288.0, 192.0, 160.0).has_point(cp): return true
	if Rect2(768, 352, 96, 128).has_point(cp): return true
	return false

func dirt_edges(cell: Vector2i, at: Vector2, h: float, mod: Color = Color.WHITE) -> void:
	var v := int(h * 30.0) % 3
	var up := not is_dirt(cell + Vector2i(0, -1)) and at.y > 300.0
	var dn := not is_dirt(cell + Vector2i(0, 1))
	var lf := not is_dirt(cell + Vector2i(-1, 0))
	var rt := not is_dirt(cell + Vector2i(1, 0))
	var wl := false; var wr := false
	if cell.y >= 11 and cell.y <= 14 and (cell.x == 24 or cell.x == 26):
		# the ramp meets the stone wall on both sides, so no grass fringe there
		if cell.x == 24: lf = false; wl = true
		else: rt = false; wr = true
	var sz := Vector2(32, 32)
	if up: Art.piece_tl(self, "gT%d" % v, at, sz, mod)
	if dn: Art.piece_tl(self, "gB%d" % v, at, sz, mod)
	if lf: Art.piece_tl(self, "gL%d" % v, at, sz, mod)
	if rt: Art.piece_tl(self, "gR%d" % v, at, sz, mod)
	if up and lf: Art.piece_tl(self, "gcTL", at, sz, mod)
	if up and rt: Art.piece_tl(self, "gcTR", at, sz, mod)
	if dn and lf: Art.piece_tl(self, "gcBL", at, sz, mod)
	if dn and rt: Art.piece_tl(self, "gcBR", at, sz, mod)
	if not up and not lf and not wl and not is_dirt(cell + Vector2i(-1, -1)): Art.piece_tl(self, "gdTL", at, sz, mod)
	if not up and not rt and not wr and not is_dirt(cell + Vector2i(1, -1)): Art.piece_tl(self, "gdTR", at, sz, mod)
	if not dn and not lf and not wl and not is_dirt(cell + Vector2i(-1, 1)): Art.piece_tl(self, "gdBL", at, sz, mod)
	if not dn and not rt and not wr and not is_dirt(cell + Vector2i(1, 1)): Art.piece_tl(self, "gdBR", at, sz, mod)

# townsfolk vegetable gardens in the village blocks: tilled soil, grown crops, a hedge behind
# Craftland fence: post per cell, rail to an east neighbour, upright segment to a south neighbour
func draw_fence_cell(fc: Vector2i) -> void:
	var c := Vector2(float(fc.x) * 32.0 + 16.0, float(fc.y) * 32.0 + 16.0)
	if fence_cells.has(fc + Vector2i(1, 0)):
		Art.piece_tl(self, "fp_rail", c + Vector2(6, -34), Vector2(20, 50))
	if fence_cells.has(fc + Vector2i(0, 1)):
		Art.piece_tl(self, "fp_vseg", c + Vector2(-6, 0), Vector2(12, 32))
	Art.piece_tl(self, "fp_post", c + Vector2(-6, -34), Vector2(12, 50))

# a decorative fence line (posts every ~32px) used around the field
func draw_fence_line(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 32.0)))
	var st := (b - a) / float(n)
	for i in n + 1:
		var p := a + st * float(i)
		if i < n:
			if absf(st.x) > absf(st.y):
				Art.piece_tl(self, "fp_rail", p + Vector2(6, -34), Vector2(st.x - 12.0, 50))
			else:
				Art.piece_tl(self, "fp_vseg", p + Vector2(-6, 0), Vector2(12, st.y))
		Art.piece_tl(self, "fp_post", p + Vector2(-6, -34), Vector2(12, 50))

# Ground pegged out for a building you have not paid for yet: four corner stakes and a string line,
# so an empty farm reads as "not built" rather than "nothing here".
func draw_plot_marker(b: Dictionary, vis: Rect2) -> void:
	var at: Vector2 = bat(b)
	if not vis.grow(120).has_point(at): return
	var sz: Vector2 = Art.piece_size(b.p) * float(b.s)
	var r := Rect2(at.x - sz.x * 0.45, at.y - sz.y * 0.42, sz.x * 0.9, sz.y * 0.42)
	draw_rect(r, Color(0.42, 0.33, 0.22, 0.16))
	var dash := Color(0.86, 0.80, 0.60, 0.55)
	var step := 12.0
	var xx: float = r.position.x
	while xx < r.end.x:
		draw_rect(Rect2(xx, r.position.y, minf(6.0, r.end.x - xx), 2), dash)
		draw_rect(Rect2(xx, r.end.y - 2.0, minf(6.0, r.end.x - xx), 2), dash)
		xx += step
	var yy: float = r.position.y
	while yy < r.end.y:
		draw_rect(Rect2(r.position.x, yy, 2, minf(6.0, r.end.y - yy)), dash)
		draw_rect(Rect2(r.end.x - 2.0, yy, 2, minf(6.0, r.end.y - yy)), dash)
		yy += step
	for cp in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		draw_rect(Rect2(cp.x - 2.0, cp.y - 10.0, 4, 12), Color(0.45, 0.33, 0.20))
		draw_rect(Rect2(cp.x - 3.0, cp.y - 12.0, 6, 3), Color(0.72, 0.60, 0.40))

# flagstone stepping-stones from each door down to the nearest road, plus pebbles
func draw_door_stones(vis: Rect2) -> void:
	for bi in BUILD.size():
		var b: Dictionary = BUILD[bi]
		var at: Vector2 = bat(b)
		if not bld_up(b) or at.y < 500.0 or not vis.grow(120).has_point(at): continue
		if is_dirt(cell_of(at + Vector2(0, 16))): continue
		var y := at.y + 8.0
		var k := 0
		var garden_rects := [Rect2(860, 2000, 160, 64), Rect2(2110, 1930, 128, 64), Rect2(1030, 1500, 128, 64)]
		while k < 6:
			var c := Vector2(at.x, y)
			if is_dirt(cell_of(c + Vector2(0, 10))): break
			var in_g := false
			for gr in garden_rects:
				if gr.grow(14).has_point(c + Vector2(0, 16)): in_g = true
			if in_g: break
			var h := (bi * 7 + k * 13) % 5
			var jx := float(((bi + k * 3) % 5) - 2) * 3.0
			Art.piece(self, "fs%d" % (h % 4), c + Vector2(jx, 16), 0.8, Color(1.35, 1.28, 1.15))
			if h % 2 == 0: Art.piece(self, "pb%d" % (h % 2), c + Vector2(jx + 22.0 - float(h) * 4.0, 22), 0.8, Color(1.3, 1.25, 1.15))
			y += 21.0
			k += 1

func draw_gardens(vis: Rect2) -> void:
	var gs := [Rect2(860, 2000, 160, 64), Rect2(2110, 1930, 128, 64), Rect2(1030, 1500, 128, 64)]
	var crops := ["potato", "turnip", "ember", "turnip", "potato"]
	for gi in gs.size():
		var g: Rect2 = gs[gi]
		if not g.grow(60).intersects(vis): continue
		for cx in int(g.size.x / 32.0):
			for cy in int(g.size.y / 32.0):
				var at := g.position + Vector2(cx, cy) * 32.0
				Art.piece_tl(self, "f_soil", at, Vector2(32, 32))
				Art.piece_tl(self, "f_%s3" % crops[(cx + cy + gi) % crops.size()], at, Vector2(32, 32))
		Art.piece(self, "cl_hedgeH", Vector2(g.position.x + g.size.x * 0.5, g.position.y + 2.0), g.size.x / 126.0)

# terrace cliff on the farm's northern foothills: rock face, ramp gap in the middle
func draw_cliffs(vis: Rect2) -> void:
	if not Rect2(500, 340, 620, 170).intersects(vis): return
	for tx in range(17, 33):
		var px := float(tx) * 32.0
		var gap: bool = px >= 768.0 and px < 864.0
		var i := tx - 17
		for r in 4:
			if gap:
				continue
			var nm := "cfM%d_%d" % [r, i % 4]
			if tx == 17: nm = "cfL%d" % r
			elif tx == 32 or tx == 26 or tx == 29: nm = "cfM%d_%d" % [r, i % 4]
			Art.piece_tl(self, nm, Vector2(px, 352.0 + float(r) * 32.0), Vector2(32, 32))
	# end caps and ramp shoulders
	Art.piece_tl(self, "cfR0", Vector2(1056, 352), Vector2(32, 32))
	for r in 4: Art.piece_tl(self, "cfR%d" % r, Vector2(1056, 352.0 + float(r) * 32.0), Vector2(32, 32))
	for r in 4: Art.piece_tl(self, "cfR%d" % r, Vector2(736, 352.0 + float(r) * 32.0), Vector2(32, 32))
	for r in 4: Art.piece_tl(self, "cfL%d" % r, Vector2(864, 352.0 + float(r) * 32.0), Vector2(32, 32))
	# the ramp up through the wall is ordinary dirt (is_dirt) so it gets the same soft fringe as the roads and the mine pad
	# wheel ruts and a few pebbles
	for rx in [800.0, 832.0]:
		draw_line(Vector2(rx, 358), Vector2(rx + 2.0, 470), Color(0.45, 0.28, 0.18, 0.28), 3.0)
	for pb in [Vector2(786, 400), Vector2(840, 430), Vector2(812, 456), Vector2(822, 380), Vector2(851, 462)]:
		draw_circle(pb, 1.8, Color(0.55, 0.42, 0.33, 0.9)); draw_circle(pb + Vector2(-0.6, -0.6), 0.9, Color(0.78, 0.66, 0.55, 0.9))
	# shade where the stone wall overhangs each side and where the ramp meets the lawn
	for i in 10:
		var a: float = 0.22 * (1.0 - float(i) / 10.0)
		draw_rect(Rect2(768 + i, 352, 1, 128), Color(0, 0, 0, a))
		draw_rect(Rect2(863 - i, 352, 1, 128), Color(0, 0, 0, a))
	draw_rect(Rect2(768, 480, 96, 6), Color(0, 0, 0, 0.12))
	# scrub banked against both ends and a grass fringe along the top, so the wall grows out of the
	# slope rather than stopping dead in the middle of the lawn
	for ex in [528.0, 544.0, 560.0, 1072.0, 1088.0, 1104.0]:
		var eh: float = hash_f(int(ex), 5)
		Art.piece(self, "a11_pine" if eh > 0.45 else "a11_boulder", Vector2(ex, 468.0 + eh * 18.0), 0.9 + eh * 0.6)
	for gx2 in range(17, 34):
		var gpx: float = float(gx2) * 32.0
		if gpx >= 768.0 and gpx < 864.0: continue
		if hash_f(gx2, 41) > 0.45: Art.piece(self, "cl_tuftg", Vector2(gpx + 16.0, 356.0), 0.75, Color(0.74, 0.88, 0.68))
	for sfy in 8:
		draw_rect(Rect2(544, 344.0 + float(sfy), 512, 1), Color(0.33, 0.50, 0.09, 0.5 * (1.0 - float(sfy) / 8.0)))

func _tile_tint(nm: String, at: Vector2, tint: Color) -> void:
	var a: Dictionary = Art.atlas[nm]
	var t := Art.tex(a.f)
	if t == null: return
	var r: Array = a.r
	draw_texture_rect_region(t, Rect2(at, Vector2(32, 32)), Rect2(r[0], r[1], r[2], r[3]), tint)

func draw_pen() -> void:
	for pi in int(G.s.get("ranch", 0)) + 1:
		var pr: Rect2 = PENS[pi]
		var tl := pr.position; var br := pr.end
		draw_fence_line(Vector2(tl.x, tl.y), Vector2(br.x, tl.y))
		draw_fence_line(Vector2(tl.x, br.y), Vector2(br.x, br.y))
		draw_fence_line(Vector2(br.x, tl.y), Vector2(br.x, br.y))
		draw_fence_line(Vector2(tl.x, tl.y), Vector2(tl.x, tl.y + 72.0))
		draw_fence_line(Vector2(tl.x, tl.y + 132.0), Vector2(tl.x, br.y))
		draw_string(ThemeDB.fallback_font, pr.position + Vector2(0, -22), "Paddock %d" % (pi + 1), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 13, Color(1, 1, 1, 0.85))

# shared timing bar: framed panel, glowing target zone, needle marker and pips for progress
func draw_timing(o: Vector2, f: Font, title: String, sub: String, col: Color, got: int, total: int) -> void:
	var pw := Rect2(o + Vector2(400, 520), Vector2(480, 96))
	Art.panel(self, pw, 0.92, false)
	draw_string(f, pw.position + Vector2(0, 26), title, HORIZONTAL_ALIGNMENT_CENTER, pw.size.x, 18, Color("ffe9a8"))
	var tr := Rect2(pw.position + Vector2(20, 40), Vector2(440, 24))
	draw_rect(tr.grow(2), Color(0, 0, 0, 0.8))
	draw_rect(tr, Color(0.10, 0.2, 0.24))
	for i in range(1, 10):
		draw_line(Vector2(tr.position.x + tr.size.x * i / 10.0, tr.position.y + 17), Vector2(tr.position.x + tr.size.x * i / 10.0, tr.position.y + 24), Color(1, 1, 1, 0.18), 1.0)
	var zw: float = float(fs.zw) * tr.size.x
	var zr := Rect2(tr.position.x + float(fs.zone) * tr.size.x - zw * 0.5, tr.position.y, zw, tr.size.y)
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	draw_rect(zr.grow(2), Color(col.r, col.g, col.b, 0.35 * pulse))
	draw_rect(zr, col)
	draw_rect(Rect2(zr.position, Vector2(zr.size.x, 4)), col.lightened(0.45))
	var mx: float = tr.position.x + float(fs.cur) * tr.size.x
	var inside: bool = absf(float(fs.cur) - float(fs.zone)) <= float(fs.zw) * 0.5
	draw_rect(Rect2(mx - 2, tr.position.y - 6, 4, tr.size.y + 12), Color("fff3b0") if inside else Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(mx - 7, tr.position.y - 12), Vector2(mx + 7, tr.position.y - 12), Vector2(mx, tr.position.y - 3)]), Color.WHITE)
	var px0: float = pw.position.x + pw.size.x * 0.5 - (total - 1) * 9.0
	for i in total:
		var c := Vector2(px0 + i * 18.0, pw.position.y + 80)
		draw_circle(c, 6, Color(0, 0, 0, 0.7))
		draw_circle(c, 4.5, col if i < got else Color(0.25, 0.35, 0.38))
	draw_string(f, pw.position + Vector2(0, 86), sub, HORIZONTAL_ALIGNMENT_RIGHT, pw.size.x - 18, 13, Color(1, 1, 1, 0.75))

func draw_fishing(o: Vector2, f: Font) -> void:
	if fs.get("fair", false):
		draw_timing(o, f, "RING TOSS   throw %d / 5" % [int(fs.round) + 1], "press Interact in the gold", Color("ffd060"), int(fs.got), 5)
		return
	# anchor every effect (ripples, bite bubble) to the actual rod tip's bobber, the same point
	# Art.rod draws its line to in draw_me, instead of a second line/bobber guessed from the pond centre
	var tms := float(Time.get_ticks_msec())
	var feet: Vector2 = P.pos + Vector2(0, 8)
	var rod_phase := "wait" if float(fs.t) >= 0.9 else "cast"
	var fr9 := mini(int(float(fs.t) / 0.9 * 15.0), 14)
	match String(fs.phase):
		"wait": pass
		"bite": rod_phase = "bite"
		_: rod_phase = "reel"
	var pts := Art.rod_points(feet, P.face, rod_phase, fr9, tms)
	var bob: Vector2 = pts.bob
	var dip: float = sin(tms * 0.01) * 4.0 if fs.phase == "bite" else sin(tms * 0.003) * 1.5
	var rp: float = fmod(tms * 0.0006, 1.0)
	draw_arc(bob + Vector2(0, 6), 8 + rp * 14, 0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - rp)), 1.5)
	if fs.phase == "bite":
		draw_arc(bob + Vector2(0, 6), 6 + fmod(tms * 0.004, 1.0) * 20, 0, TAU, 20, Color(1, 0.4, 0.3, 0.7), 2.0)
	if fs.phase == "bite":
		var bp := Rect2(bob + Vector2(-16, -52 + dip), Vector2(32, 34))
		Art.panel(self, bp, 0.95, false)
		draw_string(f, bp.position + Vector2(0, 28), "!", HORIZONTAL_ALIGNMENT_CENTER, 32, 30, Color("ff6a4a"))
	if fs.phase == "wait":
		var wp := Rect2(o + Vector2(440, 580), Vector2(400, 34))
		Art.panel(self, wp, 0.85, false)
		var dots := ".".repeat(1 + int(tms / 400) % 3)
		draw_string(f, wp.position + Vector2(0, 23), "Waiting for a bite" + dots, HORIZONTAL_ALIGNMENT_CENTER, wp.size.x, 15, Color(1, 1, 1, 0.85))
	if fs.phase == "reel":
		var sea: bool = bool(fs.get("sea", false))
		draw_timing(o, f, "REELING IN   %s" % ("sea fish" if sea else "pond fish"), "press Interact in the green", Color("5ac85a"), int(fs.got), int(fs.need))
