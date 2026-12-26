extends Node2D
# The overworld: farm, village, mountain mine, wilds with rune circles, Descent gate. All drawn procedurally for now.
# Controls: move = stick/WASD, Interact = A/F (or click the prompt pill), Seed = Q/R3 (1-5 keys), Menu = Start/R.

const W := 5440.0
const VIL_W := 3284.0                             # the village stops here
# v3.0: the Lost Temple is a map of its own, out past the valley's east edge in the same world, so its circles, its foes and
# its doors all still work as places out of doors. You only ever get there by the temple road. TO is how far it was carried
const VMAP := Rect2(5952, 1888, 1600, 1216)        # v3.5: the Winterless (world_acre.gd), off the picture below the temple
const TMAP := Rect2(5952, 0, 2560, 1792)
const TO := Vector2(3828, 60)
const WX := 8512.0
const FARM_X1 := 4480.0        # and the farm runs on to here: the river meadow, the river, and the East Bank beyond it
const H := 4780.0
const CINDER_Y0 := 3610.0                       # below the town wall: the Cinder Stair, a burnt ravine down to the Descent gate
const CMAP := Rect2(6016, 3584, 1408, 1196)      # v3.1: and it is a map of its own, as far east of the town as the temple is of the farm
const CIN_X0 := 720.0 + 5440.0
const CIN_X1 := 1840.0 + 5440.0
const PL := Vector2(640, 540)
const PS := 48.0
const PCOLS := 12
const PROWS := 7
const SPEED := 200.0
const CIRCLES := [Vector2(3258, 520) + TO, Vector2(3978, 520) + TO, Vector2(3978, 1080) + TO, Vector2(3258, 1080) + TO]  # Ember, Tide, Gale, Stone - all four live in the Lost Temple
func pil_n(i: int) -> int:
	return 3 if i == 0 else 4
const EL_COL := [Color("ff7a3a"), Color("4aa8ff"), Color("b8f0c8"), Color("c8a878")]
const HOUSE_DOOR := Vector2(370, 620)
const BOARD := Vector2(1100, 2392)    # v0.57: the north edge of the Square
const BIN := Vector2(560, 760)
const CHEST := Vector2(450, 712)
const BOWL := Vector2(306, 676)
const MINE_DOOR := Vector2(1280, 330)
const BAND_Y0 := 1834.0        # the forest wall between the farm (north) and the village (south)
const BAND_Y1 := 1904.0
const TEMPLE := Rect2(2888 + 3828, 360, 1560, 990)      # inside the temple's wall
const TWALL := Rect2(2824 + 3828, 360, 64, 990)       # the wall itself; the gate through it is y 780..956
const TGATE_F := Vector2(4424, 800)             # where the temple road leaves the farm
const TGATE_T := Vector2(6020, 860)             # and where it comes out
const FARM_GATE := Vector2(1180, 1790)   # stand here on the farm side to walk to the village
const VIL_GATE := Vector2(1180, 1997)    # and here on the village side to walk back
# the mountain pass (v2.0) lives in world_pass.gd; these are the places other code needs to know
const PASS_W := 1600.0
const PASS_H := 1760.0
const PASS_IN := Vector2(640, 1704)
const PASS_MINE := Vector2(800, 312)
const PASS_CAMP := Vector2(150, 650)
const PASS_GUILD := Vector2(250, 1050)
const GATE := Vector2(6720, 4220)
const CGATE_V := Vector2(1280, 4372)     # the town's Cinder Gate, and the top of the stair on the other side of it
const CGATE_C := Vector2(6720, 3656)
const LOW_Y1 := 4400.0                   # v3.1: Lower Town runs from the old town wall (3576) down to its own wall here
# v0.55 (Phase 8): the Cinder Stair is one straight road from the town wall down to the Gate Court; below
# CIN_END the ravine drops away into a lava lake you look at but never walk on
const CIN_END := 4300.0
const HB_X0 := 3232.0                    # east of here, below the town wall, is the Harbour Road and Lantern Quay
const HB_OPEN := Vector2(3516.0, 3632.0)  # the gap in the town wall the Harbour Road leaves Brookside by (x from, x to)
const PEN := Rect2(1320, 820, 320, 200)
const PENS := [Rect2(1320, 820, 320, 200), Rect2(1320, 1060, 320, 200), Rect2(1700, 820, 180, 200)]
const POND := Vector2(2150, 2720)     # v0.57: Pond Green, below the Healer
const WELL := Vector2(1240, 2500)     # v0.57: the middle of the Square
const SQUARE := Rect2(990, 2350, 500, 320)
# the five Garden Lane gardens, across the lane from their cottages, backing onto the town wall
const VIL_GARDENS := [Rect2(324, 3240, 192, 128), Rect2(784, 3240, 192, 128), Rect2(1624, 3240, 192, 128), Rect2(2084, 3240, 192, 128), Rect2(2544, 3240, 192, 128),
	Rect2(1560, 4080, 192, 128), Rect2(1880, 4080, 192, 128), Rect2(2200, 4080, 192, 128)]      # v3.1: and three allotments in Lower Town
const PILL := Rect2(440, 556, 400, 46)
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
	{"p": "a11_stump", "at": Vector2(1600, 1090), "s": 1.0, "n": ""},
	{"p": "cl_lamp", "at": Vector2(990, 2350), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1490, 2350), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(990, 2676), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1490, 2676), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(760, 2392), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1720, 2392), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1820, 2460), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2400, 2460), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2900, 2460), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(620, 3190), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1200, 3740), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1360, 3740), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1200, 4080), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1360, 4080), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1200, 4260), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1360, 4260), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(540, 3986), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1040, 3986), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1800, 3986), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2240, 3986), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2700, 3986), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1100, 3190), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1500, 3190), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1960, 3190), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(2420, 3190), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(440, 2790), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(1230, 2140), "s": 0.6, "n": ""},
	{"p": "cl_lamp", "at": Vector2(250, 2140), "s": 0.6, "n": ""},
	{"p": "cl_bench", "at": Vector2(1070, 2660), "s": 0.9, "n": ""}, {"p": "cl_bench", "at": Vector2(1410, 2660), "s": 0.9, "n": ""},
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
	# the fish pond (v0.49) lies flat: it sorts under everything and the whole of it is water
	{"p": "cl_pool2", "at": Vector2(1800, 425), "s": 0.9, "n": "", "id": "fishpond", "flat": true},
	# Lanternrest (v0.57, 100x52 tiles), laid out in quarters round one spine road (the farm gate down to the
	# town gate). Trade Row: the Market and the Smithy face the Square from the north, either side of the high street
	{"p": "cl_store", "at": Vector2(900, 2300), "s": 0.72, "n": "Market"},
	{"p": "cl_smith", "at": Vector2(1560, 2304), "s": 0.72, "n": "Smithy"},
	# Pond Green: the Healer on the east high street, the pond below it
	{"p": "cl_hosp", "at": Vector2(2150, 2400), "s": 0.72, "n": "Healer"},
	# Hall Green: the Elder's house, with the Curator's Hall across the green
	{"p": "cl_hall", "at": Vector2(560, 2560), "s": 0.62, "n": "Elder's house", "dx": -38},
	# North Lane: three cottages along the lane under the forest wall
	{"p": "cl_hs7", "at": Vector2(440, 2060), "s": 0.5, "n": "", "dx": 31}, {"p": "cl_hs9", "at": Vector2(1900, 2060), "s": 0.55, "n": "", "dx": -10},
	{"p": "cl_hs8", "at": Vector2(2440, 2060), "s": 0.5, "n": "", "dx": -16},
	# Garden Lane: five cottages facing the lane, their gardens across it backing onto the town wall
	{"p": "cl_hs8", "at": Vector2(420, 3110), "s": 0.5, "n": "", "dx": -16}, {"p": "cl_hs5", "at": Vector2(880, 3110), "s": 0.45, "n": "", "dx": -36},
	{"p": "cl_hs7", "at": Vector2(1720, 3110), "s": 0.5, "n": "", "dx": 31}, {"p": "cl_hs6", "at": Vector2(2180, 3110), "s": 0.5, "n": "", "dx": -48},
	{"p": "cl_hs9", "at": Vector2(2640, 3110), "s": 0.55, "n": "", "dx": -10},
	# v3.1: Lower Town, through the old wall: the older end, all timber and thatch, along the north side of Low Street
	{"p": "a9_cotb", "at": Vector2(420, 3884), "s": 1.2, "n": ""}, {"p": "a10_teal", "at": Vector2(660, 3884), "s": 1.2, "n": ""}, {"p": "a10_church", "at": Vector2(960, 3880), "s": 0.95, "n": "Bell House"},
	{"p": "a9_kit", "at": Vector2(1640, 3884), "s": 1.45, "n": "The Last Lamp"}, {"p": "a10_atel", "at": Vector2(2020, 3880), "s": 1.2, "n": "Tailor"}, {"p": "a9_cotg", "at": Vector2(2420, 3884), "s": 1.2, "n": ""},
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
	if bool(b.get("flat", false)): return Rect2(at.x - sz.x * 0.42, at.y - sz.y * 0.88, sz.x * 0.84, sz.y * 0.8)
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
var atlas_i := 0      # dev: the "atlas" screenshot sweeps the camera over the whole overworld, one tile a step
func atlas_tiles() -> Array:
	var out: Array = []
	# a plain grid of whole screens over the overworld (stitch with tools/stitch_atlas.py);
	# --atlasbox=x,y,w,h limits it to one part (screens are clamped inside the box, so they overlap at its far edges)
	var bx := Rect2(0, 0, W, H) if atlas_box.size.x <= 0.0 else atlas_box
	var cy := bx.position.y + 360.0
	while cy - 360.0 < bx.end.y:
		var cx := bx.position.x + 640.0
		while cx - 640.0 < bx.end.x:
			out.append(Vector2(minf(cx, bx.end.x - 640.0), minf(cy, bx.end.y - 360.0))); cx += 1280.0
		cy += 720.0
	return out
var atlas_box := Rect2()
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
func shake(m: float) -> void: if Save.shake_on(): shake_mag = maxf(shake_mag, m)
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
	"sleep": [16, 4, 1.0, 0.5]}      # (there are 17 blocks, 0 to 16)
var act: Dictionary = {}
var cast_at := Vector2.INF       # where the float is sitting (world_dig.gd: cast_aim)
var charge_time: float = 0.0  # for tool charging (hold Interact)
var charge_tool: String = ""   # tool being charged
const BF_KINDS := ["cabbage", "monarch", "azure", "admiral", "morpho", "luna"]
var bugs: Array = []        # butterflies on the farm: {pos, vel, k, t}
var bug_day := -1

func tool_now() -> String:
	return String(G.s.get("tool", "auto"))

func tool_wp(k: String) -> String:
	match k:
		"hoe": return "hoe%d" % mini(int(G.s.tools[0]) + 1, 4)
		"can": return "can%d" % mini(int(G.s.tools[1]) + 1, 4)
		"sickle": return "sickle%d" % mini(int(G.s.tools[2]) + 1, 4)
		"axe": return "axe%d" % mini(int(G.s.tools[3]) + 1, 4)
		"pick": return "pick%d" % mini(int(G.s.tools[4]) + 1, 4)
		"rod": return "rod%d" % mini(int(G.s.tools[5]) + 1, 4)
		"shovel": return "shovel2"
		"net": return "net1"
	return ""

func tool_icon(k: String) -> String:
	match k:
		"hoe": return "ti_hoe%d" % mini(int(G.s.tools[0]) + 1, 4)
		"can": return "ti_can%d" % mini(int(G.s.tools[1]) + 1, 4)
		"sickle": return "ti_sickle%d" % mini(int(G.s.tools[2]) + 1, 4)
		"axe": return "ti_axe%d" % mini(int(G.s.tools[3]) + 1, 4)
		"pick": return "ti_pick%d" % mini(int(G.s.tools[4]) + 1, 4)
		"rod": return "ti_rod%d" % mini(int(G.s.tools[5]) + 1, 4)
		"shovel": return "ti_shovel2"
		"net": return "ti_net1"
	return ""

# the art has four tiers of tool; iridium (the fifth) is the gold piece washed violet
func tool_mod(k: String) -> Color:
	return Color(0.82, 0.68, 1.0) if tool_tier(k) == 4 else Color.WHITE

# ---- the hotbar (v0.54): the live row of the backpack; LB/RB, the wheel and 1-0 pick a slot, LT/RT the row
func hb_step(d: int) -> void:
	G.hb_select(posmod(int(G.s.get("hb_sel", 0)) + d, G.PACK_ROW))
	held_named()

func hb_pick(i: int) -> void:
	G.hb_select(i)
	held_named()

func hb_row(d: int) -> void:
	G.hb_row_step(d)
	Sfx.play("move", -6.0)
	pops = pops.filter(func(q): return not bool(q.get("tool", false)))
	pop(P.pos + Vector2(0, -62), "Row %d  ·  %s" % [int(G.s.hb_row) + 1, G.pack_name(String(G.hb_entry().id)) if String(G.hb_entry().id) != "" else "empty"], Art.UI_INK, 15)
	if not pops.is_empty(): pops[pops.size() - 1]["tool"] = true

# the old tool-cycling entry point, kept for the callers that step "to the next thing in hand"
func cycle_tool(dirn: int) -> void:
	hb_step(dirn)

# the slot (0-9) of the live row holding an item, or -1
func hb_slot_of(id: String) -> int:
	var p: Array = G.pack()
	var r0: int = int(G.s.get("hb_row", 0)) * G.PACK_ROW
	for i in G.PACK_ROW:
		if String(p[r0 + i].id) == id: return i
	return -1

# switching what's in hand: a click, the slot flashes, and its name rises over your head for a moment
# (Terraria shows the held item's name the same way) instead of a toast across the middle of the screen
func held_named() -> void:
	Sfx.play("move", -6.0)
	qb_flash_i = int(G.s.get("hb_sel", 0)); qb_flash_t = 0.3
	var id := String(G.hb_entry().id)
	var nm := "Empty hand" if id == "" else G.pack_name(id)
	if G.ns_kind(id) == "tool" and tool_tier(G.ns_key(id)) > 0: nm = "%s %s" % [Art.TIER_N[tool_tier(G.ns_key(id))], nm.to_lower()]
	if G.stackable(id): nm += "  x%d" % G.pack_count(id)
	pops = pops.filter(func(q): return not bool(q.get("tool", false)))
	pop(P.pos + Vector2(0, -62), nm, Art.UI_INK, 15)
	if not pops.is_empty(): pops[pops.size() - 1]["tool"] = true

# which hotbar tool slot an action belongs to, so Auto lights up the tool it chose
const ACT_TOOL := {"hoe": "hoe", "water": "can", "harvest": "sickle", "sickle": "sickle", "chop": "axe", "axe": "axe", "break": "pick", "pickaxe": "pick", "dig": "shovel", "swish": "net", "catch": "rod", "rod_cast": "rod"}
var qb_flash_t := 0.0
var qb_flash_i := -1

# world_ear.gd: what you can hear
func ground_kind() -> String: return "grass"
func foot_sound() -> void: pass
func ear_tick(_dt: float) -> void: pass
func tool_sound(_k: String) -> void: pass
func tool_windup(_k: String) -> void: pass

func start_act(kind: String, wp: String, cb: Callable) -> void:
	var a: Array = ACTS[kind]
	if ACT_TOOL.has(kind): qb_flash_i = hb_slot_of("t:" + String(ACT_TOOL[kind])); qb_flash_t = 0.35
	tool_windup(kind)
	act = {"k": kind, "t": 0.0, "blk": a[0], "n": a[1], "dur": a[2], "hit": a[3], "wp": wp, "cb": cb, "done": false}
	P.moving = false
	if soak or test_mode: act_finish()

func act_finish() -> void:
	if act.is_empty(): return
	if not act.done:
		act.done = true; tool_sound(String(act.k))
		var cb: Callable = act.cb
		if cb.is_valid(): cb.call()
	act = {}

# ---- small visual effects: dust, splashes, chips and sparkles (world space, short-lived squares and circles)
var fx: Array = []
var step_t := 0.0
var last_gold := -1
const FX_COL := {"hoe": Color("8a6a40"), "dig": Color("8a6a40"), "water": Color("6ab8f0"), "harvest": Color("a8e060"), "plant": Color("78c050"), "pick": Color("78c050"),
	"chop": Color("b08850"), "break": Color("a8a8b0"), "catch": Color("9ad8ff"), "pet": Color("ff9ab8"), "swish": Color("d8f0a0")}

# each tool lands differently: the axe throws chips and jolts the screen, the pickaxe sparks off stone, the
# hoe turns up clods, the can arcs a spray and leaves a ring on the soil, the sickle scatters leaves
func tool_impact(k: String, at: Vector2) -> void:
	match k:
		"chop", "axe":
			fx_burst(at, Color("9a7040"), 12, 120.0, 70.0); fx_burst(at, Color("e8d0a0"), 5, 90.0, 50.0); shake(2.5)
		"break", "pickaxe":
			fx_burst(at, Color("a8a8b0"), 11, 120.0, 60.0); fx_burst(at, Color("ffe08a"), 5, 190.0, 30.0); shake(3.5)
			fx.append({"p": at, "v": Vector2.ZERO, "t": 0.0, "life": 0.22, "c": Color(1, 1, 0.9, 0.8), "s": 0.0, "ring": 30.0})
		"hoe", "dig":
			fx_burst(at, Color("6a4a2a"), 10, 70.0, 80.0); fx_burst(at, Color("a07a4a"), 5, 50.0, 60.0); shake(1.2)
		"water":
			# a spray falling onto the plot, then a ring spreading on the wet soil
			for i in 18:
				var drop: Vector2 = at + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-30.0, -10.0))
				fx.append({"p": drop, "v": Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-70.0, -10.0)), "t": 0.0, "life": rng.randf_range(0.3, 0.55), "c": Color(0.55, 0.82, 1.0, 0.95), "s": rng.randf_range(2.5, 4.5)})
			fx.append({"p": at, "v": Vector2.ZERO, "t": 0.0, "life": 0.55, "c": Color(0.65, 0.88, 1.0, 0.85), "s": 0.0, "ring": 26.0})
			fx.append({"p": at, "v": Vector2.ZERO, "t": -0.12, "life": 0.55, "c": Color(0.65, 0.88, 1.0, 0.6), "s": 0.0, "ring": 18.0})
		"harvest", "sickle":
			fx_burst(at, Color("78c050"), 10, 100.0, 60.0); fx_burst(at, Color("fff0a0"), 4, 60.0, 80.0)
		"catch":
			fx_burst(at, Color("9ad8ff"), 10, 90.0, 90.0)
			fx.append({"p": at, "v": Vector2.ZERO, "t": 0.0, "life": 0.5, "c": Color(0.75, 0.9, 1.0, 0.8), "s": 0.0, "ring": 36.0})
		_:
			fx_burst(at, FX_COL.get(k, Color.WHITE), 8)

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
		Art.otext(self, f, q.p, String(q.s), 15, Color(q.c.r, q.c.g, q.c.b, a), 200.0)

func fx_tick(dt: float) -> void:
	for e in fx:
		e.t += dt; e.p += e.v * dt; e.v.y += 160.0 * dt
	fx = fx.filter(func(e): return e.t < e.life)
	if fx.size() > 200: fx = fx.slice(fx.size() - 200)

func draw_fx() -> void:
	for e in fx:
		var a: float = 1.0 - float(e.t) / float(e.life)
		var c: Color = e.c; c.a = a * e.c.a
		if e.has("ring"):
			# an expanding ring: a splash on the soil, the thud of a felled monster (t < 0: not started yet)
			if float(e.t) < 0.0: continue
			c.a = (1.0 - float(e.t) / float(e.life)) * e.c.a
			var k: float = float(e.t) / float(e.life)
			draw_arc(e.p, float(e.ring) * (0.3 + 0.7 * k), 0.0, TAU, 24, c, 3.0 * (1.0 - k) + 1.0)
			continue
		draw_rect(Rect2(e.p - Vector2(e.s, e.s) * 0.5, Vector2(e.s, e.s)), c)

func act_tick(dt: float) -> void:
	act.t += dt
	if not act.done and act.t >= float(act.dur) * float(act.hit):
		# the blow lands on the thing you are working (the plot, the stump, the rock), not just in front of you
		var imp: Vector2 = P.pos + P.face * 26.0 + Vector2(0, 4)
		if not target.is_empty() and target.has("pos") and Vector2(target.pos).distance_to(P.pos) < 90.0: imp = Vector2(target.pos)
		tool_impact(String(act.k), imp); tool_sound(String(act.k))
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
							if not G.spend(2.0): toast("Too tired. Eat something, or sleep.", 1.4); return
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
							if not G.spend(1.2): toast("Too tired. Eat something, or sleep.", 1.4); return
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
								if not G.spend(2.0): toast("Too tired. Eat something, or sleep.", 1.4); return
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
								if not G.spend(2.0): toast("Too tired. Eat something, or sleep.", 1.4); return
								G.xp_add("mine", 5)
								G.stone_add(2); got("+2 Stone", Color(0.85, 0.85, 0.92))
								if dc.k == "ore_rock" or dc.k == "rock2": G.s.ore += 1; got("+1 Ore", Color(1.0, 0.88, 0.45))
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

# the tool a plot wants when the one in your hand can't do the job ("" when it can). Mirrors the rules in
# interact(): the axe, pickaxe and rod are no use on soil, and the hoe, can and sickle only do their own job.
const PLOT_TOOL := {"till": "hoe", "water": "can", "harvest": "sickle", "plant": "auto"}
func plot_need(c: Vector2i) -> String:
	var pk := plot_kind(c)
	if not PLOT_TOOL.has(pk): return ""
	var tl := tool_now()
	var want := {"hoe": "till", "can": "water", "sickle": "harvest"}
	if tl in ["axe", "pick", "rod"] or (want.has(tl) and want[tl] != pk): return String(PLOT_TOOL[pk])
	return ""

func dig_up(i: int) -> void:
	if i < 0 or i >= G.s.get("digs", []).size(): return
	if not G.spend(2.0): toast("Too tired. Eat something, or sleep.", 1.4); return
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
			if G.season() in G.FORAGE[k].se and not bool(G.FORAGE[k].get("beach", false)): fk.append(k)
		if fk.is_empty(): fk = ["berry"]
		var f0: String = fk[rng.randi() % fk.size()]
		G.inv_add("crops", f0); got("+1 %s" % G.FORAGE[f0].n, Color(0.70, 1.0, 0.62)); toast("Dug up some %s." % G.FORAGE[f0].n.to_lower(), 1.6)

func bugs_tick(dt: float) -> void:
	if room != "" or area_of(P.pos) != "farm": return
	var night: bool = float(G.s.time) >= 19.5 or float(G.s.time) < 6.5
	if bug_day != int(G.s.day) or (bugs.is_empty() and not night and rng.randf() < 0.002):
		bug_day = int(G.s.day); bugs.clear()
		if G.season() == 3: return
		for i in 8:
			var p := Vector2(rng.randf_range(300, 4380), rng.randf_range(520, 1740))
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

# axe / pickaxe on placed debris: clears it for firewood money, or stone
func debris_hit(di: int) -> void:
	if di < 0 or di >= G.s.decor.size(): return
	var axe: bool = tool_now() == "axe"
	start_act("chop" if axe else "break", tool_wp(tool_now()), func():
		if di >= G.s.decor.size(): return
		var k0: String = G.s.decor[di].k
		if not G.spend(3.0): toast("Too tired. Eat something, or sleep.", 1.4); return
		G.s.decor.remove_at(di); rebuild_fences()
		if axe:
			Sfx.soon("tree_fall", 0.10) if SOLID_DECOR.has(k0) else Sfx.play("snap")
			var g: int = int(G.DECOR[k0].cost) / 2 + 5
			G.s.gold += g; G.xp_add("forage", 4); toast("Chopped it up. Sold the firewood for %dg." % g, 1.8)
		else:
			Sfx.play("rock_break")
			# rocks are stone now; the ore rock still gives an ore as well
			var st: int = 2 if k0 == "rock2" else 3
			var o: int = 1 if k0 == "rock2" else 0
			G.stone_add(st); G.s.ore += o; G.xp_add("mine", 4)
			var what: String = "+%d stone%s" % [st, (", +%d ore" % o) if o > 0 else ""]
			if rng.randf() < 0.28: G.inv_add("crops", "geode"); toast("Broke it apart: %s and a geode!" % what, 2.2)
			else: toast("Broke it apart: %s." % what, 1.8))

var w_down := 0.0      # when you blacked out in the wilds, till you're carried home
func job_axe() -> bool: return false      # world_year.gd: splitting the oak
func draw_me(feet: Vector2, tms: float) -> void:
	if shot == "atlasz": return
	var sh: String = G.look_sheet()
	if fainted:
		draw_set_transform(feet + Vector2(22, -8), -PI * 0.5, Vector2.ONE)
		draw_sleeper(sh, Vector2.ZERO, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE); return
	if not act.is_empty():
		var fr := mini(int(float(act.t) / float(act.dur) * float(act.n)), int(act.n) - 1)
		if String(act.k) == "catch":
			Art.hero_act(self, sh, feet, P.face, int(act.blk), fr)
			Art.rod(self, feet, P.face, "catch", fr, tms, 2.0, cast_at)
		else:
			Art.hero_act(self, sh, feet, P.face, int(act.blk), fr, String(act.wp))
		return
	if mode == "fish" and not fs.is_empty() and not fs.get("fair", false):      # (the timing games have no rod in them)
		match String(fs.phase):
			"wait":
				if float(fs.t) < 0.9:
					var fr9 := mini(int(float(fs.t) / 0.9 * 15.0), 14)
					Art.hero_act(self, sh, feet, P.face, 9, fr9)
					Art.rod(self, feet, P.face, "cast", fr9, tms, 2.0, cast_at)
				else:
					var fr10 := int(tms / 250.0) % 4
					Art.hero_act(self, sh, feet, P.face, 10, fr10)
					Art.rod(self, feet, P.face, "wait", fr10, tms, 2.0, cast_at)
			"bite":
				var fr11 := int(tms / 110.0) % 8
				Art.hero_act(self, sh, feet, P.face, 11, fr11)
				Art.rod(self, feet, P.face, "bite", fr11, tms, 2.0, cast_at)
			_:
				var fr12 := int(tms / 140.0) % 4
				Art.hero_act(self, sh, feet, P.face, 12, fr12)
				Art.rod(self, feet, P.face, "reel", fr12, tms, 2.0, cast_at)
		return
	if w_down > 0.0 and tms - w_down < 4000.0:
		Art.hero_act(self, sh, feet, P.face, 3, clampi(int((tms - w_down) / 150.0), 0, 3)); return
	if w_sw > 0.0:
		var u4: float = 1.0 - w_sw / 0.25
		if w_kind in ["spear", "hammer"]: Art.hero_act(self, sh, feet, P.face, 5, clampi(int(u4 * 6.0), 0, 5))
		else: Art.hero_act(self, sh, feet, P.face, 4, Art.swing_fr(10, u4, w_combo))
		return
	if w_hurt_fx > 0.30: Art.hero_act(self, sh, feet, P.face, 2, 2); return
	if mode == "fish" and String(fs.get("ev", "")) == "hand":      # lending a hand: you go at it as the marker does
		var ax: bool = job_axe(); Art.hero_act(self, sh, feet, P.face, 6 if ax else 5, clampi(int(float(fs.cur) * 6.0), 0, 5), tool_wp("axe") if ax else ""); return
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
	if "--nochunk" in a: chunk_on = false
	for ar in a:
		if String(ar).begins_with("--atlasbox="):
			var nb: PackedStringArray = String(ar).substr(11).split(",")
			if nb.size() == 4: atlas_box = Rect2(float(nb[0]), float(nb[1]), float(nb[2]), float(nb[3]))
	for s in a:
		if s.begins_with("--shot"): shot = s.substr(7) if s.length() > 7 else "farm"
	if "--perf" in a:
		perf_on = true
		call("_perf_setup")
		return
	for wk0 in a: if wk0.begins_with("--walkmask="): call("run_walkmask", wk0.substr(11)); get_tree().quit(0); return      # dev: where you can stand, a picture per place
	if "--fortnight" in a: for fst in 3: print("\nA new player, style %d" % fst); call("fortnight", fst)
	if "--haunts" in a: call("haunts"); get_tree().quit(0); return
	for tq in a: if String(tq).begins_with("--tall="): call("tall"); get_tree().quit(0); return
	if "--lost" in a: call("lost"); get_tree().quit(0); return
	if "--texts" in a: call("texts"); return
	if "--ears" in a: call("ears"); get_tree().quit(0); return
	if "--year" in a: call("fortnight", 3, 112 if "--two" in a else 56)
	if "--fortnight" in a or "--year" in a: get_tree().quit(0); return
	if "--measure" in a:
		call("run_measure")   # dev: zone sizes and walk times, world.gd
		get_tree().quit(0)
		return
	for sc0 in a: if sc0.begins_with("--savecheck="): call_deferred("run_savecheck", sc0.substr(12)); return
	if "--fuzz" in a:
		call_deferred("run_fuzz"); return
	if "--doors" in a:
		for dr in call("run_doors"): print("DOOR|%s|%s|%s|%s|%s" % [dr.area, dr.trigger, dr.spawn, dr.back, "ok" if dr.faults.is_empty() else "; ".join(PackedStringArray(dr.faults))])
		for lr in call("run_locks"): print("LOCK|%s|%s|%s|%s" % [lr.place, lr.label, lr.says, "ok" if lr.faults.is_empty() else "; ".join(PackedStringArray(lr.faults))])
		get_tree().quit(0)
		return
	if test_mode:
		call("run_tests")   # defined in world.gd, the layer above this one
		get_tree().quit(0)
		return
	G.ensure()
	farm_migrate()
	sync_herd()
	var p: Array = G.s.pos
	P.pos = Vector2(p[0], p[1])
	cam_pos = P.pos
	wh = wmax()
	# the valley is stocked before you're put back in a room: indoors, blocked() answers for the room, no open
	# ground is ever found, and this would never end
	stock_wilds()
	forage_spawn()
	var fresh_load: bool = G.ret.is_empty()
	come_back()
	# saved overnight and not up yet: you load in where you woke
	if fresh_load and room == "" and shot == "" and not soak and bool(G.s.get("abed", false)): wake_in_bed(); cam_pos = P.pos
	cam.position = cam_for(cam_pos)   # set the real camera before the first frame renders, so a fresh
	# load (Continue, or returning here from a fight/mine floor) never shows one frame drawn from
	# the Camera2D's default (0,0), which reads as a big black void cut into the top-left of the screen
	if shot != "":
		call("_setup_shot")
		return
	if soak:
		G.fresh(); G.s.intro = true; G.s.gold = 5000; G.s.ch1_done = true; G.s.time = 8.0; P.pos = Vector2(1000, 760); sync_herd()
	if not G.s.intro:
		start_intro()
	elif not G.fight_result.is_empty():
		var m: String = G.fight_result.get("msg", "")
		G.fight_result = {}
		toast(m, 5.0)
		chapter_check()      # the finale itself is somewhere to go (world_end.gd), not an ambush at a loading screen

var road_cells := {}
var lane_cells := {}

const FARM_ROAD := [[Vector2(372, 700), Vector2(330, 880), 34.0], [Vector2(330, 880), Vector2(320, 1120), 34.0], [Vector2(320, 1120), Vector2(420, 1205), 34.0],
	[Vector2(420, 1205), Vector2(1000, 1215), 36.0], [Vector2(1000, 1215), Vector2(1180, 1250), 40.0], [Vector2(1180, 1250), Vector2(1166, 1840), 40.0], [Vector2(1166, 1840), Vector2(1194, 1884), 40.0], [Vector2(1194, 1884), Vector2(1180, 1975), 42.0]]

func build_roads() -> void:
	chunk_rev += 1
	road_cells.clear(); lane_cells.clear()
	for e in EDGES:
		var a: Vector2 = NODES[e[0]]
		var b: Vector2 = NODES[e[1]]
		var steps: int = int(a.distance_to(b) / 12.0) + 1
		var rrad: float = 38.0 if lx_main_edge(e) else 34.0
		for i in steps + 1:
			var p: Vector2 = a.lerp(b, float(i) / float(steps))
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)) + dy)
					if p.distance_to(Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)) <= rrad: road_cells[cell] = true
	# the road from the village gate north of the plaza, and south through the town gate to the Descent
	for p0 in [[Vector2(1180, 1904), Vector2(1180, 2065)], [Vector2(1280, 3494), Vector2(1280, 3610)]]:
		var stp: int = int(p0[0].distance_to(p0[1]) / 12.0) + 1
		for i in stp + 1:
			var p: Vector2 = p0[0].lerp(p0[1], float(i) / float(stp))
			for dx in range(-2, 3):
				var cell := Vector2i(int(floor(p.x / 32.0)) + dx, int(floor(p.y / 32.0)))
				road_cells[cell] = true
	# small plazas: around the well, the notice board and each door
	for pl in [[Vector2(900, 2360), 70.0], [Vector2(1560, 2364), 70.0], [Vector2(2074, 2462), 70.0], [Vector2(515, 2620), 60.0], [Vector2(2010, 2730), 60.0], [MUSEUM_DOOR + Vector2(0, 20), 60.0]]:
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
	lx_roads()
	# dirt lanes from the village to the pond shore and round the market
	for ln in [[Vector2(190, 2100), Vector2(300, 2100)]]:   # the Seed House path onto North Lane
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
		Rect2(508, 746, 104, 34),             # shipping bin
		Rect2(426, 694, 48, 30),              # storage chest
		Rect2(TWALL.position.x, TWALL.position.y, 64, 420), Rect2(TWALL.position.x, 956, 64, 394),   # the temple's west wall, either side of its gate
		# (the wood east of the farm: world_acre.gd)
		Rect2(544, 384, 224, 96), Rect2(864, 384, 224, 96),   # farm terrace cliff face (ramp gap between)
		# town wall along the south, open at the Cinder Stair road and (v0.55) at the Harbour Road out of Brookside
		Rect2(0, 3576, 1206, 34), Rect2(1354, 3576, 1476, 34), Rect2(2970, 3576, HB_OPEN.x - 2970.0, 34),      # (and v3.1: at the end of Garden Lane) Rect2(HB_OPEN.y, 3576, W - HB_OPEN.y, 34),
		Rect2(CMAP.position.x, CINDER_Y0, CIN_X0 - CMAP.position.x, H - CINDER_Y0), Rect2(CIN_X1, CINDER_Y0, CMAP.end.x - CIN_X1, H - CINDER_Y0),   # the ravine walls
		Rect2(CMAP.position.x, CIN_END, CMAP.size.x, H - CIN_END), Rect2(CMAP.position.x, 3560, CMAP.size.x, 60),   # the lip of the lava lake below the Gate Court, and the gate shut behind you
		Rect2(0, LOW_Y1, HB_X0, H - LOW_Y1), Rect2(3192, 3610, HB_X0 - 3192.0, 226), Rect2(3192, 3968, HB_X0 - 3192.0, 440),   # below Lower Town, and the wood on its east side either side of the lane to the river
		Rect2(0, BAND_Y0, W, BAND_Y1 - BAND_Y0),   # forest wall: farm and village are separate areas, joined by two gates
	]
	for pi in int(G.s.get("ranch", 0)) + 1:
		var pr: Rect2 = PENS[pi]
		solids.append_array([Rect2(pr.position.x, pr.position.y - 4, pr.size.x, 8), Rect2(pr.position.x, pr.end.y - 4, pr.size.x, 8),
			Rect2(pr.end.x - 4, pr.position.y, 8, pr.size.y),
			Rect2(pr.position.x - 4, pr.position.y, 8, 72), Rect2(pr.position.x - 4, pr.position.y + 132, 8, 68)])
	for b in BUILD:
		if bld_up(b): solids.append(bld_rect(b, bat(b)))
	solids.append_array(lx_solids())
	rebuild_fences()
	rounds = [[WELL + Vector2(0, -36), 30.0], [FOUNTAINS[0], 46.0], [FOUNTAINS[1], 46.0], [POND, 110.0], [GATE + Vector2(-70, 0), 20.0], [GATE + Vector2(70, 0), 20.0]]
	# trees: ring the wilds and edges, deterministic
	trees.clear()
	for i in 140:
		# (laid out on the v0.55 map, then carried to where that ground is now)
		var x := 40.0 + fmod(float(i) * 197.0 + hash_f(i, 3) * 90.0, 3440.0)
		var y := 340.0 + fmod(float(i) * 83.0 + hash_f(i, 7) * 200.0, 2250.0)
		var v := map57(old_map(Vector2(x, y)))
		if _tree_ok(v): trees.append(v)
	# v0.56: a scatter of lone trees over the new east and south fields
	for i in 40:
		var v2 := Vector2(1900.0 + hash_f(i, 61) * 880.0, 340.0 + hash_f(i, 67) * 1440.0)
		if v2.x < 1880.0 and v2.y < 1265.0: continue
		if _tree_ok(v2) and lx_tree_ok(v2): trees.append(v2)
	for t in trees:
		rounds.append([t + Vector2(0, 8), 16.0])
	for pr in CINDER_PROPS:
		rounds.append([pr.at + Vector2(0, -6), 14.0])
	for bz in BRAZIERS: rounds.append([bz, 14.0])
	rounds.append_array(lava_solid())
	rounds.append_array(lx_rounds())

# v0.56 grew the farm 29 tiles east and 17 south: a point on the v0.55 map, where that ground is now
func old_map(v: Vector2) -> Vector2:
	if v.y >= 1265.0: return v + Vector2(0, 544)
	if v.x >= 1880.0: return v + Vector2(928, 0)
	return v

# v0.57 grew the village to 100x52 and Brookside to 48x44: a point on the v0.56 map, where that ground is now
# (tools/warp_v057.py is the same rule)
func map57(v: Vector2) -> Vector2:
	if v.y < 1904.0: return v
	if v.y >= 2840.0: return Vector2(v.x + 992.0 if v.x >= 2240.0 else v.x, v.y + 736.0)
	var ny := 1904.0 + (v.y - 1904.0) * (1672.0 / 936.0)
	if v.x >= 2290.0: return Vector2(v.x + 992.0 if v.x < 2470.0 else 3462.0 + (v.x - 2470.0) * 1.536, ny)
	return Vector2(v.x if v.x < 1180.0 else 1180.0 + (v.x - 1180.0) * (2095.0 / 1110.0), ny)

func _tree_ok(v: Vector2) -> bool:
	if not lx_tree_ok(v): return false
	var tc := cell_of(v)
	for ddx in range(-1, 2):
		for ddy in range(-1, 2):
			if lane_cells.has(tc + Vector2i(ddx, ddy)) or road_cells.has(tc + Vector2i(ddx, ddy)): return false
	if Rect2(500, 320, 620, 190).has_point(v): return false          # terrace
	if Rect2(200, 340, 1100, 840).has_point(v): return false         # farm
	if Rect2(1150, 1100, 260, 1000).has_point(v): return false        # road
	if Rect2(300, 1844, 2952, 1736).has_point(v): return false       # village
	if v.y > CINDER_Y0 - 40.0: return false
	for c in CIRCLES:
		if v.distance_to(c) < 190: return false
	if Rect2(1300, 440, 400, 330).has_point(v): return false         # meadow
	if Rect2(1260, 760, 480, 330).has_point(v): return false         # animal pen
	if Rect2(1150, 300, 260, 120).has_point(v): return false
	if v.x > FARM_X1 - 50.0 and v.y < 1844.0: return false
	if v.distance_to(GLADE_DOOR + Vector2(0, 30)) < 120.0: return false      # not in the mouth of the arch
	if Rect2(1080, 3565, 400, 145).has_point(v): return false         # town south gate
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

var too_long := {}      # (tests) what's been said that wouldn't fit where it's written: the words -> where
func fits_in(what: String, t: String, w: float, sz: int, lines: int = 1) -> void:
	if t == "" or too_long.has(t): return
	var f: Font = ThemeDB.fallback_font
	if lines == 1:
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(sz, Art.TEXT_MIN)).x > w + 1.0: too_long[t] = what
	elif f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, sz).y > f.get_height(sz) * float(lines) + 1.0: too_long[t] = what
func toast(t: String, d: float = 2.5) -> void:
	if test_mode or soak: fits_in("banner", t, BANNER_W, 17, 4)
	if toast_t > 0.8 and toast_s.length() > LONG_S and t.length() <= LONG_S and not test_mode:      # there's a lot to read up there: this waits its turn
		if t != toast_s and not G.msgs.has(t) and G.msgs.size() < 4: G.msgs.append(t)
		return
	toast_s = t; toast_t = maxf(d, 1.2 + float(t.length()) / 17.0)      # (long enough to read it)
# the banner across the top (v4.9): under your goal, between the clock and what you've pinned, and as many lines as it takes. Something else already
# up there (the tutorial, a packet to hand out) moves it down
const BANNER_W := 600.0
const LONG_S := 90
func banner_y() -> float: return 170.0 if card_up() else 54.0
func banner_rect(f: Font) -> Rect2:
	var z: int = Art.big_sz(17); var w: float = minf(Art.tw(f, toast_s, 17) + 4.0, BANNER_W)
	return Rect2(640.0 - w * 0.5 - 20.0, banner_y(), w + 40.0, f.get_multiline_string_size(toast_s, HORIZONTAL_ALIGNMENT_CENTER, w, z).y + 22.0)

func blocked(p: Vector2) -> bool:
	if room != "": return room_blocked(p)
	return out_blocked(p)

func out_blocked(p: Vector2) -> bool:
	if p.x < 56 or (p.x > W - 56 and p.x < TMAP.position.x) or p.y < 24 or p.y > H - 112: return true
	for r in solids:
		if r.grow(12).has_point(p): return true
	if not flying and fence_cells.has(cell_of(p)): return true
	if not flying and lx_blocked(p): return true
	if not flying:
		for c in rounds:
			if p.distance_to(c[0]) < c[1] + 12.0: return true
		for c in deco_rounds:
			if p.distance_to(c[0]) < c[1] + 8.0: return true
	return false

# ---------------------------------------------------------------- npc helpers
# v0.62: everyone has a front door, somewhere to work and somewhere to be in the evening, and walks between them.
# A villager is in exactly one place: at work (the room there shows them), at home (their cottage does), at the
# market stall, or out on the roads where you can meet them. Words, chats and the week's gatherings: folk.gd (Fk)
const NPC_WALK := 64.0

# how far through the day they are: "work", "home", "stall" or "out"
func npc_at(id: String) -> String:
	if npcs.is_empty(): npc_init()
	if vx_npc_away(id): return "stall"
	if not npcs.has(id): return "work"
	var n: Dictionary = npcs[id]
	if not n.path.is_empty(): return "out"
	if String(n.at) == String(WORK.get(id, "")): return "work"
	if String(n.at) == npc_home(id): return "home"
	return "out"

func npc_here(id: String) -> bool: return npc_at(id) == "out"

func npc_home(id: String) -> String: return "door_e" if id == "ashe" else "h_" + id

# is this room's own person in it? After hours a friend has come down to open up for you, so they are
func room_staffed(r: String) -> bool:
	if not ROOMS.has(r) or not ROOMS[r].has("npc"): return false
	if SHOP_HOURS.has(r) and not shop_open(r): return true
	return npc_at(String(ROOMS[r].npc)) == "work" or shot_in == String(ROOMS[r].npc)
var shot_in := ""      # shots: whoever's made to stay in

# the person at the counter, or the note they leave when they're out: the shop still sells, on trust
func person_target(id: String, pos: Vector2, r: float) -> Dictionary:
	if room_staffed(room): return {"id": "npc:" + id, "pos": pos, "r": r, "label": "Talk to %s" % G.NPCS[id].n}
	return {"id": "note:" + id, "pos": pos, "r": r, "label": "%s is %s: read the note" % [npc_short(id), npc_whereabouts(id)]}

func npc_short(id: String) -> String:
	var w: PackedStringArray = String(G.NPCS[id].n).split(" ")
	return w[1] if id in ["ashe", "pip"] else w[0]

const PLACE := {"plaza": "at the plaza", "board": "by the notice board", "wellS": "by the well", "wellW": "by the well", "wellE": "by the well", "pond": "at Pond Green",
	"hg": "on Hall Green", "inn": "in the Last Lamp", "elA": "on the west street", "bank": "on the river bank", "bridge": "at the bridge", "gdn": "on Garden Lane", "meadow": "over the river in Brookside",
	"qmid": "along the quay", "qend": "by the boat at Lantern Quay", "shack": "at the shack", "h_tolly": "at the shack"}

func npc_whereabouts(id: String) -> String:
	var at := npc_at(id)
	if at == "stall": return "minding the market stall"
	var g: String = npc_goal(id)
	if g == npc_home(id): return "at home" if at == "home" else "off home for the night"
	if g == String(WORK.get(id, "")): return "on the way in"
	return String(PLACE.get(g, "out and about"))

const AT_WORK := {"marta": "in the market", "brann": "at the smithy", "wick": "at the healer's house", "ashe": "at home, in the elder's house", "fenn": "in the Curator's Hall",
	"bree": "at the companion stable", "wren": "in Greenwood Glade", "pip": "at the Adventurers' Guild", "odo": "in the Harbour Lantern"}

# when they're next due at work, in hours; -1 if not today
func npc_due(id: String) -> float:
	var t: float = float(G.s.time) if npc_at(id) != "stall" else 17.0
	while t < 21.0:
		if npc_goal_at(id, t) == String(WORK.get(id, "")): return t
		t += 0.25
	return -1.0

const NODES := {"gate": Vector2(1180, 2065), "plaza": Vector2(1180, 2350), "door_m": Vector2(900, 2372), "door_s": Vector2(1560, 2376), "door_h": Vector2(2074, 2470), "door_e": Vector2(515, 2640),
	"elA": Vector2(990, 2640), "board": Vector2(1110, 2436), "wellW": Vector2(1150, 2520), "wellS": Vector2(1240, 2600), "wellE": Vector2(1330, 2520),
	"pond": Vector2(2010, 2730), "south": Vector2(1280, 3494), "sC": Vector2(1280, 3170), "eA": Vector2(1820, 2500), "eB": Vector2(2900, 2500),
	"nC": Vector2(1180, 2100), "nW": Vector2(300, 2100), "nE": Vector2(2560, 2100), "gW": Vector2(300, 3170), "gE": Vector2(2900, 3170), "hg": Vector2(700, 2640), "wW": Vector2(300, 2640),
	"sk": Vector2(2760, 2505), "skb": Vector2(2760, 2866), "shack": Vector2(2600, 2866),
	# v0.62: front doors, the museum, and the walks out to the river, Brookside and the harbour
	"h_fenn": Vector2(471, 2098), "h_marta": Vector2(1890, 2098), "h_bree": Vector2(2424, 2098), "h_wren": Vector2(404, 3148), "h_brann": Vector2(844, 3148), "h_odo": Vector2(1751, 3148),
	"h_wick": Vector2(2132, 3148), "h_pip": Vector2(2630, 3148), "h_tolly": Vector2(2560, 2876), "door_f": Vector2(880, 2754), "gdn": Vector2(640, 3172),
	"bank": Vector2(3340, 2660), "bridge": Vector2(3402, 2515), "lane": Vector2(3856, 2608), "meadow": Vector2(4061, 2700), "hr": Vector2(3776, 3360), "hr1": Vector2(3634, 3476), "hr2": Vector2(3582, 3700), "hr3": Vector2(3618, 3880), "hr4": Vector2(3680, 4060),
	"og": Vector2(1280, 3690), "low": Vector2(1280, 3936), "lowS": Vector2(1280, 4340), "lowW": Vector2(400, 3936), "innx": Vector2(1640, 3936), "lowE": Vector2(2900, 3936), "lbr": Vector2(3496, 3928), "fgr": Vector2(760, 3936), "inn": Vector2(1640, 3902),
	"hr5": Vector2(3790, 4270), "door_o": Vector2(3952, 4392), "qpier": Vector2(3952, 4290), "qmid": Vector2(4400, 4276), "qjet": Vector2(4656, 4290), "qend": Vector2(4656, 4380)}
# the spine (gate - plaza - square - south), Trade Row, the Square, the west street to Hall Green, the east high street
# past the Healer to the bridge, North Lane, Garden Lane, and the path round Pond Green. Each of these is a drawn road
const EDGES := [["gate", "nC"], ["nC", "plaza"], ["plaza", "door_m"], ["plaza", "door_s"], ["plaza", "board"], ["board", "wellW"],
	["wellW", "wellS"], ["wellS", "wellE"], ["wellE", "eA"], ["eA", "door_h"], ["door_h", "sk"], ["sk", "eB"], ["sk", "skb"], ["skb", "shack"], ["eA", "pond"],
	["wellW", "elA"], ["elA", "hg"], ["hg", "door_e"], ["door_e", "wW"], ["wW", "nW"], ["wW", "gW"], ["wellS", "sC"], ["sC", "south"],
	["sC", "gW"], ["sC", "gE"], ["nC", "nW"], ["nC", "nE"], ["eB", "gE"],
	["south", "og"], ["og", "low"], ["low", "lowS"], ["low", "fgr"], ["fgr", "lowW"], ["low", "innx"], ["innx", "lowE"], ["gE", "lowE"]]
# ways they walk that aren't roads of their own (along a lane to a front door, over the bridge)
const WALKS := [["innx", "inn"], ["lowE", "lbr"], ["lbr", "hr3"], ["nW", "h_fenn"], ["h_fenn", "nC"], ["nC", "h_marta"], ["h_marta", "h_bree"], ["h_bree", "nE"], ["gW", "h_wren"], ["h_wren", "gdn"], ["gdn", "h_brann"], ["h_brann", "sC"],
	["sC", "h_odo"], ["h_odo", "h_wick"], ["h_wick", "h_pip"], ["h_pip", "gE"], ["shack", "h_tolly"], ["hg", "door_f"], ["elA", "door_f"], ["eB", "bridge"], ["bridge", "lane"], ["lane", "meadow"],
	["eB", "bank"], ["lane", "hr"], ["hr", "hr1"], ["hr1", "hr2"], ["hr2", "hr3"], ["hr3", "hr4"], ["hr4", "hr5"], ["hr5", "qpier"], ["qpier", "door_o"], ["qpier", "qmid"], ["qmid", "qjet"], ["qjet", "qend"]]
# where each of them works: at the end of the walk there, they're indoors. Bree, Wren and Pip work out past the gate
const WORK := {"marta": "door_m", "brann": "door_s", "wick": "door_h", "ashe": "door_e", "fenn": "door_f", "bree": "gate", "wren": "gate", "pip": "gate", "odo": "door_o"}
const ROUTINE := {
	"marta": [[6.5, "door_m"], [11.0, "plaza"], [13.5, "door_m"], [17.0, "wellW"], [19.0, "board"], [20.5, "h_marta"]],
	"brann": [[6.6, "door_s"], [12.0, "board"], [14.0, "door_s"], [17.0, "wellE"], [18.6, "inn"], [20.6, "h_brann"]],
	"wick": [[6.8, "door_h"], [10.0, "wellS"], [11.4, "hg"], [13.0, "door_h"], [15.5, "gdn"], [17.0, "plaza"], [20.4, "h_wick"]],
	"tolly": [[6.3, "shack"], [9.5, "pond"], [12.5, "bank"], [15.0, "wellE"], [17.6, "inn"], [20.8, "h_tolly"]],   # v0.58: mornings at his shack
	"ashe": [[6.5, "door_e"], [8.0, "plaza"], [13.0, "wellW"], [16.0, "board"], [18.5, "wellS"], [20.5, "door_e"]],
	"fenn": [[6.9, "door_f"], [10.5, "hg"], [11.7, "door_f"], [14.2, "elA"], [15.4, "door_f"], [17.5, "wellE"], [19.2, "elA"], [20.4, "h_fenn"]],
	"bree": [[6.4, "gate"], [12.4, "plaza"], [14.0, "gate"], [17.4, "pond"], [19.3, "wellS"], [20.5, "h_bree"]],
	"wren": [[6.7, "gate"], [9.6, "gdn"], [11.6, "gate"], [16.4, "wellW"], [18.5, "hg"], [20.3, "h_wren"]],
	"odo": [[6.2, "door_o"], [7.8, "qmid"], [10.0, "door_o"], [13.6, "qend"], [15.2, "door_o"], [17.2, "inn"], [20.5, "h_odo"]],
	"pip": [[6.6, "gate"], [14.4, "board"], [15.8, "gate"], [18.0, "board"], [19.0, "inn"], [20.7, "h_pip"]],
}
var npcs := {}

const FAIR_SPOT := {"ashe": "plaza", "marta": "wellW", "brann": "wellE", "wick": "board", "tolly": "wellS", "fenn": "wellS", "bree": "plaza", "wren": "wellW", "odo": "wellE", "pip": "board"}
const REST_DAY := {"marta": 3, "brann": 5}      # day of the week (day % 7) the shopkeeper takes off
const REST_ROUTINE := {
	"marta": [[8.0, "pond"], [13.0, "wellS"], [16.5, "board"], [18.5, "hg"], [20.5, "h_marta"]],
	"brann": [[8.5, "wellW"], [12.5, "plaza"], [15.5, "pond"], [17.8, "wellE"], [20.6, "h_brann"]],
}

func is_rest_day(id: String) -> bool:
	return REST_DAY.has(id) and int(G.s.day) % 7 == int(REST_DAY[id])

func npc_goal(id: String) -> String: return npc_goal_at(id, float(G.s.time))

# where each villager means to be: bed > festival > bad weather > own birthday > a gathering > day off > normal routine
func npc_goal_at(id: String, t: float) -> String:
	if t < 6.0 or t >= 21.0: return npc_home(id)
	if G.is_fair() and t >= 10.0 and t < 17.0: return FAIR_SPOT[id]
	# a storm keeps them in. In the rain they go out for the middle of the day and the walk home; snow doesn't stop anybody (v4.7: all three
	# used to, so the village stood empty two days in five all winter, and nobody ever said their hello for the rain or the snow)
	var wx: int = int(G.s.wx)
	if t >= 7.0 and (wx == 2 or (wx == 1 and not (t >= 11.5 and t < 13.6) and not (t >= 16.8 and t < 19.0))): return npc_home(id) if t >= 19.0 else String(WORK.get(id, "pond"))
	if G.is_bday(id) and t >= 12.0 and t < 16.0: return "plaza"
	var gt: Dictionary = Fk.gather_today()
	if not gt.is_empty() and id in gt.who and t >= float(gt.t[0]) - 0.4 and t < float(gt.t[1]): return String(gt.at)
	if wx != 1 and not is_rest_day(id):
		var cl: String = Fk.call_for(id, t); if cl != "": return cl
	var rt: Array = REST_ROUTINE[id] if is_rest_day(id) else ROUTINE[id]
	var goal: String = npc_home(id)
	for st in rt:
		if t >= float(st[0]): goal = st[1]
	return goal

# what a villager is up to, for the little activity cue over their head
func npc_activity(id: String) -> String:
	if not npcs.has(id) or npcs[id].moving or not npcs[id].path.is_empty(): return ""
	var g: String = String(npcs[id].at)
	if g == "bank" or (g == "pond" and id in ["tolly", "odo"]): return "fish"
	if String(npcs[id].get("mate", "")) != "": return "chat"
	return ""

# the shortest way along the roads, as node names
func node_names(a: String, b: String) -> Array:
	var dist := {a: 0.0}
	var prev := {a: ""}
	var open: Array = [a]
	while not open.is_empty():
		var bi := 0
		for i in open.size(): if float(dist[open[i]]) < float(dist[open[bi]]): bi = i
		var cur: String = open.pop_at(bi)
		if cur == b: break
		for es in [EDGES, WALKS]:
			for e in es:
				var nx: String = String(e[1]) if e[0] == cur else (String(e[0]) if e[1] == cur else "")
				if nx == "": continue
				var d: float = float(dist[cur]) + Vector2(NODES[cur]).distance_to(NODES[nx])
				if not dist.has(nx) or d < float(dist[nx]) - 0.01:
					dist[nx] = d; prev[nx] = cur
					if not open.has(nx): open.append(nx)
	var out: Array = []
	var c: String = b
	while c != "" and prev.has(c): out.push_front(c); c = prev[c]
	return out

# the spot a villager stands on at a node: a circle of places, their own if it's free, so nobody stands in anybody
# stopping here, somebody'd be out of sight: behind the well, the notice board, the trees on the high street, the birch by the pond or the hull on
# the quay. `world.tscn -- --lost` finds these from what's really drawn; run it if you put something new near a place people stop
const HIDES := [Rect2(1182, 2360, 116, 134), Rect2(1052, 2362, 96, 56), Rect2(1118, 2222, 152, 100), Rect2(1824, 2702, 112, 84), Rect2(4650, 4330, 150, 60)]
func hides(p: Vector2) -> bool:
	for r in HIDES: if r.has_point(p): return true
	return false
func npc_stand(id: String, node: String) -> Vector2:
	var c: Vector2 = NODES[node]
	if node == String(WORK.get(id, "")) or node.begins_with("h_") or node == "shack": return c
	if npcs.has(id) and String(npcs[id].get("spot_at", "")) == node: return npcs[id].spot
	if node == "bank": return c + Vector2(0, {"tolly": 0, "odo": -52, "wick": 52}.get(id, 100))
	var i: int = G.NPCS.keys().find(id)
	var gt: Dictionary = Fk.gather_today()
	if not gt.is_empty() and String(gt.at) == node and id in gt.who: i = int(round(float((gt.who as Array).find(id)) / float((gt.who as Array).size()) * 10.0))
	var best := c
	for r in [1.0, 0.7]:
		for k in 10:
			var ang: float = float((i + k) % 10) / 10.0 * TAU + 0.35
			var p: Vector2 = c + Vector2(cos(ang) * 96.0, sin(ang) * 66.0) * r
			if out_blocked(p) or hides(p): continue      # (not where you'd never find them)
			var free := true
			for o in npcs: if o != id and String(npcs[o].get("spot_at", "")) != "" and p.distance_to(npcs[o].spot) < 44.0: free = false
			if free: return p
			best = p
	return best

func npc_claim(id: String, g: String) -> void:
	npcs[id].spot_at = ""
	var p: Vector2 = npc_stand(id, g)
	npcs[id].spot = p; npcs[id].spot_at = g

func npc_put(id: String, g: String) -> void:
	npcs[id] = {"pos": Vector2.ZERO, "goal": g, "at": g, "path": [], "face": Vector2.DOWN, "moving": false, "mate": "", "spot": Vector2.ZERO, "spot_at": "", "hold": 5.0}
	npc_claim(id, g)
	npcs[id].pos = npcs[id].spot

func npc_init() -> void:
	npc_day = int(G.s.day)
	npcs.clear()
	for id in ROUTINE: npc_put(id, npc_goal(id))

var npc_day := -1
var npc_greeted := {}     # id -> day greeted
var npc_bub := {}         # id -> {"s": text, "t": seconds left}
# Passing greetings, picked by how well they know you: a nod, then something friendlier, then
# something that assumes you'll be back. Every villager needs an entry or the bubble code has
# nothing to say for them.
const GREET := {
	"ashe": ["Mind the stair, it's worn.", "There you are. Lamps are behaving.", "Come up for tea when you've a minute. I'll pretend I wasn't waiting."],
	"marta": ["Seed's fresh in.", "Back again? Kettle's on.", "I kept something by for you. Don't let on."],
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
	if room != "" or npc_bub.has(id) or int(npc_greeted.get(id, -1)) == int(G.s.day) or not npc_here(id): return
	if P.pos.distance_to(n.pos) < 130.0 and G.hearts(id) >= 2 and GREET.has(id):
		npc_greeted[id] = int(G.s.day)
		var lines: Array = GREET[id]
		var txt: String = lines[0] if G.hearts(id) < 4 else (lines[1] if G.hearts(id) < 8 else lines[2])
		var hl: String = Fk.hail(id)
		if hl != "" and int(G.s.day) % 2 == 0: txt = hl      # every other day they've an eye on the weather or the hour
		if G.is_bday(id): txt = "It's my birthday today!"
		elif G.is_fair(): txt = "Happy Lantern Fair!"
		npc_bub[id] = {"s": txt, "t": 4.0}

func npc_tick(dt: float) -> void:
	if npcs.is_empty() or npc_day != int(G.s.day): npc_init()
	for id in npcs:
		var n: Dictionary = npcs[id]
		var g: String = npc_goal(id)
		if g != n.goal:
			n.goal = g
			var names: Array = node_names(String(n.at), g)
			if names.size() > 1 and String(n.at) != "": names.pop_front()      # already standing at the first one
			n.path = names
			npc_claim(id, g)
		n.moving = false
		npc_greet_tick(id, n, dt)
		if npc_at(id) == "stall": n.pos = NODES["plaza"]; n.at = "plaza"; n.path = []; n.goal = "plaza"; continue
		# stops to face you when you come close; on the way somewhere they'll give you a few seconds and then get on
		var near: float = P.pos.distance_to(n.pos) if room == "" else 1e9
		if near > 130.0: n.hold = 5.0
		if near < 70.0 and npc_here(id) and (n.path.is_empty() or float(n.hold) > 0.0):
			n.hold = float(n.hold) - dt
			n.face = (P.pos - n.pos).normalized()
			continue
		if not n.path.is_empty():
			var last: bool = n.path.size() == 1
			var tgt: Vector2 = npc_stand(id, String(n.path[0])) if last else NODES[n.path[0]]
			var d: Vector2 = tgt - n.pos
			if d.length() < 6.0: n.at = String(n.path.pop_front())
			else: n.pos += d.normalized() * minf(NPC_WALK * dt, d.length()); n.face = d.normalized(); n.moving = true
			# nobody is still walking the lanes at midnight
			if float(G.s.time) >= 22.5 or float(G.s.time) < 5.0: npc_put(id, g)
		else: npc_idle(id, n)

# idle at their stop: turned to whoever is there to talk to, otherwise a slow look-around
func npc_idle(id: String, n: Dictionary) -> void:
	n.mate = ""
	if npc_at(id) != "out": return
	var act: String = npc_activity(id)
	if act == "fish": n.face = Vector2.RIGHT if String(n.at) == "bank" else (POND - n.pos).normalized(); return
	var gt: Dictionary = Fk.gather_now()
	if not gt.is_empty() and String(gt.at) == String(n.at) and id in gt.who:
		n.face = (Vector2(NODES[n.at]) - n.pos).normalized()
		for o in gt.who: if o != id and npc_here(o) and npcs[o].path.is_empty(): n.mate = o
		return
	var bd := 220.0
	for o in npcs:
		if o == id or not npcs[o].path.is_empty() or String(npcs[o].at) != String(n.at) or not npc_here(o): continue
		var d: float = n.pos.distance_to(npcs[o].pos)
		if d < bd: bd = d; n.mate = o
	if n.mate != "": n.face = (npcs[n.mate].pos - n.pos).normalized(); return
	var off: float = hash_f(id.hash() & 0xffff, 7) * 8.0
	n.face = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT][int(Time.get_ticks_msec() / 2600.0 + off) % 4]

func npc_nearest() -> String:
	var best := ""
	var bd := 1e9
	for id in npcs:
		var d: float = P.pos.distance_to(npcs[id].pos)
		if d < bd and npc_here(id): bd = d; best = id
	return best

func npc_spot(id: String) -> Vector2: return npc_pos(id) if npc_here(id) else Vector2.INF      # where you can see them, if you can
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

# v0.60: at five hearts a shopkeeper opens up for you after hours (their day off is still their day off)
func shop_key(rn: String) -> bool:
	return SHOP_HOURS.has(rn) and not is_rest_day(String(ROOMS[rn].npc)) and G.hearts(String(ROOMS[rn].npc)) >= 5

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
# plot keys are "x,y": parsed once each, not every frame for every plot
var _pk_cache := {}
func pk_xy(k: String) -> Vector2i:
	var v = _pk_cache.get(k)
	if v == null:
		var xy: PackedStringArray = k.split(",")
		v = Vector2i(int(xy[0]), int(xy[1]))
		_pk_cache[k] = v
	return v

# whether open grass can be tilled is asked for 49 squares a frame while the hoe is out; the answer
# only changes when decor, buildings or the roads do
var _pgo_cache := {}
var _pgo_sig := ""
func plot_ground_ok(c: Vector2i) -> bool:
	var sg := "%d|%d|%d|%s" % [G.s.decor.size(), chunk_rev, G.s.flags.size(), room]
	if sg != _pgo_sig: _pgo_sig = sg; _pgo_cache.clear()
	var hit = _pgo_cache.get(c)
	if hit != null: return hit
	var ok := _plot_ground_ok(c)
	_pgo_cache[c] = ok
	return ok

func _plot_ground_ok(c: Vector2i) -> bool:
	var ctr := plot_center(c)
	if room != "" or area_of(ctr) != "farm": return false
	if ctr.y < 520.0 or ctr.y > BAND_Y0 - 80.0 or ctr.x < 90.0 or ctr.x > FARM_X1 - 80.0: return false    # v0.56: a headland left along the hedge and the east wood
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
	list.append({"id": "house", "pos": HOUSE_DOOR, "r": 70.0, "label": "Go inside"})
	for rn in ["market", "smith", "healer", "elder"]:
		var open_lbl: String = "Go into the %s" % ROOMS[rn].n
		if SHOP_HOURS.has(rn) and not shop_open(rn) and shop_key(rn): open_lbl = "Knock  (%s opens up for a friend)" % SHOP_NPC_NAME[rn]
		elif SHOP_HOURS.has(rn) and not shop_open(rn): open_lbl = ("%s is closed today" % ROOMS[rn].n.capitalize()) if is_rest_day(String(ROOMS[rn].npc)) else ("%s is closed (back %s)" % [ROOMS[rn].n.capitalize(), hfmt(SHOP_HOURS[rn].x)])
		list.append({"id": "door:" + rn, "pos": ROOM_DOORS[rn], "r": 60.0, "label": open_lbl})
	for bb in BUILD:
		var bid: String = String(bb.get("id", ""))
		if (bid == "barn" or bid == "stable") and bld_up(bb):
			list.append({"id": "door:" + bid, "pos": bat(bb) + Vector2(0, 30), "r": 70.0, "label": "Go into the %s" % ROOMS[bid].n})
	if G.fest_key() != "": list.append({"id": "vesper", "pos": FEST_POS + Vector2(92, 30), "r": 70.0, "label": "Vesper the travelling merchant"})
	if G.fest_key() != "": list.append({"id": "fest", "pos": fest_at(), "r": 90.0, "label": "%s stall%s" % [G.FEST[G.fest_key()].n, " (done)" if G.fest_done() else ""]})
	for bi in BRAZIERS.size():
		list.append({"id": "braz:%d" % bi, "pos": BRAZIERS[bi] + Vector2(0, 36), "r": 70.0, "label": ("The %s brazier burns" % G.EL_NAME[bi]) if G.braz_lit(bi) else ("Light the %s brazier" % G.EL_NAME[bi] if G.s.elems[bi] else "A cold brazier (wake the %s circle)" % G.EL_NAME[bi])})
	list.append({"id": "ruins", "pos": RUINS_POS, "r": 80.0, "label": "Sealed stone door" if not G.flag_get("c3_done") else "The Forge Ruins vault"})
	list.append({"id": "door:museum", "pos": MUSEUM_DOOR, "r": 70.0, "label": "Enter the Curator's Hall"})
	list.append({"id": "door:harbour", "pos": HARBOUR_DOOR, "r": 70.0, "label": "Walk out along the pier to the Harbour Lantern"})
	list.append({"id": "door:glade", "pos": GLADE_DOOR, "r": 70.0, "label": "Follow the deer path into the Greenwood Glade"})
	if G.pet_active() >= 0:
		list.append({"id": "petme", "pos": pet_pos, "r": 70.0, "label": "Pet %s" % G.pets()[G.pet_active()].name})
	var tn := trail_near()
	if tn >= 0 and (tn == 0 or G.flag_get("trail%d" % (tn - 1))): list.append({"id": "trail", "pos": TRAIL[tn], "r": 60.0, "label": "Something glints here"})
	list.append({"id": "chest", "pos": CHEST + Vector2(0, 14), "r": 60.0, "label": "Storage chest (%d/%d slots)" % [G.chest_used(), G.chest_cap()]})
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
			var lb: String = "Fill the %s" % mn.to_lower() if String(dc.get("in", "")) == "" else ("Collect the %s" % G.item_name(G.machine_out(G.MACHINES[dc.k], String(dc["in"]))).to_lower() if int(dc.get("days", 0)) <= 0 else "%s: %d day%s to go" % [mn, int(dc.days), "" if int(dc.days) == 1 else "s"])
			list.append({"id": "mc:%d" % di, "pos": Vector2(dc.x, dc.y), "r": 56.0, "label": lb})
		elif (tool_now() == "axe" and dc.k in DEB_AXE) or (tool_now() == "pick" and dc.k in DEB_PICK):
			list.append({"id": "deb:%d" % di, "pos": Vector2(dc.x, dc.y), "r": 56.0, "label": ("Chop the %s" if tool_now() == "axe" else "Break the %s") % G.DECOR[dc.k].n.to_lower()})
	list.append({"id": "pass", "pos": MINE_DOOR, "r": 90.0, "label": "Climb the steps to the mountain pass"})
	list.append({"id": "area:t", "pos": TGATE_F, "r": 90.0, "label": "East along the temple road"})
	list.append({"id": "area:tb", "pos": TGATE_T, "r": 90.0, "label": "Back along the road to the farm"})
	list.append({"id": "area:v", "pos": FARM_GATE, "r": 90.0, "label": "Walk down to Lanternrest village"})
	list.append({"id": "area:f", "pos": VIL_GATE, "r": 90.0, "label": "Walk up to Hearthfield farm"})
	list.append({"id": "area:c", "pos": CGATE_V, "r": 84.0, "label": "Through the Cinder Gate, down to the Descent"})
	list.append({"id": "area:cb", "pos": CGATE_C, "r": 80.0, "label": "Back up to the town"})
	list.append({"id": "gate", "pos": GATE, "r": 90.0, "label": "Descent gate" if G.s.ch1_done else "A sealed gate"})
	var osc: int = G.opet_scent()
	if osc >= 0 and pp.distance_to(OSPOTS[osc]) < 300.0:
		var pn: String = String(G.pets()[G.pet_active()].name)
		list.append({"id": "osec", "pos": OSPOTS[osc], "r": 62.0,
			"label": "%s is digging at something here" % pn if tool_now() in ["auto", "shovel"] else "%s is digging here (needs the shovel)" % pn})
	list.append({"id": "orchard", "pos": ORCHARD_DOOR, "r": 80.0, "label": "The Old Orchard"})
	list.append({"id": "fen", "pos": FEN_DOOR, "r": 80.0, "label": "The Hollow Fen" if G.wild_open("fen") else "The Hollow Fen  (the path is under water)"})
	vx_world_targets(list, pp)
	lx_targets(list, pp)
	var names := ["Ember", "Tide", "Gale", "Stone"]
	for i in 4:
		var done: bool = G.s.runes[i]
		var nm: String = names[i % 4]
		list.append({"id": "rune%d" % i, "pos": CIRCLES[i], "r": 80.0, "label": "%s circle (awake)" % nm if done else "Listen to the %s circle" % nm})
	if moon_pool_ready() and pp.distance_to(POND) < 200.0: list.append({"id": "moon", "pos": pp, "r": 400.0, "label": "The pond is glowing. Reach in."})
	for ck in G.CART_STOPS:
		var cp: Vector2 = G.CART_STOPS[ck].pos
		if pp.distance_to(cp) < 90.0:
			list.append({"id": "cart:" + ck, "pos": cp, "r": 80.0, "label": ("Mine cart: ride" if G.cart_built(ck) else "Build a cart stop (%d stone, %dg)" % [G.build_stone(G.CART_COST_STONE), G.CART_COST_GOLD])})
	if pp.distance_to(Vector2(4308, 812) + TO) < 110.0: list.append({"id": "statue", "pos": Vector2(4308, 812) + TO, "r": 90.0, "label": "The keeper at the end of the avenue"})
	list.append({"id": "well", "pos": WELL + Vector2(0, 64), "r": 64.0, "label": "Wishing well (10g)" if int(G.s.get("wish_day", -1)) != int(G.s.day) else "Wishing well"})
	list.append({"id": "fish", "pos": POND, "r": 168.0, "label": "Fish in the pond"})
	for i in G.s.herd.size():
		if i < apos.size() and int(G.s.herd[i].get("pen", 0)) != 3 and not vx_away(i): list.append({"id": "an:%d" % i, "pos": apos[i].pos, "r": 58.0, "label": animal_label(i)})
	if not dani_abed(): list.append({"id": "dani", "pos": dani.pos, "r": 70.0, "label": "Talk to Dani"})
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
			var need: String = plot_need(c)
			var pl2: String = plot_label(c)
			if need == "auto": pl2 += "  (switch to Auto)"
			elif need != "": pl2 += "  (needs the %s)" % TOOL_LBL[need].to_lower()
			best = {"id": "plot", "cell": c, "pos": PL + (Vector2(c) + Vector2(0.5, 0.5)) * PS, "label": pl2, "need": need}
	return best

# ---------------------------------------------------------------- interaction
func interact(t: Dictionary) -> void:
	if t.is_empty(): return
	var id: String = t.id
	if vx_owns(room) and vx_interact(id): return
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
			Sfx.play("cancel", -6.0)
			toast("The %s is no use on soil. Pick the hoe, can, sickle or Auto (Q/E)." % TOOL_LBL[tl].to_lower(), 1.8); return
		if want.has(tl) and want[tl] != pk:
			Sfx.play("cancel", -6.0)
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
		get_in_bed()
	elif id == "r:kitchen":
		kitchen_menu()
	elif id == "r:plans":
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
			toast("Shipped %d thing%s. The bin pays %dg at dawn.%s" % [n, "" if n == 1 else "s", g, "  (That's a lot of fish for one day. The first six fetch full price, then half.)" if G.fish_sold_today() > 6 else ""], 4.5)
	elif id == "pass":
		enter_pass()
	elif id == "area:t" or id == "area:tb":
		cross_temple(id == "area:t")
	elif id == "area:c" or id == "area:cb":
		travel(cross_cinder.bind(id == "area:c"), "down" if id == "area:c" else "up")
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
	elif id == "fen":
		if G.wild_open("fen"): enter_room("fen")
		else: toast("Black water, right over the path. Ashe says it falls back once the first temple circle wakes.", 3.0); Sfx.play("cancel")
	elif vx_world_interact(id): pass
	elif lx_interact(id): pass
	elif id == "gate":
		if not G.s.ch1_done:
			say_lines([{"who": "", "text": "The gate is sealed, and there is no keyhole in it."},
				{"who": "", "text": "Ashe said it himself: east of the farm, over the river, there is an old temple. Four circles stand in it. Wake the Ember circle and come back."}])
		else:
			var nxt2: int = int(G.s.descent_best) + 1
			var gu: String = ""
			if nxt2 % 5 == 0: gu = "  (Guardian: %s)" % G.BOSSES[clampi(nxt2 / 5 - 1, 0, 7)].n
			var its2: Array = [{"label": "Descend to floor %d%s  [%s]" % [nxt2, gu, G.realm(nxt2).n], "id": "n"}]
			if G.s.bosses >= 4:
				for li in 4: its2.append({"label": "Expedition: %s (%s)%s" % [G.LANDS[li].n, G.LANDS[li].boss, "  (done)" if G.flag_get("land_" + G.LANDS[li].id) else ""], "id": "land%d" % li})
			if G.s.descent_best > 0: its2.append({"label": "Repeat floor %d" % G.s.descent_best, "id": "r"})
			if G.flag_get("vow_seen"): its2.append({"label": "Vows  (%d kept)" % G.vows().size(), "id": "vow"})
			its2.append({"label": "Not now", "id": "no"})
			open_menu("The Descent", its2, func(i):
				if i == "n": go_fight("descent", nxt2)
				elif i == "r": go_fight("descent", int(G.s.descent_best))
				elif i == "vow": call_deferred("vow_menu")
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
		if apos.size() > ai: P.face = (Vector2(apos[ai].pos) - P.pos).normalized()
		start_act("pet", "", func(): animal_act(ai))
	elif id.begins_with("npc:"):
		npc_menu(id.substr(4))
	elif id.begins_with("note:"): npc_menu(id.substr(5), true)

func go_fight(mode_s: String, fl: int) -> void:
	if soak: return
	if not G.hostile_open():
		say_lines([{"who": "", "text": "Not yet. The wilds below are too dangerous until the first circle has answered. Wake the Ember circle in the Lost Temple, east of the farm."}]); return
	flying = false
	if Tr.busy(): return
	G.ret = here()
	G.s.pos = pos_arr()
	G.save()
	G.start_fight(mode_s, fl)
	Tr.scene("res://combat.tscn", "iris", hero_screen())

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
			say_lines(collect_lines()); return false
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

# what you haven't shipped or caught yet, a box for each kind and no more than twenty names in one
func collect_lines() -> Array:
	var out: Array = []; var col: Dictionary = G.s.get("col", {})
	for q in [["Crops", G.CROPS], ["Fish", G.FISH], ["From the animals", G.PRODUCTS]]:
		var miss: Array = q[1].keys().filter(func(k): return not col.has(k)).map(func(k): return String(k).replace("_", " "))
		if miss.is_empty(): continue
		for i in range(0, miss.size(), 20): out.append({"who": "", "text": "%s, %d still to find%s: %s." % [q[0], miss.size(), " (more)" if i > 0 else "", ", ".join(PackedStringArray(miss.slice(i, i + 20)))]})
	if out.is_empty(): return [{"who": "", "text": "Nothing left to find. Every crop, every fish and everything the animals give is in the book."}]
	if col.size() < 26: out.append({"who": "", "text": "There's gold for the 5th, the 10th, the 18th and the 26th thing in the book. You have %d." % col.size()})
	return out
func house_menu() -> void:
	var its: Array = []
	var ht: int = int(G.s.house)
	if ht < 2: its.append({"label": "Upgrade to %s  %dg" % [G.HOUSE_NAMES[ht + 1], G.house_upgrade_cost()], "id": "up"})
	if G.s.furn.size() > 0: its.append({"label": "Rearrange furniture", "id": "arr"})
	for k in G.FURN:
		var own: int = G.s.furn.count(k)
		its.append({"label": "%s  %dg   comfort +%d   (own %d)" % [G.FURN[k].n, G.FURN[k].cost, G.FURN[k].c, own], "id": k})
	its.append({"label": "Not yet", "id": "no"})
	open_menu("%s   comfort %d   energy %d" % [G.HOUSE_NAMES[ht], G.comfort(), G.max_en()], its, func(i):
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

func totem_menu() -> void: pass      # world_temple.gd

func build_menu() -> void:
	var its: Array = []
	its.append({"label": "Open the FARM EDITOR  (grid, palette, move and erase)", "id": "editor"})
	for k in G.MACHINES: its.append({"label": "Place a %s  %dg + %d ore  (makes %s)" % [G.MACHINES[k].n.to_lower(), G.MACHINES[k].cost, G.MACHINES[k].ore, G.MACHINES[k].word], "id": k})
	for k in G.LAY: its.append({"label": "Lay %s  %s each  (walk and hold Interact)" % [G.LAY[k].n.to_lower(), G.place_cost_text(G.LAY[k])], "id": "lay:" + k})
	for k in G.DECOR: if G.decor_known(k): its.append({"label": "Place %s  %s" % [G.DECOR[k].n, G.place_cost_text(G.DECOR[k])], "id": k})
	its.append({"label": "Move a placed piece", "id": "mv"})
	its.append({"label": "Remove nearest (refund half)", "id": "rm"})
	its.append({"label": "Done", "id": "done"})
	open_menu("Build   Gold: %d   Stone: %d   Placed: %d/80   Fence and path pieces: %d" % [G.s.gold, G.stone(), decor_count(), G.s.decor.size() - decor_count()], its, func(i):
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
				G.refund_place(dinfo(k0)); G.s.decor.remove_at(bi); rebuild_fences(); toast("Removed.", 1.0)
		elif decor_count() >= 80: toast("Too much decor already.", 1.4)
		elif G.MACHINES.has(i):
			var mc: Dictionary = G.MACHINES[i]
			if G.s.gold < int(mc.cost) or G.s.ore < int(mc.ore): toast("Needs %dg and %d ore." % [mc.cost, mc.ore], 1.5)
			else:
				var at2: Vector2 = (P.pos + P.face * 44.0).snapped(Vector2(8, 8))
				G.s.gold -= int(mc.cost); G.s.ore -= int(mc.ore); G.s.decor.append({"k": i, "x": at2.x, "y": at2.y, "in": "", "days": 0}); toast("%s placed. Walk up to it and press Interact." % mc.n, 2.0)
		elif not G.can_place(G.DECOR[i]): toast("Not enough %s." % ("stone" if G.DECOR[i].has("stone") else "gold"), 1.2)
		else:
			var at: Vector2 = (P.pos + P.face * 44.0).snapped(Vector2(8, 8))
			G.pay_place(G.DECOR[i]); G.s.decor.append({"k": i, "x": at.x, "y": at.y}); toast("%s placed." % G.DECOR[i].n, 1.2)
		call_deferred("build_menu")
		return false)

# ---- the bed (v2.2), the way Stardew does it. You walk onto the mattress from the side and it asks, once, if you want to
# sleep. Say no and you're simply in bed until you walk out of it. The morning starts there too, tucked in.
# Midnight's only a warning: every hour after it costs you a quarter of tomorrow's energy (G.sleep_k), and at 2am you drop.
const BED := Vector2(340, 400)      # the middle of its foot
const LATE := 24.0
const PASS_OUT := 26.0
var bed_asked := false
var fainted := false

func bed_key() -> String: return "fu_" + ["bed_g", "bed_fb", "dbed_r"][clampi(int(G.s.house), 0, 2)]
func bed_half() -> float: return Art.piece_size(bed_key()).x      # half its width on screen: it's drawn at twice its size
func bed_mattress() -> Rect2: return Rect2(BED.x - bed_half() + 2.0, BED.y - 82.0, bed_half() * 2.0 - 4.0, 48.0)
# your side of it: the middle of a single bed, the right of a double (the other side is Dani's)
func bed_at() -> Vector2: return Vector2(BED.x + (20.0 if int(G.s.house) == 2 else 0.0), BED.y - 69.0)
func in_bed() -> bool: return room == "house" and bed_mattress().has_point(P.pos)
func dani_abed() -> bool: return G.married() and int(G.s.house) == 2 and (float(G.s.time) >= 22.0 or float(G.s.time) < 7.0)

# the head and foot boards are solid, the sides aren't. Once you're in, you're up at the pillow end
func bed_blocked(p: Vector2) -> bool:
	var w: float = bed_half()
	if absf(p.x - BED.x) > w + 4.0: return false
	if p.y < BED.y - 82.0 or (p.y > BED.y - 34.0 and p.y < BED.y + 4.0): return true
	return in_bed() and p.y > BED.y - 62.0 and bed_mattress().has_point(p)

func bed_tick() -> void:
	if not in_bed():
		if bed_asked: bed_asked = false; G.s["abed"] = false
		return
	if not bed_asked: get_in_bed()

func get_in_bed() -> void:
	bed_asked = true
	P.pos = bed_at(); P.face = Vector2.DOWN; P.moving = false
	var late: String = "" if G.sleep_k() >= 1.0 else "  You'll wake with about %d%% energy." % int(round(G.sleep_k() * 100.0))
	open_menu("Go to sleep for the night?" + late, [{"label": "Yes", "id": "y"}, {"label": "No", "id": "n"}], func(i):
		if i == "y": start_sleep_in_bed()
		return false)
	menu_dy = 300.0

func start_sleep_in_bed() -> void:
	P.pos = bed_at(); P.face = Vector2.DOWN; bed_asked = true
	cs_on_done = sleep_now
	run_cs([
		{"t": "wait", "d": 0.25},
		{"t": "call", "f": func(): sleep_lump = true},
		{"t": "wait", "d": 1.5},
		{"t": "call", "f": func(): fade_to = 1.0},
		{"t": "wait", "d": 1.1},
	])

# 2am: down you go, wherever you are. In your own house nobody has to carry you, so it costs nothing but the energy
func pass_out() -> void:
	mounted = -1; flying = false; P.moving = false
	if test_mode or soak: collapse_now(); return
	cs_on_done = collapse_now
	run_cs([
		{"t": "wait", "d": 0.3},
		{"t": "call", "f": func(): sleep_lump = in_bed(); fainted = not sleep_lump},
		{"t": "wait", "d": 1.2},
		{"t": "call", "f": func(): fade_to = 1.0},
		{"t": "wait", "d": 1.1},
	])

func collapse_now() -> void:
	var home: bool = room == "house"
	var fee: int = G.collapse(home)
	wake_up()
	if not test_mode: toast("You nodded off at 2 AM. You wake up with half your energy." if home else "You passed out at 2 AM. Being carried home cost you %dg." % fee if fee > 0 else "You passed out at 2 AM. The Guild fetched you home on the good stretcher.", 4.5)

func sleep_now() -> void:
	G.new_day()
	wake_up()

func wake_in_bed() -> void:
	sleep_lump = false; fainted = false
	room = "house"; room_out = HOUSE_DOOR + Vector2(0, 40); P.pos = bed_at(); P.face = Vector2.DOWN
	bed_asked = true; G.s["abed"] = true

func wake_up() -> void:
	var ripe := 0
	for k in G.s.plots:
		var p: Dictionary = G.s.plots[k]
		if p.crop != "" and p.age >= G.CROPS[p.crop].days: ripe += 1
	room = ""; room_via = {}; wh = wmax(); flying = false; mounted = -1
	stock_wilds()
	forage_spawn()
	# wake up in bed, like a real morning
	wake_in_bed()
	fade = 1.0; fade_to = 0.0
	G.s.summary["ripe"] = ripe
	if G.wedding_due():
		G.wed()
		if not test_mode: call_deferred("wedding_cs"); autosave(); return
	if not test_mode:
		panel_kind = "summary"; mode = "panel"
	autosave()

# in bed: the hero's own sprite with the bed's own blanket drawn back over it, so only the head shows on the pillow
func draw_in_bed(tms: float) -> void:
	if dani_abed(): draw_sleeper("npc_dani", Vector2(BED.x - 20.0, bed_at().y + 8.0), float(G.s.time) >= 22.0 or sleep_lump)
	if in_bed(): draw_sleeper(G.look_sheet(), P.pos + Vector2(0, 8), sleep_lump)
	var a: Dictionary = Art.atlas[bed_key()]
	var w: float = float(a.r[2])
	draw_texture_rect_region(Art.tex(a.f), Rect2(BED.x - w, BED.y - float(a.r[3]) * 2.0 + 36.0, w * 2.0, float(a.r[3]) * 2.0 - 36.0), Rect2(a.r[0], float(a.r[1]) + 18.0, w, float(a.r[3]) - 18.0))
	if not sleep_lump: return
	for i in 3:
		var ph: float = fmod(tms / 1000.0 + float(i) * 0.6, 1.8)
		Art.ds(self, ThemeDB.fallback_font, P.pos + Vector2(14.0 + float(i) * 3.0, -38.0 - ph * 16.0), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 14 + i * 2, Color(1, 1, 1, 1.0 - ph / 1.8))

func draw_sleeper(sheet: String, feet: Vector2, shut: bool) -> void:
	Art.person(self, sheet, feet, Vector2.DOWN, false, 0.0)
	if shut: shut_eyes(sheet, feet)

# eyes closed: skin over the two eyes and a lash line under each (frame pixels, two to one)
func shut_eyes(sheet: String, feet: Vector2) -> void:
	var o: Vector2 = feet + Vector2(-32, -58)
	for x in [14.0, 17.0]:
		draw_rect(Rect2(o + Vector2(x, 14) * 2.0, Vector2(4, 6)), Art.skin_color(sheet))
		draw_rect(Rect2(o + Vector2(x, 16) * 2.0, Vector2(4, 2)), Color("2a1420"))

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
	for wd in Fk.talk("dani", "out", 1, rng): lines.push_front({"who": "Dani", "text": String(wd)})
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
const WILD := Rect2(2918 + 3828, 460, 1480, 840)   # north-east wilds only: monsters never reach the village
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
# v0.53 combat feel: a three-swing combo with a finisher, a short input buffer so a press just before the
# swing is ready still counts, a hit-stop freeze on contact, knockback you slide through rather than jump,
# and a red wash from the screen edge when you are hit.
var w_combo := 0          # which swing of the combo the last one was (1-3)
var w_combo_t := 0.0      # time left to chain the next swing
var w_buf := 0.0          # a buffered attack press
var w_arrows: Array = []  # v0.54: arrows loosed in the open world with the bow in hand: {pos, v, life}
var w_stop := 0.0         # hit-stop: the world holds still for a few frames when a blow lands
var w_hurt_fx := 0.0      # red edge wash after a hit
var w_kb := Vector2.ZERO  # the player's own knockback, slid off over a moment
var w_swa := 0.0          # the angle of the current swing, for its arc
var w_lost := -1          # which heart just emptied (pulses on the HUD)
var w_lost_t := 0.0
var w_regen := 0.0
var pops: Array = []     # world-space floating numbers and calls: {p, s, c, t, sz, v, heart}
const W_START := 72.0     # how far off a wild monster starts its swing. You reach 78, so it has to be further out than arm's length or it never gets to (v4.6; it was 46)
const W_WIND := 0.55      # how long a wild monster's tell lasts before it strikes

func pop(at: Vector2, s: String, col: Color, sz: int = 18, heart: bool = false) -> void:
	if soak: return
	pops.append({"p": at, "s": s, "c": col, "t": 0.0, "sz": sz, "v": Vector2(rng.randf_range(-18.0, 18.0), -70.0), "heart": heart})
	if pops.size() > 24: pops = pops.slice(pops.size() - 24)

func pops_tick(dt: float) -> void:
	for q in pops:
		q.t += dt; q.p += q.v * dt; q.v.y += 120.0 * dt
	pops = pops.filter(func(q): return q.t < 0.9)

func draw_pops(f: Font) -> void:
	for q in pops:
		var a: float = clampf((0.9 - float(q.t)) / 0.3, 0.0, 1.0)
		var grow: float = 1.0 + maxf(0.0, 0.12 - float(q.t)) * 3.0
		var c: Color = q.c; c.a = a
		Art.otext(self, f, q.p, String(q.s), int(float(q.sz) * grow), c)
		if bool(q.heart):
			var tw: float = Art.tw(f, String(q.s), int(q.sz))
			Art.heart(self, q.p + Vector2(tw * 0.5 + 12.0, -6.0), 7.0, 1)

func wmax() -> int:
	return G.max_hp() + (3 if int(G.s.get("totem", 0)) == 1 else 0)

func wild_kind() -> String:
	var R: Dictionary = G.REALMS[clampi(int(G.s.bosses), 0, 3)]
	return R.g if rng.randf() < 0.65 else R.a

func wild_cap() -> int:
	return 6 if G.hostile_open() else 0

# fills the wilds up. Bounded: if there is no open ground to be found it gives up rather than hang the game
func stock_wilds() -> void:
	for _i in 80:
		if wilds.size() >= wild_cap(): return
		wild_spawn()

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
	w_combo_t -= dt; w_buf -= dt; w_hurt_fx -= dt; w_lost_t -= dt
	if w_buf > 0.0 and w_cd <= 0.0: w_buf = 0.0; wild_swing()
	wild_heave_tick(dt)
	if not w_shots.is_empty():
		if room != "": w_shots.clear()
		else: wild_shots_tick(dt)
	if not w_arrows.is_empty():
		if room != "": w_arrows.clear()
		else: wild_arrows_tick(dt)
	# out of the wilds you get your breath back: half a heart every six seconds
	if wh < wmax() and (room != "" or not WILD.grow(260).has_point(P.pos)):
		w_regen += dt
		if w_regen >= 6.0: w_regen = 0.0; wh += 1
	else: w_regen = 0.0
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
				if dist < 230.0 and puzzle.is_empty() and w_inv < 1.5: m.st = "chase"; Sfx.play("foe_see", -6.0)
			"chase":
				m.face = d.normalized() if dist > 0.01 else m.face
				if not wild_archer(m): wild_step(m, m.face, 92.0 * (1.0 if not flying else 0.7), dt)
				if dist > 430.0 or not puzzle.is_empty(): m.st = "roam"
				elif wild_archer(m): wild_archer_think(m, d, dist, dt)
				elif dist < W_START: m.st = "wind"; m.t = W_WIND; Sfx.play("foe_grunt", -2.0)
			"wind":
				m.t -= dt
				if wild_archer(m):
					if m.t <= 0.0: wild_loose(m); m.st = "rec"; m.t = 0.5; m["cd"] = rng.randf_range(1.6, 2.6)
				elif m.t < 0.15 and dist > 40.0: wild_step(m, m.face, 180.0, dt)      # the last step in
				if m.t <= 0.0 and m.st == "wind":
					if dist < 64.0 and w_inv <= 0.0: wild_hurt(m)
					else: Sfx.play("foe_miss", -4.0)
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
				w_flurry = 3.0; pop(P.pos + Vector2(0, -60), "Perfect dodge!", Color("9fd8ff"), 17); Sfx.play("power", -6.0)
		fx_burst(P.pos + Vector2(0, 4), Color(0.75, 0.68, 0.55), 7, 60.0, 10.0)
		Sfx.play("roll")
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
				w_flurry = 2.0; w_stop = 0.09; shake(5.0)
				pop(P.pos + Vector2(0, -60), "Parry!", Color("ffe08a"), 20); Sfx.play("parry")
				fx_burst(P.pos + to * 24.0 + Vector2(0, -10), Color(1, 1, 0.85), 12, 140.0, 20.0)
				if m.hp <= 0.0: wild_kill(m)
			else:
				m.kb = to * 160.0
				pop(P.pos + Vector2(0, -60), "Blocked", Color("9fc4ff"), 15); Sfx.play("block")
				fx_burst(P.pos + to * 24.0 + Vector2(0, -10), Color(0.75, 0.85, 1.0), 6, 90.0, 10.0)
			return true
	return false

func wild_hurt(m: Dictionary) -> void:
	if wild_incoming(m): return
	if bool(G.s.get("creative", false)): return
	wh -= 1; w_inv = 0.9
	w_lost = maxi(wh, 0) / 2; w_lost_t = 0.5
	# you feel the hit: a jolt of the screen, a red wash in from the edges, a sound, and a shove away from it
	w_hurt_fx = 0.5; shake(7.0); w_stop = 0.06
	Sfx.play("hurt")
	pop(P.pos + Vector2(0, -58), "-1", Color("ff6a5a"), 20, true)
	w_kb = (P.pos - m.pos).normalized() * 320.0
	if wh <= 0:
		var loss: int = int(float(G.s.gold) * 0.1)
		G.s.gold -= loss
		wh = wmax(); w_inv = 2.5; flying = false; w_kb = Vector2.ZERO; w_hurt_fx = 0.0
		w_down = float(Time.get_ticks_msec()); mounted = -1
		var carried := func(): w_down = 0.0; P.pos = HOUSE_DOOR + Vector2(0, 40); P.face = Vector2.DOWN; autosave()
		travel(carried, "fade", false)
		toast("You blacked out. A villager carried you home (-%dg)." % loss, 3.5)

func wild_swing() -> void:
	if flying or mounted >= 0 or room != "" or w_block or w_roll > 0.0: return
	if w_cd > 0.0:
		# pressed a moment early: keep it, and swing the instant the last one finishes
		if w_cd <= 0.18: w_buf = 0.18
		return
	if G.weapon_now() == "bow":
		wild_shoot(); return
	w_kind = "sword"
	if G.weapon_now() in ["spear", "hammer"]: wild_arm(G.weapon_now()); return
	# three swings make a combo; the third is a heavier finisher that reaches further and knocks foes back
	var step: int = (w_combo % 3) + 1 if w_combo_t > 0.0 else 1
	w_combo = step
	var fin: bool = step == 3
	w_cd = (0.42 if fin else 0.26) * (0.6 if w_flurry > 0.0 else 1.0)
	w_combo_t = 0.7
	w_sw = 0.25
	w_swa = P.face.angle()
	var reach: float = 96.0 if fin else 78.0
	var cone: float = -0.45 if fin else -0.1
	Sfx.play("slash", -3.0 if not fin else 0.0, 0.1)
	var dmg: float = G.dmg_mult() * (1.5 if w_flurry > 0.0 else 1.0) * (2.0 if fin else 1.0)
	var landed := false
	for m in wilds:
		var d: Vector2 = m.pos - P.pos
		if d.length() < reach and (d.normalized().dot(P.face) > cone or d.length() < 30.0):
			var hit: float = dmg
			var call := ""
			if m.st == "wind":
				# catching a monster mid-tell staggers it and lands harder (the Zelda rule, as in the Descent)
				hit *= 1.5; call = "Stagger!"
			m.hp -= hit; m.hurt = 0.2; m.kb = d.normalized() * (420.0 if fin else 260.0); m.st = "rec"; m.t = 0.7 if call != "" else 0.35
			pop(m.pos + Vector2(0, -44), str(int(round(hit * 10.0))), Color("ffe08a") if fin or call != "" else Color.WHITE, 22 if fin else 18)
			if call != "": pop(m.pos + Vector2(0, -70), call, Color("ffe08a"), 15)
			fx_burst(m.pos + Vector2(0, -8), Color(1, 0.95, 0.7), 8, 120.0, 20.0)
			landed = true
			if m.hp <= 0.0: wild_kill(m)
	if landed:
		Sfx.play("hit", -2.0)
		w_stop = maxf(w_stop, 0.08 if fin else 0.045)
		shake(6.0 if fin else 3.0)
	if fin: pop(P.pos + Vector2(0, -64), "Finisher!", Color("ffe08a"), 15)

# the spear and the hammer out here: the same reach, width and rhythm as in the Descent (g.gd: ARMS), without the held blows
var w_kind := "sword"
var w_wind := 0.0
func wild_arm(k: String) -> void:
	var a: Dictionary = G.ARMS[k]
	w_kind = k; w_swa = P.face.angle()
	if k == "hammer":
		w_wind = float(a.wind); w_cd = float(a.wind) + float(a.cd[0]); w_combo = 1; Sfx.play("heave", 0.0, 0.04); return
	var step: int = 1 if w_combo_t > 0.0 and w_combo == 1 else 0
	w_combo = step + 1; w_combo_t = 0.7; w_sw = 0.25; w_cd = float(a.cd[step]) * (0.6 if w_flurry > 0.0 else 1.0)
	Sfx.play("stab")
	if step == 1: w_kb = P.face.normalized() * 240.0
	wild_arm_hit(k, float(a.dmg[step]), float(a.kb[step]) * 1.4, step == 1)

func wild_arm_hit(k: String, dmg: float, kb: float, heavy: bool) -> void:
	var landed := false
	for m in wilds:
		if m.hp <= 0.0 or not G.arm_hits(k, P.pos, P.face.normalized(), m.pos, 14.0): continue
		var stag: bool = m.st == "wind" or k == "hammer"
		var hit: float = G.dmg_mult() * dmg * (1.5 if w_flurry > 0.0 else 1.0) * (1.5 if m.st == "wind" else 1.0)
		m.hp -= hit; m.hurt = 0.2; m.kb = (m.pos - P.pos).normalized() * kb; m.st = "rec"; m.t = 0.7 if stag else 0.35
		pop(m.pos + Vector2(0, -44), str(int(round(hit * 10.0))), Color("ffe08a") if heavy or stag else Color.WHITE, 22 if heavy else 18)
		if stag: pop(m.pos + Vector2(0, -70), "Stagger!", Color("ffe08a"), 15)
		fx_burst(m.pos + Vector2(0, -8), Color(1, 0.95, 0.7), 8, 120.0, 20.0); landed = true
		if m.hp <= 0.0: wild_kill(m)
	if landed: Sfx.play("hit", -2.0); w_stop = maxf(w_stop, 0.08 if heavy else 0.045); shake(6.0 if heavy else 3.0)

func wild_heave_tick(dt: float) -> void:
	if w_wind <= 0.0: return
	if w_roll > 0.0 or w_block or room != "" or flying or mounted >= 0: w_wind = 0.0; return
	w_wind -= dt
	if w_wind > 0.0: return
	w_wind = 0.0; w_sw = 0.25; w_swa = P.face.angle(); Sfx.play("slam", 0.0, 0.03)
	wild_arm_hit("hammer", float(G.ARMS.hammer.dmg[0]), float(G.ARMS.hammer.kb[0]), true)

# the bow in the open world: X looses an arrow the way you face. Lighter than a sword cut, but it reaches,
# and an arrow into a foe winding up its tell staggers it the same as a blade would
func wild_shoot() -> void:
	w_cd = 0.45
	var d: Vector2 = P.face.normalized() if P.face.length() > 0.1 else Vector2.DOWN
	w_arrows.append({"pos": P.pos + d * 18.0 + Vector2(0, -12), "v": d * 640.0, "life": 0.85})
	Sfx.play("bow")

func wild_arrows_tick(dt: float) -> void:
	var gone: Array = []
	for a in w_arrows:
		a.life -= dt
		a.pos += Vector2(a.v) * dt
		if a.life <= 0.0 or blocked(Vector2(a.pos) + Vector2(0, 12)): gone.append(a); continue
		for m in wilds:
			if m.hp <= 0.0 or Vector2(m.pos + Vector2(0, -10)).distance_to(a.pos) > 24.0: continue
			var hit: float = G.dmg_mult() * 1.2
			if m.st == "wind":
				hit *= 1.5; pop(m.pos + Vector2(0, -70), "Stagger!", Color("ffe08a"), 15)
			m.hp -= hit; m.hurt = 0.2; m.kb = Vector2(a.v).normalized() * 180.0; m.st = "rec"; m.t = 0.5
			pop(m.pos + Vector2(0, -44), str(int(round(hit * 10.0))), Color.WHITE, 18)
			fx_burst(m.pos + Vector2(0, -8), Color(1, 0.95, 0.7), 6, 100.0, 16.0)
			Sfx.play("hit", -4.0)
			if m.hp <= 0.0: wild_kill(m)
			gone.append(a); break
	for a in gone: w_arrows.erase(a)

# ---- v4.6: the archers in the wilds have bows, and now they use them. They keep their distance, take aim, and let go; you can roll through an
# arrow, stop it with your guard, or send it back with a well-timed one
var w_shots: Array = []      # {pos, v, life}: theirs, not yours
func wild_archer(m: Dictionary) -> bool: return String(m.k).ends_with("archer")
func clear_way(a: Vector2, b: Vector2) -> bool:
	for i in range(1, int(a.distance_to(b) / 24.0)): if blocked(a.move_toward(b, float(i) * 24.0)): return false
	return true
func wild_archer_think(m: Dictionary, _d: Vector2, dist: float, dt: float) -> void:
	m["cd"] = float(m.get("cd", 0.4)) - dt; var sees: bool = dist < 330.0 and clear_way(m.pos, P.pos)
	if not sees or dist > 260.0: wild_step(m, m.face, 84.0, dt)
	elif dist < 150.0: wild_step(m, -m.face, 70.0, dt)
	else: wild_step(m, m.face.orthogonal() * (1.0 if int(m.get("mhp", 3.0) * 7.0 + m.tgt.x) % 2 == 0 else -1.0), 34.0, dt)
	if sees and float(m.cd) <= 0.0 and not flying: m.st = "wind"; m.t = W_WIND; Sfx.play("bow_draw", 2.0)
func wild_loose(m: Dictionary) -> void:
	var d: Vector2 = (P.pos - m.pos).normalized(); w_shots.append({"pos": m.pos + d * 18.0 + Vector2(0, -12), "v": d * 300.0, "life": 1.4}); Sfx.play("shot")
func wild_shots_tick(dt: float) -> void:
	var gone: Array = []
	for a in w_shots:
		a.life -= dt; a.pos += Vector2(a.v) * dt
		if a.life <= 0.0 or blocked(Vector2(a.pos) + Vector2(0, 12)): gone.append(a); continue
		if Vector2(a.pos).distance_to(P.pos + Vector2(0, -12)) > 20.0 or w_inv > 0.0 or w_roll > 0.0 or flying or puzzle.size() > 0: continue
		gone.append(a); var from: Vector2 = -Vector2(a.v).normalized()
		if w_block and from.dot(P.face) > 0.1:
			fx_burst(P.pos + from * 24.0 + Vector2(0, -10), Color(1, 1, 0.85), 8, 120.0, 16.0)
			if w_parry > 0.0:
				w_flurry = 2.0; w_stop = 0.09; pop(P.pos + Vector2(0, -60), "Sent back!", Color("ffe08a"), 20); Sfx.play("parry")
				w_arrows.append({"pos": a.pos, "v": from * 640.0, "life": 0.85})
			else: pop(P.pos + Vector2(0, -60), "Blocked", Color("9fc4ff"), 15); Sfx.play("block")
		else: wild_hurt({"pos": P.pos + from * 40.0, "k": "arrow", "hp": 1.0, "kb": Vector2.ZERO})
	for a in gone: w_shots.erase(a)

func draw_shots() -> void:
	for a in w_shots:
		var d: Vector2 = Vector2(a.v).normalized(); var q: Vector2 = a.pos
		draw_circle(Vector2(q.x, q.y + 14.0), 4.0, Color(0, 0, 0, 0.22))
		draw_line(q - d * 24.0, q + d * 2.0, Color(0, 0, 0, 0.75), 7.0); draw_line(q - d * 22.0, q, Color("ffb070"), 3.0)
		draw_colored_polygon(PackedVector2Array([q + d * 10.0, q + d.orthogonal() * 6.0, q - d.orthogonal() * 6.0]), Color("ff5a3a"))
func draw_arrows() -> void:
	draw_shots()
	for a in w_arrows:
		var d: Vector2 = Vector2(a.v).normalized()
		var p: Vector2 = a.pos
		draw_line(p - d * 22.0 + Vector2(0, 2), p + Vector2(0, 2), Color(0, 0, 0, 0.3), 3.0)
		draw_line(p - d * 22.0, p, Color("8a5a2a"), 3.0)
		draw_colored_polygon(PackedVector2Array([p + d * 8.0, p + d.orthogonal() * 4.0, p - d.orthogonal() * 4.0]), Color("d8dee4"))
		draw_line(p - d * 22.0 + d.orthogonal() * 4.0, p - d * 16.0, Color("e8e0d0"), 2.0)
		draw_line(p - d * 22.0 - d.orthogonal() * 4.0, p - d * 16.0, Color("e8e0d0"), 2.0)

func wild_kill(m: Dictionary) -> void:
	G.xp_add("combat", 6)
	var gm: float = 1.25 if int(G.s.get("totem", 0)) == 0 else 1.0
	var gold: int = int(float(6 + 3 * int(G.s.bosses)) * gm)
	G.s.gold += gold
	var extra := ""
	if rng.randf() < 0.22 + (0.2 if int(G.s.get("totem", 0)) == 3 else 0.0):
		G.s.ore += 1; extra = "  +1 ore"
	Sfx.play("kill", -3.0)
	fx_burst(m.pos + Vector2(0, -6), Color(0.95, 0.9, 1.0), 16, 150.0, 40.0)
	fx.append({"p": m.pos + Vector2(0, -6), "v": Vector2.ZERO, "t": 0.0, "life": 0.35, "c": Color(1, 1, 1, 0.9), "s": 0.0, "ring": 46.0})
	pop(m.pos + Vector2(0, -60), "+%dg%s" % [gold, extra], Color("f2c14a"), 17)
	w_stop = maxf(w_stop, 0.09)


# every room has its own tune; the pack tracks (n_*) suit the newer places, the supplied MIDI renders the original ones
const ROOM_MUSIC := {"inn": ["22"], "hart": ["n_peaceful", "n_mystical"], "harthall": ["n_quiet"], "hm_tolly": ["n_aquatic"], "hm_odo": ["n_aquatic"], "hm_wren": ["n_peaceful"], "hm_fenn": ["n_quiet"], "hm_bree": ["n_goodtime"],
	"hm_marta": ["22"], "hm_brann": ["22"], "hm_wick": ["18"], "hm_pip": ["n_adventure"],
	"house": ["22"], "market": ["22"], "smith": ["22"], "healer": ["18"], "elder": ["28"], "pass": ["10"], "camp": ["10"],
	"glade": ["n_peaceful", "n_sunny"], "barn": ["n_goodtime"], "stable": ["n_goodtime"], "guild": ["n_adventure"], "cellar": ["n_quiet"],
	"museum": ["n_calmvillage"], "harbour": ["n_boat", "n_aquatic"], "isle": ["n_mystical"],
	"fen": ["n_mystical", "n_quiet"], "under": ["n_mystical"], "thorn": ["n_mystical", "n_peaceful"], "cove": ["n_aquatic", "n_boat"], "seacave": ["n_mystical"], "ridge": ["n_quiet", "n_peaceful"], "hollow": ["n_mystical", "n_quiet"], "fallcave": ["n_mystical"], "skerry": ["n_aquatic"], "choir": ["n_mystical"], "tmhall": ["28"], "orchard": ["n_peaceful", "n_sunny"],
	"pasture": ["n_sunny", "n_goodtime"], "quarry": ["10", "n_adventure"], "carvers": ["n_quiet"], "waste": ["n_adventure", "n_sunny"], "dome": ["n_calmvillage"], "noon": ["n_quiet"], "boathouse": ["n_quiet"], "seedhouse": ["n_calmvillage", "n_quiet"], "vault": ["10", "n_adventure"], "observatory": ["n_quiet", "n_calmvillage"]}

func world_music() -> void:
	if room != "":
		Mus.set_zone("room_" + room, ROOM_MUSIC.get(room, ["22"]))
		return
	if flying: Mus.set_zone("fly", ["14"])
	elif area_of(P.pos) == "temple": Mus.set_zone("temple", ["28"])
	elif area_of(P.pos) == "vale": Mus.set_zone("vale", ["n_peaceful", "n_sunny"])
	elif G.fest_key() != "" and P.pos.y > 1994.0: Mus.set_zone("fair", ["n_goodtime", "n_village"])
	elif P.pos.y > 1994.0: Mus.set_zone("village", ["02", "04"])
	elif P.pos.y < 340.0: Mus.set_zone("mine", ["10"])
	elif float(G.s.time) >= 20.5 or float(G.s.time) < 5.5: Mus.set_zone("night", ["n_quiet"])
	else: Mus.set_zone("farm", ["04", "02"])

# A shipped game looks after the player's progress: closing the window saves first, and
# alt-tabbing away (or the Deck's Steam button) pauses instead of letting the clock run.
func _notification(what: int) -> void:
	if soak or shot != "": return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if mode != "cs": G.s.pos = pos_arr(); G.save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Tr.finish()      # arrive first, then pause: never paused between two places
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
				out.append({"label": "%s  %dg + %d stone%s  -  %s" % [b.n, int(b.gold), G.build_stone(int(b.stone)), "  (winter price)" if G.season() == 3 else "", b.d], "id": k})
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
	Art.shadow(self, m.pos + Vector2(0, 13), 17.0)
	var stn := "walk"
	var prog := 0.0
	if m.st == "wind": stn = "wind"; prog = 1.0 - clampf(m.t / W_WIND, 0.0, 1.0)
	elif m.st == "rec": stn = "idle"
	var tint := Color(2, 2, 2) if m.hurt > 0.0 else Color.WHITE
	if m.st == "wind": tint = Color(1.0 + prog * 0.6, 1.0 - prog * 0.35, 1.0 - prog * 0.35)
	# the tell: a red reach arc that fills toward the hero and a pulsing "!" - roll, block, or hit it first
	if m.st == "wind" and wild_archer(m):      # where it's aiming, filling as it draws
		var ao: Vector2 = m.pos + Vector2(0, -8); draw_line(ao + m.face * 20.0, ao + m.face * 230.0, Color(1, 0.3, 0.2, 0.16 + 0.2 * prog), 3.0); draw_line(ao + m.face * 20.0, ao + m.face * (20.0 + 210.0 * prog), Color(1, 0.35, 0.25, 0.55), 3.0)
		Art.otext(self, f, m.pos + Vector2(0, -50 - 6.0 * prog), "!", 26, Color(1, 0.3, 0.2, 0.65 + 0.35 * sin(float(Time.get_ticks_msec()) * 0.035)), 30.0)
	elif m.st == "wind":
		var fa: float = m.face.angle()
		draw_arc(m.pos + Vector2(0, -6), 60, fa - 0.9, fa + 0.9, 16, Color(1, 0.25, 0.2, 0.18 + 0.5 * prog), 3.0 + 5.0 * prog)
		draw_arc(m.pos + Vector2(0, -6), 60.0 * prog, fa - 0.9, fa + 0.9, 16, Color(1, 0.35, 0.25, 0.35), 2.0)
		var pulse: float = 0.65 + 0.35 * sin(float(Time.get_ticks_msec()) * 0.035)
		Art.otext(self, f, m.pos + Vector2(0, -50 - 6.0 * prog), "!", 26, Color(1, 0.3, 0.2, pulse), 30.0)
	elif m.st == "rec" and m.t > 0.4:
		Art.otext(self, f, m.pos + Vector2(0, -50), "*", 20, Color("ffe08a"), 30.0)
	if not Art.mon(self, m.k, m.pos + Vector2(0, 14), m.face.x, stn, prog, float(Time.get_ticks_msec()) + m.pos.x * 3.0, tint, 1.0, Color(0.95, 0.90, 0.80, 0.75 * night_k())):
		draw_circle(m.pos, 16, Color("a04040"))
	if m.hp < m.mhp:
		draw_rect(Rect2(m.pos + Vector2(-19, -43), Vector2(38, 7)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(m.pos + Vector2(-17, -41), Vector2(34.0 * clampf(m.hp / m.mhp, 0.0, 1.0), 3)), Color("e05a4a"))

func draw_wild_hearts(o: Vector2) -> void:
	var near := wh < wmax() or WILD.grow(260).has_point(P.pos)
	if not near or room != "": return
	var n: int = (wmax() + 1) / 2
	Art.panel(self, Rect2(o + Vector2(10, 112), Vector2(24.0 + n * 24.0, 34)), 0.86, false)
	var lowp: float = 0.0
	if wh <= 2: lowp = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 160.0)
	for i in n:
		var pl: float = clampf(w_lost_t / 0.5, 0.0, 1.0) if i == w_lost else 0.0
		if i == 0 and wh <= 2: pl = maxf(pl, lowp * 0.4)
		Art.heart(self, o + Vector2(32 + i * 24, 129), 9.0, clampi(wh - i * 2, 0, 2), pl)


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
	open_menu("Rearrange: pick a piece, then move it with the stick and press %s" % Inp.glyph("interact"), its, func(i):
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
		G.s.decor[int(place.id)].x = at.x; G.s.decor[int(place.id)].y = at.y; _pgo_sig = ""
	rebuild_fences(); G.save(); toast("Placed.", 1.0); place = {}; mode = "play"


# ---------------------------------------------------------------- FARM EDITOR (what it does is in world_edit.gd; the rules for what fits are here)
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
	pass

func ed_close() -> void:
	pass

func ed_ok(ctr: Vector2, k: String) -> bool: return ed_why(ctr, k) == ""

# what's stopping a piece going here, in words ("" if nothing is)
func ed_why(ctr: Vector2, k: String) -> String:
	if ctr.x < 64 or ctr.x > W - 64 or ctr.y < 340.0 or ctr.y > BAND_Y0 - 24.0 or area_of(ctr) != "farm": return "Off the farm"
	var pc3 := Vector2i(int(floor((ctr.x - PL.x) / PS)), int(floor((ctr.y - PL.y) / PS)))
	if G.s.plots.has(G.plot_key(pc3)): return "That's tilled soil"
	if cell_of(ctr) == cell_of(P.pos): return "You're standing there"
	for d in G.s.decor:
		var dc := Vector2(d.x, d.y)
		if G.LAY.has(d.k):
			if G.LAY.has(k) and d.k == k and cell_of(dc) == cell_of(ctr): return "Already done"
			if G.LAY.has(k) and G.LAY[d.k].has("solid") == G.LAY[k].has("solid") and cell_of(dc) == cell_of(ctr): return "There's a %s here" % dinfo(d.k).n.to_lower()
		elif not G.LAY.has(k) and dc.distance_to(ctr) < 26.0: return "Too close to the %s" % dinfo(d.k).n.to_lower()
	if blocked(ctr) and not (G.LAY.has(k) and G.LAY[k].has("tile")): return "Something's in the way"
	return ""

func ed_tick(_dt: float) -> void:
	pass

func ed_bmove() -> void:
	pass

func bld_ok(b: Dictionary, at: Vector2) -> bool: return bld_why(b, at) == ""

func bld_why(b: Dictionary, at: Vector2) -> String:
	var r := bld_rect(b, at)
	if area_of(at) != "farm" or r.position.x < 80.0 or r.end.x > FARM_X1 - 20.0 or r.position.y < 560.0 or r.end.y > BAND_Y0 - 40.0: return "Too near the edge of the farm"
	if r.grow(24).has_point(P.pos): return "You're standing there"
	for o in BUILD:
		if o == b: continue
		if bld_rect(o, bat(o)).grow(20).intersects(r): return "Too close to another building"
	for pr in PENS:
		if pr.grow(30).intersects(r): return "Too close to a paddock"
	if Rect2(PL - Vector2(20, 20), Vector2(PCOLS * PS + 40, PROWS * PS + 40)).intersects(r): return "That's the crop field"
	for k in G.s.plots:
		var xy: PackedStringArray = String(k).split(",")
		if r.grow(8).has_point(plot_center(Vector2i(int(xy[0]), int(xy[1])))): return "There are crops here"
	for d in G.s.decor:
		if r.grow(10).has_point(Vector2(d.x, d.y)): return "Clear the pieces here first"
	for x in range(int(r.position.x), int(r.end.x), 16):
		for y in [r.position.y, r.end.y, r.end.y + 40.0]:
			if is_dirt(cell_of(Vector2(x, y))) and y < r.end.y + 1.0: return "That's a path people use"
	if Vector2(BIN).distance_to(r.get_center()) < 120.0 or CHEST.distance_to(r.get_center()) < 100.0 or HOUSE_DOOR.distance_to(r.get_center()) < 140.0: return "Too close to your door or chests"
	return ""

func ed_nearest(maxd: float) -> int:
	var bi := -1; var bd := maxd
	for n in G.s.decor.size():
		var d: Dictionary = G.s.decor[n]
		var dp := Vector2(d.x, d.y)
		var dist: float = dp.distance_to(ed_c + Vector2(0, 14)) if not G.LAY.has(d.k) else (dp.distance_to(ed_c) if cell_of(dp) == cell_of(ed_c) else 999.0)
		if dist < bd: bd = dist; bi = n
	return bi

func ed_erase() -> void:
	pass

func ed_move() -> void:
	pass

func ed_place(_k: String) -> void:
	pass

func draw_editor_world(_f: Font) -> void:
	pass

func draw_editor_hud(_o: Vector2, _f: Font) -> void:
	pass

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

const SOLID_DECOR := {"feeder": 14.0, "st_hart": 22.0, "pine": 18.0, "pine2": 14.0, "apple": 18.0, "cherry": 18.0, "pear": 18.0, "boulder": 20.0, "rock2": 20.0, "rockb": 16.0, "rockb2": 16.0, "stump": 12.0, "st_hare": 16.0, "st_owl": 16.0, "st_dial": 15.0, "st_needle": 18.0}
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
	if not G.pay_place(gi): toast("Out of stone. Brann sells it at %dg, or break rocks and mine the quarry." % G.STONE_PRICE, 2.5); lay_k = ""; return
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
		draw_circle(at + Vector2(0, -58), 9, Art.UI_BRASS); Art.ds(self, f, at + Vector2(-6, -52), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 15, Art.UI_BRASS_INK)
	else:
		Art.ds(self, f, at + Vector2(-40, -54), "%dd" % int(dc.days), HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.85))

func machine_menu(i: int) -> void:
	var d: Dictionary = G.s.decor[i]
	var m: Dictionary = G.MACHINES[d.k]
	var its: Array = []
	var cand: Array = (m.ins as Array).duplicate() if m.has("ins") else G.CROP_ORDER.duplicate()
	if String(m.pre) == "jam_":
		for rk in G.s.crops:
			if String(rk).begins_with("roe_"): cand.append(String(rk))
	for c in cand:
		var n: int = int(G.s.crops.get(c, 0))
		if n > 0: its.append({"label": "%s  (have %d)  ->  %s, sells %dg" % [G.item_name(c), n, G.item_name(G.machine_out(m, c)).to_lower(), G.item_sell(G.machine_out(m, c))], "id": c})
	its.append({"label": "Not now", "id": "no"})
	if its.size() == 1: toast("Put a crop in it. You have none in your bag.", 1.8); return
	open_menu(m.n, its, func(c):
		if c != "no": toast(G.machine_put(i, c), 2.0)
		return false)

# forageables: a few seasonal finds appear every morning in the wilds, the meadow and the east glade
const FORAGE_ZONES := [Rect2(3500, 380, 900, 780), Rect2(1300, 440, 400, 300), Rect2(2290, 1824, 1280, 1223), Rect2(80, 360, 120, 900)]
const BUSHES := [Vector2(1760, 520), Vector2(2808, 1150), Vector2(3580, 470), Vector2(3292, 3190), Vector2(140, 900)]

func forage_zones() -> Array:
	var out: Array = FORAGE_ZONES.duplicate()
	out.append_array(lx_forage_zones())
	return out

func forage_spawn() -> void:
	if int(G.s.get("fday", 0)) == int(G.s.day): return
	G.s.fday = int(G.s.day)
	var pool: Array = []
	for k in G.FORAGE:
		if k != "berry" and G.season() in G.FORAGE[k].se and not bool(G.FORAGE[k].get("beach", false)): pool.append(k)
	var out: Array = []
	var r := RandomNumberGenerator.new(); r.seed = int(G.s.day) * 131 + 7
	var extra_f: int = int(roundf(4.0 * G.pet_power())) if G.pet_perk_is("hamster") else 0
	for i in clampi(8 + int(roundf(G.luck() * 3.0)) + extra_f, 5, 15):
		var fzs: Array = forage_zones()
		var z: Rect2 = fzs[i % fzs.size()]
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
		var fzs2: Array = forage_zones()
		var z2: Rect2 = fzs2[(i * 3 + 1) % fzs2.size()]
		for _t in 12:
			var p2 := Vector2(r.randf_range(z2.position.x, z2.end.x), r.randf_range(z2.position.y, z2.end.y))
			if blocked(p2) or area_of(p2) == "temple": continue
			dg.append({"x": p2.x, "y": p2.y}); break
	G.s.digs = dg

func forage_pick(i: int) -> void:
	var fo: Dictionary = G.s.forage[i]
	var n := 2 if randf() < 0.05 * G.skill("forage") + G.pstat("dbl") + (0.15 if G.flag_get("herb_dbl") else 0.0) else 1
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
		up("g_n_berry0" if bush_ready(i) else "g_n_bushbare", BUSHES[i] + Vector2(0, 10), 1.4)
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
const ROOM_DOORS := {"market": Vector2(900, 2332), "smith": Vector2(1560, 2336), "healer": Vector2(2074, 2432), "elder": Vector2(515, 2592)}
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
	"fen": {"n": "The Hollow Fen", "fl": "ci_stone"}, "under": {"n": "The Underwood", "fl": "ci_stone"},
	"orchard": {"n": "The Old Orchard", "fl": "ci_plank"},
	"pasture": {"n": "Thistledown Pasture", "fl": "ci_plank"},
	"quarry": {"n": "The Old Quarry", "fl": "ci_stone"},
	"seedhouse": {"n": "the Old Seed House", "fl": "ci_parq"},
	"vault": {"n": "the guild vault", "fl": "ci_sbrick"},
	"observatory": {"n": "Fenn's observatory", "fl": "ci_parq"}, "inn": {"n": "The Last Lamp", "fl": "ci_plank"},
	# v0.60: the friends' homes (world_wood.gd) and Thornwood
	"hm_tolly": {"n": "Tolly's shack", "fl": "ci_plank", "home": "tolly"}, "hm_wren": {"n": "Wren's cottage", "fl": "ci_plank", "home": "wren"},
	"hm_fenn": {"n": "Fenn's cottage", "fl": "ci_parq", "home": "fenn"}, "hm_bree": {"n": "Bree's cottage", "fl": "ci_plank", "home": "bree"},
	"hm_marta": {"n": "Marta's cottage", "fl": "ci_brick", "home": "marta"}, "hm_brann": {"n": "Brann's cottage", "fl": "ci_stone", "home": "brann"},
	"hm_odo": {"n": "Odo's cottage", "fl": "ci_plank", "home": "odo"}, "hm_wick": {"n": "Wick's cottage", "fl": "ci_sbrick", "home": "wick"},
	"hm_pip": {"n": "Pip's cottage", "fl": "ci_parq", "home": "pip"},
	"thorn": {"n": "Thornwood", "fl": "ci_plank"},
	"ridge": {"n": "Highland Ridge", "fl": "ci_stone"}, "hollow": {"n": "Sunken Hollow", "fl": "ci_stone"}, "fallcave": {"n": "The cave behind the fall", "fl": "ci_stone"}, "choir": {"n": "The Drowned Choir", "fl": "ci_stone"},
	"tmhall": {"n": "Hall of Totems", "fl": "ci_stone"}, "hart": {"n": "The Hartwood", "fl": "ci_stone"}, "harthall": {"n": "The hart's hall", "fl": "ci_stone"},
	"cove": {"n": "Tidal Cove", "fl": "ci_plank"}, "seacave": {"n": "The sea cave", "fl": "ci_stone"}, "skerry": {"n": "The Skerry", "fl": "ci_plank"}, "carvers": {"n": "The carvers' room", "fl": "ci_stone"},
	"waste": {"n": "The Amber Waste", "fl": "ci_stone"}, "dome": {"n": "The Great Dome", "fl": "ci_stone"}, "noon": {"n": "The Hall of Noon", "fl": "ci_stone"}, "boathouse": {"n": "The old boathouse", "fl": "ci_plank"},
}
const HARBOUR_DOOR := Vector2(3952, 4406)   # v0.55: the foot of the pier on Lantern Quay, at the end of the Harbour Road
const MUSEUM_DOOR := Vector2(880, 2720)   # v0.57: across Hall Green from the Elder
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
			a.append(["fu_" + ["bed_g", "bed_fb", "dbed_r"][ht], BED.x, BED.y, 2.0, false])      # bed_blocked says where you can walk
			a.append(["fu_ward", 940, 330, 2.0, true]); a.append(["fu_clock", 470, 320, 2.0, true]); a.append(["fu_shelf_bk", 700, 318, 2.0, true])
			a.append(["fu_stove", 840, 330, 2.0, true]); a.append(["fu_tbl_round", 820, 520, 2.0, true]); a.append(["fu_chair_b", 740, 540, 2.0, false])
			var slots := {"rug": [["fu_rug_sp", 520, 540, 3.0, false], ["fu_rug_rb", 640, 450, 3.0, false]], "lamp": [["fu_lamp1", 410, 440, 2.0, true], ["fu_lamp2", 980, 520, 2.0, true]],
				"table": [["fu_tbl_long", 560, 380, 2.0, true], ["fu_tbl_low", 380, 560, 2.0, true]], "plant": [["fu_pl_big", 300, 560, 2.0, false], ["fu_pl_flow", 980, 380, 2.0, false], ["fu_pl_leaf", 985, 580, 2.0, false]],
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
			a.append(["hb_tower_on" if G.flag_get("lantern_lit") else "hb_tower", 930, 452, 1.0, true]); a.append(["wk_board", 800, 478, 1.0, true])
			a.append(["pk_sacks", 900, 560, 1.6, true]); a.append(["qy_pots", 380, 570, 1.0, true])
		"isle":
			a.append(["hb_tower_on" if G.flag_get("lantern_lit") else "hb_tower", 640, 440, 1.0, true])
			a.append(["cr_chest", 800, 420, 1.7, true]); a.append(["a11_log", 470, 500, 1.6, true])
		"cellar":
			a.append(["cr_shelfL", 360, 336, 2.0, true]); a.append(["cr_shelfS", 470, 332, 2.0, true]); a.append(["cr_chest", 640, 334, 1.7, true]); a.append(["wk_board", 780, 352, 1.0, true])
			a.append(["pk_sacks", 960, 470, 2.0, true]); a.append(["pk_pots", 320, 556, 1.3, true]); a.append(["pk_sacks", 370, 570, 1.0, false])
			a.append(["tf_altar%d" % mini(5, G.s.elems.count(true) + (1 if G.s.get("blessed", false) else 0)), 830, 500, 1.6, true])
		"camp":
			var ct: int = clampi(int(G.s.get("camp", 0)), 1, 3)
			a.append(["cr_shelfL", 360, 336, 2.0, true]); a.append(["cr_shelfS", 470, 332, 2.0, true])
			a.append(["cr_chest", 590, 334, 1.7, true]); a.append(["a13_board", 640, 352, 2.0, true]); a.append(["cr_ichest", 700, 334, 1.7, true])
			a.append(["cr_shelfL", 800, 336, 2.0, true]); a.append(["cr_shelfS", 910, 332, 2.0, true])
			a.append(["cr_wb%d" % ct, 470, 490, 2.0, true]); a.append(["cr_fur%d" % ct, 810, 490, 2.0, true])
			a.append(["pk_sacks", 970, 470, 2.0, true]); a.append(["pk_pots", 320, 556, 1.3, true]); a.append(["pk_sacks", 360, 570, 1.0, false])
			a.append(["dp_cm_cartB", 930, 584, 1.5, false])
		"glade":
			a.append(["a11_oak", 330, 350, 2.0, true]); a.append(["a11_birch", 460, 340, 2.0, true]); a.append(["a11_pine", 800, 340, 2.0, true]); a.append(["a11_oak", 960, 360, 2.0, true])
			for hi in G.HIVES: a.append(["a12_hive%d" % (2 if G.hive_ready(hi) else (1 if G.hive_built(hi) else 0)), 356 + hi * 98, 450 + (18 if hi % 2 == 1 else 0), 1.8, true])
			a.append(["tf_fnt%d" % (1 if int(G.s.get("spring_day", -1)) == int(G.s.day) else 0), 870, 470, 1.6, true])
			a.append(["a11_log", 330, 570, 1.6, true]); a.append(["a11_flowers", 980, 560, 1.6, false])
		"orchard":      # fifteen trees in three crooked rows: they were in the painting until v3.3, and you walked over the top of them
			for row in 3: for t in 5: a.append([["cl_apple", "cl_pear", "cl_cherry"][(t + row) % 3], 340 + t * 155 + row * 26, 312 + row * 112, 1.25, true])
		"barn":
			a.append(["cr_shelfL", 380, 336, 2.0, true]); a.append(["cr_shelfS", 490, 332, 2.0, true]); a.append(["wk_board", 640, 352, 1.0, true]); a.append(["tf_feed", 860, 350, 2.0, true])
			a.append(["pk_sacks", 970, 470, 2.0, true]); a.append(["pk_pots", 320, 560, 1.3, true]); a.append(["pk_sacks", 366, 574, 1.0, false])
		"stable":
			a.append(["cr_shelfL", 380, 336, 2.0, true]); a.append(["fu_ctr_lt", 600, 400, 2.0, true]); a.append(["fu_ctr_lt", 680, 400, 2.0, true]); a.append(["wk_board", 800, 352, 1.0, true])
			a.append(["tf_feed", 930, 350, 2.0, true]); a.append(["pk_sacks", 330, 574, 1.0, false]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
		"guild":
			a.append(["fu_weapons", 380, 264, 2.0, false]); a.append(["fu_armour", 552, 330, 2.0, true]); a.append(["wk_board", 780, 352, 1.0, true]); a.append(["fu_armour2", 900, 330, 2.0, true])
			a.append(["fu_rug_so", 640, 500, 3.0, false]); a.append(["fu_ctr_lt", 600, 400, 2.0, true]); a.append(["fu_ctr_lt", 680, 400, 2.0, true])
			a.append(["pk_pots", 960, 560, 1.1, true]); a.append(["pk_sacks", 320, 560, 1.2, true]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
			a.append(["a11_arch", 430, 420, 1.6, false])
		"harbour":
			G.s.ch1_done = true; enter_room("harbour"); P.pos = Vector2(640, 500)
		"market":
			a.append(["fu_shelf_toy", 380, 330, 2.0, true]); a.append(["fu_shelf_silv", 900, 330, 2.0, true]); a.append(["fu_potsh", 520, 320, 2.0, true]); a.append(["fu_jarsh", 760, 320, 2.0, true])
			a.append(["fu_ctr_lt", 580, 390, 2.0, true]); a.append(["fu_ctr_lt", 700, 390, 2.0, true])
			a.append(["pk_pots", 960, 560, 1.1, true]); a.append(["pk_sacks", 320, 560, 1.2, true]); a.append(["fu_pl_flow", 990, 420, 2.0, false])
		"smith":
			a.append(["fu_fire", 640, 330, 2.0, true]); a.append(["fu_weapons", 880, 330, 2.0, true]); a.append(["fu_armour", 380, 330, 2.0, true]); a.append(["fu_armour2", 450, 330, 2.0, true])
			a.append(["fu_anvil", 664, 452, 2.0, true]); a.append(["pk_pots", 960, 560, 1.1, true]); a.append(["pk_sacks", 320, 560, 1.2, true]); a.append(["fu_bench", 860, 480, 2.0, true])
		"healer":
			a.append(["fu_cab", 400, 330, 2.0, true]); a.append(["fu_potsh", 540, 320, 2.0, true]); a.append(["fu_jarsh", 760, 320, 2.0, true]); a.append(["fu_shelf_bk", 900, 330, 2.0, true])
			a.append(["fu_bed_b", 960, 520, 2.0, true]); a.append(["fu_pl_flow", 320, 560, 2.0, false]); a.append(["fu_rug_rt", 640, 500, 3.0, false]); a.append(["fu_tbl_pale", 450, 480, 2.0, true])
		"elder":
			a.append(["fu_fire", 640, 330, 2.0, true]); a.append(["fu_books1", 420, 330, 2.0, true]); a.append(["fu_books2", 860, 330, 2.0, true]); a.append(["fu_rug_so", 640, 500, 3.0, false])
			a.append(["fu_arm_br", 520, 440, 2.0, true]); a.append(["fu_chair_b", 810, 440, 2.0, false]); a.append(["fu_antler", 640, 236, 2.0, false]); a.append(["fu_pl_palm", 990, 400, 2.0, false])
	return a

func pass_blocked(_p: Vector2) -> bool: return false      # world_pass.gd
func pass_init() -> void: pass
func pass_tick(_dt: float) -> void: pass
func pass_target(_pp: Vector2) -> Dictionary: return {}
func pass_interact(_id: String) -> bool: return false
func draw_pass(_f: Font) -> void: pass

func enter_pass() -> void:
	travel(enter_pass_now, "up")

func enter_pass_now() -> void:
	if mounted >= 0: mounted = -1
	flying = false
	room_out = MINE_DOOR + Vector2(0, 50); room = "pass"
	P.pos = PASS_IN + Vector2(0, -20); P.face = Vector2.UP
	pass_init()
	toast("The mountain pass. You can hear the water from here.", 2.2)
	autosave()

func cross_gate(down: bool) -> void:
	travel(cross_gate_now.bind(down), "down" if down else "up")

func cross_gate_now(down: bool) -> void:
	P.pos = VIL_GATE + Vector2(0, 26) if down else FARM_GATE + Vector2(0, -26)
	P.face = Vector2.DOWN if down else Vector2.UP
	toast("Lanternrest village" if down else "Hearthfield farm", 2.0)
	autosave()

func cross_cinder(down: bool) -> void:
	P.pos = CGATE_C + Vector2(0, 26) if down else CGATE_V + Vector2(0, -26)
	P.face = Vector2.DOWN if down else Vector2.UP
	toast("The Cinder Stair" if down else "Lower Town", 2.0)
	autosave()

# between the ravine's walls, where the lava keeps the snow off (v2.6)
func hot_ground(p: Vector2) -> bool: return p.y >= CINDER_Y0 + 30.0 and p.x > CIN_X0 and p.x < CIN_X1

func in_cinder(p: Vector2) -> bool:
	return p.y >= CINDER_Y0 - 30.0 and p.x >= CMAP.position.x - 100.0

# the winding stair road: town gate -> down the ravine -> the Descent gate
const CINDER_ROAD := [Vector2(6720, 3610), Vector2(6720, 4220)]
# the branch west from Delvers' Landing to the Hollow Fen, and the three cobbled landings on the way down
const CINDER_FEN := [Vector2(6680, 3724), Vector2(6520, 3748), Vector2(6386, 3750)]
# v0.59: a paved apron from the road to the front of the lift
const CINDER_LIFT := [Vector2(6740, 3800), Vector2(6840, 3884), Vector2(6940, 3890)]
const CINDER_LANDINGS := [[Vector2(6720, 3716), 118.0], [Vector2(6720, 3970), 84.0], [Vector2(6720, 4152), 150.0]]
# v0.59: matched pairs only, so the eye runs down the road to the gate: skull signs at the stair head (landing_ds),
# the four braziers, and two winged guardians at the gate itself
const CINDER_PROPS := [
	{"p": "tf_statue", "at": Vector2(6608, 4240), "s": 2.0, "n": ""}, {"p": "tf_statue", "at": Vector2(6832, 4240), "s": 2.0, "n": ""},
]
# two element braziers on the middle landing, two flanking the court (kept 180px+ from the gate's prompt)
const BRAZIERS := [Vector2(6590, 3980), Vector2(6850, 3980), Vector2(6540, 4160), Vector2(6900, 4160)]

func cinder_road_d(p: Vector2) -> float:
	var best := 1e9
	for path in [CINDER_ROAD, CINDER_FEN, CINDER_LIFT]:
		for i in path.size() - 1:
			var a: Vector2 = path[i]; var b: Vector2 = path[i + 1]
			var t: float = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 1.0), 0.0, 1.0)
			best = minf(best, p.distance_to(a + (b - a) * t))
	# the landings read as road all the way across
	for ld in CINDER_LANDINGS:
		best = minf(best, maxf(0.0, p.distance_to(ld[0]) - float(ld[1]) + 40.0))
	return best

func area_of(p: Vector2) -> String:
	if p.y >= BAND_Y0: return ("cinder" if p.y > 3340.0 else "vale") if p.x >= CMAP.position.x - 100.0 else "village"
	return "temple" if p.x >= TMAP.position.x - 200.0 else "farm"

func cross_temple(into: bool) -> void:
	travel(cross_temple_now.bind(into), "right" if into else "left")

func cross_temple_now(into: bool) -> void:
	P.pos = TGATE_T + Vector2(30, 0) if into else TGATE_F + Vector2(-30, 0)
	P.face = Vector2.RIGHT if into else Vector2.LEFT
	toast("The Lost Temple" if into else "Hearthfield farm", 2.0)
	autosave()

# v3.3: where you can walk in the outdoor places that fit on one screen. They used to share the indoor rooms' box (RM_*), a
# 720 x 290 patch in the middle of ground that was plainly open all round it. These follow what's painted (tools/bake_rooms.py,
# bake_harbour.py), and stop at y 630, where the hotbar starts. tools/walkmap.py shows them over the pictures
const OUT_LAND := {
	"pasture": [Vector2(254, 228), Vector2(1026, 228), Vector2(1026, 630), Vector2(254, 630)],
	"orchard": [Vector2(252, 262), Vector2(1030, 262), Vector2(1044, 330), Vector2(1036, 430), Vector2(1008, 500), Vector2(996, 560), Vector2(1020, 630), Vector2(262, 630), Vector2(222, 590), Vector2(208, 520), Vector2(226, 440), Vector2(238, 350)],
	"glade": [Vector2(276, 242), Vector2(1004, 242), Vector2(1030, 300), Vector2(1036, 370), Vector2(1004, 440), Vector2(996, 540), Vector2(976, 630), Vector2(262, 630), Vector2(232, 560), Vector2(228, 440), Vector2(250, 340)],
	"harbour": [Vector2(24, 456), Vector2(1256, 456), Vector2(1256, 630), Vector2(24, 630)]}
var _out_land := {}
func out_land(r: String) -> PackedVector2Array:
	if not _out_land.has(r): _out_land[r] = PackedVector2Array(OUT_LAND[r])
	return _out_land[r]
# what's painted on the beach either side: the net, the boat on its blocks, the pots, the log
const HB_THINGS := [Rect2(96, 508, 142, 24), Rect2(16, 588, 216, 60), Rect2(1070, 524, 100, 26), Rect2(1154, 566, 100, 28), Rect2(1060, 582, 34, 30)]
# piece: [how far its trunk is off centre, half its width], before scaling
const TRUNKS := {"cl_apple": [0, 9], "cl_pear": [0, 10], "cl_cherry": [0, 9], "a11_oak": [0, 44], "a11_birch": [-18, 9], "a11_pine": [0, 11]}

func room_blocked(p: Vector2) -> bool:
	if room == "pass": return pass_blocked(p)
	if ZONES.has(room): return vx_blocked(p)
	if OUT_LAND.has(room):
		if not Geometry2D.is_point_in_polygon(p, out_land(room)) and not (room == "harbour" and p.y >= 300.0 and p.y < 456.0): return true      # (the pier has its own rule, below)
	elif p.x < RM_X0 or p.x > RM_X1 or p.y < RM_Y0 or p.y > RM_Y1: return true
	if vx_owns(room) and vx_blocked(p): return true
	if room == "house" and bed_blocked(p): return true
	if room == "glade" and (G.hs_open() or St.status("spring") == "active") and ((p - (HS_POS + Vector2(0, 8))) / Vector2(58, 40)).length() < 1.0: return true
	if room == "harbour":
		var onpier: bool = p.x >= 596.0 and p.x <= 684.0 or (p.y <= 350.0 and p.x >= 560.0 and p.x <= 720.0)
		if p.y < 456.0 and not onpier: return true
		for q in HB_THINGS: if Rect2(q).has_point(p): return true
		if p.distance_to(HB_ODO) < 26.0 and room_staffed(room) and P.pos.distance_to(HB_ODO) >= 26.0: return true
	elif room == "isle":
		var e: Vector2 = (p - Vector2(640, 470)) / Vector2(270, 130)
		if e.length() > 1.0: return true
	for d in room_pieces(room):
		if not d[4]: continue
		if TRUNKS.has(d[0]):      # a tree: its trunk, not the whole width of its crown
			var tk: Array = TRUNKS[d[0]]
			if Rect2(float(d[1]) + (float(tk[0]) - float(tk[1])) * float(d[3]), float(d[2]) - 20.0, float(tk[1]) * 2.0 * float(d[3]), 22.0).has_point(p): return true
			continue
		var sz: Vector2 = Art.piece_size(d[0]) * float(d[3])
		if Rect2(float(d[1]) - sz.x * 0.5 - 6.0, float(d[2]) - 22.0, sz.x + 12.0, 26.0).has_point(p): return true
	var rd: Dictionary = ROOMS[room]
	# solid when they're in, unless you were standing in their place when they got back
	if rd.has("npc") and p.distance_to(rd.np) < 26.0 and room_staffed(room) and P.pos.distance_to(rd.np) >= 26.0: return true
	return false

func enter_room(r: String) -> void:
	if not ROOMS.has(r): return
	if SHOP_HOURS.has(r) and not shop_open(r) and not shop_key(r):
		if is_rest_day(String(ROOMS[r].npc)): toast("%s has the day off. Back tomorrow." % SHOP_NPC_NAME[r], 2.5)
		else: toast("%s has closed up for the night. Back by %s." % [SHOP_NPC_NAME[r], hfmt(SHOP_HOURS[r].x)], 2.5)
		return
	way_sound(r)
	travel(enter_room_now.bind(r), String(ROOM_WIPE.get(r, "fade")))

func enter_room_now(r: String) -> void:
	if mounted >= 0: mounted = -1
	flying = false
	# where you come back to on the overworld is the door itself, not wherever you happened to stand. A place
	# inside another place (the vault off the quarry) keeps the overworld spot it already had
	if room == "":
		room_via = {}
		room_out = door_out(r)
	elif ZONES.has(room) and not ZONES.has(r): room_via = {"room": room, "pos": P.pos, "face": -P.face}
	room = r
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	if test_mode: npc_init()      # tests set the clock by hand, so everyone is put where they'd have walked to
	if r == "glade": G.s.flags["glade_found"] = true
	if r == "harbour": G.s.flags["harbour_found"] = true
	var rn: String = String(ROOMS[r].n)
	toast("You step inside %s." % (rn if rn.begins_with("The ") or rn.begins_with("the ") or rn.begins_with("your ") or rn.contains("'s ") else "the " + rn), 1.5)
	var sv: String = St.on_visit(r)
	if sv != "": toast(sv, 3.5)
	vx_scene_enter(r)
	autosave()

func way_sound(_r: String) -> void: pass      # world_ear.gd
func leave_room() -> void:
	way_sound(room)
	travel(leave_room_now, {"up": "down", "left": "right", "right": "left", "down": "up"}.get(String(ROOM_WIPE.get(room, "")), "fade"))

func leave_room_now() -> void:
	if vx_leave(): return
	if not room_via.is_empty():
		# in from a place inside another place (the Thornwood's trails): back out onto the same trail
		var v: Dictionary = room_via
		room_via = {}
		room = String(v.room); P.pos = v.pos; P.face = v.face
		return
	match room:
		"cellar": room = "house"; P.pos = Vector2(440, 540); P.face = Vector2.DOWN
		"isle": room = "harbour"; P.pos = Vector2(612, 346); P.face = Vector2.DOWN      # off the ferry onto the pier, not over by Odo
		"guild": room = "pass"; P.pos = PASS_GUILD + Vector2(0, 46); P.face = Vector2.DOWN
		"camp": room = "pass"; P.pos = PASS_CAMP + Vector2(0, 40); P.face = Vector2.DOWN
		_:
			var r := room
			room = ""; P.pos = door_out(r); P.face = door_face(r)

# ---- doors (v0.60): the one table of where each place lets you out, and which way you face when it does
# which way the screen wipes going in; anything not here is a plain door and fades
# rooms bigger than a screen, with their own coordinates and camera (world_wood.gd, world_cove.gd)
const ZONES := ["under", "thorn", "cove", "ridge", "hollow", "quarry", "waste", "hart", "fen"]
const ROOM_WIPE := {"under": "down", "hart": "up", "harthall": "up", "tmhall": "up", "ridge": "up", "hollow": "up", "fallcave": "up", "choir": "up", "cove": "right", "seacave": "up", "glade": "left", "orchard": "left", "fen": "left", "pasture": "up", "harbour": "down", "quarry": "right", "carvers": "up", "waste": "right", "dome": "up", "noon": "up", "boathouse": "up", "vault": "up", "pass": "up", "thorn": "left"}

func door_out(r: String) -> Vector2:
	match r:
		"house": return HOUSE_DOOR + Vector2(0, 40)
		"pass", "quarry", "vault", "guild", "camp": return MINE_DOOR + Vector2(0, 50)
		"glade": return GLADE_DOOR + Vector2(34, 0)
		"orchard": return ORCHARD_DOOR + Vector2(34, 0)
		"fen": return FEN_DOOR + Vector2(40, 0)
		"harbour", "isle": return HARBOUR_DOOR + Vector2(0, -10)
		"museum": return MUSEUM_DOOR + Vector2(0, 30)
		"cellar": return HOUSE_DOOR + Vector2(0, 40)
		"barn", "stable":
			for b in BUILD:
				if String(b.get("id", "")) == r: return bat(b) + Vector2(0, 44)
	if ROOM_DOORS.has(r): return ROOM_DOORS[r] + Vector2(0, 30)
	return vx_door_out(r)

func door_face(r: String) -> Vector2:
	if r in ["glade", "orchard", "fen", "thorn"]: return Vector2.RIGHT
	if r == "harbour": return Vector2.UP
	return Vector2.DOWN

# ---- travelling: the hero takes a step towards the door as the screen closes, then the swap runs under cover
var room_via: Dictionary = {}
var tr_step := Vector2.ZERO

func hero_screen() -> Vector2:
	return P.pos - cam.position + Vector2(640, 344) if cam != null else Vector2(640, 360)

# wherever you've just been put, you can walk away from it: a sofa where the bed lets you out, a villager on the
# doorstep. The nearest clear spot, or where you were if there's nothing near
func unstick() -> void:
	if not blocked(P.pos): return
	for r in range(1, 14):
		for k in 16:
			var p: Vector2 = P.pos + Vector2.from_angle(float(k) * TAU / 16.0) * float(r) * 14.0
			if not blocked(p): P.pos = p; return

func travel(swap: Callable, kind: String = "fade", step: bool = true) -> void:
	var from: Vector2 = P.pos
	var land := func():
		P.pos = from; tr_step = Vector2.ZERO      # the step was only for show: the swap sees where you really stood
		swap.call()
		unstick()
		P.moving = false; w_kb = Vector2.ZERO; w_buf = 0.0; w_roll = 0.0; w_stop = 0.0; w_block = false
		charge_tool = ""; charge_time = 0.0
		target = {}
		if not cam_over: cam_pos = P.pos
		cam.position = cam_for(cam_pos if cam_over else P.pos)
		last_area = area_of(P.pos) if room == "" else ""
		if pet_follows(): pet_pos = P.pos + Vector2(-26, 8)
	var ok: bool = Tr.go(land, kind, hero_screen())
	if ok and Tr.active():
		tr_step = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}.get(kind, P.face) if step else Vector2.ZERO
		if tr_step != Vector2.ZERO: P.face = tr_step

func travel_tick(dt: float) -> void:
	pops_tick(dt); fx_tick(dt); weather_tick(dt)
	P.moving = Tr.phase == "out" and tr_step != Vector2.ZERO
	if P.moving: P.pos += tr_step * 70.0 * dt; P.walk += dt * 9.0

# where the hero is, for coming back to after a fight or a card game
func here() -> Dictionary:
	return {"room": room, "pos": P.pos, "face": P.face, "out": room_out, "via": room_via}

# back from a fight or the card table: the same room and the same spot. Carried home beaten, it's Wick's door
func come_back() -> void:
	var r: Dictionary = G.ret
	G.ret = {}
	if r.is_empty(): return
	if bool(G.fight_result.get("lost", false)):
		G.s["lost_day"] = int(G.s.day)
		room = ""; room_via = {}; P.pos = ROOM_DOORS["healer"] + Vector2(0, 30); P.face = Vector2.DOWN
	else:
		room = String(r.room); room_out = r.out; room_via = r.via
		if room != "": pass_init(); vx_scene_enter(room)
		P.pos = r.pos; P.face = -Vector2(r.face)      # you come out of a gate with your back to it (after the line above: walking into a big area sets where you stand)
		if room == "guild": G.guild_refresh()
		if not G.fight_result.has("fight"): P.face = r.face   # a card game: you never left the table
	cam_pos = P.pos

# inside, the companion is still a companion: you can always reach down and make a fuss of it
func room_pet_target(pp: Vector2, best: Dictionary) -> Dictionary:
	if room == "stable" or not pet_follows(): return best
	var d: float = pp.distance_to(pet_pos)
	if d > 64.0: return best
	if not best.is_empty() and pp.distance_to(best.pos) <= d: return best
	return {"id": "petme", "pos": pet_pos, "r": 64.0, "label": "Pet %s" % String(G.pets()[G.pet_active()].name)}

func room_target() -> Dictionary:
	var pp: Vector2 = P.pos
	if vx_owns(room): return vx_room_target(pp)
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
		list.append({"id": "r:bed", "pos": bed_at() if in_bed() else Vector2(384, 346), "r": 60.0, "label": "Go to sleep" if in_bed() else "Get into bed"})
		list.append({"id": "r:kitchen", "pos": Vector2(840, 362), "r": 56.0, "label": "Kitchen and workbench"})
		list.append({"id": "r:plans", "pos": Vector2(700, 350), "r": 56.0, "label": "House plans: upgrade and furniture"})
		list.append({"id": "r:ward", "pos": Vector2(940, 360), "r": 80.0, "label": "Wardrobe: change your look"})
		list.append({"id": "r:board", "pos": Vector2(440, 576), "r": 48.0, "label": "The cellar trapdoor" if G.flag_get("cellar_found") else "A loose floorboard"})
	else:
		var rd: Dictionary = ROOMS[room]
		if room == "elder": list.append({"id": "bk", "pos": Vector2(420, 360), "r": 70.0, "label": "Dusty books"})
		list.append(person_target(String(rd.npc), rd.np, 100.0))
	var best := {}
	var bd := 1e9
	for t in list:
		var d: float = pp.distance_to(t.pos)
		if d <= t.r and d < bd: bd = d; best = t
	return room_pet_target(pp, best)

# ---------------------------------------------------------------- the miner's camp: a safe cave workshop (buy, then upgrade), a forge, a bench and the mine cart
const CAMP_COST := [[600, 0], [1800, 150], [5000, 400]]   # gold, stone (v0.45: was ore)
const CAMP_N := ["Rusted camp", "Miner's camp", "Foreman's camp", "Master's camp"]

func enter_camp() -> void:
	travel(enter_camp_now)

func enter_camp_now() -> void:
	room = "camp"
	P.pos = Vector2(640, 560); P.face = Vector2.UP
	toast("A lamplit cave workshop, hollowed out of the mountain.", 2.2)

# ---------------------------------------------------------------- the barn (upgrade and house animals) and the companion stable
const GLADE_BANK := Vector2(690, 330)
# Twelve places in the valley with something under them, in the same order as G.OSECRETS.
# You will never find these by walking over them: your companion smells one out per day.
const OSPOTS := [
	Vector2(940, 330), Vector2(1550, 560), Vector2(3048, 700) + TO, Vector2(3600, 2190),
	Vector2(3158, 1160) + TO, Vector2(6340, 3900), Vector2(6980, 4010), Vector2(300, 3480),
	Vector2(2900, 2860), Vector2(3872, 4410), Vector2(4172, 4430), Vector2(6620, 4270)]   # v0.55: the harbour's two on Lantern Quay, the gate's at the new gate


func glade_herb_pos(i: int) -> Vector2:
	return [Vector2(400, 540), Vector2(640, 530), Vector2(900, 550)][clampi(i, 0, 2)]

func glade_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Follow the deer path back to the farm"},
		person_target("wren", Vector2(720, 400), 90.0),
		{"id": "gl:spring", "pos": Vector2(870, 510), "r": 90.0, "label": "Hidden spring: drink" if int(G.s.get("spring_day", -1)) != int(G.s.day) else "Hidden spring (drunk today)"}]
	for i in G.HIVES:
		var lbl: String = ("Collect honey (%d)" % G.hive_yield(i)) if G.hive_ready(i) else ("Beehive (bees at work)" if G.hive_built(i) else "Install a beehive (%dg)" % G.HIVE_COST)
		list.append({"id": "gl:hive:%d" % i, "pos": Vector2(356 + i * 98, 490 + (18 if i % 2 == 1 else 0)), "r": 62.0, "label": lbl})
	if G.hs_open():
		var hl := "Hot spring: fill a bottle, or soak after 6pm"
		if int(G.s.get("hs_bottle_day", -1)) == int(G.s.day) and int(G.s.get("hs_soak_day", -1)) == int(G.s.day): hl = "Hot spring (bottle filled, soaked today)"
		list.append({"id": "gl:hot", "pos": HS_POS + Vector2(0, 66), "r": 80.0, "label": hl})
	elif St.status("spring") == "active":
		list.append({"id": "gl:hot", "pos": HS_POS + Vector2(0, 66), "r": 80.0, "label": "An old stone pool, choked with rubble"})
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
	if id == "gl:hot":
		if not G.hs_open():
			say_lines([{"who": "", "text": "A ring of old stones, cracked and tumbled in. Under the rubble, you can hear water moving, and the stones are warm."}]); return true
		open_menu("Wick's hot spring", [{"label": "Fill a bottle (one a day, for an animal)", "id": "bottle"}, {"label": "Soak (evenings, puts your energy back)", "id": "soak"}, {"label": "Back", "id": "no"}], func(c):
			if c == "bottle": toast(G.hs_bottle(), 3.0); G.save()
			elif c == "soak":
				var m: String = G.hs_soak()
				toast(m, 3.5)
				if m.begins_with("You sink"): Sfx.play("splash", -6.0); fade = 1.0; fade_to = 0.0
				G.save()
			return false)
		return true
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

# ---------------------------------------------------------------- hooks for world_valley.gd
# The layer above (world_valley.gd: Thistledown Pasture, the Old Quarry, the Old Seed House and the
# journal) overrides these. Core can't see that layer, so it calls through these empty stand-ins.
func vx_owns(_r: String) -> bool: return false
func vx_room_target(_pp: Vector2) -> Dictionary: return {}
func vx_interact(_id: String) -> bool: return false
func vx_blocked(_p: Vector2) -> bool: return false
func vx_leave() -> bool: return false
func vx_door_out(_r: String) -> Vector2: return P.pos
func vx_draw_back() -> void: pass
func vx_cam(focus: Vector2) -> Vector2: return focus
func vx_draw_zone(_f: Font) -> void: pass
func fauna_ds(_ds: Array) -> void: pass      # world_wild.gd: the animals, for a place that sorts its own drawing
func vx_node_sc(_it: String) -> float: return 1.6
func cast_spot(_from: Vector2, _face: Vector2) -> Vector2: return Vector2.INF      # world_dig.gd: where a line can land
func vx_node_ok(_i: int) -> bool: return true      # is this gather spot out of the water
func vx_room_ds(_ds: Array) -> void: pass
func vx_draw_ds(_e: Dictionary, _f: Font, _tms: float) -> void: pass
# ---- hooks for world_land.gd (the remade valley, v0.51): empty stand-ins here, overridden there
func lx_ground(_vis: Rect2) -> void: pass
func lx_cinder(_vis: Rect2) -> void: pass
func lava_solid() -> Array: return []
func forest_hole(_p: Vector2) -> bool: return false
func forest_floor_hole(_p: Vector2) -> bool: return false
func lx_harbour(_vis: Rect2, _ds: Array) -> void: pass
func lx_after_world() -> void: pass
func lx_ds(_ds: Array, _vis: Rect2) -> void: pass
func lx_draw_ds(_d: Dictionary, _f: Font) -> void: pass
func lx_blocked(_p: Vector2) -> bool: return false
func lx_tree_ok(_v: Vector2) -> bool: return true
func lx_targets(_list: Array, _pp: Vector2) -> void: pass
func lx_interact(_id: String) -> bool: return false
func lx_roads() -> void: pass
# a scatter for things in a line: hash_f drifts when only one of its numbers moves, and a row laid out with it climbs in steps
func jit(i: int, s: int) -> float: return fposmod(sin(float(i) * 127.1 + float(s) * 311.7) * 43758.5453, 1.0)
func in_acre(_p: Vector2) -> bool: return false      # world_acre.gd
func land(_i: int) -> bool: return false
func draw_vale_floor(_vis: Rect2) -> void: pass
func draw_petals(_o: Vector2) -> void: pass
func lx_main_edge(_e: Array) -> bool: return true
func lx_solids() -> Array: return []
func lx_rounds() -> Array: return []
func lx_forage_zones() -> Array: return []
func lx_village_edges(vis: Rect2, ds: Array) -> void: draw_forest(Rect2(VIL_W - 60.0, BAND_Y0, W - VIL_W + 60.0, H - BAND_Y0), vis, false, false, ds)
func vx_world_targets(_list: Array, _pp: Vector2) -> void: pass
func vx_world_interact(_id: String) -> bool: return false
func vx_draw_world_doors(_vr: Rect2) -> void: pass
func vx_pass_interact(_id: String) -> bool: return false
func vx_draw_journal(_o: Vector2, _f: Font) -> void: pass
func vx_draw_panel(_o: Vector2, _f: Font) -> void: pass
func vx_journal_input(_dir: String) -> bool: return false
func vx_pond_catch(_fish: String) -> String: return ""
func vx_map_labels(_lab: Callable) -> void: pass
func vx_map_people(_o: Vector2, _mr: Rect2, _sc: float, _f: Font, _lab: Callable) -> void: pass
func draw_pin(_o: Vector2, _f: Font) -> void: pass
var pin_h := 0.0      # how tall what's pinned is, on the screen (0: nothing)
func pin_menu() -> void: pass
func vow_menu() -> void: pass
func vx_away(_i: int) -> bool: return false
func vx_npc_away(_id: String) -> bool: return false
func vx_npc_items(_id: String, _its: Array) -> void: pass
func vx_npc_pick(_id: String, _c: String) -> bool: return false
func vx_tick(_dt: float) -> void: pass
func leg_caught(_k: String) -> bool: return false      # world_pick.gd
func vx_glide(_dt: float) -> void: mode = "play"      # carried along a line: the ridge's ladder and sledge
func vx_scene_enter(_r: String) -> void: pass
func vx_draw_trough() -> void: pass
func vx_world_ds(_ds: Array, _vis: Rect2) -> void: pass

# a villager's storyline: offer, conversation or hand-over, then the result as a toast
func story_talk(id: String) -> void:
	var so: Dictionary = St.npc_option(id)
	if so.is_empty(): return
	var r: Dictionary = St.npc_act(id, String(so.id))
	var lines: Array = []
	for ln in r.lines: lines.append({"who": String(ln[0]), "text": String(ln[1])})
	if not lines.is_empty(): say_lines(lines)
	if String(r.toast) != "": toast(String(r.toast), 4.0)
	G.save()

# ---------------------------------------------------------------- the wider valley
# Node and secret positions inside the two new rooms. Laid out by hand so nothing lands on the
# way out or on top of anything else.
const WILD_NODES := {
	"hart": [Vector2(560, 1700), Vector2(1080, 1290), Vector2(1560, 1390), Vector2(1960, 1560), Vector2(2390, 1340), Vector2(2200, 960), Vector2(300, 1030), Vector2(2280, 400)],
	"fen": [Vector2(2160, 890), Vector2(1390, 940), Vector2(1460, 470), Vector2(1010, 1260), Vector2(960, 700), Vector2(380, 1270)],
	"orchard": [Vector2(300, 352), Vector2(470, 256), Vector2(620, 462), Vector2(890, 352), Vector2(386, 576), Vector2(884, 576)],
	"pasture": [Vector2(330, 300), Vector2(520, 250), Vector2(300, 560), Vector2(560, 590), Vector2(980, 300)],
	"thorn": [Vector2(1290, 640), Vector2(520, 1440), Vector2(300, 700), Vector2(1110, 1420), Vector2(620, 170), Vector2(900, 190)],
	"ridge": [Vector2(470, 330), Vector2(860, 320), Vector2(1240, 300), Vector2(2260, 320), Vector2(330, 860), Vector2(1000, 1050), Vector2(2150, 830), Vector2(2700, 1040)],
	"hollow": [Vector2(180, 1050), Vector2(300, 1200), Vector2(980, 1200), Vector2(1140, 1230), Vector2(1880, 900), Vector2(1740, 1060), Vector2(1600, 380), Vector2(1730, 460)],
	"waste": [Vector2(330, 1210), Vector2(1210, 1090), Vector2(1900, 1190), Vector2(1500, 330), Vector2(2560, 470), Vector2(1050, 1340), Vector2(2180, 1260), Vector2(640, 420)],
	"cove": [Vector2(240, 430), Vector2(520, 390), Vector2(790, 450), Vector2(1000, 370), Vector2(110, 500), Vector2(560, 780), Vector2(1110, 730), Vector2(1470, 660)]}
const WILD_SECRETS := {
	"hart": [Vector2(2210, 1270), Vector2(1660, 1700), Vector2(1100, 1130)],
	"fen": [Vector2(1900, 1330), Vector2(800, 1130), Vector2(1600, 990)],
	"orchard": [Vector2(978, 468), Vector2(300, 262), Vector2(466, 506)],
	"pasture": [Vector2(420, 430), Vector2(1000, 560)],
	"thorn": [Vector2(1000, 700), Vector2(400, 1390), Vector2(1260, 1440)],
	"ridge": [Vector2(760, 830), Vector2(1880, 340), Vector2(2560, 860)],
	"hollow": [Vector2(1700, 350), Vector2(1050, 1240), Vector2(1900, 1020)],
	"waste": [Vector2(220, 640), Vector2(1700, 1270), Vector2(2000, 380)],
	"cove": [Vector2(380, 500), Vector2(900, 480), Vector2(640, 320)]}

# the gatherables, and the one spot your companion has decided is interesting today
func draw_wild_room() -> void:
	var k := wild_key()
	if k == "": return
	var tms := float(Time.get_ticks_msec()) / 1000.0
	for i in WILD_NODES[k].size():
		if not G.wnode_ready(k, i) or not vx_node_ok(i): continue
		var np: Vector2 = WILD_NODES[k][i]
		var it: String = G.wnode_item(k, i)
		draw_circle(np + Vector2(0, 8), 13, Color(0, 0, 0, 0.18))
		up(G.forage_node(it), np, vx_node_sc(it))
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
		if G.wnode_ready(k, i) and vx_node_ok(i):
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

# the pools you'd go in up to the neck: the same three shapes as tools/bake_rooms.py
# the three outdoor places that fit on one screen (v1.6): a whole picture each, right to the edges, with a snowy one for winter
const OUT_ROOMS := ["glade", "orchard", "pasture"]
func draw_out_room() -> void:
	var se: int = G.season()
	var nm: String = "room_%s%s.png" % [room, ["", "_s" if room == "orchard" else "", "_a", "_w"][se]]      # (the orchard's blossom is over by summer)
	draw_texture(Art.tex(nm), Vector2.ZERO, [Color(1.0, 1.0, 0.96), Color.WHITE, Color(1.0, 0.97, 0.92), Color.WHITE][se])

func draw_orchard_back() -> void:
	draw_out_room()
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var se: int = G.season()
	if se == 3: return
	for i in 16:                 # petals in spring, leaves the rest of the year
		var u: float = fposmod(tms * (0.05 + hash_f(i, 3) * 0.04) + hash_f(i, 5), 1.0)
		var at := Vector2(280.0 + hash_f(i, 7) * 720.0 + sin(tms * 0.9 + float(i)) * 22.0 + u * 60.0, 250.0 + hash_f(i, 11) * 220.0 + u * 130.0)
		draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(4, 2)), Color([Color("f8d0e0"), Color("8ec860"), Color("e0903c")][se], 0.9 * sin(u * PI)))

# Wick's hot spring (v0.50): the game's pool art among the glade's trees, steaming once it's open
const HS_POS := Vector2(620, 300)
func draw_hot_spring(tms: float) -> void:
	if not (G.hs_open() or St.status("spring") == "active"): return
	var open: bool = G.hs_open()
	Art.piece(self, "cl_pool", HS_POS + Vector2(0, 52), 0.72, Color(1.0, 0.97, 0.9) if open else Color(0.55, 0.52, 0.46))
	if not open:
		Art.piece(self, "dp_bones", HS_POS + Vector2(-14, 26), 1.2)
		Art.piece(self, "dp_bones", HS_POS + Vector2(26, 34), 0.9)
		return
	if G.pk("spring") == "reed":      # his teacher's way: clay, and reeds that took
		for rk in 11:
			var rb: float = float(rk) / 11.0 * TAU + 0.35
			if sin(rb) > 0.55: continue      # (you have to be able to get in)
			Art.piece(self, "a13_reedL" if rk % 3 == 0 else "a13_reedS", HS_POS + Vector2(cos(rb) * 62.0, sin(rb) * 50.0 + 18.0), 0.9 + 0.15 * hash_f(rk, 4))
	# Wick's lining: a ring of dressed stones round the rim
	else:
		for rk in 12:
			var ra: float = float(rk) / 12.0 * TAU + 0.2
			Art.piece(self, ["e2_rock1", "e2_rock2", "e2_rock3"][rk % 3], HS_POS + Vector2(cos(ra) * 60.0, sin(ra) * 54.0 + 12.0), 0.9, Color(0.86, 0.84, 0.80))
	# steam: soft puffs rising and drifting, more of it in the cold
	var n: int = 14 if G.season() == 3 else 9
	for k in n:
		var ph: float = fmod(tms * 0.22 + float(k) * 0.137, 1.0)
		var sp := HS_POS + Vector2((hash_f(k, 71) - 0.5) * 70.0 + sin(tms * 0.7 + float(k)) * 8.0, 10.0 - ph * 90.0)
		var sr: float = 10.0 + ph * 16.0
		draw_circle(sp, sr, Color(1, 1, 1, 0.24 * (1.0 - ph) * (1.25 if G.season() == 3 else 1.0)))

func draw_glade_back() -> void:
	draw_out_room()
	var tms := float(Time.get_ticks_msec()) / 1000.0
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
	draw_hot_spring(tms)
	for k in 7:
		var fp := Vector2(400.0 + float(k) * 85.0 + sin(tms * 0.6 + float(k)) * 30.0, 330.0 + float(k % 3) * 70.0 + cos(tms * 0.5 + float(k)) * 12.0)
		draw_circle(fp, 2.2, Color(1, 0.95, 0.5, 0.55 + 0.3 * sin(tms * 3.0 + float(k))))

# ---------------------------------------------------------------- Harbour Lantern and Lantern Isle
const HB_ODO := Vector2(520, 500)

# The pier and Lantern Isle (v1.7): each is one painted screen, tools/bake_harbour.py. Only what moves is drawn here.
func shore_pt(isle: bool, k: float, out: float) -> Vector2:
	var rr: Vector2 = Vector2(322, 174) if room == "skerry" else Vector2(292, 152)
	if not isle: return Vector2(k * 1280.0, 432.0 + 6.0 * sin(k * 14.08 + 0.6) + 4.0 * sin(k * 39.7) - out)
	var th: float = k * TAU
	var r: float = 1.02 + 0.018 * sin(th * 5.0 + 1.0) + 0.014 * sin(th * 9.0) + out / 190.0
	return Vector2(640.0 + rr.x * r * cos(th), 470.0 + rr.y * r * sin(th))

func draw_sea_back() -> void:
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var isle: bool = room != "harbour"
	draw_texture(Art.tex("room_%s.png" % room), Vector2.ZERO)
	# the light on the chop, drifting
	for i in 34:
		var p := Vector2(fposmod(hash_f(i, 3) * 1300.0 + tms * (4.0 + hash_f(i, 5) * 7.0), 1300.0) - 10.0, hash_f(i, 7) * (720.0 if isle else 400.0))
		if isle and ((p - Vector2(640, 470)) / Vector2(364, 206)).length() < 1.0: continue
		if not isle and Rect2(540, 270, 200, 200).has_point(p): continue
		draw_rect(Rect2(p.round(), Vector2(8.0 + floorf(hash_f(i, 9) * 9.0) * 2.0, 2)), Color(0.74, 0.92, 0.92, 0.10 + 0.14 * maxf(0.0, sin(tms * 1.3 + float(i) * 1.9))))
	# surf, running up and falling back
	for w in 2:
		var pts := PackedVector2Array()
		var n: int = 72 if isle else 54
		for i in n + 1:
			var k: float = float(i) / float(n)
			var v: Vector2 = shore_pt(isle, k, (3.0 if w == 0 else 15.0) + sin(tms * 1.1 + k * 25.0 + float(w) * 1.4) * (4.0 if w == 0 else 3.0))
			if not isle and v.x > 590.0 and v.x < 690.0:      # the pier's in the way
				if pts.size() > 1: draw_polyline(pts, Color(0.95, 0.98, 1.0, 0.80) if w == 0 else Color(0.85, 0.94, 1.0, 0.34), 3.0 if w == 0 else 2.0)
				pts = PackedVector2Array(); continue
			pts.append(v)
		if isle:                                            # and the landing stage
			var a := PackedVector2Array()
			for v2 in pts:
				if room == "isle" and (v2.y > 560.0 and absf(v2.x - 640.0) < 44.0 or v2.y < 400.0 and v2.x > 436.0 and v2.x < 856.0):
					if a.size() > 1: draw_polyline(a, Color(0.95, 0.98, 1.0, 0.80) if w == 0 else Color(0.85, 0.94, 1.0, 0.34), 3.0 if w == 0 else 2.0)
					a = PackedVector2Array()
				else: a.append(v2)
			pts = a
		if pts.size() > 1: draw_polyline(pts, Color(0.95, 0.98, 1.0, 0.80) if w == 0 else Color(0.85, 0.94, 1.0, 0.34), 3.0 if w == 0 else 2.0)
	# the ferry, on her rope
	if room == "skerry": return
	var bob: float = sin(tms * 1.6) * 2.0 if G.ferry_fixed() else 0.0
	var bp: Vector2 = Vector2(786, 672 + bob) if isle else Vector2(476, 420 + bob)
	var tie: Vector2 = Vector2(676, 630) if isle else Vector2(570, 296)
	Art.piece(self, "hb_ferry" if G.ferry_fixed() else "hb_ferry_rot", bp, 1.0)
	var bow: Vector2 = bp + (Vector2(-88, -66) if isle else Vector2(88, -70))
	draw_polyline(PackedVector2Array([bow, (bow + tie) * 0.5 + Vector2(0, 10), tie]), Color(0.80, 0.68, 0.46), 2.0)
	# gulls
	for gu in 3:
		var ga2: float = tms * (0.22 + float(gu) * 0.06) + float(gu) * 2.1
		var gp := Vector2(640.0 + cos(ga2) * (330.0 + float(gu) * 70.0), 190.0 + sin(ga2 * 1.7) * 48.0 + float(gu) * 22.0).round()
		var fl: float = roundf(sin(tms * 3.4 + float(gu)) * 4.0)
		draw_line(gp + Vector2(-8, fl), gp, Color(0.96, 0.96, 0.98, 0.9), 2.0); draw_line(gp, gp + Vector2(8, fl), Color(0.96, 0.96, 0.98, 0.9), 2.0)

# the evening, and the lantern burning through it. Drawn over everybody
func draw_sea_front() -> void:
	var sky: Color = sky_tint()
	if sky.a > 0.004: draw_rect(Rect2(0, 0, 1280, 720), sky)
	if room == "skerry" or not G.flag_get("lantern_lit"): return
	var tms := float(Time.get_ticks_msec()) / 1000.0
	var lp: Vector2 = Vector2(640, 306) if room == "isle" else Vector2(930, 318)
	var k: float = 1.0 if G.is_dark() else 0.35
	draw_rect(Rect2(lp + Vector2(-18, -20), Vector2(36, 42)), Color(1.0, 0.86, 0.46, 0.55 * k)); draw_rect(Rect2(lp + Vector2(-8, -14), Vector2(16, 32)), Color(1.0, 0.96, 0.78, 0.7 * k))
	for i in 4: draw_circle(lp, 150.0 - float(i) * 34.0 + 3.0 * sin(tms * 3.0 + float(i)), Color(1.0, 0.80, 0.40, 0.055 * k))

func harbour_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 586), "r": 60.0, "label": "Climb back up the shingle path"},
		person_target("odo", HB_ODO, 90.0),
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
				var sail := func():
					room = "isle"; P.pos = Vector2(640, 560); P.face = Vector2.UP
					toast("The ferry glides across the black water to Lantern Isle.", 2.5); G.save()
				travel(sail, "right", false)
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
		if i < apos.size() and int(G.s.herd[i].get("pen", 0)) == 3 and not vx_away(i): list.append({"id": "an:%d" % i, "pos": apos[i].pos, "r": 58.0, "label": animal_label(i)})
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
		person_target("bree", Vector2(780, 480), 90.0),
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
	travel(enter_guild_now)

func enter_guild_now() -> void:
	room = "guild"; P.pos = Vector2(640, 560); P.face = Vector2.UP
	G.guild_refresh()
	toast("The Adventurers' Guild. Rank: %s." % G.GUILD_RANKS[G.guild_rank()][0], 2.2)

func guild_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 596), "r": 60.0, "label": "Step back out onto the pass"},
		{"id": "g:pip", "pos": Vector2(640, 400), "r": 100.0, "label": "Talk to Guildmaster Pip"} if room_staffed(room) else person_target("pip", Vector2(640, 400), 100.0),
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
		var its: Array = [{"label": "Enter the Wave Trial" + (" (best: %d wave%s held)" % [best, "" if best == 1 else "s"] if best > 0 else ""), "id": "go"}, {"label": "Not now", "id": "no"}]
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
	travel(cellar_go_now, "down", false)

func cellar_go_now() -> void:
	room = "cellar"; P.pos = Vector2(640, 560); P.face = Vector2.UP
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
	Sfx.play("move", -4.0)
	travel(cart_ride_now.bind(k), "left" if G.CART_STOPS[k].pos.x < P.pos.x else "right", false)

func cart_ride_now(k: String) -> void:
	P.pos = G.CART_STOPS[k].pos + Vector2(0, 46); P.face = Vector2.DOWN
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
	var c0: Vector2i = Vector2i((saved_pos / 16.0).round()) if ZONES.has(rn) and saved_room == rn else Vector2i(40, 35)      # a big area is walked from where you're standing
	var q: Array = [c0]
	seen[c0] = true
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
	var cols: int = int(WX / step) + 1
	var rows: int = int(H / step) + 1
	var seen := PackedByteArray(); seen.resize(cols * rows)
	var q: Array = []
	# the farm, the village and the temple are joined by gate transitions, so each is flooded from its own side of the gate
	for st in [Vector2(1000, 760), VIL_GATE + Vector2(0, 20), TGATE_T + Vector2(30, 0), CGATE_C + Vector2(0, 26)]:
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

func fest_at() -> Vector2: return FEST_POS      # world_fest.gd
func draw_festival() -> void:
	if G.fest_key() == "": return
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(FEST_POS): return
	up("a9_stall", FEST_POS + Vector2(0, 20), 1.6)
	var f2: Font = ThemeDB.fallback_font
	upf(FEST_POS.y + 38.0, func(): Art.person(self, "hl_F121", FEST_POS + Vector2(92, 38), Vector2.LEFT, false, float(Time.get_ticks_msec())))
	upf(FEST_POS.y + 300.0, func(): Art.ds(self, f2, FEST_POS + Vector2(52, -10), "Vesper", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.85)))
	if G.fest_key() != "derby": upf(FEST_POS.y + 300.0, func(): Art.otext(self, f2, FEST_POS + Vector2(0, -92), String(G.FEST[G.fest_key()].n), 16, Color("ffe08a"), 220.0))

func draw_glade_gate() -> void:
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(GLADE_DOOR): return
	up("a11_arch", GLADE_DOOR + Vector2(0, -6), 1.6)

func draw_wild_gates() -> void:
	var vr := Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880))
	vx_draw_world_doors(vr)
	if vr.has_point(ORCHARD_DOOR):
		up("cl_apple", ORCHARD_DOOR + Vector2(-46, 8), 1.1)
		up("cl_pear", ORCHARD_DOOR + Vector2(46, 2), 1.1)
		up("a13_post", ORCHARD_DOOR + Vector2(0, 6), 0.9)
		queue_tag(Rect2(ORCHARD_DOOR + Vector2(-80, -82), Vector2(160, 22)), ORCHARD_DOOR + Vector2(-80, -58), "The Old Orchard", 160.0)
	if vr.has_point(FEN_DOOR):
		for rd in 7:
			var rp: Vector2 = FEN_DOOR + Vector2(-52.0 + float(rd) * 17.0, 10.0 + sin(float(rd)) * 6.0)
			Art.piece(self, "cl_tuft", rp, 0.8, Color(0.78, 0.84, 0.56))
		up("a13_post", FEN_DOOR + Vector2(0, 6), 0.9)
		queue_tag(Rect2(FEN_DOOR + Vector2(-80, -82), Vector2(160, 22)), FEN_DOOR + Vector2(-80, -58), "The Hollow Fen", 160.0)

func draw_museum_gate() -> void:
	if not Rect2(cam.position - Vector2(760, 440), Vector2(1520, 880)).has_point(MUSEUM_DOOR): return
	# queued like the other place names so it is drawn over the world (the plaza bench used to cover half of it)
	queue_tag(Rect2(MUSEUM_DOOR + Vector2(-70, -80), Vector2(140, 22)), MUSEUM_DOOR + Vector2(-70, -56), "Curator's Hall", 140.0)

func BDAYS_HAS(id: String) -> bool:
	return G.BDAYS.has(id)

func museum_target(pp: Vector2) -> Dictionary:
	var list: Array = [
		{"id": "r:out", "pos": Vector2(640, 586), "r": 60.0, "label": "Step outside"},
		person_target("fenn", Vector2(480, 480), 90.0),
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
		Art.audit_add("cart_stop_" + k, Rect2(cp.x - 64, cp.y - 40, 130, 72))
		if built: up("dp_cm_cartB", cp + Vector2(0, 22), 1.5)
		else:
			# a little wooden sign: this stop can be restored
			draw_rect(Rect2(cp.x - 2, cp.y - 30, 4, 34), Color("4a3018"))
			draw_rect(Rect2(cp.x - 22, cp.y - 40, 44, 18), Color("2e1e10")); draw_rect(Rect2(cp.x - 21, cp.y - 39, 42, 16), Color("9a6a3a"))
			Art.ds(self, ThemeDB.fallback_font, Vector2(cp.x - 21, cp.y - 27), "CART", HORIZONTAL_ALIGNMENT_CENTER, 42, 10, Color("2e1e10"))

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
		its.append({"label": ("%s  %dg%s" % ["Claim the camp" if tier == 0 else "Upgrade to %s" % CAMP_N[tier + 1], cs[0], (" + %d stone" % G.build_stone(int(cs[1]))) if int(cs[1]) > 0 else ""]), "id": "up"})
	else: its.append({"label": "The camp is fully upgraded", "id": "no"})
	if tier >= 1: its.append({"label": "Rest by the lamp (full energy, once a day)", "id": "rest"})
	its.append({"label": "Done", "id": "done"})
	open_menu("%s   Gold %d   Stone %d   Ore %d   Bars %d" % [CAMP_N[tier], G.s.gold, G.stone(), G.s.ore, int(G.s.get("bars", 0))], its, func(a):
		if a == "up" and tier < 3:
			var cs2: Array = CAMP_COST[tier]
			if G.s.gold >= int(cs2[0]) and G.stone() >= G.build_stone(int(cs2[1])):
				G.s.gold -= int(cs2[0]); G.stone_take(G.build_stone(int(cs2[1]))); G.s.camp = tier + 1
				toast("%s ready. %s" % [CAMP_N[tier + 1], ["Furnace, bench and mine cart are working.", "Bulk smelting and the Keen Edge are unlocked.", "Smelt everything, and the Crystal Lantern."][tier]], 3.0)
			else: toast("Needs %dg%s." % [cs2[0], (" and %d stone" % G.build_stone(int(cs2[1]))) if int(cs2[1]) > 0 else ""], 1.8)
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

# the cave rooms (v2.8): each is one baked picture, walls, floor and light together (tools/bake_caves.py)
const CAVES := ["camp", "seacave", "fallcave", "choir", "carvers", "vault"]
func cave_back(nm: String = room) -> void:
	var t: Texture2D = Art.tex("cave_%s.png" % nm)
	if t != null: draw_texture_rect(t, Rect2(0, 0, 1280, 720), false)

func draw_camp_back() -> void:
	cave_back()
	# rails to the cart
	for k in 13: draw_rect(Rect2(776.0 + float(k) * 18.0, 562, 7, 32), Color("1c100c")); draw_rect(Rect2(776.0 + float(k) * 18.0, 562, 6, 30), Color("5a3820")); draw_rect(Rect2(776.0 + float(k) * 18.0, 562, 6, 2), Color("8a5c34"))
	for y in [568.0, 584.0]: draw_rect(Rect2(768, y, 246, 4), Color("2a2c34")); draw_rect(Rect2(768, y, 246, 2), Color("a0a8b4"))
	if int(G.s.get("camp", 0)) < 1: draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.35))      # not claimed yet: the lamps are low

# Interiors were flat: one repeated floor tile, no shadows, no sense of where the light came from,
# and the room floating on pure black. These three give a room a lit middle and dark corners.
const ROOM_R := Rect2(256, 140, 768, 480)
# where the windows are in the baked rooms: x, then y, width and height in half pixels (tools/bake_inside.py has the same)
const WINS := {
	"house": [[560, 86, 26, 30], [712, 86, 26, 30]], "market": [[380, 88, 30, 26], [900, 88, 30, 26]],
	"healer": [[400, 84, 34, 28], [900, 84, 34, 28]], "elder": [[512, 82, 26, 30], [768, 82, 26, 30]],
	"museum": [[360, 82, 22, 36], [920, 82, 22, 36]],
	"hm_tolly": [[340, 84, 26, 28], [940, 84, 26, 28]], "hm_wren": [[376, 86, 26, 28], [920, 86, 26, 28]],
	"hm_fenn": [[376, 80, 24, 30], [920, 80, 24, 30]], "hm_bree": [[376, 84, 28, 28], [916, 84, 28, 28]],
	"hm_marta": [[376, 84, 28, 28], [900, 84, 28, 28]], "hm_brann": [[400, 90, 24, 24], [910, 90, 24, 24]],
	"hm_odo": [[352, 82, 26, 28], [560, 82, 26, 28]], "hm_wick": [[340, 82, 24, 28], [954, 82, 24, 28]],
	"hm_pip": [[380, 84, 26, 26], [880, 84, 26, 26]], "inn": [[640, 86, 26, 26], [896, 86, 26, 26]]}

# an indoor room is one picture (v1.7). The glass goes dark at night, and white along the bottom when there's snow out
func draw_inside(nm: String) -> void:
	draw_texture(Art.tex("in_%s.png" % nm), Vector2.ZERO)
	var h: float = fposmod(float(G.s.time), 24.0)
	var dk: float = 0.74 * (1.0 - clampf((h - 5.0) / 2.0, 0.0, 1.0) * clampf(((19.0 if G.season() == 3 else 20.5) - h) / 2.5, 0.0, 1.0))
	for w in WINS.get(nm, []):
		var o := Vector2(float(w[0]) - float(w[2]), float(w[1]) * 2.0)
		var hw: float = float(w[2]) - 2.0
		for side in 2:
			var px: float = o.x + float(side) * (hw + 4.0)
			if int(G.s.wx) == 1 or int(G.s.wx) == 2:                  # a wet sky
				draw_rect(Rect2(px, o.y, hw, float(w[3]) - 1.0), Color(0.46, 0.53, 0.60, 0.62)); draw_rect(Rect2(px, o.y + float(w[3]) + 4.0, hw, float(w[3]) - 4.0), Color(0.40, 0.48, 0.54, 0.45))
			if G.season() == 3: draw_rect(Rect2(px, o.y + float(w[3]) * 1.36, hw, float(w[3]) * 0.64), Color(0.93, 0.96, 1.0, 0.86))
			if dk > 0.01:
				draw_rect(Rect2(px, o.y, hw, float(w[3]) - 1.0), Color(0.04, 0.06, 0.18, dk))
				draw_rect(Rect2(px, o.y + float(w[3]) + 4.0, hw, float(w[3]) - 4.0), Color(0.04, 0.06, 0.18, dk))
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
	if day > 0.05 and WINS.has(room):
		for wd in WINS[room]:
			var wx2: float = float(wd[0])
			for i in 7:
				var k: float = float(i) / 6.0
				var ww: float = 58.0 + k * 92.0
				draw_rect(Rect2(wx2 - ww * 0.5, 296.0 + k * 150.0, ww, 25.0), Color(1.0, 0.94, 0.72, 0.055 * day * (1.0 - k * 0.6)))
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
	if ZONES.has(room):
		vx_draw_zone(f); return
	draw_rect(Rect2(0, 0, 1280, 720), Color("15110e"))
	var rd: Dictionary = ROOMS[room]
	var baked: bool = (CAVES.has(room) or room == "harthall") or FileAccess.file_exists("res://art/in_%s.png" % room)
	if room == "camp": draw_camp_back()
	elif room == "orchard": draw_orchard_back()
	elif vx_owns(room): vx_draw_back()
	elif room == "glade": draw_glade_back()
	elif room == "harbour" or room == "isle": draw_sea_back()
	else: draw_inside(room)
	if not OUT_ROOMS.has(room) and not room in ["harbour", "isle", "skerry"]:
		# the way out: a worn mat on a stone sill, rather than a brown box
		if not baked: draw_rect(Rect2(598, 592, 84, 30), Color("4a4036"))
		if not baked: draw_rect(Rect2(602, 596, 76, 22), Color("6a4a26"))
		for mi in 6:
			if not baked: draw_rect(Rect2(606.0 + float(mi) * 12.0, 598, 7, 18), Color("7d5a30"))
		if not baked: draw_rect(Rect2(598, 592, 84, 30), Color("241a10"), false, 2.0)
		Art.ds(self, f, Vector2(440, 118 if baked else 134), rd.n.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 400, 16, Color("f0e0c0"))
	if room == "glade":
		for hi2 in G.GLADE_HERBS:
			if G.glade_herb_ready(hi2): up(G.forage_node(String(G.glade_herb_item(hi2))), glade_herb_pos(hi2), 1.6)
	if WILD_NODES.has(room): draw_wild_room()
	var ds: Array = []
	for d in room_pieces(room):
		if float(d[2]) >= 300.0: room_shadow(String(d[0]), Vector2(d[1], d[2]), float(d[3]))
		if d[3] >= 3.0: Art.piece(self, d[0], Vector2(d[1], d[2]), d[3])
		else: ds.append({"y": float(d[2]), "k": "p", "d": d})
	if rd.has("npc"): ds.append({"y": rd.np.y + 8.0, "k": "n" if room_staffed(room) else "note"})
	if room == "barn":
		for bi in mini(apos.size(), G.s.herd.size()):
			if int(G.s.herd[bi].get("pen", 0)) == 3 and not vx_away(bi): ds.append({"y": apos[bi].pos.y, "k": "banimal", "i": bi})
	if room == "stable":
		for si in G.pets().size(): ds.append({"y": stable_spot(si).y, "k": "spet", "i": si})
	vx_room_ds(ds)
	if room != "" and pet_follows(): ds.append({"y": pet_pos.y, "k": "wpet"})
	ds.append({"y": BED.y + 0.5 if in_bed() else P.pos.y + 8.0, "k": "me"})
	if room == "house" and dani_abed() and not in_bed(): ds.append({"y": BED.y + 0.5, "k": "danibed"})
	for u in up_q: ds.append({"y": u.y, "k": "u", "u": u})
	up_q.clear()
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
				Art.ds(self, f, sps + Vector2(-40, -36), String(sph.name) + ("  (with you)" if e.i == G.pet_active() else ""), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color(1, 1, 1, 0.85))
			"wpet":
				var wph: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(wph.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, tms, 1.5)
				Art.ds(self, f, pet_pos + Vector2(-40, -34), String(wph.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
			"ghost": draw_place(f)
			"danibed": draw_in_bed(tms)
			"u":
				if String(e.u.k) == "p": Art.piece(self, e.u.nm, e.u.p, e.u.sc, e.u.mod)
				else: e.u.f.call()
			"vx": vx_draw_ds(e, f, tms)
			"p":
				Art.flat = false; Art.piece(self, e.d[0], Vector2(e.d[1], e.d[2]), e.d[3]); Art.flat = true      # (thins if you're behind it: Art.thin)
			"note": Art.piece(self, "na_scroll", rd.np + Vector2(0, 2.0 + sin(tms / 500.0) * 1.5), 1.0)
			"n": draw_worker(String(rd.npc), rd.np + Vector2(0, 8), tms)
			"me":
				if in_bed():
					draw_in_bed(tms)
				else:
					draw_circle(P.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
					draw_me(P.pos + Vector2(0, 8), tms)
	if room in ["harbour", "isle", "skerry"]: draw_sea_front()
	elif OUT_ROOMS.has(room):
		var sky: Color = sky_tint()
		if sky.a > 0.004: draw_rect(Rect2(0, 0, 1280, 720), sky)
	else: draw_room_light()      # out of doors

# ---------------------------------------------------------------- npc menus
func c2_feast() -> void:
	if not G.is_fair():
		say_lines([{"who": "Elder Ashe", "text": "A feast needs a festival. Come to me on the last day of the season, the Lantern Fair, and the whole village will bring a plate."}]); return
	G.s.flags["c2_feast"] = true
	for nid in G.NPCS: G.add_friend(nid, 30)
	G.s.gold += 400
	G.save()
	say_lines([{"who": "", "text": "Somebody's pushed all the tables in the village together. None of them match. There's a gap in the middle that everybody's pretending is on purpose."},
		{"who": "Marta Reed", "text": "Pie's this end. And don't let Wick tell you he's eaten."},
		{"who": "Wick", "text": "I HAVE eaten. I've started writing it down."},
		{"who": "Tolly the Diver", "text": "Who's that chair for?"},
		{"who": "Elder Ashe", "text": "Lay a table properly and there's always one over."},
		{"who": "", "text": "Brann's already pulled it up to the table. He puts a plate at it. Nobody says who for, and everybody passes it the potatoes."},
		{"who": "", "text": "(Everyone's a bit closer. +30 friendship with the whole village, and +400g from the feast fund.)"}])

const NOTE_ITEMS := ["shop", "smith", "raise", "ring", "charge", "mend", "cloud", "herb"]    # what still runs on trust when they're out
func npc_menu(id: String, away: bool = false) -> void:
	var n: Dictionary = G.NPCS[id]
	var its: Array = [{"label": "Talk", "id": "talk"}, {"label": "Give a gift", "id": "gift"}, {"label": ("Request  (!)" if (not G.req_current(id).is_empty() and G.hearts(id) >= int(G.req_current(id).h)) else "Request"), "id": "req"}]
	var so: Dictionary = St.npc_option(id)
	if not so.is_empty(): its.insert(1, {"label": String(so.label), "id": "story"})
	vx_npc_items(id, its)
	if n.role == "shop" and not is_rest_day(id): its.append({"label": "Buy seeds", "id": "shop"})
	if n.role == "smith" and not is_rest_day(id):
		its.append({"label": "Smithy: ore and upgrades", "id": "smith"})
		its.append({"label": "Commission a farm building", "id": "raise"})
		if G.ring_offer() != "": its.append({"label": G.ring_offer(), "id": "ring"})
		if G.flag_get("quarry_charges"): its.append({"label": "Buy a quarry charge  %dg   (have %d)" % [G.CHARGE_COST, G.crops_of("quarry_charge")], "id": "charge"})
	if id == "ashe" and G.flag_get("land_peaks") and not G.s.get("cloud", false): its.append({"label": "Buy a Cloudwing  1800g", "id": "cloud"})
	if id == "odo" and not G.ferry_fixed(): its.append({"label": "Mend the ferry  %dg" % G.FERRY_COST, "id": "mend"})
	if id == "ashe" and G.c2_all() and not G.flag_get("c2_feast"): its.append({"label": "Host the village feast", "id": "feast"})
	var rj: Dictionary = G.rad_for(id)
	if not rj.is_empty(): its.append({"label": ("Odd job: hand it in" if G.rad_done(rj) else "Odd job: how is it going?"), "id": "job"})
	if n.role == "heal" or id == "ashe": its.append({"label": "What should I do next?", "id": "next"})
	if G.CARD_RIVALS.has(id): 
		var clf: int = Cl.left_with(id)
		its.append({"label": "Play Summonforge" + ("   (%d card%s to win)" % [clf, "" if clf == 1 else "s"] if clf > 0 else ""), "id": "cards"})
	if away: its = its.filter(func(i): return String(i.id) in NOTE_ITEMS)
	its.append({"label": "Leave", "id": "no"})
	if away:
		var back: float = npc_due(id)
		var nt: String = "\"I'm %s. %s\"  %s" % [npc_whereabouts(id), ("Back about %s." % hfmt(back)) if back >= 0.0 else "Back in the morning.", npc_short(id)]
		if its.size() == 1: say_lines([{"who": "", "text": "A note on the side. " + nt}]); return
		open_menu("Honesty box.   " + nt, its, npc_pick.bind(id)); return
	var hs := ""
	for i in G.hearts(id): hs += "<3 "
	open_menu("%s   %s" % [n.n, hs], its, npc_pick.bind(id))

func npc_pick(a, id: String) -> bool:
		var n: Dictionary = G.NPCS[id]
		match a:
			"talk": npc_talk(id)
			"gift": npc_gift(id)
			"req": npc_request(id)
			"story": story_talk(id)
			"charge": toast(G.charge_buy(), 2.5); G.save()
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
			"cards": card_table(id)
			"smith": smith_menu()
			"next": say_lines([{"who": n.n, "text": objective()}])
			"cloud":
				if G.s.gold >= 1800: G.s.gold -= 1800; G.s.cloud = true; G.save(); toast("Cloudwing acquired! Press M (or %s) to ride in the open world." % Inp.pname("lock"), 3.5)
				else: toast("Not enough gold (1800g).", 1.5)
			_: vx_npc_pick(id, String(a))
		return false

# the card table: Summonforge against this villager (cards.tscn); the result comes back as a toast via G.fight_result
func card_table(id: String, night: bool = false) -> void:
	if soak: return
	G.s.pos = pos_arr()
	G.save()
	G.card_duel = {"opp": id, "night": night}
	G.ret = here()
	Tr.scene("res://cards.tscn")

# the card book: from the pause menu, or straight into a pack you've just bought
func card_book(pack: String = "") -> void:
	if soak: return
	G.s.pos = pos_arr()
	G.save()
	G.card_duel = {} if pack == "" else {"pack": pack}
	G.ret = here()
	Tr.scene("res://cardbook.tscn")

func shop_packs() -> void:
	var its: Array = []
	for f in Cl.FACS:
		var n: int = Cl.pack_pool(f).size()
		its.append({"label": "%s pack  %dg   %s" % [Cl.FAC_N[f], Cl.PACK_COST, "%d still to find" % n if n > 0 else "you have them all"], "id": f})
	if Cl.packs() > 0: its.append({"label": "Open your packs  (%d)" % Cl.packs(), "id": "open"})
	its.append({"label": "Done", "id": "done"})
	var left: int = Cl.pack_left()
	open_menu("Summonforge packs, %d new cards in each   Gold: %d   %s" % [Cl.PACK_N, int(G.s.gold), "%d left today" % left if left > 0 else "Sold out today"], its, func(c):
		if c == "done": call_deferred("shop_menu"); return false
		if c == "open": call_deferred("card_book"); return false
		var why: String = Cl.pack_buy(String(c))
		if why != "": toast(why, 2.5); call_deferred("shop_packs"); return false
		Sfx.play("coin", -4.0); G.save()
		call_deferred("card_book", String(c))
		return false)

# for folk.gd: at work, at home, at one of the week's gatherings, or just out
func npc_where(id: String) -> String:
	if room != "": return "home" if room.begins_with("hm_") or room == "elder" else "work"
	var g: Dictionary = Fk.gather_now()
	return "gather" if not g.is_empty() and id in g.who and npcs.has(id) and String(npcs[id].at) == String(g.at) else "out"

func npc_talk(id: String) -> void:
	var n: Dictionary = G.NPCS[id]
	var ch: int = clampi(int(G.s.bosses), 0, 4)
	var lines: Array = []
	var first: bool = not G.s.talked.get(id, false)
	if not G.s.has("tk_ch"): G.s["tk_ch"] = {}
	# what they have to say about how the story stands, once; after that, their own lives
	if int(G.s.tk_ch.get(id, -1)) != ch: G.s.tk_ch[id] = ch; lines = G.TALK[id][ch]
	else: lines = Fk.talk(id, npc_where(id), 2 if first else 1, rng)
	if lines.is_empty(): lines = G.TALK[id][ch]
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
		toast("The Quiet Hearth: %d of 5" % G.C2_DISH.keys().filter(func(k): return G.flag_get("c2_" + k)).size(), 3.0)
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
		if mode == "dlg": return false      # it had something to say first
		call_deferred("paged_menu", title, items_fn, act, page)
		return false)

func chest_menu() -> void:
	open_menu("Storage chest   %d/%d slots" % [G.chest_used(), G.chest_cap()], [{"label": "Put things in", "id": "put"}, {"label": "Take things out", "id": "get"},
		{"label": "Quick stack (move matching items)", "id": "quickstack"},
		{"label": "Bigger chest (+30 slots)  300g + 5 ore" if int(G.s.get("chest_up", 0)) < 3 else "Chest is at its biggest", "id": "up"}, {"label": "Close", "id": "no"}], func(a):
		match a:
			"put": call_deferred("paged_menu", "Put in the chest", func(): return chest_put_items(), func(i): toast(G.chest_put(i), 1.4))
			"get": call_deferred("paged_menu", "Take from the chest", func(): return chest_get_items(), func(i): toast(G.chest_get(i), 1.4))
			"quickstack": toast(G.chest_quick_stack(), 2.0)
			"up":
				if int(G.s.get("chest_up", 0)) >= 3: toast("It won't go any bigger.", 1.4)
				elif G.s.gold >= 300 and G.s.ore >= 5: G.s.gold -= 300; G.s.ore -= 5; G.s.chest_up = int(G.s.get("chest_up", 0)) + 1; G.save(); toast("Chest enlarged: %d slots." % G.chest_cap(), 2.0)
				else: toast("Needs 300g and 5 ore.", 1.6)
		return false)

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
				shut.append({"label": "%s  (learned at %s)" % [d.n, G.dish_why(k)], "id": "__x:" + k})
			elif not G.dish_can_cook(k):
				short.append({"label": "%s  short  (%s)" % [d.n, need], "id": "__s:" + k})
			else:
				ready.append({"label": "%s  +%d energy  (%s)" % [d.n, int(d.en), need], "id": "c:" + k})
		out.append_array(ready); out.append_array(short); out.append_array(shut)
		out.append({"label": "Craft sprinkler  3 ore, 40g", "id": "sprinkler"})
		out.append({"label": "Craft animal feed x10  (2 turnips)", "id": "feed"})
		out.append({"label": "Craft a mine cart  4 ore, 80g  (have %d)" % int(G.s.get("cart_items", 0)), "id": "mcart"})
		return out, func(i):
		if i.begins_with("c:"): toast(G.dish_cook(i.substr(2)), 1.8)
		elif i == "sprinkler":
			if not bag_ok("seeds", "sprinkler"): pass
			elif G.s.ore >= 3 and G.s.gold >= 40: G.s.ore -= 3; G.s.gold -= 40; G.inv_add("seeds", "sprinkler"); toast("Crafted a sprinkler.", 1.6)
			else: toast("Needs 3 ore and 40g.", 1.4)
		elif i == "feed":
			if G.crops_of("turnip") >= 2: G.take_any("turnip", 2); G.s.feed += 10; toast("Crafted 10 animal feed.", 1.6)
			else: toast("Needs 2 turnips.", 1.4)
		elif i == "mcart":
			if G.s.ore >= 4 and G.s.gold >= 80: G.s.ore -= 4; G.s.gold -= 80; G.s.cart_items = int(G.s.get("cart_items", 0)) + 1; toast("Crafted a mine cart. In the mine press C to place it.", 2.5)
			else: toast("Needs 4 ore and 80g.", 1.4)
		elif i.begins_with("__s:"): toast("You're short of something for that.", 1.8)
		elif i.begins_with("__x:"): toast("Get to know them better to learn that recipe.", 1.8))

func shop_menu() -> void:
	var shi: Array = [{"label": "Buy seeds", "id": "seeds"}, {"label": "Animals and feed", "id": "animals"}, {"label": "Summonforge card packs  %dg" % Cl.PACK_COST, "id": "packs"}]
	if not G.gh_owned(): shi.append({"label": "Glasshouse for the old field  %dg" % G.GH_COST, "id": "gh"})
	shi.append({"label": "Done", "id": "done"})
	open_menu("Marta's stall   Gold: %d" % G.s.gold, shi, func(c):
		if c == "gh": toast(G.gh_buy(), 3.5); G.save()
		elif c == "seeds": call_deferred("shop_seeds")
		elif c == "animals": call_deferred("shop_animals")
		elif c == "packs": call_deferred("shop_packs")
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
			its.append({"label": "%s seeds  %dg   (%s%s)" % [String(c).capitalize(), G.seed_cost(c), "%d days, sells %dg" % [int(G.CROPS[c].days), int(G.CROPS[c].sell * 1.2)] if not G.too_late(c) else "%d days: too late now" % int(G.CROPS[c].days), ", have %d" % int(G.s.seeds.get(c, 0)) if int(G.s.seeds.get(c, 0)) > 0 else ""], "id": c})
		else:
			its.append({"label": "%s seeds  %dg  (out of season)" % [String(c).capitalize(), G.seed_cost(c)], "id": "__oos_" + c})
	its.append({"label": "Scarecrow  %dg   (have %d)" % [G.SCARE_COST, int(G.s.seeds.get("scarecrow", 0))], "id": "scarecrow"})
	its.append({"label": "Sprinkler  150g + 1 ore   (have %d)" % int(G.s.seeds.get("sprinkler", 0)), "id": "sprinkler"})
	its.append({"label": "Crab pot  %dg   (have %d)" % [G.POT_COST, int(G.s.seeds.get("crab_pot", 0))], "id": "crab_pot"})
	if G.pack_rows() < 4: its.append({"label": "A bigger backpack: a fourth row  %dg" % G.ROW4_COST, "id": "pack_row"})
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
		if c == "pack_row":
			toast(G.pack_buy_row(), 2.4)
			call_deferred("shop_seeds")
			return false
		# everything here goes in the backpack, so a full one stops the sale before any gold changes hands
		if c != "done" and not bag_ok("seeds", c): return true
		if c == "scarecrow":
			if G.s.gold >= G.SCARE_COST:
				G.s.gold -= G.SCARE_COST; G.inv_add("seeds", "scarecrow")
				toast("Bought a scarecrow. It is in your backpack: put it on the hotbar and place it on a tilled, empty plot.", 3.0)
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
				G.s.gold -= 150; G.s.ore -= 1; G.inv_add("seeds", "sprinkler")
				toast("Bought a sprinkler. It is in your backpack: put it on the hotbar and place it on a tilled, empty plot.", 3.0)
			else: toast("A sprinkler costs 150g and 1 ore.", 1.8)
			call_deferred("shop_seeds")
			return false
		if G.FERTILIZERS.has(c):
			var fd: Dictionary = G.FERTILIZERS[c]
			if G.s.gold >= int(fd.cost):
				G.s.gold -= int(fd.cost); G.inv_add("seeds", c)
				menu_title = "Marta's stall   Gold: %d" % G.s.gold
				for it in menu_items:
					if it.id == c: it.label = "%s  %dg   (have %d)" % [fd.n, fd.cost, int(G.s.seeds.get(c, 0))]
				toast("Bought %s." % fd.n, 1.0)
			else:
				toast("Not enough gold.", 1.2)
			return true
		if G.s.gold >= G.seed_cost(c):
			G.s.gold -= G.seed_cost(c); G.inv_add("seeds", c)
			menu_title = "Marta's stall   Gold: %d" % G.s.gold
			for it in menu_items:
				if it.id == c: it.label = "%s seeds  %dg   (have %d)" % [String(c).capitalize(), G.seed_cost(c), int(G.s.seeds.get(c, 0))]
			toast("Bought 1 %s seed." % c, 1.0)
		else:
			toast("Not enough gold.", 1.2)
		return true)

# what Brann is paying for ore right now, as the day's sales push down his price
func ore_rate_note() -> String:
	var sold: int = G.ore_sold_today()
	if sold < 10: return "30g each for %d more, then 15g" % (10 - sold)
	if sold < 20: return "15g each for %d more, then 5g" % (20 - sold)
	return "5g each: Brann's full up today"

func smith_menu() -> void:
	var fc: int = 300 * (int(G.s.forge) + 1)
	var pc: int = 250 * (int(G.s.plate) + 1)
	var its: Array = [
		{"label": "Sell %d ore  %dg   (%s)" % [G.s.ore, G.ore_value(int(G.s.ore)), ore_rate_note()], "id": "ore"},
		{"label": "Sell %d bars  %dg   (3 ore each)" % [int(G.s.get("bars", 0)), G.bar_value(int(G.s.get("bars", 0)))], "id": "bars"},
		{"label": "Buy 10 stone  %dg   (have %d)" % [10 * G.STONE_PRICE, G.stone()], "id": "stone10"},
		{"label": "Buy 50 stone  %dg" % [50 * G.STONE_PRICE], "id": "stone50"},
		{"label": ("Whetstone +5%% damage  %dg  (rank %d/5)" % [fc, G.s.forge]) if G.s.forge < 5 else "Whetstone (max)", "id": "forge"},
		{"label": ("Riveted Plates +1 health  %dg  (rank %d/5)" % [pc, G.s.plate]) if G.s.plate < 5 else "Plates (max)", "id": "plate"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[0][mini(int(G.s.tools[0]) + 1, 4)], G.tool_upgrade_cost(0)[0], G.tool_upgrade_cost(0)[1]]) if int(G.s.tools[0]) < 4 else "Hoe (iridium, max)", "id": "hoe"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[1][mini(int(G.s.tools[1]) + 1, 4)], G.tool_upgrade_cost(1)[0], G.tool_upgrade_cost(1)[1]]) if int(G.s.tools[1]) < 4 else "Watering can (iridium, max)", "id": "can"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[2][mini(int(G.s.tools[2]) + 1, 4)], G.tool_upgrade_cost(2)[0], G.tool_upgrade_cost(2)[1]]) if int(G.s.tools[2]) < 4 else "Sickle (iridium, max)", "id": "sickle"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[3][mini(int(G.s.tools[3]) + 1, 4)], G.tool_upgrade_cost(3)[0], G.tool_upgrade_cost(3)[1]]) if int(G.s.tools[3]) < 4 else "Axe (iridium, max)", "id": "axe"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[4][mini(int(G.s.tools[4]) + 1, 4)], G.tool_upgrade_cost(4)[0], G.tool_upgrade_cost(4)[1]]) if int(G.s.tools[4]) < 4 else "Pickaxe (iridium, max)", "id": "pick"},
		{"label": ("%s  %dg + %d ore" % [G.TOOL_NAMES[5][mini(int(G.s.tools[5]) + 1, 4)], G.tool_upgrade_cost(5)[0], G.tool_upgrade_cost(5)[1]]) if int(G.s.tools[5]) < 4 else "Fishing rod (iridium, max)", "id": "rod"},
		{"label": "Crack a geode  %dg   (have %d)" % [G.GEODE_COST, G.crops_of("geode")], "id": "geode"},
		{"label": G.arm_label("spear"), "id": "spear"}, {"label": G.arm_label("hammer"), "id": "hammer"},
		{"label": "Done", "id": "done"}]
	open_menu("Brann's forge   Gold: %d" % G.s.gold, its, func(a):
		if a == "ore":
			if G.s.ore <= 0: toast("No ore. Mine some with the sword.", 1.5)
			else: toast("Sold ore for %dg." % G.sell_ore(), 2.0)
		elif a == "bars":
			if int(G.s.get("bars", 0)) <= 0: toast("No bars. Smelt ore at the miner's camp furnace.", 1.8)
			else: toast("Sold bars for %dg." % G.sell_bars(), 2.0)
		elif a == "stone10" or a == "stone50":
			toast(G.stone_buy(10 if a == "stone10" else 50), 2.2)
		elif a == "forge" and G.s.forge < 5:
			if G.s.gold >= fc: G.s.gold -= fc; G.s.forge += 1; toast("Whetstone rank %d." % G.s.forge, 2.0)
			else: toast("Not enough gold.", 1.2)
		elif a == "plate" and G.s.plate < 5:
			if G.s.gold >= pc: G.s.gold -= pc; G.s.plate += 1; toast("Plates rank %d." % G.s.plate, 2.0)
			else: toast("Not enough gold.", 1.2)
		elif a == "geode":
			toast(G.geode_crack(), 3.0)
		elif a == "spear" or a == "hammer":
			var had: bool = G.arm_owned(a)
			toast(G.arm_buy(a), 3.5)
			if G.arm_owned(a) and not had: Sfx.play("levelup")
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

const FEST_POS := Vector2(1090, 2570)   # v3.6: the west half of the Square (it stood right on top of the daily stall)
const RUINS_POS := Vector2(6340, 4180)    # cut into the ravine's west wall, off the Gate Court (240px+ from the gate)
const GLADE_DOOR := Vector2(230, 900)
const ORCHARD_DOOR := Vector2(240, 1140)
const FEN_DOOR := Vector2(6340, 3750)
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
	if G.hs_water_ok(a): return "Give the %s spring water (+%d love)" % [n, G.HS_LOVE]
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
	elif G.hs_water_ok(a):
		toast(G.hs_water(a), 2.2); G.save()
	else:
		toast("Nothing more to do. Come back tomorrow.", 1.5)

# ---------------------------------------------------------------- fishing
func start_fish(sea: bool = false) -> void:
	var rod_tier: int = int(G.s.tools[5])  # fishing rod tier (0-4)
	if not G.spend(G.tool_cost(G.CAST_EN, rod_tier)): fs = {}; toast("Too tired to cast. Sleep to recover.", 1.6); return
	# Rod tier affects: wait time (cast distance), zone width, and bite chance
	var wait_mod: float = 1.0 - rod_tier * 0.15  # Iridium: 40% faster bite
	if G.pet_perk_is("parrot"): wait_mod *= 1.0 - 0.35 * G.pet_power()  # a lookout on your shoulder
	if G.flag_get("tolly_lure"): wait_mod *= G.LURE_BITE  # Tolly's lure, for a full catch log
	if G.home_today("tolly"): wait_mod *= 0.75
	elif int(G.s.get("bh_bait", -1)) == int(G.s.day): wait_mod *= 0.8      # the tin on the boathouse bench (world_shed.gd)
	if int(G.s.get("river_day", -1)) == int(G.s.day): wait_mod *= 0.7      # you fished with them this morning (world_folk.gd)
	if sea and G.flag_get("cave_float"): wait_mod *= 0.9
	var zone_bonus: float = rod_tier * 0.03  # +0.03 zone width per tier
	fs = {"sea": sea, "phase": "wait", "t": 0.0, "wait": rng.randf_range(1.5, 4.0) * wait_mod, "need": 1, "got": 0, "cur": 0.0, "zone": 0.5, "zw": 0.24 + 0.015 * G.skill("fish") + G.pstat("zone") + zone_bonus + (0.05 * G.pet_power() if G.pet_perk_is("parrot") else 0.0), "fish": "", "rod_tier": rod_tier}
	mode = "fish"; Sfx.play("cast"); Sfx.soon("splash", 0.55, -4.0)
	toast("Cast! Wait for the bite, then press %s." % Inp.glyph("interact"), 2.5)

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
			var lg: String = "" if bool(fs.get("river", false)) or bool(fs.get("wood", false)) or bool(fs.get("tide", false)) else G.leg_bite(G.water_of(bool(fs.get("sea", false)), bool(fs.get("pond", false))), rng)
			if lg != "": fs.fish = lg
			else: fs.fish = G.fish_roll_own(rng, String(fs.own)) if fs.has("own") else G.fish_roll_tide(rng, bool(fs.get("cave", false))) if bool(fs.get("tide", false)) else G.fish_roll_wood(rng) if bool(fs.get("wood", false)) else G.fish_roll_pond(rng) if bool(fs.get("pond", false)) else G.fish_roll(rng, bool(fs.get("sea", false)))
			fs.need = int(G.FISH[fs.fish].rd); fs.got = 0; fs.phase = "reel"; fs.t = 0.0
			fs.zone = rng.randf_range(0.2, 0.8)
			if lg != "":
				# a legend pulls harder: a narrower green, and you're told what's on the line
				fs.zw = float(fs.zw) * 0.8
				toast("Something enormous has the bait...", 1.6)
		"reel":
			if absf(fs.cur - fs.zone) <= fs.zw * 0.5:
				fs.got += 1
				if fs.got >= fs.need:
					var nm: String = fs.fish
					var cm: int = G.fish_size(nm, rng)
					var rec: bool = G.catch_note(nm, cm)
					var rtag: String = "  New record!" if rec else ""
					if G.is_leg(nm):
						G.xp_add("fish", 60)
						if leg_caught(nm):
							fish_end("You landed the %s! %dcm.%s" % [G.item_name(nm), cm, rtag]); start_act("catch", "rcatch1", Callable()); return
						var lmsg: String = G.leg_landed(nm)
						got("%s, %dcm" % [G.item_name(nm), cm], Color(1.0, 0.86, 0.45))
						fish_end("You landed the %s! %dcm.%s  %s" % [G.item_name(nm), cm, rtag, lmsg])
						start_act("catch", "rcatch1", Callable())
						return
					G.inv_add("crops", nm); G.fish_note(nm); got("+1 %s" % G.item_name(nm), Color(0.62, 0.86, 1.0))
					G.xp_add("fish", 5 + G.item_sell(nm) / 8)
					var tre: String = G.fish_treasure(rng, int(fs.get("rod_tier", 0)))
					var pal: String = G.pale_roll(nm, rng.randf())
					var pst: String = vx_pond_catch(nm) if bool(fs.get("pond", false)) else ""
					fish_end("Caught a %s, %dcm! (%dg)%s%s%s" % [G.item_name(nm).to_lower(), cm, G.item_sell(nm), rtag, "  Something came up with it: %s." % tre if tre != "" else "", pst + pal])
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
		if not fs.get("fair", false) and int(fs.t * 5.0) != int((fs.t - dt) * 5.0): Sfx.play("reel")
		fs.cur = 0.5 + 0.5 * sin(fs.t * (3.2 + (0.7 * float(fs.round) if fs.get("fair", false) else 0.0)))
	if mode == "fish" and (Input.is_action_just_pressed("interact")):
		fish_press()
	elif mode == "fish" and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel")):
		fish_end("You reel in the line.")

func finale_ready() -> bool: return int(G.s.bosses) >= 4 and int(G.s.chapter) >= 6 and not G.flag_get("ending")

const FAREWELL_NAME := ["Aldric", "Veyra", "Thornmother", "Vazgul"]
func objective() -> String:
	if not G.s.intro: return ""
	if not G.s.ch1_done: return "Something's humming in the Lost Temple, east of the farm. Go and stand in the Ember circle."
	var b: int = G.s.bosses
	if int(G.s.chapter) >= 3 and int(G.s.chapter) <= 5 and not G.s.elems[int(G.s.chapter) - 2]:
		return "The %s circle is waking in the Lost Temple, east of the farm. Go and stand in it." % G.EL_NAME[int(G.s.chapter) - 2]
	if finale_ready(): return "Come home to the lamps. Everyone will be by the well in Lanternrest after dark."
	if b >= 4: return "Every guardian has fallen. Farm, mine, make friends, or go deeper."
	return "The Descent, below the village: floor %d next. %s is still at %s post on floor %d." % [int(G.s.descent_best) + 1, String(FAREWELL_NAME[b]), "her" if b == 1 or b == 2 else "his", 5 * (b + 1)]

# ---------------------------------------------------------------- dialogue / menu
func say_lines(lines: Array, done: Callable = Callable()) -> void:
	# a bare string is accepted as narration, so a call site that forgets the {who, text} shape
	# reads out instead of throwing on dlg[i].text
	var out: Array = []
	for l in lines:
		out.append(l if typeof(l) == TYPE_DICTIONARY else {"who": "", "text": String(l)})
	if test_mode or soak:
		for l in out: fits_in("speech", String(l.text), 876.0 if String(l.who) != "" else 1020.0, 20, 4); fits_in("speaker", String(l.who), 300.0, 18)
	dlg = out; dlg_i = 0; dlg_c = 0.0; dlg_done = done; mode = "dlg"

func open_menu(title: String, items: Array, cb: Callable) -> void:
	# an item with an empty label is one that doesn't apply right now: leave it out
	items = items.filter(func(it): return typeof(it) != TYPE_DICTIONARY or String(it.get("label", "x")) != "")
	menu_title = title; menu_items = items; menu_sel = 0; menu_cb = cb; menu_dy = 0.0; mode = "menu"; Sfx.play("open", -4.0)
	if test_mode or soak: menu_fits()
func menu_fits() -> void:
	fits_in("menu title", menu_title, menu_panel().size.x - 36.0, 13); var lst: bool = menu_is_list()
	for i in menu_items.size():
		var l: String = String(menu_items[i].label); var rw: float = menu_rect(i).size.x
		if not (lst and String(menu_items[i].id).trim_prefix("__") not in MENU_WORDS): fits_in("menu row", l, rw - 8.0, 13); continue
		var p: Array = menu_parts(l); var x: float = rw - 26.0 - minf(30.0, menu_rect(i).size.y - 8.0) - 16.0
		if Art.tw(ThemeDB.fallback_font, p[0], 12) + Art.tw(ThemeDB.fallback_font, p[1], 12) + Art.tw(ThemeDB.fallback_font, p[2], 11) + 24.0 > x: too_long[l] = "shop row"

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
var roll: Array = []      # credits on their way up the screen (a "roll" step)
var intro_i := -1
var cs_from := Vector2.ZERO      # a scene somewhere else: where you really are while it's on
func run_cs(steps: Array) -> void:
	if cs_from != Vector2.ZERO: P.pos = cs_from; cs_from = Vector2.ZERO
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
		"roll": roll = s.lines
		"call": s.f.call()
		"say": dlg = [{"who": s.who, "text": s.text}]; dlg_i = 0; dlg_c = 0.0

func cs_place(who: String, at: Vector2, face: Vector2, moving: bool, dt: float) -> void:
	if who != "": return
	P.pos = at; P.face = face; P.moving = moving
	if moving: P.walk += dt * 9.0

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
		"dark":      # down to black (to 1) or up out of it (to 0)
			fade_to = float(s.to)
			if cs_t >= float(s.get("d", 1.0)): cs_next()
		"walk":      # somebody walks: "who" is "" for you, or whoever cs_place knows
			var wk: float = clampf(cs_t / s.d, 0.0, 1.0); var wp: Vector2 = Vector2(s.from).lerp(s.to, wk); var wf: Vector2 = (Vector2(s.to) - Vector2(s.from)).normalized()
			cs_place(String(s.get("who", "")), wp, wf, wk < 1.0, dt)
			if bool(s.get("cam", false)): cam_pos = wp
			if wk >= 1.0: cs_next()
		"title": if cs_t >= s.d: title_s = ""; cs_next()
		"call": cs_next()
		"roll":
			# the credits: hold Interact to hurry them along
			if Input.is_action_pressed("interact") or Input.is_action_pressed("advance"): cs_t += dt * 3.0
			if s.has("path"):
				var pf: float = clampf(cs_t / s.d, 0.0, 0.9999) * float(s.path.size() - 1)
				cam_pos = Vector2(s.path[int(pf)]).lerp(s.path[int(pf) + 1], pf - floorf(pf))
			if cs_t >= s.d: roll = []; cs_next()
		"say":
			dlg_c += dt * 40.0
			if shot == "intro" and cs_t > 2.2: cs_next()
			elif shot != "" and cs_t > 0.6: cs_next()
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("advance"):
				var full := dlg_text().length()
				if int(dlg_c) < full: dlg_c = float(full)
				else: cs_next()
	if Input.is_action_just_pressed("restart"):
		# skipping a cutscene still finishes what it was leading to
		mode = "play"; cam_over = false; cs = []; title_s = ""; dlg = []; roll = []
		if cs_on_done.is_valid():
			var skip_cb := cs_on_done; cs_on_done = Callable(); skip_cb.call(); return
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
	var plaza := Vector2(1240, 2600)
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

func start_intro() -> void: pass      # the opening is in world_end.gd (v3.6.2)

# ---- hidden "Lantern Trail": three glints scattered across the farm, the temple and the village; the last pays out and lights the mine
const TRAIL := [Vector2(160, 380), Vector2(3008, 1150) + TO, Vector2(2992, 3315)]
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
	["Walk the place", "{walk} to walk. Have a look round before you decide what you've bought."],
	["Pick up a tool", "{slots} along your hotbar. Anything but Auto will do, for now."],
	["Break the ground", "Stand on open grass with the hoe out and press {interact}. Fifty years of nothing comes up easier than you'd think."],
	["Get something in", "Your seeds are on the hotbar too: pick a packet, then {interact} on the soil you turned."],
	["Give it a drink", "Watering can out, and {interact} on what you've planted, every day it doesn't rain. Or pick Auto, which finds the right tool by itself."],
	["Go and be seen", "South through the gate to Lanternrest. {interact} to talk to anyone. They'll have opinions either way, so you may as well pick which."],
	["Call it a day", "Walk onto your bed, in the house, when you've had enough. Sleep puts your energy back, saves your place, and lets things grow."],
	["Listen to the hum", "East, over the farm's river bridge and down the temple road, to the Lost Temple. Find the Ember circle and stand in it. Ashe won't say more than that."]]
func tut_say(t: String) -> String:
	var pad: bool = Inp.pad_last
	return Inp.say(t.replace("{walk}", "The left stick" if pad else "WASD or the arrow keys").replace("{slots}", "{slot_prev} and {slot_next} step" if pad else "The mouse wheel, or 1 to 0, steps"))

# ---- the first time something matters (v5.0): one card, in the tutorial's place, up until you've done it or put it away. Not for anybody who said
# they'd work it out, apart from how to fight. G.s.tips keeps what's been said
const TIPS := {
	"pick": ["Something's ready", "It's grown. Stand by it on your field and press {interact} to pick it."],
	"sell": ["Sell what you've got", "Put it in the shipping bin by your house, and you're paid in the morning. It takes everything you're carrying, so leave what you want to keep in the chest."],
	"seeds": ["Get more seed", "You've none left. Marta sells it at the general store in Lanternrest, half past six till nine."],
	"tired": ["You're running low", "Pick something to eat on your hotbar and press {interact}, or go to bed. You can't work on nothing."],
	"pack": ["Your pack's nearly full", "The chest outside your house holds what you don't need on you."],
}
var tip_id := ""      # what the card says now ("" for nothing; "fight" is G.LESSON)
var tip_cd := 0.0
func tip_want() -> String:
	if room != "" or flying or mode != "play" or (tut >= 0 and tut < 5): return ""
	if G.lesson() >= 0 and wilds.any(func(m): return m.hp > 0.0 and m.pos.distance_to(P.pos) < 380.0): return "fight"
	if not String(G.s.get("tut", "")) in ["running", "done"]: return ""
	var t: Dictionary = G.s.get("tips", {})
	if not t.has("tired") and float(G.s.en) < 20.0 and G.s.crops.keys().any(func(k): return int(G.s.crops[k]) > 0 and G.eat_value(String(k)) > 0): return "tired"
	if not t.has("pick") and G.stat("harvest") == 0 and G.s.plots.values().any(func(p): return String(p.get("crop", "")) != "" and int(p.age) >= int(G.CROPS[p.crop].days)): return "pick"
	var sold: bool = not G.s.get("shipped", {}).is_empty()
	if not t.has("sell") and not sold and G.stat("harvest") > 0 and G.crop_total() > 0: return "sell"
	if not t.has("seeds") and sold and int(G.s.day) < 15 and not G.s.seeds.keys().any(func(k): return G.CROPS.has(k) and int(G.s.seeds[k]) > 0): return "seeds"
	if not t.has("pack") and G.pack_free() <= 2 and int(G.s.day) < 29: return "pack"
	return ""
func tip_tick(dt: float) -> void:
	if tip_id == "fight" and mode == "play":
		if w_sw > 0.0: G.lesson_did(0)
		elif w_roll > 0.0: G.lesson_did(1)
		elif w_block: G.lesson_did(2)
	tip_cd -= dt
	if tip_cd > 0.0 and not (tip_id == "fight" and G.lesson() < 0): return
	tip_cd = 0.4; tip_id = tip_want()
func tip_away() -> void:
	if tip_id == "fight": G.lesson_did(-1)
	else: G.tip_done(tip_id)
	tip_id = ""; tip_cd = 0.4
func card_up() -> bool: return (tut >= 0 or tip_id != "") and room == ""      # there's a card under the goal

func tut_start() -> void:
	tut = 0; G.s.tut = "running"; tut_pos = P.pos; tut_tool = tool_now(); tut_n = G.s.plots.size()
	G.s["tut_i"] = 0; G.s["tut_d"] = int(G.s.day)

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
		4:
			for k in G.s.plots:
				if String(G.s.plots[k].get("crop", "")) != "" and bool(G.s.plots[k].get("wet", false)): return true
			return int(G.s.day) > int(G.s.get("tut_d", 1))      # (they've slept on it: too late to say so)
		5: return not G.s.talked.is_empty()
		6: return int(G.s.day) > int(G.s.get("tut_d", 1))
		7: return bool(G.s.get("ch1_done", false))
	return false

func tut_tick() -> void:
	if tut < 0 and String(G.s.get("tut", "")) == "running" and int(G.s.get("tut_i", 0)) > 0:      # you stopped for tea halfway through
		tut = int(G.s.tut_i); tut_pos = P.pos; tut_tool = tool_now(); tut_n = G.s.plots.size()
	if tut < 0 or mode != "play": return
	if tut_step_done():
		tut += 1; G.s["tut_i"] = tut
		if tut >= TUT_STEPS.size():
			tut = -1; G.s.tut = "done"; toast("That is the lot. The rest you will pick up as you go.", 3.0)
		else: toast("Done! Next: %s" % TUT_STEPS[tut][0], 1.8)

func draw_tutorial(o: Vector2, f: Font) -> void:
	if not card_up() or mode != "play": return
	var head: String; var body: String; var off := "Got it"
	if tip_id == "fight": head = "HOW TO FIGHT  %d / %d  -  %s" % [G.lesson() + 1, G.LESSON.size(), G.LESSON[maxi(0, G.lesson())][0]]; body = G.LESSON[maxi(0, G.lesson())][1]
	elif tip_id != "": head = TIPS[tip_id][0]; body = TIPS[tip_id][1]
	else: head = "TUTORIAL  %d / %d  -  %s" % [tut + 1, TUT_STEPS.size(), TUT_STEPS[tut][0]]; body = TUT_STEPS[tut][1]; off = "Skip tutorial"
	var r := Rect2(o + Vector2(340, 86), Vector2(600, 74))
	Art.panel(self, r, 0.92)
	Art.ds(self, f, r.position + Vector2(16, 24), head, HORIZONTAL_ALIGNMENT_LEFT, 560, 15, Art.UI_BRASS)
	Art.dms(self, f, r.position + Vector2(16, 46), tut_say(body), HORIZONTAL_ALIGNMENT_LEFT, 570, 15, 2, Art.UI_INK)
	var sk := Rect2(o + TUT_SKIP.position, TUT_SKIP.size)
	Art.button(self, sk, false)
	Art.ds(self, f, sk.position + Vector2(0, 21), "%s  (%s)" % [off, Inp.pname("elem") if Inp.pad_last else "K"], HORIZONTAL_ALIGNMENT_CENTER, sk.size.x, 14, Art.UI_INK)

func awaken(_i: int) -> void: pass      # world_tale.gd
func chapter_check() -> bool: return false      # world_tale.gd
func ending_guests() -> Array: return ["", ""]      # world_tale.gd
func start_ending() -> void: pass      # world_end.gd

# ---------------------------------------------------------------- rune puzzle
func start_puzzle(i: int) -> void:
	var n := pil_n(i)
	var order: Array = []
	for k in n: order.append(k)
	order.shuffle()
	puzzle = {"i": i, "c": CIRCLES[i], "n": n, "order": order, "phase": "show", "t": 0.0, "ok": 0, "on": -1, "lit": -1, "wait": 0.0}
	toast("Watch the stones. Then step on them in the same order.", 3.0)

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
					toast("Wrong stone. The runes fade. Watch again.", 2.0)
					pz.phase = "show"; pz.t = -0.8; pz.lit = -1
		pz.wait -= dt
		if pz.wait <= 0.0 and pz.phase == "input": pz.lit = -1

# ---------------------------------------------------------------- process
var qb_drag_i := -1   # hotbar slot index pressed on, for Minecraft-style drag-to-swap; -1 = no drag in progress

func _unhandled_input(ev: InputEvent) -> void:
	if Inp.rb >= 0 or Tr.busy(): return
	# the mouse wheel steps along the hotbar, as in Stardew and Terraria
	if ev is InputEventMouseButton and ev.pressed and mode == "play" and act.is_empty() and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		hb_step(-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1); get_viewport().set_input_as_handled(); return
	if mode == "panel" and panel_kind in TABS and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for i in TABS.size():      # the tabs along the top, and the Journal's sections, with a mouse
			if tab_rect(i).has_point(ev.position):
				if panel_kind == "bag": G.pack_return_held(); inv_drag = -1
				panel_kind = TABS[i]; Sfx.play("move", -4.0); get_viewport().set_input_as_handled(); return
		if panel_kind == "journal":
			for i in JOURNAL_SUBS.size():
				if Rect2(214.0 + float(i) * 150.0, 106, 140, 32).has_point(ev.position): journal_sub = JOURNAL_SUBS[i]; Sfx.play("move", -4.0); get_viewport().set_input_as_handled(); return
	if mode == "panel" and panel_kind == "bag" and inv_input_event(ev): return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if mode == "menu":
			for i in menu_items.size():
				if menu_rect(i).has_point(ev.position):
					menu_sel = i; menu_pick(i); get_viewport().set_input_as_handled(); return
		elif mode == "dlg":
			get_viewport().set_input_as_handled()   # the "advance" action (left click) moves dialogue on in _process
		elif mode == "fish":
			fish_press(); get_viewport().set_input_as_handled()
		elif mode == "play" and card_up() and TUT_SKIP.has_point(ev.position):
			if tip_id != "": tip_away()
			else: tut_skip()
			get_viewport().set_input_as_handled()
		elif mode == "play" and hotbar_slot_at(ev.position) >= 0:
			hb_pick(hotbar_slot_at(ev.position)); get_viewport().set_input_as_handled()
		elif mode == "play" and PILL.has_point(ev.position) and not target.is_empty():
			interact(target); get_viewport().set_input_as_handled()
	# K, or on a pad the elements button (R3, which does nothing else on the overworld). It used to be
	# Back, which since v0.54 also opens the backpack, so one press did both
	if mode == "play" and card_up() and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_K) or (ev is InputEventJoypadButton and ev.pressed and ev.is_action("elem"))):
		if tip_id != "": tip_away()
		else: tut_skip()
		get_viewport().set_input_as_handled(); return
	if mode == "play" and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_M) or (Inp.is_pad(ev) and ev.is_action_pressed("lock"))):
		toggle_cloud()
	if ev is InputEventKey and ev.pressed and not ev.echo and mode == "play" and act.is_empty():
		if ev.physical_keycode == KEY_B and room == "" and area_of(P.pos) == "farm": ed_open(); return
		if ev.physical_keycode == KEY_TAB: hb_row(-1 if ev.shift_pressed else 1); get_viewport().set_input_as_handled(); return
	if ev is InputEventKey and ev.pressed and not ev.echo and mode == "play":
		# 1-9 and 0 pick the ten slots of the live row
		var n: int = 9 if ev.physical_keycode == KEY_0 else ev.physical_keycode - KEY_1
		if n >= 0 and n < G.PACK_ROW and (ev.physical_keycode >= KEY_0 and ev.physical_keycode <= KEY_9):
			hb_pick(n)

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
		P.pos = [Vector2(1000, 760), HOUSE_DOOR, BIN, Vector2(1369, 2511), POND + Vector2(0, -140), PEN.get_center(), CIRCLES[rng.randi() % 4] + Vector2(0, 100), MINE_DOOR + Vector2(0, 40)][rng.randi() % 8]
		G.s.time = 8.0 + rng.randf() * 10.0
	if soak_n % 900 == 0:
		print("soak %d mode=%s day=%d gold=%d" % [soak_n, mode, G.s.day, G.s.gold])
	if soak_n > 4500:
		print("SOAK DONE mode=%s" % mode)
		get_tree().quit(0)

# dev: --perf times every frame's script work (see world.gd _perf_step)
var perf_on := false
var perf_sec := {}      # section -> usec this frame
var perf_last := 0
var perf_draw_us := 0
var perf_proc_us := 0

# ---------------------------------------------------------------- ground chunks (v0.55)
# Everything on the ground that does not move - turf, roads and paving, cliffs, the cinder floor, the
# temple flags, tufts and flowers, the mountain range, the forest floor - used to be drawn again from
# scratch every frame: 2,000-odd sprites and 13-17ms of script on the farm alone. Now each 512px square
# is drawn once into its own small texture (a SubViewport) and the world draws those few textures.
# A chunk is drawn again only when what is on it changes (a plot tilled, a season turns, the roads
# rebuilt); the cache is keyed by everything that changes how the ground looks from where you stand.
const GroundChunk := preload("res://ground_chunk.gd")
const CHUNK := 512
const CHUNK_PAD := 128.0        # pieces anchored this far outside a chunk can still reach into it
const CHUNK_MAX := 40           # textures kept (about 1MB each at 1x)
var cv: CanvasItem = self       # where the ground draw functions put their pieces: the world, or a chunk
var chunk_on := true
var chunk_pass := false         # drawing into a chunk: only the still parts
var chunk_use := false          # this frame the world draws its ground from the chunks
var chunk_cache := {}           # "sig#cx,cy" -> {vp, n, t (last frame used), ok (drawn and current)}
var chunk_sig := ""
var chunk_rev := 0              # bumped when roads, solids or buildings are rebuilt
var chunk_scale := 1.0
var forest_regs := {}           # area -> {key: [rect, hedge_top, hedge_bot]}: the forest floors seen from there
var _chunk_plots := {}
var _chunk_frame := 0

func gs() -> bool: return not chunk_use or chunk_pass     # draw the still part here
func gd() -> bool: return not chunk_pass                   # draw the moving part here

func ground_sig() -> String:
	return "%d|%s|%d|%d|%d|%.2f" % [G.season(), area_of(P.pos), side_of(P.pos.y), chunk_rev, G.s.flags.size(), chunk_scale]

func _chunk_key(cx: int, cy: int) -> String:
	return "%s#%d,%d" % [chunk_sig, cx, cy]

func _chunk_make(cx: int, cy: int) -> Dictionary:
	var vp := SubViewport.new()
	var px := int(ceil(float(CHUNK) * chunk_scale))
	vp.size = Vector2i(px, px)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := GroundChunk.new()
	n.w = self
	n.rect = Rect2(float(cx * CHUNK), float(cy * CHUNK), CHUNK, CHUNK)
	n.scale = Vector2(chunk_scale, chunk_scale)
	n.position = -n.rect.position * chunk_scale
	vp.add_child(n)
	add_child(vp)
	return {"vp": vp, "n": n, "t": _chunk_frame, "ok": true}

func _chunk_redo(e: Dictionary) -> void:
	e.ok = true
	(e.n as CanvasItem).queue_redraw()
	(e.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

# which chunks a world rect covers
func _chunk_span(r: Rect2) -> Rect2i:
	var x0 := maxi(0, int(floor(r.position.x / CHUNK)))
	var y0 := maxi(0, int(floor(r.position.y / CHUNK)))
	var x1 := mini(int(ceil(W / CHUNK)) - 1, int(floor((r.end.x - 0.01) / CHUNK)))
	var y1 := mini(int(ceil(H / CHUNK)) - 1, int(floor((r.end.y - 0.01) / CHUNK)))
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)

# a change to the ground at p: every cached chunk that draws anything there is drawn again
func chunk_dirty_at(r: Rect2) -> void:
	var sp := _chunk_span(r.grow(CHUNK_PAD))
	for k in chunk_cache:
		var cc: PackedStringArray = String(k).split("#")[1].split(",")
		if sp.has_point(Vector2i(int(cc[0]), int(cc[1]))): chunk_cache[k].ok = false

func chunk_tick() -> void:
	season_art()
	_chunk_frame += 1
	chunk_use = false
	if not chunk_on or room != "" or cam == null or Art.audit_on or area_of(P.pos) in ["temple", "cinder", "vale"]: return      # (each of those is one baked picture)
	var fs: float = get_viewport().get_final_transform().get_scale().x if get_viewport() != null else 1.0
	chunk_scale = clampf(snappedf(fs, 0.25), 1.0, 2.0)
	var sig := ground_sig()
	if sig != chunk_sig: chunk_sig = sig
	# a plot tilled or cleared changes the tufts under it
	if G.s.plots.size() != _chunk_plots.size():
		for pk in G.s.plots:
			if not _chunk_plots.has(pk): _chunk_plot_dirty(pk)
		for pk in _chunk_plots:
			if not G.s.plots.has(pk): _chunk_plot_dirty(pk)
		_chunk_plots = {}
		for pk in G.s.plots: _chunk_plots[pk] = true
	# the forest floors this side sees are learnt the first time it is drawn
	if not forest_regs.has(area_of(P.pos)): return
	var view := Rect2(cam.position - Vector2(640, 360), Vector2(1280, 720)).grow(48)
	var need := _chunk_span(view)
	var ready := true
	var built := 0
	for cy in range(need.position.y, need.end.y):
		for cx in range(need.position.x, need.end.x):
			var k := _chunk_key(cx, cy)
			var e = chunk_cache.get(k)
			if e == null:
				if built >= 3: ready = false; continue
				chunk_cache[k] = _chunk_make(cx, cy); built += 1
			else:
				e.t = _chunk_frame
				if not e.ok and built < 2: _chunk_redo(e); built += 1
	chunk_use = ready
	# draw ahead of where you are walking, one square a frame
	if ready and built == 0:
		var ahead := _chunk_span(view.grow(320))
		for cy in range(ahead.position.y, ahead.end.y):
			for cx in range(ahead.position.x, ahead.end.x):
				var k := _chunk_key(cx, cy)
				if not chunk_cache.has(k):
					chunk_cache[k] = _chunk_make(cx, cy); built = 1; break
			if built > 0: break
	# keep the cache to size: the squares longest out of sight go first
	if chunk_cache.size() > CHUNK_MAX:
		var ks: Array = chunk_cache.keys()
		ks.sort_custom(func(a, b): return int(chunk_cache[a].t) < int(chunk_cache[b].t))
		for i in chunk_cache.size() - CHUNK_MAX:
			var old: Dictionary = chunk_cache[ks[i]]
			if int(old.t) >= _chunk_frame - 1: break
			(old.vp as Node).queue_free()
			chunk_cache.erase(ks[i])
	if perf_on:
		perf_sec["chunks cached"] = chunk_cache.size()

func _chunk_plot_dirty(pk: String) -> void:
	var xy: PackedStringArray = pk.split(",")
	if xy.size() < 2: return
	chunk_dirty_at(Rect2(PL + Vector2(int(xy[0]), int(xy[1])) * PS, Vector2(PS, PS)))

# the world draws its chunks where the ground used to be drawn
func draw_chunks(vis: Rect2) -> void:
	var sp := _chunk_span(vis)
	for cy in range(sp.position.y, sp.end.y):
		for cx in range(sp.position.x, sp.end.x):
			var e = chunk_cache.get(_chunk_key(cx, cy))
			if e == null: continue
			draw_texture_rect((e.vp as SubViewport).get_texture(), Rect2(float(cx * CHUNK), float(cy * CHUNK), CHUNK, CHUNK), false)

# a chunk drawing itself: the still part of every ground layer, in the order the world draws them
func draw_chunk(n: CanvasItem, r: Rect2) -> void:
	var t0 := Time.get_ticks_usec()
	cv = n; chunk_pass = true
	var vis := r.grow(CHUNK_PAD)
	draw_terrain(vis)
	lx_ground(vis)
	draw_cliffs(vis)
	draw_gardens(vis)
	draw_door_stones(vis)
	var ar: String = area_of(P.pos)
	draw_ground_detail(vis)
	if side_of(P.pos.y) == 0:
		draw_range(vis)
		draw_foothill(vis)
		draw_treeline(vis)
	var none: Array = []
	for reg in forest_regs.get(ar, {}).values(): draw_forest(reg[0], vis, reg[1], reg[2], none)
	lx_harbour(vis, none)
	cv = self; chunk_pass = false
	if perf_on:
		perf_sec["chunk builds"] = int(perf_sec.get("chunk builds", 0)) + (Time.get_ticks_usec() - t0)
		perf_sec["chunks built"] = int(perf_sec.get("chunks built", 0)) + 1

func _pm(label: String) -> void:
	if not perf_on: return
	var t := Time.get_ticks_usec()
	perf_sec[label] = int(perf_sec.get(label, 0)) + (t - perf_last)
	perf_last = t

func _process(delta: float) -> void:
	if perf_on:
		call("_perf_step", delta)
		var tp := Time.get_ticks_usec()
		_process_all(delta)
		perf_proc_us = Time.get_ticks_usec() - tp
		return
	_process_all(delta)

func _process_all(delta: float) -> void:
	season_art()
	frames += 1
	if shot.begins_with("ui_"): delta = 1.0 / 60.0   # UI screenshots: a steady clock, so the frame shows the moment it was set up for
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
	
	if frames % 60 == 0 and mode == "play" and not Tr.active() and not soak and shot == "":
		var newly: Array = G.ach_check()
		if not newly.is_empty():
			toast("Achievement unlocked: %s" % ", ".join(newly), 4.0); Sfx.play("coin", -2.0); G.save()
		else:
			var fts: Array = Cl.feats_due()
			if not fts.is_empty(): toast(Cl.won_text(fts), 5.0); Sfx.play("levelup", -4.0); G.save()
		# the late hours, each said once a night. Midnight is when staying up starts to cost you
		var t: float = float(G.s.time)
		if not G.s.has("time_warns"): G.s.time_warns = {}
		for w in [[LATE, "It's midnight. The longer you stay up now, the less energy you'll wake with."], [25.0, "1 AM. You'll pass out where you stand at 2."], [25.5, "Half past one. Get to bed."]]:
			var wk: String = "warn_%d_%d" % [int(G.s.day), int(float(w[0]) * 10.0)]
			if t >= float(w[0]) and t < float(w[0]) + 0.5 and not G.s.time_warns.get(wk, false):
				G.s.time_warns = {wk: true}; toast(String(w[1]), 3.5)
	if frames % 30 == 0 and mode == "play" and not Tr.active() and not soak and shot == "" and G.prof_due() != "":
		prof_menu(G.prof_due())
	if bool(G.s.get("creative", false)):
		if int(G.s.gold) < 99999: G.s.gold = 99999
		if int(G.s.ore) < 999: G.s.ore = 999
		if G.stone() < 999: G.s.stone = 999
		if int(G.s.get("feed", 0)) < 999: G.s.feed = 999
	if soak: soak_tick()
	if shot != "":
		if shot == "intro":
			# a picture of each step of it, then of the first morning
			if mode == "cs" and cs_i != intro_i and cs_t > (0.3 if cs[cs_i].t == "say" else minf(1.2, s_d(cs_i) * 0.6 if cs[cs_i].t != "title" else 2.4)) and cs[cs_i].t != "call": intro_i = cs_i; get_viewport().get_texture().get_image().save_png("res://shot_intro_%02d.png" % cs_i)
			if mode != "cs" and frames > 5 and fade <= 0.0: get_viewport().get_texture().get_image().save_png("res://shot_intro_99.png"); get_tree().quit(0)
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
		elif shot.begins_with("atlas"):
			if "--audit" in OS.get_cmdline_user_args(): Art.audit_on = true
			if frames > 10 and frames % 4 == 0:
				get_viewport().get_texture().get_image().save_png("res://shot_%s_%02d.png" % [shot, atlas_i])
				atlas_i += 1
				if atlas_i >= atlas_tiles().size():
					if Art.audit_on:
						var af := FileAccess.open("res://audit_%s.json" % shot, FileAccess.WRITE)
						af.store_string(JSON.stringify(Art.audit.values())); af.close()
					get_tree().quit(0)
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
		chunk_tick(); queue_redraw(); return
	match mode:
		"play":
			if Tr.busy(): travel_tick(delta)
			else: play_tick(delta)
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
			elif menu_cols() > 1 and (Input.is_action_just_pressed("left") or Input.is_action_just_pressed("right")):
				var mrw: int = menu_rows()
				var mrow: int = menu_sel % mrw
				var mcol: int = 1 - menu_sel / mrw
				menu_sel = mini(mcol * mrw + mrow, menu_items.size() - 1); Sfx.play("move", -4.0)
			elif Input.is_action_just_pressed("interact") or (Input.is_action_just_pressed("advance") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): menu_pick(menu_sel)
			elif Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"):
				mode = "play"
		"glide": vx_glide(delta)
		"cs":
			bars = move_toward(bars, 1.0, delta * 2.0)
			if cs_i >= 0 and cs_i < cs.size():
				cs_tick(delta)
	if mode != "cs": bars = move_toward(bars, 0.0, delta * 2.0)
	# camera
	var focus: Vector2 = cam_pos if cam_over else P.pos
	cam.position = cam_for(focus)
	if shot.begins_with("atlas") and atlas_i < atlas_tiles().size():
		cam.position = atlas_tiles()[atlas_i]; P.pos = cam.position; Art.audit_view = atlas_i
	chunk_tick()
	queue_redraw()

func cam_for(focus: Vector2) -> Vector2:
	if room == "pass": return Vector2(clampf(focus.x, 640.0, PASS_W - 640.0), clampf(focus.y, 360.0, PASS_H - 360.0))
	if ZONES.has(room): return vx_cam(focus)
	if room != "": return Vector2(640, 360)
	if area_of(focus) == "vale": return Vector2(clampf(focus.x, VMAP.position.x + 640.0, VMAP.end.x - 640.0), clampf(focus.y, VMAP.position.y + 360.0, VMAP.end.y - 360.0))
	if focus.x > TMAP.position.x - 200.0 and focus.y >= BAND_Y0: return Vector2(clampf(focus.x, CMAP.position.x + 640.0, CMAP.end.x - 640.0), clampf(focus.y, CMAP.position.y + 360.0, H - 360.0))
	if focus.x > TMAP.position.x - 200.0: return Vector2(clampf(focus.x, TMAP.position.x + 640.0, TMAP.end.x - 640.0), clampf(focus.y, 360.0, TMAP.end.y - 360.0))
	var xmax: float = W - 640.0
	return Vector2(clampf(focus.x, 640.0, xmax), clampf(focus.y, 360.0, H - 360.0))

func play_tick(dt: float) -> void:
	G.pack_sync(); drops_tick(dt)
	pops_tick(dt); qb_flash_t -= dt
	if w_stop > 0.0:
		# hit-stop: everything holds for a few frames so a blow lands with weight
		w_stop -= dt
		if Input.is_action_just_pressed("attack"): w_buf = 0.18
		return
	fx_tick(dt); gets_tick(dt); weather_tick(dt); ear_tick(dt)
	if last_gold >= 0 and int(G.s.gold) > last_gold: Sfx.play("coin", -4.0)
	last_gold = int(G.s.gold)
	if P.moving and act.is_empty():
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.28
			foot_sound()
			if room == "": fx_burst(P.pos + Vector2(0, 2), Color(0.7, 0.62, 0.5), 2, 18.0, 12.0)
	if room == "" and in_cinder(P.pos) and not G.flag_get("cinder_seen"): G.s.flags["cinder_seen"] = true

	tut_tick()
	tip_tick(dt)
	mission_scan(dt)
	var tb: float = float(G.s.time)
	G.s.time += dt / 60.0
	if tb < 22.0 and float(G.s.time) >= 22.0: toast("It's getting late.", 2.5)
	if G.s.time >= PASS_OUT:
		pass_out(); return
	if not act.is_empty():
		act_tick(dt); P.moving = false
		return
	# movement
	var sp: Vector2 = P.pos - cam.position + Vector2(640, 360)
	var v := Input.get_vector("left", "right", "up", "down")
	if v.length() < 0.2:
		v = Vector2.ZERO
		var mp := get_viewport().get_mouse_position()
		if not PILL.has_point(mp) and hotbar_slot_at(mp) < 0: v = Inp.move_vec(sp)
	P.moving = v.length() > 0.2
	wild_actions(v)
	if w_kb.length() > 1.0:
		var ks: Vector2 = w_kb * dt
		if not blocked(P.pos + Vector2(ks.x, 0)): P.pos.x += ks.x
		if not blocked(P.pos + Vector2(0, ks.y)): P.pos.y += ks.y
		w_kb = w_kb.move_toward(Vector2.ZERO, 1400.0 * dt)
	if w_roll > 0.0:
		var rs: Vector2 = w_rdir * 430.0 * dt
		if not blocked(P.pos + Vector2(rs.x, 0)): P.pos.x += rs.x
		if not blocked(P.pos + Vector2(0, rs.y)): P.pos.y += rs.y
		P.moving = true
	elif v.length() > 0.2:
		P.face = v.normalized()
		P.walk += dt * 9.0
		var step: Vector2 = v.normalized() * SPEED * dt * mount_mult() * (0.5 if w_block or w_wind > 0.0 else 1.0)
		if not blocked(P.pos + Vector2(step.x, 0)): P.pos.x += step.x
		if not blocked(P.pos + Vector2(0, step.y)): P.pos.y += step.y
	if room == "house":
		bed_tick()
		if mode != "play": return
	# "you have entered X" banner on a continuous walk across an area boundary
	# (the temple gate teleport has its own toast in cross_temple, so skip it here)
	if room == "":
		var ar2: String = area_of(P.pos)
		if ar2 != last_area and ar2 in ["farm", "village"] and last_area in ["farm", "village"]:
			toast("Lanternrest village" if ar2 == "village" else "Hearthfield farm", 2.0)
		last_area = ar2
	# dani wander
	dani.t -= dt
	if dani.t <= 0.0:
		dani.t = rng.randf_range(2.5, 6.0)
		# round the glasshouse rather than through it: she only sets off somewhere she can see her way to
		dani.tgt = dani.pos
		for tr in 8:
			var dt2 := Vector2(rng.randf_range(1330, 1670), rng.randf_range(470, 740))
			var clear := true
			for q in 17: if out_blocked(Vector2(dani.pos).lerp(dt2, float(q) / 16.0)): clear = false; break
			if clear: dani.tgt = dt2; break
		if out_blocked(dani.pos): dani.tgt = Vector2(1450, 700)
	if room == "" and P.pos.distance_to(dani.pos) < 60.0: dani.tgt = dani.pos; dani.face = (P.pos - Vector2(dani.pos)).normalized()
	var dd: Vector2 = dani.tgt - dani.pos
	dani.moving = dd.length() > 2.0
	if dani.moving: dani.face = dd.normalized()
	dani.pos = dani.pos.move_toward(dani.tgt, 28.0 * dt)
	# the hotbar: LB/RB the slot, LT/RT the row (Tab and Shift+Tab on a keyboard), View/I the inventory
	if act.is_empty():
		if Input.is_action_just_pressed("slot_prev"): hb_step(-1)
		elif Input.is_action_just_pressed("slot_next"): hb_step(1)
		if Input.is_action_just_pressed("row_prev"): hb_row(-1)
		elif Input.is_action_just_pressed("row_next"): hb_row(1)
	if Input.is_action_just_pressed("inventory"): open_inventory(); return
	bugs_tick(dt)
	herd_tick(dt)
	vx_tick(dt)
	pet_tick(dt)
	wild_tick(dt)
	if room == "pass": pass_tick(dt)
	npc_tick(dt)
	if lay_k != "": lay_tick()
	elif Input.is_action_just_pressed("attack"): wild_swing()
	if not puzzle.is_empty(): puzzle_tick(dt)
	target = find_target()
	if (test_mode or soak) and not target.is_empty(): fits_in("prompt", String(target.label), PILL.size.x - 52.0, 14)
	if test_mode or soak: fits_in("goal", objective(), 764.0, 15)
	if lay_k != "": pass
	elif Input.is_action_just_pressed("interact"):
		if not (target.is_empty() and hand_eat()): interact(target)
	elif Input.is_action_just_pressed("restart"):
		pause_menu()

func pause_menu() -> void:
	open_menu("Day %d  ·  %s  ·  %s" % [G.s.day, clock_s(), G.season_name()], [
		{"label": "Resume", "id": "r"}, {"label": "Pin something", "id": "pin"}, {"label": "Bag", "id": "bag"}, {"label": "Journal", "id": "journal"}, {"label": "Skills", "id": "skills"}, {"label": "Social", "id": "social"}, {"label": "Calendar", "id": "calendar"}, {"label": "Map", "id": "map"}, {"label": "Collections", "id": "coll"}, {"label": "Card book" + ("  (%d new)" % G.s.get("cg", {}).get("new", {}).size() if not G.s.get("cg", {}).get("new", {}).is_empty() else ""), "id": "book"}, {"label": "Missions%s" % (("  (%d ready!)" % G.missions_ready()) if G.missions_ready() > 0 else ""), "id": "next"},
		{"label": ("Whistle for %s: turn the herd out" % G.dog_name()) if G.dog_herds() and room == "" and area_of(P.pos) == "farm" and not G.s.herd.is_empty() else "", "id": "whistle"},
		{"label": "Totem: %s  %d%%" % [G.TOTEMS[G.tot_i()].n, int(G.tot_ch())], "id": "totem"}, {"label": "Farm editor (B)", "id": "editor"}, {"label": "Build on the farm", "id": "build"}, {"label": "Change look", "id": "look"},
		{"label": "Game mode: %s" % ("Creative" if bool(G.s.get("creative", false)) else "Survival"), "id": "mode"},
		{"label": "Options", "id": "opt"}, {"label": "Save and quit to title", "id": "quit"}], func(a):
		match a:
			"next": call_deferred("missions_menu")
			"pin": call_deferred("pin_menu")
			"whistle":
				var gm: String = G.graze_send()
				toast(gm if not gm.begins_with("You drive") else "%s goes round the pens at a run, and the herd streams off towards Thistledown." % G.dog_name(), 3.5)
				G.save()
			"coll": call_deferred("collections_menu")
			"book": call_deferred("card_book")
			"bag": open_inventory()
			"journal", "skills", "social", "calendar", "map": panel_kind = a; mode = "panel"; bag_sel = 0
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
					G.s.pos = pos_arr(); G.save(); Tr.scene("res://hub.tscn")
		return false)

func comfort_menu() -> void:
	open_menu("Reading and comfort", Save.comfort_rows().map(func(r): return {"label": r[0], "id": r[1]}) + [{"label": "Back", "id": "b"}], func(a):
		if a == "b": call_deferred("options_menu")
		else: Save.comfort_flip(a); call_deferred("comfort_menu")
		return false)

func options_menu() -> void:
	open_menu("Options", [{"label": Mus.label(), "id": "mus"}, {"label": Sfx.label(), "id": "sfx"}, {"label": "Window: %s" % ("fullscreen" if Save.is_fullscreen() else "windowed"), "id": "full"},
		{"label": Save.fps_label(), "id": "fps"}, {"label": Save.descend_label(), "id": "desc"}, {"label": "Reading and comfort", "id": "comf"}, {"label": "Controls", "id": "ctl"}, {"label": "Change buttons", "id": "rb"}, {"label": Inp.check_label(), "id": "chk"}, {"label": "Your name: %s" % (G.hero_name() if G.hero_name() != "" else "(none)"), "id": "nm"}, {"label": "Replay the tutorial", "id": "tut"}, {"label": "Credits", "id": "cred"}, {"label": "Save now", "id": "save"}, {"label": "Back", "id": "b"}], func(a):
		match a:
			"mus": Mus.cycle(); call_deferred("options_menu")
			"sfx": Sfx.cycle(); Sfx.play("coin", -4.0); call_deferred("options_menu")
			"cred":
				var cl: Array = []
				for ln in FileAccess.get_file_as_string("res://credits.txt").split("\n"):
					var cur := ""
					for w in ln.split(" ", false):
						if cur.length() + w.length() > 62: cl.append({"label": cur, "id": "x"}); cur = ""
						cur += ("" if cur == "" else " ") + w
					if cur != "": cl.append({"label": cur, "id": "x"})
				call_deferred("paged_menu", "Credits", func(): return cl, func(_c): pass)
			"full":
				Save.toggle_fullscreen()
				call_deferred("options_menu")
			"desc": Save.toggle_auto_descend(); call_deferred("options_menu")
			"fps":
				Save.cycle_fps()
				call_deferred("options_menu")
			"comf": call_deferred("comfort_menu")
			"ctl": panel_kind = "controls"; mode = "panel"
			"chk": Inp.toggle_check(); call_deferred("options_menu")
			"rb":
				if not soak: Inp.open_binds()
			"nm": call_deferred("name_menu")
			"tut": tut_start()
			"save": autosave(true)
			"b": call_deferred("pause_menu")
		return false)

# what it was for, and then what it paid
func mission_paid(id: String) -> void:
	var paid: String = G.mission_claim(id); var e: Array = G.MISSION_END.get(id, []); G.save()
	if e.is_empty(): toast(paid, 3.0); return
	say_lines([{"who": String(e[0]), "text": String(e[1])}, {"who": "", "text": "(%s)" % paid}], func(): call_deferred("missions_menu"))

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
				if G.mission_done(m) and not G.mission_claimed(i): mission_paid(String(i))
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
			G.msgs.append("Mission complete: %s. Claim it in the pause menu." % m.n)

func journal_tip() -> String:
	if not G.s.ch1_done: return "The rune circles are in the wilds east of the farm. Step on the stones in the order they light."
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

const TABS := ["bag", "journal", "skills", "social", "calendar", "map"]
const JOURNAL_SUBS := ["stories", "books", "valley"]
const JOURNAL_SUB_N := {"stories": "Stories", "books": "Books", "valley": "Valley"}
var journal_sub := "stories"
const TAB_N := {"bag": "Backpack", "journal": "Journal", "skills": "Skills", "social": "Social", "calendar": "Calendar", "map": "Map"}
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
	# the triggers turn pages, and they share their axes with block (LT) and attack (RT): check them
	# first and stop, so a trigger never also flips the tab or closes the panel
	var pgd: int = (1 if Input.is_action_just_pressed("pg_next") else 0) - (1 if Input.is_action_just_pressed("pg_prev") else 0)
	if Input.is_action_just_pressed("pg_next") or Input.is_action_just_pressed("pg_prev"):
		if panel_kind == "map": map_sub = 1 - map_sub
		if panel_kind == "journal": journal_sub = JOURNAL_SUBS[(JOURNAL_SUBS.find(journal_sub) + pgd + JOURNAL_SUBS.size()) % JOURNAL_SUBS.size()]
		return
	if panel_kind == "bag":
		# the inventory: LB / RB put down / take back one at a time while holding a stack, else switch tabs
		inv_tick(get_process_delta_time())
		if Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("inventory"): inv_close(); return
		if not G.held.is_empty() and inv_c < 40:
			if Input.is_action_just_pressed("slot_prev"): G.pack_put_one(inv_c); return
			if Input.is_action_just_pressed("slot_next"): G.pack_take_one(inv_c); return
		elif Input.is_action_just_pressed("slot_next"): G.pack_return_held(); panel_kind = TABS[(ti + 1) % TABS.size()]; return
		elif Input.is_action_just_pressed("slot_prev"): G.pack_return_held(); panel_kind = TABS[(ti - 1 + TABS.size()) % TABS.size()]; return
		var bd := pg_dir()
		if bd != "": inv_move(bd)
		elif Input.is_action_just_pressed("interact"): inv_press()
		elif Input.is_action_just_pressed("block"): inv_c = INV_SORT; inv_press()
		elif Input.is_action_just_pressed("attack"): inv_eat()
		return
	if Input.is_action_just_pressed("slot_next") or Input.is_action_just_pressed("elem"): panel_kind = TABS[(ti + 1) % TABS.size()]; return
	if Input.is_action_just_pressed("slot_prev"): panel_kind = TABS[(ti - 1 + TABS.size()) % TABS.size()]; return
	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("ui_cancel"):
		mode = "play"; panel_kind = ""; return
	if false:
		pass
	elif panel_kind == "journal":
		if Input.is_action_just_pressed("interact") and not vx_journal_input(""): mode = "play"; panel_kind = ""
		else:
			var jd := pg_dir()
			if jd != "": vx_journal_input(jd)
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

func tab_rect(i: int) -> Rect2: return Rect2(640.0 - TABS.size() * 70.0 + i * 140.0, 40, 132, 36)
func draw_panel(o: Vector2, f: Font) -> void:
	Art.txt_ui = Art.txt.size()
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.55))
	if panel_kind in TABS:
		for i in TABS.size():
			var r := Rect2(o + tab_rect(i).position, tab_rect(i).size)
			Art.button(self, r, TABS[i] == panel_kind)
			Art.ds(self, f, r.position + Vector2(0, 24), TAB_N[TABS[i]], HORIZONTAL_ALIGNMENT_CENTER, 132, 16, Art.UI_BRASS_INK if TABS[i] == panel_kind else Art.UI_INK)
		hs(f, o, Vector2(0, 706), ("Tabs: click     Close: Esc or %s" % Inp.bname("inventory") if panel_kind == "bag" else "Tabs: click, or %s     Pages: [ and ]     Close: Esc" % Inp.bname("elem")) if not Inp.pad_last else Inp.say("Tabs: {slot_prev} / {slot_next}     Pages: {row_prev} / {row_next}     Close: {roll} / {restart}" if panel_kind != "bag" else "Tabs: {slot_prev} / {slot_next} (with nothing held)     Close: {roll} / {restart} / {inventory}"), 14, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
	match panel_kind:
		"journal": vx_draw_journal(o, f)
		"controls": Inp.draw_controls(self, Rect2(o + Vector2(240, 120), Vector2(800, 480)))
		"bag": draw_bag(o, f)
		"map": draw_map(o, f)
		"skills": draw_skills(o, f)
		"social": draw_social(o, f)
		"calendar": draw_calendar(o, f)
		"summary": draw_summary(o, f)
		"stars": vx_draw_panel(o, f)

# the kind of thing an item is. The bag sorts by it and every cell carries its coloured chip, so a quest
# item never hides among the turnips and you can see at a glance what will sell and what you should keep.
const CAT_ORDER := ["Key item", "Seed", "Material", "Crop", "Forage", "Fish", "Animal", "Artisan", "Food", "Treasure", "Mineral"]
func item_cat(it: Dictionary) -> String:
	if bool(it.get("seed", false)):
		return "Seed" if G.CROPS.has(String(it.k)) else "Material"
	if bool(it.get("ore", false)): return "Mineral"
	if bool(it.get("stone", false)) or bool(it.get("feed", false)): return "Material"
	var k: String = String(it.get("id", ""))
	if k == "": return "Material"
	if k.begins_with("roe_") or k.begins_with("aged_roe_"): return "Artisan"
	if G.FISH.has(k): return "Fish"
	if G.FORAGE.has(k): return "Forage"
	if k.begins_with("dish_"): return "Food"
	if G.HONEYS.has(k) or k.begins_with("honey"): return "Artisan"
	for m in G.MACHINES.values():
		if k.begins_with(String(m.pre)): return "Artisan"
	if k.begins_with("cloth_") or k.begins_with("cheese_") or k.begins_with("jam_") or k.begins_with("juice_") or k.begins_with("flour_"): return "Artisan"
	if k in G.RELIC_ORDER or k == "pearl" or k == "geode" or k == "trinket": return "Treasure"
	if G.PRODUCTS.has(k): return "Animal"
	var base: String = k.substr(0, k.length() - 2) if (k.ends_with("_s") or k.ends_with("_g")) else k
	if G.CROPS.has(base): return "Crop"
	if G.BAIT.has(k): return "Material"
	if G.item_sell(k) <= 0 and G.eat_value(k) <= 0: return "Key item"
	return "Crop"

func bag_items() -> Array:
	var out: Array = []
	for k in G.sel_order():
		var n: int = int(G.s.seeds.get(k, 0))
		if n > 0: out.append({"n": ("%s seeds" % k.capitalize()) if (k != "sprinkler" and k != "scarecrow" and not G.FERTILIZERS.has(k)) else G.seed_name(k), "c": n, "icon": "ti_can3" if k == "sprinkler" else ("g_d_scare" if k == "scarecrow" else "f_i_" + k), "sub": "", "seed": true, "k": k})
	for k in G.s.crops:
		var n2: int = int(G.s.crops[k])
		if n2 <= 0: continue
		var base: String = k.split("_")[0] if k.ends_with("_s") or k.ends_with("_g") else k
		var icon := "f_i_" + base if Art.atlas.has("f_i_" + base) else ""
		if G.FORAGE.has(k): icon = G.FORAGE[k].icon
		if G.ITEM_ICON.has(k): icon = G.ITEM_ICON[k]
		if k.begins_with("roe_"): icon = "f_i_roe"
		elif k.begins_with("aged_roe_"): icon = "f_i_aroe"
		out.append({"n": G.item_name(k), "c": n2, "icon": icon, "sub": "", "id": k})
	if int(G.s.ore) > 0: out.append({"n": "Ore", "c": int(G.s.ore), "icon": "th_ore", "sub": "", "ore": true})
	if G.stone() > 0: out.append({"n": "Stone", "c": G.stone(), "icon": "g_m_stone", "sub": "", "stone": true})
	if int(G.s.feed) > 0: out.append({"n": "Animal feed", "c": int(G.s.feed), "icon": "tf_feed", "sub": "", "feed": true})
	for it in out: it["cat"] = item_cat(it)
	# grouped by kind, in a fixed order, and alphabetical inside each group (a stable sort: keep seed bar order for seeds)
	var keyed: Array = []
	for i in out.size():
		var it2: Dictionary = out[i]
		var ci: int = CAT_ORDER.find(String(it2.cat))
		keyed.append([ci, (i if String(it2.cat) == "Seed" else 0), String(it2.n), it2])
	keyed.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
	var sorted: Array = []
	for kk in keyed: sorted.append(kk[3])
	return sorted

# ---------------------------------------------------------------- the inventory screen (v0.54)
# The Bag tab: the backpack's 10 x 4 slots (the live hotbar row marked, row 4 locked until Marta's upgrade),
# a trash slot and a Sort button under them, and the paged grid's detail box beside them.
# A picks a stack up / puts it down (merging or swapping), holding A picks up half, LB / RB put down or
# take back one at a time while holding, Y sorts, X eats what's under the cursor, B closes.
const INV_X0 := 214.0
const INV_Y0 := 160.0
const INV_P := 66.0
const INV_C := 60.0
const INV_TRASH := 40
const INV_SORT := 41
var inv_c := 0               # cursor: 0-39 slots, 40 trash, 41 sort
var inv_trash_ok := false    # the trash asks once before it destroys
var inv_a_t := -1.0          # how long A has been held on a slot with nothing in hand (-1 = not pending)
var inv_msg := ""
var inv_drag := -1           # mouse: the slot a drag started on
var full_toast_ms := 0

# a shop or crafting bench asks before taking your gold: is there a slot (or a stack with room) for it?
func bag_ok(kind: String, id: String, n: int = 1) -> bool:
	if G.pack_unbounded or G.pack_fits(kind, id, n): return true
	toast("Your backpack is full. Make room first (%s)." % Inp.glyph("inventory"), 2.2)
	return false

func open_inventory() -> void:
	G.pack_sync()
	mode = "panel"; panel_kind = "bag"
	inv_c = G.hb_index(); inv_trash_ok = false; inv_a_t = -1.0; inv_msg = ""

func inv_rect(i: int) -> Rect2:
	if i == INV_TRASH: return Rect2(INV_X0, INV_Y0 + 4 * INV_P + 18.0, INV_C, INV_C)
	if i == INV_SORT: return Rect2(INV_X0 + INV_P + 8.0, INV_Y0 + 4 * INV_P + 26.0, 150, 44)
	return Rect2(INV_X0 + (i % 10) * INV_P, INV_Y0 + (i / 10) * INV_P, INV_C, INV_C)

func inv_at(p: Vector2) -> int:
	for i in 42:
		if inv_rect(i).has_point(p): return i
	return -1

func inv_close() -> void:
	G.pack_return_held()
	inv_a_t = -1.0; inv_trash_ok = false
	mode = "play"; panel_kind = ""

func inv_move(d: String) -> void:
	var c := inv_c
	if c >= 40:
		if d == "up": c = 30 if c == INV_TRASH else 32
		elif d == "left" or d == "right": c = INV_SORT if c == INV_TRASH else INV_TRASH
	else:
		var col: int = c % 10
		var row: int = c / 10
		match d:
			"left": col = (col + 9) % 10
			"right": col = (col + 1) % 10
			"up": row = maxi(0, row - 1)
			"down":
				if row == 3: c = INV_TRASH if col < 2 else INV_SORT; inv_c = c; inv_trash_ok = false; return
				row += 1
		c = row * 10 + col
	inv_c = c; inv_trash_ok = false
	Sfx.play("move", -8.0)

# the A button (or a left click) on the cursor's cell
func inv_press() -> void:
	inv_msg = ""
	if inv_c == INV_SORT:
		G.pack_sort(); Sfx.play("open", -6.0); inv_msg = "Sorted."; return
	if inv_c == INV_TRASH:
		if G.held.is_empty(): inv_msg = "Pick something up first, then put it here to throw it away."; return
		if not G.stackable(String(G.held.id)): inv_msg = G.pack_trash(); return
		if not inv_trash_ok:
			inv_trash_ok = true
			inv_msg = "Press %s again to throw away %d %s for good." % [Inp.glyph("interact"), int(G.held.n), G.pack_name(String(G.held.id))]
			return
		inv_msg = G.pack_trash(); inv_trash_ok = false; Sfx.play("cancel", -4.0); return
	if inv_c >= G.pack_open():
		inv_msg = "Marta at the general store sells a fourth backpack row for %dg." % G.ROW4_COST; return
	if not G.held.is_empty():
		G.pack_put(inv_c); Sfx.play("move", -4.0)
	elif String(G.pack()[inv_c].id) != "":
		inv_a_t = 0.0   # decide on release: a tap picks the stack up, a hold picks up half

func inv_tick(dt: float) -> void:
	if inv_a_t >= 0.0:
		if Input.is_action_pressed("interact"):
			inv_a_t += dt
			if inv_a_t >= 0.35:
				G.pack_pick(inv_c, true); inv_a_t = -1.0; Sfx.play("move", -4.0)
		else:
			G.pack_pick(inv_c, false); inv_a_t = -1.0; Sfx.play("move", -4.0)

# X on the inventory: eat the food under the cursor
func inv_eat() -> void:
	if inv_c >= 40: return
	var id := String(G.pack()[inv_c].id)
	if G.ns_kind(id) == "crops" and G.eat_value(G.ns_key(id)) > 0:
		inv_msg = G.eat(G.ns_key(id)); G.pack_sync()
	elif id != "": inv_msg = "You can't eat that."

func inv_input_event(ev: InputEvent) -> bool:
	if not (ev is InputEventMouseButton or ev is InputEventMouseMotion): return false
	var mp: Vector2 = ev.position
	var at: int = inv_at(mp)
	if ev is InputEventMouseMotion:
		if at >= 0: inv_c = at
		return false
	if not ev.pressed:
		if ev.button_index == MOUSE_BUTTON_LEFT and inv_drag >= 0:
			if at >= 0 and at != inv_drag and not G.held.is_empty():
				inv_c = at; inv_press()
			inv_drag = -1
			get_viewport().set_input_as_handled(); return true
		return false
	if at < 0: return false
	inv_c = at
	if ev.button_index == MOUSE_BUTTON_LEFT:
		var had: bool = not G.held.is_empty()
		if had or at >= 40: inv_press()
		else:
			inv_msg = ""
			if G.pack_pick(at, false): inv_drag = at; Sfx.play("move", -4.0)
	elif ev.button_index == MOUSE_BUTTON_RIGHT and at < 40:
		if G.held.is_empty(): G.pack_pick(at, true)
		else: G.pack_put_one(at)
	get_viewport().set_input_as_handled()
	return true

# what the detail box says about an item
func pack_lines(id: String) -> Array:
	var lines: Array = []
	var k := G.ns_key(id)
	match G.ns_kind(id):
		"tool":
			if k == "auto": lines.append("With Auto in hand, %s uses whichever tool the job in front of you needs." % Inp.glyph("interact"))
			else:
				lines.append("%s with it in hand works the soil, tree or rock in front of you." % Inp.glyph("interact"))
				var tt: int = G.tool_tier_of(k)
				if tt >= 0: lines.append("%s. Brann's forge upgrades it; iron and up charge if you hold %s." % [Art.TIER_N[tt], Inp.glyph("interact")])
		"weapon":
			lines.append("%s attacks with it. With a tool in hand, %s uses the last weapon you held." % [Inp.glyph("attack"), Inp.glyph("attack")])
			if k == "bow": lines.append("Hold %s to draw a stronger arrow." % Inp.glyph("attack"))
			elif k == "spear": lines.append("Long and straight: it goes through everything in a line. The second jab has a step behind it. In the Descent, hold %s to lunge." % Inp.glyph("attack"))
			elif k == "hammer": lines.append("Slow to come up, and it hits everything round you and stops it dead. In the Descent, hold %s to slam the ground." % Inp.glyph("attack"))
			else: lines.append("Three swings make a combo; the third hits twice as hard.")
		"seeds":
			if G.CROPS.has(k):
				var cr: Dictionary = G.CROPS[k]
				var ses: Array = []
				for si in cr.se: ses.append(["Spring", "Summer", "Autumn", "Winter"][int(si)])
				lines.append("Grows in %s, ready in %d days." % [" and ".join(ses) if ses.size() < 3 else "%s, %s and %s" % [ses[0], ses[1], ses[2]], int(cr.days)])
				lines.append("In hand, %s on tilled soil plants it." % Inp.glyph("interact"))
			elif G.FERTILIZERS.has(k): lines.append(String(G.FERTILIZERS[k].get("desc", "Spread it on tilled soil.")))
			elif k == "sprinkler": lines.append("Waters the soil around it every morning.")
			elif k == "scarecrow": lines.append("Keeps crows off the crops around it.")
		"crops":
			var sv: int = G.item_sell(k)
			if sv > 0: lines.append("Sells for %dg each." % sv)
			var ev: int = G.eat_value(k)
			if ev > 0: lines.append("%s here, or %s with it in hand: eat for +%d energy." % [Inp.glyph("attack"), Inp.glyph("interact"), ev])
			if G.pack_group(id) == 5 and ev <= 0: lines.append("Keep this: someone in the valley is waiting for it.")
	if G.stackable(id): lines.append("You carry %d." % G.pack_count(id))
	return lines

const GROUP_N := ["Tools and weapons", "Seeds", "Crops and forage", "Animal products", "Materials", "Food and misc"]
const GROUP_COL := [Color("e8c068"), Color("8ccf6a"), Color("c8e070"), Color("f0e0b0"), Color("a8b0c0"), Color("f08a6a")]

func draw_bag(o: Vector2, f: Font) -> void:
	var r := Rect2(o + Vector2(190, 90), Vector2(900, 590))
	Art.panel(self, r, 0.97)
	hs(f, o, Vector2(214, 128), "Backpack", 20, Art.UI_BRASS)
	hs(f, o, Vector2(330, 128), "%d of %d slots free" % [G.pack_free(), G.pack_open()], 14, Art.UI_MUTED)
	hs(f, o, Vector2(190, 128), "%d gold   %d ore   %d stone   %d feed" % [int(G.s.gold), int(G.s.ore), G.stone(), int(G.s.feed)], 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_RIGHT, 876.0)
	var p: Array = G.pack()
	var row: int = int(G.s.get("hb_row", 0))
	# the live row: a brass bracket and the word HOTBAR
	var hr := Rect2(o + Vector2(INV_X0 - 8, INV_Y0 + row * INV_P - 5), Vector2(10 * INV_P + 4, INV_C + 10))
	draw_rect(hr, Color(Art.UI_BRASS, 0.18)); draw_rect(hr, Color(Art.UI_BRASS, 0.7), false, 2.0)
	hs(f, o, Vector2(INV_X0 - 4, INV_Y0 + row * INV_P - 8), "HOTBAR", 10, Art.UI_BRASS)
	for i in 40:
		var cr: Rect2 = inv_rect(i)
		var rr := Rect2(o + cr.position, cr.size)
		if i >= G.pack_open():
			Art.button(self, rr, false)
			draw_rect(rr.grow(-2), Color(0, 0, 0, 0.45))
			continue
		var e: Dictionary = p[i]
		Art.pack_cell(self, f, rr, e, i == inv_c, i % 10 if i / 10 == row else -1)
		var id := String(e.id)
		if id != "":
			# the Auto-Sort group's colour in the corner
			var gc: Color = GROUP_COL[G.pack_group(id)]
			draw_colored_polygon(PackedVector2Array([rr.position + Vector2(3, rr.size.y - 3), rr.position + Vector2(17, rr.size.y - 3), rr.position + Vector2(3, rr.size.y - 17)]), gc if i != inv_c else gc.darkened(0.35))
		if i == inv_c: draw_rect(rr.grow(2), Art.UI_BRASS, false, 3.0)
	# the locked fourth row: one plate centred over the whole row (the note used to start in the first
	# slot and run under the next ones, so only "Row 4: Marta" showed)
	if G.pack_open() < 40:
		var lr0: Rect2 = inv_rect(30)
		var lrr := Rect2(o + lr0.position + Vector2(2 * INV_P, 16), Vector2(6 * INV_P - 6, 28))
		Art.panel(self, lrr.grow(3), 1.0, false)
		Art.ds(self, f, lrr.position + Vector2(0, 19), "Row 4 locked  ·  Marta at the general store sells it for %dg" % G.ROW4_COST, HORIZONTAL_ALIGNMENT_CENTER, lrr.size.x, 13, Art.UI_INK)
	# trash and sort
	var tr := Rect2(o + inv_rect(INV_TRASH).position, inv_rect(INV_TRASH).size)
	Art.button(self, tr, inv_c == INV_TRASH)
	var tc: Color = Color("e0605a") if inv_trash_ok else (Art.UI_BRASS_INK if inv_c == INV_TRASH else Art.UI_INK)
	draw_rect(Rect2(tr.position + Vector2(18, 18), Vector2(24, 28)), tc, false, 2.0)
	draw_line(tr.position + Vector2(14, 18), tr.position + Vector2(46, 18), tc, 2.0)
	draw_rect(Rect2(tr.position + Vector2(25, 12), Vector2(10, 6)), tc, false, 2.0)
	for lx in [24, 30, 36]: draw_line(tr.position + Vector2(lx, 22), tr.position + Vector2(lx, 42), tc, 1.5)
	if inv_c == INV_TRASH: draw_rect(tr.grow(2), Art.UI_BRASS, false, 3.0)
	var sr := Rect2(o + inv_rect(INV_SORT).position, inv_rect(INV_SORT).size)
	Art.button(self, sr, inv_c == INV_SORT)
	Art.ds(self, f, sr.position + Vector2(0, 28), "Sort  (%s)" % Inp.glyph("block"), HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 16, Art.UI_BRASS_INK if inv_c == INV_SORT else Art.UI_INK)
	# the group key
	var gx: float = INV_X0 + 2 * INV_P + 110.0
	for gi in GROUP_N.size():
		var gy: float = INV_Y0 + 4 * INV_P + 26.0 + (gi % 3) * 16.0
		var gxx: float = gx + (gi / 3) * 170.0
		draw_rect(Rect2(o + Vector2(gxx, gy - 9), Vector2(9, 9)), GROUP_COL[gi])
		hs(f, o, Vector2(gxx + 14, gy), GROUP_N[gi], 12, Art.UI_MUTED)
	# the detail box: what's under the cursor (or in hand)
	var dr := Rect2(o + Vector2(INV_X0 + 10 * INV_P + 6, INV_Y0 - 10), Vector2(1074.0 - (INV_X0 + 10 * INV_P + 6), 4 * INV_P + 12))
	Art.panel(self, dr, 0.9, false)
	var did := ""
	if inv_c < 40 and inv_c < G.pack_open(): did = String(p[inv_c].id)
	if did != "":
		var ic: Array = G.pack_icon(did)
		if String(ic[0]) != "": Art.piece_tl(self, String(ic[0]), dr.position + Vector2(dr.size.x * 0.5 - 24, 10), Vector2(48, 48), ic[1])
		else: Art.ds(self, f, dr.position + Vector2(0, 44), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, dr.size.x, 20, Art.UI_INK)
		Art.dms(self, f, dr.position + Vector2(8, 80), G.pack_name(did), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x - 16.0, 16, 2, Art.UI_BRASS)
		var g: int = G.pack_group(did)
		var cw: float = Art.tw(f, GROUP_N[g], 11) + 14.0
		var chip := Rect2(dr.position + Vector2((dr.size.x - cw) * 0.5, 104), Vector2(cw, 16))
		draw_rect(chip, Color(GROUP_COL[g], 0.22)); draw_rect(chip, GROUP_COL[g], false, 1.0)
		Art.ds(self, f, chip.position + Vector2(0, 12), GROUP_N[g].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, cw, 10, GROUP_COL[g].lightened(0.25))
		Art.paras(self, f, dr.position + Vector2(10, 138), pack_lines(did), dr.size.x - 20.0, dr.size.y - 133.0, 13, 4.0, Art.UI_INK)
	else:
		Art.dms(self, f, dr.position + Vector2(10, 40), "An empty slot." if inv_c < 40 else ("Sorts everything: tools and weapons, seeds, crops and forage, animal products, materials, then food." if inv_c == INV_SORT else "Drop a stack here to throw it away."), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x - 20.0, 13, 6, Art.UI_MUTED)
	# the stack in hand follows the cursor
	if not G.held.is_empty():
		var hc: Rect2 = inv_rect(inv_c)
		var hpos: Vector2 = o + hc.position + Vector2(18, -18)
		if inv_drag >= 0: hpos = o + get_viewport().get_mouse_position() - Vector2(26, 26)
		Art.pack_cell(self, f, Rect2(hpos, Vector2(52, 52)), G.held, true)
	if inv_msg != "":
		hs(f, o, Vector2(190, 596), inv_msg, 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	var pad: bool = Inp.pad_last
	var hint: String = Inp.say("{interact} pick up / put down   ·   hold {interact}: half   ·   {slot_prev} / {slot_next}: one at a time   ·   {block} sort   ·   {attack} eat   ·   {roll} close") if pad else "Click: pick up / put down   ·   right-click: half, or one at a time   ·   drag to move   ·   %s sort   ·   %s eat   ·   Esc close" % [Inp.glyph("block"), Inp.glyph("attack")]
	hs(f, o, Vector2(190, 626), hint, 13, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	var e2 := ""
	for k in 4:
		if G.s.elems[k]: e2 += G.EL_NAME[k] + "  "
	hs(f, o, Vector2(214, 664), "Elements: %s     Rune circles %d/6     Mine best %d     Descent best %d" % [e2 if e2 != "" else "none yet", G.s.runes.count(true), int(G.s.mine_best), int(G.s.descent_best)], 13, Art.UI_MUTED)

# ---------------------------------------------------------------- items on the ground (v0.54)
# What a full backpack can't take lands at your feet and bobs there until you have room and walk over it.
func drops_tick(dt: float) -> void:
	if typeof(G.s.get("drops")) != TYPE_ARRAY: G.s.drops = []
	while not G.spill.is_empty():
		var sp: Dictionary = G.spill.pop_front()
		var a: float = rng.randf() * TAU
		var at: Vector2 = P.pos + Vector2(cos(a), sin(a)) * rng.randf_range(16.0, 34.0)
		G.s.drops.append({"x": at.x, "y": at.y, "room": room, "id": sp.id, "n": int(sp.n), "t": 0.0})
		if Time.get_ticks_msec() - full_toast_ms > 4000:
			full_toast_ms = Time.get_ticks_msec()
			toast("Your backpack is full: %s is on the ground at your feet." % G.pack_name(String(sp.id)), 2.6); Sfx.play("cancel", -6.0)
	var keep: Array = []
	for d in G.s.drops:
		if String(d.get("room", "")) == room and int(d.n) > 0:
			d.t = float(d.get("t", 0.0)) + dt
			var dp := Vector2(float(d.x), float(d.y))
			var dist: float = dp.distance_to(P.pos)
			if float(d.t) > 0.8 and dist < 84.0 and G.pack_room(String(d.id)) > 0:
				dp = dp.move_toward(P.pos, 260.0 * dt); d.x = dp.x; d.y = dp.y
				if dp.distance_to(P.pos) < 20.0:
					var took: int = G.pack_pickup(String(d.id), int(d.n))
					d.n = int(d.n) - took
					if took > 0: got("+%d %s" % [took, G.pack_name(String(d.id))], Color(0.85, 1.0, 0.8)); Sfx.play("harvest", -8.0)
		if int(d.n) > 0: keep.append(d)
	G.s.drops = keep

func draw_drops() -> void:
	if typeof(G.s.get("drops")) != TYPE_ARRAY: return
	var f := ThemeDB.fallback_font
	for d in G.s.drops:
		if String(d.get("room", "")) != room: continue
		var dp := Vector2(float(d.x), float(d.y))
		var bob: float = sin(float(Time.get_ticks_msec()) / 260.0 + dp.x) * 3.0
		Art.shadow(self, dp + Vector2(0, 8), 11.0, 0.3)
		var ic: Array = G.pack_icon(String(d.id))
		Art.piece_tl(self, String(ic[0]), dp + Vector2(-14, -22 + bob), Vector2(28, 28), ic[1])
		if int(d.n) > 1: Art.otext(self, f, dp + Vector2(12, 8 + bob), str(int(d.n)), 12, Art.UI_INK, 30.0)

# A with food in hand and nothing in front of you eats it
func hand_eat() -> bool:
	var id := String(G.hb_entry().id)
	if G.ns_kind(id) != "crops" or G.eat_value(G.ns_key(id)) <= 0: return false
	toast(G.eat(G.ns_key(id)), 1.6)
	G.pack_sync()
	return true

# ---------------------------------------------------------------- the paged grid (v0.44.1)
# One controller-first layout for every collection screen: the bag, the Journal's books, and the market
# stall when it comes. Four by three cells a page, a detail box for the selected cell, a page counter.
# Nothing scrolls: the d-pad moving off the left or right edge turns the page, and so do LT / RT.
# Each cell is {n, c (count, -1 for none), icon (atlas key or ""), ore?, dim?, pad?, lines: [detail lines]}.
const PG_COLS := 4
const PG_ROWS := 3
const PG_PER := 12
const PG_CW := 142.0
const PG_CH := 118.0
const PG_GAP := 8.0

func pg_dir() -> String:
	for d in ["left", "right", "up", "down"]:
		if Input.is_action_just_pressed(d): return d
	return ""

func pg_pages(n: int) -> int:
	return maxi(1, (n + PG_PER - 1) / PG_PER)

# one d-pad press on a grid of n cells; off the left or right edge goes to the next or previous page
func pg_step(i: int, n: int, dir: String) -> int:
	if n <= 0: return 0
	i = clampi(i, 0, n - 1)
	var pages: int = pg_pages(n)
	var p: int = i / PG_PER
	var l: int = i % PG_PER
	var col: int = l % PG_COLS
	var row: int = l / PG_COLS
	match dir:
		"right":
			if col < PG_COLS - 1 and i + 1 < n: return i + 1
			return mini(((p + 1) % pages) * PG_PER + row * PG_COLS, n - 1)
		"left":
			if col > 0: return i - 1
			return mini(((p - 1 + pages) % pages) * PG_PER + row * PG_COLS + PG_COLS - 1, n - 1)
		"down":
			if row < PG_ROWS - 1:
				if i + PG_COLS < n: return i + PG_COLS
				var last: int = mini(n - 1, p * PG_PER + PG_PER - 1)
				if (last % PG_PER) / PG_COLS > row: return last
		"up":
			if row > 0: return i - PG_COLS
	return i

# LT / RT: the same cell on the next or previous page
func pg_jump(i: int, n: int, d: int) -> int:
	if n <= 0: return 0
	var pages: int = pg_pages(n)
	var p: int = (clampi(i, 0, n - 1) / PG_PER + d + pages) % pages
	return mini(p * PG_PER + clampi(i, 0, n - 1) % PG_PER, n - 1)

# a padded grid (books start on a fresh page) never rests on a blank cell
func pg_settle(cells: Array, i: int) -> int:
	i = clampi(i, 0, maxi(0, cells.size() - 1))
	while i > 0 and bool(cells[i].get("pad", false)): i -= 1
	return i

func pg_icon(f: Font, it: Dictionary, c: Vector2, sc: float) -> void:
	var tint := Color(1, 1, 1, 0.35) if bool(it.get("dim", false)) else Color.WHITE
	if String(it.get("animal", "")) != "":
		Art.animal(self, String(it.animal), c + Vector2(0, 18.0 * sc), Vector2.DOWN, false, 0.0, float(it.get("asc", 2.0)) * sc * 0.55, tint)
	elif bool(it.get("ore", false)) and String(it.get("icon", "")) == "":
		var pts := PackedVector2Array()
		for q in [Vector2(0, -15), Vector2(14, -5), Vector2(10, 15), Vector2(-10, 15), Vector2(-14, -5)]: pts.append(c + q * sc * 0.9)
		draw_colored_polygon(pts, Color("8a96a8") * tint)
	elif String(it.get("icon", "")) != "":
		Art.piece(self, String(it.icon), c + Vector2(0, 16.0 * sc), sc, tint)
	else:
		var ic := Color("e8e0c8")
		var nm: String = String(it.n).to_lower()
		if nm.contains("milk") or nm.contains("cream"): ic = Color("f4f4f4")
		elif nm.contains("wool"): ic = Color("e8e8f0")
		elif nm.contains("truffle"): ic = Color("6a4a2a")
		elif G.FISH.has(nm.split(" ")[0]) or nm.contains("fish") or nm.contains("fin") or nm.contains("bass") or nm.contains("eel") or nm.contains("carp") or nm.contains("salmon") or nm.contains("trout"): ic = Color("5aa8d8")
		draw_circle(c, 14.0 * sc, Color(0, 0, 0, 0.35))
		draw_circle(c, 12.0 * sc, ic * tint)
		Art.ds(self, f, c + Vector2(-12.0 * sc, 6.0 * sc), String(it.n).substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 24.0 * sc, int(16.0 * sc), Art.UI_BRASS_INK)

# draws one page of cells (the page holding sel) at x0,y0, its detail box to the right and the counter below
func pg_draw(o: Vector2, f: Font, cells: Array, sel: int, at: Vector2, head: String = "") -> void:
	var n: int = cells.size()
	if n == 0: return
	sel = clampi(sel, 0, n - 1)
	var p: int = sel / PG_PER
	for l in PG_PER:
		var i: int = p * PG_PER + l
		if i >= n: break
		var it: Dictionary = cells[i]
		if bool(it.get("pad", false)): continue
		var cell := Rect2(o + at + Vector2(float(l % PG_COLS) * (PG_CW + PG_GAP), float(l / PG_COLS) * (PG_CH + PG_GAP)), Vector2(PG_CW, PG_CH))
		Art.button(self, cell, i == sel)
		if it.has("cat"):
			# the item's kind: a coloured corner flag (bright on the selected brass cell, softer on the rest)
			var cc: Color = Art.CAT_COL.get(String(it.cat), Art.UI_MUTED)
			draw_colored_polygon(PackedVector2Array([cell.position + Vector2(3, 3), cell.position + Vector2(25, 3), cell.position + Vector2(3, 25)]), cc if i != sel else cc.darkened(0.35))
		pg_icon(f, it, cell.position + Vector2(PG_CW * 0.5, 40), 1.4)
		var ink: Color = Art.UI_BRASS_INK if i == sel else (Art.UI_MUTED if bool(it.get("dim", false)) else Art.UI_INK)
		Art.ds(self, f, cell.position + Vector2(6, 88), String(it.n), HORIZONTAL_ALIGNMENT_CENTER, PG_CW - 12.0, 14, ink)
		if int(it.get("c", -1)) >= 0:
			Art.ds(self, f, cell.position + Vector2(6, 110), "x%d" % int(it.c), HORIZONTAL_ALIGNMENT_RIGHT, PG_CW - 14.0, 15, Art.UI_BRASS_INK if i == sel else Art.UI_BRASS)
	# the detail box: everything the cell is too small to say
	var gw: float = PG_COLS * (PG_CW + PG_GAP) - PG_GAP
	var gh: float = PG_ROWS * (PG_CH + PG_GAP) - PG_GAP
	var dr := Rect2(o + at + Vector2(gw + 16.0, 0), Vector2(1066.0 - (at.x + gw + 16.0), gh))
	var sit: Dictionary = cells[sel]
	var long: bool = sit.has("long")      # a lot to read: a taller box, and the words start higher up
	if long: dr.size.y += 70.0
	draw_rect(dr, Color(0, 0, 0, 0.18))
	draw_rect(dr, Art.UI_LINE, false, 1.5)
	pg_icon(f, sit, dr.position + Vector2(dr.size.x * 0.5, 38.0 if long else 58.0), 1.5 if long else 2.2)
	Art.dms(self, f, dr.position + Vector2(12, 98.0 if long else 128.0), String(sit.n), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x - 24.0, 18, 2, Art.UI_BRASS)
	var ly: float = 128.0 if long else 176.0
	if sit.has("cat"):
		var cc2: Color = Art.CAT_COL.get(String(sit.cat), Art.UI_MUTED)
		var cw: float = Art.tw(f, String(sit.cat), 12) + 16.0
		var cr := Rect2(dr.position + Vector2((dr.size.x - cw) * 0.5, 160), Vector2(cw, 18))
		draw_rect(cr, Color(cc2, 0.22)); draw_rect(cr, cc2, false, 1.0)
		Art.ds(self, f, cr.position + Vector2(0, 13), String(sit.cat).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, cc2.lightened(0.25))
		ly = 200.0
	Art.paras(self, f, dr.position + Vector2(13, ly), sit.get("lines", []), dr.size.x - 26.0, dr.size.y - ly - 4.0, 13 if long else 14, 7.0, Art.UI_INK)
	# the page counter, with the book or section name when there is one
	var pages: int = pg_pages(n)
	var foot: String = ("%s   ·   " % head) if head != "" else ""
	foot += "Page %d of %d" % [p + 1, pages]
	if pages > 1: foot += Inp.say("     {row_prev} / {row_next}") + ", or walk off the edge, to turn the page"
	Art.ds(self, f, o + at + Vector2(0, gh + 28.0), foot, HORIZONTAL_ALIGNMENT_LEFT, gw + 220.0, 14, Art.UI_MUTED)

func draw_skills(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(190, 90), Vector2(900, 540)), 0.97)
	for i in G.SKILLS.size():
		var k: String = G.SKILLS[i]
		var y: float = 140.0 + i * 92.0
		var lv: int = G.skill(k)
		hs(f, o, Vector2(230, y - 4.0), G.SKILL_N[k], 22, Art.UI_INK)
		Art.dms(self, f, o + Vector2(230, y + 22), G.SKILL_PERK[k], HORIZONTAL_ALIGNMENT_LEFT, 310, 13, 2, Art.UI_MUTED)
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
	# two columns of five, so everybody's on the page; and where each of them is this minute
	var ids: Array = G.NPCS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var r := Rect2(o + Vector2(208.0 + float(i % 2) * 434.0, 108.0 + float(i / 2) * 102.0), Vector2(430, 96))
		Art.button(self, r, false)
		Art.person(self, G.npc_sheet(id), r.position + Vector2(42, 74), Vector2.DOWN, false, 0.0)
		Art.ds(self, f, r.position + Vector2(82, 27), G.NPCS[id].n, HORIZONTAL_ALIGNMENT_LEFT, 190, 18, Art.UI_INK)
		var bd: int = int(G.BDAYS.get(id, 0))
		if bd > 0: Art.ds(self, f, r.position + Vector2(270, 26), "Birthday %s %d" % [G.SEASONS[(bd - 1) / G.SEASON_DAYS], (bd - 1) % G.SEASON_DAYS + 1], HORIZONTAL_ALIGNMENT_RIGHT, 146, 13, Art.UI_MUTED)
		var h: int = G.hearts(id)
		for k in 10:
			var hc := r.position + Vector2(91 + k * 21, 41)
			Art.heart(self, hc, 6.5, 2 if k < h else 0)
		var wh: String = npc_whereabouts(id) if npc_at(id) != "work" else String(AT_WORK.get(id, "in"))
		Art.ds(self, f, r.position + Vector2(82, 66), wh.substr(0, 1).to_upper() + wh.substr(1), HORIZONTAL_ALIGNMENT_LEFT, 334, 14, Art.UI_INK)
		var tk: bool = G.s.talked.get(id, false)
		var gf: bool = G.s.gifted.get(id, false)
		Art.ds(self, f, r.position + Vector2(82, 85), ("Talked today" if tk else "Not talked to today") + "   ·   " + ("Gift given" if gf else "No gift today"), HORIZONTAL_ALIGNMENT_LEFT, 334, 13, Art.UI_BRASS if tk and gf else Art.UI_MUTED)

func draw_calendar(o: Vector2, f: Font) -> void:
	Art.panel(self, Rect2(o + Vector2(190, 90), Vector2(900, 540)), 0.97)
	# fourteen days a season now, so the grid is fourteen across rather than seven
	var doy: int = G.day_of_year()
	hs(f, o, Vector2(190, 124), "Year %d   ·   Today: %s %d" % [G.year_of(), G.season_name(), G.day_of_season()], 18, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 900.0)
	var cw := 56.8
	var ch := 112.0
	for se in 4:
		hs(f, o, Vector2(206, 206 + se * ch), G.SEASONS[se], 15, Art.UI_BRASS)
		for d in G.SEASON_DAYS:
			var dn: int = se * G.SEASON_DAYS + d + 1
			var r := Rect2(o + Vector2(286 + float(d) * cw, 160 + se * ch), Vector2(cw - 4.0, ch - 16.0))
			Art.button(self, r, dn == doy)
			var col: Color = Art.UI_BRASS_INK if dn == doy else Art.UI_INK
			Art.ds(self, f, r.position + Vector2(5, 17), str(d + 1), HORIZONTAL_ALIGNMENT_LEFT, 40, 14, col)
			var line := ""
			if dn % 7 == 0: line = "Fair"
			if d + 1 == G.EV_DAY: line = String(G.EVENTS[se].short)
			if d + 1 == G.FEST_DAY: line = String(G.FEST[["plant", "derby", "harvest", "lantern"][se]].n).split(" ")[0]
			for id in G.BDAYS:
				if int(G.BDAYS[id]) == dn:
					line = ("Dani" if id == "dani" else String(G.NPCS[id].n).split(" ")[0]) + "'s"
					Art.person(self, "npc_dani" if id == "dani" else G.npc_sheet(id), r.position + Vector2(27, 70), Vector2.DOWN, false, 0.0, 1.5)
			if line != "": Art.dms(self, f, r.position + Vector2(4, 88), line, HORIZONTAL_ALIGNMENT_LEFT, cw - 10.0, 10, 2, col)
	hs(f, o, Vector2(190, 614), "Lantern Fair every seventh day   ·   a small day on day %d and a festival on day %d of each season   ·   birthdays marked" % [G.EV_DAY, G.FEST_DAY], 13, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 900.0)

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
			var ic: Array = G.item_icon(k)
			Art.piece_tl(self, String(ic[0]), o + Vector2(287, y - 13), Vector2(27, 27), ic[1])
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

const LQ_LABEL := Vector2(4400, 4270)
var map_sub := 0      # 0 places, 1 people (LT / RT)
func map_at() -> Vector2: return room_out if room != "" else P.pos      # where the map says you are
func map_pt(p: Vector2) -> Vector2: return p if p.x <= W else Vector2(5250, 640) if area_of(p) == "vale" else (Vector2(1280.0 + (p.x - GATE.x) * 0.35, 4590.0 + (p.y - GATE.y) * 0.2) if p.y >= BAND_Y0 else TGATE_F + Vector2(176, 0))      # the temple and the Cinder Stair are off the picture: anything there is shown at the end of its road
func draw_map(o: Vector2, f: Font) -> void:
	# fit the whole valley plus its two legend lines inside the 720px screen: at the old fixed 0.2
	# the map ran 30px off the bottom and the legend was never visible at all
	# and below the tab row (y 40-76): the map used to start at 44 and cover four of the six tabs
	var sc: float = minf(1140.0 / float(W), 518.0 / float(H))
	var mr := Rect2(o + Vector2(640.0 - W * sc * 0.5, 100), Vector2(W * sc, H * sc))
	Art.panel(self, mr.grow(14), 0.97)
	# the valley itself, in miniature (tools/bake_map.sh), a shade down so the names stand out, and white in winter
	var mt := Art.tex("map.png")
	if mt != null: draw_texture_rect(mt, mr, false, Color(0.80, 0.80, 0.80))
	if G.season() == 3: draw_rect(mr, Color(0.88, 0.93, 1.0, 0.34))
	elif G.season() == 2: draw_rect(mr, Color(0.9, 0.5, 0.1, 0.12))
	draw_rect(mr, Color(0, 0, 0, 0.6), false, 2.0)
	# labels dodge each other: each tries above its dot, then below, right and left, and takes the first
	# spot that is clear of every label already placed (Help Wanted used to print straight over Smithy)
	var placed: Array = []
	var lab := func(p: Vector2, s: String, c: Color):
		var dp: Vector2 = mr.position + map_pt(p) * sc
		draw_circle(dp, 5, Color(0, 0, 0, 0.7)); draw_circle(dp, 4, c); placed.append(Rect2(dp - Vector2(4, 4), Vector2(8, 8)))
		var tw: float = Art.tw(f, s, 12) + 4.0
		var cands: Array = [Vector2(-tw * 0.5, -22), Vector2(-tw * 0.5, 6), Vector2(8, -8), Vector2(-tw - 8.0, -8), Vector2(-tw * 0.5, -36), Vector2(-tw * 0.5, 20), Vector2(8, -20), Vector2(8, 5), Vector2(-tw - 8.0, -20), Vector2(-tw - 8.0, 5), Vector2(-tw * 0.5, -50), Vector2(8, -34)]
		if s == "Descent gate": cands.push_front(cands[2])      # (three doors in a row at the foot of the map: one name each side, one above)
		elif s == "Sunken Hollow": cands.push_front(cands[3])
		var pick := Rect2(clampf(dp.x - tw * 0.5, mr.position.x + 2.0, mr.end.x - tw - 2.0), dp.y - 22.0, tw, 15)
		for cv in cands:
			var rr := Rect2(clampf(dp.x + cv.x, mr.position.x + 2.0, mr.end.x - tw - 2.0), dp.y + cv.y, tw, 15)
			var clear: bool = rr.end.y <= mr.end.y - 2.0 and rr.position.y >= mr.position.y
			for q in placed:
				if Rect2(q).intersects(rr): clear = false; break
			if clear: pick = rr; break
		placed.append(pick)
		draw_rect(pick, Color(0.04, 0.08, 0.07, 0.62))
		Art.ds(self, f, pick.position + Vector2(2, 12), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Art.UI_INK)
	if map_sub == 1: vx_map_people(o, mr, sc, f, lab); return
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
	lab.call(LQ_LABEL, "Lantern Quay", Color("6ab0d0"))
	lab.call(MUSEUM_DOOR, "Curator's Hall", Art.UI_INK)
	lab.call(CIRCLES[0], "Lost Temple", Color("c0a0e0"))
	lab.call(Vector2(4060, 2690), "Brookside", Color("8ad06a"))
	vx_map_labels(lab)
	# secrets: a dug one is marked for good, today's scent pulses so you know where to take the dog
	var scent: int = G.opet_scent()
	for oi in OSPOTS.size():
		var op: Vector2 = mr.position + map_pt(OSPOTS[oi]) * sc
		if G.osecret_found(String(G.OSECRETS[oi].id)):
			draw_arc(op, 5, 0, TAU, 12, Color("c8a048"), 2.0)
			draw_line(op + Vector2(-3, -3), op + Vector2(3, 3), Color("c8a048"), 1.5)
			draw_line(op + Vector2(3, -3), op + Vector2(-3, 3), Color("c8a048"), 1.5)
		elif oi == scent:
			var sp2: float = 6.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 180.0)
			draw_arc(op, sp2, 0, TAU, 16, Color("ffd06a"), 2.0)
	for i in 4:
		var ca: Vector2 = mr.position + map_pt(CIRCLES[i]) * sc + Vector2(14 + 13 * i, 0)
		draw_circle(ca, 5, Color(0, 0, 0, 0.6)); draw_circle(ca, 4, EL_COL[i % 4] if G.s.runes[i] else Color(1, 1, 1, 0.25))
	var gp := objective_pos()
	if gp.x >= 0.0:
		var pulse: float = 8.0 + 3.0 * sin(float(Time.get_ticks_msec()) / 160.0)
		draw_arc(mr.position + map_pt(gp) * sc, pulse, 0, TAU, 16, Art.UI_BRASS, 3.0)
	var pp: Vector2 = map_pt(map_at())
	draw_circle(mr.position + pp * sc, 6, Color.WHITE); draw_circle(mr.position + pp * sc, 4, Color("e0384a"))
	Art.ds(self, f, Vector2(o.x + 40.0, mr.end.y + 32), "You (red)   Goal (brass ring)   Rune circles glow when awake   Dug-up secret (gold cross)   %s / %s: who's where" % [Inp.bname("row_prev"), Inp.bname("row_next")], HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 14, Art.UI_MUTED)
	var sline: String = "Secrets turned over: %d of %d." % [G.secrets_found(), G.secrets_total()]
	if G.pet_active() < 0: sline += "  A companion would sniff the rest out for you."
	elif scent >= 0: sline += "  %s keeps pulling toward %s." % [String(G.pets()[G.pet_active()].name), String(G.OSECRETS[scent].where)]
	Art.ds(self, f, Vector2(o.x + 40.0, mr.end.y + 52), sline, HORIZONTAL_ALIGNMENT_CENTER, 1200.0, 14, Art.UI_BRASS)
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

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	if perf_on:
		var td := Time.get_ticks_usec()
		_draw_all()
		perf_draw_us = Time.get_ticks_usec() - td
		return
	_draw_all()

# the rooms that are really outdoors, and so have the valley's weather and seasons (v2.5). The Tidal Cove and the isles are kept
# warm by the sea, the fen never freezes, and the waste, the hollow and the quarry have nothing growing that would show it.
const SEASON_ROOMS := ["", "glade", "orchard", "pasture", "thorn", "ridge", "pass", "hart", "fen"]
func season_art() -> void:
	Art.set_sea(["", "s", "a", "w"][G.season()] if SEASON_ROOMS.has(room) and not (room == "" and area_of(P.pos) == "vale") else "")

func _draw_all() -> void:
	if Art.txt_on: Art.txt.clear()
	season_art(); Art.flat = true; Art.me = P.pos if mode != "edit" and mode != "cs" and not shot.begins_with("atlas") and not flying else Vector2.INF
	var o: Vector2 = cam.position - Vector2(640, 360) if cam != null else Vector2.ZERO
	if shake_mag > 0.05:
		o += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * shake_mag
	var f := ThemeDB.fallback_font
	up_q.clear(); draw_world(o, f); up_flush(); Art.flat = true
	_pm("world tail (fx, rings, labels)")
	draw_drops()
	if room == "":
		draw_arrows()
		lx_after_world()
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
	if not shot.begins_with("atlas"): draw_atmosphere(o)
	if room == "" or room == "inn": draw_npc_bubbles(f)
	# cutscenes still need draw_hud for their dialogue/title/flash/fade overlays (previously this whole
	# function was skipped in "cs" mode, which meant every cutscene flash, title card and "say" line
	# was silently invisible - the cutscene played out as a blank pause with only the camera moving).
	# draw_hud() itself now hides the gameplay-only panels (status bar, hotbar, goal pill, etc.) while
	# mode == "cs", so the cinematic reads clean with no HUD clutter.
	if not shot.begins_with("atlas"): draw_hud(o, f)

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
		Art.glow(self, c, 68.0, Color(1.0, 0.86, 0.50), 0.26 * k)
		draw_circle(c, 6.0, Color(1.0, 0.94, 0.72, 0.55 * k))
	if side_hidden(MINE_DOOR.y) or not seen.has_point(MINE_DOOR): return
	for q in FOOT_LAMPS:
		Art.glow(self, Vector2(q) + Vector2(13, -56), 68.0, Color(1.0, 0.86, 0.50), 0.26 * k)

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
	if room == "" and area_of(P.pos) == "vale": draw_petals(o)
	if wx == 0 or room != "" or soak or shot == "sheet" or (wx == 3 and area_of(P.pos) == "vale"): return      # (it never snows in there)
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
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.10, 0.15, 0.30, 0.30 if heavy else 0.16))      # and the light goes out of the day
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

# what they're saying, over the dusk rather than under it so it can always be read
# where each speech bubble goes. Whoever spoke first keeps their place, and anybody talking over them goes above
const BUB_W := 230.0
func bub_rects(f: Font) -> Dictionary:
	var out := {}
	for id in npc_bub:
		var np: Vector2 = npc_spot(id)
		if np == Vector2.INF: continue
		var ts: Vector2 = f.get_multiline_string_size(String(npc_bub[id].s), HORIZONTAL_ALIGNMENT_LEFT, BUB_W, Art.big_sz(15))
		var w: float = minf(ts.x, BUB_W) + 18.0
		var r := Rect2(np.x - w * 0.5, np.y - 72.0 - ts.y, w, ts.y + 8.0)
		if cam != null and absf(np.x - cam.position.x) < 630.0: r.position.x = clampf(r.position.x, cam.position.x - 632.0, cam.position.x + 632.0 - w)      # (they're near the edge: the words aren't cut by it)
		var up1 := r
		for go in out.size() + 1:
			var hit := false
			for o in out:
				if r.grow(5.0).intersects(out[o]): r.position.y = float(out[o].position.y) - r.size.y - 9.0; hit = true
			if not hit: break
		if bub_hid(r, f):      # no room over their head, or a banner's there: under their feet instead
			var dn := Rect2(up1.position.x, np.y + 24.0, w, up1.size.y); var bn: Rect2 = banner_rect(f); bn.position += cam.position - Vector2(640, 360)
			if toast_t > 0.0 and dn.end.x > bn.position.x - 6.0 and dn.position.x < bn.end.x + 6.0: dn.position.y = maxf(dn.position.y, bn.end.y + 9.0)
			for go in out.size() + 1:
				var hit := false
				for o in out:
					if dn.grow(5.0).intersects(out[o]): dn.position.y = float(out[o].end.y) + 9.0; hit = true
				if not hit: break
			if not bub_hid(dn, f): r = dn
		out[id] = r
	return out
func bub_hid(r: Rect2, f: Font) -> bool:
	if cam == null: return false
	var s := Rect2(r.position - cam.position + Vector2(640, 360), r.size)
	if s.end.x < 0.0 or s.position.x > 1280.0 or s.end.y < -160.0 or s.position.y > 720.0: return false      # (they're not on the screen themselves)
	return s.position.y < 4.0 or s.end.y > 636.0 or Rect2(0, 0, 304, 110).intersects(s) or (toast_t > 0.0 and banner_rect(f).grow(4.0).intersects(s)) or (s.position.y < 50.0 and s.end.x > 500.0)
func draw_npc_bubbles(f: Font) -> void:
	var rs: Dictionary = bub_rects(f)
	var ids: Array = rs.keys(); ids.reverse()      # the highest first, so its tail passes behind the ones below
	for id in ids:
		var np: Vector2 = npc_spot(id); var b: Dictionary = npc_bub[id]; var r: Rect2 = rs[id]
		var a: float = clampf(float(b.t) * 2.0, 0.0, 1.0)
		var foot: float = maxf(7.0, np.y - 57.0 - r.end.y)      # moved up: the tail still reaches whoever said it
		draw_rect(r.grow(2), Color(0.1, 0.07, 0.03, 0.85 * a)); draw_rect(r, Color(0.96, 0.92, 0.8, 0.95 * a))
		var tail := PackedVector2Array([Vector2(np.x - 5, r.end.y), Vector2(np.x + 5, r.end.y), Vector2(np.x, r.end.y + foot)])
		if r.position.y > np.y: tail = PackedVector2Array([Vector2(np.x - 5, r.position.y), Vector2(np.x + 5, r.position.y), Vector2(np.x, np.y + 14.0)])
		draw_colored_polygon(tail, Color(0.96, 0.92, 0.8, 0.95 * a))
		Art.dms(self, f, r.position + Vector2(8, 4.0 + f.get_ascent(Art.big_sz(15))), String(b.s), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, 15, -1, Color(0.15, 0.1, 0.04, a))

# v4.4: what each of them does with their hands when there's nobody to talk to: [row, frames, which way]
const TRADE := {"brann": [5, 6, Vector2.LEFT], "marta": [6, 6, Vector2.DOWN], "wick": [15, 4, Vector2.DOWN], "ashe": [15, 4, Vector2.DOWN], "wren": [8, 8, Vector2.RIGHT], "fenn": [13, 4, Vector2.DOWN], "bree": [14, 3, Vector2.RIGHT], "odo": [12, 4, Vector2.RIGHT], "pip": [15, 4, Vector2.DOWN]}
var brann_fr := -1      # so the anvil rings once a blow
func draw_worker(id: String, feet: Vector2, tms: float) -> void:
	var sh: String = G.npc_sheet(id); var d: float = P.pos.distance_to(feet)
	if not TRADE.has(id) or d < 118.0 or mode != "play":      # you've come over: they stop, and look at you
		Art.person(self, sh, feet, (P.pos - feet).normalized() if d < 118.0 else Vector2.DOWN, false, tms); return
	var fr: int = Art.worker(self, sh, feet, TRADE[id][2], int(TRADE[id][0]), int(TRADE[id][1]), tms, float(id.length()))
	if id == "brann" and fr >= 0:
		if fr == 4 and brann_fr != 4: Sfx.play("anvil", -9.0 - d / 60.0, 0.04)
		brann_fr = fr
		var u: float = clampf(float(fr) / 4.0, 0.0, 1.0); Art.hand_weapon(self, "hammer", feet + Vector2(-8, -22), -PI * 0.5 - 1.7 * u, 0.0, 0.62)
		if fr == 4: for i in 5: draw_rect(Rect2(feet + Vector2(-40.0 + 5.0 * float(i) * (1.0 if i % 2 == 0 else -1.0), -16.0 - 6.0 * float(i % 3)), Vector2(3, 3)), Color("ffd070"))

# a small activity cue (chatting dots, fishing line) over a villager
func draw_npc_cue(id: String, np: Vector2, f: Font) -> void:
	var tms := float(Time.get_ticks_msec())
	if npc_bub.has(id): return
	var act: String = npc_activity(id)
	if act == "chat":
		for k in 3:
			var up: float = maxf(0.0, sin(tms / 260.0 - float(k) * 0.9))
			draw_circle(np + Vector2(-8.0 + k * 8.0, -62.0 - up * 3.0), 2.2, Color(1, 1, 1, 0.55 + 0.4 * up))
	elif act == "fish":
		var n: Dictionary = npcs[id]
		if n.get("cast_from", Vector2.INF) != np: n["cast_from"] = np; n["cast_to"] = cast_spot(np, Vector2.RIGHT if String(n.at) == "bank" else (POND - np).normalized())
		var to: Vector2 = n.cast_to
		if to == Vector2.INF: return
		n.face = (to - np).normalized()
		var tip: Vector2 = np + Vector2(n.face.x * 16.0, -22.0 + n.face.y * 10.0)
		var bob: Vector2 = to + Vector2(0, sin(tms / 400.0) * 1.5)
		draw_line(np + Vector2(0, -10), tip, Color("6b4a24"), 2.0)
		draw_line(tip, bob, Color(1, 1, 1, 0.6), 1.0)
		draw_circle(bob, 3.0, Color("e04a3a")); draw_circle(bob + Vector2(0, -1), 1.5, Color.WHITE)

func label_fade(at: Vector2, near: float = 90.0, far: float = 170.0) -> float:
	return clampf(1.0 - (P.pos.distance_to(at) - near) / maxf(far - near, 1.0), 0.0, 1.0)

func draw_fade_label(f: Font, at: Vector2, text: String, a: float, w: float = 200.0, sz: int = 14, col: Color = Color(1, 1, 1)) -> void:
	if a <= 0.015 or text == "": return
	Art.ds(self, f, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_CENTER, w, sz, Color(0, 0, 0, a * 0.6))
	Art.ds(self, f, at, text, HORIZONTAL_ALIGNMENT_CENTER, w, sz, Color(col, a))

# wayfinding tags ("Lanternrest village", "To the Lost Temple", ...) are background/UI hints, not
# physical objects, so they're queued here and flushed once at the very end of draw_world instead of
# being drawn inline with the forest and gate pieces - that way a signpost prop or a tree that happens
# to sit near the same spot can never paint over and hide a label the player is meant to always read.
var tag_q: Array = []
func queue_tag(r: Rect2, pos: Vector2, text: String, w: float = 190.0) -> void:
	tag_q.append({"r": r, "pos": pos, "t": text, "w": w})
func flush_tags(f: Font) -> void:
	# place names are carved on the signposts, not pinned over the world: the words only surface as
	# you walk up to the sign, the same way building names do
	for q in tag_q:
		var at: Vector2 = Vector2(q.pos) + Vector2(float(q.w) * 0.5, -4.0)
		var a: float = label_fade(at, 150.0, 300.0)
		if a > 0.02: draw_fade_label(f, Vector2(q.pos) + Vector2(0, -8), q.t, a, float(q.w), 14, Color(1.0, 0.94, 0.8))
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
			if p.y < 338.0 or (p.y >= CINDER_Y0 and (p.x > 3160.0 or p.y > LOW_Y1 + 130.0)) or not vis.has_point(p) or Rect2(536, 366, 560, 120).has_point(p) or (p.x > FARM_X1 and p.y < BAND_Y0 and not (in_acre(p) and p.y > 930.0 and land(1) and (p.x > 4930.0 or p.y < 1330.0 or land(3)))): continue      # nothing grows on the terrace wall
			if on_cliff_face(p): continue
			var cell := Vector2i(int(p.x / 32.0), int(p.y / 32.0))
			if is_dirt(cell) or G.s.plots.has(G.plot_key(Vector2i(int((p.x - PL.x) / PS), int((p.y - PL.y) / PS)))): continue
			# clump density follows the broad meadow patches
			var dens: float = vnoise(p.x / 300.0, p.y / 300.0)
			var r := hash_f(gx * 3 + 1, gy * 5 + 2)
			if r > 0.22 + dens * 0.5: continue
			var kind := hash_f(gx + 11, gy + 23)
			if se == 3:
				if kind < 0.62: continue
				draw_tuft(p, "cl_tuft", 0.45 + kind * 0.25, Color(1.9, 0.98, 1.4))
			elif se == 2:
				if kind < 0.45: draw_tuft(p, "cl_tuft", 0.55 + kind * 0.45, Color(1.0, 0.92, 0.72))
				elif kind < 0.72: draw_leaf(p, kind)
				else: draw_tuft(p, "cl_tuftg", 0.5 + kind * 0.3, Color(0.95, 0.82, 0.55))
			else:
				if kind < 0.52: draw_tuft(p, "cl_tuftg", 0.5 + kind * 0.5, Color(0.88, 1.0, 0.82) if se == 0 else Color(0.78, 0.95, 0.70))
				elif kind < 0.80: draw_bloom(p, kind, se)
				else: draw_pebble(p, kind)

func on_cliff_face(_p: Vector2) -> bool: return false      # world_land.gd: nothing grows out of the observatory hill's rock

func draw_tuft(p: Vector2, nm: String, sc: float, col: Color) -> void:
	Art.piece(cv, nm, p, sc, col)

func draw_bloom(p: Vector2, k: float, se: int) -> void:
	var pal: Array = SPRING_FLOWERS if se == 0 else SUMMER_FLOWERS
	var col: Color = pal[int(k * 97.0) % pal.size()]
	var n: int = 2 + int(k * 31.0) % 3
	for i in n:
		var o := Vector2(sin(k * 40.0 + float(i) * 2.1) * 9.0, cos(k * 33.0 + float(i) * 1.7) * 5.0)
		cv.draw_rect(Rect2(p.x + o.x - 1.0, p.y + o.y - 1.0, 2, 5), Color(0.33, 0.50, 0.16))
		cv.draw_rect(Rect2(p.x + o.x - 2.0, p.y + o.y - 3.0, 4, 3), col)
		cv.draw_rect(Rect2(p.x + o.x - 1.0, p.y + o.y - 2.0, 2, 1), Color(1, 1, 1, 0.5))

func draw_leaf(p: Vector2, k: float) -> void:
	var cols := [Color("c8702e"), Color("b8502a"), Color("d89a3a"), Color("96421f")]
	for i in 3:
		var o := Vector2(sin(k * 51.0 + float(i) * 2.4) * 13.0, cos(k * 44.0 + float(i) * 1.9) * 7.0)
		cv.draw_rect(Rect2(p.x + o.x - 2.0, p.y + o.y - 1.0, 5, 3), cols[(int(k * 71.0) + i) % 4])

func draw_pebble(p: Vector2, k: float) -> void:
	var n: int = 1 + int(k * 23.0) % 3
	for i in n:
		var o := Vector2(sin(k * 61.0 + float(i) * 2.2) * 11.0, cos(k * 47.0 + float(i) * 1.5) * 6.0)
		var rr: float = 2.0 + fmod(k * 13.0 + float(i), 2.0)
		cv.draw_circle(p + o + Vector2(0, 1), rr, Color(0, 0, 0, 0.16))
		cv.draw_circle(p + o, rr, Color(0.58, 0.55, 0.50))
		cv.draw_circle(p + o - Vector2(0, rr * 0.3), rr * 0.5, Color(0.72, 0.70, 0.64))

# the turf, the roads and the zone washes under everything (drawn into the ground chunks)
func draw_terrain(vis: Rect2) -> void:
	cv.draw_rect(Rect2(0, 0, W, H), [Color("5b8a3c"), Color("5f9a38"), Color("8a7c3a"), Color("c6d4dc")][G.season()])
	# zones
	cv.draw_rect(Rect2(0, 0, W, 300), Color("6a655e"))
	cv.draw_rect(Rect2(0, 220, W, 90), Color("56524c"))
	cv.draw_rect(Rect2(200, 340, 1100, 840), Color("6a9a44"))
	cv.draw_rect(Rect2(1300, 440, 400, 330), Color("7aae52"))
	cv.draw_rect(Rect2(300, 1844, 2952, 1736), Color("6a9a44"))
	# real ground tiles
	var tx0 := int(floor(vis.position.x / 32.0))
	var ty0 := maxi(10, int(floor(vis.position.y / 32.0)))
	for tx in range(maxi(0, tx0), mini(int(W / 32.0), int(ceil(vis.end.x / 32.0)))):
		for ty in range(ty0, mini(int(H / 32.0), int(ceil(vis.end.y / 32.0)))):
			var cp := Vector2(tx * 32.0 + 16.0, ty * 32.0 + 16.0)
			var hv2 := hash_f(tx, ty)
			var nm := "gr0" if hv2 < 0.6 else "gr%d" % (1 + int(hv2 * 10.0) % 4)
			var tint := Color.WHITE
			var cell := Vector2i(tx, ty)
			var dirt := is_dirt(cell)
			if not dirt:
				tint = turf_tint(tx, ty)
			if dirt:
				nm = "sd%d" % (int(hv2 * 10.0) % 4)
				tint = Color(1.05, 0.86, 0.76) if road_cells.has(cell) else Color(0.98, 0.8, 0.68)
			if cp.y < 300 or (cp.y >= CINDER_Y0 and (cp.x > 3232.0 or cp.y > LOW_Y1 + 176.0)): continue
			if tint == Color.WHITE: Art.piece_tl(cv, nm, Vector2(tx * 32.0, ty * 32.0), Vector2(32, 32))
			else: _tile_tint(nm, Vector2(tx * 32.0, ty * 32.0), tint)
			# winter lies snow over the turf rather than merely cooling it: tinting a green tile
			# can never make it read as white, so the cover is drawn on top, thinner where the
			# ground is high and the wind scours it
			if G.season() == 3 and not dirt:
				var sn: float = 0.82 + vnoise(float(tx) / 6.0 + 5.0, float(ty) / 6.0 + 9.0) * 0.12
				cv.draw_rect(Rect2(float(tx) * 32.0, float(ty) * 32.0, 32, 32), Color(0.93, 0.96, 1.0, sn))
			if dirt and cp.y >= 300: dirt_edges(cell, Vector2(tx * 32.0, ty * 32.0), hv2, turf_tint(tx, ty))

# the mountain meets the lawn behind a scattered treeline, so the join is never a bare straight edge
func draw_treeline(vis: Rect2) -> void:
	for i in 94:
		var bx := 20.0 + float(i) * 48.0 + hash_f(i, 9) * 44.0
		if absf(bx - 1280.0) < 400.0 or absf(bx - 3372.0) < 150.0: continue
		var hb := hash_f(i, 4)
		var by := 288.0 + hb * 30.0
		if not vis.has_point(Vector2(bx, by)): continue
		if hash_f(i, 21) < 0.74:
			Art.piece(cv, "hr_pine%d" % (i % 2) if G.season() == 3 else "a11_pine", Vector2(bx, by), 1.0 + hb * 0.7)
		else:
			Art.piece(cv, "hr_rock" if G.season() == 3 else "a11_boulder", Vector2(bx, by + 6.0), 0.8 + hb * 0.5)

# depth sort for the y-sorted world. sort_custom calls a GDScript lambda for every comparison (2ms+ for
# the 700 trees and props of the Harbour Road); instead each item's depth and index are packed into one
# float and sorted natively. Equal depths keep the order they were queued in.
# ---- standing up (v4.8). Anything drawn before the sorted things is painted on the ground: people walk over the top of it. If it stands up, draw
# it with `up` (a piece) or `upf` (anything else) in place of Art.piece, and it joins whatever's being sorted this frame. Where nothing's
# sorted afterwards it's drawn at the end of the frame instead, so it can't go missing
var up_q: Array = []
var up_lost := 0      # anything asked for while the still ground is being painted would never be seen: a test keeps this at 0
func up(nm: String, at: Vector2, sc: float = 1.0, mod: Color = Color.WHITE, dy: float = 0.0) -> void:
	if chunk_pass: up_lost += 1
	up_q.append({"y": at.y + dy, "k": "p", "nm": nm, "p": at, "sc": sc, "mod": mod})
func upf(y: float, c: Callable) -> void: up_q.append({"y": y, "k": "f", "f": c})
func up_take(ds: Array) -> void: ds.append_array(up_q); up_q.clear()
func up_flush() -> void:
	for e in up_q:
		if String(e.k) == "p": Art.piece(self, e.nm, e.p, e.sc, e.mod)
		else: e.f.call()
	up_q.clear()

func ysort(ds: Array) -> Array:
	var n: int = ds.size()
	if n > 8192:
		ds.sort_custom(func(a, b): return a.y < b.y)
		return ds
	var keys := PackedFloat64Array()
	keys.resize(n)
	for i in n: keys[i] = floorf((float(ds[i].y) + 4096.0) * 8.0) * 8192.0 + float(i)
	keys.sort()
	var out: Array = []
	out.resize(n)
	for i in n: out[i] = ds[int(fmod(keys[i], 8192.0))]
	return out

func draw_world(o: Vector2, f: Font) -> void:
	if room != "":
		draw_room(f); return
	tag_q.clear()
	perf_last = Time.get_ticks_usec()
	var vis := Rect2(o - Vector2(80, 80), Vector2(1440, 880))
	view_o = o
	var in_t: bool = area_of(P.pos) == "temple"
	var in_v: bool = area_of(P.pos) == "vale"
	var in_c: bool = area_of(P.pos) == "cinder" or in_v      # (off the valley, below the gates: nothing of the town's drawn)
	if in_t: draw_temple_floor(vis)
	elif in_v: draw_vale_floor(vis)
	elif in_c: draw_rect(vis, Color("08060c"))
	elif chunk_use:
		draw_rect(Rect2(0, 0, W, H), [Color("5b8a3c"), Color("5f9a38"), Color("8a7c3a"), Color("c6d4dc")][G.season()])
		draw_chunks(vis)
	else: draw_terrain(vis)
	_pm("terrain tiles")
	lx_ground(vis)
	_pm("river + lanes (lx_ground)")
	if gs(): draw_cliffs(vis)
	if in_c and not in_v: lx_cinder(vis)
	_pm("cliffs + cinder floor")
	if gs():
		draw_gardens(vis)
		draw_door_stones(vis)
	if gs() and not in_t and not in_c: draw_ground_detail(vis)
	for pt in G.s.decor:
		if G.LAY.has(pt.k) and G.LAY[pt.k].has("tile") and vis.has_point(Vector2(pt.x, pt.y)):
			Art.piece_tl(self, G.LAY[pt.k].tile, Vector2(floor(float(pt.x) / 32.0) * 32.0, floor(float(pt.y) / 32.0) * 32.0), Vector2(32, 32))
	# stone kerbs where the paving meets the grass
	var kc := Color("5e5446")
	var kl := Color("b8a888")
	for seg in []:
		draw_line(seg[0], seg[1], kc, 6.0)
		draw_line(seg[0] + Vector2(0, -2), seg[1] + Vector2(0, -2), kl, 2.0)
	_pm("gardens, door stones, ground detail")
	# the range, and the foot of the pass
	var on_farm: bool = side_of(P.pos.y) == 0 and not in_t
	if in_v: draw_field(f)
	if on_farm:
		if gs():
			draw_range(vis)
			draw_foothill(vis)
			draw_treeline(vis)
		# farm: house, bin, field
		Art.ds(self, f, Vector2(500, 680), "Shipping bin", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.85))      # the bin itself is in world_dig.gd
		draw_foothill_live()
		draw_field(f)
		draw_pen()
	_pm("farm range, mine mouth, field")
	# placed decor and laid paths: only what is near the screen (a long-kept farm can hold hundreds)
	var dvis: Rect2 = vis.grow(160)
	var dl: Array = []
	for dc0 in G.s.decor:
		if dvis.has_point(Vector2(dc0.x, dc0.y)): dl.append(dc0)
	for dc in dl:
		var dd: Dictionary = dinfo(dc.k)
		if place.size() > 0 and place.t == "decor" and G.s.decor[int(place.id)] == dc: continue
		if G.LAY.has(dc.k):
			if G.LAY[dc.k].has("solid"):
				var fc: Vector2i = cell_of(Vector2(dc.x, dc.y))
				upf(float(fc.y) * 32.0 + 30.0, draw_fence_cell.bind(fc))
			continue
		up(dd.p, Vector2(dc.x, dc.y), float(dd.sc))
		if G.MACHINES.has(dc.k): upf(float(dc.y) + 0.2, draw_machine_state.bind(dc, f))
	if place.size() > 0 and place.t == "decor": draw_place(f)
	if mode == "edit": draw_editor_world(f)
	draw_forage(f)
	draw_bugs()
	draw_scent()
	draw_bowl()
	if G.s.get("mail", []).size() > 0:
		var bb := float(Time.get_ticks_msec()) / 300.0
		draw_circle(Vector2(500, 584 + sin(bb) * 3.0), 10, Art.UI_BRASS); Art.ds(self, f, Vector2(494, 590 + sin(bb) * 3.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 12, 16, Art.UI_BRASS_INK)
	# scarecrows and sprinklers on the plots near the screen (an 800-plot farm is not walked every frame)
	var pvis: Rect2 = vis.grow(60)
	for pk2 in plots_near(Rect2(cam.position - Vector2(700, 420), Vector2(1400, 840))):
		if not G.s.plots.has(pk2): continue
		var pxy: Vector2 = PL + Vector2(pk_xy(pk2)) * PS
		if not pvis.has_point(pxy): continue
		var pd: Dictionary = G.s.plots[pk2]
		if pd.get("sc", false): upf(pxy.y + 26.0, func(): Art.piece_tl(self, "g_d_scare", pxy + Vector2(8, -22), Vector2(32, 52)))
		if pd.get("sp", false): Art.piece_tl(self, "ti_can3", pxy + Vector2(0.17, 0.17) * PS, Vector2(32, 32), Color(0.75, 0.9, 1.0))
	# forest walls, gateways and area edges - their forest TREES and structural pieces (pillars,
	# lamps, signposts, columns) are queued into the shared y-sort list `ds` below instead of being
	# drawn immediately, so they correctly pass in front of or behind buildings/shrines/player
	# depending on true depth, rather than always losing to (or always covering) whatever draws later
	_pm("decor, forage, bugs, plots")
	var ds: Array = []
	draw_area_edges(vis, f, ds)
	_pm("area edges + forest floor")
	draw_cart_stops()
	if gd() and not in_t and not in_c: low_scenery(vis)
	draw_glade_gate()
	draw_museum_gate()
	draw_wild_gates()
	draw_festival()
	draw_trail_glints()
	# wilds / circles - queued too, so the forest can correctly overlap their edges
	# (only from inside the temple: from the farm side the temple ground is woodland, and the totems used to
	# stand up through the middle of those trees)
	for i in (4 if area_of(P.pos) == "temple" else 0):
		ds.append({"y": CIRCLES[i].y - 400.0, "k": "circle", "i": i})   # the shrine floor lies under everything
		for pk in pil_n(i): ds.append({"y": pillar_pos(CIRCLES[i], pk, pil_n(i)).y + (16.0 if puzzle.is_empty() or puzzle.i != i else -60.0), "k": "cpil", "i": i, "pk": pk})
	# village buildings: nothing of Lanternrest is drawn while you are still up on the farm
	if side_of(P.pos.y) == 1 and not in_c:
		# (v4.7: in with everything that has a front and a back. They used to be painted on the ground, so anyone going round behind the well walked over its roof)
		ds.append({"y": WELL.y - 12.0, "k": "ftree", "nm": "cl_well", "p": WELL, "sc": 1.0, "mod": Color.WHITE})
		for fp in FOUNTAINS: ds.append({"y": fp.y + 18.0, "k": "fount", "p": fp})
		ds.append({"y": MUSEUM_DOOR.y - 14.0, "k": "ftree", "nm": "tf_statue", "p": MUSEUM_DOOR + Vector2(0, -6), "sc": 1.4, "mod": Color.WHITE})
		Art.ds(self, f, WELL + Vector2(-50, 53), "Well", HORIZONTAL_ALIGNMENT_CENTER, 100, 14, Color(1, 1, 1, 0.8))
		draw_pond(f)
	# gate
	draw_rect(Rect2(GATE.x - 46, GATE.y - 96, 92, 100), Color("0c0814") if G.s.ch1_done else Color("2a2a34"))
	Art.piece(self, "tf_secret", GATE + Vector2(0, 10), 2.6, Color.WHITE if G.s.ch1_done else Color(0.7, 0.7, 0.8))
	# drawables sorted by y
	for b in BUILD:
		if not bmove.is_empty() and b.get("id", "") == bmove.id: continue
		if not bld_up(b):
			if on_farm: draw_plot_marker(b, vis)
			continue
		ds.append({"y": bat(b).y - (400.0 if bool(b.get("flat", false)) else 0.0), "k": "bld", "b": b, "at": bat(b)})
	# the Help Wanted board stands in the plaza: drawn y-sorted with everything else (it used to be drawn only
	# while the farm was on screen, so from the plaza itself you could use the board but never see it)
	if vis.grow(120).has_point(BOARD): ds.append({"y": BOARD.y + 30.0, "k": "board"})
	var migd: bool = int(G.s.get("farm_mig", 0)) >= 1
	for pr in PROPS:
		if migd and MIG_PROPS.has(pr.p) and area_of(pr.at) == "farm": continue
		ds.append({"y": pr.at.y, "k": "bld", "b": pr})
	if in_c and not in_v:
		for pr in CINDER_PROPS: ds.append({"y": pr.at.y, "k": "bld", "b": pr})
	for t in trees:
		if vis.has_point(t): ds.append({"y": t.y, "k": "tree", "p": t})
	if cs_from == Vector2.ZERO: ds.append({"y": P.pos.y, "k": "player"})
	if not dani_abed(): ds.append({"y": dani.pos.y, "k": "dani"})
	for m in wilds: if vis.has_point(m.pos): ds.append({"y": m.pos.y, "k": "wild", "m": m})
	for id in G.NPCS:
		if npc_here(id): ds.append({"y": npc_pos(id).y, "k": "npc", "id": id})
	for i in mini(apos.size(), G.s.herd.size()):
		if int(G.s.herd[i].get("pen", 0)) != 3 and not vx_away(i): ds.append({"y": apos[i].pos.y, "k": "animal", "i": i})
	if G.pet_active() >= 0: ds.append({"y": pet_pos.y, "k": "pet"})
	vx_world_ds(ds, vis)
	lx_ds(ds, vis)
	up_take(ds)
	_pm("gates, well, gate, ds build")
	ds = ysort(ds)
	keep_scan(ds)
	_pm("ds sort + keep scan (%d items)" % 0)
	perf_sec["ds items"] = int(perf_sec.get("ds items", 0)) + ds.size()
	Art.flat = false
	for d in ds:
		if d.k == "p": Art.piece(self, d.nm, d.p, d.sc, d.mod); continue      # the commonest kinds first: a decorated farm has hundreds
		if d.k == "f": d.f.call(); continue
		if d.k in SIDE_KINDS and side_hidden(float(d.y)): continue
		match d.k:
			"tree":
				if not tree_blocked("", d.p, 1.0): draw_tree(d.p)
			"ftree":
				if tree_blocked(d.nm, d.p, d.sc): continue
				var warm: bool = hot_ground(d.p); var was: String = Art.sea
				if warm: Art.sea = ""                 # snow doesn't lie in the ravine
				Art.piece(self, d.nm, d.p, d.sc, d.mod)
				Art.sea = was
			"board":
				Art.piece(self, "a13_board", BOARD + Vector2(0, 30), 2.2)
				# the label rides above the board: below it, whoever was reading the board stood on it
				Art.otext(self, f, BOARD + Vector2(0, -42), "Help Wanted", 14, Color(1, 1, 1, 0.92))
			"vxtrough": vx_draw_trough()
			"vx": vx_draw_ds(d, f, float(Time.get_ticks_msec()))
			"lx": lx_draw_ds(d, f)
			"circle": draw_circle_site(d.i, f)
			"cpil": draw_circle_pillar(d.i, d.pk)
			"fount": draw_fountain(d.p)
			"bld":
				var bp: Vector2 = d.get("at", d.b.at)
				var was2: String = Art.sea
				if hot_ground(bp): Art.sea = ""
				Art.piece(self, d.b.p, bp, d.b.s)
				Art.sea = was2
				if d.b.p == "cl_smith": draw_smith_smoke(bp, d.b.s)
				if d.b.n != "": draw_fade_label(f, bp + Vector2(-100, 8), d.b.n, label_fade(bp, 110.0, 210.0))
			"wild": draw_wild(d.m, f)
			"player":
				if mounted >= 0: continue
				var tms := float(Time.get_ticks_msec())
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
				if Save.calm() or w_hurt_fx > 0.30 or w_down > 0.0 or not (w_inv > 0.0 and int(w_inv * 14.0) % 2 == 0): draw_me(P.pos + Vector2(0, 8), tms)
				if w_block:
					var sa: float = P.face.angle()
					draw_arc(P.pos + Vector2(0, -8), 30, sa - 0.9, sa + 0.9, 12, Color("9fd8ff") if w_parry > 0.0 else Art.UI_BRASS, 6.0)
				if w_roll > 0.0: draw_arc(P.pos + Vector2(0, -8), 22, 0, TAU, 16, Color(0.6, 0.85, 1.0, 0.6), 3.0)
				if w_wind > 0.0: Art.blow(self, "hammer", P.pos, P.face.angle(), 0.0, 1.0, 1.1, 1.0 - w_wind / float(G.ARMS.hammer.wind))
				if w_sw > 0.0: Art.blow(self, w_kind, P.pos, w_swa, clampf(1.0 - w_sw / 0.25, 0.0, 1.0), -1.0 if w_combo == 2 else 1.0, 1.45 if w_combo == 3 else 1.1)
				if w_sw > 0.0 and w_kind == "spear":
					var lk: float = w_sw / 0.25
					draw_line(P.pos + Vector2(0, -8) + Vector2.from_angle(w_swa) * 40.0, P.pos + Vector2(0, -8) + Vector2.from_angle(w_swa) * float(G.ARMS.spear.reach), Color(1, 1, 0.9, 0.5 * lk), 6.0 * lk)
				elif w_sw > 0.0 and w_kind == "hammer":
					draw_arc(P.pos + Vector2(0, -8), 74.0, w_swa - 1.92, w_swa - 1.92 + 3.84 * minf(1.0, (1.0 - w_sw / 0.25) * 1.8), 22, Color(1.0, 0.85, 0.56, w_sw / 0.25), 9.0)
				elif w_sw > 0.0:
					# the swing's arc sweeps across in the swing's direction (alternating on 1 and 2), the finisher wider and gold
					var ang: float = w_swa
					var fin3: bool = w_combo == 3
					var sk: float = clampf(1.0 - w_sw / 0.25, 0.0, 1.0)
					var half: float = 1.45 if fin3 else 1.1
					var dirn: float = -1.0 if w_combo == 2 else 1.0
					var a0: float = ang - half * dirn
					var a1: float = a0 + dirn * half * 2.0 * minf(1.0, sk * 1.8)
					var ac := Color("ffe08a") if fin3 else Color(1, 1, 1)
					ac.a = clampf(w_sw / 0.25, 0.0, 1.0)
					draw_arc(P.pos + Vector2(0, -8), 62.0 if fin3 else 52.0, minf(a0, a1), maxf(a0, a1), 18, ac, 7.0 if fin3 else 5.0)
					draw_arc(P.pos + Vector2(0, -8), 48.0 if fin3 else 40.0, minf(a0, a1), maxf(a0, a1), 18, Color(ac.r, ac.g, ac.b, ac.a * 0.35), 3.0)
				if w_flurry > 0.0: draw_arc(P.pos + Vector2(0, -8), 26, 0, TAU, 20, Color(0.62, 0.85, 1.0, 0.7), 2.0)
				# holding Interact with an iron-or-better tool winds up a charged swing: a ring fills round your feet
				if charge_tool != "" and charge_time > 0.1 and tool_tier(charge_tool) >= 2 and mode == "play":
					var ck: float = clampf(charge_time / 0.5, 0.0, 1.0)
					var ccol: Color = Art.TIER_COL[tool_tier(charge_tool)]
					draw_arc(P.pos + Vector2(0, 6), 30, -PI / 2.0, -PI / 2.0 + TAU * ck, 28, Color(0, 0, 0, 0.5), 7.0)
					draw_arc(P.pos + Vector2(0, 6), 30, -PI / 2.0, -PI / 2.0 + TAU * ck, 28, ccol if ck < 1.0 else Color(1, 1, 0.85), 4.0)
					if ck >= 1.0: Art.otext(self, f, P.pos + Vector2(0, -64), "Charged!", 15, Color(1, 0.95, 0.7))
			"dani":
				draw_circle(dani.pos + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				Art.person(self, "npc_dani", dani.pos + Vector2(0, 8), dani.face, dani.moving, float(Time.get_ticks_msec()))
				draw_fade_label(f, dani.pos + Vector2(-60, -66), "Dani", label_fade(dani.pos, 70.0, 150.0), 120.0, 12)
			"pet":
				var pp0: Dictionary = G.pets()[G.pet_active()]
				draw_circle(pet_pos + Vector2(0, 2), 9, Color(0, 0, 0, 0.2))
				Art.animal(self, String(pp0.sh), pet_pos + Vector2(0, 6), pet_face, pet_moving, float(Time.get_ticks_msec()), 1.5)
				Art.ds(self, f, pet_pos + Vector2(-40, -34), String(pp0.name), HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 1, 1, 0.8))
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
				if ah.ready: draw_circle(an.pos + Vector2(0, -44), 7, Color("ffe08a")); Art.ds(self, f, an.pos + Vector2(-5, -39), "!", HORIZONTAL_ALIGNMENT_LEFT, 12, 13, Color("5a3a08"))
				elif not ah.fed: Art.ds(self, f, an.pos + Vector2(-20, -38), "hungry", HORIZONTAL_ALIGNMENT_CENTER, 40, 11, Color(1, 0.8, 0.6, 0.9))
			"npc":
				var n: Dictionary = G.NPCS[d.id]
				var np: Vector2 = npc_pos(d.id)
				draw_circle(np + Vector2(0, 2), 12, Color(0, 0, 0, 0.22))
				if npc_activity(String(d.id)) == "fish" and Art.has_row(G.npc_sheet(String(d.id)), 10) and not npcs[d.id].moving: var tf: float = float(Time.get_ticks_msec()); Art.hero_act(self, G.npc_sheet(String(d.id)), np + Vector2(0, 8), npcs[d.id].face, 10, int(tf / 260.0) % 4)      # holding the rod
				else: Art.person(self, G.npc_sheet(String(d.id)), np + Vector2(0, 8), npcs[d.id].face if npcs.has(d.id) else Vector2.DOWN, npcs[d.id].moving if npcs.has(d.id) else false, float(Time.get_ticks_msec()))
				# one name at a time in a crowd: whoever you're nearest
				if not npc_bub.has(d.id) and d.id == npc_nearest(): draw_fade_label(f, np + Vector2(-80, -66), n.n, label_fade(np, 80.0, 150.0), 160.0, 14)
				draw_npc_cue(d.id, np, f)
			"npc_at":
				# a villager standing somewhere their schedule doesn't put them (minding the market stall)
				var nap: Vector2 = d.p
				Art.person(self, G.npc_sheet(String(d.id)), nap + Vector2(0, 8), (P.pos - nap).normalized() if P.pos.distance_to(nap) < 160.0 else Vector2.DOWN, false, float(Time.get_ticks_msec()))
				draw_fade_label(f, nap + Vector2(-60, -66), G.NPCS[d.id].n, label_fade(nap, 70.0, 150.0), 120.0, 12)
	_pm("ds draw (trees, buildings, people)")
	flush_tags(f)
	# particles and pickup labels sit over the y-sorted world, so a chip of wood is never hidden behind the hero
	draw_fx()
	draw_gets(f)
	# target ring
	if not target.is_empty() and mode == "play":
		if target.id == "plot":
			# the square says what will happen: amber till, blue water, green harvest or plant, red when the
			# tool in your hand can't do it (with a cross, and the label names the tool it needs)
			var pr := Rect2(target.pos - Vector2(PS, PS) * 0.5, Vector2(PS, PS))
			var pk2 := plot_kind(target.cell)
			var pc2: Color = {"till": Color(1.0, 0.82, 0.45), "water": Color(0.5, 0.8, 1.0), "harvest": Color(0.6, 1.0, 0.5), "plant": Color(0.75, 1.0, 0.6)}.get(pk2, Color(1, 1, 0.75))
			var pulse2: float = 0.75 + 0.25 * sin(float(Time.get_ticks_msec()) / 160.0)
			if String(target.get("need", "")) != "":
				pc2 = Color(1.0, 0.4, 0.35)
				draw_line(pr.position + Vector2(9, 9), pr.end - Vector2(9, 9), Color(pc2, 0.8), 3.0)
				draw_line(Vector2(pr.end.x - 9, pr.position.y + 9), Vector2(pr.position.x + 9, pr.end.y - 9), Color(pc2, 0.8), 3.0)
			draw_rect(pr.grow(1), Color(0, 0, 0, 0.45), false, 5.0)
			draw_rect(pr, Color(pc2, 0.95 * pulse2), false, 3.0)
			for cx in [pr.position, Vector2(pr.end.x - 8, pr.position.y), Vector2(pr.position.x, pr.end.y - 8), pr.end - Vector2(8, 8)]:
				draw_rect(Rect2(cx, Vector2(8, 8)), Color(pc2, 0.95))
		else:
			draw_arc(target.pos, 40, 0, TAU, 24, Color(1, 0.9, 0.5, 0.8), 3.0)
	# puzzle pillars
	if not puzzle.is_empty():
		for k in int(puzzle.n):      # how many you've got right
			var qr := Rect2(puzzle.c + Vector2(float(k) * 20.0 - float(puzzle.n) * 10.0 + 4.0, 52), Vector2(12, 12))
			draw_rect(qr.grow(2), Color(0.07, 0.05, 0.09)); draw_rect(qr, EL_COL[puzzle.i % 4] if k < int(puzzle.ok) else Color("4a4252"))
	# night
	var t: float = G.s.time
	var a := 0.0
	if t < 6.0: a = 0.55
	elif t < 7.0: a = lerpf(0.55, 0.0, t - 6.0)
	elif t >= 18.0 and t < 21.0: a = lerpf(0.0, 0.5, (t - 18.0) / 3.0)
	elif t >= 21.0: a = lerpf(0.5, 0.6, minf(1.0, (t - 21.0) / 3.0))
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
	if vis.position.y > 330.0: return
	var x0: float = floorf(maxf(0.0, vis.position.x - 60.0) / 8.0) * 8.0
	var x1: float = minf(W, vis.end.x + 60.0)
	# sky: deep blue at the top fading to a warm haze at the horizon
	for i in 20:
		cv.draw_rect(Rect2(x0, i * 15, x1 - x0, 16), Color("6f9bc4").lerp(Color("eaf0ee"), pow(float(i) / 19.0, 1.4)))
	# cloud banks: soft, layered and very slow. The old ones were five hard white circles with a bar
	# under them, sliding past fast enough to pull the eye off the mountain.
	# (they hold still now the range is drawn once into the ground chunks: at under a pixel a second
	# nobody saw them move, and a drifting cloud would tear along every chunk edge)
	var tt: float = 0.0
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
			cv.draw_circle(Vector2(lx, cyp + (1.0 - sin(lk * PI)) * 7.0), lr, Color(1, 1, 1, ca))
			cv.draw_circle(Vector2(lx, cyp - lr * 0.22), lr * 0.72, Color(1, 1, 1, ca * 0.9))
		cv.draw_rect(Rect2(cxp - 96.0 * csc, cyp + 10.0 * csc, 192.0 * csc, 7.0 * csc), Color(0.86, 0.90, 0.95, ca * 0.8))
	var cols := [Color("b4c6d8"), Color("93a9c2"), Color("6f849e")]
	var shade := [Color("c9d6e4"), Color("a5b9cf"), Color("5f7490")]
	var bases := [250.0, 270.0, 290.0]
	var amps := [235.0, 175.0, 120.0]
	for L in 3:
		var ridge := PackedVector2Array()
		var xs: float = x0
		while xs <= x1 + 8.0:
			ridge.append(Vector2(xs, _ridge(xs, L, bases[L], amps[L]))); xs += 8.0
		var poly := PackedVector2Array(); poly.append(Vector2(x0, 320))
		poly.append_array(ridge); poly.append(Vector2(xs, 320))
		cv.draw_colored_polygon(poly, cols[L])
		# snow caps hug the high ridge: a jagged skirt under every point above the snow line
		if L < 2:
			var snow_y: float = bases[L] - amps[L] * 0.5
			for k in range(0, ridge.size() - 1):
				var a2: Vector2 = ridge[k]; var b2: Vector2 = ridge[k + 1]
				if a2.y > snow_y and b2.y > snow_y: continue
				var da: float = clampf((snow_y - a2.y) * 0.55, 3.0, 40.0) * (0.6 + 0.8 * hash_f(k + int(x0 / 8.0), 70 + L))
				var db: float = clampf((snow_y - b2.y) * 0.55, 3.0, 40.0) * (0.6 + 0.8 * hash_f(k + 1 + int(x0 / 8.0), 70 + L))
				cv.draw_colored_polygon(PackedVector2Array([a2, b2, b2 + Vector2(0, db), a2 + Vector2(0, da)]), Color(0.96, 0.98, 1.0, 0.95))
		for k in range(0, ridge.size() - 1): cv.draw_line(ridge[k], ridge[k + 1], cols[L].lightened(0.16), 2.0)
		# haze pooling between layers
		for hi in 8:
			cv.draw_rect(Rect2(x0, bases[L] - 34.0 + float(hi) * 4.0, x1 - x0 + 8.0, 5), Color(0.9, 0.94, 0.95, 0.03 + 0.012 * float(hi)))
	# forested foothills: a rolling dark-green ridge with pines, sinking into the grass without a hard line
	var hill := PackedVector2Array(); hill.append(Vector2(x0, 320))
	var hs: float = x0
	var hr: Array = []
	while hs <= x1 + 8.0:
		var hy: float = _ridge(hs, 3, 292.0, 48.0)
		hill.append(Vector2(hs, hy)); hr.append(Vector2(hs, hy)); hs += 8.0
	hill.append(Vector2(hs, 320))
	var wh: bool = G.season() == 3
	cv.draw_colored_polygon(hill, Color("a9bccb") if wh else Color("3d5c40"))
	for k in range(0, hr.size() - 1): cv.draw_line(hr[k], hr[k + 1], Color("e4edf4") if wh else Color("5d8a55"), 2.0)
	for k in range(0, hr.size(), 2):
		var hp: Vector2 = hr[k]
		var ph: float = 9.0 + 9.0 * hash_f(k + int(x0 / 8.0), 90)
		var gcol: Color = Color("2f4d36") if k % 4 == 0 else Color("3a5f40")
		cv.draw_colored_polygon(PackedVector2Array([hp + Vector2(-5, 8), hp + Vector2(0, -ph), hp + Vector2(5, 8)]), gcol)
	# fade the foot of the hills into the lawn over a long band so there is no seam to spot
	var lawn: Color = [Color(0.33, 0.50, 0.09), Color(0.33, 0.50, 0.09), Color(0.52, 0.46, 0.12), Color(0.87, 0.91, 0.93)][G.season()]
	for gi in 56:
		var ga: float = float(gi) / 55.0
		cv.draw_rect(Rect2(x0, 264.0 + float(gi), x1 - x0 + 8.0, 1.0), Color(lawn, ga * ga))
	# a haze where the far ridges sit behind the near ones
	for hz in 10:
		cv.draw_rect(Rect2(x0, 236.0 + float(hz) * 3.0, x1 - x0 + 8.0, 3.0), Color(0.80, 0.86, 0.88, 0.07 * (1.0 - float(hz) / 10.0)))

# dense forest: the wall between the two areas and the world's edge. Trees stand on rows and never overhang the open ground.
func draw_forest(r: Rect2, vis: Rect2, hedge_top: bool, hedge_bot: bool, ds: Array) -> void:
	if not chunk_pass:
		# the ground chunks learn which forest floors this side of the wall shows
		var ar: String = area_of(P.pos)
		var fk := "%s|%s|%s" % [r, hedge_top, hedge_bot]
		if not forest_regs.has(ar): forest_regs[ar] = {}
		if not forest_regs[ar].has(fk):
			forest_regs[ar][fk] = [r, hedge_top, hedge_bot]
			chunk_dirty_at(r)
	var cr: Rect2 = r.intersection(vis.grow(40))
	if cr.size.x <= 0.0 or cr.size.y <= 0.0: return
	var lane: bool = (is_equal_approx(r.position.y, BAND_Y0) or is_equal_approx(r.end.y, BAND_Y1)) and r.position.x < GATE_X and r.end.x > GATE_X
	var lane_y0: float = (r.position.y if is_equal_approx(r.position.y, BAND_Y0) else BAND_Y0 - 120.0)
	var lane_y1: float = (r.position.y + 240.0 if is_equal_approx(r.position.y, BAND_Y0) else r.end.y)
	if gs(): draw_forest_floor(r, cr, hedge_top, hedge_bot, lane, lane_y0, lane_y1)
	if chunk_pass: return
	draw_forest_trees(r, cr, hedge_top, lane, lane_y0, lane_y1, ds)

const SHADE_RIM := [Vector2(32, 0), Vector2(-32, 0), Vector2(0, 32), Vector2(0, -32), Vector2(64, 0), Vector2(-64, 0), Vector2(0, 64), Vector2(0, -64), Vector2(96, 0), Vector2(-96, 0), Vector2(0, 96), Vector2(0, -96), Vector2(48, 48), Vector2(-48, 48), Vector2(48, -48), Vector2(-48, -48)]
func draw_forest_floor(r: Rect2, cr: Rect2, hedge_top: bool, hedge_bot: bool, lane: bool, lane_y0: float, lane_y1: float) -> void:
	# forest floor: shaded grass and undergrowth under the trees (no flat dark fill showing through the gaps)
	for fty in range(int(floor(cr.position.y / 32.0)), int(ceil(cr.end.y / 32.0))):
		for ftx in range(int(floor(cr.position.x / 32.0)), int(ceil(cr.end.x / 32.0))):
			var fh: float = hash_f(ftx + 51, fty + 17)
			var fat := Vector2(float(ftx) * 32.0, float(fty) * 32.0)
			if fat.y < 300.0 or forest_floor_hole(fat + Vector2(16, 16)): continue
			var fe: float = minf(fat.y + 16.0 - r.position.y, r.end.y - fat.y - 16.0)
			# it darkens in from every side that meets open ground, not only top and bottom
			if r.position.x > 8.0: fe = minf(fe, fat.x + 16.0 - r.position.x)
			if r.end.x < W - 8.0: fe = minf(fe, r.end.x - fat.x - 16.0)
			var fk: float = clampf((fe - 40.0) / 80.0, 0.0, 1.0)
			# and from any clearing cut into it, or the shade stops dead in a square corner
			if fk > 0.0:
				for q in SHADE_RIM: if forest_floor_hole(fat + Vector2(16, 16) + Vector2(q)): fk = minf(fk, Vector2(q).length() / 130.0 - 0.2)
				fk = maxf(fk, 0.0)
			_tile_tint("gr0" if fh < 0.6 else "gr%d" % (1 + int(fh * 10.0) % 4), fat, turf_tint(ftx, fty) * Color.WHITE.lerp(Color(0.6, 0.74, 0.58), fk))
			if G.season() == 3: cv.draw_rect(Rect2(fat, Vector2(32, 32)), Color(0.93, 0.96, 1.0).lerp(Color(0.78, 0.85, 0.94), fk) * Color(1, 1, 1, 0.82 + vnoise(float(ftx) / 6.0 + 5.0, float(fty) / 6.0 + 9.0) * 0.12))
			if fh > 0.78: Art.piece(cv, "cl_tuft" if fh > 0.9 else "cl_tuftg", fat + Vector2(16, 28), 0.8, Color(0.7, 0.85, 0.7))
			elif fh < 0.035: Art.piece(cv, "a11_fern" if fh < 0.02 else "a11_fern2", fat + Vector2(16, 30), 0.9, Color(0.7, 0.82, 0.7))
			elif fh > 0.765 and fh < 0.775: Art.piece(cv, "cm_mush%d" % (int(fh * 9973.0) % 8), fat + Vector2(16, 28), 1.0, Color(0.85, 0.85, 0.85))
	# the gate road cuts through the band of forest between farm and village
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
				var fl := Color(0.86 * lt, 0.95 * lt, 0.84 * lt) * (SEASON_TURF[2] if G.season() == 2 else Color.WHITE)
				_tile_tint("gr0" if hv < 0.6 else "gr%d" % (1 + int(hv * 10.0) % 4), at, fl)
				if G.season() == 3: cv.draw_rect(Rect2(at, Vector2(32, 32)), Color(0.93 * lt, 0.96 * lt, 1.0 * lt, 0.88))
				if is_dirt(cell):
					_tile_tint("sd%d" % (int(hv * 10.0) % 4), at, Color(1.02 * lt, 0.84 * lt, 0.72 * lt))
					dirt_edges(cell, at, hv, fl)
				elif hv > 0.72:
					Art.piece(cv, "cl_tuft" if hv > 0.86 else "cl_tuftg", at + Vector2(16, 26), 0.8)
		# soft, leafy edges: bushes along both sides break up the line of the clearing
		for ty2 in range(int(floor(ly0 / 24.0)), int(ceil(ly1 / 24.0))):
			var yy: float = float(ty2) * 24.0
			var hw2: float = lane_halfw(yy)
			for sx in [-1.0, 1.0]:
				var hb: float = hash_f(ty2 + 31, int(sx) + 7)
				if yy > BAND_Y0 + 20.0 and yy < BAND_Y1 - 30.0: Art.piece(cv, "cl_tuft", Vector2(GATE_X + sx * (hw2 - 4.0 + hb * 10.0), yy + 20.0), 1.1 + hb * 0.5, Color(0.85, 1.0, 0.85))
	if hedge_top: draw_stone_wall(r.position.y + 34.0, cr.position.x - 64.0, cr.end.x + 64.0, r.position.y < H - 200.0)
	if hedge_bot: draw_stone_wall(r.end.y - 6.0, cr.position.x - 64.0, cr.end.x + 64.0, true)

# the trees of one forest never move, so each forest's are worked out once (bucketed by 512px square)
# and each frame only the squares on screen are queued
var view_o := Vector2.ZERO      # the top-left of the screen in the world, this frame
var _ftree_cache := {}
func draw_forest_trees(r: Rect2, cr: Rect2, hedge_top: bool, lane: bool, lane_y0: float, lane_y1: float, ds: Array) -> void:
	var ck := "%s|%s|%s|%s|%s" % [r, hedge_top, lane, lane_y0, lane_y1]
	var bk = _ftree_cache.get(ck)
	if bk == null:
		var all: Array = []
		forest_trees_in(r, r, hedge_top, lane, lane_y0, lane_y1, all)
		bk = {}
		for d in all:
			var key := Vector2i(int(floor(d.p.x / CHUNK)), int(floor(d.p.y / CHUNK)))
			if not bk.has(key): bk[key] = []
			bk[key].append(d)
		_ftree_cache[ck] = bk
	# a tree stands on its foot and rises up to ~170px: queue only those whose sprite can reach the screen
	var gr: Rect2 = cr.grow(60).intersection(Rect2(view_o.x - 72.0, view_o.y - 8.0, 1424.0, 900.0))
	if gr.size.x <= 0.0 or gr.size.y <= 0.0: return
	var sp := Rect2i(int(floor(gr.position.x / CHUNK)), int(floor(gr.position.y / CHUNK)), 0, 0)
	sp.end = Vector2i(int(floor(gr.end.x / CHUNK)) + 1, int(floor(gr.end.y / CHUNK)) + 1)
	for cy in range(sp.position.y, sp.end.y):
		for cx in range(sp.position.x, sp.end.x):
			var lst = bk.get(Vector2i(cx, cy))
			if lst == null: continue
			for d in lst:
				if gr.has_point(d.p): ds.append(d)

func forest_trees_in(r: Rect2, cr: Rect2, hedge_top: bool, lane: bool, lane_y0: float, lane_y1: float, ds: Array) -> void:
	var y0 := int(floor(cr.position.y / 40.0))
	var y1 := int(ceil(cr.end.y / 40.0))
	var x0 := int(floor((cr.position.x - 40.0) / 48.0))
	var x1 := int(ceil((cr.end.x + 40.0) / 48.0))
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			var h: float = hash_f(gx + 400, gy + 900)
			var p := Vector2(float(gx) * 48.0 + float(gy % 2) * 24.0 + h * 16.0, float(gy) * 40.0 + hash_f(gy + 5, gx) * 10.0)
			if not r.has_point(p) or not cr.grow(60).has_point(p): continue
			if forest_hole(p): continue
			if hedge_top and p.y < r.position.y + 100.0: continue
			if lane and p.y > lane_y0 + 30.0 and p.y < lane_y1 + 20.0 and absf(p.x - GATE_X) < lane_halfw(p.y) - 18.0: continue
			var shade: float = 0.48 + 0.34 * vnoise(float(gx) / 4.0 + 13.0, float(gy) / 4.0 + 7.0) + 0.06 * (h - 0.5)
			var mod := Color(shade, shade + 0.12, shade + 0.04)
			if h > 0.955:
				ds.append({"y": p.y, "k": "ftree", "nm": "a11_birch" if h > 0.98 else "a11_oak", "p": p, "sc": 0.8 + h * 0.15, "mod": mod}); continue
			# queued into the shared y-sort list, not drawn here directly, so these forest trees
			# correctly occlude (or are occluded by) buildings, shrines and signs near the treeline
			# instead of always painting behind them, whatever their actual depth (see "ftree" below)
			if h > 0.7: ds.append({"y": p.y, "k": "ftree", "nm": ["cl_oak1", "cl_oak3", "cl_oak4", "cl_oak2"][int(h * 977.0) % 4], "p": p, "sc": 0.62 + h * 0.2, "mod": mod})
			else: ds.append({"y": p.y, "k": "ftree", "nm": ["cl_pineS", "cl_pineT", "cl_pineU", "cl_pineM"][int(h * 977.0) % 4], "p": p, "sc": 0.75 + h * 0.3, "mod": mod})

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
			Art.piece_tl(cv, "sw_h", Vector2(x, base_y - 24.0), Vector2(64, 24))
			var hb: float = hash_f(int(x / 64.0), int(base_y))
			if hb < 0.45: Art.piece(cv, "cl_tuft" if hb < 0.3 else "cl_tuftg", Vector2(x + 20.0 + hb * 40.0, base_y + 10.0), 0.9)
		x += 64.0
	if gap and GATE_X > x0 and GATE_X < x1:
		# square the wall off either side of the road
		cv.draw_rect(Rect2(GATE_X - GATE_HALF, base_y - 24.0, GATE_HALF * 2.0, 24.0), Color(0, 0, 0, 0))

func draw_stone_wall_gap(base_y: float, x0: float, x1: float, gx: float, gh: float) -> void:
	var x: float = floorf(x0 / 64.0) * 64.0
	while x < x1:
		if not (x + 64.0 > gx - gh and x < gx + gh):
			Art.piece_tl(cv, "sw_h", Vector2(x, base_y - 24.0), Vector2(64, 24))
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

# the top of the Cinder Stair: the town's gate, from the other side
func cinder_top(vis: Rect2, ds: Array) -> void:
	if vis.position.y > 3700.0: return
	for x in range(int(CMAP.position.x), int(CMAP.end.x), 64):
		if x + 64 > GATE.x - 72.0 and x < GATE.x + 72.0: continue
		for r in 2: Art.piece_tl(cv, "sw_h", Vector2(x, 3584.0 + 22.0 * float(r)), Vector2(64, 24), Color(0.62, 0.56, 0.62))
	for sx in [-1.0, 1.0]: ds.append({"y": 3634.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(GATE.x + sx * 76.0, 3634.0), "sc": 2.0, "mod": Color(0.72, 0.66, 0.70)})

func draw_area_edges(vis: Rect2, f: Font, ds: Array) -> void:
	# the farm and the village each see only their own side of the forest wall
	if area_of(P.pos) == "farm":
		draw_forest(Rect2(0, BAND_Y0, W, 520), vis, true, false, ds)
		draw_gateway(BAND_Y0 + 34.0, true, ds)
		draw_forest(Rect2(FARM_X1, 300, W - FARM_X1, BAND_Y0 - 300.0), vis, false, false, ds)
		draw_temple_wall(vis, f, false, ds)
		queue_tag(Rect2(FARM_GATE.x + 60.0, BAND_Y0 - 64.0, 190, 22), Vector2(FARM_GATE.x + 60.0, BAND_Y0 - 48.0), "Lanternrest village")
	elif area_of(P.pos) == "temple":
		draw_temple_wall(vis, f, true, ds); return
	elif area_of(P.pos) == "cinder":
		cinder_top(vis, ds); return
	elif area_of(P.pos) == "vale": return
	else:
		draw_forest(Rect2(0, BAND_Y0 - 590.0, W, BAND_Y1 - BAND_Y0 + 590.0), vis, false, true, ds)
		draw_gateway(BAND_Y1 - 6.0, false, ds)
		# town south gate: stone wall stubs, pillars and lamps either side of the Cinder Stair road
		for sx in [-1.0, 1.0]:
			ds.append({"y": 3618.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(1280.0 + sx * 76.0, 3618.0), "sc": 2.0, "mod": Color.WHITE})
			var dusk2: bool = float(G.s.time) >= 18.0 or float(G.s.time) < 6.5
			ds.append({"y": 3626.0, "k": "ftree", "nm": "tf_lamp" if dusk2 else "tf_lampo", "p": Vector2(1280.0 + sx * 106.0, 3626.0), "sc": 2.0, "mod": Color.WHITE})
		ds.append({"y": 3580.0, "k": "ftree", "nm": "tf_sign1", "p": Vector2(1420.0, 3580.0), "sc": 2.0, "mod": Color.WHITE})
		queue_tag(Rect2(1300, 3470, 200, 24), Vector2(1300, 3487), "Lower Town", 200)
		# and Lower Town's own gate, at the head of the Cinder Stair
		for sx in [-1.0, 1.0]:
			ds.append({"y": LOW_Y1 + 42.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(1280.0 + sx * 76.0, LOW_Y1 + 42.0), "sc": 2.0, "mod": Color.WHITE})
			ds.append({"y": LOW_Y1 + 2.0, "k": "ftree", "nm": "tf_statue", "p": Vector2(1280.0 + sx * 130.0, LOW_Y1 + 2.0), "sc": 2.0, "mod": Color.WHITE})
			ds.append({"y": 3618.0, "k": "ftree", "nm": "sw_pil", "p": Vector2(2900.0 + sx * 74.0, 3618.0), "sc": 2.0, "mod": Color.WHITE})
		queue_tag(Rect2(1180, 4230, 200, 24), Vector2(1180, 4247), "Cinder Gate", 200)
		queue_tag(Rect2(VIL_GATE.x + 60.0, BAND_Y1 + 18.0, 190, 22), Vector2(VIL_GATE.x + 60.0, BAND_Y1 + 34.0), "Hearthfield farm")
	# the world's edges: forest left, right and south
	draw_forest(Rect2(0, 300, 60, H - 300.0), vis, false, false, ds)
	draw_forest(Rect2(W - 60.0, 300, 60, BAND_Y0 - 300.0), vis, false, false, ds)
	if area_of(P.pos) == "village": lx_village_edges(vis, ds)
	else: draw_forest(Rect2(VIL_W - 60.0, BAND_Y0 + 520.0, W - VIL_W + 60.0, H - BAND_Y0 - 520.0), vis, false, false, ds)      # (the farm's own hedge and wall run the whole way along)
	draw_forest(Rect2(0, LOW_Y1 + 96.0, 3150, H - LOW_Y1 - 96.0), vis, false, false, ds)
	draw_forest(Rect2(3150, CINDER_Y0, W - 3150.0, H - CINDER_Y0), vis, false, false, ds)
	if vis.end.y > 3480.0:
		# the old town wall, with the high street and Garden Lane through it, and Lower Town's
		draw_stone_wall_gap(3600.0, vis.position.x - 64.0, minf(vis.end.x + 64.0, 2400.0), 1280.0, 72.0)
		draw_stone_wall_gap(3600.0, maxf(vis.position.x - 64.0, 2400.0), minf(vis.end.x + 64.0, 3352.0), 2900.0, 68.0)
		draw_stone_wall_gap(LOW_Y1 + 28.0, vis.position.x - 64.0, minf(vis.end.x + 64.0, 3170.0), 1280.0, 72.0)
		lx_harbour(vis, ds)

# the turf's colour here. Two octaves: broad meadow patches, and a finer wear pattern over the top
func turf_tint(tx: int, ty: int) -> Color:
	var n1: float = vnoise(float(tx) / 9.0, float(ty) / 9.0)
	var n2: float = vnoise(float(tx) / 3.0 + 31.0, float(ty) / 3.0 + 17.0)
	var base: Color = GRASS_LO.lerp(GRASS_HI, n1 * 0.72 + n2 * 0.28)
	var st: Color = SEASON_TURF[G.season()]
	return Color(base.r * st.r, base.g * st.g, base.b * st.b)

# the foot of the Mountain Pass (v2.1): the pass's own rock and steps climbing out of the farm, with the top of the falls
# past them (tools/bake_foothill.py bakes it, a picture a season). It used to be a mine tunnel, and the mine isn't here
const FOOT_AT := Vector2(880, 0)
const FOOT_FALL := Vector2(1130, 70)          # the lip of the falls; they drop 66 to the pool
const FOOT_PINES := [[-318, 196, 0.62], [-274, 178, 0.5], [-222, 170, 0.56], [-96, 170, 0.46], [186, 172, 0.5], [222, 176, 0.6], [272, 196, 0.5], [330, 214, 0.62],
	[-352, 306, 1.0], [-300, 311, 0.82], [-206, 308, 0.9], [196, 309, 0.84], [232, 311, 1.0], [306, 306, 0.9], [352, 310, 0.78]]
const FOOT_LAMPS := [Vector2(1194, 311), Vector2(1366, 311)]

func draw_foothill(vis: Rect2) -> void:
	if not Rect2(FOOT_AT.x - 60.0, 0, 920, 350).intersects(vis): return
	var se: int = G.season()
	var tx: Texture2D = Art.tex("foothill%s.png" % ["", "", "_a", "_w"][se])
	if tx == null: return
	for i in 4:      # the lawn's own tiles start at 320, so the road needs one more row to reach the bottom step
		_tile_tint("sd%d" % i, Vector2(1216.0 + 32.0 * float(i), 288), Color(0.98, 0.8, 0.68))
		if i == 0 or i == 3: Art.piece_tl(cv, ("n" if se == 3 else "") + ("gL1" if i == 0 else "gR1"), Vector2(1216.0 + 32.0 * float(i), 288), Vector2(32, 32), Color.WHITE if se == 3 else turf_tint(38 + i, 9))
	cv.draw_texture(tx, FOOT_AT)
	for q in FOOT_PINES:
		var at := Vector2(MINE_DOOR.x + float(q[0]), float(q[1]))
		Art.piece(cv, "hr_pine%d" % (int(q[1]) % 2) if se == 3 else "a11_pine", at, float(q[2]), Color(0.90, 0.95, 1.0) if float(q[1]) < 300.0 else Color.WHITE)
	for q in [[-262, 314, 0.9], [276, 315, 0.8]]: Art.piece(cv, "hr_rock" if se == 3 else "cl_boulder", Vector2(MINE_DOOR.x + float(q[0]), float(q[1])), float(q[2]))
	Art.piece(cv, "a13_post", Vector2(1410, 300), 1.0)
	for q in FOOT_LAMPS: Art.piece(cv, "og_lamp", q, 0.9)

# what moves: the falls, and the lamps after dark
func draw_foothill_live() -> void:
	if cam.position.y > 720.0 or absf(cam.position.x - MINE_DOOR.x) > 1100.0: return
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	for i in 9:
		var k: float = fposmod(hash_f(i, 3) + t * 0.8, 1.0)
		draw_rect(Rect2(FOOT_FALL.x - 14.0 + floorf(hash_f(i, 7) * 13.0) * 2.0, floorf(FOOT_FALL.y + 2.0 + k * 54.0), 2, 8), Color(1, 1, 1, 0.55))
	for i in 4: draw_circle(FOOT_FALL + Vector2(-18.0 + 12.0 * float(i), 74.0 + sin(t * 3.0 + float(i) * 1.7) * 2.0), 5.0, Color(1, 1, 1, 0.30))

# the Lost Temple is drawn in world_temple.gd
func draw_temple_floor(_vis: Rect2) -> void: pass
func draw_temple_wall(_vis: Rect2, _f: Font, _inside: bool, _ds: Array) -> void: pass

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

const FOUNTAINS := [Vector2(700, 2860), Vector2(760, 4210)]   # v0.57: the middle of Hall Green; v3.1: and of Founders' Green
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
	Art.piece(self, "tf_canoe", c + Vector2(64, 74), 2.0)   # moored in the shallows, not beached on the grass
	Art.ds(self, f, c + Vector2(-100, -128), "Pond", HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(1, 1, 1, 0.8))

# ---- keep-clear (v0.54 placement audit): no tree trunk stands in the base of a building, prop, sign or stop ----
# Trees come from half a dozen generators (the random ring, the clearing fringes, the groves, the forest
# fill, the temple woods). Rather than teach each one every structure, every structure that is drawn
# registers its base here, and a tree whose trunk would sit in one is simply not drawn. Results are cached
# per tree position and the cache is dropped whenever a new structure turns up.
const TREE_PFX := ["cl_pine", "cl_oak", "a11_oak", "a11_birch", "a11_pine", "cl_apple", "cl_cherry", "cl_pear"]
# ground cover and soft edges never push a tree out: tufts, flowers, beds, hedges, ponds, boulder clusters
const KEEP_SKIP := ["cl_tuft", "bf_", "g_n_fibre", "g_d_", "cm_mush", "a11_fern", "tf_flower", "a11_flowers", "a13_reed", "a13_pad",
	"cl_hedge", "a12_bed", "cl_pool", "e2_rock", "pb0", "fs", "a11_boulder", "cl_log", "a11_log", "sw_pil"]
var keep_reg: Dictionary = {}    # structure foot -> Rect2 of its base
var keep_hide: Dictionary = {}   # tree foot -> true when its trunk would stand in a structure

func is_tree_piece(nm: String) -> bool:
	for px in TREE_PFX:
		if nm.begins_with(px): return true
	return false

func keep_skip(nm: String) -> bool:
	for px in KEEP_SKIP:
		if nm.begins_with(px): return true
	return false

func keep_base(nm: String, at: Vector2, sc: float) -> Rect2:
	var sz: Vector2 = Art.piece_size(nm) * sc
	var bh: float = maxf(16.0, sz.y * 0.35)
	return Rect2(at.x - sz.x * 0.42, at.y - bh, sz.x * 0.84, bh)

func keep_note(at: Vector2, r: Rect2) -> void:
	if keep_reg.has(at): return
	keep_reg[at] = r
	keep_hide.clear()

func keep_scan(ds: Array) -> void:
	for d in ds:
		match d.k:
			"ftree":
				var nm: String = d.nm
				if not is_tree_piece(nm) and not keep_skip(nm): keep_note(d.p, keep_base(nm, d.p, d.sc))
			"bld":
				var bp: Vector2 = d.get("at", d.b.at)
				var bn: String = d.b.p
				if not is_tree_piece(bn) and not keep_skip(bn): keep_note(bp, keep_base(bn, bp, d.b.s))
			"board": keep_note(BOARD + Vector2(0, 30), keep_base("a13_board", BOARD + Vector2(0, 30), 2.2))
	for k in G.CART_STOPS:
		var cp: Vector2 = G.CART_STOPS[k].pos
		keep_note(cp, Rect2(cp.x - 64, cp.y - 40, 130, 72))

# the trunk's footprint: the bottom-middle of the sprite (draw_tree's random trees are drawn 18px lower)
func tree_trunk(nm: String, p: Vector2, sc: float) -> Rect2:
	if nm == "": return Rect2(p.x - 14, p.y + 6, 28, 14)
	var sz: Vector2 = Art.piece_size(nm) * sc
	return Rect2(p.x - sz.x * 0.2, p.y - sz.y * 0.18, sz.x * 0.4, sz.y * 0.18)

func tree_blocked(nm: String, p: Vector2, sc: float) -> bool:
	if nm != "" and not is_tree_piece(nm): return false
	if keep_hide.has(p): return keep_hide[p]
	var tb: Rect2 = tree_trunk(nm, p, sc)
	var hit := false
	var ta: float = maxf(1.0, tb.get_area())
	for r in keep_reg.values():
		var rr: Rect2 = r
		if rr.intersects(tb) and rr.intersection(tb).get_area() >= ta * 0.25: hit = true; break
	keep_hide[p] = hit
	return hit

func draw_tree(p: Vector2) -> void:
	var h := hash_f(int(p.x), int(p.y))
	var nm: String = ["cl_oak1", "cl_oak2", "cl_oak3", "cl_oak4", "cl_pineS", "cl_pineT", "cl_pineU", "cl_apple", "cl_cherry", "cl_pear"][int(h * 977.0) % 10]
	draw_circle(p + Vector2(0, 14), 16, Color(0, 0, 0, 0.2))
	# each tree leans on its own phase, harder when the weather is up
	var gust: float = 1.0 + float(int(G.s.get("wx", 0)) == 2) * 2.6 + float(int(G.s.get("wx", 0)) == 1) * 0.9
	var sw: float = sin(float(Time.get_ticks_msec()) / 1100.0 + h * 6.3) * 1.5 * gust
	Art.piece(self, nm, p + Vector2(sw, 18), 1.0)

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

# the plots near the screen: an 800-plot farm is only gone through when you've moved, dug one up, or half a second's passed
var fld_near: Array = []
var fld_key := Vector3i(-1, -1, -1)
var fld_at := 0
func plots_near(vis: Rect2) -> Array:
	var k := Vector3i(int(vis.position.x / 64.0), int(vis.position.y / 64.0), G.s.plots.size())
	if k == fld_key and frames - fld_at < 30 and frames >= fld_at: return fld_near
	fld_key = k; fld_at = frames; fld_near.clear()
	var g: Rect2 = vis.grow(112.0)
	for q in G.s.plots: if g.has_point(PL + Vector2(pk_xy(q)) * PS): fld_near.append(q)
	return fld_near

func draw_field(f: Font) -> void:
	var vis := Rect2(cam.position - Vector2(700, 420), Vector2(1400, 840))
	# Track which plots are part of a drawn giant crop to avoid double-drawing
	var drawn_giant: Array = []
	for k in plots_near(vis):
		if not G.s.plots.has(k): continue
		var c := pk_xy(k)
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
	var tl: Vector2 = at - Vector2(392.0 * sc * 0.5, 300.0 * sc)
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

# each fire totem is y-sorted on its own base, so you walk behind the north ones and in front of the south ones
func draw_circle_pillar(i: int, k: int) -> void:
	var col: Color = EL_COL[i % 4]
	var done: bool = G.s.runes[i]
	var pp := pillar_pos(CIRCLES[i], k, pil_n(i))
	if not puzzle.is_empty() and puzzle.i == i:      # while it's being woken they sink into rune stones you step on (v3.6.1; they were flat grey discs)
		var lit: bool = puzzle.lit == k
		if lit: for q in 3: draw_circle(pp, 34.0 + 9.0 * float(q), Color(col, 0.20 - 0.05 * float(q)))
		Art.piece_tl(self, "pz_%s%d" % ["on" if lit else "off", i % 4], pp - Vector2(32, 28), Vector2(64, 64))
		if lit: for q in 4: draw_rect(Rect2(pp + Vector2(-22.0 + float(q) * 13.0, -34.0 - fposmod(float(Time.get_ticks_msec()) * 0.05 + float(q) * 17.0, 40.0)), Vector2(3, 6)), Color(col.lightened(0.5), 0.8))
		return
	draw_circle(pp + Vector2(0, 14), 13, Color(0, 0, 0, 0.22))
	Art.piece(self, "tf_ped%d" % [3, 1, 4, 0][i % 4], pp + Vector2(0, 16), 2.2, Color(col.lightened(0.55), 1.0) if done else Color(col.lightened(0.15), 1.0))
	draw_circle(pp + Vector2(0, -34), 7 if done else 4, Color(col, 0.9 if done else 0.45))

func hs(f: Font, o: Vector2, p: Vector2, t: String, sz: int, col: Color, al: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	Art.ds(self, f, o + p, t, al, w, sz, col)


# ---------------------------------------------------------------- HUD pieces
# storms: every 9 seconds a bolt flashes over the screen, then thunder rolls a moment later
var last_bolt := -1

func draw_lightning(o: Vector2, tm: float) -> void:
	var cyc: int = int(tm / 9.0)
	var ph: float = fposmod(tm, 9.0)
	if cyc != last_bolt and ph < 0.3: last_bolt = cyc; Sfx.play("boom", -8.0, 0.2)
	if ph >= 0.45: return
	var a: float = 1.0 - ph / 0.45
	draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.85, 0.9, 1.0, (0.45 if not Save.calm() else 0.10) * a))
	if ph < 0.3:
		var r := RandomNumberGenerator.new(); r.seed = cyc * 7919 + 3
		var p := Vector2(r.randf_range(200.0, 1080.0), 0.0)
		for i in 9:
			var q := p + Vector2(r.randf_range(-48.0, 48.0), 80.0)
			draw_line(o + p, o + q, Color(1, 1, 0.9, a), 3.0)
			p = q

# ---- the hotbar on screen (drawn by Art.hotbar, shared with the Descent)
func draw_quickbar(o: Vector2, f: Font) -> void:
	Art.hotbar(self, f, o, HOTBAR_Y, qb_flash_i, qb_flash_t)

func tool_tier(k: String) -> int:
	return G.tool_tier_of(k)

func hotbar_slot_at(p: Vector2) -> int:
	return Art.hotbar_slot_at(p, HOTBAR_Y)

func menu_pitch() -> float:
	return minf(52.0, floorf(500.0 / float(maxi(1, menu_rows()))))

# long menus (the pause menu has sixteen entries) split into two columns rather than squeezing
# every row down to a sliver; the stick or d-pad left and right moves between the columns
func menu_cols() -> int:
	return 2 if menu_items.size() > 10 else 1

func menu_rows() -> int:
	return (menu_items.size() + menu_cols() - 1) / menu_cols()

# ---- a menu of things (v3.6): a shop, a kitchen, a gift. Each row has its picture and its name on the left and its price and count on the
# right, instead of one line of words in the middle. A label is "name  price  (note)": two spaces end the name, a bracket starts the note
const MENU_WORDS := ["no", "done", "close", "back", "next", "prev", "talk", "leave"]
const MENU_PIC := {"bars": "g_m_ironbar", "stone10": "g_m_stone", "stone50": "g_m_stone", "ore": "th_ore", "forge": "th_whet", "plate": "th_plates", "pack_row": "th_pack", "feed": "th_feed", "mcart": "th_cart"}      # (tools/bake_icons.py)
func menu_icon(it: Dictionary) -> Array:
	if it.has("icon"): return it.icon
	var id: String = String(it.get("id", "")).trim_prefix("__oos_")
	if id.contains(":"): id = id.get_slice(":", id.get_slice_count(":") - 1)
	var ic: Array = ["", Color.WHITE]
	if id in ["hoe", "can", "sickle", "axe", "pick", "rod", "shovel", "net"]: ic = G.pack_icon("t:" + id)
	elif id in ["sword", "bow", "spear", "hammer"]: ic = G.pack_icon("w:" + id)
	elif id in ["sprinkler", "scarecrow", "crab_pot"] or G.FERTILIZERS.has(id): ic = G.pack_icon("s:" + id)
	elif MENU_PIC.has(id): ic = [MENU_PIC[id], Color.WHITE]
	elif G.DISHES.has(id): ic = G.item_icon("dish_" + id)
	elif id != "": ic = G.item_icon(id)
	return ic if Art.atlas.has(String(ic[0])) else ["", Color.WHITE]

func menu_is_list() -> bool:
	var n := 0
	for it in menu_items: if String(menu_icon(it)[0]) != "": n += 1
	return n >= 2 or (n == 1 and menu_items.size() <= 3)

# [name, price, note]
func menu_parts(l: String) -> Array:
	var note := ""; var b: int = l.rfind("(")
	if b > 0 and l.ends_with(")"): note = l.substr(b + 1, l.length() - b - 2); l = l.substr(0, b).strip_edges()
	var k: int = l.find("  "); var price := ""
	if k > 0: price = l.substr(k).strip_edges(); l = l.substr(0, k)
	return [l.substr(0, 1).to_upper() + l.substr(1), price, note.substr(0, 1).to_upper() + note.substr(1)]

func menu_row(f: Font, r: Rect2, i: int, sz: int) -> void:
	var p: Array = menu_parts(String(menu_items[i].label)); var on: bool = i == menu_sel; var ic: Array = menu_icon(menu_items[i]); var off: bool = String(menu_items[i].id).begins_with("__")
	var h: float = minf(30.0, r.size.y - 8.0); var y: float = r.position.y + r.size.y * 0.5 + float(sz) * 0.34; var x0: float = r.position.x + 16.0 + h + 10.0; var x1: float = r.end.x - 16.0
	if String(ic[0]) != "": Art.piece_tl(self, String(ic[0]), Vector2(r.position.x + 14.0, r.position.y + (r.size.y - h) * 0.5 - 1.0), Vector2(h, h), Color(ic[1], 0.5) if off else ic[1])
	var ns: int = maxi(12, sz - 3)
	while sz > 12 and Art.tw(f, p[0], sz) + Art.tw(f, p[1], sz) + Art.tw(f, p[2], ns) + 28.0 > x1 - x0: sz -= 1; ns = maxi(11, mini(ns, sz - 1))
	var ink: Color = Art.UI_BRASS_INK if on else (Art.UI_MUTED if off else Art.UI_INK)
	Art.ds(self, f, Vector2(x0, y), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)
	if p[2] != "": Art.ds(self, f, Vector2(x1 - 300.0, y), p[2], HORIZONTAL_ALIGNMENT_RIGHT, 300.0, ns, Art.UI_BRASS_INK if on else Art.UI_MUTED); x1 -= maxf(Art.tw(f, p[2], ns), 52.0) + 14.0
	if p[1] != "": Art.ds(self, f, Vector2(x1 - 300.0, y), p[1], HORIZONTAL_ALIGNMENT_RIGHT, 300.0, sz, ink if on or off else Art.UI_BRASS)

var quiet := false       # a question in the middle of a scene: no clock, no purse, nothing dimmed
var menu_dy := 0.0      # how far down a short question sits, when what it's about is behind it
func menu_rect(i: int) -> Rect2:
	var mp: float = menu_pitch()
	if menu_cols() == 1: return Rect2(380, 190 + menu_dy + i * mp, 520, mp - 6.0)
	var col: int = i / menu_rows()
	var row: int = i % menu_rows()
	return Rect2(250 + col * 400, 190 + row * mp, 380, mp - 6.0)

func menu_panel() -> Rect2:
	if menu_cols() == 1: return Rect2(360, 130 + menu_dy, 560, 90 + menu_items.size() * menu_pitch())
	return Rect2(230, 130, 820, 90 + menu_rows() * menu_pitch())

func objective_pos() -> Vector2:
	if not G.s.intro: return Vector2(-1, -1)
	var g: Vector2 = Vector2(-1, -1)
	if not G.s.ch1_done: g = CIRCLES[0]
	elif int(G.s.chapter) >= 3 and int(G.s.chapter) <= 5 and not G.s.elems[int(G.s.chapter) - 2]: g = CIRCLES[int(G.s.chapter) - 2]
	elif int(G.s.bosses) < 4: g = GATE
	elif finale_ready(): g = NODES["wellS"]
	if g.x >= 0.0 and room == "" and area_of(g) != area_of(P.pos):
		var pa: String = area_of(P.pos)
		var ga: String = area_of(g)
		if pa == "temple": return TGATE_T
		if pa == "cinder": return CGATE_C
		if pa == "vale": return VMAP.position + Vector2(1120, 262)
		if ga == "cinder" and pa == "village": return CGATE_V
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
	# keep it off the bottom-centre controls (hotbar, its name plate, the interact pill): an arrow pointing south
	# stops just above them, still in line with where it points (it used to jump out to one side)
	if at.y > 520.0 and absf(at.x - 640.0) < 440.0: at.y = 520.0
	if at.x < 350.0: at.y = maxf(at.y, 150.0)      # and out from under the clock, the banner, the tutorial and what's pinned
	if toast_t > 0.0 and absf(at.x - 640.0) < 370.0: at.y = maxf(at.y, banner_rect(f).end.y + 34.0)
	if card_up() and absf(at.x - 640.0) < 350.0: at.y = maxf(at.y, 200.0)
	if at.x > 930.0 and pin_h > 0.0: at.y = maxf(at.y, 52.0 + pin_h + 34.0)
	var pulse: float = 1.0 + 0.12 * sin(float(Time.get_ticks_msec()) / 180.0)
	var tip := at + d * 18.0 * pulse
	draw_colored_polygon(PackedVector2Array([o + tip + d * 6.0, o + at - d * 3.0 + d.orthogonal() * 17.0, o + at - d * 3.0 - d.orthogonal() * 17.0]), Art.UI_BRASS_INK)
	draw_colored_polygon(PackedVector2Array([o + tip, o + at + d.orthogonal() * 12.0, o + at - d.orthogonal() * 12.0]), Art.UI_BRASS)
	Art.otext(self, f, o + at - d * 30.0 + Vector2(0, 5), "%dm" % int(P.pos.distance_to(gp) / 32.0), 15, Color("ffe08a"), 80.0)

var photo: bool = "--clean" in OS.get_cmdline_user_args()
func draw_hud(o: Vector2, f: Font) -> void:
	if photo: return      # (dev: --clean, a picture with nothing written over it)
	Art.txt_ui = Art.txt.size()
	if mode != "cs" and not quiet:
		draw_pops(f)
		# hit: a red wash in from the edges; nearly out of hearts: a slow red pulse until you heal
		var va: float = clampf(w_hurt_fx / 0.5, 0.0, 1.0)
		if room == "" and wh <= 2 and wh < wmax() and WILD.grow(260).has_point(P.pos): va =maxf(va, 0.35 + 0.25 * sin(float(Time.get_ticks_msec()) / 260.0))
		Art.vignette(self, Rect2(o, Vector2(1280, 720)), Color(0.85, 0.08, 0.1), va)
		draw_wild_hearts(o)
		# status panel: date, time, money, energy
		# (not under a tabbed screen: the tab row and the panel sat on top of it)
		if mode != "panel":
			Art.panel(self, Rect2(o + Vector2(10, 10), Vector2(290, 96)), 0.86, false)
			hs(f, o, Vector2(24, 40), clock_s(), 26, Art.UI_INK)
			hs(f, o, Vector2(110, 26), "Day %d" % int(G.s.day), 13, Art.UI_MUTED)
			hs(f, o, Vector2(110, 43), "%s %d  ·  %s%s" % [G.season_name(), G.day_of_season(), G.wx_name(), "  ·  FAIR" if G.is_fair() else ""], 13, Art.UI_BRASS if G.is_fair() else Art.UI_MUTED)
			draw_circle(o + Vector2(32, 64), 8, Color("e8b84a")); draw_circle(o + Vector2(32, 64), 5, Color("c8922a"))
			hs(f, o, Vector2(46, 70), "%d" % int(G.s.gold), 17, Art.UI_INK)
			draw_colored_polygon(PackedVector2Array([o + Vector2(132, 56), o + Vector2(141, 62), o + Vector2(138, 72), o + Vector2(126, 72), o + Vector2(123, 62)]), Color("8a96a8"))
			hs(f, o, Vector2(146, 70), "%d ore" % int(G.s.ore), 15, Art.UI_INK)
			draw_rect(Rect2(o + Vector2(206, 58), Vector2(14, 12)), Color("a8a49a")); draw_rect(Rect2(o + Vector2(206, 58), Vector2(14, 12)), Color("6a665e"), false, 1.0)
			hs(f, o, Vector2(224, 70), "%d stone" % G.stone(), 15, Art.UI_INK)
			var ef: float = clampf(float(G.s.en) / float(G.max_en()), 0.0, 1.0)
			draw_rect(Rect2(o + Vector2(24, 82), Vector2(262, 14)), Color(0, 0, 0, 0.55))
			draw_rect(Rect2(o + Vector2(25, 83), Vector2(260.0 * ef, 12)), Color("6ad06a") if ef > 0.25 else Color("e05a4a"))
			hs(f, o, Vector2(24, 94), "Energy %d / %d" % [int(G.s.en), G.max_en()], 11, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 262.0)
			if bool(G.s.get("creative", false)):
				Art.tag(self, Rect2(o + Vector2(228, 13), Vector2(64, 20)))
				hs(f, o, Vector2(228, 27), "CREATIVE", 10, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, 64.0)
	if mode == "play": draw_quickbar(o, f)
	# the rain itself is draw_weather's (an old second layer of it here used to fall over the menus, and indoors)
	if int(G.s.wx) == 2 and room == "" and not soak: draw_lightning(o, float(Time.get_ticks_msec()) / 1000.0)
	var obj := objective()
	if obj != "" and mode == "play":
		var tw: float = minf(Art.tw(f, obj, 15), 760.0)
		var gx: float = 1270.0 - tw - 86.0
		Art.panel(self, Rect2(o + Vector2(gx, 10), Vector2(tw + 86.0, 36)), 0.86, false)
		Art.tag(self, Rect2(o + Vector2(gx + 8, 17), Vector2(56, 22)))
		hs(f, o, Vector2(gx + 8, 33), "GOAL", 13, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, 56.0)
		hs(f, o, Vector2(gx + 74, 34), obj, 15, Art.UI_INK, HORIZONTAL_ALIGNMENT_LEFT, tw + 4.0)
		draw_goal_arrow(o, f)
	if mode == "play": draw_pin(o, f)
	if mode == "play" and not target.is_empty():
		Art.button(self, Rect2(o + PILL.position, PILL.size), true)
		# the label sits clear of the button glyph, and steps down a size or two before it would run under it
		var tl: String = String(target.label)
		var tsz := 20
		while tsz > 14 and Art.tw(f, tl, tsz) > PILL.size.x - 60.0: tsz -= 2
		hs(f, o, PILL.position + Vector2(44, 30), tl, tsz, Art.UI_BRASS_INK, HORIZONTAL_ALIGNMENT_CENTER, PILL.size.x - 52.0)
		draw_circle(o + PILL.position + Vector2(26, 23), 13, Art.UI_BRASS_INK)
		var gl: String = Inp.glyph("interact")
		hs(f, o, PILL.position + Vector2(16 if gl.length() < 2 else 14, 29 if gl.length() < 2 else 28), gl, 15 if gl.length() < 2 else 11, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, 20.0 if gl.length() < 2 else 24.0)
	if mode == "edit": draw_editor_hud(o, f)
	if mode == "place":
		Art.panel(self, Rect2(o + Vector2(300, 640), Vector2(680, 40)), 0.92, false)
		hs(f, o, Vector2(300, 666), Inp.say("Place: {interact}     Cancel: {attack}"), 18, Art.UI_INK, HORIZONTAL_ALIGNMENT_CENTER, 680.0)
	if mode == "fish" and not fs.is_empty(): draw_fishing(o, f)
	if toast_t > 0.0:
		var br: Rect2 = banner_rect(f); var ta: float = clampf(toast_t * 4.0, 0.0, 1.0)
		Art.panel(self, Rect2(o + br.position, br.size), 0.92 * ta, false)
		Art.dms(self, f, o + br.position + Vector2(20, 11.0 + f.get_ascent(Art.big_sz(17))), toast_s, HORIZONTAL_ALIGNMENT_CENTER, br.size.x - 40.0, 17, -1, Color(Art.UI_INK, ta))
	if mode == "cs" and bars > 0.5:
		Art.ds(self, f, o + Vector2(0, 704), Inp.say("{restart}: skip"), HORIZONTAL_ALIGNMENT_RIGHT, 1250, 13, Color(1, 1, 1, 0.5))
	if bars > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 80 * bars)), Color.BLACK)
		draw_rect(Rect2(o + Vector2(0, 720 - 80 * bars), Vector2(1280, 80 * bars)), Color.BLACK)
	if mode == "dlg" or (mode == "cs" and cs_i >= 0 and cs_i < cs.size() and cs[cs_i].t == "say"):
		draw_dialogue(o, f)
	if mode == "menu":
		if not quiet: draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.45))
		var mpr: Rect2 = menu_panel(); Art.txt_ui = Art.txt.size()
		Art.panel(self, Rect2(o + mpr.position, mpr.size), 0.97)
		var mts: int = 20
		while mts > 13 and Art.tw(f, menu_title, mts) > mpr.size.x - 36.0: mts -= 1
		hs(f, o, Vector2(mpr.position.x, mpr.position.y + 40.0), menu_title, mts, Art.UI_BRASS, HORIZONTAL_ALIGNMENT_CENTER, mpr.size.x)
		var m_list: bool = menu_is_list()
		for i in menu_items.size():
			var mp: float = menu_pitch()
			var mr: Rect2 = menu_rect(i)
			var r := Rect2(o + mr.position, mr.size)
			Art.button(self, r, i == menu_sel)
			var lsz: int = 18 if mp >= 46.0 else (17 if mp >= 40.0 else 15)
			if m_list and String(menu_items[i].id).trim_prefix("__") not in MENU_WORDS: menu_row(f, r, i, lsz); continue
			while lsz > 12 and Art.tw(f, String(menu_items[i].label), lsz) > mr.size.x - 16.0: lsz -= 1
			Art.ds(self, f, r.position + Vector2(0, mp * 0.58), menu_items[i].label, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, lsz, Art.UI_BRASS_INK if i == menu_sel else Art.UI_INK)
		if menu_cols() > 1:
			hs(f, o, Vector2(mpr.position.x, mpr.end.y - 14.0), "Left and right move between the columns", 12, Art.UI_MUTED, HORIZONTAL_ALIGNMENT_CENTER, mpr.size.x)
	if mode == "panel": draw_panel(o, f)
	draw_tutorial(o, f)
	if saved_flash > 0.0:
		hs(f, o, Vector2(1180, 706), "Saved", 13, Color(Art.UI_BRASS, clampf(saved_flash, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_RIGHT, 90.0)
	if title_s != "":
		var parts := title_s.split("|")
		var a: float = clampf(1.0 - absf(cs_t - 2.0) / 3.0 + 0.4, 0.0, 1.0)
		if parts[0] == "logo":      # the very start: the game's own name out of the dark, and then the farm
			var ld: float = s_d(cs_i); var la: float = minf(clampf(cs_t / 0.9, 0.0, 1.0), clampf((ld - 0.7 - cs_t) / 0.7, 0.0, 1.0)); var lt: Texture2D = Art.tex("title_logo.png")
			draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.02, 0.03, 0.06, clampf((ld - cs_t) / 0.7, 0.0, 1.0)))
			draw_texture(lt, o + Vector2(640.0 - float(lt.get_width()) * 0.5, 250.0), Color(1, 1, 1, la)); hs(f, o, Vector2(0, 452), parts[1], 24, Color(0.93, 0.87, 0.74, la), HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
			parts = PackedStringArray(["", ""]); a = 0.0
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, 0.6 * a))
		hs(f, o, Vector2(0, 340), parts[0], 52, Color(1, 0.9, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
		if parts.size() > 1: hs(f, o, Vector2(0, 390), parts[1], 24, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 1280.0)
	if not roll.is_empty() and mode == "cs":
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0.02, 0.03, 0.05, 0.5 * clampf(cs_t, 0.0, 1.0)))
		var ry: float = 700.0 - cs_t * 44.0
		for ln in roll:
			var big: bool = String(ln).begins_with("#")
			if ry > 40.0 and ry < 700.0:
				var ea: float = clampf(minf((ry - 60.0) / 70.0, (690.0 - ry) / 70.0), 0.0, 1.0)
				hs(f, o, Vector2(140, ry), String(ln).trim_prefix("# "), 34 if big else 20, Color(1.0, 0.9, 0.6, ea) if big else Color(1, 1, 1, ea), HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
			ry += 54.0 if big else 32.0
	if flash_t > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(1, 1, 1, clampf(flash_t, 0.0, 1.0) * (1.0 if not Save.calm() else 0.25)))
	if fade > 0.0:
		draw_rect(Rect2(o, Vector2(1280, 720)), Color(0, 0, 0, fade))

# the picture of whoever a line belongs to, by their full name, their first name or their id ("" for a notebook or a stone)
const WHO_FOLK := {"dani": "npc_dani", "sefa": "npc_sefa", "haddo": "npc_haddo", "nell": "hl_F312", "nessa": "hl_F223", "garrick": "hl_M421", "vesper": "hl_F121"}
var who_memo := {}
func who_sheet(who: String) -> String:
	if who == "": return ""
	if who_memo.has(who): return who_memo[who]
	var w: String = who.to_lower(); var out := ""
	for id in G.NPCS:
		var n: String = String(G.NPCS[id].n).to_lower()
		if w == String(id) or w == n or n.begins_with(w + " ") or w.begins_with(String(id) + " ") or w.begins_with(String(id) + ","): out = G.npc_sheet(id); break
	if out == "": out = String(WHO_FOLK.get(w.get_slice(" ", 0).trim_suffix(","), ""))
	if out != "" and Art.tex("chars/%s.png" % out) == null: out = ""
	who_memo[who] = out
	return out

func draw_dialogue(o: Vector2, f: Font) -> void:
	var by := 520.0 if mode == "dlg" else 500.0
	Art.panel(self, Rect2(o + Vector2(100, by), Vector2(1080, 170)), 0.95)
	var who: String = dlg[dlg_i].who
	if who != "":
		Art.tag(self, Rect2(o + Vector2(120, by - 18), Vector2(300, 32)))
		Art.ds(self, f, o + Vector2(120, by + 6), who, HORIZONTAL_ALIGNMENT_CENTER, 300, 18, Art.UI_BRASS_INK)
	var t := dlg_text().substr(0, int(dlg_c))
	# who's talking, up close (v3.6)
	var tx := 130.0; var sh: String = who_sheet(who)
	if sh != "":
		var pr := Rect2(o + Vector2(120, by + 24), Vector2(132, 132)); tx = 274.0
		Art.panel(self, pr, 1.0, false); draw_rect(pr.grow(-8), Color("20332e")); draw_rect(Rect2(pr.position + Vector2(8, 100), Vector2(116, 24)), Color("182823"))
		draw_texture_rect_region(Art.tex("chars/%s.png" % sh), Rect2(pr.position + Vector2(12, 12), Vector2(108, 108)), Rect2(7, 128 + 5, 18, 18))
	draw_multiline_string(f, o + Vector2(tx, by + 46), t, HORIZONTAL_ALIGNMENT_LEFT, 1150.0 - tx, Art.para_sz(f, dlg_text(), HORIZONTAL_ALIGNMENT_LEFT, 1150.0 - tx, 20, 4), 5, Art.UI_INK)      # sized by the whole line, so it doesn't shrink as it types
	if int(dlg_c) >= dlg_text().length():
		Art.ds(self, f, o + Vector2(960, by + 160), (Inp.glyph("interact") + "  next  >") if Inp.pad_last else (Inp.bname("interact") + " or click  >"), HORIZONTAL_ALIGNMENT_RIGHT, 200, 14, Color("f2b64a"))

func _ready_ui_stub() -> void:
	mode = "play"

# bare ground (roads, lanes, plaza, mine apron) - grass is laid over its edges with the Craftland edge pieces
# a scrolling zone (Thornwood) lays its own paths with the same tiles: its cells, while it draws its ground
var zone_dirt := {}
var zone_on := false

func is_dirt(cell: Vector2i) -> bool:
	if zone_on: return zone_dirt.has(cell)
	if road_cells.has(cell) or lane_cells.has(cell): return true
	var cp := Vector2(float(cell.x) * 32.0 + 16.0, float(cell.y) * 32.0 + 16.0)
	if Rect2(1110, 1780, 140, 60).has_point(cp): return true
	if Rect2(MINE_DOOR.x - 64.0, 288.0, 128.0, 128.0).has_point(cp): return true
	if Rect2(768, 352, 96, 128).has_point(cp): return true
	return false

func dirt_edges(cell: Vector2i, at: Vector2, h: float, mod: Color = Color.WHITE) -> void:
	var v := int(h * 30.0) % 3
	var up := not is_dirt(cell + Vector2i(0, -1)) and (at.y > 300.0 or zone_on)
	var dn := not is_dirt(cell + Vector2i(0, 1))
	var lf := not is_dirt(cell + Vector2i(-1, 0))
	var rt := not is_dirt(cell + Vector2i(1, 0))
	var wl := false; var wr := false
	if not zone_on and cell.y >= 11 and cell.y <= 14 and (cell.x == 24 or cell.x == 26):
		# the ramp meets the stone wall on both sides, so no grass fringe there
		if cell.x == 24: lf = false; wl = true
		else: rt = false; wr = true
	var sz := Vector2(32, 32)
	var w: String = "n" if G.season() == 3 else ""       # in winter the road's edge is drifted snow (tools/bake_foothill.py)
	if w != "": mod = Color.WHITE
	if up: Art.piece_tl(cv, w + "gT%d" % v, at, sz, mod)
	if dn: Art.piece_tl(cv, w + "gB%d" % v, at, sz, mod)
	if lf: Art.piece_tl(cv, w + "gL%d" % v, at, sz, mod)
	if rt: Art.piece_tl(cv, w + "gR%d" % v, at, sz, mod)
	if up and lf: Art.piece_tl(cv, w + "gcTL", at, sz, mod)
	if up and rt: Art.piece_tl(cv, w + "gcTR", at, sz, mod)
	if dn and lf: Art.piece_tl(cv, w + "gcBL", at, sz, mod)
	if dn and rt: Art.piece_tl(cv, w + "gcBR", at, sz, mod)
	if not up and not lf and not wl and not is_dirt(cell + Vector2i(-1, -1)): Art.piece_tl(cv, w + "gdTL", at, sz, mod)
	if not up and not rt and not wr and not is_dirt(cell + Vector2i(1, -1)): Art.piece_tl(cv, w + "gdTR", at, sz, mod)
	if not dn and not lf and not wl and not is_dirt(cell + Vector2i(-1, 1)): Art.piece_tl(cv, w + "gdBL", at, sz, mod)
	if not dn and not rt and not wr and not is_dirt(cell + Vector2i(1, 1)): Art.piece_tl(cv, w + "gdBR", at, sz, mod)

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
		var last: bool = i == n
		upf(p.y + 14.0, func():
			if not last:
				if absf(st.x) > absf(st.y): Art.piece_tl(self, "fp_rail", p + Vector2(6, -34), Vector2(st.x - 12.0, 50))
				else: Art.piece_tl(self, "fp_vseg", p + Vector2(-6, 0), Vector2(12, st.y))
			Art.piece_tl(self, "fp_post", p + Vector2(-6, -34), Vector2(12, 50)))

# Ground pegged out for a building you have not paid for yet: four corner stakes and a string line,
# so an empty farm reads as "not built" rather than "nothing here".
func draw_plot_marker(b: Dictionary, vis: Rect2) -> void:
	var at: Vector2 = bat(b)
	if not vis.grow(120).has_point(at): return
	var sz: Vector2 = Art.piece_size(b.p) * float(b.s)
	var r := Rect2(at.x - sz.x * 0.45, at.y - sz.y * 0.42, sz.x * 0.9, sz.y * 0.42)
	if bool(b.get("flat", false)): r = bld_rect(b, at)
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
		var garden_rects: Array = VIL_GARDENS
		while k < 6:
			var c := Vector2(at.x + float(b.get("dx", 0.0)), y)      # a cottage's door isn't always in the middle
			if is_dirt(cell_of(c + Vector2(0, 10))): break
			var in_g := false
			for gr in garden_rects:
				if gr.grow(14).has_point(c + Vector2(0, 16)): in_g = true
			if in_g: break
			var h := (bi * 7 + k * 13) % 5
			var jx := float(((bi + k * 3) % 5) - 2) * 3.0
			Art.piece(cv, "fs%d" % (h % 4), c + Vector2(jx, 16), 0.8, Color(1.35, 1.28, 1.15))
			if h % 2 == 0: Art.piece(cv, "pb%d" % (h % 2), c + Vector2(jx + 22.0 - float(h) * 4.0, 22), 0.8, Color(1.3, 1.25, 1.15))
			y += 21.0
			k += 1

func draw_gardens(vis: Rect2) -> void:
	var gs: Array = VIL_GARDENS
	var crops := ["potato", "turnip", "ember", "turnip", "potato"]
	for gi in gs.size():
		var g: Rect2 = gs[gi]
		if not g.grow(60).intersects(vis): continue
		for cx in int(g.size.x / 32.0):
			for cy in int(g.size.y / 32.0):
				var at := g.position + Vector2(cx, cy) * 32.0
				Art.piece_tl(cv, "f_soil", at, Vector2(32, 32))
				if G.season() == 3:                      # dug over and left for the frost
					cv.draw_rect(Rect2(at + Vector2(0, 4), Vector2(32, 9)), Color(0.93, 0.96, 1.0, 0.86)); cv.draw_rect(Rect2(at + Vector2(3, 20), Vector2(24, 5)), Color(0.93, 0.96, 1.0, 0.62)); continue
				Art.piece_tl(cv, "f_%s3" % crops[(cx + cy + gi) % crops.size()], at, Vector2(32, 32))
		# a low clipped hedge in short lengths along the top: one full-width hedge stood 76px tall and hid
		# the front door of the cottage behind the plaza garden
		# (v4.8: stood up with everything else, in low_scenery)

# hedges and scrub that belong to the ground's pictures but have a back to them
func low_scenery(vis: Rect2) -> void:
	if side_of(P.pos.y) == 1:
		for g in VIL_GARDENS:
			if not g.grow(60).intersects(vis): continue
			var segs: int = maxi(1, int(round(g.size.x / 80.0)))
			var sw: float = g.size.x / float(segs)
			for si in segs: up("cl_hedgeH", Vector2(g.position.x + sw * (float(si) + 0.5), g.position.y + 2.0), sw / 126.0)
	elif Rect2(500, 340, 620, 170).intersects(vis):
		for ex in [528.0, 544.0, 560.0, 1072.0, 1088.0, 1104.0]:
			var eh: float = hash_f(int(ex), 5)
			up(("hr_pine0" if G.season() == 3 else "a11_pine") if eh > 0.45 else "a11_boulder", Vector2(ex, 468.0 + eh * 18.0), 0.9 + eh * 0.6)

# terrace cliff on the farm's northern foothills: rock face, ramp gap in the middle
func draw_cliffs(vis: Rect2) -> void:
	if not Rect2(500, 340, 620, 170).intersects(vis): return
	var w: String = "n" if G.season() == 3 else ""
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
			if r == 0: nm = w + nm
			Art.piece_tl(cv, nm, Vector2(px, 352.0 + float(r) * 32.0), Vector2(32, 32))
	# end caps and ramp shoulders
	Art.piece_tl(cv, w + "cfR0", Vector2(1056, 352), Vector2(32, 32))
	for r in 4: Art.piece_tl(cv, (w if r == 0 else "") + "cfR%d" % r, Vector2(1056, 352.0 + float(r) * 32.0), Vector2(32, 32))
	for r in 4: Art.piece_tl(cv, (w if r == 0 else "") + "cfR%d" % r, Vector2(736, 352.0 + float(r) * 32.0), Vector2(32, 32))
	for r in 4: Art.piece_tl(cv, (w if r == 0 else "") + "cfL%d" % r, Vector2(864, 352.0 + float(r) * 32.0), Vector2(32, 32))
	# the ramp up through the wall is ordinary dirt (is_dirt) so it gets the same soft fringe as the roads and the mine pad
	# wheel ruts and a few pebbles
	for rx in [800.0, 832.0]:
		cv.draw_line(Vector2(rx, 358), Vector2(rx + 2.0, 470), Color(0.45, 0.28, 0.18, 0.28), 3.0)
	for pb in [Vector2(786, 400), Vector2(840, 430), Vector2(812, 456), Vector2(822, 380), Vector2(851, 462)]:
		cv.draw_circle(pb, 1.8, Color(0.55, 0.42, 0.33, 0.9)); cv.draw_circle(pb + Vector2(-0.6, -0.6), 0.9, Color(0.78, 0.66, 0.55, 0.9))
	# shade where the stone wall overhangs each side and where the ramp meets the lawn
	for i in 10:
		var a: float = 0.22 * (1.0 - float(i) / 10.0)
		cv.draw_rect(Rect2(768 + i, 352, 1, 128), Color(0, 0, 0, a))
		cv.draw_rect(Rect2(863 - i, 352, 1, 128), Color(0, 0, 0, a))
	cv.draw_rect(Rect2(768, 480, 96, 6), Color(0, 0, 0, 0.12))
	# scrub banked against both ends and a grass fringe along the top, so the wall grows out of the
	# slope rather than stopping dead in the middle of the lawn
	for gx2 in range(17, 34):
		var gpx: float = float(gx2) * 32.0
		if gpx >= 768.0 and gpx < 864.0: continue
		if hash_f(gx2, 41) > 0.45 and G.season() != 3: Art.piece(cv, "cl_tuftg", Vector2(gpx + 16.0, 356.0), 0.75, Color(0.74, 0.88, 0.68))
	for sfy in 8:
		cv.draw_rect(Rect2(544, 344.0 + float(sfy), 512, 1), Color(Color(0.33, 0.50, 0.09) if G.season() != 3 else Color(0.87, 0.91, 0.93), 0.5 * (1.0 - float(sfy) / 8.0)))

func _tile_tint(nm: String, at: Vector2, tint: Color) -> void:
	Art.n_draw += 1
	var a: Dictionary = Art.atlas[nm]
	var t := Art.tex(a.f)
	if t == null: return
	var r: Array = a.r
	cv.draw_texture_rect_region(t, Rect2(at, Vector2(32, 32)), Rect2(r[0], r[1], r[2], r[3]), tint)

func draw_pen() -> void:
	for pi in int(G.s.get("ranch", 0)) + 1:
		var pr: Rect2 = PENS[pi]
		if not pr.grow(80.0).intersects(Rect2(cam.position - Vector2(640, 360), Vector2(1280, 720))): continue
		var tl := pr.position; var br := pr.end
		draw_fence_line(Vector2(tl.x, tl.y), Vector2(br.x, tl.y))
		draw_fence_line(Vector2(tl.x, br.y), Vector2(br.x, br.y))
		draw_fence_line(Vector2(br.x, tl.y), Vector2(br.x, br.y))
		draw_fence_line(Vector2(tl.x, tl.y), Vector2(tl.x, tl.y + 72.0))
		draw_fence_line(Vector2(tl.x, tl.y + 132.0), Vector2(tl.x, br.y))
		Art.ds(self, ThemeDB.fallback_font, pr.position + Vector2(0, -22), "Paddock %d" % (pi + 1), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 13, Color(1, 1, 1, 0.85))

# shared timing bar: framed panel, glowing target zone, needle marker and pips for progress
func draw_timing(o: Vector2, f: Font, title: String, sub: String, col: Color, got: int, total: int) -> void:
	var pw := Rect2(o + Vector2(400, 520), Vector2(480, 96))
	Art.panel(self, pw, 0.92, false)
	sub = sub.replace("press Interact", "press " + Inp.glyph("interact"))      # the button that's in your hand
	Art.ds(self, f, pw.position + Vector2(0, 26), title, HORIZONTAL_ALIGNMENT_CENTER, pw.size.x, 18, Color("ffe9a8"))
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
	Art.ds(self, f, pw.position + Vector2(0, 86), sub, HORIZONTAL_ALIGNMENT_RIGHT, pw.size.x - 18, 13, Color(1, 1, 1, 0.75))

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
	var pts := Art.rod_points(feet, P.face, rod_phase, fr9, tms, 2.0, cast_at)
	var bob: Vector2 = pts.bob
	var dip: float = sin(tms * 0.01) * 4.0 if fs.phase == "bite" else sin(tms * 0.003) * 1.5
	var rp: float = fmod(tms * 0.0006, 1.0)
	if rod_phase != "cast" or fr9 >= 13: draw_arc(bob + Vector2(0, 2), 5 + rp * 14, 0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - rp)), 1.5)
	if fs.phase == "bite":
		draw_arc(bob + Vector2(0, 2), 6 + fmod(tms * 0.004, 1.0) * 20, 0, TAU, 20, Color(1, 0.4, 0.3, 0.7), 2.0)
	if fs.phase == "bite":
		var bp := Rect2(bob + Vector2(-16, -52 + dip), Vector2(32, 34))
		Art.panel(self, bp, 0.95, false)
		Art.ds(self, f, bp.position + Vector2(0, 28), "!", HORIZONTAL_ALIGNMENT_CENTER, 32, 30, Color("ff6a4a"))
	if fs.phase == "wait":
		var wp := Rect2(o + Vector2(440, 580), Vector2(400, 34))
		Art.panel(self, wp, 0.85, false)
		var dots := ".".repeat(1 + int(tms / 400) % 3)
		Art.ds(self, f, wp.position + Vector2(0, 23), "Waiting for a bite" + dots, HORIZONTAL_ALIGNMENT_CENTER, wp.size.x, 15, Color(1, 1, 1, 0.85))
	if fs.phase == "reel":
		var sea: bool = bool(fs.get("sea", false))
		draw_timing(o, f, "REELING IN   %s" % ("sea fish" if sea else "pond fish"), "press Interact in the green", Color("5ac85a"), int(fs.got), int(fs.need))
